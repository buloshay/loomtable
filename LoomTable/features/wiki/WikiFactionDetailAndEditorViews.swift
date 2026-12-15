//
//  WikiFactionDetailAndEditorViews.swift
//  LoomTable
//
//  【职责说明】：实现派系设定集深度详情页（纹章徽记、影响力、队伍声望动态调节与演变日志、PC↔派系独立声望矩阵、公开/秘密议程、成员 NPC 与盟敌外交）及编辑器。
//  【设计模式】：MVVM View + ViewModel + 命令调度。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import Observation
import SwiftUI

// MARK: - 1. 派系详情 ViewModel

/// 【职责说明】：驱动派系详情页的声望调整、PC 独立关系度调节、成员聚合与双向链接展示。
/// 【设计模式】：MVVM ViewModel。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
@Observable
public final class WikiFactionDetailViewModel {
    public let campaignId: UUID
    public let factionId: UUID
    private let container: AppContainer
    private var eventToken: EventSubscriptionToken?

    public private(set) var faction: Faction?
    public private(set) var leaderNPC: NPC?
    public private(set) var headquarters: Location?
    public private(set) var memberNPCs: [NPC] = []
    public private(set) var allyFactions: [Faction] = []
    public private(set) var rivalFactions: [Faction] = []
    public private(set) var campaignCharacters: [Character] = []
    public private(set) var allRefs: [WikiEntityRef] = []
    public private(set) var linkIndex: WikiBidirectionalLinkIndex
    public var isHiddenAgendaRevealed: Bool = false

    public init(campaignId: UUID, factionId: UUID, container: AppContainer) {
        self.campaignId = campaignId
        self.factionId = factionId
        self.container = container
        self.linkIndex = WikiBidirectionalLinkIndex(campaignId: campaignId)
        reload()
        if let faction {
            WikiEntryContextActionHelper.recordVisit(
                container: container,
                campaignId: campaignId,
                kind: .faction,
                entityId: faction.id,
                title: faction.name,
                subtitle: faction.reputationLabel
            )
        }
        self.eventToken = container.eventBus.subscribe { [weak self] _ in
            self?.reload()
        }
    }

