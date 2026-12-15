//
//  GMPrepAndSearchModels.swift
//  LoomTable
//
//  【职责说明】：定义全站跨实体检索模型、GM 备团清单、原创剧情钩子、开团回顾快照与羊皮纸长图导出载荷。
//  【设计模式】：查询条件与聚合 DTO (Value Objects)。
//  【设计原则】：遵循单一职责原则 (SRP) 与迪米特法则 (LoD)。
//

import Foundation

// MARK: - 1. 全站检索模型

/// 【职责说明】：全站检索涵盖的 8 类档案类型（5 类 Wiki + 团务日志 + 战斗遭遇 + 编年史）。
/// 【设计模式】：分类枚举。
/// 【设计原则】：遵循开闭原则 (OCP)。
public enum AtlasSearchResultKind: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case npc
    case location
    case quest
    case item
    case faction
    case sessionLog
    case combatEncounter
    case chronicleEvent

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .npc: return "NPC"
        case .location: return "地点"
        case .quest: return "任务"
        case .item: return "物品"
        case .faction: return "派系"
        case .sessionLog: return "团务日志"
        case .combatEncounter: return "战斗遭遇"
        case .chronicleEvent: return "编年史"
        }
    }

    public var wikiKind: WikiEntityKind? {
        switch self {
        case .npc: return .npc
        case .location: return .location
        case .quest: return .quest
        case .item: return .item
        case .faction: return .faction
        default: return nil
        }
    }

    public var emblem: ArcaneEmblem {
        if let wikiKind { return wikiKind.defaultEmblem }
        switch self {
        case .sessionLog: return .ancientScroll
        case .combatEncounter: return .crossedBlades
        case .chronicleEvent: return .hourglass
        default: return .astrolabe
        }
    }
}

/// 【职责说明】：全站检索分面过滤条件（关键词、类型多选、战役范围、标签、状态词、是否包含 GM 密注）。
/// 【设计模式】：查询对象模式 (Query Object)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct AtlasSearchFilter: Sendable, Equatable {
    public var query: String
    public var allowedKinds: Set<AtlasSearchResultKind>
    public var campaignId: UUID?
    public var requiredTags: Set<String>
    public var statusKeyword: String
    public var includeGMSecrets: Bool
    public var maxResults: Int

    public init(
        query: String = "",
        allowedKinds: Set<AtlasSearchResultKind> = Set(AtlasSearchResultKind.allCases),
        campaignId: UUID? = nil,
        requiredTags: Set<String> = [],
        statusKeyword: String = "",
        includeGMSecrets: Bool = true,
        maxResults: Int = 60
    ) {
        self.query = query
        self.allowedKinds = allowedKinds
        self.campaignId = campaignId
        self.requiredTags = requiredTags
        self.statusKeyword = statusKeyword
        self.includeGMSecrets = includeGMSecrets
        self.maxResults = max(1, maxResults)
    }
}

/// 【职责说明】：全站检索单条命中结果，包含相关性分值、命中字段说明与摘要片段。
/// 【设计模式】：投影结果 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct AtlasSearchHit: Identifiable, Sendable, Equatable, Hashable {
    public let id: UUID
    public let campaignId: UUID
    public let campaignTitle: String
    public let kind: AtlasSearchResultKind
    public let title: String
    public let subtitle: String
    public let statusLabel: String
    public let snippet: String
    public let matchedFieldLabel: String
    public let relevanceScore: Double
    public let tags: [String]
    public let updatedAt: Date

    public init(
        id: UUID,
        campaignId: UUID,
        campaignTitle: String,
        kind: AtlasSearchResultKind,
        title: String,
        subtitle: String,
        statusLabel: String,
        snippet: String,
        matchedFieldLabel: String,
        relevanceScore: Double,
        tags: [String],
        updatedAt: Date
    ) {
        self.id = id
        self.campaignId = campaignId
        self.campaignTitle = campaignTitle
        self.kind = kind
        self.title = title
        self.subtitle = subtitle
        self.statusLabel = statusLabel
        self.snippet = snippet
        self.matchedFieldLabel = matchedFieldLabel
        self.relevanceScore = relevanceScore
        self.tags = tags
        self.updatedAt = updatedAt
    }
}

// MARK: - 2. GM 备团工具模型

/// 【职责说明】：GM 备团清单条目紧急程度分级。
/// 【设计模式】：枚举优先级。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum GMPrepItemPriority: Int, CaseIterable, Codable, Sendable, Comparable {
    case critical = 3
    case high = 2
    case normal = 1

    public static func < (lhs: GMPrepItemPriority, rhs: GMPrepItemPriority) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    public var displayName: String {
        switch self {
        case .critical: return "开团必看"
        case .high: return "重点准备"
        case .normal: return "余暇备选"
        }
    }

    public var colorHex: String {
        switch self {
        case .critical: return "#D95F4D"
        case .high: return "#DF7435"
        case .normal: return "#C89B54"
        }
    }
}

