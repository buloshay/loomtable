//
//  ConstellationGraphView.swift
//  LoomTable
//
//  【职责说明】：呈现「星图关系网」招牌主画面：顶栏过滤与环检测开关、全屏自研星图画布、底部悬浮节点检视卡（直达条目）与拓扑诊断抽屉。
//  【设计模式】：MVVM View。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸非标美学。
//

import SwiftUI

/// 【职责说明】：战役设定集「星图关系网」可视化主视图。
/// 【设计模式】：MVVM View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ConstellationGraphView: View {
    @Environment(\.arcaneTheme) private var theme
    @State private var viewModel: ConstellationGraphViewModel
    @State private var showFilterDrawer: Bool = false
    @State private var showDiagnosticsSheet: Bool = false
    private let container: AppContainer

    public init(campaignId: UUID, focusEntityId: UUID? = nil, container: AppContainer) {
        self.container = container
        self._viewModel = State(initialValue: ConstellationGraphViewModel(
            campaignId: campaignId,
            focusEntityId: focusEntityId,
            container: container
        ))
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(
                title: "星图关系网",
                subtitle: "\(viewModel.snapshot.nodes.count) 星徽 · \(viewModel.snapshot.edges.count) 星轨",
                onBack: { container.router.popCampaignPath() }
            ) {
                HStack(spacing: 6) {
                    Button {
                        showDiagnosticsSheet = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: viewModel.snapshot.cycleReport.hasCycles ? "arrow.triangle.2.circlepath.circle.fill" : "circle.grid.cross")
                            Text(viewModel.snapshot.cycleReport.hasCycles ? "环 \(viewModel.snapshot.cycleReport.directedCycles.count)" : "拓扑")
                                .font(ArcaneTypography.microRune)
                        }
                        .foregroundStyle(viewModel.snapshot.cycleReport.hasCycles ? theme.waxSealCrimson : theme.brassBrightHighlight)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 6)
                        .background(theme.cardSurface)
                        .clipShape(Capsule())
                        .overlay {
                            Capsule().stroke(theme.brassBorderStroke.opacity(0.6), lineWidth: 1)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("constellation.diagnosticsButton")

                    Button {
                        withAnimation(ArcaneMetrics.mechanicalSpring) {
                            showFilterDrawer.toggle()
                        }
                    } label: {
                        Image(systemName: "line.3.horizontal.decrease.circle")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(showFilterDrawer ? theme.textOnBrassButton : theme.brassBrightHighlight)
                            .frame(width: 34, height: 34)
                            .background(showFilterDrawer ? theme.brassPrimary : theme.cardSurface)
                            .clipShape(Circle())
                            .overlay {
                                Circle().stroke(theme.brassBorderStroke.opacity(0.6), lineWidth: 1)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("constellation.filterToggleButton")
                }
            }

            // 快捷类型过滤条
            quickFilterStrip

            if showFilterDrawer {
                expandedFilterPanel
                    .transition(.move(edge: .top).combined(with: .opacity))
            }

            // 星图画布主体
            ZStack(alignment: .bottom) {
                if viewModel.snapshot.nodes.isEmpty {
                    ArcaneEmptyState(
                        title: "星图当前无节点",
                        message: "可放宽过滤条件，或在设定集 Wiki 中创建新的 NPC / 地点 / 任务。",
                        dieKind: .d20,
                        primaryActionTitle: "重置过滤",
                        primaryAction: { viewModel.clearAllFilters() }
                    )
                    .padding()
                } else {
                    ConstellationGraphCanvas(
                        snapshot: viewModel.snapshot,
                        selectedNodeId: viewModel.selectedNodeId,
                        highlightCycleNodes: viewModel.highlightCycleNodes,
                        showEdgeLabels: viewModel.showEdgeLabels,
                        scale: $viewModel.canvasScale,
                        offset: $viewModel.canvasOffset,
                        onSelectNode: { node in
                            if let node {
                                container.sensoryDispatcher.dispatch(.brassLatch)
                                viewModel.selectedNodeId = node.id
                            } else {
                                viewModel.selectedNodeId = nil
                            }
                        },
                        onDragPinNode: { id, nx, ny in
                            viewModel.pinNode(id, normalizedX: nx, normalizedY: ny)
                        }
                    )

                    // 右上角视口缩放控制浮钮
                    VStack {
                        HStack {
                            Spacer()
                            VStack(spacing: 6) {
                                viewportButton(symbol: "plus.magnifyingglass") {
                                    viewModel.canvasScale = min(2.4, viewModel.canvasScale + 0.25)
                                }
                                viewportButton(symbol: "minus.magnifyingglass") {
                                    viewModel.canvasScale = max(0.45, viewModel.canvasScale - 0.25)
                                }
                                viewportButton(symbol: "scope") {
                                    withAnimation(ArcaneMetrics.mechanicalSpring) {
                                        viewModel.resetViewport()
                                    }
                                }
                            }
                            .padding(10)
                        }
                        Spacer()
                    }
                }

                // 底部悬浮选中节点检视卡
                if let selected = viewModel.selectedNode {
                    selectedNodeInspectorCard(node: selected)
                        .padding(.horizontal, 12)
                        .padding(.bottom, 16)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .arcaneBackdrop(starSeed: 773, showStarMap: true)
        .sheet(isPresented: $showDiagnosticsSheet) {
            diagnosticsSheet
                .environment(\.arcaneTheme, theme)
        }
    }

    private var quickFilterStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(WikiEntityKind.allCases) { kind in
                    ArcaneChipTag(
                        kind.shortLabel,
                        tintColor: Color(hex: kind.accentHex),
                        isSelected: viewModel.allowedKinds.contains(kind)
                    ) {
                        viewModel.toggleKind(kind)
                    }
                }

                if !viewModel.factions.isEmpty {
                    Divider().frame(height: 18)
                    ForEach(viewModel.factions) { fac in
                        ArcaneChipTag(
                            fac.name,
                            tintColor: theme.brassBrightHighlight,
                            isSelected: viewModel.focusFactionId == fac.id
                        ) {
                            viewModel.setFactionFocus(fac.id)
                        }
                    }
                }
            }
            .padding(.horizontal, ArcaneMetrics.spacingM)
            .padding(.vertical, 8)
        }
        .background(theme.cardSurface.opacity(0.65))
    }

    private var expandedFilterPanel: some View {
        ArcaneCard(padding: 12) {
            VStack(alignment: .leading, spacing: 8) {
                ArcaneTextField(label: "", placeholder: "按星徽标题或标签快速定位...", text: $viewModel.searchKeyword, systemImage: "magnifyingglass")
                    .onChange(of: viewModel.searchKeyword) { _, _ in
                        viewModel.rebuildSnapshot()
                    }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(EntityRelationKind.allCases) { rk in
                            ArcaneChipTag(rk.displayName, isSelected: viewModel.allowedRelations.contains(rk)) {
                                viewModel.toggleRelationFilter(rk)
                            }
                        }
                    }
                }

                HStack(spacing: 8) {
                    ArcaneChipTag("秘密线", isSelected: viewModel.includeSecretEdges) {
                        viewModel.includeSecretEdges.toggle()
                        viewModel.rebuildSnapshot()
                    }
                    ArcaneChipTag("[[提及]]边", isSelected: viewModel.includeWikiMentions) {
                        viewModel.includeWikiMentions.toggle()
                        viewModel.rebuildSnapshot()
                    }
                    ArcaneChipTag("环路高亮", isSelected: viewModel.highlightCycleNodes) {
                        viewModel.highlightCycleNodes.toggle()
                    }
                    Spacer()
                    ArcaneButton("重置", variant: .ghostOutline, compact: true) {
                        viewModel.clearAllFilters()
                    }
                }
            }
        }
        .padding(.horizontal, ArcaneMetrics.spacingM)
        .padding(.top, 6)
    }

    private func viewportButton(symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(theme.brassBrightHighlight)
                .frame(width: 34, height: 34)
                .background(theme.cardSurface.opacity(0.92))
                .clipShape(Circle())
                .overlay {
                    Circle().stroke(theme.brassBorderStroke.opacity(0.55), lineWidth: 1)
                }
        }
        .buttonStyle(.plain)
    }

    private func selectedNodeInspectorCard(node: ConstellationNode) -> some View {
        ArcaneCard(accentColor: Color(hex: node.accentHex), showCandleGlow: true, padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 10) {
                    ArcaneSigilCanvas(emblem: node.emblem, accentColor: Color(hex: node.accentHex))
                        .frame(width: 38, height: 38)
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(node.kind.shortLabel)
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.textOnBrassButton)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color(hex: node.accentHex))
                                .clipShape(Capsule())
                            Text(node.title)
                                .font(ArcaneTypography.cardTitle)
                                .foregroundStyle(theme.primaryText)
                            if node.isInCycle {
                                ArcaneChipTag("处于关系环", tintColor: theme.waxSealCrimson)
                            }
                        }
                        Text("\(node.subtitle) · 连接度数 \(node.degree)")
                            .font(ArcaneTypography.captionNote)
                            .foregroundStyle(theme.secondaryText)
                    }
                    Spacer()
                }

                if !viewModel.selectedNodeEdges.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(viewModel.selectedNodeEdges.prefix(6)) { edge in
                                let otherId = edge.sourceId == node.id ? edge.targetId : edge.sourceId
                                let dir = edge.sourceId == node.id ? "→" : "←"
                                Button {
                                    viewModel.selectedNodeId = otherId
                                } label: {
                                    ArcaneChipTag("\(dir) \(edge.label)：\(viewModel.title(for: otherId))")
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                HStack(spacing: 8) {
                    ArcaneButton(
                        viewModel.focusCenterNodeId == node.id ? "退出局部聚焦" : "\(viewModel.maxHopDistance)跳邻域聚焦",
                        systemImage: "scope",
                        variant: .parchmentSecondary,
                        compact: true
                    ) {
                        viewModel.focusOnSelectedNode()
                    }
                    Spacer()
                    ArcaneButton("直达条目档案", systemImage: "arrow.up.right.square", variant: .brassPrimary, compact: true) {
                        viewModel.openSelectedEntityDetail()
                    }
                    .accessibilityIdentifier("constellation.openSelectedEntryButton")
                }
            }
        }
    }

    private var diagnosticsSheet: some View {
        let report = viewModel.snapshot.cycleReport
        return VStack(spacing: 0) {
            ArcaneTopBar(title: "星图拓扑与环检测", subtitle: "GRAPH DIAGNOSTICS") {
                ArcaneButton("关闭", variant: .ghostOutline, compact: true) {
                    showDiagnosticsSheet = false
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    HStack(spacing: 8) {
                        ArcaneStatBadge(title: "节点数", scoreText: "\(viewModel.snapshot.nodes.count)", evaluationText: "条目", isHighlighted: true)
                        ArcaneStatBadge(title: "连线数", scoreText: "\(viewModel.snapshot.edges.count)", evaluationText: "关系")
                        ArcaneStatBadge(title: "连通分量", scoreText: "\(report.connectedComponentCount)", evaluationText: "子星团")
                        ArcaneStatBadge(title: "有向环", scoreText: "\(report.directedCycles.count)", evaluationText: report.hasCycles ? "存在闭环" : "无环", isHighlighted: report.hasCycles)
                    }

                    ArcaneCard {
                        VStack(alignment: .leading, spacing: 10) {
                            ArcaneSectionHeader("检测到的有向关系环 (Cycles)")
                            if report.directedCycles.isEmpty {
                                Text("当前过滤子图不存在有向闭环（DAG / 无环结构）。")
                                    .font(ArcaneTypography.captionNote)
                                    .foregroundStyle(theme.emeraldSuccess)
                            } else {
                                ForEach(Array(report.directedCycles.enumerated()), id: \.offset) { idx, cycle in
                                    let names = (cycle + [cycle.first].compactMap { $0 }).map { viewModel.title(for: $0) }.joined(separator: " → ")
                                    Text("环 #\(idx + 1)：\(names)")
                                        .font(ArcaneTypography.captionNote)
                                        .foregroundStyle(theme.waxSealCrimson)
                                        .padding(8)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(theme.inputSlotBackground)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                            }
                        }
                    }

                    if !report.topHubNodeIds.isEmpty {
                        ArcaneCard {
                            VStack(alignment: .leading, spacing: 8) {
                                ArcaneSectionHeader("核心枢纽星徽（度数最高）")
                                ForEach(report.topHubNodeIds, id: \.self) { nid in
                                    if let node = viewModel.snapshot.nodes.first(where: { $0.id == nid }) {
                                        Button {
                                            showDiagnosticsSheet = false
                                            viewModel.selectedNodeId = nid
                                        } label: {
                                            ArcaneListRow(emblem: node.emblem, title: node.title, subtitle: "\(node.kind.displayName) · 度数 \(node.degree)") {
                                                ArcaneChipTag("定位")
                                            }
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(ArcaneMetrics.spacingM)
            }
        }
        .arcaneBackdrop(starSeed: 787, showStarMap: false)
    }
}
