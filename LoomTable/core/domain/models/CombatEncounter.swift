//
//  CombatEncounter.swift
//  LoomTable
//
//  【职责说明】：定义先攻战斗遭遇（CombatEncounter）与参战单位（CombatantEntry）完整领域实体。
//  【设计模式】：聚合根与子实体模型，为后续先攻战斗追踪器提供完备的数据结构与顺位算法支撑。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import Foundation

/// 【职责说明】：表示先攻行动列表中的单个参战角色、怪物或环境机关单位。
/// 【设计模式】：子实体模型。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CombatantEntry: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public let encounterId: UUID
    public var linkedCharacterId: UUID?
    public var linkedNPCId: UUID?
    public var displayName: String
    public var side: CombatantSide
    public var initiativeScore: Int
    public var tieBreakerBonus: Int
    public var currentHP: Int
    public var maxHP: Int
    public var temporaryHP: Int
    public var armorClass: Int
    public var conditions: [CombatCondition]
    public var isConcentrating: Bool
    public var isHiddenFromPlayers: Bool
    public var hasActedThisRound: Bool
    public var notes: String
    public var templateId: String?
    public var concentrationSpellName: String
    public var deathSaveSuccesses: Int
    public var deathSaveFailures: Int
    public var isStabilized: Bool
    public var damageProfile: DamageAffinityProfile
    public var legendaryResistancesCurrent: Int
    public var legendaryResistancesMax: Int
    public var legendaryActionsCurrent: Int
    public var legendaryActionsMax: Int
    public var sortOrderOverride: Int?
    public var turnDurationSecondsAccumulated: Double

    public init(
        id: UUID = UUID(),
        encounterId: UUID,
        linkedCharacterId: UUID? = nil,
        linkedNPCId: UUID? = nil,
        displayName: String,
        side: CombatantSide = .enemy,
        initiativeScore: Int = 10,
        tieBreakerBonus: Int = 0,
        currentHP: Int = 10,
        maxHP: Int = 10,
        temporaryHP: Int = 0,
        armorClass: Int = 12,
        conditions: [CombatCondition] = [],
        isConcentrating: Bool = false,
        isHiddenFromPlayers: Bool = false,
        hasActedThisRound: Bool = false,
        notes: String = "",
        templateId: String? = nil,
        concentrationSpellName: String = "",
        deathSaveSuccesses: Int = 0,
        deathSaveFailures: Int = 0,
        isStabilized: Bool = false,
        damageProfile: DamageAffinityProfile = DamageAffinityProfile(),
        legendaryResistancesCurrent: Int = 0,
        legendaryResistancesMax: Int = 0,
        legendaryActionsCurrent: Int = 0,
        legendaryActionsMax: Int = 0,
        sortOrderOverride: Int? = nil,
        turnDurationSecondsAccumulated: Double = 0
    ) {
        self.id = id
        self.encounterId = encounterId
        self.linkedCharacterId = linkedCharacterId
        self.linkedNPCId = linkedNPCId
        self.displayName = displayName
        self.side = side
        self.initiativeScore = initiativeScore
        self.tieBreakerBonus = tieBreakerBonus
        let safeMax = max(1, maxHP)
        self.maxHP = safeMax
        self.currentHP = max(0, min(currentHP, safeMax))
        self.temporaryHP = max(0, temporaryHP)
        self.armorClass = max(0, armorClass)
        self.conditions = conditions
        self.isConcentrating = isConcentrating
        self.isHiddenFromPlayers = isHiddenFromPlayers
        self.hasActedThisRound = hasActedThisRound
        self.notes = notes
        self.templateId = templateId
        self.concentrationSpellName = concentrationSpellName
        self.deathSaveSuccesses = max(0, min(3, deathSaveSuccesses))
        self.deathSaveFailures = max(0, min(3, deathSaveFailures))
        self.isStabilized = isStabilized
        self.damageProfile = damageProfile
        self.legendaryResistancesMax = max(0, legendaryResistancesMax)
        self.legendaryResistancesCurrent = max(0, min(legendaryResistancesCurrent, max(0, legendaryResistancesMax)))
        self.legendaryActionsMax = max(0, legendaryActionsMax)
        self.legendaryActionsCurrent = max(0, min(legendaryActionsCurrent, max(0, legendaryActionsMax)))
        self.sortOrderOverride = sortOrderOverride
        self.turnDurationSecondsAccumulated = max(0, turnDurationSecondsAccumulated)
    }
}

