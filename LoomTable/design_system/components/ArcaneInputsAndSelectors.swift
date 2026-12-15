//
//  ArcaneInputsAndSelectors.swift
//  LoomTable
//
//  【职责说明】：提供自定义凹槽文本输入、多行手札编辑器、黄铜滑动分段器、切角符文标签与步进调节拨轮。
//  【设计模式】：自定义非标控件组件库。
//  【设计原则】：遵循单一职责原则 (SRP) 与非标设计红线（使用 `.plain` 彻底屏蔽默认系统边框，完全自绘容器）。
//

import SwiftUI

/// 【职责说明】：羊皮纸凹槽单行输入框，聚焦时点亮黄铜边框并展示辅助错误或说明文字。
/// 【设计模式】：自定义输入控件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ArcaneTextField: View {
    @Environment(\.arcaneTheme) private var theme
    @FocusState private var isFocused: Bool

    public let label: String
    public let placeholder: String
    @Binding public var text: String
    public let systemImage: String?
    public let errorMessage: String?
    public let inputIdentifier: String?

    public init(
        label: String,
        placeholder: String,
        text: Binding<String>,
        systemImage: String? = nil,
        errorMessage: String? = nil,
        inputIdentifier: String? = nil
    ) {
        self.label = label
        self.placeholder = placeholder
        self._text = text
        self.systemImage = systemImage
        self.errorMessage = errorMessage
        self.inputIdentifier = inputIdentifier
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if !label.isEmpty {
                Text(label)
                    .font(ArcaneTypography.captionNote.weight(.semibold))
                    .foregroundStyle(theme.secondaryText)
            }

            HStack(spacing: 10) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 14))
                        .foregroundStyle(isFocused ? theme.brassBrightHighlight : theme.mutedText)
                }

                TextField(placeholder, text: $text)
                    .textFieldStyle(.plain)
                    .font(ArcaneTypography.bodyNarrative)
                    .foregroundStyle(theme.primaryText)
                    .focused($isFocused)
                    .modifier(OptionalAccessibilityIDModifier(identifier: inputIdentifier))

                if !text.isEmpty {
                    Button {
                        text = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(theme.mutedText)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 11)
            .background(theme.inputSlotBackground)
            .clipShape(RoundedRectangle(cornerRadius: ArcaneMetrics.radiusSmall + 2, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: ArcaneMetrics.radiusSmall + 2, style: .continuous)
                    .stroke(borderColor, lineWidth: isFocused ? 1.6 : 1.0)
            }
            .animation(ArcaneMetrics.parchmentEase, value: isFocused)

            if let errorMessage, !errorMessage.isEmpty {
                Text(errorMessage)
                    .font(ArcaneTypography.microRune)
                    .foregroundStyle(theme.waxSealCrimson)
            }
        }
    }

    private var borderColor: Color {
        if let errorMessage, !errorMessage.isEmpty {
            return theme.waxSealCrimson
        }
        return isFocused ? theme.brassBrightHighlight : theme.brassBorderStroke.opacity(0.45)
    }
}

/// 【职责说明】：羊皮纸多行长文编辑器，用于战役梗概、人物背景与团务日志正文撰写。
/// 【设计模式】：自定义输入控件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ArcaneTextEditor: View {
    @Environment(\.arcaneTheme) private var theme
    @FocusState private var isFocused: Bool

    public let label: String
    public let placeholder: String
    @Binding public var text: String
    public let minHeight: CGFloat
    public let inputIdentifier: String?

    public init(
        label: String,
        placeholder: String,
        text: Binding<String>,
        minHeight: CGFloat = 100,
        inputIdentifier: String? = nil
    ) {
        self.label = label
        self.placeholder = placeholder
        self._text = text
        self.minHeight = minHeight
        self.inputIdentifier = inputIdentifier
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if !label.isEmpty {
                Text(label)
                    .font(ArcaneTypography.captionNote.weight(.semibold))
                    .foregroundStyle(theme.secondaryText)
            }

            ZStack(alignment: .topLeading) {
                if text.isEmpty {
                    Text(placeholder)
                        .font(ArcaneTypography.bodyNarrative)
                        .foregroundStyle(theme.mutedText)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .allowsHitTesting(false)
                }

                TextEditor(text: $text)
                    .scrollContentBackground(.hidden)
                    .font(ArcaneTypography.bodyNarrative)
                    .foregroundStyle(theme.primaryText)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .frame(minHeight: minHeight)
                    .focused($isFocused)
                    .modifier(OptionalAccessibilityIDModifier(identifier: inputIdentifier))
            }
            .background(theme.inputSlotBackground)
            .clipShape(RoundedRectangle(cornerRadius: ArcaneMetrics.radiusSmall + 2, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: ArcaneMetrics.radiusSmall + 2, style: .continuous)
                    .stroke(
                        isFocused ? theme.brassBrightHighlight : theme.brassBorderStroke.opacity(0.45),
                        lineWidth: isFocused ? 1.6 : 1.0
                    )
            }
        }
    }
}

