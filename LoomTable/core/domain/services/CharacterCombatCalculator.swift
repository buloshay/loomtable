//
//  CharacterCombatCalculator.swift
//  LoomTable
//
//  【职责说明】：无状态规则演算服务，负责自动推演护甲等级分解、武器攻击/伤害公式、技能/豁免总加值、被动感知与负重超载分级。
//  【设计模式】：无状态领域服务 (Domain Service) + 策略消费端。
//  【设计原则】：遵循单一职责原则 (SRP)、依赖倒置原则 (DIP) 与开闭原则 (OCP)。
//

import Foundation

/// 【职责说明】：角色携带重量与负载状态分级。
/// 【设计模式】：值枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum EncumbranceTier: String, Sendable, Equatable {
    case light
    case encumbered
    case heavilyEncumbered
    case overloaded

    public var displayName: String {
        switch self {
        case .light: return "轻便自如"
        case .encumbered: return "略感负重（移速 -10尺）"
        case .heavilyEncumbered: return "沉重超载（移速 -20尺 / 检定劣势）"
        case .overloaded: return "极限超载（寸步难行）"
        }
    }
}

/// 【职责说明】：角色总负重评估报告。
/// 【设计模式】：不可变值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct EncumbranceReport: Sendable, Equatable {
    public let carriedWeight: Double
    public let lightThreshold: Double
    public let heavyThreshold: Double
    public let maxCarryCapacity: Double
    public let tier: EncumbranceTier

    public var utilizationRatio: Double {
        guard maxCarryCapacity > 0 else { return 0 }
        return min(1.5, carriedWeight / maxCarryCapacity)
    }
}

/// 【职责说明】：角色护甲等级（AC）自动推演明细及警告信息。
/// 【设计模式】：不可变结果 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ArmorClassBreakdown: Sendable, Equatable {
    public let totalAC: Int
    public let formulaDescription: String
    public let equippedArmorName: String?
    public let equippedShieldName: String?
    public let stealthDisadvantage: Bool
    public let strengthRequirementWarning: String?
}

/// 【职责说明】：根据角色当前属性、熟练与装备自动推导的可战斗武器攻击剖面（直接供 Step 3 骰子引擎调用）。
/// 【设计模式】：不可变派生值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct DerivedAttackProfile: Identifiable, Sendable, Equatable, Hashable {
    public let id: UUID
    public let equipmentId: UUID
    public let weaponName: String
    public let governingAttributeKey: String
    public let isProficient: Bool
    public let attackBonus: Int
    public let damageDice: String
    public let damageBonus: Int
    public let damageType: String
    public let propertiesSummary: String

    /// 格式化命中标签，如 `"+6"`。
    public var formattedAttackBonus: String {
        attackBonus >= 0 ? "+\(attackBonus)" : "\(attackBonus)"
    }

    /// 格式化伤害公式，如 `"1d8+4 挥砍"`。
    public var formattedDamageExpression: String {
        let modPart: String
        if damageBonus > 0 {
            modPart = "+\(damageBonus)"
        } else if damageBonus < 0 {
            modPart = "\(damageBonus)"
        } else {
            modPart = ""
        }
        return "\(damageDice)\(modPart) \(damageType)"
    }

    /// 供 Step 3 骰子引擎直接解析的标准命中骰表达式（如 `"1d20+6"`）。
    public var attackRollExpression: String {
        attackBonus >= 0 ? "1d20+\(attackBonus)" : "1d20\(attackBonus)"
    }

    /// 供 Step 3 骰子引擎直接解析的标准伤害骰表达式（如 `"1d8+4"`）。
    public var damageRollExpression: String {
        if damageBonus > 0 { return "\(damageDice)+\(damageBonus)" }
        if damageBonus < 0 { return "\(damageDice)\(damageBonus)" }
        return damageDice
    }
}

/// 【职责说明】：单项技能或豁免的最终总修正值计算快照。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ComputedCheckBreakdown: Identifiable, Sendable, Equatable {
    public let id: UUID
    public let name: String
    public let governingKey: String
    public let totalBonus: Int
    public let isProficient: Bool
    public let isExpertise: Bool

    public var formattedBonus: String {
        totalBonus >= 0 ? "+\(totalBonus)" : "\(totalBonus)"
    }
}