    public func reload() {
        do {
            let npcs = try container.npcRepository.fetchNPCs(campaignId: campaignId)
            let locs = try container.locationRepository.fetchLocations(campaignId: campaignId)
            let quests = try container.questRepository.fetchQuests(campaignId: campaignId)
            let items = try container.itemRepository.fetchItems(campaignId: campaignId)
            let factions = try container.factionRepository.fetchFactions(campaignId: campaignId)
            let sessions = try container.sessionRepository.fetchSessions(campaignId: campaignId)
            let events = try container.chronicleRepository.fetchEvents(campaignId: campaignId)
            let chars = try container.characterRepository.fetchCharacters(campaignId: campaignId)

            let current = factions.first(where: { $0.id == factionId })
            self.faction = current
            self.campaignCharacters = chars
            if let current {
                self.leaderNPC = current.leaderNPCId.flatMap { lid in npcs.first(where: { $0.id == lid }) }
                self.headquarters = current.headquartersLocationId.flatMap { hid in locs.first(where: { $0.id == hid }) }
                self.memberNPCs = npcs.filter {
                    $0.factionId == current.id || current.wikiProfile.memberNPCIds.contains($0.id) || $0.id == current.leaderNPCId
                }
                self.allyFactions = factions.filter { current.allyFactionIds.contains($0.id) }
                self.rivalFactions = factions.filter { current.rivalFactionIds.contains($0.id) }
            }

            self.allRefs = WikiLinkParserAndIndexEngine.collectAllRefs(
                npcs: npcs,
                locations: locs,
                quests: quests,
                items: items,
                factions: factions
            )
            self.linkIndex = WikiLinkParserAndIndexEngine.buildIndex(
                campaignId: campaignId,
                npcs: npcs,
                locations: locs,
                quests: quests,
                items: items,
                factions: factions,
                sessions: sessions,
                chronicleEvents: events
            )
        } catch {
            container.router.showToast("读取派系档案失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func adjustPartyReputation(by delta: Int, reason: String) {
        guard let faction else { return }
        let targetScore = max(-100, min(100, faction.reputationScore + delta))
        guard targetScore != faction.reputationScore else { return }
        let cmd = AdjustFactionReputationCommand(
            faction: faction,
            newScore: targetScore,
            reason: reason.isEmpty ? (delta > 0 ? "小队获得派系好评" : "与派系利益发生冲突") : reason,
            repository: container.factionRepository,
            eventBus: container.eventBus
        )
        do {
            try container.commandHistory.perform(cmd)
        } catch {
            container.router.showToast("调整声望失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    /// 【业务意图】：调节或初始化某个玩家角色（PC）与当前派系的独立关系度（-100 ~ +100）。
    public func adjustCharacterStanding(character: Character, delta: Int) {
        guard let before = faction else { return }
        var after = before
        if let idx = after.wikiProfile.characterRelations.firstIndex(where: { $0.characterId == character.id }) {
            after.wikiProfile.characterRelations[idx].score = max(-100, min(100, after.wikiProfile.characterRelations[idx].score + delta))
        } else {
            let initial = max(-100, min(100, before.reputationScore + delta))
            after.wikiProfile.characterRelations.append(
                CharacterFactionStanding(
                    characterId: character.id,
                    characterName: character.name,
                    score: initial,
                    rankOrTitle: Faction.reputationLabel(for: initial)
                )
            )
        }
        after.updatedAt = Date()
        do {
            try container.commandHistory.perform(
                SaveFactionCommand(
                    previous: before,
                    updated: after,
                    repository: container.factionRepository,
                    eventBus: container.eventBus,
                    customTitle: "调整「\(character.name)」与「\(after.name)」关系度"
                )
            )
        } catch {
            container.router.showToast("更新关系失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func standing(for character: Character) -> CharacterFactionStanding? {
        faction?.wikiProfile.characterRelations.first(where: { $0.characterId == character.id })
    }

    public func insertToSessionAgenda() {
        guard let faction, let ref = linkIndex.refsById[faction.id] else { return }
        WikiEntryContextActionHelper.insertEntryToSessionAgenda(
            container: container,
            campaignId: campaignId,
            ref: ref,
            linkedLocationId: faction.headquartersLocationId,
            note: faction.publicAgenda
        )
    }

    public func openExportSheet() {
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        container.router.presentSheet(.wikiParchmentExport(.singleEntry(campaignId: campaignId, kind: .faction, entityId: factionId)))
    }

    public func openEdit() {
        guard let faction else { return }
        container.sensoryDispatcher.dispatch(.brassLatch)
        container.router.presentSheet(.editWikiFaction(faction))
    }

    public func requestDelete(onDeleted: @escaping @MainActor () -> Void) {
        guard let faction else { return }
        container.sensoryDispatcher.dispatch(.waxSealStamp)
        container.router.presentConfirm(
            ConfirmDialogPayload(
                title: "移除派系「\(faction.name)」？",
                message: "删除后可通过底部撤销条还原全部成员与声望演变记录。",
                confirmTitle: "确认删除",
                cancelTitle: "保留",
                isDestructive: true
            ) { [weak self] in
                guard let self else { return }
                self.container.router.dismissConfirm()
                do {
                    try self.container.commandHistory.perform(
                        DeleteFactionCommand(faction: faction, repository: self.container.factionRepository, eventBus: self.container.eventBus)
                    )
                    onDeleted()
                } catch {
                    self.container.router.showToast("删除失败：\(error.localizedDescription)", tone: .crimsonAlert)
                }
            }
        )
    }
}

// MARK: - 2. 派系深度详情视图

/// 【职责说明】：派系设定集深度档案页。
/// 【设计模式】：MVVM View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WikiFactionDetailView: View {
    @Environment(\.arcaneTheme) private var theme
    @State private var viewModel: WikiFactionDetailViewModel
    @State private var reputationReason: String = ""
    private let container: AppContainer

    public init(campaignId: UUID, factionId: UUID, container: AppContainer) {
        self.container = container
        self._viewModel = State(initialValue: WikiFactionDetailViewModel(campaignId: campaignId, factionId: factionId, container: container))
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(
                title: viewModel.faction?.name ?? "派系档案",
                subtitle: viewModel.faction?.reputationLabel ?? "FACTION ARCHIVE",
                onBack: { container.router.popCampaignPath() }
            ) {
                HStack(spacing: 8) {
                    Button {
                        viewModel.openExportSheet()
                    } label: {
                        Image(systemName: "photo.on.rectangle")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(theme.brassBrightHighlight)
                            .frame(width: 34, height: 34)
                            .background(theme.cardSurface)
                            .clipShape(Circle())
                            .overlay {
                                Circle().stroke(theme.brassBorderStroke.opacity(0.55), lineWidth: 1)
                            }
                    }
                    .buttonStyle(.plain)

                    ArcaneButton("编辑", systemImage: "pencil", variant: .parchmentSecondary, compact: true) {
                        viewModel.openEdit()
                    }

                    Button {
                        viewModel.requestDelete {
                            container.router.popCampaignPath()
                        }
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
                }
            }

            if let faction = viewModel.faction {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: ArcaneMetrics.spacingM) {
                        heroCard(faction: faction)
                        reputationCard(faction: faction)
                        pcRelationsCard(faction: faction)
                        agendaCard(faction: faction)
                        membersAndDiplomacyCard
                        WikiBidirectionalLinksPanel(
                            entityId: faction.id,
                            campaignId: viewModel.campaignId,
                            linkIndex: viewModel.linkIndex,
                            container: container
                        )
                    }
                    .padding(.horizontal, ArcaneMetrics.spacingM)
                    .padding(.top, ArcaneMetrics.spacingM)
                    .padding(.bottom, 120)
                }
            } else {
                ArcaneEmptyState(title: "派系档案已移除", message: "可通过底部撤销条还原。", dieKind: .d12)
                    .padding()
                Spacer()
            }
        }
        .navigationBarBackButtonHidden(true)
        .arcaneBackdrop(starSeed: 661, showStarMap: true)
    }

    private func heroCard(faction: Faction) -> some View {
        ArcaneCard(accentColor: Color(hex: WikiEntityKind.faction.accentHex), showContourBackdrop: true, contourSeed: 811, showCandleGlow: true) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 14) {
                    ProceduralHeraldryCanvas(config: faction.resolvedHeraldry, showMottoRibbon: true)
                        .frame(width: 74, height: 74)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(faction.name)
                            .font(ArcaneTypography.pageTitle)
                            .foregroundStyle(theme.primaryText)
                        if !faction.motto.isEmpty {
                            Text("「\(faction.motto)」")
                                .font(ArcaneTypography.captionNote.italic())
                                .foregroundStyle(theme.brassBrightHighlight)
                        }
                        HStack(spacing: 6) {
                            ArcaneChipTag("影响力 \(faction.influenceTier) 阶", tintColor: theme.brassPrimary)
                            ArcaneChipTag(faction.reputationLabel, tintColor: faction.reputationScore >= 20 ? theme.emeraldSuccess : (faction.reputationScore <= -20 ? theme.waxSealCrimson : theme.brassPrimary))
                        }
                    }
                }

                if !faction.wikiProfile.influenceScope.isEmpty {
                    Text("辐射范围：\(faction.wikiProfile.influenceScope)")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.secondaryText)
                }

                HStack(spacing: 8) {
                    if let leader = viewModel.leaderNPC {
                        Button {
                            container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: .npc, entityId: leader.id)
                        } label: {
                            ArcaneChipTag("领袖：\(leader.name)", systemImage: "crown.fill")
                        }
                        .buttonStyle(.plain)
                    }
                    if let hq = viewModel.headquarters {
                        Button {
                            container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: .location, entityId: hq.id)
                        } label: {
                            ArcaneChipTag("总舵：\(hq.name)", systemImage: "mappin")
                        }
                        .buttonStyle(.plain)
                    }
                }

