//
//  BattleParchmentThemeFactory.swift
//  LoomTable
//
//  【职责说明】：实现先攻战斗指挥台专属的「战况羊皮纸（Battle Parchment）」子主题工厂，呈现暖褐沙盘作战纸页、朱砂战火高亮与古铜战术线框。
//  【设计模式】：具体工厂 (Concrete Factory · IArcaneThemeFactory)。
//  【设计原则】：遵循开闭原则 (OCP) 与里氏替换原则 (LSP)，可局部注入战斗视图而不改变全局双主题契约。
//

import SwiftUI

/// 【职责说明】：战况羊皮纸子主题工厂（用于先攻指挥台与 GM 全屏作战图）。
/// 【设计模式】：具体工厂 (Concrete Factory)。
/// 【设计原则】：遵循里氏替换原则 (LSP)。
public struct BattleParchmentThemeFactory: IArcaneThemeFactory {
    public let mode: ArcaneThemeMode = .candlelightParchment
    public let colorScheme: ColorScheme = .light

    // 表面层颜色：战地陈旧羊皮卷与碳墨战术格
    public let canvasBackground: Color = Color(hex: "#E5D3B3")
    public let cardSurface: Color = Color(hex: "#F2E5CC")
    public let cardElevatedSurface: Color = Color(hex: "#FBF3E2")
    public let inputSlotBackground: Color = Color(hex: "#D6BF97").opacity(0.60)
    public let navigationBarBackground: Color = Color(hex: "#D2B88D")

    // 文本颜色：深铁碳墨
    public let primaryText: Color = Color(hex: "#1F1610")
    public let secondaryText: Color = Color(hex: "#4F3C2B")
    public let mutedText: Color = Color(hex: "#78624D")
    public let textOnBrassButton: Color = Color(hex: "#1F1610")

    // 金属与战况高亮色
    public let brassPrimary: Color = Color(hex: "#B8843B")
    public let brassBrightHighlight: Color = Color(hex: "#D9A858")
    public let brassBorderStroke: Color = Color(hex: "#7A5727")
    public let candleAccent: Color = Color(hex: "#D85C28")
    public let waxSealCrimson: Color = Color(hex: "#A83124")
    public let emeraldSuccess: Color = Color(hex: "#2E7A61")
    public let astralIndigo: Color = Color(hex: "#3E5299")

    // 肌理参数：强化战地纸纹与微弱硝烟边晕
    public let parchmentShaderIntensity: Float = 0.78
    public let starlightShaderDensity: Float = 0.04
    public let candleAuraIntensity: Float = 0.34
    public let cardShadowColor: Color = Color(hex: "#3E2914").opacity(0.24)
    public let cardBorderOpacity: Double = 0.68

    public init() {}
}
