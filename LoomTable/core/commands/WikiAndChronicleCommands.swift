//
//  WikiAndChronicleCommands.swift
//  LoomTable
//
//  【职责说明】：实现 Step 4 设定集 Wiki 五类实体、任务状态机、物品流转、派系声望、编年史时间线、自定义历法、团务议程插入与遭遇同步的全套可撤销命令。
//  【设计模式】：命令模式 (Command Pattern) + 备忘录快照 (Memento)。
//  【设计原则】：遵循单一职责原则 (SRP)、开闭原则 (OCP) 与依赖倒置原则 (DIP)。
//

import Foundation

// MARK: - 1. NPC 命令族

/// 【职责说明】：创建或更新 NPC 的可撤销命令（携带修改前快照）。
/// 【设计模式】：具体命令 (Concrete Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class SaveNPCCommand: IUndoableCommand {
    private let previous: NPC?
    private let updated: NPC
    private let repository: any INPCRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String

    public init(
        previous: NPC?,
        updated: NPC,
        repository: any INPCRepository,
        eventBus: any IDomainEventBus,
        customTitle: String? = nil
    ) {
        self.previous = previous
        self.updated = updated
        self.repository = repository
        self.eventBus = eventBus
        self.categoryLabel = previous == nil ? "NPC 建档" : "NPC 修订"
        self.actionTitle = customTitle ?? (previous == nil ? "已建档 NPC「\(updated.name)」" : "已更新 NPC「\(updated.name)」")
    }

    public func execute() throws {
        try DomainValidator.validate(updated)
        try repository.saveNPC(updated)
        eventBus.publish(.wikiEntrySaved(campaignId: updated.campaignId, kind: .npc, entityId: updated.id, title: updated.name))
    }

    public func undo() throws {
        if let previous {
            try repository.saveNPC(previous)
            eventBus.publish(.wikiEntrySaved(campaignId: previous.campaignId, kind: .npc, entityId: previous.id, title: previous.name))
        } else {
            try repository.deleteNPC(id: updated.id)
            eventBus.publish(.wikiEntryDeleted(campaignId: updated.campaignId, kind: .npc, entityId: updated.id, title: updated.name))
        }
    }
}

/// 【职责说明】：删除 NPC 的可撤销命令。
/// 【设计模式】：具体命令 (Concrete Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class DeleteNPCCommand: IUndoableCommand {
    private let npc: NPC
    private let repository: any INPCRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String = "NPC 移除"

    public init(npc: NPC, repository: any INPCRepository, eventBus: any IDomainEventBus) {
        self.npc = npc
        self.repository = repository
        self.eventBus = eventBus
        self.actionTitle = "已移除 NPC「\(npc.name)」"
    }

    public func execute() throws {
        try repository.deleteNPC(id: npc.id)
        eventBus.publish(.wikiEntryDeleted(campaignId: npc.campaignId, kind: .npc, entityId: npc.id, title: npc.name))
    }

    public func undo() throws {
        try repository.saveNPC(npc)
        eventBus.publish(.wikiEntrySaved(campaignId: npc.campaignId, kind: .npc, entityId: npc.id, title: npc.name))
    }
}

// MARK: - 2. 地点命令族

/// 【职责说明】：创建或更新世界地点的可撤销命令。
/// 【设计模式】：具体命令 (Concrete Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class SaveLocationCommand: IUndoableCommand {
    private let previous: Location?
    private let updated: Location
    private let repository: any ILocationRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String

    public init(
        previous: Location?,
        updated: Location,
        repository: any ILocationRepository,
        eventBus: any IDomainEventBus,
        customTitle: String? = nil
    ) {
        self.previous = previous
        self.updated = updated
        self.repository = repository
        self.eventBus = eventBus
        self.categoryLabel = previous == nil ? "地点立卷" : "地点修订"
        self.actionTitle = customTitle ?? (previous == nil ? "已记录地点「\(updated.name)」" : "已修订地点「\(updated.name)」")
    }

    public func execute() throws {
        try DomainValidator.validate(updated)
        try repository.saveLocation(updated)
        eventBus.publish(.wikiEntrySaved(campaignId: updated.campaignId, kind: .location, entityId: updated.id, title: updated.name))
    }

    public func undo() throws {
        if let previous {
            try repository.saveLocation(previous)
            eventBus.publish(.wikiEntrySaved(campaignId: previous.campaignId, kind: .location, entityId: previous.id, title: previous.name))
        } else {
            try repository.deleteLocation(id: updated.id)
            eventBus.publish(.wikiEntryDeleted(campaignId: updated.campaignId, kind: .location, entityId: updated.id, title: updated.name))
        }
    }
}

