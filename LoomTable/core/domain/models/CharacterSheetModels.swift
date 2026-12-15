//
//  CharacterSheetModels.swift
//  LoomTable
//
//  【职责说明】：定义角色卡构建工作台所需的全套结构化值对象（豁免、熟练、专长、装备、法术书、生命骰与死亡豁免、程序化纹章配置、升级历史与体检条目）。
//  【设计模式】：领域驱动设计值对象 (Value Object) 与组合配置模式。
//  【设计原则】：遵循单一职责原则 (SRP)、接口隔离原则 (ISP) 与 Swift 6 严格并发安全（全量 Sendable/Codable/Hashable）。
//

import Foundation

// MARK: - 1. 豁免与熟练体系

/// 【职责说明】：描述角色的单条属性豁免检定配置（如力量豁免、感知豁免等）。
/// 【设计模式】：不可变值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SavingThrowEntry: Codable, Sendable, Equatable, Hashable, Identifiable {
    public let id: UUID
    /// 对应属性键（如 "STR"、"DEX"、"CON"、"INT"、"WIS"、"CHA"）
    public var attributeKey: String
    /// 面向界面的豁免中文标签（如 "力量豁免"）
    public var label: String
    /// 是否具备该项豁免熟练
    public var isProficient: Bool
    /// 源自专长、光环或装备的额外豁免加值
    public var bonusModifier: Int

    public init(
        id: UUID = UUID(),
        attributeKey: String,
        label: String,
        isProficient: Bool = false,
        bonusModifier: Int = 0
    ) {
        self.id = id
        self.attributeKey = attributeKey
        self.label = label
        self.isProficient = isProficient
        self.bonusModifier = bonusModifier
    }
}

/// 【职责说明】：记录角色除技能外的护甲、兵器、仪具工具、通行语言与被动感知微调。
/// 【设计模式】：值对象聚合。
/// 【设计原则】：遵循单一职责原则 (SRP) 与接口隔离原则 (ISP)。
public struct CharacterProficiencies: Codable, Sendable, Equatable, Hashable {
    /// 护甲熟练（如 "轻甲"、"中甲"、"重甲"、"盾牌"）
    public var armorProficiencies: [String]
    /// 武器熟练（如 "简易兵器"、"军用长兵"、"手弩"）
    public var weaponProficiencies: [String]
    /// 仪具与技艺工具熟练（如 "星盘观测组"、"万能铜丝组"）
    public var toolProficiencies: [String]
    /// 掌握语言列表（如 "通用语"、"古星象文"）
    public var languages: [String]
    /// 专长或特性提供的额外被动察觉修正值
    public var passivePerceptionBonus: Int
    /// 专长或特性提供的额外被动洞察修正值
    public var passiveInsightBonus: Int

    public init(
        armorProficiencies: [String] = [],
        weaponProficiencies: [String] = [],
        toolProficiencies: [String] = [],
        languages: [String] = ["通用语"],
        passivePerceptionBonus: Int = 0,
        passiveInsightBonus: Int = 0
    ) {
        self.armorProficiencies = armorProficiencies
        self.weaponProficiencies = weaponProficiencies
        self.toolProficiencies = toolProficiencies
        self.languages = languages
        self.passivePerceptionBonus = passivePerceptionBonus
        self.passiveInsightBonus = passiveInsightBonus
    }
}

// MARK: - 2. 专长与天赋记录

