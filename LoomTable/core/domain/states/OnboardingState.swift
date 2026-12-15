//
//  OnboardingState.swift
//  LoomTable
//
//  【职责说明】：通过状态模式驱动沉浸式 4 幕品牌引导流（星图初展 -> 万规织局 -> 择席落座 -> 启卷开团）。
//  【设计模式】：状态模式 (State)。
//  【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)。
//

import Foundation

/// 【职责说明】：Onboarding 引导步骤标识枚举。
/// 【设计模式】：状态模式键值。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum OnboardingStep: Int, CaseIterable, Sendable, Identifiable {
    case astralAwakening = 0
    case universalRulesets = 1
    case chooseTableSeat = 2
    case igniteChronicle = 3

    public var id: Int { rawValue }
}

/// 【职责说明】：Onboarding 引导单幕状态契约，封装每幕的叙事文案、星盘旋转角与流转边界。
/// 【设计模式】：状态模式 (State)。
/// 【设计原则】：遵循接口隔离原则 (ISP)。
public protocol IOnboardingState: Sendable {
    var step: OnboardingStep { get }
    var chapterTag: String { get }
    var headline: String { get }
    var narrativeBody: String { get }
    var astrolabeRotationDegrees: Double { get }
    var dieHighlight: DieKind { get }
    var primaryCTA: String { get }
    var isFinalStep: Bool { get }
    func next() -> (any IOnboardingState)?
    func previous() -> (any IOnboardingState)?
}

public struct AstralAwakeningOnboardingState: IOnboardingState {
    public let step: OnboardingStep = .astralAwakening
    public let chapterTag: String = "序章 · 星图初展"
    public let headline: String = "以黄铜与羊皮纸\n编织你的桌台宇宙"
    public let narrativeBody: String = "「织局 LoomTable」为守秘人与冒险者而造。在烛光与星象的案头之上，长线战役、角色档案与团务编年从此井然有序。"
    public let astrolabeRotationDegrees: Double = 0
    public let dieHighlight: DieKind = .d20
    public let primaryCTA: String = "展开星图"
    public let isFinalStep: Bool = false
    public init() {}
    public func next() -> (any IOnboardingState)? { UniversalRulesetsOnboardingState() }
    public func previous() -> (any IOnboardingState)? { nil }
}

public struct UniversalRulesetsOnboardingState: IOnboardingState {
    public let step: OnboardingStep = .universalRulesets
    public let chapterTag: String = "二幕 · 万规同台"
    public let headline: String = "规则无关的\n多维法则引擎"
    public let narrativeBody: String = "无论是奇幻 d20 的六维修正、秘境调查的百分极限，还是轻叙事五象风骨与自订桌规，角色卡与战役卷宗皆可自适应演译。"
    public let astrolabeRotationDegrees: Double = 68
    public let dieHighlight: DieKind = .d12
    public let primaryCTA: String = "择席入座"
    public let isFinalStep: Bool = false
    public init() {}
    public func next() -> (any IOnboardingState)? { ChooseTableSeatOnboardingState() }
    public func previous() -> (any IOnboardingState)? { AstralAwakeningOnboardingState() }
}

public struct ChooseTableSeatOnboardingState: IOnboardingState {
    public let step: OnboardingStep = .chooseTableSeat
    public let chapterTag: String = "三幕 · 择席落座"
    public let headline: String = "定下你的桌台席位\n与首选法则"
    public let narrativeBody: String = "作为主持人掌舵伏笔与暗卷，或作为玩家打磨手牌与传记——此偏好将作为新建战役的默认起手式，日后仍可随时切换。"
    public let astrolabeRotationDegrees: Double = 142
    public let dieHighlight: DieKind = .d10
    public let primaryCTA: String = "校准案头"
    public let isFinalStep: Bool = false
    public init() {}
    public func next() -> (any IOnboardingState)? { IgniteChronicleOnboardingState() }
    public func previous() -> (any IOnboardingState)? { UniversalRulesetsOnboardingState() }
}

public struct IgniteChronicleOnboardingState: IOnboardingState {
    public let step: OnboardingStep = .igniteChronicle
    public let chapterTag: String = "终幕 · 点烛开团"
    public let headline: String = "案头烛火已燃\n第一卷待你落笔"
    public let narrativeBody: String = "可立即装载原创示范战役《雾港星钟 · 潮汐密约》，包含三位完整角色、关键人物与开团日志，亦可直接从空白羊皮纸启程。"
    public let astrolabeRotationDegrees: Double = 225
    public let dieHighlight: DieKind = .d20
    public let primaryCTA: String = "踏入织局案头"
    public let isFinalStep: Bool = true
    public init() {}
    public func next() -> (any IOnboardingState)? { nil }
    public func previous() -> (any IOnboardingState)? { ChooseTableSeatOnboardingState() }
}

/// 【职责说明】：Onboarding 状态工厂。
/// 【设计模式】：简单工厂 + 状态模式。
/// 【设计原则】：遵循开闭原则 (OCP)。
public enum OnboardingStateFactory {
    public static func state(for step: OnboardingStep) -> any IOnboardingState {
        switch step {
        case .astralAwakening: return AstralAwakeningOnboardingState()
        case .universalRulesets: return UniversalRulesetsOnboardingState()
        case .chooseTableSeat: return ChooseTableSeatOnboardingState()
        case .igniteChronicle: return IgniteChronicleOnboardingState()
        }
    }
}
