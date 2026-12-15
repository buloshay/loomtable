//
//  CharacterBuilderViewModel.swift
//  LoomTable
//
//  【职责说明】：驱动「织局 LoomTable」8 步式完整角色卡构建工作台的全部业务逻辑、策略切换、先决校验与可撤销持久化提交。
//  【设计模式】：MVVM ViewModel + 策略消费端 + 命令构建器。
//  【设计原则】：遵循单一职责原则 (SRP)、依赖倒置原则 (DIP) 与迪米特法则 (LoD)。
//

import Foundation
import Observation

/// 【职责说明】：角色卡构建工作台 8 步流程枚举。
/// 【设计模式】：流程索引枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum CharacterBuilderStep: Int, CaseIterable, Identifiable, Sendable {
    case identityAndArchetype = 0
    case attributes = 1
    case skillsAndSaves = 2
    case feats = 3
    case equipment = 4
    case spellbook = 5
    case heraldryAndBio = 6
    case reviewAndCommit = 7

    public var id: Int { rawValue }

    public var shortTitle: String {
        switch self {
        case .identityAndArchetype: return "身份职业"
        case .attributes: return "属性锻造"
        case .skillsAndSaves: return "技能豁免"
        case .feats: return "专长天赋"
        case .equipment: return "装备行囊"
        case .spellbook: return "法术典籍"
        case .heraldryAndBio: return "纹章传记"
        case .reviewAndCommit: return "体检入档"
        }
    }

    public static var allTitles: [String] {
        allCases.map(\.shortTitle)
    }
}

/// 【职责说明】：全功能角色构建工作台 ViewModel，支撑新建锻造与既有角色深度修订。
/// 【设计模式】：MVVM ViewModel。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
@Observable
public final class CharacterBuilderViewModel {
    private let container: AppContainer
    private let originalCharacter: Character?

    // 步骤导航
    public var currentStep: Int = 0

    // 基础身份与战役归属
    public private(set) var availableCampaigns: [Campaign] = []
    public var selectedCampaignId: UUID?
    public var name: String
    public var epithet: String
    public var playerName: String
    public var isPlayerCharacter: Bool
    public var rulesetKind: RulesetKind
    public var ancestryOrOrigin: String
    public var archetypeTemplateId: String?
    public var archetypeOrClass: String
    public var subclassOrSpecialty: String
    public var background: String
    public var ethos: String
    public var levelOrTier: Int
    public var experiencePoints: Int

    // 生命与核心战斗参数
    public var maxHP: Int
    public var currentHP: Int
    public var temporaryHP: Int
    public var armorOrDefense: Int
    public var initiativeBonus: Int
    public var speedOrMobility: Int
    public var willpowerCurrent: Int
    public var willpowerMax: Int

    // 属性与生成模式
    public var attributeMethod: AttributeGenerationMethod = .standardArray
    public var attributes: [AttributeEntry]
    public var rollBreakdowns: [AttributeRollBreakdown] = []
    public var swapSelectionIndex: Int? = nil
    public var lastGeneratedAttributeRoll: DiceRoll? = nil

    // 技能、豁免与熟练
    public var skills: [SkillEntry]
    public var savingThrows: [SavingThrowEntry]
    public var proficiencies: CharacterProficiencies
    public var customSkillDraft: String = ""
    public var customLanguageDraft: String = ""
    public var customToolDraft: String = ""

    // 专长与特性
    public var selectedFeats: [SelectedFeatRecord]
    public var traits: [TraitEntry]
    public var resourcePools: [ResourcePool]
    public var featCategoryFilter: FeatCategory? = nil
    public var featSearchQuery: String = ""

    // 装备与行囊
    public var equipmentItems: [CharacterEquipmentEntry]
    public var equipmentSummary: String
    public var equipmentSlotFilter: EquipmentSlotKind? = nil
    public var equipmentSearchQuery: String = ""

    // 法术书
    public var spellbook: CharacterSpellbook
    public var spellCircleFilter: Int? = nil
    public var spellSchoolFilter: SpellSchool? = nil
    public var spellSearchQuery: String = ""
    public var onlyArchetypeRecommendedSpells: Bool = false

    // 纹章与传记
    public var portraitSigil: ArcaneEmblem
    public var accentHex: String
    public var heraldry: CharacterHeraldryConfig
    public var selectedCultureOrigin: CulturalNameOrigin = .mistHarbor
    public var backstory: String
    public var personalityTraits: String
    public var ideals: String
    public var bonds: String
    public var flaws: String

    // 生命骰与历史
    public var vitality: CharacterVitalityProfile
    public var levelUpHistory: [LevelUpHistoryEntry]

    // 校验错误
    public var nameError: String? = nil

    public var isEditing: Bool { originalCharacter != nil }

