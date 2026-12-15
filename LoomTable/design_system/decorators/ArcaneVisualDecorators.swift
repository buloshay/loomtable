//
//  ArcaneVisualDecorators.swift
//  LoomTable
//
//  【职责说明】：实现设计系统的装饰器模式（Decorator），动态为任意基础视图叠加羊皮纸肌理、黄铜雕花边角、烛光暖晕与火漆印记。
//  【设计模式】：装饰器模式 (Decorator / ViewModifier 链式组合)。
//  【设计原则】：遵循开闭原则 (OCP) 与单一职责原则 (SRP)，保持基础组件纯净可组合。
//

import SwiftUI

/// 【职责说明】：羊皮纸纤维肌理装饰器，绑定 Metal `parchmentGrainEffect` 着色器。
/// 【设计模式】：具体装饰器 (Concrete Decorator)。
/// 【设计原则】：遵循开闭原则 (OCP)。
public struct ParchmentGrainDecorator: ViewModifier {
    @Environment(\.arcaneTheme) private var theme
    public var intensityScale: Float

    public init(intensityScale: Float = 1.0) {
        self.intensityScale = intensityScale
    }

    public func body(content: Content) -> some View {
        let strength = theme.parchmentShaderIntensity * intensityScale
        content.colorEffect(
            ShaderLibrary.parchmentGrainEffect(
                .boundingRect,
                .float(strength)
            )
        )
    }
}

/// 【职责说明】：黄铜双线雕花边框与四角星象刻度饰角装饰器。
/// 【设计模式】：具体装饰器 (Concrete Decorator)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct BrassFiligreeBorderDecorator: ViewModifier {
    @Environment(\.arcaneTheme) private var theme
    public var cornerRadius: CGFloat
    public var accentOverride: Color?
    public var showCornerFlourish: Bool

    public init(
        cornerRadius: CGFloat = ArcaneMetrics.radiusCard,
        accentOverride: Color? = nil,
        showCornerFlourish: Bool = true
    ) {
        self.cornerRadius = cornerRadius
        self.accentOverride = accentOverride
        self.showCornerFlourish = showCornerFlourish
    }

    public func body(content: Content) -> some View {
        let strokeColor = (accentOverride ?? theme.brassBorderStroke).opacity(theme.cardBorderOpacity)
        content
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(strokeColor, lineWidth: ArcaneMetrics.brassFrameBorder)
            }
            .overlay {
                RoundedRectangle(cornerRadius: max(4, cornerRadius - 3), style: .continuous)
                    .stroke(strokeColor.opacity(0.32), lineWidth: 0.7)
                    .padding(3.5)
            }
            .overlay {
                if showCornerFlourish {
                    BrassCornerBracketsOverlay(color: accentOverride ?? theme.brassBrightHighlight)
                        .padding(5)
                        .allowsHitTesting(false)
                }
            }
    }
}

/// 【职责说明】：在容器四角绘制精密黄铜直角饰角与星点铆钉。
/// 【设计模式】：辅助装饰渲染组件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
private struct BrassCornerBracketsOverlay: View {
    let color: Color

    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let arm: CGFloat = min(10, min(w, h) * 0.18)
            guard arm > 3 else { return }

            var path = Path()
            // 左上
            path.move(to: CGPoint(x: 0, y: arm)); path.addLine(to: .zero); path.addLine(to: CGPoint(x: arm, y: 0))
            // 右上
            path.move(to: CGPoint(x: w - arm, y: 0)); path.addLine(to: CGPoint(x: w, y: 0)); path.addLine(to: CGPoint(x: w, y: arm))
            // 左下
            path.move(to: CGPoint(x: 0, y: h - arm)); path.addLine(to: CGPoint(x: 0, y: h)); path.addLine(to: CGPoint(x: arm, y: h))
            // 右下
            path.move(to: CGPoint(x: w - arm, y: h)); path.addLine(to: CGPoint(x: w, y: h)); path.addLine(to: CGPoint(x: w, y: h - arm))

            context.stroke(path, with: .color(color.opacity(0.75)), lineWidth: 1.2)
        }
    }
}

/// 【职责说明】：烛光微暖光晕装饰器，在关键卡片顶部柔化投影出烛橙暖辉。
/// 【设计模式】：具体装饰器 (Concrete Decorator)。
/// 【设计原则】：遵循开闭原则 (OCP)。
public struct CandlelightGlowDecorator: ViewModifier {
    @Environment(\.arcaneTheme) private var theme
    public var enabled: Bool

    public init(enabled: Bool = true) {
        self.enabled = enabled
    }

    public func body(content: Content) -> some View {
        content.overlay(alignment: .top) {
            if enabled {
                RadialGradient(
                    colors: [
                        theme.candleAccent.opacity(Double(theme.candleAuraIntensity) * 0.25),
                        theme.brassPrimary.opacity(0.06),
                        .clear
                    ],
                    center: .top,
                    startRadius: 4,
                    endRadius: 180
                )
                .allowsHitTesting(false)
            }
        }
    }
}

/// 【职责说明】：全屏星图羊皮纸底景装饰器，融合深墨/羊皮纸底色、Metal 纸纹着色器与 StarMapCanvas。
/// 【设计模式】：组合装饰器 (Composite Decorator)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ArcaneBackdropDecorator: ViewModifier {
    @Environment(\.arcaneTheme) private var theme
    public var starSeed: UInt64
    public var showStarMap: Bool

    public init(starSeed: UInt64 = 42, showStarMap: Bool = true) {
        self.starSeed = starSeed
        self.showStarMap = showStarMap
    }

    public func body(content: Content) -> some View {
        ZStack {
            theme.canvasBackground
                .modifier(ParchmentGrainDecorator())
                .ignoresSafeArea()

            if showStarMap {
                StarMapCanvas(seed: starSeed, opacity: theme.mode == .midnightAtlas ? 0.55 : 0.22)
                    .ignoresSafeArea()
            }

            content
        }
        .preferredColorScheme(theme.colorScheme)
    }
}

public extension View {
    func arcaneParchmentGrain(intensityScale: Float = 1.0) -> some View {
        modifier(ParchmentGrainDecorator(intensityScale: intensityScale))
    }

    func arcaneBrassBorder(
        cornerRadius: CGFloat = ArcaneMetrics.radiusCard,
        accentOverride: Color? = nil,
        showCornerFlourish: Bool = true
    ) -> some View {
        modifier(BrassFiligreeBorderDecorator(
            cornerRadius: cornerRadius,
            accentOverride: accentOverride,
            showCornerFlourish: showCornerFlourish
        ))
    }

    func arcaneCandlelightGlow(enabled: Bool = true) -> some View {
        modifier(CandlelightGlowDecorator(enabled: enabled))
    }

    func arcaneBackdrop(starSeed: UInt64 = 42, showStarMap: Bool = true) -> some View {
        modifier(ArcaneBackdropDecorator(starSeed: starSeed, showStarMap: showStarMap))
    }
}
