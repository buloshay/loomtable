//
//  ArchetypeCatalogModels.swift
//  LoomTable
//
//  【职责说明】：定义「织局 LoomTable」原创职业成长蓝图、1~20 级升级表、子职分支、职业专属资源与起手装备法术契约。
//  【设计模式】：原型模式 (Prototype) + 规格数据对象。
//  【设计原则】：遵循单一职责原则 (SRP)、开闭原则 (OCP) 与 100% 原创版权红线。
//

import Foundation

/// 【职责说明】：标识职业的施法位成长序列类别。
/// 【设计模式】：策略配置枚举。
/// 【设计原则】：遵循开闭原则 (OCP)。
public enum SpellcastingProgressionKind: String, CaseIterable, Codable, Sendable, Hashable {
    /// 非施法武艺/技巧职阶
    case none
    /// 全施法职阶（1 级起具备施法位，最高 9 环）
    case full
    /// 半施法职阶（2 级起唤醒施法位，最高 5 环）
    case half
    /// 契约短休施法（少量高阶位，短休即可恢复）
    case pact

    public var displayName: String {
        switch self {
        case .none: return "非施法传承"
        case .full: return "全环阶施法"
        case .half: return "半环阶战法"
        case .pact: return "短休契约施法"
        }
    }
}

/// 【职责说明】：描述职业在特定等级获得的特性说明，用于成长曲线与升级结算。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct LevelProgressionRow: Identifiable, Sendable, Equatable, Hashable {
    public var id: Int { level }
    /// 角色等级（1 ~ 20）
    public let level: Int
    /// 该级熟练加值参考
    public let proficiencyBonus: Int
    /// 本级解锁的核心特性列表（标题与规则说明）
    public let features: [TraitEntry]
    /// 本级是否触发属性值提升或专长选择（ASI / Feat）
    public let grantsAbilityScoreOrFeat: Bool
    /// 本级是否解锁子职抉择点
    public let unlocksSubclassSelection: Bool
    /// 本级职业专属资源最大容量（若无专属资源则为 0）
    public let classResourceMax: Int
    /// 本级各环阶法术位上限数组（索引 0=1环 ... 索引 8=9环，空数组表示无施法位）
    public let spellSlotsByCircle: [Int]

    public init(
        level: Int,
        proficiencyBonus: Int,
        features: [TraitEntry],
        grantsAbilityScoreOrFeat: Bool = false,
        unlocksSubclassSelection: Bool = false,
        classResourceMax: Int = 0,
        spellSlotsByCircle: [Int] = []
    ) {
        self.level = level
        self.proficiencyBonus = proficiencyBonus
        self.features = features
        self.grantsAbilityScoreOrFeat = grantsAbilityScoreOrFeat
        self.unlocksSubclassSelection = unlocksSubclassSelection
        self.classResourceMax = classResourceMax
        self.spellSlotsByCircle = spellSlotsByCircle
    }
}

/// 【职责说明】：描述职业专属资源的命名、恢复节律与战术定位。
/// 【设计模式】：配置值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ClassResourceDefinition: Sendable, Equatable, Hashable {
    public let name: String
    public let recoveryCadence: String
    public let summary: String

    public init(name: String, recoveryCadence: String, summary: String) {
        self.name = name
        self.recoveryCadence = recoveryCadence
        self.summary = summary
    }
}

/// 【职责说明】：描述子职分支在不同等级授予的专精特性。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SubclassFeatureMilestone: Sendable, Equatable, Hashable {
    public let unlockLevel: Int
    public let feature: TraitEntry

    public init(unlockLevel: Int, feature: TraitEntry) {
        self.unlockLevel = unlockLevel
        self.feature = feature
    }
}

/// 【职责说明】：描述职业可选的原创子职流派。
/// 【设计模式】：策略配置值对象。
/// 【设计原则】：遵循开闭原则 (OCP)。
public struct SubclassOption: Identifiable, Sendable, Equatable, Hashable {
    public let id: String
    public let title: String
    public let tagline: String
    public let milestones: [SubclassFeatureMilestone]

    public init(
        id: String,
        title: String,
        tagline: String,
        milestones: [SubclassFeatureMilestone]
    ) {
        self.id = id
        self.title = title
        self.tagline = tagline
        self.milestones = milestones
    }
}

