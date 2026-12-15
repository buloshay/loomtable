//
//  CharacterWorkbenchCommands.swift
//  LoomTable
//
//  【职责说明】：实现角色构建工作台升级、短休/长休、施法、装备变更、生命状态微调与战役归属批量分配的全套可撤销命令。
//  【设计模式】：具体命令模式 (Concrete Command) + 备忘录快照 (Memento)。
//  【设计原则】：遵循单一职责原则 (SRP)、开闭原则 (OCP) 与依赖倒置原则 (DIP)。
//

import Foundation

// MARK: - 1. 角色升级命令

/// 【职责说明】：执行角色等级提升（含 HP 增量、新特性、法术位、专长/属性提升与历史记录）并支持完整撤销。
/// 【设计模式】：具体命令 (Concrete Command) + 快照备忘录。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class LevelUpCharacterCommand: IUndoableCommand {
    private let previousCharacter: Character
    private let leveledUpCharacter: Character
    private let repository: any ICharacterRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String = "角色晋阶"

    public init(
        previous: Character,
        leveledUp: Character,
        repository: any ICharacterRepository,
        eventBus: any IDomainEventBus
    ) {
        self.previousCharacter = previous
        self.leveledUpCharacter = leveledUp
        self.repository = repository
        self.eventBus = eventBus
        self.actionTitle = "「\(leveledUp.name)」晋升至 \(leveledUp.levelOrTier) 级"
    }

    public func execute() throws {
        try DomainValidator.validate(leveledUpCharacter)
        try repository.saveCharacter(leveledUpCharacter)
        eventBus.publish(.characterLeveledUp(
            characterId: leveledUpCharacter.id,
            name: leveledUpCharacter.name,
            fromLevel: previousCharacter.levelOrTier,
            toLevel: leveledUpCharacter.levelOrTier
        ))
    }

    public func undo() throws {
        try repository.saveCharacter(previousCharacter)
        eventBus.publish(.characterUpdated(
            characterId: previousCharacter.id,
            name: previousCharacter.name
        ))
    }
}

// MARK: - 2. 短休 / 长休命令

/// 【职责说明】：执行角色短休（生命骰回复 + 短休资源）或长休（全量状态与法术位恢复），支持一键撤销并同步记录可选 `DiceRoll`。
/// 【设计模式】：具体命令 (Concrete Command) + 备忘录。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class CharacterRestCommand: IUndoableCommand {
    private let previousCharacter: Character
    private let restedCharacter: Character
    private let isLongRest: Bool
    private let generatedDiceRoll: DiceRoll?
    private let repository: any ICharacterRepository
    private let diceRollRepository: (any IDiceRollRepository)?
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String

    public init(
        previous: Character,
        rested: Character,
        isLongRest: Bool,
        generatedDiceRoll: DiceRoll? = nil,
        repository: any ICharacterRepository,
        diceRollRepository: (any IDiceRollRepository)? = nil,
        eventBus: any IDomainEventBus
    ) {
        self.previousCharacter = previous
        self.restedCharacter = rested
        self.isLongRest = isLongRest
        self.generatedDiceRoll = generatedDiceRoll
        self.repository = repository
        self.diceRollRepository = diceRollRepository
        self.eventBus = eventBus
        self.categoryLabel = isLongRest ? "长休恢复" : "短休整备"
        let deltaHP = rested.currentHP - previous.currentHP
        if isLongRest {
            self.actionTitle = "「\(rested.name)」完成长休并恢复全额状态"
        } else if deltaHP > 0 {
            self.actionTitle = "「\(rested.name)」短休恢复 +\(deltaHP) HP"
        } else {
            self.actionTitle = "「\(rested.name)」完成短休整备"
        }
    }

    public func execute() throws {
        try DomainValidator.validate(restedCharacter)
        try repository.saveCharacter(restedCharacter)
        if let generatedDiceRoll, let diceRollRepository {
            try diceRollRepository.saveDiceRoll(generatedDiceRoll)
        }
        eventBus.publish(.characterRested(
            characterId: restedCharacter.id,
            name: restedCharacter.name,
            isLongRest: isLongRest
        ))
    }

    public func undo() throws {
        try repository.saveCharacter(previousCharacter)
        if let generatedDiceRoll, let diceRollRepository {
            try diceRollRepository.deleteDiceRoll(id: generatedDiceRoll.id)
        }
        eventBus.publish(.characterUpdated(
            characterId: previousCharacter.id,
            name: previousCharacter.name
        ))
    }
}

