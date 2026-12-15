//
//  AppContainer.swift
//  LoomTable
//
//  【职责说明】：依赖注入组合根（Composition Root）与用户偏好存储抽象，负责组装全应用服务图谱。
//  【设计模式】：组合根 (Composition Root) + 依赖倒置原则 (DIP) + 工厂模式。
//  【设计原则】：遵循依赖倒置原则 (DIP) 与里氏替换原则 (LSP)，支持生产持久态与测试内存态一键切换。
//

import Foundation
import Observation
import SwiftData

/// 【职责说明】：用户基础偏好持久化抽象契约。
/// 【设计模式】：仓储/存储抽象。
/// 【设计原则】：遵循依赖倒置原则 (DIP) 与接口隔离原则 (ISP)。
@MainActor
public protocol IUserPreferencesStore: AnyObject {
    var hasCompletedOnboarding: Bool { get set }
    var preferredThemeMode: ArcaneThemeMode { get set }
    var preferredDefaultRole: TableRole { get set }
    var preferredDefaultRuleset: RulesetKind { get set }
    var hapticsEnabled: Bool { get set }
    var soundEffectsEnabled: Bool { get set }
}

/// 【职责说明】：基于 `UserDefaults` 的生产环境偏好存储实现。
/// 【设计模式】：适配器模式 (Adapter)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与里氏替换原则 (LSP)。
@MainActor
public final class UserDefaultsPreferencesStore: IUserPreferencesStore {
    private let defaults: UserDefaults

    private enum Keys {
        static let hasCompletedOnboarding = "loomtable.pref.hasCompletedOnboarding"
        static let preferredThemeMode = "loomtable.pref.preferredThemeMode"
        static let preferredDefaultRole = "loomtable.pref.preferredDefaultRole"
        static let preferredDefaultRuleset = "loomtable.pref.preferredDefaultRuleset"
        static let hapticsEnabled = "loomtable.pref.hapticsEnabled"
        static let soundEffectsEnabled = "loomtable.pref.soundEffectsEnabled"
    }

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public var hasCompletedOnboarding: Bool {
        get { defaults.bool(forKey: Keys.hasCompletedOnboarding) }
        set { defaults.set(newValue, forKey: Keys.hasCompletedOnboarding) }
    }

    public var preferredThemeMode: ArcaneThemeMode {
        get {
            guard let raw = defaults.string(forKey: Keys.preferredThemeMode),
                  let mode = ArcaneThemeMode(rawValue: raw) else {
                return .midnightAtlas
            }
            return mode
        }
        set { defaults.set(newValue.rawValue, forKey: Keys.preferredThemeMode) }
    }

    public var preferredDefaultRole: TableRole {
        get {
            guard let raw = defaults.string(forKey: Keys.preferredDefaultRole),
                  let role = TableRole(rawValue: raw) else {
                return .gameMaster
            }
            return role
        }
        set { defaults.set(newValue.rawValue, forKey: Keys.preferredDefaultRole) }
    }

    public var preferredDefaultRuleset: RulesetKind {
        get {
            guard let raw = defaults.string(forKey: Keys.preferredDefaultRuleset),
                  let kind = RulesetKind(rawValue: raw) else {
                return .classicFantasy
            }
            return kind
        }
        set { defaults.set(newValue.rawValue, forKey: Keys.preferredDefaultRuleset) }
    }

    public var hapticsEnabled: Bool {
        get {
            if defaults.object(forKey: Keys.hapticsEnabled) == nil { return true }
            return defaults.bool(forKey: Keys.hapticsEnabled)
        }
        set { defaults.set(newValue, forKey: Keys.hapticsEnabled) }
    }

    public var soundEffectsEnabled: Bool {
        get {
            if defaults.object(forKey: Keys.soundEffectsEnabled) == nil { return true }
            return defaults.bool(forKey: Keys.soundEffectsEnabled)
        }
        set { defaults.set(newValue, forKey: Keys.soundEffectsEnabled) }
    }
}

