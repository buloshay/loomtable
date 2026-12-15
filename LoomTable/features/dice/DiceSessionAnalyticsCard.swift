//
//  DiceSessionAnalyticsCard.swift
//  LoomTable
//
//  【职责说明】：对掷骰历史记录集进行统计分析（d20 实测均值 vs 理论期望 10.5、暴击/大失败频次、常用骰型柱条占比及手气星象评级）。
//  【设计模式】：纯统计推导视图组件。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸非标设计规范。
//

import SwiftUI

/// 【职责说明】：骰运与掷骰历史统计看板。
/// 【设计模式】：无状态衍生统计视图。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct DiceSessionAnalyticsCard: View {
    @Environment(\.arcaneTheme) private var theme
    public let rolls: [DiceRoll]

    public init(rolls: [DiceRoll]) {
        self.rolls = rolls
    }

    private var stats: (
        totalCount: Int,
        critCount: Int,
        fumbleCount: Int,
        d20Faces: [Int],
        d20Mean: Double?,
        dieDistribution: [(kind: DieKind, count: Int)],
        fortuneTitle: String,
        fortuneColor: Color
    ) {
        let critCount = rolls.filter(\.isCriticalSuccess).count
        let fumbleCount = rolls.filter(\.isCriticalFailure).count

        var d20Faces: [Int] = []
        var dieCounts: [DieKind: Int] = [:]

        for roll in rolls {
            for out in roll.outcomes where !out.isDropped {
                dieCounts[out.dieKind, default: 0] += 1
                if out.dieKind == .d20 {
                    d20Faces.append(out.faceValue)
                }
            }
        }

        let d20Mean: Double? = d20Faces.isEmpty
            ? nil
            : (Double(d20Faces.reduce(0, +)) / Double(d20Faces.count))

        let sortedDist = dieCounts
            .map { (kind: $0.key, count: $0.value) }
            .sorted { $0.count > $1.count }

        let fortuneTitle: String
        let fortuneColor: Color
        if let mean = d20Mean {
            if mean >= 13.0 {
                fortuneTitle = "星辰眷顾 · 气运如虹"
                fortuneColor = theme.emeraldSuccess
            } else if mean >= 10.2 {
                fortuneTitle = "天平守恒 · 稳健发挥"
                fortuneColor = theme.brassBrightHighlight
            } else if mean >= 8.2 {
                fortuneTitle = "微雾阻滞 · 宜慎谋略"
                fortuneColor = theme.candleAccent
            } else {
                fortuneTitle = "暗星逆行 · 厄运压顶"
                fortuneColor = theme.waxSealCrimson
            }
        } else {
            fortuneTitle = rolls.isEmpty ? "待启骰局" : "多面混投统计中"
            fortuneColor = theme.brassPrimary
        }

        return (rolls.count, critCount, fumbleCount, d20Faces, d20Mean, sortedDist, fortuneTitle, fortuneColor)
    }

    public var body: some View {
        let s = stats
        if !rolls.isEmpty {
            ArcaneCard(accentColor: s.fortuneColor, padding: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    ArcaneSectionHeader("桌台骰运星象统计", subtitle: s.fortuneTitle) {
                        ArcaneChipTag("\(s.totalCount) 次投掷", tintColor: s.fortuneColor)
                    }

                    LazyVGrid(
                        columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())],
                        spacing: 8
                    ) {
                        ArcaneStatBadge(
                            title: "d20 均值",
                            scoreText: s.d20Mean.map { String(format: "%.2f", $0) } ?? "--",
                            evaluationText: s.d20Mean.map { $0 >= 10.5 ? "高于期望" : "低于期望" } ?? "无 d20",
                            isHighlighted: (s.d20Mean ?? 0) >= 10.5
                        )
                        ArcaneStatBadge(
                            title: "大成功",
                            scoreText: "\(s.critCount)",
                            evaluationText: "自然 20 / 极佳",
                            isHighlighted: s.critCount > 0
                        )
                        ArcaneStatBadge(
                            title: "大失败",
                            scoreText: "\(s.fumbleCount)",
                            evaluationText: "自然 1 / 厄运"
                        )
                    }

                    if !s.dieDistribution.isEmpty {
                        let maxDiceCount = max(1, s.dieDistribution.first?.count ?? 1)
                        VStack(alignment: .leading, spacing: 5) {
                            Text("常用骰型出勤占比")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.mutedText)
                            ForEach(s.dieDistribution.prefix(4), id: \.kind) { item in
                                HStack(spacing: 8) {
                                    Text(item.kind.label)
                                        .font(ArcaneTypography.numericSmall)
                                        .foregroundStyle(theme.brassBrightHighlight)
                                        .frame(width: 38, alignment: .leading)

                                    GeometryReader { geo in
                                        let ratio = CGFloat(item.count) / CGFloat(maxDiceCount)
                                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                                            .fill(theme.brassPrimary.opacity(0.85))
                                            .frame(width: max(6, geo.size.width * ratio))
                                    }
                                    .frame(height: 8)

                                    Text("\(item.count) 颗")
                                        .font(ArcaneTypography.microRune)
                                        .foregroundStyle(theme.secondaryText)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
