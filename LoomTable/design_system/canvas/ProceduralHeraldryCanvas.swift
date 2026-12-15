//
//  ProceduralHeraldryCanvas.swift
//  LoomTable
//
//  【职责说明】：基于 `CharacterHeraldryConfig` 实时矢量绘制可定制的贵族/冒险者盾徽纹章（6 盾框 × 6 底纹 × 12 纹章 × 星点 × 铭文卷轴）。
//  【设计模式】：组合矢量 Canvas 绘制组件 + 策略几何形状分发。
//  【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)，零静态图片依赖。
//

import SwiftUI

/// 【职责说明】：程序化角色纹章矢量画布组件，支持小头像模式与大尺寸纹章工坊/导出长图模式。
/// 【设计模式】：纯表现层 Canvas 绘制组件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ProceduralHeraldryCanvas: View {
    @Environment(\.arcaneTheme) private var theme
    public let config: CharacterHeraldryConfig
    public let showMottoRibbon: Bool

    public init(config: CharacterHeraldryConfig, showMottoRibbon: Bool = true) {
        self.config = config
        self.showMottoRibbon = showMottoRibbon
    }

    public var body: some View {
        let primary = Color(hex: config.primaryHex)
        let secondary = Color(hex: config.secondaryHex)

        GeometryReader { geo in
            let size = geo.size
            let side = min(size.width, size.height)

            ZStack {
                Canvas { context, canvasSize in
                    let w = canvasSize.width
                    let h = canvasSize.height
                    let c = CGPoint(x: w / 2, y: h / 2)
                    let shieldR = min(w, h) * 0.44
                    let shieldPath = makeShieldPath(style: config.shieldStyle, center: c, radius: shieldR)

                    // 1. 盾面基底与几何底纹裁剪区
                    context.drawLayer { layer in
                        layer.clip(to: shieldPath)

                        // 底色填充
                        layer.fill(shieldPath, with: .color(secondary.opacity(0.92)))

                        // 图案分层
                        drawPattern(
                            config.pattern,
                            in: &layer,
                            rect: CGRect(x: c.x - shieldR, y: c.y - shieldR, width: shieldR * 2, height: shieldR * 2),
                            center: c,
                            radius: shieldR,
                            accent: primary
                        )

                        // 确定性微星点装饰
                        drawConstellationDots(
                            seed: config.constellationSeed,
                            in: &layer,
                            center: c,
                            radius: shieldR * 0.84,
                            color: primary.opacity(0.55)
                        )
                    }

                    // 2. 双层黄铜雕花外框
                    context.stroke(
                        shieldPath,
                        with: .color(primary),
                        style: StrokeStyle(lineWidth: max(1.4, side * 0.03), lineJoin: .round)
                    )

                    let innerShield = makeShieldPath(style: config.shieldStyle, center: c, radius: shieldR * 0.87)
                    context.stroke(
                        innerShield,
                        with: .color(primary.opacity(0.45)),
                        style: StrokeStyle(lineWidth: max(0.8, side * 0.014), lineJoin: .round)
                    )
                }

                // 3. 叠放核心奥术徽记
                ArcaneSigilCanvas(emblem: config.coreEmblem, accentColor: primary)
                    .frame(width: side * 0.56, height: side * 0.56)
                    .offset(y: showMottoRibbon && !config.mottoRibbon.isEmpty ? -side * 0.04 : 0)

                // 4. 底部铭文卷轴条（大尺寸可见）
                if showMottoRibbon && !config.mottoRibbon.isEmpty && side >= 64 {
                    VStack {
                        Spacer()
                        Text(config.mottoRibbon)
                            .font(.system(size: max(8, side * 0.095), weight: .bold, design: .serif))
                            .foregroundStyle(theme.textOnBrassButton)
                            .lineLimit(1)
                            .padding(.horizontal, max(6, side * 0.08))
                            .padding(.vertical, 2)
                            .background(
                                LinearGradient(
                                    colors: [primary.opacity(0.95), ArcaneColorPalette.brassAntique],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .clipShape(Capsule())
                            .overlay {
                                Capsule().stroke(Color.white.opacity(0.35), lineWidth: 0.7)
                            }
                            .padding(.bottom, side * 0.03)
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }

    // MARK: - 几何路径工厂

    private func makeShieldPath(style: HeraldryShieldStyle, center c: CGPoint, radius r: CGFloat) -> Path {
        var path = Path()
        switch style {
        case .heater:
            path.move(to: CGPoint(x: c.x - r * 0.88, y: c.y - r * 0.85))
            path.addLine(to: CGPoint(x: c.x + r * 0.88, y: c.y - r * 0.85))
            path.addLine(to: CGPoint(x: c.x + r * 0.85, y: c.y - r * 0.05))
            path.addQuadCurve(
                to: CGPoint(x: c.x, y: c.y + r * 0.98),
                control: CGPoint(x: c.x + r * 0.75, y: c.y + r * 0.65)
            )
            path.addQuadCurve(
                to: CGPoint(x: c.x - r * 0.85, y: c.y - r * 0.05),
                control: CGPoint(x: c.x - r * 0.75, y: c.y + r * 0.65)
            )
            path.closeSubpath()

        case .astrolabeRing:
            path.addEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))

        case .kite:
            path.move(to: CGPoint(x: c.x, y: c.y - r * 0.95))
            path.addQuadCurve(
                to: CGPoint(x: c.x + r * 0.82, y: c.y - r * 0.25),
                control: CGPoint(x: c.x + r * 0.75, y: c.y - r * 0.85)
            )
            path.addLine(to: CGPoint(x: c.x, y: c.y + r))
            path.addLine(to: CGPoint(x: c.x - r * 0.82, y: c.y - r * 0.25))
            path.addQuadCurve(
                to: CGPoint(x: c.x, y: c.y - r * 0.95),
                control: CGPoint(x: c.x - r * 0.75, y: c.y - r * 0.85)
            )
            path.closeSubpath()

        case .diamondSeal:
            path.move(to: CGPoint(x: c.x, y: c.y - r))
            path.addLine(to: CGPoint(x: c.x + r * 0.92, y: c.y))
            path.addLine(to: CGPoint(x: c.x, y: c.y + r))
            path.addLine(to: CGPoint(x: c.x - r * 0.92, y: c.y))
            path.closeSubpath()

        case .laurelCrest:
            let lobes = 12
            for idx in 0..<lobes {
                let theta = Double(idx) * (2.0 * .pi / Double(lobes))
                let rad = idx.isMultiple(of: 2) ? r : r * 0.88
                let pt = CGPoint(x: c.x + CGFloat(cos(theta)) * rad, y: c.y + CGFloat(sin(theta)) * rad)
                if idx == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
            }
            path.closeSubpath()

        case .octagonTower:
            for idx in 0..<8 {
                let theta = Double(idx) * (.pi / 4.0) + (.pi / 8.0)
                let pt = CGPoint(x: c.x + CGFloat(cos(theta)) * r, y: c.y + CGFloat(sin(theta)) * r)
                if idx == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
            }
            path.closeSubpath()
        }
        return path
    }

    private func drawPattern(
        _ pattern: HeraldryPattern,
        in context: inout GraphicsContext,
        rect: CGRect,
        center c: CGPoint,
        radius r: CGFloat,
        accent: Color
    ) {
        let tint = accent.opacity(0.24)
        switch pattern {
        case .solidStarfield:
            let glow = Gradient(colors: [accent.opacity(0.20), .clear])
            context.fill(
                Path(ellipseIn: rect),
                with: .radialGradient(glow, center: c, startRadius: 2, endRadius: r)
            )

        case .perPaleSplit:
            let rightHalf = CGRect(x: c.x, y: rect.minY, width: r, height: rect.height)
            context.fill(Path(rightHalf), with: .color(tint))

        case .perChevron:
            var chevron = Path()
            chevron.move(to: CGPoint(x: c.x - r, y: c.y + r * 0.25))
            chevron.addLine(to: CGPoint(x: c.x, y: c.y - r * 0.35))
            chevron.addLine(to: CGPoint(x: c.x + r, y: c.y + r * 0.25))
            chevron.addLine(to: CGPoint(x: c.x + r, y: c.y + r * 0.55))
            chevron.addLine(to: CGPoint(x: c.x, y: c.y - r * 0.05))
            chevron.addLine(to: CGPoint(x: c.x - r, y: c.y + r * 0.55))
            chevron.closeSubpath()
            context.fill(chevron, with: .color(tint))

        case .quartered:
            let topLeft = CGRect(x: rect.minX, y: rect.minY, width: r, height: r)
            let bottomRight = CGRect(x: c.x, y: c.y, width: r, height: r)
            context.fill(Path(topLeft), with: .color(tint))
            context.fill(Path(bottomRight), with: .color(tint))

        case .diagonalBend:
            var band = Path()
            band.move(to: CGPoint(x: c.x - r * 1.1, y: c.y - r * 0.6))
            band.addLine(to: CGPoint(x: c.x - r * 0.6, y: c.y - r * 1.1))
            band.addLine(to: CGPoint(x: c.x + r * 1.1, y: c.y + r * 0.6))
            band.addLine(to: CGPoint(x: c.x + r * 0.6, y: c.y + r * 1.1))
            band.closeSubpath()
            context.fill(band, with: .color(tint))

        case .concentricRings:
            for factor in [0.45, 0.72] as [CGFloat] {
                let ringR = r * factor
                let ring = Path(ellipseIn: CGRect(x: c.x - ringR, y: c.y - ringR, width: ringR * 2, height: ringR * 2))
                context.stroke(ring, with: .color(accent.opacity(0.32)), lineWidth: 1.0)
            }
        }
    }

    private func drawConstellationDots(
        seed: Int,
        in context: inout GraphicsContext,
        center c: CGPoint,
        radius r: CGFloat,
        color: Color
    ) {
        var state = UInt64(max(1, seed) * 2654435761)
        var points: [CGPoint] = []
        for _ in 0..<6 {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            let angle = Double((state >> 16) % 360) * .pi / 180.0
            state = state &* 6364136223846793005 &+ 1442695040888963407
            let distFactor = 0.45 + Double((state >> 24) % 45) / 100.0
            let pt = CGPoint(
                x: c.x + CGFloat(cos(angle)) * r * CGFloat(distFactor),
                y: c.y + CGFloat(sin(angle)) * r * CGFloat(distFactor)
            )
            points.append(pt)
            context.fill(Path(ellipseIn: CGRect(x: pt.x - 1.3, y: pt.y - 1.3, width: 2.6, height: 2.6)), with: .color(color))
        }
        var lines = Path()
        for i in 0..<(points.count - 1) where i.isMultiple(of: 2) {
            lines.move(to: points[i])
            lines.addLine(to: points[i + 1])
        }
        context.stroke(lines, with: .color(color.opacity(0.35)), lineWidth: 0.6)
    }
}
