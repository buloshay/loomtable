//
//  RestAndVitalityEngine.swift
//  LoomTable
//
//  【职责说明】：管理临时 HP 护盾吸收、死亡豁免计数、短休消耗生命骰回血以及长休全量状态恢复结算。
//  【设计模式】：无状态领域服务 (Domain Service)。
//  【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)。
//

import Foundation

/// 【职责说明】：描述一次短休或长休的完整结算报告（更新后角色、生命回复量、恢复的资源名及记录的骰录）。
/// 【设计模式】：不可变结果 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct RestSettlementResult: Sendable, Equatable {
    public let updatedCharacter: Character
    public let isLongRest: Bool
    public let hpRestored: Int
    public let hitDiceSpentCount: Int
    public let hitDiceRecoveredCount: Int
    public let restoredPoolNames: [String]
    public let summaryText: String
    public let diceRollRecord: DiceRoll?
}

/// 【职责说明】：角色生命韧性、伤害吸收与休息恢复调度引擎。
/// 【设计模式】：无状态领域服务 (Domain Service)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum RestAndVitalityEngine {

    /// 【业务意图】：安全施加伤害（优先扣减临时 HP 护盾，多余伤害扣减当前 HP 并同步重伤状态）。
    public static func applyDamage(_ amount: Int, to character: Character) -> Character {
        let damage = max(0, amount)
        guard damage > 0 else { return character }
        var copy = character
        if copy.temporaryHP > 0 {
            let absorbed = min(copy.temporaryHP, damage)
            copy.temporaryHP -= absorbed
            let remaining = damage - absorbed
            copy.currentHP = max(0, copy.currentHP - remaining)
        } else {
            copy.currentHP = max(0, copy.currentHP - damage)
        }
        if copy.currentHP > 0 {
            copy.vitality.deathSaveSuccesses = 0
            copy.vitality.deathSaveFailures = 0
        }
        copy.updatedAt = Date()
        return copy
    }

    /// 【业务意图】：治疗角色生命值（若由 0 HP 恢复则清零死亡豁免计数器）。
    public static func applyHealing(_ amount: Int, to character: Character) -> Character {
        let heal = max(0, amount)
        guard heal > 0 else { return character }
        var copy = character
        copy.currentHP = min(copy.maxHP, copy.currentHP + heal)
        if copy.currentHP > 0 {
            copy.vitality.deathSaveSuccesses = 0
            copy.vitality.deathSaveFailures = 0
        }
        copy.updatedAt = Date()
        return copy
    }

    /// 【业务意图】：设置临时生命护盾（按桌规取当前与新值的较高者或累加覆盖）。
    public static func setTemporaryHP(_ value: Int, on character: Character) -> Character {
        var copy = character
        copy.temporaryHP = max(0, value)
        copy.updatedAt = Date()
        return copy
    }

    /// 【业务意图】：记录一次死亡豁免结果（成功或失败，各钳制在 0...3）。
    public static func recordDeathSave(success: Bool, on character: Character) -> Character {
        var copy = character
        if success {
            copy.vitality.deathSaveSuccesses = min(3, copy.vitality.deathSaveSuccesses + 1)
        } else {
            copy.vitality.deathSaveFailures = min(3, copy.vitality.deathSaveFailures + 1)
        }
        copy.updatedAt = Date()
        return copy
    }

    /// 【业务意图】：重置死亡豁免计数。
    public static func resetDeathSaves(on character: Character) -> Character {
        var copy = character
        copy.vitality.deathSaveSuccesses = 0
        copy.vitality.deathSaveFailures = 0
        copy.updatedAt = Date()
        return copy
    }

    /// 【业务意图】：执行短休结算——消耗指定数量生命骰（可随机投掷或传入确定性骰面用于测试），回复生命值与短休资源。
    /// - Parameters:
    ///   - character: 休整前角色。
    ///   - hitDiceToSpend: 计划消耗的生命骰颗数。
    ///   - presetRolls: 可选预置骰面值（用于确定性单元测试；为 nil 时按职业生命骰真实随机）。
    ///   - strategy: 当前规则策略（用于取体质调整值）。
    public static func performShortRest<R: RandomNumberGenerator>(
        on character: Character,
        hitDiceToSpend: Int,
        presetRolls: [Int]? = nil,
        strategy: any IRulesetStrategy,
        using rng: inout R
    ) -> RestSettlementResult {
        var copy = character
        let availableDice = copy.vitality.remainingHitDice(forLevel: copy.levelOrTier)
        let spendCount = max(0, min(hitDiceToSpend, availableDice))
        let dieKind = copy.vitality.hitDieKind
        let conMod = CharacterCombatCalculator.attributeModifier(for: "CON", in: copy, strategy: strategy)

        var outcomes: [DieOutcome] = []
        var totalHealed = 0

        for idx in 0..<spendCount {
            let face: Int
            if let presetRolls, presetRolls.indices.contains(idx) {
                face = max(1, min(dieKind.rawValue, presetRolls[idx]))
            } else {
                face = Int.random(in: 1...dieKind.rawValue, using: &rng)
            }
            outcomes.append(DieOutcome(dieKind: dieKind, faceValue: face))
            totalHealed += max(1, face + conMod)
        }

        let oldHP = copy.currentHP
        if spendCount > 0 {
            copy.vitality.hitDiceSpent += spendCount
            copy.currentHP = min(copy.maxHP, copy.currentHP + totalHealed)
        }
        let actualHPGained = copy.currentHP - oldHP

        // 恢复标记为短休的职业资源池
        var restoredPools: [String] = []
        copy.resourcePools = copy.resourcePools.map { pool in
            if pool.recoveryCadence.contains("短休") || pool.recoveryCadence.contains("小憩") {
                if pool.currentValue < pool.maximumValue {
                    restoredPools.append(pool.name)
                }
                return ResourcePool(
                    id: pool.id,
                    name: pool.name,
                    currentValue: pool.maximumValue,
                    maximumValue: pool.maximumValue,
                    recoveryCadence: pool.recoveryCadence
                )
            }
            return pool
        }

        // 若为短休契约施法者（如渊誓契约师），短休同步恢复契约法术位
        if copy.spellbook.recoversSlotsOnShortRest {
            let beforeSlots = copy.spellbook.slotPools.reduce(0) { $0 + $1.currentSlots }
            copy = SpellcastingEngine.restoreSlots(on: copy, isLongRest: false)
            let afterSlots = copy.spellbook.slotPools.reduce(0) { $0 + $1.currentSlots }
            if afterSlots > beforeSlots {
                restoredPools.append("契约法术位")
            }
        }

        let summary: String
        if spendCount > 0 {
            summary = "短休消耗 \(spendCount)\(dieKind.label)，回复 +\(actualHPGained) HP"
        } else if !restoredPools.isEmpty {
            summary = "短休恢复了 \(restoredPools.joined(separator: "、"))"
        } else {
            summary = "完成短休整备"
        }
        copy.vitality.lastRestSummary = summary
        copy.updatedAt = Date()

        let rollRecord: DiceRoll? = spendCount > 0 ? DiceRoll(
            campaignId: copy.campaignId,
            characterId: copy.id,
            rollerName: copy.name,
            label: "短休生命骰回复",
            expression: "\(spendCount)\(dieKind.label)\(conMod >= 0 ? "+\(conMod * spendCount)" : "\(conMod * spendCount)")",
            mode: .normal,
            outcomes: outcomes,
            modifier: conMod * spendCount,
            totalResult: totalHealed
        ) : nil

        return RestSettlementResult(
            updatedCharacter: copy,
            isLongRest: false,
            hpRestored: actualHPGained,
            hitDiceSpentCount: spendCount,
            hitDiceRecoveredCount: 0,
            restoredPoolNames: restoredPools,
            summaryText: summary,
            diceRollRecord: rollRecord
        )
    }

    /// 【业务意图】：使用系统随机源执行短休结算。
    public static func performShortRest(
        on character: Character,
        hitDiceToSpend: Int,
        presetRolls: [Int]? = nil,
        strategy: any IRulesetStrategy
    ) -> RestSettlementResult {
        var rng = SystemRandomNumberGenerator()
        return performShortRest(
            on: character,
            hitDiceToSpend: hitDiceToSpend,
            presetRolls: presetRolls,
            strategy: strategy,
            using: &rng
        )
    }

    /// 【业务意图】：执行长休结算——恢复全额 HP、意志、全部法术位、全部资源池、半数生命骰并降低 1 阶力竭。
    public static func performLongRest(on character: Character) -> RestSettlementResult {
        var copy = character
        let oldHP = copy.currentHP
        copy.currentHP = copy.maxHP
        copy.temporaryHP = 0
        copy.willpowerCurrent = copy.willpowerMax
        copy.vitality.deathSaveSuccesses = 0
        copy.vitality.deathSaveFailures = 0

        if copy.vitality.exhaustionLevel > 0 {
            copy.vitality.exhaustionLevel -= 1
        }

        // 恢复至少一半最大生命骰（向下取整，最少 1 颗）
        let maxRecovery = max(1, copy.levelOrTier / 2)
        let actualRecoveredHitDice = min(copy.vitality.hitDiceSpent, maxRecovery)
        copy.vitality.hitDiceSpent = max(0, copy.vitality.hitDiceSpent - actualRecoveredHitDice)

        // 恢复全部法术位并取消专注
        copy = SpellcastingEngine.restoreSlots(on: copy, isLongRest: true)

        var restoredPools: [String] = []
        copy.resourcePools = copy.resourcePools.map { pool in
            if pool.currentValue < pool.maximumValue {
                restoredPools.append(pool.name)
            }
            return ResourcePool(
                id: pool.id,
                name: pool.name,
                currentValue: pool.maximumValue,
                maximumValue: pool.maximumValue,
                recoveryCadence: pool.recoveryCadence
            )
        }

        let hpRestored = copy.currentHP - oldHP
        let summary = "完成长休：HP 回满（+\(hpRestored)）、恢复 \(actualRecoveredHitDice) 枚生命骰及全额法术位/资源"
        copy.vitality.lastRestSummary = summary
        copy.updatedAt = Date()

        return RestSettlementResult(
            updatedCharacter: copy,
            isLongRest: true,
            hpRestored: hpRestored,
            hitDiceSpentCount: 0,
            hitDiceRecoveredCount: actualRecoveredHitDice,
            restoredPoolNames: restoredPools,
            summaryText: summary,
            diceRollRecord: nil
        )
    }
}
