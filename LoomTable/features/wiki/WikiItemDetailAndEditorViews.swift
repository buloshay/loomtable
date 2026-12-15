//
//  WikiItemDetailAndEditorViews.swift
//  LoomTable
//
//  【职责说明】：实现物品/神器/战利品台账深度详情页（稀有度、同调开关、充能增减、估值重量、流转交接弹窗同步角色卡行囊、完整流转历史时间线）及编辑器。
//  【设计模式】：MVVM View + ViewModel + 命令调度。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import Observation
import SwiftUI

// MARK: - 1. 物品详情 ViewModel

/// 【职责说明】：驱动物品/遗物详情页的同调、充能调节、流转交接及角色行囊同步。
/// 【设计模式】：MVVM ViewModel。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
@Observable
public final class WikiItemDetailViewModel {
    public let campaignId: UUID
    public let itemId: UUID
    private let container: AppContainer
    private var eventToken: EventSubscriptionToken?

    public private(set) var item: Item?
    public private(set) var campaignCharacters: [Character] = []
    public private(set) var campaignNPCs: [NPC] = []
    public private(set) var campaignLocations: [Location] = []
    public private(set) var campaignFactions: [Faction] = []
    public private(set) var allRefs: [WikiEntityRef] = []
    public private(set) var linkIndex: WikiBidirectionalLinkIndex
    public var isHiddenRevealed: Bool = false

