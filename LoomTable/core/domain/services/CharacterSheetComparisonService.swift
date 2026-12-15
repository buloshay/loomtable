//
//  CharacterSheetComparisonService.swift
//  LoomTable
//
//  【职责说明】：计算 2~3 名角色的横向能力对比矩阵（生命、护甲、先攻、被动感知、六维属性优胜者、负重与法术深度）。
//  【设计模式】：无状态领域比较服务 (Domain Service)。
//  【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)。
//

import Foundation

/// 【职责说明】：对比视图中单个比较维度的横向数据行。
/// 【设计模式】：视图投影 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CharacterComparisonRow: Identifiable, Sendable, Equatable {
    public let id: String
    public let metricTitle: String
    public let valuesByCharacterId: [UUID: String]
    public let winningCharacterIds: Set<UUID>
}

/// 【职责说明】：完整的多角色对比分析结果。
/// 【设计模式】：不可变对比报告 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CharacterComparisonReport: Sendable, Equatable {
    public let characters: [Character]
    public let coreCombatRows: [CharacterComparisonRow]
    public let attributeRows: [CharacterComparisonRow]
    public let loadoutAndMagicRows: [CharacterComparisonRow]
}

/// 【职责说明】：生成多名角色卡的多维对比分析报告。
/// 【设计模式】：无状态领域服务 (Domain Service)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum CharacterSheetComparisonService {

    /// 【业务意图】：对传入的 2~3 名角色进行全维度定量对比并标注各项优胜者。
    public static func compare(
        _ characters: [Character],
        registry: RulesetStrategyRegistry
    ) -> CharacterComparisonReport {
        let targets = Array(characters.prefix(3))
        guard !targets.isEmpty else {
            return CharacterComparisonReport(characters: [], coreCombatRows: [], attributeRows: [], loadoutAndMagicRows: [])
        }

        // 1. 核心战备维度
        let levelRow = makeNumericMaxRow(
            id: "cmp.level",
            title: "冒险位阶",
            characters: targets,
            extractor: { $0.levelOrTier },
            formatter: { "Lv.\($0)" }
        )
        let hpRow = makeNumericMaxRow(
            id: "cmp.hp",
            title: "最大生命",
            characters: targets,
            extractor: { $0.maxHP },
            formatter: { "\($0) HP" }
        )
        let acRow = makeNumericMaxRow(
            id: "cmp.ac",
            title: "防御阈值",
            characters: targets,
            extractor: { char in
                let st = registry.strategy(for: char.rulesetKind)
                return char.equipmentItems.isEmpty
                    ? char.armorOrDefense
                    : CharacterCombatCalculator.calculateArmorClass(for: char, strategy: st).totalAC
            },
            formatter: { "AC \($0)" }
        )
        let initRow = makeNumericMaxRow(
            id: "cmp.init",
            title: "先攻顺位",
            characters: targets,
            extractor: { $0.initiativeBonus },
            formatter: { $0 >= 0 ? "+\($0)" : "\($0)" }
        )
        let speedRow = makeNumericMaxRow(
            id: "cmp.speed",
            title: "移动速度",
            characters: targets,
            extractor: { $0.speedOrMobility },
            formatter: { "\($0) 尺" }
        )
        let passiveRow = makeNumericMaxRow(
            id: "cmp.passive",
            title: "被动察觉",
            characters: targets,
            extractor: { char in
                let st = registry.strategy(for: char.rulesetKind)
                return CharacterCombatCalculator.passiveScores(for: char, strategy: st).perception
            },
            formatter: { "\($0)" }
        )

        // 2. 属性对比（收集所有出现过的属性键）
        var seenKeys: [String] = []
        var labelsByKey: [String: String] = [:]
        for char in targets {
            for attr in char.attributes {
                if !seenKeys.contains(attr.key) {
                    seenKeys.append(attr.key)
                    labelsByKey[attr.key] = attr.label
                }
            }
        }
        let attrRows: [CharacterComparisonRow] = seenKeys.map { key in
            let label = labelsByKey[key] ?? key
            return makeNumericMaxRow(
                id: "cmp.attr.\(key)",
                title: "\(label) (\(key))",
                characters: targets,
                extractor: { $0.attribute(forKey: key)?.effectiveScore ?? 0 },
                formatter: { val in val > 0 ? "\(val)" : "—" }
            )
        }

        // 3. 武装与施法深度
        let featRow = makeNumericMaxRow(
            id: "cmp.feats",
            title: "专长数量",
            characters: targets,
            extractor: { $0.selectedFeats.count },
            formatter: { "\($0) 项" }
        )
        let spellRow = makeNumericMaxRow(
            id: "cmp.spells",
            title: "掌握法术",
            characters: targets,
            extractor: { $0.spellbook.knownSpells.count },
            formatter: { "\($0) 道" }
        )
        let slotRow = makeNumericMaxRow(
            id: "cmp.slots",
            title: "剩余法术位",
            characters: targets,
            extractor: { $0.spellbook.slotPools.reduce(0) { $0 + $1.currentSlots } },
            formatter: { "\($0) 槽" }
        )
        let weightRow = makeNumericMaxRow(
            id: "cmp.weight",
            title: "行囊总重",
            characters: targets,
            extractor: { Int($0.totalCarriedWeight.rounded()) },
            formatter: { "\($0) 磅" },
            highlightHighest: false
        )

        return CharacterComparisonReport(
            characters: targets,
            coreCombatRows: [levelRow, hpRow, acRow, initRow, speedRow, passiveRow],
            attributeRows: attrRows,
            loadoutAndMagicRows: [featRow, spellRow, slotRow, weightRow]
        )
    }

    private static func makeNumericMaxRow(
        id: String,
        title: String,
        characters: [Character],
        extractor: (Character) -> Int,
        formatter: (Int) -> String,
        highlightHighest: Bool = true
    ) -> CharacterComparisonRow {
        var values: [UUID: String] = [:]
        var nums: [UUID: Int] = [:]
        for char in characters {
            let v = extractor(char)
            nums[char.id] = v
            values[char.id] = formatter(v)
        }
        var winners: Set<UUID> = []
        if highlightHighest, let maxVal = nums.values.max(), Set(nums.values).count > 1 {
            winners = Set(nums.filter { $0.value == maxVal }.map(\.key))
        }
        return CharacterComparisonRow(
            id: id,
            metricTitle: title,
            valuesByCharacterId: values,
            winningCharacterIds: winners
        )
    }
}
