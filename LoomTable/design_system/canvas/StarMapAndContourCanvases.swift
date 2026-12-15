//
//  StarMapAndContourCanvases.swift
//  LoomTable
//
//  【职责说明】：提供程序化 SwiftUI Canvas 绘制的星象图背景、羊皮纸地形等高线纹理与旋转黄铜星盘罗盘。
//  【设计模式】：纯粹渲染视图组件，与业务状态零耦合。
//  【设计原则】：遵循单一职责原则 (SRP)，以数学几何替代静态图片资源。
//

import SwiftUI

/// 【职责说明】：程序化绘制的星象图背景画布（含黄道经纬弧线、星座连线与分级星点）。
/// 【设计模式】：纯表现层 Canvas 绘制组件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct StarMapCanvas: View {
    @Environment(\.arcaneTheme) private var theme
    public var seed: UInt64
    public var opacity: Double
    public var showConstellations: Bool

    public init(seed: UInt64 = 42, opacity: Double = 0.45, showConstellations: Bool = true) {
        self.seed = seed
        self.opacity = opacity
        self.showConstellations = showConstellations
    }

    public var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            guard w > 4, h > 4 else { return }

            let lineColor = theme.brassPrimary.opacity(0.16 * opacity)
            let starColor = theme.brassBrightHighlight.opacity(0.85 * opacity)

            // 1. 绘制同心星轨与黄道交叉线
            let center = CGPoint(x: w * 0.52, y: h * 0.36)
            let maxR = max(w, h) * 0.88
            for ringIndex in 1...4 {
                let r = maxR * CGFloat(ringIndex) / 4.2
                let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                var circlePath = Path()
                circlePath.addEllipse(in: rect)
                context.stroke(
                    circlePath,
                    with: .color(lineColor),
                    style: StrokeStyle(lineWidth: 0.8, dash: ringIndex.isMultiple(of: 2) ? [4, 6] : [])
                )
            }

            // 径向经线
            for ray in 0..<8 {
                let angle = Double(ray) * (.pi / 4.0) + 0.22
                var rayPath = Path()
                rayPath.move(to: center)
                rayPath.addLine(to: CGPoint(
                    x: center.x + CGFloat(cos(angle)) * maxR,
                    y: center.y + CGFloat(sin(angle)) * maxR
                ))
                context.stroke(rayPath, with: .color(lineColor.opacity(0.6)), lineWidth: 0.6)
            }

            // 2. 确定性生成星点与星座连线
            var rng = SeededLinearGenerator(seed: seed)
            var anchorPoints: [CGPoint] = []
            for idx in 0..<36 {
                let px = rng.nextFraction() * w
                let py = rng.nextFraction() * h
                let pt = CGPoint(x: px, y: py)
                let radius = (idx % 7 == 0) ? 2.1 : (idx % 3 == 0 ? 1.4 : 0.9)
                let dotRect = CGRect(x: px - radius, y: py - radius, width: radius * 2, height: radius * 2)
                context.fill(Path(ellipseIn: dotRect), with: .color(starColor.opacity(idx % 5 == 0 ? 0.95 : 0.55)))

                if idx % 3 == 0 {
                    anchorPoints.append(pt)
                }
                if idx % 7 == 0 {
                    // 为亮星绘制十字星芒
                    var flare = Path()
                    flare.move(to: CGPoint(x: px - 6, y: py))
                    flare.addLine(to: CGPoint(x: px + 6, y: py))
                    flare.move(to: CGPoint(x: px, y: py - 6))
                    flare.addLine(to: CGPoint(x: px, y: py + 6))
                    context.stroke(flare, with: .color(starColor.opacity(0.65)), lineWidth: 0.7)
                }
            }

            if showConstellations, anchorPoints.count >= 4 {
                var constPath = Path()
                for idx in 0..<(anchorPoints.count - 1) where idx % 3 != 2 {
                    constPath.move(to: anchorPoints[idx])
                    constPath.addLine(to: anchorPoints[idx + 1])
                }
                context.stroke(
                    constPath,
                    with: .color(theme.brassPrimary.opacity(0.26 * opacity)),
                    style: StrokeStyle(lineWidth: 0.75, dash: [3, 4])
                )
            }
        }
        .allowsHitTesting(false)
    }
}

