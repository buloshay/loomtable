//
//  CoreHapticsAndAudioEngines.swift
//  LoomTable
//
//  【职责说明】：实现基于 CoreHaptics 的物理触觉引擎、基于 AVAudioEngine 的纯数学 PCM 音效合成器、调度器及测试替身。
//  【设计模式】：适配器模式 (Adapter) + 外观模式 (Facade) + 空对象模式 (Null Object)。
//  【设计原则】：遵循里氏替换原则 (LSP)、单一职责原则 (SRP) 与依赖倒置原则 (DIP)。
//

import AVFoundation
import CoreHaptics
import Foundation
import UIKit

/// 【职责说明】：生产级 CoreHaptics 触觉引擎；在不支持硬件震动的模拟器或旧设备上优雅降级，不抛错。
/// 【设计模式】：适配器模式。
/// 【设计原则】：遵循里氏替换原则 (LSP) 与单一职责原则 (SRP)。
@MainActor
public final class CoreHapticsTactileEngine: ITactileEngine {
    private var engine: CHHapticEngine?
    private let supportsCoreHaptics: Bool

    public init() {
        self.supportsCoreHaptics = CHHapticEngine.capabilitiesForHardware().supportsHaptics
        if supportsCoreHaptics {
            prepareEngineIfNeeded()
        }
    }

    private func prepareEngineIfNeeded() {
        guard engine == nil else { return }
        do {
            let newEngine = try CHHapticEngine()
            newEngine.resetHandler = { [weak self] in
                Task { @MainActor in
                    try? self?.engine?.start()
                }
            }
            try newEngine.start()
            self.engine = newEngine
        } catch {
            self.engine = nil
        }
    }

    /// 【业务意图】：依据策略参数生成瞬态触觉脉冲（含可选二次余震）。
    public func triggerHaptic(using profile: any ISensoryProfileStrategy) {
        triggerImpactHaptic(using: profile, normalizedImpulse: 1.0)
    }

    /// 【业务意图】：依据实时碰撞冲量动态缩放触觉强度与锋利度。
    public func triggerImpactHaptic(using profile: any ISensoryProfileStrategy, normalizedImpulse: Double) {
        let clamped = Float(max(0.12, min(1.0, normalizedImpulse)))
        let scaledIntensity = max(0.08, min(1.0, profile.hapticIntensity * clamped))
        let scaledSharpness = max(0.1, min(1.0, profile.hapticSharpness * (0.75 + 0.25 * clamped)))

        guard supportsCoreHaptics else {
            // 模拟器或无 Taptic Engine 硬件的温和降级
            let style: UIImpactFeedbackGenerator.FeedbackStyle = scaledSharpness > 0.6 ? .light : .medium
            let generator = UIImpactFeedbackGenerator(style: style)
            generator.impactOccurred(intensity: CGFloat(scaledIntensity))
            return
        }

        prepareEngineIfNeeded()
        guard let engine else { return }

        var events: [CHHapticEvent] = [
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: scaledIntensity),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: scaledSharpness)
                ],
                relativeTime: 0
            )
        ]

        if profile.secondaryPulseDelay > 0 && profile.secondaryIntensityFactor > 0 && clamped > 0.35 {
            events.append(
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(
                            parameterID: .hapticIntensity,
                            value: scaledIntensity * profile.secondaryIntensityFactor
                        ),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: scaledSharpness * 0.85)
                    ],
                    relativeTime: profile.secondaryPulseDelay
                )
            )
        }

        do {
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try engine.start()
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            // 静默忽略偶发音频会话竞争错误，不干扰核心交互流程
        }
    }
}

/// 【职责说明】：纯程序化 PCM 声学合成器，支持多声道复音轮询与碰撞冲量实时音色合成（木桌叩击、金属铃振、黑曜点击、爆骰扫频、号角和弦），零外部音频素材依赖。
/// 【设计模式】：适配器模式 + 多声道对象池。
/// 【设计原则】：遵循单一职责原则 (SRP) 与版权零风险原则。
@MainActor
public final class ProceduralAudioSynthEngine: IAcousticEngine {
    private let audioEngine = AVAudioEngine()
    private var playerNodes: [AVAudioPlayerNode] = []
    private var nextNodeIndex: Int = 0
    private let sampleRate: Double = 44_100
    private var isEngineConfigured = false
    private var cachedBuffers: [SensoryCue: AVAudioPCMBuffer] = [:]
    private var impactVariantIndex: UInt64 = 0

    public init() {}