/// 【职责说明】：记录角色已习得的专长/天赋条目及其产生的半专长属性加值与规则效果。
/// 【设计模式】：值对象快照。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SelectedFeatRecord: Codable, Sendable, Equatable, Hashable, Identifiable {
    public let id: UUID
    /// 对应 `FeatCatalog` 的唯一标识键（如 "feat.starlight_focus"）
    public var featId: String
    /// 专长名称
    public var title: String
    /// 所属分类展示名
    public var categoryLabel: String
    /// 获取该专长时的角色等级
    public var acquiredAtLevel: Int
    /// 机械规则摘要说明
    public var summary: String
    /// 专长提供的属性提升（键为属性短键，值为增量）
    public var grantedAttributeBonuses: [String: Int]
    /// 专长提供的额外生命上限（每级附加或固定）
    public var hpPerLevelBonus: Int
    /// 专长提供的额外护甲加值
    public var flatArmorBonus: Int
    /// 专长提供的额外先攻加值
    public var flatInitiativeBonus: Int
    /// 专长提供的额外移动力加值
    public var flatSpeedBonus: Int
    /// 专长提供的额外被动察觉加值
    public var passivePerceptionBonus: Int

    public init(
        id: UUID = UUID(),
        featId: String,
        title: String,
        categoryLabel: String = "通用专长",
        acquiredAtLevel: Int = 1,
        summary: String,
        grantedAttributeBonuses: [String: Int] = [:],
        hpPerLevelBonus: Int = 0,
        flatArmorBonus: Int = 0,
        flatInitiativeBonus: Int = 0,
        flatSpeedBonus: Int = 0,
        passivePerceptionBonus: Int = 0
    ) {
        self.id = id
        self.featId = featId
        self.title = title
        self.categoryLabel = categoryLabel
        self.acquiredAtLevel = max(1, acquiredAtLevel)
        self.summary = summary
        self.grantedAttributeBonuses = grantedAttributeBonuses
        self.hpPerLevelBonus = hpPerLevelBonus
        self.flatArmorBonus = flatArmorBonus
        self.flatInitiativeBonus = flatInitiativeBonus
        self.flatSpeedBonus = flatSpeedBonus
        self.passivePerceptionBonus = passivePerceptionBonus
    }
}

// MARK: - 3. 结构化行囊装备条目

/// 【职责说明】：装备在角色身上的功能槽位分类。
/// 【设计模式】：强类型分类枚举。
/// 【设计原则】：遵循开闭原则 (OCP)。
public enum EquipmentSlotKind: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case weapon
    case armor
    case shield
    case tool
    case arcaneFocus
    case adventuringGear
    case consumable

    public var id: String { rawValue }

    /// 面向界面的中文槽位分类名称。
    public var displayName: String {
        switch self {
        case .weapon: return "兵器"
        case .armor: return "护甲"
        case .shield: return "盾牌"
        case .tool: return "仪具"
        case .arcaneFocus: return "奥术法器"
        case .adventuringGear: return "冒险杂物"
        case .consumable: return "消耗品"
        }
    }

    /// 对应的 `ItemCategory` 语义映射，便于与战役物品台账互转。
    public var mappedItemCategory: ItemCategory {
        switch self {
        case .weapon: return .weapon
        case .armor, .shield: return .armor
        case .tool: return .toolKit
        case .arcaneFocus: return .arcaneRelic
        case .adventuringGear: return .treasure
        case .consumable: return .consumable
        }
    }
}

/// 【职责说明】：护甲轻重层级，决定敏捷加值是否封顶与基础防御公式。
/// 【设计模式】：策略参数枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum ArmorWeightClass: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case none
    case light
    case medium
    case heavy
    case shield

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .none: return "无甲"
        case .light: return "轻甲"
        case .medium: return "中甲"
        case .heavy: return "重甲"
        case .shield: return "盾牌"
        }
    }
}

