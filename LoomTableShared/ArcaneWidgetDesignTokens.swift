//
//  ArcaneWidgetDesignTokens.swift
//  LoomTableShared
//
//  【职责说明】：面向 WidgetKit 与 Live Activity 小尺寸表面的「星图羊皮纸」极简令牌变体与自绘矢量画布组件。
//  【设计模式】：轻量设计令牌家族 + 装饰器微视图。
//  【设计原则】：遵循单一职责原则 (SRP) 与非标设计红线（严格映射主设计系统色彩与黄铜星图质感，杜绝裸系统外观）。
//

import SwiftUI

/// 【职责说明】：小组件与灵动岛专属「星图羊皮纸」色阶与字体令牌表。
/// 【设计模式】：静态令牌工厂。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum ArcaneWidgetPalette {
    // 深墨蓝夜幕组
    public static let deepInkVoid = Color(widgetHex: "#090F1C")
    public static let midnightCanvas = Color(widgetHex: "#0E1628")
    public static let astralNavyCard = Color(widgetHex: "#141F36")
    public static let astralElevated = Color(widgetHex: "#1C2B47")

    // 羊皮纸米白组
    public static let parchmentLight = Color(widgetHex: "#F5ECD9")
    public static let parchmentBase = Color(widgetHex: "#EDE0C6")
    public static let inkSepiaDark = Color(widgetHex: "#231B14")
    public static let inkSepiaMuted = Color(widgetHex: "#5B4A38")

    // 墨水与黄铜
    public static let inkIvoryPrimary = Color(widgetHex: "#F4EBD7")
    public static let inkIvorySecondary = Color(widgetHex: "#B5BBD0")
    public static let inkIvoryMuted = Color(widgetHex: "#7D88A3")

    public static let brassBright = Color(widgetHex: "#E5C17B")
    public static let brassGold = Color(widgetHex: "#C89B54")
    public static let brassAntique = Color(widgetHex: "#8E6930")
    public static let candleOrange = Color(widgetHex: "#DF7435")
    public static let waxCrimson = Color(widgetHex: "#B54434")
    public static let waxCrimsonBright = Color(widgetHex: "#D95F4D")
    public static let arcaneEmerald = Color(widgetHex: "#3D8B74")
    public static let arcaneEmeraldBright = Color(widgetHex: "#56B497")
    public static let arcaneIndigo = Color(widgetHex: "#5B6EE1")
}

/// 【职责说明】：小组件极简排版字阶（严格保持衬线标题 + 等宽数字辨识度）。
/// 【设计模式】：字体令牌表。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum ArcaneWidgetTypography {
    public static let heroTitle = Font.system(size: 16, weight: .bold, design: .serif)
    public static let cardTitle = Font.system(size: 13, weight: .bold, design: .serif)
    public static let bodyNote = Font.system(size: 11, weight: .regular, design: .default)
    public static let captionRune = Font.system(size: 10, weight: .semibold, design: .monospaced)
    public static let numericHero = Font.system(size: 26, weight: .bold, design: .monospaced)
    public static let numericMedium = Font.system(size: 17, weight: .bold, design: .monospaced)
    public static let microTag = Font.system(size: 9.5, weight: .semibold, design: .monospaced)
}

/// 【职责说明】：为小组件与灵动岛提供星图微光底纹、星轨弧线与黄铜镶边边框的轻量矢量底图。
/// 【设计模式】：矢量画布装饰器。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WidgetStarfieldBackdrop: View {
    public let isDark: Bool
    public let seed: Int

    public init(isDark: Bool = true, seed: Int = 42) {
        self.isDark = isDark
        self.seed = seed
    }

    public var body: some View {
        ZStack {
            LinearGradient(
                colors: isDark
                    ? [ArcaneWidgetPalette.midnightCanvas, ArcaneWidgetPalette.deepInkVoid]
                    : [ArcaneWidgetPalette.parchmentLight, ArcaneWidgetPalette.parchmentBase],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Canvas { context, size in
                let arcColor = (isDark ? ArcaneWidgetPalette.brassGold : ArcaneWidgetPalette.brassAntique).opacity(isDark ? 0.22 : 0.18)
                let center = CGPoint(x: size.width * 0.85, y: size.height * 0.15)
                for ringIndex in 1...3 {
                    let radius = min(size.width, size.height) * CGFloat(ringIndex) * 0.36
                    var path = Path()
                    path.addEllipse(in: CGRect(
                        x: center.x - radius,
                        y: center.y - radius,
                        width: radius * 2,
                        height: radius * 2
                    ))
                    context.stroke(path, with: .color(arcColor), style: StrokeStyle(lineWidth: 0.7, dash: ringIndex == 2 ? [3, 4] : []))
                }

                // 确定性星点矩阵
                var hash = UInt64(abs(seed) + 17)
                for idx in 0..<18 {
                    hash = hash &* 6364136223846793005 &+ 1442695040888963407
                    let nx = Double((hash >> 16) % 1000) / 1000.0
                    hash = hash &* 6364136223846793005 &+ 1442695040888963407
                    let ny = Double((hash >> 16) % 1000) / 1000.0
                    let pt = CGPoint(x: size.width * nx, y: size.height * ny)
                    let r: CGFloat = (idx % 4 == 0) ? 1.5 : 0.9
                    let dot = Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2))
                    let starColor = isDark
                        ? ArcaneWidgetPalette.brassBright.opacity(idx % 3 == 0 ? 0.45 : 0.22)
                        : ArcaneWidgetPalette.brassAntique.opacity(0.22)
                    context.fill(dot, with: .color(starColor))
                }
            }
            .allowsHitTesting(false)
        }
    }
}

