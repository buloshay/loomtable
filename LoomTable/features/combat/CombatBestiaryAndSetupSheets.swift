//
//  CombatBestiaryAndSetupSheets.swift
//  LoomTable
//
//  【职责说明】：实现遭遇创建向导（选战役 + 一键导入小队 + 快速挑选首批敌人）、44 种原创生物图鉴浏览器（可查完整属性块/一键置入遭遇/同步建立 NPC）与 PC 导入/自建单位弹窗。
//  【设计模式】：MVVM Sheet Views + 原型工厂装配。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸非标设计规范。
//

import SwiftUI

// MARK: - 新建战斗遭遇向导

/// 【职责说明】：新建战斗遭遇弹窗，支持选定战役、自动导入小队 PC 与快速预选敌方生物模板。
/// 【设计模式】：MVVM Sheet View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CombatEncounterCreateSheet: View {
    @Environment(\.arcaneTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    @Bindable public var listViewModel: CombatEncounterListViewModel
    private let container: AppContainer
    public let onCreated: (CombatEncounter) -> Void

    @State private var selectedCampaignId: UUID?
    @State private var title: String = "雾港码头伏击战"
    @State private var environmentNotes: String = "浓雾能见度 30 尺，湿滑木栈道与集装箱提供半掩体。"
    @State private var importAllPartyPCs: Bool = true
    @State private var selectedTemplates: [OriginalCreatureTemplate] = []

    public init(
        listViewModel: CombatEncounterListViewModel,
        container: AppContainer,
        onCreated: @escaping (CombatEncounter) -> Void
    ) {
        self.listViewModel = listViewModel
        self.container = container
        self.onCreated = onCreated
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(title: "筹备新战斗遭遇", subtitle: "ENCOUNTER COMPOSER") {
                ArcaneButton("取消", variant: .ghostOutline, compact: true) {
                    dismiss()
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    ArcaneCard(padding: 14) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("所属战役")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.brassPrimary)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(listViewModel.campaigns) { camp in
                                        let selected = selectedCampaignId == camp.id
                                        Button {
                                            selectedCampaignId = camp.id
                                        } label: {
                                            Text(camp.title)
                                                .font(ArcaneTypography.captionNote.weight(.semibold))
                                                .foregroundStyle(selected ? theme.textOnBrassButton : theme.primaryText)
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 7)
                                                .background(selected ? theme.brassPrimary : theme.inputSlotBackground)
                                                .clipShape(Capsule())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }

                            ArcaneTextField(
                                label: "遭遇标题",
                                placeholder: "例如：第三星钟夜袭",
                                text: $title,
                                inputIdentifier: "combatCreate.titleField"
                            )

                            ArcaneTextField(label: "战场环境与机关备注", placeholder: "光照、地形高低差、涨潮计时等", text: $environmentNotes)

                            ArcaneToggleRow(
                                title: "自动导入当前战役在席冒险者 (PC)",
                                subtitle: "同步带入 HP、AC、先攻加值与专注状态",
                                systemImage: "person.3.fill",
                                isOn: $importAllPartyPCs
                            )
                        }
                    }

                    ArcaneCard(padding: 14) {
                        VStack(alignment: .leading, spacing: 10) {
                            ArcaneSectionHeader("快捷预置敌方模板", subtitle: "已选 \(selectedTemplates.count) 单位（进入指挥台后仍可从 44 种图鉴随时增援）")
                            let recommendations = Array(BestiaryCatalog.allCreatures.prefix(8))
                            ForEach(recommendations) { tpl in
                                let count = selectedTemplates.filter { $0.id == tpl.id }.count
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("\(tpl.name) · \(tpl.formattedCR)")
                                            .font(ArcaneTypography.captionNote.weight(.semibold))
                                            .foregroundStyle(theme.primaryText)
                                        Text("AC \(tpl.armorClass) · HP \(tpl.maxHP) · \(tpl.roleTag.displayName)")
                                            .font(ArcaneTypography.microRune)
                                            .foregroundStyle(theme.mutedText)
                                    }
                                    Spacer()
                                    if count > 0 {
                                        ArcaneChipTag("×\(count)", tintColor: theme.candleAccent)
                                    }
                                    ArcaneButton("加入", variant: .parchmentSecondary, compact: true) {
                                        selectedTemplates.append(tpl)
                                    }
                                    .accessibilityIdentifier("combatCreate.quickEnemy.\(tpl.id)")
                                }
                                .padding(8)
                                .background(theme.inputSlotBackground)
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            }
                        }
                    }

                    ArcaneButton("开启遭遇并进入先攻台", systemImage: "flame.fill", variant: .brassPrimary, fullWidth: true) {
                        guard let cid = selectedCampaignId ?? listViewModel.campaigns.first?.id else { return }
                        if let created = listViewModel.createEncounter(
                            campaignId: cid,
                            title: title,
                            environmentNotes: environmentNotes,
                            importAllPartyPCs: importAllPartyPCs,
                            initialCreatureTemplates: selectedTemplates
                        ) {
                            dismiss()
                            onCreated(created)
                        }
                    }
                    .accessibilityIdentifier("combatCreate.confirmButton")
                }
                .padding()
            }
        }
        .arcaneBackdrop(starSeed: 844, showStarMap: false)
        .onAppear {
            selectedCampaignId = listViewModel.selectedCampaignFilterId ?? listViewModel.campaigns.first?.id
        }
    }
}

