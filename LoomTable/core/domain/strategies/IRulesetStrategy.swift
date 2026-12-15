//
//  IRulesetStrategy.swift
//  LoomTable
//
//  【职责说明】：定义桌面角色扮演规则流派抽象策略及四大具体规则实现，支撑规则系统无关架构。
//  【设计模式】：策略模式 (Strategy)。
//  【设计原则】：遵循开闭原则 (OCP)、里氏替换原则 (LSP) 与依赖倒置原则 (DIP)。
//

import Foundation

/// 【职责说明】：描述特定规则系统下的属性解释、修正值格式化、默认属性模板与资源池定义。
/// 【设计模式】：策略模式 (Strategy) 抽象接口。
/// 【设计原则】：遵循开闭原则 (OCP) 与接口隔离原则 (ISP)。
public protocol IRulesetStrategy: Sendable {
    /// 规则流派枚举键
    var kind: RulesetKind { get }
    /// 规则名称
    var title: String { get }
    /// 属性数值合理区间（下限...上限）
    var attributeRange: ClosedRange<Int> { get }
    /// 主防护/防御术语名称（如 "护甲等级 AC"、"闪避阈值"、"防护格"）
    var defenseTerm: String { get }
    /// 位阶术语名称（如 "等级"、"调查资历"、"风骨阶"）
    var tierTerm: String { get }
    /// 意志/理智术语名称（如 "专注意志"、"理智 SAN"、"心锚"）
    var willpowerTerm: String { get }

    /// 根据等级计算通用熟练/专精加值。
    func proficiencyBonus(forLevel level: Int) -> Int

    /// 将属性原值格式化为可直观阅读的判定标签（如 "+3"、"半值 32 / 极难 13"、"★★★"）。
    func formatAttributeEvaluation(for entry: AttributeEntry) -> String

    /// 计算属性调整值（若规则不使用加减调整值则返回 0）。
    func numericModifier(for entry: AttributeEntry) -> Int

    /// 生成新建角色时的默认属性模板。
    func defaultAttributes() -> [AttributeEntry]

    /// 生成新建角色时的默认技能列表。
    func defaultSkills() -> [SkillEntry]

    /// 生成新建角色时的默认职业资源池。
    func defaultResourcePools() -> [ResourcePool]
}

// MARK: - 1. 经典奇幻 d20 精神策略

/// 【职责说明】：实现经典奇幻 d20 流派的属性调整值 `floor((score - 10) / 2)`、熟练阶梯与六维模板。
/// 【设计模式】：具体策略 (Concrete Strategy)。
/// 【设计原则】：遵循里氏替换原则 (LSP) 与单一职责原则 (SRP)。
public struct ClassicFantasyRulesetStrategy: IRulesetStrategy {
    public let kind: RulesetKind = .classicFantasy
    public let title: String = "经典奇幻 · d20"
    public let attributeRange: ClosedRange<Int> = 1...30
    public let defenseTerm: String = "护甲等级 AC"
    public let tierTerm: String = "冒险等级"
    public let willpowerTerm: String = "专注意志"

    public init() {}

    public func proficiencyBonus(forLevel level: Int) -> Int {
        let clamped = max(1, min(20, level))
        return 2 + (clamped - 1) / 4
    }

    public func numericModifier(for entry: AttributeEntry) -> Int {
        let score = entry.effectiveScore
        // 使用精确向下取整公式：如 9 -> -1, 10 -> 0, 11 -> 0, 12 -> +1
        return Int(floor(Double(score - 10) / 2.0))
    }

    public func formatAttributeEvaluation(for entry: AttributeEntry) -> String {
        let mod = numericModifier(for: entry)
        return mod >= 0 ? "+\(mod)" : "\(mod)"
    }

    public func defaultAttributes() -> [AttributeEntry] {
        [
            AttributeEntry(key: "STR", label: "力量", score: 12, isPrimary: false),
            AttributeEntry(key: "DEX", label: "敏捷", score: 14, isPrimary: true),
            AttributeEntry(key: "CON", label: "体质", score: 13, isPrimary: false),
            AttributeEntry(key: "INT", label: "智力", score: 12, isPrimary: false),
            AttributeEntry(key: "WIS", label: "感知", score: 14, isPrimary: true),
            AttributeEntry(key: "CHA", label: "魅力", score: 10, isPrimary: false)
        ]
    }

    public func defaultSkills() -> [SkillEntry] {
        [
            SkillEntry(name: "运动 / 攀爬", governingAttributeKey: "STR", proficiencyRank: 0),
            SkillEntry(name: "潜行 / 灵巧", governingAttributeKey: "DEX", proficiencyRank: 1),
            SkillEntry(name: "奥秘 / 星象", governingAttributeKey: "INT", proficiencyRank: 1),
            SkillEntry(name: "察觉 / 警觉", governingAttributeKey: "WIS", proficiencyRank: 1),
            SkillEntry(name: "交涉 / 游说", governingAttributeKey: "CHA", proficiencyRank: 0)
        ]
    }