/// 【职责说明】：技能熟练配额校验摘要，防止意外多选或提示尚未选满配额。
/// 【设计模式】：检验 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SkillQuotaValidation: Sendable, Equatable {
    public let selectedProficientCount: Int
    public let recommendedQuota: Int
    public let isWithinQuota: Bool
    public let message: String
}

/// 【职责说明】：角色战斗、护甲、负重、技能与施法数值汇总核心领域服务。
/// 【设计模式】：无状态领域服务 (Domain Service)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)。
public enum CharacterCombatCalculator {

    /// 【业务意图】：计算角色某项属性在指定规则下的数值调整值。
    public static func attributeModifier(
        for key: String,
        in character: Character,
        strategy: any IRulesetStrategy
    ) -> Int {
        guard let entry = character.attribute(forKey: key) else { return 0 }
        return strategy.numericModifier(for: entry)
    }

    /// 【业务意图】：计算当前携带重量与负重分级（支持 d20 15×STR 及其他规则默认基数）。
    public static func calculateEncumbrance(for character: Character) -> EncumbranceReport {
        let carried = character.totalCarriedWeight
        let strScore: Int
        if let str = character.attribute(forKey: "STR")?.effectiveScore {
            strScore = max(1, str)
        } else if let phy = character.attribute(forKey: "PHY")?.effectiveScore {
            strScore = max(1, phy)
        } else if let bld = character.attribute(forKey: "BLD")?.effectiveScore {
            strScore = max(1, bld * 3)
        } else {
            strScore = 10
        }

        let effectiveStrength: Double
        switch character.rulesetKind {
        case .classicFantasy, .custom:
            effectiveStrength = Double(strScore)
        case .eldritchMystery:
            effectiveStrength = Double(strScore) / 4.5
        case .narrativeFreeform:
            effectiveStrength = Double(strScore) * 3.0
        }

        let light = effectiveStrength * 5.0
        let heavy = effectiveStrength * 10.0
        let maxCap = effectiveStrength * 15.0

        let tier: EncumbranceTier
        if carried > maxCap {
            tier = .overloaded
        } else if carried > heavy {
            tier = .heavilyEncumbered
        } else if carried > light {
            tier = .encumbered
        } else {
            tier = .light
        }

        return EncumbranceReport(
            carriedWeight: carried,
            lightThreshold: light,
            heavyThreshold: heavy,
            maxCarryCapacity: maxCap,
            tier: tier
        )
    }