    /// 【业务意图】：按策略参数合成并播放短促物理质感音效；若设备音频通道不可用则静默返回。
    public func playAcousticCue(using profile: any ISensoryProfileStrategy) {
        playImpactAcousticCue(using: profile, normalizedImpulse: 1.0)
    }

    /// 【业务意图】：按物理碰撞冲量（0.0~1.0）实时调制增益与谐波音高偏移，多声道轮询避免高速滚骰互相截断。
    public func playImpactAcousticCue(using profile: any ISensoryProfileStrategy, normalizedImpulse: Double) {
        ensureEngineReady()
        guard isEngineConfigured, !playerNodes.isEmpty else { return }

        let clampedImpulse = max(0.15, min(1.0, normalizedImpulse))
        let buffer: AVAudioPCMBuffer?

        if abs(clampedImpulse - 1.0) < 0.01 {
            if let existing = cachedBuffers[profile.cue] {
                buffer = existing
            } else if let synthesized = synthesizeBuffer(for: profile, impulseScale: 1.0, pitchJitter: 1.0) {
                cachedBuffers[profile.cue] = synthesized
                buffer = synthesized
            } else {
                buffer = nil
            }
        } else {
            impactVariantIndex &+= 1
            // ±6% 音高微扰使连续碰撞更贴近真实多面骰木桌声学质感
            let jitterPhase = Double(impactVariantIndex % 7) - 3.0
            let pitchJitter = 1.0 + jitterPhase * 0.02
            buffer = synthesizeBuffer(for: profile, impulseScale: clampedImpulse, pitchJitter: pitchJitter)
        }

        guard let readyBuffer = buffer else { return }
        if !audioEngine.isRunning {
            try? audioEngine.start()
        }
        guard audioEngine.isRunning else { return }

        let node = playerNodes[nextNodeIndex % playerNodes.count]
        nextNodeIndex = (nextNodeIndex + 1) % playerNodes.count
        node.scheduleBuffer(readyBuffer, at: nil, options: [], completionHandler: nil)
        if !node.isPlaying {
            node.play()
        }
    }

    private func ensureEngineReady() {
        guard !isEngineConfigured else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
            let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
            var nodes: [AVAudioPlayerNode] = []
            for _ in 0..<4 {
                let node = AVAudioPlayerNode()
                audioEngine.attach(node)
                audioEngine.connect(node, to: audioEngine.mainMixerNode, format: format)
                nodes.append(node)
            }
            audioEngine.prepare()
            try audioEngine.start()
            self.playerNodes = nodes
            isEngineConfigured = true
        } catch {
            isEngineConfigured = false
        }
    }

    private func synthesizeBuffer(
        for profile: any ISensoryProfileStrategy,
        impulseScale: Double,
        pitchJitter: Double
    ) -> AVAudioPCMBuffer? {
        let frameCount = AVAudioFrameCount(max(64, Int(profile.soundDurationSeconds * sampleRate)))
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let channelData = buffer.floatChannelData?[0] else {
            return nil
        }

        buffer.frameLength = frameCount
        let f1 = profile.baseFrequencyHz * pitchJitter
        let f2 = profile.overtoneFrequencyHz * pitchJitter
        let noiseRatio = profile.noiseMixRatio
        let toneRatio = 1.0 - noiseRatio
        let total = Double(frameCount)

        // 确定性线性同余伪随机数用于纸张/木质质感噪声，避免采样分配
        var seed: UInt64 = 0x5DEECE66D ^ UInt64(max(1, Int(f1))) ^ (impactVariantIndex &* 0x9E3779B9)
        var lastNoise: Double = 0
        var prevNoise: Double = 0

        for idx in 0..<Int(frameCount) {
            let t = Double(idx) / sampleRate
            let progress = Double(idx) / total
            let attack = min(1.0, progress * 28.0)
            let decayRate: Double
            switch profile.cue {
            case .diceMetalClink, .diceCriticalChime, .combatHealChime:
                decayRate = 4.2
            case .diceWoodImpact, .diceObsidianClick:
                decayRate = 8.5
            default:
                decayRate = 5.4
            }
            let decay = exp(-progress * decayRate)
            let envelope = attack * decay

            let harmonic: Double
            switch profile.cue {
            case .diceExplodeSpark:
                // 爆骰上扬扫频 + 晶莹三倍泛音
                let sweep = f1 * (1.0 + progress * 0.65)
                harmonic = sin(2.0 * .pi * sweep * t) * 0.60 + sin(2.0 * .pi * f2 * t) * 0.40
            case .diceCriticalChime:
                // 大成功三音顺滑和弦（根音 + 纯五度 + 八度）
                harmonic = sin(2.0 * .pi * f1 * t) * 0.45
                    + sin(2.0 * .pi * f2 * t) * 0.35
                    + sin(2.0 * .pi * (f1 * 2.0) * t) * 0.20
            case .diceMetalClink:
                // 金属非整数倍泛音模拟黄铜碰撞铃振
                harmonic = sin(2.0 * .pi * f1 * t) * 0.50
                    + sin(2.0 * .pi * f2 * t) * 0.30
                    + sin(2.0 * .pi * (f1 * 2.756) * t) * 0.20
            default:
                harmonic = sin(2.0 * .pi * f1 * t) * 0.65 + sin(2.0 * .pi * f2 * t) * 0.35
            }

            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            let rawWhite = (Double(seed >> 33) / Double(UInt32.max)) * 2.0 - 1.0
            // 简单带通/低通成形，区分木桌短促叩击与羊皮纸柔和摩擦
            let filteredNoise = (rawWhite - prevNoise * 0.35) * 0.45 + lastNoise * 0.55
            prevNoise = rawWhite
            lastNoise = filteredNoise

            let gain = Double(profile.acousticGain) * impulseScale
            let sample = (harmonic * toneRatio + filteredNoise * noiseRatio) * envelope * gain
            channelData[idx] = Float(max(-0.95, min(0.95, sample)))
        }
        return buffer
    }
}

