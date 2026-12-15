//
//  ArchetypeCatalogPartC.swift
//  LoomTable
//
//  【职责说明】：补充第 15、16 套完整 1~20 级原创职业蓝图（潮林德鲁伊、星血术士），使职业成长库达到 16 套完整原创职阶。
//  【设计模式】：原型目录模式 (Prototype Catalog)。
//  【设计原则】：遵循单一职责原则 (SRP)、开闭原则 (OCP) 与版权原创红线。
//

import Foundation

/// 【职责说明】：第 15~16 套原创自然与血脉施法职业蓝图。
/// 【设计模式】：静态目录。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum ArchetypeCatalogPartC {

    public static let blueprints: [ArchetypeClassBlueprint] = [
        // 15. 潮林德鲁伊
        ArchetypeClassBlueprint(
            id: "tpl.tide_druid",
            title: "潮林德鲁伊",
            englishSubtitle: "Tide-Grove Druid",
            tagline: "唤起海潮风暴与自然藤蔓、能够化形兽态与灵体的感知全施法守护者",
            preferredRuleset: .classicFantasy,
            ancestrySuggestion: "林渊苔息族",
            hitDie: .d8,
            baseHPAtLevel1: 10,
            baseDefenseAtLevel1: 15,
            defaultInitiativeBonus: 1,
            baseSpeed: 30,
            sigil: .crescentMoon,
            accentHex: "#3D8B74",
            shieldStyle: .laurelCrest,
            primaryAttributeKeys: ["WIS", "CON"],
            savingThrowKeys: ["INT", "WIS"],
            armorProficiencies: ["轻甲（非金属）", "中甲（非金属）", "盾牌（非金属）"],
            weaponProficiencies: ["古柏橡木长棍", "弯刀", "短矛", "投石索"],
            toolProficiencies: ["采药师干燥皮囊"],
            languages: ["通用语", "潮林德鲁伊密语"],
            recommendedSkillNames: ["自然 / 地理", "察觉 / 警觉", "医药 / 包扎", "生存 / 追踪"],
            skillChoiceQuota: 2,
            classResource: ClassResourceDefinition(
                name: "潮汐化身",
                recoveryCadence: "短休恢复全额",
                summary: "消耗一次化身次数化形海兽/林兽，或召唤护航潮汐灵体。"
            ),
            spellcastingKind: .full,
            castingAttributeKey: "WIS",
            starterEquipmentIds: [
                "eq.wpn.oak_totem_club",
                "eq.arm.reef_coral_scale",
                "eq.shd.coral_carapace_shield",
                "eq.foc.tide_totem_staff",
                "eq.tool.herbal_pouch"
            ],
            starterEquipmentSummary: "古柏橡木长棍、活珊瑚轻鳞甲、深海巨龟甲盾、潮林德鲁伊法杖、采药师皮囊。",
            starterSpellIds: [
                "sp.c0.thorn_whip_vine",
                "sp.c0.tide_shaping",
                "sp.c0.star_ember_flame",
                "sp.c1.entangling_kelp",
                "sp.c1.tidal_burst_wave",
                "sp.c1.sanctum_cure",
                "sp.c2.moonbeam_pillar"
            ],
            subclassUnlockLevel: 2,
            subclasses: [
                SubclassOption(
                    id: "sub.tide_druid.circle_moon",
                    title: "盈月变身环",
                    tagline: "附赠动作快速变身强力巨兽与元素体肉搏的战形大师",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 2, feature: TraitEntry(title: "战形速变", sourceTag: "盈月变身环", detail: "可用附赠动作化身更高挑战等级野兽，并用自身法术位在兽形下直接自愈。")),
                        SubclassFeatureMilestone(unlockLevel: 6, feature: TraitEntry(title: "原初利爪", sourceTag: "盈月变身环", detail: "变身形态的爪牙攻击视为魔法武器。")),
                        SubclassFeatureMilestone(unlockLevel: 10, feature: TraitEntry(title: "元素化身", sourceTag: "盈月变身环", detail: "消耗两次化身次数直接变为水、火、风、土四象元素。")),
                        SubclassFeatureMilestone(unlockLevel: 14, feature: TraitEntry(title: "千形自如", sourceTag: "盈月变身环", detail: "可随时不耗资源自在变幻外貌与水栖特性。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.tide_druid.circle_tidal_land",
                    title: "海域洋流环",
                    tagline: "额外掌握常驻海潮法术并在短休时恢复法术位的施法环派",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 2, feature: TraitEntry(title: "自然冥想回充", sourceTag: "海域洋流环", detail: "每日一次短休时恢复总计不超过半数等级的法术位。")),
                        SubclassFeatureMilestone(unlockLevel: 6, feature: TraitEntry(title: "踏浪无阻", sourceTag: "海域洋流环", detail: "免疫非魔法困难地形与植物魅惑毒素。")),
                        SubclassFeatureMilestone(unlockLevel: 10, feature: TraitEntry(title: "潮林庇佑", sourceTag: "海域洋流环", detail: "永久免疫毒素、疾病与妖精魅惑。")),
                        SubclassFeatureMilestone(unlockLevel: 14, feature: TraitEntry(title: "万灵敬畏", sourceTag: "海域洋流环", detail: "常规野兽与植物必须通过感知豁免才能攻击你。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.tide_druid.circle_stars",
                    title: "星海潮汐环",
                    tagline: "将潮汐化身凝结为圣杯/弓手/龙星座形态的璀璨辅助流派",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 2, feature: TraitEntry(title: "星图星座形态", sourceTag: "星海潮汐环", detail: "变身为弓手（附赠光耀射）、圣杯（治疗翻倍）或星龙（专注豁免保底 10）。")),
                        SubclassFeatureMilestone(unlockLevel: 6, feature: TraitEntry(title: "吉凶兆象", sourceTag: "星海潮汐环", detail: "每日长休骰定吉凶，反应为同伴或敌人增减 1d6 检定值。")),
                        SubclassFeatureMilestone(unlockLevel: 10, feature: TraitEntry(title: "双星共舞", sourceTag: "星海潮汐环", detail: "星座形态数值全面提升并获得 20 尺悬浮飞行。")),
                        SubclassFeatureMilestone(unlockLevel: 14, feature: TraitEntry(title: "星辉实体", sourceTag: "星海潮汐环", detail: "星座形态持续期间对非魔法物理伤害拥有全面抗性。"))
                    ]
                )
            ],
            progressionTable: ArchetypeProgressionHelper.buildTable(
                spellcasting: .full,
                subclassUnlockLevel: 2,
                resourceProgression: { $0 == 1 ? 0 : ($0 == 20 ? 99 : 2) },
                levelFeatures: [
                    1: [TraitEntry(title: "潮林密语与自然神术", sourceTag: "职业核心", detail: "掌握德鲁伊保密符号语，每日从全自然法术列表中准备感知+等级道法术。")],
                    2: [TraitEntry(title: "潮汐化身 · 野性变身", sourceTag: "职业核心", detail: "化身见过的水陆飞禽或林间猛兽获得独立兽形 HP，每短休恢复 2 次。")],
                    18: [
                        TraitEntry(title: "永驻长生", sourceTag: "自然奇观", detail: "每过十年岁月你的肉体仅衰老一年。"),
                        TraitEntry(title: "兽形施法", sourceTag: "大师技艺", detail: "变身为野兽或元素期间可直接施展无需昂贵耗材的法术。")
                    ],
                    20: [TraitEntry(title: "大德鲁伊", sourceTag: "终极蜕变", detail: "潮汐化身使用次数无限，且施法时不再需要常规言语与姿势成分。")]
                ]
            )
        ),

        // 16. 星血术士
        ArchetypeClassBlueprint(
            id: "tpl.star_sorcerer",
            title: "星血术士",
            englishSubtitle: "Star-Blood Sorcerer",
            tagline: "体内流淌天界星陨或风暴龙脉血统、通过超魔塑形改写法术形态的魅力施法者",
            preferredRuleset: .classicFantasy,
            ancestrySuggestion: "星裔学脉",
            hitDie: .d6,
            baseHPAtLevel1: 8,
            baseDefenseAtLevel1: 13,
            defaultInitiativeBonus: 2,
            baseSpeed: 30,
            sigil: .starClock,
            accentHex: "#DF7435",
            shieldStyle: .diamondSeal,
            primaryAttributeKeys: ["CHA", "CON"],
            savingThrowKeys: ["CON", "CHA"],
            armorProficiencies: ["无甲常服"],
            weaponProficiencies: ["渡鸦短匕", "黄铜观测短杖", "轻型弩"],
            toolProficiencies: [],
            languages: ["通用语", "原初天语"],
            recommendedSkillNames: ["奥秘 / 星象", "说服 / 交涉", "欺瞒 / 套话", "威吓 / 震慑"],
            skillChoiceQuota: 2,
            classResource: ClassResourceDefinition(
                name: "星脉涌动",
                recoveryCadence: "长休恢复全额（20级短休回4）",
                summary: "将星脉点数转化为额外法术位，或触发双生施法、瞬发施法、精妙隐匿等超魔变招。"
            ),
            spellcastingKind: .full,
            castingAttributeKey: "CHA",
            starterEquipmentIds: [
                "eq.wpn.iron_dagger",
                "eq.wpn.brass_quarterstaff",
                "eq.foc.sorcerer_prism_core",
                "eq.gear.explorer_pack"
            ],
            starterEquipmentSummary: "渡鸦短匕、黄铜观测短杖、星脉棱晶核心、远征背囊组。",
            starterSpellIds: [
                "sp.c0.star_ember_flame",
                "sp.c0.mind_needle",
                "sp.c0.tide_shaping",
                "sp.c1.prism_orb",
                "sp.c1.silvery_star_flare",
                "sp.c1.absorptive_ward",
                "sp.c2.mind_whip_crack"
            ],
            subclassUnlockLevel: 1,
            subclasses: [
                SubclassOption(
                    id: "sub.star_sorcerer.clock_soul",
                    title: "星钟秩序血脉",
                    tagline: "强行抹平优劣势波动并额外习得防护/变化常驻法术的严谨血脉",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 1, feature: TraitEntry(title: "均衡天平", sourceTag: "星钟秩序血脉", detail: "reaction 消除 60 尺内任意生物面临的优势或劣势，并附带额外秩序法术表。")),
                        SubclassFeatureMilestone(unlockLevel: 6, feature: TraitEntry(title: "秩序护垒", sourceTag: "星钟秩序血脉", detail: "耗费星脉为自己或友军罩上最高 5d8 点的自动减伤护壁。")),
                        SubclassFeatureMilestone(unlockLevel: 14, feature: TraitEntry(title: "拨正齿轮", sourceTag: "星钟秩序血脉", detail: "开启 1 分钟内投骰结果低于 10 的检定全部视为 10。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.star_sorcerer.storm_dragon",
                    title: "风暴海龙血脉",
                    tagline: "天生拥有 13+敏捷 龙鳞护甲与元素抗性的高生存炮台",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 1, feature: TraitEntry(title: "龙鳞星甲", sourceTag: "风暴海龙血脉", detail: "每级额外 +1 HP，无甲时 AC 天然为 13 + 敏捷调整值。")),
                        SubclassFeatureMilestone(unlockLevel: 6, feature: TraitEntry(title: "元素血统亲和", sourceTag: "风暴海龙血脉", detail: "对应元素法术伤害额外加上魅力调整值。")),
                        SubclassFeatureMilestone(unlockLevel: 14, feature: TraitEntry(title: "星龙之翼", sourceTag: "风暴海龙血脉", detail: "附赠动作生出一对双翼获得等于步行速度的永久飞行。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.star_sorcerer.aberrant_mind",
                    title: "渊海灵能血脉",
                    tagline: "无需言语姿势就能以超低损耗释放心灵法术的心灵术士",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 1, feature: TraitEntry(title: "无声传心", sourceTag: "渊海灵能血脉", detail: "30 尺内直接以脑波建立隐秘心灵连线通话。")),
                        SubclassFeatureMilestone(unlockLevel: 6, feature: TraitEntry(title: "灵能隐咏", sourceTag: "渊海灵能血脉", detail: "消耗等同环阶的星脉点数施放血脉法术，彻底无需任何成分与察觉。")),
                        SubclassFeatureMilestone(unlockLevel: 14, feature: TraitEntry(title: "深渊显形", sourceTag: "渊海灵能血脉", detail: "获得 60 尺真视穿透隐形与飞行能力。"))
                    ]
                )
            ],
            progressionTable: ArchetypeProgressionHelper.buildTable(
                spellcasting: .full,
                subclassUnlockLevel: 1,
                resourceProgression: { $0 == 1 ? 0 : $0 },
                levelFeatures: [
                    1: [TraitEntry(title: "天生星脉觉醒", sourceTag: "职业核心", detail: "以魅力直觉驱动奥术，1 级立即确立血脉源流。")],
                    2: [TraitEntry(title: "魔力源泉", sourceTag: "职业核心", detail: "解锁容量等于角色等级的星脉涌动池，可在法术位与术士点数间互换。")],
                    3: [TraitEntry(title: "超魔塑形（2项）", sourceTag: "术士核心", detail: "学习「瞬发施法」「孪生施法」「隐秘施法」「增远施法」等改写咒文规则之法。")],
                    10: [TraitEntry(title: "高阶超魔拓印", sourceTag: "术士核心", detail: "掌握第三项超魔技巧，战术自由度大幅跃升。")],
                    20: [TraitEntry(title: "星脉永续回流", sourceTag: "终极蜕变", detail: "每次完成短休即可自动恢复 4 点星脉涌动点数。")]
                ]
            )
        )
    ]
}
