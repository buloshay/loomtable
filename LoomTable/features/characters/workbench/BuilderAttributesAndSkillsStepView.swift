//
//  BuilderAttributesAndSkillsStepView.swift
//  LoomTable
//
//  【职责说明】：角色构建工作台第 2 步（三方案属性锻造：点购/标准数组/随机投掷+重掷）与第 3 步（技能熟练/专精、豁免、被动感知与语言工具熟练）。
//  【设计模式】：纯粹渲染视图 (Pure View) + 策略模式表现层。
//  【设计原则】：遵循单一职责原则 (SRP) 与非标星图羊皮纸设计规范。
//

import SwiftUI

/// 【职责说明】：第 2 步属性生成面板（点数购买 / 标准数组互换 / 4d6去低或3d6随机含单组重掷）。
/// 【设计模式】：MVVM Subview。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct BuilderAttributesStepView: View {
    @Environment(\.arcaneTheme) private var theme
    @Bindable public var viewModel: CharacterBuilderViewModel

    public init(viewModel: CharacterBuilderViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        let strategy = viewModel.currentStrategy
        VStack(spacing: ArcaneMetrics.spacingM) {
            methodSelectorCard

            if viewModel.attributeMethod == .pointBuy {
                pointBuyCard(strategy: strategy)
            } else if viewModel.attributeMethod == .standardArray {
                standardArrayCard(strategy: strategy)
            } else {
                randomRollCard(strategy: strategy)
            }

            combatHPAndBaseStatsCard(strategy: strategy)
        }
    }

    private var methodSelectorCard: some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("属性生成方案", subtitle: "切换方案即时重算修正值与防御阈值")
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(AttributeGenerationMethod.allCases) { method in
                            ArcaneChipTag(
                                method.displayName,
                                tintColor: theme.brassBrightHighlight,
                                isSelected: viewModel.attributeMethod == method
                            ) {
                                viewModel.switchAttributeMethod(to: method)
                            }
                            .accessibilityIdentifier("characterBuilder.attrMethod.\(method.rawValue)")
                        }
                    }
                }
            }
        }
    }

    private func pointBuyCard(strategy: any IRulesetStrategy) -> some View {
        let pb = viewModel.pointBuyStrategy
        let remaining = pb.remainingPoints(for: viewModel.attributes)

        return ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                ArcaneSectionHeader("点数购买预算", subtitle: "范围 \(pb.allowedScoreRange.lowerBound)~\(pb.allowedScoreRange.upperBound)") {
                    ArcaneChipTag(
                        "余 \(remaining) / \(pb.totalPointBudget) 点",
                        tintColor: remaining >= 0 ? theme.emeraldSuccess : theme.waxSealCrimson,
                        isSelected: true
                    )
                    .accessibilityIdentifier("characterBuilder.pointBuyRemaining")
                }

                ForEach(Array(viewModel.attributes.enumerated()), id: \.element.id) { idx, attr in
                    let cost = pb.cost(forScore: attr.score)
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text("\(attr.label) (\(attr.key))")
                                    .font(ArcaneTypography.captionNote.weight(.bold))
                                    .foregroundStyle(attr.isPrimary ? theme.brassBrightHighlight : theme.primaryText)
                                if attr.isPrimary {
                                    Text("主属性")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(theme.brassPrimary)
                                }
                            }
                            Text("修正 \(strategy.formatAttributeEvaluation(for: attr)) · 消耗 \(cost) 点")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.mutedText)
                        }

                        Spacer()

                        Button {
                            viewModel.decrementPointBuy(at: idx)
                        } label: {
                            Image(systemName: "minus.circle.fill")
                                .font(.system(size: 22))
                                .foregroundStyle(pb.canDecrement(at: idx, in: viewModel.attributes) ? theme.brassPrimary : theme.mutedText.opacity(0.35))
                        }
                        .buttonStyle(.plain)
                        .disabled(!pb.canDecrement(at: idx, in: viewModel.attributes))
                        .accessibilityIdentifier("characterBuilder.pointBuy.minus.\(attr.key)")

                        Text("\(attr.score)")
                            .font(ArcaneTypography.numericMedium)
                            .foregroundStyle(theme.primaryText)
                            .frame(width: 34)

                        Button {
                            viewModel.incrementPointBuy(at: idx)
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 22))
                                .foregroundStyle(pb.canIncrement(at: idx, in: viewModel.attributes) ? theme.brassBrightHighlight : theme.mutedText.opacity(0.35))
                        }
                        .buttonStyle(.plain)
                        .disabled(!pb.canIncrement(at: idx, in: viewModel.attributes))
                        .accessibilityIdentifier("characterBuilder.pointBuy.plus.\(attr.key)")
                    }
                    .padding(10)
                    .background(theme.inputSlotBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
            }
        }
    }

    private func standardArrayCard(strategy: any IRulesetStrategy) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                ArcaneSectionHeader("标准数组互换分配", subtitle: "点击两个属性即可互换它们的分值") {
                    ArcaneButton("主属性智能排布", systemImage: "wand.and.stars", variant: .parchmentSecondary, compact: true) {
                        viewModel.switchAttributeMethod(to: .standardArray)
                    }
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(Array(viewModel.attributes.enumerated()), id: \.element.id) { idx, attr in
                        let isSwapSelected = viewModel.swapSelectionIndex == idx
                        Button {
                            viewModel.handleStandardArrayTap(at: idx)
                        } label: {
                            ArcaneStatBadge(
                                title: "\(attr.label) (\(attr.key))",
                                scoreText: "\(attr.effectiveScore)",
                                evaluationText: strategy.formatAttributeEvaluation(for: attr),
                                isHighlighted: isSwapSelected || attr.isPrimary
                            )
                            .overlay {
                                if isSwapSelected {
                                    RoundedRectangle(cornerRadius: ArcaneMetrics.radiusSmall + 3, style: .continuous)
                                        .stroke(theme.candleAccent, lineWidth: 2)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("characterBuilder.standardSlot.\(attr.key)")
                    }
                }
            }
        }
    }

    private func randomRollCard(strategy: any IRulesetStrategy) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                ArcaneSectionHeader("随机掷骰锻造", subtitle: "保留高骰并展示每颗骰面，可单独重掷单项") {
                    ArcaneButton("全部重掷", systemImage: "dice.fill", variant: .brassPrimary, compact: true) {
                        viewModel.rollAllAttributes()
                    }
                    .accessibilityIdentifier("characterBuilder.rerollAllButton")
                }

                ForEach(Array(viewModel.attributes.enumerated()), id: \.element.id) { idx, attr in
                    let breakdown = viewModel.rollBreakdowns.first { $0.slotIndex == idx }
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(attr.label) (\(attr.key)) · \(strategy.formatAttributeEvaluation(for: attr))")
                                .font(ArcaneTypography.captionNote.weight(.bold))
                                .foregroundStyle(theme.primaryText)

                            if let breakdown {
                                HStack(spacing: 4) {
                                    ForEach(breakdown.dice) { die in
                                        Text("\(die.faceValue)")
                                            .font(ArcaneTypography.microRune)
                                            .foregroundStyle(die.isDropped ? theme.mutedText : theme.brassBrightHighlight)
                                            .strikethrough(die.isDropped)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(theme.cardSurface)
                                            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                                    }
                                }
                            }
                        }

                        Spacer()

                        Text("\(attr.score)")
                            .font(ArcaneTypography.numericMedium)
                            .foregroundStyle(theme.brassBrightHighlight)

                        Button {
                            viewModel.rerollAttributeSlot(at: idx)
                        } label: {
                            Image(systemName: "arrow.clockwise.circle.fill")
                                .font(.system(size: 20))
                                .foregroundStyle(theme.brassPrimary)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("characterBuilder.rerollSlot.\(attr.key)")
                    }
                    .padding(10)
                    .background(theme.inputSlotBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
            }
        }
    }

    private func combatHPAndBaseStatsCard(strategy: any IRulesetStrategy) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("生命值与基础战斗微调", subtitle: "也可手动覆盖由属性推导的数值")
                ArcaneStepper(title: "最大生命值 Max HP", value: $viewModel.maxHP, range: 1...999)
                    .onChange(of: viewModel.maxHP) { _, newMax in
                        if !viewModel.isEditing {
                            viewModel.currentHP = newMax
                        } else if viewModel.currentHP > newMax {
                            viewModel.currentHP = newMax
                        }
                    }
                ArcaneStepper(title: "当前生命值 Current HP", value: $viewModel.currentHP, range: 0...max(1, viewModel.maxHP))
                ArcaneStepper(title: strategy.defenseTerm, value: $viewModel.armorOrDefense, range: 0...99)
                ArcaneStepper(title: "先攻加值", value: $viewModel.initiativeBonus, range: -10...30)
            }
        }
    }
}

