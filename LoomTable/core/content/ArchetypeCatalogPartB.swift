//
//  ArchetypeCatalogPartB.swift
//  LoomTable
//
//  【职责说明】：定义后 7 套完整原创职业蓝图（晨曦司祭、磐石武僧、渊誓契约师、炼金药剂师、秘档密探、风帆游吟使、司钟机械师），并聚合全量 14 套职业 `ArchetypeCatalog`。
//  【设计模式】：原型目录模式 (Prototype Catalog) + 外观聚合。
//  【设计原则】：遵循单一职责原则 (SRP)、开闭原则 (OCP) 与版权原创红线。
//

import Foundation

/// 【职责说明】：后 7 套原创职业蓝图集合（涵盖神术、气劲、短休契约、炼金、d100 调查与五象轻叙事）。
/// 【设计模式】：静态目录。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum ArchetypeCatalogPartB {

    public static let blueprints: [ArchetypeClassBlueprint] = [
        // 8. 晨曦司祭
        ArchetypeClassBlueprint(
            id: "tpl.dawn_cleric",
            title: "晨曦司祭",
            englishSubtitle: "Dawn Cleric",
            tagline: "执掌晨钟圣辉与潮汐疗愈祈祷、可穿甲入阵的神术全施法支柱",
            preferredRuleset: .classicFantasy,
            ancestrySuggestion: "星港礼拜堂修士",
            hitDie: .d8,
            baseHPAtLevel1: 10,
            baseDefenseAtLevel1: 16,
            defaultInitiativeBonus: 1,
            baseSpeed: 30,
            sigil: .lighthouse,
            accentHex: "#E5C17B",
            shieldStyle: .heater,
            primaryAttributeKeys: ["WIS", "CON"],
            savingThrowKeys: ["WIS", "CHA"],
            armorProficiencies: ["轻甲", "中甲", "盾牌"],
            weaponProficiencies: ["简易兵器", "晨钟圣锤"],
            toolProficiencies: ["战地止血急救包"],
            languages: ["通用语", "圣钟古典语"],
            recommendedSkillNames: ["医药 / 包扎", "宗教 / 典仪", "洞察 / 察言", "说服 / 交涉"],
            skillChoiceQuota: 2,
            classResource: ClassResourceDefinition(
                name: "导引圣光",
                recoveryCadence: "短休恢复全额",
                summary: "驱动驱散亡灵、群体明光爆发或紧急满额神术治疗。"
            ),
            spellcastingKind: .full,
            castingAttributeKey: "WIS",
            starterEquipmentIds: [
                "eq.wpn.silver_mace",
                "eq.arm.scale_brigandine",
                "eq.shd.buckler_brass",
                "eq.foc.dawn_bell_emblem",
                "eq.tool.first_aid_satchel"
            ],
            starterEquipmentSummary: "晨钟圣锤、铜鳞海防甲、黄铜轻圆盾、晨曦小铜铃圣徽、战地止血急救包。",
            starterSpellIds: [
                "sp.c0.dawn_chime",
                "sp.c0.ward_guidance",
                "sp.c0.constellation_lamp",
                "sp.c1.sanctum_cure",
                "sp.c1.tide_healing_dew",
                "sp.c1.guiding_constellation",
                "sp.c1.blessing_banner"
            ],
            subclassUnlockLevel: 1,
            subclasses: [
                SubclassOption(
                    id: "sub.dawn_cleric.beacon_light",
                    title: "灯塔明辉域",
                    tagline: "驱散幽暗、使用烈日耀斑焚尽邪祟的光耀牧师",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 1, feature: TraitEntry(title: "耀光斥敌", sourceTag: "灯塔明辉域", detail: "被敌攻击时以反应放出闪光，迫使对方攻击陷入劣势。")),
                        SubclassFeatureMilestone(unlockLevel: 2, feature: TraitEntry(title: "破晓钟波", sourceTag: "灯塔明辉域", detail: "导引圣光驱散 30 尺魔法黑暗并造成 2d10+等级 光耀伤害。")),
                        SubclassFeatureMilestone(unlockLevel: 8, feature: TraitEntry(title: "神圣增幅", sourceTag: "灯塔明辉域", detail: "所有司祭戏法伤害额外加上感知调整值。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.dawn_cleric.tidal_healing",
                    title: "潮汐疗愈域",
                    tagline: "身披重甲、每次治疗附加额外环阶回复的顶配奶妈",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 1, feature: TraitEntry(title: "丰盈潮汐", sourceTag: "潮汐疗愈域", detail: "额外获得重甲熟练，且施放的每道治疗法术额外回复 2+环阶 HP。")),
                        SubclassFeatureMilestone(unlockLevel: 2, feature: TraitEntry(title: "护生涌流", sourceTag: "潮汐疗愈域", detail: "导引圣光在 30 尺内分配 等级×5 点治疗量至多拉回半血线。")),
                        SubclassFeatureMilestone(unlockLevel: 17, feature: TraitEntry(title: "至高慈悲", sourceTag: "潮汐疗愈域", detail: "所有治疗法术骰无需投掷，直接取最高值。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.dawn_cleric.order_clock",
                    title: "星钟秩序域",
                    tagline: "号令队友趁施法间隙顺势反击的纪律司祭",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 1, feature: TraitEntry(title: "号令共鸣", sourceTag: "星钟秩序域", detail: "对友军施放增益法术时，对方可用反应立即向敌人发动一次武器攻击。")),
                        SubclassFeatureMilestone(unlockLevel: 2, feature: TraitEntry(title: "威权敕令", sourceTag: "星钟秩序域", detail: "导引圣光令 30 尺内敌人魅惑或缴械。")),
                        SubclassFeatureMilestone(unlockLevel: 6, feature: TraitEntry(title: "律法速咏", sourceTag: "星钟秩序域", detail: "惑控法术改为附赠动作施放。"))
                    ]
                )
            ],
            progressionTable: ArchetypeProgressionHelper.buildTable(
                spellcasting: .full,
                subclassUnlockLevel: 1,
                resourceProgression: { $0 >= 18 ? 3 : ($0 >= 6 ? 2 : 1) },
                levelFeatures: [
                    1: [TraitEntry(title: "神术祝圣与领域择定", sourceTag: "职业核心", detail: "使用感知施展全部准备法术，并立即确立信仰领域。")],
                    2: [TraitEntry(title: "导引圣光 · 驱散异祟", sourceTag: "职业核心", detail: "举起圣徽驱散 30 尺内的亡灵或幽影，或释放领域特技。")],
                    5: [TraitEntry(title: "圣光粉碎", sourceTag: "神术进阶", detail: "低阶亡灵或深渊造物在驱散豁免失败时直接灰飞烟灭。")],
                    10: [TraitEntry(title: "星穹祈求", sourceTag: "神迹时刻", detail: "危机关头可向星钟本源请求直接神迹干预。")],
                    20: [TraitEntry(title: "绝对神迹", sourceTag: "终极蜕变", detail: "星穹祈求自动成功，无需投骰判定，每 7 天可用一次。")]
                ]
            )
        ),

        // 9. 磐石武僧
        ArchetypeClassBlueprint(
            id: "tpl.monolith_monk",
            title: "磐石武僧",
            englishSubtitle: "Monolith Monk",
            tagline: "不著片甲而移动如风、凭借内息真气连环打击并拨挡箭矢的格斗宗师",
            preferredRuleset: .classicFantasy,
            ancestrySuggestion: "潮音修院门徒",
            hitDie: .d8,
            baseHPAtLevel1: 10,
            baseDefenseAtLevel1: 16,
            defaultInitiativeBonus: 3,
            baseSpeed: 30,
            sigil: .hourglass,
            accentHex: "#3D8B74",
            shieldStyle: .diamondSeal,
            primaryAttributeKeys: ["DEX", "WIS"],
            savingThrowKeys: ["STR", "DEX"],
            armorProficiencies: ["无甲专修"],
            weaponProficiencies: ["简易兵器", "短剑", "玄铁禅杖"],
            toolProficiencies: ["磐石铜铃念珠"],
            languages: ["通用语", "古禅修密语"],
            recommendedSkillNames: ["体操 / 平衡", "潜行 / 灵巧", "宗教 / 静修", "洞察 / 察言"],
            skillChoiceQuota: 2,
            classResource: ClassResourceDefinition(
                name: "内息真气",
                recoveryCadence: "短休恢复全额",
                summary: "消耗 1 点真气可施展疾风连击、如影步撤离、铁衣固守或震慑掌。"
            ),
            spellcastingKind: .none,
            castingAttributeKey: nil,
            starterEquipmentIds: [
                "eq.wpn.monk_iron_staff",
                "eq.wpn.throwing_stars_set",
                "eq.foc.monolith_prayer_beads",
                "eq.gear.explorer_pack"
            ],
            starterEquipmentSummary: "玄铁禅杖、星芒飞镖（6枚）、磐石铜铃念珠、远征背囊。",
            starterSpellIds: [],
            subclassUnlockLevel: 3,
            subclasses: [
                SubclassOption(
                    id: "sub.monolith_monk.tidal_fist",
                    title: "潮汐拳宗",
                    tagline: "连环击中带有推离、绊倒与封锁反应之掌法的纯正体术宗",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "叠浪掌法", sourceTag: "潮汐拳宗", detail: "疾风连击命中后可迫使敌人倒地、推飞 15 尺或无法反应。")),
                        SubclassFeatureMilestone(unlockLevel: 6, feature: TraitEntry(title: "回春定息", sourceTag: "潮汐拳宗", detail: "以动作消耗内息回复 3 倍等级生命值（每日 1 次）。")),
                        SubclassFeatureMilestone(unlockLevel: 11, feature: TraitEntry(title: "宁静气场", sourceTag: "潮汐拳宗", detail: "长休后自带一重庇护结界防止无端偷袭。")),
                        SubclassFeatureMilestone(unlockLevel: 17, feature: TraitEntry(title: "颤栗震心掌", sourceTag: "潮汐拳宗", detail: "在目标体内埋下延迟气劲，引爆造成 10d10 毁灭暗震。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.monolith_monk.zen_shadow",
                    title: "断浪禅影宗",
                    tagline: "精通暗影步瞬移与借雾隐身的潜行武者",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "影禅法门", sourceTag: "断浪禅影宗", detail: "消耗 2 点真气施放无迹暗行、微光迷障或沉默术。")),
                        SubclassFeatureMilestone(unlockLevel: 6, feature: TraitEntry(title: "暗影瞬步", sourceTag: "断浪禅影宗", detail: "阴影间可用附赠动作直接闪烁至 60 尺外另一处阴影。")),
                        SubclassFeatureMilestone(unlockLevel: 11, feature: TraitEntry(title: "融影隐形", sourceTag: "断浪禅影宗", detail: "在暗光环境中可用动作完全隐形。")),
                        SubclassFeatureMilestone(unlockLevel: 17, feature: TraitEntry(title: "隙间借机", sourceTag: "断浪禅影宗", detail: "5 尺内敌人遭受同伴攻击时，用反应偷袭其背心。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.monolith_monk.bronze_bell",
                    title: "铜铃共鸣宗",
                    tagline: "以音律震波远距击退并将真气外放为盾的音波大师",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "共鸣星拳", sourceTag: "铜铃共鸣宗", detail: "真气外放使徒手射程延伸至 10 尺且伤害转为力场。")),
                        SubclassFeatureMilestone(unlockLevel: 6, feature: TraitEntry(title: "铃音震散", sourceTag: "铜铃共鸣宗", detail: "消耗 2 点真气驱散自身魅惑或恐慌并震伤周围 10 尺敌人。")),
                        SubclassFeatureMilestone(unlockLevel: 11, feature: TraitEntry(title: "金钟护心", sourceTag: "铜铃共鸣宗", detail: "耗真气立即吸收 2d10 伤害并触发反弹雷鸣。")),
                        SubclassFeatureMilestone(unlockLevel: 17, feature: TraitEntry(title: "九重震钟界", sourceTag: "铜铃共鸣宗", detail: "开启共鸣力场期间每回合免费出拳一次并提速 20 尺。"))
                    ]
                )
            ],
            progressionTable: ArchetypeProgressionHelper.buildTable(
                spellcasting: .none,
                subclassUnlockLevel: 3,
                resourceProgression: { $0 == 1 ? 0 : $0 },
                levelFeatures: [
                    1: [
                        TraitEntry(title: "无甲气防", sourceTag: "职业核心", detail: "不穿甲不持盾时 AC = 10 + 敏捷调整值 + 感知调整值。"),
                        TraitEntry(title: "武道宗徒", sourceTag: "职业核心", detail: "徒手打击与禅杖使用敏捷计算命中与伤害，骰阶随等级由 d4 升至 d10，附赠动作可免费追击一拳。")
                    ],
                    2: [TraitEntry(title: "气劲唤醒与极速步", sourceTag: "职业核心", detail: "真气池上限等于角色等级，移动速度 +10 尺（18 级升至 +30 尺）。")],
                    3: [TraitEntry(title: "空手接白刃", sourceTag: "防御绝技", detail: "反应减少所受远程攻击伤害 1d10+敏捷+等级，归零即可顺手掷回。")],
                    4: [TraitEntry(title: "轻身缓降", sourceTag: "机动秘技", detail: "反应减少坠落伤害 5×等级。")],
                    5: [
                        TraitEntry(title: "二连拳脚与震慑击", sourceTag: "武艺进阶", detail: "攻击两次；耗 1 点真气迫使命中目标体质豁免否则震慑一轮。")
                    ],
                    7: [TraitEntry(title: "静心自净", sourceTag: "意志防线", detail: "动作清除魅惑/恐慌，并拥有敏捷豁免零伤闪避。")],
                    14: [TraitEntry(title: "金刚不坏", sourceTag: "大师技艺", detail: "获得全六项属性及死亡豁免的熟练加值，耗 1 点真气即可重投失败豁免。")],
                    20: [TraitEntry(title: "归元宗师", sourceTag: "终极蜕变", detail: "投掷先攻时若内息真气为空，直接回满 4 点真气。")]
                ]
            )
        ),

        // 10. 渊誓契约师
        ArchetypeClassBlueprint(
            id: "tpl.abyss_pactmaker",
            title: "渊誓契约师",
            englishSubtitle: "Abyss Pactmaker",
            tagline: "以古灯深渊或沉星存在缔结神秘契约、凭短休契约法术位高频爆发的术者",
            preferredRuleset: .classicFantasy,
            ancestrySuggestion: "潮汐契约者",
            hitDie: .d8,
            baseHPAtLevel1: 10,
            baseDefenseAtLevel1: 14,
            defaultInitiativeBonus: 2,
            baseSpeed: 30,
            sigil: .arcaneKey,
            accentHex: "#5B6EE1",
            shieldStyle: .diamondSeal,
            primaryAttributeKeys: ["CHA", "CON"],
            savingThrowKeys: ["WIS", "CHA"],
            armorProficiencies: ["轻甲"],
            weaponProficiencies: ["简易兵器", "契约银质仪式匕"],
            toolProficiencies: [],
            languages: ["通用语", "深渊海语"],
            recommendedSkillNames: ["奥秘 / 星象", "欺瞒 / 套话", "威吓 / 震慑", "调查 / 考据"],
            skillChoiceQuota: 2,
            classResource: ClassResourceDefinition(
                name: "深渊契印",
                recoveryCadence: "短休即回满契约法术位",
                summary: "契约法术位总以你目前可施展的最高环阶释放，且每次小憩短休即可完全恢复。"
            ),
            spellcastingKind: .pact,
            castingAttributeKey: "CHA",
            starterEquipmentIds: [
                "eq.wpn.ritual_athame",
                "eq.wpn.scout_shortbow",
                "eq.arm.leather_jerkin",
                "eq.foc.abyss_lantern",
                "eq.foc.component_pouch"
            ],
            starterEquipmentSummary: "契约银质仪式匕、柔韧海兽皮甲、沉星古铜提灯、施法材料腰包。",
            starterSpellIds: [
                "sp.c0.abyssal_lance",
                "sp.c0.frost_mist_breath",
                "sp.c1.abyssal_hex",
                "sp.c1.tidal_armor",
                "sp.c2.star_step_blink"
            ],
            subclassUnlockLevel: 1,
            subclasses: [
                SubclassOption(
                    id: "sub.abyss_pactmaker.sunken_lantern",
                    title: "沉星古灯契",
                    tagline: "在提灯内开辟安全休息空间并引燃寒渊磷火的宗主契约",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 1, feature: TraitEntry(title: "磷火契印", sourceTag: "沉星古灯契", detail: "每次命中额外附带熟练加值点暗蚀/火焰伤，且提灯内部可藏纳物品。")),
                        SubclassFeatureMilestone(unlockLevel: 6, feature: TraitEntry(title: "灯壁抗御", sourceTag: "沉星古灯契", detail: "获得火焰/冷冻抗性，并可短距悬空飞行 30 尺。")),
                        SubclassFeatureMilestone(unlockLevel: 10, feature: TraitEntry(title: "提灯庇护所", sourceTag: "沉星古灯契", detail: "全队进入提灯秘境完成只需 10 分钟的短休。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.abyss_pactmaker.leviathan_tide",
                    title: "潮汐巨兽契",
                    tagline: "召唤深海触手协助近战护航与冰霜减速的巨兽契约",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 1, feature: TraitEntry(title: "渊海触须", sourceTag: "潮汐巨兽契", detail: "附赠动作在 60 尺内召唤灵体触手抽击敌人 1d8 冷冻伤并减速 10 尺。")),
                        SubclassFeatureMilestone(unlockLevel: 6, feature: TraitEntry(title: "巨兽缠护", sourceTag: "潮汐巨兽契", detail: "水下自由呼吸并拥有 40 尺游泳速度；触手可代为减伤 1d8。")),
                        SubclassFeatureMilestone(unlockLevel: 10, feature: TraitEntry(title: "深渊吞噬护盾", sourceTag: "潮汐巨兽契", detail: "施法维持专注不会因受击而轻易打断，获得额外临时护盾。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.abyss_pactmaker.mirror_dream",
                    title: "镜界织梦契",
                    tagline: "建立心灵传心网络并在被击中后制造噩梦恐慌的幻梦契约",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 1, feature: TraitEntry(title: "心灵暗语", sourceTag: "镜界织梦契", detail: "30 尺内无需开口即可与任意生物进行单向/双向心灵传音。")),
                        SubclassFeatureMilestone(unlockLevel: 6, feature: TraitEntry(title: "幻梦避祸", sourceTag: "镜界织梦契", detail: "受伤时以反应直接化烟隐形并瞬移 60 尺。")),
                        SubclassFeatureMilestone(unlockLevel: 10, feature: TraitEntry(title: "镜心护盾", sourceTag: "镜界织梦契", detail: "他人无法读取你的思想，且心灵伤害反震给施法者。"))
                    ]
                )
            ],
            progressionTable: ArchetypeProgressionHelper.buildTable(
                spellcasting: .pact,
                subclassUnlockLevel: 1,
                resourceProgression: { $0 >= 17 ? 4 : ($0 >= 11 ? 3 : ($0 >= 2 ? 2 : 1)) },
                levelFeatures: [
                    1: [TraitEntry(title: "古神契约与短休魔力", sourceTag: "职业核心", detail: "以魅力施法，法术位随短休自动回复且全部统一为当前最高契约环阶。")],
                    2: [TraitEntry(title: "深渊魔唤（2项）", sourceTag: "契约定制", detail: "学习可永久增强沉渊蚀矢射程/推击或暗视穿透魔法黑暗的魔唤密咒。")],
                    3: [TraitEntry(title: "契约恩典 · 魔宠/刃/典", sourceTag: "核心分支", detail: "任选强化魔宠、召唤魔法兵刃或抄录全职业仪式法术的秘典。")],
                    11: [TraitEntry(title: "秘法奥义（6环）", sourceTag: "高阶契约", detail: "获得每天一次不耗常规契约槽的 6 环法术秘技（13/15/17 级解锁 7/8/9 环）。")],
                    20: [TraitEntry(title: "契约渊主回响", sourceTag: "终极蜕变", detail: "花费 1 分钟向宗主祈求，立即回满所有契约法术位（每日 1 次）。")]
                ]
            )
        ),

        // 11. 炼金药剂师
        ArchetypeClassBlueprint(
            id: "tpl.alchemical_savant",
            title: "炼金药剂师",
            englishSubtitle: "Alchemical Savant",
            tagline: "兼修炼金卡宾火器、催化药剂调配与奥术半施法的战地工程智囊",
            preferredRuleset: .classicFantasy,
            ancestrySuggestion: "公会试药学者",
            hitDie: .d8,
            baseHPAtLevel1: 10,
            baseDefenseAtLevel1: 15,
            defaultInitiativeBonus: 2,
            baseSpeed: 30,
            sigil: .waxSeal,
            accentHex: "#DF7435",
            shieldStyle: .octagonTower,
            primaryAttributeKeys: ["INT", "CON"],
            savingThrowKeys: ["CON", "INT"],
            armorProficiencies: ["轻甲", "中甲", "盾牌"],
            weaponProficiencies: ["简易兵器", "火器短铳"],
            toolProficiencies: ["便携炼金试剂箱", "万能铜丝撬锁组"],
            languages: ["通用语", "炼金密记符号"],
            recommendedSkillNames: ["奥秘 / 星象", "调查 / 考据", "医药 / 包扎", "巧手 / 调剂"],
            skillChoiceQuota: 2,
            classResource: ClassResourceDefinition(
                name: "催化试剂瓶",
                recoveryCadence: "长休调制新配额",
                summary: "每日长休后免费炼制实验药水或为盟友武器赋予永久 +1 魔力注入。"
            ),
            spellcastingKind: .half,
            castingAttributeKey: "INT",
            starterEquipmentIds: [
                "eq.wpn.alchemy_spark_carbine",
                "eq.wpn.iron_dagger",
                "eq.arm.studded_courier_coat",
                "eq.tool.alchemy_belt_kit",
                "eq.con.crimson_healing_vial",
                "eq.con.alchemist_ember_flask"
            ],
            starterEquipmentSummary: "炼金雷光卡宾铳、镶铆影隙皮大衣、便携炼金试剂箱、赤红愈合药剂、余烬爆裂瓶。",
            starterSpellIds: [
                "sp.c0.acid_droplet",
                "sp.c0.brass_mending",
                "sp.c0.tethered_spark",
                "sp.c1.tide_healing_dew",
                "sp.c1.detect_leyline",
                "sp.c2.lesser_dawn_cleanse"
            ],
            subclassUnlockLevel: 3,
            subclasses: [
                SubclassOption(
                    id: "sub.alchemical_savant.elixir_mixer",
                    title: "焰霜调剂师",
                    tagline: "每日炼制随机增益合剂并在施法中附加酸毒火焰的治疗辅助",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "实验合剂", sourceTag: "焰霜调剂师", detail: "免费产出回复/极速/飞行/变形合剂，供队友在战前饮用。")),
                        SubclassFeatureMilestone(unlockLevel: 5, feature: TraitEntry(title: "催化共鸣", sourceTag: "焰霜调剂师", detail: "通过炼金箱施放的强酸、火焰或治疗法术额外加上智力调整值。")),
                        SubclassFeatureMilestone(unlockLevel: 9, feature: TraitEntry(title: "活化药盾", sourceTag: "焰霜调剂师", detail: "饮用你药剂的同伴自动附带 2d6+智力 临时生命值。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.alchemical_savant.mithril_enchanter",
                    title: "秘银附魔师",
                    tagline: "操纵发条炼金守卫并兼修枪炮二连击的装甲工兵",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "炼金铁卫", sourceTag: "秘银附魔师", detail: "建造一尊拥有防御偏转力场的忠实发条护卫陪你参战。")),
                        SubclassFeatureMilestone(unlockLevel: 5, feature: TraitEntry(title: "二连火枪齐射", sourceTag: "秘银附魔师", detail: "使用附魔武器时可发动两次打击。")),
                        SubclassFeatureMilestone(unlockLevel: 9, feature: TraitEntry(title: "奥能脉冲", sourceTag: "秘银附魔师", detail: "命中瞬间可同时选择额外 2d6 力场爆破或 2d6 治疗身边友军。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.alchemical_savant.bio_alchemist",
                    title: "活体药灵师",
                    tagline: "培育悬浮炼金炮台喷吐火焰与防护盾雾的阵地专家",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "袖珍炼金炮", sourceTag: "活体药灵师", detail: "附赠动作令肩头炮台喷射 15 尺火焰或授予周围 10 尺 1d8 护盾。")),
                        SubclassFeatureMilestone(unlockLevel: 5, feature: TraitEntry(title: "奥能炮管", sourceTag: "活体药灵师", detail: "法术伤害全部额外附加 1d8。")),
                        SubclassFeatureMilestone(unlockLevel: 9, feature: TraitEntry(title: "过载自爆", sourceTag: "活体药灵师", detail: "指令炮台引爆造成 3d8 力场伤害覆盖 20 尺。"))
                    ]
                )
            ],
            progressionTable: ArchetypeProgressionHelper.buildTable(
                spellcasting: .half,
                subclassUnlockLevel: 3,
                resourceProgression: { max(2, 1 + ($0 / 3)) },
                levelFeatures: [
                    1: [
                        TraitEntry(title: "炼金半施法与魔导调律", sourceTag: "职业核心", detail: "使用智力施展通过炼金工具引导的法术（1 级即可唤醒半施法直觉）。"),
                        TraitEntry(title: "便携微光附魔", sourceTag: "职业核心", detail: "触碰物件可赋予其微弱照明、传音或变温特性。")
                    ],
                    2: [TraitEntry(title: "注魔注能（2件）", sourceTag: "工坊核心", detail: "长休后为自身或同伴两件装备赋予 +1 武器/护甲/无限弹药魔导属性。")],
                    6: [TraitEntry(title: "全工具精通", sourceTag: "大师技艺", detail: "所有已熟练仪具工具的检定均直接采用双倍熟练加值。")],
                    7: [TraitEntry(title: "天才闪光", sourceTag: "团队辅助", detail: "30 尺内友军检定或豁免失败时，以反应为其加上你的智力调整值（每日智力次）。")],
                    10: [TraitEntry(title: "同调槽扩增", sourceTag: "魔导核心", detail: "可同时同调的魔法遗物上限逐阶升至 4/5/6 件。")],
                    20: [TraitEntry(title: "星魂铸器师", sourceTag: "终极蜕变", detail: "每件同调物品为你全豁免提供 +1，且致命一击时可粉碎一件注魔保留 1 HP。")]
                ]
            )
        ),

        // 12. 秘档密探 (d100 调查规则原生代表)
        ArchetypeClassBlueprint(
            id: "tpl.archivist_sleuth",
            title: "秘档密探",
            englishSubtitle: "Archivist Sleuth",
            tagline: "面向百分制悬疑调查流派的档案馆探员，洞察蛛丝马迹与隐秘仪式",
            preferredRuleset: .eldritchMystery,
            ancestrySuggestion: "旧城区档案员",
            hitDie: .d8,
            baseHPAtLevel1: 12,
            baseDefenseAtLevel1: 12,
            defaultInitiativeBonus: 2,
            baseSpeed: 30,
            sigil: .arcaneKey,
            accentHex: "#DF7435",
            shieldStyle: .diamondSeal,
            primaryAttributeKeys: ["INT", "POW", "DEX"],
            savingThrowKeys: ["INT", "WIS"],
            armorProficiencies: ["日常便衣"],
            weaponProficiencies: ["雾港转轮短铳", "渡鸦短匕"],
            toolProficiencies: ["秘档勘察放大镜组", "战地止血急救包"],
            languages: ["通用语", "古拉丁典籍文", "暗号电报"],
            recommendedSkillNames: ["侦查细微", "图书馆检索", "神秘学考据", "心理学洞察", "急救包扎"],
            skillChoiceQuota: 4,
            classResource: ClassResourceDefinition(
                name: "档案洞察点",
                recoveryCadence: "每幕开局或长休刷新",
                summary: "在关键侦查或图书馆检索中消耗洞察点，将失败判定推高至普通/半值成功。"
            ),
            spellcastingKind: .none,
            castingAttributeKey: nil,
            starterEquipmentIds: [
                "eq.wpn.pocket_revolver",
                "eq.wpn.iron_dagger",
                "eq.tool.sleuth_forensic_kit",
                "eq.tool.first_aid_satchel",
                "eq.gear.field_notebook",
                "eq.gear.gas_storm_lantern",
                "eq.con.clarity_tea_tin"
            ],
            starterEquipmentSummary: "雾港转轮短铳、渡鸦短匕、秘档勘察放大镜组、防水速写调查手札、煤气提灯、安神茶盒。",
            starterSpellIds: [],
            subclassUnlockLevel: 3,
            subclasses: [
                SubclassOption(
                    id: "sub.archivist_sleuth.forensic",
                    title: "法证鉴识派",
                    tagline: "擅长现场血迹、弹道与毒物残留分析的刑事专家",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "迹证重构", sourceTag: "法证鉴识派", detail: "检视案发现场 5 分钟后可反推出案发时的人数与大致高度。")),
                        SubclassFeatureMilestone(unlockLevel: 7, feature: TraitEntry(title: "毒理免疫", sourceTag: "法证鉴识派", detail: "识别绝大多数市面常见毒物与麻醉气体。")),
                        SubclassFeatureMilestone(unlockLevel: 12, feature: TraitEntry(title: "毫厘洞察", sourceTag: "法证鉴识派", detail: "侦查细微判定阈值提升，大失败率减半。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.archivist_sleuth.cryptographer",
                    title: "古卷破译派",
                    tagline: "对禁书、邪神密码与古老星历如数家珍的学者型调查员",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "档案直觉", sourceTag: "古卷破译派", detail: "检索古籍或账册花费时间减半且免除部分理智损耗。")),
                        SubclassFeatureMilestone(unlockLevel: 7, feature: TraitEntry(title: "稳固心锚", sourceTag: "古卷破译派", detail: "首次目击不可名状造物时理智检定享有一次重投。")),
                        SubclassFeatureMilestone(unlockLevel: 12, feature: TraitEntry(title: "禁咒逆推", sourceTag: "古卷破译派", detail: "可辨别邪教仪式的核心阵眼并中断其施法进程。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.archivist_sleuth.street_informer",
                    title: "街头暗桩派",
                    tagline: "混迹码头酒馆与报社、总能搞到内幕消息的地下记者",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "港务暗网", sourceTag: "街头暗桩派", detail: "24 小时内即可打听出任何市政人员的近一周行踪。")),
                        SubclassFeatureMilestone(unlockLevel: 7, feature: TraitEntry(title: "快拔自卫", sourceTag: "街头暗桩派", detail: "遭遇突发伏击时永远在常规先攻顺序前拔枪射击一发。")),
                        SubclassFeatureMilestone(unlockLevel: 12, feature: TraitEntry(title: "全城耳目", sourceTag: "街头暗桩派", detail: "拥有三处只有自己知晓的隐秘安全屋。"))
                    ]
                )
            ],
            progressionTable: ArchetypeProgressionHelper.buildTable(
                spellcasting: .none,
                subclassUnlockLevel: 3,
                resourceProgression: { 3 + ($0 / 5) },
                levelFeatures: [
                    1: [TraitEntry(title: "档案直觉与调查专精", sourceTag: "职业核心", detail: "精于检索古籍账册与案卷拼接，遇到关键物证时可消耗洞察点修正骰面。")],
                    2: [TraitEntry(title: "冷静自持", sourceTag: "意志防线", detail: "每次幕间休息额外恢复 1d4 点理智或精神稳定度。")],
                    5: [TraitEntry(title: "双线推理", sourceTag: "调查进阶", detail: "一次性向主持人提出两个是非推理问题获得明确线索回馈。")],
                    10: [TraitEntry(title: "直面深渊之眼", sourceTag: "心智锤炼", detail: "临时疯狂持续时间减半，且不丧失行动自保能力。")],
                    20: [TraitEntry(title: "首席秘档长", sourceTag: "终极蜕变", detail: "可调阅各大城市最高权限封存档案，且每幕首次极难判定视为自动达成。")]
                ]
            )
        ),

        // 13. 风帆游吟使 (五象轻叙事规则原生代表)
        ArchetypeClassBlueprint(
            id: "tpl.narrative_envoy",
            title: "风帆游吟使",
            englishSubtitle: "Sailbound Envoy",
            tagline: "面向叙事轻规则的外交行者，擅长人脉串联、言辞博弈与命运织丝调动",
            preferredRuleset: .narrativeFreeform,
            ancestrySuggestion: "群岛自由行商",
            hitDie: .d8,
            baseHPAtLevel1: 14,
            baseDefenseAtLevel1: 13,
            defaultInitiativeBonus: 2,
            baseSpeed: 30,
            sigil: .crescentMoon,
            accentHex: "#9BA9C4",
            shieldStyle: .laurelCrest,
            primaryAttributeKeys: ["PRE", "INS"],
            savingThrowKeys: ["CHA", "WIS"],
            armorProficiencies: ["轻甲与礼服"],
            weaponProficiencies: ["风帆细剑", "渡鸦短匕"],
            toolProficiencies: ["外交官火漆印章匣", "十弦旅人风琴"],
            languages: ["通用语", "七海商语", "王室外交语"],
            recommendedSkillNames: ["言辞攻心", "秘辛推演", "险境突围"],
            skillChoiceQuota: 2,
            classResource: ClassResourceDefinition(
                name: "命运织丝",
                recoveryCadence: "每幕开始或完成故事节点刷新",
                summary: "消耗命运织丝可当场宣布一名旧识登场援护、重写叙事僵局或触发闪回。"
            ),
            spellcastingKind: .none,
            castingAttributeKey: nil,
            starterEquipmentIds: [
                "eq.wpn.duelist_rapier",
                "eq.wpn.iron_dagger",
                "eq.tool.ten_string_lyre",
                "eq.tool.wax_seal_kit",
                "eq.gear.traveler_cloak"
            ],
            starterEquipmentSummary: "风帆细剑、渡鸦短匕、十弦旅人风琴、外交官火漆印章匣、防风旅行斗篷。",
            starterSpellIds: [],
            subclassUnlockLevel: 3,
            subclasses: [
                SubclassOption(
                    id: "sub.narrative_envoy.harbor_broker",
                    title: "港湾斡旋家",
                    tagline: "在各方势力间游刃有余、总能促成停火密约的谈判高手",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "千帆人脉", sourceTag: "港湾斡旋家", detail: "在任意城镇港口总能找出一曾受你恩惠的熟人提供情报或船票。")),
                        SubclassFeatureMilestone(unlockLevel: 7, feature: TraitEntry(title: "免死金牌", sourceTag: "港湾斡旋家", detail: "出示随身多国火漆信令守卫暂缓拘捕至少 10 分钟。")),
                        SubclassFeatureMilestone(unlockLevel: 14, feature: TraitEntry(title: "风向操纵者", sourceTag: "港湾斡旋家", detail: "可将一场敌对冲突直接引导至三方利益谈判桌。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.narrative_envoy.merchant_prince",
                    title: "商道纵横家",
                    tagline: "通过闪回机制「早就预备好了物资」解决燃眉之急的巨贾行商",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "早有预备", sourceTag: "商道纵横家", detail: "耗 1 枚命运织丝触发闪回，从行囊掏出正好所需的常规道具。")),
                        SubclassFeatureMilestone(unlockLevel: 7, feature: TraitEntry(title: "黄金信誉", sourceTag: "商道纵横家", detail: "以赊账签票直接调动商团马车与大型货船。")),
                        SubclassFeatureMilestone(unlockLevel: 14, feature: TraitEntry(title: "破产筹码", sourceTag: "商道纵横家", detail: "在关键谈判中动用商路制裁迫使地方势力妥协。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.narrative_envoy.chronicle_teller",
                    title: "逸闻说书人",
                    tagline: "借神话隐喻鼓舞队友士气并瓦解敌方战意的传奇歌者",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "英雄序章", sourceTag: "逸闻说书人", detail: "在行动前铺陈故事隐喻，赋予全队一次叙事加骰。")),
                        SubclassFeatureMilestone(unlockLevel: 7, feature: TraitEntry(title: "旧闻新编", sourceTag: "逸闻说书人", detail: "将失败的检定转述为「故意诱敌深入的伏笔」保留半数战果。")),
                        SubclassFeatureMilestone(unlockLevel: 14, feature: TraitEntry(title: "诗篇不朽", sourceTag: "逸闻说书人", detail: "你所见证的每场关键胜利都将为全队在当地赢得极高声望。"))
                    ]
                )
            ],
            progressionTable: ArchetypeProgressionHelper.buildTable(
                spellcasting: .none,
                subclassUnlockLevel: 3,
                resourceProgression: { 3 + ($0 / 4) },
                levelFeatures: [
                    1: [TraitEntry(title: "叙事风骨与人脉织网", sourceTag: "职业核心", detail: "注重剧情推动与标签特质，交涉场合天然享有额外剧情主动权。")],
                    2: [TraitEntry(title: "巧舌解围", sourceTag: "社交秘技", detail: "在失败的外交检定后立刻给出折中代价，换取信息仍可到手。")],
                    6: [TraitEntry(title: "群星行囊闪回", sourceTag: "剧情核心", detail: "每幕可声明一次「我出发前就已经收买了门卫」。")],
                    12: [TraitEntry(title: "局势逆转", sourceTag: "剧情高潮", detail: "消耗 2 枚命运织丝直接改写一处次要非致命剧情转折。")],
                    20: [TraitEntry(title: "传奇编年使", sourceTag: "终极蜕变", detail: "你的名字即是通行证，各地阵营声望起始自动为友善。")]
                ]
            )
        ),

        // 14. 司钟机械师
        ArchetypeClassBlueprint(
            id: "tpl.clockwork_artisan",
            title: "司钟机械师",
            englishSubtitle: "Clockwork Artisan",
            tagline: "掌握精密齿轮扳锤、发条侦察鸟与超频加速法术的跨规则机械大师",
            preferredRuleset: .custom,
            ancestrySuggestion: "钟匠公会学徒",
            hitDie: .d8,
            baseHPAtLevel1: 12,
            baseDefenseAtLevel1: 15,
            defaultInitiativeBonus: 2,
            baseSpeed: 30,
            sigil: .starClock,
            accentHex: "#C89B54",
            shieldStyle: .astrolabeRing,
            primaryAttributeKeys: ["MND", "REF"],
            savingThrowKeys: ["INT", "CON"],
            armorProficiencies: ["轻甲", "中甲", "工程护盾"],
            weaponProficiencies: ["精密重型铜扳锤", "绞盘重弩", "炼金火器"],
            toolProficiencies: ["司钟齿轮维修盒", "万能铜丝撬锁组"],
            languages: ["通用语", "公会机械制图语"],
            recommendedSkillNames: ["通用专长 I", "机关拆解", "奥秘 / 工程"],
            skillChoiceQuota: 2,
            classResource: ClassResourceDefinition(
                name: "发条蓄能匣",
                recoveryCadence: "短休上紧发条回满",
                summary: "为铜雀侦察鸟供能、触发超频防护或瞬间弹出折叠工具臂。"
            ),
            spellcastingKind: .half,
            castingAttributeKey: "MND",
            starterEquipmentIds: [
                "eq.wpn.clockwork_wrench_hammer",
                "eq.wpn.heavy_crank_crossbow",
                "eq.arm.artisan_breastplate",
                "eq.tool.clockwork_toolkit",
                "eq.foc.clockwork_automaton_bird",
                "eq.gear.diving_goggles",
                "eq.con.solder_flux_bottle"
            ],
            starterEquipmentSummary: "精密重型铜扳锤、绞盘重弩、黄铜护心胸甲、司钟齿轮维修盒、发条侦察铜雀、防风镜。",
            starterSpellIds: [
                "sp.c0.brass_mending",
                "sp.c0.tethered_spark",
                "sp.c1.astral_missiles",
                "sp.c1.astrolabe_shield",
                "sp.c3.haste_clockwork"
            ],
            subclassUnlockLevel: 3,
            subclasses: [
                SubclassOption(
                    id: "sub.clockwork_artisan.precision_gear",
                    title: "精密机关师",
                    tagline: "触碰锁具即可读出结构并拆解复杂钟表机关的大师",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "齿轮共鸣", sourceTag: "精密机关师", detail: "触碰机械锁或星钟装置即可估算其剩余运转周期并享有撬锁优势。")),
                        SubclassFeatureMilestone(unlockLevel: 7, feature: TraitEntry(title: "瞬时拆解", sourceTag: "精密机关师", detail: "一轮内可解除任何常规陷阱而不触发。")),
                        SubclassFeatureMilestone(unlockLevel: 15, feature: TraitEntry(title: "发条逆转", sourceTag: "精密机关师", detail: "能令周边敌方机械造物停止运转一轮。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.clockwork_artisan.steam_artillerist",
                    title: "蒸汽炮术师",
                    tagline: "改造重弩与高能射线进行远距火力掩护的工匠",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "双联绞盘", sourceTag: "蒸汽炮术师", detail: "忽略重弩装填限制，射程翻倍。")),
                        SubclassFeatureMilestone(unlockLevel: 7, feature: TraitEntry(title: "蒸汽喷射退避", sourceTag: "蒸汽炮术师", detail: "被近身时排出灼热蒸汽推开敌军 10 尺。")),
                        SubclassFeatureMilestone(unlockLevel: 15, feature: TraitEntry(title: "过载穿透弹", sourceTag: "蒸汽炮术师", detail: "每回合首发射击可穿透两名直线上的敌人。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.clockwork_artisan.automaton_wright",
                    title: "自动人偶师",
                    tagline: "不断升级随行发条铜雀与辅助齿轮傀儡的召唤工匠",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "侦察铜雀改", sourceTag: "自动人偶师", detail: "铜雀可共享视觉并执行一次 1d6 俯冲电击。")),
                        SubclassFeatureMilestone(unlockLevel: 7, feature: TraitEntry(title: "铜壳守卫", sourceTag: "自动人偶师", detail: "铜雀受损时可用巧匠瞬修瞬间满血复原。")),
                        SubclassFeatureMilestone(unlockLevel: 15, feature: TraitEntry(title: "星钟核心", sourceTag: "自动人偶师", detail: "可召唤三只协同作战的迷你铜雀护航。"))
                    ]
                )
            ],
            progressionTable: ArchetypeProgressionHelper.buildTable(
                spellcasting: .half,
                subclassUnlockLevel: 3,
                resourceProgression: { 3 + ($0 / 3) },
                levelFeatures: [
                    1: [TraitEntry(title: "司钟拆解与工匠直觉", sourceTag: "职业核心", detail: "随身维护精密仪器与机关，能将非标准自定义属性融入战法推演。")],
                    2: [TraitEntry(title: "黄铜校准模块", sourceTag: "工程核心", detail: "为队伍两件护甲或兵器加装减震/增伤齿轮组件。")],
                    5: [TraitEntry(title: "机械连击", sourceTag: "武艺进阶", detail: "重型扳锤或重弩每次动作可发动两次攻击。")],
                    11: [TraitEntry(title: "蓄能超频", sourceTag: "工程核心", detail: "消耗 2 格蓄能匣立即把任意法术或工具行动转为附赠动作。")],
                    20: [TraitEntry(title: "永恒星钟宗匠", sourceTag: "终极蜕变", detail: "蓄能匣永久不枯竭，每回合自动恢复 1 点蓄能。")]
                ]
            )
        )
    ]
}

