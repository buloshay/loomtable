//
//  SessionRuntimeTimingAndScenesTests.swift
//  LoomTableTests
//
//  【职责说明】：验证 Session 运行时多段计时与暂停累计、状态机合法跃迁、场景切换打点、PC 缺席悬念生成、GM 备团清单消费、可撤销命令及 SwiftData 持久化往返。
//  【设计模式】：单元测试套件。
//  【设计原则】：遵循单一职责原则 (SRP) 与里氏替换原则 (LSP)。
//

import Foundation
import SwiftData
import Testing
@testable import LoomTable

@Suite("Session 运行时计时、场景打点与出席议程测试")
@MainActor
struct SessionRuntimeTimingAndScenesTests {

    @Test("多段运行与暂停累计秒数精确无漂移且正确回写分钟数")
    func testMultiSegmentTimingAndPauseAccumulation() {
        let base = Date(timeIntervalSince1970: 1_700_000_000)
        var session = SessionLog(campaignId: UUID(), sessionNumber: 1, title: "星钟夜行", durationMinutes: 0, phase: .planned)

        // 1. 开始计时（0s -> 600s）
        session = SessionTimingAndSceneEngine.startSession(session, at: base)
        #expect(session.runtimeProfile.runtimeStatus == .running)
        #expect(session.phase == .inProgress)
        #expect(SessionTimingAndSceneEngine.elapsedSeconds(for: session, at: base.addingTimeInterval(600)) == 600)

        // 2. 600s 处暂停，休息 300s 不计入时长
        session = SessionTimingAndSceneEngine.pauseSession(session, reason: "中场茶歇", at: base.addingTimeInterval(600))
        #expect(session.runtimeProfile.runtimeStatus == .paused)
        #expect(SessionTimingAndSceneEngine.elapsedSeconds(for: session, at: base.addingTimeInterval(900)) == 600)

        // 3. 900s 处继续，再跑 1200s（至 2100s），总累计应为 1800s（30 分钟）
        session = SessionTimingAndSceneEngine.resumeSession(session, at: base.addingTimeInterval(900))
        #expect(session.runtimeProfile.runtimeStatus == .running)
        #expect(SessionTimingAndSceneEngine.elapsedSeconds(for: session, at: base.addingTimeInterval(2100)) == 1800)

        // 4. 2100s 处结束收团，durationMinutes 自动落盘为 30
        session = SessionTimingAndSceneEngine.concludeSession(session, at: base.addingTimeInterval(2100))
        #expect(session.runtimeProfile.runtimeStatus == .concluded)
        #expect(session.phase == .recapped)
        #expect(session.durationMinutes == 30)
        #expect(session.runtimeProfile.timingSegments.count == 2)
    }

    @Test("Session 运行时五态状态机跃迁守卫严密")
    func testSessionRuntimeStateMachineTransitions() {
        let preparing = SessionRuntimeStateFactory.state(for: .preparing)
        #expect(preparing.canTransition(to: .running))
        #expect(!preparing.canTransition(to: .paused))
        #expect(!preparing.canTransition(to: .archived))

        let running = SessionRuntimeStateFactory.state(for: .running)
        #expect(running.canTransition(to: .paused))
        #expect(running.canTransition(to: .concluded))
        #expect(!running.canTransition(to: .preparing))

        let archived = SessionRuntimeStateFactory.state(for: .archived)
        #expect(!archived.canEditScenesAndNotes)
        #expect(archived.canTransition(to: .concluded))
        #expect(!archived.canTransition(to: .running))
    }

    @Test("场景切换自动闭合前幕计时并向时间线注入切幕标记")
    func testSceneSwitchingAndPerSceneDurationAccounting() {
        let t0 = Date(timeIntervalSince1970: 1_700_010_000)
        let loc1 = Location(campaignId: UUID(), name: "鱼灯广场", mapCoordinateX: 0.3, mapCoordinateY: 0.4)
        var session = SessionLog(campaignId: loc1.campaignId, sessionNumber: 2, title: "潮汐密约", durationMinutes: 0, phase: .planned)

        let s1 = SessionSceneEntry(
            title: "广场密会",
            locationId: loc1.id,
            locationName: loc1.name,
            moodTag: .intrigue,
            mapEmbedHook: SessionTimingAndSceneEngine.makeMapHook(from: loc1)
        )
        let s2 = SessionSceneEntry(title: "礁石伏击", moodTag: .combat)

        session = SessionTimingAndSceneEngine.addScene(s1, to: session, at: t0)
        session = SessionTimingAndSceneEngine.addScene(s2, to: session, at: t0)
        session = SessionTimingAndSceneEngine.startSession(session, at: t0)

        // 第一幕跑 450 秒后切到第二幕
        let t1 = t0.addingTimeInterval(450)
        session = SessionTimingAndSceneEngine.switchToScene(sceneId: s2.id, in: session, at: t1)
        #expect(session.runtimeProfile.activeSceneId == s2.id)
        #expect(session.runtimeProfile.timelineNotes.contains { $0.content.contains("礁石伏击") })
        #expect(session.featuredLocationIds.contains(loc1.id))

        // 第二幕再跑 250 秒后结束
        let t2 = t1.addingTimeInterval(250)
        session = SessionTimingAndSceneEngine.concludeSession(session, at: t2)

        let updatedS1 = session.runtimeProfile.scenes.first { $0.id == s1.id }!
        let updatedS2 = session.runtimeProfile.scenes.first { $0.id == s2.id }!
        #expect(SessionTimingAndSceneEngine.sceneElapsedSeconds(for: updatedS1, at: t2) == 450)
        #expect(SessionTimingAndSceneEngine.sceneElapsedSeconds(for: updatedS2, at: t2) == 250)
        #expect(updatedS1.mapEmbedHook.isTheaterMapLinked)
    }

