//
//  WikiLocationDetailAndEditorViews.swift
//  LoomTable
//
//  【职责说明】：实现世界地点设定集深度详情页（层级树、分类与险度、居民与实控派系、传闻与秘密、到访记录、历史战斗遭遇聚合、Step 6 嵌入地图预留卡）及编辑器。
//  【设计模式】：MVVM View + ViewModel + 命令调度。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import Observation
import SwiftUI

// MARK: - 1. 地点详情 ViewModel

/// 【职责说明】：聚合地点的上级/子级地理树、居民 NPC、历史团务到访与战斗遭遇。
/// 【设计模式】：MVVM ViewModel。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
@Observable
public final class WikiLocationDetailViewModel {
    public let campaignId: UUID
    public let locationId: UUID
    private let container: AppContainer
    private var eventToken: EventSubscriptionToken?

    public private(set) var location: Location?
    public private(set) var parentLocation: Location?
    public private(set) var childLocations: [Location] = []
    public private(set) var controllingFaction: Faction?
    public private(set) var residentNPCs: [NPC] = []
    public private(set) var relatedQuests: [Quest] = []
    public private(set) var storedItems: [Item] = []
    public private(set) var featuredSessions: [SessionLog] = []
    public private(set) var relatedEncounters: [CombatEncounter] = []
    public private(set) var allRefs: [WikiEntityRef] = []
    public private(set) var linkIndex: WikiBidirectionalLinkIndex
    public var isSecretsRevealed: Bool = false

    public init(campaignId: UUID, locationId: UUID, container: AppContainer) {
        self.campaignId = campaignId
        self.locationId = locationId
        self.container = container
        self.linkIndex = WikiBidirectionalLinkIndex(campaignId: campaignId)
        reload()
        if let location {
            WikiEntryContextActionHelper.recordVisit(
                container: container,
                campaignId: campaignId,
                kind: .location,
                entityId: location.id,
                title: location.name,
                subtitle: location.regionSubtitle
            )
        }
        self.eventToken = container.eventBus.subscribe { [weak self] _ in
            self?.reload()
        }
    }