    public func defaultResourcePools() -> [ResourcePool] {
        [
            ResourcePool(name: "奥术星位", currentValue: 2, maximumValue: 2, recoveryCadence: "长休恢复"),
            ResourcePool(name: "生命骰", currentValue: 1, maximumValue: 1, recoveryCadence: "长休恢复半数")
        ]
    }
}

// MARK: - 2. 秘境调查 d100 精神策略

/// 【职责说明】：实现百分制调查流派（克苏鲁的呼唤/调查悬疑精神）的半值与五分之一极限阈值算法。
/// 【设计模式】：具体策略 (Concrete Strategy)。
/// 【设计原则】：遵循里氏替换原则 (LSP) 与单一职责原则 (SRP)。
public struct EldritchMysteryRulesetStrategy: IRulesetStrategy {
    public let kind: RulesetKind = .eldritchMystery
    public let title: String = "秘境调查 · d100"
    public let attributeRange: ClosedRange<Int> = 5...99
    public let defenseTerm: String = "闪避阈值"
    public let tierTerm: String = "调查资历"
    public let willpowerTerm: String = "理智值 SAN"

    public init() {}

    public func proficiencyBonus(forLevel level: Int) -> Int {
        max(0, (level - 1) * 5)
    }

    public func numericModifier(for entry: AttributeEntry) -> Int {
        entry.effectiveScore / 2
    }

    public func formatAttributeEvaluation(for entry: AttributeEntry) -> String {
        let score = max(0, entry.effectiveScore)
        let hard = score / 2
        let extreme = score / 5
        return "半\(hard) · 极\(extreme)"
    }

    public func defaultAttributes() -> [AttributeEntry] {
        [
            AttributeEntry(key: "STR", label: "力量", score: 50),
            AttributeEntry(key: "CON", label: "体质", score: 55),
            AttributeEntry(key: "SIZ", label: "体型", score: 55),
            AttributeEntry(key: "DEX", label: "敏捷", score: 60, isPrimary: true),
            AttributeEntry(key: "APP", label: "外貌", score: 50),
            AttributeEntry(key: "INT", label: "智力", score: 70, isPrimary: true),
            AttributeEntry(key: "POW", label: "意志", score: 65, isPrimary: true),
            AttributeEntry(key: "EDU", label: "教育", score: 65)
        ]
    }

    public func defaultSkills() -> [SkillEntry] {
        [
            SkillEntry(name: "侦查细微", governingAttributeKey: "INT", proficiencyRank: 1, customRating: 65),
            SkillEntry(name: "图书馆检索", governingAttributeKey: "EDU", proficiencyRank: 1, customRating: 70),
            SkillEntry(name: "神秘学考据", governingAttributeKey: "INT", proficiencyRank: 1, customRating: 45),
            SkillEntry(name: "心理学洞察", governingAttributeKey: "POW", proficiencyRank: 0, customRating: 40),
            SkillEntry(name: "急救包扎", governingAttributeKey: "INT", proficiencyRank: 0, customRating: 35)
        ]
    }

    public func defaultResourcePools() -> [ResourcePool] {
        [
            ResourcePool(name: "幸运点数", currentValue: 55, maximumValue: 99, recoveryCadence: "幕间检定回升"),
            ResourcePool(name: "魔力余烬", currentValue: 13, maximumValue: 13, recoveryCadence: "每小时恢复 1 点")
        ]
    }
}

// MARK: - 3. 叙事轻规五象策略

/// 【职责说明】：实现注重故事推进的五象风骨轻规则策略，属性取 1~5 阶梯值并以星象阶数展示。
/// 【设计模式】：具体策略 (Concrete Strategy)。
/// 【设计原则】：遵循里氏替换原则 (LSP) 与单一职责原则 (SRP)。
public struct NarrativeFreeformRulesetStrategy: IRulesetStrategy {
    public let kind: RulesetKind = .narrativeFreeform
    public let title: String = "叙事轻规 · 五象"
    public let attributeRange: ClosedRange<Int> = 1...5
    public let defenseTerm: String = "护持格"
    public let tierTerm: String = "叙事位阶"
    public let willpowerTerm: String = "心锚点数"

    public init() {}

    public func proficiencyBonus(forLevel level: Int) -> Int {
        max(1, min(4, (level + 1) / 2))
    }

    public func numericModifier(for entry: AttributeEntry) -> Int {
        entry.effectiveScore
    }

