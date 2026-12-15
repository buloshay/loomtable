//
//  CharacterDetailSubpanels.swift
//  LoomTable
//
//  【职责说明】：拆分角色卡详情页中的深度交互子面板（兵器攻势与AC分解、穿戴行囊管理、可施法与升阶法术书、豁免/技能/专长面板及战役编组）。
//  【设计模式】：组合子视图 (Composed Subviews)。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸非标设计规范。
//

import SwiftUI

/// 【职责说明】：渲染角色护甲等级分解、武器自动攻击面板与穿戴/收纳快捷切换列表。
/// 【设计模式】：MVVM Subview。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CharacterEquipmentAndAttacksCard: View {
    @Environment(\.arcaneTheme) private var theme
    public let character: Character
    @Bindable public var viewModel: CharacterDetailViewModel

    public init(character: Character, viewModel: CharacterDetailViewModel) {
        self.character = character
        self.viewModel = viewModel
    }

    public var body: some View {
        let strategy = viewModel.rulesetStrategy
        let ac = CharacterCombatCalculator.calculateArmorClass(for: character, strategy: strategy)
        let attacks = CharacterCombatCalculator.deriveWeaponAttacks(for: character, strategy: strategy)
        let enc = CharacterCombatCalculator.calculateEncumbrance(for: character)

        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                ArcaneSectionHeader("兵器攻势与防护行囊", subtitle: ac.formulaDescription)

                if let warn = ac.strengthRequirementWarning {
                    Text("⚠️ \(warn)")
                        .font(ArcaneTypography.microRune)
                        .foregroundStyle(theme.waxSealCrimson)
                }

                if !attacks.isEmpty {
                    ForEach(attacks) { atk in
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(atk.weaponName)
                                    .font(ArcaneTypography.captionNote.weight(.bold))
                                    .foregroundStyle(theme.primaryText)
                                Text("\(atk.governingAttributeKey) · \(atk.isProficient ? "已熟练" : "未熟练") · \(atk.propertiesSummary)")
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(theme.mutedText)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 4) {
                                HStack(spacing: 6) {
                                    Button {
                                        viewModel.openQuickDice(
                                            label: "\(atk.weaponName) · 命中",
                                            expression: atk.attackRollExpression,
                                            sceneTag: "武器命中",
                                            traces: [
                                                DiceModifierTrace(
                                                    label: "\(atk.governingAttributeKey)\(atk.isProficient ? "+熟练" : "")",
                                                    value: atk.attackBonus,
                                                    category: .equipment
                                                )
                                            ]
                                        )
                                    } label: {
                                        Text("命中 \(atk.formattedAttackBonus) 🎲")
                                            .font(ArcaneTypography.numericSmall)
                                            .foregroundStyle(theme.brassBrightHighlight)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 3)
                                            .background(theme.brassPrimary.opacity(0.16))
                                            .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)

                                    Button {
                                        viewModel.openQuickDice(
                                            label: "\(atk.weaponName) · 伤害",
                                            expression: atk.damageRollExpression,
                                            sceneTag: "武器伤害",
                                            traces: atk.damageBonus != 0 ? [
                                                DiceModifierTrace(label: atk.governingAttributeKey, value: atk.damageBonus, category: .attribute)
                                            ] : []
                                        )
                                    } label: {
                                        Text("\(atk.formattedDamageExpression) ⚔️")
                                            .font(ArcaneTypography.microRune)
                                            .foregroundStyle(theme.emeraldSuccess)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 3)
                                            .background(theme.emeraldSuccess.opacity(0.15))
                                            .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .padding(10)
                        .background(theme.inputSlotBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                }

                if !character.equipmentItems.isEmpty {
                    ArcaneEncumbranceBar(report: enc)

                    ForEach(character.equipmentItems) { item in
                        HStack(spacing: 10) {
                            Button {
                                viewModel.toggleEquipItem(id: item.id)
                            } label: {
                                Image(systemName: item.isEquipped ? "checkmark.shield.fill" : "archivebox")
                                    .font(.system(size: 16))
                                    .foregroundStyle(item.isEquipped ? theme.emeraldSuccess : theme.mutedText)
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("characterDetail.equipToggle.\(item.name)")

                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.name)
                                    .font(ArcaneTypography.captionNote.weight(.semibold))
                                    .foregroundStyle(theme.primaryText)
                                Text("\(item.slotKind.displayName) ×\(item.quantity) · \(String(format: "%.1f", item.totalWeight)) 磅 · \(item.isEquipped ? "已穿戴" : "背包中")")
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(theme.mutedText)
                            }
                            Spacer()
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(theme.inputSlotBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                } else if !character.equipmentSummary.isEmpty {
                    Text(character.equipmentSummary)
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.secondaryText)
                }
            }
        }
    }
}

