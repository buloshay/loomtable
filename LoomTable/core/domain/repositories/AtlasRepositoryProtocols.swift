//
//  AtlasRepositoryProtocols.swift
//  LoomTable
//
//  【职责说明】：定义「织局 LoomTable」全量领域实体的抽象仓储协议，彻底隔离业务层与 SwiftData 实现细节。
//  【设计模式】：仓储模式 (Repository) + 依赖倒置原则 (DIP) + 接口隔离原则 (ISP)。
//  【设计原则】：按实体拆分细粒度接口，禁止构建臃肿的万能仓储接口；全协议标记 @MainActor 保障 Swift 6 并发安全。
//

import Foundation

/// 【职责说明】：战役根实体持久化仓储契约。
/// 【设计模式】：仓储模式 (Repository)。
/// 【设计原则】：遵循接口隔离原则 (ISP) 与依赖倒置原则 (DIP)。
@MainActor
public protocol ICampaignRepository: AnyObject {
    func fetchAllCampaigns() throws -> [Campaign]
    func fetchCampaign(id: UUID) throws -> Campaign?
    func saveCampaign(_ campaign: Campaign) throws
    func deleteCampaign(id: UUID) throws
    func hasSampleCampaign() throws -> Bool
}

/// 【职责说明】：团务日志持久化仓储契约。
/// 【设计模式】：仓储模式 (Repository)。
/// 【设计原则】：遵循接口隔离原则 (ISP) 与依赖倒置原则 (DIP)。
@MainActor
public protocol ISessionLogRepository: AnyObject {
    func fetchAllSessions() throws -> [SessionLog]
    func fetchSessions(campaignId: UUID) throws -> [SessionLog]
    func fetchRecentSessions(limit: Int) throws -> [SessionLog]
    func fetchSession(id: UUID) throws -> SessionLog?
    func nextSessionNumber(campaignId: UUID) throws -> Int
    func saveSession(_ session: SessionLog) throws
    func deleteSession(id: UUID) throws
}

/// 【职责说明】：角色卡持久化仓储契约。
/// 【设计模式】：仓储模式 (Repository)。
/// 【设计原则】：遵循接口隔离原则 (ISP) 与依赖倒置原则 (DIP)。
@MainActor
public protocol ICharacterRepository: AnyObject {
    func fetchAllCharacters() throws -> [Character]
    func fetchCharacters(campaignId: UUID) throws -> [Character]
    func fetchCharacter(id: UUID) throws -> Character?
    func saveCharacter(_ character: Character) throws
    func deleteCharacter(id: UUID) throws
}

/// 【职责说明】：NPC 持久化仓储契约（本步支持示例装载与名录查看，后续 Wiki 模块可直接扩展编辑）。
/// 【设计模式】：仓储模式 (Repository)。
/// 【设计原则】：遵循接口隔离原则 (ISP)。
@MainActor
public protocol INPCRepository: AnyObject {
    func fetchAllNPCs() throws -> [NPC]
    func fetchNPCs(campaignId: UUID) throws -> [NPC]
    func fetchNPC(id: UUID) throws -> NPC?
    func saveNPC(_ npc: NPC) throws
    func deleteNPC(id: UUID) throws
}

/// 【职责说明】：地点实体持久化仓储契约（为后续设定集 Wiki 与世界地图模块提供数据底盘）。
/// 【设计模式】：仓储模式 (Repository)。
/// 【设计原则】：遵循接口隔离原则 (ISP)。
@MainActor
public protocol ILocationRepository: AnyObject {
    func fetchAllLocations() throws -> [Location]
    func fetchLocations(campaignId: UUID) throws -> [Location]
    func fetchLocation(id: UUID) throws -> Location?
    func saveLocation(_ location: Location) throws
    func deleteLocation(id: UUID) throws
}

/// 【职责说明】：任务线索实体持久化仓储契约。
/// 【设计模式】：仓储模式 (Repository)。
/// 【设计原则】：遵循接口隔离原则 (ISP)。
@MainActor
public protocol IQuestRepository: AnyObject {
    func fetchAllQuests() throws -> [Quest]
    func fetchQuests(campaignId: UUID) throws -> [Quest]
    func fetchQuest(id: UUID) throws -> Quest?
    func saveQuest(_ quest: Quest) throws
    func deleteQuest(id: UUID) throws
}

