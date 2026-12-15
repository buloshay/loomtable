//
//  WidgetSnapshotsAndLiveActivityTests.swift
//  LoomTableTests
//
//  【职责说明】：验证四款小组件快照投影、App Group 共享原子存储、深链编解码往返、桌面掷骰队列落库与 Live Activity 灵动岛双视图/过期回收生命周期。
//  【设计模式】：单元测试套件。
//  【设计原则】：遵循单一职责原则 (SRP) 与里氏替换原则 (LSP)，全部隔离内存/临时目录，不依赖宿主真机。
//

import Foundation
import Testing
@testable import LoomTable

@Suite("WidgetKit 快照矩阵、深链契约与 Live Activity 生命周期测试")
@MainActor
struct WidgetSnapshotsAndLiveActivityTests {

    @Test("LoomTableDeepLink 全部 9 类路由双向序列化无损")
    func testDeepLinkRoundTripAllRoutes() {
        let campId = UUID()
        let sessId = UUID()
        let encId = UUID()
        let charId = UUID()

        let routes: [LoomTableDeepLink] = [
            .sessionConsole(sessionId: sessId, campaignId: campId),
            .sessionDetail(sessionId: sessId, campaignId: campId),
            .sessionWrapUp(sessionId: sessId, campaignId: campId),
            .campaignDetail(campaignId: campId),
            .gmPrepStudio(campaignId: campId),
            .chronicleTimeline(campaignId: campId),
            .diceWorkbench(expression: "2d20kh1+4", label: "优势感知", campaignId: campId),
            .combatEncounter(encounterId: encId),
            .characterDetail(characterId: charId)
        ]

        for route in routes {
            let url = route.url
            let decoded = LoomTableDeepLink(url: url)
            #expect(decoded == route)
        }
        #expect(LoomTableDeepLink(url: URL(string: "https://example.com")!) == nil)
    }

    @Test("WidgetSnapshotProjectionEngine 准确投影四款小组件全维度数据")
    func testWidgetMatrixProjection() {
        let now = Date(timeIntervalSince1970: 1_700_040_000)
        let cid = UUID()
        let charId = UUID()
        let camp = Campaign(id: cid, title: "雾港星钟", phase: .active)
        let session = SessionLog(
            campaignId: cid,
            sessionNumber: 4,
            title: "钟楼深层",
            cliffhanger: "石门后传出金属水声。",
            runtimeProfile: SessionRuntimeProfile(
                runtimeStatus: .preparing,
                scheduledStartAt: now.addingTimeInterval(2 * 86400),
                agendaItems: [
                    SessionAgendaItem(title: "核实黑曜石暗门", isCompleted: true),
                    SessionAgendaItem(title: "遭遇打捞队长", isCompleted: false)
                ]
            )
        )
        let char = Character(
            id: charId,
            campaignId: cid,
            name: "沈砚舟",
            archetypeOrClass: "织星学者",
            levelOrTier: 4,
            maxHP: 28,
            currentHP: 18,
            armorOrDefense: 14,
            spellbook: CharacterSpellbook(
                slotPools: [
                    SpellSlotPool(circle: 1, currentSlots: 3, maxSlots: 4),
                    SpellSlotPool(circle: 2, currentSlots: 1, maxSlots: 2)
                ],
                knownSpells: SpellCatalog.makeStarterSpells(fromIds: ["sp.c1.astrolabe_shield"]),
                activeConcentrationSpellId: nil
            )
        )
        let quest = Quest(campaignId: cid, title: "关闭逆向星钟", status: .active, priority: .urgent)
        let chron = ChronicleEvent(campaignId: cid, title: "外礁石堤露头", summary: "大退潮开启通道")
        let roll = DiceRoll(campaignId: cid, rollerName: "沈砚舟", label: "先攻", expression: "1d20+3", outcomes: [DieOutcome(dieKind: .d20, faceValue: 19)], modifier: 3, totalResult: 22)

        let matrix = WidgetSnapshotProjectionEngine.buildMatrixSnapshot(
            campaigns: [camp],
            sessions: [session],
            characters: [char],
            quests: [quest],
            chronicleEvents: [chron],
            diceRolls: [roll],
            encounters: [],
            npcs: [],
            factions: [],
            preferences: WidgetCompanionPreferences(pinnedCampaignId: cid, pinnedCharacterId: charId),
            now: now
        )

        #expect(matrix.nextGathering.campaignTitle == "雾港星钟")
        #expect(matrix.nextGathering.countdownHeadline(referenceDate: now) == "2 天后")
        #expect(matrix.nextGathering.prepCompletedCount == 1)
        #expect(matrix.nextGathering.prepTotalCount == 2)

        #expect(matrix.campaignPulse.activeQuestCount == 1)
        #expect(matrix.campaignPulse.urgentQuestTitle == "关闭逆向星钟")
        #expect(matrix.campaignPulse.latestChronicleTitle == "外礁石堤露头")

        #expect(matrix.fateDice.latestOutcome?.totalResult == 22)

        #expect(matrix.characterGlance.name == "沈砚舟")
        #expect(matrix.characterGlance.spellSlotsRemaining == 4)
        #expect(matrix.characterGlance.spellSlotsMax == 6)
        #expect(matrix.characterGlance.armorClass == 14)
    }

