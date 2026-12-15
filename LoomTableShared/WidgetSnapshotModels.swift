//
//  WidgetSnapshotModels.swift
//  LoomTableShared
//
//  【职责说明】：定义 WidgetKit 四款小组件（下次团聚、战役脉搏、命运骰子、角色速览）及配套队列/偏好的跨进程共享快照模型。
//  【设计模式】：投影 DTO (Read-Only Projection Models)。
//  【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)，Widget Extension 仅消费此纯值对象，不直接耦合庞大领域图谱。
//

import Foundation

// MARK: - 1. 「下次团聚」小组件快照

/// 【职责说明】：「下次团聚」倒计时小组件的只读数据投影。
/// 【设计模式】：不可变值对象快照。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct NextGatheringSnapshot: Codable, Sendable, Equatable, Hashable {
    public let campaignId: UUID?
    public let campaignTitle: String
    public let sessionId: UUID?
    public let sessionHeadline: String
    public let scheduledStartAt: Date?
    public let isLiveSessionRunning: Bool
    public let liveSessionDurationLabel: String
    public let prepCompletedCount: Int
    public let prepTotalCount: Int
    public let agendaPreviews: [String]
    public let deepLinkURLString: String

    public init(
        campaignId: UUID? = nil,
        campaignTitle: String = "尚未创建战役",
        sessionId: UUID? = nil,
        sessionHeadline: String = "点击安排下一场开团",
        scheduledStartAt: Date? = nil,
        isLiveSessionRunning: Bool = false,
        liveSessionDurationLabel: String = "00:00",
        prepCompletedCount: Int = 0,
        prepTotalCount: Int = 0,
        agendaPreviews: [String] = [],
        deepLinkURLString: String = "loomtable://campaign"
    ) {
        self.campaignId = campaignId
        self.campaignTitle = campaignTitle
        self.sessionId = sessionId
        self.sessionHeadline = sessionHeadline
        self.scheduledStartAt = scheduledStartAt
        self.isLiveSessionRunning = isLiveSessionRunning
        self.liveSessionDurationLabel = liveSessionDurationLabel
        self.prepCompletedCount = max(0, prepCompletedCount)
        self.prepTotalCount = max(0, prepTotalCount)
        self.agendaPreviews = agendaPreviews
        self.deepLinkURLString = deepLinkURLString
    }

    /// 筹备完成百分比（0.0 ~ 1.0）。
    public var prepProgressRatio: Double {
        guard prepTotalCount > 0 else { return 0 }
        return min(1.0, max(0.0, Double(prepCompletedCount) / Double(prepTotalCount)))
    }

    /// 格式化的倒计时文案（如 `"3 天后"`、`"今日开团"` 或 `"正在开团"`）。
    public func countdownHeadline(referenceDate: Date = Date()) -> String {
        if isLiveSessionRunning {
            return "开团中 · \(liveSessionDurationLabel)"
        }
        guard let target = scheduledStartAt else {
            return "待定团期"
        }
        let interval = target.timeIntervalSince(referenceDate)
        if interval <= 0 {
            return "即将开团"
        }
        let hours = Int(interval / 3600)
        if hours < 24 {
            return "\(max(1, hours)) 小时后"
        }
        let days = Int(ceil(interval / 86400))
        return "\(days) 天后"
    }
}

// MARK: - 2. 「战役脉搏」小组件快照

/// 【职责说明】：「战役脉搏」小组件数据投影（进行中任务、未解悬念、历法双月与编年最新摘要）。
/// 【设计模式】：不可变值对象快照。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CampaignPulseSnapshot: Codable, Sendable, Equatable, Hashable {
    public let campaignId: UUID?
    public let campaignTitle: String
    public let inGameDateLabel: String
    public let moonPhaseSummary: String
    public let activeQuestCount: Int
    public let urgentQuestTitle: String
    public let unresolvedCliffhanger: String
    public let latestChronicleTitle: String
    public let latestChronicleSummary: String
    public let deepLinkURLString: String

    public init(
        campaignId: UUID? = nil,
        campaignTitle: String = "织局战役台",
        inGameDateLabel: String = "未定历法",
        moonPhaseSummary: String = "双月静悬",
        activeQuestCount: Int = 0,
        urgentQuestTitle: String = "暂无活跃任务",
        unresolvedCliffhanger: String = "暂无未解悬念，开团后将自动沉淀。",
        latestChronicleTitle: String = "编年尚待书写",
        latestChronicleSummary: String = "进入战役编年史记录第一条里程碑。",
        deepLinkURLString: String = "loomtable://campaign"
    ) {
        self.campaignId = campaignId
        self.campaignTitle = campaignTitle
        self.inGameDateLabel = inGameDateLabel
        self.moonPhaseSummary = moonPhaseSummary
        self.activeQuestCount = max(0, activeQuestCount)
        self.urgentQuestTitle = urgentQuestTitle
        self.unresolvedCliffhanger = unresolvedCliffhanger
        self.latestChronicleTitle = latestChronicleTitle
        self.latestChronicleSummary = latestChronicleSummary
        self.deepLinkURLString = deepLinkURLString
    }
}

