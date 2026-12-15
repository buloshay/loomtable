//
//  NextGatheringWidget.swift
//  LoomTableWidgets
//
//  【职责说明】：「下次团聚」倒计时小组件（Small / Medium / Large / 锁屏矩形），展示战役名、距下次开团天数或实时进行态、以及筹备清单完成度。
//  【设计模式】：WidgetKit TimelineProvider + 多尺寸自适应视图。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸极简设计系统。
//

import SwiftUI
import WidgetKit

/// 【职责说明】：「下次团聚」小组件时间线条目。
/// 【设计模式】：不可变 TimelineEntry。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct NextGatheringEntry: TimelineEntry, Sendable {
    public let date: Date
    public let snapshot: NextGatheringSnapshot
    public let isDarkTheme: Bool
}

/// 【职责说明】：「下次团聚」时间线提供器，从 App Group 读取共享快照。
/// 【设计模式】：TimelineProvider。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct NextGatheringProvider: TimelineProvider {
    public init() {}

    public func placeholder(in context: Context) -> NextGatheringEntry {
        let preview = WidgetMatrixSnapshot.samplePreview
        return NextGatheringEntry(date: Date(), snapshot: preview.nextGathering, isDarkTheme: preview.isDarkThemePreferred)
    }

    public func getSnapshot(in context: Context, completion: @escaping (NextGatheringEntry) -> Void) {
        let loaded = SharedWidgetSnapshotStore().loadSnapshot() ?? WidgetMatrixSnapshot.samplePreview
        completion(NextGatheringEntry(date: Date(), snapshot: loaded.nextGathering, isDarkTheme: loaded.isDarkThemePreferred))
    }

    public func getTimeline(in context: Context, completion: @escaping (Timeline<NextGatheringEntry>) -> Void) {
        let now = Date()
        let loaded = SharedWidgetSnapshotStore().loadSnapshot() ?? WidgetMatrixSnapshot.samplePreview
        let entry = NextGatheringEntry(date: now, snapshot: loaded.nextGathering, isDarkTheme: loaded.isDarkThemePreferred)
        let refreshDate = Calendar.current.date(byAdding: .minute, value: 30, to: now) ?? now.addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(refreshDate)))
    }
}

/// 【职责说明】：「下次团聚」小组件配置与多尺寸视图。
/// 【设计模式】：Widget 声明视图。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct NextGatheringWidget: Widget {
    public let kind: String = "NextGatheringWidget"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: NextGatheringProvider()) { entry in
            NextGatheringWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    WidgetStarfieldBackdrop(isDark: entry.isDarkTheme, seed: 101)
                }
                .widgetURL(URL(string: entry.snapshot.deepLinkURLString) ?? URL(string: "loomtable://campaign")!)
        }
        .configurationDisplayName("下次团聚")
        .description("实时追踪距离下次开团倒计时、当前战役名及 GM 备团清单完成度。")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular])
    }
}

