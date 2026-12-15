//
//  CombatDisplayModesView.swift
//  LoomTable
//
//  【职责说明】：实现先攻战斗指挥台的三大专属场景模式：GM 全屏指挥模式、玩家共享视图（隐藏伏兵并脱敏敌方血量为叙事伤势分级）与战后清算战报导出弹窗。
//  【设计模式】：MVVM Views + 视角隔离呈现策略。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸非标设计规范。
//

import SwiftUI

// MARK: - GM 全屏指挥模式

/// 【职责说明】：专为开团桌面准备的 GM 全屏指挥台，隐藏底部 TabBar 并提供高密度行动焦点与快捷按键。
/// 【设计模式】：全屏专注控制台视图。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CombatGMFullscreenCommanderView: View {
    @Environment(\.arcaneTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    @Bindable public var viewModel: CombatTrackerViewModel
    private let container: AppContainer

    public init(viewModel: CombatTrackerViewModel, container: AppContainer) {
        self.viewModel = viewModel
        self.container = container
    }

    public var body: some View {
        let encounter = viewModel.encounter
        let activeTheme: any IArcaneThemeFactory = viewModel.useBattleParchmentTheme
            ? BattleParchmentThemeFactory()
            : container.themeManager.theme

        VStack(spacing: 0) {
            ArcaneTopBar(
                title: encounter?.title ?? "GM 全屏指挥",
                subtitle: "GM COMMAND DECK · 第 \(encounter?.currentRound ?? 1) 轮 · \(viewModel.currentState.badgeTitle)"
            ) {
                HStack(spacing: 8) {
                    ArcaneButton("玩家视角", systemImage: "person.2.fill", variant: .parchmentSecondary, compact: true) {
                        viewModel.isPlayerSharedView = true
                    }
                    ArcaneButton("退出全屏", systemImage: "arrow.down.right.and.arrow.up.left", variant: .brassPrimary, compact: true) {
                        dismiss()
                    }
                }
            }

            if let encounter {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: ArcaneMetrics.spacingM) {
                        // 当前焦点单位超大战术卡
                        if let active = encounter.activeCombatant {
                            activeHeroSpotlight(active: active, encounter: encounter)
                        }

                        // 状态机快捷控制栏
                        HStack(spacing: 10) {
                            if let primary = viewModel.currentState.primaryActionTitle {
                                ArcaneButton(primary, systemImage: "forward.fill", variant: .brassPrimary, fullWidth: true) {
                                    viewModel.executePrimaryStateAction()
                                }
                            }
                            if encounter.phase == .turnActive {
                                ArcaneButton("结束战局", systemImage: "flag.checkered", variant: .parchmentSecondary, compact: true) {
                                    viewModel.transitionPhase(to: .concluded)
                                }
                            }
                        }

                        // 精简全员网格
                        ForEach(Array(encounter.orderedCombatants.enumerated()), id: \.element.id) { idx, unit in
                            let isCurrent = encounter.phase == .turnActive && idx == encounter.activeTurnIndex
                            HStack(spacing: 10) {
                                Text("\(unit.initiativeScore)")
                                    .font(ArcaneTypography.numericMedium)
                                    .foregroundStyle(isCurrent ? theme.textOnBrassButton : theme.brassBrightHighlight)
                                    .frame(width: 36, height: 36)
                                    .background(isCurrent ? theme.brassBrightHighlight : theme.inputSlotBackground)
                                    .clipShape(Circle())

                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 6) {
                                        Text(unit.displayName)
                                            .font(ArcaneTypography.cardTitle)
                                            .foregroundStyle(theme.primaryText)
                                        if unit.isHiddenFromPlayers {
                                            ArcaneChipTag("暗", tintColor: theme.astralIndigo)
                                        }
                                        if unit.isConcentrating {
                                            ArcaneChipTag("专注", tintColor: theme.emeraldSuccess)
                                        }
                                    }
                                    ArcaneHealthBar(
                                        currentHP: unit.currentHP,
                                        maxHP: unit.maxHP,
                                        temporaryHP: unit.temporaryHP,
                                        compact: true
                                    )
                                }

                                Spacer()

                                Text("\(unit.currentHP)/\(unit.maxHP)")
                                    .font(ArcaneTypography.numericSmall)
                                    .foregroundStyle(unit.currentHP == 0 ? theme.waxSealCrimson : theme.primaryText)

                                ArcaneButton("伤/疗", variant: .parchmentSecondary, compact: true) {
                                    viewModel.damageTarget = unit
                                }
                            }
                            .padding(10)
                            .background(isCurrent ? theme.cardElevatedSurface : theme.cardSurface)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(isCurrent ? theme.brassBrightHighlight : theme.brassBorderStroke.opacity(0.35), lineWidth: isCurrent ? 1.8 : 1)
                            }
                        }
                    }
                    .padding()
                }
            }
        }
        .environment(\.arcaneTheme, activeTheme)
        .arcaneBackdrop(starSeed: 912, showStarMap: !viewModel.useBattleParchmentTheme)
        .sheet(isPresented: $viewModel.isPlayerSharedView) {
            CombatPlayerSharedView(viewModel: viewModel)
                .environment(\.arcaneTheme, activeTheme)
        }
    }

    private func activeHeroSpotlight(active: CombatantEntry, encounter: CombatEncounter) -> some View {
        ArcaneCard(accentColor: theme.candleAccent, showContourBackdrop: true, contourSeed: 412, showCandleGlow: true, padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("第 \(encounter.currentRound) 轮 · 正在行动")
                            .font(ArcaneTypography.microRune)
                            .foregroundStyle(theme.candleAccent)
                        Text(active.displayName)
                            .font(ArcaneTypography.pageTitle)
                            .foregroundStyle(theme.primaryText)
                    }
                    Spacer()
                    if encounter.turnTimerEnabled {
                        ArcaneStatBadge(
                            title: "剩余思考",
                            scoreText: "\(viewModel.turnRemainingSeconds)s",
                            evaluationText: viewModel.isTurnTimerRunning ? "倒计时" : "暂停",
                            isHighlighted: viewModel.turnRemainingSeconds <= 10
                        )
                        .frame(width: 96)
                    }
                }

                ArcaneHealthBar(currentHP: active.currentHP, maxHP: active.maxHP, temporaryHP: active.temporaryHP)

                HStack(spacing: 8) {
                    ArcaneButton("伤疗结算", systemImage: "flame.fill", variant: .brassPrimary, compact: true) {
                        viewModel.damageTarget = active
                    }
                    ArcaneButton("附加状态", systemImage: "sparkles", variant: .parchmentSecondary, compact: true) {
                        viewModel.conditionTarget = active
                    }
                    if active.currentHP == 0 {
                        ArcaneButton("死亡豁免", systemImage: "heart.slash", variant: .crimsonDestructive, compact: true) {
                            viewModel.deathSaveTarget = active
                        }
                    }
                }
            }
        }
    }
}