    /// 【业务意图】：根据当前已穿戴护甲、盾牌、无甲职业特性（狂战/武僧）以及专长加值自动计算总 AC 与公式说明。
    public static func calculateArmorClass(
        for character: Character,
        strategy: any IRulesetStrategy
    ) -> ArmorClassBreakdown {
        let dexMod = attributeModifier(for: "DEX", in: character, strategy: strategy)
        let conMod = attributeModifier(for: "CON", in: character, strategy: strategy)
        let wisMod = attributeModifier(for: "WIS", in: character, strategy: strategy)
        let strScore = character.attribute(forKey: "STR")?.effectiveScore ?? 10

        let equippedArmors = character.equippedItems.filter { $0.slotKind == .armor }
        let equippedShields = character.equippedItems.filter { $0.slotKind == .shield }
        let featArmorBonus = character.selectedFeats.reduce(0) { $0 + $1.flatArmorBonus }
        let hasMediumAgilityFeat = character.selectedFeats.contains { $0.featId == "feat.medium_armor_agility" }

        let shieldBonus = equippedShields.first?.shieldArmorBonus ?? 0
        let shieldName = equippedShields.first?.name

        if let armor = equippedArmors.first {
            let base = armor.baseArmorClass ?? 10
            let effectiveDex: Int
            switch armor.armorClassKind {
            case .none, .light:
                effectiveDex = dexMod
            case .medium:
                let cap = hasMediumAgilityFeat ? 3 : (armor.maxDexterityBonus ?? 2)
                effectiveDex = min(dexMod, cap)
            case .heavy:
                effectiveDex = 0
            case .shield:
                effectiveDex = dexMod
            }

            let total = base + effectiveDex + shieldBonus + featArmorBonus
            var parts: [String] = ["\(armor.name)(\(base))"]
            if effectiveDex != 0 {
                parts.append(effectiveDex > 0 ? "敏捷(+\(effectiveDex))" : "敏捷(\(effectiveDex))")
            }
            if shieldBonus > 0 {
                parts.append("盾牌(+\(shieldBonus))")
            }
            if featArmorBonus > 0 {
                parts.append("专长(+\(featArmorBonus))")
            }

            let strWarn: String? = (armor.minimumStrengthRequired > 0 && strScore < armor.minimumStrengthRequired)
                ? "力量 \(strScore) 未达到「\(armor.name)」所需 \(armor.minimumStrengthRequired)，移动速度降低 10 尺"
                : nil
            let stealthPenalty = armor.imposesStealthDisadvantage && !(armor.armorClassKind == .medium && hasMediumAgilityFeat)

            return ArmorClassBreakdown(
                totalAC: max(1, total),
                formulaDescription: parts.joined(separator: " + "),
                equippedArmorName: armor.name,
                equippedShieldName: shieldName,
                stealthDisadvantage: stealthPenalty,
                strengthRequirementWarning: strWarn
            )
        }

        // 无甲模式：检测是否属于烬炉狂战或磐石武僧无甲专修
        let isBerserker = character.archetypeTemplateId == "tpl.ember_berserker" || character.archetypeOrClass.contains("狂战")
        let isMonk = character.archetypeTemplateId == "tpl.monolith_monk" || character.archetypeOrClass.contains("武僧")

        let baseAC: Int
        var formulaParts: [String]
        if isMonk && shieldBonus == 0 {
            baseAC = 10 + dexMod + wisMod
            formulaParts = ["无甲气防(10)", "敏捷(\(dexMod >= 0 ? "+\(dexMod)" : "\(dexMod)"))", "感知(\(wisMod >= 0 ? "+\(wisMod)" : "\(wisMod)"))"]
        } else if isBerserker {
            baseAC = 10 + dexMod + conMod
            formulaParts = ["无甲坚躯(10)", "敏捷(\(dexMod >= 0 ? "+\(dexMod)" : "\(dexMod)"))", "体质(\(conMod >= 0 ? "+\(conMod)" : "\(conMod)"))"]
        } else {
            baseAC = 10 + dexMod
            formulaParts = ["基础(10)", "敏捷(\(dexMod >= 0 ? "+\(dexMod)" : "\(dexMod)"))"]
        }

        if shieldBonus > 0 {
            formulaParts.append("盾牌(+\(shieldBonus))")
        }
        if featArmorBonus > 0 {
            formulaParts.append("专长(+\(featArmorBonus))")
        }

        return ArmorClassBreakdown(
            totalAC: max(1, baseAC + shieldBonus + featArmorBonus),
            formulaDescription: formulaParts.joined(separator: " + "),
            equippedArmorName: nil,
            equippedShieldName: shieldName,
            stealthDisadvantage: false,
            strengthRequirementWarning: nil
        )
    }

    /// 【业务意图】：汇总全部已穿戴武器的命中加值与伤害表达式。
    public static func deriveWeaponAttacks(
        for character: Character,
        strategy: any IRulesetStrategy
    ) -> [DerivedAttackProfile] {
        let profBonus = strategy.proficiencyBonus(forLevel: character.levelOrTier)
        let strMod = attributeModifier(for: "STR", in: character, strategy: strategy)
        let dexMod = attributeModifier(for: "DEX", in: character, strategy: strategy)
        let isMonk = character.archetypeTemplateId == "tpl.monolith_monk" || character.archetypeOrClass.contains("武僧")

        let equippedWeapons = character.equippedItems.filter { $0.slotKind == .weapon }
        return equippedWeapons.map { weapon in
            let govKey: String
            let attrMod: Int
            if weapon.isFinesse || (isMonk && (weapon.catalogId == "eq.wpn.monk_iron_staff" || weapon.catalogId == "eq.wpn.iron_dagger")) {
                if dexMod >= strMod {
                    govKey = "DEX"
                    attrMod = dexMod
                } else {
                    govKey = "STR"
                    attrMod = strMod
                }
            } else if weapon.isRanged {
                govKey = "DEX"
                attrMod = dexMod
            } else if let explicit = weapon.attackAttributeKey {
                govKey = explicit
                attrMod = attributeModifier(for: explicit, in: character, strategy: strategy)
            } else {
                govKey = "STR"
                attrMod = strMod
            }

            let proficient = isWeaponProficient(weapon, proficiencies: character.proficiencies)
            let attackBonus = attrMod + (proficient ? profBonus : 0) + weapon.magicAttackBonus
            let damageBonus = attrMod + weapon.magicAttackBonus

            return DerivedAttackProfile(
                id: weapon.id,
                equipmentId: weapon.id,
                weaponName: weapon.name,
                governingAttributeKey: govKey,
                isProficient: proficient,
                attackBonus: attackBonus,
                damageDice: weapon.damageDice ?? "1d4",
                damageBonus: damageBonus,
                damageType: weapon.damageType ?? "钝击",
                propertiesSummary: weapon.properties.joined(separator: " · ")
            )
        }
    }