private struct NextGatheringWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: NextGatheringEntry

    private var primaryInk: Color {
        entry.isDarkTheme ? ArcaneWidgetPalette.inkIvoryPrimary : ArcaneWidgetPalette.inkSepiaDark
    }

    private var secondaryInk: Color {
        entry.isDarkTheme ? ArcaneWidgetPalette.inkIvorySecondary : ArcaneWidgetPalette.inkSepiaMuted
    }

    private var accentColor: Color {
        entry.snapshot.isLiveSessionRunning ? ArcaneWidgetPalette.arcaneEmeraldBright : ArcaneWidgetPalette.brassBright
    }

    var body: some View {
        switch family {
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Image(systemName: "hourglass")
                    Text(entry.snapshot.campaignTitle)
                        .font(.system(size: 11, weight: .bold, design: .serif))
                        .lineLimit(1)
                }
                Text(entry.snapshot.countdownHeadline(referenceDate: entry.date))
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                Text("备团 \(entry.snapshot.prepCompletedCount)/\(entry.snapshot.prepTotalCount)")
                    .font(.system(size: 10, design: .monospaced))
            }
            .frame(maxWidth: .infinity, alignment: .leading)

        case .systemSmall:
            ZStack {
                WidgetBrassCornerFrame(accentColor: accentColor)
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        WidgetAstrolabeCountdownDial(
                            progress: entry.snapshot.prepProgressRatio,
                            isLive: entry.snapshot.isLiveSessionRunning,
                            accentColor: accentColor
                        )
                        .frame(width: 24, height: 24)
                        Text("下次团聚")
                            .font(ArcaneWidgetTypography.microTag)
                            .foregroundStyle(accentColor)
                        Spacer()
                    }

                    Text(entry.snapshot.countdownHeadline(referenceDate: entry.date))
                        .font(ArcaneWidgetTypography.heroTitle)
                        .foregroundStyle(primaryInk)
                        .lineLimit(2)

                    Text(entry.snapshot.campaignTitle)
                        .font(ArcaneWidgetTypography.captionRune)
                        .foregroundStyle(secondaryInk)
                        .lineLimit(1)

                    Spacer(minLength: 2)

                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("筹备度")
                                .font(ArcaneWidgetTypography.microTag)
                                .foregroundStyle(secondaryInk)
                            Spacer()
                            Text("\(entry.snapshot.prepCompletedCount)/\(entry.snapshot.prepTotalCount)")
                                .font(ArcaneWidgetTypography.microTag)
                                .foregroundStyle(accentColor)
                        }
                        WidgetBrassGaugeBar(ratio: entry.snapshot.prepProgressRatio, fillColor: accentColor)
                    }
                }
                .padding(12)
            }

        case .systemMedium:
            ZStack {
                WidgetBrassCornerFrame(accentColor: accentColor)
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Image(systemName: "hourglass")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(accentColor)
                            Text(entry.snapshot.campaignTitle)
                                .font(ArcaneWidgetTypography.captionRune)
                                .foregroundStyle(accentColor)
                                .lineLimit(1)
                        }

                        Text(entry.snapshot.countdownHeadline(referenceDate: entry.date))
                            .font(ArcaneWidgetTypography.numericHero)
                            .foregroundStyle(primaryInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)

                        Text(entry.snapshot.sessionHeadline)
                            .font(ArcaneWidgetTypography.bodyNote)
                            .foregroundStyle(secondaryInk)
                            .lineLimit(1)

                        Spacer(minLength: 2)

                        WidgetBrassGaugeBar(ratio: entry.snapshot.prepProgressRatio, fillColor: accentColor)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(alignment: .leading, spacing: 5) {
                        Text("筹备清单 \(entry.snapshot.prepCompletedCount)/\(entry.snapshot.prepTotalCount)")
                            .font(ArcaneWidgetTypography.microTag)
                            .foregroundStyle(accentColor)

                        if entry.snapshot.agendaPreviews.isEmpty {
                            Text("点击进入备团工坊安排议程。")
                                .font(ArcaneWidgetTypography.bodyNote)
                                .foregroundStyle(secondaryInk)
                        } else {
                            ForEach(entry.snapshot.agendaPreviews.prefix(3), id: \.self) { line in
                                Text("• \(line)")
                                    .font(ArcaneWidgetTypography.bodyNote)
                                    .foregroundStyle(primaryInk)
                                    .lineLimit(1)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(14)
            }

        default:
            ZStack {
                WidgetBrassCornerFrame(accentColor: accentColor)
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Image(systemName: "compass.drawing")
                            .foregroundStyle(accentColor)
                        Text(entry.snapshot.campaignTitle)
                            .font(ArcaneWidgetTypography.captionRune)
                            .foregroundStyle(accentColor)
                        Spacer()
                        Text(entry.snapshot.isLiveSessionRunning ? "进行中" : "待开团")
                            .font(ArcaneWidgetTypography.microTag)
                            .foregroundStyle(accentColor)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(accentColor.opacity(0.18))
                            .clipShape(Capsule())
                    }

                    Text(entry.snapshot.countdownHeadline(referenceDate: entry.date))
                        .font(.system(size: 30, weight: .bold, design: .monospaced))
                        .foregroundStyle(primaryInk)

                    Text(entry.snapshot.sessionHeadline)
                        .font(ArcaneWidgetTypography.heroTitle)
                        .foregroundStyle(primaryInk)

                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("GM 备团筹备度")
                                .font(ArcaneWidgetTypography.microTag)
                                .foregroundStyle(secondaryInk)
                            Spacer()
                            Text("\(entry.snapshot.prepCompletedCount)/\(entry.snapshot.prepTotalCount)")
                                .font(ArcaneWidgetTypography.captionRune)
                                .foregroundStyle(accentColor)
                        }
                        WidgetBrassGaugeBar(ratio: entry.snapshot.prepProgressRatio, fillColor: accentColor)
                    }

                    Divider().overlay(ArcaneWidgetPalette.brassGold.opacity(0.35))

                    Text("近期议程聚焦")
                        .font(ArcaneWidgetTypography.microTag)
                        .foregroundStyle(accentColor)

                    if entry.snapshot.agendaPreviews.isEmpty {
                        Text("尚无待办议程，点击直达 GM 备团工坊。")
                            .font(ArcaneWidgetTypography.bodyNote)
                            .foregroundStyle(secondaryInk)
                    } else {
                        ForEach(entry.snapshot.agendaPreviews.prefix(4), id: \.self) { line in
                            Text("◆ \(line)")
                                .font(ArcaneWidgetTypography.bodyNote)
                                .foregroundStyle(primaryInk)
                                .lineLimit(2)
                        }
                    }

                    Spacer(minLength: 0)
                }
                .padding(16)
            }
        }
    }
}
