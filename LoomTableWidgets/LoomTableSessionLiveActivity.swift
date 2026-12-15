//
//  LoomTableSessionLiveActivity.swift
//  LoomTableWidgets
//
//  【职责说明】：实现「织局 LoomTable」锁屏实时团务横幅与灵动岛（紧凑态/最小态/展开态），支持「开团时钟模式」与「战斗先攻模式」双视图呈递。
//  【设计模式】：声明式实时活动渲染器 (WidgetConfiguration)。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸小尺寸极简设计令牌规范。
//

import ActivityKit
import SwiftUI
import WidgetKit

/// 【职责说明】：ActivityKit 实时开团与战斗追踪灵动岛配置。
/// 【设计模式】：Widget 视图配置。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct LoomTableSessionLiveActivity: Widget {
    public init() {}

    public var body: some WidgetConfiguration {
        ActivityConfiguration(for: LoomTableSessionActivityAttributes.self) { context in
            LockScreenSessionBannerView(attributes: context.attributes, state: context.state)
                .activityBackgroundTint(ArcaneWidgetPalette.midnightCanvas)
                .activitySystemActionForegroundColor(ArcaneWidgetPalette.brassBright)
                .widgetURL(context.state.resolvedDeepLinkURL)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(context.state.displayMode == .combat ? "先攻第 \(context.state.combatRound) 轮" : context.attributes.campaignTitle)
                            .font(ArcaneWidgetTypography.microTag)
                            .foregroundStyle(ArcaneWidgetPalette.brassBright)
                            .lineLimit(1)

                        if context.state.displayMode == .combat {
                            Text(context.state.activeCombatantName.isEmpty ? "交锋中" : context.state.activeCombatantName)
                                .font(ArcaneWidgetTypography.cardTitle)
                                .foregroundStyle(ArcaneWidgetPalette.inkIvoryPrimary)
                                .lineLimit(1)
                        } else {
                            Text(context.state.currentSceneTitle)
                                .font(ArcaneWidgetTypography.cardTitle)
                                .foregroundStyle(ArcaneWidgetPalette.inkIvoryPrimary)
                                .lineLimit(1)
                        }
                    }
                }

                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 3) {
                        if context.state.displayMode == .combat {
                            Text(context.state.activeCombatantHPText.isEmpty ? "战斗中" : "HP \(context.state.activeCombatantHPText)")
                                .font(ArcaneWidgetTypography.numericMedium)
                                .foregroundStyle(ArcaneWidgetPalette.candleOrange)
                            if !context.state.activeCombatantSideLabel.isEmpty {
                                Text(context.state.activeCombatantSideLabel)
                                    .font(ArcaneWidgetTypography.microTag)
                                    .foregroundStyle(ArcaneWidgetPalette.inkIvorySecondary)
                            }
                        } else {
                            liveTimerLabel(state: context.state, font: ArcaneWidgetTypography.numericMedium)
                            Text(context.state.isPaused ? "已暂停" : "计时中")
                                .font(ArcaneWidgetTypography.microTag)
                                .foregroundStyle(context.state.isPaused ? ArcaneWidgetPalette.candleOrange : ArcaneWidgetPalette.arcaneEmeraldBright)
                        }
                    }
                }

                DynamicIslandExpandedRegion(.center) {
                    if context.state.displayMode == .combat {
                        Text(context.state.encounterTitle.isEmpty ? "战斗遭遇" : context.state.encounterTitle)
                            .font(ArcaneWidgetTypography.captionRune)
                            .foregroundStyle(ArcaneWidgetPalette.inkIvorySecondary)
                            .lineLimit(1)
                    } else {
                        Text(context.attributes.sessionHeadline)
                            .font(ArcaneWidgetTypography.captionRune)
                            .foregroundStyle(ArcaneWidgetPalette.inkIvorySecondary)
                            .lineLimit(1)
                    }
                }

                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 10) {
                        if context.state.displayMode == .combat {
                            Label(
                                context.state.nextCombatantName.isEmpty ? "待定下一行动者" : "下位：\(context.state.nextCombatantName)",
                                systemImage: "bolt.shield.fill"
                            )
                            .font(ArcaneWidgetTypography.bodyNote)
                            .foregroundStyle(ArcaneWidgetPalette.inkIvoryPrimary)
                            .lineLimit(1)

                            Spacer()

                            if let turnEnd = context.state.turnTimerEndDate, turnEnd > Date() {
                                Text(timerInterval: Date()...turnEnd, countsDown: true)
                                    .font(ArcaneWidgetTypography.captionRune)
                                    .foregroundStyle(ArcaneWidgetPalette.candleOrange)
                                    .monospacedDigit()
                            }
                        } else {
                            Label(
                                "在席 \(context.state.presentCount)/\(context.state.totalRosterCount)",
                                systemImage: "person.2.fill"
                            )
                            .font(ArcaneWidgetTypography.captionRune)
                            .foregroundStyle(ArcaneWidgetPalette.arcaneEmeraldBright)

                            Text("·")
                                .foregroundStyle(ArcaneWidgetPalette.brassGold)

                            Text("下项：\(context.state.nextAgendaTitle)")
                                .font(ArcaneWidgetTypography.bodyNote)
                                .foregroundStyle(ArcaneWidgetPalette.inkIvoryPrimary)
                                .lineLimit(1)

                            Spacer(minLength: 4)

                            WidgetDynamicIslandPulseBar(
                                completed: context.state.agendaCompletedCount,
                                total: context.state.agendaTotalCount
                            )
                            .frame(width: 52)
                        }
                    }
                    .padding(.top, 2)
                }
            } compactLeading: {
                HStack(spacing: 4) {
                    Image(systemName: context.state.displayMode == .combat ? "bolt.shield.fill" : "hourglass")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(context.state.displayMode == .combat ? ArcaneWidgetPalette.candleOrange : ArcaneWidgetPalette.brassBright)
                    if context.state.displayMode == .combat {
                        Text("R\(context.state.combatRound)")
                            .font(ArcaneWidgetTypography.microTag)
                            .foregroundStyle(ArcaneWidgetPalette.inkIvoryPrimary)
                    }
                }
            } compactTrailing: {
                if context.state.displayMode == .combat {
                    Text(context.state.activeCombatantName.prefix(4))
                        .font(ArcaneWidgetTypography.microTag)
                        .foregroundStyle(ArcaneWidgetPalette.brassBright)
                } else {
                    liveTimerLabel(state: context.state, font: ArcaneWidgetTypography.microTag)
                        .frame(maxWidth: 56)
                }
            } minimal: {
                Image(systemName: context.state.displayMode == .combat ? "bolt.shield.fill" : "sparkles")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(ArcaneWidgetPalette.brassBright)
            }
            .widgetURL(context.state.resolvedDeepLinkURL)
        }
    }

    @ViewBuilder
    private func liveTimerLabel(state: LoomTableSessionActivityAttributes.ContentState, font: Font) -> some View {
        if state.isPaused {
            Text(state.pausedFormattedClock)
                .font(font)
                .foregroundStyle(ArcaneWidgetPalette.candleOrange)
                .monospacedDigit()
        } else {
            Text(timerInterval: state.continuousTimerStartDate...Date.distantFuture, countsDown: false)
                .font(font)
                .foregroundStyle(ArcaneWidgetPalette.brassBright)
                .monospacedDigit()
        }
    }
}

