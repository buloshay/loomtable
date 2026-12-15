//
//  CombatEncounterStateMachine.swift
//  LoomTable
//
//  【职责说明】：实现先攻战斗遭遇的五态状态机（布阵待命 → 先攻投掷 → 回合交锋 → 轮次结算 → 战局清算），严格约束跃迁路径并产出界面指导文案。
//  【设计模式】：状态模式 (State Pattern) + 简单工厂 (State Factory)。
//  【设计原则】：遵循开闭原则 (OCP)、里氏替换原则 (LSP) 与单一职责原则 (SRP)，消除大段 if/switch 状态判断。
//

import Foundation

/// 【职责说明】：描述战斗遭遇在某一特定状态下的合法跃迁与界面操作契约。
/// 【设计模式】：状态模式 (State) 抽象接口。
/// 【设计原则】：遵循开闭原则 (OCP) 与接口隔离原则 (ISP)。
public protocol ICombatEncounterState: Sendable {
    var phase: CombatStatePhase { get }
    var badgeTitle: String { get }
    var guidanceText: String { get }
    var primaryActionTitle: String? { get }
    var primaryNextPhase: CombatStatePhase? { get }
    var allowedTransitions: [CombatStatePhase] { get }
    var allowsRosterEditing: Bool { get }
    var allowsCombatActions: Bool { get }

    func canTransition(to target: CombatStatePhase) -> Bool
    func actionLabel(to target: CombatStatePhase) -> String
}

public extension ICombatEncounterState {
    func canTransition(to target: CombatStatePhase) -> Bool {
        allowedTransitions.contains(target)
    }

    func actionLabel(to target: CombatStatePhase) -> String {
        switch target {
        case .idle: return "退回布阵"
        case .initiativeRolling: return "进入先攻投掷"
        case .turnActive: return "开启交锋回合"
        case .roundResolving: return "进入轮次结算"
        case .concluded: return "结束并清算战果"
        }
    }
}

/// 【职责说明】：状态 1 — 布阵待命（Idle）：增删参战 PC / 怪物模板、编辑环境备忘。
public struct CombatIdleState: ICombatEncounterState {
    public let phase: CombatStatePhase = .idle
    public let badgeTitle: String = "布阵待命"
    public let guidanceText: String = "导入小队角色与原创生物模板，或调整双方阵营与先攻加值后开始投掷先攻。"
    public let primaryActionTitle: String? = "投掷先攻"
    public let primaryNextPhase: CombatStatePhase? = .initiativeRolling
    public let allowedTransitions: [CombatStatePhase] = [.initiativeRolling, .turnActive, .concluded]
    public let allowsRosterEditing: Bool = true
    public let allowsCombatActions: Bool = false

    public init() {}
}

/// 【职责说明】：状态 2 — 先攻投掷（InitiativeRolling）：批量投掷、微调先攻值与人工拖拽重排顺位。
public struct CombatInitiativeRollingState: ICombatEncounterState {
    public let phase: CombatStatePhase = .initiativeRolling
    public let badgeTitle: String = "先攻定序"
    public let guidanceText: String = "执行批量先攻掷骰或拖拽微调行动顺序，准备就绪后锁定首轮首位行动者。"
    public let primaryActionTitle: String? = "正式开战"
    public let primaryNextPhase: CombatStatePhase? = .turnActive
    public let allowedTransitions: [CombatStatePhase] = [.idle, .turnActive, .concluded]
    public let allowsRosterEditing: Bool = true
    public let allowsCombatActions: Bool = false

    public init() {}
}

/// 【职责说明】：状态 3 — 回合交锋（TurnActive）：当前高亮单位执行伤害、治疗、条件与专注检定。
public struct CombatTurnActiveState: ICombatEncounterState {
    public let phase: CombatStatePhase = .turnActive
    public let badgeTitle: String = "回合交锋"
    public let guidanceText: String = "当前焦点单位正在行动：可执行伤疗结算、附加异常条件、死亡豁免或推进至下一顺位。"
    public let primaryActionTitle: String? = "下一回合"
    public let primaryNextPhase: CombatStatePhase? = nil
    public let allowedTransitions: [CombatStatePhase] = [.initiativeRolling, .roundResolving, .concluded]
    public let allowsRosterEditing: Bool = true
    public let allowsCombatActions: Bool = true

    public init() {}
}

