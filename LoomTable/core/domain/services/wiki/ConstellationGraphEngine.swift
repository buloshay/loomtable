//
//  ConstellationGraphEngine.swift
//  LoomTable
//
//  【职责说明】：构建「星图关系网」拓扑模型，提供按类型/关系/派系/k-hop 邻域过滤、有向环检测（Tarjan SCC + DFS 环路径提取）、最短路径查找与确定性力导向星图布局。
//  【设计模式】：图构建器 (Builder) + 策略过滤 + 确定性物理力导向算法。
//  【设计原则】：遵循单一职责原则 (SRP)、零第三方依赖与纯函数并发安全 (Sendable)。
//

import Foundation

// MARK: - 1. 星图节点、连线与快照模型

/// 【职责说明】：星图关系网中的单个星座节点，包含规范化坐标、度数与所属派系着色信息。
/// 【设计模式】：不可变图节点值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ConstellationNode: Identifiable, Sendable, Equatable, Hashable {
    public let id: UUID
    public let kind: WikiEntityKind
    public let title: String
    public let subtitle: String
    public let emblem: ArcaneEmblem
    public let factionId: UUID?
    public let degree: Int
    public let accentHex: String
    public var normalizedX: Double
    public var normalizedY: Double
    public var isPinned: Bool
    public var isInCycle: Bool

    public init(
        id: UUID,
        kind: WikiEntityKind,
        title: String,
        subtitle: String,
        emblem: ArcaneEmblem,
        factionId: UUID? = nil,
        degree: Int = 0,
        accentHex: String,
        normalizedX: Double = 0.5,
        normalizedY: Double = 0.5,
        isPinned: Bool = false,
        isInCycle: Bool = false
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.subtitle = subtitle
        self.emblem = emblem
        self.factionId = factionId
        self.degree = degree
        self.accentHex = accentHex
        self.normalizedX = normalizedX
        self.normalizedY = normalizedY
        self.isPinned = isPinned
        self.isInCycle = isInCycle
    }
}

/// 【职责说明】：星图关系网中的单条星轨连线。
/// 【设计模式】：不可变图边值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ConstellationEdge: Identifiable, Sendable, Equatable, Hashable {
    public let id: UUID
    public let sourceId: UUID
    public let targetId: UUID
    public let relationKind: EntityRelationKind?
    public let label: String
    public let colorHex: String
    public let isDirected: Bool
    public let isDashed: Bool
    public let isSecret: Bool
    public let weight: Int

    public init(
        id: UUID = UUID(),
        sourceId: UUID,
        targetId: UUID,
        relationKind: EntityRelationKind? = nil,
        label: String,
        colorHex: String = "#C89B54",
        isDirected: Bool = true,
        isDashed: Bool = false,
        isSecret: Bool = false,
        weight: Int = 2
    ) {
        self.id = id
        self.sourceId = sourceId
        self.targetId = targetId
        self.relationKind = relationKind
        self.label = label
        self.colorHex = colorHex
        self.isDirected = isDirected
        self.isDashed = isDashed
        self.isSecret = isSecret
        self.weight = max(1, min(5, weight))
    }
}

/// 【职责说明】：星图关系网过滤配置（条目类型多选、关系语义、派系聚焦、秘密边开关、k-hop 局域视野）。
/// 【设计模式】：查询过滤器值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ConstellationGraphFilter: Sendable, Equatable {
    public var allowedKinds: Set<WikiEntityKind>
    public var allowedRelations: Set<EntityRelationKind>
    public var includeWikiMentions: Bool
    public var focusFactionId: UUID?
    public var focusCenterNodeId: UUID?
    public var maxHopDistance: Int
    public var includeSecretEdges: Bool
    public var searchKeyword: String

    public init(
        allowedKinds: Set<WikiEntityKind> = Set(WikiEntityKind.allCases),
        allowedRelations: Set<EntityRelationKind> = Set(EntityRelationKind.allCases),
        includeWikiMentions: Bool = true,
        focusFactionId: UUID? = nil,
        focusCenterNodeId: UUID? = nil,
        maxHopDistance: Int = 2,
        includeSecretEdges: Bool = true,
        searchKeyword: String = ""
    ) {
        self.allowedKinds = allowedKinds
        self.allowedRelations = allowedRelations
        self.includeWikiMentions = includeWikiMentions
        self.focusFactionId = focusFactionId
        self.focusCenterNodeId = focusCenterNodeId
        self.maxHopDistance = max(1, min(4, maxHopDistance))
        self.includeSecretEdges = includeSecretEdges
        self.searchKeyword = searchKeyword
    }
}

