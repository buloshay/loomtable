//
//  CombatDamageResolutionEngine.swift
//  LoomTable
//
//  【职责说明】：执行先攻战斗中的完整伤害与治疗演算管线（免疫/抗性/弱点倍率、固定减伤、临时 HP 吸收、0 HP 濒死触发、专注检定 DC 计算与叙事摘要）。
//  【设计模式】：管道计算服务 (Pipeline Domain Service)。
//  【设计原则】：遵循单一职责原则 (SRP) 与纯函数确定性原则。
//

import Foundation

/// 【职责说明】：描述单次伤害请求的参数（原始伤害、伤害类型、是否暴击、来源名及是否忽略抗性）。
/// 【设计模式】：不可变参数值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CombatDamageRequest: Sendable, Equatable {
    public let rawAmount: Int
    public let damageType: CombatDamageType
    public let sourceName: String
    public let isCriticalHit: Bool
    public let ignoreResistance: Bool

    public init(
        rawAmount: Int,
        damageType: CombatDamageType,
        sourceName: String = "攻击",
        isCriticalHit: Bool = false,
        ignoreResistance: Bool = false
    ) {
        self.rawAmount = max(0, rawAmount)
        self.damageType = damageType
        self.sourceName = sourceName
        self.isCriticalHit = isCriticalHit
        self.ignoreResistance = ignoreResistance
    }
}

/// 【职责说明】：伤害结算后的逐步演算明细报告，供预览与编年日志共用。
/// 【设计模式】：不可变结果 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct DamageResolutionReport: Sendable, Equatable {
    public let updatedCombatant: CombatantEntry
    public let rawAmount: Int
    public let damageType: CombatDamageType
    public let appliedRelation: DamageRelationKind
    public let postMultiplierAmount: Int
    public let flatReducedAmount: Int
    public let finalDamage: Int
    public let absorbedByTempHP: Int
    public let hpDeducted: Int
    public let triggeredConcentrationSaveDC: Int?
    public let triggeredDyingCondition: Bool
    public let addedDeathSaveFailures: Int
    public let formulaBreakdown: String
    public let chronicleMessage: String
}

/// 【职责说明】：治疗/临时护盾结算明细报告。
/// 【设计模式】：不可变结果 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct HealingResolutionReport: Sendable, Equatable {
    public let updatedCombatant: CombatantEntry
    public let requestedAmount: Int
    public let actualHPRestored: Int
    public let overflowConvertedToTempHP: Int
    public let clearedDyingState: Bool
    public let chronicleMessage: String
}

/// 【职责说明】：伤害、抗性矩阵、临时护盾吸收与治疗恢复核心演算引擎。
/// 【设计模式】：无状态领域服务 (Domain Service)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)。
public enum CombatDamageResolutionEngine {