/// 【职责说明】：黄铜滑块分段控制器，替代系统 `Picker(.segmented)`。
/// 【设计模式】：自定义选择器控件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ArcaneSegmentedControl<Option: Hashable & Identifiable>: View {
    @Environment(\.arcaneTheme) private var theme
    @Namespace private var pillNamespace

    public let options: [Option]
    @Binding public var selection: Option
    public let titleProvider: (Option) -> String

    public init(
        options: [Option],
        selection: Binding<Option>,
        titleProvider: @escaping (Option) -> String
    ) {
        self.options = options
        self._selection = selection
        self.titleProvider = titleProvider
    }

    public var body: some View {
        HStack(spacing: 4) {
            ForEach(options) { option in
                let isSelected = option == selection
                Button {
                    withAnimation(ArcaneMetrics.mechanicalSpring) {
                        selection = option
                    }
                } label: {
                    Text(titleProvider(option))
                        .font(ArcaneTypography.captionNote.weight(isSelected ? .bold : .medium))
                        .foregroundStyle(isSelected ? theme.textOnBrassButton : theme.secondaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .padding(.horizontal, 6)
                        .background {
                            if isSelected {
                                RoundedRectangle(cornerRadius: ArcaneMetrics.radiusSmall, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [theme.brassBrightHighlight, theme.brassPrimary],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    .matchedGeometryEffect(id: "ArcaneSegPill", in: pillNamespace)
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(theme.inputSlotBackground)
        .clipShape(RoundedRectangle(cornerRadius: ArcaneMetrics.radiusSmall + 3, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: ArcaneMetrics.radiusSmall + 3, style: .continuous)
                .stroke(theme.brassBorderStroke.opacity(0.45), lineWidth: 1.0)
        }
    }
}

/// 【职责说明】：切角符文标签，可用于只读状态徽章或交互筛选开关。
/// 【设计模式】：可复用原子控件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ArcaneChipTag: View {
    @Environment(\.arcaneTheme) private var theme
    public let title: String
    public let systemImage: String?
    public let tintColor: Color?
    public let isSelected: Bool
    public let onTap: (() -> Void)?

    public init(
        _ title: String,
        systemImage: String? = nil,
        tintColor: Color? = nil,
        isSelected: Bool = false,
        onTap: (() -> Void)? = nil
    ) {
        self.title = title
        self.systemImage = systemImage
        self.tintColor = tintColor
        self.isSelected = isSelected
        self.onTap = onTap
    }

    public var body: some View {
        let activeColor = tintColor ?? theme.brassPrimary
        let content = HStack(spacing: 5) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 10, weight: .bold))
            }
            Text(title)
                .font(ArcaneTypography.microRune)
                .lineLimit(1)
        }
        .foregroundStyle(isSelected ? theme.textOnBrassButton : activeColor)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(isSelected ? activeColor : activeColor.opacity(0.14))
        .clipShape(Capsule())
        .overlay {
            Capsule()
                .stroke(activeColor.opacity(isSelected ? 0.9 : 0.45), lineWidth: 0.9)
        }

        if let onTap {
            Button(action: onTap) {
                content
            }
            .buttonStyle(.plain)
        } else {
            content
        }
    }
}

/// 【职责说明】：黄铜圆形拨轮步进器，用于角色属性、等级、HP 上限等数值精细增减。
/// 【设计模式】：自定义表单步进控件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ArcaneStepper: View {
    @Environment(\.arcaneTheme) private var theme
    public let title: String
    public let subtitle: String?
    @Binding public var value: Int
    public let range: ClosedRange<Int>
    public let step: Int

    public init(
        title: String,
        subtitle: String? = nil,
        value: Binding<Int>,
        range: ClosedRange<Int>,
        step: Int = 1
    ) {
        self.title = title
        self.subtitle = subtitle
        self._value = value
        self.range = range
        self.step = max(1, step)
    }

    public var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(ArcaneTypography.bodyNarrative.weight(.medium))
                    .foregroundStyle(theme.primaryText)
                if let subtitle {
                    Text(subtitle)
                        .font(ArcaneTypography.microRune)
                        .foregroundStyle(theme.brassPrimary)
                }
            }

            Spacer()

            HStack(spacing: 10) {
                stepCircleButton(symbol: "minus", enabled: value - step >= range.lowerBound) {
                    value = max(range.lowerBound, value - step)
                }

                Text("\(value)")
                    .font(ArcaneTypography.numericMedium)
                    .foregroundStyle(theme.primaryText)
                    .frame(minWidth: 34)
                    .multilineTextAlignment(.center)

                stepCircleButton(symbol: "plus", enabled: value + step <= range.upperBound) {
                    value = min(range.upperBound, value + step)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(theme.inputSlotBackground)
        .clipShape(RoundedRectangle(cornerRadius: ArcaneMetrics.radiusSmall + 2, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: ArcaneMetrics.radiusSmall + 2, style: .continuous)
                .stroke(theme.brassBorderStroke.opacity(0.35), lineWidth: 1)
        }
    }

    private func stepCircleButton(symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(enabled ? theme.textOnBrassButton : theme.mutedText)
                .frame(width: 30, height: 30)
                .background(enabled ? theme.brassPrimary : theme.cardSurface)
                .clipShape(Circle())
                .overlay {
                    Circle().stroke(theme.brassBorderStroke.opacity(0.6), lineWidth: 1)
                }
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }
}

