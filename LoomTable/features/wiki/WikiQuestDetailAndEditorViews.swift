//
//  WikiQuestDetailAndEditorViews.swift
//  LoomTable
//
//  【职责说明】：实现任务设定集深度档案页（状态机流转栏、多阶段与分支抉择、子目标勾选、线索板收集追踪、发布者/委托人、关联遭遇进度与任务链长图导出）及编辑器。
//  【设计模式】：MVVM View + ViewModel + 状态模式 + 命令调度。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import Observation
import SwiftUI

// MARK: - 1. 任务详情 ViewModel

/// 【职责说明】：驱动任务详情页的状态机流转、子目标/多阶段/分支/线索板交互更新与双向链接读取。
/// 【设计模式】：MVVM ViewModel。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
@Observable
public final class WikiQuestDetailViewModel {
    public let campaignId: UUID
    public let questId: UUID
    private let container: AppContainer
    private var eventToken: EventSubscriptionToken?

    public private(set) var quest: Quest?
    public private(set) var giverNPC: NPC?
    public private(set) var primaryLocation: Location?
    public private(set) var clientFaction: Faction?
    public private(set) var relatedNPCs: [NPC] = []
    public private(set) var relatedLocations: [Location] = []
    public private(set) var relatedItems: [Item] = []
    public private(set) var linkedEncounters: [CombatEncounter] = []
    public private(set) var chainedQuests: [Quest] = []
    public private(set) var allRefs: [WikiEntityRef] = []
    public private(set) var linkIndex: WikiBidirectionalLinkIndex
    public var isTwistRevealed: Bool = false

    public init(campaignId: UUID, questId: UUID, container: AppContainer) {
        self.campaignId = campaignId
        self.questId = questId
        self.container = container
        self.linkIndex = WikiBidirectionalLinkIndex(campaignId: campaignId)
        reload()
        if let quest {
            WikiEntryContextActionHelper.recordVisit(
                container: container,
                campaignId: campaignId,
                kind: .quest,
                entityId: quest.id,
                title: quest.title,
                subtitle: quest.status.displayName
            )
        }
        self.eventToken = container.eventBus.subscribe { [weak self] _ in
            self?.reload()
        }
    }

