//
//  AtlasGlobalSearchView.swift
//  LoomTable
//
//  【职责说明】：呈现跨五类 Wiki 条目 + 团务日志 + 战斗遭遇 + 编年史的全站检索台、分面筛选条与最近访问快捷卡片。
//  【设计模式】：MVVM View。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸非标美学。
//

import SwiftUI

/// 【职责说明】：全站检索与最近访问视图。
/// 【设计模式】：MVVM View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct AtlasGlobalSearchView: View {
    @Environment(\.arcaneTheme) private var theme
    @State private var viewModel: AtlasGlobalSearchViewModel
    private let container: AppContainer

    public init(initialCampaignId: UUID? = nil, container: AppContainer) {
        self.container = container
        self._viewModel = State(initialValue: AtlasGlobalSearchViewModel(initialCampaignId: initialCampaignId, container: container))
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(
                title: "全站档案检索",
                subtitle: "GLOBAL ATLAS SEARCH",
                onBack: { container.router.popCampaignPath() }
            ) {
                ArcaneButton("重置", variant: .ghostOutline, compact: true) {
                    viewModel.resetFilters()
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    searchInputAndFacetsCard
                    if viewModel.query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !viewModel.recentVisits.isEmpty {
                        recentVisitsCard
                    }
                    resultsSection
                }
                .padding(.horizontal, ArcaneMetrics.spacingM)
                .padding(.top, ArcaneMetrics.spacingM)
                .padding(.bottom, 120)
            }
        }
        .navigationBarBackButtonHidden(true)
        .arcaneBackdrop(starSeed: 863, showStarMap: true)
    }

    private var searchInputAndFacetsCard: some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneTextField(
                    label: "",
                    placeholder: "搜索人物、地点、任务、物品、派系、团务战报...",
                    text: $viewModel.query,
                    systemImage: "magnifyingglass",
                    inputIdentifier: "globalSearch.queryField"
                )

                Text("分面过滤 · 实体类别")
                    .font(ArcaneTypography.microRune)
                    .foregroundStyle(theme.mutedText)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(AtlasSearchResultKind.allCases) { kind in
                            ArcaneChipTag(kind.displayName, isSelected: viewModel.allowedKinds.contains(kind)) {
                                viewModel.toggleKind(kind)
                            }
                        }
                    }
                }

                if viewModel.campaigns.count > 1 {
                    Text("分面过滤 · 所属战役")
                        .font(ArcaneTypography.microRune)
                        .foregroundStyle(theme.mutedText)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ArcaneChipTag("全部战役", isSelected: viewModel.selectedCampaignId == nil) {
                                viewModel.selectedCampaignId = nil
                            }
                            ForEach(viewModel.campaigns) { camp in
                                ArcaneChipTag(camp.title, isSelected: viewModel.selectedCampaignId == camp.id) {
                                    viewModel.selectedCampaignId = camp.id
                                }
                            }
                        }
                    }
                }

                HStack(spacing: 8) {
                    ArcaneTextField(label: "", placeholder: "状态关键词（如：失踪/进行中/已鉴定）", text: $viewModel.statusKeyword)
                    ArcaneChipTag(
                        viewModel.includeGMSecrets ? "含 GM 密注" : "仅公开",
                        systemImage: viewModel.includeGMSecrets ? "lock.open" : "lock",
                        isSelected: viewModel.includeGMSecrets
                    ) {
                        viewModel.includeGMSecrets.toggle()
                    }
                }

                if !viewModel.allAvailableTags.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(viewModel.allAvailableTags.prefix(15), id: \.self) { tag in
                                ArcaneChipTag("#\(tag)", isSelected: viewModel.selectedTags.contains(tag)) {
                                    viewModel.toggleTag(tag)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private var recentVisitsCard: some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                ArcaneSectionHeader("最近访问卷宗") {
                    Button {
                        viewModel.clearRecentVisits()
                    } label: {
                        Text("清空")
                            .font(ArcaneTypography.microRune)
                            .foregroundStyle(theme.mutedText)
                    }
                    .buttonStyle(.plain)
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(viewModel.recentVisits) { visit in
                            Button {
                                viewModel.openRecentVisit(visit)
                            } label: {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(visit.kind.shortLabel)
                                        .font(ArcaneTypography.microRune)
                                        .foregroundStyle(Color(hex: visit.kind.accentHex))
                                    Text(visit.title)
                                        .font(ArcaneTypography.captionNote.weight(.semibold))
                                        .foregroundStyle(theme.primaryText)
                                        .lineLimit(1)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(theme.inputSlotBackground)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(Color(hex: visit.kind.accentHex).opacity(0.45), lineWidth: 0.9)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var resultsSection: some View {
        let hits = viewModel.searchHits
        ArcaneSectionHeader("检索结果", subtitle: "共命中 \(hits.count) 份卷宗（按相关性排序）")
        if hits.isEmpty {
            ArcaneEmptyState(
                title: "未觅得匹配档案",
                message: "可尝试更换关键字或放宽分面筛选条件。",
                dieKind: .d8,
                primaryActionTitle: "重置筛选",
                primaryAction: { viewModel.resetFilters() }
            )
        } else {
            LazyVStack(spacing: 10) {
                ForEach(hits) { hit in
                    Button {
                        viewModel.openHit(hit)
                    } label: {
                        ArcaneCard(padding: 12) {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack(spacing: 8) {
                                    ArcaneSigilCanvas(emblem: hit.kind.emblem, accentColor: Color(hex: hit.kind.wikiKind?.accentHex ?? "#C89B54"))
                                        .frame(width: 28, height: 28)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(hit.title)
                                            .font(ArcaneTypography.cardTitle)
                                            .foregroundStyle(theme.primaryText)
                                        Text("\(hit.kind.displayName) · 《\(hit.campaignTitle)》 · \(hit.statusLabel)")
                                            .font(ArcaneTypography.microRune)
                                            .foregroundStyle(theme.secondaryText)
                                    }
                                    Spacer()
                                    ArcaneChipTag(hit.matchedFieldLabel, tintColor: theme.brassPrimary)
                                }
                                if !hit.snippet.isEmpty {
                                    Text(hit.snippet)
                                        .font(ArcaneTypography.captionNote)
                                        .foregroundStyle(theme.secondaryText)
                                        .lineLimit(2)
                                }
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("globalSearch.hit.\(hit.title)")
                }
            }
        }
    }
}