                ArcaneButton("嵌入团务议程", systemImage: "text.badge.plus", variant: .parchmentSecondary, compact: true) {
                    viewModel.insertToSessionAgenda()
                }
            }
        }
    }

    private func reputationCard(faction: Faction) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("小队总体关系度与演变历史", subtitle: "当前分值 \(faction.reputationScore)（-100 死敌 ~ +100 敬崇）")

                // 声望条可视化
                ArcaneHealthBar(
                    currentHP: faction.reputationScore + 100,
                    maxHP: 200,
                    compact: false
                )

                ArcaneTextField(label: "", placeholder: "变动缘由（如：护送商队抵达/揭穿私吞账目）", text: $reputationReason)

                HStack(spacing: 8) {
                    ArcaneButton("-15", variant: .crimsonDestructive, compact: true) {
                        viewModel.adjustPartyReputation(by: -15, reason: reputationReason)
                        reputationReason = ""
                    }
                    ArcaneButton("-5", variant: .ghostOutline, compact: true) {
                        viewModel.adjustPartyReputation(by: -5, reason: reputationReason)
                        reputationReason = ""
                    }
                    Spacer()
                    ArcaneButton("+5", variant: .parchmentSecondary, compact: true) {
                        viewModel.adjustPartyReputation(by: 5, reason: reputationReason)
                        reputationReason = ""
                    }
                    ArcaneButton("+15", variant: .brassPrimary, compact: true) {
                        viewModel.adjustPartyReputation(by: 15, reason: reputationReason)
                        reputationReason = ""
                    }
                }

                if !faction.wikiProfile.partyStandingHistory.isEmpty {
                    ArcaneDivider()
                    ForEach(faction.wikiProfile.partyStandingHistory.reversed()) { log in
                        HStack(spacing: 8) {
                            Text("\(log.previousScore) → \(log.newScore)")
                                .font(ArcaneTypography.numericSmall)
                                .foregroundStyle(log.newScore >= log.previousScore ? theme.emeraldSuccess : theme.waxSealCrimson)
                            Text(log.reason)
                                .font(ArcaneTypography.captionNote)
                                .foregroundStyle(theme.primaryText)
                            Spacer()
                        }
                    }
                }
            }
        }
    }

    private func pcRelationsCard(faction: Faction) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("PC ↔ 派系独立关系度矩阵", subtitle: "每位冒险者在派系眼中的差异化立场")
                if viewModel.campaignCharacters.isEmpty {
                    Text("当前战役尚无在席冒险角色。")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.mutedText)
                } else {
                    ForEach(viewModel.campaignCharacters) { char in
                        let st = viewModel.standing(for: char)
                        let score = st?.score ?? faction.reputationScore
                        HStack(spacing: 10) {
                            ArcaneSigilCanvas(emblem: char.portraitSigil, accentColor: Color(hex: char.accentHex))
                                .frame(width: 30, height: 30)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(char.name)
                                    .font(ArcaneTypography.captionNote.weight(.semibold))
                                    .foregroundStyle(theme.primaryText)
                                Text(st?.rankOrTitle ?? Faction.reputationLabel(for: score))
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(theme.secondaryText)
                            }
                            Spacer()
                            HStack(spacing: 6) {
                                ArcaneButton("-5", variant: .ghostOutline, compact: true) {
                                    viewModel.adjustCharacterStanding(character: char, delta: -5)
                                }
                                Text(score >= 0 ? "+\(score)" : "\(score)")
                                    .font(ArcaneTypography.numericSmall)
                                    .foregroundStyle(score >= 20 ? theme.emeraldSuccess : (score <= -20 ? theme.waxSealCrimson : theme.brassBrightHighlight))
                                    .frame(width: 36, alignment: .center)
                                ArcaneButton("+5", variant: .parchmentSecondary, compact: true) {
                                    viewModel.adjustCharacterStanding(character: char, delta: 5)
                                }
                            }
                        }
                        .padding(8)
                        .background(theme.inputSlotBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }
            }
        }
    }

    private func agendaCard(faction: Faction) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("公开宗旨与隐秘议程") {
                    ArcaneButton(viewModel.isHiddenAgendaRevealed ? "加封密谋" : "揭封密谋", variant: .crimsonDestructive, compact: true) {
                        container.sensoryDispatcher.dispatch(.waxSealStamp)
                        viewModel.isHiddenAgendaRevealed.toggle()
                    }
                }
                WikiRichLinkedTextView(
                    text: faction.publicAgenda,
                    refs: viewModel.allRefs,
                    onTapResolvedLink: { ref in
                        container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: ref.kind, entityId: ref.id)
                    }
                )
                if !faction.wikiProfile.resourcesAndStrength.isEmpty {
                    Text("势力实力：\(faction.wikiProfile.resourcesAndStrength)")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.secondaryText)
                }
                if viewModel.isHiddenAgendaRevealed && !faction.hiddenAgenda.isEmpty {
                    ArcaneDivider()
                    WikiRichLinkedTextView(
                        text: "秘密议程：" + faction.hiddenAgenda,
                        refs: viewModel.allRefs,
                        onTapResolvedLink: { ref in
                            container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: ref.kind, entityId: ref.id)
                        }
                    )
                }
            }
        }
    }

    private var membersAndDiplomacyCard: some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("派系成员与纵横外交")
                if viewModel.memberNPCs.isEmpty && viewModel.allyFactions.isEmpty && viewModel.rivalFactions.isEmpty {
                    Text("尚未关联成员 NPC 或盟友/宿敌势力。")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.mutedText)
                } else {
                    ForEach(viewModel.memberNPCs) { npc in
                        Button {
                            container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: .npc, entityId: npc.id)
                        } label: {
                            ArcaneListRow(emblem: npc.emblem, title: npc.name, subtitle: "成员 · \(npc.titleOrRole)") {
                                ArcaneChipTag(npc.vitalStatus.displayName)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    ForEach(viewModel.allyFactions) { ally in
                        Button {
                            container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: .faction, entityId: ally.id)
                        } label: {
                            ArcaneListRow(emblem: ally.emblem, accentColor: theme.emeraldSuccess, title: "同盟：\(ally.name)", subtitle: ally.motto) {
                                ArcaneChipTag("盟友", tintColor: theme.emeraldSuccess)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    ForEach(viewModel.rivalFactions) { rival in
                        Button {
                            container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: .faction, entityId: rival.id)
                        } label: {
                            ArcaneListRow(emblem: rival.emblem, accentColor: theme.waxSealCrimson, title: "宿敌：\(rival.name)", subtitle: rival.motto) {
                                ArcaneChipTag("敌对", tintColor: theme.waxSealCrimson)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

// MARK: - 3. 派系编辑器 Sheet

/// 【职责说明】：派系创建与深度编辑表单。
/// 【设计模式】：MVVM Sheet View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WikiFactionEditorSheet: View {
    @Environment(\.arcaneTheme) private var theme
    private let container: AppContainer
    private let campaignId: UUID
    private let originalFaction: Faction?

    @State private var name: String
    @State private var motto: String
    @State private var emblem: ArcaneEmblem
    @State private var influenceTier: Int
    @State private var reputationScore: Int
    @State private var leaderNPCId: UUID?
    @State private var headquartersLocationId: UUID?
    @State private var influenceScope: String
    @State private var resourcesAndStrength: String
    @State private var publicAgenda: String
    @State private var hiddenAgenda: String
    @State private var allyIds: Set<UUID>
    @State private var rivalIds: Set<UUID>
    @State private var tagsInput: String
    @State private var nameError: String? = nil

    private let availableNPCs: [NPC]
    private let availableLocations: [Location]
    private let otherFactions: [Faction]
    private let availableRefs: [WikiEntityRef]

    public init(container: AppContainer, campaignId: UUID, editing faction: Faction? = nil, prefillName: String? = nil) {
        self.container = container
        self.campaignId = campaignId
        self.originalFaction = faction

        let npcs = (try? container.npcRepository.fetchNPCs(campaignId: campaignId)) ?? []
        let locs = (try? container.locationRepository.fetchLocations(campaignId: campaignId)) ?? []
        let quests = (try? container.questRepository.fetchQuests(campaignId: campaignId)) ?? []
        let items = (try? container.itemRepository.fetchItems(campaignId: campaignId)) ?? []
        let facs = (try? container.factionRepository.fetchFactions(campaignId: campaignId)) ?? []

        self.availableNPCs = npcs
        self.availableLocations = locs
        self.otherFactions = facs.filter { $0.id != faction?.id }
        self.availableRefs = WikiLinkParserAndIndexEngine.collectAllRefs(npcs: npcs, locations: locs, quests: quests, items: items, factions: facs)

        if let faction {
            _name = State(initialValue: faction.name)
            _motto = State(initialValue: faction.motto)
            _emblem = State(initialValue: faction.emblem)
            _influenceTier = State(initialValue: faction.influenceTier)
            _reputationScore = State(initialValue: faction.reputationScore)
            _leaderNPCId = State(initialValue: faction.leaderNPCId)
            _headquartersLocationId = State(initialValue: faction.headquartersLocationId)
            _influenceScope = State(initialValue: faction.wikiProfile.influenceScope)
            _resourcesAndStrength = State(initialValue: faction.wikiProfile.resourcesAndStrength)
            _publicAgenda = State(initialValue: faction.publicAgenda)
            _hiddenAgenda = State(initialValue: faction.hiddenAgenda)
            _allyIds = State(initialValue: Set(faction.allyFactionIds))
            _rivalIds = State(initialValue: Set(faction.rivalFactionIds))
            _tagsInput = State(initialValue: faction.tags.joined(separator: "，"))
        } else {
            _name = State(initialValue: prefillName ?? "")
            _motto = State(initialValue: "")
            _emblem = State(initialValue: .anchorShield)
            _influenceTier = State(initialValue: 4)
            _reputationScore = State(initialValue: 0)
            _leaderNPCId = State(initialValue: nil)
            _headquartersLocationId = State(initialValue: nil)
            _influenceScope = State(initialValue: "")
            _resourcesAndStrength = State(initialValue: "")
            _publicAgenda = State(initialValue: "")
            _hiddenAgenda = State(initialValue: "")
            _allyIds = State(initialValue: [])
            _rivalIds = State(initialValue: [])
            _tagsInput = State(initialValue: "")
        }
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(title: originalFaction == nil ? "建立新派系" : "修订派系志", subtitle: "FACTION WIKI EDITOR") {
                ArcaneButton("取消", variant: .ghostOutline, compact: true) {
                    container.router.dismissSheet()
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    ArcaneCard {
                        VStack(alignment: .leading, spacing: 12) {
                            ArcaneSectionHeader("派系纲领与势力格局")
                            ArcaneTextField(label: "派系名称（必填）", placeholder: "例如：雾港星象学社", text: $name, systemImage: "shield.fill", errorMessage: nameError, inputIdentifier: "wikiFactionEditor.nameField")
                            ArcaneTextField(label: "组织箴言", placeholder: "仰观星轨，不欺毫厘", text: $motto)
                            ArcaneStepper(title: "影响力层级 (1~10)", value: $influenceTier, range: 1...10)
                            ArcaneStepper(title: "初始声望 (-100~100)", value: $reputationScore, range: -100...100, step: 5)
                            ArcaneTextField(label: "辐射范围", placeholder: "覆盖街区、行业或海域...", text: $influenceScope)
                            ArcaneTextField(label: "资源与武装概述", placeholder: "兵力、财库或秘术底蕴...", text: $resourcesAndStrength)

                            Text("派系首脑")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.mutedText)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ArcaneChipTag("未定", isSelected: leaderNPCId == nil) { leaderNPCId = nil }
                                    ForEach(availableNPCs) { npc in
                                        ArcaneChipTag(npc.name, isSelected: leaderNPCId == npc.id) { leaderNPCId = npc.id }
                                    }
                                }
                            }

                            Text("总舵据点")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.mutedText)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ArcaneChipTag("秘密流动", isSelected: headquartersLocationId == nil) { headquartersLocationId = nil }
                                    ForEach(availableLocations) { loc in
                                        ArcaneChipTag(loc.name, isSelected: headquartersLocationId == loc.id) { headquartersLocationId = loc.id }
                                    }
                                }
                            }
                        }
                    }

                    ArcaneCard {
                        VStack(alignment: .leading, spacing: 12) {
                            ArcaneSectionHeader("公私议程与外交关系")
                            WikiLinkTextEditor(label: "公开议程（支持 [[链接]]）", placeholder: "对外宣称的使命与合作方式...", text: $publicAgenda, availableRefs: availableRefs, minHeight: 82)
                            WikiLinkTextEditor(label: "GM 隐秘议程", placeholder: "幕后真正图谋...", text: $hiddenAgenda, availableRefs: availableRefs, minHeight: 82)

                            if !otherFactions.isEmpty {
                                Text("盟友派系")
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(theme.emeraldSuccess)
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 6) {
                                        ForEach(otherFactions) { f in
                                            ArcaneChipTag(f.name, isSelected: allyIds.contains(f.id)) {
                                                if allyIds.contains(f.id) { allyIds.remove(f.id) } else {
                                                    allyIds.insert(f.id)
                                                    rivalIds.remove(f.id)
                                                }
                                            }
                                        }
                                    }
                                }
                                Text("敌对竞争派系")
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(theme.waxSealCrimson)
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 6) {
                                        ForEach(otherFactions) { f in
                                            ArcaneChipTag(f.name, isSelected: rivalIds.contains(f.id)) {
                                                if rivalIds.contains(f.id) { rivalIds.remove(f.id) } else {
                                                    rivalIds.insert(f.id)
                                                    allyIds.remove(f.id)
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                            ArcaneTextField(label: "标签（逗号分隔）", placeholder: "工匠，商团", text: $tagsInput)
                        }
                    }

                    ArcaneButton(originalFaction == nil ? "建档派系" : "保存修订", systemImage: "checkmark.seal.fill", variant: .brassPrimary, fullWidth: true) {
                        saveFaction()
                    }
                    .accessibilityIdentifier("wikiFactionEditor.saveButton")
                }
                .padding(ArcaneMetrics.spacingM)
                .padding(.bottom, 40)
            }
        }
        .arcaneBackdrop(starSeed: 673, showStarMap: false)
    }

    private func saveFaction() {
        nameError = nil
        let parsedTags = tagsInput
            .split { $0 == "," || $0 == "，" || $0 == "、" }
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let now = Date()
        var profile = originalFaction?.wikiProfile ?? FactionWikiProfile()
        profile.influenceScope = influenceScope.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.resourcesAndStrength = resourcesAndStrength.trimmingCharacters(in: .whitespacesAndNewlines)

        let draft = Faction(
            id: originalFaction?.id ?? UUID(),
            campaignId: campaignId,
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            motto: motto.trimmingCharacters(in: .whitespacesAndNewlines),
            emblem: emblem,
            influenceTier: influenceTier,
            reputationScore: reputationScore,
            headquartersLocationId: headquartersLocationId,
            leaderNPCId: leaderNPCId,
            publicAgenda: publicAgenda.trimmingCharacters(in: .whitespacesAndNewlines),
            hiddenAgenda: hiddenAgenda.trimmingCharacters(in: .whitespacesAndNewlines),
            allyFactionIds: Array(allyIds),
            rivalFactionIds: Array(rivalIds),
            tags: parsedTags,
            isSample: originalFaction?.isSample ?? false,
            wikiProfile: profile,
            createdAt: originalFaction?.createdAt ?? now,
            updatedAt: now
        )

        do {
            try DomainValidator.validate(draft)
            try container.commandHistory.perform(
                SaveFactionCommand(previous: originalFaction, updated: draft, repository: container.factionRepository, eventBus: container.eventBus)
            )
            container.router.dismissSheet()
        } catch let err as DomainValidationError {
            container.sensoryDispatcher.dispatch(.waxSealStamp)
            if err.field == "name" {
                nameError = err.message
            } else {
                container.router.showToast(err.message, tone: .crimsonAlert)
            }
        } catch {
            container.router.showToast("保存失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }
}
