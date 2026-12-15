//
//  SwiftDataRepositoriesTests.swift
//  LoomTableTests
//
//  【职责说明】：验证全量 11 个 SwiftData `@Model` 持久化 CRUD、级联规则及原创示例种子包数据完整性。
//  【设计模式】：持久化集成测试（使用内存 SwiftData 容器零磁盘污染）。
//  【设计原则】：遵循里氏替换原则 (LSP) 与单一职责原则 (SRP)。
//

import Foundation
import SwiftData
import Testing
@testable import LoomTable

@Suite("SwiftData 全量仓储与级联持久化测试")
@MainActor
struct SwiftDataRepositoriesTests {

    private func makeTestContainerAndContext() throws -> (ModelContainer, ModelContext) {
        let container = try LoomTableSchema.makeModelContainer(inMemory: true)
        return (container, container.mainContext)
    }

    @Test("Campaign CRUD 与删除级联清理子实体同时保留角色卡")
    func testCampaignCRUDAndCascadeBehavior() throws {
        let (modelContainer, ctx) = try makeTestContainerAndContext()
        _ = modelContainer
        let campaignRepo = SwiftDataCampaignRepository(context: ctx)
        let sessionRepo = SwiftDataSessionLogRepository(context: ctx)
        let charRepo = SwiftDataCharacterRepository(context: ctx)
        let npcRepo = SwiftDataNPCRepository(context: ctx)
        let aggRepo = SwiftDataAtlasAggregateRepository(context: ctx)

        let cid = UUID()
        let campaign = Campaign(id: cid, title: "铁锚海峡秘闻", subtitle: "海雾深处的古老钟声")
        try campaignRepo.saveCampaign(campaign)

        let character = Character(campaignId: cid, name: "海图绘制师·季澜", maxHP: 18, currentHP: 18)
        try charRepo.saveCharacter(character)

        let session = SessionLog(campaignId: cid, sessionNumber: 1, title: "第一幕：港湾来信")
        try sessionRepo.saveSession(session)

        let npc = NPC(campaignId: cid, name: "老船坞长", titleOrRole: "线人")
        try npcRepo.saveNPC(npc)

        let metrics = try aggRepo.campaignMetrics(campaignId: cid)
        #expect(metrics.sessionCount == 1)
        #expect(metrics.characterCount == 1)
        #expect(metrics.npcCount == 1)

        // 执行级联删除战役
        try campaignRepo.deleteCampaign(id: cid)

        #expect(try campaignRepo.fetchCampaign(id: cid) == nil)
        #expect(try sessionRepo.fetchSessions(campaignId: cid).isEmpty)
        #expect(try npcRepo.fetchNPCs(campaignId: cid).isEmpty)
        // 角色遵循 .nullify 规则：保留在角色阁但归属置空
        let preservedChar = try charRepo.fetchCharacter(id: character.id)
        #expect(preservedChar != nil)
        #expect(preservedChar?.campaignId == nil)
    }

    @Test("全量设定集与桌台实体（Location/Quest/Item/Faction/DiceRoll/CombatEncounter）存取无损")
    func testAllRemainingRepositoriesRoundTrip() throws {
        let (modelContainer, ctx) = try makeTestContainerAndContext()
        _ = modelContainer
        let campaignRepo = SwiftDataCampaignRepository(context: ctx)
        let locRepo = SwiftDataLocationRepository(context: ctx)
        let questRepo = SwiftDataQuestRepository(context: ctx)
        let itemRepo = SwiftDataItemRepository(context: ctx)
        let factionRepo = SwiftDataFactionRepository(context: ctx)
        let rollRepo = SwiftDataDiceRollRepository(context: ctx)
        let encounterRepo = SwiftDataCombatEncounterRepository(context: ctx)

        let cid = UUID()
        try campaignRepo.saveCampaign(Campaign(id: cid, title: "全实体检验战役"))

        let loc = Location(campaignId: cid, name: "星陨观测台", scale: .landmark, mapCoordinateX: 0.42, mapCoordinateY: 0.67)
        try locRepo.saveLocation(loc)
        let fetchedLoc = try locRepo.fetchLocation(id: loc.id)
        #expect(fetchedLoc?.mapCoordinateX == 0.42)
        #expect(fetchedLoc?.scale == .landmark)

        let quest = Quest(
            campaignId: cid,
            title: "修复星盘",
            objectives: [QuestObjective(title: "寻找黄铜齿轮", isCompleted: true)]
        )
        try questRepo.saveQuest(quest)
        #expect(try questRepo.fetchQuest(id: quest.id)?.completionProgress == 1.0)

        let item = Item(campaignId: cid, name: "观测者目镜", rarity: .rare, requiresAttunement: true, chargesCurrent: 2, chargesMax: 3)
        try itemRepo.saveItem(item)
        #expect(try itemRepo.fetchItem(id: item.id)?.chargesMax == 3)

        let faction = Faction(campaignId: cid, name: "钟匠盟", reputationScore: 45)
        try factionRepo.saveFaction(faction)
        #expect(try factionRepo.fetchFaction(id: faction.id)?.reputationLabel == "友好合作")

        let roll = DiceRoll(
            campaignId: cid,
            rollerName: "沈砚舟",
            expression: "1d20+4",
            outcomes: [DieOutcome(dieKind: .d20, faceValue: 20)],
            modifier: 4,
            totalResult: 24,
            isCriticalSuccess: true
        )
        try rollRepo.saveDiceRoll(roll)
        #expect(try rollRepo.fetchDiceRolls(campaignId: cid, limit: 10).first?.isCriticalSuccess == true)

        let eid = UUID()
        let encounter = CombatEncounter(
            id: eid,
            campaignId: cid,
            title: "钟楼遭遇战",
            combatants: [
                CombatantEntry(encounterId: eid, displayName: "守卫甲", initiativeScore: 14, currentHP: 20, maxHP: 20),
                CombatantEntry(encounterId: eid, displayName: "海雾灵", initiativeScore: 18, currentHP: 30, maxHP: 30)
            ]
        )
        try encounterRepo.saveEncounter(encounter)
        let fetchedEncounter = try encounterRepo.fetchEncounter(id: eid)
        #expect(fetchedEncounter?.combatants.count == 2)
        #expect(fetchedEncounter?.orderedCombatants.first?.displayName == "海雾灵")
    }

    @Test("原创示例包装载后全关联完整且无断链")
    func testOriginalSampleBundleIntegrity() throws {
        let container = AppContainer(environmentMode: .inMemoryTesting, skipOnboardingOverride: true)
        try container.commandHistory.perform(container.makeLoadSampleCommand())

        let campaigns = try container.campaignRepository.fetchAllCampaigns()
        #expect(campaigns.count == 1)
        let sampleCampaign = try #require(campaigns.first)
        #expect(sampleCampaign.title == "雾港星钟 · 潮汐密约")
        #expect(sampleCampaign.isSample)

        let metrics = try container.aggregateRepository.campaignMetrics(campaignId: sampleCampaign.id)
        #expect(metrics.characterCount == 3)
        #expect(metrics.npcCount == 3)
        #expect(metrics.locationCount == 2)
        #expect(metrics.questCount == 2)
        #expect(metrics.itemCount == 2)
        #expect(metrics.factionCount == 2)
        #expect(metrics.sessionCount == 2)
        #expect(metrics.diceRollCount == 2)
        #expect(metrics.encounterCount == 1)
    }
}
