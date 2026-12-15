//
//  NPC.swift
//  LoomTable
//
//  【职责说明】：定义非玩家角色（NPC）完整领域实体，支撑战役设定集 Wiki、战斗快速拉取与关系网络。
//  【设计模式】：领域实体，配合仓储抽象进行持久化隔离。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import Foundation

/// 【职责说明】：表示战役中的关键非玩家角色（NPC），包含公开信息与主持人隐藏秘密。
/// 【设计模式】：领域实体。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct NPC: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public let campaignId: UUID
    public var name: String
    public var titleOrRole: String
    public var speciesOrOrigin: String
    public var factionId: UUID?
    public var homeLocationId: UUID?
    public var disposition: NPCDisposition
    public var vitalStatus: EntityVitalStatus
    public var appearanceSummary: String
    public var voiceAndMannerisms: String
    public var publicGoals: String
    public var secretAgenda: String
    public var combatArmorClass: Int
    public var combatMaxHP: Int
    public var quickStatNotes: String
    public var tags: [String]
    public var emblem: ArcaneEmblem
    public var isRevealedToPlayers: Bool
    public var isSample: Bool
    /// Step 4 设定集 Wiki 深化扩展档案（性格、动机、双轨描述、纹章、有向羁绊与生物模板绑定）
    public var wikiProfile: NPCWikiProfile
    public let createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        campaignId: UUID,
        name: String,
        titleOrRole: String = "",
        speciesOrOrigin: String = "凡人",
        factionId: UUID? = nil,
        homeLocationId: UUID? = nil,
        disposition: NPCDisposition = .neutral,
        vitalStatus: EntityVitalStatus = .alive,
        appearanceSummary: String = "",
        voiceAndMannerisms: String = "",
        publicGoals: String = "",
        secretAgenda: String = "",
        combatArmorClass: Int = 11,
        combatMaxHP: Int = 16,
        quickStatNotes: String = "",
        tags: [String] = [],
        emblem: ArcaneEmblem = .waxSeal,
        isRevealedToPlayers: Bool = true,
        isSample: Bool = false,
        wikiProfile: NPCWikiProfile = NPCWikiProfile(),
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.campaignId = campaignId
        self.name = name
        self.titleOrRole = titleOrRole
        self.speciesOrOrigin = speciesOrOrigin
        self.factionId = factionId
        self.homeLocationId = homeLocationId
        self.disposition = disposition
        self.vitalStatus = vitalStatus
        self.appearanceSummary = appearanceSummary
        self.voiceAndMannerisms = voiceAndMannerisms
        self.publicGoals = publicGoals
        self.secretAgenda = secretAgenda
        self.combatArmorClass = max(0, combatArmorClass)
        self.combatMaxHP = max(1, combatMaxHP)
        self.quickStatNotes = quickStatNotes
        self.tags = tags
        self.emblem = emblem
        self.isRevealedToPlayers = isRevealedToPlayers
        self.isSample = isSample
        self.wikiProfile = wikiProfile
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    /// 【业务意图】：解析绑定生物模板 ID（优先读取 `wikiProfile.creatureTemplateId`，兼容 Step 3 写入 `secretAgenda` 的 `"模板标识：<id>"`）。
    public var resolvedTemplateId: String? {
        if let direct = wikiProfile.creatureTemplateId, !direct.isEmpty {
            return direct
        }
        let marker = "模板标识："
        guard let range = secretAgenda.range(of: marker) else { return nil }
        let suffix = secretAgenda[range.upperBound...]
        let end = suffix.firstIndex { $0 == "；" || $0 == ";" || $0 == "\n" || $0 == " " } ?? suffix.endIndex
        let token = String(suffix[..<end]).trimmingCharacters(in: .whitespacesAndNewlines)
        return token.isEmpty ? nil : token
    }

    /// 【业务意图】：解析 NPC 的程序化纹章肖像配置，未单独定制时根据纹章与态度自动派生。
    public var resolvedHeraldry: CharacterHeraldryConfig {
        if let custom = wikiProfile.heraldry {
            return custom
        }
        let primaryHex: String = switch disposition {
        case .devoted, .friendly: "#56B497"
        case .neutral, .unknown: "#C89B54"
        case .wary: "#DF7435"
        case .hostile: "#D95F4D"
        }
        return CharacterHeraldryConfig(
            coreEmblem: emblem,
            shieldStyle: .astrolabeRing,
            pattern: .concentricRings,
            primaryHex: primaryHex,
            secondaryHex: "#141F36",
            mottoRibbon: titleOrRole.isEmpty ? "人物志" : String(titleOrRole.prefix(8)),
            constellationSeed: abs(name.hashValue % 997) + 1
        )
    }
}
