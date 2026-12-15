//
//  SessionRuntimeModels.swift
//  LoomTable
//
//  【职责说明】：定义第 5 步「Session 运行时」全量领域值对象：生命周期运行态、多段计时、轻量场景序列、出席与缺席悬念、议程消费、实时时间线笔记、自动纪要汇总与玩家手卡模型。
//  【设计模式】：领域驱动设计值对象 (Value Objects) + Step 6 地图嵌入式契约预留。
//  【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)，所有模型均具全默认值且严格遵循 Codable / Sendable / Equatable / Hashable。
//

import Foundation

// MARK: - 1. Session 运行时状态与多段计时模型

/// 【职责说明】：描述单次团务在「筹备 → 开团运行 → 暂停 → 收团清算 → 火漆归档」全流程中的精确运行时状态。
/// 【设计模式】：状态模式持久化标识键。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum SessionRuntimeStatus: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    /// 筹备中：消费备团清单、编排开场场景、预设团期时间
    case preparing
    /// 进行中：全程计时器运转、实时场景打点、笔记挂时间线、灵动岛同步
    case running
    /// 暂停中：中场休息或规则查阅暂停计时，保留累计分段
    case paused
    /// 收团中：已结束计时，进入纪要汇总、玩家手卡导出与 GM 私记封存
    case concluded
    /// 已归档：加盖火漆封卷，全部纪要与编年事件定稿
    case archived

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .preparing: return "筹备中"
        case .running: return "开团进行中"
        case .paused: return "中场暂停"
        case .concluded: return "收团复盘"
        case .archived: return "火漆归档"
        }
    }

    /// 映射至既有的 `SessionPhase`，保障 Step 1~4 团务列表与编年摘取完全兼容。
    public var mappedSessionPhase: SessionPhase {
        switch self {
        case .preparing: return .planned
        case .running, .paused: return .inProgress
        case .concluded: return .recapped
        case .archived: return .sealed
        }
    }

    public var accentHex: String {
        switch self {
        case .preparing: return "#C89B54"
        case .running: return "#56B497"
        case .paused: return "#DF7435"
        case .concluded: return "#5B6EE1"
        case .archived: return "#B54434"
        }
    }
}

/// 【职责说明】：记录单段连续运行时间区间（支持多段暂停累计与场景单幕耗时统计）。
/// 【设计模式】：不可变值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SessionTimingSegment: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public var startedAt: Date
    public var endedAt: Date?
    public var pauseReason: String

    public init(
        id: UUID = UUID(),
        startedAt: Date,
        endedAt: Date? = nil,
        pauseReason: String = ""
    ) {
        self.id = id
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.pauseReason = pauseReason
    }

    /// 计算当前分段在指定时刻 `referenceDate` 累计贡献的秒数（非负）。
    public func durationSeconds(asOf referenceDate: Date = Date()) -> Int {
        let end = endedAt ?? referenceDate
        return max(0, Int(end.timeIntervalSince(startedAt)))
    }
}

// MARK: - 2. 轻量场景序列与 Step 6 剧场模式接入契约

/// 【职责说明】：标识单个开团场景的戏剧基调与氛围标签。
/// 【设计模式】：分类枚举。
/// 【设计原则】：遵循开闭原则 (OCP)。
public enum SceneMoodTag: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case exploration
    case intrigue
    case combat
    case downtime
    case revelation
    case cliffhanger

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .exploration: return "探索巡行"
        case .intrigue: return "交涉暗流"
        case .combat: return "剑拔弩张"
        case .downtime: return "休整叙事"
        case .revelation: return "真相揭晓"
        case .cliffhanger: return "悬念收束"
        }
    }

    public var systemSymbol: String {
        switch self {
        case .exploration: return "compass.drawing"
        case .intrigue: return "theatermasks.fill"
        case .combat: return "bolt.shield.fill"
        case .downtime: return "flame.fill"
        case .revelation: return "eye.fill"
        case .cliffhanger: return "hourglass"
        }
    }

    public var accentHex: String {
        switch self {
        case .exploration: return "#3D8B74"
        case .intrigue: return "#5B6EE1"
        case .combat: return "#B54434"
        case .downtime: return "#C89B54"
        case .revelation: return "#E5C17B"
        case .cliffhanger: return "#DF7435"
        }
    }
}

