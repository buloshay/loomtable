//
//  TabletopEngineModels.swift
//  LoomTable
//
//  【职责说明】：定义第 3 步（骰子引擎 + 先攻战斗追踪）核心领域值对象、材质策略键、伤害矩阵、状态阶段、战报条目及持久化元数据容器。
//  【设计模式】：领域驱动设计值对象 (Value Object) + 策略键值映射。
//  【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)，所有类型严格遵循 Codable / Sendable / Equatable / Hashable。
//

import Foundation

// MARK: - 骰子材质与物理/声学剖面

/// 【职责说明】：标识物理骰子在桌面碰撞时的六种原创材质，用于驱动物理反弹/摩擦参数与多感官反馈音色。
/// 【设计模式】：策略模式键值枚举。
/// 【设计原则】：遵循开闭原则 (OCP) 与单一职责原则 (SRP)。
public enum DiceMaterialKind: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    /// 黄铜镶边黑石骰：均衡弹性与清脆金属余韵
    case brassInlaid
    /// 胡桃木雕骰：较低弹性与温润木质叩击声
    case walnutWood
    /// 星夜黑曜石骰：高密度、低弹滑与脆响石英点击
    case astralObsidian
    /// 锻铁重骰：高惯量、低弹跳与沉浑敲击
    case forgedIron
    /// 羊皮象牙骰：典雅复古微光与轻柔桌面滚动
    case ivoryParchment
    /// 秘纹翡翠骰：高光滑低摩擦与清亮玉石碰撞
    case arcaneJade

    public var id: String { rawValue }

    /// 面向 UI 展示的中文材质名称。
    public var displayName: String {
        switch self {
        case .brassInlaid: return "黄铜镶边"
        case .walnutWood: return "胡桃木雕"
        case .astralObsidian: return "星夜黑曜"
        case .forgedIron: return "锻铁重骰"
        case .ivoryParchment: return "羊皮象牙"
        case .arcaneJade: return "秘纹翡翠"
        }
    }

    /// 材质简短描述（供桌面选择器展示）。
    public var materialSubtitle: String {
        switch self {
        case .brassInlaid: return "均衡回弹 · 清脆黄铜微鸣"
        case .walnutWood: return "温润阻尼 · 经典木桌叩击"
        case .astralObsidian: return "高密稳落 · 星曜脆响"
        case .forgedIron: return "厚重低弹 · 锻铁沉稳"
        case .ivoryParchment: return "轻盈快滚 · 典雅羊皮光晕"
        case .arcaneJade: return "低阻滑行 · 玉石清音"
        }
    }

    /// 弹性恢复系数（0.0 ~ 1.0）。
    public var restitution: Double {
        switch self {
        case .brassInlaid: return 0.56
        case .walnutWood: return 0.44
        case .astralObsidian: return 0.62
        case .forgedIron: return 0.34
        case .ivoryParchment: return 0.50
        case .arcaneJade: return 0.64
        }
    }

    /// 桌面滑动摩擦系数。
    public var friction: Double {
        switch self {
        case .brassInlaid: return 0.34
        case .walnutWood: return 0.46
        case .astralObsidian: return 0.24
        case .forgedIron: return 0.54
        case .ivoryParchment: return 0.38
        case .arcaneJade: return 0.20
        }
    }

    /// 相对质量密度（影响碰撞动量分配）。
    public var density: Double {
        switch self {
        case .brassInlaid: return 1.35
        case .walnutWood: return 0.85
        case .astralObsidian: return 1.55
        case .forgedIron: return 2.10
        case .ivoryParchment: return 1.00
        case .arcaneJade: return 1.45
        }
    }

    /// 骰面主体填充色（十六进制）。
    public var primaryHex: String {
        switch self {
        case .brassInlaid: return "#1E2D4C"
        case .walnutWood: return "#5A3B26"
        case .astralObsidian: return "#131724"
        case .forgedIron: return "#2E343D"
        case .ivoryParchment: return "#EDE0C6"
        case .arcaneJade: return "#1D4A42"
        }
    }

    /// 骰面棱线与刻度点缀色（十六进制）。
    public var accentHex: String {
        switch self {
        case .brassInlaid: return "#E5C17B"
        case .walnutWood: return "#DF9B57"
        case .astralObsidian: return "#8FA2FF"
        case .forgedIron: return "#B7C0CC"
        case .ivoryParchment: return "#8E6930"
        case .arcaneJade: return "#6BE0BD"
        }
    }

    /// 映射至对应的程序化碰撞声效提示键。
    public var impactSensoryCue: SensoryCue {
        switch self {
        case .brassInlaid: return .diceMetalClink
        case .walnutWood: return .diceWoodImpact
        case .astralObsidian: return .diceObsidianClick
        case .forgedIron: return .diceMetalClink
        case .ivoryParchment: return .diceWoodImpact
        case .arcaneJade: return .diceObsidianClick
        }
    }
}

