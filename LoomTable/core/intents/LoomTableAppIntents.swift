//
//  LoomTableAppIntents.swift
//  LoomTable
//
//  【职责说明】：实现 Siri 与快捷指令（Shortcuts App）四组核心捷径（「掷骰」「开始/结束 Session」「记入编年史」「查看备团清单」）及独立可测试领域执行器。
//  【设计模式】：命令模式 (AppIntent) + 领域执行器适配器 (Executor Adapter)。
//  【设计原则】：遵循单一职责原则 (SRP)、依赖倒置原则 (DIP) 与 Swift 6 并发安全规范。
//

import AppIntents
import Foundation
import SwiftData
import SwiftUI
import WidgetKit

// MARK: - 1. 捷径枚举参数

/// 【职责说明】：Session 快捷指令支持的操作类型枚举。
/// 【设计模式】：AppEnum 参数映射。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum SessionIntentActionEnum: String, AppEnum, Sendable {
    case startOrResume
    case pause
    case conclude

    public static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "开团操作")
    public static let caseDisplayRepresentations: [SessionIntentActionEnum: DisplayRepresentation] = [
        .startOrResume: "开始或继续开团",
        .pause: "暂停开团计时",
        .conclude: "结束开团并收团"
    ]
}

// MARK: - 2. 可注入测试与共享执行的纯领域执行器

/// 【职责说明】：执行四组捷径背后真实业务逻辑的协调器；支持单测传入内存仓储或生产态自动打开 App Group SwiftData 容器。
/// 【设计模式】：外观执行器 (Facade Executor)。
/// 【设计原则】：遵循依赖倒置原则 (DIP) 与单一职责原则 (SRP)。
@MainActor
public final class AppIntentDomainExecutor {

    public struct RollOutcomeReport: Sendable, Equatable {
        public let expression: String
        public let label: String
        public let totalResult: Int
        public let detailText: String
        public let isCriticalSuccess: Bool
        public let isCriticalFailure: Bool
    }

    public struct SessionActionReport: Sendable, Equatable {
        public let sessionId: UUID
        public let sessionHeadline: String
        public let newStatus: SessionRuntimeStatus
        public let elapsedClock: String
        public let message: String
    }

    public struct ChronicleRecordReport: Sendable, Equatable {
        public let eventId: UUID
        public let campaignTitle: String
        public let eventTitle: String
        public let dateLabel: String
    }

    public struct GMPrepSummaryReport: Sendable, Equatable {
        public let campaignTitle: String
        public let totalCount: Int
        public let criticalCount: Int
        public let topItems: [String]
        public let formattedSpeech: String
    }

    private let campaignRepository: any ICampaignRepository
    private let sessionRepository: any ISessionLogRepository
    private let diceRollRepository: any IDiceRollRepository
    private let chronicleRepository: any IChronicleEventRepository
    private let questRepository: any IQuestRepository
    private let npcRepository: any INPCRepository
    private let factionRepository: any IFactionRepository
    private let encounterRepository: any ICombatEncounterRepository
    private let snapshotStore: SharedWidgetSnapshotStore

    public init(
        campaignRepository: any ICampaignRepository,
        sessionRepository: any ISessionLogRepository,
        diceRollRepository: any IDiceRollRepository,
        chronicleRepository: any IChronicleEventRepository,
        questRepository: any IQuestRepository,
        npcRepository: any INPCRepository,
        factionRepository: any IFactionRepository,
        encounterRepository: any ICombatEncounterRepository,
        snapshotStore: SharedWidgetSnapshotStore = SharedWidgetSnapshotStore()
    ) {
        self.campaignRepository = campaignRepository
        self.sessionRepository = sessionRepository
        self.diceRollRepository = diceRollRepository
        self.chronicleRepository = chronicleRepository
        self.questRepository = questRepository
        self.npcRepository = npcRepository
        self.factionRepository = factionRepository
        self.encounterRepository = encounterRepository
        self.snapshotStore = snapshotStore
    }

