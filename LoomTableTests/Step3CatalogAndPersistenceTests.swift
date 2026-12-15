//
//  Step3CatalogAndPersistenceTests.swift
//  LoomTableTests
//
//  【职责说明】：验证第 3 步原创内容库完整性（≥40 生物模板、≥20 条件、22 预设）、SwiftData 与 InMemory 双端扩展字段无损持久化（LSP）及 15 种多感官策略安全性。
//  【设计模式】：Swift Testing 单元测试套件。
//  【设计原则】：遵循单一职责原则 (SRP) 与里氏替换原则 (LSP)。
//

import Foundation
import Testing
@testable import LoomTable

@Suite("第 3 步原创内容库、双端持久化与多感官扩展测试")
@MainActor
struct Step3CatalogAndPersistenceTests {

    @Test("原创生物模板库 ≥40 种且 ID 唯一、数值合法、可双向转出遭遇单位与战役 NPC")
    func testBestiaryCatalogIntegrityAndConversions() {
        let creatures = BestiaryCatalog.allCreatures
        #expect(creatures.count >= 40)
        #expect(creatures.count == 44)

        let ids = Set(creatures.map(\.id))
        #expect(ids.count == creatures.count)

        let campId = UUID()
        let encId = UUID()
        for tpl in creatures {
            #expect(!tpl.name.isEmpty)
            #expect(tpl.maxHP >= 1)
            #expect(tpl.armorClass >= 5)
            #expect(!tpl.actions.isEmpty)

            let unit = tpl.makeCombatant(encounterId: encId, instanceIndex: 1)
            #expect(unit.templateId == tpl.id)
            #expect(unit.maxHP == tpl.maxHP)
            #expect(unit.legendaryResistancesMax == tpl.legendaryTier.resistanceCount)

            let npc = tpl.makeCampaignNPC(campaignId: campId)
            #expect(npc.campaignId == campId)
            #expect(npc.combatMaxHP == tpl.maxHP)
            #expect(npc.secretAgenda.contains(tpl.id))
        }

        // 推荐遭遇过滤可正常工作
        let recommended = BestiaryCatalog.recommendedEncounterTemplates(forAveragePartyLevel: 5)
        #expect(recommended.count == 4)
    }

    @Test("原创条件目录 ≥20 种，互斥校验与矩阵计算精确")
    func testConditionCatalogAndConflictMatrix() {
        let all = OriginalConditionCatalog.allConditions
        #expect(all.count >= 20)
        #expect(all.count == 24)
        #expect(Set(all.map(\.id)).count == all.count)

        let burning = OriginalConditionCatalog.find(id: "cond.burning")!
        let frosted = OriginalConditionCatalog.find(id: "cond.frosted")!
        let check = OriginalConditionCatalog.evaluateConflict(
            adding: frosted,
            against: [burning.makeRuntimeCondition()]
        )
        #expect(check.isBlocked == true)
        #expect(check.conflictingNames.contains("灼烧"))

        let paralyzed = OriginalConditionCatalog.find(id: "cond.paralyzed")!
        let matrix = OriginalConditionCatalog.evaluateMatrix(for: [paralyzed.makeRuntimeCondition()])
        #expect(matrix.cannotTakeActions == true)
        #expect(matrix.attackersHaveAdvantage == true)
        #expect(matrix.meleeHitsAreAutomaticCritical == true)
        #expect(matrix.effectiveSpeedMultiplier == 0)
    }

    @Test("内置 22 套掷骰预设全部可通过表达式解析器校验")
    func testBuiltInDicePresetsValidSyntax() throws {
        let presets = DicePresetCatalog.builtInPresets
        #expect(presets.count >= 20)
        let evaluator = StandardDiceExpressionEvaluator()
        for preset in presets {
            let parsed = try evaluator.parse(preset.expression, modeOverride: nil)
            #expect(!parsed.pools.isEmpty)
        }
    }

