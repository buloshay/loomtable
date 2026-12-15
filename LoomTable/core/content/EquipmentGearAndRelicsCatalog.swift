//
//  EquipmentGearAndRelicsCatalog.swift
//  LoomTable
//
//  【职责说明】：收录「织局 LoomTable」100% 原创仪具工具、奥术法器、冒险杂物与炼金消耗品，并合并统一 `EquipmentCatalog`。
//  【设计模式】：静态目录注册表 + 聚合外观。
//  【设计原则】：遵循单一职责原则 (SRP) 与版权原创红线。
//

import Foundation

/// 【职责说明】：提供仪具、法器、冒险用品与消耗品蓝图。
/// 【设计模式】：静态目录。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum EquipmentGearAndRelicsCatalog {

    // MARK: - 1. 专业仪具工具

    public static let tools: [EquipmentBlueprint] = [
        EquipmentBlueprint(
            id: "eq.tool.pocket_astrolabe",
            name: "袖珍黄铜星盘",
            slotKind: .tool,
            unitWeight: 1.5,
            valueText: "25 金星币",
            properties: ["星象测算", "航海定位"],
            description: "多层嵌套可旋转黄铜星环，可在大雾天粗略校准星位与潮汐时间。"
        ),
        EquipmentBlueprint(
            id: "eq.tool.universal_pickset",
            name: "万能铜丝撬锁组",
            slotKind: .tool,
            unitWeight: 1.0,
            valueText: "25 金星币",
            properties: ["机关破解", "精细撬锁"],
            description: "含 14 种弧度探针、扭力扳片与一面可伸缩小铜镜。"
        ),
        EquipmentBlueprint(
            id: "eq.tool.alchemy_belt_kit",
            name: "便携炼金试剂箱",
            slotKind: .tool,
            unitWeight: 6.0,
            valueText: "50 金星币",
            properties: ["调剂合药", "毒物鉴识"],
            description: "内置防震绒槽玻璃瓶、微型酒精灯与铜制滴定管。"
        ),
        EquipmentBlueprint(
            id: "eq.tool.clockwork_toolkit",
            name: "司钟齿轮维修盒",
            slotKind: .tool,
            unitWeight: 5.0,
            valueText: "40 金星币",
            properties: ["发条修缮", "精密焊锡"],
            description: "内含微型扳手、钟表油壶、游丝镊与备用黄铜齿片。"
        ),
        EquipmentBlueprint(
            id: "eq.tool.sleuth_forensic_kit",
            name: "秘档勘察放大镜组",
            slotKind: .tool,
            unitWeight: 2.0,
            valueText: "30 金星币",
            properties: ["迹证采集", "墨迹鉴别"],
            description: "折叠双倍放大镜、粉末刷、拓印蜡纸与便携测距尺。"
        ),
        EquipmentBlueprint(
            id: "eq.tool.first_aid_satchel",
            name: "战地止血急救包",
            slotKind: .tool,
            unitWeight: 3.0,
            valueText: "5 金星币",
            properties: ["稳定伤势", "10 次用量"],
            description: "干净亚麻绷带、止血海草粉、夹板与烈酒消毒瓶。"
        ),
        EquipmentBlueprint(
            id: "eq.tool.silver_quill_set",
            name: "银墨羽毛笔与羊皮卷筒",
            slotKind: .tool,
            unitWeight: 1.0,
            valueText: "8 金星币",
            properties: ["防潮书写", "古文拓录"],
            description: "防水墨水瓶、三支裁剪精良的渡鸦羽笔与密封黄铜卷筒。"
        ),
        EquipmentBlueprint(
            id: "eq.tool.ten_string_lyre",
            name: "十弦旅人风琴",
            slotKind: .tool,
            unitWeight: 2.5,
            valueText: "35 金星币",
            properties: ["乐器法器", "音律共鸣"],
            description: "红木共鸣箱体经海盐防腐处理，高音通透明亮。"
        ),
        EquipmentBlueprint(
            id: "eq.tool.war_brass_horn",
            name: "铜管战信号角",
            slotKind: .tool,
            unitWeight: 2.0,
            valueText: "15 金星币",
            properties: ["远距传讯", "鼓舞士气"],
            description: "吹响时穿透海雾半里而不散，适合战阵协同。"
        ),
        EquipmentBlueprint(
            id: "eq.tool.navigator_compass",
            name: "双轴水银罗盘",
            slotKind: .tool,
            unitWeight: 0.8,
            valueText: "20 金星币",
            properties: ["抗磁干扰", "地下定向"],
            description: "双环万向支架使指针在颠簸船舱或矿洞中依旧稳固。"
        ),
        EquipmentBlueprint(
            id: "eq.tool.cartographer_kit",
            name: "测绘师等高线仪具",
            slotKind: .tool,
            unitWeight: 4.0,
            valueText: "22 金星币",
            properties: ["绘图", "地形勘察"],
            description: "圆规、炭笔、比例尺与折叠羊皮草图板。"
        ),
        EquipmentBlueprint(
            id: "eq.tool.disguise_case",
            name: "千面易容皮匣",
            slotKind: .tool,
            unitWeight: 3.0,
            valueText: "25 金星币",
            properties: ["伪装易容", "染发粉膏"],
            description: "各色油彩、假须鬓、修眉剪与几枚常见港口通行铜牌。"
        ),
        EquipmentBlueprint(
            id: "eq.tool.herbal_pouch",
            name: "采药师干燥皮囊",
            slotKind: .tool,
            unitWeight: 2.0,
            valueText: "10 金星币",
            properties: ["草药辨识", "解毒制备"],
            description: "带透风铜网的多格草药囊，保证采集样本不霉变。"
        ),
        EquipmentBlueprint(
            id: "eq.tool.wax_seal_kit",
            name: "外交官火漆印章匣",
            slotKind: .tool,
            unitWeight: 1.5,
            valueText: "18 金星币",
            properties: ["文书封缄", "真伪查验"],
            description: "朱砂火漆蜡条、铜勺与可更换星纹印模。"
        )
    ]

    // MARK: - 2. 奥术法器与圣徽

    public static let arcaneFocuses: [EquipmentBlueprint] = [
        EquipmentBlueprint(
            id: "eq.foc.observation_lens",
            name: "星矩观测水晶透镜",
            slotKind: .arcaneFocus,
            rarity: .uncommon,
            unitWeight: 1.0,
            valueText: "30 金星币",
            properties: ["奥术法器", "聚光增幅"],
            description: "镶嵌在黄铜折框中的打磨星晶，作为施法引导媒介。"
        ),
        EquipmentBlueprint(
            id: "eq.foc.dawn_bell_emblem",
            name: "晨曦小铜铃圣徽",
            slotKind: .arcaneFocus,
            unitWeight: 0.5,
            valueText: "15 金星币",
            properties: ["神术圣徽", "佩戴或嵌盾"],
            description: "清脆的镀金圣铃，司祭与誓卫祷告时用以共鸣。"
        ),
        EquipmentBlueprint(
            id: "eq.foc.abyss_lantern",
            name: "沉星古铜提灯",
            slotKind: .arcaneFocus,
            rarity: .uncommon,
            unitWeight: 2.0,
            valueText: "45 金星币",
            properties: ["契约法器", "幽蓝冷光"],
            description: "灯芯内封存一缕微弱深海磷火，防水防风。"
        ),
        EquipmentBlueprint(
            id: "eq.foc.wilds_totem",
            name: "林渊雕骨星图符",
            slotKind: .arcaneFocus,
            unitWeight: 0.5,
            valueText: "10 金星币",
            properties: ["自然法器", "猎印共鸣"],
            description: "以落角鹿骨雕刻星辰连线制成的护身导引物。"
        ),
        EquipmentBlueprint(
            id: "eq.foc.spellbook_vellum",
            name: "黄铜锁扣羊皮法术典",
            slotKind: .arcaneFocus,
            unitWeight: 3.0,
            valueText: "50 金星币",
            properties: ["100 页防潮羊皮", "铜锁防窥"],
            description: "空白与已抄录咒文交织的厚重手抄典籍。"
        ),
        EquipmentBlueprint(
            id: "eq.foc.component_pouch",
            name: "施法材料分格腰包",
            slotKind: .arcaneFocus,
            unitWeight: 2.0,
            valueText: "25 金星币",
            properties: ["零碎施法材料全覆盖"],
            description: "二十四个防水小抽袋，分门别类装着硫磺、星砂与铜丝。"
        ),
        EquipmentBlueprint(
            id: "eq.foc.monolith_prayer_beads",
            name: "磐石铜铃念珠",
            slotKind: .arcaneFocus,
            unitWeight: 0.5,
            valueText: "12 金星币",
            properties: ["静心聚气", "武僧饰物"],
            description: "九颗打磨光滑的黑铁珠与三枚微型响铃串成。"
        ),
        EquipmentBlueprint(
            id: "eq.foc.clockwork_automaton_bird",
            name: "发条侦察铜雀",
            slotKind: .arcaneFocus,
            rarity: .rare,
            unitWeight: 1.5,
            valueText: "140 金星币",
            properties: ["工匠法器", "滑翔 60 尺"],
            description: "上紧发条后可振翅短途飞掠，传递简短口信或诱敌。"
        )
    ]

    // MARK: - 3. 冒险杂物与消耗品

    public static let gearAndConsumables: [EquipmentBlueprint] = [
        EquipmentBlueprint(
            id: "eq.gear.hemp_rope_30",
            name: "三十尺防潮麻绳",
            slotKind: .adventuringGear,
            unitWeight: 5.0,
            valueText: "1 金星币",
            properties: ["承重 300 磅", "攀爬必备"],
            description: "浸泡过松脂的高强度麻绳，湿水后仍保留良好摩擦力。"
        ),
        EquipmentBlueprint(
            id: "eq.gear.zipline_grapnel",
            name: "折叠滑索铁爪",
            slotKind: .adventuringGear,
            unitWeight: 4.0,
            valueText: "4 金星币",
            properties: ["屋脊滑索", "四爪锁定"],
            description: "可收拢挂在腰间的锻钢爪钩，配合滑轮组迅速横渡街道。"
        ),
        EquipmentBlueprint(
            id: "eq.gear.gas_storm_lantern",
            name: "防风煤气提灯",
            slotKind: .adventuringGear,
            unitWeight: 2.0,
            valueText: "10 金星币",
            properties: ["30 尺明亮 / 60 尺微光", "防暴风"],
            description: "厚玻璃护罩与可控黄铜风门，倾倒时自动切断燃料。"
        ),
        EquipmentBlueprint(
            id: "eq.gear.traveler_cloak",
            name: "防风油布旅行斗篷",
            slotKind: .adventuringGear,
            unitWeight: 2.5,
            valueText: "4 金星币",
            properties: ["遮雨", "双面配色伪装"],
            description: "外层暗石灰防雨、内层深海蓝，翻面即可快速混入人群。"
        ),
        EquipmentBlueprint(
            id: "eq.gear.field_notebook",
            name: "防水速写调查手札",
            slotKind: .adventuringGear,
            unitWeight: 0.8,
            valueText: "3 金星币",
            properties: ["铅笔槽", "线索记录"],
            description: "内含网格线与星历索引页，方便记录证言与地图。"
        ),
        EquipmentBlueprint(
            id: "eq.gear.explorer_pack",
            name: "冒险者远征背囊组",
            slotKind: .adventuringGear,
            unitWeight: 14.0,
            valueText: "12 金星币",
            properties: ["睡袋", "火石", "5日干粮", "水囊"],
            description: "经历风霜检验的基础野外露营与行军套组。"
        ),
        EquipmentBlueprint(
            id: "eq.gear.iron_crowbar",
            name: "短柄破门撬棍",
            slotKind: .adventuringGear,
            unitWeight: 5.0,
            valueText: "2 金星币",
            properties: ["力量撬门优势"],
            description: "扁平鸭嘴头铁撬，对付卡死的货箱与旧铁门极有效。"
        ),
        EquipmentBlueprint(
            id: "eq.gear.mirror_steel",
            name: "袖珍抛光钢镜",
            slotKind: .adventuringGear,
            unitWeight: 0.5,
            valueText: "5 金星币",
            properties: ["拐角窥视", "光线信号"],
            description: "不会碎裂的精磨小钢镜，探查狭窄门缝必备。"
        ),
        EquipmentBlueprint(
            id: "eq.gear.copper_bell_wire",
            name: "警戒铜铃绊线组",
            slotKind: .adventuringGear,
            unitWeight: 1.0,
            valueText: "3 金星币",
            properties: ["营地预警"],
            description: "细铜线与三只轻声预警铃，休整露营时守护营地边界。"
        ),
        EquipmentBlueprint(
            id: "eq.gear.diving_goggles",
            name: "黄铜密封防风镜",
            slotKind: .adventuringGear,
            unitWeight: 0.6,
            valueText: "6 金星币",
            properties: ["防强风粉尘", "火花防护"],
            description: "皮垫圈紧密贴合眼眶，机械师与海员常备。"
        ),
        EquipmentBlueprint(
            id: "eq.gear.climbing_pitons",
            name: "登山铁楔（10枚）与小锤",
            slotKind: .adventuringGear,
            unitWeight: 3.0,
            valueText: "3 金星币",
            properties: ["岩壁锚点"],
            description: "为绳索提供稳固的岩缝固定点。"
        ),
        // --- 消耗品 ---
        EquipmentBlueprint(
            id: "eq.con.crimson_healing_vial",
            name: "初阶赤红愈合药剂",
            slotKind: .consumable,
            rarity: .common,
            unitWeight: 0.5,
            valueText: "50 金星币",
            properties: ["动作饮用", "回复 2d4+2 HP"],
            description: "散发淡淡肉桂与海盐味的宝石红药水，能迅速封合浅表创口。"
        ),
        EquipmentBlueprint(
            id: "eq.con.greater_healing_vial",
            name: "浓缩秘传愈合药剂",
            slotKind: .consumable,
            rarity: .uncommon,
            unitWeight: 0.5,
            valueText: "150 金星币",
            properties: ["动作饮用", "回复 4d4+4 HP"],
            description: "炼金公会高阶秘方，可令重伤者迅速恢复行动力。"
        ),
        EquipmentBlueprint(
            id: "eq.con.antitoxin_amber",
            name: "琥珀清毒合剂",
            slotKind: .consumable,
            unitWeight: 0.3,
            valueText: "50 金星币",
            properties: ["1 小时毒抗优势"],
            description: "对蛇毒、沼气与海怪麻痹液有显著对抗效用。"
        ),
        EquipmentBlueprint(
            id: "eq.con.signal_flare_cartridge",
            name: "星光信号焰火弹（3发）",
            slotKind: .consumable,
            unitWeight: 1.0,
            valueText: "12 金星币",
            properties: ["高空照明", "致盲干扰"],
            description: "发射后在三百尺高空悬停亮起十秒钟，划破浓雾。"
        ),
        EquipmentBlueprint(
            id: "eq.con.alchemist_ember_flask",
            name: "炼金余烬爆裂瓶",
            slotKind: .consumable,
            unitWeight: 1.0,
            valueText: "50 金星币",
            properties: ["投掷 20 尺", "1d4 持续火焰"],
            description: "玻璃瓶破碎接触空气后立即燃起粘稠火油。"
        ),
        EquipmentBlueprint(
            id: "eq.con.smoke_pellet_pack",
            name: "海雾烟幕弹（2枚）",
            slotKind: .consumable,
            unitWeight: 0.8,
            valueText: "30 金星币",
            properties: ["半径 15 尺重度遮蔽"],
            description: "砸地即喷出浓密冷白烟雾，掩护斥候脱离接触。"
        ),
        EquipmentBlueprint(
            id: "eq.con.lamp_oil_flask",
            name: "精炼鲸油壶",
            slotKind: .consumable,
            unitWeight: 1.0,
            valueText: "2 银星币",
            properties: ["续航 6 小时"],
            description: "无黑烟的高燃点灯油，亦可在危急时浇洒地面引燃。"
        ),
        EquipmentBlueprint(
            id: "eq.con.caltrops_pouch",
            name: "铁蒺藜布袋（20枚）",
            slotKind: .consumable,
            unitWeight: 2.0,
            valueText: "1 金星币",
            properties: ["封锁 5 尺方格", "迟缓追兵"],
            description: "撒于狭窄走廊或阶梯背后，拖延追击脚步。"
        ),
        EquipmentBlueprint(
            id: "eq.con.solder_flux_bottle",
            name: "快速焊锡与酸蚀剂",
            slotKind: .consumable,
            unitWeight: 1.2,
            valueText: "15 金星币",
            properties: ["金属修补", "腐蚀铜锁"],
            description: "机械师随身耗材，可修补机关或悄无声息熔断铜栓。"
        ),
        EquipmentBlueprint(
            id: "eq.con.clarity_tea_tin",
            name: "安神薄荷星叶茶盒",
            slotKind: .consumable,
            unitWeight: 0.4,
            valueText: "8 金星币",
            properties: ["短休舒缓", "5 份用量"],
            description: "微苦回甘的草木干叶，有助于调查员在恐怖目击后稳住心神。"
        )
    ]
}