    /// 【业务意图】：构建直接连接 App Group 共享 SwiftData 容器的生产执行器。
    public static func makeLiveProduction() throws -> AppIntentDomainExecutor {
        let modelContainer = try LoomTableSchema.makeModelContainer(inMemory: false, useSharedGroup: true)
        let ctx = modelContainer.mainContext
        return AppIntentDomainExecutor(
            campaignRepository: SwiftDataCampaignRepository(context: ctx),
            sessionRepository: SwiftDataSessionLogRepository(context: ctx),
            diceRollRepository: SwiftDataDiceRollRepository(context: ctx),
            chronicleRepository: SwiftDataChronicleEventRepository(context: ctx),
            questRepository: SwiftDataQuestRepository(context: ctx),
            npcRepository: SwiftDataNPCRepository(context: ctx),
            factionRepository: SwiftDataFactionRepository(context: ctx),
            encounterRepository: SwiftDataCombatEncounterRepository(context: ctx)
        )
    }

    // MARK: 捷径 1：掷骰 <表达式>

    public func executeRoll(expression rawExpression: String, label: String?) throws -> RollOutcomeReport {
        let trimmedExpr = rawExpression.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalLabel = (label?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false)
            ? label!.trimmingCharacters(in: .whitespacesAndNewlines)
            : "捷径掷骰"

        let activeCampaign = try resolveTargetCampaign()
        let now = Date()

        let evaluator = StandardDiceExpressionEvaluator()
        if let report = try? evaluator.evaluate(trimmedExpr) {
            let roll = report.toDiceRoll(
                campaignId: activeCampaign?.id,
                rollerName: "快捷指令",
                label: finalLabel
            )
            try diceRollRepository.saveDiceRoll(roll)

            let detail = report.breakdownFormula.isEmpty
                ? "\(report.totalResult)"
                : "\(report.breakdownFormula) = \(report.totalResult)"
            updateFateWidgetSnapshot(
                campaignId: activeCampaign?.id,
                label: finalLabel,
                expression: report.parsed.normalizedExpression,
                total: report.totalResult,
                detail: detail,
                isCrit: report.isCriticalSuccess,
                isFumble: report.isCriticalFailure,
                at: now
            )

            return RollOutcomeReport(
                expression: report.parsed.normalizedExpression,
                label: finalLabel,
                totalResult: report.totalResult,
                detailText: detail,
                isCriticalSuccess: report.isCriticalSuccess,
                isCriticalFailure: report.isCriticalFailure
            )
        }

        if let quick = SharedDiceQuickEvaluator.evaluate(expression: trimmedExpr) {
            let outcomes = quick.allFaceValues.map { face in
                DieOutcome(dieKind: mapDieKind(sides: quick.dieSides), faceValue: face, isDropped: !quick.keptFaceValues.contains(face))
            }
            let roll = DiceRoll(
                campaignId: activeCampaign?.id,
                rollerName: "快捷指令",
                label: finalLabel,
                expression: quick.normalizedExpression,
                mode: .normal,
                outcomes: outcomes,
                modifier: quick.modifier,
                totalResult: quick.totalResult,
                isCriticalSuccess: quick.isCriticalSuccess,
                isCriticalFailure: quick.isCriticalFailure,
                rolledAt: now
            )
            try diceRollRepository.saveDiceRoll(roll)
            updateFateWidgetSnapshot(
                campaignId: activeCampaign?.id,
                label: finalLabel,
                expression: quick.normalizedExpression,
                total: quick.totalResult,
                detail: quick.detailSummary,
                isCrit: quick.isCriticalSuccess,
                isFumble: quick.isCriticalFailure,
                at: now
            )

            return RollOutcomeReport(
                expression: quick.normalizedExpression,
                label: finalLabel,
                totalResult: quick.totalResult,
                detailText: quick.detailSummary,
                isCriticalSuccess: quick.isCriticalSuccess,
                isCriticalFailure: quick.isCriticalFailure
            )
        }

        throw DomainValidationError(field: "expression", message: "无法解析骰式「\(trimmedExpr)」，请输入如 1d20+5 或 2d6")
    }

