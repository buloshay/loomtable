//
//  CharacterProgressionEngine.swift
//  LoomTable
//
//  【职责说明】：实现 1~20 级经验值阈值映射、固定/投骰 HP 增量、新特性与子职解锁、法术位同步扩容及升级审计记录。
//  【设计模式】：无状态领域服务 (Domain Service)。
//  【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)。
//

import Foundation

/// 【职责说明】：升级时生命值提升方式选择。
/// 【设计模式】：策略枚举。
/// 【设计原则】：遵循开闭原则 (OCP)。
public enum LevelUpHPGainMode: String, CaseIterable, Sendable, Identifiable {
    /// 取生命骰均值向上取整（如 d8 取 5、d10 取 6）+ 体质调整值
    case fixedAverage
    /// 真实投掷一次职业生命骰 + 体质调整值
    case rollHitDie

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .fixedAverage: return "稳健固定均值"
        case .rollHitDie: return "手掷生命骰"
        }
    }
}

/// 【职责说明】：升级前向玩家或 GM 展示的完整变化预览数据包。
/// 【设计模式】：不可变预览 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct LevelUpPreview: Sendable, Equatable {
    public let currentLevel: Int
    public let nextLevel: Int
    public let hitDie: DieKind
    public let constitutionModifier: Int
    public let featBonusHPPerLevel: Int
    public let fixedHPGain: Int
    public let oldProficiencyBonus: Int
    public let newProficiencyBonus: Int
    public let unlockedClassFeatures: [TraitEntry]
    public let unlocksSubclassSelection: Bool
    public let availableSubclasses: [SubclassOption]
    public let grantsASIOrFeat: Bool
    public let newResourceMaximum: Int
    public let updatedSlotPools: [SpellSlotPool]
}

/// 【职责说明】：玩家在升级界面最终拍板的升级决策参数。
/// 【设计模式】：参数对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct LevelUpDecision: Sendable, Equatable {
    public var hpGainMode: LevelUpHPGainMode
    public var rolledHitDieValue: Int?
    public var chosenSubclassTitle: String?
    /// 若触发 ASI/专长节点，可选 "ASI" 提升的属性键（每次最多分配 +2 点）
    public var asiAttributeIncrements: [String: Int]
    /// 或直接从专长目录择一专长替代 ASI
    public var chosenFeat: FeatBlueprint?
    public var customNote: String

    public init(
        hpGainMode: LevelUpHPGainMode = .fixedAverage,
        rolledHitDieValue: Int? = nil,
        chosenSubclassTitle: String? = nil,
        asiAttributeIncrements: [String: Int] = [:],
        chosenFeat: FeatBlueprint? = nil,
        customNote: String = ""
    ) {
        self.hpGainMode = hpGainMode
        self.rolledHitDieValue = rolledHitDieValue
        self.chosenSubclassTitle = chosenSubclassTitle
        self.asiAttributeIncrements = asiAttributeIncrements
        self.chosenFeat = chosenFeat
        self.customNote = customNote
    }
}

/// 【职责说明】：角色经验值、等级提升预览与自动属性/特性/法术位结算核心引擎。
/// 【设计模式】：无状态领域服务 (Domain Service)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)。
public enum CharacterProgressionEngine {

    /// 1~20 级标准桌面角色扮演经验值累计门槛表（索引 0=1级=0 XP ... 索引 19=20级=355,000 XP）。
    public static let xpThresholds: [Int] = [
        0,       // 1
        300,     // 2
        900,     // 3
        2_700,   // 4
        6_500,   // 5
        14_000,  // 6
        23_000,  // 7
        34_000,  // 8
        48_000,  // 9
        64_000,  // 10
        85_000,  // 11
        100_000, // 12
        120_000, // 13
        140_000, // 14
        165_000, // 15
        195_000, // 16
        225_000, // 17
        265_000, // 18
        305_000, // 19
        355_000  // 20
    ]

    /// 【业务意图】：根据当前累计经验值推算应达到的等级（1~20）。
    public static func levelForXP(_ xp: Int) -> Int {
        var reached = 1
        for (idx, threshold) in xpThresholds.enumerated() where xp >= threshold {
            reached = idx + 1
        }
        return reached
    }

    /// 【业务意图】：查询升至下一级所需的经验值总额（20 级满级返回 nil）。
    public static func nextLevelXPThreshold(currentLevel: Int) -> Int? {
        guard currentLevel >= 1 && currentLevel < 20 else { return nil }
        return xpThresholds[currentLevel]
    }

