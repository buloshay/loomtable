//
//  AtlasRecordMappers.swift
//  LoomTable
//
//  【职责说明】：负责 SwiftData `@Model` 持久化记录与纯 Swift 领域模型之间的双向无损映射。
//  【设计模式】：数据映射器模式 (Data Mapper)。
//  【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)，使领域层对 SwiftData 完全无感知。
//

import Foundation

/// 【职责说明】：提供全量领域实体的 `toDomain()` 与 `apply(from:)` 映射扩展。
/// 【设计模式】：Data Mapper。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum AtlasRecordMappers {

    // MARK: - Campaign

    public static func toDomain(_ r: CampaignRecord) -> Campaign {
        Campaign(
            id: r.id,
            title: r.title,
            subtitle: r.subtitle,
            synopsis: r.synopsis,
            rulesetKind: RulesetKind(rawValue: r.rulesetRaw) ?? .classicFantasy,
            customRulesetName: r.customRulesetName,
            userRole: TableRole(rawValue: r.userRoleRaw) ?? .gameMaster,
            phase: CampaignPhase(rawValue: r.phaseRaw) ?? .active,
            accentHex: r.accentHex,
            emblem: ArcaneEmblem(rawValue: r.emblemRaw) ?? .astrolabe,
            worldEra: r.worldEra,
            currentInGameDate: r.currentInGameDate,
            sessionCadence: r.sessionCadence,
            houseRulesNotes: r.houseRulesNotes,
            tags: PersistenceJSONCodec.decode([String].self, from: r.tagsData, fallback: []),
            isSample: r.isSample,
            calendarSystem: r.calendarSystemData.isEmpty
                ? CampaignCalendarSystem.starClockHarborPreset()
                : PersistenceJSONCodec.decode(CampaignCalendarSystem.self, from: r.calendarSystemData, fallback: CampaignCalendarSystem.starClockHarborPreset()),
            createdAt: r.createdAt,
            updatedAt: r.updatedAt,
            lastPlayedAt: r.lastPlayedAt
        )
    }

    public static func apply(_ domain: Campaign, to r: CampaignRecord) {
        r.id = domain.id
        r.title = domain.title
        r.subtitle = domain.subtitle
        r.synopsis = domain.synopsis
        r.rulesetRaw = domain.rulesetKind.rawValue
        r.customRulesetName = domain.customRulesetName
        r.userRoleRaw = domain.userRole.rawValue
        r.phaseRaw = domain.phase.rawValue
        r.accentHex = domain.accentHex
        r.emblemRaw = domain.emblem.rawValue
        r.worldEra = domain.worldEra
        r.currentInGameDate = domain.currentInGameDate
        r.sessionCadence = domain.sessionCadence
        r.houseRulesNotes = domain.houseRulesNotes
        r.tagsData = PersistenceJSONCodec.encode(domain.tags)
        r.isSample = domain.isSample
        r.calendarSystemData = PersistenceJSONCodec.encode(domain.calendarSystem)
        r.createdAt = domain.createdAt
        r.updatedAt = domain.updatedAt
        r.lastPlayedAt = domain.lastPlayedAt
    }

    // MARK: - SessionLog

    public static func toDomain(_ r: SessionLogRecord) -> SessionLog {
        SessionLog(
            id: r.id,
            campaignId: r.campaignId,
            sessionNumber: r.sessionNumber,
            title: r.title,
            playedAt: r.playedAt,
            durationMinutes: r.durationMinutes,
            phase: SessionPhase(rawValue: r.phaseRaw) ?? .recapped,
            inGameDateRange: r.inGameDateRange,
            summary: r.summary,
            chronicleNotes: r.chronicleNotes,
            gmSecretNotes: r.gmSecretNotes,
            cliffhanger: r.cliffhanger,
            mvpCharacterId: r.mvpCharacterId,
            participatingCharacterIds: PersistenceJSONCodec.decode([UUID].self, from: r.participatingCharacterIdsData, fallback: []),
            featuredLocationIds: PersistenceJSONCodec.decode([UUID].self, from: r.featuredLocationIdsData, fallback: []),
            experienceAwarded: r.experienceAwarded,
            resourceDeltaNote: r.resourceDeltaNote,
            tags: PersistenceJSONCodec.decode([String].self, from: r.tagsData, fallback: []),
            runtimeProfile: PersistenceJSONCodec.decode(SessionRuntimeProfile.self, from: r.runtimeProfileData, fallback: SessionRuntimeProfile()),
            createdAt: r.createdAt,
            updatedAt: r.updatedAt
        )
    }

    public static func apply(_ domain: SessionLog, to r: SessionLogRecord, campaign: CampaignRecord?) {
        r.id = domain.id
        r.campaignId = domain.campaignId
        r.campaign = campaign
        r.sessionNumber = domain.sessionNumber
        r.title = domain.title
        r.playedAt = domain.playedAt
        r.durationMinutes = domain.durationMinutes
        r.phaseRaw = domain.phase.rawValue
        r.inGameDateRange = domain.inGameDateRange
        r.summary = domain.summary
        r.chronicleNotes = domain.chronicleNotes
        r.gmSecretNotes = domain.gmSecretNotes
        r.cliffhanger = domain.cliffhanger
        r.mvpCharacterId = domain.mvpCharacterId
        r.participatingCharacterIdsData = PersistenceJSONCodec.encode(domain.participatingCharacterIds)
        r.featuredLocationIdsData = PersistenceJSONCodec.encode(domain.featuredLocationIds)
        r.experienceAwarded = domain.experienceAwarded
        r.resourceDeltaNote = domain.resourceDeltaNote
        r.tagsData = PersistenceJSONCodec.encode(domain.tags)
        r.runtimeProfileData = PersistenceJSONCodec.encode(domain.runtimeProfile)
        r.createdAt = domain.createdAt
        r.updatedAt = domain.updatedAt
    }

    // MARK: - Character

    public static func toDomain(_ r: CharacterRecord) -> Character {
        Character(
            id: r.id,
            campaignId: r.campaignId,
            name: r.name,
            epithet: r.epithet,
            playerName: r.playerName,
            isPlayerCharacter: r.isPlayerCharacter,
            rulesetKind: RulesetKind(rawValue: r.rulesetRaw) ?? .classicFantasy,
            ancestryOrOrigin: r.ancestryOrOrigin,
            archetypeOrClass: r.archetypeOrClass,
            subclassOrSpecialty: r.subclassOrSpecialty,
            background: r.background,
            ethos: r.ethos,
            levelOrTier: r.levelOrTier,
            experiencePoints: r.experiencePoints,
            attributes: PersistenceJSONCodec.decode([AttributeEntry].self, from: r.attributesData, fallback: []),
            maxHP: r.maxHP,
            currentHP: r.currentHP,
            temporaryHP: r.temporaryHP,
            armorOrDefense: r.armorOrDefense,
            initiativeBonus: r.initiativeBonus,
            speedOrMobility: r.speedOrMobility,
            willpowerCurrent: r.willpowerCurrent,
            willpowerMax: r.willpowerMax,
            resourcePools: PersistenceJSONCodec.decode([ResourcePool].self, from: r.resourcePoolsData, fallback: []),
            skills: PersistenceJSONCodec.decode([SkillEntry].self, from: r.skillsData, fallback: []),
            traits: PersistenceJSONCodec.decode([TraitEntry].self, from: r.traitsData, fallback: []),
            equipmentSummary: r.equipmentSummary,
            backstory: r.backstory,
            personalityTraits: r.personalityTraits,
            ideals: r.ideals,
            bonds: r.bonds,
            flaws: r.flaws,
            portraitSigil: ArcaneEmblem(rawValue: r.portraitSigilRaw) ?? .ravenQuill,
            accentHex: r.accentHex,
            isArchived: r.isArchived,
            isSample: r.isSample,
            archetypeTemplateId: r.archetypeTemplateId,
            savingThrows: PersistenceJSONCodec.decode([SavingThrowEntry].self, from: r.savingThrowsData, fallback: []),
            proficiencies: PersistenceJSONCodec.decode(CharacterProficiencies.self, from: r.proficienciesData, fallback: CharacterProficiencies()),
            selectedFeats: PersistenceJSONCodec.decode([SelectedFeatRecord].self, from: r.selectedFeatsData, fallback: []),
            equipmentItems: PersistenceJSONCodec.decode([CharacterEquipmentEntry].self, from: r.equipmentItemsData, fallback: []),
            spellbook: PersistenceJSONCodec.decode(CharacterSpellbook.self, from: r.spellbookData, fallback: CharacterSpellbook()),
            vitality: PersistenceJSONCodec.decode(CharacterVitalityProfile.self, from: r.vitalityData, fallback: CharacterVitalityProfile()),
            heraldry: r.heraldryData.isEmpty ? nil : PersistenceJSONCodec.decode(CharacterHeraldryConfig?.self, from: r.heraldryData, fallback: nil),
            levelUpHistory: PersistenceJSONCodec.decode([LevelUpHistoryEntry].self, from: r.levelUpHistoryData, fallback: []),
            createdAt: r.createdAt,
            updatedAt: r.updatedAt
        )
    }

    public static func apply(_ domain: Character, to r: CharacterRecord, campaign: CampaignRecord?) {
        r.id = domain.id
        r.campaignId = domain.campaignId
        r.campaign = campaign
        r.name = domain.name
        r.epithet = domain.epithet
        r.playerName = domain.playerName
        r.isPlayerCharacter = domain.isPlayerCharacter
        r.rulesetRaw = domain.rulesetKind.rawValue
        r.ancestryOrOrigin = domain.ancestryOrOrigin
        r.archetypeOrClass = domain.archetypeOrClass
        r.subclassOrSpecialty = domain.subclassOrSpecialty
        r.background = domain.background
        r.ethos = domain.ethos
        r.levelOrTier = domain.levelOrTier
        r.experiencePoints = domain.experiencePoints
        r.attributesData = PersistenceJSONCodec.encode(domain.attributes)
        r.maxHP = domain.maxHP
        r.currentHP = domain.currentHP
        r.temporaryHP = domain.temporaryHP
        r.armorOrDefense = domain.armorOrDefense
        r.initiativeBonus = domain.initiativeBonus
        r.speedOrMobility = domain.speedOrMobility
        r.willpowerCurrent = domain.willpowerCurrent
        r.willpowerMax = domain.willpowerMax
        r.resourcePoolsData = PersistenceJSONCodec.encode(domain.resourcePools)
        r.skillsData = PersistenceJSONCodec.encode(domain.skills)
        r.traitsData = PersistenceJSONCodec.encode(domain.traits)
        r.equipmentSummary = domain.equipmentSummary
        r.backstory = domain.backstory
        r.personalityTraits = domain.personalityTraits
        r.ideals = domain.ideals
        r.bonds = domain.bonds
        r.flaws = domain.flaws
        r.portraitSigilRaw = domain.portraitSigil.rawValue
        r.accentHex = domain.accentHex
        r.isArchived = domain.isArchived
        r.isSample = domain.isSample
        r.archetypeTemplateId = domain.archetypeTemplateId
        r.savingThrowsData = PersistenceJSONCodec.encode(domain.savingThrows)
        r.proficienciesData = PersistenceJSONCodec.encode(domain.proficiencies)
        r.selectedFeatsData = PersistenceJSONCodec.encode(domain.selectedFeats)
        r.equipmentItemsData = PersistenceJSONCodec.encode(domain.equipmentItems)
        r.spellbookData = PersistenceJSONCodec.encode(domain.spellbook)
        r.vitalityData = PersistenceJSONCodec.encode(domain.vitality)
        r.heraldryData = domain.heraldry.map { PersistenceJSONCodec.encode($0) } ?? Data()
        r.levelUpHistoryData = PersistenceJSONCodec.encode(domain.levelUpHistory)
        r.createdAt = domain.createdAt
        r.updatedAt = domain.updatedAt
    }

    // MARK: - NPC

    public static func toDomain(_ r: NPCRecord) -> NPC {
        NPC(
            id: r.id,
            campaignId: r.campaignId,
            name: r.name,
            titleOrRole: r.titleOrRole,
            speciesOrOrigin: r.speciesOrOrigin,
            factionId: r.factionId,
            homeLocationId: r.homeLocationId,
            disposition: NPCDisposition(rawValue: r.dispositionRaw) ?? .neutral,
            vitalStatus: EntityVitalStatus(rawValue: r.vitalStatusRaw) ?? .alive,
            appearanceSummary: r.appearanceSummary,
            voiceAndMannerisms: r.voiceAndMannerisms,
            publicGoals: r.publicGoals,
            secretAgenda: r.secretAgenda,
            combatArmorClass: r.combatArmorClass,
            combatMaxHP: r.combatMaxHP,
            quickStatNotes: r.quickStatNotes,
            tags: PersistenceJSONCodec.decode([String].self, from: r.tagsData, fallback: []),
            emblem: ArcaneEmblem(rawValue: r.emblemRaw) ?? .waxSeal,
            isRevealedToPlayers: r.isRevealedToPlayers,
            isSample: r.isSample,
            wikiProfile: r.wikiProfileData.isEmpty
                ? NPCWikiProfile()
                : PersistenceJSONCodec.decode(NPCWikiProfile.self, from: r.wikiProfileData, fallback: NPCWikiProfile()),
            createdAt: r.createdAt,
            updatedAt: r.updatedAt
        )
    }

    public static func apply(_ domain: NPC, to r: NPCRecord, campaign: CampaignRecord?) {
        r.id = domain.id
        r.campaignId = domain.campaignId
        r.campaign = campaign
        r.name = domain.name
        r.titleOrRole = domain.titleOrRole
        r.speciesOrOrigin = domain.speciesOrOrigin
        r.factionId = domain.factionId
        r.homeLocationId = domain.homeLocationId
        r.dispositionRaw = domain.disposition.rawValue
        r.vitalStatusRaw = domain.vitalStatus.rawValue
        r.appearanceSummary = domain.appearanceSummary
        r.voiceAndMannerisms = domain.voiceAndMannerisms
        r.publicGoals = domain.publicGoals
        r.secretAgenda = domain.secretAgenda
        r.combatArmorClass = domain.combatArmorClass
        r.combatMaxHP = domain.combatMaxHP
        r.quickStatNotes = domain.quickStatNotes
        r.tagsData = PersistenceJSONCodec.encode(domain.tags)
        r.emblemRaw = domain.emblem.rawValue
        r.isRevealedToPlayers = domain.isRevealedToPlayers
        r.isSample = domain.isSample
        r.wikiProfileData = PersistenceJSONCodec.encode(domain.wikiProfile)
        r.createdAt = domain.createdAt
        r.updatedAt = domain.updatedAt
    }

    // MARK: - Location

    public static func toDomain(_ r: LocationRecord) -> Location {
        Location(
            id: r.id,
            campaignId: r.campaignId,
            parentLocationId: r.parentLocationId,
            name: r.name,
            scale: LocationScale(rawValue: r.scaleRaw) ?? .settlement,
            regionSubtitle: r.regionSubtitle,
            summary: r.summary,
            sensoryAtmosphere: r.sensoryAtmosphere,
            gmSecrets: r.gmSecrets,
            hazardRating: r.hazardRating,
            isExplored: r.isExplored,
            controllingFactionId: r.controllingFactionId,
            mapCoordinateX: r.mapCoordinateX,
            mapCoordinateY: r.mapCoordinateY,
            mapLayerKey: r.mapLayerKey,
            tags: PersistenceJSONCodec.decode([String].self, from: r.tagsData, fallback: []),
            emblem: ArcaneEmblem(rawValue: r.emblemRaw) ?? .lighthouse,
            isSample: r.isSample,
            wikiProfile: r.wikiProfileData.isEmpty
                ? LocationWikiProfile()
                : PersistenceJSONCodec.decode(LocationWikiProfile.self, from: r.wikiProfileData, fallback: LocationWikiProfile()),
            createdAt: r.createdAt,
            updatedAt: r.updatedAt
        )
    }

    public static func apply(_ domain: Location, to r: LocationRecord, campaign: CampaignRecord?) {
        r.id = domain.id
        r.campaignId = domain.campaignId
        r.campaign = campaign
        r.parentLocationId = domain.parentLocationId
        r.name = domain.name
        r.scaleRaw = domain.scale.rawValue
        r.regionSubtitle = domain.regionSubtitle
        r.summary = domain.summary
        r.sensoryAtmosphere = domain.sensoryAtmosphere
        r.gmSecrets = domain.gmSecrets
        r.hazardRating = domain.hazardRating
        r.isExplored = domain.isExplored
        r.controllingFactionId = domain.controllingFactionId
        r.mapCoordinateX = domain.mapCoordinateX
        r.mapCoordinateY = domain.mapCoordinateY
        r.mapLayerKey = domain.mapLayerKey
        r.tagsData = PersistenceJSONCodec.encode(domain.tags)
        r.emblemRaw = domain.emblem.rawValue
        r.isSample = domain.isSample
        r.wikiProfileData = PersistenceJSONCodec.encode(domain.wikiProfile)
        r.createdAt = domain.createdAt
        r.updatedAt = domain.updatedAt
    }

    // MARK: - Quest

    public static func toDomain(_ r: QuestRecord) -> Quest {
        Quest(
            id: r.id,
            campaignId: r.campaignId,
            title: r.title,
            category: QuestCategory(rawValue: r.categoryRaw) ?? .mainChronicle,
            status: QuestStatus(rawValue: r.statusRaw) ?? .active,
            priority: QuestPriority(rawValue: r.priorityRaw) ?? .normal,
            giverNPCId: r.giverNPCId,
            primaryLocationId: r.primaryLocationId,
            summary: r.summary,
            objectives: PersistenceJSONCodec.decode([QuestObjective].self, from: r.objectivesData, fallback: []),
            rewardSummary: r.rewardSummary,
            failureConsequence: r.failureConsequence,
            gmTwistNotes: r.gmTwistNotes,
            sessionStartedNumber: r.sessionStartedNumber,
            sessionResolvedNumber: r.sessionResolvedNumber,
            tags: PersistenceJSONCodec.decode([String].self, from: r.tagsData, fallback: []),
            isSample: r.isSample,
            wikiProfile: r.wikiProfileData.isEmpty
                ? QuestWikiProfile()
                : PersistenceJSONCodec.decode(QuestWikiProfile.self, from: r.wikiProfileData, fallback: QuestWikiProfile()),
            createdAt: r.createdAt,
            updatedAt: r.updatedAt
        )
    }

    public static func apply(_ domain: Quest, to r: QuestRecord, campaign: CampaignRecord?) {
        r.id = domain.id
        r.campaignId = domain.campaignId
        r.campaign = campaign
        r.title = domain.title
        r.categoryRaw = domain.category.rawValue
        r.statusRaw = domain.status.rawValue
        r.priorityRaw = domain.priority.rawValue
        r.giverNPCId = domain.giverNPCId
        r.primaryLocationId = domain.primaryLocationId
        r.summary = domain.summary
        r.objectivesData = PersistenceJSONCodec.encode(domain.objectives)
        r.rewardSummary = domain.rewardSummary
        r.failureConsequence = domain.failureConsequence
        r.gmTwistNotes = domain.gmTwistNotes
        r.sessionStartedNumber = domain.sessionStartedNumber
        r.sessionResolvedNumber = domain.sessionResolvedNumber
        r.tagsData = PersistenceJSONCodec.encode(domain.tags)
        r.isSample = domain.isSample
        r.wikiProfileData = PersistenceJSONCodec.encode(domain.wikiProfile)
        r.createdAt = domain.createdAt
        r.updatedAt = domain.updatedAt
    }

    // MARK: - Item

    public static func toDomain(_ r: ItemRecord) -> Item {
        Item(
            id: r.id,
            campaignId: r.campaignId,
            ownerCharacterId: r.ownerCharacterId,
            ownerNPCId: r.ownerNPCId,
            storedLocationId: r.storedLocationId,
            name: r.name,
            category: ItemCategory(rawValue: r.categoryRaw) ?? .arcaneRelic,
            rarity: ItemRarity(rawValue: r.rarityRaw) ?? .uncommon,
            quantity: r.quantity,
            weightUnit: r.weightUnit,
            valueDescription: r.valueDescription,
            requiresAttunement: r.requiresAttunement,
            isAttuned: r.isAttuned,
            chargesCurrent: r.chargesCurrent,
            chargesMax: r.chargesMax,
            mechanicsSummary: r.mechanicsSummary,
            loreDescription: r.loreDescription,
            gmHiddenProperties: r.gmHiddenProperties,
            isIdentified: r.isIdentified,
            tags: PersistenceJSONCodec.decode([String].self, from: r.tagsData, fallback: []),
            isSample: r.isSample,
            wikiProfile: r.wikiProfileData.isEmpty
                ? ItemWikiProfile()
                : PersistenceJSONCodec.decode(ItemWikiProfile.self, from: r.wikiProfileData, fallback: ItemWikiProfile()),
            createdAt: r.createdAt,
            updatedAt: r.updatedAt
        )
    }

    public static func apply(_ domain: Item, to r: ItemRecord, campaign: CampaignRecord?) {
        r.id = domain.id
        r.campaignId = domain.campaignId
        r.campaign = campaign
        r.ownerCharacterId = domain.ownerCharacterId
        r.ownerNPCId = domain.ownerNPCId
        r.storedLocationId = domain.storedLocationId
        r.name = domain.name
        r.categoryRaw = domain.category.rawValue
        r.rarityRaw = domain.rarity.rawValue
        r.quantity = domain.quantity
        r.weightUnit = domain.weightUnit
        r.valueDescription = domain.valueDescription
        r.requiresAttunement = domain.requiresAttunement
        r.isAttuned = domain.isAttuned
        r.chargesCurrent = domain.chargesCurrent
        r.chargesMax = domain.chargesMax
        r.mechanicsSummary = domain.mechanicsSummary
        r.loreDescription = domain.loreDescription
        r.gmHiddenProperties = domain.gmHiddenProperties
        r.isIdentified = domain.isIdentified
        r.tagsData = PersistenceJSONCodec.encode(domain.tags)
        r.isSample = domain.isSample
        r.wikiProfileData = PersistenceJSONCodec.encode(domain.wikiProfile)
        r.createdAt = domain.createdAt
        r.updatedAt = domain.updatedAt
    }

    // MARK: - Faction

    public static func toDomain(_ r: FactionRecord) -> Faction {
        Faction(
            id: r.id,
            campaignId: r.campaignId,
            name: r.name,
            motto: r.motto,
            emblem: ArcaneEmblem(rawValue: r.emblemRaw) ?? .anchorShield,
            influenceTier: r.influenceTier,
            reputationScore: r.reputationScore,
            headquartersLocationId: r.headquartersLocationId,
            leaderNPCId: r.leaderNPCId,
            publicAgenda: r.publicAgenda,
            hiddenAgenda: r.hiddenAgenda,
            allyFactionIds: PersistenceJSONCodec.decode([UUID].self, from: r.allyFactionIdsData, fallback: []),
            rivalFactionIds: PersistenceJSONCodec.decode([UUID].self, from: r.rivalFactionIdsData, fallback: []),
            tags: PersistenceJSONCodec.decode([String].self, from: r.tagsData, fallback: []),
            isSample: r.isSample,
            wikiProfile: r.wikiProfileData.isEmpty
                ? FactionWikiProfile()
                : PersistenceJSONCodec.decode(FactionWikiProfile.self, from: r.wikiProfileData, fallback: FactionWikiProfile()),
            createdAt: r.createdAt,
            updatedAt: r.updatedAt
        )
    }

    public static func apply(_ domain: Faction, to r: FactionRecord, campaign: CampaignRecord?) {
        r.id = domain.id
        r.campaignId = domain.campaignId
        r.campaign = campaign
        r.name = domain.name
        r.motto = domain.motto
        r.emblemRaw = domain.emblem.rawValue
        r.influenceTier = domain.influenceTier
        r.reputationScore = domain.reputationScore
        r.headquartersLocationId = domain.headquartersLocationId
        r.leaderNPCId = domain.leaderNPCId
        r.publicAgenda = domain.publicAgenda
        r.hiddenAgenda = domain.hiddenAgenda
        r.allyFactionIdsData = PersistenceJSONCodec.encode(domain.allyFactionIds)
        r.rivalFactionIdsData = PersistenceJSONCodec.encode(domain.rivalFactionIds)
        r.tagsData = PersistenceJSONCodec.encode(domain.tags)
        r.isSample = domain.isSample
        r.wikiProfileData = PersistenceJSONCodec.encode(domain.wikiProfile)
        r.createdAt = domain.createdAt
        r.updatedAt = domain.updatedAt
    }

    // MARK: - ChronicleEvent & WikiVisitRecord

    public static func toDomain(_ r: ChronicleEventRecord) -> ChronicleEvent {
        ChronicleEvent(
            id: r.id,
            campaignId: r.campaignId,
            title: r.title,
            summary: r.summary,
            category: ChronicleEventCategory(rawValue: r.categoryRaw) ?? .sessionRecap,
            source: ChronicleEventSource(rawValue: r.sourceRaw) ?? .manual,
            inGameDate: InGameCalendarDate(year: r.inGameYear, monthIndex: r.inGameMonthIndex, day: r.inGameDay),
            inGameDateLabel: r.inGameDateLabel,
            sessionNumber: r.sessionNumber,
            linkedSessionId: r.linkedSessionId,
            linkedEncounterId: r.linkedEncounterId,
            linkedEntityIds: PersistenceJSONCodec.decode([UUID].self, from: r.linkedEntityIdsData, fallback: []),
            gmSecretNote: r.gmSecretNote,
            isPinnedMilestone: r.isPinnedMilestone,
            isRevealedToPlayers: r.isRevealedToPlayers,
            tags: PersistenceJSONCodec.decode([String].self, from: r.tagsData, fallback: []),
            isSample: r.isSample,
            createdAt: r.createdAt,
            updatedAt: r.updatedAt
        )
    }

    public static func apply(_ domain: ChronicleEvent, to r: ChronicleEventRecord, campaign: CampaignRecord?) {
        r.id = domain.id
        r.campaignId = domain.campaignId
        r.campaign = campaign
        r.title = domain.title
        r.summary = domain.summary
        r.categoryRaw = domain.category.rawValue
        r.sourceRaw = domain.source.rawValue
        r.inGameYear = domain.inGameDate.year
        r.inGameMonthIndex = domain.inGameDate.monthIndex
        r.inGameDay = domain.inGameDate.day
        r.inGameDateLabel = domain.inGameDateLabel
        r.sessionNumber = domain.sessionNumber
        r.linkedSessionId = domain.linkedSessionId
        r.linkedEncounterId = domain.linkedEncounterId
        r.linkedEntityIdsData = PersistenceJSONCodec.encode(domain.linkedEntityIds)
        r.gmSecretNote = domain.gmSecretNote
        r.isPinnedMilestone = domain.isPinnedMilestone
        r.isRevealedToPlayers = domain.isRevealedToPlayers
        r.tagsData = PersistenceJSONCodec.encode(domain.tags)
        r.isSample = domain.isSample
        r.createdAt = domain.createdAt
        r.updatedAt = domain.updatedAt
    }

    public static func toDomain(_ r: WikiVisitRecordModel) -> WikiVisitRecord {
        WikiVisitRecord(
            id: r.id,
            campaignId: r.campaignId,
            entityId: r.entityId,
            kind: WikiEntityKind(rawValue: r.kindRaw) ?? .npc,
            title: r.title,
            subtitle: r.subtitle,
            visitedAt: r.visitedAt
        )
    }

    public static func apply(_ domain: WikiVisitRecord, to r: WikiVisitRecordModel) {
        r.id = domain.id
        r.campaignId = domain.campaignId
        r.entityId = domain.entityId
        r.kindRaw = domain.kind.rawValue
        r.title = domain.title
        r.subtitle = domain.subtitle
        r.visitedAt = domain.visitedAt
    }

    // MARK: - DiceRoll

    public static func toDomain(_ r: DiceRollRecord) -> DiceRoll {
        DiceRoll(
            id: r.id,
            campaignId: r.campaignId,
            sessionId: r.sessionId,
            characterId: r.characterId,
            rollerName: r.rollerName,
            label: r.label,
            expression: r.expression,
            mode: RollMode(rawValue: r.modeRaw) ?? .normal,
            outcomes: PersistenceJSONCodec.decode([DieOutcome].self, from: r.outcomesData, fallback: []),
            modifier: r.modifier,
            totalResult: r.totalResult,
            isCriticalSuccess: r.isCriticalSuccess,
            isCriticalFailure: r.isCriticalFailure,
            isPrivateToGM: r.isPrivateToGM,
            rolledAt: r.rolledAt,
            sceneTag: r.sceneTag,
            modifierBreakdown: PersistenceJSONCodec.decode([DiceModifierTrace].self, from: r.modifierBreakdownData, fallback: []),
            presetId: r.presetId,
            encounterId: r.encounterId,
            dieMaterial: DiceMaterialKind(rawValue: r.dieMaterialRaw) ?? .brassInlaid
        )
    }

    public static func apply(_ domain: DiceRoll, to r: DiceRollRecord) {
        r.id = domain.id
        r.campaignId = domain.campaignId
        r.sessionId = domain.sessionId
        r.characterId = domain.characterId
        r.rollerName = domain.rollerName
        r.label = domain.label
        r.expression = domain.expression
        r.modeRaw = domain.mode.rawValue
        r.outcomesData = PersistenceJSONCodec.encode(domain.outcomes)
        r.modifier = domain.modifier
        r.totalResult = domain.totalResult
        r.isCriticalSuccess = domain.isCriticalSuccess
        r.isCriticalFailure = domain.isCriticalFailure
        r.isPrivateToGM = domain.isPrivateToGM
        r.rolledAt = domain.rolledAt
        r.sceneTag = domain.sceneTag
        r.modifierBreakdownData = PersistenceJSONCodec.encode(domain.modifierBreakdown)
        r.presetId = domain.presetId
        r.encounterId = domain.encounterId
        r.dieMaterialRaw = domain.dieMaterial.rawValue
    }

    // MARK: - DicePreset

    public static func toDomain(_ r: DicePresetRecord) -> DicePreset {
        DicePreset(
            id: r.id,
            title: r.title,
            subtitle: r.subtitle,
            expression: r.expression,
            defaultMode: RollMode(rawValue: r.defaultModeRaw) ?? .normal,
            category: DicePresetCategory(rawValue: r.categoryRaw) ?? .custom,
            modifierTraces: PersistenceJSONCodec.decode([DiceModifierTrace].self, from: r.modifierTracesData, fallback: []),
            sceneTag: r.sceneTag,
            isFavorite: r.isFavorite,
            isBuiltIn: r.isBuiltIn,
            sortOrder: r.sortOrder,
            createdAt: r.createdAt,
            updatedAt: r.updatedAt
        )
    }

    public static func apply(_ domain: DicePreset, to r: DicePresetRecord) {
        r.id = domain.id
        r.title = domain.title
        r.subtitle = domain.subtitle
        r.expression = domain.expression
        r.defaultModeRaw = domain.defaultMode.rawValue
        r.categoryRaw = domain.category.rawValue
        r.modifierTracesData = PersistenceJSONCodec.encode(domain.modifierTraces)
        r.sceneTag = domain.sceneTag
        r.isFavorite = domain.isFavorite
        r.isBuiltIn = domain.isBuiltIn
        r.sortOrder = domain.sortOrder
        r.createdAt = domain.createdAt
        r.updatedAt = domain.updatedAt
    }

    // MARK: - CombatEncounter & CombatantEntry

    public static func toDomain(_ r: CombatantEntryRecord) -> CombatantEntry {
        let meta = PersistenceJSONCodec.decode(CombatantMetadata.self, from: r.combatantMetaData, fallback: CombatantMetadata())
        return CombatantEntry(
            id: r.id,
            encounterId: r.encounterId,
            linkedCharacterId: r.linkedCharacterId,
            linkedNPCId: r.linkedNPCId,
            displayName: r.displayName,
            side: CombatantSide(rawValue: r.sideRaw) ?? .enemy,
            initiativeScore: r.initiativeScore,
            tieBreakerBonus: r.tieBreakerBonus,
            currentHP: r.currentHP,
            maxHP: r.maxHP,
            temporaryHP: r.temporaryHP,
            armorClass: r.armorClass,
            conditions: PersistenceJSONCodec.decode([CombatCondition].self, from: r.conditionsData, fallback: []),
            isConcentrating: r.isConcentrating,
            isHiddenFromPlayers: r.isHiddenFromPlayers,
            hasActedThisRound: r.hasActedThisRound,
            notes: r.notes,
            templateId: meta.templateId,
            concentrationSpellName: meta.concentrationSpellName,
            deathSaveSuccesses: meta.deathSaveSuccesses,
            deathSaveFailures: meta.deathSaveFailures,
            isStabilized: meta.isStabilized,
            damageProfile: meta.damageProfile,
            legendaryResistancesCurrent: meta.legendaryResistancesCurrent,
            legendaryResistancesMax: meta.legendaryResistancesMax,
            legendaryActionsCurrent: meta.legendaryActionsCurrent,
            legendaryActionsMax: meta.legendaryActionsMax,
            sortOrderOverride: meta.sortOrderOverride,
            turnDurationSecondsAccumulated: meta.turnDurationSecondsAccumulated
        )
    }

    public static func apply(_ domain: CombatantEntry, to r: CombatantEntryRecord, encounter: CombatEncounterRecord?) {
        r.id = domain.id
        r.encounterId = domain.encounterId
        r.encounter = encounter
        r.linkedCharacterId = domain.linkedCharacterId
        r.linkedNPCId = domain.linkedNPCId
        r.displayName = domain.displayName
        r.sideRaw = domain.side.rawValue
        r.initiativeScore = domain.initiativeScore
        r.tieBreakerBonus = domain.tieBreakerBonus
        r.currentHP = domain.currentHP
        r.maxHP = domain.maxHP
        r.temporaryHP = domain.temporaryHP
        r.armorClass = domain.armorClass
        r.conditionsData = PersistenceJSONCodec.encode(domain.conditions)
        r.isConcentrating = domain.isConcentrating
        r.isHiddenFromPlayers = domain.isHiddenFromPlayers
        r.hasActedThisRound = domain.hasActedThisRound
        r.notes = domain.notes
        let meta = CombatantMetadata(
            templateId: domain.templateId,
            concentrationSpellName: domain.concentrationSpellName,
            deathSaveSuccesses: domain.deathSaveSuccesses,
            deathSaveFailures: domain.deathSaveFailures,
            isStabilized: domain.isStabilized,
            damageProfile: domain.damageProfile,
            legendaryResistancesCurrent: domain.legendaryResistancesCurrent,
            legendaryResistancesMax: domain.legendaryResistancesMax,
            legendaryActionsCurrent: domain.legendaryActionsCurrent,
            legendaryActionsMax: domain.legendaryActionsMax,
            sortOrderOverride: domain.sortOrderOverride,
            turnDurationSecondsAccumulated: domain.turnDurationSecondsAccumulated
        )
        r.combatantMetaData = PersistenceJSONCodec.encode(meta)
    }

    public static func toDomain(_ r: CombatEncounterRecord) -> CombatEncounter {
        let combatants = (r.combatants ?? []).map { toDomain($0) }
        let status = EncounterStatus(rawValue: r.statusRaw) ?? .preparing
        let defaultPhase: CombatStatePhase = switch status {
        case .preparing: .idle
        case .active, .paused: .turnActive
        case .resolved: .concluded
        }
        let meta = PersistenceJSONCodec.decode(
            EncounterMetadata.self,
            from: r.encounterMetaData,
            fallback: EncounterMetadata(phase: defaultPhase)
        )
        return CombatEncounter(
            id: r.id,
            campaignId: r.campaignId,
            sessionId: r.sessionId,
            title: r.title,
            locationId: r.locationId,
            status: status,
            currentRound: r.currentRound,
            activeTurnIndex: r.activeTurnIndex,
            environmentNotes: r.environmentNotes,
            combatants: combatants,
            createdAt: r.createdAt,
            updatedAt: r.updatedAt,
            phase: meta.phase,
            combatLog: meta.combatLog,
            turnTimerEnabled: meta.turnTimerEnabled,
            turnTimerLimitSeconds: meta.turnTimerLimitSeconds,
            syncedSessionId: meta.syncedSessionId,
            difficultyRating: meta.difficultyRating
        )
    }
}
