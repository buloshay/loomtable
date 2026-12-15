//
//  ValueObjects.swift
//  LoomTable
//
//  【职责说明】：定义领域实体内部嵌套的不可变值对象与校验错误类型。
//  【设计模式】：领域驱动设计值对象 (Value Object)，确保值语义与跨层并发安全。
//  【设计原则】：遵循单一职责原则 (SRP) 与接口隔离原则 (ISP)。
//

import Foundation

/// 【职责说明】：表示角色或 NPC 的单项基础属性（如力量、意志、洞察等），规则策略可动态解释其修正值。
/// 【设计模式】：值对象，配合 `IRulesetStrategy` 进行计算解释。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct AttributeEntry: Codable, Sendable, Equatable, Hashable, Identifiable {
    public let id: UUID
    /// 属性英文或唯一短键（如 "STR"、"INT"、"WIT"）
    public var key: String
    /// 面向玩家显示的中文名称（如 "力量"、"学识"）
    public var label: String
    /// 当前基础分值
    public var score: Int
    /// 临时增减调整值
    public var bonusModifier: Int
    /// 是否为主属性或职业关键属性
    public var isPrimary: Bool

    public init(
        id: UUID = UUID(),
        key: String,
        label: String,
        score: Int,
        bonusModifier: Int = 0,
        isPrimary: Bool = false
    ) {
        self.id = id
        self.key = key
        self.label = label
        self.score = score
        self.bonusModifier = bonusModifier
        self.isPrimary = isPrimary
    }

    /// 含临时加值后的有效属性值。
    public var effectiveScore: Int {
        score + bonusModifier
    }
}

/// 【职责说明】：表示角色可消耗的资源池（如法术位、灵能点、气力、命运币、弹药等）。
/// 【设计模式】：值对象，支持规则策略自定义命名与恢复节律。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ResourcePool: Codable, Sendable, Equatable, Hashable, Identifiable {
    public let id: UUID
    public var name: String
    public var currentValue: Int
    public var maximumValue: Int
    /// 恢复条件说明（如 "长休回满"、"每次小憩+1"）
    public var recoveryCadence: String

    public init(
        id: UUID = UUID(),
        name: String,
        currentValue: Int,
        maximumValue: Int,
        recoveryCadence: String = "长休恢复"
    ) {
        self.id = id
        self.name = name
        self.maximumValue = max(0, maximumValue)
        self.currentValue = min(max(0, currentValue), max(0, maximumValue))
        self.recoveryCadence = recoveryCadence
    }
}

/// 【职责说明】：表示角色的技能条目，记录关联属性、熟练/专精阶梯与额外加值。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SkillEntry: Codable, Sendable, Equatable, Hashable, Identifiable {
    public let id: UUID
    public var name: String
    public var governingAttributeKey: String
    /// 熟练倍率：0=未熟练，1=熟练，2=专精
    public var proficiencyRank: Int
    /// 自定义固定数值（用于 d100 百分比规则直接记录技能百分比）
    public var customRating: Int?
    public var flatBonus: Int

    public init(
        id: UUID = UUID(),
        name: String,
        governingAttributeKey: String,
        proficiencyRank: Int = 0,
        customRating: Int? = nil,
        flatBonus: Int = 0
    ) {
        self.id = id
        self.name = name
        self.governingAttributeKey = governingAttributeKey
        self.proficiencyRank = max(0, min(2, proficiencyRank))
        self.customRating = customRating
        self.flatBonus = flatBonus
    }
}

/// 【职责说明】：表示角色或物品的专长、特性或词条说明。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct TraitEntry: Codable, Sendable, Equatable, Hashable, Identifiable {
    public let id: UUID
    public var title: String
    public var sourceTag: String
    public var detail: String

    public init(
        id: UUID = UUID(),
        title: String,
        sourceTag: String = "职业特性",
        detail: String
    ) {
        self.id = id
        self.title = title
        self.sourceTag = sourceTag
        self.detail = detail
    }
}

/// 【职责说明】：任务子目标条目，支持勾选完成与排序。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct QuestObjective: Codable, Sendable, Equatable, Hashable, Identifiable {
    public let id: UUID
    public var title: String
    public var isCompleted: Bool
    public var note: String

    public init(
        id: UUID = UUID(),
        title: String,
        isCompleted: Bool = false,
        note: String = ""
    ) {
        self.id = id
        self.title = title
        self.isCompleted = isCompleted
        self.note = note
    }
}

/// 【职责说明】：单颗骰子的投掷结果（用于骰子引擎历史重放与大成功/大失败高亮）。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct DieOutcome: Codable, Sendable, Equatable, Hashable, Identifiable {
    public let id: UUID
    public var dieKind: DieKind
    public var faceValue: Int
    public var isDropped: Bool
    public var isExploded: Bool

    public init(
        id: UUID = UUID(),
        dieKind: DieKind,
        faceValue: Int,
        isDropped: Bool = false,
        isExploded: Bool = false
    ) {
        self.id = id
        self.dieKind = dieKind
        self.faceValue = faceValue
        self.isDropped = isDropped
        self.isExploded = isExploded
    }
}

