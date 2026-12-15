//
//  AtlasSwiftDataModels.swift
//  LoomTable
//
//  【职责说明】：定义「织局 LoomTable」全量 11 个 SwiftData `@Model` 持久化记录类及级联关系。
//  【设计模式】：持久化数据映射对象 (Data Mapper Record)，与纯领域实体彻底分离。
//  【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)；所有字段赋予安全默认值以兼容未来 CloudKit 同步演进。
//

import Foundation
import SwiftData

/// 【职责说明】：Campaign 持久化模型，作为顶层聚合节点通过级联规则维护各子记录生命周期。
/// 【设计模式】：持久化记录实体。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@Model
public final class CampaignRecord {
    public var id: UUID = UUID()
    public var title: String = ""
    public var subtitle: String = ""
    public var synopsis: String = ""
    public var rulesetRaw: String = RulesetKind.classicFantasy.rawValue
    public var customRulesetName: String = ""
    public var userRoleRaw: String = TableRole.gameMaster.rawValue
    public var phaseRaw: String = CampaignPhase.active.rawValue
    public var accentHex: String = "#C89B54"
    public var emblemRaw: String = ArcaneEmblem.astrolabe.rawValue
    public var worldEra: String = ""
    public var currentInGameDate: String = ""
    public var sessionCadence: String = ""
    public var houseRulesNotes: String = ""
    public var tagsData: Data = Data()
    public var isSample: Bool = false
    public var calendarSystemData: Data = Data()
    public var createdAt: Date = Date()
    public var updatedAt: Date = Date()
    public var lastPlayedAt: Date?

    @Relationship(deleteRule: .cascade, inverse: \SessionLogRecord.campaign)
    public var sessions: [SessionLogRecord]? = []

    @Relationship(deleteRule: .nullify, inverse: \CharacterRecord.campaign)
    public var characters: [CharacterRecord]? = []

    @Relationship(deleteRule: .cascade, inverse: \NPCRecord.campaign)
    public var npcs: [NPCRecord]? = []

    @Relationship(deleteRule: .cascade, inverse: \LocationRecord.campaign)
    public var locations: [LocationRecord]? = []

    @Relationship(deleteRule: .cascade, inverse: \QuestRecord.campaign)
    public var quests: [QuestRecord]? = []

    @Relationship(deleteRule: .cascade, inverse: \ItemRecord.campaign)
    public var items: [ItemRecord]? = []

    @Relationship(deleteRule: .cascade, inverse: \FactionRecord.campaign)
    public var factions: [FactionRecord]? = []

    @Relationship(deleteRule: .cascade, inverse: \CombatEncounterRecord.campaign)
    public var encounters: [CombatEncounterRecord]? = []

    @Relationship(deleteRule: .cascade, inverse: \ChronicleEventRecord.campaign)
    public var chronicleEvents: [ChronicleEventRecord]? = []

    public init(
        id: UUID = UUID(),
        title: String = "",
        subtitle: String = "",
        synopsis: String = "",
        rulesetRaw: String = RulesetKind.classicFantasy.rawValue,
        customRulesetName: String = "",
        userRoleRaw: String = TableRole.gameMaster.rawValue,
        phaseRaw: String = CampaignPhase.active.rawValue,
        accentHex: String = "#C89B54",
        emblemRaw: String = ArcaneEmblem.astrolabe.rawValue,
        worldEra: String = "",
        currentInGameDate: String = "",
        sessionCadence: String = "",
        houseRulesNotes: String = "",
        tagsData: Data = Data(),
        isSample: Bool = false,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        lastPlayedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.synopsis = synopsis
        self.rulesetRaw = rulesetRaw
        self.customRulesetName = customRulesetName
        self.userRoleRaw = userRoleRaw
        self.phaseRaw = phaseRaw
        self.accentHex = accentHex
        self.emblemRaw = emblemRaw
        self.worldEra = worldEra
        self.currentInGameDate = currentInGameDate
        self.sessionCadence = sessionCadence
        self.houseRulesNotes = houseRulesNotes
        self.tagsData = tagsData
        self.isSample = isSample
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.lastPlayedAt = lastPlayedAt
    }
}

