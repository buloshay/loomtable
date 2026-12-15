//
//  ArcaneWorkbenchComponents.swift
//  LoomTable
//
//  【职责说明】：提供角色卡工作台专用非标 UI 组件：8 步卷轴进度导航栏、法术位菱形晶槽指示器、负重刻度条与星图对比条。
//  【设计模式】：非标组合控件家族 (Arcane Atlas Design System)。
//  【设计原则】：遵循单一职责原则 (SRP) 与非标视觉红线（零裸系统外观控件）。
//

import SwiftUI

/// 【职责说明】：工作台横滑黄铜步骤索引条，标明当前焦点的同时保留任意跳步能力。
/// 【设计模式】：可复用的状态导航栏组件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ArcaneStepStripBar: View {
    @Environment(\.arcaneTheme) private var theme
    public let stepTitles: [String]
    @Binding public var currentStep: Int

    public init(stepTitles: [String], currentStep: Binding<Int>) {
        self.stepTitles = stepTitles
        self._currentStep = currentStep
    }

    public var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(stepTitles.enumerated()), id: \.offset) { index, title in
                        let isSelected = (currentStep == index)
                        let isCompleted = (index < currentStep)
                        Button {
                            withAnimation(ArcaneMetrics.mechanicalSpring) {
                                currentStep = index
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Text("\(index + 1)")
                                    .font(ArcaneTypography.numericSmall)
                                    .foregroundStyle(isSelected ? theme.textOnBrassButton : theme.brassBrightHighlight)
                                    .frame(width: 20, height: 20)
                                    .background(isSelected ? theme.brassBrightHighlight : theme.brassPrimary.opacity(0.18))
                                    .clipShape(Circle())

                                Text(title)
                                    .font(ArcaneTypography.captionNote.weight(isSelected ? .bold : .medium))
                                    .foregroundStyle(isSelected ? theme.primaryText : theme.secondaryText)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(isSelected ? theme.cardElevatedSurface : theme.cardSurface.opacity(0.65))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(
                                        isSelected
                                            ? theme.brassBrightHighlight
                                            : (isCompleted ? theme.emeraldSuccess.opacity(0.55) : theme.brassBorderStroke.opacity(0.32)),
                                        lineWidth: isSelected ? 1.4 : 0.9
                                    )
                            }
                        }
                        .buttonStyle(.plain)
                        .id(index)
                        .accessibilityIdentifier("characterBuilder.step.\(index)")
                    }
                }
                .padding(.horizontal, ArcaneMetrics.spacingM)
                .padding(.vertical, 8)
            }
            .onChange(of: currentStep) { _, newValue in
                withAnimation(ArcaneMetrics.parchmentEase) {
                    proxy.scrollTo(newValue, anchor: .center)
                }
            }
        }
        .background(theme.navigationBarBackground.opacity(0.92))
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(theme.brassBorderStroke.opacity(0.35))
                .frame(height: 1)
        }
    }
}

/// 【职责说明】：法术位菱形奥术晶槽行组件，直观呈现某环阶法术位的满槽/已消耗状态。
/// 【设计模式】：原子数据展示控件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ArcaneSpellSlotRow: View {
    @Environment(\.arcaneTheme) private var theme
    public let pool: SpellSlotPool
    public let accentColor: Color?

    public init(pool: SpellSlotPool, accentColor: Color? = nil) {
        self.pool = pool
        self.accentColor = accentColor
    }

    public var body: some View {
        let color = accentColor ?? theme.astralIndigo
        HStack(spacing: 10) {
            Text(pool.circleTitle)
                .font(ArcaneTypography.captionNote.weight(.bold))
                .foregroundStyle(theme.primaryText)
                .frame(width: 40, alignment: .leading)

            HStack(spacing: 6) {
                ForEach(0..<max(0, pool.maxSlots), id: \.self) { idx in
                    let isAvailable = idx < pool.currentSlots
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(isAvailable ? color : theme.inputSlotBackground)
                        .frame(width: 14, height: 14)
                        .rotationEffect(.degrees(45))
                        .overlay {
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .stroke(isAvailable ? theme.brassBrightHighlight : theme.brassBorderStroke.opacity(0.45), lineWidth: 1)
                                .rotationEffect(.degrees(45))
                        }
                        .padding(2)
                }
            }

            Spacer()

            Text("\(pool.currentSlots) / \(pool.maxSlots)")
                .font(ArcaneTypography.numericSmall)
                .foregroundStyle(pool.currentSlots > 0 ? theme.brassBrightHighlight : theme.mutedText)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(theme.inputSlotBackground)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

/// 【职责说明】：行囊负重状态刻度条组件，按轻便 / 负重 / 沉重超载 / 极限变色警示。
/// 【设计模式】：原子数据展示控件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ArcaneEncumbranceBar: View {
    @Environment(\.arcaneTheme) private var theme
    public let report: EncumbranceReport

    public init(report: EncumbranceReport) {
        self.report = report
    }

    private var barColor: Color {
        switch report.tier {
        case .light: return theme.emeraldSuccess
        case .encumbered: return theme.brassPrimary
        case .heavilyEncumbered: return theme.candleAccent
        case .overloaded: return theme.waxSealCrimson
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("行囊负重 · \(report.tier.displayName)")
                    .font(ArcaneTypography.microRune)
                    .foregroundStyle(barColor)
                Spacer()
                Text(String(format: "%.1f / %.0f 磅", report.carriedWeight, report.maxCarryCapacity))
                    .font(ArcaneTypography.numericSmall)
                    .foregroundStyle(theme.primaryText)
            }

            GeometryReader { geo in
                let clampedRatio = min(1.0, max(0.0, report.utilizationRatio))
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(theme.inputSlotBackground)
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(barColor)
                        .frame(width: geo.size.width * clampedRatio)
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .stroke(theme.brassBorderStroke.opacity(0.45), lineWidth: 0.9)
                }
            }
            .frame(height: 8)
        }
        .padding(10)
        .background(theme.cardSurface.opacity(0.65))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}
