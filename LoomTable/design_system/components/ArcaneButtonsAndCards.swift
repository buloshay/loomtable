//
//  ArcaneButtonsAndCards.swift
//  LoomTable
//
//  【职责说明】：提供「星图羊皮纸」非标按钮、黄铜羊皮纸卡片、卷首区块标题与黄铜星辰分割线。
//  【设计模式】：组合装饰器与抽象主题工厂消费端。
//  【设计原则】：遵循单一职责原则 (SRP) 与非标视觉红线（禁止裸用系统默认外观控件）。
//

import SwiftUI

/// 【职责说明】：奥术桌台按钮四种视觉变体。
/// 【设计模式】：策略配置枚举。
/// 【设计原则】：遵循开闭原则 (OCP)。
public enum ArcaneButtonVariant: Sendable {
    /// 黄铜锻造主按钮（带金属光泽渐变与双线内框）
    case brassPrimary
    /// 羊皮纸次级按钮（温润底色 + 黄铜描边）
    case parchmentSecondary
    /// 幽灵轮廓按钮（透明底 + 细黄铜线框）
    case ghostOutline
    /// 朱砂火漆危险按钮（用于删除等不可逆或重大操作）
    case crimsonDestructive
}

/// 【职责说明】：机械阻尼按压效果的自定义 ButtonStyle，提供微缩与亮度反馈。
/// 【设计模式】：策略化 ButtonStyle。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ArcaneMechanicalButtonStyle: ButtonStyle {
    @Environment(\.arcaneTheme) private var theme
    @Environment(\.isEnabled) private var isEnabled

    public let variant: ArcaneButtonVariant
    public let fullWidth: Bool
    public let compact: Bool

    public init(variant: ArcaneButtonVariant, fullWidth: Bool = false, compact: Bool = false) {
        self.variant = variant
        self.fullWidth = fullWidth
        self.compact = compact
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(compact ? ArcaneTypography.captionNote.weight(.semibold) : ArcaneTypography.bodyNarrative.weight(.semibold))
            .foregroundStyle(foregroundColor)
            .padding(.horizontal, compact ? 12 : 18)
            .padding(.vertical, compact ? 8 : 12)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .frame(minHeight: compact ? 36 : ArcaneMetrics.minTouchTarget)
            .background(backgroundLayer(isPressed: configuration.isPressed))
            .clipShape(RoundedRectangle(cornerRadius: ArcaneMetrics.radiusSmall + 2, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: ArcaneMetrics.radiusSmall + 2, style: .continuous)
                    .stroke(borderColor, lineWidth: 1.2)
            }
            .overlay {
                if variant == .brassPrimary || variant == .crimsonDestructive {
                    RoundedRectangle(cornerRadius: ArcaneMetrics.radiusSmall, style: .continuous)
                        .stroke(Color.white.opacity(0.22), lineWidth: 0.7)
                        .padding(2.5)
                        .allowsHitTesting(false)
                }
            }
            .shadow(color: shadowColor(isPressed: configuration.isPressed), radius: configuration.isPressed ? 2 : 6, y: configuration.isPressed ? 1 : 3)
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .opacity(isEnabled ? 1.0 : 0.45)
            .animation(ArcaneMetrics.mechanicalSpring, value: configuration.isPressed)
    }

    private var foregroundColor: Color {
        switch variant {
        case .brassPrimary:
            return theme.textOnBrassButton
        case .parchmentSecondary:
            return theme.primaryText
        case .ghostOutline:
            return theme.brassBrightHighlight
        case .crimsonDestructive:
            return ArcaneColorPalette.inkIvoryPrimary
        }
    }

    @ViewBuilder
    private func backgroundLayer(isPressed: Bool) -> some View {
        switch variant {
        case .brassPrimary:
            LinearGradient(
                colors: isPressed
                    ? [theme.brassPrimary.opacity(0.88), ArcaneColorPalette.brassAntique]
                    : [theme.brassBrightHighlight, theme.brassPrimary],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .parchmentSecondary:
            theme.cardElevatedSurface
                .opacity(isPressed ? 0.8 : 1.0)
        case .ghostOutline:
            theme.cardSurface.opacity(isPressed ? 0.55 : 0.25)
        case .crimsonDestructive:
            LinearGradient(
                colors: isPressed
                    ? [ArcaneColorPalette.waxCrimson, ArcaneColorPalette.waxCrimson.opacity(0.8)]
                    : [theme.waxSealCrimson, ArcaneColorPalette.waxCrimson],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }

    private var borderColor: Color {
        switch variant {
        case .brassPrimary: return theme.brassBrightHighlight.opacity(0.9)
        case .parchmentSecondary: return theme.brassBorderStroke.opacity(0.7)
        case .ghostOutline: return theme.brassBorderStroke.opacity(0.65)
        case .crimsonDestructive: return ArcaneColorPalette.waxCrimsonBright.opacity(0.8)
        }
    }

    private func shadowColor(isPressed: Bool) -> Color {
        switch variant {
        case .ghostOutline: return .clear
        default: return theme.cardShadowColor.opacity(isPressed ? 0.4 : 0.9)
        }
    }
}

/// 【职责说明】：「织局」非标奥术按钮组件，支持可选左侧图标、多面骰小徽标与多感官触发。
/// 【设计模式】：外观包装视图组件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ArcaneButton: View {
    public let title: String
    public let systemImage: String?
    public let variant: ArcaneButtonVariant
    public let fullWidth: Bool
    public let compact: Bool
    public let action: () -> Void

    public init(
        _ title: String,
        systemImage: String? = nil,
        variant: ArcaneButtonVariant = .brassPrimary,
        fullWidth: Bool = false,
        compact: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.variant = variant
        self.fullWidth = fullWidth
        self.compact = compact
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: compact ? 12 : 14, weight: .semibold))
                }
                Text(title)
                    .lineLimit(1)
            }
        }
        .buttonStyle(ArcaneMechanicalButtonStyle(variant: variant, fullWidth: fullWidth, compact: compact))
    }
}

