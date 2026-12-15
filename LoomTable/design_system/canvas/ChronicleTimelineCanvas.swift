//
//  ChronicleTimelineCanvas.swift
//  LoomTable
//
//  【职责说明】：提供编年史时间线与自定义历法专属 Canvas 组件：双月/多月相实时矢量绘制（`LunarPhaseOrbCanvas`）与交互式黄铜编年缩放标尺（`ChronicleAxisRulerCanvas`）。
//  【设计模式】：纯表现层 Canvas 绘制组件。
//  【设计原则】：遵循单一职责原则 (SRP) 与无外部图片依赖原则。
//

import SwiftUI

/// 【职责说明】：根据月相循环进度（0.0 ~ 1.0）纯数学绘制卫星圆盘盈亏光影与外围星晕。
/// 【设计模式】：Canvas 矢量母题组件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct LunarPhaseOrbCanvas: View {
    @Environment(\.arcaneTheme) private var theme

    public let reading: MoonPhaseReading

    public init(reading: MoonPhaseReading) {
        self.reading = reading
    }

    public var body: some View {
        Canvas { context, size in
            let side = min(size.width, size.height)
            guard side > 8 else { return }
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius = side * 0.38
            let moonColor = Color(hex: reading.colorHex)

            // 1. 满月/近满月外星晕
            if reading.illumination > 0.65 {
                let haloR = radius * 1.32
                let haloRect = CGRect(x: center.x - haloR, y: center.y - haloR, width: haloR * 2, height: haloR * 2)
                context.fill(
                    Path(ellipseIn: haloRect),
                    with: .color(moonColor.opacity(0.18 * reading.illumination))
                )
            }

            // 2. 暗面基底圆
            let diskRect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
            let diskPath = Path(ellipseIn: diskRect)
            context.fill(diskPath, with: .color(theme.inputSlotBackground))

            // 3. 受光面几何路径（采用扫掠椭圆弧模拟三维球体明暗界线）
            let p = reading.cycleProgress
            if reading.illumination > 0.03 {
                var litPath = Path()
                let isWaxing = p < 0.5
                // cos(2πp) 决定明暗界线横向半径
                let terminatorScale = CGFloat(cos(p * 2.0 * .pi))
                let steps = 28

                for i in 0...steps {
                    let theta = -.pi / 2.0 + Double(i) / Double(steps) * .pi
                    let edgeSign: CGFloat = isWaxing ? 1.0 : -1.0
                    let x = center.x + edgeSign * radius * CGFloat(cos(theta))
                    let y = center.y + radius * CGFloat(sin(theta))
                    if i == 0 { litPath.move(to: CGPoint(x: x, y: y)) } else { litPath.addLine(to: CGPoint(x: x, y: y)) }
                }
                for i in stride(from: steps, through: 0, by: -1) {
                    let theta = -.pi / 2.0 + Double(i) / Double(steps) * .pi
                    let innerSign: CGFloat = isWaxing ? terminatorScale : -terminatorScale
                    let x = center.x + innerSign * radius * CGFloat(cos(theta))
                    let y = center.y + radius * CGFloat(sin(theta))
                    litPath.addLine(to: CGPoint(x: x, y: y))
                }
                litPath.closeSubpath()
                context.fill(litPath, with: .color(moonColor.opacity(0.92)))
            }

            // 4. 外缘黄铜星盘细环
            context.stroke(
                diskPath,
                with: .color(theme.brassBorderStroke.opacity(0.75)),
                lineWidth: 1.1
            )
        }
        .allowsHitTesting(false)
    }
}

/// 【职责说明】：编年史缩放时间轴节点数据投影。
/// 【设计模式】：渲染投影值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ChronicleAxisMarker: Identifiable, Sendable, Equatable {
    public let id: UUID
    public let title: String
    public let absoluteDay: Int
    public let colorHex: String
    public let isPinned: Bool
    public let isSelected: Bool

    public init(
        id: UUID,
        title: String,
        absoluteDay: Int,
        colorHex: String,
        isPinned: Bool,
        isSelected: Bool
    ) {
        self.id = id
        self.title = title
        self.absoluteDay = absoluteDay
        self.colorHex = colorHex
        self.isPinned = isPinned
        self.isSelected = isSelected
    }
}

