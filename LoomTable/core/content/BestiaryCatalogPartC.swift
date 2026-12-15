//
//  BestiaryCatalogPartC.swift
//  LoomTable
//
//  【职责说明】：原创生物与对手模板库第三卷（14 种）：林野秘境精怪（5 种）+ 烬炉元素异体（5 种）+ 星渊教团与霸主（4 种），全库共计 44 种。
//  【设计模式】：静态目录分片。
//  【设计原则】：遵循单一职责原则 (SRP) 与原创版权零风险原则。
//

import Foundation

public enum BestiaryCatalogPartC {

    public static let entries: [OriginalCreatureTemplate] = [
        // MARK: - 林野秘境精怪（5 种）
        OriginalCreatureTemplate(
            id: "wild.spore_lynx",
            name: "荧菇影豹",
            epithet: "暮雾林间伏猎手",
            category: .mistyWilderness,
            sizeTier: .medium,
            roleTag: .lurker,
            challengeRating: 1,
            experienceValue: 200,
            armorClass: 14,
            maxHP: 28,
            hitDiceExpression: "4d8+10",
            speedText: "45 尺 · 攀爬 30 尺",
            initiativeBonus: 4,
            strScore: 13, dexScore: 18, conScore: 13, intScore: 4, wisScore: 14, chaScore: 7,
            damageProfile: DamageAffinityProfile(relations: [.venom: .resistant, .flame: .vulnerable]),
            senses: "微光视觉 90 尺",
            languages: "无",
            traits: [
                CreatureTrait(name: "孢子影步", description: "从枝桠扑击命中目标后，背脊散出迷幻菌粉令自身获得半掩护效果。")
            ],
            actions: [
                CreatureAction(name: "利爪飞扑", attackExpression: "1d20+6", damageExpression: "1d8+4", damageType: .slashing, summary: "移动 20 尺后扑击命中可令目标过 DC 12 力量豁免，否则「倒地」。"),
                CreatureAction(name: "致昏菌孢抖落", saveAttributeKey: "CON", saveDC: 12, summary: "10 尺范围孢子云，失败者陷入「迷乱」1 轮。")
            ],
            loreSummary: "脊背与耳尖生长着淡青荧光伞菌的敏捷野猫，常在古树苔藓间无声穿行。",
            tacticsNote: "优先伏击队尾掉队成员，遇到明火会迅速跳上树梢脱离。"
        ),

        OriginalCreatureTemplate(
            id: "wild.thorn_stag",
            name: "荆棘冠古鹿",
            epithet: "密林巡疆守护灵",
            category: .mistyWilderness,
            sizeTier: .large,
            roleTag: .warden,
            challengeRating: 4,
            experienceValue: 1100,
            armorClass: 16,
            maxHP: 76,
            hitDiceExpression: "9d10+26",
            speedText: "45 尺",
            initiativeBonus: 3,
            strScore: 18, dexScore: 16, conScore: 16, intScore: 9, wisScore: 16, chaScore: 14,
            damageProfile: DamageAffinityProfile(relations: [.piercing: .resistant, .venom: .resistant, .flame: .vulnerable]),
            senses: "自然感知 90 尺",
            languages: "木灵古语（仅理解）",
            legendaryTier: .elite,
            traits: [
                CreatureTrait(name: "蔓藤缠绕领域", description: "古鹿踏过的 15 尺草木地面会瞬间生长倒刺荆棘，使敌方单位移动耗费翻倍。")
            ],
            actions: [
                CreatureAction(name: "橡木铁角冲撞", attackExpression: "1d20+7", damageExpression: "2d10+4", damageType: .piercing, summary: "冲锋击飞目标 10 尺并附加「流血」。"),
                CreatureAction(name: "缚足荆蔓召唤", damageExpression: "2d6", damageType: .piercing, saveAttributeKey: "STR", saveDC: 14, summary: "20 尺范围内刺藤突刺，豁免失败者被「束缚」。")
            ],
            loreSummary: "双角宛如活体铁荆棘编织而成的巨型白鹿，守护着被外人踏足的远古圣泉。",
            tacticsNote: "先用缚足荆蔓控制近战推进，再高速穿插顶撞脆皮角色。"
        ),

        OriginalCreatureTemplate(
            id: "wild.amber_wasp_queen",
            name: "琥珀毒蜂后",
            epithet: "树脂巢穴女皇",
            category: .mistyWilderness,
            sizeTier: .large,
            roleTag: .skirmisher,
            challengeRating: 5,
            experienceValue: 1800,
            armorClass: 16,
            maxHP: 84,
            hitDiceExpression: "10d10+29",
            speedText: "20 尺 · 飞行 50 尺",
            initiativeBonus: 4,
            strScore: 14, dexScore: 18, conScore: 16, intScore: 6, wisScore: 14, chaScore: 8,
            damageProfile: DamageAffinityProfile(relations: [.venom: .immune, .acid: .resistant, .sonic: .vulnerable]),
            conditionImmunities: ["中毒"],
            senses: "复眼震颤 60 尺",
            languages: "信息素虫群共振",
            traits: [
                CreatureTrait(name: "凝脂护茧", description: "分泌金色粘稠松脂裹住受伤部位，回合结束回复 5 点临时 HP。")
            ],
            actions: [
                CreatureAction(name: "黄金尾针突刺", attackExpression: "1d20+7", damageExpression: "2d8+4", damageType: .piercing, summary: "附带 2d6 蚀毒伤与「中毒」状态（DC 14 体质豁免）。"),
                CreatureAction(name: "粘琥珀喷射", saveAttributeKey: "DEX", saveDC: 14, summary: "喷出速凝树脂封锁敌人双脚，失败者被「束缚」。")
            ],
            loreSummary: "腹节如透明金色琥珀般晶莹的巨型蜂后，巢穴中封存着无数迷途猎人的佩剑。",
            tacticsNote: "高频振翅惧怕强烈声波震荡，远程集火击落其飞行优势。"
        ),

        OriginalCreatureTemplate(
            id: "wild.bog_whisperer",
            name: "沼泽千面低语树精",
            epithet: "朽木魅惑妖",
            category: .mistyWilderness,
            sizeTier: .large,
            roleTag: .controller,
            challengeRating: 6,
            experienceValue: 2300,
            armorClass: 15,
            maxHP: 102,
            hitDiceExpression: "12d10+36",
            speedText: "25 尺",
            initiativeBonus: 2,
            strScore: 17, dexScore: 12, conScore: 16, intScore: 14, wisScore: 17, chaScore: 18,
            damageProfile: DamageAffinityProfile(relations: [.psychic: .resistant, .bludgeoning: .resistant, .flame: .vulnerable, .slashing: .vulnerable]),
            conditionImmunities: ["魅惑", "恐惧"],
            senses: "真实感知 60 尺",
            languages: "通用语、木灵语、模仿熟人声音",
            legendaryTier: .elite,
            traits: [
                CreatureTrait(name: "记忆回声诱饵", description: "能完美复刻受害者已故亲友的呼救声，迫使 30 尺内闻声者进行 DC 15 感知豁免。")
            ],
            actions: [
                CreatureAction(name: "腐根鞭笞", attackExpression: "1d20+8", damageExpression: "2d8+4", damageType: .bludgeoning, summary: "15 尺长藤抽打并附带「擒抱」。"),
                CreatureAction(name: "迷雾幻境心智鞭", damageExpression: "4d6", damageType: .psychic, saveAttributeKey: "WIS", saveDC: 15, summary: "令目标陷入「魅惑」并强制向沼泽深处走去。")
            ],
            loreSummary: "盘踞在黑泥沼中央的老树精魄，树皮裂隙里嵌满过往旅者遗留的面具与怀表。",
            tacticsNote: "队伍需先打破其精神魅惑并用利斧与火把强攻树干核心。"
        ),

        OriginalCreatureTemplate(
            id: "wild.elder_treant_sentinel",
            name: "星冠古树守望者",
            epithet: "千年林海根脉",
            category: .mistyWilderness,
            sizeTier: .huge,
            roleTag: .apexBoss,
            challengeRating: 9,
            experienceValue: 5000,
            armorClass: 18,
            maxHP: 168,
            hitDiceExpression: "16d12+64",
            speedText: "25 尺",
            initiativeBonus: 0,
            strScore: 23, dexScore: 10, conScore: 20, intScore: 13, wisScore: 18, chaScore: 14,
            damageProfile: DamageAffinityProfile(relations: [.bludgeoning: .resistant, .piercing: .resistant, .flame: .vulnerable], flatReduction: 3),
            conditionImmunities: ["魅惑", "恐惧", "麻痹"],
            senses: "大地根脉感知 120 尺",
            languages: "古林语、通用语",
            legendaryTier: .legendary,
            traits: [
                CreatureTrait(name: "星辉树冠庇佑", description: "所有位于树荫下 30 尺内的森林盟友每回合回复 6 点 HP。")
            ],
            actions: [
                CreatureAction(name: "巨木树枝拍砸", attackExpression: "1d20+10", damageExpression: "3d10+6", damageType: .bludgeoning, summary: "震击地面并令目标「倒地」。"),
                CreatureAction(name: "古石投掷", attackExpression: "1d20+10", damageExpression: "3d8+6", damageType: .bludgeoning, summary: "射程 60/180 尺，砸毁掩体。"),
                CreatureAction(name: "盘根地震（传奇动作）", damageExpression: "3d6", damageType: .bludgeoning, saveAttributeKey: "DEX", saveDC: 16, isLegendaryAction: true, summary: "20 尺范围地面根须暴起，打断施法与远程瞄准。")
            ],
            loreSummary: "树冠上栖息着萤火虫与星象飞鸟的活化千年古木，既可作为残暴守护者，亦可被说服结盟。",
            tacticsNote: "如果能通过交涉避战是上策；交战时务必清除其树荫回血优势。"
        ),

        // MARK: - 烬炉元素异体（5 种）
        OriginalCreatureTemplate(
            id: "forge.cinder_imp",
            name: "煤渣飞火小魔",
            epithet: "锻炉火星窃贼",
            category: .forgeElemental,
            sizeTier: .tiny,
            roleTag: .skirmisher,
            challengeRating: 0.5,
            experienceValue: 100,
            armorClass: 13,
            maxHP: 16,
            hitDiceExpression: "3d6+6",
            speedText: "25 尺 · 飞行 35 尺",
            initiativeBonus: 3,
            strScore: 7, dexScore: 16, conScore: 12, intScore: 8, wisScore: 10, chaScore: 11,
            damageProfile: DamageAffinityProfile(relations: [.flame: .immune, .venom: .immune, .frost: .vulnerable]),
            conditionImmunities: ["灼烧", "中毒"],
            senses: "黑暗视觉 60 尺",
            languages: "火元素语、破碎通用语",
            actions: [
                CreatureAction(name: "火钳烫伤啄击", attackExpression: "1d20+5", damageExpression: "1d6+2", damageType: .flame, summary: "小概率点燃干燥衣角，施加「灼烧」。")
            ],
            loreSummary: "在地下黑铁炼炉烟囱中凝聚诞生的顽皮火灵，最喜欢偷咬工匠的矿石和酒壶。",
            tacticsNote: "成群骚扰后排，见势不妙立即钻入火盆躲避。"
        ),

        OriginalCreatureTemplate(
            id: "forge.slag_hound",
            name: "熔渣铁犬",
            epithet: "炉灰巡守猎兽",
            category: .forgeElemental,
            sizeTier: .medium,
            roleTag: .brute,
            challengeRating: 2,
            experienceValue: 450,
            armorClass: 15,
            maxHP: 45,
            hitDiceExpression: "6d8+18",
            speedText: "40 尺",
            initiativeBonus: 2,
            strScore: 16, dexScore: 14, conScore: 16, intScore: 4, wisScore: 12, chaScore: 6,
            damageProfile: DamageAffinityProfile(relations: [.flame: .immune, .slashing: .resistant, .frost: .vulnerable]),
            conditionImmunities: ["灼烧", "恐惧"],
            senses: "热感视觉 60 尺",
            languages: "无",
            traits: [
                CreatureTrait(name: "铁水体表", description: "任何使用非长柄近战兵器击中铁犬的单位，反受 1d4 烈焰灼烫。")
            ],
            actions: [
                CreatureAction(name: "白炽铁颚撕咬", attackExpression: "1d20+5", damageExpression: "2d6+3", damageType: .piercing, summary: "附带 1d6 烈焰伤害并点燃目标。"),
                CreatureAction(name: "熔火星喷", damageExpression: "2d8", damageType: .flame, saveAttributeKey: "DEX", saveDC: 12, summary: "15 尺锥形熔渣喷射。")
            ],
            loreSummary: "浑身由半凝固黑曜炉渣与赤红岩浆脉络构成的凶猛猎犬，常守卫矮人或机械师秘窟。",
            tacticsNote: "远程弓箭与冰霜法术可安全无伤击破，避免近战硬换反伤。"
        ),

        OriginalCreatureTemplate(
            id: "forge.anvil_guardian",
            name: "铸铁铁砧卫士",
            epithet: "炽热神匠造物",
            category: .forgeElemental,
            sizeTier: .large,
            roleTag: .warden,
            challengeRating: 5,
            experienceValue: 1800,
            armorClass: 18,
            maxHP: 98,
            hitDiceExpression: "11d10+38",
            speedText: "25 尺",
            initiativeBonus: 0,
            strScore: 20, dexScore: 9, conScore: 18, intScore: 7, wisScore: 11, chaScore: 6,
            damageProfile: DamageAffinityProfile(relations: [.flame: .immune, .venom: .immune, .psychic: .immune, .frost: .vulnerable], flatReduction: 3),
            conditionImmunities: ["灼烧", "中毒", "魅惑", "恐惧"],
            senses: "热能感知 60 尺",
            languages: "无",
            legendaryTier: .elite,
            traits: [
                CreatureTrait(name: "红热护甲熔融", description: "站在火坑或熔炉旁时，每回合自动恢复 8 点 HP。")
            ],
            actions: [
                CreatureAction(name: "千锤锻造重击", attackExpression: "1d20+8", damageExpression: "2d10+5", damageType: .bludgeoning, summary: "附带 1d8 烈焰震波，击碎盾牌防御（DC 14 体质或「震慑」1 轮）。"),
                CreatureAction(name: "震地火环", damageExpression: "3d8", damageType: .flame, saveAttributeKey: "DEX", saveDC: 14, isLegendaryAction: true, summary: "以重锤砸击地面激起 15 尺火浪。")
            ],
            loreSummary: "宛如一座行走的红热双头铁砧，双臂是两柄随时迸溅火星的重型锻锤。",
            tacticsNote: "将其引离熔岩与火炉地形，防止其持续再生。"
        ),

        OriginalCreatureTemplate(
            id: "forge.magma_weir_elemental",
            name: "流火风箱元素",
            epithet: "熔炉暴怒灵",
            category: .forgeElemental,
            sizeTier: .large,
            roleTag: .controller,
            challengeRating: 7,
            experienceValue: 2900,
            armorClass: 16,
            maxHP: 118,
            hitDiceExpression: "13d10+46",
            speedText: "35 尺 · 穿缝穿过火道",
            initiativeBonus: 3,
            strScore: 16, dexScore: 17, conScore: 17, intScore: 10, wisScore: 12, chaScore: 12,
            damageProfile: DamageAffinityProfile(relations: [.flame: .immune, .bludgeoning: .resistant, .slashing: .resistant, .frost: .vulnerable]),
            conditionImmunities: ["擒抱", "束缚", "麻痹", "中毒", "倒地", "灼烧"],
            senses: "黑暗视觉 90 尺",
            languages: "火元素语",
            legendaryTier: .elite,
            traits: [
                CreatureTrait(name: "烈焰旋风形态", description: "穿过敌方单位占据格时自动造成 2d6 烈焰灼伤并附加「灼烧」。")
            ],
            actions: [
                CreatureAction(name: "双焰鞭抽击", attackExpression: "1d20+8", damageExpression: "2d8+4", damageType: .flame, summary: "15 尺长距挥击，点燃沿途易燃物。"),
                CreatureAction(name: "炼狱风箱热浪", damageExpression: "5d6", damageType: .flame, saveAttributeKey: "CON", saveDC: 15, summary: "30 尺扇形灼热气浪，失败者「失明」并「灼烧」。")
            ],
            loreSummary: "吸收了整个地下冶炼厂百年余火而成形的高纯度等离子炎灵。",
            tacticsNote: "高机动游走型元素，小心它穿越后排直接点燃全队。"
        ),

        OriginalCreatureTemplate(
            id: "forge.pyroclast_colossus",
            name: "火山碎屑巨灵督军",
            epithet: "地脉烬炉主宰",
            category: .forgeElemental,
            sizeTier: .huge,
            roleTag: .apexBoss,
            challengeRating: 11,
            experienceValue: 7200,
            armorClass: 19,
            maxHP: 196,
            hitDiceExpression: "18d12+79",
            speedText: "30 尺",
            initiativeBonus: 1,
            strScore: 24, dexScore: 12, conScore: 21, intScore: 11, wisScore: 14, chaScore: 15,
            damageProfile: DamageAffinityProfile(relations: [.flame: .immune, .venom: .immune, .slashing: .resistant, .piercing: .resistant, .frost: .vulnerable]),
            conditionImmunities: ["灼烧", "魅惑", "恐惧", "麻痹", "中毒"],
            senses: "真视火光 90 尺",
            languages: "火元素语、古矮人语",
            legendaryTier: .legendary,
            traits: [
                CreatureTrait(name: "熔岩护城河", description: "巨灵周围 15 尺地面化作滚烫灰烬，非飞行单位停留结束回合受 2d6 烈焰。")
            ],
            actions: [
                CreatureAction(name: "陨铁炽焰巨斧", attackExpression: "1d20+11", damageExpression: "3d10+7", damageType: .slashing, summary: "附带 2d8 烈焰爆发，命中有极大概率击飞目标。"),
                CreatureAction(name: "天降火山弹雨", damageExpression: "6d8", damageType: .flame, saveAttributeKey: "DEX", saveDC: 17, summary: "指定 90 尺内半径 20 尺落石火雨，附加「破甲」。"),
                CreatureAction(name: "爆燃碎甲震（传奇动作）", damageExpression: "3d6", damageType: .flame, saveAttributeKey: "CON", saveDC: 17, isLegendaryAction: true, summary: "抖落身躯黑曜岩片向四周爆裂。")
            ],
            loreSummary: "镇守火山地下旧神锻台的元素领主，身躯如移动的喷发山峰般炙热耀眼。",
            tacticsNote: "冰霜法术能有效硬化并剥落其岩浆铠甲，远程输出需保持 25 尺外。"
        ),

        // MARK: - 星渊教团与霸主（4 种）
        OriginalCreatureTemplate(
            id: "cult.star_whisper_acolyte",
            name: "星渊低语信徒",
            epithet: "无面星盘学徒",
            category: .astralCultAndApex,
            sizeTier: .medium,
            roleTag: .controller,
            challengeRating: 2,
            experienceValue: 450,
            armorClass: 13,
            maxHP: 38,
            hitDiceExpression: "6d8+11",
            speedText: "30 尺",
            initiativeBonus: 2,
            strScore: 9, dexScore: 14, conScore: 12, intScore: 14, wisScore: 15, chaScore: 14,
            damageProfile: DamageAffinityProfile(relations: [.psychic: .resistant]),
            senses: "黑暗视觉 60 尺",
            languages: "通用语、星渊密语",
            traits: [
                CreatureTrait(name: "盲信狂热", description: "对恐惧检定具有优势，HP 低于 10 时会尝试献祭自身激发星渊波动。")
            ],
            actions: [
                CreatureAction(name: "星纹仪式短刃", attackExpression: "1d20+4", damageExpression: "1d6+2", damageType: .piercing, summary: "命中附带 1d4 心灵耳鸣。"),
                CreatureAction(name: "渊瞳噩梦低语", damageExpression: "2d8", damageType: .psychic, saveAttributeKey: "WIS", saveDC: 13, summary: "令 60 尺内目标陷入「恐惧」1 轮。")
            ],
            loreSummary: "佩戴青铜无眼面具的地下密教信徒，夜间在雾港钟楼阴影中抄写逆行天体星图。",
            tacticsNote: "通常作为大型仪式阵的辅助施法者出现，打断其祷文合唱是关键。"
        ),

        OriginalCreatureTemplate(
            id: "cult.eclipse_zealot",
            name: "蚀日星渊狂信骑士",
            epithet: "逆星斩誓者",
            category: .astralCultAndApex,
            sizeTier: .medium,
            roleTag: .brute,
            challengeRating: 6,
            experienceValue: 2300,
            armorClass: 18,
            maxHP: 108,
            hitDiceExpression: "12d8+54",
            speedText: "30 尺",
            initiativeBonus: 2,
            strScore: 18, dexScore: 14, conScore: 18, intScore: 12, wisScore: 15, chaScore: 17,
            damageProfile: DamageAffinityProfile(relations: [.shadow: .resistant, .psychic: .resistant, .starlight: .vulnerable]),
            conditionImmunities: ["恐惧", "魅惑"],
            senses: "黑暗视觉 90 尺",
            languages: "通用语、星渊密语",
            legendaryTier: .elite,
            traits: [
                CreatureTrait(name: "蚀光反震盾", description: "当受到非星辉法术的近战打击时，可消耗反应反震 2d6 心灵暗影伤害。")
            ],
            actions: [
                CreatureAction(name: "黑星破晓重剑", attackExpression: "1d20+8", damageExpression: "2d8+4", damageType: .slashing, summary: "附带 2d6 暗影创伤，命中抑制治疗一轮。"),
                CreatureAction(name: "暗蚀星落斩", damageExpression: "4d8", damageType: .shadow, saveAttributeKey: "CON", saveDC: 15, isLegendaryAction: true, summary: "15 尺范围黑焰波纹，令失败者陷入「衰弱」。")
            ],
            loreSummary: "曾宣誓守卫海上灯塔却被星渊低语腐化的圣武士，铠甲缝隙透出墨紫色光芒。",
            tacticsNote: "纯粹的光明与星辉属性（如星矩射线）能够精准撕碎其蚀光力场。"
        ),

        OriginalCreatureTemplate(
            id: "cult.void_weaver_prelate",
            name: "虚空织命主教·莫里安",
            epithet: "潮汐密约主祭",
            category: .astralCultAndApex,
            sizeTier: .medium,
            roleTag: .controller,
            challengeRating: 10,
            experienceValue: 5900,
            armorClass: 17,
            maxHP: 154,
            hitDiceExpression: "18d8+72",
            speedText: "30 尺 · 虚空滑步",
            initiativeBonus: 4,
            strScore: 10, dexScore: 16, conScore: 17, intScore: 19, wisScore: 18, chaScore: 20,
            damageProfile: DamageAffinityProfile(relations: [.psychic: .immune, .shadow: .resistant, .force: .resistant]),
            conditionImmunities: ["魅惑", "恐惧", "迷乱"],
            senses: "真视 120 尺",
            languages: "通用语、古精灵语、星渊密语",
            legendaryTier: .legendary,
            traits: [
                CreatureTrait(name: "星丝替死傀儡", description: "每场战斗前两次受到致命暴击时，可将 50% 伤害转嫁给场内一名友方狂信徒。")
            ],
            actions: [
                CreatureAction(name: "碎星虚空射线", attackExpression: "1d20+10", damageExpression: "4d8+5", damageType: .psychic, summary: "直接冲击神智，附带「沉默」或「迷乱」二选一。"),
                CreatureAction(name: "逆行天体裂隙", damageExpression: "6d8", damageType: .force, saveAttributeKey: "DEX", saveDC: 17, summary: "在指定区域撕开 20 尺引力漩涡并附加「束缚」。"),
                CreatureAction(name: "星线傀儡换位（传奇动作）", isLegendaryAction: true, summary: "与 60 尺内任意友军瞬间交换站位，规避包夹。")
            ],
            loreSummary: "策动雾港第三星钟异变与海底暗潮失控的幕后主谋，披着绘满错位星座的紫金祭袍。",
            tacticsNote: "必须优先清理周围狂信徒以废除其「星丝替死」，再用控制技能限制换位。"
        ),

        OriginalCreatureTemplate(
            id: "cult.stellar_dragon_eclipse",
            name: "蚀月星骸古龙·奥瑞克斯",
            epithet: "星界陨落天灾",
            category: .astralCultAndApex,
            sizeTier: .colossal,
            roleTag: .apexBoss,
            challengeRating: 15,
            experienceValue: 13000,
            armorClass: 21,
            maxHP: 310,
            hitDiceExpression: "24d12+154",
            speedText: "40 尺 · 飞行 80 尺",
            initiativeBonus: 4,
            strScore: 26, dexScore: 16, conScore: 24, intScore: 18, wisScore: 19, chaScore: 22,
            damageProfile: DamageAffinityProfile(relations: [.starlight: .immune, .force: .immune, .shadow: .resistant, .frost: .resistant]),
            conditionImmunities: ["魅惑", "恐惧", "麻痹", "震慑", "中毒", "倒地"],
            senses: "盲视 60 尺 · 真视 120 尺",
            languages: "龙语、星象古语、通用语",
            legendaryTier: .mythic,
            traits: [
                CreatureTrait(name: "陨星引力威压", description: "古龙腾空或振翼时，60 尺内地面生灵须过 DC 18 感知豁免否则陷入「恐惧」。"),
                CreatureTrait(name: "星骸鳞甲", description: "自带 3 层传奇抗性，每次触发传奇抗性豁免成功时会散射一次 2d6 星辉余波。")
            ],
            actions: [
                CreatureAction(name: "星骸龙颚咬碎", attackExpression: "1d20+14", damageExpression: "4d10+8", damageType: .piercing, summary: "附带 2d8 力场撕裂与「流血」。"),
                CreatureAction(name: "双翼星尘暴风（传奇动作）", damageExpression: "4d6", damageType: .force, saveAttributeKey: "DEX", saveDC: 19, isLegendaryAction: true, legendaryCost: 2, summary: "击倒周围 20 尺所有目标并立即飞升半空 40 尺。"),
                CreatureAction(name: "超新星蚀月吐息", damageExpression: "10d8", damageType: .starlight, saveAttributeKey: "CON", saveDC: 19, summary: "90 尺锥形毁灭星瀑，对范围目标造成浩劫打击与「失明」。")
            ],
            loreSummary: "自破碎星界坠入深海裂谷、由半透明陨石晶骨与暗星余烬构成的远古龙族终末化身。",
            tacticsNote: "战役终极史诗 Boss，需充分运用掩体分散站位、消耗传奇抗性并协调团队护盾与复活资源。"
        )
    ]
}
