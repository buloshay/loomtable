//
//  WikiGraphAndLinksTests.swift
//  LoomTableTests
//
//  【职责说明】：验证星图关系网构建（过滤/k-hop/最短路/力导向有限性）、Tarjan 有向环检测与 Wiki `[[双向链接]]` 解析/补全/正反向对称一致性。
//  【设计模式】：Swift Testing 单元测试套件。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import Foundation
import Testing
@testable import LoomTable

@Suite("星图关系网、有向环检测与双向链接索引测试")
struct WikiGraphAndLinksTests {

    // MARK: - 1. 双向链接语法解析与实时 `[[` 补全

    @Test("WikiLinkParser 支持基础、类型前缀、别名与中文标点语法并正确忽略空括号")
    func testWikiLinkParsingAndAutocomplete() {
        let sample = "在 [[雾港鱼灯广场]] 见到了 [[NPC:老钟匠布伦南]]，并拿到了 [[黄铜潮汐六分仪|旧六分仪]]，忽略 [[]] 与 [[换行\n断开]]。"
        let mentions = WikiLinkParserAndIndexEngine.parseMentions(in: sample)
        #expect(mentions.count == 3)

        #expect(mentions[0].targetTitle == "雾港鱼灯广场")
        #expect(mentions[0].displayAlias == "雾港鱼灯广场")
        #expect(mentions[0].preferredKind == nil)

        #expect(mentions[1].targetTitle == "老钟匠布伦南")
        #expect(mentions[1].preferredKind == .npc)

        #expect(mentions[2].targetTitle == "黄铜潮汐六分仪")
        #expect(mentions[2].displayAlias == "旧六分仪")

        // 实时 `[[` 自动补全检测与替换插入
        let editing1 = "前往 [[地点:外礁"
        let trigger1 = WikiLinkParserAndIndexEngine.detectActiveAutocompleteQuery(in: editing1)
        #expect(trigger1 != nil)
        #expect(trigger1?.preferredKind == .location)
        #expect(trigger1?.query == "外礁")

        let ref = WikiEntityRef(id: UUID(), campaignId: UUID(), kind: .location, title: "外礁第三星钟塔")
        let replaced = WikiLinkParserAndIndexEngine.insertLinkToken(into: editing1, selectedRef: ref)
        #expect(replaced == "前往 [[外礁第三星钟塔]]")

        let closedText = "已经闭合 [[雾港鱼灯广场]] 的文本"
        #expect(WikiLinkParserAndIndexEngine.detectActiveAutocompleteQuery(in: closedText) == nil)
    }

    @Test("双向链接索引满足正向链接与反向链接严格对称一致性，并精确报告断链")
    func testBidirectionalLinkSymmetryAndUnresolvedDetection() {
        let cid = UUID()
        let npcA = NPC(
            campaignId: cid,
            name: "林默",
            wikiProfile: NPCWikiProfile(
                playerVisibleDescription: "常驻 [[雾港码头]]，正调查 [[不存在的幽灵船]]。"
            )
        )
        let locB = Location(campaignId: cid, name: "雾港码头")
        let questC = Quest(
            campaignId: cid,
            title: "钟塔失窃案",
            giverNPCId: npcA.id,
            primaryLocationId: locB.id,
            summary: "委托 [[林默]] 前往 [[雾港码头]]。"
        )
        let session = SessionLog(
            campaignId: cid,
            sessionNumber: 1,
            title: "初入雾港",
            summary: "众人拜访了 [[林默]]。"
        )

        let index = WikiLinkParserAndIndexEngine.buildIndex(
            campaignId: cid,
            npcs: [npcA],
            locations: [locB],
            quests: [questC],
            items: [],
            factions: [],
            sessions: [session]
        )

        // 正向与反向严格对称
        for (sourceId, outRecords) in index.outgoingByEntityId {
            for rec in outRecords {
                let targetIncoming = index.incoming(for: rec.targetId)
                #expect(targetIncoming.contains { $0.sourceId == sourceId && $0.relationLabel == rec.relationLabel })
            }
        }

        // 林默应收到来自 Quest 和 Session 的反向链接
        let npcIncoming = index.incoming(for: npcA.id)
        #expect(npcIncoming.contains { $0.sourceId == questC.id })
        #expect(npcIncoming.contains { $0.sourceId == session.id })

        // 断链检测
        #expect(index.unresolvedLinks.count == 1)
        #expect(index.unresolvedLinks.first?.missingTitle == "不存在的幽灵船")
    }

    // MARK: - 2. 有向环检测与星图拓扑分析

