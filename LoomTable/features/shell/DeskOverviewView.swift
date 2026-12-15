//
//  DeskOverviewView.swift
//  LoomTable
//
//  【职责说明】：实现「案头录」主视图与 ViewModel：全库统计星盘、近期开团流水、主题与多感官控制、示例装载及撤销历史检视。
//  【设计模式】：MVVM ViewModel + View + 观察者订阅 + 抽象主题工厂切换。
//  【设计原则】：遵循单一职责原则 (SRP) 与迪米特法则 (LoD)。
//

import Observation
import SwiftUI

/// 【职责说明】：案头录业务逻辑协调器。
/// 【设计模式】：MVVM ViewModel。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
@Observable
public final class DeskOverviewViewModel {
    private let container: AppContainer
    private var eventToken: EventSubscriptionToken?

    public private(set) var snapshot = AtlasGlobalSnapshot()
    public private(set) var recentSessions: [SessionLog] = []
    public private(set) var campaignsById: [UUID: Campaign] = [:]
    public private(set) var hasSampleCampaign: Bool = false

    public var themeMode: ArcaneThemeMode
    public var hapticsEnabled: Bool
    public var soundEffectsEnabled: Bool

    public init(container: AppContainer) {
        self.container = container
        self.themeMode = container.themeManager.mode
        self.hapticsEnabled = container.preferencesStore.hapticsEnabled
        self.soundEffectsEnabled = container.preferencesStore.soundEffectsEnabled
        reload()
        self.eventToken = container.eventBus.subscribe { [weak self] _ in
            self?.reload()
        }
    }

    public var activeModules: [AtlasFeatureModuleDescriptor] {
        container.moduleRegistry.activeModules
    }

    public var reservedModules: [AtlasFeatureModuleDescriptor] {
        container.moduleRegistry.reservedModules
    }

