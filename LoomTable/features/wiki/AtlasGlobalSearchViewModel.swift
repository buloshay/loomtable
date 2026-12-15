//
//  AtlasGlobalSearchViewModel.swift
//  LoomTable
//
//  【职责说明】：管理全站跨实体全文检索（5 类 Wiki + 团务日志 + 战斗遭遇 + 编年史）、分面过滤、相关性排序与最近访问足迹。
//  【设计模式】：MVVM ViewModel + 观察者订阅。
//  【设计原则】：遵循单一职责原则 (SRP) 与迪米特法则 (LoD)。
//

import Foundation
import Observation

/// 【职责说明】：全站检索工作台 ViewModel。
/// 【设计模式】：MVVM ViewModel。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
@Observable
public final class AtlasGlobalSearchViewModel {
    private let container: AppContainer
    private var eventToken: EventSubscriptionToken?

    public private(set) var campaigns: [Campaign] = []
    public private(set) var corpus = AtlasSearchCorpus()
    public private(set) var recentVisits: [WikiVisitRecord] = []
    public private(set) var allAvailableTags: [String] = []

    public var query: String = ""
    public var allowedKinds: Set<AtlasSearchResultKind> = Set(AtlasSearchResultKind.allCases)
    public var selectedCampaignId: UUID?
    public var selectedTags: Set<String> = []
    public var statusKeyword: String = ""
    public var includeGMSecrets: Bool = true

    public init(initialCampaignId: UUID? = nil, container: AppContainer) {
        self.selectedCampaignId = initialCampaignId
        self.container = container
        reload()
        self.eventToken = container.eventBus.subscribe { [weak self] _ in
            self?.reload()
        }
    }

    public func reload() {
        do {
            let camps = try container.campaignRepository.fetchAllCampaigns()
            let npcs = try container.npcRepository.fetchAllNPCs()
            let locs = try container.locationRepository.fetchAllLocations()
            let quests = try container.questRepository.fetchAllQuests()
            let items = try container.itemRepository.fetchAllItems()
            let facs = try container.factionRepository.fetchAllFactions()
            let sessions = try container.sessionRepository.fetchAllSessions()
            let encounters = try container.encounterRepository.fetchAllEncounters()
            let events = try container.chronicleRepository.fetchAllEvents()

            self.campaigns = camps
            self.corpus = AtlasSearchCorpus(
                campaigns: camps,
                npcs: npcs,
                locations: locs,
                quests: quests,
                items: items,
                factions: facs,
                sessions: sessions,
                encounters: encounters,
                chronicleEvents: events
            )
            self.recentVisits = try container.wikiVisitRepository.fetchRecentVisits(limit: 12)

            let rawTags = npcs.flatMap(\.tags) + locs.flatMap(\.tags) + quests.flatMap(\.tags) + items.flatMap(\.tags) + facs.flatMap(\.tags)
            self.allAvailableTags = Array(Set(rawTags)).sorted()
        } catch {
            container.router.showToast("加载全站索引失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public var searchHits: [AtlasSearchHit] {
        let filter = AtlasSearchFilter(
            query: query,
            allowedKinds: allowedKinds,
            campaignId: selectedCampaignId,
            requiredTags: selectedTags,
            statusKeyword: statusKeyword,
            includeGMSecrets: includeGMSecrets,
            maxResults: 60
        )
        return AtlasGlobalSearchEngine.search(corpus: corpus, filter: filter)
    }

    public func toggleKind(_ kind: AtlasSearchResultKind) {
        container.sensoryDispatcher.dispatch(.brassLatch)
        if allowedKinds.contains(kind) {
            if allowedKinds.count > 1 { allowedKinds.remove(kind) }
        } else {
            allowedKinds.insert(kind)
        }
    }

    public func toggleTag(_ tag: String) {
        container.sensoryDispatcher.dispatch(.brassLatch)
        if selectedTags.contains(tag) {
            selectedTags.remove(tag)
        } else {
            selectedTags.insert(tag)
        }
    }

    public func resetFilters() {
        query = ""
        allowedKinds = Set(AtlasSearchResultKind.allCases)
        selectedCampaignId = nil
        selectedTags.removeAll()
        statusKeyword = ""
        includeGMSecrets = true
    }

    public func clearRecentVisits() {
        try? container.wikiVisitRepository.clearVisits()
        recentVisits = []
    }

    public func openHit(_ hit: AtlasSearchHit) {
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        if let wikiKind = hit.kind.wikiKind {
            let visit = WikiVisitRecord(
                campaignId: hit.campaignId,
                entityId: hit.id,
                kind: wikiKind,
                title: hit.title,
                subtitle: hit.subtitle
            )
            try? container.wikiVisitRepository.recordVisit(visit)
            container.router.pushWikiEntry(campaignId: hit.campaignId, kind: wikiKind, entityId: hit.id)
        } else {
            switch hit.kind {
            case .sessionLog:
                container.router.pushSessionDetail(hit.id)
            case .combatEncounter:
                container.router.pushCombatFromCampaign(hit.id)
            case .chronicleEvent:
                container.router.pushChronicle(campaignId: hit.campaignId)
            default:
                break
            }
        }
    }

    public func openRecentVisit(_ visit: WikiVisitRecord) {
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        container.router.pushWikiEntry(campaignId: visit.campaignId, kind: visit.kind, entityId: visit.entityId)
    }
}
