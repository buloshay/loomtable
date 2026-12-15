//
//  AtlasDomainCommands.swift
//  LoomTable
//
//  【职责说明】：实现战役、角色、团务日志及示例种子数据装载的全套可撤销命令对象。
//  【设计模式】：具体命令模式 (Concrete Command) + 快照备忘录 (Memento)。
//  【设计原则】：遵循单一职责原则 (SRP)、开闭原则 (OCP) 与依赖倒置原则 (DIP)。
//

import Foundation

// MARK: - 1. 战役命令族

/// 【职责说明】：创建新战役的可撤销命令。
/// 【设计模式】：具体命令 (Concrete Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class CreateCampaignCommand: IUndoableCommand {
    private let campaign: Campaign
    private let repository: any ICampaignRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String = "战役创建"

    public init(
        campaign: Campaign,
        repository: any ICampaignRepository,
        eventBus: any IDomainEventBus
    ) {
        self.campaign = campaign
        self.repository = repository
        self.eventBus = eventBus
        self.actionTitle = "已铸造战役《\(campaign.title)》"
    }

    public func execute() throws {
        try DomainValidator.validate(campaign)
        try repository.saveCampaign(campaign)
        eventBus.publish(.campaignCreated(campaignId: campaign.id, title: campaign.title))
    }

    public func undo() throws {
        try repository.deleteCampaign(id: campaign.id)
        eventBus.publish(.campaignDeleted(campaignId: campaign.id, title: campaign.title))
    }
}

/// 【职责说明】：更新战役信息或推进生命周期阶段的可撤销命令。
/// 【设计模式】：具体命令 (Concrete Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class UpdateCampaignCommand: IUndoableCommand {
    private let previousCampaign: Campaign
    private let updatedCampaign: Campaign
    private let repository: any ICampaignRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String = "战役修订"

    public init(
        previous: Campaign,
        updated: Campaign,
        repository: any ICampaignRepository,
        eventBus: any IDomainEventBus,
        customTitle: String? = nil
    ) {
        self.previousCampaign = previous
        self.updatedCampaign = updated
        self.repository = repository
        self.eventBus = eventBus
        if let customTitle {
            self.actionTitle = customTitle
        } else if previous.phase != updated.phase {
            self.actionTitle = "《\(updated.title)》转为\(updated.phase.displayName)"
        } else {
            self.actionTitle = "已更新战役《\(updated.title)》"
        }
    }

    public func execute() throws {
        try DomainValidator.validate(updatedCampaign)
        try repository.saveCampaign(updatedCampaign)
        if previousCampaign.phase != updatedCampaign.phase {
            eventBus.publish(.campaignPhaseChanged(
                campaignId: updatedCampaign.id,
                from: previousCampaign.phase,
                to: updatedCampaign.phase
            ))
        } else {
            eventBus.publish(.campaignUpdated(campaignId: updatedCampaign.id, title: updatedCampaign.title))
        }
    }

    public func undo() throws {
        try repository.saveCampaign(previousCampaign)
        eventBus.publish(.campaignUpdated(campaignId: previousCampaign.id, title: previousCampaign.title))
    }
}

/// 【职责说明】：级联删除战役前的全量备忘录快照，保障删除战役后可 100% 完整撤销恢复。
/// 【设计模式】：备忘录快照 (Memento)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CampaignCascadeSnapshot: Sendable {
    public let campaign: Campaign
    public let sessions: [SessionLog]
    public let linkedCharacters: [Character]
    public let npcs: [NPC]
    public let locations: [Location]
    public let quests: [Quest]
    public let items: [Item]
    public let factions: [Faction]
    public let encounters: [CombatEncounter]
    public let chronicleEvents: [ChronicleEvent]
}