    public func reload() {
        do {
            self.snapshot = try container.aggregateRepository.globalSnapshot()
            self.recentSessions = try container.sessionRepository.fetchRecentSessions(limit: 5)
            let campaigns = try container.campaignRepository.fetchAllCampaigns()
            self.campaignsById = Dictionary(uniqueKeysWithValues: campaigns.map { ($0.id, $0) })
            self.hasSampleCampaign = try container.campaignRepository.hasSampleCampaign()
            self.themeMode = container.themeManager.mode
        } catch {
            container.router.showToast("读取案头统计失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func applyThemeMode(_ mode: ArcaneThemeMode) {
        themeMode = mode
        container.switchThemeMode(mode)
    }

    public func setHaptics(_ enabled: Bool) {
        hapticsEnabled = enabled
        container.setHapticsEnabled(enabled)
        if enabled {
            container.sensoryDispatcher.dispatch(.brassLatch)
        }
    }

    public func setSound(_ enabled: Bool) {
        soundEffectsEnabled = enabled
        container.setSoundEffectsEnabled(enabled)
        if enabled {
            container.sensoryDispatcher.dispatch(.quillStroke)
        }
    }

    public func loadSampleCampaign() {
        if hasSampleCampaign {
            container.router.showToast("示例战役《雾港星钟 · 潮汐密约》已存在", tone: .arcaneBrass)
            return
        }
        do {
            try container.commandHistory.perform(container.makeLoadSampleCommand())
            container.router.showToast("已装载原创示例战役《雾港星钟 · 潮汐密约》", tone: .emeraldSuccess)
        } catch {
            container.router.showToast("装载失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func replayOnboarding() {
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        container.hasCompletedOnboarding = false
    }

    public func undoLast() {
        do {
            try container.commandHistory.undoLast()
        } catch {
            container.router.showToast("撤销失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func redoLast() {
        do {
            try container.commandHistory.redoLast()
        } catch {
            container.router.showToast("重做失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }
}

/// 【职责说明】：案头录主视图。
/// 【设计模式】：MVVM View。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct DeskOverviewView: View {
    @Environment(\.arcaneTheme) private var theme
    @State private var viewModel: DeskOverviewViewModel
    private let container: AppContainer

    public init(container: AppContainer) {
        self.container = container
        self._viewModel = State(initialValue: DeskOverviewViewModel(container: container))
    }

    public var body: some View {
        VStack(spacing: 0) {
            ArcaneTopBar(title: "案头录", subtitle: "ATELIER DESK · 星盘控制台") {
                HStack(spacing: 6) {
                    Button {
                        container.sensoryDispatcher.dispatch(.brassLatch)
                        container.router.pushGlobalSearch()
                    } label: {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(theme.brassBrightHighlight)
                            .frame(width: 34, height: 34)
                            .background(theme.cardSurface)
                            .clipShape(Circle())
                            .overlay {
                                Circle().stroke(theme.brassBorderStroke.opacity(0.55), lineWidth: 1)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("desk.globalSearchButton")

                    historyIconButton(
                        symbol: "arrow.uturn.backward",
                        enabled: container.commandHistory.canUndo,
                        id: "desk.undoButton"
                    ) {
                        viewModel.undoLast()
                    }
                    historyIconButton(
                        symbol: "arrow.uturn.forward",
                        enabled: container.commandHistory.canRedo,
                        id: "desk.redoButton"
                    ) {
                        viewModel.redoLast()
                    }
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: ArcaneMetrics.spacingM) {
                    globalAtlasCard
                    companionEcosystemCard
                    themeAndSensoryCard
                    sampleQuickActionCard
                    recentChronicleCard
                    commandHistoryCard
                    architectureRoadmapCard
                }
                .padding(.horizontal, ArcaneMetrics.spacingM)
                .padding(.top, ArcaneMetrics.spacingM)
                .padding(.bottom, 120)
            }
        }
    }

    private func historyIconButton(symbol: String, enabled: Bool, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(enabled ? theme.brassBrightHighlight : theme.mutedText)
                .frame(width: 34, height: 34)
                .background(theme.cardSurface)
                .clipShape(Circle())
                .overlay {
                    Circle().stroke(theme.brassBorderStroke.opacity(enabled ? 0.65 : 0.25), lineWidth: 1)
                }
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityIdentifier(id)
    }

    private var globalAtlasCard: some View {
        let s = viewModel.snapshot
        return ArcaneCard(showContourBackdrop: true, contourSeed: 901, showCandleGlow: true) {
            VStack(alignment: .leading, spacing: 12) {
                ArcaneSectionHeader("织局全库星盘", subtitle: "SwiftData 本地加密级持久化统计")
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ArcaneStatBadge(title: "战役总数", scoreText: "\(s.totalCampaigns)", evaluationText: "活跃 \(s.activeCampaigns)", isHighlighted: s.totalCampaigns > 0)
                    ArcaneStatBadge(title: "冒险角色", scoreText: "\(s.totalCharacters)", evaluationText: "角色阁", isHighlighted: s.totalCharacters > 0)
                    ArcaneStatBadge(title: "团务幕数", scoreText: "\(s.totalSessions)", evaluationText: "编年")
                    ArcaneStatBadge(title: "人物 NPC", scoreText: "\(s.totalNPCs)", evaluationText: "设定集")
                    ArcaneStatBadge(title: "地点任务", scoreText: "\(s.totalLocations + s.totalQuests)", evaluationText: "探索")
                    ArcaneStatBadge(title: "骰录遭遇", scoreText: "\(s.totalDiceRolls + s.totalEncounters)", evaluationText: "桌台")
                }
            }
        }
    }

    private var companionEcosystemCard: some View {
        ArcaneCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("灵动岛 · 小组件 · 快捷指令", subtitle: "桌外常驻陪伴仪表盘") {
                    ArcaneButton("配置", systemImage: "slider.horizontal.3", variant: .brassPrimary, compact: true) {
                        container.sensoryDispatcher.dispatch(.brassLatch)
                        container.router.presentSheet(.widgetCompanionConfig)
                    }
                    .accessibilityIdentifier("desk.companionConfigButton")
                }
                Text("支持「下次团聚」「战役脉搏」「命运骰子」「角色速览」4 款桌面/锁屏小组件，ActivityKit 开团灵动岛双模式，以及 4 组 Siri 语音捷径。")
                    .font(ArcaneTypography.captionNote)
                    .foregroundStyle(theme.secondaryText)
            }
        }
    }

    private var themeAndSensoryCard: some View {
        ArcaneCard {
            VStack(alignment: .leading, spacing: 12) {
                ArcaneSectionHeader("视觉画卷与多感官工坊")

                ArcaneSegmentedControl(
                    options: ArcaneThemeMode.allCases,
                    selection: Binding(
                        get: { viewModel.themeMode },
                        set: { viewModel.applyThemeMode($0) }
                    )
                ) { $0.displayName }

                ArcaneToggleRow(
                    title: "CoreHaptics 物理触觉",
                    subtitle: "黄铜卡榫、羊皮纸翻页与火漆落印触感反馈",
                    systemImage: "hand.tap",
                    isOn: Binding(
                        get: { viewModel.hapticsEnabled },
                        set: { viewModel.setHaptics($0) }
                    )
                )

                ArcaneToggleRow(
                    title: "程序化 PCM 声学合成",
                    subtitle: "实时数学合成金属钟鸣、木骰与纸张沙沙声（无外部音频文件）",
                    systemImage: "waveform",
                    isOn: Binding(
                        get: { viewModel.soundEffectsEnabled },
                        set: { viewModel.setSound($0) }
                    )
                )
            }
        }
    }

    private var sampleQuickActionCard: some View {
        ArcaneCard {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("快速开团与品牌引导")
                Text("内置 100% 原创战役《雾港星钟 · 潮汐密约》，包含三位角色、三名 NPC、两座地点、两项任务、两件遗物与两篇战报。")
                    .font(ArcaneTypography.captionNote)
                    .foregroundStyle(theme.secondaryText)

                HStack(spacing: 10) {
                    ArcaneButton(
                        viewModel.hasSampleCampaign ? "示例战役已装载" : "一键装载示例战役",
                        systemImage: "sparkles",
                        variant: viewModel.hasSampleCampaign ? .parchmentSecondary : .brassPrimary,
                        fullWidth: true
                    ) {
                        viewModel.loadSampleCampaign()
                    }
                    .accessibilityIdentifier("desk.loadSampleButton")

                    ArcaneButton("重温序章", systemImage: "compass.drawing", variant: .ghostOutline) {
                        viewModel.replayOnboarding()
                    }
                }
            }
        }
    }

    private var recentChronicleCard: some View {
        ArcaneCard {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("近期开团流水")
                if viewModel.recentSessions.isEmpty {
                    Text("尚无团务记录，进入任意战役即可录入开团日志。")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.mutedText)
                } else {
                    ForEach(viewModel.recentSessions) { session in
                        let campaignTitle = viewModel.campaignsById[session.campaignId]?.title ?? "未知战役"
                        Button {
                            container.router.switchTab(to: .campaigns)
                            container.router.campaignPath = [
                                .campaignDetail(session.campaignId),
                                .sessionDetail(session.id)
                            ]
                        } label: {
                            ArcaneListRow(
                                emblem: .ancientScroll,
                                title: session.formattedHeadline,
                                subtitle: "\(campaignTitle) · \(session.playedAt.formatted(date: .abbreviated, time: .omitted))"
                            ) {
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(theme.brassPrimary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var commandHistoryCard: some View {
        let entries = container.commandHistory.auditEntries
        return ArcaneCard {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("时间回溯栈 (Command Pattern)", subtitle: "可撤销 \(container.commandHistory.undoCount) 步 · 可重做 \(container.commandHistory.redoCount) 步")
                if entries.isEmpty {
                    Text("尚未记录操作历史，你的创建、编辑与删除操作均可在此追溯与撤销。")
                        .font(ArcaneTypography.captionNote)
                        .foregroundStyle(theme.mutedText)
                } else {
                    ForEach(entries.prefix(5)) { entry in
                        HStack {
                            ArcaneChipTag(entry.categoryLabel)
                            Text(entry.actionTitle)
                                .font(ArcaneTypography.captionNote)
                                .foregroundStyle(theme.primaryText)
                                .lineLimit(1)
                            Spacer()
                            Text(entry.timestamp.formatted(date: .omitted, time: .shortened))
                                .font(ArcaneTypography.microRune)
                                .foregroundStyle(theme.mutedText)
                        }
                    }
                }
            }
        }
    }

    private var architectureRoadmapCard: some View {
        ArcaneCard {
            VStack(alignment: .leading, spacing: 10) {
                ArcaneSectionHeader("织局演进路线与接口契约", subtitle: "第 1~5 步能力已全面上线，第 6~7 步契约已预留")
                ForEach(viewModel.activeModules + viewModel.reservedModules) { module in
                    ArcaneListRow(
                        emblem: module.emblem,
                        accentColor: module.status == .activeInStep1 ? theme.emeraldSuccess : theme.mutedText,
                        title: "Step \(module.targetStep) · \(module.title)",
                        subtitle: module.contractProtocols.joined(separator: " · ")
                    ) {
                        ArcaneChipTag(
                            module.status.displayBadge,
                            tintColor: module.status == .activeInStep1 ? theme.emeraldSuccess : theme.brassPrimary
                        )
                    }
                }
            }
        }
    }
}
