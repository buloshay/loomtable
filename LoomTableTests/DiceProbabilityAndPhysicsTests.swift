//
//  DiceProbabilityAndPhysicsTests.swift
//  LoomTableTests
//
//  【职责说明】：验证概率引擎精确分布数学特性（均值/方差/暴击/优势劣势/4d6kh3）、蒙特卡洛收敛性以及自研 2D 物理骰世界的收敛性、防穿界与碰撞事件驱动。
//  【设计模式】：Swift Testing 单元测试套件。
//  【设计原则】：遵循单一职责原则 (SRP) 与精确数值断言原则。
//

import CoreGraphics
import Foundation
import Testing
@testable import LoomTable

@Suite("骰子概率分布引擎与 2D 物理刚体世界测试")
struct DiceProbabilityAndPhysicsTests {

    private let engine = DiceProbabilityEngine(monteCarloSamples: 15_000, deterministicSeed: 2026)

    @Test("单颗 1d6 精确均值 3.5、方差 35/12 且概率总和为 1.0")
    func testExact1d6Moments() throws {
        let dist = try engine.analyze(expression: "1d6", preferredMode: .exact)
        #expect(dist.resolvedMode == .exact)
        #expect(dist.minimumValue == 1)
        #expect(dist.maximumValue == 6)
        #expect(abs(dist.mean - 3.5) < 1e-9)
        #expect(abs(dist.variance - (35.0 / 12.0)) < 1e-9)
        let probSum = dist.buckets.reduce(0.0) { $0 + $1.probability }
        #expect(abs(probSum - 1.0) < 1e-9)
        #expect(abs(dist.successProbability(atOrAbove: 4) - 0.5) < 1e-9)
    }

    @Test("双骰 2d6 卷积概率分布精确验证 P(7) = 6/36")
    func testExact2d6Convolution() throws {
        let dist = try engine.analyze(expression: "2d6", preferredMode: .exact)
        #expect(dist.minimumValue == 2)
        #expect(dist.maximumValue == 12)
        #expect(abs(dist.mean - 7.0) < 1e-9)
        #expect(dist.modeValue == 7)
        let p7 = dist.buckets.first(where: { $0.value == 7 })?.probability ?? 0
        #expect(abs(p7 - (6.0 / 36.0)) < 1e-9)
    }

    @Test("优势 2d20kh1 精确均值 13.825、暴击率 39/400 与大失败率 1/400")
    func testExactAdvantage2d20kh1() throws {
        let dist = try engine.analyze(expression: "1d20", rollMode: .advantage, preferredMode: .exact)
        #expect(dist.resolvedMode == .exact)
        #expect(abs(dist.mean - 13.825) < 1e-6)
        #expect(abs(dist.criticalSuccessProbability - (39.0 / 400.0)) < 1e-9)
        #expect(abs(dist.criticalFailureProbability - (1.0 / 400.0)) < 1e-9)
    }

    @Test("劣势 2d20kl1 精确均值 7.175 与 DC 达成率单调递减")
    func testExactDisadvantageAndCDFMonotonicity() throws {
        let dist = try engine.analyze(expression: "2d20kl1", preferredMode: .exact)
        #expect(abs(dist.mean - 7.175) < 1e-6)
        var prev = 1.0
        for dc in 1...21 {
            let cur = dist.successProbability(atOrAbove: dc)
            #expect(cur <= prev + 1e-12)
            prev = cur
        }
        #expect(abs(dist.successProbability(atOrAbove: 1) - 1.0) < 1e-9)
        #expect(abs(dist.successProbability(atOrAbove: 21) - 0.0) < 1e-9)
    }

    @Test("4d6kh3 属性锻造分布精确期望约 12.2446")
    func testExact4d6KeepHighest3() throws {
        let dist = try engine.analyze(expression: "4d6kh3", preferredMode: .exact)
        #expect(dist.resolvedMode == .exact)
        #expect(dist.minimumValue == 3)
        #expect(dist.maximumValue == 18)
        #expect(abs(dist.mean - 12.24459876) < 1e-4)
    }