/// 【职责说明】：删除战役的可撤销命令（删除前捕获全量关联快照，撤销时无损还原）。
/// 【设计模式】：具体命令 (Concrete Command) + 备忘录 (Memento)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class DeleteCampaignCommand: IUndoableCommand {
    private let campaignId: UUID
    private let campaignRepository: any ICampaignRepository
    private let sessionRepository: any ISessionLogRepository
    private let characterRepository: any ICharacterRepository
    private let npcRepository: any INPCRepository
    private let locationRepository: any ILocationRepository
    private let questRepository: any IQuestRepository
    private let itemRepository: any IItemRepository
    private let factionRepository: any IFactionRepository
    private let encounterRepository: any ICombatEncounterRepository
    private let chronicleRepository: (any IChronicleEventRepository)?
    private let eventBus: any IDomainEventBus

    private var capturedSnapshot: CampaignCascadeSnapshot?
    public let actionTitle: String
    public let categoryLabel: String = "战役移除"

    public init(
        campaign: Campaign,
        campaignRepository: any ICampaignRepository,
        sessionRepository: any ISessionLogRepository,
        characterRepository: any ICharacterRepository,
        npcRepository: any INPCRepository,
        locationRepository: any ILocationRepository,
        questRepository: any IQuestRepository,
        itemRepository: any IItemRepository,
        factionRepository: any IFactionRepository,
        encounterRepository: any ICombatEncounterRepository,
        chronicleRepository: (any IChronicleEventRepository)? = nil,
        eventBus: any IDomainEventBus
    ) {
        self.campaignId = campaign.id
        self.campaignRepository = campaignRepository
        self.sessionRepository = sessionRepository
        self.characterRepository = characterRepository
        self.npcRepository = npcRepository
        self.locationRepository = locationRepository
        self.questRepository = questRepository
        self.itemRepository = itemRepository
        self.factionRepository = factionRepository
        self.encounterRepository = encounterRepository
        self.chronicleRepository = chronicleRepository
        self.eventBus = eventBus
        self.actionTitle = "已删除战役《\(campaign.title)》"
    }

    public func execute() throws {
        if let latest = try campaignRepository.fetchCampaign(id: campaignId) {
            capturedSnapshot = CampaignCascadeSnapshot(
                campaign: latest,
                sessions: try sessionRepository.fetchSessions(campaignId: campaignId),
                linkedCharacters: try characterRepository.fetchCharacters(campaignId: campaignId),
                npcs: try npcRepository.fetchNPCs(campaignId: campaignId),
                locations: try locationRepository.fetchLocations(campaignId: campaignId),
                quests: try questRepository.fetchQuests(campaignId: campaignId),
                items: try itemRepository.fetchItems(campaignId: campaignId),
                factions: try factionRepository.fetchFactions(campaignId: campaignId),
                encounters: try encounterRepository.fetchEncounters(campaignId: campaignId),
                chronicleEvents: try chronicleRepository?.fetchEvents(campaignId: campaignId) ?? []
            )
            try campaignRepository.deleteCampaign(id: campaignId)
            eventBus.publish(.campaignDeleted(campaignId: latest.id, title: latest.title))
        }
    }

    public func undo() throws {
        guard let snap = capturedSnapshot else { return }
        try campaignRepository.saveCampaign(snap.campaign)
        for char in snap.linkedCharacters {
            try characterRepository.saveCharacter(char)
        }
        for session in snap.sessions {
            try sessionRepository.saveSession(session)
        }
        for npc in snap.npcs {
            try npcRepository.saveNPC(npc)
        }
        for loc in snap.locations {
            try locationRepository.saveLocation(loc)
        }
        for quest in snap.quests {
            try questRepository.saveQuest(quest)
        }
        for item in snap.items {
            try itemRepository.saveItem(item)
        }
        for faction in snap.factions {
            try factionRepository.saveFaction(faction)
        }
        for encounter in snap.encounters {
            try encounterRepository.saveEncounter(encounter)
        }
        if let chronicleRepository {
            for event in snap.chronicleEvents {
                try chronicleRepository.saveEvent(event)
            }
        }
        eventBus.publish(.campaignCreated(campaignId: snap.campaign.id, title: snap.campaign.title))
    }
}