// MARK: - 3. 「命运骰子」小组件快照与待落库队列

/// 【职责说明】：桌面命运骰子小组件的可点按预设槽位。
/// 【设计模式】：不可变值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WidgetFateDiePreset: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: String
    public let title: String
    public let expression: String
    public let accentHex: String

    public init(id: String, title: String, expression: String, accentHex: String = "#C89B54") {
        self.id = id
        self.title = title
        self.expression = expression
        self.accentHex = accentHex
    }

    public static let defaultPresets: [WidgetFateDiePreset] = [
        WidgetFateDiePreset(id: "fate.d20", title: "命运检定", expression: "1d20", accentHex: "#C89B54"),
        WidgetFateDiePreset(id: "fate.adv", title: "优势掷骰", expression: "2d20kh1", accentHex: "#3D8B74"),
        WidgetFateDiePreset(id: "fate.init", title: "快速先攻", expression: "1d20+3", accentHex: "#DF7435"),
        WidgetFateDiePreset(id: "fate.dmg", title: "战刃重击", expression: "2d6+4", accentHex: "#B54434")
    ]
}

/// 【职责说明】：命运骰子小组件即时投掷并展示的最新结果。
/// 【设计模式】：不可变值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WidgetFateRollOutcome: Codable, Sendable, Equatable, Hashable {
    public let label: String
    public let expression: String
    public let totalResult: Int
    public let detailSummary: String
    public let isCriticalSuccess: Bool
    public let isCriticalFailure: Bool
    public let rolledAt: Date

    public init(
        label: String,
        expression: String,
        totalResult: Int,
        detailSummary: String,
        isCriticalSuccess: Bool = false,
        isCriticalFailure: Bool = false,
        rolledAt: Date = Date()
    ) {
        self.label = label
        self.expression = expression
        self.totalResult = totalResult
        self.detailSummary = detailSummary
        self.isCriticalSuccess = isCriticalSuccess
        self.isCriticalFailure = isCriticalFailure
        self.rolledAt = rolledAt
    }
}

/// 【职责说明】：「命运骰子」小组件的完整投影状态。
/// 【设计模式】：不可变值对象快照。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct FateDiceWidgetSnapshot: Codable, Sendable, Equatable, Hashable {
    public var activeCampaignId: UUID?
    public var presets: [WidgetFateDiePreset]
    public var selectedPresetIndex: Int
    public var latestOutcome: WidgetFateRollOutcome?
    public var recentSummaries: [String]
    public var deepLinkURLString: String

    public init(
        activeCampaignId: UUID? = nil,
        presets: [WidgetFateDiePreset] = WidgetFateDiePreset.defaultPresets,
        selectedPresetIndex: Int = 0,
        latestOutcome: WidgetFateRollOutcome? = nil,
        recentSummaries: [String] = [],
        deepLinkURLString: String = "loomtable://dice/roll"
    ) {
        self.activeCampaignId = activeCampaignId
        self.presets = presets.isEmpty ? WidgetFateDiePreset.defaultPresets : presets
        self.selectedPresetIndex = max(0, selectedPresetIndex)
        self.latestOutcome = latestOutcome
        self.recentSummaries = recentSummaries
        self.deepLinkURLString = deepLinkURLString
    }

    public var currentPreset: WidgetFateDiePreset {
        guard !presets.isEmpty else { return WidgetFateDiePreset.defaultPresets[0] }
        return presets[selectedPresetIndex % presets.count]
    }
}

/// 【职责说明】：在小组件进程内点击投掷后暂存的离线队列条目，主 App 进入前台后自动落入 SwiftData `DiceRollRecord`。
/// 【设计模式】：异步命令队列载荷。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct PendingWidgetDiceRoll: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public let campaignId: UUID?
    public let label: String
    public let expression: String
    public let dieSides: Int
    public let allFaceValues: [Int]
    public let keptFaceValues: [Int]
    public let modifier: Int
    public let totalResult: Int
    public let isCriticalSuccess: Bool
    public let isCriticalFailure: Bool
    public let rolledAt: Date

    public init(
        id: UUID = UUID(),
        campaignId: UUID? = nil,
        label: String,
        expression: String,
        dieSides: Int,
        allFaceValues: [Int],
        keptFaceValues: [Int],
        modifier: Int,
        totalResult: Int,
        isCriticalSuccess: Bool,
        isCriticalFailure: Bool,
        rolledAt: Date = Date()
    ) {
        self.id = id
        self.campaignId = campaignId
        self.label = label
        self.expression = expression
        self.dieSides = dieSides
        self.allFaceValues = allFaceValues
        self.keptFaceValues = keptFaceValues
        self.modifier = modifier
        self.totalResult = totalResult
        self.isCriticalSuccess = isCriticalSuccess
        self.isCriticalFailure = isCriticalFailure
        self.rolledAt = rolledAt
    }
}

