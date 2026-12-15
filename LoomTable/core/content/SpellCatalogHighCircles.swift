//
//  SpellCatalogHighCircles.swift
//  LoomTable
//
//  【职责说明】：收录「织局 LoomTable」4 环至 9 环中高阶原创法术条目，并聚合 `SpellCatalog` 统一目录。
//  【设计模式】：静态目录注册表 + 外观聚合目录。
//  【设计原则】：遵循单一职责原则 (SRP) 与版权原创红线。
//

import Foundation

/// 【职责说明】：4~9 环高阶奥术、神术与契约法术库。
/// 【设计模式】：静态目录。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum SpellCatalogHighCircles {

    public static let spells: [SpellBlueprint] = [
        // MARK: - 4 环法术（9 个）
        SpellBlueprint(
            id: "sp.c4.astral_gate_step",
            name: "星门折跃",
            circle: 4,
            school: .conjuration,
            rangeText: "500 尺",
            componentsText: "言语",
            effectTag: "远距携带传送",
            summary: "撕开一道短暂的星界门扉，将你与一名自愿同行者传送至 500 尺内记忆或视野中的位置。",
            archetypeIds: ["tpl.star_scholar", "tpl.chord_cantor", "tpl.abyss_pactmaker"]
        ),
        SpellBlueprint(
            id: "sp.c4.obsidian_resilience",
            name: "黑曜护盾术",
            circle: 4,
            school: .abjuration,
            rangeText: "触及",
            durationText: "专注，至多 1 小时",
            requiresConcentration: true,
            effectTag: "全物理抗性",
            summary: "令受术者皮肤泛起冷硬石质微光，对非魔法钝击、穿刺、挥砍伤害具备全面抗性。",
            archetypeIds: ["tpl.star_scholar", "tpl.wilds_warden", "tpl.alchemical_savant", "tpl.clockwork_artisan"]
        ),
        SpellBlueprint(
            id: "sp.c4.banish_extrusion",
            name: "星界放逐",
            circle: 4,
            school: .abjuration,
            rangeText: "60 尺",
            durationText: "专注，至多 1 分钟",
            requiresConcentration: true,
            effectTag: "强控移出战局",
            summary: "试图将一名生物放逐至无害的星海夹层，魅力豁免失败后对方暂时从战场消失。",
            upcastRuleText: "每高一环可额外放逐 1 名目标。",
            archetypeIds: ["tpl.dawn_cleric", "tpl.bell_paladin", "tpl.star_scholar", "tpl.abyss_pactmaker"]
        ),
        SpellBlueprint(
            id: "sp.c4.greater_veil_shadow",
            name: "高等虚影隐形",
            circle: 4,
            school: .illusion,
            rangeText: "触及",
            durationText: "专注，至多 1 分钟",
            requiresConcentration: true,
            effectTag: "攻击不破隐形",
            summary: "受术者完全隐形且不会因发动攻击或施放法术而显形。",
            archetypeIds: ["tpl.star_scholar", "tpl.chord_cantor"]
        ),
        SpellBlueprint(
            id: "sp.c4.ember_wall_barrier",
            name: "熔炉火幕墙",
            circle: 4,
            school: .evocation,
            rangeText: "120 尺",
            durationText: "专注，至多 1 分钟",
            requiresConcentration: true,
            baseDiceExpression: "5d8",
            effectTag: "地形封锁",
            summary: "立起一道 60 尺长或环形烈焰高墙阻断视线与通路，穿越或靠近面侧将受到 5d8 火焰伤害。",
            upcastRuleText: "每高一环火墙伤害增加 1d8。",
            upcastDicePerCircle: "1d8",
            archetypeIds: ["tpl.star_scholar", "tpl.dawn_cleric"]
        ),
        SpellBlueprint(
            id: "sp.c4.death_anchor_ward",
            name: "定魂免死铭",
            circle: 4,
            school: .abjuration,
            rangeText: "触及",
            durationText: "8 小时",
            effectTag: "保命护符",
            summary: "在友军心脏刻下金色守护符文：当其第一次因伤害降至 0 HP 时，改为保留 1 点生命值而不倒下。",
            archetypeIds: ["tpl.dawn_cleric", "tpl.bell_paladin"]
        ),
        SpellBlueprint(
            id: "sp.c4.polymorph_shape",
            name: "万象形变术",
            circle: 4,
            school: .transmutation,
            rangeText: "60 尺",
            durationText: "专注，至多 1 小时",
            requiresConcentration: true,
            effectTag: "化身巨兽",
            summary: "将一名生物转化为你曾见过的野兽形态，并继承该野兽的独立生命值池直到归零或解除。",
            archetypeIds: ["tpl.star_scholar", "tpl.chord_cantor"]
        ),
        SpellBlueprint(
            id: "sp.c4.liberty_stride",
            name: "无拘星行",
            circle: 4,
            school: .abjuration,
            rangeText: "触及",
            durationText: "1 小时",
            effectTag: "免疫束缚麻痹",
            summary: "令目标免疫麻痹、束缚、困难地形减速与水下战斗惩罚。",
            archetypeIds: ["tpl.dawn_cleric", "tpl.wilds_warden", "tpl.chord_cantor", "tpl.alchemical_savant"]
        ),
        SpellBlueprint(
            id: "sp.c4.psychic_rift",
            name: "灵识崩解啸",
            circle: 4,
            school: .enchantment,
            rangeText: "150 尺",
            baseDiceExpression: "4d6",
            effectTag: "智力豁免控制",
            summary: "在目标脑海中引爆思维裂隙，智力豁免失败承受 4d6 心灵伤害且一分钟内反应动作受限。",
            upcastRuleText: "每高一环可额外选定 1 名彼此 30 尺内的目标。",
            archetypeIds: ["tpl.star_scholar", "tpl.chord_cantor", "tpl.abyss_pactmaker"]
        ),

        // MARK: - 5 环法术（9 个）
        SpellBlueprint(
            id: "sp.c5.force_wall_cage",
            name: "星晶力场壁",
            circle: 5,
            school: .evocation,
            rangeText: "120 尺",
            durationText: "专注，至多 10 分钟",
            requiresConcentration: true,
            effectTag: "不可摧毁屏障",
            summary: "构造多达十块 10×10 尺的透明力场板桥、穹顶或高墙，免疫物理攻击与绝大多数法术穿透。",
            archetypeIds: ["tpl.star_scholar", "tpl.clockwork_artisan"]
        ),
        SpellBlueprint(
            id: "sp.c5.mass_dawn_balm",
            name: "群体圣钟愈合",
            circle: 5,
            school: .evocation,
            rangeText: "60 尺",
            baseDiceExpression: "3d8",
            effectTag: "群体大治疗",
            summary: "高空响起共鸣金钟，至多六名友军同时恢复 3d8 + 施法调整值点生命值。",
            upcastRuleText: "每高一环额外恢复 1d8 点生命值。",
            upcastDicePerCircle: "1d8",
            archetypeIds: ["tpl.dawn_cleric", "tpl.chord_cantor"]
        ),
        SpellBlueprint(
            id: "sp.c5.greater_cleanse_miracle",
            name: "高等涤罪圣印",
            circle: 5,
            school: .abjuration,
            rangeText: "触及",
            componentsText: "言语、姿势、100金星晶尘",
            effectTag: "破除石化诅咒",
            summary: "彻底解除石化、魅惑、诅咒、最大生命值削减以及一阶力竭状态。",
            archetypeIds: ["tpl.dawn_cleric", "tpl.bell_paladin", "tpl.chord_cantor", "tpl.alchemical_savant"]
        ),
        SpellBlueprint(
            id: "sp.c5.synaptic_overload",
            name: "星海神经震荡",
            circle: 5,
            school: .enchantment,
            rangeText: "120 尺",
            baseDiceExpression: "8d6",
            effectTag: "20尺半径心灵爆裂",
            summary: "20 尺半径内的所有生物智力豁免失败承受 8d6 心灵伤害并陷入思维泥沼（攻击与专注检定减 1d6）。",
            archetypeIds: ["tpl.star_scholar", "tpl.chord_cantor", "tpl.abyss_pactmaker"]
        ),
        SpellBlueprint(
            id: "sp.c5.steel_wind_flash",
            name: "星风瞬斩阵",
            circle: 5,
            school: .conjuration,
            rangeText: "30 尺",
            baseDiceExpression: "6d10",
            effectTag: "五连瞬步斩击",
            summary: "手执武器瞬移掠过至多五名敌人身旁，每次近战法术攻击命中皆造成 6d10 力场伤害。",
            archetypeIds: ["tpl.star_scholar", "tpl.wilds_warden"]
        ),
        SpellBlueprint(
            id: "sp.c5.cone_abyss_frost",
            name: "凛冬星霜锥",
            circle: 5,
            school: .evocation,
            rangeText: "自身（60 尺锥形）",
            baseDiceExpression: "8d8",
            effectTag: "大范围极寒",
            summary: "喷涌出 60 尺锥形极寒星霜风暴，体质豁免失败受到 8d8 冷冻伤害，被击杀者冻结为晶雕。",
            upcastRuleText: "每高一环伤害增加 1d8。",
            upcastDicePerCircle: "1d8",
            archetypeIds: ["tpl.star_scholar"]
        ),
        SpellBlueprint(
            id: "sp.c5.animate_brass_army",
            name: "唤灵铁械群",
            circle: 5,
            school: .transmutation,
            rangeText: "120 尺",
            durationText: "专注，至多 1 分钟",
            requiresConcentration: true,
            baseDiceExpression: "10d4",
            effectTag: "操控十件器物",
            summary: "令至多十枚硬币或黄铜构件凌空悬浮并协同突刺攻击，适合集火破除敌人专注。",
            archetypeIds: ["tpl.star_scholar", "tpl.chord_cantor", "tpl.clockwork_artisan"]
        ),
        SpellBlueprint(
            id: "sp.c5.scrying_observatory",
            name: "星盘千里镜",
            circle: 5,
            school: .astromancy,
            castingTime: "10 分钟",
            rangeText: "自身",
            durationText: "专注，至多 10 分钟",
            requiresConcentration: true,
            effectTag: "跨界窥视",
            summary: "借由水银镜面或星盘观测同一位面上的已知人物或地点，获得对方实时的视觉与听觉信息。",
            archetypeIds: ["tpl.star_scholar", "tpl.dawn_cleric", "tpl.chord_cantor", "tpl.abyss_pactmaker"]
        ),
        SpellBlueprint(
            id: "sp.c5.holy_beacon_strike",
            name: "誓钟降罪光柱",
            circle: 5,
            school: .evocation,
            rangeText: "60 尺",
            baseDiceExpression: "8d6",
            effectTag: "4d6火 + 4d6光耀",
            summary: "自云端劈下一道粗 10 尺、高 40 尺的炽圣天柱，范围内敌人敏捷豁免失败同时承受火焰与光耀重击。",
            upcastRuleText: "每高一环增加 1d6 光耀或火焰伤害。",
            upcastDicePerCircle: "1d6",
            archetypeIds: ["tpl.dawn_cleric", "tpl.bell_paladin"]
        ),

        // MARK: - 6 环法术（6 个）
        SpellBlueprint(
            id: "sp.c6.chain_starlight",
            name: "连锁星雷阵",
            circle: 6,
            school: .evocation,
            rangeText: "150 尺",
            baseDiceExpression: "10d8",
            effectTag: "四目标跳电",
            summary: "向主目标轰出一道星雷并向周围三名 30 尺内敌人跳射，敏捷豁免失败承受 10d8 闪电伤害。",
            upcastRuleText: "每高一环多跳射 1 个额外目标。",
            archetypeIds: ["tpl.star_scholar"]
        ),
        SpellBlueprint(
            id: "sp.c6.disintegrate_ray",
            name: "星尘解离射线",
            circle: 6,
            school: .transmutation,
            rangeText: "60 尺",
            baseDiceExpression: "10d6+40",
            effectTag: "单体极致解离",
            summary: "射出一道翠绿解体光束，目标敏捷豁免失败承受 10d6+40 力场伤害；可瞬间瓦解力场墙或将其化为尘埃。",
            upcastRuleText: "每高一环伤害增加 3d6。",
            upcastDicePerCircle: "3d6",
            archetypeIds: ["tpl.star_scholar"]
        ),
        SpellBlueprint(
            id: "sp.c6.dawn_full_heal",
            name: "圣钟倾泻愈合",
            circle: 6,
            school: .evocation,
            rangeText: "60 尺",
            baseDiceExpression: "70",
            effectTag: "定点70HP大疗",
            summary: "海量晨曦圣辉注入指定友军，立即恢复 70 点生命值并消除目盲、耳聋与一切常规疾病。",
            upcastRuleText: "每高一环额外恢复 10 点生命值。",
            archetypeIds: ["tpl.dawn_cleric"]
        ),
        SpellBlueprint(
            id: "sp.c6.heroes_harbor_feast",
            name: "星港英雄盛宴",
            circle: 6,
            school: .conjuration,
            castingTime: "10 分钟",
            rangeText: "30 尺",
            componentsText: "言语、姿势、1000金镶玉杯",
            effectTag: "全队免疫恐惧毒素",
            summary: "至多十二名同伴共享丰盛星宴，24 小时内免疫毒素与恐慌、感知豁免优势、最大生命提升 2d10。",
            archetypeIds: ["tpl.dawn_cleric", "tpl.chord_cantor"]
        ),
        SpellBlueprint(
            id: "sp.c6.true_seeing_lens",
            name: "真视星瞳",
            circle: 6,
            school: .astromancy,
            rangeText: "触及",
            durationText: "1 小时",
            effectTag: "破除一切幻象隐形",
            summary: "赋予目标 120 尺真实视觉，看穿黑暗、幻象、隐形与变形者真实面貌。",
            archetypeIds: ["tpl.star_scholar", "tpl.dawn_cleric", "tpl.chord_cantor", "tpl.abyss_pactmaker"]
        ),
        SpellBlueprint(
            id: "sp.c6.globe_star_immunity",
            name: "星轨绝对结界",
            circle: 6,
            school: .abjuration,
            rangeText: "自身（10 尺球体）",
            durationText: "专注，至多 1 分钟",
            requiresConcentration: true,
            effectTag: "免疫5环及以下法术",
            summary: "自身周围 10 尺升起半透明星穹护罩，外部施放的 5 环及以下法术皆无法穿透。",
            upcastRuleText: "每高一环可阻隔的法术上限提升 1 环。",
            archetypeIds: ["tpl.star_scholar"]
        ),

        // MARK: - 7 环法术（5 个）
        SpellBlueprint(
            id: "sp.c7.astral_teleport",
            name: "跨海星轨传送",
            circle: 7,
            school: .conjuration,
            rangeText: "10 尺",
            componentsText: "言语",
            effectTag: "百里瞬间转移",
            summary: "将你与至多八名自愿同伴瞬间传送至同一位面上的熟悉地点、传送符阵或携带信标之处。",
            archetypeIds: ["tpl.star_scholar", "tpl.chord_cantor"]
        ),
        SpellBlueprint(
            id: "sp.c7.force_clock_cage",
            name: "永恒星钟囚笼",
            circle: 7,
            school: .evocation,
            rangeText: "100 尺",
            durationText: "1 小时",
            effectTag: "无需专注禁锢",
            summary: "用隐形且不可摧毁的力场编织出 20 尺牢笼或密闭立方体囚禁敌方首领，对方无法通过普通方式离开。",
            archetypeIds: ["tpl.star_scholar", "tpl.chord_cantor", "tpl.abyss_pactmaker"]
        ),
        SpellBlueprint(
            id: "sp.c7.prismatic_beacon_spray",
            name: "七色灯塔炫光",
            circle: 7,
            school: .evocation,
            rangeText: "自身（60 尺锥形）",
            baseDiceExpression: "10d6",
            effectTag: "随机七重元素爆裂",
            summary: "60 尺锥形散射七色星芒，范围内目标依据随机色光承受 10d6 火焰/强酸/闪电/毒素/冷冻或石化放逐效果。",
            archetypeIds: ["tpl.star_scholar", "tpl.chord_cantor"]
        ),
        SpellBlueprint(
            id: "sp.c7.crown_star_meteors",
            name: "星冠连射阵",
            circle: 7,
            school: .evocation,
            rangeText: "自身",
            durationText: "1 小时",
            baseDiceExpression: "4d12",
            effectTag: "七枚环绕光耀星辰",
            summary: "头顶浮现七枚炽亮星辰，每回合可用附赠动作掷出一枚对 120 尺内目标造成 4d12 光耀伤害。",
            archetypeIds: ["tpl.star_scholar", "tpl.abyss_pactmaker"]
        ),
        SpellBlueprint(
            id: "sp.c7.miracle_regenerate",
            name: "潮汐再生圣祝",
            circle: 7,
            school: .transmutation,
            castingTime: "1 分钟",
            rangeText: "触及",
            durationText: "1 小时",
            baseDiceExpression: "4d8+15",
            effectTag: "每轮回血+断肢重生",
            summary: "立即回复 4d8+15 生命值并在随后 1 小时内每回合自动恢复 1 点生命，两分钟内重生残缺肢体。",
            archetypeIds: ["tpl.dawn_cleric", "tpl.chord_cantor"]
        ),

        // MARK: - 8 环法术（4 个）
        SpellBlueprint(
            id: "sp.c8.sunburst_dawn_flare",
            name: "破晓日冕耀斑",
            circle: 8,
            school: .evocation,
            rangeText: "150 尺",
            baseDiceExpression: "12d6",
            effectTag: "60尺日光+致盲",
            summary: "在 60 尺半径内爆发出足以驱散一切黑暗魔法的烈日耀斑，体质豁免失败承受 12d6 光耀伤害并目盲一分钟。",
            archetypeIds: ["tpl.star_scholar", "tpl.dawn_cleric"]
        ),
        SpellBlueprint(
            id: "sp.c8.mind_fortress_blank",
            name: "心智星穹护壁",
            circle: 8,
            school: .abjuration,
            rangeText: "触及",
            durationText: "24 小时",
            effectTag: "免疫心灵与窥探",
            summary: "全天免疫心灵伤害、魅惑、情绪读取与一切预言探知魔法。",
            archetypeIds: ["tpl.star_scholar", "tpl.chord_cantor"]
        ),
        SpellBlueprint(
            id: "sp.c8.abyssal_maze_lock",
            name: "星图迷宫囚界",
            circle: 8,
            school: .conjuration,
            rangeText: "60 尺",
            durationText: "专注，至多 10 分钟",
            requiresConcentration: true,
            effectTag: "无豁免强行关入迷宫",
            summary: "无视常规豁免直接将一名敌人送入浩瀚星图迷宫半位面，对方必须成功通过 DC 20 智力检定方能脱困。",
            archetypeIds: ["tpl.star_scholar"]
        ),
        SpellBlueprint(
            id: "sp.c8.holy_beacon_aura",
            name: "圣钟无上光环",
            circle: 8,
            school: .abjuration,
            rangeText: "自身",
            durationText: "专注，至多 1 分钟",
            requiresConcentration: true,
            effectTag: "全队豁免优势+敌方劣势",
            summary: "半径 30 尺内友军获得所有豁免检定优势，敌对攻击承受劣势，近战击中光环者可能陷入目盲。",
            archetypeIds: ["tpl.dawn_cleric"]
        ),

        // MARK: - 9 环法术（5 个）
        SpellBlueprint(
            id: "sp.c9.meteor_starfall",
            name: "群星坠落天罚",
            circle: 9,
            school: .evocation,
            rangeText: "1 里",
            baseDiceExpression: "40d6",
            effectTag: "四枚40尺陨星轰击",
            summary: "自天穹引落四颗炽焰星陨轰击四处半径 40 尺区域，造成合计 20d6 火焰与 20d6 钝击毁灭性打击。",
            archetypeIds: ["tpl.star_scholar"]
        ),
        SpellBlueprint(
            id: "sp.c9.astral_wish_loom",
            name: "织局终极祈愿",
            circle: 9,
            school: .conjuration,
            rangeText: "自身",
            componentsText: "言语",
            effectTag: "改写现实法则",
            summary: "以纯粹星轨编织之力直接重塑现实：可无代价复现任意 8 环及以下法术，或请求主持人裁定改写世界因果。",
            archetypeIds: ["tpl.star_scholar", "tpl.chord_cantor"]
        ),
        SpellBlueprint(
            id: "sp.c9.mass_dawn_resurrection",
            name: "全团圣愈辉光",
            circle: 9,
            school: .evocation,
            rangeText: "60 尺",
            baseDiceExpression: "700",
            effectTag: "战局全员回满",
            summary: "一道温暖晨光扫过战场，在你指定的所有友军之间共分配至多 700 点生命治疗，并消除一切魅惑恐慌目盲失聪。",
            archetypeIds: ["tpl.dawn_cleric"]
        ),
        SpellBlueprint(
            id: "sp.c9.foresight_astrolabe",
            name: "全知先见星眸",
            circle: 9,
            school: .astromancy,
            castingTime: "1 分钟",
            rangeText: "触及",
            durationText: "8 小时",
            effectTag: "8小时全检定优势",
            summary: "赋予目标对未来数秒的精准预知：无法被突袭，且所有攻击检定、属性检定与豁免检定获得优势，敌人攻击均处于劣势。",
            archetypeIds: ["tpl.star_scholar", "tpl.chord_cantor", "tpl.abyss_pactmaker"]
        ),
        SpellBlueprint(
            id: "sp.c9.time_clock_halt",
            name: "星钟时停诀",
            circle: 9,
            school: .transmutation,
            rangeText: "自身",
            componentsText: "言语",
            baseDiceExpression: "1d4+1",
            effectTag: "静止时空 2~5 轮",
            summary: "拨停时间齿轮使世界陷入凝固，你在他人的静止瞬间连续获得 1d4+1 个自由行动回合用于布阵与增益。",
            archetypeIds: ["tpl.star_scholar"]
        )
    ]
}

