//
//  DomainEnums.swift
//  LoomTable
//
//  【职责说明】：定义「织局 LoomTable」全领域通用的枚举与分类标识。
//  【设计模式】：与策略模式 (Strategy) 及状态模式 (State) 协同，作为规则族与生命周期状态的强类型键值。
//  【设计原则】：遵循开闭原则 (OCP) 与单一职责原则 (SRP)，所有枚举严格遵循 Sendable/Codable/Identifiable。
//

import Foundation

/// 【职责说明】：标识战役与角色所遵循的桌面角色扮演规则引擎风格（规则系统无关抽象的核心分类）。
/// 【设计模式】：策略模式键值，供 `RulesetStrategyRegistry` 动态分发对应的规则策略实例。
/// 【设计原则】：遵循开闭原则 (OCP)，新增规则流派时无需改动领域实体结构。
public enum RulesetKind: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    /// 经典奇幻 d20 精神流派（六维属性、修正值与熟练等级制，完全原创表述）
    case classicFantasy
    /// 秘境调查 d100 精神流派（高细分调查技能、半值与五分之一极限判定）
    case eldritchMystery
    /// 叙事轻规则流派（五维风骨阶梯值、注重剧情推进与标签特质）
    case narrativeFreeform
    /// 自由定制规则流派（支持桌面主持人完全自定义属性键与数值域）
    case custom

    public var id: String { rawValue }

    /// 面向界面的中文简称。
    public var displayName: String {
        switch self {
        case .classicFantasy: return "经典奇幻 · d20"
        case .eldritchMystery: return "秘境调查 · d100"
        case .narrativeFreeform: return "叙事轻规 · 五象"
        case .custom: return "自定义法则"
        }
    }

    /// 规则流派短徽章文本。
    public var shortBadge: String {
        switch self {
        case .classicFantasy: return "D20 奇幻"
        case .eldritchMystery: return "D100 调查"
        case .narrativeFreeform: return "叙事轻规"
        case .custom: return "自订法则"
        }
    }

    /// 规则流派的简明说明（完全原创自述）。
    public var summaryDescription: String {
        switch self {
        case .classicFantasy:
            return "六维基础属性配合调整值与等级阶梯，适合剑与奥术的冒险长卷。"
        case .eldritchMystery:
            return "百分制调查判定配合困难/极难阈值，适合悬疑、探索与理智拉锯。"
        case .narrativeFreeform:
            return "五象风骨 1~5 阶梯加权，重故事标签与人物抉择，低算术门槛。"
        case .custom:
            return "由主持人自由增删属性名、资源条与判定尺度，适配任何桌规。"
        }
    }
}

/// 【职责说明】：标识当前用户在某场战役中扮演的桌台席位身份。
/// 【设计模式】：无（领域值枚举）。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum TableRole: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    /// 守秘人 / 主持人 / 地下城主（拥有密注视图与全盘统筹权）
    case gameMaster
    /// 冒险者 / 玩家（聚焦自身角色卡、公开团务与冒险笔记）
    case player

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .gameMaster: return "主持人 (GM)"
        case .player: return "玩家 (PL)"
        }
    }

    public var shortTitle: String {
        switch self {
        case .gameMaster: return "GM 掌局"
        case .player: return "PL 参演"
        }
    }
}

/// 【职责说明】：战役生命周期阶段枚举，与 `ICampaignLifecycleState` 状态机一一对应。
/// 【设计模式】：状态模式 (State) 的持久化标识键。
/// 【设计原则】：遵循开闭原则 (OCP) 与单一职责原则 (SRP)。
public enum CampaignPhase: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    /// 筹备草稿：世界观、初始角色与零号团准备中
    case drafting
    /// 热映开团：常规推进中的活跃战役
    case active
    /// 休整封存：暂时搁置等待档期或下一幕开启
    case hiatus
    /// 终章完结：主线已迎来结局，进入典藏状态
    case concluded
    /// 归档秘藏：移入深层书库但保留全量卷宗
    case archived

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .drafting: return "筹备中"
        case .active: return "连载开团"
        case .hiatus: return "休整待续"
        case .concluded: return "终章完结"
        case .archived: return "秘藏归档"
        }
    }
}

