//
//  LiveActivitySessionManager.swift
//  LoomTable
//
//  【职责说明】：封装 ActivityKit 灵动岛生命周期管理（开始/更新/战斗视图切换/结束/过期回收）与领域事件驱动的小组件快照全自动同步器。
//  【设计模式】：观察者模式 (Observer) + 适配器模式 (Adapter) + 依赖倒置原则 (DIP)。
//  【设计原则】：遵循单一职责原则 (SRP)、里氏替换原则 (LSP) 与迪米特法则 (LoD)。
//

import ActivityKit
import Foundation
import WidgetKit

// MARK: - 1. Live Activity 控制器抽象与双端实现 (LSP)

/// 【职责说明】：ActivityKit 灵动岛与锁屏活动控制器抽象契约，隔离系统框架以便单元测试。
/// 【设计模式】：接口隔离与适配器抽象。
/// 【设计原则】：遵循依赖倒置原则 (DIP) 与里氏替换原则 (LSP)。
@MainActor
public protocol ILiveActivitySessionController: AnyObject {
    var activeSessionIds: Set<UUID> { get }
    var currentDisplayModes: [UUID: LiveActivityDisplayMode] { get }

    func startOrUpdateSession(
        attributes: LoomTableSessionActivityAttributes,
        state: LoomTableSessionActivityAttributes.ContentState
    ) async
    func endActivity(sessionId: UUID, finalState: LoomTableSessionActivityAttributes.ContentState?) async
    func pruneStaleActivities(keepingActiveSessionIds validIds: Set<UUID>) async
}

/// 【职责说明】：基于 Apple `ActivityKit` 的生产环境灵动岛生命周期控制器。
/// 【设计模式】：具体适配器 (Concrete Adapter)。
/// 【设计原则】：遵循里氏替换原则 (LSP) 与容错原则（权限关闭或模拟器无宿主时安全静默降级）。
@MainActor
public final class ActivityKitLiveActivityController: ILiveActivitySessionController {
    private var lastSyncedStates: [UUID: LoomTableSessionActivityAttributes.ContentState] = [:]

    public init() {}

    public var activeSessionIds: Set<UUID> {
        Set(Activity<LoomTableSessionActivityAttributes>.activities.map { $0.attributes.sessionId })
    }

    public var currentDisplayModes: [UUID: LiveActivityDisplayMode] {
        var map: [UUID: LiveActivityDisplayMode] = [:]
        for activity in Activity<LoomTableSessionActivityAttributes>.activities {
            map[activity.attributes.sessionId] = activity.content.state.displayMode
        }
        return map
    }

    public func startOrUpdateSession(
        attributes: LoomTableSessionActivityAttributes,
        state: LoomTableSessionActivityAttributes.ContentState
    ) async {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            return
        }