/// 【职责说明】：场景条目的演进状态。
/// 【设计模式】：枚举状态键。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum SessionSceneStatus: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case queued
    case active
    case completed

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .queued: return "待切入"
        case .active: return "当前幕"
        case .completed: return "已落幕"
        }
    }
}

/// 【职责说明】：为 Step 6「世界地图画布与剧场模式」预留的场景嵌入地图标准契约，精准对齐 `LocationMapEmbedContract`。
/// 【设计模式】：扩展接入契约 DTO。
/// 【设计原则】：遵循开闭原则 (OCP) 与接口隔离原则 (ISP)。
public struct SessionSceneMapHook: Codable, Sendable, Equatable, Hashable {
    public var linkedLocationId: UUID?
    public var mapLayerKey: String
    public var theaterBackdropStyle: String
    public var gridTypeRaw: String
    public var gridScaleMeters: Double
    public var isTheaterMapLinked: Bool

    public init(
        linkedLocationId: UUID? = nil,
        mapLayerKey: String = "overworld",
        theaterBackdropStyle: String = "parchment_star_chart",
        gridTypeRaw: String = "square",
        gridScaleMeters: Double = 1.5,
        isTheaterMapLinked: Bool = false
    ) {
        self.linkedLocationId = linkedLocationId
        self.mapLayerKey = mapLayerKey
        self.theaterBackdropStyle = theaterBackdropStyle
        self.gridTypeRaw = gridTypeRaw
        self.gridScaleMeters = gridScaleMeters
        self.isTheaterMapLinked = isTheaterMapLinked
    }
}

/// 【职责说明】：Session 内单幕场景条目，记录标题、关联地点、氛围备注、多段打点计时与 Step 6 地图挂钩。
/// 【设计模式】：实体值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SessionSceneEntry: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public var orderIndex: Int
    public var title: String
    public var locationId: UUID?
    public var locationName: String
    public var atmosphereNote: String
    public var moodTag: SceneMoodTag
    public var gmCueNote: String
    public var timingSegments: [SessionTimingSegment]
    public var status: SessionSceneStatus
    public var mapEmbedHook: SessionSceneMapHook

    public init(
        id: UUID = UUID(),
        orderIndex: Int = 0,
        title: String,
        locationId: UUID? = nil,
        locationName: String = "",
        atmosphereNote: String = "",
        moodTag: SceneMoodTag = .exploration,
        gmCueNote: String = "",
        timingSegments: [SessionTimingSegment] = [],
        status: SessionSceneStatus = .queued,
        mapEmbedHook: SessionSceneMapHook = SessionSceneMapHook()
    ) {
        self.id = id
        self.orderIndex = max(0, orderIndex)
        self.title = title
        self.locationId = locationId
        self.locationName = locationName
        self.atmosphereNote = atmosphereNote
        self.moodTag = moodTag
        self.gmCueNote = gmCueNote
        self.timingSegments = timingSegments
        self.status = status
        self.mapEmbedHook = mapEmbedHook
    }

    /// 累计该场景所有分段的持续秒数。
    public func elapsedSeconds(asOf referenceDate: Date = Date()) -> Int {
        timingSegments.reduce(0) { $0 + $1.durationSeconds(asOf: referenceDate) }
    }
}

// MARK: - 3. 开团议程与出席追踪模型

/// 【职责说明】：消费自 GM 备团工坊或手动添加的开团议程待办条目。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SessionAgendaItem: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public var title: String
    public var categoryLabel: String
    public var priorityScore: Int
    public var detail: String
    public var linkedEntityId: UUID?
    public var linkedWikiKindRaw: String?
    public var isCompleted: Bool
    public var completedAt: Date?
    public var linkedSceneId: UUID?

    public init(
        id: UUID = UUID(),
        title: String,
        categoryLabel: String = "桌台议程",
        priorityScore: Int = 2,
        detail: String = "",
        linkedEntityId: UUID? = nil,
        linkedWikiKindRaw: String? = nil,
        isCompleted: Bool = false,
        completedAt: Date? = nil,
        linkedSceneId: UUID? = nil
    ) {
        self.id = id
        self.title = title
        self.categoryLabel = categoryLabel
        self.priorityScore = priorityScore
        self.detail = detail
        self.linkedEntityId = linkedEntityId
        self.linkedWikiKindRaw = linkedWikiKindRaw
        self.isCompleted = isCompleted
        self.completedAt = completedAt
        self.linkedSceneId = linkedSceneId
    }
}

