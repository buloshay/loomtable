//
//  WikiHubViewModel.swift
//  LoomTable
//
//  【职责说明】：管理战役设定集 Wiki 总控台（5 类条目分页筛选、双向链接索引、最近访问记录、扩容包装载及跨条目跳转）。
//  【设计模式】：MVVM ViewModel + 观察者事件订阅 + 命令调度。
//  【设计原则】：遵循单一职责原则 (SRP)、依赖倒置原则 (DIP) 与迪米特法则 (LoD)。
//

import Foundation
import Observation

/// 【职责说明】：设定集 Wiki 总控台与单条目公共上下文 ViewModel。
/// 【设计模式】：MVVM ViewModel。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
@Observable
public final class WikiHubViewModel {
    public let campaignId: UUID
    private let container: AppContainer
    private var eventToken: EventSubscriptionToken?

    public private(set) var campaign: Campaign?
    public private(set) var npcs: [NPC] = []
    public private(set) var locations: [Location] = []
    public private(set) var quests: [Quest] = []
    public private(set) var items: [Item] = []
    public private(set) var factions: [Faction] = []
    public private(set) var sessions: [SessionLog] = []
    public private(set) var characters: [Character] = []
    public private(set) var encounters: [CombatEncounter] = []
    public private(set) var chronicleEvents: [ChronicleEvent] = []
    public private(set) var linkIndex: WikiBidirectionalLinkIndex

    public var selectedKind: WikiEntityKind
    public var searchQuery: String = ""
    public var selectedTag: String? = nil
    public var statusFilter: String = ""
    public var showOnlySecretsOrHidden: Bool = false

    public init(
        campaignId: UUID,
        initialTab: WikiEntityKind = .npc,
        container: AppContainer
    ) {
        self.campaignId = campaignId
        self.selectedKind = initialTab
        self.container = container
        self.linkIndex = WikiBidirectionalLinkIndex(campaignId: campaignId)
        reload()
        self.eventToken = container.eventBus.subscribe { [weak self] _ in
            self?.reload()
        }
    }