    public init(
        container: AppContainer,
        editing character: Character? = nil,
        defaultCampaignId: UUID? = nil,
        defaultRuleset: RulesetKind? = nil
    ) {
        self.container = container
        self.originalCharacter = character
        self.availableCampaigns = (try? container.campaignRepository.fetchAllCampaigns()) ?? []

        if let character {
            self.selectedCampaignId = character.campaignId
            self.name = character.name
            self.epithet = character.epithet
            self.playerName = character.playerName
            self.isPlayerCharacter = character.isPlayerCharacter
            self.rulesetKind = character.rulesetKind
            self.ancestryOrOrigin = character.ancestryOrOrigin
            self.archetypeTemplateId = character.archetypeTemplateId
            self.archetypeOrClass = character.archetypeOrClass
            self.subclassOrSpecialty = character.subclassOrSpecialty
            self.background = character.background
            self.ethos = character.ethos
            self.levelOrTier = character.levelOrTier
            self.experiencePoints = character.experiencePoints
            self.maxHP = character.maxHP
            self.currentHP = character.currentHP
            self.temporaryHP = character.temporaryHP
            self.armorOrDefense = character.armorOrDefense
            self.initiativeBonus = character.initiativeBonus
            self.speedOrMobility = character.speedOrMobility
            self.willpowerCurrent = character.willpowerCurrent
            self.willpowerMax = character.willpowerMax
            self.attributes = character.attributes
            self.skills = character.skills
            self.savingThrows = character.savingThrows.isEmpty
                ? CharacterCombatCalculator.defaultSavingThrows(for: character.attributes)
                : character.savingThrows
            self.proficiencies = character.proficiencies
            self.selectedFeats = character.selectedFeats
            self.traits = character.traits
            self.resourcePools = character.resourcePools
            self.equipmentItems = character.equipmentItems
            self.equipmentSummary = character.equipmentSummary
            self.spellbook = character.spellbook
            self.portraitSigil = character.portraitSigil
            self.accentHex = character.accentHex
            self.heraldry = character.resolvedHeraldry
            self.backstory = character.backstory
            self.personalityTraits = character.personalityTraits
            self.ideals = character.ideals
            self.bonds = character.bonds
            self.flaws = character.flaws
            self.vitality = character.vitality
            self.levelUpHistory = character.levelUpHistory
        } else {
            let resolvedKind = defaultRuleset ?? container.preferencesStore.preferredDefaultRuleset
            let strategy = container.rulesetRegistry.strategy(for: resolvedKind)
            let defaultAttrs = strategy.defaultAttributes()
            self.selectedCampaignId = defaultCampaignId
            self.name = ""
            self.epithet = ""
            self.playerName = ""
            self.isPlayerCharacter = true
            self.rulesetKind = resolvedKind
            self.ancestryOrOrigin = "凡人"
            self.archetypeTemplateId = nil
            self.archetypeOrClass = "星图旅者"
            self.subclassOrSpecialty = ""
            self.background = ""
            self.ethos = "自由探索"
            self.levelOrTier = 1
            self.experiencePoints = 0
            self.maxHP = 12
            self.currentHP = 12
            self.temporaryHP = 0
            self.armorOrDefense = 12
            self.initiativeBonus = 2
            self.speedOrMobility = 30
            self.willpowerCurrent = 10
            self.willpowerMax = 10
            self.attributes = defaultAttrs
            self.skills = strategy.defaultSkills()
            self.savingThrows = CharacterCombatCalculator.defaultSavingThrows(for: defaultAttrs)
            self.proficiencies = CharacterProficiencies()
            self.selectedFeats = []
            self.traits = []
            self.resourcePools = strategy.defaultResourcePools()
            self.equipmentItems = []
            self.equipmentSummary = ""
            self.spellbook = CharacterSpellbook()
            self.portraitSigil = .ravenQuill
            self.accentHex = "#C89B54"
            self.heraldry = CharacterHeraldryConfig(coreEmblem: .ravenQuill, primaryHex: "#C89B54")
            self.backstory = ""
            self.personalityTraits = ""
            self.ideals = ""
            self.bonds = ""
            self.flaws = ""
            self.vitality = CharacterVitalityProfile()
            self.levelUpHistory = []
        }
    }

    // MARK: - 策略与派生计算视图属性

    public var currentStrategy: any IRulesetStrategy {
        container.rulesetRegistry.strategy(for: rulesetKind)
    }

    public var selectedBlueprint: ArchetypeClassBlueprint? {
        ArchetypeCatalog.blueprint(id: archetypeTemplateId)
            ?? ArchetypeCatalog.blueprint(matchingClassName: archetypeOrClass)
    }

    public var draftCharacterSnapshot: Character {
        let now = Date()
        return Character(
            id: originalCharacter?.id ?? UUID(),
            campaignId: selectedCampaignId,
            name: name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "草稿角色" : name,
            epithet: epithet,
            playerName: playerName,
            isPlayerCharacter: isPlayerCharacter,
            rulesetKind: rulesetKind,
            ancestryOrOrigin: ancestryOrOrigin,
            archetypeOrClass: archetypeOrClass,
            subclassOrSpecialty: subclassOrSpecialty,
            background: background,
            ethos: ethos,
            levelOrTier: levelOrTier,
            experiencePoints: experiencePoints,
            attributes: attributes,
            maxHP: max(1, maxHP),
            currentHP: max(0, min(currentHP, max(1, maxHP))),
            temporaryHP: max(0, temporaryHP),
            armorOrDefense: max(0, armorOrDefense),
            initiativeBonus: initiativeBonus,
            speedOrMobility: max(0, speedOrMobility),
            willpowerCurrent: willpowerCurrent,
            willpowerMax: willpowerMax,
            resourcePools: resourcePools,
            skills: skills,
            traits: traits,
            equipmentSummary: equipmentSummary,
            backstory: backstory,
            personalityTraits: personalityTraits,
            ideals: ideals,
            bonds: bonds,
            flaws: flaws,
            portraitSigil: portraitSigil,
            accentHex: accentHex,
            isArchived: originalCharacter?.isArchived ?? false,
            isSample: originalCharacter?.isSample ?? false,
            archetypeTemplateId: archetypeTemplateId,
            savingThrows: savingThrows,
            proficiencies: proficiencies,
            selectedFeats: selectedFeats,
            equipmentItems: equipmentItems,
            spellbook: spellbook,
            vitality: vitality,
            heraldry: heraldry,
            levelUpHistory: levelUpHistory,
            createdAt: originalCharacter?.createdAt ?? now,
            updatedAt: now
        )
    }

