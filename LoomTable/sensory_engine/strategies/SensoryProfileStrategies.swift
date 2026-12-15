//
//  SensoryProfileStrategies.swift
//  LoomTable
//
//  【职责说明】：实现六种奥术桌台物理材质（黄铜、羊皮纸、火漆、骰子、羽笔、时间回溯）的触觉与声波参数策略。
//  【设计模式】：具体策略模式 (Concrete Strategy) + 注册表。
//  【设计原则】：遵循开闭原则 (OCP) 与里氏替换原则 (LSP)。
//

import Foundation

/// 黄铜锁扣策略：清脆中高音金属轻弹，极短促锐利震动。
public struct BrassLatchSensoryStrategy: ISensoryProfileStrategy {
    public let cue: SensoryCue = .brassLatch
    public let hapticSharpness: Float = 0.85
    public let hapticIntensity: Float = 0.62
    public let secondaryPulseDelay: TimeInterval = 0
    public let secondaryIntensityFactor: Float = 0
    public let baseFrequencyHz: Double = 880.0
    public let overtoneFrequencyHz: Double = 1760.0
    public let soundDurationSeconds: Double = 0.09
    public let noiseMixRatio: Double = 0.08
    public let acousticGain: Float = 0.14
    public init() {}
}

/// 羊皮纸翻卷策略：带粉红噪纹的柔和摩擦音 + 轻柔宽脉冲触感。
public struct ParchmentTurnSensoryStrategy: ISensoryProfileStrategy {
    public let cue: SensoryCue = .parchmentTurn
    public let hapticSharpness: Float = 0.25
    public let hapticIntensity: Float = 0.42
    public let secondaryPulseDelay: TimeInterval = 0
    public let secondaryIntensityFactor: Float = 0
    public let baseFrequencyHz: Double = 320.0
    public let overtoneFrequencyHz: Double = 540.0
    public let soundDurationSeconds: Double = 0.11
    public let noiseMixRatio: Double = 0.68
    public let acousticGain: Float = 0.12
    public init() {}
}

/// 火漆印章策略：厚重低频按压震动 + 低沉双响落印。
public struct WaxSealStampSensoryStrategy: ISensoryProfileStrategy {
    public let cue: SensoryCue = .waxSealStamp
    public let hapticSharpness: Float = 0.18
    public let hapticIntensity: Float = 0.90
    public let secondaryPulseDelay: TimeInterval = 0.065
    public let secondaryIntensityFactor: Float = 0.45
    public let baseFrequencyHz: Double = 148.0
    public let overtoneFrequencyHz: Double = 222.0
    public let soundDurationSeconds: Double = 0.16
    public let noiseMixRatio: Double = 0.22
    public let acousticGain: Float = 0.20
    public init() {}
}

/// 多面骰敲击策略：三段错峰木质清脆弹跳质感。
public struct DiceClatterSensoryStrategy: ISensoryProfileStrategy {
    public let cue: SensoryCue = .diceClatter
    public let hapticSharpness: Float = 0.72
    public let hapticIntensity: Float = 0.74
    public let secondaryPulseDelay: TimeInterval = 0.055
    public let secondaryIntensityFactor: Float = 0.65
    public let baseFrequencyHz: Double = 520.0
    public let overtoneFrequencyHz: Double = 780.0
    public let soundDurationSeconds: Double = 0.14
    public let noiseMixRatio: Double = 0.30
    public let acousticGain: Float = 0.16
    public init() {}
}

/// 羽毛笔落墨策略：极轻细的点触与清澈铜铃泛音。
public struct QuillStrokeSensoryStrategy: ISensoryProfileStrategy {
    public let cue: SensoryCue = .quillStroke
    public let hapticSharpness: Float = 0.60
    public let hapticIntensity: Float = 0.48
    public let secondaryPulseDelay: TimeInterval = 0
    public let secondaryIntensityFactor: Float = 0
    public let baseFrequencyHz: Double = 660.0
    public let overtoneFrequencyHz: Double = 990.0
    public let soundDurationSeconds: Double = 0.10
    public let noiseMixRatio: Double = 0.12
    public let acousticGain: Float = 0.13
    public init() {}
}

