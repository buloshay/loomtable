//
//  WikiBidirectionalLinksPanel.swift
//  LoomTable
//
//  【职责说明】：在所有五类 Wiki 条目详情页底部统一呈现「正向引用与反向链接面板」，支持直接点击跳转目标条目或切入星图关系网局部聚焦视图。
//  【设计模式】：可复用组件视图 (Reusable Subpanel Component)。
//  【设计原则】：遵循单一职责原则 (SRP) 与 DRY 原则。
//

import SwiftUI

/// 【职责说明】：渲染设定集单条目的正向引用（Outgoing）与反向链接（Incoming）网络面板。
/// 【设计模式】：纯渲染展示组件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WikiBidirectionalLinksPanel: View {
    @Environment(\.arcaneTheme) private var theme

    public let entityId: UUID
    public let campaignId: UUID
    public let linkIndex: WikiBidirectionalLinkIndex
    public let container: AppContainer

    public init(
        entityId: UUID,
        campaignId: UUID,
        linkIndex: WikiBidirectionalLinkIndex,
        container: AppContainer
    ) {
        self.entityId = entityId
        self.campaignId = campaignId
        self.linkIndex = linkIndex
        self.container = container
    }

    private var outgoing: [WikiBacklinkRecord] {
        linkIndex.outgoing(for: entityId)
    }

    private var incoming: [WikiBacklinkRecord] {
        linkIndex.incoming(for: entityId)
    }

    public var body: some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                ArcaneSectionHeader(
                    "双向链接与星图脉络",
                    subtitle: "正向引用 \(outgoing.count) 处 · 反向链接 \(incoming.count) 处"
                ) {
                    ArcaneButton("星图聚焦", systemImage: "sparkles", variant: .parchmentSecondary, compact: true) {
                        container.sensoryDispatcher.dispatch(.brassLatch)
                        container.router.pushConstellation(campaignId: campaignId, focusEntityId: entityId)
                    }
                    .accessibilityIdentifier("wikiLinks.openConstellationFocusButton")
                }

                if outgoing.isEmpty && incoming.isEmpty {
                    Text("尚无关联链接。可在描述正文输入 [[ 唤起条目选择器，或在关系字段中建立结构化连接。")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.mutedText)
                } else {
                    if !outgoing.isEmpty {
                        linkGroup(title: "正向链接（本条目提及/关联）", records: outgoing, isIncoming: false)
                    }
                    if !incoming.isEmpty {
                        if !outgoing.isEmpty { ArcaneDivider() }
                        linkGroup(title: "反向链接（被以下卷宗/条目引用）", records: incoming, isIncoming: true)
                    }
                }
            }
        }
    }

    private func linkGroup(title: String, records: [WikiBacklinkRecord], isIncoming: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(ArcaneTypography.microRune)
                .foregroundStyle(theme.brassPrimary)

            ForEach(records) { rec in
                let navKind: WikiEntityKind? = isIncoming ? rec.sourceKind : rec.targetKind
                let navId: UUID = isIncoming ? rec.sourceId : rec.targetId
                let displayTitle = isIncoming ? rec.sourceTitle : rec.targetTitle
                let badgeKindLabel = isIncoming ? rec.sourceDisplayKind : rec.targetKind.shortLabel
                let accentHex = isIncoming
                    ? (rec.sourceKind?.accentHex ?? "#C89B54")
                    : rec.targetKind.accentHex

                Button {
                    if let navKind {
                        container.sensoryDispatcher.dispatch(.parchmentTurn)
                        container.router.pushWikiEntry(campaignId: campaignId, kind: navKind, entityId: navId)
                    } else {
                        // 来自团务日志或编年史的反向链接
                        if rec.sourceDisplayKind.contains("团务") {
                            container.router.pushSessionDetail(rec.sourceId)
                        } else {
                            container.router.pushChronicle(campaignId: campaignId)
                        }
                    }
                } label: {
                    HStack(alignment: .top, spacing: 10) {
                        Text(badgeKindLabel)
                            .font(ArcaneTypography.microRune)
                            .foregroundStyle(theme.textOnBrassButton)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(Color(hex: accentHex))
                            .clipShape(Capsule())

                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(displayTitle)
                                    .font(ArcaneTypography.captionNote.weight(.semibold))
                                    .foregroundStyle(theme.primaryText)
                                Text("· \(rec.relationLabel)")
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(theme.brassBrightHighlight)
                            }
                            if !rec.contextSnippet.isEmpty {
                                Text(rec.contextSnippet)
                                    .font(.system(size: 11))
                                    .foregroundStyle(theme.secondaryText)
                                    .lineLimit(2)
                            }
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(theme.brassPrimary)
                    }
                    .padding(10)
                    .background(theme.inputSlotBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("wikiBacklink.\(isIncoming ? "in" : "out").\(displayTitle)")
            }
        }
    }
}
