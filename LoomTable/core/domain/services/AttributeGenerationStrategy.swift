//
//  AttributeGenerationStrategy.swift
//  LoomTable
//
//  【职责说明】：实现三种属性生成方案（点数购买 / 标准数组 / 4d6去最低或3d6随机投掷）与重掷、互换分配算法。
//  【设计模式】：策略模式 (Strategy)。
//  【设计原则】：遵循单一职责原则 (SRP)、开闭原则 (OCP) 与里氏替换原则 (LSP)。
//

import Foundation

/// 【职责说明】：工作台属性生成方式枚举。
/// 【设计模式】：策略选择键。
/// 【设计原则】：遵循开闭原则 (OCP)。
public enum AttributeGenerationMethod: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case pointBuy
    case standardArray
    case randomRoll4d6DropLowest
    case randomRoll3d6

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .pointBuy: return "点数购买"
        case .standardArray: return "标准数组"
        case .randomRoll4d6DropLowest: return "4d6 去低"
        case .randomRoll3d6: return "3d6 直投"
        }
    }

    public var subtitle: String {
        switch self {
        case .pointBuy: return "精准预算自由分配"
        case .standardArray: return "均衡稳定快速套用"
        case .randomRoll4d6DropLowest: return "经典奇幻随机高限"
        case .randomRoll3d6: return "硬核古典纯随机"
        }
    }
}

/// 【职责说明】：单次随机投掷某一组属性的骰面明细与丢弃标注。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct AttributeRollBreakdown: Identifiable, Sendable, Equatable, Hashable {
    public let id: UUID
    public let slotIndex: Int
    public let dice: [DieOutcome]
    public let totalScore: Int

    public init(id: UUID = UUID(), slotIndex: Int, dice: [DieOutcome], totalScore: Int) {
        self.id = id
        self.slotIndex = slotIndex
        self.dice = dice
        self.totalScore = totalScore
    }
}

/// 【职责说明】：封装一次完整的随机属性生成产出（属性列表、每组骰面明细以及可记录入库的 `DiceRoll`）。
/// 【设计模式】：结果 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct AttributeGenerationResult: Sendable, Equatable {
    public let method: AttributeGenerationMethod
    public let attributes: [AttributeEntry]
    public let rollBreakdowns: [AttributeRollBreakdown]
    public let diceRollRecord: DiceRoll?

    public init(
        method: AttributeGenerationMethod,
        attributes: [AttributeEntry],
        rollBreakdowns: [AttributeRollBreakdown] = [],
        diceRollRecord: DiceRoll? = nil
    ) {
        self.method = method
        self.attributes = attributes
        self.rollBreakdowns = rollBreakdowns
        self.diceRollRecord = diceRollRecord
    }
}

/// 【职责说明】：点数购买策略（d20 经典 27 点购买 8~15，同时兼容 d100 与五象规则的预算校验）。
/// 【设计模式】：具体策略 (Concrete Strategy)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct PointBuyAttributeStrategy: Sendable {
    public let rulesetKind: RulesetKind

    public init(rulesetKind: RulesetKind) {
        self.rulesetKind = rulesetKind
    }

    /// 各规则允许的点购单维分值合法区间。
    public var allowedScoreRange: ClosedRange<Int> {
        switch rulesetKind {
        case .classicFantasy: return 8...15
        case .eldritchMystery: return 35...80
        case .narrativeFreeform: return 1...5
        case .custom: return 4...20
        }
    }

    /// 总预算点池。
    public var totalPointBudget: Int {
        switch rulesetKind {
        case .classicFantasy: return 27
        case .eldritchMystery: return 460
        case .narrativeFreeform: return 15
        case .custom: return 48
        }
    }

    /// 【业务意图】：计算单个属性分值在点购规则下的点费消耗（d20：8->0, 9->1 ... 13->5, 14->7, 15->9）。
    public func cost(forScore score: Int) -> Int {
        switch rulesetKind {
        case .classicFantasy:
            let table: [Int: Int] = [8: 0, 9: 1, 10: 2, 11: 3, 12: 4, 13: 5, 14: 7, 15: 9]
            let clamped = max(8, min(15, score))
            return table[clamped] ?? 0
        case .eldritchMystery:
            return max(0, score)
        case .narrativeFreeform:
            return max(1, min(5, score))
        case .custom:
            return max(0, score)
        }
    }

    /// 【业务意图】：计算整组属性列表当前消耗的总点数。
    public func totalSpent(for attributes: [AttributeEntry]) -> Int {
        attributes.reduce(0) { $0 + cost(forScore: $1.score) }
    }

    /// 【业务意图】：计算剩余可支配点购预算（负数表示超出预算）。
    public func remainingPoints(for attributes: [AttributeEntry]) -> Int {
        totalPointBudget - totalSpent(for: attributes)
    }

    /// 【业务意图】：生成初始基准点购属性集合（全基准值且未超预算）。
    public func initialAttributes(from templateAttributes: [AttributeEntry]) -> [AttributeEntry] {
        let baseScore: Int
        switch rulesetKind {
        case .classicFantasy: baseScore = 8
        case .eldritchMystery: baseScore = 50
        case .narrativeFreeform: baseScore = 3
        case .custom: baseScore = 10
        }
        return templateAttributes.map { entry in
            var copy = entry
            copy.score = baseScore
            return copy
        }
    }

    /// 【业务意图】：校验是否可以安全对目标下标属性执行 +1（不超区间上限且剩余预算足够支付边际差价）。
    public func canIncrement(at index: Int, in attributes: [AttributeEntry]) -> Bool {
        guard attributes.indices.contains(index) else { return false }
        let current = attributes[index].score
        let step = (rulesetKind == .eldritchMystery) ? 5 : 1
        let next = current + step
        guard next <= allowedScoreRange.upperBound else { return false }
        let deltaCost = cost(forScore: next) - cost(forScore: current)
        return remainingPoints(for: attributes) >= deltaCost
    }

    /// 【业务意图】：校验是否可以安全对目标下标属性执行 -1（不低于规则下限）。
    public func canDecrement(at index: Int, in attributes: [AttributeEntry]) -> Bool {
        guard attributes.indices.contains(index) else { return false }
        let step = (rulesetKind == .eldritchMystery) ? 5 : 1
        return attributes[index].score - step >= allowedScoreRange.lowerBound
    }
}

