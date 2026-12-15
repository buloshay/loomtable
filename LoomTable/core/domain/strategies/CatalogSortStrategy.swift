//
//  CatalogSortStrategy.swift
//  LoomTable
//
//  【职责说明】：定义战役列表与角色库的排序策略枚举及可组合排序器。
//  【设计模式】：策略模式 (Strategy)。
//  【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)。
//

import Foundation

/// 【职责说明】：战役目录的排序方式枚举与排序策略实现。
/// 【设计模式】：策略模式 (Strategy)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum CampaignSortOption: String, CaseIterable, Sendable, Identifiable {
    case recentActivity
    case titleAscending
    case newestCreated

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .recentActivity: return "近期活跃"
        case .titleAscending: return "名称顺序"
        case .newestCreated: return "最新创建"
        }
    }

    /// 【业务意图】：对战役集合执行确定性排序，示例标记与近期开团记录可清晰置前。
    public func sort(_ campaigns: [Campaign]) -> [Campaign] {
        switch self {
        case .recentActivity:
            return campaigns.sorted { lhs, rhs in
                let lDate = lhs.lastPlayedAt ?? lhs.updatedAt
                let rDate = rhs.lastPlayedAt ?? rhs.updatedAt
                if lDate != rDate {
                    return lDate > rDate
                }
                return lhs.title.localizedCompare(rhs.title) == .orderedAscending
            }
        case .titleAscending:
            return campaigns.sorted {
                $0.title.localizedCompare($1.title) == .orderedAscending
            }
        case .newestCreated:
            return campaigns.sorted { $0.createdAt > $1.createdAt }
        }
    }
}

/// 【职责说明】：角色库的排序方式枚举与排序策略实现。
/// 【设计模式】：策略模式 (Strategy)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum CharacterSortOption: String, CaseIterable, Sendable, Identifiable {
    case recentlyUpdated
    case levelDescending
    case lowestHealthFirst
    case nameAscending

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .recentlyUpdated: return "近期调整"
        case .levelDescending: return "位阶优先"
        case .lowestHealthFirst: return "伤势危急"
        case .nameAscending: return "姓名顺序"
        }
    }

    /// 【业务意图】：对角色数组按当前策略进行排序。
    public func sort(_ characters: [Character]) -> [Character] {
        switch self {
        case .recentlyUpdated:
            return characters.sorted { $0.updatedAt > $1.updatedAt }
        case .levelDescending:
            return characters.sorted {
                if $0.levelOrTier != $1.levelOrTier {
                    return $0.levelOrTier > $1.levelOrTier
                }
                return $0.name.localizedCompare($1.name) == .orderedAscending
            }
        case .lowestHealthFirst:
            return characters.sorted {
                if $0.healthRatio != $1.healthRatio {
                    return $0.healthRatio < $1.healthRatio
                }
                return $0.name.localizedCompare($1.name) == .orderedAscending
            }
        case .nameAscending:
            return characters.sorted {
                $0.name.localizedCompare($1.name) == .orderedAscending
            }
        }
    }
}
