//
//  SessionRecapAggregatorEngine.swift
//  LoomTable
//
//  【职责说明】：在收团阶段自动聚合本场掷骰、战斗遭遇、Wiki 实体变更与编年史事件，生成结构化团务纪要、脱敏玩家手卡及 GM 私记封存包。
//  【设计模式】：外观聚合器 (Facade Aggregator) + 生成器模式 (Builder)。
//  【设计原则】：遵循单一职责原则 (SRP) 与安全脱敏红线（玩家手卡绝不泄露 GM 密注）。
//

import Foundation

/// 【职责说明】：收团纪要聚合与玩家手卡生成引擎。
/// 【设计模式】：无状态领域服务。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum SessionRecapAggregatorEngine {

    /// 【业务意图】：汇总指定 Session 期间发生的掷骰、战斗、Wiki 变更与时间线笔记，产出结构化 `SessionRecapDigest`。
    public static func buildRecapDigest(
        session: SessionLog,
        diceRolls: [DiceRoll],
        encounters: [CombatEncounter],
        npcs: [NPC],
        locations: [Location],
        quests: [Quest],
        items: [Item],
        factions: [Faction],
        chronicleEvents: [ChronicleEvent],
        referenceDate: Date = Date()
    ) -> SessionRecapDigest {
        let totalSeconds = SessionTimingAndSceneEngine.elapsedSeconds(for: session, at: referenceDate)
        let pauseCount = max(0, session.runtimeProfile.timingSegments.count - 1)

        // 确定本场时间窗口：优先取 startedAt ~ endedAt，回退至 playedAt 前后 6 小时窗口
        let windowStart = session.runtimeProfile.startedAt ?? session.playedAt.addingTimeInterval(-3600)
        let windowEnd = session.runtimeProfile.endedAt ?? referenceDate

        let matchingRolls = diceRolls.filter { roll in
            if roll.sessionId == session.id { return true }
            return roll.campaignId == session.campaignId &&
                roll.rolledAt >= windowStart &&
                roll.rolledAt <= windowEnd
        }

        let critSuccesses = matchingRolls
            .filter(\.isCriticalSuccess)
            .prefix(5)
            .map { "\($0.rollerName) · \($0.label.isEmpty ? $0.expression : $0.label)（\($0.totalResult)）" }
        let critFailures = matchingRolls
            .filter(\.isCriticalFailure)
            .prefix(5)
            .map { "\($0.rollerName) · \($0.label.isEmpty ? $0.expression : $0.label)（\($0.totalResult)）" }

        let matchingEncounters = encounters.filter { enc in
            if enc.sessionId == session.id { return true }
            if session.runtimeProfile.linkedEncounterIds.contains(enc.id) { return true }
            return enc.campaignId == session.campaignId &&
                enc.updatedAt >= windowStart &&
                enc.updatedAt <= windowEnd
        }
        let encounterSummaries = matchingEncounters.map { enc in
            let state = CombatStateFactory.state(for: enc.phase)
            return "\(enc.title)（\(state.badgeTitle) · 第 \(enc.currentRound) 轮 · \(enc.combatants.count) 参战单位）"
        }

        var wikiChanges: [String] = []
        for npc in npcs where npc.updatedAt >= windowStart && npc.updatedAt <= windowEnd {
            wikiChanges.append("NPC「\(npc.name)」· \(npc.vitalStatus.displayName) / \(npc.disposition.displayName)")
        }
        for loc in locations where (loc.updatedAt >= windowStart && loc.updatedAt <= windowEnd) || session.featuredLocationIds.contains(loc.id) {
            wikiChanges.append("地点「\(loc.name)」· \(loc.scale.displayName)")
        }
        for quest in quests where quest.updatedAt >= windowStart && quest.updatedAt <= windowEnd {
            wikiChanges.append("任务「\(quest.title)」· \(quest.status.displayName)（\(Int(quest.completionProgress * 100))%）")
        }
        for item in items where item.updatedAt >= windowStart && item.updatedAt <= windowEnd {
            wikiChanges.append("物品「\(item.name)」· 持有人 \(item.wikiProfile.holderLabel.isEmpty ? "队内公共" : item.wikiProfile.holderLabel)")
        }
        for fac in factions where fac.updatedAt >= windowStart && fac.updatedAt <= windowEnd {
            wikiChanges.append("派系「\(fac.name)」· 声望 \(fac.reputationScore)")
        }

        let relatedChronicle = chronicleEvents
            .filter { $0.linkedSessionId == session.id || ($0.createdAt >= windowStart && $0.createdAt <= windowEnd) }
            .map(\.title)

        let presentNames = session.runtimeProfile.attendanceRecords
            .filter { $0.status.countsAsActiveAtTable }
            .map(\.displayName)
        let absentNames = session.runtimeProfile.attendanceRecords
            .filter { !$0.status.countsAsActiveAtTable }
            .map(\.displayName)

        let sceneBreakdown = SessionTimingAndSceneEngine.sceneBreakdown(for: session, at: referenceDate)
            .map { (sceneTitle: $0.scene.title, mood: $0.scene.moodTag, seconds: $0.seconds) }

        let publicNotes = session.runtimeProfile.timelineNotes
            .filter { !$0.isGMSecret }
            .map { "[\($0.formattedOffsetClock)] \($0.category.displayName)：\($0.content)" }
        let secretNotes = session.runtimeProfile.timelineNotes
            .filter { $0.isGMSecret }
            .map { "[\($0.formattedOffsetClock)] \($0.content)" }

        return SessionRecapDigest(
            totalDurationSeconds: totalSeconds,
            pauseCount: pauseCount,
            agendaCompletedCount: session.runtimeProfile.agendaCompletionCount,
            agendaTotalCount: session.runtimeProfile.agendaItems.count,
            presentParticipantNames: presentNames,
            absentParticipantNames: absentNames,
            sceneDurations: sceneBreakdown,
            totalDiceRolls: matchingRolls.count,
            criticalSuccessHighlights: critSuccesses,
            criticalFailureHighlights: critFailures,
            encounterSummaries: encounterSummaries,
            touchedWikiSummaries: wikiChanges,
            relatedChronicleTitles: relatedChronicle,
            publicNoteSummaries: publicNotes,
            gmSecretNoteSummaries: secretNotes
        )
    }

    /// 【业务意图】：将聚合结果编排为可直接回写 `SessionLog.chronicleNotes` 的公开结构化战报文本（不含任何 GM 私记）。
    public static func composeMinutesMarkdown(from digest: SessionRecapDigest, session: SessionLog) -> String {
        var sections: [String] = []
        let clock = SessionTimingAndSceneEngine.formattedClock(seconds: digest.totalDurationSeconds)
        sections.append("【本场统计】总耗时 \(clock)（中场暂停 \(digest.pauseCount) 次）· 议程完成 \(digest.agendaCompletedCount)/\(digest.agendaTotalCount)")

        if !digest.presentParticipantNames.isEmpty {
            sections.append("【出席阵容】" + digest.presentParticipantNames.joined(separator: "、"))
        }
        if !digest.sceneDurations.isEmpty {
            let sceneLines = digest.sceneDurations.map { item in
                let scClock = SessionTimingAndSceneEngine.formattedClock(seconds: item.seconds, forceHours: false)
                return "• \(item.sceneTitle)（\(item.mood.displayName) · \(scClock)）"
            }
            sections.append("【幕次推进】\n" + sceneLines.joined(separator: "\n"))
        }
        if !digest.publicNoteSummaries.isEmpty {
            sections.append("【桌面实录】\n" + digest.publicNoteSummaries.joined(separator: "\n"))
        }
        if !digest.encounterSummaries.isEmpty {
            sections.append("【战斗遭遇】\n" + digest.encounterSummaries.map { "• \($0)" }.joined(separator: "\n"))
        }
        if digest.totalDiceRolls > 0 {
            var diceLine = "【掷骰统计】共投掷 \(digest.totalDiceRolls) 次"
            if !digest.criticalSuccessHighlights.isEmpty {
                diceLine += " · 大成功：" + digest.criticalSuccessHighlights.joined(separator: "；")
            }
            if !digest.criticalFailureHighlights.isEmpty {
                diceLine += " · 大失败：" + digest.criticalFailureHighlights.joined(separator: "；")
            }
            sections.append(diceLine)
        }
        if !digest.touchedWikiSummaries.isEmpty {
            sections.append("【设定集脉动】\n" + digest.touchedWikiSummaries.prefix(8).map { "• \($0)" }.joined(separator: "\n"))
        }
        if !session.cliffhanger.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            sections.append("【下集悬念】\(session.cliffhanger)")
        }
        return sections.joined(separator: "\n\n")
    }

    /// 【业务意图】：构建严格脱敏的「玩家手卡」草稿（绝不包含 `gmSecretNotes` 或 `isGMSecret == true` 的笔记与未对玩家公开的 NPC）。
    public static func buildPlayerHandoutDraft(
        campaignTitle: String,
        session: SessionLog,
        digest: SessionRecapDigest,
        npcs: [NPC],
        quests: [Quest],
        now: Date = Date()
    ) -> SessionPlayerHandout {
        let durationLabel = SessionTimingAndSceneEngine.formattedClock(seconds: digest.totalDurationSeconds, forceHours: false)
        let synopsis: String
        if !session.summary.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            synopsis = session.summary
        } else if !digest.publicNoteSummaries.isEmpty {
            synopsis = digest.publicNoteSummaries.prefix(4).joined(separator: "\n")
        } else {
            synopsis = "冒险小队在本幕完成既定探索与关键抉择，局势正向下一阶段推进。"
        }

        let sceneHighlights = digest.sceneDurations.map { item in
            let time = SessionTimingAndSceneEngine.formattedClock(seconds: item.seconds, forceHours: false)
            return "\(item.sceneTitle)（\(item.mood.displayName) · \(time)）"
        }

        // 严格过滤仅 `isRevealedToPlayers == true` 的 NPC，并剥离 secretAgenda
        let npcUpdates = npcs
            .filter { $0.isRevealedToPlayers }
            .prefix(5)
            .map { npc in
                let detail = npc.publicGoals.isEmpty ? npc.appearanceSummary : npc.publicGoals
                return HandoutNPCUpdate(
                    id: npc.id,
                    npcName: npc.name,
                    roleOrTitle: "\(npc.titleOrRole) · \(npc.disposition.displayName)",
                    statusSummary: detail.isEmpty ? "与队伍保持联系中" : detail
                )
            }

        let questProgresses = quests
            .filter { $0.status == .active || $0.status == .completed }
            .prefix(5)
            .map { quest in
                HandoutQuestProgress(
                    id: quest.id,
                    questTitle: quest.title,
                    statusLabel: quest.status.displayName,
                    progressPercent: Int((quest.completionProgress * 100).rounded())
                )
            }

        let teaser: String
        if !session.cliffhanger.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            teaser = session.cliffhanger
        } else if let absenceHook = session.runtimeProfile.unresolvedAbsenceHooks.first {
            teaser = absenceHook
        } else {
            teaser = "迷雾尚未散尽，新的线索已在下一次钟声前悄然浮现。"
        }

        return SessionPlayerHandout(
            campaignTitle: campaignTitle,
            sessionHeadline: session.formattedHeadline,
            playedDateLabel: session.playedAt.formatted(date: .abbreviated, time: .omitted),
            durationLabel: durationLabel,
            inGameDateRange: session.inGameDateRange,
            storySynopsis: synopsis,
            sceneHighlights: sceneHighlights,
            npcUpdates: npcUpdates,
            questProgresses: questProgresses,
            nextEpisodeTeaser: teaser,
            generatedAt: now
        )
    }

    /// 【业务意图】：汇总 GM 私密笔记并加盖火漆封存时间戳，避免误混入公开手卡。
    public static func sealGMPrivateArchive(
        for session: SessionLog,
        at now: Date = Date()
    ) -> SessionLog {
        var updated = session
        let secretLines = updated.runtimeProfile.timelineNotes
            .filter(\.isGMSecret)
            .map { "[\($0.formattedOffsetClock)] \($0.content)" }
        var combinedParts: [String] = []
        let baseSecret = updated.gmSecretNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        if !baseSecret.isEmpty {
            combinedParts.append(baseSecret)
        }
        if !secretLines.isEmpty {
            combinedParts.append("【实录私密速记】\n" + secretLines.joined(separator: "\n"))
        }
        updated.runtimeProfile.wrapUpArchive.archivedPrivateNotesDigest = combinedParts.joined(separator: "\n\n")
        updated.runtimeProfile.wrapUpArchive.isGMSecretArchiveSealed = true
        updated.runtimeProfile.wrapUpArchive.gmSecretSealedAt = now
        updated.updatedAt = now
        return updated
    }
}
