//
//  SessionWrapUpViewModel.swift
//  LoomTable
//
//  【职责说明】：管理「收团台（Session Wrap-Up）」业务逻辑：自动聚合掷骰/战斗/Wiki/编年史、生成并回写结构化纪要、编辑脱敏玩家手卡、火漆封存 GM 私记及触发长图导出。
//  【设计模式】：MVVM ViewModel + 命令模式 (Command)。
//  【设计原则】：遵循单一职责原则 (SRP) 与安全脱敏红线（玩家手卡与 GM 私记物理隔离）。
//

import Foundation
import Observation
import UIKit

/// 【职责说明】：收团台状态与业务协调器。
/// 【设计模式】：MVVM ViewModel。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
@Observable
public final class SessionWrapUpViewModel {
    private let sessionId: UUID
    private let container: AppContainer
    private var eventToken: EventSubscriptionToken?

    public private(set) var session: SessionLog?
    public private(set) var campaign: Campaign?
    public private(set) var digest: SessionRecapDigest = SessionRecapDigest()
    public private(set) var isSyncedToChronicle: Bool = false

    // 可编辑的玩家手卡草稿字段
    public var handoutSynopsis: String = ""
    public var handoutTeaser: String = ""
    public var handoutNPCUpdates: [HandoutNPCUpdate] = []
    public var handoutQuestProgresses: [HandoutQuestProgress] = []
    public var isGMSecretsRevealed: Bool = false

    public init(sessionId: UUID, container: AppContainer) {
        self.sessionId = sessionId
        self.container = container
        reload()
        self.eventToken = container.eventBus.subscribe { [weak self] _ in
            self?.reload()
        }
    }