// MARK: - 4. 「角色速览」小组件快照

/// 【职责说明】：「角色速览」小组件及锁屏三形态（圆形/矩形/行内）的只读数据投影。
/// 【设计模式】：不可变值对象快照。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CharacterGlanceSnapshot: Codable, Sendable, Equatable, Hashable {
    public let characterId: UUID?
    public let name: String
    public let archetypeSubtitle: String
    public let levelOrTier: Int
    public let currentHP: Int
    public let maxHP: Int
    public let temporaryHP: Int
    public let armorClass: Int
    public let spellSlotsRemaining: Int
    public let spellSlotsMax: Int
    public let spellSlotBreakdownText: String
    public let activeConditions: [String]
    public let concentrationSpellName: String?
    public let accentHex: String
    public let deepLinkURLString: String

    public init(
        characterId: UUID? = nil,
        name: String = "未指定角色",
        archetypeSubtitle: String = "常备冒险者",
        levelOrTier: Int = 1,
        currentHP: Int = 10,
        maxHP: Int = 10,
        temporaryHP: Int = 0,
        armorClass: Int = 12,
        spellSlotsRemaining: Int = 0,
        spellSlotsMax: Int = 0,
        spellSlotBreakdownText: String = "无施法晶槽",
        activeConditions: [String] = [],
        concentrationSpellName: String? = nil,
        accentHex: String = "#C89B54",
        deepLinkURLString: String = "loomtable://campaign"
    ) {
        self.characterId = characterId
        self.name = name
        self.archetypeSubtitle = archetypeSubtitle
        self.levelOrTier = max(1, levelOrTier)
        self.currentHP = max(0, currentHP)
        self.maxHP = max(1, maxHP)
        self.temporaryHP = max(0, temporaryHP)
        self.armorClass = max(0, armorClass)
        self.spellSlotsRemaining = max(0, spellSlotsRemaining)
        self.spellSlotsMax = max(0, spellSlotsMax)
        self.spellSlotBreakdownText = spellSlotBreakdownText
        self.activeConditions = activeConditions
        self.concentrationSpellName = concentrationSpellName
        self.accentHex = accentHex
        self.deepLinkURLString = deepLinkURLString
    }

    public var hpRatio: Double {
        min(1.0, max(0.0, Double(currentHP) / Double(max(1, maxHP))))
    }

    public var isCriticalCondition: Bool {
        Double(currentHP) <= Double(maxHP) * 0.30
    }
}

// MARK: - 5. 小组件陪伴偏好与总矩阵快照

/// 【职责说明】：用户在桌面生态配置中指定的默认追踪战役、角色与主题偏好。
/// 【设计模式】：持久化偏好值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct WidgetCompanionPreferences: Codable, Sendable, Equatable, Hashable {
    public var pinnedCampaignId: UUID?
    public var pinnedCharacterId: UUID?
    public var customFatePresets: [WidgetFateDiePreset]
    public var preferDarkWidgetTheme: Bool

    public init(
        pinnedCampaignId: UUID? = nil,
        pinnedCharacterId: UUID? = nil,
        customFatePresets: [WidgetFateDiePreset] = WidgetFateDiePreset.defaultPresets,
        preferDarkWidgetTheme: Bool = true
    ) {
        self.pinnedCampaignId = pinnedCampaignId
        self.pinnedCharacterId = pinnedCharacterId
        self.customFatePresets = customFatePresets.isEmpty ? WidgetFateDiePreset.defaultPresets : customFatePresets
        self.preferDarkWidgetTheme = preferDarkWidgetTheme
    }
}

/// 【职责说明】：聚合四款 WidgetKit 小组件的统一总快照，由主 App 写入 App Group 并由 Widget Extension 原子读取。
/// 【设计模式】：组合投影根 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP) 与迪米特法则 (LoD)。
public struct WidgetMatrixSnapshot: Codable, Sendable, Equatable, Hashable {
    public var nextGathering: NextGatheringSnapshot
    public var campaignPulse: CampaignPulseSnapshot
    public var fateDice: FateDiceWidgetSnapshot
    public var characterGlance: CharacterGlanceSnapshot
    public var isDarkThemePreferred: Bool
    public var updatedAt: Date

