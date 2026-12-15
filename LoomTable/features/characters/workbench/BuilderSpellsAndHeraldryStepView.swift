//
//  BuilderSpellsAndHeraldryStepView.swift
//  LoomTable
//
//  【职责说明】：角色构建工作台第 6 步（法术书/法术位/准备校验）、第 7 步（程序化纹章工坊与人物传记）与第 8 步（总览体检入档）。
//  【设计模式】：纯粹渲染视图 (Pure View)。
//  【设计原则】：遵循单一职责原则 (SRP) 与非标星图羊皮纸设计规范。
//

import SwiftUI

/// 【职责说明】：第 6 步法术书与法术位装配视图。
/// 【设计模式】：MVVM Subview。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct BuilderSpellsStepView: View {
    @Environment(\.arcaneTheme) private var theme
    @Bindable public var viewModel: CharacterBuilderViewModel

    public init(viewModel: CharacterBuilderViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        let prep = viewModel.spellPreparationValidation
        VStack(spacing: ArcaneMetrics.spacingM) {
            // 施法参数与法术位预览
            ArcaneCard(padding: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    ArcaneSectionHeader(
                        "法术位与准备上限",
                        subtitle: prep.message
                    ) {
                        if viewModel.selectedBlueprint?.spellcastingKind != .none {
                            ArcaneButton("同步等级槽位", systemImage: "arrow.triangle.2.circlepath", variant: .parchmentSecondary, compact: true) {
                                viewModel.syncSlotsWithCurrentLevel()
                            }
                        }
                    }

                    if let metrics = viewModel.spellcastingMetrics {
                        HStack(spacing: 10) {
                            ArcaneStatBadge(title: "法术豁免 DC", scoreText: "\(metrics.saveDC)", evaluationText: viewModel.spellbook.castingAttributeKey ?? "INT", isHighlighted: true)
                            ArcaneStatBadge(title: "法术攻击加值", scoreText: "+\(metrics.spellAttackBonus)", evaluationText: viewModel.spellbook.castingStyleLabel)
                            ArcaneStatBadge(title: "已收录法术", scoreText: "\(viewModel.spellbook.knownSpells.count)", evaluationText: "戏法+环阶")
                        }
                    }

                    if !viewModel.spellbook.slotPools.isEmpty {
                        ForEach(viewModel.spellbook.slotPools) { pool in
                            ArcaneSpellSlotRow(pool: pool)
                        }
                    } else {
                        Text("当前为非施法职阶或尚未解锁法术位；你仍可从下方目录收录任意仪式或兼职法术。")
                            .font(ArcaneTypography.captionNote)
                            .foregroundStyle(theme.secondaryText)
                    }
                }
            }

            // 个人已习得法术书
            if !viewModel.spellbook.knownSpells.isEmpty {
                ArcaneCard(padding: 14) {
                    VStack(alignment: .leading, spacing: 8) {
                        ArcaneSectionHeader("个人法术书（点击开关每日准备）")
                        ForEach(viewModel.spellbook.knownSpells) { spell in
                            HStack(spacing: 8) {
                                Button {
                                    viewModel.toggleSpellPrepared(id: spell.id)
                                } label: {
                                    Image(systemName: spell.isPrepared ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(spell.isPrepared ? theme.emeraldSuccess : theme.mutedText)
                                }
                                .buttonStyle(.plain)

                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(spell.name)
                                            .font(ArcaneTypography.captionNote.weight(.bold))
                                            .foregroundStyle(theme.primaryText)
                                        ArcaneChipTag(spell.circle == 0 ? "戏法" : "\(spell.circle)环", tintColor: Color(hex: spell.school.accentHex))
                                        ArcaneChipTag(spell.school.displayName)
                                        if spell.requiresConcentration {
                                            ArcaneChipTag("专注", tintColor: theme.candleAccent)
                                        }
                                    }
                                    if !spell.upcastRuleText.isEmpty {
                                        Text("升阶：\(spell.upcastRuleText)")
                                            .font(.system(size: 11))
                                            .foregroundStyle(theme.brassPrimary)
                                    }
                                }
                                Spacer()
                            }
                            .padding(8)
                            .background(theme.inputSlotBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }
                    }
                }
            }

            // 全法术典籍检索
            ArcaneCard(padding: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    ArcaneSectionHeader("奥术与神术法术目录（\(SpellCatalog.allSpells.count) 道）") {
                        if viewModel.archetypeTemplateId != nil {
                            ArcaneChipTag("仅看本职推荐", isSelected: viewModel.onlyArchetypeRecommendedSpells) {
                                viewModel.onlyArchetypeRecommendedSpells.toggle()
                            }
                        }
                    }

                    ArcaneTextField(
                        label: "",
                        placeholder: "检索法术名称、学派或效果...",
                        text: $viewModel.spellSearchQuery,
                        systemImage: "magnifyingglass"
                    )

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ArcaneChipTag("全环阶", isSelected: viewModel.spellCircleFilter == nil) {
                                viewModel.spellCircleFilter = nil
                            }
                            ForEach(0...9, id: \.self) { c in
                                ArcaneChipTag(c == 0 ? "戏法" : "\(c)环", isSelected: viewModel.spellCircleFilter == c) {
                                    viewModel.spellCircleFilter = (viewModel.spellCircleFilter == c) ? nil : c
                                }
                            }
                        }
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ArcaneChipTag("全学派", isSelected: viewModel.spellSchoolFilter == nil) {
                                viewModel.spellSchoolFilter = nil
                            }
                            ForEach(SpellSchool.allCases) { school in
                                ArcaneChipTag(school.displayName, tintColor: Color(hex: school.accentHex), isSelected: viewModel.spellSchoolFilter == school) {
                                    viewModel.spellSchoolFilter = (viewModel.spellSchoolFilter == school) ? nil : school
                                }
                            }
                        }
                    }

                    ForEach(viewModel.filteredCatalogSpells.prefix(24)) { sp in
                        let inBook = viewModel.isSpellInBook(sp.id)
                        HStack(spacing: 8) {
                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 6) {
                                    Text(sp.name)
                                        .font(ArcaneTypography.captionNote.weight(.bold))
                                        .foregroundStyle(theme.primaryText)
                                    ArcaneChipTag(sp.circleLabel, tintColor: Color(hex: sp.school.accentHex))
                                    ArcaneChipTag(sp.effectTag)
                                }
                                Text("\(sp.castingTime) · \(sp.rangeText) · \(sp.summary)")
                                    .font(.system(size: 11))
                                    .foregroundStyle(theme.secondaryText)
                                    .lineLimit(2)
                            }
                            Spacer()
                            ArcaneButton(inBook ? "移除" : "收录", systemImage: inBook ? "minus" : "plus", variant: inBook ? .ghostOutline : .parchmentSecondary, compact: true) {
                                viewModel.toggleSpellInBook(sp)
                            }
                            .accessibilityIdentifier("characterBuilder.toggleSpell.\(sp.id)")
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

