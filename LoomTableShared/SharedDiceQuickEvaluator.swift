//
//  SharedDiceQuickEvaluator.swift
//  LoomTableShared
//
//  【职责说明】：为 WidgetKit 与 App Intents 提供零重度依赖的轻量级标准掷骰求值器（支持 NdM、kh/kl、adv/dis 与多段加减修正）。
//  【设计模式】：策略求值器与值对象结果。
//  【设计原则】：遵循单一职责原则 (SRP) 与可测试性原则（支持注入 RandomNumberGenerator）。
//

import Foundation

/// 【职责说明】：轻量掷骰求值器的单次执行结果。
/// 【设计模式】：不可变值对象 (Value Object)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SharedQuickDiceEvaluation: Codable, Sendable, Equatable, Hashable {
    public let normalizedExpression: String
    public let dieCount: Int
    public let dieSides: Int
    public let allFaceValues: [Int]
    public let keptFaceValues: [Int]
    public let modifier: Int
    public let totalResult: Int
    public let isCriticalSuccess: Bool
    public let isCriticalFailure: Bool

    public init(
        normalizedExpression: String,
        dieCount: Int,
        dieSides: Int,
        allFaceValues: [Int],
        keptFaceValues: [Int],
        modifier: Int,
        totalResult: Int,
        isCriticalSuccess: Bool,
        isCriticalFailure: Bool
    ) {
        self.normalizedExpression = normalizedExpression
        self.dieCount = dieCount
        self.dieSides = dieSides
        self.allFaceValues = allFaceValues
        self.keptFaceValues = keptFaceValues
        self.modifier = modifier
        self.totalResult = totalResult
        self.isCriticalSuccess = isCriticalSuccess
        self.isCriticalFailure = isCriticalFailure
    }

    /// 格式化的骰面细节摘要（例如 `"[18, 7] + 4 = 22"`）。
    public var detailSummary: String {
        let facesText = allFaceValues.map(String.init).joined(separator: ", ")
        let modText: String
        if modifier > 0 {
            modText = " +\(modifier)"
        } else if modifier < 0 {
            modText = " \(modifier)"
        } else {
            modText = ""
        }
        return "[\(facesText)]\(modText) = \(totalResult)"
    }
}

/// 【职责说明】：支持基础多面骰语法的纯静态快速求值引擎，可供 Widget Extension 与主 App 共享调用。
/// 【设计模式】：无状态领域服务。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum SharedDiceQuickEvaluator {

    /// 【业务意图】：解析并投掷标准 TTRPG 表达式，支持 `1d20+5`、`2d20kh1+4`、`2d20kl1`、`adv+3`、`dis-1`、`d100`。
    /// 【边界条件】：对非法的表达式返回 `nil`；骰子数量限制在 `1...50`，面数限制在 `2...1000`。
    public static func evaluate(expression rawExpression: String) -> SharedQuickDiceEvaluation? {
        var rng = SystemRandomNumberGenerator()
        return evaluate(expression: rawExpression, using: &rng)
    }

    /// 【业务意图】：使用可注入随机数生成器执行确定性投掷，便于单元测试覆盖极值与暴击边界。
    public static func evaluate<R: RandomNumberGenerator>(
        expression rawExpression: String,
        using rng: inout R
    ) -> SharedQuickDiceEvaluation? {
        var compact = rawExpression
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: " ", with: "")
        guard !compact.isEmpty else { return nil }

        // 兼容 adv / dis 简写
        if compact.hasPrefix("adv") {
            compact = "2d20kh1" + compact.dropFirst(3)
        } else if compact.hasPrefix("dis") {
            compact = "2d20kl1" + compact.dropFirst(3)
        }

        // 正则匹配: ^([0-9]*)d([0-9]+)(?:(kh|kl)([0-9]+))?((?:[+-][0-9]+)*)$
        let pattern = #"^([0-9]*)d([0-9]+)(?:(kh|kl)([0-9]+))?((?:[+-][0-9]+)*)$"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: compact, range: NSRange(compact.startIndex..., in: compact)) else {
            return nil
        }

        let countStr = substring(in: compact, range: match.range(at: 1))
        let sidesStr = substring(in: compact, range: match.range(at: 2))
        let keepMode = substring(in: compact, range: match.range(at: 3))
        let keepCountStr = substring(in: compact, range: match.range(at: 4))
        let modChain = substring(in: compact, range: match.range(at: 5))

        let dieCount = countStr.isEmpty ? 1 : (Int(countStr) ?? 0)
        guard let dieSides = Int(sidesStr),
              (1...50).contains(dieCount),
              (2...1000).contains(dieSides) else {
            return nil
        }

        let allFaces = (0..<dieCount).map { _ in Int.random(in: 1...dieSides, using: &rng) }

        let keptFaces: [Int]
        if !keepMode.isEmpty, let k = Int(keepCountStr), k > 0 {
            let clampedK = min(k, dieCount)
            if keepMode == "kh" {
                keptFaces = Array(allFaces.sorted(by: >).prefix(clampedK))
            } else {
                keptFaces = Array(allFaces.sorted(by: <).prefix(clampedK))
            }
        } else {
            keptFaces = allFaces
        }

        let modifier = parseModifierChain(modChain)
        let total = keptFaces.reduce(0, +) + modifier

        let isCrit: Bool
        let isFumble: Bool
        if dieSides == 20 && keptFaces.count == 1 {
            isCrit = keptFaces[0] == 20
            isFumble = keptFaces[0] == 1
        } else {
            isCrit = false
            isFumble = false
        }

        return SharedQuickDiceEvaluation(
            normalizedExpression: compact,
            dieCount: dieCount,
            dieSides: dieSides,
            allFaceValues: allFaces,
            keptFaceValues: keptFaces,
            modifier: modifier,
            totalResult: total,
            isCriticalSuccess: isCrit,
            isCriticalFailure: isFumble
        )
    }

    private static func substring(in source: String, range: NSRange) -> String {
        guard range.location != NSNotFound,
              let swiftRange = Range(range, in: source) else {
            return ""
        }
        return String(source[swiftRange])
    }

    private static func parseModifierChain(_ chain: String) -> Int {
        guard !chain.isEmpty else { return 0 }
        var total = 0
        var sign = 1
        var buffer = ""
        for ch in chain {
            if ch == "+" || ch == "-" {
                if let val = Int(buffer) {
                    total += sign * val
                    buffer = ""
                }
                sign = (ch == "+") ? 1 : -1
            } else {
                buffer.append(ch)
            }
        }
        if let val = Int(buffer) {
            total += sign * val
        }
        return total
    }
}
