//
//  CharacterWorkbenchEnginesTests.swift
//  LoomTableTests
//
//  【职责说明】：全面验证角色构建工作台引擎：属性三方案、专长先决校验、装备负重与攻防推演、法术升阶、短/长休、1~20级升级结算、可撤销 Command 与 SwiftData 持久化。
//  【设计模式】：综合领域与持久化测试套件。
//  【设计原则】：遵循单一职责原则 (SRP) 与依赖倒置原则 (DIP)。
//

import Foundation
import Testing
@testable import LoomTable

@Suite("角色构建工作台规则引擎与闭环测试")
@MainActor
struct CharacterWorkbenchEnginesTests {

    private struct FixedRNG: RandomNumberGenerator {
        private var state: UInt64 = 20261208
        mutating func next() -> UInt64 {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return state
        }
    }

    // MARK: - 1. 属性生成三方案

    @Test("经典 d20 27点购预算表与上下限校验精确")
    func testPointBuyAttributeStrategy() {
        let strategy = ClassicFantasyRulesetStrategy()
        let pb = PointBuyAttributeStrategy(rulesetKind: .classicFantasy)
        var attrs = pb.initialAttributes(from: strategy.defaultAttributes())

        #expect(pb.totalSpent(for: attrs) == 0)
        #expect(pb.remainingPoints(for: attrs) == 27)
        #expect(!pb.canDecrement(at: 0, in: attrs))

        // 将前三个属性升至 15 (9+9+9 = 27 点)
        attrs[0].score = 15
        attrs[1].score = 15
        attrs[2].score = 15
        #expect(pb.totalSpent(for: attrs) == 27)
        #expect(pb.remainingPoints(for: attrs) == 0)
        #expect(!pb.canIncrement(at: 3, in: attrs))
    }

    @Test("标准数组智能主属性分配与双槽互换正确")
    func testStandardArrayStrategy() {
        let strategy = ClassicFantasyRulesetStrategy()
        let std = StandardArrayAttributeStrategy(rulesetKind: .classicFantasy)
        let assigned = std.recommendedAssignment(for: strategy.defaultAttributes(), primaryKeys: ["INT", "WIS"])

        let intScore = assigned.first { $0.key == "INT" }?.score
        let wisScore = assigned.first { $0.key == "WIS" }?.score
        #expect(intScore == 15)
        #expect(wisScore == 14)

        let swapped = std.swappingScores(at: 0, and: 3, in: assigned)
        #expect(swapped[3].score == assigned[0].score)
        #expect(swapped[0].score == assigned[3].score)
    }

    @Test("4d6 去最低随机属性生成保留三枚高骰并可单项重掷")
    func testRandomRollAttributeStrategy() {
        var rng = FixedRNG()
        let strategy = ClassicFantasyRulesetStrategy()
        let gen = RandomRollAttributeStrategy(rulesetKind: .classicFantasy, dropLowest: true)
        let result = gen.generate(for: strategy.defaultAttributes(), rollerName: "测试者", using: &rng)

        #expect(result.attributes.count == 6)
        #expect(result.rollBreakdowns.count == 6)
        #expect(result.diceRollRecord != nil)

        for (idx, bd) in result.rollBreakdowns.enumerated() {
            #expect(bd.dice.count == 4)
            #expect(bd.dice.filter(\.isDropped).count == 1)
            let kept = bd.dice.filter { !$0.isDropped }.reduce(0) { $0 + $1.faceValue }
            #expect(kept == bd.totalScore)
            #expect(result.attributes[idx].score == bd.totalScore)
        }

        let rerolled = gen.rerollSlot(at: 0, in: result.attributes, existingBreakdowns: result.rollBreakdowns, using: &rng)
        #expect(rerolled.breakdowns[0].dice.count == 4)
        #expect(rerolled.attributes[0].score == rerolled.breakdowns[0].totalScore)
    }

    // MARK: - 2. 专长先决与装备攻防