/// 【职责说明】：删除地点的可撤销命令。
/// 【设计模式】：具体命令 (Concrete Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class DeleteLocationCommand: IUndoableCommand {
    private let location: Location
    private let repository: any ILocationRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String = "地点移除"

    public init(location: Location, repository: any ILocationRepository, eventBus: any IDomainEventBus) {
        self.location = location
        self.repository = repository
        self.eventBus = eventBus
        self.actionTitle = "已移除地点「\(location.name)」"
    }

    public func execute() throws {
        try repository.deleteLocation(id: location.id)
        eventBus.publish(.wikiEntryDeleted(campaignId: location.campaignId, kind: .location, entityId: location.id, title: location.name))
    }

    public func undo() throws {
        try repository.saveLocation(location)
        eventBus.publish(.wikiEntrySaved(campaignId: location.campaignId, kind: .location, entityId: location.id, title: location.name))
    }
}

// MARK: - 3. 任务与状态机命令族

/// 【职责说明】：创建或更新任务线索的可撤销命令。
/// 【设计模式】：具体命令 (Concrete Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class SaveQuestCommand: IUndoableCommand {
    private let previous: Quest?
    private let updated: Quest
    private let repository: any IQuestRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String

    public init(
        previous: Quest?,
        updated: Quest,
        repository: any IQuestRepository,
        eventBus: any IDomainEventBus,
        customTitle: String? = nil
    ) {
        self.previous = previous
        self.updated = updated
        self.repository = repository
        self.eventBus = eventBus
        self.categoryLabel = previous == nil ? "任务立卷" : "任务修订"
        self.actionTitle = customTitle ?? (previous == nil ? "已新增任务《\(updated.title)》" : "已更新任务《\(updated.title)》")
    }

    public func execute() throws {
        try DomainValidator.validate(updated)
        try repository.saveQuest(updated)
        eventBus.publish(.wikiEntrySaved(campaignId: updated.campaignId, kind: .quest, entityId: updated.id, title: updated.title))
    }

    public func undo() throws {
        if let previous {
            try repository.saveQuest(previous)
            eventBus.publish(.wikiEntrySaved(campaignId: previous.campaignId, kind: .quest, entityId: previous.id, title: previous.title))
        } else {
            try repository.deleteQuest(id: updated.id)
            eventBus.publish(.wikiEntryDeleted(campaignId: updated.campaignId, kind: .quest, entityId: updated.id, title: updated.title))
        }
    }
}

/// 【职责说明】：执行任务状态机跃迁并自动留存审计记录的可撤销命令。
/// 【设计模式】：具体命令 + 状态模式协同。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class TransitionQuestStatusCommand: IUndoableCommand {
    private let previous: Quest
    private let targetStatus: QuestStatus
    private let reason: String
    private let sessionNumber: Int?
    private let repository: any IQuestRepository
    private let eventBus: any IDomainEventBus
    private var transitioned: Quest?

    public let actionTitle: String
    public let categoryLabel: String = "任务状态"

    public init(
        quest: Quest,
        to targetStatus: QuestStatus,
        reason: String = "",
        sessionNumber: Int? = nil,
        repository: any IQuestRepository,
        eventBus: any IDomainEventBus
    ) {
        self.previous = quest
        self.targetStatus = targetStatus
        self.reason = reason
        self.sessionNumber = sessionNumber
        self.repository = repository
        self.eventBus = eventBus
        self.actionTitle = "《\(quest.title)》→ \(targetStatus.displayName)"
    }

    public func execute() throws {
        let next = try QuestLifecycleStateFactory.transition(
            previous,
            to: targetStatus,
            reason: reason,
            sessionNumber: sessionNumber
        )
        self.transitioned = next
        try repository.saveQuest(next)
        eventBus.publish(.questStatusTransitioned(questId: next.id, title: next.title, from: previous.status, to: targetStatus))
    }

    public func undo() throws {
        try repository.saveQuest(previous)
        eventBus.publish(.wikiEntrySaved(campaignId: previous.campaignId, kind: .quest, entityId: previous.id, title: previous.title))
    }
}

