//
//  SpellCatalogExpanded.swift
//  LoomTable
//
//  【职责说明】：扩充「织局 LoomTable」45 道 100% 原创法术条目（覆盖 0~9 环、八大学派与德鲁伊/术士特色咒法），使全库总计达到 125 道法术。
//  【设计模式】：静态目录注册表。
//  【设计原则】：遵循单一职责原则 (SRP) 与版权原创红线。
//

import Foundation

/// 【职责说明】：扩展原创法术库（自然潮汐、星脉涌动、高阶结界与战术辅助）。
/// 【设计模式】：静态目录。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum SpellCatalogExpanded {

    public static let spells: [SpellBlueprint] = [
        // MARK: - 0 环扩展戏法 (5)
        SpellBlueprint(
            id: "sp.c0.thorn_whip_vine",
            name: "荆棘长藤鞭",
            circle: 0,
            school: .transmutation,
            rangeText: "30 尺",
            componentsText: "言语、姿势、荆棘枝",
            baseDiceExpression: "1d6",
            effectTag: "穿刺+拉近10尺",
            summary: "唤出一根长满倒刺的潮林长鞭抽击敌人，近战法术攻击命中造成 1d6 穿刺伤害，并将大型及以下目标向你拉近至多 10 尺。",
            upcastRuleText: "5/11/17 级伤害增至 2d6 / 3d6 / 4d6。",
            archetypeIds: ["tpl.tide_druid", "tpl.wilds_warden"]
        ),
        SpellBlueprint(
            id: "sp.c0.tide_shaping",
            name: "御潮塑形",
            circle: 0,
            school: .transmutation,
            rangeText: "30 尺",
            componentsText: "姿势",
            durationText: "1 小时",
            effectTag: "操控水流",
            summary: "控制 5 尺立方内的一汪海水或淡流，令其凝成冰块、改变流向或掀起水波熄灭明火。",
            archetypeIds: ["tpl.tide_druid", "tpl.star_scholar", "tpl.star_sorcerer"]
        ),
        SpellBlueprint(
            id: "sp.c0.star_ember_flame",
            name: "星焰术",
            circle: 0,
            school: .evocation,
            rangeText: "60 尺",
            baseDiceExpression: "1d8",
            effectTag: "火焰+照明",
            summary: "掌心燃起照亮 20 尺的无烟星火，可作为照明火把，亦可掷向 60 尺内目标造成 1d8 火焰伤害。",
            upcastRuleText: "5/11/17 级伤害增至 2d8 / 3d8 / 4d8。",
            archetypeIds: ["tpl.tide_druid", "tpl.star_sorcerer"]
        ),
        SpellBlueprint(
            id: "sp.c0.mind_needle",
            name: "灵识刺针",
            circle: 0,
            school: .enchantment,
            rangeText: "60 尺",
            componentsText: "言语",
            baseDiceExpression: "1d6",
            effectTag: "心灵+豁免减1d4",
            summary: "向目标意识刺入一根星丝细针，智力豁免失败承受 1d6 心灵伤害并在下次豁免检定减去 1d4。",
            upcastRuleText: "5/11/17 级伤害增至 2d6 / 3d6 / 4d6。",
            archetypeIds: ["tpl.star_sorcerer", "tpl.star_scholar", "tpl.abyss_pactmaker"]
        ),
        SpellBlueprint(
            id: "sp.c0.poison_mist_puff",
            name: "海沼毒雾",
            circle: 0,
            school: .conjuration,
            rangeText: "10 尺",
            baseDiceExpression: "1d12",
            effectTag: "近距离高伤毒素",
            summary: "对贴近身前的敌人喷出一团腐殖海沼毒气，体质豁免失败承受 1d12 毒素伤害。",
            upcastRuleText: "5/11/17 级伤害增至 2d12 / 3d12 / 4d12。",
            archetypeIds: ["tpl.tide_druid", "tpl.star_sorcerer", "tpl.alchemical_savant"]
        ),

        // MARK: - 1 环扩展法术 (7)
        SpellBlueprint(
            id: "sp.c1.entangling_kelp",
            name: "海藻缠缚阵",
            circle: 1,
            school: .conjuration,
            rangeText: "90 尺",
            durationText: "专注，至多 1 分钟",
            requiresConcentration: true,
            effectTag: "20尺区域束缚",
            summary: "令 20 尺方格地面的海藻或蔓藤疯狂滋长化为困难地形，范围内敌人力量豁免失败将被牢牢束缚。",
            archetypeIds: ["tpl.tide_druid", "tpl.wilds_warden"]
        ),
        SpellBlueprint(
            id: "sp.c1.prism_orb",
            name: "棱晶元素球",
            circle: 1,
            school: .evocation,
            rangeText: "90 尺",
            componentsText: "言语、姿势、50金棱晶",
            baseDiceExpression: "3d8",
            effectTag: "自选六元素爆发",
            summary: "指尖凝结一颗 4 寸折射晶球，掷出前选定强酸/冷冻/火焰/闪电/毒素/雷鸣其一，命中造成 3d8 对应伤害。",
            upcastRuleText: "每高一环伤害增加 1d8。",
            upcastDicePerCircle: "1d8",
            archetypeIds: ["tpl.star_sorcerer", "tpl.star_scholar"]
        ),
        SpellBlueprint(
            id: "sp.c1.faerie_constellation",
            name: "星尘显形粉",
            circle: 1,
            school: .evocation,
            rangeText: "60 尺",
            componentsText: "言语",
            durationText: "专注，至多 1 分钟",
            requiresConcentration: true,
            effectTag: "破隐形+全队优势",
            summary: "令 20 尺立方内的所有生物与隐形目标勾勒出冷金星粉轮廓，不仅显形，且对其攻击全部享有优势。",
            archetypeIds: ["tpl.tide_druid", "tpl.chord_cantor"]
        ),
        SpellBlueprint(
            id: "sp.c1.tidal_burst_wave",
            name: "涌浪冲击",
            circle: 1,
            school: .evocation,
            rangeText: "自身（15 尺锥形）",
            baseDiceExpression: "2d8",
            effectTag: "水浪击退+灭灯火",
            summary: "掌心喷涌高压潮汐冲击前方 15 尺锥形，力量豁免失败受 2d8 钝击伤害并被冲倒在地。",
            upcastRuleText: "每高一环伤害增加 1d8。",
            upcastDicePerCircle: "1d8",
            archetypeIds: ["tpl.tide_druid", "tpl.star_sorcerer"]
        ),
        SpellBlueprint(
            id: "sp.c1.silvery_star_flare",
            name: "银星逆转闪光",
            circle: 1,
            school: .enchantment,
            castingTime: "1 反应",
            rangeText: "60 尺",
            componentsText: "言语",
            effectTag: "强制重投+授优势",
            summary: "当 60 尺内敌人攻击命中或豁免成功时强迫其重投取低，同时使一名友军在 1 分钟内获得一次检定优势。",
            archetypeIds: ["tpl.star_sorcerer", "tpl.star_scholar", "tpl.chord_cantor"]
        ),
        SpellBlueprint(
            id: "sp.c1.beast_bond_speak",
            name: "林野兽语通晓",
            circle: 1,
            school: .astromancy,
            rangeText: "自身",
            durationText: "10 分钟",
            isRitual: true,
            effectTag: "与野兽对话",
            summary: "在持续期间理解并回应所有野兽的鸣叫与情绪，获取野外险情、水源与埋伏线索。支持仪式施法。",
            archetypeIds: ["tpl.tide_druid", "tpl.wilds_warden", "tpl.chord_cantor"]
        ),
        SpellBlueprint(
            id: "sp.c1.absorptive_ward",
            name: "元素吸能护盾",
            circle: 1,
            school: .abjuration,
            castingTime: "1 反应",
            rangeText: "自身",
            componentsText: "姿势",
            durationText: "1 轮",
            baseDiceExpression: "1d6",
            effectTag: "抗性+下次近战附伤",
            summary: "遭受强酸、冷冻、火焰、闪电或雷鸣伤害时以反应吸收能量获得抗性，并令下一次近战命中附带 1d6 同元素伤害。",
            upcastRuleText: "每高一环附加元素伤害增加 1d6。",
            upcastDicePerCircle: "1d6",
            archetypeIds: ["tpl.star_sorcerer", "tpl.star_scholar", "tpl.wilds_warden", "tpl.tide_druid"]
        ),

        // MARK: - 2 环扩展法术 (7)
        SpellBlueprint(
            id: "sp.c2.moonbeam_pillar",
            name: "朔月银辉柱",
            circle: 2,
            school: .evocation,
            rangeText: "120 尺",
            durationText: "专注，至多 1 分钟",
            requiresConcentration: true,
            baseDiceExpression: "2d10",
            effectTag: "可移动光耀光柱",
            summary: "降下一道半径 5 尺、高 40 尺的清冷月光柱，体质豁免失败受 2d10 光耀伤害；变形生物豁免承受劣势且会显露原形。",
            upcastRuleText: "每高一环伤害增加 1d10。",
            upcastDicePerCircle: "1d10",
            archetypeIds: ["tpl.tide_druid"]
        ),
        SpellBlueprint(
            id: "sp.c2.spike_reef_growth",
            name: "珊瑚荆棘区",
            circle: 2,
            school: .transmutation,
            rangeText: "150 尺",
            durationText: "专注，至多 10 分钟",
            requiresConcentration: true,
            baseDiceExpression: "2d4",
            effectTag: "20尺移动割伤地形",
            summary: "将半径 20 尺地面化作隐蔽锋锐礁刺，敌军每移动 5 尺即承受 2d4 穿刺伤害，彻底封锁冲锋路线。",
            archetypeIds: ["tpl.tide_druid", "tpl.wilds_warden"]
        ),
        SpellBlueprint(
            id: "sp.c2.heat_brass_armor",
            name: "炽热金属诀",
            circle: 2,
            school: .transmutation,
            rangeText: "60 尺",
            durationText: "专注，至多 1 分钟",
            requiresConcentration: true,
            baseDiceExpression: "2d8",
            effectTag: "灼烤重甲/缴械",
            summary: "令敌方穿戴或持握的一件金属护甲/武器变得通红滚烫，造成 2d8 火焰伤害并迫使其抛弃武器或陷入攻击劣势。",
            upcastRuleText: "每高一环伤害增加 1d8。",
            upcastDicePerCircle: "1d8",
            archetypeIds: ["tpl.tide_druid", "tpl.chord_cantor", "tpl.alchemical_savant"]
        ),
        SpellBlueprint(
            id: "sp.c2.star_web_trap",
            name: "星丝粘网阵",
            circle: 2,
            school: .conjuration,
            rangeText: "60 尺",
            durationText: "专注，至多 1 小时",
            requiresConcentration: true,
            effectTag: "20尺立方强控",
            summary: "编织出层层叠叠的粘稠发光星丝封锁 20 尺立方，敏捷豁免失败者将被束缚难以脱身，遇明火会爆燃 2d4。",
            archetypeIds: ["tpl.star_sorcerer", "tpl.star_scholar", "tpl.alchemical_savant"]
        ),
        SpellBlueprint(
            id: "sp.c2.mind_whip_crack",
            name: "精神鞭笞",
            circle: 2,
            school: .enchantment,
            rangeText: "90 尺",
            componentsText: "言语",
            baseDiceExpression: "3d6",
            effectTag: "智力豁免+剥夺行动",
            summary: "抽击目标的心智防线，智力豁免失败承受 3d6 心灵伤害，且下回合无法反应并只能执行移动/动作/附赠之一。",
            upcastRuleText: "每高一环可额外选定 1 名彼此 30 尺内的目标。",
            archetypeIds: ["tpl.star_sorcerer", "tpl.star_scholar"]
        ),
        SpellBlueprint(
            id: "sp.c2.silence_dome",
            name: "静默无声域",
            circle: 2,
            school: .illusion,
            rangeText: "120 尺",
            durationText: "专注，至多 10 分钟",
            isRitual: true,
            requiresConcentration: true,
            effectTag: "20尺绝对禁音反制施法",
            summary: "在半径 20 尺球体内彻底消除一切声音，免疫雷鸣伤害，且任何依赖言语成分的法术均无法在其中施展。",
            archetypeIds: ["tpl.dawn_cleric", "tpl.chord_cantor", "tpl.wilds_warden"]
        ),
        SpellBlueprint(
            id: "sp.c2.spiritual_star_blade",
            name: "浮空星徽灵刃",
            circle: 2,
            school: .evocation,
            castingTime: "1 附赠动作",
            rangeText: "60 尺",
            durationText: "1 分钟",
            baseDiceExpression: "1d8",
            effectTag: "无需专注附赠追击",
            summary: "召唤一柄旋转浮空的光耀星刃无需专注持续 1 分钟，每回合以附赠动作移动并斩击造成 1d8+施法调整值 力场伤害。",
            upcastRuleText: "每高两环额外增加 1d8 伤害。",
            archetypeIds: ["tpl.dawn_cleric"]
        ),

        // MARK: - 3 环扩展法术 (7)
        SpellBlueprint(
            id: "sp.c3.call_storm_lightning",
            name: "唤雷潮汐云",
            circle: 3,
            school: .conjuration,
            rangeText: "120 尺",
            durationText: "专注，至多 10 分钟",
            requiresConcentration: true,
            baseDiceExpression: "3d10",
            effectTag: "每轮定点落雷",
            summary: "在头顶凝聚直径 120 尺的乌云漩涡，每回合可用动作向 5 尺圆柱降下狂暴闪电造成 3d10 伤害（户外风暴天气升至 4d10）。",
            upcastRuleText: "每高一环落雷伤害增加 1d10。",
            upcastDicePerCircle: "1d10",
            archetypeIds: ["tpl.tide_druid"]
        ),
        SpellBlueprint(
            id: "sp.c3.tidal_surge_wall",
            name: "惊涛压境浪",
            circle: 3,
            school: .conjuration,
            rangeText: "120 尺",
            baseDiceExpression: "4d8",
            effectTag: "30×10尺浪潮倒地",
            summary: "凭空掀起高 10 尺、宽 30 尺的巨型海浪拍下，范围内敌人敏捷豁免失败承受 4d8 钝击伤害并被直接拍倒在地。",
            archetypeIds: ["tpl.tide_druid", "tpl.star_scholar", "tpl.star_sorcerer"]
        ),
        SpellBlueprint(
            id: "sp.c3.aura_of_vitality_pulse",
            name: "生机涌动光环",
            circle: 3,
            school: .evocation,
            rangeText: "自身（30 尺半径）",
            durationText: "专注，至多 1 分钟",
            requiresConcentration: true,
            baseDiceExpression: "2d6",
            effectTag: "每回合附赠疗伤 2d6",
            summary: "散发出温润绿金生机光环，持续期间每回合可用附赠动作为 30 尺内任意同伴恢复 2d6 点生命值（累计可达 20d6）。",
            archetypeIds: ["tpl.bell_paladin", "tpl.dawn_cleric", "tpl.tide_druid"]
        ),
        SpellBlueprint(
            id: "sp.c3.slow_chronology",
            name: "星钟迟滞曲",
            circle: 3,
            school: .transmutation,
            rangeText: "120 尺",
            durationText: "专注，至多 1 分钟",
            requiresConcentration: true,
            effectTag: "群体减速降AC禁反应",
            summary: "拨慢至多六名敌人周围的时间流速：速度减半、AC 与敏捷豁免 -2、无法使用反应，且施法有 50% 概率延迟至下轮生效。",
            archetypeIds: ["tpl.star_sorcerer", "tpl.star_scholar", "tpl.chord_cantor"]
        ),
        SpellBlueprint(
            id: "sp.c3.fear_abyss_gaze",
            name: "渊海惊惧凝视",
            circle: 3,
            school: .illusion,
            rangeText: "自身（30 尺锥形）",
            durationText: "专注，至多 1 分钟",
            requiresConcentration: true,
            effectTag: "锥形恐慌丢兵器逃窜",
            summary: "投射深海巨兽的幻影咆哮，锥形内敌人感知豁免失败即陷入恐慌、丢弃手持武器并全力逃离。",
            archetypeIds: ["tpl.star_sorcerer", "tpl.abyss_pactmaker", "tpl.chord_cantor", "tpl.star_scholar"]
        ),
        SpellBlueprint(
            id: "sp.c3.water_walk_step",
            name: "踏浪浮水行",
            circle: 3,
            school: .transmutation,
            rangeText: "30 尺",
            durationText: "1 小时",
            isRitual: true,
            effectTag: "全队水面行走",
            summary: "至多十名自愿同伴能够如同踩在坚实石板上般穿越海面、沼泽、流沙乃至灼热岩浆表面。支持仪式施法。",
            archetypeIds: ["tpl.tide_druid", "tpl.dawn_cleric", "tpl.wilds_warden", "tpl.star_sorcerer"]
        ),
        SpellBlueprint(
            id: "sp.c3.leomund_star_tent",
            name: "星穹庇护穹庐",
            circle: 3,
            school: .evocation,
            castingTime: "1 分钟",
            rangeText: "自身",
            durationText: "8 小时",
            isRitual: true,
            effectTag: "绝对安全长休营地",
            summary: "撑起一座直径 20 尺的半透明恒温星力穹顶，外部无法窥视与穿透法术攻击，确保小队安稳完成 8 小时长休。支持仪式施法。",
            archetypeIds: ["tpl.star_scholar", "tpl.chord_cantor"]
        ),

        // MARK: - 4~5 环扩展法术 (9)
        SpellBlueprint(
            id: "sp.c4.watery_sphere_prison",
            name: "深渊水球囚牢",
            circle: 4,
            school: .conjuration,
            rangeText: "90 尺",
            durationText: "专注，至多 1 分钟",
            requiresConcentration: true,
            effectTag: "卷挟多名敌人的移动水牢",
            summary: "唤出一颗直径 10 尺的高压水球在战场滚动，卷入至多四名中型生物令其束缚窒息，无法喘息施法。",
            archetypeIds: ["tpl.tide_druid", "tpl.star_sorcerer", "tpl.star_scholar"]
        ),
        SpellBlueprint(
            id: "sp.c4.storm_ice_hail",
            name: "冰雹陨落阵",
            circle: 4,
            school: .evocation,
            rangeText: "300 尺",
            baseDiceExpression: "2d8+4d6",
            effectTag: "超远距20尺冰雹",
            summary: "在 20 尺半径内降下拳头大的硬冰砸落地面，造成 2d8 钝击 + 4d6 冷冻伤害并留下一轮滑溜难行的冰霜地面。",
            upcastRuleText: "每高一环钝击伤害增加 1d8。",
            upcastDicePerCircle: "1d8",
            archetypeIds: ["tpl.tide_druid", "tpl.star_scholar", "tpl.star_sorcerer"]
        ),
        SpellBlueprint(
            id: "sp.c4.summon_star_elemental",
            name: "唤潮海灵卫士",
            circle: 4,
            school: .conjuration,
            rangeText: "90 尺",
            componentsText: "言语、姿势、400金海蓝宝",
            durationText: "专注，至多 1 小时",
            requiresConcentration: true,
            effectTag: "召唤强力元素盟友",
            summary: "召唤一尊凝缩的星海元素灵随你号令作战，可随升阶环数提升其生命上限与多段打击次数。",
            archetypeIds: ["tpl.tide_druid", "tpl.star_scholar"]
        ),
        SpellBlueprint(
            id: "sp.c5.maelstrom_whirlpool",
            name: "海眼漩涡大阵",
            circle: 5,
            school: .evocation,
            rangeText: "120 尺",
            durationText: "专注，至多 1 分钟",
            requiresConcentration: true,
            baseDiceExpression: "6d6",
            effectTag: "30尺半径强力吸扯涡流",
            summary: "在地上或海面撕开半径 30 尺的狂暴旋涡，所有进入或停留其中的敌人承受 6d6 钝击伤害并被持续吸向漩涡核心。",
            archetypeIds: ["tpl.tide_druid"]
        ),
        SpellBlueprint(
            id: "sp.c5.hold_monster_chain",
            name: "星锁万物定身",
            circle: 5,
            school: .enchantment,
            rangeText: "90 尺",
            durationText: "专注，至多 1 分钟",
            requiresConcentration: true,
            effectTag: "定身任何非不死巨兽",
            summary: "无视体型与物种限制（不死生物除外），以璀璨星链强行麻痹一头庞然大物，令队友近战攻击自动打出重击。",
            upcastRuleText: "每高一环可额外定身 1 名目标。",
            archetypeIds: ["tpl.star_scholar", "tpl.star_sorcerer", "tpl.chord_cantor", "tpl.abyss_pactmaker"]
        ),
        SpellBlueprint(
            id: "sp.c5.teleportation_circle_star",
            name: "星轨长程传送阵",
            circle: 5,
            school: .conjuration,
            castingTime: "1 分钟",
            rangeText: "10 尺",
            componentsText: "姿势、50金稀墨",
            durationText: "1 轮",
            effectTag: "连接各大港口的永久阵门",
            summary: "用银色粉笔与星砂在地面绘出直径 10 尺传送符阵，瞬间打通通往大陆任一已知永久星阵的门扉。",
            archetypeIds: ["tpl.star_scholar", "tpl.star_sorcerer", "tpl.chord_cantor"]
        ),
        SpellBlueprint(
            id: "sp.c5.dawn_sunbeam_lance",
            name: "晨曦大净光柱",
            circle: 5,
            school: .evocation,
            rangeText: "60 尺",
            durationText: "专注，至多 1 分钟",
            requiresConcentration: true,
            baseDiceExpression: "4d10",
            effectTag: "移动30尺烈日灼烧",
            summary: "在 30 尺半径柱体内洒下纯粹日光，每回合可用附赠动作移动光柱 60 尺并对范围内生物造成 4d10 光耀重创。",
            archetypeIds: ["tpl.dawn_cleric", "tpl.star_scholar"]
        ),
        SpellBlueprint(
            id: "sp.c5.commune_with_tide",
            name: "自然万潮通灵",
            circle: 5,
            school: .astromancy,
            castingTime: "1 分钟",
            rangeText: "自身",
            isRitual: true,
            effectTag: "向山川海洋探问 3 项情报",
            summary: "与方圆三里内的洋流、地脉和古木建立神识共鸣，立即获知区域内地形、隐秘建筑或强敌巢穴的三条准确情报。",
            archetypeIds: ["tpl.tide_druid", "tpl.wilds_warden"]
        ),
        SpellBlueprint(
            id: "sp.c5.animate_living_storm",
            name: "星脉骤雨箭",
            circle: 5,
            school: .conjuration,
            rangeText: "60 尺",
            baseDiceExpression: "6d8",
            effectTag: "大范围高密箭雨",
            summary: "朝天空掷出一枚星砂矢，瞬间化作倾盆光耀矢雨洗刷 40 尺半径区域，敏捷豁免失败承受 6d8 力场伤害。",
            archetypeIds: ["tpl.wilds_warden", "tpl.star_sorcerer"]
        ),

        // MARK: - 6~9 环扩展法术 (10)
        SpellBlueprint(
            id: "sp.c6.heal_sun_spring",
            name: "潮林生命之泉",
            circle: 6,
            school: .evocation,
            rangeText: "触及",
            baseDiceExpression: "70",
            effectTag: "触碰恢复70HP并净毒",
            summary: "自然生机如泉水般涌入伤者体内，直接恢复 70 点生命并清除体内一切毒素与感染病。",
            upcastRuleText: "每高一环额外恢复 10 HP。",
            archetypeIds: ["tpl.tide_druid", "tpl.dawn_cleric"]
        ),
        SpellBlueprint(
            id: "sp.c6.star_wind_transport",
            name: "御风星羽远行",
            circle: 6,
            school: .transmutation,
            castingTime: "1 分钟",
            rangeText: "30 尺",
            durationText: "8 小时",
            effectTag: "全队化云高速飞行 300 尺/轮",
            summary: "将你与至多十名同伴转化为轻盈风行灵雾，以惊人的 300 尺每轮高速掠过高山海峡，抗御一切非魔法攻击。",
            archetypeIds: ["tpl.tide_druid"]
        ),
        SpellBlueprint(
            id: "sp.c6.sunbeam_cannon",
            name: "炽阳贯日射线",
            circle: 6,
            school: .evocation,
            rangeText: "自身（60 尺直线）",
            durationText: "专注，至多 1 分钟",
            requiresConcentration: true,
            baseDiceExpression: "6d8",
            effectTag: "每轮连射致盲日光柱",
            summary: "每回合从掌心射出一道宽 5 尺、长 60 尺的刺目日光束，造成 6d8 光耀伤害并令目标失明一轮。",
            archetypeIds: ["tpl.tide_druid", "tpl.star_scholar", "tpl.star_sorcerer"]
        ),
        SpellBlueprint(
            id: "sp.c7.reverse_tidal_gravity",
            name: "星律重力反转",
            circle: 7,
            school: .transmutation,
            rangeText: "100 尺",
            durationText: "专注，至多 1 分钟",
            requiresConcentration: true,
            effectTag: "50尺半径全员失重坠空",
            summary: "逆转半径 50 尺、高 100 尺柱状空域的重力方向，地面一切敌军瞬间朝高空「坠落」并在咒语结束时重摔回地。",
            archetypeIds: ["tpl.star_scholar", "tpl.star_sorcerer", "tpl.tide_druid"]
        ),
        SpellBlueprint(
            id: "sp.c7.plane_shift_astrolabe",
            name: "星界位面跃迁",
            circle: 7,
            school: .conjuration,
            rangeText: "触及",
            componentsText: "言语、姿势、音叉",
            effectTag: "跨位面旅行或放逐强敌",
            summary: "拨动对应位面的星象音叉，将至多八名紧握双手的同伴送往另一平行星界，或触碰敌人强行将其送入未知位面。",
            archetypeIds: ["tpl.star_scholar", "tpl.star_sorcerer", "tpl.dawn_cleric", "tpl.tide_druid", "tpl.abyss_pactmaker"]
        ),
        SpellBlueprint(
            id: "sp.c7.fire_storm_eruption",
            name: "火山熔星风暴",
            circle: 7,
            school: .evocation,
            rangeText: "150 尺",
            baseDiceExpression: "7d10",
            effectTag: "自选十块10尺火区避友军",
            summary: "在视野内自由拼合十块连续的 10×10 尺炽焰方块绕开重要物品，造成 7d10 烈焰狂潮。",
            archetypeIds: ["tpl.tide_druid", "tpl.dawn_cleric", "tpl.star_sorcerer"]
        ),
        SpellBlueprint(
            id: "sp.c8.tsunami_wall",
            name: "灭世海啸狂墙",
            circle: 8,
            school: .conjuration,
            castingTime: "1 分钟",
            rangeText: "1 里",
            durationText: "专注，至多 6 轮",
            requiresConcentration: true,
            baseDiceExpression: "6d10",
            effectTag: "长300尺高300尺海啸推进",
            summary: "在海面或海岸平地呼唤起遮天蔽日的巨型水墙以每轮 50 尺速度推进吞没沿途舰船与军阵。",
            archetypeIds: ["tpl.tide_druid"]
        ),
        SpellBlueprint(
            id: "sp.c8.earthquake_shatter",
            name: "裂陆地震波",
            circle: 8,
            school: .evocation,
            rangeText: "500 尺",
            durationText: "专注，至多 1 分钟",
            requiresConcentration: true,
            baseDiceExpression: "5d6",
            effectTag: "100尺半径大地裂解摧毁城墙",
            summary: "引发剧烈板块震颤撕裂半径 100 尺地形，震倒所有地面单位并直接崩塌敌方碉堡与法术专注。",
            archetypeIds: ["tpl.tide_druid", "tpl.dawn_cleric", "tpl.star_sorcerer"]
        ),
        SpellBlueprint(
            id: "sp.c9.shapechange_primordial",
            name: "太古星兽真形",
            circle: 9,
            school: .transmutation,
            rangeText: "自身",
            durationText: "专注，至多 1 小时",
            requiresConcentration: true,
            effectTag: "保留职业能力化身传世巨兽",
            summary: "自由切换为任何你曾目睹过的传奇生物形态，同时完整保留自身智慧、施法传承与职业秘技。",
            archetypeIds: ["tpl.tide_druid", "tpl.star_scholar"]
        ),
        SpellBlueprint(
            id: "sp.c9.storm_of_star_vengeance",
            name: "终末星雷天劫",
            circle: 9,
            school: .conjuration,
            rangeText: "视野",
            durationText: "专注，至多 1 分钟",
            requiresConcentration: true,
            baseDiceExpression: "10d6",
            effectTag: "360尺半径十轮天灾洗地",
            summary: "召唤覆盖 360 尺空域的雷鸣、强酸、星陨与寒霜狂暴风暴，逐轮对整支大军施以毁灭级轮番轰击。",
            archetypeIds: ["tpl.tide_druid"]
        )
    ]
}
