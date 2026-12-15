//
//  WikiParchmentExportView.swift
//  LoomTable
//
//  【职责说明】：将设定集单条目（NPC/地点/任务/物品/派系）、任务链全景或「上次发生了什么」前情提要渲染为 2x 羊皮纸质感高清长图并接入系统 ShareLink 分享。
//  【设计模式】：静态海报投影视图 + `ImageRenderer` 导出。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸非标美学。
//

import SwiftUI
import UIKit

/// 【职责说明】：羊皮纸长图导出容器 Sheet（支持切换「含 GM 密注 / 玩家脱敏版」）。
/// 【设计模式】：MVVM Sheet View + `ImageRenderer`。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WikiParchmentExportView: View {
    @Environment(\.arcaneTheme) private var theme
    private let container: AppContainer
    private let request: WikiExportRequest

    @State private var includeGMSecrets: Bool = false
    @State private var renderedImage: UIImage? = nil
    @State private var payload: WikiExportPosterPayload? = nil

    public init(request: WikiExportRequest, container: AppContainer) {
        self.request = request
        self.container = container
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(title: "羊皮纸卷宗导出", subtitle: "PARCHMENT SCROLL EXPORT") {
                HStack(spacing: 8) {
                    if let uiImage = renderedImage {
                        ShareLink(
                            item: Image(uiImage: uiImage),
                            preview: SharePreview(payload?.headline ?? "织局设定集卷宗", image: Image(uiImage: uiImage))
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
                        .accessibilityIdentifier("wikiExport.shareButton")
                    }

                    ArcaneButton("关闭", variant: .ghostOutline, compact: true) {
                        container.router.dismissSheet()
                    }
                }
            }

            VStack(spacing: 8) {
                ArcaneToggleRow(
                    title: "包含主持人（GM）秘密与暗线",
                    subtitle: "发给玩家群时请保持关闭以防剧透",
                    systemImage: includeGMSecrets ? "lock.open" : "lock",
                    isOn: $includeGMSecrets
                )
                .padding(.horizontal, ArcaneMetrics.spacingM)
                .padding(.top, 10)
                .onChange(of: includeGMSecrets) { _, _ in
                    reloadAndRender()
                }

                if let payload {
                    ScrollView(showsIndicators: false) {
                        WikiParchmentPosterView(payload: payload)
                            .padding(.horizontal, 12)
                            .padding(.bottom, 30)
                    }
                } else {
                    ProgressView().padding()
                    Spacer()
                }
            }
        }
        .arcaneBackdrop(starSeed: 941, showStarMap: false)
        .task {
            reloadAndRender()
        }
    }

    @MainActor
    private func reloadAndRender() {
        let built = WikiExportPayloadBuilder.build(request: request, includeSecrets: includeGMSecrets, container: container)
        self.payload = built
        guard let built else { return }

        let poster = WikiParchmentPosterView(payload: built)
            .frame(width: 420)
            .environment(\.arcaneTheme, CandlelightParchmentThemeFactory())

        let renderer = ImageRenderer(content: poster)
        renderer.scale = 2.0
        self.renderedImage = renderer.uiImage
    }
}

/// 【职责说明】：长图渲染中间数据结构。
/// 【设计模式】：不可变 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WikiExportPosterPayload: Sendable {
    public struct Section: Identifiable, Sendable {
        public let id = UUID()
        public let heading: String
        public let bodyLines: [String]
    }

    public let campaignTitle: String
    public let badgeLabel: String
    public let headline: String
    public let subheadline: String
    public let emblem: ArcaneEmblem
    public let accentHex: String
    public let sections: [Section]
    public let footerNote: String
}