    // MARK: 捷径 2：开始 / 暂停 / 结束 Session

    public func executeSessionLifecycle(
        action: SessionIntentActionEnum,
        sessionTitle: String? = nil,
        at now: Date = Date()
    ) throws -> SessionActionReport {
        let sessions = try sessionRepository.fetchAllSessions()
        var target: SessionLog?

        if let titleQuery = sessionTitle?.trimmingCharacters(in: .whitespacesAndNewlines), !titleQuery.isEmpty {
            target = sessions.first { $0.title.localizedCaseInsensitiveContains(titleQuery) }
        }

        switch action {
        case .startOrResume:
            if target == nil {
                target = sessions.first(where: { $0.runtimeProfile.runtimeStatus == .paused })
                    ?? sessions.first(where: { $0.runtimeProfile.runtimeStatus == .preparing || $0.phase == .planned })
            }
            if target == nil, let campaign = try resolveTargetCampaign() {
                let nextNum = try sessionRepository.nextSessionNumber(campaignId: campaign.id)
                let title = (sessionTitle?.isEmpty == false) ? sessionTitle! : "第 \(nextNum) 幕即时开团"
                target = SessionLog(
                    campaignId: campaign.id,
                    sessionNumber: nextNum,
                    title: title,
                    playedAt: now,
                    durationMinutes: 0,
                    phase: .inProgress
                )
            }
            guard var session = target else {
                throw DomainValidationError(field: "session", message: "当前尚无战役，请先在织局创建或装载示例战役。")
            }
            if session.runtimeProfile.runtimeStatus == .paused || session.runtimeProfile.runtimeStatus == .concluded {
                session = SessionTimingAndSceneEngine.resumeSession(session, at: now)
            } else {
                session = SessionTimingAndSceneEngine.startSession(session, at: now)
            }
            try sessionRepository.saveSession(session)
            let clock = SessionTimingAndSceneEngine.formattedClock(
                seconds: SessionTimingAndSceneEngine.elapsedSeconds(for: session, at: now)
            )
            return SessionActionReport(
                sessionId: session.id,
                sessionHeadline: session.formattedHeadline,
                newStatus: session.runtimeProfile.runtimeStatus,
                elapsedClock: clock,
                message: "已开启「\(session.formattedHeadline)」，计时器开始运转。"
            )

        case .pause:
            guard var session = target ?? sessions.first(where: { $0.runtimeProfile.runtimeStatus == .running }) else {
                throw DomainValidationError(field: "session", message: "当前没有正在运行的团务可暂停。")
            }
            session = SessionTimingAndSceneEngine.pauseSession(session, reason: "快捷指令暂停", at: now)
            try sessionRepository.saveSession(session)
            let clock = SessionTimingAndSceneEngine.formattedClock(
                seconds: SessionTimingAndSceneEngine.elapsedSeconds(for: session, at: now)
            )
            return SessionActionReport(
                sessionId: session.id,
                sessionHeadline: session.formattedHeadline,
                newStatus: session.runtimeProfile.runtimeStatus,
                elapsedClock: clock,
                message: "已暂停「\(session.formattedHeadline)」，累计时长 \(clock)。"
            )

        case .conclude:
            guard var session = target ?? sessions.first(where: {
                $0.runtimeProfile.runtimeStatus == .running || $0.runtimeProfile.runtimeStatus == .paused
            }) else {
                throw DomainValidationError(field: "session", message: "当前没有进行中或暂停中的团务可结束。")
            }
            session = SessionTimingAndSceneEngine.concludeSession(session, at: now)
            try sessionRepository.saveSession(session)
            let clock = SessionTimingAndSceneEngine.formattedClock(
                seconds: SessionTimingAndSceneEngine.elapsedSeconds(for: session, at: now)
            )
            return SessionActionReport(
                sessionId: session.id,
                sessionHeadline: session.formattedHeadline,
                newStatus: session.runtimeProfile.runtimeStatus,
                elapsedClock: clock,
                message: "已结束「\(session.formattedHeadline)」（总时长 \(clock)），可在收团台生成纪要与玩家手卡。"
            )
        }
    }

