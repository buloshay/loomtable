//
//  WikiHubView.swift
//  LoomTable
//
//  【职责说明】：呈现战役设定集 Wiki 主中枢界面，集成五类条目的检索/筛选/创建、星图/编年史/备团快捷入口及雾港扩容包装载。
//  【设计模式】：MVVM View。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸非标美学。
//

import SwiftUI

/// 【职责说明】：战役设定集 Wiki 总控台视图。
/// 【设计模式】：MVVM View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WikiHubView: View {
    @Environment(\.arcaneTheme) private var theme
    @State private var viewModel: WikiHubViewModel
    private let container: AppContainer

    public init(campaignId: UUID, initialTab: WikiEntityKind = .npc, container: AppContainer) {
        self.container = container
        self._viewModel = State(initialValue: WikiHubViewModel(campaignId: campaignId, initialTab: initialTab, container: container))
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(
                title: "设定集 Wiki",
                subtitle: viewModel.campaign?.title ?? "CAMPAIGN WIKI",
                onBack: { container.router.popCampaignPath() }
            ) {
                HStack(spacing: 8) {
                    Button {
                        container.sensoryDispatcher.dispatch(.brassLatch)
                        container.router.pushGlobalSearch(campaignId: viewModel.campaignId)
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
                    .accessibilityIdentifier("wikiHub.searchButton")

                    ArcaneButton("新建", systemImage: "plus", variant: .brassPrimary, compact: true) {
                        viewModel.openCreateForSelectedKind()
                    }
                    .accessibilityIdentifier("wikiHub.createButton")
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    quickToolsRibbon
                    if viewModel.canLoadLoreExpansionPack {
                        loreExpansionBanner
                    }
                    categorySegmentBar
                    searchAndTagFilterBar
                    selectedEntityListSection
                }
                .padding(.horizontal, ArcaneMetrics.spacingM)
                .padding(.top, ArcaneMetrics.spacingM)
                .padding(.bottom, 120)
            }
        }
        .navigationBarBackButtonHidden(true)
        .arcaneBackdrop(starSeed: 404, showStarMap: true)
    }

    // MARK: - 1. 星图 / 编年史 / GM 备团 快捷工具带

    private var quickToolsRibbon: some View {
        HStack(spacing: 8) {
            quickToolTile(
                title: "星图关系网",
                subtitle: "\(viewModel.allEntityRefs.count) 节点",
                emblem: .astrolabe,
                accent: theme.brassBrightHighlight,
                id: "wikiHub.openConstellationButton"
            ) {
                container.sensoryDispatcher.dispatch(.brassLatch)
                container.router.pushConstellation(campaignId: viewModel.campaignId)
            }

            quickToolTile(
                title: "编年史时间线",
                subtitle: "\(viewModel.chronicleEvents.count) 记事",
                emblem: .hourglass,
                accent: theme.emeraldSuccess,
                id: "wikiHub.openChronicleButton"
            ) {
                container.sensoryDispatcher.dispatch(.brassLatch)
                container.router.pushChronicle(campaignId: viewModel.campaignId)
            }

            quickToolTile(
                title: "GM 备团工坊",
                subtitle: "钩子与清单",
                emblem: .ravenQuill,
                accent: theme.candleAccent,
                id: "wikiHub.openGMPrepButton"
            ) {
                container.sensoryDispatcher.dispatch(.brassLatch)
                container.router.pushGMPrep(campaignId: viewModel.campaignId)
            }
        }
    }

    private func quickToolTile(
        title: String,
        subtitle: String,
        emblem: ArcaneEmblem,
        accent: Color,
        id: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                ArcaneSigilCanvas(emblem: emblem, accentColor: accent)
                    .frame(width: 30, height: 30)
                Text(title)
                    .font(ArcaneTypography.captionNote.weight(.semibold))
                    .foregroundStyle(theme.primaryText)
                    .lineLimit(1)
                Text(subtitle)
                    .font(ArcaneTypography.microRune)
                    .foregroundStyle(theme.secondaryText)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .padding(.horizontal, 6)
            .background(theme.cardSurface)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(accent.opacity(0.45), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    // MARK: - 2. 原创设定集深度扩容提示条

    private var loreExpansionBanner: some View {
        ArcaneCard(accentColor: theme.candleAccent, showCandleGlow: true, padding: 14) {
            HStack(spacing: 12) {
                ArcaneSigilCanvas(emblem: .starClock, accentColor: theme.candleAccent)
                    .frame(width: 42, height: 42)
                VStack(alignment: .leading, spacing: 3) {
                    Text("《雾港星钟》深度设定集扩容包可用")
                        .font(ArcaneTypography.cardTitle)
                        .foregroundStyle(theme.primaryText)
                    Text("一键装载 8 NPC · 6 地点 · 4 任务 · 6 遗物 · 4 派系与 4 条编年事件（100% 原创且可撤销）。")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.secondaryText)
                }
                Spacer()
                ArcaneButton("装载", variant: .brassPrimary, compact: true) {
                    viewModel.loadLoreExpansionPack()
                }
                .accessibilityIdentifier("wikiHub.loadExpansionButton")
            }
        }
    }

    // MARK: - 3. 五类设定集分栏选择器

    private var categorySegmentBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(WikiEntityKind.allCases) { kind in
                    let count = viewModel.count(for: kind)
                    let isSelected = viewModel.selectedKind == kind
                    Button {
                        container.sensoryDispatcher.dispatch(.brassLatch)
                        viewModel.selectedKind = kind
                        viewModel.selectedTag = nil
                        viewModel.showOnlySecretsOrHidden = false
                    } label: {
                        HStack(spacing: 6) {
                            Text(kind.shortLabel)
                                .font(ArcaneTypography.captionNote.weight(.semibold))
                            Text("\(count)")
                                .font(ArcaneTypography.numericSmall)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(isSelected ? theme.textOnBrassButton.opacity(0.2) : theme.inputSlotBackground)
                                .clipShape(Capsule())
                        }
                        .foregroundStyle(isSelected ? theme.textOnBrassButton : theme.primaryText)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(isSelected ? theme.brassPrimary : theme.cardSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(isSelected ? theme.brassBrightHighlight : theme.brassBorderStroke.opacity(0.4), lineWidth: 1)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("wikiHub.tab.\(kind.rawValue)")
                }
            }
        }
    }

    // MARK: - 4. 搜索与标签筛选

    private var searchAndTagFilterBar: some View {
        VStack(spacing: 8) {
            ArcaneTextField(
                label: "",
                placeholder: "筛选当前分类下的名称、头衔或标签...",
                text: $viewModel.searchQuery,
                systemImage: "magnifyingglass"
            )

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ArcaneChipTag("全部", isSelected: viewModel.selectedTag == nil && !viewModel.showOnlySecretsOrHidden) {
                        viewModel.selectedTag = nil
                        viewModel.showOnlySecretsOrHidden = false
                    }

                    if viewModel.selectedKind == .quest {
                        ArcaneChipTag("仅看进行中", isSelected: viewModel.showOnlySecretsOrHidden) {
                            viewModel.showOnlySecretsOrHidden.toggle()
                        }
                    } else if viewModel.selectedKind == .npc {
                        ArcaneChipTag("仅看未揭露", isSelected: viewModel.showOnlySecretsOrHidden) {
                            viewModel.showOnlySecretsOrHidden.toggle()
                        }
                    } else if viewModel.selectedKind == .location {
                        ArcaneChipTag("仅看未探索", isSelected: viewModel.showOnlySecretsOrHidden) {
                            viewModel.showOnlySecretsOrHidden.toggle()
                        }
                    } else if viewModel.selectedKind == .item {
                        ArcaneChipTag("仅看未鉴定", isSelected: viewModel.showOnlySecretsOrHidden) {
                            viewModel.showOnlySecretsOrHidden.toggle()
                        }
                    }

                    ForEach(viewModel.availableTagsInSelectedKind, id: \.self) { tag in
                        ArcaneChipTag("#\(tag)", isSelected: viewModel.selectedTag == tag) {
                            viewModel.selectedTag = (viewModel.selectedTag == tag) ? nil : tag
                        }
                    }
                }
            }
        }
    }

    // MARK: - 5. 五类条目内容区

    @ViewBuilder
    private var selectedEntityListSection: some View {
        switch viewModel.selectedKind {
        case .npc:
            npcListSection
        case .location:
            locationListSection
        case .quest:
            questListSection
        case .item:
            itemListSection
        case .faction:
            factionListSection
        }
    }

    @ViewBuilder
    private var npcListSection: some View {
        let list = viewModel.filteredNPCs
        if list.isEmpty {
            emptySectionView(kind: .npc)
        } else {
            LazyVStack(spacing: 10) {
                ForEach(list) { npc in
                    Button {
                        viewModel.openEntry(kind: .npc, id: npc.id)
                    } label: {
                        ArcaneListRow(
                            emblem: npc.emblem,
                            accentColor: Color(hex: WikiEntityKind.npc.accentHex),
                            title: npc.name,
                            subtitle: "\(npc.titleOrRole.isEmpty ? npc.speciesOrOrigin : npc.titleOrRole) · \(npc.vitalStatus.displayName)"
                        ) {
                            VStack(alignment: .trailing, spacing: 4) {
                                ArcaneChipTag(npc.disposition.displayName)
                                let edgeCount = viewModel.linkIndex.outgoing(for: npc.id).count + viewModel.linkIndex.incoming(for: npc.id).count
                                if edgeCount > 0 {
                                    Text("\(edgeCount) 关联")
                                        .font(ArcaneTypography.microRune)
                                        .foregroundStyle(theme.mutedText)
                                }
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("wikiHub.npcRow.\(npc.name)")
                }
            }
        }
    }

    @ViewBuilder
    private var locationListSection: some View {
        let list = viewModel.filteredLocations
        if list.isEmpty {
            emptySectionView(kind: .location)
        } else {
            LazyVStack(spacing: 10) {
                ForEach(list) { loc in
                    Button {
                        viewModel.openEntry(kind: .location, id: loc.id)
                    } label: {
                        ArcaneListRow(
                            emblem: loc.emblem,
                            accentColor: Color(hex: WikiEntityKind.location.accentHex),
                            title: loc.name,
                            subtitle: "\(loc.wikiProfile.category.displayName) · \(loc.scale.displayName)\(loc.parentLocationId != nil ? " · 子区域" : "")"
                        ) {
                            VStack(alignment: .trailing, spacing: 4) {
                                ArcaneChipTag("险度 \(loc.hazardRating)", tintColor: loc.hazardRating >= 6 ? theme.waxSealCrimson : theme.emeraldSuccess)
                                Text(loc.isExplored ? "已踏足" : "未探索")
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(theme.mutedText)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("wikiHub.locationRow.\(loc.name)")
                }
            }
        }
    }

    @ViewBuilder
    private var questListSection: some View {
        let list = viewModel.filteredQuests
        if list.isEmpty {
            emptySectionView(kind: .quest)
        } else {
            LazyVStack(spacing: 10) {
                ForEach(list) { quest in
                    let state = QuestLifecycleStateFactory.state(for: quest.status)
                    Button {
                        viewModel.openEntry(kind: .quest, id: quest.id)
                    } label: {
                        ArcaneListRow(
                            emblem: .ancientScroll,
                            accentColor: Color(hex: state.accentHex),
                            title: quest.title,
                            subtitle: "\(quest.category.displayName) · \(quest.priority.displayName) · 进度 \(Int(quest.completionProgress * 100))%"
                        ) {
                            ArcaneChipTag(state.badgeTitle, tintColor: Color(hex: state.accentHex))
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("wikiHub.questRow.\(quest.title)")
                }
            }
        }
    }

    @ViewBuilder
    private var itemListSection: some View {
        let list = viewModel.filteredItems
        if list.isEmpty {
            emptySectionView(kind: .item)
        } else {
            LazyVStack(spacing: 10) {
                ForEach(list) { item in
                    Button {
                        viewModel.openEntry(kind: .item, id: item.id)
                    } label: {
                        ArcaneListRow(
                            emblem: .arcaneKey,
                            accentColor: Color(hex: WikiEntityKind.item.accentHex),
                            title: item.name,
                            subtitle: "\(item.rarity.displayName) · \(item.category.displayName)\(item.wikiProfile.holderLabel.isEmpty ? "" : " · 持有：\(item.wikiProfile.holderLabel)")"
                        ) {
                            VStack(alignment: .trailing, spacing: 4) {
                                ArcaneChipTag(item.isIdentified ? "已鉴定" : "未鉴定", tintColor: item.isIdentified ? theme.emeraldSuccess : theme.candleAccent)
                                if item.chargesMax > 0 {
                                    Text("充能 \(item.chargesCurrent)/\(item.chargesMax)")
                                        .font(ArcaneTypography.microRune)
                                        .foregroundStyle(theme.brassPrimary)
                                }
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("wikiHub.itemRow.\(item.name)")
                }
            }
        }
    }

    @ViewBuilder
    private var factionListSection: some View {
        let list = viewModel.filteredFactions
        if list.isEmpty {
            emptySectionView(kind: .faction)
        } else {
            LazyVStack(spacing: 10) {
                ForEach(list) { faction in
                    Button {
                        viewModel.openEntry(kind: .faction, id: faction.id)
                    } label: {
                        ArcaneListRow(
                            emblem: faction.emblem,
                            accentColor: Color(hex: WikiEntityKind.faction.accentHex),
                            title: faction.name,
                            subtitle: "影响力 \(faction.influenceTier) 阶 · \(faction.motto)"
                        ) {
                            VStack(alignment: .trailing, spacing: 4) {
                                ArcaneChipTag(faction.reputationLabel, tintColor: faction.reputationScore >= 20 ? theme.emeraldSuccess : (faction.reputationScore <= -20 ? theme.waxSealCrimson : theme.brassPrimary))
                                Text("声望 \(faction.reputationScore >= 0 ? "+\(faction.reputationScore)" : "\(faction.reputationScore)")")
                                    .font(ArcaneTypography.numericSmall)
                                    .foregroundStyle(theme.secondaryText)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("wikiHub.factionRow.\(faction.name)")
                }
            }
        }
    }

    private func emptySectionView(kind: WikiEntityKind) -> some View {
        ArcaneEmptyState(
            title: "尚无\(kind.displayName)条目",
            message: "点击下方按钮新建首个\(kind.shortLabel)档案，或在设定集正文中通过 [[ 链接快速建档。",
            dieKind: .d12,
            primaryActionTitle: "新建\(kind.shortLabel)",
            primaryAction: { viewModel.openCreateForSelectedKind() }
        )
    }
}