/// 【职责说明】：内存版用户偏好存储，专为单元测试与 `--uitesting` 隔离运行提供干净初始态。
/// 【设计模式】：测试替身 (Fake Store)。
/// 【设计原则】：遵循里氏替换原则 (LSP)。
@MainActor
public final class InMemoryPreferencesStore: IUserPreferencesStore {
    public var hasCompletedOnboarding: Bool
    public var preferredThemeMode: ArcaneThemeMode
    public var preferredDefaultRole: TableRole
    public var preferredDefaultRuleset: RulesetKind
    public var hapticsEnabled: Bool
    public var soundEffectsEnabled: Bool

    public init(
        hasCompletedOnboarding: Bool = false,
        preferredThemeMode: ArcaneThemeMode = .midnightAtlas,
        preferredDefaultRole: TableRole = .gameMaster,
        preferredDefaultRuleset: RulesetKind = .classicFantasy,
        hapticsEnabled: Bool = true,
        soundEffectsEnabled: Bool = true
    ) {
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.preferredThemeMode = preferredThemeMode
        self.preferredDefaultRole = preferredDefaultRole
        self.preferredDefaultRuleset = preferredDefaultRuleset
        self.hapticsEnabled = hapticsEnabled
        self.soundEffectsEnabled = soundEffectsEnabled
    }
}

/// 【职责说明】：运行环境模式枚举。
/// 【设计模式】：工厂配置键。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum AppEnvironmentMode: Sendable {
    /// 生产磁盘持久化 + 真实触觉与音频合成
    case production
    /// SwiftData 内存持久化 + 无副作用测试多感官引擎
    case inMemoryTesting
}

/// 【职责说明】：全应用唯一依赖注入组合根，统一装配仓储、命令栈、事件总线、策略注册表、主题管理器、多感官引擎与路由。
/// 【设计模式】：依赖注入组合根 (Composition Root) + 抽象工厂协同。
/// 【设计原则】：遵循依赖倒置原则 (DIP) 与迪米特法则 (LoD)。
@MainActor
@Observable
public final class AppContainer {
    public let environmentMode: AppEnvironmentMode
    public let modelContainer: ModelContainer?
    public let preferencesStore: any IUserPreferencesStore

    // 领域基础设施
    public let eventBus: any IDomainEventBus
    public let commandHistory: CommandHistoryManager
    public let rulesetRegistry: RulesetStrategyRegistry
    public let moduleRegistry: AtlasModuleRegistry
    public let router: AppRouter

    // 设计系统主题管理器
    public let themeManager: ArcaneThemeManager

    // 多感官反馈调度器与事件观察者
    public let sensoryDispatcher: any ISensoryFeedbackDispatcher
    private var sensoryObserver: SensoryDomainEventObserver?

    // Step 5: 桌面 Widget 快照仓库、灵动岛控制器与自动同步观察者
    public let widgetSnapshotStore: SharedWidgetSnapshotStore
    public let liveActivityController: any ILiveActivitySessionController
    public let widgetSyncObserver: WidgetAndLiveActivitySyncObserver

    // 全量细粒度仓储接口（DIP 暴露协议而非具体实现）
    public let campaignRepository: any ICampaignRepository
    public let sessionRepository: any ISessionLogRepository
    public let characterRepository: any ICharacterRepository
    public let npcRepository: any INPCRepository
    public let locationRepository: any ILocationRepository
    public let questRepository: any IQuestRepository
    public let itemRepository: any IItemRepository
    public let factionRepository: any IFactionRepository
    public let diceRollRepository: any IDiceRollRepository
    public let dicePresetRepository: any IDicePresetRepository
    public let encounterRepository: any ICombatEncounterRepository
    public let chronicleRepository: any IChronicleEventRepository
    public let wikiVisitRepository: any IWikiVisitRepository
    public let aggregateRepository: any IAtlasAggregateQueryRepository

    /// 是否处于 `--uitesting` 自动化运行模式（用于物理骰快速收敛与无阻滞交互）
    public let isUITestingFastPhysics: Bool