    /// 【业务意图】：对目标参战单位执行完整的伤害演算管线（支持纯预览与实际应用）：
    /// 1) 免疫 → 0；2) 抗性 → 向下取整减半；弱点 → 翻倍；3) 固定减伤；4) 临时 HP 吸收；5) 实际 HP 扣减；6) 专注检定 DC 与濒死/死豁追加判定。
    public static func resolveDamage(
        _ request: CombatDamageRequest,
        against target: CombatantEntry
    ) -> DamageResolutionReport {
        var copy = target
        let raw = request.rawAmount
        let baseRelation = target.damageProfile.relation(for: request.damageType)
        // 检查石化条件是否赋予全伤害抗性（除非已免疫或被要求忽略抗性）
        let hasPetrified = target.conditions.contains { $0.catalogId == "cond.petrified" || $0.name == "石化" }
        let effectiveRelation: DamageRelationKind
        if baseRelation == .immune {
            effectiveRelation = .immune
        } else if request.ignoreResistance && baseRelation == .resistant {
            effectiveRelation = .normal
        } else if hasPetrified && baseRelation == .normal && !request.ignoreResistance {
            effectiveRelation = .resistant
        } else {
            effectiveRelation = baseRelation
        }

        let afterMultiplier: Int
        switch effectiveRelation {
        case .immune:
            afterMultiplier = 0
        case .resistant:
            afterMultiplier = raw / 2
        case .normal:
            afterMultiplier = raw
        case .vulnerable:
            afterMultiplier = raw * 2
        }

        let flatReduction = (effectiveRelation == .immune) ? 0 : target.damageProfile.flatReduction
        let finalDamage = max(0, afterMultiplier - flatReduction)

        var absorbedTemp = 0
        var hpDeducted = 0
        let wasAlreadyDown = target.currentHP == 0

        if finalDamage > 0 {
            if copy.temporaryHP > 0 {
                absorbedTemp = min(copy.temporaryHP, finalDamage)
                copy.temporaryHP -= absorbedTemp
            }
            let remaining = finalDamage - absorbedTemp
            if remaining > 0 {
                let prevHP = copy.currentHP
                copy.currentHP = max(0, copy.currentHP - remaining)
                hpDeducted = prevHP - copy.currentHP
            }
        }

        // 若原本已 0 HP 且继续受伤害，累积死亡豁免失败（暴击 +2，普通 +1）
        var addedDeathFailures = 0
        var triggeredDying = false
        if finalDamage > 0 && wasAlreadyDown {
            addedDeathFailures = request.isCriticalHit ? 2 : 1
            copy.deathSaveFailures = min(3, copy.deathSaveFailures + addedDeathFailures)
            copy.isStabilized = false
        } else if !wasAlreadyDown && copy.currentHP == 0 {
            triggeredDying = true
            copy.isStabilized = false
            copy.isConcentrating = false
            copy.concentrationSpellName = ""
            if !copy.conditions.contains(where: { $0.catalogId == "cond.dying" || $0.name == "濒死垂危" }) {
                if let dyingDef = OriginalConditionCatalog.find(id: "cond.dying") {
                    copy.conditions.append(dyingDef.makeRuntimeCondition(sourceName: request.sourceName))
                }
            }
        }

        // 若仍保持专注且受到实际伤害，则计算专注豁免 DC = max(10, finalDamage / 2)
        let concDC: Int? = (copy.isConcentrating && finalDamage > 0 && copy.currentHP > 0)
            ? max(10, finalDamage / 2)
            : nil

        // 拼接逐步演算公式文本
        var steps: [String] = ["原始 \(raw) \(request.damageType.displayName)"]
        switch effectiveRelation {
        case .immune: steps.append("免疫 ×0")
        case .resistant: steps.append("抗性减半 → \(afterMultiplier)")
        case .normal: break
        case .vulnerable: steps.append("弱点翻倍 → \(afterMultiplier)")
        }
        if flatReduction > 0 && afterMultiplier > 0 {
            steps.append("减免 -\(flatReduction) → \(finalDamage)")
        }
        if absorbedTemp > 0 {
            steps.append("护盾吸收 \(absorbedTemp)")
        }
        steps.append("实扣 HP \(hpDeducted)（剩余 \(copy.currentHP)/\(copy.maxHP)）")

        let breakdown = steps.joined(separator: " ｜ ")

        var logParts: [String] = [
            "\(request.sourceName) 对「\(target.displayName)」造成 \(finalDamage) 点\(request.damageType.displayName)伤害"
        ]
        if effectiveRelation != .normal {
            logParts.append("[\(effectiveRelation.shortBadge)]")
        }
        if absorbedTemp > 0 {
            logParts.append("（临时护盾吸收 \(absorbedTemp)）")
        }
        if let concDC {
            logParts.append("· 触发专注检定 DC \(concDC)")
        }
        if triggeredDying {
            logParts.append("· 生命归零陷入濒死！")
        } else if addedDeathFailures > 0 {
            logParts.append("· 濒死受创，死亡豁免失败 +\(addedDeathFailures)")
        }

        return DamageResolutionReport(
            updatedCombatant: copy,
            rawAmount: raw,
            damageType: request.damageType,
            appliedRelation: effectiveRelation,
            postMultiplierAmount: afterMultiplier,
            flatReducedAmount: flatReduction,
            finalDamage: finalDamage,
            absorbedByTempHP: absorbedTemp,
            hpDeducted: hpDeducted,
            triggeredConcentrationSaveDC: concDC,
            triggeredDyingCondition: triggeredDying,
            addedDeathSaveFailures: addedDeathFailures,
            formulaBreakdown: breakdown,
            chronicleMessage: logParts.joined(separator: " ")
        )
    }

    /// 【业务意图】：对参战单位执行治疗结算；若从 0 HP 复苏则自动清除死亡豁免计数与「濒死」条件。
    public static func resolveHealing(
        amount: Int,
        sourceName: String = "治疗",
        convertOverflowToTempHP: Bool = false,
        on target: CombatantEntry
    ) -> HealingResolutionReport {
        let heal = max(0, amount)
        var copy = target
        let oldHP = copy.currentHP
        let rawNext = oldHP + heal
        let clampedNext = min(copy.maxHP, rawNext)
        let restored = clampedNext - oldHP
        let overflow = max(0, rawNext - copy.maxHP)
        var addedTemp = 0

        copy.currentHP = clampedNext
        if convertOverflowToTempHP && overflow > 0 {
            copy.temporaryHP = max(copy.temporaryHP, overflow)
            addedTemp = overflow
        }

        var clearedDying = false
        if oldHP == 0 && copy.currentHP > 0 {
            copy.deathSaveSuccesses = 0
            copy.deathSaveFailures = 0
            copy.isStabilized = false
            let beforeCount = copy.conditions.count
            copy.conditions.removeAll { $0.catalogId == "cond.dying" || $0.name == "濒死垂危" }
            clearedDying = copy.conditions.count != beforeCount || target.deathSaveFailures > 0 || target.deathSaveSuccesses > 0
        }

        var msg = "\(sourceName) 为「\(target.displayName)」回复 \(restored) 点 HP（当前 \(copy.currentHP)/\(copy.maxHP)）"
        if addedTemp > 0 {
            msg += "，溢出转化为 \(addedTemp) 点临时护盾"
        }
        if clearedDying {
            msg += "，脱离濒死态"
        }

        return HealingResolutionReport(
            updatedCombatant: copy,
            requestedAmount: heal,
            actualHPRestored: restored,
            overflowConvertedToTempHP: addedTemp,
            clearedDyingState: clearedDying,
            chronicleMessage: msg
        )
    }

    /// 【业务意图】：赋予参战单位临时生命护盾（规则标准取较高者，或允许强制覆盖）。
    public static func applyTemporaryHP(
        _ amount: Int,
        stackOrTakeHigher: Bool = false,
        to target: CombatantEntry
    ) -> CombatantEntry {
        var copy = target
        let safeVal = max(0, amount)
        if stackOrTakeHigher {
            copy.temporaryHP += safeVal
        } else {
            copy.temporaryHP = max(copy.temporaryHP, safeVal)
        }
        return copy
    }
}
