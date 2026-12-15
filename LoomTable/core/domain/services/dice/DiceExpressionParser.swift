//
//  DiceExpressionParser.swift
//  LoomTable
//
//  【职责说明】：实现完整的桌面掷骰表达式词法器、递归下降 AST 解析器与多池执行器（支持 NdM、kh/kl/dh/dl、爆骰 !/!!、重掷 r/ro、min/max、d%/dF、adv/dis、四则括号、标签与容错诊断）。
//  【设计模式】：解释器模式 (Interpreter) + 抽象语法树 (AST) + 策略模式 (IDiceExpressionEvaluator)。
//  【设计原则】：遵循单一职责原则 (SRP)、开闭原则 (OCP) 与依赖倒置原则 (DIP)，全纯值类型 Sendable 实现。
//

import Foundation

// MARK: - 解析错误与 AST 模型

/// 【职责说明】：掷骰表达式解析或求值过程中精确到字符列的错误诊断类型。
/// 【设计模式】：结构化领域错误。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct DiceParseError: Error, LocalizedError, Equatable, Sendable {
    public let position: Int
    public let message: String
    public let suggestion: String

    public init(position: Int, message: String, suggestion: String = "") {
        self.position = max(0, position)
        self.message = message
        self.suggestion = suggestion
    }

    public var errorDescription: String? {
        if suggestion.isEmpty {
            return "第 \(position + 1) 列：\(message)"
        }
        return "第 \(position + 1) 列：\(message)（建议：\(suggestion)）"
    }
}

/// 【职责说明】：单组骰池保留/舍弃规则。
/// 【设计模式】：不可变值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum DiceKeepDropRule: Equatable, Sendable, Hashable {
    case keepHighest(Int)
    case keepLowest(Int)
    case dropHighest(Int)
    case dropLowest(Int)

    public var displayTag: String {
        switch self {
        case .keepHighest(let c): return "kh\(c)"
        case .keepLowest(let c): return "kl\(c)"
        case .dropHighest(let c): return "dh\(c)"
        case .dropLowest(let c): return "dl\(c)"
        }
    }
}

/// 【职责说明】：单组骰池爆骰触发规则。
/// 【设计模式】：不可变值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct DiceExplodeRule: Equatable, Sendable, Hashable {
    public let threshold: Int
    public let isCompounding: Bool

    public init(threshold: Int, isCompounding: Bool = false) {
        self.threshold = threshold
        self.isCompounding = isCompounding
    }
}

/// 【职责说明】：单组骰池重掷规则（`r<2` / `r<=2` / `r=1` / `ro<2`）。
/// 【设计模式】：不可变值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct DiceRerollRule: Equatable, Sendable, Hashable {
    public enum Comparator: String, Equatable, Sendable, Hashable {
        case lessThan = "<"
        case lessOrEqual = "<="
        case equal = "="
    }

    public let comparator: Comparator
    public let value: Int
    public let onceOnly: Bool

    public init(comparator: Comparator, value: Int, onceOnly: Bool) {
        self.comparator = comparator
        self.value = value
        self.onceOnly = onceOnly
    }

    public func matches(_ face: Int) -> Bool {
        switch comparator {
        case .lessThan: return face < value
        case .lessOrEqual: return face <= value
        case .equal: return face == value
        }
    }
}

/// 【职责说明】：一颗标准或命运多面骰组的修饰参数（保高保低、爆骰、重掷、上下限钳制）。
/// 【设计模式】：不可变规则配置对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct DiceGroupSpec: Equatable, Sendable, Hashable {
    public let count: Int
    public let sides: Int
    public let isFateDice: Bool
    public let isPercentile: Bool
    public var keepDropRules: [DiceKeepDropRule]
    public var explodeRule: DiceExplodeRule?
    public var rerollRule: DiceRerollRule?
    public var minFaceFloor: Int?
    public var maxFaceCeiling: Int?

    public init(
        count: Int,
        sides: Int,
        isFateDice: Bool = false,
        isPercentile: Bool = false,
        keepDropRules: [DiceKeepDropRule] = [],
        explodeRule: DiceExplodeRule? = nil,
        rerollRule: DiceRerollRule? = nil,
        minFaceFloor: Int? = nil,
        maxFaceCeiling: Int? = nil
    ) {
        self.count = count
        self.sides = sides
        self.isFateDice = isFateDice
        self.isPercentile = isPercentile
        self.keepDropRules = keepDropRules
        self.explodeRule = explodeRule
        self.rerollRule = rerollRule
        self.minFaceFloor = minFaceFloor
        self.maxFaceCeiling = maxFaceCeiling
    }

    public var mappedDieKind: DieKind {
        if isPercentile { return .d100 }
        return DieKind(rawValue: sides) ?? .d20
    }
}

/// 【职责说明】：掷骰四则运算与骰子节点的递归下降 AST。
/// 【设计模式】：解释器模式 (Interpreter AST)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public indirect enum DiceASTNode: Equatable, Sendable {
    case constant(Int)
    case diceGroup(DiceGroupSpec)
    case negate(DiceASTNode)
    case binary(op: BinaryOperator, lhs: DiceASTNode, rhs: DiceASTNode)

    public enum BinaryOperator: String, Equatable, Sendable {
        case add = "+"
        case subtract = "-"
        case multiply = "*"
        case divide = "/"
    }
}

