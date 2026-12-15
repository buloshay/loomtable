//
//  SessionConsoleViewModel.swift
//  LoomTable
//
//  【职责说明】：管理「开团台（Session Console）」的实时计时状态、场景切换打点、GM 备团议程消费、PC/NPC 出席点名、实时时间线笔记、快速掷骰、战斗入口与灵动岛开关。
//  【设计模式】：MVVM ViewModel + 命令模式 (Command) + 状态模式 (State)。
//  【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)。
//

import Foundation
import Observation

/// 【职责说明】：开团台四大内嵌分栏枚举。
/// 【设计模式】：分页选择枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum SessionConsoleTab: String, CaseIterable, Sendable, Identifiable {
    case agenda
    case attendance
    case notes
    case scenes

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .agenda: return "议程"
        case .attendance: return "出席"
        case .notes: return "实录"
        case .scenes: return "场景"
        }
    }
}

/// 【职责说明】：单屏开团指挥台业务逻辑协调器。
/// 【设计模式】：MVVM ViewModel。
/// 【设计原则】：遵循单一职责原则 (SRP) 与迪米特法则 (LoD)。
@MainActor
@Observable
public final class SessionConsoleViewModel {
    private let sessionId: UUID
    private let container: AppContainer
    private var eventToken: EventSubscriptionToken?

    public private(set) var session: SessionLog?
    public private(set) var campaign: Campaign?
    public private(set) var campaignCharacters: [Character] = []
    public private(set) var campaignNPCs: [NPC] = []
    public private(set) var campaignLocations: [Location] = []
    public private(set) var campaignQuests: [Quest] = []
    public private(set) var campaignFactions: [Faction] = []
    public private(set) var campaignEncounters: [CombatEncounter] = []
    public private(set) var campaignDiceRolls: [DiceRoll] = []
    public private(set) var allWikiRefs: [WikiEntityRef] = []

    public var selectedTab: SessionConsoleTab = .agenda
    public var noteDraftText: String = ""
    public var noteCategory: SessionNoteCategory = .storyBeat
    public var noteIsGMSecret: Bool = false
    public var customAgendaTitle: String = ""
    public var showSecretNotes: Bool = true

    public init(sessionId: UUID, container: AppContainer) {
        self.sessionId = sessionId
        self.container = container
        reload()
        syncRosterIfNeeded()
        self.eventToken = container.eventBus.subscribe { [weak self] _ in
            self?.reload()
        }
    }

    public var runtimeState: any ISessionRuntimeState {
        SessionRuntimeStateFactory.state(for: session?.runtimeProfile.runtimeStatus ?? .preparing)
    }

    public var activeEncounter: CombatEncounter? {
        campaignEncounters.first(where: {
            $0.phase == .turnActive || $0.phase == .initiativeRolling || $0.phase == .roundResolving
        }) ?? campaignEncounters.first(where: { $0.sessionId == sessionId })
    }

    public var liveActivityMode: LiveActivityDisplayMode {
        LiveActivityDisplayMode(rawValue: session?.runtimeProfile.preferredLiveActivityModeRaw ?? "session") ?? .session
    }