/// 【职责说明】：标准数组属性分配策略，支持规则默认高/低均衡数组、互换槽位及按职业主属性智能排布。
/// 【设计模式】：具体策略 (Concrete Strategy)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct StandardArrayAttributeStrategy: Sendable {
    public let rulesetKind: RulesetKind

    public init(rulesetKind: RulesetKind) {
        self.rulesetKind = rulesetKind
    }

    /// 各规则流派的标准降序数组。
    public var standardValues: [Int] {
        switch rulesetKind {
        case .classicFantasy: return [15, 14, 13, 12, 10, 8]
        case .eldritchMystery: return [80, 70, 65, 60, 55, 50, 45, 40]
        case .narrativeFreeform: return [4, 4, 3, 2, 2]
        case .custom: return [14, 12, 12, 10]
        }
    }

    /// 【业务意图】：按职业主属性优先（`isPrimary` 在前）智能分配标准数组。
    public func recommendedAssignment(
        for attributes: [AttributeEntry],
        primaryKeys: Set<String>
    ) -> [AttributeEntry] {
        let sortedValues = standardValues.sorted(by: >)
        let primaryIndices = attributes.indices.filter { primaryKeys.contains(attributes[$0].key) }
        let secondaryIndices = attributes.indices.filter { !primaryKeys.contains(attributes[$0].key) }
        let assignmentOrder = primaryIndices + secondaryIndices

        var result = attributes
        for (rank, attrIdx) in assignmentOrder.enumerated() {
            if sortedValues.indices.contains(rank) {
                result[attrIdx].score = sortedValues[rank]
                result[attrIdx].isPrimary = primaryKeys.contains(result[attrIdx].key)
            }
        }
        return result
    }

    /// 【业务意图】：将指定属性下标与其他下标互换标准数组中的分值，方便玩家微调。
    public func swappingScores(at lhs: Int, and rhs: Int, in attributes: [AttributeEntry]) -> [AttributeEntry] {
        guard attributes.indices.contains(lhs), attributes.indices.contains(rhs), lhs != rhs else {
            return attributes
        }
        var copy = attributes
        let temp = copy[lhs].score
        copy[lhs].score = copy[rhs].score
        copy[rhs].score = temp
        return copy
    }
}

/// 【职责说明】：随机投掷属性生成策略（4d6 去最低 / 3d6 直投 / d100 调查掷骰），支持注入 RNG 复现与单组重掷。
/// 【设计模式】：具体策略 (Concrete Strategy)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)。
public struct RandomRollAttributeStrategy: Sendable {
    public let rulesetKind: RulesetKind
    public let dropLowest: Bool

    public init(rulesetKind: RulesetKind, dropLowest: Bool = true) {
        self.rulesetKind = rulesetKind
        self.dropLowest = dropLowest
    }

