//
//  PhysicsDiceArenaCanvas.swift
//  LoomTable
//
//  【职责说明】：渲染「星图羊皮纸」物理掷骰桌面画布（八角黄铜边框、木纹/绒垫台面、6 种材质程序化多面骰立体棱面、翻滚投影、暴击金芒与手势抛掷引导）。
//  【设计模式】：纯表现层 Canvas 渲染器（状态只读输入，严禁在绘图闭包内改状态）。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸非标视觉规范。
//

import SwiftUI

/// 【职责说明】：渲染 2D 刚体物理桌面与全部多面骰实时姿态的交互画布。
/// 【设计模式】：纯展示 Canvas 组件 + 手势抛掷委托回调。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct PhysicsDiceArenaCanvas: View {
    @Environment(\.arcaneTheme) private var theme

    public let bodies: [RigidDieBody]
    public let material: DiceMaterialKind
    public let isRolling: Bool
    public let isCriticalSuccess: Bool
    public let isCriticalFailure: Bool
    public let onSizeChanged: (CGSize) -> Void
    public let onSwipeThrow: (CGVector) -> Void

    @State private var dragStart: CGPoint?
    @State private var dragCurrent: CGPoint?

    public init(
        bodies: [RigidDieBody],
        material: DiceMaterialKind,
        isRolling: Bool,
        isCriticalSuccess: Bool,
        isCriticalFailure: Bool,
        onSizeChanged: @escaping (CGSize) -> Void,
        onSwipeThrow: @escaping (CGVector) -> Void
    ) {
        self.bodies = bodies
        self.material = material
        self.isRolling = isRolling
        self.isCriticalSuccess = isCriticalSuccess
        self.isCriticalFailure = isCriticalFailure
        self.onSizeChanged = onSizeChanged
        self.onSwipeThrow = onSwipeThrow
    }

    public var body: some View {
        GeometryReader { geo in
            ZStack {
                // 桌面衬底：深木绒垫 + 星象等高线
                RoundedRectangle(cornerRadius: ArcaneMetrics.radiusCard, style: .continuous)
                    .fill(
                        RadialGradient(
                            colors: [
                                theme.cardElevatedSurface,
                                theme.cardSurface,
                                theme.inputSlotBackground
                            ],
                            center: .center,
                            startRadius: 20,
                            endRadius: max(geo.size.width, geo.size.height) * 0.75
                        )
                    )

                ContourMapCanvas(seed: 707, lineColorOverride: theme.brassBorderStroke, opacity: 0.24)
                    .clipShape(RoundedRectangle(cornerRadius: ArcaneMetrics.radiusCard, style: .continuous))

                // 核心物理多面骰画布
                Canvas { context, size in
                    drawArenaFrame(context: &context, size: size)

                    for body in bodies {
                        drawRigidDie(body, context: &context)
                    }

                    // 拖拽抛掷方向引导线
                    if let start = dragStart, let curr = dragCurrent {
                        var guide = Path()
                        guide.move(to: start)
                        guide.addLine(to: curr)
                        context.stroke(
                            guide,
                            with: .color(theme.candleAccent.opacity(0.85)),
                            style: StrokeStyle(lineWidth: 2.2, lineCap: .round, dash: [5, 4])
                        )
                        context.fill(
                            Path(ellipseIn: CGRect(x: curr.x - 5, y: curr.y - 5, width: 10, height: 10)),
                            with: .color(theme.brassBrightHighlight)
                        )
                    }
                }
                .allowsHitTesting(false)

                if bodies.isEmpty {
                    VStack(spacing: 6) {
                        AstrolabeCompassCanvas(rotationDegrees: 18)
                            .frame(width: 58, height: 58)
                            .opacity(0.75)
                        Text("轻扫桌面或点击下方「掷骰」投出多面骰")
                            .font(ArcaneTypography.captionNote)
                            .foregroundStyle(theme.secondaryText)
                    }
                    .allowsHitTesting(false)
                }

                // 暴击或大失败桌面边角微光
                if !isRolling && (isCriticalSuccess || isCriticalFailure) {
                    RoundedRectangle(cornerRadius: ArcaneMetrics.radiusCard, style: .continuous)
                        .stroke(
                            isCriticalSuccess ? theme.brassBrightHighlight : theme.waxSealCrimson,
                            lineWidth: 2.4
                        )
                        .opacity(0.75)
                        .allowsHitTesting(false)
                }
            }
            .arcaneBrassBorder(cornerRadius: ArcaneMetrics.radiusCard, showCornerFlourish: true)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 12)
                    .onChanged { value in
                        dragStart = value.startLocation
                        dragCurrent = value.location
                    }
                    .onEnded { value in
                        let dx = value.predictedEndLocation.x - value.startLocation.x
                        let dy = value.predictedEndLocation.y - value.startLocation.y
                        let clampedDx = max(-900, min(900, dx * 2.2))
                        let clampedDy = max(-750, min(750, dy * 2.2))
                        let magnitude = hypot(clampedDx, clampedDy)
                        let impulse = magnitude > 60
                            ? CGVector(dx: clampedDx, dy: clampedDy)
                            : CGVector(dx: 420, dy: -160)
                        dragStart = nil
                        dragCurrent = nil
                        onSwipeThrow(impulse)
                    }
            )
            .onAppear {
                onSizeChanged(geo.size)
            }
            .onChange(of: geo.size) { _, newSize in
                onSizeChanged(newSize)
            }
        }
        .frame(height: 216)
    }

    // MARK: - 桌面边框与骰体绘制辅助

    private func drawArenaFrame(context: inout GraphicsContext, size: CGSize) {
        let inset: CGFloat = 12
        let inner = CGRect(x: inset, y: inset, width: max(10, size.width - inset * 2), height: max(10, size.height - inset * 2))
        let ringPath = Path(roundedRect: inner, cornerRadius: 10)
        context.stroke(ringPath, with: .color(theme.brassBorderStroke.opacity(0.45)), lineWidth: 1.0)

        // 中央星象微环
        let c = CGPoint(x: size.width / 2, y: size.height / 2)
        let r = min(size.width, size.height) * 0.30
        context.stroke(
            Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
            with: .color(theme.brassBorderStroke.opacity(0.18)),
            style: StrokeStyle(lineWidth: 0.9, dash: [6, 5])
        )
    }

    private func drawRigidDie(_ body: RigidDieBody, context: inout GraphicsContext) {
        let verts = body.worldVertices()
        guard verts.count >= 3 else { return }

        var outerPath = Path()
        outerPath.move(to: verts[0])
        for v in verts.dropFirst() {
            outerPath.addLine(to: v)
        }
        outerPath.closeSubpath()

        // 1. 动态投影（翻滚速度越高偏移越大）
        let speed = hypot(body.velocity.dx, body.velocity.dy)
        let shadowOffset = CGFloat(2.5 + min(6.0, speed * 0.01))
        let shadowTransform = CGAffineTransform(translationX: shadowOffset, y: shadowOffset + 1.5)
        if let shadowPath = outerPath.applying(shadowTransform) as Path? {
            context.fill(shadowPath, with: .color(Color.black.opacity(0.32)))
        }

        // 2. 材质本体填色与明暗高光梯度
        let fillHex = body.material.primaryHex
        let strokeHex = body.material.accentHex
        let baseFill = Color(hex: fillHex)
        let accentStroke: Color
        if body.isDropped {
            accentStroke = theme.mutedText.opacity(0.6)
        } else if body.isExploded {
            accentStroke = theme.candleAccent
        } else {
            accentStroke = Color(hex: strokeHex)
        }

        let gradStart = CGPoint(
            x: body.position.x - CGFloat(body.boundingRadius * 0.7),
            y: body.position.y - CGFloat(body.boundingRadius * 0.7)
        )
        let gradEnd = CGPoint(
            x: body.position.x + CGFloat(body.boundingRadius * 0.8),
            y: body.position.y + CGFloat(body.boundingRadius * 0.8)
        )
        context.fill(
            outerPath,
            with: .linearGradient(
                Gradient(colors: [baseFill.opacity(0.95), baseFill.opacity(0.75)]),
                startPoint: gradStart,
                endPoint: gradEnd
            )
        )

        // 3. 内部几何棱面（随 tumblePhase 产生伪 3D 光影折线位移）
        let shiftX = CGFloat(cos(body.tumblePhase) * body.boundingRadius * 0.14)
        let shiftY = CGFloat(sin(body.tumblePhase) * body.boundingRadius * 0.14)
        let innerCenter = CGPoint(x: body.position.x + shiftX, y: body.position.y + shiftY)

        var facets = Path()
        if body.dieKind == .d20 && verts.count == 6 {
            let tri: [CGPoint] = [0, 2, 4].map { idx in
                let v = verts[idx]
                return CGPoint(
                    x: innerCenter.x + (v.x - body.position.x) * 0.52,
                    y: innerCenter.y + (v.y - body.position.y) * 0.52
                )
            }
            facets.move(to: tri[0]); facets.addLine(to: tri[1]); facets.addLine(to: tri[2]); facets.closeSubpath()
            for idx in 0..<6 {
                facets.move(to: verts[idx])
                facets.addLine(to: tri[idx / 2])
                facets.move(to: verts[idx])
                facets.addLine(to: tri[((idx + 1) / 2) % 3])
            }
        } else {
            for v in verts {
                facets.move(to: innerCenter)
                facets.addLine(to: v)
            }
        }
        context.stroke(facets, with: .color(accentStroke.opacity(0.36)), lineWidth: 0.9)

        // 4. 金属/晶石外轮廓描边
        context.stroke(
            outerPath,
            with: .color(accentStroke.opacity(body.isDropped ? 0.5 : 0.95)),
            style: StrokeStyle(lineWidth: body.isExploded ? 2.0 : 1.5, lineJoin: .round)
        )

        // 5. 骰面数字读数（保持水平可读且使用等宽数字）
        let isMaxFace = body.displayedFaceValue == body.dieKind.rawValue && body.isSettled && !body.isDropped
        let isOneFace = body.displayedFaceValue == 1 && body.isSettled && !body.isDropped && body.dieKind == .d20
        let numberColor: Color = if body.isDropped {
            theme.mutedText
        } else if isMaxFace {
            theme.brassBrightHighlight
        } else if isOneFace {
            theme.waxSealCrimson
        } else if body.material == .ivoryParchment {
            Color(hex: "#231B14")
        } else {
            ArcaneColorPalette.inkIvoryPrimary
        }

        let fontSize = max(11, CGFloat(body.boundingRadius * 0.58))
        context.draw(
            Text("\(body.displayedFaceValue)")
                .font(.system(size: fontSize, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(numberColor),
            at: body.position
        )

        // 丢弃（dropped）标记斜线，清晰直观展示 kh/kl/dh/dl 淘汰骰子
        if body.isDropped && body.isSettled {
            var strike = Path()
            let r = CGFloat(body.boundingRadius * 0.55)
            strike.move(to: CGPoint(x: body.position.x - r, y: body.position.y + r))
            strike.addLine(to: CGPoint(x: body.position.x + r, y: body.position.y - r))
            context.stroke(strike, with: .color(theme.waxSealCrimson.opacity(0.85)), lineWidth: 1.6)
        }
    }
}