    // MARK: 捷径 3：记入编年史 <事件>

    public func executeRecordChronicle(
        title rawTitle: String,
        summary rawSummary: String?,
        isMilestone: Bool = false
    ) throws -> ChronicleRecordReport {
        let title = rawTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else {
            throw DomainValidationError(field: "title", message: "编年史事件标题不可为空。")
        }
        guard let campaign = try resolveTargetCampaign() else {
            throw DomainValidationError(field: "campaign", message: "尚无可用战役，请先在织局建立战役。")
        }
        let date = campaign.calendarSystem.currentDate
        let dateLabel = CampaignCalendarEngine.formatDate(date, in: campaign.calendarSystem)
        let event = ChronicleEvent(
            campaignId: campaign.id,
            title: title,
            summary: rawSummary?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "通过快捷指令快速记入的战役大事。",
            category: isMilestone ? .worldHistory : .sessionRecap,
            source: .manual,
            inGameDate: date,
            inGameDateLabel: dateLabel,
            isPinnedMilestone: isMilestone,
            isRevealedToPlayers: true
        )
        try chronicleRepository.saveEvent(event)

        return ChronicleRecordReport(
            eventId: event.id,
            campaignTitle: campaign.title,
            eventTitle: event.title,
            dateLabel: dateLabel
        )
    }

    // MARK: 捷径 4：查看备团清单

    public func executeInspectGMPrep() throws -> GMPrepSummaryReport {
        guard let campaign = try resolveTargetCampaign() else {
            return GMPrepSummaryReport(
                campaignTitle: "尚未创建战役",
                totalCount: 0,
                criticalCount: 0,
                topItems: [],
                formattedSpeech: "当前尚无战役卷宗，打开织局即可创建或装载示例战役。"
            )
        }
        let quests = try questRepository.fetchQuests(campaignId: campaign.id)
        let npcs = try npcRepository.fetchNPCs(campaignId: campaign.id)
        let factions = try factionRepository.fetchFactions(campaignId: campaign.id)
        let sessions = try sessionRepository.fetchSessions(campaignId: campaign.id)
        let encounters = try encounterRepository.fetchEncounters(campaignId: campaign.id)

        let items = GMPrepChecklistGenerator.generateChecklist(
            campaign: campaign,
            quests: quests,
            npcs: npcs,
            factions: factions,
            sessions: sessions,
            encounters: encounters
        )
        let criticalCount = items.filter { $0.priority == .critical }.count
        let topTitles = Array(items.prefix(4).map { "[\($0.priority.displayName)] \($0.title)" })
        let speech = items.isEmpty
            ? "《\(campaign.title)》当前备团事项已全部清零，可随时开团。"
            : "《\(campaign.title)》共有 \(items.count) 项备团提醒（其中 \(criticalCount) 项开团必看），首要是：\(items[0].title)。"

        return GMPrepSummaryReport(
            campaignTitle: campaign.title,
            totalCount: items.count,
            criticalCount: criticalCount,
            topItems: topTitles,
            formattedSpeech: speech
        )
    }

    // MARK: - 私有辅助

    private func resolveTargetCampaign() throws -> Campaign? {
        let campaigns = try campaignRepository.fetchAllCampaigns()
        let prefs = snapshotStore.loadPreferences()
        if let pinnedId = prefs.pinnedCampaignId,
           let matched = campaigns.first(where: { $0.id == pinnedId }) {
            return matched
        }
        return campaigns.first(where: { $0.phase == .active }) ?? campaigns.first
    }

