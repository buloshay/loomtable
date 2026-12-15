//
//  ArcaneColorPalette.swift
//  LoomTable
//
//  【职责说明】：定义「星图羊皮纸 · Arcane Atlas」原始色彩令牌（深墨蓝夜幕、羊皮纸米白、黄铜金、烛橙、朱砂火漆、秘纹翡翠等）。
//  【设计模式】：设计令牌基元（由抽象主题工厂组合消费）。
//  【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)。
//

import SwiftUI

/// 【职责说明】：提供十六进制色值解析与「星图羊皮纸」核心品牌色标常数。
/// 【设计模式】：设计令牌表。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum ArcaneColorPalette {
    // MARK: - 深墨蓝夜幕组（Midnight Atlas）
    public static let deepInkVoid = Color(hex: "#090F1C")
    public static let midnightCanvas = Color(hex: "#0E1628")
    public static let astralNavyCard = Color(hex: "#141F36")
    public static let astralElevated = Color(hex: "#1C2B47")
    public static let astralSlot = Color(hex: "#0B1220")

    // MARK: - 羊皮纸米白组（Candlelight Parchment）
    public static let parchmentLight = Color(hex: "#F5ECD9")
    public static let parchmentBase = Color(hex: "#EDE0C6")
    public static let parchmentCard = Color(hex: "#F8F1E3")
    public static let parchmentAged = Color(hex: "#DECBA6")
    public static let parchmentDeep = Color(hex: "#CBB489")

    // MARK: - 文字墨水色组
    public static let inkSepiaDark = Color(hex: "#231B14")
    public static let inkSepiaMuted = Color(hex: "#5B4A38")
    public static let inkIvoryPrimary = Color(hex: "#F4EBD7")
    public static let inkIvorySecondary = Color(hex: "#B5BBD0")
    public static let inkIvoryMuted = Color(hex: "#7D88A3")

    // MARK: - 黄铜与烛光点缀组
    public static let brassBright = Color(hex: "#E5C17B")
    public static let brassGold = Color(hex: "#C89B54")
    public static let brassAntique = Color(hex: "#8E6930")
    public static let brassDarkShadow = Color(hex: "#523B19")
    public static let candleOrange = Color(hex: "#DF7435")
    public static let candleAmber = Color(hex: "#F29B56")

    // MARK: - 语义状态色组
    public static let waxCrimson = Color(hex: "#B54434")
    public static let waxCrimsonBright = Color(hex: "#D95F4D")
    public static let arcaneEmerald = Color(hex: "#3D8B74")
    public static let arcaneEmeraldBright = Color(hex: "#56B497")
    public static let arcaneIndigo = Color(hex: "#5B6EE1")

    /// 可供战役/角色自定义选择的 6 种奥术点缀色十六进制列表。
    public static let selectableAccentHexes: [(name: String, hex: String)] = [
        ("黄铜金", "#C89B54"),
        ("烛火橙", "#DF7435"),
        ("秘纹翡翠", "#3D8B74"),
        ("星辰靛", "#5B6EE1"),
        ("朱砂火漆", "#B54434"),
        ("月银灰", "#9BA9C4")
    ]
}

public extension Color {
    /// 【业务意图】：安全解析 `#RRGGBB` 或 `RRGGBB` 格式的十六进制字符串为 SwiftUI `Color`。
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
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