    /// 当前是否已通过 Onboarding 进入主桌台
    public var hasCompletedOnboarding: Bool

    public init(
        environmentMode: AppEnvironmentMode = .production,
        skipOnboardingOverride: Bool = false
    ) {
        self.environmentMode = environmentMode
        self.isUITestingFastPhysics = CommandLine.arguments.contains("--uitesting")
        let eventBus = DomainEventBus()
        self.eventBus = eventBus
        self.commandHistory = CommandHistoryManager(maxDepth: 40, eventBus: eventBus)
        self.rulesetRegistry = RulesetStrategyRegistry()
        self.moduleRegistry = AtlasModuleRegistry()
        self.router = AppRouter()

        switch environmentMode {
        case .production:
            let prefs = UserDefaultsPreferencesStore()
            self.preferencesStore = prefs
            self.hasCompletedOnboarding = skipOnboardingOverride ? true : prefs.hasCompletedOnboarding
            self.themeManager = ArcaneThemeManager(initialMode: prefs.preferredThemeMode)

            let container = try! LoomTableSchema.makeModelContainer(inMemory: false, useSharedGroup: true)
            self.modelContainer = container
            let context = container.mainContext

            let campaignRepo = SwiftDataCampaignRepository(context: context)
            let sessionRepo = SwiftDataSessionLogRepository(context: context)
            let charRepo = SwiftDataCharacterRepository(context: context)
            let npcRepo = SwiftDataNPCRepository(context: context)
            let locRepo = SwiftDataLocationRepository(context: context)
            let questRepo = SwiftDataQuestRepository(context: context)
            let itemRepo = SwiftDataItemRepository(context: context)
            let factionRepo = SwiftDataFactionRepository(context: context)
            let rollRepo = SwiftDataDiceRollRepository(context: context)
            let presetRepo = SwiftDataDicePresetRepository(context: context)
            let encRepo = SwiftDataCombatEncounterRepository(context: context)
            let chronRepo = SwiftDataChronicleEventRepository(context: context)
            let visitRepo = SwiftDataWikiVisitRepository(context: context)
            let aggRepo = SwiftDataAtlasAggregateRepository(context: context)

            self.campaignRepository = campaignRepo
            self.sessionRepository = sessionRepo
            self.characterRepository = charRepo
            self.npcRepository = npcRepo
            self.locationRepository = locRepo
            self.questRepository = questRepo
            self.itemRepository = itemRepo
            self.factionRepository = factionRepo
            self.diceRollRepository = rollRepo
            self.dicePresetRepository = presetRepo
            self.encounterRepository = encRepo
            self.chronicleRepository = chronRepo
            self.wikiVisitRepository = visitRepo
            self.aggregateRepository = aggRepo

            let tactile = CoreHapticsTactileEngine()
            let acoustic = ProceduralAudioSynthEngine()
            let dispatcher = SensoryFeedbackDispatcher(
                tactileEngine: tactile,
                acousticEngine: acoustic,
                hapticsEnabled: prefs.hapticsEnabled,
                soundEnabled: prefs.soundEffectsEnabled
            )
            self.sensoryDispatcher = dispatcher

            let snapStore = SharedWidgetSnapshotStore()
            let liveCtrl = ActivityKitLiveActivityController()
            self.widgetSnapshotStore = snapStore
            self.liveActivityController = liveCtrl
            self.widgetSyncObserver = WidgetAndLiveActivitySyncObserver(
                eventBus: eventBus,
                snapshotStore: snapStore,
                liveActivityController: liveCtrl,
                campaignRepository: campaignRepo,
                sessionRepository: sessionRepo,
                characterRepository: charRepo,
                questRepository: questRepo,
                chronicleRepository: chronRepo,
                diceRollRepository: rollRepo,
                encounterRepository: encRepo,
                npcRepository: npcRepo,
                factionRepository: factionRepo,
                themeManager: self.themeManager,
                isTestingEnvironment: false
            )

        case .inMemoryTesting:
            let prefs = InMemoryPreferencesStore(hasCompletedOnboarding: skipOnboardingOverride)
            self.preferencesStore = prefs
            self.hasCompletedOnboarding = skipOnboardingOverride
            self.themeManager = ArcaneThemeManager(initialMode: prefs.preferredThemeMode)

            let container = try! LoomTableSchema.makeModelContainer(inMemory: true)
            self.modelContainer = container
            let context = container.mainContext

            let campaignRepo = SwiftDataCampaignRepository(context: context)
            let sessionRepo = SwiftDataSessionLogRepository(context: context)
            let charRepo = SwiftDataCharacterRepository(context: context)
            let npcRepo = SwiftDataNPCRepository(context: context)
            let locRepo = SwiftDataLocationRepository(context: context)
            let questRepo = SwiftDataQuestRepository(context: context)
            let itemRepo = SwiftDataItemRepository(context: context)
            let factionRepo = SwiftDataFactionRepository(context: context)
            let rollRepo = SwiftDataDiceRollRepository(context: context)
            let presetRepo = SwiftDataDicePresetRepository(context: context)
            let encRepo = SwiftDataCombatEncounterRepository(context: context)
            let chronRepo = SwiftDataChronicleEventRepository(context: context)
            let visitRepo = SwiftDataWikiVisitRepository(context: context)
            let aggRepo = SwiftDataAtlasAggregateRepository(context: context)

            self.campaignRepository = campaignRepo
            self.sessionRepository = sessionRepo
            self.characterRepository = charRepo
            self.npcRepository = npcRepo
            self.locationRepository = locRepo
            self.questRepository = questRepo
            self.itemRepository = itemRepo
            self.factionRepository = factionRepo
            self.diceRollRepository = rollRepo
            self.dicePresetRepository = presetRepo
            self.encounterRepository = encRepo
            self.chronicleRepository = chronRepo
            self.wikiVisitRepository = visitRepo
            self.aggregateRepository = aggRepo

            let dispatcher = SensoryFeedbackDispatcher(
                tactileEngine: NoOpTactileEngine(),
                acousticEngine: NoOpAcousticEngine(),
                hapticsEnabled: false,
                soundEnabled: false
            )
            self.sensoryDispatcher = dispatcher

            let isolatedDir = FileManager.default.temporaryDirectory
                .appendingPathComponent("LoomTableTestWidgetStore-\(UUID().uuidString)", isDirectory: true)
            let snapStore = SharedWidgetSnapshotStore(baseDirectoryURL: isolatedDir)
            let liveCtrl = InMemoryLiveActivityController()
            self.widgetSnapshotStore = snapStore
            self.liveActivityController = liveCtrl
            self.widgetSyncObserver = WidgetAndLiveActivitySyncObserver(
                eventBus: eventBus,
                snapshotStore: snapStore,
                liveActivityController: liveCtrl,
                campaignRepository: campaignRepo,
                sessionRepository: sessionRepo,
                characterRepository: charRepo,
                questRepository: questRepo,
                chronicleRepository: chronRepo,
                diceRollRepository: rollRepo,
                encounterRepository: encRepo,
                npcRepository: npcRepo,
                factionRepository: factionRepo,
                themeManager: self.themeManager,
                isTestingEnvironment: true
            )
        }

        self.sensoryObserver = SensoryDomainEventObserver(
            eventBus: eventBus,
            dispatcher: self.sensoryDispatcher
        )

        if environmentMode == .production {
            _ = widgetSyncObserver.ingestPendingWidgetRollsIfNeeded(commandHistory: commandHistory)
            widgetSyncObserver.refreshSnapshotAndLiveActivities()
        }
    }

