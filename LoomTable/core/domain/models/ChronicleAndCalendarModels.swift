//
//  ChronicleAndCalendarModels.swift
//  LoomTable
//
//  【职责说明】：定义战役自定义历法系统（月份、双月相、节日、星期）与编年史大事记领域实体。
//  【设计模式】：领域实体 + 值对象，配合 `CampaignCalendarEngine` 完成纯数学换算与时间轴渲染。
//  【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)。
//

import Foundation

// MARK: - 1. 战役自定义历法值对象

/// 【职责说明】：定义自定义历法中的单个月份（名称、季节、天数与别称）。
/// 【设计模式】：不可变值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CalendarMonthDefinition: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public var name: String
    public var seasonLabel: String
    public var dayCount: Int

    public init(
        id: UUID = UUID(),
        name: String,
        seasonLabel: String = "常季",
        dayCount: Int = 30
    ) {
        self.id = id
        self.name = name
        self.seasonLabel = seasonLabel
        self.dayCount = max(1, min(120, dayCount))
    }
}

/// 【职责说明】：定义世界天空中一颗卫星/月亮的运行周期，支持双月或多月体系与相位偏置。
/// 【设计模式】：不可变值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CalendarMoonDefinition: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public var name: String
    /// 完整朔望周期天数（如 28 天或 17 天）
    public var cycleDays: Int
    /// 绝对第 0 天时的初始偏移天数
    public var phaseOffsetDays: Int
    /// 渲染色调十六进制
    public var colorHex: String

    public init(
        id: UUID = UUID(),
        name: String,
        cycleDays: Int = 28,
        phaseOffsetDays: Int = 0,
        colorHex: String = "#E5C17B"
    ) {
        self.id = id
        self.name = name
        self.cycleDays = max(4, min(360, cycleDays))
        self.phaseOffsetDays = phaseOffsetDays
        self.colorHex = colorHex
    }
}

/// 【职责说明】：定义自定义历法中的固定节日、潮汐奇日或星象庆典。
/// 【设计模式】：不可变值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CalendarFestivalDefinition: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public var name: String
    /// 所属月份索引（0-based）
    public var monthIndex: Int
    /// 所属月内日期（1-based）
    public var day: Int
    public var description: String
    public var isMajorOmen: Bool

    public init(
        id: UUID = UUID(),
        name: String,
        monthIndex: Int,
        day: Int,
        description: String = "",
        isMajorOmen: Bool = false
    ) {
        self.id = id
        self.name = name
        self.monthIndex = max(0, monthIndex)
        self.day = max(1, day)
        self.description = description
        self.isMajorOmen = isMajorOmen
    }
}

/// 【职责说明】：战役历法完整配置（月份序列、星期名称、月相卫星、固定节日与当前世界日期指针）。
/// 【设计模式】：配置值对象 + 预设工厂方法。
/// 【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)。
public struct CampaignCalendarSystem: Codable, Sendable, Equatable, Hashable {
    public var calendarName: String
    public var eraSuffix: String
    public var months: [CalendarMonthDefinition]
    public var weekdayNames: [String]
    public var moons: [CalendarMoonDefinition]
    public var festivals: [CalendarFestivalDefinition]
    public var currentDate: InGameCalendarDate

    public init(
        calendarName: String = "星钟海历",
        eraSuffix: String = "星钟历",
        months: [CalendarMonthDefinition],
        weekdayNames: [String],
        moons: [CalendarMoonDefinition],
        festivals: [CalendarFestivalDefinition],
        currentDate: InGameCalendarDate
    ) {
        self.calendarName = calendarName
        self.eraSuffix = eraSuffix
        self.months = months.isEmpty ? [CalendarMonthDefinition(name: "朔月", seasonLabel: "初季", dayCount: 30)] : months
        self.weekdayNames = weekdayNames.isEmpty ? ["钟曜", "潮曜", "风曜", "铁曜", "雾曜", "星曜", "汐曜"] : weekdayNames
        self.moons = moons
        self.festivals = festivals
        self.currentDate = currentDate
    }