// MARK: - 3. 法术施放命令

/// 【职责说明】：执行法术施放（消耗对应环阶法术位、更新专注态、可选保存施法骰录），支持完整撤销。
/// 【设计模式】：具体命令 (Concrete Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class CastSpellCommand: IUndoableCommand {
    private let previousCharacter: Character
    private let updatedCharacter: Character
    private let spellName: String
    private let castCircle: Int
    private let generatedDiceRoll: DiceRoll?
    private let repository: any ICharacterRepository
    private let diceRollRepository: (any IDiceRollRepository)?
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String = "法术施放"

    public init(
        previous: Character,
        updated: Character,
        spellName: String,
        castCircle: Int,
        generatedDiceRoll: DiceRoll? = nil,
        repository: any ICharacterRepository,
        diceRollRepository: (any IDiceRollRepository)? = nil,
        eventBus: any IDomainEventBus
    ) {
        self.previousCharacter = previous
        self.updatedCharacter = updated
        self.spellName = spellName
        self.castCircle = castCircle
        self.generatedDiceRoll = generatedDiceRoll
        self.repository = repository
        self.diceRollRepository = diceRollRepository
        self.eventBus = eventBus
        if castCircle == 0 {
            self.actionTitle = "「\(updated.name)」施放戏法《\(spellName)》"
        } else {
            self.actionTitle = "「\(updated.name)」消耗 \(castCircle) 环位施放《\(spellName)》"
        }
    }

    public func execute() throws {
        try DomainValidator.validate(updatedCharacter)
        try repository.saveCharacter(updatedCharacter)
        if let generatedDiceRoll, let diceRollRepository {
            try diceRollRepository.saveDiceRoll(generatedDiceRoll)
        }
        eventBus.publish(.characterSpellCast(
            characterId: updatedCharacter.id,
            name: updatedCharacter.name,
            spellName: spellName,
            circle: castCircle
        ))
    }

    public func undo() throws {
        try repository.saveCharacter(previousCharacter)
        if let generatedDiceRoll, let diceRollRepository {
            try diceRollRepository.deleteDiceRoll(id: generatedDiceRoll.id)
        }
        eventBus.publish(.characterUpdated(
            characterId: previousCharacter.id,
            name: previousCharacter.name
        ))
    }
}

// MARK: - 4. 装备穿戴与行囊变更命令

/// 【职责说明】：执行角色行囊装备增删或穿戴状态切换（同步重算护甲等级与摘要），支持撤销。
/// 【设计模式】：具体命令 (Concrete Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class ModifyCharacterEquipmentCommand: IUndoableCommand {
    private let previousCharacter: Character
    private let updatedCharacter: Character
    private let repository: any ICharacterRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String = "行囊装备"

    public init(
        previous: Character,
        updated: Character,
        actionDescription: String,
        repository: any ICharacterRepository,
        eventBus: any IDomainEventBus
    ) {
        self.previousCharacter = previous
        self.updatedCharacter = updated
        self.repository = repository
        self.eventBus = eventBus
        self.actionTitle = actionDescription
    }

    public func execute() throws {
        try DomainValidator.validate(updatedCharacter)
        try repository.saveCharacter(updatedCharacter)
        eventBus.publish(.characterUpdated(
            characterId: updatedCharacter.id,
            name: updatedCharacter.name
        ))
    }

    public func undo() throws {
        try repository.saveCharacter(previousCharacter)
        eventBus.publish(.characterUpdated(
            characterId: previousCharacter.id,
            name: previousCharacter.name
        ))
    }
}

