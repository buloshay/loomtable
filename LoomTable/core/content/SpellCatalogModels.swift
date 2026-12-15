//
//  SpellCatalogModels.swift
//  LoomTable
//
//  【职责说明】：定义「织局 LoomTable」原创法术目录蓝图结构体及转换方法，覆盖 0~9 环全学派法术与高环升阶机制。
//  【设计模式】：原型目录模式 (Catalog / Prototype)。
//  【设计原则】：遵循单一职责原则 (SRP) 与 100% 原创版权红线。
//

import Foundation

/// 【职责说明】：原创法术目录单条法术蓝图。
/// 【设计模式】：不可变蓝图值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SpellBlueprint: Identifiable, Sendable, Equatable, Hashable {
    public let id: String
    public let name: String
    public let circle: Int
    public let school: SpellSchool
    public let castingTime: String
    public let rangeText: String
    public let componentsText: String
    public let durationText: String
    public let isRitual: Bool
    public let requiresConcentration: Bool
    public let baseDiceExpression: String?
    public let effectTag: String
    public let summary: String
    public let upcastRuleText: String
    public let upcastDicePerCircle: String?
    /// 推荐使用/原生习得该法术的职业蓝图 ID 集合
    public let archetypeIds: Set<String>

    public init(
        id: String,
        name: String,
        circle: Int,
        school: SpellSchool,
        castingTime: String = "1 动作",
        rangeText: String = "60 尺",
        componentsText: String = "言语、姿势",
        durationText: String = "立即",
        isRitual: Bool = false,
        requiresConcentration: Bool = false,
        baseDiceExpression: String? = nil,
        effectTag: String,
        summary: String,
        upcastRuleText: String = "",
        upcastDicePerCircle: String? = nil,
        archetypeIds: Set<String>
    ) {
        self.id = id
        self.name = name
        self.circle = max(0, min(9, circle))
        self.school = school
        self.castingTime = castingTime
        self.rangeText = rangeText
        self.componentsText = componentsText
        self.durationText = durationText
        self.isRitual = isRitual
        self.requiresConcentration = requiresConcentration
        self.baseDiceExpression = baseDiceExpression
        self.effectTag = effectTag
        self.summary = summary
        self.upcastRuleText = upcastRuleText
        self.upcastDicePerCircle = upcastDicePerCircle
        self.archetypeIds = archetypeIds
    }

    /// 环阶中文展示标签（戏法 / 1环 ~ 9环）。
    public var circleLabel: String {
        circle == 0 ? "0环 · 戏法" : "\(circle) 环"
    }

    /// 【业务意图】：将目录法术蓝图转换为角色法术书条目。
    /// - Parameters:
    ///   - prepared: 初始是否处于已准备就绪状态。
    ///   - alwaysPrepared: 是否作为常驻誓言/领域法术（不占常规准备上限）。
    public func makeSpellEntry(prepared: Bool = true, alwaysPrepared: Bool = false) -> CharacterSpellEntry {
        CharacterSpellEntry(
            spellId: id,
            name: name,
            circle: circle,
            school: school,
            isPrepared: prepared,
            isAlwaysPrepared: alwaysPrepared,
            isRitual: isRitual,
            requiresConcentration: requiresConcentration,
            castingTime: castingTime,
            rangeText: rangeText,
            componentsText: componentsText,
            durationText: durationText,
            baseDiceExpression: baseDiceExpression,
            effectTag: effectTag,
            summary: summary,
            upcastRuleText: upcastRuleText,
            upcastDicePerCircle: upcastDicePerCircle
        )
    }
}
