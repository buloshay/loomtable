//
//  Location.swift
//  LoomTable
//
//  【职责说明】：定义地点（Location）完整领域实体，支持树状地理层级与世界地图归一化坐标定位。
//  【设计模式】：组合树形节点数据结构（通过 parentLocationId 指向父级疆域）。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import Foundation

/// 【职责说明】：表示战役世界中的大陆、城邦、街区、地标或秘境地点。
/// 【设计模式】：领域实体（内含世界地图坐标契约，供后续地图模块直接读取）。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct Location: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public let campaignId: UUID
    public var parentLocationId: UUID?
    public var name: String
    public var scale: LocationScale
    public var regionSubtitle: String
    public var summary: String
    public var sensoryAtmosphere: String
    public var gmSecrets: String
    public var hazardRating: Int
    public var isExplored: Bool
    public var controllingFactionId: UUID?
    /// 世界地图归一化横向坐标（0.0 ~ 1.0），供后续世界地图模块直接落点
    public var mapCoordinateX: Double?
    /// 世界地图归一化纵向坐标（0.0 ~ 1.0）
    public var mapCoordinateY: Double?
    /// 所属地图图层键（如 "overworld"、"underdark"、"harbor"）
    public var mapLayerKey: String
    public var tags: [String]
    public var emblem: ArcaneEmblem
    public var isSample: Bool
    /// Step 4 设定集 Wiki 深化扩展档案（分类、行政治安、传闻、参观记录、Step 6 嵌入地图契约）
    public var wikiProfile: LocationWikiProfile
    public let createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        campaignId: UUID,
        parentLocationId: UUID? = nil,
        name: String,
        scale: LocationScale = .settlement,
        regionSubtitle: String = "",
        summary: String = "",
        sensoryAtmosphere: String = "",
        gmSecrets: String = "",
        hazardRating: Int = 1,
        isExplored: Bool = true,
        controllingFactionId: UUID? = nil,
        mapCoordinateX: Double? = nil,
        mapCoordinateY: Double? = nil,
        mapLayerKey: String = "overworld",
        tags: [String] = [],
        emblem: ArcaneEmblem = .lighthouse,
        isSample: Bool = false,
        wikiProfile: LocationWikiProfile = LocationWikiProfile(),
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.campaignId = campaignId
        self.parentLocationId = parentLocationId
        self.name = name
        self.scale = scale
        self.regionSubtitle = regionSubtitle
        self.summary = summary
        self.sensoryAtmosphere = sensoryAtmosphere
        self.gmSecrets = gmSecrets
        self.hazardRating = max(0, min(10, hazardRating))
        self.isExplored = isExplored
        self.controllingFactionId = controllingFactionId
        self.mapCoordinateX = mapCoordinateX
        self.mapCoordinateY = mapCoordinateY
        self.mapLayerKey = mapLayerKey
        self.tags = tags
        self.emblem = emblem
        self.isSample = isSample
        self.wikiProfile = wikiProfile
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
