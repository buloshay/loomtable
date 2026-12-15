//
//  DicePresetAndHistoryPanels.swift
//  LoomTable
//
//  【职责说明】：实现掷骰预设库面板（分类筛选、收藏切换、自定义预设创建编辑器）与掷骰历史战报检索回放面板（按战役/角色/时间/关键词/暴击过滤）。
//  【设计模式】：MVVM 子视图集。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸非标设计规范。
//

import SwiftUI

// MARK: - 预设库面板

/// 【职责说明】：展示内置 22 套与用户自定义收藏的常用掷骰预设库。
/// 【设计模式】：MVVM Subview。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct DicePresetsPanel: View {
    @Environment(\.arcaneTheme) private var theme
    @Bindable public var viewModel: DiceWorkbenchViewModel

    public init(viewModel: DiceWorkbenchViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            DiceSessionAnalyticsCard(rolls: viewModel.historyRolls)

            ArcaneCard(padding: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    ArcaneSectionHeader("常用预设模板库", subtitle: "点击一键填入或直接投掷") {
                        HStack(spacing: 8) {
                            ArcaneButton(
                                viewModel.onlyFavoritePresets ? "仅收藏" : "全部",
                                systemImage: viewModel.onlyFavoritePresets ? "star.fill" : "star",
                                variant: viewModel.onlyFavoritePresets ? .brassPrimary : .parchmentSecondary,
                                compact: true
                            ) {
                                viewModel.onlyFavoritePresets.toggle()
                            }

                            ArcaneButton("新建", systemImage: "plus", variant: .brassPrimary, compact: true) {
                                viewModel.editingPreset = nil
                                viewModel.isShowingPresetEditor = true
                            }
                            .accessibilityIdentifier("dice.newPresetButton")
                        }
                    }

                    // 分类横向标签条
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            categoryChip(nil, title: "全部分类")
                            ForEach(DicePresetCategory.allCases) { cat in
                                categoryChip(cat, title: cat.displayName)
                            }
                        }
                    }

                    let list = viewModel.filteredPresets
                    if list.isEmpty {
                        Text("当前筛选条件下暂无预设模板。")
                            .font(ArcaneTypography.captionNote)
                            .foregroundStyle(theme.mutedText)
                            .padding(.vertical, 10)
                    } else {
                        ForEach(list) { preset in
                            presetRow(preset)
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $viewModel.isShowingPresetEditor) {
            DicePresetEditorSheet(viewModel: viewModel)
                .environment(\.arcaneTheme, theme)
        }
    }

    private func categoryChip(_ category: DicePresetCategory?, title: String) -> some View {
        let selected = viewModel.presetCategoryFilter == category
        return Button {
            viewModel.presetCategoryFilter = category
        } label: {
            Text(title)
                .font(ArcaneTypography.microRune)
                .foregroundStyle(selected ? theme.textOnBrassButton : theme.secondaryText)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(selected ? theme.brassPrimary : theme.inputSlotBackground)
                .clipShape(Capsule())
                .overlay {
                    Capsule().stroke(theme.brassBorderStroke.opacity(selected ? 0.9 : 0.35), lineWidth: 1)
                }
        }
        .buttonStyle(.plain)
    }

    private func presetRow(_ preset: DicePreset) -> some View {
        HStack(spacing: 10) {
            Button {
                viewModel.toggleFavoritePreset(preset)
            } label: {
                Image(systemName: preset.isFavorite ? "star.fill" : "star")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(preset.isFavorite ? theme.brassBrightHighlight : theme.mutedText)
                    .frame(width: 30, height: 36)
            }
            .buttonStyle(.plain)

            Button {
                viewModel.applyPreset(preset, executeImmediately: false)
            } label: {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(preset.title)
                            .font(ArcaneTypography.cardTitle)
                            .foregroundStyle(theme.primaryText)
                            .lineLimit(1)
                        ArcaneChipTag(preset.category.displayName)
                    }
                    Text("\(preset.expression) · \(preset.subtitle)")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.secondaryText)
                        .lineLimit(2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("dice.preset.\(preset.title)")

            ArcaneButton("投掷", systemImage: "die.face.5.fill", variant: .brassPrimary, compact: true) {
                viewModel.applyPreset(preset, executeImmediately: true)
            }
            .accessibilityIdentifier("dice.presetRoll.\(preset.title)")

            if !preset.isBuiltIn {
                Button {
                    viewModel.deletePreset(preset)
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(theme.waxSealCrimson)
                        .padding(6)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(10)
        .background(theme.inputSlotBackground)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(theme.brassBorderStroke.opacity(0.32), lineWidth: 1)
        }
    }
}

/// 【职责说明】：新建或编辑自定义掷骰预设弹窗。
/// 【设计模式】：模态表单视图。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct DicePresetEditorSheet: View {
    @Environment(\.arcaneTheme) private var theme
    @Environment(\.dismiss) private var dismiss
    @Bindable public var viewModel: DiceWorkbenchViewModel

    @State private var title: String = ""
    @State private var subtitle: String = ""
    @State private var expression: String = "1d20+5"
    @State private var category: DicePresetCategory = .custom
    @State private var mode: RollMode = .normal
    @State private var sceneTag: String = "自订预设"

    public init(viewModel: DiceWorkbenchViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(title: "收藏自订骰式预设", subtitle: "PRESET ARCHIVE") {
                ArcaneButton("取消", variant: .ghostOutline, compact: true) {
                    dismiss()
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    ArcaneCard {
                        VStack(alignment: .leading, spacing: 12) {
                            ArcaneTextField(label: "预设名称", placeholder: "例如：奥术飞弹三环齐射", text: $title)
                            ArcaneTextField(label: "掷骰表达式", placeholder: "例如：5d4+5", text: $expression)
                            ArcaneTextField(label: "用途说明", placeholder: "说明触发场景或属性加值来源", text: $subtitle)
                            ArcaneTextField(label: "场景标签", placeholder: "如：法术伤害 / 陷阱豁免", text: $sceneTag)

                            VStack(alignment: .leading, spacing: 6) {
                                Text("分类归属")
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(theme.brassPrimary)
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 6) {
                                        ForEach(DicePresetCategory.allCases) { cat in
                                            let selected = category == cat
                                            Button {
                                                category = cat
                                            } label: {
                                                Text(cat.displayName)
                                                    .font(ArcaneTypography.microRune)
                                                    .foregroundStyle(selected ? theme.textOnBrassButton : theme.secondaryText)
                                                    .padding(.horizontal, 10)
                                                    .padding(.vertical, 6)
                                                    .background(selected ? theme.brassPrimary : theme.inputSlotBackground)
                                                    .clipShape(Capsule())
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                            }

                            ArcaneButton("保存至预设库", systemImage: "checkmark.seal.fill", variant: .brassPrimary, fullWidth: true) {
                                viewModel.saveCustomPreset(
                                    title: title,
                                    subtitle: subtitle,
                                    expression: expression,
                                    category: category,
                                    defaultMode: mode,
                                    sceneTag: sceneTag
                                )
                            }
                        }
                    }
                }
                .padding()
            }
        }
        .arcaneBackdrop(starSeed: 309, showStarMap: false)
        .onAppear {
            if let editing = viewModel.editingPreset {
                title = editing.title
                subtitle = editing.subtitle
                expression = editing.expression
                category = editing.category
                mode = editing.defaultMode
                sceneTag = editing.sceneTag
            } else {
                expression = viewModel.expressionInput
                title = viewModel.rollLabel
                sceneTag = viewModel.sceneTag
            }
        }
    }
}

// MARK: - 掷骰历史与战报回放面板

/// 【职责说明】：提供按战役、角色、时间、暴击与关键词检索掷骰历史，并支持完整修正值溯源展示与一键重投。
/// 【设计模式】：MVVM Subview。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct DiceHistoryPanel: View {
    @Environment(\.arcaneTheme) private var theme
    @Bindable public var viewModel: DiceWorkbenchViewModel

    public init(viewModel: DiceWorkbenchViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            DiceSessionAnalyticsCard(rolls: viewModel.historyRolls)

            ArcaneCard(padding: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    ArcaneSectionHeader("掷骰战报与溯源历史", subtitle: "共检索到 \(viewModel.historyRolls.count) 条掷骰档案")

                    ArcaneTextField(
                        label: "关键词检索",
                        placeholder: "搜索投掷人、标签、公式或场景",
                        text: Binding(
                            get: { viewModel.historyFilter.searchKeyword },
                            set: {
                                viewModel.historyFilter.searchKeyword = $0
                                viewModel.refreshHistory()
                            }
                        )
                    )

                    // 时间范围 + 暴击过滤
                    HStack(spacing: 8) {
                        ArcaneSegmentedControl(
                            options: DiceRollTimeScope.allCases,
                            selection: Binding(
                                get: { viewModel.historyFilter.timeScope },
                                set: {
                                    viewModel.historyFilter.timeScope = $0
                                    viewModel.refreshHistory()
                                }
                            )
                        ) { $0.displayName }

                        ArcaneButton(
                            "大成败",
                            systemImage: "sparkles",
                            variant: viewModel.historyFilter.onlyCriticals ? .brassPrimary : .parchmentSecondary,
                            compact: true
                        ) {
                            viewModel.historyFilter.onlyCriticals.toggle()
                            viewModel.refreshHistory()
                        }
                    }

                    // 战役与角色快速过滤条
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            campaignFilterChip(nil, title: "全部战役")
                            ForEach(viewModel.campaigns) { c in
                                campaignFilterChip(c.id, title: c.title)
                            }
                        }
                    }

                    if !viewModel.characters.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                characterFilterChip(nil, title: "全部角色")
                                ForEach(viewModel.characters) { ch in
                                    characterFilterChip(ch.id, title: ch.name)
                                }
                            }
                        }
                    }

                    if viewModel.historyRolls.isEmpty {
                        Text("暂无符合条件的掷骰记录。")
                            .font(ArcaneTypography.captionNote)
                            .foregroundStyle(theme.mutedText)
                            .padding(.vertical, 10)
                    } else {
                        ForEach(viewModel.historyRolls) { roll in
                            historyRollCard(roll)
                        }
                    }
                }
            }
        }
    }

    private func campaignFilterChip(_ id: UUID?, title: String) -> some View {
        let selected = viewModel.historyFilter.campaignId == id
        return Button {
            viewModel.historyFilter.campaignId = id
            viewModel.refreshHistory()
        } label: {
            Text(title)
                .font(ArcaneTypography.microRune)
                .foregroundStyle(selected ? theme.textOnBrassButton : theme.secondaryText)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(selected ? theme.brassPrimary : theme.inputSlotBackground)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func characterFilterChip(_ id: UUID?, title: String) -> some View {
        let selected = viewModel.historyFilter.characterId == id
        return Button {
            viewModel.historyFilter.characterId = id
            viewModel.refreshHistory()
        } label: {
            Text(title)
                .font(ArcaneTypography.microRune)
                .foregroundStyle(selected ? theme.textOnBrassButton : theme.secondaryText)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(selected ? theme.emeraldSuccess : theme.inputSlotBackground)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func historyRollCard(_ roll: DiceRoll) -> some View {
        let critColor: Color = roll.isCriticalSuccess
            ? theme.emeraldSuccess
            : (roll.isCriticalFailure ? theme.waxSealCrimson : theme.brassBrightHighlight)

        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(roll.label.isEmpty ? roll.expression : roll.label)
                            .font(ArcaneTypography.cardTitle)
                            .foregroundStyle(theme.primaryText)
                        if roll.isPrivateToGM {
                            ArcaneChipTag("暗骰", tintColor: theme.astralIndigo)
                        }
                        if roll.isCriticalSuccess {
                            ArcaneChipTag("大成功", tintColor: theme.emeraldSuccess)
                        } else if roll.isCriticalFailure {
                            ArcaneChipTag("大失败", tintColor: theme.waxSealCrimson)
                        }
                    }

                    Text("\(roll.rollerName) · \(roll.expression) · \(roll.dieMaterial.displayName)")
                        .font(ArcaneTypography.microRune)
                        .foregroundStyle(theme.secondaryText)
                }

                Spacer()

                Text("\(roll.totalResult)")
                    .font(ArcaneTypography.numericLarge)
                    .foregroundStyle(critColor)
            }

            // 骰面与修正值溯源明细
            if !roll.outcomes.isEmpty || !roll.modifierBreakdown.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(roll.outcomes) { outcome in
                            Text("\(outcome.dieKind.label):\(outcome.faceValue)")
                                .font(ArcaneTypography.microRune)
                                .strikethrough(outcome.isDropped)
                                .foregroundStyle(outcome.isDropped ? theme.mutedText : (outcome.isExploded ? theme.candleAccent : theme.primaryText))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(theme.cardSurface)
                                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        }

                        ForEach(roll.modifierBreakdown) { trace in
                            Text(trace.formattedSummary)
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.brassBrightHighlight)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(theme.brassPrimary.opacity(0.14))
                                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        }
                    }
                }
            }

            HStack {
                if !roll.sceneTag.isEmpty {
                    Text("#\(roll.sceneTag)")
                        .font(ArcaneTypography.microRune)
                        .foregroundStyle(theme.mutedText)
                }
                Text(roll.rolledAt.formatted(date: .abbreviated, time: .shortened))
                    .font(ArcaneTypography.microRune)
                    .foregroundStyle(theme.mutedText)
                Spacer()
                ArcaneButton("重投", systemImage: "arrow.clockwise", variant: .ghostOutline, compact: true) {
                    viewModel.replayRollFromHistory(roll)
                    viewModel.performRoll()
                }
                Button {
                    viewModel.deleteHistoryRoll(roll)
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(theme.waxSealCrimson)
                        .padding(6)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(10)
        .background(theme.inputSlotBackground)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(critColor.opacity(0.35), lineWidth: 1)
        }
    }
}