    public var lifecycleState: any IQuestLifecycleState {
        QuestLifecycleStateFactory.state(for: quest?.status ?? .active)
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

            let current = quests.first(where: { $0.id == questId })
            self.quest = current
            if let current {
                self.giverNPC = current.giverNPCId.flatMap { gid in npcs.first(where: { $0.id == gid }) }
                self.primaryLocation = current.primaryLocationId.flatMap { lid in locs.first(where: { $0.id == lid }) }
                self.clientFaction = current.wikiProfile.clientFactionId.flatMap { fid in factions.first(where: { $0.id == fid }) }
                self.relatedNPCs = npcs.filter { current.wikiProfile.relatedNPCIds.contains($0.id) }
                self.relatedLocations = locs.filter { current.wikiProfile.relatedLocationIds.contains($0.id) }
                self.relatedItems = items.filter { current.wikiProfile.relatedItemIds.contains($0.id) }
                self.linkedEncounters = encounters.filter { current.wikiProfile.linkedEncounterIds.contains($0.id) }
                self.chainedQuests = quests.filter { current.wikiProfile.chainedQuestIds.contains($0.id) }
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
            container.router.showToast("读取任务卷宗失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func transitionStatus(to target: QuestStatus) {
        guard let quest else { return }
        let cmd = TransitionQuestStatusCommand(
            quest: quest,
            to: target,
            repository: container.questRepository,
            eventBus: container.eventBus
        )
        do {
            try container.commandHistory.perform(cmd)
        } catch {
            container.router.showToast(error.localizedDescription, tone: .crimsonAlert)
        }
    }

    public func toggleObjective(objectiveId: UUID) {
        guard let before = quest,
              let idx = before.objectives.firstIndex(where: { $0.id == objectiveId }) else { return }
        var after = before
        after.objectives[idx].isCompleted.toggle()
        after.updatedAt = Date()
        let title = after.objectives[idx].isCompleted ? "完成目标：\(after.objectives[idx].title)" : "重开目标：\(after.objectives[idx].title)"
        performSave(before: before, after: after, title: title)
    }

    public func toggleStageCompleted(stageId: UUID) {
        guard let before = quest,
              let idx = before.wikiProfile.stages.firstIndex(where: { $0.id == stageId }) else { return }
        var after = before
        after.wikiProfile.stages[idx].isCompleted.toggle()
        after.updatedAt = Date()
        performSave(before: before, after: after, title: "切换阶段「\(after.wikiProfile.stages[idx].title)」状态")
    }

    public func chooseBranch(stageId: UUID, branchId: UUID) {
        guard let before = quest,
              let sIdx = before.wikiProfile.stages.firstIndex(where: { $0.id == stageId }) else { return }
        var after = before
        for bIdx in after.wikiProfile.stages[sIdx].branches.indices {
            after.wikiProfile.stages[sIdx].branches[bIdx].isChosen = (after.wikiProfile.stages[sIdx].branches[bIdx].id == branchId)
        }
        after.updatedAt = Date()
        performSave(before: before, after: after, title: "选定剧情分支")
    }

    public func cycleClueStatus(clueId: UUID) {
        guard let before = quest,
              let idx = before.wikiProfile.clues.firstIndex(where: { $0.id == clueId }) else { return }
        let all = ClueDiscoveryStatus.allCases
        let cur = before.wikiProfile.clues[idx].status
        let nextIdx = ((all.firstIndex(of: cur) ?? 0) + 1) % all.count
        var after = before
        after.wikiProfile.clues[idx].status = all[nextIdx]
        after.updatedAt = Date()
        performSave(before: before, after: after, title: "线索「\(after.wikiProfile.clues[idx].title)」转为\(all[nextIdx].displayName)")
    }

    public func appendClue(title: String, summary: String) {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty, let before = quest else { return }
        var after = before
        after.wikiProfile.clues.append(
            QuestClueEntry(title: cleanTitle, summary: summary.trimmingCharacters(in: .whitespacesAndNewlines), status: .discovered)
        )
        after.updatedAt = Date()
        performSave(before: before, after: after, title: "线索板新增「\(cleanTitle)」")
    }

    public func insertToSessionAgenda() {
        guard let quest, let ref = linkIndex.refsById[quest.id] else { return }
        WikiEntryContextActionHelper.insertEntryToSessionAgenda(
            container: container,
            campaignId: campaignId,
            ref: ref,
            linkedLocationId: quest.primaryLocationId,
            note: quest.summary
        )
    }

    public func openSingleExport() {
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        container.router.presentSheet(.wikiParchmentExport(.singleEntry(campaignId: campaignId, kind: .quest, entityId: questId)))
    }

    public func openChainExport() {
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        container.router.presentSheet(.wikiParchmentExport(.questChain(campaignId: campaignId, rootQuestId: questId)))
    }

    public func openEdit() {
        guard let quest else { return }
        container.sensoryDispatcher.dispatch(.brassLatch)
        container.router.presentSheet(.editWikiQuest(quest))
    }

    public func requestDelete(onDeleted: @escaping @MainActor () -> Void) {
        guard let quest else { return }
        container.sensoryDispatcher.dispatch(.waxSealStamp)
        container.router.presentConfirm(
            ConfirmDialogPayload(
                title: "移除任务《\(quest.title)》？",
                message: "删除后可通过底部撤销条还原全部阶段与线索板记录。",
                confirmTitle: "确认删除",
                cancelTitle: "保留",
                isDestructive: true
            ) { [weak self] in
                guard let self else { return }
                self.container.router.dismissConfirm()
                do {
                    try self.container.commandHistory.perform(
                        DeleteQuestCommand(quest: quest, repository: self.container.questRepository, eventBus: self.container.eventBus)
                    )
                    onDeleted()
                } catch {
                    self.container.router.showToast("删除失败：\(error.localizedDescription)", tone: .crimsonAlert)
                }
            }
        )
    }

    private func performSave(before: Quest, after: Quest, title: String) {
        do {
            try container.commandHistory.perform(
                SaveQuestCommand(previous: before, updated: after, repository: container.questRepository, eventBus: container.eventBus, customTitle: title)
            )
        } catch {
            container.router.showToast("保存失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }
}

// MARK: - 2. 任务深度详情视图

/// 【职责说明】：任务设定集深度详情视图。
/// 【设计模式】：MVVM View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WikiQuestDetailView: View {
    @Environment(\.arcaneTheme) private var theme
    @State private var viewModel: WikiQuestDetailViewModel
    @State private var newClueTitle: String = ""
    @State private var newClueSummary: String = ""
    private let container: AppContainer

    public init(campaignId: UUID, questId: UUID, container: AppContainer) {
        self.container = container
        self._viewModel = State(initialValue: WikiQuestDetailViewModel(campaignId: campaignId, questId: questId, container: container))
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(
                title: viewModel.quest?.title ?? "任务契约",
                subtitle: viewModel.lifecycleState.badgeTitle,
                onBack: { container.router.popCampaignPath() }
            ) {
                HStack(spacing: 8) {
                    Button {
                        viewModel.openChainExport()
                    } label: {
                        Image(systemName: "photo.on.rectangle.angled")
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
                    .accessibilityIdentifier("wikiQuest.exportChainButton")

                    ArcaneButton("编辑", systemImage: "pencil", variant: .parchmentSecondary, compact: true) {
                        viewModel.openEdit()
                    }
                    .accessibilityIdentifier("wikiQuest.editButton")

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

            if let quest = viewModel.quest {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: ArcaneMetrics.spacingM) {
                        headerCard(quest: quest)
                        stateMachineCard(quest: quest)
                        objectivesCard(quest: quest)
                        stagesAndBranchesCard(quest: quest)
                        cluesBoardCard(quest: quest)
                        sponsorsAndRewardsCard(quest: quest)
                        relatedEntitiesAndEncountersCard(quest: quest)
                        WikiBidirectionalLinksPanel(
                            entityId: quest.id,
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
                ArcaneEmptyState(title: "任务契约已移除", message: "可通过底部撤销条还原。", dieKind: .d10)
                    .padding()
                Spacer()
            }
        }
        .navigationBarBackButtonHidden(true)
        .arcaneBackdrop(starSeed: 589, showStarMap: true)
    }

    private func headerCard(quest: Quest) -> some View {
        let stateColor = Color(hex: viewModel.lifecycleState.accentHex)
        return ArcaneCard(accentColor: stateColor, showContourBackdrop: true, contourSeed: 601, showCandleGlow: true) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    ArcaneSigilCanvas(emblem: .ancientScroll, accentColor: stateColor)
                        .frame(width: 52, height: 52)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(quest.title)
                            .font(ArcaneTypography.pageTitle)
                            .foregroundStyle(theme.primaryText)
                        HStack(spacing: 6) {
                            ArcaneChipTag(viewModel.lifecycleState.badgeTitle, tintColor: stateColor)
                            ArcaneChipTag(quest.category.displayName)
                            ArcaneChipTag(quest.priority.displayName, tintColor: quest.priority == .urgent ? theme.waxSealCrimson : theme.brassPrimary)
                        }
                    }
                }

                // 总体进度条
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("编年推进度")
                            .font(ArcaneTypography.microRune)
                            .foregroundStyle(theme.secondaryText)
                        Spacer()
                        Text("\(Int(quest.completionProgress * 100))%")
                            .font(ArcaneTypography.numericSmall)
                            .foregroundStyle(theme.brassBrightHighlight)
                    }
                    ArcaneHealthBar(
                        currentHP: max(0, Int(quest.completionProgress * 100)),
                        maxHP: 100,
                        compact: true
                    )
                }

                WikiRichLinkedTextView(
                    text: quest.summary,
                    refs: viewModel.allRefs,
                    onTapResolvedLink: { ref in
                        container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: ref.kind, entityId: ref.id)
                    },
                    onTapUnresolvedLink: { mention in
                        WikiEntryContextActionHelper.openCreateSheet(for: mention, campaignId: viewModel.campaignId, router: container.router)
                    }
                )

                HStack(spacing: 8) {
                    ArcaneButton("嵌入团务议程", systemImage: "text.badge.plus", variant: .parchmentSecondary, compact: true) {
                        viewModel.insertToSessionAgenda()
                    }
                    ArcaneButton("导出任务长图", systemImage: "square.and.arrow.up", variant: .ghostOutline, compact: true) {
                        viewModel.openSingleExport()
                    }
                }
            }
        }
    }

