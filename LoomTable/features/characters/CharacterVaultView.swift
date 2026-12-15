//
//  CharacterVaultView.swift
//  LoomTable
//
//  【职责说明】：渲染「角色阁」全库深化视图：多维高级搜索筛选（职业/等级/战役/流派/关键字）、多角色横评对比、程序化纹章与空状态引导。
//  【设计模式】：纯粹渲染视图 (Pure View)。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import SwiftUI

/// 【职责说明】：角色阁主视图。
/// 【设计模式】：MVVM View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CharacterVaultView: View {
    @Environment(\.arcaneTheme) private var theme
    @State private var viewModel: CharacterVaultViewModel
    private let container: AppContainer

    public init(container: AppContainer) {
        self.container = container
        self._viewModel = State(initialValue: CharacterVaultViewModel(container: container))
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(title: "角色阁", subtitle: "CHARACTER VAULT · 众生档案") {
                HStack(spacing: 8) {
                    if viewModel.characters.count >= 2 {
                        ArcaneButton(
                            viewModel.isComparisonMode ? "完成" : "对比",
                            systemImage: "square.split.2x1",
                            variant: viewModel.isComparisonMode ? .parchmentSecondary : .ghostOutline,
                            compact: true
                        ) {
                            viewModel.toggleComparisonMode()
                        }
                        .accessibilityIdentifier("characters.compareToggleButton")
                    }

                    ArcaneButton("新建角色", systemImage: "person.badge.plus", variant: .brassPrimary, compact: true) {
                        viewModel.openCreateCharacter()
                    }
                    .accessibilityIdentifier("characters.createButton")
                }
            }

            if viewModel.isComparisonMode {
                comparisonControlBanner
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    if !viewModel.characters.isEmpty {
                        filterToolbar
                    }

                    if viewModel.characters.isEmpty {
                        ArcaneEmptyState(
                            title: "角色阁暂空",
                            message: "为你的下一次冒险铸造第一张角色卡，或一键装载示例战役获取 3 名可立即上手的冒险者。",
                            dieKind: .d12,
                            primaryActionTitle: "铸造新角色",
                            primaryActionIdentifier: "characters.emptyCreateButton",
                            primaryAction: { viewModel.openCreateCharacter() },
                            secondaryActionTitle: viewModel.hasSampleLoaded ? nil : "装载示例战役",
                            secondaryActionIdentifier: "characters.emptyLoadSampleButton",
                            secondaryAction: viewModel.hasSampleLoaded ? nil : { viewModel.loadSampleAtlas() }
                        )
                    } else if viewModel.filteredCharacters.isEmpty {
                        ArcaneEmptyState(
                            title: "未觅得匹配角色",
                            message: "尝试清除搜索词或重置高级筛选条件。",
                            dieKind: .d10,
                            primaryActionTitle: "重置筛选",
                            primaryAction: { viewModel.resetFilters() }
                        )
                    } else {
                        LazyVStack(spacing: ArcaneMetrics.spacingM) {
                            ForEach(viewModel.filteredCharacters) { char in
                                characterCard(char)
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

    private var comparisonControlBanner: some View {
        HStack(spacing: 10) {
            Text("已选 \(viewModel.selectedForComparisonIds.count)/3 名对比角色")
                .font(ArcaneTypography.captionNote.weight(.semibold))
                .foregroundStyle(theme.brassBrightHighlight)
            Spacer()
            ArcaneButton("开始横评", systemImage: "chart.bar.xaxis", variant: .brassPrimary, compact: true) {
                viewModel.openComparisonSheet()
            }
            .accessibilityIdentifier("characters.startCompareButton")
        }
        .padding(.horizontal, ArcaneMetrics.spacingM)
        .padding(.vertical, 8)
        .background(theme.cardElevatedSurface)
        .overlay(alignment: .bottom) {
            Rectangle().fill(theme.brassBorderStroke.opacity(0.45)).frame(height: 1)
        }
    }

    private var filterToolbar: some View {
        VStack(spacing: 8) {
            ArcaneTextField(
                label: "",
                placeholder: "检索姓名、职阶、专长、法术或玩家...",
                text: $viewModel.searchQuery,
                systemImage: "magnifyingglass",
                inputIdentifier: "characters.searchField"
            )

            // 战役归属与排序
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ArcaneChipTag("全部角色", isSelected: viewModel.campaignFilterId == nil && !viewModel.onlyUnassigned) {
                        viewModel.campaignFilterId = nil
                        viewModel.onlyUnassigned = false
                    }
                    ArcaneChipTag("未分配战役", isSelected: viewModel.onlyUnassigned) {
                        viewModel.onlyUnassigned.toggle()
                        if viewModel.onlyUnassigned {
                            viewModel.campaignFilterId = nil
                        }
                    }

                    ForEach(viewModel.availableCampaigns) { campaign in
                        ArcaneChipTag(
                            campaign.title,
                            isSelected: viewModel.campaignFilterId == campaign.id
                        ) {
                            viewModel.onlyUnassigned = false
                            viewModel.campaignFilterId = (viewModel.campaignFilterId == campaign.id) ? nil : campaign.id
                        }
                    }

                    Spacer(minLength: 10)

                    ForEach(CharacterSortOption.allCases) { option in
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

            // 等级区间、职业与流派筛选
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(CharacterLevelBracketFilter.allCases) { bracket in
                        ArcaneChipTag(
                            bracket.displayName,
                            tintColor: theme.emeraldSuccess,
                            isSelected: viewModel.levelBracketFilter == bracket
                        ) {
                            viewModel.levelBracketFilter = bracket
                        }
                        .accessibilityIdentifier("characters.bracket.\(bracket.rawValue)")
                    }

                    ForEach(viewModel.availableArchetypes, id: \.self) { arch in
                        ArcaneChipTag(
                            arch,
                            tintColor: theme.brassBrightHighlight,
                            isSelected: viewModel.archetypeFilter == arch
                        ) {
                            viewModel.archetypeFilter = (viewModel.archetypeFilter == arch) ? nil : arch
                        }
                    }

                    ForEach(RulesetKind.allCases) { rk in
                        ArcaneChipTag(
                            rk.shortBadge,
                            tintColor: theme.astralIndigo,
                            isSelected: viewModel.rulesetFilter == rk
                        ) {
                            viewModel.rulesetFilter = (viewModel.rulesetFilter == rk) ? nil : rk
                        }
                    }
                }
            }
        }
    }

    private func characterCard(_ character: Character) -> some View {
        let accent = Color(hex: character.accentHex)
        let strategy = container.rulesetRegistry.strategy(for: character.rulesetKind)
        let isPickedForCompare = viewModel.selectedForComparisonIds.contains(character.id)
        let effectiveAC = character.equipmentItems.isEmpty
            ? character.armorOrDefense
            : CharacterCombatCalculator.calculateArmorClass(for: character, strategy: strategy).totalAC

        return Button {
            viewModel.openCharacterDetail(character)
        } label: {
            ArcaneCard(
                accentColor: isPickedForCompare ? theme.brassBrightHighlight : accent,
                showContourBackdrop: false,
                showCandleGlow: character.isCriticalCondition || isPickedForCompare
            ) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 12) {
                        ProceduralHeraldryCanvas(config: character.resolvedHeraldry, showMottoRibbon: false)
                            .frame(width: 52, height: 52)

                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Text(character.name)
                                    .font(ArcaneTypography.cardTitle)
                                    .foregroundStyle(theme.primaryText)
                                if !character.epithet.isEmpty {
                                    Text("· \(character.epithet)")
                                        .font(ArcaneTypography.captionNote)
                                        .foregroundStyle(theme.brassPrimary)
                                        .lineLimit(1)
                                }
                            }
                            Text("\(character.ancestryOrOrigin) · \(character.archetypeOrClass) · \(strategy.tierTerm) \(character.levelOrTier)")
                                .font(ArcaneTypography.captionNote)
                                .foregroundStyle(theme.secondaryText)
                                .lineLimit(1)

                            HStack(spacing: 6) {
                                Text("归属：\(viewModel.campaignTitle(for: character))")
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(theme.mutedText)
                                if !character.spellbook.knownSpells.isEmpty {
                                    Text("· \(character.spellbook.knownSpells.count)法术")
                                        .font(ArcaneTypography.microRune)
                                        .foregroundStyle(theme.astralIndigo)
                                }
                            }
                        }

                        Spacer()

                        if viewModel.isComparisonMode {
                            Image(systemName: isPickedForCompare ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 22))
                                .foregroundStyle(isPickedForCompare ? theme.brassBrightHighlight : theme.mutedText)
                        } else {
                            VStack(alignment: .trailing, spacing: 4) {
                                Text("防御 \(effectiveAC)")
                                    .font(ArcaneTypography.numericSmall)
                                    .foregroundStyle(theme.brassBrightHighlight)
                                Text("先攻 \(character.initiativeBonus >= 0 ? "+\(character.initiativeBonus)" : "\(character.initiativeBonus)")")
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(theme.secondaryText)
                            }
                        }
                    }

                    ArcaneHealthBar(
                        currentHP: character.currentHP,
                        maxHP: character.maxHP,
                        temporaryHP: character.temporaryHP
                    )

                    if !character.attributes.isEmpty {
                        HStack(spacing: 6) {
                            ForEach(character.attributes.prefix(6)) { attr in
                                ArcaneStatBadge(
                                    title: attr.label,
                                    scoreText: "\(attr.effectiveScore)",
                                    evaluationText: strategy.formatAttributeEvaluation(for: attr),
                                    isHighlighted: attr.isPrimary
                                )
                            }
                        }
                    }
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("characterCard.\(character.name)")
    }
}
