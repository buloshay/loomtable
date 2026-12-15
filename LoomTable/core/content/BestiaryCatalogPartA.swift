//
//  BestiaryCatalogPartA.swift
//  LoomTable
//
//  【职责说明】：原创生物与对手模板库第一卷（15 种）：雾港帮派与恶徒（7 种）+ 潮汐深海异兽（8 种）。
//  【设计模式】：静态目录分片。
//  【设计原则】：遵循单一职责原则 (SRP) 与原创版权零风险原则。
//

import Foundation

public enum BestiaryCatalogPartA {

    public static let entries: [OriginalCreatureTemplate] = [
        // MARK: - 雾港帮派与恶徒（7 种）
        OriginalCreatureTemplate(
            id: "mob.harbor_smuggler",
            name: "雾港走私水手",
            epithet: "暗渠夜渡客",
            category: .harborSyndicate,
            sizeTier: .medium,
            roleTag: .skirmisher,
            challengeRating: 0.25,
            experienceValue: 50,
            armorClass: 13,
            maxHP: 14,
            hitDiceExpression: "2d8+4",
            speedText: "30 尺 · 攀爬 20 尺",
            initiativeBonus: 2,
            strScore: 11, dexScore: 14, conScore: 12, intScore: 10, wisScore: 11, chaScore: 10,
            senses: "微光视觉 30 尺",
            languages: "通用语、港湾黑话",
            traits: [
                CreatureTrait(name: "潮湿甲板步态", description: "在湿滑木板、绳索与及膝积水地形移动不消耗额外移动力。")
            ],
            actions: [
                CreatureAction(name: "盐渍短弯刀", attackExpression: "1d20+4", damageExpression: "1d6+2", damageType: .slashing, summary: "近战劈砍，命中附带轻度挑衅移位。"),
                CreatureAction(name: "装卸手弩", attackExpression: "1d20+4", damageExpression: "1d6+2", damageType: .piercing, summary: "射程 30/120 尺，适合掩体后点射。")
            ],
            loreSummary: "常年趁浓雾将无税星铜与违禁炼金油从排水暗渠偷运上岸的帮派底层舵手。",
            tacticsNote: "优先利用栈桥与货箱掩护，血量低于半数时会吹响铜哨招呼撤退。"
        ),

        OriginalCreatureTemplate(
            id: "mob.dock_enforcer",
            name: "铁钩码头打手",
            epithet: "锈锚帮收债人",
            category: .harborSyndicate,
            sizeTier: .medium,
            roleTag: .brute,
            challengeRating: 1,
            experienceValue: 200,
            armorClass: 14,
            maxHP: 32,
            hitDiceExpression: "5d8+10",
            speedText: "30 尺",
            initiativeBonus: 1,
            strScore: 16, dexScore: 12, conScore: 14, intScore: 9, wisScore: 10, chaScore: 11,
            damageProfile: DamageAffinityProfile(flatReduction: 1),
            traits: [
                CreatureTrait(name: "码头恶名", description: "与同伙夹击同一目标时，首次近战攻击获得 +2 命中加值。")
            ],
            actions: [
                CreatureAction(name: "双持货钩", attackExpression: "1d20+5", damageExpression: "1d8+3", damageType: .piercing, summary: "命中后可顺势触发 DC 13 力量对抗，失败则拉近 10 尺。"),
                CreatureAction(name: "沉铁指虎重拳", attackExpression: "1d20+5", damageExpression: "1d6+3", damageType: .bludgeoning, summary: "贴身强击，可能击退目标 5 尺。")
            ],
            loreSummary: "手腕绑着淬油钢钩的帮派打手，负责看守走私船坞并震慑违约商人。",
            tacticsNote: "喜欢用铁钩把敌方施法者拖拽出阵型后集火围殴。"
        ),

        OriginalCreatureTemplate(
            id: "mob.mist_sniper",
            name: "烟囱屋脊狙击手",
            epithet: "无声铅弹客",
            category: .harborSyndicate,
            sizeTier: .medium,
            roleTag: .artillery,
            challengeRating: 2,
            experienceValue: 450,
            armorClass: 15,
            maxHP: 36,
            hitDiceExpression: "6d8+9",
            speedText: "35 尺 · 屋脊疾跑",
            initiativeBonus: 4,
            strScore: 10, dexScore: 18, conScore: 12, intScore: 13, wisScore: 14, chaScore: 10,
            senses: "雾中锐目 90 尺",
            traits: [
                CreatureTrait(name: "高位伏射", description: "从高于目标至少 10 尺的屋顶或吊臂发动攻击时，额外造成 2d6 穿刺伏击伤害。")
            ],
            actions: [
                CreatureAction(name: "长管连发重弩", attackExpression: "1d20+7", damageExpression: "1d10+4", damageType: .piercing, summary: "射程 100/400 尺，专盯专注施法目标。"),
                CreatureAction(name: "烟雾炼金弹", saveAttributeKey: "DEX", saveDC: 13, summary: "半径 15 尺浓雾遮蔽视线 2 轮，掩护自身转移。")
            ],
            loreSummary: "蹲伏在雾港高耸铜烟囱间的雇佣射手，以风向标测算湿度并精准扣动扳机。",
            tacticsNote: "保持距离与制高点，一旦被近身立即丢出烟雾弹脱离接触。"
        ),

        OriginalCreatureTemplate(
            id: "mob.alchemist_arsonist",
            name: "炼金纵火狂徒",
            epithet: "磷火调剂师",
            category: .harborSyndicate,
            sizeTier: .medium,
            roleTag: .controller,
            challengeRating: 3,
            experienceValue: 700,
            armorClass: 14,
            maxHP: 48,
            hitDiceExpression: "7d8+16",
            speedText: "30 尺",
            initiativeBonus: 2,
            strScore: 10, dexScore: 14, conScore: 14, intScore: 16, wisScore: 11, chaScore: 12,
            damageProfile: DamageAffinityProfile(relations: [.flame: .resistant, .frost: .vulnerable]),
            traits: [
                CreatureTrait(name: "防爆油革围裙", description: "自身对烈焰伤害具有抗性，但若受击触发暴击会引燃腰间药瓶。")
            ],
            actions: [
                CreatureAction(name: "掷出星磷火瓶", damageExpression: "3d6", damageType: .flame, saveAttributeKey: "DEX", saveDC: 14, summary: "半径 10 尺爆燃，未豁免者附加「灼烧」状态。"),
                CreatureAction(name: "酸蚀玻璃针筒", attackExpression: "1d20+5", damageExpression: "2d6+3", damageType: .acid, summary: "近身应急喷溅腐蚀剂，降低护甲光洁度。")
            ],
            loreSummary: "被炼金公会除名的疯癫调剂师，向地下社团出售高挥发性的海面燃火瓶。",
            tacticsNote: "优先投掷燃烧瓶封锁窄巷通路，迫使冒险小队分散站位。"
        ),

        OriginalCreatureTemplate(
            id: "mob.guild_blade_dancer",
            name: "暗潮剑舞刺客",
            epithet: "双刃影使",
            category: .harborSyndicate,
            sizeTier: .medium,
            roleTag: .lurker,
            challengeRating: 4,
            experienceValue: 1100,
            armorClass: 16,
            maxHP: 62,
            hitDiceExpression: "9d8+21",
            speedText: "40 尺",
            initiativeBonus: 5,
            strScore: 11, dexScore: 18, conScore: 14, intScore: 13, wisScore: 12, chaScore: 14,
            damageProfile: DamageAffinityProfile(relations: [.venom: .resistant]),
            traits: [
                CreatureTrait(name: "淬毒刃锋", description: "首轮突袭命中目标时触发体质豁免 DC 14，失败陷入「中毒」。")
            ],
            actions: [
                CreatureAction(name: "月弧双匕连刺", attackExpression: "1d20+7", damageExpression: "2d6+4", damageType: .piercing, summary: "每回合可连续刺击两次并附加一次 1d6 蚀毒伤。"),
                CreatureAction(name: "水银迷烟退步", damageExpression: "2d6", damageType: .venom, saveAttributeKey: "CON", saveDC: 14, summary: "投掷致盲粉尘并向阴影跃迁 20 尺。")
            ],
            loreSummary: "只在潮汐钟敲响午夜时接单的职业暗杀者，武器刃脊刻有防反光的黑漆槽。",
            tacticsNote: "等待肉盾交战后切入后排，优先击杀持有治疗或法术专注的角色。"
        ),

        OriginalCreatureTemplate(
            id: "mob.corrupt_bell_warden",
            name: "堕落巡夜钟卫",
            epithet: "收受黑金的提灯官",
            category: .harborSyndicate,
            sizeTier: .medium,
            roleTag: .warden,
            challengeRating: 5,
            experienceValue: 1800,
            armorClass: 18,
            maxHP: 88,
            hitDiceExpression: "11d8+38",
            speedText: "30 尺",
            initiativeBonus: 2,
            strScore: 17, dexScore: 14, conScore: 16, intScore: 12, wisScore: 14, chaScore: 13,
            damageProfile: DamageAffinityProfile(relations: [.thunder: .resistant], flatReduction: 2),
            legendaryTier: .elite,
            traits: [
                CreatureTrait(name: "铜钟戒律盾阵", description: "持盾期间周围 10 尺友方获得 +1 AC 加值。")
            ],
            actions: [
                CreatureAction(name: "镇暴铜锤", attackExpression: "1d20+7", damageExpression: "2d8+4", damageType: .bludgeoning, summary: "沉重一击，目标须过 DC 14 体质豁免否则被「震慑」1 轮。"),
                CreatureAction(name: "警钟震荡提灯", damageExpression: "3d8", damageType: .sonic, saveAttributeKey: "CON", saveDC: 14, isLegendaryAction: true, summary: "15 尺锥形高频钟鸣，打断敌方施法专注。")
            ],
            loreSummary: "表面维护港口治安的铜钟卫队小队长，实则暗中为黑市拍卖场清场灭口。",
            tacticsNote: "牢牢卡住通道门口，利用震荡提灯压制敌方远程与法系。"
        ),

        OriginalCreatureTemplate(
            id: "mob.syndicate_captain",
            name: "雾港黑潮船长·卡洛斯",
            epithet: "无旗舰队掌舵人",
            category: .harborSyndicate,
            sizeTier: .medium,
            roleTag: .apexBoss,
            challengeRating: 7,
            experienceValue: 2900,
            armorClass: 17,
            maxHP: 126,
            hitDiceExpression: "14d8+63",
            speedText: "35 尺",
            initiativeBonus: 4,
            strScore: 15, dexScore: 18, conScore: 16, intScore: 14, wisScore: 13, chaScore: 17,
            damageProfile: DamageAffinityProfile(relations: [.slashing: .resistant, .thunder: .resistant]),
            legendaryTier: .legendary,
            traits: [
                CreatureTrait(name: "乱战指挥官", description: "船长在场时，所有帮派盟友先攻与豁免获得 +2 士气。")
            ],
            actions: [
                CreatureAction(name: "镀银斩浪弯刀", attackExpression: "1d20+8", damageExpression: "2d8+4", damageType: .slashing, summary: "优雅迅捷的三段斩击，每段命中可令自身滑步 5 尺。"),
                CreatureAction(name: "双管星火手铳", attackExpression: "1d20+8", damageExpression: "2d10+4", damageType: .piercing, summary: "近距离雷鸣轰击，附带 1d6 雷霆爆震。"),
                CreatureAction(name: "夺命号令（传奇动作）", isLegendaryAction: true, summary: "指定一名视野内友军立即执行一次免费攻击或移动 15 尺。")
            ],
            loreSummary: "掌控雾港半数地下航线的传奇走私首领，披着嵌有海图罗盘的深蓝呢绒大衣。",
            tacticsNote: "频繁利用传奇动作调度小弟围杀威胁目标，自己则在交火边缘游走。"
        ),

        // MARK: - 潮汐深海异兽（8 种）
        OriginalCreatureTemplate(
            id: "tide.barnacle_crawler",
            name: "藤壶甲壳爬行者",
            epithet: "栈桥噬木蟹",
            category: .tideAbomination,
            sizeTier: .small,
            roleTag: .skirmisher,
            challengeRating: 0.5,
            experienceValue: 100,
            armorClass: 14,
            maxHP: 18,
            hitDiceExpression: "3d6+8",
            speedText: "25 尺 · 游泳 30 尺",
            initiativeBonus: 1,
            strScore: 13, dexScore: 12, conScore: 14, intScore: 2, wisScore: 10, chaScore: 4,
            damageProfile: DamageAffinityProfile(relations: [.bludgeoning: .vulnerable, .frost: .resistant]),
            senses: "盲视 30 尺",
            languages: "无",
            traits: [
                CreatureTrait(name: "拟态礁石", description: "静止贴附在石堤或船底时，极难与普通藤壶群落区分。")
            ],
            actions: [
                CreatureAction(name: "锯齿蟹钳", attackExpression: "1d20+3", damageExpression: "1d6+2", damageType: .slashing, summary: "命中后自动尝试「擒抱」目标脚踝。")
            ],
            loreSummary: "受深海星渊潮汐渗漏影响而畸变的巨型礁蟹，喜食浸饱盐霜的腐朽船木。",
            tacticsNote: "成群潜伏在涨潮台阶下，钳住落单角色后试图拖入深水。"
        ),

        OriginalCreatureTemplate(
            id: "tide.lantern_jelly",
            name: "幽灯水母群",
            epithet: "迷雾海漂浮灵灯",
            category: .tideAbomination,
            sizeTier: .medium,
            roleTag: .controller,
            challengeRating: 2,
            experienceValue: 450,
            armorClass: 12,
            maxHP: 42,
            hitDiceExpression: "6d8+15",
            speedText: "漂浮 25 尺 · 游泳 30 尺",
            initiativeBonus: 2,
            strScore: 6, dexScore: 14, conScore: 14, intScore: 3, wisScore: 12, chaScore: 5,
            damageProfile: DamageAffinityProfile(relations: [.thunder: .resistant, .venom: .immune, .flame: .vulnerable]),
            conditionImmunities: ["麻痹", "中毒", "倒地"],
            senses: "震颤感知 60 尺",
            languages: "无",
            traits: [
                CreatureTrait(name: "催眠微光伞盖", description: "回合开始处于水母 15 尺内且直视荧光者，须过 DC 12 感知豁免否则陷入「迷乱」。")
            ],
            actions: [
                CreatureAction(name: "麻痹毒丝触须", attackExpression: "1d20+5", damageExpression: "2d6+2", damageType: .venom, summary: "附带神经毒素，DC 12 体质豁免失败者被「麻痹」1 轮。")
            ],
            loreSummary: "涨大潮时随夜雾飘入码头的半透明胶质生物，伞盖下闪烁着诱人的暖黄灯火。",
            tacticsNote: "在夜雾中伪装成码头路灯诱导猎物走近，随后群起缠绕。"
        ),

        OriginalCreatureTemplate(
            id: "tide.salt_mire_drake",
            name: "盐沼潜沙幼蛟",
            epithet: "碱滩伏击兽",
            category: .tideAbomination,
            sizeTier: .large,
            roleTag: .brute,
            challengeRating: 3,
            experienceValue: 700,
            armorClass: 15,
            maxHP: 58,
            hitDiceExpression: "7d10+20",
            speedText: "30 尺 · 掘沙 20 尺 · 游泳 40 尺",
            initiativeBonus: 1,
            strScore: 17, dexScore: 12, conScore: 16, intScore: 5, wisScore: 11, chaScore: 7,
            damageProfile: DamageAffinityProfile(relations: [.acid: .resistant]),
            senses: "黑暗视觉 60 尺",
            languages: "无",
            traits: [
                CreatureTrait(name: "退潮潜伏", description: "在浅滩泥沼中拥有隐藏优势，冲出泥面首击必定暴击威胁。")
            ],
            actions: [
                CreatureAction(name: "裂甲咬噬", attackExpression: "1d20+6", damageExpression: "2d8+3", damageType: .piercing, summary: "撕咬同时注入腐蚀唾液，附带 1d4 酸液伤害。"),
                CreatureAction(name: "酸液盐雾喷吐", damageExpression: "3d8", damageType: .acid, saveAttributeKey: "DEX", saveDC: 13, summary: "30 尺直线喷吐强碱盐浆，失败者叠加「破甲」。")
            ],
            loreSummary: "栖息在红树盐滩的双栖巨蜥，背部生有如盐晶般的锋利背棘。",
            tacticsNote: "先喷吐酸液破坏重甲骑士防护，再掘地逼近撕咬。"
        ),

        OriginalCreatureTemplate(
            id: "tide.siren_eel",
            name: "潮音电鳗猎手",
            epithet: "雷鸣海蛇",
            category: .tideAbomination,
            sizeTier: .large,
            roleTag: .skirmisher,
            challengeRating: 4,
            experienceValue: 1100,
            armorClass: 15,
            maxHP: 68,
            hitDiceExpression: "8d10+24",
            speedText: "15 尺 · 游泳 50 尺",
            initiativeBonus: 4,
            strScore: 14, dexScore: 18, conScore: 15, intScore: 6, wisScore: 13, chaScore: 8,
            damageProfile: DamageAffinityProfile(relations: [.thunder: .immune, .acid: .resistant]),
            senses: "水下电磁感知 60 尺",
            languages: "无",
            actions: [
                CreatureAction(name: "高压缠绕扑击", attackExpression: "1d20+7", damageExpression: "2d6+4", damageType: .thunder, summary: "命中后放电震荡，穿着金属护甲的目标受击额外 +1d8 雷霆伤。"),
                CreatureAction(name: "潮汐电弧脉冲", damageExpression: "4d6", damageType: .thunder, saveAttributeKey: "CON", saveDC: 14, summary: "15 尺半径水导电弧爆发，豁免失败丧失本轮反应动作。")
            ],
            loreSummary: "以鲸骨和暴风雨电荷为食的深海巨鳗，游动时尾鳍发出劈啪作响的蓝紫电弧。",
            tacticsNote: "优先突袭身穿全套金属甲的近战单位，释放完电弧即潜回水下。"
        ),

        OriginalCreatureTemplate(
            id: "tide.abyssal_angler",
            name: "深渊巨灯鮟鱇",
            epithet: "沉船墓穴守望者",
            category: .tideAbomination,
            sizeTier: .huge,
            roleTag: .lurker,
            challengeRating: 6,
            experienceValue: 2300,
            armorClass: 16,
            maxHP: 112,
            hitDiceExpression: "12d12+34",
            speedText: "10 尺 · 游泳 40 尺",
            initiativeBonus: 1,
            strScore: 20, dexScore: 10, conScore: 17, intScore: 4, wisScore: 14, chaScore: 6,
            damageProfile: DamageAffinityProfile(relations: [.frost: .resistant, .starlight: .vulnerable]),
            senses: "黑暗视觉 120 尺",
            languages: "无",
            legendaryTier: .elite,
            traits: [
                CreatureTrait(name: "吞噬巨口", description: "对中型或以下被擒抱目标发动啃咬命中后可直接吞入腹腔，每回合受 2d6 酸液。")
            ],
            actions: [
                CreatureAction(name: "深海铡刀啃咬", attackExpression: "1d20+8", damageExpression: "3d10+5", damageType: .piercing, summary: "咬合力惊人，直接锁死目标行动空间。"),
                CreatureAction(name: "诱魂星灯闪爆", damageExpression: "3d6", damageType: .psychic, saveAttributeKey: "WIS", saveDC: 14, summary: "令 30 尺内直视灯球的目标陷入「失明」与「魅惑」1 轮。")
            ],
            loreSummary: "盘踞在沉船龙骨阴影中的巨型鮟鱇，头顶肉瘤摇曳出如星光般的冷冽光点。",
            tacticsNote: "畏惧强星辉法术，常用诱魂灯球吸引猎物进入吞噬距离。"
        ),

        OriginalCreatureTemplate(
            id: "tide.coral_golem",
            name: "血珊瑚巨像",
            epithet: "海神祭坛活礁",
            category: .tideAbomination,
            sizeTier: .large,
            roleTag: .warden,
            challengeRating: 8,
            experienceValue: 3900,
            armorClass: 18,
            maxHP: 138,
            hitDiceExpression: "14d10+61",
            speedText: "25 尺 · 游泳 30 尺",
            initiativeBonus: 0,
            strScore: 21, dexScore: 9, conScore: 19, intScore: 6, wisScore: 12, chaScore: 7,
            damageProfile: DamageAffinityProfile(relations: [.piercing: .resistant, .slashing: .resistant, .bludgeoning: .vulnerable], flatReduction: 3),
            conditionImmunities: ["魅惑", "恐惧", "中毒", "流血"],
            senses: "震颤感知 60 尺",
            languages: "潮汐古语（仅理解）",
            legendaryTier: .elite,
            traits: [
                CreatureTrait(name: "锋锐礁刺反伤", description: "近战攻击血珊瑚巨像的单位，每次命中会受到 1d6 穿刺与流血反震。")
            ],
            actions: [
                CreatureAction(name: "双臂珊瑚巨锤", attackExpression: "1d20+9", damageExpression: "2d10+5", damageType: .bludgeoning, summary: "重击并剥落珊瑚刺片，附带「流血」。"),
                CreatureAction(name: "涨潮礁刺风暴", damageExpression: "4d8", damageType: .piercing, saveAttributeKey: "DEX", saveDC: 15, isLegendaryAction: true, summary: "向四周 20 尺发射硬化红珊瑚棘刺。")
            ],
            loreSummary: "由沉没祭坛旁受神血浸润千年的赤红珊瑚凝聚而成的活性礁体巨像。",
            tacticsNote: "极度克制纯斩击与穿刺物理队，但会被重钝器击碎外壳。"
        ),

        OriginalCreatureTemplate(
            id: "tide.mist_kraken_spawn",
            name: "迷雾海怪幼触体",
            epithet: "渊海多腕魔",
            category: .tideAbomination,
            sizeTier: .huge,
            roleTag: .controller,
            challengeRating: 10,
            experienceValue: 5900,
            armorClass: 17,
            maxHP: 178,
            hitDiceExpression: "17d12+68",
            speedText: "20 尺 · 游泳 50 尺",
            initiativeBonus: 3,
            strScore: 22, dexScore: 14, conScore: 18, intScore: 12, wisScore: 15, chaScore: 10,
            damageProfile: DamageAffinityProfile(relations: [.frost: .immune, .thunder: .resistant]),
            conditionImmunities: ["麻痹", "恐惧"],
            senses: "黑暗视觉 120 尺",
            languages: "深海思维共振",
            legendaryTier: .legendary,
            traits: [
                CreatureTrait(name: "六腕同步操控", description: "可同时擒抱最多 4 名目标并将其甩向船舷或彼此撞击。")
            ],
            actions: [
                CreatureAction(name: "覆吸盘巨腕拍击", attackExpression: "1d20+10", damageExpression: "3d8+6", damageType: .bludgeoning, summary: "20 尺触及范围，命中即自动进入「擒抱」与「束缚」。"),
                CreatureAction(name: "黑墨毒雾喷涌", damageExpression: "5d6", damageType: .venom, saveAttributeKey: "CON", saveDC: 16, summary: "30 尺墨水迷雾导致区域「失明」并持续腐蚀。"),
                CreatureAction(name: "触腕横扫（传奇动作）", attackExpression: "1d20+10", damageExpression: "2d8+6", damageType: .bludgeoning, isLegendaryAction: true, summary: "对一名邻近敌人施以猛烈拍击并击倒「倒地」。")
            ],
            loreSummary: "真正深海古神主宰派往近海侦查的幼年分裂体，仅触腕便足以拖沉整艘双桅帆船。",
            tacticsNote: "先喷吐黑墨切断远程视野，再用传奇动作将治疗者拉入近战泥淖。"
        ),

        OriginalCreatureTemplate(
            id: "tide.leviathan_herald",
            name: "苍渊潮汐先驱者",
            epithet: "万丈海沟之怒",
            category: .tideAbomination,
            sizeTier: .colossal,
            roleTag: .apexBoss,
            challengeRating: 12,
            experienceValue: 8400,
            armorClass: 19,
            maxHP: 245,
            hitDiceExpression: "21d12+108",
            speedText: "30 尺 · 游泳 70 尺",
            initiativeBonus: 2,
            strScore: 25, dexScore: 14, conScore: 21, intScore: 14, wisScore: 17, chaScore: 16,
            damageProfile: DamageAffinityProfile(relations: [.frost: .immune, .acid: .immune, .bludgeoning: .resistant, .thunder: .vulnerable]),
            conditionImmunities: ["魅惑", "恐惧", "麻痹", "倒地"],
            senses: "全视震颤 120 尺",
            languages: "渊海古音、通用语（心灵投射）",
            legendaryTier: .legendary,
            traits: [
                CreatureTrait(name: "暴雨海啸领域", description: "先驱者周围 60 尺内常态狂风暴雨，非魔法远程射箭悉数具有劣势。")
            ],
            actions: [
                CreatureAction(name: "潮汐巨颚撕咬", attackExpression: "1d20+12", damageExpression: "4d10+7", damageType: .piercing, summary: "附带 2d8 霜寒海压，造成摧毁性破防。"),
                CreatureAction(name: "怒涛龙卷吐息", damageExpression: "8d8", damageType: .frost, saveAttributeKey: "CON", saveDC: 18, summary: "60 尺锥形高压冰暴，豁免失败者被击飞 30 尺并「霜冻」。"),
                CreatureAction(name: "巨尾掀浪（传奇动作）", attackExpression: "1d20+12", damageExpression: "3d8+7", damageType: .bludgeoning, isLegendaryAction: true, summary: "击退 15 尺范围内所有单位并打断专注。")
            ],
            loreSummary: "每次星钟失序大潮来临时现身于海平线的苍蓝巨兽，背脊镶嵌着历代沉船锚链。",
            tacticsNote: "雷霆法术是打破其海甲的钥匙；面对重型吐息队伍需善用掩体分散。"
        )
    ]
}
