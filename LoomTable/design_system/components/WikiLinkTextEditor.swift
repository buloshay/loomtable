//
//  WikiLinkTextEditor.swift
//  LoomTable
//
//  【职责说明】：提供支持 `[[` 自动唤起设定集条目选择器的多行输入框（`WikiLinkTextEditor`），以及将 `[[条目名]]` 渲染为可点击跳转黄铜符文胶囊的富文本视图（`WikiRichLinkedTextView`）。
//  【设计模式】：装饰器/复合组件，复用设计系统羊皮纸输入风格。
//  【设计原则】：遵循单一职责原则 (SRP) 与零裸原生表单红线。
//

import SwiftUI
import UIKit

/// 【职责说明】：支持输入 `[[` 即时唤起设定集条目选择器的非标多行编辑器。
/// 【设计模式】：复合交互控件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WikiLinkTextEditor: View {
    @Environment(\.arcaneTheme) private var theme

    public let label: String
    public let placeholder: String
    @Binding public var text: String
    public let availableRefs: [WikiEntityRef]
    public let minHeight: CGFloat
    public let inputIdentifier: String?

    @State private var showManualPicker: Bool = false
    @State private var manualFilterKind: WikiEntityKind? = nil
    @State private var manualSearchQuery: String = ""

    public init(
        label: String,
        placeholder: String,
        text: Binding<String>,
        availableRefs: [WikiEntityRef],
        minHeight: CGFloat = 104,
        inputIdentifier: String? = nil
    ) {
        self.label = label
        self.placeholder = placeholder
        self._text = text
        self.availableRefs = availableRefs
        self.minHeight = minHeight
        self.inputIdentifier = inputIdentifier
    }

    private var activeTrigger: WikiAutocompleteTrigger? {
        WikiLinkParserAndIndexEngine.detectActiveAutocompleteQuery(in: text)
    }

    private var matchingAutocompleteRefs: [WikiEntityRef] {
        guard let trigger = activeTrigger else { return [] }
        return availableRefs.filter { ref in
            if let preferred = trigger.preferredKind, ref.kind != preferred {
                return false
            }
            if trigger.query.isEmpty { return true }
            return ref.title.localizedCaseInsensitiveContains(trigger.query)
                || ref.subtitle.localizedCaseInsensitiveContains(trigger.query)
        }
        .prefix(8)
        .map { $0 }
    }

    private var filteredManualRefs: [WikiEntityRef] {
        let q = manualSearchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        return availableRefs.filter { ref in
            if let kind = manualFilterKind, ref.kind != kind { return false }
            if q.isEmpty { return true }
            return ref.title.localizedCaseInsensitiveContains(q)
                || ref.subtitle.localizedCaseInsensitiveContains(q)
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                if !label.isEmpty {
                    Text(label)
                        .font(ArcaneTypography.captionNote.weight(.semibold))
                        .foregroundStyle(theme.secondaryText)
                }
                Spacer()
                Button {
                    showManualPicker = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "link.badge.plus")
                            .font(.system(size: 11, weight: .bold))
                        Text("[[ 插入引用")
                            .font(ArcaneTypography.microRune)
                    }
                    .foregroundStyle(theme.brassBrightHighlight)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(theme.brassPrimary.opacity(0.16))
                    .clipShape(Capsule())
                    .overlay {
                        Capsule().stroke(theme.brassBorderStroke.opacity(0.45), lineWidth: 0.8)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier((inputIdentifier ?? "wikiEditor") + ".insertLinkButton")
            }

            ZStack(alignment: .topLeading) {
                if text.isEmpty {
                    Text(placeholder)
                        .font(ArcaneTypography.bodyNarrative)
                        .foregroundStyle(theme.mutedText)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 12)
                }

                TextEditor(text: $text)
                    .font(ArcaneTypography.bodyNarrative)
                    .foregroundStyle(theme.primaryText)
                    .scrollContentBackground(.hidden)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .frame(minHeight: minHeight)
                    .accessibilityIdentifier(inputIdentifier ?? "")
            }
            .background(theme.inputSlotBackground)
            .clipShape(RoundedRectangle(cornerRadius: ArcaneMetrics.radiusSmall, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: ArcaneMetrics.radiusSmall, style: .continuous)
                    .stroke(
                        activeTrigger != nil ? theme.brassBrightHighlight : theme.brassBorderStroke.opacity(0.45),
                        lineWidth: activeTrigger != nil ? 1.5 : 1.0
                    )
            }

            // 输入 `[[` 时立即展开的内联星图词条选择器
            if let trigger = activeTrigger {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(theme.brassBrightHighlight)
                        Text(trigger.query.isEmpty ? "双向链接选择器 · 点选条目插入" : "匹配「\(trigger.query)」的设定集条目")
                            .font(ArcaneTypography.microRune)
                            .foregroundStyle(theme.brassBrightHighlight)
                        Spacer()
                    }

                    if matchingAutocompleteRefs.isEmpty {
                        Text("未找到匹配条目，继续输入或点右上方「[[ 插入引用」浏览全部。")
                            .font(ArcaneTypography.captionNote)
                            .foregroundStyle(theme.mutedText)
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(matchingAutocompleteRefs) { ref in
                                    Button {
                                        text = WikiLinkParserAndIndexEngine.insertLinkToken(into: text, selectedRef: ref)
                                    } label: {
                                        HStack(spacing: 6) {
                                            Text(ref.kind.shortLabel)
                                                .font(ArcaneTypography.microRune)
                                                .foregroundStyle(theme.textOnBrassButton)
                                                .padding(.horizontal, 5)
                                                .padding(.vertical, 2)
                                                .background(Color(hex: ref.accentHex))
                                                .clipShape(Capsule())
                                            Text(ref.title)
                                                .font(ArcaneTypography.captionNote.weight(.semibold))
                                                .foregroundStyle(theme.primaryText)
                                        }
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(theme.cardSurface)
                                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                        .overlay {
                                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                .stroke(theme.brassBorderStroke.opacity(0.55), lineWidth: 1)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityIdentifier("wikiAutocomplete.option.\(ref.title)")
                                }
                            }
                        }
                    }
                }
                .padding(10)
                .background(theme.cardElevatedSurface)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(theme.brassBrightHighlight.opacity(0.6), lineWidth: 1)
                }
            }
        }
        .sheet(isPresented: $showManualPicker) {
            VStack(spacing: 0) {
                ArcaneTopBar(title: "选择双向链接条目", subtitle: "WIKI [[LINK]] PICKER") {
                    ArcaneButton("关闭", variant: .ghostOutline, compact: true) {
                        showManualPicker = false
                    }
                }
                VStack(spacing: 10) {
                    ArcaneTextField(
                        label: "",
                        placeholder: "过滤 NPC / 地点 / 任务 / 物品 / 派系...",
                        text: $manualSearchQuery,
                        systemImage: "magnifyingglass"
                    )
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ArcaneChipTag("全部", isSelected: manualFilterKind == nil) {
                                manualFilterKind = nil
                            }
                            ForEach(WikiEntityKind.allCases) { kind in
                                ArcaneChipTag(kind.shortLabel, isSelected: manualFilterKind == kind) {
                                    manualFilterKind = kind
                                }
                            }
                        }
                    }
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 8) {
                            ForEach(filteredManualRefs) { ref in
                                Button {
                                    text = WikiLinkParserAndIndexEngine.insertLinkToken(into: text, selectedRef: ref)
                                    showManualPicker = false
                                } label: {
                                    ArcaneListRow(
                                        emblem: ref.emblem,
                                        accentColor: Color(hex: ref.accentHex),
                                        title: ref.title,
                                        subtitle: "\(ref.kind.displayName) · \(ref.subtitle)"
                                    ) {
                                        ArcaneChipTag("插入", tintColor: theme.brassPrimary)
                                    }
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("wikiPicker.item.\(ref.title)")
                            }
                        }
                        .padding(.bottom, 30)
                    }
                }
                .padding(ArcaneMetrics.spacingM)
            }
            .arcaneBackdrop(starSeed: 517, showStarMap: false)
            .environment(\.arcaneTheme, theme)
        }
    }
}

