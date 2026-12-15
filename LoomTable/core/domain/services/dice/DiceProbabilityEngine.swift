//
//  DiceProbabilityEngine.swift
//  LoomTable
//
//  【职责说明】：实现骰子表达式的精确离散分布计算（动态规划卷积 + 保高/保低组合顺序统计量）与蒙特卡洛模拟双模式概率引擎。
//  【设计模式】：策略模式 (Strategy: Exact vs MonteCarlo) + 调度外观。
//  【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)，零第三方数学库依赖。
//

import Foundation

/// 【职责说明】：概率引擎计算模式选择。
/// 【设计模式】：策略枚举键。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum ProbabilityCalculationMode: String, CaseIterable, Sendable, Identifiable, Hashable {
    /// 自动路由：复杂规则自动回落蒙特卡洛，标准骰与 kh/kl 使用精确分布
    case automatic
    /// 强制精确数学分布（组合计数 / 卷积 DP）
    case exact
    /// 蒙特卡洛随机采样模拟
    case monteCarlo

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .automatic: return "智能路由"
        case .exact: return "精确解析"
        case .monteCarlo: return "蒙特卡洛"
        }
    }
}

/// 【职责说明】：概率直方图单个结果分桶。
/// 【设计模式】：不可变值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct DiceDistributionBucket: Identifiable, Sendable, Equatable {
    public var id: Int { value }
    public let value: Int
    public let probability: Double
    public let cumulativeAtOrAbove: Double

    public init(value: Int, probability: Double, cumulativeAtOrAbove: Double) {
        self.value = value
        self.probability = probability
        self.cumulativeAtOrAbove = cumulativeAtOrAbove
    }
}

/// 【职责说明】：一次掷骰表达式的概率特征全景报告（PMF/CDF 桶、均值、方差、标准差、中位数、众数、暴击/大失败率）。
/// 【设计模式】：不可变分析结果 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct DiceProbabilityDistribution: Sendable, Equatable {
    public let expression: String
    public let resolvedMode: ProbabilityCalculationMode
    public let sampleCount: Int?
    public let buckets: [DiceDistributionBucket]
    public let minimumValue: Int
    public let maximumValue: Int
    public let mean: Double
    public let median: Double
    public let modeValue: Int
    public let variance: Double
    public let standardDeviation: Double
    public let criticalSuccessProbability: Double
    public let criticalFailureProbability: Double

    /// 【业务意图】：查询总结果 ≥ 指定目标阈值（DC / AC）的成功概率（0.0 ~ 1.0）。
    public func successProbability(atOrAbove targetDC: Int) -> Double {
        if targetDC <= minimumValue { return 1.0 }
        if targetDC > maximumValue { return 0.0 }
        if let exactBucket = buckets.first(where: { $0.value == targetDC }) {
            return exactBucket.cumulativeAtOrAbove
        }
        return buckets
            .filter { $0.value >= targetDC }
            .reduce(0.0) { $0 + $1.probability }
    }
}

/// 【职责说明】：概率计算策略接口。
/// 【设计模式】：策略模式 (Strategy)。
/// 【设计原则】：遵循开闭原则 (OCP) 与依赖倒置原则 (DIP)。
public protocol IDiceProbabilityStrategy: Sendable {
    var mode: ProbabilityCalculationMode { get }
    func computeDistribution(
        for parsed: ParsedDiceExpression,
        evaluationMode: RollMode
    ) throws -> DiceProbabilityDistribution
}

// MARK: - 精确概率策略（离散卷积 DP + 顺序统计量组合枚举）

