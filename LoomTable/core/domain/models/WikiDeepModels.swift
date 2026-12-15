//
//  WikiDeepModels.swift
//  LoomTable
//
//  【职责说明】：定义战役设定集 Wiki 五大核心条目（NPC / 地点 / 任务 / 物品 / 派系）的深度档案值对象、有向关系图模型、双向链接索引与访问足迹模型。
//  【设计模式】：值对象模式 (Value Object) + 组合树/图结构契约，支持向后兼容地挂载到既有领域实体。
//  【设计原则】：遵循单一职责原则 (SRP)、开闭原则 (OCP) 与接口隔离原则 (ISP)。
//

import Foundation

// MARK: - 1. 设定集实体总类与统一引用

/// 【职责说明】：标识设定集 Wiki 五大核心条目类型，用于全站检索、双向链接解析、星图节点着色与路由跳转。
/// 【设计模式】：策略与路由分发枚举。
/// 【设计原则】：遵循开闭原则 (OCP) 与单一职责原则 (SRP)。
public enum WikiEntityKind: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case npc
    case location
    case quest
    case item
    case faction

    public var id: String { rawValue }

    /// 面向界面展示的中文分类名称。
    public var displayName: String {
        switch self {
        case .npc: return "人物 NPC"
        case .location: return "世界地点"
        case .quest: return "任务编年"
        case .item: return "遗物财宝"
        case .faction: return "势力派系"
        }
    }

    /// 紧凑短徽章名称。
    public var shortLabel: String {
        switch self {
        case .npc: return "NPC"
        case .location: return "地点"
        case .quest: return "任务"
        case .item: return "物品"
        case .faction: return "派系"
        }
    }

    /// 用于 `[[类型:条目名]]` 前缀消歧的标准前缀集合。
    public var linkPrefixes: [String] {
        switch self {
        case .npc: return ["NPC", "人物", "角色", "npc"]
        case .location: return ["地点", "地标", "区域", "loc", "location"]
        case .quest: return ["任务", "线索", "quest"]
        case .item: return ["物品", "遗物", "道具", "item"]
        case .faction: return ["派系", "阵营", "势力", "faction"]
        }
    }

    /// 默认代表纹章。
    public var defaultEmblem: ArcaneEmblem {
        switch self {
        case .npc: return .ravenQuill
        case .location: return .lighthouse
        case .quest: return .ancientScroll
        case .item: return .arcaneKey
        case .faction: return .anchorShield
        }
    }

    /// 在星图关系网与长图导出中的默认点缀色十六进制值。
    public var accentHex: String {
        switch self {
        case .npc: return "#E5C17B"
        case .location: return "#56B497"
        case .quest: return "#DF7435"
        case .item: return "#8B7BE8"
        case .faction: return "#D95F4D"
        }
    }
}

/// 【职责说明】：跨类型 Wiki 实体的轻量级统一索引摘要，用于条目选择器、星图节点与反向链接面板展示。
/// 【设计模式】：投影值对象 (Projection DTO)。
/// 【设计原则】：遵循迪米特法则 (LoD) 与接口隔离原则 (ISP)。
public struct WikiEntityRef: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public let campaignId: UUID
    public let kind: WikiEntityKind
    public var title: String
    public var subtitle: String
    public var statusBadge: String
    public var emblem: ArcaneEmblem
    public var accentHex: String
    public var tags: [String]
    public var updatedAt: Date

    public init(
        id: UUID,
        campaignId: UUID,
        kind: WikiEntityKind,
        title: String,
        subtitle: String = "",
        statusBadge: String = "",
        emblem: ArcaneEmblem? = nil,
        accentHex: String? = nil,
        tags: [String] = [],
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.campaignId = campaignId
        self.kind = kind
        self.title = title
        self.subtitle = subtitle
        self.statusBadge = statusBadge
        self.emblem = emblem ?? kind.defaultEmblem
        self.accentHex = accentHex ?? kind.accentHex
        self.tags = tags
        self.updatedAt = updatedAt
    }

    /// 生成标准双括号 Wiki 语法字符串（如 `"[[老钟匠布伦南]]"`）。
    public var wikiLinkToken: String {
        "[[\(title)]]"
    }
}

// MARK: - 2. 有向关系与羁绊模型