/// 【职责说明】：渲染包含 `[[条目名]]` 语法的富文本，同时提供底部可点击的关联符文链接胶囊条（支持断链补建）。
/// 【设计模式】：表现层投影视图。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WikiRichLinkedTextView: View {
    @Environment(\.arcaneTheme) private var theme

    public let text: String
    public let refs: [WikiEntityRef]
    public let emptyPlaceholder: String
    public let onTapResolvedLink: (WikiEntityRef) -> Void
    public let onTapUnresolvedLink: ((WikiLinkMention) -> Void)?

    public init(
        text: String,
        refs: [WikiEntityRef],
        emptyPlaceholder: String = "尚未录入描述。",
        onTapResolvedLink: @escaping (WikiEntityRef) -> Void,
        onTapUnresolvedLink: ((WikiLinkMention) -> Void)? = nil
    ) {
        self.text = text
        self.refs = refs
        self.emptyPlaceholder = emptyPlaceholder
        self.onTapResolvedLink = onTapResolvedLink
        self.onTapUnresolvedLink = onTapUnresolvedLink
    }

    private var segments: [WikiRichTextSegment] {
        WikiLinkParserAndIndexEngine.renderSegments(in: text, refs: refs)
    }

    private var uniqueResolvedLinks: [WikiEntityRef] {
        var seen = Set<UUID>()
        var result: [WikiEntityRef] = []
        for seg in segments {
            if case .link(_, _, let resolved?) = seg, seen.insert(resolved.id).inserted {
                result.append(resolved)
            }
        }
        return result
    }

    private var uniqueUnresolvedMentions: [WikiLinkMention] {
        var seen = Set<String>()
        var result: [WikiLinkMention] = []
        for seg in segments {
            if case .link(_, let mention, nil) = seg, seen.insert(mention.targetTitle).inserted {
                result.append(mention)
            }
        }
        return result
    }

    public var body: some View {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            Text(emptyPlaceholder)
                .font(ArcaneTypography.captionNote)
                .foregroundStyle(theme.mutedText)
        } else {
            VStack(alignment: .leading, spacing: 8) {
                Text(buildStyledAttributedString())
                    .font(ArcaneTypography.bodyNarrative)
                    .lineSpacing(4)
                    .environment(\.openURL, OpenURLAction { url in
                        handleCustomLinkURL(url)
                    })

                if !uniqueResolvedLinks.isEmpty || !uniqueUnresolvedMentions.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(uniqueResolvedLinks) { ref in
                                Button {
                                    onTapResolvedLink(ref)
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: "link")
                                            .font(.system(size: 10, weight: .bold))
                                        Text("\(ref.kind.shortLabel) · \(ref.title)")
                                            .font(ArcaneTypography.microRune)
                                    }
                                    .foregroundStyle(theme.brassBrightHighlight)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color(hex: ref.accentHex).opacity(0.16))
                                    .clipShape(Capsule())
                                    .overlay {
                                        Capsule().stroke(Color(hex: ref.accentHex).opacity(0.65), lineWidth: 0.8)
                                    }
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("wikiInlineLink.\(ref.title)")
                            }

                            ForEach(uniqueUnresolvedMentions) { mention in
                                Button {
                                    onTapUnresolvedLink?(mention)
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: "plus.circle.dashed")
                                            .font(.system(size: 10, weight: .bold))
                                        Text("未建档：\(mention.targetTitle)")
                                            .font(ArcaneTypography.microRune)
                                    }
                                    .foregroundStyle(theme.waxSealCrimson)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(theme.waxSealCrimson.opacity(0.12))
                                    .clipShape(Capsule())
                                    .overlay {
                                        Capsule().strokeBorder(theme.waxSealCrimson.opacity(0.6), style: StrokeStyle(lineWidth: 0.8, dash: [3, 2]))
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
        }
    }

    private func buildStyledAttributedString() -> AttributedString {
        var combined = AttributedString()
        for seg in segments {
            switch seg {
            case .plain(_, let str):
                var part = AttributedString(str)
                part.foregroundColor = theme.primaryText
                combined.append(part)
            case .link(_, let mention, let resolved):
                var part = AttributedString(mention.displayAlias)
                if let resolved {
                    part.foregroundColor = theme.brassBrightHighlight
                    part.underlineStyle = .single
                    part.link = URL(string: "loomwiki://entity/\(resolved.kind.rawValue)/\(resolved.id.uuidString)")
                } else {
                    part.foregroundColor = theme.waxSealCrimson
                    part.underlineStyle = Text.LineStyle(pattern: .dot, color: theme.waxSealCrimson)
                }
                combined.append(part)
            }
        }
        return combined
    }

    private func handleCustomLinkURL(_ url: URL) -> OpenURLAction.Result {
        guard url.scheme == "loomwiki",
              let uuidString = url.pathComponents.last,
              let targetId = UUID(uuidString: uuidString),
              let ref = refs.first(where: { $0.id == targetId }) else {
            return .systemAction
        }
        onTapResolvedLink(ref)
        return .handled
    }
}
