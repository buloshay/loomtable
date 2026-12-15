//
//  QuestLifecycleStateMachine.swift
//  LoomTable
//
//  【职责说明】：实现任务与线索状态机的状态模式（提案/风闻 → 进行中 → 达成/倾覆/搁置/放弃），约束合法跃迁并记录流转审计日志。
//  【设计模式】：状态模式 (State Pattern) + 简单工厂 (State Factory)。
//  【设计原则】：遵循开闭原则 (OCP)、单一职责原则 (SRP) 与里氏替换原则 (LSP)。
//

import Foundation

/// 【职责说明】：任务生命周期抽象状态契约，消除表现层与业务逻辑中的硬编码分支判断。
/// 【设计模式】：状态模式 (State Pattern) 抽象接口。
/// 【设计原则】：遵循开闭原则 (OCP) 与接口隔离原则 (ISP)。
public protocol IQuestLifecycleState: Sendable {
    var status: QuestStatus { get }
    var badgeTitle: String { get }
    var guidanceText: String { get }
    var accentHex: String { get }
    var isTerminalOutcome: Bool { get }
    var allowedTransitions: [QuestStatus] { get }
    func actionLabel(to target: QuestStatus) -> String
    func canTransition(to target: QuestStatus) -> Bool
}

public extension IQuestLifecycleState {
    func canTransition(to target: QuestStatus) -> Bool {
        allowedTransitions.contains(target)
    }

    func actionLabel(to target: QuestStatus) -> String {
        switch (status, target) {
        case (.rumored, .active): return "立卷追踪"
        case (.rumored, .abandoned): return "搁置放弃"
        case (.active, .completed): return "宣告达成"
        case (.active, .blocked): return "标记搁置"
        case (.active, .failed): return "记录倾覆"
        case (.active, .abandoned): return "放弃契约"
        case (.blocked, .active): return "重启推进"
        case (.blocked, .failed): return "逾期倾覆"
        case (.blocked, .abandoned): return "撤销放弃"
        case (.completed, .active), (.failed, .active), (.abandoned, .active):
            return "重新开启"
        default:
            return target.displayName
        }
    }
}

/// 【职责说明】：风闻提案态（尚未正式接取或仍处于传闻阶段）。
/// 【设计模式】：具体状态类 (Concrete State)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct RumoredQuestState: IQuestLifecycleState {
    public let status: QuestStatus = .rumored
    public let badgeTitle: String = "风闻提案"
    public let guidanceText: String = "情报尚处于酒馆风闻或初步线索阶段，确认委托即可转入「进行中」。"
    public let accentHex: String = "#B5BBD0"
    public let isTerminalOutcome: Bool = false
    public let allowedTransitions: [QuestStatus] = [.active, .abandoned]
}

/// 【职责说明】：进行中追踪态。
/// 【设计模式】：具体状态类 (Concrete State)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ActiveQuestState: IQuestLifecycleState {
    public let status: QuestStatus = .active
    public let badgeTitle: String = "追踪进行"
    public let guidanceText: String = "小队正在推进目标与线索；可随时流转至达成、搁置或失败。"
    public let accentHex: String = "#DF7435"
    public let isTerminalOutcome: Bool = false
    public let allowedTransitions: [QuestStatus] = [.completed, .blocked, .failed, .abandoned]
}

/// 【职责说明】：受阻搁置态（等待关键道具、等级或前置任务解锁）。
/// 【设计模式】：具体状态类 (Concrete State)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct BlockedQuestState: IQuestLifecycleState {
    public let status: QuestStatus = .blocked
    public let badgeTitle: String = "受阻搁置"
    public let guidanceText: String = "当前线索暂遇瓶颈或前置条件未足，待时机成熟可随时重启。"
    public let accentHex: String = "#C89B54"
    public let isTerminalOutcome: Bool = false
    public let allowedTransitions: [QuestStatus] = [.active, .failed, .abandoned]
}

/// 【职责说明】：任务达成态。
/// 【设计模式】：具体状态类 (Concrete State)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CompletedQuestState: IQuestLifecycleState {
    public let status: QuestStatus = .completed
    public let badgeTitle: String = "功成归档"
    public let guidanceText: String = "主干目标已圆满收束；若后续衍生新变故，可重新开启继续推进。"
    public let accentHex: String = "#56B497"
    public let isTerminalOutcome: Bool = true
    public let allowedTransitions: [QuestStatus] = [.active]
}

/// 【职责说明】：任务失败倾覆态。
/// 【设计模式】：具体状态类 (Concrete State)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct FailedQuestState: IQuestLifecycleState {
    public let status: QuestStatus = .failed
    public let badgeTitle: String = "契约倾覆"
    public let guidanceText: String = "任务未能阻止预定灾厄或错失时限；如需挽回支线，可重开补救。"
    public let accentHex: String = "#D95F4D"
    public let isTerminalOutcome: Bool = true
    public let allowedTransitions: [QuestStatus] = [.active]
}

/// 【职责说明】：任务放弃态。
/// 【设计模式】：具体状态类 (Concrete State)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct AbandonedQuestState: IQuestLifecycleState {
    public let status: QuestStatus = .abandoned
    public let badgeTitle: String = "已置放弃"
    public let guidanceText: String = "队伍选择不再介入此线，留待世界线自行演化或日后重拾。"
    public let accentHex: String = "#8A92A8"
    public let isTerminalOutcome: Bool = true
    public let allowedTransitions: [QuestStatus] = [.active]
}

/// 【职责说明】：任务状态机工厂与跃迁执行器，保障状态转换强约束并自动生成流转审计条目。
/// 【设计模式】：状态工厂 + 领域服务。
/// 【设计原则】：遵循开闭原则 (OCP) 与单一职责原则 (SRP)。
public enum QuestLifecycleStateFactory {

    public static func state(for status: QuestStatus) -> any IQuestLifecycleState {
        switch status {
        case .rumored: return RumoredQuestState()
        case .active: return ActiveQuestState()
        case .blocked: return BlockedQuestState()
        case .completed: return CompletedQuestState()
        case .failed: return FailedQuestState()
        case .abandoned: return AbandonedQuestState()
        }
    }

    /// 【业务意图】：校验并执行任务状态跃迁，自动记录 `QuestStatusTransitionLog` 并更新结案幕次。
    /// - Throws: `DomainValidationError` 当目标状态不符合当前状态机合法跃迁表时抛出。
    public static func transition(
        _ quest: Quest,
        to targetStatus: QuestStatus,
        reason: String = "",
        sessionNumber: Int? = nil,
        at timestamp: Date = Date()
    ) throws -> Quest {
        let currentState = state(for: quest.status)
        guard currentState.canTransition(to: targetStatus) else {
            throw DomainValidationError(
                field: "status",
                message: "「\(currentState.badgeTitle)」不可直接流转为「\(targetStatus.displayName)」。"
            )
        }
        var updated = quest
        let previous = quest.status
        updated.status = targetStatus
        if let sessionNumber {
            if targetStatus == .active && updated.sessionStartedNumber == nil {
                updated.sessionStartedNumber = sessionNumber
            }
            if state(for: targetStatus).isTerminalOutcome {
                updated.sessionResolvedNumber = sessionNumber
            }
        }
        let cleanReason = reason.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.wikiProfile.transitionHistory.append(
            QuestStatusTransitionLog(
                fromStatus: previous,
                toStatus: targetStatus,
                reason: cleanReason.isEmpty ? currentState.actionLabel(to: targetStatus) : cleanReason,
                sessionNumber: sessionNumber,
                timestamp: timestamp
            )
        )
        updated.updatedAt = timestamp
        return updated
    }
}