/// 【职责说明】：黄铜自定义拨动开关行，替代系统裸 Toggle 外观。
/// 【设计模式】：自定义选择器。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ArcaneToggleRow: View {
    @Environment(\.arcaneTheme) private var theme
    public let title: String
    public let subtitle: String?
    public let systemImage: String?
    @Binding public var isOn: Bool

    public init(
        title: String,
        subtitle: String? = nil,
        systemImage: String? = nil,
        isOn: Binding<Bool>
    ) {
        self.title = title
        self.subtitle = subtitle
        self.systemImage = systemImage
        self._isOn = isOn
    }

    public var body: some View {
        Button {
            withAnimation(ArcaneMetrics.mechanicalSpring) {
                isOn.toggle()
            }
        } label: {
            HStack(spacing: 12) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 16))
                        .foregroundStyle(isOn ? theme.brassBrightHighlight : theme.mutedText)
                        .frame(width: 24)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(ArcaneTypography.bodyNarrative.weight(.medium))
                        .foregroundStyle(theme.primaryText)
                    if let subtitle {
                        Text(subtitle)
                            .font(ArcaneTypography.captionNote)
                            .foregroundStyle(theme.secondaryText)
                    }
                }

                Spacer()

                ZStack(alignment: isOn ? .trailing : .leading) {
                    Capsule()
                        .fill(isOn ? theme.brassPrimary.opacity(0.35) : theme.inputSlotBackground)
                        .frame(width: 50, height: 28)
                        .overlay {
                            Capsule().stroke(isOn ? theme.brassBrightHighlight : theme.brassBorderStroke.opacity(0.45), lineWidth: 1.1)
                        }

                    Circle()
                        .fill(isOn ? theme.brassBrightHighlight : theme.mutedText)
                        .frame(width: 22, height: 22)
                        .padding(3)
                        .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(theme.cardSurface.opacity(0.65))
            .clipShape(RoundedRectangle(cornerRadius: ArcaneMetrics.radiusSmall + 2, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: ArcaneMetrics.radiusSmall + 2, style: .continuous)
                    .stroke(theme.brassBorderStroke.opacity(0.35), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
    }
}

private struct OptionalAccessibilityIDModifier: ViewModifier {
    let identifier: String?
    func body(content: Content) -> some View {
        if let identifier {
            content.accessibilityIdentifier(identifier)
        } else {
            content
        }
    }
}