/// 【职责说明】：第 3 步技能、豁免、被动感知与语言/工具熟练校验面板。
/// 【设计模式】：MVVM Subview。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct BuilderSkillsAndSavesStepView: View {
    @Environment(\.arcaneTheme) private var theme
    @Bindable public var viewModel: CharacterBuilderViewModel

    public init(viewModel: CharacterBuilderViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        let quota = viewModel.skillQuotaValidation
        let passives = viewModel.passiveScores
        let computedSkills = viewModel.computedSkills
        let computedSaves = viewModel.computedSavingThrows

        VStack(spacing: ArcaneMetrics.spacingM) {
            // 被动感知与校验条
            ArcaneCard(padding: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    ArcaneSectionHeader("被动感知与配额校验", subtitle: quota.message)
                    HStack(spacing: 10) {
                        ArcaneStatBadge(
                            title: "被动察觉",
                            scoreText: "\(passives.perception)",
                            evaluationText: "10+察觉",
                            isHighlighted: true
                        )
                        ArcaneStatBadge(
                            title: "被动洞察",
                            scoreText: "\(passives.insight)",
                            evaluationText: "10+洞察"
                        )
                        ArcaneStatBadge(
                            title: "熟练加值",
                            scoreText: "+\(viewModel.currentStrategy.proficiencyBonus(forLevel: viewModel.levelOrTier))",
                            evaluationText: "Lv.\(viewModel.levelOrTier)"
                        )
                    }
                }
            }

            // 豁免检定面板
            ArcaneCard(padding: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    ArcaneSectionHeader("属性豁免检定", subtitle: "点击切换是否拥有该项豁免熟练")
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(Array(viewModel.savingThrows.enumerated()), id: \.element.id) { idx, st in
                            let computed = computedSaves.first { $0.id == st.id }
                            Button {
                                viewModel.toggleSavingThrow(at: idx)
                            } label: {
                                HStack {
                                    Image(systemName: st.isProficient ? "checkmark.diamond.fill" : "diamond")
                                        .foregroundStyle(st.isProficient ? theme.brassBrightHighlight : theme.mutedText)
                                    Text(st.label)
                                        .font(ArcaneTypography.captionNote.weight(.medium))
                                        .foregroundStyle(theme.primaryText)
                                    Spacer()
                                    Text(computed?.formattedBonus ?? "+0")
                                        .font(ArcaneTypography.numericSmall)
                                        .foregroundStyle(st.isProficient ? theme.brassBrightHighlight : theme.secondaryText)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(theme.inputSlotBackground)
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .stroke(st.isProficient ? theme.brassPrimary.opacity(0.65) : theme.brassBorderStroke.opacity(0.25), lineWidth: 1)
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("characterBuilder.saveThrow.\(st.attributeKey)")
                        }
                    }
                }
            }

            // 技能熟练与专精
            ArcaneCard(padding: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    ArcaneSectionHeader("技能与专精阶梯", subtitle: "点击右侧徽标循环切换：常规 → 熟练(×1) → 专精(×2)")

                    ForEach(Array(viewModel.skills.enumerated()), id: \.element.id) { idx, skill in
                        let computed = computedSkills.first { $0.id == skill.id }
                        HStack(spacing: 8) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(skill.name)
                                    .font(ArcaneTypography.captionNote.weight(.semibold))
                                    .foregroundStyle(theme.primaryText)
                                Text("关联 \(skill.governingAttributeKey)")
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(theme.mutedText)
                            }
                            Spacer()

                            Button {
                                viewModel.cycleSkillProficiency(at: idx)
                            } label: {
                                let rankLabel = skill.proficiencyRank == 2 ? "专精 ×2" : (skill.proficiencyRank == 1 ? "熟练 ×1" : "未熟练")
                                let rankColor = skill.proficiencyRank == 2 ? theme.candleAccent : (skill.proficiencyRank == 1 ? theme.emeraldSuccess : theme.mutedText)
                                HStack(spacing: 6) {
                                    Text(rankLabel)
                                        .font(ArcaneTypography.microRune)
                                    Text(computed?.formattedBonus ?? "+0")
                                        .font(ArcaneTypography.numericSmall)
                                }
                                .foregroundStyle(rankColor)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(rankColor.opacity(0.14))
                                .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("characterBuilder.skillRank.\(idx)")
                        }
                        .padding(8)
                        .background(theme.inputSlotBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }

                    HStack(spacing: 8) {
                        ArcaneTextField(
                            label: "",
                            placeholder: "追加自订技能名...",
                            text: $viewModel.customSkillDraft
                        )
                        ArcaneButton("添加", systemImage: "plus", variant: .parchmentSecondary, compact: true) {
                            viewModel.addCustomSkill()
                        }
                    }
                }
            }

            // 语言与仪具熟练
            ArcaneCard(padding: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    ArcaneSectionHeader("掌握语言与仪具熟练")
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(viewModel.proficiencies.languages, id: \.self) { lang in
                                ArcaneChipTag(lang, systemImage: "xmark", tintColor: theme.astralIndigo, isSelected: true) {
                                    viewModel.removeLanguage(lang)
                                }
                            }
                        }
                    }
                    HStack(spacing: 8) {
                        ArcaneTextField(label: "", placeholder: "新增掌握语言...", text: $viewModel.customLanguageDraft)
                        ArcaneButton("加语言", variant: .ghostOutline, compact: true) {
                            viewModel.addLanguage()
                        }
                    }

                    ArcaneDivider()

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(viewModel.proficiencies.toolProficiencies, id: \.self) { tool in
                                ArcaneChipTag(tool, systemImage: "xmark", tintColor: theme.brassPrimary, isSelected: true) {
                                    viewModel.removeToolProficiency(tool)
                                }
                            }
                        }
                    }
                    HStack(spacing: 8) {
                        ArcaneTextField(label: "", placeholder: "新增仪具/工具熟练...", text: $viewModel.customToolDraft)
                        ArcaneButton("加仪具", variant: .ghostOutline, compact: true) {
                            viewModel.addToolProficiency()
                        }
                    }
                }
            }
        }
    }
}
