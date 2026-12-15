//
//  ContentCatalogIntegrityTests.swift
//  LoomTableTests
//
//  【职责说明】：全量校验 100% 原创内容库（14 职业蓝图、30 专长、97 装备、80 法术、6 大文化名称库）的字段完整性、ID 唯一性与交叉引用闭环。
//  【设计模式】：数据契约完整性测试套件。
//  【设计原则】：遵循单一职责原则 (SRP)。
//

import Foundation
import Testing
@testable import LoomTable

@Suite("原创内容库全量完整性校验")
struct ContentCatalogIntegrityTests {

    @Test("职业蓝图库覆盖 ≥12 套原创职业且 1~20 级全表与外键无断链")
    func testArchetypeCatalogCompleteness() {
        let all = ArchetypeCatalog.allBlueprints
        #expect(all.count >= 16)

        let uniqueIds = Set(all.map(\.id))
        #expect(uniqueIds.count == all.count)

        for bp in all {
            #expect(!bp.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            #expect(!bp.englishSubtitle.isEmpty)
            #expect(!bp.tagline.isEmpty)
            #expect(bp.baseHPAtLevel1 >= 1)
            #expect(bp.baseDefenseAtLevel1 >= 10)
            #expect(bp.baseSpeed > 0)
            #expect(!bp.primaryAttributeKeys.isEmpty)
            #expect(!bp.savingThrowKeys.isEmpty)
            #expect(!bp.classResource.name.isEmpty)
            #expect(!bp.starterEquipmentIds.isEmpty)
            #expect(bp.subclasses.count >= 3)

            // 1~20 级成长序列必须连续且无缺失
            #expect(bp.progressionTable.count == 20)
            for lvl in 1...20 {
                let row = bp.progressionRow(forLevel: lvl)
                #expect(row != nil)
                #expect(row?.level == lvl)
                #expect(row?.proficiencyBonus == 2 + (lvl - 1) / 4)
            }

            // 起始装备 ID 100% 命中 EquipmentCatalog
            for eqId in bp.starterEquipmentIds {
                #expect(EquipmentCatalog.item(id: eqId) != nil, "职业 \(bp.id) 的起始装备 \(eqId) 未在目录中找到")
            }

            // 起始法术 ID 100% 命中 SpellCatalog
            for spId in bp.starterSpellIds {
                #expect(SpellCatalog.spell(id: spId) != nil, "职业 \(bp.id) 的起始法术 \(spId) 未在目录中找到")
            }
        }
    }

    @Test("装备目录覆盖全槽位、重量非负且武器/护甲数值合法")
    func testEquipmentCatalogIntegrity() {
        let items = EquipmentCatalog.allItems
        #expect(items.count >= 135)

        let uniqueIds = Set(items.map(\.id))
        #expect(uniqueIds.count == items.count)

        let coveredSlots = Set(items.map(\.slotKind))
        #expect(coveredSlots == Set(EquipmentSlotKind.allCases))

        for item in items {
            #expect(!item.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            #expect(item.unitWeight >= 0)
            #expect(!item.valueText.isEmpty)
            #expect(!item.description.isEmpty)

            if item.slotKind == .weapon {
                #expect(item.damageDice != nil)
                #expect(item.damageType != nil)
            }
            if item.slotKind == .armor {
                #expect(item.baseArmorClass != nil)
                #expect((item.baseArmorClass ?? 0) >= 10)
            }
            if item.slotKind == .shield {
                #expect(item.shieldArmorBonus >= 1)
            }
        }
    }

    @Test("法术目录覆盖 0~9 全环阶与八大学派，字段饱满且无重名 ID")
    func testSpellCatalogIntegrity() {
        let spells = SpellCatalog.allSpells
        #expect(spells.count >= 120)

        let uniqueIds = Set(spells.map(\.id))
        #expect(uniqueIds.count == spells.count)

        let circles = Set(spells.map(\.circle))
        #expect(circles == Set(0...9))

        let schools = Set(spells.map(\.school))
        #expect(schools == Set(SpellSchool.allCases))

        for sp in spells {
            #expect(!sp.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            #expect(!sp.castingTime.isEmpty)
            #expect(!sp.rangeText.isEmpty)
            #expect(!sp.summary.isEmpty)
            #expect(!sp.effectTag.isEmpty)
            #expect(!sp.archetypeIds.isEmpty)
        }
    }

    @Test("专长目录包含 ≥28 项且各具完整分类与先决/摘要字段")
    func testFeatCatalogIntegrity() {
        let feats = FeatCatalog.allFeats
        #expect(feats.count >= 28)

        let uniqueIds = Set(feats.map(\.id))
        #expect(uniqueIds.count == feats.count)

        let categories = Set(feats.map(\.category))
        #expect(categories == Set(FeatCategory.allCases))

        for feat in feats {
            #expect(!feat.title.isEmpty)
            #expect(!feat.tagline.isEmpty)
            #expect(!feat.summary.isEmpty)
        }
    }

    @Test("六大文化圈原创名称库充实且确定性 RNG 产出稳定结果")
    func testNameGeneratorCatalogAndDeterminism() {
        for origin in CulturalNameOrigin.allCases {
            let lexicon = OriginalNameGenerator.lexicons[origin]
            #expect(lexicon != nil)
            #expect((lexicon?.givenNames.count ?? 0) >= 10)
            #expect((lexicon?.familyNames.count ?? 0) >= 8)
            #expect((lexicon?.epithets.count ?? 0) >= 5)
            #expect((lexicon?.mottos.count ?? 0) >= 3)
        }

        struct SeededRNG: RandomNumberGenerator {
            var state: UInt64 = 0x9E37_79B9_7F4A_7C15
            mutating func next() -> UInt64 {
                state = state &* 6364136223846793005 &+ 1442695040888963407
                return state
            }
        }

        var rng1 = SeededRNG()
        var rng2 = SeededRNG()
        let p1 = OriginalNameGenerator.generateIdentity(origin: .starAcademy, using: &rng1)
        let p2 = OriginalNameGenerator.generateIdentity(origin: .starAcademy, using: &rng2)

        #expect(p1 == p2)
        #expect(p1.fullName.contains("·"))
        #expect(!p1.epithet.isEmpty)
    }

    @Test("原创血统(12)与社会背景(14)目录字段完整且无重名 ID")
    func testAncestryAndBackgroundCatalogIntegrity() {
        let ancestries = AncestryAndBackgroundCatalog.allAncestries
        let backgrounds = AncestryAndBackgroundCatalog.allBackgrounds

        #expect(ancestries.count >= 12)
        #expect(backgrounds.count >= 14)
        #expect(Set(ancestries.map(\.id)).count == ancestries.count)
        #expect(Set(backgrounds.map(\.id)).count == backgrounds.count)

        for anc in ancestries {
            #expect(!anc.title.isEmpty)
            #expect(anc.baseSpeed >= 20)
            #expect(!anc.traits.isEmpty)
            #expect(!anc.grantedLanguages.isEmpty)
        }

        for bg in backgrounds {
            #expect(!bg.title.isEmpty)
            #expect(!bg.grantedSkills.isEmpty)
            #expect(!bg.featureTrait.title.isEmpty)
            #expect(!bg.samplePersonality.isEmpty)
            #expect(!bg.sampleIdeal.isEmpty)
            #expect(!bg.sampleBond.isEmpty)
            #expect(!bg.sampleFlaw.isEmpty)
        }
    }
}