    public func reload() {
        do {
            let npcs = try container.npcRepository.fetchNPCs(campaignId: campaignId)
            let locs = try container.locationRepository.fetchLocations(campaignId: campaignId)
            let quests = try container.questRepository.fetchQuests(campaignId: campaignId)
            let items = try container.itemRepository.fetchItems(campaignId: campaignId)
            let factions = try container.factionRepository.fetchFactions(campaignId: campaignId)
            let sessions = try container.sessionRepository.fetchSessions(campaignId: campaignId)
            let events = try container.chronicleRepository.fetchEvents(campaignId: campaignId)
            let encounters = try container.encounterRepository.fetchEncounters(campaignId: campaignId)

            let current = locs.first(where: { $0.id == locationId })
            self.location = current
            if let current {
                self.parentLocation = current.parentLocationId.flatMap { pid in locs.first(where: { $0.id == pid }) }
                self.childLocations = locs.filter { $0.parentLocationId == current.id }
                self.controllingFaction = current.controllingFactionId.flatMap { fid in factions.first(where: { $0.id == fid }) }
                self.residentNPCs = npcs.filter {
                    $0.homeLocationId == current.id || current.wikiProfile.residentNPCIds.contains($0.id)
                }
                self.relatedQuests = quests.filter {
                    $0.primaryLocationId == current.id || $0.wikiProfile.relatedLocationIds.contains(current.id)
                }
                self.storedItems = items.filter { $0.storedLocationId == current.id }
                self.featuredSessions = sessions.filter { $0.featuredLocationIds.contains(current.id) }
                self.relatedEncounters = encounters.filter { $0.locationId == current.id }
            }

            self.allRefs = WikiLinkParserAndIndexEngine.collectAllRefs(
                npcs: npcs,
                locations: locs,
                quests: quests,
                items: items,
                factions: factions
            )
            self.linkIndex = WikiLinkParserAndIndexEngine.buildIndex(
                campaignId: campaignId,
                npcs: npcs,
                locations: locs,
                quests: quests,
                items: items,
                factions: factions,
                sessions: sessions,
                chronicleEvents: events
            )
        } catch {
            container.router.showToast("读取地点详情失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func toggleExplored() {
        guard let before = location else { return }
        var after = before
        after.isExplored.toggle()
        after.updatedAt = Date()
        performSave(before: before, after: after, title: after.isExplored ? "「\(after.name)」标为已踏足" : "「\(after.name)」标为未探索")
    }

    public func appendVisitRecord(summary: String, dateLabel: String) {
        let clean = summary.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, let before = location else { return }
        var after = before
        after.isExplored = true
        after.wikiProfile.visitHistory.append(
            LocationVisitRecord(
                inGameDateLabel: dateLabel.trimmingCharacters(in: .whitespacesAndNewlines),
                summary: clean
            )
        )
        after.updatedAt = Date()
        performSave(before: before, after: after, title: "记录小队到访「\(after.name)」")
    }

    public func toggleRumorReveal(rumorId: UUID) {
        guard let before = location,
              let idx = before.wikiProfile.rumors.firstIndex(where: { $0.id == rumorId }) else { return }
        var after = before
        after.wikiProfile.rumors[idx].isRevealedToPlayers.toggle()
        after.updatedAt = Date()
        performSave(before: before, after: after, title: "切换传闻公开状态")
    }

    public func insertToSessionAgenda() {
        guard let loc = location, let ref = linkIndex.refsById[loc.id] else { return }
        WikiEntryContextActionHelper.insertEntryToSessionAgenda(
            container: container,
            campaignId: campaignId,
            ref: ref,
            linkedLocationId: loc.id,
            note: loc.sensoryAtmosphere
        )
    }

    public func openExportSheet() {
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        container.router.presentSheet(.wikiParchmentExport(.singleEntry(campaignId: campaignId, kind: .location, entityId: locationId)))
    }

    public func openEdit() {
        guard let location else { return }
        container.sensoryDispatcher.dispatch(.brassLatch)
        container.router.presentSheet(.editWikiLocation(location))
    }

    public func openAddChildLocation() {
        container.sensoryDispatcher.dispatch(.brassLatch)
        container.router.presentSheet(.createWikiLocation(campaignId: campaignId, parentId: locationId, prefillName: nil))
    }

    public func requestDelete(onDeleted: @escaping @MainActor () -> Void) {
        guard let location else { return }
        container.sensoryDispatcher.dispatch(.waxSealStamp)
        container.router.presentConfirm(
            ConfirmDialogPayload(
                title: "移除地点「\(location.name)」？",
                message: "删除后可通过底部撤销条恢复。",
                confirmTitle: "确认删除",
                cancelTitle: "保留",
                isDestructive: true
            ) { [weak self] in
                guard let self else { return }
                self.container.router.dismissConfirm()
                do {
                    try self.container.commandHistory.perform(
                        DeleteLocationCommand(location: location, repository: self.container.locationRepository, eventBus: self.container.eventBus)
                    )
                    onDeleted()
                } catch {
                    self.container.router.showToast("删除失败：\(error.localizedDescription)", tone: .crimsonAlert)
                }
            }
        )
    }

    private func performSave(before: Location, after: Location, title: String) {
        do {
            try container.commandHistory.perform(
                SaveLocationCommand(previous: before, updated: after, repository: container.locationRepository, eventBus: container.eventBus, customTitle: title)
            )
        } catch {
            container.router.showToast("更新失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }
}

// MARK: - 2. 地点深度详情视图

/// 【职责说明】：世界地点设定集深度档案页。
/// 【设计模式】：MVVM View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WikiLocationDetailView: View {
    @Environment(\.arcaneTheme) private var theme
    @State private var viewModel: WikiLocationDetailViewModel
    @State private var newVisitSummary: String = ""
    @State private var newVisitDateLabel: String = ""
    private let container: AppContainer

    public init(campaignId: UUID, locationId: UUID, container: AppContainer) {
        self.container = container
        self._viewModel = State(initialValue: WikiLocationDetailViewModel(campaignId: campaignId, locationId: locationId, container: container))
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(
                title: viewModel.location?.name ?? "地理志",
                subtitle: viewModel.location?.regionSubtitle ?? "LOCATION ARCHIVE",
                onBack: { container.router.popCampaignPath() }
            ) {
                HStack(spacing: 8) {
                    Button {
                        viewModel.openExportSheet()
                    } label: {
                        Image(systemName: "photo.on.rectangle")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(theme.brassBrightHighlight)
                            .frame(width: 34, height: 34)
                            .background(theme.cardSurface)
                            .clipShape(Circle())
                            .overlay {
                                Circle().stroke(theme.brassBorderStroke.opacity(0.55), lineWidth: 1)
                            }
                    }
                    .buttonStyle(.plain)

                    ArcaneButton("编辑", systemImage: "pencil", variant: .parchmentSecondary, compact: true) {
                        viewModel.openEdit()
                    }

                    Button {
                        viewModel.requestDelete {
                            container.router.popCampaignPath()
                        }
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(theme.waxSealCrimson)
                            .frame(width: 34, height: 34)
                            .background(theme.cardSurface)
                            .clipShape(Circle())
                            .overlay {
                                Circle().stroke(theme.waxSealCrimson.opacity(0.6), lineWidth: 1)
                            }
                    }
                    .buttonStyle(.plain)
                }
            }

            if let loc = viewModel.location {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: ArcaneMetrics.spacingM) {
                        overviewCard(loc: loc)
                        hierarchyCard(loc: loc)
                        atmosphereAndSecretsCard(loc: loc)
                        rumorsCard(loc: loc)
                        residentsAndLinkedCard
                        visitsAndEncountersCard(loc: loc)
                        mapEmbedContractCard(loc: loc)
                        WikiBidirectionalLinksPanel(
                            entityId: loc.id,
                            campaignId: viewModel.campaignId,
                            linkIndex: viewModel.linkIndex,
                            container: container
                        )
                    }
                    .padding(.horizontal, ArcaneMetrics.spacingM)
                    .padding(.top, ArcaneMetrics.spacingM)
                    .padding(.bottom, 120)
                }
            } else {
                ArcaneEmptyState(title: "地点档案已移除", message: "可通过底部撤销条还原。", dieKind: .d12)
                    .padding()
                Spacer()
            }
        }
        .navigationBarBackButtonHidden(true)
        .arcaneBackdrop(starSeed: 547, showStarMap: true)
    }

    private func overviewCard(loc: Location) -> some View {
        ArcaneCard(showContourBackdrop: true, contourSeed: 408, showCandleGlow: true) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    ArcaneSigilCanvas(emblem: loc.emblem, accentColor: Color(hex: WikiEntityKind.location.accentHex))
                        .frame(width: 54, height: 54)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(loc.name)
                            .font(ArcaneTypography.pageTitle)
                            .foregroundStyle(theme.primaryText)
                        HStack(spacing: 6) {
                            ArcaneChipTag(loc.wikiProfile.category.displayName, tintColor: Color(hex: WikiEntityKind.location.accentHex))
                            ArcaneChipTag(loc.scale.displayName)
                            ArcaneChipTag(loc.isExplored ? "已踏足" : "未探索", tintColor: loc.isExplored ? theme.emeraldSuccess : theme.candleAccent) {
                                viewModel.toggleExplored()
                            }
                        }
                    }
                }