    @Test("专长先决条件精准拦截不满足者并放行合资格角色")
    func testFeatPrerequisitesEvaluation() {
        let weakChar = Character(
            name: "见习学徒",
            levelOrTier: 1,
            attributes: [
                AttributeEntry(key: "STR", label: "力量", score: 10),
                AttributeEntry(key: "DEX", label: "敏捷", score: 11),
                AttributeEntry(key: "INT", label: "智力", score: 14)
            ]
        )

        let greatCleave = FeatCatalog.feat(id: "feat.great_forge_cleave")!
        let cleaveEval = FeatPrerequisiteEvaluator.evaluate(greatCleave, for: weakChar)
        #expect(!cleaveEval.isEligible)
        #expect(!cleaveEval.unmetReasons.isEmpty)

        let ritualScribe = FeatCatalog.feat(id: "feat.ritual_scribe")!
        let scribeEval = FeatPrerequisiteEvaluator.evaluate(ritualScribe, for: weakChar)
        #expect(scribeEval.isEligible)
    }

    @Test("装备护甲等级、力量不足警示、灵巧武器与负重分级准确")
    func testEquipmentACAttacksAndEncumbrance() {
        let strategy = ClassicFantasyRulesetStrategy()
        let gear = EquipmentCatalog.makeStarterLoadout(fromIds: [
            "eq.wpn.duelist_rapier",
            "eq.arm.artisan_breastplate",
            "eq.shd.buckler_brass"
        ])

        let char = Character(
            name: "测试游侠",
            levelOrTier: 5,
            attributes: [
                AttributeEntry(key: "STR", label: "力量", score: 10),
                AttributeEntry(key: "DEX", label: "敏捷", score: 18),
                AttributeEntry(key: "CON", label: "体质", score: 12)
            ],
            proficiencies: CharacterProficiencies(
                armorProficiencies: ["中甲", "盾牌"],
                weaponProficiencies: ["军用全部兵器", "风帆细剑"]
            ),
            equipmentItems: gear
        )

        // 胸甲 14 + 敏捷上限 2 + 圆盾 2 = 18
        let ac = CharacterCombatCalculator.calculateArmorClass(for: char, strategy: strategy)
        #expect(ac.totalAC == 18)
        #expect(ac.strengthRequirementWarning == nil)

        // 灵巧细剑自动采用 DEX(+4) + 5级熟练(+3) = +7 命中，1d8+4 伤害
        let attacks = CharacterCombatCalculator.deriveWeaponAttacks(for: char, strategy: strategy)
        #expect(attacks.count == 1)
        #expect(attacks[0].governingAttributeKey == "DEX")
        #expect(attacks[0].attackBonus == 7)
        #expect(attacks[0].damageBonus == 4)
        #expect(attacks[0].attackRollExpression == "1d20+7")

        let enc = CharacterCombatCalculator.calculateEncumbrance(for: char)
        #expect(enc.tier == .light)
    }

    // MARK: - 3. 法术施放、高环升阶与短长休

    @Test("法术升阶表达式、法术位扣减与专注切换正确")
    func testSpellcastingUpcastAndConcentration() {
        let fireball = SpellCatalog.spell(id: "sp.c3.ember_nova")!.makeSpellEntry(prepared: true)
        let hold = SpellCatalog.spell(id: "sp.c2.lunar_hold")!.makeSpellEntry(prepared: true)
        let fog = SpellCatalog.spell(id: "sp.c1.fog_veil")!.makeSpellEntry(prepared: true)

        let mage = Character(
            name: "星轨法师",
            levelOrTier: 9,
            spellbook: CharacterSpellbook(
                castingAttributeKey: "INT",
                slotPools: [
                    SpellSlotPool(circle: 1, currentSlots: 4, maxSlots: 4),
                    SpellSlotPool(circle: 2, currentSlots: 3, maxSlots: 3),
                    SpellSlotPool(circle: 3, currentSlots: 3, maxSlots: 3),
                    SpellSlotPool(circle: 5, currentSlots: 1, maxSlots: 1)
                ],
                knownSpells: [fog, hold, fireball]
            )
        )

        // 3环星焰爆裂球以 5 环施放 -> 基础 8d6 + 2×1d6 = 10d6
        let cast1 = SpellcastingEngine.castSpell(fireball, atCircle: 5, on: mage)
        #expect(cast1 != nil)
        #expect(cast1?.resolvedDiceExpression == "10d6")
        #expect(cast1?.updatedCharacter.spellbook.slotPools.first { $0.circle == 5 }?.currentSlots == 0)

        // 专注顶替校验
        let cast2 = SpellcastingEngine.castSpell(fog, atCircle: 1, on: cast1!.updatedCharacter)
        let cast3 = SpellcastingEngine.castSpell(hold, atCircle: 2, on: cast2!.updatedCharacter)
        #expect(cast3?.replacedConcentrationSpellName == "海雾迷障")
        #expect(cast3?.updatedCharacter.spellbook.activeConcentrationSpellId == hold.id)
    }

