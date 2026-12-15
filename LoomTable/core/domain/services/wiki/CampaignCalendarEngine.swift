//
//  CampaignCalendarEngine.swift
//  LoomTable
//
//  【职责说明】：实现战役自定义历法纯数学换算引擎（双向可逆绝对天数、跨年推进、星期推算、八分月相、节日命中与中文日期文本解析）。
//  【设计模式】：无状态领域计算服务。
//  【设计原则】：遵循单一职责原则 (SRP) 与纯函数确定性。
//

import Foundation

/// 【职责说明】：即将来临的历法节日提醒 DTO。
/// 【设计模式】：投影值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct UpcomingFestivalNotice: Identifiable, Sendable, Equatable {
    public let id: UUID
    public let festival: CalendarFestivalDefinition
    public let targetDate: InGameCalendarDate
    public let daysUntil: Int

    public init(
        id: UUID = UUID(),
        festival: CalendarFestivalDefinition,
        targetDate: InGameCalendarDate,
        daysUntil: Int
    ) {
        self.id = id
        self.festival = festival
        self.targetDate = targetDate
        self.daysUntil = daysUntil
    }
}

/// 【职责说明】：自定义历法数学计算核心引擎。
/// 【设计模式】：领域服务。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum CampaignCalendarEngine {

    /// 单年总天数。
    public static func daysInYear(for calendar: CampaignCalendarSystem) -> Int {
        max(1, calendar.months.reduce(0) { $0 + max(1, $1.dayCount) })
    }

    /// 规范化日期到合法月份与日序边界内。
    public static func normalizedDate(_ date: InGameCalendarDate, in calendar: CampaignCalendarSystem) -> InGameCalendarDate {
        let monthCount = max(1, calendar.months.count)
        let safeMonth = max(0, min(monthCount - 1, date.monthIndex))
        let maxDay = max(1, calendar.months[safeMonth].dayCount)
        let safeDay = max(1, min(maxDay, date.day))
        return InGameCalendarDate(year: date.year, monthIndex: safeMonth, day: safeDay)
    }

    /// 【业务意图】：将游戏内坐标 `(year, monthIndex, day)` 精确映射到连续整数绝对日序号（`Year 1, Month 0, Day 1` = `0`）。
    public static func absoluteDay(for date: InGameCalendarDate, in calendar: CampaignCalendarSystem) -> Int {
        let norm = normalizedDate(date, in: calendar)
        let yearLength = daysInYear(for: calendar)
        let yearOffset = (norm.year - 1) * yearLength
        var monthOffset = 0
        for idx in 0..<norm.monthIndex {
            monthOffset += max(1, calendar.months[idx].dayCount)
        }
        return yearOffset + monthOffset + (norm.day - 1)
    }

    /// 【业务意图】：从绝对日序号逆向还原 `InGameCalendarDate`（支持负数年份、跨多月与 `absoluteDay(date(from:)) == id` 严格可逆）。
    public static func date(fromAbsoluteDay absDay: Int, in calendar: CampaignCalendarSystem) -> InGameCalendarDate {
        let yearLength = daysInYear(for: calendar)
        // 向下取整除法以正确处理负数公元前纪年
        let yearZeroBased = absDay >= 0 ? (absDay / yearLength) : ((absDay - yearLength + 1) / yearLength)
        let dayOfYear = absDay - yearZeroBased * yearLength
        let year = yearZeroBased + 1

        var remaining = dayOfYear
        for (idx, month) in calendar.months.enumerated() {
            let count = max(1, month.dayCount)
            if remaining < count {
                return InGameCalendarDate(year: year, monthIndex: idx, day: remaining + 1)
            }
            remaining -= count
        }
        let lastIdx = max(0, calendar.months.count - 1)
        return InGameCalendarDate(year: year, monthIndex: lastIdx, day: calendar.months[lastIdx].dayCount)
    }

    /// 【业务意图】：将指定日期向前或向后推进 `deltaDays` 天。
    public static func advance(date: InGameCalendarDate, byDays deltaDays: Int, in calendar: CampaignCalendarSystem) -> InGameCalendarDate {
        let abs = absoluteDay(for: date, in: calendar)
        return dateFromAbsolute(abs + deltaDays, in: calendar)
    }

    private static func dateFromAbsolute(_ abs: Int, in calendar: CampaignCalendarSystem) -> InGameCalendarDate {
        date(fromAbsoluteDay: abs, in: calendar)
    }

    /// 计算两个日期之间相隔的天数（`to - from`）。
    public static func daysBetween(_ from: InGameCalendarDate, and to: InGameCalendarDate, in calendar: CampaignCalendarSystem) -> Int {
        absoluteDay(for: to, in: calendar) - absoluteDay(for: from, in: calendar)
    }

    /// 计算星期几名称。
    public static func weekdayName(for date: InGameCalendarDate, in calendar: CampaignCalendarSystem) -> String {
        let names = calendar.weekdayNames
        guard !names.isEmpty else { return "" }
        let abs = absoluteDay(for: date, in: calendar)
        let mod = ((abs % names.count) + names.count) % names.count
        return names[mod]
    }

    /// 【业务意图】：计算指定日期所有卫星的八分月相与照度比。
    public static func moonPhases(on date: InGameCalendarDate, in calendar: CampaignCalendarSystem) -> [MoonPhaseReading] {
        let dayAbs = absoluteDay(for: date, in: calendar)
        return calendar.moons.map { moon in
            let cycle = max(4, moon.cycleDays)
            let shifted = dayAbs + moon.phaseOffsetDays
            let dayInCycle = ((shifted % cycle) + cycle) % cycle
            let progress = Double(dayInCycle) / Double(cycle)
            // 余弦模型：0.0(朔)->0 照度, 0.5(望)->1.0 照度
            let illumination = 0.5 * (1.0 - cos(progress * 2.0 * .pi))
            let phaseName = phaseLabel(for: progress)
            let isFull = Swift.abs(progress - 0.5) <= (0.8 / Double(cycle))
            let isNew = progress <= (0.8 / Double(cycle)) || progress >= (1.0 - 0.8 / Double(cycle))
            return MoonPhaseReading(
                id: moon.id,
                moonName: moon.name,
                colorHex: moon.colorHex,
                cycleProgress: progress,
                illumination: illumination,
                phaseName: phaseName,
                isFullMoon: isFull,
                isNewMoon: isNew
            )
        }
    }

    private static func phaseLabel(for progress: Double) -> String {
        switch progress {
        case ..<0.06, 0.94...: return "朔月(新月)"
        case 0.06..<0.20: return "娥眉初生"
        case 0.20..<0.31: return "上弦半轮"
        case 0.31..<0.44: return "盈凸渐满"
        case 0.44..<0.56: return "望月(满月)"
        case 0.56..<0.69: return "亏凸渐晦"
        case 0.69..<0.81: return "下弦半轮"
        default: return "残月微光"
        }
    }

    /// 查询当天命中的全部节日。
    public static func festivals(on date: InGameCalendarDate, in calendar: CampaignCalendarSystem) -> [CalendarFestivalDefinition] {
        let norm = normalizedDate(date, in: calendar)
        return calendar.festivals.filter { $0.monthIndex == norm.monthIndex && $0.day == norm.day }
    }

    /// 【业务意图】：检索从指定日期起未来 `windowDays` 天内即将到来的节日（供编年史预览与 GM 备团清单自动提示）。
    public static func upcomingFestivals(
        from date: InGameCalendarDate,
        withinDays windowDays: Int = 14,
        in calendar: CampaignCalendarSystem
    ) -> [UpcomingFestivalNotice] {
        let startAbs = absoluteDay(for: date, in: calendar)
        var notices: [UpcomingFestivalNotice] = []
        for offset in 0...max(0, windowDays) {
            let target = Self.date(fromAbsoluteDay: startAbs + offset, in: calendar)
            for fest in festivals(on: target, in: calendar) {
                notices.append(UpcomingFestivalNotice(festival: fest, targetDate: target, daysUntil: offset))
            }
        }
        return notices
    }

    /// 格式化日期文本（如 `"星钟历 418 年 · 霜降月 15 日 · 潮曜"`）。
    public static func formatDate(
        _ date: InGameCalendarDate,
        in calendar: CampaignCalendarSystem,
        includeEra: Bool = true,
        includeWeekday: Bool = true
    ) -> String {
        let norm = normalizedDate(date, in: calendar)
        let monthName = calendar.months[norm.monthIndex].name
        let weekday = weekdayName(for: norm, in: calendar)
        var parts: [String] = []
        if includeEra && !calendar.eraSuffix.isEmpty {
            parts.append("\(calendar.eraSuffix) \(norm.year) 年")
        } else {
            parts.append("第 \(norm.year) 年")
        }
        parts.append("\(monthName) \(norm.day) 日")
        if includeWeekday && !weekday.isEmpty {
            parts.append(weekday)
        }
        return parts.joined(separator: " · ")
    }

    /// 【业务意图】：从自然中文时段字符串（如 `"霜降月 14 日 · 朔潮夜"`）尽力推断历法坐标，供团务自动摘录使用。
    public static func parseApproximateDate(
        from text: String,
        fallback: InGameCalendarDate,
        in calendar: CampaignCalendarSystem
    ) -> InGameCalendarDate {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return fallback }

        var matchedYear = fallback.year
        if let yearRange = trimmed.range(of: #"(\d{1,5})\s*年"#, options: .regularExpression) {
            let digits = trimmed[yearRange].filter(\.isNumber)
            if let y = Int(digits) { matchedYear = y }
        }

        var matchedMonth = fallback.monthIndex
        for (idx, m) in calendar.months.enumerated() {
            if trimmed.contains(m.name) {
                matchedMonth = idx
                break
            }
        }

        var matchedDay = fallback.day
        if let dayRange = trimmed.range(of: #"(\d{1,3})\s*日"#, options: .regularExpression) {
            let digits = trimmed[dayRange].filter(\.isNumber)
            if let d = Int(digits) { matchedDay = d }
        } else {
            // 兜底提取首个数字
            let digits = trimmed.split { !$0.isNumber }.compactMap { Int($0) }
            if let first = digits.first, first <= 120 {
                matchedDay = first
            }
        }

        return normalizedDate(InGameCalendarDate(year: matchedYear, monthIndex: matchedMonth, day: matchedDay), in: calendar)
    }
}