    public var acBreakdown: ArmorClassBreakdown {
        CharacterCombatCalculator.calculateArmorClass(for: draftCharacterSnapshot, strategy: currentStrategy)
    }

    public var encumbranceReport: EncumbranceReport {
        CharacterCombatCalculator.calculateEncumbrance(for: draftCharacterSnapshot)
    }

    public var derivedAttacks: [DerivedAttackProfile] {
        CharacterCombatCalculator.deriveWeaponAttacks(for: draftCharacterSnapshot, strategy: currentStrategy)
    }

    public var computedSkills: [ComputedCheckBreakdown] {
        CharacterCombatCalculator.computeSkills(for: draftCharacterSnapshot, strategy: currentStrategy)
    }

    public var computedSavingThrows: [ComputedCheckBreakdown] {
        CharacterCombatCalculator.computeSavingThrows(for: draftCharacterSnapshot, strategy: currentStrategy)
    }

    public var passiveScores: (perception: Int, insight: Int) {
        CharacterCombatCalculator.passiveScores(for: draftCharacterSnapshot, strategy: currentStrategy)
    }

    public var skillQuotaValidation: SkillQuotaValidation {
        CharacterCombatCalculator.validateSkillQuota(skills: skills, blueprint: selectedBlueprint)
    }

    public var spellPreparationValidation: (isValid: Bool, count: Int, limit: Int, message: String) {
        SpellcastingEngine.validatePreparation(
            for: draftCharacterSnapshot,
            blueprint: selectedBlueprint,
            strategy: currentStrategy
        )
    }

    public var spellcastingMetrics: (saveDC: Int, spellAttackBonus: Int)? {
        CharacterCombatCalculator.spellcastingMetrics(for: draftCharacterSnapshot, strategy: currentStrategy)
    }

    // MARK: - 1. 身份、随机名称与职业模板应用

    /// 【业务意图】：一键按文化圈随机生成原创姓名、称号、出身与搭配纹章。
    public func generateRandomIdentity(origin: CulturalNameOrigin? = nil) {
        let chosenOrigin = origin ?? selectedCultureOrigin
        let proposal = OriginalNameGenerator.generateIdentity(origin: chosenOrigin)
        name = proposal.fullName
        nameError = nil
        if epithet.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isEditing == false {
            epithet = proposal.epithet
        }
        ancestryOrOrigin = proposal.ancestryLabel
        heraldry = proposal.heraldry
        portraitSigil = proposal.heraldry.coreEmblem
        accentHex = proposal.heraldry.primaryHex
        container.sensoryDispatcher.dispatch(.quillStroke)
    }

    /// 【业务意图】：一键套用原创血统/出身蓝图，灌入基础速度、血统特质与通晓语言。
    public func applyAncestryBlueprint(_ ancestry: AncestryBlueprint) {
        ancestryOrOrigin = ancestry.title
        speedOrMobility = ancestry.baseSpeed
        for lang in ancestry.grantedLanguages where !proficiencies.languages.contains(lang) {
            proficiencies.languages.append(lang)
        }
        for trait in ancestry.traits where !traits.contains(where: { $0.title == trait.title }) {
            traits.append(trait)
        }
        container.sensoryDispatcher.dispatch(.parchmentTurn)
    }