/// 【职责说明】：单次团务日志（Session）生命周期状态枚举。
/// 【设计模式】：状态模式 (State) 的持久化标识键。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum SessionPhase: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    /// 预定筹划：已定下团期与提纲，尚未开团
    case planned
    /// 正在开团：桌台实时进行中
    case inProgress
    /// 战报复盘：已开团并整理完公开战报
    case recapped
    /// 火漆封卷：确认定稿并加盖火漆印记
    case sealed

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .planned: return "筹划提纲"
        case .inProgress: return "桌台进行中"
        case .recapped: return "战报已录"
        case .sealed: return "火漆封卷"
        }
    }
}

/// 【职责说明】：非玩家角色（NPC）对玩家队伍的当前态度倾向。
/// 【设计模式】：无（领域枚举）。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum NPCDisposition: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case devoted
    case friendly
    case neutral
    case wary
    case hostile
    case unknown

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .devoted: return "生死相托"
        case .friendly: return "友善同盟"
        case .neutral: return "中立观望"
        case .wary: return "戒备猜疑"
        case .hostile: return "公开敌对"
        case .unknown: return "立场未明"
        }
    }
}

/// 【职责说明】：角色或 NPC 的生存/存续状态。
/// 【设计模式】：无（领域枚举）。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum EntityVitalStatus: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case alive
    case missing
    case incapacitated
    case deceased
    case transcendent

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .alive: return "在世"
        case .missing: return "失踪"
        case .incapacitated: return "重创失能"
        case .deceased: return "陨落"
        case .transcendent: return "超凡/未知态"
        }
    }
}

/// 【职责说明】：世界地点的地理尺度层级。
/// 【设计模式】：无（领域枚举）。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum LocationScale: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case planeOrWorld
    case continent
    case region
    case settlement
    case district
    case landmark
    case dungeonOrInterior

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .planeOrWorld: return "位面 / 星界"
        case .continent: return "大陆 / 洋域"
        case .region: return "行省 / 疆域"
        case .settlement: return "城镇 / 港湾"
        case .district: return "街区 / 辖区"
        case .landmark: return "地标 / 建筑"
        case .dungeonOrInterior: return "秘境 / 地下城"
        }
    }
}

/// 【职责说明】：战役任务（Quest）的剧情分类。
/// 【设计模式】：无（领域枚举）。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum QuestCategory: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case mainChronicle
    case personalArc
    case factionContract
    case investigation
    case bountyOrErrand

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .mainChronicle: return "主线编年"
        case .personalArc: return "个人宿命"
        case .factionContract: return "阵营契约"
        case .investigation: return "秘闻调查"
        case .bountyOrErrand: return "悬赏委托"
        }
    }
}

/// 【职责说明】：战役任务当前推进状态。
/// 【设计模式】：无（领域枚举）。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum QuestStatus: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case rumored
    case active
    case blocked
    case completed
    case failed
    case abandoned

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .rumored: return "风闻线索"
        case .active: return "追踪中"
        case .blocked: return "受阻搁置"
        case .completed: return "已达成"
        case .failed: return "已倾覆"
        case .abandoned: return "已放弃"
        }
    }
}

/// 【职责说明】：任务优先级等级。
/// 【设计模式】：无（领域枚举）。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum QuestPriority: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case urgent
    case high
    case normal
    case low

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .urgent: return "十万火急"
        case .high: return "要务"
        case .normal: return "常规"
        case .low: return "余暇"
        }
    }
}

/// 【职责说明】：物品分类枚举（覆盖装备、消耗品、奥术遗物与线索物证）。
/// 【设计模式】：无（领域枚举）。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum ItemCategory: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case weapon
    case armor
    case arcaneRelic
    case consumable
    case clueDocument
    case toolKit
    case treasure

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .weapon: return "兵刃"
        case .armor: return "护甲"
        case .arcaneRelic: return "奥术遗物"
        case .consumable: return "消耗品"
        case .clueDocument: return "线索手札"
        case .toolKit: return "仪具套装"
        case .treasure: return "珍宝货币"
        }
    }
}