/// 【职责说明】：出席名录中的参与者类型（PC 冒险者角色 vs 设定集 NPC）。
/// 【设计模式】：分类枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum AttendanceParticipantKind: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case playerCharacter
    case npc

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .playerCharacter: return "冒险者 (PC)"
        case .npc: return "关键人物 (NPC)"
        }
    }
}

/// 【职责说明】：PC 或 NPC 在本场团务的出席状态。
/// 【设计模式】：状态值枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum AttendanceStatus: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case present
    case late
    case remote
    case absent
    case cameo

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .present: return "到席"
        case .late: return "迟到入席"
        case .remote: return "远程连线"
        case .absent: return "本场缺席"
        case .cameo: return "临时登场"
        }
    }

    /// 是否计入在席互动人数。
    public var countsAsActiveAtTable: Bool {
        switch self {
        case .present, .late, .remote, .cameo: return true
        case .absent: return false
        }
    }

    public var accentHex: String {
        switch self {
        case .present: return "#56B497"
        case .late: return "#DF7435"
        case .remote: return "#5B6EE1"
        case .absent: return "#B54434"
        case .cameo: return "#C89B54"
        }
    }

    /// 点按循环切换下一常见状态。
    public var nextCycledStatus: AttendanceStatus {
        switch self {
        case .present: return .absent
        case .absent: return .late
        case .late: return .remote
        case .remote: return .present
        case .cameo: return .absent
        }
    }
}

/// 【职责说明】：单个角色或 NPC 的出席登记及自动生成的缺席悬念标记。
/// 【设计模式】：实体值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SessionAttendanceRecord: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public let entityId: UUID
    public let kind: AttendanceParticipantKind
    public var displayName: String
    public var playerName: String
    public var status: AttendanceStatus
    public var note: String
    public var absenceSuspenseHook: String
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        entityId: UUID,
        kind: AttendanceParticipantKind,
        displayName: String,
        playerName: String = "",
        status: AttendanceStatus = .present,
        note: String = "",
        absenceSuspenseHook: String = "",
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.entityId = entityId
        self.kind = kind
        self.displayName = displayName
        self.playerName = playerName
        self.status = status
        self.note = note
        self.absenceSuspenseHook = absenceSuspenseHook
        self.updatedAt = updatedAt
    }
}

// MARK: - 4. 实时时间线笔记模型

/// 【职责说明】：开团台实时速记的语义分类标签。
/// 【设计模式】：分类枚举。
/// 【设计原则】：遵循开闭原则 (OCP)。
public enum SessionNoteCategory: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case storyBeat
    case clueFound
    case npcQuote
    case lootGain
    case combatHighlight
    case diceMoment
    case suspenseHook
    case gmSecret

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .storyBeat: return "剧情推进"
        case .clueFound: return "线索证物"
        case .npcQuote: return "人物台词"
        case .lootGain: return "战利品/流转"
        case .combatHighlight: return "战斗高光"
        case .diceMoment: return "命运一骰"
        case .suspenseHook: return "悬念标记"
        case .gmSecret: return "GM 私密笔记"
        }
    }

    public var systemSymbol: String {
        switch self {
        case .storyBeat: return "book.pages.fill"
        case .clueFound: return "magnifyingglass"
        case .npcQuote: return "quote.bubble.fill"
        case .lootGain: return "shippingbox.fill"
        case .combatHighlight: return "flame.fill"
        case .diceMoment: return "die.face.5.fill"
        case .suspenseHook: return "hourglass"
        case .gmSecret: return "lock.shield.fill"
        }
    }
}

