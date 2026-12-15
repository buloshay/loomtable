//
//  AtlasGlobalSearchEngine.swift
//  LoomTable
//
//  【职责说明】：实现跨五类 Wiki 条目、团务日志、战斗遭遇与编年史大事记的全站多字段加权相关性检索引擎。
//  【设计模式】：无状态检索与评分服务 (Query Evaluator)。
//  【设计原则】：遵循单一职责原则 (SRP) 与迪米特法则 (LoD)。
//

import Foundation

/// 【职责说明】：承载全站搜索源数据集的无副作用值快照。
/// 【设计模式】：输入聚合 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct AtlasSearchCorpus: Sendable {
    public let campaigns: [Campaign]
    public let npcs: [NPC]
    public let locations: [Location]
    public let quests: [Quest]
    public let items: [Item]
    public let factions: [Faction]
    public let sessions: [SessionLog]
    public let encounters: [CombatEncounter]
    public let chronicleEvents: [ChronicleEvent]

    public init(
        campaigns: [Campaign] = [],
        npcs: [NPC] = [],
        locations: [Location] = [],
        quests: [Quest] = [],
        items: [Item] = [],
        factions: [Faction] = [],
        sessions: [SessionLog] = [],
        encounters: [CombatEncounter] = [],
        chronicleEvents: [ChronicleEvent] = []
    ) {
        self.campaigns = campaigns
        self.npcs = npcs
        self.locations = locations
        self.quests = quests
        self.items = items
        self.factions = factions
        self.sessions = sessions
        self.encounters = encounters
        self.chronicleEvents = chronicleEvents
    }
}