    public func reload() {
        do {
            self.campaign = try container.campaignRepository.fetchCampaign(id: campaignId)
            self.npcs = try container.npcRepository.fetchNPCs(campaignId: campaignId)
            self.locations = try container.locationRepository.fetchLocations(campaignId: campaignId)
            self.quests = try container.questRepository.fetchQuests(campaignId: campaignId)
            self.items = try container.itemRepository.fetchItems(campaignId: campaignId)
            self.factions = try container.factionRepository.fetchFactions(campaignId: campaignId)
            self.sessions = try container.sessionRepository.fetchSessions(campaignId: campaignId)
            self.characters = try container.characterRepository.fetchCharacters(campaignId: campaignId)
            self.encounters = try container.encounterRepository.fetchEncounters(campaignId: campaignId)
            self.chronicleEvents = try container.chronicleRepository.fetchEvents(campaignId: campaignId)
            self.linkIndex = WikiLinkParserAndIndexEngine.buildIndex(
                campaignId: campaignId,
                npcs: npcs,
                locations: locations,
                quests: quests,
                items: items,
                factions: factions,
                sessions: sessions,
                chronicleEvents: chronicleEvents
            )
        } catch {
            container.router.showToast("读取设定集档案失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    /// 全部条目统一引用列表（供 `[[` 自动补全使用）。
    public var allEntityRefs: [WikiEntityRef] {
        WikiLinkParserAndIndexEngine.collectAllRefs(
            npcs: npcs,
            locations: locations,
            quests: quests,
            items: items,
            factions: factions
        )
    }

    /// 当前分栏可用的全部标签汇总。
    public var availableTagsInSelectedKind: [String] {
        let raw: [String] = switch selectedKind {
        case .npc: npcs.flatMap(\.tags)
        case .location: locations.flatMap(\.tags)
        case .quest: quests.flatMap(\.tags)
        case .item: items.flatMap(\.tags)
        case .faction: factions.flatMap(\.tags)
        }
        return Array(Set(raw)).sorted()
    }

    public var filteredNPCs: [NPC] {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        return npcs.filter { npc in
            if let tag = selectedTag, !npc.tags.contains(tag) { return false }
            if showOnlySecretsOrHidden && npc.isRevealedToPlayers { return false }
            if q.isEmpty { return true }
            return npc.name.localizedCaseInsensitiveContains(q)
                || npc.titleOrRole.localizedCaseInsensitiveContains(q)
                || npc.speciesOrOrigin.localizedCaseInsensitiveContains(q)
                || npc.tags.contains { $0.localizedCaseInsensitiveContains(q) }
        }
    }

    public var filteredLocations: [Location] {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        return locations.filter { loc in
            if let tag = selectedTag, !loc.tags.contains(tag) { return false }
            if showOnlySecretsOrHidden && loc.isExplored { return false }
            if q.isEmpty { return true }
            return loc.name.localizedCaseInsensitiveContains(q)
                || loc.regionSubtitle.localizedCaseInsensitiveContains(q)
                || loc.summary.localizedCaseInsensitiveContains(q)
        }
    }

    public var filteredQuests: [Quest] {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        return quests.filter { quest in
            if let tag = selectedTag, !quest.tags.contains(tag) { return false }
            if showOnlySecretsOrHidden && quest.status != .active { return false }
            if q.isEmpty { return true }
            return quest.title.localizedCaseInsensitiveContains(q)
                || quest.summary.localizedCaseInsensitiveContains(q)
                || quest.status.displayName.localizedCaseInsensitiveContains(q)
        }
    }

    public var filteredItems: [Item] {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        return items.filter { item in
            if let tag = selectedTag, !item.tags.contains(tag) { return false }
            if showOnlySecretsOrHidden && item.isIdentified { return false }
            if q.isEmpty { return true }
            return item.name.localizedCaseInsensitiveContains(q)
                || item.loreDescription.localizedCaseInsensitiveContains(q)
                || item.wikiProfile.holderLabel.localizedCaseInsensitiveContains(q)
        }
    }

    public var filteredFactions: [Faction] {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        return factions.filter { faction in
            if let tag = selectedTag, !faction.tags.contains(tag) { return false }
            if q.isEmpty { return true }
            return faction.name.localizedCaseInsensitiveContains(q)
                || faction.motto.localizedCaseInsensitiveContains(q)
                || faction.publicAgenda.localizedCaseInsensitiveContains(q)
        }
    }

    /// 是否支持装载《雾港星钟 · 潮汐密约》设定集扩容包（且尚未装载）。
    public var canLoadLoreExpansionPack: Bool {
        guard let campaign, campaign.isSample else { return false }
        return !locations.contains(where: { $0.name == "高崖星象观象台" })
    }

    public func loadLoreExpansionPack() {
        guard canLoadLoreExpansionPack else {
            container.router.showToast("当前战役已装载或非《雾港星钟》示例世界观", tone: .arcaneBrass)
            return
        }
        let bundle = OriginalSampleLoreExpansionCatalog.makeLoreExpansionPack(
            campaignId: campaignId,
            existingLocations: locations,
            existingFactions: factions,
            existingNPCs: npcs
        )
        let cmd = LoadLoreExpansionPackCommand(
            campaignId: campaignId,
            bundle: bundle,
            npcRepository: container.npcRepository,
            locationRepository: container.locationRepository,
            questRepository: container.questRepository,
            itemRepository: container.itemRepository,
            factionRepository: container.factionRepository,
            chronicleRepository: container.chronicleRepository,
            eventBus: container.eventBus
        )
        do {
            try container.commandHistory.perform(cmd)
            container.router.showToast("已扩容 8 NPC · 6 地点 · 4 任务 · 6 物品 · 4 派系", tone: .emeraldSuccess)
        } catch {
            container.router.showToast("装载扩容包失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func count(for kind: WikiEntityKind) -> Int {
        switch kind {
        case .npc: return npcs.count
        case .location: return locations.count
        case .quest: return quests.count
        case .item: return items.count
        case .faction: return factions.count
        }
    }

    // MARK: - 导航与创建动作

    public func openCreateForSelectedKind(prefillName: String? = nil) {
        container.sensoryDispatcher.dispatch(.brassLatch)
        switch selectedKind {
        case .npc:
            container.router.presentSheet(.createWikiNPC(campaignId: campaignId, prefillName: prefillName))
        case .location:
            container.router.presentSheet(.createWikiLocation(campaignId: campaignId, parentId: nil, prefillName: prefillName))
        case .quest:
            container.router.presentSheet(.createWikiQuest(campaignId: campaignId, prefillName: prefillName))
        case .item:
            container.router.presentSheet(.createWikiItem(campaignId: campaignId, prefillName: prefillName))
        case .faction:
            container.router.presentSheet(.createWikiFaction(campaignId: campaignId, prefillName: prefillName))
        }
    }

    public func openEntry(kind: WikiEntityKind, id: UUID) {
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        recordVisitIfPossible(kind: kind, id: id)
        container.router.pushWikiEntry(campaignId: campaignId, kind: kind, entityId: id)
    }

    public func openEntry(ref: WikiEntityRef) {
        openEntry(kind: ref.kind, id: ref.id)
    }

    public func createUnresolvedMention(_ mention: WikiLinkMention) {
        let kind = mention.preferredKind ?? .npc
        container.sensoryDispatcher.dispatch(.brassLatch)
        switch kind {
        case .npc: container.router.presentSheet(.createWikiNPC(campaignId: campaignId, prefillName: mention.targetTitle))
        case .location: container.router.presentSheet(.createWikiLocation(campaignId: campaignId, parentId: nil, prefillName: mention.targetTitle))
        case .quest: container.router.presentSheet(.createWikiQuest(campaignId: campaignId, prefillName: mention.targetTitle))
        case .item: container.router.presentSheet(.createWikiItem(campaignId: campaignId, prefillName: mention.targetTitle))
        case .faction: container.router.presentSheet(.createWikiFaction(campaignId: campaignId, prefillName: mention.targetTitle))
        }
    }

    private func recordVisitIfPossible(kind: WikiEntityKind, id: UUID) {
        guard let ref = linkIndex.refsById[id] else { return }
        let visit = WikiVisitRecord(
            campaignId: campaignId,
            entityId: id,
            kind: kind,
            title: ref.title,
            subtitle: ref.subtitle
        )
        try? container.wikiVisitRepository.recordVisit(visit)
    }
}

/// 【职责说明】：辅助在任意条目详情页内提供双向链接查询与一键插入团务议程的通用助手。
/// 【设计模式】：外观辅助器 (Facade Helper)。
/// 【设计原则】：遵循迪米特法则 (LoD) 与 DRY 原则。
@MainActor
public enum WikiEntryContextActionHelper {

    /// 记录条目访问历史。
    public static func recordVisit(
        container: AppContainer,
        campaignId: UUID,
        kind: WikiEntityKind,
        entityId: UUID,
        title: String,
        subtitle: String
    ) {
        let visit = WikiVisitRecord(
            campaignId: campaignId,
            entityId: entityId,
            kind: kind,
            title: title,
            subtitle: subtitle
        )
        try? container.wikiVisitRepository.recordVisit(visit)
    }

    /// 从任意条目详情页将当前条目一键嵌入最新或筹划中的团务日志议程。
    public static func insertEntryToSessionAgenda(
        container: AppContainer,
        campaignId: UUID,
        ref: WikiEntityRef,
        linkedLocationId: UUID? = nil,
        note: String = ""
    ) {
        do {
            let sessions = try container.sessionRepository.fetchSessions(campaignId: campaignId)
            let targetPlanned = sessions.first(where: { $0.phase == .planned || $0.phase == .inProgress }) ?? sessions.first
            let block = SessionAgendaInsertionService.formatAgendaBlock(for: ref, note: note)

            if let existing = targetPlanned {
                let updated = SessionAgendaInsertionService.appendAgenda(
                    block: block,
                    linkedLocationId: linkedLocationId,
                    to: existing
                )
                let cmd = InsertWikiEntryToSessionAgendaCommand(
                    previousSession: existing,
                    updatedSession: updated,
                    entryLabel: ref.title,
                    repository: container.sessionRepository,
                    eventBus: container.eventBus
                )
                try container.commandHistory.perform(cmd)
                container.router.showToast("已将「\(ref.title)」嵌入第 \(existing.sessionNumber) 幕议程", tone: .emeraldSuccess)
            } else {
                let nextNum = try container.sessionRepository.nextSessionNumber(campaignId: campaignId)
                let newSession = SessionLog(
                    campaignId: campaignId,
                    sessionNumber: nextNum,
                    title: "第 \(nextNum) 幕筹划备团议程",
                    phase: .planned,
                    summary: "由设定集 Wiki 自动汇编的开团议程。",
                    chronicleNotes: block,
                    featuredLocationIds: linkedLocationId.map { [$0] } ?? [],
                    tags: ["备团议程"]
                )
                let cmd = InsertWikiEntryToSessionAgendaCommand(
                    previousSession: nil,
                    updatedSession: newSession,
                    entryLabel: ref.title,
                    repository: container.sessionRepository,
                    eventBus: container.eventBus
                )
                try container.commandHistory.perform(cmd)
                container.router.showToast("已新建第 \(nextNum) 幕筹划日志并嵌入「\(ref.title)」", tone: .emeraldSuccess)
            }
        } catch {
            container.router.showToast("插入团务议程失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    /// 根据未建档断链创建新条目。
    public static func openCreateSheet(
        for mention: WikiLinkMention,
        campaignId: UUID,
        router: AppRouter
    ) {
        let kind = mention.preferredKind ?? .npc
        switch kind {
        case .npc: router.presentSheet(.createWikiNPC(campaignId: campaignId, prefillName: mention.targetTitle))
        case .location: router.presentSheet(.createWikiLocation(campaignId: campaignId, parentId: nil, prefillName: mention.targetTitle))
        case .quest: router.presentSheet(.createWikiQuest(campaignId: campaignId, prefillName: mention.targetTitle))
        case .item: router.presentSheet(.createWikiItem(campaignId: campaignId, prefillName: mention.targetTitle))
        case .faction: router.presentSheet(.createWikiFaction(campaignId: campaignId, prefillName: mention.targetTitle))
        }
    }
}