/// 【职责说明】：一条自动挂载时间线与所属场景的开团实时笔记。
/// 【设计模式】：不可变时间线事件值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SessionTimelineNote: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public let createdAt: Date
    public let elapsedOffsetSeconds: Int
    public var sceneId: UUID?
    public var sceneTitle: String
    public var category: SessionNoteCategory
    public var content: String
    public var isGMSecret: Bool

    public init(
        id: UUID = UUID(),
        createdAt: Date = Date(),
        elapsedOffsetSeconds: Int = 0,
        sceneId: UUID? = nil,
        sceneTitle: String = "",
        category: SessionNoteCategory = .storyBeat,
        content: String,
        isGMSecret: Bool = false
    ) {
        self.id = id
        self.createdAt = createdAt
        self.elapsedOffsetSeconds = max(0, elapsedOffsetSeconds)
        self.sceneId = sceneId
        self.sceneTitle = sceneTitle
        self.category = category
        self.content = content
        self.isGMSecret = isGMSecret || (category == .gmSecret)
    }

    /// 格式化的相对开团时间码（如 `"+00:42:15"`）。
    public var formattedOffsetClock: String {
        let h = elapsedOffsetSeconds / 3600
        let m = (elapsedOffsetSeconds % 3600) / 60
        let s = elapsedOffsetSeconds % 60
        return String(format: "+%02d:%02d:%02d", h, m, s)
    }
}

// MARK: - 5. 收团纪要聚合、玩家手卡与 GM 封存模型

/// 【职责说明】：玩家手卡中的 NPC 本场动态摘要（严格脱敏）。
/// 【设计模式】：DTO 值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct HandoutNPCUpdate: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public var npcName: String
    public var roleOrTitle: String
    public var statusSummary: String

    public init(
        id: UUID = UUID(),
        npcName: String,
        roleOrTitle: String,
        statusSummary: String
    ) {
        self.id = id
        self.npcName = npcName
        self.roleOrTitle = roleOrTitle
        self.statusSummary = statusSummary
    }
}

/// 【职责说明】：玩家手卡中的任务进展摘要。
/// 【设计模式】：DTO 值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct HandoutQuestProgress: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public var questTitle: String
    public var statusLabel: String
    public var progressPercent: Int

    public init(
        id: UUID = UUID(),
        questTitle: String,
        statusLabel: String,
        progressPercent: Int
    ) {
        self.id = id
        self.questTitle = questTitle
        self.statusLabel = statusLabel
        self.progressPercent = max(0, min(100, progressPercent))
    }
}

/// 【职责说明】：供全团分享的脱敏「玩家手卡」结构（剧情梗概、NPC Update、任务进展、下集悬念）。
/// 【设计模式】：输出投影 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)，严禁携带任何 GM 密注。
public struct SessionPlayerHandout: Codable, Sendable, Equatable, Hashable {
    public var campaignTitle: String
    public var sessionHeadline: String
    public var playedDateLabel: String
    public var durationLabel: String
    public var inGameDateRange: String
    public var storySynopsis: String
    public var sceneHighlights: [String]
    public var npcUpdates: [HandoutNPCUpdate]
    public var questProgresses: [HandoutQuestProgress]
    public var nextEpisodeTeaser: String
    public var generatedAt: Date

    public init(
        campaignTitle: String = "",
        sessionHeadline: String = "",
        playedDateLabel: String = "",
        durationLabel: String = "",
        inGameDateRange: String = "",
        storySynopsis: String = "",
        sceneHighlights: [String] = [],
        npcUpdates: [HandoutNPCUpdate] = [],
        questProgresses: [HandoutQuestProgress] = [],
        nextEpisodeTeaser: String = "",
        generatedAt: Date = Date()
    ) {
        self.campaignTitle = campaignTitle
        self.sessionHeadline = sessionHeadline
        self.playedDateLabel = playedDateLabel
        self.durationLabel = durationLabel
        self.inGameDateRange = inGameDateRange
        self.storySynopsis = storySynopsis
        self.sceneHighlights = sceneHighlights
        self.npcUpdates = npcUpdates
        self.questProgresses = questProgresses
        self.nextEpisodeTeaser = nextEpisodeTeaser
        self.generatedAt = generatedAt
    }
}

