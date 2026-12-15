//
//  CharacterBuilderWorkbenchView.swift
//  LoomTable
//
//  【职责说明】：组装 8 步角色构建工作台主容器（顶部栏、黄铜步进卷轴导航、按步内容路由及底部上/下一步与保存操作栏）。
//  【设计模式】：容器视图 + MVVM 协同。
//  【设计原则】：遵循单一职责原则 (SRP) 与非标星图羊皮纸设计规范。
//

import SwiftUI

/// 【职责说明】：角色卡构建工作台完整主视图。
/// 【设计模式】：MVVM Container View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CharacterBuilderWorkbenchView: View {
    @Environment(\.arcaneTheme) private var theme
    @State private var viewModel: CharacterBuilderViewModel
    private let container: AppContainer

    public init(
        container: AppContainer,
        editing character: Character? = nil,
        defaultCampaignId: UUID? = nil,
        defaultRuleset: RulesetKind? = nil
    ) {
        self.container = container
        self._viewModel = State(initialValue: CharacterBuilderViewModel(
            container: container,
            editing: character,
            defaultCampaignId: defaultCampaignId,
            defaultRuleset: defaultRuleset
        ))
    }

    public var body: some View {
        let strategy = viewModel.currentStrategy
        VStack(spacing: 0) {
            ArcaneTopBar(
                title: viewModel.isEditing ? "角色构建工坊 · 修订" : "角色构建工作台",
                subtitle: "\(strategy.title) · 第 \(viewModel.currentStep + 1)/8 步"
            ) {
                ArcaneButton("取消", variant: .ghostOutline, compact: true) {
                    container.router.dismissSheet()
                }
                .accessibilityIdentifier("characterEditor.cancelButton")
            }

            ArcaneStepStripBar(
                stepTitles: CharacterBuilderStep.allTitles,
                currentStep: $viewModel.currentStep
            )

            ScrollView(showsIndicators: false) {
                stepContent
                    .padding(ArcaneMetrics.spacingM)
                    .padding(.bottom, 16)
            }

            bottomActionFooter
        }
        .arcaneBackdrop(starSeed: 91, showStarMap: true)
    }

    @ViewBuilder
    private var stepContent: some View {
        switch CharacterBuilderStep(rawValue: viewModel.currentStep) ?? .identityAndArchetype {
        case .identityAndArchetype:
            BuilderIdentityAndArchetypeStepView(viewModel: viewModel)
        case .attributes:
            BuilderAttributesStepView(viewModel: viewModel)
        case .skillsAndSaves:
            BuilderSkillsAndSavesStepView(viewModel: viewModel)
        case .feats:
            BuilderFeatsStepView(viewModel: viewModel)
        case .equipment:
            BuilderEquipmentStepView(viewModel: viewModel)
        case .spellbook:
            BuilderSpellsStepView(viewModel: viewModel)
        case .heraldryAndBio:
            BuilderHeraldryAndBioStepView(viewModel: viewModel)
        case .reviewAndCommit:
            BuilderReviewStepView(viewModel: viewModel)
        }
    }

    private var bottomActionFooter: some View {
        VStack(spacing: 0) {
            ArcaneDivider()
            HStack(spacing: 10) {
                if viewModel.currentStep > 0 {
                    ArcaneButton("上一步", systemImage: "chevron.left", variant: .parchmentSecondary, compact: true) {
                        withAnimation(ArcaneMetrics.mechanicalSpring) {
                            viewModel.currentStep = max(0, viewModel.currentStep - 1)
                        }
                    }
                    .accessibilityIdentifier("characterBuilder.prevStepButton")
                }

                if viewModel.currentStep < CharacterBuilderStep.allCases.count - 1 {
                    ArcaneButton("下一步", systemImage: "chevron.right", variant: .parchmentSecondary, compact: true) {
                        withAnimation(ArcaneMetrics.mechanicalSpring) {
                            viewModel.currentStep = min(CharacterBuilderStep.allCases.count - 1, viewModel.currentStep + 1)
                        }
                    }
                    .accessibilityIdentifier("characterBuilder.nextStepButton")
                }

                ArcaneButton(
                    viewModel.isEditing ? "保存角色修订" : "登记入档",
                    systemImage: "checkmark.seal.fill",
                    variant: .brassPrimary,
                    fullWidth: true
                ) {
                    viewModel.save()
                }
                .accessibilityIdentifier("characterEditor.saveButton")
            }
            .padding(.horizontal, ArcaneMetrics.spacingM)
            .padding(.vertical, 10)
        }
        .background(theme.navigationBarBackground.opacity(0.95))
    }
}
