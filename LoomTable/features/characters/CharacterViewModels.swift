//
//  CharacterViewModels.swift
//  LoomTable
//
//  【职责说明】：管理角色阁列表、角色卡详情（含实时 HP 战斗微调）以及角色创建/编辑表单的业务逻辑。
//  【设计模式】：MVVM ViewModel + 命令模式 + 策略模式 + 观察者模式。
//  【设计原则】：遵循单一职责原则 (SRP)、依赖倒置原则 (DIP) 与迪米特法则 (LoD)。
//

import Foundation
import Observation

// MARK: - 1. 角色库 ViewModel

/// 【职责说明】：角色阁等级区间高级筛选枚举。
/// 【设计模式】：筛选策略枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum CharacterLevelBracketFilter: String, CaseIterable, Identifiable, Sendable {
    case all
    case apprentice
    case veteran
    case paragon

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .all: return "全等级"
        case .apprentice: return "1~4 初阶"
        case .veteran: return "5~10 进阶"
        case .paragon: return "11~20 传奇"
        }
    }

    public func matches(level: Int) -> Bool {
        switch self {
        case .all: return true
        case .apprentice: return level >= 1 && level <= 4
        case .veteran: return level >= 5 && level <= 10
        case .paragon: return level >= 11
        }
    }
}

/// 【职责说明】：驱动「角色阁」视图的多维检索（关键字/战役/职业/等级/规则流派）、排序策略切换、多角色对比与删除确认。
/// 【设计模式】：MVVM ViewModel。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
@Observable
public final class CharacterVaultViewModel {
    private let container: AppContainer
    private var eventToken: EventSubscriptionToken?

    public private(set) var characters: [Character] = []
    public private(set) var campaignsById: [UUID: Campaign] = [:]
    public private(set) var hasSampleLoaded: Bool = false

    public var searchQuery: String = ""
    /// nil 表示不过滤；UUID 表示过滤特定战役
    public var campaignFilterId: UUID? = nil
    /// 仅查看未分配战役的常备角色
    public var onlyUnassigned: Bool = false
    /// 按职业或原型筛选（nil 表示全部）
    public var archetypeFilter: String? = nil
    /// 按等级区间筛选
    public var levelBracketFilter: CharacterLevelBracketFilter = .all
    /// 按规则流派筛选
    public var rulesetFilter: RulesetKind? = nil
    public var sortOption: CharacterSortOption = .recentlyUpdated

    /// 多角色横评对比模式开关与已勾选 ID 队列
    public var isComparisonMode: Bool = false
    public var selectedForComparisonIds: [UUID] = []

    public init(container: AppContainer) {
        self.container = container
        reload()
        self.eventToken = container.eventBus.subscribe { [weak self] event in
            switch event {
            case .characterCreated, .characterUpdated, .characterHealthChanged,
                 .characterLeveledUp, .characterRested, .characterSpellCast,
                 .characterCampaignAssignmentChanged, .characterDeleted,
                 .campaignCreated, .campaignUpdated, .campaignDeleted,
                 .sampleAtlasLoaded, .commandUndone, .commandRedone:
                self?.reload()
            default:
                break
            }
        }
    }

    public var availableCampaigns: [Campaign] {
        campaignsById.values.sorted { $0.title.localizedCompare($1.title) == .orderedAscending }
    }

    public var availableArchetypes: [String] {
        let unique = Set(characters.map(\.archetypeOrClass).filter { !$0.isEmpty })
        return unique.sorted { $0.localizedCompare($1) == .orderedAscending }
    }

    public var filteredCharacters: [Character] {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let filtered = characters.filter { char in
            if onlyUnassigned && char.campaignId != nil {
                return false
            }
            if let filterId = campaignFilterId, char.campaignId != filterId {
                return false
            }
            if let arch = archetypeFilter, char.archetypeOrClass != arch {
                return false
            }
            if !levelBracketFilter.matches(level: char.levelOrTier) {
                return false
            }
            if let rk = rulesetFilter, char.rulesetKind != rk {
                return false
            }
            if query.isEmpty {
                return true
            }
            let featMatch = char.selectedFeats.contains { $0.title.lowercased().contains(query) }
            let spellMatch = char.spellbook.knownSpells.contains { $0.name.lowercased().contains(query) }
            return char.name.lowercased().contains(query)
                || char.archetypeOrClass.lowercased().contains(query)
                || char.subclassOrSpecialty.lowercased().contains(query)
                || char.epithet.lowercased().contains(query)
                || char.playerName.lowercased().contains(query)
                || char.backstory.lowercased().contains(query)
                || featMatch
                || spellMatch
        }
        return sortOption.sort(filtered)
    }