/// 【职责说明】：角色卡行囊内的单件结构化装备，支撑负重统计、穿戴切换与攻防自动推演。
/// 【设计模式】：富值对象，供 `CharacterCombatCalculator` 直接演算攻击表达式与 AC。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CharacterEquipmentEntry: Codable, Sendable, Equatable, Hashable, Identifiable {
    public let id: UUID
    /// 对应 `EquipmentCatalog` 的目录 ID（自订装备可为 nil）
    public var catalogId: String?
    /// 装备名称
    public var name: String
    /// 槽位类别
    public var slotKind: EquipmentSlotKind
    /// 稀有度
    public var rarity: ItemRarity
    /// 单件重量（磅/格单位）
    public var unitWeight: Double
    /// 持有数量
    public var quantity: Int
    /// 是否当前已穿戴/持握（true=生效攻防，false=收纳入背包）
    public var isEquipped: Bool
    /// 攻击属性键（如 "STR"、"DEX"、"INT"）
    public var attackAttributeKey: String?
    /// 是否具有灵巧特性（自动取力量与敏捷较高者）
    public var isFinesse: Bool
    /// 是否为远程投射武器
    public var isRanged: Bool
    /// 武器伤害骰表达式（如 "1d8"、"2d6"）
    public var damageDice: String?
    /// 伤害类型描述（如 "挥砍"、"穿刺"、"钝击"、"星辉"）
    public var damageType: String?
    /// 魔法或精良武器额外命中/伤害加值
    public var magicAttackBonus: Int
    /// 护甲重度分级
    public var armorClassKind: ArmorWeightClass
    /// 护甲基础防御值（如皮甲 11、链甲 16）
    public var baseArmorClass: Int?
    /// 敏捷加值上限（nil 表示不封顶；2 表示中甲上限；0 表示重甲不计敏捷）
    public var maxDexterityBonus: Int?
    /// 盾牌或护身饰物提供的额外防御加值
    public var shieldArmorBonus: Int
    /// 重甲所需的最低力量门槛（未达标时提示移速减损）
    public var minimumStrengthRequired: Int
    /// 穿戴是否导致潜行检定劣势
    public var imposesStealthDisadvantage: Bool
    /// 标价说明（如 "25 金星币"）
    public var valueText: String
    /// 词条标签（如 ["灵巧", "轻型", "可投掷"]）
    public var properties: [String]
    /// 装备说明或附魔备注
    public var notes: String

    public init(
        id: UUID = UUID(),
        catalogId: String? = nil,
        name: String,
        slotKind: EquipmentSlotKind,
        rarity: ItemRarity = .common,
        unitWeight: Double = 1.0,
        quantity: Int = 1,
        isEquipped: Bool = false,
        attackAttributeKey: String? = nil,
        isFinesse: Bool = false,
        isRanged: Bool = false,
        damageDice: String? = nil,
        damageType: String? = nil,
        magicAttackBonus: Int = 0,
        armorClassKind: ArmorWeightClass = .none,
        baseArmorClass: Int? = nil,
        maxDexterityBonus: Int? = nil,
        shieldArmorBonus: Int = 0,
        minimumStrengthRequired: Int = 0,
        imposesStealthDisadvantage: Bool = false,
        valueText: String = "",
        properties: [String] = [],
        notes: String = ""
    ) {
        self.id = id
        self.catalogId = catalogId
        self.name = name
        self.slotKind = slotKind
        self.rarity = rarity
        self.unitWeight = max(0, unitWeight)
        self.quantity = max(1, quantity)
        self.isEquipped = isEquipped
        self.attackAttributeKey = attackAttributeKey
        self.isFinesse = isFinesse
        self.isRanged = isRanged
        self.damageDice = damageDice
        self.damageType = damageType
        self.magicAttackBonus = magicAttackBonus
        self.armorClassKind = armorClassKind
        self.baseArmorClass = baseArmorClass
        self.maxDexterityBonus = maxDexterityBonus
        self.shieldArmorBonus = shieldArmorBonus
        self.minimumStrengthRequired = max(0, minimumStrengthRequired)
        self.imposesStealthDisadvantage = imposesStealthDisadvantage
        self.valueText = valueText
        self.properties = properties
        self.notes = notes
    }

    /// 【业务意图】：计算该条目所有堆叠数量的总重量。
    public var totalWeight: Double {
        unitWeight * Double(max(0, quantity))
    }
}

// MARK: - 4. 法术书与施法位体系

/// 【职责说明】：原创法术学派分类，涵盖八大奥术与自然仪轨分支。
/// 【设计模式】：强类型分类枚举。
/// 【设计原则】：遵循开闭原则 (OCP)。
public enum SpellSchool: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case evocation
    case astromancy
    case abjuration
    case illusion
    case conjuration
    case transmutation
    case spiritcraft
    case enchantment

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .evocation: return "塑能"
        case .astromancy: return "星占"
        case .abjuration: return "防护"
        case .illusion: return "幻象"
        case .conjuration: return "咒法"
        case .transmutation: return "变化"
        case .spiritcraft: return "通灵"
        case .enchantment: return "惑控"
        }
    }

    /// 用于卡片徽章渲染的语义色值十六进制编码。
    public var accentHex: String {
        switch self {
        case .evocation: return "#DF7435"
        case .astromancy: return "#E5C17B"
        case .abjuration: return "#3D8B74"
        case .illusion: return "#9BA9C4"
        case .conjuration: return "#5B6EE1"
        case .transmutation: return "#C89B54"
        case .spiritcraft: return "#B54434"
        case .enchantment: return "#D95F4D"
        }
    }
}

/// 【职责说明】：表示单个法术环阶（1~9 环）的法术位容量与当前剩余数量。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SpellSlotPool: Codable, Sendable, Equatable, Hashable, Identifiable {
    public var id: Int { circle }
    /// 法术环阶（1 ~ 9）
    public var circle: Int
    /// 当前剩余可用槽位数
    public var currentSlots: Int
    /// 该环阶最大槽位数
    public var maxSlots: Int

    public init(circle: Int, currentSlots: Int, maxSlots: Int) {
        let safeCircle = max(1, min(9, circle))
        let safeMax = max(0, maxSlots)
        self.circle = safeCircle
        self.maxSlots = safeMax
        self.currentSlots = max(0, min(currentSlots, safeMax))
    }

    /// 环阶中文展示名（如 "一环"、"三环"）。
    public var circleTitle: String {
        let labels = ["", "一环", "二环", "三环", "四环", "五环", "六环", "七环", "八环", "九环"]
        return (1...9).contains(circle) ? labels[circle] : "\(circle)环"
    }
}