    /// 【业务意图】：判断当前经验值是否已足以通过 XP 触发升级。
    public static func canLevelUpByXP(character: Character) -> Bool {
        guard let nextXP = nextLevelXPThreshold(currentLevel: character.levelOrTier) else {
            return false
        }
        return character.experiencePoints >= nextXP
    }

    /// 【业务意图】：生成角色升入下一级前的完整变化预览。
    public static func makeLevelUpPreview(
        for character: Character,
        blueprint: ArchetypeClassBlueprint?,
        strategy: any IRulesetStrategy
    ) -> LevelUpPreview {
        let current = max(1, character.levelOrTier)
        let next = min(20, current + 1)
        let resolvedBP = blueprint ?? ArchetypeCatalog.blueprint(matchingClassName: character.archetypeOrClass)
        let hitDie = resolvedBP?.hitDie ?? character.vitality.hitDieKind
        let conMod = CharacterCombatCalculator.attributeModifier(for: "CON", in: character, strategy: strategy)
        let featHPBonus = character.selectedFeats.reduce(0) { $0 + $1.hpPerLevelBonus }
        let fixedDieAvg = (hitDie.rawValue / 2) + 1
        let fixedGain = max(1, fixedDieAvg + conMod + featHPBonus)

        let row = resolvedBP?.progressionRow(forLevel: next)
        let oldProf = strategy.proficiencyBonus(forLevel: current)
        let newProf = strategy.proficiencyBonus(forLevel: next)

        let updatedSlots: [SpellSlotPool]
        if let resolvedBP {
            updatedSlots = SpellcastingEngine.synchronizedSlotPools(
                forLevel: next,
                blueprint: resolvedBP,
                existingPools: character.spellbook.slotPools
            )
        } else {
            updatedSlots = character.spellbook.slotPools
        }

        let needsSubclass = (row?.unlocksSubclassSelection ?? false) && character.subclassOrSpecialty.isEmpty

        return LevelUpPreview(
            currentLevel: current,
            nextLevel: next,
            hitDie: hitDie,
            constitutionModifier: conMod,
            featBonusHPPerLevel: featHPBonus,
            fixedHPGain: fixedGain,
            oldProficiencyBonus: oldProf,
            newProficiencyBonus: newProf,
            unlockedClassFeatures: row?.features ?? [
                TraitEntry(title: "冒险历练精进", sourceTag: "等级 \(next)", detail: "生命上限提升并精进既有武艺或法术造诣。")
            ],
            unlocksSubclassSelection: needsSubclass,
            availableSubclasses: resolvedBP?.subclasses ?? [],
            grantsASIOrFeat: row?.grantsAbilityScoreOrFeat ?? [4, 8, 12, 16, 19].contains(next),
            newResourceMaximum: row?.classResourceMax ?? (character.resourcePools.first?.maximumValue ?? 0),
            updatedSlotPools: updatedSlots
        )
    }

    /// 【业务意图】：应用升级决策并生成升级后的新 `Character` 实例（包含属性、HP、特性、子职、专长、法术位、资源与审计记录）。
    public static func applyLevelUp(
        to character: Character,
        decision: LevelUpDecision,
        blueprint: ArchetypeClassBlueprint?,
        strategy: any IRulesetStrategy
    ) -> Character {
        let preview = makeLevelUpPreview(for: character, blueprint: blueprint, strategy: strategy)
        var copy = character
        let nextLevel = preview.nextLevel
        copy.levelOrTier = nextLevel

        // 确保若使用里程碑升级且 XP 落后，不强行改写 XP，仅同步提升等级；若低于当前门槛可选保持原值
        // 1. 先处理子职确认
        if let subTitle = decision.chosenSubclassTitle, !subTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            copy.subclassOrSpecialty = subTitle
        }

        // 2. 处理 ASI 属性加值或专长选择（含体质提高时的追溯 HP 补偿）
        var asiLabel = ""
        let oldConMod = CharacterCombatCalculator.attributeModifier(for: "CON", in: copy, strategy: strategy)
        var extraHPFromToughFeat = 0