/// 【职责说明】：团务日志（SessionLog）持久化记录模型。
/// 【设计模式】：持久化记录实体。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@Model
public final class SessionLogRecord {
    public var id: UUID = UUID()
    public var campaignId: UUID = UUID()
    public var campaign: CampaignRecord?
    public var sessionNumber: Int = 1
    public var title: String = ""
    public var playedAt: Date = Date()
    public var durationMinutes: Int = 180
    public var phaseRaw: String = SessionPhase.recapped.rawValue
    public var inGameDateRange: String = ""
    public var summary: String = ""
    public var chronicleNotes: String = ""
    public var gmSecretNotes: String = ""
    public var cliffhanger: String = ""
    public var mvpCharacterId: UUID?
    public var participatingCharacterIdsData: Data = Data()
    public var featuredLocationIdsData: Data = Data()
    public var experienceAwarded: Int = 0
    public var resourceDeltaNote: String = ""
    public var tagsData: Data = Data()
    public var runtimeProfileData: Data = Data()
    public var createdAt: Date = Date()
    public var updatedAt: Date = Date()

    public init(id: UUID = UUID(), campaignId: UUID = UUID()) {
        self.id = id
        self.campaignId = campaignId
    }
}

/// 【职责说明】：角色卡（Character）持久化记录模型。
/// 【设计模式】：持久化记录实体。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@Model
public final class CharacterRecord {
    public var id: UUID = UUID()
    public var campaignId: UUID?
    public var campaign: CampaignRecord?
    public var name: String = ""
    public var epithet: String = ""
    public var playerName: String = ""
    public var isPlayerCharacter: Bool = true
    public var rulesetRaw: String = RulesetKind.classicFantasy.rawValue
    public var ancestryOrOrigin: String = ""
    public var archetypeOrClass: String = ""
    public var subclassOrSpecialty: String = ""
    public var background: String = ""
    public var ethos: String = ""
    public var levelOrTier: Int = 1
    public var experiencePoints: Int = 0
    public var attributesData: Data = Data()
    public var maxHP: Int = 10
    public var currentHP: Int = 10
    public var temporaryHP: Int = 0
    public var armorOrDefense: Int = 10
    public var initiativeBonus: Int = 0
    public var speedOrMobility: Int = 30
    public var willpowerCurrent: Int = 10
    public var willpowerMax: Int = 10
    public var resourcePoolsData: Data = Data()
    public var skillsData: Data = Data()
    public var traitsData: Data = Data()
    public var equipmentSummary: String = ""
    public var backstory: String = ""
    public var personalityTraits: String = ""
    public var ideals: String = ""
    public var bonds: String = ""
    public var flaws: String = ""
    public var portraitSigilRaw: String = ArcaneEmblem.ravenQuill.rawValue
    public var accentHex: String = "#C89B54"
    public var isArchived: Bool = false
    public var isSample: Bool = false
    public var archetypeTemplateId: String? = nil
    public var savingThrowsData: Data = Data()
    public var proficienciesData: Data = Data()
    public var selectedFeatsData: Data = Data()
    public var equipmentItemsData: Data = Data()
    public var spellbookData: Data = Data()
    public var vitalityData: Data = Data()
    public var heraldryData: Data = Data()
    public var levelUpHistoryData: Data = Data()
    public var createdAt: Date = Date()
    public var updatedAt: Date = Date()

    public init(id: UUID = UUID()) {
        self.id = id
    }
}

/// 【职责说明】：NPC 持久化记录模型。
/// 【设计模式】：持久化记录实体。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@Model
public final class NPCRecord {
    public var id: UUID = UUID()
    public var campaignId: UUID = UUID()
    public var campaign: CampaignRecord?
    public var name: String = ""
    public var titleOrRole: String = ""
    public var speciesOrOrigin: String = ""
    public var factionId: UUID?
    public var homeLocationId: UUID?
    public var dispositionRaw: String = NPCDisposition.neutral.rawValue
    public var vitalStatusRaw: String = EntityVitalStatus.alive.rawValue
    public var appearanceSummary: String = ""
    public var voiceAndMannerisms: String = ""
    public var publicGoals: String = ""
    public var secretAgenda: String = ""
    public var combatArmorClass: Int = 11
    public var combatMaxHP: Int = 16
    public var quickStatNotes: String = ""
    public var tagsData: Data = Data()
    public var emblemRaw: String = ArcaneEmblem.waxSeal.rawValue
    public var isRevealedToPlayers: Bool = true
    public var isSample: Bool = false
    public var wikiProfileData: Data = Data()
    public var createdAt: Date = Date()
    public var updatedAt: Date = Date()