/// 【职责说明】：角色法术书内的单个法术记录，支持准备态切换、升阶表达式生成与专注标记。
/// 【设计模式】：富值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CharacterSpellEntry: Codable, Sendable, Equatable, Hashable, Identifiable {
    public let id: UUID
    /// 对应 `SpellCatalog` 的唯一标识（如 "spell.star_bolt"）
    public var spellId: String
    /// 法术名称
    public var name: String
    /// 环阶（0=戏法，1~9=环阶法术）
    public var circle: Int
    /// 学派
    public var school: SpellSchool
    /// 是否已在今日准备就绪（戏法或常驻誓言法术视为恒常就绪）
    public var isPrepared: Bool
    /// 是否属于恒常备忘/职业誓言常驻法术（不占用常规准备上限）
    public var isAlwaysPrepared: Bool
    /// 是否支持以仪式施法（不耗法术位）
    public var isRitual: Bool
    /// 是否需要维持专注
    public var requiresConcentration: Bool
    /// 施法时间（如 "1 动作"、"1 附赠动作"、"1 分钟"）
    public var castingTime: String
    /// 施法距离（如 "60 尺"、"自身"、"触及"）
    public var rangeText: String
    /// 施法成分（如 "言语、姿势、星砂"）
    public var componentsText: String
    /// 持续时间（如 "立即"、"专注，至多 1 分钟"）
    public var durationText: String
    /// 基础伤害或治疗骰表达式（如 "2d8"、"3d6"）
    public var baseDiceExpression: String?
    /// 效果属性标签（如 "光耀伤害"、"生命恢复"、"力场"）
    public var effectTag: String
    /// 完整法术效果文本
    public var summary: String
    /// 升阶施法规则描述（空字符串表示无特殊升阶变化）
    public var upcastRuleText: String
    /// 每升高一环额外增加的骰子面数与颗数（如 "1d6"、"1d8"）
    public var upcastDicePerCircle: String?

    public init(
        id: UUID = UUID(),
        spellId: String,
        name: String,
        circle: Int,
        school: SpellSchool,
        isPrepared: Bool = true,
        isAlwaysPrepared: Bool = false,
        isRitual: Bool = false,
        requiresConcentration: Bool = false,
        castingTime: String = "1 动作",
        rangeText: String = "60 尺",
        componentsText: String = "言语、姿势",
        durationText: String = "立即",
        baseDiceExpression: String? = nil,
        effectTag: String = "奥术效应",
        summary: String,
        upcastRuleText: String = "",
        upcastDicePerCircle: String? = nil
    ) {
        self.id = id
        self.spellId = spellId
        self.name = name
        self.circle = max(0, min(9, circle))
        self.school = school
        self.isPrepared = isPrepared || circle == 0 || isAlwaysPrepared
        self.isAlwaysPrepared = isAlwaysPrepared
        self.isRitual = isRitual
        self.requiresConcentration = requiresConcentration
        self.castingTime = castingTime
        self.rangeText = rangeText
        self.componentsText = componentsText
        self.durationText = durationText
        self.baseDiceExpression = baseDiceExpression
        self.effectTag = effectTag
        self.summary = summary
        self.upcastRuleText = upcastRuleText
        self.upcastDicePerCircle = upcastDicePerCircle
    }

    /// 【业务意图】：根据实际施放环阶计算升阶后的最终骰子表达式（供详情页展示与 Step 3 骰子引擎调用）。
    /// - Parameter castCircle: 实际消耗的法术位环阶。
    /// - Returns: 合并升阶增量后的可读骰子公式，如 `"3d6 + 2d6"`。
    public func resolvedDiceExpression(atCircle castCircle: Int) -> String? {
        guard let base = baseDiceExpression, !base.isEmpty else { return nil }
        let extraCircles = max(0, castCircle - max(1, circle))
        guard extraCircles > 0, let perCircle = upcastDicePerCircle, !perCircle.isEmpty else {
            return base
        }
        return Self.combineDiceExpression(base: base, perCircle: perCircle, extraCircles: extraCircles)
    }

    private static func combineDiceExpression(base: String, perCircle: String, extraCircles: Int) -> String {
        let baseParts = base.lowercased().split(separator: "d")
        let addParts = perCircle.lowercased().split(separator: "d")
        if baseParts.count == 2,
           addParts.count == 2,
           let baseCount = Int(baseParts[0]),
           let addCount = Int(addParts[0]),
           baseParts[1] == addParts[1] {
            return "\(baseCount + addCount * extraCircles)d\(baseParts[1])"
        }
        return "\(base) + \(extraCircles)×(\(perCircle))"
    }
}

