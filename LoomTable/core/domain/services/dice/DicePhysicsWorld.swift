//
//  DicePhysicsWorld.swift
//  LoomTable
//
//  【职责说明】：自研零第三方依赖的 2D 刚体物理骰子模拟引擎，支持多面骰多边形轮廓碰撞、桌面边界反弹、摩擦自旋、动量交换与静止读数收敛。
//  【设计模式】：物理模拟世界 + 策略模式 (DiceMaterialPhysicsStrategy) + 观察者事件输出 (DiceCollisionEvent)。
//  【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)，纯 Swift 值/类逻辑与渲染视图彻底分离。
//

import CoreGraphics
import Foundation

// MARK: - 物理材质策略与碰撞事件

/// 【职责说明】：根据 `DiceMaterialKind` 注入具体的刚体力学参数（恢复系数、摩擦、线性/角速度阻尼、密度）。
/// 【设计模式】：策略模式 (Strategy)。
/// 【设计原则】：遵循开闭原则 (OCP) 与单一职责原则 (SRP)。
public struct DiceMaterialPhysicsStrategy: Sendable, Equatable {
    public let material: DiceMaterialKind
    public let restitution: Double
    public let wallFriction: Double
    public let linearDamping: Double
    public let angularDamping: Double
    public let tableDragDeceleration: Double
    public let density: Double

    public init(material: DiceMaterialKind) {
        self.material = material
        self.restitution = material.restitution
        self.wallFriction = material.friction
        self.density = material.density

        switch material {
        case .brassInlaid:
            self.linearDamping = 0.985
            self.angularDamping = 0.978
            self.tableDragDeceleration = 155.0
        case .walnutWood:
            self.linearDamping = 0.980
            self.angularDamping = 0.972
            self.tableDragDeceleration = 195.0
        case .astralObsidian:
            self.linearDamping = 0.988
            self.angularDamping = 0.982
            self.tableDragDeceleration = 135.0
        case .forgedIron:
            self.linearDamping = 0.976
            self.angularDamping = 0.968
            self.tableDragDeceleration = 230.0
        case .ivoryParchment:
            self.linearDamping = 0.984
            self.angularDamping = 0.976
            self.tableDragDeceleration = 165.0
        case .arcaneJade:
            self.linearDamping = 0.990
            self.angularDamping = 0.984
            self.tableDragDeceleration = 120.0
        }
    }
}

/// 【职责说明】：物理步进过程中单次碰撞产生的高精度力学事件，供 SensoryEngine 实时合成声波与触觉脉冲。
/// 【设计模式】：领域碰撞事件 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct DiceCollisionEvent: Sendable, Equatable {
    public let bodyAId: UUID
    public let bodyBId: UUID?
    public let contactPoint: CGPoint
    public let normalizedImpulse: Double
    public let isWallImpact: Bool
    public let material: DiceMaterialKind

    public init(
        bodyAId: UUID,
        bodyBId: UUID?,
        contactPoint: CGPoint,
        normalizedImpulse: Double,
        isWallImpact: Bool,
        material: DiceMaterialKind
    ) {
        self.bodyAId = bodyAId
        self.bodyBId = bodyBId
        self.contactPoint = contactPoint
        self.normalizedImpulse = max(0.0, min(1.0, normalizedImpulse))
        self.isWallImpact = isWallImpact
        self.material = material
    }
}

// MARK: - 刚体骰子实体

