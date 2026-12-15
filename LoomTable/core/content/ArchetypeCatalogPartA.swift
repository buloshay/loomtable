//
//  ArchetypeCatalogPartA.swift
//  LoomTable
//
//  【职责说明】：定义前 7 套完整 1~20 级原创职业蓝图（织星学者、潮汐护卫、影隙游侠、烬炉狂战、圣钟誓卫、荒原猎星者、秘弦吟游者）。
//  【设计模式】：原型目录模式 (Prototype Catalog)。
//  【设计原则】：遵循单一职责原则 (SRP) 与版权原创红线。
//

import Foundation

/// 【职责说明】：前 7 套原创职业蓝图集合。
/// 【设计模式】：静态目录。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum ArchetypeCatalogPartA {

    public static let blueprints: [ArchetypeClassBlueprint] = [
        // 1. 织星学者
        ArchetypeClassBlueprint(
            id: "tpl.star_scholar",
            title: "织星学者",
            englishSubtitle: "Star-Loom Scholar",
            tagline: "以星盘推演命运轨迹、编织奥术星网的学院派全施法智囊",
            preferredRuleset: .classicFantasy,
            ancestrySuggestion: "星港学院派",
            hitDie: .d6,
            baseHPAtLevel1: 8,
            baseDefenseAtLevel1: 12,
            defaultInitiativeBonus: 2,
            baseSpeed: 30,
            sigil: .astrolabe,
            accentHex: "#C89B54",
            shieldStyle: .astrolabeRing,
            primaryAttributeKeys: ["INT", "WIS"],
            savingThrowKeys: ["INT", "WIS"],
            armorProficiencies: ["无甲常服"],
            weaponProficiencies: ["渡鸦短匕", "黄铜观测短杖", "编织投石索"],
            toolProficiencies: ["袖珍黄铜星盘", "银墨羽毛笔"],
            languages: ["通用语", "古星象文", "高等符文语"],
            recommendedSkillNames: ["奥秘 / 星象", "调查 / 考据", "历史 / 典籍", "洞察 / 察言"],
            skillChoiceQuota: 2,
            classResource: ClassResourceDefinition(
                name: "星矩法印",
                recoveryCadence: "长休恢复全额（1 级起短休亦可回溯 1 次）",
                summary: "消耗星矩法印可重写低环法术位、延长施法距离或校准队友检定。"
            ),
            spellcastingKind: .full,
            castingAttributeKey: "INT",
            starterEquipmentIds: [
                "eq.wpn.brass_quarterstaff",
                "eq.wpn.iron_dagger",
                "eq.arm.scholar_coat",
                "eq.tool.pocket_astrolabe",
                "eq.foc.observation_lens",
                "eq.foc.spellbook_vellum",
                "eq.gear.gas_storm_lantern"
            ],
            starterEquipmentSummary: "黄铜观测短杖、渡鸦短匕、观星学者大衣、袖珍黄铜星盘、星矩观测水晶透镜、羊皮法术典。",
            starterSpellIds: [
                "sp.c0.starlight_spark",
                "sp.c0.constellation_lamp",
                "sp.c0.ether_hand",
                "sp.c1.astral_missiles",
                "sp.c1.astrolabe_shield",
                "sp.c1.detect_leyline",
                "sp.c1.comprehend_glyphs"
            ],
            subclassUnlockLevel: 2,
            subclasses: [
                SubclassOption(
                    id: "sub.star_scholar.celestial_pact",
                    title: "天文秘契派",
                    tagline: "精确调控轨道重放与盟友重投的宿命观测者",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 2, feature: TraitEntry(title: "星盘定锚", sourceTag: "天文秘契派", detail: "每次长休后记录两组预言骰值，可在 30 尺内任意时刻直接替换检定结果。")),
                        SubclassFeatureMilestone(unlockLevel: 6, feature: TraitEntry(title: "星网共振", sourceTag: "天文秘契派", detail: "施放星占学派 1 环及以上法术时，自动回充 1 点低环法术位。")),
                        SubclassFeatureMilestone(unlockLevel: 10, feature: TraitEntry(title: "第三星眸", sourceTag: "天文秘契派", detail: "获得 60 尺真视与隐形侦测能力，持续 10 分钟（每日 1 次）。")),
                        SubclassFeatureMilestone(unlockLevel: 14, feature: TraitEntry(title: "双星并轨", sourceTag: "天文秘契派", detail: "预言骰池扩容至 3 枚，并可令目标在豁免时直接取劣势。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.star_scholar.tidal_diviner",
                    title: "潮汐占卜派",
                    tagline: "利用水银镜与潮律折射护盾的抗打断施法者",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 2, feature: TraitEntry(title: "潮汐灵盾", sourceTag: "潮汐占卜派", detail: "施放防护法术时为自身积蓄相当于 2 倍法术环阶的吸收护盾。")),
                        SubclassFeatureMilestone(unlockLevel: 6, feature: TraitEntry(title: "镜面转移", sourceTag: "潮汐占卜派", detail: "可将护盾值以反应投射给 30 尺内即将受击的同伴。")),
                        SubclassFeatureMilestone(unlockLevel: 10, feature: TraitEntry(title: "逆流法印", sourceTag: "潮汐占卜派", detail: "施放反制或驱散法术的检定额外加上你的熟练加值。")),
                        SubclassFeatureMilestone(unlockLevel: 14, feature: TraitEntry(title: "镜海抗魔", sourceTag: "潮汐占卜派", detail: "面对敌方法术豁免获得优势，且法术伤害自动减半。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.star_scholar.weave_evoker",
                    title: "星轨织咒派",
                    tagline: "精通安全区塑形与极光元素强化的战地砲台",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 2, feature: TraitEntry(title: "星轨绕友", sourceTag: "星轨织咒派", detail: "施放范围塑能法术时，可豁免 1+环阶 名盟友不受伤害。")),
                        SubclassFeatureMilestone(unlockLevel: 6, feature: TraitEntry(title: "余烬追击", sourceTag: "星轨织咒派", detail: "哪怕目标豁免成功，你的伤害性戏法仍造成一半伤害。")),
                        SubclassFeatureMilestone(unlockLevel: 10, feature: TraitEntry(title: "炽星增幅", sourceTag: "星轨织咒派", detail: "塑能法术的单一伤害掷骰额外附加你的智力调整值。")),
                        SubclassFeatureMilestone(unlockLevel: 14, feature: TraitEntry(title: "超载星核", sourceTag: "星轨织咒派", detail: "每日一次令 1~5 环塑能法术的所有伤害骰直接取最大值。"))
                    ]
                )
            ],
            progressionTable: ArchetypeProgressionHelper.buildTable(
                spellcasting: .full,
                subclassUnlockLevel: 2,
                resourceProgression: { max(2, ($0 + 3) / 2) },
                levelFeatures: [
                    1: [
                        TraitEntry(title: "星图法典研习", sourceTag: "职业核心", detail: "使用智力施放奥术法术；每短休可通过奥术调息回充总计不超过半数等级的低环法术位。"),
                        TraitEntry(title: "星象校准", sourceTag: "原型秘技", detail: "消耗 1 枚星矩法印，使 30 尺内友军在下一次奥秘或豁免检定重投。")
                    ],
                    3: [TraitEntry(title: "二环星纹解锁", sourceTag: "施法阶梯", detail: "掌握二环奥术回路，可通过升阶施法强化基础星矢。")],
                    5: [TraitEntry(title: "三环星网共振", sourceTag: "施法阶梯", detail: "解锁爆发力场与防护结界法术，戏法威力全面翻倍。")],
                    7: [TraitEntry(title: "四环星门解析", sourceTag: "施法阶梯", detail: "可构筑空间折跃与绝对防壁。")],
                    9: [TraitEntry(title: "五环星海推演", sourceTag: "施法阶梯", detail: "可干涉大规模战场塑形与跨界预言。")],
                    11: [TraitEntry(title: "六环真视秘典", sourceTag: "奥术巅峰", detail: "开启高环解离射线与真视结界。")],
                    13: [TraitEntry(title: "七环永恒囚笼", sourceTag: "奥术巅峰", detail: "能够跨越百里进行群体星轨传送。")],
                    15: [TraitEntry(title: "八环星穹护壁", sourceTag: "奥术巅峰", detail: "获得抵御心灵探知与迷宫囚界之力。")],
                    17: [TraitEntry(title: "九环终极织局", sourceTag: "传奇造诣", detail: "触及星辰坠落与改写因果的九环绝学。")],
                    18: [TraitEntry(title: "常驻秘技刻录", sourceTag: "传奇造诣", detail: "选定一道 1 环与一道 2 环法术刻入星盘，可不耗法术位自由施展。")],
                    20: [TraitEntry(title: "大星象宗师", sourceTag: "终极蜕变", detail: "选定两道 3 环法术永久免准备常驻，每次短休均可自动获得一次免费施放。")]
                ]
            )
        ),

        // 2. 潮汐护卫
        ArchetypeClassBlueprint(
            id: "tpl.tidal_sentinel",
            title: "潮汐护卫",
            englishSubtitle: "Tidal Sentinel",
            tagline: "身披重甲、手挽巨盾稳立战线前端的防波堤守护者",
            preferredRuleset: .classicFantasy,
            ancestrySuggestion: "礁岛铁裔",
            hitDie: .d10,
            baseHPAtLevel1: 12,
            baseDefenseAtLevel1: 18,
            defaultInitiativeBonus: 0,
            baseSpeed: 25,
            sigil: .anchorShield,
            accentHex: "#3D8B74",
            shieldStyle: .heater,
            primaryAttributeKeys: ["STR", "CON"],
            savingThrowKeys: ["STR", "CON"],
            armorProficiencies: ["轻甲", "中甲", "重甲", "盾牌"],
            weaponProficiencies: ["简易兵器", "军用近战", "投掷标枪"],
            toolProficiencies: ["水文测深锤", "甲冑修补钳"],
            languages: ["通用语", "港湾手语"],
            recommendedSkillNames: ["运动 / 攀爬", "威吓 / 震慑", "察觉 / 警觉", "生存 / 航海"],
            skillChoiceQuota: 2,
            classResource: ClassResourceDefinition(
                name: "坚盾壁垒",
                recoveryCadence: "短休恢复全额",
                summary: "以坚盾壁垒触发回气自愈、战阵拦截或破甲猛击。"
            ),
            spellcastingKind: .none,
            castingAttributeKey: nil,
            starterEquipmentIds: [
                "eq.wpn.ship_warhammer",
                "eq.wpn.javelin_bundle",
                "eq.arm.salt_chainmail",
                "eq.shd.riveted_bronze_tower",
                "eq.gear.hemp_rope_30",
                "eq.con.signal_flare_cartridge"
            ],
            starterEquipmentSummary: "船用重型战锤、镶铆青铜塔盾、盐渍重型锁子甲、投掷标枪、三十尺麻绳。",
            starterSpellIds: [],
            subclassUnlockLevel: 3,
            subclasses: [
                SubclassOption(
                    id: "sub.tidal_sentinel.wavebreaker",
                    title: "重甲破浪手",
                    tagline: "精通盾击压制与半血反杀的硬核攻坚壁垒",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "礁石屹立", sourceTag: "重甲破浪手", detail: "面对击退、倒地或强制位移效果时豁免具有优势。")),
                        SubclassFeatureMilestone(unlockLevel: 7, feature: TraitEntry(title: "回浪盾冲", sourceTag: "重甲破浪手", detail: "命中后可将敌人推离 10 尺或令其倒地。")),
                        SubclassFeatureMilestone(unlockLevel: 10, feature: TraitEntry(title: "绝境铁壁", sourceTag: "重甲破浪手", detail: "生命低于半数时每回合自动获得等于体质调整值的临时护盾。")),
                        SubclassFeatureMilestone(unlockLevel: 15, feature: TraitEntry(title: "海啸反震", sourceTag: "重甲破浪手", detail: "近战格挡敌击后可立即进行一次免动作消耗的战锤反击。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.tidal_sentinel.brass_bastion",
                    title: "铜钟壁垒卫",
                    tagline: "能将自身护甲掩护覆盖至邻近友军的战阵核心",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "锚链拦截", sourceTag: "铜钟壁垒卫", detail: "5 尺内同伴受袭时，用反应令攻击者承受劣势。")),
                        SubclassFeatureMilestone(unlockLevel: 7, feature: TraitEntry(title: "共振钟壁", sourceTag: "铜钟壁垒卫", detail: "邻近友军获得 +1 AC 与敏捷豁免加值。")),
                        SubclassFeatureMilestone(unlockLevel: 10, feature: TraitEntry(title: "全队守势", sourceTag: "铜钟壁垒卫", detail: "呼喊口号后一轮内，10 尺内友军承受的范围内伤害减半。")),
                        SubclassFeatureMilestone(unlockLevel: 15, feature: TraitEntry(title: "不倒灯塔", sourceTag: "铜钟壁垒卫", detail: "友军处于你 10 尺内时免疫恐慌状态。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.tidal_sentinel.anchor_breaker",
                    title: "锚链破阵者",
                    tagline: "专精多段重击与破除重甲施法专注的猛将",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "沉锚重击", sourceTag: "锚链破阵者", detail: "重击阈值扩大至 19~20，暴击额外附加 1 颗武器骰。")),
                        SubclassFeatureMilestone(unlockLevel: 7, feature: TraitEntry(title: "断链破法", sourceTag: "锚链破阵者", detail: "被你近战击中的施法者，专注豁免承受劣势。")),
                        SubclassFeatureMilestone(unlockLevel: 10, feature: TraitEntry(title: "连环振击", sourceTag: "锚链破阵者", detail: "每回合首击命中后，下一击命中加值 +2。")),
                        SubclassFeatureMilestone(unlockLevel: 15, feature: TraitEntry(title: "铁锚必杀", sourceTag: "锚链破阵者", detail: "暴击时直接使目标失衡至其下回合结束。"))
                    ]
                )
            ],
            progressionTable: ArchetypeProgressionHelper.buildTable(
                spellcasting: .none,
                subclassUnlockLevel: 3,
                asiLevels: [4, 6, 8, 12, 14, 16, 19],
                resourceProgression: { $0 >= 17 ? 4 : ($0 >= 9 ? 3 : 2) },
                levelFeatures: [
                    1: [
                        TraitEntry(title: "战阵架势 · 护卫", sourceTag: "职业核心", detail: "持盾或重甲时基础防御稳固，贴身掩护队友降低敌方命中。"),
                        TraitEntry(title: "潮汐回气", sourceTag: "职业核心", detail: "附赠动作恢复 1d10 + 等级点生命值（每次短休可用 1 次）。")
                    ],
                    2: [TraitEntry(title: "破浪突进", sourceTag: "战斗爆发", detail: "本回合额外获得一次完整主要动作，每短休恢复。")],
                    5: [TraitEntry(title: "二连战锤压制", sourceTag: "武艺进阶", detail: "执行攻击动作时可发动两次武器打击。")],
                    9: [TraitEntry(title: "不动如磐", sourceTag: "韧性核心", detail: "豁免检定失败时可重投一次（每日 1 次，高阶增次）。")],
                    11: [TraitEntry(title: "三连重阵连击", sourceTag: "大师武艺", detail: "单次攻击动作可连续挥出三次猛击。")],
                    20: [TraitEntry(title: "传奇防波堤", sourceTag: "终极蜕变", detail: "单次攻击动作可挥出四次打击，屹立不倒。")]
                ]
            )
        ),

        // 3. 影隙游侠
        ArchetypeClassBlueprint(
            id: "tpl.mist_courier",
            title: "影隙游侠",
            englishSubtitle: "Mist Courier",
            tagline: "高敏捷、高爆发与极强机关破除能力的屋脊潜行刺客",
            preferredRuleset: .classicFantasy,
            ancestrySuggestion: "崖巢夜行族",
            hitDie: .d8,
            baseHPAtLevel1: 10,
            baseDefenseAtLevel1: 15,
            defaultInitiativeBonus: 4,
            baseSpeed: 35,
            sigil: .ravenQuill,
            accentHex: "#5B6EE1",
            shieldStyle: .kite,
            primaryAttributeKeys: ["DEX", "CHA"],
            savingThrowKeys: ["DEX", "INT"],
            armorProficiencies: ["轻甲"],
            weaponProficiencies: ["简易兵器", "手弩", "风帆细剑", "短剑"],
            toolProficiencies: ["万能铜丝撬锁组", "千面易容皮匣"],
            languages: ["通用语", "港湾暗语行话"],
            recommendedSkillNames: ["潜行 / 灵巧", "巧手 / 撬锁", "体操 / 平衡", "欺瞒 / 套话", "察觉 / 警觉"],
            skillChoiceQuota: 4,
            classResource: ClassResourceDefinition(
                name: "影步钩索",
                recoveryCadence: "短休整理恢复",
                summary: "用于高空滑索突袭、烟幕脱身或重置盲区伏击优势。"
            ),
            spellcastingKind: .none,
            castingAttributeKey: nil,
            starterEquipmentIds: [
                "eq.wpn.dual_hand_crossbow",
                "eq.wpn.obsidian_shortsword",
                "eq.wpn.iron_dagger",
                "eq.arm.studded_courier_coat",
                "eq.tool.universal_pickset",
                "eq.gear.zipline_grapnel",
                "eq.con.smoke_pellet_pack"
            ],
            starterEquipmentSummary: "双联影隙手弩、黑曜石短剑、镶铆影隙皮大衣、万能铜丝撬锁组、滑索铁爪、海雾烟幕弹。",
            starterSpellIds: [],
            subclassUnlockLevel: 3,
            subclasses: [
                SubclassOption(
                    id: "sub.mist_courier.zipline_stalker",
                    title: "索道潜行者",
                    tagline: "制霸高空屋脊与先攻首轮秒杀的机动刺客",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "先声夺人", sourceTag: "索道潜行者", detail: "先攻首轮移动力 +10 尺，且攻击未行动敌人必定享有优势。")),
                        SubclassFeatureMilestone(unlockLevel: 9, feature: TraitEntry(title: "雾影翻越", sourceTag: "索道潜行者", detail: "获得等于步行速度的攀爬速度，坠落伤害减半。")),
                        SubclassFeatureMilestone(unlockLevel: 13, feature: TraitEntry(title: "索道瞬步", sourceTag: "索道潜行者", detail: "利用钩索移动不引发任何借机攻击。")),
                        SubclassFeatureMilestone(unlockLevel: 17, feature: TraitEntry(title: "致命一矢", sourceTag: "索道潜行者", detail: "对受惊目标的首次命中视为必然重击。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.mist_courier.spymaster",
                    title: "雾夜情报官",
                    tagline: "擅长伪造身份、洞察谎言与社交渗透的谍报大师",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "千面通行", sourceTag: "雾夜情报官", detail: "易容与伪造文书检定享双倍熟练加值。")),
                        SubclassFeatureMilestone(unlockLevel: 9, feature: TraitEntry(title: "街巷眼线", sourceTag: "雾夜情报官", detail: "在任意港口花费 1 小时即可召来可靠地下线人。")),
                        SubclassFeatureMilestone(unlockLevel: 13, feature: TraitEntry(title: "无懈伪装", sourceTag: "雾夜情报官", detail: "心理读取与真相魔法无法轻易拆穿你的假身份。")),
                        SubclassFeatureMilestone(unlockLevel: 17, feature: TraitEntry(title: "借刀破局", sourceTag: "雾夜情报官", detail: "可用附赠动作指点队友暴露目标破绽。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.mist_courier.shadow_ambusher",
                    title: "弦影伏击手",
                    tagline: "辅修基础幻象与星丝手技的诡谲怪盗",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "灵手盗影", sourceTag: "弦影伏击手", detail: "星丝灵手变为隐形状态，可隔空撬锁与扒窃。")),
                        SubclassFeatureMilestone(unlockLevel: 9, feature: TraitEntry(title: "隐匿突施", sourceTag: "弦影伏击手", detail: "隐蔽状态下攻击敌人强制使其豁免处于劣势。")),
                        SubclassFeatureMilestone(unlockLevel: 13, feature: TraitEntry(title: "幻影移形", sourceTag: "弦影伏击手", detail: "以附赠动作干扰目标，本轮全部攻击获优势。")),
                        SubclassFeatureMilestone(unlockLevel: 17, feature: TraitEntry(title: "盗术窃法", sourceTag: "弦影伏击手", detail: "能以反应窃取目标刚刚施放的法术微粒为己用。"))
                    ]
                )
            ],
            progressionTable: ArchetypeProgressionHelper.buildTable(
                spellcasting: .none,
                subclassUnlockLevel: 3,
                asiLevels: [4, 8, 10, 12, 16, 19],
                resourceProgression: { 2 + ($0 / 4) },
                levelFeatures: [
                    1: [
                        TraitEntry(title: "盲区伏击", sourceTag: "职业核心", detail: "每回合一次，当攻击具有优势或友军牵制目标时，额外造成 \((1 + 1)/2)d6（随等级升至 10d6）精准伤害。"),
                        TraitEntry(title: "技能专精 ×2", sourceTag: "职业核心", detail: "选定两项已熟练技能或工具，其熟练加值翻倍计算。")
                    ],
                    2: [TraitEntry(title: "灵巧游走", sourceTag: "机动秘技", detail: "每回合可用附赠动作执行疾走、撤离或躲藏。")],
                    5: [TraitEntry(title: "本能卸力", sourceTag: "生存直觉", detail: "受到可见攻击伤害时，可用反应使该次伤害直接减半。")],
                    7: [TraitEntry(title: "绝地闪避", sourceTag: "生存直觉", detail: "需敏捷豁免减半伤害的效果中，成功则零伤，失败亦仅受半伤。")],
                    11: [TraitEntry(title: "稳如磐手", sourceTag: "大师技艺", detail: "所有已熟练技能检定骰出 9 及以下时，均视为 10 点。")],
                    15: [TraitEntry(title: "钢铁心智", sourceTag: "意志防线", detail: "自动获得感知豁免熟练。")],
                    20: [TraitEntry(title: "逆转命运", sourceTag: "终极蜕变", detail: "每次短休可将一次未命中的攻击直接改判为命中（或检定视为 20）。")]
                ]
            )
        ),

        // 4. 烬炉狂战
        ArchetypeClassBlueprint(
            id: "tpl.ember_berserker",
            title: "烬炉狂战",
            englishSubtitle: "Ember Berserker",
            tagline: "依靠灼热体魄抗衡巨创、挥舞裂岳巨斧的近战烈焰猛士",
            preferredRuleset: .classicFantasy,
            ancestrySuggestion: "熔铁北境裔",
            hitDie: .d12,
            baseHPAtLevel1: 15,
            baseDefenseAtLevel1: 14,
            defaultInitiativeBonus: 1,
            baseSpeed: 30,
            sigil: .crossedBlades,
            accentHex: "#DF7435",
            shieldStyle: .octagonTower,
            primaryAttributeKeys: ["STR", "CON"],
            savingThrowKeys: ["STR", "CON"],
            armorProficiencies: ["轻甲", "中甲", "盾牌"],
            weaponProficiencies: ["简易兵器", "军用全部兵器"],
            toolProficiencies: ["锻铁便携风箱"],
            languages: ["通用语", "北境古部族语"],
            recommendedSkillNames: ["运动 / 攀爬", "威吓 / 震慑", "自然 / 荒野", "生存 / 追踪"],
            skillChoiceQuota: 2,
            classResource: ClassResourceDefinition(
                name: "熔炉狂怒",
                recoveryCadence: "长休恢复全额",
                summary: "激活后物理伤害减半，力量检定优势，近战附加灼热怒气伤害。"
            ),
            spellcastingKind: .none,
            castingAttributeKey: nil,
            starterEquipmentIds: [
                "eq.wpn.forge_greataxe",
                "eq.wpn.boarding_handaxe",
                "eq.wpn.javelin_bundle",
                "eq.arm.hide_mantle",
                "eq.gear.explorer_pack"
            ],
            starterEquipmentSummary: "烬炉裂岳巨斧、钩刃登船斧、投掷标枪、荒原厚皮甲、冒险者远征背囊组。",
            starterSpellIds: [],
            subclassUnlockLevel: 3,
            subclasses: [
                SubclassOption(
                    id: "sub.ember_berserker.furnace_body",
                    title: "余烬锻躯派",
                    tagline: "挥斧裹挟余烬火花、无惧寒霜与猛火的炼炉战士",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "炽血狂涌", sourceTag: "余烬锻躯派", detail: "狂怒首击额外附带 1d6+半数等级 火焰/光耀余烬伤害。")),
                        SubclassFeatureMilestone(unlockLevel: 6, feature: TraitEntry(title: "炉火不灭", sourceTag: "余烬锻躯派", detail: "狂怒期间可将任意失败豁免重投一次。")),
                        SubclassFeatureMilestone(unlockLevel: 10, feature: TraitEntry(title: "余烬战吼", sourceTag: "余烬锻躯派", detail: "战吼激励 10 名盟友在下一轮获得攻击与豁免优势。")),
                        SubclassFeatureMilestone(unlockLevel: 14, feature: TraitEntry(title: "不熄薪火", sourceTag: "余烬锻躯派", detail: "生命归零时豁免成功可直接保留 1 HP 并震退邻近敌人。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.ember_berserker.thunder_maul",
                    title: "雷锤震岳派",
                    tagline: "能以巨斧震碎大地、制造局部震波的巨人克星",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "裂地重踏", sourceTag: "雷锤震岳派", detail: "狂怒时跳跃与近战震荡击退距离翻倍。")),
                        SubclassFeatureMilestone(unlockLevel: 6, feature: TraitEntry(title: "巨人气力", sourceTag: "雷锤震岳派", detail: "负重上限翻倍，推拉举重检定享双倍熟练。")),
                        SubclassFeatureMilestone(unlockLevel: 10, feature: TraitEntry(title: "雷鸣旋风", sourceTag: "雷锤震岳派", detail: "单次动作横扫周围 5 尺全部敌人。")),
                        SubclassFeatureMilestone(unlockLevel: 14, feature: TraitEntry(title: "泰坦壁垒", sourceTag: "雷锤震岳派", detail: "狂怒时获得对所有元素伤害（除心灵外）的抗性。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.ember_berserker.frost_iron_oath",
                    title: "寒铁血誓派",
                    tagline: "在极寒水域浴血拼杀仍保持冷静直觉的冰原狂战",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "冰铁护体", sourceTag: "寒铁血誓派", detail: "狂怒期间获得临时生命值抵御魔法穿刺。")),
                        SubclassFeatureMilestone(unlockLevel: 6, feature: TraitEntry(title: "寒霜耐受", sourceTag: "寒铁血誓派", detail: "永久获得冷冻抗性与极寒环境适应。")),
                        SubclassFeatureMilestone(unlockLevel: 10, feature: TraitEntry(title: "破阵威压", sourceTag: "寒铁血誓派", detail: "令 30 尺内单个敌人陷入恐慌。")),
                        SubclassFeatureMilestone(unlockLevel: 14, feature: TraitEntry(title: "凛冬反杀", sourceTag: "寒铁血誓派", detail: "遭受攻击后立即以近战兵器回敬一斧。"))
                    ]
                )
            ],
            progressionTable: ArchetypeProgressionHelper.buildTable(
                spellcasting: .none,
                subclassUnlockLevel: 3,
                resourceProgression: { $0 >= 17 ? 6 : ($0 >= 12 ? 5 : ($0 >= 6 ? 4 : ($0 >= 3 ? 3 : 2))) },
                levelFeatures: [
                    1: [
                        TraitEntry(title: "熔炉狂怒", sourceTag: "职业核心", detail: "附赠动作进入狂怒 1 分钟，物理伤害减半，近战伤害 +2（随等级升至 +4）。"),
                        TraitEntry(title: "无甲坚躯", sourceTag: "职业核心", detail: "未穿甲时基础 AC = 10 + 敏捷调整值 + 体质调整值（可持盾）。")
                    ],
                    2: [TraitEntry(title: "鲁莽强袭", sourceTag: "战斗秘技", detail: "本轮攻击获得优势，代价是敌方至下回合攻击你亦享有优势。")],
                    5: [TraitEntry(title: "二连战斧劈砍", sourceTag: "武艺进阶", detail: "攻击动作可发动两次近战打击，移速永久 +10 尺。")],
                    7: [TraitEntry(title: "野性警觉", sourceTag: "生存直觉", detail: "先攻检定拥有优势，被突袭时开启狂怒即可照常行动。")],
                    9: [TraitEntry(title: "残暴重击", sourceTag: "武艺进阶", detail: "近战暴击时额外多投一颗武器伤害骰（高阶增至 3 颗）。")],
                    11: [TraitEntry(title: "不屈狂怒", sourceTag: "韧性核心", detail: "狂怒中 HP 归零可通过体质豁免改为留在 1 HP。")],
                    15: [TraitEntry(title: "永续沸血", sourceTag: "韧性核心", detail: "狂怒仅在你自愿结束或昏迷时终止。")],
                    20: [TraitEntry(title: "烬炉战神", sourceTag: "终极蜕变", detail: "力量与体质永久各 +4（上限突破至 24），狂怒次数无限。")]
                ]
            )
        ),

        // 5. 圣钟誓卫
        ArchetypeClassBlueprint(
            id: "tpl.bell_paladin",
            title: "圣钟誓卫",
            englishSubtitle: "Bell Paladin",
            tagline: "以信念与星钟圣誓驱动剑盾与神术至圣重击的半施法圣骑士",
            preferredRuleset: .classicFantasy,
            ancestrySuggestion: "灯塔守望裔",
            hitDie: .d10,
            baseHPAtLevel1: 12,
            baseDefenseAtLevel1: 18,
            defaultInitiativeBonus: 0,
            baseSpeed: 30,
            sigil: .lighthouse,
            accentHex: "#E5C17B",
            shieldStyle: .heater,
            primaryAttributeKeys: ["STR", "CHA"],
            savingThrowKeys: ["WIS", "CHA"],
            armorProficiencies: ["轻甲", "中甲", "重甲", "盾牌"],
            weaponProficiencies: ["简易兵器", "军用全部兵器"],
            toolProficiencies: ["礼仪铜钟组"],
            languages: ["通用语", "天界星语"],
            recommendedSkillNames: ["宗教 / 典仪", "洞察 / 察言", "说服 / 交涉", "运动 / 攀爬"],
            skillChoiceQuota: 2,
            classResource: ClassResourceDefinition(
                name: "晨钟誓辉",
                recoveryCadence: "长休恢复圣疗池；引导誓约短休恢复",
                summary: "以掌心圣光疗愈伤势，或将法术位转化为至圣惩戒光耀爆发。"
            ),
            spellcastingKind: .half,
            castingAttributeKey: "CHA",
            starterEquipmentIds: [
                "eq.wpn.harbor_longsword",
                "eq.wpn.javelin_bundle",
                "eq.arm.salt_chainmail",
                "eq.shd.buckler_brass",
                "eq.foc.dawn_bell_emblem",
                "eq.gear.explorer_pack"
            ],
            starterEquipmentSummary: "海港制式长剑、黄铜轻圆盾、盐渍重型锁子甲、晨曦小铜铃圣徽、投掷标枪。",
            starterSpellIds: [
                "sp.c1.blessing_banner",
                "sp.c1.sanctum_cure",
                "sp.c1.detect_leyline",
                "sp.c2.aid_vital_bell",
                "sp.c2.lesser_dawn_cleanse"
            ],
            subclassUnlockLevel: 3,
            subclasses: [
                SubclassOption(
                    id: "sub.bell_paladin.lighthouse_watch",
                    title: "守望灯塔誓",
                    tagline: "驱逐海雾妖魅并使武器迸发耀眼光芒的守护骑士",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "灯塔圣刃", sourceTag: "守望灯塔誓", detail: "引导神力令兵器散发 20 尺强光，命中加值额外附加魅力调整值。")),
                        SubclassFeatureMilestone(unlockLevel: 7, feature: TraitEntry(title: "破魅灵光", sourceTag: "守望灯塔誓", detail: "10 尺内友军完全免疫魅惑状态。")),
                        SubclassFeatureMilestone(unlockLevel: 15, feature: TraitEntry(title: "纯洁星盾", sourceTag: "守望灯塔誓", detail: "常驻对恶魔与幽灵攻击自身的劣势光环。")),
                        SubclassFeatureMilestone(unlockLevel: 20, feature: TraitEntry(title: "光耀化身", sourceTag: "守望灯塔誓", detail: "1 分钟内周身散发 30 尺日光，每回合灼烧敌军 10 点光耀伤。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.bell_paladin.iron_verdict",
                    title: "裁决铁律誓",
                    tagline: "锁定元凶、决不放过任何背信者的冷峻追猎誓卫",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "定罪宣言", sourceTag: "裁决铁律誓", detail: "指定 10 尺内一名敌人，1 分钟内对其全部近战攻击均获优势。")),
                        SubclassFeatureMilestone(unlockLevel: 7, feature: TraitEntry(title: "追击践踏", sourceTag: "裁决铁律誓", detail: "借机攻击命中后可立即额外移动半速且不吃借机。")),
                        SubclassFeatureMilestone(unlockLevel: 15, feature: TraitEntry(title: "誓言反击", sourceTag: "裁决铁律誓", detail: "定罪目标发动攻击时，用反应立即斩击一次。")),
                        SubclassFeatureMilestone(unlockLevel: 20, feature: TraitEntry(title: "审判天羽", sourceTag: "裁决铁律誓", detail: "获得 60 尺光翼飞行速度，周身散发 30 尺威慑灵光。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.bell_paladin.mercy_haven",
                    title: "慈航庇护誓",
                    tagline: "专注吸收伤害代友承伤并强化守护灵光的盾卫骑士",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "安抚潮声", sourceTag: "慈航庇护誓", detail: "说服检定 +5，或直接强制使 30 尺内敌意生物放弃战斗冲动。")),
                        SubclassFeatureMilestone(unlockLevel: 7, feature: TraitEntry(title: "代友承伤", sourceTag: "慈航庇护誓", detail: "当 10 尺内友军受伤时，用反应将伤害全额转由自身承受。")),
                        SubclassFeatureMilestone(unlockLevel: 15, feature: TraitEntry(title: "永固庇护", sourceTag: "慈航庇护誓", detail: "半血以下每回合开始恢复 1d6+半数等级 HP。")),
                        SubclassFeatureMilestone(unlockLevel: 20, feature: TraitEntry(title: "星港和平使", sourceTag: "慈航庇护誓", detail: "全抗一切伤害并反弹一半近战打击给攻击者。"))
                    ]
                )
            ],
            progressionTable: ArchetypeProgressionHelper.buildTable(
                spellcasting: .half,
                subclassUnlockLevel: 3,
                resourceProgression: { $0 * 5 },
                levelFeatures: [
                    1: [
                        TraitEntry(title: "晨钟圣疗", sourceTag: "职业核心", detail: "拥有容量为 等级×5 的圣疗生命池，触碰可按需分配治疗或花费 5 点解毒祛病。"),
                        TraitEntry(title: "灵眸辨邪", sourceTag: "职业核心", detail: "感知 60 尺内隐藏的异界气息与受诅咒圣物。")
                    ],
                    2: [
                        TraitEntry(title: "圣钟惩戒", sourceTag: "战斗爆发", detail: "近战命中时可消耗一枚法术位迸发光耀爆炸，额外造成 2d8（高阶至 5d8）光耀伤害。"),
                        TraitEntry(title: "战法唤醒", sourceTag: "施法阶梯", detail: "掌握 1 环圣誓神术与战斗风格。")
                    ],
                    5: [TraitEntry(title: "二连圣剑打击", sourceTag: "武艺进阶", detail: "攻击动作可发动两次打击。")],
                    6: [TraitEntry(title: "守护圣钟灵光", sourceTag: "团队核心", detail: "你与 10 尺内所有友军的全部豁免检定额外加上你的魅力调整值（至少 +1）。")],
                    10: [TraitEntry(title: "勇毅光环", sourceTag: "团队核心", detail: "10 尺内友军免疫恐慌。")],
                    11: [TraitEntry(title: "常驻光耀锋刃", sourceTag: "神圣进阶", detail: "每次近战武器命中自动附带 1d8 光耀伤害。")],
                    14: [TraitEntry(title: "涤净之触", sourceTag: "神圣进阶", detail: "触碰可立即驱散队友身上的法术效果（每日魅力调整值次）。")],
                    20: [TraitEntry(title: "圣誓终极化身", sourceTag: "终极蜕变", detail: "触发所属誓约的终极光环变身，执掌战场秩序。")]
                ]
            )
        ),

        // 6. 荒原猎星者
        ArchetypeClassBlueprint(
            id: "tpl.wilds_warden",
            title: "荒原猎星者",
            englishSubtitle: "Wilds Warden",
            tagline: "驰骋霜原与迷雾海域、兼备长弓精准狙击与自然半施法的游猎向导",
            preferredRuleset: .classicFantasy,
            ancestrySuggestion: "林渊巡界族",
            hitDie: .d10,
            baseHPAtLevel1: 12,
            baseDefenseAtLevel1: 15,
            defaultInitiativeBonus: 3,
            baseSpeed: 30,
            sigil: .crescentMoon,
            accentHex: "#3D8B74",
            shieldStyle: .kite,
            primaryAttributeKeys: ["DEX", "WIS"],
            savingThrowKeys: ["STR", "DEX"],
            armorProficiencies: ["轻甲", "中甲", "盾牌"],
            weaponProficiencies: ["简易兵器", "军用全部兵器"],
            toolProficiencies: ["测绘师等高线仪具", "采药师干燥皮囊"],
            languages: ["通用语", "荒野兽语"],
            recommendedSkillNames: ["生存 / 追踪", "自然 / 地理", "察觉 / 警觉", "潜行 / 灵巧", "驯兽 / 驾驭"],
            skillChoiceQuota: 3,
            classResource: ClassResourceDefinition(
                name: "猎印追踪",
                recoveryCadence: "长休恢复全额",
                summary: "激活无需专注的猎印追踪或自然遮蔽步，在野外提供团队后勤保障。"
            ),
            spellcastingKind: .half,
            castingAttributeKey: "WIS",
            starterEquipmentIds: [
                "eq.wpn.wind_longbow",
                "eq.wpn.scimitar_wave",
                "eq.arm.leather_jerkin",
                "eq.foc.wilds_totem",
                "eq.tool.navigator_compass",
                "eq.gear.explorer_pack"
            ],
            starterEquipmentSummary: "长风猎星弓、浪涌弯刀、柔韧海兽皮甲、林渊雕骨星图符、双轴水银罗盘。",
            starterSpellIds: [
                "sp.c1.hunter_star_mark",
                "sp.c1.fog_veil",
                "sp.c1.sanctum_cure",
                "sp.c2.shadow_pass_veil",
                "sp.c2.lesser_dawn_cleanse"
            ],
            subclassUnlockLevel: 3,
            subclasses: [
                SubclassOption(
                    id: "sub.wilds_warden.frost_stalker",
                    title: "霜原斥候",
                    tagline: "在黑暗视觉盲区内隐身并首轮爆发连射的夜幕猎手",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "夜幕先驱", sourceTag: "霜原斥候", detail: "先攻加值额外加上感知调整值，首轮多一次带 1d8 增伤的攻击。")),
                        SubclassFeatureMilestone(unlockLevel: 7, feature: TraitEntry(title: "寒钢心志", sourceTag: "霜原斥候", detail: "获得感知豁免熟练。")),
                        SubclassFeatureMilestone(unlockLevel: 11, feature: TraitEntry(title: "星矢连珠", sourceTag: "霜原斥候", detail: "每回合若一次攻击未命中，可立即免费补射一箭。")),
                        SubclassFeatureMilestone(unlockLevel: 15, feature: TraitEntry(title: "幽暗闪避", sourceTag: "霜原斥候", detail: "反应令敌方针对你的攻击陷入劣势。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.wilds_warden.whaler_hunter",
                    title: "雾海捕鲸手",
                    tagline: "专猎大型海兽与巨怪的巨物杀手",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "巨物猎杀", sourceTag: "雾海捕鲸手", detail: "每回合一次，对已受伤的目标额外造成 1d8 武器伤害。")),
                        SubclassFeatureMilestone(unlockLevel: 7, feature: TraitEntry(title: "海怪规避", sourceTag: "雾海捕鲸手", detail: "大型及以上敌人的连击在命中第一下后，后续攻击你 AC +4。")),
                        SubclassFeatureMilestone(unlockLevel: 11, feature: TraitEntry(title: "矢雨倾盆", sourceTag: "雾海捕鲸手", detail: "一次动作齐射覆盖目标点半径 10 尺内的所有敌人。")),
                        SubclassFeatureMilestone(unlockLevel: 15, feature: TraitEntry(title: "波涛卸力", sourceTag: "雾海捕鲸手", detail: "反应使所受单次伤害减半。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.wilds_warden.grove_warden",
                    title: "林渊共生者",
                    tagline: "与星海飞禽或林狼建立灵魂契约的双单位协战专家",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "星兽伙伴", sourceTag: "林渊共生者", detail: "召唤一只可听从附赠动作指令协同作战的荒野灵兽。")),
                        SubclassFeatureMilestone(unlockLevel: 7, feature: TraitEntry(title: "兽爪附魔", sourceTag: "林渊共生者", detail: "灵兽的爪牙视为魔法武器并可执行疾走撤离。")),
                        SubclassFeatureMilestone(unlockLevel: 11, feature: TraitEntry(title: "双兽合击", sourceTag: "林渊共生者", detail: "下达指令时灵兽可连续发动两次攻击。")),
                        SubclassFeatureMilestone(unlockLevel: 15, feature: TraitEntry(title: "法术共享", sourceTag: "林渊共生者", detail: "施放指定自身的增益法术时可同时生效于灵兽。"))
                    ]
                )
            ],
            progressionTable: ArchetypeProgressionHelper.buildTable(
                spellcasting: .half,
                subclassUnlockLevel: 3,
                resourceProgression: { max(2, 1 + ($0 + 3) / 4) },
                levelFeatures: [
                    1: [
                        TraitEntry(title: "宿敌档案 · 向导", sourceTag: "职业核心", detail: "在熟悉地形中行军永不迷失，获得一项技能熟练翻倍（专精）。"),
                        TraitEntry(title: "无痕游猎", sourceTag: "职业核心", detail: "可在野外搜集供全队 6 人享用的淡水与补给。")
                    ],
                    2: [TraitEntry(title: "自然战法唤醒", sourceTag: "施法阶梯", detail: "获得弓术/双武器战斗风格与 1 环自然神术。")],
                    5: [TraitEntry(title: "二连齐射", sourceTag: "武艺进阶", detail: "单次攻击动作可进行两次远程或近战打击。")],
                    8: [TraitEntry(title: "荒野漫步", sourceTag: "机动秘技", detail: "穿越非魔法棘刺、礁石等困难地形不消耗额外移动力。")],
                    14: [TraitEntry(title: "影林隐遁", sourceTag: "潜行核心", detail: "可用附赠动作直接执行躲藏，且非魔法手段无法追踪你的足迹。")],
                    20: [TraitEntry(title: "荒原星狩宗师", sourceTag: "终极蜕变", detail: "每回合一次，将感知调整值直接加至对宿敌的攻击命中或伤害中。")]
                ]
            )
        ),

        // 7. 秘弦吟游者
        ArchetypeClassBlueprint(
            id: "tpl.chord_cantor",
            title: "秘弦吟游者",
            englishSubtitle: "Chord Cantor",
            tagline: "拨动共鸣星弦鼓舞盟友、擅长控制心灵与全域辅助的魅力全施法者",
            preferredRuleset: .classicFantasy,
            ancestrySuggestion: "群岛歌咏者",
            hitDie: .d8,
            baseHPAtLevel1: 10,
            baseDefenseAtLevel1: 14,
            defaultInitiativeBonus: 2,
            baseSpeed: 30,
            sigil: .crescentMoon,
            accentHex: "#9BA9C4",
            shieldStyle: .laurelCrest,
            primaryAttributeKeys: ["CHA", "DEX"],
            savingThrowKeys: ["DEX", "CHA"],
            armorProficiencies: ["轻甲"],
            weaponProficiencies: ["简易兵器", "手弩", "风帆细剑", "短剑"],
            toolProficiencies: ["十弦旅人风琴", "外交官火漆印章匣", "铜管战信号角"],
            languages: ["通用语", "精灵诗韵语", "群岛海商语"],
            recommendedSkillNames: ["表演 / 奏乐", "说服 / 交涉", "欺瞒 / 套话", "洞察 / 察言", "历史 / 逸闻"],
            skillChoiceQuota: 3,
            classResource: ClassResourceDefinition(
                name: "共鸣灵感",
                recoveryCadence: "5 级起短休恢复，1~4 级长休恢复",
                summary: "将共鸣骰（d6 升至 d12）赠予 60 尺内友军，加值于攻击、检定或豁免。"
            ),
            spellcastingKind: .full,
            castingAttributeKey: "CHA",
            starterEquipmentIds: [
                "eq.wpn.duelist_rapier",
                "eq.wpn.iron_dagger",
                "eq.arm.leather_jerkin",
                "eq.tool.ten_string_lyre",
                "eq.tool.disguise_case",
                "eq.gear.traveler_cloak"
            ],
            starterEquipmentSummary: "风帆细剑、渡鸦短匕、柔韧海兽皮甲、十弦旅人风琴、千面易容皮匣、旅行斗篷。",
            starterSpellIds: [
                "sp.c0.mocking_chord",
                "sp.c0.ether_hand",
                "sp.c0.mirage_whisper",
                "sp.c1.tide_healing_dew",
                "sp.c1.comprehend_glyphs",
                "sp.c1.feather_anchor"
            ],
            subclassUnlockLevel: 3,
            subclasses: [
                SubclassOption(
                    id: "sub.chord_cantor.sea_lore",
                    title: "海歌叙事院",
                    tagline: "掌握额外三项专精技能并偷学跨界法术的全能导师",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "切音讥讽", sourceTag: "海歌叙事院", detail: "消耗 1 点灵感以反应削减敌人的攻击命中或伤害掷骰。")),
                        SubclassFeatureMilestone(unlockLevel: 6, feature: TraitEntry(title: "跨界秘曲", sourceTag: "海歌叙事院", detail: "从任意职业法术表中提前习得两道秘传法术。")),
                        SubclassFeatureMilestone(unlockLevel: 14, feature: TraitEntry(title: "全知即兴", sourceTag: "海歌叙事院", detail: "进行任何属性检定时也可投掷一枚自己的灵感骰加入结果。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.chord_cantor.brass_drum",
                    title: "铜管战鼓院",
                    tagline: "穿中甲持细剑、兼具二连击与群体战歌激励的战场统帅",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "战鼓武装", sourceTag: "铜管战鼓院", detail: "额外获得中甲、盾牌与军用兵器熟练；灵感骰可加至同伴伤害或临时 AC。")),
                        SubclassFeatureMilestone(unlockLevel: 6, feature: TraitEntry(title: "战歌二连斩", sourceTag: "铜管战鼓院", detail: "攻击动作可发动两次武器打击。")),
                        SubclassFeatureMilestone(unlockLevel: 14, feature: TraitEntry(title: "战律协奏", sourceTag: "铜管战鼓院", detail: "施放动作法术的同时可用附赠动作劈砍一剑。"))
                    ]
                ),
                SubclassOption(
                    id: "sub.chord_cantor.whisper_troupe",
                    title: "密语剧团院",
                    tagline: "在交谈中植入潜意识恐惧并掠夺他人面容的暗幕歌者",
                    milestones: [
                        SubclassFeatureMilestone(unlockLevel: 3, feature: TraitEntry(title: "毒舌刺刃", sourceTag: "密语剧团院", detail: "消耗灵感令武器打击附加 2d6 心灵剧痛伤害。")),
                        SubclassFeatureMilestone(unlockLevel: 6, feature: TraitEntry(title: "魂影披风", sourceTag: "密语剧团院", detail: "从刚倒下人物身上汲取影子，伪装其容貌与记忆片段 1 小时。")),
                        SubclassFeatureMilestone(unlockLevel: 14, feature: TraitEntry(title: "暗言支配", sourceTag: "密语剧团院", detail: "低语即可令目标在 8 小时内误信你的要求。"))
                    ]
                )
            ],
            progressionTable: ArchetypeProgressionHelper.buildTable(
                spellcasting: .full,
                subclassUnlockLevel: 3,
                resourceProgression: { _ in 4 },
                levelFeatures: [
                    1: [
                        TraitEntry(title: "星弦共鸣灵感", sourceTag: "职业核心", detail: "附赠动作向 60 尺内友军赋予一枚灵感骰（1 级 d6，15 级升至 d12）。"),
                        TraitEntry(title: "多艺才华", sourceTag: "职业核心", detail: "未熟练的所有属性检定与先攻自动加上半数熟练加值。")
                    ],
                    2: [TraitEntry(title: "休整小调", sourceTag: "团队辅助", detail: "短休消耗生命骰时，全队所有友军额外多回复 1d6（高阶至 1d12）HP。")],
                    5: [TraitEntry(title: "泉涌灵感", sourceTag: "资源强化", detail: "短休即可回满全部共鸣灵感骰。")],
                    10: [TraitEntry(title: "万象秘闻拾遗", sourceTag: "法术突破", detail: "自由跨职业学习两道任意学派与环阶的法术（14/18 级再增）。")],
                    20: [TraitEntry(title: "永恒共鸣", sourceTag: "终极蜕变", detail: "投掷先攻时若灵感已空，立即免费恢复 1 点共鸣灵感。")]
                ]
            )
        )
    ]
}