    public func reload() {
        do {
            guard let loaded = try container.sessionRepository.fetchSession(id: sessionId) else {
                self.session = nil
                return
            }
            self.session = loaded
            let camp = try container.campaignRepository.fetchCampaign(id: loaded.campaignId)
            self.campaign = camp

            let dice = try container.diceRollRepository.fetchDiceRolls(campaignId: loaded.campaignId, limit: 200)
            let encounters = try container.encounterRepository.fetchEncounters(campaignId: loaded.campaignId)
            let npcs = try container.npcRepository.fetchNPCs(campaignId: loaded.campaignId)
            let locs = try container.locationRepository.fetchLocations(campaignId: loaded.campaignId)
            let quests = try container.questRepository.fetchQuests(campaignId: loaded.campaignId)
            let items = try container.itemRepository.fetchItems(campaignId: loaded.campaignId)
            let factions = try container.factionRepository.fetchFactions(campaignId: loaded.campaignId)
            let events = try container.chronicleRepository.fetchEvents(campaignId: loaded.campaignId)

            let builtDigest = SessionRecapAggregatorEngine.buildRecapDigest(
                session: loaded,
                diceRolls: dice,
                encounters: encounters,
                npcs: npcs,
                locations: locs,
                quests: quests,
                items: items,
                factions: factions,
                chronicleEvents: events
            )
            self.digest = builtDigest
            self.isSyncedToChronicle = events.contains { $0.linkedSessionId == loaded.id }

            if let savedHandout = loaded.runtimeProfile.wrapUpArchive.playerHandout {
                self.handoutSynopsis = savedHandout.storySynopsis
                self.handoutTeaser = savedHandout.nextEpisodeTeaser
                self.handoutNPCUpdates = savedHandout.npcUpdates
                self.handoutQuestProgresses = savedHandout.questProgresses
            } else {
                let draft = SessionRecapAggregatorEngine.buildPlayerHandoutDraft(
                    campaignTitle: camp?.title ?? "织局战役",
                    session: loaded,
                    digest: builtDigest,
                    npcs: npcs,
                    quests: quests
                )
                self.handoutSynopsis = draft.storySynopsis
                self.handoutTeaser = draft.nextEpisodeTeaser
                self.handoutNPCUpdates = draft.npcUpdates
                self.handoutQuestProgresses = draft.questProgresses
            }
        } catch {
            container.router.showToast("读取收团统计失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    /// 【业务意图】：一键汇总生成结构化团务纪要并写入 `SessionLog.summary` / `chronicleNotes`。
    public func generateAndSaveMinutes() {
        guard let current = session else { return }
        let markdown = SessionRecapAggregatorEngine.composeMinutesMarkdown(from: digest, session: current)
        var updated = current
        if updated.summary.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            updated.summary = handoutSynopsis.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        updated.chronicleNotes = markdown
        updated.runtimeProfile.wrapUpArchive.generatedMinutesMarkdown = markdown
        updated.runtimeProfile.wrapUpArchive.lastWrappedAt = Date()
        updated.updatedAt = Date()

        performMutation(
            previous: current,
            updated: updated,
            title: "生成并回写团务纪要",
            event: .sessionWrappedUp(
                sessionId: current.id,
                campaignId: current.campaignId,
                totalMinutes: max(1, digest.totalDurationSeconds / 60)
            )
        )
        container.router.showToast("本场纪要已回写至团务卷宗", tone: .emeraldSuccess)
    }

    /// 【业务意图】：保存编辑后的玩家手卡内容并打开 2x 羊皮纸长图导出面板。
    public func saveAndExportHandout() {
        guard let current = session else { return }
        let handout = buildCurrentHandout(session: current)
        var updated = current
        updated.runtimeProfile.wrapUpArchive.playerHandout = handout
        updated.cliffhanger = handout.nextEpisodeTeaser
        updated.updatedAt = Date()

        performMutation(
            previous: current,
            updated: updated,
            title: "更新并导出玩家手卡",
            event: .sessionHandoutExported(sessionId: current.id, campaignId: current.campaignId)
        )
        container.router.presentSheet(.sessionPlayerHandoutExport(sessionId: current.id))
    }

    /// 【业务意图】：复制脱敏后的群聊纯文本版「玩家手卡」至剪贴板。
    public func copyPlainTextHandoutToPasteboard() {
        guard let session else { return }
        let formatted = SessionHandoutPlainTextFormatter.formatShareableText(
            campaignTitle: campaign?.title ?? "织局战役",
            sessionHeadline: session.formattedHeadline,
            synopsis: handoutSynopsis,
            npcUpdates: handoutNPCUpdates,
            questProgresses: handoutQuestProgresses,
            teaser: handoutTeaser
        )
        UIPasteboard.general.string = formatted
        container.sensoryDispatcher.dispatch(.quillStroke)
        container.router.showToast("已复制脱敏纯文本手卡至剪贴板", tone: .emeraldSuccess)
    }

    /// 【业务意图】：封存/启封 GM 私密笔记存档。
    public func toggleSealGMSecretArchive() {
        guard let current = session else { return }
        var updated: SessionLog
        if current.runtimeProfile.wrapUpArchive.isGMSecretArchiveSealed {
            updated = current
            updated.runtimeProfile.wrapUpArchive.isGMSecretArchiveSealed = false
            updated.updatedAt = Date()
        } else {
            updated = SessionRecapAggregatorEngine.sealGMPrivateArchive(for: current)
        }
        let isSealed = updated.runtimeProfile.wrapUpArchive.isGMSecretArchiveSealed
        performMutation(
            previous: current,
            updated: updated,
            title: isSealed ? "火漆封存 GM 私记" : "启封 GM 私记",
            event: .sessionGMSecretSealed(sessionId: current.id, sealed: isSealed)
        )
        container.router.showToast(isSealed ? "GM 私记已加盖火漆封存" : "已启封 GM 私记", tone: .arcaneBrass)
    }

    /// 【业务意图】：同步摘要入编年史时间线（复用 `ChronicleAutoExtractEngine`）。
    public func syncToChronicle() {
        guard let session, let campaign else { return }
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
            container.router.showToast("已同步至战役编年史", tone: .emeraldSuccess)
        } catch {
            container.router.showToast("同步失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    /// 【业务意图】：完成收团全部动作，加盖火漆正式归档本场 Session。
    public func archiveSession() {
        guard let current = session else { return }
        let fromStatus = current.runtimeProfile.runtimeStatus
        var updated = current
        if updated.runtimeProfile.wrapUpArchive.playerHandout == nil {
            updated.runtimeProfile.wrapUpArchive.playerHandout = buildCurrentHandout(session: updated)
        }
        if !updated.runtimeProfile.wrapUpArchive.isGMSecretArchiveSealed {
            updated = SessionRecapAggregatorEngine.sealGMPrivateArchive(for: updated)
        }
        updated = SessionTimingAndSceneEngine.archiveSession(updated)
        performMutation(
            previous: current,
            updated: updated,
            title: "火漆封卷归档「\(current.title)」",
            event: .sessionRuntimeStateChanged(
                sessionId: current.id,
                campaignId: current.campaignId,
                from: fromStatus,
                to: .archived
            )
        )
        container.router.showToast("「\(current.formattedHeadline)」已火漆封卷归档", tone: .emeraldSuccess)
    }

    private func buildCurrentHandout(session: SessionLog) -> SessionPlayerHandout {
        let durationLabel = SessionTimingAndSceneEngine.formattedClock(seconds: digest.totalDurationSeconds, forceHours: false)
        let sceneLines = digest.sceneDurations.map {
            "\($0.sceneTitle)（\($0.mood.displayName) · \(SessionTimingAndSceneEngine.formattedClock(seconds: $0.seconds, forceHours: false))）"
        }
        return SessionPlayerHandout(
            campaignTitle: campaign?.title ?? "织局战役",
            sessionHeadline: session.formattedHeadline,
            playedDateLabel: session.playedAt.formatted(date: .abbreviated, time: .omitted),
            durationLabel: durationLabel,
            inGameDateRange: session.inGameDateRange,
            storySynopsis: handoutSynopsis.trimmingCharacters(in: .whitespacesAndNewlines),
            sceneHighlights: sceneLines,
            npcUpdates: handoutNPCUpdates,
            questProgresses: handoutQuestProgresses,
            nextEpisodeTeaser: handoutTeaser.trimmingCharacters(in: .whitespacesAndNewlines)
        )
    }

    private func performMutation(
        previous: SessionLog,
        updated: SessionLog,
        title: String,
        event: DomainEvent
    ) {
        do {
            let cmd = MutateSessionRuntimeCommand(
                previous: previous,
                updated: updated,
                actionTitle: title,
                categoryLabel: "收团归档",
                repository: container.sessionRepository,
                eventBus: container.eventBus,
                executeEvent: event
            )
            try container.commandHistory.perform(cmd)
        } catch {
            container.router.showToast("保存失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }
}