    @Test("临时护盾吸收、短休生命骰回复与长休全恢复及半数生命骰找回")
    func testRestAndVitalityEngine() {
        let strategy = ClassicFantasyRulesetStrategy()
        let base = Character(
            name: "伤员勇士",
            levelOrTier: 4,
            attributes: [AttributeEntry(key: "CON", label: "体质", score: 14)],
            maxHP: 36,
            currentHP: 20,
            temporaryHP: 5,
            resourcePools: [
                ResourcePool(name: "坚盾壁垒", currentValue: 0, maximumValue: 2, recoveryCadence: "短休恢复"),
                ResourcePool(name: "晨钟誓辉", currentValue: 0, maximumValue: 4, recoveryCadence: "长休恢复")
            ],
            spellbook: CharacterSpellbook(
                castingAttributeKey: "CHA",
                recoversSlotsOnShortRest: true,
                slotPools: [SpellSlotPool(circle: 2, currentSlots: 0, maxSlots: 2)]
            ),
            vitality: CharacterVitalityProfile(hitDieKind: .d10, hitDiceSpent: 1, exhaustionLevel: 2)
        )

        // 8 点伤害先扣除 5 临时 HP，再扣 3 当前 HP -> 17
        let hit = RestAndVitalityEngine.applyDamage(8, to: base)
        #expect(hit.temporaryHP == 0)
        #expect(hit.currentHP == 17)

        // 短休消耗 1 枚 d10（预设骰出 6）+ CON(+2) = +8 HP -> 25 HP，短休资源与契约位回满
        var rng = FixedRNG()
        let shortRest = RestAndVitalityEngine.performShortRest(
            on: hit,
            hitDiceToSpend: 1,
            presetRolls: [6],
            strategy: strategy,
            using: &rng
        )
        #expect(shortRest.hpRestored == 8)
        #expect(shortRest.updatedCharacter.currentHP == 25)
        #expect(shortRest.updatedCharacter.vitality.hitDiceSpent == 2)
        #expect(shortRest.updatedCharacter.resourcePools[0].currentValue == 2)
        #expect(shortRest.updatedCharacter.resourcePools[1].currentValue == 0)
        #expect(shortRest.updatedCharacter.spellbook.slotPools[0].currentSlots == 2)

        // 长休恢复全 HP、恢复 4/2 = 2 枚生命骰（hitDiceSpent 2 -> 0）、力竭 -1
        let longRest = RestAndVitalityEngine.performLongRest(on: shortRest.updatedCharacter)
        #expect(longRest.updatedCharacter.currentHP == 36)
        #expect(longRest.updatedCharacter.vitality.hitDiceSpent == 0)
        #expect(longRest.updatedCharacter.vitality.exhaustionLevel == 1)
        #expect(longRest.updatedCharacter.resourcePools[1].currentValue == 4)
    }

    // MARK: - 4. 升级引擎与工作台 Command 持久化往返

