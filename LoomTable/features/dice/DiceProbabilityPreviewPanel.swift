//
//  DiceProbabilityPreviewPanel.swift
//  LoomTable
//
//  【职责说明】：展示掷骰前概率分布预览（精确解析 / 蒙特卡洛模式切换、均值/标准差/暴击率/大失败率徽章与 DC 目标成功率推演）。
//  【设计模式】：MVVM 子视图 + 策略选择器。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸非标设计规范。
//

import SwiftUI

/// 【职责说明】：骰子工作台概率推演与分布预览面板。
/// 【设计模式】：MVVM Subview。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct DiceProbabilityPreviewPanel: View {
    @Environment(\.arcaneTheme) private var theme
    @Bindable public var viewModel: DiceWorkbenchViewModel

    public init(viewModel: DiceWorkbenchViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                ArcaneSectionHeader(
                    "落骰前概率推演",
                    subtitle: viewModel.probabilityDistribution?.resolvedMode == .monteCarlo
                        ? "蒙特卡洛模拟（\(viewModel.probabilityDistribution?.sampleCount ?? 0) 次采样）"
                        : "离散卷积精确分布模型"
                ) {
                    ArcaneSegmentedControl(
                        options: ProbabilityCalculationMode.allCases,
                        selection: $viewModel.probabilityMode
                    ) { $0.displayName }
                    .frame(width: 196)
                }

                if let dist = viewModel.probabilityDistribution {
                    // 核心统计指标 4 宫格
                    LazyVGrid(
                        columns: [
                            GridItem(.flexible()),
                            GridItem(.flexible()),
                            GridItem(.flexible()),
                            GridItem(.flexible())
                        ],
                        spacing: 8
                    ) {
                        ArcaneStatBadge(
                            title: "数学期望",
                            scoreText: String(format: "%.2f", dist.mean),
                            evaluationText: "\(dist.minimumValue)~\(dist.maximumValue)",
                            isHighlighted: true
                        )
                        ArcaneStatBadge(
                            title: "标准差 σ",
                            scoreText: String(format: "%.2f", dist.standardDeviation),
                            evaluationText: "方差 \(String(format: "%.1f", dist.variance))"
                        )
                        ArcaneStatBadge(
                            title: "大成功率",
                            scoreText: String(format: "%.1f%%", dist.criticalSuccessProbability * 100),
                            evaluationText: "Crit"
                        )
                        ArcaneStatBadge(
                            title: "大失败率",
                            scoreText: String(format: "%.1f%%", dist.criticalFailureProbability * 100),
                            evaluationText: "Fumble"
                        )
                    }

                    // 概率柱状图 + CDF 曲线
                    DiceProbabilityChartCanvas(
                        distribution: dist,
                        targetThreshold: viewModel.targetDCThreshold
                    )

                    // 目标 DC / AC 成功率滑块推演
                    VStack(alignment: .leading, spacing: 6) {
                        let successPct = dist.successProbability(atOrAbove: viewModel.targetDCThreshold) * 100.0
                        HStack {
                            Text("目标难度 / 护甲阈值 DC \(viewModel.targetDCThreshold)")
                                .font(ArcaneTypography.captionNote.weight(.semibold))
                                .foregroundStyle(theme.primaryText)
                            Spacer()
                            Text(String(format: "达成率 %.1f%%", successPct))
                                .font(ArcaneTypography.numericSmall)
                                .foregroundStyle(successPct >= 60 ? theme.emeraldSuccess : (successPct >= 35 ? theme.brassBrightHighlight : theme.waxSealCrimson))
                        }

                        if dist.maximumValue > dist.minimumValue {
                            Slider(
                                value: Binding(
                                    get: { Double(viewModel.targetDCThreshold) },
                                    set: { viewModel.targetDCThreshold = Int($0.rounded()) }
                                ),
                                in: Double(dist.minimumValue)...Double(dist.maximumValue),
                                step: 1
                            )
                            .tint(theme.brassPrimary)
                            .accessibilityIdentifier("dice.probabilityDCSlider")
                        }
                    }
                    .padding(10)
                    .background(theme.inputSlotBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                } else {
                    Text(viewModel.probabilityErrorMessage ?? "输入合法的掷骰公式后即可实时预览概率分布。")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.waxSealCrimson)
                        .padding(.vertical, 12)
                }
            }
        }
    }
}