/// 【职责说明】：先攻战斗中参战单位的状态效果（如中毒、专注、眩晕等），支持持续回合、豁免结束与递减时机。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CombatCondition: Codable, Sendable, Equatable, Hashable, Identifiable {
    public let id: UUID
    public var name: String
    public var remainingRounds: Int?
    public var note: String
    public var catalogId: String?
    public var sourceName: String
    public var saveAttributeKey: String?
    public var saveDC: Int?
    public var tickTiming: ConditionTickTiming

    public init(
        id: UUID = UUID(),
        name: String,
        remainingRounds: Int? = nil,
        note: String = "",
        catalogId: String? = nil,
        sourceName: String = "",
        saveAttributeKey: String? = nil,
        saveDC: Int? = nil,
        tickTiming: ConditionTickTiming = .endOfTurn
    ) {
        self.id = id
        self.name = name
        self.remainingRounds = remainingRounds
        self.note = note
        self.catalogId = catalogId
        self.sourceName = sourceName
        self.saveAttributeKey = saveAttributeKey
        self.saveDC = saveDC
        self.tickTiming = tickTiming
    }
}

/// 【职责说明】：跨实体的领域校验错误，向界面层提供可直接渲染的中文错误提示。
/// 【设计模式】：无（领域异常值类型）。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct DomainValidationError: Error, LocalizedError, Equatable, Sendable {
    public let field: String
    public let message: String

    public init(field: String, message: String) {
        self.field = field
        self.message = message
    }

    public var errorDescription: String? {
        message
    }
}

/// 【职责说明】：聚合统计快照，供案头总览与战役卡片一次性展示，避免表现层跨越多张仓储表轮询。
/// 【设计模式】：外观聚合数据传输对象 (DTO)，服务于迪米特法则 (LoD)。
/// 【设计原则】：遵循迪米特法则 (LoD) 与接口隔离原则 (ISP)。
public struct CampaignMetricsSnapshot: Codable, Sendable, Equatable, Hashable {
    public let campaignId: UUID
    public let sessionCount: Int
    public let characterCount: Int
    public let npcCount: Int
    public let locationCount: Int
    public let questCount: Int
    public let itemCount: Int
    public let factionCount: Int
    public let diceRollCount: Int
    public let encounterCount: Int
    public let latestSessionDate: Date?

    public init(
        campaignId: UUID,
        sessionCount: Int = 0,
        characterCount: Int = 0,
        npcCount: Int = 0,
        locationCount: Int = 0,
        questCount: Int = 0,
        itemCount: Int = 0,
        factionCount: Int = 0,
        diceRollCount: Int = 0,
        encounterCount: Int = 0,
        latestSessionDate: Date? = nil
    ) {
        self.campaignId = campaignId
        self.sessionCount = sessionCount
        self.characterCount = characterCount
        self.npcCount = npcCount
        self.locationCount = locationCount
        self.questCount = questCount
        self.itemCount = itemCount
        self.factionCount = factionCount
        self.diceRollCount = diceRollCount
        self.encounterCount = encounterCount
        self.latestSessionDate = latestSessionDate
    }

    /// 战役下属设定集条目的总数量（NPC + 地点 + 任务 + 物品 + 阵营）。
    public var worldbuildingTotal: Int {
        npcCount + locationCount + questCount + itemCount + factionCount
    }
}

/// 【职责说明】：全库跨战役总览统计快照，用于案头录与仪表盘展示。
/// 【设计模式】：外观聚合 DTO。
/// 【设计原则】：遵循迪米特法则 (LoD)。
public struct AtlasGlobalSnapshot: Codable, Sendable, Equatable, Hashable {
    public let totalCampaigns: Int
    public let activeCampaigns: Int
    public let totalCharacters: Int
    public let totalSessions: Int
    public let totalNPCs: Int
    public let totalLocations: Int
    public let totalQuests: Int
    public let totalItems: Int
    public let totalFactions: Int
    public let totalDiceRolls: Int
    public let totalEncounters: Int

    public init(
        totalCampaigns: Int = 0,
        activeCampaigns: Int = 0,
        totalCharacters: Int = 0,
        totalSessions: Int = 0,
        totalNPCs: Int = 0,
        totalLocations: Int = 0,
        totalQuests: Int = 0,
        totalItems: Int = 0,
        totalFactions: Int = 0,
        totalDiceRolls: Int = 0,
        totalEncounters: Int = 0
    ) {
        self.totalCampaigns = totalCampaigns
        self.activeCampaigns = activeCampaigns
        self.totalCharacters = totalCharacters
        self.totalSessions = totalSessions
        self.totalNPCs = totalNPCs
        self.totalLocations = totalLocations
        self.totalQuests = totalQuests
        self.totalItems = totalItems
        self.totalFactions = totalFactions
        self.totalDiceRolls = totalDiceRolls
        self.totalEncounters = totalEncounters
    }
}