    /// 【业务意图】：一键套用原创社会背景蓝图，灌入背景名称、背景特长、工具/语言熟练及人物性格钩子。
    public func applyBackgroundBlueprint(_ bg: BackgroundBlueprint) {
        background = bg.title
        for tool in bg.grantedTools where !proficiencies.toolProficiencies.contains(tool) {
            proficiencies.toolProficiencies.append(tool)
        }
        for lang in bg.grantedLanguages where !proficiencies.languages.contains(lang) {
            proficiencies.languages.append(lang)
        }
        for skillName in bg.grantedSkills {
            if let idx = skills.firstIndex(where: { $0.name == skillName }) {
                skills[idx].proficiencyRank = max(1, skills[idx].proficiencyRank)
            } else {
                let gov = guessGoverningAttribute(forSkillName: skillName, ruleset: rulesetKind)
                skills.append(SkillEntry(name: skillName, governingAttributeKey: gov, proficiencyRank: 1))
            }
        }
        if !traits.contains(where: { $0.title == bg.featureTrait.title }) {
            traits.append(bg.featureTrait)
        }
        if personalityTraits.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            personalityTraits = bg.samplePersonality
        }
        if ideals.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            ideals = bg.sampleIdeal
        }
        if bonds.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            bonds = bg.sampleBond
        }
        if flaws.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            flaws = bg.sampleFlaw
        }
        container.sensoryDispatcher.dispatch(.quillStroke)
    }

    /// 【业务意图】：在新建模式下切换规则流派时重置属性、技能与豁免模板。
    public func changeRuleset(to newKind: RulesetKind) {
        guard rulesetKind != newKind else { return }
        rulesetKind = newKind
        container.sensoryDispatcher.dispatch(.brassLatch)
        if !isEditing {
            let st = container.rulesetRegistry.strategy(for: newKind)
            let attrs = st.defaultAttributes()
            attributes = attrs
            skills = st.defaultSkills()
            savingThrows = CharacterCombatCalculator.defaultSavingThrows(for: attrs)
            resourcePools = st.defaultResourcePools()
            rollBreakdowns = []
            swapSelectionIndex = nil
        }
    }

    /// 【业务意图】：一键套用 14 套原创职业成长蓝图中的任意一套，完整灌入职业特性、豁免、熟练、起始装备与法术书。
    public func applyArchetypeBlueprint(_ blueprint: ArchetypeClassBlueprint) {
        container.sensoryDispatcher.dispatch(.diceClatter)
        rulesetKind = blueprint.preferredRuleset
        archetypeTemplateId = blueprint.id
        archetypeOrClass = blueprint.title
        ancestryOrOrigin = blueprint.ancestrySuggestion
        speedOrMobility = blueprint.baseSpeed
        portraitSigil = blueprint.sigil
        accentHex = blueprint.accentHex
        heraldry.coreEmblem = blueprint.sigil
        heraldry.shieldStyle = blueprint.shieldStyle
        heraldry.primaryHex = blueprint.accentHex

        let strategy = container.rulesetRegistry.strategy(for: blueprint.preferredRuleset)
        let baseAttrs = strategy.defaultAttributes()
        if attributeMethod == .standardArray {
            attributes = StandardArrayAttributeStrategy(rulesetKind: blueprint.preferredRuleset)
                .recommendedAssignment(for: baseAttrs, primaryKeys: blueprint.primaryAttributeKeys)
        } else {
            attributes = baseAttrs.map { entry in
                var copy = entry
                copy.isPrimary = blueprint.primaryAttributeKeys.contains(entry.key)
                return copy
            }
        }

        // 豁免与熟练
        savingThrows = CharacterCombatCalculator.defaultSavingThrows(
            for: attributes,
            proficientKeys: blueprint.savingThrowKeys
        )
        proficiencies = CharacterProficiencies(
            armorProficiencies: blueprint.armorProficiencies,
            weaponProficiencies: blueprint.weaponProficiencies,
            toolProficiencies: blueprint.toolProficiencies,
            languages: blueprint.languages
        )

        // 技能合并职业推荐清单
        var mergedSkills = strategy.defaultSkills()
        for (idx, skillName) in blueprint.recommendedSkillNames.enumerated() {
            let govKey = guessGoverningAttribute(forSkillName: skillName, ruleset: blueprint.preferredRuleset)
            if let existingIdx = mergedSkills.firstIndex(where: { $0.name == skillName }) {
                if idx < blueprint.skillChoiceQuota {
                    mergedSkills[existingIdx].proficiencyRank = 1
                }
            } else {
                mergedSkills.append(SkillEntry(
                    name: skillName,
                    governingAttributeKey: govKey,
                    proficiencyRank: idx < blueprint.skillChoiceQuota ? 1 : 0
                ))
            }
        }
        skills = mergedSkills

        // 资源池与生命骰
        vitality.hitDieKind = blueprint.hitDie
        let row1 = blueprint.progressionRow(forLevel: levelOrTier)
        let resourceCap = max(1, row1?.classResourceMax ?? 2)
        resourcePools = [
            ResourcePool(
                name: blueprint.classResource.name,
                currentValue: resourceCap,
                maximumValue: resourceCap,
                recoveryCadence: blueprint.classResource.recoveryCadence
            )
        ]

        // 特性注入
        if let rowFeatures = row1?.features {
            traits = rowFeatures
        }

        // 起手装备包
        equipmentItems = EquipmentCatalog.makeStarterLoadout(fromIds: blueprint.starterEquipmentIds)
        equipmentSummary = blueprint.starterEquipmentSummary

        // 法术书初始化
        if blueprint.spellcastingKind != .none {
            let slots = SpellcastingEngine.synchronizedSlotPools(
                forLevel: levelOrTier,
                blueprint: blueprint,
                existingPools: []
            )
            let starterSpells = SpellCatalog.makeStarterSpells(fromIds: blueprint.starterSpellIds)
            spellbook = CharacterSpellbook(
                castingAttributeKey: blueprint.castingAttributeKey,
                castingStyleLabel: blueprint.spellcastingKind.displayName,
                recoversSlotsOnShortRest: blueprint.spellcastingKind == .pact,
                slotPools: slots,
                knownSpells: starterSpells
            )
        } else {
            spellbook = CharacterSpellbook()
        }

        // 生命值与派生防御计算
        let conMod = CharacterCombatCalculator.attributeModifier(for: "CON", in: draftCharacterSnapshot, strategy: strategy)
        let computedHP = max(1, blueprint.baseHPAtLevel1 + max(0, conMod))
        maxHP = computedHP
        currentHP = computedHP

        let synced = CharacterCombatCalculator.synchronizedCharacter(draftCharacterSnapshot, strategy: strategy)
        armorOrDefense = synced.armorOrDefense
        initiativeBonus = synced.initiativeBonus
    }

    private func guessGoverningAttribute(forSkillName name: String, ruleset: RulesetKind) -> String {
        if ruleset == .narrativeFreeform {
            if name.contains("言") { return "PRE" }
            if name.contains("推") { return "INS" }
            return "BLD"
        }
        if name.contains("运动") || name.contains("角力") { return "STR" }
        if name.contains("潜行") || name.contains("巧手") || name.contains("体操") { return "DEX" }
        if name.contains("奥秘") || name.contains("调查") || name.contains("历史") || name.contains("图书馆") { return "INT" }
        if name.contains("察觉") || name.contains("洞察") || name.contains("生存") || name.contains("医药") || name.contains("自然") || name.contains("宗教") || name.contains("侦查") { return "WIS" }
        return "CHA"
    }

    // MARK: - 2. 属性生成三方案控制

    public var pointBuyStrategy: PointBuyAttributeStrategy {
        PointBuyAttributeStrategy(rulesetKind: rulesetKind)
    }

    public func switchAttributeMethod(to method: AttributeGenerationMethod) {
        attributeMethod = method
        swapSelectionIndex = nil
        container.sensoryDispatcher.dispatch(.brassLatch)

        switch method {
        case .pointBuy:
            rollBreakdowns = []
            attributes = pointBuyStrategy.initialAttributes(from: attributes)
        case .standardArray:
            rollBreakdowns = []
            let primary = selectedBlueprint?.primaryAttributeKeys ?? Set(attributes.filter(\.isPrimary).map(\.key))
            attributes = StandardArrayAttributeStrategy(rulesetKind: rulesetKind)
                .recommendedAssignment(for: attributes, primaryKeys: primary)
        case .randomRoll4d6DropLowest:
            rollAllAttributes(dropLowest: true)
        case .randomRoll3d6:
            rollAllAttributes(dropLowest: false)
        }
        recomputeDerivedCombatStats()
    }

    public func incrementPointBuy(at index: Int) {
        guard pointBuyStrategy.canIncrement(at: index, in: attributes) else { return }
        let step = (rulesetKind == .eldritchMystery) ? 5 : 1
        attributes[index].score += step
        container.sensoryDispatcher.dispatch(.brassLatch)
        recomputeDerivedCombatStats()
    }

    public func decrementPointBuy(at index: Int) {
        guard pointBuyStrategy.canDecrement(at: index, in: attributes) else { return }
        let step = (rulesetKind == .eldritchMystery) ? 5 : 1
        attributes[index].score -= step
        container.sensoryDispatcher.dispatch(.brassLatch)
        recomputeDerivedCombatStats()
    }

    public func handleStandardArrayTap(at index: Int) {
        guard attributes.indices.contains(index) else { return }
        if let firstIdx = swapSelectionIndex {
            if firstIdx != index {
                attributes = StandardArrayAttributeStrategy(rulesetKind: rulesetKind)
                    .swappingScores(at: firstIdx, and: index, in: attributes)
                container.sensoryDispatcher.dispatch(.parchmentTurn)
                recomputeDerivedCombatStats()
            }
            swapSelectionIndex = nil
        } else {
            swapSelectionIndex = index
            container.sensoryDispatcher.dispatch(.brassLatch)
        }
    }

    public func rollAllAttributes(dropLowest: Bool? = nil) {
        let useDrop = dropLowest ?? (attributeMethod == .randomRoll4d6DropLowest)
        let result = RandomRollAttributeStrategy(rulesetKind: rulesetKind, dropLowest: useDrop)
            .generate(for: attributes, rollerName: name)
        attributes = result.attributes
        rollBreakdowns = result.rollBreakdowns
        lastGeneratedAttributeRoll = result.diceRollRecord
        container.sensoryDispatcher.dispatch(.diceClatter)
        recomputeDerivedCombatStats()
    }

    public func rerollAttributeSlot(at index: Int) {
        let useDrop = (attributeMethod != .randomRoll3d6)
        var rng = SystemRandomNumberGenerator()
        let rerolled = RandomRollAttributeStrategy(rulesetKind: rulesetKind, dropLowest: useDrop)
            .rerollSlot(at: index, in: attributes, existingBreakdowns: rollBreakdowns, using: &rng)
        attributes = rerolled.attributes
        rollBreakdowns = rerolled.breakdowns
        container.sensoryDispatcher.dispatch(.diceClatter)
        recomputeDerivedCombatStats()
    }

    public func updateAttributeScore(at index: Int, score: Int) {
        guard attributes.indices.contains(index) else { return }
        let range = currentStrategy.attributeRange
        attributes[index].score = max(range.lowerBound, min(range.upperBound, score))
        recomputeDerivedCombatStats()
    }

    // MARK: - 3. 技能、豁免与熟练操作

    public func cycleSkillProficiency(at index: Int) {
        guard skills.indices.contains(index) else { return }
        skills[index].proficiencyRank = (skills[index].proficiencyRank + 1) % 3
        container.sensoryDispatcher.dispatch(.brassLatch)
    }

    public func addCustomSkill() {
        let trimmed = customSkillDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let defaultKey = attributes.first?.key ?? "INT"
        skills.append(SkillEntry(name: trimmed, governingAttributeKey: defaultKey, proficiencyRank: 1))
        customSkillDraft = ""
        container.sensoryDispatcher.dispatch(.quillStroke)
    }

    public func removeSkill(id: UUID) {
        skills.removeAll { $0.id == id }
    }

    public func toggleSavingThrow(at index: Int) {
        guard savingThrows.indices.contains(index) else { return }
        savingThrows[index].isProficient.toggle()
        container.sensoryDispatcher.dispatch(.brassLatch)
    }

    public func addLanguage() {
        let trimmed = customLanguageDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !proficiencies.languages.contains(trimmed) else { return }
        proficiencies.languages.append(trimmed)
        customLanguageDraft = ""
    }

    public func removeLanguage(_ lang: String) {
        proficiencies.languages.removeAll { $0 == lang }
    }

    public func addToolProficiency() {
        let trimmed = customToolDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !proficiencies.toolProficiencies.contains(trimmed) else { return }
        proficiencies.toolProficiencies.append(trimmed)
        customToolDraft = ""
    }

    public func removeToolProficiency(_ tool: String) {
        proficiencies.toolProficiencies.removeAll { $0 == tool }
    }

    // MARK: - 4. 专长挑选

    public var filteredFeats: [FeatBlueprint] {
        let q = featSearchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return FeatCatalog.allFeats.filter { feat in
            if let cat = featCategoryFilter, feat.category != cat { return false }
            if q.isEmpty { return true }
            return feat.title.lowercased().contains(q)
                || feat.tagline.lowercased().contains(q)
                || feat.summary.lowercased().contains(q)
        }
    }

    public func evaluateFeat(_ feat: FeatBlueprint) -> FeatEvaluationResult {
        FeatPrerequisiteEvaluator.evaluate(feat, for: draftCharacterSnapshot)
    }

    public func toggleFeat(_ feat: FeatBlueprint) {
        if let idx = selectedFeats.firstIndex(where: { $0.featId == feat.id }) {
            let removed = selectedFeats.remove(at: idx)
            for (key, bonus) in removed.grantedAttributeBonuses {
                if let attrIdx = attributes.firstIndex(where: { $0.key == key }) {
                    attributes[attrIdx].score = max(1, attributes[attrIdx].score - bonus)
                }
            }
            if removed.flatSpeedBonus > 0 {
                speedOrMobility = max(5, speedOrMobility - removed.flatSpeedBonus)
            }
            if removed.hpPerLevelBonus > 0 {
                let delta = removed.hpPerLevelBonus * levelOrTier
                maxHP = max(1, maxHP - delta)
                currentHP = min(currentHP, maxHP)
            }
            container.sensoryDispatcher.dispatch(.parchmentTurn)
            recomputeDerivedCombatStats()
            return
        }

        let evaluation = evaluateFeat(feat)
        guard evaluation.isEligible else {
            container.sensoryDispatcher.dispatch(.waxSealStamp)
            container.router.showToast(evaluation.unmetReasons.joined(separator: "；"), tone: .crimsonAlert)
            return
        }

        let record = feat.makeSelectedRecord(atLevel: levelOrTier)
        selectedFeats.append(record)
        for (key, bonus) in record.grantedAttributeBonuses {
            if let attrIdx = attributes.firstIndex(where: { $0.key == key }) {
                attributes[attrIdx].score = min(20, attributes[attrIdx].score + bonus)
            }
        }
        if record.flatSpeedBonus > 0 {
            speedOrMobility += record.flatSpeedBonus
        }
        if record.hpPerLevelBonus > 0 {
            let delta = record.hpPerLevelBonus * levelOrTier
            maxHP += delta
            currentHP += delta
        }
        container.sensoryDispatcher.dispatch(.quillStroke)
        recomputeDerivedCombatStats()
    }

    // MARK: - 5. 装备目录操作

    public var filteredCatalogEquipment: [EquipmentBlueprint] {
        let q = equipmentSearchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return EquipmentCatalog.allItems.filter { item in
            if let slot = equipmentSlotFilter, item.slotKind != slot { return false }
            if q.isEmpty { return true }
            return item.name.lowercased().contains(q)
                || item.description.lowercased().contains(q)
                || item.properties.contains { $0.lowercased().contains(q) }
        }
    }

    public func addEquipment(from blueprint: EquipmentBlueprint) {
        if let idx = equipmentItems.firstIndex(where: { $0.catalogId == blueprint.id }) {
            equipmentItems[idx].quantity += 1
        } else {
            let shouldAutoEquip = (blueprint.slotKind == .weapon || blueprint.slotKind == .arcaneFocus)
            equipmentItems.append(blueprint.makeEquipmentEntry(equipped: shouldAutoEquip, quantity: 1))
        }
        container.sensoryDispatcher.dispatch(.brassLatch)
        recomputeDerivedCombatStats()
    }

    public func toggleEquipItem(id: UUID) {
        guard let idx = equipmentItems.firstIndex(where: { $0.id == id }) else { return }
        let targetSlot = equipmentItems[idx].slotKind
        let newState = !equipmentItems[idx].isEquipped

        // 穿戴新护甲或盾牌时自动卸下同槽位旧装备
        if newState && (targetSlot == .armor || targetSlot == .shield) {
            for i in equipmentItems.indices where equipmentItems[i].slotKind == targetSlot {
                equipmentItems[i].isEquipped = false
            }
        }
        equipmentItems[idx].isEquipped = newState
        container.sensoryDispatcher.dispatch(.brassLatch)
        recomputeDerivedCombatStats()
    }

    public func adjustEquipmentQuantity(id: UUID, delta: Int) {
        guard let idx = equipmentItems.firstIndex(where: { $0.id == id }) else { return }
        let next = equipmentItems[idx].quantity + delta
        if next <= 0 {
            equipmentItems.remove(at: idx)
        } else {
            equipmentItems[idx].quantity = next
        }
        recomputeDerivedCombatStats()
    }

    public func applyStarterEquipmentPack() {
        guard let bp = selectedBlueprint else { return }
        let pack = EquipmentCatalog.makeStarterLoadout(fromIds: bp.starterEquipmentIds)
        for item in pack {
            if !equipmentItems.contains(where: { $0.catalogId == item.catalogId }) {
                equipmentItems.append(item)
            }
        }
        container.sensoryDispatcher.dispatch(.diceClatter)
        recomputeDerivedCombatStats()
    }

    // MARK: - 6. 法术书编辑

    public var filteredCatalogSpells: [SpellBlueprint] {
        let q = spellSearchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let baseList = onlyArchetypeRecommendedSpells
            ? SpellCatalog.spells(forArchetypeId: archetypeTemplateId)
            : SpellCatalog.allSpells
        return baseList.filter { sp in
            if let circle = spellCircleFilter, sp.circle != circle { return false }
            if let school = spellSchoolFilter, sp.school != school { return false }
            if q.isEmpty { return true }
            return sp.name.lowercased().contains(q)
                || sp.summary.lowercased().contains(q)
                || sp.effectTag.lowercased().contains(q)
        }
    }

    public func isSpellInBook(_ spellId: String) -> Bool {
        spellbook.knownSpells.contains { $0.spellId == spellId }
    }

    public func toggleSpellInBook(_ blueprint: SpellBlueprint) {
        if let idx = spellbook.knownSpells.firstIndex(where: { $0.spellId == blueprint.id }) {
            spellbook.knownSpells.remove(at: idx)
            container.sensoryDispatcher.dispatch(.parchmentTurn)
        } else {
            if spellbook.castingAttributeKey == nil {
                spellbook.castingAttributeKey = selectedBlueprint?.castingAttributeKey ?? "INT"
                spellbook.castingStyleLabel = selectedBlueprint?.spellcastingKind.displayName ?? "自由施法"
                if spellbook.slotPools.isEmpty && blueprint.circle > 0 {
                    spellbook.slotPools = [SpellSlotPool(circle: 1, currentSlots: 2, maxSlots: 2)]
                }
            }
            spellbook.knownSpells.append(blueprint.makeSpellEntry(prepared: true))
            container.sensoryDispatcher.dispatch(.quillStroke)
        }
    }

    public func toggleSpellPrepared(id: UUID) {
        guard let idx = spellbook.knownSpells.firstIndex(where: { $0.id == id }) else { return }
        guard spellbook.knownSpells[idx].circle > 0, !spellbook.knownSpells[idx].isAlwaysPrepared else { return }
        spellbook.knownSpells[idx].isPrepared.toggle()
        container.sensoryDispatcher.dispatch(.brassLatch)
    }

    public func syncSlotsWithCurrentLevel() {
        if let bp = selectedBlueprint, bp.spellcastingKind != .none {
            spellbook.castingAttributeKey = bp.castingAttributeKey
            spellbook.castingStyleLabel = bp.spellcastingKind.displayName
            spellbook.recoversSlotsOnShortRest = (bp.spellcastingKind == .pact)
            spellbook.slotPools = SpellcastingEngine.synchronizedSlotPools(
                forLevel: levelOrTier,
                blueprint: bp,
                existingPools: spellbook.slotPools
            )
            container.sensoryDispatcher.dispatch(.diceClatter)
        }
    }

    // MARK: - 7. 纹章与派生同步

    public func recomputeDerivedCombatStats() {
        let synced = CharacterCombatCalculator.synchronizedCharacter(draftCharacterSnapshot, strategy: currentStrategy)
        armorOrDefense = synced.armorOrDefense
        initiativeBonus = synced.initiativeBonus
        if !synced.equipmentSummary.isEmpty {
            equipmentSummary = synced.equipmentSummary
        }
    }

    // MARK: - 8. 体检审计与最终提交

    public var auditItems: [CharacterBuilderAuditItem] {
        var items: [CharacterBuilderAuditItem] = []

        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        items.append(CharacterBuilderAuditItem(
            id: "audit.name",
            title: "角色名讳与身份",
            detail: trimmedName.isEmpty ? "尚未填写角色姓名（阻塞入档）" : "「\(trimmedName)」· \(archetypeOrClass)",
            severity: trimmedName.isEmpty ? .blocking : .passed,
            targetStepIndex: 0
        ))

        if attributeMethod == .pointBuy {
            let rem = pointBuyStrategy.remainingPoints(for: attributes)
            items.append(CharacterBuilderAuditItem(
                id: "audit.attrs",
                title: "属性点购预算",
                detail: rem == 0 ? "27 点预算已精确分配完毕" : (rem > 0 ? "尚余 \(rem) 点未分配" : "超出点购预算 \(-rem) 点"),
                severity: rem < 0 ? .advisory : .passed,
                targetStepIndex: 1
            ))
        } else {
            items.append(CharacterBuilderAuditItem(
                id: "audit.attrs",
                title: "基础属性矩阵",
                detail: "采用「\(attributeMethod.displayName)」完成 \(attributes.count) 项属性锻造",
                severity: .passed,
                targetStepIndex: 1
            ))
        }

        let quota = skillQuotaValidation
        items.append(CharacterBuilderAuditItem(
            id: "audit.skills",
            title: "技能与豁免熟练",
            detail: quota.message,
            severity: quota.isWithinQuota ? .passed : .advisory,
            targetStepIndex: 2
        ))

        items.append(CharacterBuilderAuditItem(
            id: "audit.equip",
            title: "武装与负重",
            detail: equipmentItems.isEmpty
                ? "行囊暂无结构化装备，可前往第 5 步一键装载起手包"
                : "共 \(equipmentItems.count) 件物品 · 防御 AC \(acBreakdown.totalAC) · 攻势 \(derivedAttacks.count) 项",
            severity: equipmentItems.isEmpty ? .advisory : .passed,
            targetStepIndex: 4
        ))

        if spellbook.castingAttributeKey != nil {
            let prep = spellPreparationValidation
            items.append(CharacterBuilderAuditItem(
                id: "audit.spells",
                title: "法术书与法术位",
                detail: prep.message,
                severity: prep.isValid ? .passed : .advisory,
                targetStepIndex: 5
            ))
        }

        return items
    }

    @discardableResult
    public func save() -> Bool {
        nameError = nil
        let strategy = currentStrategy
        let now = Date()
        let safeMaxHP = max(1, maxHP)
        let safeCurrentHP = max(0, min(currentHP, safeMaxHP))

        portraitSigil = heraldry.coreEmblem
        accentHex = heraldry.primaryHex

        var draft = Character(
            id: originalCharacter?.id ?? UUID(),
            campaignId: selectedCampaignId,
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            epithet: epithet.trimmingCharacters(in: .whitespacesAndNewlines),
            playerName: playerName.trimmingCharacters(in: .whitespacesAndNewlines),
            isPlayerCharacter: isPlayerCharacter,
            rulesetKind: rulesetKind,
            ancestryOrOrigin: ancestryOrOrigin.trimmingCharacters(in: .whitespacesAndNewlines),
            archetypeOrClass: archetypeOrClass.trimmingCharacters(in: .whitespacesAndNewlines),
            subclassOrSpecialty: subclassOrSpecialty.trimmingCharacters(in: .whitespacesAndNewlines),
            background: background.trimmingCharacters(in: .whitespacesAndNewlines),
            ethos: ethos.trimmingCharacters(in: .whitespacesAndNewlines),
            levelOrTier: levelOrTier,
            experiencePoints: experiencePoints,
            attributes: attributes,
            maxHP: safeMaxHP,
            currentHP: safeCurrentHP,
            temporaryHP: max(0, temporaryHP),
            armorOrDefense: max(0, armorOrDefense),
            initiativeBonus: initiativeBonus,
            speedOrMobility: max(0, speedOrMobility),
            willpowerCurrent: willpowerCurrent,
            willpowerMax: willpowerMax,
            resourcePools: resourcePools,
            skills: skills,
            traits: traits,
            equipmentSummary: equipmentSummary.trimmingCharacters(in: .whitespacesAndNewlines),
            backstory: backstory.trimmingCharacters(in: .whitespacesAndNewlines),
            personalityTraits: personalityTraits.trimmingCharacters(in: .whitespacesAndNewlines),
            ideals: ideals.trimmingCharacters(in: .whitespacesAndNewlines),
            bonds: bonds.trimmingCharacters(in: .whitespacesAndNewlines),
            flaws: flaws.trimmingCharacters(in: .whitespacesAndNewlines),
            portraitSigil: portraitSigil,
            accentHex: accentHex,
            isArchived: originalCharacter?.isArchived ?? false,
            isSample: originalCharacter?.isSample ?? false,
            archetypeTemplateId: archetypeTemplateId,
            savingThrows: savingThrows,
            proficiencies: proficiencies,
            selectedFeats: selectedFeats,
            equipmentItems: equipmentItems,
            spellbook: spellbook,
            vitality: vitality,
            heraldry: heraldry,
            levelUpHistory: levelUpHistory,
            createdAt: originalCharacter?.createdAt ?? now,
            updatedAt: now
        )

        if !draft.equipmentItems.isEmpty {
            draft = CharacterCombatCalculator.synchronizedCharacter(draft, strategy: strategy)
        }

        do {
            try DomainValidator.validate(draft)
            if let originalCharacter {
                let cmd = UpdateCharacterCommand(
                    previous: originalCharacter,
                    updated: draft,
                    repository: container.characterRepository,
                    eventBus: container.eventBus
                )
                try container.commandHistory.perform(cmd)
                container.router.showToast("已更新角色「\(draft.name)」", tone: .emeraldSuccess)
            } else {
                let cmd = CreateCharacterCommand(
                    character: draft,
                    repository: container.characterRepository,
                    eventBus: container.eventBus
                )
                try container.commandHistory.perform(cmd)
                if var roll = lastGeneratedAttributeRoll {
                    roll.characterId = draft.id
                    roll.campaignId = draft.campaignId
                    roll.rollerName = draft.name
                    try? container.diceRollRepository.saveDiceRoll(roll)
                }
                container.router.showToast("角色「\(draft.name)」已入档", tone: .emeraldSuccess)
            }
            container.router.dismissSheet()
            return true
        } catch let error as DomainValidationError {
            container.sensoryDispatcher.dispatch(.waxSealStamp)
            if error.field == "name" {
                nameError = error.message
                currentStep = 0
            } else {
                container.router.showToast(error.message, tone: .crimsonAlert)
            }
            return false
        } catch {
            container.router.showToast("保存角色失败：\(error.localizedDescription)", tone: .crimsonAlert)
            return false
        }
    }
}