/// 【职责说明】：渲染角色法术书、晶槽法术位、专注条及交互式施法（含高环升阶环阶选择）面板。
/// 【设计模式】：MVVM Subview。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CharacterSpellbookInteractiveCard: View {
    @Environment(\.arcaneTheme) private var theme
    public let character: Character
    @Bindable public var viewModel: CharacterDetailViewModel

    @State private var selectedUpcastSpell: CharacterSpellEntry? = nil

    public init(character: Character, viewModel: CharacterDetailViewModel) {
        self.character = character
        self.viewModel = viewModel
    }

    public var body: some View {
        let spellbook = character.spellbook
        let strategy = viewModel.rulesetStrategy
        let metrics = CharacterCombatCalculator.spellcastingMetrics(for: character, strategy: strategy)

        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                ArcaneSectionHeader(
                    "奥术法典与法术位",
                    subtitle: metrics.map { "豁免 DC \($0.saveDC) · 法术攻击 +\($0.spellAttackBonus)" } ?? spellbook.castingStyleLabel
                )

                if let activeConcentration = spellbook.activeConcentrationSpell {
                    HStack(spacing: 8) {
                        Image(systemName: "sparkles")
                            .foregroundStyle(theme.candleAccent)
                        Text("专注维持中：《\(activeConcentration.name)》")
                            .font(ArcaneTypography.captionNote.weight(.semibold))
                            .foregroundStyle(theme.primaryText)
                        Spacer()
                        ArcaneButton("解除专注", variant: .ghostOutline, compact: true) {
                            viewModel.dropConcentration()
                        }
                        .accessibilityIdentifier("characterDetail.dropConcentrationButton")
                    }
                    .padding(10)
                    .background(theme.candleAccent.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(theme.candleAccent.opacity(0.5), lineWidth: 1)
                    }
                }

                if !spellbook.slotPools.isEmpty {
                    ForEach(spellbook.slotPools) { pool in
                        ArcaneSpellSlotRow(pool: pool)
                    }
                }

                if !spellbook.knownSpells.isEmpty {
                    ArcaneDivider()
                    ForEach(spellbook.knownSpells) { spell in
                        let availCircles = SpellcastingEngine.availableCircles(for: spell, in: spellbook)
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 8) {
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(spell.name)
                                            .font(ArcaneTypography.captionNote.weight(.bold))
                                            .foregroundStyle(theme.primaryText)
                                        ArcaneChipTag(spell.circle == 0 ? "戏法" : "\(spell.circle)环", tintColor: Color(hex: spell.school.accentHex))
                                        if spell.requiresConcentration {
                                            ArcaneChipTag("专注", tintColor: theme.candleAccent)
                                        }
                                    }
                                    Text("\(spell.castingTime) · \(spell.rangeText)\(spell.baseDiceExpression.map { " · \($0)" } ?? "")")
                                        .font(ArcaneTypography.microRune)
                                        .foregroundStyle(theme.mutedText)
                                }

                                Spacer()

                                if spell.circle == 0 {
                                    ArcaneButton("施放", variant: .parchmentSecondary, compact: true) {
                                        viewModel.castSpell(spell, atCircle: 0)
                                    }
                                    .accessibilityIdentifier("characterDetail.castSpell.\(spell.spellId)")
                                } else {
                                    if spell.isRitual {
                                        ArcaneButton("仪式", variant: .ghostOutline, compact: true) {
                                            viewModel.castSpell(spell, atCircle: spell.circle, asRitual: true)
                                        }
                                    }
                                    if availCircles.count > 1 {
                                        ArcaneButton("升阶/施法", variant: .brassPrimary, compact: true) {
                                            selectedUpcastSpell = spell
                                        }
                                        .accessibilityIdentifier("characterDetail.castSpell.\(spell.spellId)")
                                    } else if let onlyCircle = availCircles.first {
                                        ArcaneButton("施法(\(onlyCircle)环)", variant: .brassPrimary, compact: true) {
                                            viewModel.castSpell(spell, atCircle: onlyCircle)
                                        }
                                        .accessibilityIdentifier("characterDetail.castSpell.\(spell.spellId)")
                                    } else {
                                        ArcaneChipTag("无槽位", tintColor: theme.waxSealCrimson)
                                    }
                                }
                            }

                            Text(spell.summary)
                                .font(.system(size: 11))
                                .foregroundStyle(theme.secondaryText)
                        }
                        .padding(10)
                        .background(theme.inputSlotBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                }
            }
        }
        .sheet(item: $selectedUpcastSpell) { spell in
            SpellUpcastPickerSheet(
                spell: spell,
                availableCircles: SpellcastingEngine.availableCircles(for: spell, in: spellbook)
            ) { circle in
                viewModel.castSpell(spell, atCircle: circle)
                selectedUpcastSpell = nil
            }
            .environment(\.arcaneTheme, theme)
        }
    }
}

