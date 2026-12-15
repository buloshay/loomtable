//
//  DiceAndCombatCommands.swift
//  LoomTable
//
//  【职责说明】：实现第 3 步全套可撤销命令（掷骰落库、骰录删除、预设保存/删除、战斗遭遇创建/删除、战斗状态备忘录全量突变、战报导出团务与 PC 战后状态回写）。
//  【设计模式】：命令模式 (Command) + 备忘录模式 (Memento) + 观察者事件发布。
//  【设计原则】：遵循单一职责原则 (SRP)、开闭原则 (OCP) 与依赖倒置原则 (DIP)。
//

import Foundation

// MARK: - 骰子命令族

/// 【职责说明】：执行并持久化一次掷骰记录的可撤销命令。
/// 【设计模式】：命令模式 (Command)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)。
@MainActor
public final class RollDiceCommand: IUndoableCommand {
    public let actionTitle: String
    public let categoryLabel: String = "掷骰"

    private let diceRoll: DiceRoll
    private let repository: any IDiceRollRepository
    private let eventBus: any IDomainEventBus

    public init(
        diceRoll: DiceRoll,
        repository: any IDiceRollRepository,
        eventBus: any IDomainEventBus
    ) {
        self.diceRoll = diceRoll
        self.repository = repository
        self.eventBus = eventBus
        let titlePrefix = diceRoll.label.isEmpty ? diceRoll.expression : diceRoll.label
        self.actionTitle = "掷骰「\(titlePrefix)」= \(diceRoll.totalResult)"
    }

    public func execute() throws {
        try repository.saveDiceRoll(diceRoll)
        eventBus.publish(
            .diceRolled(
                rollId: diceRoll.id,
                expression: diceRoll.expression,
                total: diceRoll.totalResult,
                isCriticalSuccess: diceRoll.isCriticalSuccess,
                isCriticalFailure: diceRoll.isCriticalFailure
            )
        )
    }

    public func undo() throws {
        try repository.deleteDiceRoll(id: diceRoll.id)
    }
}

/// 【职责说明】：删除单条掷骰历史并支持撤销恢复的命令。
/// 【设计模式】：命令模式 (Command) + 备忘录。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class DeleteDiceRollCommand: IUndoableCommand {
    public let actionTitle: String
    public let categoryLabel: String = "骰录"

    private let snapshot: DiceRoll
    private let repository: any IDiceRollRepository

    public init(roll: DiceRoll, repository: any IDiceRollRepository) {
        self.snapshot = roll
        self.repository = repository
        self.actionTitle = "移除骰录「\(roll.expression) = \(roll.totalResult)」"
    }

    public func execute() throws {
        try repository.deleteDiceRoll(id: snapshot.id)
    }

    public func undo() throws {
        try repository.saveDiceRoll(snapshot)
    }
}

/// 【职责说明】：创建、编辑或收藏掷骰预设模板的可撤销命令。
/// 【设计模式】：命令模式 (Command) + 备忘录。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class SaveDicePresetCommand: IUndoableCommand {
    public let actionTitle: String
    public let categoryLabel: String = "预设"

    private let newPreset: DicePreset
    private var previousSnapshot: DicePreset?
    private let repository: any IDicePresetRepository
    private let eventBus: any IDomainEventBus

    public init(
        preset: DicePreset,
        previousSnapshot: DicePreset? = nil,
        repository: any IDicePresetRepository,
        eventBus: any IDomainEventBus
    ) {
        self.newPreset = preset
        self.previousSnapshot = previousSnapshot
        self.repository = repository
        self.eventBus = eventBus
        self.actionTitle = previousSnapshot == nil ? "新建预设「\(preset.title)」" : "更新预设「\(preset.title)」"
    }

    public func execute() throws {
        if previousSnapshot == nil {
            previousSnapshot = try repository.fetchAllPresets().first { $0.id == newPreset.id }
        }
        try repository.savePreset(newPreset)
        eventBus.publish(.dicePresetChanged(presetId: newPreset.id, title: newPreset.title))
    }

    public func undo() throws {
        if let prev = previousSnapshot {
            try repository.savePreset(prev)
        } else {
            try repository.deletePreset(id: newPreset.id)
        }
        eventBus.publish(.dicePresetChanged(presetId: newPreset.id, title: newPreset.title))
    }
}