    public func campaignTitle(for character: Character) -> String {
        guard let cid = character.campaignId, let campaign = campaignsById[cid] else {
            return "通用常备角色库"
        }
        return campaign.title
    }

    public func reload() {
        do {
            self.characters = try container.characterRepository.fetchAllCharacters()
            let allCampaigns = try container.campaignRepository.fetchAllCampaigns()
            self.campaignsById = Dictionary(uniqueKeysWithValues: allCampaigns.map { ($0.id, $0) })
            self.hasSampleLoaded = try container.campaignRepository.hasSampleCampaign()
        } catch {
            container.router.showToast("读取角色库失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func resetFilters() {
        searchQuery = ""
        campaignFilterId = nil
        onlyUnassigned = false
        archetypeFilter = nil
        levelBracketFilter = .all
        rulesetFilter = nil
    }

    public func toggleComparisonMode() {
        isComparisonMode.toggle()
        selectedForComparisonIds.removeAll()
        container.sensoryDispatcher.dispatch(.brassLatch)
    }

    public func toggleComparisonSelection(for character: Character) {
        if let idx = selectedForComparisonIds.firstIndex(of: character.id) {
            selectedForComparisonIds.remove(at: idx)
        } else if selectedForComparisonIds.count < 3 {
            selectedForComparisonIds.append(character.id)
        } else {
            container.router.showToast("最多可同时对比 3 名冒险者", tone: .arcaneBrass)
        }
        container.sensoryDispatcher.dispatch(.brassLatch)
    }

    public func openComparisonSheet() {
        let chosen = selectedForComparisonIds.compactMap { cid in
            characters.first(where: { $0.id == cid })
        }
        guard chosen.count >= 2 else {
            container.router.showToast("请至少勾选 2 名角色进行对比", tone: .arcaneBrass)
            return
        }
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        container.router.presentSheet(.characterComparison(chosen))
    }

    public func openCreateCharacter() {
        container.sensoryDispatcher.dispatch(.brassLatch)
        container.router.presentSheet(.createCharacter(
            defaultCampaignId: campaignFilterId,
            defaultRuleset: campaignFilterId.flatMap { campaignsById[$0]?.rulesetKind }
        ))
    }

    public func openCharacterDetail(_ character: Character) {
        if isComparisonMode {
            toggleComparisonSelection(for: character)
            return
        }
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        container.router.pushCharacterDetail(character.id)
    }

    public func loadSampleAtlas() {
        if hasSampleLoaded {
            container.router.showToast("示例角色已存在于角色阁中", tone: .arcaneBrass)
            return
        }
        do {
            try container.commandHistory.perform(container.makeLoadSampleCommand())
            container.router.showToast("已装载示例战役与三位冒险者角色", tone: .emeraldSuccess)
        } catch {
            container.router.showToast("装载示例失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }
}

// MARK: - 2. 角色详情 ViewModel

/// 【职责说明】：管理单张角色卡详情渲染、实时 HP/临时护盾/死亡豁免微调、施法、装备穿戴、短/长休、升级、长图导出及战役归属调整（全走可撤销 Command）。
/// 【设计模式】：MVVM ViewModel + 命令模式 + 策略模式消费端。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
@Observable
public final class CharacterDetailViewModel {
    private let characterId: UUID
    private let container: AppContainer
    private var eventToken: EventSubscriptionToken?

    public private(set) var character: Character?
    public private(set) var linkedCampaign: Campaign?
    public private(set) var allCampaigns: [Campaign] = []

    public init(characterId: UUID, container: AppContainer) {
        self.characterId = characterId
        self.container = container
        reload()
        self.eventToken = container.eventBus.subscribe { [weak self] _ in
            self?.reload()
        }
    }

    public var rulesetStrategy: any IRulesetStrategy {
        container.rulesetRegistry.strategy(for: character?.rulesetKind ?? .classicFantasy)
    }

    public var blueprint: ArchetypeClassBlueprint? {
        guard let character else { return nil }
        return ArchetypeCatalog.blueprint(id: character.archetypeTemplateId)
            ?? ArchetypeCatalog.blueprint(matchingClassName: character.archetypeOrClass)
    }

    public func reload() {
        do {
            let loaded = try container.characterRepository.fetchCharacter(id: characterId)
            self.character = loaded
            self.allCampaigns = try container.campaignRepository.fetchAllCampaigns()
            if let cid = loaded?.campaignId {
                if let matched = allCampaigns.first(where: { $0.id == cid }) {
                    self.linkedCampaign = matched
                } else {
                    self.linkedCampaign = try container.campaignRepository.fetchCampaign(id: cid)
                }
            } else {
                self.linkedCampaign = nil
            }
        } catch {
            container.router.showToast("读取角色卡失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    /// 【业务意图】：在桌台开团时一键增减当前生命值（伤害优先被临时 HP 吸收）。
    public func adjustHP(by delta: Int) {
        guard let current = character else { return }
        let updated: Character
        if delta < 0 {
            updated = RestAndVitalityEngine.applyDamage(-delta, to: current)
        } else {
            updated = RestAndVitalityEngine.applyHealing(delta, to: current)
        }
        guard updated.currentHP != current.currentHP || updated.temporaryHP != current.temporaryHP else { return }

        do {
            let cmd = UpdateCharacterCommand(
                previous: current,
                updated: updated,
                repository: container.characterRepository,
                eventBus: container.eventBus
            )
            try container.commandHistory.perform(cmd)
        } catch {
            container.router.showToast("调整生命值失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    /// 【业务意图】：快捷调整临时护盾 HP（可撤销）。
    public func adjustTemporaryHP(by delta: Int) {
        guard let current = character else { return }
        let targetTemp = max(0, current.temporaryHP + delta)
        guard targetTemp != current.temporaryHP else { return }
        let updated = RestAndVitalityEngine.setTemporaryHP(targetTemp, on: current)
        performVitalityCommand(
            previous: current,
            updated: updated,
            title: "「\(current.name)」临时护盾调整为 \(targetTemp)"
        )
    }

    /// 【业务意图】：记录一次死亡豁免成功或失败。
    public func recordDeathSave(success: Bool) {
        guard let current = character else { return }
        let updated = RestAndVitalityEngine.recordDeathSave(success: success, on: current)
        performVitalityCommand(
            previous: current,
            updated: updated,
            title: "「\(current.name)」记录死亡豁免\(success ? "成功" : "失败")"
        )
    }

    /// 【业务意图】：清零死亡豁免计数器。
    public func resetDeathSaves() {
        guard let current = character else { return }
        let updated = RestAndVitalityEngine.resetDeathSaves(on: current)
        performVitalityCommand(
            previous: current,
            updated: updated,
            title: "「\(current.name)」重置死亡豁免"
        )
    }

    /// 【业务意图】：调整指定职业资源池的当前余量。
    public func adjustResourcePool(id: UUID, delta: Int) {
        guard let current = character,
              let idx = current.resourcePools.firstIndex(where: { $0.id == id }) else { return }
        var updated = current
        let pool = updated.resourcePools[idx]
        let nextVal = max(0, min(pool.maximumValue, pool.currentValue + delta))
        guard nextVal != pool.currentValue else { return }
        updated.resourcePools[idx] = ResourcePool(
            id: pool.id,
            name: pool.name,
            currentValue: nextVal,
            maximumValue: pool.maximumValue,
            recoveryCadence: pool.recoveryCadence
        )
        updated.updatedAt = Date()
        performVitalityCommand(
            previous: current,
            updated: updated,
            title: "「\(current.name)」\(pool.name) \(nextVal)/\(pool.maximumValue)"
        )
    }

    private func performVitalityCommand(previous: Character, updated: Character, title: String) {
        do {
            let cmd = AdjustCharacterVitalityCommand(
                previous: previous,
                updated: updated,
                summaryTitle: title,
                repository: container.characterRepository,
                eventBus: container.eventBus
            )
            try container.commandHistory.perform(cmd)
        } catch {
            container.router.showToast("状态变更失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    /// 【业务意图】：一键或弹窗执行短休/长休；保留直接长休方法以兼容现有行为，并提供打开休整弹窗入口。
    public func restoreFullRest() {
        guard let current = character else { return }
        let result = RestAndVitalityEngine.performLongRest(on: current)
        do {
            let cmd = CharacterRestCommand(
                previous: current,
                rested: result.updatedCharacter,
                isLongRest: true,
                repository: container.characterRepository,
                eventBus: container.eventBus
            )
            try container.commandHistory.perform(cmd)
            container.router.showToast("已完成长休恢复", tone: .emeraldSuccess)
        } catch {
            container.router.showToast("恢复失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func openRestSheet() {
        guard let character else { return }
        container.sensoryDispatcher.dispatch(.brassLatch)
        container.router.presentSheet(.characterRest(character))
    }

    public func openLevelUpSheet() {
        guard let character else { return }
        container.sensoryDispatcher.dispatch(.brassLatch)
        container.router.presentSheet(.characterLevelUp(character))
    }

    public func openFullSheetPoster() {
        guard let character else { return }
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        container.router.presentSheet(.characterFullSheet(character))
    }

    /// 【业务意图】：在详情页直接切换行囊内物品的穿戴/收纳状态，自动重新核算 AC 并支持撤销。
    public func toggleEquipItem(id: UUID) {
        guard let current = character,
              let idx = current.equipmentItems.firstIndex(where: { $0.id == id }) else { return }
        var updated = current
        let slot = updated.equipmentItems[idx].slotKind
        let newState = !updated.equipmentItems[idx].isEquipped
        if newState && (slot == .armor || slot == .shield) {
            for i in updated.equipmentItems.indices where updated.equipmentItems[i].slotKind == slot {
                updated.equipmentItems[i].isEquipped = false
            }
        }
        updated.equipmentItems[idx].isEquipped = newState
        updated = CharacterCombatCalculator.synchronizedCharacter(updated, strategy: rulesetStrategy)

        let itemName = updated.equipmentItems[idx].name
        do {
            let cmd = ModifyCharacterEquipmentCommand(
                previous: current,
                updated: updated,
                actionDescription: newState ? "已穿戴「\(itemName)」" : "已卸下「\(itemName)」",
                repository: container.characterRepository,
                eventBus: container.eventBus
            )
            try container.commandHistory.perform(cmd)
        } catch {
            container.router.showToast("变更装备状态失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    /// 【业务意图】：施放法术（消耗对应环阶法术位、记录专注态或升阶结算），走可撤销 Command。
    public func castSpell(_ spell: CharacterSpellEntry, atCircle circle: Int, asRitual: Bool = false) {
        guard let current = character else { return }
        guard let res = SpellcastingEngine.castSpell(spell, atCircle: circle, on: current, asRitual: asRitual) else {
            container.sensoryDispatcher.dispatch(.waxSealStamp)
            container.router.showToast("可用法术位不足，无法施放《\(spell.name)》", tone: .crimsonAlert)
            return
        }
        do {
            let cmd = CastSpellCommand(
                previous: current,
                updated: res.updatedCharacter,
                spellName: spell.name,
                castCircle: asRitual ? 0 : circle,
                generatedDiceRoll: res.diceRollRecord,
                repository: container.characterRepository,
                diceRollRepository: container.diceRollRepository,
                eventBus: container.eventBus
            )
            try container.commandHistory.perform(cmd)
            if let oldFocus = res.replacedConcentrationSpellName {
                container.router.showToast("专注已从《\(oldFocus)》切换至《\(spell.name)》", tone: .arcaneBrass)
            } else if let expr = res.resolvedDiceExpression {
                container.router.showToast("已施放《\(spell.name)》· 效应骰 \(expr)", tone: .emeraldSuccess)
            }
        } catch {
            container.router.showToast("施法失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    /// 【业务意图】：主动解除当前专注法术。
    public func dropConcentration() {
        guard let current = character, current.spellbook.activeConcentrationSpellId != nil else { return }
        let updated = SpellcastingEngine.dropConcentration(on: current)
        performVitalityCommand(
            previous: current,
            updated: updated,
            title: "「\(current.name)」终止了法术专注"
        )
    }

    /// 【业务意图】：调整当前角色的战役归属（编入某战役或退回通用角色库），走可撤销 Command。
    public func assignCampaign(_ campaign: Campaign?) {
        guard let current = character, current.campaignId != campaign?.id else { return }
        do {
            let cmd = AssignCharacterCampaignCommand(
                characters: [current],
                targetCampaignId: campaign?.id,
                campaignTitle: campaign?.title,
                repository: container.characterRepository,
                eventBus: container.eventBus
            )
            try container.commandHistory.perform(cmd)
        } catch {
            container.router.showToast("调整战役归属失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func openEdit() {
        guard let character else { return }
        container.sensoryDispatcher.dispatch(.brassLatch)
        container.router.presentSheet(.editCharacter(character))
    }

    /// 【业务意图】：携带当前角色的武器攻击、技能或豁免公式与修正溯源直接唤起奥术骰盘面板。
    public func openQuickDice(
        label: String,
        expression: String,
        sceneTag: String,
        traces: [DiceModifierTrace] = []
    ) {
        guard let character else { return }
        container.sensoryDispatcher.dispatch(.brassLatch)
        container.router.presentSheet(
            .quickDiceRoller(
                DiceQuickLaunchContext(
                    campaignId: character.campaignId,
                    characterId: character.id,
                    rollerName: character.name,
                    label: label,
                    expression: expression,
                    mode: .normal,
                    sceneTag: sceneTag,
                    modifierTraces: traces
                )
            )
        )
    }

    public func requestDelete(onDeletedPop: @escaping @MainActor () -> Void) {
        guard let character else { return }
        container.sensoryDispatcher.dispatch(.waxSealStamp)
        container.router.presentConfirm(
            ConfirmDialogPayload(
                title: "封存并移除「\(character.name)」？",
                message: "将从角色阁中删除此角色卡；操作完成后可通过底部撤销条立即还原。",
                confirmTitle: "确认删除",
                cancelTitle: "留存角色",
                isDestructive: true
            ) { [weak self] in
                guard let self else { return }
                self.container.router.dismissConfirm()
                do {
                    let cmd = DeleteCharacterCommand(
                        character: character,
                        repository: self.container.characterRepository,
                        eventBus: self.container.eventBus
                    )
                    try self.container.commandHistory.perform(cmd)
                    onDeletedPop()
                } catch {
                    self.container.router.showToast("删除失败：\(error.localizedDescription)", tone: .crimsonAlert)
                }
            }
        )
    }
}

// MARK: - 3. 角色创建/编辑表单 ViewModel

/// 【职责说明】：管理角色创建与编辑全量表单字段、规则切换自动重塑属性及表单验证保存。
/// 【设计模式】：MVVM ViewModel + 策略模式 + 命令构建。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
@Observable
public final class CharacterEditorViewModel {
    private let container: AppContainer
    private let originalCharacter: Character?

    public private(set) var availableCampaigns: [Campaign] = []
    public var selectedCampaignId: UUID?

    public var name: String
    public var epithet: String
    public var playerName: String
    public var isPlayerCharacter: Bool
    public var rulesetKind: RulesetKind
    public var ancestryOrOrigin: String
    public var archetypeOrClass: String
    public var subclassOrSpecialty: String
    public var ethos: String
    public var levelOrTier: Int
    public var maxHP: Int
    public var currentHP: Int
    public var temporaryHP: Int
    public var armorOrDefense: Int
    public var initiativeBonus: Int
    public var speedOrMobility: Int
    public var attributes: [AttributeEntry]
    public var portraitSigil: ArcaneEmblem
    public var accentHex: String
    public var equipmentSummary: String
    public var backstory: String
    public var personalityTraits: String
    public var ideals: String
    public var bonds: String
    public var flaws: String

    public var nameError: String?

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
            self.archetypeOrClass = character.archetypeOrClass
            self.subclassOrSpecialty = character.subclassOrSpecialty
            self.ethos = character.ethos
            self.levelOrTier = character.levelOrTier
            self.maxHP = character.maxHP
            self.currentHP = character.currentHP
            self.temporaryHP = character.temporaryHP
            self.armorOrDefense = character.armorOrDefense
            self.initiativeBonus = character.initiativeBonus
            self.speedOrMobility = character.speedOrMobility
            self.attributes = character.attributes
            self.portraitSigil = character.portraitSigil
            self.accentHex = character.accentHex
            self.equipmentSummary = character.equipmentSummary
            self.backstory = character.backstory
            self.personalityTraits = character.personalityTraits
            self.ideals = character.ideals
            self.bonds = character.bonds
            self.flaws = character.flaws
        } else {
            let resolvedKind = defaultRuleset ?? container.preferencesStore.preferredDefaultRuleset
            let strategy = container.rulesetRegistry.strategy(for: resolvedKind)
            self.selectedCampaignId = defaultCampaignId
            self.name = ""
            self.epithet = ""
            self.playerName = ""
            self.isPlayerCharacter = true
            self.rulesetKind = resolvedKind
            self.ancestryOrOrigin = "凡人"
            self.archetypeOrClass = "星图旅者"
            self.subclassOrSpecialty = ""
            self.ethos = "自由探索"
            self.levelOrTier = 1
            self.maxHP = 14
            self.currentHP = 14
            self.temporaryHP = 0
            self.armorOrDefense = 13
            self.initiativeBonus = 2
            self.speedOrMobility = 30
            self.attributes = strategy.defaultAttributes()
            self.portraitSigil = .ravenQuill
            self.accentHex = "#C89B54"
            self.equipmentSummary = ""
            self.backstory = ""
            self.personalityTraits = ""
            self.ideals = ""
            self.bonds = ""
            self.flaws = ""
        }
    }

    public var currentStrategy: any IRulesetStrategy {
        container.rulesetRegistry.strategy(for: rulesetKind)
    }

    /// 【业务意图】：在新建模式下切换规则流派时，自动应用对应策略的默认属性维度。
    public func changeRuleset(to newKind: RulesetKind) {
        guard rulesetKind != newKind else { return }
        rulesetKind = newKind
        container.sensoryDispatcher.dispatch(.brassLatch)
        if !isEditing {
            attributes = container.rulesetRegistry.strategy(for: newKind).defaultAttributes()
        }
    }

    public func updateAttributeScore(at index: Int, score: Int) {
        guard attributes.indices.contains(index) else { return }
        let range = currentStrategy.attributeRange
        attributes[index].score = max(range.lowerBound, min(range.upperBound, score))
    }

    /// 【业务意图】：在创建新角色时一键套用原创职业原型模板，自动填充职业、起源、生命防护、纹章与核心属性主项。
    public func applyArchetypeTemplate(_ template: CharacterArchetypeTemplate) {
        container.sensoryDispatcher.dispatch(.diceClatter)
        rulesetKind = template.preferredRuleset
        archetypeOrClass = template.archetypeOrClass
        ancestryOrOrigin = template.ancestryOrOrigin
        maxHP = template.baseHP
        currentHP = template.baseHP
        armorOrDefense = template.armorOrDefense
        initiativeBonus = template.initiativeBonus
        speedOrMobility = template.speedOrMobility
        portraitSigil = template.sigil
        accentHex = template.accentHex
        if equipmentSummary.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            equipmentSummary = template.starterEquipment
        }
        let defaults = container.rulesetRegistry.strategy(for: template.preferredRuleset).defaultAttributes()
        attributes = defaults.map { entry in
            var copy = entry
            copy.isPrimary = template.primaryAttributeKeys.contains(entry.key)
            return copy
        }
    }

    @discardableResult
    public func save() -> Bool {
        nameError = nil
        let strategy = currentStrategy
        let now = Date()
        let safeMaxHP = max(1, maxHP)
        let safeCurrentHP = max(0, min(currentHP, safeMaxHP))

        let draft = Character(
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
            background: originalCharacter?.background ?? "",
            ethos: ethos.trimmingCharacters(in: .whitespacesAndNewlines),
            levelOrTier: levelOrTier,
            experiencePoints: originalCharacter?.experiencePoints ?? 0,
            attributes: attributes,
            maxHP: safeMaxHP,
            currentHP: safeCurrentHP,
            temporaryHP: max(0, temporaryHP),
            armorOrDefense: max(0, armorOrDefense),
            initiativeBonus: initiativeBonus,
            speedOrMobility: max(0, speedOrMobility),
            willpowerCurrent: originalCharacter?.willpowerCurrent ?? 10,
            willpowerMax: originalCharacter?.willpowerMax ?? 10,
            resourcePools: originalCharacter?.resourcePools ?? strategy.defaultResourcePools(),
            skills: originalCharacter?.skills ?? strategy.defaultSkills(),
            traits: originalCharacter?.traits ?? [],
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
            createdAt: originalCharacter?.createdAt ?? now,
            updatedAt: now
        )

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
                container.router.showToast("角色「\(draft.name)」已入档", tone: .emeraldSuccess)
            }
            container.router.dismissSheet()
            return true
        } catch let error as DomainValidationError {
            container.sensoryDispatcher.dispatch(.waxSealStamp)
            if error.field == "name" {
                nameError = error.message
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
