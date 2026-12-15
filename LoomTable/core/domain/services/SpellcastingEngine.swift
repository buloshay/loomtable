//
//  SpellcastingEngine.swift
//  LoomTable
//
//  【职责说明】：管理法术准备上限校验、环阶法术位消耗、高环升阶骰子增量演算、专注互斥切换与休息恢复规则。
//  【设计模式】：无状态领域服务 (Domain Service)。
//  【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)。
//

import Foundation

/// 【职责说明】：描述一次施法操作的结算输出（更新后角色、实际施放环阶、升阶骰子公式及专注顶替提示）。
/// 【设计模式】：不可变结果 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SpellCastResolution: Sendable, Equatable {
    public let updatedCharacter: Character
    public let spell: CharacterSpellEntry
    public let castAtCircle: Int
    public let resolvedDiceExpression: String?
    public let replacedConcentrationSpellName: String?
    public let diceRollRecord: DiceRoll?
}

/// 【职责说明】：处理角色法术书准备校验、法术位调度、升阶结算与休息恢复的核心领域引擎。
/// 【设计模式】：无状态领域服务 (Domain Service)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum SpellcastingEngine {

    /// 【业务意图】：计算角色每日可准备的环阶法术上限（施法属性调整值 + 等级或半级，至少为 1）。
    public static func preparedSpellLimit(
        for character: Character,
        blueprint: ArchetypeClassBlueprint?,
        strategy: any IRulesetStrategy
    ) -> Int {
        guard let castKey = character.spellbook.castingAttributeKey ?? blueprint?.castingAttributeKey else {
            return 0
        }
        let castMod = CharacterCombatCalculator.attributeModifier(for: castKey, in: character, strategy: strategy)
        let kind = blueprint?.spellcastingKind ?? .full
        let levelFactor: Int
        switch kind {
        case .full, .pact:
            levelFactor = character.levelOrTier
        case .half:
            levelFactor = max(1, character.levelOrTier / 2)
        case .none:
            return 0
        }
        return max(1, castMod + levelFactor)
    }

    /// 【业务意图】：校验角色已准备法术数量是否合规。
    public static func validatePreparation(
        for character: Character,
        blueprint: ArchetypeClassBlueprint?,
        strategy: any IRulesetStrategy
    ) -> (isValid: Bool, count: Int, limit: Int, message: String) {
        let limit = preparedSpellLimit(for: character, blueprint: blueprint, strategy: strategy)
        let current = character.spellbook.countedPreparedSpells
        if limit == 0 {
            return (true, current, 0, "当前职业为非施法传承")
        }
        if current > limit {
            return (false, current, limit, "已准备 \(current) 道环阶法术，超出今日上限 \(limit) 道")
        }
        return (true, current, limit, "已准备 \(current) / \(limit) 道环阶法术（戏法与常驻法术不占上限）")
    }

    /// 【业务意图】：检查指定法术当前是否具备可施放的法术位（戏法恒可施放；环阶法术可平环或升阶施放）。
    public static func availableCircles(
        for spell: CharacterSpellEntry,
        in spellbook: CharacterSpellbook
    ) -> [Int] {
        if spell.circle == 0 {
            return [0]
        }
        return spellbook.slotPools
            .filter { $0.circle >= spell.circle && $0.currentSlots > 0 }
            .map(\.circle)
            .sorted()
    }

    /// 【业务意图】：执行施法动作：扣减选定环阶法术位、处理专注切换、计算升阶表达式并生成可落库的 `DiceRoll`。
    /// - Parameters:
    ///   - spell: 目标施放法术。
    ///   - castCircle: 实际选择的消耗环阶（戏法传 0；或 >= spell.circle 的可用环阶）。
    ///   - character: 施法角色。
    ///   - asRitual: 若为仪式法术且以仪式形式施放，则不消耗法术位。
    /// - Returns: `SpellCastResolution` 若法术位不足则返回 nil。
    public static func castSpell(
        _ spell: CharacterSpellEntry,
        atCircle castCircle: Int,
        on character: Character,
        asRitual: Bool = false
    ) -> SpellCastResolution? {
        var copy = character
        var replacedName: String? = nil

        if spell.circle > 0 && !(asRitual && spell.isRitual) {
            guard castCircle >= spell.circle,
                  let poolIdx = copy.spellbook.slotPools.firstIndex(where: { $0.circle == castCircle }),
                  copy.spellbook.slotPools[poolIdx].currentSlots > 0 else {
                return nil
            }
            copy.spellbook.slotPools[poolIdx].currentSlots -= 1
        }

        if spell.requiresConcentration {
            if let oldId = copy.spellbook.activeConcentrationSpellId,
               oldId != spell.id,
               let oldSpell = copy.spellbook.knownSpells.first(where: { $0.id == oldId }) {
                replacedName = oldSpell.name
            }
            copy.spellbook.activeConcentrationSpellId = spell.id
        }

        let resolvedDice = spell.resolvedDiceExpression(atCircle: castCircle)
        let rollRecord: DiceRoll? = resolvedDice.map { expr in
            DiceRoll(
                campaignId: copy.campaignId,
                characterId: copy.id,
                rollerName: copy.name,
                label: "施放《\(spell.name)》(\(castCircle == 0 ? "戏法" : "\(castCircle)环"))",
                expression: expr,
                mode: .normal,
                outcomes: [],
                modifier: 0,
                totalResult: 0
            )
        }

        copy.updatedAt = Date()
        return SpellCastResolution(
            updatedCharacter: copy,
            spell: spell,
            castAtCircle: castCircle,
            resolvedDiceExpression: resolvedDice,
            replacedConcentrationSpellName: replacedName,
            diceRollRecord: rollRecord
        )
    }

    /// 【业务意图】：主动终止角色当前的专注法术状态。
    public static func dropConcentration(on character: Character) -> Character {
        var copy = character
        copy.spellbook.activeConcentrationSpellId = nil
        copy.updatedAt = Date()
        return copy
    }

    /// 【业务意图】：根据职业施法位表构建或更新角色对应等级的法术位池（尽量保留既有已消耗状态）。
    public static func synchronizedSlotPools(
        forLevel level: Int,
        blueprint: ArchetypeClassBlueprint,
        existingPools: [SpellSlotPool]
    ) -> [SpellSlotPool] {
        guard let row = blueprint.progressionRow(forLevel: level) else {
            return existingPools
        }
        let targetCounts = row.spellSlotsByCircle
        if targetCounts.isEmpty {
            return []
        }

        var pools: [SpellSlotPool] = []
        for (idx, maxSlots) in targetCounts.enumerated() {
            let circle = idx + 1
            guard maxSlots > 0 else { continue }
            if let existing = existingPools.first(where: { $0.circle == circle }) {
                let deltaMax = maxSlots - existing.maxSlots
                let newCurrent = max(0, min(maxSlots, existing.currentSlots + max(0, deltaMax)))
                pools.append(SpellSlotPool(circle: circle, currentSlots: newCurrent, maxSlots: maxSlots))
            } else {
                pools.append(SpellSlotPool(circle: circle, currentSlots: maxSlots, maxSlots: maxSlots))
            }
        }
        return pools
    }

    /// 【业务意图】：按短休或长休规则恢复角色法术位。
    public static func restoreSlots(on character: Character, isLongRest: Bool) -> Character {
        guard isLongRest || character.spellbook.recoversSlotsOnShortRest else {
            return character
        }
        var copy = character
        copy.spellbook.slotPools = copy.spellbook.slotPools.map { pool in
            SpellSlotPool(circle: pool.circle, currentSlots: pool.maxSlots, maxSlots: pool.maxSlots)
        }
        if isLongRest {
            copy.spellbook.activeConcentrationSpellId = nil
        }
        copy.updatedAt = Date()
        return copy
    }
}
