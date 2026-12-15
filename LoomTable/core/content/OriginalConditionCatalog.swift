//
//  OriginalConditionCatalog.swift
//  LoomTable
//
//  【职责说明】：定义 24 种 100% 原创桌台战斗条件目录（失明、震聋、魅惑、恐惧、束缚、倒地、麻痹、中毒、灼烧、霜冻、流血、破甲、庇护等）及条件矩阵评估引擎。
//  【设计模式】：静态目录工厂 + 策略评估矩阵 (Evaluation Matrix)。
//  【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)，所有条目均为独立原创规则描述。
//

import Foundation

/// 【职责说明】：标识战斗条件所属的战术分类。
/// 【设计模式】：分类枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum ConditionCategory: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case sensoryAndControl
    case mobilityImpairment
    case elementalAndDot
    case tacticalDebuff
    case positiveAura
    case criticalVitality

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .sensoryAndControl: return "感官与心智受控"
        case .mobilityImpairment: return "行动与姿态受限"
        case .elementalAndDot: return "持续元素与创伤"
        case .tacticalDebuff: return "战术削弱与破防"
        case .positiveAura: return "增益庇护光环"
        case .criticalVitality: return "濒死与危机"
        }
    }
}

/// 【职责说明】：描述某种条件对攻击、被攻击及移动能力的影响标志。
/// 【设计模式】：不可变值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ConditionTacticalModifiers: Codable, Sendable, Equatable, Hashable {
    public var grantsAdvantageToAttackers: Bool
    public var imposesAttackDisadvantage: Bool
    public var speedMultiplier: Double
    public var preventsActions: Bool
    public var breaksConcentration: Bool
    public var automaticCriticalInMelee: Bool
    public var ongoingDamageExpression: String?
    public var ongoingDamageType: CombatDamageType?

    public init(
        grantsAdvantageToAttackers: Bool = false,
        imposesAttackDisadvantage: Bool = false,
        speedMultiplier: Double = 1.0,
        preventsActions: Bool = false,
        breaksConcentration: Bool = false,
        automaticCriticalInMelee: Bool = false,
        ongoingDamageExpression: String? = nil,
        ongoingDamageType: CombatDamageType? = nil
    ) {
        self.grantsAdvantageToAttackers = grantsAdvantageToAttackers
        self.imposesAttackDisadvantage = imposesAttackDisadvantage
        self.speedMultiplier = speedMultiplier
        self.preventsActions = preventsActions
        self.breaksConcentration = breaksConcentration
        self.automaticCriticalInMelee = automaticCriticalInMelee
        self.ongoingDamageExpression = ongoingDamageExpression
        self.ongoingDamageType = ongoingDamageType
    }
}

/// 【职责说明】：原创战斗条件目录的单个完整定义条目。
/// 【设计模式】：不可变原型定义。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct OriginalConditionDefinition: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: String
    public let name: String
    public let englishTag: String
    public let category: ConditionCategory
    public let summary: String
    public let mechanicalEffect: String
    public let defaultRounds: Int?
    public let defaultTickTiming: ConditionTickTiming
    public let defaultSaveAttributeKey: String?
    public let defaultSaveDC: Int?
    public let emblem: ArcaneEmblem
    public let accentHex: String
    public let modifiers: ConditionTacticalModifiers
    public let immuneConditionIds: [String]

    public init(
        id: String,
        name: String,
        englishTag: String,
        category: ConditionCategory,
        summary: String,
        mechanicalEffect: String,
        defaultRounds: Int?,
        defaultTickTiming: ConditionTickTiming,
        defaultSaveAttributeKey: String?,
        defaultSaveDC: Int?,
        emblem: ArcaneEmblem,
        accentHex: String,
        modifiers: ConditionTacticalModifiers,
        immuneConditionIds: [String] = []
    ) {
        self.id = id
        self.name = name
        self.englishTag = englishTag
        self.category = category
        self.summary = summary
        self.mechanicalEffect = mechanicalEffect
        self.defaultRounds = defaultRounds
        self.defaultTickTiming = defaultTickTiming
        self.defaultSaveAttributeKey = defaultSaveAttributeKey
        self.defaultSaveDC = defaultSaveDC
        self.emblem = emblem
        self.accentHex = accentHex
        self.modifiers = modifiers
        self.immuneConditionIds = immuneConditionIds
    }

    /// 【业务意图】：由此目录模板实例化一个可直接附加到 `CombatantEntry` 的运行时 `CombatCondition`。
    public func makeRuntimeCondition(
        roundsOverride: Int? = nil,
        sourceName: String = "",
        saveDCOverride: Int? = nil,
        note: String = ""
    ) -> CombatCondition {
        CombatCondition(
            name: name,
            remainingRounds: roundsOverride ?? defaultRounds,
            note: note.isEmpty ? mechanicalEffect : note,
            catalogId: id,
            sourceName: sourceName,
            saveAttributeKey: defaultSaveAttributeKey,
            saveDC: saveDCOverride ?? defaultSaveDC,
            tickTiming: defaultTickTiming
        )
    }
}

