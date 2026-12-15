//
//  OnboardingViewModel.swift
//  LoomTable
//
//  【职责说明】：管理沉浸式 4 幕 Onboarding 引导流的状态机推进、规则与身份偏好选择及收尾落盘。
//  【设计模式】：MVVM ViewModel + 状态模式 (State) 驱动。
//  【设计原则】：遵循单一职责原则 (SRP) 与迪米特法则 (LoD)。
//

import Foundation
import Observation

/// 【职责说明】：Onboarding 表现层状态与动作协调器。
/// 【设计模式】：ViewModel + 状态模式。
/// 【设计原则】：遵循单一职责原则 (SRP)。
@MainActor
@Observable
public final class OnboardingViewModel {
    private let container: AppContainer

    public private(set) var currentState: any IOnboardingState
    public var selectedRole: TableRole
    public var selectedRuleset: RulesetKind
    public var shouldLoadSampleCampaign: Bool = false

    public init(container: AppContainer) {
        self.container = container
        self.currentState = OnboardingStateFactory.state(for: .astralAwakening)
        self.selectedRole = container.preferencesStore.preferredDefaultRole
        self.selectedRuleset = container.preferencesStore.preferredDefaultRuleset
    }

    public var canGoBack: Bool {
        currentState.previous() != nil
    }

    public func advance() {
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        if let next = currentState.next() {
            currentState = next
        } else {
            finishOnboarding()
        }
    }

    public func goBack() {
        guard let prev = currentState.previous() else { return }
        container.sensoryDispatcher.dispatch(.parchmentTurn)
        currentState = prev
    }

    public func jumpTo(step: OnboardingStep) {
        container.sensoryDispatcher.dispatch(.brassLatch)
        currentState = OnboardingStateFactory.state(for: step)
    }

    public func skipToEnterDesk() {
        container.sensoryDispatcher.dispatch(.brassLatch)
        container.completeOnboarding(
            preferredRole: selectedRole,
            preferredRuleset: selectedRuleset,
            loadSampleCampaign: false
        )
    }

    public func finishOnboarding() {
        container.completeOnboarding(
            preferredRole: selectedRole,
            preferredRuleset: selectedRuleset,
            loadSampleCampaign: shouldLoadSampleCampaign
        )
    }
}