/// 【职责说明】：物品稀有度枚举。
/// 【设计模式】：无（领域枚举）。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum ItemRarity: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case common
    case uncommon
    case rare
    case mythic
    case uniqueRelic

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .common: return "寻常"
        case .uncommon: return "精良"
        case .rare: return "珍稀"
        case .mythic: return "秘传"
        case .uniqueRelic: return "唯一圣物"
        }
    }
}

/// 【职责说明】：骰子投掷模式（为后续骰子引擎预留完整语义）。
/// 【设计模式】：无（领域枚举）。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum RollMode: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case normal
    case advantage
    case disadvantage
    case exploding
    case secretGM

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .normal: return "标准投掷"
        case .advantage: return "优势 (取高)"
        case .disadvantage: return "劣势 (取低)"
        case .exploding: return "爆骰连投"
        case .secretGM: return "暗骰 (仅 GM)"
        }
    }
}

/// 【职责说明】：先攻战斗遭遇状态枚举（为后续战斗追踪模块预留完整语义）。
/// 【设计模式】：无（领域枚举）。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum EncounterStatus: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case preparing
    case active
    case paused
    case resolved

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .preparing: return "布阵中"
        case .active: return "交锋进行中"
        case .paused: return "战局暂停"
        case .resolved: return "战果已结"
        }
    }
}

/// 【职责说明】：先攻列表内参战单位的阵营立场。
/// 【设计模式】：无（领域枚举）。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum CombatantSide: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case party
    case ally
    case neutral
    case enemy
    case hazard

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .party: return "冒险小队"
        case .ally: return "友军援护"
        case .neutral: return "中立第三方"
        case .enemy: return "敌对威胁"
        case .hazard: return "环境机关"
        }
    }
}

/// 【职责说明】：12 种可由 `ArcaneSigilCanvas` 程序化矢量绘制的奥术/星象纹章枚举。
/// 【设计模式】：与设计系统 Canvas 绘制组件协同，替代静态外部图标图片。
/// 【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)。
public enum ArcaneEmblem: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case starClock
    case anchorShield
    case ravenQuill
    case astrolabe
    case ancientScroll
    case waxSeal
    case crossedBlades
    case hourglass
    case lighthouse
    case arcaneKey
    case crescentMoon
    case thornCrown

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .starClock: return "星钟齿轮"
        case .anchorShield: return "铁锚徽盾"
        case .ravenQuill: return "渡鸦羽笔"
        case .astrolabe: return "黄铜星盘"
        case .ancientScroll: return "秘契古卷"
        case .waxSeal: return "火漆印记"
        case .crossedBlades: return "双剑纹章"
        case .hourglass: return "流砂时漏"
        case .lighthouse: return "雾港灯塔"
        case .arcaneKey: return "秘门铜钥"
        case .crescentMoon: return "银月弦弓"
        case .thornCrown: return "荆棘王冠"
        }
    }
}

/// 【职责说明】：「星图羊皮纸 · Arcane Atlas」双视觉主题模式切换枚举。
/// 【设计模式】：抽象工厂模式 (Abstract Factory) 的产品族选择键。
/// 【设计原则】：遵循开闭原则 (OCP)。
public enum ArcaneThemeMode: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    /// 深墨蓝夜幕星图（夜间开团 / 烛火控制台风格，默认）
    case midnightAtlas
    /// 羊皮纸米白昼卷（高亮手抄本 / 设定集阅览风格）
    case candlelightParchment

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .midnightAtlas: return "深墨星图（夜幕）"
        case .candlelightParchment: return "烛光羊皮（昼卷）"
        }
    }
}

/// 【职责说明】：多面骰几何面数枚举，用于 `PolyhedralDiceCanvas` 绘制与后续骰子引擎共用。
/// 【设计模式】：无（领域几何值枚举）。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum DieKind: Int, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case d4 = 4
    case d6 = 6
    case d8 = 8
    case d10 = 10
    case d12 = 12
    case d20 = 20
    case d100 = 100

    public var id: Int { rawValue }

    public var label: String { "d\(rawValue)" }
}
