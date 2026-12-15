//
//  WikiLinkParserAndIndexEngine.swift
//  LoomTable
//
//  【职责说明】：解析设定集正文与团务日志内的 `[[条目名]]` / `[[类型:条目名|别名]]` Wiki 双向链接语法，提供 `[[` 实时自动补全检测，并构建正向/反向/断链索引。
//  【设计模式】：无状态领域解析服务 + 倒排索引构建器。
//  【设计原则】：遵循单一职责原则 (SRP) 与纯函数可测试性原则。
//

import Foundation

/// 【职责说明】：描述输入编辑器末尾尚未闭合的 `[[` 自动补全上下文。
/// 【设计模式】：值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WikiAutocompleteTrigger: Sendable, Equatable {
    public let query: String
    public let preferredKind: WikiEntityKind?
    /// `[[` 在原字符串中的 UTF-16/Character 起始偏移
    public let bracketStartOffset: Int

    public init(query: String, preferredKind: WikiEntityKind?, bracketStartOffset: Int) {
        self.query = query
        self.preferredKind = preferredKind
        self.bracketStartOffset = bracketStartOffset
    }
}

/// 【职责说明】：Wiki 富文本渲染片段（普通文本或可点击引用胶囊）。
/// 【设计模式】：代数和类型片段 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum WikiRichTextSegment: Identifiable, Sendable, Equatable {
    case plain(id: UUID, text: String)
    case link(id: UUID, mention: WikiLinkMention, resolvedRef: WikiEntityRef?)

    public var id: UUID {
        switch self {
        case .plain(let id, _): return id
        case .link(let id, _, _): return id
        }
    }
}