    public init(campaignId: UUID, itemId: UUID, container: AppContainer) {
        self.campaignId = campaignId
        self.itemId = itemId
        self.container = container
        self.linkIndex = WikiBidirectionalLinkIndex(campaignId: campaignId)
        reload()
        if let item {
            WikiEntryContextActionHelper.recordVisit(
                container: container,
                campaignId: campaignId,
                kind: .item,
                entityId: item.id,
                title: item.name,
                subtitle: item.rarity.displayName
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
            let chars = try container.characterRepository.fetchCharacters(campaignId: campaignId)

            self.item = items.first(where: { $0.id == itemId })
            self.campaignCharacters = chars
            self.campaignNPCs = npcs
            self.campaignLocations = locs
            self.campaignFactions = factions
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
            container.router.showToast("读取物品档案失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func toggleAttuned() {
        guard let before = item, before.requiresAttunement else { return }
        var after = before
        after.isAttuned.toggle()
        after.updatedAt = Date()
        performSave(before: before, after: after, title: after.isAttuned ? "已同调「\(after.name)」" : "解除同调「\(after.name)」")
    }

    public func toggleIdentified() {
        guard let before = item else { return }
        var after = before
        after.isIdentified.toggle()
        after.updatedAt = Date()
        performSave(before: before, after: after, title: after.isIdentified ? "鉴定「\(after.name)」完成" : "标记「\(after.name)」待鉴定")
    }

    public func adjustCharges(by delta: Int) {
        guard let before = item, before.chargesMax > 0 else { return }
        var after = before
        after.chargesCurrent = max(0, min(after.chargesMax, before.chargesCurrent + delta))
        guard after.chargesCurrent != before.chargesCurrent else { return }
        after.updatedAt = Date()
        performSave(before: before, after: after, title: "「\(after.name)」充能 \(after.chargesCurrent)/\(after.chargesMax)")
    }

    public func performTransfer(
        toKind: ItemCustodyHolderKind,
        targetId: UUID?,
        targetName: String,
        reason: String,
        syncToCharacterInventory: Bool
    ) {
        guard let before = item else { return }
        let after = WikiCrossModuleBridgeService.transferItem(
            before,
            toKind: toKind,
            toEntityId: targetId,
            toHolderName: targetName,
            reason: reason
        )

        var prevChar: Character? = nil
        var nextChar: Character? = nil
        if syncToCharacterInventory, toKind == .playerCharacter, let charId = targetId,
           let existingChar = campaignCharacters.first(where: { $0.id == charId }) {
            prevChar = existingChar
            var updatedChar = existingChar
            if !updatedChar.equipmentItems.contains(where: { $0.name == after.name }) {
                updatedChar.equipmentItems.append(WikiCrossModuleBridgeService.makeCharacterEquipment(from: after))
                updatedChar.updatedAt = Date()
            }
            nextChar = updatedChar
        }

        let cmd = TransferItemCustodyCommand(
            previousItem: before,
            updatedItem: after,
            previousCharacter: prevChar,
            updatedCharacter: nextChar,
            itemRepository: container.itemRepository,
            characterRepository: container.characterRepository,
            eventBus: container.eventBus
        )
        do {
            try container.commandHistory.perform(cmd)
            container.router.showToast("已记录「\(after.name)」流转至「\(targetName)」", tone: .emeraldSuccess)
        } catch {
            container.router.showToast("流转失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func insertToSessionAgenda() {
        guard let item, let ref = linkIndex.refsById[item.id] else { return }
        WikiEntryContextActionHelper.insertEntryToSessionAgenda(
            container: container,
            campaignId: campaignId,
            ref: ref,
            linkedLocationId: item.storedLocationId,
            note: item.mechanicsSummary
        )
    }

    public func openExportSheet() {
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        container.router.presentSheet(.wikiParchmentExport(.singleEntry(campaignId: campaignId, kind: .item, entityId: itemId)))
    }

    public func openEdit() {
        guard let item else { return }
        container.sensoryDispatcher.dispatch(.brassLatch)
        container.router.presentSheet(.editWikiItem(item))
    }

    public func requestDelete(onDeleted: @escaping @MainActor () -> Void) {
        guard let item else { return }
        container.sensoryDispatcher.dispatch(.waxSealStamp)
        container.router.presentConfirm(
            ConfirmDialogPayload(
                title: "移除物品「\(item.name)」？",
                message: "删除后可通过底部撤销条还原全部流转记录。",
                confirmTitle: "确认删除",
                cancelTitle: "保留",
                isDestructive: true
            ) { [weak self] in
                guard let self else { return }
                self.container.router.dismissConfirm()
                do {
                    try self.container.commandHistory.perform(
                        DeleteItemCommand(item: item, repository: self.container.itemRepository, eventBus: self.container.eventBus)
                    )
                    onDeleted()
                } catch {
                    self.container.router.showToast("删除失败：\(error.localizedDescription)", tone: .crimsonAlert)
                }
            }
        )
    }

    private func performSave(before: Item, after: Item, title: String) {
        do {
            try container.commandHistory.perform(
                SaveItemCommand(previous: before, updated: after, repository: container.itemRepository, eventBus: container.eventBus, customTitle: title)
            )
        } catch {
            container.router.showToast("保存失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }
}

// MARK: - 2. 物品深度详情视图

/// 【职责说明】：物品/遗物台账深度详情页。
/// 【设计模式】：MVVM View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WikiItemDetailView: View {
    @Environment(\.arcaneTheme) private var theme
    @State private var viewModel: WikiItemDetailViewModel
    @State private var showTransferSheet: Bool = false
    private let container: AppContainer

    public init(campaignId: UUID, itemId: UUID, container: AppContainer) {
        self.container = container
        self._viewModel = State(initialValue: WikiItemDetailViewModel(campaignId: campaignId, itemId: itemId, container: container))
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(
                title: viewModel.item?.name ?? "遗物台账",
                subtitle: viewModel.item?.rarity.displayName ?? "ITEM LEDGER",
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

            if let item = viewModel.item {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: ArcaneMetrics.spacingM) {
                        headerCard(item: item)
                        attunementAndChargesCard(item: item)
                        mechanicsAndLoreCard(item: item)
                        custodyHistoryCard(item: item)
                        WikiBidirectionalLinksPanel(
                            entityId: item.id,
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
                ArcaneEmptyState(title: "物品档案已移除", message: "可通过底部撤销条还原。", dieKind: .d8)
                    .padding()
                Spacer()
            }
        }
        .navigationBarBackButtonHidden(true)
        .arcaneBackdrop(starSeed: 617, showStarMap: true)
        .sheet(isPresented: $showTransferSheet) {
            if let item = viewModel.item {
                ItemCustodyTransferSheet(
                    item: item,
                    characters: viewModel.campaignCharacters,
                    npcs: viewModel.campaignNPCs,
                    locations: viewModel.campaignLocations,
                    factions: viewModel.campaignFactions
                ) { kind, targetId, targetName, reason, syncEquip in
                    viewModel.performTransfer(
                        toKind: kind,
                        targetId: targetId,
                        targetName: targetName,
                        reason: reason,
                        syncToCharacterInventory: syncEquip
                    )
                    showTransferSheet = false
                }
                .environment(\.arcaneTheme, theme)
            }
        }
    }

    private func headerCard(item: Item) -> some View {
        ArcaneCard(accentColor: Color(hex: WikiEntityKind.item.accentHex), showContourBackdrop: true, contourSeed: 707, showCandleGlow: true) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    ArcaneSigilCanvas(emblem: .arcaneKey, accentColor: Color(hex: WikiEntityKind.item.accentHex))
                        .frame(width: 52, height: 52)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.name)
                            .font(ArcaneTypography.pageTitle)
                            .foregroundStyle(theme.primaryText)
                        HStack(spacing: 6) {
                            ArcaneChipTag(item.rarity.displayName, tintColor: Color(hex: WikiEntityKind.item.accentHex))
                            ArcaneChipTag(item.category.displayName)
                            ArcaneChipTag(item.isIdentified ? "已鉴定" : "待鉴定", tintColor: item.isIdentified ? theme.emeraldSuccess : theme.candleAccent) {
                                viewModel.toggleIdentified()
                            }
                        }
                    }
                }

                HStack(spacing: 8) {
                    ArcaneStatBadge(
                        title: "估值",
                        scoreText: item.wikiProfile.estimatedValueGold > 0 ? "\(Int(item.wikiProfile.estimatedValueGold))" : "—",
                        evaluationText: item.valueDescription.isEmpty ? item.wikiProfile.currencyUnit : item.valueDescription,
                        isHighlighted: true
                    )
                    ArcaneStatBadge(title: "数量", scoreText: "×\(item.quantity)", evaluationText: String(format: "%.1f 磅", item.weightUnit))
                    ArcaneStatBadge(
                        title: "所在/持有",
                        scoreText: item.wikiProfile.holderKind.displayName,
                        evaluationText: item.wikiProfile.holderLabel.isEmpty ? "未登记" : item.wikiProfile.holderLabel
                    )
                }

                HStack(spacing: 8) {
                    ArcaneButton("流转交接", systemImage: "arrow.left.arrow.right", variant: .brassPrimary, compact: true) {
                        showTransferSheet = true
                    }
                    .accessibilityIdentifier("wikiItem.transferButton")

                    ArcaneButton("嵌入议程", systemImage: "text.badge.plus", variant: .parchmentSecondary, compact: true) {
                        viewModel.insertToSessionAgenda()
                    }
                }
            }
        }
    }

    private func attunementAndChargesCard(item: Item) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("同调契约与奥术充能")
                HStack(spacing: 10) {
                    ArcaneChipTag(
                        item.requiresAttunement ? (item.isAttuned ? "已同调绑定" : "需同调（未绑定）") : "无需同调",
                        systemImage: "sparkles",
                        tintColor: item.isAttuned ? theme.emeraldSuccess : theme.brassPrimary
                    ) {
                        if item.requiresAttunement {
                            viewModel.toggleAttuned()
                        }
                    }
                    Spacer()
                    if item.chargesMax > 0 {
                        HStack(spacing: 6) {
                            ArcaneButton("-1", variant: .ghostOutline, compact: true) {
                                viewModel.adjustCharges(by: -1)
                            }
                            Text("\(item.chargesCurrent) / \(item.chargesMax)")
                                .font(ArcaneTypography.numericMedium)
                                .foregroundStyle(theme.brassBrightHighlight)
                            ArcaneButton("+1", variant: .parchmentSecondary, compact: true) {
                                viewModel.adjustCharges(by: 1)
                            }
                        }
                    }
                }
            }
        }
    }

