//
//  CharacterGlanceWidget.swift
//  LoomTableWidgets
//
//  【职责说明】：「角色速览」小组件（Small / Medium + 锁屏圆形/矩形/行内三形态），展示选中角色的 HP、AC、法术位与当前条件状态。
//  【设计模式】：WidgetKit TimelineProvider + 全尺寸族视图。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸小尺寸设计令牌规范。
//

import SwiftUI
import WidgetKit

/// 【职责说明】：「角色速览」小组件时间线条目。
/// 【设计模式】：TimelineEntry。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CharacterGlanceEntry: TimelineEntry, Sendable {
    public let date: Date
    public let snapshot: CharacterGlanceSnapshot
    public let isDarkTheme: Bool
}

/// 【职责说明】：「角色速览」时间线提供器。
/// 【设计模式】：TimelineProvider。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CharacterGlanceProvider: TimelineProvider {
    public init() {}

    public func placeholder(in context: Context) -> CharacterGlanceEntry {
        let preview = WidgetMatrixSnapshot.samplePreview
        return CharacterGlanceEntry(date: Date(), snapshot: preview.characterGlance, isDarkTheme: preview.isDarkThemePreferred)
    }

    public func getSnapshot(in context: Context, completion: @escaping (CharacterGlanceEntry) -> Void) {
        let loaded = SharedWidgetSnapshotStore().loadSnapshot() ?? WidgetMatrixSnapshot.samplePreview
        completion(CharacterGlanceEntry(date: Date(), snapshot: loaded.characterGlance, isDarkTheme: loaded.isDarkThemePreferred))
    }

    public func getTimeline(in context: Context, completion: @escaping (Timeline<CharacterGlanceEntry>) -> Void) {
        let now = Date()
        let loaded = SharedWidgetSnapshotStore().loadSnapshot() ?? WidgetMatrixSnapshot.samplePreview
        let entry = CharacterGlanceEntry(date: now, snapshot: loaded.characterGlance, isDarkTheme: loaded.isDarkThemePreferred)
        let refresh = Calendar.current.date(byAdding: .minute, value: 30, to: now) ?? now.addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(refresh)))
    }
}

/// 【职责说明】：「角色速览」小组件配置，覆盖桌面与锁屏全部五种形态。
/// 【设计模式】：Widget 配置。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CharacterGlanceWidget: Widget {
    public let kind: String = "CharacterGlanceWidget"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: CharacterGlanceProvider()) { entry in
            CharacterGlanceWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    WidgetStarfieldBackdrop(isDark: entry.isDarkTheme, seed: 417)
                }
                .widgetURL(URL(string: entry.snapshot.deepLinkURLString) ?? URL(string: "loomtable://campaign")!)
        }
        .configurationDisplayName("角色速览")
        .description("随时检视常驻冒险者的生命值、护甲、法术位与当前条件状态（支持锁屏三形态）。")
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .accessoryCircular,
            .accessoryRectangular,
            .accessoryInline
        ])
    }
}