// MARK: - 2. 角色卡命令族

/// 【职责说明】：创建角色卡的可撤销命令。
/// 【设计模式】：具体命令 (Concrete Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class CreateCharacterCommand: IUndoableCommand {
    private let character: Character
    private let repository: any ICharacterRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String = "角色创建"

    public init(
        character: Character,
        repository: any ICharacterRepository,
        eventBus: any IDomainEventBus
    ) {
        self.character = character
        self.repository = repository
        self.eventBus = eventBus
        self.actionTitle = "已登记角色「\(character.name)」"
    }

    public func execute() throws {
        try DomainValidator.validate(character)
        try repository.saveCharacter(character)
        eventBus.publish(.characterCreated(characterId: character.id, name: character.name))
    }

    public func undo() throws {
        try repository.deleteCharacter(id: character.id)
        eventBus.publish(.characterDeleted(characterId: character.id, name: character.name))
    }
}

/// 【职责说明】：修改角色卡（含实时生命值加减与全量属性更新）的可撤销命令。
/// 【设计模式】：具体命令 (Concrete Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class UpdateCharacterCommand: IUndoableCommand {
    private let previousCharacter: Character
    private let updatedCharacter: Character
    private let repository: any ICharacterRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String = "角色修订"

    public init(
        previous: Character,
        updated: Character,
        repository: any ICharacterRepository,
        eventBus: any IDomainEventBus,
        customTitle: String? = nil
    ) {
        self.previousCharacter = previous
        self.updatedCharacter = updated
        self.repository = repository
        self.eventBus = eventBus
        if let customTitle {
            self.actionTitle = customTitle
        } else if previous.currentHP != updated.currentHP {
            let delta = updated.currentHP - previous.currentHP
            let sign = delta >= 0 ? "+\(delta)" : "\(delta)"
            self.actionTitle = "「\(updated.name)」生命值 \(sign)"
        } else {
            self.actionTitle = "已更新角色「\(updated.name)」"
        }
    }

    public func execute() throws {
        try DomainValidator.validate(updatedCharacter)
        try repository.saveCharacter(updatedCharacter)
        if previousCharacter.currentHP != updatedCharacter.currentHP {
            eventBus.publish(.characterHealthChanged(
                characterId: updatedCharacter.id,
                name: updatedCharacter.name,
                previousHP: previousCharacter.currentHP,
                newHP: updatedCharacter.currentHP,
                maxHP: updatedCharacter.maxHP
            ))
        } else {
            eventBus.publish(.characterUpdated(characterId: updatedCharacter.id, name: updatedCharacter.name))
        }
    }

    public func undo() throws {
        try repository.saveCharacter(previousCharacter)
        if previousCharacter.currentHP != updatedCharacter.currentHP {
            eventBus.publish(.characterHealthChanged(
                characterId: previousCharacter.id,
                name: previousCharacter.name,
                previousHP: updatedCharacter.currentHP,
                newHP: previousCharacter.currentHP,
                maxHP: previousCharacter.maxHP
            ))
        } else {
            eventBus.publish(.characterUpdated(characterId: previousCharacter.id, name: previousCharacter.name))
        }
    }
}

/// 【职责说明】：删除角色卡的可撤销命令。
/// 【设计模式】：具体命令 (Concrete Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class DeleteCharacterCommand: IUndoableCommand {
    private let character: Character
    private let repository: any ICharacterRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String = "角色移除"

    public init(
        character: Character,
        repository: any ICharacterRepository,
        eventBus: any IDomainEventBus
    ) {
        self.character = character
        self.repository = repository
        self.eventBus = eventBus
        self.actionTitle = "已移除角色「\(character.name)」"
    }

    public func execute() throws {
        try repository.deleteCharacter(id: character.id)
        eventBus.publish(.characterDeleted(characterId: character.id, name: character.name))
    }

    public func undo() throws {
        try repository.saveCharacter(character)
        eventBus.publish(.characterCreated(characterId: character.id, name: character.name))
    }
}