/// 【职责说明】：程序化绘制的羊皮纸地形等高线与手绘航海方位网底纹。
/// 【设计模式】：纯表现层 Canvas 绘制组件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ContourMapCanvas: View {
    @Environment(\.arcaneTheme) private var theme
    public var seed: UInt64
    public var lineColorOverride: Color?
    public var opacity: Double

    public init(seed: UInt64 = 108, lineColorOverride: Color? = nil, opacity: Double = 0.28) {
        self.seed = seed
        self.lineColorOverride = lineColorOverride
        self.opacity = opacity
    }

    public var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            guard w > 8, h > 8 else { return }

            let baseColor = (lineColorOverride ?? theme.brassPrimary).opacity(opacity)
            var rng = SeededLinearGenerator(seed: seed)

            // 绘制两组有机波纹等高线峰谷
            let foci: [CGPoint] = [
                CGPoint(x: w * (0.22 + rng.nextFraction() * 0.2), y: h * (0.28 + rng.nextFraction() * 0.2)),
                CGPoint(x: w * (0.68 + rng.nextFraction() * 0.18), y: h * (0.65 + rng.nextFraction() * 0.18))
            ]

            for (focusIndex, focus) in foci.enumerated() {
                for ring in 1...6 {
                    let baseRadius = CGFloat(ring) * min(w, h) * 0.13
                    var contour = Path()
                    let segments = 36
                    for step in 0...segments {
                        let theta = Double(step) / Double(segments) * .pi * 2.0
                        let wobble = 1.0
                            + 0.14 * sin(theta * 3.0 + Double(ring) * 0.7 + Double(focusIndex))
                            + 0.08 * cos(theta * 5.0 - Double(seed % 11))
                        let r = baseRadius * CGFloat(wobble)
                        let pt = CGPoint(
                            x: focus.x + CGFloat(cos(theta)) * r * 1.25,
                            y: focus.y + CGFloat(sin(theta)) * r * 0.85
                        )
                        if step == 0 {
                            contour.move(to: pt)
                        } else {
                            contour.addLine(to: pt)
                        }
                    }
                    contour.closeSubpath()
                    context.stroke(
                        contour,
                        with: .color(baseColor.opacity(Double(7 - ring) / 7.0)),
                        lineWidth: ring == 1 ? 1.1 : 0.7
                    )
                }
            }

            // 右下角手绘八方风向罗盘线
            let roseCenter = CGPoint(x: w * 0.86, y: h * 0.78)
            var rose = Path()
            let arm: CGFloat = min(w, h) * 0.14
            for i in 0..<8 {
                let angle = Double(i) * .pi / 4.0
                let len = i.isMultiple(of: 2) ? arm : arm * 0.55
                rose.move(to: roseCenter)
                rose.addLine(to: CGPoint(
                    x: roseCenter.x + CGFloat(cos(angle)) * len,
                    y: roseCenter.y + CGFloat(sin(angle)) * len
                ))
            }
            context.stroke(rose, with: .color(baseColor.opacity(0.9)), lineWidth: 0.8)
        }
        .allowsHitTesting(false)
    }
}

