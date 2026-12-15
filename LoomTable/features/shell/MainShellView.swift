//
//  MainShellView.swift
//  LoomTable
//
//  【职责说明】：组装「织局 LoomTable」主工作台三维导航栈、浮空黄铜 TabBar、Sheet 弹窗、撤销条、轻提示与火漆确认框。
//  【设计模式】：壳层容器 (Shell Container) + 中介者路由消费端。
//  【设计原则】：遵循单一职责原则 (SRP) 与迪米特法则 (LoD)。
//

import SwiftUI

/// 【职责说明】：主工作台根视图。
/// 【设计模式】：壳层容器视图。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct MainShellView: View {
    @Environment(\.arcaneTheme) private var theme
    @Bindable private var router: AppRouter
    private let container: AppContainer

    public init(container: AppContainer) {
        self.container = container
        self.router = container.router
    }

    public var body: some View {
        ZStack(alignment: .bottom) {
            tabContent
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    VStack(spacing: 8) {
                        if let undoTitle = container.commandHistory.activeUndoBannerTitle {
                            ArcaneUndoBar(
                                title: undoTitle,
                                onUndo: {
                                    try? container.commandHistory.undoLast()
                                },
                                onDismiss: {
                                    container.commandHistory.dismissUndoBanner()
                                }
                            )
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                        }

                        ArcaneTabBar(selectedTab: $router.selectedTab) { tab in
                            container.sensoryDispatcher.dispatch(.brassLatch)
                            router.switchTab(to: tab)
                        }
                    }
                    .animation(ArcaneMetrics.mechanicalSpring, value: container.commandHistory.activeUndoBannerTitle)
                }

            // 顶部轻提示条
            if let toast = router.activeToast {
                VStack {
                    ArcaneToastBanner(toast: toast) {
                        router.dismissToast()
                    }
                    .padding(.top, 56)
                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
                .zIndex(50)
            }

            // 火漆自定义确认对话框
            if let dialog = router.confirmDialog {
                ArcaneConfirmDialog(payload: dialog) {
                    container.sensoryDispatcher.dispatch(.parchmentTurn)
                    router.dismissConfirm()
                }
                .transition(.opacity.combined(with: .scale(scale: 0.96)))
                .zIndex(100)
            }
        }
        .arcaneBackdrop(starSeed: 42, showStarMap: true)
        .sheet(item: $router.activeSheet) { sheet in
            sheetContent(for: sheet)
                .environment(\.arcaneTheme, container.themeManager.theme)
        }
    }

    @ViewBuilder
    private var tabContent: some View {
        switch router.selectedTab {
        case .campaigns:
            NavigationStack(path: $router.campaignPath) {
                CampaignListView(container: container)
                    .toolbar(.hidden, for: .navigationBar)
                    .navigationDestination(for: CampaignDestination.self) { dest in
                        switch dest {
                        case .campaignDetail(let id):
                            CampaignDetailView(campaignId: id, container: container)
                                .toolbar(.hidden, for: .navigationBar)
                        case .characterDetail(let id):
                            CharacterDetailView(characterId: id, container: container) {
                                if !router.campaignPath.isEmpty {
                                    router.campaignPath.removeLast()
                                }
                            }
                            .toolbar(.hidden, for: .navigationBar)
                        case .sessionDetail(let id):
                            SessionDetailView(sessionId: id, container: container) {
                                if !router.campaignPath.isEmpty {
                                    router.campaignPath.removeLast()
                                }
                            }
                            .toolbar(.hidden, for: .navigationBar)
                        case .sessionConsole(let id):
                            SessionConsoleView(sessionId: id, container: container) {
                                if !router.campaignPath.isEmpty {
                                    router.campaignPath.removeLast()
                                }
                            }
                            .toolbar(.hidden, for: .navigationBar)
                        case .sessionWrapUp(let id):
                            SessionWrapUpView(sessionId: id, container: container) {
                                if !router.campaignPath.isEmpty {
                                    router.campaignPath.removeLast()
                                }
                            }
                            .toolbar(.hidden, for: .navigationBar)
                        case .combatEncounter(let id):
                            CombatTrackerCommandView(encounterId: id, container: container) {
                                if !router.campaignPath.isEmpty {
                                    router.campaignPath.removeLast()
                                }
                            }
                            .toolbar(.hidden, for: .navigationBar)
                        case .wikiHub(let cid, let initialTab):
                            WikiHubView(campaignId: cid, initialTab: initialTab, container: container)
                                .toolbar(.hidden, for: .navigationBar)
                        case .wikiNPCDetail(let cid, let nid):
                            WikiNPCDetailView(campaignId: cid, npcId: nid, container: container)
                                .toolbar(.hidden, for: .navigationBar)
                        case .wikiLocationDetail(let cid, let lid):
                            WikiLocationDetailView(campaignId: cid, locationId: lid, container: container)
                                .toolbar(.hidden, for: .navigationBar)
                        case .wikiQuestDetail(let cid, let qid):
                            WikiQuestDetailView(campaignId: cid, questId: qid, container: container)
                                .toolbar(.hidden, for: .navigationBar)
                        case .wikiItemDetail(let cid, let iid):
                            WikiItemDetailView(campaignId: cid, itemId: iid, container: container)
                                .toolbar(.hidden, for: .navigationBar)
                        case .wikiFactionDetail(let cid, let fid):
                            WikiFactionDetailView(campaignId: cid, factionId: fid, container: container)
                                .toolbar(.hidden, for: .navigationBar)
                        case .constellationGraph(let cid, let focusId):
                            ConstellationGraphView(campaignId: cid, focusEntityId: focusId, container: container)
                                .toolbar(.hidden, for: .navigationBar)
                        case .chronicleTimeline(let cid):
                            ChronicleTimelineView(campaignId: cid, container: container)
                                .toolbar(.hidden, for: .navigationBar)
                        case .gmPrepStudio(let cid):
                            GMPrepStudioView(campaignId: cid, container: container)
                                .toolbar(.hidden, for: .navigationBar)
                        case .globalSearch(let cid):
                            AtlasGlobalSearchView(initialCampaignId: cid, container: container)
                                .toolbar(.hidden, for: .navigationBar)
                        }
                    }
            }

        case .characters:
            NavigationStack(path: $router.characterPath) {
                CharacterVaultView(container: container)
                    .toolbar(.hidden, for: .navigationBar)
                    .navigationDestination(for: CharacterDestination.self) { dest in
                        switch dest {
                        case .characterDetail(let id):
                            CharacterDetailView(characterId: id, container: container) {
                                if !router.characterPath.isEmpty {
                                    router.characterPath.removeLast()
                                }
                            }
                            .toolbar(.hidden, for: .navigationBar)
                        }
                    }
            }

        case .dice:
            DiceWorkbenchView(container: container)

        case .combat:
            NavigationStack(path: $router.combatPath) {
                CombatEncounterListView(container: container) { encounterId in
                    router.combatPath.append(.encounterCommand(encounterId))
                }
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: CombatDestination.self) { dest in
                    switch dest {
                    case .encounterCommand(let id):
                        CombatTrackerCommandView(encounterId: id, container: container) {
                            if !router.combatPath.isEmpty {
                                router.combatPath.removeLast()
                            }
                        }
                        .toolbar(.hidden, for: .navigationBar)
                    }
                }
            }

        case .desk:
            DeskOverviewView(container: container)
        }
    }

    @ViewBuilder
    private func sheetContent(for sheet: SheetDestination) -> some View {
        switch sheet {
        case .createCampaign:
            CampaignEditorSheet(container: container)
        case .editCampaign(let campaign):
            CampaignEditorSheet(container: container, editing: campaign)
        case .createCharacter(let cid, let ruleset):
            CharacterEditorSheet(container: container, defaultCampaignId: cid, defaultRuleset: ruleset)
        case .editCharacter(let character):
            CharacterEditorSheet(container: container, editing: character)
        case .characterLevelUp(let character):
            CharacterLevelUpSheet(character: character, container: container)
        case .characterRest(let character):
            CharacterRestSheet(character: character, container: container)
        case .characterFullSheet(let character):
            let linkedTitle = character.campaignId.flatMap { try? container.campaignRepository.fetchCampaign(id: $0)?.title }
            CharacterFullSheetView(character: character, campaignTitle: linkedTitle, container: container)
        case .characterComparison(let list):
            CharacterComparisonView(characters: list, container: container)
        case .campaignRosterImport(let campaignId):
            CampaignRosterImportSheet(campaignId: campaignId, container: container)
        case .createSession(let campaignId):
            SessionEditorSheet(container: container, campaignId: campaignId)
        case .editSession(let session):
            SessionEditorSheet(container: container, campaignId: session.campaignId, editing: session)
        case .npcInspector(let npc):
            NPCInspectorSheet(npc: npc) {
                router.dismissSheet()
            }
        case .quickDiceRoller(let ctx):
            DiceWorkbenchView(container: container, launchContext: ctx, isModalPresentation: true)
        case .createWikiNPC(let cid, let prefill):
            WikiNPCEditorSheet(container: container, campaignId: cid, prefillName: prefill)
        case .editWikiNPC(let npc):
            WikiNPCEditorSheet(container: container, campaignId: npc.campaignId, editing: npc)
        case .createWikiLocation(let cid, let parentId, let prefill):
            WikiLocationEditorSheet(container: container, campaignId: cid, defaultParentId: parentId, prefillName: prefill)
        case .editWikiLocation(let loc):
            WikiLocationEditorSheet(container: container, campaignId: loc.campaignId, editing: loc)
        case .createWikiQuest(let cid, let prefill):
            WikiQuestEditorSheet(container: container, campaignId: cid, prefillName: prefill)
        case .editWikiQuest(let quest):
            WikiQuestEditorSheet(container: container, campaignId: quest.campaignId, editing: quest)
        case .createWikiItem(let cid, let prefill):
            WikiItemEditorSheet(container: container, campaignId: cid, prefillName: prefill)
        case .editWikiItem(let item):
            WikiItemEditorSheet(container: container, campaignId: item.campaignId, editing: item)
        case .createWikiFaction(let cid, let prefill):
            WikiFactionEditorSheet(container: container, campaignId: cid, prefillName: prefill)
        case .editWikiFaction(let faction):
            WikiFactionEditorSheet(container: container, campaignId: faction.campaignId, editing: faction)
        case .campaignCalendarEditor(let campaign):
            CampaignCalendarEditorSheet(container: container, campaign: campaign)
        case .createChronicleEvent(let cid):
            ChronicleEventEditorSheet(container: container, campaignId: cid)
        case .editChronicleEvent(let event):
            ChronicleEventEditorSheet(container: container, campaignId: event.campaignId, editing: event)
        case .lastTimeRecap(let cid):
            LastTimeOnRecapSheet(container: container, campaignId: cid)
        case .wikiParchmentExport(let req):
            WikiParchmentExportView(request: req, container: container)
        case .sessionPlayerHandoutExport(let sid):
            SessionPlayerHandoutExportView(sessionId: sid, container: container)
        case .sessionSceneEditor(let sid, let editing):
            SessionSceneEditorSheet(sessionId: sid, editing: editing, container: container)
        case .sessionTemplatePicker(let sid):
            SessionAgendaTemplateSheet(sessionId: sid, container: container)
        case .widgetCompanionConfig:
            WidgetCompanionConfigSheet(container: container)
        }
    }
}
