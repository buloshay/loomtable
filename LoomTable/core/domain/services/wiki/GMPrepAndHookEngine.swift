//
//  GMPrepAndHookEngine.swift
//  LoomTable
//
//  【职责说明】：提供 GM 备团三大实战引擎：自动备团清单生成器、挂钩既有实体随机剧情钩子生成器、以及条目一键插入团务日志议程服务。
//  【设计模式】：领域服务 + 生成器模式。
//  【设计原则】：遵循单一职责原则 (SRP) 与迪米特法则 (LoD)。
//

import Foundation

/// 【职责说明】：根据当前战役活跃任务、未解悬念、未来历法异象、待战遭遇与关键人物生成分级 GM 备团清单。
/// 【设计模式】：无状态领域服务。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum GMPrepChecklistGenerator {

    /// 【业务意图】：汇总当前战役备团最需要关注的核心要点并按紧急度降序排列。
    public static func generateChecklist(
        campaign: Campaign,
        quests: [Quest],
        npcs: [NPC],
        factions: [Faction],
        sessions: [SessionLog],
        encounters: [CombatEncounter]
    ) -> [GMPrepChecklistItem] {
        var items: [GMPrepChecklistItem] = []

        // 1. 最新一幕团务悬念未回收
        let latestSession = sessions.sorted { $0.sessionNumber > $1.sessionNumber }.first
        if let latest = latestSession, !latest.cliffhanger.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            items.append(GMPrepChecklistItem(
                category: .unresolvedCliffhanger,
                priority: .critical,
                title: "承接第 \(latest.sessionNumber) 幕悬念",
                rationale: latest.cliffhanger,
                suggestedAction: "在开场前 5 分钟准备该悬念的直接回应场景与首个检定 DC。"
            ))
        }

        // 2. 未来 14 天历法节日与满月异象
        let upcoming = CampaignCalendarEngine.upcomingFestivals(
            from: campaign.calendarSystem.currentDate,
            withinDays: 14,
            in: campaign.calendarSystem
        )
        for notice in upcoming.prefix(2) {
            let whenText = notice.daysUntil == 0 ? "就在今日" : "\(notice.daysUntil) 天后"
            items.append(GMPrepChecklistItem(
                category: .upcomingCalendarOmen,
                priority: notice.festival.isMajorOmen ? .critical : .high,
                title: "临近节庆：\(notice.festival.name)（\(whenText)）",
                rationale: notice.festival.description,
                suggestedAction: "准备街景氛围描写、节庆限定传闻或特殊潮汐/星象效果。"
            ))
        }
        let moons = CampaignCalendarEngine.moonPhases(on: campaign.calendarSystem.currentDate, in: campaign.calendarSystem)
        for moon in moons where moon.isFullMoon || moon.isNewMoon {
            items.append(GMPrepChecklistItem(
                category: .upcomingCalendarOmen,
                priority: .high,
                title: "天象异动：\(moon.moonName)正值\(moon.phaseName)",
                rationale: "照度 \(Int(moon.illumination * 100))%，适合触发潮汐、秘仪或夜间潜行修正。",
                suggestedAction: "检视与月相/潮汐相关的地点机关与怪物习性。"
            ))
        }

        // 3. 进行中与十万火急任务 + 未解线索
        for quest in quests where quest.status == .active {
            let prio: GMPrepItemPriority = (quest.priority == .urgent || quest.priority == .high) ? .critical : .high
            let remainingObjs = quest.objectives.filter { !$0.isCompleted }.count
            items.append(GMPrepChecklistItem(
                category: .activeQuest,
                priority: prio,
                title: "推进主/支线：\(quest.title)",
                rationale: "剩余 \(remainingObjs) 项待办目标，当前进度 \(Int(quest.completionProgress * 100))%。",
                suggestedAction: quest.gmTwistNotes.isEmpty ? "确认下个场景可投放的线索与推进契机。" : "留意伏笔：\(quest.gmTwistNotes)",
                linkedEntityId: quest.id,
                linkedWikiKind: .quest
            ))

            let hiddenClues = quest.wikiProfile.clues.filter { $0.status == .hidden || $0.status == .rumored }
            if let nextClue = hiddenClues.first {
                items.append(GMPrepChecklistItem(
                    category: .unrevealedClue,
                    priority: .high,
                    title: "投放线索：\(nextClue.title)",
                    rationale: "隶属《\(quest.title)》（当前状态：\(nextClue.status.displayName)）。",
                    suggestedAction: nextClue.sourceEntityName.isEmpty
                        ? "安排玩家通过调查检定发现该物证。"
                        : "引导玩家前往/接触「\(nextClue.sourceEntityName)」获取线索。",
                    linkedEntityId: quest.id,
                    linkedWikiKind: .quest
                ))
            }
        }

        // 4. 待开战先攻遭遇
        for enc in encounters where enc.phase == .idle || enc.phase == .initiativeRolling {
            items.append(GMPrepChecklistItem(
                category: .pendingEncounter,
                priority: .critical,
                title: "备战遭遇：\(enc.title)",
                rationale: "已布阵 \(enc.combatants.count) 个参战单位，\(enc.environmentNotes.isEmpty ? "待补充环境交互" : enc.environmentNotes)。",
                suggestedAction: "开团前核对敌方动作条、先攻加值与脱敏隐藏单位。"
            ))
        }

        // 5. 失踪或敌对关键 NPC
        for npc in npcs where npc.vitalStatus == .missing || npc.disposition == .hostile {
            items.append(GMPrepChecklistItem(
                category: .npcSpotlight,
                priority: .normal,
                title: "人物动向：\(npc.name)（\(npc.vitalStatus.displayName) · \(npc.disposition.displayName)）",
                rationale: npc.secretAgenda.isEmpty ? npc.publicGoals : npc.secretAgenda,
                suggestedAction: "准备该人物本幕的幕后行动或现身契机。",
                linkedEntityId: npc.id,
                linkedWikiKind: .npc
            ))
        }

        // 6. 低声望或强影响力派系摩擦
        for faction in factions where faction.reputationScore <= -20 || faction.influenceTier >= 7 {
            items.append(GMPrepChecklistItem(
                category: .factionTension,
                priority: faction.reputationScore <= -40 ? .high : .normal,
                title: "势力动向：\(faction.name)（\(faction.reputationLabel)）",
                rationale: faction.hiddenAgenda.isEmpty ? faction.publicAgenda : faction.hiddenAgenda,
                suggestedAction: "决定该派系在本幕中对小队施加助力还是阻挠。",
                linkedEntityId: faction.id,
                linkedWikiKind: .faction
            ))
        }

        return items.sorted { lhs, rhs in
            if lhs.priority != rhs.priority { return lhs.priority > rhs.priority }
            return lhs.title < rhs.title
        }
    }
}

