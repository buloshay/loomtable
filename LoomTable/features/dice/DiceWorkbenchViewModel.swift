//
//  DiceWorkbenchViewModel.swift
//  LoomTable
//
//  【职责说明】：奥术骰子引擎主工作台 ViewModel，协调表达式解析、物理桌面步进、双模式概率推演、预设管理、历史回放与 Command 落库。
//  【设计模式】：MVVM ViewModel + 观察者订阅 + 命令调用端。
//  【设计原则】：遵循单一职责原则 (SRP) 与迪米特法则 (LoD)。
//

import CoreGraphics
import Foundation
import Observation

/// 【职责说明】：骰子工作台底部子面板切换标签。
/// 【设计模式】：强类型视图分区键。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum DiceWorkbenchSection: String, CaseIterable, Sendable, Identifiable {
    case quickTray
    case probability
    case presets
    case history

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .quickTray: return "快捷骰盘"
        case .probability: return "概率预览"
        case .presets: return "预设库"
        case .history: return "历史战报"
        }
    }
}

/// 【职责说明】：快速拉起骰子面板时的预填上下文（例如从角色卡武器攻击/技能行或战斗动作直接带入公式）。
/// 【设计模式】：参数对象 (Parameter Object)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct DiceQuickLaunchContext: Identifiable, Sendable, Equatable {
    public let id = UUID()
    public var campaignId: UUID?
    public var sessionId: UUID?
    public var characterId: UUID?
    public var encounterId: UUID?
    public var rollerName: String
    public var label: String
    public var expression: String
    public var mode: RollMode
    public var sceneTag: String
    public var modifierTraces: [DiceModifierTrace]

    public init(
        campaignId: UUID? = nil,
        sessionId: UUID? = nil,
        characterId: UUID? = nil,
        encounterId: UUID? = nil,
        rollerName: String = "桌面主持人",
        label: String = "",
        expression: String = "1d20+5",
        mode: RollMode = .normal,
        sceneTag: String = "快速检定",
        modifierTraces: [DiceModifierTrace] = []
    ) {
        self.campaignId = campaignId
        self.sessionId = sessionId
        self.characterId = characterId
        self.encounterId = encounterId
        self.rollerName = rollerName
        self.label = label
        self.expression = expression
        self.mode = mode
        self.sceneTag = sceneTag
        self.modifierTraces = modifierTraces
    }
}

/// 【职责说明】：骰子工作台业务逻辑与实时物理步进调度器。
/// 【设计模式】：MVVM ViewModel。
/// 【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)。
@MainActor
@Observable
public final class DiceWorkbenchViewModel {
    private let container: AppContainer
    private let evaluator: any IDiceExpressionEvaluator
    private let probabilityEngine: DiceProbabilityEngine
    private let physicsWorld: DicePhysicsWorld
    private var eventToken: EventSubscriptionToken?
    private var physicsTask: Task<Void, Never>?

    // MARK: - 表达式与掷骰配置状态
    public var expressionInput: String = "1d20+5" {
        didSet { onExpressionChanged() }
    }
    public var selectedMode: RollMode = .normal {
        didSet { recomputeProbability() }
    }
    public var selectedMaterial: DiceMaterialKind = .brassInlaid
    public var rollerName: String = "桌面主持人"
    public var rollLabel: String = ""
    public var sceneTag: String = "桌面检定"
    public var modifierTraces: [DiceModifierTrace] = []
    public var isPrivateToGM: Bool = false

    // 关联归属上下文
    public var selectedCampaignId: UUID?
    public var selectedCharacterId: UUID?
    public var linkedSessionId: UUID?
    public var linkedEncounterId: UUID?
    public var activePresetId: String?

    // MARK: - 解析诊断与最新结果
    public private(set) var parseErrorMessage: String?
    public private(set) var parseSuggestion: String?
    public private(set) var parsedPreview: ParsedDiceExpression?
    public private(set) var latestReport: DiceEvaluationReport?
    public private(set) var latestSavedRoll: DiceRoll?