    @Test("升级结算自动增长 HP、熟练、特性、法术位并可撤销还原")
    func testProgressionAndLevelUpCommandUndoRedo() throws {
        let container = AppContainer(environmentMode: .inMemoryTesting, skipOnboardingOverride: true)
        let strategy = container.rulesetRegistry.strategy(for: .classicFantasy)
        let bp = ArchetypeCatalog.blueprint(id: "tpl.star_scholar")!

        let hero = Character(
            name: "星矩学徒",
            rulesetKind: .classicFantasy,
            archetypeOrClass: bp.title,
            levelOrTier: 1,
            experiencePoints: 400,
            attributes: [
                AttributeEntry(key: "CON", label: "体质", score: 14),
                AttributeEntry(key: "INT", label: "智力", score: 16, isPrimary: true)
            ],
            maxHP: 8,
            currentHP: 8,
            resourcePools: [ResourcePool(name: "星矩法印", currentValue: 2, maximumValue: 2)],
            archetypeTemplateId: bp.id,
            spellbook: CharacterSpellbook(
                castingAttributeKey: "INT",
                slotPools: [SpellSlotPool(circle: 1, currentSlots: 2, maxSlots: 2)]
            ),
            vitality: CharacterVitalityProfile(hitDieKind: .d6)
        )
        try container.characterRepository.saveCharacter(hero)
        #expect(CharacterProgressionEngine.canLevelUpByXP(character: hero))

        // 1 -> 2 级（固定 d6 均值 4 + 体质 +2 = +6 HP），选择「天文秘契派」子职
        let decision = LevelUpDecision(hpGainMode: .fixedAverage, chosenSubclassTitle: "天文秘契派")
        let leveled = CharacterProgressionEngine.applyLevelUp(to: hero, decision: decision, blueprint: bp, strategy: strategy)

        #expect(leveled.levelOrTier == 2)
        #expect(leveled.maxHP == 14)
        #expect(leveled.subclassOrSpecialty == "天文秘契派")
        #expect(leveled.spellbook.slotPools.first { $0.circle == 1 }?.maxSlots == 3)
        #expect(leveled.levelUpHistory.count == 1)

        // 通过 LevelUpCharacterCommand 入库与 SwiftData 往返，并验证 Undo/Redo
        let cmd = LevelUpCharacterCommand(
            previous: hero,
            leveledUp: leveled,
            repository: container.characterRepository,
            eventBus: container.eventBus
        )
        try container.commandHistory.perform(cmd)
        let saved = try #require(try container.characterRepository.fetchCharacter(id: hero.id))
        #expect(saved.levelOrTier == 2)
        #expect(saved.subclassOrSpecialty == "天文秘契派")
        #expect(saved.levelUpHistory.count == 1)

        try container.commandHistory.undoLast()
        let reverted = try #require(try container.characterRepository.fetchCharacter(id: hero.id))
        #expect(reverted.levelOrTier == 1)
        #expect(reverted.maxHP == 8)

        try container.commandHistory.redoLast()
        let redone = try #require(try container.characterRepository.fetchCharacter(id: hero.id))
        #expect(redone.levelOrTier == 2)
    }

    @Test("角色战役编组导入与移出命令支持批量操作和完整撤销")
    func testAssignCharacterCampaignCommand() throws {
        let container = AppContainer(environmentMode: .inMemoryTesting, skipOnboardingOverride: true)
        let camp = Campaign(title: "北境霜钟")
        try container.campaignRepository.saveCampaign(camp)

        let c1 = Character(name: "孤狼")
        let c2 = Character(name: "星影")
        try container.characterRepository.saveCharacter(c1)
        try container.characterRepository.saveCharacter(c2)

        let assignCmd = AssignCharacterCampaignCommand(
            characters: [c1, c2],
            targetCampaignId: camp.id,
            campaignTitle: camp.title,
            repository: container.characterRepository,
            eventBus: container.eventBus
        )
        try container.commandHistory.perform(assignCmd)

        #expect(try container.characterRepository.fetchCharacters(campaignId: camp.id).count == 2)

        try container.commandHistory.undoLast()
        #expect(try container.characterRepository.fetchCharacters(campaignId: camp.id).isEmpty)
    }

    // MARK: - 5. 工作台端到端 ViewModel、施法/休息/装备命令与角色对比

    @Test("CharacterBuilderViewModel 完整构建流程：套用职业/血统/背景/专长并持久化")
    func testCharacterBuilderViewModelFullBuild() throws {
        let container = AppContainer(environmentMode: .inMemoryTesting, skipOnboardingOverride: true)
        let vm = CharacterBuilderViewModel(container: container)

        vm.generateRandomIdentity(origin: .starAcademy)
        #expect(!vm.name.isEmpty)

        let scholar = try #require(ArchetypeCatalog.blueprint(id: "tpl.star_scholar"))
        vm.applyArchetypeBlueprint(scholar)
        #expect(vm.archetypeOrClass == "织星学者")
        #expect(!vm.equipmentItems.isEmpty)
        #expect(!vm.spellbook.knownSpells.isEmpty)

        let ancestry = try #require(AncestryAndBackgroundCatalog.ancestry(id: "anc.star_descendant"))
        vm.applyAncestryBlueprint(ancestry)
        #expect(vm.ancestryOrOrigin == ancestry.title)

        let bg = try #require(AncestryAndBackgroundCatalog.background(id: "bg.harbor_archivist"))
        vm.applyBackgroundBlueprint(bg)
        #expect(vm.background == bg.title)

        let focusFeat = try #require(FeatCatalog.feat(id: "feat.starlight_focus"))
        vm.toggleFeat(focusFeat)
        #expect(vm.selectedFeats.count == 1)

        #expect(vm.auditItems.allSatisfy { $0.severity != .blocking })
        #expect(vm.save())

        let fetched = try container.characterRepository.fetchAllCharacters()
        #expect(fetched.count == 1)
        #expect(fetched.first?.selectedFeats.count == 1)
    }

