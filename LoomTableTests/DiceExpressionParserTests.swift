//
//  DiceExpressionParserTests.swift
//  LoomTableTests
//
//  【职责说明】：验证全语法掷骰表达式解析器与求值引擎（基础 NdM+K、四则括号、kh/kl/dh/dl、爆骰、重掷、min/max、d%/dF、优势劣势、多池、物理读数注入及全套边界错误诊断）。
//  【设计模式】：Swift Testing 单元测试套件。
//  【设计原则】：遵循单一职责原则 (SRP) 与确定性测试原则（注入 SplitMix64Generator / presetFaceValues）。
//

import Foundation
import Testing
@testable import LoomTable

@Suite("骰子表达式解析器与求值引擎测试")
struct DiceExpressionParserTests {

    private let evaluator = StandardDiceExpressionEvaluator()

    @Test("基础 NdM+K、缺省单骰 dM 与正负修正值求值精确")
    func testBasicExpressionsWithPresets() throws {
        var rng = SplitMix64Generator(seed: 1)
        let rep1 = try evaluator.evaluate("2d6+4", mode: .normal, presetFaceValues: [3, 5], using: &rng)
        #expect(rep1.totalResult == 12)
        #expect(rep1.totalModifier == 4)
        #expect(rep1.allOutcomes.count == 2)
        #expect(rep1.allOutcomes.map(\.faceValue) == [3, 5])

        let rep2 = try evaluator.evaluate("d20-2", mode: .normal, presetFaceValues: [17], using: &rng)
        #expect(rep2.totalResult == 15)
        #expect(rep2.totalModifier == -2)
    }

    @Test("四则运算优先级、一元负号与嵌套括号求值精确")
    func testArithmeticPrecedenceAndParentheses() throws {
        var rng = SplitMix64Generator(seed: 2)
        let rep = try evaluator.evaluate("(1d6+2)*2-1d4", mode: .normal, presetFaceValues: [4, 3], using: &rng)
        // (4 + 2) * 2 - 3 = 9
        #expect(rep.totalResult == 9)

        let neg = try evaluator.evaluate("-1d8+10", mode: .normal, presetFaceValues: [6], using: &rng)
        #expect(neg.totalResult == 4)
    }

    @Test("保留/舍弃规则 kh/k/kl/dh/dl 标记淘汰状态且计算准确")
    func testKeepAndDropRules() throws {
        var rng = SplitMix64Generator(seed: 3)

        // 4d6kh3: 预设 [2, 6, 4, 5] -> 丢弃 2，保留 6+4+5 = 15
        let kh = try evaluator.evaluate("4d6kh3", mode: .normal, presetFaceValues: [2, 6, 4, 5], using: &rng)
        #expect(kh.totalResult == 15)
        #expect(kh.allOutcomes.filter(\.isDropped).map(\.faceValue) == [2])

        // 4d6dl1 等效于 4d6kh3
        let dl = try evaluator.evaluate("4d6dl1", mode: .normal, presetFaceValues: [1, 5, 3, 6], using: &rng)
        #expect(dl.totalResult == 14)

        // 3d10kl1 取最低面
        let kl = try evaluator.evaluate("3d10kl1", mode: .normal, presetFaceValues: [9, 2, 7], using: &rng)
        #expect(kl.totalResult == 2)
        #expect(kl.allOutcomes.filter { !$0.isDropped }.count == 1)

        // 3d10dh1 舍最高
        let dh = try evaluator.evaluate("3d10dh1", mode: .normal, presetFaceValues: [9, 2, 7], using: &rng)
        #expect(dh.totalResult == 9)
    }

    @Test("优势与劣势模式（参数覆盖与关键词 adv/dis）自动展开为 2d20 选高/低")
    func testAdvantageAndDisadvantageModes() throws {
        var rng = SplitMix64Generator(seed: 4)
        let adv = try evaluator.evaluate("1d20+5", mode: .advantage, presetFaceValues: [4, 19], using: &rng)
        #expect(adv.allOutcomes.count == 2)
        #expect(adv.totalResult == 24)
        #expect(adv.isCriticalSuccess == false) // 19 非 20

        let advCrit = try evaluator.evaluate("1d20+3 adv", mode: .normal, presetFaceValues: [1, 20], using: &rng)
        #expect(advCrit.mode == .advantage)
        #expect(advCrit.totalResult == 23)
        #expect(advCrit.isCriticalSuccess == true)
        #expect(advCrit.isCriticalFailure == false) // 1 被优势丢弃，不应判定大失败

        let dis = try evaluator.evaluate("1d20+2 dis", mode: .normal, presetFaceValues: [18, 1], using: &rng)
        #expect(dis.mode == .disadvantage)
        #expect(dis.totalResult == 3)
        #expect(dis.isCriticalFailure == true)
    }

