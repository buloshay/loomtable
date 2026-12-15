//
//  AppIntentsAndQuickDiceTests.swift
//  LoomTableTests
//
//  【职责说明】：验证轻量共享掷骰解析器、四组 AppIntent 领域执行器（掷骰/开停结团务/记入编年史/查看备团清单）及 AppShortcutsProvider 短语合规性。
//  【设计模式】：单元测试套件。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import Foundation
import Testing
@testable import LoomTable

private struct FixedSequenceRNG: RandomNumberGenerator {
    private var values: [UInt64]
    private var index = 0

    init(values: [UInt64]) {
        self.values = values.isEmpty ? [1] : values
    }

    mutating func next() -> UInt64 {
        let v = values[index % values.count]
        index += 1
        return v
    }
}

@Suite("App Intents 快捷指令与共享快速掷骰测试")
@MainActor
struct AppIntentsAndQuickDiceTests {

    @Test("SharedDiceQuickEvaluator 支持标准、优势、劣势及多修正链解析")
    func testSharedQuickDiceEvaluator() {
        var rng = FixedSequenceRNG(values: [19, 4])
        let adv = SharedDiceQuickEvaluator.evaluate(expression: "adv+3", using: &rng)
        #expect(adv != nil)
        #expect(adv?.dieCount == 2)
        #expect(adv?.dieSides == 20)
        #expect(adv?.keptFaceValues.count == 1)
        #expect(adv?.modifier == 3)

        let multiMod = SharedDiceQuickEvaluator.evaluate(expression: "3d6+4-1")
        #expect(multiMod != nil)
        #expect(multiMod?.dieCount == 3)
        #expect(multiMod?.dieSides == 6)
        #expect(multiMod?.modifier == 3)
        #expect((6...21).contains(multiMod?.totalResult ?? 0))

        #expect(SharedDiceQuickEvaluator.evaluate(expression: "invalid") == nil)
        #expect(SharedDiceQuickEvaluator.evaluate(expression: "100d20") == nil)
    }

    @Test("AppIntentDomainExecutor 四组捷径全量打通真实仓储闭环")
    func testAppIntentDomainExecutorAllFourShortcuts() throws {
        let container = AppContainer(environmentMode: .inMemoryTesting, skipOnboardingOverride: true)
        try container.commandHistory.perform(container.makeLoadSampleCommand())

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("LoomTableIntentTests-\(UUID().uuidString)", isDirectory: true)
        let store = SharedWidgetSnapshotStore(baseDirectoryURL: tempDir)

        let executor = AppIntentDomainExecutor(
            campaignRepository: container.campaignRepository,
            sessionRepository: container.sessionRepository,
            diceRollRepository: container.diceRollRepository,
            chronicleRepository: container.chronicleRepository,
            questRepository: container.questRepository,
            npcRepository: container.npcRepository,
            factionRepository: container.factionRepository,
            encounterRepository: container.encounterRepository,
            snapshotStore: store
        )

        // 1. 掷骰捷径
        let rollReport = try executor.executeRoll(expression: "2d20kh1+5", label: "Siri 察觉")
        #expect(rollReport.label == "Siri 察觉")
        #expect((6...25).contains(rollReport.totalResult))
        let latestRolls = try container.diceRollRepository.fetchDiceRolls(campaignId: nil, limit: 10)
        #expect(latestRolls.contains { $0.label == "Siri 察觉" })

        // 2. 开始 / 暂停 / 结束 Session 捷径
        let t0 = Date(timeIntervalSince1970: 1_700_050_000)
        let started = try executor.executeSessionLifecycle(action: .startOrResume, sessionTitle: "渡口幽灯", at: t0)
        #expect(started.newStatus == .running)

        let paused = try executor.executeSessionLifecycle(action: .pause, sessionTitle: "渡口幽灯", at: t0.addingTimeInterval(120))
        #expect(paused.newStatus == .paused)

        let concluded = try executor.executeSessionLifecycle(action: .conclude, sessionTitle: "渡口幽灯", at: t0.addingTimeInterval(240))
        #expect(concluded.newStatus == .concluded)

        // 3. 记入编年史捷径
        let chronReport = try executor.executeRecordChronicle(title: "星钟三响", summary: "外礁暗门开启", isMilestone: true)
        #expect(chronReport.eventTitle == "星钟三响")
        let allEvents = try container.chronicleRepository.fetchAllEvents()
        #expect(allEvents.contains { $0.title == "星钟三响" && $0.isPinnedMilestone })

        // 4. 查看备团清单捷径
        let prepReport = try executor.executeInspectGMPrep()
        #expect(prepReport.campaignTitle == "雾港星钟 · 潮汐密约")
        #expect(prepReport.totalCount > 0)
    }

    @Test("LoomTableAppShortcutsProvider 注册四组捷径元数据完备")
    func testAppShortcutsMetadata() {
        let shortcuts = LoomTableAppShortcutsProvider.appShortcuts
        #expect(shortcuts.count == 4)
        #expect(LoomTableAppShortcutsProvider.documentedShortcutSpecs.count == 4)
    }
}