/// 【职责说明】：使用离散分布卷积与精确顺序统计量枚举计算多面骰与 kh/kl/dh/dl 的精确数学分布。
/// 【设计模式】：具体策略 (Concrete Strategy)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ExactDiceProbabilityStrategy: IDiceProbabilityStrategy {
    public let mode: ProbabilityCalculationMode = .exact
    private static let maxExactCombinationOutcomes = 45_000

    public init() {}

    public func computeDistribution(
        for parsed: ParsedDiceExpression,
        evaluationMode: RollMode = .normal
    ) throws -> DiceProbabilityDistribution {
        var totalPMF: [Int: Double] = [0: 1.0]
        var critSuccessProb = 0.0
        var critFailProb = 0.0
        var hasD20OrD100 = false

        for pool in parsed.pools {
            let (pmf, poolCritS, poolCritF, hasCore) = try exactNodePMF(pool.rootNode)
            totalPMF = convolve(totalPMF, pmf, op: .add)
            if hasCore {
                hasD20OrD100 = true
                critSuccessProb = 1.0 - (1.0 - critSuccessProb) * (1.0 - poolCritS)
                critFailProb = 1.0 - (1.0 - critFailProb) * (1.0 - poolCritF)
            }
        }

        if !hasD20OrD100 {
            critSuccessProb = 0.0
            critFailProb = 0.0
        }

        return Self.buildDistribution(
            expression: parsed.normalizedExpression,
            resolvedMode: .exact,
            sampleCount: nil,
            pmf: totalPMF,
            critSuccess: critSuccessProb,
            critFailure: critFailProb
        )
    }

    /// 检查语法树是否适合精确解析，若遇到爆骰等无限支撑集则建议回退蒙特卡洛。
    public func canComputeExactly(_ parsed: ParsedDiceExpression) -> Bool {
        for pool in parsed.pools {
            if !nodeSupportsExact(pool.rootNode) {
                return false
            }
        }
        return true
    }

    private func nodeSupportsExact(_ node: DiceASTNode) -> Bool {
        switch node {
        case .constant:
            return true
        case .negate(let inner):
            return nodeSupportsExact(inner)
        case .binary(_, let lhs, let rhs):
            return nodeSupportsExact(lhs) && nodeSupportsExact(rhs)
        case .diceGroup(let spec):
            if spec.explodeRule != nil || spec.rerollRule != nil {
                return false
            }
            if !spec.keepDropRules.isEmpty {
                // 使用组合多重集枚举，若状态数过大则转交蒙特卡洛
                let effectiveSides = spec.isFateDice ? 3 : spec.sides
                if effectiveSides > 20 || spec.count > 8 || spec.keepDropRules.count > 1 {
                    return false
                }
            }
            return spec.count <= 25 && spec.sides <= 100
        }
    }

    private func exactNodePMF(_ node: DiceASTNode) throws -> (pmf: [Int: Double], critS: Double, critF: Double, hasCore: Bool) {
        switch node {
        case .constant(let v):
            return ([v: 1.0], 0.0, 0.0, false)
        case .negate(let inner):
            let res = try exactNodePMF(inner)
            var negated: [Int: Double] = [:]
            for (k, p) in res.pmf {
                negated[-k, default: 0] += p
            }
            return (negated, res.critS, res.critF, res.hasCore)
        case .binary(let op, let lhs, let rhs):
            let l = try exactNodePMF(lhs)
            let r = try exactNodePMF(rhs)
            let combined = convolve(l.pmf, r.pmf, op: op)
            return (
                combined,
                max(l.critS, r.critS),
                max(l.critF, r.critF),
                l.hasCore || r.hasCore
            )
        case .diceGroup(let spec):
            return exactGroupPMF(spec)
        }
    }

    private func exactGroupPMF(_ spec: DiceGroupSpec) -> (pmf: [Int: Double], critS: Double, critF: Double, hasCore: Bool) {
        let singlePMF = singleDiePMF(spec)

        // 若无保高/保低修饰，直接对 N 颗同分布骰子做离散卷积
        if spec.keepDropRules.isEmpty {
            var acc: [Int: Double] = [0: 1.0]
            for _ in 0..<spec.count {
                acc = convolve(acc, singlePMF, op: .add)
            }
            let (cs, cf, core) = singleGroupCritProbabilities(spec: spec, singlePMF: singlePMF)
            return (acc, cs, cf, core)
        }

        // 有保高/保低（如 4d6kh3、2d20kh1、2d20kl1）：对有序元组枚举多项分布组合，时间复杂度 O(C(N+S-1, N))
        let faces = singlePMF.keys.sorted()
        var resultPMF: [Int: Double] = [:]
        var critS = 0.0
        var critF = 0.0
        let rule = spec.keepDropRules[0]

        // 预先准备阶乘表计算多项分布概率 P = N! / (c1! c2! ... ) * p1^c1 * ...
        var factorials = [Double](repeating: 1.0, count: spec.count + 1)
        if spec.count >= 1 {
            for i in 1...spec.count {
                factorials[i] = factorials[i - 1] * Double(i)
            }
        }
        let nFact = factorials[spec.count]

        var counts = [Int](repeating: 0, count: faces.count)
        var evaluatedStates = 0

        func enumerateMultinomial(faceIdx: Int, remaining: Int) {
            if evaluatedStates > Self.maxExactCombinationOutcomes { return }
            if faceIdx == faces.count - 1 {
                counts[faceIdx] = remaining
                evaluatedStates += 1

                var denom = 1.0
                var prob = 1.0
                var expanded: [Int] = []
                expanded.reserveCapacity(spec.count)
                for i in 0..<faces.count {
                    let c = counts[i]
                    if c > 0 {
                        denom *= factorials[c]
                        prob *= pow(singlePMF[faces[i]] ?? 0, Double(c))
                        for _ in 0..<c {
                            expanded.append(faces[i])
                        }
                    }
                }
                let multinomialProb = (nFact / denom) * prob
                let keptValues = applyKeepDrop(rule, toSortedAscending: expanded)
                let sum = keptValues.reduce(0, +)
                resultPMF[sum, default: 0] += multinomialProb

                if spec.mappedDieKind == .d20 && !spec.isFateDice {
                    if keptValues.contains(20) { critS += multinomialProb }
                    if !keptValues.isEmpty && keptValues.allSatisfy({ $0 == 1 }) { critF += multinomialProb }
                }
                return
            }

            for c in 0...remaining {
                counts[faceIdx] = c
                enumerateMultinomial(faceIdx: faceIdx + 1, remaining: remaining - c)
            }
        }

        enumerateMultinomial(faceIdx: 0, remaining: spec.count)
        let isCore = (!spec.isFateDice && (spec.mappedDieKind == .d20 || spec.mappedDieKind == .d100))
        return (resultPMF, critS, critF, isCore)
    }

    private func singleDiePMF(_ spec: DiceGroupSpec) -> [Int: Double] {
        var counts: [Int: Double] = [:]
        if spec.isFateDice {
            for raw in -1...1 {
                let v = clampFace(raw, spec: spec)
                counts[v, default: 0] += 1.0 / 3.0
            }
        } else {
            let p = 1.0 / Double(spec.sides)
            for raw in 1...spec.sides {
                let v = clampFace(raw, spec: spec)
                counts[v, default: 0] += p
            }
        }
        return counts
    }

    private func clampFace(_ face: Int, spec: DiceGroupSpec) -> Int {
        var v = face
        if let f = spec.minFaceFloor { v = max(f, v) }
        if let c = spec.maxFaceCeiling { v = min(c, v) }
        return v
    }

    private func applyKeepDrop(_ rule: DiceKeepDropRule, toSortedAscending sorted: [Int]) -> [Int] {
        switch rule {
        case .keepHighest(let k):
            let count = min(sorted.count, max(0, k))
            return Array(sorted.suffix(count))
        case .keepLowest(let k):
            let count = min(sorted.count, max(0, k))
            return Array(sorted.prefix(count))
        case .dropHighest(let d):
            let keep = max(0, sorted.count - max(0, d))
            return Array(sorted.prefix(keep))
        case .dropLowest(let d):
            let keep = max(0, sorted.count - max(0, d))
            return Array(sorted.suffix(keep))
        }
    }

    private func singleGroupCritProbabilities(spec: DiceGroupSpec, singlePMF: [Int: Double]) -> (Double, Double, Bool) {
        guard !spec.isFateDice else { return (0, 0, false) }
        if spec.mappedDieKind == .d20 {
            let p20 = singlePMF[20] ?? 0
            let p1 = singlePMF[1] ?? 0
            let cs = 1.0 - pow(1.0 - p20, Double(spec.count))
            let cf = pow(p1, Double(spec.count))
            return (cs, cf, true)
        }
        if spec.mappedDieKind == .d100 {
            let cs = (1...5).reduce(0.0) { $0 + (singlePMF[$1] ?? 0) }
            let cf = (96...100).reduce(0.0) { $0 + (singlePMF[$1] ?? 0) }
            return (1.0 - pow(1.0 - cs, Double(spec.count)), 1.0 - pow(1.0 - cf, Double(spec.count)), true)
        }
        return (0, 0, false)
    }

    private func convolve(_ a: [Int: Double], _ b: [Int: Double], op: DiceASTNode.BinaryOperator) -> [Int: Double] {
        var out: [Int: Double] = [:]
        out.reserveCapacity(a.count + b.count)
        for (ka, pa) in a {
            for (kb, pb) in b {
                let p = pa * pb
                guard p > 1e-12 else { continue }
                let val: Int
                switch op {
                case .add: val = ka + kb
                case .subtract: val = ka - kb
                case .multiply: val = ka * kb
                case .divide: val = (kb == 0) ? 0 : (ka / kb)
                }
                out[val, default: 0] += p
            }
        }
        return out
    }

    internal static func buildDistribution(
        expression: String,
        resolvedMode: ProbabilityCalculationMode,
        sampleCount: Int?,
        pmf: [Int: Double],
        critSuccess: Double,
        critFailure: Double
    ) -> DiceProbabilityDistribution {
        let sortedKeys = pmf.keys.sorted()
        let totalWeight = max(1e-12, sortedKeys.reduce(0.0) { $0 + (pmf[$1] ?? 0) })

        var normalized: [(Int, Double)] = sortedKeys.map { k in
            (k, (pmf[k] ?? 0) / totalWeight)
        }

        // 统计均值、方差、众数、中位数
        var mean = 0.0
        var modeVal = sortedKeys.first ?? 0
        var maxProb = -1.0
        for (val, p) in normalized {
            mean += Double(val) * p
            if p > maxProb {
                maxProb = p
                modeVal = val
            }
        }

        var variance = 0.0
        for (val, p) in normalized {
            let diff = Double(val) - mean
            variance += diff * diff * p
        }
        variance = max(0, variance)

        var median = mean
        var runningCDF = 0.0
        for (val, p) in normalized {
            runningCDF += p
            if runningCDF >= 0.5 {
                median = Double(val)
                break
            }
        }

        // 计算 ≥ X 累计成功概率（自右向左累加以防精度漂移）
        var suffixProb = 0.0
        var buckets: [DiceDistributionBucket] = []
        buckets.reserveCapacity(normalized.count)
        for (val, p) in normalized.reversed() {
            suffixProb = min(1.0, suffixProb + p)
            buckets.append(DiceDistributionBucket(value: val, probability: p, cumulativeAtOrAbove: suffixProb))
        }
        buckets.reverse()

        // 若桶数过多（如 1d100 或 10d10），按原值保留但保持完整精确分布；图表层会做视觉聚合
        let minVal = sortedKeys.first ?? 0
        let maxVal = sortedKeys.last ?? 0
        normalized.removeAll(keepingCapacity: false)

        return DiceProbabilityDistribution(
            expression: expression,
            resolvedMode: resolvedMode,
            sampleCount: sampleCount,
            buckets: buckets,
            minimumValue: minVal,
            maximumValue: maxVal,
            mean: mean,
            median: median,
            modeValue: modeVal,
            variance: variance,
            standardDeviation: sqrt(variance),
            criticalSuccessProbability: min(1.0, max(0.0, critSuccess)),
            criticalFailureProbability: min(1.0, max(0.0, critFailure))
        )
    }
}