// MARK: - 玩家共享脱敏视图

/// 【职责说明】：向玩家展示战局顺位与当前轮次高亮的同屏视图，自动过滤隐藏单位并将敌方 HP 脱敏为叙事伤势分级。
/// 【设计模式】：视图过滤适配器 (View Projection)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与跑团信息安全边界。
public struct CombatPlayerSharedView: View {
    @Environment(\.arcaneTheme) private var theme
    @Environment(\.dismiss) private var dismiss
    @Bindable public var viewModel: CombatTrackerViewModel

    public init(viewModel: CombatTrackerViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        let encounter = viewModel.encounter
        VStack(spacing: 0) {
            ArcaneTopBar(
                title: encounter?.title ?? "冒险战局公告板",
                subtitle: "PLAYER TABLET VIEW · 第 \(encounter?.currentRound ?? 1) 轮 · 隐藏单位与密注已遮蔽"
            ) {
                ArcaneButton("返回 GM 台", variant: .brassPrimary, compact: true) {
                    dismiss()
                }
                .accessibilityIdentifier("combatPlayerView.closeButton")
            }

            if let encounter {
                let visibleUnits = encounter.orderedCombatants.filter { !$0.isHiddenFromPlayers }
                let activeId = encounter.activeCombatant?.id

                ScrollView(showsIndicators: false) {
                    VStack(spacing: ArcaneMetrics.spacingM) {
                        if encounter.turnTimerEnabled && encounter.phase == .turnActive {
                            ArcaneCard(accentColor: theme.candleAccent, padding: 12) {
                                HStack {
                                    Text("当前行动倒计时")
                                        .font(ArcaneTypography.cardTitle)
                                        .foregroundStyle(theme.primaryText)
                                    Spacer()
                                    Text("\(viewModel.turnRemainingSeconds) 秒")
                                        .font(ArcaneTypography.numericLarge)
                                        .foregroundStyle(viewModel.turnRemainingSeconds <= 10 ? theme.waxSealCrimson : theme.brassBrightHighlight)
                                }
                            }
                        }

                        ForEach(visibleUnits) { unit in
                            let isCurrent = encounter.phase == .turnActive && unit.id == activeId
                            let isAlly = unit.side == .party || unit.side == .ally
                            let tier = CombatTrackerViewModel.narrativeHealthTier(for: unit)

                            ArcaneCard(
                                accentColor: isCurrent ? theme.brassBrightHighlight : (isAlly ? theme.emeraldSuccess : theme.waxSealCrimson),
                                showCandleGlow: isCurrent,
                                padding: 12
                            ) {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        Text("\(unit.initiativeScore)")
                                            .font(ArcaneTypography.numericMedium)
                                            .foregroundStyle(isCurrent ? theme.textOnBrassButton : theme.brassBrightHighlight)
                                            .frame(width: 34, height: 34)
                                            .background(isCurrent ? theme.brassBrightHighlight : theme.inputSlotBackground)
                                            .clipShape(Circle())

                                        VStack(alignment: .leading, spacing: 2) {
                                            HStack(spacing: 6) {
                                                Text(unit.displayName)
                                                    .font(ArcaneTypography.cardTitle)
                                                    .foregroundStyle(theme.primaryText)
                                                if isCurrent {
                                                    ArcaneChipTag("行动中", tintColor: theme.candleAccent)
                                                }
                                            }
                                            Text(unit.side.displayName)
                                                .font(ArcaneTypography.microRune)
                                                .foregroundStyle(theme.mutedText)
                                        }

                                        Spacer()

                                        if isAlly {
                                            Text("HP \(unit.currentHP)/\(unit.maxHP)")
                                                .font(ArcaneTypography.numericMedium)
                                                .foregroundStyle(unit.currentHP == 0 ? theme.waxSealCrimson : theme.emeraldSuccess)
                                        } else {
                                            ArcaneChipTag(tier.label, tintColor: Color(hex: tier.hex))
                                        }
                                    }

                                    if isAlly {
                                        ArcaneHealthBar(
                                            currentHP: unit.currentHP,
                                            maxHP: unit.maxHP,
                                            temporaryHP: unit.temporaryHP,
                                            compact: true
                                        )
                                    }

                                    if !unit.conditions.isEmpty || unit.isConcentrating {
                                        ScrollView(.horizontal, showsIndicators: false) {
                                            HStack(spacing: 6) {
                                                if unit.isConcentrating {
                                                    ArcaneChipTag("专注中", tintColor: theme.astralIndigo)
                                                }
                                                ForEach(unit.conditions) { cond in
                                                    ArcaneChipTag(cond.name, tintColor: theme.candleAccent)
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // 公开版最近 6 条战局播报
                        let publicLogs = encounter.combatLog.filter { !$0.isSecretToGM }.suffix(6).reversed()
                        if !publicLogs.isEmpty {
                            ArcaneCard(padding: 12) {
                                VStack(alignment: .leading, spacing: 6) {
                                    ArcaneSectionHeader("公开战场战况")
                                    ForEach(Array(publicLogs)) { entry in
                                        Text("[R\(entry.round)] \(entry.message)")
                                            .font(ArcaneTypography.captionNote)
                                            .foregroundStyle(theme.secondaryText)
                                    }
                                }
                            }
                        }
                    }
                    .padding()
                }
            }
        }
        .arcaneBackdrop(starSeed: 933, showStarMap: true)
    }
}

// MARK: - 战后清算与生成团务战报弹窗

/// 【职责说明】：战斗结束后，一键将战报回顾写入团务日志（新建或追加已有 Session），并同步回写 PC 生命与专注态。
/// 【设计模式】：MVVM Sheet View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CombatRecapExportSheet: View {
    @Environment(\.arcaneTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    @Bindable public var viewModel: CombatTrackerViewModel

    @State private var createNewSession: Bool = true
    @State private var newSessionTitle: String = ""
    @State private var selectedExistingSessionId: UUID?
    @State private var includeSecrets: Bool = false
    @State private var syncHPToCharacters: Bool = true

    public init(viewModel: CombatTrackerViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        let previewText = viewModel.encounter.map {
            CombatTurnAndConditionEngine.buildBattleRecapText(for: $0, includeSecrets: includeSecrets)
        } ?? ""

        VStack(spacing: 0) {
            ArcaneTopBar(title: "生成战斗回顾战报", subtitle: "SESSION CHRONICLE EXPORT") {
                ArcaneButton("取消", variant: .ghostOutline, compact: true) {
                    dismiss()
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    ArcaneCard(padding: 14) {
                        VStack(alignment: .leading, spacing: 12) {
                            ArcaneToggleRow(
                                title: "新建一幕团务日志归档战报",
                                subtitle: createNewSession ? "自动递增本战役幕次编号并设为战报已录" : "追加到下面选中的既有团务日志末尾",
                                systemImage: "doc.badge.plus",
                                isOn: $createNewSession
                            )

                            if createNewSession {
                                ArcaneTextField(
                                    label: "新团务标题",
                                    placeholder: "例如：战斗回顾：雾港码头伏击",
                                    text: $newSessionTitle,
                                    inputIdentifier: "combatExport.sessionTitleField"
                                )
                            } else if !viewModel.campaignSessions.isEmpty {
                                Text("选择追加的既有团务")
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(theme.brassPrimary)
                                ForEach(viewModel.campaignSessions) { sess in
                                    let sel = selectedExistingSessionId == sess.id
                                    Button {
                                        selectedExistingSessionId = sess.id
                                    } label: {
                                        ArcaneListRow(
                                            emblem: .ancientScroll,
                                            accentColor: sel ? theme.brassBrightHighlight : theme.mutedText,
                                            title: sess.formattedHeadline,
                                            subtitle: sess.summary.isEmpty ? sess.formattedDuration : sess.summary
                                        ) {
                                            Image(systemName: sel ? "checkmark.circle.fill" : "circle")
                                                .foregroundStyle(sel ? theme.emeraldSuccess : theme.mutedText)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            } else {
                                Text("当前战役尚无既有团务日志，将默认新建一幕。")
                                    .font(ArcaneTypography.captionNote)
                                    .foregroundStyle(theme.mutedText)
                            }

                            ArcaneToggleRow(
                                title: "同步回写 PC 战后 HP 与专注状态",
                                subtitle: "保证角色阁角色卡数据与本次战果一致",
                                systemImage: "arrow.triangle.2.circlepath",
                                isOn: $syncHPToCharacters
                            )

                            ArcaneToggleRow(
                                title: "包含隐藏暗桩与 GM 密注条目",
                                systemImage: "eye.slash",
                                isOn: $includeSecrets
                            )
                        }
                    }

                    ArcaneCard(padding: 14) {
                        VStack(alignment: .leading, spacing: 8) {
                            ArcaneSectionHeader("战报预览")
                            Text(previewText)
                                .font(ArcaneTypography.captionNote)
                                .foregroundStyle(theme.secondaryText)
                                .textSelection(.enabled)
                        }
                    }

                    ArcaneButton("写入团务日志并完成清算", systemImage: "checkmark.seal.fill", variant: .brassPrimary, fullWidth: true) {
                        let chosen = viewModel.campaignSessions.first { $0.id == selectedExistingSessionId }
                        let effectiveNew = createNewSession || chosen == nil
                        viewModel.exportCombatRecapToSession(
                            createNewSession: effectiveNew,
                            existingSession: chosen,
                            newSessionTitle: newSessionTitle,
                            includeSecrets: includeSecrets,
                            syncHPToCharacters: syncHPToCharacters
                        )
                    }
                    .accessibilityIdentifier("combatExport.confirmButton")
                }
                .padding()
            }
        }
        .arcaneBackdrop(starSeed: 955, showStarMap: false)
        .onAppear {
            if let enc = viewModel.encounter {
                newSessionTitle = "战斗回顾：\(enc.title)"
            }
            selectedExistingSessionId = viewModel.campaignSessions.first?.id
        }
    }
}
