//
//  CampaignListView.swift
//  LoomTable
//
//  【职责说明】：渲染「战役台」主视图，提供检索过滤、排序切换、非标战役星图卡及示例装载入口。
//  【设计模式】：纯粹渲染视图 (Pure View)。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import SwiftUI

/// 【职责说明】：战役列表页视图。
/// 【设计模式】：MVVM View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CampaignListView: View {
    @Environment(\.arcaneTheme) private var theme
    @State private var viewModel: CampaignListViewModel
    private let container: AppContainer

    public init(container: AppContainer) {
        self.container = container
        self._viewModel = State(initialValue: CampaignListViewModel(container: container))
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(title: "战役台", subtitle: "CAMPAIGN ATLAS · 星图编年") {
                HStack(spacing: 8) {
                    Button {
                        container.sensoryDispatcher.dispatch(.brassLatch)
                        container.router.pushGlobalSearch()
                    } label: {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(theme.brassBrightHighlight)
                            .frame(width: 34, height: 34)
                            .background(theme.cardSurface)
                            .clipShape(Circle())
                            .overlay {
                                Circle().stroke(theme.brassBorderStroke.opacity(0.6), lineWidth: 1)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("campaigns.globalSearchButton")

                    if !viewModel.hasSampleLoaded {
                        ArcaneButton("示例", systemImage: "sparkles", variant: .parchmentSecondary, compact: true) {
                            viewModel.loadSampleCampaign()
                        }
                        .accessibilityIdentifier("campaigns.loadSampleTopButton")
                    }

                    ArcaneButton("新建战役", systemImage: "plus", variant: .brassPrimary, compact: true) {
                        viewModel.openCreateCampaign()
                    }
                    .accessibilityIdentifier("campaigns.createButton")
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    filterAndSortBar

                    if viewModel.campaigns.isEmpty {
                        ArcaneEmptyState(
                            title: "案头尚无战役星图",
                            message: "从空白羊皮纸起草一场全新冒险，或一键装载内置原创示范战役《雾港星钟 · 潮汐密约》即刻体验开团。",
                            dieKind: .d20,
                            primaryActionTitle: "铸造首场战役",
                            primaryActionIdentifier: "campaigns.emptyCreateButton",
                            primaryAction: { viewModel.openCreateCampaign() },
                            secondaryActionTitle: "装载原创示例战役",
                            secondaryActionIdentifier: "campaigns.emptyLoadSampleButton",
                            secondaryAction: { viewModel.loadSampleCampaign() }
                        )
                    } else if viewModel.filteredCampaigns.isEmpty {
                        ArcaneEmptyState(
                            title: "未觅得匹配战役",
                            message: "尝试调整检索关键词或清空阶段筛选条件。",
                            dieKind: .d12,
                            primaryActionTitle: "重置筛选",
                            primaryAction: {
                                viewModel.searchQuery = ""
                                viewModel.selectedPhaseFilter = nil
                            }
                        )
                    } else {
                        LazyVStack(spacing: ArcaneMetrics.spacingM) {
                            ForEach(viewModel.filteredCampaigns) { campaign in
                                campaignCard(for: campaign)
                            }
                        }
                    }
                }
                .padding(.horizontal, ArcaneMetrics.spacingM)
                .padding(.top, ArcaneMetrics.spacingM)
                .padding(.bottom, 120)
            }
        }
    }

    private var filterAndSortBar: some View {
        VStack(spacing: 10) {
            ArcaneTextField(
                label: "",
                placeholder: "检索战役名、纪元或标签...",
                text: $viewModel.searchQuery,
                systemImage: "magnifyingglass",
                inputIdentifier: "campaigns.searchField"
            )

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ArcaneChipTag(
                        "全部",
                        isSelected: viewModel.selectedPhaseFilter == nil
                    ) {
                        viewModel.selectedPhaseFilter = nil
                    }

                    ForEach(CampaignPhase.allCases) { phase in
                        ArcaneChipTag(
                            phase.displayName,
                            isSelected: viewModel.selectedPhaseFilter == phase
                        ) {
                            viewModel.selectedPhaseFilter = (viewModel.selectedPhaseFilter == phase) ? nil : phase
                        }
                    }

                    Spacer(minLength: 12)

                    ForEach(CampaignSortOption.allCases) { option in
                        ArcaneChipTag(
                            option.displayName,
                            systemImage: "arrow.up.arrow.down",
                            tintColor: theme.candleAccent,
                            isSelected: viewModel.sortOption == option
                        ) {
                            viewModel.sortOption = option
                        }
                    }
                }
            }
        }
    }

    private func campaignCard(for campaign: Campaign) -> some View {
        let accent = Color(hex: campaign.accentHex)
        let metrics = viewModel.metricsByCampaign[campaign.id] ?? CampaignMetricsSnapshot(campaignId: campaign.id)
        let phaseState = CampaignLifecycleStateFactory.state(for: campaign.phase)

        return Button {
            viewModel.openCampaignDetail(campaign)
        } label: {
            ArcaneCard(
                accentColor: accent,
                showContourBackdrop: true,
                contourSeed: UInt64(abs(campaign.id.hashValue % 997) + 1),
                showCandleGlow: campaign.phase == .active
            ) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .top, spacing: 12) {
                        ArcaneSigilCanvas(emblem: campaign.emblem, accentColor: accent)
                            .frame(width: 48, height: 48)

                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 6) {
                                Text(campaign.title)
                                    .font(ArcaneTypography.cardTitle)
                                    .foregroundStyle(theme.primaryText)
                                    .lineLimit(1)

                                if campaign.isSample {
                                    ArcaneChipTag("示例", tintColor: theme.candleAccent)
                                }
                            }

                            if !campaign.subtitle.isEmpty {
                                Text(campaign.subtitle)
                                    .font(ArcaneTypography.captionNote)
                                    .foregroundStyle(theme.secondaryText)
                                    .lineLimit(2)
                            }
                        }

                        Spacer()

                        Menu {
                            Button {
                                container.router.presentSheet(.editCampaign(campaign))
                            } label: {
                                Label("编辑战役", systemImage: "pencil")
                            }
                            Button(role: .destructive) {
                                viewModel.requestDelete(campaign)
                            } label: {
                                Label("删除战役", systemImage: "trash")
                            }
                        } label: {
                            Image(systemName: "ellipsis")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(theme.brassBrightHighlight)
                                .frame(width: 32, height: 32)
                                .background(theme.inputSlotBackground)
                                .clipShape(Circle())
                        }
                        .accessibilityIdentifier("campaignCard.menu.\(campaign.title)")
                    }

                    HStack(spacing: 8) {
                        ArcaneChipTag(campaign.resolvedRulesetLabel, tintColor: theme.brassPrimary)
                        ArcaneChipTag(campaign.userRole.shortTitle, tintColor: theme.astralIndigo)
                        ArcaneChipTag(phaseState.badgeTitle, tintColor: phaseColor(campaign.phase))
                    }

                    ArcaneDivider()

                    HStack(spacing: 12) {
                        metricPill(label: "团务", value: "\(metrics.sessionCount)", icon: "scroll")
                        metricPill(label: "角色", value: "\(metrics.characterCount)", icon: "person.2")
                        metricPill(label: "设定", value: "\(metrics.worldbuildingTotal)", icon: "map")
                        Spacer()
                        Text(campaign.currentInGameDate.isEmpty ? campaign.worldEra : campaign.currentInGameDate)
                            .font(ArcaneTypography.microRune)
                            .foregroundStyle(theme.mutedText)
                            .lineLimit(1)
                    }
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("campaignCard.\(campaign.title)")
    }

    private func metricPill(label: String, value: String, icon: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 11))
                .foregroundStyle(theme.brassPrimary)
            Text("\(label) \(value)")
                .font(ArcaneTypography.numericSmall)
                .foregroundStyle(theme.primaryText)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(theme.inputSlotBackground)
        .clipShape(Capsule())
    }

    private func phaseColor(_ phase: CampaignPhase) -> Color {
        switch phase {
        case .drafting: return theme.candleAccent
        case .active: return theme.emeraldSuccess
        case .hiatus: return theme.brassPrimary
        case .concluded: return theme.astralIndigo
        case .archived: return theme.mutedText
        }
    }
}
