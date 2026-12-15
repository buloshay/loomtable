//
//  Campaign.swift
//  LoomTable
//
//  【职责说明】：定义「织局 LoomTable」的核心根实体——战役（Campaign）。
//  【设计模式】：富领域实体（配合策略模式解释规则，配合状态模式约束生命周期流转）。
//  【设计原则】：遵循单一职责原则 (SRP)，不直接持有 UI 框架或持久化框架类型。
//

import Foundation

/// 【职责说明】：表示一场完整的 TTRPG 桌面战役，作为角色、团务日志、设定集、骰子与战斗遭遇的顶层归属容器。
/// 【设计模式】：富领域模型实体。
/// 【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)。
public struct Campaign: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    /// 战役主标题（例如：《雾港星钟 · 潮汐密约》）
    public var title: String
    /// 战役副标题或一句话钩子
    public var subtitle: String
    /// 战役世界观梗概与开团契约
    public var synopsis: String
    /// 所采用的规则流派
    public var rulesetKind: RulesetKind
    /// 当 rulesetKind == .custom 时，自定义的规则系统名称
    public var customRulesetName: String
    /// 当前用户在桌台上的角色定位（GM 或玩家）
    public var userRole: TableRole
    /// 战役当前生命周期阶段
    public var phase: CampaignPhase
    /// 战役专属点缀十六进制色值（默认黄铜金 #C89B54）
    public var accentHex: String
    /// 战役象征纹章
    public var emblem: ArcaneEmblem
    /// 世界纪元名称（如 "星钟历 412 年"）
    public var worldEra: String
    /// 当前游戏内时间（如 "霜降月 14 日 · 退潮夜"）
    public var currentInGameDate: String
    /// 跑团频率约定（如 "每周五晚 20:00"）
    public var sessionCadence: String
    /// 房规与桌面安全准则备注
    public var houseRulesNotes: String
    /// 风格标签数组
    public var tags: [String]
    /// 是否为内置原创示例战役
    public var isSample: Bool
    /// Step 4 战役自定义历法系统（月份、月相、节日与世界日期指针）
    public var calendarSystem: CampaignCalendarSystem
    public let createdAt: Date
    public var updatedAt: Date
    public var lastPlayedAt: Date?

    public init(
        id: UUID = UUID(),
        title: String,
        subtitle: String = "",
        synopsis: String = "",
        rulesetKind: RulesetKind = .classicFantasy,
        customRulesetName: String = "",
        userRole: TableRole = .gameMaster,
        phase: CampaignPhase = .active,
        accentHex: String = "#C89B54",
        emblem: ArcaneEmblem = .astrolabe,
        worldEra: String = "星钟历",
        currentInGameDate: String = "初秋朔日",
        sessionCadence: String = "每周一团",
        houseRulesNotes: String = "",
        tags: [String] = [],
        isSample: Bool = false,
        calendarSystem: CampaignCalendarSystem = CampaignCalendarSystem.starClockHarborPreset(),
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        lastPlayedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.synopsis = synopsis
        self.rulesetKind = rulesetKind
        self.customRulesetName = customRulesetName
        self.userRole = userRole
        self.phase = phase
        self.accentHex = accentHex
        self.emblem = emblem
        self.worldEra = worldEra
        self.currentInGameDate = currentInGameDate
        self.sessionCadence = sessionCadence
        self.houseRulesNotes = houseRulesNotes
        self.tags = tags
        self.isSample = isSample
        self.calendarSystem = calendarSystem
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.lastPlayedAt = lastPlayedAt
    }

    /// 实际向界面展示的规则标签（优先展示自定义名称）。
    public var resolvedRulesetLabel: String {
        if rulesetKind == .custom {
            let trimmed = customRulesetName.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? rulesetKind.displayName : trimmed
        }
        return rulesetKind.displayName
    }
}