        if let feat = decision.chosenFeat {
            let featRecord = feat.makeSelectedRecord(atLevel: nextLevel)
            if !copy.selectedFeats.contains(where: { $0.featId == featRecord.featId }) {
                copy.selectedFeats.append(featRecord)
                // 半专长附带属性提升
                for (attrKey, bonus) in featRecord.grantedAttributeBonuses {
                    if let idx = copy.attributes.firstIndex(where: { $0.key == attrKey }) {
                        copy.attributes[idx].score = min(20, copy.attributes[idx].score + bonus)
                    }
                }
                if featRecord.hpPerLevelBonus > 0 {
                    // 按新等级追溯补足所有已获取等级的每级生命加成
                    extraHPFromToughFeat = featRecord.hpPerLevelBonus * nextLevel
                }
                if featRecord.flatSpeedBonus > 0 {
                    copy.speedOrMobility += featRecord.flatSpeedBonus
                }
                asiLabel = "习得专长「\(feat.title)」"
            }
        } else if !decision.asiAttributeIncrements.isEmpty {
            var parts: [String] = []
            for (attrKey, delta) in decision.asiAttributeIncrements where delta > 0 {
                if let idx = copy.attributes.firstIndex(where: { $0.key == attrKey }) {
                    let oldVal = copy.attributes[idx].score
                    let newVal = min(20, oldVal + delta)
                    copy.attributes[idx].score = newVal
                    if newVal > oldVal {
                        parts.append("\(copy.attributes[idx].label)+\(newVal - oldVal)")
                    }
                }
            }
            asiLabel = parts.isEmpty ? "" : "属性提升：\(parts.joined(separator: "、"))"
        }

        // 3. 重新核算体质调整值并结算本级 HP 增量
        let newConMod = CharacterCombatCalculator.attributeModifier(for: "CON", in: copy, strategy: strategy)
        let retroactiveConHP = max(0, (newConMod - oldConMod) * (nextLevel - 1))
        let dieBase: Int
        let hpMethodText: String
        switch decision.hpGainMode {
        case .fixedAverage:
            dieBase = (preview.hitDie.rawValue / 2) + 1
            hpMethodText = "固定均值(\(dieBase)) + 体质(\(newConMod >= 0 ? "+\(newConMod)" : "\(newConMod)"))"
        case .rollHitDie:
            let rolled = max(1, min(preview.hitDie.rawValue, decision.rolledHitDieValue ?? ((preview.hitDie.rawValue / 2) + 1)))
            dieBase = rolled
            hpMethodText = "生命骰 \(preview.hitDie.label) 掷得 \(rolled) + 体质(\(newConMod >= 0 ? "+\(newConMod)" : "\(newConMod)"))"
        }

        let levelHPGain = max(1, dieBase + newConMod + preview.featBonusHPPerLevel)
        let totalHPIncrease = levelHPGain + retroactiveConHP + extraHPFromToughFeat
        copy.maxHP += totalHPIncrease
        copy.currentHP = min(copy.maxHP, copy.currentHP + totalHPIncrease)

        // 4. 注入新解锁的职业与子职特性
        var unlockedTitles: [String] = []
        for feature in preview.unlockedClassFeatures {
            if !copy.traits.contains(where: { $0.title == feature.title }) {
                copy.traits.append(feature)
                unlockedTitles.append(feature.title)
            }
        }
        let resolvedBP = blueprint ?? ArchetypeCatalog.blueprint(id: copy.archetypeTemplateId)
        if let resolvedBP,
           let selectedSub = resolvedBP.subclasses.first(where: { $0.title == copy.subclassOrSpecialty }) {
            for milestone in selectedSub.milestones where milestone.unlockLevel == nextLevel {
                if !copy.traits.contains(where: { $0.title == milestone.feature.title }) {
                    copy.traits.append(milestone.feature)
                    unlockedTitles.append(milestone.feature.title)
                }
            }
        }

        // 5. 同步职业专属资源上限与法术位
        if preview.newResourceMaximum > 0, !copy.resourcePools.isEmpty {
            let oldPool = copy.resourcePools[0]
            let newMax = max(oldPool.maximumValue, preview.newResourceMaximum)
            let delta = newMax - oldPool.maximumValue
            copy.resourcePools[0] = ResourcePool(
                id: oldPool.id,
                name: oldPool.name,
                currentValue: min(newMax, oldPool.currentValue + max(0, delta)),
                maximumValue: newMax,
                recoveryCadence: oldPool.recoveryCadence
            )
        }
        copy.spellbook.slotPools = preview.updatedSlotPools

        // 6. 同步 AC 与先攻
        copy = CharacterCombatCalculator.synchronizedCharacter(copy, strategy: strategy)

        // 7. 写入升级履历审计日志
        let historyItem = LevelUpHistoryEntry(
            newLevel: nextLevel,
            hpGained: totalHPIncrease,
            hpMethodSummary: hpMethodText,
            unlockedFeatures: unlockedTitles,
            chosenASIOrFeat: asiLabel,
            note: decision.customNote
        )
        copy.levelUpHistory.append(historyItem)
        copy.updatedAt = Date()
        return copy
    }
}