    public func reload() {
        do {
            guard let loaded = try container.sessionRepository.fetchSession(id: sessionId) else {
                self.session = nil
                return
            }
            self.session = loaded
            self.campaign = try container.campaignRepository.fetchCampaign(id: loaded.campaignId)
            self.campaignCharacters = try container.characterRepository.fetchCharacters(campaignId: loaded.campaignId)
            self.campaignNPCs = try container.npcRepository.fetchNPCs(campaignId: loaded.campaignId)
            self.campaignLocations = try container.locationRepository.fetchLocations(campaignId: loaded.campaignId)
            self.campaignQuests = try container.questRepository.fetchQuests(campaignId: loaded.campaignId)
            self.campaignFactions = try container.factionRepository.fetchFactions(campaignId: loaded.campaignId)
            self.campaignEncounters = try container.encounterRepository.fetchEncounters(campaignId: loaded.campaignId)
            self.campaignDiceRolls = try container.diceRollRepository.fetchDiceRolls(campaignId: loaded.campaignId, limit: 60)
            let items = try container.itemRepository.fetchItems(campaignId: loaded.campaignId)
            self.allWikiRefs = WikiLinkParserAndIndexEngine.collectAllRefs(
                npcs: campaignNPCs,
                locations: campaignLocations,
                quests: campaignQuests,
                items: items,
                factions: campaignFactions
            )
        } catch {
            container.router.showToast("加载开团台失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    private func syncRosterIfNeeded() {
        guard let session,
              session.runtimeProfile.attendanceRecords.isEmpty,
              (!campaignCharacters.isEmpty || !campaignNPCs.isEmpty) else {
            return
        }
        let synced = SessionAttendanceAndAgendaEngine.syncRoster(
            for: session,
            characters: campaignCharacters,
            npcs: campaignNPCs
        )
        try? container.sessionRepository.saveSession(synced)
        self.session = synced
    }

    // MARK: - 1. 计时与运行态控制

    public func startOrResume(at now: Date = Date()) {
        guard let current = session else { return }
        let fromStatus = current.runtimeProfile.runtimeStatus
        let updated: SessionLog
        if fromStatus == .paused || fromStatus == .concluded {
            updated = SessionTimingAndSceneEngine.resumeSession(current, at: now)
        } else {
            updated = SessionTimingAndSceneEngine.startSession(current, at: now)
        }
        performMutation(
            previous: current,
            updated: updated,
            title: fromStatus == .paused ? "继续开团计时" : "宣布开团「\(current.title)」",
            event: .sessionRuntimeStateChanged(
                sessionId: current.id,
                campaignId: current.campaignId,
                from: fromStatus,
                to: updated.runtimeProfile.runtimeStatus
            )
        )
    }

    public func pauseTimer(at now: Date = Date()) {
        guard let current = session else { return }
        let fromStatus = current.runtimeProfile.runtimeStatus
        let updated = SessionTimingAndSceneEngine.pauseSession(current, reason: "桌台暂停", at: now)
        guard updated.runtimeProfile.runtimeStatus != fromStatus else { return }
        performMutation(
            previous: current,
            updated: updated,
            title: "暂停团务计时",
            event: .sessionRuntimeStateChanged(
                sessionId: current.id,
                campaignId: current.campaignId,
                from: fromStatus,
                to: .paused
            )
        )
    }

    public func concludeAndOpenWrapUp(at now: Date = Date()) {
        guard let current = session else { return }
        let fromStatus = current.runtimeProfile.runtimeStatus
        let updated: SessionLog
        if fromStatus == .running || fromStatus == .paused || fromStatus == .preparing {
            updated = SessionTimingAndSceneEngine.concludeSession(current, at: now)
            performMutation(
                previous: current,
                updated: updated,
                title: "结束本场并进入收团台",
                event: .sessionRuntimeStateChanged(
                    sessionId: current.id,
                    campaignId: current.campaignId,
                    from: fromStatus,
                    to: .concluded
                )
            )
        }
        container.router.pushSessionWrapUp(current.id, campaignId: current.campaignId)
    }

    public func openWrapUpOnly() {
        guard let session else { return }
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        container.router.pushSessionWrapUp(session.id, campaignId: session.campaignId)
    }

    // MARK: - 2. 场景管理与切幕打点

    public func switchScene(_ scene: SessionSceneEntry, at now: Date = Date()) {
        guard let current = session else { return }
        let updated = SessionTimingAndSceneEngine.switchToScene(sceneId: scene.id, in: current, at: now)
        performMutation(
            previous: current,
            updated: updated,
            title: "切换场景至「\(scene.title)」",
            event: .sessionSceneSwitched(sessionId: current.id, sceneId: scene.id, sceneTitle: scene.title)
        )
    }

    public func openAddSceneEditor() {
        guard let session else { return }
        container.sensoryDispatcher.dispatch(.brassLatch)
        container.router.presentSheet(.sessionSceneEditor(sessionId: session.id, editing: nil))
    }

    public func openTemplatePicker() {
        guard let session else { return }
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        container.router.presentSheet(.sessionTemplatePicker(sessionId: session.id))
    }

    public func openEditSceneEditor(_ scene: SessionSceneEntry) {
        guard let session else { return }
        container.sensoryDispatcher.dispatch(.brassLatch)
        container.router.presentSheet(.sessionSceneEditor(sessionId: session.id, editing: scene))
    }

    public func deleteScene(_ scene: SessionSceneEntry) {
        guard let current = session else { return }
        let updated = SessionTimingAndSceneEngine.deleteScene(sceneId: scene.id, from: current)
        performMutation(previous: current, updated: updated, title: "移除场景「\(scene.title)」")
    }

    public func navigateToSceneLocation(_ scene: SessionSceneEntry) {
        guard let session, let locId = scene.locationId else { return }
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        container.router.pushWikiEntry(campaignId: session.campaignId, kind: .location, entityId: locId)
    }

    // MARK: - 3. 议程消费与管理

    public func importFromGMPrep() {
        guard let current = session, let campaign else { return }
        let allSessions = (try? container.sessionRepository.fetchSessions(campaignId: campaign.id)) ?? [current]
        let result = SessionAttendanceAndAgendaEngine.importGMPrepChecklist(
            into: current,
            campaign: campaign,
            quests: campaignQuests,
            npcs: campaignNPCs,
            factions: campaignFactions,
            allSessions: allSessions,
            encounters: campaignEncounters
        )
        if result.importedCount == 0 {
            container.router.showToast("备团清单条目已全部在列，无需重复导入", tone: .arcaneBrass)
            return
        }
        performMutation(
            previous: current,
            updated: result.updatedSession,
            title: "从 GM 备团工坊导入 \(result.importedCount) 项议程"
        )
        container.router.showToast("已导入 \(result.importedCount) 项备团议程", tone: .emeraldSuccess)
    }

    public func toggleAgenda(_ item: SessionAgendaItem) {
        guard let current = session else { return }
        let updated = SessionAttendanceAndAgendaEngine.toggleAgendaItem(id: item.id, in: current)
        performMutation(previous: current, updated: updated, title: item.isCompleted ? "重置议程「\(item.title)」" : "完成议程「\(item.title)」")
    }

    public func addCustomAgenda() {
        guard let current = session else { return }
        let trimmed = customAgendaTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let updated = SessionAttendanceAndAgendaEngine.addAgendaItem(title: trimmed, to: current)
        customAgendaTitle = ""
        performMutation(previous: current, updated: updated, title: "新增议程「\(trimmed)」")
    }

    public func removeAgenda(_ item: SessionAgendaItem) {
        guard let current = session else { return }
        let updated = SessionAttendanceAndAgendaEngine.removeAgendaItem(id: item.id, from: current)
        performMutation(previous: current, updated: updated, title: "移除议程「\(item.title)」")
    }

    // MARK: - 4. 出席追踪与缺席悬念

    public func cycleAttendance(for record: SessionAttendanceRecord) {
        guard let current = session else { return }
        let nextStatus = record.status.nextCycledStatus
        let updated = SessionAttendanceAndAgendaEngine.updateAttendance(
            in: current,
            entityId: record.entityId,
            kind: record.kind,
            displayName: record.displayName,
            playerName: record.playerName,
            status: nextStatus
        )
        performMutation(
            previous: current,
            updated: updated,
            title: "登记「\(record.displayName)」：\(nextStatus.displayName)",
            event: .sessionAttendanceUpdated(
                sessionId: current.id,
                participantName: record.displayName,
                status: nextStatus
            )
        )
    }

    public func toggleNPCAttendance(_ npc: NPC) {
        guard let current = session else { return }
        let existing = current.runtimeProfile.attendanceRecords.first(where: { $0.entityId == npc.id && $0.kind == .npc })
        let nextStatus: AttendanceStatus = (existing?.status == .cameo || existing?.status == .present) ? .absent : .cameo
        let updated = SessionAttendanceAndAgendaEngine.updateAttendance(
            in: current,
            entityId: npc.id,
            kind: .npc,
            displayName: npc.name,
            status: nextStatus
        )
        performMutation(
            previous: current,
            updated: updated,
            title: "NPC「\(npc.name)」：\(nextStatus.displayName)",
            event: .sessionAttendanceUpdated(
                sessionId: current.id,
                participantName: npc.name,
                status: nextStatus
            )
        )
    }

    public func adoptAbsenceHookIntoCliffhanger(_ hook: String) {
        guard let current = session else { return }
        var updated = current
        if updated.cliffhanger.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            updated.cliffhanger = hook
        } else if !updated.cliffhanger.contains(hook) {
            updated.cliffhanger += "\n" + hook
        }
        updated.updatedAt = Date()
        performMutation(previous: current, updated: updated, title: "将缺席悬念写入下集悬念")
        container.router.showToast("已沉淀至下集悬念", tone: .emeraldSuccess)
    }

    // MARK: - 5. 实时时间线笔记

    public func submitTimelineNote() {
        guard let current = session else { return }
        let trimmed = noteDraftText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let isSecret = noteIsGMSecret || noteCategory == .gmSecret
        let updated = SessionAttendanceAndAgendaEngine.appendTimelineNote(
            content: trimmed,
            category: noteCategory,
            isGMSecret: isSecret,
            to: current
        )
        noteDraftText = ""
        performMutation(
            previous: current,
            updated: updated,
            title: "记录实录：\(noteCategory.displayName)",
            event: .sessionTimelineNoteAdded(sessionId: current.id, category: noteCategory, isGMSecret: isSecret)
        )
    }

    // MARK: - 6. 快捷掷骰、战斗入口与灵动岛开关

    public func openQuickDice(expression: String? = nil, customLabel: String? = nil) {
        guard let session else { return }
        container.sensoryDispatcher.dispatch(.diceClatter)
        let sceneTitle = session.runtimeProfile.activeScene?.title ?? session.title
        container.router.presentSheet(.quickDiceRoller(DiceQuickLaunchContext(
            campaignId: session.campaignId,
            sessionId: session.id,
            rollerName: campaign?.userRole == .gameMaster ? "桌面主持人" : "冒险小队",
            label: customLabel ?? "「\(sceneTitle)」桌台检定",
            expression: expression ?? "1d20+4",
            sceneTag: sceneTitle
        )))
    }

    public func openCombatTracker() {
        container.sensoryDispatcher.dispatch(.combatTurnHorn)
        if let activeEncounter {
            container.router.pushCombatFromCampaign(activeEncounter.id)
        } else {
            container.router.switchTab(to: .combat)
        }
    }

    public func toggleLiveActivityEnabled() {
        guard let current = session else { return }
        var updated = current
        updated.runtimeProfile.isLiveActivityEnabled.toggle()
        updated.updatedAt = Date()
        let isEnabled = updated.runtimeProfile.isLiveActivityEnabled
        performMutation(
            previous: current,
            updated: updated,
            title: isEnabled ? "开启灵动岛实时同步" : "暂停灵动岛推送",
            event: .liveActivitySynced(sessionId: current.id, mode: liveActivityMode, active: isEnabled)
        )
    }

    public func toggleLiveActivityDisplayMode() {
        guard let current = session else { return }
        let nextMode: LiveActivityDisplayMode = (liveActivityMode == .session) ? .combat : .session
        var updated = current
        updated.runtimeProfile.preferredLiveActivityModeRaw = nextMode.rawValue
        updated.updatedAt = Date()
        performMutation(
            previous: current,
            updated: updated,
            title: "灵动岛切换为\(nextMode.displayName)",
            event: .liveActivitySynced(sessionId: current.id, mode: nextMode, active: updated.runtimeProfile.isLiveActivityEnabled)
        )
    }

    // MARK: - 私有命令包装

    private func performMutation(
        previous: SessionLog,
        updated: SessionLog,
        title: String,
        event: DomainEvent? = nil
    ) {
        do {
            let cmd = MutateSessionRuntimeCommand(
                previous: previous,
                updated: updated,
                actionTitle: title,
                repository: container.sessionRepository,
                eventBus: container.eventBus,
                executeEvent: event
            )
            try container.commandHistory.perform(cmd)
        } catch {
            container.router.showToast("操作失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }
}