// MARK: - 3. 团务日志命令族

/// 【职责说明】：创建团务日志的可撤销命令。
/// 【设计模式】：具体命令 (Concrete Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class CreateSessionCommand: IUndoableCommand {
    private let session: SessionLog
    private let repository: any ISessionLogRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String = "团务记录"

    public init(
        session: SessionLog,
        repository: any ISessionLogRepository,
        eventBus: any IDomainEventBus
    ) {
        self.session = session
        self.repository = repository
        self.eventBus = eventBus
        self.actionTitle = "已录入「\(session.formattedHeadline)」"
    }

    public func execute() throws {
        try DomainValidator.validate(session)
        try repository.saveSession(session)
        eventBus.publish(.sessionCreated(sessionId: session.id, campaignId: session.campaignId, title: session.title))
    }

    public func undo() throws {
        try repository.deleteSession(id: session.id)
        eventBus.publish(.sessionDeleted(sessionId: session.id, campaignId: session.campaignId, title: session.title))
    }
}

/// 【职责说明】：更新或封卷团务日志的可撤销命令。
/// 【设计模式】：具体命令 (Concrete Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class UpdateSessionCommand: IUndoableCommand {
    private let previousSession: SessionLog
    private let updatedSession: SessionLog
    private let repository: any ISessionLogRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String = "团务修订"

    public init(
        previous: SessionLog,
        updated: SessionLog,
        repository: any ISessionLogRepository,
        eventBus: any IDomainEventBus
    ) {
        self.previousSession = previous
        self.updatedSession = updated
        self.repository = repository
        self.eventBus = eventBus
        if previous.phase != updated.phase {
            self.actionTitle = "「\(updated.title)」状态改为\(updated.phase.displayName)"
        } else {
            self.actionTitle = "已修订「\(updated.formattedHeadline)」"
        }
    }

    public func execute() throws {
        try DomainValidator.validate(updatedSession)
        try repository.saveSession(updatedSession)
        if previousSession.phase != updatedSession.phase {
            eventBus.publish(.sessionPhaseChanged(sessionId: updatedSession.id, to: updatedSession.phase))
        } else {
            eventBus.publish(.sessionUpdated(sessionId: updatedSession.id, campaignId: updatedSession.campaignId, title: updatedSession.title))
        }
    }

    public func undo() throws {
        try repository.saveSession(previousSession)
        eventBus.publish(.sessionUpdated(sessionId: previousSession.id, campaignId: previousSession.campaignId, title: previousSession.title))
    }
}

/// 【职责说明】：删除团务日志的可撤销命令。
/// 【设计模式】：具体命令 (Concrete Command)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class DeleteSessionCommand: IUndoableCommand {
    private let session: SessionLog
    private let repository: any ISessionLogRepository
    private let eventBus: any IDomainEventBus

    public let actionTitle: String
    public let categoryLabel: String = "团务移除"

    public init(
        session: SessionLog,
        repository: any ISessionLogRepository,
        eventBus: any IDomainEventBus
    ) {
        self.session = session
        self.repository = repository
        self.eventBus = eventBus
        self.actionTitle = "已移除「\(session.formattedHeadline)」"
    }

    public func execute() throws {
        try repository.deleteSession(id: session.id)
        eventBus.publish(.sessionDeleted(sessionId: session.id, campaignId: session.campaignId, title: session.title))
    }

    public func undo() throws {
        try repository.saveSession(session)
        eventBus.publish(.sessionCreated(sessionId: session.id, campaignId: session.campaignId, title: session.title))
    }
}

// MARK: - 4. 一键装载示例战役命令

