//
//  CharacterArchetypeTemplates.swift
//  LoomTable
//
//  【职责说明】：提供 100% 原创的跨规则角色原型起手模板库，方便玩家或 GM 在创建角色时一键填充合理数值与装备。
//  【设计模式】：原型模式 (Prototype) + 策略适配工厂。
//  【设计原则】：遵循单一职责原则 (SRP) 与版权原创红线。
//

import Foundation

/// 【职责说明】：描述一套可一键套用的原创角色原型模板。
/// 【设计模式】：原型数据模板。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CharacterArchetypeTemplate: Identifiable, Sendable, Equatable {
    public let id: String
    public let title: String
    public let tagline: String
    public let preferredRuleset: RulesetKind
    public let archetypeOrClass: String
    public let ancestryOrOrigin: String
    public let baseHP: Int
    public let armorOrDefense: Int
    public let initiativeBonus: Int
    public let speedOrMobility: Int
    public let sigil: ArcaneEmblem
    public let accentHex: String
    public let primaryAttributeKeys: Set<String>
    public let starterEquipment: String
    public let starterTraits: [TraitEntry]

    public init(
        id: String,
        title: String,
        tagline: String,
        preferredRuleset: RulesetKind,
        archetypeOrClass: String,
        ancestryOrOrigin: String,
        baseHP: Int,
        armorOrDefense: Int,
        initiativeBonus: Int,
        speedOrMobility: Int,
        sigil: ArcaneEmblem,
        accentHex: String,
        primaryAttributeKeys: Set<String>,
        starterEquipment: String,
        starterTraits: [TraitEntry]
    ) {
        self.id = id
        self.title = title
        self.tagline = tagline
        self.preferredRuleset = preferredRuleset
        self.archetypeOrClass = archetypeOrClass
        self.ancestryOrOrigin = ancestryOrOrigin
        self.baseHP = baseHP
        self.armorOrDefense = armorOrDefense
        self.initiativeBonus = initiativeBonus
        self.speedOrMobility = speedOrMobility
        self.sigil = sigil
        self.accentHex = accentHex
        self.primaryAttributeKeys = primaryAttributeKeys
        self.starterEquipment = starterEquipment
        self.starterTraits = starterTraits
    }
}

/// 【职责说明】：集中管理全套 14 个原创角色原型起手模板（与 `ArchetypeCatalog` 同源联动），支持按规则流派筛选与数值映射。
/// 【设计模式】：原型注册表 (Prototype Registry) + 适配器。
/// 【设计原则】：遵循开闭原则 (OCP) 与代码不重复原则 (DRY)。
public enum CharacterArchetypeTemplateLibrary {
    public static var allTemplates: [CharacterArchetypeTemplate] {
        ArchetypeCatalog.allBlueprints.map { bp in
            let firstLevelTraits = bp.progressionRow(forLevel: 1)?.features ?? []
            return CharacterArchetypeTemplate(
                id: bp.id,
                title: bp.title,
                tagline: bp.tagline,
                preferredRuleset: bp.preferredRuleset,
                archetypeOrClass: bp.title,
                ancestryOrOrigin: bp.ancestrySuggestion,
                baseHP: bp.baseHPAtLevel1,
                armorOrDefense: bp.baseDefenseAtLevel1,
                initiativeBonus: bp.defaultInitiativeBonus,
                speedOrMobility: bp.baseSpeed,
                sigil: bp.sigil,
                accentHex: bp.accentHex,
                primaryAttributeKeys: bp.primaryAttributeKeys,
                starterEquipment: bp.starterEquipmentSummary,
                starterTraits: firstLevelTraits
            )
        }
    }
}