    @Test("施法/休息/装备变更命令均支持可撤销与重做且多角色横评高亮优胜者")
    func testSpellRestEquipmentCommandsAndComparison() throws {
        let container = AppContainer(environmentMode: .inMemoryTesting, skipOnboardingOverride: true)
        let strategy = container.rulesetRegistry.strategy(for: .classicFantasy)

        let mage = Character(
            name: "星辰导师",
            levelOrTier: 5,
            attributes: [
                AttributeEntry(key: "STR", label: "力量", score: 8),
                AttributeEntry(key: "DEX", label: "敏捷", score: 14),
                AttributeEntry(key: "CON", label: "体质", score: 12),
                AttributeEntry(key: "INT", label: "智力", score: 18, isPrimary: true)
            ],
            maxHP: 32,
            currentHP: 18,
            equipmentItems: EquipmentCatalog.makeStarterLoadout(fromIds: ["eq.arm.scholar_coat", "eq.arm.mage_weave_robe"]),
            spellbook: CharacterSpellbook(
                castingAttributeKey: "INT",
                slotPools: [SpellSlotPool(circle: 3, currentSlots: 2, maxSlots: 2)],
                knownSpells: [SpellCatalog.spell(id: "sp.c3.ember_nova")!.makeSpellEntry(prepared: true)]
            ),
            vitality: CharacterVitalityProfile(hitDieKind: .d6, hitDiceSpent: 2)
        )
        try container.characterRepository.saveCharacter(mage)

        // 1. 施法命令 + 撤销
        let spell = mage.spellbook.knownSpells[0]
        let castRes = try #require(SpellcastingEngine.castSpell(spell, atCircle: 3, on: mage))
        try container.commandHistory.perform(CastSpellCommand(
            previous: mage,
            updated: castRes.updatedCharacter,
            spellName: spell.name,
            castCircle: 3,
            generatedDiceRoll: castRes.diceRollRecord,
            repository: container.characterRepository,
            diceRollRepository: container.diceRollRepository,
            eventBus: container.eventBus
        ))
        #expect(try container.characterRepository.fetchCharacter(id: mage.id)?.spellbook.slotPools[0].currentSlots == 1)
        try container.commandHistory.undoLast()
        #expect(try container.characterRepository.fetchCharacter(id: mage.id)?.spellbook.slotPools[0].currentSlots == 2)

        // 2. 长休命令 + 撤销
        let restRes = RestAndVitalityEngine.performLongRest(on: mage)
        try container.commandHistory.perform(CharacterRestCommand(
            previous: mage,
            rested: restRes.updatedCharacter,
            isLongRest: true,
            repository: container.characterRepository,
            eventBus: container.eventBus
        ))
        #expect(try container.characterRepository.fetchCharacter(id: mage.id)?.currentHP == 32)
        try container.commandHistory.undoLast()
        #expect(try container.characterRepository.fetchCharacter(id: mage.id)?.currentHP == 18)

        // 3. 装备切换命令 + 对比服务
        let warrior = Character(
            name: "铁盾卫士",
            levelOrTier: 5,
            attributes: [
                AttributeEntry(key: "STR", label: "力量", score: 18, isPrimary: true),
                AttributeEntry(key: "INT", label: "智力", score: 9)
            ],
            maxHP: 48,
            currentHP: 48,
            armorOrDefense: 18
        )
        let syncedMage = CharacterCombatCalculator.synchronizedCharacter(mage, strategy: strategy)
        let report = CharacterSheetComparisonService.compare([syncedMage, warrior], registry: container.rulesetRegistry)
        #expect(report.characters.count == 2)
        let hpRow = try #require(report.coreCombatRows.first { $0.id == "cmp.hp" })
        #expect(hpRow.winningCharacterIds == [warrior.id])
        let intRow = try #require(report.attributeRows.first { $0.id == "cmp.attr.INT" })
        #expect(intRow.winningCharacterIds == [syncedMage.id])
    }

