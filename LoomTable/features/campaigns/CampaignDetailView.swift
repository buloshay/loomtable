//
//  CampaignDetailView.swift
//  LoomTable
//
//  【职责说明】：渲染单场战役的深度指挥台总览（生命周期状态流转、图谱计数、角色列、团务记录、NPC 名录及模块接入点）。
//  【设计模式】：纯粹渲染视图 (Pure View) + 状态模式操作栏。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import SwiftUI

/// 【职责说明】：战役详情页视图。
/// 【设计模式】：MVVM View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CampaignDetailView: View {
    @Environment(\.arcaneTheme) private var theme
    @State private var viewModel: CampaignDetailViewModel
    private let container: AppContainer

    public init(campaignId: UUID, container: AppContainer) {
        self.container = container
        self._viewModel = State(initialValue: CampaignDetailViewModel(campaignId: campaignId, container: container))
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(
                title: viewModel.campaign?.title ?? "战役卷宗",
                subtitle: viewModel.campaign?.worldEra,
                onBack: {
                    if !container.router.campaignPath.isEmpty {
                        container.router.campaignPath.removeLast()
                    }
                }
            ) {
                HStack(spacing: 8) {
                    Button {
                        viewModel.openGlobalSearch()
                    } label: {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(theme.brassBrightHighlight)
                            .frame(width: 34, height: 34)
                            .background(theme.cardSurface)
                            .clipShape(Circle())
                            .overlay {
                                Circle().stroke(theme.brassBorderStroke.opacity(0.6), lineWidth: 1)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("campaignDetail.globalSearchButton")

                    ArcaneButton("编辑", systemImage: "pencil", variant: .parchmentSecondary, compact: true) {
                        viewModel.openEditCampaign()
                    }
                    .accessibilityIdentifier("campaignDetail.editButton")

                    Button {
                        viewModel.requestDeleteCampaign()
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(theme.waxSealCrimson)
                            .frame(width: 34, height: 34)
                            .background(theme.cardSurface)
                            .clipShape(Circle())
                            .overlay {
                                Circle().stroke(theme.waxSealCrimson.opacity(0.6), lineWidth: 1)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("campaignDetail.deleteButton")
                }
            }

            if let campaign = viewModel.campaign {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: ArcaneMetrics.spacingM) {
                        heroCard(campaign: campaign)
                        atlasCountsPanel
                        lifecyclePanel
                        charactersSection
                        combatEncountersSection
                        sessionsSection
                        npcsPreviewSection
                        extensionContractsSection
                    }
                    .padding(.horizontal, ArcaneMetrics.spacingM)
                    .padding(.top, ArcaneMetrics.spacingM)
                    .padding(.bottom, 120)
                }
            } else {
                ArcaneEmptyState(
                    title: "战役卷宗已移除",
                    message: "该战役已被销毁或尚未加载，可通过底部撤销条恢复，或返回战役台。",
                    dieKind: .d20
                )
                .padding()
                Spacer()
            }
        }
        .navigationBarBackButtonHidden(true)
        .arcaneBackdrop(starSeed: 121, showStarMap: true)
    }

    private func heroCard(campaign: Campaign) -> some View {
        let accent = Color(hex: campaign.accentHex)
        return ArcaneCard(accentColor: accent, showContourBackdrop: true, contourSeed: 205, showCandleGlow: true) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 14) {
                    ArcaneSigilCanvas(emblem: campaign.emblem, accentColor: accent)
                        .frame(width: 58, height: 58)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(campaign.title)
                            .font(ArcaneTypography.pageTitle)
                            .foregroundStyle(theme.primaryText)
                        if !campaign.subtitle.isEmpty {
                            Text(campaign.subtitle)
                                .font(ArcaneTypography.captionNote)
                                .foregroundStyle(theme.secondaryText)
                        }
                    }
                }

                HStack(spacing: 8) {
                    ArcaneChipTag(campaign.resolvedRulesetLabel, tintColor: theme.brassBrightHighlight)
                    ArcaneChipTag(campaign.userRole.displayName, tintColor: theme.astralIndigo)
                    ArcaneChipTag(viewModel.lifecycleState.badgeTitle, tintColor: theme.emeraldSuccess)
                }

                if !campaign.synopsis.isEmpty {
                    Text(campaign.synopsis)
                        .font(ArcaneTypography.bodyNarrative)
                        .foregroundStyle(theme.secondaryText)
                        .lineSpacing(4)
                }

                ArcaneDivider()

                HStack(spacing: 16) {
                    infoPair(label: "纪元时间", value: campaign.currentInGameDate.isEmpty ? "未设定" : campaign.currentInGameDate)
                    infoPair(label: "跑团节律", value: campaign.sessionCadence.isEmpty ? "未设定" : campaign.sessionCadence)
                }

                if !campaign.houseRulesNotes.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("桌规与安全准则")
                            .font(ArcaneTypography.microRune)
                            .foregroundStyle(theme.brassPrimary)
                        Text(campaign.houseRulesNotes)
                            .font(ArcaneTypography.captionNote)
                            .foregroundStyle(theme.secondaryText)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(theme.inputSlotBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
            }
        }
    }

    private func infoPair(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(ArcaneTypography.microRune)
                .foregroundStyle(theme.mutedText)
            Text(value)
                .font(ArcaneTypography.captionNote.weight(.semibold))
                .foregroundStyle(theme.primaryText)
        }
    }

    private var lifecyclePanel: some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("编年生命周期", subtitle: viewModel.lifecycleState.guidanceText)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(viewModel.lifecycleState.allowedTransitions) { target in
                            ArcaneButton(
                                viewModel.lifecycleState.actionLabel(to: target),
                                systemImage: "arrow.triangle.branch",
                                variant: .parchmentSecondary,
                                compact: true
                            ) {
                                viewModel.transitionPhase(to: target)
                            }
                            .accessibilityIdentifier("campaignDetail.transition.\(target.rawValue)")
                        }
                    }
                }
            }
        }
    }

    private var atlasCountsPanel: some View {
        let m = viewModel.metrics
        return ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                ArcaneSectionHeader("世界图谱卷宗与第二大脑", subtitle: "点击计数直达对应 Wiki 分栏，或打开星图/编年史") {
                    ArcaneButton("设定集", systemImage: "books.vertical.fill", variant: .brassPrimary, compact: true) {
                        viewModel.openWiki(tab: .npc)
                    }
                    .accessibilityIdentifier("campaignDetail.openWikiButton")
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    Button { viewModel.openWiki(tab: .npc) } label: {
                        ArcaneStatBadge(title: "关键 NPC", scoreText: "\(m.npcCount)", evaluationText: "人物志", isHighlighted: m.npcCount > 0)
                    }.buttonStyle(.plain)

                    Button { viewModel.openWiki(tab: .location) } label: {
                        ArcaneStatBadge(title: "世界地点", scoreText: "\(m.locationCount)", evaluationText: "地理")
                    }.buttonStyle(.plain)

                    Button { viewModel.openWiki(tab: .quest) } label: {
                        ArcaneStatBadge(title: "任务线索", scoreText: "\(m.questCount)", evaluationText: "编年")
                    }.buttonStyle(.plain)

                    Button { viewModel.openWiki(tab: .item) } label: {
                        ArcaneStatBadge(title: "遗物财宝", scoreText: "\(m.itemCount)", evaluationText: "台账")
                    }.buttonStyle(.plain)

                    Button { viewModel.openWiki(tab: .faction) } label: {
                        ArcaneStatBadge(title: "势力派系", scoreText: "\(m.factionCount)", evaluationText: "声望")
                    }.buttonStyle(.plain)

                    ArcaneStatBadge(title: "团务/角色", scoreText: "\(m.sessionCount)/\(m.characterCount)", evaluationText: "开团")
                }

                HStack(spacing: 8) {
                    ArcaneButton("星图关系网", systemImage: "sparkles", variant: .parchmentSecondary, fullWidth: true, compact: true) {
                        viewModel.openConstellation()
                    }
                    .accessibilityIdentifier("campaignDetail.openConstellationButton")

                    ArcaneButton("编年史", systemImage: "hourglass", variant: .parchmentSecondary, fullWidth: true, compact: true) {
                        viewModel.openChronicle()
                    }
                    .accessibilityIdentifier("campaignDetail.openChronicleButton")

                    ArcaneButton("GM 备团", systemImage: "wand.and.stars", variant: .parchmentSecondary, fullWidth: true, compact: true) {
                        viewModel.openGMPrep()
                    }
                    .accessibilityIdentifier("campaignDetail.openGMPrepButton")
                }
            }
        }
    }

    private var charactersSection: some View {
        let summary = viewModel.partyRosterSummary
        return VStack(alignment: .leading, spacing: 10) {
            ArcaneSectionHeader("麾下冒险者", subtitle: "GM 视角小队指挥与角色编组") {
                HStack(spacing: 6) {
                    if viewModel.characters.count >= 2 {
                        ArcaneButton("对比", systemImage: "square.split.2x1", variant: .ghostOutline, compact: true) {
                            viewModel.openPartyComparison()
                        }
                        .accessibilityIdentifier("campaignDetail.compareRosterButton")
                    }

                    ArcaneButton("导入", systemImage: "tray.and.arrow.down", variant: .parchmentSecondary, compact: true) {
                        viewModel.openRosterImport()
                    }
                    .accessibilityIdentifier("campaignDetail.importCharacterButton")

                    ArcaneButton("新建", systemImage: "person.badge.plus", variant: .brassPrimary, compact: true) {
                        viewModel.openCreateCharacter()
                    }
                    .accessibilityIdentifier("campaignDetail.addCharacterButton")
                }
            }

            if viewModel.characters.isEmpty {
                ArcaneCard(padding: 14) {
                    Text("尚无冒险者入席，点击「新建」或「导入」即可将角色阁的常备角色编入本战役。")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.secondaryText)
                }
            } else {
                // GM 视角小队状态汇总条
                HStack(spacing: 8) {
                    ArcaneStatBadge(title: "在席人数", scoreText: "\(viewModel.characters.count)", evaluationText: "位成员", isHighlighted: true)
                    ArcaneStatBadge(title: "均等阶", scoreText: String(format: "%.1f", summary.avgLevel), evaluationText: viewModel.rulesetStrategy.tierTerm)
                    ArcaneStatBadge(title: "小队总 HP", scoreText: "\(summary.totalCurrentHP)/\(summary.totalMaxHP)", evaluationText: "生命池")
                    ArcaneStatBadge(title: "最高察觉", scoreText: "\(summary.topPassivePerception)", evaluationText: "队伍哨兵")
                }

                ForEach(viewModel.characters) { character in
                    let passive = CharacterCombatCalculator.passiveScores(for: character, strategy: viewModel.rulesetStrategy)
                    HStack(spacing: 8) {
                        Button {
                            viewModel.openCharacter(character)
                        } label: {
                            ArcaneListRow(
                                emblem: character.portraitSigil,
                                accentColor: Color(hex: character.accentHex),
                                title: "\(character.name) · Lv.\(character.levelOrTier)",
                                subtitle: "\(character.archetypeOrClass) · AC \(character.armorOrDefense) · 被动察觉 \(passive.perception)"
                            ) {
                                VStack(alignment: .trailing, spacing: 4) {
                                    Text("HP \(character.currentHP)/\(character.maxHP)")
                                        .font(ArcaneTypography.numericSmall)
                                        .foregroundStyle(character.isCriticalCondition ? theme.waxSealCrimson : theme.emeraldSuccess)
                                    ArcaneHealthBar(currentHP: character.currentHP, maxHP: character.maxHP, compact: true)
                                        .frame(width: 68)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("campaignDetail.characterRow.\(character.name)")

                        Button {
                            viewModel.removeCharacterFromCampaign(character)
                        } label: {
                            Image(systemName: "person.badge.minus")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(theme.mutedText)
                                .frame(width: 32, height: 48)
                                .background(theme.cardSurface.opacity(0.65))
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("campaignDetail.unlinkCharacter.\(character.name)")
                    }
                }
            }
        }
    }

    private var combatEncountersSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            ArcaneSectionHeader("先攻战斗遭遇", subtitle: "点击直达实时先攻指挥台或拉起战役骰盘") {
                HStack(spacing: 6) {
                    ArcaneButton("投骰", systemImage: "die.face.5.fill", variant: .parchmentSecondary, compact: true) {
                        viewModel.openCampaignQuickDice()
                    }
                    .accessibilityIdentifier("campaignDetail.quickDiceButton")

                    ArcaneButton("先攻台", systemImage: "bolt.shield.fill", variant: .brassPrimary, compact: true) {
                        container.router.switchTab(to: .combat)
                    }
                    .accessibilityIdentifier("campaignDetail.openCombatTabButton")
                }
            }

            if viewModel.encounters.isEmpty {
                ArcaneCard(padding: 14) {
                    Text("本战役尚未录得先攻遭遇，点击右上角「先攻台」即可快速导入小队并置入生物开战。")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.secondaryText)
                }
            } else {
                ForEach(viewModel.encounters) { enc in
                    let state = CombatStateFactory.state(for: enc.phase)
                    Button {
                        viewModel.openCombatEncounter(enc)
                    } label: {
                        ArcaneListRow(
                            emblem: .crossedBlades,
                            accentColor: enc.phase == .turnActive ? theme.candleAccent : theme.brassPrimary,
                            title: enc.title,
                            subtitle: "第 \(enc.currentRound) 轮 · \(enc.combatants.count) 单位 · \(enc.difficultyRating.isEmpty ? state.badgeTitle : enc.difficultyRating)"
                        ) {
                            ArcaneChipTag(state.badgeTitle, tintColor: enc.phase == .concluded ? theme.emeraldSuccess : theme.candleAccent)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("campaignDetail.encounterRow.\(enc.title)")
                }
            }
        }
    }

    private var sessionsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            ArcaneSectionHeader("团务日志卷宗", subtitle: "按幕次倒序记录开团编年") {
                HStack(spacing: 6) {
                    ArcaneButton("开团台", systemImage: "timer", variant: .parchmentSecondary, compact: true) {
                        viewModel.openPrimarySessionConsole()
                    }
                    .accessibilityIdentifier("campaignDetail.openLiveConsoleButton")

                    ArcaneButton("记录新团", systemImage: "square.and.pencil", variant: .brassPrimary, compact: true) {
                        viewModel.openCreateSession()
                    }
                    .accessibilityIdentifier("campaignDetail.addSessionButton")
                }
            }

            if viewModel.sessions.isEmpty {
                ArcaneCard(padding: 14) {
                    Text("尚未录得开团记录，点击「记录新团」写入第一幕冒险纪要与主持人密注。")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.secondaryText)
                }
            } else {
                ForEach(viewModel.sessions) { session in
                    let sessionState = SessionLifecycleStateFactory.state(for: session.phase)
                    Button {
                        viewModel.openSession(session)
                    } label: {
                        ArcaneListRow(
                            emblem: sessionState.isWaxSealed ? .waxSeal : .ancientScroll,
                            accentColor: sessionState.isWaxSealed ? theme.waxSealCrimson : theme.brassPrimary,
                            title: session.formattedHeadline,
                            subtitle: session.summary.isEmpty ? session.formattedDuration : session.summary
                        ) {
                            ArcaneChipTag(sessionState.badgeLabel, tintColor: sessionState.isWaxSealed ? theme.waxSealCrimson : theme.brassPrimary)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("campaignDetail.sessionRow.\(session.title)")
                }
            }
        }
    }

    @ViewBuilder
    private var npcsPreviewSection: some View {
        if !viewModel.npcs.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("卷宗重要人物 (NPC)", subtitle: "点击可揭封查阅外貌、态度与暗线议程")
                ForEach(viewModel.npcs) { npc in
                    Button {
                        viewModel.openNPC(npc)
                    } label: {
                        ArcaneListRow(
                            emblem: npc.emblem,
                            accentColor: npc.disposition == .wary || npc.disposition == .hostile ? theme.candleAccent : theme.emeraldSuccess,
                            title: npc.name,
                            subtitle: "\(npc.titleOrRole) · \(npc.vitalStatus.displayName)"
                        ) {
                            ArcaneChipTag(npc.disposition.displayName)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("campaignDetail.npcRow.\(npc.name)")
                }
            }
        }
    }

    private var extensionContractsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            ArcaneSectionHeader("后续扩展模块接口插槽", subtitle: "通过 AtlasModuleRegistry 标准化挂接，领域模型与仓储已就绪")
            ForEach(viewModel.reservedModules) { module in
                ArcaneListRow(
                    emblem: module.emblem,
                    accentColor: theme.mutedText,
                    title: "第 \(module.targetStep) 步 · \(module.title)",
                    subtitle: module.subtitle
                ) {
                    ArcaneChipTag(module.status.displayBadge, tintColor: theme.brassPrimary)
                }
            }
        }
    }
}
