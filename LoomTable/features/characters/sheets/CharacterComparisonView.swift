//
//  CharacterComparisonView.swift
//  LoomTable
//
//  【职责说明】：2~3 名角色卡的横向战力、属性与装备法术对比视图，自动高亮每行优胜项。
//  【设计模式】：纯粹渲染视图 (Pure View)。
//  【设计原则】：遵循单一职责原则 (SRP) 与非标星图羊皮纸设计规范。
//

import SwiftUI

/// 【职责说明】：多角色横评对比模态视图。
/// 【设计模式】：MVVM Sheet View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CharacterComparisonView: View {
    @Environment(\.arcaneTheme) private var theme
    private let container: AppContainer
    private let characters: [Character]

    public init(characters: [Character], container: AppContainer) {
        self.characters = Array(characters.prefix(3))
        self.container = container
    }

    public var body: some View {
        let report = CharacterSheetComparisonService.compare(characters, registry: container.rulesetRegistry)

        VStack(spacing: 0) {
            ArcaneTopBar(title: "角色纵横参详", subtitle: "横向比对 \(report.characters.count) 名冒险者") {
                ArcaneButton("关闭", variant: .ghostOutline, compact: true) {
                    container.router.dismissSheet()
                }
                .accessibilityIdentifier("comparisonView.closeButton")
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    // 顶部角色名牌列头
                    ArcaneCard(padding: 12) {
                        HStack(spacing: 8) {
                            Text("比对指标")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.mutedText)
                                .frame(width: 82, alignment: .leading)

                            ForEach(report.characters) { char in
                                VStack(spacing: 6) {
                                    ProceduralHeraldryCanvas(config: char.resolvedHeraldry, showMottoRibbon: false)
                                        .frame(width: 44, height: 44)
                                    Text(char.name)
                                        .font(ArcaneTypography.captionNote.weight(.bold))
                                        .foregroundStyle(theme.primaryText)
                                        .lineLimit(1)
                                    Text(char.archetypeOrClass)
                                        .font(.system(size: 10))
                                        .foregroundStyle(theme.secondaryText)
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity)
                            }
                        }
                    }

                    comparisonSection(title: "战备与生存核心", rows: report.coreCombatRows, characters: report.characters)
                    comparisonSection(title: "基础属性维度", rows: report.attributeRows, characters: report.characters)
                    comparisonSection(title: "武装与奥术深度", rows: report.loadoutAndMagicRows, characters: report.characters)
                }
                .padding(ArcaneMetrics.spacingM)
                .padding(.bottom, 24)
            }
        }
        .arcaneBackdrop(starSeed: 811, showStarMap: true)
    }

    private func comparisonSection(
        title: String,
        rows: [CharacterComparisonRow],
        characters: [Character]
    ) -> some View {
        ArcaneCard(padding: 12) {
            VStack(alignment: .leading, spacing: 8) {
                ArcaneSectionHeader(title)
                ForEach(rows) { row in
                    HStack(spacing: 8) {
                        Text(row.metricTitle)
                            .font(ArcaneTypography.captionNote)
                            .foregroundStyle(theme.secondaryText)
                            .frame(width: 82, alignment: .leading)

                        ForEach(characters) { char in
                            let isWinner = row.winningCharacterIds.contains(char.id)
                            Text(row.valuesByCharacterId[char.id] ?? "—")
                                .font(ArcaneTypography.numericSmall)
                                .foregroundStyle(isWinner ? theme.brassBrightHighlight : theme.primaryText)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(isWinner ? theme.brassPrimary.opacity(0.18) : theme.inputSlotBackground)
                                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                                .overlay {
                                    if isWinner {
                                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                                            .stroke(theme.brassBrightHighlight.opacity(0.6), lineWidth: 0.9)
                                    }
                                }
                        }
                    }
                }
            }
        }
    }
}