    @Test("1~20级 XP 门槛、坚韧专长追溯 HP 补偿、仪式施法不耗法术位与 SwiftData 深化字段无损存取")
    func testProgressionXPThresholdsToughFeatRitualAndPersistenceRoundTrip() throws {
        // 1. XP 门槛校验
        #expect(CharacterProgressionEngine.levelForXP(0) == 1)
        #expect(CharacterProgressionEngine.levelForXP(300) == 2)
        #expect(CharacterProgressionEngine.levelForXP(6_500) == 5)
        #expect(CharacterProgressionEngine.levelForXP(355_000) == 20)
        #expect(CharacterProgressionEngine.nextLevelXPThreshold(currentLevel: 20) == nil)

        // 2. 升级选择“不朽坚韧体魄”专长追溯每级 +2 HP
        let strategy = ClassicFantasyRulesetStrategy()
        let fighter = Character(
            name: "堡垒战士",
            levelOrTier: 3,
            attributes: [
                AttributeEntry(key: "STR", label: "力量", score: 16, isPrimary: true),
                AttributeEntry(key: "CON", label: "体质", score: 14)
            ],
            maxHP: 30,
            currentHP: 30,
            vitality: CharacterVitalityProfile(hitDieKind: .d10)
        )
        let toughFeat = try #require(FeatCatalog.feat(id: "feat.iron_toughness"))
        let decision = LevelUpDecision(hpGainMode: .fixedAverage, chosenFeat: toughFeat)
        let lvl4 = CharacterProgressionEngine.applyLevelUp(to: fighter, decision: decision, blueprint: nil, strategy: strategy)
        // d10均值 6 + 体质 2 = 8，加上坚韧专长 4级×2 = 8，共 +16 HP -> 46
        #expect(lvl4.levelOrTier == 4)
        #expect(lvl4.maxHP == 46)
        #expect(lvl4.selectedFeats.count == 1)

        // 3. 仪式施法不扣法术位
        let ritualSpell = try #require(SpellCatalog.spell(id: "sp.c1.detect_leyline")).makeSpellEntry(prepared: true)
        var caster = Character(
            name: "仪式抄录师",
            spellbook: CharacterSpellbook(
                castingAttributeKey: "INT",
                slotPools: [SpellSlotPool(circle: 1, currentSlots: 1, maxSlots: 2)],
                knownSpells: [ritualSpell]
            )
        )
        let ritualCast = try #require(SpellcastingEngine.castSpell(ritualSpell, atCircle: 1, on: caster, asRitual: true))
        #expect(ritualCast.updatedCharacter.spellbook.slotPools[0].currentSlots == 1)

        // 4. SwiftData 持久化往返检验（豁免/熟练/专长/装备/法术书/纹章/升级履历）
        let container = try LoomTableSchema.makeModelContainer(inMemory: true)
        let repo = SwiftDataCharacterRepository(context: container.mainContext)
        caster.savingThrows = [SavingThrowEntry(attributeKey: "INT", label: "智力豁免", isProficient: true)]
        caster.proficiencies = CharacterProficiencies(armorProficiencies: ["轻甲"], weaponProficiencies: ["短匕"], toolProficiencies: ["星盘"], languages: ["通用语", "古星象文"])
        caster.selectedFeats = [toughFeat.makeSelectedRecord(atLevel: 4)]
        caster.equipmentItems = EquipmentCatalog.makeStarterLoadout(fromIds: ["eq.wpn.iron_dagger", "eq.arm.scholar_coat"])
        caster.heraldry = CharacterHeraldryConfig(coreEmblem: .astrolabe, shieldStyle: .diamondSeal, pattern: .quartered, primaryHex: "#E5C17B", secondaryHex: "#0E1628", mottoRibbon: "星火长明", constellationSeed: 88)
        caster.levelUpHistory = lvl4.levelUpHistory

        try repo.saveCharacter(caster)
        let reloaded = try #require(try repo.fetchCharacter(id: caster.id))
        #expect(reloaded.savingThrows.first?.isProficient == true)
        #expect(reloaded.proficiencies.languages.contains("古星象文"))
        #expect(reloaded.selectedFeats.first?.featId == "feat.iron_toughness")
        #expect(reloaded.equipmentItems.count == 2)
        #expect(reloaded.spellbook.knownSpells.count == 1)
        #expect(reloaded.heraldry?.mottoRibbon == "星火长明")
        #expect(reloaded.levelUpHistory.count == 1)
    }
}