// MARK: - 蒙特卡洛模拟概率策略

/// 【职责说明】：确定性/高并发蒙特卡洛随机采样策略，适用于复杂爆骰、重掷与超多面骰表达式。
/// 【设计模式】：具体策略 (Concrete Strategy)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct MonteCarloDiceProbabilityStrategy: IDiceProbabilityStrategy {
    public let mode: ProbabilityCalculationMode = .monteCarlo
    public let sampleCount: Int
    public let deterministicSeed: UInt64?

    public init(sampleCount: Int = 10_000, deterministicSeed: UInt64? = nil) {
        self.sampleCount = max(500, min(100_000, sampleCount))
        self.deterministicSeed = deterministicSeed
    }

    public func computeDistribution(
        for parsed: ParsedDiceExpression,
        evaluationMode: RollMode = .normal
    ) throws -> DiceProbabilityDistribution {
        let evaluator = StandardDiceExpressionEvaluator()
        var histogram: [Int: Int] = [:]
        var critSuccessCount = 0
        var critFailureCount = 0

        var seededRNG = SplitMix64Generator(seed: deterministicSeed ?? UInt64(Date().timeIntervalSince1970 * 1000))

        for _ in 0..<sampleCount {
            let report = try evaluator.evaluate(
                parsed.originalExpression,
                mode: evaluationMode,
                presetFaceValues: nil,
                using: &seededRNG
            )
            histogram[report.totalResult, default: 0] += 1
            if report.isCriticalSuccess { critSuccessCount += 1 }
            if report.isCriticalFailure { critFailureCount += 1 }
        }

        let invN = 1.0 / Double(sampleCount)
        var pmf: [Int: Double] = [:]
        pmf.reserveCapacity(histogram.count)
        for (k, c) in histogram {
            pmf[k] = Double(c) * invN
        }

        return ExactDiceProbabilityStrategy.buildDistribution(
            expression: parsed.normalizedExpression,
            resolvedMode: .monteCarlo,
            sampleCount: sampleCount,
            pmf: pmf,
            critSuccess: Double(critSuccessCount) * invN,
            critFailure: Double(critFailureCount) * invN
        )
    }
}

