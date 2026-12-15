//
//  CombatTrackerViewModel.swift
//  LoomTable
//
//  【职责说明】：先攻战斗指挥台核心 ViewModel，统一协调多遭遇列表、5态可撤销状态机、PC/生物模板导入、先攻批量与拖拽、回合计时器、伤疗演算、条件矩阵、专注/死豁与战报导出。
//  【设计模式】：MVVM ViewModel + 观察者订阅 + 命令调用端。
//  【设计原则】：遵循单一职责原则 (SRP)、迪米特法则 (LoD) 与依赖倒置原则 (DIP)。
//

import Foundation
import Observation

/// 【职责说明】：先攻指挥台底部功能分区页签。
/// 【设计模式】：强类型视图分区枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum CombatCommandPanelTab: String, CaseIterable, Sendable, Identifiable {
    case turnQueue
    case chronicle
    case bestiaryQuick
    case settingsAndTools

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .turnQueue: return "先攻队列"
        case .chronicle: return "战局编年"
        case .bestiaryQuick: return "生物图鉴"
        case .settingsAndTools: return "战术配置"
        }
    }
}

/// 【职责说明】：遭遇列表页的过滤视图模型。
/// 【设计模式】：MVVM ViewModel。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
@Observable
public final class CombatEncounterListViewModel {
    private let container: AppContainer
    private var eventToken: EventSubscriptionToken?

    public private(set) var encounters: [CombatEncounter] = []
    public private(set) var campaigns: [Campaign] = []
    public var selectedCampaignFilterId: UUID? = nil
    public var isShowingCreateSheet: Bool = false

    public init(container: AppContainer) {
        self.container = container
        reload()
        self.eventToken = container.eventBus.subscribe { [weak self] event in
            switch event {
            case .encounterCreated, .encounterUpdated, .encounterDeleted, .encounterPhaseChanged,
                 .encounterTurnAdvanced, .campaignCreated, .campaignUpdated, .campaignDeleted,
                 .sampleAtlasLoaded, .commandUndone, .commandRedone:
                self?.reload()
            default:
                break
            }
        }
    }

