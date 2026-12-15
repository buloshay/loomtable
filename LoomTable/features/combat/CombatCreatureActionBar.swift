//
//  CombatCreatureActionBar.swift
//  LoomTable
//
//  【职责说明】：在先攻指挥台展开的原创生物卡中渲染该生物的专属特质、战斗动作、豁免 DC 与传奇动作点快捷掷骰栏，一键联动骰子引擎落库与战局编年。
//  【设计模式】：组合子视图 (Composed Subview) + 命令代理。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸非标设计规范。
//

import SwiftUI

/// 【职责说明】：展示参战生物关联的原创图鉴动作与特质，并提供一键命中/伤害掷骰与传奇动作消耗。
/// 【设计模式】：MVVM Subview。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CombatCreatureActionBar: View {
    @Environment(\.arcaneTheme) private var theme
    public let combatant: CombatantEntry
    @Bindable public var viewModel: CombatTrackerViewModel

    @State private var lastActionRollBanner: String?

    public init(combatant: CombatantEntry, viewModel: CombatTrackerViewModel) {
        self.combatant = combatant
        self.viewModel = viewModel
    }

    private var template: OriginalCreatureTemplate? {
        guard let tid = combatant.templateId else { return nil }
        return BestiaryCatalog.find(id: tid)
    }

    public var body: some View {
        if let tpl = template {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("生物战术动作库 · \(tpl.formattedCR)")
                        .font(ArcaneTypography.microRune)
                        .foregroundStyle(theme.brassBrightHighlight)
                    Spacer()
                    if combatant.legendaryActionsMax > 0 {
                        ArcaneChipTag(
                            "传奇动作 \(combatant.legendaryActionsCurrent)/\(combatant.legendaryActionsMax)",
                            tintColor: theme.candleAccent
                        )
                    }
                }

                // 伤害抗性与弱点快速速览
                if !tpl.damageProfile.immuneTypes.isEmpty || !tpl.damageProfile.resistantTypes.isEmpty || !tpl.damageProfile.vulnerableTypes.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            if !tpl.damageProfile.immuneTypes.isEmpty {
                                ArcaneChipTag("免:\(tpl.damageProfile.immuneTypes.map(\.displayName).joined(separator: "/"))", tintColor: theme.mutedText)
                            }
                            if !tpl.damageProfile.resistantTypes.isEmpty {
                                ArcaneChipTag("抗:\(tpl.damageProfile.resistantTypes.map(\.displayName).joined(separator: "/"))", tintColor: theme.emeraldSuccess)
                            }
                            if !tpl.damageProfile.vulnerableTypes.isEmpty {
                                ArcaneChipTag("弱:\(tpl.damageProfile.vulnerableTypes.map(\.displayName).joined(separator: "/"))", tintColor: theme.waxSealCrimson)
                            }
                        }
                    }
                }

                // 特性精简展示
                ForEach(tpl.traits) { trait in
                    Text("✦ \(trait.name)：\(trait.description)")
                        .font(.system(size: 11))
                        .foregroundStyle(theme.secondaryText)
                }

                // 可一键投掷的动作清单
                ForEach(tpl.actions) { action in
                    actionRow(action)
                }

                if let lastActionRollBanner {
                    Text(lastActionRollBanner)
                        .font(ArcaneTypography.microRune)
                        .foregroundStyle(theme.emeraldSuccess)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(theme.emeraldSuccess.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
            }
            .padding(10)
            .background(theme.inputSlotBackground)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(theme.brassBorderStroke.opacity(0.32), lineWidth: 1)
            }
        }
    }

    private func actionRow(_ action: CreatureAction) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                Text(action.name)
                    .font(ArcaneTypography.captionNote.weight(.semibold))
                    .foregroundStyle(theme.primaryText)
                if action.isLegendaryAction {
                    ArcaneChipTag("传奇×\(action.legendaryCost)", tintColor: theme.candleAccent)
                }
                if let saveKey = action.saveAttributeKey, let dc = action.saveDC {
                    ArcaneChipTag("\(saveKey) DC \(dc)", tintColor: theme.astralIndigo)
                }
                Spacer()
            }

            Text(action.summary)
                .font(.system(size: 11))
                .foregroundStyle(theme.mutedText)

            HStack(spacing: 8) {
                if let atk = action.attackExpression {
                    Button {
                        if let rep = viewModel.executeCreatureActionRoll(actor: combatant, action: action, isAttackRoll: true) {
                            lastActionRollBanner = "\(action.name) 命中：\(rep.breakdownFormula)"
                        }
                    } label: {
                        Text("掷命中 \(atk)")
                            .font(ArcaneTypography.microRune)
                            .foregroundStyle(theme.textOnBrassButton)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(theme.brassPrimary)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("combatAction.attack.\(action.name)")
                }

                if let dmg = action.damageExpression {
                    Button {
                        if let rep = viewModel.executeCreatureActionRoll(actor: combatant, action: action, isAttackRoll: false) {
                            let dtype = action.damageType?.displayName ?? ""
                            lastActionRollBanner = "\(action.name) 伤害：\(rep.totalResult) \(dtype)（\(rep.breakdownFormula)）"
                        }
                    } label: {
                        Text("掷伤害 \(dmg)\(action.damageType.map { " \($0.displayName)" } ?? "")")
                            .font(ArcaneTypography.microRune)
                            .foregroundStyle(theme.primaryText)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(Color(hex: action.damageType?.accentHex ?? "#D95F4D").opacity(0.28))
                            .clipShape(Capsule())
                            .overlay {
                                Capsule().stroke(Color(hex: action.damageType?.accentHex ?? "#D95F4D").opacity(0.75), lineWidth: 1)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("combatAction.damage.\(action.name)")
                }
            }
        }
        .padding(8)
        .background(theme.cardSurface.opacity(0.85))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
