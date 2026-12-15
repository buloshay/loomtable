//
//  DiceProbabilityChartCanvas.swift
//  LoomTable
//
//  【职责说明】：纯矢量 Canvas 绘制掷骰概率分布柱状图、累计成功概率折线（CDF）、均值标尺与目标 DC/AC 阈值线。
//  【设计模式】：纯表现层 Canvas 数据可视化组件。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸设计规范（零第三方图表库）。
//

import SwiftUI

/// 【职责说明】：在星图羊皮纸主题上渲染离散概率直方图与累计成功门槛线。
/// 【设计模式】：Canvas 可视化组件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct DiceProbabilityChartCanvas: View {
    @Environment(\.arcaneTheme) private var theme
    public let distribution: DiceProbabilityDistribution
    public let targetThreshold: Int?

    public init(distribution: DiceProbabilityDistribution, targetThreshold: Int? = nil) {
        self.distribution = distribution
        self.targetThreshold = targetThreshold
    }

    /// 当结果范围过宽（如 1d100）时将相邻结果聚合并箱，最多展示 28 根清晰柱条。
    private var displayBars: [(label: String, minVal: Int, maxVal: Int, prob: Double, cumAtOrAbove: Double)] {
        let raw = distribution.buckets
        guard !raw.isEmpty else { return [] }
        let maxBars = 26
        if raw.count <= maxBars {
            return raw.map { ("\($0.value)", $0.value, $0.value, $0.probability, $0.cumulativeAtOrAbove) }
        }
        let step = Int(ceil(Double(raw.count) / Double(maxBars)))
        var grouped: [(String, Int, Int, Double, Double)] = []
        var idx = 0
        while idx < raw.count {
            let end = min(raw.count, idx + step)
            let slice = raw[idx..<end]
            let first = slice.first!
            let last = slice.last!
            let prob = slice.reduce(0.0) { $0 + $1.probability }
            let lbl = first.value == last.value ? "\(first.value)" : "\(first.value)-\(last.value)"
            grouped.append((lbl, first.value, last.value, prob, first.cumulativeAtOrAbove))
            idx = end
        }
        return grouped
    }

    public var body: some View {
        let bars = displayBars
        let maxProb = max(0.01, bars.map(\.prob).max() ?? 0.01)

        VStack(alignment: .leading, spacing: 6) {
            Canvas { context, size in
                let leftPad: CGFloat = 28
                let rightPad: CGFloat = 10
                let topPad: CGFloat = 12
                let bottomPad: CGFloat = 22
                let plotW = max(20, size.width - leftPad - rightPad)
                let plotH = max(20, size.height - topPad - bottomPad)

                // 1. 水平虚线刻度网格（0%, 50%, 100% 相对峰值）
                for gridIdx in 0...2 {
                    let ratio = CGFloat(gridIdx) / 2.0
                    let y = topPad + plotH * (1.0 - ratio)
                    var gridLine = Path()
                    gridLine.move(to: CGPoint(x: leftPad, y: y))
                    gridLine.addLine(to: CGPoint(x: leftPad + plotW, y: y))
                    context.stroke(
                        gridLine,
                        with: .color(theme.brassBorderStroke.opacity(0.24)),
                        style: StrokeStyle(lineWidth: 0.8, dash: [4, 3])
                    )
                    let pctText = String(format: "%.0f%%", maxProb * Double(ratio) * 100.0)
                    context.draw(
                        Text(pctText)
                            .font(.system(size: 9, weight: .medium, design: .rounded).monospacedDigit())
                            .foregroundStyle(theme.mutedText),
                        at: CGPoint(x: 13, y: y)
                    )
                }

                guard !bars.isEmpty else { return }
                let count = bars.count
                let slotW = plotW / CGFloat(count)
                let barW = max(3, min(22, slotW * 0.72))

                // 2. 渲染直方图柱条（达到或超过 DC 阈值使用翡翠绿/黄铜高亮）
                var cdfPath = Path()
                for (idx, bar) in bars.enumerated() {
                    let cx = leftPad + slotW * (CGFloat(idx) + 0.5)
                    let h = plotH * CGFloat(bar.prob / maxProb)
                    let rect = CGRect(
                        x: cx - barW / 2,
                        y: topPad + plotH - h,
                        width: barW,
                        height: max(2, h)
                    )

                    let meetsDC: Bool = if let target = targetThreshold {
                        bar.maxVal >= target
                    } else {
                        Double(bar.maxVal) >= distribution.mean
                    }
                    let fillColor: Color = meetsDC
                        ? (targetThreshold != nil ? theme.emeraldSuccess : theme.brassBrightHighlight)
                        : theme.brassPrimary.opacity(0.45)

                    let rounded = Path(roundedRect: rect, cornerRadius: min(3, barW * 0.35))
                    context.fill(rounded, with: .color(fillColor.opacity(0.85)))
                    context.stroke(rounded, with: .color(fillColor), lineWidth: 0.7)

                    // 累计成功曲线点（右侧坐标 0~100%）
                    let cdfY = topPad + plotH * (1.0 - CGFloat(bar.cumAtOrAbove))
                    let pt = CGPoint(x: cx, y: cdfY)
                    if idx == 0 {
                        cdfPath.move(to: pt)
                    } else {
                        cdfPath.addLine(to: pt)
                    }

                    // 稀疏下标数值标签避免重叠
                    let stepLabel = max(1, count / 7)
                    if idx == 0 || idx == count - 1 || idx.isMultiple(of: stepLabel) {
                        context.draw(
                            Text(bar.label)
                                .font(.system(size: 9, weight: .semibold, design: .rounded).monospacedDigit())
                                .foregroundStyle(theme.secondaryText),
                            at: CGPoint(x: cx, y: topPad + plotH + 11)
                        )
                    }
                }

                // 3. 累计成功（≥ X）平滑折线
                context.stroke(
                    cdfPath,
                    with: .color(theme.candleAccent.opacity(0.85)),
                    style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round)
                )

                // 4. 均值竖向标线
                if let meanIdx = bars.firstIndex(where: { Double($0.maxVal) >= distribution.mean }) {
                    let mx = leftPad + slotW * (CGFloat(meanIdx) + 0.5)
                    var meanLine = Path()
                    meanLine.move(to: CGPoint(x: mx, y: topPad))
                    meanLine.addLine(to: CGPoint(x: mx, y: topPad + plotH))
                    context.stroke(
                        meanLine,
                        with: .color(theme.brassBrightHighlight.opacity(0.8)),
                        style: StrokeStyle(lineWidth: 1.2, dash: [3, 3])
                    )
                }

                // 5. 若设置了目标 DC 门槛，绘制醒目朱砂分割竖线
                if let target = targetThreshold,
                   let dcIdx = bars.firstIndex(where: { $0.maxVal >= target }) {
                    let dx = leftPad + slotW * (CGFloat(dcIdx) + 0.2)
                    var dcLine = Path()
                    dcLine.move(to: CGPoint(x: dx, y: topPad))
                    dcLine.addLine(to: CGPoint(x: dx, y: topPad + plotH))
                    context.stroke(
                        dcLine,
                        with: .color(theme.waxSealCrimson),
                        style: StrokeStyle(lineWidth: 1.8)
                    )
                }
            }
            .frame(height: 158)

            // 图例说明条
            HStack(spacing: 12) {
                legendItem(color: theme.brassBrightHighlight, text: "单点分布")
                legendItem(color: theme.candleAccent, text: "累计 ≥X 成功率")
                if let targetThreshold {
                    legendItem(color: theme.waxSealCrimson, text: "DC \(targetThreshold) 门槛")
                }
                Spacer()
                Text("众数 \(distribution.modeValue)")
                    .font(ArcaneTypography.microRune)
                    .foregroundStyle(theme.mutedText)
            }
        }
    }

    private func legendItem(color: Color, text: String) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 7, height: 7)
            Text(text)
                .font(ArcaneTypography.microRune)
                .foregroundStyle(theme.secondaryText)
        }
    }
}