    /// 《雾港星钟 · 潮汐密约》默认原创历法：12 月共 360 天，七曜制，双月（银轮月 28 天 + 暗潮伴星 17 天），6 个原创节日。
    public static func starClockHarborPreset() -> CampaignCalendarSystem {
        let months: [CalendarMonthDefinition] = [
            CalendarMonthDefinition(name: "初霜月", seasonLabel: "寒冬", dayCount: 30),
            CalendarMonthDefinition(name: "冰潮月", seasonLabel: "寒冬", dayCount: 30),
            CalendarMonthDefinition(name: "潜流月", seasonLabel: "寒冬", dayCount: 30),
            CalendarMonthDefinition(name: "醒风月", seasonLabel: "早春", dayCount: 30),
            CalendarMonthDefinition(name: "青苔月", seasonLabel: "早春", dayCount: 30),
            CalendarMonthDefinition(name: "白帆月", seasonLabel: "早春", dayCount: 30),
            CalendarMonthDefinition(name: "炽阳月", seasonLabel: "盛夏", dayCount: 30),
            CalendarMonthDefinition(name: "盐晶月", seasonLabel: "盛夏", dayCount: 30),
            CalendarMonthDefinition(name: "落霞月", seasonLabel: "盛夏", dayCount: 30),
            CalendarMonthDefinition(name: "霜降月", seasonLabel: "深秋", dayCount: 30),
            CalendarMonthDefinition(name: "浓雾月", seasonLabel: "深秋", dayCount: 30),
            CalendarMonthDefinition(name: "熄灯月", seasonLabel: "深秋", dayCount: 30)
        ]
        let moons: [CalendarMoonDefinition] = [
            CalendarMoonDefinition(name: "银轮主月", cycleDays: 28, phaseOffsetDays: 0, colorHex: "#E5C17B"),
            CalendarMoonDefinition(name: "暗潮伴星", cycleDays: 17, phaseOffsetDays: 5, colorHex: "#7EA2D6")
        ]
        let festivals: [CalendarFestivalDefinition] = [
            CalendarFestivalDefinition(name: "铸钟开年祭", monthIndex: 0, day: 1, description: "三座黄铜星钟齐鸣三十六响，祈愿来年航道平安。", isMajorOmen: true),
            CalendarFestivalDefinition(name: "破冰开航日", monthIndex: 3, day: 15, description: "外海浮冰消融，远洋商船队正式解缆。", isMajorOmen: false),
            CalendarFestivalDefinition(name: "夏至校准夜", monthIndex: 6, day: 15, description: "司钟匠公会登塔校对日晷与主星钟齿轮刻度。", isMajorOmen: true),
            CalendarFestivalDefinition(name: "霜降朔潮夜", monthIndex: 9, day: 14, description: "白雾海湾年度最低退潮夜，外礁石堤全线露出水面。", isMajorOmen: true),
            CalendarFestivalDefinition(name: "万灯归港节", monthIndex: 10, day: 22, description: "港民于防波堤点亮鲸油漂灯，祭奠海难逝者。", isMajorOmen: false),
            CalendarFestivalDefinition(name: "岁末封钟夜", monthIndex: 11, day: 30, description: "大钟停摆三刻，全港静默清点账册与誓约。", isMajorOmen: true)
        ]
        return CampaignCalendarSystem(
            calendarName: "雾港星钟海历",
            eraSuffix: "星钟历",
            months: months,
            weekdayNames: ["星曜", "潮曜", "铜曜", "风曜", "雾曜", "盐曜", "静曜"],
            moons: moons,
            festivals: festivals,
            currentDate: InGameCalendarDate(year: 418, monthIndex: 9, day: 15)
        )
    }

