//
//  CampaignPulseWidget.swift
//  LoomTableWidgets
//
//  【职责说明】：「战役脉搏」小组件（Small / Medium / Large），呈递进行中任务数、未解悬念、历法双月与最新编年史事件摘要。
//  【设计模式】：WidgetKit TimelineProvider + 多尺寸视图。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸小尺寸设计令牌规范。
//

import SwiftUI
import WidgetKit

/// 【职责说明】：「战役脉搏」小组件时间线条目。
/// 【设计模式】：TimelineEntry 值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CampaignPulseEntry: TimelineEntry, Sendable {
    public let date: Date
    public let snapshot: CampaignPulseSnapshot
    public let isDarkTheme: Bool
}

/// 【职责说明】：「战役脉搏」时间线提供器。
/// 【设计模式】：TimelineProvider。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CampaignPulseProvider: TimelineProvider {
    public init() {}

    public func placeholder(in context: Context) -> CampaignPulseEntry {
        let preview = WidgetMatrixSnapshot.samplePreview
        return CampaignPulseEntry(date: Date(), snapshot: preview.campaignPulse, isDarkTheme: preview.isDarkThemePreferred)
    }

    public func getSnapshot(in context: Context, completion: @escaping (CampaignPulseEntry) -> Void) {
        let loaded = SharedWidgetSnapshotStore().loadSnapshot() ?? WidgetMatrixSnapshot.samplePreview
        completion(CampaignPulseEntry(date: Date(), snapshot: loaded.campaignPulse, isDarkTheme: loaded.isDarkThemePreferred))
    }

    public func getTimeline(in context: Context, completion: @escaping (Timeline<CampaignPulseEntry>) -> Void) {
        let now = Date()
        let loaded = SharedWidgetSnapshotStore().loadSnapshot() ?? WidgetMatrixSnapshot.samplePreview
        let entry = CampaignPulseEntry(date: now, snapshot: loaded.campaignPulse, isDarkTheme: loaded.isDarkThemePreferred)
        let refresh = Calendar.current.date(byAdding: .minute, value: 45, to: now) ?? now.addingTimeInterval(2700)
        completion(Timeline(entries: [entry], policy: .after(refresh)))
    }
}

/// 【职责说明】：「战役脉搏」小组件定义。
/// 【设计模式】：Widget 配置。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CampaignPulseWidget: Widget {
    public let kind: String = "CampaignPulseWidget"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: CampaignPulseProvider()) { entry in
            CampaignPulseWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    WidgetStarfieldBackdrop(isDark: entry.isDarkTheme, seed: 204)
                }
                .widgetURL(URL(string: entry.snapshot.deepLinkURLString) ?? URL(string: "loomtable://campaign")!)
        }
        .configurationDisplayName("战役脉搏")
        .description("随时总览进行中任务数、未解悬念、世界历法与编年最新大事件。")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