/// 【职责说明】：一套完整的 100% 原创职业成长蓝图，包含属性倾向、生命骰、熟练项、起手包、子职与 1~20 级全表。
/// 【设计模式】：原型模式 (Prototype) + 注册表条目。
/// 【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)。
public struct ArchetypeClassBlueprint: Identifiable, Sendable, Equatable {
    public let id: String
    public let title: String
    public let englishSubtitle: String
    public let tagline: String
    public let preferredRuleset: RulesetKind
    public let ancestrySuggestion: String
    public let hitDie: DieKind
    public let baseHPAtLevel1: Int
    public let baseDefenseAtLevel1: Int
    public let defaultInitiativeBonus: Int
    public let baseSpeed: Int
    public let sigil: ArcaneEmblem
    public let accentHex: String
    public let shieldStyle: HeraldryShieldStyle
    public let primaryAttributeKeys: Set<String>
    public let savingThrowKeys: Set<String>
    public let armorProficiencies: [String]
    public let weaponProficiencies: [String]
    public let toolProficiencies: [String]
    public let languages: [String]
    /// 可选熟练技能推荐清单与 1 级配额
    public let recommendedSkillNames: [String]
    public let skillChoiceQuota: Int
    /// 职业专属资源定义（如怒气、星矩法印、灵感等）
    public let classResource: ClassResourceDefinition
    /// 施法成长序列类型与施法关键属性
    public let spellcastingKind: SpellcastingProgressionKind
    public let castingAttributeKey: String?
    /// 起手装备目录 ID 列表（必须全部命中 `EquipmentCatalog`）
    public let starterEquipmentIds: [String]
    /// 起手摘要文本（用于兼容显示）
    public let starterEquipmentSummary: String
    /// 起手法术目录 ID 列表（若为施法职阶，必须全部命中 `SpellCatalog`）
    public let starterSpellIds: [String]
    /// 子职通常解锁等级（如 2 级或 3 级）
    public let subclassUnlockLevel: Int
    /// 3 个原创子职流派
    public let subclasses: [SubclassOption]
    /// 完整 1~20 级成长序列
    public let progressionTable: [LevelProgressionRow]

    public init(
        id: String,
        title: String,
        englishSubtitle: String,
        tagline: String,
        preferredRuleset: RulesetKind,
        ancestrySuggestion: String,
        hitDie: DieKind,
        baseHPAtLevel1: Int,
        baseDefenseAtLevel1: Int,
        defaultInitiativeBonus: Int,
        baseSpeed: Int,
        sigil: ArcaneEmblem,
        accentHex: String,
        shieldStyle: HeraldryShieldStyle,
        primaryAttributeKeys: Set<String>,
        savingThrowKeys: Set<String>,
        armorProficiencies: [String],
        weaponProficiencies: [String],
        toolProficiencies: [String],
        languages: [String],
        recommendedSkillNames: [String],
        skillChoiceQuota: Int,
        classResource: ClassResourceDefinition,
        spellcastingKind: SpellcastingProgressionKind,
        castingAttributeKey: String?,
        starterEquipmentIds: [String],
        starterEquipmentSummary: String,
        starterSpellIds: [String],
        subclassUnlockLevel: Int,
        subclasses: [SubclassOption],
        progressionTable: [LevelProgressionRow]
    ) {
        self.id = id
        self.title = title
        self.englishSubtitle = englishSubtitle
        self.tagline = tagline
        self.preferredRuleset = preferredRuleset
        self.ancestrySuggestion = ancestrySuggestion
        self.hitDie = hitDie
        self.baseHPAtLevel1 = baseHPAtLevel1
        self.baseDefenseAtLevel1 = baseDefenseAtLevel1
        self.defaultInitiativeBonus = defaultInitiativeBonus
        self.baseSpeed = baseSpeed
        self.sigil = sigil
        self.accentHex = accentHex
        self.shieldStyle = shieldStyle
        self.primaryAttributeKeys = primaryAttributeKeys
        self.savingThrowKeys = savingThrowKeys
        self.armorProficiencies = armorProficiencies
        self.weaponProficiencies = weaponProficiencies
        self.toolProficiencies = toolProficiencies
        self.languages = languages
        self.recommendedSkillNames = recommendedSkillNames
        self.skillChoiceQuota = skillChoiceQuota
        self.classResource = classResource
        self.spellcastingKind = spellcastingKind
        self.castingAttributeKey = castingAttributeKey
        self.starterEquipmentIds = starterEquipmentIds
        self.starterEquipmentSummary = starterEquipmentSummary
        self.starterSpellIds = starterSpellIds
        self.subclassUnlockLevel = subclassUnlockLevel
        self.subclasses = subclasses
        self.progressionTable = progressionTable
    }

    /// 【业务意图】：查询指定等级的成长行（自动钳制在 1...20 范围内）。
    public func progressionRow(forLevel level: Int) -> LevelProgressionRow? {
        let clamped = max(1, min(20, level))
        return progressionTable.first { $0.level == clamped }
    }
}

