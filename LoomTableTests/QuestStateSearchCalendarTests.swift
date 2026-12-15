//
//  QuestStateSearchCalendarTests.swift
//  LoomTableTests
//
//  【职责说明】：验证任务状态机合法与非法跃迁、自定义历法跨年双向换算与月相节日、全站检索相关性排序与分面过滤、GM 备团及跨模块桥接引擎。
//  【设计模式】：Swift Testing 单元测试套件。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import Foundation
import Testing
@testable import LoomTable

@Suite("任务状态机、自定义历法、全站检索与跨模块桥接测试")
struct QuestStateSearchCalendarTests {

    // MARK: - 1. 任务状态机

    @Test("QuestLifecycleStateMachine 强制约束合法跃迁并记录流转审计日志")
    func testQuestLifecycleStateMachineTransitions() throws {
        let q = Quest(
            campaignId: UUID(),
            title: "密室解谜",
            status: .rumored,
            objectives: [QuestObjective(title: "找钥匙", isCompleted: false)]
        )

        // 非法跃迁：风闻提案不能直接跳过追踪态跳到已完成
        #expect(throws: DomainValidationError.self) {
            try QuestLifecycleStateFactory.transition(q, to: .completed)
        }

        // 合法跃迁：rumored -> active -> blocked -> active -> completed
        let activeQ = try QuestLifecycleStateFactory.transition(q, to: .active, reason: "小队接取调查", sessionNumber: 1)
        #expect(activeQ.status == .active)
        #expect(activeQ.sessionStartedNumber == 1)

        let blockedQ = try QuestLifecycleStateFactory.transition(activeQ, to: .blocked, reason: "缺乏共鸣音叉", sessionNumber: 2)
        #expect(blockedQ.status == .blocked)

        let resumedQ = try QuestLifecycleStateFactory.transition(blockedQ, to: .active, reason: "获得音叉", sessionNumber: 3)
        let doneQ = try QuestLifecycleStateFactory.transition(resumedQ, to: .completed, reason: "开启秘门", sessionNumber: 4)
        #expect(doneQ.status == .completed)
        #expect(doneQ.sessionResolvedNumber == 4)
        #expect(doneQ.wikiProfile.transitionHistory.count == 4)

