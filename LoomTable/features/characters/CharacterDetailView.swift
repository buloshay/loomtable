//
//  CharacterDetailView.swift
//  LoomTable
//
//  【职责说明】：渲染完整的羊皮纸角色卡视图（实时可撤销 HP 调节面板、策略属性格、资源池、技能、特性与人物传记）。
//  【设计模式】：纯粹渲染视图 (Pure View)。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import SwiftUI

/// 【职责说明】：角色卡详情视图。
/// 【设计模式】：MVVM View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CharacterDetailView: View {
    @Environment(\.arcaneTheme) private var theme
    @State private var viewModel: CharacterDetailViewModel
    private let container: AppContainer
    private let onPopBack: @MainActor () -> Void

    public init(characterId: UUID, container: AppContainer, onPopBack: @escaping @MainActor () -> Void) {
        self.container = container
        self.onPopBack = onPopBack
        self._viewModel = State(initialValue: CharacterDetailViewModel(characterId: characterId, container: container))
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(
                title: viewModel.character?.name ?? "角色卡",
                subtitle: viewModel.character?.archetypeOrClass,
                onBack: onPopBack
            ) {
                HStack(spacing: 8) {
                    ArcaneButton("编辑", systemImage: "pencil", variant: .parchmentSecondary, compact: true) {
                        viewModel.openEdit()
                    }
                    .accessibilityIdentifier("characterDetail.editButton")

                    Button {
                        viewModel.requestDelete(onDeletedPop: onPopBack)
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(theme.waxSealCrimson)
                            .frame(width: 34, height: 34)
                            .background(theme.cardSurface)
                            .clipShape(Circle())
                            .overlay {
                                Circle().stroke(theme.waxSealCrimson.opacity(0.6), lineWidth: 1)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("characterDetail.deleteButton")
                }
            }

            if let char = viewModel.character {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: ArcaneMetrics.spacingM) {
                        headerCard(char)
                        combatAndHPPanel(char)
                        attributesGrid(char)
                        if !char.resourcePools.isEmpty {
                            resourcePoolsCard(char)
                        }
                        CharacterEquipmentAndAttacksCard(character: char, viewModel: viewModel)
                        if !char.spellbook.knownSpells.isEmpty || !char.spellbook.slotPools.isEmpty {
                            CharacterSpellbookInteractiveCard(character: char, viewModel: viewModel)
                        }
                        if !char.traits.isEmpty || !char.skills.isEmpty || !char.savingThrows.isEmpty || !char.selectedFeats.isEmpty {
                            skillsAndTraitsCard(char)
                        }
                        CharacterCampaignAssignmentCard(character: char, viewModel: viewModel)
                        narrativeAndGearCard(char)
                    }
                    .padding(.horizontal, ArcaneMetrics.spacingM)
                    .padding(.top, ArcaneMetrics.spacingM)
                    .padding(.bottom, 120)
                }
            } else {
                ArcaneEmptyState(
                    title: "角色卡已移除",
                    message: "可通过底部撤销条还原此角色，或返回角色阁。",
                    dieKind: .d12
                )
                .padding()
                Spacer()
            }
        }
        .navigationBarBackButtonHidden(true)
        .arcaneBackdrop(starSeed: 217, showStarMap: true)
    }

    private func headerCard(_ char: Character) -> some View {
        let accent = Color(hex: char.accentHex)
        let strategy = viewModel.rulesetStrategy

        return ArcaneCard(accentColor: accent, showContourBackdrop: true, contourSeed: 401, showCandleGlow: true) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 14) {
                    ProceduralHeraldryCanvas(config: char.resolvedHeraldry, showMottoRibbon: false)
                        .frame(width: 66, height: 66)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(char.name)
                            .font(ArcaneTypography.pageTitle)
                            .foregroundStyle(theme.primaryText)
                        if !char.epithet.isEmpty {
                            Text(char.epithet)
                                .font(ArcaneTypography.captionNote.weight(.semibold))
                                .foregroundStyle(theme.brassBrightHighlight)
                        }
                        Text("\(char.ancestryOrOrigin) · \(char.archetypeOrClass)\(char.subclassOrSpecialty.isEmpty ? "" : " (\(char.subclassOrSpecialty))") · \(strategy.tierTerm) \(char.levelOrTier)")
                            .font(ArcaneTypography.captionNote)
                            .foregroundStyle(theme.secondaryText)
                    }
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ArcaneChipTag(char.rulesetKind.shortBadge, tintColor: theme.brassPrimary)
                        if let campaign = viewModel.linkedCampaign {
                            ArcaneChipTag(campaign.title, systemImage: "book.closed", tintColor: theme.emeraldSuccess)
                        } else {
                            ArcaneChipTag("通用常备角色", tintColor: theme.mutedText)
                        }
                        if !char.playerName.isEmpty {
                            ArcaneChipTag("PL: \(char.playerName)", tintColor: theme.astralIndigo)
                        }
                        if CharacterProgressionEngine.canLevelUpByXP(character: char) {
                            ArcaneChipTag("经验已满可升级", systemImage: "arrow.up.circle.fill", tintColor: theme.candleAccent, isSelected: true)
                        }
                    }
                }

                // 快捷仪轨行动条（短休/长休、晋升升级、单页长图导出）
                HStack(spacing: 8) {
                    ArcaneButton("休整", systemImage: "flame", variant: .parchmentSecondary, compact: true) {
                        viewModel.openRestSheet()
                    }
                    .accessibilityIdentifier("characterDetail.openRestSheetButton")

                    ArcaneButton("升级", systemImage: "arrow.up.circle", variant: .parchmentSecondary, compact: true) {
                        viewModel.openLevelUpSheet()
                    }
                    .accessibilityIdentifier("characterDetail.levelUpButton")

                    ArcaneButton("全景导出", systemImage: "doc.richtext", variant: .brassPrimary, compact: true) {
                        viewModel.openFullSheetPoster()
                    }
                    .accessibilityIdentifier("characterDetail.fullSheetButton")
                }
            }
        }
    }

    private func combatAndHPPanel(_ char: Character) -> some View {
        let strategy = viewModel.rulesetStrategy
        return ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 14) {
                ArcaneSectionHeader("战备与生命状态") {
                    ArcaneButton("长休回满", systemImage: "moon.zzz", variant: .parchmentSecondary, compact: true) {
                        viewModel.restoreFullRest()
                    }
                    .accessibilityIdentifier("characterDetail.restButton")
                }

                ArcaneHealthBar(currentHP: char.currentHP, maxHP: char.maxHP, temporaryHP: char.temporaryHP)

                // 实时可撤销 HP 调节按钮组
                HStack(spacing: 8) {
                    hpDeltaButton("-5", delta: -5, isDamage: true)
                    hpDeltaButton("-1", delta: -1, isDamage: true)
                    hpDeltaButton("+1", delta: 1, isDamage: false)
                    hpDeltaButton("+5", delta: 5, isDamage: false)
                }

                HStack(spacing: 8) {
                    ArcaneStatBadge(title: strategy.defenseTerm, scoreText: "\(char.armorOrDefense)", evaluationText: "防护")
                    ArcaneStatBadge(
                        title: "先攻加值",
                        scoreText: char.initiativeBonus >= 0 ? "+\(char.initiativeBonus)" : "\(char.initiativeBonus)",
                        evaluationText: "顺位"
                    )
                    ArcaneStatBadge(title: "移动力", scoreText: "\(char.speedOrMobility)", evaluationText: "尺/步")
                }

                // 临时护盾与生命骰实时调控
                HStack(spacing: 8) {
                    Text("临时护盾: \(char.temporaryHP)")
                        .font(ArcaneTypography.captionNote.weight(.semibold))
                        .foregroundStyle(theme.astralIndigo)
                    Spacer()
                    ArcaneButton("-1 盾", variant: .ghostOutline, compact: true) {
                        viewModel.adjustTemporaryHP(by: -1)
                    }
                    ArcaneButton("+5 盾", variant: .parchmentSecondary, compact: true) {
                        viewModel.adjustTemporaryHP(by: 5)
                    }
                }

                let remDice = char.vitality.remainingHitDice(forLevel: char.levelOrTier)
                HStack {
                    Text("生命骰 \(remDice)/\(char.levelOrTier) (\(char.vitality.hitDieKind.label))")
                        .font(ArcaneTypography.microRune)
                        .foregroundStyle(theme.secondaryText)
                    Spacer()
                    if !char.vitality.lastRestSummary.isEmpty {
                        Text(char.vitality.lastRestSummary)
                            .font(ArcaneTypography.microRune)
                            .foregroundStyle(theme.mutedText)
                            .lineLimit(1)
                    }
                }

                // 濒死时展示死亡豁免三格计数器
                if char.isDowned || char.vitality.deathSaveSuccesses > 0 || char.vitality.deathSaveFailures > 0 {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("死亡豁免检定")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.waxSealCrimson)
                            Spacer()
                            ArcaneButton("成功+1", variant: .parchmentSecondary, compact: true) {
                                viewModel.recordDeathSave(success: true)
                            }
                            ArcaneButton("失败+1", variant: .crimsonDestructive, compact: true) {
                                viewModel.recordDeathSave(success: false)
                            }
                        }
                        Text("成功 \(char.vitality.deathSaveSuccesses)/3 · 失败 \(char.vitality.deathSaveFailures)/3")
                            .font(ArcaneTypography.numericSmall)
                            .foregroundStyle(theme.primaryText)
                    }
                    .padding(10)
                    .background(theme.waxSealCrimson.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
            }
        }
    }

    private func hpDeltaButton(_ title: String, delta: Int, isDamage: Bool) -> some View {
        Button {
            viewModel.adjustHP(by: delta)
        } label: {
            Text(title)
                .font(ArcaneTypography.numericSmall)
                .foregroundStyle(isDamage ? theme.waxSealCrimson : theme.emeraldSuccess)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background((isDamage ? theme.waxSealCrimson : theme.emeraldSuccess).opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke((isDamage ? theme.waxSealCrimson : theme.emeraldSuccess).opacity(0.45), lineWidth: 1)
                }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("characterDetail.hpDelta.\(title)")
    }

    private func attributesGrid(_ char: Character) -> some View {
        let strategy = viewModel.rulesetStrategy
        return ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                ArcaneSectionHeader("核心属性矩阵", subtitle: "由 \(strategy.title) 策略动态推演修正值")
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(char.attributes) { attr in
                        ArcaneStatBadge(
                            title: "\(attr.label) (\(attr.key))",
                            scoreText: "\(attr.effectiveScore)",
                            evaluationText: strategy.formatAttributeEvaluation(for: attr),
                            isHighlighted: attr.isPrimary
                        )
                    }
                }
            }
        }
    }

    private func resourcePoolsCard(_ char: Character) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("职业资源与星矩槽位")
                ForEach(char.resourcePools) { pool in
                    HStack(spacing: 8) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(pool.name)
                                .font(ArcaneTypography.bodyNarrative.weight(.semibold))
                                .foregroundStyle(theme.primaryText)
                            Text(pool.recoveryCadence)
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.mutedText)
                        }
                        Spacer()
                        Button {
                            viewModel.adjustResourcePool(id: pool.id, delta: -1)
                        } label: {
                            Image(systemName: "minus.circle")
                                .foregroundStyle(theme.secondaryText)
                        }
                        .buttonStyle(.plain)

                        Text("\(pool.currentValue) / \(pool.maximumValue)")
                            .font(ArcaneTypography.numericMedium)
                            .foregroundStyle(theme.brassBrightHighlight)

                        Button {
                            viewModel.adjustResourcePool(id: pool.id, delta: 1)
                        } label: {
                            Image(systemName: "plus.circle")
                                .foregroundStyle(theme.brassPrimary)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(10)
                    .background(theme.inputSlotBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
            }
        }
    }

    private func skillsAndTraitsCard(_ char: Character) -> some View {
        let strategy = viewModel.rulesetStrategy
        let computedSkills = CharacterCombatCalculator.computeSkills(for: char, strategy: strategy)
        let computedSaves = CharacterCombatCalculator.computeSavingThrows(for: char, strategy: strategy)
        let passives = CharacterCombatCalculator.passiveScores(for: char, strategy: strategy)

        return ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                if !computedSaves.isEmpty {
                    ArcaneSectionHeader("豁免检定与被动感知", subtitle: "被动察觉 \(passives.perception) · 被动洞察 \(passives.insight)")
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                        ForEach(computedSaves) { save in
                            Button {
                                let bonus = save.totalBonus
                                let expr = bonus >= 0 ? "1d20+\(bonus)" : "1d20\(bonus)"
                                viewModel.openQuickDice(
                                    label: "\(save.name)",
                                    expression: expr,
                                    sceneTag: "豁免检定",
                                    traces: [DiceModifierTrace(label: save.name, value: bonus, category: .attribute)]
                                )
                            } label: {
                                HStack {
                                    Text(save.isProficient ? "◆ \(save.name)" : "◇ \(save.name)")
                                        .font(ArcaneTypography.microRune)
                                        .foregroundStyle(save.isProficient ? theme.primaryText : theme.mutedText)
                                    Spacer()
                                    Text(save.formattedBonus)
                                        .font(ArcaneTypography.numericSmall)
                                        .foregroundStyle(save.isProficient ? theme.brassBrightHighlight : theme.secondaryText)
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 6)
                                .background(theme.inputSlotBackground)
                                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                if !computedSkills.isEmpty {
                    ArcaneDivider()
                    ArcaneSectionHeader("专精技能", subtitle: "点击技能行可直接唤醒骰盘检定")
                    ForEach(computedSkills) { skill in
                        Button {
                            let expr: String
                            if char.rulesetKind == .eldritchMystery {
                                expr = "1d100"
                            } else {
                                expr = skill.totalBonus >= 0 ? "1d20+\(skill.totalBonus)" : "1d20\(skill.totalBonus)"
                            }
                            viewModel.openQuickDice(
                                label: "\(skill.name) 检定",
                                expression: expr,
                                sceneTag: "技能检定",
                                traces: [DiceModifierTrace(label: skill.name, value: skill.totalBonus, category: .proficiency)]
                            )
                        } label: {
                            HStack {
                                Text(skill.name)
                                    .font(ArcaneTypography.captionNote.weight(.medium))
                                    .foregroundStyle(theme.primaryText)
                                Spacer()
                                let rankLabel = skill.isExpertise ? "专精 ×2" : (skill.isProficient ? "熟练" : "常规")
                                ArcaneChipTag("\(skill.governingKey) · \(rankLabel) (\(skill.formattedBonus))", tintColor: skill.isProficient ? theme.emeraldSuccess : theme.mutedText)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }

                if !char.selectedFeats.isEmpty {
                    ArcaneDivider()
                    ArcaneSectionHeader("已习得专长")
                    ForEach(char.selectedFeats) { feat in
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text(feat.title)
                                    .font(ArcaneTypography.captionNote.weight(.bold))
                                    .foregroundStyle(theme.emeraldSuccess)
                                Spacer()
                                ArcaneChipTag("Lv.\(feat.acquiredAtLevel) · \(feat.categoryLabel)", tintColor: theme.emeraldSuccess)
                            }
                            Text(feat.summary)
                                .font(ArcaneTypography.captionNote)
                                .foregroundStyle(theme.secondaryText)
                        }
                        .padding(10)
                        .background(theme.inputSlotBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                }

                if !char.traits.isEmpty {
                    ArcaneDivider()
                    ArcaneSectionHeader("特性与职业秘技")
                    ForEach(char.traits) { trait in
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text(trait.title)
                                    .font(ArcaneTypography.captionNote.weight(.bold))
                                    .foregroundStyle(theme.brassBrightHighlight)
                                Spacer()
                                ArcaneChipTag(trait.sourceTag)
                            }
                            Text(trait.detail)
                                .font(ArcaneTypography.captionNote)
                                .foregroundStyle(theme.secondaryText)
                        }
                        .padding(10)
                        .background(theme.inputSlotBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                }
            }
        }
    }

    private func narrativeAndGearCard(_ char: Character) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("行囊装备与人物卷宗")

                detailBlock(title: "随身装备", content: char.equipmentSummary)
                detailBlock(title: "人物传记", content: char.backstory)
                detailBlock(title: "性格举止", content: char.personalityTraits)
                detailBlock(title: "信条与牵挂", content: [char.ideals, char.bonds].filter { !$0.isEmpty }.joined(separator: " · "))
                detailBlock(title: "性格弱点", content: char.flaws)
            }
        }
    }

    @ViewBuilder
    private func detailBlock(title: String, content: String) -> some View {
        if !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(ArcaneTypography.microRune)
                    .foregroundStyle(theme.brassPrimary)
                Text(content)
                    .font(ArcaneTypography.captionNote)
                    .foregroundStyle(theme.secondaryText)
                    .lineSpacing(3)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(theme.inputSlotBackground)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
    }
}
