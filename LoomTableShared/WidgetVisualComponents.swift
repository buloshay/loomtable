//
//  WidgetVisualComponents.swift
//  LoomTableShared
//
//  【职责说明】：为主 App 桌面生态画廊与 WidgetKit / Live Activity 扩展共同提供的自绘矢量微组件（星盘倒计时表环、双月相微章、盾徽生命环与灵动岛脉冲条）。
//  【设计模式】：纯矢量 Canvas 组件库 (Pure Canvas Components)。
//  【设计原则】：遵循单一职责原则 (SRP) 与非标星图羊皮纸设计红线。
//

import SwiftUI

/// 【职责说明】：绘制小型黄铜星盘倒计时表环，用于「下次团聚」小组件与桌面画廊预览。
/// 【设计模式】：自绘 Canvas 仪表组件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WidgetAstrolabeCountdownDial: View {
    public let progress: Double
    public let isLive: Bool
    public let accentColor: Color

    public init(
        progress: Double,
        isLive: Bool = false,
        accentColor: Color = ArcaneWidgetPalette.brassBright
    ) {
        self.progress = min(1.0, max(0.0, progress))
        self.isLive = isLive
        self.accentColor = accentColor
    }

    public var body: some View {
        ZStack {
            Canvas { context, size in
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                let radius = min(size.width, size.height) * 0.44

                // 外环刻度
                var ring = Path()
                ring.addEllipse(in: CGRect(
                    x: center.x - radius,
                    y: center.y - radius,
                    width: radius * 2,
                    height: radius * 2
                ))
                context.stroke(ring, with: .color(accentColor.opacity(0.32)), lineWidth: 1.2)

                // 12 宫位刻度线
                for i in 0..<12 {
                    let angle = CGFloat(i) * (.pi * 2 / 12) - (.pi / 2)
                    let p1 = CGPoint(x: center.x + cos(angle) * radius * 0.80, y: center.y + sin(angle) * radius * 0.80)
                    let p2 = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
                    var seg = Path()
                    seg.move(to: p1)
                    seg.addLine(to: p2)
                    context.stroke(seg, with: .color(accentColor.opacity(0.55)), lineWidth: i % 3 == 0 ? 1.4 : 0.8)
                }

                // 筹备进度弧
                var arc = Path()
                arc.addArc(
                    center: center,
                    radius: radius * 0.68,
                    startAngle: .degrees(-90),
                    endAngle: .degrees(-90 + max(0.04, progress) * 360),
                    clockwise: false
                )
                context.stroke(arc, with: .color(accentColor), style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
            }

            Image(systemName: isLive ? "dot.radiowaves.left.and.right" : "hourglass")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(accentColor)
        }
    }
}

/// 【职责说明】：绘制小型历法双月相微章，用于「战役脉搏」小组件呈递当前世界天象。
/// 【设计模式】：自绘 Canvas 天文微标。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WidgetMoonPhaseBadgeCanvas: View {
    public let primaryGlowColor: Color
    public let secondaryGlowColor: Color

    public init(
        primaryGlowColor: Color = ArcaneWidgetPalette.brassBright,
        secondaryGlowColor: Color = ArcaneWidgetPalette.arcaneIndigo
    ) {
        self.primaryGlowColor = primaryGlowColor
        self.secondaryGlowColor = secondaryGlowColor
    }

    public var body: some View {
        Canvas { context, size in
            let r1 = min(size.width, size.height) * 0.30
            let c1 = CGPoint(x: size.width * 0.42, y: size.height * 0.50)
            let primaryMoon = Path(ellipseIn: CGRect(x: c1.x - r1, y: c1.y - r1, width: r1 * 2, height: r1 * 2))
            context.fill(primaryMoon, with: .color(primaryGlowColor.opacity(0.88)))

            let shadowOffset = r1 * 0.48
            let shadowMoon = Path(ellipseIn: CGRect(x: c1.x - r1 + shadowOffset, y: c1.y - r1, width: r1 * 1.7, height: r1 * 2))
            context.fill(shadowMoon, with: .color(ArcaneWidgetPalette.midnightCanvas.opacity(0.65)))

            let r2 = r1 * 0.46
            let c2 = CGPoint(x: size.width * 0.78, y: size.height * 0.32)
            let secondaryMoon = Path(ellipseIn: CGRect(x: c2.x - r2, y: c2.y - r2, width: r2 * 2, height: r2 * 2))
            context.fill(secondaryMoon, with: .color(secondaryGlowColor.opacity(0.9)))
        }
    }
}

/// 【职责说明】：绘制「角色速览」用微型盾形生命与护甲环表。
/// 【设计模式】：自绘 Canvas 状态徽章。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WidgetHPShieldGaugeCanvas: View {
    public let hpRatio: Double
    public let currentHP: Int
    public let armorClass: Int
    public let hpColor: Color

    public init(hpRatio: Double, currentHP: Int, armorClass: Int, hpColor: Color) {
        self.hpRatio = min(1.0, max(0.0, hpRatio))
        self.currentHP = currentHP
        self.armorClass = armorClass
        self.hpColor = hpColor
    }

    public var body: some View {
        ZStack {
            Canvas { context, size in
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                let radius = min(size.width, size.height) * 0.42

                var track = Path()
                track.addEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
                context.stroke(track, with: .color(ArcaneWidgetPalette.astralElevated), lineWidth: 4.0)

                var arc = Path()
                arc.addArc(
                    center: center,
                    radius: radius,
                    startAngle: .degrees(-90),
                    endAngle: .degrees(-90 + max(0.03, hpRatio) * 360),
                    clockwise: false
                )
                context.stroke(arc, with: .color(hpColor), style: StrokeStyle(lineWidth: 4.0, lineCap: .round))
            }

            VStack(spacing: 0) {
                Text("\(currentHP)")
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundStyle(hpColor)
                Text("AC \(armorClass)")
                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ArcaneWidgetPalette.brassBright)
            }
        }
    }
}

/// 【职责说明】：灵动岛展开态或锁屏横幅用的黄铜议程进度条。
/// 【设计模式】：轻量进度指示器。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WidgetDynamicIslandPulseBar: View {
    public let completed: Int
    public let total: Int
    public let accentColor: Color

    public init(completed: Int, total: Int, accentColor: Color = ArcaneWidgetPalette.brassBright) {
        self.completed = max(0, completed)
        self.total = max(0, total)
        self.accentColor = accentColor
    }

    public var body: some View {
        let ratio = total > 0 ? min(1.0, Double(completed) / Double(total)) : 0
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(ArcaneWidgetPalette.astralElevated)
                Capsule()
                    .fill(accentColor)
                    .frame(width: max(3, geo.size.width * ratio))
            }
        }
        .frame(height: 4)
    }
}
