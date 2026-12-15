//
//  BuilderIdentityAndArchetypeStepView.swift
//  LoomTable
//
//  【职责说明】：角色构建工作台第 1 步视图：身份名讳、文化名称随机生成、14 套原创职业成长蓝图（含成长曲线/子职预览）、战役归属与规则流派。
//  【设计模式】：纯粹渲染视图 (Pure View)。
//  【设计原则】：遵循单一职责原则 (SRP) 与非标星图羊皮纸设计规范。
//

import SwiftUI

/// 【职责说明】：工作台第 1 步（身份、名讳随机库、职业模板库与战役规则绑定）。
/// 【设计模式】：MVVM Subview。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct BuilderIdentityAndArchetypeStepView: View {
    @Environment(\.arcaneTheme) private var theme
    @Bindable public var viewModel: CharacterBuilderViewModel
    @State private var showProgressionSheet: Bool = false

    public init(viewModel: CharacterBuilderViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        VStack(spacing: ArcaneMetrics.spacingM) {
            identityCard
            randomNameGeneratorCard
            ancestryAndBackgroundCard
            archetypeCatalogCard
            if let bp = viewModel.selectedBlueprint {
                archetypeGrowthPreviewCard(bp)
            }
            campaignAndRulesetCard
        }
        .sheet(isPresented: $showProgressionSheet) {
            if let bp = viewModel.selectedBlueprint {
                ArchetypeProgressionModal(blueprint: bp)
                    .environment(\.arcaneTheme, theme)
            }
        }
    }

    // MARK: - 1. 身份表单（置顶保证名称输入框与主流程直达）

    private var identityCard: some View {
        ArcaneCard {
            VStack(alignment: .leading, spacing: 12) {
                ArcaneSectionHeader("身份与职阶")

                ArcaneTextField(
                    label: "角色姓名（必填）",
                    placeholder: "例如：星轨守夜人 · 季岚",
                    text: $viewModel.name,
                    systemImage: "person",
                    errorMessage: viewModel.nameError,
                    inputIdentifier: "characterEditor.nameField"
                )

                ArcaneTextField(
                    label: "称号 / 头衔",
                    placeholder: "例如：灯塔抄录师",
                    text: $viewModel.epithet,
                    systemImage: "crown",
                    inputIdentifier: "characterEditor.epithetField"
                )

                HStack(spacing: 10) {
                    ArcaneTextField(
                        label: "职业 / 原型",
                        placeholder: "织星学者",
                        text: $viewModel.archetypeOrClass,
                        inputIdentifier: "characterEditor.archetypeField"
                    )
                    ArcaneTextField(
                        label: "血统 / 出身",
                        placeholder: "凡人",
                        text: $viewModel.ancestryOrOrigin,
                        inputIdentifier: "characterEditor.ancestryField"
                    )
                }

                HStack(spacing: 10) {
                    ArcaneTextField(
                        label: "子职 / 专精分支",
                        placeholder: "可选填或由等级解锁",
                        text: $viewModel.subclassOrSpecialty
                    )
                    ArcaneTextField(
                        label: "操控玩家名（选填）",
                        placeholder: "PL 姓名",
                        text: $viewModel.playerName,
                        systemImage: "person.wave.2"
                    )
                }

                HStack(spacing: 10) {
                    ArcaneStepper(title: "等级 / 位阶", value: $viewModel.levelOrTier, range: 1...20)
                    ArcaneStepper(title: "移动力", value: $viewModel.speedOrMobility, range: 5...120, step: 5)
                }
            }
        }
    }

    // MARK: - 2. 多文化原创名称随机生成器

    private var randomNameGeneratorCard: some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("多文化名称与纹章随机器", subtitle: "从 6 大原创文化圈一键抽取名讳、称号与搭配盾徽") {
                    ArcaneButton("随机名讳", systemImage: "sparkles", variant: .parchmentSecondary, compact: true) {
                        viewModel.generateRandomIdentity()
                    }
                    .accessibilityIdentifier("characterBuilder.randomNameButton")
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(CulturalNameOrigin.allCases) { origin in
                            ArcaneChipTag(
                                origin.displayName,
                                tintColor: theme.brassBrightHighlight,
                                isSelected: viewModel.selectedCultureOrigin == origin
                            ) {
                                viewModel.selectedCultureOrigin = origin
                                viewModel.generateRandomIdentity(origin: origin)
                            }
                            .accessibilityIdentifier("characterBuilder.culture.\(origin.rawValue)")
                        }
                    }
                }
            }
        }
    }

    // MARK: - 2.5 原创血统与社会背景速选

    private var ancestryAndBackgroundCard: some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("血统出身与过往背景", subtitle: "点击即灌入天生特质、移动速度、工具熟练与人物信念钩子")

                Text("血统 / 族裔（\(AncestryAndBackgroundCatalog.allAncestries.count) 项）")
                    .font(ArcaneTypography.microRune)
                    .foregroundStyle(theme.mutedText)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(AncestryAndBackgroundCatalog.allAncestries) { anc in
                            ArcaneChipTag(
                                anc.title,
                                tintColor: theme.emeraldSuccess,
                                isSelected: viewModel.ancestryOrOrigin == anc.title
                            ) {
                                viewModel.applyAncestryBlueprint(anc)
                            }
                            .accessibilityIdentifier("characterBuilder.ancestry.\(anc.id)")
                        }
                    }
                }

                Text("社会背景（\(AncestryAndBackgroundCatalog.allBackgrounds.count) 项）")
                    .font(ArcaneTypography.microRune)
                    .foregroundStyle(theme.mutedText)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(AncestryAndBackgroundCatalog.allBackgrounds) { bg in
                            ArcaneChipTag(
                                bg.title,
                                tintColor: theme.brassBrightHighlight,
                                isSelected: viewModel.background == bg.title
                            ) {
                                viewModel.applyBackgroundBlueprint(bg)
                            }
                            .accessibilityIdentifier("characterBuilder.background.\(bg.id)")
                        }
                    }
                }
            }
        }
    }

    // MARK: - 3. 14 套原创职业成长模板库

    private var archetypeCatalogCard: some View {
        let blueprints = ArchetypeCatalog.blueprints(for: viewModel.rulesetKind)
        return ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader(
                    "原创职业传承库（\(blueprints.count) 席）",
                    subtitle: "点击套用即刻灌入成长曲线、专属资源、起手装备与法术书"
                )

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(blueprints) { bp in
                            let isSelected = viewModel.archetypeTemplateId == bp.id
                            let accent = Color(hex: bp.accentHex)
                            Button {
                                viewModel.applyArchetypeBlueprint(bp)
                            } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack(spacing: 6) {
                                        ArcaneSigilCanvas(emblem: bp.sigil, accentColor: accent)
                                            .frame(width: 28, height: 28)
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(bp.title)
                                                .font(ArcaneTypography.captionNote.weight(.bold))
                                                .foregroundStyle(theme.primaryText)
                                            Text("\(bp.hitDie.label) · \(bp.spellcastingKind.displayName)")
                                                .font(.system(size: 10, weight: .semibold))
                                                .foregroundStyle(accent)
                                        }
                                    }

                                    Text(bp.tagline)
                                        .font(.system(size: 11))
                                        .foregroundStyle(theme.secondaryText)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.leading)

                                    HStack(spacing: 4) {
                                        ArcaneChipTag(bp.preferredRuleset.shortBadge, tintColor: accent)
                                        ArcaneChipTag(bp.classResource.name, tintColor: theme.brassPrimary)
                                    }
                                }
                                .frame(width: 185, alignment: .leading)
                                .padding(10)
                                .background(isSelected ? theme.cardElevatedSurface : theme.inputSlotBackground)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .stroke(isSelected ? theme.brassBrightHighlight : accent.opacity(0.45), lineWidth: isSelected ? 1.8 : 1.0)
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("characterEditor.template.\(bp.id)")
                        }
                    }
                }
            }
        }
    }

    // MARK: - 4. 已选职业成长曲线与子职预览

    private func archetypeGrowthPreviewCard(_ bp: ArchetypeClassBlueprint) -> some View {
        let accent = Color(hex: bp.accentHex)
        return ArcaneCard(accentColor: accent, padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("\(bp.title) · 传承详情", subtitle: bp.classResource.summary) {
                    ArcaneButton("1~20级成长表", systemImage: "chart.line.uptrend.xyaxis", variant: .ghostOutline, compact: true) {
                        showProgressionSheet = true
                    }
                    .accessibilityIdentifier("characterBuilder.viewProgressionButton")
                }

                if !bp.subclasses.isEmpty {
                    Text("可选子职流派（\(bp.subclassUnlockLevel) 级正式定轨，可先预选）：")
                        .font(ArcaneTypography.microRune)
                        .foregroundStyle(theme.mutedText)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(bp.subclasses) { sub in
                                ArcaneChipTag(
                                    sub.title,
                                    tintColor: accent,
                                    isSelected: viewModel.subclassOrSpecialty == sub.title
                                ) {
                                    viewModel.subclassOrSpecialty = sub.title
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - 5. 归属战役与规则流派

    private var campaignAndRulesetCard: some View {
        ArcaneCard {
            VStack(alignment: .leading, spacing: 12) {
                ArcaneSectionHeader("归属战役与规则流派")

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ArcaneChipTag("通用常备库", isSelected: viewModel.selectedCampaignId == nil) {
                            viewModel.selectedCampaignId = nil
                        }
                        ForEach(viewModel.availableCampaigns) { campaign in
                            ArcaneChipTag(campaign.title, isSelected: viewModel.selectedCampaignId == campaign.id) {
                                viewModel.selectedCampaignId = campaign.id
                                if !viewModel.isEditing {
                                    viewModel.changeRuleset(to: campaign.rulesetKind)
                                }
                            }
                        }
                    }
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(RulesetKind.allCases) { kind in
                            ArcaneChipTag(
                                kind.shortBadge,
                                tintColor: theme.brassBrightHighlight,
                                isSelected: viewModel.rulesetKind == kind
                            ) {
                                viewModel.changeRuleset(to: kind)
                            }
                            .accessibilityIdentifier("characterBuilder.ruleset.\(kind.rawValue)")
                        }
                    }
                }
            }
        }
    }
}

/// 【职责说明】：弹出展示职业 1~20 级完整成长曲线、法术位、专属资源与子职里程碑。
/// 【设计模式】：独立模态详情视图。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ArchetypeProgressionModal: View {
    @Environment(\.arcaneTheme) private var theme
    @Environment(\.dismiss) private var dismiss
    public let blueprint: ArchetypeClassBlueprint

    public init(blueprint: ArchetypeClassBlueprint) {
        self.blueprint = blueprint
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(title: "\(blueprint.title) · 1~20 级传承表", subtitle: blueprint.englishSubtitle) {
                ArcaneButton("关闭", variant: .ghostOutline, compact: true) {
                    dismiss()
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: 10) {
                    ForEach(blueprint.progressionTable) { row in
                        ArcaneCard(padding: 12) {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text("Lv.\(row.level)")
                                        .font(ArcaneTypography.numericMedium)
                                        .foregroundStyle(theme.brassBrightHighlight)
                                    ArcaneChipTag("熟练 +\(row.proficiencyBonus)")
                                    if row.classResourceMax > 0 {
                                        ArcaneChipTag("\(blueprint.classResource.name) \(row.classResourceMax)", tintColor: theme.emeraldSuccess)
                                    }
                                    if !row.spellSlotsByCircle.isEmpty {
                                        let slotStr = row.spellSlotsByCircle.map(String.init).joined(separator: "/")
                                        ArcaneChipTag("法术位 \(slotStr)", tintColor: theme.astralIndigo)
                                    }
                                    Spacer()
                                }

                                ForEach(row.features) { feat in
                                    Text("• \(feat.title)：\(feat.detail)")
                                        .font(ArcaneTypography.captionNote)
                                        .foregroundStyle(theme.secondaryText)
                                }
                            }
                        }
                    }
                }
                .padding(ArcaneMetrics.spacingM)
            }
        }
        .arcaneBackdrop(starSeed: 311, showStarMap: true)
    }
}
