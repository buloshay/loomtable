//
//  WidgetMatrixEdgeCasesAndSerializationTests.swift
//  LoomTableTests
//
//  【职责说明】：验证 Step 5 小组件快照与灵动岛 `ContentState` 编解码、Session 全量运行时快照持久化、计时与场景边界保护、桌面队列上限与 App Intents 异常处理，以及 Live Activity 事件驱动生命周期。
//  【设计模式】：边界与契约集成单元测试套件。
//  【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)，使用隔离内存容器与临时目录确保零副作用。
//

import Foundation
import Testing
@testable import LoomTable

@Suite("Step 5 序列化、边界保护、队列上限与灵动岛生命周期测试")
@MainActor
struct WidgetMatrixEdgeCasesAndSerializationTests {

    private func makeIsolatedDirectory(tag: String) throws -> URL {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("LoomTable_EdgeTests_\(tag)_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private func makeIsoEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }

    private func makeIsoDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    // MARK: - 1. WidgetMatrixSnapshot 与 Live Activity ContentState 无损编解码

    @Test("WidgetMatrixSnapshot 与 samplePreview 经过 ISO8601 Codable 往返无损且分支比率正确")
    func testWidgetMatrixSnapshotCodableRoundTripAndRatios() throws {
        let original = WidgetMatrixSnapshot.samplePreview
        let data = try makeIsoEncoder().encode(original)
        let decoded = try makeIsoDecoder().decode(WidgetMatrixSnapshot.self, from: data)

        #expect(decoded.nextGathering.campaignTitle == original.nextGathering.campaignTitle)
        #expect(decoded.nextGathering.prepCompletedCount == 4)
        #expect(decoded.nextGathering.prepTotalCount == 6)
        #expect(abs(decoded.nextGathering.prepProgressRatio - (4.0 / 6.0)) < 0.0001)
        #expect(decoded.campaignPulse.activeQuestCount == 3)
        #expect(decoded.fateDice.presets.count == 4)
        #expect(decoded.characterGlance.hpRatio > 0.85)
        #expect(!decoded.characterGlance.isCriticalCondition)
        #expect(decoded.isDarkThemePreferred == true)

        // 验证危急血量阈值（<= 30%）与倒计时文案分支
        let lowHP = CharacterGlanceSnapshot(name: "脆皮学者", currentHP: 3, maxHP: 10)
        #expect(lowHP.isCriticalCondition)
        let safeHP = CharacterGlanceSnapshot(name: "重甲守卫", currentHP: 4, maxHP: 10)
        #expect(!safeHP.isCriticalCondition)

        let base = Date(timeIntervalSince1970: 1_700_000_000)
        let runningGathering = NextGatheringSnapshot(
            isLiveSessionRunning: true,
            liveSessionDurationLabel: "01:15"
        )
        #expect(runningGathering.countdownHeadline(referenceDate: base) == "开团中 · 01:15")

        let pastGathering = NextGatheringSnapshot(scheduledStartAt: base.addingTimeInterval(-60))
        #expect(pastGathering.countdownHeadline(referenceDate: base) == "即将开团")

        let soonGathering = NextGatheringSnapshot(scheduledStartAt: base.addingTimeInterval(5 * 3600))
        #expect(soonGathering.countdownHeadline(referenceDate: base) == "5 小时后")

        let futureDaysGathering = NextGatheringSnapshot(scheduledStartAt: base.addingTimeInterval(3 * 86400))
        #expect(futureDaysGathering.countdownHeadline(referenceDate: base) == "3 天后")
    }

    @Test("LoomTableSessionActivityAttributes.ContentState 编解码与计时锚点边界计算")
    func testLiveActivityContentStateCodableAndTimerAnchors() throws {
        let anchor = Date(timeIntervalSince1970: 1_700_200_000)
        let encId = UUID()
        let contentState = LoomTableSessionActivityAttributes.ContentState(
            displayMode: .combat,
            runtimeStatusRaw: SessionRuntimeStatus.running.rawValue,
            timerAnchorDate: anchor,
            accumulatedSecondsBeforeAnchor: 3_725, // 1小时2分5秒
            isPaused: false,
            currentSceneTitle: "暗礁灯塔顶层",
            currentSceneMoodTitle: "剑拔弩张",
            presentCount: 4,
            totalRosterCount: 4,
            nextAgendaTitle: "解救老钟匠",
            agendaCompletedCount: 2,
            agendaTotalCount: 5,
            encounterId: encId,
            encounterTitle: "盐冠伏击战",
            combatRound: 3,
            activeCombatantName: "沈砚舟",
            activeCombatantSideLabel: "冒险者",
            activeCombatantHPText: "19/22",
            nextCombatantName: "潮汐哨兵",
            turnTimerEndDate: anchor.addingTimeInterval(60),
            deepLinkURLString: "loomtable://combat/\(encId.uuidString)"
        )

        let encoded = try makeIsoEncoder().encode(contentState)
        let decoded = try makeIsoDecoder().decode(LoomTableSessionActivityAttributes.ContentState.self, from: encoded)

        #expect(decoded == contentState)
        #expect(decoded.displayMode == .combat)
        #expect(decoded.pausedFormattedClock == "01:02:05")
        // 连续计时起始点应等于 anchor 往前推 3725 秒
        #expect(Int(anchor.timeIntervalSince(decoded.continuousTimerStartDate)) == 3_725)
        #expect(decoded.resolvedDeepLinkURL.scheme == "loomtable")
        #expect(decoded.resolvedDeepLinkURL.host == "combat")

        // 非法深链字符串时应安全回退至 loomtable://campaign
        let fallbackState = LoomTableSessionActivityAttributes.ContentState(
            accumulatedSecondsBeforeAnchor: -99,
            deepLinkURLString: ""
        )
        #expect(fallbackState.pausedFormattedClock == "00:00:00")
        #expect(fallbackState.resolvedDeepLinkURL.absoluteString == "loomtable://campaign")
    }

    // MARK: - 2. SessionRuntimeProfile 全量 SwiftData 持久化往返

    @Test("SessionLog 挂载完整 SessionRuntimeProfile 通过 SwiftData 仓储写入并回读无损")
    func testSessionRuntimeProfileFullSwiftDataRoundTrip() throws {
        let container = AppContainer(environmentMode: .inMemoryTesting, skipOnboardingOverride: true)
        let campaignId = UUID()
        let locId = UUID()
        let charId = UUID()
        let encId = UUID()
        let start = Date(timeIntervalSince1970: 1_700_300_000)

        try container.campaignRepository.saveCampaign(Campaign(id: campaignId, title: "盐雾编年史"))

        let scene1 = SessionSceneEntry(
            orderIndex: 0,
            title: "北码头栈桥",
            locationId: locId,
            locationName: "雾港北栈",
            atmosphereNote: "油灯熄灭，海水拍击木桩",
            moodTag: .exploration,
            gmCueNote: "提示察觉 DC 12",
            timingSegments: [SessionTimingSegment(startedAt: start, endedAt: start.addingTimeInterval(900))],
            status: .completed,
            mapEmbedHook: SessionSceneMapHook(
                linkedLocationId: locId,
                mapLayerKey: "harbor_dock",
                theaterBackdropStyle: "parchment_star_chart",
                gridTypeRaw: "hex",
                gridScaleMeters: 3.0,
                isTheaterMapLinked: true
            )
        )
        let agenda = SessionAgendaItem(
            title: "质询走私账簿",
            categoryLabel: "任务线索",
            priorityScore: 5,
            detail: "对照渡鸦印章编号",
            isCompleted: true,
            completedAt: start.addingTimeInterval(600),
            linkedSceneId: scene1.id
        )
        let attendance = SessionAttendanceRecord(
            entityId: charId,
            kind: .playerCharacter,
            displayName: "沈砚舟",
            playerName: "小夏",
            status: .absent,
            note: "晚班缺席",
            absenceSuspenseHook: "临行前收到匿名火漆密信。",
            updatedAt: start
        )
        let note = SessionTimelineNote(
            createdAt: start.addingTimeInterval(400),
            elapsedOffsetSeconds: 400,
            sceneId: scene1.id,
            sceneTitle: scene1.title,
            category: .gmSecret,
            content: "码头守卫早已暗中效忠黑潮教团",
            isGMSecret: true
        )
        let handout = SessionPlayerHandout(
            campaignTitle: "盐雾编年史",
            sessionHeadline: "第 01 幕 · 北码头潜行",
            playedDateLabel: "2026-12-08",
            durationLabel: "00:15:00",
            inGameDateRange: "霜降月 15 日",
            storySynopsis: "小队摸黑查验北码头仓库。",
            sceneHighlights: ["北码头栈桥（00:15:00）"],
            npcUpdates: [HandoutNPCUpdate(npcName: "老布伦南", roleOrTitle: "旧钟匠", statusSummary: "交出半截密匙")],
            questProgresses: [HandoutQuestProgress(questTitle: "潮汐旧档", statusLabel: "推进中", progressPercent: 50)],
            nextEpisodeTeaser: "水底传来逆转齿轮声。",
            generatedAt: start.addingTimeInterval(1000)
        )
        let archive = SessionWrapUpArchive(
            generatedMinutesMarkdown: "# 纪要\n已完成栈桥勘查。",
            playerHandout: handout,
            isGMSecretArchiveSealed: true,
            gmSecretSealedAt: start.addingTimeInterval(1100),
            archivedPrivateNotesDigest: "守卫已叛变",
            lastWrappedAt: start.addingTimeInterval(1100)
        )

        let profile = SessionRuntimeProfile(
            runtimeStatus: .archived,
            scheduledStartAt: start.addingTimeInterval(-3600),
            startedAt: start,
            endedAt: start.addingTimeInterval(900),
            timingSegments: [SessionTimingSegment(startedAt: start, endedAt: start.addingTimeInterval(900))],
            scenes: [scene1],
            activeSceneId: nil,
            agendaItems: [agenda],
            attendanceRecords: [attendance],
            timelineNotes: [note],
            absenceSuspenseHooks: ["额外悬念"],
            linkedEncounterIds: [encId],
            preferredLiveActivityModeRaw: LiveActivityDisplayMode.combat.rawValue,
            isLiveActivityEnabled: true,
            wrapUpArchive: archive
        )

        let session = SessionLog(
            campaignId: campaignId,
            sessionNumber: 1,
            title: "北码头潜行",
            playedAt: start,
            durationMinutes: 15,
            phase: .sealed,
            runtimeProfile: profile
        )
        try container.sessionRepository.saveSession(session)

        let fetched = try #require(try container.sessionRepository.fetchSession(id: session.id))
        #expect(fetched.phase == .sealed)
        #expect(fetched.runtimeProfile.runtimeStatus == .archived)
        #expect(fetched.runtimeProfile.scenes.count == 1)
        #expect(fetched.runtimeProfile.scenes[0].mapEmbedHook.gridTypeRaw == "hex")
        #expect(fetched.runtimeProfile.scenes[0].mapEmbedHook.isTheaterMapLinked == true)
        #expect(fetched.runtimeProfile.agendaItems.count == 1)
        #expect(fetched.runtimeProfile.attendanceRecords[0].status == .absent)
        #expect(fetched.runtimeProfile.timelineNotes[0].isGMSecret == true)
        #expect(fetched.runtimeProfile.wrapUpArchive.isGMSecretArchiveSealed == true)
        #expect(fetched.runtimeProfile.wrapUpArchive.playerHandout?.npcUpdates.first?.npcName == "老布伦南")
        #expect(fetched.runtimeProfile.linkedEncounterIds == [encId])
    }

    // MARK: - 3. SessionTimingAndSceneEngine 计时与切幕边界保护

    @Test("SessionTimingAndSceneEngine 负时钟偏差、幂等暂停、启封重开与删幕索引重排")
    func testTimingAndSceneEdgeGuards() {
        let base = Date(timeIntervalSince1970: 1_700_400_000)

        // 1. 负时钟偏差不应产生负秒数
        let futureSeg = SessionTimingSegment(startedAt: base.addingTimeInterval(120), endedAt: base)
        #expect(futureSeg.durationSeconds(asOf: base) == 0)

        var session = SessionLog(campaignId: UUID(), sessionNumber: 2, title: "边界钟表")
        let s1 = SessionSceneEntry(orderIndex: 0, title: "第一幕：大厅对峙")
        let s2 = SessionSceneEntry(orderIndex: 1, title: "第二幕：暗道逃亡")
        let s3 = SessionSceneEntry(orderIndex: 2, title: "第三幕：钟楼决战")
        session = SessionTimingAndSceneEngine.addScene(s1, to: session, at: base)
        session = SessionTimingAndSceneEngine.addScene(s2, to: session, at: base)
        session = SessionTimingAndSceneEngine.addScene(s3, to: session, at: base)

        // 2. 筹备中调用 pauseSession 应保持幂等无副作用
        let unchangedPause = SessionTimingAndSceneEngine.pauseSession(session, at: base)
        #expect(unchangedPause.runtimeProfile.runtimeStatus == .preparing)

        // 3. 开团并运行 10 分钟后结束 -> 归档 -> 启封回退复盘 -> 恢复运行再加 5 分钟
        var live = SessionTimingAndSceneEngine.startSession(session, at: base)
        #expect(live.runtimeProfile.activeSceneId == s1.id)

        live = SessionTimingAndSceneEngine.pauseSession(live, reason: "查表", at: base.addingTimeInterval(600))
        // 连续调用第二次 pause 幂等
        let doublePaused = SessionTimingAndSceneEngine.pauseSession(live, reason: "重复", at: base.addingTimeInterval(650))
        #expect(doublePaused.runtimeProfile.timingSegments.count == live.runtimeProfile.timingSegments.count)

        live = SessionTimingAndSceneEngine.concludeSession(live, at: base.addingTimeInterval(650))
        live = SessionTimingAndSceneEngine.archiveSession(live, at: base.addingTimeInterval(660))
        #expect(live.phase == .sealed)

        // 归档状态下禁止直接 startSession
        let blockedStart = SessionTimingAndSceneEngine.startSession(live, at: base.addingTimeInterval(700))
        #expect(blockedStart.runtimeProfile.runtimeStatus == .archived)

        // 启封至 concluded 后再 resume，总秒数累计为 600 + 300 = 900
        live = SessionTimingAndSceneEngine.unsealToConcluded(live, at: base.addingTimeInterval(700))
        #expect(live.runtimeProfile.runtimeStatus == .concluded)
        live = SessionTimingAndSceneEngine.resumeSession(live, at: base.addingTimeInterval(800))
        #expect(live.runtimeProfile.runtimeStatus == .running)
        let totalSecs = SessionTimingAndSceneEngine.elapsedSeconds(for: live, at: base.addingTimeInterval(1100))
        #expect(totalSecs == 900)

        // 4. 删除当前激活的第一幕后，orderIndex 应连续重排且 activeSceneId 不再指向已删 ID
        live = SessionTimingAndSceneEngine.deleteScene(sceneId: s1.id, from: live, at: base.addingTimeInterval(1110))
        #expect(live.runtimeProfile.scenes.count == 2)
        #expect(live.runtimeProfile.scenes.map(\.orderIndex) == [0, 1])
        #expect(live.runtimeProfile.activeSceneId == nil)
    }

    // MARK: - 4. SharedWidgetSnapshotStore 40条队列上限与可撤销吸收

    @Test("SharedWidgetSnapshotStore 截断超过 40 条待落库骰录并支持预设循环与吸收后清空撤销")
    func testPendingQueueCapCycleAndUndoableIngestion() throws {
        let dir = try makeIsolatedDirectory(tag: "QueueCap")
        defer { try? FileManager.default.removeItem(at: dir) }

        let store = SharedWidgetSnapshotStore(baseDirectoryURL: dir)
        let campId = UUID()
        var initial = WidgetMatrixSnapshot.samplePreview
        initial.fateDice.activeCampaignId = campId
        initial.fateDice.selectedPresetIndex = 0
        store.saveSnapshot(initial)

        // 预设共有 4 个，连按 4 次轮换应回到下标 0
        let presetCount = initial.fateDice.presets.count
        #expect(presetCount == 4)
        for _ in 0..<presetCount {
            CycleFatePresetWidgetIntent.cyclePreset(store: store)
        }
        let reloadedAfterCycle = try #require(store.loadSnapshot())
        #expect(reloadedAfterCycle.fateDice.selectedPresetIndex == 0)

        // 追加 45 条桌面骰录，队列应仅保留最新的 40 条
        for idx in 1...45 {
            let pending = PendingWidgetDiceRoll(
                campaignId: campId,
                label: "第\(idx)骰",
                expression: "1d20",
                dieSides: 20,
                allFaceValues: [15],
                keptFaceValues: [15],
                modifier: 0,
                totalResult: 15,
                isCriticalSuccess: false,
                isCriticalFailure: false
            )
            store.appendPendingDiceRoll(pending)
        }
        let capped = store.loadPendingDiceRolls()
        #expect(capped.count == 40)
        #expect(capped.first?.label == "第6骰")
        #expect(capped.last?.label == "第45骰")

        // 通过 IngestPendingWidgetRollsCommand 吸收落库后支持撤销清理
        let container = AppContainer(environmentMode: .inMemoryTesting, skipOnboardingOverride: true)
        let drained = store.drainPendingDiceRolls()
        #expect(drained.count == 40)
        #expect(store.loadPendingDiceRolls().isEmpty)

        let cmd = IngestPendingWidgetRollsCommand(
            pendingRolls: drained,
            diceRollRepository: container.diceRollRepository,
            eventBus: container.eventBus
        )
        try container.commandHistory.perform(cmd)
        let savedRolls = try container.diceRollRepository.fetchDiceRolls(campaignId: nil, limit: 100)
        #expect(savedRolls.count == 40)

        try container.commandHistory.undoLast()
        let rollsAfterUndo = try container.diceRollRepository.fetchDiceRolls(campaignId: nil, limit: 100)
        #expect(rollsAfterUndo.isEmpty)
    }

    // MARK: - 5. AppIntentDomainExecutor 异常校验与无战役降级路径

    @Test("AppIntentDomainExecutor 在空战役/非法骰式/空编年标题/无开团可暂停时抛出明确语义错误")
    func testAppIntentExecutorValidationAndEmptyFallbacks() throws {
        let dir = try makeIsolatedDirectory(tag: "IntentErrors")
        defer { try? FileManager.default.removeItem(at: dir) }

        let container = AppContainer(environmentMode: .inMemoryTesting, skipOnboardingOverride: true)
        let executor = AppIntentDomainExecutor(
            campaignRepository: container.campaignRepository,
            sessionRepository: container.sessionRepository,
            diceRollRepository: container.diceRollRepository,
            chronicleRepository: container.chronicleRepository,
            questRepository: container.questRepository,
            npcRepository: container.npcRepository,
            factionRepository: container.factionRepository,
            encounterRepository: container.encounterRepository,
            snapshotStore: SharedWidgetSnapshotStore(baseDirectoryURL: dir)
        )

        // 1. 空库查看备团清单不应崩溃，应返回友好提示
        let prepEmpty = try executor.executeInspectGMPrep()
        #expect(prepEmpty.totalCount == 0)
        #expect(prepEmpty.campaignTitle == "尚未创建战役")

        // 2. 无战役时直接开团或记编年应抛 DomainValidationError
        #expect(throws: DomainValidationError.self) {
            try executor.executeSessionLifecycle(action: .startOrResume)
        }
        #expect(throws: DomainValidationError.self) {
            try executor.executeSessionLifecycle(action: .pause)
        }
        #expect(throws: DomainValidationError.self) {
            try executor.executeSessionLifecycle(action: .conclude)
        }
        #expect(throws: DomainValidationError.self) {
            try executor.executeRecordChronicle(title: "   ", summary: nil)
        }

        // 3. 写入一场战役后验证非法骰式拦截
        let camp = Campaign(title: "法典之城")
        try container.campaignRepository.saveCampaign(camp)
        #expect(throws: DomainValidationError.self) {
            try executor.executeRoll(expression: "not_a_dice_expr", label: "无效输入")
        }
        #expect(throws: DomainValidationError.self) {
            try executor.executeRecordChronicle(title: "\n\t", summary: "应被拒绝")
        }

        // 4. 合法编年记入与捷径即时建团可成功落库
        let chronReport = try executor.executeRecordChronicle(title: "城门火炬骤熄", summary: "全城雾起", isMilestone: true)
        #expect(chronReport.campaignTitle == "法典之城")
        let startReport = try executor.executeSessionLifecycle(action: .startOrResume, sessionTitle: "捷径临时团")
        #expect(startReport.newStatus == .running)
        let concludeReport = try executor.executeSessionLifecycle(action: .conclude)
        #expect(concludeReport.newStatus == .concluded)
    }

    // MARK: - 6. WidgetAndLiveActivitySyncObserver 事件驱动灵动岛状态流转

    @Test("WidgetAndLiveActivitySyncObserver 驱动灵动岛从开团、战斗切换、回切至过期回收全链路")
    func testLiveActivitySyncObserverEndToEndLifecycle() async throws {
        let dir = try makeIsolatedDirectory(tag: "LiveSync")
        defer { try? FileManager.default.removeItem(at: dir) }

        let container = AppContainer(environmentMode: .inMemoryTesting, skipOnboardingOverride: true)
        let fakeController = InMemoryLiveActivityController()
        let observer = WidgetAndLiveActivitySyncObserver(
            eventBus: container.eventBus,
            snapshotStore: SharedWidgetSnapshotStore(baseDirectoryURL: dir),
            liveActivityController: fakeController,
            campaignRepository: container.campaignRepository,
            sessionRepository: container.sessionRepository,
            characterRepository: container.characterRepository,
            questRepository: container.questRepository,
            chronicleRepository: container.chronicleRepository,
            diceRollRepository: container.diceRollRepository,
            encounterRepository: container.encounterRepository,
            npcRepository: container.npcRepository,
            factionRepository: container.factionRepository,
            themeManager: container.themeManager,
            isTestingEnvironment: true
        )
        _ = observer

        let camp = Campaign(title: "雾海星港")
        try container.campaignRepository.saveCampaign(camp)

        let t0 = Date(timeIntervalSince1970: 1_700_500_000)
        var session = SessionLog(campaignId: camp.id, sessionNumber: 4, title: "深潜钟塔")
        let scene = SessionSceneEntry(orderIndex: 0, title: "水底拱门", moodTag: .exploration)
        session = SessionTimingAndSceneEngine.addScene(scene, to: session, at: t0)
        session = SessionTimingAndSceneEngine.startSession(session, at: t0)
        session.runtimeProfile.preferredLiveActivityModeRaw = LiveActivityDisplayMode.combat.rawValue
        try container.sessionRepository.saveSession(session)

        // 先插入一场激活中的遭遇（turnActive），灵动岛应处于 combat 模式
        let encId = UUID()
        let unit = CombatantEntry(
            encounterId: encId,
            displayName: "沈砚舟",
            side: .party,
            initiativeScore: 18,
            currentHP: 20,
            maxHP: 22
        )
        var encounter = CombatEncounter(
            id: encId,
            campaignId: camp.id,
            sessionId: session.id,
            title: "沉没教堂遭遇",
            status: .active,
            currentRound: 1,
            combatants: [unit],
            phase: .turnActive
        )
        try container.encounterRepository.saveEncounter(encounter)

        container.eventBus.publish(.sessionRuntimeStateChanged(sessionId: session.id, campaignId: camp.id, from: .preparing, to: .running))
        try await Task.sleep(nanoseconds: 60_000_000)

        #expect(fakeController.activeSessionIds.contains(session.id))
        #expect(fakeController.currentDisplayModes[session.id] == .combat)
        #expect(fakeController.activePayloads[session.id]?.state.activeCombatantName == "沈砚舟")

        // 结束战斗后，灵动岛应自动切回 .session 模式
        encounter.phase = .concluded
        encounter.status = .resolved
        try container.encounterRepository.saveEncounter(encounter)
        container.eventBus.publish(.encounterPhaseChanged(encounterId: encId, from: .turnActive, to: .concluded))
        try await Task.sleep(nanoseconds: 60_000_000)

        #expect(fakeController.currentDisplayModes[session.id] == .session)

        // 结束 Session 并归档后，灵动岛应被自动清理回收
        var ended = SessionTimingAndSceneEngine.concludeSession(session, at: t0.addingTimeInterval(1800))
        ended = SessionTimingAndSceneEngine.archiveSession(ended, at: t0.addingTimeInterval(1850))
        try container.sessionRepository.saveSession(ended)
        container.eventBus.publish(.sessionWrappedUp(sessionId: session.id, campaignId: camp.id, totalMinutes: 30))
        try await Task.sleep(nanoseconds: 60_000_000)

        #expect(!fakeController.activeSessionIds.contains(session.id))
        #expect(fakeController.endedSessionIds.contains(session.id))
    }
}
