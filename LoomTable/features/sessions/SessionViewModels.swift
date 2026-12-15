//
//  SessionViewModels.swift
//  LoomTable
//
//  【职责说明】：管理团务日志创建/编辑表单及单幕详情页的业务逻辑（含状态机推进与可撤销删除）。
//  【设计模式】：MVVM ViewModel + 状态模式 + 命令模式。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import Foundation
import Observation

/// 【职责说明】：团务日志详情 ViewModel，负责状态推进、GM 密注火漆揭封与删除。
/// 【设计模式】：MVVM ViewModel。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
@Observable
public final class SessionDetailViewModel {
    private let sessionId: UUID
    private let container: AppContainer
    private var eventToken: EventSubscriptionToken?

    public private(set) var session: SessionLog?
    public private(set) var participants: [Character] = []
    public private(set) var featuredLocations: [Location] = []
    public private(set) var allRefs: [WikiEntityRef] = []
    public private(set) var isSyncedToChronicle: Bool = false
    public var isSecretRevealed: Bool = false

    public init(sessionId: UUID, container: AppContainer) {
        self.sessionId = sessionId
        self.container = container
        reload()
        self.eventToken = container.eventBus.subscribe { [weak self] _ in
            self?.reload()
        }
    }

    public var lifecycleState: any ISessionLifecycleState {
        SessionLifecycleStateFactory.state(for: session?.phase ?? .recapped)
    }