    private func mechanicsAndLoreCard(item: Item) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("规则功效、背景传说与隐藏属性") {
                    ArcaneButton(viewModel.isHiddenRevealed ? "加封" : "揭封", variant: .crimsonDestructive, compact: true) {
                        container.sensoryDispatcher.dispatch(.waxSealStamp)
                        viewModel.isHiddenRevealed.toggle()
                    }
                }

                if !item.mechanicsSummary.isEmpty {
                    Text("规则功效")
                        .font(ArcaneTypography.microRune)
                        .foregroundStyle(theme.brassPrimary)
                    WikiRichLinkedTextView(
                        text: item.mechanicsSummary,
                        refs: viewModel.allRefs,
                        onTapResolvedLink: { ref in
                            container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: ref.kind, entityId: ref.id)
                        }
                    )
                }

                if !item.loreDescription.isEmpty {
                    ArcaneDivider()
                    Text("器物传说")
                        .font(ArcaneTypography.microRune)
                        .foregroundStyle(theme.brassPrimary)
                    WikiRichLinkedTextView(
                        text: item.loreDescription,
                        refs: viewModel.allRefs,
                        onTapResolvedLink: { ref in
                            container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: ref.kind, entityId: ref.id)
                        }
                    )
                }

                if viewModel.isHiddenRevealed && !item.gmHiddenProperties.isEmpty {
                    ArcaneDivider()
                    Text("GM 隐藏词条 / 诅咒")
                        .font(ArcaneTypography.microRune)
                        .foregroundStyle(theme.waxSealCrimson)
                    Text(item.gmHiddenProperties)
                        .font(ArcaneTypography.bodyNarrative)
                        .foregroundStyle(theme.waxSealCrimson)
                }
            }
        }
    }

    private func custodyHistoryCard(item: Item) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("物品流转历史台账", subtitle: "共 \(item.wikiProfile.custodyHistory.count) 次经手记录")
                if item.wikiProfile.custodyHistory.isEmpty {
                    Text("尚无经手流转记录，点击上方「流转交接」可记入谁交予谁。")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.mutedText)
                } else {
                    ForEach(item.wikiProfile.custodyHistory.reversed()) { rec in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text("\(rec.fromHolderName) → \(rec.toHolderName)")
                                    .font(ArcaneTypography.captionNote.weight(.semibold))
                                    .foregroundStyle(theme.primaryText)
                                Spacer()
                                ArcaneChipTag(rec.toHolderKind.displayName)
                            }
                            if !rec.reason.isEmpty {
                                Text(rec.reason)
                                    .font(.system(size: 12))
                                    .foregroundStyle(theme.secondaryText)
                            }
                            if !rec.inGameDateLabel.isEmpty {
                                Text(rec.inGameDateLabel)
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(theme.mutedText)
                            }
                        }
                        .padding(10)
                        .background(theme.inputSlotBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }
            }
        }
    }
}