/// 【职责说明】：第 7 步程序化纹章定制工坊与人物传记面板。
/// 【设计模式】：MVVM Subview。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct BuilderHeraldryAndBioStepView: View {
    @Environment(\.arcaneTheme) private var theme
    @Bindable public var viewModel: CharacterBuilderViewModel

    public init(viewModel: CharacterBuilderViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        VStack(spacing: ArcaneMetrics.spacingM) {
            // 程序化纹章预览与工坊
            ArcaneCard(padding: 14) {
                VStack(alignment: .leading, spacing: 12) {
                    ArcaneSectionHeader("程序化家族/个人纹章工坊", subtitle: "实时矢量绘制盾框、底纹、星点与铭文")

                    HStack(spacing: 16) {
                        ProceduralHeraldryCanvas(config: viewModel.heraldry, showMottoRibbon: true)
                            .frame(width: 112, height: 112)

                        VStack(alignment: .leading, spacing: 8) {
                            ArcaneTextField(
                                label: "盾徽铭文卷轴（选填）",
                                placeholder: "如：潮落星明",
                                text: $viewModel.heraldry.mottoRibbon
                            )
                            ArcaneStepper(title: "星点星座种子", value: $viewModel.heraldry.constellationSeed, range: 1...999)
                        }
                    }

                    Text("盾框形制").font(ArcaneTypography.microRune).foregroundStyle(theme.mutedText)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(HeraldryShieldStyle.allCases) { style in
                                ArcaneChipTag(style.displayName, isSelected: viewModel.heraldry.shieldStyle == style) {
                                    viewModel.heraldry.shieldStyle = style
                                }
                            }
                        }
                    }

                    Text("盾面分色底纹").font(ArcaneTypography.microRune).foregroundStyle(theme.mutedText)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(HeraldryPattern.allCases) { pat in
                                ArcaneChipTag(pat.displayName, isSelected: viewModel.heraldry.pattern == pat) {
                                    viewModel.heraldry.pattern = pat
                                }
                            }
                        }
                    }

                    Text("核心星象徽记").font(ArcaneTypography.microRune).foregroundStyle(theme.mutedText)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(ArcaneEmblem.allCases) { item in
                                let selected = viewModel.heraldry.coreEmblem == item
                                Button {
                                    viewModel.heraldry.coreEmblem = item
                                    viewModel.portraitSigil = item
                                } label: {
                                    ArcaneSigilCanvas(emblem: item, accentColor: selected ? Color(hex: viewModel.heraldry.primaryHex) : theme.secondaryText)
                                        .frame(width: 38, height: 38)
                                        .padding(4)
                                        .background(selected ? theme.brassPrimary.opacity(0.22) : .clear)
                                        .clipShape(Circle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Text("纹章主色调").font(ArcaneTypography.microRune).foregroundStyle(theme.mutedText)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(ArcaneColorPalette.selectableAccentHexes, id: \.hex) { entry in
                                ArcaneChipTag(entry.name, tintColor: Color(hex: entry.hex), isSelected: viewModel.heraldry.primaryHex == entry.hex) {
                                    viewModel.heraldry.primaryHex = entry.hex
                                    viewModel.accentHex = entry.hex
                                }
                            }
                        }
                    }
                }
            }

            // 传记与人物性格
            ArcaneCard(padding: 14) {
                VStack(alignment: .leading, spacing: 12) {
                    ArcaneSectionHeader("人物性格、羁绊与传记")
                    ArcaneTextEditor(label: "背景故事", placeholder: "写下角色的来历、使命或秘密渊源...", text: $viewModel.backstory, minHeight: 84)
                    ArcaneTextField(label: "性格习惯", placeholder: "如：讲话前习惯轻敲怀表", text: $viewModel.personalityTraits)
                    ArcaneTextField(label: "信条理想", placeholder: "角色坚持的核心信条", text: $viewModel.ideals)
                    ArcaneTextField(label: "深层羁绊", placeholder: "最珍视的人、地点或遗物", text: $viewModel.bonds)
                    ArcaneTextField(label: "性格弱点", placeholder: "容易在何处受诱惑或失控", text: $viewModel.flaws)
                    ArcaneTextEditor(label: "行囊备注摘要", placeholder: "补充未列于目录的特殊随身物件...", text: $viewModel.equipmentSummary, minHeight: 68)
                }
            }
        }
    }
}