    @Test("PC 缺席自动生成悬念钩子并在回正出席后清理")
    func testAttendanceAbsenceSuspenseLifecycle() {
        let cid = UUID()
        let char1 = Character(campaignId: cid, name: "沈砚舟", playerName: "林默")
        let char2 = Character(campaignId: cid, name: "洛迦", playerName: "陈骁")
        var session = SessionLog(campaignId: cid, sessionNumber: 1, title: "雾夜启程")
        session = SessionAttendanceAndAgendaEngine.syncRoster(for: session, characters: [char1, char2], npcs: [])
        #expect(session.runtimeProfile.presentPCCount == 2)

        session = SessionAttendanceAndAgendaEngine.updateAttendance(
            in: session,
            entityId: char2.id,
            kind: .playerCharacter,
            displayName: char2.name,
            playerName: char2.playerName,
            status: .absent
        )
        #expect(session.runtimeProfile.presentPCCount == 1)
        #expect(session.runtimeProfile.unresolvedAbsenceHooks.count == 1)
        #expect(session.runtimeProfile.unresolvedAbsenceHooks[0].contains("洛迦"))

        // 迟到补席后清理悬念
        session = SessionAttendanceAndAgendaEngine.updateAttendance(
            in: session,
            entityId: char2.id,
            kind: .playerCharacter,
            displayName: char2.name,
            playerName: char2.playerName,
            status: .late
        )
        #expect(session.runtimeProfile.presentPCCount == 2)
        #expect(session.runtimeProfile.unresolvedAbsenceHooks.isEmpty)
    }

    @Test("消费 GM 备团工坊清单具备幂等性且支持 chronicleNotes 议程解析")
    func testGMPrepChecklistImportIdempotency() {
        let cid = UUID()
        let campaign = Campaign(id: cid, title: "雾港星钟")
        let quest = Quest(campaignId: cid, title: "调查星钟密室", status: .active, priority: .urgent)
        let pendingEncounter = CombatEncounter(campaignId: cid, title: "码头伏击", status: .preparing, phase: .idle)
        let prevSession = SessionLog(campaignId: cid, sessionNumber: 1, title: "前幕", cliffhanger: "钟声突然停摆")
        let current = SessionLog(
            campaignId: cid,
            sessionNumber: 2,
            title: "续幕",
            chronicleNotes: "• [议程 · 人物] [[老钟匠布伦南]]"
        )

        let first = SessionAttendanceAndAgendaEngine.importGMPrepChecklist(
            into: current,
            campaign: campaign,
            quests: [quest],
            npcs: [],
            factions: [],
            allSessions: [prevSession, current],
            encounters: [pendingEncounter]
        )
        #expect(first.importedCount >= 3)

        let second = SessionAttendanceAndAgendaEngine.importGMPrepChecklist(
            into: first.updatedSession,
            campaign: campaign,
            quests: [quest],
            npcs: [],
            factions: [],
            allSessions: [prevSession, first.updatedSession],
            encounters: [pendingEncounter]
        )
        #expect(second.importedCount == 0)
    }

    @Test("MutateSessionRuntimeCommand 撤销重做与 SwiftData runtimeProfile 持久化无损")
    func testRuntimeCommandUndoAndSwiftDataRoundTrip() throws {
        let modelContainer = try LoomTableSchema.makeModelContainer(inMemory: true)
        let ctx = modelContainer.mainContext
        let campRepo = SwiftDataCampaignRepository(context: ctx)
        let sessRepo = SwiftDataSessionLogRepository(context: ctx)
        let bus = DomainEventBus()
        let history = CommandHistoryManager(eventBus: bus)

        let cid = UUID()
        try campRepo.saveCampaign(Campaign(id: cid, title: "测试战役"))
        let baseSession = SessionLog(campaignId: cid, sessionNumber: 1, title: "第一幕", phase: .planned)
        try sessRepo.saveSession(baseSession)

        let started = SessionTimingAndSceneEngine.startSession(baseSession)
        let cmd = MutateSessionRuntimeCommand(
            previous: baseSession,
            updated: started,
            actionTitle: "宣布开团",
            repository: sessRepo,
            eventBus: bus
        )
        try history.perform(cmd)
        #expect(try sessRepo.fetchSession(id: baseSession.id)?.runtimeProfile.runtimeStatus == .running)

        try history.undoLast()
        #expect(try sessRepo.fetchSession(id: baseSession.id)?.runtimeProfile.runtimeStatus == .preparing)

        try history.redoLast()
        let persisted = try sessRepo.fetchSession(id: baseSession.id)
        #expect(persisted?.runtimeProfile.runtimeStatus == .running)
        #expect(persisted?.runtimeProfile.timingSegments.count == 1)
    }
}