    public init(
        nextGathering: NextGatheringSnapshot = NextGatheringSnapshot(),
        campaignPulse: CampaignPulseSnapshot = CampaignPulseSnapshot(),
        fateDice: FateDiceWidgetSnapshot = FateDiceWidgetSnapshot(),
        characterGlance: CharacterGlanceSnapshot = CharacterGlanceSnapshot(),
        isDarkThemePreferred: Bool = true,
        updatedAt: Date = Date()
    ) {
        self.nextGathering = nextGathering
        self.campaignPulse = campaignPulse
        self.fateDice = fateDice
        self.characterGlance = characterGlance
        self.isDarkThemePreferred = isDarkThemePreferred
        self.updatedAt = updatedAt
    }

    /// 供 Xcode Widget Gallery 与未开团初始态使用的 100% 原创预览快照。
    public static var samplePreview: WidgetMatrixSnapshot {
        let now = Date()
        let sampleCampId = UUID(uuidString: "A1000000-0000-0000-0000-000000000001")!
        let sampleSessId = UUID(uuidString: "A2000000-0000-0000-0000-000000000002")!
        let sampleCharId = UUID(uuidString: "A3000000-0000-0000-0000-000000000003")!
        return WidgetMatrixSnapshot(
            nextGathering: NextGatheringSnapshot(
                campaignId: sampleCampId,
                campaignTitle: "雾港星钟 · 潮汐密约",
                sessionId: sampleSessId,
                sessionHeadline: "第 03 幕 · 外礁星钟密室",
                scheduledStartAt: now.addingTimeInterval(3 * 86400),
                isLiveSessionRunning: false,
                liveSessionDurationLabel: "00:00",
                prepCompletedCount: 4,
                prepTotalCount: 6,
                agendaPreviews: [
                    "承接石堤黑曜石门扉悬念",
                    "检验老钟匠布伦南密档线索",
                    "预备盐冠打捞队遭遇战"
                ],
                deepLinkURLString: LoomTableDeepLink.gmPrepStudio(campaignId: sampleCampId).url.absoluteString
            ),
            campaignPulse: CampaignPulseSnapshot(
                campaignId: sampleCampId,
                campaignTitle: "雾港星钟 · 潮汐密约",
                inGameDateLabel: "星钟历 418 年 · 霜降月 15 日",
                moonPhaseSummary: "潮汐银月 · 盈凸月 78%",
                activeQuestCount: 3,
                urgentQuestTitle: "截断外礁逆向星钟共鸣",
                unresolvedCliffhanger: "石堤尽头的水雾散开，露出正缓缓开启的黑曜石门扉。",
                latestChronicleTitle: "渡口幽灯与潮汐密约",
                latestChronicleSummary: "测得外礁水下人工金属共振，锁定大退潮入塔时机。",
                deepLinkURLString: LoomTableDeepLink.chronicleTimeline(campaignId: sampleCampId).url.absoluteString
            ),
            fateDice: FateDiceWidgetSnapshot(
                activeCampaignId: sampleCampId,
                presets: WidgetFateDiePreset.defaultPresets,
                selectedPresetIndex: 0,
                latestOutcome: WidgetFateRollOutcome(
                    label: "奥秘与星象检定",
                    expression: "1d20+6",
                    totalResult: 24,
                    detailSummary: "[18] +6 = 24",
                    isCriticalSuccess: false,
                    isCriticalFailure: false,
                    rolledAt: now
                ),
                recentSummaries: [
                    "命运检定 1d20 → 17",
                    "优势掷骰 2d20kh1 → 19",
                    "战刃重击 2d6+4 → 13"
                ],
                deepLinkURLString: LoomTableDeepLink.diceWorkbench(expression: "1d20", label: "命运检定", campaignId: sampleCampId).url.absoluteString
            ),
            characterGlance: CharacterGlanceSnapshot(
                characterId: sampleCharId,
                name: "沈砚舟",
                archetypeSubtitle: "织星学者 · 星矩秘契",
                levelOrTier: 3,
                currentHP: 19,
                maxHP: 22,
                temporaryHP: 2,
                armorClass: 13,
                spellSlotsRemaining: 5,
                spellSlotsMax: 6,
                spellSlotBreakdownText: "1环 3/4 · 2环 2/2",
                activeConditions: ["星矩守护", "专注中"],
                concentrationSpellName: "星盘护盾",
                accentHex: "#C89B54",
                deepLinkURLString: LoomTableDeepLink.characterDetail(characterId: sampleCharId).url.absoluteString
            ),
            isDarkThemePreferred: true,
            updatedAt: now
        )
    }
}