/// 【职责说明】：锁屏界面的星图羊皮纸 Live Activity 横幅视图。
/// 【设计模式】：轻量定制视图。
/// 【设计原则】：遵循单一职责原则 (SRP)。
private struct LockScreenSessionBannerView: View {
    let attributes: LoomTableSessionActivityAttributes
    let state: LoomTableSessionActivityAttributes.ContentState

    var body: some View {
        ZStack {
            WidgetStarfieldBackdrop(isDark: true, seed: 303)
            WidgetBrassCornerFrame(accentColor: ArcaneWidgetPalette.brassGold)

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: state.displayMode == .combat ? "bolt.shield.fill" : "compass.drawing")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(state.displayMode == .combat ? ArcaneWidgetPalette.candleOrange : ArcaneWidgetPalette.brassBright)

                    Text(attributes.campaignTitle)
                        .font(ArcaneWidgetTypography.captionRune)
                        .foregroundStyle(ArcaneWidgetPalette.brassBright)
                        .lineLimit(1)

                    Spacer()

                    if state.displayMode == .combat {
                        Text("第 \(state.combatRound) 轮")
                            .font(ArcaneWidgetTypography.captionRune)
                            .foregroundStyle(ArcaneWidgetPalette.candleOrange)
                    } else if state.isPaused {
                        Text("暂停 · \(state.pausedFormattedClock)")
                            .font(ArcaneWidgetTypography.captionRune)
                            .foregroundStyle(ArcaneWidgetPalette.candleOrange)
                            .monospacedDigit()
                    } else {
                        Text(timerInterval: state.continuousTimerStartDate...Date.distantFuture, countsDown: false)
                            .font(ArcaneWidgetTypography.numericMedium)
                            .foregroundStyle(ArcaneWidgetPalette.brassBright)
                            .monospacedDigit()
                    }
                }

                if state.displayMode == .combat {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(state.encounterTitle.isEmpty ? "先攻遭遇" : state.encounterTitle)
                                .font(ArcaneWidgetTypography.cardTitle)
                                .foregroundStyle(ArcaneWidgetPalette.inkIvoryPrimary)
                            Text("当前行动：\(state.activeCombatantName)（\(state.activeCombatantHPText)）· 下位：\(state.nextCombatantName)")
                                .font(ArcaneWidgetTypography.bodyNote)
                                .foregroundStyle(ArcaneWidgetPalette.inkIvorySecondary)
                                .lineLimit(1)
                        }
                        Spacer()
                    }
                } else {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(state.currentSceneTitle) · \(state.currentSceneMoodTitle)")
                                .font(ArcaneWidgetTypography.cardTitle)
                                .foregroundStyle(ArcaneWidgetPalette.inkIvoryPrimary)
                                .lineLimit(1)
                            Text("在席 \(state.presentCount)/\(state.totalRosterCount) · 议程 \(state.agendaCompletedCount)/\(state.agendaTotalCount) · \(state.nextAgendaTitle)")
                                .font(ArcaneWidgetTypography.bodyNote)
                                .foregroundStyle(ArcaneWidgetPalette.inkIvorySecondary)
                                .lineLimit(1)
                        }
                        Spacer()
                    }
                }
            }
            .padding(14)
        }
    }
}