/// 【职责说明】：角色完整法术书聚合结构，封装施法属性、法术位池、已知法术与当前专注状态。
/// 【设计模式】：值对象聚合。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CharacterSpellbook: Codable, Sendable, Equatable, Hashable {
    /// 施法关键属性键（如 "INT"、"WIS"、"CHA"，nil 表示非施法职业）
    public var castingAttributeKey: String?
    /// 施法机制类型标签（如 "全施法"、"半施法"、"短休契约"）
    public var castingStyleLabel: String
    /// 是否在短休时恢复法术位（例如渊誓契约师）
    public var recoversSlotsOnShortRest: Bool
    /// 1~9 环法术位池
    public var slotPools: [SpellSlotPool]
    /// 角色已收录或习得的法术列表
    public var knownSpells: [CharacterSpellEntry]
    /// 当前正在维持专注的法术 UUID（nil 表示未专注）
    public var activeConcentrationSpellId: UUID?

    public init(
        castingAttributeKey: String? = nil,
        castingStyleLabel: String = "无施法传承",
        recoversSlotsOnShortRest: Bool = false,
        slotPools: [SpellSlotPool] = [],
        knownSpells: [CharacterSpellEntry] = [],
        activeConcentrationSpellId: UUID? = nil
    ) {
        self.castingAttributeKey = castingAttributeKey
        self.castingStyleLabel = castingStyleLabel
        self.recoversSlotsOnShortRest = recoversSlotsOnShortRest
        self.slotPools = slotPools
        self.knownSpells = knownSpells
        self.activeConcentrationSpellId = activeConcentrationSpellId
    }

    /// 统计占用常规准备名额的已准备法术数（排除戏法与常驻法术）。
    public var countedPreparedSpells: Int {
        knownSpells.filter { $0.circle > 0 && $0.isPrepared && !$0.isAlwaysPrepared }.count
    }

    /// 当前正在专注的法术条目（如有）。
    public var activeConcentrationSpell: CharacterSpellEntry? {
        guard let activeId = activeConcentrationSpellId else { return nil }
        return knownSpells.first { $0.id == activeId }
    }
}

// MARK: - 5. 生命骰、死亡豁免与状态轮廓

/// 【职责说明】：维护角色的生命骰余额、死亡豁免计数、力竭阶数与最近休息记录。
/// 【设计模式】：不可变值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CharacterVitalityProfile: Codable, Sendable, Equatable, Hashable {
    /// 职业生命骰面数（d6 / d8 / d10 / d12）
    public var hitDieKind: DieKind
    /// 本轮周期已消耗的生命骰颗数（剩余 = levelOrTier - hitDiceSpent）
    public var hitDiceSpent: Int
    /// 死亡豁免成功次数（0 ~ 3）
    public var deathSaveSuccesses: Int
    /// 死亡豁免失败次数（0 ~ 3）
    public var deathSaveFailures: Int
    /// 当前力竭阶数（0 ~ 6）
    public var exhaustionLevel: Int
    /// 最近一次短休/长休摘要描述
    public var lastRestSummary: String

    public init(
        hitDieKind: DieKind = .d8,
        hitDiceSpent: Int = 0,
        deathSaveSuccesses: Int = 0,
        deathSaveFailures: Int = 0,
        exhaustionLevel: Int = 0,
        lastRestSummary: String = ""
    ) {
        self.hitDieKind = hitDieKind
        self.hitDiceSpent = max(0, hitDiceSpent)
        self.deathSaveSuccesses = max(0, min(3, deathSaveSuccesses))
        self.deathSaveFailures = max(0, min(3, deathSaveFailures))
        self.exhaustionLevel = max(0, min(6, exhaustionLevel))
        self.lastRestSummary = lastRestSummary
    }

    /// 计算当前仍可投入短休回血的生命骰颗数。
    public func remainingHitDice(forLevel level: Int) -> Int {
        max(0, max(1, level) - hitDiceSpent)
    }
}