/// 【职责说明】：星图环检测与连通性诊断报告。
/// 【设计模式】：不可变分析结果 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ConstellationCycleReport: Sendable, Equatable {
    /// 检测到的唯一简单有向环路径列表（每条环以起始节点 ID 序列表示）
    public let directedCycles: [[UUID]]
    /// 大小 >= 2 的强连通分量（或存在自环的单点）
    public let stronglyConnectedComponents: [[UUID]]
    /// 参与任一有向环的节点集合
    public let cycleNodeIds: Set<UUID>
    /// 无任何连线的孤立节点集合
    public let isolatedNodeIds: Set<UUID>
    /// 无向连通分量数量
    public let connectedComponentCount: Int
    /// 按总度数倒序排列的前若干枢纽节点 ID
    public let topHubNodeIds: [UUID]

    public var hasCycles: Bool { !directedCycles.isEmpty }

    /// 初始化星图环检测与连通性诊断报告。
    public init(
        directedCycles: [[UUID]] = [],
        stronglyConnectedComponents: [[UUID]] = [],
        cycleNodeIds: Set<UUID> = [],
        isolatedNodeIds: Set<UUID> = [],
        connectedComponentCount: Int = 0,
        topHubNodeIds: [UUID] = []
    ) {
        self.directedCycles = directedCycles
        self.stronglyConnectedComponents = stronglyConnectedComponents
        self.cycleNodeIds = cycleNodeIds
        self.isolatedNodeIds = isolatedNodeIds
        self.connectedComponentCount = connectedComponentCount
        self.topHubNodeIds = topHubNodeIds
    }
}

/// 【职责说明】：完成构图、分析与布局后的完整不可变星图快照，可直接供 SwiftUI `Canvas` 无副作用消费。
/// 【设计模式】：快照值对象 (Snapshot DTO)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与 Swift 6 并发安全原则。
public struct ConstellationGraphSnapshot: Sendable, Equatable {
    public let nodes: [ConstellationNode]
    public let edges: [ConstellationEdge]
    public let cycleReport: ConstellationCycleReport

    public init(
        nodes: [ConstellationNode] = [],
        edges: [ConstellationEdge] = [],
        cycleReport: ConstellationCycleReport = ConstellationCycleReport(
            directedCycles: [],
            stronglyConnectedComponents: [],
            cycleNodeIds: [],
            isolatedNodeIds: [],
            connectedComponentCount: 0,
            topHubNodeIds: []
        )
    ) {
        self.nodes = nodes
        self.edges = edges
        self.cycleReport = cycleReport
    }
}

// MARK: - 2. 构图器