/// 【职责说明】：「星图羊皮纸」核心容器卡片，集成羊皮纸肌理、黄铜雕花饰角、可选等高线背景与烛光暖晕。
/// 【设计模式】：装饰器消费容器 (Decorator Consumer)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)。
public struct ArcaneCard<Content: View>: View {
    @Environment(\.arcaneTheme) private var theme
    public let accentColor: Color?
    public let showContourBackdrop: Bool
    public let contourSeed: UInt64
    public let showCandleGlow: Bool
    public let padding: CGFloat
    private let content: Content

    public init(
        accentColor: Color? = nil,
        showContourBackdrop: Bool = false,
        contourSeed: UInt64 = 77,
        showCandleGlow: Bool = false,
        padding: CGFloat = ArcaneMetrics.spacingM,
        @ViewBuilder content: () -> Content
    ) {
        self.accentColor = accentColor
        self.showContourBackdrop = showContourBackdrop
        self.contourSeed = contourSeed
        self.showCandleGlow = showCandleGlow
        self.padding = padding
        self.content = content()
    }

    public var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                ZStack {
                    theme.cardSurface
                        .modifier(ParchmentGrainDecorator(intensityScale: 0.8))

                    if showContourBackdrop {
                        ContourMapCanvas(
                            seed: contourSeed,
                            lineColorOverride: accentColor,
                            opacity: 0.22
                        )
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: ArcaneMetrics.radiusCard, style: .continuous))
            .arcaneCandlelightGlow(enabled: showCandleGlow)
            .arcaneBrassBorder(
                cornerRadius: ArcaneMetrics.radiusCard,
                accentOverride: accentColor,
                showCornerFlourish: true
            )
            .shadow(color: theme.cardShadowColor, radius: 8, x: 0, y: 4)
    }
}

/// 【职责说明】：手抄本风格区块标题栏，带左右星象线饰与可选右侧操作区。
/// 【设计模式】：纯表现层组件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ArcaneSectionHeader<Trailing: View>: View {
    @Environment(\.arcaneTheme) private var theme
    public let title: String
    public let subtitle: String?
    private let trailing: Trailing

    public init(
        _ title: String,
        subtitle: String? = nil,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.title = title
        self.subtitle = subtitle
        self.trailing = trailing()
    }

    public init(
        _ title: String,
        subtitle: String? = nil
    ) where Trailing == EmptyView {
        self.title = title
        self.subtitle = subtitle
        self.trailing = EmptyView()
    }

    public var body: some View {
        HStack(alignment: .center, spacing: 10) {
            Rectangle()
                .fill(theme.brassPrimary)
                .frame(width: 3, height: 18)
                .clipShape(Capsule())

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(ArcaneTypography.sectionHeader)
                    .foregroundStyle(theme.primaryText)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.secondaryText)
                }
            }

            Spacer(minLength: 8)
            trailing
        }
    }
}

/// 【职责说明】：中间镶嵌菱形星标节点的黄铜细线分隔符。
/// 【设计模式】：纯表现层组件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ArcaneDivider: View {
    @Environment(\.arcaneTheme) private var theme

    public init() {}

    public var body: some View {
        HStack(spacing: 10) {
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [.clear, theme.brassBorderStroke.opacity(0.55)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 1)

            Image(systemName: "sparkle")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(theme.brassPrimary.opacity(0.85))

            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [theme.brassBorderStroke.opacity(0.55), .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 1)
        }
        .padding(.vertical, 4)
    }
}