// MARK: - 6. 程序化纹章工坊配置

/// 【职责说明】：程序化纹章外框盾形几何风格。
/// 【设计模式】：策略枚举。
/// 【设计原则】：遵循开闭原则 (OCP)。
public enum HeraldryShieldStyle: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case heater
    case astrolabeRing
    case kite
    case diamondSeal
    case laurelCrest
    case octagonTower

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .heater: return "古典熨斗盾"
        case .astrolabeRing: return "星盘圆环"
        case .kite: return "长风鸢盾"
        case .diamondSeal: return "棱晶印章"
        case .laurelCrest: return "月桂冠框"
        case .octagonTower: return "八角星堡"
        }
    }
}

/// 【职责说明】：程序化纹章盾面内部几何底纹划分模式。
/// 【设计模式】：策略枚举。
/// 【设计原则】：遵循开闭原则 (OCP)。
public enum HeraldryPattern: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case solidStarfield
    case perPaleSplit
    case perChevron
    case quartered
    case diagonalBend
    case concentricRings

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .solidStarfield: return "纯色星幕"
        case .perPaleSplit: return "中分双色"
        case .perChevron: return "山字人纹"
        case .quartered: return "四分纹格"
        case .diagonalBend: return "斜绶带"
        case .concentricRings: return "同心星轨"
        }
    }
}

/// 【职责说明】：角色的程序化纹章完整视觉配方，由 `ProceduralHeraldryCanvas` 实时矢量绘制。
/// 【设计模式】：不可变配置值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CharacterHeraldryConfig: Codable, Sendable, Equatable, Hashable {
    public var coreEmblem: ArcaneEmblem
    public var shieldStyle: HeraldryShieldStyle
    public var pattern: HeraldryPattern
    public var primaryHex: String
    public var secondaryHex: String
    public var mottoRibbon: String
    public var constellationSeed: Int

    public init(
        coreEmblem: ArcaneEmblem = .ravenQuill,
        shieldStyle: HeraldryShieldStyle = .astrolabeRing,
        pattern: HeraldryPattern = .solidStarfield,
        primaryHex: String = "#C89B54",
        secondaryHex: String = "#1C2B47",
        mottoRibbon: String = "",
        constellationSeed: Int = 7
    ) {
        self.coreEmblem = coreEmblem
        self.shieldStyle = shieldStyle
        self.pattern = pattern
        self.primaryHex = primaryHex
        self.secondaryHex = secondaryHex
        self.mottoRibbon = mottoRibbon
        self.constellationSeed = constellationSeed
    }
}

// MARK: - 7. 升级履历与工作台体检

/// 【职责说明】：记录角色每一次等级提升时获得的 HP 增量、解锁特性与选择分支。
/// 【设计模式】：审计日志值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct LevelUpHistoryEntry: Codable, Sendable, Equatable, Hashable, Identifiable {
    public let id: UUID
    public var newLevel: Int
    public var hpGained: Int
    public var hpMethodSummary: String
    public var unlockedFeatures: [String]
    public var chosenASIOrFeat: String
    public var note: String
    public var timestamp: Date

    public init(
        id: UUID = UUID(),
        newLevel: Int,
        hpGained: Int,
        hpMethodSummary: String,
        unlockedFeatures: [String] = [],
        chosenASIOrFeat: String = "",
        note: String = "",
        timestamp: Date = Date()
    ) {
        self.id = id
        self.newLevel = max(2, newLevel)
        self.hpGained = max(1, hpGained)
        self.hpMethodSummary = hpMethodSummary
        self.unlockedFeatures = unlockedFeatures
        self.chosenASIOrFeat = chosenASIOrFeat
        self.note = note
        self.timestamp = timestamp
    }
}

/// 【职责说明】：角色卡构建工作台第 8 步「体检与入档」单条核查项结果。
/// 【设计模式】：检验视图值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CharacterBuilderAuditItem: Identifiable, Sendable, Equatable {
    public enum Severity: String, Sendable {
        case passed
        case advisory
        case blocking
    }

    public let id: String
    public let title: String
    public let detail: String
    public let severity: Severity
    public let targetStepIndex: Int

    public init(
        id: String,
        title: String,
        detail: String,
        severity: Severity,
        targetStepIndex: Int
    ) {
        self.id = id
        self.title = title
        self.detail = detail
        self.severity = severity
        self.targetStepIndex = targetStepIndex
    }
}
