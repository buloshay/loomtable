//
//  SessionLifecycleState.swift
//  LoomTable
//
//  【职责说明】：通过状态模式管理单次团务日志（SessionLog）从筹划到火漆封卷的流转逻辑。
//  【设计模式】：状态模式 (State)。
//  【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)。
//

import Foundation

/// 【职责说明】：团务日志生命周期状态接口。
/// 【设计模式】：状态模式 (State)。
/// 【设计原则】：遵循接口隔离原则 (ISP)。
public protocol ISessionLifecycleState: Sendable {
    var phase: SessionPhase { get }
    var badgeLabel: String { get }
    var nextPrimaryPhase: SessionPhase? { get }
    var nextActionTitle: String? { get }
    var isWaxSealed: Bool { get }
    var allowedTransitions: [SessionPhase] { get }
}

public struct PlannedSessionState: ISessionLifecycleState {
    public let phase: SessionPhase = .planned
    public let badgeLabel: String = "筹划提纲"
    public let nextPrimaryPhase: SessionPhase? = .inProgress
    public let nextActionTitle: String? = "宣布开团"
    public let isWaxSealed: Bool = false
    public let allowedTransitions: [SessionPhase] = [.inProgress, .recapped]
    public init() {}
}

public struct InProgressSessionState: ISessionLifecycleState {
    public let phase: SessionPhase = .inProgress
    public let badgeLabel: String = "桌台进行中"
    public let nextPrimaryPhase: SessionPhase? = .recapped
    public let nextActionTitle: String? = "整理战报"
    public let isWaxSealed: Bool = false
    public let allowedTransitions: [SessionPhase] = [.recapped, .planned]
    public init() {}
}

public struct RecappedSessionState: ISessionLifecycleState {
    public let phase: SessionPhase = .recapped
    public let badgeLabel: String = "战报已录"
    public let nextPrimaryPhase: SessionPhase? = .sealed
    public let nextActionTitle: String? = "火漆封卷"
    public let isWaxSealed: Bool = false
    public let allowedTransitions: [SessionPhase] = [.sealed, .inProgress]
    public init() {}
}

public struct SealedSessionState: ISessionLifecycleState {
    public let phase: SessionPhase = .sealed
    public let badgeLabel: String = "火漆封卷"
    public let nextPrimaryPhase: SessionPhase? = .recapped
    public let nextActionTitle: String? = "启封修订"
    public let isWaxSealed: Bool = true
    public let allowedTransitions: [SessionPhase] = [.recapped]
    public init() {}
}

/// 【职责说明】：团务日志状态工厂。
/// 【设计模式】：简单工厂 + 状态模式。
/// 【设计原则】：遵循开闭原则 (OCP)。
public enum SessionLifecycleStateFactory {
    public static func state(for phase: SessionPhase) -> any ISessionLifecycleState {
        switch phase {
        case .planned: return PlannedSessionState()
        case .inProgress: return InProgressSessionState()
        case .recapped: return RecappedSessionState()
        case .sealed: return SealedSessionState()
        }
    }
}