/// 【职责说明】：第 8 步全面体检与入档总览确认视图。
/// 【设计模式】：MVVM Subview。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct BuilderReviewStepView: View {
    @Environment(\.arcaneTheme) private var theme
    @Bindable public var viewModel: CharacterBuilderViewModel

    public init(viewModel: CharacterBuilderViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        let draft = viewModel.draftCharacterSnapshot
        let ac = viewModel.acBreakdown
        let items = viewModel.auditItems

        VStack(spacing: ArcaneMetrics.spacingM) {
            ArcaneCard(accentColor: Color(hex: viewModel.heraldry.primaryHex), showContourBackdrop: true, showCandleGlow: true) {
                HStack(spacing: 14) {
                    ProceduralHeraldryCanvas(config: viewModel.heraldry, showMottoRibbon: true)
                        .frame(width: 72, height: 72)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(viewModel.name.isEmpty ? "（未命名冒险者）" : viewModel.name)
                            .font(ArcaneTypography.pageTitle)
                            .foregroundStyle(theme.primaryText)
                        Text("\(viewModel.ancestryOrOrigin) · \(viewModel.archetypeOrClass) · Lv.\(viewModel.levelOrTier)")
                            .font(ArcaneTypography.captionNote)
                            .foregroundStyle(theme.secondaryText)
                        HStack(spacing: 6) {
                            ArcaneChipTag("HP \(draft.maxHP)", tintColor: theme.emeraldSuccess)
                            ArcaneChipTag("AC \(ac.totalAC)", tintColor: theme.brassBrightHighlight)
                            ArcaneChipTag("\(draft.equipmentItems.count) 件装备")
                        }
                    }
                }
            }

            ArcaneCard(padding: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    ArcaneSectionHeader("角色卡构建体检报告", subtitle: "点击任意项目可一键跳转回对应步骤修改")
                    ForEach(items) { item in
                        Button {
                            withAnimation(ArcaneMetrics.mechanicalSpring) {
                                viewModel.currentStep = item.targetStepIndex
                            }
                        } label: {
                            HStack(spacing: 10) {
                                let iconName: String = switch item.severity {
                                case .passed: "checkmark.seal.fill"
                                case .advisory: "exclamationmark.triangle.fill"
                                case .blocking: "xmark.octagon.fill"
                                }
                                let iconColor: Color = switch item.severity {
                                case .passed: theme.emeraldSuccess
                                case .advisory: theme.candleAccent
                                case .blocking: theme.waxSealCrimson
                                }
                                Image(systemName: iconName)
                                    .foregroundStyle(iconColor)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.title)
                                        .font(ArcaneTypography.captionNote.weight(.bold))
                                        .foregroundStyle(theme.primaryText)
                                    Text(item.detail)
                                        .font(ArcaneTypography.microRune)
                                        .foregroundStyle(theme.secondaryText)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12))
                                    .foregroundStyle(theme.mutedText)
                            }
                            .padding(10)
                            .background(theme.inputSlotBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}