/// 【职责说明】：程序化绘制的精密黄铜星盘罗盘（支持旋转角度与中心纹章叠加），用于 Onboarding 与空状态。
/// 【设计模式】：纯表现层 Canvas 绘制组件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct AstrolabeCompassCanvas: View {
    @Environment(\.arcaneTheme) private var theme
    public var rotationDegrees: Double
    public var showTicks: Bool

    public init(rotationDegrees: Double = 0, showTicks: Bool = true) {
        self.rotationDegrees = rotationDegrees
        self.showTicks = showTicks
    }

    public var body: some View {
        Canvas { context, size in
            let side = min(size.width, size.height)
            guard side > 16 else { return }
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let outerR = side * 0.46
            let midR = side * 0.34
            let innerR = side * 0.21

            let primaryBrass = theme.brassPrimary
            let brightBrass = theme.brassBrightHighlight
            let candle = theme.candleAccent

            // 外环双圈
            context.stroke(
                Path(ellipseIn: CGRect(x: center.x - outerR, y: center.y - outerR, width: outerR * 2, height: outerR * 2)),
                with: .color(primaryBrass.opacity(0.85)),
                lineWidth: 1.6
            )
            let outerInnerR = outerR * 0.92
            context.stroke(
                Path(ellipseIn: CGRect(x: center.x - outerInnerR, y: center.y - outerInnerR, width: outerInnerR * 2, height: outerInnerR * 2)),
                with: .color(primaryBrass.opacity(0.42)),
                lineWidth: 0.9
            )

            // 刻度齿
            if showTicks {
                var ticks = Path()
                for step in 0..<36 {
                    let angle = (Double(step) * 10.0 + rotationDegrees * 0.4) * .pi / 180.0
                    let isMajor = step.isMultiple(of: 3)
                    let r1 = outerInnerR
                    let r2 = isMajor ? outerR : (outerInnerR + (outerR - outerInnerR) * 0.55)
                    ticks.move(to: CGPoint(x: center.x + CGFloat(cos(angle)) * r1, y: center.y + CGFloat(sin(angle)) * r1))
                    ticks.addLine(to: CGPoint(x: center.x + CGFloat(cos(angle)) * r2, y: center.y + CGFloat(sin(angle)) * r2))
                }
                context.stroke(ticks, with: .color(brightBrass.opacity(0.75)), lineWidth: 1.0)
            }

            // 偏心黄道环（随 rotationDegrees 转动）
            let rad = rotationDegrees * .pi / 180.0
            let eccentricOffset = CGPoint(
                x: center.x + CGFloat(cos(rad)) * side * 0.045,
                y: center.y + CGFloat(sin(rad)) * side * 0.045
            )
            context.stroke(
                Path(ellipseIn: CGRect(x: eccentricOffset.x - midR, y: eccentricOffset.y - midR, width: midR * 2, height: midR * 2)),
                with: .color(candle.opacity(0.7)),
                style: StrokeStyle(lineWidth: 1.2, dash: [6, 4])
            )

            // 四象限星象交线与四角节点
            var cross = Path()
            for q in 0..<4 {
                let a = rad + Double(q) * .pi / 2.0
                let pOuter = CGPoint(x: center.x + CGFloat(cos(a)) * outerInnerR, y: center.y + CGFloat(sin(a)) * outerInnerR)
                cross.move(to: center)
                cross.addLine(to: pOuter)

                let nodeR: CGFloat = 3.2
                context.fill(
                    Path(ellipseIn: CGRect(x: pOuter.x - nodeR, y: pOuter.y - nodeR, width: nodeR * 2, height: nodeR * 2)),
                    with: .color(brightBrass)
                )
            }
            context.stroke(cross, with: .color(primaryBrass.opacity(0.35)), lineWidth: 0.9)

            // 内环星盘核
            context.stroke(
                Path(ellipseIn: CGRect(x: center.x - innerR, y: center.y - innerR, width: innerR * 2, height: innerR * 2)),
                with: .color(brightBrass.opacity(0.8)),
                lineWidth: 1.3
            )
        }
        .allowsHitTesting(false)
    }
}

/// 【职责说明】：确定性线性同余伪随机数生成器，保证每次重绘星图/等高线拓扑稳定不闪烁跳变。
/// 【设计模式】：值类型工具。
/// 【设计原则】：遵循单一职责原则 (SRP)。
private struct SeededLinearGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        self.state = seed == 0 ? 1 : seed
    }

    mutating func nextFraction() -> CGFloat {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        let value = Double((state >> 16) & 0xFFFF) / Double(0xFFFF)
        return CGFloat(value)
    }
}