/// 【职责说明】：根据五类设定集实体、结构化外键、NPC 有向羁绊与文本 `[[双向链接]]` 构建可过滤星图快照。
/// 【设计模式】：建造者模式 (Builder)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum ConstellationGraphBuilder {

    /// 【业务意图】：构建指定战役的完整关系网并执行滤波、环检测与确定性力导向布局。
    public static func buildGraph(
        campaignId: UUID,
        npcs: [NPC],
        locations: [Location],
        quests: [Quest],
        items: [Item],
        factions: [Faction],
        filter: ConstellationGraphFilter = ConstellationGraphFilter(),
        pinnedPositions: [UUID: (x: Double, y: Double)] = [:]
    ) -> ConstellationGraphSnapshot {
        let linkIndex = WikiLinkParserAndIndexEngine.buildIndex(
            campaignId: campaignId,
            npcs: npcs,
            locations: locations,
            quests: quests,
            items: items,
            factions: factions
        )

        var factionOfEntity: [UUID: UUID] = [:]
        for npc in npcs { if let fid = npc.factionId { factionOfEntity[npc.id] = fid } }
        for loc in locations { if let fid = loc.controllingFactionId { factionOfEntity[loc.id] = fid } }
        for q in quests { if let fid = q.wikiProfile.clientFactionId { factionOfEntity[q.id] = fid } }
        for item in items { if let fid = item.wikiProfile.ownerFactionId { factionOfEntity[item.id] = fid } }
        for faction in factions { factionOfEntity[faction.id] = faction.id }

        // 1. 收集全量语义边
        var rawEdges: [ConstellationEdge] = []
        var edgeDedup = Set<String>()

        func addEdge(
            source: UUID,
            target: UUID,
            kind: EntityRelationKind?,
            label: String,
            colorHex: String? = nil,
            isDirected: Bool? = nil,
            isDashed: Bool? = nil,
            isSecret: Bool = false,
            weight: Int = 2
        ) {
            guard source != target else { return }
            guard linkIndex.refsById[source] != nil, linkIndex.refsById[target] != nil else { return }
            let key = "\(source.uuidString)->\(target.uuidString)|\(kind?.rawValue ?? "mention")|\(label)"
            guard edgeDedup.insert(key).inserted else { return }
            rawEdges.append(ConstellationEdge(
                sourceId: source,
                targetId: target,
                relationKind: kind,
                label: label,
                colorHex: colorHex ?? kind?.colorHex ?? "#C89B54",
                isDirected: isDirected ?? kind?.isDirected ?? true,
                isDashed: isDashed ?? kind?.isDashed ?? false,
                isSecret: isSecret,
                weight: weight
            ))
        }

        // NPC 有向羁绊 + 外键
        for npc in npcs {
            for rel in npc.wikiProfile.relationships {
                addEdge(
                    source: npc.id,
                    target: rel.targetEntityId,
                    kind: rel.relationKind,
                    label: rel.relationKind.displayName,
                    isSecret: rel.isSecretToPlayers,
                    weight: rel.intensity
                )
            }
            if let fid = npc.factionId {
                addEdge(source: npc.id, target: fid, kind: .memberOf, label: "隶属派系", weight: 3)
            }
            if let lid = npc.homeLocationId {
                addEdge(source: npc.id, target: lid, kind: .locatedAt, label: "常驻此地", weight: 2)
            }
            for lid in npc.wikiProfile.linkedLocationIds {
                addEdge(source: npc.id, target: lid, kind: .locatedAt, label: "活动区域", weight: 2)
            }
            for qid in npc.wikiProfile.linkedQuestIds {
                addEdge(source: npc.id, target: qid, kind: .triggers, label: "牵涉任务", weight: 2)
            }
            for iid in npc.wikiProfile.linkedItemIds {
                addEdge(source: npc.id, target: iid, kind: .possesses, label: "随身物证", weight: 2)
            }
        }

        // 地点关联
        for loc in locations {
            if let pid = loc.parentLocationId {
                addEdge(source: loc.id, target: pid, kind: .locatedAt, label: "下辖于", weight: 3)
            }
            if let fid = loc.controllingFactionId {
                addEdge(source: fid, target: loc.id, kind: .guards, label: "实控领地", weight: 3)
            }
            for nid in loc.wikiProfile.residentNPCIds {
                addEdge(source: nid, target: loc.id, kind: .locatedAt, label: "常驻居民", weight: 2)
            }
        }

        // 任务关联
        for q in quests {
            if let gid = q.giverNPCId {
                addEdge(source: gid, target: q.id, kind: .employer, label: "发布委托", weight: 3)
            }
            if let lid = q.primaryLocationId {
                addEdge(source: q.id, target: lid, kind: .locatedAt, label: "发生地", weight: 3)
            }
            if let fid = q.wikiProfile.clientFactionId {
                addEdge(source: fid, target: q.id, kind: .employer, label: "委任派系", weight: 3)
            }
            for nid in q.wikiProfile.relatedNPCIds {
                addEdge(source: q.id, target: nid, kind: .seeks, label: "关键人物", weight: 2)
            }
            for iid in q.wikiProfile.relatedItemIds {
                addEdge(source: q.id, target: iid, kind: .seeks, label: "目标物证", weight: 2)
            }
            for cqId in q.wikiProfile.chainedQuestIds {
                addEdge(source: q.id, target: cqId, kind: .triggers, label: "后续任务链", weight: 4)
            }
        }

        // 物品关联
        for item in items {
            if let nid = item.ownerNPCId {
                addEdge(source: nid, target: item.id, kind: .possesses, label: "持有", weight: 3)
            }
            if let lid = item.storedLocationId {
                addEdge(source: item.id, target: lid, kind: .locatedAt, label: "藏匿于", weight: 2)
            }
            if let fid = item.wikiProfile.ownerFactionId {
                addEdge(source: fid, target: item.id, kind: .possesses, label: "库藏遗物", weight: 2)
            }
        }

        // 派系关联
        for faction in factions {
            if let leaderId = faction.leaderNPCId {
                addEdge(source: leaderId, target: faction.id, kind: .memberOf, label: "统领派系", weight: 4)
            }
            if let hqId = faction.headquartersLocationId {
                addEdge(source: faction.id, target: hqId, kind: .locatedAt, label: "总舵驻地", weight: 4)
            }
            for allyId in faction.allyFactionIds {
                addEdge(source: faction.id, target: allyId, kind: .ally, label: "战略同盟", weight: 3)
            }
            for rivalId in faction.rivalFactionIds {
                addEdge(source: faction.id, target: rivalId, kind: .rival, label: "竞争宿敌", weight: 3)
            }
        }

        // 补充纯文本 `[[双向链接]]` 弱关联（不与结构化边冲突）
        if filter.includeWikiMentions {
            for (_, records) in linkIndex.outgoingByEntityId {
                for rec in records where !rec.isStructuralEdge {
                    addEdge(
                        source: rec.sourceId,
                        target: rec.targetId,
                        kind: nil,
                        label: "卷宗提及",
                        colorHex: "#B5BBD0",
                        isDirected: true,
                        isDashed: true,
                        isSecret: false,
                        weight: 1
                    )
                }
            }
        }

        // 2. 过滤节点与边
        let keyword = filter.searchKeyword.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var candidateNodeIds = Set(linkIndex.refsById.values.filter { ref in
            guard filter.allowedKinds.contains(ref.kind) else { return false }
            if let focusFaction = filter.focusFactionId {
                let belongs = factionOfEntity[ref.id] == focusFaction || ref.id == focusFaction
                // 允许与该派系有直接连线的节点一并保留，防止星图过于稀疏
                let touchesFaction = rawEdges.contains { edge in
                    (edge.sourceId == ref.id && (factionOfEntity[edge.targetId] == focusFaction || edge.targetId == focusFaction))
                        || (edge.targetId == ref.id && (factionOfEntity[edge.sourceId] == focusFaction || edge.sourceId == focusFaction))
                }
                if !belongs && !touchesFaction { return false }
            }
            if !keyword.isEmpty {
                let hay = "\(ref.title) \(ref.subtitle) \(ref.tags.joined(separator: " "))".lowercased()
                if !hay.contains(keyword) { return false }
            }
            return true
        }.map(\.id))

        var filteredEdges = rawEdges.filter { edge in
            if !filter.includeSecretEdges && edge.isSecret { return false }
            if let rKind = edge.relationKind, !filter.allowedRelations.contains(rKind) { return false }
            return candidateNodeIds.contains(edge.sourceId) && candidateNodeIds.contains(edge.targetId)
        }

        // k-hop 局部聚焦
        if let centerId = filter.focusCenterNodeId, candidateNodeIds.contains(centerId) {
            let kHopIds = ConstellationGraphAnalyzer.kHopNeighborhood(
                from: centerId,
                maxHops: filter.maxHopDistance,
                edges: filteredEdges
            )
            candidateNodeIds = candidateNodeIds.intersection(kHopIds)
            filteredEdges = filteredEdges.filter {
                candidateNodeIds.contains($0.sourceId) && candidateNodeIds.contains($0.targetId)
            }
        }

        // 3. 环检测与度数计算
        let orderedNodeIds = candidateNodeIds.sorted { lhs, rhs in
            let lTitle = linkIndex.refsById[lhs]?.title ?? ""
            let rTitle = linkIndex.refsById[rhs]?.title ?? ""
            return lTitle < rTitle
        }
        let report = ConstellationGraphAnalyzer.analyze(nodeIds: orderedNodeIds, edges: filteredEdges)

        var degreeMap: [UUID: Int] = [:]
        for edge in filteredEdges {
            degreeMap[edge.sourceId, default: 0] += 1
            degreeMap[edge.targetId, default: 0] += 1
        }

        var nodes: [ConstellationNode] = orderedNodeIds.compactMap { id in
            guard let ref = linkIndex.refsById[id] else { return nil }
            let pinned = pinnedPositions[id]
            return ConstellationNode(
                id: id,
                kind: ref.kind,
                title: ref.title,
                subtitle: ref.subtitle,
                emblem: ref.emblem,
                factionId: factionOfEntity[id],
                degree: degreeMap[id, default: 0],
                accentHex: ref.accentHex,
                normalizedX: pinned?.x ?? 0.5,
                normalizedY: pinned?.y ?? 0.5,
                isPinned: pinned != nil,
                isInCycle: report.cycleNodeIds.contains(id)
            )
        }

        // 4. 确定性力导向星图布局
        nodes = ConstellationForceLayoutEngine.layout(nodes: nodes, edges: filteredEdges)

        return ConstellationGraphSnapshot(nodes: nodes, edges: filteredEdges, cycleReport: report)
    }
}

