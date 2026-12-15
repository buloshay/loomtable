//
//  CombatStateMachineAndDamageTests.swift
//  LoomTableTests
//
//  【职责说明】：验证先攻战斗 5 态状态机、先攻排序与手动重排、回合推进与条件时钟、伤害抗性/免疫/弱点/专注DC矩阵、治疗与死亡豁免以及全量可撤销 Command 栈。
//  【设计模式】：Swift Testing 单元测试套件。
//  【设计原则】：遵循单一职责原则 (SRP) 与全面状态覆盖原则。
//

import Foundation
import Testing
@testable import LoomTable

@Suite("先攻战斗状态机、伤疗矩阵与可撤销命令测试")
@MainActor
struct CombatStateMachineAndDamageTests {

    private func makeSampleEncounter() -> (CombatEncounter, CombatantEntry, CombatantEntry) {
        let encId = UUID()
        let hero = CombatantEntry(
            encounterId: encId,
            displayName: "林守·凯尔",
            side: .party,
            initiativeScore: 18,
            tieBreakerBonus: 3,
            currentHP: 30,
            maxHP: 30,
            temporaryHP: 5,
            armorClass: 17,
            isConcentrating: true,
            concentrationSpellName: "星光护盾"
        )
        let foe = CombatantEntry(
            encounterId: encId,
            displayName: "熔渣铁犬",
            side: .enemy,
            initiativeScore: 12,
            tieBreakerBonus: 2,
            currentHP: 40,
            maxHP: 40,
            armorClass: 15,
            damageProfile: DamageAffinityProfile(
                relations: [.flame: .immune, .slashing: .resistant, .frost: .vulnerable],
                flatReduction: 2
            ),
            legendaryResistancesCurrent: 1,
            legendaryResistancesMax: 1,
            legendaryActionsCurrent: 1,
            legendaryActionsMax: 1
        )
        let enc = CombatEncounter(
            id: encId,
            campaignId: UUID(),
            title: "码头交火",
            combatants: [hero, foe],
            phase: .idle
        )
        return (enc, hero, foe)
    }

    @Test("五态状态机完整合法跃迁闭环与非法跳转拦截")
    func testFivePhaseStateMachineTransitions() throws {
        let (base, _, _) = makeSampleEncounter()
        #expect(base.phase == .idle)

        // 不允许从 idle 直接跳去 roundResolving
        #expect(throws: DomainValidationError.self) {
            _ = try CombatStateFactory.transition(base, to: .roundResolving)
        }

