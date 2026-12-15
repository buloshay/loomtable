//
//  Item.swift
//  LoomTable
//
//  【职责说明】：定义物品与奥术遗物（Item）完整领域实体，覆盖装备数值、充能、同调与背景传说。
//  【设计模式】：领域实体。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import Foundation

/// 【职责说明】：表示战役中的兵刃、护甲、奥术遗物、线索手札或珍宝。
/// 【设计模式】：领域实体。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct Item: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public let campaignId: UUID
    public var ownerCharacterId: UUID?
    public var ownerNPCId: UUID?
    public var storedLocationId: UUID?
    public var name: String
    public var category: ItemCategory
    public var rarity: ItemRarity
    public var quantity: Int
    public var weightUnit: Double
    public var valueDescription: String
    public var requiresAttunement: Bool
    public var isAttuned: Bool
    public var chargesCurrent: Int
    public var chargesMax: Int
    public var mechanicsSummary: String
    public var loreDescription: String
    public var gmHiddenProperties: String
    public var isIdentified: Bool
    public var tags: [String]
    public var isSample: Bool
    /// Step 4 设定集 Wiki 深化扩展档案（标准估值、流转台账与目录溯源）
    public var wikiProfile: ItemWikiProfile
    public let createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        campaignId: UUID,
        ownerCharacterId: UUID? = nil,
        ownerNPCId: UUID? = nil,
        storedLocationId: UUID? = nil,
        name: String,
        category: ItemCategory = .arcaneRelic,
        rarity: ItemRarity = .uncommon,
        quantity: Int = 1,
        weightUnit: Double = 1.0,
        valueDescription: String = "",
        requiresAttunement: Bool = false,
        isAttuned: Bool = false,
        chargesCurrent: Int = 0,
        chargesMax: Int = 0,
        mechanicsSummary: String = "",
        loreDescription: String = "",
        gmHiddenProperties: String = "",
        isIdentified: Bool = true,
        tags: [String] = [],
        isSample: Bool = false,
        wikiProfile: ItemWikiProfile = ItemWikiProfile(),
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.campaignId = campaignId
        self.ownerCharacterId = ownerCharacterId
        self.ownerNPCId = ownerNPCId
        self.storedLocationId = storedLocationId
        self.name = name
        self.category = category
        self.rarity = rarity
        self.quantity = max(0, quantity)
        self.weightUnit = max(0, weightUnit)
        self.valueDescription = valueDescription
        self.requiresAttunement = requiresAttunement
        self.isAttuned = isAttuned
        let safeMax = max(0, chargesMax)
        self.chargesMax = safeMax
        self.chargesCurrent = max(0, min(chargesCurrent, safeMax))
        self.mechanicsSummary = mechanicsSummary
        self.loreDescription = loreDescription
        self.gmHiddenProperties = gmHiddenProperties
        self.isIdentified = isIdentified
        self.tags = tags
        self.isSample = isSample
        self.wikiProfile = wikiProfile
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