    private func updateFateWidgetSnapshot(
        campaignId: UUID?,
        label: String,
        expression: String,
        total: Int,
        detail: String,
        isCrit: Bool,
        isFumble: Bool,
        at now: Date
    ) {
        var snap = snapshotStore.loadSnapshot() ?? WidgetMatrixSnapshot.samplePreview
        snap.fateDice.activeCampaignId = campaignId ?? snap.fateDice.activeCampaignId
        snap.fateDice.latestOutcome = WidgetFateRollOutcome(
            label: label,
            expression: expression,
            totalResult: total,
            detailSummary: detail,
            isCriticalSuccess: isCrit,
            isCriticalFailure: isFumble,
            rolledAt: now
        )
        let line = "\(label) \(expression) → \(total)"
        snap.fateDice.recentSummaries = [line] + Array(snap.fateDice.recentSummaries.prefix(4))
        snap.updatedAt = now
        snapshotStore.saveSnapshot(snap)
        WidgetCenter.shared.reloadTimelines(ofKind: "FateDiceWidget")
    }

    private func mapDieKind(sides: Int) -> DieKind {
        switch sides {
        case 4: return .d4
        case 6: return .d6
        case 8: return .d8
        case 10: return .d10
        case 12: return .d12
        case 20: return .d20
        case 100: return .d100
        default: return .d20
        }
    }
}

// MARK: - 3. 四组正式 AppIntent

/// 【职责说明】：捷径 1 —「掷骰 <表达式>」，支持 Siri 语音或快捷指令参数传参。
/// 【设计模式】：AppIntent 命令。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct RollDiceAppIntent: AppIntent {
    public static let title: LocalizedStringResource = "掷骰"
    public static let description = IntentDescription("使用织局奥术骰盘解析任意骰式（如 1d20+5、2d20kh1），并将结果写入战役骰录。")
    public static let openAppWhenRun: Bool = false

    @Parameter(title: "骰式表达式", default: "1d20+5")
    public var expression: String

    @Parameter(title: "检定说明", default: "快捷检定")
    public var label: String?

    public init() {}

    public init(expression: String, label: String? = nil) {
        self.expression = expression
        self.label = label
    }

    @MainActor
    public func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        let executor = try AppIntentDomainExecutor.makeLiveProduction()
        let report = try executor.executeRoll(expression: expression, label: label)
        let badge = report.isCriticalSuccess ? "（天然大成功！）" : (report.isCriticalFailure ? "（大失败）" : "")
        let dialog = IntentDialog("\(report.label) \(report.expression) 掷出了 \(report.totalResult) 点\(badge)。")
        let snippet = ArcaneIntentResultSnippetView(
            badge: "奥术骰盘 · \(report.expression)",
            headline: "\(report.totalResult) 点\(badge)",
            detail: "\(report.label)：\(report.detailText)"
        )
        return .result(dialog: dialog, view: snippet)
    }
}

/// 【职责说明】：捷径 2 —「开始 / 暂停 / 结束 Session」，直接操纵团务计时器。
/// 【设计模式】：AppIntent 命令。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ToggleSessionLifecycleAppIntent: AppIntent {
    public static let title: LocalizedStringResource = "控制开团状态"
    public static let description = IntentDescription("开始、暂停或结束当前战役的跑团 Session 与实时计时器。")
    public static let openAppWhenRun: Bool = false

    @Parameter(title: "操作", default: .startOrResume)
    public var action: SessionIntentActionEnum

    @Parameter(title: "指定团务标题（可选）")
    public var sessionTitle: String?

    public init() {}

    public init(action: SessionIntentActionEnum, sessionTitle: String? = nil) {
        self.action = action
        self.sessionTitle = sessionTitle
    }

    @MainActor
    public func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        let executor = try AppIntentDomainExecutor.makeLiveProduction()
        let report = try executor.executeSessionLifecycle(action: action, sessionTitle: sessionTitle)
        WidgetCenter.shared.reloadAllTimelines()
        let dialog = IntentDialog(stringLiteral: report.message)
        let snippet = ArcaneIntentResultSnippetView(
            badge: "团务运行时 · \(report.newStatus.displayName)",
            headline: report.sessionHeadline,
            detail: "累计时长 \(report.elapsedClock) · \(report.message)"
        )
        return .result(dialog: dialog, view: snippet)
    }
}

