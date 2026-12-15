//
//  DiceRoll.swift
//  LoomTable
//
//  【职责说明】：定义骰子投掷记录（DiceRoll）完整领域实体，供后续骰子引擎步骤持久化历史与统计。
//  【设计模式】：不可变事件记录值实体。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import Foundation

/// 【职责说明】：记录桌面或虚拟骰盘中的一次完整投掷请求及每颗骰子的结果明细。
/// 【设计模式】：领域实体。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct DiceRoll: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: UUID
    public var campaignId: UUID?
    public var sessionId: UUID?
    public var characterId: UUID?
    public var rollerName: String
    public var label: String
    public var expression: String
    public var mode: RollMode
    public var outcomes: [DieOutcome]
    public var modifier: Int
    public var totalResult: Int
    public var isCriticalSuccess: Bool
    public var isCriticalFailure: Bool
    public var isPrivateToGM: Bool
    public let rolledAt: Date
    public var sceneTag: String
    public var modifierBreakdown: [DiceModifierTrace]
    public var presetId: String?
    public var encounterId: UUID?
    public var dieMaterial: DiceMaterialKind

    public init(
        id: UUID = UUID(),
        campaignId: UUID? = nil,
        sessionId: UUID? = nil,
        characterId: UUID? = nil,
        rollerName: String,
        label: String = "",
        expression: String,
        mode: RollMode = .normal,
        outcomes: [DieOutcome] = [],
        modifier: Int = 0,
        totalResult: Int,
        isCriticalSuccess: Bool = false,
        isCriticalFailure: Bool = false,
        isPrivateToGM: Bool = false,
        rolledAt: Date = Date(),
        sceneTag: String = "",
        modifierBreakdown: [DiceModifierTrace] = [],
        presetId: String? = nil,
        encounterId: UUID? = nil,
        dieMaterial: DiceMaterialKind = .brassInlaid
    ) {
        self.id = id
        self.campaignId = campaignId
        self.sessionId = sessionId
        self.characterId = characterId
        self.rollerName = rollerName
        self.label = label
        self.expression = expression
        self.mode = mode
        self.outcomes = outcomes
        self.modifier = modifier
        self.totalResult = totalResult
        self.isCriticalSuccess = isCriticalSuccess
        self.isCriticalFailure = isCriticalFailure
        self.isPrivateToGM = isPrivateToGM
        self.rolledAt = rolledAt
        self.sceneTag = sceneTag
        self.modifierBreakdown = modifierBreakdown
        self.presetId = presetId
        self.encounterId = encounterId
        self.dieMaterial = dieMaterial
    }
}