/// 【职责说明】：删除任务的可撤销命令。
/// 【设计模式】：具体命令 (Concrete Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class DeleteQuestCommand: IUndoableCommand {
    private let quest: Quest
    private let repository: any IQuestRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String = "任务移除"

    public init(quest: Quest, repository: any IQuestRepository, eventBus: any IDomainEventBus) {
        self.quest = quest
        self.repository = repository
        self.eventBus = eventBus
        self.actionTitle = "已移除任务《\(quest.title)》"
    }

    public func execute() throws {
        try repository.deleteQuest(id: quest.id)
        eventBus.publish(.wikiEntryDeleted(campaignId: quest.campaignId, kind: .quest, entityId: quest.id, title: quest.title))
    }

    public func undo() throws {
        try repository.saveQuest(quest)
        eventBus.publish(.wikiEntrySaved(campaignId: quest.campaignId, kind: .quest, entityId: quest.id, title: quest.title))
    }
}

// MARK: - 4. 物品与流转交接命令族

/// 【职责说明】：创建或更新物品台账的可撤销命令。
/// 【设计模式】：具体命令 (Concrete Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class SaveItemCommand: IUndoableCommand {
    private let previous: Item?
    private let updated: Item
    private let repository: any IItemRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String

    public init(
        previous: Item?,
        updated: Item,
        repository: any IItemRepository,
        eventBus: any IDomainEventBus,
        customTitle: String? = nil
    ) {
        self.previous = previous
        self.updated = updated
        self.repository = repository
        self.eventBus = eventBus
        self.categoryLabel = previous == nil ? "物品入库" : "物品修订"
        self.actionTitle = customTitle ?? (previous == nil ? "已入库物品「\(updated.name)」" : "已更新物品「\(updated.name)」")
    }

    public func execute() throws {
        try DomainValidator.validate(updated)
        try repository.saveItem(updated)
        eventBus.publish(.wikiEntrySaved(campaignId: updated.campaignId, kind: .item, entityId: updated.id, title: updated.name))
    }

    public func undo() throws {
        if let previous {
            try repository.saveItem(previous)
            eventBus.publish(.wikiEntrySaved(campaignId: previous.campaignId, kind: .item, entityId: previous.id, title: previous.name))
        } else {
            try repository.deleteItem(id: updated.id)
            eventBus.publish(.wikiEntryDeleted(campaignId: updated.campaignId, kind: .item, entityId: updated.id, title: updated.name))
        }
    }
}

/// 【职责说明】：物品流转交接命令，可选同步向角色卡行囊添加对应装备条目，全量可撤销。
/// 【设计模式】：具体命令 (Concrete Command) + 跨实体事务封装。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class TransferItemCustodyCommand: IUndoableCommand {
    private let previousItem: Item
    private let updatedItem: Item
    private let previousCharacter: Character?
    private let updatedCharacter: Character?
    private let itemRepository: any IItemRepository
    private let characterRepository: (any ICharacterRepository)?
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String = "物品流转"

    public init(
        previousItem: Item,
        updatedItem: Item,
        previousCharacter: Character? = nil,
        updatedCharacter: Character? = nil,
        itemRepository: any IItemRepository,
        characterRepository: (any ICharacterRepository)? = nil,
        eventBus: any IDomainEventBus
    ) {
        self.previousItem = previousItem
        self.updatedItem = updatedItem
        self.previousCharacter = previousCharacter
        self.updatedCharacter = updatedCharacter
        self.itemRepository = itemRepository
        self.characterRepository = characterRepository
        self.eventBus = eventBus
        self.actionTitle = "「\(updatedItem.name)」移交至「\(updatedItem.wikiProfile.holderLabel)」"
    }

    public func execute() throws {
        try DomainValidator.validate(updatedItem)
        try itemRepository.saveItem(updatedItem)
        if let updatedCharacter, let characterRepository {
            try characterRepository.saveCharacter(updatedCharacter)
            eventBus.publish(.characterUpdated(characterId: updatedCharacter.id, name: updatedCharacter.name))
        }
        eventBus.publish(.itemCustodyTransferred(itemId: updatedItem.id, itemName: updatedItem.name, toHolderName: updatedItem.wikiProfile.holderLabel))
    }

    public func undo() throws {
        try itemRepository.saveItem(previousItem)
        if let previousCharacter, let characterRepository {
            try characterRepository.saveCharacter(previousCharacter)
            eventBus.publish(.characterUpdated(characterId: previousCharacter.id, name: previousCharacter.name))
        }
        eventBus.publish(.wikiEntrySaved(campaignId: previousItem.campaignId, kind: .item, entityId: previousItem.id, title: previousItem.name))
    }
}