/// 【职责说明】：描述设定集节点之间的 16 种语义化连线关系（含方向性、逆向称谓、线型与色相）。
/// 【设计模式】：策略属性枚举。
/// 【设计原则】：遵循开闭原则 (OCP)。
public enum EntityRelationKind: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case ally
    case rival
    case mentor
    case subordinate
    case family
    case debt
    case suspicion
    case employer
    case beloved
    case nemesis
    case memberOf
    case guards
    case seeks
    case possesses
    case locatedAt
    case triggers

    public var id: String { rawValue }

    /// 正向关系中文标签（由源节点指向目标节点）。
    public var displayName: String {
        switch self {
        case .ally: return "同盟"
        case .rival: return "竞争对手"
        case .mentor: return "师承引导"
        case .subordinate: return "效忠从属"
        case .family: return "血亲宗族"
        case .debt: return "恩怨债务"
        case .suspicion: return "暗中疑忌"
        case .employer: return "雇佣委托"
        case .beloved: return "挚爱羁绊"
        case .nemesis: return "不共戴天"
        case .memberOf: return "隶属成员"
        case .guards: return "驻守看管"
        case .seeks: return "追寻探查"
        case .possesses: return "持有保管"
        case .locatedAt: return "位于此地"
        case .triggers: return "诱发线索"
        }
    }

    /// 反向读取时的对称说明标签。
    public var reverseLabel: String {
        switch self {
        case .ally: return "同盟"
        case .rival: return "互为宿敌"
        case .mentor: return "门生受教于"
        case .subordinate: return "统御支配"
        case .family: return "血亲"
        case .debt: return "债主/施恩者"
        case .suspicion: return "被猜疑"
        case .employer: return "受雇于"
        case .beloved: return "彼此挚爱"
        case .nemesis: return "宿命死敌"
        case .memberOf: return "拥有成员"
        case .guards: return "被守卫"
        case .seeks: return "被追寻"
        case .possesses: return "归属于"
        case .locatedAt: return "驻留人物/物件"
        case .triggers: return "由此引发"
        }
    }

    /// 关系语义是否具有强方向性。
    public var isDirected: Bool {
        switch self {
        case .ally, .rival, .family, .beloved, .nemesis:
            return false
        default:
            return true
        }
    }

    /// 是否以虚线星轨绘制（通常代表秘密、猜忌或隐蔽联系）。
    public var isDashed: Bool {
        switch self {
        case .suspicion, .debt, .seeks, .triggers:
            return true
        default:
            return false
        }
    }

    /// 星轨连线默认点缀色。
    public var colorHex: String {
        switch self {
        case .ally, .beloved, .mentor: return "#56B497"
        case .rival, .nemesis, .suspicion: return "#D95F4D"
        case .debt, .employer, .triggers: return "#DF7435"
        case .family, .memberOf, .subordinate: return "#C89B54"
        case .guards, .locatedAt, .possesses, .seeks: return "#7EA2D6"
        }
    }
}

/// 【职责说明】：NPC 档案中的单条有向羁绊关系边，可指向另一位 NPC、派系、地点或任务。
/// 【设计模式】：图边值对象 (Graph Edge Value Object)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct NPCRelationshipEdge: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public var targetEntityId: UUID
    public var targetKind: WikiEntityKind
    public var targetDisplayName: String
    public var relationKind: EntityRelationKind
    /// 关系强度（1 = 微弱关联 ~ 5 = 生死攸关）
    public var intensity: Int
    public var note: String
    public var isSecretToPlayers: Bool

    public init(
        id: UUID = UUID(),
        targetEntityId: UUID,
        targetKind: WikiEntityKind = .npc,
        targetDisplayName: String,
        relationKind: EntityRelationKind = .ally,
        intensity: Int = 3,
        note: String = "",
        isSecretToPlayers: Bool = false
    ) {
        self.id = id
        self.targetEntityId = targetEntityId
        self.targetKind = targetKind
        self.targetDisplayName = targetDisplayName
        self.relationKind = relationKind
        self.intensity = max(1, min(5, intensity))
        self.note = note
        self.isSecretToPlayers = isSecretToPlayers
    }
}

// MARK: - 3. NPC 深度 Wiki 档案