/// 【职责说明】：原创剧情钩子随机生成器，可动态挂载当前战役中真实存在的 NPC、地点与派系并生成带 `[[双向链接]]` 的剧本摘要。
/// 【设计模式】：策略与原型生成器。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum OriginalHookGenerator {

    /// 【业务意图】：生成一条原创且紧贴当前战役世界观的剧情钩子。
    public static func generateHook<R: RandomNumberGenerator>(
        npcs: [NPC],
        locations: [Location],
        factions: [Faction],
        using rng: inout R
    ) -> GeneratedStoryHook {
        let catalyst = OriginalHookTableCatalog.catalysts.randomElement(using: &rng)
            ?? "一封盖着残破火漆的密信悄然出现在桌案上"
        let complication = OriginalHookTableCatalog.complications.randomElement(using: &rng)
            ?? "但留给冒险小队的行动时间所剩无几"
        let twist = OriginalHookTableCatalog.gmTwists.randomElement(using: &rng)
            ?? "看似偶然的委托背后藏着多年前的旧日誓约"
        let backdrop = OriginalHookTableCatalog.sceneBackdrops.randomElement(using: &rng)
            ?? "薄雾笼罩的旧石板广场"

        let pickedNPC = npcs.randomElement(using: &rng)
        let pickedLoc = locations.randomElement(using: &rng)
        let pickedFaction = factions.randomElement(using: &rng)

        var linkFragments: [String] = []
        if let loc = pickedLoc { linkFragments.append("位于 [[\(loc.name)]]") }
        if let npc = pickedNPC { linkFragments.append("牵涉人物 [[\(npc.name)]]") }
        if let fac = pickedFaction { linkFragments.append("惊动势力 [[\(fac.name)]]") }

        let anchorLine = linkFragments.isEmpty
            ? "可作为任意城镇或荒野支线切入。"
            : "世界观锚点：" + linkFragments.joined(separator: "，") + "。"

        let titlePrefix = pickedLoc?.name ?? pickedFaction?.name ?? "突如其来的密令"
        let title = "\(titlePrefix) · 突发钩子"

        let formatted = """
        【开场情境】\(backdrop)：\(catalyst)，\(complication)。
        \(anchorLine)
        【GM 暗线反转】\(twist)
        """

        return GeneratedStoryHook(
            title: title,
            catalyst: catalyst,
            complication: complication,
            gmSecretTwist: twist,
            sceneBackdrop: backdrop,
            linkedNPCId: pickedNPC?.id,
            linkedLocationId: pickedLoc?.id,
            linkedFactionId: pickedFaction?.id,
            formattedSummaryWithLinks: formatted
        )
    }

    /// 【业务意图】：将生成的剧情钩子直接转化为可立卷的 `Quest` 草稿实体。
    public static func makeQuestDraft(from hook: GeneratedStoryHook, campaignId: UUID) -> Quest {
        Quest(
            campaignId: campaignId,
            title: hook.title,
            category: .investigation,
            status: .rumored,
            priority: .normal,
            giverNPCId: hook.linkedNPCId,
            primaryLocationId: hook.linkedLocationId,
            summary: "\(hook.catalyst)，\(hook.complication)。",
            objectives: [
                QuestObjective(title: "核查钩子源头并确认各方真实立场", isCompleted: false),
                QuestObjective(title: "应对时限或第三方竞争者的干预", isCompleted: false)
            ],
            gmTwistNotes: hook.gmSecretTwist,
            tags: ["随机钩子", "待展开"],
            wikiProfile: QuestWikiProfile(
                clientFactionId: hook.linkedFactionId,
                stages: [
                    QuestStage(
                        stageOrder: 1,
                        title: "接触线索与核实情报",
                        detail: hook.formattedSummaryWithLinks,
                        completionCondition: "与关键联系人碰面或查明现场真相"
                    )
                ],
                relatedNPCIds: hook.linkedNPCId.map { [$0] } ?? [],
                relatedLocationIds: hook.linkedLocationId.map { [$0] } ?? []
            )
        )
    }
}