    @Test("SharedWidgetSnapshotStore 桌面掷骰队列与主 App SwiftData 落库及撤销闭环")
    func testWidgetPendingRollQueueAndIngestion() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("LoomTableWidgetStoreTest-\(UUID().uuidString)", isDirectory: true)
        let store = SharedWidgetSnapshotStore(baseDirectoryURL: tempDir)
        store.saveSnapshot(WidgetMatrixSnapshot.samplePreview)

        let outcome = RollFateDieWidgetIntent.executeRoll(label: "优势感知", expression: "2d20kh1+4", store: store)
        #expect(outcome != nil)
        #expect(store.loadPendingDiceRolls().count == 1)
        #expect(store.loadSnapshot()?.fateDice.latestOutcome?.label == "优势感知")

        // 主 App 容器吸收待落库队列
        let container = AppContainer(environmentMode: .inMemoryTesting, skipOnboardingOverride: true)
        let pending = store.drainPendingDiceRolls()
        #expect(store.loadPendingDiceRolls().isEmpty)

        try container.commandHistory.perform(
            IngestPendingWidgetRollsCommand(
                pendingRolls: pending,
                diceRollRepository: container.diceRollRepository,
                eventBus: container.eventBus
            )
        )
        #expect(try container.diceRollRepository.fetchDiceRolls(campaignId: nil, limit: 10).count == 1)

        try container.commandHistory.undoLast()
        #expect(try container.diceRollRepository.fetchDiceRolls(campaignId: nil, limit: 10).isEmpty)
    }

    @Test("Live Activity 控制器支持开团计时、切战斗模式与结束过期回收")
    func testLiveActivityLifecycleAndCombatModeSwitch() async throws {
        let container = AppContainer(environmentMode: .inMemoryTesting, skipOnboardingOverride: true)
        let liveCtrl = try #require(container.liveActivityController as? InMemoryLiveActivityController)

        let camp = Campaign(title: "海港秘史", phase: .active)
        try container.campaignRepository.saveCampaign(camp)

        var session = SessionLog(
            campaignId: camp.id,
            sessionNumber: 1,
            title: "初入灯塔",
            phase: .planned,
            runtimeProfile: SessionRuntimeProfile(
                scenes: [SessionSceneEntry(title: "灯塔外阶", moodTag: .exploration, status: .active)],
                agendaItems: [SessionAgendaItem(title: "查验灯油仓")]
            )
        )
        session = SessionTimingAndSceneEngine.startSession(session)
        try container.sessionRepository.saveSession(session)
        container.eventBus.publish(.sessionRuntimeStateChanged(sessionId: session.id, campaignId: camp.id, from: .preparing, to: .running))

        // 让 Task 异步更新执行完
        try await Task.sleep(for: .milliseconds(60))
        #expect(liveCtrl.activeSessionIds.contains(session.id))
        #expect(liveCtrl.currentDisplayModes[session.id] == .session)

        // 切入战斗遭遇并切换灵动岛至战斗视图
        let enc = CombatEncounter(
            campaignId: camp.id,
            sessionId: session.id,
            title: "灯塔伏击",
            status: .active,
            currentRound: 2,
            activeTurnIndex: 0,
            combatants: [
                CombatantEntry(encounterId: UUID(), displayName: "沈砚舟", side: .party, initiativeScore: 18, currentHP: 20, maxHP: 22),
                CombatantEntry(encounterId: UUID(), displayName: "盐冠打捞手", side: .enemy, initiativeScore: 12, currentHP: 16, maxHP: 24)
            ],
            phase: .turnActive
        )
        try container.encounterRepository.saveEncounter(enc)
        session.runtimeProfile.preferredLiveActivityModeRaw = LiveActivityDisplayMode.combat.rawValue
        try container.sessionRepository.saveSession(session)
        container.eventBus.publish(.liveActivitySynced(sessionId: session.id, mode: .combat, active: true))

        try await Task.sleep(for: .milliseconds(60))
        #expect(liveCtrl.currentDisplayModes[session.id] == .combat)
        #expect(liveCtrl.activePayloads[session.id]?.state.activeCombatantName == "沈砚舟")
        #expect(liveCtrl.activePayloads[session.id]?.state.combatRound == 2)

        // 结束 Session -> 自动回收过期 Live Activity
        session = SessionTimingAndSceneEngine.concludeSession(session)
        try container.sessionRepository.saveSession(session)
        container.eventBus.publish(.sessionRuntimeStateChanged(sessionId: session.id, campaignId: camp.id, from: .running, to: .concluded))

        try await Task.sleep(for: .milliseconds(60))
        #expect(!liveCtrl.activeSessionIds.contains(session.id))
        #expect(liveCtrl.endedSessionIds.contains(session.id))
    }
}