/// 【职责说明】：逗号/分号分隔的多骰池中的单个已解析式与内联标签。
/// 【设计模式】：不可变解析单元。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ParsedDicePool: Equatable, Sendable {
    public let rawExpression: String
    public let inlineLabel: String?
    public let rootNode: DiceASTNode

    public init(rawExpression: String, inlineLabel: String?, rootNode: DiceASTNode) {
        self.rawExpression = rawExpression
        self.inlineLabel = inlineLabel
        self.rootNode = rootNode
    }
}

/// 【职责说明】：完整解析后的多池掷骰语法树。
/// 【设计模式】：不可变编译产物。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct ParsedDiceExpression: Equatable, Sendable {
    public let originalExpression: String
    public let normalizedExpression: String
    public let pools: [ParsedDicePool]
    public let inferredMode: RollMode

    /// 提取全部参与物理投掷的静态骰组规格（供物理桌面生成刚体骰子使用）。
    public var allDiceGroups: [DiceGroupSpec] {
        var result: [DiceGroupSpec] = []
        for pool in pools {
            Self.collectGroups(from: pool.rootNode, into: &result)
        }
        return result
    }

    /// 估算纯常数偏移量（仅当顶层只包含加减常数时精确给出，供修正值溯源展示）。
    public var flatModifierTotal: Int {
        pools.reduce(0) { $0 + Self.extractFlatConstant(from: $1.rootNode) }
    }

    private static func collectGroups(from node: DiceASTNode, into list: inout [DiceGroupSpec]) {
        switch node {
        case .constant:
            break
        case .diceGroup(let spec):
            list.append(spec)
        case .negate(let inner):
            collectGroups(from: inner, into: &list)
        case .binary(_, let lhs, let rhs):
            collectGroups(from: lhs, into: &list)
            collectGroups(from: rhs, into: &list)
        }
    }

    private static func extractFlatConstant(from node: DiceASTNode) -> Int {
        switch node {
        case .constant(let v): return v
        case .diceGroup: return 0
        case .negate(let inner): return -extractFlatConstant(from: inner)
        case .binary(let op, let lhs, let rhs):
            switch op {
            case .add: return extractFlatConstant(from: lhs) + extractFlatConstant(from: rhs)
            case .subtract: return extractFlatConstant(from: lhs) - extractFlatConstant(from: rhs)
            case .multiply, .divide: return 0
            }
        }
    }
}

// MARK: - 执行结果报告与标准化评估协议

/// 【职责说明】：单个骰池的求值明细。
/// 【设计模式】：不可变值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct DicePoolResult: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let expression: String
    public let inlineLabel: String?
    public let subtotal: Int
    public let outcomes: [DieOutcome]
    public let flatConstant: Int
    public let breakdownText: String

    public init(
        id: UUID = UUID(),
        expression: String,
        inlineLabel: String?,
        subtotal: Int,
        outcomes: [DieOutcome],
        flatConstant: Int,
        breakdownText: String
    ) {
        self.id = id
        self.expression = expression
        self.inlineLabel = inlineLabel
        self.subtotal = subtotal
        self.outcomes = outcomes
        self.flatConstant = flatConstant
        self.breakdownText = breakdownText
    }
}

/// 【职责说明】：完整一次掷骰执行的详情报告，并可一步转化为持久化实体 `DiceRoll`。
/// 【设计模式】：结果 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct DiceEvaluationReport: Equatable, Sendable {
    public let parsed: ParsedDiceExpression
    public let mode: RollMode
    public let poolResults: [DicePoolResult]
    public let allOutcomes: [DieOutcome]
    public let totalModifier: Int
    public let totalResult: Int
    public let isCriticalSuccess: Bool
    public let isCriticalFailure: Bool
    public let breakdownFormula: String

    /// 【业务意图】：将实时求值报告转换为可落库的 `DiceRoll` 领域实体，自动保留骰面明细与修正溯源。
    public func toDiceRoll(
        campaignId: UUID? = nil,
        sessionId: UUID? = nil,
        characterId: UUID? = nil,
        encounterId: UUID? = nil,
        rollerName: String = "桌面主持人",
        label: String = "",
        sceneTag: String = "",
        modifierBreakdown: [DiceModifierTrace] = [],
        presetId: String? = nil,
        isPrivateToGM: Bool = false,
        dieMaterial: DiceMaterialKind = .brassInlaid
    ) -> DiceRoll {
        let resolvedLabel = label.isEmpty
            ? (poolResults.compactMap(\.inlineLabel).first ?? "自由掷骰")
            : label
        return DiceRoll(
            campaignId: campaignId,
            sessionId: sessionId,
            characterId: characterId,
            rollerName: rollerName,
            label: resolvedLabel,
            expression: parsed.normalizedExpression,
            mode: mode,
            outcomes: allOutcomes,
            modifier: totalModifier,
            totalResult: totalResult,
            isCriticalSuccess: isCriticalSuccess,
            isCriticalFailure: isCriticalFailure,
            isPrivateToGM: isPrivateToGM,
            rolledAt: Date(),
            sceneTag: sceneTag,
            modifierBreakdown: modifierBreakdown,
            presetId: presetId,
            encounterId: encounterId,
            dieMaterial: dieMaterial
        )
    }
}

/// 【职责说明】：多面骰表达式解析与执行协议（延续 README Step 3 标准化契约建议）。
/// 【设计模式】：策略模式 (Strategy)。
/// 【设计原则】：遵循依赖倒置原则 (DIP) 与接口隔离原则 (ISP)。
public protocol IDiceExpressionEvaluator: Sendable {
    func parse(_ expression: String, modeOverride: RollMode?) throws -> ParsedDiceExpression
    func evaluate<R: RandomNumberGenerator>(
        _ expression: String,
        mode: RollMode,
        presetFaceValues: [Int]?,
        using rng: inout R
    ) throws -> DiceEvaluationReport
}