/// 【职责说明】：删除自定义掷骰预设的可撤销命令。
/// 【设计模式】：命令模式 (Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class DeleteDicePresetCommand: IUndoableCommand {
    public let actionTitle: String
    public let categoryLabel: String = "预设"

    private let snapshot: DicePreset
    private let repository: any IDicePresetRepository
    private let eventBus: any IDomainEventBus

    public init(
        preset: DicePreset,
        repository: any IDicePresetRepository,
        eventBus: any IDomainEventBus
    ) {
        self.snapshot = preset
        self.repository = repository
        self.eventBus = eventBus
        self.actionTitle = "删除预设「\(preset.title)」"
    }

    public func execute() throws {
        try repository.deletePreset(id: snapshot.id)
        eventBus.publish(.dicePresetChanged(presetId: snapshot.id, title: snapshot.title))
    }

    public func undo() throws {
        try repository.savePreset(snapshot)
        eventBus.publish(.dicePresetChanged(presetId: snapshot.id, title: snapshot.title))
    }
}

// MARK: - 战斗追踪命令族

/// 【职责说明】：创建全新战斗遭遇的可撤销命令。
/// 【设计模式】：命令模式 (Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class CreateCombatEncounterCommand: IUndoableCommand {
    public let actionTitle: String
    public let categoryLabel: String = "遭遇"

    private let encounter: CombatEncounter
    private let repository: any ICombatEncounterRepository
    private let eventBus: any IDomainEventBus

    public init(
        encounter: CombatEncounter,
        repository: any ICombatEncounterRepository,
        eventBus: any IDomainEventBus
    ) {
        self.encounter = encounter
        self.repository = repository
        self.eventBus = eventBus
        self.actionTitle = "创建遭遇「\(encounter.title)」"
    }

    public func execute() throws {
        guard !encounter.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw DomainValidationError(field: "title", message: "遭遇名称不能为空")
        }
        try repository.saveEncounter(encounter)
        eventBus.publish(.encounterCreated(encounterId: encounter.id, campaignId: encounter.campaignId, title: encounter.title))
    }

    public func undo() throws {
        try repository.deleteEncounter(id: encounter.id)
        eventBus.publish(.encounterDeleted(encounterId: encounter.id, campaignId: encounter.campaignId, title: encounter.title))
    }
}

/// 【职责说明】：删除战斗遭遇的可撤销命令。
/// 【设计模式】：命令模式 (Command) + 备忘录。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class DeleteCombatEncounterCommand: IUndoableCommand {
    public let actionTitle: String
    public let categoryLabel: String = "遭遇"

    private let snapshot: CombatEncounter
    private let repository: any ICombatEncounterRepository
    private let eventBus: any IDomainEventBus

    public init(
        encounter: CombatEncounter,
        repository: any ICombatEncounterRepository,
        eventBus: any IDomainEventBus
    ) {
        self.snapshot = encounter
        self.repository = repository
        self.eventBus = eventBus
        self.actionTitle = "删除遭遇「\(encounter.title)」"
    }

    public func execute() throws {
        try repository.deleteEncounter(id: snapshot.id)
        eventBus.publish(.encounterDeleted(encounterId: snapshot.id, campaignId: snapshot.campaignId, title: snapshot.title))
    }

    public func undo() throws {
        try repository.saveEncounter(snapshot)
        eventBus.publish(.encounterCreated(encounterId: snapshot.id, campaignId: snapshot.campaignId, title: snapshot.title))
    }
}

/// 【职责说明】：使用完整遭遇备忘录快照承载战斗内任意一步操作（状态机跃迁、先攻投掷、拖拽改序、伤疗结算、条件增删、死亡豁免与回合推进），保证 100% 精确可撤销。
/// 【设计模式】：命令模式 (Command) + 备忘录模式 (Memento)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)。
@MainActor
public final class MutateCombatEncounterCommand: IUndoableCommand {
    public let actionTitle: String
    public let categoryLabel: String

    private let beforeSnapshot: CombatEncounter
    private let afterSnapshot: CombatEncounter
    private let repository: any ICombatEncounterRepository
    private let eventBus: any IDomainEventBus
    private let domainEventOnExecute: DomainEvent?

    public init(
        actionTitle: String,
        categoryLabel: String = "战局",
        before: CombatEncounter,
        after: CombatEncounter,
        repository: any ICombatEncounterRepository,
        eventBus: any IDomainEventBus,
        domainEventOnExecute: DomainEvent? = nil
    ) {
        self.actionTitle = actionTitle
        self.categoryLabel = categoryLabel
        self.beforeSnapshot = before
        self.afterSnapshot = after
        self.repository = repository
        self.eventBus = eventBus
        self.domainEventOnExecute = domainEventOnExecute
    }

    public func execute() throws {
        try repository.saveEncounter(afterSnapshot)
        if let domainEventOnExecute {
            eventBus.publish(domainEventOnExecute)
        } else {
            eventBus.publish(.encounterUpdated(encounterId: afterSnapshot.id, campaignId: afterSnapshot.campaignId, title: afterSnapshot.title))
        }
    }