/// 【职责说明】：单场团务结束时由 `SessionRecapAggregatorEngine` 产出的完整数据聚合视图。
/// 【设计模式】：外观聚合 DTO。
/// 【设计原则】：遵循迪米特法则 (LoD) 与单一职责原则 (SRP)。
public struct SessionRecapDigest: Sendable, Equatable {
    public let totalDurationSeconds: Int
    public let pauseCount: Int
    public let agendaCompletedCount: Int
    public let agendaTotalCount: Int
    public let presentParticipantNames: [String]
    public let absentParticipantNames: [String]
    public let sceneDurations: [(sceneTitle: String, mood: SceneMoodTag, seconds: Int)]
    public let totalDiceRolls: Int
    public let criticalSuccessHighlights: [String]
    public let criticalFailureHighlights: [String]
    public let encounterSummaries: [String]
    public let touchedWikiSummaries: [String]
    public let relatedChronicleTitles: [String]
    public let publicNoteSummaries: [String]
    public let gmSecretNoteSummaries: [String]

    public init(
        totalDurationSeconds: Int = 0,
        pauseCount: Int = 0,
        agendaCompletedCount: Int = 0,
        agendaTotalCount: Int = 0,
        presentParticipantNames: [String] = [],
        absentParticipantNames: [String] = [],
        sceneDurations: [(sceneTitle: String, mood: SceneMoodTag, seconds: Int)] = [],
        totalDiceRolls: Int = 0,
        criticalSuccessHighlights: [String] = [],
        criticalFailureHighlights: [String] = [],
        encounterSummaries: [String] = [],
        touchedWikiSummaries: [String] = [],
        relatedChronicleTitles: [String] = [],
        publicNoteSummaries: [String] = [],
        gmSecretNoteSummaries: [String] = []
    ) {
        self.totalDurationSeconds = totalDurationSeconds
        self.pauseCount = pauseCount
        self.agendaCompletedCount = agendaCompletedCount
        self.agendaTotalCount = agendaTotalCount
        self.presentParticipantNames = presentParticipantNames
        self.absentParticipantNames = absentParticipantNames
        self.sceneDurations = sceneDurations
        self.totalDiceRolls = totalDiceRolls
        self.criticalSuccessHighlights = criticalSuccessHighlights
        self.criticalFailureHighlights = criticalFailureHighlights
        self.encounterSummaries = encounterSummaries
        self.touchedWikiSummaries = touchedWikiSummaries
        self.relatedChronicleTitles = relatedChronicleTitles
        self.publicNoteSummaries = publicNoteSummaries
        self.gmSecretNoteSummaries = gmSecretNoteSummaries
    }

    public static func == (lhs: SessionRecapDigest, rhs: SessionRecapDigest) -> Bool {
        lhs.totalDurationSeconds == rhs.totalDurationSeconds &&
        lhs.pauseCount == rhs.pauseCount &&
        lhs.agendaCompletedCount == rhs.agendaCompletedCount &&
        lhs.agendaTotalCount == rhs.agendaTotalCount &&
        lhs.presentParticipantNames == rhs.presentParticipantNames &&
        lhs.absentParticipantNames == rhs.absentParticipantNames &&
        lhs.totalDiceRolls == rhs.totalDiceRolls &&
        lhs.criticalSuccessHighlights == rhs.criticalSuccessHighlights &&
        lhs.criticalFailureHighlights == rhs.criticalFailureHighlights &&
        lhs.encounterSummaries == rhs.encounterSummaries &&
        lhs.touchedWikiSummaries == rhs.touchedWikiSummaries &&
        lhs.relatedChronicleTitles == rhs.relatedChronicleTitles &&
        lhs.publicNoteSummaries == rhs.publicNoteSummaries &&
        lhs.gmSecretNoteSummaries == rhs.gmSecretNoteSummaries &&
        lhs.sceneDurations.count == rhs.sceneDurations.count
    }
}