    public init(id: UUID = UUID(), campaignId: UUID = UUID()) {
        self.id = id
        self.campaignId = campaignId
    }
}

/// 【职责说明】：地点（Location）持久化记录模型。
/// 【设计模式】：持久化记录实体。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@Model
public final class LocationRecord {
    public var id: UUID = UUID()
    public var campaignId: UUID = UUID()
    public var campaign: CampaignRecord?
    public var parentLocationId: UUID?
    public var name: String = ""
    public var scaleRaw: String = LocationScale.settlement.rawValue
    public var regionSubtitle: String = ""
    public var summary: String = ""
    public var sensoryAtmosphere: String = ""
    public var gmSecrets: String = ""
    public var hazardRating: Int = 1
    public var isExplored: Bool = true
    public var controllingFactionId: UUID?
    public var mapCoordinateX: Double?
    public var mapCoordinateY: Double?
    public var mapLayerKey: String = "overworld"
    public var tagsData: Data = Data()
    public var emblemRaw: String = ArcaneEmblem.lighthouse.rawValue
    public var isSample: Bool = false
    public var wikiProfileData: Data = Data()
    public var createdAt: Date = Date()
    public var updatedAt: Date = Date()

    public init(id: UUID = UUID(), campaignId: UUID = UUID()) {
        self.id = id
        self.campaignId = campaignId
    }
}

/// 【职责说明】：任务（Quest）持久化记录模型。
/// 【设计模式】：持久化记录实体。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@Model
public final class QuestRecord {
    public var id: UUID = UUID()
    public var campaignId: UUID = UUID()
    public var campaign: CampaignRecord?
    public var title: String = ""
    public var categoryRaw: String = QuestCategory.mainChronicle.rawValue
    public var statusRaw: String = QuestStatus.active.rawValue
    public var priorityRaw: String = QuestPriority.normal.rawValue
    public var giverNPCId: UUID?
    public var primaryLocationId: UUID?
    public var summary: String = ""
    public var objectivesData: Data = Data()
    public var rewardSummary: String = ""
    public var failureConsequence: String = ""
    public var gmTwistNotes: String = ""
    public var sessionStartedNumber: Int?
    public var sessionResolvedNumber: Int?
    public var tagsData: Data = Data()
    public var isSample: Bool = false
    public var wikiProfileData: Data = Data()
    public var createdAt: Date = Date()
    public var updatedAt: Date = Date()

    public init(id: UUID = UUID(), campaignId: UUID = UUID()) {
        self.id = id
        self.campaignId = campaignId
    }
}

/// 【职责说明】：物品遗物（Item）持久化记录模型。
/// 【设计模式】：持久化记录实体。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@Model
public final class ItemRecord {
    public var id: UUID = UUID()
    public var campaignId: UUID = UUID()
    public var campaign: CampaignRecord?
    public var ownerCharacterId: UUID?
    public var ownerNPCId: UUID?
    public var storedLocationId: UUID?
    public var name: String = ""
    public var categoryRaw: String = ItemCategory.arcaneRelic.rawValue
    public var rarityRaw: String = ItemRarity.uncommon.rawValue
    public var quantity: Int = 1
    public var weightUnit: Double = 1.0
    public var valueDescription: String = ""
    public var requiresAttunement: Bool = false
    public var isAttuned: Bool = false
    public var chargesCurrent: Int = 0
    public var chargesMax: Int = 0
    public var mechanicsSummary: String = ""
    public var loreDescription: String = ""
    public var gmHiddenProperties: String = ""
    public var isIdentified: Bool = true
    public var tagsData: Data = Data()
    public var isSample: Bool = false
    public var wikiProfileData: Data = Data()
    public var createdAt: Date = Date()
    public var updatedAt: Date = Date()

    public init(id: UUID = UUID(), campaignId: UUID = UUID()) {
        self.id = id
        self.campaignId = campaignId
    }
}