/// 【职责说明】：深化 NPC 领域实体的扩展档案，包含性格/动机、阵营、GM与玩家双轨描述、程序化纹章肖像、有向羁绊与战斗模板关联。
/// 【设计模式】：扩展组合值对象 (Extension Profile Value Object)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)。
public struct NPCWikiProfile: Codable, Sendable, Equatable, Hashable {
    /// 性格特征与习惯细节
    public var personalityTraits: String
    /// 核心动机与渴望
    public var motivations: String
    /// 阵营倾向或处世信条（如 "守序中立 · 规矩至上"）
    public var alignmentOrEthos: String
    /// 玩家公开可见的人物档案描述（支持 `[[双向链接]]`）
    public var playerVisibleDescription: String
    /// 主持人私密备注与幕后真相（支持 `[[双向链接]]`，仅 GM 揭封查看）
    public var gmPrivateNotes: String
    /// 程序化纹章肖像配置（为 nil 时自动按 NPC 纹章与阵营派生）
    public var heraldry: CharacterHeraldryConfig?
    /// 有向羁绊关系图边集合
    public var relationships: [NPCRelationshipEdge]
    /// 常驻或关联地点 ID（除 homeLocationId 外的扩展关联）
    public var linkedLocationIds: [UUID]
    /// 关联任务 ID
    public var linkedQuestIds: [UUID]
    /// 关联或随身关键物品 ID
    public var linkedItemIds: [UUID]
    /// 从 Step 3 生物模板库迁入或绑定的模板 ID（如 `"cult.abyssal_bell_warden"`）
    public var creatureTemplateId: String?
    /// 曾经参战的战斗遭遇 ID 列表
    public var encounterAppearances: [UUID]

    public init(
        personalityTraits: String = "",
        motivations: String = "",
        alignmentOrEthos: String = "",
        playerVisibleDescription: String = "",
        gmPrivateNotes: String = "",
        heraldry: CharacterHeraldryConfig? = nil,
        relationships: [NPCRelationshipEdge] = [],
        linkedLocationIds: [UUID] = [],
        linkedQuestIds: [UUID] = [],
        linkedItemIds: [UUID] = [],
        creatureTemplateId: String? = nil,
        encounterAppearances: [UUID] = []
    ) {
        self.personalityTraits = personalityTraits
        self.motivations = motivations
        self.alignmentOrEthos = alignmentOrEthos
        self.playerVisibleDescription = playerVisibleDescription
        self.gmPrivateNotes = gmPrivateNotes
        self.heraldry = heraldry
        self.relationships = relationships
        self.linkedLocationIds = linkedLocationIds
        self.linkedQuestIds = linkedQuestIds
        self.linkedItemIds = linkedItemIds
        self.creatureTemplateId = creatureTemplateId
        self.encounterAppearances = encounterAppearances
    }
}

// MARK: - 4. 地点深度 Wiki 档案

/// 【职责说明】：地点精细分类，覆盖定居点、地城、遗迹、兴趣点、荒野与圣所。
/// 【设计模式】：分类枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum LocationCategory: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case settlement
    case dungeon
    case ruin
    case pointOfInterest
    case wilderness
    case sanctum

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .settlement: return "定居点"
        case .dungeon: return "地城秘窟"
        case .ruin: return "古代遗迹"
        case .pointOfInterest: return "兴趣点"
        case .wilderness: return "荒野险境"
        case .sanctum: return "秘仪圣所"
        }
    }

    public var defaultEmblem: ArcaneEmblem {
        switch self {
        case .settlement: return .lighthouse
        case .dungeon: return .arcaneKey
        case .ruin: return .hourglass
        case .pointOfInterest: return .astrolabe
        case .wilderness: return .crescentMoon
        case .sanctum: return .starClock
        }
    }
}

/// 【职责说明】：地点流传的传闻或秘密线索条目，支持真伪标记与是否对玩家公开。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct LocationRumorEntry: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public var title: String
    public var content: String
    public var isTrue: Bool
    public var isRevealedToPlayers: Bool

    public init(
        id: UUID = UUID(),
        title: String,
        content: String,
        isTrue: Bool = true,
        isRevealedToPlayers: Bool = false
    ) {
        self.id = id
        self.title = title
        self.content = content
        self.isTrue = isTrue
        self.isRevealedToPlayers = isRevealedToPlayers
    }
}

