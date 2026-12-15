//
//  IArcaneThemeFactory.swift
//  LoomTable
//
//  【职责说明】：定义「星图羊皮纸」抽象主题工厂接口及双主题具体工厂（深墨星图夜幕 / 烛光羊皮纸昼卷）。
//  【设计模式】：抽象工厂模式 (Abstract Factory)。
//  【设计原则】：遵循开闭原则 (OCP)、里氏替换原则 (LSP) 与依赖倒置原则 (DIP)。
//

import Observation
import SwiftUI

/// 【职责说明】：描述一整套协调一致的「星图羊皮纸」主题视觉令牌产品族。
/// 【设计模式】：抽象工厂 (Abstract Factory) 产品族契约。
/// 【设计原则】：遵循接口隔离原则 (ISP) 与开闭原则 (OCP)。
public protocol IArcaneThemeFactory: Sendable {
    var mode: ArcaneThemeMode { get }
    var colorScheme: ColorScheme { get }

    // 表面层颜色
    var canvasBackground: Color { get }
    var cardSurface: Color { get }
    var cardElevatedSurface: Color { get }
    var inputSlotBackground: Color { get }
    var navigationBarBackground: Color { get }

    // 文本颜色
    var primaryText: Color { get }
    var secondaryText: Color { get }
    var mutedText: Color { get }
    var textOnBrassButton: Color { get }

    // 金属与点缀色
    var brassPrimary: Color { get }
    var brassBrightHighlight: Color { get }
    var brassBorderStroke: Color { get }
    var candleAccent: Color { get }
    var waxSealCrimson: Color { get }
    var emeraldSuccess: Color { get }
    var astralIndigo: Color { get }

    // 图层肌理与投影强度参数
    var parchmentShaderIntensity: Float { get }
    var starlightShaderDensity: Float { get }
    var candleAuraIntensity: Float { get }
    var cardShadowColor: Color { get }
    var cardBorderOpacity: Double { get }
}

/// 【职责说明】：深墨星图夜幕主题工厂（默认主题），呈现深夜烛台、深蓝星象图与烫金黄铜质感。
/// 【设计模式】：具体工厂 (Concrete Factory)。
/// 【设计原则】：遵循里氏替换原则 (LSP)。
public struct MidnightAtlasThemeFactory: IArcaneThemeFactory {
    public let mode: ArcaneThemeMode = .midnightAtlas
    public let colorScheme: ColorScheme = .dark

    public let canvasBackground: Color = ArcaneColorPalette.midnightCanvas
    public let cardSurface: Color = ArcaneColorPalette.astralNavyCard
    public let cardElevatedSurface: Color = ArcaneColorPalette.astralElevated
    public let inputSlotBackground: Color = ArcaneColorPalette.astralSlot
    public let navigationBarBackground: Color = ArcaneColorPalette.deepInkVoid

    public let primaryText: Color = ArcaneColorPalette.inkIvoryPrimary
    public let secondaryText: Color = ArcaneColorPalette.inkIvorySecondary
    public let mutedText: Color = ArcaneColorPalette.inkIvoryMuted
    public let textOnBrassButton: Color = ArcaneColorPalette.deepInkVoid

    public let brassPrimary: Color = ArcaneColorPalette.brassGold
    public let brassBrightHighlight: Color = ArcaneColorPalette.brassBright
    public let brassBorderStroke: Color = ArcaneColorPalette.brassGold
    public let candleAccent: Color = ArcaneColorPalette.candleOrange
    public let waxSealCrimson: Color = ArcaneColorPalette.waxCrimsonBright
    public let emeraldSuccess: Color = ArcaneColorPalette.arcaneEmeraldBright
    public let astralIndigo: Color = ArcaneColorPalette.arcaneIndigo

    public let parchmentShaderIntensity: Float = 0.28
    public let starlightShaderDensity: Float = 0.42
    public let candleAuraIntensity: Float = 0.45
    public let cardShadowColor: Color = Color.black.opacity(0.45)
    public let cardBorderOpacity: Double = 0.48

