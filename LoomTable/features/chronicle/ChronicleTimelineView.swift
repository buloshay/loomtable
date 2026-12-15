//
//  ChronicleTimelineView.swift
//  LoomTable
//
//  【职责说明】：呈现编年史时间线主视图：自定义历法仪表盘（月相/节日/日期推进）、交互式时间标尺（缩放/定位）、自动摘取同步条、「上次发生了什么」入口与大事记时间轴。
//  【设计模式】：MVVM View。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸非标美学。
//

import SwiftUI

/// 【职责说明】：战役编年史时间线主视图。
/// 【设计模式】：MVVM View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ChronicleTimelineView: View {
    @Environment(\.arcaneTheme) private var theme
    @State private var viewModel: ChronicleTimelineViewModel
    private let container: AppContainer

    public init(campaignId: UUID, container: AppContainer) {
        self.container = container
        self._viewModel = State(initialValue: ChronicleTimelineViewModel(campaignId: campaignId, container: container))
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(
                title: "编年史时间线",
                subtitle: viewModel.calendar.calendarName,
                onBack: { container.router.popCampaignPath() }
            ) {
                HStack(spacing: 8) {
                    ArcaneButton("前情", systemImage: "text.bubble.fill", variant: .parchmentSecondary, compact: true) {
                        viewModel.openLastTimeRecap()
                    }
                    .accessibilityIdentifier("chronicle.lastTimeRecapButton")

                    ArcaneButton("记事", systemImage: "plus", variant: .brassPrimary, compact: true) {
                        viewModel.openCreateEvent()
                    }
                    .accessibilityIdentifier("chronicle.createEventButton")
                }
            }

            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    VStack(spacing: ArcaneMetrics.spacingM) {
                        calendarAstrolabeCard
                        if !viewModel.pendingAutoExtractEvents.isEmpty {
                            autoExtractBanner
                        }
                        timelineRulerCard(scrollProxy: proxy)
                        filterAndSortBar
                        eventsTimelineList
                    }
                    .padding(.horizontal, ArcaneMetrics.spacingM)
                    .padding(.top, ArcaneMetrics.spacingM)
                    .padding(.bottom, 120)
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .arcaneBackdrop(starSeed: 809, showStarMap: true)
    }

    // MARK: - 1. 历法天象与世界时刻仪表卡

    private var calendarAstrolabeCard: some View {
        ArcaneCard(showContourBackdrop: true, contourSeed: 912, showCandleGlow: true) {
            VStack(alignment: .leading, spacing: 12) {
                ArcaneSectionHeader("当前世界时刻", subtitle: viewModel.calendar.calendarName) {
                    ArcaneButton("定制历法", systemImage: "calendar.badge.clock", variant: .ghostOutline, compact: true) {
                        viewModel.openCalendarEditor()
                    }
                    .accessibilityIdentifier("chronicle.editCalendarButton")
                }

                Text(viewModel.formattedCurrentDate)
                    .font(ArcaneTypography.pageTitle)
                    .foregroundStyle(theme.brassBrightHighlight)
                    .accessibilityIdentifier("chronicle.currentDateText")

                // 卫星月相实时绘制条
                if !viewModel.currentMoonReadings.isEmpty {
                    HStack(spacing: 12) {
                        ForEach(viewModel.currentMoonReadings) { moon in
                            HStack(spacing: 8) {
                                LunarPhaseOrbCanvas(reading: moon)
                                    .frame(width: 34, height: 34)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(moon.moonName)
                                        .font(ArcaneTypography.microRune)
                                        .foregroundStyle(theme.primaryText)
                                    Text("\(moon.phaseName) · \(Int(moon.illumination * 100))%")
                                        .font(.system(size: 11))
                                        .foregroundStyle(theme.secondaryText)
                                }
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(theme.inputSlotBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                    }
                }

                // 当日与近期节日提醒
                if !viewModel.todayFestivals.isEmpty {
                    ForEach(viewModel.todayFestivals) { fest in
                        HStack(spacing: 8) {
                            ArcaneChipTag("今日节庆：\(fest.name)", systemImage: "sparkles", tintColor: theme.candleAccent)
                            Text(fest.description)
                                .font(.system(size: 11))
                                .foregroundStyle(theme.secondaryText)
                                .lineLimit(1)
                        }
                    }
                } else if let nextFest = viewModel.upcomingFestivals.first {
                    Text("临近节庆：\(nextFest.daysUntil) 天后为「\(nextFest.festival.name)」")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.emeraldSuccess)
                }

                // 快捷推进历法日期按钮组
                HStack(spacing: 8) {
                    ArcaneButton("-1 天", variant: .ghostOutline, compact: true) {
                        viewModel.advanceInGameDays(-1)
                    }
                    ArcaneButton("+1 天", variant: .parchmentSecondary, compact: true) {
                        viewModel.advanceInGameDays(1)
                    }
                    .accessibilityIdentifier("chronicle.advanceDayButton")
                    ArcaneButton("+7 天", variant: .parchmentSecondary, compact: true) {
                        viewModel.advanceInGameDays(7)
                    }
                    Spacer()
                }
            }
        }
    }

    // MARK: - 2. 团务与战报自动摘取横幅

    private var autoExtractBanner: some View {
        ArcaneCard(accentColor: theme.emeraldSuccess, padding: 14) {
            HStack(spacing: 12) {
                Image(systemName: "arrow.triangle.2.circlepath.doc.on.clipboard")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(theme.emeraldSuccess)
                VStack(alignment: .leading, spacing: 2) {
                    Text("发现 \(viewModel.pendingAutoExtractEvents.count) 条未同步团务/战斗里程碑")
                        .font(ArcaneTypography.captionNote.weight(.semibold))
                        .foregroundStyle(theme.primaryText)
                    Text("一键摘取成编年史大事记并自动挂载 [[地点]] 与 [[NPC]]。")
                        .font(.system(size: 11))
                        .foregroundStyle(theme.secondaryText)
                }
                Spacer()
                ArcaneButton("同步", variant: .brassPrimary, compact: true) {
                    viewModel.autoExtractMissingEvents()
                }
                .accessibilityIdentifier("chronicle.autoSyncButton")
            }
        }
    }

    // MARK: - 3. 缩放式黄铜时间标尺

    private func timelineRulerCard(scrollProxy: ScrollViewProxy) -> some View {
        let bounds = viewModel.rulerAxisBounds
        return ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("星轨时间轴缩放与定位") {
                    ArcaneChipTag(viewModel.sortDescending ? "倒序" : "正序", systemImage: "arrow.up.arrow.down") {
                        viewModel.sortDescending.toggle()
                    }
                }

                ArcaneSegmentedControl(
                    options: ChronicleTimelineZoomLevel.allCases,
                    selection: $viewModel.zoomLevel
                ) { $0.displayName }

                ChronicleAxisRulerCanvas(
                    markers: bounds.markers,
                    currentAbsoluteDay: bounds.currentDay,
                    minAbsoluteDay: bounds.minDay,
                    maxAbsoluteDay: bounds.maxDay
                ) { eventId in
                    container.sensoryDispatcher.dispatch(.brassLatch)
                    viewModel.selectedEventId = eventId
                    withAnimation(ArcaneMetrics.mechanicalSpring) {
                        scrollProxy.scrollTo(eventId, anchor: .center)
                    }
                }
                .frame(height: 58)
                .background(theme.inputSlotBackground)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
    }

    // MARK: - 4. 类别过滤条

    private var filterAndSortBar: some View {
        VStack(spacing: 8) {
            ArcaneTextField(label: "", placeholder: "检索大事记标题、纪元日期或标签...", text: $viewModel.searchKeyword, systemImage: "magnifyingglass")

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ArcaneChipTag("全部", isSelected: viewModel.selectedCategory == nil) {
                        viewModel.selectedCategory = nil
                    }
                    ForEach(ChronicleEventCategory.allCases) { cat in
                        ArcaneChipTag(cat.displayName, tintColor: Color(hex: cat.colorHex), isSelected: viewModel.selectedCategory == cat) {
                            viewModel.selectedCategory = (viewModel.selectedCategory == cat) ? nil : cat
                        }
                    }
                }
            }
        }
    }

    // MARK: - 5. 大事记时间轴流水

    @ViewBuilder
    private var eventsTimelineList: some View {
        let list = viewModel.filteredEvents
        if list.isEmpty {
            ArcaneEmptyState(
                title: "当前时间窗口尚无记事",
                message: "点击右上角「记事」落笔一条新大事记，或切换至「全景纪元」视图查看所有历史。",
                dieKind: .d10,
                primaryActionTitle: "录入大事记",
                primaryAction: { viewModel.openCreateEvent() }
            )
        } else {
            LazyVStack(spacing: 12) {
                ForEach(list) { ev in
                    eventTimelineRow(ev)
                        .id(ev.id)
                }
            }
        }
    }

    private func eventTimelineRow(_ ev: ChronicleEvent) -> some View {
        let accent = Color(hex: ev.category.colorHex)
        let isFocused = viewModel.selectedEventId == ev.id
        return ArcaneCard(accentColor: isFocused ? theme.brassBrightHighlight : accent, showCandleGlow: ev.isPinnedMilestone, padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    ArcaneSigilCanvas(emblem: ev.category.emblem, accentColor: accent)
                        .frame(width: 28, height: 28)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(ev.inGameDateLabel.isEmpty ? CampaignCalendarEngine.formatDate(ev.inGameDate, in: viewModel.calendar) : ev.inGameDateLabel)
                            .font(ArcaneTypography.microRune)
                            .foregroundStyle(theme.brassBrightHighlight)
                        Text(ev.title)
                            .font(ArcaneTypography.cardTitle)
                            .foregroundStyle(theme.primaryText)
                    }
                    Spacer()
                    ArcaneChipTag(ev.category.displayName, tintColor: accent)
                }

                WikiRichLinkedTextView(
                    text: ev.summary,
                    refs: viewModel.allRefs,
                    onTapResolvedLink: { ref in
                        container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: ref.kind, entityId: ref.id)
                    }
                )

                HStack(spacing: 8) {
                    ArcaneChipTag(ev.source.displayName)
                    if ev.isPinnedMilestone {
                        ArcaneChipTag("关键里程碑", systemImage: "pin.fill", tintColor: theme.candleAccent)
                    }
                    Spacer()
                    Button {
                        viewModel.openEditEvent(ev)
                    } label: {
                        Text("编辑")
                            .font(ArcaneTypography.microRune)
                            .foregroundStyle(theme.brassPrimary)
                    }
                    .buttonStyle(.plain)

                    Button {
                        viewModel.deleteEvent(ev)
                    } label: {
                        Text("移除")
                            .font(ArcaneTypography.microRune)
                            .foregroundStyle(theme.waxSealCrimson)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("chronicle.eventCard.\(ev.title)")
    }
}