/// 【职责说明】：统一聚合全应用所有原创装备目录，提供按 ID、槽位或关键字检索能力。
/// 【设计模式】：外观聚合目录 (Catalog Facade)。
/// 【设计原则】：遵循单一职责原则 (SRP) 与迪米特法则 (LoD)。
public enum EquipmentCatalog {
    public static let allItems: [EquipmentBlueprint] =
        EquipmentWeaponsAndArmorCatalog.weapons +
        EquipmentWeaponsAndArmorCatalog.armorsAndShields +
        EquipmentGearAndRelicsCatalog.tools +
        EquipmentGearAndRelicsCatalog.arcaneFocuses +
        EquipmentGearAndRelicsCatalog.gearAndConsumables +
        EquipmentMagicAndRelicsCatalog.items

    private static let byIdMap: [String: EquipmentBlueprint] = Dictionary(
        uniqueKeysWithValues: allItems.map { ($0.id, $0) }
    )

    /// 【业务意图】：根据目录唯一键精确检索装备蓝图。
    public static func item(id: String) -> EquipmentBlueprint? {
        byIdMap[id]
    }

    /// 【业务意图】：将一批目录 ID 转换为可直接装备的初始行囊条目（默认自动穿戴第一件护甲、盾牌与主手武器）。
    public static func makeStarterLoadout(fromIds ids: [String]) -> [CharacterEquipmentEntry] {
        var hasEquippedArmor = false
        var hasEquippedShield = false
        var equippedWeaponCount = 0

        return ids.compactMap { id in
            guard let blueprint = item(id: id) else { return nil }
            var shouldEquip = false
            switch blueprint.slotKind {
            case .armor:
                if !hasEquippedArmor {
                    shouldEquip = true
                    hasEquippedArmor = true
                }
            case .shield:
                if !hasEquippedShield {
                    shouldEquip = true
                    hasEquippedShield = true
                }
            case .weapon:
                if equippedWeaponCount < 2 {
                    shouldEquip = true
                    equippedWeaponCount += 1
                }
            case .arcaneFocus:
                shouldEquip = true
            case .tool, .adventuringGear, .consumable:
                shouldEquip = false
            }
            return blueprint.makeEquipmentEntry(equipped: shouldEquip, quantity: 1)
        }
    }
}