    public init() {}
}

/// 【职责说明】：烛光羊皮纸昼卷主题工厂，呈现陈年手抄本米白纸页、乌贼墨笔迹与古铜压边。
/// 【设计模式】：具体工厂 (Concrete Factory)。
/// 【设计原则】：遵循里氏替换原则 (LSP)。
public struct CandlelightParchmentThemeFactory: IArcaneThemeFactory {
    public let mode: ArcaneThemeMode = .candlelightParchment
    public let colorScheme: ColorScheme = .light

    public let canvasBackground: Color = ArcaneColorPalette.parchmentBase
    public let cardSurface: Color = ArcaneColorPalette.parchmentCard
    public let cardElevatedSurface: Color = ArcaneColorPalette.parchmentLight
    public let inputSlotBackground: Color = ArcaneColorPalette.parchmentAged.opacity(0.55)
    public let navigationBarBackground: Color = ArcaneColorPalette.parchmentAged

    public let primaryText: Color = ArcaneColorPalette.inkSepiaDark
    public let secondaryText: Color = ArcaneColorPalette.inkSepiaMuted
    public let mutedText: Color = ArcaneColorPalette.inkSepiaMuted.opacity(0.75)
    public let textOnBrassButton: Color = ArcaneColorPalette.inkSepiaDark

    public let brassPrimary: Color = ArcaneColorPalette.brassGold
    public let brassBrightHighlight: Color = ArcaneColorPalette.brassBright
    public let brassBorderStroke: Color = ArcaneColorPalette.brassAntique
    public let candleAccent: Color = ArcaneColorPalette.candleOrange
    public let waxSealCrimson: Color = ArcaneColorPalette.waxCrimson
    public let emeraldSuccess: Color = ArcaneColorPalette.arcaneEmerald
    public let astralIndigo: Color = ArcaneColorPalette.astralNavyCard

    public let parchmentShaderIntensity: Float = 0.65
    public let starlightShaderDensity: Float = 0.08
    public let candleAuraIntensity: Float = 0.28
    public let cardShadowColor: Color = ArcaneColorPalette.brassDarkShadow.opacity(0.22)
    public let cardBorderOpacity: Double = 0.55

    public init() {}
}

/// 【职责说明】：全局主题状态管理器，向 SwiftUI 视图树注入当前活跃的抽象主题工厂。
/// 【设计模式】：环境依赖注入容器 + 抽象工厂选择器。
/// 【设计原则】：遵循依赖倒置原则 (DIP) 与开闭原则 (OCP)。
@MainActor
@Observable
public final class ArcaneThemeManager {
    public private(set) var mode: ArcaneThemeMode
    public private(set) var theme: any IArcaneThemeFactory

    public init(initialMode: ArcaneThemeMode = .midnightAtlas) {
        self.mode = initialMode
        self.theme = Self.makeFactory(for: initialMode)
    }

    public func apply(mode: ArcaneThemeMode) {
        self.mode = mode
        self.theme = Self.makeFactory(for: mode)
    }

    public func toggleMode() -> ArcaneThemeMode {
        let next: ArcaneThemeMode = (mode == .midnightAtlas) ? .candlelightParchment : .midnightAtlas
        apply(mode: next)
        return next
    }

    private static func makeFactory(for mode: ArcaneThemeMode) -> any IArcaneThemeFactory {
        switch mode {
        case .midnightAtlas: return MidnightAtlasThemeFactory()
        case .candlelightParchment: return CandlelightParchmentThemeFactory()
        }
    }
}

private struct ArcaneThemeEnvironmentKey: EnvironmentKey {
    static let defaultValue: any IArcaneThemeFactory = MidnightAtlasThemeFactory()
}

public extension EnvironmentValues {
    var arcaneTheme: any IArcaneThemeFactory {
        get { self[ArcaneThemeEnvironmentKey.self] }
        set { self[ArcaneThemeEnvironmentKey.self] = newValue }
    }
}