/// 【职责说明】：记录冒险小队在某次团务到访该地点的足迹摘要。
/// 【设计模式】：审计值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct LocationVisitRecord: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public var sessionId: UUID?
    public var sessionNumber: Int?
    public var inGameDateLabel: String
    public var summary: String
    public var visitedAt: Date

    public init(
        id: UUID = UUID(),
        sessionId: UUID? = nil,
        sessionNumber: Int? = nil,
        inGameDateLabel: String = "",
        summary: String,
        visitedAt: Date = Date()
    ) {
        self.id = id
        self.sessionId = sessionId
        self.sessionNumber = sessionNumber
        self.inGameDateLabel = inGameDateLabel
        self.summary = summary
        self.visitedAt = visitedAt
    }
}

/// 【职责说明】：为 Step 6「世界交互地图与剧场模式」预留的地点嵌入地图契约（本步仅作契约展示，不实现地图画布）。
/// 【设计模式】：扩展契约值对象 (Reserved Contract DTO)。
/// 【设计原则】：遵循开闭原则 (OCP)。
public struct LocationMapEmbedContract: Codable, Sendable, Equatable, Hashable {
    public var isMapEmbeddingReserved: Bool
    public var preferredGridType: String
    public var scaleMetersPerCell: Double
    public var theaterBackdropStyle: String

    public init(
        isMapEmbeddingReserved: Bool = true,
        preferredGridType: String = "hex-or-square",
        scaleMetersPerCell: Double = 5.0,
        theaterBackdropStyle: String = "parchment-contour"
    ) {
        self.isMapEmbeddingReserved = isMapEmbeddingReserved
        self.preferredGridType = preferredGridType
        self.scaleMetersPerCell = scaleMetersPerCell
        self.theaterBackdropStyle = theaterBackdropStyle
    }
}

/// 【职责说明】：深化地点领域实体的扩展档案，覆盖分类、行政体制、传闻秘密、到访履历与关联 NPC/任务/物品。
/// 【设计模式】：扩展组合值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct LocationWikiProfile: Codable, Sendable, Equatable, Hashable {
    public var category: LocationCategory
    /// 行政管辖与秩序格局（如 "议会共治 · 宵禁港"）
    public var governanceAndOrder: String
    /// 险度详细备注（与 hazardRating 0~10 协同）
    public var dangerNotes: String
    /// 传闻与暗门秘密列表
    public var rumors: [LocationRumorEntry]
    /// 冒险队到访记录
    public var visitHistory: [LocationVisitRecord]
    /// 关联居民或关键 NPC ID
    public var residentNPCIds: [UUID]
    /// 关联任务 ID
    public var linkedQuestIds: [UUID]
    /// 关联存放或产出物品 ID
    public var linkedItemIds: [UUID]
    /// 面向玩家的公开地貌与人文百科（支持 `[[双向链接]]`）
    public var playerLoreNotes: String
    /// Step 6 嵌入地图与剧场模式预留契约
    public var mapEmbedContract: LocationMapEmbedContract

    public init(
        category: LocationCategory = .settlement,
        governanceAndOrder: String = "",
        dangerNotes: String = "",
        rumors: [LocationRumorEntry] = [],
        visitHistory: [LocationVisitRecord] = [],
        residentNPCIds: [UUID] = [],
        linkedQuestIds: [UUID] = [],
        linkedItemIds: [UUID] = [],
        playerLoreNotes: String = "",
        mapEmbedContract: LocationMapEmbedContract = LocationMapEmbedContract()
    ) {
        self.category = category
        self.governanceAndOrder = governanceAndOrder
        self.dangerNotes = dangerNotes
        self.rumors = rumors
        self.visitHistory = visitHistory
        self.residentNPCIds = residentNPCIds
        self.linkedQuestIds = linkedQuestIds
        self.linkedItemIds = linkedItemIds
        self.playerLoreNotes = playerLoreNotes
        self.mapEmbedContract = mapEmbedContract
    }
}

// MARK: - 5. 任务深度 Wiki 档案（多阶段 + 分支 + 线索板 + 状态机审计）

/// 【职责说明】：描述任务某个阶段内的可选剧情分支与完成条件。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct QuestBranchOption: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public var title: String
    public var conditionDescription: String
    public var consequenceNote: String
    public var isChosen: Bool

    public init(
        id: UUID = UUID(),
        title: String,
        conditionDescription: String = "",
        consequenceNote: String = "",
        isChosen: Bool = false
    ) {
        self.id = id
        self.title = title
        self.conditionDescription = conditionDescription
        self.consequenceNote = consequenceNote
        self.isChosen = isChosen
    }
}

