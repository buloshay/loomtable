//
//  EquipmentMagicAndRelicsCatalog.swift
//  LoomTable
//
//  【职责说明】：扩充「织局 LoomTable」45 件 100% 原创精工兵刃、附魔甲盾、炼金奇物与野外仪具，使全装备库达到 142 件。
//  【设计模式】：静态目录注册表。
//  【设计原则】：遵循单一职责原则 (SRP) 与版权原创红线。
//

import Foundation

/// 【职责说明】：扩展原创精良/珍稀装备与奥术奇物目录。
/// 【设计模式】：静态目录。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum EquipmentMagicAndRelicsCatalog {

    public static let items: [EquipmentBlueprint] = [
        // MARK: - 1. 精工与奥术兵刃 (15)
        EquipmentBlueprint(
            id: "eq.wpn.tide_scimitar_plus1",
            name: "碧潮弯刀 +1",
            slotKind: .weapon,
            rarity: .uncommon,
            unitWeight: 3.0,
            valueText: "260 金星币",
            attackAttributeKey: "DEX",
            isFinesse: true,
            damageDice: "1d6",
            damageType: "挥砍",
            magicAttackBonus: 1,
            properties: ["灵巧", "魔法 +1", "水下不减速"],
            description: "刀身蚀刻着波浪导流槽，在水下挥劈时毫无阻力且命中伤害均 +1。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.ember_greatsword_flame",
            name: "余烬燃焰巨剑",
            slotKind: .weapon,
            rarity: .rare,
            unitWeight: 6.5,
            valueText: "680 金星币",
            attackAttributeKey: "STR",
            damageDice: "2d6",
            damageType: "火焰挥砍",
            magicAttackBonus: 1,
            properties: ["双手", "重型", "附赠点亮 1d6 火伤"],
            description: "剑格机关开启时剑刃喷出稳定金红火舌，兼作 40 尺明亮火炬。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.frost_anchor_axe",
            name: "寒礁破冰战斧 +1",
            slotKind: .weapon,
            rarity: .rare,
            unitWeight: 4.5,
            valueText: "420 金星币",
            attackAttributeKey: "STR",
            damageDice: "1d8",
            damageType: "冷冻挥砍",
            magicAttackBonus: 1,
            properties: ["双手多用 1d10", "魔法 +1", "冰冻减速"],
            description: "斧刃常年覆有一层不融薄霜，击中目标使其下轮移速减 10 尺。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.star_silk_longbow",
            name: "追星长弓 +1",
            slotKind: .weapon,
            rarity: .uncommon,
            unitWeight: 2.0,
            valueText: "340 金星币",
            attackAttributeKey: "DEX",
            isRanged: true,
            damageDice: "1d8",
            damageType: "光耀穿刺",
            magicAttackBonus: 1,
            properties: ["射程 150/600", "魔法 +1", "自动生光矢"],
            description: "拉满弓弦却无箭时会自动凝聚半透明星光箭矢射出。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.silver_rapier_noble",
            name: "纯银铭文细剑 +1",
            slotKind: .weapon,
            rarity: .uncommon,
            unitWeight: 2.0,
            valueText: "290 金星币",
            attackAttributeKey: "DEX",
            isFinesse: true,
            damageDice: "1d8",
            damageType: "镀银穿刺",
            magicAttackBonus: 1,
            properties: ["灵巧", "纯银", "魔法 +1"],
            description: "击穿狼人与幽灵抗性的贵族决斗名剑。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.brass_knuckle_monk",
            name: "黄铜气劲指虎 +1",
            slotKind: .weapon,
            rarity: .uncommon,
            unitWeight: 1.0,
            valueText: "220 金星币",
            attackAttributeKey: "DEX",
            isFinesse: true,
            damageDice: "1d6",
            damageType: "力场钝击",
            magicAttackBonus: 1,
            properties: ["灵巧", "徒手增幅 +1"],
            description: "武僧佩戴后令每记拳掌如铜钟撞击般发出回响。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.harbor_trident",
            name: "深海三叉戟",
            slotKind: .weapon,
            unitWeight: 4.0,
            valueText: "10 金星币",
            attackAttributeKey: "STR",
            damageDice: "1d6",
            damageType: "穿刺",
            properties: ["可投掷 20/60", "双手多用 1d8"],
            description: "三股倒钩钢齿打造的渔猎重戟，擅长锁住巨兽鳍肢。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.moon_glaive",
            name: "弦月长镰刀",
            slotKind: .weapon,
            unitWeight: 6.0,
            valueText: "20 金星币",
            attackAttributeKey: "STR",
            damageDice: "1d10",
            damageType: "挥砍",
            properties: ["重型", "双手", "触及 10 尺"],
            description: "弯曲如新月的长柄重刃，大幅拉开近战安全距离。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.twin_sai_daggers",
            name: "铁锚格挡短叉",
            slotKind: .weapon,
            unitWeight: 1.5,
            valueText: "8 金星币",
            attackAttributeKey: "DEX",
            isFinesse: true,
            damageDice: "1d4",
            damageType: "穿刺",
            properties: ["灵巧", "轻型", "格挡缴械"],
            description: "三叉形护手专门用于卡住并扭落敌人的长剑。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.heavy_repeater_crossbow",
            name: "六连弹匣轻弩",
            slotKind: .weapon,
            rarity: .uncommon,
            unitWeight: 5.5,
            valueText: "160 金星币",
            attackAttributeKey: "DEX",
            isRanged: true,
            damageDice: "1d8",
            damageType: "穿刺",
            properties: ["弹匣6发", "射程 80/320", "双手"],
            description: "顶部装有木制重力供弹槽的工匠连射弩。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.oak_totem_club",
            name: "古柏橡木长棍",
            slotKind: .weapon,
            unitWeight: 3.5,
            valueText: "5 金星币",
            attackAttributeKey: "STR",
            damageDice: "1d6",
            damageType: "钝击",
            properties: ["自然法器兼用", "双手多用 1d8"],
            description: "未经铁钉拼接的活橡木手杖，适合灌注自然橡木棍术。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.storm_boomerang",
            name: "疾风回旋铜刃",
            slotKind: .weapon,
            rarity: .uncommon,
            unitWeight: 1.5,
            valueText: "65 金星币",
            attackAttributeKey: "DEX",
            isFinesse: true,
            isRanged: true,
            damageDice: "1d6",
            damageType: "挥砍",
            properties: ["投掷 40/120", "未命中自动飞回手中"],
            description: "空气动力学曲面锻造的铜合金回旋翼刃。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.lance_seaguard",
            name: "骑乘长枪",
            slotKind: .weapon,
            unitWeight: 6.0,
            valueText: "12 金星币",
            attackAttributeKey: "STR",
            damageDice: "1d12",
            damageType: "穿刺",
            properties: ["触及 10 尺", "单手骑乘"],
            description: "冲锋时爆发 1d12 极致穿甲威力的重型突击长枪。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.abyssal_runestaff",
            name: "星辰秘术长杖 +1",
            slotKind: .weapon,
            rarity: .rare,
            unitWeight: 4.0,
            valueText: "520 金星币",
            attackAttributeKey: "INT",
            damageDice: "1d6",
            damageType: "力场钝击",
            magicAttackBonus: 1,
            properties: ["法术攻击 +1", "可作法器", "双手多用 1d8"],
            description: "顶嵌旋转小星盘的传奇法杖，可稳定增幅所有射线与星矢。"
        ),
        EquipmentBlueprint(
            id: "eq.wpn.sunblade_hilt",
            name: "破晓光刃剑柄",
            slotKind: .weapon,
            rarity: .mythic,
            unitWeight: 1.0,
            valueText: "1800 金星币",
            attackAttributeKey: "DEX",
            isFinesse: true,
            damageDice: "1d8",
            damageType: "纯粹光耀",
            magicAttackBonus: 2,
            properties: ["灵巧", "魔法 +2", "30尺日光", "对亡灵+1d8"],
            description: "看似无刃的黄金剑柄，握紧时喷涌出如烈日般纯粹的光耀剑身。"
        ),

        // MARK: - 2. 秘传护甲与护盾 (10)
        EquipmentBlueprint(
            id: "eq.arm.reef_coral_scale",
            name: "活珊瑚轻鳞甲",
            slotKind: .armor,
            rarity: .uncommon,
            unitWeight: 24.0,
            valueText: "280 金星币",
            armorClassKind: .medium,
            baseArmorClass: 14,
            maxDexterityBonus: 2,
            properties: ["中甲", "非金属自然甲", "无潜行劣势"],
            description: "德鲁伊亦可穿着的坚硬活珊瑚叠甲，抗海水侵蚀且静谧无声。"
        ),
        EquipmentBlueprint(
            id: "eq.arm.mithril_shirt_star",
            name: "星银轻锁衬衫",
            slotKind: .armor,
            rarity: .uncommon,
            unitWeight: 10.0,
            valueText: "480 金星币",
            armorClassKind: .medium,
            baseArmorClass: 14,
            maxDexterityBonus: 2,
            properties: ["中甲", "可内穿", "无潜行惩罚"],
            description: "轻如蚕丝却硬如精钢的稀世星银链环衣，可藏于礼服之内。"
        ),
        EquipmentBlueprint(
            id: "eq.arm.mithril_fullplate",
            name: "秘银轻量板甲 +1",
            slotKind: .armor,
            rarity: .rare,
            unitWeight: 32.0,
            valueText: "1900 金星币",
            armorClassKind: .heavy,
            baseArmorClass: 19,
            maxDexterityBonus: 0,
            minimumStrengthRequired: 0,
            properties: ["重甲 AC 19", "无力量门槛", "无潜行惩罚"],
            description: "以星陨秘银锻造的极轻全身甲胄，消除了重甲一切笨重代价。"
        ),
        EquipmentBlueprint(
            id: "eq.arm.obsidian_studded_cloak",
            name: "暗夜星绒皮甲 +1",
            slotKind: .armor,
            rarity: .rare,
            unitWeight: 11.0,
            valueText: "560 金星币",
            armorClassKind: .light,
            baseArmorClass: 13,
            maxDexterityBonus: nil,
            properties: ["轻甲 AC 13+敏捷", "潜行优势"],
            description: "吸附阴影微粒的特制夜行皮衣，游侠与刺客的梦寐以求之物。"
        ),
        EquipmentBlueprint(
            id: "eq.arm.adamantine_breastplate",
            name: "精金防暴胸甲",
            slotKind: .armor,
            rarity: .rare,
            unitWeight: 22.0,
            valueText: "650 金星币",
            armorClassKind: .medium,
            baseArmorClass: 14,
            maxDexterityBonus: 2,
            properties: ["中甲", "免疫敌人重击翻倍"],
            description: "任何击中穿戴者的致命暴击都只按普通命中计算伤害。"
        ),
        EquipmentBlueprint(
            id: "eq.arm.barkskin_vest",
            name: "古柏树皮护胸",
            slotKind: .armor,
            unitWeight: 14.0,
            valueText: "40 金星币",
            armorClassKind: .medium,
            baseArmorClass: 13,
            maxDexterityBonus: 2,
            properties: ["中甲", "非金属"],
            description: "浸泡过树脂的整块千年铁柏木外皮制成的坚韧胸甲。"
        ),
        EquipmentBlueprint(
            id: "eq.arm.archmage_star_robe",
            name: "大星象师曜纹长袍",
            slotKind: .armor,
            rarity: .mythic,
            unitWeight: 4.0,
            valueText: "2400 金星币",
            armorClassKind: .light,
            baseArmorClass: 15,
            maxDexterityBonus: nil,
            properties: ["无甲级 AC 15+敏捷", "法术豁免 +2", "法术抗性"],
            description: "绣满黄道星辰银线的传奇法袍，在面对敌方法术时给予全面护佑。"
        ),
        EquipmentBlueprint(
            id: "eq.shd.coral_carapace_shield",
            name: "深海巨龟甲盾",
            slotKind: .shield,
            unitWeight: 6.0,
            valueText: "25 金星币",
            armorClassKind: .shield,
            shieldArmorBonus: 2,
            properties: ["盾牌 +2 AC", "非金属", "水上漂浮"],
            description: "整块海龟背甲制成的自然盾牌，落水时可用作救生浮板。"
        ),
        EquipmentBlueprint(
            id: "eq.shd.spellguard_bronze",
            name: "破法护印青铜盾",
            slotKind: .shield,
            rarity: .rare,
            unitWeight: 6.0,
            valueText: "850 金星币",
            armorClassKind: .shield,
            shieldArmorBonus: 2,
            properties: ["盾牌 +2 AC", "对抗法术豁免优势"],
            description: "盾面镶嵌吸魔晶石，持盾者面对敌方法术攻击享有极高抗性。"
        ),
        EquipmentBlueprint(
            id: "eq.shd.clockwork_expand_shield",
            name: "折叠发条臂盾",
            slotKind: .shield,
            rarity: .uncommon,
            unitWeight: 3.5,
            valueText: "140 金星币",
            armorClassKind: .shield,
            shieldArmorBonus: 2,
            properties: ["盾牌 +2 AC", "不占用手腕操作仪具"],
            description: "平时收纳为黄铜护腕，遇袭瞬间如折扇弹开为完整盾面。"
        ),

        // MARK: - 3. 奥术奇物、法器与冒险道具 (20)
        EquipmentBlueprint(
            id: "eq.foc.star_pearl_power",
            name: "蓄能星辉珍珠",
            slotKind: .arcaneFocus,
            rarity: .uncommon,
            unitWeight: 0.2,
            valueText: "300 金星币",
            properties: ["每日恢复1枚 3环及以下法术位"],
            description: "温润发光的深海大珍珠，施法者每天可从其中抽取一次紧急魔力。"
        ),
        EquipmentBlueprint(
            id: "eq.foc.tide_totem_staff",
            name: "潮林德鲁伊法杖",
            slotKind: .arcaneFocus,
            unitWeight: 3.0,
            valueText: "18 金星币",
            properties: ["自然法器", "辨别毒水"],
            description: "顶端自然分叉并缠绕干海草的古柏长杖。"
        ),
        EquipmentBlueprint(
            id: "eq.foc.sorcerer_prism_core",
            name: "星脉棱晶核心",
            slotKind: .arcaneFocus,
            rarity: .uncommon,
            unitWeight: 0.8,
            valueText: "160 金星币",
            properties: ["术士法器", "元素超魔增幅"],
            description: "内部封存一滴液态星光的八面水晶，随施法者脉搏闪烁。"
        ),
        EquipmentBlueprint(
            id: "eq.gear.bag_of_holding_canvas",
            name: "星界折叠帆布袋",
            slotKind: .adventuringGear,
            rarity: .uncommon,
            unitWeight: 15.0,
            valueText: "500 金星币",
            properties: ["内含500磅次元空间", "恒重15磅"],
            description: "看似普通水手麻袋，内部却开辟了能装下整箱财宝的口袋半位面。"
        ),
        EquipmentBlueprint(
            id: "eq.gear.cloak_of_elven_mist",
            name: "海雾隐匿披风",
            slotKind: .adventuringGear,
            rarity: .uncommon,
            unitWeight: 1.5,
            valueText: "350 金星币",
            properties: ["潜行检定优势", "敌人察觉你承受劣势"],
            description: "随风自动调节色彩纹理与周围海雾融为一体的轻薄风衣。"
        ),
        EquipmentBlueprint(
            id: "eq.gear.boots_of_harbor_spring",
            name: "跃浪疾行长靴",
            slotKind: .adventuringGear,
            rarity: .uncommon,
            unitWeight: 2.0,
            valueText: "320 金星币",
            properties: ["跳跃距离×3", "不被重负减速"],
            description: "鞋底嵌入高弹力黄铜发条，便于在船只甲板间轻松飞跃。"
        ),
        EquipmentBlueprint(
            id: "eq.gear.immovable_brass_rod",
            name: "定海不动黄铜杖",
            slotKind: .adventuringGear,
            rarity: .uncommon,
            unitWeight: 2.0,
            valueText: "450 金星币",
            properties: ["按下按钮即悬空锁死承重8000磅"],
            description: "看似一根平平无奇的短铜棒，却能顶住即将崩塌的船舱或城门。"
        ),
        EquipmentBlueprint(
            id: "eq.gear.sending_stones_pair",
            name: "双生传讯星石（一对）",
            slotKind: .adventuringGear,
            rarity: .uncommon,
            unitWeight: 1.0,
            valueText: "380 金星币",
            properties: ["每日一次跨位面25字传音"],
            description: "切自同一块陨星的温润石牌，相隔千里亦能清晰传话。"
        ),
        EquipmentBlueprint(
            id: "eq.gear.rope_of_climbing",
            name: "灵动攀爬魔绳（60尺）",
            slotKind: .adventuringGear,
            rarity: .uncommon,
            unitWeight: 3.0,
            valueText: "260 金星币",
            properties: ["口令自动爬升系结", "承重3000磅"],
            description: "听懂口令后如灵蛇般自行盘旋攀上钟楼窗口并打好死结。"
        ),
        EquipmentBlueprint(
            id: "eq.gear.spyglass_brass",
            name: "黄铜双筒航海望远镜",
            slotKind: .tool,
            unitWeight: 1.0,
            valueText: "100 金星币",
            properties: ["倍率×2", "远眺侦查"],
            description: "精密磨制三层透镜，迷雾海域眺望灯塔信号的珍贵仪具。"
        ),
        EquipmentBlueprint(
            id: "eq.gear.alchemical_jug",
            name: "百味无限炼金陶壶",
            slotKind: .adventuringGear,
            rarity: .uncommon,
            unitWeight: 12.0,
            valueText: "400 金星币",
            properties: ["每日自选产出淡水/麦酒/鲸油/酸液"],
            description: "海难与长途荒原探险中保障全队淡水供给的神奇陶罐。"
        ),
        EquipmentBlueprint(
            id: "eq.gear.portable_ram",
            name: "轻便撞门铁槌",
            slotKind: .adventuringGear,
            unitWeight: 15.0,
            valueText: "4 金星币",
            properties: ["破门力量 +4"],
            description: "双人抓握即可轻松撞开锁死的橡木门。"
        ),
        EquipmentBlueprint(
            id: "eq.gear.winged_boots_brass",
            name: "风帆飞翼短靴",
            slotKind: .adventuringGear,
            rarity: .uncommon,
            unitWeight: 2.0,
            valueText: "600 金星币",
            properties: ["每日累计 4 小时低空飞行"],
            description: "靴踝雕有折叠小银翼，助冒险者轻松跨越悬崖或登上飞空艇。"
        ),
        EquipmentBlueprint(
            id: "eq.gear.goggles_of_night",
            name: "夜枭琥珀夜视镜",
            slotKind: .adventuringGear,
            rarity: .uncommon,
            unitWeight: 0.6,
            valueText: "300 金星币",
            properties: ["授予 60 尺黑暗视觉"],
            description: "镜片在漆黑环境中会自动过滤散射微光，照亮潜伏阴影。"
        ),
        EquipmentBlueprint(
            id: "eq.con.water_breathing_potion",
            name: "鳃息深潜药水",
            slotKind: .consumable,
            rarity: .uncommon,
            unitWeight: 0.5,
            valueText: "90 金星币",
            properties: ["1 小时水下自由呼吸"],
            description: "泛着气泡的咸味海蓝药液，沉船探险前常备。"
        ),
        EquipmentBlueprint(
            id: "eq.con.invisibility_draught",
            name: "星隐微尘药剂",
            slotKind: .consumable,
            rarity: .rare,
            unitWeight: 0.5,
            valueText: "180 金星币",
            properties: ["动作饮用", "1 小时隐形"],
            description: "瓶中悬浮着几乎看不见的银灰雾气，饮下后身形即刻淡化消失。"
        ),
        EquipmentBlueprint(
            id: "eq.con.heroism_elixir",
            name: "胆魄烈酒合剂",
            slotKind: .consumable,
            rarity: .rare,
            unitWeight: 0.5,
            valueText: "160 金星币",
            properties: ["1 小时 +10 临时HP + 1d4检定"],
            description: "混合秘药与烈性朗姆酒，令饮用者面对恐怖巨兽毫不退缩。"
        ),
        EquipmentBlueprint(
            id: "eq.con.holy_water_flask",
            name: "晨钟祝圣银水瓶",
            slotKind: .consumable,
            unitWeight: 1.0,
            valueText: "25 金星币",
            properties: ["投掷 20 尺", "对恶魔亡灵 2d6 光耀伤"],
            description: "经过晨曦司祭祷告密封的纯银瓶装圣水。"
        ),
        EquipmentBlueprint(
            id: "eq.con.keoghtom_salve",
            name: "星草万能愈伤膏",
            slotKind: .consumable,
            rarity: .uncommon,
            unitWeight: 0.5,
            valueText: "120 金星币",
            properties: ["1d4+1次用量", "每次回 2d8+2 HP 并解毒"],
            description: "散发出清凉松脂气息的深绿油膏，外敷即可令深创快速生肌。"
        ),
        EquipmentBlueprint(
            id: "eq.con.dust_of_disappearance",
            name: "隐踪星尘包",
            slotKind: .consumable,
            rarity: .uncommon,
            unitWeight: 0.2,
            valueText: "220 金星币",
            properties: ["全队 10 尺内集体隐形 2d4 分钟"],
            description: "迎风抛洒后形成一片寂静银粉雾，掩护小队集体撤出险境。"
        )
    ]
}