/// 【职责说明】：高环升阶施法选择弹窗，实时展示每升一环的效应骰子变化。
/// 【设计模式】：独立选择器模态视图。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SpellUpcastPickerSheet: View {
    @Environment(\.arcaneTheme) private var theme
    @Environment(\.dismiss) private var dismiss
    public let spell: CharacterSpellEntry
    public let availableCircles: [Int]
    public let onCast: (Int) -> Void

    public init(spell: CharacterSpellEntry, availableCircles: [Int], onCast: @escaping (Int) -> Void) {
        self.spell = spell
        self.availableCircles = availableCircles
        self.onCast = onCast
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(title: "择环施法 · \(spell.name)", subtitle: "基础 \(spell.circle) 环 · \(spell.school.displayName)") {
                ArcaneButton("取消", variant: .ghostOutline, compact: true) {
                    dismiss()
                }
            }
            ScrollView {
                VStack(spacing: 12) {
                    if !spell.upcastRuleText.isEmpty {
                        ArcaneCard(padding: 12) {
                            Text("升阶法则：\(spell.upcastRuleText)")
                                .font(ArcaneTypography.captionNote)
                                .foregroundStyle(theme.brassBrightHighlight)
                        }
                    }

                    ForEach(availableCircles, id: \.self) { circle in
                        let expr = spell.resolvedDiceExpression(atCircle: circle)
                        ArcaneButton(
                            expr.map { "以 \(circle) 环法术位施放（效应 \($0)）" } ?? "以 \(circle) 环法术位施放",
                            systemImage: "sparkles",
                            variant: circle == spell.circle ? .parchmentSecondary : .brassPrimary,
                            fullWidth: true
                        ) {
                            onCast(circle)
                            dismiss()
                        }
                    }
                }
                .padding(ArcaneMetrics.spacingM)
            }
        }
        .arcaneBackdrop(starSeed: 389, showStarMap: true)
    }
}

/// 【职责说明】：战役归属快速调整面板，支持直接在角色详情页加入、切换或退出战役（可撤销）。
/// 【设计模式】：MVVM Subview。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CharacterCampaignAssignmentCard: View {
    @Environment(\.arcaneTheme) private var theme
    public let character: Character
    @Bindable public var viewModel: CharacterDetailViewModel

    public init(character: Character, viewModel: CharacterDetailViewModel) {
        self.character = character
        self.viewModel = viewModel
    }

    public var body: some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("战役编组与席位归属", subtitle: "随时将该角色转入或移出任一战役")
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ArcaneChipTag("通用常备角色库", isSelected: character.campaignId == nil) {
                            viewModel.assignCampaign(nil)
                        }
                        ForEach(viewModel.allCampaigns) { campaign in
                            ArcaneChipTag(
                                campaign.title,
                                tintColor: theme.emeraldSuccess,
                                isSelected: character.campaignId == campaign.id
                            ) {
                                viewModel.assignCampaign(campaign)
                            }
                        }
                    }
                }
            }
        }
    }
}