    /// 【业务意图】：为全部属性维度生成随机结果与明细骰面，并同步产出可记录的 `DiceRoll` 实例。
    public func generate<R: RandomNumberGenerator>(
        for attributes: [AttributeEntry],
        rollerName: String = "构建工作台",
        using rng: inout R
    ) -> AttributeGenerationResult {
        var updated = attributes
        var breakdowns: [AttributeRollBreakdown] = []
        var allOutcomes: [DieOutcome] = []

        for idx in updated.indices {
            let breakdown = rollSingleSlot(slotIndex: idx, using: &rng)
            updated[idx].score = breakdown.totalScore
            breakdowns.append(breakdown)
            allOutcomes.append(contentsOf: breakdown.dice)
        }

        let totalSum = breakdowns.reduce(0) { $0 + $1.totalScore }
        let exprLabel: String
        switch rulesetKind {
        case .classicFantasy: exprLabel = dropLowest ? "6×(4d6kh3)" : "6×(3d6)"
        case .eldritchMystery: exprLabel = "8×(3d6×5)"
        case .narrativeFreeform: exprLabel = "5×(1d4+1)"
        case .custom: exprLabel = "4×(3d6)"
        }

        let rollRecord = DiceRoll(
            rollerName: rollerName.isEmpty ? "新建角色" : rollerName,
            label: "属性随机锻造",
            expression: exprLabel,
            mode: .normal,
            outcomes: allOutcomes,
            modifier: 0,
            totalResult: totalSum
        )

        return AttributeGenerationResult(
            method: dropLowest ? .randomRoll4d6DropLowest : .randomRoll3d6,
            attributes: updated,
            rollBreakdowns: breakdowns,
            diceRollRecord: rollRecord
        )
    }

    /// 【业务意图】：使用系统随机源便捷生成整组属性。
    public func generate(for attributes: [AttributeEntry], rollerName: String = "构建工作台") -> AttributeGenerationResult {
        var rng = SystemRandomNumberGenerator()
        return generate(for: attributes, rollerName: rollerName, using: &rng)
    }

    /// 【业务意图】：单独重掷指定下标的属性骰组，并更新对应的 `AttributeRollBreakdown` 明细。
    public func rerollSlot<R: RandomNumberGenerator>(
        at index: Int,
        in attributes: [AttributeEntry],
        existingBreakdowns: [AttributeRollBreakdown],
        using rng: inout R
    ) -> (attributes: [AttributeEntry], breakdowns: [AttributeRollBreakdown]) {
        guard attributes.indices.contains(index) else {
            return (attributes, existingBreakdowns)
        }
        var updatedAttrs = attributes
        var updatedBreakdowns = existingBreakdowns
        let newBreakdown = rollSingleSlot(slotIndex: index, using: &rng)
        updatedAttrs[index].score = newBreakdown.totalScore

        if let pos = updatedBreakdowns.firstIndex(where: { $0.slotIndex == index }) {
            updatedBreakdowns[pos] = newBreakdown
        } else {
            updatedBreakdowns.append(newBreakdown)
            updatedBreakdowns.sort { $0.slotIndex < $1.slotIndex }
        }
        return (updatedAttrs, updatedBreakdowns)
    }

    private func rollSingleSlot<R: RandomNumberGenerator>(slotIndex: Int, using rng: inout R) -> AttributeRollBreakdown {
        switch rulesetKind {
        case .classicFantasy:
            let count = dropLowest ? 4 : 3
            var faces = (0..<count).map { _ in Int.random(in: 1...6, using: &rng) }
            var droppedIdx: Int? = nil
            if dropLowest, let minVal = faces.min(), let pos = faces.firstIndex(of: minVal) {
                droppedIdx = pos
            }
            let outcomes = faces.enumerated().map { idx, val in
                DieOutcome(dieKind: .d6, faceValue: val, isDropped: idx == droppedIdx)
            }
            let keptSum = outcomes.filter { !$0.isDropped }.reduce(0) { $0 + $1.faceValue }
            return AttributeRollBreakdown(slotIndex: slotIndex, dice: outcomes, totalScore: keptSum)

        case .eldritchMystery:
            let faces = (0..<3).map { _ in Int.random(in: 1...6, using: &rng) }
            let outcomes = faces.map { DieOutcome(dieKind: .d6, faceValue: $0) }
            let score = faces.reduce(0, +) * 5
            return AttributeRollBreakdown(slotIndex: slotIndex, dice: outcomes, totalScore: max(15, min(90, score)))

        case .narrativeFreeform:
            let face = Int.random(in: 1...4, using: &rng)
            let outcomes = [DieOutcome(dieKind: .d4, faceValue: face)]
            return AttributeRollBreakdown(slotIndex: slotIndex, dice: outcomes, totalScore: min(5, face + 1))

        case .custom:
            let faces = (0..<3).map { _ in Int.random(in: 1...6, using: &rng) }
            let outcomes = faces.map { DieOutcome(dieKind: .d6, faceValue: $0) }
            return AttributeRollBreakdown(slotIndex: slotIndex, dice: outcomes, totalScore: faces.reduce(0, +))
        }
    }
}