    /// 【业务意图】：构建加载原创示例战役的标准化命令对象。
    public func makeLoadSampleCommand() -> LoadSampleAtlasCommand {
        LoadSampleAtlasCommand(
            campaignRepository: campaignRepository,
            sessionRepository: sessionRepository,
            characterRepository: characterRepository,
            npcRepository: npcRepository,
            locationRepository: locationRepository,
            questRepository: questRepository,
            itemRepository: itemRepository,
            factionRepository: factionRepository,
            diceRollRepository: diceRollRepository,
            encounterRepository: encounterRepository,
            chronicleRepository: chronicleRepository,
            eventBus: eventBus
        )
    }

    /// 【业务意图】：构建删除指定战役并支持全量级联撤销的命令对象。
    public func makeDeleteCampaignCommand(for campaign: Campaign) -> DeleteCampaignCommand {
        DeleteCampaignCommand(
            campaign: campaign,
            campaignRepository: campaignRepository,
            sessionRepository: sessionRepository,
            characterRepository: characterRepository,
            npcRepository: npcRepository,
            locationRepository: locationRepository,
            questRepository: questRepository,
            itemRepository: itemRepository,
            factionRepository: factionRepository,
            encounterRepository: encounterRepository,
            chronicleRepository: chronicleRepository,
            eventBus: eventBus
        )
    }