                HStack(spacing: 8) {
                    ArcaneStatBadge(title: "险度评级", scoreText: "\(loc.hazardRating)/10", evaluationText: loc.hazardRating >= 6 ? "高危禁区" : "可控", isHighlighted: loc.hazardRating >= 6)
                    ArcaneStatBadge(title: "常驻人物", scoreText: "\(viewModel.residentNPCs.count)", evaluationText: "位")
                    ArcaneStatBadge(title: "历史遭遇", scoreText: "\(viewModel.relatedEncounters.count)", evaluationText: "场战斗")
                }

                if !loc.wikiProfile.governanceAndOrder.isEmpty {
                    Text("行政治安：\(loc.wikiProfile.governanceAndOrder)")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.brassBrightHighlight)
                }

                if let faction = viewModel.controllingFaction {
                    Button {
                        container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: .faction, entityId: faction.id)
                    } label: {
                        ArcaneChipTag("实控派系：\(faction.name)", systemImage: "shield.fill", tintColor: Color(hex: WikiEntityKind.faction.accentHex))
                    }
                    .buttonStyle(.plain)
                }

                WikiRichLinkedTextView(
                    text: loc.summary,
                    refs: viewModel.allRefs,
                    onTapResolvedLink: { ref in
                        container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: ref.kind, entityId: ref.id)
                    }
                )

                ArcaneButton("嵌入团务议程", systemImage: "text.badge.plus", variant: .parchmentSecondary, compact: true) {
                    viewModel.insertToSessionAgenda()
                }
            }
        }
    }

    private func hierarchyCard(loc: Location) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("地理层级与子地点树") {
                    ArcaneButton("新增子地点", systemImage: "plus", variant: .parchmentSecondary, compact: true) {
                        viewModel.openAddChildLocation()
                    }
                }
                if let parent = viewModel.parentLocation {
                    Button {
                        container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: .location, entityId: parent.id)
                    } label: {
                        ArcaneChipTag("上级疆域：\(parent.name)", systemImage: "arrow.up.left")
                    }
                    .buttonStyle(.plain)
                }
                if viewModel.childLocations.isEmpty {
                    Text("尚无下辖子区域或地标节点。")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.mutedText)
                } else {
                    ForEach(viewModel.childLocations) { child in
                        Button {
                            container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: .location, entityId: child.id)
                        } label: {
                            ArcaneListRow(emblem: child.emblem, title: child.name, subtitle: "\(child.wikiProfile.category.displayName) · 险度 \(child.hazardRating)") {
                                Image(systemName: "chevron.right").foregroundStyle(theme.brassPrimary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func atmosphereAndSecretsCard(loc: Location) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("感官氛围、险境说明与秘密") {
                    ArcaneButton(
                        viewModel.isSecretsRevealed ? "加封秘密" : "揭封秘密",
                        systemImage: viewModel.isSecretsRevealed ? "lock" : "lock.open",
                        variant: .crimsonDestructive,
                        compact: true
                    ) {
                        container.sensoryDispatcher.dispatch(.waxSealStamp)
                        viewModel.isSecretsRevealed.toggle()
                    }
                }

                if !loc.sensoryAtmosphere.isEmpty {
                    Text("感官描摹：\(loc.sensoryAtmosphere)")
                        .font(ArcaneTypography.bodyNarrative)
                        .foregroundStyle(theme.primaryText)
                }
                if !loc.wikiProfile.dangerNotes.isEmpty {
                    Text("险境注解：\(loc.wikiProfile.dangerNotes)")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.candleAccent)
                }
                if !loc.wikiProfile.playerLoreNotes.isEmpty {
                    WikiRichLinkedTextView(
                        text: loc.wikiProfile.playerLoreNotes,
                        refs: viewModel.allRefs,
                        onTapResolvedLink: { ref in
                            container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: ref.kind, entityId: ref.id)
                        }
                    )
                }

                if viewModel.isSecretsRevealed && !loc.gmSecrets.isEmpty {
                    ArcaneDivider()
                    WikiRichLinkedTextView(
                        text: "GM 秘密：" + loc.gmSecrets,
                        refs: viewModel.allRefs,
                        onTapResolvedLink: { ref in
                            container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: ref.kind, entityId: ref.id)
                        }
                    )
                }
            }
        }
    }

    private func rumorsCard(loc: Location) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("传闻与街头风言", subtitle: "\(loc.wikiProfile.rumors.count) 条情报")
                if loc.wikiProfile.rumors.isEmpty {
                    Text("暂无流传的传闻，可在编辑面板添加真假传闻。")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.mutedText)
                } else {
                    ForEach(loc.wikiProfile.rumors) { rumor in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(rumor.title)
                                    .font(ArcaneTypography.captionNote.weight(.semibold))
                                    .foregroundStyle(theme.primaryText)
                                Spacer()
                                ArcaneChipTag(rumor.isTrue ? "真情报" : "误导谣言", tintColor: rumor.isTrue ? theme.emeraldSuccess : theme.waxSealCrimson)
                                ArcaneChipTag(rumor.isRevealedToPlayers ? "已公开" : "待投放", isSelected: rumor.isRevealedToPlayers) {
                                    viewModel.toggleRumorReveal(rumorId: rumor.id)
                                }
                            }
                            WikiRichLinkedTextView(
                                text: rumor.content,
                                refs: viewModel.allRefs,
                                onTapResolvedLink: { ref in
                                    container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: ref.kind, entityId: ref.id)
                                }
                            )
                        }
                        .padding(10)
                        .background(theme.inputSlotBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }
            }
        }
    }

    private var residentsAndLinkedCard: some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("当地人物、关联任务与器物")
                if viewModel.residentNPCs.isEmpty && viewModel.relatedQuests.isEmpty && viewModel.storedItems.isEmpty {
                    Text("尚无绑定至此处的 NPC、任务或遗物。")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.mutedText)
                } else {
                    ForEach(viewModel.residentNPCs) { npc in
                        Button {
                            container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: .npc, entityId: npc.id)
                        } label: {
                            ArcaneListRow(emblem: npc.emblem, title: npc.name, subtitle: "常驻人物 · \(npc.titleOrRole)") {
                                ArcaneChipTag(npc.disposition.displayName)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    ForEach(viewModel.relatedQuests) { q in
                        Button {
                            container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: .quest, entityId: q.id)
                        } label: {
                            ArcaneListRow(emblem: .ancientScroll, title: q.title, subtitle: "关联任务 · \(q.status.displayName)") {
                                Image(systemName: "chevron.right").foregroundStyle(theme.brassPrimary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    ForEach(viewModel.storedItems) { item in
                        Button {
                            container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: .item, entityId: item.id)
                        } label: {
                            ArcaneListRow(emblem: .arcaneKey, title: item.name, subtitle: "存放器物 · \(item.rarity.displayName)") {
                                Image(systemName: "chevron.right").foregroundStyle(theme.brassPrimary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func visitsAndEncountersCard(loc: Location) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("参观足迹与历史遭遇")

                // 自动聚合关联此地点的 SessionLog
                ForEach(viewModel.featuredSessions) { session in
                    Button {
                        container.router.pushSessionDetail(session.id)
                    } label: {
                        ArcaneListRow(
                            emblem: .ancientScroll,
                            title: session.formattedHeadline,
                            subtitle: "自动聚合团务 · \(session.inGameDateRange.isEmpty ? session.formattedDuration : session.inGameDateRange)"
                        ) {
                            ArcaneChipTag("第 \(session.sessionNumber) 幕")
                        }
                    }
                    .buttonStyle(.plain)
                }

                // 自动聚合发生在此地点的 CombatEncounter
                ForEach(viewModel.relatedEncounters) { enc in
                    Button {
                        container.router.pushCombatFromCampaign(enc.id)
                    } label: {
                        ArcaneListRow(
                            emblem: .crossedBlades,
                            title: enc.title,
                            subtitle: "历史交锋 · \(enc.currentRound) 轮 · \(CombatStateFactory.state(for: enc.phase).badgeTitle)"
                        ) {
                            Image(systemName: "chevron.right").foregroundStyle(theme.brassPrimary)
                        }
                    }
                    .buttonStyle(.plain)
                }

                // 手动录入到访记录
                ForEach(loc.wikiProfile.visitHistory) { rec in
                    HStack(alignment: .top, spacing: 8) {
                        ArcaneChipTag(rec.inGameDateLabel.isEmpty ? "到访记录" : rec.inGameDateLabel)
                        Text(rec.summary)
                            .font(ArcaneTypography.captionNote)
                            .foregroundStyle(theme.primaryText)
                    }
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(theme.inputSlotBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }

                HStack(spacing: 8) {
                    ArcaneTextField(label: "", placeholder: "日期（如霜降月15日）", text: $newVisitDateLabel)
                    ArcaneTextField(label: "", placeholder: "补充到访足迹摘要...", text: $newVisitSummary)
                    ArcaneButton("记录", variant: .parchmentSecondary, compact: true) {
                        viewModel.appendVisitRecord(summary: newVisitSummary, dateLabel: newVisitDateLabel)
                        newVisitSummary = ""
                        newVisitDateLabel = ""
                    }
                }
            }
        }
    }

    private func mapEmbedContractCard(loc: Location) -> some View {
        let contract = loc.wikiProfile.mapEmbedContract
        return ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                ArcaneSectionHeader("Step 6 嵌入地图与剧场模式契约", subtitle: "预留接入点 · 本步不渲染交互地图画布") {
                    ArcaneChipTag("契约已就绪", tintColor: theme.brassPrimary)
                }
                ZStack {
                    ContourMapCanvas(seed: UInt64(abs(loc.name.hashValue % 999) + 1), opacity: 0.4)
                        .frame(height: 82)
                        .background(theme.inputSlotBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("图层：\(loc.mapLayerKey) · 尺度：\(contract.preferredGridType)")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.brassBrightHighlight)
                            if let x = loc.mapCoordinateX, let y = loc.mapCoordinateY {
                                Text(String(format: "归一化锚点：(%.2f, %.2f) · 每格 %.1fm", x, y, contract.scaleMetersPerCell))
                                    .font(ArcaneTypography.numericSmall)
                                    .foregroundStyle(theme.secondaryText)
                            } else {
                                Text("等待 Step 6 世界星图钉点落位")
                                    .font(ArcaneTypography.captionNote)
                                    .foregroundStyle(theme.mutedText)
                            }
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 12)
                }
            }
        }
    }
}

// MARK: - 3. 地点编辑器 Sheet

/// 【职责说明】：世界地点创建与深度编辑表单。
/// 【设计模式】：MVVM Sheet View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WikiLocationEditorSheet: View {
    @Environment(\.arcaneTheme) private var theme
    private let container: AppContainer
    private let campaignId: UUID
    private let originalLocation: Location?

    @State private var name: String
    @State private var scale: LocationScale
    @State private var category: LocationCategory
    @State private var regionSubtitle: String
    @State private var parentLocationId: UUID?
    @State private var controllingFactionId: UUID?
    @State private var hazardRating: Int
    @State private var isExplored: Bool
    @State private var emblem: ArcaneEmblem
    @State private var governanceAndOrder: String
    @State private var dangerNotes: String
    @State private var summary: String
    @State private var sensoryAtmosphere: String
    @State private var playerLoreNotes: String
    @State private var gmSecrets: String
    @State private var mapLayerKey: String
    @State private var tagsInput: String
    @State private var rumors: [LocationRumorEntry]

    @State private var newRumorTitle: String = ""
    @State private var newRumorContent: String = ""
    @State private var newRumorIsTrue: Bool = true
    @State private var nameError: String? = nil

    private let availableLocations: [Location]
    private let availableFactions: [Faction]
    private let availableRefs: [WikiEntityRef]

    public init(container: AppContainer, campaignId: UUID, editing location: Location? = nil, defaultParentId: UUID? = nil, prefillName: String? = nil) {
        self.container = container
        self.campaignId = campaignId
        self.originalLocation = location

        let npcs = (try? container.npcRepository.fetchNPCs(campaignId: campaignId)) ?? []
        let locs = (try? container.locationRepository.fetchLocations(campaignId: campaignId)) ?? []
        let quests = (try? container.questRepository.fetchQuests(campaignId: campaignId)) ?? []
        let items = (try? container.itemRepository.fetchItems(campaignId: campaignId)) ?? []
        let facs = (try? container.factionRepository.fetchFactions(campaignId: campaignId)) ?? []

        self.availableLocations = locs.filter { $0.id != location?.id }
        self.availableFactions = facs
        self.availableRefs = WikiLinkParserAndIndexEngine.collectAllRefs(npcs: npcs, locations: locs, quests: quests, items: items, factions: facs)

        if let location {
            _name = State(initialValue: location.name)
            _scale = State(initialValue: location.scale)
            _category = State(initialValue: location.wikiProfile.category)
            _regionSubtitle = State(initialValue: location.regionSubtitle)
            _parentLocationId = State(initialValue: location.parentLocationId)
            _controllingFactionId = State(initialValue: location.controllingFactionId)
            _hazardRating = State(initialValue: location.hazardRating)
            _isExplored = State(initialValue: location.isExplored)
            _emblem = State(initialValue: location.emblem)
            _governanceAndOrder = State(initialValue: location.wikiProfile.governanceAndOrder)
            _dangerNotes = State(initialValue: location.wikiProfile.dangerNotes)
            _summary = State(initialValue: location.summary)
            _sensoryAtmosphere = State(initialValue: location.sensoryAtmosphere)
            _playerLoreNotes = State(initialValue: location.wikiProfile.playerLoreNotes)
            _gmSecrets = State(initialValue: location.gmSecrets)
            _mapLayerKey = State(initialValue: location.mapLayerKey)
            _tagsInput = State(initialValue: location.tags.joined(separator: "，"))
            _rumors = State(initialValue: location.wikiProfile.rumors)
        } else {
            _name = State(initialValue: prefillName ?? "")
            _scale = State(initialValue: .settlement)
            _category = State(initialValue: .settlement)
            _regionSubtitle = State(initialValue: "")
            _parentLocationId = State(initialValue: defaultParentId)
            _controllingFactionId = State(initialValue: nil)
            _hazardRating = State(initialValue: 2)
            _isExplored = State(initialValue: true)
            _emblem = State(initialValue: .lighthouse)
            _governanceAndOrder = State(initialValue: "")
            _dangerNotes = State(initialValue: "")
            _summary = State(initialValue: "")
            _sensoryAtmosphere = State(initialValue: "")
            _playerLoreNotes = State(initialValue: "")
            _gmSecrets = State(initialValue: "")
            _mapLayerKey = State(initialValue: "harbor")
            _tagsInput = State(initialValue: "")
            _rumors = State(initialValue: [])
        }
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(title: originalLocation == nil ? "新建世界地点" : "修订地点志", subtitle: "LOCATION WIKI EDITOR") {
                ArcaneButton("取消", variant: .ghostOutline, compact: true) {
                    container.router.dismissSheet()
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    ArcaneCard {
                        VStack(alignment: .leading, spacing: 12) {
                            ArcaneSectionHeader("基础定位与分类")
                            ArcaneTextField(label: "地点名称（必填）", placeholder: "例如：雾港铸钟工坊", text: $name, systemImage: "mappin", errorMessage: nameError, inputIdentifier: "wikiLocationEditor.nameField")
                            ArcaneTextField(label: "区域副题", placeholder: "例如：内港北麓 · 铜烟巷", text: $regionSubtitle)

                            Text("地点类别")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.mutedText)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(LocationCategory.allCases) { cat in
                                        ArcaneChipTag(cat.displayName, isSelected: category == cat) {
                                            category = cat
                                        }
                                    }
                                }
                            }

                            Text("地理尺度")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.mutedText)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(LocationScale.allCases) { sc in
                                        ArcaneChipTag(sc.displayName, isSelected: scale == sc) {
                                            scale = sc
                                        }
                                    }
                                }
                            }

                            ArcaneStepper(title: "险度评级 (0~10)", value: $hazardRating, range: 0...10)
                            ArcaneToggleRow(title: "冒险队已踏足探索", systemImage: "flag", isOn: $isExplored)

                            Text("上级疆域")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.mutedText)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ArcaneChipTag("顶层无上级", isSelected: parentLocationId == nil) { parentLocationId = nil }
                                    ForEach(availableLocations) { loc in
                                        ArcaneChipTag(loc.name, isSelected: parentLocationId == loc.id) { parentLocationId = loc.id }
                                    }
                                }
                            }

                            Text("控制派系")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.mutedText)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ArcaneChipTag("无主中立", isSelected: controllingFactionId == nil) { controllingFactionId = nil }
                                    ForEach(availableFactions) { f in
                                        ArcaneChipTag(f.name, isSelected: controllingFactionId == f.id) { controllingFactionId = f.id }
                                    }
                                }
                            }
                        }
                    }

                    ArcaneCard {
                        VStack(alignment: .leading, spacing: 12) {
                            ArcaneSectionHeader("行政、地貌与秘密")
                            ArcaneTextField(label: "行政治安格局", placeholder: "守卫巡逻、宵禁、关税...", text: $governanceAndOrder)
                            WikiLinkTextEditor(label: "公开概要（支持 [[链接]]）", placeholder: "简述该地点地貌与主要地标...", text: $summary, availableRefs: availableRefs, minHeight: 88)
                            ArcaneTextField(label: "感官氛围", placeholder: "气味、声响、光影...", text: $sensoryAtmosphere)
                            ArcaneTextField(label: "险境备注", placeholder: "地形灾害或潜伏危险...", text: $dangerNotes)
                            WikiLinkTextEditor(label: "人文百科（支持 [[链接]]）", placeholder: "居民日常与历史渊源...", text: $playerLoreNotes, availableRefs: availableRefs, minHeight: 74)
                            WikiLinkTextEditor(label: "GM 暗门与秘密", placeholder: "暗道开关、隐秘真相...", text: $gmSecrets, availableRefs: availableRefs, minHeight: 74)
                            ArcaneTextField(label: "地图图层键（Step 6 预留）", placeholder: "overworld / harbor / underdark", text: $mapLayerKey)
                            ArcaneTextField(label: "标签（逗号分隔）", placeholder: "码头，谜题，秘境", text: $tagsInput)
                        }
                    }

                    ArcaneCard {
                        VStack(alignment: .leading, spacing: 10) {
                            ArcaneSectionHeader("传闻板条目")
                            ForEach(rumors) { r in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("\(r.title) (\(r.isTrue ? "真" : "假"))")
                                            .font(ArcaneTypography.captionNote.weight(.semibold))
                                            .foregroundStyle(theme.primaryText)
                                        Text(r.content)
                                            .font(.system(size: 11))
                                            .foregroundStyle(theme.secondaryText)
                                    }
                                    Spacer()
                                    Button {
                                        rumors.removeAll { $0.id == r.id }
                                    } label: {
                                        Image(systemName: "xmark.circle.fill").foregroundStyle(theme.waxSealCrimson)
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(8)
                                .background(theme.inputSlotBackground)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                            ArcaneTextField(label: "传闻标题", placeholder: "如：钟塔地下渗水声", text: $newRumorTitle)
                            ArcaneTextField(label: "传闻内容", placeholder: "坊间流传的具体说法...", text: $newRumorContent)
                            HStack {
                                ArcaneToggleRow(title: "情报为真", systemImage: "checkmark.circle", isOn: $newRumorIsTrue)
                                ArcaneButton("添加传闻", variant: .parchmentSecondary, compact: true) {
                                    let t = newRumorTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                                    let c = newRumorContent.trimmingCharacters(in: .whitespacesAndNewlines)
                                    guard !t.isEmpty && !c.isEmpty else { return }
                                    rumors.append(LocationRumorEntry(title: t, content: c, isTrue: newRumorIsTrue, isRevealedToPlayers: true))
                                    newRumorTitle = ""
                                    newRumorContent = ""
                                }
                            }
                        }
                    }

                    ArcaneButton(originalLocation == nil ? "保存新地点" : "保存修订", systemImage: "checkmark.seal.fill", variant: .brassPrimary, fullWidth: true) {
                        saveLocation()
                    }
                    .accessibilityIdentifier("wikiLocationEditor.saveButton")
                }
                .padding(ArcaneMetrics.spacingM)
                .padding(.bottom, 40)
            }
        }
        .arcaneBackdrop(starSeed: 551, showStarMap: false)
    }

    private func saveLocation() {
        nameError = nil
        let parsedTags = tagsInput
            .split { $0 == "," || $0 == "，" || $0 == "、" }
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let now = Date()
        var profile = originalLocation?.wikiProfile ?? LocationWikiProfile()
        profile.category = category
        profile.governanceAndOrder = governanceAndOrder.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.dangerNotes = dangerNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.playerLoreNotes = playerLoreNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.rumors = rumors

        let draft = Location(
            id: originalLocation?.id ?? UUID(),
            campaignId: campaignId,
            parentLocationId: parentLocationId,
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            scale: scale,
            regionSubtitle: regionSubtitle.trimmingCharacters(in: .whitespacesAndNewlines),
            summary: summary.trimmingCharacters(in: .whitespacesAndNewlines),
            sensoryAtmosphere: sensoryAtmosphere.trimmingCharacters(in: .whitespacesAndNewlines),
            gmSecrets: gmSecrets.trimmingCharacters(in: .whitespacesAndNewlines),
            hazardRating: hazardRating,
            isExplored: isExplored,
            controllingFactionId: controllingFactionId,
            mapCoordinateX: originalLocation?.mapCoordinateX,
            mapCoordinateY: originalLocation?.mapCoordinateY,
            mapLayerKey: mapLayerKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "overworld" : mapLayerKey,
            tags: parsedTags,
            emblem: emblem,
            isSample: originalLocation?.isSample ?? false,
            wikiProfile: profile,
            createdAt: originalLocation?.createdAt ?? now,
            updatedAt: now
        )

        do {
            try DomainValidator.validate(draft)
            try container.commandHistory.perform(
                SaveLocationCommand(previous: originalLocation, updated: draft, repository: container.locationRepository, eventBus: container.eventBus)
            )
            container.router.dismissSheet()
        } catch let err as DomainValidationError {
            container.sensoryDispatcher.dispatch(.waxSealStamp)
            if err.field == "name" {
                nameError = err.message
            } else {
                container.router.showToast(err.message, tone: .crimsonAlert)
            }
        } catch {
            container.router.showToast("保存失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }
}