    @Test("蒙特卡洛模拟（15,000 次确定性样本）与精确解析均值高度一致")
    func testMonteCarloConvergenceAgainstExact() throws {
        let exact = try engine.analyze(expression: "3d8+4", preferredMode: .exact)
        let mc = try engine.analyze(expression: "3d8+4", preferredMode: .monteCarlo)
        #expect(mc.resolvedMode == .monteCarlo)
        #expect(mc.sampleCount == 15_000)
        // 3d8+4 精确期望 17.5，标准差 ~3.97，15k 样本均值误差应在 0.2 以内
        #expect(abs(mc.mean - exact.mean) < 0.25)
        #expect(abs(mc.standardDeviation - exact.standardDeviation) < 0.25)
    }

    @Test("智能路由自动将爆骰表达式转入蒙特卡洛模式且正常完成")
    func testAutomaticRoutingForExplodingDice() throws {
        let dist = try engine.analyze(expression: "2d6!+3", preferredMode: .automatic)
        #expect(dist.resolvedMode == .monteCarlo)
        // 2d6!+3 的数学期望为 2 * (3.5 * 6 / 5) + 3 = 11.4
        #expect(dist.mean > 10.5 && dist.mean < 12.5)
    }

    @Test("2D 刚体物理世界单骰与多骰高初速投掷必收敛且无越界/NaN")
    func testPhysicsWorldConvergenceAndBounds() {
        let world = DicePhysicsWorld(arenaSize: CGSize(width: 340, height: 220), insetPadding: 16, fastConvergenceMode: false)
        let requests: [(dieKind: DieKind, targetFace: Int, isDropped: Bool, isExploded: Bool)] = [
            (.d20, 20, false, false),
            (.d12, 9, false, false),
            (.d8, 5, false, false),
            (.d6, 4, true, false),
            (.d4, 3, false, false),
            (.d10, 7, false, true)
        ]

        world.launchDice(requests: requests, material: .brassInlaid, throwImpulseVector: CGVector(dx: 680, dy: -420))
        #expect(!world.isSimulationComplete)
        #expect(world.bodies.count == 6)

        let steps = world.runUntilSettled(maxSeconds: 5.0)
        #expect(steps > 10)
        #expect(world.isSimulationComplete == true)
        #expect(world.totalCollisionCount > 0)

        for body in world.bodies {
            #expect(body.isSettled == true)
            #expect(body.velocity == .zero)
            #expect(body.angularVelocity == 0)
            #expect(body.displayedFaceValue == body.targetFaceValue)
            #expect(!body.position.x.isNaN && !body.position.y.isNaN)
            #expect(body.position.x >= 16 && body.position.x <= 324)
            #expect(body.position.y >= 16 && body.position.y <= 204)
        }
    }

    @Test("物理快速收敛模式（供 UI 测试）可在短时间内完成碰撞并精确停稳")
    func testPhysicsFastModeConvergence() {
        let world = DicePhysicsWorld(arenaSize: CGSize(width: 320, height: 210), insetPadding: 14, fastConvergenceMode: true)
        world.launchDice(
            requests: [(.d20, 14, false, false), (.d20, 8, true, false)],
            material: .walnutWood,
            throwImpulseVector: CGVector(dx: 480, dy: -220)
        )

        var collectedEvents: [DiceCollisionEvent] = []
        for _ in 0..<40 {
            let events = world.step(deltaTime: 0.025)
            collectedEvents.append(contentsOf: events)
            if world.isSimulationComplete { break }
        }

        #expect(world.isSimulationComplete == true)
        #expect(world.bodies[0].displayedFaceValue == 14)
        #expect(world.bodies[1].displayedFaceValue == 8)
        #expect(world.bodies[1].isDropped == true)
        // 验证不同材质物理参数策略差异（锻铁比翡翠重且摩擦大）
        let iron = DiceMaterialPhysicsStrategy(material: .forgedIron)
        let jade = DiceMaterialPhysicsStrategy(material: .arcaneJade)
        #expect(iron.density > jade.density)
        #expect(iron.restitution < jade.restitution)
    }
}