/// 【职责说明】：黄铜雕花边角微边框，强化小组件卡片的星盘仪器质感。
/// 【设计模式】：装饰器视图。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WidgetBrassCornerFrame: View {
    public let accentColor: Color

    public init(accentColor: Color = ArcaneWidgetPalette.brassGold) {
        self.accentColor = accentColor
    }

    public var body: some View {
        Canvas { context, size in
            let inset: CGFloat = 6
            let len: CGFloat = 10
            let strokeStyle = StrokeStyle(lineWidth: 1.1, lineCap: .round)

            var corners = Path()
            // Top-left
            corners.move(to: CGPoint(x: inset, y: inset + len))
            corners.addLine(to: CGPoint(x: inset, y: inset))
            corners.addLine(to: CGPoint(x: inset + len, y: inset))
            // Top-right
            corners.move(to: CGPoint(x: size.width - inset - len, y: inset))
            corners.addLine(to: CGPoint(x: size.width - inset, y: inset))
            corners.addLine(to: CGPoint(x: size.width - inset, y: inset + len))
            // Bottom-left
            corners.move(to: CGPoint(x: inset, y: size.height - inset - len))
            corners.addLine(to: CGPoint(x: inset, y: size.height - inset))
            corners.addLine(to: CGPoint(x: inset + len, y: size.height - inset))
            // Bottom-right
            corners.move(to: CGPoint(x: size.width - inset - len, y: size.height - inset))
            corners.addLine(to: CGPoint(x: size.width - inset, y: size.height - inset))
            corners.addLine(to: CGPoint(x: size.width - inset, y: size.height - inset - len))

            context.stroke(corners, with: .color(accentColor.opacity(0.55)), style: strokeStyle)
        }
        .allowsHitTesting(false)
    }
}

/// 【职责说明】：轻量矢量二十面骰轮廓徽记，供命运骰子小组件与灵动岛绘制。
/// 【设计模式】：矢量图形画布。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WidgetPolyhedronGlyph: View {
    public let accentColor: Color
    public let fillColor: Color

    public init(
        accentColor: Color = ArcaneWidgetPalette.brassBright,
        fillColor: Color = ArcaneWidgetPalette.astralNavyCard
    ) {
        self.accentColor = accentColor
        self.fillColor = fillColor
    }

    public var body: some View {
        Canvas { context, size in
            let cx = size.width / 2
            let cy = size.height / 2
            let r = min(size.width, size.height) * 0.44

            var outer = Path()
            for i in 0..<6 {
                let angle = CGFloat(i) * (.pi / 3) - (.pi / 2)
                let pt = CGPoint(x: cx + cos(angle) * r, y: cy + sin(angle) * r)
                if i == 0 {
                    outer.move(to: pt)
                } else {
                    outer.addLine(to: pt)
                }
            }
            outer.closeSubpath()

            context.fill(outer, with: .color(fillColor))
            context.stroke(outer, with: .color(accentColor), lineWidth: 1.4)

            var innerTri = Path()
            let innerR = r * 0.56
            for i in 0..<3 {
                let angle = CGFloat(i) * (2 * .pi / 3) - (.pi / 2)
                let pt = CGPoint(x: cx + cos(angle) * innerR, y: cy + sin(angle) * innerR)
                if i == 0 {
                    innerTri.move(to: pt)
                } else {
                    innerTri.addLine(to: pt)
                }
            }
            innerTri.closeSubpath()
            context.stroke(innerTri, with: .color(accentColor.opacity(0.7)), lineWidth: 0.9)
        }
    }
}

/// 【职责说明】：黄铜进度槽条，用于小组件展示备团完成度与角色 HP 比例。
/// 【设计模式】：轻量组件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WidgetBrassGaugeBar: View {
    public let ratio: Double
    public let fillColor: Color
    public let trackColor: Color

    public init(
        ratio: Double,
        fillColor: Color = ArcaneWidgetPalette.brassBright,
        trackColor: Color = ArcaneWidgetPalette.astralElevated
    ) {
        self.ratio = min(1.0, max(0.0, ratio))
        self.fillColor = fillColor
        self.trackColor = trackColor
    }

    public var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(trackColor.opacity(0.65))
                Capsule()
                    .fill(fillColor)
                    .frame(width: max(4, geo.size.width * ratio))
            }
            .overlay {
                Capsule()
                    .stroke(ArcaneWidgetPalette.brassGold.opacity(0.4), lineWidth: 0.7)
            }
        }
        .frame(height: 6)
    }
}

public extension Color {
    /// 【业务意图】：仅供 `LoomTableShared` 及 Widget Extension 使用的独立十六进制解析器（避免引用主 App 目标符号）。
    init(widgetHex: String) {
        let cleaned = widgetHex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: UInt64
        switch cleaned.count {
        case 6:
            r = (int >> 16) & 0xFF
            g = (int >> 8) & 0xFF
            b = int & 0xFF
        default:
            r = 200; g = 155; b = 84
        }
        self.init(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: 1.0
        )
    }
}
