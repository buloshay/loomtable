//
//  CampaignViewModels.swift
//  LoomTable
//
//  【职责说明】：管理战役列表、战役详情及战役创建/编辑表单的业务逻辑与事件订阅。
//  【设计模式】：MVVM ViewModel + 观察者订阅 + 命令调度 + 策略模式 + 状态模式。
//  【设计原则】：遵循单一职责原则 (SRP)、依赖倒置原则 (DIP) 与迪米特法则 (LoD)。
//

import Foundation
import Observation

// MARK: - 1. 战役列表 ViewModel

/// 【职责说明】：驱动战役工作台首页的数据加载、搜索筛选、排序策略切换、示例装载与可撤销删除。
/// 【设计模式】：MVVM ViewModel。
/// 【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)。
@MainActor
@Observable
public final class CampaignListViewModel {
    private let container: AppContainer
    private var eventToken: EventSubscriptionToken?

    public private(set) var campaigns: [Campaign] = []
    public private(set) var metricsByCampaign: [UUID: CampaignMetricsSnapshot] = [:]
    public private(set) var hasSampleLoaded: Bool = false

    public var searchQuery: String = ""
    public var selectedPhaseFilter: CampaignPhase? = nil
    public var sortOption: CampaignSortOption = .recentActivity

    public init(container: AppContainer) {
        self.container = container
        reload()
        self.eventToken = container.eventBus.subscribe { [weak self] event in
            switch event {
            case .campaignCreated, .campaignUpdated, .campaignPhaseChanged, .campaignDeleted,
                 .characterCreated, .characterUpdated, .characterDeleted,
                 .sessionCreated, .sessionUpdated, .sessionDeleted,
                 .sampleAtlasLoaded, .commandUndone, .commandRedone:
                self?.reload()
            default:
                break
            }
        }
    }

    /// 经过搜索、阶段过滤和排序策略处理后的最终战役列表。
    public var filteredCampaigns: [Campaign] {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let filtered = campaigns.filter { campaign in
            if let phase = selectedPhaseFilter, campaign.phase != phase {
                return false
            }
            if query.isEmpty {
                return true
            }
            return campaign.title.lowercased().contains(query)
                || campaign.subtitle.lowercased().contains(query)
                || campaign.worldEra.lowercased().contains(query)
                || campaign.tags.contains { $0.lowercased().contains(query) }
        }
        return sortOption.sort(filtered)
    }

