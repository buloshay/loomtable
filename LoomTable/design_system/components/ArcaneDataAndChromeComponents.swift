//
//  ArcaneDataAndChromeComponents.swift
//  LoomTable
//
//  【职责说明】：提供非标列表行、数值徽章、刻度生命条、星盘空状态、自定义顶部栏、底部浮空 Tab 栏以及撤销/轻提示/火漆确认浮层。
//  【设计模式】：非标 UI 组件族 + 观察/路由浮层渲染器。
//  【设计原则】：遵循单一职责原则 (SRP) 与全面定制化 UI 红线（替代系统默认 NavigationBar / TabBar / Alert）。
//

import SwiftUI

/// 【职责说明】：带左侧纹章徽记、标题副标题、尾部状态区及黄铜微线的非标列表行。
/// 【设计模式】：复合展示控件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ArcaneListRow<Trailing: View>: View {
    @Environment(\.arcaneTheme) private var theme
    public let emblem: ArcaneEmblem
    public let accentColor: Color?
    public let title: String
    public let subtitle: String
    private let trailing: Trailing

    public init(
        emblem: ArcaneEmblem,
        accentColor: Color? = nil,
        title: String,
        subtitle: String,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.emblem = emblem
        self.accentColor = accentColor
        self.title = title
        self.subtitle = subtitle
        self.trailing = trailing()
    }

    public init(
        emblem: ArcaneEmblem,
        accentColor: Color? = nil,
        title: String,
        subtitle: String
    ) where Trailing == EmptyView {
        self.emblem = emblem
        self.accentColor = accentColor
        self.title = title
        self.subtitle = subtitle
        self.trailing = EmptyView()
    }

    public var body: some View {
        HStack(spacing: 12) {
            ArcaneSigilCanvas(emblem: emblem, accentColor: accentColor)
                .frame(width: 38, height: 38)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(ArcaneTypography.cardTitle)
                    .foregroundStyle(theme.primaryText)
                    .lineLimit(1)
                Text(subtitle)
                    .font(ArcaneTypography.captionNote)
                    .foregroundStyle(theme.secondaryText)
                    .lineLimit(2)
            }

            Spacer(minLength: 8)
            trailing
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(theme.cardSurface.opacity(0.85))
        .clipShape(RoundedRectangle(cornerRadius: ArcaneMetrics.radiusSmall + 4, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: ArcaneMetrics.radiusSmall + 4, style: .continuous)
                .stroke((accentColor ?? theme.brassBorderStroke).opacity(0.38), lineWidth: 1)
        }
    }
}