// MARK: - 修正值溯源与掷骰预设

/// 【职责说明】：标识修正值来源分类，便于战报回放时向玩家清晰说明每个加值的出处。
/// 【设计模式】：领域分类枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum DiceModifierCategory: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case attribute
    case proficiency
    case equipment
    case environment
    case spell
    case temporary

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .attribute: return "属性调整"
        case .proficiency: return "熟练加值"
        case .equipment: return "兵器/器物"
        case .environment: return "地形/环境"
        case .spell: return "奥术/法术"
        case .temporary: return "临时修正"
        }
    }
}

/// 【职责说明】：单条修正值溯源记录，记载某次掷骰中的一项加值或减值来源。
/// 【设计模式】：不可变值对象 (Value Object)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct DiceModifierTrace: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public var label: String
    public var value: Int
    public var category: DiceModifierCategory

    public init(
        id: UUID = UUID(),
        label: String,
        value: Int,
        category: DiceModifierCategory = .temporary
    ) {
        self.id = id
        self.label = label
        self.value = value
        self.category = category
    }

    /// 格式化为带符号文本（如 `"+4 (敏捷)"`）。
    public var formattedSummary: String {
        let sign = value >= 0 ? "+\(value)" : "\(value)"
        return "\(sign) \(label)"
    }
}

/// 【职责说明】：掷骰预设模板分类。
/// 【设计模式】：领域分类枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum DicePresetCategory: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case attack
    case savingThrow
    case initiative
    case damage
    case skillCheck
    case healing
    case deathSave
    case investigation
    case custom

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .attack: return "武器攻击"
        case .savingThrow: return "豁免检定"
        case .initiative: return "先攻顺位"
        case .damage: return "伤害投掷"
        case .skillCheck: return "属性/技能"
        case .healing: return "治疗恢复"
        case .deathSave: return "死亡豁免"
        case .investigation: return "秘境/叙事"
        case .custom: return "自订收藏"
        }
    }

    public var systemSymbol: String {
        switch self {
        case .attack: return "scope"
        case .savingThrow: return "shield.lefthalf.filled"
        case .initiative: return "bolt.fill"
        case .damage: return "flame.fill"
        case .skillCheck: return "sparkles"
        case .healing: return "cross.case.fill"
        case .deathSave: return "heart.slash.fill"
        case .investigation: return "magnifyingglass"
        case .custom: return "star.fill"
        }
    }
}

/// 【职责说明】：可持久化与收藏的常用掷骰预设实体，支持内置目录与用户自定义模板。
/// 【设计模式】：领域实体 / 预设原型。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct DicePreset: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public var title: String
    public var subtitle: String
    public var expression: String
    public var defaultMode: RollMode
    public var category: DicePresetCategory
    public var modifierTraces: [DiceModifierTrace]
    public var sceneTag: String
    public var isFavorite: Bool
    public var isBuiltIn: Bool
    public var sortOrder: Int
    public let createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        title: String,
        subtitle: String = "",
        expression: String,
        defaultMode: RollMode = .normal,
        category: DicePresetCategory = .custom,
        modifierTraces: [DiceModifierTrace] = [],
        sceneTag: String = "",
        isFavorite: Bool = false,
        isBuiltIn: Bool = false,
        sortOrder: Int = 100,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.expression = expression
        self.defaultMode = defaultMode
        self.category = category
        self.modifierTraces = modifierTraces
        self.sceneTag = sceneTag
        self.isFavorite = isFavorite
        self.isBuiltIn = isBuiltIn
        self.sortOrder = sortOrder
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

