//
//  DomainEventBus.swift
//  LoomTable
//
//  【职责说明】：实现全应用领域的发布-订阅事件总线，彻底解耦业务变更与多感官反馈、界面刷新和未来扩展模块。
//  【设计模式】：观察者模式 (Observer / Pub-Sub) + 令牌自动管理。
//  【设计原则】：遵循依赖倒置原则 (DIP)、迪米特法则 (LoD) 与单一职责原则 (SRP)。
//

import Foundation

/// 【职责说明】：描述系统内发生的所有关键领域事件，支持后续步骤各模块无侵入订阅。
/// 【设计模式】：领域事件值枚举。
/// 【设计原则】：遵循开闭原则 (OCP)。
public enum DomainEvent: Sendable, Equatable {
    case campaignCreated(campaignId: UUID, title: String)
    case campaignUpdated(campaignId: UUID, title: String)
    case campaignPhaseChanged(campaignId: UUID, from: CampaignPhase, to: CampaignPhase)
    case campaignDeleted(campaignId: UUID, title: String)

    case characterCreated(characterId: UUID, name: String)
    case characterUpdated(characterId: UUID, name: String)
    case characterHealthChanged(characterId: UUID, name: String, previousHP: Int, newHP: Int, maxHP: Int)
    case characterLeveledUp(characterId: UUID, name: String, fromLevel: Int, toLevel: Int)
    case characterRested(characterId: UUID, name: String, isLongRest: Bool)
    case characterSpellCast(characterId: UUID, name: String, spellName: String, circle: Int)
    case characterCampaignAssignmentChanged(characterId: UUID, name: String, campaignId: UUID?)
    case characterDeleted(characterId: UUID, name: String)

    case sessionCreated(sessionId: UUID, campaignId: UUID, title: String)
    case sessionUpdated(sessionId: UUID, campaignId: UUID, title: String)
    case sessionPhaseChanged(sessionId: UUID, to: SessionPhase)
    case sessionDeleted(sessionId: UUID, campaignId: UUID, title: String)

    case sampleAtlasLoaded(campaignId: UUID, entityCount: Int)
    case commandUndone(summary: String)
    case commandRedone(summary: String)
    case themeModeChanged(mode: ArcaneThemeMode)
    case onboardingCompleted(preferredRole: TableRole, preferredRuleset: RulesetKind)

    // Step 3: 骰子引擎与先攻战斗追踪事件
    case diceRolled(rollId: UUID, expression: String, total: Int, isCriticalSuccess: Bool, isCriticalFailure: Bool)
    case diceCollisionImpact(normalizedImpulse: Double, material: DiceMaterialKind)
    case dicePresetChanged(presetId: UUID, title: String)
    case encounterCreated(encounterId: UUID, campaignId: UUID, title: String)
    case encounterUpdated(encounterId: UUID, campaignId: UUID, title: String)
    case encounterPhaseChanged(encounterId: UUID, from: CombatStatePhase, to: CombatStatePhase)
    case encounterTurnAdvanced(encounterId: UUID, round: Int, activeCombatantName: String)
    case combatDamageApplied(encounterId: UUID, targetName: String, finalDamage: Int, damageType: CombatDamageType, wasCritical: Bool)
    case combatHealingApplied(encounterId: UUID, targetName: String, healingAmount: Int)
    case combatConditionChanged(encounterId: UUID, targetName: String, conditionName: String, added: Bool)
    case combatChronicleExported(encounterId: UUID, sessionId: UUID)
    case encounterDeleted(encounterId: UUID, campaignId: UUID, title: String)

    // Step 4: 设定集 Wiki、星图关系网与编年史历法事件
    case wikiEntrySaved(campaignId: UUID, kind: WikiEntityKind, entityId: UUID, title: String)
    case wikiEntryDeleted(campaignId: UUID, kind: WikiEntityKind, entityId: UUID, title: String)
    case questStatusTransitioned(questId: UUID, title: String, from: QuestStatus, to: QuestStatus)
    case itemCustodyTransferred(itemId: UUID, itemName: String, toHolderName: String)
    case factionReputationAdjusted(factionId: UUID, factionName: String, newScore: Int)
    case chronicleEventSaved(campaignId: UUID, eventId: UUID, title: String)
    case chronicleEventDeleted(campaignId: UUID, eventId: UUID, title: String)
    case campaignCalendarUpdated(campaignId: UUID, currentDateLabel: String)
    case loreExpansionPackLoaded(campaignId: UUID, entityCount: Int)

    // Step 5: Session 运行时、灵动岛、Widget 小组件矩阵与快捷指令事件
    case sessionRuntimeStateChanged(sessionId: UUID, campaignId: UUID, from: SessionRuntimeStatus, to: SessionRuntimeStatus)
    case sessionSceneSwitched(sessionId: UUID, sceneId: UUID, sceneTitle: String)
    case sessionAttendanceUpdated(sessionId: UUID, participantName: String, status: AttendanceStatus)
    case sessionTimelineNoteAdded(sessionId: UUID, category: SessionNoteCategory, isGMSecret: Bool)
    case sessionWrappedUp(sessionId: UUID, campaignId: UUID, totalMinutes: Int)
    case sessionHandoutExported(sessionId: UUID, campaignId: UUID)
    case sessionGMSecretSealed(sessionId: UUID, sealed: Bool)
    case liveActivitySynced(sessionId: UUID, mode: LiveActivityDisplayMode, active: Bool)
    case widgetMatrixRefreshed(updatedCount: Int)
}

/// 【职责说明】：订阅令牌，销毁或手动取消时自动从事件总线移除监听者。
/// 【设计模式】：RAII 订阅句柄。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
public final class EventSubscriptionToken {
    private var cancelHandler: (@MainActor () -> Void)?

    public init(cancelHandler: @escaping @MainActor () -> Void) {
        self.cancelHandler = cancelHandler
    }

    public func cancel() {
        cancelHandler?()
        cancelHandler = nil
    }
}

/// 【职责说明】：事件总线抽象契约，允许不同模块或测试替身注入。
/// 【设计模式】：观察者模式 (Observer) 发布端接口。
/// 【设计原则】：遵循依赖倒置原则 (DIP) 与接口隔离原则 (ISP)。
@MainActor
public protocol IDomainEventBus: AnyObject {
    @discardableResult
    func subscribe(_ handler: @escaping @MainActor (DomainEvent) -> Void) -> EventSubscriptionToken
    func publish(_ event: DomainEvent)
}

/// 【职责说明】：基于内存回调列表的主线程领域事件总线实现。
/// 【设计模式】：观察者模式 (Observer) 具体主题。
/// 【设计原则】：遵循单一职责原则 (SRP) 与里氏替换原则 (LSP)。
@MainActor
public final class DomainEventBus: IDomainEventBus {
    private var subscribers: [UUID: @MainActor (DomainEvent) -> Void] = [:]

    public init() {}

    /// 【业务意图】：注册事件监听闭包，返回可取消的令牌。
    @discardableResult
    public func subscribe(_ handler: @escaping @MainActor (DomainEvent) -> Void) -> EventSubscriptionToken {
        let tokenId = UUID()
        subscribers[tokenId] = handler
        return EventSubscriptionToken { [weak self] in
            self?.subscribers.removeValue(forKey: tokenId)
        }
    }

    /// 【业务意图】：向当前所有活跃监听者广播一条领域事件。
    public func publish(_ event: DomainEvent) {
        let currentHandlers = Array(subscribers.values)
        for handler in currentHandlers {
            handler(event)
        }
    }
}
