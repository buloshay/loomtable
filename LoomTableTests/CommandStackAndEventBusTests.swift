//
//  CommandStackAndEventBusTests.swift
//  LoomTableTests
//
//  【职责说明】：验证 Command 模式撤销/重做栈（含战役级联删除后恢复、HP 微调撤销、示例装载撤销）与 EventBus / SensoryObserver 联动。
//  【设计模式】：命令与观察者集成单元测试。
//  【设计原则】：遵循依赖倒置原则 (DIP) 与单一职责原则 (SRP)。
//

import Foundation
import Testing
@testable import LoomTable

@MainActor
private final class SpySensoryDispatcher: ISensoryFeedbackDispatcher {
    var isHapticsEnabled: Bool = true
    var isSoundEnabled: Bool = true
    var dispatchedCues: [SensoryCue] = []

    func setHapticsEnabled(_ enabled: Bool) { isHapticsEnabled = enabled }
    func setSoundEnabled(_ enabled: Bool) { isSoundEnabled = enabled }
    func dispatch(_ cue: SensoryCue) { dispatchedCues.append(cue) }
}

@Suite("Command 可撤销栈与领域事件总线测试")
@MainActor
struct CommandStackAndEventBusTests {

    @Test("战役创建、修订、级联删除与撤销/重做完整闭环")
    func testCampaignCommandUndoRedoLifecycle() throws {
        let container = AppContainer(environmentMode: .inMemoryTesting, skipOnboardingOverride: true)
        let cid = UUID()
        let initial = Campaign(id: cid, title: "暮光盐沼", subtitle: "第一版梗概")

        // 1. 创建
        try container.commandHistory.perform(
            CreateCampaignCommand(campaign: initial, repository: container.campaignRepository, eventBus: container.eventBus)
        )
        #expect(try container.campaignRepository.fetchCampaign(id: cid)?.title == "暮光盐沼")

        // 2. 更新
        var revised = initial
        revised.title = "暮光盐沼·修订卷"
        revised.phase = .hiatus
        try container.commandHistory.perform(
            UpdateCampaignCommand(previous: initial, updated: revised, repository: container.campaignRepository, eventBus: container.eventBus)
        )
        #expect(try container.campaignRepository.fetchCampaign(id: cid)?.title == "暮光盐沼·修订卷")

        // 附加一条团务日志与一名 NPC 验证删除恢复快照
        let session = SessionLog(campaignId: cid, sessionNumber: 1, title: "探查盐井")
        try container.sessionRepository.saveSession(session)
        let npc = NPC(campaignId: cid, name: "盐井守卫")
        try container.npcRepository.saveNPC(npc)

        // 3. 删除
        try container.commandHistory.perform(container.makeDeleteCampaignCommand(for: revised))
        #expect(try container.campaignRepository.fetchCampaign(id: cid) == nil)
        #expect(try container.sessionRepository.fetchSessions(campaignId: cid).isEmpty)
        #expect(try container.npcRepository.fetchNPCs(campaignId: cid).isEmpty)

        // 4. 撤销删除 -> 战役、团务日志与 NPC 应完整恢复
        try container.commandHistory.undoLast()
        #expect(try container.campaignRepository.fetchCampaign(id: cid)?.title == "暮光盐沼·修订卷")
        #expect(try container.sessionRepository.fetchSessions(campaignId: cid).count == 1)
        #expect(try container.npcRepository.fetchNPCs(campaignId: cid).count == 1)

        // 5. 重做删除 -> 再次移除
        try container.commandHistory.redoLast()
        #expect(try container.campaignRepository.fetchCampaign(id: cid) == nil)
    }

    @Test("角色 HP 调整与删除撤销、示例一键装载撤销均正确回滚")
    func testCharacterAndSampleUndoBehavior() throws {
        let container = AppContainer(environmentMode: .inMemoryTesting, skipOnboardingOverride: true)

        // 一键装载示例 -> 撤销 -> 全库清空
        try container.commandHistory.perform(container.makeLoadSampleCommand())
        #expect(try container.campaignRepository.fetchAllCampaigns().count == 1)
        #expect(try container.characterRepository.fetchAllCharacters().count == 3)

        try container.commandHistory.undoLast()
        #expect(try container.campaignRepository.fetchAllCampaigns().isEmpty)
        #expect(try container.characterRepository.fetchAllCharacters().isEmpty)

        // 角色创建 + HP 调整 + 撤销
        let hero = Character(name: "星轨行者", maxHP: 25, currentHP: 25)
        try container.commandHistory.perform(
            CreateCharacterCommand(character: hero, repository: container.characterRepository, eventBus: container.eventBus)
        )
        let injured = hero.adjustingHP(by: -8)
        try container.commandHistory.perform(
            UpdateCharacterCommand(previous: hero, updated: injured, repository: container.characterRepository, eventBus: container.eventBus)
        )
        #expect(try container.characterRepository.fetchCharacter(id: hero.id)?.currentHP == 17)

        try container.commandHistory.undoLast()
        #expect(try container.characterRepository.fetchCharacter(id: hero.id)?.currentHP == 25)
    }

    @Test("DomainEventBus 订阅分发、取消订阅与 SensoryObserver 映射")
    func testEventBusAndSensoryObserver() {
        let bus = DomainEventBus()
        let spy = SpySensoryDispatcher()
        let observer = SensoryDomainEventObserver(eventBus: bus, dispatcher: spy)
        _ = observer

        var received: [DomainEvent] = []
        let token = bus.subscribe { event in
            received.append(event)
        }

        let cid = UUID()
        bus.publish(.campaignCreated(campaignId: cid, title: "测试"))
        bus.publish(.sampleAtlasLoaded(campaignId: cid, entityCount: 10))
        bus.publish(.commandUndone(summary: "撤销操作"))

        #expect(received.count == 3)
        #expect(spy.dispatchedCues == [.quillStroke, .diceClatter, .arcaneRewind])

        token.cancel()
        bus.publish(.themeModeChanged(mode: .candlelightParchment))
        #expect(received.count == 3)
        #expect(spy.dispatchedCues.last == .brassLatch)
    }
}
