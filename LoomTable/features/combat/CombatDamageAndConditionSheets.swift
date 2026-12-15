//
//  CombatDamageAndConditionSheets.swift
//  LoomTable
//
//  【职责说明】：实现先攻指挥台三大战术结算弹窗：单体与 AOE 群体伤疗/临时护盾结算台（13 种伤害类型、抗性弱点实时预览、目标豁免减半）、24 种原创条件目录选择器与死亡豁免控制台。
//  【设计模式】：MVVM Sheet Views + 管道预览。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸非标设计规范。
//

import SwiftUI

// MARK: - 伤害 / 治疗 / 护盾结算台（支持单体 & AOE 群体）

/// 【职责说明】：对单体或 AOE 群体参战目标执行伤害、治疗或临时护盾赋值的战术结算台，实时预览抗性/免疫/弱点折算与专注 DC。
/// 【设计模式】：MVVM Sheet View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CombatDamageAndHealSheet: View {
    public enum ActionMode: String, CaseIterable, Identifiable {
        case damage = "施加伤害"
        case heal = "生命治疗"
        case tempHP = "临时护盾"
        public var id: String { rawValue }
    }

    public enum ScopeMode: String, CaseIterable, Identifiable {
        case singleTarget = "单体目标"
        case batchAOE = "群体范围 (AOE)"
        public var id: String { rawValue }
    }

    @Environment(\.arcaneTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    public let target: CombatantEntry
    @Bindable public var viewModel: CombatTrackerViewModel

    @State private var scopeMode: ScopeMode = .singleTarget
    @State private var actionMode: ActionMode = .damage
    @State private var amountText: String = "8"
    @State private var selectedDamageType: CombatDamageType = .slashing
    @State private var sourceName: String = ""
    @State private var isCriticalHit: Bool = false
    @State private var ignoreResistance: Bool = false
    @State private var overflowToTempHP: Bool = false
    @State private var diceFormula: String = "2d6+2"

    // AOE 群体多选状态
    @State private var selectedAOEIds: Set<UUID> = []
    @State private var savedHalfIds: Set<UUID> = []

    public init(target: CombatantEntry, viewModel: CombatTrackerViewModel) {
        self.target = target
        self.viewModel = viewModel
    }

    private var numericAmount: Int {
        max(0, Int(amountText.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0)
    }

    private var liveDamagePreview: DamageResolutionReport {
        CombatDamageResolutionEngine.resolveDamage(
            CombatDamageRequest(
                rawAmount: numericAmount,
                damageType: selectedDamageType,
                sourceName: sourceName.isEmpty ? "行动打击" : sourceName,
                isCriticalHit: isCriticalHit,
                ignoreResistance: ignoreResistance
            ),
            against: target
        )
    }

    private var allCombatants: [CombatantEntry] {
        viewModel.encounter?.orderedCombatants ?? [target]
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(
                title: scopeMode == .singleTarget ? "伤疗结算台" : "范围群伤/群疗台",
                subtitle: scopeMode == .singleTarget ? "目标：\(target.displayName)" : "已选 \(selectedAOEIds.count) 名受波及单位"
            ) {
                ArcaneButton("关闭", variant: .ghostOutline, compact: true) {
                    dismiss()
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    if allCombatants.count > 1 && actionMode != .tempHP {
                        ArcaneSegmentedControl(options: ScopeMode.allCases, selection: $scopeMode) { $0.rawValue }
                    }

                    if scopeMode == .singleTarget {
                        singleTargetOverviewCard
                    } else {
                        aoeTargetSelectorCard
                    }

                    ArcaneSegmentedControl(options: ActionMode.allCases, selection: $actionMode) { $0.rawValue }
                        .onChange(of: actionMode) { _, next in
                            if next == .tempHP { scopeMode = .singleTarget }
                        }

                    ArcaneCard(padding: 14) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 10) {
                                ArcaneTextField(
                                    label: "数值",
                                    placeholder: "输入整数",
                                    text: $amountText,
                                    inputIdentifier: "combatDamage.amountField"
                                )

                                VStack(alignment: .leading, spacing: 4) {
                                    Text("快捷骰式推算")
                                        .font(ArcaneTypography.microRune)
                                        .foregroundStyle(theme.brassPrimary)
                                    HStack(spacing: 6) {
                                        TextField("2d6+2", text: $diceFormula)
                                            .textFieldStyle(.plain)
                                            .font(ArcaneTypography.numericSmall)
                                            .foregroundStyle(theme.primaryText)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 10)
                                            .background(theme.inputSlotBackground)
                                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                            .overlay {
                                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                    .stroke(theme.brassBorderStroke.opacity(0.45), lineWidth: 1)
                                            }

                                        ArcaneButton("掷入", variant: .parchmentSecondary, compact: true) {
                                            if let res = try? StandardDiceExpressionEvaluator().evaluate(diceFormula) {
                                                amountText = "\(max(1, res.totalResult))"
                                            }
                                        }
                                    }
                                }
                            }

                            HStack(spacing: 6) {
                                ForEach([3, 5, 8, 12, 18, 25], id: \.self) { val in
                                    Button("\(val)") {
                                        amountText = "\(val)"
                                    }
                                    .font(ArcaneTypography.numericSmall)
                                    .foregroundStyle(theme.brassBrightHighlight)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 6)
                                    .background(theme.inputSlotBackground)
                                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                                }
                            }

                            ArcaneTextField(
                                label: "来源说明",
                                placeholder: "如：长剑劈砍 / 炼金火瓶 / 治愈祷言",
                                text: $sourceName
                            )

                            if actionMode == .damage {
                                damageOptionsBlock
                            } else if actionMode == .heal && scopeMode == .singleTarget {
                                ArcaneToggleRow(
                                    title: "溢出治疗转化为临时护盾",
                                    subtitle: "适用于特定秘术或庇护特性",
                                    systemImage: "shield.lefthalf.filled",
                                    isOn: $overflowToTempHP
                                )
                            }
                        }
                    }

                    if actionMode == .damage {
                        if scopeMode == .singleTarget {
                            damagePreviewCard
                        } else {
                            aoePreviewCard
                        }
                    }

                    ArcaneButton(
                        confirmButtonTitle,
                        systemImage: actionMode == .damage ? "flame.fill" : "cross.case.fill",
                        variant: actionMode == .damage ? .crimsonDestructive : .brassPrimary,
                        fullWidth: true
                    ) {
                        commitAction()
                    }
                    .disabled(scopeMode == .batchAOE && selectedAOEIds.isEmpty)
                    .accessibilityIdentifier("combatDamage.applyButton")
                }
                .padding()
            }
        }
        .arcaneBackdrop(starSeed: 811, showStarMap: false)
        .onAppear {
            if selectedAOEIds.isEmpty {
                selectedAOEIds.insert(target.id)
            }
        }
    }

    private var confirmButtonTitle: String {
        if scopeMode == .batchAOE {
            return actionMode == .damage
                ? "批量施加范围伤害 (\(selectedAOEIds.count) 单位)"
                : "批量施加群体治疗 (\(selectedAOEIds.count) 单位)"
        }
        return actionMode == .damage ? "确认施加伤害" : (actionMode == .heal ? "确认生命治疗" : "确认赋予护盾")
    }

    private var singleTargetOverviewCard: some View {
        ArcaneCard(padding: 12) {
            VStack(alignment: .leading, spacing: 8) {
                ArcaneHealthBar(
                    currentHP: target.currentHP,
                    maxHP: target.maxHP,
                    temporaryHP: target.temporaryHP
                )
                HStack(spacing: 8) {
                    ArcaneChipTag("AC \(target.armorClass)", tintColor: theme.brassBrightHighlight)
                    if target.isConcentrating {
                        ArcaneChipTag("专注中：\(target.concentrationSpellName)", tintColor: theme.astralIndigo)
                    }
                    if !target.damageProfile.immuneTypes.isEmpty {
                        ArcaneChipTag("免疫 \(target.damageProfile.immuneTypes.map(\.displayName).joined(separator: "/"))", tintColor: theme.mutedText)
                    }
                    if !target.damageProfile.vulnerableTypes.isEmpty {
                        ArcaneChipTag("弱点 \(target.damageProfile.vulnerableTypes.map(\.displayName).joined(separator: "/"))", tintColor: theme.waxSealCrimson)
                    }
                }
            }
        }
    }

    private var aoeTargetSelectorCard: some View {
        ArcaneCard(padding: 12) {
            VStack(alignment: .leading, spacing: 8) {
                ArcaneSectionHeader("选择范围目标", subtitle: "可单独勾选是否豁免成功（原始伤害减半）") {
                    HStack(spacing: 6) {
                        ArcaneButton("全选敌方", variant: .parchmentSecondary, compact: true) {
                            selectedAOEIds = Set(allCombatants.filter { $0.side == .enemy || $0.side == .hazard }.map(\.id))
                        }
                        ArcaneButton("全选我方", variant: .parchmentSecondary, compact: true) {
                            selectedAOEIds = Set(allCombatants.filter { $0.side == .party || $0.side == .ally }.map(\.id))
                        }
                    }
                }

                ForEach(allCombatants) { unit in
                    let isPicked = selectedAOEIds.contains(unit.id)
                    let isSavedHalf = savedHalfIds.contains(unit.id)
                    HStack(spacing: 8) {
                        Button {
                            if isPicked { selectedAOEIds.remove(unit.id) } else { selectedAOEIds.insert(unit.id) }
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: isPicked ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(isPicked ? theme.brassBrightHighlight : theme.mutedText)
                                Text(unit.displayName)
                                    .font(ArcaneTypography.captionNote.weight(.semibold))
                                    .foregroundStyle(theme.primaryText)
                                Text("(\(unit.currentHP)/\(unit.maxHP))")
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(theme.mutedText)
                            }
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        if isPicked && actionMode == .damage {
                            Button {
                                if isSavedHalf { savedHalfIds.remove(unit.id) } else { savedHalfIds.insert(unit.id) }
                            } label: {
                                Text(isSavedHalf ? "豁免减半" : "未豁免")
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(isSavedHalf ? theme.textOnBrassButton : theme.secondaryText)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(isSavedHalf ? theme.emeraldSuccess : theme.inputSlotBackground)
                                    .clipShape(Capsule())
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

    private var damageOptionsBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("伤害属性（自动匹配免疫 / 抗性 / 弱点矩阵）")
                .font(ArcaneTypography.microRune)
                .foregroundStyle(theme.brassPrimary)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                ForEach(CombatDamageType.allCases) { dtype in
                    let selected = selectedDamageType == dtype
                    let relation = target.damageProfile.relation(for: dtype)
                    Button {
                        selectedDamageType = dtype
                    } label: {
                        VStack(spacing: 2) {
                            Text(dtype.displayName)
                                .font(ArcaneTypography.microRune)
                            if scopeMode == .singleTarget && relation != .normal {
                                Text(relation.shortBadge)
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(relation == .vulnerable ? theme.waxSealCrimson : theme.emeraldSuccess)
                            }
                        }
                        .foregroundStyle(selected ? theme.textOnBrassButton : theme.primaryText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background(selected ? Color(hex: dtype.accentHex) : theme.inputSlotBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(Color(hex: dtype.accentHex).opacity(selected ? 0.95 : 0.4), lineWidth: 1)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("combatDamage.type.\(dtype.rawValue)")
                }
            }

            if scopeMode == .singleTarget {
                ArcaneToggleRow(
                    title: "本次为暴击命中",
                    subtitle: "对 0 HP 濒死目标暴击将直接累积 2 次死亡豁免失败",
                    systemImage: "burst.fill",
                    isOn: $isCriticalHit
                )
            }
            ArcaneToggleRow(
                title: "忽略抗性减半（保留免疫）",
                subtitle: "适用于元素掌控专长或特定破防法术",
                systemImage: "bolt.shield.fill",
                isOn: $ignoreResistance
            )
        }
    }

    private var damagePreviewCard: some View {
        let preview = liveDamagePreview
        return ArcaneCard(accentColor: theme.waxSealCrimson, padding: 12) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("结算演算预览")
                        .font(ArcaneTypography.microRune)
                        .foregroundStyle(theme.waxSealCrimson)
                    Spacer()
                    Text("实扣 HP -\(preview.hpDeducted)")
                        .font(ArcaneTypography.numericMedium)
                        .foregroundStyle(theme.waxSealCrimson)
                }
                Text(preview.formulaBreakdown)
                    .font(ArcaneTypography.captionNote)
                    .foregroundStyle(theme.primaryText)
                if let concDC = preview.triggeredConcentrationSaveDC {
                    Text("⚠️ 击中后将触发 DC \(concDC) 体质专注豁免")
                        .font(ArcaneTypography.microRune)
                        .foregroundStyle(theme.candleAccent)
                }
            }
        }
    }

    private var aoePreviewCard: some View {
        let pickedUnits = allCombatants.filter { selectedAOEIds.contains($0.id) }
        return ArcaneCard(accentColor: theme.waxSealCrimson, padding: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text("AOE 群伤逐体演算预览")
                    .font(ArcaneTypography.microRune)
                    .foregroundStyle(theme.waxSealCrimson)
                ForEach(pickedUnits) { unit in
                    let halved = savedHalfIds.contains(unit.id)
                    let rep = CombatDamageResolutionEngine.resolveDamage(
                        CombatDamageRequest(
                            rawAmount: halved ? (numericAmount / 2) : numericAmount,
                            damageType: selectedDamageType,
                            sourceName: sourceName,
                            isCriticalHit: false,
                            ignoreResistance: ignoreResistance
                        ),
                        against: unit
                    )
                    HStack {
                        Text(unit.displayName)
                            .font(ArcaneTypography.captionNote.weight(.semibold))
                            .foregroundStyle(theme.primaryText)
                        if halved {
                            ArcaneChipTag("豁免减半", tintColor: theme.emeraldSuccess)
                        }
                        if rep.appliedRelation != .normal {
                            ArcaneChipTag(rep.appliedRelation.shortBadge, tintColor: theme.candleAccent)
                        }
                        Spacer()
                        Text("-\(rep.finalDamage)（剩 \(rep.updatedCombatant.currentHP)）")
                            .font(ArcaneTypography.numericSmall)
                            .foregroundStyle(theme.waxSealCrimson)
                    }
                }
            }
        }
    }

    private func commitAction() {
        if scopeMode == .batchAOE {
            let ids = allCombatants.filter { selectedAOEIds.contains($0.id) }.map(\.id)
            if actionMode == .damage {
                let pairs = ids.map { (id: $0, savedForHalf: savedHalfIds.contains($0)) }
                _ = viewModel.applyBatchAOEDamage(
                    targetIdsAndSavePassed: pairs,
                    rawAmount: numericAmount,
                    damageType: selectedDamageType,
                    sourceName: sourceName.isEmpty ? "范围奥术波及" : sourceName,
                    ignoreResistance: ignoreResistance
                )
            } else {
                viewModel.applyBatchAOEHealing(
                    targetIds: ids,
                    amount: numericAmount,
                    sourceName: sourceName.isEmpty ? "群体恢复祷言" : sourceName
                )
            }
            dismiss()
            return
        }

        switch actionMode {
        case .damage:
            _ = viewModel.applyDamage(
                to: target.id,
                request: CombatDamageRequest(
                    rawAmount: numericAmount,
                    damageType: selectedDamageType,
                    sourceName: sourceName.isEmpty ? "战术打击" : sourceName,
                    isCriticalHit: isCriticalHit,
                    ignoreResistance: ignoreResistance
                )
            )
        case .heal:
            viewModel.applyHealing(
                to: target.id,
                amount: numericAmount,
                sourceName: sourceName.isEmpty ? "战术治疗" : sourceName,
                convertOverflowToTempHP: overflowToTempHP
            )
        case .tempHP:
            viewModel.applyTemporaryHP(to: target.id, amount: numericAmount, stack: false)
        }
        dismiss()
    }
}

// MARK: - 24 种原创条件目录选择器

/// 【职责说明】：浏览 24 种原创条件并为其配置持续回合、豁免 DC 与来源后附加到参战单位。
/// 【设计模式】：MVVM Sheet View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CombatConditionPickerSheet: View {
    @Environment(\.arcaneTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    public let target: CombatantEntry
    @Bindable public var viewModel: CombatTrackerViewModel

    @State private var selectedCategory: ConditionCategory? = nil
    @State private var customConditionName: String = ""
    @State private var customRounds: Int = 3
    @State private var hasRoundLimit: Bool = true
    @State private var sourceName: String = ""

    public init(target: CombatantEntry, viewModel: CombatTrackerViewModel) {
        self.target = target
        self.viewModel = viewModel
    }

    private var displayedDefinitions: [OriginalConditionDefinition] {
        if let cat = selectedCategory {
            return OriginalConditionCatalog.conditions(in: cat)
        }
        return OriginalConditionCatalog.allConditions
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(title: "条件与异常状态", subtitle: "目标：\(target.displayName) · 原创 24 种条件目录") {
                ArcaneButton("完成", variant: .ghostOutline, compact: true) {
                    dismiss()
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    ArcaneCard(padding: 12) {
                        VStack(alignment: .leading, spacing: 8) {
                            ArcaneToggleRow(
                                title: "启用回合倒计时自动消退",
                                subtitle: hasRoundLimit ? "将在 \(customRounds) 轮后自动解除并写入编年" : "永久持续直至手动或豁免解除",
                                systemImage: "hourglass",
                                isOn: $hasRoundLimit
                            )
                            if hasRoundLimit {
                                ArcaneStepper(title: "持续轮次", value: $customRounds, range: 1...20)
                            }
                            ArcaneTextField(
                                label: "来源备注（可选）",
                                placeholder: "如：星渊主祭低语 / 毒蜂刺伤",
                                text: $sourceName
                            )
                        }
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            categoryChip(nil, title: "全部 24 项")
                            ForEach(ConditionCategory.allCases) { cat in
                                categoryChip(cat, title: cat.displayName)
                            }
                        }
                    }

                    ForEach(displayedDefinitions) { def in
                        let conflict = OriginalConditionCatalog.evaluateConflict(adding: def, against: target.conditions)
                        HStack(spacing: 10) {
                            ArcaneSigilCanvas(emblem: def.emblem, accentColor: Color(hex: def.accentHex))
                                .frame(width: 34, height: 34)

                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 6) {
                                    Text(def.name)
                                        .font(ArcaneTypography.cardTitle)
                                        .foregroundStyle(theme.primaryText)
                                    if let saveKey = def.defaultSaveAttributeKey, let dc = def.defaultSaveDC {
                                        ArcaneChipTag("\(saveKey) DC \(dc)")
                                    }
                                    if conflict.isBlocked {
                                        ArcaneChipTag("互斥", tintColor: theme.waxSealCrimson)
                                    }
                                }
                                Text(def.mechanicalEffect)
                                    .font(ArcaneTypography.captionNote)
                                    .foregroundStyle(theme.secondaryText)
                                    .lineLimit(2)
                            }

                            Spacer()

                            ArcaneButton("附加", variant: .brassPrimary, compact: true) {
                                let cond = def.makeRuntimeCondition(
                                    roundsOverride: hasRoundLimit ? customRounds : nil,
                                    sourceName: sourceName
                                )
                                viewModel.addCondition(cond, to: target.id)
                                dismiss()
                            }
                            .disabled(conflict.isBlocked)
                            .accessibilityIdentifier("combatCondition.add.\(def.id)")
                        }
                        .padding(10)
                        .background(theme.cardSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(Color(hex: def.accentHex).opacity(0.45), lineWidth: 1)
                        }
                    }

                    ArcaneCard(padding: 12) {
                        VStack(alignment: .leading, spacing: 8) {
                            ArcaneSectionHeader("自订桌规条件")
                            HStack(spacing: 8) {
                                ArcaneTextField(label: "自定义名称", placeholder: "如：潮汐印记", text: $customConditionName)
                                ArcaneButton("添加", variant: .parchmentSecondary, compact: true) {
                                    let clean = customConditionName.trimmingCharacters(in: .whitespacesAndNewlines)
                                    guard !clean.isEmpty else { return }
                                    viewModel.addCondition(
                                        CombatCondition(
                                            name: clean,
                                            remainingRounds: hasRoundLimit ? customRounds : nil,
                                            sourceName: sourceName
                                        ),
                                        to: target.id
                                    )
                                    dismiss()
                                }
                                .padding(.top, 16)
                            }
                        }
                    }
                }
                .padding()
            }
        }
        .arcaneBackdrop(starSeed: 822, showStarMap: false)
    }

    private func categoryChip(_ cat: ConditionCategory?, title: String) -> some View {
        let selected = selectedCategory == cat
        return Button {
            selectedCategory = cat
        } label: {
            Text(title)
                .font(ArcaneTypography.microRune)
                .foregroundStyle(selected ? theme.textOnBrassButton : theme.secondaryText)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(selected ? theme.brassPrimary : theme.cardSurface)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 死亡豁免控制台弹窗

/// 【职责说明】：为 0 HP 单位提供一键投掷 d20 死亡豁免或手动录入成功/失败计数的专用控制台。
/// 【设计模式】：MVVM Sheet View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CombatDeathSaveSheet: View {
    @Environment(\.arcaneTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    public let target: CombatantEntry
    @Bindable public var viewModel: CombatTrackerViewModel
    @State private var lastMessage: String?

    public init(target: CombatantEntry, viewModel: CombatTrackerViewModel) {
        self.target = target
        self.viewModel = viewModel
    }

    private var latestUnit: CombatantEntry {
        viewModel.encounter?.combatants.first(where: { $0.id == target.id }) ?? target
    }

    public var body: some View {
        let unit = latestUnit
        VStack(spacing: 0) {
            ArcaneTopBar(title: "生死边缘 · 死亡豁免", subtitle: unit.displayName) {
                ArcaneButton("收起", variant: .ghostOutline, compact: true) {
                    dismiss()
                }
            }

            VStack(spacing: ArcaneMetrics.spacingM) {
                ArcaneCard(accentColor: theme.waxSealCrimson, showCandleGlow: true, padding: 18) {
                    VStack(spacing: 14) {
                        WaxSealCanvas(sealColor: theme.waxSealCrimson, emblem: .hourglass)
                            .frame(width: 56, height: 56)

                        Text("成功 \(unit.deathSaveSuccesses)/3  ·  失败 \(unit.deathSaveFailures)/3")
                            .font(ArcaneTypography.numericLarge)
                            .foregroundStyle(theme.primaryText)

                        Text(unit.isStabilized ? "当前伤势已稳定，等待复苏" : "投掷纯 1d20：≥10 成功，20 复苏 1 HP，1 计 2 败")
                            .font(ArcaneTypography.captionNote)
                            .foregroundStyle(theme.secondaryText)
                            .multilineTextAlignment(.center)

                        if let lastMessage {
                            Text(lastMessage)
                                .font(ArcaneTypography.captionNote.weight(.semibold))
                                .foregroundStyle(theme.brassBrightHighlight)
                                .multilineTextAlignment(.center)
                        }

                        ArcaneButton("投掷 d20 死亡豁免", systemImage: "die.face.5.fill", variant: .brassPrimary, fullWidth: true) {
                            if let res = viewModel.performDeathSaveRoll(for: unit.id) {
                                lastMessage = res.chronicleMessage
                            }
                        }

                        HStack(spacing: 10) {
                            ArcaneButton("手动成功 (+1)", variant: .parchmentSecondary, fullWidth: true) {
                                if let res = viewModel.recordDeathSaveOutcome(naturalD20: 15, for: unit.id) {
                                    lastMessage = res.chronicleMessage
                                }
                            }
                            ArcaneButton("手动失败 (+1)", variant: .crimsonDestructive, fullWidth: true) {
                                if let res = viewModel.recordDeathSaveOutcome(naturalD20: 5, for: unit.id) {
                                    lastMessage = res.chronicleMessage
                                }
                            }
                        }
                    }
                }
                Spacer()
            }
            .padding()
        }
        .arcaneBackdrop(starSeed: 833, showStarMap: false)
    }
}