    /// 通用十二月大陆历预设（365 天结构）。
    public static func standardTwelveMonthPreset() -> CampaignCalendarSystem {
        let dayCounts = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
        let names = ["玄冬月", "融雪月", "萌芽月", "春雷月", "繁花月", "长昼月", "骄阳月", "金穗月", "收获月", "落叶月", "薄霜月", "长夜月"]
        let seasons = ["冬", "冬", "春", "春", "春", "夏", "夏", "夏", "秋", "秋", "秋", "冬"]
        let months = zip(names, zip(seasons, dayCounts)).map { name, pair in
            CalendarMonthDefinition(name: name, seasonLabel: pair.0, dayCount: pair.1)
        }
        return CampaignCalendarSystem(
            calendarName: "大陆通行历",
            eraSuffix: "纪元",
            months: months,
            weekdayNames: ["日曜", "月曜", "火曜", "水曜", "木曜", "金曜", "土曜"],
            moons: [CalendarMoonDefinition(name: "苍白满月", cycleDays: 30, phaseOffsetDays: 2, colorHex: "#F4EBD7")],
            festivals: [
                CalendarFestivalDefinition(name: "新历祈愿日", monthIndex: 0, day: 1, description: "岁首迎新庆典。", isMajorOmen: false),
                CalendarFestivalDefinition(name: "丰收灯会", monthIndex: 8, day: 15, description: "秋收感恩集市。", isMajorOmen: false)
            ],
            currentDate: InGameCalendarDate(year: 1, monthIndex: 0, day: 1)
        )
    }

    /// 十月潮汐农历预设（360 天 = 10 × 36 天）。
    public static func lunarTenMonthPreset() -> CampaignCalendarSystem {
        let names = ["一汐", "二汐", "三汐", "四汐", "五汐", "六汐", "七汐", "八汐", "九汐", "十汐"]
        let months = names.enumerated().map { idx, name in
            CalendarMonthDefinition(name: "\(name)月", seasonLabel: idx < 5 ? "涨季" : "落季", dayCount: 36)
        }
        return CampaignCalendarSystem(
            calendarName: "十汐星环历",
            eraSuffix: "汐历",
            months: months,
            weekdayNames: ["初日", "次日", "三日", "四日", "五日", "休沐"],
            moons: [CalendarMoonDefinition(name: "碎星月", cycleDays: 18, phaseOffsetDays: 0, colorHex: "#56B497")],
            festivals: [
                CalendarFestivalDefinition(name: "半岁交潮夜", monthIndex: 4, day: 36, description: "涨落季交替节点。", isMajorOmen: true)
            ],
            currentDate: InGameCalendarDate(year: 100, monthIndex: 0, day: 1)
        )
    }
}

/// 【职责说明】：精确的游戏内历法坐标值对象，支持跨年比较、距离测算与时间轴排序。
/// 【设计模式】：可比较值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct InGameCalendarDate: Codable, Sendable, Equatable, Hashable, Comparable {
    public var year: Int
    /// 0-based 月份索引
    public var monthIndex: Int
    /// 1-based 日期
    public var day: Int

    public init(year: Int = 1, monthIndex: Int = 0, day: Int = 1) {
        self.year = year
        self.monthIndex = max(0, monthIndex)
        self.day = max(1, day)
    }

    public static func < (lhs: InGameCalendarDate, rhs: InGameCalendarDate) -> Bool {
        if lhs.year != rhs.year { return lhs.year < rhs.year }
        if lhs.monthIndex != rhs.monthIndex { return lhs.monthIndex < rhs.monthIndex }
        return lhs.day < rhs.day
    }
}

/// 【职责说明】：月相计算输出读数，包括八分月相中文称谓与归一化圆盘相位值。
/// 【设计模式】：计算结果 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct MoonPhaseReading: Identifiable, Sendable, Equatable, Hashable {
    public let id: UUID
    public let moonName: String
    public let colorHex: String
    /// 0.0 = 朔月(全暗), 0.5 = 望月(满月), 1.0 = 回到朔月
    public let cycleProgress: Double
    /// 光照百分比 0.0 ~ 1.0
    public let illumination: Double
    public let phaseName: String
    public let isFullMoon: Bool
    public let isNewMoon: Bool

    public init(
        id: UUID,
        moonName: String,
        colorHex: String,
        cycleProgress: Double,
        illumination: Double,
        phaseName: String,
        isFullMoon: Bool,
        isNewMoon: Bool
    ) {
        self.id = id
        self.moonName = moonName
        self.colorHex = colorHex
        self.cycleProgress = cycleProgress
        self.illumination = illumination
        self.phaseName = phaseName
        self.isFullMoon = isFullMoon
        self.isNewMoon = isNewMoon
    }
}

// MARK: - 2. 编年史大事记领域实体