// MARK: - 5. 角色战役归属指派 / 批量导入命令

/// 【职责说明】：将单个或多名玩家角色关联至指定战役（或移出至通用常备库），支持全量回滚。
/// 【设计模式】：具体命令 (Concrete Command) + 批量快照。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class AssignCharacterCampaignCommand: IUndoableCommand {
    private let snapshots: [(previous: Character, updated: Character)]
    private let targetCampaignId: UUID?
    private let repository: any ICharacterRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String = "战役编组"

    public init(
        characters: [Character],
        targetCampaignId: UUID?,
        campaignTitle: String?,
        repository: any ICharacterRepository,
        eventBus: any IDomainEventBus
    ) {
        let now = Date()
        self.snapshots = characters.map { char in
            var copy = char
            copy.campaignId = targetCampaignId
            copy.updatedAt = now
            return (char, copy)
        }
        self.targetCampaignId = targetCampaignId
        self.repository = repository
        self.eventBus = eventBus

        if let campaignTitle, targetCampaignId != nil {
            if characters.count == 1, let first = characters.first {
                self.actionTitle = "已将「\(first.name)」编入《\(campaignTitle)》"
            } else {
                self.actionTitle = "已导入 \(characters.count) 名角色至《\(campaignTitle)》"
            }
        } else if characters.count == 1, let first = characters.first {
            self.actionTitle = "已将「\(first.name)」移回通用角色库"
        } else {
            self.actionTitle = "已调整 \(characters.count) 名角色的战役归属"
        }
    }

    public func execute() throws {
        for pair in snapshots {
            try DomainValidator.validate(pair.updated)
            try repository.saveCharacter(pair.updated)
            eventBus.publish(.characterCampaignAssignmentChanged(
                characterId: pair.updated.id,
                name: pair.updated.name,
                campaignId: targetCampaignId
            ))
        }
    }

    public func undo() throws {
        for pair in snapshots {
            try repository.saveCharacter(pair.previous)
            eventBus.publish(.characterCampaignAssignmentChanged(
                characterId: pair.previous.id,
                name: pair.previous.name,
                campaignId: pair.previous.campaignId
            ))
        }
    }
}

// MARK: - 6. 生命状态与资源槽微调命令

/// 【职责说明】：统一处理临时 HP、死亡豁免计数、力竭阶数、生命骰及职业专属资源池的实时微调与撤销。
/// 【设计模式】：具体命令 (Concrete Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class AdjustCharacterVitalityCommand: IUndoableCommand {
    private let previousCharacter: Character
    private let updatedCharacter: Character
    private let repository: any ICharacterRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String = "状态调控"

    public init(
        previous: Character,
        updated: Character,
        summaryTitle: String,
        repository: any ICharacterRepository,
        eventBus: any IDomainEventBus
    ) {
        self.previousCharacter = previous
        self.updatedCharacter = updated
        self.repository = repository
        self.eventBus = eventBus
        self.actionTitle = summaryTitle
    }

    public func execute() throws {
        try DomainValidator.validate(updatedCharacter)
        try repository.saveCharacter(updatedCharacter)
        eventBus.publish(.characterHealthChanged(
            characterId: updatedCharacter.id,
            name: updatedCharacter.name,
            previousHP: previousCharacter.currentHP,
            newHP: updatedCharacter.currentHP,
            maxHP: updatedCharacter.maxHP
        ))
    }

    public func undo() throws {
        try repository.saveCharacter(previousCharacter)
        eventBus.publish(.characterHealthChanged(
            characterId: previousCharacter.id,
            name: previousCharacter.name,
            previousHP: updatedCharacter.currentHP,
            newHP: previousCharacter.currentHP,
            maxHP: previousCharacter.maxHP
        ))
    }
}
