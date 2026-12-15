//
//  SessionViews.swift
//  LoomTable
//
//  【职责说明】：提供团务日志详情卷宗页、团务日志创建/编辑弹窗及 NPC 只读检视弹窗视图。
//  【设计模式】：纯粹渲染视图 (Pure View)。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import SwiftUI

/// 【职责说明】：团务日志详情视图（含火漆密注开关与生命周期推进）。
/// 【设计模式】：MVVM View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SessionDetailView: View {
    @Environment(\.arcaneTheme) private var theme
    @State private var viewModel: SessionDetailViewModel
    private let container: AppContainer
    private let onPopBack: @MainActor () -> Void

    public init(sessionId: UUID, container: AppContainer, onPopBack: @escaping @MainActor () -> Void) {
        self.container = container
        self.onPopBack = onPopBack
        self._viewModel = State(initialValue: SessionDetailViewModel(sessionId: sessionId, container: container))
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(
                title: viewModel.session?.formattedHeadline ?? "团务卷宗",
                subtitle: viewModel.lifecycleState.badgeLabel,
                onBack: onPopBack
            ) {
                HStack(spacing: 8) {
                    ArcaneButton("编辑", systemImage: "pencil", variant: .parchmentSecondary, compact: true) {
                        viewModel.openEdit()
                    }
                    .accessibilityIdentifier("sessionDetail.editButton")

                    Button {
                        viewModel.requestDelete(onDeletedPop: onPopBack)
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(theme.waxSealCrimson)
                            .frame(width: 34, height: 34)
                            .background(theme.cardSurface)
                            .clipShape(Circle())
                            .overlay {
                                Circle().stroke(theme.waxSealCrimson.opacity(0.6), lineWidth: 1)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("sessionDetail.deleteButton")
                }
            }

            if let session = viewModel.session {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: ArcaneMetrics.spacingM) {
                        ArcaneCard(showContourBackdrop: true, contourSeed: 613, showCandleGlow: true) {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    ArcaneChipTag(viewModel.lifecycleState.badgeLabel, tintColor: viewModel.lifecycleState.isWaxSealed ? theme.waxSealCrimson : theme.brassBrightHighlight)
                                    ArcaneChipTag(session.formattedDuration, systemImage: "clock")
                                    Spacer()
                                    Text(session.playedAt.formatted(date: .abbreviated, time: .omitted))
                                        .font(ArcaneTypography.microRune)
                                        .foregroundStyle(theme.mutedText)
                                }

                                Text(session.formattedHeadline)
                                    .font(ArcaneTypography.pageTitle)
                                    .foregroundStyle(theme.primaryText)

                                if !session.inGameDateRange.isEmpty {
                                    Text("纪元时段：\(session.inGameDateRange)")
                                        .font(ArcaneTypography.captionNote)
                                        .foregroundStyle(theme.brassPrimary)
                                }

                                if let nextTitle = viewModel.lifecycleState.nextActionTitle {
                                    ArcaneButton(nextTitle, systemImage: "seal.fill", variant: .brassPrimary, fullWidth: true) {
                                        viewModel.advancePrimaryPhase()
                                    }
                                    .accessibilityIdentifier("sessionDetail.advancePhaseButton")
                                }

                                ArcaneButton(
                                    viewModel.isSyncedToChronicle ? "查看编年史时间线" : "摘取入编年史",
                                    systemImage: "hourglass",
                                    variant: .parchmentSecondary,
                                    fullWidth: true
                                ) {
                                    viewModel.exportToChronicle()
                                }
                                .accessibilityIdentifier("sessionDetail.exportChronicleButton")

                                HStack(spacing: 8) {
                                    ArcaneButton("开团指挥台", systemImage: "timer", variant: .parchmentSecondary, fullWidth: true, compact: true) {
                                        container.sensoryDispatcher.dispatch(.brassLatch)
                                        container.router.pushSessionConsole(session.id)
                                    }
                                    .accessibilityIdentifier("sessionDetail.openConsoleButton")

                                    ArcaneButton("收团台与手卡", systemImage: "scroll.fill", variant: .ghostOutline, fullWidth: true, compact: true) {
                                        container.sensoryDispatcher.dispatch(.parchmentTurn)
                                        container.router.pushSessionWrapUp(session.id)
                                    }
                                    .accessibilityIdentifier("sessionDetail.openWrapUpButton")
                                }
                            }
                        }

                        if !viewModel.featuredLocations.isEmpty {
                            ArcaneCard(padding: 14) {
                                VStack(alignment: .leading, spacing: 8) {
                                    ArcaneSectionHeader("本幕足迹地点")
                                    ScrollView(.horizontal, showsIndicators: false) {
                                        HStack(spacing: 8) {
                                            ForEach(viewModel.featuredLocations) { loc in
                                                Button {
                                                    container.router.pushWikiEntry(campaignId: loc.campaignId, kind: .location, entityId: loc.id)
                                                } label: {
                                                    ArcaneChipTag(loc.name, systemImage: "mappin.and.ellipse", tintColor: Color(hex: WikiEntityKind.location.accentHex))
                                                }
                                                .buttonStyle(.plain)
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        if !viewModel.participants.isEmpty {
                            ArcaneCard(padding: 14) {
                                VStack(alignment: .leading, spacing: 8) {
                                    ArcaneSectionHeader("本幕参团冒险者")
                                    ScrollView(.horizontal, showsIndicators: false) {
                                        HStack(spacing: 8) {
                                            ForEach(viewModel.participants) { char in
                                                ArcaneChipTag(char.name, systemImage: "person.fill", tintColor: Color(hex: char.accentHex))
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        if !session.summary.isEmpty || !session.chronicleNotes.isEmpty {
                            ArcaneCard(padding: 14) {
                                VStack(alignment: .leading, spacing: 10) {
                                    ArcaneSectionHeader("公开冒险战报", subtitle: "支持点击 [[双向链接]] 直达 Wiki")
                                    if !session.summary.isEmpty {
                                        WikiRichLinkedTextView(
                                            text: session.summary,
                                            refs: viewModel.allRefs,
                                            onTapResolvedLink: { ref in
                                                container.router.pushWikiEntry(campaignId: session.campaignId, kind: ref.kind, entityId: ref.id)
                                            }
                                        )
                                    }
                                    if !session.chronicleNotes.isEmpty {
                                        ArcaneDivider()
                                        WikiRichLinkedTextView(
                                            text: session.chronicleNotes,
                                            refs: viewModel.allRefs,
                                            onTapResolvedLink: { ref in
                                                container.router.pushWikiEntry(campaignId: session.campaignId, kind: ref.kind, entityId: ref.id)
                                            }
                                        )
                                    }
                                }
                            }
                        }

                        if !session.gmSecretNotes.isEmpty {
                            ArcaneCard(accentColor: theme.waxSealCrimson, padding: 14) {
                                VStack(alignment: .leading, spacing: 10) {
                                    ArcaneSectionHeader("主持人火漆密注") {
                                        ArcaneButton(
                                            viewModel.isSecretRevealed ? "加封" : "揭封",
                                            systemImage: viewModel.isSecretRevealed ? "lock" : "lock.open",
                                            variant: .crimsonDestructive,
                                            compact: true
                                        ) {
                                            viewModel.toggleSecretSeal()
                                        }
                                    }

                                    if viewModel.isSecretRevealed {
                                        Text(session.gmSecretNotes)
                                            .font(ArcaneTypography.bodyNarrative)
                                            .foregroundStyle(theme.primaryText)
                                            .lineSpacing(4)
                                    } else {
                                        HStack(spacing: 12) {
                                            WaxSealCanvas(sealColor: theme.waxSealCrimson, emblem: .waxSeal)
                                                .frame(width: 40, height: 40)
                                            Text("内容已加盖朱砂火漆印记防误窥，点击右上角「揭封」查看伏笔笔记。")
                                                .font(ArcaneTypography.captionNote)
                                                .foregroundStyle(theme.secondaryText)
                                        }
                                    }
                                }
                            }
                        }

                        if !session.cliffhanger.isEmpty {
                            ArcaneCard(padding: 14) {
                                VStack(alignment: .leading, spacing: 6) {
                                    ArcaneSectionHeader("下回悬念钩子")
                                    Text(session.cliffhanger)
                                        .font(ArcaneTypography.bodyNarrative)
                                        .foregroundStyle(theme.candleAccent)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, ArcaneMetrics.spacingM)
                    .padding(.top, ArcaneMetrics.spacingM)
                    .padding(.bottom, 120)
                }
            } else {
                ArcaneEmptyState(title: "团务记录已移除", message: "可通过底部撤销条恢复此记录。", dieKind: .d10)
                    .padding()
                Spacer()
            }
        }
        .navigationBarBackButtonHidden(true)
        .arcaneBackdrop(starSeed: 311, showStarMap: true)
    }
}

/// 【职责说明】：团务日志创建与编辑表单 Sheet。
/// 【设计模式】：MVVM View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SessionEditorSheet: View {
    @Environment(\.arcaneTheme) private var theme
    @State private var viewModel: SessionEditorViewModel
    private let container: AppContainer

    public init(container: AppContainer, campaignId: UUID, editing session: SessionLog? = nil) {
        self.container = container
        self._viewModel = State(initialValue: SessionEditorViewModel(
            container: container,
            campaignId: campaignId,
            editing: session
        ))
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(
                title: viewModel.isEditing ? "修订团务日志" : "录入新团务",
                subtitle: "SESSION CHRONICLE"
            ) {
                ArcaneButton("取消", variant: .ghostOutline, compact: true) {
                    container.router.dismissSheet()
                }
                .accessibilityIdentifier("sessionEditor.cancelButton")
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    ArcaneCard {
                        VStack(alignment: .leading, spacing: 12) {
                            ArcaneSectionHeader("开团场次信息")

                            ArcaneStepper(title: "团务幕次序号", value: $viewModel.sessionNumber, range: 1...999)

                            ArcaneTextField(
                                label: "章节标题（必填）",
                                placeholder: "例如：雾夜石堤下的铜钟共鸣",
                                text: $viewModel.title,
                                systemImage: "scroll",
                                errorMessage: viewModel.titleError,
                                inputIdentifier: "sessionEditor.titleField"
                            )

                            DatePicker("开团日期", selection: $viewModel.playedAt, displayedComponents: .date)
                                .font(ArcaneTypography.bodyNarrative)
                                .foregroundStyle(theme.primaryText)
                                .tint(theme.brassPrimary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(theme.inputSlotBackground)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                            ArcaneStepper(title: "开团时长（分钟）", value: $viewModel.durationMinutes, range: 30...720, step: 30)

                            ArcaneTextField(
                                label: "游戏内经历时段",
                                placeholder: "如：霜降月 15 日夜",
                                text: $viewModel.inGameDateRange,
                                systemImage: "moon"
                            )

                            ArcaneSegmentedControl(options: SessionPhase.allCases, selection: $viewModel.phase) {
                                $0.displayName
                            }
                        }
                    }

                    if !viewModel.campaignCharacters.isEmpty {
                        ArcaneCard {
                            VStack(alignment: .leading, spacing: 10) {
                                ArcaneSectionHeader("参团冒险者点名")
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        ForEach(viewModel.campaignCharacters) { char in
                                            ArcaneChipTag(
                                                char.name,
                                                isSelected: viewModel.selectedParticipantIds.contains(char.id)
                                            ) {
                                                viewModel.toggleParticipant(char.id)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    ArcaneCard {
                        VStack(alignment: .leading, spacing: 12) {
                            ArcaneSectionHeader("战报与密注笔记")

                            ArcaneTextEditor(
                                label: "一句话摘要",
                                placeholder: "概括本幕发生的核心转折...",
                                text: $viewModel.summary,
                                minHeight: 72,
                                inputIdentifier: "sessionEditor.summaryEditor"
                            )

                            ArcaneTextEditor(
                                label: "详细编年笔记",
                                placeholder: "记录关键检定、对话、线索发现与战斗经过...",
                                text: $viewModel.chronicleNotes,
                                minHeight: 110,
                                inputIdentifier: "sessionEditor.notesEditor"
                            )

                            ArcaneTextEditor(
                                label: "GM 火漆密注（仅主持人）",
                                placeholder: "记录尚未向玩家揭晓的真相与幕后动向...",
                                text: $viewModel.gmSecretNotes,
                                minHeight: 74
                            )

                            ArcaneTextField(
                                label: "下回悬念钩子",
                                placeholder: "停在最扣人心弦的那一秒...",
                                text: $viewModel.cliffhanger,
                                systemImage: "bolt"
                            )
                        }
                    }
                }
                .padding(ArcaneMetrics.spacingM)
                .padding(.bottom, 16)
            }

            VStack(spacing: 0) {
                ArcaneDivider()
                ArcaneButton(
                    viewModel.isEditing ? "保存团务修订" : "落笔归档",
                    systemImage: "checkmark.seal.fill",
                    variant: .brassPrimary,
                    fullWidth: true
                ) {
                    viewModel.save()
                }
                .accessibilityIdentifier("sessionEditor.saveButton")
                .padding(.horizontal, ArcaneMetrics.spacingM)
                .padding(.vertical, 10)
            }
            .background(theme.navigationBarBackground.opacity(0.95))
        }
        .arcaneBackdrop(starSeed: 73, showStarMap: true)
    }
}

/// 【职责说明】：NPC 快速检视弹窗（让内置示例战役里的原创 NPC 在第 1 步即具备完整可交互查看体验）。
/// 【设计模式】：只读检视卡片视图。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct NPCInspectorSheet: View {
    @Environment(\.arcaneTheme) private var theme
    public let npc: NPC
    private let onDismiss: () -> Void

    public init(npc: NPC, onDismiss: @escaping () -> Void) {
        self.npc = npc
        self.onDismiss = onDismiss
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(title: npc.name, subtitle: npc.titleOrRole) {
                ArcaneButton("关闭", variant: .ghostOutline, compact: true, action: onDismiss)
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    ArcaneCard(showContourBackdrop: true, contourSeed: 409, showCandleGlow: true) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 14) {
                                ArcaneSigilCanvas(emblem: npc.emblem)
                                    .frame(width: 54, height: 54)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(npc.name)
                                        .font(ArcaneTypography.pageTitle)
                                        .foregroundStyle(theme.primaryText)
                                    Text("\(npc.speciesOrOrigin) · \(npc.titleOrRole)")
                                        .font(ArcaneTypography.captionNote)
                                        .foregroundStyle(theme.secondaryText)
                                }
                            }
                            HStack(spacing: 8) {
                                ArcaneChipTag(npc.disposition.displayName, tintColor: theme.brassBrightHighlight)
                                ArcaneChipTag(npc.vitalStatus.displayName, tintColor: theme.emeraldSuccess)
                                ArcaneChipTag("AC \(npc.combatArmorClass) · HP \(npc.combatMaxHP)", tintColor: theme.candleAccent)
                            }
                        }
                    }

                    ArcaneCard(padding: 14) {
                        VStack(alignment: .leading, spacing: 10) {
                            npcField(label: "外貌特征", value: npc.appearanceSummary)
                            npcField(label: "谈吐与口癖", value: npc.voiceAndMannerisms)
                            npcField(label: "公开诉求", value: npc.publicGoals)
                            npcField(label: "隐藏议程 (GM)", value: npc.secretAgenda)
                            npcField(label: "速查战斗备注", value: npc.quickStatNotes)
                        }
                    }
                }
                .padding(ArcaneMetrics.spacingM)
            }
        }
        .arcaneBackdrop(starSeed: 515, showStarMap: true)
    }

    @ViewBuilder
    private func npcField(label: String, value: String) -> some View {
        if !value.isEmpty {
            VStack(alignment: .leading, spacing: 3) {
                Text(label)
                    .font(ArcaneTypography.microRune)
                    .foregroundStyle(theme.brassPrimary)
                Text(value)
                    .font(ArcaneTypography.captionNote)
                    .foregroundStyle(theme.secondaryText)
                    .lineSpacing(3)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(theme.inputSlotBackground)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
    }
}