/// 【职责说明】：掷骰历史筛选时间范围。
/// 【设计模式】：查询值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum DiceRollTimeScope: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case all
    case today
    case thisWeek

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .all: return "全部时间"
        case .today: return "今日"
        case .thisWeek: return "近七日"
        }
    }
}

/// 【职责说明】：掷骰历史多维查询过滤器（按战役、角色、时间、关键词与暴击筛选）。
/// 【设计模式】：查询条件对象 (Query Criteria Object)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct DiceRollHistoryFilter: Sendable, Equatable, Hashable {
    public var campaignId: UUID?
    public var characterId: UUID?
    public var timeScope: DiceRollTimeScope
    public var searchKeyword: String
    public var onlyCriticals: Bool
    public var includePrivateGM: Bool
    public var limit: Int

    public init(
        campaignId: UUID? = nil,
        characterId: UUID? = nil,
        timeScope: DiceRollTimeScope = .all,
        searchKeyword: String = "",
        onlyCriticals: Bool = false,
        includePrivateGM: Bool = true,
        limit: Int = 100
    ) {
        self.campaignId = campaignId
        self.characterId = characterId
        self.timeScope = timeScope
        self.searchKeyword = searchKeyword
        self.onlyCriticals = onlyCriticals
        self.includePrivateGM = includePrivateGM
        self.limit = max(1, limit)
    }
}

// MARK: - 战斗伤害类型、抗性矩阵与状态机

/// 【职责说明】：先攻战斗追踪器内置的 13 种原创规则无关伤害类型。
/// 【设计模式】：强类型域枚举。
/// 【设计原则】：遵循开闭原则 (OCP) 与单一职责原则 (SRP)。
public enum CombatDamageType: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case slashing
    case piercing
    case bludgeoning
    case flame
    case frost
    case thunder
    case starlight
    case venom
    case acid
    case shadow
    case psychic
    case force
    case sonic

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .slashing: return "斩击"
        case .piercing: return "穿刺"
        case .bludgeoning: return "钝击"
        case .flame: return "烈焰"
        case .frost: return "霜寒"
        case .thunder: return "雷霆"
        case .starlight: return "星辉"
        case .venom: return "蚀毒"
        case .acid: return "酸液"
        case .shadow: return "暗影"
        case .psychic: return "心灵"
        case .force: return "力场"
        case .sonic: return "声波"
        }
    }

    public var systemSymbol: String {
        switch self {
        case .slashing: return "scissors"
        case .piercing: return "arrow.up.right"
        case .bludgeoning: return "hammer.fill"
        case .flame: return "flame.fill"
        case .frost: return "snowflake"
        case .thunder: return "bolt.fill"
        case .starlight: return "sparkles"
        case .venom: return "drop.triangle.fill"
        case .acid: return "allergens"
        case .shadow: return "moon.fill"
        case .psychic: return "brain.head.profile"
        case .force: return "circle.hexagongrid.fill"
        case .sonic: return "waveform.path"
        }
    }

    public var accentHex: String {
        switch self {
        case .slashing: return "#C9CED6"
        case .piercing: return "#A5B8D0"
        case .bludgeoning: return "#B69B74"
        case .flame: return "#E56B38"
        case .frost: return "#6CC4E8"
        case .thunder: return "#E8C547"
        case .starlight: return "#F5D77F"
        case .venom: return "#4FA866"
        case .acid: return "#9AC44B"
        case .shadow: return "#7957A8"
        case .psychic: return "#D469A8"
        case .force: return "#5B8CE8"
        case .sonic: return "#6BC2B0"
        }
    }
}

/// 【职责说明】：参战单位对某一种伤害类型的亲和倍率关系。
/// 【设计模式】：策略映射枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum DamageRelationKind: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case immune
    case resistant
    case normal
    case vulnerable

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .immune: return "免疫 (×0)"
        case .resistant: return "抗性 (×0.5)"
        case .normal: return "常态 (×1)"
        case .vulnerable: return "弱点 (×2)"
        }
    }

    public var shortBadge: String {
        switch self {
        case .immune: return "免疫"
        case .resistant: return "抗性"
        case .normal: return "常态"
        case .vulnerable: return "弱点"
        }
    }
}