    public func formatAttributeEvaluation(for entry: AttributeEntry) -> String {
        let clamped = max(1, min(5, entry.effectiveScore))
        let filled = String(repeating: "✦", count: clamped)
        let empty = String(repeating: "✧", count: max(0, 5 - clamped))
        return "\(filled)\(empty)"
    }

    public func defaultAttributes() -> [AttributeEntry] {
        [
            AttributeEntry(key: "BLD", label: "胆魄", score: 3, isPrimary: true),
            AttributeEntry(key: "AGT", label: "机敏", score: 3),
            AttributeEntry(key: "INS", label: "洞察", score: 4, isPrimary: true),
            AttributeEntry(key: "LOR", label: "学识", score: 2),
            AttributeEntry(key: "PRE", label: "感召", score: 3)
        ]
    }

    public func defaultSkills() -> [SkillEntry] {
        [
            SkillEntry(name: "险境突围", governingAttributeKey: "BLD", proficiencyRank: 1),
            SkillEntry(name: "言辞攻心", governingAttributeKey: "PRE", proficiencyRank: 1),
            SkillEntry(name: "秘辛推演", governingAttributeKey: "INS", proficiencyRank: 1)
        ]
    }

    public func defaultResourcePools() -> [ResourcePool] {
        [
            ResourcePool(name: "命运织丝", currentValue: 3, maximumValue: 5, recoveryCadence: "完成剧幕奖励")
        ]
    }
}

// MARK: - 4. 自定义通用法则策略

/// 【职责说明】：供桌面主持人自由定制属性体系的策略实现，兼容任意正整数标度。
/// 【设计模式】：具体策略 (Concrete Strategy)。
/// 【设计原则】：遵循开闭原则 (OCP) 与里氏替换原则 (LSP)。
public struct CustomRulesetStrategy: IRulesetStrategy {
    public let kind: RulesetKind = .custom
    public let title: String = "自定义法则"
    public let attributeRange: ClosedRange<Int> = 0...999
    public let defenseTerm: String = "防护值"
    public let tierTerm: String = "位阶"
    public let willpowerTerm: String = "精神值"

    public init() {}

    public func proficiencyBonus(forLevel level: Int) -> Int {
        max(0, level)
    }

    public func numericModifier(for entry: AttributeEntry) -> Int {
        entry.bonusModifier
    }

    public func formatAttributeEvaluation(for entry: AttributeEntry) -> String {
        if entry.bonusModifier == 0 {
            return "值 \(entry.score)"
        }
        let sign = entry.bonusModifier > 0 ? "+" : ""
        return "总 \(entry.effectiveScore) (\(sign)\(entry.bonusModifier))"
    }

    public func defaultAttributes() -> [AttributeEntry] {
        [
            AttributeEntry(key: "PHY", label: "体魄", score: 10, isPrimary: true),
            AttributeEntry(key: "REF", label: "反应", score: 10),
            AttributeEntry(key: "MND", label: "心智", score: 10, isPrimary: true),
            AttributeEntry(key: "WIL", label: "意志", score: 10)
        ]
    }

    public func defaultSkills() -> [SkillEntry] {
        [
            SkillEntry(name: "通用专长 I", governingAttributeKey: "MND", proficiencyRank: 1),
            SkillEntry(name: "通用专长 II", governingAttributeKey: "PHY", proficiencyRank: 0)
        ]
    }

    public func defaultResourcePools() -> [ResourcePool] {
        [
            ResourcePool(name: "核心能量槽", currentValue: 3, maximumValue: 3, recoveryCadence: "按桌规恢复")
        ]
    }
}

// MARK: - 策略注册表

/// 【职责说明】：集中注册并按 `RulesetKind` 派发对应规则策略的注册表，避免业务代码散落 switch 分支。
/// 【设计模式】：策略注册表 (Strategy Registry) + 工厂查找。
/// 【设计原则】：遵循开闭原则 (OCP) 与依赖倒置原则 (DIP)。
public final class RulesetStrategyRegistry: Sendable {
    private let strategies: [RulesetKind: any IRulesetStrategy]

    public init(customStrategies: [any IRulesetStrategy] = []) {
        var map: [RulesetKind: any IRulesetStrategy] = [
            .classicFantasy: ClassicFantasyRulesetStrategy(),
            .eldritchMystery: EldritchMysteryRulesetStrategy(),
            .narrativeFreeform: NarrativeFreeformRulesetStrategy(),
            .custom: CustomRulesetStrategy()
        ]
        for strategy in customStrategies {
            map[strategy.kind] = strategy
        }
        self.strategies = map
    }

    /// 【业务意图】：按规则流派返回对应策略对象，保证总有确定性兜底返回。
    public func strategy(for kind: RulesetKind) -> any IRulesetStrategy {
        strategies[kind] ?? CustomRulesetStrategy()
    }
}