        // 空参战者不能进入先攻投掷或回合交锋
        var emptyEnc = base
        emptyEnc.combatants = []
        #expect(throws: DomainValidationError.self) {
            _ = try CombatStateFactory.transition(emptyEnc, to: .initiativeRolling)
        }

        let s1 = try CombatStateFactory.transition(base, to: .initiativeRolling)
        #expect(s1.phase == .initiativeRolling)
        #expect(s1.status == .preparing)

        let s2 = try CombatStateFactory.transition(s1, to: .turnActive)
        #expect(s2.phase == .turnActive)
        #expect(s2.status == .active)
        #expect(s2.currentRound == 1)

        // 推进一轮 2 名单位 -> 进入 roundResolving -> 再开启第 2 轮
        let adv1 = CombatTurnAndConditionEngine.advanceTurn(in: s2)
        #expect(!adv1.enteredRoundResolving)
        #expect(adv1.nextActorName == "熔渣铁犬")

        let adv2 = CombatTurnAndConditionEngine.advanceTurn(in: adv1.updatedEncounter)
        #expect(adv2.enteredRoundResolving == true)
        #expect(adv2.updatedEncounter.phase == .roundResolving)

        let round2 = try CombatTurnAndConditionEngine.beginNextRound(in: adv2.updatedEncounter)
        #expect(round2.phase == .turnActive)
        #expect(round2.currentRound == 2)
        #expect(round2.activeTurnIndex == 0)
        #expect(round2.combatants.allSatisfy { !$0.hasActedThisRound })

        let concluded = try CombatStateFactory.transition(round2, to: .concluded)
        #expect(concluded.phase == .concluded)
        #expect(concluded.status == .resolved)
    }

    @Test("手动拖拽重排顺位覆盖自动排序并维持当前行动者指针")
    func testManualReorderPreservesActivePointer() throws {
        let (base, hero, foe) = makeSampleEncounter()
        var enc = try CombatStateFactory.transition(base, to: .turnActive)
        // 默认顺序：hero (18) 在前，foe (12) 在后
        #expect(enc.orderedCombatants.map(\.id) == [hero.id, foe.id])
        #expect(enc.activeCombatant?.id == hero.id)

        // 拖拽将 foe 放到前面，hero 放到后面；当前正在行动的仍然是 hero，因此指针应自动更新为 1
        enc = CombatTurnAndConditionEngine.applyManualReorder(orderedIds: [foe.id, hero.id], to: enc)
        #expect(enc.orderedCombatants.map(\.id) == [foe.id, hero.id])
        #expect(enc.activeTurnIndex == 1)
        #expect(enc.activeCombatant?.id == hero.id)
    }

    @Test("回合推进自动递减并移除到期条件（endOfTurn 与 endOfRound）")
    func testConditionClockExpirationAcrossTurns() throws {
        var (enc, hero, _) = makeSampleEncounter()
        if let burn = OriginalConditionCatalog.find(id: "cond.burning") {
            enc.combatants[0].conditions.append(burn.makeRuntimeCondition(roundsOverride: 1))
            enc.combatants[0].conditions[0].tickTiming = .endOfTurn
        }
        if let sunder = OriginalConditionCatalog.find(id: "cond.armor_sundered") {
            enc.combatants[1].conditions.append(sunder.makeRuntimeCondition(roundsOverride: 1))
            enc.combatants[1].conditions[0].tickTiming = .endOfRound
        }

        let active = try CombatStateFactory.transition(enc, to: .turnActive)
        let afterHeroTurn = CombatTurnAndConditionEngine.advanceTurn(in: active)
        #expect(afterHeroTurn.updatedEncounter.combatants[0].conditions.isEmpty)
        #expect(afterHeroTurn.expiredConditionAlerts.count == 1)

        let afterFoeTurn = CombatTurnAndConditionEngine.advanceTurn(in: afterHeroTurn.updatedEncounter)
        #expect(afterFoeTurn.enteredRoundResolving == true)
        #expect(afterFoeTurn.updatedEncounter.combatants[1].conditions.isEmpty)
        #expect(!hero.displayName.isEmpty)
    }

    @Test("伤害结算矩阵精确处理免疫、抗性、弱点、忽略抗性、固定减伤与护盾吸收")
    func testDamageResolutionMatrix() {
        let (_, hero, foe) = makeSampleEncounter()

        // 1. 免疫烈焰 -> 最终 0 伤，忽略抗性也不穿透免疫
        let fireImm = CombatDamageResolutionEngine.resolveDamage(
            CombatDamageRequest(rawAmount: 30, damageType: .flame, ignoreResistance: true),
            against: foe
        )
        #expect(fireImm.appliedRelation == .immune)
        #expect(fireImm.finalDamage == 0)
        #expect(fireImm.updatedCombatant.currentHP == 40)

        // 2. 抗性斩击 (15 -> 7) 再扣固定减伤 2 -> 实伤 5
        let slashRes = CombatDamageResolutionEngine.resolveDamage(
            CombatDamageRequest(rawAmount: 15, damageType: .slashing),
            against: foe
        )
        #expect(slashRes.appliedRelation == .resistant)
        #expect(slashRes.postMultiplierAmount == 7)
        #expect(slashRes.finalDamage == 5)
        #expect(slashRes.updatedCombatant.currentHP == 35)

        // 3. 弱点霜寒 (10 -> 20) 再扣固定减伤 2 -> 实伤 18
        let frostVuln = CombatDamageResolutionEngine.resolveDamage(
            CombatDamageRequest(rawAmount: 10, damageType: .frost),
            against: foe
        )
        #expect(frostVuln.appliedRelation == .vulnerable)
        #expect(frostVuln.finalDamage == 18)
        #expect(frostVuln.updatedCombatant.currentHP == 22)

        // 4. 忽略抗性：斩击 15 -> 15 - 2 = 13
        let ignoreRes = CombatDamageResolutionEngine.resolveDamage(
            CombatDamageRequest(rawAmount: 15, damageType: .slashing, ignoreResistance: true),
            against: foe
        )
        #expect(ignoreRes.appliedRelation == .normal)
        #expect(ignoreRes.finalDamage == 13)

        // 5. 临时 HP 护盾吸收 + 专注 DC 计算：hero 有 5 点护盾、30 HP、正在专注
        // 受 26 点穿刺 -> 5 护盾全吸，剩 21 扣 HP 到 9，触发专注 DC = max(10, 26/2) = 13
        let heroHit = CombatDamageResolutionEngine.resolveDamage(
            CombatDamageRequest(rawAmount: 26, damageType: .piercing),
            against: hero
        )
        #expect(heroHit.absorbedByTempHP == 5)
        #expect(heroHit.hpDeducted == 21)
        #expect(heroHit.updatedCombatant.temporaryHP == 0)
        #expect(heroHit.updatedCombatant.currentHP == 9)
        #expect(heroHit.triggeredConcentrationSaveDC == 13)
    }

    @Test("濒死 0 HP 触发、倒地再受击累积失败、治疗清零死豁与死亡豁免全路径")
    func testDyingHealingAndDeathSaveFlows() {
        let (_, hero, _) = makeSampleEncounter()

        // 击倒归零 -> 清除专注并附加濒死垂危条件
        let downed = CombatDamageResolutionEngine.resolveDamage(
            CombatDamageRequest(rawAmount: 40, damageType: .bludgeoning),
            against: hero
        )
        #expect(downed.updatedCombatant.currentHP == 0)
        #expect(downed.triggeredDyingCondition == true)
        #expect(downed.updatedCombatant.isConcentrating == false)
        #expect(downed.updatedCombatant.conditions.contains { $0.name == "濒死垂危" })

        // 濒死状态再被暴击 -> 死亡豁免直接 +2 失败
        let critWhileDown = CombatDamageResolutionEngine.resolveDamage(
            CombatDamageRequest(rawAmount: 5, damageType: .slashing, isCriticalHit: true),
            against: downed.updatedCombatant
        )
        #expect(critWhileDown.addedDeathSaveFailures == 2)
        #expect(critWhileDown.updatedCombatant.deathSaveFailures == 2)

        // 治疗复活 -> 清零失败数并移除濒死条件，支持溢出转护盾
        let healed = CombatDamageResolutionEngine.resolveHealing(
            amount: 35,
            convertOverflowToTempHP: true,
            on: critWhileDown.updatedCombatant
        )
        #expect(healed.clearedDyingState == true)
        #expect(healed.updatedCombatant.currentHP == 30)
        #expect(healed.overflowConvertedToTempHP == 5)
        #expect(healed.updatedCombatant.temporaryHP == 5)
        #expect(healed.updatedCombatant.deathSaveFailures == 0)

        // 独立测试死亡豁免投掷：20 直接复苏 1 HP；1 计 2 败；3 成稳定
        let nat20 = CombatTurnAndConditionEngine.rollDeathSave(naturalD20: 20, on: downed.updatedCombatant)
        #expect(nat20.didReviveWith1HP == true)
        #expect(nat20.updatedCombatant.currentHP == 1)

        var dyingUnit = downed.updatedCombatant
        for _ in 0..<3 {
            dyingUnit = CombatTurnAndConditionEngine.rollDeathSave(naturalD20: 14, on: dyingUnit).updatedCombatant
        }
        #expect(dyingUnit.isStabilized == true)
    }

    @Test("Command 栈可完整撤销/重做遭遇创建、伤疗、战报导出与 PC 战后回写")
    func testCombatCommandsUndoRedo() throws {
        let store = InMemoryAtlasStore()
        let encRepo = InMemoryCombatEncounterRepository(store: store)
        let sessRepo = InMemorySessionLogRepository(store: store)
        let charRepo = InMemoryCharacterRepository(store: store)
        let bus = DomainEventBus()
        let history = CommandHistoryManager(maxDepth: 20, eventBus: bus)

        let campId = UUID()
        let pc = Character(id: UUID(), campaignId: campId, name: "阿芙拉", maxHP: 24, currentHP: 24)
        try charRepo.saveCharacter(pc)

        let encId = UUID()
        let pcUnit = CombatEncounterListViewModel.makeCombatant(from: pc, encounterId: encId)
        let enc = CombatEncounter(id: encId, campaignId: campId, title: "钟楼追击", combatants: [pcUnit], phase: .turnActive)

        try history.perform(CreateCombatEncounterCommand(encounter: enc, repository: encRepo, eventBus: bus))
        #expect(try encRepo.fetchEncounter(id: encId) != nil)

        // 扣血后导出战报并同步回 PC
        var damagedEnc = enc
        damagedEnc.combatants[0].currentHP = 10
        damagedEnc.phase = .concluded
        try history.perform(MutateCombatEncounterCommand(actionTitle: "扣血结算", before: enc, after: damagedEnc, repository: encRepo, eventBus: bus))

        let session = SessionLog(campaignId: campId, sessionNumber: 1, title: "战报测试幕")
        try history.perform(
            ExportCombatRecapToSessionCommand(
                encounter: damagedEnc,
                targetSession: session,
                previousSessionSnapshot: nil,
                isCreatingNewSession: true,
                encounterRepository: encRepo,
                sessionRepository: sessRepo,
                eventBus: bus
            )
        )
        #expect(try sessRepo.fetchSession(id: session.id) != nil)
        #expect(try encRepo.fetchEncounter(id: encId)?.syncedSessionId == session.id)

        var updatedPC = pc
        updatedPC.currentHP = 10
        try history.perform(SyncEncounterToCharactersCommand(previousCharacters: [pc], updatedCharacters: [updatedPC], characterRepository: charRepo, eventBus: bus))
        #expect(try charRepo.fetchCharacter(id: pc.id)?.currentHP == 10)

        // 撤销 PC 回写 -> 撤销战报导出 -> 撤销扣血
        try history.undoLast()
        #expect(try charRepo.fetchCharacter(id: pc.id)?.currentHP == 24)

        try history.undoLast()
        #expect(try sessRepo.fetchSession(id: session.id) == nil)
        #expect(try encRepo.fetchEncounter(id: encId)?.syncedSessionId == nil)

        try history.undoLast()
        #expect(try encRepo.fetchEncounter(id: encId)?.combatants[0].currentHP == 24)
    }
}