/// 【职责说明】：将单条目、任务链或前情提要组装为长图载荷。
/// 【设计模式】：建造者模式 (Builder)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
private enum WikiExportPayloadBuilder {
    static func build(
        request: WikiExportRequest,
        includeSecrets: Bool,
        container: AppContainer
    ) -> WikiExportPosterPayload? {
        switch request {
        case .singleEntry(let campaignId, let kind, let entityId):
            let campTitle = (try? container.campaignRepository.fetchCampaign(id: campaignId)?.title) ?? "织局战役"
            switch kind {
            case .npc:
                guard let npc = try? container.npcRepository.fetchNPC(id: entityId) else { return nil }
                var sections: [WikiExportPosterPayload.Section] = [
                    .init(heading: "人物概览", bodyLines: [
                        "定位：\(npc.titleOrRole) · \(npc.speciesOrOrigin)",
                        "状态：\(npc.vitalStatus.displayName) · 对小队态度：\(npc.disposition.displayName)",
                        npc.appearanceSummary.isEmpty ? "" : "外貌：\(npc.appearanceSummary)",
                        npc.wikiProfile.playerVisibleDescription
                    ].filter { !$0.isEmpty })
                ]
                if !npc.publicGoals.isEmpty {
                    sections.append(.init(heading: "公开诉求与动机", bodyLines: [npc.publicGoals, npc.wikiProfile.motivations].filter { !$0.isEmpty }))
                }
                if includeSecrets && (!npc.secretAgenda.isEmpty || !npc.wikiProfile.gmPrivateNotes.isEmpty) {
                    sections.append(.init(heading: "[GM 密注]", bodyLines: [npc.secretAgenda, npc.wikiProfile.gmPrivateNotes].filter { !$0.isEmpty }))
                }
                return WikiExportPosterPayload(
                    campaignTitle: campTitle,
                    badgeLabel: "人物档案 · NPC",
                    headline: npc.name,
                    subheadline: npc.titleOrRole,
                    emblem: npc.emblem,
                    accentHex: WikiEntityKind.npc.accentHex,
                    sections: sections,
                    footerNote: includeSecrets ? "主持人完整版卷宗 · 严禁外传" : "玩家共享版卷宗 · 织局 LoomTable"
                )

            case .location:
                guard let loc = try? container.locationRepository.fetchLocation(id: entityId) else { return nil }
                var sections: [WikiExportPosterPayload.Section] = [
                    .init(heading: "地理风貌", bodyLines: [
                        "分类：\(loc.wikiProfile.category.displayName) · 尺度：\(loc.scale.displayName) · 险度：\(loc.hazardRating)/10",
                        loc.summary,
                        loc.sensoryAtmosphere.isEmpty ? "" : "感官氛围：\(loc.sensoryAtmosphere)"
                    ].filter { !$0.isEmpty })
                ]
                let visibleRumors = loc.wikiProfile.rumors.filter { includeSecrets || $0.isRevealedToPlayers }
                if !visibleRumors.isEmpty {
                    sections.append(.init(heading: "传闻与风言", bodyLines: visibleRumors.map { "• \($0.title)：\($0.content)" }))
                }
                if includeSecrets && !loc.gmSecrets.isEmpty {
                    sections.append(.init(heading: "[GM 暗门秘密]", bodyLines: [loc.gmSecrets]))
                }
                return WikiExportPosterPayload(
                    campaignTitle: campTitle,
                    badgeLabel: "地理卷宗 · LOCATION",
                    headline: loc.name,
                    subheadline: loc.regionSubtitle,
                    emblem: loc.emblem,
                    accentHex: WikiEntityKind.location.accentHex,
                    sections: sections,
                    footerNote: includeSecrets ? "主持人完整版地理图志" : "玩家共享版地理志 · 织局 LoomTable"
                )

            case .quest:
                guard let q = try? container.questRepository.fetchQuest(id: entityId) else { return nil }
                var sections: [WikiExportPosterPayload.Section] = [
                    .init(heading: "契约概要", bodyLines: [
                        "状态：\(q.status.displayName) · 优先级：\(q.priority.displayName) · 进度 \(Int(q.completionProgress * 100))%",
                        q.summary,
                        q.rewardSummary.isEmpty ? "" : "承诺报酬：\(q.rewardSummary)"
                    ].filter { !$0.isEmpty })
                ]
                if !q.objectives.isEmpty {
                    sections.append(.init(heading: "任务目标", bodyLines: q.objectives.map { "\($0.isCompleted ? "☑" : "☐") \($0.title)" }))
                }
                let visibleClues = q.wikiProfile.clues.filter { includeSecrets || $0.status != .hidden }
                if !visibleClues.isEmpty {
                    sections.append(.init(heading: "线索板", bodyLines: visibleClues.map { "• [\($0.status.displayName)] \($0.title)：\($0.summary)" }))
                }
                if includeSecrets && !q.gmTwistNotes.isEmpty {
                    sections.append(.init(heading: "[GM 反转暗线]", bodyLines: [q.gmTwistNotes]))
                }
                return WikiExportPosterPayload(
                    campaignTitle: campTitle,
                    badgeLabel: "任务契约 · QUEST",
                    headline: q.title,
                    subheadline: q.category.displayName,
                    emblem: .ancientScroll,
                    accentHex: WikiEntityKind.quest.accentHex,
                    sections: sections,
                    footerNote: includeSecrets ? "主持人完整版任务卷" : "冒险小队任务日志 · 织局 LoomTable"
                )

            case .item:
                guard let item = try? container.itemRepository.fetchItem(id: entityId) else { return nil }
                var sections: [WikiExportPosterPayload.Section] = [
                    .init(heading: "器物规格", bodyLines: [
                        "稀有度：\(item.rarity.displayName) · 类别：\(item.category.displayName)",
                        "估值：\(item.valueDescription.isEmpty ? "\(Int(item.wikiProfile.estimatedValueGold)) \(item.wikiProfile.currencyUnit)" : item.valueDescription)",
                        item.mechanicsSummary,
                        item.loreDescription
                    ].filter { !$0.isEmpty })
                ]
                if !item.wikiProfile.custodyHistory.isEmpty {
                    sections.append(.init(
                        heading: "流转台账",
                        bodyLines: item.wikiProfile.custodyHistory.map { "\($0.fromHolderName) → \($0.toHolderName)（\($0.reason)）" }
                    ))
                }
                if includeSecrets && !item.gmHiddenProperties.isEmpty {
                    sections.append(.init(heading: "[GM 隐藏词条]", bodyLines: [item.gmHiddenProperties]))
                }
                return WikiExportPosterPayload(
                    campaignTitle: campTitle,
                    badgeLabel: "遗物台账 · ITEM",
                    headline: item.name,
                    subheadline: item.rarity.displayName,
                    emblem: .arcaneKey,
                    accentHex: WikiEntityKind.item.accentHex,
                    sections: sections,
                    footerNote: "织局 LoomTable · 器物鉴定卷宗"
                )

            case .faction:
                guard let fac = try? container.factionRepository.fetchFaction(id: entityId) else { return nil }
                var sections: [WikiExportPosterPayload.Section] = [
                    .init(heading: "组织概况", bodyLines: [
                        "影响力：\(fac.influenceTier) 阶 · 声望：\(fac.reputationLabel) (\(fac.reputationScore))",
                        fac.wikiProfile.influenceScope.isEmpty ? "" : "范围：\(fac.wikiProfile.influenceScope)",
                        fac.publicAgenda
                    ].filter { !$0.isEmpty })
                ]
                if includeSecrets && !fac.hiddenAgenda.isEmpty {
                    sections.append(.init(heading: "[GM 隐秘议程]", bodyLines: [fac.hiddenAgenda]))
                }
                return WikiExportPosterPayload(
                    campaignTitle: campTitle,
                    badgeLabel: "势力档案 · FACTION",
                    headline: fac.name,
                    subheadline: fac.motto,
                    emblem: fac.emblem,
                    accentHex: WikiEntityKind.faction.accentHex,
                    sections: sections,
                    footerNote: "织局 LoomTable · 势力关系志"
                )
            }

        case .questChain(let campaignId, let rootQuestId):
            let campTitle = (try? container.campaignRepository.fetchCampaign(id: campaignId)?.title) ?? "织局战役"
            let quests = (try? container.questRepository.fetchQuests(campaignId: campaignId)) ?? []
            guard let root = quests.first(where: { $0.id == rootQuestId }) else { return nil }

            // 沿 chainedQuestIds BFS 收集整条任务链（防环）
            var visited = Set<UUID>([root.id])
            var chain: [Quest] = [root]
            var queue = [root]
            while !queue.isEmpty {
                let cur = queue.removeFirst()
                for nextId in cur.wikiProfile.chainedQuestIds where !visited.contains(nextId) {
                    if let nextQ = quests.first(where: { $0.id == nextId }) {
                        visited.insert(nextId)
                        chain.append(nextQ)
                        queue.append(nextQ)
                    }
                }
            }

            let sections = chain.enumerated().map { idx, q in
                var lines = [
                    "状态：\(q.status.displayName) · 进度 \(Int(q.completionProgress * 100))%",
                    q.summary
                ]
                lines.append(contentsOf: q.objectives.map { "  \($0.isCompleted ? "☑" : "☐") \($0.title)" })
                if includeSecrets && !q.gmTwistNotes.isEmpty {
                    lines.append("  [GM 暗线] \(q.gmTwistNotes)")
                }
                return WikiExportPosterPayload.Section(heading: "第 \(idx + 1) 环 · 《\(q.title)》", bodyLines: lines.filter { !$0.isEmpty })
            }
            return WikiExportPosterPayload(
                campaignTitle: campTitle,
                badgeLabel: "任务链全景 · QUEST CHAIN",
                headline: "\(root.title) · 任务链图谱",
                subheadline: "共串联 \(chain.count) 环主支线契约",
                emblem: .ancientScroll,
                accentHex: WikiEntityKind.quest.accentHex,
                sections: sections,
                footerNote: "织局 LoomTable · 任务链长卷"
            )

        case .lastTimeRecap(let campaignId):
            guard let campaign = try? container.campaignRepository.fetchCampaign(id: campaignId) else { return nil }
            let sessions = (try? container.sessionRepository.fetchSessions(campaignId: campaignId)) ?? []
            let events = (try? container.chronicleRepository.fetchEvents(campaignId: campaignId)) ?? []
            let quests = (try? container.questRepository.fetchQuests(campaignId: campaignId)) ?? []
            let chars = (try? container.characterRepository.fetchCharacters(campaignId: campaignId)) ?? []
            let recap = ChronicleAutoExtractEngine.buildLastTimeRecap(
                campaign: campaign,
                sessions: sessions,
                chronicleEvents: events,
                quests: quests,
                characters: chars
            )
            var sections: [WikiExportPosterPayload.Section] = []
            if let headline = recap.latestSessionHeadline {
                sections.append(.init(heading: "上回战报 · \(headline)", bodyLines: [recap.latestSessionSummary, recap.unresolvedCliffhanger.isEmpty ? "" : "悬念：\(recap.unresolvedCliffhanger)"].filter { !$0.isEmpty }))
            }
            if !recap.urgentQuestTitles.isEmpty {
                sections.append(.init(heading: "当前首要任务", bodyLines: recap.urgentQuestTitles))
            }
            if !recap.recentChronicleEvents.isEmpty {
                sections.append(.init(heading: "编年大事摘要", bodyLines: recap.recentChronicleEvents.map { "• [\($0.inGameDateLabel)] \($0.title)" }))
            }
            return WikiExportPosterPayload(
                campaignTitle: campaign.title,
                badgeLabel: "开团前情提要 · RECAP",
                headline: "《\(campaign.title)》上回书",
                subheadline: recap.currentInGameDateLabel,
                emblem: campaign.emblem,
                accentHex: campaign.accentHex,
                sections: sections,
                footerNote: "织局 LoomTable · 开团回顾卷轴"
            )
        }
    }
}