/// 【职责说明】：删除物品的可撤销命令。
/// 【设计模式】：具体命令 (Concrete Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class DeleteItemCommand: IUndoableCommand {
    private let item: Item
    private let repository: any IItemRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String = "物品移除"

    public init(item: Item, repository: any IItemRepository, eventBus: any IDomainEventBus) {
        self.item = item
        self.repository = repository
        self.eventBus = eventBus
        self.actionTitle = "已移除物品「\(item.name)」"
    }

    public func execute() throws {
        try repository.deleteItem(id: item.id)
        eventBus.publish(.wikiEntryDeleted(campaignId: item.campaignId, kind: .item, entityId: item.id, title: item.name))
    }

    public func undo() throws {
        try repository.saveItem(item)
        eventBus.publish(.wikiEntrySaved(campaignId: item.campaignId, kind: .item, entityId: item.id, title: item.name))
    }
}

// MARK: - 5. 派系与声望命令族

/// 【职责说明】：创建或更新派系组织的可撤销命令。
/// 【设计模式】：具体命令 (Concrete Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class SaveFactionCommand: IUndoableCommand {
    private let previous: Faction?
    private let updated: Faction
    private let repository: any IFactionRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String

    public init(
        previous: Faction?,
        updated: Faction,
        repository: any IFactionRepository,
        eventBus: any IDomainEventBus,
        customTitle: String? = nil
    ) {
        self.previous = previous
        self.updated = updated
        self.repository = repository
        self.eventBus = eventBus
        self.categoryLabel = previous == nil ? "派系创建" : "派系修订"
        self.actionTitle = customTitle ?? (previous == nil ? "已建立派系「\(updated.name)」" : "已更新派系「\(updated.name)」")
    }

    public func execute() throws {
        try DomainValidator.validate(updated)
        try repository.saveFaction(updated)
        eventBus.publish(.wikiEntrySaved(campaignId: updated.campaignId, kind: .faction, entityId: updated.id, title: updated.name))
    }

    public func undo() throws {
        if let previous {
            try repository.saveFaction(previous)
            eventBus.publish(.wikiEntrySaved(campaignId: previous.campaignId, kind: .faction, entityId: previous.id, title: previous.name))
        } else {
            try repository.deleteFaction(id: updated.id)
            eventBus.publish(.wikiEntryDeleted(campaignId: updated.campaignId, kind: .faction, entityId: updated.id, title: updated.name))
        }
    }
}

/// 【职责说明】：调整派系声望并自动留存关系演变历史的可撤销命令。
/// 【设计模式】：具体命令 (Concrete Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class AdjustFactionReputationCommand: IUndoableCommand {
    private let previous: Faction
    private let updated: Faction
    private let repository: any IFactionRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String = "声望演变"

    public init(
        faction: Faction,
        newScore: Int,
        reason: String,
        sessionNumber: Int? = nil,
        inGameDateLabel: String = "",
        repository: any IFactionRepository,
        eventBus: any IDomainEventBus
    ) {
        self.previous = faction
        let clamped = max(-100, min(100, newScore))
        var next = faction
        next.reputationScore = clamped
        next.wikiProfile.partyStandingHistory.append(
            FactionStandingLog(
                previousScore: faction.reputationScore,
                newScore: clamped,
                reason: reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "声望手动调校" : reason,
                sessionNumber: sessionNumber,
                inGameDateLabel: inGameDateLabel
            )
        )
        next.updatedAt = Date()
        self.updated = next
        self.repository = repository
        self.eventBus = eventBus
        let delta = clamped - faction.reputationScore
        let sign = delta >= 0 ? "+\(delta)" : "\(delta)"
        self.actionTitle = "「\(faction.name)」声望 \(sign)（\(clamped)）"
    }

    public func execute() throws {
        try DomainValidator.validate(updated)
        try repository.saveFaction(updated)
        eventBus.publish(.factionReputationAdjusted(factionId: updated.id, factionName: updated.name, newScore: updated.reputationScore))
    }

    public func undo() throws {
        try repository.saveFaction(previous)
        eventBus.publish(.wikiEntrySaved(campaignId: previous.campaignId, kind: .faction, entityId: previous.id, title: previous.name))
    }
}

