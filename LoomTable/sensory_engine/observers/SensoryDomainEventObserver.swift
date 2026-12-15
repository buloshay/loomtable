//
//  SensoryDomainEventObserver.swift
//  LoomTable
//
//  【职责说明】：订阅全局领域事件总线，将业务事件自动映射为相应的触觉与声学反馈策略。
//  【设计模式】：观察者模式 (Observer)。
//  【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)，让领域命令与仓储零耦合硬件反馈。
//

import Foundation

/// 【职责说明】：领域事件到多感官提示的映射观察者。
/// 【设计模式】：观察者模式 (Observer)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)。
@MainActor
public final class SensoryDomainEventObserver {
    private let dispatcher: any ISensoryFeedbackDispatcher
    private var token: EventSubscriptionToken?

    public init(
        eventBus: any IDomainEventBus,
        dispatcher: any ISensoryFeedbackDispatcher
    ) {
        self.dispatcher = dispatcher
        self.token = eventBus.subscribe { [weak self] event in
            self?.handle(event)
        }
    }

    /// 【业务意图】：将收到的领域事件翻译成对应的物理材质反馈。
    public func handle(_ event: DomainEvent) {
        switch event {
        case .campaignCreated, .characterCreated, .sessionCreated:
            dispatcher.dispatch(.quillStroke)
        case .campaignUpdated, .characterUpdated, .sessionUpdated:
            dispatcher.dispatch(.parchmentTurn)
        case .campaignPhaseChanged, .sessionPhaseChanged:
            dispatcher.dispatch(.waxSealStamp)
        case .campaignDeleted, .characterDeleted, .sessionDeleted:
            dispatcher.dispatch(.waxSealStamp)
        case .characterHealthChanged:
            dispatcher.dispatch(.brassLatch)
        case .characterLeveledUp:
            dispatcher.dispatch(.diceClatter)
        case .characterRested:
            dispatcher.dispatch(.parchmentTurn)
        case .characterSpellCast:
            dispatcher.dispatch(.quillStroke)
        case .characterCampaignAssignmentChanged:
            dispatcher.dispatch(.brassLatch)
        case .sampleAtlasLoaded:
            dispatcher.dispatch(.diceClatter)
        case .commandUndone, .commandRedone:
            dispatcher.dispatch(.arcaneRewind)
        case .themeModeChanged, .onboardingCompleted:
            dispatcher.dispatch(.brassLatch)
        case .diceRolled(_, _, _, let isCrit, let isFumble):
            if isCrit {
                dispatcher.dispatch(.diceCriticalChime)
            } else if isFumble {
                dispatcher.dispatch(.diceFumbleThud)
            } else {
                dispatcher.dispatch(.diceClatter)
            }
        case .diceCollisionImpact(let impulse, let material):
            dispatcher.dispatchImpact(material.impactSensoryCue, normalizedImpulse: impulse)
        case .dicePresetChanged:
            dispatcher.dispatch(.quillStroke)
        case .encounterCreated, .encounterUpdated:
            dispatcher.dispatch(.parchmentTurn)
        case .encounterPhaseChanged(_, _, let to):
            dispatcher.dispatch(to == .concluded ? .waxSealStamp : .combatTurnHorn)
        case .encounterTurnAdvanced:
            dispatcher.dispatch(.combatTurnHorn)
        case .combatDamageApplied:
            dispatcher.dispatch(.combatDamageHit)
        case .combatHealingApplied:
            dispatcher.dispatch(.combatHealChime)
        case .combatConditionChanged:
            dispatcher.dispatch(.brassLatch)
        case .combatChronicleExported:
            dispatcher.dispatch(.waxSealStamp)
        case .encounterDeleted:
            dispatcher.dispatch(.waxSealStamp)
        case .wikiEntrySaved, .chronicleEventSaved:
            dispatcher.dispatch(.quillStroke)
        case .wikiEntryDeleted, .chronicleEventDeleted:
            dispatcher.dispatch(.waxSealStamp)
        case .questStatusTransitioned(_, _, _, let to):
            dispatcher.dispatch(to == .completed ? .diceCriticalChime : .waxSealStamp)
        case .itemCustodyTransferred, .factionReputationAdjusted, .campaignCalendarUpdated:
            dispatcher.dispatch(.brassLatch)
        case .loreExpansionPackLoaded:
            dispatcher.dispatch(.diceClatter)
        case .sessionRuntimeStateChanged(_, _, _, let to):
            switch to {
            case .running: dispatcher.dispatch(.diceCriticalChime)
            case .paused: dispatcher.dispatch(.brassLatch)
            case .concluded, .archived: dispatcher.dispatch(.waxSealStamp)
            case .preparing: dispatcher.dispatch(.parchmentTurn)
            }
        case .sessionSceneSwitched:
            dispatcher.dispatch(.parchmentTurn)
        case .sessionAttendanceUpdated:
            dispatcher.dispatch(.brassLatch)
        case .sessionTimelineNoteAdded:
            dispatcher.dispatch(.quillStroke)
        case .sessionWrappedUp, .sessionHandoutExported, .sessionGMSecretSealed:
            dispatcher.dispatch(.waxSealStamp)
        case .liveActivitySynced:
            dispatcher.dispatch(.brassLatch)
        case .widgetMatrixRefreshed:
            break
        }
    }
}
