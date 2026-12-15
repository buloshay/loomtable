//
//  EquipmentWeaponsAndArmorCatalog.swift
//  LoomTable
//
//  【职责说明】：收录「织局 LoomTable」100% 原创兵器库（近战/远程/奇巧兵刃）与防护甲胄盾牌库（轻/中/重甲/盾牌）。
//  【设计模式】：静态目录注册表。
//  【设计原则】：遵循单一职责原则 (SRP) 与版权原创红线。
//

import Foundation

/// 【职责说明】：提供全套原创兵器与防具目录，供职业起始装备包与角色工作台选购。
/// 【设计模式】：静态数据目录。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum EquipmentWeaponsAndArmorCatalog {

    // MARK: - 1. 兵器目录（近战与远程）

    public static let weapons: [EquipmentBlueprint] = [
        // --- 简易与轻灵近战 ---
        EquipmentBlueprint(
            id: "eq.wpn.iron_dagger",
            name: "渡鸦短匕",
            slotKind: .weapon,
            unitWeight: 1.0,
            valueText: "2 金星币",
            attackAttributeKey: "DEX",
            isFinesse: true,
            damageDice: "1d4",
            damageType: "穿刺",
            properties: ["灵巧", "轻型", "可投掷 20/60"],
            description: "平衡极佳的窄刃防身匕首，可藏于袖口或疾速掷出。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.obsidian_shortsword",
            name: "黑曜石短剑",
            slotKind: .weapon,
            rarity: .uncommon,
            unitWeight: 2.0,
            valueText: "18 金星币",
            attackAttributeKey: "DEX",
            isFinesse: true,
            damageDice: "1d6",
            damageType: "穿刺",
            properties: ["灵巧", "轻型", "暗芒"],
            description: "黑曜岩镶边锻造的斥候短剑，在灯火下几乎不反光。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.brass_quarterstaff",
            name: "黄铜观测短杖",
            slotKind: .weapon,
            unitWeight: 4.0,
            valueText: "6 金星币",
            attackAttributeKey: "STR",
            damageDice: "1d6",
            damageType: "钝击",
            properties: ["双手多用 1d8", "可作法杖"],
            description: "两端包覆黄铜箍的胡桃木长杖，兼顾防身与星象测距。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.dock_club",
            name: "铁箍水手棒",
            slotKind: .weapon,
            unitWeight: 2.5,
            valueText: "1 金星币",
            attackAttributeKey: "STR",
            damageDice: "1d6",
            damageType: "钝击",
            properties: ["轻便", "防滑绳柄"],
            description: "码头巡夜人常用的硬木短棒，一击即可震开舱门插销。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.boarding_handaxe",
            name: "钩刃登船斧",
            slotKind: .weapon,
            unitWeight: 2.0,
            valueText: "5 金星币",
            attackAttributeKey: "STR",
            damageDice: "1d6",
            damageType: "挥砍",
            properties: ["轻型", "可投掷 20/60"],
            description: "斧背带有弯钩，既可斩断帆索也可在近战中顺势勾曳。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.monk_iron_staff",
            name: "玄铁禅杖",
            slotKind: .weapon,
            unitWeight: 4.0,
            valueText: "12 金星币",
            attackAttributeKey: "DEX",
            isFinesse: true,
            damageDice: "1d8",
            damageType: "钝击",
            properties: ["灵巧适配", "武僧兵刃"],
            description: "中空嵌入细沙的修道长杖，挥舞时随气劲发出低沉共鸣。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.crimson_sickle",
            name: "潮汐弯镰",
            slotKind: .weapon,
            unitWeight: 2.0,
            valueText: "4 金星币",
            attackAttributeKey: "STR",
            isFinesse: true,
            damageDice: "1d4",
            damageType: "挥砍",
            properties: ["轻型", "灵巧"],
            description: "原本用于割取深海发光海藻的铜铁弯镰，刃口锋利无比。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.silver_mace",
            name: "晨钟圣锤",
            slotKind: .weapon,
            unitWeight: 4.0,
            valueText: "15 金星币",
            attackAttributeKey: "STR",
            damageDice: "1d6",
            damageType: "钝击",
            properties: ["神圣共鸣", "破甲"],
            description: "锤头铸成微型钟楼六棱柱状，每次敲击皆有清越余音。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.sea_spear",
            name: "铜头猎鲸矛",
            slotKind: .weapon,
            unitWeight: 3.0,
            valueText: "4 金星币",
            attackAttributeKey: "STR",
            damageDice: "1d6",
            damageType: "穿刺",
            properties: ["可投掷 20/60", "双手多用 1d8"],
            description: "盐渍白蜡木杆配倒刺青铜矛尖，水上陆战皆宜。"
        ),
        // --- 军用单手与灵巧 ---
        EquipmentBlueprint(
            id: "eq.wpn.harbor_longsword",
            name: "海港制式长剑",
            slotKind: .weapon,
            unitWeight: 3.0,
            valueText: "15 金星币",
            attackAttributeKey: "STR",
            damageDice: "1d8",
            damageType: "挥砍",
            properties: ["双手多用 1d10", "军用长兵"],
            description: "护卫队标准直刃长剑，护手刻有星钟双锚铭文。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.duelist_rapier",
            name: "风帆细剑",
            slotKind: .weapon,
            unitWeight: 2.0,
            valueText: "25 金星币",
            attackAttributeKey: "DEX",
            isFinesse: true,
            damageDice: "1d8",
            damageType: "穿刺",
            properties: ["灵巧", "军用刺剑"],
            description: "轻盈而富有弹性的护笼刺剑，深受游吟使与决斗者青睐。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.scimitar_wave",
            name: "浪涌弯刀",
            slotKind: .weapon,
            unitWeight: 3.0,
            valueText: "25 金星币",
            attackAttributeKey: "DEX",
            isFinesse: true,
            damageDice: "1d6",
            damageType: "挥砍",
            properties: ["灵巧", "轻型"],
            description: "弧度如新月的水手弯刀，窄舱肉搏时尤为趁手。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.ship_warhammer",
            name: "船用重型战锤",
            slotKind: .weapon,
            unitWeight: 3.5,
            valueText: "15 金星币",
            attackAttributeKey: "STR",
            damageDice: "1d8",
            damageType: "钝击",
            properties: ["双手多用 1d10", "破盾"],
            description: "前部为平砧、背部为破甲尖喙的硬核战锤。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.anchor_battleaxe",
            name: "铁锚战斧",
            slotKind: .weapon,
            unitWeight: 4.0,
            valueText: "14 金星币",
            attackAttributeKey: "STR",
            damageDice: "1d8",
            damageType: "挥砍",
            properties: ["双手多用 1d10", "沉重挥劈"],
            description: "单刃宽弧战斧，能轻易劈开硬木盾缘与锁链。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.chain_flail",
            name: "星链流星锤",
            slotKind: .weapon,
            unitWeight: 3.0,
            valueText: "12 金星币",
            attackAttributeKey: "STR",
            damageDice: "1d8",
            damageType: "钝击",
            properties: ["绕盾击打"],
            description: "链节末端悬着八角铁球，可绕过敌方架势造成震荡。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.clockwork_wrench_hammer",
            name: "精密重型铜扳锤",
            slotKind: .weapon,
            unitWeight: 4.5,
            valueText: "20 金星币",
            attackAttributeKey: "STR",
            damageDice: "1d8",
            damageType: "钝击",
            properties: ["工程兼用", "加固齿口"],
            description: "既能拧动大型蒸汽阀门，也能在紧急时充当破门锤。"
        ),
        // --- 军用双手与重型 ---
        EquipmentBlueprint(
            id: "eq.wpn.forge_greataxe",
            name: "烬炉裂岳巨斧",
            slotKind: .weapon,
            unitWeight: 7.0,
            valueText: "30 金星币",
            attackAttributeKey: "STR",
            damageDice: "1d12",
            damageType: "挥砍",
            properties: ["重型", "双手"],
            description: "双面半月重斧，斧刃经过余烬淬火呈现出暗红纹理。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.bastion_greatsword",
            name: "星铁大剑",
            slotKind: .weapon,
            unitWeight: 6.0,
            valueText: "50 金星币",
            attackAttributeKey: "STR",
            damageDice: "2d6",
            damageType: "挥砍",
            properties: ["重型", "双手"],
            description: "通体修长沉雄的双手阔刃大剑，挥砍惯性极为惊人。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.storm_halberd",
            name: "潮汐长戟",
            slotKind: .weapon,
            unitWeight: 6.0,
            valueText: "22 金星币",
            attackAttributeKey: "STR",
            damageDice: "1d10",
            damageType: "挥砍",
            properties: ["重型", "双手", "触及 10 尺"],
            description: "七尺铁桦长杆顶部兼具斧刃、钩镰与穿刺枪尖。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.boiler_maul",
            name: "熔炉巨槌",
            slotKind: .weapon,
            unitWeight: 9.0,
            valueText: "18 金星币",
            attackAttributeKey: "STR",
            damageDice: "2d6",
            damageType: "钝击",
            properties: ["重型", "双手", "碎石"],
            description: "铸铁打造的攻城锤级重兵器，挥舞需要过人臂力。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.pike_reef",
            name: "礁石长矛阵枪",
            slotKind: .weapon,
            unitWeight: 8.0,
            valueText: "10 金星币",
            attackAttributeKey: "STR",
            damageDice: "1d10",
            damageType: "穿刺",
            properties: ["重型", "双手", "触及 10 尺"],
            description: "专为扼守狭道与防波堤设计的超长阵枪。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.twin_blade_staff",
            name: "月牙双头战刃",
            slotKind: .weapon,
            rarity: .uncommon,
            unitWeight: 4.5,
            valueText: "45 金星币",
            attackAttributeKey: "DEX",
            isFinesse: true,
            damageDice: "1d8",
            damageType: "挥砍",
            properties: ["双手", "灵巧", "旋舞格挡"],
            description: "两端皆装有对称弯刃的长柄兵器，便于连续旋转挥击。"
        ),
        // --- 奇巧与附魔兵刃 ---
        EquipmentBlueprint(
            id: "eq.wpn.astral_runeblade",
            name: "星辉铭文剑 +1",
            slotKind: .weapon,
            rarity: .rare,
            unitWeight: 3.0,
            valueText: "320 金星币",
            attackAttributeKey: "STR",
            isFinesse: true,
            damageDice: "1d8",
            damageType: "星辉挥砍",
            magicAttackBonus: 1,
            properties: ["灵巧", "魔法 +1", "微光照明"],
            description: "剑脊嵌有星砂导管，拔剑时剑身会散发出 10 尺柔和星芒。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.abyss_whip",
            name: "渊鳞软鞭",
            slotKind: .weapon,
            rarity: .uncommon,
            unitWeight: 2.5,
            valueText: "20 金星币",
            attackAttributeKey: "DEX",
            isFinesse: true,
            damageDice: "1d4",
            damageType: "挥砍",
            properties: ["灵巧", "触及 10 尺"],
            description: "深海角质编织而成的长鞭，擅长在十尺外绊倒或缴械对手。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.ritual_athame",
            name: "契约银质仪式匕",
            slotKind: .weapon,
            rarity: .uncommon,
            unitWeight: 1.0,
            valueText: "35 金星币",
            attackAttributeKey: "DEX",
            isFinesse: true,
            damageDice: "1d4",
            damageType: "穿刺",
            properties: ["灵巧", "镀银", "可作法器"],
            description: "刻满契约星印的纯银仪式短刃，对灵体威胁极高。"
        ),
        // --- 远程与火器 ---
        EquipmentBlueprint(
            id: "eq.wpn.dual_hand_crossbow",
            name: "双联影隙手弩",
            slotKind: .weapon,
            rarity: .uncommon,
            unitWeight: 3.0,
            valueText: "75 金星币",
            attackAttributeKey: "DEX",
            isRanged: true,
            damageDice: "1d6",
            damageType: "穿刺",
            properties: ["弹药 30/120", "轻型", "双弦装填"],
            description: "精巧的叠弦腕弩，可单手持握连射两发短矢。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.wind_longbow",
            name: "长风猎星弓",
            slotKind: .weapon,
            unitWeight: 2.0,
            valueText: "50 金星币",
            attackAttributeKey: "DEX",
            isRanged: true,
            damageDice: "1d8",
            damageType: "穿刺",
            properties: ["弹药 150/600", "重型", "双手"],
            description: "以北方寒松与鲸须层压制成的强弓，射程极远。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.scout_shortbow",
            name: "斥候短弓",
            slotKind: .weapon,
            unitWeight: 2.0,
            valueText: "25 金星币",
            attackAttributeKey: "DEX",
            isRanged: true,
            damageDice: "1d6",
            damageType: "穿刺",
            properties: ["弹药 80/320", "双手", "林地便携"],
            description: "轻便紧凑的曲木猎弓，适合在密林与巷道穿行时使用。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.heavy_crank_crossbow",
            name: "绞盘重弩",
            slotKind: .weapon,
            unitWeight: 12.0,
            valueText: "50 金星币",
            attackAttributeKey: "DEX",
            isRanged: true,
            damageDice: "1d10",
            damageType: "穿刺",
            properties: ["弹药 100/400", "装填", "双手", "重型"],
            description: "配备齿轮绞盘的重型守城弩，破甲力极强。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.pocket_revolver",
            name: "雾港转轮短铳",
            slotKind: .weapon,
            rarity: .uncommon,
            unitWeight: 2.5,
            valueText: "90 金星币",
            attackAttributeKey: "DEX",
            isRanged: true,
            damageDice: "2d4",
            damageType: "穿刺",
            properties: ["火器 40/120", "六发轮槽", "响亮"],
            description: "调查员常用的黄铜六发转轮短铳，在雾夜能提供果断自卫火力。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.alchemy_spark_carbine",
            name: "炼金雷光卡宾铳",
            slotKind: .weapon,
            rarity: .rare,
            unitWeight: 6.0,
            valueText: "180 金星币",
            attackAttributeKey: "DEX",
            isRanged: true,
            damageDice: "1d10",
            damageType: "闪电",
            magicAttackBonus: 1,
            properties: ["炼金火器 60/180", "双手", "魔法 +1"],
            description: "将浓缩风暴水晶弹丸加速喷射的工匠秘枪。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.javelin_bundle",
            name: "投掷标枪（4支）",
            slotKind: .weapon,
            unitWeight: 2.0,
            valueText: "4 金星币",
            attackAttributeKey: "STR",
            isRanged: false,
            damageDice: "1d6",
            damageType: "穿刺",
            properties: ["投掷 30/120"],
            description: "重心偏前、专供冲锋前投掷打击敌阵的轻标枪。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.throwing_stars_set",
            name: "星芒飞镖（6枚）",
            slotKind: .weapon,
            unitWeight: 1.0,
            valueText: "6 金星币",
            attackAttributeKey: "DEX",
            isFinesse: true,
            isRanged: true,
            damageDice: "1d4",
            damageType: "穿刺",
            properties: ["灵巧", "投掷 20/60", "隐藏"],
            description: "四角刃飞镖，便于在移动与掩护间迅速出手。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.sling_braided",
            name: "编织投石索",
            slotKind: .weapon,
            unitWeight: 0.5,
            valueText: "1 银星币",
            attackAttributeKey: "DEX",
            isRanged: true,
            damageDice: "1d4",
            damageType: "钝击",
            properties: ["弹药 30/120", "极轻"],
            description: "海牧民使用的革绳投索，铅弹或光滑海石皆可作弹药。"
        )
    ]

    // MARK: - 2. 护甲与盾牌目录

    public static let armorsAndShields: [EquipmentBlueprint] = [
        // --- 无甲常服 / 奥术法袍 ---
        EquipmentBlueprint(
            id: "eq.arm.scholar_coat",
            name: "观星学者大衣",
            slotKind: .armor,
            unitWeight: 3.0,
            valueText: "8 金星币",
            armorClassKind: .none,
            baseArmorClass: 10,
            maxDexterityBonus: nil,
            properties: ["常服", "内衬星图口袋"],
            description: "多口袋防风呢绒长衣，不阻挡施法手势与灵活闪避。"
        ),
        EquipmentBlueprint(
            id: "eq.arm.mage_weave_robe",
            name: "星纹秘织法袍",
            slotKind: .armor,
            rarity: .uncommon,
            unitWeight: 3.5,
            valueText: "120 金星币",
            armorClassKind: .light,
            baseArmorClass: 12,
            maxDexterityBonus: nil,
            properties: ["奥术防护", "无穿戴门槛"],
            description: "银线绣有防护符文的丝绒法袍，可提供轻甲级基础力场护盾。"
        ),
        // --- 轻甲 ---
        EquipmentBlueprint(
            id: "eq.arm.padded_linen",
            name: "絮棉航海夹袄",
            slotKind: .armor,
            unitWeight: 8.0,
            valueText: "5 金星币",
            armorClassKind: .light,
            baseArmorClass: 11,
            maxDexterityBonus: nil,
            imposesStealthDisadvantage: true,
            properties: ["轻甲", "防寒", "潜行劣势"],
            description: "多层厚帆布缝制而成，价廉暖和但摩擦声略响。"
        ),
        EquipmentBlueprint(
            id: "eq.arm.leather_jerkin",
            name: "柔韧海兽皮甲",
            slotKind: .armor,
            unitWeight: 10.0,
            valueText: "10 金星币",
            armorClassKind: .light,
            baseArmorClass: 11,
            maxDexterityBonus: nil,
            properties: ["轻甲", "防水涂蜡"],
            description: "经鱼油鞣制的软皮护胸，极度贴合身形。"
        ),
        EquipmentBlueprint(
            id: "eq.arm.studded_courier_coat",
            name: "镶铆影隙皮大衣",
            slotKind: .armor,
            unitWeight: 13.0,
            valueText: "45 金星币",
            armorClassKind: .light,
            baseArmorClass: 12,
            maxDexterityBonus: nil,
            properties: ["轻甲", "静音暗扣"],
            description: "在要害处暗嵌黑铁铆钉的特制斥候风衣，兼顾潜行与防护。"
        ),
        EquipmentBlueprint(
            id: "eq.arm.starlight_silk_mail",
            name: "流光星丝轻甲 +1",
            slotKind: .armor,
            rarity: .rare,
            unitWeight: 9.0,
            valueText: "450 金星币",
            armorClassKind: .light,
            baseArmorClass: 13,
            maxDexterityBonus: nil,
            properties: ["轻甲", "微光抗性", "静音"],
            description: "编入秘银丝的轻薄背心，绝不干扰翻滚与屋脊潜行。"
        ),
        // --- 中甲 ---
        EquipmentBlueprint(
            id: "eq.arm.hide_mantle",
            name: "荒原厚皮甲",
            slotKind: .armor,
            unitWeight: 12.0,
            valueText: "10 金星币",
            armorClassKind: .medium,
            baseArmorClass: 12,
            maxDexterityBonus: 2,
            properties: ["中甲", "敏捷加值上限 +2"],
            description: "厚重兽皮拼接而成的猎手护甲，有效抵御野兽撕咬。"
        ),
        EquipmentBlueprint(
            id: "eq.arm.chain_shirt",
            name: "轻型锁子护衫",
            slotKind: .armor,
            unitWeight: 20.0,
            valueText: "50 金星币",
            armorClassKind: .medium,
            baseArmorClass: 13,
            maxDexterityBonus: 2,
            properties: ["中甲", "敏捷上限 +2", "可内穿"],
            description: "套在外衣下的细密铁环衫，能抵御暗箭而不显笨重。"
        ),
        EquipmentBlueprint(
            id: "eq.arm.scale_brigandine",
            name: "铜鳞海防甲",
            slotKind: .armor,
            unitWeight: 38.0,
            valueText: "50 金星币",
            armorClassKind: .medium,
            baseArmorClass: 14,
            maxDexterityBonus: 2,
            imposesStealthDisadvantage: true,
            properties: ["中甲", "敏捷上限 +2", "潜行劣势"],
            description: "耐盐雾腐蚀的叠片黄铜鳞甲，是船团卫兵常见装备。"
        ),
        EquipmentBlueprint(
            id: "eq.arm.artisan_breastplate",
            name: "黄铜护心胸甲",
            slotKind: .armor,
            unitWeight: 20.0,
            valueText: "350 金星币",
            armorClassKind: .medium,
            baseArmorClass: 14,
            maxDexterityBonus: 2,
            properties: ["中甲", "敏捷上限 +2", "无潜行惩罚"],
            description: "只护住躯干核心的精锻流线胸甲，四肢活动完全自由。"
        ),
        EquipmentBlueprint(
            id: "eq.arm.half_plate_clockwork",
            name: "星钟半身板甲",
            slotKind: .armor,
            unitWeight: 36.0,
            valueText: "600 金星币",
            armorClassKind: .medium,
            baseArmorClass: 15,
            maxDexterityBonus: 2,
            imposesStealthDisadvantage: true,
            properties: ["中甲", "敏捷上限 +2", "潜行劣势"],
            description: "肩铠与护胸采用精密铰链衔接的高级战甲。"
        ),
        // --- 重甲 ---
        EquipmentBlueprint(
            id: "eq.arm.ring_mail",
            name: "铁环护卫甲",
            slotKind: .armor,
            unitWeight: 40.0,
            valueText: "30 金星币",
            armorClassKind: .heavy,
            baseArmorClass: 14,
            maxDexterityBonus: 0,
            imposesStealthDisadvantage: true,
            properties: ["重甲", "不计敏捷", "潜行劣势"],
            description: "皮革底衬上密缀重铁环的入门级重甲，不设最低力量门槛。"
        ),
        EquipmentBlueprint(
            id: "eq.arm.salt_chainmail",
            name: "盐渍重型锁子甲",
            slotKind: .armor,
            unitWeight: 52.0,
            valueText: "75 金星币",
            armorClassKind: .heavy,
            baseArmorClass: 16,
            maxDexterityBonus: 0,
            minimumStrengthRequired: 13,
            imposesStealthDisadvantage: true,
            properties: ["重甲", "需力量 13", "潜行劣势"],
            description: "防波堤守卫惯用的双层防锈重锁甲，防斩击能力极佳。"
        ),
        EquipmentBlueprint(
            id: "eq.arm.splint_vanguard",
            name: "板条先锋甲",
            slotKind: .armor,
            unitWeight: 58.0,
            valueText: "200 金星币",
            armorClassKind: .heavy,
            baseArmorClass: 17,
            maxDexterityBonus: 0,
            minimumStrengthRequired: 15,
            imposesStealthDisadvantage: true,
            properties: ["重甲", "需力量 15", "潜行劣势"],
            description: "纵横铆接的坚固钢条甲胄，适合顶在狭窄隘口承受集火。"
        ),
        EquipmentBlueprint(
            id: "eq.arm.starbell_fullplate",
            name: "圣钟全覆板甲",
            slotKind: .armor,
            rarity: .rare,
            unitWeight: 62.0,
            valueText: "1500 金星币",
            armorClassKind: .heavy,
            baseArmorClass: 18,
            maxDexterityBonus: 0,
            minimumStrengthRequired: 15,
            imposesStealthDisadvantage: true,
            properties: ["重甲", "需力量 15", "顶级防护"],
            description: "全套锻打关节板甲，胸甲中央蚀刻着誓约星钟徽章。"
        ),
        // --- 盾牌 ---
        EquipmentBlueprint(
            id: "eq.shd.riveted_bronze_tower",
            name: "镶铆青铜塔盾",
            slotKind: .shield,
            unitWeight: 7.0,
            valueText: "18 金星币",
            armorClassKind: .shield,
            shieldArmorBonus: 2,
            properties: ["盾牌 +2 AC", "防波堤方阵"],
            description: "高及肩部的厚重青铜铆钉盾，表面布满抵御海怪利爪的划痕。"
        ),
        EquipmentBlueprint(
            id: "eq.shd.buckler_brass",
            name: "黄铜轻圆盾",
            slotKind: .shield,
            unitWeight: 4.0,
            valueText: "10 金星币",
            armorClassKind: .shield,
            shieldArmorBonus: 2,
            properties: ["盾牌 +2 AC", "灵巧架势"],
            description: "便于快步格挡的圆盾，边缘打磨成钝角以便反推。"
        ),
        EquipmentBlueprint(
            id: "eq.shd.lantern_ward_shield",
            name: "灯塔秘纹守御盾 +1",
            slotKind: .shield,
            rarity: .rare,
            unitWeight: 6.0,
            valueText: "380 金星币",
            armorClassKind: .shield,
            shieldArmorBonus: 3,
            properties: ["魔法盾牌 +3 AC", "驱散微雾"],
            description: "盾心镶嵌一块永恒燃亮的微型暖橙灯晶。"
        )
    ]
}
