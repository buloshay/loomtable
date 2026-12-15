//
//  WidgetCompanionConfigSheet.swift
//  LoomTable
//
//  【职责说明】：桌面小组件矩阵、灵动岛与 Siri 快捷指令偏好设置面板，支持钉定追踪战役与角色、预览快照并查看语音短语。
//  【设计模式】：MVVM Sheet View。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸非标美学。
//

import SwiftUI

/// 【职责说明】：桌面生态（Widget + Live Activity + Shortcuts）配置与快照检验 Sheet。
/// 【设计模式】：配置面板视图。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WidgetCompanionConfigSheet: View {
    @Environment(\.arcaneTheme) private var theme
    private let container: AppContainer

    @State private var campaigns: [Campaign] = []
    @State private var characters: [Character] = []
    @State private var preferences: WidgetCompanionPreferences = WidgetCompanionPreferences()
    @State private var snapshot: WidgetMatrixSnapshot? = nil

    public init(container: AppContainer) {
        self.container = container
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(title: "桌面生态与灵动岛", subtitle: "WIDGETS · LIVE ACTIVITY · SIRI") {
                HStack(spacing: 8) {
                    ArcaneButton("立即同步", variant: .brassPrimary, compact: true) {
                        saveAndRefresh()
                    }
                    .accessibilityIdentifier("companionConfig.syncButton")

                    ArcaneButton("关闭", variant: .ghostOutline, compact: true) {
                        container.router.dismissSheet()
                    }
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    pinnedTargetsCard
                    WidgetMatrixLiveGalleryView(
                        snapshot: snapshot ?? WidgetMatrixSnapshot.samplePreview,
                        preferences: $preferences,
                        onSavePreferences: saveAndRefresh
                    )
                    widgetSnapshotPreviewCard
                    siriShortcutsDirectoryCard
                }
                .padding(ArcaneMetrics.spacingM)
            }
        }
        .arcaneBackdrop(starSeed: 599, showStarMap: true)
        .onAppear {
            loadState()
        }
    }

    private var pinnedTargetsCard: some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                ArcaneSectionHeader("小组件默认追踪目标", subtitle: "用于「下次团聚」「战役脉搏」与「角色速览」小组件")

                Text("锁定主战役")
                    .font(ArcaneTypography.captionNote.weight(.semibold))
                    .foregroundStyle(theme.secondaryText)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        Button {
                            preferences.pinnedCampaignId = nil
                            saveAndRefresh()
                        } label: {
                            ArcaneChipTag("自动优先活跃战役", tintColor: preferences.pinnedCampaignId == nil ? theme.brassBrightHighlight : theme.mutedText)
                        }
                        .buttonStyle(.plain)

                        ForEach(campaigns) { camp in
                            Button {
                                preferences.pinnedCampaignId = camp.id
                                saveAndRefresh()
                            } label: {
                                ArcaneChipTag(
                                    camp.title,
                                    tintColor: preferences.pinnedCampaignId == camp.id ? theme.emeraldSuccess : theme.mutedText
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Text("锁定速览角色（含锁屏小组件）")
                    .font(ArcaneTypography.captionNote.weight(.semibold))
                    .foregroundStyle(theme.secondaryText)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        Button {
                            preferences.pinnedCharacterId = nil
                            saveAndRefresh()
                        } label: {
                            ArcaneChipTag("自动优先队首角色", tintColor: preferences.pinnedCharacterId == nil ? theme.brassBrightHighlight : theme.mutedText)
                        }
                        .buttonStyle(.plain)

                        ForEach(characters) { char in
                            Button {
                                preferences.pinnedCharacterId = char.id
                                saveAndRefresh()
                            } label: {
                                ArcaneChipTag(
                                    char.name,
                                    tintColor: preferences.pinnedCharacterId == char.id ? theme.emeraldSuccess : theme.mutedText
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                ArcaneToggleRow(
                    title: "小组件优先深墨星图夜幕配色",
                    systemImage: "moon.stars.fill",
                    isOn: Binding(
                        get: { preferences.preferDarkWidgetTheme },
                        set: { newVal in
                            preferences.preferDarkWidgetTheme = newVal
                            saveAndRefresh()
                        }
                    )
                )
            }
        }
    }

    private var widgetSnapshotPreviewCard: some View {
        let snap = snapshot ?? WidgetMatrixSnapshot.samplePreview
        return ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("四款小组件当前共享投影", subtitle: "实时写入 App Group 容器")

                previewRow(
                    title: "1. 下次团聚",
                    detail: "\(snap.nextGathering.campaignTitle) · \(snap.nextGathering.countdownHeadline()) · 筹备 \(snap.nextGathering.prepCompletedCount)/\(snap.nextGathering.prepTotalCount)"
                )
                previewRow(
                    title: "2. 战役脉搏",
                    detail: "进行中任务 \(snap.campaignPulse.activeQuestCount) 项 · \(snap.campaignPulse.inGameDateLabel)"
                )
                previewRow(
                    title: "3. 命运骰子",
                    detail: snap.fateDice.latestOutcome.map { "\($0.label) \($0.expression) = \($0.totalResult)" } ?? "等待桌面首掷"
                )
                previewRow(
                    title: "4. 角色速览",
                    detail: "\(snap.characterGlance.name) · HP \(snap.characterGlance.currentHP)/\(snap.characterGlance.maxHP) · AC \(snap.characterGlance.armorClass)"
                )
            }
        }
    }

    private var siriShortcutsDirectoryCard: some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("Siri 与快捷指令矩阵", subtitle: "已注册至系统 Shortcuts App")
                ForEach(LoomTableAppShortcutsProvider.documentedShortcutSpecs, id: \.title) { spec in
                    HStack(spacing: 10) {
                        Image(systemName: spec.systemImage)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(theme.brassBrightHighlight)
                            .frame(width: 28, height: 28)
                            .background(theme.inputSlotBackground)
                            .clipShape(Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(spec.title)
                                .font(ArcaneTypography.captionNote.weight(.semibold))
                                .foregroundStyle(theme.primaryText)
                            Text(spec.phraseExample)
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.secondaryText)
                        }
                        Spacer()
                    }
                }
            }
        }
    }

    private func previewRow(title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(ArcaneTypography.microRune)
                .foregroundStyle(theme.brassBrightHighlight)
            Text(detail)
                .font(ArcaneTypography.captionNote)
                .foregroundStyle(theme.secondaryText)
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.inputSlotBackground.opacity(0.8))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func loadState() {
        campaigns = (try? container.campaignRepository.fetchAllCampaigns()) ?? []
        characters = (try? container.characterRepository.fetchAllCharacters()) ?? []
        preferences = container.widgetSnapshotStore.loadPreferences()
        container.syncCompanionEcosystem()
        snapshot = container.widgetSnapshotStore.loadSnapshot()
    }

    private func saveAndRefresh() {
        container.widgetSnapshotStore.savePreferences(preferences)
        container.syncCompanionEcosystem()
        snapshot = container.widgetSnapshotStore.loadSnapshot()
        container.router.showToast("已刷新桌面小组件矩阵快照", tone: .emeraldSuccess)
    }
}