/// 【职责说明】：捷径 3 —「记入编年史 <事件>」，向活跃战役历法当前日期写入编年大事。
/// 【设计模式】：AppIntent 命令。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct RecordChronicleEventAppIntent: AppIntent {
    public static let title: LocalizedStringResource = "记入编年史"
    public static let description = IntentDescription("将重要剧情事件即时记入当前战役的历法编年史时间线。")
    public static let openAppWhenRun: Bool = false

    @Parameter(title: "事件标题")
    public var eventTitle: String

    @Parameter(title: "事件摘要")
    public var summary: String?

    @Parameter(title: "标记为里程碑", default: false)
    public var isMilestone: Bool

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        let executor = try AppIntentDomainExecutor.makeLiveProduction()
        let report = try executor.executeRecordChronicle(
            title: eventTitle,
            summary: summary,
            isMilestone: isMilestone
        )
        WidgetCenter.shared.reloadTimelines(ofKind: "CampaignPulseWidget")
        let dialog = IntentDialog("已将「\(report.eventTitle)」记入《\(report.campaignTitle)》编年史（\(report.dateLabel)）。")
        let snippet = ArcaneIntentResultSnippetView(
            badge: "编年史时间线 · \(report.dateLabel)",
            headline: report.eventTitle,
            detail: "所属战役：\(report.campaignTitle)"
        )
        return .result(dialog: dialog, view: snippet)
    }
}

/// 【职责说明】：捷径 4 —「查看备团清单」，快速播报并呈递当前战役待准备事项。
/// 【设计模式】：AppIntent 查询命令。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct InspectGMPrepChecklistAppIntent: AppIntent {
    public static let title: LocalizedStringResource = "查看备团清单"
    public static let description = IntentDescription("汇总当前活跃战役的悬念、任务线索、节庆异象与待开战遭遇提醒。")
    public static let openAppWhenRun: Bool = false

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        let executor = try AppIntentDomainExecutor.makeLiveProduction()
        let report = try executor.executeInspectGMPrep()
        let dialog = IntentDialog(stringLiteral: report.formattedSpeech)
        let detail = report.topItems.isEmpty
            ? report.formattedSpeech
            : report.topItems.joined(separator: "\n")
        let snippet = ArcaneIntentResultSnippetView(
            badge: "GM 备团工坊 · \(report.campaignTitle)",
            headline: "待办 \(report.totalCount) 项（必看 \(report.criticalCount) 项）",
            detail: detail
        )
        return .result(dialog: dialog, view: snippet)
    }
}

// MARK: - 4. 星图羊皮纸风格捷径结果卡片

/// 【职责说明】：在 Siri 弹窗与快捷指令顶部弹出的非标星图羊皮纸摘要卡片。
/// 【设计模式】：轻量定制结果视图。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ArcaneIntentResultSnippetView: View {
    public let badge: String
    public let headline: String
    public let detail: String

    public init(badge: String, headline: String, detail: String) {
        self.badge = badge
        self.headline = headline
        self.detail = detail
    }

    public var body: some View {
        ZStack {
            WidgetStarfieldBackdrop(isDark: true, seed: 88)
            WidgetBrassCornerFrame(accentColor: ArcaneWidgetPalette.brassGold)
            VStack(alignment: .leading, spacing: 6) {
                Text(badge)
                    .font(ArcaneWidgetTypography.captionRune)
                    .foregroundStyle(ArcaneWidgetPalette.brassBright)
                Text(headline)
                    .font(ArcaneWidgetTypography.heroTitle)
                    .foregroundStyle(ArcaneWidgetPalette.inkIvoryPrimary)
                Text(detail)
                    .font(ArcaneWidgetTypography.bodyNote)
                    .foregroundStyle(ArcaneWidgetPalette.inkIvorySecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
        }
    }
}