/// 【职责说明】：多阶段任务日志的单幕阶段，包含目标、完成条件、分支选项与完成态。
/// 【设计模式】：组合值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct QuestStage: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public var stageOrder: Int
    public var title: String
    public var detail: String
    public var completionCondition: String
    public var isCompleted: Bool
    public var branches: [QuestBranchOption]

    public init(
        id: UUID = UUID(),
        stageOrder: Int,
        title: String,
        detail: String = "",
        completionCondition: String = "",
        isCompleted: Bool = false,
        branches: [QuestBranchOption] = []
    ) {
        self.id = id
        self.stageOrder = max(1, stageOrder)
        self.title = title
        self.detail = detail
        self.completionCondition = completionCondition
        self.isCompleted = isCompleted
        self.branches = branches
    }
}

/// 【职责说明】：线索板上单条线索的收集与破译状态。
/// 【设计模式】：状态枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum ClueDiscoveryStatus: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case hidden
    case rumored
    case discovered
    case decoded

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .hidden: return "未揭露"
        case .rumored: return "风闻传言"
        case .discovered: return "已入手"
        case .decoded: return "已破译归档"
        }
    }
}

/// 【职责说明】：任务线索板上的单条物证或情报线索，可挂接来源条目与关联幕次。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct QuestClueEntry: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public var title: String
    public var summary: String
    public var status: ClueDiscoveryStatus
    public var sourceEntityId: UUID?
    public var sourceEntityKind: WikiEntityKind?
    public var sourceEntityName: String
    public var discoveredInSessionNumber: Int?
    public var gmInterpretation: String

    public init(
        id: UUID = UUID(),
        title: String,
        summary: String,
        status: ClueDiscoveryStatus = .hidden,
        sourceEntityId: UUID? = nil,
        sourceEntityKind: WikiEntityKind? = nil,
        sourceEntityName: String = "",
        discoveredInSessionNumber: Int? = nil,
        gmInterpretation: String = ""
    ) {
        self.id = id
        self.title = title
        self.summary = summary
        self.status = status
        self.sourceEntityId = sourceEntityId
        self.sourceEntityKind = sourceEntityKind
        self.sourceEntityName = sourceEntityName
        self.discoveredInSessionNumber = discoveredInSessionNumber
        self.gmInterpretation = gmInterpretation
    }
}

/// 【职责说明】：记录任务状态机每次跃迁的审计条目，支撑编年追溯与任务链导出。
/// 【设计模式】：审计日志值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct QuestStatusTransitionLog: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public var fromStatus: QuestStatus
    public var toStatus: QuestStatus
    public var reason: String
    public var sessionNumber: Int?
    public var timestamp: Date

    public init(
        id: UUID = UUID(),
        fromStatus: QuestStatus,
        toStatus: QuestStatus,
        reason: String = "",
        sessionNumber: Int? = nil,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.fromStatus = fromStatus
        self.toStatus = toStatus
        self.reason = reason
        self.sessionNumber = sessionNumber
        self.timestamp = timestamp
    }
}

/// 【职责说明】：深化任务领域实体的扩展档案，包含委托人/派系、多阶段日志、线索板与全关联图谱索引。
/// 【设计模式】：扩展组合值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct QuestWikiProfile: Codable, Sendable, Equatable, Hashable {
    /// 实际委托人或幕后资助者说明
    public var clientOrSponsorName: String
    /// 关联委托派系 ID
    public var clientFactionId: UUID?
    /// 多阶段任务链与分支日志
    public var stages: [QuestStage]
    /// 线索板收集追踪列表
    public var clues: [QuestClueEntry]
    /// 关联关键 NPC ID 列表
    public var relatedNPCIds: [UUID]
    /// 关联地点 ID 列表
    public var relatedLocationIds: [UUID]
    /// 关联任务道具或战利品 ID 列表
    public var relatedItemIds: [UUID]
    /// 关联前置/后续任务 ID（用于任务链长图导出）
    public var chainedQuestIds: [UUID]
    /// 关联战斗遭遇 ID（完成遭遇可辅助推进任务）
    public var linkedEncounterIds: [UUID]
    /// 状态机流转审计历史
    public var transitionHistory: [QuestStatusTransitionLog]

    public init(
        clientOrSponsorName: String = "",
        clientFactionId: UUID? = nil,
        stages: [QuestStage] = [],
        clues: [QuestClueEntry] = [],
        relatedNPCIds: [UUID] = [],
        relatedLocationIds: [UUID] = [],
        relatedItemIds: [UUID] = [],
        chainedQuestIds: [UUID] = [],
        linkedEncounterIds: [UUID] = [],
        transitionHistory: [QuestStatusTransitionLog] = []
    ) {
        self.clientOrSponsorName = clientOrSponsorName
        self.clientFactionId = clientFactionId
        self.stages = stages
        self.clues = clues
        self.relatedNPCIds = relatedNPCIds
        self.relatedLocationIds = relatedLocationIds
        self.relatedItemIds = relatedItemIds
        self.chainedQuestIds = chainedQuestIds
        self.linkedEncounterIds = linkedEncounterIds
        self.transitionHistory = transitionHistory
    }
}