// MARK: - 词法分析器与递归下降解析器

private enum DiceToken: Equatable {
    case number(Int, position: Int)
    case dieMarker(position: Int)        // d / D
    case percentMarker(position: Int)    // %
    case fateMarker(position: Int)       // f / F
    case plus(position: Int)
    case minus(position: Int)
    case star(position: Int)
    case slash(position: Int)
    case lparen(position: Int)
    case rparen(position: Int)
    case identifier(String, position: Int)
    case bang(compounding: Bool, position: Int)
    case lessThan(orEqual: Bool, position: Int)
    case equalSign(position: Int)
}

/// 【职责说明】：标准全语法掷骰解析与求值引擎实现。
/// 【设计模式】：解释器模式 (Interpreter) + 策略模式 (Strategy)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与安全边界约束（骰数 ≤ 100，面数 ≤ 10000，爆骰追加 ≤ 64 次）。
public struct StandardDiceExpressionEvaluator: IDiceExpressionEvaluator {
    public static let maxDiceCount = 100
    public static let maxDieSides = 10_000
    public static let maxExplosionsPerGroup = 64
    public static let maxRerollsPerDie = 32

    public init() {}

    /// 【业务意图】：把原始字符串解析为经过词法校验、支持优劣势自动改写和多池拆分的语法树。
    public func parse(_ expression: String, modeOverride: RollMode? = nil) throws -> ParsedDiceExpression {
        let trimmed = expression.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw DiceParseError(position: 0, message: "掷骰表达式不能为空", suggestion: "例如输入 1d20+5 或 2d6+3")
        }

        let segments = try splitMultiPools(trimmed)
        var parsedPools: [ParsedDicePool] = []
        var detectedMode: RollMode = modeOverride ?? .normal

        for segment in segments {
            let (bodyRaw, inlineTag) = extractInlineLabel(from: segment.text, baseOffset: segment.offset)
            let (exprBody, modeFromKeyword) = extractAdvDisKeyword(from: bodyRaw)
            if modeOverride == nil, let modeFromKeyword {
                detectedMode = modeFromKeyword
            }

            let tokens = try tokenize(exprBody, baseOffset: segment.offset)
            var cursor = TokenCursor(tokens: tokens)
            var node = try parseAddSub(&cursor)

            if let remaining = cursor.peek() {
                throw DiceParseError(
                    position: cursor.position(of: remaining),
                    message: "存在无法识别的多余符号或语法片段",
                    suggestion: "检查运算符是否成对或括号是否闭合"
                )
            }

            let effectiveMode = modeOverride ?? modeFromKeyword ?? .normal
            node = applyModeTransform(node, mode: effectiveMode)
            if effectiveMode == .exploding && detectedMode == .normal {
                detectedMode = .exploding
            }

            parsedPools.append(
                ParsedDicePool(
                    rawExpression: exprBody.trimmingCharacters(in: .whitespacesAndNewlines),
                    inlineLabel: inlineTag,
                    rootNode: node
                )
            )
        }

        let normalized = parsedPools.map { pool in
            if let label = pool.inlineLabel {
                return "\(pool.rawExpression) [\(label)]"
            }
            return pool.rawExpression
        }.joined(separator: ", ")

