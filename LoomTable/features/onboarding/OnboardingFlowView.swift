//
//  OnboardingFlowView.swift
//  LoomTable
//
//  【职责说明】：渲染沉浸式「星图羊皮纸」4 幕品牌引导故事流，展示动态旋转星盘、规则流派卡牌与开局设置。
//  【设计模式】：纯粹渲染视图 (Pure View)，状态流转由 `OnboardingViewModel` 托管。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import SwiftUI

/// 【职责说明】：沉浸式 Onboarding 主视图。
/// 【设计模式】：MVVM View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct OnboardingFlowView: View {
    @Environment(\.arcaneTheme) private var theme
    @State private var viewModel: OnboardingViewModel

    public init(container: AppContainer) {
        self._viewModel = State(initialValue: OnboardingViewModel(container: container))
    }

    public var body: some View {
        ZStack {
            VStack(spacing: 0) {
                topBar
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 22) {
                        astrolabeStage
                        narrativeCard
                        stepInteractiveStage
                    }
                    .padding(.horizontal, ArcaneMetrics.spacingL)
                    .padding(.top, 12)
                    .padding(.bottom, 28)
                }
                bottomControls
            }
        }
        .arcaneBackdrop(starSeed: 88, showStarMap: true)
    }

    private var topBar: some View {
        HStack {
            HStack(spacing: 8) {
                PolyhedralDiceCanvas(dieKind: .d20, faceLabel: "织")
                    .frame(width: 28, height: 28)
                Text("织局 · LoomTable")
                    .font(ArcaneTypography.sectionHeader)
                    .foregroundStyle(theme.brassBrightHighlight)
            }

            Spacer()

            Button("跳过序章") {
                viewModel.skipToEnterDesk()
            }
            .font(ArcaneTypography.captionNote.weight(.semibold))
            .foregroundStyle(theme.secondaryText)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(theme.cardSurface.opacity(0.75))
            .clipShape(Capsule())
            .overlay {
                Capsule().stroke(theme.brassBorderStroke.opacity(0.45), lineWidth: 1)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("onboarding.skipButton")
        }
        .padding(.horizontal, ArcaneMetrics.spacingL)
        .padding(.vertical, 10)
    }

    private var astrolabeStage: some View {
        ZStack {
            AstrolabeCompassCanvas(rotationDegrees: viewModel.currentState.astrolabeRotationDegrees)
                .frame(width: 190, height: 190)
                .animation(ArcaneMetrics.mechanicalSpring, value: viewModel.currentState.astrolabeRotationDegrees)

            ZStack {
                Circle()
                    .fill(theme.cardSurface)
                    .frame(width: 78, height: 78)
                    .overlay {
                        Circle().stroke(theme.brassBrightHighlight, lineWidth: 1.5)
                    }
                PolyhedralDiceCanvas(
                    dieKind: viewModel.currentState.dieHighlight,
                    faceLabel: viewModel.currentState.dieHighlight.label
                )
                .frame(width: 54, height: 54)
            }
        }
        .padding(.top, 6)
    }

    private var narrativeCard: some View {
        ArcaneCard(showContourBackdrop: true, contourSeed: UInt64(viewModel.currentState.step.rawValue + 11), showCandleGlow: true) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneChipTag(viewModel.currentState.chapterTag, systemImage: "sparkles", isSelected: false)

                Text(viewModel.currentState.headline)
                    .font(ArcaneTypography.displayHero)
                    .foregroundStyle(theme.primaryText)
                    .fixedSize(horizontal: false, vertical: true)

                Text(viewModel.currentState.narrativeBody)
                    .font(ArcaneTypography.bodyNarrative)
                    .foregroundStyle(theme.secondaryText)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    @ViewBuilder
    private var stepInteractiveStage: some View {
        switch viewModel.currentState.step {
        case .astralAwakening:
            ArcaneCard(padding: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("案头四件套")
                        .font(ArcaneTypography.captionNote.weight(.bold))
                        .foregroundStyle(theme.brassPrimary)
                    HStack(spacing: 10) {
                        pillarBadge(title: "战役台", sub: "多规则编年", emblem: .astrolabe)
                        pillarBadge(title: "角色阁", sub: "实时生命值", emblem: .ravenQuill)
                        pillarBadge(title: "团务录", sub: "火漆密注", emblem: .ancientScroll)
                    }
                }
            }

        case .universalRulesets:
            ArcaneCard(padding: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("预置规则引擎流派")
                        .font(ArcaneTypography.captionNote.weight(.bold))
                        .foregroundStyle(theme.brassPrimary)
                    ForEach(RulesetKind.allCases) { kind in
                        HStack(alignment: .top, spacing: 10) {
                            ArcaneChipTag(kind.shortBadge, tintColor: theme.brassBrightHighlight)
                            Text(kind.summaryDescription)
                                .font(ArcaneTypography.captionNote)
                                .foregroundStyle(theme.secondaryText)
                        }
                    }
                }
            }

        case .chooseTableSeat:
            ArcaneCard(padding: 14) {
                VStack(alignment: .leading, spacing: 14) {
                    Text("我在桌台上的默认席位")
                        .font(ArcaneTypography.captionNote.weight(.bold))
                        .foregroundStyle(theme.brassPrimary)
                    ArcaneSegmentedControl(
                        options: TableRole.allCases,
                        selection: $viewModel.selectedRole
                    ) { $0.displayName }

                    Text("偏好的默认规则流派")
                        .font(ArcaneTypography.captionNote.weight(.bold))
                        .foregroundStyle(theme.brassPrimary)
                    VStack(spacing: 8) {
                        ForEach(RulesetKind.allCases) { kind in
                            let selected = viewModel.selectedRuleset == kind
                            Button {
                                viewModel.selectedRuleset = kind
                            } label: {
                                HStack {
                                    Text(kind.displayName)
                                        .font(ArcaneTypography.bodyNarrative.weight(selected ? .semibold : .regular))
                                        .foregroundStyle(theme.primaryText)
                                    Spacer()
                                    if selected {
                                        Image(systemName: "checkmark.seal.fill")
                                            .foregroundStyle(theme.brassBrightHighlight)
                                    }
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 9)
                                .background(selected ? theme.brassPrimary.opacity(0.18) : theme.inputSlotBackground)
                                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .stroke(selected ? theme.brassBrightHighlight : theme.brassBorderStroke.opacity(0.35), lineWidth: 1)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

        case .igniteChronicle:
            ArcaneCard(padding: 14) {
                VStack(alignment: .leading, spacing: 12) {
                    ArcaneToggleRow(
                        title: "随开局装载原创示范战役",
                        subtitle: "包含《雾港星钟 · 潮汐密约》、3 位冒险者与 2 篇开团日志，亦可随时撤销或一键再装",
                        systemImage: "sparkles.rectangle.stack",
                        isOn: $viewModel.shouldLoadSampleCampaign
                    )
                    .accessibilityIdentifier("onboarding.loadSampleToggle")
                }
            }
        }
    }

    private func pillarBadge(title: String, sub: String, emblem: ArcaneEmblem) -> some View {
        VStack(spacing: 6) {
            ArcaneSigilCanvas(emblem: emblem)
                .frame(width: 34, height: 34)
            Text(title)
                .font(ArcaneTypography.captionNote.weight(.bold))
                .foregroundStyle(theme.primaryText)
            Text(sub)
                .font(ArcaneTypography.microRune)
                .foregroundStyle(theme.mutedText)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(theme.inputSlotBackground)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(theme.brassBorderStroke.opacity(0.3), lineWidth: 1)
        }
    }

    private var bottomControls: some View {
        VStack(spacing: 12) {
            // 星轨进度指示器
            HStack(spacing: 8) {
                ForEach(OnboardingStep.allCases) { step in
                    let active = step == viewModel.currentState.step
                    Button {
                        viewModel.jumpTo(step: step)
                    } label: {
                        Capsule()
                            .fill(active ? theme.brassBrightHighlight : theme.brassPrimary.opacity(0.28))
                            .frame(width: active ? 28 : 10, height: 6)
                            .animation(ArcaneMetrics.mechanicalSpring, value: viewModel.currentState.step)
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack(spacing: 12) {
                if viewModel.canGoBack {
                    ArcaneButton("上一幕", systemImage: "chevron.left", variant: .parchmentSecondary) {
                        viewModel.goBack()
                    }
                    .accessibilityIdentifier("onboarding.backButton")
                }

                if viewModel.currentState.isFinalStep {
                    ArcaneButton(
                        viewModel.currentState.primaryCTA,
                        systemImage: "flame.fill",
                        variant: .brassPrimary,
                        fullWidth: true
                    ) {
                        viewModel.advance()
                    }
                    .accessibilityIdentifier("onboarding.completeButton")
                } else {
                    ArcaneButton(
                        viewModel.currentState.primaryCTA,
                        systemImage: "arrow.right",
                        variant: .brassPrimary,
                        fullWidth: true
                    ) {
                        viewModel.advance()
                    }
                    .accessibilityIdentifier("onboarding.nextButton")
                }
            }
            .padding(.horizontal, ArcaneMetrics.spacingL)
        }
        .padding(.vertical, 12)
        .background(theme.navigationBarBackground.opacity(0.9))
    }
}