// MARK: - 6. 物品与战利品深度 Wiki 档案（流转台账）

/// 【职责说明】：标识物品持有方类别（PC / NPC / 地点存放 / 派系金库 / 遗失未明）。
/// 【设计模式】：枚举分类。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum ItemCustodyHolderKind: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case playerCharacter
    case npc
    case locationStash
    case factionVault
    case unclaimedOrLost

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .playerCharacter: return "冒险者持有"
        case .npc: return "NPC 持有"
        case .locationStash: return "藏于地点"
        case .factionVault: return "派系库藏"
        case .unclaimedOrLost: return "去向未明"
        }
    }
}

/// 【职责说明】：物品或神器流转历史单条记录（记录由谁交予谁、发生幕次与缘由）。
/// 【设计模式】：不可变审计值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ItemCustodyRecord: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public var fromHolderName: String
    public var toHolderName: String
    public var toHolderKind: ItemCustodyHolderKind
    public var toEntityId: UUID?
    public var sessionNumber: Int?
    public var inGameDateLabel: String
    public var reason: String
    public var timestamp: Date

    public init(
        id: UUID = UUID(),
        fromHolderName: String,
        toHolderName: String,
        toHolderKind: ItemCustodyHolderKind,
        toEntityId: UUID? = nil,
        sessionNumber: Int? = nil,
        inGameDateLabel: String = "",
        reason: String = "",
        timestamp: Date = Date()
    ) {
        self.id = id
        self.fromHolderName = fromHolderName
        self.toHolderName = toHolderName
        self.toHolderKind = toHolderKind
        self.toEntityId = toEntityId
        self.sessionNumber = sessionNumber
        self.inGameDateLabel = inGameDateLabel
        self.reason = reason
        self.timestamp = timestamp
    }
}

/// 【职责说明】：深化物品/战利品台账的扩展档案，覆盖估值、存放位置、同调持有者名称与流转交接历史。
/// 【设计模式】：扩展组合值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ItemWikiProfile: Codable, Sendable, Equatable, Hashable {
    /// 标准化货币估值（例如 280.0）
    public var estimatedValueGold: Double
    /// 货币单位（例如 "银索尔"、"金星币"）
    public var currencyUnit: String
    /// 当前保管/持有方式类别
    public var holderKind: ItemCustodyHolderKind
    /// 当前持有者或存放地的可读名称
    public var holderLabel: String
    /// 若藏于派系库藏时的派系 ID
    public var ownerFactionId: UUID?
    /// 关联任务 ID
    public var linkedQuestIds: [UUID]
    /// 对应 `EquipmentCatalog` 的目录 ID（如有）
    public var sourceEquipmentCatalogId: String?
    /// 完整流转历史记录（按时间正序）
    public var custodyHistory: [ItemCustodyRecord]

    public init(
        estimatedValueGold: Double = 0,
        currencyUnit: String = "银索尔",
        holderKind: ItemCustodyHolderKind = .unclaimedOrLost,
        holderLabel: String = "",
        ownerFactionId: UUID? = nil,
        linkedQuestIds: [UUID] = [],
        sourceEquipmentCatalogId: String? = nil,
        custodyHistory: [ItemCustodyRecord] = []
    ) {
        self.estimatedValueGold = max(0, estimatedValueGold)
        self.currencyUnit = currencyUnit
        self.holderKind = holderKind
        self.holderLabel = holderLabel
        self.ownerFactionId = ownerFactionId
        self.linkedQuestIds = linkedQuestIds
        self.sourceEquipmentCatalogId = sourceEquipmentCatalogId
        self.custodyHistory = custodyHistory
    }
}

