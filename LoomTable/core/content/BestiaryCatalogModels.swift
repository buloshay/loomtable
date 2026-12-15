//
//  BestiaryCatalogModels.swift
//  LoomTable
//
//  【职责说明】：定义原创生物/NPC 模板领域数据结构（属性块、动作、传奇抗性分级、挑战等级、抗性/免疫/弱点矩阵），并打通 CombatantEntry 与战役 NPC 实体的双向转换。
//  【设计模式】：原型模式 (Prototype) + 工厂方法模式 (Factory Method)。
//  【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)，100% 原创设定。
//

import Foundation

/// 【职责说明】：原创生物/对手模板所属生态与势力派系分类。
/// 【设计模式】：分类枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum CreatureCategory: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case harborSyndicate
    case tideAbomination
    case clockworkConstruct
    case frostboundUndead
    case mistyWilderness
    case forgeElemental
    case astralCultAndApex

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .harborSyndicate: return "雾港帮派与恶徒"
        case .tideAbomination: return "潮汐深海异兽"
        case .clockworkConstruct: return "星钟机械构装"
        case .frostboundUndead: return "古墓霜影亡灵"
        case .mistyWilderness: return "林野秘境精怪"
        case .forgeElemental: return "烬炉元素异体"
        case .astralCultAndApex: return "星渊教团与霸主"
        }
    }

    public var emblem: ArcaneEmblem {
        switch self {
        case .harborSyndicate: return .crossedBlades
        case .tideAbomination: return .anchorShield
        case .clockworkConstruct: return .starClock
        case .frostboundUndead: return .crescentMoon
        case .mistyWilderness: return .lighthouse
        case .forgeElemental: return .waxSeal
        case .astralCultAndApex: return .thornCrown
        }
    }
}

/// 【职责说明】：生物体型分级。
/// 【设计模式】：领域枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum CreatureSizeTier: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case tiny
    case small
    case medium
    case large
    case huge
    case colossal

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .tiny: return "微型"
        case .small: return "小型"
        case .medium: return "中型"
        case .large: return "大型"
        case .huge: return "巨型"
        case .colossal: return "超巨型"
        }
    }
}

/// 【职责说明】：生物在战斗中的战术职责定位。
/// 【设计模式】：分类枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum CreatureRoleTag: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case skirmisher
    case brute
    case artillery
    case controller
    case lurker
    case warden
    case apexBoss

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .skirmisher: return "游击突袭"
        case .brute: return "重装猛士"
        case .artillery: return "远程火力"
        case .controller: return "控场法术"
        case .lurker: return "潜行伏击"
        case .warden: return "铁壁护卫"
        case .apexBoss: return "传奇首领"
        }
    }
}

/// 【职责说明】：生物的传奇抗性与传奇动作等级分层（普通 / 精英 / 传奇 / 神话）。
/// 【设计模式】：策略分层枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum LegendaryResistanceTier: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case none
    case elite
    case legendary
    case mythic

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .none: return "常规单位"
        case .elite: return "精英头目 (1次抗性)"
        case .legendary: return "传奇首领 (3次抗性)"
        case .mythic: return "神话灾厄 (5次抗性)"
        }
    }

    public var resistanceCount: Int {
        switch self {
        case .none: return 0
        case .elite: return 1
        case .legendary: return 3
        case .mythic: return 5
        }
    }

    public var legendaryActionPoints: Int {
        switch self {
        case .none: return 0
        case .elite: return 1
        case .legendary: return 3
        case .mythic: return 4
        }
    }
}

/// 【职责说明】：生物特殊被动特质条目。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CreatureTrait: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: String
    public let name: String
    public let description: String

    public init(id: String = UUID().uuidString, name: String, description: String) {
        self.id = id
        self.name = name
        self.description = description
    }
}

