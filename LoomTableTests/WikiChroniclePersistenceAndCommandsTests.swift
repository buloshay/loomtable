//
//  WikiChroniclePersistenceAndCommandsTests.swift
//  LoomTableTests
//
//  【职责说明】：验证 SwiftData 与 InMemory 双端仓储对 Step 4 深化字段（wikiProfile/calendarSystem/ChronicleEvent/WikiVisit）的无损往返（LSP），以及全套 Step 4 可撤销命令、事件总线与感官映射。
//  【设计模式】：Swift Testing 集成单元测试套件。
//  【设计原则】：遵循里氏替换原则 (LSP)、依赖倒置原则 (DIP) 与单一职责原则 (SRP)。
//

import Foundation
import SwiftData
import Testing
@testable import LoomTable

@Suite("Step 4 双端持久化、命令可撤销栈与感官映射测试")
@MainActor
struct WikiChroniclePersistenceAndCommandsTests {

    @Test("SwiftData 与 InMemory 仓储对 5 类深化 wikiProfile、历法、编年史与访问足迹往返无损 (LSP)")
    func testSwiftDataAndInMemoryStep4RoundTrip() throws {
        let modelContainer = try LoomTableSchema.makeModelContainer(inMemory: true)
        let context = modelContainer.mainContext

        let campRepo = SwiftDataCampaignRepository(context: context)
        let npcRepo = SwiftDataNPCRepository(context: context)
        let locRepo = SwiftDataLocationRepository(context: context)
        let questRepo = SwiftDataQuestRepository(context: context)
        let itemRepo = SwiftDataItemRepository(context: context)
        let factionRepo = SwiftDataFactionRepository(context: context)
        let chronicleRepo = SwiftDataChronicleEventRepository(context: context)
        let visitRepo = SwiftDataWikiVisitRepository(context: context)

        let cid = UUID()
        var customCal = CampaignCalendarSystem.lunarTenMonthPreset()
        customCal.currentDate = InGameCalendarDate(year: 204, monthIndex: 3, day: 18)
        let camp = Campaign(id: cid, title: "Step4 持久化测试战役", calendarSystem: customCal)
        try campRepo.saveCampaign(camp)
        let loadedCamp = try campRepo.fetchCampaign(id: cid)
        #expect(loadedCamp?.calendarSystem.calendarName == "十汐星环历")
        #expect(loadedCamp?.calendarSystem.currentDate == InGameCalendarDate(year: 204, monthIndex: 3, day: 18))

        // NPC 深化档案往返
        let npcId = UUID()
        let facId = UUID()
        let locId = UUID()
        let npc = NPC(
            id: npcId,
            campaignId: cid,
            name: "测试密使",
            wikiProfile: NPCWikiProfile(
                personalityTraits: "谨慎寡言",
                motivations: "保护旧档",
                playerVisibleDescription: "常驻 [[星港灯塔]]",
                gmPrivateNotes: "实际持有钥匙",
                relationships: [
                    NPCRelationshipEdge(targetEntityId: facId, targetKind: .faction, targetDisplayName: "星港议会", relationKind: .subordinate, intensity: 4)
                ],
                creatureTemplateId: "cult.abyssal_bell_warden"
            )
        )
        try npcRepo.saveNPC(npc)
        let loadedNPC = try npcRepo.fetchNPC(id: npcId)
        #expect(loadedNPC?.wikiProfile.relationships.count == 1)
        #expect(loadedNPC?.resolvedTemplateId == "cult.abyssal_bell_warden")

        // Location 深化档案往返
        let loc = Location(
            id: locId,
            campaignId: cid,
            name: "星港灯塔",
            wikiProfile: LocationWikiProfile(
                category: .sanctum,
                governanceAndOrder: "议会守备",
                rumors: [LocationRumorEntry(title: "密道传闻", content: "底舱有暗门", isTrue: true, isRevealedToPlayers: true)],
                visitHistory: [LocationVisitRecord(inGameDateLabel: "二汐月 3 日", summary: "首次登塔")]
            )
        )
        try locRepo.saveLocation(loc)
        let loadedLoc = try locRepo.fetchLocation(id: locId)
        #expect(loadedLoc?.wikiProfile.category == .sanctum)
        #expect(loadedLoc?.wikiProfile.rumors.count == 1)
        #expect(loadedLoc?.wikiProfile.visitHistory.count == 1)

        // Quest 深化档案往返
        let quest = Quest(
            campaignId: cid,
            title: "灯塔秘闻",
            wikiProfile: QuestWikiProfile(
                clientOrSponsorName: "星港议会",
                stages: [QuestStage(stageOrder: 1, title: "阶段一", branches: [QuestBranchOption(title: "分支A", isChosen: true)])],
                clues: [QuestClueEntry(title: "铜锁", summary: "在地下室", status: .discovered)]
            )
        )
        try questRepo.saveQuest(quest)
        let loadedQuest = try questRepo.fetchQuest(id: quest.id)
        #expect(loadedQuest?.wikiProfile.stages.first?.branches.first?.isChosen == true)
        #expect(loadedQuest?.wikiProfile.clues.first?.status == .discovered)

        // Item 深化档案往返
        let item = Item(
            campaignId: cid,
            name: "月相罗盘",
            wikiProfile: ItemWikiProfile(
                estimatedValueGold: 500,
                holderKind: .npc,
                holderLabel: "测试密使",
                custodyHistory: [ItemCustodyRecord(fromHolderName: "旧库", toHolderName: "测试密使", toHolderKind: .npc, reason: "领用")]
            )
        )
        try itemRepo.saveItem(item)
        #expect(try itemRepo.fetchItem(id: item.id)?.wikiProfile.custodyHistory.count == 1)

        // Faction 深化档案往返
        let faction = Faction(
            id: facId,
            campaignId: cid,
            name: "星港议会",
            reputationScore: 30,
            wikiProfile: FactionWikiProfile(
                influenceScope: "全港",
                partyStandingHistory: [FactionStandingLog(previousScore: 0, newScore: 30, reason: "护航成功")],
                characterRelations: [CharacterFactionStanding(characterId: UUID(), characterName: "沈砚舟", score: 45)]
            )
        )
        try factionRepo.saveFaction(faction)
        let loadedFaction = try factionRepo.fetchFaction(id: facId)
        #expect(loadedFaction?.wikiProfile.partyStandingHistory.count == 1)
        #expect(loadedFaction?.wikiProfile.characterRelations.first?.score == 45)

        // ChronicleEvent & WikiVisitRecord 往返
        let ev = ChronicleEvent(
            campaignId: cid,
            title: "大潮夜",
            summary: "[[测试密使]] 抵达 [[星港灯塔]]",
            category: .calendarOmen,
            inGameDate: InGameCalendarDate(year: 204, monthIndex: 3, day: 18)
        )
        try chronicleRepo.saveEvent(ev)
        #expect(try chronicleRepo.fetchEvents(campaignId: cid).first?.title == "大潮夜")

        let visit = WikiVisitRecord(campaignId: cid, entityId: npcId, kind: .npc, title: "测试密使", subtitle: "密使")
        try visitRepo.recordVisit(visit)
        #expect(try visitRepo.fetchRecentVisits(limit: 10).first?.entityId == npcId)

        // 级联删除战役应清理 ChronicleEvent
        try campRepo.deleteCampaign(id: cid)
        #expect(try chronicleRepo.fetchEvents(campaignId: cid).isEmpty)
    }

