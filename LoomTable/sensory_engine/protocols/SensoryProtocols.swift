//
//  SensoryProtocols.swift
//  LoomTable
//
//  【职责说明】：定义多感官反馈引擎的细粒度接口（触觉引擎、声学合成引擎、调度外观与材质策略）。
//  【设计模式】：接口隔离原则 (ISP) + 策略模式 (Strategy) + 依赖倒置原则 (DIP)。
//  【设计原则】：遵循 ISP 与 DIP，业务层与 UI 组件仅依赖抽象调度器，不耦合 CoreHaptics 或 AVAudioEngine。
//

import Foundation

/// 【职责说明】：标识交互对应的奥术桌台物理材质反馈剖面。
/// 【设计模式】：策略键枚举。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum SensoryCue: String, CaseIterable, Sendable, Hashable {
    /// 黄铜锁扣轻弹（Tab 切换、按钮确认、选择项）
    case brassLatch
    /// 羊皮纸翻卷摩挲（打开详情、步进调节、引导翻页）
    case parchmentTurn
    /// 火漆印章沉稳按压（封卷、删除确认、危险警示）
    case waxSealStamp
    /// 多面骰木桌敲击（骰子视觉点击、属性重算、示例装载）
    case diceClatter
    /// 羽毛笔落墨轻点（创建/保存实体、HP 微调）
    case quillStroke
    /// 时间回溯双脉冲（Command 撤销 / 重做）
    case arcaneRewind
    /// 胡桃木/羊皮骰撞击木桌（物理碰撞冲量调制）
    case diceWoodImpact
    /// 黄铜/锻铁金属骰清脆碰击
    case diceMetalClink
    /// 黑曜石/翡翠晶石骰锐利点击
    case diceObsidianClick
    /// 爆骰连投火花上扬泛音
    case diceExplodeSpark
    /// 大成功星钟和弦共鸣
    case diceCriticalChime
    /// 大失败沉闷钝响
    case diceFumbleThud
    /// 战斗回合流转号角脉冲
    case combatTurnHorn
    /// 战斗受击打击脉冲
    case combatDamageHit
    /// 战斗治疗清澈恢复音
    case combatHealChime
}

/// 【职责说明】：描述某种物理材质对应的震动脉冲曲线与程序化声波合成参数。
/// 【设计模式】：策略模式 (Strategy) 抽象接口。
/// 【设计原则】：遵循开闭原则 (OCP) 与单一职责原则 (SRP)。
public protocol ISensoryProfileStrategy: Sendable {
    var cue: SensoryCue { get }
    /// 触觉锋利度（0.0 = 钝重浑厚，1.0 = 清脆尖锐）
    var hapticSharpness: Float { get }
    /// 触觉强度（0.0 ~ 1.0）
    var hapticIntensity: Float { get }
    /// 二次余震延迟（秒，0 表示单脉冲）
    var secondaryPulseDelay: TimeInterval { get }
    /// 二次余震强度比例
    var secondaryIntensityFactor: Float { get }
    /// 合成声波基频（Hz）
    var baseFrequencyHz: Double { get }
    /// 二次泛音/和声频率（Hz）
    var overtoneFrequencyHz: Double { get }
    /// 声音总时长（秒）
    var soundDurationSeconds: Double { get }
    /// 噪声成分比例（0.0 = 纯谐波钟鸣，1.0 = 纯纸张摩擦声）
    var noiseMixRatio: Double { get }
    /// 声学响度增益（0.0 ~ 0.35 安全范围，避免刺耳爆音）
    var acousticGain: Float { get }
}

/// 【职责说明】：纯触觉反馈执行器契约。
/// 【设计模式】：适配器抽象接口。
/// 【设计原则】：遵循接口隔离原则 (ISP)。
@MainActor
public protocol ITactileEngine: AnyObject {
    func triggerHaptic(using profile: any ISensoryProfileStrategy)
    func triggerImpactHaptic(using profile: any ISensoryProfileStrategy, normalizedImpulse: Double)
}

public extension ITactileEngine {
    func triggerImpactHaptic(using profile: any ISensoryProfileStrategy, normalizedImpulse: Double) {
        triggerHaptic(using: profile)
    }
}

/// 【职责说明】：纯程序化声学合成执行器契约。
/// 【设计模式】：适配器抽象接口。
/// 【设计原则】：遵循接口隔离原则 (ISP)。
@MainActor
public protocol IAcousticEngine: AnyObject {
    func playAcousticCue(using profile: any ISensoryProfileStrategy)
    func playImpactAcousticCue(using profile: any ISensoryProfileStrategy, normalizedImpulse: Double)
}

public extension IAcousticEngine {
    func playImpactAcousticCue(using profile: any ISensoryProfileStrategy, normalizedImpulse: Double) {
        playAcousticCue(using: profile)
    }
}

/// 【职责说明】：多感官反馈总调度器契约，供表现层与领域事件观察者统一调用。
/// 【设计模式】：外观模式 (Facade) + 策略调度。
/// 【设计原则】：遵循迪米特法则 (LoD) 与依赖倒置原则 (DIP)。
@MainActor
public protocol ISensoryFeedbackDispatcher: AnyObject {
    var isHapticsEnabled: Bool { get }
    var isSoundEnabled: Bool { get }
    func setHapticsEnabled(_ enabled: Bool)
    func setSoundEnabled(_ enabled: Bool)
    func dispatch(_ cue: SensoryCue)
    func dispatchImpact(_ cue: SensoryCue, normalizedImpulse: Double)
}

public extension ISensoryFeedbackDispatcher {
    func dispatchImpact(_ cue: SensoryCue, normalizedImpulse: Double) {
        dispatch(cue)
    }
}