/// 【职责说明】：表示桌面上的一颗物理刚体多面骰，维护几何轮廓、运动学状态与静止收敛读数。
/// 【设计模式】：刚体动力学状态体。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct RigidDieBody: Identifiable, Sendable, Equatable {
    public let id: UUID
    public let dieKind: DieKind
    public let material: DiceMaterialKind
    public let localVertices: [CGPoint]
    public let boundingRadius: Double
    public let mass: Double
    public let inverseMass: Double
    public let momentOfInertia: Double
    public let inverseInertia: Double

    public var position: CGPoint
    public var velocity: CGVector
    public var angleRadians: Double
    public var angularVelocity: Double
    /// 伪 3D 翻滚相位（用于桌面立体高光透视变化）
    public var tumblePhase: Double
    /// 最终停稳时的目标读数（支持预先确定公平随机面值）与当前滚动显示读数
    public let targetFaceValue: Int
    public var displayedFaceValue: Int
    public var isSettled: Bool
    public var isDropped: Bool
    public var isExploded: Bool
    internal var settleAccumulatorSeconds: Double
    private var faceFlipAccumulator: Double

    public init(
        id: UUID = UUID(),
        dieKind: DieKind,
        material: DiceMaterialKind,
        radius: Double = 26.0,
        position: CGPoint,
        velocity: CGVector,
        angleRadians: Double = 0,
        angularVelocity: Double = 0,
        targetFaceValue: Int,
        isDropped: Bool = false,
        isExploded: Bool = false
    ) {
        self.id = id
        self.dieKind = dieKind
        self.material = material
        self.localVertices = Self.makeLocalPolygon(for: dieKind, radius: radius)
        self.boundingRadius = radius
        let strategy = DiceMaterialPhysicsStrategy(material: material)
        let areaFactor: Double
        switch dieKind {
        case .d4: areaFactor = 0.72
        case .d6: areaFactor = 1.00
        case .d8: areaFactor = 0.88
        case .d10, .d100: areaFactor = 0.96
        case .d12: areaFactor = 1.10
        case .d20: areaFactor = 1.16
        }
        let m = max(0.5, areaFactor * strategy.density)
        let inertia = 0.5 * m * radius * radius
        self.mass = m
        self.inverseMass = 1.0 / m
        self.momentOfInertia = inertia
        self.inverseInertia = 1.0 / inertia
        self.position = position
        self.velocity = velocity
        self.angleRadians = angleRadians
        self.angularVelocity = angularVelocity
        self.tumblePhase = 0
        self.targetFaceValue = targetFaceValue
        self.displayedFaceValue = max(1, min(dieKind.rawValue, (targetFaceValue % max(1, dieKind.rawValue)) + 1))
        self.isSettled = false
        self.isDropped = isDropped
        self.isExploded = isExploded
        self.settleAccumulatorSeconds = 0
        self.faceFlipAccumulator = 0
    }

    /// 【业务意图】：生成与各类多面骰几何特征一致的规则凸多边形顶点轮廓（d4 三角、d6 正方、d8 菱形、d12 五边形、d10/d20/d100 六边形）。
    public static func makeLocalPolygon(for kind: DieKind, radius: Double) -> [CGPoint] {
        switch kind {
        case .d4:
            return regularPolygon(sides: 3, radius: radius, startAngle: -.pi / 2.0)
        case .d6:
            return regularPolygon(sides: 4, radius: radius * 0.95, startAngle: .pi / 4.0)
        case .d8:
            return [
                CGPoint(x: 0, y: -radius * 1.05),
                CGPoint(x: radius * 0.82, y: 0),
                CGPoint(x: 0, y: radius * 1.05),
                CGPoint(x: -radius * 0.82, y: 0)
            ]
        case .d12:
            return regularPolygon(sides: 5, radius: radius, startAngle: -.pi / 2.0)
        case .d10, .d100:
            return [
                CGPoint(x: 0, y: -radius * 1.04),
                CGPoint(x: radius * 0.88, y: -radius * 0.30),
                CGPoint(x: radius * 0.72, y: radius * 0.62),
                CGPoint(x: 0, y: radius * 1.04),
                CGPoint(x: -radius * 0.72, y: radius * 0.62),
                CGPoint(x: -radius * 0.88, y: -radius * 0.30)
            ]
        case .d20:
            return regularPolygon(sides: 6, radius: radius * 1.02, startAngle: -.pi / 2.0)
        }
    }

    private static func regularPolygon(sides: Int, radius: Double, startAngle: Double) -> [CGPoint] {
        (0..<sides).map { i in
            let theta = startAngle + Double(i) * (2.0 * .pi / Double(sides))
            return CGPoint(x: cos(theta) * radius, y: sin(theta) * radius)
        }
    }

    /// 【业务意图】：将局部顶点变换至世界坐标，供物理碰撞边缘采样与 Canvas 精确绘图共用。
    public func worldVertices() -> [CGPoint] {
        let c = cos(angleRadians)
        let s = sin(angleRadians)
        return localVertices.map { v in
            CGPoint(
                x: position.x + v.x * c - v.y * s,
                y: position.y + v.x * s + v.y * c
            )
        }
    }

    internal mutating func advanceVisualFaceIfRolling(dt: Double, rngState: inout UInt64) {
        let speed = hypot(velocity.dx, velocity.dy)
        if isSettled {
            displayedFaceValue = targetFaceValue
            return
        }
        faceFlipAccumulator += dt * (1.0 + speed * 0.02 + abs(angularVelocity) * 0.8)
        if faceFlipAccumulator >= 0.14 {
            faceFlipAccumulator = 0
            if speed < 38.0 && abs(angularVelocity) < 1.2 {
                displayedFaceValue = targetFaceValue
            } else {
                rngState = rngState &* 6364136223846793005 &+ 1442695040888963407
                let val = Int(rngState >> 33) % max(1, dieKind.rawValue) + 1
                displayedFaceValue = val
            }
        }
    }
}