/// 【职责说明】：盾形/菱形奥术数值徽章，展示属性名称、主分数与规则计算出的调整值。
/// 【设计模式】：原子数据展示控件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ArcaneStatBadge: View {
    @Environment(\.arcaneTheme) private var theme
    public let title: String
    public let scoreText: String
    public let evaluationText: String
    public let isHighlighted: Bool

    public init(
        title: String,
        scoreText: String,
        evaluationText: String,
        isHighlighted: Bool = false
    ) {
        self.title = title
        self.scoreText = scoreText
        self.evaluationText = evaluationText
        self.isHighlighted = isHighlighted
    }

    public var body: some View {
        VStack(spacing: 4) {
            Text(title)
                .font(ArcaneTypography.microRune)
                .foregroundStyle(isHighlighted ? theme.brassBrightHighlight : theme.secondaryText)
                .lineLimit(1)

            Text(scoreText)
                .font(ArcaneTypography.numericMedium)
                .foregroundStyle(theme.primaryText)

            Text(evaluationText)
                .font(.system(size: 11, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(isHighlighted ? theme.textOnBrassButton : theme.brassBrightHighlight)
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(isHighlighted ? theme.brassPrimary : theme.brassPrimary.opacity(0.14))
                .clipShape(Capsule())
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .padding(.horizontal, 6)
        .background(theme.inputSlotBackground)
        .clipShape(RoundedRectangle(cornerRadius: ArcaneMetrics.radiusSmall + 3, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: ArcaneMetrics.radiusSmall + 3, style: .continuous)
                .stroke(
                    isHighlighted ? theme.brassBrightHighlight.opacity(0.85) : theme.brassBorderStroke.opacity(0.35),
                    lineWidth: isHighlighted ? 1.4 : 1.0
                )
        }
    }
}

/// 【职责说明】：带黄铜刻度线与临时护盾层的非标生命条。
/// 【设计模式】：原子数据展示控件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ArcaneHealthBar: View {
    @Environment(\.arcaneTheme) private var theme
    public let currentHP: Int
    public let maxHP: Int
    public let temporaryHP: Int
    public let compact: Bool

    public init(currentHP: Int, maxHP: Int, temporaryHP: Int = 0, compact: Bool = false) {
        self.currentHP = currentHP
        self.maxHP = max(1, maxHP)
        self.temporaryHP = max(0, temporaryHP)
        self.compact = compact
    }

    private var ratio: Double {
        min(1.0, max(0.0, Double(currentHP) / Double(maxHP)))
    }

    private var barColor: Color {
        if ratio <= 0.30 {
            return theme.waxSealCrimson
        } else if ratio <= 0.60 {
            return theme.candleAccent
        } else {
            return theme.emeraldSuccess
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            if !compact {
                HStack {
                    Text("生命值 HP")
                        .font(ArcaneTypography.microRune)
                        .foregroundStyle(theme.secondaryText)
                    Spacer()
                    HStack(spacing: 4) {
                        Text("\(currentHP) / \(maxHP)")
                            .font(ArcaneTypography.numericSmall)
                            .foregroundStyle(ratio <= 0.30 ? theme.waxSealCrimson : theme.primaryText)
                        if temporaryHP > 0 {
                            Text("+\(temporaryHP) 护盾")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.astralIndigo)
                        }
                    }
                }
            }

            GeometryReader { geo in
                let width = geo.size.width
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(theme.inputSlotBackground)

                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [barColor.opacity(0.85), barColor],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(0, width * ratio))
                        .animation(ArcaneMetrics.mechanicalSpring, value: ratio)

                    // 等分黄铜刻度线
                    HStack(spacing: 0) {
                        ForEach(0..<4, id: \.self) { idx in
                            Spacer()
                            if idx < 3 {
                                Rectangle()
                                    .fill(theme.canvasBackground.opacity(0.45))
                                    .frame(width: 1)
                            }
                        }
                        Spacer()
                    }
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .stroke(theme.brassBorderStroke.opacity(0.55), lineWidth: 1)
                }
            }
            .frame(height: compact ? 7 : 11)
        }
    }
}

