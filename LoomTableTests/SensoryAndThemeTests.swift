//
//  SensoryAndThemeTests.swift
//  LoomTableTests
//
//  【职责说明】：验证多感官引擎策略调度与开关控制、主题抽象工厂切换、原型模板库以及内存/排序策略。
//  【设计模式】：单元测试套件。
//  【设计原则】：遵循里氏替换原则 (LSP) 与单一职责原则 (SRP)。
//

import Foundation
import Testing
@testable import LoomTable

@MainActor
private final class MockTactileRecorder: ITactileEngine {
    var triggeredCues: [SensoryCue] = []
    func triggerHaptic(using profile: any ISensoryProfileStrategy) {
        triggeredCues.append(profile.cue)
    }
}

@MainActor
private final class MockAcousticRecorder: IAcousticEngine {
    var playedCues: [SensoryCue] = []
    func playAcousticCue(using profile: any ISensoryProfileStrategy) {
        playedCues.append(profile.cue)
    }
}

@Suite("多感官引擎、抽象主题工厂与排序策略测试")
@MainActor
struct SensoryAndThemeTests {

    @Test("SensoryFeedbackDispatcher 遵循触觉与声学独立开关配置")
    func testSensoryDispatcherSwitches() {
        let tactile = MockTactileRecorder()
        let acoustic = MockAcousticRecorder()
        let dispatcher = SensoryFeedbackDispatcher(
            tactileEngine: tactile,
            acousticEngine: acoustic,
            hapticsEnabled: true,
            soundEnabled: false
        )

        dispatcher.dispatch(.brassLatch)
        #expect(tactile.triggeredCues == [.brassLatch])
        #expect(acoustic.playedCues.isEmpty)

        dispatcher.setSoundEnabled(true)
        dispatcher.setHapticsEnabled(false)
        dispatcher.dispatch(.waxSealStamp)
        #expect(tactile.triggeredCues == [.brassLatch])
        #expect(acoustic.playedCues == [.waxSealStamp])
    }

    @Test("SensoryProfileRegistry 覆盖全部六种物理材质且增益处于安全区")
    func testSensoryProfilesSafetyBounds() {
        let registry = SensoryProfileRegistry()
        for cue in SensoryCue.allCases {
            let profile = registry.strategy(for: cue)
            #expect(profile.cue == cue)
            #expect(profile.hapticIntensity >= 0 && profile.hapticIntensity <= 1.0)
            #expect(profile.acousticGain > 0 && profile.acousticGain <= 0.35)
            #expect(profile.soundDurationSeconds > 0 && profile.soundDurationSeconds <= 0.5)
        }
    }

    @Test("ArcaneThemeManager 双主题工厂切换保持对比度契约")
    func testThemeFactorySwitching() {
        let manager = ArcaneThemeManager(initialMode: .midnightAtlas)
        #expect(manager.theme.mode == .midnightAtlas)
        #expect(manager.theme.colorScheme == .dark)

        let toggled = manager.toggleMode()
        #expect(toggled == .candlelightParchment)
        #expect(manager.theme.mode == .candlelightParchment)
        #expect(manager.theme.colorScheme == .light)
    }

    @Test("战役与角色排序策略输出顺序确定")
    func testCatalogSortStrategies() {
        let now = Date()
        let c1 = Campaign(title: "乙", createdAt: now.addingTimeInterval(-100), updatedAt: now.addingTimeInterval(-100))
        let c2 = Campaign(title: "甲", createdAt: now, updatedAt: now)

        let byTitle = CampaignSortOption.titleAscending.sort([c1, c2])
        #expect(byTitle.map(\.title) == ["甲", "乙"])

        let byRecent = CampaignSortOption.recentActivity.sort([c1, c2])
        #expect(byRecent.first?.title == "甲")

        let chLow = Character(name: "伤员", levelOrTier: 2, maxHP: 20, currentHP: 4)
        let chHigh = Character(name: "满血老兵", levelOrTier: 5, maxHP: 40, currentHP: 40)

        #expect(CharacterSortOption.lowestHealthFirst.sort([chHigh, chLow]).first?.name == "伤员")
        #expect(CharacterSortOption.levelDescending.sort([chLow, chHigh]).first?.name == "满血老兵")
    }

    @Test("InMemory 仓储与 SwiftData 仓储级联语义等价 (LSP)")
    func testInMemoryRepositoriesLSPParity() throws {
        let store = InMemoryAtlasStore()
        let campRepo = InMemoryCampaignRepository(store: store)
        let charRepo = InMemoryCharacterRepository(store: store)
        let sessRepo = InMemorySessionLogRepository(store: store)

        let cid = UUID()
        try campRepo.saveCampaign(Campaign(id: cid, title: "内存校验战役"))
        let char = Character(campaignId: cid, name: "林间游侠")
        try charRepo.saveCharacter(char)
        try sessRepo.saveSession(SessionLog(campaignId: cid, sessionNumber: 1, title: "第一幕"))

        try campRepo.deleteCampaign(id: cid)
        #expect(try sessRepo.fetchSessions(campaignId: cid).isEmpty)
        #expect(try charRepo.fetchCharacter(id: char.id)?.campaignId == nil)
    }

    @Test("原创角色原型模板库覆盖所有规则流派且数值合法")
    func testArchetypeTemplateLibraryValidity() {
        let templates = CharacterArchetypeTemplateLibrary.allTemplates
        #expect(templates.count >= 6)
        for tpl in templates {
            #expect(!tpl.title.isEmpty)
            #expect(tpl.baseHP >= 1)
            #expect(tpl.armorOrDefense >= 0)
        }
    }
}
