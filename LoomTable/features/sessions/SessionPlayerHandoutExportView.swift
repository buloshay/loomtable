//
//  SessionPlayerHandoutExportView.swift
//  LoomTable
//
//  【职责说明】：将「玩家手卡（SessionPlayerHandout）」渲染为 2x 羊皮纸质感高清回顾长图，支持预览与系统 `ShareLink` 分发。
//  【设计模式】：静态海报投影视图 + `ImageRenderer` 导出器。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸非标美学。
//

import SwiftUI
import UIKit

/// 【职责说明】：玩家手卡长图导出弹窗视图。
/// 【设计模式】：Sheet View + `ImageRenderer`。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SessionPlayerHandoutExportView: View {
    @Environment(\.arcaneTheme) private var theme
    private let sessionId: UUID
    private let container: AppContainer

    @State private var handout: SessionPlayerHandout? = nil
    @State private var renderedImage: UIImage? = nil

    public init(sessionId: UUID, container: AppContainer) {
        self.sessionId = sessionId
        self.container = container
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(title: "玩家手卡长图", subtitle: "PLAYER HANDOUT SCROLL") {
                HStack(spacing: 8) {
                    if let uiImage = renderedImage {
                        ShareLink(
                            item: Image(uiImage: uiImage),
                            preview: SharePreview(handout?.sessionHeadline ?? "织局玩家手卡", image: Image(uiImage: uiImage))
                        ) {
                            HStack(spacing: 4) {
                                Image(systemName: "square.and.arrow.up")
                                Text("分发手卡")
                            }
                            .font(ArcaneTypography.captionNote.weight(.semibold))
                            .foregroundStyle(theme.textOnBrassButton)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(theme.brassBrightHighlight)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .accessibilityIdentifier("handoutExport.shareButton")
                    }

                    ArcaneButton("关闭", variant: .ghostOutline, compact: true) {
                        container.router.dismissSheet()
                    }
                    .accessibilityIdentifier("handoutExport.closeButton")
                }
            }

            if let handout {
                ScrollView(showsIndicators: false) {
                    SessionPlayerHandoutPosterView(handout: handout)
                        .padding(14)
                }
            } else {
                ProgressView().padding()
                Spacer()
            }
        }
        .arcaneBackdrop(starSeed: 588, showStarMap: false)
        .task {
            loadAndRender()
        }
    }

    @MainActor
    private func loadAndRender() {
        guard let session = try? container.sessionRepository.fetchSession(id: sessionId) else { return }
        let campaign = try? container.campaignRepository.fetchCampaign(id: session.campaignId)
        let built: SessionPlayerHandout
        if let saved = session.runtimeProfile.wrapUpArchive.playerHandout {
            built = saved
        } else {
            let npcs = (try? container.npcRepository.fetchNPCs(campaignId: session.campaignId)) ?? []
            let quests = (try? container.questRepository.fetchQuests(campaignId: session.campaignId)) ?? []
            let dice = (try? container.diceRollRepository.fetchDiceRolls(campaignId: session.campaignId, limit: 100)) ?? []
            let encounters = (try? container.encounterRepository.fetchEncounters(campaignId: session.campaignId)) ?? []
            let locs = (try? container.locationRepository.fetchLocations(campaignId: session.campaignId)) ?? []
            let items = (try? container.itemRepository.fetchItems(campaignId: session.campaignId)) ?? []
            let factions = (try? container.factionRepository.fetchFactions(campaignId: session.campaignId)) ?? []
            let events = (try? container.chronicleRepository.fetchEvents(campaignId: session.campaignId)) ?? []
            let digest = SessionRecapAggregatorEngine.buildRecapDigest(
                session: session,
                diceRolls: dice,
                encounters: encounters,
                npcs: npcs,
                locations: locs,
                quests: quests,
                items: items,
                factions: factions,
                chronicleEvents: events
            )
            built = SessionRecapAggregatorEngine.buildPlayerHandoutDraft(
                campaignTitle: campaign?.title ?? "织局战役",
                session: session,
                digest: digest,
                npcs: npcs,
                quests: quests
            )
        }
        self.handout = built

        let poster = SessionPlayerHandoutPosterView(handout: built)
            .frame(width: 420)
            .environment(\.arcaneTheme, CandlelightParchmentThemeFactory())
        let renderer = ImageRenderer(content: poster)
        renderer.scale = 2.0
        self.renderedImage = renderer.uiImage
    }
}