// MARK: - 3. 拓扑分析与环检测引擎

/// 【职责说明】：提供图拓扑诊断能力：Tarjan 有向强连通分量、简单有向环枚举与去重、无向连通分量、k-hop 邻域与 BFS 最短路径。
/// 【设计模式】：纯函数算法工具。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum ConstellationGraphAnalyzer {

    /// 【业务意图】：计算完整图的环检测报告与拓扑指标（无向边亦展开为双向邻接参与环判定时仅针对有向语义边，或通过 `directedOnly` 控制）。
    public static func analyze(
        nodeIds: [UUID],
        edges: [ConstellationEdge],
        treatUndirectedAsBidirectional: Bool = false
    ) -> ConstellationCycleReport {
        let nodeSet = Set(nodeIds)
        var directedAdj: [UUID: [UUID]] = [:]
        var undirectedAdj: [UUID: Set<UUID>] = [:]
        var degreeMap: [UUID: Int] = [:]

        for id in nodeIds {
            directedAdj[id] = []
            undirectedAdj[id] = []
        }

        for edge in edges {
            guard nodeSet.contains(edge.sourceId), nodeSet.contains(edge.targetId) else { continue }
            directedAdj[edge.sourceId, default: []].append(edge.targetId)
            if !edge.isDirected && treatUndirectedAsBidirectional {
                directedAdj[edge.targetId, default: []].append(edge.sourceId)
            }
            undirectedAdj[edge.sourceId, default: []].insert(edge.targetId)
            undirectedAdj[edge.targetId, default: []].insert(edge.sourceId)
            degreeMap[edge.sourceId, default: 0] += 1
            degreeMap[edge.targetId, default: 0] += 1
        }

        // Tarjan 强连通分量
        let sccs = tarjanSCC(nodeIds: nodeIds, adj: directedAdj)
        let nonTrivialSCCs = sccs.filter { comp in
            if comp.count > 1 { return true }
            if let only = comp.first {
                return directedAdj[only]?.contains(only) ?? false
            }
            return false
        }

        // 从非平凡强连通分量内部提取规范化简单有向环（限制上限防止超稠密图爆炸）
        var cycles: [[UUID]] = []
        var cycleSignatureSet = Set<String>()
        var cycleNodeIds = Set<UUID>()

        for comp in nonTrivialSCCs {
            let compSet = Set(comp)
            cycleNodeIds.formUnion(compSet)
            for start in comp {
                var path: [UUID] = [start]
                var inPath = Set<UUID>([start])
                dfsExtractCycles(
                    current: start,
                    start: start,
                    compSet: compSet,
                    adj: directedAdj,
                    path: &path,
                    inPath: &inPath,
                    cycles: &cycles,
                    signatures: &cycleSignatureSet,
                    maxCycles: 24
                )
                if cycles.count >= 24 { break }
            }
        }

        // 无向连通分量数与孤立点
        var visited = Set<UUID>()
        var compCount = 0
        for id in nodeIds where !visited.contains(id) {
            compCount += 1
            var queue = [id]
            visited.insert(id)
            while !queue.isEmpty {
                let u = queue.removeFirst()
                for v in undirectedAdj[u] ?? [] where !visited.contains(v) {
                    visited.insert(v)
                    queue.append(v)
                }
            }
        }

        let isolated = Set(nodeIds.filter { (degreeMap[$0] ?? 0) == 0 })
        let topHubs = nodeIds
            .filter { (degreeMap[$0] ?? 0) > 0 }
            .sorted { (degreeMap[$0] ?? 0) > (degreeMap[$1] ?? 0) }
            .prefix(5)

        return ConstellationCycleReport(
            directedCycles: cycles,
            stronglyConnectedComponents: nonTrivialSCCs,
            cycleNodeIds: cycleNodeIds,
            isolatedNodeIds: isolated,
            connectedComponentCount: compCount,
            topHubNodeIds: Array(topHubs)
        )
    }

    private static func tarjanSCC(nodeIds: [UUID], adj: [UUID: [UUID]]) -> [[UUID]] {
        var index = 0
        var indices: [UUID: Int] = [:]
        var lowlink: [UUID: Int] = [:]
        var onStack = Set<UUID>()
        var stack: [UUID] = []
        var result: [[UUID]] = []

        func strongConnect(_ v: UUID) {
            indices[v] = index
            lowlink[v] = index
            index += 1
            stack.append(v)
            onStack.insert(v)

            for w in adj[v] ?? [] {
                if indices[w] == nil {
                    strongConnect(w)
                    lowlink[v] = min(lowlink[v]!, lowlink[w]!)
                } else if onStack.contains(w) {
                    lowlink[v] = min(lowlink[v]!, indices[w]!)
                }
            }

            if lowlink[v] == indices[v] {
                var component: [UUID] = []
                while let w = stack.popLast() {
                    onStack.remove(w)
                    component.append(w)
                    if w == v { break }
                }
                result.append(component)
            }
        }

        for id in nodeIds where indices[id] == nil {
            strongConnect(id)
        }
        return result
    }

    private static func dfsExtractCycles(
        current: UUID,
        start: UUID,
        compSet: Set<UUID>,
        adj: [UUID: [UUID]],
        path: inout [UUID],
        inPath: inout Set<UUID>,
        cycles: inout [[UUID]],
        signatures: inout Set<String>,
        maxCycles: Int
    ) {
        guard cycles.count < maxCycles, path.count <= 8 else { return }
        for next in adj[current] ?? [] where compSet.contains(next) {
            if next == start && path.count >= 2 {
                let normalized = canonicalCycle(path)
                let sig = normalized.map(\.uuidString).joined(separator: "->")
                if signatures.insert(sig).inserted {
                    cycles.append(normalized)
                }
            } else if !inPath.contains(next) && next.uuidString > start.uuidString {
                path.append(next)
                inPath.insert(next)
                dfsExtractCycles(
                    current: next,
                    start: start,
                    compSet: compSet,
                    adj: adj,
                    path: &path,
                    inPath: &inPath,
                    cycles: &cycles,
                    signatures: &signatures,
                    maxCycles: maxCycles
                )
                inPath.remove(next)
                path.removeLast()
            }
        }
    }

    private static func canonicalCycle(_ cycle: [UUID]) -> [UUID] {
        guard let minIdx = cycle.indices.min(by: { cycle[$0].uuidString < cycle[$1].uuidString }) else {
            return cycle
        }
        return Array(cycle[minIdx...] + cycle[..<minIdx])
    }

    /// 【业务意图】：计算从起始节点出发不超过 `maxHops` 步的无向邻域节点集合。
    public static func kHopNeighborhood(
        from startId: UUID,
        maxHops: Int,
        edges: [ConstellationEdge]
    ) -> Set<UUID> {
        var adj: [UUID: Set<UUID>] = [:]
        for edge in edges {
            adj[edge.sourceId, default: []].insert(edge.targetId)
            adj[edge.targetId, default: []].insert(edge.sourceId)
        }
        var visited = Set<UUID>([startId])
        var queue: [(UUID, Int)] = [(startId, 0)]
        while !queue.isEmpty {
            let (node, dist) = queue.removeFirst()
            if dist >= maxHops { continue }
            for nxt in adj[node] ?? [] where !visited.contains(nxt) {
                visited.insert(nxt)
                queue.append((nxt, dist + 1))
            }
        }
        return visited
    }

    /// 【业务意图】：在无向视角下查找两条目之间最短关联路径。
    public static func shortestPath(
        from startId: UUID,
        to goalId: UUID,
        edges: [ConstellationEdge]
    ) -> [UUID]? {
        if startId == goalId { return [startId] }
        var adj: [UUID: Set<UUID>] = [:]
        for edge in edges {
            adj[edge.sourceId, default: []].insert(edge.targetId)
            adj[edge.targetId, default: []].insert(edge.sourceId)
        }
        var parent: [UUID: UUID] = [:]
        var visited = Set<UUID>([startId])
        var queue: [UUID] = [startId]

        while !queue.isEmpty {
            let current = queue.removeFirst()
            if current == goalId {
                var path: [UUID] = [goalId]
                var trace = goalId
                while let p = parent[trace] {
                    path.append(p)
                    trace = p
                }
                return path.reversed()
            }
            for nxt in adj[current] ?? [] where !visited.contains(nxt) {
                visited.insert(nxt)
                parent[nxt] = current
                queue.append(nxt)
            }
        }
        return nil
    }
}