/// 【职责说明】：参战单位的伤害免疫/抗性/弱点与固定减伤档案。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct DamageAffinityProfile: Codable, Sendable, Equatable, Hashable {
    public var relations: [CombatDamageType: DamageRelationKind]
    public var flatReduction: Int

    public init(
        relations: [CombatDamageType: DamageRelationKind] = [:],
        flatReduction: Int = 0
    ) {
        self.relations = relations
        self.flatReduction = max(0, flatReduction)
    }

    public func relation(for damageType: CombatDamageType) -> DamageRelationKind {
        relations[damageType] ?? .normal
    }

    public var immuneTypes: [CombatDamageType] {
        CombatDamageType.allCases.filter { relations[$0] == .immune }
    }

    public var resistantTypes: [CombatDamageType] {
        CombatDamageType.allCases.filter { relations[$0] == .resistant }
    }

    public var vulnerableTypes: [CombatDamageType] {
        CombatDamageType.allCases.filter { relations[$0] == .vulnerable }
    }
}

/// 【职责说明】：战斗异常状态的持续回合递减时机。
/// 【设计模式】：领域时机枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum ConditionTickTiming: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case startOfTurn
    case endOfTurn
    case endOfRound
    case manual

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .startOfTurn: return "回合开始时"
        case .endOfTurn: return "回合结束时"
        case .endOfRound: return "整轮结算时"
        case .manual: return "仅手动解除"
        }
    }
}

/// 【职责说明】：先攻战斗遭遇的五态状态机枚举标识，与 `ICombatEncounterState` 一一对应。
/// 【设计模式】：状态模式 (State) 键值。
/// 【设计原则】：遵循开闭原则 (OCP) 与单一职责原则 (SRP)。
public enum CombatStatePhase: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    /// 筹备待命：增删参战者、编排阵营与环境备注
    case idle
    /// 先攻投掷：批量投掷与手动拖拽确定行动顺位
    case initiativeRolling
    /// 回合交锋：当前高亮单位执行动作、伤害/治疗与条件检定
    case turnActive
    /// 轮次结算：整轮末清算环境机关、传奇动作恢复并步入下一轮
    case roundResolving
    /// 战局已结：战果清算、写回角色 HP 与一键生成战报
    case concluded

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .idle: return "布阵待命"
        case .initiativeRolling: return "先攻投掷"
        case .turnActive: return "回合交锋"
        case .roundResolving: return "轮次结算"
        case .concluded: return "战局清算"
        }
    }

    /// 兼容映射至第 1 步已定义的 `EncounterStatus`，保障旧模块和列表展示无缝协同。
    public var mappedEncounterStatus: EncounterStatus {
        switch self {
        case .idle, .initiativeRolling: return .preparing
        case .turnActive, .roundResolving: return .active
        case .concluded: return .resolved
        }
    }
}

/// 【职责说明】：战斗叙事编年条目分类。
/// 【设计模式】：领域日志枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum CombatChronicleKind: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case phaseTransition
    case initiative
    case turnStart
    case damage
    case healing
    case condition
    case deathSave
    case concentration
    case legendary
    case diceRoll
    case note

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .phaseTransition: return "阶段"
        case .initiative: return "先攻"
        case .turnStart: return "回合"
        case .damage: return "伤害"
        case .healing: return "治疗"
        case .condition: return "状态"
        case .deathSave: return "死豁"
        case .concentration: return "专注"
        case .legendary: return "传奇"
        case .diceRoll: return "掷骰"
        case .note: return "纪要"
        }
    }

    public var accentHex: String {
        switch self {
        case .phaseTransition: return "#C89B54"
        case .initiative: return "#E5C17B"
        case .turnStart: return "#5B6EE1"
        case .damage: return "#D95F4D"
        case .healing: return "#56B497"
        case .condition: return "#DF7435"
        case .deathSave: return "#B54434"
        case .concentration: return "#8B75E6"
        case .legendary: return "#F5D77F"
        case .diceRoll: return "#74B8D9"
        case .note: return "#B5BBD0"
        }
    }
}