    @Test("爆骰 ! 与合并爆骰 !! 正确追加且受 64 次安全上限保护")
    func testExplodingAndCompoundingDice() throws {
        var rng = SplitMix64Generator(seed: 5)
        // 1d6! 当第一颗投出 6 时必须触发至少一次追加骰
        let rep = try evaluator.evaluate("1d6!", mode: .normal, presetFaceValues: [6], using: &rng)
        #expect(rep.allOutcomes.count >= 2)
        #expect(rep.allOutcomes[0].faceValue == 6)
        #expect(rep.allOutcomes[1].isExploded == true)
        #expect(rep.totalResult >= 7)

        // 合并爆骰 1d4!!：总结果叠加进单颗骰面
        let comp = try evaluator.evaluate("1d4!!", mode: .normal, presetFaceValues: [4], using: &rng)
        #expect(comp.allOutcomes.count == 1)
        #expect(comp.allOutcomes[0].isExploded == true)
        #expect(comp.totalResult >= 5)
    }

    @Test("重掷规则 r<2 / ro<=2 与 min/max 钳制生效")
    func testRerollAndMinMaxClamping() throws {
        var rng = SplitMix64Generator(seed: 6)
        // 连续 4 颗 1 在 r<2 下全被重掷成 >= 2
        let reroll = try evaluator.evaluate("4d6r<2", mode: .normal, presetFaceValues: [1, 1, 1, 1], using: &rng)
        #expect(reroll.allOutcomes.allSatisfy { $0.faceValue >= 2 })

        // min3 钳制将低于 3 的骰面拉至 3
        let minClamp = try evaluator.evaluate("2d6min3", mode: .normal, presetFaceValues: [1, 5], using: &rng)
        #expect(minClamp.allOutcomes.map(\.faceValue) == [3, 5])
        #expect(minClamp.totalResult == 8)
    }

    @Test("百分骰 d% 与命运骰 dF 求值范围正确")
    func testPercentileAndFateDice() throws {
        var rng = SplitMix64Generator(seed: 7)
        let pct = try evaluator.evaluate("1d%", mode: .normal, presetFaceValues: [42], using: &rng)
        #expect(pct.totalResult == 42)
        #expect(pct.allOutcomes.first?.dieKind == .d100)

        let critPct = try evaluator.evaluate("d%", mode: .normal, presetFaceValues: [3], using: &rng)
        #expect(critPct.isCriticalSuccess == true)

        let fate = try evaluator.evaluate("4dF+2", mode: .normal, presetFaceValues: nil, using: &rng)
        #expect(fate.allOutcomes.count == 4)
        #expect(fate.totalResult >= -2 && fate.totalResult <= 6)
    }

    @Test("多池逗号分隔与 [内联标签] 正确拆分并汇总")
    func testMultiPoolWithInlineLabels() throws {
        var rng = SplitMix64Generator(seed: 8)
        let multi = try evaluator.evaluate("1d8+4 [武器斩击], 2d6 [烈焰附伤]", mode: .normal, presetFaceValues: [7, 3, 5], using: &rng)
        #expect(multi.poolResults.count == 2)
        #expect(multi.poolResults[0].inlineLabel == "武器斩击")
        #expect(multi.poolResults[0].subtotal == 11)
        #expect(multi.poolResults[1].inlineLabel == "烈焰附伤")
        #expect(multi.poolResults[1].subtotal == 8)
        #expect(multi.totalResult == 19)
    }

    @Test("报告转换 DiceRoll 完整携带归属与修正值溯源")
    func testToDiceRollPreservesContext() throws {
        var rng = SplitMix64Generator(seed: 9)
        let report = try evaluator.evaluate("1d20+6", mode: .normal, presetFaceValues: [20], using: &rng)
        let campId = UUID()
        let charId = UUID()
        let traces = [
            DiceModifierTrace(label: "力量", value: 4, category: .attribute),
            DiceModifierTrace(label: "熟练", value: 2, category: .proficiency)
        ]
        let roll = report.toDiceRoll(
            campaignId: campId,
            characterId: charId,
            rollerName: "霍尔",
            label: "战锤命中",
            sceneTag: "近战",
            modifierBreakdown: traces,
            isPrivateToGM: true,
            dieMaterial: .forgedIron
        )
        #expect(roll.campaignId == campId)
        #expect(roll.characterId == charId)
        #expect(roll.totalResult == 26)
        #expect(roll.isCriticalSuccess == true)
        #expect(roll.isPrivateToGM == true)
        #expect(roll.dieMaterial == .forgedIron)
        #expect(roll.modifierBreakdown.count == 2)
    }

    @Test("非法输入（空串、0d6、d0、超数量、未闭合括号、除零、无限重掷、未知符）均抛出带建议的 DiceParseError")
    func testInvalidExpressionsThrowDiagnosticErrors() throws {
        let invalidCases = [
            "",
            "   ",
            "0d6",
            "1d0",
            "1d1",
            "101d6",
            "(1d6+2",
            "1d6+2)",
            "1d6/",
            "1d6/0",
            "1d6!>=1",
            "1d6r<=6",
            "1d6xyz",
            "1d20,",
            "1d20+@"
        ]

        var rng = SplitMix64Generator(seed: 10)
        for bad in invalidCases {
            do {
                _ = try evaluator.evaluate(bad, mode: .normal, presetFaceValues: nil, using: &rng)
                Issue.record("期望抛出 DiceParseError，但意外通过：\(bad)")
            } catch let err as DiceParseError {
                #expect(!err.message.isEmpty)
            } catch {
                Issue.record("抛出了非 DiceParseError 错误：\(error)")
            }
        }
    }
}