// MARK: - 2D 刚体物理模拟世界

/// 【职责说明】：管理桌面边界、全部刚体骰子、固定步长动力学积分与碰撞冲量分派的 2D 物理世界。
/// 【设计模式】：物理模拟内核 (Simulation Kernel)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)，不依赖 UI 框架与外部物理引擎。
public final class DicePhysicsWorld {
    public private(set) var arenaSize: CGSize
    public private(set) var insetPadding: Double
    public private(set) var bodies: [RigidDieBody] = []
    public private(set) var elapsedTime: Double = 0
    public private(set) var isSimulationComplete: Bool = true
    public private(set) var totalCollisionCount: Int = 0

    public var fastConvergenceMode: Bool
    private var rngSeed: UInt64 = 0xCAFEBABE_12345678
    private var accumulator: Double = 0

    public static let fixedTimeStep: Double = 1.0 / 120.0
    public static let linearStopThreshold: Double = 14.0
    public static let angularStopThreshold: Double = 0.65

    public init(
        arenaSize: CGSize = CGSize(width: 340, height: 220),
        insetPadding: Double = 16,
        fastConvergenceMode: Bool = false
    ) {
        self.arenaSize = arenaSize
        self.insetPadding = insetPadding
        self.fastConvergenceMode = fastConvergenceMode
    }

    public func updateArenaSize(_ newSize: CGSize) {
        guard newSize.width > 80 && newSize.height > 80 else { return }
        self.arenaSize = newSize
        for idx in bodies.indices {
            clampBodyInsideBounds(&bodies[idx])
        }
    }

    /// 【业务意图】：在指定初始投掷向量与目标停稳读数下，将一批多面骰投入物理桌面开始翻滚。
    public func launchDice(
        requests: [(dieKind: DieKind, targetFace: Int, isDropped: Bool, isExploded: Bool)],
        material: DiceMaterialKind,
        throwImpulseVector: CGVector? = nil
    ) {
        bodies.removeAll()
        elapsedTime = 0
        accumulator = 0
        totalCollisionCount = 0
        isSimulationComplete = requests.isEmpty

        let safeWidth = max(140.0, arenaSize.width)
        let safeHeight = max(120.0, arenaSize.height)
        let count = requests.count
        let radius: Double = count <= 4 ? 26.0 : (count <= 8 ? 22.0 : 18.0)

        let baseVel = throwImpulseVector ?? CGVector(dx: 420.0, dy: -180.0)
        let originX = baseVel.dx >= 0 ? (insetPadding + radius + 14) : (safeWidth - insetPadding - radius - 14)
        let originY = safeHeight * 0.54

        for (index, req) in requests.enumerated() {
            rngSeed = rngSeed &* 6364136223846793005 &+ 1442695040888963407
            let jitterA = (Double((rngSeed >> 20) & 0xFF) / 255.0) - 0.5
            let jitterB = (Double((rngSeed >> 28) & 0xFF) / 255.0) - 0.5

            let rowOffset = Double(index - count / 2) * (radius * 1.45)
            let startPos = CGPoint(
                x: max(insetPadding + radius + 4, min(safeWidth - insetPadding - radius - 4, originX + jitterA * 24.0)),
                y: max(insetPadding + radius + 4, min(safeHeight - insetPadding - radius - 4, originY + rowOffset * 0.55 + jitterB * 16.0))
            )

            let speedScale = fastConvergenceMode ? 0.55 : 1.0
            let vel = CGVector(
                dx: (baseVel.dx + jitterA * 220.0) * speedScale,
                dy: (baseVel.dy + jitterB * 260.0) * speedScale
            )
            let angVel = (jitterA * 18.0 + (jitterB >= 0 ? 7.5 : -7.5)) * speedScale

            let body = RigidDieBody(
                dieKind: req.dieKind,
                material: material,
                radius: radius,
                position: startPos,
                velocity: vel,
                angleRadians: jitterB * .pi,
                angularVelocity: angVel,
                targetFaceValue: req.targetFace,
                isDropped: req.isDropped,
                isExploded: req.isExploded
            )
            bodies.append(body)
        }
    }

