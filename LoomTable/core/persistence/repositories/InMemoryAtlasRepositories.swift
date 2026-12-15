//
//  InMemoryAtlasRepositories.swift
//  LoomTable
//
//  【职责说明】：提供全套仓储协议的内存级实现，用于高频单元测试与 SwiftUI 预览，严格满足里氏替换原则。
//  【设计模式】：仓储模式 (Repository) + 内存存储体。
//  【设计原则】：遵循里氏替换原则 (LSP) 与依赖倒置原则 (DIP)，行为与 SwiftData 级联策略保持完全一致。
//

import Foundation

/// 【职责说明】：线程安全的内存数据集线器（运行于 `@MainActor`），模拟 SwiftData 的级联删除与外键置空语义。
/// 【设计模式】：内存仓储共享状态容器。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class InMemoryAtlasStore {
    public var campaigns: [UUID: Campaign] = [:]
    public var sessions: [UUID: SessionLog] = [:]
    public var characters: [UUID: Character] = [:]
    public var npcs: [UUID: NPC] = [:]
    public var locations: [UUID: Location] = [:]
    public var quests: [UUID: Quest] = [:]
    public var items: [UUID: Item] = [:]
    public var factions: [UUID: Faction] = [:]
    public var diceRolls: [UUID: DiceRoll] = [:]
    public var dicePresets: [UUID: DicePreset] = [:]
    public var encounters: [UUID: CombatEncounter] = [:]
    public var chronicleEvents: [UUID: ChronicleEvent] = [:]
    public var wikiVisits: [UUID: WikiVisitRecord] = [:]

    public init() {}

    /// 模拟 SwiftData 的级联规则：删除战役时级联清理下属团务与设定集实体，但将角色归属置空保留。
    public func deleteCampaignCascade(id: UUID) {
        campaigns.removeValue(forKey: id)
        sessions = sessions.filter { $0.value.campaignId != id }
        npcs = npcs.filter { $0.value.campaignId != id }
        locations = locations.filter { $0.value.campaignId != id }
        quests = quests.filter { $0.value.campaignId != id }
        items = items.filter { $0.value.campaignId != id }
        factions = factions.filter { $0.value.campaignId != id }
        encounters = encounters.filter { $0.value.campaignId != id }
        chronicleEvents = chronicleEvents.filter { $0.value.campaignId != id }
        wikiVisits = wikiVisits.filter { $0.value.campaignId != id }
        for (charId, var char) in characters where char.campaignId == id {
            char.campaignId = nil
            characters[charId] = char
        }
    }
}

@MainActor
public final class InMemoryCampaignRepository: ICampaignRepository {
    private let store: InMemoryAtlasStore
    public init(store: InMemoryAtlasStore) { self.store = store }

    public func fetchAllCampaigns() throws -> [Campaign] {
        store.campaigns.values.sorted { $0.updatedAt > $1.updatedAt }
    }
    public func fetchCampaign(id: UUID) throws -> Campaign? { store.campaigns[id] }
    public func saveCampaign(_ campaign: Campaign) throws { store.campaigns[campaign.id] = campaign }
    public func deleteCampaign(id: UUID) throws { store.deleteCampaignCascade(id: id) }
    public func hasSampleCampaign() throws -> Bool { store.campaigns.values.contains(where: \.isSample) }
}

@MainActor
public final class InMemorySessionLogRepository: ISessionLogRepository {
    private let store: InMemoryAtlasStore
    public init(store: InMemoryAtlasStore) { self.store = store }

    public func fetchAllSessions() throws -> [SessionLog] {
        store.sessions.values.sorted { $0.playedAt > $1.playedAt }
    }
    public func fetchSessions(campaignId: UUID) throws -> [SessionLog] {
        store.sessions.values.filter { $0.campaignId == campaignId }.sorted { $0.sessionNumber > $1.sessionNumber }
    }
    public func fetchRecentSessions(limit: Int) throws -> [SessionLog] {
        Array(store.sessions.values.sorted { $0.playedAt > $1.playedAt }.prefix(max(1, limit)))
    }
    public func fetchSession(id: UUID) throws -> SessionLog? { store.sessions[id] }
    public func nextSessionNumber(campaignId: UUID) throws -> Int {
        (try fetchSessions(campaignId: campaignId).map(\.sessionNumber).max() ?? 0) + 1
    }
    public func saveSession(_ session: SessionLog) throws {
        store.sessions[session.id] = session
        if var campaign = store.campaigns[session.campaignId] {
            campaign.lastPlayedAt = max(campaign.lastPlayedAt ?? .distantPast, session.playedAt)
            campaign.updatedAt = Date()
            store.campaigns[session.campaignId] = campaign
        }
    }
    public func deleteSession(id: UUID) throws { store.sessions.removeValue(forKey: id) }
}

