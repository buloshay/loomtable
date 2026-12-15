//
//  EquipmentCatalogModels.swift
//  LoomTable
//
//  【职责说明】：定义「织局 LoomTable」原创装备目录模型与条目工厂，统一提供武器、护甲、盾牌、仪具、法器与补给模板。
//  【设计模式】：原型目录模式 (Catalog / Prototype)。
//  【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)。
//

import Foundation

/// 【职责说明】：装备目录内的单件原创物品蓝图，可直接实例化为角色行囊条目。
/// 【设计模式】：原型蓝图结构体。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct EquipmentBlueprint: Identifiable, Sendable, Equatable, Hashable {
    public let id: String
    public let name: String
    public let slotKind: EquipmentSlotKind
    public let rarity: ItemRarity
    public let unitWeight: Double
    public let valueText: String
    public let attackAttributeKey: String?
    public let isFinesse: Bool
    public let isRanged: Bool
    public let damageDice: String?
    public let damageType: String?
    public let magicAttackBonus: Int
    public let armorClassKind: ArmorWeightClass
    public let baseArmorClass: Int?
    public let maxDexterityBonus: Int?
    public let shieldArmorBonus: Int
    public let minimumStrengthRequired: Int
    public let imposesStealthDisadvantage: Bool
    public let properties: [String]
    public let description: String

    public init(
        id: String,
        name: String,
        slotKind: EquipmentSlotKind,
        rarity: ItemRarity = .common,
        unitWeight: Double,
        valueText: String,
        attackAttributeKey: String? = nil,
        isFinesse: Bool = false,
        isRanged: Bool = false,
        damageDice: String? = nil,
        damageType: String? = nil,
        magicAttackBonus: Int = 0,
        armorClassKind: ArmorWeightClass = .none,
        baseArmorClass: Int? = nil,
        maxDexterityBonus: Int? = nil,
        shieldArmorBonus: Int = 0,
        minimumStrengthRequired: Int = 0,
        imposesStealthDisadvantage: Bool = false,
        properties: [String] = [],
        description: String
    ) {
        self.id = id
        self.name = name
        self.slotKind = slotKind
        self.rarity = rarity
        self.unitWeight = max(0, unitWeight)
        self.valueText = valueText
        self.attackAttributeKey = attackAttributeKey
        self.isFinesse = isFinesse
        self.isRanged = isRanged
        self.damageDice = damageDice
        self.damageType = damageType
        self.magicAttackBonus = magicAttackBonus
        self.armorClassKind = armorClassKind
        self.baseArmorClass = baseArmorClass
        self.maxDexterityBonus = maxDexterityBonus
        self.shieldArmorBonus = shieldArmorBonus
        self.minimumStrengthRequired = minimumStrengthRequired
        self.imposesStealthDisadvantage = imposesStealthDisadvantage
        self.properties = properties
        self.description = description
    }

    /// 【业务意图】：将目录蓝图实例化为可放入角色卡背包与装备栏的 `CharacterEquipmentEntry`。
    /// - Parameters:
    ///   - equipped: 初始是否处于穿戴或持握生效状态。
    ///   - quantity: 初始数量，默认为 1。
    public func makeEquipmentEntry(equipped: Bool = false, quantity: Int = 1) -> CharacterEquipmentEntry {
        CharacterEquipmentEntry(
            catalogId: id,
            name: name,
            slotKind: slotKind,
            rarity: rarity,
            unitWeight: unitWeight,
            quantity: quantity,
            isEquipped: equipped,
            attackAttributeKey: attackAttributeKey,
            isFinesse: isFinesse,
            isRanged: isRanged,
            damageDice: damageDice,
            damageType: damageType,
            magicAttackBonus: magicAttackBonus,
            armorClassKind: armorClassKind,
            baseArmorClass: baseArmorClass,
            maxDexterityBonus: maxDexterityBonus,
            shieldArmorBonus: shieldArmorBonus,
            minimumStrengthRequired: minimumStrengthRequired,
            imposesStealthDisadvantage: imposesStealthDisadvantage,
            valueText: valueText,
            properties: properties,
            notes: description
        )
    }
}