/// 【职责说明】：生物战斗动作条目（含一键命中掷骰式、伤害骰式、伤害类型及可选豁免 DC 与传奇标记）。
/// 【设计模式】：命令描述值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CreatureAction: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: String
    public let name: String
    public let attackExpression: String?
    public let damageExpression: String?
    public let damageType: CombatDamageType?
    public let saveAttributeKey: String?
    public let saveDC: Int?
    public let isLegendaryAction: Bool
    public let legendaryCost: Int
    public let summary: String

    public init(
        id: String = UUID().uuidString,
        name: String,
        attackExpression: String? = nil,
        damageExpression: String? = nil,
        damageType: CombatDamageType? = nil,
        saveAttributeKey: String? = nil,
        saveDC: Int? = nil,
        isLegendaryAction: Bool = false,
        legendaryCost: Int = 1,
        summary: String
    ) {
        self.id = id
        self.name = name
        self.attackExpression = attackExpression
        self.damageExpression = damageExpression
        self.damageType = damageType
        self.saveAttributeKey = saveAttributeKey
        self.saveDC = saveDC
        self.isLegendaryAction = isLegendaryAction
        self.legendaryCost = max(1, legendaryCost)
        self.summary = summary
    }
}

/// 【职责说明】：100% 原创生物/NPC 模板蓝图，可直接实例化为先攻战斗单位或战役 NPC 档案。
/// 【设计模式】：原型模式 (Prototype)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)。
public struct OriginalCreatureTemplate: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: String
    public let name: String
    public let epithet: String
    public let category: CreatureCategory
    public let sizeTier: CreatureSizeTier
    public let roleTag: CreatureRoleTag
    public let challengeRating: Double
    public let experienceValue: Int
    public let armorClass: Int
    public let maxHP: Int
    public let hitDiceExpression: String
    public let speedText: String
    public let initiativeBonus: Int
    public let strScore: Int
    public let dexScore: Int
    public let conScore: Int
    public let intScore: Int
    public let wisScore: Int
    public let chaScore: Int
    public let damageProfile: DamageAffinityProfile
    public let conditionImmunities: [String]
    public let senses: String
    public let languages: String
    public let legendaryTier: LegendaryResistanceTier
    public let traits: [CreatureTrait]
    public let actions: [CreatureAction]
    public let loreSummary: String
    public let tacticsNote: String
    public let emblem: ArcaneEmblem

    public init(
        id: String,
        name: String,
        epithet: String,
        category: CreatureCategory,
        sizeTier: CreatureSizeTier,
        roleTag: CreatureRoleTag,
        challengeRating: Double,
        experienceValue: Int,
        armorClass: Int,
        maxHP: Int,
        hitDiceExpression: String,
        speedText: String,
        initiativeBonus: Int,
        strScore: Int,
        dexScore: Int,
        conScore: Int,
        intScore: Int,
        wisScore: Int,
        chaScore: Int,
        damageProfile: DamageAffinityProfile = DamageAffinityProfile(),
        conditionImmunities: [String] = [],
        senses: String = "常视 60 尺",
        languages: String = "通用语",
        legendaryTier: LegendaryResistanceTier = .none,
        traits: [CreatureTrait] = [],
        actions: [CreatureAction] = [],
        loreSummary: String,
        tacticsNote: String,
        emblem: ArcaneEmblem? = nil
    ) {
        self.id = id
        self.name = name
        self.epithet = epithet
        self.category = category
        self.sizeTier = sizeTier
        self.roleTag = roleTag
        self.challengeRating = challengeRating
        self.experienceValue = experienceValue
        self.armorClass = armorClass
        self.maxHP = maxHP
        self.hitDiceExpression = hitDiceExpression
        self.speedText = speedText
        self.initiativeBonus = initiativeBonus
        self.strScore = strScore
        self.dexScore = dexScore
        self.conScore = conScore
        self.intScore = intScore
        self.wisScore = wisScore
        self.chaScore = chaScore
        self.damageProfile = damageProfile
        self.conditionImmunities = conditionImmunities
        self.senses = senses
        self.languages = languages
        self.legendaryTier = legendaryTier
        self.traits = traits
        self.actions = actions
        self.loreSummary = loreSummary
        self.tacticsNote = tacticsNote
        self.emblem = emblem ?? category.emblem
    }

    /// 格式化后的挑战等级显示文本（如 `"CR 1/4"`、`"CR 5"`）。
    public var formattedCR: String {
        if challengeRating < 1 {
            if abs(challengeRating - 0.25) < 0.01 { return "CR 1/4" }
            if abs(challengeRating - 0.5) < 0.01 { return "CR 1/2" }
            if abs(challengeRating - 0.125) < 0.01 { return "CR 1/8" }
        }
        return "CR \(Int(challengeRating))"
    }

    /// 简明六维属性面板文本。
    public var formattedAttributeLine: String {
        "力\(strScore) · 敏\(dexScore) · 体\(conScore) · 智\(intScore) · 感\(wisScore) · 魅\(chaScore)"
    }

    /// 【业务意图】：将生物模板直接置入指定先攻战斗遭遇，自动带入 AC、HP、先攻加值、抗性/免疫矩阵及传奇次数。
    public func makeCombatant(
        encounterId: UUID,
        instanceIndex: Int? = nil,
        side: CombatantSide = .enemy,
        linkedNPCId: UUID? = nil,
        isHidden: Bool = false
    ) -> CombatantEntry {
        let label = instanceIndex.map { "\(name) #\($0)" } ?? name
        return CombatantEntry(
            encounterId: encounterId,
            linkedNPCId: linkedNPCId,
            displayName: label,
            side: side,
            initiativeScore: 10 + initiativeBonus,
            tieBreakerBonus: initiativeBonus,
            currentHP: maxHP,
            maxHP: maxHP,
            temporaryHP: 0,
            armorClass: armorClass,
            conditions: [],
            isConcentrating: false,
            isHiddenFromPlayers: isHidden,
            hasActedThisRound: false,
            notes: "\(formattedCR) · \(roleTag.displayName)｜\(tacticsNote)",
            templateId: id,
            damageProfile: damageProfile,
            legendaryResistancesCurrent: legendaryTier.resistanceCount,
            legendaryResistancesMax: legendaryTier.resistanceCount,
            legendaryActionsCurrent: legendaryTier.legendaryActionPoints,
            legendaryActionsMax: legendaryTier.legendaryActionPoints
        )
    }

    /// 【业务意图】：将生物模板转化为持久化的战役 `NPC` 实体，供后续第 4 步战役设定集 Wiki 与当前战役名册共用。
    public func makeCampaignNPC(
        campaignId: UUID,
        disposition: NPCDisposition = .hostile,
        isRevealedToPlayers: Bool = false
    ) -> NPC {
        let actionNotes = actions.prefix(2).map(\.name).joined(separator: " / ")
        return NPC(
            campaignId: campaignId,
            name: name,
            titleOrRole: "\(epithet) · \(formattedCR)",
            speciesOrOrigin: "\(sizeTier.displayName) · \(category.displayName)",
            disposition: disposition,
            vitalStatus: .alive,
            appearanceSummary: loreSummary,
            voiceAndMannerisms: senses,
            publicGoals: tacticsNote,
            secretAgenda: "模板标识：\(id)；传奇分级：\(legendaryTier.displayName)",
            combatArmorClass: armorClass,
            combatMaxHP: maxHP,
            quickStatNotes: "\(formattedAttributeLine)｜先攻 \(initiativeBonus >= 0 ? "+\(initiativeBonus)" : "\(initiativeBonus)")｜主要动作：\(actionNotes)",
            tags: [category.displayName, roleTag.displayName, formattedCR],
            emblem: emblem,
            isRevealedToPlayers: isRevealedToPlayers,
            isSample: false
        )
    }
}