/// 【职责说明】：汇总某一参战单位当前所有激活条件后的综合战术修正报告。
/// 【设计模式】：不可变评估结果 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ConditionMatrixReport: Sendable, Equatable {
    public let attackersHaveAdvantage: Bool
    public let attackerHasDisadvantage: Bool
    public let effectiveSpeedMultiplier: Double
    public let cannotTakeActions: Bool
    public let meleeHitsAreAutomaticCritical: Bool
    public let ongoingDotDescriptions: [String]
    public let activeWarningNotes: [String]
}

/// 【职责说明】：24 种 100% 原创战斗条件目录，内置免疫互斥矩阵与攻防修正计算器。
/// 【设计模式】：目录注册表 (Catalog Registry) + 评估策略。
/// 【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)。
public enum OriginalConditionCatalog {

    public static let allConditions: [OriginalConditionDefinition] = [
        // 1. 失明
        OriginalConditionDefinition(
            id: "cond.blinded",
            name: "失明",
            englishTag: "Blinded",
            category: .sensoryAndControl,
            summary: "视觉完全丧失，依赖听觉与触觉辨位。",
            mechanicalEffect: "需要视觉的检定自动失败；自身攻击掷骰具有劣势，来袭攻击对其具有优势。",
            defaultRounds: 3,
            defaultTickTiming: .endOfTurn,
            defaultSaveAttributeKey: "CON",
            defaultSaveDC: 13,
            emblem: .crescentMoon,
            accentHex: "#7D88A3",
            modifiers: ConditionTacticalModifiers(
                grantsAdvantageToAttackers: true,
                imposesAttackDisadvantage: true
            )
        ),
        // 2. 震聋
        OriginalConditionDefinition(
            id: "cond.deafened",
            name: "震聋",
            englishTag: "Deafened",
            category: .sensoryAndControl,
            summary: "耳鼓遭强烈音爆或秘法震荡，无法辨识声音。",
            mechanicalEffect: "需要听觉的感知检定自动失败，语言指挥与战歌增益无法传递。",
            defaultRounds: 3,
            defaultTickTiming: .endOfTurn,
            defaultSaveAttributeKey: "CON",
            defaultSaveDC: 12,
            emblem: .starClock,
            accentHex: "#9BA9C4",
            modifiers: ConditionTacticalModifiers()
        ),
        // 3. 魅惑
        OriginalConditionDefinition(
            id: "cond.charmed",
            name: "魅惑",
            englishTag: "Charmed",
            category: .sensoryAndControl,
            summary: "心智受旖旎或威仪秘术牵引，对施术者怀有倾慕或顺从。",
            mechanicalEffect: "无法以施术者为攻击或有害效果目标；施术者对其进行的社交检定具有优势。",
            defaultRounds: 5,
            defaultTickTiming: .endOfTurn,
            defaultSaveAttributeKey: "WIS",
            defaultSaveDC: 14,
            emblem: .waxSeal,
            accentHex: "#D469A8",
            modifiers: ConditionTacticalModifiers()
        ),
        // 4. 恐惧
        OriginalConditionDefinition(
            id: "cond.frightened",
            name: "恐惧",
            englishTag: "Frightened",
            category: .sensoryAndControl,
            summary: "寒意锁住咽喉，胆魄在源头威压面前濒临溃散。",
            mechanicalEffect: "只要恐惧源在视野内，属性检定与攻击掷骰均受劣势，且无法主动向恐惧源靠近。",
            defaultRounds: 4,
            defaultTickTiming: .endOfTurn,
            defaultSaveAttributeKey: "WIS",
            defaultSaveDC: 14,
            emblem: .thornCrown,
            accentHex: "#9D5CD4",
            modifiers: ConditionTacticalModifiers(
                imposesAttackDisadvantage: true
            )
        ),
        // 5. 迷乱
        OriginalConditionDefinition(
            id: "cond.confused",
            name: "迷乱",
            englishTag: "Confused",
            category: .sensoryAndControl,
            summary: "星界杂讯涌入脑海，敌我边界与方向感发生扭曲。",
            mechanicalEffect: "无法执行反应；每回合开始须投骰决定随机移动、发呆或攻击最近目标。",
            defaultRounds: 3,
            defaultTickTiming: .endOfTurn,
            defaultSaveAttributeKey: "INT",
            defaultSaveDC: 14,
            emblem: .astrolabe,
            accentHex: "#8B75E6",
            modifiers: ConditionTacticalModifiers(
                imposesAttackDisadvantage: true
            )
        ),
        // 6. 沉默
        OriginalConditionDefinition(
            id: "cond.silenced",
            name: "沉默",
            englishTag: "Silenced",
            category: .sensoryAndControl,
            summary: "咽喉或周遭空气被秘法封印，无法发出任何声响。",
            mechanicalEffect: "免疫声波伤害，但无法施展需要语言咒文成分的法术或呼喊求援。",
            defaultRounds: 4,
            defaultTickTiming: .endOfRound,
            defaultSaveAttributeKey: nil,
            defaultSaveDC: nil,
            emblem: .ravenQuill,
            accentHex: "#5B6EE1",
            modifiers: ConditionTacticalModifiers()
        ),
        // 7. 擒抱
        OriginalConditionDefinition(
            id: "cond.grappled",
            name: "擒抱",
            englishTag: "Grappled",
            category: .mobilityImpairment,
            summary: "被强健臂膀、触手或铁钩死死扣住。",
            mechanicalEffect: "移动速度降为 0，且无法从任何速度加值中获益；挣脱需消耗动作对抗力量或敏捷。",
            defaultRounds: nil,
            defaultTickTiming: .manual,
            defaultSaveAttributeKey: "STR",
            defaultSaveDC: 13,
            emblem: .anchorShield,
            accentHex: "#DF7435",
            modifiers: ConditionTacticalModifiers(speedMultiplier: 0)
        ),
        // 8. 束缚
        OriginalConditionDefinition(
            id: "cond.restrained",
            name: "束缚",
            englishTag: "Restrained",
            category: .mobilityImpairment,
            summary: "锁链、蛛丝或冰晶将四肢彻底缠绕。",
            mechanicalEffect: "速度归零；来袭攻击对其具有优势；自身攻击与敏捷豁免受劣势。",
            defaultRounds: 4,
            defaultTickTiming: .endOfTurn,
            defaultSaveAttributeKey: "STR",
            defaultSaveDC: 14,
            emblem: .arcaneKey,
            accentHex: "#B54434",
            modifiers: ConditionTacticalModifiers(
                grantsAdvantageToAttackers: true,
                imposesAttackDisadvantage: true,
                speedMultiplier: 0
            )
        ),
        // 9. 倒地
        OriginalConditionDefinition(
            id: "cond.prone",
            name: "倒地",
            englishTag: "Prone",
            category: .mobilityImpairment,
            summary: "失去重心跌伏于地面。",
            mechanicalEffect: "起身需消耗一半移动力；5尺内近战攻击对其具有优势，远程攻击对其受劣势，自身攻击受劣势。",
            defaultRounds: nil,
            defaultTickTiming: .manual,
            defaultSaveAttributeKey: nil,
            defaultSaveDC: nil,
            emblem: .hourglass,
            accentHex: "#C89B54",
            modifiers: ConditionTacticalModifiers(
                grantsAdvantageToAttackers: true,
                imposesAttackDisadvantage: true,
                speedMultiplier: 0.5
            )
        ),
        // 10. 麻痹
        OriginalConditionDefinition(
            id: "cond.paralyzed",
            name: "麻痹",
            englishTag: "Paralyzed",
            category: .mobilityImpairment,
            summary: "神经传导被雷霆、毒素或古咒完全冻结。",
            mechanicalEffect: "完全失能且无法移动言语；力/敏豁免自动失败；5尺内近战命中必定暴击。",
            defaultRounds: 2,
            defaultTickTiming: .endOfTurn,
            defaultSaveAttributeKey: "CON",
            defaultSaveDC: 15,
            emblem: .starClock,
            accentHex: "#E8C547",
            modifiers: ConditionTacticalModifiers(
                grantsAdvantageToAttackers: true,
                speedMultiplier: 0,
                preventsActions: true,
                breaksConcentration: true,
                automaticCriticalInMelee: true
            )
        ),
        // 11. 震慑
        OriginalConditionDefinition(
            id: "cond.stunned",
            name: "震慑",
            englishTag: "Stunned",
            category: .mobilityImpairment,
            summary: "脑部承受巨力重击，意识陷入短时空白。",
            mechanicalEffect: "失能且无法移动，仅能吐出断续音节；力/敏豁免自动失败；来袭攻击具有优势。",
            defaultRounds: 1,
            defaultTickTiming: .endOfTurn,
            defaultSaveAttributeKey: "CON",
            defaultSaveDC: 14,
            emblem: .crossedBlades,
            accentHex: "#F29B56",
            modifiers: ConditionTacticalModifiers(
                grantsAdvantageToAttackers: true,
                speedMultiplier: 0,
                preventsActions: true,
                breaksConcentration: true
            )
        ),
        // 12. 石化
        OriginalConditionDefinition(
            id: "cond.petrified",
            name: "石化",
            englishTag: "Petrified",
            category: .mobilityImpairment,
            summary: "血肉与甲胄转化为冰冷灰岩或黑曜雕像。",
            mechanicalEffect: "完全失能、体重十倍、获得全伤害抗性并免疫毒素与疾病，来袭攻击具有优势。",
            defaultRounds: nil,
            defaultTickTiming: .manual,
            defaultSaveAttributeKey: "CON",
            defaultSaveDC: 16,
            emblem: .lighthouse,
            accentHex: "#8D929C",
            modifiers: ConditionTacticalModifiers(
                grantsAdvantageToAttackers: true,
                speedMultiplier: 0,
                preventsActions: true,
                breaksConcentration: true
            ),
            immuneConditionIds: ["cond.poisoned", "cond.bleeding"]
        ),
        // 13. 昏迷
        OriginalConditionDefinition(
            id: "cond.unconscious",
            name: "昏迷",
            englishTag: "Unconscious",
            category: .mobilityImpairment,
            summary: "意识彻底断绝，倒伏且对周围毫无察觉。",
            mechanicalEffect: "失能、倒地、丢弃手中持物；专注中断；5尺内近战命中自动暴击。",
            defaultRounds: nil,
            defaultTickTiming: .manual,
            defaultSaveAttributeKey: nil,
            defaultSaveDC: nil,
            emblem: .crescentMoon,
            accentHex: "#5B4A38",
            modifiers: ConditionTacticalModifiers(
                grantsAdvantageToAttackers: true,
                speedMultiplier: 0,
                preventsActions: true,
                breaksConcentration: true,
                automaticCriticalInMelee: true
            )
        ),
        // 14. 隐形
        OriginalConditionDefinition(
            id: "cond.invisible",
            name: "隐形",
            englishTag: "Invisible",
            category: .positiveAura,
            summary: "折光法阵或阴影斗篷将身形完全隐没。",
            mechanicalEffect: "常规视线无法察觉；自身攻击具有优势，来袭攻击对其具有劣势。",
            defaultRounds: 5,
            defaultTickTiming: .startOfTurn,
            defaultSaveAttributeKey: nil,
            defaultSaveDC: nil,
            emblem: .crescentMoon,
            accentHex: "#74B8D9",
            modifiers: ConditionTacticalModifiers(
                grantsAdvantageToAttackers: false,
                imposesAttackDisadvantage: false
            )
        ),
        // 15. 中毒
        OriginalConditionDefinition(
            id: "cond.poisoned",
            name: "中毒",
            englishTag: "Poisoned",
            category: .elementalAndDot,
            summary: "猛烈海蛇毒液或炼金蚀剂侵入血脉。",
            mechanicalEffect: "攻击掷骰与属性检定全程承受劣势；每回合开始受持续蚀毒侵蚀。",
            defaultRounds: 4,
            defaultTickTiming: .endOfTurn,
            defaultSaveAttributeKey: "CON",
            defaultSaveDC: 13,
            emblem: .waxSeal,
            accentHex: "#4FA866",
            modifiers: ConditionTacticalModifiers(
                imposesAttackDisadvantage: true,
                ongoingDamageExpression: "1d6",
                ongoingDamageType: .venom
            )
        ),
        // 16. 灼烧
        OriginalConditionDefinition(
            id: "cond.burning",
            name: "灼烧",
            englishTag: "Burning",
            category: .elementalAndDot,
            summary: "衣甲与皮肉正被炼金火油或恒星余烬吞噬。",
            mechanicalEffect: "每回合开始承受 1d6 烈焰伤害；消耗一个动作在地面翻滚可扑灭。",
            defaultRounds: 3,
            defaultTickTiming: .startOfTurn,
            defaultSaveAttributeKey: "DEX",
            defaultSaveDC: 13,
            emblem: .candleOrangeEmblem,
            accentHex: "#E56B38",
            modifiers: ConditionTacticalModifiers(
                ongoingDamageExpression: "1d6",
                ongoingDamageType: .flame
            ),
            immuneConditionIds: ["cond.frosted"]
        ),
        // 17. 霜冻
        OriginalConditionDefinition(
            id: "cond.frosted",
            name: "霜冻",
            englishTag: "Frosted",
            category: .elementalAndDot,
            summary: "深寒冰霜爬满关节与呼吸管道。",
            mechanicalEffect: "移动速度减半且无法执行反应；每回合结束承受 1d4 霜寒伤害。",
            defaultRounds: 3,
            defaultTickTiming: .endOfTurn,
            defaultSaveAttributeKey: "CON",
            defaultSaveDC: 13,
            emblem: .hourglass,
            accentHex: "#6CC4E8",
            modifiers: ConditionTacticalModifiers(
                speedMultiplier: 0.5,
                ongoingDamageExpression: "1d4",
                ongoingDamageType: .frost
            ),
            immuneConditionIds: ["cond.burning"]
        ),
        // 18. 流血
        OriginalConditionDefinition(
            id: "cond.bleeding",
            name: "流血",
            englishTag: "Bleeding",
            category: .elementalAndDot,
            summary: "利刃撕开动脉或甲缝，鲜血正不断渗出。",
            mechanicalEffect: "每回合开始承受 1d4 穿刺流失伤害；受到任意治疗或 DC 12 医药检定立即止血。",
            defaultRounds: 4,
            defaultTickTiming: .startOfTurn,
            defaultSaveAttributeKey: "CON",
            defaultSaveDC: 12,
            emblem: .crossedBlades,
            accentHex: "#D95F4D",
            modifiers: ConditionTacticalModifiers(
                ongoingDamageExpression: "1d4",
                ongoingDamageType: .piercing
            )
        ),
        // 19. 破甲
        OriginalConditionDefinition(
            id: "cond.armor_sundered",
            name: "破甲",
            englishTag: "Armor Sundered",
            category: .tacticalDebuff,
            summary: "护胸甲片凹陷碎裂，防护护盾出现致命缺口。",
            mechanicalEffect: "护甲等级临时下降 2 点，直到获得修复或本轮结束。",
            defaultRounds: 3,
            defaultTickTiming: .endOfRound,
            defaultSaveAttributeKey: nil,
            defaultSaveDC: nil,
            emblem: .anchorShield,
            accentHex: "#B69B74",
            modifiers: ConditionTacticalModifiers()
        ),
        // 20. 衰弱
        OriginalConditionDefinition(
            id: "cond.enfeebled",
            name: "衰弱",
            englishTag: "Enfeebled",
            category: .tacticalDebuff,
            summary: "暗影诅咒抽离肌力，兵刃在手中重若千钧。",
            mechanicalEffect: "依靠力量或近战武器造成的伤害减半（向下取整）。",
            defaultRounds: 3,
            defaultTickTiming: .endOfTurn,
            defaultSaveAttributeKey: "CON",
            defaultSaveDC: 13,
            emblem: .hourglass,
            accentHex: "#7957A8",
            modifiers: ConditionTacticalModifiers()
        ),
        // 21. 庇护
        OriginalConditionDefinition(
            id: "cond.warded",
            name: "星光庇护",
            englishTag: "Starlight Warded",
            category: .positiveAura,
            summary: "微光星盾环绕周身，偏折来袭箭矢与寒芒。",
            mechanicalEffect: "护甲等级与所有豁免检定获得 +2 加值，直到受击破盾或持续结束。",
            defaultRounds: 4,
            defaultTickTiming: .startOfTurn,
            defaultSaveAttributeKey: nil,
            defaultSaveDC: nil,
            emblem: .astrolabe,
            accentHex: "#56B497",
            modifiers: ConditionTacticalModifiers()
        ),
        // 22. 激昂
        OriginalConditionDefinition(
            id: "cond.inspired",
            name: "战歌激昂",
            englishTag: "Inspired",
            category: .positiveAura,
            summary: "琴弦或战号点燃胸中战意，手眼异常清明。",
            mechanicalEffect: "下一次攻击、属性检定或豁免可额外投掷并加上 1d6 激昂骰。",
            defaultRounds: 3,
            defaultTickTiming: .endOfRound,
            defaultSaveAttributeKey: nil,
            defaultSaveDC: nil,
            emblem: .ancientScroll,
            accentHex: "#E5C17B",
            modifiers: ConditionTacticalModifiers()
        ),
        // 23. 疾行
        OriginalConditionDefinition(
            id: "cond.hasted",
            name: "风行加速",
            englishTag: "Hasted",
            category: .positiveAura,
            summary: "时间流速在周身发生微妙偏折，步履如风。",
            mechanicalEffect: "移动速度翻倍，每回合获得额外一次快速突击或疾走动作；结束后需休整一轮。",
            defaultRounds: 3,
            defaultTickTiming: .endOfTurn,
            defaultSaveAttributeKey: nil,
            defaultSaveDC: nil,
            emblem: .starClock,
            accentHex: "#5B8CE8",
            modifiers: ConditionTacticalModifiers(speedMultiplier: 2.0)
        ),
        // 24. 濒死
        OriginalConditionDefinition(
            id: "cond.dying",
            name: "濒死垂危",
            englishTag: "Dying",
            category: .criticalVitality,
            summary: "生命火种缩至微弱一线，在冥河岸边摇曳。",
            mechanicalEffect: "处于昏迷与倒地；每回合开始须执行 1 次死亡豁免（≥10 成功，<10 失败）。",
            defaultRounds: nil,
            defaultTickTiming: .startOfTurn,
            defaultSaveAttributeKey: nil,
            defaultSaveDC: 10,
            emblem: .waxSeal,
            accentHex: "#B54434",
            modifiers: ConditionTacticalModifiers(
                grantsAdvantageToAttackers: true,
                speedMultiplier: 0,
                preventsActions: true,
                breaksConcentration: true,
                automaticCriticalInMelee: true
            )
        )
    ]

