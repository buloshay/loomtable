//
//  SessionRuntimeCommands.swift
//  LoomTable
//
//  【职责说明】：将 Session 运行时的一切变更（计时状态切换、场景切幕、出席登记、议程消费、时间线速记、收团手卡与火漆封存）及小组件离线骰录吸收封装为可撤销命令。
//  【设计模式】：命令模式 (Command) + 备忘录模式 (Memento)。
//  【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)，全操作可撤销且精准广播领域事件。
//

import Foundation

/// 【职责说明】：承载 Session 运行时单步变更语义事件的可撤销命令，内置前后完整 `SessionLog` 备忘录快照。
/// 【设计模式】：具体命令 (Concrete Command) + 备忘录快照。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class MutateSessionRuntimeCommand: IUndoableCommand {
    private let previousSession: SessionLog
    private let updatedSession: SessionLog
    private let repository: any ISessionLogRepository
    private let eventBus: any IDomainEventBus
    private let publishedEventOnExecute: DomainEvent
    private let publishedEventOnUndo: DomainEvent

    public let actionTitle: String
    public let categoryLabel: String

    public init(
        previous: SessionLog,
        updated: SessionLog,
        actionTitle: String,
        categoryLabel: String = "团务运行",
        repository: any ISessionLogRepository,
        eventBus: any IDomainEventBus,
        executeEvent: DomainEvent? = nil,
        undoEvent: DomainEvent? = nil
    ) {
        self.previousSession = previous
        self.updatedSession = updated
        self.actionTitle = actionTitle
        self.categoryLabel = categoryLabel
        self.repository = repository
        self.eventBus = eventBus
        self.publishedEventOnExecute = executeEvent ?? .sessionUpdated(
            sessionId: updated.id,
            campaignId: updated.campaignId,
            title: updated.title
        )
        self.publishedEventOnUndo = undoEvent ?? .sessionUpdated(
            sessionId: previous.id,
            campaignId: previous.campaignId,
            title: previous.title
        )
    }

    public func execute() throws {
        try DomainValidator.validate(updatedSession)
        try repository.saveSession(updatedSession)
        eventBus.publish(publishedEventOnExecute)
    }

    public func undo() throws {
        try repository.saveSession(previousSession)
        eventBus.publish(publishedEventOnUndo)
    }
}

/// 【职责说明】：将 WidgetKit 小组件在桌面离线/前台外点击投掷的骰子队列批量落入主库 `IDiceRollRepository` 的可撤销命令。
/// 【设计模式】：具体命令 (Concrete Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class IngestPendingWidgetRollsCommand: IUndoableCommand {
    private let insertedRolls: [DiceRoll]
    private let diceRollRepository: any IDiceRollRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String = "桌面骰录"

    public init(
        pendingRolls: [PendingWidgetDiceRoll],
        diceRollRepository: any IDiceRollRepository,
        eventBus: any IDomainEventBus
    ) {
        self.diceRollRepository = diceRollRepository
        self.eventBus = eventBus
        self.insertedRolls = pendingRolls.map { pending in
            let outcomes = pending.allFaceValues.map { face in
                DieOutcome(
                    dieKind: DieKind.fromSides(pending.dieSides),
                    faceValue: face,
                    isDropped: !pending.keptFaceValues.contains(face)
                )
            }
            return DiceRoll(
                id: pending.id,
                campaignId: pending.campaignId,
                rollerName: "桌面命运骰子",
                label: pending.label,
                expression: pending.expression,
                mode: .normal,
                outcomes: outcomes,
                modifier: pending.modifier,
                totalResult: pending.totalResult,
                isCriticalSuccess: pending.isCriticalSuccess,
                isCriticalFailure: pending.isCriticalFailure,
                rolledAt: pending.rolledAt
            )
        }
        self.actionTitle = "同步 \(pendingRolls.count) 条桌面小组件骰录"
    }

    public func execute() throws {
        for roll in insertedRolls {
            try diceRollRepository.saveDiceRoll(roll)
        }
        if let last = insertedRolls.last {
            eventBus.publish(.diceRolled(
                rollId: last.id,
                expression: last.expression,
                total: last.totalResult,
                isCriticalSuccess: last.isCriticalSuccess,
                isCriticalFailure: last.isCriticalFailure
            ))
        }
    }

    public func undo() throws {
        for roll in insertedRolls {
            try diceRollRepository.deleteDiceRoll(id: roll.id)
        }
        eventBus.publish(.widgetMatrixRefreshed(updatedCount: insertedRolls.count))
    }
}

private extension DieKind {
    static func fromSides(_ sides: Int) -> DieKind {
        switch sides {
        case 4: return .d4
        case 6: return .d6
        case 8: return .d8
        case 10: return .d10
        case 12: return .d12
        case 20: return .d20
        case 100: return .d100
        default: return .d20
        }
    }
}
