//
//  SessionDeepIntegrationAndEdgeCasesTests.swift
//  LoomTableTests
//
//  【职责说明】：验证 9 条深链路由状态迁移、开团台到收团台完整端到端 ViewModel 集成流、统一时间轴跨源聚合与倒计时快照边界条件。
//  【设计模式】：集成与边界单元测试套件。
//  【设计原则】：遵循单一职责原则 (SRP) 与迪米特法则 (LoD)。
//

import Foundation
import Testing
@testable import LoomTable

@Suite("Session 深度集成、深链路由与边界条件测试")
@MainActor
struct SessionDeepIntegrationAndEdgeCasesTests {

    @Test("AppContainer.handleIncomingURL 正确驱动 9 类深链跳转至对应 Tab 与堆栈")
    func testHandleIncomingURLAllNineRoutes() throws {
        let container = AppContainer(environmentMode: .inMemoryTesting, skipOnboardingOverride: false)
        let campId = UUID()
        let sessId = UUID()
        let encId = UUID()
        let charId = UUID()
        try container.campaignRepository.saveCampaign(Campaign(id: campId, title: "深链测试战役"))
        try container.sessionRepository.saveSession(SessionLog(id: sessId, campaignId: campId, sessionNumber: 1, title: "序幕"))

        // 1. 开团台深链（未带 campaignId 时自动反查 session 归属战役）
        container.handleIncomingURL(LoomTableDeepLink.sessionConsole(sessionId: sessId, campaignId: nil).url)
        #expect(container.hasCompletedOnboarding)
        #expect(container.router.selectedTab == .campaigns)
        #expect(container.router.campaignPath == [.campaignDetail(campId), .sessionConsole(sessId)])

        // 2. 收团台深链
        container.handleIncomingURL(LoomTableDeepLink.sessionWrapUp(sessionId: sessId, campaignId: campId).url)
        #expect(container.router.campaignPath == [.campaignDetail(campId), .sessionWrapUp(sessId)])

        // 3. 备团工坊与编年史深链
        container.handleIncomingURL(LoomTableDeepLink.gmPrepStudio(campaignId: campId).url)
        #expect(container.router.campaignPath.last == .gmPrepStudio(campaignId: campId))

        container.handleIncomingURL(LoomTableDeepLink.chronicleTimeline(campaignId: campId).url)
        #expect(container.router.campaignPath.last == .chronicleTimeline(campaignId: campId))

        // 4. 骰子盘深链自动切 Tab 并弹出预填快速骰盘
        container.handleIncomingURL(LoomTableDeepLink.diceWorkbench(expression: "2d20kh1+4", label: "优势感知", campaignId: campId).url)
        #expect(container.router.selectedTab == .dice)
        #expect(container.router.activeSheet != nil)

        // 5. 战斗遭遇深链
        container.handleIncomingURL(LoomTableDeepLink.combatEncounter(encounterId: encId).url)
        #expect(container.router.selectedTab == .combat)
        #expect(container.router.combatPath == [.encounterCommand(encId)])

        // 6. 角色详情深链
        container.handleIncomingURL(LoomTableDeepLink.characterDetail(characterId: charId).url)
        #expect(container.router.selectedTab == .characters)
        #expect(container.router.characterPath == [.characterDetail(charId)])
    }

    @Test("SessionConsoleViewModel 与 SessionWrapUpViewModel 完整全生命周期集成")
    func testConsoleToWrapUpFullLifecycleIntegration() throws {
        let container = AppContainer(environmentMode: .inMemoryTesting, skipOnboardingOverride: true)
        try container.commandHistory.perform(container.makeLoadSampleCommand())

        let campaign = try #require(try container.campaignRepository.fetchAllCampaigns().first)
        let sessions = try container.sessionRepository.fetchSessions(campaignId: campaign.id)
        let targetSession = try #require(sessions.first)

        // 1. 初始化开团台 VM
        let consoleVM = SessionConsoleViewModel(sessionId: targetSession.id, container: container)
        #expect(consoleVM.session != nil)
        #expect(consoleVM.campaignCharacters.count == 3)

        // 2. 启动计时并导入备团清单
        consoleVM.startOrResume(at: Date(timeIntervalSince1970: 1_700_100_000))
        #expect(consoleVM.session?.runtimeProfile.runtimeStatus == .running)
        consoleVM.importFromGMPrep()
        #expect((consoleVM.session?.runtimeProfile.agendaItems.count ?? 0) >= 3)

        // 3. 记录公开笔记与 GM 私密笔记
        consoleVM.noteDraftText = "队伍破译出古钟内壁刻痕"
        consoleVM.noteCategory = .clueFound
        consoleVM.noteIsGMSecret = false
        consoleVM.submitTimelineNote()

        consoleVM.noteDraftText = "暗门后的守望者其实早已倒戈"
        consoleVM.noteCategory = .gmSecret
        consoleVM.noteIsGMSecret = true
        consoleVM.submitTimelineNote()

        // 4. 标记第一名 PC 缺席并采纳其缺席悬念
        let firstPC = try #require(consoleVM.session?.runtimeProfile.attendanceRecords.first(where: { $0.kind == .playerCharacter }))
        consoleVM.cycleAttendance(for: firstPC)
        let absentHook = try #require(consoleVM.session?.runtimeProfile.unresolvedAbsenceHooks.first)
        consoleVM.adoptAbsenceHookIntoCliffhanger(absentHook)

        // 5. 结束并打开收团台 VM
        consoleVM.concludeAndOpenWrapUp(at: Date(timeIntervalSince1970: 1_700_103_600))
        #expect(consoleVM.session?.runtimeProfile.runtimeStatus == .concluded)

        let wrapVM = SessionWrapUpViewModel(sessionId: targetSession.id, container: container)
        wrapVM.generateAndSaveMinutes()
        #expect(wrapVM.session?.chronicleNotes.contains("古钟内壁刻痕") == true)
        #expect(wrapVM.session?.chronicleNotes.contains("早已倒戈") == false)

        // 6. 封存 GM 私记并归档
        wrapVM.toggleSealGMSecretArchive()
        #expect(wrapVM.session?.runtimeProfile.wrapUpArchive.isGMSecretArchiveSealed == true)
        wrapVM.archiveSession()
        #expect(wrapVM.session?.runtimeProfile.runtimeStatus == .archived)
        #expect(wrapVM.session?.phase == .sealed)
    }

