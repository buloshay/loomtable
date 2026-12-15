//
//  WidgetSnapshotProjectionEngine.swift
//  LoomTable
//
//  【职责说明】：将全库领域实体投影为 WidgetKit 四款小组件快照（`WidgetMatrixSnapshot`）与 ActivityKit 灵动岛动态载荷（`LoomTableSessionActivityAttributes`）。
//  【设计模式】：只读投影器 (Read-Model Projector) + 外观模式 (Facade)。
//  【设计原则】：遵循单一职责原则 (SRP) 与迪米特法则 (LoD)，不产生持久化副作用，全量纯函数便于单元测试。
//

import Foundation

/// 【职责说明】：把战役、团务、角色、任务、编年史、骰录与战斗遭遇投影为桌面生态共享模型的无状态引擎。
/// 【设计模式】：纯函数投影器。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum WidgetSnapshotProjectionEngine {

    /// 【业务意图】：根据当前数据库全量实体与用户固定偏好，生成完整的 `WidgetMatrixSnapshot`。
    public static func buildMatrixSnapshot(
        campaigns: [Campaign],
        sessions: [SessionLog],
        characters: [Character],
        quests: [Quest],
        chronicleEvents: [ChronicleEvent],
        diceRolls: [DiceRoll],
        encounters: [CombatEncounter],
        npcs: [NPC],
        factions: [Faction],
        preferences: WidgetCompanionPreferences,
        previousSnapshot: WidgetMatrixSnapshot? = nil,
        isDarkTheme: Bool = true,
        now: Date = Date()
    ) -> WidgetMatrixSnapshot {
        let targetCampaign = resolveTargetCampaign(campaigns: campaigns, sessions: sessions, preferences: preferences)
        let campaignSessions = targetCampaign.map { camp in
            sessions.filter { $0.campaignId == camp.id }.sorted { $0.sessionNumber > $1.sessionNumber }
        } ?? sessions.sorted { $0.playedAt > $1.playedAt }

        let nextGathering = buildNextGatheringSnapshot(
            campaign: targetCampaign,
            sessions: campaignSessions,
            quests: targetCampaign.map { c in quests.filter { $0.campaignId == c.id } } ?? quests,
            npcs: targetCampaign.map { c in npcs.filter { $0.campaignId == c.id } } ?? npcs,
            factions: targetCampaign.map { c in factions.filter { $0.campaignId == c.id } } ?? factions,
            encounters: targetCampaign.map { c in encounters.filter { $0.campaignId == c.id } } ?? encounters,
            now: now
        )

        let campaignPulse = buildCampaignPulseSnapshot(
            campaign: targetCampaign,
            sessions: campaignSessions,
            quests: targetCampaign.map { c in quests.filter { $0.campaignId == c.id } } ?? quests,
            chronicleEvents: targetCampaign.map { c in chronicleEvents.filter { $0.campaignId == c.id } } ?? chronicleEvents
        )

        let fateDice = buildFateDiceSnapshot(
            campaignId: targetCampaign?.id,
            diceRolls: diceRolls,
            preferences: preferences,
            previousFate: previousSnapshot?.fateDice
        )

        let characterGlance = buildCharacterGlanceSnapshot(
            campaignId: targetCampaign?.id,
            characters: characters,
            preferences: preferences
        )

        return WidgetMatrixSnapshot(
            nextGathering: nextGathering,
            campaignPulse: campaignPulse,
            fateDice: fateDice,
            characterGlance: characterGlance,
            isDarkThemePreferred: preferences.preferDarkWidgetTheme && isDarkTheme,
            updatedAt: now
        )
    }

    /// 【业务意图】：为活跃进行中/暂停中的 Session 构造 ActivityKit 灵动岛静态属性与实时动态载荷。
    public static func buildLiveActivityPayload(
        session: SessionLog,
        campaign: Campaign?,
        activeEncounter: CombatEncounter? = nil,
        now: Date = Date()
    ) -> (attributes: LoomTableSessionActivityAttributes, state: LoomTableSessionActivityAttributes.ContentState) {
        let anchor = SessionTimingAndSceneEngine.activeTimerAnchor(for: session, at: now)
        let activeScene = session.runtimeProfile.activeScene
        let nextAgenda = session.runtimeProfile.agendaItems.first(where: { !$0.isCompleted })?.title
            ?? "全项议程已推进完毕"

        let preferredCombatMode = session.runtimeProfile.preferredLiveActivityModeRaw == LiveActivityDisplayMode.combat.rawValue
        let hasActiveEncounter = activeEncounter != nil && activeEncounter?.phase != .concluded
        let resolvedMode: LiveActivityDisplayMode = (preferredCombatMode && hasActiveEncounter) ? .combat : .session

        let ordered = activeEncounter?.orderedCombatants ?? []
        let activeUnit: CombatantEntry? = {
            guard let enc = activeEncounter, !ordered.isEmpty else { return nil }
            let idx = min(max(0, enc.activeTurnIndex), ordered.count - 1)
            return ordered[idx]
        }()
        let nextUnit: CombatantEntry? = {
            guard let enc = activeEncounter, ordered.count > 1 else { return nil }
            let idx = (min(max(0, enc.activeTurnIndex), ordered.count - 1) + 1) % ordered.count
            return ordered[idx]
        }()

        let deepLink: URL
        if resolvedMode == .combat, let encId = activeEncounter?.id {
            deepLink = LoomTableDeepLink.combatEncounter(encounterId: encId).url
        } else {
            deepLink = LoomTableDeepLink.sessionConsole(sessionId: session.id, campaignId: session.campaignId).url
        }

        let attributes = LoomTableSessionActivityAttributes(
            sessionId: session.id,
            campaignId: session.campaignId,
            campaignTitle: campaign?.title ?? "织局跑团桌台",
            sessionHeadline: session.formattedHeadline,
            accentHex: campaign?.accentHex ?? "#C89B54"
        )

        let turnDeadline: Date? = {
            guard let enc = activeEncounter,
                  enc.phase == .turnActive,
                  enc.turnTimerEnabled,
                  enc.turnTimerLimitSeconds > 0 else { return nil }
            return now.addingTimeInterval(TimeInterval(enc.turnTimerLimitSeconds))
        }()

        let state = LoomTableSessionActivityAttributes.ContentState(
            displayMode: resolvedMode,
            runtimeStatusRaw: session.runtimeProfile.runtimeStatus.rawValue,
            timerAnchorDate: anchor.anchorDate,
            accumulatedSecondsBeforeAnchor: anchor.accumulatedBeforeAnchor,
            isPaused: anchor.isPaused,
            currentSceneTitle: activeScene?.title ?? "自由探索幕",
            currentSceneMoodTitle: activeScene?.moodTag.displayName ?? "进行中",
            presentCount: session.runtimeProfile.presentPCCount,
            totalRosterCount: max(session.runtimeProfile.totalPCCount, session.participatingCharacterIds.count),
            nextAgendaTitle: nextAgenda,
            agendaCompletedCount: session.runtimeProfile.agendaCompletionCount,
            agendaTotalCount: session.runtimeProfile.agendaItems.count,
            encounterId: activeEncounter?.id,
            encounterTitle: activeEncounter?.title ?? "",
            combatRound: activeEncounter?.currentRound ?? 1,
            activeCombatantName: activeUnit?.displayName ?? "",
            activeCombatantSideLabel: activeUnit?.side.displayName ?? "",
            activeCombatantHPText: activeUnit.map { "\($0.currentHP)/\($0.maxHP)" } ?? "",
            nextCombatantName: nextUnit?.displayName ?? "",
            turnTimerEndDate: turnDeadline,
            deepLinkURLString: deepLink.absoluteString
        )

        return (attributes, state)
    }

    // MARK: - 内部投影辅助

    private static func resolveTargetCampaign(
        campaigns: [Campaign],
        sessions: [SessionLog],
        preferences: WidgetCompanionPreferences
    ) -> Campaign? {
        if let pinnedId = preferences.pinnedCampaignId,
           let matched = campaigns.first(where: { $0.id == pinnedId }) {
            return matched
        }
        // 优先选中正有团务进行的战役
        if let liveSession = sessions.first(where: {
            $0.runtimeProfile.runtimeStatus == .running || $0.runtimeProfile.runtimeStatus == .paused
        }), let camp = campaigns.first(where: { $0.id == liveSession.campaignId }) {
            return camp
        }
        return campaigns.first(where: { $0.phase == .active }) ?? campaigns.first
    }

    private static func buildNextGatheringSnapshot(
        campaign: Campaign?,
        sessions: [SessionLog],
        quests: [Quest],
        npcs: [NPC],
        factions: [Faction],
        encounters: [CombatEncounter],
        now: Date
    ) -> NextGatheringSnapshot {
        guard let campaign else {
            return NextGatheringSnapshot()
        }

        // 1. 若有正在开团或暂停的 Session，直接显示其实时开团态
        if let live = sessions.first(where: {
            $0.runtimeProfile.runtimeStatus == .running || $0.runtimeProfile.runtimeStatus == .paused
        }) {
            let secs = SessionTimingAndSceneEngine.elapsedSeconds(for: live, at: now)
            let totalAgenda = live.runtimeProfile.agendaItems.count
            let doneAgenda = live.runtimeProfile.agendaCompletionCount
            let previews = live.runtimeProfile.agendaItems
                .filter { !$0.isCompleted }
                .prefix(3)
                .map(\.title)
            return NextGatheringSnapshot(
                campaignId: campaign.id,
                campaignTitle: campaign.title,
                sessionId: live.id,
                sessionHeadline: live.formattedHeadline,
                scheduledStartAt: live.runtimeProfile.scheduledStartAt,
                isLiveSessionRunning: true,
                liveSessionDurationLabel: SessionTimingAndSceneEngine.formattedClock(seconds: secs, forceHours: false),
                prepCompletedCount: doneAgenda,
                prepTotalCount: totalAgenda,
                agendaPreviews: previews,
                deepLinkURLString: LoomTableDeepLink.sessionConsole(sessionId: live.id, campaignId: campaign.id).url.absoluteString
            )
        }

        // 2. 查找筹备中或带未来团期的 Session
        let upcomingSession = sessions.first(where: { $0.runtimeProfile.runtimeStatus == .preparing || $0.phase == .planned })
            ?? sessions.first
        let checklist = GMPrepChecklistGenerator.generateChecklist(
            campaign: campaign,
            quests: quests,
            npcs: npcs,
            factions: factions,
            sessions: sessions,
            encounters: encounters
        )

        let agendaItems = upcomingSession?.runtimeProfile.agendaItems ?? []
        let totalCount = !agendaItems.isEmpty ? agendaItems.count : checklist.count
        let doneCount = !agendaItems.isEmpty
            ? agendaItems.filter(\.isCompleted).count
            : checklist.filter(\.isChecked).count
        let previews: [String] = !agendaItems.isEmpty
            ? Array(agendaItems.prefix(3).map(\.title))
            : Array(checklist.prefix(3).map(\.title))

        let targetDate = upcomingSession?.runtimeProfile.scheduledStartAt
        let headline = upcomingSession?.formattedHeadline ?? "第 \(sessions.count + 1) 幕 · 待开团"
        let link = upcomingSession.map {
            LoomTableDeepLink.sessionConsole(sessionId: $0.id, campaignId: campaign.id).url
        } ?? LoomTableDeepLink.gmPrepStudio(campaignId: campaign.id).url

        return NextGatheringSnapshot(
            campaignId: campaign.id,
            campaignTitle: campaign.title,
            sessionId: upcomingSession?.id,
            sessionHeadline: headline,
            scheduledStartAt: targetDate,
            isLiveSessionRunning: false,
            liveSessionDurationLabel: "00:00",
            prepCompletedCount: doneCount,
            prepTotalCount: totalCount,
            agendaPreviews: previews,
            deepLinkURLString: link.absoluteString
        )
    }

    private static func buildCampaignPulseSnapshot(
        campaign: Campaign?,
        sessions: [SessionLog],
        quests: [Quest],
        chronicleEvents: [ChronicleEvent]
    ) -> CampaignPulseSnapshot {
        guard let campaign else {
            return CampaignPulseSnapshot()
        }
        let activeQuests = quests.filter { $0.status == .active }
        let topQuest = activeQuests.sorted { priorityRank($0.priority) > priorityRank($1.priority) }.first
        let latestSessionWithHook = sessions.first(where: { !$0.cliffhanger.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty })
        let sortedEvents = chronicleEvents.sorted {
            if $0.inGameDate.year != $1.inGameDate.year { return $0.inGameDate.year > $1.inGameDate.year }
            if $0.inGameDate.monthIndex != $1.inGameDate.monthIndex { return $0.inGameDate.monthIndex > $1.inGameDate.monthIndex }
            return $0.inGameDate.day > $1.inGameDate.day
        }
        let latestEvent = sortedEvents.first
        let moons = CampaignCalendarEngine.moonPhases(on: campaign.calendarSystem.currentDate, in: campaign.calendarSystem)
        let moonSummary = moons.first.map { "\($0.moonName) · \($0.phaseName)" } ?? "星轨平稳"
        let formattedDateLabel = CampaignCalendarEngine.formatDate(campaign.calendarSystem.currentDate, in: campaign.calendarSystem)

        return CampaignPulseSnapshot(
            campaignId: campaign.id,
            campaignTitle: campaign.title,
            inGameDateLabel: formattedDateLabel,
            moonPhaseSummary: moonSummary,
            activeQuestCount: activeQuests.count,
            urgentQuestTitle: topQuest?.title ?? "暂无进行中任务",
            unresolvedCliffhanger: latestSessionWithHook?.cliffhanger ?? "暂无未回收悬念。",
            latestChronicleTitle: latestEvent?.title ?? "编年尚待书写",
            latestChronicleSummary: latestEvent?.summary ?? "在战役编年史记录第一件里程碑大事。",
            deepLinkURLString: LoomTableDeepLink.chronicleTimeline(campaignId: campaign.id).url.absoluteString
        )
    }

    private static func buildFateDiceSnapshot(
        campaignId: UUID?,
        diceRolls: [DiceRoll],
        preferences: WidgetCompanionPreferences,
        previousFate: FateDiceWidgetSnapshot?
    ) -> FateDiceWidgetSnapshot {
        let sortedRolls = diceRolls.sorted { $0.rolledAt > $1.rolledAt }
        let latestOutcome: WidgetFateRollOutcome?
        if let latest = sortedRolls.first,
           previousFate?.latestOutcome == nil || latest.rolledAt >= (previousFate?.latestOutcome?.rolledAt ?? .distantPast) {
            let faces = latest.outcomes.map { "\($0.faceValue)" }.joined(separator: ", ")
            let modText = latest.modifier == 0 ? "" : (latest.modifier > 0 ? " +\(latest.modifier)" : " \(latest.modifier)")
            latestOutcome = WidgetFateRollOutcome(
                label: latest.label.isEmpty ? latest.expression : latest.label,
                expression: latest.expression,
                totalResult: latest.totalResult,
                detailSummary: "[\(faces)]\(modText) = \(latest.totalResult)",
                isCriticalSuccess: latest.isCriticalSuccess,
                isCriticalFailure: latest.isCriticalFailure,
                rolledAt: latest.rolledAt
            )
        } else {
            latestOutcome = previousFate?.latestOutcome
        }

        let recentSummaries = sortedRolls.prefix(4).map { r in
            "\(r.label.isEmpty ? r.expression : r.label) \(r.expression) → \(r.totalResult)"
        }

        let presets = preferences.customFatePresets.isEmpty ? WidgetFateDiePreset.defaultPresets : preferences.customFatePresets
        let selectedIdx = previousFate?.selectedPresetIndex ?? 0
        let activeExpr = presets[selectedIdx % presets.count].expression

        return FateDiceWidgetSnapshot(
            activeCampaignId: campaignId,
            presets: presets,
            selectedPresetIndex: selectedIdx,
            latestOutcome: latestOutcome,
            recentSummaries: recentSummaries.isEmpty ? (previousFate?.recentSummaries ?? []) : recentSummaries,
            deepLinkURLString: LoomTableDeepLink.diceWorkbench(
                expression: activeExpr,
                label: presets[selectedIdx % presets.count].title,
                campaignId: campaignId
            ).url.absoluteString
        )
    }

    private static func buildCharacterGlanceSnapshot(
        campaignId: UUID?,
        characters: [Character],
        preferences: WidgetCompanionPreferences
    ) -> CharacterGlanceSnapshot {
        let picked: Character? = {
            if let pinnedId = preferences.pinnedCharacterId,
               let match = characters.first(where: { $0.id == pinnedId }) {
                return match
            }
            if let campaignId,
               let campChar = characters.first(where: { $0.campaignId == campaignId && !$0.isArchived }) {
                return campChar
            }
            return characters.first(where: { !$0.isArchived }) ?? characters.first
        }()

        guard let character = picked else {
            return CharacterGlanceSnapshot()
        }

        let slotPools = character.spellbook.slotPools.sorted { $0.circle < $1.circle }
        let remainingSlots = slotPools.reduce(0) { $0 + $1.currentSlots }
        let maxSlots = slotPools.reduce(0) { $0 + $1.maxSlots }
        let slotText: String
        if slotPools.isEmpty {
            slotText = character.resourcePools.first.map { "\($0.name) \($0.currentValue)/\($0.maximumValue)" } ?? "无消耗晶槽"
        } else {
            slotText = slotPools.prefix(3).map { "\($0.circle)环 \($0.currentSlots)/\($0.maxSlots)" }.joined(separator: " · ")
        }

        var conditions: [String] = []
        if character.isDowned {
            conditions.append("濒死危急")
        } else if character.isCriticalCondition {
            conditions.append("重伤警戒")
        }
        if let concId = character.spellbook.activeConcentrationSpellId,
           let spell = character.spellbook.knownSpells.first(where: { $0.id == concId }) {
            conditions.append("专注·\(spell.name)")
        } else if character.spellbook.activeConcentrationSpellId != nil {
            conditions.append("法术专注中")
        }
        for trait in character.traits.prefix(2) where conditions.count < 3 {
            conditions.append(trait.title)
        }

        let concSpellName = character.spellbook.activeConcentrationSpellId.flatMap { cid in
            character.spellbook.knownSpells.first(where: { $0.id == cid })?.name
        }

        return CharacterGlanceSnapshot(
            characterId: character.id,
            name: character.name,
            archetypeSubtitle: "\(character.archetypeOrClass) · Lv.\(character.levelOrTier)",
            levelOrTier: character.levelOrTier,
            currentHP: character.currentHP,
            maxHP: character.maxHP,
            temporaryHP: character.temporaryHP,
            armorClass: character.armorOrDefense,
            spellSlotsRemaining: remainingSlots,
            spellSlotsMax: maxSlots,
            spellSlotBreakdownText: slotText,
            activeConditions: conditions,
            concentrationSpellName: concSpellName,
            accentHex: character.accentHex,
            deepLinkURLString: LoomTableDeepLink.characterDetail(characterId: character.id).url.absoluteString
        )
    }

    private static func priorityRank(_ priority: QuestPriority) -> Int {
        switch priority {
        case .urgent: return 4
        case .high: return 3
        case .normal: return 2
        case .low: return 1
        }
    }
}