    private static func isWeaponProficient(_ weapon: CharacterEquipmentEntry, proficiencies: CharacterProficiencies) -> Bool {
        if proficiencies.weaponProficiencies.isEmpty {
            return true
        }
        return proficiencies.weaponProficiencies.contains { prof in
            prof.contains("全部")
                || prof.contains("简易")
                || prof.contains("军用")
                || weapon.name.contains(prof)
                || prof.contains(weapon.name)
                || (weapon.isRanged && (prof.contains("弩") || prof.contains("弓") || prof.contains("火器")))
        }
    }

    /// 【业务意图】：计算角色所有技能的最终总修正值（属性调整值 + 熟练加值×倍率 + 固定加值）。
    public static func computeSkills(
        for character: Character,
        strategy: any IRulesetStrategy
    ) -> [ComputedCheckBreakdown] {
        let profBonus = strategy.proficiencyBonus(forLevel: character.levelOrTier)
        return character.skills.map { skill in
            if let custom = skill.customRating {
                return ComputedCheckBreakdown(
                    id: skill.id,
                    name: skill.name,
                    governingKey: skill.governingAttributeKey,
                    totalBonus: custom,
                    isProficient: skill.proficiencyRank >= 1,
                    isExpertise: skill.proficiencyRank >= 2
                )
            }
            let attrMod = attributeModifier(for: skill.governingAttributeKey, in: character, strategy: strategy)
            let total = attrMod + skill.proficiencyRank * profBonus + skill.flatBonus
            return ComputedCheckBreakdown(
                id: skill.id,
                name: skill.name,
                governingKey: skill.governingAttributeKey,
                totalBonus: total,
                isProficient: skill.proficiencyRank >= 1,
                isExpertise: skill.proficiencyRank >= 2
            )
        }
    }

    /// 【业务意图】：计算六项豁免检定最终总加值（支持 6 级圣钟誓卫魅力灵光兜底或显式 bonusModifier）。
    public static func computeSavingThrows(
        for character: Character,
        strategy: any IRulesetStrategy
    ) -> [ComputedCheckBreakdown] {
        let profBonus = strategy.proficiencyBonus(forLevel: character.levelOrTier)
        let sourceThrows = character.savingThrows.isEmpty
            ? defaultSavingThrows(for: character.attributes)
            : character.savingThrows

        return sourceThrows.map { st in
            let attrMod = attributeModifier(for: st.attributeKey, in: character, strategy: strategy)
            let total = attrMod + (st.isProficient ? profBonus : 0) + st.bonusModifier
            return ComputedCheckBreakdown(
                id: st.id,
                name: st.label,
                governingKey: st.attributeKey,
                totalBonus: total,
                isProficient: st.isProficient,
                isExpertise: false
            )
        }
    }

    /// 【业务意图】：根据当前属性集生成默认全未熟练豁免列表。
    public static func defaultSavingThrows(
        for attributes: [AttributeEntry],
        proficientKeys: Set<String> = []
    ) -> [SavingThrowEntry] {
        attributes.map { attr in
            SavingThrowEntry(
                attributeKey: attr.key,
                label: "\(attr.label)豁免",
                isProficient: proficientKeys.contains(attr.key)
            )
        }
    }