/// 【职责说明】：收团台封存记录（含最新玩家手卡、GM 私记封存状态与最近聚合摘要文本）。
/// 【设计模式】：组合值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SessionWrapUpArchive: Codable, Sendable, Equatable, Hashable {
    public var generatedMinutesMarkdown: String
    public var playerHandout: SessionPlayerHandout?
    public var isGMSecretArchiveSealed: Bool
    public var gmSecretSealedAt: Date?
    public var archivedPrivateNotesDigest: String
    public var lastWrappedAt: Date?

    public init(
        generatedMinutesMarkdown: String = "",
        playerHandout: SessionPlayerHandout? = nil,
        isGMSecretArchiveSealed: Bool = false,
        gmSecretSealedAt: Date? = nil,
        archivedPrivateNotesDigest: String = "",
        lastWrappedAt: Date? = nil
    ) {
        self.generatedMinutesMarkdown = generatedMinutesMarkdown
        self.playerHandout = playerHandout
        self.isGMSecretArchiveSealed = isGMSecretArchiveSealed
        self.gmSecretSealedAt = gmSecretSealedAt
        self.archivedPrivateNotesDigest = archivedPrivateNotesDigest
        self.lastWrappedAt = lastWrappedAt
    }
}

// MARK: - 6. Session 运行时总配置容器

/// 【职责说明】：挂载于 `SessionLog.runtimeProfile` 的运行时总状态包，完整承载计时、场景、议程、出席、时间线笔记与收团归档。
/// 【设计模式】：聚合值对象 (Composite Value Object)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与无损持久化兼容性（全部属性可无参构造）。
public struct SessionRuntimeProfile: Codable, Sendable, Equatable, Hashable {
    public var runtimeStatus: SessionRuntimeStatus
    public var scheduledStartAt: Date?
    public var startedAt: Date?
    public var endedAt: Date?
    public var timingSegments: [SessionTimingSegment]
    public var scenes: [SessionSceneEntry]
    public var activeSceneId: UUID?
    public var agendaItems: [SessionAgendaItem]
    public var attendanceRecords: [SessionAttendanceRecord]
    public var timelineNotes: [SessionTimelineNote]
    public var absenceSuspenseHooks: [String]
    public var linkedEncounterIds: [UUID]
    public var preferredLiveActivityModeRaw: String
    public var isLiveActivityEnabled: Bool
    public var wrapUpArchive: SessionWrapUpArchive

    public init(
        runtimeStatus: SessionRuntimeStatus = .preparing,
        scheduledStartAt: Date? = nil,
        startedAt: Date? = nil,
        endedAt: Date? = nil,
        timingSegments: [SessionTimingSegment] = [],
        scenes: [SessionSceneEntry] = [],
        activeSceneId: UUID? = nil,
        agendaItems: [SessionAgendaItem] = [],
        attendanceRecords: [SessionAttendanceRecord] = [],
        timelineNotes: [SessionTimelineNote] = [],
        absenceSuspenseHooks: [String] = [],
        linkedEncounterIds: [UUID] = [],
        preferredLiveActivityModeRaw: String = "session",
        isLiveActivityEnabled: Bool = true,
        wrapUpArchive: SessionWrapUpArchive = SessionWrapUpArchive()
    ) {
        self.runtimeStatus = runtimeStatus
        self.scheduledStartAt = scheduledStartAt
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.timingSegments = timingSegments
        self.scenes = scenes
        self.activeSceneId = activeSceneId
        self.agendaItems = agendaItems
        self.attendanceRecords = attendanceRecords
        self.timelineNotes = timelineNotes
        self.absenceSuspenseHooks = absenceSuspenseHooks
        self.linkedEncounterIds = linkedEncounterIds
        self.preferredLiveActivityModeRaw = preferredLiveActivityModeRaw
        self.isLiveActivityEnabled = isLiveActivityEnabled
        self.wrapUpArchive = wrapUpArchive
    }

    /// 当前激活场景（若存在）。
    public var activeScene: SessionSceneEntry? {
        if let activeSceneId, let hit = scenes.first(where: { $0.id == activeSceneId }) {
            return hit
        }
        return scenes.first(where: { $0.status == .active })
    }

    /// 议程完成计数与完成比例。
    public var agendaCompletionCount: Int {
        agendaItems.filter(\.isCompleted).count
    }

    public var agendaCompletionRate: Double {
        guard !agendaItems.isEmpty else { return 0 }
        return Double(agendaCompletionCount) / Double(agendaItems.count)
    }

    /// 玩家角色出席计数。
    public var presentPCCount: Int {
        attendanceRecords.filter { $0.kind == .playerCharacter && $0.status.countsAsActiveAtTable }.count
    }