/// 【职责说明】：状态 4 — 轮次结算（RoundResolving）：一轮全员行动完毕，集中清算轮末效果、传奇动作刷新与回合递增。
public struct CombatRoundResolvingState: ICombatEncounterState {
    public let phase: CombatStatePhase = .roundResolving
    public let badgeTitle: String = "轮次结算"
    public let guidanceText: String = "本轮全员已行动完毕：确认轮末持续效果、刷新传奇动作池，并迈入新一轮。"
    public let primaryActionTitle: String? = "开启下一轮"
    public let primaryNextPhase: CombatStatePhase? = .turnActive
    public let allowedTransitions: [CombatStatePhase] = [.turnActive, .concluded]
    public let allowsRosterEditing: Bool = true
    public let allowsCombatActions: Bool = true

    public init() {}

    public func actionLabel(to target: CombatStatePhase) -> String {
        switch target {
        case .turnActive: return "步入下一轮"
        case .concluded: return "结束并清算战果"
        default: return target.displayName
        }
    }
}

/// 【职责说明】：状态 5 — 战局清算（Concluded）：战斗收官，可导出战报至团务日志、回写 PC 生命/专注态或复盘。
public struct CombatConcludedState: ICombatEncounterState {
    public let phase: CombatStatePhase = .concluded
    public let badgeTitle: String = "战果已结"
    public let guidanceText: String = "交锋已告段落：可回写冒险者战后 HP/专注状态，并一键生成「战斗回顾」写入团务日志。"
    public let primaryActionTitle: String? = nil
    public let primaryNextPhase: CombatStatePhase? = nil
    public let allowedTransitions: [CombatStatePhase] = [.idle, .turnActive]
    public let allowsRosterEditing: Bool = false
    public let allowsCombatActions: Bool = false

    public init() {}

    public func actionLabel(to target: CombatStatePhase) -> String {
        switch target {
        case .idle: return "重置回布阵"
        case .turnActive: return "重燃战火"
        default: return target.displayName
        }
    }
}

/// 【职责说明】：战斗状态机工厂与合法跃迁调度器。
/// 【设计模式】：静态工厂模式 + 状态协调器。
/// 【设计原则】：遵循单一职责原则 (SRP) 与里氏替换原则 (LSP)。
public enum CombatStateFactory {
    public static func state(for phase: CombatStatePhase) -> any ICombatEncounterState {
        switch phase {
        case .idle: return CombatIdleState()
        case .initiativeRolling: return CombatInitiativeRollingState()
        case .turnActive: return CombatTurnActiveState()
        case .roundResolving: return CombatRoundResolvingState()
        case .concluded: return CombatConcludedState()
        }
    }

    /// 【业务意图】：执行状态跃迁校验，产出新阶段的遭遇快照及自动记录的编年日志条目。
    public static func transition(
        _ encounter: CombatEncounter,
        to target: CombatStatePhase,
        note: String = ""
    ) throws -> CombatEncounter {
        let currentState = state(for: encounter.phase)
        guard currentState.canTransition(to: target) else {
            throw DomainValidationError(
                field: "phase",
                message: "不允许从「\(currentState.badgeTitle)」直接跳转至「\(target.displayName)」"
            )
        }
        if (target == .turnActive || target == .initiativeRolling) && encounter.combatants.isEmpty {
            throw DomainValidationError(
                field: "combatants",
                message: "至少需要 1 名参战单位才能进入「\(target.displayName)」"
            )
        }

        var updated = encounter
        let oldPhase = updated.phase
        updated.phase = target
        updated.status = target.mappedEncounterStatus
        updated.updatedAt = Date()

        // 当由布阵/先攻首次进入交锋，或者从结算步入下一轮时，同步指针与传奇动作点
        if target == .turnActive {
            if oldPhase == .idle || oldPhase == .initiativeRolling {
                updated.activeTurnIndex = 0
                updated.currentRound = max(1, updated.currentRound)
                for i in updated.combatants.indices {
                    updated.combatants[i].hasActedThisRound = false
                    updated.combatants[i].legendaryActionsCurrent = updated.combatants[i].legendaryActionsMax
                }
            } else if oldPhase == .roundResolving {
                updated.currentRound += 1
                updated.activeTurnIndex = 0
                for i in updated.combatants.indices {
                    updated.combatants[i].hasActedThisRound = false
                    updated.combatants[i].legendaryActionsCurrent = updated.combatants[i].legendaryActionsMax
                }
            }
        }

        let logMsg = note.isEmpty
            ? "战局状态从「\(oldPhase.displayName)」跃迁至「\(target.displayName)」"
            : note
        updated.combatLog.append(
            CombatChronicleEntry(
                round: updated.currentRound,
                actorName: "战局调度",
                kind: .phaseTransition,
                message: logMsg
            )
        )
        return updated
    }
}
