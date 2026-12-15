//
//  BuilderFeatsAndEquipmentStepView.swift
//  LoomTable
//
//  【职责说明】：角色构建工作台第 4 步（30 项专长先决条件校验与选取）与第 5 步（97 件原创装备目录选购、穿戴切换、负重统计与攻防自动推演）。
//  【设计模式】：纯粹渲染视图 (Pure View)。
//  【设计原则】：遵循单一职责原则 (SRP) 与非标星图羊皮纸设计规范。
//

import SwiftUI

/// 【职责说明】：第 4 步专长与天赋选取视图（含先决条件实时校验反馈）。
/// 【设计模式】：MVVM Subview。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct BuilderFeatsStepView: View {
    @Environment(\.arcaneTheme) private var theme
    @Bindable public var viewModel: CharacterBuilderViewModel

    public init(viewModel: CharacterBuilderViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        VStack(spacing: ArcaneMetrics.spacingM) {
            if !viewModel.selectedFeats.isEmpty {
                ArcaneCard(padding: 14) {
                    VStack(alignment: .leading, spacing: 8) {
                        ArcaneSectionHeader("已习得专长（\(viewModel.selectedFeats.count)）")
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(viewModel.selectedFeats) { feat in
                                    ArcaneChipTag(feat.title, systemImage: "checkmark.seal.fill", tintColor: theme.emeraldSuccess, isSelected: true) {
                                        if let bp = FeatCatalog.feat(id: feat.featId) {
                                            viewModel.toggleFeat(bp)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            ArcaneCard(padding: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    ArcaneSectionHeader("专长典籍（\(FeatCatalog.allFeats.count) 项）", subtitle: "自动校验属性、等级与施法先决条件")
                    ArcaneTextField(
                        label: "",
                        placeholder: "检索专长名称或战术效果...",
                        text: $viewModel.featSearchQuery,
                        systemImage: "magnifyingglass"
                    )

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ArcaneChipTag("全部分类", isSelected: viewModel.featCategoryFilter == nil) {
                                viewModel.featCategoryFilter = nil
                            }
                            ForEach(FeatCategory.allCases) { cat in
                                ArcaneChipTag(cat.displayName, isSelected: viewModel.featCategoryFilter == cat) {
                                    viewModel.featCategoryFilter = (viewModel.featCategoryFilter == cat) ? nil : cat
                                }
                            }
                        }
                    }

                    ForEach(viewModel.filteredFeats) { feat in
                        let eval = viewModel.evaluateFeat(feat)
                        Button {
                            viewModel.toggleFeat(feat)
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(feat.title)
                                        .font(ArcaneTypography.cardTitle)
                                        .foregroundStyle(theme.primaryText)
                                    ArcaneChipTag(feat.category.displayName, tintColor: theme.brassPrimary)
                                    Spacer()
                                    if eval.isAlreadySelected {
                                        ArcaneChipTag("已习得", systemImage: "checkmark", tintColor: theme.emeraldSuccess, isSelected: true)
                                    } else if eval.isEligible {
                                        ArcaneChipTag("可选", tintColor: theme.brassBrightHighlight)
                                    } else {
                                        ArcaneChipTag("未达标", tintColor: theme.waxSealCrimson)
                                    }
                                }

                                Text(feat.tagline)
                                    .font(ArcaneTypography.captionNote.weight(.semibold))
                                    .foregroundStyle(theme.brassBrightHighlight)

                                Text(feat.summary)
                                    .font(ArcaneTypography.captionNote)
                                    .foregroundStyle(theme.secondaryText)
                                    .multilineTextAlignment(.leading)

                                if !eval.unmetReasons.isEmpty {
                                    Text("先决缺失：\(eval.unmetReasons.joined(separator: " · "))")
                                        .font(ArcaneTypography.microRune)
                                        .foregroundStyle(theme.waxSealCrimson)
                                }
                            }
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(eval.isAlreadySelected ? theme.cardElevatedSurface : theme.inputSlotBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(
                                        eval.isAlreadySelected
                                            ? theme.emeraldSuccess.opacity(0.8)
                                            : (eval.isEligible ? theme.brassBorderStroke.opacity(0.4) : theme.waxSealCrimson.opacity(0.35)),
                                        lineWidth: eval.isAlreadySelected ? 1.5 : 1.0
                                    )
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("characterBuilder.feat.\(feat.id)")
                    }
                }
            }
        }
    }
}

/// 【职责说明】：第 5 步装备、行囊、穿戴管理与实时攻防汇总视图。
/// 【设计模式】：MVVM Subview。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct BuilderEquipmentStepView: View {
    @Environment(\.arcaneTheme) private var theme
    @Bindable public var viewModel: CharacterBuilderViewModel

    public init(viewModel: CharacterBuilderViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        let acInfo = viewModel.acBreakdown
        let enc = viewModel.encumbranceReport
        let attacks = viewModel.derivedAttacks

        VStack(spacing: ArcaneMetrics.spacingM) {
            // 实时攻防自动汇总卡
            ArcaneCard(padding: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    ArcaneSectionHeader("攻防自动推演汇总", subtitle: acInfo.formulaDescription)

                    HStack(spacing: 10) {
                        ArcaneStatBadge(
                            title: "自动 AC",
                            scoreText: "\(acInfo.totalAC)",
                            evaluationText: acInfo.equippedArmorName ?? "无甲",
                            isHighlighted: true
                        )
                        ArcaneStatBadge(
                            title: "先攻加值",
                            scoreText: viewModel.initiativeBonus >= 0 ? "+\(viewModel.initiativeBonus)" : "\(viewModel.initiativeBonus)",
                            evaluationText: "敏捷+专长"
                        )
                        ArcaneStatBadge(
                            title: "可用武器",
                            scoreText: "\(attacks.count)",
                            evaluationText: "已持握"
                        )
                    }

                    if let warn = acInfo.strengthRequirementWarning {
                        Text("⚠️ \(warn)")
                            .font(ArcaneTypography.microRune)
                            .foregroundStyle(theme.waxSealCrimson)
                    }
                    if acInfo.stealthDisadvantage {
                        Text("提示：当前穿戴护甲对潜行检定造成劣势")
                            .font(ArcaneTypography.microRune)
                            .foregroundStyle(theme.candleAccent)
                    }

                    ArcaneEncumbranceBar(report: enc)

                    if !attacks.isEmpty {
                        ArcaneDivider()
                        ForEach(attacks) { atk in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(atk.weaponName)
                                        .font(ArcaneTypography.captionNote.weight(.bold))
                                        .foregroundStyle(theme.primaryText)
                                    Text("\(atk.governingAttributeKey) · \(atk.propertiesSummary)")
                                        .font(ArcaneTypography.microRune)
                                        .foregroundStyle(theme.mutedText)
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text("命中 \(atk.formattedAttackBonus)")
                                        .font(ArcaneTypography.numericSmall)
                                        .foregroundStyle(theme.brassBrightHighlight)
                                    Text(atk.formattedDamageExpression)
                                        .font(ArcaneTypography.microRune)
                                        .foregroundStyle(theme.emeraldSuccess)
                                }
                            }
                            .padding(8)
                            .background(theme.inputSlotBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }
                    }
                }
            }

            // 当前角色行囊
            ArcaneCard(padding: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    ArcaneSectionHeader("随身行囊与穿戴栏（\(viewModel.equipmentItems.count) 件）") {
                        if viewModel.selectedBlueprint != nil {
                            ArcaneButton("补全起始包", systemImage: "shippingbox.fill", variant: .parchmentSecondary, compact: true) {
                                viewModel.applyStarterEquipmentPack()
                            }
                        }
                    }

                    if viewModel.equipmentItems.isEmpty {
                        Text("行囊暂空，可从下方装备目录添加兵器、护甲或工具，或一键补全职业起始装备包。")
                            .font(ArcaneTypography.captionNote)
                            .foregroundStyle(theme.secondaryText)
                    } else {
                        ForEach(viewModel.equipmentItems) { item in
                            HStack(spacing: 8) {
                                Button {
                                    viewModel.toggleEquipItem(id: item.id)
                                } label: {
                                    Image(systemName: item.isEquipped ? "shield.checkered" : "backpack")
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundStyle(item.isEquipped ? theme.emeraldSuccess : theme.mutedText)
                                        .frame(width: 32, height: 32)
                                        .background(theme.cardSurface)
                                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("characterBuilder.equipToggle.\(item.name)")

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.name)
                                        .font(ArcaneTypography.captionNote.weight(.bold))
                                        .foregroundStyle(theme.primaryText)
                                    Text("\(item.slotKind.displayName) · \(item.isEquipped ? "已装备生效" : "背包收纳") · \(String(format: "%.1f", item.totalWeight)) 磅")
                                        .font(ArcaneTypography.microRune)
                                        .foregroundStyle(item.isEquipped ? theme.emeraldSuccess : theme.mutedText)
                                }

                                Spacer()

                                HStack(spacing: 6) {
                                    Button {
                                        viewModel.adjustEquipmentQuantity(id: item.id, delta: -1)
                                    } label: {
                                        Image(systemName: "minus.circle")
                                            .foregroundStyle(theme.secondaryText)
                                    }
                                    .buttonStyle(.plain)

                                    Text("×\(item.quantity)")
                                        .font(ArcaneTypography.numericSmall)
                                        .foregroundStyle(theme.primaryText)

                                    Button {
                                        viewModel.adjustEquipmentQuantity(id: item.id, delta: 1)
                                    } label: {
                                        Image(systemName: "plus.circle")
                                            .foregroundStyle(theme.brassPrimary)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(8)
                            .background(theme.inputSlotBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }
                    }
                }
            }

            // 原创装备目录
            ArcaneCard(padding: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    ArcaneSectionHeader("军械与百货目录（\(EquipmentCatalog.allItems.count) 件）", subtitle: "点击加号收入背包并自动核算负重")

                    ArcaneTextField(
                        label: "",
                        placeholder: "检索兵刃、护甲、仪具或药水...",
                        text: $viewModel.equipmentSearchQuery,
                        systemImage: "magnifyingglass"
                    )

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ArcaneChipTag("全部", isSelected: viewModel.equipmentSlotFilter == nil) {
                                viewModel.equipmentSlotFilter = nil
                            }
                            ForEach(EquipmentSlotKind.allCases) { slot in
                                ArcaneChipTag(slot.displayName, isSelected: viewModel.equipmentSlotFilter == slot) {
                                    viewModel.equipmentSlotFilter = (viewModel.equipmentSlotFilter == slot) ? nil : slot
                                }
                            }
                        }
                    }

                    ForEach(viewModel.filteredCatalogEquipment.prefix(24)) { eq in
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 6) {
                                    Text(eq.name)
                                        .font(ArcaneTypography.captionNote.weight(.bold))
                                        .foregroundStyle(theme.primaryText)
                                    ArcaneChipTag(eq.slotKind.displayName, tintColor: theme.brassPrimary)
                                    if let dmg = eq.damageDice {
                                        ArcaneChipTag("\(dmg) \(eq.damageType ?? "")", tintColor: theme.candleAccent)
                                    } else if let ac = eq.baseArmorClass {
                                        ArcaneChipTag("AC \(ac)", tintColor: theme.emeraldSuccess)
                                    }
                                }
                                Text("\(eq.valueText) · \(String(format: "%.1f", eq.unitWeight)) 磅 · \(eq.description)")
                                    .font(.system(size: 11))
                                    .foregroundStyle(theme.secondaryText)
                                    .lineLimit(2)
                            }
                            Spacer()
                            ArcaneButton("添置", systemImage: "plus", variant: .parchmentSecondary, compact: true) {
                                viewModel.addEquipment(from: eq)
                            }
                            .accessibilityIdentifier("characterBuilder.addEquipment.\(eq.id)")
                        }
                        .padding(8)
                        .background(theme.inputSlotBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                }
            }
        }
    }
}
