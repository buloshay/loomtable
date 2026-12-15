//
//  SwiftDataWorldbuildingAndTabletopRepositories.swift
//  LoomTable
//
//  【职责说明】：实现 NPC、Location、Quest、Item、Faction、DiceRoll、CombatEncounter 及聚合统计的 SwiftData 仓储。
//  【设计模式】：仓储模式 (Repository) + 外观查询模式 (Facade Query)。
//  【设计原则】：遵循单一职责原则 (SRP)、接口隔离原则 (ISP) 与里氏替换原则 (LSP)。
//

import Foundation
import SwiftData

@MainActor
private func findCampaign(_ id: UUID, in context: ModelContext) throws -> CampaignRecord? {
    let descriptor = FetchDescriptor<CampaignRecord>(
        predicate: #Predicate { $0.id == id }
    )
    return try context.fetch(descriptor).first
}

/// 【职责说明】：NPC 实体的 SwiftData 仓储实现。
/// 【设计模式】：仓储模式 (Repository)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class SwiftDataNPCRepository: INPCRepository {
    private let context: ModelContext
    public init(context: ModelContext) { self.context = context }

    public func fetchAllNPCs() throws -> [NPC] {
        let descriptor = FetchDescriptor<NPCRecord>(
            sortBy: [SortDescriptor(\.name, order: .forward)]
        )
        return try context.fetch(descriptor).map(AtlasRecordMappers.toDomain)
    }

    public func fetchNPCs(campaignId: UUID) throws -> [NPC] {
        let descriptor = FetchDescriptor<NPCRecord>(
            predicate: #Predicate { $0.campaignId == campaignId },
            sortBy: [SortDescriptor(\.name, order: .forward)]
        )
        return try context.fetch(descriptor).map(AtlasRecordMappers.toDomain)
    }

    public func fetchNPC(id: UUID) throws -> NPC? {
        let descriptor = FetchDescriptor<NPCRecord>(predicate: #Predicate { $0.id == id })
        return try context.fetch(descriptor).first.map(AtlasRecordMappers.toDomain)
    }

    public func saveNPC(_ npc: NPC) throws {
        let campaign = try findCampaign(npc.campaignId, in: context)
        let descriptor = FetchDescriptor<NPCRecord>(predicate: #Predicate { $0.id == npc.id })
        if let existing = try context.fetch(descriptor).first {
            AtlasRecordMappers.apply(npc, to: existing, campaign: campaign)
        } else {
            let record = NPCRecord(id: npc.id, campaignId: npc.campaignId)
            AtlasRecordMappers.apply(npc, to: record, campaign: campaign)
            context.insert(record)
        }
        try context.save()
    }

    public func deleteNPC(id: UUID) throws {
        let descriptor = FetchDescriptor<NPCRecord>(predicate: #Predicate { $0.id == id })
        guard let existing = try context.fetch(descriptor).first else { return }
        context.delete(existing)
        try context.save()
    }
}

/// 【职责说明】：Location 实体的 SwiftData 仓储实现。
/// 【设计模式】：仓储模式 (Repository)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class SwiftDataLocationRepository: ILocationRepository {
    private let context: ModelContext
    public init(context: ModelContext) { self.context = context }

    public func fetchAllLocations() throws -> [Location] {
        let descriptor = FetchDescriptor<LocationRecord>(
            sortBy: [SortDescriptor(\.name, order: .forward)]
        )
        return try context.fetch(descriptor).map(AtlasRecordMappers.toDomain)
    }

    public func fetchLocations(campaignId: UUID) throws -> [Location] {
        let descriptor = FetchDescriptor<LocationRecord>(
            predicate: #Predicate { $0.campaignId == campaignId },
            sortBy: [SortDescriptor(\.name, order: .forward)]
        )
        return try context.fetch(descriptor).map(AtlasRecordMappers.toDomain)
    }

    public func fetchLocation(id: UUID) throws -> Location? {
        let descriptor = FetchDescriptor<LocationRecord>(predicate: #Predicate { $0.id == id })
        return try context.fetch(descriptor).first.map(AtlasRecordMappers.toDomain)
    }

    public func saveLocation(_ location: Location) throws {
        let campaign = try findCampaign(location.campaignId, in: context)
        let descriptor = FetchDescriptor<LocationRecord>(predicate: #Predicate { $0.id == location.id })
        if let existing = try context.fetch(descriptor).first {
            AtlasRecordMappers.apply(location, to: existing, campaign: campaign)
        } else {
            let record = LocationRecord(id: location.id, campaignId: location.campaignId)
            AtlasRecordMappers.apply(location, to: record, campaign: campaign)
            context.insert(record)
        }
        try context.save()
    }

    public func deleteLocation(id: UUID) throws {
        let descriptor = FetchDescriptor<LocationRecord>(predicate: #Predicate { $0.id == id })
        guard let existing = try context.fetch(descriptor).first else { return }
        context.delete(existing)
        try context.save()
    }
}

/// 【职责说明】：Quest 实体的 SwiftData 仓储实现。
/// 【设计模式】：仓储模式 (Repository)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class SwiftDataQuestRepository: IQuestRepository {
    private let context: ModelContext
    public init(context: ModelContext) { self.context = context }

    public func fetchAllQuests() throws -> [Quest] {
        let descriptor = FetchDescriptor<QuestRecord>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        return try context.fetch(descriptor).map(AtlasRecordMappers.toDomain)
    }

    public func fetchQuests(campaignId: UUID) throws -> [Quest] {
        let descriptor = FetchDescriptor<QuestRecord>(
            predicate: #Predicate { $0.campaignId == campaignId },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        return try context.fetch(descriptor).map(AtlasRecordMappers.toDomain)
    }

    public func fetchQuest(id: UUID) throws -> Quest? {
        let descriptor = FetchDescriptor<QuestRecord>(predicate: #Predicate { $0.id == id })
        return try context.fetch(descriptor).first.map(AtlasRecordMappers.toDomain)
    }

    public func saveQuest(_ quest: Quest) throws {
        let campaign = try findCampaign(quest.campaignId, in: context)
        let descriptor = FetchDescriptor<QuestRecord>(predicate: #Predicate { $0.id == quest.id })
        if let existing = try context.fetch(descriptor).first {
            AtlasRecordMappers.apply(quest, to: existing, campaign: campaign)
        } else {
            let record = QuestRecord(id: quest.id, campaignId: quest.campaignId)
            AtlasRecordMappers.apply(quest, to: record, campaign: campaign)
            context.insert(record)
        }
        try context.save()
    }

    public func deleteQuest(id: UUID) throws {
        let descriptor = FetchDescriptor<QuestRecord>(predicate: #Predicate { $0.id == id })
        guard let existing = try context.fetch(descriptor).first else { return }
        context.delete(existing)
        try context.save()
    }
}

/// 【职责说明】：Item 实体的 SwiftData 仓储实现。
/// 【设计模式】：仓储模式 (Repository)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class SwiftDataItemRepository: IItemRepository {
    private let context: ModelContext
    public init(context: ModelContext) { self.context = context }

    public func fetchAllItems() throws -> [Item] {
        let descriptor = FetchDescriptor<ItemRecord>(
            sortBy: [SortDescriptor(\.name, order: .forward)]
        )
        return try context.fetch(descriptor).map(AtlasRecordMappers.toDomain)
    }

    public func fetchItems(campaignId: UUID) throws -> [Item] {
        let descriptor = FetchDescriptor<ItemRecord>(
            predicate: #Predicate { $0.campaignId == campaignId },
            sortBy: [SortDescriptor(\.name, order: .forward)]
        )
        return try context.fetch(descriptor).map(AtlasRecordMappers.toDomain)
    }

    public func fetchItem(id: UUID) throws -> Item? {
        let descriptor = FetchDescriptor<ItemRecord>(predicate: #Predicate { $0.id == id })
        return try context.fetch(descriptor).first.map(AtlasRecordMappers.toDomain)
    }

    public func saveItem(_ item: Item) throws {
        let campaign = try findCampaign(item.campaignId, in: context)
        let descriptor = FetchDescriptor<ItemRecord>(predicate: #Predicate { $0.id == item.id })
        if let existing = try context.fetch(descriptor).first {
            AtlasRecordMappers.apply(item, to: existing, campaign: campaign)
        } else {
            let record = ItemRecord(id: item.id, campaignId: item.campaignId)
            AtlasRecordMappers.apply(item, to: record, campaign: campaign)
            context.insert(record)
        }
        try context.save()
    }

    public func deleteItem(id: UUID) throws {
        let descriptor = FetchDescriptor<ItemRecord>(predicate: #Predicate { $0.id == id })
        guard let existing = try context.fetch(descriptor).first else { return }
        context.delete(existing)
        try context.save()
    }
}

/// 【职责说明】：Faction 实体的 SwiftData 仓储实现。
/// 【设计模式】：仓储模式 (Repository)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class SwiftDataFactionRepository: IFactionRepository {
    private let context: ModelContext
    public init(context: ModelContext) { self.context = context }

    public func fetchAllFactions() throws -> [Faction] {
        let descriptor = FetchDescriptor<FactionRecord>(
            sortBy: [SortDescriptor(\.influenceTier, order: .reverse)]
        )
        return try context.fetch(descriptor).map(AtlasRecordMappers.toDomain)
    }

    public func fetchFactions(campaignId: UUID) throws -> [Faction] {
        let descriptor = FetchDescriptor<FactionRecord>(
            predicate: #Predicate { $0.campaignId == campaignId },
            sortBy: [SortDescriptor(\.influenceTier, order: .reverse)]
        )
        return try context.fetch(descriptor).map(AtlasRecordMappers.toDomain)
    }

    public func fetchFaction(id: UUID) throws -> Faction? {
        let descriptor = FetchDescriptor<FactionRecord>(predicate: #Predicate { $0.id == id })
        return try context.fetch(descriptor).first.map(AtlasRecordMappers.toDomain)
    }

    public func saveFaction(_ faction: Faction) throws {
        let campaign = try findCampaign(faction.campaignId, in: context)
        let descriptor = FetchDescriptor<FactionRecord>(predicate: #Predicate { $0.id == faction.id })
        if let existing = try context.fetch(descriptor).first {
            AtlasRecordMappers.apply(faction, to: existing, campaign: campaign)
        } else {
            let record = FactionRecord(id: faction.id, campaignId: faction.campaignId)
            AtlasRecordMappers.apply(faction, to: record, campaign: campaign)
            context.insert(record)
        }
        try context.save()
    }

    public func deleteFaction(id: UUID) throws {
        let descriptor = FetchDescriptor<FactionRecord>(predicate: #Predicate { $0.id == id })
        guard let existing = try context.fetch(descriptor).first else { return }
        context.delete(existing)
        try context.save()
    }
}

/// 【职责说明】：DiceRoll 实体的 SwiftData 仓储实现，支持多维过滤与历史回放查询。
/// 【设计模式】：仓储模式 (Repository)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class SwiftDataDiceRollRepository: IDiceRollRepository {
    private let context: ModelContext
    public init(context: ModelContext) { self.context = context }

    public func fetchDiceRolls(campaignId: UUID?, limit: Int) throws -> [DiceRoll] {
        var descriptor: FetchDescriptor<DiceRollRecord>
        if let campaignId {
            descriptor = FetchDescriptor<DiceRollRecord>(
                predicate: #Predicate { $0.campaignId == campaignId },
                sortBy: [SortDescriptor(\.rolledAt, order: .reverse)]
            )
        } else {
            descriptor = FetchDescriptor<DiceRollRecord>(
                sortBy: [SortDescriptor(\.rolledAt, order: .reverse)]
            )
        }
        descriptor.fetchLimit = max(1, limit)
        return try context.fetch(descriptor).map(AtlasRecordMappers.toDomain)
    }

    public func fetchDiceRolls(filter: DiceRollHistoryFilter) throws -> [DiceRoll] {
        let descriptor = FetchDescriptor<DiceRollRecord>(
            sortBy: [SortDescriptor(\.rolledAt, order: .reverse)]
        )
        let all = try context.fetch(descriptor).map(AtlasRecordMappers.toDomain)
        return DiceRollFilterHelper.apply(filter, to: all)
    }

    public func saveDiceRoll(_ roll: DiceRoll) throws {
        let descriptor = FetchDescriptor<DiceRollRecord>(predicate: #Predicate { $0.id == roll.id })
        if let existing = try context.fetch(descriptor).first {
            AtlasRecordMappers.apply(roll, to: existing)
        } else {
            let record = DiceRollRecord(id: roll.id)
            AtlasRecordMappers.apply(roll, to: record)
            context.insert(record)
        }
        try context.save()
    }

    public func deleteDiceRoll(id: UUID) throws {
        let descriptor = FetchDescriptor<DiceRollRecord>(predicate: #Predicate { $0.id == id })
        guard let existing = try context.fetch(descriptor).first else { return }
        context.delete(existing)
        try context.save()
    }
}

/// 【职责说明】：DicePreset 实体的 SwiftData 仓储实现。
/// 【设计模式】：仓储模式 (Repository)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class SwiftDataDicePresetRepository: IDicePresetRepository {
    private let context: ModelContext
    public init(context: ModelContext) { self.context = context }

    public func fetchAllPresets() throws -> [DicePreset] {
        let descriptor = FetchDescriptor<DicePresetRecord>(
            sortBy: [SortDescriptor(\.sortOrder, order: .forward), SortDescriptor(\.updatedAt, order: .reverse)]
        )
        return try context.fetch(descriptor).map(AtlasRecordMappers.toDomain)
    }

    public func savePreset(_ preset: DicePreset) throws {
        let descriptor = FetchDescriptor<DicePresetRecord>(predicate: #Predicate { $0.id == preset.id })
        if let existing = try context.fetch(descriptor).first {
            AtlasRecordMappers.apply(preset, to: existing)
        } else {
            let record = DicePresetRecord(id: preset.id)
            AtlasRecordMappers.apply(preset, to: record)
            context.insert(record)
        }
        try context.save()
    }

    public func deletePreset(id: UUID) throws {
        let descriptor = FetchDescriptor<DicePresetRecord>(predicate: #Predicate { $0.id == id })
        guard let existing = try context.fetch(descriptor).first else { return }
        context.delete(existing)
        try context.save()
    }
}

/// 【职责说明】：CombatEncounter 聚合根实体的 SwiftData 仓储实现，负责同步参战子项与扩展元数据的增删更新。
/// 【设计模式】：仓储模式 (Repository)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class SwiftDataCombatEncounterRepository: ICombatEncounterRepository {
    private let context: ModelContext
    public init(context: ModelContext) { self.context = context }

    public func fetchAllEncounters() throws -> [CombatEncounter] {
        let descriptor = FetchDescriptor<CombatEncounterRecord>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        return try context.fetch(descriptor).map(AtlasRecordMappers.toDomain)
    }

    public func fetchEncounters(campaignId: UUID) throws -> [CombatEncounter] {
        let descriptor = FetchDescriptor<CombatEncounterRecord>(
            predicate: #Predicate { $0.campaignId == campaignId },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        return try context.fetch(descriptor).map(AtlasRecordMappers.toDomain)
    }

    public func fetchEncounter(id: UUID) throws -> CombatEncounter? {
        let descriptor = FetchDescriptor<CombatEncounterRecord>(predicate: #Predicate { $0.id == id })
        return try context.fetch(descriptor).first.map(AtlasRecordMappers.toDomain)
    }

    public func saveEncounter(_ encounter: CombatEncounter) throws {
        let campaign = try findCampaign(encounter.campaignId, in: context)
        let descriptor = FetchDescriptor<CombatEncounterRecord>(predicate: #Predicate { $0.id == encounter.id })
        let record: CombatEncounterRecord
        if let existing = try context.fetch(descriptor).first {
            record = existing
            // 清理旧的参战子项以确保完整同步
            for oldEntry in existing.combatants ?? [] {
                context.delete(oldEntry)
            }
            existing.combatants = []
        } else {
            record = CombatEncounterRecord(id: encounter.id, campaignId: encounter.campaignId)
            context.insert(record)
        }

        record.campaign = campaign
        record.sessionId = encounter.sessionId
        record.title = encounter.title
        record.locationId = encounter.locationId
        record.statusRaw = encounter.status.rawValue
        record.currentRound = encounter.currentRound
        record.activeTurnIndex = encounter.activeTurnIndex
        record.environmentNotes = encounter.environmentNotes
        record.createdAt = encounter.createdAt
        record.updatedAt = encounter.updatedAt
        let meta = EncounterMetadata(
            phase: encounter.phase,
            combatLog: encounter.combatLog,
            turnTimerEnabled: encounter.turnTimerEnabled,
            turnTimerLimitSeconds: encounter.turnTimerLimitSeconds,
            syncedSessionId: encounter.syncedSessionId,
            difficultyRating: encounter.difficultyRating
        )
        record.encounterMetaData = PersistenceJSONCodec.encode(meta)

        var newEntries: [CombatantEntryRecord] = []
        for entry in encounter.combatants {
            let entryRecord = CombatantEntryRecord(id: entry.id, encounterId: encounter.id)
            AtlasRecordMappers.apply(entry, to: entryRecord, encounter: record)
            context.insert(entryRecord)
            newEntries.append(entryRecord)
        }
        record.combatants = newEntries
        try context.save()
    }

    public func deleteEncounter(id: UUID) throws {
        let descriptor = FetchDescriptor<CombatEncounterRecord>(predicate: #Predicate { $0.id == id })
        guard let existing = try context.fetch(descriptor).first else { return }
        context.delete(existing)
        try context.save()
    }
}

/// 【职责说明】：聚合统计只读查询 SwiftData 实现，一次向视图提供战役维度的全实体计数。
/// 【设计模式】：外观查询模式 (Facade Query)。
/// 【设计原则】：遵循迪米特法则 (LoD) 与单一职责原则 (SRP)。
@MainActor
public final class SwiftDataAtlasAggregateRepository: IAtlasAggregateQueryRepository {
    private let context: ModelContext
    public init(context: ModelContext) { self.context = context }

    public func campaignMetrics(campaignId: UUID) throws -> CampaignMetricsSnapshot {
        let sessions = try context.fetch(FetchDescriptor<SessionLogRecord>(predicate: #Predicate { $0.campaignId == campaignId }))
        let charsCount = try context.fetchCount(FetchDescriptor<CharacterRecord>(predicate: #Predicate { $0.campaignId == campaignId }))
        let npcsCount = try context.fetchCount(FetchDescriptor<NPCRecord>(predicate: #Predicate { $0.campaignId == campaignId }))
        let locsCount = try context.fetchCount(FetchDescriptor<LocationRecord>(predicate: #Predicate { $0.campaignId == campaignId }))
        let questsCount = try context.fetchCount(FetchDescriptor<QuestRecord>(predicate: #Predicate { $0.campaignId == campaignId }))
        let itemsCount = try context.fetchCount(FetchDescriptor<ItemRecord>(predicate: #Predicate { $0.campaignId == campaignId }))
        let factionsCount = try context.fetchCount(FetchDescriptor<FactionRecord>(predicate: #Predicate { $0.campaignId == campaignId }))
        let rollsCount = try context.fetchCount(FetchDescriptor<DiceRollRecord>(predicate: #Predicate { $0.campaignId == campaignId }))
        let encountersCount = try context.fetchCount(FetchDescriptor<CombatEncounterRecord>(predicate: #Predicate { $0.campaignId == campaignId }))

        return CampaignMetricsSnapshot(
            campaignId: campaignId,
            sessionCount: sessions.count,
            characterCount: charsCount,
            npcCount: npcsCount,
            locationCount: locsCount,
            questCount: questsCount,
            itemCount: itemsCount,
            factionCount: factionsCount,
            diceRollCount: rollsCount,
            encounterCount: encountersCount,
            latestSessionDate: sessions.map(\.playedAt).max()
        )
    }

    public func globalSnapshot() throws -> AtlasGlobalSnapshot {
        let allCampaigns = try context.fetch(FetchDescriptor<CampaignRecord>())
        let activeRaw = CampaignPhase.active.rawValue
        let activeCount = allCampaigns.filter { $0.phaseRaw == activeRaw }.count

        return AtlasGlobalSnapshot(
            totalCampaigns: allCampaigns.count,
            activeCampaigns: activeCount,
            totalCharacters: try context.fetchCount(FetchDescriptor<CharacterRecord>()),
            totalSessions: try context.fetchCount(FetchDescriptor<SessionLogRecord>()),
            totalNPCs: try context.fetchCount(FetchDescriptor<NPCRecord>()),
            totalLocations: try context.fetchCount(FetchDescriptor<LocationRecord>()),
            totalQuests: try context.fetchCount(FetchDescriptor<QuestRecord>()),
            totalItems: try context.fetchCount(FetchDescriptor<ItemRecord>()),
            totalFactions: try context.fetchCount(FetchDescriptor<FactionRecord>()),
            totalDiceRolls: try context.fetchCount(FetchDescriptor<DiceRollRecord>()),
            totalEncounters: try context.fetchCount(FetchDescriptor<CombatEncounterRecord>())
        )
    }
}
