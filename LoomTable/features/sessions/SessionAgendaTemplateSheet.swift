//
//  SessionAgendaTemplateSheet.swift
//  LoomTable
//
//  【职责说明】：在开团台内弹出「跑团剧本模板选择器」Sheet，支持预览 5 套原创多幕模板详情与一键可撤销注入场景和议程。
//  【设计模式】：MVVM Sheet View + 命令模式 (Command)。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸非标美学。
//

import SwiftUI

/// 【职责说明】：五套原创开团模板预览与一键注入面板。
/// 【设计模式】：Sheet View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SessionAgendaTemplateSheet: View {
    @Environment(\.arcaneTheme) private var theme
    private let sessionId: UUID
    private let container: AppContainer

    @State private var selectedTemplate: SessionBlueprintTemplate = SessionBlueprintCatalog.allTemplates[0]
    @State private var replaceExistingScenes: Bool = false

    public init(sessionId: UUID, container: AppContainer) {
        self.sessionId = sessionId
        self.container = container
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(title: "开团剧本模板库", subtitle: "SESSION BLUEPRINT TEMPLATES") {
                HStack(spacing: 8) {
                    ArcaneButton("取消", variant: .ghostOutline, compact: true) {
                        container.router.dismissSheet()
                    }
                    ArcaneButton("套用模板", variant: .brassPrimary, compact: true) {
                        applySelectedTemplate()
                    }
                    .accessibilityIdentifier("templateSheet.applyButton")
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    templateSelectorStrip
                    selectedTemplateDetailCard
                }
                .padding(ArcaneMetrics.spacingM)
            }
        }
        .arcaneBackdrop(starSeed: 540, showStarMap: true)
    }

    private var templateSelectorStrip: some View {
        VStack(alignment: .leading, spacing: 8) {
            ArcaneSectionHeader("选择今晚跑团节奏流派", subtitle: "100% 原创结构化幕次与备团议程")
            ForEach(SessionBlueprintCatalog.allTemplates) { tpl in
                let isSelected = tpl.id == selectedTemplate.id
                Button {
                    container.sensoryDispatcher.dispatch(.brassLatch)
                    selectedTemplate = tpl
                } label: {
                    ArcaneListRow(
                        emblem: .ancientScroll,
                        accentColor: Color(hex: tpl.accentHex),
                        title: tpl.title,
                        subtitle: "\(tpl.styleBadge) · 建议 \(tpl.recommendedDurationMinutes) 分钟 · \(tpl.scenes.count) 幕"
                    ) {
                        ArcaneChipTag(
                            isSelected ? "已选" : tpl.styleBadge,
                            tintColor: isSelected ? theme.emeraldSuccess : Color(hex: tpl.accentHex)
                        )
                    }
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("templateSheet.item.\(tpl.id)")
            }
        }
    }

    private var selectedTemplateDetailCard: some View {
        ArcaneCard(accentColor: Color(hex: selectedTemplate.accentHex), padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                ArcaneSectionHeader(selectedTemplate.title, subtitle: selectedTemplate.subtitle)

                ArcaneToggleRow(
                    title: "覆盖当前已排场景序列（否则追加合并）",
                    systemImage: "arrow.triangle.2.circlepath",
                    isOn: $replaceExistingScenes
                )

                Text("预置场景流（\(selectedTemplate.scenes.count) 幕）")
                    .font(ArcaneTypography.microRune)
                    .foregroundStyle(theme.brassBrightHighlight)

                ForEach(selectedTemplate.scenes) { sc in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            ArcaneChipTag(sc.mood.displayName, systemImage: sc.mood.systemSymbol, tintColor: Color(hex: sc.mood.accentHex))
                            Text(sc.title)
                                .font(ArcaneTypography.captionNote.weight(.semibold))
                                .foregroundStyle(theme.primaryText)
                            Spacer()
                            Text("~\(sc.suggestedMinutes)m")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.secondaryText)
                        }
                        Text(sc.atmosphereNote)
                            .font(ArcaneTypography.microRune)
                            .foregroundStyle(theme.secondaryText)
                    }
                    .padding(8)
                    .background(theme.inputSlotBackground.opacity(0.8))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }

                ArcaneDivider()

                Text("附带 GM 备忘议程（\(selectedTemplate.agendaTitles.count) 项）")
                    .font(ArcaneTypography.microRune)
                    .foregroundStyle(theme.brassBrightHighlight)

                ForEach(selectedTemplate.agendaTitles, id: \.title) { ag in
                    Text("• [\(ag.category)] \(ag.title) — \(ag.detail)")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.secondaryText)
                }
            }
        }
    }

    private func applySelectedTemplate() {
        guard let current = try? container.sessionRepository.fetchSession(id: sessionId) else { return }
        let updated = SessionPacingAndTemplateEngine.applyTemplate(
            selectedTemplate,
            to: current,
            replaceExistingScenes: replaceExistingScenes
        )
        let cmd = MutateSessionRuntimeCommand(
            previous: current,
            updated: updated,
            actionTitle: "套用开团模板「\(selectedTemplate.title)」",
            repository: container.sessionRepository,
            eventBus: container.eventBus
        )
        do {
            try container.commandHistory.perform(cmd)
            container.router.showToast("已注入「\(selectedTemplate.title)」", tone: .emeraldSuccess)
            container.router.dismissSheet()
        } catch {
            container.router.showToast("注入模板失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }
}