// MARK: - 7. 派系深度 Wiki 档案（声望演变 + PC 独立关系度 + 成员名册）

/// 【职责说明】：记录冒险小队整体与某派系声望/关系度随剧情演变的单次变动节点。
/// 【设计模式】：审计值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct FactionStandingLog: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public var previousScore: Int
    public var newScore: Int
    public var reason: String
    public var sessionNumber: Int?
    public var inGameDateLabel: String
    public var timestamp: Date

    public init(
        id: UUID = UUID(),
        previousScore: Int,
        newScore: Int,
        reason: String,
        sessionNumber: Int? = nil,
        inGameDateLabel: String = "",
        timestamp: Date = Date()
    ) {
        self.id = id
        self.previousScore = max(-100, min(100, previousScore))
        self.newScore = max(-100, min(100, newScore))
        self.reason = reason
        self.sessionNumber = sessionNumber
        self.inGameDateLabel = inGameDateLabel
        self.timestamp = timestamp
    }
}

/// 【职责说明】：记录单个玩家角色（PC）与某派系之间的独立关系度、衔级与私人备注。
/// 【设计模式】：关联值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CharacterFactionStanding: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public let characterId: UUID
    public var characterName: String
    public var score: Int
    public var rankOrTitle: String
    public var note: String

    public init(
        id: UUID = UUID(),
        characterId: UUID,
        characterName: String,
        score: Int = 0,
        rankOrTitle: String = "外围往来",
        note: String = ""
    ) {
        self.id = id
        self.characterId = characterId
        self.characterName = characterName
        self.score = max(-100, min(100, score))
        self.rankOrTitle = rankOrTitle
        self.note = note
    }
}

/// 【职责说明】：深化派系领域实体的扩展档案，包含势力辐射范围、程序化徽记、成员、关系演变史与 PC 独立关系矩阵。
/// 【设计模式】：扩展组合值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct FactionWikiProfile: Codable, Sendable, Equatable, Hashable {
    /// 势力辐射地理或行业范围（如 "雾港内港码头 · 三大灯塔"）
    public var influenceScope: String
    /// 资源与武装概述
    public var resourcesAndStrength: String
    /// 程序化纹章徽记配置
    public var heraldry: CharacterHeraldryConfig?
    /// 明确登记的成员 NPC ID（与 `NPC.factionId` 自动汇总去重）
    public var memberNPCIds: [UUID]
    /// 势力据点或控制地点 ID
    public var controlledLocationIds: [UUID]
    /// 关联任务 ID
    public var linkedQuestIds: [UUID]
    /// 队伍整体声望演变历史
    public var partyStandingHistory: [FactionStandingLog]
    /// 单个 PC ↔ 派系独立关系度列表
    public var characterRelations: [CharacterFactionStanding]

    public init(
        influenceScope: String = "",
        resourcesAndStrength: String = "",
        heraldry: CharacterHeraldryConfig? = nil,
        memberNPCIds: [UUID] = [],
        controlledLocationIds: [UUID] = [],
        linkedQuestIds: [UUID] = [],
        partyStandingHistory: [FactionStandingLog] = [],
        characterRelations: [CharacterFactionStanding] = []
    ) {
        self.influenceScope = influenceScope
        self.resourcesAndStrength = resourcesAndStrength
        self.heraldry = heraldry
        self.memberNPCIds = memberNPCIds
        self.controlledLocationIds = controlledLocationIds
        self.linkedQuestIds = linkedQuestIds
        self.partyStandingHistory = partyStandingHistory
        self.characterRelations = characterRelations
    }
}

// MARK: - 8. 双向链接与最近访问足迹模型

/// 【职责说明】：表示从某段文本中解析出的一枚 `[[条目名]]` 引用令牌。
/// 【设计模式】：解析结果值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WikiLinkMention: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public let rawToken: String
    public let targetTitle: String
    public let displayAlias: String
    public let preferredKind: WikiEntityKind?
    public let rangeStart: Int
    public let rangeLength: Int

    public init(
        id: UUID = UUID(),
        rawToken: String,
        targetTitle: String,
        displayAlias: String,
        preferredKind: WikiEntityKind? = nil,
        rangeStart: Int = 0,
        rangeLength: Int = 0
    ) {
        self.id = id
        self.rawToken = rawToken
        self.targetTitle = targetTitle
        self.displayAlias = displayAlias
        self.preferredKind = preferredKind
        self.rangeStart = rangeStart
        self.rangeLength = rangeLength
    }
}

