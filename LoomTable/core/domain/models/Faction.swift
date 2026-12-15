//
//  Faction.swift
//  LoomTable
//
//  【职责说明】：定义阵营与组织（Faction）完整领域实体，追踪势力影响力、队伍声望与敌我关系。
//  【设计模式】：领域实体。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import Foundation

/// 【职责说明】：表示战役中的行会、教团、海港议会或隐秘结社。
/// 【设计模式】：领域实体。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct Faction: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public let campaignId: UUID
    public var name: String
    public var motto: String
    public var emblem: ArcaneEmblem
    public var influenceTier: Int
    /// 玩家队伍在该阵营中的声望值（-100 ~ +100）
    public var reputationScore: Int
    public var headquartersLocationId: UUID?
    public var leaderNPCId: UUID?
    public var publicAgenda: String
    public var hiddenAgenda: String
    public var allyFactionIds: [UUID]
    public var rivalFactionIds: [UUID]
    public var tags: [String]
    public var isSample: Bool
    /// Step 4 设定集 Wiki 深化扩展档案（影响范围、徽记、声望演变与 PC↔派系独立关系度）
    public var wikiProfile: FactionWikiProfile
    public let createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        campaignId: UUID,
        name: String,
        motto: String = "",
        emblem: ArcaneEmblem = .anchorShield,
        influenceTier: Int = 3,
        reputationScore: Int = 0,
        headquartersLocationId: UUID? = nil,
        leaderNPCId: UUID? = nil,
        publicAgenda: String = "",
        hiddenAgenda: String = "",
        allyFactionIds: [UUID] = [],
        rivalFactionIds: [UUID] = [],
        tags: [String] = [],
        isSample: Bool = false,
        wikiProfile: FactionWikiProfile = FactionWikiProfile(),
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.campaignId = campaignId
        self.name = name
        self.motto = motto
        self.emblem = emblem
        self.influenceTier = max(1, min(10, influenceTier))
        self.reputationScore = max(-100, min(100, reputationScore))
        self.headquartersLocationId = headquartersLocationId
        self.leaderNPCId = leaderNPCId
        self.publicAgenda = publicAgenda
        self.hiddenAgenda = hiddenAgenda
        self.allyFactionIds = allyFactionIds
        self.rivalFactionIds = rivalFactionIds
        self.tags = tags
        self.isSample = isSample
        self.wikiProfile = wikiProfile
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    /// 声望的文本评级描述。
    public var reputationLabel: String {
        Self.reputationLabel(for: reputationScore)
    }

    /// 根据给定声望分值返回中文评级标签。
    public static func reputationLabel(for score: Int) -> String {
        switch score {
        case 60...: return "敬崇盟友"
        case 20..<60: return "友好合作"
        case -19..<20: return "中立往来"
        case -59..<(-19): return "冷淡戒备"
        default: return "死敌通缉"
        }
    }

    /// 【业务意图】：解析派系的程序化纹章徽记配置。
    public var resolvedHeraldry: CharacterHeraldryConfig {
        if let custom = wikiProfile.heraldry {
            return custom
        }
        let primaryHex: String = switch reputationScore {
        case 20...: "#56B497"
        case ..<(-19): "#D95F4D"
        default: "#C89B54"
        }
        return CharacterHeraldryConfig(
            coreEmblem: emblem,
            shieldStyle: .octagonTower,
            pattern: .quartered,
            primaryHex: primaryHex,
            secondaryHex: "#141F36",
            mottoRibbon: motto.isEmpty ? String(name.prefix(6)) : String(motto.prefix(8)),
            constellationSeed: abs(name.hashValue % 997) + 17
        )
    }
}
