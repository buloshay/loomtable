//
//  SessionRecapAndHandoutTests.swift
//  LoomTableTests
//
//  【职责说明】：验证收团纪要聚合引擎（掷骰/战斗/Wiki/编年史聚合）、脱敏玩家手卡隐私隔离、GM 私记火漆封存及 Step 6 地图钩子契约。
//  【设计模式】：单元测试套件。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import Foundation
import Testing
@testable import LoomTable

@Suite("收团纪要聚合、玩家手卡脱敏与私记封存测试")
struct SessionRecapAndHandoutTests {

    @Test("RecapAggregator 精确聚合本场掷骰、战斗、Wiki 变更与时间线笔记")
    func testRecapDigestAggregation() {
        let t0 = Date(timeIntervalSince1970: 1_700_020_000)
        let t1 = t0.addingTimeInterval(3600)
        let cid = UUID()
        var session = SessionLog(
            campaignId: cid,
            sessionNumber: 3,
            title: "钟塔决战",
            playedAt: t0,
            cliffhanger: "塔顶传来第二道号角声。"
        )
        session = SessionTimingAndSceneEngine.startSession(session, at: t0)
        session = SessionAttendanceAndAgendaEngine.appendTimelineNote(
            content: "队伍破译星钟密码。",
            category: .clueFound,
            isGMSecret: false,
            to: session,
            at: t0.addingTimeInterval(600)
        )
        session = SessionAttendanceAndAgendaEngine.appendTimelineNote(
            content: "真实幕后黑手是港口督察！",
            category: .gmSecret,
            isGMSecret: true,
            to: session,
            at: t0.addingTimeInterval(900)
        )
        session = SessionTimingAndSceneEngine.concludeSession(session, at: t1)

        let critRoll = DiceRoll(
            campaignId: cid,
            sessionId: session.id,
            rollerName: "沈砚舟",
            label: "奥秘破译",
            expression: "1d20+6",
            outcomes: [DieOutcome(dieKind: .d20, faceValue: 20)],
            modifier: 6,
            totalResult: 26,
            isCriticalSuccess: true,
            rolledAt: t0.addingTimeInterval(700)
        )
        let encounter = CombatEncounter(
            campaignId: cid,
            sessionId: session.id,
            title: "钟楼守卫阻击战",
            status: .resolved,
            currentRound: 4,
            updatedAt: t0.addingTimeInterval(1500),
            phase: .concluded
        )
        let npc = NPC(campaignId: cid, name: "布伦南", titleOrRole: "老钟匠", publicGoals: "护住星钟", secretAgenda: "暗中毁掉核心齿轮", isRevealedToPlayers: true, updatedAt: t0.addingTimeInterval(1200))
        let hiddenNPC = NPC(campaignId: cid, name: "黑袍线人", secretAgenda: "绝密暗桩", isRevealedToPlayers: false, updatedAt: t0.addingTimeInterval(1200))
        let quest = Quest(campaignId: cid, title: "重鸣外礁星钟", status: .active, objectives: [QuestObjective(title: "登塔", isCompleted: true)], updatedAt: t0.addingTimeInterval(1300))

        let digest = SessionRecapAggregatorEngine.buildRecapDigest(
            session: session,
            diceRolls: [critRoll],
            encounters: [encounter],
            npcs: [npc, hiddenNPC],
            locations: [],
            quests: [quest],
            items: [],
            factions: [],
            chronicleEvents: [],
            referenceDate: t1
        )

        #expect(digest.totalDurationSeconds == 3600)
        #expect(digest.totalDiceRolls == 1)
        #expect(digest.criticalSuccessHighlights.count == 1)
        #expect(digest.encounterSummaries.count == 1)
        #expect(digest.publicNoteSummaries.count == 1)
        #expect(digest.gmSecretNoteSummaries.count == 1)

        // 验证公开纪要文本与玩家手卡严禁包含任何 GM 私记或未公开 NPC
        let minutes = SessionRecapAggregatorEngine.composeMinutesMarkdown(from: digest, session: session)
        #expect(minutes.contains("队伍破译星钟密码"))
        #expect(!minutes.contains("港口督察"))

        let handout = SessionRecapAggregatorEngine.buildPlayerHandoutDraft(
            campaignTitle: "雾港星钟",
            session: session,
            digest: digest,
            npcs: [npc, hiddenNPC],
            quests: [quest],
            now: t1
        )
        let names = handout.npcUpdates.map { $0.npcName }
        #expect(names == ["布伦南"])
        #expect(!handout.storySynopsis.contains("港口督察"))
        #expect(handout.npcUpdates.allSatisfy { !$0.statusSummary.contains("暗中毁掉") })
        #expect(handout.questProgresses.first?.progressPercent == 100)
    }

    @Test("GM 私记封存正确归拢私密速记与 gmSecretNotes 并加盖火漆时间戳")
    func testSealGMPrivateArchive() {
        let now = Date(timeIntervalSince1970: 1_700_030_000)
        var session = SessionLog(
            campaignId: UUID(),
            sessionNumber: 1,
            title: "暗流",
            gmSecretNotes: "卡蜜拉已收买港口守备长。"
        )
        session = SessionAttendanceAndAgendaEngine.appendTimelineNote(
            content: "玩家未发现暗门后的第二条地道。",
            category: .gmSecret,
            isGMSecret: true,
            to: session,
            at: now
        )
        let sealed = SessionRecapAggregatorEngine.sealGMPrivateArchive(for: session, at: now)
        #expect(sealed.runtimeProfile.wrapUpArchive.isGMSecretArchiveSealed)
        #expect(sealed.runtimeProfile.wrapUpArchive.gmSecretSealedAt == now)
        #expect(sealed.runtimeProfile.wrapUpArchive.archivedPrivateNotesDigest.contains("卡蜜拉"))
        #expect(sealed.runtimeProfile.wrapUpArchive.archivedPrivateNotesDigest.contains("第二条地道"))
    }
}