/// 【职责说明】：编年史大事记类型分类，用于时间轴节点着色、徽章图标与按类过滤。
/// 【设计模式】：分类枚举。
/// 【设计原则】：遵循开闭原则 (OCP)。
public enum ChronicleEventCategory: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case worldHistory
    case sessionRecap
    case combatMilestone
    case questTurningPoint
    case factionShift
    case discovery
    case calendarOmen
    case characterArc

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .worldHistory: return "纪元史诗"
        case .sessionRecap: return "团务实录"
        case .combatMilestone: return "战局转折"
        case .questTurningPoint: return "任务节点"
        case .factionShift: return "势力变局"
        case .discovery: return "秘境发现"
        case .calendarOmen: return "星象节庆"
        case .characterArc: return "人物宿命"
        }
    }

    public var emblem: ArcaneEmblem {
        switch self {
        case .worldHistory: return .hourglass
        case .sessionRecap: return .ancientScroll
        case .combatMilestone: return .crossedBlades
        case .questTurningPoint: return .arcaneKey
        case .factionShift: return .anchorShield
        case .discovery: return .astrolabe
        case .calendarOmen: return .crescentMoon
        case .characterArc: return .ravenQuill
        }
    }

    public var colorHex: String {
        switch self {
        case .worldHistory: return "#C89B54"
        case .sessionRecap: return "#E5C17B"
        case .combatMilestone: return "#D95F4D"
        case .questTurningPoint: return "#DF7435"
        case .factionShift: return "#7EA2D6"
        case .discovery: return "#56B497"
        case .calendarOmen: return "#8B7BE8"
        case .characterArc: return "#D89BC6"
        }
    }
}

/// 【职责说明】：标识编年史条目的来源（手动撰写或系统从团务/战斗/任务自动摘取）。
/// 【设计模式】：来源审计枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum ChronicleEventSource: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case manual
    case autoSession
    case autoCombat
    case autoQuest
    case autoFaction

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .manual: return "手动编撰"
        case .autoSession: return "团务摘录"
        case .autoCombat: return "战报同步"
        case .autoQuest: return "任务推进"
        case .autoFaction: return "声望变动"
        }
    }
}

/// 【职责说明】：编年史时间轴上的单条大事记实体，支持自定义历法日期定位、`[[双向链接]]` 正文、自动去重关联及双轨密注。
/// 【设计模式】：领域实体，配合 SwiftData `ChronicleEventRecord` 持久化。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ChronicleEvent: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public let campaignId: UUID
    public var title: String
    public var summary: String
    public var category: ChronicleEventCategory
    public var source: ChronicleEventSource
    public var inGameDate: InGameCalendarDate
    public var inGameDateLabel: String
    public var sessionNumber: Int?
    public var linkedSessionId: UUID?
    public var linkedEncounterId: UUID?
    public var linkedEntityIds: [UUID]
    public var gmSecretNote: String
    public var isPinnedMilestone: Bool
    public var isRevealedToPlayers: Bool
    public var tags: [String]
    public var isSample: Bool
    public let createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        campaignId: UUID,
        title: String,
        summary: String = "",
        category: ChronicleEventCategory = .sessionRecap,
        source: ChronicleEventSource = .manual,
        inGameDate: InGameCalendarDate = InGameCalendarDate(year: 418, monthIndex: 9, day: 14),
        inGameDateLabel: String = "",
        sessionNumber: Int? = nil,
        linkedSessionId: UUID? = nil,
        linkedEncounterId: UUID? = nil,
        linkedEntityIds: [UUID] = [],
        gmSecretNote: String = "",
        isPinnedMilestone: Bool = false,
        isRevealedToPlayers: Bool = true,
        tags: [String] = [],
        isSample: Bool = false,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.campaignId = campaignId
        self.title = title
        self.summary = summary
        self.category = category
        self.source = source
        self.inGameDate = inGameDate
        self.inGameDateLabel = inGameDateLabel
        self.sessionNumber = sessionNumber
        self.linkedSessionId = linkedSessionId
        self.linkedEncounterId = linkedEncounterId
        self.linkedEntityIds = linkedEntityIds
        self.gmSecretNote = gmSecretNote
        self.isPinnedMilestone = isPinnedMilestone
        self.isRevealedToPlayers = isRevealedToPlayers
        self.tags = tags
        self.isSample = isSample
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
