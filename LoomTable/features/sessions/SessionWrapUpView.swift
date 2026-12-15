//
//  SessionWrapUpView.swift
//  LoomTable
//
//  【职责说明】：实现「收团台（Session Wrap-Up）」界面——自动纪要聚合面板、玩家手卡编辑与长图导出、编年史一键同步及 GM 私记火漆封存。
//  【设计模式】：纯粹渲染视图 (Pure View) + MVVM。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸非标美学。
//

import SwiftUI

/// 【职责说明】：收团复盘与归档主视图。
/// 【设计模式】：MVVM View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SessionWrapUpView: View {
    @Environment(\.arcaneTheme) private var theme
    @State private var viewModel: SessionWrapUpViewModel
    private let container: AppContainer
    private let onPopBack: @MainActor () -> Void

    public init(sessionId: UUID, container: AppContainer, onPopBack: @escaping @MainActor () -> Void) {
        self.container = container
        self.onPopBack = onPopBack
        self._viewModel = State(initialValue: SessionWrapUpViewModel(sessionId: sessionId, container: container))
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(
                title: "收团结算台",
                subtitle: viewModel.session?.formattedHeadline ?? "SESSION WRAP-UP",
                onBack: onPopBack
            ) {
                if let session = viewModel.session,
                   session.runtimeProfile.runtimeStatus != .archived {
                    ArcaneButton("封卷归档", systemImage: "seal.fill", variant: .brassPrimary, compact: true) {
                        viewModel.archiveSession()
                    }
                    .accessibilityIdentifier("sessionWrapUp.archiveSessionButton")
                } else {
                    ArcaneChipTag("已火漆封卷", systemImage: "lock.fill", tintColor: theme.waxSealCrimson)
                }
            }

            if let session = viewModel.session {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: ArcaneMetrics.spacingM) {
                        summaryMetricsCard(session: session)
                        SessionPacingDiagnosticCard(
                            diagnostic: SessionPacingAndTemplateEngine.analyzePacing(
                                for: session,
                                targetDurationMinutes: max(60, session.durationMinutes > 0 ? session.durationMinutes : 180)
                            )
                        )
                        autoAggregationDigestCard
                        playerHandoutCard
                        gmPrivateSealCard(session: session)
                    }
                    .padding(.horizontal, ArcaneMetrics.spacingM)
                    .padding(.top, ArcaneMetrics.spacingM)
                    .padding(.bottom, 120)
                }
            } else {
                ArcaneEmptyState(title: "卷宗未加载", message: "请返回战役详情重新进入收团台。", dieKind: .d20)
                    .padding()
                Spacer()
            }
        }
        .navigationBarBackButtonHidden(true)
        .arcaneBackdrop(starSeed: 560, showStarMap: true)
    }

    // MARK: - 1. 本场总览与纪要回写

    private func summaryMetricsCard(session: SessionLog) -> some View {
        let d = viewModel.digest
        let durationClock = SessionTimingAndSceneEngine.formattedClock(seconds: d.totalDurationSeconds, forceHours: false)
        return ArcaneCard(showContourBackdrop: true, contourSeed: 562, showCandleGlow: true) {
            VStack(alignment: .leading, spacing: 12) {
                ArcaneSectionHeader("本场团务脉搏总览", subtitle: "自动汇总计时、场景、掷骰与设定集变更")

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ArcaneStatBadge(title: "总耗时", scoreText: durationClock, evaluationText: "暂停 \(d.pauseCount) 次", isHighlighted: true)
                    ArcaneStatBadge(title: "议程完成", scoreText: "\(d.agendaCompletedCount)/\(d.agendaTotalCount)", evaluationText: "备团消费")
                    ArcaneStatBadge(title: "本场掷骰", scoreText: "\(d.totalDiceRolls)", evaluationText: "大成功 \(d.criticalSuccessHighlights.count)")
                }

                let breakdown = SessionTimingAndSceneEngine.sceneBreakdown(for: session)
                if !breakdown.isEmpty {
                    SceneDurationBreakdownBar(breakdown: breakdown)
                }

                HStack(spacing: 8) {
                    ArcaneButton("生成并回写纪要", systemImage: "doc.text.fill", variant: .brassPrimary, fullWidth: true) {
                        viewModel.generateAndSaveMinutes()
                    }
                    .accessibilityIdentifier("sessionWrapUp.generateMinutesButton")

                    ArcaneButton(
                        viewModel.isSyncedToChronicle ? "查看编年史" : "同步入编年史",
                        systemImage: "hourglass",
                        variant: .parchmentSecondary,
                        fullWidth: true
                    ) {
                        viewModel.syncToChronicle()
                    }
                    .accessibilityIdentifier("sessionWrapUp.syncChronicleButton")
                }
            }
        }
    }

    // MARK: - 2. 自动汇总条目（战斗 / 骰录 / Wiki / 编年）

    private var autoAggregationDigestCard: some View {
        let d = viewModel.digest
        return ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("自动收集线索与战况", subtitle: "仅展示对玩家公开可见的实录")

                if !d.presentParticipantNames.isEmpty {
                    Text("到席成员：\(d.presentParticipantNames.joined(separator: "、"))")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.emeraldSuccess)
                }
                if !d.absentParticipantNames.isEmpty {
                    Text("缺席成员：\(d.absentParticipantNames.joined(separator: "、"))")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.candleAccent)
                }

                if !d.encounterSummaries.isEmpty {
                    digestListBlock(title: "涉及战斗遭遇", items: d.encounterSummaries)
                }
                if !d.criticalSuccessHighlights.isEmpty {
                    digestListBlock(title: "高光大成功掷骰", items: d.criticalSuccessHighlights)
                }
                if !d.touchedWikiSummaries.isEmpty {
                    digestListBlock(title: "本场 Wiki 设定集变动", items: Array(d.touchedWikiSummaries.prefix(6)))
                }
                if !d.relatedChronicleTitles.isEmpty {
                    digestListBlock(title: "已入编年史大事", items: d.relatedChronicleTitles)
                }
                if d.encounterSummaries.isEmpty && d.touchedWikiSummaries.isEmpty && d.publicNoteSummaries.isEmpty {
                    Text("尚未捕捉到额外战斗或 Wiki 变更，可直接编辑下方「玩家手卡」发布本幕回顾。")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.mutedText)
                }
            }
        }
    }

    private func digestListBlock(title: String, items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(ArcaneTypography.microRune)
                .foregroundStyle(theme.brassBrightHighlight)
            ForEach(items, id: \.self) { line in
                Text("• \(line)")
                    .font(ArcaneTypography.captionNote)
                    .foregroundStyle(theme.secondaryText)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.inputSlotBackground.opacity(0.75))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    // MARK: - 3. 「玩家手卡」编辑与长图导出

    private var playerHandoutCard: some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                ArcaneSectionHeader("玩家手卡工坊（全团脱敏版）", subtitle: "自动剥离所有 GM 密注与私密速记") {
                    ArcaneButton("导出手卡长图", systemImage: "photo.on.rectangle.angled", variant: .brassPrimary, compact: true) {
                        viewModel.saveAndExportHandout()
                    }
                    .accessibilityIdentifier("sessionWrapUp.exportHandoutButton")
                }

                ArcaneTextEditor(
                    label: "剧情梗概",
                    placeholder: "概述本场小队的主要行动与转折…",
                    text: $viewModel.handoutSynopsis,
                    minHeight: 85,
                    inputIdentifier: "sessionWrapUp.handoutSynopsisField"
                )

                ArcaneTextEditor(
                    label: "下集悬念",
                    placeholder: "留给下周开团前的最后一句钩子…",
                    text: $viewModel.handoutTeaser,
                    minHeight: 65,
                    inputIdentifier: "sessionWrapUp.handoutTeaserField"
                )

                SessionHandoutStructuredListsPanel(
                    npcUpdates: $viewModel.handoutNPCUpdates,
                    questProgresses: $viewModel.handoutQuestProgresses,
                    onCopyPlainText: {
                        viewModel.copyPlainTextHandoutToPasteboard()
                    }
                )
            }
        }
    }

    // MARK: - 4. GM 私记火漆封存

    private func gmPrivateSealCard(session: SessionLog) -> some View {
        let isSealed = session.runtimeProfile.wrapUpArchive.isGMSecretArchiveSealed
        return ArcaneCard(accentColor: theme.waxSealCrimson, padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("GM 私记封存保险库", subtitle: isSealed ? "已火漆封存，手卡严格隔离" : "收团后建议火漆封存本幕暗线") {
                    HStack(spacing: 6) {
                        Button {
                            viewModel.isGMSecretsRevealed.toggle()
                        } label: {
                            ArcaneChipTag(
                                viewModel.isGMSecretsRevealed ? "收起" : "查阅",
                                systemImage: viewModel.isGMSecretsRevealed ? "eye.slash" : "eye",
                                tintColor: theme.brassPrimary
                            )
                        }
                        .buttonStyle(.plain)

                        ArcaneButton(
                            isSealed ? "启封" : "火漆封存",
                            systemImage: isSealed ? "lock.open" : "seal.fill",
                            variant: .crimsonDestructive,
                            compact: true
                        ) {
                            viewModel.toggleSealGMSecretArchive()
                        }
                        .accessibilityIdentifier("sessionWrapUp.sealGMSecretsButton")
                    }
                }

                if viewModel.isGMSecretsRevealed {
                    if !session.gmSecretNotes.isEmpty {
                        Text(session.gmSecretNotes)
                            .font(ArcaneTypography.captionNote)
                            .foregroundStyle(theme.primaryText)
                    }
                    if !viewModel.digest.gmSecretNoteSummaries.isEmpty {
                        ForEach(viewModel.digest.gmSecretNoteSummaries, id: \.self) { line in
                            Text(line)
                                .font(ArcaneTypography.captionNote)
                                .foregroundStyle(theme.secondaryText)
                        }
                    }
                    if session.gmSecretNotes.isEmpty && viewModel.digest.gmSecretNoteSummaries.isEmpty {
                        Text("本场尚未写下 GM 私密笔记。")
                            .font(ArcaneTypography.captionNote)
                            .foregroundStyle(theme.mutedText)
                    }
                } else {
                    Text("已封锁 \(viewModel.digest.gmSecretNoteSummaries.count) 条实时私密速记与主持人暗线备忘。")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.mutedText)
                }
            }
        }
    }
}