/// 【职责说明】：程序化星盘与多面骰插画驱动的空状态引导组件。
/// 【设计模式】：可复用复合状态组件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ArcaneEmptyState: View {
    @Environment(\.arcaneTheme) private var theme
    public let title: String
    public let message: String
    public let dieKind: DieKind
    public let primaryActionTitle: String?
    public let primaryActionIdentifier: String?
    public let primaryAction: (() -> Void)?
    public let secondaryActionTitle: String?
    public let secondaryActionIdentifier: String?
    public let secondaryAction: (() -> Void)?

    public init(
        title: String,
        message: String,
        dieKind: DieKind = .d20,
        primaryActionTitle: String? = nil,
        primaryActionIdentifier: String? = nil,
        primaryAction: (() -> Void)? = nil,
        secondaryActionTitle: String? = nil,
        secondaryActionIdentifier: String? = nil,
        secondaryAction: (() -> Void)? = nil
    ) {
        self.title = title
        self.message = message
        self.dieKind = dieKind
        self.primaryActionTitle = primaryActionTitle
        self.primaryActionIdentifier = primaryActionIdentifier
        self.primaryAction = primaryAction
        self.secondaryActionTitle = secondaryActionTitle
        self.secondaryActionIdentifier = secondaryActionIdentifier
        self.secondaryAction = secondaryAction
    }

    public var body: some View {
        ArcaneCard(showContourBackdrop: true, contourSeed: 313, showCandleGlow: true, padding: 24) {
            VStack(spacing: 16) {
                ZStack {
                    AstrolabeCompassCanvas(rotationDegrees: 24)
                        .frame(width: 112, height: 112)
                    PolyhedralDiceCanvas(dieKind: dieKind, faceLabel: dieKind.label)
                        .frame(width: 48, height: 48)
                }

                VStack(spacing: 6) {
                    Text(title)
                        .font(ArcaneTypography.pageTitle)
                        .foregroundStyle(theme.primaryText)
                        .multilineTextAlignment(.center)

                    Text(message)
                        .font(ArcaneTypography.bodyNarrative)
                        .foregroundStyle(theme.secondaryText)
                        .multilineTextAlignment(.center)
                }

                VStack(spacing: 10) {
                    if let primaryActionTitle, let primaryAction {
                        ArcaneButton(primaryActionTitle, systemImage: "sparkles", variant: .brassPrimary, fullWidth: true, action: primaryAction)
                            .modifier(EmptyButtonIDModifier(id: primaryActionIdentifier))
                    }
                    if let secondaryActionTitle, let secondaryAction {
                        ArcaneButton(secondaryActionTitle, systemImage: "book.pages", variant: .parchmentSecondary, fullWidth: true, action: secondaryAction)
                            .modifier(EmptyButtonIDModifier(id: secondaryActionIdentifier))
                    }
                }
                .padding(.top, 4)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

private struct EmptyButtonIDModifier: ViewModifier {
    let id: String?
    func body(content: Content) -> some View {
        if let id { content.accessibilityIdentifier(id) } else { content }
    }
}

/// 【职责说明】：自定义顶部星图导航栏与 Sheet 页眉，替代原生平庸导航条。
/// 【设计模式】：导航栏外观组件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ArcaneTopBar<Trailing: View>: View {
    @Environment(\.arcaneTheme) private var theme
    public let title: String
    public let subtitle: String?
    public let onBack: (() -> Void)?
    private let trailing: Trailing

    public init(
        title: String,
        subtitle: String? = nil,
        onBack: (() -> Void)? = nil,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.title = title
        self.subtitle = subtitle
        self.onBack = onBack
        self.trailing = trailing()
    }

    public init(
        title: String,
        subtitle: String? = nil,
        onBack: (() -> Void)? = nil
    ) where Trailing == EmptyView {
        self.title = title
        self.subtitle = subtitle
        self.onBack = onBack
        self.trailing = EmptyView()
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                if let onBack {
                    Button(action: onBack) {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 13, weight: .bold))
                            Text("返回")
                                .font(ArcaneTypography.captionNote.weight(.semibold))
                        }
                        .foregroundStyle(theme.brassBrightHighlight)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(theme.cardSurface)
                        .clipShape(Capsule())
                        .overlay {
                            Capsule().stroke(theme.brassBorderStroke.opacity(0.5), lineWidth: 1)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("nav.backButton")
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(ArcaneTypography.pageTitle)
                        .foregroundStyle(theme.primaryText)
                        .lineLimit(1)
                    if let subtitle, !subtitle.isEmpty {
                        Text(subtitle)
                            .font(ArcaneTypography.microRune)
                            .foregroundStyle(theme.brassPrimary)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 8)
                trailing
            }
            .padding(.horizontal, ArcaneMetrics.spacingM)
            .padding(.vertical, 10)
            .background(theme.navigationBarBackground.opacity(0.92))

            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [.clear, theme.brassBorderStroke.opacity(0.6), .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 1)
        }
    }
}

/// 【职责说明】：自定义浮空黄铜星盘底部 Tab 栏，全面替代系统标准 `TabView` 底部栏。
/// 【设计模式】：自定义导航组件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ArcaneTabBar: View {
    @Environment(\.arcaneTheme) private var theme
    @Namespace private var tabNamespace

    @Binding public var selectedTab: MainTab
    public let onSelectTab: (MainTab) -> Void

    public init(selectedTab: Binding<MainTab>, onSelectTab: @escaping (MainTab) -> Void) {
        self._selectedTab = selectedTab
        self.onSelectTab = onSelectTab
    }

    public var body: some View {
        HStack(spacing: 4) {
            ForEach(MainTab.allCases) { tab in
                let isSelected = selectedTab == tab
                Button {
                    withAnimation(ArcaneMetrics.mechanicalSpring) {
                        onSelectTab(tab)
                    }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tab.systemSymbol)
                            .font(.system(size: 15, weight: isSelected ? .bold : .medium))
                        Text(tab.title)
                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }
                    .foregroundStyle(isSelected ? theme.textOnBrassButton : theme.secondaryText)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background {
                        if isSelected {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [theme.brassBrightHighlight, theme.brassPrimary],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .matchedGeometryEffect(id: "ArcaneMainTabPill", in: tabNamespace)
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("tab.\(tab.rawValue)")
            }
        }
        .padding(6)
        .background(theme.navigationBarBackground.opacity(0.96))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .arcaneBrassBorder(cornerRadius: 18, showCornerFlourish: false)
        .shadow(color: theme.cardShadowColor, radius: 14, y: 6)
        .padding(.horizontal, ArcaneMetrics.spacingM)
        .padding(.bottom, 6)
    }
}

