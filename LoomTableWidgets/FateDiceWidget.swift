//
//  FateDiceWidget.swift
//  LoomTableWidgets
//
//  【职责说明】：「命运骰子」桌面交互式小组件（Small / Medium），支持直接点击预设按钮投掷常用骰式，即时回显结果并写入同步队列。
//  【设计模式】：Interactive Widget + TimelineProvider。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸设计令牌规范。
//

import AppIntents
import SwiftUI
import WidgetKit

/// 【职责说明】：「命运骰子」小组件时间线条目。
/// 【设计模式】：TimelineEntry。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct FateDiceEntry: TimelineEntry, Sendable {
    public let date: Date
    public let snapshot: FateDiceWidgetSnapshot
    public let isDarkTheme: Bool
}

/// 【职责说明】：「命运骰子」时间线提供器。
/// 【设计模式】：TimelineProvider。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct FateDiceProvider: TimelineProvider {
    public init() {}

    public func placeholder(in context: Context) -> FateDiceEntry {
        let preview = WidgetMatrixSnapshot.samplePreview
        return FateDiceEntry(date: Date(), snapshot: preview.fateDice, isDarkTheme: preview.isDarkThemePreferred)
    }

    public func getSnapshot(in context: Context, completion: @escaping (FateDiceEntry) -> Void) {
        let loaded = SharedWidgetSnapshotStore().loadSnapshot() ?? WidgetMatrixSnapshot.samplePreview
        completion(FateDiceEntry(date: Date(), snapshot: loaded.fateDice, isDarkTheme: loaded.isDarkThemePreferred))
    }

    public func getTimeline(in context: Context, completion: @escaping (Timeline<FateDiceEntry>) -> Void) {
        let now = Date()
        let loaded = SharedWidgetSnapshotStore().loadSnapshot() ?? WidgetMatrixSnapshot.samplePreview
        let entry = FateDiceEntry(date: now, snapshot: loaded.fateDice, isDarkTheme: loaded.isDarkThemePreferred)
        let refresh = Calendar.current.date(byAdding: .hour, value: 1, to: now) ?? now.addingTimeInterval(3600)
        completion(Timeline(entries: [entry], policy: .after(refresh)))
    }
}