@MainActor
public final class InMemoryCharacterRepository: ICharacterRepository {
    private let store: InMemoryAtlasStore
    public init(store: InMemoryAtlasStore) { self.store = store }

    public func fetchAllCharacters() throws -> [Character] {
        store.characters.values.sorted { $0.updatedAt > $1.updatedAt }
    }
    public func fetchCharacters(campaignId: UUID) throws -> [Character] {
        store.characters.values.filter { $0.campaignId == campaignId }.sorted { $0.updatedAt > $1.updatedAt }
    }
    public func fetchCharacter(id: UUID) throws -> Character? { store.characters[id] }
    public func saveCharacter(_ character: Character) throws { store.characters[character.id] = character }
    public func deleteCharacter(id: UUID) throws { store.characters.removeValue(forKey: id) }
}

@MainActor
public final class InMemoryNPCRepository: INPCRepository {
    private let store: InMemoryAtlasStore
    public init(store: InMemoryAtlasStore) { self.store = store }
    public func fetchAllNPCs() throws -> [NPC] {
        store.npcs.values.sorted { $0.name < $1.name }
    }
    public func fetchNPCs(campaignId: UUID) throws -> [NPC] {
        store.npcs.values.filter { $0.campaignId == campaignId }.sorted { $0.name < $1.name }
    }
    public func fetchNPC(id: UUID) throws -> NPC? { store.npcs[id] }
    public func saveNPC(_ npc: NPC) throws { store.npcs[npc.id] = npc }
    public func deleteNPC(id: UUID) throws { store.npcs.removeValue(forKey: id) }
}

@MainActor
public final class InMemoryLocationRepository: ILocationRepository {
    private let store: InMemoryAtlasStore
    public init(store: InMemoryAtlasStore) { self.store = store }
    public func fetchAllLocations() throws -> [Location] {
        store.locations.values.sorted { $0.name < $1.name }
    }
    public func fetchLocations(campaignId: UUID) throws -> [Location] {
        store.locations.values.filter { $0.campaignId == campaignId }.sorted { $0.name < $1.name }
    }
    public func fetchLocation(id: UUID) throws -> Location? { store.locations[id] }
    public func saveLocation(_ location: Location) throws { store.locations[location.id] = location }
    public func deleteLocation(id: UUID) throws { store.locations.removeValue(forKey: id) }
}

@MainActor
public final class InMemoryQuestRepository: IQuestRepository {
    private let store: InMemoryAtlasStore
    public init(store: InMemoryAtlasStore) { self.store = store }
    public func fetchAllQuests() throws -> [Quest] {
        store.quests.values.sorted { $0.updatedAt > $1.updatedAt }
    }
    public func fetchQuests(campaignId: UUID) throws -> [Quest] {
        store.quests.values.filter { $0.campaignId == campaignId }.sorted { $0.updatedAt > $1.updatedAt }
    }
    public func fetchQuest(id: UUID) throws -> Quest? { store.quests[id] }
    public func saveQuest(_ quest: Quest) throws { store.quests[quest.id] = quest }
    public func deleteQuest(id: UUID) throws { store.quests.removeValue(forKey: id) }
}

@MainActor
public final class InMemoryItemRepository: IItemRepository {
    private let store: InMemoryAtlasStore
    public init(store: InMemoryAtlasStore) { self.store = store }
    public func fetchAllItems() throws -> [Item] {
        store.items.values.sorted { $0.name < $1.name }
    }
    public func fetchItems(campaignId: UUID) throws -> [Item] {
        store.items.values.filter { $0.campaignId == campaignId }.sorted { $0.name < $1.name }
    }
    public func fetchItem(id: UUID) throws -> Item? { store.items[id] }
    public func saveItem(_ item: Item) throws { store.items[item.id] = item }
    public func deleteItem(id: UUID) throws { store.items.removeValue(forKey: id) }
}