/// 【职责说明】：删除派系的可撤销命令。
/// 【设计模式】：具体命令 (Concrete Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class DeleteFactionCommand: IUndoableCommand {
    private let faction: Faction
    private let repository: any IFactionRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String = "派系移除"

    public init(faction: Faction, repository: any IFactionRepository, eventBus: any IDomainEventBus) {
        self.faction = faction
        self.repository = repository
        self.eventBus = eventBus
        self.actionTitle = "已移除派系「\(faction.name)」"
    }

    public func execute() throws {
        try repository.deleteFaction(id: faction.id)
        eventBus.publish(.wikiEntryDeleted(campaignId: faction.campaignId, kind: .faction, entityId: faction.id, title: faction.name))
    }

    public func undo() throws {
        try repository.saveFaction(faction)
        eventBus.publish(.wikiEntrySaved(campaignId: faction.campaignId, kind: .faction, entityId: faction.id, title: faction.name))
    }
}

// MARK: - 6. 编年史、自定义历法与跨模块联动命令族

/// 【职责说明】：保存或更新编年史大事记的可撤销命令。
/// 【设计模式】：具体命令 (Concrete Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class SaveChronicleEventCommand: IUndoableCommand {
    private let previous: ChronicleEvent?
    private let updated: ChronicleEvent
    private let repository: any IChronicleEventRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String

    public init(
        previous: ChronicleEvent?,
        updated: ChronicleEvent,
        repository: any IChronicleEventRepository,
        eventBus: any IDomainEventBus
    ) {
        self.previous = previous
        self.updated = updated
        self.repository = repository
        self.eventBus = eventBus
        self.categoryLabel = previous == nil ? "编年落笔" : "编年修订"
        self.actionTitle = previous == nil ? "记入编年「\(updated.title)」" : "修订编年「\(updated.title)」"
    }

    public func execute() throws {
        try DomainValidator.validate(updated)
        try repository.saveEvent(updated)
        eventBus.publish(.chronicleEventSaved(campaignId: updated.campaignId, eventId: updated.id, title: updated.title))
    }

    public func undo() throws {
        if let previous {
            try repository.saveEvent(previous)
            eventBus.publish(.chronicleEventSaved(campaignId: previous.campaignId, eventId: previous.id, title: previous.title))
        } else {
            try repository.deleteEvent(id: updated.id)
            eventBus.publish(.chronicleEventDeleted(campaignId: updated.campaignId, eventId: updated.id, title: updated.title))
        }
    }
}

/// 【职责说明】：删除编年史大事记的可撤销命令。
/// 【设计模式】：具体命令 (Concrete Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class DeleteChronicleEventCommand: IUndoableCommand {
    private let event: ChronicleEvent
    private let repository: any IChronicleEventRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String = "编年移除"

    public init(event: ChronicleEvent, repository: any IChronicleEventRepository, eventBus: any IDomainEventBus) {
        self.event = event
        self.repository = repository
        self.eventBus = eventBus
        self.actionTitle = "移除编年「\(event.title)」"
    }

    public func execute() throws {
        try repository.deleteEvent(id: event.id)
        eventBus.publish(.chronicleEventDeleted(campaignId: event.campaignId, eventId: event.id, title: event.title))
    }

    public func undo() throws {
        try repository.saveEvent(event)
        eventBus.publish(.chronicleEventSaved(campaignId: event.campaignId, eventId: event.id, title: event.title))
    }
}

/// 【职责说明】：批量自动摘取团务与战斗事件入编年史的可撤销命令。
/// 【设计模式】：宏命令 (Macro Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class BatchImportChronicleEventsCommand: IUndoableCommand {
    private let events: [ChronicleEvent]
    private let repository: any IChronicleEventRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String = "编年同步"

    public init(
        events: [ChronicleEvent],
        repository: any IChronicleEventRepository,
        eventBus: any IDomainEventBus
    ) {
        self.events = events
        self.repository = repository
        self.eventBus = eventBus
        self.actionTitle = "自动同步 \(events.count) 条大事记入编年史"
    }

    public func execute() throws {
        for ev in events {
            try DomainValidator.validate(ev)
            try repository.saveEvent(ev)
        }
        if let first = events.first {
            eventBus.publish(.chronicleEventSaved(campaignId: first.campaignId, eventId: first.id, title: actionTitle))
        }
    }

    public func undo() throws {
        for ev in events {
            try repository.deleteEvent(id: ev.id)
        }
        if let first = events.first {
            eventBus.publish(.chronicleEventDeleted(campaignId: first.campaignId, eventId: first.id, title: actionTitle))
        }
    }
}