        let sessionId = attributes.sessionId
        let hasExisting = Activity<LoomTableSessionActivityAttributes>.activities.contains {
            $0.attributes.sessionId == sessionId
        }
        if hasExisting && lastSyncedStates[sessionId] == state {
            return
        }
        lastSyncedStates[sessionId] = state
        let staleDate = Date().addingTimeInterval(4 * 3600)
        await Self.performStartOrUpdate(attributes: attributes, state: state, staleDate: staleDate)
    }

    public func endActivity(sessionId: UUID, finalState: LoomTableSessionActivityAttributes.ContentState?) async {
        lastSyncedStates.removeValue(forKey: sessionId)
        await Self.performEnd(sessionId: sessionId, finalState: finalState)
    }

    public func pruneStaleActivities(keepingActiveSessionIds validIds: Set<UUID>) async {
        let now = Date()
        for activity in Activity<LoomTableSessionActivityAttributes>.activities {
            let sid = activity.attributes.sessionId
            let isExpired = activity.content.staleDate.map { $0 < now } ?? false
            if !validIds.contains(sid) || isExpired {
                lastSyncedStates.removeValue(forKey: sid)
            }
        }
        await Self.performPrune(validIds: validIds, now: now)
    }

    nonisolated private static func performStartOrUpdate(
        attributes: LoomTableSessionActivityAttributes,
        state: LoomTableSessionActivityAttributes.ContentState,
        staleDate: Date
    ) async {
        let content = ActivityContent(state: state, staleDate: staleDate)
        if let existing = Activity<LoomTableSessionActivityAttributes>.activities.first(where: { $0.attributes.sessionId == attributes.sessionId }) {
            await existing.update(content)
        } else {
            do {
                _ = try Activity.request(
                    attributes: attributes,
                    content: content,
                    pushType: nil
                )
            } catch {
                // 在未授予 Live Activity 权限或测试环境中安全降级，不阻断开团业务流
            }
        }
    }

    nonisolated private static func performEnd(
        sessionId: UUID,
        finalState: LoomTableSessionActivityAttributes.ContentState?
    ) async {
        for activity in Activity<LoomTableSessionActivityAttributes>.activities where activity.attributes.sessionId == sessionId {
            let finalContent = finalState.map { ActivityContent(state: $0, staleDate: nil) }
            await activity.end(finalContent, dismissalPolicy: .immediate)
        }
    }

    nonisolated private static func performPrune(validIds: Set<UUID>, now: Date) async {
        for activity in Activity<LoomTableSessionActivityAttributes>.activities {
            let sid = activity.attributes.sessionId
            let isExpired = activity.content.staleDate.map { $0 < now } ?? false
            if !validIds.contains(sid) || isExpired {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
    }
}

/// 【职责说明】：用于单元测试与 `--uitesting` 内存环境的等价灵动岛替身控制器，精确记录每次状态同步与过期清理。
/// 【设计模式】：测试替身 (Fake Controller)。
/// 【设计原则】：遵循里氏替换原则 (LSP)。
@MainActor
public final class InMemoryLiveActivityController: ILiveActivitySessionController {
    public private(set) var activePayloads: [UUID: (attributes: LoomTableSessionActivityAttributes, state: LoomTableSessionActivityAttributes.ContentState)] = [:]
    public private(set) var endedSessionIds: [UUID] = []
    public private(set) var updateCallCount: Int = 0

    public init() {}

    public var activeSessionIds: Set<UUID> {
        Set(activePayloads.keys)
    }

    public var currentDisplayModes: [UUID: LiveActivityDisplayMode] {
        activePayloads.mapValues { $0.state.displayMode }
    }

    public func startOrUpdateSession(
        attributes: LoomTableSessionActivityAttributes,
        state: LoomTableSessionActivityAttributes.ContentState
    ) async {
        updateCallCount += 1
        activePayloads[attributes.sessionId] = (attributes, state)
    }

    public func endActivity(sessionId: UUID, finalState: LoomTableSessionActivityAttributes.ContentState?) async {
        activePayloads.removeValue(forKey: sessionId)
        endedSessionIds.append(sessionId)
    }

    public func pruneStaleActivities(keepingActiveSessionIds validIds: Set<UUID>) async {
        let staleKeys = activePayloads.keys.filter { !validIds.contains($0) }
        for sid in staleKeys {
            activePayloads.removeValue(forKey: sid)
            endedSessionIds.append(sid)
        }
    }
}

// MARK: - 2. 领域事件驱动的小组件与灵动岛同步器

/// 【职责说明】：监听全应用 `DomainEventBus`，实时刷新 App Group 小组件矩阵快照、触发 WidgetKit 重载、同步灵动岛并吸收桌面小组件掷骰队列。
/// 【设计模式】：观察者模式 (Observer) + 外观模式 (Facade)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)。
@MainActor
public final class WidgetAndLiveActivitySyncObserver {
    private let eventBus: any IDomainEventBus
    private let snapshotStore: SharedWidgetSnapshotStore
    private let liveActivityController: any ILiveActivitySessionController
    private let campaignRepository: any ICampaignRepository
    private let sessionRepository: any ISessionLogRepository
    private let characterRepository: any ICharacterRepository
    private let questRepository: any IQuestRepository
    private let chronicleRepository: any IChronicleEventRepository
    private let diceRollRepository: any IDiceRollRepository
    private let encounterRepository: any ICombatEncounterRepository
    private let npcRepository: any INPCRepository
    private let factionRepository: any IFactionRepository
    private let themeManager: ArcaneThemeManager
    private let isTestingEnvironment: Bool

    private var token: EventSubscriptionToken?
    private var isIngestingPendingRolls = false
    public private(set) var syncCount: Int = 0

    public init(
        eventBus: any IDomainEventBus,
        snapshotStore: SharedWidgetSnapshotStore,
        liveActivityController: any ILiveActivitySessionController,
        campaignRepository: any ICampaignRepository,
        sessionRepository: any ISessionLogRepository,
        characterRepository: any ICharacterRepository,
        questRepository: any IQuestRepository,
        chronicleRepository: any IChronicleEventRepository,
        diceRollRepository: any IDiceRollRepository,
        encounterRepository: any ICombatEncounterRepository,
        npcRepository: any INPCRepository,
        factionRepository: any IFactionRepository,
        themeManager: ArcaneThemeManager,
        isTestingEnvironment: Bool = false
    ) {
        self.eventBus = eventBus
        self.snapshotStore = snapshotStore
        self.liveActivityController = liveActivityController
        self.campaignRepository = campaignRepository
        self.sessionRepository = sessionRepository
        self.characterRepository = characterRepository
        self.questRepository = questRepository
        self.chronicleRepository = chronicleRepository
        self.diceRollRepository = diceRollRepository
        self.encounterRepository = encounterRepository
        self.npcRepository = npcRepository
        self.factionRepository = factionRepository
        self.themeManager = themeManager
        self.isTestingEnvironment = isTestingEnvironment

        self.token = eventBus.subscribe { [weak self] event in
            self?.handleEvent(event)
        }
    }

    private func handleEvent(_ event: DomainEvent) {
        switch event {
        case .widgetMatrixRefreshed, .diceCollisionImpact:
            return
        default:
            refreshSnapshotAndLiveActivities()
        }
    }

    /// 【业务意图】：重新投影全库至 `SharedWidgetSnapshotStore` 并同步活跃中的 Live Activity。
    public func refreshSnapshotAndLiveActivities(now: Date = Date()) {
        do {
            let campaigns = try campaignRepository.fetchAllCampaigns()
            let sessions = try sessionRepository.fetchAllSessions()
            let characters = try characterRepository.fetchAllCharacters()
            let quests = try questRepository.fetchAllQuests()
            let chronicles = try chronicleRepository.fetchAllEvents()
            let rolls = try diceRollRepository.fetchDiceRolls(campaignId: nil, limit: 40)
            let encounters = try encounterRepository.fetchAllEncounters()
            let npcs = try npcRepository.fetchAllNPCs()
            let factions = try factionRepository.fetchAllFactions()

            let prefs = snapshotStore.loadPreferences()
            let previous = snapshotStore.loadSnapshot()
            let snapshot = WidgetSnapshotProjectionEngine.buildMatrixSnapshot(
                campaigns: campaigns,
                sessions: sessions,
                characters: characters,
                quests: quests,
                chronicleEvents: chronicles,
                diceRolls: rolls,
                encounters: encounters,
                npcs: npcs,
                factions: factions,
                preferences: prefs,
                previousSnapshot: previous,
                isDarkTheme: themeManager.mode == .midnightAtlas,
                now: now
            )
            snapshotStore.saveSnapshot(snapshot)
            syncCount += 1

            if !isTestingEnvironment {
                WidgetCenter.shared.reloadAllTimelines()
            }

            let activeSessions = sessions.filter {
                $0.runtimeProfile.isLiveActivityEnabled &&
                ($0.runtimeProfile.runtimeStatus == .running || $0.runtimeProfile.runtimeStatus == .paused)
            }
            let activeIds = Set(activeSessions.map(\.id))

            Task { @MainActor [weak self] in
                guard let self else { return }
                await self.liveActivityController.pruneStaleActivities(keepingActiveSessionIds: activeIds)
                for session in activeSessions {
                    let campaign = campaigns.first(where: { $0.id == session.campaignId })
                    let activeEncounter = encounters.first(where: {
                        $0.campaignId == session.campaignId &&
                        ($0.phase == .turnActive || $0.phase == .initiativeRolling || $0.phase == .roundResolving)
                    })
                    let payload = WidgetSnapshotProjectionEngine.buildLiveActivityPayload(
                        session: session,
                        campaign: campaign,
                        activeEncounter: activeEncounter,
                        now: now
                    )
                    await self.liveActivityController.startOrUpdateSession(
                        attributes: payload.attributes,
                        state: payload.state
                    )
                }
            }
        } catch {
            // 读取异常时静默保留上一次合法快照，不打断主 UI 流程
        }
    }

    /// 【业务意图】：把桌面「命运骰子」小组件产出的待落库队列吸收进 SwiftData `DiceRollRecord`（通过可撤销命令）。
    @discardableResult
    public func ingestPendingWidgetRollsIfNeeded(commandHistory: CommandHistoryManager) -> Int {
        guard !isIngestingPendingRolls else { return 0 }
        let pending = snapshotStore.drainPendingDiceRolls()
        guard !pending.isEmpty else { return 0 }
        isIngestingPendingRolls = true
        defer { isIngestingPendingRolls = false }

        do {
            let cmd = IngestPendingWidgetRollsCommand(
                pendingRolls: pending,
                diceRollRepository: diceRollRepository,
                eventBus: eventBus
            )
            try commandHistory.perform(cmd)
            return pending.count
        } catch {
            // 若入库失败重新放回队列防止丢失
            for item in pending {
                snapshotStore.appendPendingDiceRoll(item)
            }
            return 0
        }
    }
}
