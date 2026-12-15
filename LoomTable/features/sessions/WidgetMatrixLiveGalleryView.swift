//
//  WidgetMatrixLiveGalleryView.swift
//  LoomTable
//
//  【职责说明】：在桌面生态配置面板内嵌实时四款小组件（下次团聚/战役脉搏/命运骰子/角色速览）与灵动岛可视化预览画廊，并支持自定义命运骰子预设编辑器。
//  【设计模式】：预览画廊复合视图 + 偏好编辑器。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸非标美学。
//

import SwiftUI

/// 【职责说明】：四款小组件、锁屏形态与灵动岛预览画廊 + 命运骰预设编辑器。
/// 【设计模式】：复合配置与预览视图。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WidgetMatrixLiveGalleryView: View {
    @Environment(\.arcaneTheme) private var theme
    public let snapshot: WidgetMatrixSnapshot
    @Binding public var preferences: WidgetCompanionPreferences
    public let onSavePreferences: () -> Void

    @State private var editingPresetIndex: Int? = nil
    @State private var draftTitle: String = ""
    @State private var draftExpression: String = ""
    @State private var draftAccentHex: String = "#C89B54"

    public init(
        snapshot: WidgetMatrixSnapshot,
        preferences: Binding<WidgetCompanionPreferences>,
        onSavePreferences: @escaping () -> Void
    ) {
        self.snapshot = snapshot
        self._preferences = preferences
        self.onSavePreferences = onSavePreferences
    }

    public var body: some View {
        VStack(spacing: ArcaneMetrics.spacingM) {
            liveGalleryCard
            fatePresetCustomizerCard
        }
    }

    // MARK: - 1. 桌面与灵动岛实时可视化画廊

    private var liveGalleryCard: some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                ArcaneSectionHeader("桌面与灵动岛样式画廊", subtitle: "实时渲染共享快照在主屏幕与锁屏的呈递效果")

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        gatheringPreviewTile
                        pulsePreviewTile
                        fatePreviewTile
                        characterPreviewTile
                    }
                }

                // 灵动岛展开态微缩预览
                VStack(alignment: .leading, spacing: 6) {
                    Text("灵动岛展开态预览")
                        .font(ArcaneTypography.microRune)
                        .foregroundStyle(theme.brassBrightHighlight)

                    ZStack {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(ArcaneWidgetPalette.deepInkVoid)
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(ArcaneWidgetPalette.brassGold.opacity(0.65), lineWidth: 1.2)

                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(snapshot.nextGathering.campaignTitle)
                                    .font(ArcaneWidgetTypography.microTag)
                                    .foregroundStyle(ArcaneWidgetPalette.brassBright)
                                Spacer()
                                Text(snapshot.nextGathering.isLiveSessionRunning ? snapshot.nextGathering.liveSessionDurationLabel : snapshot.nextGathering.countdownHeadline())
                                    .font(ArcaneWidgetTypography.captionRune)
                                    .foregroundStyle(ArcaneWidgetPalette.arcaneEmeraldBright)
                            }
                            Text(snapshot.nextGathering.sessionHeadline)
                                .font(ArcaneWidgetTypography.cardTitle)
                                .foregroundStyle(ArcaneWidgetPalette.inkIvoryPrimary)
                                .lineLimit(1)
                            WidgetDynamicIslandPulseBar(
                                completed: snapshot.nextGathering.prepCompletedCount,
                                total: snapshot.nextGathering.prepTotalCount
                            )
                        }
                        .padding(12)
                    }
                    .frame(height: 82)
                }
            }
        }
    }

    private var gatheringPreviewTile: some View {
        ZStack {
            WidgetStarfieldBackdrop(isDark: snapshot.isDarkThemePreferred, seed: 101)
            WidgetBrassCornerFrame(accentColor: ArcaneWidgetPalette.brassBright)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    WidgetAstrolabeCountdownDial(
                        progress: snapshot.nextGathering.prepProgressRatio,
                        isLive: snapshot.nextGathering.isLiveSessionRunning
                    )
                    .frame(width: 28, height: 28)
                    Text("下次团聚")
                        .font(ArcaneWidgetTypography.microTag)
                        .foregroundStyle(ArcaneWidgetPalette.brassBright)
                }
                Text(snapshot.nextGathering.countdownHeadline())
                    .font(ArcaneWidgetTypography.heroTitle)
                    .foregroundStyle(primaryInk)
                    .lineLimit(1)
                Text(snapshot.nextGathering.campaignTitle)
                    .font(ArcaneWidgetTypography.microTag)
                    .foregroundStyle(secondaryInk)
                    .lineLimit(1)
                Spacer(minLength: 0)
                WidgetBrassGaugeBar(ratio: snapshot.nextGathering.prepProgressRatio)
            }
            .padding(12)
        }
        .frame(width: 152, height: 152)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var pulsePreviewTile: some View {
        ZStack {
            WidgetStarfieldBackdrop(isDark: snapshot.isDarkThemePreferred, seed: 204)
            WidgetBrassCornerFrame(accentColor: ArcaneWidgetPalette.brassGold)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    WidgetMoonPhaseBadgeCanvas()
                        .frame(width: 26, height: 22)
                    Text("战役脉搏")
                        .font(ArcaneWidgetTypography.microTag)
                        .foregroundStyle(ArcaneWidgetPalette.brassBright)
                }
                Text("\(snapshot.campaignPulse.activeQuestCount) 项进行中")
                    .font(ArcaneWidgetTypography.heroTitle)
                    .foregroundStyle(primaryInk)
                Text(snapshot.campaignPulse.urgentQuestTitle)
                    .font(ArcaneWidgetTypography.bodyNote)
                    .foregroundStyle(ArcaneWidgetPalette.candleOrange)
                    .lineLimit(2)
                Spacer(minLength: 0)
                Text(snapshot.campaignPulse.latestChronicleTitle)
                    .font(ArcaneWidgetTypography.microTag)
                    .foregroundStyle(secondaryInk)
                    .lineLimit(1)
            }
            .padding(12)
        }
        .frame(width: 152, height: 152)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var fatePreviewTile: some View {
        let preset = snapshot.fateDice.currentPreset
        return ZStack {
            WidgetStarfieldBackdrop(isDark: snapshot.isDarkThemePreferred, seed: 309)
            WidgetBrassCornerFrame(accentColor: ArcaneWidgetPalette.brassBright)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    WidgetPolyhedronGlyph(accentColor: Color(widgetHex: preset.accentHex))
                        .frame(width: 22, height: 22)
                    Text("命运骰子")
                        .font(ArcaneWidgetTypography.microTag)
                        .foregroundStyle(ArcaneWidgetPalette.brassBright)
                }
                if let out = snapshot.fateDice.latestOutcome {
                    Text("\(out.totalResult)")
                        .font(ArcaneWidgetTypography.numericHero)
                        .foregroundStyle(primaryInk)
                    Text(out.detailSummary)
                        .font(ArcaneWidgetTypography.microTag)
                        .foregroundStyle(secondaryInk)
                        .lineLimit(1)
                } else {
                    Text(preset.expression)
                        .font(ArcaneWidgetTypography.heroTitle)
                        .foregroundStyle(primaryInk)
                }
                Spacer(minLength: 0)
                Text("一键投 \(preset.expression)")
                    .font(ArcaneWidgetTypography.microTag)
                    .foregroundStyle(ArcaneWidgetPalette.deepInkVoid)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 5)
                    .background(ArcaneWidgetPalette.brassBright)
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            }
            .padding(12)
        }
        .frame(width: 152, height: 152)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var characterPreviewTile: some View {
        let ch = snapshot.characterGlance
        let hpColor = ch.isCriticalCondition ? ArcaneWidgetPalette.waxCrimsonBright : ArcaneWidgetPalette.arcaneEmeraldBright
        return ZStack {
            WidgetStarfieldBackdrop(isDark: snapshot.isDarkThemePreferred, seed: 417)
            WidgetBrassCornerFrame(accentColor: Color(widgetHex: ch.accentHex))
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(ch.name)
                            .font(ArcaneWidgetTypography.cardTitle)
                            .foregroundStyle(primaryInk)
                            .lineLimit(1)
                        Text(ch.archetypeSubtitle)
                            .font(ArcaneWidgetTypography.microTag)
                            .foregroundStyle(secondaryInk)
                            .lineLimit(1)
                    }
                    Spacer()
                    WidgetHPShieldGaugeCanvas(
                        hpRatio: ch.hpRatio,
                        currentHP: ch.currentHP,
                        armorClass: ch.armorClass,
                        hpColor: hpColor
                    )
                    .frame(width: 40, height: 40)
                }
                Spacer(minLength: 0)
                WidgetBrassGaugeBar(ratio: ch.hpRatio, fillColor: hpColor)
                Text(ch.spellSlotBreakdownText)
                    .font(ArcaneWidgetTypography.microTag)
                    .foregroundStyle(ArcaneWidgetPalette.brassBright)
                    .lineLimit(1)
            }
            .padding(12)
        }
        .frame(width: 152, height: 152)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var primaryInk: Color {
        snapshot.isDarkThemePreferred ? ArcaneWidgetPalette.inkIvoryPrimary : ArcaneWidgetPalette.inkSepiaDark
    }

    private var secondaryInk: Color {
        snapshot.isDarkThemePreferred ? ArcaneWidgetPalette.inkIvorySecondary : ArcaneWidgetPalette.inkSepiaMuted
    }

    // MARK: - 2. 命运骰子小组件 4 槽位自定义编辑器

    private var fatePresetCustomizerCard: some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("自定义命运骰子预设槽", subtitle: "点击任意槽位即可修订桌面一键骰式") {
                    ArcaneButton("恢复默认", variant: .ghostOutline, compact: true) {
                        preferences.customFatePresets = WidgetFateDiePreset.defaultPresets
                        editingPresetIndex = nil
                        onSavePreferences()
                    }
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(Array(preferences.customFatePresets.enumerated()), id: \.element.id) { idx, preset in
                        Button {
                            editingPresetIndex = idx
                            draftTitle = preset.title
                            draftExpression = preset.expression
                            draftAccentHex = preset.accentHex
                        } label: {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(preset.title)
                                    .font(ArcaneTypography.captionNote.weight(.semibold))
                                    .foregroundStyle(theme.primaryText)
                                    .lineLimit(1)
                                Text(preset.expression)
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(Color(hex: preset.accentHex))
                            }
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(editingPresetIndex == idx ? theme.cardElevatedSurface : theme.inputSlotBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .stroke(Color(hex: preset.accentHex).opacity(editingPresetIndex == idx ? 0.9 : 0.45), lineWidth: 1.1)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("companionConfig.presetSlot.\(idx)")
                    }
                }

                if let idx = editingPresetIndex, idx < preferences.customFatePresets.count {
                    VStack(alignment: .leading, spacing: 8) {
                        ArcaneDivider()
                        Text("编辑槽位 #\(idx + 1)")
                            .font(ArcaneTypography.microRune)
                            .foregroundStyle(theme.brassBrightHighlight)
                        HStack(spacing: 8) {
                            ArcaneTextField(label: "名称", placeholder: "先攻 / 伤害", text: $draftTitle)
                            ArcaneTextField(label: "骰式", placeholder: "2d20kh1+4", text: $draftExpression)
                        }
                        HStack {
                            ArcaneButton("保存槽位", variant: .brassPrimary, compact: true) {
                                applyPresetEdit(at: idx)
                            }
                            ArcaneButton("收起", variant: .ghostOutline, compact: true) {
                                editingPresetIndex = nil
                            }
                        }
                    }
                }
            }
        }
    }

    private func applyPresetEdit(at index: Int) {
        let cleanTitle = draftTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanExpr = draftExpression.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty,
              SharedDiceQuickEvaluator.evaluate(expression: cleanExpr) != nil else {
            return
        }
        let old = preferences.customFatePresets[index]
        preferences.customFatePresets[index] = WidgetFateDiePreset(
            id: old.id,
            title: cleanTitle,
            expression: cleanExpr,
            accentHex: draftAccentHex
        )
        editingPresetIndex = nil
        onSavePreferences()
    }
}
