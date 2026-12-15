//
//  CombatTurnAndConditionEngine.swift
//  LoomTable
//
//  【职责说明】：管理先攻批量投掷、拖拽重排顺位、回合推进与条件回合倒计时、死亡豁免流程、遭遇难度估算以及战报回顾自动生成。
//  【设计模式】：无状态领域服务集 (Domain Services) + 建造者 (Recap Builder)。
//  【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)。
//

import Foundation

/// 【职责说明】：描述单步回合推进的结果与本步触发的提醒事项（例如回合末到期移除的条件、需要豁免的持续效果）。
/// 【设计模式】：不可变结果 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct TurnAdvanceResult: Sendable, Equatable {
    public let updatedEncounter: CombatEncounter
    public let finishedActorName: String?
    public let nextActorName: String?
    public let enteredRoundResolving: Bool
    public let expiredConditionAlerts: [String]
    public let startOfTurnDotAlerts: [String]
}

/// 【职责说明】：单次死亡豁免投掷结算结果。
/// 【设计模式】：不可变结果 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct DeathSaveRollResult: Sendable, Equatable {
    public let updatedCombatant: CombatantEntry
    public let naturalRoll: Int
    public let didReviveWith1HP: Bool
    public let didStabilize: Bool
    public let didPerish: Bool
    public let chronicleMessage: String
}

/// 【职责说明】：遭遇难度评估报告（基于队伍平均等级与敌方总经验阈值）。
/// 【设计模式】：不可变分析 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct EncounterDifficultyAssessment: Sendable, Equatable {
    public let ratingLabel: String
    public let totalEnemyXP: Int
    public let partyCount: Int
    public let enemyCount: Int
    public let guidanceNote: String
}