/// 【职责说明】：统一聚合全部 16 套原创职业成长蓝图，提供按 ID、规则流派或名称查找接口。
/// 【设计模式】：外观聚合目录 (Catalog Facade) + 原型注册表。
/// 【设计原则】：遵循单一职责原则 (SRP) 与开闭原则 (OCP)。
public enum ArchetypeCatalog {
    public static let allBlueprints: [ArchetypeClassBlueprint] =
        ArchetypeCatalogPartA.blueprints +
        ArchetypeCatalogPartB.blueprints +
        ArchetypeCatalogPartC.blueprints

    private static let byIdMap: [String: ArchetypeClassBlueprint] = Dictionary(
        uniqueKeysWithValues: allBlueprints.map { ($0.id, $0) }
    )

    /// 【业务意图】：按职业模板 ID 检索完整职业成长蓝图。
    public static func blueprint(id: String?) -> ArchetypeClassBlueprint? {
        guard let id else { return nil }
        return byIdMap[id]
    }

    /// 【业务意图】：按职业名称模糊或精确反查对应的职业成长蓝图（兼容早期手动输入职业名）。
    public static func blueprint(matchingClassName name: String) -> ArchetypeClassBlueprint? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return allBlueprints.first {
            $0.title == trimmed || trimmed.contains($0.title)
        }
    }

    /// 【业务意图】：筛选适配指定规则流派的职业蓝图，并保留跨规则通用推荐排序。
    public static func blueprints(for ruleset: RulesetKind) -> [ArchetypeClassBlueprint] {
        allBlueprints.sorted { lhs, rhs in
            let lMatch = lhs.preferredRuleset == ruleset
            let rMatch = rhs.preferredRuleset == ruleset
            if lMatch != rMatch {
                return lMatch
            }
            return lhs.title < rhs.title
        }
    }
}
