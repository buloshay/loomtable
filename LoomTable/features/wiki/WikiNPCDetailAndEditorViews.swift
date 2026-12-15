//
//  WikiNPCDetailAndEditorViews.swift
//  LoomTable
//
//  【职责说明】：实现 NPC 设定集深度档案页（纹章肖像、状态/态度速切、GM/玩家双轨描述火漆遮蔽、有向羁绊图管理、生物模板迁移与遭遇拉起）及完整编辑器。
//  【设计模式】：MVVM View + ViewModel + 命令调度。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸非标美学。
//

import Observation
import SwiftUI

// MARK: - 1. NPC 详情 ViewModel

/// 【职责说明】：驱动单个 NPC 深度 Wiki 档案的状态切换、生物模板迁移、遭遇拉起与双向链接加载。
/// 【设计模式】：MVVM ViewModel。
/// 【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)。
@MainActor
@Observable
public final class WikiNPCDetailViewModel {
    public let campaignId: UUID
    public let npcId: UUID
    private let container: AppContainer
    private var eventToken: EventSubscriptionToken?

    public private(set) var npc: NPC?
    public private(set) var faction: Faction?
    public private(set) var homeLocation: Location?
    public private(set) var allRefs: [WikiEntityRef] = []
    public private(set) var linkIndex: WikiBidirectionalLinkIndex
    public private(set) var relatedEncounters: [CombatEncounter] = []
    public var isSecretRevealed: Bool = false

    public init(campaignId: UUID, npcId: UUID, container: AppContainer) {
        self.campaignId = campaignId
        self.npcId = npcId
        self.container = container
        self.linkIndex = WikiBidirectionalLinkIndex(campaignId: campaignId)
        reload()
        if let npc {
            WikiEntryContextActionHelper.recordVisit(
                container: container,
                campaignId: campaignId,
                kind: .npc,
                entityId: npc.id,
                title: npc.name,
                subtitle: npc.titleOrRole
            )
        }
        self.eventToken = container.eventBus.subscribe { [weak self] _ in
            self?.reload()
        }
    }