    /// 【业务意图】：按真实帧间隔推进物理世界（内部切分为 120Hz 固定子步），返回本帧内发生的所有碰撞事件。
    @discardableResult
    public func step(deltaTime: Double) -> [DiceCollisionEvent] {
        guard !isSimulationComplete, !bodies.isEmpty else { return [] }
        let clampedDt = min(0.05, max(0.0, deltaTime))
        accumulator += clampedDt
        var collectedEvents: [DiceCollisionEvent] = []

        while accumulator >= Self.fixedTimeStep {
            let subEvents = stepFixed(dt: Self.fixedTimeStep)
            collectedEvents.append(contentsOf: subEvents)
            accumulator -= Self.fixedTimeStep
            elapsedTime += Self.fixedTimeStep
        }
        return collectedEvents
    }

    /// 【业务意图】：在无 UI 帧循环场景（如单元测试）中直接快进模拟直至全盘静止，返回统计碰撞数。
    @discardableResult
    public func runUntilSettled(maxSeconds: Double = 5.0) -> Int {
        var steps = 0
        let maxSteps = Int(maxSeconds / Self.fixedTimeStep)
        while !isSimulationComplete && steps < maxSteps {
            _ = stepFixed(dt: Self.fixedTimeStep)
            elapsedTime += Self.fixedTimeStep
            steps += 1
        }
        return steps
    }

    // MARK: - 固定子步刚体动力学积分