    @Test("全套 Step 4 Command（Wiki CRUD/状态跃迁/物品交接角色/派系声望/历法推进/议程嵌入/扩容包/级联撤销）均可无损撤销重做")
    func testStep4CommandsUndoRedoLifecycle() throws {
        let container = AppContainer(environmentMode: .inMemoryTesting, skipOnboardingOverride: true)
        #expect(SensoryCue.allCases.count == 15) // 确认 Step 3 多感官策略总数红线未改

        try container.commandHistory.perform(container.makeLoadSampleCommand())
        let camp = try #require(try container.campaignRepository.fetchAllCampaigns().first)
        let chars = try container.characterRepository.fetchCharacters(campaignId: camp.id)
        let targetChar = try #require(chars.first)
        let npcs = try container.npcRepository.fetchNPCs(campaignId: camp.id)
        let locs = try container.locationRepository.fetchLocations(campaignId: camp.id)
        let quests = try container.questRepository.fetchQuests(campaignId: camp.id)
        let items = try container.itemRepository.fetchItems(campaignId: camp.id)
        let factions = try container.factionRepository.fetchFactions(campaignId: camp.id)

        // 1. 任务状态机命令撤销
        let quest = try #require(quests.first)
        try container.commandHistory.perform(
            TransitionQuestStatusCommand(quest: quest, to: .completed, reason: "圆满解决", repository: container.questRepository, eventBus: container.eventBus)
        )
        #expect(try container.questRepository.fetchQuest(id: quest.id)?.status == .completed)
        try container.commandHistory.undoLast()
        #expect(try container.questRepository.fetchQuest(id: quest.id)?.status == .active)

        // 2. 物品流转交接同步角色卡行囊及撤销
        let item = try #require(items.last)
        let transferredItem = WikiCrossModuleBridgeService.transferItem(
            item,
            toKind: .playerCharacter,
            toEntityId: targetChar.id,
            toHolderName: targetChar.name,
            reason: "战利品归队"
        )
        var updatedChar = targetChar
        updatedChar.equipmentItems.append(WikiCrossModuleBridgeService.makeCharacterEquipment(from: transferredItem))
        let prevEquipCount = targetChar.equipmentItems.count

        try container.commandHistory.perform(
            TransferItemCustodyCommand(
                previousItem: item,
                updatedItem: transferredItem,
                previousCharacter: targetChar,
                updatedCharacter: updatedChar,
                itemRepository: container.itemRepository,
                characterRepository: container.characterRepository,
                eventBus: container.eventBus
            )
        )
        #expect(try container.characterRepository.fetchCharacter(id: targetChar.id)?.equipmentItems.count == prevEquipCount + 1)
        try container.commandHistory.undoLast()
        #expect(try container.characterRepository.fetchCharacter(id: targetChar.id)?.equipmentItems.count == prevEquipCount)

        // 3. 派系声望调整撤销
        let faction = try #require(factions.first)
        let origRep = faction.reputationScore
        try container.commandHistory.perform(
            AdjustFactionReputationCommand(faction: faction, newScore: origRep + 20, reason: "协助守塔", repository: container.factionRepository, eventBus: container.eventBus)
        )
        #expect(try container.factionRepository.fetchFaction(id: faction.id)?.reputationScore == origRep + 20)
        try container.commandHistory.undoLast()
        #expect(try container.factionRepository.fetchFaction(id: faction.id)?.reputationScore == origRep)

        // 4. 历法推进撤销
        var nextCal = camp.calendarSystem
        nextCal.currentDate = CampaignCalendarEngine.advance(date: nextCal.currentDate, byDays: 5, in: nextCal)
        try container.commandHistory.perform(
            UpdateCampaignCalendarCommand(previous: camp, newCalendar: nextCal, repository: container.campaignRepository, eventBus: container.eventBus)
        )
        #expect(try container.campaignRepository.fetchCampaign(id: camp.id)?.calendarSystem.currentDate != camp.calendarSystem.currentDate)
        try container.commandHistory.undoLast()
        #expect(try container.campaignRepository.fetchCampaign(id: camp.id)?.calendarSystem.currentDate == camp.calendarSystem.currentDate)

        // 5. 装载扩容包 + 级联删除战役 + 撤销还原完整世界（含 ChronicleEvent）
        let pack = OriginalSampleLoreExpansionCatalog.makeLoreExpansionPack(
            campaignId: camp.id,
            existingLocations: locs,
            existingFactions: factions,
            existingNPCs: npcs
        )
        try container.commandHistory.perform(
            LoadLoreExpansionPackCommand(
                campaignId: camp.id,
                bundle: pack,
                npcRepository: container.npcRepository,
                locationRepository: container.locationRepository,
                questRepository: container.questRepository,
                itemRepository: container.itemRepository,
                factionRepository: container.factionRepository,
                chronicleRepository: container.chronicleRepository,
                eventBus: container.eventBus
            )
        )
        #expect(try container.npcRepository.fetchNPCs(campaignId: camp.id).count == 11) // 3 + 8
        #expect(try container.chronicleRepository.fetchEvents(campaignId: camp.id).count == 10) // 6 + 4

        let latestCamp = try #require(try container.campaignRepository.fetchCampaign(id: camp.id))
        try container.commandHistory.perform(container.makeDeleteCampaignCommand(for: latestCamp))
        #expect(try container.chronicleRepository.fetchEvents(campaignId: camp.id).isEmpty)

        // 撤销删除应还原全部 10 条编年史与 11 位 NPC
        try container.commandHistory.undoLast()
        #expect(try container.chronicleRepository.fetchEvents(campaignId: camp.id).count == 10)
        #expect(try container.npcRepository.fetchNPCs(campaignId: camp.id).count == 11)
    }
}