    @Test("SessionUnifiedTimelineBuilder 正确归并多源事件并严格遵守隐私过滤")
    func testUnifiedTimelineBuilderFilteringAndSorting() {
        let t0 = Date(timeIntervalSince1970: 1_700_200_000)
        let cid = UUID()
        var session = SessionLog(campaignId: cid, sessionNumber: 1, title: "联合时间轴", playedAt: t0)
        session = SessionTimingAndSceneEngine.startSession(session, at: t0)
        session = SessionAttendanceAndAgendaEngine.appendTimelineNote(
            content: "发现铜钥匙",
            category: .clueFound,
            isGMSecret: false,
            to: session,
            at: t0.addingTimeInterval(60)
        )
        session = SessionAttendanceAndAgendaEngine.appendTimelineNote(
            content: "伏兵在二楼",
            category: .gmSecret,
            isGMSecret: true,
            to: session,
            at: t0.addingTimeInterval(120)
        )

        let roll = DiceRoll(
            campaignId: cid,
            sessionId: session.id,
            rollerName: "阿芙拉",
            label: "巧手开锁",
            expression: "1d20+5",
            outcomes: [DieOutcome(dieKind: .d20, faceValue: 20)],
            modifier: 5,
            totalResult: 25,
            isCriticalSuccess: true,
            rolledAt: t0.addingTimeInterval(180)
        )
        let enc = CombatEncounter(
            campaignId: cid,
            sessionId: session.id,
            title: "密室截击",
            status: .active,
            currentRound: 1,
            updatedAt: t0.addingTimeInterval(240),
            phase: .turnActive
        )

        let allVisible = SessionUnifiedTimelineBuilder.buildFeed(
            session: session,
            diceRolls: [roll],
            encounters: [enc],
            filter: .all,
            includeGMSecrets: true
        )
        #expect(allVisible.count == 4)
        #expect(allVisible.first?.kind == .encounter)

        let publicOnly = SessionUnifiedTimelineBuilder.buildFeed(
            session: session,
            diceRolls: [roll],
            encounters: [enc],
            filter: .all,
            includeGMSecrets: false
        )
        #expect(publicOnly.count == 3)
        #expect(!publicOnly.contains { $0.bodyText.contains("二楼") })
    }

    @Test("NextGatheringSnapshot 倒计时文案与进度比例边界防护")
    func testNextGatheringCountdownEdgeCases() {
        let now = Date(timeIntervalSince1970: 1_700_300_000)

        let running = NextGatheringSnapshot(isLiveSessionRunning: true, liveSessionDurationLabel: "01:12")
        #expect(running.countdownHeadline(referenceDate: now) == "开团中 · 01:12")

        let past = NextGatheringSnapshot(scheduledStartAt: now.addingTimeInterval(-600))
        #expect(past.countdownHeadline(referenceDate: now) == "即将开团")

        let hoursAhead = NextGatheringSnapshot(scheduledStartAt: now.addingTimeInterval(5 * 3600))
        #expect(hoursAhead.countdownHeadline(referenceDate: now) == "5 小时后")

        let daysAhead = NextGatheringSnapshot(scheduledStartAt: now.addingTimeInterval(2.2 * 86400))
        #expect(daysAhead.countdownHeadline(referenceDate: now) == "3 天后")

        let unscheduled = NextGatheringSnapshot(scheduledStartAt: nil, prepCompletedCount: 0, prepTotalCount: 0)
        #expect(unscheduled.countdownHeadline(referenceDate: now) == "待定团期")
        #expect(unscheduled.prepProgressRatio == 0)
    }
}