/// 【职责说明】：物品遗物实体持久化仓储契约。
/// 【设计模式】：仓储模式 (Repository)。
/// 【设计原则】：遵循接口隔离原则 (ISP)。
@MainActor
public protocol IItemRepository: AnyObject {
    func fetchAllItems() throws -> [Item]
    func fetchItems(campaignId: UUID) throws -> [Item]
    func fetchItem(id: UUID) throws -> Item?
    func saveItem(_ item: Item) throws
    func deleteItem(id: UUID) throws
}

/// 【职责说明】：阵营势力实体持久化仓储契约。
/// 【设计模式】：仓储模式 (Repository)。
/// 【设计原则】：遵循接口隔离原则 (ISP)。
@MainActor
public protocol IFactionRepository: AnyObject {
    func fetchAllFactions() throws -> [Faction]
    func fetchFactions(campaignId: UUID) throws -> [Faction]
    func fetchFaction(id: UUID) throws -> Faction?
    func saveFaction(_ faction: Faction) throws
    func deleteFaction(id: UUID) throws
}

/// 【职责说明】：骰子投掷记录持久化仓储契约。
/// 【设计模式】：仓储模式 (Repository)。
/// 【设计原则】：遵循接口隔离原则 (ISP) 与依赖倒置原则 (DIP)。
@MainActor
public protocol IDiceRollRepository: AnyObject {
    func fetchDiceRolls(campaignId: UUID?, limit: Int) throws -> [DiceRoll]
    func fetchDiceRolls(filter: DiceRollHistoryFilter) throws -> [DiceRoll]
    func saveDiceRoll(_ roll: DiceRoll) throws
    func deleteDiceRoll(id: UUID) throws
}

/// 【职责说明】：常用及自定义掷骰预设模板持久化仓储契约。
/// 【设计模式】：仓储模式 (Repository)。
/// 【设计原则】：遵循接口隔离原则 (ISP) 与依赖倒置原则 (DIP)。
@MainActor
public protocol IDicePresetRepository: AnyObject {
    func fetchAllPresets() throws -> [DicePreset]
    func savePreset(_ preset: DicePreset) throws
    func deletePreset(id: UUID) throws
}

/// 【职责说明】：先攻战斗遭遇持久化仓储契约。
/// 【设计模式】：仓储模式 (Repository)。
/// 【设计原则】：遵循接口隔离原则 (ISP)。
@MainActor
public protocol ICombatEncounterRepository: AnyObject {
    func fetchAllEncounters() throws -> [CombatEncounter]
    func fetchEncounters(campaignId: UUID) throws -> [CombatEncounter]
    func fetchEncounter(id: UUID) throws -> CombatEncounter?
    func saveEncounter(_ encounter: CombatEncounter) throws
    func deleteEncounter(id: UUID) throws
}

/// 【职责说明】：编年史大事记持久化仓储契约。
/// 【设计模式】：仓储模式 (Repository)。
/// 【设计原则】：遵循接口隔离原则 (ISP) 与依赖倒置原则 (DIP)。
@MainActor
public protocol IChronicleEventRepository: AnyObject {
    func fetchAllEvents() throws -> [ChronicleEvent]
    func fetchEvents(campaignId: UUID) throws -> [ChronicleEvent]
    func fetchEvent(id: UUID) throws -> ChronicleEvent?
    func saveEvent(_ event: ChronicleEvent) throws
    func deleteEvent(id: UUID) throws
}

/// 【职责说明】：Wiki 最近访问足迹持久化仓储契约。
/// 【设计模式】：仓储模式 (Repository)。
/// 【设计原则】：遵循接口隔离原则 (ISP)。
@MainActor
public protocol IWikiVisitRepository: AnyObject {
    func fetchRecentVisits(limit: Int) throws -> [WikiVisitRecord]
    func recordVisit(_ visit: WikiVisitRecord) throws
    func clearVisits() throws
}

/// 【职责说明】：聚合统计只读查询接口，为表现层提供战役与全库计数快照。
/// 【设计模式】：外观查询模式 (Facade Query)，避免视图层直接轮询十个仓储。
/// 【设计原则】：遵循迪米特法则 (LoD) 与接口隔离原则 (ISP)。
@MainActor
public protocol IAtlasAggregateQueryRepository: AnyObject {
    func campaignMetrics(campaignId: UUID) throws -> CampaignMetricsSnapshot
    func globalSnapshot() throws -> AtlasGlobalSnapshot
}