/// 【职责说明】：更新战役自定义历法或推进当前世界时刻指针的可撤销命令（同步刷新 `Campaign.currentInGameDate`）。
/// 【设计模式】：具体命令 (Concrete Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class UpdateCampaignCalendarCommand: IUndoableCommand {
    private let previousCampaign: Campaign
    private let updatedCampaign: Campaign
    private let repository: any ICampaignRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String = "历法推进"

    public init(
        previous: Campaign,
        newCalendar: CampaignCalendarSystem,
        repository: any ICampaignRepository,
        eventBus: any IDomainEventBus,
        customTitle: String? = nil
    ) {
        self.previousCampaign = previous
        var next = previous
        next.calendarSystem = newCalendar
        let formatted = CampaignCalendarEngine.formatDate(newCalendar.currentDate, in: newCalendar)
        next.currentInGameDate = formatted
        next.updatedAt = Date()
        self.updatedCampaign = next
        self.repository = repository
        self.eventBus = eventBus
        self.actionTitle = customTitle ?? "世界历法更新为「\(formatted)」"
    }

    public func execute() throws {
        try DomainValidator.validate(updatedCampaign.calendarSystem)
        try repository.saveCampaign(updatedCampaign)
        eventBus.publish(.campaignCalendarUpdated(campaignId: updatedCampaign.id, currentDateLabel: updatedCampaign.currentInGameDate))
    }

    public func undo() throws {
        try repository.saveCampaign(previousCampaign)
        eventBus.publish(.campaignCalendarUpdated(campaignId: previousCampaign.id, currentDateLabel: previousCampaign.currentInGameDate))
    }
}

/// 【职责说明】：将设定集条目或 GM 备团内容一键写入目标团务日志议程的可撤销命令。
/// 【设计模式】：具体命令 (Concrete Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class InsertWikiEntryToSessionAgendaCommand: IUndoableCommand {
    private let previousSession: SessionLog?
    private let updatedSession: SessionLog
    private let repository: any ISessionLogRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String = "议程嵌入"

    public init(
        previousSession: SessionLog?,
        updatedSession: SessionLog,
        entryLabel: String,
        repository: any ISessionLogRepository,
        eventBus: any IDomainEventBus
    ) {
        self.previousSession = previousSession
        self.updatedSession = updatedSession
        self.repository = repository
        self.eventBus = eventBus
        self.actionTitle = "已将「\(entryLabel)」嵌入《\(updatedSession.title)》议程"
    }

    public func execute() throws {
        try DomainValidator.validate(updatedSession)
        try repository.saveSession(updatedSession)
        if previousSession == nil {
            eventBus.publish(.sessionCreated(sessionId: updatedSession.id, campaignId: updatedSession.campaignId, title: updatedSession.title))
        } else {
            eventBus.publish(.sessionUpdated(sessionId: updatedSession.id, campaignId: updatedSession.campaignId, title: updatedSession.title))
        }
    }

    public func undo() throws {
        if let previousSession {
            try repository.saveSession(previousSession)
            eventBus.publish(.sessionUpdated(sessionId: previousSession.id, campaignId: previousSession.campaignId, title: previousSession.title))
        } else {
            try repository.deleteSession(id: updatedSession.id)
            eventBus.publish(.sessionDeleted(sessionId: updatedSession.id, campaignId: updatedSession.campaignId, title: updatedSession.title))
        }
    }
}