/// 【职责说明】：横向可缩放黄铜编年标尺画布，展示事件星点、当前世界日期红铜游标与节庆菱标。
/// 【设计模式】：Canvas 渲染组件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ChronicleAxisRulerCanvas: View {
    @Environment(\.arcaneTheme) private var theme

    public let markers: [ChronicleAxisMarker]
    public let currentAbsoluteDay: Int
    public let minAbsoluteDay: Int
    public let maxAbsoluteDay: Int
    public let onSelectEvent: (UUID) -> Void

    public init(
        markers: [ChronicleAxisMarker],
        currentAbsoluteDay: Int,
        minAbsoluteDay: Int,
        maxAbsoluteDay: Int,
        onSelectEvent: @escaping (UUID) -> Void
    ) {
        self.markers = markers
        self.currentAbsoluteDay = currentAbsoluteDay
        self.minAbsoluteDay = minAbsoluteDay
        self.maxAbsoluteDay = max(minAbsoluteDay + 1, maxAbsoluteDay)
        self.onSelectEvent = onSelectEvent
    }

    public var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let span = CGFloat(max(1, maxAbsoluteDay - minAbsoluteDay))
            let leftPad: CGFloat = 22
            let usableW = max(20, size.width - leftPad * 2)
            let axisY = size.height * 0.56
            let themeCopy = theme

            ZStack {
                Canvas { context, canvasSize in
                    // 1. 主黄铜轨道线
                    var track = Path()
                    track.move(to: CGPoint(x: leftPad, y: axisY))
                    track.addLine(to: CGPoint(x: canvasSize.width - leftPad, y: axisY))
                    context.stroke(track, with: .color(themeCopy.brassPrimary.opacity(0.55)), lineWidth: 1.5)

                    // 2. 等分刻度齿
                    var ticks = Path()
                    for step in 0...16 {
                        let tx = leftPad + usableW * CGFloat(step) / 16.0
                        let tickH: CGFloat = step.isMultiple(of: 4) ? 10 : 5
                        ticks.move(to: CGPoint(x: tx, y: axisY - tickH * 0.5))
                        ticks.addLine(to: CGPoint(x: tx, y: axisY + tickH * 0.5))
                    }
                    context.stroke(ticks, with: .color(themeCopy.brassBorderStroke.opacity(0.45)), lineWidth: 0.9)

                    // 3. 当前世界时刻「今日指针」游标
                    let clampedNow = max(minAbsoluteDay, min(maxAbsoluteDay, currentAbsoluteDay))
                    let nowX = leftPad + usableW * CGFloat(clampedNow - minAbsoluteDay) / span
                    var pointer = Path()
                    pointer.move(to: CGPoint(x: nowX, y: 8))
                    pointer.addLine(to: CGPoint(x: nowX, y: canvasSize.height - 8))
                    context.stroke(
                        pointer,
                        with: .color(themeCopy.candleAccent.opacity(0.9)),
                        style: StrokeStyle(lineWidth: 1.4, dash: [3, 3])
                    )
                    var diamond = Path()
                    diamond.move(to: CGPoint(x: nowX, y: 6))
                    diamond.addLine(to: CGPoint(x: nowX + 5, y: 12))
                    diamond.addLine(to: CGPoint(x: nowX, y: 18))
                    diamond.addLine(to: CGPoint(x: nowX - 5, y: 12))
                    diamond.closeSubpath()
                    context.fill(diamond, with: .color(themeCopy.candleAccent))

                    // 4. 事件星点
                    for marker in markers {
                        let ratio = CGFloat(marker.absoluteDay - minAbsoluteDay) / span
                        let mx = leftPad + usableW * min(1, max(0, ratio))
                        let r: CGFloat = marker.isSelected ? 7.5 : (marker.isPinned ? 6.0 : 4.5)
                        let dotColor = Color(hex: marker.colorHex)
                        let rect = CGRect(x: mx - r, y: axisY - r, width: r * 2, height: r * 2)
                        context.fill(Path(ellipseIn: rect), with: .color(dotColor))
                        if marker.isSelected || marker.isPinned {
                            let ringR = r + 3.5
                            let ringRect = CGRect(x: mx - ringR, y: axisY - ringR, width: ringR * 2, height: ringR * 2)
                            context.stroke(
                                Path(ellipseIn: ringRect),
                                with: .color(marker.isSelected ? themeCopy.brassBrightHighlight : dotColor.opacity(0.7)),
                                lineWidth: marker.isSelected ? 1.8 : 1.0
                            )
                        }
                    }
                }

                // 可点击命中区
                ForEach(markers) { marker in
                    let ratio = CGFloat(marker.absoluteDay - minAbsoluteDay) / span
                    let mx = leftPad + usableW * min(1, max(0, ratio))
                    Color.clear
                        .frame(width: 28, height: 32)
                        .contentShape(Rectangle())
                        .position(x: mx, y: axisY)
                        .onTapGesture {
                            onSelectEvent(marker.id)
                        }
                }
            }
        }
    }
}
