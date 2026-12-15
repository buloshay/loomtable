//
//  ChronicleAutoExtractEngine.swift
//  LoomTable
//
//  【职责说明】：负责从团务日志（SessionLog）与先攻战斗回顾（CombatEncounter）自动幂等摘取编年史大事记，并聚合生成「上次发生了什么」开团回顾快照。
//  【设计模式】：领域服务 + 投影组装器 (Assembler)。
//  【设计原则】：遵循单一职责原则 (SRP) 与幂等性原则。
//

import Foundation

/// 【职责说明】：编年史自动摘录与开团回顾聚合引擎。
/// 【设计模式】：无状态领域服务。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum ChronicleAutoExtractEngine {

    /// 【业务意图】：将单条团务日志转化为编年史大事记草稿（含自动推断游戏内日期与关联实体）。
    public static func makeChronicleEvent(
        from session: SessionLog,
        calendar: CampaignCalendarSystem,
        locations: [Location] = [],
        npcs: [NPC] = []
    ) -> ChronicleEvent {
        let inferredDate = CampaignCalendarEngine.parseApproximateDate(
            from: session.inGameDateRange,
            fallback: calendar.currentDate,
            in: calendar
        )
        let dateLabel = session.inGameDateRange.isEmpty
            ? CampaignCalendarEngine.formatDate(inferredDate, in: calendar)
            : session.inGameDateRange

        var linkedIds = session.featuredLocationIds
        let fullText = "\(session.summary)\n\(session.chronicleNotes)\n\(session.cliffhanger)"
        let mentions = WikiLinkParserAndIndexEngine.parseMentions(in: fullText)
        for m in mentions {
            if let npc = npcs.first(where: { $0.name.caseInsensitiveCompare(m.targetTitle) == .orderedSame }),
               !linkedIds.contains(npc.id) {
                linkedIds.append(npc.id)
            }
            if let loc = locations.first(where: { $0.name.caseInsensitiveCompare(m.targetTitle) == .orderedSame }),
               !linkedIds.contains(loc.id) {
                linkedIds.append(loc.id)
            }
        }

        // 若正文尚无 [[]] 链接且存在关联地点，补充规范引用便于双向链接联动
        var body = session.summary.isEmpty ? session.chronicleNotes : session.summary
        if !session.cliffhanger.isEmpty {
            body += (body.isEmpty ? "" : "\n悬念：") + session.cliffhanger
        }
        let linkedLocationNames = locations
            .filter { session.featuredLocationIds.contains($0.id) }
            .map { "[[\($0.name)]]" }
        if !linkedLocationNames.isEmpty && !body.contains("[[") {
            body += "\n足迹地点：" + linkedLocationNames.joined(separator: "、")
        }

        return ChronicleEvent(
            campaignId: session.campaignId,
            title: session.formattedHeadline,
            summary: body.isEmpty ? "第 \(session.sessionNumber) 幕团务纪要已归档。" : body,
            category: .sessionRecap,
            source: .autoSession,
            inGameDate: inferredDate,
            inGameDateLabel: dateLabel,
            sessionNumber: session.sessionNumber,
            linkedSessionId: session.id,
            linkedEntityIds: linkedIds,
            gmSecretNote: session.gmSecretNotes,
            isPinnedMilestone: session.phase == .sealed,
            isRevealedToPlayers: true,
            tags: Array(Set(session.tags + ["团务同步"]))
        )
    }

    /// 【业务意图】：将已结束或进行中的战斗遭遇转化为编年史大事记草稿（带幂等 `linkedEncounterId`）。
    public static func makeChronicleEvent(
        from encounter: CombatEncounter,
        calendar: CampaignCalendarSystem,
        locations: [Location] = [],
        npcs: [NPC] = []
    ) -> ChronicleEvent {
        let date = calendar.currentDate
        let dateLabel = CampaignCalendarEngine.formatDate(date, in: calendar)
        var linkedIds: [UUID] = []
        var locationToken = ""
        if let locId = encounter.locationId, let loc = locations.first(where: { $0.id == locId }) {
            linkedIds.append(loc.id)
            locationToken = "于 [[\(loc.name)]] "
        }
        let npcIds = encounter.combatants.compactMap(\.linkedNPCId)
        for nid in npcIds where !linkedIds.contains(nid) {
            linkedIds.append(nid)
        }
        let npcLinks = npcs.filter { npcIds.contains($0.id) }.map { "[[\($0.name)]]" }
        let downedCount = encounter.combatants.filter { $0.currentHP == 0 }.count
        let partyCount = encounter.combatants.filter { $0.side == .party }.count
        let enemyCount = encounter.combatants.filter { $0.side == .enemy }.count

        var summary = "冒险小队（\(partyCount) 人）\(locationToken)与 \(enemyCount) 名敌对单位交锋共 \(encounter.currentRound) 轮，\(downedCount) 名单位力竭倒地。"
        if !npcLinks.isEmpty {
            summary += "牵涉人物：" + npcLinks.joined(separator: "、") + "。"
        }
        let recentHighlights = encounter.combatLog.suffix(3).map(\.message).joined(separator: "；")
        if !recentHighlights.isEmpty {
            summary += "\n关键战况：\(recentHighlights)"
        }

        return ChronicleEvent(
            campaignId: encounter.campaignId,
            title: "战局里程碑：\(encounter.title)",
            summary: summary,
            category: .combatMilestone,
            source: .autoCombat,
            inGameDate: date,
            inGameDateLabel: dateLabel,
            linkedSessionId: encounter.syncedSessionId ?? encounter.sessionId,
            linkedEncounterId: encounter.id,
            linkedEntityIds: linkedIds,
            isPinnedMilestone: encounter.phase == .concluded,
            isRevealedToPlayers: true,
            tags: ["战斗战报", encounter.difficultyRating].filter { !$0.isEmpty }
        )
    }

    /// 【业务意图】：扫描指定战役下尚未同步入编年史的 `SessionLog` 与已结战局 `CombatEncounter`，生成增量待导入列表。
    public static func extractMissingEvents(
        campaign: Campaign,
        sessions: [SessionLog],
        encounters: [CombatEncounter],
        existingEvents: [ChronicleEvent],
        locations: [Location],
        npcs: [NPC]
    ) -> [ChronicleEvent] {
        let existingSessionIds = Set(existingEvents.compactMap(\.linkedSessionId))
        let existingEncounterIds = Set(existingEvents.compactMap(\.linkedEncounterId))

        var newlyExtracted: [ChronicleEvent] = []
        for session in sessions.sorted(by: { $0.sessionNumber < $1.sessionNumber }) {
            if !existingSessionIds.contains(session.id) {
                newlyExtracted.append(
                    makeChronicleEvent(from: session, calendar: campaign.calendarSystem, locations: locations, npcs: npcs)
                )
            }
        }
        for enc in encounters where enc.phase == .concluded || !enc.combatLog.isEmpty {
            if !existingEncounterIds.contains(enc.id) {
                newlyExtracted.append(
                    makeChronicleEvent(from: enc, calendar: campaign.calendarSystem, locations: locations, npcs: npcs)
                )
            }
        }
        return newlyExtracted
    }

    /// 【业务意图】：聚合「上次发生了什么」开团回顾快照，供开团前 60 秒朗读与导出。
    public static func buildLastTimeRecap(
        campaign: Campaign,
        sessions: [SessionLog],
        chronicleEvents: [ChronicleEvent],
        quests: [Quest],
        characters: [Character]
    ) -> LastTimeRecapSnapshot {
        let sortedSessions = sessions.sorted { $0.sessionNumber > $1.sessionNumber }
        let latest = sortedSessions.first
        let dateLabel = CampaignCalendarEngine.formatDate(campaign.calendarSystem.currentDate, in: campaign.calendarSystem)
        let moons = CampaignCalendarEngine.moonPhases(on: campaign.calendarSystem.currentDate, in: campaign.calendarSystem)

        let recentEvents = Array(
            chronicleEvents
                .filter(\.isRevealedToPlayers)
                .sorted {
                    if $0.inGameDate != $1.inGameDate { return $0.inGameDate > $1.inGameDate }
                    return $0.createdAt > $1.createdAt
                }
                .prefix(5)
        )

        let urgentQuests = quests
            .filter { $0.status == .active }
            .sorted { $0.priority.rawValue < $1.priority.rawValue }
            .prefix(4)
            .map { "【\($0.priority.displayName)】\($0.title)（进度 \(Int($0.completionProgress * 100))%）" }

        let totalHP = characters.reduce(0) { $0 + $1.currentHP }
        let totalMax = characters.reduce(0) { $0 + $1.maxHP }
        let partyStatus = characters.isEmpty
            ? "尚无冒险者入席"
            : "\(characters.count) 位冒险者在席 · 小队生命 \(totalHP)/\(totalMax)"

        var scriptLines: [String] = []
        scriptLines.append("《\(campaign.title)》开团前情提要")
        scriptLines.append("当前世界时刻：\(dateLabel)")
        if !moons.isEmpty {
            scriptLines.append("天象月相：" + moons.map { "\($0.moonName)·\($0.phaseName)" }.joined(separator: " / "))
        }
        if let latest {
            scriptLines.append("\n上回书（\(latest.formattedHeadline)）：")
            scriptLines.append(latest.summary.isEmpty ? latest.chronicleNotes : latest.summary)
            if !latest.cliffhanger.isEmpty {
                scriptLines.append("悬念定格：\(latest.cliffhanger)")
            }
        } else {
            scriptLines.append("\n尚无上回团务记录，本场即为初启冒险序幕。")
        }
        if !urgentQuests.isEmpty {
            scriptLines.append("\n当前首要追踪目标：")
            for q in urgentQuests {
                scriptLines.append("• \(q)")
            }
        }
        scriptLines.append("\n小队战备状态：\(partyStatus)")

        return LastTimeRecapSnapshot(
            campaignTitle: campaign.title,
            currentInGameDateLabel: dateLabel,
            moonReadings: moons,
            latestSessionHeadline: latest?.formattedHeadline,
            latestSessionSummary: latest?.summary ?? "",
            unresolvedCliffhanger: latest?.cliffhanger ?? "",
            recentChronicleEvents: recentEvents,
            urgentQuestTitles: urgentQuests,
            partyStatusSummary: partyStatus,
            spokenRecapScript: scriptLines.joined(separator: "\n")
        )
    }
}