// MARK: - 3. 物品流转交接 Sheet

/// 【职责说明】：执行物品在 PC、NPC、地点藏点与派系金库之间的交接并可选同步到角色行囊。
/// 【设计模式】：模态命令构建表单。
/// 【设计原则】：遵循单一职责原则 (SRP)。
private struct ItemCustodyTransferSheet: View {
    @Environment(\.arcaneTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    let item: Item
    let characters: [Character]
    let npcs: [NPC]
    let locations: [Location]
    let factions: [Faction]
    let onConfirm: (ItemCustodyHolderKind, UUID?, String, String, Bool) -> Void

    @State private var holderKind: ItemCustodyHolderKind = .playerCharacter
    @State private var selectedEntityId: UUID? = nil
    @State private var customHolderName: String = ""
    @State private var reason: String = ""
    @State private var syncToCharacterInventory: Bool = true

    var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(title: "物品流转交接", subtitle: item.name) {
                ArcaneButton("取消", variant: .ghostOutline, compact: true) { dismiss() }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    ArcaneCard {
                        VStack(alignment: .leading, spacing: 12) {
                            ArcaneSectionHeader("选择接收方类别")
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(ItemCustodyHolderKind.allCases) { kind in
                                        ArcaneChipTag(kind.displayName, isSelected: holderKind == kind) {
                                            holderKind = kind
                                            selectedEntityId = nil
                                        }
                                    }
                                }
                            }

                            candidatePickerSection

                            if holderKind == .unclaimedOrLost || selectedEntityId == nil {
                                ArcaneTextField(label: "接收方或存放位置名称", placeholder: "例如：码头黑市仓库 / 未知买主", text: $customHolderName)
                            }

                            if holderKind == .playerCharacter && selectedEntityId != nil {
                                ArcaneToggleRow(
                                    title: "同步加入角色卡行囊",
                                    subtitle: "将该物品一并写入对应角色卡的装备清单",
                                    systemImage: "backpack.fill",
                                    isOn: $syncToCharacterInventory
                                )
                            }

                            ArcaneTextField(label: "交接缘由", placeholder: "战利品分配、交易购买、寄存托管...", text: $reason)
                        }
                    }

