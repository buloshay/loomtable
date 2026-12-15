//
//  CharacterRestAndLevelUpSheets.swift
//  LoomTable
//
//  【职责说明】：提供角色「短休/长休整备仪式面板」与「1~20 级升级结算向导」，所有提交均通过可撤销命令写入持久层。
//  【设计模式】：向导模态视图 + 命令消费端。
//  【设计原则】：遵循单一职责原则 (SRP) 与非标星图羊皮纸设计规范。
//

import SwiftUI

// MARK: - 1. 短休 / 长休仪式面板

/// 【职责说明】：允许玩家选择短休（自定义花费生命骰颗数回血、恢复短休资源与契约位）或长休（全状态恢复）。
/// 【设计模式】：MVVM Sheet View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CharacterRestSheet: View {
    @Environment(\.arcaneTheme) private var theme
    private let container: AppContainer
    private let character: Character

    @State private var isLongRestMode: Bool = false
    @State private var hitDiceToSpend: Int = 1

    public init(character: Character, container: AppContainer) {
        self.character = character
        self.container = container
        let remaining = character.vitality.remainingHitDice(forLevel: character.levelOrTier)
        self._hitDiceToSpend = State(initialValue: remaining > 0 ? 1 : 0)
    }

    public var body: some View {
        let strategy = container.rulesetRegistry.strategy(for: character.rulesetKind)
        let remainingDice = character.vitality.remainingHitDice(forLevel: character.levelOrTier)
        let conMod = CharacterCombatCalculator.attributeModifier(for: "CON", in: character, strategy: strategy)

        VStack(spacing: 0) {
            ArcaneTopBar(title: "营地休整 · \(character.name)", subtitle: "生命骰 \(remainingDice)/\(character.levelOrTier) (\(character.vitality.hitDieKind.label))") {
                ArcaneButton("取消", variant: .ghostOutline, compact: true) {
                    container.router.dismissSheet()
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    ArcaneCard(padding: 14) {
                        VStack(alignment: .leading, spacing: 12) {
                            ArcaneSectionHeader("选择休整方式")
                            HStack(spacing: 10) {
                                ArcaneChipTag("短休（消耗生命骰）", tintColor: theme.brassBrightHighlight, isSelected: !isLongRestMode) {
                                    isLongRestMode = false
                                }
                                .accessibilityIdentifier("restSheet.shortRestTab")

                                ArcaneChipTag("长休（全状态恢复）", tintColor: theme.emeraldSuccess, isSelected: isLongRestMode) {
                                    isLongRestMode = true
                                }
                                .accessibilityIdentifier("restSheet.longRestTab")
                            }
                        }
                    }

                    if !isLongRestMode {
                        ArcaneCard(padding: 14) {
                            VStack(alignment: .leading, spacing: 12) {
                                ArcaneSectionHeader("短休生命骰回复", subtitle: "每枚投掷 1\(character.vitality.hitDieKind.label) + 体质(\(conMod >= 0 ? "+\(conMod)" : "\(conMod)"))")
                                ArcaneHealthBar(currentHP: character.currentHP, maxHP: character.maxHP, temporaryHP: character.temporaryHP)

                                ArcaneStepper(
                                    title: "花费生命骰颗数",
                                    subtitle: "当前可用 \(remainingDice) 枚",
                                    value: $hitDiceToSpend,
                                    range: 0...max(0, remainingDice)
                                )

                                let shortRestPreviewPools = character.resourcePools.filter {
                                    $0.recoveryCadence.contains("短休") || $0.recoveryCadence.contains("小憩")
                                }
                                if !shortRestPreviewPools.isEmpty {
                                    ArcaneDivider()
                                    Text("以下短休资源将同步回满：\(shortRestPreviewPools.map(\.name).joined(separator: "、"))")
                                        .font(ArcaneTypography.captionNote)
                                        .foregroundStyle(theme.emeraldSuccess)
                                }
                                if character.spellbook.recoversSlotsOnShortRest {
                                    Text("契约施法传承：短休即自动恢复全部契约法术位")
                                        .font(ArcaneTypography.captionNote)
                                        .foregroundStyle(theme.astralIndigo)
                                }
                            }
                        }
                    } else {
                        ArcaneCard(padding: 14) {
                            VStack(alignment: .leading, spacing: 10) {
                                ArcaneSectionHeader("长休结算预览", subtitle: "整夜安眠后的全面复位")
                                Text("• 生命值将从 \(character.currentHP) 回满至 \(character.maxHP) HP")
                                    .font(ArcaneTypography.captionNote)
                                    .foregroundStyle(theme.primaryText)
                                Text("• 恢复至少 \(max(1, character.levelOrTier / 2)) 枚已消耗生命骰")
                                    .font(ArcaneTypography.captionNote)
                                    .foregroundStyle(theme.primaryText)
                                Text("• 恢复全部环阶法术位、意志力及所有职业专属资源池")
                                    .font(ArcaneTypography.captionNote)
                                    .foregroundStyle(theme.primaryText)
                                Text("• 清空死亡豁免计数，并令力竭阶数降低 1 级（如有）")
                                    .font(ArcaneTypography.captionNote)
                                    .foregroundStyle(theme.secondaryText)
                            }
                        }
                    }
                }
                .padding(ArcaneMetrics.spacingM)
            }

            VStack(spacing: 0) {
                ArcaneDivider()
                ArcaneButton(
                    isLongRestMode ? "完成长休并恢复全额" : "投掷生命骰并完成短休",
                    systemImage: isLongRestMode ? "moon.stars.fill" : "flame.fill",
                    variant: .brassPrimary,
                    fullWidth: true
                ) {
                    executeRest(strategy: strategy)
                }
                .accessibilityIdentifier("restSheet.confirmButton")
                .padding(.horizontal, ArcaneMetrics.spacingM)
                .padding(.vertical, 10)
            }
            .background(theme.navigationBarBackground.opacity(0.95))
        }
        .arcaneBackdrop(starSeed: 511, showStarMap: true)
    }

    private func executeRest(strategy: any IRulesetStrategy) {
        let result: RestSettlementResult
        if isLongRestMode {
            result = RestAndVitalityEngine.performLongRest(on: character)
        } else {
            result = RestAndVitalityEngine.performShortRest(
                on: character,
                hitDiceToSpend: hitDiceToSpend,
                strategy: strategy
            )
        }

        do {
            let cmd = CharacterRestCommand(
                previous: character,
                rested: result.updatedCharacter,
                isLongRest: result.isLongRest,
                generatedDiceRoll: result.diceRollRecord,
                repository: container.characterRepository,
                diceRollRepository: container.diceRollRepository,
                eventBus: container.eventBus
            )
            try container.commandHistory.perform(cmd)
            container.router.showToast(result.summaryText, tone: .emeraldSuccess)
            container.router.dismissSheet()
        } catch {
            container.router.showToast("休整结算失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }
}

// MARK: - 2. 角色升级向导

/// 【职责说明】：1~20 级升级向导视图，支持固定均值/随机掷生命骰、子职抉择、属性提升(ASI)/专长选取并可撤销执行。
/// 【设计模式】：MVVM Sheet View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CharacterLevelUpSheet: View {
    @Environment(\.arcaneTheme) private var theme
    private let container: AppContainer
    private let character: Character

    @State private var hpMode: LevelUpHPGainMode = .fixedAverage
    @State private var rolledDieValue: Int? = nil
    @State private var selectedSubclassTitle: String = ""
    @State private var useFeatInsteadOfASI: Bool = false
    @State private var primaryAttrKey: String = "STR"
    @State private var secondaryAttrKey: String = ""
    @State private var chosenFeat: FeatBlueprint? = nil
    @State private var customNote: String = ""

    public init(character: Character, container: AppContainer) {
        self.character = character
        self.container = container
        self._selectedSubclassTitle = State(initialValue: character.subclassOrSpecialty)
        let firstKey = character.attributes.first(where: \.isPrimary)?.key ?? character.attributes.first?.key ?? "STR"
        self._primaryAttrKey = State(initialValue: firstKey)
    }

    public var body: some View {
        let strategy = container.rulesetRegistry.strategy(for: character.rulesetKind)
        let blueprint = ArchetypeCatalog.blueprint(id: character.archetypeTemplateId)
            ?? ArchetypeCatalog.blueprint(matchingClassName: character.archetypeOrClass)
        let preview = CharacterProgressionEngine.makeLevelUpPreview(
            for: character,
            blueprint: blueprint,
            strategy: strategy
        )

        VStack(spacing: 0) {
            ArcaneTopBar(
                title: "晋升仪轨 · \(character.name)",
                subtitle: "Lv.\(preview.currentLevel) → Lv.\(preview.nextLevel)"
            ) {
                ArcaneButton("取消", variant: .ghostOutline, compact: true) {
                    container.router.dismissSheet()
                }
            }

            if character.levelOrTier >= 20 {
                ArcaneEmptyState(
                    title: "已达传奇满级 20 级",
                    message: "当前角色已登顶 20 级传奇殿堂，可通过角色构建工坊继续自定义传奇恩惠与专长。",
                    dieKind: .d20
                )
                .padding()
                Spacer()
            } else {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: ArcaneMetrics.spacingM) {
                        summaryBanner(preview: preview)
                        hpGainSection(preview: preview)
                        if preview.unlocksSubclassSelection && !preview.availableSubclasses.isEmpty {
                            subclassSelectionSection(preview: preview)
                        }
                        if preview.grantsASIOrFeat {
                            asiOrFeatSection
                        }
                        featuresAndSlotsPreviewSection(preview: preview)
                    }
                    .padding(ArcaneMetrics.spacingM)
                }

                VStack(spacing: 0) {
                    ArcaneDivider()
                    ArcaneButton(
                        "确认晋升至 \(preview.nextLevel) 级",
                        systemImage: "arrow.up.circle.fill",
                        variant: .brassPrimary,
                        fullWidth: true
                    ) {
                        commitLevelUp(blueprint: blueprint, strategy: strategy)
                    }
                    .accessibilityIdentifier("levelUpSheet.confirmButton")
                    .padding(.horizontal, ArcaneMetrics.spacingM)
                    .padding(.vertical, 10)
                }
                .background(theme.navigationBarBackground.opacity(0.95))
            }
        }
        .arcaneBackdrop(starSeed: 619, showStarMap: true)
    }

    private func summaryBanner(preview: LevelUpPreview) -> some View {
        ArcaneCard(accentColor: theme.brassBrightHighlight, showCandleGlow: true, padding: 14) {
            HStack(spacing: 12) {
                ArcaneStatBadge(title: "新等级", scoreText: "Lv.\(preview.nextLevel)", evaluationText: "原 Lv.\(preview.currentLevel)", isHighlighted: true)
                ArcaneStatBadge(title: "熟练加值", scoreText: "+\(preview.newProficiencyBonus)", evaluationText: preview.newProficiencyBonus > preview.oldProficiencyBonus ? "↑ 提升" : "维持")
                if preview.newResourceMaximum > 0 {
                    ArcaneStatBadge(title: "职业资源", scoreText: "\(preview.newResourceMaximum)", evaluationText: "上限")
                }
            }
        }
    }

    private func hpGainSection(preview: LevelUpPreview) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("生命值上限提升", subtitle: "生命骰 \(preview.hitDie.label) · 体质调整 \(preview.constitutionModifier >= 0 ? "+\(preview.constitutionModifier)" : "\(preview.constitutionModifier)")")

                HStack(spacing: 8) {
                    ForEach(LevelUpHPGainMode.allCases) { mode in
                        ArcaneChipTag(mode.displayName, tintColor: theme.brassBrightHighlight, isSelected: hpMode == mode) {
                            hpMode = mode
                            if mode == .rollHitDie && rolledDieValue == nil {
                                rolledDieValue = Int.random(in: 1...preview.hitDie.rawValue)
                            }
                        }
                    }
                }

                if hpMode == .fixedAverage {
                    Text("稳健均值：固定获得 +\(preview.fixedHPGain) 最大生命值")
                        .font(ArcaneTypography.captionNote.weight(.semibold))
                        .foregroundStyle(theme.emeraldSuccess)
                } else {
                    HStack {
                        let rolled = rolledDieValue ?? ((preview.hitDie.rawValue / 2) + 1)
                        let gain = max(1, rolled + preview.constitutionModifier + preview.featBonusHPPerLevel)
                        Text("掷骰 \(preview.hitDie.label) 结果：\(rolled) → 总计 +\(gain) HP")
                            .font(ArcaneTypography.captionNote.weight(.semibold))
                            .foregroundStyle(theme.brassBrightHighlight)
                        Spacer()
                        ArcaneButton("重掷生命骰", systemImage: "dice.fill", variant: .parchmentSecondary, compact: true) {
                            rolledDieValue = Int.random(in: 1...preview.hitDie.rawValue)
                            container.sensoryDispatcher.dispatch(.diceClatter)
                        }
                    }
                }
            }
        }
    }

    private func subclassSelectionSection(preview: LevelUpPreview) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("选择专精分支子职", subtitle: "本次升级解锁流派分支抉择")
                ForEach(preview.availableSubclasses) { sub in
                    let selected = selectedSubclassTitle == sub.title
                    Button {
                        selectedSubclassTitle = sub.title
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(sub.title)
                                    .font(ArcaneTypography.captionNote.weight(.bold))
                                    .foregroundStyle(theme.primaryText)
                                Spacer()
                                if selected {
                                    ArcaneChipTag("已选定", tintColor: theme.emeraldSuccess, isSelected: true)
                                }
                            }
                            Text(sub.tagline)
                                .font(.system(size: 11))
                                .foregroundStyle(theme.secondaryText)
                        }
                        .padding(10)
                        .background(selected ? theme.cardElevatedSurface : theme.inputSlotBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(selected ? theme.brassBrightHighlight : theme.brassBorderStroke.opacity(0.35), lineWidth: 1)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var asiOrFeatSection: some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("属性提升 (ASI) 或专长突破")
                HStack(spacing: 8) {
                    ArcaneChipTag("属性强化 (+2 / +1+1)", isSelected: !useFeatInsteadOfASI) {
                        useFeatInsteadOfASI = false
                        chosenFeat = nil
                    }
                    ArcaneChipTag("习得新专长", isSelected: useFeatInsteadOfASI) {
                        useFeatInsteadOfASI = true
                    }
                }

                if !useFeatInsteadOfASI {
                    Text("主加属性（+\(secondaryAttrKey.isEmpty ? "2" : "1")）：")
                        .font(ArcaneTypography.microRune)
                        .foregroundStyle(theme.mutedText)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(character.attributes) { attr in
                                ArcaneChipTag("\(attr.label) (\(attr.score))", isSelected: primaryAttrKey == attr.key) {
                                    primaryAttrKey = attr.key
                                }
                            }
                        }
                    }
                    Text("可选第二属性（选择则各 +1）：")
                        .font(ArcaneTypography.microRune)
                        .foregroundStyle(theme.mutedText)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ArcaneChipTag("单属性 +2", isSelected: secondaryAttrKey.isEmpty) {
                                secondaryAttrKey = ""
                            }
                            ForEach(character.attributes.filter { $0.key != primaryAttrKey }) { attr in
                                ArcaneChipTag("\(attr.label) +1", isSelected: secondaryAttrKey == attr.key) {
                                    secondaryAttrKey = (secondaryAttrKey == attr.key) ? "" : attr.key
                                }
                            }
                        }
                    }
                } else {
                    ForEach(FeatCatalog.allFeats.prefix(12)) { feat in
                        let eval = FeatPrerequisiteEvaluator.evaluate(feat, for: character)
                        if eval.isEligible && !eval.isAlreadySelected {
                            Button {
                                chosenFeat = feat
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(feat.title)
                                            .font(ArcaneTypography.captionNote.weight(.bold))
                                            .foregroundStyle(theme.primaryText)
                                        Text(feat.tagline)
                                            .font(.system(size: 11))
                                            .foregroundStyle(theme.secondaryText)
                                    }
                                    Spacer()
                                    if chosenFeat?.id == feat.id {
                                        ArcaneChipTag("已选中", tintColor: theme.emeraldSuccess, isSelected: true)
                                    }
                                }
                                .padding(8)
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

    private func featuresAndSlotsPreviewSection(preview: LevelUpPreview) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                ArcaneSectionHeader("本次晋升解锁内容")
                ForEach(preview.unlockedClassFeatures) { feat in
                    VStack(alignment: .leading, spacing: 2) {
                        Text("• \(feat.title)")
                            .font(ArcaneTypography.captionNote.weight(.bold))
                            .foregroundStyle(theme.brassBrightHighlight)
                        Text(feat.detail)
                            .font(.system(size: 11))
                            .foregroundStyle(theme.secondaryText)
                    }
                }
                if !preview.updatedSlotPools.isEmpty {
                    ArcaneDivider()
                    Text("法术位扩容：\(preview.updatedSlotPools.map { "\($0.circle)环:\($0.maxSlots)" }.joined(separator: " / "))")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.astralIndigo)
                }
            }
        }
    }

    private func commitLevelUp(blueprint: ArchetypeClassBlueprint?, strategy: any IRulesetStrategy) {
        var increments: [String: Int] = [:]
        if !useFeatInsteadOfASI {
            if secondaryAttrKey.isEmpty {
                increments[primaryAttrKey] = 2
            } else {
                increments[primaryAttrKey] = 1
                increments[secondaryAttrKey] = 1
            }
        }
        let decision = LevelUpDecision(
            hpGainMode: hpMode,
            rolledHitDieValue: rolledDieValue,
            chosenSubclassTitle: selectedSubclassTitle.isEmpty ? nil : selectedSubclassTitle,
            asiAttributeIncrements: increments,
            chosenFeat: useFeatInsteadOfASI ? chosenFeat : nil,
            customNote: customNote
        )
        let leveled = CharacterProgressionEngine.applyLevelUp(
            to: character,
            decision: decision,
            blueprint: blueprint,
            strategy: strategy
        )

        do {
            let cmd = LevelUpCharacterCommand(
                previous: character,
                leveledUp: leveled,
                repository: container.characterRepository,
                eventBus: container.eventBus
            )
            try container.commandHistory.perform(cmd)
            container.router.showToast("「\(leveled.name)」成功晋升至 \(leveled.levelOrTier) 级！", tone: .emeraldSuccess)
            container.router.dismissSheet()
        } catch {
            container.router.showToast("升级失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }
}