private struct CharacterGlanceWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: CharacterGlanceEntry

    private var primaryInk: Color {
        entry.isDarkTheme ? ArcaneWidgetPalette.inkIvoryPrimary : ArcaneWidgetPalette.inkSepiaDark
    }

    private var secondaryInk: Color {
        entry.isDarkTheme ? ArcaneWidgetPalette.inkIvorySecondary : ArcaneWidgetPalette.inkSepiaMuted
    }

    private var hpColor: Color {
        entry.snapshot.isCriticalCondition ? ArcaneWidgetPalette.waxCrimsonBright : ArcaneWidgetPalette.arcaneEmeraldBright
    }

    private var accentColor: Color {
        Color(widgetHex: entry.snapshot.accentHex)
    }

    var body: some View {
        switch family {
        case .accessoryCircular:
            Gauge(value: entry.snapshot.hpRatio) {
                Text("HP")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
            } currentValueLabel: {
                Text("\(entry.snapshot.currentHP)")
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
            }
            .gaugeStyle(.accessoryCircular)

        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(entry.snapshot.name)
                        .font(.system(size: 12, weight: .bold, design: .serif))
                        .lineLimit(1)
                    Spacer()
                    Text("AC \(entry.snapshot.armorClass)")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                }
                Text("HP \(entry.snapshot.currentHP)/\(entry.snapshot.maxHP) · 晶槽 \(entry.snapshot.spellSlotsRemaining)/\(entry.snapshot.spellSlotsMax)")
                    .font(.system(size: 10.5, design: .monospaced))
                    .lineLimit(1)
                Text(entry.snapshot.activeConditions.isEmpty ? entry.snapshot.archetypeSubtitle : entry.snapshot.activeConditions.joined(separator: "·"))
                    .font(.system(size: 10))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

        case .accessoryInline:
            Label(
                "\(entry.snapshot.name) HP \(entry.snapshot.currentHP)/\(entry.snapshot.maxHP) AC \(entry.snapshot.armorClass)",
                systemImage: "shield.fill"
            )

        case .systemSmall:
            ZStack {
                WidgetBrassCornerFrame(accentColor: accentColor)
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.snapshot.name)
                                .font(ArcaneWidgetTypography.cardTitle)
                                .foregroundStyle(primaryInk)
                                .lineLimit(1)
                            Text(entry.snapshot.archetypeSubtitle)
                                .font(ArcaneWidgetTypography.microTag)
                                .foregroundStyle(secondaryInk)
                                .lineLimit(1)
                        }
                        Spacer()
                        WidgetHPShieldGaugeCanvas(
                            hpRatio: entry.snapshot.hpRatio,
                            currentHP: entry.snapshot.currentHP,
                            armorClass: entry.snapshot.armorClass,
                            hpColor: hpColor
                        )
                        .frame(width: 40, height: 40)
                    }

                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(entry.snapshot.currentHP)")
                            .font(ArcaneWidgetTypography.numericMedium)
                            .foregroundStyle(hpColor)
                        Text("/\(entry.snapshot.maxHP) HP")
                            .font(ArcaneWidgetTypography.microTag)
                            .foregroundStyle(secondaryInk)
                    }

                    WidgetBrassGaugeBar(ratio: entry.snapshot.hpRatio, fillColor: hpColor)

                    Spacer(minLength: 2)

                    Text(entry.snapshot.spellSlotBreakdownText)
                        .font(ArcaneWidgetTypography.microTag)
                        .foregroundStyle(ArcaneWidgetPalette.brassBright)
                        .lineLimit(1)

                    if let cond = entry.snapshot.activeConditions.first {
                        Text("• \(cond)")
                            .font(ArcaneWidgetTypography.microTag)
                            .foregroundStyle(ArcaneWidgetPalette.candleOrange)
                            .lineLimit(1)
                    }
                }
                .padding(12)
            }

        default:
            ZStack {
                WidgetBrassCornerFrame(accentColor: accentColor)
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(entry.snapshot.name)
                            .font(ArcaneWidgetTypography.heroTitle)
                            .foregroundStyle(primaryInk)
                            .lineLimit(1)
                        Text(entry.snapshot.archetypeSubtitle)
                            .font(ArcaneWidgetTypography.captionRune)
                            .foregroundStyle(secondaryInk)
                            .lineLimit(1)

                        Spacer(minLength: 2)

                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text("HP \(entry.snapshot.currentHP)/\(entry.snapshot.maxHP)")
                                .font(ArcaneWidgetTypography.numericMedium)
                                .foregroundStyle(hpColor)
                            if entry.snapshot.temporaryHP > 0 {
                                Text("+\(entry.snapshot.temporaryHP)")
                                    .font(ArcaneWidgetTypography.microTag)
                                    .foregroundStyle(ArcaneWidgetPalette.arcaneIndigo)
                            }
                        }

                        WidgetBrassGaugeBar(ratio: entry.snapshot.hpRatio, fillColor: hpColor)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("防御 AC")
                                .font(ArcaneWidgetTypography.microTag)
                                .foregroundStyle(secondaryInk)
                            Spacer()
                            Text("\(entry.snapshot.armorClass)")
                                .font(ArcaneWidgetTypography.numericMedium)
                                .foregroundStyle(ArcaneWidgetPalette.brassBright)
                        }

                        Text("法术晶槽：\(entry.snapshot.spellSlotBreakdownText)")
                            .font(ArcaneWidgetTypography.microTag)
                            .foregroundStyle(primaryInk)
                            .lineLimit(2)

                        if entry.snapshot.activeConditions.isEmpty {
                            Text("状态平稳 · 无异常条件")
                                .font(ArcaneWidgetTypography.microTag)
                                .foregroundStyle(secondaryInk)
                        } else {
                            Text("条件：" + entry.snapshot.activeConditions.joined(separator: " / "))
                                .font(ArcaneWidgetTypography.microTag)
                                .foregroundStyle(ArcaneWidgetPalette.candleOrange)
                                .lineLimit(2)
                        }
                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(14)
            }
        }
    }
}