/// 【职责说明】：「命运骰子」小组件定义（支持桌面 Button(intent:) 交互）。
/// 【设计模式】：Widget 配置。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct FateDiceWidget: Widget {
    public let kind: String = "FateDiceWidget"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: FateDiceProvider()) { entry in
            FateDiceWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    WidgetStarfieldBackdrop(isDark: entry.isDarkTheme, seed: 309)
                }
                .widgetURL(URL(string: entry.snapshot.deepLinkURLString) ?? URL(string: "loomtable://dice/roll")!)
        }
        .configurationDisplayName("命运骰子")
        .description("桌面一键投掷常用预设骰（检定/优势/先攻/伤害），即时呈递并落入战役骰录。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

private struct FateDiceWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: FateDiceEntry

    private var primaryInk: Color {
        entry.isDarkTheme ? ArcaneWidgetPalette.inkIvoryPrimary : ArcaneWidgetPalette.inkSepiaDark
    }

    private var secondaryInk: Color {
        entry.isDarkTheme ? ArcaneWidgetPalette.inkIvorySecondary : ArcaneWidgetPalette.inkSepiaMuted
    }

    var body: some View {
        ZStack {
            WidgetBrassCornerFrame(accentColor: ArcaneWidgetPalette.brassBright)
            if family == .systemSmall {
                smallContent
            } else {
                mediumContent
            }
        }
    }

    private var smallContent: some View {
        let preset = entry.snapshot.currentPreset
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                WidgetPolyhedronGlyph(accentColor: Color(widgetHex: preset.accentHex))
                    .frame(width: 22, height: 22)
                Text("命运骰子")
                    .font(ArcaneWidgetTypography.microTag)
                    .foregroundStyle(ArcaneWidgetPalette.brassBright)
                Spacer()
                Button(intent: CycleFatePresetWidgetIntent()) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(ArcaneWidgetPalette.brassBright)
                        .padding(4)
                        .background(ArcaneWidgetPalette.astralElevated.opacity(0.65))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }

            if let outcome = entry.snapshot.latestOutcome {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(outcome.totalResult)")
                        .font(ArcaneWidgetTypography.numericHero)
                        .foregroundStyle(outcomeColor(outcome))
                    Text(outcome.expression)
                        .font(ArcaneWidgetTypography.microTag)
                        .foregroundStyle(secondaryInk)
                }
                Text(outcome.detailSummary)
                    .font(ArcaneWidgetTypography.microTag)
                    .foregroundStyle(secondaryInk)
                    .lineLimit(1)
            } else {
                Text("待命掷骰")
                    .font(ArcaneWidgetTypography.heroTitle)
                    .foregroundStyle(primaryInk)
            }

            Spacer(minLength: 2)

            Button(intent: RollFateDieWidgetIntent(label: preset.title, expression: preset.expression)) {
                HStack(spacing: 5) {
                    Image(systemName: "die.face.5.fill")
                        .font(.system(size: 11))
                    Text("投 \(preset.expression)")
                        .font(ArcaneWidgetTypography.captionRune)
                        .lineLimit(1)
                }
                .foregroundStyle(ArcaneWidgetPalette.deepInkVoid)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .background(ArcaneWidgetPalette.brassBright)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(12)
    }

    private var mediumContent: some View {
        HStack(spacing: 12) {
            // 左侧：即时结果展示区
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    WidgetPolyhedronGlyph()
                        .frame(width: 24, height: 24)
                    Text("命运骰子")
                        .font(ArcaneWidgetTypography.captionRune)
                        .foregroundStyle(ArcaneWidgetPalette.brassBright)
                }

                if let outcome = entry.snapshot.latestOutcome {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("\(outcome.totalResult)")
                            .font(.system(size: 32, weight: .bold, design: .monospaced))
                            .foregroundStyle(outcomeColor(outcome))
                        if outcome.isCriticalSuccess {
                            Text("大成功")
                                .font(ArcaneWidgetTypography.microTag)
                                .foregroundStyle(ArcaneWidgetPalette.arcaneEmeraldBright)
                        } else if outcome.isCriticalFailure {
                            Text("大失败")
                                .font(ArcaneWidgetTypography.microTag)
                                .foregroundStyle(ArcaneWidgetPalette.waxCrimsonBright)
                        }
                    }
                    Text("\(outcome.label) · \(outcome.detailSummary)")
                        .font(ArcaneWidgetTypography.bodyNote)
                        .foregroundStyle(secondaryInk)
                        .lineLimit(2)
                } else {
                    Text("点击右侧一键投掷")
                        .font(ArcaneWidgetTypography.cardTitle)
                        .foregroundStyle(primaryInk)
                }

                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // 右侧：2×2 预设一键投掷矩阵
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                ForEach(entry.snapshot.presets.prefix(4)) { preset in
                    Button(intent: RollFateDieWidgetIntent(label: preset.title, expression: preset.expression)) {
                        VStack(spacing: 2) {
                            Text(preset.title)
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(primaryInk)
                                .lineLimit(1)
                            Text(preset.expression)
                                .font(ArcaneWidgetTypography.microTag)
                                .foregroundStyle(Color(widgetHex: preset.accentHex))
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .padding(.horizontal, 4)
                        .background(ArcaneWidgetPalette.astralElevated.opacity(entry.isDarkTheme ? 0.72 : 0.16))
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(Color(widgetHex: preset.accentHex).opacity(0.55), lineWidth: 1)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .padding(14)
    }

    private func outcomeColor(_ outcome: WidgetFateRollOutcome) -> Color {
        if outcome.isCriticalSuccess { return ArcaneWidgetPalette.arcaneEmeraldBright }
        if outcome.isCriticalFailure { return ArcaneWidgetPalette.waxCrimsonBright }
        return primaryInk
    }
}