/// 【职责说明】：先攻、回合流转、条件时钟与死亡豁免调度引擎。
/// 【设计模式】：无状态领域服务 (Domain Service)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum CombatTurnAndConditionEngine {

    // MARK: - 先攻投掷与顺位重排

    /// 【业务意图】：对遭遇内的参战者批量投掷 1d20 + tieBreakerBonus 先攻；支持仅投掷未锁定项或全体重投。
    public static func rollInitiativeForAll<R: RandomNumberGenerator>(
        in encounter: CombatEncounter,
        onlyEnemies: Bool = false,
        using rng: inout R
    ) -> CombatEncounter {
        var copy = encounter
        var logLines: [String] = []

        for idx in copy.combatants.indices {
            if onlyEnemies && copy.combatants[idx].side == .party {
                continue
            }
            let d20 = Int.random(in: 1...20, using: &rng)
            let score = d20 + copy.combatants[idx].tieBreakerBonus
            copy.combatants[idx].initiativeScore = score
            copy.combatants[idx].sortOrderOverride = nil
            logLines.append("\(copy.combatants[idx].displayName): \(score)")
        }

        copy.activeTurnIndex = 0
        copy.updatedAt = Date()
        if !logLines.isEmpty {
            copy.combatLog.append(
                CombatChronicleEntry(
                    round: copy.currentRound,
                    actorName: "先攻投掷",
                    kind: .initiative,
                    message: "批量先攻结果：" + logLines.joined(separator: "、")
                )
            )
        }
        return copy
    }

    /// 【业务意图】：将手动拖拽后的有序单位列表锁定为人工顺位覆盖值，并维持当前高亮行动者指针不漂移。
    public static func applyManualReorder(
        orderedIds: [UUID],
        to encounter: CombatEncounter
    ) -> CombatEncounter {
        var copy = encounter
        let currentActiveId = encounter.activeCombatant?.id

        var orderMap: [UUID: Int] = [:]
        for (idx, id) in orderedIds.enumerated() {
            orderMap[id] = idx
        }
        for idx in copy.combatants.indices {
            copy.combatants[idx].sortOrderOverride = orderMap[copy.combatants[idx].id]
        }

        if let activeId = currentActiveId,
           let newIdx = copy.orderedCombatants.firstIndex(where: { $0.id == activeId }) {
            copy.activeTurnIndex = newIdx
        }
        copy.updatedAt = Date()
        copy.combatLog.append(
            CombatChronicleEntry(
                round: copy.currentRound,
                actorName: "顺位调整",
                kind: .initiative,
                message: "主持人手动微调了先攻行动顺序。"
            )
        )
        return copy
    }

    // MARK: - 回合推进与条件时钟

    /// 【业务意图】：推进当前行动者的回合（自动结算回合末到期的条件、推进指针，若所有人都已行动则进入 `.roundResolving` 轮次结算）。
    public static func advanceTurn(
        in encounter: CombatEncounter,
        elapsedSecondsOnCurrentTurn: Double = 0
    ) -> TurnAdvanceResult {
        var copy = encounter
        let ordered = copy.orderedCombatants
        guard !ordered.isEmpty else {
            return TurnAdvanceResult(
                updatedEncounter: copy,
                finishedActorName: nil,
                nextActorName: nil,
                enteredRoundResolving: false,
                expiredConditionAlerts: [],
                startOfTurnDotAlerts: []
            )
        }

        let currentIdx = min(max(0, copy.activeTurnIndex), ordered.count - 1)
        let currentActor = ordered[currentIdx]
        var expiredAlerts: [String] = []

        if let rawIdx = copy.combatants.firstIndex(where: { $0.id == currentActor.id }) {
            copy.combatants[rawIdx].hasActedThisRound = true
            copy.combatants[rawIdx].turnDurationSecondsAccumulated += max(0, elapsedSecondsOnCurrentTurn)
            let tickRes = tickConditions(on: &copy.combatants[rawIdx], timing: .endOfTurn)
            expiredAlerts.append(contentsOf: tickRes.expiredNames.map { "\(currentActor.displayName) 的「\($0)」已到期解除" })
        }

        let nextIdx = currentIdx + 1
        var enteredResolving = false
        var nextActorName: String? = nil
        var startDotAlerts: [String] = []

        if nextIdx >= ordered.count {
            // 整轮结束，切入轮次结算态
            enteredResolving = true
            copy.phase = .roundResolving
            copy.status = EncounterStatus.active
            // 清算所有单位 endOfRound 条件
            for i in copy.combatants.indices {
                let tickRes = tickConditions(on: &copy.combatants[i], timing: .endOfRound)
                for expired in tickRes.expiredNames {
                    expiredAlerts.append("\(copy.combatants[i].displayName) 的「\(expired)」随本轮结束消退")
                }
            }
            copy.combatLog.append(
                CombatChronicleEntry(
                    round: copy.currentRound,
                    actorName: "第 \(copy.currentRound) 轮结束",
                    kind: .phaseTransition,
                    message: "本轮全员行动完毕，进入轮次结算。"
                )
            )
        } else {
            copy.activeTurnIndex = nextIdx
            copy.phase = .turnActive
            copy.status = .active
            let nextActor = ordered[nextIdx]
            nextActorName = nextActor.displayName

            if let rawNext = copy.combatants.firstIndex(where: { $0.id == nextActor.id }) {
                let startTick = tickConditions(on: &copy.combatants[rawNext], timing: .startOfTurn)
                expiredAlerts.append(contentsOf: startTick.expiredNames.map { "\(nextActor.displayName) 的「\($0)」已到期" })
                let matrix = OriginalConditionCatalog.evaluateMatrix(for: copy.combatants[rawNext].conditions)
                startDotAlerts.append(contentsOf: matrix.ongoingDotDescriptions)
            }

            copy.combatLog.append(
                CombatChronicleEntry(
                    round: copy.currentRound,
                    actorName: nextActor.displayName,
                    kind: .turnStart,
                    message: "轮到「\(nextActor.displayName)」行动（第 \(copy.currentRound) 轮）。"
                )
            )
        }

        for alert in expiredAlerts {
            copy.combatLog.append(
                CombatChronicleEntry(
                    round: copy.currentRound,
                    actorName: "状态时钟",
                    kind: .condition,
                    message: alert
                )
            )
        }

        copy.updatedAt = Date()
        return TurnAdvanceResult(
            updatedEncounter: copy,
            finishedActorName: currentActor.displayName,
            nextActorName: nextActorName,
            enteredRoundResolving: enteredResolving,
            expiredConditionAlerts: expiredAlerts,
            startOfTurnDotAlerts: startDotAlerts
        )
    }

    /// 【业务意图】：由轮次结算状态进入下一轮首位行动者。
    public static func beginNextRound(in encounter: CombatEncounter) throws -> CombatEncounter {
        var next = try CombatStateFactory.transition(
            encounter,
            to: .turnActive,
            note: "开启第 \(encounter.currentRound + 1) 轮交锋，全部单位行动点与传奇动作已刷新。"
        )
        if let first = next.orderedCombatants.first {
            next.combatLog.append(
                CombatChronicleEntry(
                    round: next.currentRound,
                    actorName: first.displayName,
                    kind: .turnStart,
                    message: "第 \(next.currentRound) 轮先手：「\(first.displayName)」开始行动。"
                )
            )
        }
        return next
    }

    private static func tickConditions(
        on combatant: inout CombatantEntry,
        timing: ConditionTickTiming
    ) -> (expiredNames: [String], remainingCount: Int) {
        var expired: [String] = []
        var kept: [CombatCondition] = []
        for var cond in combatant.conditions {
            if cond.tickTiming == timing, let rem = cond.remainingRounds {
                let nextRem = rem - 1
                if nextRem <= 0 {
                    expired.append(cond.name)
                } else {
                    cond.remainingRounds = nextRem
                    kept.append(cond)
                }
            } else {
                kept.append(cond)
            }
        }
        combatant.conditions = kept
        return (expired, kept.count)
    }

    // MARK: - 死亡豁免流程

    /// 【业务意图】：对处于 0 HP 的参战者执行一次标准死亡豁免投掷（20 直接复苏 1 HP，1 计 2 败，≥10 成，<10 败）。
    public static func rollDeathSave(
        naturalD20: Int,
        on target: CombatantEntry
    ) -> DeathSaveRollResult {
        var copy = target
        let roll = max(1, min(20, naturalD20))
        var revived = false
        var stabilized = false
        var perished = false
        let message: String

        if roll == 20 {
            copy.currentHP = 1
            copy.deathSaveSuccesses = 0
            copy.deathSaveFailures = 0
            copy.isStabilized = false
            copy.conditions.removeAll { $0.catalogId == "cond.dying" || $0.name == "濒死垂危" }
            revived = true
            message = "「\(target.displayName)」死亡豁免掷出天然 20！奇迹般恢复 1 点 HP 并苏醒！"
        } else if roll == 1 {
            copy.deathSaveFailures = min(3, copy.deathSaveFailures + 2)
            perished = copy.deathSaveFailures >= 3
            message = perished
                ? "「\(target.displayName)」死亡豁免大失败 (1)，累计 3 次失败，确认阵亡！"
                : "「\(target.displayName)」死亡豁免掷出 1！失败计数 +2（\(copy.deathSaveFailures)/3）。"
        } else if roll >= 10 {
            copy.deathSaveSuccesses = min(3, copy.deathSaveSuccesses + 1)
            if copy.deathSaveSuccesses >= 3 {
                copy.isStabilized = true
                copy.conditions.removeAll { $0.catalogId == "cond.dying" || $0.name == "濒死垂危" }
                stabilized = true
                message = "「\(target.displayName)」死亡豁免掷出 \(roll)（成功 3/3），伤势已稳定脱离险境。"
            } else {
                message = "「\(target.displayName)」死亡豁免掷出 \(roll) 成功（\(copy.deathSaveSuccesses)/3）。"
            }
        } else {
            copy.deathSaveFailures = min(3, copy.deathSaveFailures + 1)
            perished = copy.deathSaveFailures >= 3
            message = perished
                ? "「\(target.displayName)」死亡豁免掷出 \(roll) 失败（3/3），生命消逝。"
                : "「\(target.displayName)」死亡豁免掷出 \(roll) 失败（\(copy.deathSaveFailures)/3）。"
        }

        return DeathSaveRollResult(
            updatedCombatant: copy,
            naturalRoll: roll,
            didReviveWith1HP: revived,
            didStabilize: stabilized,
            didPerish: perished,
            chronicleMessage: message
        )
    }

    // MARK: - 遭遇难度估算与战斗回顾生成

    /// 【业务意图】：根据场上我方数量/等级与敌方生物模板 XP 估算本次遭遇的威胁等级。
    public static func assessDifficulty(
        for encounter: CombatEncounter,
        partyCharacters: [Character]
    ) -> EncounterDifficultyAssessment {
        let partyUnits = encounter.combatants.filter { $0.side == .party || $0.side == .ally }
        let enemies = encounter.combatants.filter { $0.side == .enemy || $0.side == .hazard }

        let avgLevel: Int
        if !partyCharacters.isEmpty {
            avgLevel = max(1, partyCharacters.reduce(0) { $0 + $1.levelOrTier } / partyCharacters.count)
        } else {
            avgLevel = 3
        }

        let totalXP = enemies.reduce(0) { acc, entry in
            if let tplId = entry.templateId, let tpl = BestiaryCatalog.find(id: tplId) {
                return acc + tpl.experienceValue
            }
            // 自定义敌方单位按最大 HP 粗略折算经验参考
            return acc + max(50, entry.maxHP * 8)
        }

        let partyCount = max(1, partyUnits.count)
        let deadlyBudget = partyCount * avgLevel * 320
        let hardBudget = partyCount * avgLevel * 200
        let mediumBudget = partyCount * avgLevel * 110

        let rating: String
        let note: String
        if enemies.isEmpty {
            rating = "未布敌"
            note = "尚未置入敌对目标或环境机关。"
        } else if totalXP >= deadlyBudget {
            rating = "致命危机"
            note = "极高减员风险，建议确保队伍资源充沛或预留撤退路线。"
        } else if totalXP >= hardBudget {
            rating = "苦战强敌"
            note = "将消耗队伍大量法术位与生命骰，适合作为小高潮战斗。"
        } else if totalXP >= mediumBudget {
            rating = "势均力敌"
            note = "标准消耗战，双方攻防拉锯明确。"
        } else {
            rating = "试探遭遇"
            note = "适合作为开场热身、伏兵清扫或情报侦察战。"
        }

        return EncounterDifficultyAssessment(
            ratingLabel: rating,
            totalEnemyXP: totalXP,
            partyCount: partyUnits.count,
            enemyCount: enemies.count,
            guidanceNote: note
        )
    }

    /// 【业务意图】：将整场遭遇与编年日志自动整理成可直接写入 `SessionLog` 的结构化中文战报。
    public static func buildBattleRecapText(for encounter: CombatEncounter, includeSecrets: Bool = false) -> String {
        let allies = encounter.combatants.filter { $0.side == .party || $0.side == .ally }
        let enemies = encounter.combatants.filter { $0.side == .enemy || $0.side == .hazard }
        let downedEnemies = enemies.filter { $0.currentHP == 0 }.count
        let downedAllies = allies.filter { $0.currentHP == 0 }.count

        var lines: [String] = []
        lines.append("【战报回顾 · \(encounter.title)】")
        lines.append("交锋历时：\(encounter.currentRound) 轮 · 难度评级：\(encounter.difficultyRating.isEmpty ? "常规" : encounter.difficultyRating)")
        lines.append("我方出战 \(allies.count) 人（战后倒地 \(downedAllies) 人）；敌方参战 \(enemies.count) 单位（击溃 \(downedEnemies) 单位）。")

        if !encounter.environmentNotes.isEmpty {
            lines.append("战场环境：\(encounter.environmentNotes)")
        }

        lines.append("")
        lines.append("── 关键战局编年 ──")
        let filteredLog = encounter.combatLog.filter { entry in
            (includeSecrets || !entry.isSecretToGM) && entry.kind != .turnStart
        }
        if filteredLog.isEmpty {
            lines.append("· 本场交锋迅速落幕，暂无详细动作记录。")
        } else {
            for entry in filteredLog.suffix(40) {
                lines.append("· [第\(entry.round)轮·\(entry.kind.displayName)] \(entry.message)")
            }
        }

        lines.append("")
        lines.append("── 参战者战后状态 ──")
        for unit in encounter.orderedCombatants where includeSecrets || !unit.isHiddenFromPlayers {
            let statusFlag = unit.currentHP == 0 ? "（倒地）" : (unit.isConcentrating ? "（专注：\(unit.concentrationSpellName)）" : "")
            lines.append("· \(unit.displayName) [\(unit.side.displayName)]：HP \(unit.currentHP)/\(unit.maxHP)\(unit.temporaryHP > 0 ? "+\(unit.temporaryHP)盾" : "") \(statusFlag)")
        }

        return lines.joined(separator: "\n")
    }
}
