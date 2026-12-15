//
//  ModuleRegistry.swift
//  LoomTable
//
//  【职责说明】：定义「织局 LoomTable」多步骤演进的标准化模块插件协议与模块注册表。
//  【设计模式】：插件注册表 (Plugin Registry) + 开闭原则扩展点。
//  【设计原则】：遵循开闭原则 (OCP) 与接口隔离原则 (ISP)，清晰划分第 1 步已激活能力与后续步骤标准接入契约。
//

import Foundation

/// 【职责说明】：标识模块在当前版本中的演进状态。
/// 【设计模式】：枚举状态标识。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum FeatureModuleStatus: String, Sendable {
    /// 第 1 步已完成并投入真实使用
    case activeInStep1
    /// 领域模型与 SwiftData Schema 已就绪，功能本体按路线图在后续步骤接入
    case contractReserved

    public var displayBadge: String {
        switch self {
        case .activeInStep1: return "已上线"
        case .contractReserved: return "契约已就绪"
        }
    }
}

/// 【职责说明】：模块描述符协议，任何后续步骤新增的功能包（如骰子引擎、战斗追踪、Wiki 等）均通过此契约挂接进战役详情与案头。
/// 【设计模式】：插件契约 (Plugin Contract)。
/// 【设计原则】：遵循开闭原则 (OCP) 与依赖倒置原则 (DIP)。
public protocol IAtlasFeatureModuleDescriptor: Sendable, Identifiable {
    var id: String { get }
    var targetStep: Int { get }
    var title: String { get }
    var subtitle: String { get }
    var emblem: ArcaneEmblem { get }
    var status: FeatureModuleStatus { get }
    /// 模块依赖的核心仓储或协议名（用于架构可视化与自检）
    var contractProtocols: [String] { get }
}

/// 【职责说明】：标准模块化功能描述值对象。
/// 【设计模式】：不可变描述符结构体。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct AtlasFeatureModuleDescriptor: IAtlasFeatureModuleDescriptor {
    public let id: String
    public let targetStep: Int
    public let title: String
    public let subtitle: String
    public let emblem: ArcaneEmblem
    public let status: FeatureModuleStatus
    public let contractProtocols: [String]

    public init(
        id: String,
        targetStep: Int,
        title: String,
        subtitle: String,
        emblem: ArcaneEmblem,
        status: FeatureModuleStatus,
        contractProtocols: [String]
    ) {
        self.id = id
        self.targetStep = targetStep
        self.title = title
        self.subtitle = subtitle
        self.emblem = emblem
        self.status = status
        self.contractProtocols = contractProtocols
    }
}

/// 【职责说明】：集中管理当前系统已激活模块与第 2~5 步待挂载模块的注册表。
/// 【设计模式】：注册表模式 (Registry)。
/// 【设计原则】：遵循开闭原则 (OCP)。
public final class AtlasModuleRegistry: Sendable {
    public let registeredModules: [AtlasFeatureModuleDescriptor]

