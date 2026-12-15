//
//  BrassSessionChronometerCanvas.swift
//  LoomTable
//
//  【职责说明】：绘制「开团星钟计时盘」与「场景耗时占比黄铜标尺」自定义矢量画布。
//  【设计模式】：纯表现层 Canvas 组件 (Pure Canvas)。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸非标美学。
//

import SwiftUI

/// 【职责说明】：带黄铜刻度盘、旋转星轨指针与运行态脉冲光晕的开团计时表盘。
/// 【设计模式】：自绘 Canvas 视图。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct BrassSessionChronometerCanvas: View {
    @Environment(\.arcaneTheme) private var theme

    public let elapsedSeconds: Int
    public let status: SessionRuntimeStatus
    public let referenceDate: Date

    public init(elapsedSeconds: Int, status: SessionRuntimeStatus, referenceDate: Date = Date()) {
        self.elapsedSeconds = max(0, elapsedSeconds)
        self.status = status
        self.referenceDate = referenceDate
    }

    public var body: some View {
        ZStack {
            Canvas { context, size in
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                let radius = min(size.width, size.height) * 0.44
                let ringColor = Color(hex: status.accentHex)

                // 外圈黄铜刻度环
                var outerCircle = Path()
                outerCircle.addEllipse(in: CGRect(
                    x: center.x - radius,
                    y: center.y - radius,
                    width: radius * 2,
                    height: radius * 2
                ))
                context.stroke(outerCircle, with: .color(theme.brassBorderStroke.opacity(0.65)), lineWidth: 1.5)

                // 60 秒刻度
                for tick in 0..<60 {
                    let angle = CGFloat(tick) * (.pi * 2 / 60) - (.pi / 2)
                    let isMajor = tick % 5 == 0
                    let innerR = radius * (isMajor ? 0.84 : 0.90)
                    let p1 = CGPoint(x: center.x + cos(angle) * innerR, y: center.y + sin(angle) * innerR)
                    let p2 = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
                    var seg = Path()
                    seg.move(to: p1)
                    seg.addLine(to: p2)
                    context.stroke(
                        seg,
                        with: .color(isMajor ? theme.brassBrightHighlight.opacity(0.85) : theme.brassBorderStroke.opacity(0.4)),
                        lineWidth: isMajor ? 1.4 : 0.7
                    )
                }

                // 秒进度弧
                let secFraction = Double(elapsedSeconds % 60) / 60.0
                if secFraction > 0 || status == .running {
                    let endAngle = Angle.degrees(-90 + max(0.02, secFraction) * 360)
                    var arc = Path()
                    arc.addArc(
                        center: center,
                        radius: radius * 0.76,
                        startAngle: .degrees(-90),
                        endAngle: endAngle,
                        clockwise: false
                    )
                    context.stroke(
                        arc,
                        with: .color(ringColor),
                        style: StrokeStyle(lineWidth: 3.0, lineCap: .round)
                    )
                }

                // 星针光点
                let pointerAngle = CGFloat(elapsedSeconds % 60) * (.pi * 2 / 60) - (.pi / 2)
                let dotR = radius * 0.76
                let dotPt = CGPoint(x: center.x + cos(pointerAngle) * dotR, y: center.y + sin(pointerAngle) * dotR)
                let dotPath = Path(ellipseIn: CGRect(x: dotPt.x - 4, y: dotPt.y - 4, width: 8, height: 8))
                context.fill(dotPath, with: .color(status == .running ? theme.candleAccent : ringColor))
            }

            VStack(spacing: 4) {
                Text(status.displayName)
                    .font(ArcaneTypography.microRune)
                    .foregroundStyle(Color(hex: status.accentHex))

                Text(SessionTimingAndSceneEngine.formattedClock(seconds: elapsedSeconds))
                    .font(.system(size: 24, weight: .bold, design: .monospaced))
                    .foregroundStyle(theme.primaryText)
                    .contentTransition(.numericText())
            }
        }
    }
}

/// 【职责说明】：以多段色彩占比条展示一场团务中各个场景消耗的时间分布。
/// 【设计模式】：轻量自定义比例条组件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SceneDurationBreakdownBar: View {
    @Environment(\.arcaneTheme) private var theme
    public let breakdown: [(scene: SessionSceneEntry, seconds: Int, ratio: Double)]

    public init(breakdown: [(scene: SessionSceneEntry, seconds: Int, ratio: Double)]) {
        self.breakdown = breakdown
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            GeometryReader { geo in
                HStack(spacing: 2) {
                    let activeItems = breakdown.filter { $0.seconds > 0 }
                    if activeItems.isEmpty {
                        Capsule()
                            .fill(theme.inputSlotBackground)
                    } else {
                        ForEach(activeItems, id: \.scene.id) { item in
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(Color(hex: item.scene.moodTag.accentHex))
                                .frame(width: max(8, geo.size.width * item.ratio - 2))
                        }
                    }
                }
            }
            .frame(height: 12)
            .clipShape(Capsule())
            .overlay {
                Capsule().stroke(theme.brassBorderStroke.opacity(0.45), lineWidth: 0.8)
            }

            if !breakdown.isEmpty {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], alignment: .leading, spacing: 6) {
                    ForEach(breakdown, id: \.scene.id) { item in
                        HStack(spacing: 6) {
                            Circle()
                                .fill(Color(hex: item.scene.moodTag.accentHex))
                                .frame(width: 8, height: 8)
                            Text(item.scene.title)
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.primaryText)
                                .lineLimit(1)
                            Spacer(minLength: 4)
                            Text(SessionTimingAndSceneEngine.formattedClock(seconds: item.seconds, forceHours: false))
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.secondaryText)
                        }
                    }
                }
            }
        }
    }
}
