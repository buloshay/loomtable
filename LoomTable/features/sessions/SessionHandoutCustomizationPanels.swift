//
//  SessionHandoutCustomizationPanels.swift
//  LoomTable
//
//  【职责说明】：提供玩家手卡的逐条结构化编辑器（新增/修改/移除 NPC 动态与任务进展）、脱敏群聊纯文本生成器及收团台节奏诊断分析卡。
//  【设计模式】：子视图组件 + 纯函数文本格式化器。
//  【设计原则】：遵循单一职责原则 (SRP) 与安全脱敏红线。
//

import SwiftUI
import UIKit

/// 【职责说明】：把脱敏后的玩家手卡格式化为可直接粘贴至跑团群聊的 Markdown / 纯文本卷宗。
/// 【设计模式】：无状态文本格式化器。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum SessionHandoutPlainTextFormatter {

    /// 【业务意图】：输出结构化脱敏战报纯文本（绝对不含任何 GM 密注）。
    public static func formatShareableText(
        campaignTitle: String,
        sessionHeadline: String,
        synopsis: String,
        npcUpdates: [HandoutNPCUpdate],
        questProgresses: [HandoutQuestProgress],
        teaser: String
    ) -> String {
        var lines: [String] = []
        lines.append("【\(campaignTitle) · \(sessionHeadline)｜冒险者手卡】")
        lines.append("")
        lines.append("■ 剧情梗概")
        lines.append(synopsis.isEmpty ? "本幕探索告一段落。" : synopsis)

        if !npcUpdates.isEmpty {
            lines.append("")
            lines.append("■ 人物动态 (NPC Update)")
            for item in npcUpdates {
                lines.append("• \(item.npcName)（\(item.roleOrTitle)）：\(item.statusSummary)")
            }
        }

        if !questProgresses.isEmpty {
            lines.append("")
            lines.append("■ 任务进展")
            for q in questProgresses {
                lines.append("• \(q.questTitle) — \(q.statusLabel)（\(q.progressPercent)%）")
            }
        }

        if !teaser.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            lines.append("")
            lines.append("■ 下集悬念")
            lines.append(teaser)
        }
        return lines.joined(separator: "\n")
    }
}

/// 【职责说明】：在收团台展现的「跑团节奏剖析与余时复用建议」卡片。
/// 【设计模式】：纯展示诊断卡片。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SessionPacingDiagnosticCard: View {
    @Environment(\.arcaneTheme) private var theme
    public let diagnostic: SessionPacingDiagnostic

    public init(diagnostic: SessionPacingDiagnostic) {
        self.diagnostic = diagnostic
    }

    public var body: some View {
        ArcaneCard(accentColor: Color(hex: diagnostic.severity.accentHex), padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                ArcaneSectionHeader("开团节奏剖析", subtitle: "目标 \(diagnostic.targetDurationMinutes) 分钟 · 实际 \(diagnostic.elapsedMinutes) 分钟") {
                    ArcaneChipTag(diagnostic.severity.badgeLabel, tintColor: Color(hex: diagnostic.severity.accentHex))
                }

                ForEach(diagnostic.headlines, id: \.self) { line in
                    Text("• \(line)")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.primaryText)
                }

                Text("下幕调度建议：\(diagnostic.recommendation)")
                    .font(ArcaneTypography.microRune)
                    .foregroundStyle(theme.secondaryText)
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(theme.inputSlotBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
        }
    }
}

/// 【职责说明】：收团台玩家手卡 NPC 动态与任务进展的增删改结构化编辑区。
/// 【设计模式】：可绑定复合编辑器组件。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SessionHandoutStructuredListsPanel: View {
    @Environment(\.arcaneTheme) private var theme
    @Binding public var npcUpdates: [HandoutNPCUpdate]
    @Binding public var questProgresses: [HandoutQuestProgress]
    public let onCopyPlainText: () -> Void

    @State private var newNPCName: String = ""
    @State private var newNPCRole: String = ""
    @State private var newNPCStatus: String = ""

    @State private var newQuestTitle: String = ""
    @State private var newQuestPercent: Int = 50

    public init(
        npcUpdates: Binding<[HandoutNPCUpdate]>,
        questProgresses: Binding<[HandoutQuestProgress]>,
        onCopyPlainText: @escaping () -> Void
    ) {
        self._npcUpdates = npcUpdates
        self._questProgresses = questProgresses
        self.onCopyPlainText = onCopyPlainText
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // NPC Update 编辑块
            VStack(alignment: .leading, spacing: 6) {
                Text("NPC Update（逐条增删）")
                    .font(ArcaneTypography.microRune)
                    .foregroundStyle(theme.brassPrimary)

                ForEach(npcUpdates) { item in
                    HStack(alignment: .top, spacing: 8) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(item.npcName) · \(item.roleOrTitle)")
                                .font(ArcaneTypography.captionNote.weight(.semibold))
                                .foregroundStyle(theme.primaryText)
                            Text(item.statusSummary)
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.secondaryText)
                        }
                        Spacer()
                        Button {
                            npcUpdates.removeAll { $0.id == item.id }
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(theme.mutedText)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(8)
                    .background(theme.inputSlotBackground.opacity(0.75))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }

                HStack(spacing: 6) {
                    ArcaneTextField(label: "", placeholder: "NPC 姓名", text: $newNPCName)
                    ArcaneTextField(label: "", placeholder: "身份/动态", text: $newNPCStatus)
                    ArcaneButton("加", variant: .parchmentSecondary, compact: true) {
                        let name = newNPCName.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !name.isEmpty else { return }
                        npcUpdates.append(HandoutNPCUpdate(
                            npcName: name,
                            roleOrTitle: newNPCRole.isEmpty ? "登场人物" : newNPCRole,
                            statusSummary: newNPCStatus.isEmpty ? "本幕与小队发生交集" : newNPCStatus
                        ))
                        newNPCName = ""
                        newNPCStatus = ""
                    }
                }
            }

            // 任务进展编辑块
            VStack(alignment: .leading, spacing: 6) {
                Text("任务进展列表")
                    .font(ArcaneTypography.microRune)
                    .foregroundStyle(theme.brassPrimary)

                ForEach(questProgresses) { q in
                    HStack {
                        Text("\(q.questTitle) · \(q.statusLabel)（\(q.progressPercent)%）")
                            .font(ArcaneTypography.captionNote)
                            .foregroundStyle(theme.primaryText)
                        Spacer()
                        Button {
                            questProgresses.removeAll { $0.id == q.id }
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(theme.mutedText)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(8)
                    .background(theme.inputSlotBackground.opacity(0.75))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }

                HStack(spacing: 6) {
                    ArcaneTextField(label: "", placeholder: "补充任务进展标题", text: $newQuestTitle)
                    ArcaneButton("加", variant: .parchmentSecondary, compact: true) {
                        let qt = newQuestTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !qt.isEmpty else { return }
                        questProgresses.append(HandoutQuestProgress(
                            questTitle: qt,
                            statusLabel: newQuestPercent >= 100 ? "已达成" : "推进中",
                            progressPercent: newQuestPercent
                        ))
                        newQuestTitle = ""
                    }
                }
            }

            ArcaneButton("复制脱敏纯文本手卡（发群聊）", systemImage: "doc.on.doc", variant: .ghostOutline, fullWidth: true, compact: true) {
                onCopyPlainText()
            }
            .accessibilityIdentifier("sessionWrapUp.copyHandoutTextButton")
        }
    }
}