@MainActor
public final class InMemoryFactionRepository: IFactionRepository {
    private let store: InMemoryAtlasStore
    public init(store: InMemoryAtlasStore) { self.store = store }
    public func fetchAllFactions() throws -> [Faction] {
        store.factions.values.sorted { $0.influenceTier > $1.influenceTier }
    }
    public func fetchFactions(campaignId: UUID) throws -> [Faction] {
        store.factions.values.filter { $0.campaignId == campaignId }.sorted { $0.influenceTier > $1.influenceTier }
    }
    public func fetchFaction(id: UUID) throws -> Faction? { store.factions[id] }
    public func saveFaction(_ faction: Faction) throws { store.factions[faction.id] = faction }
    public func deleteFaction(id: UUID) throws { store.factions.removeValue(forKey: id) }
}

/// 【职责说明】：统一执行骰子历史记录的多维过滤逻辑，避免 SwiftData 与内存仓储重复编写过滤分支。
/// 【设计模式】：共享查询辅助器 (Shared Filter Helper)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与 DRY 原则。
public enum DiceRollFilterHelper {
    public static func apply(_ filter: DiceRollHistoryFilter, to source: [DiceRoll], now: Date = Date()) -> [DiceRoll] {
        let calendar = Calendar.current
        let keyword = filter.searchKeyword.trimmingCharacters(in: .whitespacesAndNewlines)
        let filtered = source.filter { roll in
            if let campaignId = filter.campaignId, roll.campaignId != campaignId {
                return false
            }
            if let characterId = filter.characterId, roll.characterId != characterId {
                return false
            }
            if !filter.includePrivateGM && roll.isPrivateToGM {
                return false
            }
            if filter.onlyCriticals && !roll.isCriticalSuccess && !roll.isCriticalFailure {
                return false
            }
            switch filter.timeScope {
            case .all:
                break
            case .today:
                if !calendar.isDate(roll.rolledAt, inSameDayAs: now) {
                    return false
                }
            case .thisWeek:
                let cutoff = calendar.date(byAdding: .day, value: -7, to: now) ?? now
                if roll.rolledAt < cutoff {
                    return false
                }
            }
            if !keyword.isEmpty {
                let hay = "\(roll.rollerName) \(roll.label) \(roll.expression) \(roll.sceneTag)"
                if hay.localizedCaseInsensitiveContains(keyword) == false {
                    return false
                }
            }
            return true
        }
        return Array(filtered.sorted { $0.rolledAt > $1.rolledAt }.prefix(max(1, filter.limit)))
    }
}

@MainActor
public final class InMemoryDiceRollRepository: IDiceRollRepository {
    private let store: InMemoryAtlasStore
    public init(store: InMemoryAtlasStore) { self.store = store }
    public func fetchDiceRolls(campaignId: UUID?, limit: Int) throws -> [DiceRoll] {
        let filtered = store.diceRolls.values.filter { campaignId == nil || $0.campaignId == campaignId }
        return Array(filtered.sorted { $0.rolledAt > $1.rolledAt }.prefix(max(1, limit)))
    }
    public func fetchDiceRolls(filter: DiceRollHistoryFilter) throws -> [DiceRoll] {
        DiceRollFilterHelper.apply(filter, to: Array(store.diceRolls.values))
    }
    public func saveDiceRoll(_ roll: DiceRoll) throws { store.diceRolls[roll.id] = roll }
    public func deleteDiceRoll(id: UUID) throws { store.diceRolls.removeValue(forKey: id) }
}

@MainActor
public final class InMemoryDicePresetRepository: IDicePresetRepository {
    private let store: InMemoryAtlasStore
    public init(store: InMemoryAtlasStore) { self.store = store }
    public func fetchAllPresets() throws -> [DicePreset] {
        store.dicePresets.values.sorted {
            if $0.sortOrder != $1.sortOrder { return $0.sortOrder < $1.sortOrder }
            return $0.updatedAt > $1.updatedAt
        }
    }
    public func savePreset(_ preset: DicePreset) throws { store.dicePresets[preset.id] = preset }
    public func deletePreset(id: UUID) throws { store.dicePresets.removeValue(forKey: id) }
}

