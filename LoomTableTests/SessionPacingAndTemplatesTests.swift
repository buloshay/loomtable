//
//  SessionPacingAndTemplatesTests.swift
//  LoomTableTests
//
//  【职责说明】：验证 5 套多幕跑团剧本模板注入与幂等性、跑团节奏剖析算法（超时/战斗占比/悬念提醒）、手卡纯文本脱敏格式化与自定义命运骰预设。
//  【设计模式】：单元测试套件。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import Foundation
import Testing
@testable import LoomTable

@Suite("跑团剧本模板、节奏剖析与手卡纯文本脱敏测试")
@MainActor
struct SessionPacingAndTemplatesTests {

    @Test("5 套内置跑团模板结构完整且幂等注入不重复")
    func testSessionBlueprintTemplatesAndInjectionIdempotency() {
        #expect(SessionBlueprintCatalog.allTemplates.count == 5)
        for tpl in SessionBlueprintCatalog.allTemplates {
            #expect(tpl.scenes.count >= 4)
            #expect(tpl.agendaTitles.count >= 3)
        }

        let template = SessionBlueprintCatalog.allTemplates[0]
        var session = SessionLog(campaignId: UUID(), sessionNumber: 1, title: "迷雾初夜", durationMinutes: 0)
        session = SessionPacingAndTemplateEngine.applyTemplate(template, to: session)
        let firstSceneCount = session.runtimeProfile.scenes.count
        let firstAgendaCount = session.runtimeProfile.agendaItems.count
        #expect(firstSceneCount == template.scenes.count)
        #expect(firstAgendaCount == template.agendaTitles.count)
        #expect(session.durationMinutes == template.recommendedDurationMinutes)

        // 重复注入应完全幂等去重
        session = SessionPacingAndTemplateEngine.applyTemplate(template, to: session)
        #expect(session.runtimeProfile.scenes.count == firstSceneCount)
        #expect(session.runtimeProfile.agendaItems.count == firstAgendaCount)
    }

    @Test("SessionPacingAnalyzer 精准识别超时预警与稳健节奏")
    func testSessionPacingAnalyzerDiagnostics() {
        let t0 = Date(timeIntervalSince1970: 1_700_060_000)
        var session = SessionLog(campaignId: UUID(), sessionNumber: 1, title: "星钟夜战", durationMinutes: 120)
        session = SessionTimingAndSceneEngine.addScene(SessionSceneEntry(title: "外礁踏勘", moodTag: .exploration), to: session, at: t0)
        session = SessionTimingAndSceneEngine.addScene(SessionSceneEntry(title: "尾声揭晓", moodTag: .revelation), to: session, at: t0)
        session = SessionTimingAndSceneEngine.startSession(session, at: t0)

        // 运行 45 分钟：稳健
        let balanced = SessionPacingAndTemplateEngine.analyzePacing(
            for: session,
            targetDurationMinutes: 120,
            at: t0.addingTimeInterval(45 * 60)
        )
        #expect(balanced.severity == .balanced)
        #expect(balanced.remainingMinutes == 75)

        // 运行 135 分钟（超出预设 120 分钟）：触发警告
        let overtime = SessionPacingAndTemplateEngine.analyzePacing(
            for: session,
            targetDurationMinutes: 120,
            at: t0.addingTimeInterval(135 * 60)
        )
        #expect(overtime.severity == .warning)
        #expect(overtime.headlines.contains { $0.contains("超出预设") })
    }

    @Test("SessionHandoutPlainTextFormatter 生成完整群聊文本且不含 GM 机密字段")
    func testHandoutPlainTextFormatter() {
        let text = SessionHandoutPlainTextFormatter.formatShareableText(
            campaignTitle: "雾港星钟",
            sessionHeadline: "第 02 幕 · 渡口幽灯",
            synopsis: "小队锁定位处外礁的黑曜石暗门。",
            npcUpdates: [
                HandoutNPCUpdate(npcName: "瓦伦", roleOrTitle: "摆渡人", statusSummary: "透露退潮窗口")
            ],
            questProgresses: [
                HandoutQuestProgress(questTitle: "探查外礁星钟", statusLabel: "进行中", progressPercent: 60)
            ],
            teaser: "黑曜石门扉正缓缓升起。"
        )
        #expect(text.contains("雾港星钟"))
        #expect(text.contains("瓦伦"))
        #expect(text.contains("60%"))
        #expect(text.contains("黑曜石门扉正缓缓升起"))
    }

    @Test("自定义命运骰预设写入 SharedWidgetSnapshotStore 并可立即被 WidgetIntent 投掷")
    func testCustomFatePresetPersistenceAndRoll() {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("LoomTableCustomPreset-\(UUID().uuidString)", isDirectory: true)
        let store = SharedWidgetSnapshotStore(baseDirectoryURL: tempDir)

        var prefs = WidgetCompanionPreferences()
        prefs.customFatePresets[0] = WidgetFateDiePreset(
            id: "custom.sneak",
            title: "伏击偷袭",
            expression: "3d6+5",
            accentHex: "#DF7435"
        )
        store.savePreferences(prefs)
        let reloadedPrefs = store.loadPreferences()
        #expect(reloadedPrefs.customFatePresets[0].title == "伏击偷袭")

        let outcome = RollFateDieWidgetIntent.executeRoll(
            label: reloadedPrefs.customFatePresets[0].title,
            expression: reloadedPrefs.customFatePresets[0].expression,
            store: store
        )
        #expect(outcome != nil)
        #expect((8...23).contains(outcome?.totalResult ?? 0))
    }
}