// MARK: - 4. 确定性力导向星图布局引擎

/// 【职责说明】：执行确定性初始排布 + 迭代力导向（库仑斥力 + 弹簧引力 + 向心引力）生成无重叠星图归一化坐标 [0.08, 0.92]。
/// 【设计模式】：纯数学仿真算法。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum ConstellationForceLayoutEngine {

    public static func layout(
        nodes: [ConstellationNode],
        edges: [ConstellationEdge],
        iterations: Int = 95
    ) -> [ConstellationNode] {
        guard !nodes.isEmpty else { return [] }
        if nodes.count == 1 {
            var single = nodes
            if !single[0].isPinned {
                single[0].normalizedX = 0.5
                single[0].normalizedY = 0.5
            }
            return single
        }

        let count = nodes.count
        var posX = [Double](repeating: 0.5, count: count)
        var posY = [Double](repeating: 0.5, count: count)
        var velX = [Double](repeating: 0, count: count)
        var velY = [Double](repeating: 0, count: count)

        let idToIndex = Dictionary(uniqueKeysWithValues: nodes.enumerated().map { ($0.element.id, $0.offset) })

        // 按类型分象限轨道做确定性初始化，避免随机抖动
        for (idx, node) in nodes.enumerated() {
            if node.isPinned {
                posX[idx] = clamp(node.normalizedX)
                posY[idx] = clamp(node.normalizedY)
            } else {
                let kindSector = Double(WikiEntityKind.allCases.firstIndex(of: node.kind) ?? 0) * (.pi * 2.0 / 5.0)
                let localAngle = kindSector + Double(idx) * 0.61803398875 * 1.4
                let radius = 0.22 + 0.14 * Double((idx % 3)) / 2.0
                posX[idx] = clamp(0.5 + cos(localAngle) * radius)
                posY[idx] = clamp(0.5 + sin(localAngle) * radius)
            }
        }

        let repulsionK = 0.011 / sqrt(Double(max(2, count)))
        let idealLength = max(0.16, min(0.32, 0.72 / sqrt(Double(count))))
        let springK = 0.14
        let centerGravity = 0.032
        let damping = 0.78

        for _ in 0..<iterations {
            var forceX = [Double](repeating: 0, count: count)
            var forceY = [Double](repeating: 0, count: count)

            // 1. 节点间库仑斥力
            for i in 0..<count {
                for j in (i + 1)..<count {
                    let dx = posX[i] - posX[j]
                    let dy = posY[i] - posY[j]
                    let distSq = max(0.0009, dx * dx + dy * dy)
                    let dist = sqrt(distSq)
                    let f = repulsionK / distSq
                    let fx = (dx / dist) * f
                    let fy = (dy / dist) * f
                    forceX[i] += fx
                    forceY[i] += fy
                    forceX[j] -= fx
                    forceY[j] -= fy
                }
            }

            // 2. 连线胡克弹簧引力
            for edge in edges {
                guard let u = idToIndex[edge.sourceId], let v = idToIndex[edge.targetId] else { continue }
                let dx = posX[v] - posX[u]
                let dy = posY[v] - posY[u]
                let dist = max(0.001, sqrt(dx * dx + dy * dy))
                let displacement = dist - idealLength
                let f = springK * displacement * (0.8 + 0.12 * Double(edge.weight))
                let fx = (dx / dist) * f
                let fy = (dy / dist) * f
                forceX[u] += fx
                forceY[u] += fy
                forceX[v] -= fx
                forceY[v] -= fy
            }

            // 3. 向心约束 + 步长积分
            for i in 0..<count where !nodes[i].isPinned {
                forceX[i] += (0.5 - posX[i]) * centerGravity
                forceY[i] += (0.5 - posY[i]) * centerGravity

                velX[i] = (velX[i] + forceX[i]) * damping
                velY[i] = (velY[i] + forceY[i]) * damping

                let stepLimit = 0.035
                velX[i] = max(-stepLimit, min(stepLimit, velX[i]))
                velY[i] = max(-stepLimit, min(stepLimit, velY[i]))

                posX[i] = clamp(posX[i] + velX[i])
                posY[i] = clamp(posY[i] + velY[i])
            }
        }

        // 对非钉定节点执行边界居中拉伸，充分利用星图画布空间
        let unpinnedIndices = nodes.indices.filter { !nodes[$0].isPinned }
        if unpinnedIndices.count >= 3 {
            let minX = unpinnedIndices.map { posX[$0] }.min() ?? 0.2
            let maxX = unpinnedIndices.map { posX[$0] }.max() ?? 0.8
            let minY = unpinnedIndices.map { posY[$0] }.min() ?? 0.2
            let maxY = unpinnedIndices.map { posY[$0] }.max() ?? 0.8
            let spanX = maxX - minX
            let spanY = maxY - minY
            if spanX > 0.05 {
                for i in unpinnedIndices {
                    posX[i] = 0.12 + ((posX[i] - minX) / spanX) * 0.76
                }
            }
            if spanY > 0.05 {
                for i in unpinnedIndices {
                    posY[i] = 0.14 + ((posY[i] - minY) / spanY) * 0.72
                }
            }
        }

        var output = nodes
        for i in output.indices where !output[i].isPinned {
            output[i].normalizedX = clamp(posX[i])
            output[i].normalizedY = clamp(posY[i])
        }
        return output
    }

    private static func clamp(_ value: Double) -> Double {
        guard value.isFinite else { return 0.5 }
        return max(0.08, min(0.92, value))
    }
}