// MARK: - 44 种原创生物/NPC 模板图鉴浏览器

/// 【职责说明】：浏览全部 44 种原创生物模板，支持按派系/CR/定位/关键字筛选，查看属性块，并一键置入遭遇或同步写入战役 NPC 库。
/// 【设计模式】：MVVM Sheet / Subview。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CombatBestiaryBrowserSheet: View {
    @Environment(\.arcaneTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    @Bindable public var viewModel: CombatTrackerViewModel
    public let isEmbeddedTab: Bool

    @State private var keyword: String = ""
    @State private var selectedCategory: CreatureCategory? = nil
    @State private var crBracket: BestiaryCRBracket = .all
    @State private var quantity: Int = 1
    @State private var selectedSide: CombatantSide = .enemy
    @State private var isHiddenFromPlayers: Bool = false
    @State private var alsoCreateNPC: Bool = false
    @State private var expandedCreatureId: String? = nil

    public init(viewModel: CombatTrackerViewModel, isEmbeddedTab: Bool = false) {
        self.viewModel = viewModel
        self.isEmbeddedTab = isEmbeddedTab
    }

    private var filteredCreatures: [OriginalCreatureTemplate] {
        BestiaryCatalog.search(
            keyword: keyword,
            category: selectedCategory,
            crBracket: crBracket
        )
    }

    public var body: some View {
        VStack(spacing: 0) {
            if !isEmbeddedTab {
                ArcaneTopBar(title: "原创万灵图鉴", subtitle: "44 种原创对手 · 含传奇分级与抗性档案") {
                    ArcaneButton("收起", variant: .ghostOutline, compact: true) {
                        dismiss()
                    }
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    // 检索与投放配置卡
                    ArcaneCard(padding: 12) {
                        VStack(alignment: .leading, spacing: 10) {
                            ArcaneTextField(label: "搜索生物或特性", placeholder: "输入名称、派系或战术关键词", text: $keyword)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    categoryChip(nil, title: "全派系 (\(BestiaryCatalog.allCreatures.count))")
                                    ForEach(CreatureCategory.allCases) { cat in
                                        categoryChip(cat, title: cat.displayName)
                                    }
                                }
                            }

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(BestiaryCRBracket.allCases) { b in
                                        let sel = crBracket == b
                                        Button {
                                            crBracket = b
                                        } label: {
                                            Text(b.displayName)
                                                .font(ArcaneTypography.microRune)
                                                .foregroundStyle(sel ? theme.textOnBrassButton : theme.secondaryText)
                                                .padding(.horizontal, 9)
                                                .padding(.vertical, 5)
                                                .background(sel ? theme.emeraldSuccess : theme.inputSlotBackground)
                                                .clipShape(Capsule())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }

                            ArcaneStepper(title: "批量置入数量", value: $quantity, range: 1...8)

                            ArcaneToggleRow(
                                title: "作为潜伏伏兵（玩家共享视图暂隐）",
                                systemImage: "eye.slash",
                                isOn: $isHiddenFromPlayers
                            )
                            ArcaneToggleRow(
                                title: "同步登记至本战役 NPC 档案",
                                subtitle: "与第 4 步战役设定集 Wiki 名录打通",
                                systemImage: "person.text.rectangle",
                                isOn: $alsoCreateNPC
                            )
                        }
                    }

                    // 生物列表
                    ForEach(filteredCreatures) { creature in
                        creatureStatBlockCard(creature)
                    }
                }
                .padding(isEmbeddedTab ? 0 : ArcaneMetrics.spacingM)
            }
        }
        .background(isEmbeddedTab ? Color.clear : theme.canvasBackground)
    }

    private func categoryChip(_ cat: CreatureCategory?, title: String) -> some View {
        let sel = selectedCategory == cat
        return Button {
            selectedCategory = cat
        } label: {
            Text(title)
                .font(ArcaneTypography.microRune)
                .foregroundStyle(sel ? theme.textOnBrassButton : theme.secondaryText)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(sel ? theme.brassPrimary : theme.inputSlotBackground)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func creatureStatBlockCard(_ tpl: OriginalCreatureTemplate) -> some View {
        let isExpanded = expandedCreatureId == tpl.id
        return ArcaneCard(padding: 12) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 10) {
                    ArcaneSigilCanvas(emblem: tpl.emblem, accentColor: theme.brassBrightHighlight)
                        .frame(width: 38, height: 38)

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(tpl.name)
                                .font(ArcaneTypography.cardTitle)
                                .foregroundStyle(theme.primaryText)
                            ArcaneChipTag(tpl.formattedCR, tintColor: theme.candleAccent)
                            if tpl.legendaryTier != .none {
                                ArcaneChipTag(tpl.legendaryTier == .mythic ? "神话" : (tpl.legendaryTier == .legendary ? "传奇" : "精英"), tintColor: theme.brassBrightHighlight)
                            }
                        }
                        Text("\(tpl.sizeTier.displayName)\(tpl.category.displayName) · AC \(tpl.armorClass) · HP \(tpl.maxHP) (\(tpl.hitDiceExpression))")
                            .font(ArcaneTypography.microRune)
                            .foregroundStyle(theme.secondaryText)
                    }

                    Spacer()

                    ArcaneButton("置入", systemImage: "plus.circle.fill", variant: .brassPrimary, compact: true) {
                        viewModel.addCreatureFromBestiary(
                            tpl,
                            count: quantity,
                            side: selectedSide,
                            isHidden: isHiddenFromPlayers,
                            alsoRegisterCampaignNPC: alsoCreateNPC
                        )
                        if !isEmbeddedTab {
                            dismiss()
                        }
                    }
                    .accessibilityIdentifier("bestiary.add.\(tpl.id)")
                }

                // 展开/收起详细属性块
                Button {
                    withAnimation(ArcaneMetrics.mechanicalSpring) {
                        expandedCreatureId = isExpanded ? nil : tpl.id
                    }
                } label: {
                    HStack {
                        Text(isExpanded ? "收起完整属性块" : "查阅属性块、抗性与动作列表")
                            .font(ArcaneTypography.microRune)
                            .foregroundStyle(theme.brassPrimary)
                        Spacer()
                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(theme.brassPrimary)
                    }
                }
                .buttonStyle(.plain)

                if isExpanded {
                    VStack(alignment: .leading, spacing: 6) {
                        ArcaneDivider()
                        Text(tpl.formattedAttributeLine)
                            .font(ArcaneTypography.numericSmall)
                            .foregroundStyle(theme.brassBrightHighlight)
                        Text("速度：\(tpl.speedText) ｜ 感官：\(tpl.senses)")
                            .font(ArcaneTypography.microRune)
                            .foregroundStyle(theme.secondaryText)

                        if !tpl.damageProfile.immuneTypes.isEmpty || !tpl.damageProfile.resistantTypes.isEmpty || !tpl.damageProfile.vulnerableTypes.isEmpty {
                            HStack(spacing: 6) {
                                if !tpl.damageProfile.immuneTypes.isEmpty {
                                    ArcaneChipTag("免疫 \(tpl.damageProfile.immuneTypes.map(\.displayName).joined(separator: "/"))", tintColor: theme.mutedText)
                                }
                                if !tpl.damageProfile.resistantTypes.isEmpty {
                                    ArcaneChipTag("抗性 \(tpl.damageProfile.resistantTypes.map(\.displayName).joined(separator: "/"))", tintColor: theme.emeraldSuccess)
                                }
                                if !tpl.damageProfile.vulnerableTypes.isEmpty {
                                    ArcaneChipTag("弱点 \(tpl.damageProfile.vulnerableTypes.map(\.displayName).joined(separator: "/"))", tintColor: theme.waxSealCrimson)
                                }
                            }
                        }

                        ForEach(tpl.traits) { trait in
                            Text("【特质·\(trait.name)】\(trait.description)")
                                .font(ArcaneTypography.captionNote)
                                .foregroundStyle(theme.secondaryText)
                        }

                        ForEach(tpl.actions) { act in
                            VStack(alignment: .leading, spacing: 2) {
                                Text("⚔️ \(act.name)\(act.isLegendaryAction ? " [传奇]" : "")")
                                    .font(ArcaneTypography.captionNote.weight(.semibold))
                                    .foregroundStyle(theme.primaryText)
                                Text("\(act.attackExpression.map { "命中 \($0) · " } ?? "")\(act.damageExpression.map { "伤害 \($0)\(act.damageType?.displayName ?? "") · " } ?? "")\(act.summary)")
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(theme.mutedText)
                            }
                            .padding(6)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(theme.inputSlotBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        }

                        Text("战术笔记：\(tpl.tacticsNote)")
                            .font(ArcaneTypography.microRune)
                            .foregroundStyle(theme.candleAccent)
                    }
                }
            }
        }
    }
}

