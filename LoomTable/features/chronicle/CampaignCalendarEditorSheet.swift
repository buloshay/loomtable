//
//  CampaignCalendarEditorSheet.swift
//  LoomTable
//
//  【职责说明】：战役自定义历法配置编辑器（3 套历法预设、月份列表增删/天数配置、多卫星月相周期、自定义节日编辑与实时换算预览）。
//  【设计模式】：MVVM Sheet View + 命令调度。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import SwiftUI

/// 【职责说明】：战役历法定制工作台 Sheet。
/// 【设计模式】：MVVM Sheet View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CampaignCalendarEditorSheet: View {
    @Environment(\.arcaneTheme) private var theme
    private let container: AppContainer
    private let campaign: Campaign

    @State private var calendar: CampaignCalendarSystem
    @State private var newMonthName: String = ""
    @State private var newMonthDays: Int = 30
    @State private var newMoonName: String = ""
    @State private var newMoonCycle: Int = 28
    @State private var newFestName: String = ""
    @State private var newFestMonthIndex: Int = 0
    @State private var newFestDay: Int = 1
    @State private var newFestDesc: String = ""
    @State private var validationError: String? = nil

    public init(container: AppContainer, campaign: Campaign) {
        self.container = container
        self.campaign = campaign
        _calendar = State(initialValue: campaign.calendarSystem)
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(title: "定制世界历法", subtitle: campaign.title) {
                ArcaneButton("取消", variant: .ghostOutline, compact: true) {
                    container.router.dismissSheet()
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    // 1. 预设与基础参数
                    ArcaneCard {
                        VStack(alignment: .leading, spacing: 12) {
                            ArcaneSectionHeader("历法预设与纪元称号", subtitle: "年长 \(CampaignCalendarEngine.daysInYear(for: calendar)) 天")
                            HStack(spacing: 8) {
                                ArcaneButton("雾港星钟历", variant: .parchmentSecondary, compact: true) {
                                    calendar = .starClockHarborPreset()
                                }
                                ArcaneButton("通用十二月", variant: .parchmentSecondary, compact: true) {
                                    calendar = .standardTwelveMonthPreset()
                                }
                                ArcaneButton("十汐星环历", variant: .parchmentSecondary, compact: true) {
                                    calendar = .lunarTenMonthPreset()
                                }
                            }

                            ArcaneTextField(label: "历法体系名称", placeholder: "例如：雾港星钟海历", text: $calendar.calendarName, errorMessage: validationError)
                            ArcaneTextField(label: "纪元前缀", placeholder: "例如：星钟历", text: $calendar.eraSuffix)
                            ArcaneStepper(title: "当前年份", value: $calendar.currentDate.year, range: 1...9999)
                            ArcaneStepper(
                                title: "当前日序 (1~\(max(1, calendar.months[safeMonthIndex].dayCount)))",
                                value: $calendar.currentDate.day,
                                range: 1...max(1, calendar.months[safeMonthIndex].dayCount)
                            )

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(Array(calendar.months.enumerated()), id: \.offset) { idx, m in
                                        ArcaneChipTag(m.name, isSelected: calendar.currentDate.monthIndex == idx) {
                                            calendar.currentDate.monthIndex = idx
                                            calendar.currentDate = CampaignCalendarEngine.normalizedDate(calendar.currentDate, in: calendar)
                                        }
                                    }
                                }
                            }

                            Text("实时换算：\(CampaignCalendarEngine.formatDate(calendar.currentDate, in: calendar))")
                                .font(ArcaneTypography.captionNote.weight(.semibold))
                                .foregroundStyle(theme.brassBrightHighlight)
                        }
                    }

                    // 2. 月份构成
                    ArcaneCard {
                        VStack(alignment: .leading, spacing: 10) {
                            ArcaneSectionHeader("月份结构（\(calendar.months.count) 个月）")
                            ForEach(calendar.months) { month in
                                HStack {
                                    Text("\(month.name) · \(month.seasonLabel)")
                                        .font(ArcaneTypography.captionNote.weight(.semibold))
                                        .foregroundStyle(theme.primaryText)
                                    Spacer()
                                    Text("\(month.dayCount) 天")
                                        .font(ArcaneTypography.numericSmall)
                                        .foregroundStyle(theme.secondaryText)
                                    if calendar.months.count > 1 {
                                        Button {
                                            calendar.months.removeAll { $0.id == month.id }
                                            calendar.currentDate = CampaignCalendarEngine.normalizedDate(calendar.currentDate, in: calendar)
                                        } label: {
                                            Image(systemName: "minus.circle.fill").foregroundStyle(theme.waxSealCrimson)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(8)
                                .background(theme.inputSlotBackground)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                            }

                            HStack(spacing: 8) {
                                ArcaneTextField(label: "", placeholder: "新月份名（如：润潮月）", text: $newMonthName)
                                ArcaneStepper(title: "天", value: $newMonthDays, range: 1...90)
                                ArcaneButton("加月", variant: .parchmentSecondary, compact: true) {
                                    let t = newMonthName.trimmingCharacters(in: .whitespacesAndNewlines)
                                    guard !t.isEmpty else { return }
                                    calendar.months.append(CalendarMonthDefinition(name: t, dayCount: newMonthDays))
                                    newMonthName = ""
                                }
                            }
                        }
                    }

                    // 3. 天体卫星与月相周期
                    ArcaneCard {
                        VStack(alignment: .leading, spacing: 10) {
                            ArcaneSectionHeader("卫星与月相周期（\(calendar.moons.count) 颗）")
                            ForEach(calendar.moons) { moon in
                                HStack {
                                    Text("\(moon.name) · \(moon.cycleDays) 天一循环")
                                        .font(ArcaneTypography.captionNote)
                                        .foregroundStyle(theme.primaryText)
                                    Spacer()
                                    Button {
                                        calendar.moons.removeAll { $0.id == moon.id }
                                    } label: {
                                        Image(systemName: "xmark.circle.fill").foregroundStyle(theme.waxSealCrimson)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            HStack(spacing: 8) {
                                ArcaneTextField(label: "", placeholder: "卫星名（如：幽汐星）", text: $newMoonName)
                                ArcaneStepper(title: "周期", value: $newMoonCycle, range: 4...120)
                                ArcaneButton("加月轮", variant: .parchmentSecondary, compact: true) {
                                    let t = newMoonName.trimmingCharacters(in: .whitespacesAndNewlines)
                                    guard !t.isEmpty else { return }
                                    calendar.moons.append(CalendarMoonDefinition(name: t, cycleDays: newMoonCycle))
                                    newMoonName = ""
                                }
                            }
                        }
                    }

                    // 4. 固定节日配置
                    ArcaneCard {
                        VStack(alignment: .leading, spacing: 10) {
                            ArcaneSectionHeader("历法节日与星象节点（\(calendar.festivals.count) 项）")
                            ForEach(calendar.festivals) { fest in
                                let mName = calendar.months.indices.contains(fest.monthIndex) ? calendar.months[fest.monthIndex].name : "月"
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("\(fest.name) · \(mName) \(fest.day) 日")
                                            .font(ArcaneTypography.captionNote.weight(.semibold))
                                            .foregroundStyle(theme.primaryText)
                                        if !fest.description.isEmpty {
                                            Text(fest.description)
                                                .font(.system(size: 11))
                                                .foregroundStyle(theme.secondaryText)
                                        }
                                    }
                                    Spacer()
                                    Button {
                                        calendar.festivals.removeAll { $0.id == fest.id }
                                    } label: {
                                        Image(systemName: "xmark.circle.fill").foregroundStyle(theme.waxSealCrimson)
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(8)
                                .background(theme.inputSlotBackground)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                            }

                            ArcaneTextField(label: "新节日名称", placeholder: "例如：冬至锚灯夜", text: $newFestName)
                            ArcaneTextField(label: "节日备注", placeholder: "传统习俗或特殊天象效果...", text: $newFestDesc)
                            HStack(spacing: 8) {
                                ArcaneStepper(title: "第几月(1起)", value: Binding(
                                    get: { min(calendar.months.count, newFestMonthIndex + 1) },
                                    set: { newFestMonthIndex = max(0, min(calendar.months.count - 1, $0 - 1)) }
                                ), range: 1...max(1, calendar.months.count))
                                ArcaneStepper(title: "日", value: $newFestDay, range: 1...max(1, calendar.months[min(calendar.months.count - 1, newFestMonthIndex)].dayCount))
                                ArcaneButton("添节日", variant: .parchmentSecondary, compact: true) {
                                    let t = newFestName.trimmingCharacters(in: .whitespacesAndNewlines)
                                    guard !t.isEmpty else { return }
                                    calendar.festivals.append(CalendarFestivalDefinition(
                                        name: t,
                                        monthIndex: newFestMonthIndex,
                                        day: newFestDay,
                                        description: newFestDesc.trimmingCharacters(in: .whitespacesAndNewlines)
                                    ))
                                    newFestName = ""
                                    newFestDesc = ""
                                }
                            }
                        }
                    }

                    ArcaneButton("保存历法配置", systemImage: "checkmark.seal.fill", variant: .brassPrimary, fullWidth: true) {
                        saveCalendar()
                    }
                    .accessibilityIdentifier("calendarEditor.saveButton")
                }
                .padding(ArcaneMetrics.spacingM)
                .padding(.bottom, 40)
            }
        }
        .arcaneBackdrop(starSeed: 827, showStarMap: false)
    }

    private var safeMonthIndex: Int {
        max(0, min(calendar.months.count - 1, calendar.currentDate.monthIndex))
    }

    private func saveCalendar() {
        validationError = nil
        calendar.currentDate = CampaignCalendarEngine.normalizedDate(calendar.currentDate, in: calendar)
        do {
            try DomainValidator.validate(calendar)
            let cmd = UpdateCampaignCalendarCommand(
                previous: campaign,
                newCalendar: calendar,
                repository: container.campaignRepository,
                eventBus: container.eventBus
            )
            try container.commandHistory.perform(cmd)
            container.router.dismissSheet()
        } catch let err as DomainValidationError {
            validationError = err.message
            container.sensoryDispatcher.dispatch(.waxSealStamp)
        } catch {
            container.router.showToast("保存历法失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }
}
