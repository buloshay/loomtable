//
//  CombatTrackerCommandView.swift
//  LoomTable
//
//  【职责说明】：实现「织局 LoomTable」先攻战斗追踪指挥台主界面（5 态状态机栏、战况羊皮纸子主题开关、回合计时器、高亮先攻队列、拖拽重排、快捷动作台与编年/图鉴子区）。
//  【设计模式】：MVVM View + 状态模式驱动操作栏 + 子主题抽象工厂局部切换。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸非标设计规范。
//

import SwiftUI

/// 【职责说明】：单场战斗遭遇的实时先攻追踪与 GM 指挥台主视图。
/// 【设计模式】：MVVM View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CombatTrackerCommandView: View {
    @Environment(\.arcaneTheme) private var globalTheme
    @State private var viewModel: CombatTrackerViewModel
    private let container: AppContainer
    private let onPopBack: @MainActor () -> Void

    @State private var expandedCombatantId: UUID?
    @State private var concentrationSpellInput: String = ""
    @State private var manualLogNote: String = ""
    @State private var isReorderMode: Bool = false

    public init(encounterId: UUID, container: AppContainer, onPopBack: @escaping @MainActor () -> Void) {
        self.container = container
        self.onPopBack = onPopBack
        self._viewModel = State(initialValue: CombatTrackerViewModel(encounterId: encounterId, container: container))
    }

    public var body: some View {
        let effectiveTheme: any IArcaneThemeFactory = viewModel.useBattleParchmentTheme
            ? BattleParchmentThemeFactory()
            : globalTheme

        contentBody
            .environment(\.arcaneTheme, effectiveTheme)
    }

    @ViewBuilder
    private var contentBody: some View {
        let effectiveTheme: any IArcaneThemeFactory = viewModel.useBattleParchmentTheme
            ? BattleParchmentThemeFactory()
            : globalTheme

        VStack(spacing: 0) {
            ArcaneTopBar(
                title: viewModel.encounter?.title ?? "战斗指挥台",
                subtitle: viewModel.encounter.map { "第 \($0.currentRound) 轮 · \(viewModel.currentState.badgeTitle)" },
                onBack: onPopBack
            ) {
                HStack(spacing: 6) {
                    // 战况羊皮纸子主题一键切换
                    Button {
                        viewModel.useBattleParchmentTheme.toggle()
                        container.sensoryDispatcher.dispatch(.parchmentTurn)
                    } label: {
                        Image(systemName: viewModel.useBattleParchmentTheme ? "map.fill" : "map")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(viewModel.useBattleParchmentTheme ? effectiveTheme.textOnBrassButton : effectiveTheme.brassBrightHighlight)
                            .frame(width: 32, height: 32)
                            .background(viewModel.useBattleParchmentTheme ? effectiveTheme.brassPrimary : effectiveTheme.cardSurface)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("combatCommand.battleThemeToggle")

                    // 玩家共享脱敏视图
                    Button {
                        viewModel.isPlayerSharedView = true
                    } label: {
                        Image(systemName: "person.2.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(effectiveTheme.brassBrightHighlight)
                            .frame(width: 32, height: 32)
                            .background(effectiveTheme.cardSurface)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("combatCommand.playerViewButton")

                    // GM 全屏指挥模式
                    Button {
                        viewModel.isFullScreenGMMode = true
                    } label: {
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(effectiveTheme.brassBrightHighlight)
                            .frame(width: 32, height: 32)
                            .background(effectiveTheme.cardSurface)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("combatCommand.fullscreenGMButton")
                }
            }

            if let encounter = viewModel.encounter {
                if isReorderMode {
                    reorderQueueView(encounter: encounter, theme: effectiveTheme)
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: ArcaneMetrics.spacingM) {
                            stateControlDeck(encounter: encounter, theme: effectiveTheme)

                            ArcaneSegmentedControl(
                                options: CombatCommandPanelTab.allCases,
                                selection: $viewModel.activeTab
                            ) { $0.title }

                            switch viewModel.activeTab {
                            case .turnQueue:
                                turnQueueSection(encounter: encounter, theme: effectiveTheme)
                            case .chronicle:
                                chronicleSection(encounter: encounter, theme: effectiveTheme)
                            case .bestiaryQuick:
                                CombatBestiaryBrowserSheet(viewModel: viewModel, isEmbeddedTab: true)
                            case .settingsAndTools:
                                tacticalSettingsSection(encounter: encounter, theme: effectiveTheme)
                            }
                        }
                        .padding(.horizontal, ArcaneMetrics.spacingM)
                        .padding(.top, ArcaneMetrics.spacingM)
                        .padding(.bottom, 120)
                    }
                }
            } else {
                ArcaneEmptyState(
                    title: "遭遇档案不存在",
                    message: "该战斗遭遇已被移除，可通过撤销条恢复或返回先攻列表。",
                    dieKind: .d20
                )
                .padding()
                Spacer()
            }
        }
        .navigationBarBackButtonHidden(true)
        .arcaneBackdrop(starSeed: 688, showStarMap: !viewModel.useBattleParchmentTheme)
        .sheet(isPresented: $viewModel.isShowingBestiarySheet) {
            CombatBestiaryBrowserSheet(viewModel: viewModel, isEmbeddedTab: false)
                .environment(\.arcaneTheme, effectiveTheme)
        }
        .sheet(isPresented: $viewModel.isShowingPCImportSheet) {
            CombatPCImportSheet(viewModel: viewModel)
                .environment(\.arcaneTheme, effectiveTheme)
        }
        .sheet(isPresented: $viewModel.isShowingCustomCombatantSheet) {
            CombatCustomCombatantSheet(viewModel: viewModel)
                .environment(\.arcaneTheme, effectiveTheme)
        }
        .sheet(item: $viewModel.damageTarget) { target in
            CombatDamageAndHealSheet(target: target, viewModel: viewModel)
                .environment(\.arcaneTheme, effectiveTheme)
        }
        .sheet(item: $viewModel.conditionTarget) { target in
            CombatConditionPickerSheet(target: target, viewModel: viewModel)
                .environment(\.arcaneTheme, effectiveTheme)
        }
        .sheet(item: $viewModel.deathSaveTarget) { target in
            CombatDeathSaveSheet(target: target, viewModel: viewModel)
                .environment(\.arcaneTheme, effectiveTheme)
        }
        .sheet(isPresented: $viewModel.isShowingRecapExportSheet) {
            CombatRecapExportSheet(viewModel: viewModel)
                .environment(\.arcaneTheme, effectiveTheme)
        }
        .sheet(isPresented: $viewModel.isPlayerSharedView) {
            CombatPlayerSharedView(viewModel: viewModel)
                .environment(\.arcaneTheme, effectiveTheme)
        }
        .fullScreenCover(isPresented: $viewModel.isFullScreenGMMode) {
            CombatGMFullscreenCommanderView(viewModel: viewModel, container: container)
                .environment(\.arcaneTheme, effectiveTheme)
        }
    }

    // MARK: - 状态机控制台

    private func stateControlDeck(encounter: CombatEncounter, theme: any IArcaneThemeFactory) -> some View {
        let state = viewModel.currentState
        let assess = viewModel.difficultyAssessment

        return ArcaneCard(accentColor: theme.candleAccent, showContourBackdrop: true, contourSeed: 404, showCandleGlow: true, padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            ArcaneChipTag(state.badgeTitle, tintColor: theme.candleAccent)
                            ArcaneChipTag("第 \(encounter.currentRound) 轮", tintColor: theme.brassBrightHighlight)
                            if let assess {
                                ArcaneChipTag(assess.ratingLabel, tintColor: theme.emeraldSuccess)
                            }
                        }
                        Text(state.guidanceText)
                            .font(ArcaneTypography.captionNote)
                            .foregroundStyle(theme.secondaryText)
                    }

                    if encounter.turnTimerEnabled && encounter.phase == .turnActive {
                        Spacer(minLength: 8)
                        VStack(spacing: 2) {
                            Text("\(viewModel.turnRemainingSeconds)s")
                                .font(ArcaneTypography.numericMedium)
                                .foregroundStyle(viewModel.turnRemainingSeconds <= 10 ? theme.waxSealCrimson : theme.brassBrightHighlight)
                            Text("回合倒计")
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(theme.mutedText)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(theme.inputSlotBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                }

                // 主推演按钮 + 状态跃迁辅助按钮
                HStack(spacing: 8) {
                    if let primaryTitle = state.primaryActionTitle {
                        ArcaneButton(primaryTitle, systemImage: "play.fill", variant: .brassPrimary, fullWidth: true) {
                            viewModel.executePrimaryStateAction()
                        }
                        .accessibilityIdentifier("combatCommand.primaryActionButton")
                    }

                    if encounter.phase == .idle || encounter.phase == .initiativeRolling {
                        ArcaneButton("全掷先攻", systemImage: "die.face.5.fill", variant: .parchmentSecondary, compact: true) {
                            viewModel.rollAllInitiatives(onlyEnemies: false)
                        }
                        .accessibilityIdentifier("combatCommand.rollAllInitiativeButton")
                    }

                    if encounter.phase == .turnActive || encounter.phase == .roundResolving {
                        ArcaneButton("结束战局", systemImage: "flag.checkered", variant: .parchmentSecondary, compact: true) {
                            viewModel.transitionPhase(to: .concluded)
                        }
                        .accessibilityIdentifier("combatCommand.concludeButton")
                    }

                    if encounter.phase == .concluded {
                        ArcaneButton("生成战报", systemImage: "doc.text.fill", variant: .brassPrimary, fullWidth: true) {
                            viewModel.isShowingRecapExportSheet = true
                        }
                        .accessibilityIdentifier("combatCommand.exportRecapButton")

                        ArcaneButton("重燃战火", variant: .parchmentSecondary, compact: true) {
                            viewModel.transitionPhase(to: .turnActive)
                        }
                    }
                }
            }
        }
    }

    // MARK: - 先攻参战队列

    private func turnQueueSection(encounter: CombatEncounter, theme: any IArcaneThemeFactory) -> some View {
        let ordered = encounter.orderedCombatants
        return VStack(alignment: .leading, spacing: 10) {
            ArcaneSectionHeader("参战单位顺位 (\(ordered.count))", subtitle: "点击展开伤疗、条件、专注与死亡豁免控制") {
                HStack(spacing: 6) {
                    if ordered.count >= 2 {
                        ArcaneButton("调序", systemImage: "arrow.up.arrow.down", variant: .ghostOutline, compact: true) {
                            isReorderMode = true
                        }
                    }
                    ArcaneButton("PC", systemImage: "person.badge.plus", variant: .parchmentSecondary, compact: true) {
                        viewModel.isShowingPCImportSheet = true
                    }
                    .accessibilityIdentifier("combatCommand.importPCButton")
                    ArcaneButton("图鉴", systemImage: "pawprint.fill", variant: .brassPrimary, compact: true) {
                        viewModel.isShowingBestiarySheet = true
                    }
                    .accessibilityIdentifier("combatCommand.openBestiaryButton")
                }
            }

            if ordered.isEmpty {
                ArcaneEmptyState(
                    title: "战场尚空",
                    message: "请导入冒险小队成员，或从 44 种原创生物/NPC 模板中置入对手。",
                    dieKind: .d20,
                    primaryActionTitle: "打开生物图鉴置入对手",
                    primaryAction: { viewModel.isShowingBestiarySheet = true },
                    secondaryActionTitle: "导入战役冒险者 (PC)",
                    secondaryAction: { viewModel.isShowingPCImportSheet = true }
                )
            } else {
                ForEach(Array(ordered.enumerated()), id: \.element.id) { idx, unit in
                    combatantRowCard(unit: unit, index: idx, encounter: encounter, theme: theme)
                }

                ArcaneButton("添加自订临时单位 / 环境机关", systemImage: "plus.square.dashed", variant: .ghostOutline, fullWidth: true) {
                    viewModel.isShowingCustomCombatantSheet = true
                }
            }
        }
    }

    private func combatantRowCard(
        unit: CombatantEntry,
        index: Int,
        encounter: CombatEncounter,
        theme: any IArcaneThemeFactory
    ) -> some View {
        let isCurrentTurn = encounter.phase == .turnActive && index == encounter.activeTurnIndex
        let isExpanded = expandedCombatantId == unit.id || isCurrentTurn
        let matrix = OriginalConditionCatalog.evaluateMatrix(for: unit.conditions)

        let sideColor: Color = switch unit.side {
        case .party, .ally: theme.emeraldSuccess
        case .enemy: theme.waxSealCrimson
        case .neutral: theme.brassPrimary
        case .hazard: theme.candleAccent
        }

        return ArcaneCard(
            accentColor: isCurrentTurn ? theme.brassBrightHighlight : sideColor,
            showCandleGlow: isCurrentTurn,
            padding: 12
        ) {
            VStack(alignment: .leading, spacing: 10) {
                Button {
                    withAnimation(ArcaneMetrics.mechanicalSpring) {
                        expandedCombatantId = (expandedCombatantId == unit.id) ? nil : unit.id
                    }
                } label: {
                    HStack(spacing: 10) {
                        // 先攻数字徽标
                        VStack(spacing: 1) {
                            Text("\(unit.initiativeScore)")
                                .font(ArcaneTypography.numericMedium)
                                .foregroundStyle(isCurrentTurn ? theme.textOnBrassButton : theme.brassBrightHighlight)
                            Text("先攻")
                                .font(.system(size: 8, weight: .bold))
                                .foregroundStyle(isCurrentTurn ? theme.textOnBrassButton.opacity(0.8) : theme.mutedText)
                        }
                        .frame(width: 40, height: 40)
                        .background(isCurrentTurn ? theme.brassBrightHighlight : theme.inputSlotBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Text(unit.displayName)
                                    .font(ArcaneTypography.cardTitle)
                                    .foregroundStyle(theme.primaryText)
                                    .lineLimit(1)
                                if isCurrentTurn {
                                    ArcaneChipTag("行动中", tintColor: theme.candleAccent)
                                }
                                if unit.isHiddenFromPlayers {
                                    ArcaneChipTag("隐匿", tintColor: theme.astralIndigo)
                                }
                                if unit.currentHP == 0 {
                                    ArcaneChipTag(unit.isStabilized ? "稳定" : "倒地", tintColor: theme.waxSealCrimson)
                                }
                            }

                            HStack(spacing: 8) {
                                Text("AC \(unit.armorClass)")
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(theme.brassPrimary)
                                Text(unit.side.displayName)
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(sideColor)
                                if unit.isConcentrating {
                                    Text("🔮 专注:\(unit.concentrationSpellName)")
                                        .font(ArcaneTypography.microRune)
                                        .foregroundStyle(theme.astralIndigo)
                                        .lineLimit(1)
                                }
                            }
                        }

                        Spacer()

                        VStack(alignment: .trailing, spacing: 4) {
                            Text("\(unit.currentHP)/\(unit.maxHP)\(unit.temporaryHP > 0 ? "+\(unit.temporaryHP)" : "")")
                                .font(ArcaneTypography.numericSmall)
                                .foregroundStyle(unit.currentHP == 0 ? theme.waxSealCrimson : theme.primaryText)
                            ArcaneHealthBar(
                                currentHP: unit.currentHP,
                                maxHP: unit.maxHP,
                                temporaryHP: unit.temporaryHP,
                                compact: true
                            )
                            .frame(width: 68)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("combatCommand.unitRow.\(unit.displayName)")

                // 已激活条件标签条（点击可快速移除）
                if !unit.conditions.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(unit.conditions) { cond in
                                Button {
                                    viewModel.removeCondition(conditionId: cond.id, from: unit.id)
                                } label: {
                                    HStack(spacing: 4) {
                                        Text(cond.name)
                                        if let rem = cond.remainingRounds {
                                            Text("(\(rem)轮)")
                                        }
                                        Image(systemName: "xmark.circle.fill")
                                            .font(.system(size: 10))
                                    }
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(theme.textOnBrassButton)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(theme.candleAccent)
                                    .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                // 条件矩阵提示（比如来袭优势 / 无法行动 / 持续伤害）
                if !matrix.ongoingDotDescriptions.isEmpty || matrix.attackersHaveAdvantage || matrix.cannotTakeActions {
                    HStack(spacing: 6) {
                        if matrix.cannotTakeActions {
                            ArcaneChipTag("失能无法行动", tintColor: theme.waxSealCrimson)
                        }
                        if matrix.attackersHaveAdvantage {
                            ArcaneChipTag("受击优势", tintColor: theme.candleAccent)
                        }
                        if !matrix.ongoingDotDescriptions.isEmpty {
                            ArcaneChipTag(matrix.ongoingDotDescriptions.joined(separator: " / "), tintColor: theme.waxSealCrimson)
                        }
                    }
                }

                // 展开操作台
                if isExpanded {
                    ArcaneDivider()

                    HStack(spacing: 6) {
                        ArcaneButton("伤疗/护盾", systemImage: "flame.fill", variant: .brassPrimary, compact: true) {
                            viewModel.damageTarget = unit
                        }
                        .accessibilityIdentifier("combatCommand.damageBtn.\(unit.displayName)")

                        ArcaneButton("条件", systemImage: "sparkles", variant: .parchmentSecondary, compact: true) {
                            viewModel.conditionTarget = unit
                        }
                        .accessibilityIdentifier("combatCommand.conditionBtn.\(unit.displayName)")

                        ArcaneButton(unit.isConcentrating ? "断专注" : "专注", systemImage: "eye.circle", variant: .parchmentSecondary, compact: true) {
                            viewModel.toggleConcentration(for: unit.id, spellName: concentrationSpellInput.isEmpty ? "维持秘法" : concentrationSpellInput)
                        }

                        if unit.currentHP == 0 {
                            ArcaneButton("死豁", systemImage: "heart.slash", variant: .crimsonDestructive, compact: true) {
                                viewModel.deathSaveTarget = unit
                            }
                            .accessibilityIdentifier("combatCommand.deathSaveBtn.\(unit.displayName)")
                        }

                        if let linkedNPCId = unit.linkedNPCId {
                            ArcaneButton("Wiki", systemImage: "book.pages", variant: .ghostOutline, compact: true) {
                                viewModel.openLinkedNPC(id: linkedNPCId)
                            }
                        }
                    }

                    CombatCreatureActionBar(combatant: unit, viewModel: viewModel)

                    // 传奇抗性消耗条 & 先攻微调 & 隐藏/移除
                    HStack(spacing: 8) {
                        if unit.legendaryResistancesMax > 0 {
                            Button {
                                viewModel.consumeLegendaryResistance(for: unit.id)
                            } label: {
                                Text("传奇抗性 \(unit.legendaryResistancesCurrent)/\(unit.legendaryResistancesMax)")
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(theme.brassBrightHighlight)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 5)
                                    .background(theme.brassPrimary.opacity(0.16))
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                            .disabled(unit.legendaryResistancesCurrent == 0)
                        }

                        Button {
                            viewModel.setInitiativeScore(for: unit.id, to: unit.initiativeScore - 1)
                        } label: {
                            Image(systemName: "minus.circle")
                                .foregroundStyle(theme.secondaryText)
                        }
                        .buttonStyle(.plain)

                        Text("先攻 \(unit.initiativeScore)")
                            .font(ArcaneTypography.microRune)
                            .foregroundStyle(theme.mutedText)

                        Button {
                            viewModel.setInitiativeScore(for: unit.id, to: unit.initiativeScore + 1)
                        } label: {
                            Image(systemName: "plus.circle")
                                .foregroundStyle(theme.brassBrightHighlight)
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        Button {
                            viewModel.togglePlayerVisibility(for: unit.id)
                        } label: {
                            Image(systemName: unit.isHiddenFromPlayers ? "eye.slash.fill" : "eye")
                                .font(.system(size: 13))
                                .foregroundStyle(unit.isHiddenFromPlayers ? theme.astralIndigo : theme.mutedText)
                        }
                        .buttonStyle(.plain)

                        Button {
                            viewModel.removeCombatant(id: unit.id)
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 13))
                                .foregroundStyle(theme.waxSealCrimson)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - 拖拽重排专页

    private func reorderQueueView(encounter: CombatEncounter, theme: any IArcaneThemeFactory) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text("拖拽右侧把手重排行动顺位")
                    .font(ArcaneTypography.captionNote)
                    .foregroundStyle(theme.secondaryText)
                Spacer()
                ArcaneButton("完成调序", variant: .brassPrimary, compact: true) {
                    isReorderMode = false
                }
            }
            .padding()

            List {
                ForEach(encounter.orderedCombatants) { unit in
                    HStack {
                        Text("\(unit.initiativeScore)")
                            .font(ArcaneTypography.numericMedium)
                            .foregroundStyle(theme.brassBrightHighlight)
                            .frame(width: 34)
                        Text(unit.displayName)
                            .font(ArcaneTypography.cardTitle)
                            .foregroundStyle(theme.primaryText)
                        Spacer()
                        Text(unit.side.displayName)
                            .font(ArcaneTypography.microRune)
                            .foregroundStyle(theme.mutedText)
                    }
                    .listRowBackground(theme.cardSurface)
                }
                .onMove { from, to in
                    viewModel.moveCombatant(from: from, to: to)
                }
            }
            .environment(\.editMode, .constant(.active))
            .scrollContentBackground(.hidden)
        }
    }

    // MARK: - 战局编年日志

    private func chronicleSection(encounter: CombatEncounter, theme: any IArcaneThemeFactory) -> some View {
        VStack(spacing: ArcaneMetrics.spacingM) {
            ArcaneCard(padding: 12) {
                VStack(alignment: .leading, spacing: 8) {
                    ArcaneSectionHeader("追加战局纪要", subtitle: "自动记录每次伤疗、条件与流转，并支持导出为团务战报") {
                        ArcaneButton("生成战报", systemImage: "doc.text.fill", variant: .brassPrimary, compact: true) {
                            viewModel.isShowingRecapExportSheet = true
                        }
                        .accessibilityIdentifier("combatCommand.chronicleExportButton")
                    }

                    HStack(spacing: 8) {
                        TextField("输入手动战况记录（如：吊桥缆绳被斩断）", text: $manualLogNote)
                            .font(ArcaneTypography.captionNote)
                            .foregroundStyle(theme.primaryText)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(theme.inputSlotBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                        ArcaneButton("记入", variant: .parchmentSecondary, compact: true) {
                            viewModel.appendManualNote(manualLogNote)
                            manualLogNote = ""
                        }
                    }
                }
            }

            if encounter.combatLog.isEmpty {
                ArcaneCard(padding: 14) {
                    Text("尚未录得交锋事件，推进回合或执行伤疗操作后将自动编年。")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.mutedText)
                }
            } else {
                ForEach(Array(encounter.combatLog.reversed())) { entry in
                    HStack(alignment: .top, spacing: 10) {
                        Text("R\(entry.round)")
                            .font(ArcaneTypography.numericSmall)
                            .foregroundStyle(Color(hex: entry.kind.accentHex))
                            .frame(width: 28)

                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                ArcaneChipTag(entry.kind.displayName, tintColor: Color(hex: entry.kind.accentHex))
                                Text(entry.timestamp.formatted(date: .omitted, time: .shortened))
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(theme.mutedText)
                            }
                            Text(entry.message)
                                .font(ArcaneTypography.captionNote)
                                .foregroundStyle(theme.primaryText)
                        }
                        Spacer()
                    }
                    .padding(10)
                    .background(theme.cardSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(Color(hex: entry.kind.accentHex).opacity(0.32), lineWidth: 1)
                    }
                }
            }
        }
    }

    // MARK: - 战术配置与战后联动

    private func tacticalSettingsSection(encounter: CombatEncounter, theme: any IArcaneThemeFactory) -> some View {
        VStack(spacing: ArcaneMetrics.spacingM) {
            ArcaneCard(padding: 14) {
                VStack(alignment: .leading, spacing: 12) {
                    ArcaneSectionHeader("指挥台辅助与子主题")

                    ArcaneToggleRow(
                        title: "战况羊皮纸子主题（Battle Parchment）",
                        subtitle: "切换成高对比暖褐战地沙盘配色与朱砂战火标记",
                        systemImage: "map.fill",
                        isOn: $viewModel.useBattleParchmentTheme
                    )

                    ArcaneToggleRow(
                        title: "启用回合思考倒计时",
                        subtitle: "帮助加快实战推进节奏（默认每回合 \(encounter.turnTimerLimitSeconds) 秒）",
                        systemImage: "timer",
                        isOn: Binding(
                            get: { encounter.turnTimerEnabled },
                            set: { viewModel.toggleTurnTimerEnabled($0, limitSeconds: encounter.turnTimerLimitSeconds) }
                        )
                    )

                    if encounter.turnTimerEnabled {
                        ArcaneStepper(
                            title: "每回合限时（秒）",
                            subtitle: "到时自动触发蜂鸣与火漆震动提醒",
                            value: Binding(
                                get: { encounter.turnTimerLimitSeconds },
                                set: { viewModel.toggleTurnTimerEnabled(true, limitSeconds: $0) }
                            ),
                            range: 15...300,
                            step: 15
                        )
                    }
                }
            }

            ArcaneCard(padding: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    ArcaneSectionHeader("团务战报与角色卡同步", subtitle: "保持战役档案单一真相源")

                    ArcaneButton("同步 PC 战后 HP 与专注至角色阁", systemImage: "arrow.triangle.2.circlepath", variant: .parchmentSecondary, fullWidth: true) {
                        viewModel.syncPartyCharactersAfterCombat()
                        container.router.showToast("已回写全部在场冒险者状态", tone: .emeraldSuccess)
                    }

                    ArcaneButton("参战 NPC 自动建档并同步战后状态", systemImage: "person.2.badge.gearshape", variant: .parchmentSecondary, fullWidth: true) {
                        viewModel.syncCombatantsToWikiNPCs()
                    }
                    .accessibilityIdentifier("combatCommand.syncNPCsButton")

                    ArcaneButton("一键生成「战斗回顾」写入团务与编年", systemImage: "doc.text.fill", variant: .brassPrimary, fullWidth: true) {
                        viewModel.isShowingRecapExportSheet = true
                    }
                }
            }
        }
    }
}
