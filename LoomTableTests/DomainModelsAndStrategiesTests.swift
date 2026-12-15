//
//  DomainModelsAndStrategiesTests.swift
//  LoomTableTests
//
//  【职责说明】：验证领域实体边界计算、校验器、四大规则策略（d20/d100/五象/自订）及生命周期状态机。
//  【设计模式】：单元测试套件。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import Foundation
import Testing
@testable import LoomTable

@Suite("领域模型、规则策略与状态机测试")
struct DomainModelsAndStrategiesTests {

    @Test("经典奇幻 d20 策略修正值与熟练加值计算精确")
    func testClassicFantasyStrategy() {
        let strategy = ClassicFantasyRulesetStrategy()
        #expect(strategy.proficiencyBonus(forLevel: 1) == 2)
        #expect(strategy.proficiencyBonus(forLevel: 5) == 3)
        #expect(strategy.proficiencyBonus(forLevel: 9) == 4)
        #expect(strategy.proficiencyBonus(forLevel: 17) == 6)

        let strLow = AttributeEntry(key: "STR", label: "力量", score: 9)
        let dexHigh = AttributeEntry(key: "DEX", label: "敏捷", score: 17, bonusModifier: 1)
        #expect(strategy.numericModifier(for: strLow) == -1)
        #expect(strategy.formatAttributeEvaluation(for: strLow) == "-1")
        #expect(strategy.numericModifier(for: dexHigh) == 4)
        #expect(strategy.formatAttributeEvaluation(for: dexHigh) == "+4")
    }

    @Test("秘境调查 d100 策略半值与极难五分之一阈值计算")
    func testEldritchMysteryStrategy() {
        let strategy = EldritchMysteryRulesetStrategy()
        let powEntry = AttributeEntry(key: "POW", label: "意志", score: 65)
        #expect(strategy.numericModifier(for: powEntry) == 32)
        #expect(strategy.formatAttributeEvaluation(for: powEntry) == "半32 · 极13")
        #expect(strategy.defaultAttributes().count == 8)
    }

    @Test("叙事轻规五象策略星阶渲染")
    func testNarrativeStrategy() {
        let strategy = NarrativeFreeformRulesetStrategy()
        let entry = AttributeEntry(key: "INS", label: "洞察", score: 4)
        #expect(strategy.formatAttributeEvaluation(for: entry) == "✦✦✦✦✧")
    }

    @Test("角色生命值调整钳制与重伤状态判定")
    func testCharacterHealthBounds() {
        let base = Character(name: "测试旅者", maxHP: 20, currentHP: 12)
        let damaged = base.adjustingHP(by: -9)
        #expect(damaged.currentHP == 3)
        #expect(damaged.isCriticalCondition)
        #expect(!damaged.isDowned)

        let downed = base.adjustingHP(by: -99)
        #expect(downed.currentHP == 0)
        #expect(downed.isDowned)

        let overhealed = base.adjustingHP(by: 50)
        #expect(overhealed.currentHP == 20)
        #expect(!overhealed.isCriticalCondition)
    }

    @Test("DomainValidator 正确拦截非法输入")
    func testDomainValidatorRejections() {
        let emptyCampaign = Campaign(title: "   ")
        #expect(throws: DomainValidationError.self) {
            try DomainValidator.validate(emptyCampaign)
        }

        let missingCustomName = Campaign(title: "无名自订", rulesetKind: .custom, customRulesetName: "")
        #expect(throws: DomainValidationError.self) {
            try DomainValidator.validate(missingCustomName)
        }

        let emptyCharacter = Character(name: "")
        #expect(throws: DomainValidationError.self) {
            try DomainValidator.validate(emptyCharacter)
        }

        let emptySession = SessionLog(campaignId: UUID(), sessionNumber: 1, title: "  ")
        #expect(throws: DomainValidationError.self) {
            try DomainValidator.validate(emptySession)
        }
    }

    @Test("战役与团务生命周期状态机合法跃迁校验")
    func testLifecycleStateMachines() {
        let drafting = CampaignLifecycleStateFactory.state(for: .drafting)
        #expect(drafting.canTransition(to: .active))
        #expect(!drafting.canTransition(to: .concluded))

        let concluded = CampaignLifecycleStateFactory.state(for: .concluded)
        #expect(!concluded.allowsActivePlay)
        #expect(concluded.canTransition(to: .active))
        #expect(concluded.canTransition(to: .archived))

        let sealed = SessionLifecycleStateFactory.state(for: .sealed)
        #expect(sealed.isWaxSealed)
        #expect(sealed.nextPrimaryPhase == .recapped)
    }

    @Test("Onboarding 四幕状态机双向流转闭环")
    func testOnboardingStateFlow() {
        let s0 = OnboardingStateFactory.state(for: .astralAwakening)
        #expect(s0.previous() == nil)
        let s1 = s0.next()
        #expect(s1?.step == .universalRulesets)
        let s2 = s1?.next()
        #expect(s2?.step == .chooseTableSeat)
        let s3 = s2?.next()
        #expect(s3?.step == .igniteChronicle)
        #expect(s3?.isFinalStep == true)
        #expect(s3?.next() == nil)
        #expect(s3?.previous()?.step == .chooseTableSeat)
    }

    @Test("战斗遭遇先攻顺位排序算法精确")
    func testCombatEncounterOrdering() {
        let eid = UUID()
        let encounter = CombatEncounter(
            campaignId: UUID(),
            title: "测试先攻",
            combatants: [
                CombatantEntry(encounterId: eid, displayName: "B弓手", initiativeScore: 15, tieBreakerBonus: 2),
                CombatantEntry(encounterId: eid, displayName: "A法师", initiativeScore: 15, tieBreakerBonus: 4),
                CombatantEntry(encounterId: eid, displayName: "重甲兵", initiativeScore: 9, tieBreakerBonus: 0),
                CombatantEntry(encounterId: eid, displayName: "刺客", initiativeScore: 21, tieBreakerBonus: 5)
            ]
        )
        let ordered = encounter.orderedCombatants.map(\.displayName)
        #expect(ordered == ["刺客", "A法师", "B弓手", "重甲兵"])
    }
}