/// 【职责说明】：统一生成 1~20 级标准法术位曲线与通用成长行辅助工厂，避免在 14 个职业定义中重复编写法术位矩阵。
/// 【设计模式】：模板方法辅助工厂。
/// 【设计原则】：遵循代码不重复 (DRY) 与单一职责原则 (SRP)。
public enum ArchetypeProgressionHelper {
    public static let fullCasterSlots: [[Int]] = [
        [2],                         // 1
        [3],                         // 2
        [4, 2],                      // 3
        [4, 3],                      // 4
        [4, 3, 2],                   // 5
        [4, 3, 3],                   // 6
        [4, 3, 3, 1],                // 7
        [4, 3, 3, 2],                // 8
        [4, 3, 3, 3, 1],             // 9
        [4, 3, 3, 3, 2],             // 10
        [4, 3, 3, 3, 2, 1],          // 11
        [4, 3, 3, 3, 2, 1],          // 12
        [4, 3, 3, 3, 2, 1, 1],       // 13
        [4, 3, 3, 3, 2, 1, 1],       // 14
        [4, 3, 3, 3, 2, 1, 1, 1],    // 15
        [4, 3, 3, 3, 2, 1, 1, 1],    // 16
        [4, 3, 3, 3, 2, 1, 1, 1, 1], // 17
        [4, 3, 3, 3, 3, 1, 1, 1, 1], // 18
        [4, 3, 3, 3, 3, 2, 1, 1, 1], // 19
        [4, 3, 3, 3, 3, 2, 2, 1, 1]  // 20
    ]

    public static let halfCasterSlots: [[Int]] = [
        [],                          // 1
        [2],                         // 2
        [3],                         // 3
        [3],                         // 4
        [4, 2],                      // 5
        [4, 2],                      // 6
        [4, 3],                      // 7
        [4, 3],                      // 8
        [4, 3, 2],                   // 9
        [4, 3, 2],                   // 10
        [4, 3, 3],                   // 11
        [4, 3, 3],                   // 12
        [4, 3, 3, 1],                // 13
        [4, 3, 3, 1],                // 14
        [4, 3, 3, 2],                // 15
        [4, 3, 3, 2],                // 16
        [4, 3, 3, 3, 1],             // 17
        [4, 3, 3, 3, 1],             // 18
        [4, 3, 3, 3, 2],             // 19
        [4, 3, 3, 3, 2]              // 20
    ]

    public static let pactCasterSlots: [[Int]] = [
        [1],                         // 1
        [2],                         // 2
        [0, 2],                      // 3
        [0, 2],                      // 4
        [0, 0, 2],                   // 5
        [0, 0, 2],                   // 6
        [0, 0, 0, 2],                // 7
        [0, 0, 0, 2],                // 8
        [0, 0, 0, 0, 2],             // 9
        [0, 0, 0, 0, 2],             // 10
        [0, 0, 0, 0, 3],             // 11
        [0, 0, 0, 0, 3],             // 12
        [0, 0, 0, 0, 3, 1],          // 13
        [0, 0, 0, 0, 3, 1],          // 14
        [0, 0, 0, 0, 3, 1, 1],       // 15
        [0, 0, 0, 0, 3, 1, 1],       // 16
        [0, 0, 0, 0, 4, 1, 1, 1],    // 17
        [0, 0, 0, 0, 4, 1, 1, 1],    // 18
        [0, 0, 0, 0, 4, 1, 1, 1, 1], // 19
        [0, 0, 0, 0, 4, 1, 1, 1, 1]  // 20
    ]

    /// 【业务意图】：构建标准 1~20 级成长全表，统一处理熟练加值、ASI/专长节点、子职解锁点与法术位。
    public static func buildTable(
        spellcasting: SpellcastingProgressionKind,
        subclassUnlockLevel: Int,
        asiLevels: Set<Int> = [4, 8, 12, 16, 19],
        resourceProgression: (Int) -> Int,
        levelFeatures: [Int: [TraitEntry]]
    ) -> [LevelProgressionRow] {
        (1...20).map { level in
            let prof = 2 + (level - 1) / 4
            let slots: [Int]
            switch spellcasting {
            case .none: slots = []
            case .full: slots = fullCasterSlots[level - 1]
            case .half: slots = halfCasterSlots[level - 1]
            case .pact: slots = pactCasterSlots[level - 1]
            }
            var traits = levelFeatures[level] ?? []
            if asiLevels.contains(level) && !traits.contains(where: { $0.title.contains("属性") || $0.title.contains("专长") }) {
                traits.append(TraitEntry(
                    title: "潜能觉醒 / 专长精进",
                    sourceTag: "等级 \(level)",
                    detail: "将一项基础属性提升 2 点（或两项各提升 1 点，上限 20），或从专长库习得一项满足先决条件的专长。"
                ))
            }
            if level == subclassUnlockLevel {
                traits.append(TraitEntry(
                    title: "流派分支确立",
                    sourceTag: "子职抉择",
                    detail: "选择所属职业的一条专精分支流派，解锁专属机制与高阶秘技。"
                ))
            }
            return LevelProgressionRow(
                level: level,
                proficiencyBonus: prof,
                features: traits,
                grantsAbilityScoreOrFeat: asiLevels.contains(level),
                unlocksSubclassSelection: level == subclassUnlockLevel,
                classResourceMax: resourceProgression(level),
                spellSlotsByCircle: slots
            )
        }
    }
}