/// 【职责说明】：全局浮层组件集：底部可撤销命令横幅、顶部奥术轻提示条、自定义火漆确认对话框（完全替代系统 `.alert`）。
/// 【设计模式】：浮层组件族。
/// 【设计原则】：遵循单一职责原则 (SRP) 与非标视觉红线。
public struct ArcaneUndoBar: View {
    @Environment(\.arcaneTheme) private var theme
    public let title: String
    public let onUndo: () -> Void
    public let onDismiss: () -> Void

    public init(title: String, onUndo: @escaping () -> Void, onDismiss: @escaping () -> Void) {
        self.title = title
        self.onUndo = onUndo
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(theme.brassBrightHighlight)

            Text(title)
                .font(ArcaneTypography.captionNote.weight(.medium))
                .foregroundStyle(theme.primaryText)
                .lineLimit(2)

            Spacer(minLength: 6)

            Button(action: onUndo) {
                Text("撤销")
                    .font(ArcaneTypography.captionNote.weight(.bold))
                    .foregroundStyle(theme.textOnBrassButton)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(theme.brassPrimary)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("global.undoBannerButton")

            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(theme.mutedText)
                    .padding(6)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(theme.cardElevatedSurface)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .arcaneBrassBorder(cornerRadius: 14, showCornerFlourish: false)
        .shadow(color: theme.cardShadowColor, radius: 10, y: 4)
        .padding(.horizontal, ArcaneMetrics.spacingM)
    }
}

public struct ArcaneToastBanner: View {
    @Environment(\.arcaneTheme) private var theme
    public let toast: ToastPayload
    public let onDismiss: () -> Void

    public init(toast: ToastPayload, onDismiss: @escaping () -> Void) {
        self.toast = toast
        self.onDismiss = onDismiss
    }

    private var toneColor: Color {
        switch toast.tone {
        case .arcaneBrass: return theme.brassBrightHighlight
        case .emeraldSuccess: return theme.emeraldSuccess
        case .crimsonAlert: return theme.waxSealCrimson
        }
    }

    public var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(toneColor)
                .frame(width: 8, height: 8)
            Text(toast.message)
                .font(ArcaneTypography.captionNote.weight(.semibold))
                .foregroundStyle(theme.primaryText)
                .lineLimit(2)
            Spacer()
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(theme.mutedText)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(theme.cardElevatedSurface.opacity(0.96))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(toneColor.opacity(0.7), lineWidth: 1.1)
        }
        .shadow(color: theme.cardShadowColor, radius: 8, y: 4)
        .padding(.horizontal, ArcaneMetrics.spacingM)
    }
}

public struct ArcaneConfirmDialog: View {
    @Environment(\.arcaneTheme) private var theme
    public let payload: ConfirmDialogPayload
    public let onCancel: () -> Void

    public init(payload: ConfirmDialogPayload, onCancel: @escaping () -> Void) {
        self.payload = payload
        self.onCancel = onCancel
    }

    public var body: some View {
        ZStack {
            Color.black.opacity(0.62)
                .ignoresSafeArea()
                .onTapGesture(perform: onCancel)

            ArcaneCard(
                accentColor: payload.isDestructive ? theme.waxSealCrimson : theme.brassPrimary,
                showContourBackdrop: true,
                contourSeed: 509,
                showCandleGlow: true,
                padding: 22
            ) {
                VStack(spacing: 16) {
                    WaxSealCanvas(
                        sealColor: payload.isDestructive ? theme.waxSealCrimson : theme.brassPrimary,
                        emblem: payload.isDestructive ? .waxSeal : .astrolabe
                    )
                    .frame(width: 60, height: 60)

                    VStack(spacing: 8) {
                        Text(payload.title)
                            .font(ArcaneTypography.pageTitle)
                            .foregroundStyle(theme.primaryText)
                            .multilineTextAlignment(.center)

                        Text(payload.message)
                            .font(ArcaneTypography.bodyNarrative)
                            .foregroundStyle(theme.secondaryText)
                            .multilineTextAlignment(.center)
                    }

                    HStack(spacing: 12) {
                        ArcaneButton(payload.cancelTitle, variant: .parchmentSecondary, fullWidth: true, action: onCancel)
                            .accessibilityIdentifier("confirmDialog.cancelButton")

                        ArcaneButton(
                            payload.confirmTitle,
                            systemImage: payload.isDestructive ? "trash" : "checkmark",
                            variant: payload.isDestructive ? .crimsonDestructive : .brassPrimary,
                            fullWidth: true
                        ) {
                            payload.onConfirm()
                        }
                        .accessibilityIdentifier("confirmDialog.confirmButton")
                    }
                }
            }
            .padding(.horizontal, 28)
        }
    }
}
