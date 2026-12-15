//
//  SessionConsoleView.swift
//  LoomTable
//
//  【职责说明】：单屏集成「开团指挥台（Session Console）」与「场景编辑器 Sheet」——集成实时多段计时、场景切幕打点、Step 6 地图嵌入槽位、议程消费、出席点名、实时时间线笔记、快速掷骰、战斗入口与灵动岛控台。
//  【设计模式】：纯粹渲染视图 (Pure View) + MVVM。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸非标美学。
//

import SwiftUI

/// 【职责说明】：单屏开团台主视图。
/// 【设计模式】：MVVM View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SessionConsoleView: View {
    @Environment(\.arcaneTheme) private var theme
    @State private var viewModel: SessionConsoleViewModel
    private let container: AppContainer
    private let onPopBack: @MainActor () -> Void

    public init(sessionId: UUID, container: AppContainer, onPopBack: @escaping @MainActor () -> Void) {
        self.container = container
        self.onPopBack = onPopBack
        self._viewModel = State(initialValue: SessionConsoleViewModel(sessionId: sessionId, container: container))
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(
                title: viewModel.session?.formattedHeadline ?? "开团指挥台",
                subtitle: viewModel.campaign?.title ?? "SESSION CONSOLE",
                onBack: onPopBack
            ) {
                HStack(spacing: 6) {
                    liveActivityControlPill
                    if container.commandHistory.canUndo {
                        Button {
                            try? container.commandHistory.undoLast()
                        } label: {
                            Image(systemName: "arrow.uturn.backward")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(theme.brassBrightHighlight)
                                .frame(width: 32, height: 32)
                                .background(theme.cardSurface)
                                .clipShape(Circle())
                                .overlay { Circle().stroke(theme.brassBorderStroke.opacity(0.6), lineWidth: 1) }
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("sessionConsole.undoButton")
                    }
                }
            }

            if let session = viewModel.session {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: ArcaneMetrics.spacingM) {
                        chronometerCard(session: session)
                        activeSceneSpotlightCard(session: session)
                        quickActionDock(session: session)
                        consoleSubTabSection(session: session)
                    }
                    .padding(.horizontal, ArcaneMetrics.spacingM)
                    .padding(.top, ArcaneMetrics.spacingM)
                    .padding(.bottom, 120)
                }
            } else {
                ArcaneEmptyState(
                    title: "未找到该幕团务",
                    message: "请返回战役详情重新选择或创建一场团务。",
                    dieKind: .d20
                )
                .padding()
                Spacer()
            }
        }
        .navigationBarBackButtonHidden(true)
        .arcaneBackdrop(starSeed: 515, showStarMap: true)
    }

    @ViewBuilder
    private var liveActivityControlPill: some View {
        if let session = viewModel.session {
            HStack(spacing: 4) {
                Button {
                    viewModel.toggleLiveActivityEnabled()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: session.runtimeProfile.isLiveActivityEnabled ? "dot.radiowaves.left.and.right" : "bell.slash")
                            .font(.system(size: 11, weight: .bold))
                        Text(session.runtimeProfile.isLiveActivityEnabled ? "灵动岛" : "静默")
                            .font(ArcaneTypography.microRune)
                    }
                    .foregroundStyle(session.runtimeProfile.isLiveActivityEnabled ? theme.emeraldSuccess : theme.mutedText)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .background(theme.cardSurface)
                    .clipShape(Capsule())
                    .overlay {
                        Capsule().stroke(theme.brassBorderStroke.opacity(0.5), lineWidth: 1)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("sessionConsole.liveActivityToggle")

                if viewModel.activeEncounter != nil {
                    Button {
                        viewModel.toggleLiveActivityDisplayMode()
                    } label: {
                        Text(viewModel.liveActivityMode == .combat ? "战岛" : "团岛")
                            .font(ArcaneTypography.microRune)
                            .foregroundStyle(theme.candleAccent)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(theme.cardSurface)
                            .clipShape(Capsule())
                            .overlay {
                                Capsule().stroke(theme.candleAccent.opacity(0.6), lineWidth: 1)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("sessionConsole.liveActivityModeSwitch")
                }
            }
        }
    }

    // MARK: - 1. 实时计时与生命状态卡片

    private func chronometerCard(session: SessionLog) -> some View {
        let status = session.runtimeProfile.runtimeStatus
        return ArcaneCard(
            accentColor: Color(hex: status.accentHex),
            showContourBackdrop: true,
            contourSeed: 502,
            showCandleGlow: status == .running
        ) {
            VStack(spacing: 14) {
                HStack(spacing: 16) {
                    TimelineView(.periodic(from: .now, by: status == .running ? 1.0 : 15.0)) { context in
                        let elapsed = SessionTimingAndSceneEngine.elapsedSeconds(for: session, at: context.date)
                        BrassSessionChronometerCanvas(
                            elapsedSeconds: elapsed,
                            status: status,
                            referenceDate: context.date
                        )
                        .frame(width: 132, height: 132)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            ArcaneChipTag(viewModel.runtimeState.badgeLabel, tintColor: Color(hex: status.accentHex))
                            ArcaneChipTag("第 \(session.sessionNumber) 幕", tintColor: theme.brassBrightHighlight)
                        }

                        Text(session.title)
                            .font(ArcaneTypography.sectionHeader)
                            .foregroundStyle(theme.primaryText)

                        Text(viewModel.runtimeState.guidanceText)
                            .font(ArcaneTypography.captionNote)
                            .foregroundStyle(theme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)

                        HStack(spacing: 10) {
                            Label("议程 \(session.runtimeProfile.agendaCompletionCount)/\(session.runtimeProfile.agendaItems.count)", systemImage: "checklist")
                            Label("出席 \(session.runtimeProfile.presentPCCount)/\(max(session.runtimeProfile.totalPCCount, viewModel.campaignCharacters.count))", systemImage: "person.2.fill")
                        }
                        .font(ArcaneTypography.microRune)
                        .foregroundStyle(theme.brassPrimary)
                    }
                }

                HStack(spacing: 8) {
                    ArcaneButton("开团台模板", systemImage: "square.stack.3d.up.fill", variant: .ghostOutline, fullWidth: true, compact: true) {
                        viewModel.openTemplatePicker()
                    }
                    .accessibilityIdentifier("sessionConsole.applyTemplateButton")

                    if status == .running || status == .paused || status == .preparing {
                        let pacing = SessionPacingAndTemplateEngine.analyzePacing(
                            for: session,
                            targetDurationMinutes: max(60, session.durationMinutes > 0 ? session.durationMinutes : 180)
                        )
                        HStack(spacing: 5) {
                            Circle()
                                .fill(Color(hex: pacing.severity.accentHex))
                                .frame(width: 7, height: 7)
                            Text("\(pacing.severity.badgeLabel) · 余 \(pacing.remainingMinutes)m")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(Color(hex: pacing.severity.accentHex))
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(theme.inputSlotBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                }

                // 核心开团计时操控按钮组
                HStack(spacing: 8) {
                    if status == .preparing {
                        ArcaneButton("宣布开团", systemImage: "play.fill", variant: .brassPrimary, fullWidth: true) {
                            viewModel.startOrResume()
                        }
                        .accessibilityIdentifier("sessionConsole.startButton")
                    } else if status == .running {
                        ArcaneButton("暂停计时", systemImage: "pause.fill", variant: .parchmentSecondary, fullWidth: true) {
                            viewModel.pauseTimer()
                        }
                        .accessibilityIdentifier("sessionConsole.pauseButton")
                    } else if status == .paused || status == .concluded {
                        ArcaneButton("继续开团", systemImage: "play.fill", variant: .brassPrimary, fullWidth: true) {
                            viewModel.startOrResume()
                        }
                        .accessibilityIdentifier("sessionConsole.resumeButton")
                    }

                    if status == .running || status == .paused || status == .preparing {
                        ArcaneButton("结束收团", systemImage: "seal.fill", variant: .crimsonDestructive, fullWidth: true) {
                            viewModel.concludeAndOpenWrapUp()
                        }
                        .accessibilityIdentifier("sessionConsole.concludeButton")
                    } else {
                        ArcaneButton("收团台与手卡", systemImage: "doc.richtext", variant: .parchmentSecondary, fullWidth: true) {
                            viewModel.openWrapUpOnly()
                        }
                        .accessibilityIdentifier("sessionConsole.openWrapUpButton")
                    }
                }
            }
        }
    }

    // MARK: - 2. 当前场景聚光灯与切换条

    private func activeSceneSpotlightCard(session: SessionLog) -> some View {
        let activeScene = session.runtimeProfile.activeScene
        return ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader(
                    "当前场景焦点",
                    subtitle: activeScene == nil ? "添加或切换场景以开启分幕打点计时" : "切幕自动沉淀时间线并分摊耗时"
                ) {
                    ArcaneButton("新建场景", systemImage: "plus", variant: .parchmentSecondary, compact: true) {
                        viewModel.openAddSceneEditor()
                    }
                    .accessibilityIdentifier("sessionConsole.addSceneButton")
                }

                if let activeScene {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            ArcaneChipTag(activeScene.moodTag.displayName, systemImage: activeScene.moodTag.systemSymbol, tintColor: Color(hex: activeScene.moodTag.accentHex))
                            if !activeScene.locationName.isEmpty {
                                Button {
                                    viewModel.navigateToSceneLocation(activeScene)
                                } label: {
                                    ArcaneChipTag(activeScene.locationName, systemImage: "mappin.and.ellipse", tintColor: theme.brassBrightHighlight)
                                }
                                .buttonStyle(.plain)
                            }
                            Spacer()
                            TimelineView(.periodic(from: .now, by: session.runtimeProfile.runtimeStatus == .running ? 1 : 15)) { ctx in
                                let secs = SessionTimingAndSceneEngine.sceneElapsedSeconds(for: activeScene, at: ctx.date)
                                Text(SessionTimingAndSceneEngine.formattedClock(seconds: secs, forceHours: false))
                                    .font(ArcaneTypography.numericSmall)
                                    .foregroundStyle(theme.brassBrightHighlight)
                            }
                        }

                        Text(activeScene.title)
                            .font(ArcaneTypography.cardTitle)
                            .foregroundStyle(theme.primaryText)

                        if !activeScene.atmosphereNote.isEmpty {
                            Text(activeScene.atmosphereNote)
                                .font(ArcaneTypography.captionNote)
                                .foregroundStyle(theme.secondaryText)
                        }

                        if !activeScene.gmCueNote.isEmpty {
                            Text("GM 提示：\(activeScene.gmCueNote)")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.candleAccent)
                                .padding(8)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(theme.inputSlotBackground)
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }

                        // Step 6 嵌入地图 / 剧场模式预留接入点
                        HStack(spacing: 8) {
                            Image(systemName: "map.fill")
                                .font(.system(size: 13))
                                .foregroundStyle(theme.brassPrimary)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("嵌入地图 / 剧场模式接入点（Step 6 契约就绪）")
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(theme.primaryText)
                                Text("图层 \(activeScene.mapEmbedHook.mapLayerKey) · 网格 \(activeScene.mapEmbedHook.gridTypeRaw)（\(String(format: "%.1f", activeScene.mapEmbedHook.gridScaleMeters))m）")
                                    .font(.system(size: 10, design: .monospaced))
                                    .foregroundStyle(theme.mutedText)
                            }
                            Spacer()
                            ArcaneChipTag("Step 6 预留", tintColor: theme.astralIndigo)
                        }
                        .padding(10)
                        .background(theme.inputSlotBackground.opacity(0.85))
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(theme.brassBorderStroke.opacity(0.35), lineWidth: 0.9)
                        }
                        .accessibilityIdentifier("sessionConsole.mapHookSlot")
                    }
                }

                // 横向快速切幕条
                if !session.runtimeProfile.scenes.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(session.runtimeProfile.scenes) { scene in
                                let isActive = scene.id == activeScene?.id
                                Button {
                                    viewModel.switchScene(scene)
                                } label: {
                                    HStack(spacing: 5) {
                                        Image(systemName: isActive ? "sparkles" : scene.moodTag.systemSymbol)
                                            .font(.system(size: 11))
                                        Text(scene.title)
                                            .font(ArcaneTypography.captionNote.weight(isActive ? .bold : .medium))
                                    }
                                    .foregroundStyle(isActive ? theme.textOnBrassButton : theme.primaryText)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7)
                                    .background(isActive ? theme.brassBrightHighlight : theme.cardElevatedSurface)
                                    .clipShape(Capsule())
                                    .overlay {
                                        Capsule().stroke(theme.brassBorderStroke.opacity(0.5), lineWidth: 1)
                                    }
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("sessionConsole.sceneChip.\(scene.title)")
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - 3. 快捷桌台行动坞

    private func quickActionDock(session: SessionLog) -> some View {
        HStack(spacing: 8) {
            ArcaneButton("快速掷骰", systemImage: "die.face.5.fill", variant: .brassPrimary, fullWidth: true, compact: true) {
                viewModel.openQuickDice()
            }
            .accessibilityIdentifier("sessionConsole.quickDiceButton")

            ArcaneButton(
                viewModel.activeEncounter == nil ? "先攻台" : "战况追踪",
                systemImage: "bolt.shield.fill",
                variant: .parchmentSecondary,
                fullWidth: true,
                compact: true
            ) {
                viewModel.openCombatTracker()
            }
            .accessibilityIdentifier("sessionConsole.combatEntryButton")

            ArcaneButton("收团台", systemImage: "scroll.fill", variant: .ghostOutline, fullWidth: true, compact: true) {
                viewModel.openWrapUpOnly()
            }
            .accessibilityIdentifier("sessionConsole.wrapUpShortcutButton")
        }
    }

    // MARK: - 4. 四维集成工作区（议程 / 出席 / 实录 / 场景）

    private func consoleSubTabSection(session: SessionLog) -> some View {
        VStack(spacing: 12) {
            ArcaneSegmentedControl(
                options: SessionConsoleTab.allCases,
                selection: $viewModel.selectedTab
            ) { $0.displayName }

            switch viewModel.selectedTab {
            case .agenda:
                agendaPanel(session: session)
            case .attendance:
                attendancePanel(session: session)
            case .notes:
                VStack(spacing: ArcaneMetrics.spacingM) {
                    timelineNotesPanel(session: session)
                    SessionUnifiedFeedSection(
                        session: session,
                        diceRolls: viewModel.campaignDiceRolls,
                        encounters: viewModel.campaignEncounters,
                        includeSecrets: viewModel.showSecretNotes
                    ) { expr, title in
                        viewModel.openQuickDice(expression: expr, customLabel: title)
                    }
                }
            case .scenes:
                scenesManagementPanel(session: session)
            }
        }
    }

    private func agendaPanel(session: SessionLog) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                ArcaneSectionHeader("开团议程清单", subtitle: "自动消费 GM 备团工坊与本幕笔记") {
                    ArcaneButton("导入备团", systemImage: "wand.and.stars", variant: .parchmentSecondary, compact: true) {
                        viewModel.importFromGMPrep()
                    }
                    .accessibilityIdentifier("sessionConsole.importPrepButton")
                }

                HStack(spacing: 8) {
                    ArcaneTextField(
                        label: "",
                        placeholder: "追加临时桌台议程…",
                        text: $viewModel.customAgendaTitle,
                        inputIdentifier: "sessionConsole.agendaInputField"
                    )
                    ArcaneButton("添加", variant: .brassPrimary, compact: true) {
                        viewModel.addCustomAgenda()
                    }
                    .accessibilityIdentifier("sessionConsole.addAgendaButton")
                }

                if session.runtimeProfile.agendaItems.isEmpty {
                    Text("尚未加载议程，点击右上角「导入备团」即可一键同步本战役的悬念、线索与遭遇提醒。")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.mutedText)
                } else {
                    ForEach(session.runtimeProfile.agendaItems) { item in
                        HStack(alignment: .top, spacing: 10) {
                            Button {
                                viewModel.toggleAgenda(item)
                            } label: {
                                Image(systemName: item.isCompleted ? "checkmark.seal.fill" : "circle")
                                    .font(.system(size: 18))
                                    .foregroundStyle(item.isCompleted ? theme.emeraldSuccess : theme.brassPrimary)
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("sessionConsole.agendaToggle.\(item.title)")

                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.title)
                                    .font(ArcaneTypography.captionNote.weight(.semibold))
                                    .strikethrough(item.isCompleted)
                                    .foregroundStyle(item.isCompleted ? theme.mutedText : theme.primaryText)
                                if !item.detail.isEmpty {
                                    Text(item.detail)
                                        .font(ArcaneTypography.microRune)
                                        .foregroundStyle(theme.secondaryText)
                                }
                            }
                            Spacer()
                            ArcaneChipTag(item.categoryLabel, tintColor: theme.brassPrimary)
                        }
                        .padding(10)
                        .background(theme.inputSlotBackground.opacity(0.75))
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                }
            }
        }
    }

    private func attendancePanel(session: SessionLog) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                ArcaneSectionHeader("PC / NPC 出席追踪", subtitle: "点击状态徽章切换；PC 缺席自动生成悬念钩子")

                let pcRecords = session.runtimeProfile.attendanceRecords.filter { $0.kind == .playerCharacter }
                if pcRecords.isEmpty {
                    Text("本战役尚未编入 PC 角色。")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.mutedText)
                } else {
                    ForEach(pcRecords) { rec in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(rec.displayName)
                                        .font(ArcaneTypography.cardTitle)
                                        .foregroundStyle(theme.primaryText)
                                    if !rec.playerName.isEmpty {
                                        Text("玩家：\(rec.playerName)")
                                            .font(ArcaneTypography.microRune)
                                            .foregroundStyle(theme.secondaryText)
                                    }
                                }
                                Spacer()
                                Button {
                                    viewModel.cycleAttendance(for: rec)
                                } label: {
                                    ArcaneChipTag(rec.status.displayName, tintColor: Color(hex: rec.status.accentHex))
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("sessionConsole.attendance.\(rec.displayName)")
                            }

                            if !rec.absenceSuspenseHook.isEmpty {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("缺席悬念：\(rec.absenceSuspenseHook)")
                                        .font(ArcaneTypography.captionNote)
                                        .foregroundStyle(theme.candleAccent)
                                    ArcaneButton("写入下集悬念", systemImage: "pin.fill", variant: .ghostOutline, compact: true) {
                                        viewModel.adoptAbsenceHookIntoCliffhanger(rec.absenceSuspenseHook)
                                    }
                                }
                                .padding(8)
                                .background(theme.inputSlotBackground)
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            }
                        }
                        .padding(10)
                        .background(theme.cardElevatedSurface.opacity(0.6))
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }

                if !viewModel.campaignNPCs.isEmpty {
                    ArcaneDivider()
                    Text("关联 NPC 登场点名")
                        .font(ArcaneTypography.captionNote.weight(.semibold))
                        .foregroundStyle(theme.secondaryText)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(viewModel.campaignNPCs) { npc in
                                let isActive = session.runtimeProfile.attendanceRecords.contains {
                                    $0.entityId == npc.id && $0.kind == .npc && $0.status.countsAsActiveAtTable
                                }
                                Button {
                                    viewModel.toggleNPCAttendance(npc)
                                } label: {
                                    ArcaneChipTag(
                                        isActive ? "✓ \(npc.name)" : npc.name,
                                        systemImage: "person.fill",
                                        tintColor: isActive ? theme.emeraldSuccess : theme.mutedText
                                    )
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("sessionConsole.npcAttendance.\(npc.name)")
                            }
                        }
                    }
                }
            }
        }
    }

    private func timelineNotesPanel(session: SessionLog) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                ArcaneSectionHeader("时间线实时笔记", subtitle: "自动打点时间码与当前幕次，支持 [[双向链接]]") {
                    Button {
                        viewModel.showSecretNotes.toggle()
                    } label: {
                        ArcaneChipTag(
                            viewModel.showSecretNotes ? "显示私记" : "仅公开",
                            systemImage: viewModel.showSecretNotes ? "eye" : "eye.slash",
                            tintColor: theme.waxSealCrimson
                        )
                    }
                    .buttonStyle(.plain)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(SessionNoteCategory.allCases) { cat in
                            let selected = viewModel.noteCategory == cat
                            Button {
                                viewModel.noteCategory = cat
                                if cat == .gmSecret { viewModel.noteIsGMSecret = true }
                            } label: {
                                ArcaneChipTag(
                                    cat.displayName,
                                    systemImage: cat.systemSymbol,
                                    tintColor: selected ? theme.brassBrightHighlight : theme.mutedText
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                HStack(spacing: 8) {
                    ArcaneTextField(
                        label: "",
                        placeholder: "记录台词、线索、抉择或 [[Wiki 条目]]…",
                        text: $viewModel.noteDraftText,
                        inputIdentifier: "sessionConsole.noteInputField"
                    )
                    ArcaneButton("记入", variant: .brassPrimary, compact: true) {
                        viewModel.submitTimelineNote()
                    }
                    .accessibilityIdentifier("sessionConsole.addNoteButton")
                }

                ArcaneToggleRow(
                    title: "标为 GM 私密笔记（不导出至玩家手卡）",
                    systemImage: "lock.shield",
                    isOn: $viewModel.noteIsGMSecret
                )

                let visibleNotes = session.runtimeProfile.timelineNotes
                    .filter { viewModel.showSecretNotes || !$0.isGMSecret }
                    .reversed()

                if visibleNotes.isEmpty {
                    Text("尚未记录实录，开团期间的每条速记都会挂载精确时间线。")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.mutedText)
                } else {
                    ForEach(Array(visibleNotes)) { note in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 6) {
                                Text(note.formattedOffsetClock)
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(theme.brassBrightHighlight)
                                ArcaneChipTag(
                                    note.category.displayName,
                                    systemImage: note.category.systemSymbol,
                                    tintColor: note.isGMSecret ? theme.waxSealCrimson : theme.brassPrimary
                                )
                                if !note.sceneTitle.isEmpty {
                                    Text("· \(note.sceneTitle)")
                                        .font(ArcaneTypography.microRune)
                                        .foregroundStyle(theme.mutedText)
                                }
                            }
                            WikiRichLinkedTextView(
                                text: note.content,
                                refs: viewModel.allWikiRefs,
                                onTapResolvedLink: { ref in
                                    container.router.pushWikiEntry(campaignId: session.campaignId, kind: ref.kind, entityId: ref.id)
                                }
                            )
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(theme.inputSlotBackground.opacity(0.8))
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                }
            }
        }
    }

    private func scenesManagementPanel(session: SessionLog) -> some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                ArcaneSectionHeader("场景序列与耗时分布") {
                    ArcaneButton("新增场景", systemImage: "plus", variant: .brassPrimary, compact: true) {
                        viewModel.openAddSceneEditor()
                    }
                }

                let breakdown = SessionTimingAndSceneEngine.sceneBreakdown(for: session)
                SceneDurationBreakdownBar(breakdown: breakdown)

                if session.runtimeProfile.scenes.isEmpty {
                    Text("点击「新增场景」排布本场幕次，切幕时将自动分摊打点计时。")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.mutedText)
                } else {
                    ForEach(session.runtimeProfile.scenes) { scene in
                        let isActive = scene.id == session.runtimeProfile.activeScene?.id
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 6) {
                                    Text(scene.title)
                                        .font(ArcaneTypography.cardTitle)
                                        .foregroundStyle(theme.primaryText)
                                    if isActive {
                                        ArcaneChipTag("当前幕", tintColor: theme.emeraldSuccess)
                                    }
                                }
                                Text("\(scene.moodTag.displayName) · \(scene.locationName.isEmpty ? "自由场景" : scene.locationName) · \(SessionTimingAndSceneEngine.formattedClock(seconds: scene.elapsedSeconds(), forceHours: false))")
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(theme.secondaryText)
                            }
                            Spacer()
                            ArcaneButton(isActive ? "进行中" : "切入", variant: isActive ? .ghostOutline : .parchmentSecondary, compact: true) {
                                viewModel.switchScene(scene)
                            }
                            Button {
                                viewModel.openEditSceneEditor(scene)
                            } label: {
                                Image(systemName: "pencil")
                                    .font(.system(size: 13))
                                    .foregroundStyle(theme.brassPrimary)
                                    .frame(width: 30, height: 30)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(10)
                        .background(theme.inputSlotBackground.opacity(0.75))
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                }
            }
        }
    }
}

