//
//  CombatEncounterListView.swift
//  LoomTable
//
//  【职责说明】：实现先攻战斗台入口列表视图（战役维度过滤、遭遇进度卡片、快捷进入遭遇指挥台与新建遭遇向导触发）。
//  【设计模式】：MVVM View。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸非标设计规范。
//

import SwiftUI

/// 【职责说明】：先攻台根列表视图。
/// 【设计模式】：MVVM View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CombatEncounterListView: View {
    @Environment(\.arcaneTheme) private var theme
    @State private var viewModel: CombatEncounterListViewModel
    private let container: AppContainer
    private let onOpenEncounter: (UUID) -> Void

    public init(container: AppContainer, onOpenEncounter: @escaping (UUID) -> Void) {
        self.container = container
        self.onOpenEncounter = onOpenEncounter
        self._viewModel = State(initialValue: CombatEncounterListViewModel(container: container))
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(title: "先攻指挥台", subtitle: "INITIATIVE & COMBAT TRACKER") {
                ArcaneButton("新建遭遇", systemImage: "plus", variant: .brassPrimary, compact: true) {
                    viewModel.isShowingCreateSheet = true
                }
                .accessibilityIdentifier("combatList.createButton")
            }

            if viewModel.campaigns.isEmpty {
                Spacer()
                ArcaneEmptyState(
                    title: "尚未建立战役",
                    message: "先攻战斗遭遇需依托于一场战役运行。请前往「战役台」创建战役或一键装载示例战役。",
                    dieKind: .d20,
                    primaryActionTitle: "前往战役台",
                    primaryActionIdentifier: "combatList.goCampaignsButton",
                    primaryAction: {
                        container.router.switchTab(to: .campaigns)
                    }
                )
                .padding()
                Spacer()
            } else {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: ArcaneMetrics.spacingM) {
                        // 战役过滤胶囊栏
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                campaignPill(nil, title: "全部战役遭遇")
                                ForEach(viewModel.campaigns) { camp in
                                    campaignPill(camp.id, title: camp.title)
                                }
                            }
                        }

                        if viewModel.filteredEncounters.isEmpty {
                            ArcaneEmptyState(
                                title: "暂未布阵战斗遭遇",
                                message: "点击右上角或下方按钮，快速导入在席冒险者并从 44 种原创生物图鉴挑选对手开启先攻追踪。",
                                dieKind: .d12,
                                primaryActionTitle: "创建首场战斗遭遇",
                                primaryActionIdentifier: "combatList.emptyCreateButton",
                                primaryAction: {
                                    viewModel.isShowingCreateSheet = true
                                }
                            )
                        } else {
                            ForEach(viewModel.filteredEncounters) { encounter in
                                encounterCard(encounter)
                            }
                        }
                    }
                    .padding(.horizontal, ArcaneMetrics.spacingM)
                    .padding(.top, ArcaneMetrics.spacingM)
                    .padding(.bottom, 120)
                }
            }
        }
        .arcaneBackdrop(starSeed: 613, showStarMap: true)
        .sheet(isPresented: $viewModel.isShowingCreateSheet) {
            CombatEncounterCreateSheet(listViewModel: viewModel, container: container) { created in
                onOpenEncounter(created.id)
            }
            .environment(\.arcaneTheme, container.themeManager.theme)
        }
    }

    private func campaignPill(_ id: UUID?, title: String) -> some View {
        let selected = viewModel.selectedCampaignFilterId == id
        return Button {
            viewModel.selectedCampaignFilterId = id
            viewModel.reload()
        } label: {
            Text(title)
                .font(ArcaneTypography.microRune)
                .foregroundStyle(selected ? theme.textOnBrassButton : theme.secondaryText)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(selected ? theme.brassPrimary : theme.cardSurface)
                .clipShape(Capsule())
                .overlay {
                    Capsule().stroke(theme.brassBorderStroke.opacity(selected ? 0.9 : 0.38), lineWidth: 1)
                }
        }
        .buttonStyle(.plain)
    }

    private func encounterCard(_ encounter: CombatEncounter) -> some View {
        let state = CombatStateFactory.state(for: encounter.phase)
        let activeUnit = encounter.activeCombatant
        let statusColor: Color = switch encounter.phase {
        case .idle, .initiativeRolling: theme.brassPrimary
        case .turnActive, .roundResolving: theme.candleAccent
        case .concluded: theme.emeraldSuccess
        }

        return HStack(spacing: 8) {
            Button {
                container.sensoryDispatcher.dispatch(.brassLatch)
                onOpenEncounter(encounter.id)
            } label: {
                ArcaneCard(accentColor: statusColor, showContourBackdrop: true, contourSeed: UInt64(encounter.combatants.count + 11), padding: 14) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .top) {
                            ArcaneSigilCanvas(emblem: .crossedBlades, accentColor: statusColor)
                                .frame(width: 40, height: 40)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(encounter.title)
                                    .font(ArcaneTypography.cardTitle)
                                    .foregroundStyle(theme.primaryText)
                                Text(viewModel.campaignTitle(for: encounter.campaignId))
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(theme.mutedText)
                            }

                            Spacer()

                            ArcaneChipTag(state.badgeTitle, tintColor: statusColor)
                        }

                        HStack(spacing: 8) {
                            ArcaneChipTag("第 \(encounter.currentRound) 轮", tintColor: theme.brassBrightHighlight)
                            ArcaneChipTag("\(encounter.combatants.count) 单位", tintColor: theme.astralIndigo)
                            if !encounter.difficultyRating.isEmpty {
                                ArcaneChipTag(encounter.difficultyRating, tintColor: theme.candleAccent)
                            }
                            if let activeUnit, encounter.phase == .turnActive {
                                Text("当前：\(activeUnit.displayName)")
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(theme.emeraldSuccess)
                                    .lineLimit(1)
                            }
                        }

                        if !encounter.environmentNotes.isEmpty {
                            Text(encounter.environmentNotes)
                                .font(ArcaneTypography.captionNote)
                                .foregroundStyle(theme.secondaryText)
                                .lineLimit(2)
                        }
                    }
                }
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("combatList.card.\(encounter.title)")

            Button {
                viewModel.deleteEncounter(encounter)
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(theme.waxSealCrimson)
                    .frame(width: 34, height: 54)
                    .background(theme.cardSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(theme.waxSealCrimson.opacity(0.45), lineWidth: 1)
                    }
            }
            .buttonStyle(.plain)
        }
    }
}