private struct CampaignPulseWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: CampaignPulseEntry

    private var primaryInk: Color {
        entry.isDarkTheme ? ArcaneWidgetPalette.inkIvoryPrimary : ArcaneWidgetPalette.inkSepiaDark
    }

    private var secondaryInk: Color {
        entry.isDarkTheme ? ArcaneWidgetPalette.inkIvorySecondary : ArcaneWidgetPalette.inkSepiaMuted
    }

    var body: some View {
        ZStack {
            WidgetBrassCornerFrame(accentColor: ArcaneWidgetPalette.brassGold)
            switch family {
            case .systemSmall:
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        WidgetMoonPhaseBadgeCanvas()
                            .frame(width: 24, height: 20)
                        Text("战役脉搏")
                            .font(ArcaneWidgetTypography.microTag)
                            .foregroundStyle(ArcaneWidgetPalette.brassBright)
                        Spacer()
                    }
                    Text("\(entry.snapshot.activeQuestCount) 项进行中")
                        .font(ArcaneWidgetTypography.heroTitle)
                        .foregroundStyle(primaryInk)

                    Text(entry.snapshot.urgentQuestTitle)
                        .font(ArcaneWidgetTypography.bodyNote)
                        .foregroundStyle(ArcaneWidgetPalette.candleOrange)
                        .lineLimit(2)

                    Spacer(minLength: 2)
                    Text(entry.snapshot.latestChronicleTitle)
                        .font(ArcaneWidgetTypography.captionRune)
                        .foregroundStyle(secondaryInk)
                        .lineLimit(2)
                }
                .padding(12)

            case .systemMedium:
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(entry.snapshot.campaignTitle)
                            .font(ArcaneWidgetTypography.captionRune)
                            .foregroundStyle(ArcaneWidgetPalette.brassBright)
                            .lineLimit(1)
                        Spacer()
                        Text("活跃任务 \(entry.snapshot.activeQuestCount)")
                            .font(ArcaneWidgetTypography.microTag)
                            .foregroundStyle(ArcaneWidgetPalette.arcaneEmeraldBright)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(ArcaneWidgetPalette.arcaneEmerald.opacity(0.22))
                            .clipShape(Capsule())
                    }

                    Text("最新编年：\(entry.snapshot.latestChronicleTitle)")
                        .font(ArcaneWidgetTypography.cardTitle)
                        .foregroundStyle(primaryInk)
                        .lineLimit(1)

                    Text(entry.snapshot.latestChronicleSummary)
                        .font(ArcaneWidgetTypography.bodyNote)
                        .foregroundStyle(secondaryInk)
                        .lineLimit(2)

                    Spacer(minLength: 2)

                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(ArcaneWidgetPalette.candleOrange)
                        Text("悬念：\(entry.snapshot.unresolvedCliffhanger)")
                            .font(ArcaneWidgetTypography.bodyNote)
                            .foregroundStyle(primaryInk)
                            .lineLimit(1)
                    }
                }
                .padding(14)

            default:
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Image(systemName: "moon.stars.fill")
                            .foregroundStyle(ArcaneWidgetPalette.brassBright)
                        Text(entry.snapshot.campaignTitle)
                            .font(ArcaneWidgetTypography.captionRune)
                            .foregroundStyle(ArcaneWidgetPalette.brassBright)
                        Spacer()
                        Text(entry.snapshot.inGameDateLabel)
                            .font(ArcaneWidgetTypography.microTag)
                            .foregroundStyle(secondaryInk)
                    }

                    HStack(spacing: 12) {
                        pulseBadge(label: "进行中任务", value: "\(entry.snapshot.activeQuestCount) 项", color: ArcaneWidgetPalette.arcaneEmeraldBright)
                        pulseBadge(label: "天象月相", value: entry.snapshot.moonPhaseSummary, color: ArcaneWidgetPalette.brassBright)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("焦点要务：\(entry.snapshot.urgentQuestTitle)")
                            .font(ArcaneWidgetTypography.cardTitle)
                            .foregroundStyle(primaryInk)
                        Text("未解悬念：\(entry.snapshot.unresolvedCliffhanger)")
                            .font(ArcaneWidgetTypography.bodyNote)
                            .foregroundStyle(ArcaneWidgetPalette.candleOrange)
                            .lineLimit(3)
                    }

                    Divider().overlay(ArcaneWidgetPalette.brassGold.opacity(0.35))

                    VStack(alignment: .leading, spacing: 4) {
                        Text("最新编年史 · \(entry.snapshot.latestChronicleTitle)")
                            .font(ArcaneWidgetTypography.cardTitle)
                            .foregroundStyle(primaryInk)
                        Text(entry.snapshot.latestChronicleSummary)
                            .font(ArcaneWidgetTypography.bodyNote)
                            .foregroundStyle(secondaryInk)
                            .lineLimit(4)
                    }

                    Spacer(minLength: 0)
                }
                .padding(16)
            }
        }
    }

    private func pulseBadge(label: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(ArcaneWidgetTypography.microTag)
                .foregroundStyle(secondaryInk)
            Text(value)
                .font(ArcaneWidgetTypography.captionRune)
                .foregroundStyle(color)
                .lineLimit(1)
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ArcaneWidgetPalette.astralElevated.opacity(entry.isDarkTheme ? 0.55 : 0.14))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