/// 【职责说明】：全站加权全文检索引擎（支持分面过滤、多关键词分词与命中片段截取）。
/// 【设计模式】：无状态领域服务。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum AtlasGlobalSearchEngine {

    private struct SearchableDocument {
        let id: UUID
        let campaignId: UUID
        let campaignTitle: String
        let kind: AtlasSearchResultKind
        let title: String
        let subtitle: String
        let statusLabel: String
        let publicBody: String
        let secretBody: String
        let tags: [String]
        let updatedAt: Date
    }

    /// 【业务意图】：执行跨全库全文与分面检索，按相关性得分降序（同分按更新时间倒序）输出命中列表。
    public static func search(
        corpus: AtlasSearchCorpus,
        filter: AtlasSearchFilter
    ) -> [AtlasSearchHit] {
        let campaignTitles = Dictionary(uniqueKeysWithValues: corpus.campaigns.map { ($0.id, $0.title) })
        let docs = buildDocuments(from: corpus, campaignTitles: campaignTitles)
        let tokens = filter.query
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .split { $0.isWhitespace }
            .map(String.init)
        let statusNeedle = filter.statusKeyword.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        var hits: [AtlasSearchHit] = []
        for doc in docs {
            guard filter.allowedKinds.contains(doc.kind) else { continue }
            if let cid = filter.campaignId, doc.campaignId != cid { continue }
            if !filter.requiredTags.isEmpty {
                let tagSet = Set(doc.tags.map { $0.lowercased() })
                let requiredLower = filter.requiredTags.map { $0.lowercased() }
                if !requiredLower.allSatisfy({ tagSet.contains($0) }) { continue }
            }
            if !statusNeedle.isEmpty {
                let statusHay = "\(doc.statusLabel) \(doc.subtitle)".lowercased()
                if !statusHay.contains(statusNeedle) { continue }
            }

            if tokens.isEmpty {
                // 空查询时返回分面过滤下的最新条目
                let preview = makePreviewSnippet(from: doc.publicBody.isEmpty ? doc.subtitle : doc.publicBody, token: nil)
                hits.append(AtlasSearchHit(
                    id: doc.id,
                    campaignId: doc.campaignId,
                    campaignTitle: doc.campaignTitle,
                    kind: doc.kind,
                    title: doc.title,
                    subtitle: doc.subtitle,
                    statusLabel: doc.statusLabel,
                    snippet: preview,
                    matchedFieldLabel: "分面筛选",
                    relevanceScore: 10.0,
                    tags: doc.tags,
                    updatedAt: doc.updatedAt
                ))
                continue
            }

            if let scored = scoreDocument(doc, tokens: tokens, includeSecrets: filter.includeGMSecrets) {
                hits.append(scored)
            }
        }

        hits.sort { lhs, rhs in
            if abs(lhs.relevanceScore - rhs.relevanceScore) > 0.001 {
                return lhs.relevanceScore > rhs.relevanceScore
            }
            return lhs.updatedAt > rhs.updatedAt
        }
        return Array(hits.prefix(filter.maxResults))
    }

    private static func scoreDocument(
        _ doc: SearchableDocument,
        tokens: [String],
        includeSecrets: Bool
    ) -> AtlasSearchHit? {
        let titleLower = doc.title.lowercased()
        let subLower = doc.subtitle.lowercased()
        let statusLower = doc.statusLabel.lowercased()
        let tagsJoined = doc.tags.joined(separator: " ").lowercased()
        let publicLower = doc.publicBody.lowercased()
        let secretLower = includeSecrets ? doc.secretBody.lowercased() : ""

        var totalScore = 0.0
        var bestField = ""
        var bestFieldWeight = 0.0
        var matchedTokenCount = 0
        var firstMatchedToken: String? = nil

        for token in tokens {
            var tokenMatched = false
            var tokenScore = 0.0

            if titleLower == token {
                tokenScore += 300
                recordField("标题精确", weight: 300, bestField: &bestField, bestWeight: &bestFieldWeight)
                tokenMatched = true
            } else if titleLower.hasPrefix(token) {
                tokenScore += 200
                recordField("标题前缀", weight: 200, bestField: &bestField, bestWeight: &bestFieldWeight)
                tokenMatched = true
            } else if titleLower.contains(token) {
                tokenScore += 110
                recordField("标题命中", weight: 110, bestField: &bestField, bestWeight: &bestFieldWeight)
                tokenMatched = true
            }

            if tagsJoined.contains(token) {
                tokenScore += 35
                recordField("标签", weight: 35, bestField: &bestField, bestWeight: &bestFieldWeight)
                tokenMatched = true
            }

            if subLower.contains(token) || statusLower.contains(token) {
                tokenScore += 25
                recordField("头衔/状态", weight: 25, bestField: &bestField, bestWeight: &bestFieldWeight)
                tokenMatched = true
            }

            if publicLower.contains(token) {
                tokenScore += 15
                recordField("正文档案", weight: 15, bestField: &bestField, bestWeight: &bestFieldWeight)
                tokenMatched = true
            }

            if !secretLower.isEmpty && secretLower.contains(token) {
                tokenScore += 10
                recordField("GM 密注", weight: 10, bestField: &bestField, bestWeight: &bestFieldWeight)
                tokenMatched = true
            }

            if tokenMatched {
                matchedTokenCount += 1
                totalScore += tokenScore
                if firstMatchedToken == nil {
                    firstMatchedToken = token
                }
            }
        }

        // 所有查询词至少命中一个，全部命中获得额外聚合加权
        guard matchedTokenCount > 0 else { return nil }
        if tokens.count > 1 && matchedTokenCount == tokens.count {
            totalScore += 35
        }

        let snippetSource: String
        if bestField == "GM 密注" && includeSecrets && !doc.secretBody.isEmpty {
            snippetSource = "[GM 密注] " + doc.secretBody
        } else if !doc.publicBody.isEmpty {
            snippetSource = doc.publicBody
        } else {
            snippetSource = doc.subtitle
        }

        return AtlasSearchHit(
            id: doc.id,
            campaignId: doc.campaignId,
            campaignTitle: doc.campaignTitle,
            kind: doc.kind,
            title: doc.title,
            subtitle: doc.subtitle,
            statusLabel: doc.statusLabel,
            snippet: makePreviewSnippet(from: snippetSource, token: firstMatchedToken),
            matchedFieldLabel: bestField.isEmpty ? "全文" : bestField,
            relevanceScore: totalScore,
            tags: doc.tags,
            updatedAt: doc.updatedAt
        )
    }

    private static func recordField(
        _ field: String,
        weight: Double,
        bestField: inout String,
        bestWeight: inout Double
    ) {
        if weight > bestWeight {
            bestWeight = weight
            bestField = field
        }
    }

    private static func makePreviewSnippet(from source: String, token: String?) -> String {
        let flat = source.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !flat.isEmpty else { return "" }
        guard let token, let range = flat.range(of: token, options: .caseInsensitive) else {
            return String(flat.prefix(72)) + (flat.count > 72 ? "…" : "")
        }
        let startOffset = max(0, flat.distance(from: flat.startIndex, to: range.lowerBound) - 18)
        let startIdx = flat.index(flat.startIndex, offsetBy: startOffset)
        let endOffset = min(flat.count, startOffset + 72)
        let endIdx = flat.index(flat.startIndex, offsetBy: endOffset)
        let prefix = startOffset > 0 ? "…" : ""
        let suffix = endOffset < flat.count ? "…" : ""
        return prefix + String(flat[startIdx..<endIdx]) + suffix
    }

    private static func buildDocuments(
        from corpus: AtlasSearchCorpus,
        campaignTitles: [UUID: String]
    ) -> [SearchableDocument] {
        var docs: [SearchableDocument] = []

        for npc in corpus.npcs {
            let pub = [
                npc.appearanceSummary,
                npc.voiceAndMannerisms,
                npc.publicGoals,
                npc.wikiProfile.personalityTraits,
                npc.wikiProfile.motivations,
                npc.wikiProfile.playerVisibleDescription,
                npc.quickStatNotes
            ].filter { !$0.isEmpty }.joined(separator: " ")
            let sec = [npc.secretAgenda, npc.wikiProfile.gmPrivateNotes].filter { !$0.isEmpty }.joined(separator: " ")
            docs.append(SearchableDocument(
                id: npc.id,
                campaignId: npc.campaignId,
                campaignTitle: campaignTitles[npc.campaignId] ?? "未知战役",
                kind: .npc,
                title: npc.name,
                subtitle: npc.titleOrRole.isEmpty ? npc.speciesOrOrigin : npc.titleOrRole,
                statusLabel: "\(npc.vitalStatus.displayName) · \(npc.disposition.displayName)",
                publicBody: pub,
                secretBody: sec,
                tags: npc.tags,
                updatedAt: npc.updatedAt
            ))
        }

        for loc in corpus.locations {
            let pub = [
                loc.summary,
                loc.sensoryAtmosphere,
                loc.wikiProfile.governanceAndOrder,
                loc.wikiProfile.dangerNotes,
                loc.wikiProfile.playerLoreNotes,
                loc.wikiProfile.rumors.filter(\.isRevealedToPlayers).map(\.content).joined(separator: " ")
            ].filter { !$0.isEmpty }.joined(separator: " ")
            let sec = [
                loc.gmSecrets,
                loc.wikiProfile.rumors.filter { !$0.isRevealedToPlayers }.map(\.content).joined(separator: " ")
            ].filter { !$0.isEmpty }.joined(separator: " ")
            docs.append(SearchableDocument(
                id: loc.id,
                campaignId: loc.campaignId,
                campaignTitle: campaignTitles[loc.campaignId] ?? "未知战役",
                kind: .location,
                title: loc.name,
                subtitle: loc.regionSubtitle.isEmpty ? loc.scale.displayName : loc.regionSubtitle,
                statusLabel: "\(loc.wikiProfile.category.displayName) · 险度\(loc.hazardRating)",
                publicBody: pub,
                secretBody: sec,
                tags: loc.tags,
                updatedAt: loc.updatedAt
            ))
        }

        for q in corpus.quests {
            let pub = [
                q.summary,
                q.rewardSummary,
                q.objectives.map(\.title).joined(separator: " "),
                q.wikiProfile.stages.map { "\($0.title) \($0.detail)" }.joined(separator: " "),
                q.wikiProfile.clues.filter { $0.status != .hidden }.map { "\($0.title) \($0.summary)" }.joined(separator: " ")
            ].filter { !$0.isEmpty }.joined(separator: " ")
            let sec = [q.gmTwistNotes, q.failureConsequence, q.wikiProfile.clues.map(\.gmInterpretation).joined(separator: " ")].filter { !$0.isEmpty }.joined(separator: " ")
            docs.append(SearchableDocument(
                id: q.id,
                campaignId: q.campaignId,
                campaignTitle: campaignTitles[q.campaignId] ?? "未知战役",
                kind: .quest,
                title: q.title,
                subtitle: q.category.displayName,
                statusLabel: q.status.displayName,
                publicBody: pub,
                secretBody: sec,
                tags: q.tags,
                updatedAt: q.updatedAt
            ))
        }

        for item in corpus.items {
            let pub = [
                item.mechanicsSummary,
                item.loreDescription,
                item.valueDescription,
                item.wikiProfile.holderLabel,
                item.wikiProfile.custodyHistory.map(\.reason).joined(separator: " ")
            ].filter { !$0.isEmpty }.joined(separator: " ")
            docs.append(SearchableDocument(
                id: item.id,
                campaignId: item.campaignId,
                campaignTitle: campaignTitles[item.campaignId] ?? "未知战役",
                kind: .item,
                title: item.name,
                subtitle: "\(item.rarity.displayName) · \(item.category.displayName)",
                statusLabel: item.isIdentified ? "已鉴定" : "未鉴定",
                publicBody: pub,
                secretBody: item.gmHiddenProperties,
                tags: item.tags,
                updatedAt: item.updatedAt
            ))
        }

        for faction in corpus.factions {
            let pub = [
                faction.motto,
                faction.publicAgenda,
                faction.wikiProfile.influenceScope,
                faction.wikiProfile.resourcesAndStrength
            ].filter { !$0.isEmpty }.joined(separator: " ")
            docs.append(SearchableDocument(
                id: faction.id,
                campaignId: faction.campaignId,
                campaignTitle: campaignTitles[faction.campaignId] ?? "未知战役",
                kind: .faction,
                title: faction.name,
                subtitle: "影响力 \(faction.influenceTier) 阶",
                statusLabel: faction.reputationLabel,
                publicBody: pub,
                secretBody: faction.hiddenAgenda,
                tags: faction.tags,
                updatedAt: faction.updatedAt
            ))
        }

        for session in corpus.sessions {
            let pub = [session.summary, session.chronicleNotes, session.cliffhanger].filter { !$0.isEmpty }.joined(separator: " ")
            docs.append(SearchableDocument(
                id: session.id,
                campaignId: session.campaignId,
                campaignTitle: campaignTitles[session.campaignId] ?? "未知战役",
                kind: .sessionLog,
                title: session.formattedHeadline,
                subtitle: session.inGameDateRange.isEmpty ? session.formattedDuration : session.inGameDateRange,
                statusLabel: session.phase.displayName,
                publicBody: pub,
                secretBody: session.gmSecretNotes,
                tags: session.tags,
                updatedAt: session.updatedAt
            ))
        }

        for enc in corpus.encounters {
            let pub = [
                enc.environmentNotes,
                enc.combatants.map(\.displayName).joined(separator: " "),
                enc.combatLog.filter { !$0.isSecretToGM }.map(\.message).joined(separator: " ")
            ].filter { !$0.isEmpty }.joined(separator: " ")
            let sec = enc.combatLog.filter(\.isSecretToGM).map(\.message).joined(separator: " ")
            docs.append(SearchableDocument(
                id: enc.id,
                campaignId: enc.campaignId,
                campaignTitle: campaignTitles[enc.campaignId] ?? "未知战役",
                kind: .combatEncounter,
                title: enc.title,
                subtitle: "第 \(enc.currentRound) 轮 · \(enc.combatants.count) 单位",
                statusLabel: CombatStateFactory.state(for: enc.phase).badgeTitle,
                publicBody: pub,
                secretBody: sec,
                tags: [enc.difficultyRating].filter { !$0.isEmpty },
                updatedAt: enc.updatedAt
            ))
        }

        for ev in corpus.chronicleEvents {
            docs.append(SearchableDocument(
                id: ev.id,
                campaignId: ev.campaignId,
                campaignTitle: campaignTitles[ev.campaignId] ?? "未知战役",
                kind: .chronicleEvent,
                title: ev.title,
                subtitle: ev.inGameDateLabel,
                statusLabel: ev.category.displayName,
                publicBody: ev.summary,
                secretBody: ev.gmSecretNote,
                tags: ev.tags,
                updatedAt: ev.updatedAt
            ))
        }

        return docs
    }
}