/// 【职责说明】：轻量可复现 SplitMix64 伪随机数生成器，供蒙特卡洛模拟与单元测试确定性复现。
/// 【设计模式】：值类型 RNG。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SplitMix64Generator: RandomNumberGenerator, Sendable {
    private var state: UInt64

    public init(seed: UInt64) {
        self.state = seed == 0 ? 0x9E3779B97F4A7C15 : seed
    }

    public mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

// MARK: - 概率引擎统一调度门面

/// 【职责说明】：根据表达式复杂度或用户指定模式，自动路由精确分布计算或蒙特卡洛模拟。
/// 【设计模式】：外观模式 (Facade) + 策略调度。
/// 【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)。
public struct DiceProbabilityEngine: Sendable {
    private let evaluator: any IDiceExpressionEvaluator
    private let exactStrategy: ExactDiceProbabilityStrategy
    private let monteCarloStrategy: MonteCarloDiceProbabilityStrategy

    public init(
        evaluator: any IDiceExpressionEvaluator = StandardDiceExpressionEvaluator(),
        monteCarloSamples: Int = 8_000,
        deterministicSeed: UInt64? = nil
    ) {
        self.evaluator = evaluator
        self.exactStrategy = ExactDiceProbabilityStrategy()
        self.monteCarloStrategy = MonteCarloDiceProbabilityStrategy(
            sampleCount: monteCarloSamples,
            deterministicSeed: deterministicSeed
        )
    }

    /// 【业务意图】：计算指定掷骰表达式的概率分布，自动规避爆骰死循环并输出可读统计指标。
    public func analyze(
        expression: String,
        rollMode: RollMode = .normal,
        preferredMode: ProbabilityCalculationMode = .automatic
    ) throws -> DiceProbabilityDistribution {
        let parsed = try evaluator.parse(expression, modeOverride: rollMode == .normal ? nil : rollMode)
        let activeRollMode = (rollMode == .normal) ? parsed.inferredMode : rollMode

        switch preferredMode {
        case .exact:
            if exactStrategy.canComputeExactly(parsed) {
                return try exactStrategy.computeDistribution(for: parsed, evaluationMode: activeRollMode)
            }
            return try monteCarloStrategy.computeDistribution(for: parsed, evaluationMode: activeRollMode)
        case .monteCarlo:
            return try monteCarloStrategy.computeDistribution(for: parsed, evaluationMode: activeRollMode)
        case .automatic:
            if exactStrategy.canComputeExactly(parsed) {
                return try exactStrategy.computeDistribution(for: parsed, evaluationMode: activeRollMode)
            }
            return try monteCarloStrategy.computeDistribution(for: parsed, evaluationMode: activeRollMode)
        }
    }
}
