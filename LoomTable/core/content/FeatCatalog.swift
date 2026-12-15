//
//  FeatCatalog.swift
//  LoomTable
//
//  【职责说明】：定义「织局 LoomTable」30 项 100% 原创专长/天赋目录及强类型先决条件校验引擎。
//  【设计模式】：规格模式 (Specification) + 目录注册表。
//  【设计原则】：遵循单一职责原则 (SRP)、开闭原则 (OCP) 与版权原创红线。
//

import Foundation

/// 【职责说明】：专长所属战术或角色扮演流派分类。
/// 【设计模式】：强类型分类枚举。
/// 【设计原则】：遵循开闭原则 (OCP)。
public enum FeatCategory: String, CaseIterable, Sendable, Identifiable, Hashable {
    case combat
    case spellcasting
    case exploration
    case social
    case resilience

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .combat: return "武艺交锋"
        case .spellcasting: return "奥术秘法"
        case .exploration: return "侦察探索"
        case .social: return "交涉统御"
        case .resilience: return "体魄韧性"
        }
    }
}

/// 【职责说明】：描述习得专长前必须满足的前置门槛规格（支持组合逻辑）。
/// 【设计模式】：规格模式 (Specification)。
/// 【设计原则】：遵循开闭原则 (OCP)。
public enum FeatPrerequisite: Sendable, Equatable, Hashable {
    /// 需要某项属性达到最低分值（如 DEX >= 13）
    case minAttribute(key: String, score: Int, label: String)
    /// 需要达到最低等级
    case minLevel(Int)
    /// 需要具备任意施法能力（法术位或戏法）
    case requiresSpellcasting
    /// 需要具备至少一种护甲熟练（如 "中甲"、"重甲"）
    case requiresArmorProficiency(String)
    /// 需要具备任意技能处于熟练或专精阶梯
    case requiresAnySkilledProficiency(skillKeyword: String, displayLabel: String)

    /// 可读的中文先决条件标签。
    public var requirementDescription: String {
        switch self {
        case .minAttribute(_, let score, let label):
            return "\(label) ≥ \(score)"
        case .minLevel(let lvl):
            return "等级 ≥ \(lvl)"
        case .requiresSpellcasting:
            return "具备施法传承"
        case .requiresArmorProficiency(let armor):
            return "熟练 \(armor)"
        case .requiresAnySkilledProficiency(_, let displayLabel):
            return "熟练 \(displayLabel)"
        }
    }
}

/// 【职责说明】：单条原创专长的完整蓝图，涵盖先决条件、半专长属性加值与量化战力修正。
/// 【设计模式】：原型蓝图结构体。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct FeatBlueprint: Identifiable, Sendable, Equatable, Hashable {
    public let id: String
    public let title: String
    public let category: FeatCategory
    public let tagline: String
    public let summary: String
    public let prerequisites: [FeatPrerequisite]
    /// 半专长可选或固定提升的属性键值对
    public let attributeBonusOptions: [String: Int]
    public let hpPerLevelBonus: Int
    public let flatArmorBonus: Int
    public let flatInitiativeBonus: Int
    public let flatSpeedBonus: Int
    public let passivePerceptionBonus: Int

    public init(
        id: String,
        title: String,
        category: FeatCategory,
        tagline: String,
        summary: String,
        prerequisites: [FeatPrerequisite] = [],
        attributeBonusOptions: [String: Int] = [:],
        hpPerLevelBonus: Int = 0,
        flatArmorBonus: Int = 0,
        flatInitiativeBonus: Int = 0,
        flatSpeedBonus: Int = 0,
        passivePerceptionBonus: Int = 0
    ) {
        self.id = id
        self.title = title
        self.category = category
        self.tagline = tagline
        self.summary = summary
        self.prerequisites = prerequisites
        self.attributeBonusOptions = attributeBonusOptions
        self.hpPerLevelBonus = hpPerLevelBonus
        self.flatArmorBonus = flatArmorBonus
        self.flatInitiativeBonus = flatInitiativeBonus
        self.flatSpeedBonus = flatSpeedBonus
        self.passivePerceptionBonus = passivePerceptionBonus
    }

    /// 【业务意图】：将专长蓝图实例化为存储在角色卡上的 `SelectedFeatRecord`。
    public func makeSelectedRecord(atLevel level: Int) -> SelectedFeatRecord {
        SelectedFeatRecord(
            featId: id,
            title: title,
            categoryLabel: category.displayName,
            acquiredAtLevel: level,
            summary: summary,
            grantedAttributeBonuses: attributeBonusOptions,
            hpPerLevelBonus: hpPerLevelBonus,
            flatArmorBonus: flatArmorBonus,
            flatInitiativeBonus: flatInitiativeBonus,
            flatSpeedBonus: flatSpeedBonus,
            passivePerceptionBonus: passivePerceptionBonus
        )
    }
}

