//
//  ConstellationGraphViewModel.swift
//  LoomTable
//
//  【职责说明】：管理「星图关系网」的状态、过滤策略（类型/关系/派系/k-hop/秘密边）、节点拖拽钉定、有向环诊断与条目直达。
//  【设计模式】：MVVM ViewModel + 观察者订阅。
//  【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)。
//

import CoreGraphics
import Foundation
import Observation

/// 【职责说明】：星图关系网协调器 ViewModel。
/// 【设计模式】：MVVM ViewModel。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
@Observable
public final class ConstellationGraphViewModel {
    public let campaignId: UUID
    private let container: AppContainer
    private var eventToken: EventSubscriptionToken?

    public private(set) var campaign: Campaign?
    public private(set) var npcs: [NPC] = []
    public private(set) var locations: [Location] = []
    public private(set) var quests: [Quest] = []
    public private(set) var items: [Item] = []
    public private(set) var factions: [Faction] = []

    public private(set) var snapshot = ConstellationGraphSnapshot()
    public var pinnedPositions: [UUID: (x: Double, y: Double)] = [:]

    public var allowedKinds: Set<WikiEntityKind> = Set(WikiEntityKind.allCases)
    public var allowedRelations: Set<EntityRelationKind> = Set(EntityRelationKind.allCases)
    public var includeWikiMentions: Bool = true
    public var includeSecretEdges: Bool = true
    public var focusFactionId: UUID? = nil
    public var focusCenterNodeId: UUID? = nil
    public var maxHopDistance: Int = 2
    public var searchKeyword: String = ""

    public var selectedNodeId: UUID? = nil
    public var highlightCycleNodes: Bool = true
    public var showEdgeLabels: Bool = true
    public var canvasScale: CGFloat = 1.0
    public var canvasOffset: CGSize = .zero

    public init(campaignId: UUID, focusEntityId: UUID? = nil, container: AppContainer) {
        self.campaignId = campaignId
        self.focusCenterNodeId = focusEntityId
        self.selectedNodeId = focusEntityId
        self.container = container
        reload()
        self.eventToken = container.eventBus.subscribe { [weak self] _ in
            self?.reload()
        }
    }

    public func reload() {
        do {
            self.campaign = try container.campaignRepository.fetchCampaign(id: campaignId)
            self.npcs = try container.npcRepository.fetchNPCs(campaignId: campaignId)
            self.locations = try container.locationRepository.fetchLocations(campaignId: campaignId)
            self.quests = try container.questRepository.fetchQuests(campaignId: campaignId)
            self.items = try container.itemRepository.fetchItems(campaignId: campaignId)
            self.factions = try container.factionRepository.fetchFactions(campaignId: campaignId)
            rebuildSnapshot()
        } catch {
            container.router.showToast("加载星图数据失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func rebuildSnapshot() {
        let filter = ConstellationGraphFilter(
            allowedKinds: allowedKinds,
            allowedRelations: allowedRelations,
            includeWikiMentions: includeWikiMentions,
            focusFactionId: focusFactionId,
            focusCenterNodeId: focusCenterNodeId,
            maxHopDistance: maxHopDistance,
            includeSecretEdges: includeSecretEdges,
            searchKeyword: searchKeyword
        )
        self.snapshot = ConstellationGraphBuilder.buildGraph(
            campaignId: campaignId,
            npcs: npcs,
            locations: locations,
            quests: quests,
            items: items,
            factions: factions,
            filter: filter,
            pinnedPositions: pinnedPositions
        )
        if let selected = selectedNodeId, !snapshot.nodes.contains(where: { $0.id == selected }) {
            selectedNodeId = nil
        }
    }

    public var selectedNode: ConstellationNode? {
        guard let id = selectedNodeId else { return nil }
        return snapshot.nodes.first(where: { $0.id == id })
    }

    public var selectedNodeEdges: [ConstellationEdge] {
        guard let id = selectedNodeId else { return [] }
        return snapshot.edges.filter { $0.sourceId == id || $0.targetId == id }
    }

    public func title(for nodeId: UUID) -> String {
        snapshot.nodes.first(where: { $0.id == nodeId })?.title ?? "未知节点"
    }

    public func toggleKind(_ kind: WikiEntityKind) {
        container.sensoryDispatcher.dispatch(.brassLatch)
        if allowedKinds.contains(kind) {
            if allowedKinds.count > 1 { allowedKinds.remove(kind) }
        } else {
            allowedKinds.insert(kind)
        }
        rebuildSnapshot()
    }

    public func toggleRelationFilter(_ kind: EntityRelationKind) {
        container.sensoryDispatcher.dispatch(.brassLatch)
        if allowedRelations.contains(kind) {
            if allowedRelations.count > 1 { allowedRelations.remove(kind) }
        } else {
            allowedRelations.insert(kind)
        }
        rebuildSnapshot()
    }

    public func setFactionFocus(_ factionId: UUID?) {
        container.sensoryDispatcher.dispatch(.brassLatch)
        focusFactionId = (focusFactionId == factionId) ? nil : factionId
        rebuildSnapshot()
    }

    public func focusOnSelectedNode() {
        guard let selectedNodeId else { return }
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        focusCenterNodeId = (focusCenterNodeId == selectedNodeId) ? nil : selectedNodeId
        rebuildSnapshot()
    }

    public func clearAllFilters() {
        container.sensoryDispatcher.dispatch(.brassLatch)
        allowedKinds = Set(WikiEntityKind.allCases)
        allowedRelations = Set(EntityRelationKind.allCases)
        includeWikiMentions = true
        includeSecretEdges = true
        focusFactionId = nil
        focusCenterNodeId = nil
        searchKeyword = ""
        pinnedPositions.removeAll()
        resetViewport()
        rebuildSnapshot()
    }

    public func pinNode(_ id: UUID, normalizedX: Double, normalizedY: Double) {
        pinnedPositions[id] = (normalizedX, normalizedY)
        rebuildSnapshot()
    }

    public func resetViewport() {
        canvasScale = 1.0
        canvasOffset = .zero
    }

    public func openSelectedEntityDetail() {
        guard let node = selectedNode else { return }
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        container.router.pushWikiEntry(campaignId: campaignId, kind: node.kind, entityId: node.id)
    }

    public func openEntityDetail(id: UUID) {
        guard let node = snapshot.nodes.first(where: { $0.id == id }) else { return }
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        container.router.pushWikiEntry(campaignId: campaignId, kind: node.kind, entityId: node.id)
    }
}