    public var totalPCCount: Int {
        attendanceRecords.filter { $0.kind == .playerCharacter }.count
    }

    /// 所有因缺席自动沉淀且非空的悬念钩子。
    public var unresolvedAbsenceHooks: [String] {
        let fromAttendance = attendanceRecords
            .filter { !$0.absenceSuspenseHook.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .map(\.absenceSuspenseHook)
        var merged: [String] = []
        for item in absenceSuspenseHooks + fromAttendance where !merged.contains(item) {
            merged.append(item)
        }
        return merged
    }
}

// MARK: - 7. 100% 原创开团场景与缺席悬念模板库

/// 【职责说明】：提供 100% 原创的开团场景起手模板与 PC 缺席自动悬念生成文案。
/// 【设计模式】：静态原型目录。
/// 【设计原则】：遵循单一职责原则 (SRP) 与版权零抄袭红线。
public enum SessionRuntimeTemplateCatalog {
    public struct ScenePreset: Identifiable, Sendable {
        public let id: String
        public let title: String
        public let mood: SceneMoodTag
        public let atmosphere: String
        public let gmCue: String

        public init(id: String, title: String, mood: SceneMoodTag, atmosphere: String, gmCue: String) {
            self.id = id
            self.title = title
            self.mood = mood
            self.atmosphere = atmosphere
            self.gmCue = gmCue
        }
    }

    public static let scenePresets: [ScenePreset] = [
        ScenePreset(
            id: "scene.preset.tavern_briefing",
            title: "夜雾酒馆密谈",
            mood: .intrigue,
            atmosphere: "煤油灯芯微微摇曳，潮湿海风从木窗缝隙渗入，邻桌水手压低嗓音。",
            gmCue: "观察谁主动打听雇主徽记，预设察觉 DC 13 发现窗外盯梢。"
        ),
        ScenePreset(
            id: "scene.preset.ruins_threshold",
            title: "古碑遗址门扉",
            mood: .exploration,
            atmosphere: "石阶布满青苔与盐霜，铭文凹槽内残留干涸已久的铜绿。",
            gmCue: "先描述两处可交互机关，给足调查检定与器械拆解空间。"
        ),
        ScenePreset(
            id: "scene.preset.ambush_clash",
            title: "窄桥骤雨伏击",
            mood: .combat,
            atmosphere: "暴雨令石面湿滑，两侧矮墙提供半掩体，远方钟鸣在雨幕中回荡。",
            gmCue: "首轮结束时触发环境事件或第三方增援预警。"
        ),
        ScenePreset(
            id: "scene.preset.campfire_downtime",
            title: "炉火休整与分赃",
            mood: .downtime,
            atmosphere: "噼啪作响的炭火驱散寒意，正是角色交换秘密与擦拭兵刃的间隙。",
            gmCue: "依次点名每位玩家描述一件随身器物或近期心事。"
        ),
        ScenePreset(
            id: "scene.preset.cliffhanger_omen",
            title: "子夜异象收束",
            mood: .cliffhanger,
            atmosphere: "整座海港的灯焰在同一瞬转为冷青，地底传来沉闷的齿轮咬合声。",
            gmCue: "在揭露核心异象后立刻切幕停顿，将悬念留给下一次团聚。"
        )
    ]

    /// 【业务意图】：当某位冒险者标记为缺席时，结合其姓名与当前场景自动生成原创合情理的缺席悬念钩子。
    public static func makeAbsenceSuspenseHook(characterName: String, sceneTitle: String?) -> String {
        let placeHint = (sceneTitle?.isEmpty == false) ? "在「\(sceneTitle!)」临行前" : "在启程集合前夕"
        let templates = [
            "\(characterName)\(placeHint)收到一封未署名的加急火漆信，临时只身赴约未归，留下一枚异色铜币。",
            "\(characterName)\(placeHint)被所属公会紧急召回核查旧档，临走前托同伴代为保管一把尚未辨明用途的旧钥匙。",
            "\(characterName)\(placeHint)追踪一道疑似熟人的背影拐入浓雾暗巷，直到约定钟响仍未现身。"
        ]
        let hash = abs(characterName.unicodeScalars.reduce(0) { $0 &+ Int($1.value) })
        return templates[hash % templates.count]
    }
}
