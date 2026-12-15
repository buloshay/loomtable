//
//  LoomTableActivityAttributes.swift
//  LoomTableShared
//
//  【职责说明】：定义「织局 LoomTable」ActivityKit 灵动岛与锁屏 Live Activity 的共享属性契约与动态状态载荷。
//  【设计模式】：共享 DTO / ActivityAttributes 契约。
//  【设计原则】：遵循单一职责原则 (SRP) 与 Swift 6 并发安全规范 (Sendable + Codable + Hashable)。
//

import ActivityKit
import Foundation

/// 【职责说明】：标识灵动岛当前优先呈递的现场视图模式（团务计时视图 vs 先攻战斗视图）。
/// 【设计模式】：视图模式枚举。
/// 【设计原则】：遵循开闭原则 (OCP)。
public enum LiveActivityDisplayMode: String, Codable, Sendable, Hashable {
    case session
    case combat

    public var displayName: String {
        switch self {
        case .session: return "开团时钟"
        case .combat: return "战斗先攻"
        }
    }
}

/// 【职责说明】：ActivityKit 灵动岛与锁屏实时团务活动的静态+动态状态契约。
/// 【设计模式】：ActivityAttributes 不可变静态载荷 + 动态 `ContentState`。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct LoomTableSessionActivityAttributes: ActivityAttributes, Sendable {
    /// 静态属性：在整场团务生命周期内保持不变的标识与标题。
    public let sessionId: UUID
    public let campaignId: UUID
    public let campaignTitle: String
    public let sessionHeadline: String
    public let accentHex: String

    public init(
        sessionId: UUID,
        campaignId: UUID,
        campaignTitle: String,
        sessionHeadline: String,
        accentHex: String = "#C89B54"
    ) {
        self.sessionId = sessionId
        self.campaignId = campaignId
        self.campaignTitle = campaignTitle
        self.sessionHeadline = sessionHeadline
        self.accentHex = accentHex
    }

    /// 【职责说明】：灵动岛实时更新的动态状态（支持团务计时/场景/出席/议程与先攻战斗双模式切换）。
    /// 【设计模式】：值对象状态载荷。
    /// 【设计原则】：遵循单一职责原则 (SRP)。
    public struct ContentState: Codable, Hashable, Sendable {
        public var displayMode: LiveActivityDisplayMode
        public var runtimeStatusRaw: String
        public var timerAnchorDate: Date
        public var accumulatedSecondsBeforeAnchor: Int
        public var isPaused: Bool
        public var currentSceneTitle: String
        public var currentSceneMoodTitle: String
        public var presentCount: Int
        public var totalRosterCount: Int
        public var nextAgendaTitle: String
        public var agendaCompletedCount: Int
        public var agendaTotalCount: Int

        // 战斗叠加字段（当有活跃遭遇且切换至战斗视图时展示）
        public var encounterId: UUID?
        public var encounterTitle: String
        public var combatRound: Int
        public var activeCombatantName: String
        public var activeCombatantSideLabel: String
        public var activeCombatantHPText: String
        public var nextCombatantName: String
        public var turnTimerEndDate: Date?

        public var deepLinkURLString: String

        public init(
            displayMode: LiveActivityDisplayMode = .session,
            runtimeStatusRaw: String = "running",
            timerAnchorDate: Date = Date(),
            accumulatedSecondsBeforeAnchor: Int = 0,
            isPaused: Bool = false,
            currentSceneTitle: String = "序幕开场",
            currentSceneMoodTitle: String = "探索",
            presentCount: Int = 0,
            totalRosterCount: Int = 0,
            nextAgendaTitle: String = "推进主线议程",
            agendaCompletedCount: Int = 0,
            agendaTotalCount: Int = 0,
            encounterId: UUID? = nil,
            encounterTitle: String = "",
            combatRound: Int = 1,
            activeCombatantName: String = "",
            activeCombatantSideLabel: String = "",
            activeCombatantHPText: String = "",
            nextCombatantName: String = "",
            turnTimerEndDate: Date? = nil,
            deepLinkURLString: String = "loomtable://campaign"
        ) {
            self.displayMode = displayMode
            self.runtimeStatusRaw = runtimeStatusRaw
            self.timerAnchorDate = timerAnchorDate
            self.accumulatedSecondsBeforeAnchor = accumulatedSecondsBeforeAnchor
            self.isPaused = isPaused
            self.currentSceneTitle = currentSceneTitle
            self.currentSceneMoodTitle = currentSceneMoodTitle
            self.presentCount = presentCount
            self.totalRosterCount = totalRosterCount
            self.nextAgendaTitle = nextAgendaTitle
            self.agendaCompletedCount = agendaCompletedCount
            self.agendaTotalCount = agendaTotalCount
            self.encounterId = encounterId
            self.encounterTitle = encounterTitle
            self.combatRound = combatRound
            self.activeCombatantName = activeCombatantName
            self.activeCombatantSideLabel = activeCombatantSideLabel
            self.activeCombatantHPText = activeCombatantHPText
            self.nextCombatantName = nextCombatantName
            self.turnTimerEndDate = turnTimerEndDate
            self.deepLinkURLString = deepLinkURLString
        }

        /// 计算供系统 `Text(timerInterval:countsDown:)` 使用的连续计时起点（减去已累计暂停前秒数）。
        public var continuousTimerStartDate: Date {
            timerAnchorDate.addingTimeInterval(-TimeInterval(max(0, accumulatedSecondsBeforeAnchor)))
        }

        /// 暂停状态下展示的静态时钟文本（如 `"01:42:18"`）。
        public var pausedFormattedClock: String {
            let total = max(0, accumulatedSecondsBeforeAnchor)
            let h = total / 3600
            let m = (total % 3600) / 60
            let s = total % 60
            return String(format: "%02d:%02d:%02d", h, m, s)
        }

        /// 安全解析目标深链 URL。
        public var resolvedDeepLinkURL: URL {
            URL(string: deepLinkURLString) ?? URL(string: "loomtable://campaign")!
        }
    }
}