/// 【职责说明】：标识两条记录之间的一条反向/正向链接关系来源（文本 `[[引用]]` 或结构化外键）。
/// 【设计模式】：索引边值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WikiBacklinkRecord: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public let sourceId: UUID
    public let sourceKind: WikiEntityKind?
    public let sourceDisplayKind: String
    public let sourceTitle: String
    public let targetId: UUID
    public let targetKind: WikiEntityKind
    public let targetTitle: String
    public let relationLabel: String
    public let contextSnippet: String
    public let isStructuralEdge: Bool

    public init(
        id: UUID = UUID(),
        sourceId: UUID,
        sourceKind: WikiEntityKind?,
        sourceDisplayKind: String,
        sourceTitle: String,
        targetId: UUID,
        targetKind: WikiEntityKind,
        targetTitle: String,
        relationLabel: String,
        contextSnippet: String = "",
        isStructuralEdge: Bool = false
    ) {
        self.id = id
        self.sourceId = sourceId
        self.sourceKind = sourceKind
        self.sourceDisplayKind = sourceDisplayKind
        self.sourceTitle = sourceTitle
        self.targetId = targetId
        self.targetKind = targetKind
        self.targetTitle = targetTitle
        self.relationLabel = relationLabel
        self.contextSnippet = contextSnippet
        self.isStructuralEdge = isStructuralEdge
    }
}

/// 【职责说明】：描述文本中尚未在库内建档的断链 `[[未建档条目]]`。
/// 【设计模式】：诊断值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WikiUnresolvedLinkRecord: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public let sourceId: UUID
    public let sourceTitle: String
    public let missingTitle: String
    public let preferredKind: WikiEntityKind?

    public init(
        id: UUID = UUID(),
        sourceId: UUID,
        sourceTitle: String,
        missingTitle: String,
        preferredKind: WikiEntityKind? = nil
    ) {
        self.id = id
        self.sourceId = sourceId
        self.sourceTitle = sourceTitle
        self.missingTitle = missingTitle
        self.preferredKind = preferredKind
    }
}

/// 【职责说明】：某场战役的完整双向链接索引，提供 O(1) 正向引用、反向引用与断链查询。
/// 【设计模式】：倒排与正向双索引快照 (Index Snapshot)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WikiBidirectionalLinkIndex: Sendable, Equatable {
    public let campaignId: UUID
    public let refsById: [UUID: WikiEntityRef]
    public let outgoingByEntityId: [UUID: [WikiBacklinkRecord]]
    public let incomingByEntityId: [UUID: [WikiBacklinkRecord]]
    public let unresolvedLinks: [WikiUnresolvedLinkRecord]

    public init(
        campaignId: UUID,
        refsById: [UUID: WikiEntityRef] = [:],
        outgoingByEntityId: [UUID: [WikiBacklinkRecord]] = [:],
        incomingByEntityId: [UUID: [WikiBacklinkRecord]] = [:],
        unresolvedLinks: [WikiUnresolvedLinkRecord] = []
    ) {
        self.campaignId = campaignId
        self.refsById = refsById
        self.outgoingByEntityId = outgoingByEntityId
        self.incomingByEntityId = incomingByEntityId
        self.unresolvedLinks = unresolvedLinks
    }

    public func outgoing(for id: UUID) -> [WikiBacklinkRecord] {
        outgoingByEntityId[id] ?? []
    }

    public func incoming(for id: UUID) -> [WikiBacklinkRecord] {
        incomingByEntityId[id] ?? []
    }
}

/// 【职责说明】：记录用户近期访问的 Wiki 条目或团务卷宗，支撑全站检索页的「最近访问」历史。
/// 【设计模式】：审计足迹实体。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WikiVisitRecord: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public let campaignId: UUID
    public let entityId: UUID
    public let kind: WikiEntityKind
    public var title: String
    public var subtitle: String
    public var visitedAt: Date

    public init(
        id: UUID = UUID(),
        campaignId: UUID,
        entityId: UUID,
        kind: WikiEntityKind,
        title: String,
        subtitle: String = "",
        visitedAt: Date = Date()
    ) {
        self.id = id
        self.campaignId = campaignId
        self.entityId = entityId
        self.kind = kind
        self.title = title
        self.subtitle = subtitle
        self.visitedAt = visitedAt
    }
}
