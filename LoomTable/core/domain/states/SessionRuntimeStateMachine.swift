//
//  SessionRuntimeStateMachine.swift
//  LoomTable
//
//  【职责说明】：通过状态模式管理「Session 运行时」在筹备中、开团进行中、中场暂停、收团复盘与火漆归档五态间的严格合法跃迁。
//  【设计模式】：状态模式 (State) + 简单工厂 (Factory)。
//  【设计原则】：遵循开闭原则 (OCP)、单一职责原则 (SRP) 与接口隔离原则 (ISP)。
//

import Foundation

/// 【职责说明】：Session 运行时生命周期状态抽象契约。
/// 【设计模式】：状态模式 (State)。
/// 【设计原则】：遵循接口隔离原则 (ISP)。
public protocol ISessionRuntimeState: Sendable {
    var status: SessionRuntimeStatus { get }
    var badgeLabel: String { get }
    var guidanceText: String { get }
    var canStartOrResumeTimer: Bool { get }
    var canPauseTimer: Bool { get }
    var canEditScenesAndNotes: Bool { get }
    var allowedTransitions: [SessionRuntimeStatus] { get }
    func canTransition(to target: SessionRuntimeStatus) -> Bool
}

public extension ISessionRuntimeState {
    func canTransition(to target: SessionRuntimeStatus) -> Bool {
        allowedTransitions.contains(target)
    }
}

public struct PreparingRuntimeState: ISessionRuntimeState {
    public let status: SessionRuntimeStatus = .preparing
    public let badgeLabel: String = "筹备开团"
    public let guidanceText: String = "消费备团清单、排定开场场景与出席名录，准备就绪即可宣布开团。"
    public let canStartOrResumeTimer: Bool = true
    public let canPauseTimer: Bool = false
    public let canEditScenesAndNotes: Bool = true
    public let allowedTransitions: [SessionRuntimeStatus] = [.running, .concluded]
    public init() {}
}

public struct RunningRuntimeState: ISessionRuntimeState {
    public let status: SessionRuntimeStatus = .running
    public let badgeLabel: String = "桌台进行中"
    public let guidanceText: String = "全程计时运转中，可随时切幕打点、掷骰、记录时间线并同步灵动岛。"
    public let canStartOrResumeTimer: Bool = false
    public let canPauseTimer: Bool = true
    public let canEditScenesAndNotes: Bool = true
    public let allowedTransitions: [SessionRuntimeStatus] = [.paused, .concluded]
    public init() {}
}

public struct PausedRuntimeState: ISessionRuntimeState {
    public let status: SessionRuntimeStatus = .paused
    public let badgeLabel: String = "中场暂停"
    public let guidanceText: String = "计时器已暂停，已累计片段保留无损；就绪后可随时续接或提前收团。"
    public let canStartOrResumeTimer: Bool = true
    public let canPauseTimer: Bool = false
    public let canEditScenesAndNotes: Bool = true
    public let allowedTransitions: [SessionRuntimeStatus] = [.running, .concluded]
    public init() {}
}

public struct ConcludedRuntimeState: ISessionRuntimeState {
    public let status: SessionRuntimeStatus = .concluded
    public let badgeLabel: String = "收团复盘"
    public let guidanceText: String = "正在汇总本场掷骰、战斗与 Wiki 变更，可导出脱敏玩家手卡并封存 GM 私记。"
    public let canStartOrResumeTimer: Bool = true
    public let canPauseTimer: Bool = false
    public let canEditScenesAndNotes: Bool = true
    public let allowedTransitions: [SessionRuntimeStatus] = [.running, .archived]
    public init() {}
}

public struct ArchivedRuntimeState: ISessionRuntimeState {
    public let status: SessionRuntimeStatus = .archived
    public let badgeLabel: String = "火漆归档"
    public let guidanceText: String = "本幕纪要已加盖火漆封卷；如需补录或续打，可先启封回到复盘状态。"
    public let canStartOrResumeTimer: Bool = false
    public let canPauseTimer: Bool = false
    public let canEditScenesAndNotes: Bool = false
    public let allowedTransitions: [SessionRuntimeStatus] = [.concluded]
    public init() {}
}

/// 【职责说明】：Session 运行时状态工厂。
/// 【设计模式】：简单工厂 + 状态模式。
/// 【设计原则】：遵循开闭原则 (OCP)。
public enum SessionRuntimeStateFactory {
    public static func state(for status: SessionRuntimeStatus) -> any ISessionRuntimeState {
        switch status {
        case .preparing: return PreparingRuntimeState()
        case .running: return RunningRuntimeState()
        case .paused: return PausedRuntimeState()
        case .concluded: return ConcludedRuntimeState()
        case .archived: return ArchivedRuntimeState()
        }
    }
}