/// 【职责说明】：羊皮纸质感「玩家手卡」长图排版海报（剧情梗概、NPC Update、任务进展、下集悬念）。
/// 【设计模式】：静态海报渲染组件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SessionPlayerHandoutPosterView: View {
    public let handout: SessionPlayerHandout

    public init(handout: SessionPlayerHandout) {
        self.handout = handout
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // 卷首纹章与标题
            HStack(spacing: 12) {
                ArcaneSigilCanvas(emblem: .ancientScroll, accentColor: ArcaneColorPalette.brassAntique)
                    .frame(width: 44, height: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text("织局 · 冒险者手卡 · \(handout.campaignTitle)")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(ArcaneColorPalette.brassAntique)
                    Text(handout.sessionHeadline)
                        .font(.system(size: 20, weight: .bold, design: .serif))
                        .foregroundStyle(ArcaneColorPalette.inkSepiaDark)
                }
            }

            HStack(spacing: 10) {
                posterBadge(handout.playedDateLabel)
                posterBadge("时长 \(handout.durationLabel)")
                if !handout.inGameDateRange.isEmpty {
                    posterBadge(handout.inGameDateRange)
                }
            }

            Divider().overlay(ArcaneColorPalette.brassGold.opacity(0.5))

            posterSection(title: "Ⅰ · 剧情梗概") {
                Text(handout.storySynopsis)
                    .font(.system(size: 13.5, design: .serif))
                    .foregroundStyle(ArcaneColorPalette.inkSepiaDark)
                    .lineSpacing(4)
            }

            if !handout.sceneHighlights.isEmpty {
                posterSection(title: "Ⅱ · 足迹幕次") {
                    ForEach(handout.sceneHighlights, id: \.self) { line in
                        Text("• \(line)")
                            .font(.system(size: 12.5))
                            .foregroundStyle(ArcaneColorPalette.inkSepiaMuted)
                    }
                }
            }

            if !handout.npcUpdates.isEmpty {
                posterSection(title: "Ⅲ · 人物动态 (NPC Update)") {
                    ForEach(handout.npcUpdates) { npc in
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(npc.npcName) · \(npc.roleOrTitle)")
                                .font(.system(size: 13, weight: .bold, design: .serif))
                                .foregroundStyle(ArcaneColorPalette.inkSepiaDark)
                            Text(npc.statusSummary)
                                .font(.system(size: 12))
                                .foregroundStyle(ArcaneColorPalette.inkSepiaMuted)
                        }
                        .padding(.bottom, 4)
                    }
                }
            }

            if !handout.questProgresses.isEmpty {
                posterSection(title: "Ⅳ · 任务进展") {
                    ForEach(handout.questProgresses) { quest in
                        HStack {
                            Text(quest.questTitle)
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(ArcaneColorPalette.inkSepiaDark)
                            Spacer()
                            Text("\(quest.statusLabel) · \(quest.progressPercent)%")
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundStyle(ArcaneColorPalette.brassAntique)
                        }
                    }
                }
            }

            if !handout.nextEpisodeTeaser.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Ⅴ · 下集悬念")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(ArcaneColorPalette.waxCrimson)
                    Text(handout.nextEpisodeTeaser)
                        .font(.system(size: 13.5, weight: .medium, design: .serif))
                        .foregroundStyle(ArcaneColorPalette.inkSepiaDark)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(ArcaneColorPalette.parchmentAged.opacity(0.65))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(ArcaneColorPalette.waxCrimson.opacity(0.45), lineWidth: 1)
                }
            }

            HStack {
                Text("由「织局 LoomTable」生成 · 全团公开脱敏卷")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(ArcaneColorPalette.inkSepiaMuted)
                Spacer()
            }
            .padding(.top, 4)
        }
        .padding(20)
        .background(
            LinearGradient(
                colors: [ArcaneColorPalette.parchmentLight, ArcaneColorPalette.parchmentBase],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(ArcaneColorPalette.brassGold, lineWidth: 2)
        }
    }

    private func posterBadge(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .bold, design: .monospaced))
            .foregroundStyle(ArcaneColorPalette.inkSepiaDark)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(ArcaneColorPalette.parchmentAged.opacity(0.7))
            .clipShape(Capsule())
    }

    private func posterSection<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundStyle(ArcaneColorPalette.brassAntique)
            content()
        }
    }
}