/// 【职责说明】：表示一场先攻战斗遭遇聚合根，维护当前轮次、顺位指针、状态机阶段、编年战报与参战单位集合。
/// 【设计模式】：聚合根实体。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct CombatEncounter: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public let campaignId: UUID
    public var sessionId: UUID?
    public var title: String
    public var locationId: UUID?
    public var status: EncounterStatus
    public var currentRound: Int
    public var activeTurnIndex: Int
    public var environmentNotes: String
    public var combatants: [CombatantEntry]
    public let createdAt: Date
    public var updatedAt: Date
    public var phase: CombatStatePhase
    public var combatLog: [CombatChronicleEntry]
    public var turnTimerEnabled: Bool
    public var turnTimerLimitSeconds: Int
    public var syncedSessionId: UUID?
    public var difficultyRating: String

    public init(
        id: UUID = UUID(),
        campaignId: UUID,
        sessionId: UUID? = nil,
        title: String,
        locationId: UUID? = nil,
        status: EncounterStatus = .preparing,
        currentRound: Int = 1,
        activeTurnIndex: Int = 0,
        environmentNotes: String = "",
        combatants: [CombatantEntry] = [],
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        phase: CombatStatePhase? = nil,
        combatLog: [CombatChronicleEntry] = [],
        turnTimerEnabled: Bool = false,
        turnTimerLimitSeconds: Int = 60,
        syncedSessionId: UUID? = nil,
        difficultyRating: String = ""
    ) {
        self.id = id
        self.campaignId = campaignId
        self.sessionId = sessionId
        self.title = title
        self.locationId = locationId
        self.status = status
        self.currentRound = max(1, currentRound)
        self.activeTurnIndex = max(0, activeTurnIndex)
        self.environmentNotes = environmentNotes
        self.combatants = combatants
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        if let phase {
            self.phase = phase
        } else {
            switch status {
            case .preparing: self.phase = .idle
            case .active, .paused: self.phase = .turnActive
            case .resolved: self.phase = .concluded
            }
        }
        self.combatLog = combatLog
        self.turnTimerEnabled = turnTimerEnabled
        self.turnTimerLimitSeconds = max(10, turnTimerLimitSeconds)
        self.syncedSessionId = syncedSessionId
        self.difficultyRating = difficultyRating
    }

    /// 【业务意图】：按照桌面先攻顺序排序参战单位；若存在人工拖拽指定的顺位覆盖值，则优先尊重人工排序，否则按先攻降序→决胜加值降序→姓名稳定排序。
    public var orderedCombatants: [CombatantEntry] {
        combatants.sorted { lhs, rhs in
            switch (lhs.sortOrderOverride, rhs.sortOrderOverride) {
            case let (l?, r?):
                if l != r { return l < r }
            case (.some, .none):
                return true
            case (.none, .some):
                return false
            case (.none, .none):
                break
            }
            if lhs.initiativeScore != rhs.initiativeScore {
                return lhs.initiativeScore > rhs.initiativeScore
            }
            if lhs.tieBreakerBonus != rhs.tieBreakerBonus {
                return lhs.tieBreakerBonus > rhs.tieBreakerBonus
            }
            return lhs.displayName.localizedCompare(rhs.displayName) == .orderedAscending
        }
    }

    /// 【业务意图】：返回当前行动中且高亮的参战单位。
    public var activeCombatant: CombatantEntry? {
        let ordered = orderedCombatants
        guard ordered.indices.contains(activeTurnIndex) else { return nil }
        return ordered[activeTurnIndex]
    }
}