    public func reload() {
        do {
            let npcs = try container.npcRepository.fetchNPCs(campaignId: campaignId)
            let locations = try container.locationRepository.fetchLocations(campaignId: campaignId)
            let quests = try container.questRepository.fetchQuests(campaignId: campaignId)
            let items = try container.itemRepository.fetchItems(campaignId: campaignId)
            let factions = try container.factionRepository.fetchFactions(campaignId: campaignId)
            let sessions = try container.sessionRepository.fetchSessions(campaignId: campaignId)
            let events = try container.chronicleRepository.fetchEvents(campaignId: campaignId)
            let encounters = try container.encounterRepository.fetchEncounters(campaignId: campaignId)

            self.npc = npcs.first(where: { $0.id == npcId })
            if let npc {
                self.faction = npc.factionId.flatMap { fid in factions.first(where: { $0.id == fid }) }
                self.homeLocation = npc.homeLocationId.flatMap { lid in locations.first(where: { $0.id == lid }) }
                self.relatedEncounters = encounters.filter { enc in
                    npc.wikiProfile.encounterAppearances.contains(enc.id)
                        || enc.combatants.contains(where: { $0.linkedNPCId == npc.id })
                }
            } else {
                self.faction = nil
                self.homeLocation = nil
                self.relatedEncounters = []
            }

            self.allRefs = WikiLinkParserAndIndexEngine.collectAllRefs(
                npcs: npcs,
                locations: locations,
                quests: quests,
                items: items,
                factions: factions
            )
            self.linkIndex = WikiLinkParserAndIndexEngine.buildIndex(
                campaignId: campaignId,
                npcs: npcs,
                locations: locations,
                quests: quests,
                items: items,
                factions: factions,
                sessions: sessions,
                chronicleEvents: events
            )
        } catch {
            container.router.showToast("读取 NPC 档案失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public var boundTemplate: OriginalCreatureTemplate? {
        guard let tid = npc?.resolvedTemplateId else { return nil }
        return BestiaryCatalog.find(id: tid)
    }

    public var needsTemplateMigration: Bool {
        guard let npc, let tid = npc.resolvedTemplateId else { return false }
        return npc.wikiProfile.creatureTemplateId != tid || npc.wikiProfile.playerVisibleDescription.isEmpty
    }

    public func toggleSecretSeal() {
        container.sensoryDispatcher.dispatch(isSecretRevealed ? .parchmentTurn : .waxSealStamp)
        isSecretRevealed.toggle()
    }

    public func updateDisposition(_ newDisp: NPCDisposition) {
        guard let before = npc, before.disposition != newDisp else { return }
        var after = before
        after.disposition = newDisp
        after.updatedAt = Date()
        performSave(before: before, after: after, title: "「\(after.name)」态度转为\(newDisp.displayName)")
    }

    public func updateVitalStatus(_ newStatus: EntityVitalStatus) {
        guard let before = npc, before.vitalStatus != newStatus else { return }
        var after = before
        after.vitalStatus = newStatus
        after.updatedAt = Date()
        performSave(before: before, after: after, title: "「\(after.name)」状态转为\(newStatus.displayName)")
    }

    public func togglePlayerReveal() {
        guard let before = npc else { return }
        var after = before
        after.isRevealedToPlayers.toggle()
        after.updatedAt = Date()
        performSave(before: before, after: after, title: after.isRevealedToPlayers ? "已向玩家公开「\(after.name)」" : "已隐藏「\(after.name)」")
    }

    public func migrateCreatureTemplateFields() {
        guard let before = npc else { return }
        let after = WikiCrossModuleBridgeService.migrateTemplateFieldsIfNeeded(for: before)
        guard after != before else { return }
        performSave(before: before, after: after, title: "补全「\(after.name)」生物模板百科字段")
    }

    /// 【业务意图】：直接从 NPC 档案一键创建并跳转到包含该 NPC（及其生物模板属性）的先攻遭遇。
    public func launchCombatEncounterWithNPC() {
        guard let npc else { return }
        let encounterId = UUID()
        var combatants: [CombatantEntry] = []
        if let chars = try? container.characterRepository.fetchCharacters(campaignId: campaignId) {
            for c in chars {
                combatants.append(CombatantEntry(
                    encounterId: encounterId,
                    linkedCharacterId: c.id,
                    displayName: c.name,
                    side: .party,
                    initiativeScore: 10 + c.initiativeBonus,
                    tieBreakerBonus: c.initiativeBonus,
                    currentHP: c.currentHP,
                    maxHP: c.maxHP,
                    temporaryHP: c.temporaryHP,
                    armorClass: c.armorOrDefense,
                    isConcentrating: c.spellbook.activeConcentrationSpellId != nil
                ))
            }
        }
        combatants.append(WikiCrossModuleBridgeService.makeCombatant(from: npc, encounterId: encounterId))
        let encounter = CombatEncounter(
            id: encounterId,
            campaignId: campaignId,
            title: "遭遇：\(npc.name)",
            locationId: npc.homeLocationId,
            status: .preparing,
            environmentNotes: "由 NPC 档案「\(npc.name)」快速拉起的先攻对峙。",
            combatants: combatants
        )
        do {
            try container.commandHistory.perform(
                CreateCombatEncounterCommand(
                    encounter: encounter,
                    repository: container.encounterRepository,
                    eventBus: container.eventBus
                )
            )
            container.router.pushCombatFromCampaign(encounter.id)
        } catch {
            container.router.showToast("发起遭遇失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func insertToSessionAgenda() {
        guard let npc, let ref = linkIndex.refsById[npc.id] else { return }
        WikiEntryContextActionHelper.insertEntryToSessionAgenda(
            container: container,
            campaignId: campaignId,
            ref: ref,
            linkedLocationId: npc.homeLocationId,
            note: npc.publicGoals
        )
    }

    public func openExportSheet() {
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        container.router.presentSheet(.wikiParchmentExport(.singleEntry(campaignId: campaignId, kind: .npc, entityId: npcId)))
    }

    public func openEdit() {
        guard let npc else { return }
        container.sensoryDispatcher.dispatch(.brassLatch)
        container.router.presentSheet(.editWikiNPC(npc))
    }

    public func requestDelete(onDeleted: @escaping @MainActor () -> Void) {
        guard let npc else { return }
        container.sensoryDispatcher.dispatch(.waxSealStamp)
        container.router.presentConfirm(
            ConfirmDialogPayload(
                title: "移除人物「\(npc.name)」？",
                message: "删除后可通过底部撤销条还原完整人物志与羁绊网。",
                confirmTitle: "确认删除",
                cancelTitle: "保留",
                isDestructive: true
            ) { [weak self] in
                guard let self else { return }
                self.container.router.dismissConfirm()
                do {
                    try self.container.commandHistory.perform(
                        DeleteNPCCommand(npc: npc, repository: self.container.npcRepository, eventBus: self.container.eventBus)
                    )
                    onDeleted()
                } catch {
                    self.container.router.showToast("删除失败：\(error.localizedDescription)", tone: .crimsonAlert)
                }
            }
        )
    }

    private func performSave(before: NPC, after: NPC, title: String) {
        do {
            try container.commandHistory.perform(
                SaveNPCCommand(previous: before, updated: after, repository: container.npcRepository, eventBus: container.eventBus, customTitle: title)
            )
        } catch {
            container.router.showToast("保存失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }
}

// MARK: - 2. NPC 深度详情视图

/// 【职责说明】：NPC 设定集深度档案页。
/// 【设计模式】：MVVM View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WikiNPCDetailView: View {
    @Environment(\.arcaneTheme) private var theme
    @State private var viewModel: WikiNPCDetailViewModel
    private let container: AppContainer

    public init(campaignId: UUID, npcId: UUID, container: AppContainer) {
        self.container = container
        self._viewModel = State(initialValue: WikiNPCDetailViewModel(campaignId: campaignId, npcId: npcId, container: container))
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(
                title: viewModel.npc?.name ?? "人物卷宗",
                subtitle: viewModel.npc?.titleOrRole ?? "NPC ARCHIVE",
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
                    .accessibilityIdentifier("wikiNPC.exportButton")

                    ArcaneButton("编辑", systemImage: "pencil", variant: .parchmentSecondary, compact: true) {
                        viewModel.openEdit()
                    }
                    .accessibilityIdentifier("wikiNPC.editButton")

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
                    .accessibilityIdentifier("wikiNPC.deleteButton")
                }
            }

            if let npc = viewModel.npc {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: ArcaneMetrics.spacingM) {
                        heroHeaderCard(npc: npc)
                        statusAndDispositionCard(npc: npc)
                        dualTrackDescriptionCard(npc: npc)
                        personalityAndMotivationCard(npc: npc)
                        relationshipsCard(npc: npc)
                        combatAndTemplateCard(npc: npc)
                        WikiBidirectionalLinksPanel(
                            entityId: npc.id,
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
                ArcaneEmptyState(title: "人物档案已移除", message: "可通过底部撤销条一键还原。", dieKind: .d20)
                    .padding()
                Spacer()
            }
        }
        .navigationBarBackButtonHidden(true)
        .arcaneBackdrop(starSeed: 503, showStarMap: true)
    }

    private func heroHeaderCard(npc: NPC) -> some View {
        ArcaneCard(showContourBackdrop: true, contourSeed: 221, showCandleGlow: true) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 14) {
                    ProceduralHeraldryCanvas(config: npc.resolvedHeraldry, showMottoRibbon: true)
                        .frame(width: 76, height: 76)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(npc.name)
                            .font(ArcaneTypography.pageTitle)
                            .foregroundStyle(theme.primaryText)
                        if !npc.titleOrRole.isEmpty {
                            Text(npc.titleOrRole)
                                .font(ArcaneTypography.captionNote.weight(.semibold))
                                .foregroundStyle(theme.brassBrightHighlight)
                        }
                        HStack(spacing: 6) {
                            ArcaneChipTag(npc.speciesOrOrigin)
                            if !npc.wikiProfile.alignmentOrEthos.isEmpty {
                                ArcaneChipTag(npc.wikiProfile.alignmentOrEthos, tintColor: theme.astralIndigo)
                            }
                        }
                    }
                }

                // 所属派系与常驻地点快捷胶囊
                HStack(spacing: 8) {
                    if let faction = viewModel.faction {
                        Button {
                            container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: .faction, entityId: faction.id)
                        } label: {
                            ArcaneChipTag("派系：\(faction.name)", systemImage: "shield.fill", tintColor: Color(hex: WikiEntityKind.faction.accentHex))
                        }
                        .buttonStyle(.plain)
                    }
                    if let loc = viewModel.homeLocation {
                        Button {
                            container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: .location, entityId: loc.id)
                        } label: {
                            ArcaneChipTag("驻地：\(loc.name)", systemImage: "mappin.and.ellipse", tintColor: Color(hex: WikiEntityKind.location.accentHex))
                        }
                        .buttonStyle(.plain)
                    }
                }

                HStack(spacing: 8) {
                    ArcaneButton("插入团务议程", systemImage: "text.badge.plus", variant: .parchmentSecondary, compact: true) {
                        viewModel.insertToSessionAgenda()
                    }
                    .accessibilityIdentifier("wikiNPC.insertAgendaButton")

                    ArcaneButton("拉起遭遇战", systemImage: "bolt.shield.fill", variant: .brassPrimary, compact: true) {
                        viewModel.launchCombatEncounterWithNPC()
                    }
                    .accessibilityIdentifier("wikiNPC.launchCombatButton")
                }
            }
        }
    }

    private func statusAndDispositionCard(npc: NPC) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("存续状态与阵营态度") {
                    ArcaneChipTag(
                        npc.isRevealedToPlayers ? "玩家已见" : "仅 GM 暗藏",
                        systemImage: npc.isRevealedToPlayers ? "eye" : "eye.slash",
                        tintColor: npc.isRevealedToPlayers ? theme.emeraldSuccess : theme.waxSealCrimson
                    ) {
                        viewModel.togglePlayerReveal()
                    }
                }

                Text("生命状态")
                    .font(ArcaneTypography.microRune)
                    .foregroundStyle(theme.mutedText)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(EntityVitalStatus.allCases) { st in
                            ArcaneChipTag(st.displayName, isSelected: npc.vitalStatus == st) {
                                viewModel.updateVitalStatus(st)
                            }
                        }
                    }
                }

                Text("对小队态度")
                    .font(ArcaneTypography.microRune)
                    .foregroundStyle(theme.mutedText)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(NPCDisposition.allCases) { disp in
                            ArcaneChipTag(disp.displayName, isSelected: npc.disposition == disp) {
                                viewModel.updateDisposition(disp)
                            }
                        }
                    }
                }
            }
        }
    }

    private func dualTrackDescriptionCard(npc: NPC) -> some View {
        VStack(spacing: 12) {
            ArcaneCard(padding: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    ArcaneSectionHeader("玩家可见档案（公开轨道）", subtitle: "支持点击 [[双向链接]] 跳转")
                    if !npc.appearanceSummary.isEmpty {
                        Text("外貌神态：\(npc.appearanceSummary)")
                            .font(ArcaneTypography.bodyNarrative)
                            .foregroundStyle(theme.primaryText)
                    }
                    if !npc.voiceAndMannerisms.isEmpty {
                        Text("言谈举止：\(npc.voiceAndMannerisms)")
                            .font(ArcaneTypography.captionNote)
                            .foregroundStyle(theme.secondaryText)
                    }
                    ArcaneDivider()
                    WikiRichLinkedTextView(
                        text: npc.wikiProfile.playerVisibleDescription.isEmpty ? npc.publicGoals : npc.wikiProfile.playerVisibleDescription,
                        refs: viewModel.allRefs,
                        emptyPlaceholder: "暂无公开描述。",
                        onTapResolvedLink: { ref in
                            container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: ref.kind, entityId: ref.id)
                        },
                        onTapUnresolvedLink: { mention in
                            WikiEntryContextActionHelper.openCreateSheet(for: mention, campaignId: viewModel.campaignId, router: container.router)
                        }
                    )
                }
            }

            ArcaneCard(accentColor: theme.waxSealCrimson, padding: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    ArcaneSectionHeader("GM 私密备注与暗线议程") {
                        ArcaneButton(
                            viewModel.isSecretRevealed ? "加封" : "揭封",
                            systemImage: viewModel.isSecretRevealed ? "lock" : "lock.open",
                            variant: .crimsonDestructive,
                            compact: true
                        ) {
                            viewModel.toggleSecretSeal()
                        }
                    }
                    if viewModel.isSecretRevealed {
                        if !npc.secretAgenda.isEmpty {
                            WikiRichLinkedTextView(
                                text: npc.secretAgenda,
                                refs: viewModel.allRefs,
                                onTapResolvedLink: { ref in
                                    container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: ref.kind, entityId: ref.id)
                                }
                            )
                        }
                        if !npc.wikiProfile.gmPrivateNotes.isEmpty {
                            ArcaneDivider()
                            WikiRichLinkedTextView(
                                text: npc.wikiProfile.gmPrivateNotes,
                                refs: viewModel.allRefs,
                                onTapResolvedLink: { ref in
                                    container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: ref.kind, entityId: ref.id)
                                }
                            )
                        }
                        if npc.secretAgenda.isEmpty && npc.wikiProfile.gmPrivateNotes.isEmpty {
                            Text("未记录 GM 隐藏秘密。")
                                .font(ArcaneTypography.captionNote)
                                .foregroundStyle(theme.mutedText)
                        }
                    } else {
                        HStack(spacing: 12) {
                            WaxSealCanvas(sealColor: theme.waxSealCrimson, emblem: .waxSeal)
                                .frame(width: 38, height: 38)
                            Text("私密动机与暗线设定已加盖朱砂火漆印记，点击右上角「揭封」阅览。")
                                .font(ArcaneTypography.captionNote)
                                .foregroundStyle(theme.secondaryText)
                        }
                    }
                }
            }
        }
    }

    private func personalityAndMotivationCard(npc: NPC) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("性格、动机与公开诉求")
                detailBlock(title: "性格细节", body: npc.wikiProfile.personalityTraits)
                detailBlock(title: "核心动机", body: npc.wikiProfile.motivations)
                detailBlock(title: "公开目标", body: npc.publicGoals)
            }
        }
    }

    @ViewBuilder
    private func detailBlock(title: String, body: String) -> some View {
        if !body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(ArcaneTypography.microRune)
                    .foregroundStyle(theme.brassPrimary)
                WikiRichLinkedTextView(
                    text: body,
                    refs: viewModel.allRefs,
                    onTapResolvedLink: { ref in
                        container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: ref.kind, entityId: ref.id)
                    }
                )
            }
        }
    }

    private func relationshipsCard(npc: NPC) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("有向羁绊关系网", subtitle: "\(npc.wikiProfile.relationships.count) 条明确关系边") {
                    ArcaneButton("管理", systemImage: "point.3.connected.trianglepath.dotted", variant: .ghostOutline, compact: true) {
                        viewModel.openEdit()
                    }
                }

                if npc.wikiProfile.relationships.isEmpty {
                    Text("尚未登记点对点羁绊，可在「编辑」中添加师徒、仇敌、债务或暗线疑忌。")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.mutedText)
                } else {
                    ForEach(npc.wikiProfile.relationships) { edge in
                        Button {
                            container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: edge.targetKind, entityId: edge.targetEntityId)
                        } label: {
                            HStack(spacing: 10) {
                                ArcaneChipTag(edge.relationKind.displayName, tintColor: Color(hex: edge.relationKind.colorHex))
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(edge.targetDisplayName)
                                            .font(ArcaneTypography.captionNote.weight(.semibold))
                                            .foregroundStyle(theme.primaryText)
                                        if edge.isSecretToPlayers {
                                            Text("暗线")
                                                .font(ArcaneTypography.microRune)
                                                .foregroundStyle(theme.waxSealCrimson)
                                        }
                                    }
                                    if !edge.note.isEmpty {
                                        Text(edge.note)
                                            .font(.system(size: 11))
                                            .foregroundStyle(theme.secondaryText)
                                    }
                                }
                                Spacer()
                                Text("强度 \(edge.intensity)")
                                    .font(ArcaneTypography.numericSmall)
                                    .foregroundStyle(theme.brassPrimary)
                            }
                            .padding(10)
                            .background(theme.inputSlotBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func combatAndTemplateCard(npc: NPC) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("战斗数据与生物模板桥接") {
                    if viewModel.needsTemplateMigration {
                        ArcaneButton("补全迁移", variant: .brassPrimary, compact: true) {
                            viewModel.migrateCreatureTemplateFields()
                        }
                    }
                }

                HStack(spacing: 8) {
                    ArcaneStatBadge(title: "护甲 AC", scoreText: "\(npc.combatArmorClass)", evaluationText: "防线", isHighlighted: true)
                    ArcaneStatBadge(title: "生命值", scoreText: "\(npc.combatMaxHP)", evaluationText: "Max HP")
                    ArcaneStatBadge(title: "出战履历", scoreText: "\(viewModel.relatedEncounters.count)", evaluationText: "场遭遇")
                }

                if let tpl = viewModel.boundTemplate {
                    HStack(spacing: 8) {
                        ArcaneChipTag("模板：\(tpl.name) (\(tpl.formattedCR))", systemImage: "pawprint.fill", tintColor: theme.candleAccent)
                        ArcaneChipTag(tpl.legendaryTier.displayName)
                    }
                }

                if !npc.quickStatNotes.isEmpty {
                    Text(npc.quickStatNotes)
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.secondaryText)
                }

                if !viewModel.relatedEncounters.isEmpty {
                    ArcaneDivider()
                    ForEach(viewModel.relatedEncounters) { enc in
                        Button {
                            container.router.pushCombatFromCampaign(enc.id)
                        } label: {
                            ArcaneListRow(
                                emblem: .crossedBlades,
                                title: enc.title,
                                subtitle: "第 \(enc.currentRound) 轮 · \(CombatStateFactory.state(for: enc.phase).badgeTitle)"
                            ) {
                                Image(systemName: "chevron.right")
                                    .foregroundStyle(theme.brassPrimary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

// MARK: - 3. NPC 深度编辑器 Sheet

/// 【职责说明】：NPC 创建与深度编辑表单，支持 `[[` 链接语法、阵营/地点/羁绊选择及纹章配置。
/// 【设计模式】：MVVM Sheet View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WikiNPCEditorSheet: View {
    @Environment(\.arcaneTheme) private var theme
    private let container: AppContainer
    private let campaignId: UUID
    private let originalNPC: NPC?

    @State private var name: String
    @State private var titleOrRole: String
    @State private var speciesOrOrigin: String
    @State private var alignmentOrEthos: String
    @State private var disposition: NPCDisposition
    @State private var vitalStatus: EntityVitalStatus
    @State private var emblem: ArcaneEmblem
    @State private var factionId: UUID?
    @State private var homeLocationId: UUID?
    @State private var appearanceSummary: String
    @State private var voiceAndMannerisms: String
    @State private var personalityTraits: String
    @State private var motivations: String
    @State private var publicGoals: String
    @State private var playerVisibleDescription: String
    @State private var secretAgenda: String
    @State private var gmPrivateNotes: String
    @State private var combatAC: Int
    @State private var combatHP: Int
    @State private var quickStatNotes: String
    @State private var tagsInput: String
    @State private var isRevealedToPlayers: Bool
    @State private var relationships: [NPCRelationshipEdge]
    @State private var selectedTemplateId: String?

    @State private var newRelTargetId: UUID?
    @State private var newRelKind: EntityRelationKind = .ally
    @State private var newRelIntensity: Int = 3
    @State private var newRelNote: String = ""
    @State private var newRelSecret: Bool = false

    @State private var nameError: String? = nil

    private let availableFactions: [Faction]
    private let availableLocations: [Location]
    private let availableRefs: [WikiEntityRef]

    public init(container: AppContainer, campaignId: UUID, editing npc: NPC? = nil, prefillName: String? = nil) {
        self.container = container
        self.campaignId = campaignId
        self.originalNPC = npc

        let npcs = (try? container.npcRepository.fetchNPCs(campaignId: campaignId)) ?? []
        let locs = (try? container.locationRepository.fetchLocations(campaignId: campaignId)) ?? []
        let quests = (try? container.questRepository.fetchQuests(campaignId: campaignId)) ?? []
        let items = (try? container.itemRepository.fetchItems(campaignId: campaignId)) ?? []
        let facs = (try? container.factionRepository.fetchFactions(campaignId: campaignId)) ?? []

        self.availableFactions = facs
        self.availableLocations = locs
        self.availableRefs = WikiLinkParserAndIndexEngine.collectAllRefs(
            npcs: npcs,
            locations: locs,
            quests: quests,
            items: items,
            factions: facs
        )

        if let npc {
            _name = State(initialValue: npc.name)
            _titleOrRole = State(initialValue: npc.titleOrRole)
            _speciesOrOrigin = State(initialValue: npc.speciesOrOrigin)
            _alignmentOrEthos = State(initialValue: npc.wikiProfile.alignmentOrEthos)
            _disposition = State(initialValue: npc.disposition)
            _vitalStatus = State(initialValue: npc.vitalStatus)
            _emblem = State(initialValue: npc.emblem)
            _factionId = State(initialValue: npc.factionId)
            _homeLocationId = State(initialValue: npc.homeLocationId)
            _appearanceSummary = State(initialValue: npc.appearanceSummary)
            _voiceAndMannerisms = State(initialValue: npc.voiceAndMannerisms)
            _personalityTraits = State(initialValue: npc.wikiProfile.personalityTraits)
            _motivations = State(initialValue: npc.wikiProfile.motivations)
            _publicGoals = State(initialValue: npc.publicGoals)
            _playerVisibleDescription = State(initialValue: npc.wikiProfile.playerVisibleDescription)
            _secretAgenda = State(initialValue: npc.secretAgenda)
            _gmPrivateNotes = State(initialValue: npc.wikiProfile.gmPrivateNotes)
            _combatAC = State(initialValue: npc.combatArmorClass)
            _combatHP = State(initialValue: npc.combatMaxHP)
            _quickStatNotes = State(initialValue: npc.quickStatNotes)
            _tagsInput = State(initialValue: npc.tags.joined(separator: "，"))
            _isRevealedToPlayers = State(initialValue: npc.isRevealedToPlayers)
            _relationships = State(initialValue: npc.wikiProfile.relationships)
            _selectedTemplateId = State(initialValue: npc.resolvedTemplateId)
        } else {
            _name = State(initialValue: prefillName ?? "")
            _titleOrRole = State(initialValue: "")
            _speciesOrOrigin = State(initialValue: "凡人")
            _alignmentOrEthos = State(initialValue: "中立")
            _disposition = State(initialValue: .neutral)
            _vitalStatus = State(initialValue: .alive)
            _emblem = State(initialValue: .ravenQuill)
            _factionId = State(initialValue: nil)
            _homeLocationId = State(initialValue: nil)
            _appearanceSummary = State(initialValue: "")
            _voiceAndMannerisms = State(initialValue: "")
            _personalityTraits = State(initialValue: "")
            _motivations = State(initialValue: "")
            _publicGoals = State(initialValue: "")
            _playerVisibleDescription = State(initialValue: "")
            _secretAgenda = State(initialValue: "")
            _gmPrivateNotes = State(initialValue: "")
            _combatAC = State(initialValue: 12)
            _combatHP = State(initialValue: 20)
            _quickStatNotes = State(initialValue: "")
            _tagsInput = State(initialValue: "")
            _isRevealedToPlayers = State(initialValue: true)
            _relationships = State(initialValue: [])
            _selectedTemplateId = State(initialValue: nil)
        }
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(
                title: originalNPC == nil ? "建档新人物 NPC" : "修订人物志",
                subtitle: "NPC WIKI EDITOR"
            ) {
                HStack(spacing: 8) {
                    ArcaneButton("取消", variant: .ghostOutline, compact: true) {
                        container.router.dismissSheet()
                    }
                    ArcaneButton("保存", variant: .brassPrimary, compact: true) {
                        saveNPC()
                    }
                    .accessibilityIdentifier("wikiNPCEditor.topSaveButton")
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    ArcaneCard {
                        VStack(alignment: .leading, spacing: 12) {
                            ArcaneSectionHeader("基本身份与阵营归属")

                            ArcaneTextField(
                                label: "人物姓名（必填）",
                                placeholder: "例如：林默·守钟官",
                                text: $name,
                                systemImage: "person.fill",
                                errorMessage: nameError,
                                inputIdentifier: "wikiNPCEditor.nameField"
                            )

                            ArcaneTextField(label: "头衔或职业定位", placeholder: "例如：港务账房总管", text: $titleOrRole, systemImage: "scroll")
                            ArcaneTextField(label: "种族/出身", placeholder: "例如：雾港老居民", text: $speciesOrOrigin, systemImage: "figure.stand")
                            ArcaneTextField(label: "阵营倾向 / 信条", placeholder: "例如：守序中立", text: $alignmentOrEthos, systemImage: "scale.3d")

                            ArcaneToggleRow(title: "对玩家可见", subtitle: "关闭时仅 GM 视图可检索与阅览", systemImage: "eye", isOn: $isRevealedToPlayers)

                            Text("所属派系")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.mutedText)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ArcaneChipTag("无派系", isSelected: factionId == nil) { factionId = nil }
                                    ForEach(availableFactions) { f in
                                        ArcaneChipTag(f.name, isSelected: factionId == f.id) { factionId = f.id }
                                    }
                                }
                            }

                            Text("常驻地点")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.mutedText)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ArcaneChipTag("未定居", isSelected: homeLocationId == nil) { homeLocationId = nil }
                                    ForEach(availableLocations) { l in
                                        ArcaneChipTag(l.name, isSelected: homeLocationId == l.id) { homeLocationId = l.id }
                                    }
                                }
                            }

                            Text("代表纹章")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.mutedText)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(ArcaneEmblem.allCases) { item in
                                        Button {
                                            emblem = item
                                        } label: {
                                            ArcaneSigilCanvas(emblem: item, accentColor: emblem == item ? theme.brassBrightHighlight : theme.mutedText)
                                                .frame(width: 34, height: 34)
                                                .padding(4)
                                                .background(emblem == item ? theme.brassPrimary.opacity(0.22) : theme.inputSlotBackground)
                                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }

                    ArcaneCard {
                        VStack(alignment: .leading, spacing: 12) {
                            ArcaneSectionHeader("双轨描述与性格动机", subtitle: "支持输入 [[ 唤起条目引用")

                            WikiLinkTextEditor(
                                label: "玩家可见描述（支持 [[链接]]）",
                                placeholder: "描摹外貌、公开身份与关联人物或地点...",
                                text: $playerVisibleDescription,
                                availableRefs: availableRefs,
                                minHeight: 90,
                                inputIdentifier: "wikiNPCEditor.publicDescField"
                            )

                            ArcaneTextField(label: "外貌特征", placeholder: "衣着、疤痕、佩饰...", text: $appearanceSummary)
                            ArcaneTextField(label: "口癖与举止", placeholder: "语速、习惯动作...", text: $voiceAndMannerisms)
                            ArcaneTextField(label: "性格特点", placeholder: "固执/审慎/圆滑...", text: $personalityTraits)
                            ArcaneTextField(label: "核心动机", placeholder: "驱动该人物行动的深层欲望...", text: $motivations)
                            ArcaneTextField(label: "公开诉求", placeholder: "对外宣称的目标...", text: $publicGoals)

                            WikiLinkTextEditor(
                                label: "GM 私密备注 / 暗线议程",
                                placeholder: "仅主持人可见的秘密、弱点与反转安排...",
                                text: $gmPrivateNotes,
                                availableRefs: availableRefs,
                                minHeight: 84,
                                inputIdentifier: "wikiNPCEditor.gmNotesField"
                            )
                            ArcaneTextField(label: "隐藏议程摘要", placeholder: "简明密谋概述...", text: $secretAgenda)
                        }
                    }

                    ArcaneCard {
                        VStack(alignment: .leading, spacing: 12) {
                            ArcaneSectionHeader("有向羁绊关系管理", subtitle: "同步呈现于星图关系网")

                            if !relationships.isEmpty {
                                ForEach(relationships) { edge in
                                    HStack {
                                        ArcaneChipTag(edge.relationKind.displayName, tintColor: Color(hex: edge.relationKind.colorHex))
                                        Text(edge.targetDisplayName)
                                            .font(ArcaneTypography.captionNote.weight(.semibold))
                                            .foregroundStyle(theme.primaryText)
                                        Spacer()
                                        Button {
                                            relationships.removeAll { $0.id == edge.id }
                                        } label: {
                                            Image(systemName: "xmark.circle.fill")
                                                .foregroundStyle(theme.waxSealCrimson)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                    .padding(8)
                                    .background(theme.inputSlotBackground)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                            }

                            let candidateTargets = availableRefs.filter { $0.id != originalNPC?.id }
                            if !candidateTargets.isEmpty {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 6) {
                                        ForEach(candidateTargets.prefix(12)) { ref in
                                            ArcaneChipTag("\(ref.kind.shortLabel)·\(ref.title)", isSelected: newRelTargetId == ref.id) {
                                                newRelTargetId = ref.id
                                            }
                                        }
                                    }
                                }
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 6) {
                                        ForEach(EntityRelationKind.allCases) { rk in
                                            ArcaneChipTag(rk.displayName, isSelected: newRelKind == rk) {
                                                newRelKind = rk
                                            }
                                        }
                                    }
                                }
                                ArcaneTextField(label: "关系备注", placeholder: "恩怨细节...", text: $newRelNote)
                                HStack {
                                    ArcaneStepper(title: "强度", value: $newRelIntensity, range: 1...5)
                                    ArcaneButton("添加连线", systemImage: "plus", variant: .parchmentSecondary, compact: true) {
                                        addRelationshipEdge(candidates: candidateTargets)
                                    }
                                }
                            }
                        }
                    }

                    ArcaneCard {
                        VStack(alignment: .leading, spacing: 12) {
                            ArcaneSectionHeader("快速战斗属性与标签")
                            HStack(spacing: 12) {
                                ArcaneStepper(title: "防线 AC", value: $combatAC, range: 5...30)
                                ArcaneStepper(title: "最大 HP", value: $combatHP, range: 1...500, step: 2)
                            }
                            ArcaneTextField(label: "战斗速记", placeholder: "常用招式、抗性或随从...", text: $quickStatNotes)
                            ArcaneTextField(label: "标签（逗号分隔）", placeholder: "工匠，证人，关键线索", text: $tagsInput)
                        }
                    }

                    ArcaneButton(
                        originalNPC == nil ? "保存 NPC 档案" : "保存修订",
                        systemImage: "checkmark.seal.fill",
                        variant: .brassPrimary,
                        fullWidth: true
                    ) {
                        saveNPC()
                    }
                    .accessibilityIdentifier("wikiNPCEditor.saveButton")
                }
                .padding(ArcaneMetrics.spacingM)
                .padding(.bottom, 40)
            }
        }
        .arcaneBackdrop(starSeed: 509, showStarMap: false)
    }

    private func addRelationshipEdge(candidates: [WikiEntityRef]) {
        guard let targetId = newRelTargetId,
              let target = candidates.first(where: { $0.id == targetId }) else {
            container.router.showToast("请先点选一个目标条目", tone: .arcaneBrass)
            return
        }
        let edge = NPCRelationshipEdge(
            targetEntityId: target.id,
            targetKind: target.kind,
            targetDisplayName: target.title,
            relationKind: newRelKind,
            intensity: newRelIntensity,
            note: newRelNote.trimmingCharacters(in: .whitespacesAndNewlines),
            isSecretToPlayers: newRelSecret
        )
        relationships.append(edge)
        newRelNote = ""
    }

    private func saveNPC() {
        nameError = nil
        let parsedTags = tagsInput
            .split { $0 == "," || $0 == "，" || $0 == "、" }
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let now = Date()
        var profile = originalNPC?.wikiProfile ?? NPCWikiProfile()
        profile.personalityTraits = personalityTraits.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.motivations = motivations.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.alignmentOrEthos = alignmentOrEthos.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.playerVisibleDescription = playerVisibleDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.gmPrivateNotes = gmPrivateNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.relationships = relationships
        profile.creatureTemplateId = selectedTemplateId

        let draft = NPC(
            id: originalNPC?.id ?? UUID(),
            campaignId: campaignId,
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            titleOrRole: titleOrRole.trimmingCharacters(in: .whitespacesAndNewlines),
            speciesOrOrigin: speciesOrOrigin.trimmingCharacters(in: .whitespacesAndNewlines),
            factionId: factionId,
            homeLocationId: homeLocationId,
            disposition: disposition,
            vitalStatus: vitalStatus,
            appearanceSummary: appearanceSummary.trimmingCharacters(in: .whitespacesAndNewlines),
            voiceAndMannerisms: voiceAndMannerisms.trimmingCharacters(in: .whitespacesAndNewlines),
            publicGoals: publicGoals.trimmingCharacters(in: .whitespacesAndNewlines),
            secretAgenda: secretAgenda.trimmingCharacters(in: .whitespacesAndNewlines),
            combatArmorClass: combatAC,
            combatMaxHP: combatHP,
            quickStatNotes: quickStatNotes.trimmingCharacters(in: .whitespacesAndNewlines),
            tags: parsedTags,
            emblem: emblem,
            isRevealedToPlayers: isRevealedToPlayers,
            isSample: originalNPC?.isSample ?? false,
            wikiProfile: profile,
            createdAt: originalNPC?.createdAt ?? now,
            updatedAt: now
        )

        do {
            try DomainValidator.validate(draft)
            try container.commandHistory.perform(
                SaveNPCCommand(previous: originalNPC, updated: draft, repository: container.npcRepository, eventBus: container.eventBus)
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