    @Test("SwiftData 与 InMemory 仓储对 DiceRoll 扩展、DicePreset 与 CombatEncounter 元数据往返无损 (LSP)")
    func testSwiftDataAndInMemoryStep3RoundTrip() throws {
        let container = try LoomTableSchema.makeModelContainer(inMemory: true)
        let context = container.mainContext
        let campRepo = SwiftDataCampaignRepository(context: context)
        let rollRepo = SwiftDataDiceRollRepository(context: context)
        let presetRepo = SwiftDataDicePresetRepository(context: context)
        let encRepo = SwiftDataCombatEncounterRepository(context: context)

        let camp = Campaign(title: "Step3 持久化检验战役")
        try campRepo.saveCampaign(camp)

        // 1. DicePreset 往返
        let preset = DicePreset(
            title: "龙息爆炎",
            subtitle: "自订测试",
            expression: "8d6",
            category: .damage,
            sceneTag: "测试",
            isFavorite: true,
            isBuiltIn: false
        )
        try presetRepo.savePreset(preset)
        let loadedPresets = try presetRepo.fetchAllPresets()
        #expect(loadedPresets.first?.title == "龙息爆炎")

        // 2. DiceRoll 含修正溯源与材质往返 + 多维过滤
        let roll = DiceRoll(
            campaignId: camp.id,
            rollerName: "沈砚舟",
            label: "星辉射线",
            expression: "1d20+7",
            outcomes: [DieOutcome(dieKind: .d20, faceValue: 20)],
            modifier: 7,
            totalResult: 27,
            isCriticalSuccess: true,
            sceneTag: "测试场景",
            modifierBreakdown: [DiceModifierTrace(label: "智力", value: 5, category: .attribute)],
            dieMaterial: .astralObsidian
        )
        try rollRepo.saveDiceRoll(roll)
        let filtered = try rollRepo.fetchDiceRolls(
            filter: DiceRollHistoryFilter(campaignId: camp.id, onlyCriticals: true)
        )
        #expect(filtered.count == 1)
        #expect(filtered[0].dieMaterial == .astralObsidian)
        #expect(filtered[0].modifierBreakdown.first?.label == "智力")

        // 3. CombatEncounter 含 5 态、编年日志、抗性矩阵与传奇抗性无损往返
        let encId = UUID()
        let boss = BestiaryCatalog.find(id: "cult.stellar_dragon_eclipse")!.makeCombatant(encounterId: encId)
        let enc = CombatEncounter(
            id: encId,
            campaignId: camp.id,
            title: "星骸古龙决战",
            status: .active,
            currentRound: 3,
            activeTurnIndex: 0,
            combatants: [boss],
            phase: .turnActive,
            combatLog: [CombatChronicleEntry(round: 3, actorName: "奥瑞克斯", kind: .legendary, message: "吐息准备")],
            turnTimerEnabled: true,
            turnTimerLimitSeconds: 90,
            difficultyRating: "致命危机"
        )
        try encRepo.saveEncounter(enc)
        let loadedEnc = try encRepo.fetchEncounter(id: encId)
        #expect(loadedEnc?.phase == .turnActive)
        #expect(loadedEnc?.turnTimerEnabled == true)
        #expect(loadedEnc?.turnTimerLimitSeconds == 90)
        #expect(loadedEnc?.combatLog.count == 1)
        #expect(loadedEnc?.combatants.first?.legendaryResistancesMax == 5)
        #expect(loadedEnc?.combatants.first?.damageProfile.relation(for: .starlight) == .immune)
    }

    @Test("全量 15 种多感官提示策略均处于增益与时长安全界内")
    func testAll15SensoryProfilesSafetyAndObserver() {
        let registry = SensoryProfileRegistry()
        #expect(SensoryCue.allCases.count == 15)
        for cue in SensoryCue.allCases {
            let profile = registry.strategy(for: cue)
            #expect(profile.cue == cue)
            #expect(profile.hapticIntensity >= 0 && profile.hapticIntensity <= 1.0)
            #expect(profile.acousticGain > 0 && profile.acousticGain <= 0.35)
            #expect(profile.soundDurationSeconds > 0 && profile.soundDurationSeconds <= 0.5)
        }
    }
}