/// 【职责说明】：用于离屏渲染 2x PNG 的羊皮纸长卷海报布局视图。
/// 【设计模式】：Pure Poster Renderer View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WikiParchmentPosterView: View {
    @Environment(\.arcaneTheme) private var theme
    public let payload: WikiExportPosterPayload

    public init(payload: WikiExportPosterPayload) {
        self.payload = payload
    }

    public var body: some View {
        let accent = Color(hex: payload.accentHex)
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                ArcaneSigilCanvas(emblem: payload.emblem, accentColor: accent)
                    .frame(width: 56, height: 56)
                VStack(alignment: .leading, spacing: 3) {
                    Text("\(payload.campaignTitle) · \(payload.badgeLabel)")
                        .font(ArcaneTypography.microRune)
                        .foregroundStyle(theme.brassPrimary)
                    Text(payload.headline)
                        .font(ArcaneTypography.pageTitle)
                        .foregroundStyle(theme.primaryText)
                    if !payload.subheadline.isEmpty {
                        Text(payload.subheadline)
                            .font(ArcaneTypography.captionNote)
                            .foregroundStyle(theme.secondaryText)
                    }
                }
                Spacer()
            }
            .padding(14)
            .background(theme.cardElevatedSurface)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .stroke(accent.opacity(0.65), lineWidth: 1.4)
            }

            ForEach(payload.sections) { sec in
                VStack(alignment: .leading, spacing: 6) {
                    Text(sec.heading)
                        .font(ArcaneTypography.sectionHeader)
                        .foregroundStyle(theme.brassBorderStroke)
                    ForEach(sec.bodyLines, id: \.self) { line in
                        Text(line)
                            .font(ArcaneTypography.bodyNarrative)
                            .foregroundStyle(theme.primaryText)
                            .lineSpacing(3)
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(theme.cardSurface)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay {
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(theme.brassBorderStroke.opacity(0.35), lineWidth: 1)
                }
            }

            HStack {
                Spacer()
                Text(payload.footerNote)
                    .font(ArcaneTypography.microRune)
                    .foregroundStyle(theme.mutedText)
                Spacer()
            }
            .padding(.top, 4)
        }
        .padding(16)
        .background(
            ZStack {
                theme.canvasBackground
                ContourMapCanvas(seed: 317, opacity: 0.22)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .stroke(theme.brassPrimary.opacity(0.65), lineWidth: 1.5)
        }
    }
}