/// 【职责说明】：专长先决条件校验结果的详尽输出（含不满足的逐条原因，便于界面直观提示）。
/// 【设计模式】：检验结果 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct FeatEvaluationResult: Sendable, Equatable {
    public let isEligible: Bool
    public let unmetReasons: [String]
    public let isAlreadySelected: Bool

    public init(isEligible: Bool, unmetReasons: [String], isAlreadySelected: Bool) {
        self.isEligible = isEligible
        self.unmetReasons = unmetReasons
        self.isAlreadySelected = isAlreadySelected
    }
}

/// 【职责说明】：无状态专长先决条件评估引擎，统一服务于构建工作台、升级向导与单元测试。
/// 【设计模式】：规格评估器 (Specification Evaluator)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)。
public enum FeatPrerequisiteEvaluator {

    /// 【业务意图】：判断目标角色当前数值与能力是否满足指定专长的全部先决条件。
    /// - Parameters:
    ///   - feat: 待校验的专长蓝图。
    ///   - character: 目标角色领域实体。
    /// - Returns: 包含是否合资格、缺失原因与是否已选中的校验快照。
    public static func evaluate(_ feat: FeatBlueprint, for character: Character) -> FeatEvaluationResult {
        let already = character.selectedFeats.contains { $0.featId == feat.id }
        var unmet: [String] = []

        for req in feat.prerequisites {
            switch req {
            case .minAttribute(let key, let minScore, let label):
                let actual = character.attribute(forKey: key)?.effectiveScore ?? 0
                if actual < minScore {
                    unmet.append("需 \(label) ≥ \(minScore)（当前 \(actual)）")
                }
            case .minLevel(let minLvl):
                if character.levelOrTier < minLvl {
                    unmet.append("需等级 ≥ \(minLvl)（当前 \(character.levelOrTier)）")
                }
            case .requiresSpellcasting:
                let hasSlots = !character.spellbook.slotPools.isEmpty
                let hasSpells = !character.spellbook.knownSpells.isEmpty
                let hasCasterKey = character.spellbook.castingAttributeKey != nil
                if !(hasSlots || hasSpells || hasCasterKey) {
                    unmet.append("需具备施法能力或法术位传承")
                }
            case .requiresArmorProficiency(let armorName):
                let hasArmor = character.proficiencies.armorProficiencies.contains {
                    $0.contains(armorName)
                }
                if !hasArmor {
                    unmet.append("需具备「\(armorName)」熟练")
                }
            case .requiresAnySkilledProficiency(let keyword, let displayLabel):
                let hasSkill = character.skills.contains {
                    $0.proficiencyRank >= 1 && $0.name.contains(keyword)
                }
                if !hasSkill {
                    unmet.append("需「\(displayLabel)」技能达到熟练")
                }
            }
        }

        return FeatEvaluationResult(
            isEligible: unmet.isEmpty,
            unmetReasons: unmet,
            isAlreadySelected: already
        )
    }
}