// MARK: - 从战役名册导入 PC 与手动创建自定义单位弹窗

/// 【职责说明】：从当前战役角色名册多选导入 PC 到战斗遭遇。
/// 【设计模式】：MVVM Sheet View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CombatPCImportSheet: View {
    @Environment(\.arcaneTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    @Bindable public var viewModel: CombatTrackerViewModel
    @State private var selectedIds: Set<UUID> = []

    public init(viewModel: CombatTrackerViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(title: "导入战役冒险者", subtitle: "PARTY ROSTER IMPORT") {
                ArcaneButton("取消", variant: .ghostOutline, compact: true) {
                    dismiss()
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    if viewModel.campaignCharacters.isEmpty {
                        ArcaneEmptyState(
                            title: "战役暂无在席角色",
                            message: "请先在战役详情或角色阁将角色编入本战役。",
                            dieKind: .d20
                        )
                    } else {
                        ForEach(viewModel.campaignCharacters) { char in
                            let alreadyIn = viewModel.encounter?.combatants.contains(where: { $0.linkedCharacterId == char.id }) ?? false
                            let picked = selectedIds.contains(char.id)
                            Button {
                                guard !alreadyIn else { return }
                                if picked { selectedIds.remove(char.id) } else { selectedIds.insert(char.id) }
                            } label: {
                                ArcaneListRow(
                                    emblem: char.portraitSigil,
                                    accentColor: Color(hex: char.accentHex),
                                    title: "\(char.name) · Lv.\(char.levelOrTier)",
                                    subtitle: "\(char.archetypeOrClass) · HP \(char.currentHP)/\(char.maxHP) · AC \(char.armorOrDefense)"
                                ) {
                                    if alreadyIn {
                                        ArcaneChipTag("已在场")
                                    } else {
                                        Image(systemName: picked ? "checkmark.circle.fill" : "circle")
                                            .font(.system(size: 18))
                                            .foregroundStyle(picked ? theme.emeraldSuccess : theme.mutedText)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }

                        ArcaneButton("确认导入所选角色 (\(selectedIds.count))", variant: .brassPrimary, fullWidth: true) {
                            let chars = viewModel.campaignCharacters.filter { selectedIds.contains($0.id) }
                            viewModel.addPartyCharacters(chars)
                            dismiss()
                        }
                        .disabled(selectedIds.isEmpty)
                    }
                }
                .padding()
            }
        }
        .arcaneBackdrop(starSeed: 855, showStarMap: false)
    }
}

/// 【职责说明】：手动录入任意自定义参战单位（临时 NPC、机关陷阱、中立召唤物）。
/// 【设计模式】：MVVM Sheet View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CombatCustomCombatantSheet: View {
    @Environment(\.arcaneTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    @Bindable public var viewModel: CombatTrackerViewModel

    @State private var name: String = ""
    @State private var side: CombatantSide = .enemy
    @State private var hpText: String = "24"
    @State private var acText: String = "13"
    @State private var initBonus: Int = 2
    @State private var isHidden: Bool = false

    public init(viewModel: CombatTrackerViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(title: "自订参战单位", subtitle: "CUSTOM COMBATANT") {
                ArcaneButton("取消", variant: .ghostOutline, compact: true) {
                    dismiss()
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    ArcaneCard(padding: 14) {
                        VStack(alignment: .leading, spacing: 12) {
                            ArcaneTextField(label: "单位名称", placeholder: "如：蒸汽暗箭机关 / 码头巡警", text: $name)

                            Text("阵营立场")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.brassPrimary)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(CombatantSide.allCases) { s in
                                        let sel = side == s
                                        Button {
                                            side = s
                                        } label: {
                                            Text(s.displayName)
                                                .font(ArcaneTypography.microRune)
                                                .foregroundStyle(sel ? theme.textOnBrassButton : theme.secondaryText)
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 6)
                                                .background(sel ? theme.brassPrimary : theme.inputSlotBackground)
                                                .clipShape(Capsule())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }

                            HStack(spacing: 10) {
                                ArcaneTextField(label: "最大 HP", placeholder: "24", text: $hpText)
                                ArcaneTextField(label: "护甲 AC", placeholder: "13", text: $acText)
                            }

                            ArcaneStepper(title: "先攻敏捷修正", value: $initBonus, range: -5...15)

                            ArcaneToggleRow(
                                title: "初始对玩家隐藏（暗桩/伏兵）",
                                systemImage: "eye.slash",
                                isOn: $isHidden
                            )

                            ArcaneButton("加入战场", variant: .brassPrimary, fullWidth: true) {
                                let hp = max(1, Int(hpText) ?? 20)
                                let ac = max(0, Int(acText) ?? 12)
                                viewModel.addCustomCombatant(
                                    name: name,
                                    side: side,
                                    maxHP: hp,
                                    armorClass: ac,
                                    initiativeBonus: initBonus,
                                    isHidden: isHidden
                                )
                                dismiss()
                            }
                            .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                    }
                }
                .padding()
            }
        }
        .arcaneBackdrop(starSeed: 866, showStarMap: false)
    }
}