/// 【职责说明】：阵营势力（Faction）持久化记录模型。
/// 【设计模式】：持久化记录实体。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@Model
public final class FactionRecord {
    public var id: UUID = UUID()
    public var campaignId: UUID = UUID()
    public var campaign: CampaignRecord?
    public var name: String = ""
    public var motto: String = ""
    public var emblemRaw: String = ArcaneEmblem.anchorShield.rawValue
    public var influenceTier: Int = 3
    public var reputationScore: Int = 0
    public var headquartersLocationId: UUID?
    public var leaderNPCId: UUID?
    public var publicAgenda: String = ""
    public var hiddenAgenda: String = ""
    public var allyFactionIdsData: Data = Data()
    public var rivalFactionIdsData: Data = Data()
    public var tagsData: Data = Data()
    public var isSample: Bool = false
    public var wikiProfileData: Data = Data()
    public var createdAt: Date = Date()
    public var updatedAt: Date = Date()

    public init(id: UUID = UUID(), campaignId: UUID = UUID()) {
        self.id = id
        self.campaignId = campaignId
    }
}

/// 【职责说明】：骰子投掷记录（DiceRoll）持久化模型。
/// 【设计模式】：持久化记录实体。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@Model
public final class DiceRollRecord {
    public var id: UUID = UUID()
    public var campaignId: UUID?
    public var sessionId: UUID?
    public var characterId: UUID?
    public var rollerName: String = ""
    public var label: String = ""
    public var expression: String = ""
    public var modeRaw: String = RollMode.normal.rawValue
    public var outcomesData: Data = Data()
    public var modifier: Int = 0
    public var totalResult: Int = 0
    public var isCriticalSuccess: Bool = false
    public var isCriticalFailure: Bool = false
    public var isPrivateToGM: Bool = false
    public var rolledAt: Date = Date()
    public var sceneTag: String = ""
    public var modifierBreakdownData: Data = Data()
    public var presetId: String?
    public var encounterId: UUID?
    public var dieMaterialRaw: String = DiceMaterialKind.brassInlaid.rawValue

    public init(id: UUID = UUID()) {
        self.id = id
    }
}

/// 【职责说明】：常用及自定义掷骰预设模板（DicePreset）持久化模型。
/// 【设计模式】：持久化记录实体。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@Model
public final class DicePresetRecord {
    public var id: UUID = UUID()
    public var title: String = ""
    public var subtitle: String = ""
    public var expression: String = "1d20"
    public var defaultModeRaw: String = RollMode.normal.rawValue
    public var categoryRaw: String = DicePresetCategory.custom.rawValue
    public var modifierTracesData: Data = Data()
    public var sceneTag: String = ""
    public var isFavorite: Bool = false
    public var isBuiltIn: Bool = false
    public var sortOrder: Int = 100
    public var createdAt: Date = Date()
    public var updatedAt: Date = Date()

    public init(id: UUID = UUID()) {
        self.id = id
    }
}

/// 【职责说明】：战斗遭遇内单个参战单位的持久化记录模型。
/// 【设计模式】：持久化子记录实体。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@Model
public final class CombatantEntryRecord {
    public var id: UUID = UUID()
    public var encounterId: UUID = UUID()
    public var encounter: CombatEncounterRecord?
    public var linkedCharacterId: UUID?
    public var linkedNPCId: UUID?
    public var displayName: String = ""
    public var sideRaw: String = CombatantSide.enemy.rawValue
    public var initiativeScore: Int = 10
    public var tieBreakerBonus: Int = 0
    public var currentHP: Int = 10
    public var maxHP: Int = 10
    public var temporaryHP: Int = 0
    public var armorClass: Int = 12
    public var conditionsData: Data = Data()
    public var isConcentrating: Bool = false
    public var isHiddenFromPlayers: Bool = false
    public var hasActedThisRound: Bool = false
    public var notes: String = ""
    public var combatantMetaData: Data = Data()

    public init(id: UUID = UUID(), encounterId: UUID = UUID()) {
        self.id = id
        self.encounterId = encounterId
    }
}

/// 【职责说明】：先攻战斗遭遇（CombatEncounter）持久化记录模型。
/// 【设计模式】：持久化聚合根记录实体。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@Model
public final class CombatEncounterRecord {
    public var id: UUID = UUID()
    public var campaignId: UUID = UUID()
    public var campaign: CampaignRecord?
    public var sessionId: UUID?
    public var title: String = ""
    public var locationId: UUID?
    public var statusRaw: String = EncounterStatus.preparing.rawValue
    public var currentRound: Int = 1
    public var activeTurnIndex: Int = 0
    public var environmentNotes: String = ""
    @Relationship(deleteRule: .cascade, inverse: \CombatantEntryRecord.encounter)
    public var combatants: [CombatantEntryRecord]? = []
    public var createdAt: Date = Date()
    public var updatedAt: Date = Date()
    public var encounterMetaData: Data = Data()