    /// 【业务意图】：计算被动察觉与被动洞察阈值（`10 + 对应技能总加值 + 专长额外加值`）。
    public static func passiveScores(
        for character: Character,
        strategy: any IRulesetStrategy
    ) -> (perception: Int, insight: Int) {
        let computed = computeSkills(for: character, strategy: strategy)
        let featPassive = character.selectedFeats.reduce(0) { $0 + $1.passivePerceptionBonus }

        let percSkill = computed.first { $0.name.contains("察觉") || $0.name.contains("侦查") }
        let percBonus = percSkill?.totalBonus ?? attributeModifier(for: "WIS", in: character, strategy: strategy)
        let passivePerception = 10 + percBonus + character.proficiencies.passivePerceptionBonus + featPassive

        let insightSkill = computed.first { $0.name.contains("洞察") || $0.name.contains("心理学") }
        let insightBonus = insightSkill?.totalBonus ?? attributeModifier(for: "WIS", in: character, strategy: strategy)
        let passiveInsight = 10 + insightBonus + character.proficiencies.passiveInsightBonus

        return (passivePerception, passiveInsight)
    }

    /// 【业务意图】：计算当前技能熟练选取数目与职业推荐配额的一致性。
    public static func validateSkillQuota(
        skills: [SkillEntry],
        blueprint: ArchetypeClassBlueprint?
    ) -> SkillQuotaValidation {
        let selected = skills.filter { $0.proficiencyRank >= 1 }.count
        let quota = blueprint?.skillChoiceQuota ?? 3
        if selected > quota {
            return SkillQuotaValidation(
                selectedProficientCount: selected,
                recommendedQuota: quota,
                isWithinQuota: false,
                message: "已选 \(selected) 项熟练技能（职业基础配额 \(quota) 项，多出部分请确认源于出身或专长）"
            )
        } else if selected < quota {
            return SkillQuotaValidation(
                selectedProficientCount: selected,
                recommendedQuota: quota,
                isWithinQuota: true,
                message: "还可再勾选 \(quota - selected) 项职业熟练技能（已选 \(selected)/\(quota)）"
            )
        }
        return SkillQuotaValidation(
            selectedProficientCount: selected,
            recommendedQuota: quota,
            isWithinQuota: true,
            message: "技能熟练配额恰好满额（\(selected)/\(quota)）"
        )
    }

    /// 【业务意图】：计算角色施法豁免 DC（8 + 熟练加值 + 施法属性调整值）与法术攻击加值。
    public static func spellcastingMetrics(
        for character: Character,
        strategy: any IRulesetStrategy
    ) -> (saveDC: Int, spellAttackBonus: Int)? {
        guard let castKey = character.spellbook.castingAttributeKey else { return nil }
        let profBonus = strategy.proficiencyBonus(forLevel: character.levelOrTier)
        let castMod = attributeModifier(for: castKey, in: character, strategy: strategy)
        return (saveDC: 8 + profBonus + castMod, spellAttackBonus: profBonus + castMod)
    }

    /// 【业务意图】：根据当前装备与专长，一次性重新同步角色的 `armorOrDefense`、摘要与先攻等派生数值。
    public static func synchronizedCharacter(_ character: Character, strategy: any IRulesetStrategy) -> Character {
        var copy = character
        let acBreakdown = calculateArmorClass(for: copy, strategy: strategy)
        copy.armorOrDefense = acBreakdown.totalAC

        let dexMod = attributeModifier(for: "DEX", in: copy, strategy: strategy)
        let featInit = copy.selectedFeats.reduce(0) { $0 + $1.flatInitiativeBonus }
        copy.initiativeBonus = dexMod + featInit

        if !copy.equipmentItems.isEmpty {
            let equippedNames = copy.equippedItems.map(\.name)
            let storedCount = copy.equipmentItems.count - equippedNames.count
            if equippedNames.isEmpty {
                copy.equipmentSummary = copy.equipmentItems.map(\.name).joined(separator: "、")
            } else if storedCount > 0 {
                copy.equipmentSummary = "已装备：\(equippedNames.joined(separator: "、"))；背包另存 \(storedCount) 件"
            } else {
                copy.equipmentSummary = equippedNames.joined(separator: "、")
            }
        }
        copy.updatedAt = Date()
        return copy
    }
}