    // MARK: - 物理桌面状态
    public private(set) var physicsBodies: [RigidDieBody] = []
    public private(set) var isPhysicsRolling: Bool = false
    public var enablePhysicsAnimation: Bool = true

    // MARK: - 概率预览状态
    public var activeSection: DiceWorkbenchSection = .quickTray
    public var probabilityMode: ProbabilityCalculationMode = .automatic {
        didSet { recomputeProbability() }
    }
    public var targetDCThreshold: Int = 15
    public private(set) var probabilityDistribution: DiceProbabilityDistribution?
    public private(set) var probabilityErrorMessage: String?

    // MARK: - 预设、历史与上下文列表
    public private(set) var allPresets: [DicePreset] = []
    public var presetCategoryFilter: DicePresetCategory? = nil
    public var onlyFavoritePresets: Bool = false
    public var isShowingPresetEditor: Bool = false
    public var editingPreset: DicePreset?

    public private(set) var historyRolls: [DiceRoll] = []
    public var historyFilter = DiceRollHistoryFilter()
    public var selectedHistoryRollForReplay: DiceRoll?

    public private(set) var campaigns: [Campaign] = []
    public private(set) var characters: [Character] = []

    public init(
        container: AppContainer,
        launchContext: DiceQuickLaunchContext? = nil,
        evaluator: any IDiceExpressionEvaluator = StandardDiceExpressionEvaluator()
    ) {
        self.container = container
        self.evaluator = evaluator
        self.probabilityEngine = DiceProbabilityEngine(
            evaluator: evaluator,
            monteCarloSamples: container.isUITestingFastPhysics ? 1_200 : 6_000,
            deterministicSeed: container.isUITestingFastPhysics ? 42 : nil
        )
        self.physicsWorld = DicePhysicsWorld(
            arenaSize: CGSize(width: 340, height: 216),
            insetPadding: 16,
            fastConvergenceMode: container.isUITestingFastPhysics
        )

        if let ctx = launchContext {
            self.selectedCampaignId = ctx.campaignId
            self.linkedSessionId = ctx.sessionId
            self.selectedCharacterId = ctx.characterId
            self.linkedEncounterId = ctx.encounterId
            self.rollerName = ctx.rollerName
            self.rollLabel = ctx.label
            self.selectedMode = ctx.mode
            self.sceneTag = ctx.sceneTag
            self.modifierTraces = ctx.modifierTraces
            self.expressionInput = ctx.expression
        }

        reloadAllContext()
        onExpressionChanged()

        self.eventToken = container.eventBus.subscribe { [weak self] event in
            switch event {
            case .diceRolled, .dicePresetChanged, .campaignCreated, .campaignUpdated, .characterCreated, .characterUpdated, .commandUndone, .commandRedone:
                self?.reloadAllContext()
            default:
                break
            }
        }
    }

    // MARK: - 上下文与预设/历史刷新