/// 【职责说明】：无副作用的空对象触觉与声学引擎（供单元测试、UI 测试及无声环境使用）。
/// 【设计模式】：空对象模式 (Null Object)。
/// 【设计原则】：遵循里氏替换原则 (LSP)。
@MainActor
public final class NoOpTactileEngine: ITactileEngine {
    public init() {}
    public func triggerHaptic(using profile: any ISensoryProfileStrategy) {}
}

@MainActor
public final class NoOpAcousticEngine: IAcousticEngine {
    public init() {}
    public func playAcousticCue(using profile: any ISensoryProfileStrategy) {}
}

/// 【职责说明】：多感官反馈总调度器，协调触觉、声学、开关配置以及高频物理碰撞节流。
/// 【设计模式】：外观模式 (Facade) + 策略模式 (Strategy)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)。
@MainActor
public final class SensoryFeedbackDispatcher: ISensoryFeedbackDispatcher {
    private let tactileEngine: any ITactileEngine
    private let acousticEngine: any IAcousticEngine
    private let registry: SensoryProfileRegistry
    private var lastImpactTime: TimeInterval = 0
    private let impactThrottleInterval: TimeInterval = 0.035

    public private(set) var isHapticsEnabled: Bool
    public private(set) var isSoundEnabled: Bool

    public init(
        tactileEngine: any ITactileEngine,
        acousticEngine: any IAcousticEngine,
        registry: SensoryProfileRegistry = SensoryProfileRegistry(),
        hapticsEnabled: Bool = true,
        soundEnabled: Bool = true
    ) {
        self.tactileEngine = tactileEngine
        self.acousticEngine = acousticEngine
        self.registry = registry
        self.isHapticsEnabled = hapticsEnabled
        self.isSoundEnabled = soundEnabled
    }

    public func setHapticsEnabled(_ enabled: Bool) {
        isHapticsEnabled = enabled
    }

    public func setSoundEnabled(_ enabled: Bool) {
        isSoundEnabled = enabled
    }

    public func dispatch(_ cue: SensoryCue) {
        let profile = registry.strategy(for: cue)
        if isHapticsEnabled {
            tactileEngine.triggerHaptic(using: profile)
        }
        if isSoundEnabled {
            acousticEngine.playAcousticCue(using: profile)
        }
    }

    public func dispatchImpact(_ cue: SensoryCue, normalizedImpulse: Double) {
        let now = Date().timeIntervalSinceReferenceDate
        if now - lastImpactTime < impactThrottleInterval {
            return
        }
        lastImpactTime = now
        let profile = registry.strategy(for: cue)
        let clamped = max(0.12, min(1.0, normalizedImpulse))
        if isHapticsEnabled {
            tactileEngine.triggerImpactHaptic(using: profile, normalizedImpulse: clamped)
        }
        if isSoundEnabled {
            acousticEngine.playImpactAcousticCue(using: profile, normalizedImpulse: clamped)
        }
    }
}
