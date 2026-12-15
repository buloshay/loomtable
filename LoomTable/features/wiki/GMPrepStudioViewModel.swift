//
//  GMPrepStudioViewModel.swift
//  LoomTable
//
//  【职责说明】：管理 GM 备团工坊业务逻辑：智能备团清单生成与勾选、原创剧情钩子随机生成、钩子转任务、以及一键写入团务日志议程。
//  【设计模式】：MVVM ViewModel + 命令调度。
//  【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)。
//

import Foundation
import Observation

/// 【职责说明】：GM 备团工坊 ViewModel。
/// 【设计模式】：MVVM ViewModel。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
@Observable
public final class GMPrepStudioViewModel {
    public let campaignId: UUID
    private let container: AppContainer
    private var eventToken: EventSubscriptionToken?

    public private(set) var campaign: Campaign?
    public private(set) var npcs: [NPC] = []
    public private(set) var locations: [Location] = []
    public private(set) var quests: [Quest] = []
    public private(set) var factions: [Faction] = []
    public private(set) var sessions: [SessionLog] = []
    public private(set) var encounters: [CombatEncounter] = []
    public private(set) var allRefs: [WikiEntityRef] = []

    public var checklist: [GMPrepChecklistItem] = []
    public private(set) var generatedHooks: [GeneratedStoryHook] = []
    public var selectedAgendaSessionId: UUID? = nil

    public init(campaignId: UUID, container: AppContainer) {
        self.campaignId = campaignId
        self.container = container
        reload()
        self.eventToken = container.eventBus.subscribe { [weak self] _ in
            self?.reload()
        }
    }

    public func reload() {
        do {
            self.campaign = try container.campaignRepository.fetchCampaign(id: campaignId)
            self.npcs = try container.npcRepository.fetchNPCs(campaignId: campaignId)
            self.locations = try container.locationRepository.fetchLocations(campaignId: campaignId)
            self.quests = try container.questRepository.fetchQuests(campaignId: campaignId)
            let items = try container.itemRepository.fetchItems(campaignId: campaignId)
            self.factions = try container.factionRepository.fetchFactions(campaignId: campaignId)
            self.sessions = try container.sessionRepository.fetchSessions(campaignId: campaignId)
            self.encounters = try container.encounterRepository.fetchEncounters(campaignId: campaignId)
            self.allRefs = WikiLinkParserAndIndexEngine.collectAllRefs(
                npcs: npcs,
                locations: locations,
                quests: quests,
                items: items,
                factions: factions
            )
            if selectedAgendaSessionId == nil {
                selectedAgendaSessionId = sessions.first(where: { $0.phase == .planned })?.id ?? sessions.first?.id
            }
            refreshChecklist()
        } catch {
            container.router.showToast("加载备团上下文失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func refreshChecklist() {
        guard let campaign else { return }
        let checkedIds = Set(checklist.filter(\.isChecked).map(\.title))
        var fresh = GMPrepChecklistGenerator.generateChecklist(
            campaign: campaign,
            quests: quests,
            npcs: npcs,
            factions: factions,
            sessions: sessions,
            encounters: encounters
        )
        for idx in fresh.indices where checkedIds.contains(fresh[idx].title) {
            fresh[idx].isChecked = true
        }
        self.checklist = fresh
    }

    public func toggleChecklistItem(_ id: UUID) {
        guard let idx = checklist.firstIndex(where: { $0.id == id }) else { return }
        container.sensoryDispatcher.dispatch(.brassLatch)
        checklist[idx].isChecked.toggle()
    }

    public func rollNewHook() {
        container.sensoryDispatcher.dispatch(.diceClatter)
        var rng = SystemRandomNumberGenerator()
        let hook = OriginalHookGenerator.generateHook(
            npcs: npcs,
            locations: locations,
            factions: factions,
            using: &rng
        )
        generatedHooks.insert(hook, at: 0)
    }

    /// 【业务意图】：将生成的剧情钩子一键立卷为战役「风闻提案」任务（可撤销）。
    public func convertHookToQuest(_ hook: GeneratedStoryHook) {
        let draft = OriginalHookGenerator.makeQuestDraft(from: hook, campaignId: campaignId)
        do {
            try container.commandHistory.perform(
                SaveQuestCommand(previous: nil, updated: draft, repository: container.questRepository, eventBus: container.eventBus)
            )
            container.router.showToast("已将钩子立卷为任务《\(draft.title)》", tone: .emeraldSuccess)
        } catch {
            container.router.showToast("生成任务失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    /// 【业务意图】：将任意随机钩子或全套备团清单直接写入选定团务日志（或新建筹划幕）议程。
    public func insertHookToSession(_ hook: GeneratedStoryHook) {
        insertTextBlockToSession(
            block: "### [备团钩子] \(hook.title)\n\(hook.formattedSummaryWithLinks)",
            linkedLocationId: hook.linkedLocationId,
            label: hook.title
        )
    }

    public func insertChecklistToSession() {
        let lines = checklist.prefix(8).map { item in
            let box = item.isChecked ? "[x]" : "[ ]"
            return "- \(box) 【\(item.priority.displayName)】\(item.title)：\(item.suggestedAction)"
        }
        guard !lines.isEmpty else { return }
        let block = "### [GM 备团清单]\n" + lines.joined(separator: "\n")
        insertTextBlockToSession(block: block, linkedLocationId: nil, label: "GM 备团清单")
    }

    private func insertTextBlockToSession(block: String, linkedLocationId: UUID?, label: String) {
        do {
            let target = sessions.first(where: { $0.id == selectedAgendaSessionId })
            if let existing = target {
                let updated = SessionAgendaInsertionService.appendAgenda(
                    block: block,
                    linkedLocationId: linkedLocationId,
                    to: existing
                )
                try container.commandHistory.perform(
                    InsertWikiEntryToSessionAgendaCommand(
                        previousSession: existing,
                        updatedSession: updated,
                        entryLabel: label,
                        repository: container.sessionRepository,
                        eventBus: container.eventBus
                    )
                )
            } else {
                let nextNum = try container.sessionRepository.nextSessionNumber(campaignId: campaignId)
                let newSession = SessionLog(
                    campaignId: campaignId,
                    sessionNumber: nextNum,
                    title: "第 \(nextNum) 幕备团议程",
                    phase: .planned,
                    summary: "由 GM 备团工坊生成的开团提纲。",
                    chronicleNotes: block,
                    featuredLocationIds: linkedLocationId.map { [$0] } ?? [],
                    tags: ["备团议程"]
                )
                try container.commandHistory.perform(
                    InsertWikiEntryToSessionAgendaCommand(
                        previousSession: nil,
                        updatedSession: newSession,
                        entryLabel: label,
                        repository: container.sessionRepository,
                        eventBus: container.eventBus
                    )
                )
                selectedAgendaSessionId = newSession.id
            }
            container.router.showToast("已写入团务议程（支持底部撤销）", tone: .emeraldSuccess)
        } catch {
            container.router.showToast("写入议程失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }
}