    @Test("ConstellationGraphAnalyzer 精确检测 2 节点环与 3 节点有向环且对 DAG 返回无环")
    func testDirectedCycleDetectionAndDAG() {
        let a = UUID()
        let b = UUID()
        let c = UUID()
        let d = UUID()

        // 1. 构造有向无环图 (DAG): A -> B -> C, A -> D
        let dagEdges = [
            ConstellationEdge(sourceId: a, targetId: b, label: "引导", isDirected: true),
            ConstellationEdge(sourceId: b, targetId: c, label: "引导", isDirected: true),
            ConstellationEdge(sourceId: a, targetId: d, label: "同僚", isDirected: true)
        ]
        let dagReport = ConstellationGraphAnalyzer.analyze(nodeIds: [a, b, c, d], edges: dagEdges)
        #expect(dagReport.hasCycles == false)
        #expect(dagReport.directedCycles.isEmpty)
        #expect(dagReport.connectedComponentCount == 1)
        #expect(dagReport.isolatedNodeIds.isEmpty)

        // 2. 构造 3 节点有向环 (A -> B -> C -> A) + 孤立点 D
        let cycleEdges = [
            ConstellationEdge(sourceId: a, targetId: b, label: "怀疑", isDirected: true),
            ConstellationEdge(sourceId: b, targetId: c, label: "利用", isDirected: true),
            ConstellationEdge(sourceId: c, targetId: a, label: "勒索", isDirected: true)
        ]
        let cycleReport = ConstellationGraphAnalyzer.analyze(nodeIds: [a, b, c, d], edges: cycleEdges)
        #expect(cycleReport.hasCycles == true)
        #expect(cycleReport.directedCycles.count == 1)
        #expect(cycleReport.cycleNodeIds == Set([a, b, c]))
        #expect(cycleReport.isolatedNodeIds == Set([d]))
        #expect(cycleReport.connectedComponentCount == 2)

        // 3. 构造 2 节点互指环 (A <-> B)
        let pairCycleEdges = [
            ConstellationEdge(sourceId: a, targetId: b, label: "债务", isDirected: true),
            ConstellationEdge(sourceId: b, targetId: a, label: "制衡", isDirected: true)
        ]
        let pairReport = ConstellationGraphAnalyzer.analyze(nodeIds: [a, b], edges: pairCycleEdges)
        #expect(pairReport.hasCycles == true)
        #expect(pairReport.directedCycles.count == 1)
        #expect(pairReport.directedCycles.first?.count == 2)
    }

    @Test("ConstellationGraphBuilder 支持 k-hop 局部聚焦、类型过滤与力导向坐标有限性")
    func testConstellationGraphBuilderFilteringAndLayoutBounds() {
        let bundle = OriginalSampleAtlasFactory.makeSampleBundle()
        let cid = bundle.campaign.id

        // 全图构建
        let full = ConstellationGraphBuilder.buildGraph(
            campaignId: cid,
            npcs: bundle.npcs,
            locations: bundle.locations,
            quests: bundle.quests,
            items: bundle.items,
            factions: bundle.factions
        )
        #expect(full.nodes.count == 11) // 3 NPC + 2 Loc + 2 Quest + 2 Item + 2 Faction
        #expect(!full.edges.isEmpty)
        for node in full.nodes {
            #expect(node.normalizedX.isFinite && node.normalizedX >= 0.08 && node.normalizedX <= 0.92)
            #expect(node.normalizedY.isFinite && node.normalizedY >= 0.08 && node.normalizedY <= 0.92)
        }

        // 类型过滤：仅看 NPC 与派系
        let npcFactionOnly = ConstellationGraphBuilder.buildGraph(
            campaignId: cid,
            npcs: bundle.npcs,
            locations: bundle.locations,
            quests: bundle.quests,
            items: bundle.items,
            factions: bundle.factions,
            filter: ConstellationGraphFilter(allowedKinds: [.npc, .faction])
        )
        #expect(npcFactionOnly.nodes.count == 5)
        #expect(npcFactionOnly.nodes.allSatisfy { $0.kind == .npc || $0.kind == .faction })

        // k-hop 邻域与最短路
        let clockmaker = bundle.npcs.first { $0.name == "老钟匠布伦南" }!
        let oneHop = ConstellationGraphAnalyzer.kHopNeighborhood(from: clockmaker.id, maxHops: 1, edges: full.edges)
        #expect(oneHop.contains(clockmaker.id))
        #expect(oneHop.count >= 2)

        let merchant = bundle.npcs.first { $0.name == "卡蜜拉·盐冠" }!
        let path = ConstellationGraphAnalyzer.shortestPath(from: clockmaker.id, to: merchant.id, edges: full.edges)
        #expect(path != nil)
        #expect(path?.first == clockmaker.id)
        #expect(path?.last == merchant.id)
    }
}