    private static let byId: [String: OriginalConditionDefinition] = Dictionary(
        uniqueKeysWithValues: allConditions.map { ($0.id, $0) }
    )

    private static let byName: [String: OriginalConditionDefinition] = Dictionary(
        uniqueKeysWithValues: allConditions.map { ($0.name, $0) }
    )

    public static func find(id: String) -> OriginalConditionDefinition? {
        byId[id]
    }

    public static func find(name: String) -> OriginalConditionDefinition? {
        byName[name]
    }

    public static func conditions(in category: ConditionCategory) -> [OriginalConditionDefinition] {
        allConditions.filter { $0.category == category }
    }

    /// 【业务意图】：检查新增某条件时，是否与参战者身上已有条件产生免疫冲突或自动顶替（例如“石化”免疫“中毒/流血”，“灼烧”与“霜冻”互相抵消）。
    public static func evaluateConflict(
        adding newCondition: OriginalConditionDefinition,
        against existing: [CombatCondition]
    ) -> (isBlocked: Bool, conflictingNames: [String]) {
        var conflicts: [String] = []
        for cond in existing {
            guard let cid = cond.catalogId, let def = find(id: cid) else { continue }
            if def.immuneConditionIds.contains(newCondition.id) || newCondition.immuneConditionIds.contains(def.id) {
                conflicts.append(cond.name)
            }
        }
        return (!conflicts.isEmpty, conflicts)
    }

