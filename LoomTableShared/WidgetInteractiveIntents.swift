//
//  WidgetInteractiveIntents.swift
//  LoomTableShared
//
//  【职责说明】：提供桌面交互式「命运骰子」小组件所需 AppIntents（一键桌面掷骰并持久化至共享队列、切换主骰预设）。
//  【设计模式】：命令模式 (AppIntent) + 共享存储队列。
//  【设计原则】：遵循单一职责原则 (SRP) 与 Swift 6 并发安全规范。
//

import AppIntents
import Foundation
import WidgetKit

/// 【职责说明】：在桌面「命运骰子」小组件上直接执行掷骰运算、写回最新结果并推入主 App 待落库队列。
/// 【设计模式】：Interactive Widget AppIntent。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct RollFateDieWidgetIntent: AppIntent {
    public static let title: LocalizedStringResource = "桌面掷出命运之骰"
    public static let description = IntentDescription("在桌面小组件直接投掷指定骰式，即时展示结果并同步入战役骰录。")
    public static let openAppWhenRun: Bool = false

    @Parameter(title: "标签")
    public var label: String

    @Parameter(title: "骰式")
    public var expression: String

    public init() {
        self.label = "命运检定"
        self.expression = "1d20"
    }

    public init(label: String, expression: String) {
        self.label = label
        self.expression = expression
    }

    public func perform() async throws -> some IntentResult {
        _ = Self.executeRoll(label: label, expression: expression, store: SharedWidgetSnapshotStore())
        WidgetCenter.shared.reloadTimelines(ofKind: "FateDiceWidget")
        return .result()
    }

    /// 【业务意图】：可独立调用的纯逻辑入口，供单元测试隔离目录直接断言掷骰与队列入队行为。
    @discardableResult
    public static func executeRoll(
        label: String,
        expression: String,
        store: SharedWidgetSnapshotStore
    ) -> WidgetFateRollOutcome? {
        guard let evaluated = SharedDiceQuickEvaluator.evaluate(expression: expression) else {
            return nil
        }

        let now = Date()
        var snapshot = store.loadSnapshot() ?? WidgetMatrixSnapshot.samplePreview
        let outcome = WidgetFateRollOutcome(
            label: label,
            expression: evaluated.normalizedExpression,
            totalResult: evaluated.totalResult,
            detailSummary: evaluated.detailSummary,
            isCriticalSuccess: evaluated.isCriticalSuccess,
            isCriticalFailure: evaluated.isCriticalFailure,
            rolledAt: now
        )

        snapshot.fateDice.latestOutcome = outcome
        let line = "\(label) \(evaluated.normalizedExpression) → \(evaluated.totalResult)"
        snapshot.fateDice.recentSummaries = [line] + Array(snapshot.fateDice.recentSummaries.prefix(4))
        snapshot.updatedAt = now
        store.saveSnapshot(snapshot)

        let pending = PendingWidgetDiceRoll(
            campaignId: snapshot.fateDice.activeCampaignId,
            label: label,
            expression: evaluated.normalizedExpression,
            dieSides: evaluated.dieSides,
            allFaceValues: evaluated.allFaceValues,
            keptFaceValues: evaluated.keptFaceValues,
            modifier: evaluated.modifier,
            totalResult: evaluated.totalResult,
            isCriticalSuccess: evaluated.isCriticalSuccess,
            isCriticalFailure: evaluated.isCriticalFailure,
            rolledAt: now
        )
        store.appendPendingDiceRoll(pending)
        return outcome
    }
}

/// 【职责说明】：在 Small 尺寸命运骰子小组件中轮换当前选中的常用掷骰预设。
/// 【设计模式】：Interactive Widget AppIntent。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CycleFatePresetWidgetIntent: AppIntent {
    public static let title: LocalizedStringResource = "切换命运骰预设"
    public static let description = IntentDescription("轮换桌面命运骰子小组件当前展示的常用骰式。")
    public static let openAppWhenRun: Bool = false

    public init() {}

    public func perform() async throws -> some IntentResult {
        _ = Self.cyclePreset(store: SharedWidgetSnapshotStore())
        WidgetCenter.shared.reloadTimelines(ofKind: "FateDiceWidget")
        return .result()
    }

    /// 【业务意图】：轮换预设索引并写回共享快照（独立静态方法便于单测）。
    @discardableResult
    public static func cyclePreset(store: SharedWidgetSnapshotStore) -> WidgetFateDiePreset {
        var snapshot = store.loadSnapshot() ?? WidgetMatrixSnapshot.samplePreview
        let count = max(1, snapshot.fateDice.presets.count)
        snapshot.fateDice.selectedPresetIndex = (snapshot.fateDice.selectedPresetIndex + 1) % count
        snapshot.updatedAt = Date()
        store.saveSnapshot(snapshot)
        return snapshot.fateDice.currentPreset
    }
}