    public func reload() {
        do {
            let loaded = try container.sessionRepository.fetchSession(id: sessionId)
            self.session = loaded
            if let loaded {
                var chars: [Character] = []
                for cid in loaded.participatingCharacterIds {
                    if let c = try container.characterRepository.fetchCharacter(id: cid) {
                        chars.append(c)
                    }
                }
                self.participants = chars
                let npcs = try container.npcRepository.fetchNPCs(campaignId: loaded.campaignId)
                let locs = try container.locationRepository.fetchLocations(campaignId: loaded.campaignId)
                let quests = try container.questRepository.fetchQuests(campaignId: loaded.campaignId)
                let items = try container.itemRepository.fetchItems(campaignId: loaded.campaignId)
                let facs = try container.factionRepository.fetchFactions(campaignId: loaded.campaignId)
                let events = try container.chronicleRepository.fetchEvents(campaignId: loaded.campaignId)
                self.featuredLocations = locs.filter { loaded.featuredLocationIds.contains($0.id) }
                self.allRefs = WikiLinkParserAndIndexEngine.collectAllRefs(
                    npcs: npcs,
                    locations: locs,
                    quests: quests,
                    items: items,
                    factions: facs
                )
                self.isSyncedToChronicle = events.contains { $0.linkedSessionId == loaded.id }
            }
        } catch {
            container.router.showToast("读取团务日志失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    /// 【业务意图】：将当前团务日志一键摘取写入战役编年史时间线（幂等去重）。
    public func exportToChronicle() {
        guard let session,
              let campaign = try? container.campaignRepository.fetchCampaign(id: session.campaignId) else { return }
        if isSyncedToChronicle {
            container.router.pushChronicle(campaignId: session.campaignId)
            return
        }
        let locs = (try? container.locationRepository.fetchLocations(campaignId: session.campaignId)) ?? []
        let npcs = (try? container.npcRepository.fetchNPCs(campaignId: session.campaignId)) ?? []
        let event = ChronicleAutoExtractEngine.makeChronicleEvent(
            from: session,
            calendar: campaign.calendarSystem,
            locations: locs,
            npcs: npcs
        )
        do {
            try container.commandHistory.perform(
                SaveChronicleEventCommand(
                    previous: nil,
                    updated: event,
                    repository: container.chronicleRepository,
                    eventBus: container.eventBus
                )
            )
            container.router.showToast("已摘取至编年史时间线", tone: .emeraldSuccess)
        } catch {
            container.router.showToast("同步编年史失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func toggleSecretSeal() {
        container.sensoryDispatcher.dispatch(isSecretRevealed ? .parchmentTurn : .waxSealStamp)
        isSecretRevealed.toggle()
    }

    public func advancePrimaryPhase() {
        guard let current = session, let nextPhase = lifecycleState.nextPrimaryPhase else { return }
        var updated = current
        updated.phase = nextPhase
        updated.updatedAt = Date()
        do {
            let cmd = UpdateSessionCommand(
                previous: current,
                updated: updated,
                repository: container.sessionRepository,
                eventBus: container.eventBus
            )
            try container.commandHistory.perform(cmd)
        } catch {
            container.router.showToast("变更状态失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func openEdit() {
        guard let session else { return }
        container.sensoryDispatcher.dispatch(.brassLatch)
        container.router.presentSheet(.editSession(session))
    }

    public func requestDelete(onDeletedPop: @escaping @MainActor () -> Void) {
        guard let session else { return }
        container.sensoryDispatcher.dispatch(.waxSealStamp)
        container.router.presentConfirm(
            ConfirmDialogPayload(
                title: "销毁团务记录「\(session.formattedHeadline)」？",
                message: "移除后可通过底部撤销条立即恢复完整笔记与密注。",
                confirmTitle: "确认删除",
                cancelTitle: "保留卷宗",
                isDestructive: true
            ) { [weak self] in
                guard let self else { return }
                self.container.router.dismissConfirm()
                do {
                    let cmd = DeleteSessionCommand(
                        session: session,
                        repository: self.container.sessionRepository,
                        eventBus: self.container.eventBus
                    )
                    try self.container.commandHistory.perform(cmd)
                    onDeletedPop()
                } catch {
                    self.container.router.showToast("删除失败：\(error.localizedDescription)", tone: .crimsonAlert)
                }
            }
        )
    }
}

/// 【职责说明】：团务日志创建与编辑表单 ViewModel。
/// 【设计模式】：MVVM ViewModel + 命令构建。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
@Observable
public final class SessionEditorViewModel {
    private let container: AppContainer
    private let campaignId: UUID
    private let originalSession: SessionLog?

    public private(set) var campaignCharacters: [Character] = []

    public var sessionNumber: Int
    public var title: String
    public var playedAt: Date
    public var durationMinutes: Int
    public var phase: SessionPhase
    public var inGameDateRange: String
    public var summary: String
    public var chronicleNotes: String
    public var gmSecretNotes: String
    public var cliffhanger: String
    public var selectedParticipantIds: Set<UUID>
    public var experienceAwarded: Int
    public var resourceDeltaNote: String

    public var titleError: String?

    public var isEditing: Bool { originalSession != nil }

    public init(container: AppContainer, campaignId: UUID, editing session: SessionLog? = nil) {
        self.container = container
        self.campaignId = campaignId
        self.originalSession = session
        let fetchedCharacters = (try? container.characterRepository.fetchCharacters(campaignId: campaignId)) ?? []
        self.campaignCharacters = fetchedCharacters

        if let session {
            self.sessionNumber = session.sessionNumber
            self.title = session.title
            self.playedAt = session.playedAt
            self.durationMinutes = session.durationMinutes
            self.phase = session.phase
            self.inGameDateRange = session.inGameDateRange
            self.summary = session.summary
            self.chronicleNotes = session.chronicleNotes
            self.gmSecretNotes = session.gmSecretNotes
            self.cliffhanger = session.cliffhanger
            self.selectedParticipantIds = Set(session.participatingCharacterIds)
            self.experienceAwarded = session.experienceAwarded
            self.resourceDeltaNote = session.resourceDeltaNote
        } else {
            let nextNum = (try? container.sessionRepository.nextSessionNumber(campaignId: campaignId)) ?? 1
            self.sessionNumber = nextNum
            self.title = ""
            self.playedAt = Date()
            self.durationMinutes = 180
            self.phase = .recapped
            self.inGameDateRange = ""
            self.summary = ""
            self.chronicleNotes = ""
            self.gmSecretNotes = ""
            self.cliffhanger = ""
            self.selectedParticipantIds = Set(fetchedCharacters.map(\.id))
            self.experienceAwarded = 0
            self.resourceDeltaNote = ""
        }
    }

    public func toggleParticipant(_ id: UUID) {
        container.sensoryDispatcher.dispatch(.brassLatch)
        if selectedParticipantIds.contains(id) {
            selectedParticipantIds.remove(id)
        } else {
            selectedParticipantIds.insert(id)
        }
    }

    @discardableResult
    public func save() -> Bool {
        titleError = nil
        let now = Date()
        let draft = SessionLog(
            id: originalSession?.id ?? UUID(),
            campaignId: campaignId,
            sessionNumber: sessionNumber,
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            playedAt: playedAt,
            durationMinutes: durationMinutes,
            phase: phase,
            inGameDateRange: inGameDateRange.trimmingCharacters(in: .whitespacesAndNewlines),
            summary: summary.trimmingCharacters(in: .whitespacesAndNewlines),
            chronicleNotes: chronicleNotes.trimmingCharacters(in: .whitespacesAndNewlines),
            gmSecretNotes: gmSecretNotes.trimmingCharacters(in: .whitespacesAndNewlines),
            cliffhanger: cliffhanger.trimmingCharacters(in: .whitespacesAndNewlines),
            mvpCharacterId: originalSession?.mvpCharacterId,
            participatingCharacterIds: Array(selectedParticipantIds),
            featuredLocationIds: originalSession?.featuredLocationIds ?? [],
            experienceAwarded: experienceAwarded,
            resourceDeltaNote: resourceDeltaNote.trimmingCharacters(in: .whitespacesAndNewlines),
            tags: originalSession?.tags ?? [],
            createdAt: originalSession?.createdAt ?? now,
            updatedAt: now
        )

        do {
            try DomainValidator.validate(draft)
            if let originalSession {
                let cmd = UpdateSessionCommand(
                    previous: originalSession,
                    updated: draft,
                    repository: container.sessionRepository,
                    eventBus: container.eventBus
                )
                try container.commandHistory.perform(cmd)
                container.router.showToast("已更新「\(draft.formattedHeadline)」", tone: .emeraldSuccess)
            } else {
                let cmd = CreateSessionCommand(
                    session: draft,
                    repository: container.sessionRepository,
                    eventBus: container.eventBus
                )
                try container.commandHistory.perform(cmd)
                container.router.showToast("团务「\(draft.formattedHeadline)」已归档", tone: .emeraldSuccess)
            }
            container.router.dismissSheet()
            return true
        } catch let error as DomainValidationError {
            container.sensoryDispatcher.dispatch(.waxSealStamp)
            if error.field == "title" {
                titleError = error.message
            } else {
                container.router.showToast(error.message, tone: .crimsonAlert)
            }
            return false
        } catch {
            container.router.showToast("保存团务失败：\(error.localizedDescription)", tone: .crimsonAlert)
            return false
        }
    }
}
