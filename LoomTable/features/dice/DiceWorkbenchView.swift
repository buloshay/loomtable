//
//  DiceWorkbenchView.swift
//  LoomTable
//
//  【职责说明】：实现「织局 LoomTable」奥术物理骰子盘主视图（2D 物理桌面、全语法表达式台、多面骰快捷盘、材质与模式选择器、概率图、预设库与战报回放）。
//  【设计模式】：MVVM View + 组合子视图。
//  【设计原则】：遵循单一职责原则 (SRP) 与星图羊皮纸非标设计规范（零系统裸外观）。
//

import SwiftUI

/// 【职责说明】：奥术多面骰盘主界面，既可作为主 Tab 独立运行，也可从角色卡/战役详情作为模态快捷骰盘弹出。
/// 【设计模式】：MVVM View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct DiceWorkbenchView: View {
    @Environment(\.arcaneTheme) private var theme
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: DiceWorkbenchViewModel
    private let container: AppContainer
    private let isModalPresentation: Bool

    @State private var customModLabel: String = ""
    @State private var customModValue: Int = 2
    @State private var customModCategory: DiceModifierCategory = .temporary

    public init(
        container: AppContainer,
        launchContext: DiceQuickLaunchContext? = nil,
        isModalPresentation: Bool = false
    ) {
        self.container = container
        self.isModalPresentation = isModalPresentation
        self._viewModel = State(
            initialValue: DiceWorkbenchViewModel(container: container, launchContext: launchContext)
        )
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(
                title: "奥术骰盘",
                subtitle: "ARCANE POLYHEDRAL ENGINE"
            ) {
                HStack(spacing: 8) {
                    Button {
                        viewModel.isPrivateToGM.toggle()
                        container.sensoryDispatcher.dispatch(.brassLatch)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: viewModel.isPrivateToGM ? "eye.slash.fill" : "eye.fill")
                            Text(viewModel.isPrivateToGM ? "暗骰" : "公开")
                        }
                        .font(ArcaneTypography.microRune)
                        .foregroundStyle(viewModel.isPrivateToGM ? theme.textOnBrassButton : theme.secondaryText)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(viewModel.isPrivateToGM ? theme.astralIndigo : theme.cardSurface)
                        .clipShape(Capsule())
                        .overlay {
                            Capsule().stroke(theme.brassBorderStroke.opacity(0.45), lineWidth: 1)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("dice.gmPrivateToggle")

                    if isModalPresentation {
                        ArcaneButton("收起", variant: .parchmentSecondary, compact: true) {
                            dismiss()
                        }
                    }
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    // 1. 2D 物理刚体投掷桌面 + 实时结果横幅
                    physicsArenaSection

                    // 2. 表达式编辑条 + 容错诊断 + 一键掷骰按钮
                    expressionComposerCard

                    // 3. 四维功能分区切换器（快捷骰盘 / 概率预览 / 预设库 / 历史战报）
                    ArcaneSegmentedControl(
                        options: DiceWorkbenchSection.allCases,
                        selection: $viewModel.activeSection
                    ) { $0.title }

                    switch viewModel.activeSection {
                    case .quickTray:
                        quickTrayAndContextPanel
                    case .probability:
                        DiceProbabilityPreviewPanel(viewModel: viewModel)
                    case .presets:
                        DicePresetsPanel(viewModel: viewModel)
                    case .history:
                        DiceHistoryPanel(viewModel: viewModel)
                    }
                }
                .padding(.horizontal, ArcaneMetrics.spacingM)
                .padding(.top, ArcaneMetrics.spacingM)
                .padding(.bottom, isModalPresentation ? 36 : 120)
            }
        }
        .arcaneBackdrop(starSeed: 519, showStarMap: true)
    }

    // MARK: - 1. 物理桌面与结果展示

    private var physicsArenaSection: some View {
        VStack(spacing: 10) {
            PhysicsDiceArenaCanvas(
                bodies: viewModel.physicsBodies,
                material: viewModel.selectedMaterial,
                isRolling: viewModel.isPhysicsRolling,
                isCriticalSuccess: viewModel.latestReport?.isCriticalSuccess ?? false,
                isCriticalFailure: viewModel.latestReport?.isCriticalFailure ?? false,
                onSizeChanged: { size in
                    viewModel.updateArenaSize(size)
                },
                onSwipeThrow: { impulse in
                    viewModel.performRoll(throwImpulse: impulse)
                }
            )
            .accessibilityIdentifier("dice.physicsArena")

            // 最新结果卡片（带总和、每颗骰面详情与概率偏差提示）
            if let report = viewModel.latestReport {
                latestOutcomeBanner(report)
            }
        }
    }

    private func latestOutcomeBanner(_ report: DiceEvaluationReport) -> some View {
        let highlightColor: Color = report.isCriticalSuccess
            ? theme.emeraldSuccess
            : (report.isCriticalFailure ? theme.waxSealCrimson : theme.brassBrightHighlight)

        return ArcaneCard(accentColor: highlightColor, showCandleGlow: report.isCriticalSuccess, padding: 12) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(viewModel.rollLabel.isEmpty ? report.parsed.normalizedExpression : viewModel.rollLabel)
                            .font(ArcaneTypography.cardTitle)
                            .foregroundStyle(theme.primaryText)
                            .lineLimit(1)
                        if report.isCriticalSuccess {
                            ArcaneChipTag("大成功", tintColor: theme.emeraldSuccess)
                        } else if report.isCriticalFailure {
                            ArcaneChipTag("大失败", tintColor: theme.waxSealCrimson)
                        }
                    }

                    Text(report.breakdownFormula)
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.secondaryText)
                        .lineLimit(2)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(report.totalResult)")
                        .font(.system(size: 32, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(highlightColor)
                        .accessibilityIdentifier("dice.latestTotalText")
                    Text(report.mode.displayName)
                        .font(ArcaneTypography.microRune)
                        .foregroundStyle(theme.mutedText)
                }
            }
        }
    }

    // MARK: - 2. 表达式编辑器与模式选择

    private var expressionComposerCard: some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("掷骰公式（支持 NdM / kh / kl / dh / dl / ! / r<X / adv / 多池）")
                            .font(ArcaneTypography.microRune)
                            .foregroundStyle(theme.brassPrimary)
                        TextField("例如：2d20kh1+5 或 4d6kh3", text: $viewModel.expressionInput)
                            .font(ArcaneTypography.numericMedium)
                            .foregroundStyle(theme.primaryText)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled(true)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 9)
                            .background(theme.inputSlotBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .stroke(
                                        (viewModel.parseErrorMessage != nil ? theme.waxSealCrimson : theme.brassBorderStroke).opacity(0.65),
                                        lineWidth: 1.1
                                    )
                            }
                            .accessibilityIdentifier("dice.expressionField")
                    }

                    ArcaneButton(
                        viewModel.isPhysicsRolling ? "滚动中" : "掷骰",
                        systemImage: "die.face.6.fill",
                        variant: .brassPrimary
                    ) {
                        viewModel.performRoll()
                    }
                    .disabled(viewModel.parseErrorMessage != nil)
                    .padding(.top, 16)
                    .accessibilityIdentifier("dice.rollButton")
                }

                if let err = viewModel.parseErrorMessage {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("语法诊断：\(err)")
                            .font(ArcaneTypography.captionNote.weight(.semibold))
                            .foregroundStyle(theme.waxSealCrimson)
                        if let sug = viewModel.parseSuggestion {
                            Text("建议：\(sug)")
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.secondaryText)
                        }
                    }
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(theme.waxSealCrimson.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .accessibilityIdentifier("dice.parseErrorBanner")
                }

                // 投掷模式条（常规 / 优势 / 劣势 / 爆骰）
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach([RollMode.normal, .advantage, .disadvantage, .exploding]) { mode in
                            let selected = viewModel.selectedMode == mode
                            Button {
                                viewModel.selectedMode = mode
                                container.sensoryDispatcher.dispatch(.brassLatch)
                            } label: {
                                Text(mode.displayName)
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(selected ? theme.textOnBrassButton : theme.secondaryText)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(selected ? theme.brassPrimary : theme.inputSlotBackground)
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("dice.mode.\(mode.rawValue)")
                        }

                        if let dist = viewModel.probabilityDistribution {
                            Spacer(minLength: 6)
                            Text(String(format: "期望 %.1f · 暴击 %.0f%%", dist.mean, dist.criticalSuccessProbability * 100))
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.brassBrightHighlight)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(theme.brassPrimary.opacity(0.14))
                                .clipShape(Capsule())
                        }
                    }
                }
            }
        }
    }

    // MARK: - 3. 快捷多面骰、材质与修正溯源面板

    private var quickTrayAndContextPanel: some View {
        VStack(spacing: ArcaneMetrics.spacingM) {
            // 多面骰一键点按网格
            ArcaneCard(padding: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    ArcaneSectionHeader("多面骰阵", subtitle: "点击切换单骰，或点右侧后缀拼装公式")

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(DieKind.allCases) { die in
                            Button {
                                viewModel.setQuickSingleDie(die)
                            } label: {
                                VStack(spacing: 4) {
                                    PolyhedralDiceCanvas(dieKind: die, faceLabel: die.label)
                                        .frame(width: 44, height: 44)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(theme.inputSlotBackground)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .stroke(theme.brassBorderStroke.opacity(0.38), lineWidth: 1)
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("dice.quickDie.\(die.label)")
                        }

                        // 命运骰 dF 快捷按钮
                        Button {
                            viewModel.expressionInput = "4dF"
                            container.sensoryDispatcher.dispatch(.brassLatch)
                        } label: {
                            VStack(spacing: 2) {
                                Text("4dF")
                                    .font(ArcaneTypography.numericMedium)
                                    .foregroundStyle(theme.brassBrightHighlight)
                                Text("命运骰")
                                    .font(ArcaneTypography.microRune)
                                    .foregroundStyle(theme.mutedText)
                            }
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .background(theme.inputSlotBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(theme.brassBorderStroke.opacity(0.38), lineWidth: 1)
                            }
                        }
                        .buttonStyle(.plain)
                    }

                    // 常用语法快捷后缀芯片
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(["+1", "+2", "+3", "+5", "-2", "kh3", "kh1", "kl1", "!", "r<2"], id: \.self) { token in
                                Button {
                                    viewModel.appendToken(token)
                                } label: {
                                    Text(token)
                                        .font(ArcaneTypography.numericSmall)
                                        .foregroundStyle(theme.brassBrightHighlight)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(theme.brassPrimary.opacity(0.15))
                                        .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }

            // 物理材质选择与物理开关
            ArcaneCard(padding: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    ArcaneSectionHeader("物理材质与声学共振", subtitle: viewModel.selectedMaterial.materialSubtitle)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(DiceMaterialKind.allCases) { mat in
                                let selected = viewModel.selectedMaterial == mat
                                Button {
                                    viewModel.selectedMaterial = mat
                                    container.sensoryDispatcher.dispatchImpact(mat.impactSensoryCue, normalizedImpulse: 0.7)
                                } label: {
                                    HStack(spacing: 6) {
                                        Circle()
                                            .fill(Color(hex: mat.primaryHex))
                                            .frame(width: 14, height: 14)
                                            .overlay {
                                                Circle().stroke(Color(hex: mat.accentHex), lineWidth: 1.5)
                                            }
                                        Text(mat.displayName)
                                            .font(ArcaneTypography.microRune)
                                            .foregroundStyle(selected ? theme.textOnBrassButton : theme.primaryText)
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7)
                                    .background(selected ? theme.brassPrimary : theme.inputSlotBackground)
                                    .clipShape(Capsule())
                                    .overlay {
                                        Capsule().stroke(Color(hex: mat.accentHex).opacity(selected ? 0.9 : 0.45), lineWidth: 1)
                                    }
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("dice.material.\(mat.rawValue)")
                            }
                        }
                    }

                    ArcaneToggleRow(
                        title: "物理桌面刚体模拟",
                        subtitle: "关闭后直接瞬时求值，适合超高频连续投掷",
                        systemImage: "cube.transparent",
                        isOn: $viewModel.enablePhysicsAnimation
                    )
                }
            }

            // 战役归属与修正值溯源构建卡
            ArcaneCard(padding: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    ArcaneSectionHeader("归属档案与修正值溯源", subtitle: "每次投掷完整记录战役、角色、场景标签与加值来源")

                    ArcaneTextField(label: "事件标签", placeholder: "如：雾夜潜行 / 豁免火球", text: $viewModel.rollLabel)
                    ArcaneTextField(label: "投掷者名称", placeholder: "角色名或主持人", text: $viewModel.rollerName)

                    if !viewModel.campaigns.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                contextPill(title: "自由桌台", selected: viewModel.selectedCampaignId == nil) {
                                    viewModel.selectedCampaignId = nil
                                }
                                ForEach(viewModel.campaigns) { camp in
                                    contextPill(title: camp.title, selected: viewModel.selectedCampaignId == camp.id) {
                                        viewModel.selectedCampaignId = camp.id
                                    }
                                }
                            }
                        }
                    }

                    if !viewModel.characters.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                contextPill(title: "不绑定角色", selected: viewModel.selectedCharacterId == nil) {
                                    viewModel.selectedCharacterId = nil
                                }
                                ForEach(viewModel.characters) { char in
                                    contextPill(title: char.name, selected: viewModel.selectedCharacterId == char.id) {
                                        viewModel.selectedCharacterId = char.id
                                        viewModel.rollerName = char.name
                                    }
                                }
                            }
                        }
                    }

                    // 附加修正溯源项
                    VStack(spacing: 8) {
                        HStack(spacing: 8) {
                            TextField("加值来源（如 祝福术）", text: $customModLabel)
                                .textFieldStyle(.plain)
                                .font(ArcaneTypography.captionNote)
                                .foregroundStyle(theme.primaryText)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 9)
                                .background(theme.inputSlotBackground)
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .stroke(theme.brassBorderStroke.opacity(0.4), lineWidth: 1)
                                }

                            ArcaneButton("附加", variant: .parchmentSecondary, compact: true) {
                                viewModel.addModifierTrace(label: customModLabel, value: customModValue, category: customModCategory)
                                customModLabel = ""
                            }
                        }

                        ArcaneStepper(title: "附加数值", subtitle: "自动写入掷骰公式与溯源日志", value: $customModValue, range: -20...20)
                    }

                    if !viewModel.modifierTraces.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(viewModel.modifierTraces) { trace in
                                    ArcaneChipTag(trace.formattedSummary, tintColor: theme.brassBrightHighlight)
                                }
                                Button("清空溯源") {
                                    viewModel.clearModifierTraces()
                                }
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.waxSealCrimson)
                            }
                        }
                    }
                }
            }
        }
    }

    private func contextPill(title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(ArcaneTypography.microRune)
                .foregroundStyle(selected ? theme.textOnBrassButton : theme.secondaryText)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(selected ? theme.brassPrimary : theme.inputSlotBackground)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