/// 时间回溯（撤销/重做）策略：上行与回落双音脉冲。
public struct ArcaneRewindSensoryStrategy: ISensoryProfileStrategy {
    public let cue: SensoryCue = .arcaneRewind
    public let hapticSharpness: Float = 0.55
    public let hapticIntensity: Float = 0.68
    public let secondaryPulseDelay: TimeInterval = 0.075
    public let secondaryIntensityFactor: Float = 0.80
    public let baseFrequencyHz: Double = 440.0
    public let overtoneFrequencyHz: Double = 660.0
    public let soundDurationSeconds: Double = 0.18
    public let noiseMixRatio: Double = 0.05
    public let acousticGain: Float = 0.15
    public init() {}
}

/// 胡桃木/羊皮骰撞击木桌策略：温润中低频共振与木纹瞬态噪声。
public struct DiceWoodImpactSensoryStrategy: ISensoryProfileStrategy {
    public let cue: SensoryCue = .diceWoodImpact
    public let hapticSharpness: Float = 0.52
    public let hapticIntensity: Float = 0.65
    public let secondaryPulseDelay: TimeInterval = 0.032
    public let secondaryIntensityFactor: Float = 0.35
    public let baseFrequencyHz: Double = 280.0
    public let overtoneFrequencyHz: Double = 465.0
    public let soundDurationSeconds: Double = 0.085
    public let noiseMixRatio: Double = 0.48
    public let acousticGain: Float = 0.19
    public init() {}
}

/// 黄铜/锻铁金属骰碰击策略：高尖锐度非谐波金属铃振。
public struct DiceMetalClinkSensoryStrategy: ISensoryProfileStrategy {
    public let cue: SensoryCue = .diceMetalClink
    public let hapticSharpness: Float = 0.92
    public let hapticIntensity: Float = 0.78
    public let secondaryPulseDelay: TimeInterval = 0.025
    public let secondaryIntensityFactor: Float = 0.40
    public let baseFrequencyHz: Double = 1120.0
    public let overtoneFrequencyHz: Double = 2640.0
    public let soundDurationSeconds: Double = 0.11
    public let noiseMixRatio: Double = 0.10
    public let acousticGain: Float = 0.17
    public init() {}
}

/// 黑曜石/翡翠晶石骰锐利点击策略：晶质高频短促敲击。
public struct DiceObsidianClickSensoryStrategy: ISensoryProfileStrategy {
    public let cue: SensoryCue = .diceObsidianClick
    public let hapticSharpness: Float = 0.88
    public let hapticIntensity: Float = 0.70
    public let secondaryPulseDelay: TimeInterval = 0
    public let secondaryIntensityFactor: Float = 0
    public let baseFrequencyHz: Double = 1480.0
    public let overtoneFrequencyHz: Double = 2210.0
    public let soundDurationSeconds: Double = 0.075
    public let noiseMixRatio: Double = 0.18
    public let acousticGain: Float = 0.16
    public init() {}
}

/// 爆骰连投火花策略：明快双脉冲上扬泛音。
public struct DiceExplodeSparkSensoryStrategy: ISensoryProfileStrategy {
    public let cue: SensoryCue = .diceExplodeSpark
    public let hapticSharpness: Float = 0.90
    public let hapticIntensity: Float = 0.84
    public let secondaryPulseDelay: TimeInterval = 0.045
    public let secondaryIntensityFactor: Float = 0.78
    public let baseFrequencyHz: Double = 740.0
    public let overtoneFrequencyHz: Double = 1480.0
    public let soundDurationSeconds: Double = 0.17
    public let noiseMixRatio: Double = 0.14
    public let acousticGain: Float = 0.21
    public init() {}
}

/// 大成功星钟共鸣策略：纯五度和弦共鸣与强力清晰双振。
public struct DiceCriticalChimeSensoryStrategy: ISensoryProfileStrategy {
    public let cue: SensoryCue = .diceCriticalChime
    public let hapticSharpness: Float = 0.82
    public let hapticIntensity: Float = 0.96
    public let secondaryPulseDelay: TimeInterval = 0.065
    public let secondaryIntensityFactor: Float = 0.85
    public let baseFrequencyHz: Double = 587.33
    public let overtoneFrequencyHz: Double = 880.0
    public let soundDurationSeconds: Double = 0.28
    public let noiseMixRatio: Double = 0.04
    public let acousticGain: Float = 0.22
    public init() {}
}