/// 【职责说明】：将 Wiki 条目或备团清单格式化并追加进团务日志（SessionLog）筹划议程的辅助服务。
/// 【设计模式】：无状态领域服务。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum SessionAgendaInsertionService {

    /// 生成插入到 `SessionLog` 中的规范化 Markdown/Wiki 链接段落。
    public static func formatAgendaBlock(for ref: WikiEntityRef, note: String = "") -> String {
        let header = "• [议程 · \(ref.kind.shortLabel)] \(ref.wikiLinkToken)"
        let sub = ref.subtitle.isEmpty ? "" : "（\(ref.subtitle)）"
        let tail = note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "" : "\n  备忘：\(note)"
        return "\(header)\(sub)\(tail)"
    }

    /// 将议程块写入既有 `SessionLog`（如为地点会自动同步到 `featuredLocationIds`）。
    public static func appendAgenda(
        block: String,
        linkedLocationId: UUID? = nil,
        to session: SessionLog
    ) -> SessionLog {
        var updated = session
        let prefix = updated.chronicleNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "" : "\n\n"
        updated.chronicleNotes += prefix + block
        if let locId = linkedLocationId, !updated.featuredLocationIds.contains(locId) {
            updated.featuredLocationIds.append(locId)
        }
        updated.updatedAt = Date()
        return updated
    }
}