    public func reload() {
        do {
            let fetched = try container.campaignRepository.fetchAllCampaigns()
            self.campaigns = fetched
            self.hasSampleLoaded = try container.campaignRepository.hasSampleCampaign()
            var map: [UUID: CampaignMetricsSnapshot] = [:]
            for c in fetched {
                map[c.id] = try container.aggregateRepository.campaignMetrics(campaignId: c.id)
            }
            self.metricsByCampaign = map
        } catch {
            container.router.showToast("读取战役卷宗失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func openCreateCampaign() {
        container.sensoryDispatcher.dispatch(.brassLatch)
        container.router.presentSheet(.createCampaign)
    }

    public func openCampaignDetail(_ campaign: Campaign) {
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        container.router.pushCampaignDetail(campaign.id)
    }

    public func loadSampleCampaign() {
        if hasSampleLoaded {
            container.router.showToast("示例战役《雾港星钟 · 潮汐密约》已在卷宗中", tone: .arcaneBrass)
            return
        }
        do {
            try container.commandHistory.perform(container.makeLoadSampleCommand())
            container.router.showToast("已装载原创示例战役与角色团务", tone: .emeraldSuccess)
        } catch {
            container.router.showToast("装载示例失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func requestDelete(_ campaign: Campaign) {
        container.sensoryDispatcher.dispatch(.waxSealStamp)
        container.router.presentConfirm(
            ConfirmDialogPayload(
                title: "销毁战役卷宗？",
                message: "将移除《\(campaign.title)》及其团务日志与设定集档案；关联角色会保留在角色阁。操作后仍可通过底部撤销条还原。",
                confirmTitle: "确认删除",
                cancelTitle: "保留卷宗",
                isDestructive: true
            ) { [weak self] in
                self?.performDelete(campaign)
            }
        )
    }

    private func performDelete(_ campaign: Campaign) {
        container.router.dismissConfirm()
        do {
            let cmd = container.makeDeleteCampaignCommand(for: campaign)
            try container.commandHistory.perform(cmd)
        } catch {
            container.router.showToast("删除失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }
}

// MARK: - 2. 战役详情 ViewModel

/// 【职责说明】：管理单场战役详情总览（生命周期状态推进、角色/团务/NPC 加载、快捷操作与模块契约展示）。
/// 【设计模式】：MVVM ViewModel + 状态模式消费端。
/// 【设计原则】：遵循单一职责原则 (SRP) 与迪米特法则 (LoD)。
@MainActor
@Observable
public final class CampaignDetailViewModel {
    private let campaignId: UUID
    private let container: AppContainer
    private var eventToken: EventSubscriptionToken?

    public private(set) var campaign: Campaign?
    public private(set) var metrics: CampaignMetricsSnapshot
    public private(set) var characters: [Character] = []
    public private(set) var sessions: [SessionLog] = []
    public private(set) var npcs: [NPC] = []
    public private(set) var locations: [Location] = []
    public private(set) var quests: [Quest] = []
    public private(set) var encounters: [CombatEncounter] = []

    public init(campaignId: UUID, container: AppContainer) {
        self.campaignId = campaignId
        self.container = container
        self.metrics = CampaignMetricsSnapshot(campaignId: campaignId)
        reload()
        self.eventToken = container.eventBus.subscribe { [weak self] _ in
            self?.reload()
        }
    }

    public var lifecycleState: any ICampaignLifecycleState {
        CampaignLifecycleStateFactory.state(for: campaign?.phase ?? .active)
    }

    public var rulesetStrategy: any IRulesetStrategy {
        container.rulesetRegistry.strategy(for: campaign?.rulesetKind ?? .classicFantasy)
    }

    public var reservedModules: [AtlasFeatureModuleDescriptor] {
        container.moduleRegistry.reservedModules
    }

    public func reload() {
        do {
            self.campaign = try container.campaignRepository.fetchCampaign(id: campaignId)
            self.metrics = try container.aggregateRepository.campaignMetrics(campaignId: campaignId)
            self.characters = try container.characterRepository.fetchCharacters(campaignId: campaignId)
            self.sessions = try container.sessionRepository.fetchSessions(campaignId: campaignId)
            self.npcs = try container.npcRepository.fetchNPCs(campaignId: campaignId)
            self.locations = try container.locationRepository.fetchLocations(campaignId: campaignId)
            self.quests = try container.questRepository.fetchQuests(campaignId: campaignId)
            self.encounters = try container.encounterRepository.fetchEncounters(campaignId: campaignId)
        } catch {
            container.router.showToast("读取战役明细失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func transitionPhase(to target: CampaignPhase) {
        guard let current = campaign, lifecycleState.canTransition(to: target) else { return }
        var updated = current
        updated.phase = target
        updated.updatedAt = Date()
        do {
            let cmd = UpdateCampaignCommand(
                previous: current,
                updated: updated,
                repository: container.campaignRepository,
                eventBus: container.eventBus
            )
            try container.commandHistory.perform(cmd)
        } catch {
            container.router.showToast("变更状态失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    public func openEditCampaign() {
        guard let campaign else { return }
        container.sensoryDispatcher.dispatch(.brassLatch)
        container.router.presentSheet(.editCampaign(campaign))
    }

    public func openCreateCharacter() {
        container.sensoryDispatcher.dispatch(.brassLatch)
        container.router.presentSheet(.createCharacter(
            defaultCampaignId: campaignId,
            defaultRuleset: campaign?.rulesetKind
        ))
    }

    /// 【业务意图】：打开批量导入玩家角色至当前战役的选择面板。
    public func openRosterImport() {
        container.sensoryDispatcher.dispatch(.brassLatch)
        container.router.presentSheet(.campaignRosterImport(campaignId: campaignId))
    }

    /// 【业务意图】：在战役详情页快捷对比小队前 3 名角色。
    public func openPartyComparison() {
        guard characters.count >= 2 else {
            container.router.showToast("至少需要 2 名在席角色才可横评", tone: .arcaneBrass)
            return
        }
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        container.router.presentSheet(.characterComparison(Array(characters.prefix(3))))
    }

    /// 【业务意图】：将某位角色从当前战役席位退回通用常备角色库（可撤销）。
    public func removeCharacterFromCampaign(_ character: Character) {
        do {
            let cmd = AssignCharacterCampaignCommand(
                characters: [character],
                targetCampaignId: nil,
                campaignTitle: nil,
                repository: container.characterRepository,
                eventBus: container.eventBus
            )
            try container.commandHistory.perform(cmd)
        } catch {
            container.router.showToast("移出战役失败：\(error.localizedDescription)", tone: .crimsonAlert)
        }
    }

    /// 【业务意图】：GM 视角小队整体战备汇总指标（平均等级、总当前HP/最大HP、队内最高被动察觉）。
    public var partyRosterSummary: (avgLevel: Double, totalCurrentHP: Int, totalMaxHP: Int, topPassivePerception: Int) {
        guard !characters.isEmpty else { return (0, 0, 0, 0) }
        let strategy = rulesetStrategy
        let avgLvl = Double(characters.reduce(0) { $0 + $1.levelOrTier }) / Double(characters.count)
        let curHP = characters.reduce(0) { $0 + $1.currentHP }
        let maxHP = characters.reduce(0) { $0 + $1.maxHP }
        let topPerc = characters.map {
            CharacterCombatCalculator.passiveScores(for: $0, strategy: strategy).perception
        }.max() ?? 10
        return (avgLvl, curHP, maxHP, topPerc)
    }

    public func openCreateSession() {
        container.sensoryDispatcher.dispatch(.brassLatch)
        container.router.presentSheet(.createSession(campaignId: campaignId))
    }

    public func openCharacter(_ character: Character) {
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        container.router.pushCharacterFromCampaign(character.id)
    }

    public func openSession(_ session: SessionLog) {
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        container.router.pushSessionDetail(session.id)
    }

    /// 【业务意图】：直达指定团务的「开团指挥台（Session Console）」。
    public func openSessionConsole(_ session: SessionLog) {
        container.sensoryDispatcher.dispatch(.brassLatch)
        container.router.pushSessionConsole(session.id)
    }

    /// 【业务意图】：快捷进入本战役正在进行中或最新一幕的开团台；若尚无团务则自动创建一个默认第 1 幕。
    public func openPrimarySessionConsole() {
        container.sensoryDispatcher.dispatch(.brassLatch)
        if let active = sessions.first(where: {
            $0.runtimeProfile.runtimeStatus == .running || $0.runtimeProfile.runtimeStatus == .paused
        }) ?? sessions.first {
            container.router.pushSessionConsole(active.id)
            return
        }
        let nextNum = (try? container.sessionRepository.nextSessionNumber(campaignId: campaignId)) ?? 1
        let newSession = SessionLog(
            campaignId: campaignId,
            sessionNumber: nextNum,
            title: "第 \(nextNum) 幕开团台",
            durationMinutes: 0,
            phase: .planned,
            participatingCharacterIds: characters.map(\.id)
        )
        let cmd = CreateSessionCommand(
            session: newSession,
            repository: container.sessionRepository,
            eventBus: container.eventBus
        )
        try? container.commandHistory.perform(cmd)
        container.router.pushSessionConsole(newSession.id)
    }

    public func openNPC(_ npc: NPC) {
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        container.router.pushWikiEntry(campaignId: campaignId, kind: .npc, entityId: npc.id)
    }

    /// 【业务意图】：打开战役设定集 Wiki 总控台（可指定默认分栏）。
    public func openWiki(tab: WikiEntityKind = .npc) {
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        container.router.pushWikiHub(campaignId: campaignId, initialTab: tab)
    }

    /// 【业务意图】：打开战役「星图关系网」画布。
    public func openConstellation() {
        container.sensoryDispatcher.dispatch(.brassLatch)
        container.router.pushConstellation(campaignId: campaignId)
    }

    /// 【业务意图】：打开战役「编年史时间线」。
    public func openChronicle() {
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        container.router.pushChronicle(campaignId: campaignId)
    }

    /// 【业务意图】：打开「GM 备团工坊」。
    public func openGMPrep() {
        container.sensoryDispatcher.dispatch(.brassLatch)
        container.router.pushGMPrep(campaignId: campaignId)
    }

    /// 【业务意图】：打开限定当前战役的全站档案检索。
    public func openGlobalSearch() {
        container.sensoryDispatcher.dispatch(.brassLatch)
        container.router.pushGlobalSearch(campaignId: campaignId)
    }

    /// 【业务意图】：直接进入指定战斗遭遇的先攻指挥台。
    public func openCombatEncounter(_ encounter: CombatEncounter) {
        container.sensoryDispatcher.dispatch(.brassLatch)
        container.router.pushCombatFromCampaign(encounter.id)
    }

    /// 【业务意图】：在战役视角一键开启关联本战役的快捷奥术骰盘。
    public func openCampaignQuickDice() {
        container.sensoryDispatcher.dispatch(.brassLatch)
        container.router.presentSheet(
            .quickDiceRoller(
                DiceQuickLaunchContext(
                    campaignId: campaignId,
                    rollerName: campaign?.userRole == .gameMaster ? "GM 主持人" : "冒险小队",
                    label: "\(campaign?.title ?? "战役") 桌面检定",
                    expression: campaign?.rulesetKind == .eldritchMystery ? "1d100" : "1d20+3",
                    sceneTag: "战役桌台"
                )
            )
        )
    }

    public func requestDeleteCampaign() {
        guard let campaign else { return }
        container.sensoryDispatcher.dispatch(.waxSealStamp)
        container.router.presentConfirm(
            ConfirmDialogPayload(
                title: "销毁战役《\(campaign.title)》？",
                message: "将移除此战役及下属团务日志与设定集档案；删除后可通过底部撤销条一键还原。",
                confirmTitle: "确认删除",
                cancelTitle: "暂且搁置",
                isDestructive: true
            ) { [weak self] in
                guard let self else { return }
                self.container.router.dismissConfirm()
                do {
                    try self.container.commandHistory.perform(
                        self.container.makeDeleteCampaignCommand(for: campaign)
                    )
                    if !self.container.router.campaignPath.isEmpty {
                        self.container.router.campaignPath.removeLast()
                    }
                } catch {
                    self.container.router.showToast("删除失败：\(error.localizedDescription)", tone: .crimsonAlert)
                }
            }
        )
    }
}

// MARK: - 3. 战役创建/编辑表单 ViewModel

/// 【职责说明】：管理战役创建与编辑表单的输入状态、规则流派预览、校验与可撤销提交。
/// 【设计模式】：MVVM ViewModel + 命令构建。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
@Observable
public final class CampaignEditorViewModel {
    private let container: AppContainer
    private let originalCampaign: Campaign?

    public var title: String
    public var subtitle: String
    public var synopsis: String
    public var rulesetKind: RulesetKind
    public var customRulesetName: String
    public var userRole: TableRole
    public var phase: CampaignPhase
    public var emblem: ArcaneEmblem
    public var accentHex: String
    public var worldEra: String
    public var currentInGameDate: String
    public var sessionCadence: String
    public var houseRulesNotes: String
    public var tagsInput: String

    public var titleError: String?
    public var customRulesetError: String?

    public var isEditing: Bool { originalCampaign != nil }

    public init(container: AppContainer, editing campaign: Campaign? = nil) {
        self.container = container
        self.originalCampaign = campaign

        if let campaign {
            self.title = campaign.title
            self.subtitle = campaign.subtitle
            self.synopsis = campaign.synopsis
            self.rulesetKind = campaign.rulesetKind
            self.customRulesetName = campaign.customRulesetName
            self.userRole = campaign.userRole
            self.phase = campaign.phase
            self.emblem = campaign.emblem
            self.accentHex = campaign.accentHex
            self.worldEra = campaign.worldEra
            self.currentInGameDate = campaign.currentInGameDate
            self.sessionCadence = campaign.sessionCadence
            self.houseRulesNotes = campaign.houseRulesNotes
            self.tagsInput = campaign.tags.joined(separator: "，")
        } else {
            self.title = ""
            self.subtitle = ""
            self.synopsis = ""
            self.rulesetKind = container.preferencesStore.preferredDefaultRuleset
            self.customRulesetName = ""
            self.userRole = container.preferencesStore.preferredDefaultRole
            self.phase = .active
            self.emblem = .astrolabe
            self.accentHex = "#C89B54"
            self.worldEra = "星钟历"
            self.currentInGameDate = "初秋朔日"
            self.sessionCadence = "每周一团"
            self.houseRulesNotes = ""
            self.tagsInput = ""
        }
    }

    /// 实时展示当前所选规则流派的默认属性预览。
    public var selectedStrategyPreview: any IRulesetStrategy {
        container.rulesetRegistry.strategy(for: rulesetKind)
    }

    @discardableResult
    public func save() -> Bool {
        titleError = nil
        customRulesetError = nil

        let parsedTags = tagsInput
            .split { $0 == "," || $0 == "，" || $0 == "、" }
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let now = Date()
        let draft = Campaign(
            id: originalCampaign?.id ?? UUID(),
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            subtitle: subtitle.trimmingCharacters(in: .whitespacesAndNewlines),
            synopsis: synopsis.trimmingCharacters(in: .whitespacesAndNewlines),
            rulesetKind: rulesetKind,
            customRulesetName: customRulesetName.trimmingCharacters(in: .whitespacesAndNewlines),
            userRole: userRole,
            phase: phase,
            accentHex: accentHex,
            emblem: emblem,
            worldEra: worldEra.trimmingCharacters(in: .whitespacesAndNewlines),
            currentInGameDate: currentInGameDate.trimmingCharacters(in: .whitespacesAndNewlines),
            sessionCadence: sessionCadence.trimmingCharacters(in: .whitespacesAndNewlines),
            houseRulesNotes: houseRulesNotes.trimmingCharacters(in: .whitespacesAndNewlines),
            tags: parsedTags,
            isSample: originalCampaign?.isSample ?? false,
            createdAt: originalCampaign?.createdAt ?? now,
            updatedAt: now,
            lastPlayedAt: originalCampaign?.lastPlayedAt
        )

        do {
            try DomainValidator.validate(draft)
            if let originalCampaign {
                let cmd = UpdateCampaignCommand(
                    previous: originalCampaign,
                    updated: draft,
                    repository: container.campaignRepository,
                    eventBus: container.eventBus
                )
                try container.commandHistory.perform(cmd)
                container.router.showToast("战役《\(draft.title)》已修订", tone: .emeraldSuccess)
            } else {
                let cmd = CreateCampaignCommand(
                    campaign: draft,
                    repository: container.campaignRepository,
                    eventBus: container.eventBus
                )
                try container.commandHistory.perform(cmd)
                container.router.showToast("新战役《\(draft.title)》已立卷", tone: .emeraldSuccess)
            }
            container.router.dismissSheet()
            return true
        } catch let error as DomainValidationError {
            container.sensoryDispatcher.dispatch(.waxSealStamp)
            if error.field == "title" {
                titleError = error.message
            } else if error.field == "customRulesetName" {
                customRulesetError = error.message
            } else {
                container.router.showToast(error.message, tone: .crimsonAlert)
            }
            return false
        } catch {
            container.router.showToast("保存战役失败：\(error.localizedDescription)", tone: .crimsonAlert)
            return false
        }
    }
}