    private func stateMachineCard(quest: Quest) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("任务状态机流转", subtitle: viewModel.lifecycleState.guidanceText)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(viewModel.lifecycleState.allowedTransitions) { target in
                            ArcaneButton(
                                viewModel.lifecycleState.actionLabel(to: target),
                                systemImage: "arrow.triangle.branch",
                                variant: target == .completed ? .brassPrimary : .parchmentSecondary,
                                compact: true
                            ) {
                                viewModel.transitionStatus(to: target)
                            }
                            .accessibilityIdentifier("wikiQuest.transition.\(target.rawValue)")
                        }
                    }
                }

                if !quest.wikiProfile.transitionHistory.isEmpty {
                    ArcaneDivider()
                    ForEach(quest.wikiProfile.transitionHistory.suffix(4)) { log in
                        HStack(spacing: 6) {
                            Text("\(log.fromStatus.displayName) → \(log.toStatus.displayName)")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.brassBrightHighlight)
                            Text("· \(log.reason)")
                                .font(.system(size: 11))
                                .foregroundStyle(theme.secondaryText)
                            Spacer()
                        }
                    }
                }
            }
        }
    }

    private func objectivesCard(quest: Quest) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("目标核查清单", subtitle: "点击即刻勾选完成或重开（可撤销）")
                if quest.objectives.isEmpty {
                    Text("尚无具体子目标，可在「编辑」中添加。")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.mutedText)
                } else {
                    ForEach(quest.objectives) { obj in
                        Button {
                            viewModel.toggleObjective(objectiveId: obj.id)
                        } label: {
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: obj.isCompleted ? "checkmark.seal.fill" : "circle")
                                    .foregroundStyle(obj.isCompleted ? theme.emeraldSuccess : theme.brassPrimary)
                                    .font(.system(size: 16))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(obj.title)
                                        .font(ArcaneTypography.bodyNarrative)
                                        .strikethrough(obj.isCompleted)
                                        .foregroundStyle(obj.isCompleted ? theme.mutedText : theme.primaryText)
                                    if !obj.note.isEmpty {
                                        Text(obj.note)
                                            .font(.system(size: 11))
                                            .foregroundStyle(theme.secondaryText)
                                    }
                                }
                                Spacer()
                            }
                            .padding(10)
                            .background(theme.inputSlotBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func stagesAndBranchesCard(quest: Quest) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("多阶段剧情与分支条件", subtitle: "\(quest.wikiProfile.stages.count) 个阶段")
                if quest.wikiProfile.stages.isEmpty {
                    Text("尚未拆分多阶段分支日志。")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.mutedText)
                } else {
                    ForEach(quest.wikiProfile.stages.sorted { $0.stageOrder < $1.stageOrder }) { stage in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Button {
                                    viewModel.toggleStageCompleted(stageId: stage.id)
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: stage.isCompleted ? "checkmark.square.fill" : "square")
                                            .foregroundStyle(stage.isCompleted ? theme.emeraldSuccess : theme.brassPrimary)
                                        Text("阶段 \(stage.stageOrder)：\(stage.title)")
                                            .font(ArcaneTypography.cardTitle)
                                            .foregroundStyle(theme.primaryText)
                                    }
                                }
                                .buttonStyle(.plain)
                                Spacer()
                            }

                            if !stage.detail.isEmpty {
                                WikiRichLinkedTextView(
                                    text: stage.detail,
                                    refs: viewModel.allRefs,
                                    onTapResolvedLink: { ref in
                                        container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: ref.kind, entityId: ref.id)
                                    }
                                )
                            }
                            if !stage.completionCondition.isEmpty {
                                Text("达成条件：\(stage.completionCondition)")
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(theme.brassPrimary)
                            }
                            if !stage.branches.isEmpty {
                                VStack(alignment: .leading, spacing: 6) {
                                    ForEach(stage.branches) { branch in
                                        Button {
                                            viewModel.chooseBranch(stageId: stage.id, branchId: branch.id)
                                        } label: {
                                            HStack(alignment: .top, spacing: 8) {
                                                Image(systemName: branch.isChosen ? "largecircle.fill.circle" : "circle")
                                                    .foregroundStyle(branch.isChosen ? theme.brassBrightHighlight : theme.mutedText)
                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text(branch.title)
                                                        .font(ArcaneTypography.captionNote.weight(.semibold))
                                                        .foregroundStyle(theme.primaryText)
                                                    if !branch.conditionDescription.isEmpty || !branch.consequenceNote.isEmpty {
                                                        Text("\(branch.conditionDescription) → \(branch.consequenceNote)")
                                                            .font(.system(size: 11))
                                                            .foregroundStyle(theme.secondaryText)
                                                    }
                                                }
                                                Spacer()
                                            }
                                            .padding(8)
                                            .background(branch.isChosen ? theme.brassPrimary.opacity(0.14) : theme.cardSurface)
                                            .clipShape(RoundedRectangle(cornerRadius: 8))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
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

    private func cluesBoardCard(quest: Quest) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("线索板（Clues）收集追踪", subtitle: "点击状态胶囊推进「未揭露 → 风闻 → 入手 → 破译」")

                if quest.wikiProfile.clues.isEmpty {
                    Text("线索板尚为空白，在下方快速登记调查获得的物证或情报。")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.mutedText)
                } else {
                    ForEach(quest.wikiProfile.clues) { clue in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(clue.title)
                                    .font(ArcaneTypography.captionNote.weight(.semibold))
                                    .foregroundStyle(theme.primaryText)
                                Spacer()
                                ArcaneChipTag(
                                    clue.status.displayName,
                                    tintColor: clue.status == .decoded ? theme.emeraldSuccess : (clue.status == .discovered ? theme.brassBrightHighlight : theme.candleAccent)
                                ) {
                                    viewModel.cycleClueStatus(clueId: clue.id)
                                }
                            }
                            WikiRichLinkedTextView(
                                text: clue.summary,
                                refs: viewModel.allRefs,
                                onTapResolvedLink: { ref in
                                    container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: ref.kind, entityId: ref.id)
                                }
                            )
                            if !clue.sourceEntityName.isEmpty {
                                Text("来源：\(clue.sourceEntityName)\(clue.discoveredInSessionNumber.map { " · 第 \($0) 幕" } ?? "")")
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(theme.mutedText)
                            }
                        }
                        .padding(10)
                        .background(theme.inputSlotBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }

                VStack(spacing: 8) {
                    ArcaneTextField(label: "", placeholder: "新线索标题（如：带齿痕的铜钥匙）", text: $newClueTitle)
                    HStack(spacing: 8) {
                        ArcaneTextField(label: "", placeholder: "线索内容或获取地点...", text: $newClueSummary)
                        ArcaneButton("入板", variant: .parchmentSecondary, compact: true) {
                            viewModel.appendClue(title: newClueTitle, summary: newClueSummary)
                            newClueTitle = ""
                            newClueSummary = ""
                        }
                    }
                }
            }
        }
    }

    private func sponsorsAndRewardsCard(quest: Quest) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("委托人、悬赏与 GM 反转") {
                    ArcaneButton(viewModel.isTwistRevealed ? "加封反转" : "揭封反转", variant: .crimsonDestructive, compact: true) {
                        container.sensoryDispatcher.dispatch(.waxSealStamp)
                        viewModel.isTwistRevealed.toggle()
                    }
                }
                if !quest.wikiProfile.clientOrSponsorName.isEmpty {
                    Text("委托方：\(quest.wikiProfile.clientOrSponsorName)")
                        .font(ArcaneTypography.captionNote.weight(.semibold))
                        .foregroundStyle(theme.brassBrightHighlight)
                }
                HStack(spacing: 8) {
                    if let giver = viewModel.giverNPC {
                        Button {
                            container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: .npc, entityId: giver.id)
                        } label: {
                            ArcaneChipTag("发布者：\(giver.name)", systemImage: "person.fill")
                        }
                        .buttonStyle(.plain)
                    }
                    if let loc = viewModel.primaryLocation {
                        Button {
                            container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: .location, entityId: loc.id)
                        } label: {
                            ArcaneChipTag("主地点：\(loc.name)", systemImage: "mappin")
                        }
                        .buttonStyle(.plain)
                    }
                }
                if !quest.rewardSummary.isEmpty {
                    Text("承诺报酬：\(quest.rewardSummary)")
                        .font(ArcaneTypography.bodyNarrative)
                        .foregroundStyle(theme.emeraldSuccess)
                }
                if !quest.failureConsequence.isEmpty {
                    Text("失败后果：\(quest.failureConsequence)")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.candleAccent)
                }
                if viewModel.isTwistRevealed && !quest.gmTwistNotes.isEmpty {
                    ArcaneDivider()
                    Text("GM 反转暗线：\(quest.gmTwistNotes)")
                        .font(ArcaneTypography.bodyNarrative)
                        .foregroundStyle(theme.waxSealCrimson)
                }
            }
        }
    }

    @ViewBuilder
    private func relatedEntitiesAndEncountersCard(quest: Quest) -> some View {
        if !viewModel.relatedNPCs.isEmpty || !viewModel.relatedItems.isEmpty || !viewModel.linkedEncounters.isEmpty || !viewModel.chainedQuests.isEmpty {
            ArcaneCard(padding: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    ArcaneSectionHeader("关联任务链、器物与战斗遭遇")
                    ForEach(viewModel.chainedQuests) { cq in
                        Button {
                            container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: .quest, entityId: cq.id)
                        } label: {
                            ArcaneListRow(emblem: .ancientScroll, title: "后续任务：\(cq.title)", subtitle: cq.status.displayName) {
                                Image(systemName: "chevron.right").foregroundStyle(theme.brassPrimary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    ForEach(viewModel.linkedEncounters) { enc in
                        Button {
                            container.router.pushCombatFromCampaign(enc.id)
                        } label: {
                            let badge = CombatStateFactory.state(for: enc.phase).badgeTitle
                            ArcaneListRow(emblem: .crossedBlades, title: "遭遇：\(enc.title)", subtitle: "进度：\(badge)\(enc.phase == .concluded ? " · 已达成战斗触发条件" : "")") {
                                ArcaneChipTag(badge, tintColor: enc.phase == .concluded ? theme.emeraldSuccess : theme.candleAccent)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    ForEach(viewModel.relatedItems) { item in
                        Button {
                            container.router.pushWikiEntry(campaignId: viewModel.campaignId, kind: .item, entityId: item.id)
                        } label: {
                            ArcaneListRow(emblem: .arcaneKey, title: item.name, subtitle: "\(item.rarity.displayName) · 关联物证") {
                                Image(systemName: "chevron.right").foregroundStyle(theme.brassPrimary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

// MARK: - 3. 任务编辑器 Sheet

/// 【职责说明】：任务创建与深度编辑表单，支持多阶段构建、子目标编辑、`[[` 双向链接及关联人地物绑定。
/// 【设计模式】：MVVM Sheet View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WikiQuestEditorSheet: View {
    @Environment(\.arcaneTheme) private var theme
    private let container: AppContainer
    private let campaignId: UUID
    private let originalQuest: Quest?

    @State private var title: String
    @State private var category: QuestCategory
    @State private var priority: QuestPriority
    @State private var giverNPCId: UUID?
    @State private var primaryLocationId: UUID?
    @State private var clientFactionId: UUID?
    @State private var clientOrSponsorName: String
    @State private var summary: String
    @State private var rewardSummary: String
    @State private var failureConsequence: String
    @State private var gmTwistNotes: String
    @State private var objectives: [QuestObjective]
    @State private var stages: [QuestStage]
    @State private var tagsInput: String

    @State private var newObjectiveTitle: String = ""
    @State private var newStageTitle: String = ""
    @State private var newStageCondition: String = ""
    @State private var titleError: String? = nil

    private let availableNPCs: [NPC]
    private let availableLocations: [Location]
    private let availableFactions: [Faction]
    private let availableRefs: [WikiEntityRef]

    public init(container: AppContainer, campaignId: UUID, editing quest: Quest? = nil, prefillName: String? = nil) {
        self.container = container
        self.campaignId = campaignId
        self.originalQuest = quest

        let npcs = (try? container.npcRepository.fetchNPCs(campaignId: campaignId)) ?? []
        let locs = (try? container.locationRepository.fetchLocations(campaignId: campaignId)) ?? []
        let quests = (try? container.questRepository.fetchQuests(campaignId: campaignId)) ?? []
        let items = (try? container.itemRepository.fetchItems(campaignId: campaignId)) ?? []
        let facs = (try? container.factionRepository.fetchFactions(campaignId: campaignId)) ?? []

        self.availableNPCs = npcs
        self.availableLocations = locs
        self.availableFactions = facs
        self.availableRefs = WikiLinkParserAndIndexEngine.collectAllRefs(npcs: npcs, locations: locs, quests: quests, items: items, factions: facs)

        if let quest {
            _title = State(initialValue: quest.title)
            _category = State(initialValue: quest.category)
            _priority = State(initialValue: quest.priority)
            _giverNPCId = State(initialValue: quest.giverNPCId)
            _primaryLocationId = State(initialValue: quest.primaryLocationId)
            _clientFactionId = State(initialValue: quest.wikiProfile.clientFactionId)
            _clientOrSponsorName = State(initialValue: quest.wikiProfile.clientOrSponsorName)
            _summary = State(initialValue: quest.summary)
            _rewardSummary = State(initialValue: quest.rewardSummary)
            _failureConsequence = State(initialValue: quest.failureConsequence)
            _gmTwistNotes = State(initialValue: quest.gmTwistNotes)
            _objectives = State(initialValue: quest.objectives)
            _stages = State(initialValue: quest.wikiProfile.stages)
            _tagsInput = State(initialValue: quest.tags.joined(separator: "，"))
        } else {
            _title = State(initialValue: prefillName ?? "")
            _category = State(initialValue: .mainChronicle)
            _priority = State(initialValue: .normal)
            _giverNPCId = State(initialValue: nil)
            _primaryLocationId = State(initialValue: nil)
            _clientFactionId = State(initialValue: nil)
            _clientOrSponsorName = State(initialValue: "")
            _summary = State(initialValue: "")
            _rewardSummary = State(initialValue: "")
            _failureConsequence = State(initialValue: "")
            _gmTwistNotes = State(initialValue: "")
            _objectives = State(initialValue: [])
            _stages = State(initialValue: [])
            _tagsInput = State(initialValue: "")
        }
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(title: originalQuest == nil ? "立卷新任务" : "修订任务契约", subtitle: "QUEST WIKI EDITOR") {
                HStack(spacing: 8) {
                    ArcaneButton("取消", variant: .ghostOutline, compact: true) {
                        container.router.dismissSheet()
                    }
                    ArcaneButton("保存", variant: .brassPrimary, compact: true) {
                        saveQuest()
                    }
                    .accessibilityIdentifier("wikiQuestEditor.topSaveButton")
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    ArcaneCard {
                        VStack(alignment: .leading, spacing: 12) {
                            ArcaneSectionHeader("任务纲要与归属")
                            ArcaneTextField(
                                label: "任务标题（必填）",
                                placeholder: "例如：寻回缺失的星钟游标",
                                text: $title,
                                systemImage: "scroll",
                                errorMessage: titleError,
                                inputIdentifier: "wikiQuestEditor.titleField"
                            )

                            Text("任务类别")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.mutedText)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(QuestCategory.allCases) { cat in
                                        ArcaneChipTag(cat.displayName, isSelected: category == cat) { category = cat }
                                    }
                                }
                            }

                            Text("紧急程度")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.mutedText)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(QuestPriority.allCases) { p in
                                        ArcaneChipTag(p.displayName, isSelected: priority == p) { priority = p }
                                    }
                                }
                            }

                            ArcaneTextField(label: "委托方名号", placeholder: "个人或议会名称...", text: $clientOrSponsorName)

                            Text("发布者 NPC")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.mutedText)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ArcaneChipTag("匿名/未知", isSelected: giverNPCId == nil) { giverNPCId = nil }
                                    ForEach(availableNPCs) { npc in
                                        ArcaneChipTag(npc.name, isSelected: giverNPCId == npc.id) { giverNPCId = npc.id }
                                    }
                                }
                            }

                            Text("主发生地点")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.mutedText)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ArcaneChipTag("流动/未定", isSelected: primaryLocationId == nil) { primaryLocationId = nil }
                                    ForEach(availableLocations) { loc in
                                        ArcaneChipTag(loc.name, isSelected: primaryLocationId == loc.id) { primaryLocationId = loc.id }
                                    }
                                }
                            }

                            Text("委托派系")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.mutedText)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ArcaneChipTag("无派系", isSelected: clientFactionId == nil) { clientFactionId = nil }
                                    ForEach(availableFactions) { f in
                                        ArcaneChipTag(f.name, isSelected: clientFactionId == f.id) { clientFactionId = f.id }
                                    }
                                }
                            }
                        }
                    }

                    ArcaneCard {
                        VStack(alignment: .leading, spacing: 12) {
                            ArcaneSectionHeader("剧情梗概、悬赏与反转", subtitle: "支持输入 [[ 唤起条目引用")
                            WikiLinkTextEditor(
                                label: "任务摘要（支持 [[链接]]）",
                                placeholder: "交代任务背景、主要目标与涉及人物或地点...",
                                text: $summary,
                                availableRefs: availableRefs,
                                minHeight: 96,
                                inputIdentifier: "wikiQuestEditor.summaryField"
                            )
                            ArcaneTextField(label: "奖励与回报", placeholder: "金币、声望、秘宝...", text: $rewardSummary)
                            ArcaneTextField(label: "失败后果", placeholder: "错失时机将触发的世界后果...", text: $failureConsequence)
                            ArcaneTextField(label: "GM 反转备注", placeholder: "幕后隐藏真相...", text: $gmTwistNotes)
                            ArcaneTextField(label: "标签（逗号分隔）", placeholder: "主线，调查", text: $tagsInput)
                        }
                    }

                    ArcaneCard {
                        VStack(alignment: .leading, spacing: 10) {
                            ArcaneSectionHeader("子目标与多阶段日志")
                            ForEach(objectives) { obj in
                                HStack {
                                    Text("• \(obj.title)")
                                        .font(ArcaneTypography.captionNote)
                                        .foregroundStyle(theme.primaryText)
                                    Spacer()
                                    Button {
                                        objectives.removeAll { $0.id == obj.id }
                                    } label: {
                                        Image(systemName: "xmark.circle.fill").foregroundStyle(theme.waxSealCrimson)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            HStack(spacing: 8) {
                                ArcaneTextField(label: "", placeholder: "新增子目标...", text: $newObjectiveTitle)
                                ArcaneButton("添加", variant: .parchmentSecondary, compact: true) {
                                    let t = newObjectiveTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                                    guard !t.isEmpty else { return }
                                    objectives.append(QuestObjective(title: t))
                                    newObjectiveTitle = ""
                                }
                            }

                            ArcaneDivider()
                            ForEach(stages) { st in
                                HStack {
                                    Text("阶段 \(st.stageOrder)：\(st.title)")
                                        .font(ArcaneTypography.captionNote.weight(.semibold))
                                        .foregroundStyle(theme.brassBrightHighlight)
                                    Spacer()
                                    Button {
                                        stages.removeAll { $0.id == st.id }
                                    } label: {
                                        Image(systemName: "xmark.circle.fill").foregroundStyle(theme.waxSealCrimson)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            ArcaneTextField(label: "新增阶段标题", placeholder: "如：第二幕·夜探地下室", text: $newStageTitle)
                            HStack(spacing: 8) {
                                ArcaneTextField(label: "", placeholder: "阶段完成条件...", text: $newStageCondition)
                                ArcaneButton("加阶段", variant: .parchmentSecondary, compact: true) {
                                    let t = newStageTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                                    guard !t.isEmpty else { return }
                                    stages.append(QuestStage(
                                        stageOrder: stages.count + 1,
                                        title: t,
                                        completionCondition: newStageCondition.trimmingCharacters(in: .whitespacesAndNewlines)
                                    ))
                                    newStageTitle = ""
                                    newStageCondition = ""
                                }
                            }
                        }
                    }

                    ArcaneButton(originalQuest == nil ? "立卷任务" : "保存修订", systemImage: "checkmark.seal.fill", variant: .brassPrimary, fullWidth: true) {
                        saveQuest()
                    }
                    .accessibilityIdentifier("wikiQuestEditor.saveButton")
                }
                .padding(ArcaneMetrics.spacingM)
                .padding(.bottom, 40)
            }
        }
        .arcaneBackdrop(starSeed: 593, showStarMap: false)
    }

    private func saveQuest() {
        titleError = nil
        let parsedTags = tagsInput
            .split { $0 == "," || $0 == "，" || $0 == "、" }
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let now = Date()
        var profile = originalQuest?.wikiProfile ?? QuestWikiProfile()
        profile.clientOrSponsorName = clientOrSponsorName.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.clientFactionId = clientFactionId
        profile.stages = stages

        let draft = Quest(
            id: originalQuest?.id ?? UUID(),
            campaignId: campaignId,
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            category: category,
            status: originalQuest?.status ?? .active,
            priority: priority,
            giverNPCId: giverNPCId,
            primaryLocationId: primaryLocationId,
            summary: summary.trimmingCharacters(in: .whitespacesAndNewlines),
            objectives: objectives,
            rewardSummary: rewardSummary.trimmingCharacters(in: .whitespacesAndNewlines),
            failureConsequence: failureConsequence.trimmingCharacters(in: .whitespacesAndNewlines),
            gmTwistNotes: gmTwistNotes.trimmingCharacters(in: .whitespacesAndNewlines),
            sessionStartedNumber: originalQuest?.sessionStartedNumber,
            sessionResolvedNumber: originalQuest?.sessionResolvedNumber,
            tags: parsedTags,
            isSample: originalQuest?.isSample ?? false,
            wikiProfile: profile,
            createdAt: originalQuest?.createdAt ?? now,
            updatedAt: now
        )

        do {
            try DomainValidator.validate(draft)
            try container.commandHistory.perform(
                SaveQuestCommand(previous: originalQuest, updated: draft, repository: container.questRepository, eventBus: container.eventBus)
            )
            container.router.dismissSheet()
        } catch let err as DomainValidationError {
            container.sensoryDispatcher.dispatch(.waxSealStamp)
            if err.field == "title" {
                titleError = err.message
            } else {
                container.router.showToast(err.message, tone: .crimsonAlert)
            }
        } catch {
            container.router.showToast("保存失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }
}
