//
//  CharacterFullSheetView.swift
//  LoomTable
//
//  【职责说明】：单页综合角色.sheet 羊皮纸总览视图，集属性、豁免、技能、装备、攻击、法术与传记于一屏，并支持 `ImageRenderer` 2x 高清长图生成与分享导出。
//  【设计模式】：静态渲染投影视图 + 导出服务协同。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸非标美学。
//

import SwiftUI
import UIKit

/// 【职责说明】：可渲染成离屏高清 PNG 长图的纯净羊皮纸综合角色卡布局。
/// 【设计模式】：Pure Poster Renderer View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CharacterPosterContentView: View {
    @Environment(\.arcaneTheme) private var theme
    public let character: Character
    public let strategy: any IRulesetStrategy
    public let campaignTitle: String?

    public init(character: Character, strategy: any IRulesetStrategy, campaignTitle: String?) {
        self.character = character
        self.strategy = strategy
        self.campaignTitle = campaignTitle
    }

    public var body: some View {
        let ac = CharacterCombatCalculator.calculateArmorClass(for: character, strategy: strategy)
        let attacks = CharacterCombatCalculator.deriveWeaponAttacks(for: character, strategy: strategy)
        let skills = CharacterCombatCalculator.computeSkills(for: character, strategy: strategy)
        let saves = CharacterCombatCalculator.computeSavingThrows(for: character, strategy: strategy)
        let passives = CharacterCombatCalculator.passiveScores(for: character, strategy: strategy)
        let accent = Color(hex: character.accentHex)

        VStack(alignment: .leading, spacing: 14) {
            // 1. 顶部纹章抬头
            HStack(spacing: 14) {
                ProceduralHeraldryCanvas(config: character.resolvedHeraldry, showMottoRibbon: true)
                    .frame(width: 82, height: 82)

                VStack(alignment: .leading, spacing: 4) {
                    Text("织局 · LOOMTABLE 角色全卷")
                        .font(ArcaneTypography.microRune)
                        .foregroundStyle(theme.brassPrimary)
                    Text(character.name)
                        .font(ArcaneTypography.displayHero)
                        .foregroundStyle(theme.primaryText)
                    Text("\(character.ancestryOrOrigin) · \(character.archetypeOrClass) \(character.subclassOrSpecialty.isEmpty ? "" : "(\(character.subclassOrSpecialty))") · \(strategy.tierTerm) \(character.levelOrTier)")
                        .font(ArcaneTypography.captionNote.weight(.semibold))
                        .foregroundStyle(theme.secondaryText)
                    if let campaignTitle {
                        Text("所属战役：《\(campaignTitle)》")
                            .font(ArcaneTypography.microRune)
                            .foregroundStyle(theme.emeraldSuccess)
                    }
                }
                Spacer()
            }
            .padding(14)
            .background(theme.cardElevatedSurface)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(accent.opacity(0.65), lineWidth: 1.5)
            }

            // 2. 战斗核心数字带
            HStack(spacing: 8) {
                ArcaneStatBadge(title: "生命值", scoreText: "\(character.currentHP)/\(character.maxHP)", evaluationText: character.temporaryHP > 0 ? "盾+\(character.temporaryHP)" : "HP", isHighlighted: true)
                ArcaneStatBadge(title: strategy.defenseTerm, scoreText: "\(ac.totalAC)", evaluationText: ac.equippedArmorName ?? "基础")
                ArcaneStatBadge(title: "先攻", scoreText: character.initiativeBonus >= 0 ? "+\(character.initiativeBonus)" : "\(character.initiativeBonus)", evaluationText: "顺位")
                ArcaneStatBadge(title: "被动察觉", scoreText: "\(passives.perception)", evaluationText: "洞察 \(passives.insight)")
            }

            // 3. 六维/多维属性
            if !character.attributes.isEmpty {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(character.attributes) { attr in
                        ArcaneStatBadge(
                            title: "\(attr.label) (\(attr.key))",
                            scoreText: "\(attr.effectiveScore)",
                            evaluationText: strategy.formatAttributeEvaluation(for: attr),
                            isHighlighted: attr.isPrimary
                        )
                    }
                }
            }

            // 4. 双栏：豁免与技能 / 攻势与资源
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("豁免与专精技能")
                        .font(ArcaneTypography.sectionHeader)
                        .foregroundStyle(theme.brassBrightHighlight)
                    ForEach(saves.prefix(6)) { sv in
                        HStack {
                            Text(sv.isProficient ? "◆ \(sv.name)" : "◇ \(sv.name)")
                                .font(.system(size: 12))
                                .foregroundStyle(theme.primaryText)
                            Spacer()
                            Text(sv.formattedBonus)
                                .font(ArcaneTypography.numericSmall)
                                .foregroundStyle(sv.isProficient ? theme.brassBrightHighlight : theme.secondaryText)
                        }
                    }
                    ArcaneDivider()
                    ForEach(skills.prefix(8)) { sk in
                        HStack {
                            Text(sk.isExpertise ? "★ \(sk.name)" : (sk.isProficient ? "• \(sk.name)" : "  \(sk.name)"))
                                .font(.system(size: 12))
                                .foregroundStyle(theme.primaryText)
                            Spacer()
                            Text(sk.formattedBonus)
                                .font(ArcaneTypography.numericSmall)
                                .foregroundStyle(sk.isProficient ? theme.emeraldSuccess : theme.mutedText)
                        }
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(theme.cardSurface)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 6) {
                    Text("兵器攻势与资源")
                        .font(ArcaneTypography.sectionHeader)
                        .foregroundStyle(theme.brassBrightHighlight)
                    if attacks.isEmpty {
                        Text("未持握武器")
                            .font(.system(size: 12))
                            .foregroundStyle(theme.mutedText)
                    } else {
                        ForEach(attacks) { atk in
                            VStack(alignment: .leading, spacing: 1) {
                                Text("\(atk.weaponName) (\(atk.formattedAttackBonus))")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(theme.primaryText)
                                Text(atk.formattedDamageExpression)
                                    .font(.system(size: 11))
                                    .foregroundStyle(theme.emeraldSuccess)
                            }
                        }
                    }
                    if !character.resourcePools.isEmpty {
                        ArcaneDivider()
                        ForEach(character.resourcePools) { pool in
                            HStack {
                                Text(pool.name)
                                    .font(.system(size: 12))
                                    .foregroundStyle(theme.primaryText)
                                Spacer()
                                Text("\(pool.currentValue)/\(pool.maximumValue)")
                                    .font(ArcaneTypography.numericSmall)
                                    .foregroundStyle(theme.brassBrightHighlight)
                            }
                        }
                    }
                    if !character.selectedFeats.isEmpty {
                        ArcaneDivider()
                        Text("专长：\(character.selectedFeats.map(\.title).joined(separator: "、"))")
                            .font(.system(size: 11))
                            .foregroundStyle(theme.secondaryText)
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(theme.cardSurface)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            // 5. 法术与装备摘要
            if !character.spellbook.knownSpells.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("法术典籍（\(character.spellbook.knownSpells.count) 道）")
                        .font(ArcaneTypography.sectionHeader)
                        .foregroundStyle(theme.brassBrightHighlight)
                    Text(character.spellbook.knownSpells.map { "\($0.circle == 0 ? "戏" : "\($0.circle)环")·\($0.name)" }.joined(separator: "  "))
                        .font(.system(size: 12))
                        .foregroundStyle(theme.secondaryText)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(theme.cardSurface)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            if !character.backstory.isEmpty || !character.equipmentSummary.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    if !character.equipmentSummary.isEmpty {
                        Text("行囊：\(character.equipmentSummary)")
                            .font(.system(size: 12))
                            .foregroundStyle(theme.secondaryText)
                    }
                    if !character.backstory.isEmpty {
                        Text("卷宗传记：\(character.backstory)")
                            .font(.system(size: 12))
                            .foregroundStyle(theme.secondaryText)
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(theme.cardSurface)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .padding(16)
        .background(theme.canvasBackground)
    }
}

/// 【职责说明】：单页综合角色.sheet 预览模态页，支持一键生成高清 PNG 长图并调用系统分享。
/// 【设计模式】：MVVM Sheet View + `ImageRenderer`。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CharacterFullSheetView: View {
    @Environment(\.arcaneTheme) private var theme
    private let container: AppContainer
    private let character: Character
    private let campaignTitle: String?

    @State private var renderedPosterImage: UIImage? = nil

    public init(character: Character, campaignTitle: String?, container: AppContainer) {
        self.character = character
        self.campaignTitle = campaignTitle
        self.container = container
    }

    public var body: some View {
        let strategy = container.rulesetRegistry.strategy(for: character.rulesetKind)

        VStack(spacing: 0) {
            ArcaneTopBar(title: "全景角色卷 · \(character.name)", subtitle: "单页总览与高清长图导出") {
                HStack(spacing: 8) {
                    if let uiImage = renderedPosterImage {
                        ShareLink(
                            item: Image(uiImage: uiImage),
                            preview: SharePreview("\(character.name) - 织局角色全卷", image: Image(uiImage: uiImage))
                        ) {
                            HStack(spacing: 4) {
                                Image(systemName: "square.and.arrow.up")
                                Text("分享长图")
                            }
                            .font(ArcaneTypography.captionNote.weight(.semibold))
                            .foregroundStyle(theme.textOnBrassButton)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(theme.brassBrightHighlight)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .accessibilityIdentifier("fullSheet.shareButton")
                    }

                    ArcaneButton("关闭", variant: .ghostOutline, compact: true) {
                        container.router.dismissSheet()
                    }
                }
            }

            ScrollView(showsIndicators: false) {
                CharacterPosterContentView(
                    character: character,
                    strategy: strategy,
                    campaignTitle: campaignTitle
                )
                .padding(.bottom, 30)
            }
        }
        .arcaneBackdrop(starSeed: 709, showStarMap: false)
        .task {
            renderHighResPoster(strategy: strategy)
        }
    }

    @MainActor
    private func renderHighResPoster(strategy: any IRulesetStrategy) {
        let poster = CharacterPosterContentView(
            character: character,
            strategy: strategy,
            campaignTitle: campaignTitle
        )
        .frame(width: 420)
        .environment(\.arcaneTheme, theme)

        let renderer = ImageRenderer(content: poster)
        renderer.scale = 2.0
        renderedPosterImage = renderer.uiImage
    }
}
