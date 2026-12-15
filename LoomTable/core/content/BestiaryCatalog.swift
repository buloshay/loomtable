//
//  BestiaryCatalog.swift
//  LoomTable
//
//  【职责说明】：聚合 44 种 100% 原创生物/NPC 模板，提供按 ID、派系、挑战等级区间、角色定位检索以及自动遭遇编排推荐。
//  【设计模式】：外观聚合门面 (Catalog Facade) + 查询过滤策略。
//  【设计原则】：遵循单一职责原则 (SRP) 与迪米特法则 (LoD)。
//

import Foundation

/// 【职责说明】：生物模板图鉴的挑战等级分档筛选键。
/// 【设计模式】：过滤策略枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum BestiaryCRBracket: String, CaseIterable, Sendable, Identifiable, Hashable {
    case all
    case lowTier
    case midTier
    case highTier
    case epicTier

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .all: return "全等级"
        case .lowTier: return "CR ≤ 2 (初期)"
        case .midTier: return "CR 3~6 (中坚)"
        case .highTier: return "CR 7~10 (高危)"
        case .epicTier: return "CR 11+ (传奇)"
        }
    }

    public func matches(_ cr: Double) -> Bool {
        switch self {
        case .all: return true
        case .lowTier: return cr <= 2.0
        case .midTier: return cr > 2.0 && cr <= 6.0
        case .highTier: return cr > 6.0 && cr <= 10.0
        case .epicTier: return cr > 10.0
        }
    }
}

/// 【职责说明】：统一聚合 Part A/B/C 共 44 种原创生物/对手模板，并提供查询与遭遇构建辅助。
/// 【设计模式】：静态目录注册表 (Catalog Registry)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)。
public enum BestiaryCatalog {

    /// 全量 44 种原创生物/对手模板。
    public static let allCreatures: [OriginalCreatureTemplate] =
        BestiaryCatalogPartA.entries
        + BestiaryCatalogPartB.entries
        + BestiaryCatalogPartC.entries

    private static let byId: [String: OriginalCreatureTemplate] = Dictionary(
        uniqueKeysWithValues: allCreatures.map { ($0.id, $0) }
    )

    public static func find(id: String) -> OriginalCreatureTemplate? {
        byId[id]
    }

    /// 【业务意图】：按派系、CR 档位、职责定位与关键字执行多维精确检索。
    public static func search(
        keyword: String = "",
        category: CreatureCategory? = nil,
        crBracket: BestiaryCRBracket = .all,
        roleTag: CreatureRoleTag? = nil
    ) -> [OriginalCreatureTemplate] {
        let trimmed = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        return allCreatures.filter { creature in
            if let category, creature.category != category {
                return false
            }
            if !crBracket.matches(creature.challengeRating) {
                return false
            }
            if let roleTag, creature.roleTag != roleTag {
                return false
            }
            if !trimmed.isEmpty {
                let haystack = "\(creature.name) \(creature.epithet) \(creature.loreSummary) \(creature.tacticsNote) \(creature.category.displayName)"
                if haystack.localizedCaseInsensitiveContains(trimmed) == false {
                    return false
                }
            }
            return true
        }
    }

    /// 【业务意图】：根据玩家小队平均等级自动推荐 3~4 种难度适配的遭遇敌方模板组合。
    public static func recommendedEncounterTemplates(forAveragePartyLevel avgLevel: Int) -> [OriginalCreatureTemplate] {
        let clamped = max(1, min(20, avgLevel))
        let targetCR = Double(clamped)
        let sorted = allCreatures.sorted {
            abs($0.challengeRating - targetCR) < abs($1.challengeRating - targetCR)
        }
        return Array(sorted.prefix(4))
    }
}
