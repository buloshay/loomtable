//
//  Quest.swift
//  LoomTable
//
//  【职责说明】：定义任务与线索（Quest）完整领域实体，支撑战役编年追踪与子目标勾选。
//  【设计模式】：领域实体。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import Foundation

/// 【职责说明】：表示战役中的主线编年、支线契约、秘闻调查或个人宿命任务。
/// 【设计模式】：领域实体。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct Quest: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public let campaignId: UUID
    public var title: String
    public var category: QuestCategory
    public var status: QuestStatus
    public var priority: QuestPriority
    public var giverNPCId: UUID?
    public var primaryLocationId: UUID?
    public var summary: String
    public var objectives: [QuestObjective]
    public var rewardSummary: String
    public var failureConsequence: String
    public var gmTwistNotes: String
    public var sessionStartedNumber: Int?
    public var sessionResolvedNumber: Int?
    public var tags: [String]
    public var isSample: Bool
    /// Step 4 设定集 Wiki 深化扩展档案（多阶段日志、分支条件、线索板与状态机流转历史）
    public var wikiProfile: QuestWikiProfile
    public let createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        campaignId: UUID,
        title: String,
        category: QuestCategory = .mainChronicle,
        status: QuestStatus = .active,
        priority: QuestPriority = .normal,
        giverNPCId: UUID? = nil,
        primaryLocationId: UUID? = nil,
        summary: String = "",
        objectives: [QuestObjective] = [],
        rewardSummary: String = "",
        failureConsequence: String = "",
        gmTwistNotes: String = "",
        sessionStartedNumber: Int? = nil,
        sessionResolvedNumber: Int? = nil,
        tags: [String] = [],
        isSample: Bool = false,
        wikiProfile: QuestWikiProfile = QuestWikiProfile(),
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.campaignId = campaignId
        self.title = title
        self.category = category
        self.status = status
        self.priority = priority
        self.giverNPCId = giverNPCId
        self.primaryLocationId = primaryLocationId
        self.summary = summary
        self.objectives = objectives
        self.rewardSummary = rewardSummary
        self.failureConsequence = failureConsequence
        self.gmTwistNotes = gmTwistNotes
        self.sessionStartedNumber = sessionStartedNumber
        self.sessionResolvedNumber = sessionResolvedNumber
        self.tags = tags
        self.isSample = isSample
        self.wikiProfile = wikiProfile
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    /// 【业务意图】：计算已完成子目标（含多阶段日志）占总计的比例（0.0 ~ 1.0）。
    public var completionProgress: Double {
        let totalCount = objectives.count + wikiProfile.stages.count
        guard totalCount > 0 else {
            return status == .completed ? 1.0 : 0.0
        }
        let doneObjectives = objectives.filter(\.isCompleted).count
        let doneStages = wikiProfile.stages.filter(\.isCompleted).count
        return Double(doneObjectives + doneStages) / Double(totalCount)
    }
}