/// 【职责说明】：聚合全部 0~9 环原创法术，支持按 ID、环阶、学派与职业筛选。
/// 【设计模式】：外观聚合目录 (Catalog Facade)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与迪米特法则 (LoD)。
public enum SpellCatalog {
    public static let allSpells: [SpellBlueprint] =
        SpellCatalogLowCircles.spells +
        SpellCatalogHighCircles.spells +
        SpellCatalogExpanded.spells

    private static let byIdMap: [String: SpellBlueprint] = Dictionary(
        uniqueKeysWithValues: allSpells.map { ($0.id, $0) }
    )

    /// 【业务意图】：按法术唯一键查找法术蓝图。
    public static func spell(id: String) -> SpellBlueprint? {
        byIdMap[id]
    }

    /// 【业务意图】：筛选指定职业推荐或可习得的全部法术，按环阶与名称排序。
    public static func spells(forArchetypeId archetypeId: String?) -> [SpellBlueprint] {
        guard let archetypeId, !archetypeId.isEmpty else {
            return allSpells.sorted { ($0.circle, $0.name) < ($1.circle, $1.name) }
        }
        return allSpells
            .filter { $0.archetypeIds.contains(archetypeId) }
            .sorted { ($0.circle, $0.name) < ($1.circle, $1.name) }
    }

    /// 【业务意图】：从起始法术 ID 集合实例化初始法术书条目。
    public static func makeStarterSpells(fromIds ids: [String]) -> [CharacterSpellEntry] {
        ids.compactMap { spell(id: $0)?.makeSpellEntry(prepared: true) }
    }
}