/// 【职责说明】：将战斗遭遇内参战非玩家单位一键建档并同步战后存活状态的可撤销命令。
/// 【设计模式】：具体命令 + 备忘录快照。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class SyncEncounterNPCsCommand: IUndoableCommand {
    private let previousEncounter: CombatEncounter
    private let previousUpdatedNPCs: [NPC]
    private let syncReport: EncounterNPCSyncReport
    private let encounterRepository: any ICombatEncounterRepository
    private let npcRepository: any INPCRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String = "战局同步"

    public init(
        previousEncounter: CombatEncounter,
        previousUpdatedNPCs: [NPC],
        syncReport: EncounterNPCSyncReport,
        encounterRepository: any ICombatEncounterRepository,
        npcRepository: any INPCRepository,
        eventBus: any IDomainEventBus
    ) {
        self.previousEncounter = previousEncounter
        self.previousUpdatedNPCs = previousUpdatedNPCs
        self.syncReport = syncReport
        self.encounterRepository = encounterRepository
        self.npcRepository = npcRepository
        self.eventBus = eventBus
        self.actionTitle = syncReport.summaryText
    }

    public func execute() throws {
        for npc in syncReport.createdNPCs {
            try DomainValidator.validate(npc)
            try npcRepository.saveNPC(npc)
        }
        for npc in syncReport.updatedNPCs {
            try DomainValidator.validate(npc)
            try npcRepository.saveNPC(npc)
        }
        try encounterRepository.saveEncounter(syncReport.updatedEncounter)
        eventBus.publish(.encounterUpdated(
            encounterId: syncReport.updatedEncounter.id,
            campaignId: syncReport.updatedEncounter.campaignId,
            title: syncReport.updatedEncounter.title
        ))
    }

    public func undo() throws {
        for npc in syncReport.createdNPCs {
            try npcRepository.deleteNPC(id: npc.id)
        }
        for oldNPC in previousUpdatedNPCs {
            try npcRepository.saveNPC(oldNPC)
        }
        try encounterRepository.saveEncounter(previousEncounter)
        eventBus.publish(.encounterUpdated(
            encounterId: previousEncounter.id,
            campaignId: previousEncounter.campaignId,
            title: previousEncounter.title
        ))
    }
}

/// 【职责说明】：一键装载《雾港星钟 · 潮汐密约》设定集扩容包的可撤销命令。
/// 【设计模式】：宏命令 (Macro Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class LoadLoreExpansionPackCommand: IUndoableCommand {
    private let campaignId: UUID
    private let bundle: LoreExpansionPackBundle
    private let npcRepository: any INPCRepository
    private let locationRepository: any ILocationRepository
    private let questRepository: any IQuestRepository
    private let itemRepository: any IItemRepository
    private let factionRepository: any IFactionRepository
    private let chronicleRepository: any IChronicleEventRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String = "已装载《雾港星钟》设定集深度扩容包"
    public let categoryLabel: String = "世界扩容"

    public init(
        campaignId: UUID,
        bundle: LoreExpansionPackBundle,
        npcRepository: any INPCRepository,
        locationRepository: any ILocationRepository,
        questRepository: any IQuestRepository,
        itemRepository: any IItemRepository,
        factionRepository: any IFactionRepository,
        chronicleRepository: any IChronicleEventRepository,
        eventBus: any IDomainEventBus
    ) {
        self.campaignId = campaignId
        self.bundle = bundle
        self.npcRepository = npcRepository
        self.locationRepository = locationRepository
        self.questRepository = questRepository
        self.itemRepository = itemRepository
        self.factionRepository = factionRepository
        self.chronicleRepository = chronicleRepository
        self.eventBus = eventBus
    }

    public func execute() throws {
        for loc in bundle.locations { try locationRepository.saveLocation(loc) }
        for fac in bundle.factions { try factionRepository.saveFaction(fac) }
        for npc in bundle.npcs { try npcRepository.saveNPC(npc) }
        for q in bundle.quests { try questRepository.saveQuest(q) }
        for item in bundle.items { try itemRepository.saveItem(item) }
        for ev in bundle.chronicleEvents { try chronicleRepository.saveEvent(ev) }
        let total = bundle.npcs.count + bundle.locations.count + bundle.quests.count + bundle.items.count + bundle.factions.count + bundle.chronicleEvents.count
        eventBus.publish(.loreExpansionPackLoaded(campaignId: campaignId, entityCount: total))
    }

    public func undo() throws {
        for ev in bundle.chronicleEvents { try chronicleRepository.deleteEvent(id: ev.id) }
        for item in bundle.items { try itemRepository.deleteItem(id: item.id) }
        for q in bundle.quests { try questRepository.deleteQuest(id: q.id) }
        for npc in bundle.npcs { try npcRepository.deleteNPC(id: npc.id) }
        for fac in bundle.factions { try factionRepository.deleteFaction(id: fac.id) }
        for loc in bundle.locations { try locationRepository.deleteLocation(id: loc.id) }
        eventBus.publish(.campaignUpdated(campaignId: campaignId, title: "已撤回世界扩容包"))
    }
}