/// 【职责说明】：一键装载原创示例战役《雾港星钟 · 潮汐密约》全套实体的可撤销命令。
/// 【设计模式】：具体命令 (Concrete Command)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)。
@MainActor
public final class LoadSampleAtlasCommand: IUndoableCommand {
    private let bundle: SampleAtlasBundle
    private let campaignRepository: any ICampaignRepository
    private let sessionRepository: any ISessionLogRepository
    private let characterRepository: any ICharacterRepository
    private let npcRepository: any INPCRepository
    private let locationRepository: any ILocationRepository
    private let questRepository: any IQuestRepository
    private let itemRepository: any IItemRepository
    private let factionRepository: any IFactionRepository
    private let diceRollRepository: any IDiceRollRepository
    private let encounterRepository: any ICombatEncounterRepository
    private let chronicleRepository: (any IChronicleEventRepository)?
    private let eventBus: any IDomainEventBus

    public let actionTitle: String = "已装载示例战役《雾港星钟 · 潮汐密约》"
    public let categoryLabel: String = "示例装载"

    public init(
        bundle: SampleAtlasBundle = OriginalSampleAtlasFactory.makeSampleBundle(),
        campaignRepository: any ICampaignRepository,
        sessionRepository: any ISessionLogRepository,
        characterRepository: any ICharacterRepository,
        npcRepository: any INPCRepository,
        locationRepository: any ILocationRepository,
        questRepository: any IQuestRepository,
        itemRepository: any IItemRepository,
        factionRepository: any IFactionRepository,
        diceRollRepository: any IDiceRollRepository,
        encounterRepository: any ICombatEncounterRepository,
        chronicleRepository: (any IChronicleEventRepository)? = nil,
        eventBus: any IDomainEventBus
    ) {
        self.bundle = bundle
        self.campaignRepository = campaignRepository
        self.sessionRepository = sessionRepository
        self.characterRepository = characterRepository
        self.npcRepository = npcRepository
        self.locationRepository = locationRepository
        self.questRepository = questRepository
        self.itemRepository = itemRepository
        self.factionRepository = factionRepository
        self.diceRollRepository = diceRollRepository
        self.encounterRepository = encounterRepository
        self.chronicleRepository = chronicleRepository
        self.eventBus = eventBus
    }

    public func execute() throws {
        try campaignRepository.saveCampaign(bundle.campaign)
        for char in bundle.characters {
            try characterRepository.saveCharacter(char)
        }
        for npc in bundle.npcs {
            try npcRepository.saveNPC(npc)
        }
        for loc in bundle.locations {
            try locationRepository.saveLocation(loc)
        }
        for quest in bundle.quests {
            try questRepository.saveQuest(quest)
        }
        for item in bundle.items {
            try itemRepository.saveItem(item)
        }
        for faction in bundle.factions {
            try factionRepository.saveFaction(faction)
        }
        for session in bundle.sessions {
            try sessionRepository.saveSession(session)
        }
        for roll in bundle.diceRolls {
            try diceRollRepository.saveDiceRoll(roll)
        }
        try encounterRepository.saveEncounter(bundle.encounter)
        if let chronicleRepository {
            for ev in bundle.chronicleEvents {
                try chronicleRepository.saveEvent(ev)
            }
        }

        let count = 1 + bundle.characters.count + bundle.npcs.count + bundle.locations.count +
            bundle.quests.count + bundle.items.count + bundle.factions.count +
            bundle.sessions.count + bundle.diceRolls.count + 1
        eventBus.publish(.sampleAtlasLoaded(campaignId: bundle.campaign.id, entityCount: count))
    }

    public func undo() throws {
        for char in bundle.characters {
            try characterRepository.deleteCharacter(id: char.id)
        }
        for roll in bundle.diceRolls {
            try diceRollRepository.deleteDiceRoll(id: roll.id)
        }
        try campaignRepository.deleteCampaign(id: bundle.campaign.id)
        eventBus.publish(.campaignDeleted(campaignId: bundle.campaign.id, title: bundle.campaign.title))
    }
}