    /// 【业务意图】：完成 Onboarding 引导并持久化默认偏好，同时广播领域事件。
    public func completeOnboarding(
        preferredRole: TableRole,
        preferredRuleset: RulesetKind,
        loadSampleCampaign: Bool
    ) {
        preferencesStore.preferredDefaultRole = preferredRole
        preferencesStore.preferredDefaultRuleset = preferredRuleset
        preferencesStore.hasCompletedOnboarding = true
        hasCompletedOnboarding = true

        if loadSampleCampaign {
            let hasSample = (try? campaignRepository.hasSampleCampaign()) ?? false
            if !hasSample {
                try? commandHistory.perform(makeLoadSampleCommand())
            }
        }
        eventBus.publish(.onboardingCompleted(preferredRole: preferredRole, preferredRuleset: preferredRuleset))
    }

    /// 【业务意图】：切换「深墨星图 / 烛光羊皮纸」双主题模式并写入偏好。
    public func switchThemeMode(_ mode: ArcaneThemeMode) {
        preferencesStore.preferredThemeMode = mode
        themeManager.apply(mode: mode)
        eventBus.publish(.themeModeChanged(mode: mode))
    }

    /// 【业务意图】：更新触觉开关偏好并同步至反馈引擎。
    public func setHapticsEnabled(_ enabled: Bool) {
        preferencesStore.hapticsEnabled = enabled
        sensoryDispatcher.setHapticsEnabled(enabled)
    }

    /// 【业务意图】：更新音效开关偏好并同步至反馈引擎。
    public func setSoundEffectsEnabled(_ enabled: Bool) {
        preferencesStore.soundEffectsEnabled = enabled
        sensoryDispatcher.setSoundEnabled(enabled)
    }

    /// 【业务意图】：应用回到前台或桌面配置变更时，吸收小组件待落库掷骰并刷新小组件矩阵与灵动岛。
    public func syncCompanionEcosystem() {
        _ = widgetSyncObserver.ingestPendingWidgetRollsIfNeeded(commandHistory: commandHistory)
        widgetSyncObserver.refreshSnapshotAndLiveActivities()
    }

    /// 【业务意图】：处理来自 WidgetKit 小组件或灵动岛的 `loomtable://` 深链。
    public func handleIncomingURL(_ url: URL) {
        guard let deepLink = LoomTableDeepLink(url: url) else { return }
        if !hasCompletedOnboarding {
            hasCompletedOnboarding = true
        }
        var resolvedCampId: UUID?
        switch deepLink {
        case .sessionConsole(let sid, let cid),
             .sessionDetail(let sid, let cid),
             .sessionWrapUp(let sid, let cid):
            if cid == nil {
                resolvedCampId = (try? sessionRepository.fetchSession(id: sid))?.campaignId
            }
        default:
            break
        }
        router.handleDeepLink(deepLink, resolvedSessionCampaignId: resolvedCampId)
    }
}