/// 【职责说明】：GM 备团清单事项类别。
/// 【设计模式】：分类枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum GMPrepItemCategory: String, CaseIterable, Codable, Sendable, Identifiable {
    case activeQuest
    case unresolvedCliffhanger
    case upcomingCalendarOmen
    case pendingEncounter
    case npcSpotlight
    case factionTension
    case unrevealedClue

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .activeQuest: return "进行中任务"
        case .unresolvedCliffhanger: return "待回收悬念"
        case .upcomingCalendarOmen: return "临近星象节庆"
        case .pendingEncounter: return "待开战遭遇"
        case .npcSpotlight: return "关键人物动向"
        case .factionTension: return "派系暗流"
        case .unrevealedClue: return "未解线索"
        }
    }
}

/// 【职责说明】：自动生成的单个 GM 备团检查项，支持勾选完成与一键插入团务议程。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct GMPrepChecklistItem: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public let category: GMPrepItemCategory
    public let priority: GMPrepItemPriority
    public var title: String
    public var rationale: String
    public var suggestedAction: String
    public var linkedEntityId: UUID?
    public var linkedWikiKind: WikiEntityKind?
    public var isChecked: Bool

    public init(
        id: UUID = UUID(),
        category: GMPrepItemCategory,
        priority: GMPrepItemPriority,
        title: String,
        rationale: String,
        suggestedAction: String,
        linkedEntityId: UUID? = nil,
        linkedWikiKind: WikiEntityKind? = nil,
        isChecked: Bool = false
    ) {
        self.id = id
        self.category = category
        self.priority = priority
        self.title = title
        self.rationale = rationale
        self.suggestedAction = suggestedAction
        self.linkedEntityId = linkedEntityId
        self.linkedWikiKind = linkedWikiKind
        self.isChecked = isChecked
    }
}

/// 【职责说明】：原创剧情钩子随机器生成的结构化剧本种子（挂钩真实战役派系、地点与 NPC）。
/// 【设计模式】：原型生成结果 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct GeneratedStoryHook: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public let title: String
    public let catalyst: String
    public let complication: String
    public let gmSecretTwist: String
    public let sceneBackdrop: String
    public let linkedNPCId: UUID?
    public let linkedLocationId: UUID?
    public let linkedFactionId: UUID?
    public let formattedSummaryWithLinks: String

    public init(
        id: UUID = UUID(),
        title: String,
        catalyst: String,
        complication: String,
        gmSecretTwist: String,
        sceneBackdrop: String,
        linkedNPCId: UUID? = nil,
        linkedLocationId: UUID? = nil,
        linkedFactionId: UUID? = nil,
        formattedSummaryWithLinks: String
    ) {
        self.id = id
        self.title = title
        self.catalyst = catalyst
        self.complication = complication
        self.gmSecretTwist = gmSecretTwist
        self.sceneBackdrop = sceneBackdrop
        self.linkedNPCId = linkedNPCId
        self.linkedLocationId = linkedLocationId
        self.linkedFactionId = linkedFactionId
        self.formattedSummaryWithLinks = formattedSummaryWithLinks
    }
}

/// 【职责说明】：「上次发生了什么」开团回顾聚合视图数据快照。
/// 【设计模式】：外观聚合 DTO。
/// 【设计原则】：遵循迪米特法则 (LoD)。
public struct LastTimeRecapSnapshot: Sendable, Equatable {
    public let campaignTitle: String
    public let currentInGameDateLabel: String
    public let moonReadings: [MoonPhaseReading]
    public let latestSessionHeadline: String?
    public let latestSessionSummary: String
    public let unresolvedCliffhanger: String
    public let recentChronicleEvents: [ChronicleEvent]
    public let urgentQuestTitles: [String]
    public let partyStatusSummary: String
    public let spokenRecapScript: String

    public init(
        campaignTitle: String,
        currentInGameDateLabel: String,
        moonReadings: [MoonPhaseReading] = [],
        latestSessionHeadline: String? = nil,
        latestSessionSummary: String = "",
        unresolvedCliffhanger: String = "",
        recentChronicleEvents: [ChronicleEvent] = [],
        urgentQuestTitles: [String] = [],
        partyStatusSummary: String = "",
        spokenRecapScript: String = ""
    ) {
        self.campaignTitle = campaignTitle
        self.currentInGameDateLabel = currentInGameDateLabel
        self.moonReadings = moonReadings
        self.latestSessionHeadline = latestSessionHeadline
        self.latestSessionSummary = latestSessionSummary
        self.unresolvedCliffhanger = unresolvedCliffhanger
        self.recentChronicleEvents = recentChronicleEvents
        self.urgentQuestTitles = urgentQuestTitles
        self.partyStatusSummary = partyStatusSummary
        self.spokenRecapScript = spokenRecapScript
    }
}

// MARK: - 3. 羊皮纸长图导出请求

/// 【职责说明】：单条目或任务链羊皮纸质感长图导出请求载荷。
/// 【设计模式】：不可变渲染输入载荷。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum WikiExportRequest: Identifiable, Sendable {
    case singleEntry(campaignId: UUID, kind: WikiEntityKind, entityId: UUID)
    case questChain(campaignId: UUID, rootQuestId: UUID)
    case lastTimeRecap(campaignId: UUID)

    public var id: String {
        switch self {
        case .singleEntry(_, let kind, let eid):
            return "export-\(kind.rawValue)-\(eid.uuidString)"
        case .questChain(_, let qid):
            return "export-questChain-\(qid.uuidString)"
        case .lastTimeRecap(let cid):
            return "export-recap-\(cid.uuidString)"
        }
    }
}