    /// 【业务意图】：计算参战单位当前挂着的所有条件叠加后的综合攻防与移动修正。
    public static func evaluateMatrix(for conditions: [CombatCondition]) -> ConditionMatrixReport {
        var advToAttackers = false
        var disadvAttack = false
        var speedMult = 1.0
        var preventsActions = false
        var autoCrit = false
        var dotList: [String] = []
        var warnings: [String] = []

        for cond in conditions {
            let def = cond.catalogId.flatMap { find(id: $0) } ?? find(name: cond.name)
            guard let def else { continue }
            if def.modifiers.grantsAdvantageToAttackers { advToAttackers = true }
            if def.modifiers.imposesAttackDisadvantage { disadvAttack = true }
            speedMult = min(speedMult, def.modifiers.speedMultiplier)
            if def.modifiers.preventsActions { preventsActions = true }
            if def.modifiers.automaticCriticalInMelee { autoCrit = true }
            if let expr = def.modifiers.ongoingDamageExpression,
               let dmgType = def.modifiers.ongoingDamageType {
                dotList.append("\(cond.name)：\(expr) \(dmgType.displayName)")
            }
            if def.id == "cond.armor_sundered" {
                warnings.append("破甲生效中：AC -2")
            } else if def.id == "cond.warded" {
                warnings.append("星光庇护：AC +2 / 豁免 +2")
            }
        }

        return ConditionMatrixReport(
            attackersHaveAdvantage: advToAttackers,
            attackerHasDisadvantage: disadvAttack,
            effectiveSpeedMultiplier: speedMult,
            cannotTakeActions: preventsActions,
            meleeHitsAreAutomaticCritical: autoCrit,
            ongoingDotDescriptions: dotList,
            activeWarningNotes: warnings
        )
    }
}

private extension ArcaneEmblem {
    static let candleOrangeEmblem: ArcaneEmblem = .lighthouse
}