                    ArcaneButton("确认流转并入账", systemImage: "checkmark.seal.fill", variant: .brassPrimary, fullWidth: true) {
                        let resolvedName = resolveTargetName()
                        guard !resolvedName.isEmpty else { return }
                        onConfirm(holderKind, selectedEntityId, resolvedName, reason, syncToCharacterInventory)
                    }
                }
                .padding(ArcaneMetrics.spacingM)
            }
        }
        .arcaneBackdrop(starSeed: 631, showStarMap: false)
    }

    @ViewBuilder
    private var candidatePickerSection: some View {
        switch holderKind {
        case .playerCharacter:
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(characters) { c in
                        ArcaneChipTag(c.name, isSelected: selectedEntityId == c.id) {
                            selectedEntityId = c.id
                            customHolderName = c.name
                        }
                    }
                }
            }
        case .npc:
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(npcs) { n in
                        ArcaneChipTag(n.name, isSelected: selectedEntityId == n.id) {
                            selectedEntityId = n.id
                            customHolderName = n.name
                        }
                    }
                }
            }
        case .locationStash:
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(locations) { l in
                        ArcaneChipTag(l.name, isSelected: selectedEntityId == l.id) {
                            selectedEntityId = l.id
                            customHolderName = l.name
                        }
                    }
                }
            }
        case .factionVault:
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(factions) { f in
                        ArcaneChipTag(f.name, isSelected: selectedEntityId == f.id) {
                            selectedEntityId = f.id
                            customHolderName = f.name
                        }
                    }
                }
            }
        case .unclaimedOrLost:
            EmptyView()
        }
    }

    private func resolveTargetName() -> String {
        let trimmed = customHolderName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        return holderKind.displayName
    }
}

// MARK: - 4. 物品编辑器 Sheet

