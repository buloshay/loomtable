//
//  Character.swift
//  LoomTable
//
//  【职责说明】：定义「织局 LoomTable」的完整角色卡领域实体（Character），适配多种规则流派并支撑后续骰子/战斗/导出模块。
//  【设计模式】：富领域实体，与 `IRulesetStrategy` 协同完成属性修正值与阈值演算。
//  【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)。
//

import Foundation

/// 【职责说明】：表示一名冒险者角色（PC 或重要同伴），包含基础身份、生命防护、规则属性、资源池、技能、特性与人物传记。
/// 【设计模式】：富领域实体。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct Character: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    /// 归属战役 ID（允许为 nil，表示角色库中尚未分配战役的通用常备卡）
    public var campaignId: UUID?
    /// 角色姓名
    public var name: String
    /// 称号或外号（如 "钟楼守夜人"）
    public var epithet: String
    /// 操控该角色的玩家名（可选）
    public var playerName: String
    /// 是否为玩家角色（true=PC，false=重要同伴/预设卡）
    public var isPlayerCharacter: Bool
    /// 角色卡采用的规则流派
    public var rulesetKind: RulesetKind
    /// 血统 / 出身 / 籍贯（如 "雾港混血"、"星裔"）
    public var ancestryOrOrigin: String
    /// 职业原型 / 职阶（如 "织星学者"、"铁锚护卫"）
    public var archetypeOrClass: String
    /// 子职 / 专精流派
    public var subclassOrSpecialty: String
    /// 角色背景职业
    public var background: String
    /// 阵营或行事信条（如 "守序探索"）
    public var ethos: String
    /// 等级或位阶
    public var levelOrTier: Int
    /// 累计经验值
    public var experiencePoints: Int
    /// 动态规则属性列表
    public var attributes: [AttributeEntry]
    /// 最大生命值
    public var maxHP: Int
    /// 当前生命值
    public var currentHP: Int
    /// 临时护盾/临时生命值
    public var temporaryHP: Int
    /// 护甲等级 / 防御阈值
    public var armorOrDefense: Int
    /// 先攻调整值
    public var initiativeBonus: Int
    /// 移动速度（步/尺/格，由规则文本解释）
    public var speedOrMobility: Int
    /// 当前意志/理智值（用于调查或克苏鲁风格规则）
    public var willpowerCurrent: Int
    /// 最大意志/理智值
    public var willpowerMax: Int
    /// 职业资源池（法术位、星能、子弹等）
    public var resourcePools: [ResourcePool]
    /// 技能熟练列表
    public var skills: [SkillEntry]
    /// 特长、天赋与能力列表
    public var traits: [TraitEntry]
    /// 随身装备摘要
    public var equipmentSummary: String
    /// 人物传记背景
    public var backstory: String
    /// 性格特征
    public var personalityTraits: String
    /// 信念理想
    public var ideals: String
    /// 羁绊牵挂
    public var bonds: String
    /// 性格弱点
    public var flaws: String
    /// 角色卡星象纹章
    public var portraitSigil: ArcaneEmblem
    /// 角色专属点缀色
    public var accentHex: String
    /// 是否归档封存
    public var isArchived: Bool
    /// 是否为内置示例角色
    public var isSample: Bool
    /// 关联的原创职业模板 ID（用于升级曲线与特性表查询）
    public var archetypeTemplateId: String?
    /// 结构化豁免检定列表
    public var savingThrows: [SavingThrowEntry]
    /// 护甲、兵器、工具与语言熟练记录
    public var proficiencies: CharacterProficiencies
    /// 已选专长与天赋记录
    public var selectedFeats: [SelectedFeatRecord]
    /// 结构化行囊装备列表
    public var equipmentItems: [CharacterEquipmentEntry]
    /// 角色完整法术书与法术位
    public var spellbook: CharacterSpellbook
    /// 生命骰、死亡豁免与休息状态轮廓
    public var vitality: CharacterVitalityProfile
    /// 程序化纹章视觉配方
    public var heraldry: CharacterHeraldryConfig?
    /// 升级历史审计履历
    public var levelUpHistory: [LevelUpHistoryEntry]
    public let createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        campaignId: UUID? = nil,
        name: String,
        epithet: String = "",
        playerName: String = "",
        isPlayerCharacter: Bool = true,
        rulesetKind: RulesetKind = .classicFantasy,
        ancestryOrOrigin: String = "凡人",
        archetypeOrClass: String = "冒险者",
        subclassOrSpecialty: String = "",
        background: String = "",
        ethos: String = "自由探索",
        levelOrTier: Int = 1,
        experiencePoints: Int = 0,
        attributes: [AttributeEntry] = [],
        maxHP: Int = 12,
        currentHP: Int = 12,
        temporaryHP: Int = 0,
        armorOrDefense: Int = 12,
        initiativeBonus: Int = 1,
        speedOrMobility: Int = 30,
        willpowerCurrent: Int = 10,
        willpowerMax: Int = 10,
        resourcePools: [ResourcePool] = [],
        skills: [SkillEntry] = [],
        traits: [TraitEntry] = [],
        equipmentSummary: String = "",
        backstory: String = "",
        personalityTraits: String = "",
        ideals: String = "",
        bonds: String = "",
        flaws: String = "",
        portraitSigil: ArcaneEmblem = .ravenQuill,
        accentHex: String = "#C89B54",
        isArchived: Bool = false,
        isSample: Bool = false,
        archetypeTemplateId: String? = nil,
        savingThrows: [SavingThrowEntry] = [],
        proficiencies: CharacterProficiencies = CharacterProficiencies(),
        selectedFeats: [SelectedFeatRecord] = [],
        equipmentItems: [CharacterEquipmentEntry] = [],
        spellbook: CharacterSpellbook = CharacterSpellbook(),
        vitality: CharacterVitalityProfile = CharacterVitalityProfile(),
        heraldry: CharacterHeraldryConfig? = nil,
        levelUpHistory: [LevelUpHistoryEntry] = [],
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.campaignId = campaignId
        self.name = name
        self.epithet = epithet
        self.playerName = playerName
        self.isPlayerCharacter = isPlayerCharacter
        self.rulesetKind = rulesetKind
        self.ancestryOrOrigin = ancestryOrOrigin
        self.archetypeOrClass = archetypeOrClass
        self.subclassOrSpecialty = subclassOrSpecialty
        self.background = background
        self.ethos = ethos
        self.levelOrTier = max(1, levelOrTier)
        self.experiencePoints = max(0, experiencePoints)
        self.attributes = attributes
        let safeMaxHP = max(1, maxHP)
        self.maxHP = safeMaxHP
        self.currentHP = max(0, min(currentHP, safeMaxHP))
        self.temporaryHP = max(0, temporaryHP)
        self.armorOrDefense = max(0, armorOrDefense)
        self.initiativeBonus = initiativeBonus
        self.speedOrMobility = max(0, speedOrMobility)
        let safeMaxWill = max(0, willpowerMax)
        self.willpowerMax = safeMaxWill
        self.willpowerCurrent = max(0, min(willpowerCurrent, safeMaxWill))
        self.resourcePools = resourcePools
        self.skills = skills
        self.traits = traits
        self.equipmentSummary = equipmentSummary
        self.backstory = backstory
        self.personalityTraits = personalityTraits
        self.ideals = ideals
        self.bonds = bonds
        self.flaws = flaws
        self.portraitSigil = portraitSigil
        self.accentHex = accentHex
        self.isArchived = isArchived
        self.isSample = isSample
        self.archetypeTemplateId = archetypeTemplateId
        self.savingThrows = savingThrows
        self.proficiencies = proficiencies
        self.selectedFeats = selectedFeats
        self.equipmentItems = equipmentItems
        self.spellbook = spellbook
        self.vitality = vitality
        self.heraldry = heraldry
        self.levelUpHistory = levelUpHistory
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    /// 【业务意图】：计算当前生命值占最大生命值的归一化比例（0.0 ~ 1.0），用于生命条渲染与重伤判定。
    public var healthRatio: Double {
        guard maxHP > 0 else { return 0 }
        return min(1.0, max(0.0, Double(currentHP) / Double(maxHP)))
    }

    /// 【业务意图】：判断角色是否处于重伤（血量低于或等于 30%）或濒死状态。
    public var isCriticalCondition: Bool {
        healthRatio <= 0.30
    }

    /// 【业务意图】：判断角色是否已昏迷/倒下（当前生命归零）。
    public var isDowned: Bool {
        currentHP <= 0
    }

    /// 【业务意图】：解析最终用于矢量绘制的纹章配置；若尚未单独定制则由基础徽记与主色派生。
    public var resolvedHeraldry: CharacterHeraldryConfig {
        if let heraldry {
            return heraldry
        }
        return CharacterHeraldryConfig(
            coreEmblem: portraitSigil,
            shieldStyle: .astrolabeRing,
            pattern: .solidStarfield,
            primaryHex: accentHex,
            secondaryHex: "#1C2B47",
            mottoRibbon: epithet,
            constellationSeed: abs(name.hashValue) % 97 + 3
        )
    }

    /// 【业务意图】：计算角色当前携带所有结构化装备的总重量。
    public var totalCarriedWeight: Double {
        equipmentItems.reduce(0.0) { $0 + $1.totalWeight }
    }

    /// 【业务意图】：筛选当前处于穿戴或持握状态生效中的装备。
    public var equippedItems: [CharacterEquipmentEntry] {
        equipmentItems.filter(\.isEquipped)
    }

    /// 【业务意图】：安全调整角色当前生命值，返回更新后的新副本（不直接突变原值）。
    /// - Parameter delta: 生命变化量（正数为治疗，负数为受伤）。
    /// - Returns: 生命值钳制在 `[0, maxHP]` 后的新 `Character` 实例。
    public func adjustingHP(by delta: Int) -> Character {
        var copy = self
        copy.currentHP = max(0, min(maxHP, currentHP + delta))
        copy.updatedAt = Date()
        return copy
    }

    /// 【业务意图】：根据属性键查询对应属性条目。
    public func attribute(forKey key: String) -> AttributeEntry? {
        attributes.first { $0.key.caseInsensitiveCompare(key) == .orderedSame }
    }
}