    public func reload() {
        do {
            self.campaigns = try container.campaignRepository.fetchAllCampaigns()
            if let filterId = selectedCampaignFilterId {
                self.encounters = try container.encounterRepository.fetchEncounters(campaignId: filterId)
            } else {
                self.encounters = try container.encounterRepository.fetchAllEncounters()
            }
        } catch {
            container.router.showToast("读取战斗遭遇失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public var filteredEncounters: [CombatEncounter] {
        guard let filterId = selectedCampaignFilterId else { return encounters }
        return encounters.filter { $0.campaignId == filterId }
    }

    public func campaignTitle(for campaignId: UUID) -> String {
        campaigns.first(where: { $0.id == campaignId })?.title ?? "未归属战役"
    }

    public func createEncounter(
        campaignId: UUID,
        title: String,
        environmentNotes: String,
        importAllPartyPCs: Bool,
        initialCreatureTemplates: [OriginalCreatureTemplate]
    ) -> CombatEncounter? {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty else {
            container.router.showToast("遭遇名称不能为空", tone: .crimsonAlert)
            return nil
        }

        let encounterId = UUID()
        var combatants: [CombatantEntry] = []

        if importAllPartyPCs {
            let pcs = (try? container.characterRepository.fetchCharacters(campaignId: campaignId)) ?? []
            for pc in pcs {
                combatants.append(Self.makeCombatant(from: pc, encounterId: encounterId))
            }
        }

        var nameCounts: [String: Int] = [:]
        for tpl in initialCreatureTemplates {
            let nextIdx = (nameCounts[tpl.id] ?? 0) + 1
            nameCounts[tpl.id] = nextIdx
            let totalSame = initialCreatureTemplates.filter { $0.id == tpl.id }.count
            combatants.append(
                tpl.makeCombatant(
                    encounterId: encounterId,
                    instanceIndex: totalSame > 1 ? nextIdx : nil,
                    side: .enemy
                )
            )
        }

        let pcs = (try? container.characterRepository.fetchCharacters(campaignId: campaignId)) ?? []
        var encounter = CombatEncounter(
            id: encounterId,
            campaignId: campaignId,
            title: cleanTitle,
            status: .preparing,
            currentRound: 1,
            activeTurnIndex: 0,
            environmentNotes: environmentNotes,
            combatants: combatants,
            phase: .idle,
            combatLog: [
                CombatChronicleEntry(
                    round: 1,
                    actorName: "战局创建",
                    kind: .phaseTransition,
                    message: "建立战斗遭遇《\(cleanTitle)》，初始参战单位 \(combatants.count) 名。"
                )
            ]
        )
        let assessment = CombatTurnAndConditionEngine.assessDifficulty(for: encounter, partyCharacters: pcs)
        encounter.difficultyRating = assessment.ratingLabel

        do {
            let cmd = CreateCombatEncounterCommand(
                encounter: encounter,
                repository: container.encounterRepository,
                eventBus: container.eventBus
            )
            try container.commandHistory.perform(cmd)
            isShowingCreateSheet = false
            reload()
            return encounter
        } catch {
            container.router.showToast("创建遭遇失败：\(error.localizedDescription)", tone: .crimsonAlert)
            return nil
        }
    }

    public func deleteEncounter(_ encounter: CombatEncounter) {
        container.router.confirmDialog = ConfirmDialogPayload(
            title: "封存移除遭遇？",
            message: "将移除「\(encounter.title)」，操作完成后仍可通过底部撤销条还原。",
            confirmTitle: "确认移除",
            isDestructive: true
        ) { [weak self] in
            guard let self else { return }
            do {
                let cmd = DeleteCombatEncounterCommand(
                    encounter: encounter,
                    repository: self.container.encounterRepository,
                    eventBus: self.container.eventBus
                )
                try self.container.commandHistory.perform(cmd)
            } catch {
                self.container.router.showToast("移除遭遇失败：\(error.localizedDescription)", tone: .crimsonAlert)
            }
        }
    }

    public static func makeCombatant(from character: Character, encounterId: UUID) -> CombatantEntry {
        let strategy = RulesetStrategyRegistry().strategy(for: character.rulesetKind)
        let acReport = CharacterCombatCalculator.calculateArmorClass(for: character, strategy: strategy)
        let dexMod = CharacterCombatCalculator.attributeModifier(for: "DEX", in: character, strategy: strategy)
        let initBonus = character.initiativeBonus != 0 ? character.initiativeBonus : dexMod
        let concSpell = character.spellbook.activeConcentrationSpellId.flatMap { spellId in
            character.spellbook.knownSpells.first(where: { $0.id == spellId })?.name
        } ?? ""

        return CombatantEntry(
            encounterId: encounterId,
            linkedCharacterId: character.id,
            displayName: character.name,
            side: character.isPlayerCharacter ? .party : .ally,
            initiativeScore: 10 + initBonus,
            tieBreakerBonus: initBonus,
            currentHP: character.currentHP,
            maxHP: character.maxHP,
            temporaryHP: character.temporaryHP,
            armorClass: acReport.totalAC,
            conditions: [],
            isConcentrating: !concSpell.isEmpty,
            isHiddenFromPlayers: false,
            hasActedThisRound: false,
            notes: "\(character.archetypeOrClass) Lv.\(character.levelOrTier)",
            concentrationSpellName: concSpell,
            deathSaveSuccesses: character.vitality.deathSaveSuccesses,
            deathSaveFailures: character.vitality.deathSaveFailures
        )
    }
}

// MARK: - 主战斗指挥台 ViewModel

/// 【职责说明】：单场先攻战斗遭遇的全功能指挥台 ViewModel。
/// 【设计模式】：MVVM ViewModel + 状态模式代理 + 命令派发器。
/// 【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)。
@MainActor
@Observable
public final class CombatTrackerViewModel {
    public let encounterId: UUID
    private let container: AppContainer
    private var eventToken: EventSubscriptionToken?
    private var timerTask: Task<Void, Never>?

    public private(set) var encounter: CombatEncounter?
    public private(set) var campaignCharacters: [Character] = []
    public private(set) var campaignSessions: [SessionLog] = []

    // UI 视图切换与弹窗状态
    public var activeTab: CombatCommandPanelTab = .turnQueue
    public var useBattleParchmentTheme: Bool = false
    public var isFullScreenGMMode: Bool = false
    public var isPlayerSharedView: Bool = false

    public var isShowingBestiarySheet: Bool = false
    public var isShowingPCImportSheet: Bool = false
    public var isShowingCustomCombatantSheet: Bool = false
    public var damageTarget: CombatantEntry?
    public var conditionTarget: CombatantEntry?
    public var deathSaveTarget: CombatantEntry?
    public var isShowingRecapExportSheet: Bool = false

    // 回合倒计时状态
    public private(set) var turnRemainingSeconds: Int = 60
    public private(set) var isTurnTimerRunning: Bool = false
    private var currentTurnStartTime: Date = Date()

    public init(encounterId: UUID, container: AppContainer) {
        self.encounterId = encounterId
        self.container = container
        reload()
        self.eventToken = container.eventBus.subscribe { [weak self] event in
            switch event {
            case .encounterUpdated(let eid, _, _),
                 .encounterPhaseChanged(let eid, _, _),
                 .encounterTurnAdvanced(let eid, _, _),
                 .combatDamageApplied(let eid, _, _, _, _),
                 .combatHealingApplied(let eid, _, _),
                 .combatConditionChanged(let eid, _, _, _),
                 .combatChronicleExported(let eid, _):
                if eid == self?.encounterId {
                    self?.reload()
                }
            case .commandUndone, .commandRedone, .characterUpdated, .sessionCreated, .sessionUpdated:
                self?.reload()
            default:
                break
            }
        }
    }

    public var currentState: any ICombatEncounterState {
        CombatStateFactory.state(for: encounter?.phase ?? .idle)
    }

    public var difficultyAssessment: EncounterDifficultyAssessment? {
        guard let encounter else { return nil }
        return CombatTurnAndConditionEngine.assessDifficulty(for: encounter, partyCharacters: campaignCharacters)
    }

    public func reload() {
        do {
            guard let fetched = try container.encounterRepository.fetchEncounter(id: encounterId) else {
                self.encounter = nil
                stopTurnTimer()
                return
            }
            self.encounter = fetched
            self.campaignCharacters = try container.characterRepository.fetchCharacters(campaignId: fetched.campaignId)
            self.campaignSessions = try container.sessionRepository.fetchSessions(campaignId: fetched.campaignId)
            if !isTurnTimerRunning {
                self.turnRemainingSeconds = fetched.turnTimerLimitSeconds
            }
        } catch {
            container.router.showToast("读取战局失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    // MARK: - 状态机跃迁与回合流转

    public func transitionPhase(to target: CombatStatePhase, note: String = "") {
        guard let before = encounter else { return }
        do {
            var after = try CombatStateFactory.transition(before, to: target, note: note)
            after.difficultyRating = CombatTurnAndConditionEngine.assessDifficulty(for: after, partyCharacters: campaignCharacters).ratingLabel

            let cmd = MutateCombatEncounterCommand(
                actionTitle: "战局 → \(target.displayName)",
                categoryLabel: "阶段",
                before: before,
                after: after,
                repository: container.encounterRepository,
                eventBus: container.eventBus,
                domainEventOnExecute: .encounterPhaseChanged(encounterId: before.id, from: before.phase, to: target)
            )
            try container.commandHistory.perform(cmd)
            if target == .turnActive {
                resetAndMaybeStartTurnTimer()
            } else {
                stopTurnTimer()
            }
        } catch {
            container.router.showToast(error.localizedDescription, tone: .crimsonAlert)
        }
    }

    public func executePrimaryStateAction() {
        guard let encounter else { return }
        switch encounter.phase {
        case .idle:
            transitionPhase(to: .initiativeRolling)
        case .initiativeRolling:
            transitionPhase(to: .turnActive)
        case .turnActive:
            advanceTurn()
        case .roundResolving:
            beginNextRound()
        case .concluded:
            break
        }
    }

    public func advanceTurn() {
        guard let before = encounter else { return }
        let elapsed = Date().timeIntervalSince(currentTurnStartTime)
        let result = CombatTurnAndConditionEngine.advanceTurn(in: before, elapsedSecondsOnCurrentTurn: elapsed)
        var updatedEncounter = result.updatedEncounter
        updatedEncounter.difficultyRating = CombatTurnAndConditionEngine.assessDifficulty(for: updatedEncounter, partyCharacters: campaignCharacters).ratingLabel

        let actorLabel = result.enteredRoundResolving
            ? "进入第 \(before.currentRound) 轮结算"
            : "轮到「\(result.nextActorName ?? "")」"

        let cmd = MutateCombatEncounterCommand(
            actionTitle: actorLabel,
            categoryLabel: "回合",
            before: before,
            after: updatedEncounter,
            repository: container.encounterRepository,
            eventBus: container.eventBus,
            domainEventOnExecute: .encounterTurnAdvanced(
                encounterId: before.id,
                round: updatedEncounter.currentRound,
                activeCombatantName: result.nextActorName ?? "轮次结算"
            )
        )
        do {
            try container.commandHistory.perform(cmd)
            if result.enteredRoundResolving {
                stopTurnTimer()
            } else {
                resetAndMaybeStartTurnTimer()
            }
            if !result.startOfTurnDotAlerts.isEmpty {
                container.router.showToast("回合初持续效果：\(result.startOfTurnDotAlerts.joined(separator: "；"))", tone: .arcaneBrass)
            }
        } catch {
            container.router.showToast("推进回合失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func beginNextRound() {
        guard let before = encounter else { return }
        do {
            let after = try CombatTurnAndConditionEngine.beginNextRound(in: before)
            let cmd = MutateCombatEncounterCommand(
                actionTitle: "开启第 \(after.currentRound) 轮",
                categoryLabel: "轮次",
                before: before,
                after: after,
                repository: container.encounterRepository,
                eventBus: container.eventBus,
                domainEventOnExecute: .encounterTurnAdvanced(
                    encounterId: before.id,
                    round: after.currentRound,
                    activeCombatantName: after.orderedCombatants.first?.displayName ?? ""
                )
            )
            try container.commandHistory.perform(cmd)
            resetAndMaybeStartTurnTimer()
        } catch {
            container.router.showToast(error.localizedDescription, tone: .crimsonAlert)
        }
    }

    // MARK: - 先攻投掷、拖拽重排与参战者管理

    public func rollAllInitiatives(onlyEnemies: Bool = false) {
        guard let before = encounter, !before.combatants.isEmpty else {
            container.router.showToast("请先添加参战单位", tone: .crimsonAlert)
            return
        }
        var rng = SystemRandomNumberGenerator()
        let after = CombatTurnAndConditionEngine.rollInitiativeForAll(in: before, onlyEnemies: onlyEnemies, using: &rng)

        let cmd = MutateCombatEncounterCommand(
            actionTitle: onlyEnemies ? "批量投掷敌方先攻" : "全体批量投掷先攻",
            categoryLabel: "先攻",
            before: before,
            after: after,
            repository: container.encounterRepository,
            eventBus: container.eventBus
        )
        do {
            try container.commandHistory.perform(cmd)
            container.sensoryDispatcher.dispatch(.diceClatter)
        } catch {
            container.router.showToast("投掷先攻失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func moveCombatant(from source: IndexSet, to destination: Int) {
        guard let before = encounter else { return }
        var ids = before.orderedCombatants.map(\.id)
        let moving = source.sorted().reversed().map { ids.remove(at: $0) }.reversed()
        let adjustedDest = min(ids.count, max(0, destination - source.filter { $0 < destination }.count))
        ids.insert(contentsOf: moving, at: adjustedDest)

        let after = CombatTurnAndConditionEngine.applyManualReorder(orderedIds: ids, to: before)
        let cmd = MutateCombatEncounterCommand(
            actionTitle: "调整先攻行动顺位",
            categoryLabel: "顺位",
            before: before,
            after: after,
            repository: container.encounterRepository,
            eventBus: container.eventBus
        )
        try? container.commandHistory.perform(cmd)
    }

    public func setInitiativeScore(for combatantId: UUID, to newScore: Int) {
        guard let before = encounter,
              let idx = before.combatants.firstIndex(where: { $0.id == combatantId }) else { return }
        var after = before
        after.combatants[idx].initiativeScore = newScore
        after.combatants[idx].sortOrderOverride = nil
        after.updatedAt = Date()
        let name = after.combatants[idx].displayName
        let cmd = MutateCombatEncounterCommand(
            actionTitle: "修改「\(name)」先攻为 \(newScore)",
            categoryLabel: "先攻",
            before: before,
            after: after,
            repository: container.encounterRepository,
            eventBus: container.eventBus
        )
        try? container.commandHistory.perform(cmd)
    }

    public func addPartyCharacters(_ selectedCharacters: [Character]) {
        guard let before = encounter, !selectedCharacters.isEmpty else { return }
        var after = before
        let existingIds = Set(before.combatants.compactMap(\.linkedCharacterId))
        var addedNames: [String] = []

        for ch in selectedCharacters where !existingIds.contains(ch.id) {
            after.combatants.append(CombatEncounterListViewModel.makeCombatant(from: ch, encounterId: before.id))
            addedNames.append(ch.name)
        }
        guard !addedNames.isEmpty else {
            container.router.showToast("所选角色已在当前遭遇中", tone: .arcaneBrass)
            return
        }

        after.difficultyRating = CombatTurnAndConditionEngine.assessDifficulty(for: after, partyCharacters: campaignCharacters).ratingLabel
        after.combatLog.append(
            CombatChronicleEntry(
                round: after.currentRound,
                actorName: "编排增援",
                kind: .note,
                message: "导入我方角色：\(addedNames.joined(separator: "、"))。"
            )
        )
        after.updatedAt = Date()

        let cmd = MutateCombatEncounterCommand(
            actionTitle: "导入 \(addedNames.count) 名冒险者",
            categoryLabel: "编排",
            before: before,
            after: after,
            repository: container.encounterRepository,
            eventBus: container.eventBus
        )
        try? container.commandHistory.perform(cmd)
    }

    public func addCreatureFromBestiary(
        _ template: OriginalCreatureTemplate,
        count: Int = 1,
        side: CombatantSide = .enemy,
        isHidden: Bool = false,
        alsoRegisterCampaignNPC: Bool = false
    ) {
        guard let before = encounter else { return }
        var after = before
        let safeCount = max(1, min(12, count))
        let existingSame = before.combatants.filter { $0.templateId == template.id }.count

        var linkedNpcId: UUID? = nil
        if alsoRegisterCampaignNPC {
            let npc = template.makeCampaignNPC(campaignId: before.campaignId, disposition: side == .enemy ? .hostile : .neutral, isRevealedToPlayers: !isHidden)
            try? container.npcRepository.saveNPC(npc)
            linkedNpcId = npc.id
        }

        for idx in 1...safeCount {
            let numberSuffix: Int? = (safeCount > 1 || existingSame > 0) ? (existingSame + idx) : nil
            after.combatants.append(
                template.makeCombatant(
                    encounterId: before.id,
                    instanceIndex: numberSuffix,
                    side: side,
                    linkedNPCId: linkedNpcId,
                    isHidden: isHidden
                )
            )
        }

        after.difficultyRating = CombatTurnAndConditionEngine.assessDifficulty(for: after, partyCharacters: campaignCharacters).ratingLabel
        after.combatLog.append(
            CombatChronicleEntry(
                round: after.currentRound,
                actorName: "敌军增援",
                kind: .note,
                message: "置入 \(template.name) ×\(safeCount)（\(template.formattedCR)）。",
                isSecretToGM: isHidden
            )
        )
        after.updatedAt = Date()

        let cmd = MutateCombatEncounterCommand(
            actionTitle: "加入「\(template.name)」×\(safeCount)",
            categoryLabel: "图鉴",
            before: before,
            after: after,
            repository: container.encounterRepository,
            eventBus: container.eventBus
        )
        try? container.commandHistory.perform(cmd)
        container.router.showToast("已置入 \(template.name) ×\(safeCount)", tone: .emeraldSuccess)
    }

    public func addCustomCombatant(
        name: String,
        side: CombatantSide,
        maxHP: Int,
        armorClass: Int,
        initiativeBonus: Int,
        isHidden: Bool
    ) {
        guard let before = encounter else { return }
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }

        var after = before
        let entry = CombatantEntry(
            encounterId: before.id,
            displayName: clean,
            side: side,
            initiativeScore: 10 + initiativeBonus,
            tieBreakerBonus: initiativeBonus,
            currentHP: maxHP,
            maxHP: maxHP,
            armorClass: armorClass,
            isHiddenFromPlayers: isHidden
        )
        after.combatants.append(entry)
        after.difficultyRating = CombatTurnAndConditionEngine.assessDifficulty(for: after, partyCharacters: campaignCharacters).ratingLabel
        after.updatedAt = Date()

        let cmd = MutateCombatEncounterCommand(
            actionTitle: "新增参战单位「\(clean)」",
            categoryLabel: "编排",
            before: before,
            after: after,
            repository: container.encounterRepository,
            eventBus: container.eventBus
        )
        try? container.commandHistory.perform(cmd)
    }

    public func removeCombatant(id: UUID) {
        guard let before = encounter,
              let target = before.combatants.first(where: { $0.id == id }) else { return }
        var after = before
        after.combatants.removeAll { $0.id == id }
        if after.activeTurnIndex >= after.orderedCombatants.count {
            after.activeTurnIndex = max(0, after.orderedCombatants.count - 1)
        }
        after.updatedAt = Date()
        let cmd = MutateCombatEncounterCommand(
            actionTitle: "移出参战者「\(target.displayName)」",
            categoryLabel: "编排",
            before: before,
            after: after,
            repository: container.encounterRepository,
            eventBus: container.eventBus
        )
        try? container.commandHistory.perform(cmd)
    }

    public func togglePlayerVisibility(for combatantId: UUID) {
        guard let before = encounter,
              let idx = before.combatants.firstIndex(where: { $0.id == combatantId }) else { return }
        var after = before
        after.combatants[idx].isHiddenFromPlayers.toggle()
        let name = after.combatants[idx].displayName
        let hidden = after.combatants[idx].isHiddenFromPlayers
        let cmd = MutateCombatEncounterCommand(
            actionTitle: hidden ? "隐匿「\(name)」" : "揭露「\(name)」",
            categoryLabel: "视野",
            before: before,
            after: after,
            repository: container.encounterRepository,
            eventBus: container.eventBus
        )
        try? container.commandHistory.perform(cmd)
    }

    // MARK: - 伤疗、临时护盾、专注与条件矩阵

    public func applyDamage(
        to targetId: UUID,
        request: CombatDamageRequest
    ) -> DamageResolutionReport? {
        guard let before = encounter,
              let idx = before.combatants.firstIndex(where: { $0.id == targetId }) else { return nil }
        let report = CombatDamageResolutionEngine.resolveDamage(request, against: before.combatants[idx])

        var after = before
        after.combatants[idx] = report.updatedCombatant
        after.combatLog.append(
            CombatChronicleEntry(
                round: after.currentRound,
                actorName: request.sourceName,
                targetName: report.updatedCombatant.displayName,
                kind: .damage,
                message: report.chronicleMessage,
                isSecretToGM: report.updatedCombatant.isHiddenFromPlayers
            )
        )
        after.updatedAt = Date()

        let cmd = MutateCombatEncounterCommand(
            actionTitle: "\(report.updatedCombatant.displayName) -\(report.finalDamage) HP",
            categoryLabel: "伤害",
            before: before,
            after: after,
            repository: container.encounterRepository,
            eventBus: container.eventBus,
            domainEventOnExecute: .combatDamageApplied(
                encounterId: before.id,
                targetName: report.updatedCombatant.displayName,
                finalDamage: report.finalDamage,
                damageType: request.damageType,
                wasCritical: request.isCriticalHit
            )
        )
        do {
            try container.commandHistory.perform(cmd)
            if let concDC = report.triggeredConcentrationSaveDC {
                container.router.showToast("⚠️ \(report.updatedCombatant.displayName) 须进行 DC \(concDC) 体质专注豁免！", tone: .arcaneBrass)
            }
            return report
        } catch {
            container.router.showToast("应用伤害失败：\(error.localizedDescription)", tone: .crimsonAlert)
            return nil
        }
    }

    public func applyHealing(
        to targetId: UUID,
        amount: Int,
        sourceName: String = "治疗",
        convertOverflowToTempHP: Bool = false
    ) {
        guard let before = encounter,
              let idx = before.combatants.firstIndex(where: { $0.id == targetId }) else { return }
        let report = CombatDamageResolutionEngine.resolveHealing(
            amount: amount,
            sourceName: sourceName,
            convertOverflowToTempHP: convertOverflowToTempHP,
            on: before.combatants[idx]
        )

        var after = before
        after.combatants[idx] = report.updatedCombatant
        after.combatLog.append(
            CombatChronicleEntry(
                round: after.currentRound,
                actorName: sourceName,
                targetName: report.updatedCombatant.displayName,
                kind: .healing,
                message: report.chronicleMessage,
                isSecretToGM: report.updatedCombatant.isHiddenFromPlayers
            )
        )
        after.updatedAt = Date()

        let cmd = MutateCombatEncounterCommand(
            actionTitle: "\(report.updatedCombatant.displayName) +\(report.actualHPRestored) HP",
            categoryLabel: "治疗",
            before: before,
            after: after,
            repository: container.encounterRepository,
            eventBus: container.eventBus,
            domainEventOnExecute: .combatHealingApplied(
                encounterId: before.id,
                targetName: report.updatedCombatant.displayName,
                healingAmount: report.actualHPRestored
            )
        )
        try? container.commandHistory.perform(cmd)
    }

    public func applyTemporaryHP(to targetId: UUID, amount: Int, stack: Bool = false) {
        guard let before = encounter,
              let idx = before.combatants.firstIndex(where: { $0.id == targetId }) else { return }
        var after = before
        after.combatants[idx] = CombatDamageResolutionEngine.applyTemporaryHP(
            amount,
            stackOrTakeHigher: stack,
            to: before.combatants[idx]
        )
        let name = after.combatants[idx].displayName
        after.combatLog.append(
            CombatChronicleEntry(
                round: after.currentRound,
                actorName: "防护加持",
                targetName: name,
                kind: .healing,
                message: "「\(name)」获得临时生命护盾（当前护盾：\(after.combatants[idx].temporaryHP)）。"
            )
        )
        after.updatedAt = Date()

        let cmd = MutateCombatEncounterCommand(
            actionTitle: "为「\(name)」赋盾 \(after.combatants[idx].temporaryHP)",
            categoryLabel: "护盾",
            before: before,
            after: after,
            repository: container.encounterRepository,
            eventBus: container.eventBus
        )
        try? container.commandHistory.perform(cmd)
    }

    public func toggleConcentration(for targetId: UUID, spellName: String) {
        guard let before = encounter,
              let idx = before.combatants.firstIndex(where: { $0.id == targetId }) else { return }
        var after = before
        let turningOn = !after.combatants[idx].isConcentrating || (!spellName.isEmpty && after.combatants[idx].concentrationSpellName != spellName)
        after.combatants[idx].isConcentrating = turningOn
        after.combatants[idx].concentrationSpellName = turningOn ? (spellName.isEmpty ? "专注法术" : spellName) : ""

        let name = after.combatants[idx].displayName
        let msg = turningOn
            ? "「\(name)」开始专注维持《\(after.combatants[idx].concentrationSpellName)》。"
            : "「\(name)」的法术专注已结束或中断。"
        after.combatLog.append(
            CombatChronicleEntry(round: after.currentRound, actorName: name, kind: .concentration, message: msg)
        )
        after.updatedAt = Date()

        let cmd = MutateCombatEncounterCommand(
            actionTitle: turningOn ? "开启专注：\(name)" : "结束专注：\(name)",
            categoryLabel: "专注",
            before: before,
            after: after,
            repository: container.encounterRepository,
            eventBus: container.eventBus
        )
        try? container.commandHistory.perform(cmd)
    }

    public func addCondition(_ condition: CombatCondition, to targetId: UUID) {
        guard let before = encounter,
              let idx = before.combatants.firstIndex(where: { $0.id == targetId }) else { return }
        var after = before
        if let cid = condition.catalogId,
           let def = OriginalConditionCatalog.find(id: cid) {
            let check = OriginalConditionCatalog.evaluateConflict(adding: def, against: after.combatants[idx].conditions)
            if check.isBlocked {
                container.router.showToast("「\(def.name)」与目标当前状态「\(check.conflictingNames.joined(separator: "、"))」互斥免疫", tone: .arcaneBrass)
                return
            }
            if def.modifiers.breaksConcentration && after.combatants[idx].isConcentrating {
                after.combatants[idx].isConcentrating = false
                after.combatants[idx].concentrationSpellName = ""
            }
        }

        after.combatants[idx].conditions.append(condition)
        let targetName = after.combatants[idx].displayName
        after.combatLog.append(
            CombatChronicleEntry(
                round: after.currentRound,
                actorName: condition.sourceName.isEmpty ? "状态效果" : condition.sourceName,
                targetName: targetName,
                kind: .condition,
                message: "「\(targetName)」陷入【\(condition.name)】\(condition.remainingRounds.map { "（持续 \($0) 轮）" } ?? "")。"
            )
        )
        after.updatedAt = Date()

        let cmd = MutateCombatEncounterCommand(
            actionTitle: "\(targetName) 附加「\(condition.name)」",
            categoryLabel: "状态",
            before: before,
            after: after,
            repository: container.encounterRepository,
            eventBus: container.eventBus,
            domainEventOnExecute: .combatConditionChanged(
                encounterId: before.id,
                targetName: targetName,
                conditionName: condition.name,
                added: true
            )
        )
        try? container.commandHistory.perform(cmd)
    }

    public func removeCondition(conditionId: UUID, from targetId: UUID) {
        guard let before = encounter,
              let idx = before.combatants.firstIndex(where: { $0.id == targetId }),
              let cond = before.combatants[idx].conditions.first(where: { $0.id == conditionId }) else { return }
        var after = before
        after.combatants[idx].conditions.removeAll { $0.id == conditionId }
        let targetName = after.combatants[idx].displayName
        after.combatLog.append(
            CombatChronicleEntry(
                round: after.currentRound,
                actorName: "状态解除",
                targetName: targetName,
                kind: .condition,
                message: "「\(targetName)」解除了【\(cond.name)】。"
            )
        )
        after.updatedAt = Date()

        let cmd = MutateCombatEncounterCommand(
            actionTitle: "移除「\(targetName)」的\(cond.name)",
            categoryLabel: "状态",
            before: before,
            after: after,
            repository: container.encounterRepository,
            eventBus: container.eventBus,
            domainEventOnExecute: .combatConditionChanged(
                encounterId: before.id,
                targetName: targetName,
                conditionName: cond.name,
                added: false
            )
        )
        try? container.commandHistory.perform(cmd)
    }

    public func consumeLegendaryResistance(for targetId: UUID) {
        guard let before = encounter,
              let idx = before.combatants.firstIndex(where: { $0.id == targetId }),
              before.combatants[idx].legendaryResistancesCurrent > 0 else { return }
        var after = before
        after.combatants[idx].legendaryResistancesCurrent -= 1
        let unit = after.combatants[idx]
        after.combatLog.append(
            CombatChronicleEntry(
                round: after.currentRound,
                actorName: unit.displayName,
                kind: .legendary,
                message: "「\(unit.displayName)」消耗 1 次传奇抗性强行豁免成功！（剩余 \(unit.legendaryResistancesCurrent)/\(unit.legendaryResistancesMax)）"
            )
        )
        after.updatedAt = Date()
        let cmd = MutateCombatEncounterCommand(
            actionTitle: "\(unit.displayName) 触发传奇抗性",
            categoryLabel: "传奇",
            before: before,
            after: after,
            repository: container.encounterRepository,
            eventBus: container.eventBus
        )
        try? container.commandHistory.perform(cmd)
    }

    // MARK: - 死亡豁免与自定义日志

    public func performDeathSaveRoll(for targetId: UUID) -> DeathSaveRollResult? {
        guard let before = encounter,
              let idx = before.combatants.firstIndex(where: { $0.id == targetId }) else { return nil }
        let natural = Int.random(in: 1...20)
        return recordDeathSaveOutcome(naturalD20: natural, for: targetId)
    }

    public func recordDeathSaveOutcome(naturalD20: Int, for targetId: UUID) -> DeathSaveRollResult? {
        guard let before = encounter,
              let idx = before.combatants.firstIndex(where: { $0.id == targetId }) else { return nil }
        let res = CombatTurnAndConditionEngine.recordDeathSaveOutcomeOrRoll(naturalD20: naturalD20, on: before.combatants[idx])

        var after = before
        after.combatants[idx] = res.updatedCombatant
        after.combatLog.append(
            CombatChronicleEntry(
                round: after.currentRound,
                actorName: res.updatedCombatant.displayName,
                kind: .deathSave,
                message: res.chronicleMessage
            )
        )
        after.updatedAt = Date()

        let cmd = MutateCombatEncounterCommand(
            actionTitle: "\(res.updatedCombatant.displayName) 死亡豁免 \(res.naturalRoll)",
            categoryLabel: "死豁",
            before: before,
            after: after,
            repository: container.encounterRepository,
            eventBus: container.eventBus
        )
        try? container.commandHistory.perform(cmd)
        return res
    }

    public func appendManualNote(_ text: String, isSecret: Bool = false) {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, let before = encounter else { return }
        var after = before
        after.combatLog.append(
            CombatChronicleEntry(
                round: after.currentRound,
                actorName: "GM 手记",
                kind: .note,
                message: clean,
                isSecretToGM: isSecret
            )
        )
        after.updatedAt = Date()
        let cmd = MutateCombatEncounterCommand(
            actionTitle: "追加战局手记",
            categoryLabel: "纪要",
            before: before,
            after: after,
            repository: container.encounterRepository,
            eventBus: container.eventBus
        )
        try? container.commandHistory.perform(cmd)
    }

    // MARK: - 回合计时器

    public func toggleTurnTimerEnabled(_ enabled: Bool, limitSeconds: Int) {
        guard let before = encounter else { return }
        var after = before
        after.turnTimerEnabled = enabled
        after.turnTimerLimitSeconds = max(10, min(600, limitSeconds))
        after.updatedAt = Date()
        let cmd = MutateCombatEncounterCommand(
            actionTitle: enabled ? "开启回合计时器（\(after.turnTimerLimitSeconds)s）" : "关闭回合计时器",
            categoryLabel: "计时",
            before: before,
            after: after,
            repository: container.encounterRepository,
            eventBus: container.eventBus
        )
        try? container.commandHistory.perform(cmd)
        if enabled && after.phase == .turnActive {
            resetAndMaybeStartTurnTimer()
        } else {
            stopTurnTimer()
        }
    }

    public func resetAndMaybeStartTurnTimer() {
        timerTask?.cancel()
        currentTurnStartTime = Date()
        guard let enc = encounter else { return }
        turnRemainingSeconds = enc.turnTimerLimitSeconds
        guard enc.turnTimerEnabled && enc.phase == .turnActive && !container.isUITestingFastPhysics else {
            isTurnTimerRunning = false
            return
        }
        isTurnTimerRunning = true
        timerTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard let self, self.isTurnTimerRunning else { break }
                if self.turnRemainingSeconds > 0 {
                    self.turnRemainingSeconds -= 1
                    if self.turnRemainingSeconds == 0 {
                        self.container.sensoryDispatcher.dispatch(.waxSealStamp)
                        self.container.router.showToast("⏱ 当前单位回合思考计时已到！", tone: .arcaneBrass)
                    }
                }
            }
        }
    }

    public func stopTurnTimer() {
        timerTask?.cancel()
        timerTask = nil
        isTurnTimerRunning = false
    }

    // MARK: - 战后回顾导出与 PC 状态回写

    public func exportCombatRecapToSession(
        createNewSession: Bool,
        existingSession: SessionLog?,
        newSessionTitle: String,
        includeSecrets: Bool,
        syncHPToCharacters: Bool
    ) {
        guard let encounter else { return }
        let recap = CombatTurnAndConditionEngine.buildBattleRecapText(for: encounter, includeSecrets: includeSecrets)

        do {
            let targetSession: SessionLog
            let prevSession: SessionLog?
            if createNewSession {
                let nextNum = try container.sessionRepository.nextSessionNumber(campaignId: encounter.campaignId)
                let title = newSessionTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    ? "战斗回顾：\(encounter.title)"
                    : newSessionTitle
                let partyIds = encounter.combatants.compactMap(\.linkedCharacterId)
                targetSession = SessionLog(
                    campaignId: encounter.campaignId,
                    sessionNumber: nextNum,
                    title: title,
                    playedAt: Date(),
                    durationMinutes: max(30, encounter.currentRound * 15),
                    phase: .recapped,
                    summary: "《\(encounter.title)》交锋 \(encounter.currentRound) 轮战斗实录。",
                    chronicleNotes: recap,
                    participatingCharacterIds: partyIds,
                    tags: ["战斗战报", encounter.difficultyRating].filter { !$0.isEmpty }
                )
                prevSession = nil
            } else if var existing = existingSession {
                prevSession = existing
                let separator = existing.chronicleNotes.isEmpty ? "" : "\n\n"
                existing.chronicleNotes += separator + recap
                existing.updatedAt = Date()
                targetSession = existing
            } else {
                container.router.showToast("请选择目标团务日志或选择新建一幕", tone: .crimsonAlert)
                return
            }

            let exportCmd = ExportCombatRecapToSessionCommand(
                encounter: encounter,
                targetSession: targetSession,
                previousSessionSnapshot: prevSession,
                isCreatingNewSession: createNewSession,
                encounterRepository: container.encounterRepository,
                sessionRepository: container.sessionRepository,
                eventBus: container.eventBus
            )
            try container.commandHistory.perform(exportCmd)

            if syncHPToCharacters {
                syncPartyCharactersAfterCombat()
            }
            // Step 4 闭环：自动同步《战斗回顾》至战役编年史时间线（幂等去重）
            if let camp = try? container.campaignRepository.fetchCampaign(id: encounter.campaignId) {
                let existingChronicles = (try? container.chronicleRepository.fetchEvents(campaignId: encounter.campaignId)) ?? []
                if !existingChronicles.contains(where: { $0.linkedEncounterId == encounter.id }) {
                    let locs = (try? container.locationRepository.fetchLocations(campaignId: encounter.campaignId)) ?? []
                    let npcs = (try? container.npcRepository.fetchNPCs(campaignId: encounter.campaignId)) ?? []
                    let event = ChronicleAutoExtractEngine.makeChronicleEvent(
                        from: encounter,
                        calendar: camp.calendarSystem,
                        locations: locs,
                        npcs: npcs
                    )
                    try? container.commandHistory.perform(
                        SaveChronicleEventCommand(
                            previous: nil,
                            updated: event,
                            repository: container.chronicleRepository,
                            eventBus: container.eventBus
                        )
                    )
                }
            }

            isShowingRecapExportSheet = false
            container.router.showToast("已将「战斗回顾」写入团务日志与编年史《\(targetSession.title)》", tone: .emeraldSuccess)
        } catch {
            container.router.showToast("导出战报失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    /// 【业务意图】：将遭遇内参战非玩家单位一键建档或同步战后生死状态回 Wiki NPC 档案（可撤销）。
    public func syncCombatantsToWikiNPCs() {
        guard let before = encounter else { return }
        let existingNPCs = (try? container.npcRepository.fetchNPCs(campaignId: before.campaignId)) ?? []
        let report = WikiCrossModuleBridgeService.syncEncounterCombatantsToNPCs(
            encounter: before,
            existingNPCs: existingNPCs
        )
        guard !report.createdNPCs.isEmpty || !report.updatedNPCs.isEmpty else {
            container.router.showToast("所有非玩家参战单位均已同步至 Wiki", tone: .arcaneBrass)
            return
        }
        let updatedIds = Set(report.updatedNPCs.map(\.id))
        let previousUpdated = existingNPCs.filter { updatedIds.contains($0.id) }
        let cmd = SyncEncounterNPCsCommand(
            previousEncounter: before,
            previousUpdatedNPCs: previousUpdated,
            syncReport: report,
            encounterRepository: container.encounterRepository,
            npcRepository: container.npcRepository,
            eventBus: container.eventBus
        )
        do {
            try container.commandHistory.perform(cmd)
            container.router.showToast(report.summaryText, tone: .emeraldSuccess)
        } catch {
            container.router.showToast("同步参战 NPC 失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    /// 【业务意图】：从战斗单位行直达对应的 Wiki NPC 深度档案。
    public func openLinkedNPC(id: UUID) {
        guard let encounter else { return }
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        container.router.pushWikiEntry(campaignId: encounter.campaignId, kind: .npc, entityId: id)
    }

    public func syncPartyCharactersAfterCombat() {
        guard let encounter else { return }
        var prevList: [Character] = []
        var nextList: [Character] = []

        for unit in encounter.combatants {
            guard let charId = unit.linkedCharacterId,
                  var char = try? container.characterRepository.fetchCharacter(id: charId) else {
                continue
            }
            prevList.append(char)
            char.currentHP = max(0, min(char.maxHP, unit.currentHP))
            char.temporaryHP = max(0, unit.temporaryHP)
            char.vitality.deathSaveSuccesses = unit.deathSaveSuccesses
            char.vitality.deathSaveFailures = unit.deathSaveFailures
            if !unit.isConcentrating {
                char.spellbook.activeConcentrationSpellId = nil
            }
            char.updatedAt = Date()
            nextList.append(char)
        }

        guard !nextList.isEmpty else { return }
        let cmd = SyncEncounterToCharactersCommand(
            previousCharacters: prevList,
            updatedCharacters: nextList,
            characterRepository: container.characterRepository,
            eventBus: container.eventBus
        )
        try? container.commandHistory.perform(cmd)
    }

    // MARK: - 生物动作直投 & AOE 群体伤疗批量结算

    /// 【业务意图】：直接从参战生物的原创动作条一键投掷命中或伤害骰，持久化 `DiceRoll`、写入战局编年，并按需消耗传奇动作点（可撤销）。
    public func executeCreatureActionRoll(
        actor: CombatantEntry,
        action: CreatureAction,
        isAttackRoll: Bool
    ) -> DiceEvaluationReport? {
        guard let before = encounter,
              let idx = before.combatants.firstIndex(where: { $0.id == actor.id }) else { return nil }
        let expr = isAttackRoll ? (action.attackExpression ?? "1d20") : (action.damageExpression ?? "1d6")
        let evaluator = StandardDiceExpressionEvaluator()
        guard let report = try? evaluator.evaluate(expr) else { return nil }

        let rollTitle = "\(actor.displayName) · \(action.name)（\(isAttackRoll ? "命中" : "伤害")）"
        let rollRecord = report.toDiceRoll(
            campaignId: before.campaignId,
            sessionId: before.sessionId,
            encounterId: before.id,
            rollerName: actor.displayName,
            label: rollTitle,
            sceneTag: isAttackRoll ? "怪物命中" : "怪物伤害",
            isPrivateToGM: actor.isHiddenFromPlayers,
            dieMaterial: .forgedIron
        )

        do {
            try container.commandHistory.perform(
                RollDiceCommand(
                    diceRoll: rollRecord,
                    repository: container.diceRollRepository,
                    eventBus: container.eventBus
                )
            )

            var after = before
            var legendaryNote = ""
            if action.isLegendaryAction && after.combatants[idx].legendaryActionsCurrent >= action.legendaryCost {
                after.combatants[idx].legendaryActionsCurrent -= action.legendaryCost
                legendaryNote = "（消耗传奇动作 ×\(action.legendaryCost)）"
            }

            let dtypeNote = (!isAttackRoll && action.damageType != nil) ? " \(action.damageType!.displayName)" : ""
            let msg = "「\(actor.displayName)」施展【\(action.name)\(legendaryNote)】\(isAttackRoll ? "命中检定" : "造成伤害")：\(expr) → \(report.totalResult)\(dtypeNote)\(report.isCriticalSuccess ? " [大成功!]" : "")"
            after.combatLog.append(
                CombatChronicleEntry(
                    round: after.currentRound,
                    actorName: actor.displayName,
                    kind: action.isLegendaryAction ? .legendary : .diceRoll,
                    message: msg,
                    linkedDiceRollId: rollRecord.id,
                    isSecretToGM: actor.isHiddenFromPlayers
                )
            )
            after.updatedAt = Date()

            try container.commandHistory.perform(
                MutateCombatEncounterCommand(
                    actionTitle: "\(actor.displayName) \(action.name) = \(report.totalResult)",
                    categoryLabel: "动作",
                    before: before,
                    after: after,
                    repository: container.encounterRepository,
                    eventBus: container.eventBus
                )
            )
            container.router.showToast("\(rollTitle) = \(report.totalResult)\(dtypeNote)", tone: report.isCriticalSuccess ? .emeraldSuccess : .arcaneBrass)
            return report
        } catch {
            container.router.showToast("执行动作掷骰失败：\(error.localizedDescription)", tone: .crimsonAlert)
            return nil
        }
    }

    /// 【业务意图】：AOE 范围群体伤害批量结算（单条命令整批可撤销），支持为每个受影响单位单独标记是否豁免成功（折半）。
    public func applyBatchAOEDamage(
        targetIdsAndSavePassed: [(id: UUID, savedForHalf: Bool)],
        rawAmount: Int,
        damageType: CombatDamageType,
        sourceName: String,
        ignoreResistance: Bool = false
    ) -> [DamageResolutionReport] {
        guard let before = encounter, !targetIdsAndSavePassed.isEmpty else { return [] }
        var after = before
        var reports: [DamageResolutionReport] = []
        var totalFinalDamage = 0

        for item in targetIdsAndSavePassed {
            guard let idx = after.combatants.firstIndex(where: { $0.id == item.id }) else { continue }
            let adjustedRaw = item.savedForHalf ? (rawAmount / 2) : rawAmount
            let req = CombatDamageRequest(
                rawAmount: adjustedRaw,
                damageType: damageType,
                sourceName: item.savedForHalf ? "\(sourceName)[豁免减半]" : sourceName,
                isCriticalHit: false,
                ignoreResistance: ignoreResistance
            )
            let rep = CombatDamageResolutionEngine.resolveDamage(req, against: after.combatants[idx])
            after.combatants[idx] = rep.updatedCombatant
            reports.append(rep)
            totalFinalDamage += rep.finalDamage
            after.combatLog.append(
                CombatChronicleEntry(
                    round: after.currentRound,
                    actorName: sourceName,
                    targetName: rep.updatedCombatant.displayName,
                    kind: .damage,
                    message: rep.chronicleMessage,
                    isSecretToGM: rep.updatedCombatant.isHiddenFromPlayers
                )
            )
        }
        guard !reports.isEmpty else { return [] }
        after.updatedAt = Date()

        let cmd = MutateCombatEncounterCommand(
            actionTitle: "范围\(damageType.displayName)波及 \(reports.count) 单位",
            categoryLabel: "群伤",
            before: before,
            after: after,
            repository: container.encounterRepository,
            eventBus: container.eventBus,
            domainEventOnExecute: .combatDamageApplied(
                encounterId: before.id,
                targetName: "\(reports.count) 个目标",
                finalDamage: totalFinalDamage,
                damageType: damageType,
                wasCritical: false
            )
        )
        try? container.commandHistory.perform(cmd)
        return reports
    }

    /// 【业务意图】：AOE 群体治疗批量结算（如群疗祷言），单条 Command 整批可撤销。
    public func applyBatchAOEHealing(
        targetIds: [UUID],
        amount: Int,
        sourceName: String
    ) {
        guard let before = encounter, !targetIds.isEmpty else { return }
        var after = before
        var count = 0
        for tid in targetIds {
            guard let idx = after.combatants.firstIndex(where: { $0.id == tid }) else { continue }
            let rep = CombatDamageResolutionEngine.resolveHealing(amount: amount, sourceName: sourceName, on: after.combatants[idx])
            after.combatants[idx] = rep.updatedCombatant
            count += 1
            after.combatLog.append(
                CombatChronicleEntry(
                    round: after.currentRound,
                    actorName: sourceName,
                    targetName: rep.updatedCombatant.displayName,
                    kind: .healing,
                    message: rep.chronicleMessage
                )
            )
        }
        guard count > 0 else { return }
        after.updatedAt = Date()
        let cmd = MutateCombatEncounterCommand(
            actionTitle: "群体治疗 \(count) 单位 (+\(amount))",
            categoryLabel: "群疗",
            before: before,
            after: after,
            repository: container.encounterRepository,
            eventBus: container.eventBus,
            domainEventOnExecute: .combatHealingApplied(
                encounterId: before.id,
                targetName: "\(count) 个目标",
                healingAmount: amount
            )
        )
        try? container.commandHistory.perform(cmd)
    }

    /// 【业务意图】：患者或敌人在「玩家共享视图」下的脱敏伤势描述，严禁向玩家泄露敌方精确 HP 数字。
    public static func narrativeHealthTier(for combatant: CombatantEntry) -> (label: String, hex: String) {
        if combatant.currentHP == 0 {
            return ("已击溃 / 昏迷", "#7D88A3")
        }
        let ratio = Double(combatant.currentHP) / Double(max(1, combatant.maxHP))
        if ratio >= 0.90 {
            return ("完好无损", "#56B497")
        } else if ratio >= 0.55 {
            return ("轻伤交锋", "#C89B54")
        } else if ratio >= 0.25 {
            return ("重创流血", "#DF7435")
        } else {
            return ("摇摇欲坠", "#D95F4D")
        }
    }
}

private extension CombatTurnAndConditionEngine {
    static func recordDeathSaveOutcomeOrRoll(naturalD20: Int, on target: CombatantEntry) -> DeathSaveRollResult {
        rollDeathSave(naturalD20: naturalD20, on: target)
    }
}