        return ParsedDiceExpression(
            originalExpression: expression,
            normalizedExpression: normalized,
            pools: parsedPools,
            inferredMode: detectedMode
        )
    }

    /// 【业务意图】：执行已解析或原始表达式；支持传入物理桌面真实停稳面值 `presetFaceValues` 以保持桌面与战报数据 100% 一致。
    public func evaluate<R: RandomNumberGenerator>(
        _ expression: String,
        mode: RollMode = .normal,
        presetFaceValues: [Int]? = nil,
        using rng: inout R
    ) throws -> DiceEvaluationReport {
        let parsed = try parse(expression, modeOverride: mode == .normal ? nil : mode)
        let activeMode = (mode == .normal) ? parsed.inferredMode : mode

        var presetIndex = 0
        var poolResults: [DicePoolResult] = []
        var allOutcomes: [DieOutcome] = []
        var totalSum = 0

        for pool in parsed.pools {
            var poolOutcomes: [DieOutcome] = []
            var poolConstant = 0
            let subtotal = try evalNode(
                pool.rootNode,
                outcomes: &poolOutcomes,
                flatConstant: &poolConstant,
                presetFaceValues: presetFaceValues,
                presetIndex: &presetIndex,
                rng: &rng
            )
            let breakdown = Self.formatPoolBreakdown(outcomes: poolOutcomes, constant: poolConstant, subtotal: subtotal)
            poolResults.append(
                DicePoolResult(
                    expression: pool.rawExpression,
                    inlineLabel: pool.inlineLabel,
                    subtotal: subtotal,
                    outcomes: poolOutcomes,
                    flatConstant: poolConstant,
                    breakdownText: breakdown
                )
            )
            allOutcomes.append(contentsOf: poolOutcomes)
            totalSum += subtotal
        }

        // 判定大成功与大失败：聚焦有效未舍弃的 d20 或 d100 核心骰
        let keptD20 = allOutcomes.filter { !$0.isDropped && $0.dieKind == .d20 }
        let keptD100 = allOutcomes.filter { !$0.isDropped && $0.dieKind == .d100 }
        let isCritSuccess = keptD20.contains { $0.faceValue == 20 } || keptD100.contains { $0.faceValue <= 5 }
        let isCritFailure = (!keptD20.isEmpty && keptD20.allSatisfy { $0.faceValue == 1 })
            || keptD100.contains { $0.faceValue >= 96 }

        let totalMod = poolResults.reduce(0) { $0 + $1.flatConstant }
        let formula = poolResults.map(\.breakdownText).joined(separator: " | ")

        return DiceEvaluationReport(
            parsed: parsed,
            mode: activeMode,
            poolResults: poolResults,
            allOutcomes: allOutcomes,
            totalModifier: totalMod,
            totalResult: totalSum,
            isCriticalSuccess: isCritSuccess,
            isCriticalFailure: isCritFailure,
            breakdownFormula: formula
        )
    }

    /// 使用系统随机源执行便捷重载。
    public func evaluate(
        _ expression: String,
        mode: RollMode = .normal,
        presetFaceValues: [Int]? = nil
    ) throws -> DiceEvaluationReport {
        var rng = SystemRandomNumberGenerator()
        return try evaluate(expression, mode: mode, presetFaceValues: presetFaceValues, using: &rng)
    }

    // MARK: - 预处理：多池拆分、标签与优劣势关键词

    private func splitMultiPools(_ text: String) throws -> [(text: String, offset: Int)] {
        var result: [(String, Int)] = []
        var depthParen = 0
        var depthBracket = 0
        var currentStart = text.startIndex
        var idx = text.startIndex
        var charOffset = 0
        var startOffset = 0

        while idx < text.endIndex {
            let ch = text[idx]
            if ch == "(" { depthParen += 1 }
            else if ch == ")" {
                depthParen -= 1
                if depthParen < 0 {
                    throw DiceParseError(position: charOffset, message: "存在多余的右括号 ')'", suggestion: "补全对应的左括号 '(' 或移除多余括号")
                }
            } else if ch == "[" { depthBracket += 1 }
            else if ch == "]" {
                depthBracket -= 1
                if depthBracket < 0 {
                    throw DiceParseError(position: charOffset, message: "存在多余的右方括号 ']'", suggestion: "检查标签括号是否匹配")
                }
            } else if (ch == "," || ch == ";") && depthParen == 0 && depthBracket == 0 {
                let slice = String(text[currentStart..<idx])
                if slice.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    throw DiceParseError(position: charOffset, message: "分隔符前缺少骰式", suggestion: "例如 1d20+4, 1d8+2")
                }
                result.append((slice, startOffset))
                let nextIdx = text.index(after: idx)
                currentStart = nextIdx
                startOffset = charOffset + 1
            }
            idx = text.index(after: idx)
            charOffset += 1
        }

        if depthParen != 0 {
            throw DiceParseError(position: charOffset - 1, message: "括号未闭合，缺少 ')'", suggestion: "请补全所有圆括号")
        }
        if depthBracket != 0 {
            throw DiceParseError(position: charOffset - 1, message: "标签方括号未闭合，缺少 ']'", suggestion: "例如 [火焰伤害]")
        }

        let tail = String(text[currentStart..<text.endIndex])
        if tail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw DiceParseError(position: max(0, charOffset - 1), message: "末尾分隔符后缺少骰式", suggestion: "移除末尾逗号或补全第二组骰式")
        }
        result.append((tail, startOffset))
        return result
    }

    private func extractInlineLabel(from segment: String, baseOffset: Int) -> (String, String?) {
        guard let open = segment.firstIndex(of: "["),
              let close = segment[open...].firstIndex(of: "]") else {
            return (segment, nil)
        }
        let label = String(segment[segment.index(after: open)..<close]).trimmingCharacters(in: .whitespacesAndNewlines)
        var cleaned = segment
        cleaned.removeSubrange(open...close)
        return (cleaned, label.isEmpty ? nil : label)
    }

    private func extractAdvDisKeyword(from segment: String) -> (String, RollMode?) {
        let lower = segment.lowercased()
        let parts = lower.split(whereSeparator: { $0.isWhitespace })
        if parts.contains("adv") || parts.contains("advantage") || segment.contains("优势") {
            let stripped = segment
                .replacingOccurrences(of: "advantage", with: "", options: .caseInsensitive)
                .replacingOccurrences(of: "adv", with: "", options: .caseInsensitive)
                .replacingOccurrences(of: "优势", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return (stripped.isEmpty ? "1d20" : stripped, .advantage)
        }
        if parts.contains("dis") || parts.contains("disadvantage") || segment.contains("劣势") {
            let stripped = segment
                .replacingOccurrences(of: "disadvantage", with: "", options: .caseInsensitive)
                .replacingOccurrences(of: "dis", with: "", options: .caseInsensitive)
                .replacingOccurrences(of: "劣势", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return (stripped.isEmpty ? "1d20" : stripped, .disadvantage)
        }
        return (segment, nil)
    }

    // MARK: - 词法分析器

    private func tokenize(_ text: String, baseOffset: Int) throws -> [DiceToken] {
        var tokens: [DiceToken] = []
        let chars = Array(text)
        var i = 0

        while i < chars.count {
            let ch = chars[i]
            let pos = baseOffset + i

            if ch.isWhitespace {
                i += 1
                continue
            }

            if ch.isNumber {
                var end = i
                while end < chars.count && chars[end].isNumber {
                    end += 1
                }
                let str = String(chars[i..<end])
                guard let val = Int(str) else {
                    throw DiceParseError(position: pos, message: "数字 '\(str)' 超出整数范围", suggestion: "请缩小骰数或修正值")
                }
                tokens.append(.number(val, position: pos))
                i = end
                continue
            }

            switch ch {
            case "+": tokens.append(.plus(position: pos)); i += 1
            case "-": tokens.append(.minus(position: pos)); i += 1
            case "*": tokens.append(.star(position: pos)); i += 1
            case "/": tokens.append(.slash(position: pos)); i += 1
            case "(": tokens.append(.lparen(position: pos)); i += 1
            case ")": tokens.append(.rparen(position: pos)); i += 1
            case "%": tokens.append(.percentMarker(position: pos)); i += 1
            case "=": tokens.append(.equalSign(position: pos)); i += 1
            case "!":
                if i + 1 < chars.count && chars[i + 1] == "!" {
                    tokens.append(.bang(compounding: true, position: pos))
                    i += 2
                } else {
                    tokens.append(.bang(compounding: false, position: pos))
                    i += 1
                }
            case "<":
                if i + 1 < chars.count && chars[i + 1] == "=" {
                    tokens.append(.lessThan(orEqual: true, position: pos))
                    i += 2
                } else {
                    tokens.append(.lessThan(orEqual: false, position: pos))
                    i += 1
                }
            case ">":
                if i + 1 < chars.count && chars[i + 1] == "=" {
                    tokens.append(.identifier(">=", position: pos))
                    i += 2
                } else {
                    tokens.append(.identifier(">", position: pos))
                    i += 1
                }
            default:
                if ch.isLetter {
                    // 特殊拆分：当字母以 d 开头后接 % 或 F，或紧跟数字（如 d20, kh3, dl1, min2, max5, ro<2）
                    var end = i
                    while end < chars.count && chars[end].isLetter {
                        end += 1
                    }
                    let word = String(chars[i..<end]).lowercased()
                    if word == "d" {
                        tokens.append(.dieMarker(position: pos))
                    } else if word == "df" {
                        tokens.append(.dieMarker(position: pos))
                        tokens.append(.fateMarker(position: pos + 1))
                    } else if word.hasPrefix("d") && word.count > 1 {
                        // 例如 "dh" / "dl"（keep/drop），必须保留完整标识符而非当成骰号
                        if word == "dh" || word == "dl" {
                            tokens.append(.identifier(word, position: pos))
                        } else {
                            throw DiceParseError(position: pos, message: "未知骰子关键词 '\(word)'", suggestion: "常见写法为 d20、d%、dF、dh1、dl1")
                        }
                    } else {
                        tokens.append(.identifier(word, position: pos))
                    }
                    i = end
                } else {
                    throw DiceParseError(position: pos, message: "不支持的字符 '\(ch)'", suggestion: "仅支持数字、d/kh/kl/dh/dl/!/r/min/max 及四则括号")
                }
            }
        }

        return tokens
    }

    // MARK: - 递归下降语法分析

    private struct TokenCursor {
        let tokens: [DiceToken]
        var index: Int = 0

        var isAtEnd: Bool { index >= tokens.count }

        func peek() -> DiceToken? {
            guard index < tokens.count else { return nil }
            return tokens[index]
        }

        mutating func advance() -> DiceToken? {
            guard index < tokens.count else { return nil }
            let t = tokens[index]
            index += 1
            return t
        }

        func position(of token: DiceToken) -> Int {
            switch token {
            case .number(_, let p), .dieMarker(let p), .percentMarker(let p), .fateMarker(let p),
                 .plus(let p), .minus(let p), .star(let p), .slash(let p),
                 .lparen(let p), .rparen(let p), .identifier(_, let p),
                 .bang(_, let p), .lessThan(_, let p), .equalSign(let p):
                return p
            }
        }
    }

    private func parseAddSub(_ cursor: inout TokenCursor) throws -> DiceASTNode {
        var node = try parseMulDiv(&cursor)
        while let token = cursor.peek() {
            switch token {
            case .plus:
                _ = cursor.advance()
                let rhs = try parseMulDiv(&cursor)
                node = .binary(op: .add, lhs: node, rhs: rhs)
            case .minus:
                _ = cursor.advance()
                let rhs = try parseMulDiv(&cursor)
                node = .binary(op: .subtract, lhs: node, rhs: rhs)
            default:
                return node
            }
        }
        return node
    }

    private func parseMulDiv(_ cursor: inout TokenCursor) throws -> DiceASTNode {
        var node = try parseUnary(&cursor)
        while let token = cursor.peek() {
            switch token {
            case .star:
                _ = cursor.advance()
                let rhs = try parseUnary(&cursor)
                node = .binary(op: .multiply, lhs: node, rhs: rhs)
            case .slash:
                _ = cursor.advance()
                let rhs = try parseUnary(&cursor)
                node = .binary(op: .divide, lhs: node, rhs: rhs)
            default:
                return node
            }
        }
        return node
    }

    private func parseUnary(_ cursor: inout TokenCursor) throws -> DiceASTNode {
        if let token = cursor.peek() {
            switch token {
            case .plus:
                _ = cursor.advance()
                return try parseUnary(&cursor)
            case .minus:
                _ = cursor.advance()
                return .negate(try parseUnary(&cursor))
            default:
                break
            }
        }
        return try parsePrimary(&cursor)
    }

    private func parsePrimary(_ cursor: inout TokenCursor) throws -> DiceASTNode {
        guard let token = cursor.peek() else {
            let lastPos = cursor.tokens.last.map { cursor.position(of: $0) + 1 } ?? 0
            throw DiceParseError(position: lastPos, message: "表达式不完整，缺少数字或骰子项", suggestion: "补充骰子如 1d20 或常数")
        }

        switch token {
        case .lparen:
            _ = cursor.advance()
            let inner = try parseAddSub(&cursor)
            guard let close = cursor.advance(), case .rparen = close else {
                throw DiceParseError(position: cursor.position(of: token), message: "缺少右括号 ')'", suggestion: "请闭合括号")
            }
            return inner

        case .dieMarker(let pos):
            _ = cursor.advance()
            return try parseDiceTail(count: 1, countPos: pos, cursor: &cursor)

        case .number(let value, let pos):
            _ = cursor.advance()
            if let next = cursor.peek(), case .dieMarker = next {
                _ = cursor.advance()
                return try parseDiceTail(count: value, countPos: pos, cursor: &cursor)
            }
            return .constant(value)

        default:
            throw DiceParseError(
                position: cursor.position(of: token),
                message: "意外的符号位置",
                suggestion: "此处应输入数字、括号或骰式（如 2d6）"
            )
        }
    }

    private func parseDiceTail(count: Int, countPos: Int, cursor: inout TokenCursor) throws -> DiceASTNode {
        guard count >= 1 && count <= Self.maxDiceCount else {
            throw DiceParseError(
                position: countPos,
                message: "单组骰子数量 \(count) 超出允许范围（1~\(Self.maxDiceCount)）",
                suggestion: "请将单组掷骰颗数控制在 1 到 \(Self.maxDiceCount) 之间"
            )
        }

        guard let sideToken = cursor.advance() else {
            throw DiceParseError(position: countPos + 1, message: "骰号 'd' 后缺少面数", suggestion: "例如 d20、d6、d% 或 dF")
        }

        let sides: Int
        var isFate = false
        var isPercent = false

        switch sideToken {
        case .number(let s, let spos):
            guard s >= 2 && s <= Self.maxDieSides else {
                throw DiceParseError(
                    position: spos,
                    message: "骰子面数 d\(s) 无效（允许 2~\(Self.maxDieSides)）",
                    suggestion: "标准多面骰为 d4 / d6 / d8 / d10 / d12 / d20 / d100"
                )
            }
            sides = s
        case .percentMarker:
            sides = 100
            isPercent = true
        case .fateMarker:
            sides = 3
            isFate = true
        default:
            throw DiceParseError(
                position: cursor.position(of: sideToken),
                message: "骰号 'd' 后必须紧跟面数、'%' 或 'F'",
                suggestion: "例如 1d20、1d%、4dF"
            )
        }

        var spec = DiceGroupSpec(count: count, sides: sides, isFateDice: isFate, isPercentile: isPercent)

        // 解析后置修饰符：kh/k/kl/dh/dl, !/!!/!>=X, r<X/ro<X, minX/maxX
        while let mod = cursor.peek() {
            switch mod {
            case .identifier(let word, let mpos):
                if word == "kh" || word == "k" || word == "kl" || word == "dh" || word == "dl" {
                    _ = cursor.advance()
                    let keepCount: Int
                    if let numTok = cursor.peek(), case .number(let n, let npos) = numTok {
                        _ = cursor.advance()
                        guard n >= 1 else {
                            throw DiceParseError(position: npos, message: "保留/舍弃骰数必须大于 0", suggestion: "例如 4d6kh3 或 2d20kl1")
                        }
                        keepCount = n
                    } else {
                        keepCount = 1
                    }
                    let rule: DiceKeepDropRule
                    switch word {
                    case "kh", "k": rule = .keepHighest(keepCount)
                    case "kl": rule = .keepLowest(keepCount)
                    case "dh": rule = .dropHighest(keepCount)
                    default: rule = .dropLowest(keepCount)
                    }
                    spec.keepDropRules.append(rule)
                } else if word == "r" || word == "ro" {
                    _ = cursor.advance()
                    let onceOnly = (word == "ro")
                    let comp: DiceRerollRule.Comparator
                    let val: Int
                    if let next = cursor.peek() {
                        switch next {
                        case .lessThan(let orEq, _):
                            _ = cursor.advance()
                            comp = orEq ? .lessOrEqual : .lessThan
                            val = try expectNumber(cursor: &cursor, contextPos: mpos, hint: "重掷阈值")
                        case .equalSign:
                            _ = cursor.advance()
                            comp = .equal
                            val = try expectNumber(cursor: &cursor, contextPos: mpos, hint: "重掷面值")
                        case .number(let n, _):
                            _ = cursor.advance()
                            comp = .equal
                            val = n
                        default:
                            throw DiceParseError(position: mpos, message: "重掷语法不完整", suggestion: "例如 r<2、r=1 或 ro<=2")
                        }
                    } else {
                        throw DiceParseError(position: mpos, message: "重掷指令后缺少比较条件", suggestion: "例如 2d6r<2")
                    }
                    // 防死循环检查：若全范围重掷且非单次重掷，直接提示错误
                    if !onceOnly && !isFate {
                        let allMatch = (1...sides).allSatisfy {
                            DiceRerollRule(comparator: comp, value: val, onceOnly: false).matches($0)
                        }
                        if allMatch {
                            throw DiceParseError(position: mpos, message: "重掷条件会覆盖全部骰面导致死循环", suggestion: "缩小重掷阈值或使用单次重掷 ro")
                        }
                    }
                    spec.rerollRule = DiceRerollRule(comparator: comp, value: val, onceOnly: onceOnly)
                } else if word == "min" || word == "max" {
                    _ = cursor.advance()
                    let bound = try expectNumber(cursor: &cursor, contextPos: mpos, hint: "\(word) 阈值")
                    if word == "min" {
                        spec.minFaceFloor = bound
                    } else {
                        spec.maxFaceCeiling = bound
                    }
                } else {
                    throw DiceParseError(position: mpos, message: "未知骰子修饰符 '\(word)'", suggestion: "支持 kh/kl/dh/dl/!/r/ro/min/max")
                }

            case .bang(let compounding, let bpos):
                _ = cursor.advance()
                guard !isFate else {
                    throw DiceParseError(position: bpos, message: "命运骰 dF 不支持爆骰修饰", suggestion: "请移除 '!'")
                }
                var threshold = sides
                if let next = cursor.peek(), case .identifier(let cmp, _) = next, (cmp == ">=" || cmp == ">") {
                    _ = cursor.advance()
                    let val = try expectNumber(cursor: &cursor, contextPos: bpos, hint: "爆骰阈值")
                    threshold = (cmp == ">") ? (val + 1) : val
                } else if let next = cursor.peek(), case .number(let n, _) = next {
                    _ = cursor.advance()
                    threshold = n
                }
                guard threshold >= 2 else {
                    throw DiceParseError(position: bpos, message: "爆骰触发阈值必须 ≥ 2，否则会无限连爆", suggestion: "例如 1d6! 或 2d10!>=9")
                }
                spec.explodeRule = DiceExplodeRule(threshold: threshold, isCompounding: compounding)

            default:
                return .diceGroup(spec)
            }
        }

        return .diceGroup(spec)
    }

    private func expectNumber(cursor: inout TokenCursor, contextPos: Int, hint: String) throws -> Int {
        guard let next = cursor.advance(), case .number(let v, _) = next else {
            throw DiceParseError(position: contextPos, message: "缺少\(hint)整数", suggestion: "请在指令后补充整数阈值")
        }
        return v
    }

    /// 【业务意图】：将模式（如外部强制指定优势/劣势/爆骰）应用到最主要的核心骰子上。
    private func applyModeTransform(_ node: DiceASTNode, mode: RollMode) -> DiceASTNode {
        switch mode {
        case .normal, .secretGM:
            return node
        case .advantage, .disadvantage:
            var transformed = false
            return transformFirstD20(in: node, isAdvantage: mode == .advantage, didTransform: &transformed)
        case .exploding:
            return applyExplodingFlag(in: node)
        }
    }

    private func transformFirstD20(in node: DiceASTNode, isAdvantage: Bool, didTransform: inout Bool) -> DiceASTNode {
        switch node {
        case .constant:
            return node
        case .negate(let inner):
            return .negate(transformFirstD20(in: inner, isAdvantage: isAdvantage, didTransform: &didTransform))
        case .binary(let op, let lhs, let rhs):
            let l = transformFirstD20(in: lhs, isAdvantage: isAdvantage, didTransform: &didTransform)
            let r = transformFirstD20(in: rhs, isAdvantage: isAdvantage, didTransform: &didTransform)
            return .binary(op: op, lhs: l, rhs: r)
        case .diceGroup(var spec):
            if !didTransform && !spec.isFateDice && spec.count == 1 && spec.keepDropRules.isEmpty {
                didTransform = true
                spec = DiceGroupSpec(
                    count: 2,
                    sides: spec.sides,
                    isFateDice: spec.isFateDice,
                    isPercentile: spec.isPercentile,
                    keepDropRules: [isAdvantage ? .keepHighest(1) : .keepLowest(1)],
                    explodeRule: spec.explodeRule,
                    rerollRule: spec.rerollRule,
                    minFaceFloor: spec.minFaceFloor,
                    maxFaceCeiling: spec.maxFaceCeiling
                )
            }
            return .diceGroup(spec)
        }
    }

    private func applyExplodingFlag(in node: DiceASTNode) -> DiceASTNode {
        switch node {
        case .constant: return node
        case .negate(let inner): return .negate(applyExplodingFlag(in: inner))
        case .binary(let op, let lhs, let rhs):
            return .binary(op: op, lhs: applyExplodingFlag(in: lhs), rhs: applyExplodingFlag(in: rhs))
        case .diceGroup(var spec):
            if !spec.isFateDice && spec.explodeRule == nil {
                spec.explodeRule = DiceExplodeRule(threshold: spec.sides, isCompounding: false)
            }
            return .diceGroup(spec)
        }
    }

    // MARK: - AST 递归求值

    private func evalNode<R: RandomNumberGenerator>(
        _ node: DiceASTNode,
        outcomes: inout [DieOutcome],
        flatConstant: inout Int,
        presetFaceValues: [Int]?,
        presetIndex: inout Int,
        rng: inout R
    ) throws -> Int {
        switch node {
        case .constant(let v):
            flatConstant += v
            return v
        case .negate(let inner):
            var innerConstant = 0
            let val = try evalNode(
                inner,
                outcomes: &outcomes,
                flatConstant: &innerConstant,
                presetFaceValues: presetFaceValues,
                presetIndex: &presetIndex,
                rng: &rng
            )
            flatConstant -= innerConstant
            return -val
        case .binary(let op, let lhs, let rhs):
            var leftConst = 0
            var rightConst = 0
            let lVal = try evalNode(lhs, outcomes: &outcomes, flatConstant: &leftConst, presetFaceValues: presetFaceValues, presetIndex: &presetIndex, rng: &rng)
            let rVal = try evalNode(rhs, outcomes: &outcomes, flatConstant: &rightConst, presetFaceValues: presetFaceValues, presetIndex: &presetIndex, rng: &rng)
            switch op {
            case .add:
                flatConstant += (leftConst + rightConst)
                return lVal + rVal
            case .subtract:
                flatConstant += (leftConst - rightConst)
                return lVal - rVal
            case .multiply:
                return lVal * rVal
            case .divide:
                guard rVal != 0 else {
                    throw DiceParseError(position: 0, message: "除法运算中除数为 0", suggestion: "请确保除数大于 0")
                }
                return lVal / rVal
            }
        case .diceGroup(let spec):
            let rolled = rollGroup(spec, presetFaceValues: presetFaceValues, presetIndex: &presetIndex, rng: &rng)
            outcomes.append(contentsOf: rolled)
            return rolled.filter { !$0.isDropped }.reduce(0) { $0 + $1.faceValue }
        }
    }

    private struct WorkingDie {
        var value: Int
        var isExploded: Bool
        var isDropped: Bool = false
    }

    private func rollGroup<R: RandomNumberGenerator>(
        _ spec: DiceGroupSpec,
        presetFaceValues: [Int]?,
        presetIndex: inout Int,
        rng: inout R
    ) -> [DieOutcome] {

        func drawSingleFace(usePreset: Bool) -> Int {
            var raw: Int
            if usePreset, let presetFaceValues, presetIndex < presetFaceValues.count {
                raw = presetFaceValues[presetIndex]
                presetIndex += 1
            } else if spec.isFateDice {
                raw = Int.random(in: -1...1, using: &rng)
            } else {
                raw = Int.random(in: 1...spec.sides, using: &rng)
            }
            if !spec.isFateDice {
                raw = max(1, min(spec.sides, raw))
            }
            return raw
        }

        func applyRerollAndClamp(initial: Int) -> Int {
            var val = initial
            if let reroll = spec.rerollRule, reroll.matches(val) {
                var attempts = 0
                repeat {
                    val = drawSingleFace(usePreset: false)
                    attempts += 1
                } while !reroll.onceOnly && reroll.matches(val) && attempts < Self.maxRerollsPerDie
            }
            if let floorVal = spec.minFaceFloor {
                val = max(floorVal, val)
            }
            if let ceilVal = spec.maxFaceCeiling {
                val = min(ceilVal, val)
            }
            return val
        }

        var working: [WorkingDie] = []
        var explosionCount = 0

        for _ in 0..<spec.count {
            let initialFace = applyRerollAndClamp(initial: drawSingleFace(usePreset: true))
            if let explode = spec.explodeRule, explode.isCompounding {
                var compoundTotal = initialFace
                var current = initialFace
                while current >= explode.threshold && explosionCount < Self.maxExplosionsPerGroup {
                    explosionCount += 1
                    current = applyRerollAndClamp(initial: drawSingleFace(usePreset: false))
                    compoundTotal += current
                }
                working.append(WorkingDie(value: compoundTotal, isExploded: compoundTotal > initialFace))
            } else {
                working.append(WorkingDie(value: initialFace, isExploded: false))
                if let explode = spec.explodeRule {
                    var current = initialFace
                    while current >= explode.threshold && explosionCount < Self.maxExplosionsPerGroup {
                        explosionCount += 1
                        let bonus = applyRerollAndClamp(initial: drawSingleFace(usePreset: false))
                        working.append(WorkingDie(value: bonus, isExploded: true))
                        current = bonus
                    }
                }
            }
        }

        // 依序执行保高/保低/舍高/舍低标记
        for rule in spec.keepDropRules {
            let activeIndices = working.indices.filter { !working[$0].isDropped }
            let sortedAsc = activeIndices.sorted { working[$0].value < working[$1].value }
            switch rule {
            case .keepHighest(let k):
                let dropCount = max(0, sortedAsc.count - k)
                for idx in sortedAsc.prefix(dropCount) {
                    working[idx].isDropped = true
                }
            case .keepLowest(let k):
                let dropCount = max(0, sortedAsc.count - k)
                for idx in sortedAsc.suffix(dropCount) {
                    working[idx].isDropped = true
                }
            case .dropHighest(let d):
                let dropCount = min(sortedAsc.count, max(0, d))
                for idx in sortedAsc.suffix(dropCount) {
                    working[idx].isDropped = true
                }
            case .dropLowest(let d):
                let dropCount = min(sortedAsc.count, max(0, d))
                for idx in sortedAsc.prefix(dropCount) {
                    working[idx].isDropped = true
                }
            }
        }

        let dieKind = spec.mappedDieKind
        return working.map {
            DieOutcome(dieKind: dieKind, faceValue: $0.value, isDropped: $0.isDropped, isExploded: $0.isExploded)
        }
    }

    private static func formatPoolBreakdown(outcomes: [DieOutcome], constant: Int, subtotal: Int) -> String {
        let dicePart = outcomes.map { out -> String in
            let prefix = out.isExploded ? "⚡" : ""
            if out.isDropped {
                return "~~\(out.faceValue)~~"
            }
            return "\(prefix)\(out.faceValue)"
        }.joined(separator: ", ")

        let constPart: String
        if constant > 0 {
            constPart = " + \(constant)"
        } else if constant < 0 {
            constPart = " - \(abs(constant))"
        } else {
            constPart = ""
        }

        if dicePart.isEmpty {
            return "\(subtotal)"
        }
        return "[\(dicePart)]\(constPart) = \(subtotal)"
    }
}