/// 大失败沉闷钝响策略：低频降调与沉重单振。
public struct DiceFumbleThudSensoryStrategy: ISensoryProfileStrategy {
    public let cue: SensoryCue = .diceFumbleThud
    public let hapticSharpness: Float = 0.16
    public let hapticIntensity: Float = 0.88
    public let secondaryPulseDelay: TimeInterval = 0.090
    public let secondaryIntensityFactor: Float = 0.42
    public let baseFrequencyHz: Double = 110.0
    public let overtoneFrequencyHz: Double = 155.0
    public let soundDurationSeconds: Double = 0.22
    public let noiseMixRatio: Double = 0.36
    public let acousticGain: Float = 0.22
    public init() {}
}

/// 战斗回合号角策略：厚重铜管基频与清晰换手指示脉冲。
public struct CombatTurnHornSensoryStrategy: ISensoryProfileStrategy {
    public let cue: SensoryCue = .combatTurnHorn
    public let hapticSharpness: Float = 0.58
    public let hapticIntensity: Float = 0.72
    public let secondaryPulseDelay: TimeInterval = 0.060
    public let secondaryIntensityFactor: Float = 0.55
    public let baseFrequencyHz: Double = 293.66
    public let overtoneFrequencyHz: Double = 440.0
    public let soundDurationSeconds: Double = 0.20
    public let noiseMixRatio: Double = 0.08
    public let acousticGain: Float = 0.18
    public init() {}
}

/// 战斗受击打击脉冲策略：低频冲击与瞬间噪声爆发。
public struct CombatDamageHitSensoryStrategy: ISensoryProfileStrategy {
    public let cue: SensoryCue = .combatDamageHit
    public let hapticSharpness: Float = 0.76
    public let hapticIntensity: Float = 0.86
    public let secondaryPulseDelay: TimeInterval = 0.035
    public let secondaryIntensityFactor: Float = 0.48
    public let baseFrequencyHz: Double = 175.0
    public let overtoneFrequencyHz: Double = 350.0
    public let soundDurationSeconds: Double = 0.14
    public let noiseMixRatio: Double = 0.55
    public let acousticGain: Float = 0.21
    public init() {}
}

/// 战斗治疗清澈音策略：柔和上行和弦泛音。
public struct CombatHealChimeSensoryStrategy: ISensoryProfileStrategy {
    public let cue: SensoryCue = .combatHealChime
    public let hapticSharpness: Float = 0.40
    public let hapticIntensity: Float = 0.56
    public let secondaryPulseDelay: TimeInterval = 0.075
    public let secondaryIntensityFactor: Float = 0.72
    public let baseFrequencyHz: Double = 523.25
    public let overtoneFrequencyHz: Double = 783.99
    public let soundDurationSeconds: Double = 0.22
    public let noiseMixRatio: Double = 0.03
    public let acousticGain: Float = 0.16
    public init() {}
}

/// 【职责说明】：感官反馈策略注册表，根据 `SensoryCue` 提供对应的材质物理参数策略。
/// 【设计模式】：策略注册表。
/// 【设计原则】：遵循开闭原则 (OCP)。
public final class SensoryProfileRegistry: Sendable {
    private let map: [SensoryCue: any ISensoryProfileStrategy]

    public init() {
        self.map = [
            .brassLatch: BrassLatchSensoryStrategy(),
            .parchmentTurn: ParchmentTurnSensoryStrategy(),
            .waxSealStamp: WaxSealStampSensoryStrategy(),
            .diceClatter: DiceClatterSensoryStrategy(),
            .quillStroke: QuillStrokeSensoryStrategy(),
            .arcaneRewind: ArcaneRewindSensoryStrategy(),
            .diceWoodImpact: DiceWoodImpactSensoryStrategy(),
            .diceMetalClink: DiceMetalClinkSensoryStrategy(),
            .diceObsidianClick: DiceObsidianClickSensoryStrategy(),
            .diceExplodeSpark: DiceExplodeSparkSensoryStrategy(),
            .diceCriticalChime: DiceCriticalChimeSensoryStrategy(),
            .diceFumbleThud: DiceFumbleThudSensoryStrategy(),
            .combatTurnHorn: CombatTurnHornSensoryStrategy(),
            .combatDamageHit: CombatDamageHitSensoryStrategy(),
            .combatHealChime: CombatHealChimeSensoryStrategy()
        ]
    }

    public func strategy(for cue: SensoryCue) -> any ISensoryProfileStrategy {
        map[cue] ?? BrassLatchSensoryStrategy()
    }
}
