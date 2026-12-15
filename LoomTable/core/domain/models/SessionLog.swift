//
//  SessionLog.swift
//  LoomTable
//
//  【职责说明】：定义团务日志实体（SessionLog），记录每次跑团的日期、剧情、密注与参团索引。
//  【设计模式】：领域实体，配合 `ISessionLifecycleState` 状态机约束封卷流程。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import Foundation

/// 【职责说明】：表示单次桌游开团（Session）的编年记录。
/// 【设计模式】：领域实体，支持状态模式流转。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SessionLog: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    /// 所属战役 ID
    public let campaignId: UUID
    /// 期数序号（第 1 团、第 2 团……）
    public var sessionNumber: Int
    /// 团务章节标题
    public var title: String
    /// 现实开团日期
    public var playedAt: Date
    /// 跑团时长（分钟）
    public var durationMinutes: Int
    /// 当前团务状态
    public var phase: SessionPhase
    /// 游戏中流逝的时间段（如 "雾月三日黄昏 — 四日黎明"）
    public var inGameDateRange: String
    /// 公开战报摘要
    public var summary: String
    /// 详细事件记录
    public var chronicleNotes: String
    /// 主持人密注（可被火漆遮蔽，仅 GM 解封查阅）
    public var gmSecretNotes: String
    /// 下回分解的悬念钩子
    public var cliffhanger: String
    /// 本团高光角色 ID（可选）
    public var mvpCharacterId: UUID?
    /// 参团角色 ID 列表
    public var participatingCharacterIds: [UUID]
    /// 涉及关键地点 ID 列表
    public var featuredLocationIds: [UUID]
    /// 奖励经验值或里程碑点数
    public var experienceAwarded: Int
    /// 资源变动说明（金币、理智、补给等摘要）
    public var resourceDeltaNote: String
    /// 自定义标签
    public var tags: [String]
    /// Step 5 运行时状态包（计时分段、轻量场景、议程、出席、实时笔记与收团归档）
    public var runtimeProfile: SessionRuntimeProfile
    public let createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        campaignId: UUID,
        sessionNumber: Int,
        title: String,
        playedAt: Date = Date(),
        durationMinutes: Int = 180,
        phase: SessionPhase = .recapped,
        inGameDateRange: String = "",
        summary: String = "",
        chronicleNotes: String = "",
        gmSecretNotes: String = "",
        cliffhanger: String = "",
        mvpCharacterId: UUID? = nil,
        participatingCharacterIds: [UUID] = [],
        featuredLocationIds: [UUID] = [],
        experienceAwarded: Int = 0,
        resourceDeltaNote: String = "",
        tags: [String] = [],
        runtimeProfile: SessionRuntimeProfile = SessionRuntimeProfile(),
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.campaignId = campaignId
        self.sessionNumber = max(1, sessionNumber)
        self.title = title
        self.playedAt = playedAt
        self.durationMinutes = max(0, durationMinutes)
        self.phase = phase
        self.inGameDateRange = inGameDateRange
        self.summary = summary
        self.chronicleNotes = chronicleNotes
        self.gmSecretNotes = gmSecretNotes
        self.cliffhanger = cliffhanger
        self.mvpCharacterId = mvpCharacterId
        self.participatingCharacterIds = participatingCharacterIds
        self.featuredLocationIds = featuredLocationIds
        self.experienceAwarded = max(0, experienceAwarded)
        self.resourceDeltaNote = resourceDeltaNote
        self.tags = tags
        self.runtimeProfile = runtimeProfile
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    /// 格式化的期数与标题（例如："第 03 幕 · 钟塔余烬"）。
    public var formattedHeadline: String {
        String(format: "第 %02d 幕 · %@", sessionNumber, title)
    }

    /// 格式化的时长文本（例如："3 小时 30 分"）。
    public var formattedDuration: String {
        let hours = durationMinutes / 60
        let mins = durationMinutes % 60
        if hours > 0 && mins > 0 {
            return "\(hours) 小时 \(mins) 分"
        } else if hours > 0 {
            return "\(hours) 小时"
        } else {
            return "\(mins) 分钟"
        }
    }
}