// MARK: - 场景编辑弹窗 Sheet

/// 【职责说明】：创建或编辑 Session 内场景条目的非标弹窗（支持套用原创场景模板、关联战役地点与 Step 6 地图层配置）。
/// 【设计模式】：MVVM Sheet View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SessionSceneEditorSheet: View {
    @Environment(\.arcaneTheme) private var theme
    private let sessionId: UUID
    private let editingScene: SessionSceneEntry?
    private let container: AppContainer

    @State private var title: String = ""
    @State private var moodTag: SceneMoodTag = .exploration
    @State private var selectedLocationId: UUID? = nil
    @State private var atmosphereNote: String = ""
    @State private var gmCueNote: String = ""
    @State private var activateImmediately: Bool = true
    @State private var locations: [Location] = []

    public init(sessionId: UUID, editing: SessionSceneEntry? = nil, container: AppContainer) {
        self.sessionId = sessionId
        self.editingScene = editing
        self.container = container
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(title: editingScene == nil ? "新增开团场景" : "编辑场景条目", subtitle: "SCENE STAGING") {
                HStack(spacing: 8) {
                    ArcaneButton("取消", variant: .ghostOutline, compact: true) {
                        container.router.dismissSheet()
                    }
                    ArcaneButton("保存", variant: .brassPrimary, compact: true) {
                        saveScene()
                    }
                    .accessibilityIdentifier("sceneEditor.saveButton")
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    if editingScene == nil {
                        ArcaneCard(padding: 14) {
                            VStack(alignment: .leading, spacing: 8) {
                                ArcaneSectionHeader("原创起手场景模板", subtitle: "一键套用即刻开演")
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        ForEach(SessionRuntimeTemplateCatalog.scenePresets) { preset in
                                            Button {
                                                title = preset.title
                                                moodTag = preset.mood
                                                atmosphereNote = preset.atmosphere
                                                gmCueNote = preset.gmCue
                                            } label: {
                                                ArcaneChipTag(preset.title, systemImage: preset.mood.systemSymbol, tintColor: Color(hex: preset.mood.accentHex))
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    ArcaneCard(padding: 14) {
                        VStack(alignment: .leading, spacing: 12) {
                            ArcaneTextField(
                                label: "场景标题",
                                placeholder: "例如：钟楼地下密室对峙",
                                text: $title,
                                inputIdentifier: "sceneEditor.titleField"
                            )

                            Text("戏剧基调")
                                .font(ArcaneTypography.captionNote.weight(.semibold))
                                .foregroundStyle(theme.secondaryText)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(SceneMoodTag.allCases) { tag in
                                        Button {
                                            moodTag = tag
                                        } label: {
                                            ArcaneChipTag(
                                                tag.displayName,
                                                systemImage: tag.systemSymbol,
                                                tintColor: moodTag == tag ? Color(hex: tag.accentHex) : theme.mutedText
                                            )
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }

                            if !locations.isEmpty {
                                Text("关联设定集地点（同步 Step 6 地图钩子）")
                                    .font(ArcaneTypography.captionNote.weight(.semibold))
                                    .foregroundStyle(theme.secondaryText)
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        Button {
                                            selectedLocationId = nil
                                        } label: {
                                            ArcaneChipTag("自由地点", tintColor: selectedLocationId == nil ? theme.brassBrightHighlight : theme.mutedText)
                                        }
                                        .buttonStyle(.plain)

                                        ForEach(locations) { loc in
                                            Button {
                                                selectedLocationId = loc.id
                                            } label: {
                                                ArcaneChipTag(
                                                    loc.name,
                                                    systemImage: "mappin.and.ellipse",
                                                    tintColor: selectedLocationId == loc.id ? theme.emeraldSuccess : theme.mutedText
                                                )
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                            }

                            ArcaneTextEditor(
                                label: "感官与氛围描写",
                                placeholder: "描述光线、声响、气味与环境交互细节…",
                                text: $atmosphereNote,
                                minHeight: 80
                            )

                            ArcaneTextEditor(
                                label: "GM 私密调度提示",
                                placeholder: "关键检定 DC、触发伏兵条件…",
                                text: $gmCueNote,
                                minHeight: 70
                            )

                            if editingScene == nil {
                                ArcaneToggleRow(
                                    title: "保存后立即切入本场景并打点计时",
                                    systemImage: "play.circle",
                                    isOn: $activateImmediately
                                )
                            }
                        }
                    }
                }
                .padding(ArcaneMetrics.spacingM)
            }
        }
        .arcaneBackdrop(starSeed: 525, showStarMap: false)
        .onAppear {
            loadInitialData()
        }
    }

    private func loadInitialData() {
        if let session = try? container.sessionRepository.fetchSession(id: sessionId) {
            locations = (try? container.locationRepository.fetchLocations(campaignId: session.campaignId)) ?? []
        }
        if let editingScene {
            title = editingScene.title
            moodTag = editingScene.moodTag
            selectedLocationId = editingScene.locationId
            atmosphereNote = editingScene.atmosphereNote
            gmCueNote = editingScene.gmCueNote
        }
    }

    private func saveScene() {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty,
              let current = try? container.sessionRepository.fetchSession(id: sessionId) else {
            container.router.showToast("请填写场景标题", tone: .crimsonAlert)
            return
        }

        let matchedLocation = locations.first(where: { $0.id == selectedLocationId })
        let hook = matchedLocation.map { SessionTimingAndSceneEngine.makeMapHook(from: $0) } ?? SessionSceneMapHook()

        let updated: SessionLog
        if var existing = editingScene {
            existing.title = cleanTitle
            existing.moodTag = moodTag
            existing.locationId = matchedLocation?.id
            existing.locationName = matchedLocation?.name ?? ""
            existing.atmosphereNote = atmosphereNote.trimmingCharacters(in: .whitespacesAndNewlines)
            existing.gmCueNote = gmCueNote.trimmingCharacters(in: .whitespacesAndNewlines)
            existing.mapEmbedHook = hook
            updated = SessionTimingAndSceneEngine.updateScene(existing, in: current)
        } else {
            let entry = SessionSceneEntry(
                title: cleanTitle,
                locationId: matchedLocation?.id,
                locationName: matchedLocation?.name ?? "",
                atmosphereNote: atmosphereNote.trimmingCharacters(in: .whitespacesAndNewlines),
                moodTag: moodTag,
                gmCueNote: gmCueNote.trimmingCharacters(in: .whitespacesAndNewlines),
                mapEmbedHook: hook
            )
            updated = SessionTimingAndSceneEngine.addScene(entry, to: current, activateImmediately: activateImmediately)
        }

        let cmd = MutateSessionRuntimeCommand(
            previous: current,
            updated: updated,
            actionTitle: editingScene == nil ? "新增场景「\(cleanTitle)」" : "更新场景「\(cleanTitle)」",
            repository: container.sessionRepository,
            eventBus: container.eventBus
        )
        try? container.commandHistory.perform(cmd)
        container.router.dismissSheet()
    }
}