@MainActor
public final class InMemoryCombatEncounterRepository: ICombatEncounterRepository {
    private let store: InMemoryAtlasStore
    public init(store: InMemoryAtlasStore) { self.store = store }
    public func fetchAllEncounters() throws -> [CombatEncounter] {
        store.encounters.values.sorted { $0.updatedAt > $1.updatedAt }
    }
    public func fetchEncounters(campaignId: UUID) throws -> [CombatEncounter] {
        store.encounters.values.filter { $0.campaignId == campaignId }.sorted { $0.updatedAt > $1.updatedAt }
    }
    public func fetchEncounter(id: UUID) throws -> CombatEncounter? { store.encounters[id] }
    public func saveEncounter(_ encounter: CombatEncounter) throws { store.encounters[encounter.id] = encounter }
    public func deleteEncounter(id: UUID) throws { store.encounters.removeValue(forKey: id) }
}

@MainActor
public final class InMemoryAtlasAggregateRepository: IAtlasAggregateQueryRepository {
    private let store: InMemoryAtlasStore
    public init(store: InMemoryAtlasStore) { self.store = store }

    public func campaignMetrics(campaignId: UUID) throws -> CampaignMetricsSnapshot {
        let sessions = store.sessions.values.filter { $0.campaignId == campaignId }
        return CampaignMetricsSnapshot(
            campaignId: campaignId,
            sessionCount: sessions.count,
            characterCount: store.characters.values.filter { $0.campaignId == campaignId }.count,
            npcCount: store.npcs.values.filter { $0.campaignId == campaignId }.count,
            locationCount: store.locations.values.filter { $0.campaignId == campaignId }.count,
            questCount: store.quests.values.filter { $0.campaignId == campaignId }.count,
            itemCount: store.items.values.filter { $0.campaignId == campaignId }.count,
            factionCount: store.factions.values.filter { $0.campaignId == campaignId }.count,
            diceRollCount: store.diceRolls.values.filter { $0.campaignId == campaignId }.count,
            encounterCount: store.encounters.values.filter { $0.campaignId == campaignId }.count,
            latestSessionDate: sessions.map(\.playedAt).max()
        )
    }

    public func globalSnapshot() throws -> AtlasGlobalSnapshot {
        AtlasGlobalSnapshot(
            totalCampaigns: store.campaigns.count,
            activeCampaigns: store.campaigns.values.filter { $0.phase == .active }.count,
            totalCharacters: store.characters.count,
            totalSessions: store.sessions.count,
            totalNPCs: store.npcs.count,
            totalLocations: store.locations.count,
            totalQuests: store.quests.count,
            totalItems: store.items.count,
            totalFactions: store.factions.count,
            totalDiceRolls: store.diceRolls.count,
            totalEncounters: store.encounters.count
        )
    }
}

@MainActor
public final class InMemoryChronicleEventRepository: IChronicleEventRepository {
    private let store: InMemoryAtlasStore
    public init(store: InMemoryAtlasStore) { self.store = store }

    public func fetchAllEvents() throws -> [ChronicleEvent] {
        store.chronicleEvents.values.sorted {
            if $0.inGameDate != $1.inGameDate { return $0.inGameDate < $1.inGameDate }
            return $0.createdAt < $1.createdAt
        }
    }
    public func fetchEvents(campaignId: UUID) throws -> [ChronicleEvent] {
        store.chronicleEvents.values.filter { $0.campaignId == campaignId }.sorted {
            if $0.inGameDate != $1.inGameDate { return $0.inGameDate < $1.inGameDate }
            return $0.createdAt < $1.createdAt
        }
    }
    public func fetchEvent(id: UUID) throws -> ChronicleEvent? { store.chronicleEvents[id] }
    public func saveEvent(_ event: ChronicleEvent) throws { store.chronicleEvents[event.id] = event }
    public func deleteEvent(id: UUID) throws { store.chronicleEvents.removeValue(forKey: id) }
}

@MainActor
public final class InMemoryWikiVisitRepository: IWikiVisitRepository {
    private let store: InMemoryAtlasStore
    public init(store: InMemoryAtlasStore) { self.store = store }

    public func fetchRecentVisits(limit: Int = 20) throws -> [WikiVisitRecord] {
        Array(store.wikiVisits.values.sorted { $0.visitedAt > $1.visitedAt }.prefix(max(1, limit)))
    }
    public func recordVisit(_ visit: WikiVisitRecord) throws {
        let existingKeys = store.wikiVisits.filter { $0.value.entityId == visit.entityId }.map(\.key)
        for key in existingKeys { store.wikiVisits.removeValue(forKey: key) }
        store.wikiVisits[visit.id] = visit
    }
    public func clearVisits() throws {
        store.wikiVisits.removeAll()
    }
}