    private func stepFixed(dt: Double) -> [DiceCollisionEvent] {
        var events: [DiceCollisionEvent] = []
        let minX = insetPadding
        let maxX = arenaSize.width - insetPadding
        let minY = insetPadding
        let maxY = arenaSize.height - insetPadding

        let maxAllowedTime = fastConvergenceMode ? 0.30 : 3.60
        let requiredHold = fastConvergenceMode ? 0.04 : 0.18
        let extraDragMultiplier = (elapsedTime > maxAllowedTime * 0.72) ? 3.2 : (fastConvergenceMode ? 3.6 : 1.0)

        // 1. 速度积分 + 摩擦衰减 + 桌面边界多边形精确碰撞
        for i in bodies.indices {
            if bodies[i].isSettled { continue }

            let strategy = DiceMaterialPhysicsStrategy(material: bodies[i].material)
            bodies[i].position.x += bodies[i].velocity.dx * dt
            bodies[i].position.y += bodies[i].velocity.dy * dt
            bodies[i].angleRadians += bodies[i].angularVelocity * dt
            let speed = hypot(bodies[i].velocity.dx, bodies[i].velocity.dy)
            bodies[i].tumblePhase += (speed * 0.015 + abs(bodies[i].angularVelocity) * 0.5) * dt

            // 动摩擦线性减速与阻尼
            if speed > 0.001 {
                let drop = strategy.tableDragDeceleration * extraDragMultiplier * dt
                let newSpeed = max(0, speed - drop)
                let scale = (newSpeed / speed) * pow(strategy.linearDamping, dt * 60.0)
                bodies[i].velocity.dx *= scale
                bodies[i].velocity.dy *= scale
            }
            bodies[i].angularVelocity *= pow(strategy.angularDamping, dt * 60.0)
            if extraDragMultiplier > 1.5 {
                bodies[i].angularVelocity *= 0.94
            }

            // 基于真实旋转后顶点的桌边检测，使三角形/正方形碰壁产生天然力矩自旋
            let worldVerts = bodies[i].worldVertices()
            let rEffective = bodies[i].boundingRadius * 0.92
            let center = bodies[i].position

            // 左边界
            if let minVert = worldVerts.min(by: { $0.x < $1.x }), minVert.x < minX {
                let pen = minX - minVert.x
                bodies[i].position.x += pen
                if bodies[i].velocity.dx < 0 {
                    let vn = bodies[i].velocity.dx
                    bodies[i].velocity.dx = -vn * strategy.restitution
                    let rArm = minVert.y - center.y
                    bodies[i].angularVelocity += (bodies[i].velocity.dy * strategy.wallFriction - vn * (rArm / max(10.0, rEffective))) * 0.04
                    bodies[i].velocity.dy *= (1.0 - strategy.wallFriction * 0.25)
                    let impulse = min(1.0, abs(vn) / 620.0)
                    if impulse > 0.06 {
                        totalCollisionCount += 1
                        events.append(DiceCollisionEvent(bodyAId: bodies[i].id, bodyBId: nil, contactPoint: minVert, normalizedImpulse: impulse, isWallImpact: true, material: bodies[i].material))
                    }
                }
            }
            // 右边界
            if let maxVert = worldVerts.max(by: { $0.x < $1.x }), maxVert.x > maxX {
                let pen = maxVert.x - maxX
                bodies[i].position.x -= pen
                if bodies[i].velocity.dx > 0 {
                    let vn = bodies[i].velocity.dx
                    bodies[i].velocity.dx = -vn * strategy.restitution
                    let rArm = maxVert.y - center.y
                    bodies[i].angularVelocity += (-bodies[i].velocity.dy * strategy.wallFriction + vn * (rArm / max(10.0, rEffective))) * 0.04
                    bodies[i].velocity.dy *= (1.0 - strategy.wallFriction * 0.25)
                    let impulse = min(1.0, abs(vn) / 620.0)
                    if impulse > 0.06 {
                        totalCollisionCount += 1
                        events.append(DiceCollisionEvent(bodyAId: bodies[i].id, bodyBId: nil, contactPoint: maxVert, normalizedImpulse: impulse, isWallImpact: true, material: bodies[i].material))
                    }
                }
            }
            // 上边界
            if let topVert = worldVerts.min(by: { $0.y < $1.y }), topVert.y < minY {
                let pen = minY - topVert.y
                bodies[i].position.y += pen
                if bodies[i].velocity.dy < 0 {
                    let vn = bodies[i].velocity.dy
                    bodies[i].velocity.dy = -vn * strategy.restitution
                    let rArm = topVert.x - center.x
                    bodies[i].angularVelocity += (-bodies[i].velocity.dx * strategy.wallFriction + vn * (rArm / max(10.0, rEffective))) * 0.04
                    bodies[i].velocity.dx *= (1.0 - strategy.wallFriction * 0.25)
                    let impulse = min(1.0, abs(vn) / 620.0)
                    if impulse > 0.06 {
                        totalCollisionCount += 1
                        events.append(DiceCollisionEvent(bodyAId: bodies[i].id, bodyBId: nil, contactPoint: topVert, normalizedImpulse: impulse, isWallImpact: true, material: bodies[i].material))
                    }
                }
            }
            // 下边界
            if let bottomVert = worldVerts.max(by: { $0.y < $1.y }), bottomVert.y > maxY {
                let pen = bottomVert.y - maxY
                bodies[i].position.y -= pen
                if bodies[i].velocity.dy > 0 {
                    let vn = bodies[i].velocity.dy
                    bodies[i].velocity.dy = -vn * strategy.restitution
                    let rArm = bottomVert.x - center.x
                    bodies[i].angularVelocity += (bodies[i].velocity.dx * strategy.wallFriction - vn * (rArm / max(10.0, rEffective))) * 0.04
                    bodies[i].velocity.dx *= (1.0 - strategy.wallFriction * 0.25)
                    let impulse = min(1.0, abs(vn) / 620.0)
                    if impulse > 0.06 {
                        totalCollisionCount += 1
                        events.append(DiceCollisionEvent(bodyAId: bodies[i].id, bodyBId: nil, contactPoint: bottomVert, normalizedImpulse: impulse, isWallImpact: true, material: bodies[i].material))
                    }
                }
            }
        }

        // 2. 骰体之间弹性碰撞与位置分离（避免堆叠穿模）
        if bodies.count > 1 {
            for i in 0..<(bodies.count - 1) {
                for j in (i + 1)..<bodies.count {
                    let dx = bodies[j].position.x - bodies[i].position.x
                    let dy = bodies[j].position.y - bodies[i].position.y
                    let minSep = (bodies[i].boundingRadius + bodies[j].boundingRadius) * 0.94
                    let distSq = dx * dx + dy * dy
                    if distSq < minSep * minSep {
                        let dist = max(0.001, sqrt(distSq))
                        let nx = dx / dist
                        let ny = dy / dist
                        let overlap = minSep - dist

                        let invMassSum = bodies[i].inverseMass + bodies[j].inverseMass
                        let corrA = overlap * (bodies[i].inverseMass / invMassSum)
                        let corrB = overlap * (bodies[j].inverseMass / invMassSum)
                        bodies[i].position.x -= nx * corrA
                        bodies[i].position.y -= ny * corrA
                        bodies[j].position.x += nx * corrB
                        bodies[j].position.y += ny * corrB

                        let rvx = bodies[j].velocity.dx - bodies[i].velocity.dx
                        let rvy = bodies[j].velocity.dy - bodies[i].velocity.dy
                        let velAlongNormal = rvx * nx + rvy * ny

                        if velAlongNormal < 0 {
                            let stratA = DiceMaterialPhysicsStrategy(material: bodies[i].material)
                            let stratB = DiceMaterialPhysicsStrategy(material: bodies[j].material)
                            let e = min(stratA.restitution, stratB.restitution)
                            let jImpulse = -(1.0 + e) * velAlongNormal / invMassSum

                            bodies[i].velocity.dx -= jImpulse * nx * bodies[i].inverseMass
                            bodies[i].velocity.dy -= jImpulse * ny * bodies[i].inverseMass
                            bodies[j].velocity.dx += jImpulse * nx * bodies[j].inverseMass
                            bodies[j].velocity.dy += jImpulse * ny * bodies[j].inverseMass

                            // 切向摩擦诱发双方旋转交换
                            let tx = -ny
                            let ty = nx
                            let velTangent = rvx * tx + rvy * ty
                            bodies[i].angularVelocity += velTangent * 0.028
                            bodies[j].angularVelocity -= velTangent * 0.028

                            // 被唤醒后重置静止计时
                            bodies[i].isSettled = false
                            bodies[j].isSettled = false
                            bodies[i].settleAccumulatorSeconds = 0
                            bodies[j].settleAccumulatorSeconds = 0

                            let normalized = min(1.0, abs(velAlongNormal) / 520.0)
                            if normalized > 0.06 {
                                totalCollisionCount += 1
                                let mid = CGPoint(
                                    x: (bodies[i].position.x + bodies[j].position.x) * 0.5,
                                    y: (bodies[i].position.y + bodies[j].position.y) * 0.5
                                )
                                events.append(
                                    DiceCollisionEvent(
                                        bodyAId: bodies[i].id,
                                        bodyBId: bodies[j].id,
                                        contactPoint: mid,
                                        normalizedImpulse: normalized,
                                        isWallImpact: false,
                                        material: bodies[i].material
                                    )
                                )
                            }
                        }
                    }
                }
            }
        }

        // 3. 静止判定与最终平滑收敛
        var allSettled = true
        for i in bodies.indices {
            clampBodyInsideBounds(&bodies[i])
            let speed = hypot(bodies[i].velocity.dx, bodies[i].velocity.dy)
            let ang = abs(bodies[i].angularVelocity)
            let timedOut = elapsedTime >= maxAllowedTime

            if timedOut || (speed < Self.linearStopThreshold && ang < Self.angularStopThreshold) {
                bodies[i].settleAccumulatorSeconds += dt
                if timedOut || bodies[i].settleAccumulatorSeconds >= requiredHold {
                    bodies[i].velocity = .zero
                    bodies[i].angularVelocity = 0
                    bodies[i].isSettled = true
                    bodies[i].displayedFaceValue = bodies[i].targetFaceValue
                } else {
                    allSettled = false
                }
            } else {
                bodies[i].settleAccumulatorSeconds = 0
                allSettled = false
            }

            bodies[i].advanceVisualFaceIfRolling(dt: dt, rngState: &rngSeed)
        }

        isSimulationComplete = allSettled
        return events
    }

    private func clampBodyInsideBounds(_ body: inout RigidDieBody) {
        let r = body.boundingRadius
        let minX = insetPadding + r
        let maxX = max(minX, arenaSize.width - insetPadding - r)
        let minY = insetPadding + r
        let maxY = max(minY, arenaSize.height - insetPadding - r)
        body.position.x = min(maxX, max(minX, body.position.x))
        body.position.y = min(maxY, max(minY, body.position.y))
    }
}