    public func reloadAllContext() {
        do {
            self.campaigns = try container.campaignRepository.fetchAllCampaigns()
            self.characters = try container.characterRepository.fetchAllCharacters()

            // 合并内置预设与用户自订持久化预设（若尚未持久化过内置预设状态，仍完整展示内置列表）
            let stored = try container.dicePresetRepository.fetchAllPresets()
            let storedIds = Set(stored.map(\.id))
            let missingBuiltIns = DicePresetCatalog.builtInPresets.filter { !storedIds.contains($0.id) }
            self.allPresets = (stored + missingBuiltIns).sorted {
                if $0.isFavorite != $1.isFavorite { return $0.isFavorite && !$1.isFavorite }
                if $0.sortOrder != $1.sortOrder { return $0.sortOrder < $1.sortOrder }
                return $0.updatedAt > $1.updatedAt
            }

            self.historyRolls = try container.diceRollRepository.fetchDiceRolls(filter: historyFilter)
        } catch {
            container.router.showToast("读取骰盘数据失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func refreshHistory() {
        do {
            self.historyRolls = try container.diceRollRepository.fetchDiceRolls(filter: historyFilter)
        } catch {
            container.router.showToast("筛选骰录失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public var filteredPresets: [DicePreset] {
        allPresets.filter { preset in
            if onlyFavoritePresets && !preset.isFavorite { return false }
            if let cat = presetCategoryFilter, preset.category != cat { return false }
            return true
        }
    }

    // MARK: - 表达式编辑与概率更新

    public func onExpressionChanged() {
        do {
            let parsed = try evaluator.parse(expressionInput, modeOverride: selectedMode == .normal ? nil : selectedMode)
            self.parsedPreview = parsed
            self.parseErrorMessage = nil
            self.parseSuggestion = nil
            recomputeProbability()
        } catch let err as DiceParseError {
            self.parsedPreview = nil
            self.parseErrorMessage = err.message
            self.parseSuggestion = err.suggestion.isEmpty ? nil : err.suggestion
            self.probabilityDistribution = nil
            self.probabilityErrorMessage = err.errorDescription
        } catch {
            self.parsedPreview = nil
            self.parseErrorMessage = error.localizedDescription
            self.parseSuggestion = nil
            self.probabilityDistribution = nil
        }
    }

    public func recomputeProbability() {
        guard parseErrorMessage == nil else { return }
        do {
            let dist = try probabilityEngine.analyze(
                expression: expressionInput,
                rollMode: selectedMode,
                preferredMode: probabilityMode
            )
            self.probabilityDistribution = dist
            self.probabilityErrorMessage = nil
            // 将目标 DC 保持在分布合理可视化范围内
            if targetDCThreshold < dist.minimumValue || targetDCThreshold > dist.maximumValue + 5 {
                targetDCThreshold = max(dist.minimumValue, min(dist.maximumValue, Int(dist.mean.rounded())))
            }
        } catch {
            self.probabilityDistribution = nil
            self.probabilityErrorMessage = error.localizedDescription
        }
    }

    public func appendToken(_ token: String) {
        container.sensoryDispatcher.dispatch(.brassLatch)
        let trimmed = expressionInput.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            expressionInput = token.hasPrefix("+") ? String(token.dropFirst()) : token
            return
        }
        if token.hasPrefix("d") && trimmed.last?.isNumber == true {
            expressionInput += token
        } else if token == "+" || token == "-" || token.hasPrefix("kh") || token.hasPrefix("kl") || token == "!" {
            expressionInput += token
        } else if trimmed.last == "+" || trimmed.last == "-" || trimmed.last == "(" {
            expressionInput += token
        } else {
            expressionInput += "+\(token)"
        }
    }

    public func setQuickSingleDie(_ die: DieKind) {
        container.sensoryDispatcher.dispatch(.brassLatch)
        expressionInput = "1\(die.label)"
        activePresetId = nil
    }

    public func addModifierTrace(label: String, value: Int, category: DiceModifierCategory) {
        let cleanLabel = label.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanLabel.isEmpty, value != 0 else { return }
        modifierTraces.append(DiceModifierTrace(label: cleanLabel, value: value, category: category))
        let signPart = value > 0 ? "+\(value)" : "\(value)"
        expressionInput += signPart
        container.sensoryDispatcher.dispatch(.quillStroke)
    }

    public func clearModifierTraces() {
        modifierTraces.removeAll()
    }

    // MARK: - 物理桌面尺寸与掷骰执行

    public func updateArenaSize(_ size: CGSize) {
        physicsWorld.updateArenaSize(size)
        if !physicsWorld.bodies.isEmpty {
            physicsBodies = physicsWorld.bodies
        }
    }

    /// 【业务意图】：执行完整掷骰流程：解析骰式 → 若开启物理桌面则投出刚体并在停稳后按真实读数入库；否则立即求值入库。
    public func performRoll(throwImpulse: CGVector? = nil) {
        guard parseErrorMessage == nil else {
            container.sensoryDispatcher.dispatch(.waxSealStamp)
            container.router.showToast(parseErrorMessage ?? "骰式格式有误", tone: .crimsonAlert)
            return
        }

        do {
            var rng = SystemRandomNumberGenerator()
            let report = try evaluator.evaluate(
                expressionInput,
                mode: selectedMode,
                presetFaceValues: nil,
                using: &rng
            )

            // 将刚体骰子映射到物理桌面上（最多同时渲染 18 颗主要骰子保证流畅与可读性）
            let visualDice = Array(report.allOutcomes.prefix(18))
            if enablePhysicsAnimation && !visualDice.isEmpty {
                startPhysicsSimulation(for: report, visualDice: visualDice, throwImpulse: throwImpulse)
            } else {
                finalizeAndPersist(report: report)
            }
        } catch {
            container.router.showToast("掷骰失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    private func startPhysicsSimulation(
        for report: DiceEvaluationReport,
        visualDice: [DieOutcome],
        throwImpulse: CGVector?
    ) {
        physicsTask?.cancel()
        isPhysicsRolling = true

        let requests: [(dieKind: DieKind, targetFace: Int, isDropped: Bool, isExploded: Bool)] = visualDice.map {
            ($0.dieKind, $0.faceValue, $0.isDropped, $0.isExploded)
        }
        physicsWorld.launchDice(requests: requests, material: selectedMaterial, throwImpulseVector: throwImpulse)
        physicsBodies = physicsWorld.bodies

        // 首次投出桌面脉冲声效
        container.eventBus.publish(.diceCollisionImpact(normalizedImpulse: 0.72, material: selectedMaterial))

        physicsTask = Task { @MainActor [weak self] in
            guard let self else { return }
            let frameIntervalNs: UInt64 = self.container.isUITestingFastPhysics ? 12_000_000 : 16_666_667
            let stepDt = self.container.isUITestingFastPhysics ? 0.04 : (1.0 / 60.0)

            while !Task.isCancelled && !self.physicsWorld.isSimulationComplete {
                let events = self.physicsWorld.step(deltaTime: stepDt)
                self.physicsBodies = self.physicsWorld.bodies
                if let strongest = events.max(by: { $0.normalizedImpulse < $1.normalizedImpulse }) {
                    self.container.eventBus.publish(
                        .diceCollisionImpact(normalizedImpulse: strongest.normalizedImpulse, material: strongest.material)
                    )
                }
                try? await Task.sleep(nanoseconds: frameIntervalNs)
            }

            guard !Task.isCancelled else { return }
            self.physicsBodies = self.physicsWorld.bodies
            self.isPhysicsRolling = false
            self.finalizeAndPersist(report: report)
        }
    }

    private func finalizeAndPersist(report: DiceEvaluationReport) {
        self.latestReport = report
        let hasExploded = report.allOutcomes.contains(where: \.isExploded)
        if hasExploded && !report.isCriticalSuccess {
            container.sensoryDispatcher.dispatch(.diceExplodeSpark)
        }

        // 若未手动填入追溯条目但表达式含有常数修正，自动补齐一条基底修正说明
        var traces = modifierTraces
        if traces.isEmpty && report.totalModifier != 0 {
            traces.append(
                DiceModifierTrace(
                    label: "表达式定值修正",
                    value: report.totalModifier,
                    category: .temporary
                )
            )
        }

        let effectiveMode: RollMode = isPrivateToGM ? .secretGM : report.mode
        let resolvedRoller: String
        if let charId = selectedCharacterId,
           let ch = characters.first(where: { $0.id == charId }) {
            resolvedRoller = ch.name
        } else {
            resolvedRoller = rollerName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "桌面主持人" : rollerName
        }

        let roll = report.toDiceRoll(
            campaignId: selectedCampaignId,
            sessionId: linkedSessionId,
            characterId: selectedCharacterId,
            encounterId: linkedEncounterId,
            rollerName: resolvedRoller,
            label: rollLabel,
            sceneTag: sceneTag,
            modifierBreakdown: traces,
            presetId: activePresetId,
            isPrivateToGM: isPrivateToGM || effectiveMode == .secretGM,
            dieMaterial: selectedMaterial
        )

        do {
            let cmd = RollDiceCommand(
                diceRoll: roll,
                repository: container.diceRollRepository,
                eventBus: container.eventBus
            )
            try container.commandHistory.perform(cmd)
            self.latestSavedRoll = roll
            if roll.isCriticalSuccess {
                container.router.showToast("大成功！\(roll.expression) = \(roll.totalResult)", tone: .emeraldSuccess)
            } else if roll.isCriticalFailure {
                container.router.showToast("大失败！\(roll.expression) = \(roll.totalResult)", tone: .crimsonAlert)
            }
        } catch {
            container.router.showToast("保存骰录失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    // MARK: - 预设管理与历史回放

    public func applyPreset(_ preset: DicePreset, executeImmediately: Bool = false) {
        container.sensoryDispatcher.dispatch(.brassLatch)
        self.activePresetId = preset.id.uuidString
        self.rollLabel = preset.title
        self.sceneTag = preset.sceneTag
        self.selectedMode = preset.defaultMode
        self.modifierTraces = preset.modifierTraces
        self.expressionInput = preset.expression
        if executeImmediately {
            performRoll()
        }
    }

    public func toggleFavoritePreset(_ preset: DicePreset) {
        var updated = preset
        updated.isFavorite.toggle()
        updated.updatedAt = Date()
        do {
            let cmd = SaveDicePresetCommand(
                preset: updated,
                previousSnapshot: preset,
                repository: container.dicePresetRepository,
                eventBus: container.eventBus
            )
            try container.commandHistory.perform(cmd)
        } catch {
            container.router.showToast("更新收藏失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func saveCustomPreset(
        title: String,
        subtitle: String,
        expression: String,
        category: DicePresetCategory,
        defaultMode: RollMode,
        sceneTag: String
    ) {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty else {
            container.router.showToast("预设名称不能为空", tone: .crimsonAlert)
            return
        }
        do {
            _ = try evaluator.parse(expression, modeOverride: nil)
            var preset = editingPreset ?? DicePreset(
                title: cleanTitle,
                subtitle: subtitle,
                expression: expression,
                defaultMode: defaultMode,
                category: category,
                sceneTag: sceneTag,
                isFavorite: true,
                isBuiltIn: false,
                sortOrder: 200
            )
            preset.title = cleanTitle
            preset.subtitle = subtitle
            preset.expression = expression
            preset.category = category
            preset.defaultMode = defaultMode
            preset.sceneTag = sceneTag
            preset.updatedAt = Date()

            let cmd = SaveDicePresetCommand(
                preset: preset,
                previousSnapshot: editingPreset,
                repository: container.dicePresetRepository,
                eventBus: container.eventBus
            )
            try container.commandHistory.perform(cmd)
            editingPreset = nil
            isShowingPresetEditor = false
            container.router.showToast("已保存预设「\(cleanTitle)」", tone: .emeraldSuccess)
        } catch {
            container.router.showToast("预设骰式无效：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func deletePreset(_ preset: DicePreset) {
        guard !preset.isBuiltIn else {
            container.router.showToast("内置预设不可删除，可取消收藏", tone: .arcaneBrass)
            return
        }
        do {
            let cmd = DeleteDicePresetCommand(
                preset: preset,
                repository: container.dicePresetRepository,
                eventBus: container.eventBus
            )
            try container.commandHistory.perform(cmd)
        } catch {
            container.router.showToast("删除预设失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func replayRollFromHistory(_ roll: DiceRoll) {
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        self.expressionInput = roll.expression
        self.selectedMode = roll.mode == .secretGM ? .normal : roll.mode
        self.isPrivateToGM = roll.isPrivateToGM
        self.rollLabel = roll.label
        self.sceneTag = roll.sceneTag
        self.modifierTraces = roll.modifierBreakdown
        self.selectedMaterial = roll.dieMaterial
        self.selectedCampaignId = roll.campaignId
        self.selectedCharacterId = roll.characterId
        self.selectedHistoryRollForReplay = roll
    }

    public func deleteHistoryRoll(_ roll: DiceRoll) {
        do {
            let cmd = DeleteDiceRollCommand(roll: roll, repository: container.diceRollRepository)
            try container.commandHistory.perform(cmd)
            reloadAllContext()
        } catch {
            container.router.showToast("删除骰录失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }
}