/// 【职责说明】：战斗内的单条自动编年叙事记录，可直接归档生成团务战报。
/// 【设计模式】：不可变事件记录值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CombatChronicleEntry: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public var round: Int
    public let timestamp: Date
    public var actorName: String
    public var targetName: String?
    public var kind: CombatChronicleKind
    public var message: String
    public var linkedDiceRollId: UUID?
    public var isSecretToGM: Bool

    public init(
        id: UUID = UUID(),
        round: Int,
        timestamp: Date = Date(),
        actorName: String,
        targetName: String? = nil,
        kind: CombatChronicleKind,
        message: String,
        linkedDiceRollId: UUID? = nil,
        isSecretToGM: Bool = false
    ) {
        self.id = id
        self.round = max(1, round)
        self.timestamp = timestamp
        self.actorName = actorName
        self.targetName = targetName
        self.kind = kind
        self.message = message
        self.linkedDiceRollId = linkedDiceRollId
        self.isSecretToGM = isSecretToGM
    }
}

// MARK: - SwiftData 扩展元数据编码容器（保持单表零迁移冲突）

/// 【职责说明】：用于在 `CombatantEntryRecord` 的单个 `Data` 列内无损持久化第 3 步参战扩展字段。
/// 【设计模式】：DTO 封包对象。
/// 【设计原则】：遵循单一职责原则 (SRP) 与 CloudKit 兼容演进原则。
public struct CombatantMetadata: Codable, Sendable, Equatable {
    public var templateId: String?
    public var concentrationSpellName: String
    public var deathSaveSuccesses: Int
    public var deathSaveFailures: Int
    public var isStabilized: Bool
    public var damageProfile: DamageAffinityProfile
    public var legendaryResistancesCurrent: Int
    public var legendaryResistancesMax: Int
    public var legendaryActionsCurrent: Int
    public var legendaryActionsMax: Int
    public var sortOrderOverride: Int?
    public var turnDurationSecondsAccumulated: Double

    public init(
        templateId: String? = nil,
        concentrationSpellName: String = "",
        deathSaveSuccesses: Int = 0,
        deathSaveFailures: Int = 0,
        isStabilized: Bool = false,
        damageProfile: DamageAffinityProfile = DamageAffinityProfile(),
        legendaryResistancesCurrent: Int = 0,
        legendaryResistancesMax: Int = 0,
        legendaryActionsCurrent: Int = 0,
        legendaryActionsMax: Int = 0,
        sortOrderOverride: Int? = nil,
        turnDurationSecondsAccumulated: Double = 0
    ) {
        self.templateId = templateId
        self.concentrationSpellName = concentrationSpellName
        self.deathSaveSuccesses = deathSaveSuccesses
        self.deathSaveFailures = deathSaveFailures
        self.isStabilized = isStabilized
        self.damageProfile = damageProfile
        self.legendaryResistancesCurrent = legendaryResistancesCurrent
        self.legendaryResistancesMax = legendaryResistancesMax
        self.legendaryActionsCurrent = legendaryActionsCurrent
        self.legendaryActionsMax = legendaryActionsMax
        self.sortOrderOverride = sortOrderOverride
        self.turnDurationSecondsAccumulated = turnDurationSecondsAccumulated
    }
}

/// 【职责说明】：用于在 `CombatEncounterRecord` 的单个 `Data` 列内无损持久化第 3 步遭遇扩展字段。
/// 【设计模式】：DTO 封包对象。
/// 【设计原则】：遵循单一职责原则 (SRP) 与 CloudKit 兼容演进原则。
public struct EncounterMetadata: Codable, Sendable, Equatable {
    public var phase: CombatStatePhase
    public var combatLog: [CombatChronicleEntry]
    public var turnTimerEnabled: Bool
    public var turnTimerLimitSeconds: Int
    public var syncedSessionId: UUID?
    public var difficultyRating: String

    public init(
        phase: CombatStatePhase = .idle,
        combatLog: [CombatChronicleEntry] = [],
        turnTimerEnabled: Bool = false,
        turnTimerLimitSeconds: Int = 60,
        syncedSessionId: UUID? = nil,
        difficultyRating: String = ""
    ) {
        self.phase = phase
        self.combatLog = combatLog
        self.turnTimerEnabled = turnTimerEnabled
        self.turnTimerLimitSeconds = turnTimerLimitSeconds
        self.syncedSessionId = syncedSessionId
        self.difficultyRating = difficultyRating
    }
}