/// 【职责说明】：双向链接解析、自动补全与对称正反向索引构建引擎。
/// 【设计模式】：无状态领域服务。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum WikiLinkParserAndIndexEngine {

    // MARK: - 1. 语法解析

    /// 【业务意图】：从任意文本中提取全部合法的 `[[...]]` 引用令牌（支持 `[[名称]]`、`[[类型:名称]]`、`[[名称|别名]]`）。
    public static func parseMentions(in text: String) -> [WikiLinkMention] {
        guard text.contains("[[") else { return [] }
        var mentions: [WikiLinkMention] = []
        let chars = Array(text)
        var i = 0
        let n = chars.count

        while i + 1 < n {
            if chars[i] == "[" && chars[i + 1] == "[" {
                let start = i
                var j = i + 2
                var foundClose = false
                while j + 1 < n {
                    if chars[j] == "]" && chars[j + 1] == "]" {
                        foundClose = true
                        break
                    }
                    if chars[j] == "[" && chars[j + 1] == "[" {
                        // 遇到嵌套未闭合的起始括号，放弃前一段
                        break
                    }
                    j += 1
                }
                if foundClose {
                    let inner = String(chars[(i + 2)..<j]).trimmingCharacters(in: .whitespacesAndNewlines)
                    if !inner.isEmpty && !inner.contains("\n") {
                        let rawToken = String(chars[start...(j + 1)])
                        if let parsed = parseInnerPayload(inner, rawToken: rawToken, start: start, length: (j + 2) - start) {
                            mentions.append(parsed)
                        }
                    }
                    i = j + 2
                    continue
                }
            }
            i += 1
        }
        return mentions
    }

    private static func parseInnerPayload(_ inner: String, rawToken: String, start: Int, length: Int) -> WikiLinkMention? {
        let pipeParts = inner.split(separator: "|", maxSplits: 1, omittingEmptySubsequences: false)
        let targetSide = String(pipeParts[0]).trimmingCharacters(in: .whitespacesAndNewlines)
        let aliasSide = pipeParts.count > 1
            ? String(pipeParts[1]).trimmingCharacters(in: .whitespacesAndNewlines)
            : ""

        var preferredKind: WikiEntityKind? = nil
        var targetTitle = targetSide

        if let colonIdx = targetSide.firstIndex(where: { $0 == ":" || $0 == "：" }) {
            let prefix = String(targetSide[..<colonIdx]).trimmingCharacters(in: .whitespacesAndNewlines)
            let rest = String(targetSide[targetSide.index(after: colonIdx)...]).trimmingCharacters(in: .whitespacesAndNewlines)
            if let matchedKind = WikiEntityKind.allCases.first(where: { kind in
                kind.linkPrefixes.contains { $0.caseInsensitiveCompare(prefix) == .orderedSame }
            }), !rest.isEmpty {
                preferredKind = matchedKind
                targetTitle = rest
            }
        }

        guard !targetTitle.isEmpty else { return nil }
        let display = aliasSide.isEmpty ? targetTitle : aliasSide
        return WikiLinkMention(
            rawToken: rawToken,
            targetTitle: targetTitle,
            displayAlias: display,
            preferredKind: preferredKind,
            rangeStart: start,
            rangeLength: length
        )
    }

    // MARK: - 2. `[[` 实时输入自动补全

    /// 【业务意图】：检查文本末尾是否存在未闭合的 `[[查询`，用于编辑框实时弹起 Wiki 条目选择器。
    public static func detectActiveAutocompleteQuery(in text: String) -> WikiAutocompleteTrigger? {
        guard let lastOpen = text.range(of: "[[", options: .backwards) else {
            return nil
        }
        let afterOpen = text[lastOpen.upperBound...]
        if afterOpen.contains("]]") || afterOpen.contains("\n") {
            return nil
        }
        let rawQuery = String(afterOpen)
        var preferredKind: WikiEntityKind? = nil
        var cleanQuery = rawQuery
        if let colonIdx = rawQuery.firstIndex(where: { $0 == ":" || $0 == "：" }) {
            let prefix = String(rawQuery[..<colonIdx]).trimmingCharacters(in: .whitespacesAndNewlines)
            let rest = String(rawQuery[rawQuery.index(after: colonIdx)...])
            if let matched = WikiEntityKind.allCases.first(where: { kind in
                kind.linkPrefixes.contains { $0.caseInsensitiveCompare(prefix) == .orderedSame }
            }) {
                preferredKind = matched
                cleanQuery = rest
            }
        }
        let offset = text.distance(from: text.startIndex, to: lastOpen.lowerBound)
        return WikiAutocompleteTrigger(
            query: cleanQuery.trimmingCharacters(in: .whitespaces),
            preferredKind: preferredKind,
            bracketStartOffset: offset
        )
    }

    /// 【业务意图】：将选中的条目写入文本，自动替换未闭合 `[[...` 或追加至末尾。
    public static func insertLinkToken(into text: String, selectedRef: WikiEntityRef, useKindPrefix: Bool = false) -> String {
        let token = useKindPrefix
            ? "[[\(selectedRef.kind.shortLabel):\(selectedRef.title)]]"
            : "[[\(selectedRef.title)]]"
        if let trigger = detectActiveAutocompleteQuery(in: text),
           let idx = text.index(text.startIndex, offsetBy: trigger.bracketStartOffset, limitedBy: text.endIndex) {
            let prefix = String(text[..<idx])
            return prefix + token
        }
        if text.isEmpty || text.hasSuffix(" ") || text.hasSuffix("\n") {
            return text + token
        }
        return text + " " + token
    }

    // MARK: - 3. 统一索引与双向链接构建

    /// 【业务意图】：将五类领域实体汇总为统一 `WikiEntityRef` 数组。
    public static func collectAllRefs(
        npcs: [NPC],
        locations: [Location],
        quests: [Quest],
        items: [Item],
        factions: [Faction]
    ) -> [WikiEntityRef] {
        var refs: [WikiEntityRef] = []
        refs.reserveCapacity(npcs.count + locations.count + quests.count + items.count + factions.count)

        for npc in npcs {
            refs.append(WikiEntityRef(
                id: npc.id,
                campaignId: npc.campaignId,
                kind: .npc,
                title: npc.name,
                subtitle: npc.titleOrRole.isEmpty ? npc.speciesOrOrigin : npc.titleOrRole,
                statusBadge: "\(npc.vitalStatus.displayName) · \(npc.disposition.displayName)",
                emblem: npc.emblem,
                accentHex: WikiEntityKind.npc.accentHex,
                tags: npc.tags,
                updatedAt: npc.updatedAt
            ))
        }
        for loc in locations {
            refs.append(WikiEntityRef(
                id: loc.id,
                campaignId: loc.campaignId,
                kind: .location,
                title: loc.name,
                subtitle: loc.regionSubtitle.isEmpty ? loc.scale.displayName : loc.regionSubtitle,
                statusBadge: "\(loc.wikiProfile.category.displayName) · 险度 \(loc.hazardRating)",
                emblem: loc.emblem,
                accentHex: WikiEntityKind.location.accentHex,
                tags: loc.tags,
                updatedAt: loc.updatedAt
            ))
        }
        for q in quests {
            refs.append(WikiEntityRef(
                id: q.id,
                campaignId: q.campaignId,
                kind: .quest,
                title: q.title,
                subtitle: q.category.displayName,
                statusBadge: q.status.displayName,
                emblem: .ancientScroll,
                accentHex: WikiEntityKind.quest.accentHex,
                tags: q.tags,
                updatedAt: q.updatedAt
            ))
        }
        for item in items {
            refs.append(WikiEntityRef(
                id: item.id,
                campaignId: item.campaignId,
                kind: .item,
                title: item.name,
                subtitle: "\(item.rarity.displayName) · \(item.category.displayName)",
                statusBadge: item.wikiProfile.holderLabel.isEmpty ? (item.isIdentified ? "已鉴定" : "未鉴定") : item.wikiProfile.holderLabel,
                emblem: .arcaneKey,
                accentHex: WikiEntityKind.item.accentHex,
                tags: item.tags,
                updatedAt: item.updatedAt
            ))
        }
        for faction in factions {
            refs.append(WikiEntityRef(
                id: faction.id,
                campaignId: faction.campaignId,
                kind: .faction,
                title: faction.name,
                subtitle: "影响力 \(faction.influenceTier) 阶",
                statusBadge: faction.reputationLabel,
                emblem: faction.emblem,
                accentHex: WikiEntityKind.faction.accentHex,
                tags: faction.tags,
                updatedAt: faction.updatedAt
            ))
        }
        return refs
    }

    /// 【业务意图】：根据标题与可选类型提示精确解析 `WikiEntityRef`。
    public static func resolveRef(
        title: String,
        preferredKind: WikiEntityKind? = nil,
        among refs: [WikiEntityRef]
    ) -> WikiEntityRef? {
        let needle = title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !needle.isEmpty else { return nil }
        if let preferredKind {
            if let exact = refs.first(where: { $0.kind == preferredKind && $0.title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == needle }) {
                return exact
            }
        }
        if let exactAny = refs.first(where: { $0.title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == needle }) {
            return exactAny
        }
        return nil
    }

    /// 【业务意图】：将富文本切分为可交互的普通文本与 `WikiEntityRef` 链接胶囊片段。
    public static func renderSegments(
        in text: String,
        refs: [WikiEntityRef]
    ) -> [WikiRichTextSegment] {
        let mentions = parseMentions(in: text)
        guard !mentions.isEmpty else {
            return text.isEmpty ? [] : [.plain(id: UUID(), text: text)]
        }

        let chars = Array(text)
        var segments: [WikiRichTextSegment] = []
        var cursor = 0

        for mention in mentions {
            if mention.rangeStart > cursor {
                let prefix = String(chars[cursor..<mention.rangeStart])
                if !prefix.isEmpty {
                    segments.append(.plain(id: UUID(), text: prefix))
                }
            }
            let resolved = resolveRef(title: mention.targetTitle, preferredKind: mention.preferredKind, among: refs)
            segments.append(.link(id: UUID(), mention: mention, resolvedRef: resolved))
            cursor = mention.rangeStart + mention.rangeLength
        }
        if cursor < chars.count {
            let tail = String(chars[cursor..<chars.count])
            if !tail.isEmpty {
                segments.append(.plain(id: UUID(), text: tail))
            }
        }
        return segments
    }

    /// 【业务意图】：构建指定战役的严格对称双向链接索引（同时整合 `[[语法]]` 与结构化外键引用）。
    public static func buildIndex(
        campaignId: UUID,
        npcs: [NPC],
        locations: [Location],
        quests: [Quest],
        items: [Item],
        factions: [Faction],
        sessions: [SessionLog] = [],
        chronicleEvents: [ChronicleEvent] = []
    ) -> WikiBidirectionalLinkIndex {
        let refs = collectAllRefs(npcs: npcs, locations: locations, quests: quests, items: items, factions: factions)
        let refsById = Dictionary(uniqueKeysWithValues: refs.map { ($0.id, $0) })

        var outgoing: [UUID: [WikiBacklinkRecord]] = [:]
        var incoming: [UUID: [WikiBacklinkRecord]] = [:]
        var unresolved: [WikiUnresolvedLinkRecord] = []
        var dedupKeys = Set<String>()

        func appendEdge(_ record: WikiBacklinkRecord) {
            let key = "\(record.sourceId.uuidString)->\(record.targetId.uuidString)|\(record.relationLabel)|\(record.isStructuralEdge)"
            guard dedupKeys.insert(key).inserted else { return }
            if record.sourceKind != nil {
                outgoing[record.sourceId, default: []].append(record)
            }
            incoming[record.targetId, default: []].append(record)
        }

        func scanText(
            _ text: String,
            sourceId: UUID,
            sourceKind: WikiEntityKind?,
            sourceDisplayKind: String,
            sourceTitle: String
        ) {
            for mention in parseMentions(in: text) {
                if let target = resolveRef(title: mention.targetTitle, preferredKind: mention.preferredKind, among: refs) {
                    guard target.id != sourceId else { continue }
                    let snippet = extractSnippet(around: mention, in: text)
                    appendEdge(WikiBacklinkRecord(
                        sourceId: sourceId,
                        sourceKind: sourceKind,
                        sourceDisplayKind: sourceDisplayKind,
                        sourceTitle: sourceTitle,
                        targetId: target.id,
                        targetKind: target.kind,
                        targetTitle: target.title,
                        relationLabel: "提及引用",
                        contextSnippet: snippet,
                        isStructuralEdge: false
                    ))
                } else {
                    unresolved.append(WikiUnresolvedLinkRecord(
                        sourceId: sourceId,
                        sourceTitle: sourceTitle,
                        missingTitle: mention.targetTitle,
                        preferredKind: mention.preferredKind
                    ))
                }
            }
        }

        // 1. 扫描 NPC 文本与结构化关联
        for npc in npcs {
            let texts = [
                npc.appearanceSummary,
                npc.voiceAndMannerisms,
                npc.publicGoals,
                npc.secretAgenda,
                npc.wikiProfile.personalityTraits,
                npc.wikiProfile.motivations,
                npc.wikiProfile.playerVisibleDescription,
                npc.wikiProfile.gmPrivateNotes
            ]
            for t in texts where !t.isEmpty {
                scanText(t, sourceId: npc.id, sourceKind: .npc, sourceDisplayKind: "NPC", sourceTitle: npc.name)
            }
            if let fid = npc.factionId, let fRef = refsById[fid] {
                appendEdge(WikiBacklinkRecord(sourceId: npc.id, sourceKind: .npc, sourceDisplayKind: "NPC", sourceTitle: npc.name, targetId: fid, targetKind: .faction, targetTitle: fRef.title, relationLabel: "隶属派系", contextSnippet: npc.titleOrRole, isStructuralEdge: true))
            }
            if let lid = npc.homeLocationId, let lRef = refsById[lid] {
                appendEdge(WikiBacklinkRecord(sourceId: npc.id, sourceKind: .npc, sourceDisplayKind: "NPC", sourceTitle: npc.name, targetId: lid, targetKind: .location, targetTitle: lRef.title, relationLabel: "常驻地点", contextSnippet: lRef.subtitle, isStructuralEdge: true))
            }
            for lid in npc.wikiProfile.linkedLocationIds {
                if let lRef = refsById[lid] {
                    appendEdge(WikiBacklinkRecord(sourceId: npc.id, sourceKind: .npc, sourceDisplayKind: "NPC", sourceTitle: npc.name, targetId: lid, targetKind: .location, targetTitle: lRef.title, relationLabel: "关联地点", isStructuralEdge: true))
                }
            }
            for qid in npc.wikiProfile.linkedQuestIds {
                if let qRef = refsById[qid] {
                    appendEdge(WikiBacklinkRecord(sourceId: npc.id, sourceKind: .npc, sourceDisplayKind: "NPC", sourceTitle: npc.name, targetId: qid, targetKind: .quest, targetTitle: qRef.title, relationLabel: "牵涉任务", isStructuralEdge: true))
                }
            }
            for iid in npc.wikiProfile.linkedItemIds {
                if let iRef = refsById[iid] {
                    appendEdge(WikiBacklinkRecord(sourceId: npc.id, sourceKind: .npc, sourceDisplayKind: "NPC", sourceTitle: npc.name, targetId: iid, targetKind: .item, targetTitle: iRef.title, relationLabel: "随身/关联器物", isStructuralEdge: true))
                }
            }
            for edge in npc.wikiProfile.relationships {
                if let targetRef = refsById[edge.targetEntityId] {
                    appendEdge(WikiBacklinkRecord(sourceId: npc.id, sourceKind: .npc, sourceDisplayKind: "NPC", sourceTitle: npc.name, targetId: targetRef.id, targetKind: targetRef.kind, targetTitle: targetRef.title, relationLabel: edge.relationKind.displayName, contextSnippet: edge.note, isStructuralEdge: true))
                }
            }
        }

        // 2. 扫描地点文本与结构化关联
        for loc in locations {
            let texts = [loc.summary, loc.sensoryAtmosphere, loc.gmSecrets, loc.wikiProfile.playerLoreNotes, loc.wikiProfile.dangerNotes]
            for t in texts where !t.isEmpty {
                scanText(t, sourceId: loc.id, sourceKind: .location, sourceDisplayKind: "地点", sourceTitle: loc.name)
            }
            for rumor in loc.wikiProfile.rumors {
                scanText(rumor.content, sourceId: loc.id, sourceKind: .location, sourceDisplayKind: "地点", sourceTitle: loc.name)
            }
            if let pid = loc.parentLocationId, let pRef = refsById[pid] {
                appendEdge(WikiBacklinkRecord(sourceId: loc.id, sourceKind: .location, sourceDisplayKind: "地点", sourceTitle: loc.name, targetId: pid, targetKind: .location, targetTitle: pRef.title, relationLabel: "所属上级疆域", isStructuralEdge: true))
            }
            if let fid = loc.controllingFactionId, let fRef = refsById[fid] {
                appendEdge(WikiBacklinkRecord(sourceId: loc.id, sourceKind: .location, sourceDisplayKind: "地点", sourceTitle: loc.name, targetId: fid, targetKind: .faction, targetTitle: fRef.title, relationLabel: "实际控制派系", isStructuralEdge: true))
            }
            for nid in loc.wikiProfile.residentNPCIds {
                if let nRef = refsById[nid] {
                    appendEdge(WikiBacklinkRecord(sourceId: loc.id, sourceKind: .location, sourceDisplayKind: "地点", sourceTitle: loc.name, targetId: nid, targetKind: .npc, targetTitle: nRef.title, relationLabel: "常驻人物", isStructuralEdge: true))
                }
            }
        }

        // 3. 扫描任务文本与结构化关联
        for q in quests {
            var texts = [q.summary, q.rewardSummary, q.failureConsequence, q.gmTwistNotes]
            texts.append(contentsOf: q.objectives.map(\.title))
            texts.append(contentsOf: q.wikiProfile.stages.map(\.detail))
            texts.append(contentsOf: q.wikiProfile.clues.map(\.summary))
            for t in texts where !t.isEmpty {
                scanText(t, sourceId: q.id, sourceKind: .quest, sourceDisplayKind: "任务", sourceTitle: q.title)
            }
            if let gid = q.giverNPCId, let gRef = refsById[gid] {
                appendEdge(WikiBacklinkRecord(sourceId: q.id, sourceKind: .quest, sourceDisplayKind: "任务", sourceTitle: q.title, targetId: gid, targetKind: .npc, targetTitle: gRef.title, relationLabel: "任务发布者", isStructuralEdge: true))
            }
            if let lid = q.primaryLocationId, let lRef = refsById[lid] {
                appendEdge(WikiBacklinkRecord(sourceId: q.id, sourceKind: .quest, sourceDisplayKind: "任务", sourceTitle: q.title, targetId: lid, targetKind: .location, targetTitle: lRef.title, relationLabel: "主发生地点", isStructuralEdge: true))
            }
            if let fid = q.wikiProfile.clientFactionId, let fRef = refsById[fid] {
                appendEdge(WikiBacklinkRecord(sourceId: q.id, sourceKind: .quest, sourceDisplayKind: "任务", sourceTitle: q.title, targetId: fid, targetKind: .faction, targetTitle: fRef.title, relationLabel: "委托派系", isStructuralEdge: true))
            }
            for nid in q.wikiProfile.relatedNPCIds {
                if let nRef = refsById[nid] {
                    appendEdge(WikiBacklinkRecord(sourceId: q.id, sourceKind: .quest, sourceDisplayKind: "任务", sourceTitle: q.title, targetId: nid, targetKind: .npc, targetTitle: nRef.title, relationLabel: "牵涉人物", isStructuralEdge: true))
                }
            }
            for lid in q.wikiProfile.relatedLocationIds {
                if let lRef = refsById[lid] {
                    appendEdge(WikiBacklinkRecord(sourceId: q.id, sourceKind: .quest, sourceDisplayKind: "任务", sourceTitle: q.title, targetId: lid, targetKind: .location, targetTitle: lRef.title, relationLabel: "涉及地点", isStructuralEdge: true))
                }
            }
            for iid in q.wikiProfile.relatedItemIds {
                if let iRef = refsById[iid] {
                    appendEdge(WikiBacklinkRecord(sourceId: q.id, sourceKind: .quest, sourceDisplayKind: "任务", sourceTitle: q.title, targetId: iid, targetKind: .item, targetTitle: iRef.title, relationLabel: "关键器物", isStructuralEdge: true))
                }
            }
        }

        // 4. 扫描物品文本与持有关联
        for item in items {
            let texts = [item.mechanicsSummary, item.loreDescription, item.gmHiddenProperties]
            for t in texts where !t.isEmpty {
                scanText(t, sourceId: item.id, sourceKind: .item, sourceDisplayKind: "物品", sourceTitle: item.name)
            }
            if let nid = item.ownerNPCId, let nRef = refsById[nid] {
                appendEdge(WikiBacklinkRecord(sourceId: item.id, sourceKind: .item, sourceDisplayKind: "物品", sourceTitle: item.name, targetId: nid, targetKind: .npc, targetTitle: nRef.title, relationLabel: "当前持有人", isStructuralEdge: true))
            }
            if let lid = item.storedLocationId, let lRef = refsById[lid] {
                appendEdge(WikiBacklinkRecord(sourceId: item.id, sourceKind: .item, sourceDisplayKind: "物品", sourceTitle: item.name, targetId: lid, targetKind: .location, targetTitle: lRef.title, relationLabel: "当前存放地", isStructuralEdge: true))
            }
            if let fid = item.wikiProfile.ownerFactionId, let fRef = refsById[fid] {
                appendEdge(WikiBacklinkRecord(sourceId: item.id, sourceKind: .item, sourceDisplayKind: "物品", sourceTitle: item.name, targetId: fid, targetKind: .faction, targetTitle: fRef.title, relationLabel: "所属派系库藏", isStructuralEdge: true))
            }
        }

        // 5. 扫描派系文本与领袖/总部/盟敌关联
        for faction in factions {
            let texts = [faction.publicAgenda, faction.hiddenAgenda, faction.wikiProfile.resourcesAndStrength]
            for t in texts where !t.isEmpty {
                scanText(t, sourceId: faction.id, sourceKind: .faction, sourceDisplayKind: "派系", sourceTitle: faction.name)
            }
            if let lid = faction.headquartersLocationId, let lRef = refsById[lid] {
                appendEdge(WikiBacklinkRecord(sourceId: faction.id, sourceKind: .faction, sourceDisplayKind: "派系", sourceTitle: faction.name, targetId: lid, targetKind: .location, targetTitle: lRef.title, relationLabel: "势力总部", isStructuralEdge: true))
            }
            if let leaderId = faction.leaderNPCId, let nRef = refsById[leaderId] {
                appendEdge(WikiBacklinkRecord(sourceId: faction.id, sourceKind: .faction, sourceDisplayKind: "派系", sourceTitle: faction.name, targetId: leaderId, targetKind: .npc, targetTitle: nRef.title, relationLabel: "派系首脑", isStructuralEdge: true))
            }
            for allyId in faction.allyFactionIds {
                if let fRef = refsById[allyId] {
                    appendEdge(WikiBacklinkRecord(sourceId: faction.id, sourceKind: .faction, sourceDisplayKind: "派系", sourceTitle: faction.name, targetId: allyId, targetKind: .faction, targetTitle: fRef.title, relationLabel: "盟友派系", isStructuralEdge: true))
                }
            }
            for rivalId in faction.rivalFactionIds {
                if let fRef = refsById[rivalId] {
                    appendEdge(WikiBacklinkRecord(sourceId: faction.id, sourceKind: .faction, sourceDisplayKind: "派系", sourceTitle: faction.name, targetId: rivalId, targetKind: .faction, targetTitle: fRef.title, relationLabel: "敌对竞争派系", isStructuralEdge: true))
                }
            }
        }

        // 6. 扫描团务日志与编年史文本引用（作为入站反向链接贡献者）
        for session in sessions {
            let texts = [session.summary, session.chronicleNotes, session.cliffhanger, session.gmSecretNotes]
            for t in texts where !t.isEmpty {
                scanText(t, sourceId: session.id, sourceKind: nil, sourceDisplayKind: "团务第\(session.sessionNumber)幕", sourceTitle: session.formattedHeadline)
            }
        }
        for event in chronicleEvents {
            let texts = [event.summary, event.gmSecretNote]
            for t in texts where !t.isEmpty {
                scanText(t, sourceId: event.id, sourceKind: nil, sourceDisplayKind: "编年史", sourceTitle: event.title)
            }
        }

        return WikiBidirectionalLinkIndex(
            campaignId: campaignId,
            refsById: refsById,
            outgoingByEntityId: outgoing,
            incomingByEntityId: incoming,
            unresolvedLinks: unresolved
        )
    }

    private static func extractSnippet(around mention: WikiLinkMention, in text: String) -> String {
        let chars = Array(text)
        let lo = max(0, mention.rangeStart - 18)
        let hi = min(chars.count, mention.rangeStart + mention.rangeLength + 18)
        let prefix = lo > 0 ? "…" : ""
        let suffix = hi < chars.count ? "…" : ""
        return prefix + String(chars[lo..<hi]).replacingOccurrences(of: "\n", with: " ") + suffix
    }
}