    public init() {
        self.registeredModules = [
            AtlasFeatureModuleDescriptor(
                id: "core.campaigns",
                targetStep: 1,
                title: "战役工作台与编年",
                subtitle: "战役全生命周期流转、多规则流派策略、示例世界观装载与可撤销管理",
                emblem: .astrolabe,
                status: .activeInStep1,
                contractProtocols: ["ICampaignRepository", "ICampaignLifecycleState", "IRulesetStrategy"]
            ),
            AtlasFeatureModuleDescriptor(
                id: "core.characters",
                targetStep: 2,
                title: "角色构建工作台与角色阁",
                subtitle: "16套原创职业成长蓝图、三方案属性生成、专长装备法术体系、休息升级与长图导出",
                emblem: .ravenQuill,
                status: .activeInStep1,
                contractProtocols: ["ICharacterRepository", "IRulesetStrategy", "LevelUpCharacterCommand", "CharacterRestCommand"]
            ),
            AtlasFeatureModuleDescriptor(
                id: "core.sessions",
                targetStep: 1,
                title: "团务日志卷宗",
                subtitle: "分幕开团记录、GM 火漆密注封印与悬念钩子归档",
                emblem: .ancientScroll,
                status: .activeInStep1,
                contractProtocols: ["ISessionLogRepository", "ISessionLifecycleState"]
            ),
            AtlasFeatureModuleDescriptor(
                id: "ext.dice_engine",
                targetStep: 3,
                title: "奥术多面骰盘引擎",
                subtitle: "全语法表达式解析、精确/蒙特卡洛概率图、2D刚体物理滚骰、预设库与战报回放",
                emblem: .starClock,
                status: .activeInStep1,
                contractProtocols: ["IDiceExpressionEvaluator", "DiceProbabilityEngine", "DicePhysicsWorld", "IDiceRollRepository", "IDicePresetRepository"]
            ),
            AtlasFeatureModuleDescriptor(
                id: "ext.combat_tracker",
                targetStep: 3,
                title: "先攻与战斗指挥台",
                subtitle: "5态可撤销状态机、44种原创生物模板、24种条件矩阵、抗性弱点伤疗台与GM/玩家双视图",
                emblem: .crossedBlades,
                status: .activeInStep1,
                contractProtocols: ["ICombatEncounterState", "CombatDamageResolutionEngine", "CombatTurnAndConditionEngine", "ICombatEncounterRepository"]
            ),
            AtlasFeatureModuleDescriptor(
                id: "ext.campaign_wiki",
                targetStep: 4,
                title: "战役设定集 Wiki 与编年史",
                subtitle: "五类深度条目、[[双向链接]]、星图关系网、自定义历法编年史、全站检索与 GM 备团工坊",
                emblem: .waxSeal,
                status: .activeInStep1,
                contractProtocols: ["INPCRepository", "ILocationRepository", "IQuestRepository", "IItemRepository", "IFactionRepository", "IChronicleEventRepository"]
            ),
            AtlasFeatureModuleDescriptor(
                id: "ext.session_live",
                targetStep: 5,
                title: "团务深化 · Widget · Live Activity · 快捷指令",
                subtitle: "开团台计时/场景/出席/手卡、灵动岛实时团务与战斗视图、4款小组件矩阵及 Siri 捷径",
                emblem: .hourglass,
                status: .activeInStep1,
                contractProtocols: ["SessionTimingAndSceneEngine", "SessionRecapAggregatorEngine", "ILiveActivitySessionController", "SharedWidgetSnapshotStore", "LoomTableAppShortcutsProvider"]
            ),
            AtlasFeatureModuleDescriptor(
                id: "ext.world_atlas",
                targetStep: 6,
                title: "星图世界地图与剧场模式",
                subtitle: "基于 Location 归一化坐标与 LocationMapEmbedContract 的手绘星图多图层缩放、迷雾与战棋网格",
                emblem: .lighthouse,
                status: .contractReserved,
                contractProtocols: ["ILocationRepository", "Location.mapCoordinateX/Y", "LocationMapEmbedContract"]
            ),
            AtlasFeatureModuleDescriptor(
                id: "ext.sync_and_export",
                targetStep: 7,
                title: "CloudKit 同步 · Markdown/PDF · 商业化",
                subtitle: "iCloud 跨设备无感同步、Markdown/PDF 整卷导出与 StoreKit 2 赞助体系",
                emblem: .arcaneKey,
                status: .contractReserved,
                contractProtocols: ["LoomTableSchema", "PersistenceJSONCodec", "DomainEventBus"]
            )
        ]
    }

    public var activeModules: [AtlasFeatureModuleDescriptor] {
        registeredModules.filter { $0.status == .activeInStep1 }
    }

    public var reservedModules: [AtlasFeatureModuleDescriptor] {
        registeredModules.filter { $0.status == .contractReserved }
    }
}