/// 【职责说明】：物品与战利品创建及编辑表单。
/// 【设计模式】：MVVM Sheet View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WikiItemEditorSheet: View {
    @Environment(\.arcaneTheme) private var theme
    private let container: AppContainer
    private let campaignId: UUID
    private let originalItem: Item?

    @State private var name: String
    @State private var category: ItemCategory
    @State private var rarity: ItemRarity
    @State private var quantity: Int
    @State private var weightUnitText: String
    @State private var estimatedGoldText: String
    @State private var currencyUnit: String
    @State private var valueDescription: String
    @State private var requiresAttunement: Bool
    @State private var chargesMax: Int
    @State private var chargesCurrent: Int
    @State private var isIdentified: Bool
    @State private var holderLabel: String
    @State private var mechanicsSummary: String
    @State private var loreDescription: String
    @State private var gmHiddenProperties: String
    @State private var tagsInput: String
    @State private var nameError: String? = nil

    private let availableRefs: [WikiEntityRef]

    public init(container: AppContainer, campaignId: UUID, editing item: Item? = nil, prefillName: String? = nil) {
        self.container = container
        self.campaignId = campaignId
        self.originalItem = item

        let npcs = (try? container.npcRepository.fetchNPCs(campaignId: campaignId)) ?? []
        let locs = (try? container.locationRepository.fetchLocations(campaignId: campaignId)) ?? []
        let quests = (try? container.questRepository.fetchQuests(campaignId: campaignId)) ?? []
        let items = (try? container.itemRepository.fetchItems(campaignId: campaignId)) ?? []
        let facs = (try? container.factionRepository.fetchFactions(campaignId: campaignId)) ?? []
        self.availableRefs = WikiLinkParserAndIndexEngine.collectAllRefs(npcs: npcs, locations: locs, quests: quests, items: items, factions: facs)

        if let item {
            _name = State(initialValue: item.name)
            _category = State(initialValue: item.category)
            _rarity = State(initialValue: item.rarity)
            _quantity = State(initialValue: item.quantity)
            _weightUnitText = State(initialValue: String(format: "%.1f", item.weightUnit))
            _estimatedGoldText = State(initialValue: item.wikiProfile.estimatedValueGold > 0 ? String(Int(item.wikiProfile.estimatedValueGold)) : "")
            _currencyUnit = State(initialValue: item.wikiProfile.currencyUnit)
            _valueDescription = State(initialValue: item.valueDescription)
            _requiresAttunement = State(initialValue: item.requiresAttunement)
            _chargesMax = State(initialValue: item.chargesMax)
            _chargesCurrent = State(initialValue: item.chargesCurrent)
            _isIdentified = State(initialValue: item.isIdentified)
            _holderLabel = State(initialValue: item.wikiProfile.holderLabel)
            _mechanicsSummary = State(initialValue: item.mechanicsSummary)
            _loreDescription = State(initialValue: item.loreDescription)
            _gmHiddenProperties = State(initialValue: item.gmHiddenProperties)
            _tagsInput = State(initialValue: item.tags.joined(separator: "，"))
        } else {
            _name = State(initialValue: prefillName ?? "")
            _category = State(initialValue: .arcaneRelic)
            _rarity = State(initialValue: .uncommon)
            _quantity = State(initialValue: 1)
            _weightUnitText = State(initialValue: "1.0")
            _estimatedGoldText = State(initialValue: "100")
            _currencyUnit = State(initialValue: "银索尔")
            _valueDescription = State(initialValue: "")
            _requiresAttunement = State(initialValue: false)
            _chargesMax = State(initialValue: 0)
            _chargesCurrent = State(initialValue: 0)
            _isIdentified = State(initialValue: true)
            _holderLabel = State(initialValue: "小队行囊")
            _mechanicsSummary = State(initialValue: "")
            _loreDescription = State(initialValue: "")
            _gmHiddenProperties = State(initialValue: "")
            _tagsInput = State(initialValue: "")
        }
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(title: originalItem == nil ? "入库新物品" : "修订物品台账", subtitle: "ITEM WIKI EDITOR") {
                ArcaneButton("取消", variant: .ghostOutline, compact: true) {
                    container.router.dismissSheet()
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    ArcaneCard {
                        VStack(alignment: .leading, spacing: 12) {
                            ArcaneSectionHeader("物品规格与台账")
                            ArcaneTextField(label: "物品名称（必填）", placeholder: "例如：黄铜潮汐六分仪", text: $name, systemImage: "key.fill", errorMessage: nameError, inputIdentifier: "wikiItemEditor.nameField")

                            Text("物品类别")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.mutedText)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(ItemCategory.allCases) { cat in
                                        ArcaneChipTag(cat.displayName, isSelected: category == cat) { category = cat }
                                    }
                                }
                            }

                            Text("稀有度")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.mutedText)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(ItemRarity.allCases) { r in
                                        ArcaneChipTag(r.displayName, isSelected: rarity == r) { rarity = r }
                                    }
                                }
                            }

                            HStack(spacing: 10) {
                                ArcaneTextField(label: "数值估值", placeholder: "280", text: $estimatedGoldText)
                                ArcaneTextField(label: "货币单位", placeholder: "银索尔", text: $currencyUnit)
                            }
                            ArcaneTextField(label: "价值补充说明", placeholder: "约 280 银索尔", text: $valueDescription)
                            ArcaneTextField(label: "当前持有人/位置", placeholder: "例如：沈砚舟", text: $holderLabel)
                            ArcaneStepper(title: "数量", value: $quantity, range: 1...999)
                            ArcaneTextField(label: "单件重量", placeholder: "1.0", text: $weightUnitText)
                            ArcaneToggleRow(title: "需同调 (Attunement)", systemImage: "sparkles", isOn: $requiresAttunement)
                            ArcaneToggleRow(title: "已完成鉴定", systemImage: "eye", isOn: $isIdentified)
                            ArcaneStepper(title: "最大充能上限", value: $chargesMax, range: 0...20)
                            if chargesMax > 0 {
                                ArcaneStepper(title: "当前充能", value: $chargesCurrent, range: 0...chargesMax)
                            }
                        }
                    }

                    ArcaneCard {
                        VStack(alignment: .leading, spacing: 12) {
                            ArcaneSectionHeader("规则功效、传说与秘密")
                            WikiLinkTextEditor(label: "规则功效（支持 [[链接]]）", placeholder: "效果、触发条件与骰式...", text: $mechanicsSummary, availableRefs: availableRefs, minHeight: 80)
                            WikiLinkTextEditor(label: "背景传说（支持 [[链接]]）", placeholder: "来源、铭文与历史归属...", text: $loreDescription, availableRefs: availableRefs, minHeight: 80)
                            ArcaneTextField(label: "GM 隐藏属性 / 诅咒", placeholder: "未鉴定真名、隐藏副作用...", text: $gmHiddenProperties)
                            ArcaneTextField(label: "标签（逗号分隔）", placeholder: "圣物，探知", text: $tagsInput)
                        }
                    }

                    ArcaneButton(originalItem == nil ? "入库物品" : "保存修订", systemImage: "checkmark.seal.fill", variant: .brassPrimary, fullWidth: true) {
                        saveItem()
                    }
                    .accessibilityIdentifier("wikiItemEditor.saveButton")
                }
                .padding(ArcaneMetrics.spacingM)
                .padding(.bottom, 40)
            }
        }
        .arcaneBackdrop(starSeed: 641, showStarMap: false)
    }

    private func saveItem() {
        nameError = nil
        let parsedTags = tagsInput
            .split { $0 == "," || $0 == "，" || $0 == "、" }
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let now = Date()
        let estGold = Double(estimatedGoldText.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
        let weight = Double(weightUnitText.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 1.0

        var profile = originalItem?.wikiProfile ?? ItemWikiProfile()
        profile.estimatedValueGold = estGold
        profile.currencyUnit = currencyUnit.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "银索尔" : currencyUnit
        profile.holderLabel = holderLabel.trimmingCharacters(in: .whitespacesAndNewlines)

        let draft = Item(
            id: originalItem?.id ?? UUID(),
            campaignId: campaignId,
            ownerCharacterId: originalItem?.ownerCharacterId,
            ownerNPCId: originalItem?.ownerNPCId,
            storedLocationId: originalItem?.storedLocationId,
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            category: category,
            rarity: rarity,
            quantity: quantity,
            weightUnit: weight,
            valueDescription: valueDescription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? (estGold > 0 ? "\(Int(estGold)) \(profile.currencyUnit)" : "")
                : valueDescription.trimmingCharacters(in: .whitespacesAndNewlines),
            requiresAttunement: requiresAttunement,
            isAttuned: originalItem?.isAttuned ?? false,
            chargesCurrent: min(chargesCurrent, chargesMax),
            chargesMax: chargesMax,
            mechanicsSummary: mechanicsSummary.trimmingCharacters(in: .whitespacesAndNewlines),
            loreDescription: loreDescription.trimmingCharacters(in: .whitespacesAndNewlines),
            gmHiddenProperties: gmHiddenProperties.trimmingCharacters(in: .whitespacesAndNewlines),
            isIdentified: isIdentified,
            tags: parsedTags,
            isSample: originalItem?.isSample ?? false,
            wikiProfile: profile,
            createdAt: originalItem?.createdAt ?? now,
            updatedAt: now
        )

        do {
            try DomainValidator.validate(draft)
            try container.commandHistory.perform(
                SaveItemCommand(previous: originalItem, updated: draft, repository: container.itemRepository, eventBus: container.eventBus)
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