    public init(id: UUID = UUID(), campaignId: UUID = UUID()) {
        self.id = id
        self.campaignId = campaignId
    }
}

/// 【职责说明】：编年史大事记（ChronicleEvent）持久化记录模型。
/// 【设计模式】：持久化记录实体。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@Model
public final class ChronicleEventRecord {
    public var id: UUID = UUID()
    public var campaignId: UUID = UUID()
    public var campaign: CampaignRecord?
    public var title: String = ""
    public var summary: String = ""
    public var categoryRaw: String = ChronicleEventCategory.sessionRecap.rawValue
    public var sourceRaw: String = ChronicleEventSource.manual.rawValue
    public var inGameYear: Int = 418
    public var inGameMonthIndex: Int = 9
    public var inGameDay: Int = 14
    public var inGameDateLabel: String = ""
    public var sessionNumber: Int?
    public var linkedSessionId: UUID?
    public var linkedEncounterId: UUID?
    public var linkedEntityIdsData: Data = Data()
    public var gmSecretNote: String = ""
    public var isPinnedMilestone: Bool = false
    public var isRevealedToPlayers: Bool = true
    public var tagsData: Data = Data()
    public var isSample: Bool = false
    public var createdAt: Date = Date()
    public var updatedAt: Date = Date()

    public init(id: UUID = UUID(), campaignId: UUID = UUID()) {
        self.id = id
        self.campaignId = campaignId
    }
}

/// 【职责说明】：最近访问足迹持久化记录模型，支撑全站检索「最近访问」跨会话保留。
/// 【设计模式】：持久化记录实体。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@Model
public final class WikiVisitRecordModel {
    public var id: UUID = UUID()
    public var campaignId: UUID = UUID()
    public var entityId: UUID = UUID()
    public var kindRaw: String = WikiEntityKind.npc.rawValue
    public var title: String = ""
    public var subtitle: String = ""
    public var visitedAt: Date = Date()

    public init(id: UUID = UUID(), campaignId: UUID = UUID(), entityId: UUID = UUID()) {
        self.id = id
        self.campaignId = campaignId
        self.entityId = entityId
    }
}

/// 【职责说明】：注册「织局 LoomTable」全量 SwiftData Schema，并提供持久化与内存容器工厂。
/// 【设计模式】：静态工厂模式。
/// 【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)。
public enum LoomTableSchema {
    public static let allModels: [any PersistentModel.Type] = [
        CampaignRecord.self,
        SessionLogRecord.self,
        CharacterRecord.self,
        NPCRecord.self,
        LocationRecord.self,
        QuestRecord.self,
        ItemRecord.self,
        FactionRecord.self,
        DiceRollRecord.self,
        DicePresetRecord.self,
        CombatantEntryRecord.self,
        CombatEncounterRecord.self,
        ChronicleEventRecord.self,
        WikiVisitRecordModel.self
    ]

    /// 【业务意图】：构建 SwiftData ModelContainer；当 `inMemory` 为 true 时不落盘，专供单测与 UI 测试隔离使用。
    public static func makeModelContainer(inMemory: Bool = false, useSharedGroup: Bool = true) throws -> ModelContainer {
        let schema = Schema(allModels)
        let config: ModelConfiguration
        if inMemory {
            config = ModelConfiguration(
                "LoomTableAtlas",
                schema: schema,
                isStoredInMemoryOnly: true,
                allowsSave: true
            )
        } else if useSharedGroup {
            let storeURL = SharedAtlasGroupConfig.sharedSwiftDataStoreURL()
            config = ModelConfiguration(
                "LoomTableAtlas",
                schema: schema,
                url: storeURL,
                allowsSave: true
            )
        } else {
            config = ModelConfiguration(
                "LoomTableAtlas",
                schema: schema,
                isStoredInMemoryOnly: false,
                allowsSave: true
            )
        }
        return try ModelContainer(for: schema, configurations: [config])
    }
}