        // 终态不能直接跳至失败，但允许重开为 active
        #expect(throws: DomainValidationError.self) {
            try QuestLifecycleStateFactory.transition(doneQ, to: .failed)
        }
        let reopened = try QuestLifecycleStateFactory.transition(doneQ, to: .active, reason: "发现后续变故")
        #expect(reopened.status == .active)
    }

    // MARK: - 2. 自定义历法换算与月相节日

    @Test("CampaignCalendarEngine 对多历法体系满足绝对天数双向可逆换算、跨年推进与月相节日精确计算")
    func testCustomCalendarBidirectionalConversionAndMoons() {
        let calendars = [
            CampaignCalendarSystem.starClockHarborPreset(),
            CampaignCalendarSystem.standardTwelveMonthPreset(),
            CampaignCalendarSystem.lunarTenMonthPreset()
        ]

        for cal in calendars {
            // 跨多年（含第 1 年初、年中、跨年边界及负数天）双向可逆测试
            for abs in [-400, -1, 0, 1, 29, 30, 359, 360, 365, 730, 152412] {
                let d = CampaignCalendarEngine.date(fromAbsoluteDay: abs, in: cal)
                let back = CampaignCalendarEngine.absoluteDay(for: d, in: cal)
                #expect(back == abs)
            }
        }

        // 雾港星钟历特定日期、双月月相与节日验证
        let harborCal = CampaignCalendarSystem.starClockHarborPreset()
        let tideDay = InGameCalendarDate(year: 418, monthIndex: 9, day: 14) // 霜降月 14 日
        let festivals = CampaignCalendarEngine.festivals(on: tideDay, in: harborCal)
        #expect(festivals.contains { $0.name == "霜降朔潮夜" })

        let nextDay = CampaignCalendarEngine.advance(date: tideDay, byDays: 17, in: harborCal)
        #expect(nextDay == InGameCalendarDate(year: 418, monthIndex: 10, day: 1)) // 跨入浓雾月 1 日

        let diff = CampaignCalendarEngine.daysBetween(tideDay, and: nextDay, in: harborCal)
        #expect(diff == 17)

        let moons = CampaignCalendarEngine.moonPhases(on: tideDay, in: harborCal)
        #expect(moons.count == 2)
        for m in moons {
            #expect(m.illumination >= 0.0 && m.illumination <= 1.0)
            #expect(!m.phaseName.isEmpty)
        }

        // 中文日期文本解析
        let parsed = CampaignCalendarEngine.parseApproximateDate(
            from: "星钟历 419 年 · 浓雾月 22 日",
            fallback: tideDay,
            in: harborCal
        )
        #expect(parsed == InGameCalendarDate(year: 419, monthIndex: 10, day: 22))
    }

    // MARK: - 3. 全站检索相关性与分面过滤

    @Test("AtlasGlobalSearchEngine 按标题精确>前缀>正文权重排序，并遵守 GM 密注脱敏与分面过滤")
    func testGlobalSearchRelevanceAndFacets() {
        let bundle = OriginalSampleAtlasFactory.makeSampleBundle()
        let cid = bundle.campaign.id

        let extraNPC = NPC(
            campaignId: cid,
            name: "星钟守门人",
            titleOrRole: "塔楼看守",
            secretAgenda: "藏有绝密密码：琥珀密匙"
        )
        let extraQuest = Quest(
            campaignId: cid,
            title: "星钟",
            summary: "精确匹配标题测试"
        )
        let corpus = AtlasSearchCorpus(
            campaigns: [bundle.campaign],
            npcs: bundle.npcs + [extraNPC],
            locations: bundle.locations,
            quests: bundle.quests + [extraQuest],
            items: bundle.items,
            factions: bundle.factions,
            sessions: bundle.sessions,
            encounters: [bundle.encounter],
            chronicleEvents: bundle.chronicleEvents
        )

        // 1. 相关性排序：标题精确 "星钟" 应排在标题前缀 "星钟守门人" 之前，前缀排在仅包含词 "倒转七格的星钟之谜" 之前
        let hits = AtlasGlobalSearchEngine.search(
            corpus: corpus,
            filter: AtlasSearchFilter(query: "星钟")
        )
        #expect(hits.count >= 3)
        #expect(hits[0].title == "星钟")
        #expect(hits[1].title == "星钟守门人")

        // 2. GM 密注脱敏控制
        let secretHitsVisible = AtlasGlobalSearchEngine.search(
            corpus: corpus,
            filter: AtlasSearchFilter(query: "琥珀密匙", includeGMSecrets: true)
        )
        #expect(secretHitsVisible.count == 1)

        let secretHitsMasked = AtlasGlobalSearchEngine.search(
            corpus: corpus,
            filter: AtlasSearchFilter(query: "琥珀密匙", includeGMSecrets: false)
        )
        #expect(secretHitsMasked.isEmpty)

        // 3. 分面过滤：仅看编年史与团务日志
        let chronicleOnly = AtlasGlobalSearchEngine.search(
            corpus: corpus,
            filter: AtlasSearchFilter(query: "雾港", allowedKinds: [.chronicleEvent, .sessionLog])
        )
        #expect(!chronicleOnly.isEmpty)
        #expect(chronicleOnly.allSatisfy { $0.kind == .chronicleEvent || $0.kind == .sessionLog })
    }

    // MARK: - 4. GM 备团、剧情钩子与跨模块桥接

    @Test("GMPrepChecklistGenerator、OriginalHookGenerator、ChronicleAutoExtract 与生物模板/遭遇/物品桥接正确运转")
    func testGMPrepHooksAndCrossModuleBridge() throws {
        let bundle = OriginalSampleAtlasFactory.makeSampleBundle()

        // 1. GM 备团清单应能识别上回悬念、进行中紧急任务、临近节庆与失踪关键 NPC
        let checklist = GMPrepChecklistGenerator.generateChecklist(
            campaign: bundle.campaign,
            quests: bundle.quests,
            npcs: bundle.npcs,
            factions: bundle.factions,
            sessions: bundle.sessions,
            encounters: [bundle.encounter]
        )
        #expect(checklist.contains { $0.category == .unresolvedCliffhanger })
        #expect(checklist.contains { $0.category == .activeQuest })
        #expect(checklist.contains { $0.category == .npcSpotlight })

        // 2. 原创钩子随机器生成可立卷的任务草案
        var rng = SystemRandomNumberGenerator()
        let hook = OriginalHookGenerator.generateHook(
            npcs: bundle.npcs,
            locations: bundle.locations,
            factions: bundle.factions,
            using: &rng
        )
        #expect(!hook.formattedSummaryWithLinks.isEmpty)
        let questDraft = OriginalHookGenerator.makeQuestDraft(from: hook, campaignId: bundle.campaign.id)
        #expect(questDraft.status == .rumored)
        #expect(!questDraft.wikiProfile.stages.isEmpty)

        // 3. 生物模板 -> NPC 字段迁移与遭遇同步
        let tpl = try #require(BestiaryCatalog.find(id: "mob.syndicate_captain"))
        let rawNPC = tpl.makeCampaignNPC(campaignId: bundle.campaign.id)
        #expect(rawNPC.resolvedTemplateId == tpl.id)
        let migrated = WikiCrossModuleBridgeService.migrateTemplateFieldsIfNeeded(for: rawNPC)
        #expect(migrated.wikiProfile.creatureTemplateId == tpl.id)
        #expect(!migrated.wikiProfile.playerVisibleDescription.isEmpty)

        // 遭遇参战单位自动建档 + 0 HP 阵亡回写
        let encId = UUID()
        var enemyUnit = tpl.makeCombatant(encounterId: encId)
        enemyUnit.currentHP = 0
        let enc = CombatEncounter(id: encId, campaignId: bundle.campaign.id, title: "码头清剿战", combatants: [enemyUnit], phase: .concluded)
        let syncReport = WikiCrossModuleBridgeService.syncEncounterCombatantsToNPCs(encounter: enc, existingNPCs: bundle.npcs)
        #expect(syncReport.createdNPCs.count == 1)
        #expect(syncReport.createdNPCs.first?.vitalStatus == .deceased)
        #expect(syncReport.updatedEncounter.combatants.first?.linkedNPCId == syncReport.createdNPCs.first?.id)

        // 4. 编年史自动摘取幂等去重
        let missingFirst = ChronicleAutoExtractEngine.extractMissingEvents(
            campaign: bundle.campaign,
            sessions: bundle.sessions,
            encounters: [enc],
            existingEvents: bundle.chronicleEvents,
            locations: bundle.locations,
            npcs: bundle.npcs
        )
        // 示例两条 session 已包含在 bundle.chronicleEvents 中，仅新结束的遭遇应被摘取
        #expect(missingFirst.count == 1)
        #expect(missingFirst.first?.linkedEncounterId == enc.id)

        // 5. 物品交接转角色装备
        let relic = bundle.items[0]
        let transferred = WikiCrossModuleBridgeService.transferItem(
            relic,
            toKind: .playerCharacter,
            toEntityId: bundle.characters[1].id,
            toHolderName: bundle.characters[1].name,
            reason: "战前移交防御"
        )
        #expect(transferred.ownerCharacterId == bundle.characters[1].id)
        #expect(transferred.wikiProfile.custodyHistory.count == relic.wikiProfile.custodyHistory.count + 1)
        let charEquip = WikiCrossModuleBridgeService.makeCharacterEquipment(from: transferred)
        #expect(charEquip.name == relic.name)
    }
}