    public func undo() throws {
        try repository.saveEncounter(beforeSnapshot)
        eventBus.publish(.encounterUpdated(encounterId: beforeSnapshot.id, campaignId: beforeSnapshot.campaignId, title: beforeSnapshot.title))
    }
}

/// 【职责说明】：将战斗回顾自动写入新建或既有团务日志（SessionLog），并把回写引用同步至遭遇档案，全过程可撤销。
/// 【设计模式】：命令模式 (Command) + 备忘录。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class ExportCombatRecapToSessionCommand: IUndoableCommand {
    public let actionTitle: String
    public let categoryLabel: String = "战报"

    private let beforeEncounter: CombatEncounter
    private let afterEncounter: CombatEncounter
    private let previousSessionSnapshot: SessionLog?
    private let targetSession: SessionLog
    private let isCreatingNewSession: Bool
    private let encounterRepository: any ICombatEncounterRepository
    private let sessionRepository: any ISessionLogRepository
    private let eventBus: any IDomainEventBus

    public init(
        encounter: CombatEncounter,
        targetSession: SessionLog,
        previousSessionSnapshot: SessionLog?,
        isCreatingNewSession: Bool,
        encounterRepository: any ICombatEncounterRepository,
        sessionRepository: any ISessionLogRepository,
        eventBus: any IDomainEventBus
    ) {
        self.beforeEncounter = encounter
        var updated = encounter
        updated.syncedSessionId = targetSession.id
        updated.sessionId = targetSession.id
        updated.updatedAt = Date()
        self.afterEncounter = updated
        self.targetSession = targetSession
        self.previousSessionSnapshot = previousSessionSnapshot
        self.isCreatingNewSession = isCreatingNewSession
        self.encounterRepository = encounterRepository
        self.sessionRepository = sessionRepository
        self.eventBus = eventBus
        self.actionTitle = "导出战报至《\(targetSession.title)》"
    }

    public func execute() throws {
        try sessionRepository.saveSession(targetSession)
        try encounterRepository.saveEncounter(afterEncounter)
        if isCreatingNewSession {
            eventBus.publish(.sessionCreated(sessionId: targetSession.id, campaignId: targetSession.campaignId, title: targetSession.title))
        } else {
            eventBus.publish(.sessionUpdated(sessionId: targetSession.id, campaignId: targetSession.campaignId, title: targetSession.title))
        }
        eventBus.publish(.combatChronicleExported(encounterId: afterEncounter.id, sessionId: targetSession.id))
    }

    public func undo() throws {
        if isCreatingNewSession {
            try sessionRepository.deleteSession(id: targetSession.id)
            eventBus.publish(.sessionDeleted(sessionId: targetSession.id, campaignId: targetSession.campaignId, title: targetSession.title))
        } else if let prev = previousSessionSnapshot {
            try sessionRepository.saveSession(prev)
            eventBus.publish(.sessionUpdated(sessionId: prev.id, campaignId: prev.campaignId, title: prev.title))
        }
        try encounterRepository.saveEncounter(beforeEncounter)
        eventBus.publish(.encounterUpdated(encounterId: beforeEncounter.id, campaignId: beforeEncounter.campaignId, title: beforeEncounter.title))
    }
}

/// 【职责说明】：将战斗结束时各 PC 参战者的当前 HP、临时护盾与专注/死亡豁免状态反向回写至角色阁持久化角色卡，支持一键撤销。
/// 【设计模式】：命令模式 (Command) + 批量备忘录。
/// 【设计原则】：遵循单一职责原则 (SRP) 与数据单一真相源契约。
@MainActor
public final class SyncEncounterToCharactersCommand: IUndoableCommand {
    public let actionTitle: String
    public let categoryLabel: String = "同步"

    private let previousCharacters: [Character]
    private let updatedCharacters: [Character]
    private let characterRepository: any ICharacterRepository
    private let eventBus: any IDomainEventBus

    public init(
        previousCharacters: [Character],
        updatedCharacters: [Character],
        characterRepository: any ICharacterRepository,
        eventBus: any IDomainEventBus
    ) {
        self.previousCharacters = previousCharacters
        self.updatedCharacters = updatedCharacters
        self.characterRepository = characterRepository
        self.eventBus = eventBus
        self.actionTitle = "同步 \(updatedCharacters.count) 名角色战后生命与专注"
    }

    public func execute() throws {
        for char in updatedCharacters {
            try characterRepository.saveCharacter(char)
            eventBus.publish(.characterUpdated(characterId: char.id, name: char.name))
        }
    }

    public func undo() throws {
        for char in previousCharacters {
            try characterRepository.saveCharacter(char)
            eventBus.publish(.characterUpdated(characterId: char.id, name: char.name))
        }
    }
}
