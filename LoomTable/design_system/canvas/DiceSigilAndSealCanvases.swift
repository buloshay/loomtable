//
//  DiceSigilAndSealCanvases.swift
//  LoomTable
//
//  【职责说明】：实现多面骰（d4/d6/d8/d10/d12/d20/d100）、12 种原创奥术纹章以及火漆印章的纯矢量 Canvas 绘制。
//  【设计模式】：矢量图形绘制组件库。
//  【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)，作为核心视觉母题贯穿全应用。
//

import SwiftUI

/// 【职责说明】：矢量多面骰绘制组件，清晰展现棱面折线、金属描边与骰面数字。
/// 【设计模式】：纯表现层 Canvas 绘制组件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct PolyhedralDiceCanvas: View {
    @Environment(\.arcaneTheme) private var theme
    public var dieKind: DieKind
    public var faceLabel: String?
    public var tintColor: Color?

    public init(dieKind: DieKind, faceLabel: String? = nil, tintColor: Color? = nil) {
        self.dieKind = dieKind
        self.faceLabel = faceLabel
        self.tintColor = tintColor
    }

    public var body: some View {
        ZStack {
            Canvas { context, size in
                let s = min(size.width, size.height)
                guard s > 8 else { return }
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                let radius = s * 0.44
                let strokeColor = tintColor ?? theme.brassBrightHighlight
                let fillColor = (tintColor ?? theme.brassPrimary).opacity(0.16)

                let sides: Int
                switch dieKind {
                case .d4: sides = 3
                case .d6: sides = 4
                case .d8: sides = 4
                case .d10, .d100: sides = 6
                case .d12: sides = 5
                case .d20: sides = 6
                }

                let startAngle: Double = (dieKind == .d6) ? (.pi / 4.0) : (-.pi / 2.0)
                var outer = Path()
                var vertices: [CGPoint] = []
                for idx in 0..<sides {
                    let angle = startAngle + Double(idx) * (2.0 * .pi / Double(sides))
                    let pt = CGPoint(
                        x: center.x + CGFloat(cos(angle)) * radius,
                        y: center.y + CGFloat(sin(angle)) * radius
                    )
                    vertices.append(pt)
                    if idx == 0 {
                        outer.move(to: pt)
                    } else {
                        outer.addLine(to: pt)
                    }
                }
                outer.closeSubpath()
                context.fill(outer, with: .color(fillColor))
                context.stroke(outer, with: .color(strokeColor), lineWidth: 1.5)

                // 内部几何棱面线条
                var facets = Path()
                if dieKind == .d20 && vertices.count == 6 {
                    // d20 内接三角形 + 连线模拟二十面体透视棱面
                    let innerR = radius * 0.56
                    var triPoints: [CGPoint] = []
                    for i in 0..<3 {
                        let a = (-.pi / 2.0) + Double(i) * (2.0 * .pi / 3.0)
                        triPoints.append(CGPoint(
                            x: center.x + CGFloat(cos(a)) * innerR,
                            y: center.y + CGFloat(sin(a)) * innerR
                        ))
                    }
                    facets.move(to: triPoints[0])
                    facets.addLine(to: triPoints[1])
                    facets.addLine(to: triPoints[2])
                    facets.closeSubpath()

                    facets.move(to: vertices[0]); facets.addLine(to: triPoints[0])
                    facets.move(to: vertices[1]); facets.addLine(to: triPoints[0])
                    facets.move(to: vertices[1]); facets.addLine(to: triPoints[1])
                    facets.move(to: vertices[2]); facets.addLine(to: triPoints[1])
                    facets.move(to: vertices[3]); facets.addLine(to: triPoints[1])
                    facets.move(to: vertices[3]); facets.addLine(to: triPoints[2])
                    facets.move(to: vertices[4]); facets.addLine(to: triPoints[2])
                    facets.move(to: vertices[5]); facets.addLine(to: triPoints[2])
                    facets.move(to: vertices[5]); facets.addLine(to: triPoints[0])
                } else {
                    for v in vertices {
                        facets.move(to: center)
                        facets.addLine(to: v)
                    }
                }
                context.stroke(facets, with: .color(strokeColor.opacity(0.45)), lineWidth: 0.85)
            }

            Text(faceLabel ?? dieKind.label)
                .font(.system(size: 11, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(theme.primaryText)
        }
        .allowsHitTesting(false)
    }
}

/// 【职责说明】：12 种原创奥术/战役纹章矢量绘制组件。
/// 【设计模式】：策略化几何绘图分发器。
/// 【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)。
public struct ArcaneSigilCanvas: View {
    @Environment(\.arcaneTheme) private var theme
    public var emblem: ArcaneEmblem
    public var accentColor: Color?

    public init(emblem: ArcaneEmblem, accentColor: Color? = nil) {
        self.emblem = emblem
        self.accentColor = accentColor
    }

    public var body: some View {
        Canvas { context, size in
            let s = min(size.width, size.height)
            guard s > 8 else { return }
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let r = s * 0.42
            let stroke = accentColor ?? theme.brassBrightHighlight
            let softFill = stroke.opacity(0.14)

            // 外层通用黄铜星框
            let ringRect = CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)
            context.fill(Path(ellipseIn: ringRect), with: .color(softFill))
            context.stroke(Path(ellipseIn: ringRect), with: .color(stroke.opacity(0.6)), lineWidth: 1.1)

            var glyph = Path()
            let inner = r * 0.65

            switch emblem {
            case .starClock:
                // 八芒星钟指针
                for i in 0..<8 {
                    let a = Double(i) * .pi / 4.0
                    let len = i.isMultiple(of: 2) ? inner : inner * 0.55
                    glyph.move(to: c)
                    glyph.addLine(to: CGPoint(x: c.x + CGFloat(cos(a)) * len, y: c.y + CGFloat(sin(a)) * len))
                }
                let core = inner * 0.45
                glyph.addEllipse(in: CGRect(x: c.x - core, y: c.y - core, width: core * 2, height: core * 2))

            case .anchorShield:
                // 盾廓 + 锚竖杠
                glyph.move(to: CGPoint(x: c.x - inner * 0.72, y: c.y - inner * 0.65))
                glyph.addLine(to: CGPoint(x: c.x + inner * 0.72, y: c.y - inner * 0.65))
                glyph.addLine(to: CGPoint(x: c.x + inner * 0.65, y: c.y + inner * 0.15))
                glyph.addLine(to: CGPoint(x: c.x, y: c.y + inner * 0.85))
                glyph.addLine(to: CGPoint(x: c.x - inner * 0.65, y: c.y + inner * 0.15))
                glyph.closeSubpath()
                glyph.move(to: CGPoint(x: c.x, y: c.y - inner * 0.45))
                glyph.addLine(to: CGPoint(x: c.x, y: c.y + inner * 0.55))
                glyph.move(to: CGPoint(x: c.x - inner * 0.35, y: c.y - inner * 0.1))
                glyph.addLine(to: CGPoint(x: c.x + inner * 0.35, y: c.y - inner * 0.1))

            case .ravenQuill:
                // 羽毛斜笔尖
                glyph.move(to: CGPoint(x: c.x - inner * 0.55, y: c.y + inner * 0.65))
                glyph.addQuadCurve(
                    to: CGPoint(x: c.x + inner * 0.68, y: c.y - inner * 0.72),
                    control: CGPoint(x: c.x - inner * 0.25, y: c.y - inner * 0.45)
                )
                glyph.addQuadCurve(
                    to: CGPoint(x: c.x - inner * 0.35, y: c.y + inner * 0.45),
                    control: CGPoint(x: c.x + inner * 0.45, y: c.y + inner * 0.25)
                )
                glyph.move(to: CGPoint(x: c.x - inner * 0.62, y: c.y + inner * 0.72))
                glyph.addLine(to: CGPoint(x: c.x + inner * 0.35, y: c.y - inner * 0.35))

            case .astrolabe:
                let mid = inner * 0.72
                glyph.addEllipse(in: CGRect(x: c.x - mid, y: c.y - mid, width: mid * 2, height: mid * 2))
                glyph.move(to: CGPoint(x: c.x - inner, y: c.y))
                glyph.addLine(to: CGPoint(x: c.x + inner, y: c.y))
                glyph.move(to: CGPoint(x: c.x, y: c.y - inner))
                glyph.addLine(to: CGPoint(x: c.x, y: c.y + inner))

            case .ancientScroll:
                let w = inner * 1.15
                let h = inner * 1.35
                glyph.addRoundedRect(in: CGRect(x: c.x - w / 2, y: c.y - h / 2, width: w, height: h), cornerSize: CGSize(width: 3, height: 3))
                glyph.move(to: CGPoint(x: c.x - w * 0.3, y: c.y - h * 0.2))
                glyph.addLine(to: CGPoint(x: c.x + w * 0.3, y: c.y - h * 0.2))
                glyph.move(to: CGPoint(x: c.x - w * 0.3, y: c.y + h * 0.08))
                glyph.addLine(to: CGPoint(x: c.x + w * 0.22, y: c.y + h * 0.08))

            case .waxSeal:
                for idx in 0..<8 {
                    let a = Double(idx) * .pi / 4.0
                    let rSeal = idx.isMultiple(of: 2) ? inner * 0.88 : inner * 0.68
                    let pt = CGPoint(x: c.x + CGFloat(cos(a)) * rSeal, y: c.y + CGFloat(sin(a)) * rSeal)
                    if idx == 0 { glyph.move(to: pt) } else { glyph.addLine(to: pt) }
                }
                glyph.closeSubpath()

            case .crossedBlades:
                glyph.move(to: CGPoint(x: c.x - inner * 0.65, y: c.y + inner * 0.65))
                glyph.addLine(to: CGPoint(x: c.x + inner * 0.65, y: c.y - inner * 0.65))
                glyph.move(to: CGPoint(x: c.x + inner * 0.65, y: c.y + inner * 0.65))
                glyph.addLine(to: CGPoint(x: c.x - inner * 0.65, y: c.y - inner * 0.65))

            case .hourglass:
                glyph.move(to: CGPoint(x: c.x - inner * 0.55, y: c.y - inner * 0.7))
                glyph.addLine(to: CGPoint(x: c.x + inner * 0.55, y: c.y - inner * 0.7))
                glyph.addLine(to: CGPoint(x: c.x - inner * 0.55, y: c.y + inner * 0.7))
                glyph.addLine(to: CGPoint(x: c.x + inner * 0.55, y: c.y + inner * 0.7))
                glyph.closeSubpath()

            case .lighthouse:
                glyph.move(to: CGPoint(x: c.x - inner * 0.36, y: c.y + inner * 0.72))
                glyph.addLine(to: CGPoint(x: c.x - inner * 0.18, y: c.y - inner * 0.45))
                glyph.addLine(to: CGPoint(x: c.x + inner * 0.18, y: c.y - inner * 0.45))
                glyph.addLine(to: CGPoint(x: c.x + inner * 0.36, y: c.y + inner * 0.72))
                glyph.closeSubpath()
                // 灯塔光束
                glyph.move(to: CGPoint(x: c.x - inner * 0.25, y: c.y - inner * 0.55))
                glyph.addLine(to: CGPoint(x: c.x - inner * 0.85, y: c.y - inner * 0.75))
                glyph.move(to: CGPoint(x: c.x + inner * 0.25, y: c.y - inner * 0.55))
                glyph.addLine(to: CGPoint(x: c.x + inner * 0.85, y: c.y - inner * 0.75))

            case .arcaneKey:
                let bow = inner * 0.32
                glyph.addEllipse(in: CGRect(x: c.x - bow, y: c.y - inner * 0.78, width: bow * 2, height: bow * 2))
                glyph.move(to: CGPoint(x: c.x, y: c.y - inner * 0.14))
                glyph.addLine(to: CGPoint(x: c.x, y: c.y + inner * 0.78))
                glyph.move(to: CGPoint(x: c.x, y: c.y + inner * 0.48))
                glyph.addLine(to: CGPoint(x: c.x + inner * 0.34, y: c.y + inner * 0.48))
                glyph.move(to: CGPoint(x: c.x, y: c.y + inner * 0.72))
                glyph.addLine(to: CGPoint(x: c.x + inner * 0.26, y: c.y + inner * 0.72))

            case .crescentMoon:
                let bigR = inner * 0.78
                glyph.addArc(center: c, radius: bigR, startAngle: .degrees(-55), endAngle: .degrees(235), clockwise: false)
                glyph.addArc(
                    center: CGPoint(x: c.x + bigR * 0.42, y: c.y - bigR * 0.12),
                    radius: bigR * 0.76,
                    startAngle: .degrees(220),
                    endAngle: .degrees(-45),
                    clockwise: true
                )

            case .thornCrown:
                glyph.move(to: CGPoint(x: c.x - inner * 0.72, y: c.y + inner * 0.45))
                glyph.addLine(to: CGPoint(x: c.x - inner * 0.55, y: c.y - inner * 0.45))
                glyph.addLine(to: CGPoint(x: c.x - inner * 0.2, y: c.y + inner * 0.05))
                glyph.addLine(to: CGPoint(x: c.x, y: c.y - inner * 0.65))
                glyph.addLine(to: CGPoint(x: c.x + inner * 0.2, y: c.y + inner * 0.05))
                glyph.addLine(to: CGPoint(x: c.x + inner * 0.55, y: c.y - inner * 0.45))
                glyph.addLine(to: CGPoint(x: c.x + inner * 0.72, y: c.y + inner * 0.45))
                glyph.closeSubpath()
            }

            context.stroke(glyph, with: .color(stroke), style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
        }
        .allowsHitTesting(false)
    }
}

/// 【职责说明】：锯齿有机边缘火漆印章组件，用于封卷标记、危险删除确认警示及特殊身份徽印。
/// 【设计模式】：纯表现层 Canvas 绘制组件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WaxSealCanvas: View {
    @Environment(\.arcaneTheme) private var theme
    public var sealColor: Color?
    public var emblem: ArcaneEmblem

    public init(sealColor: Color? = nil, emblem: ArcaneEmblem = .waxSeal) {
        self.sealColor = sealColor
        self.emblem = emblem
    }

    public var body: some View {
        ZStack {
            Canvas { context, size in
                let s = min(size.width, size.height)
                guard s > 8 else { return }
                let c = CGPoint(x: size.width / 2, y: size.height / 2)
                let baseR = s * 0.45
                let color = sealColor ?? theme.waxSealCrimson

                var blob = Path()
                let lobes = 14
                for idx in 0..<lobes {
                    let theta = Double(idx) * (2.0 * .pi / Double(lobes))
                    let wobble = 1.0 + 0.09 * sin(theta * 5.0) + 0.06 * cos(theta * 3.0)
                    let r = baseR * CGFloat(wobble)
                    let pt = CGPoint(x: c.x + CGFloat(cos(theta)) * r, y: c.y + CGFloat(sin(theta)) * r)
                    if idx == 0 { blob.move(to: pt) } else { blob.addLine(to: pt) }
                }
                blob.closeSubpath()
                context.fill(blob, with: .color(color))
                context.stroke(blob, with: .color(Color.black.opacity(0.32)), lineWidth: 1.1)

                let innerR = baseR * 0.72
                context.stroke(
                    Path(ellipseIn: CGRect(x: c.x - innerR, y: c.y - innerR, width: innerR * 2, height: innerR * 2)),
                    with: .color(Color.white.opacity(0.28)),
                    lineWidth: 1.0
                )
            }

            ArcaneSigilCanvas(emblem: emblem, accentColor: ArcaneColorPalette.inkIvoryPrimary.opacity(0.9))
                .padding(8)
        }
        .allowsHitTesting(false)
    }
}