/// 【职责说明】：集中管理 30 项 100% 原创专长/天赋目录。
/// 【设计模式】：静态目录注册表。
/// 【设计原则】：遵循开闭原则 (OCP) 与版权原创红线。
public enum FeatCatalog {
    public static let allFeats: [FeatBlueprint] = [
        // MARK: - 武艺交锋 (8)
        FeatBlueprint(
            id: "feat.alert_beacon",
            title: "警觉灯塔心",
            category: .combat,
            tagline: "先攻 +5，永不被突袭",
            summary: "身处清醒状态时无法被任何伏击突袭，隐形敌人在你未感知时也不获得攻击优势，且先攻永久 +5。",
            flatInitiativeBonus: 5
        ),
        FeatBlueprint(
            id: "feat.sentinel_anchor",
            title: "铁锚拦阵手",
            category: .combat,
            tagline: "借机攻击直接令敌移速归零",
            summary: "借机攻击命中目标时使其剩余移动力立刻降为 0；5 尺内敌军撤离或攻击盟友时皆触发你的反应反击。",
            prerequisites: [.minAttribute(key: "STR", score: 13, label: "力量")]
        ),
        FeatBlueprint(
            id: "feat.polearm_tidal_guard",
            title: "长兵潮汐哨",
            category: .combat,
            tagline: "长柄武器尾端附赠敲击 + 入阵反击",
            summary: "持用长戟、长矛或禅杖攻击后可用附赠动作以木柄追击造成 1d4 钝击，且敌人进入你触及范围时立即触发借机。",
            prerequisites: [.minAttribute(key: "STR", score: 12, label: "力量")]
        ),
        FeatBlueprint(
            id: "feat.duelist_shield_master",
            title: "青铜盾壁大师",
            category: .combat,
            tagline: "持盾额外 +1 AC 与敏捷豁免零伤",
            summary: "持盾时附赠动作推撞邻近敌人；需敏捷豁免减半的区域效果成功时直接完全免伤。",
            prerequisites: [.requiresArmorProficiency("盾牌")],
            flatArmorBonus: 1
        ),
        FeatBlueprint(
            id: "feat.great_forge_cleave",
            title: "重锋裂岳势",
            category: .combat,
            tagline: "击杀或暴击触发附赠斩击，重击爆发",
            summary: "挥舞重型近战兵器打出暴击或放倒目标时，立即以附赠动作再劈一击；可牺牲 5 点命中换取 +10 伤害。",
            prerequisites: [.minAttribute(key: "STR", score: 15, label: "力量")]
        ),
        FeatBlueprint(
            id: "feat.crossbow_quickload",
            title: "连弩疾装巧手",
            category: .combat,
            tagline: "无视弩箭装填限制且近身射击无劣势",
            summary: "彻底忽略手弩与重弩的装填间隔，贴身 5 尺内远程射击不承受劣势惩罚，敏捷 +1。",
            prerequisites: [.minAttribute(key: "DEX", score: 13, label: "敏捷")],
            attributeBonusOptions: ["DEX": 1]
        ),
        FeatBlueprint(
            id: "feat.sharpshooter_star_eye",
            title: "星矢穿云射手",
            category: .combat,
            tagline: "无视大半掩护与极限射程惩罚",
            summary: "远程武器处于最大射程时不再承受劣势，且完全忽略目标的半身与四分之三掩护。",
            prerequisites: [.minAttribute(key: "DEX", score: 13, label: "敏捷")]
        ),
        FeatBlueprint(
            id: "feat.dual_blade_whirl",
            title: "双刃旋舞流",
            category: .combat,
            tagline: "双持单手武器 +1 AC 并可持用非轻型兵刃",
            summary: "双手皆持近战兵器时护甲等级 +1，且副手不再局限于轻型武器，拔收武器成双同步。",
            prerequisites: [.minAttribute(key: "DEX", score: 12, label: "敏捷")],
            flatArmorBonus: 1
        ),

        // MARK: - 奥术秘法 (6)
        FeatBlueprint(
            id: "feat.starlight_focus",
            title: "战地聚星专注",
            category: .spellcasting,
            tagline: "受伤维持专注豁免享有优势",
            summary: "承受伤害后进行体质专注维持检定时拥有优势；即使双手持盾与法杖亦可完成法术姿势成分。",
            prerequisites: [.requiresSpellcasting]
        ),
        FeatBlueprint(
            id: "feat.ritual_scribe",
            title: "星图仪式抄录师",
            category: .spellcasting,
            tagline: "掌握两道不耗法术位的仪式咒法",
            summary: "携带一本仪轨札记，可从职业外额外抄录两道带「仪式」标签的 1 环法术并随等级继续扩充。",
            prerequisites: [.minAttribute(key: "INT", score: 13, label: "智力")]
        ),
        FeatBlueprint(
            id: "feat.elemental_resonance",
            title: "元素星纹穿透",
            category: .spellcasting,
            tagline: "忽略目标对指定元素的抗性",
            summary: "选择火焰、冷冻、闪电或雷鸣其一，你的法术无视目标对该元素的常规抗性，且骰出 1 均视为 2。",
            prerequisites: [.requiresSpellcasting]
        ),
        FeatBlueprint(
            id: "feat.astral_initiate",
            title: "星契初窥门径",
            category: .spellcasting,
            tagline: "跨职业习得两道戏法与一道 1 环法术",
            summary: "从星象秘契中领悟两道基础戏法与一道每日免费施放一次的 1 环法术，智力 +1。",
            attributeBonusOptions: ["INT": 1]
        ),
        FeatBlueprint(
            id: "feat.mage_duelist_breaker",
            title: "破法猎手直觉",
            category: .spellcasting,
            tagline: "扰乱近身敌方施法并给予其专注劣势",
            summary: "5 尺内敌军施法时立即以反应挥击一刀；被你击中的目标专注检定承受劣势，法术豁免获优势。",
            prerequisites: [.minLevel(4)]
        ),
        FeatBlueprint(
            id: "feat.telekinetic_star_nudge",
            title: "星丝念力微推",
            category: .spellcasting,
            tagline: "习得星丝灵手并以附赠动作隔空推拉 5 尺",
            summary: "魅力或智力 +1；每回合可用附赠动作隔空将 30 尺内生物推离或拉近 5 尺。",
            attributeBonusOptions: ["CHA": 1]
        ),

        // MARK: - 侦察探索 (6)
        FeatBlueprint(
            id: "feat.keen_observant",
            title: "敏锐读唇观测者",
            category: .exploration,
            tagline: "被动察觉 +5 且可远距读唇",
            summary: "智力或感知 +1；只要能看清说话者的嘴唇即可破译其所用已知语言的话语，且被动察觉额外 +5。",
            attributeBonusOptions: ["WIS": 1],
            passivePerceptionBonus: 5
        ),
        FeatBlueprint(
            id: "feat.mist_skulker",
            title: "浓雾潜影大师",
            category: .exploration,
            tagline: "轻度遮蔽即能躲藏且远程潜射不暴露",
            summary: "仅在海雾、微光等轻度遮蔽环境中即可躲藏；匿踪时远程射击未命中不会暴露你的藏身点。",
            prerequisites: [.minAttribute(key: "DEX", score: 13, label: "敏捷")]
        ),
        FeatBlueprint(
            id: "feat.dungeon_trap_sense",
            title: "密室机关专家",
            category: .exploration,
            tagline: "发现隐藏密门与拆解陷阱享优势",
            summary: "侦查密门暗格与机关陷阱的察觉/调查检定拥有优势，对陷阱造成的伤害拥有抗性。"
        ),
        FeatBlueprint(
            id: "feat.mobile_windrunner",
            title: "疾风步履旅者",
            category: .exploration,
            tagline: "移动力 +10 尺，近身挥击后安全脱身",
            summary: "你的基础步行移动力永久提升 10 尺；一旦对目标发动近战攻击，无论命中与否本轮对方均无法对你借机攻击。",
            flatSpeedBonus: 10
        ),
        FeatBlueprint(
            id: "feat.skill_prodigy",
            title: "博学多艺专才",
            category: .exploration,
            tagline: "全面补强技能面板与一项专精认证",
            summary: "任意基础属性 +1；额外精通一门语言或工具，且将一项普通技能晋升为双倍熟练专精。",
            attributeBonusOptions: ["INT": 1]
        ),
        FeatBlueprint(
            id: "feat.athlete_climber",
            title: "崖壁飞檐跑酷者",
            category: .exploration,
            tagline: "敏捷 +1，起身只耗 5 尺且攀爬不减速",
            summary: "倒地站起仅消耗 5 尺移动力，攀爬礁岩与屋檐不再消耗双倍移速，助跑跳远距离大幅缩短前置步。",
            attributeBonusOptions: ["DEX": 1]
        ),

        // MARK: - 交涉统御 (5)
        FeatBlueprint(
            id: "feat.inspiring_captain",
            title: "港湾鼓舞统领",
            category: .social,
            tagline: "每次短休为至多 6 名队友授予大量临时 HP",
            summary: "花 10 分钟发表激励演说，为至多 6 名友军授予等于「你的等级 + 魅力调整值」的临时护盾生命。",
            prerequisites: [.minAttribute(key: "CHA", score: 13, label: "魅力")]
        ),
        FeatBlueprint(
            id: "feat.silver_tongue_actor",
            title: "千面声优与拟态",
            category: .social,
            tagline: "魅力 +1，伪装声音与易容骗术享优势",
            summary: "聆听他人交谈 1 分钟即可惟妙惟肖模仿其声线与口音，欺瞒与表演检定在伪装身份时具有优势。",
            attributeBonusOptions: ["CHA": 1]
        ),
        FeatBlueprint(
            id: "feat.harbor_linguist",
            title: "七海通晓译官",
            category: .social,
            tagline: "智力 +1，习得三门新语言并可自创暗号",
            summary: "迅速掌握三门通用或古语系语言，并能设计他人极难破译的团队暗语密码。",
            attributeBonusOptions: ["INT": 1]
        ),
        FeatBlueprint(
            id: "feat.field_medic_triage",
            title: "战地急诊圣手",
            category: .social,
            tagline: "急救包直接恢复 1d6+4+等级 HP 且稳住濒死",
            summary: "使用止血急救包稳定濒死同伴时顺便令其恢复 1 HP 苏醒；每短休可为每名同伴包扎回血一次。",
            prerequisites: [.requiresAnySkilledProficiency(skillKeyword: "医", displayLabel: "医药/急救")]
        ),
        FeatBlueprint(
            id: "feat.star_luck_blessing",
            title: "星钟幸运宠儿",
            category: .social,
            tagline: "每日三次主动改判自己或敌方的骰面结果",
            summary: "拥有 3 枚幸运星币，长休回满；在任何攻击、检定或豁免出骰后消耗一枚重投并择优。",
            prerequisites: [.minLevel(4)]
        ),

        // MARK: - 体魄韧性 (5)
        FeatBlueprint(
            id: "feat.iron_toughness",
            title: "不朽坚韧体魄",
            category: .resilience,
            tagline: "每级额外获得 +2 最大生命值",
            summary: "你的最大生命值立即增加相当于当前等级 ×2 的数值，且此后每次升级都会额外多加 2 点生命上限。",
            hpPerLevelBonus: 2
        ),
        FeatBlueprint(
            id: "feat.resilient_willpower",
            title: "钢铁意志防线",
            category: .resilience,
            tagline: "体质 +1，并获得体质豁免熟练认证",
            summary: "强韧的身心磨炼令你永久提升 1 点体质属性，并在对抗剧毒、疲惫与专注打断时极其稳健。",
            attributeBonusOptions: ["CON": 1]
        ),
        FeatBlueprint(
            id: "feat.heavy_armor_mastery",
            title: "重甲卸力宗师",
            category: .resilience,
            tagline: "力量 +1，穿着重甲时非魔法物理伤减免 3 点",
            summary: "善于利用甲片弧度滑开劈砍：穿着重甲期间受到的所有非魔法钝击、穿刺、挥砍伤害均固定减少 3 点。",
            prerequisites: [.requiresArmorProficiency("重甲")],
            attributeBonusOptions: ["STR": 1]
        ),
        FeatBlueprint(
            id: "feat.medium_armor_agility",
            title: "中甲轻捷精通",
            category: .resilience,
            tagline: "消除中甲潜行劣势且敏捷加值上限升至 +3",
            summary: "经过精密调整的中型甲胄不再妨碍你的潜行步法，且敏捷加值对 AC 的贡献上限由 +2 提升至 +3。",
            prerequisites: [.requiresArmorProficiency("中甲")]
        ),
        FeatBlueprint(
            id: "feat.dwarven_endurance",
            title: "礁石短休复苏",
            category: .resilience,
            tagline: "体质 +1，战斗闪避动作亦可消耗生命骰回血",
            summary: "在危急交锋中采取全防御闪避动作时，可顺势消耗 1 枚生命骰按体质修正值立刻回血。",
            prerequisites: [.minAttribute(key: "CON", score: 12, label: "体质")],
            attributeBonusOptions: ["CON": 1]
        )
    ]

    private static let byIdMap: [String: FeatBlueprint] = Dictionary(
        uniqueKeysWithValues: allFeats.map { ($0.id, $0) }
    )

    /// 【业务意图】：按 ID 查找专长蓝图。
    public static func feat(id: String) -> FeatBlueprint? {
        byIdMap[id]
    }
}
