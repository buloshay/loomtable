//
//  BestiaryCatalogPartB.swift
//  LoomTable
//
//  【职责说明】：原创生物与对手模板库第二卷（15 种）：星钟机械构装（8 种）+ 古墓霜影亡灵（7 种）。
//  【设计模式】：静态目录分片。
//  【设计原则】：遵循单一职责原则 (SRP) 与原创版权零风险原则。
//

import Foundation

public enum BestiaryCatalogPartB {

    public static let entries: [OriginalCreatureTemplate] = [
        // MARK: - 星钟机械构装（8 种）
        OriginalCreatureTemplate(
            id: "mech.brass_scarab",
            name: "黄铜发条圣甲虫",
            epithet: "星钟管道清道夫",
            category: .clockworkConstruct,
            sizeTier: .tiny,
            roleTag: .skirmisher,
            challengeRating: 0.5,
            experienceValue: 100,
            armorClass: 15,
            maxHP: 16,
            hitDiceExpression: "3d6+6",
            speedText: "30 尺 · 攀爬 30 尺",
            initiativeBonus: 3,
            strScore: 8, dexScore: 16, conScore: 12, intScore: 4, wisScore: 10, chaScore: 3,
            damageProfile: DamageAffinityProfile(relations: [.venom: .immune, .psychic: .immune, .acid: .vulnerable]),
            conditionImmunities: ["中毒", "恐惧", "魅惑", "流血"],
            senses: "热感视觉 60 尺",
            languages: "无（机械齿轮指令码）",
            traits: [
                CreatureTrait(name: "自毁发条泄压", description: "生命归零时体内过载发条炸裂，对 5 尺内造成 1d6 穿刺飞片伤害。")
            ],
            actions: [
                CreatureAction(name: "高频锯齿颚夹", attackExpression: "1d20+5", damageExpression: "1d6+3", damageType: .slashing, summary: "精准切开皮甲与布衣缝隙。")
            ],
            loreSummary: "最初由雾港司钟修会造来清理塔内灰尘与鼠患的巴掌大黄铜甲虫，如今因发条错乱而噬咬闯入者。",
            tacticsNote: "集群从通风管涌出，适合用范围酸液或震波一次清理。"
        ),

        OriginalCreatureTemplate(
            id: "mech.lantern_drone",
            name: "星矩巡逻灯球",
            epithet: "全向聚光仪",
            category: .clockworkConstruct,
            sizeTier: .small,
            roleTag: .artillery,
            challengeRating: 2,
            experienceValue: 450,
            armorClass: 15,
            maxHP: 38,
            hitDiceExpression: "6d6+17",
            speedText: "飞行 35 尺（悬浮）",
            initiativeBonus: 3,
            strScore: 6, dexScore: 16, conScore: 14, intScore: 11, wisScore: 14, chaScore: 5,
            damageProfile: DamageAffinityProfile(relations: [.venom: .immune, .psychic: .immune, .starlight: .resistant]),
            conditionImmunities: ["倒地", "中毒", "流血"],
            senses: "真视微光 60 尺",
            languages: "理解司钟指令语",
            traits: [
                CreatureTrait(name: "反隐形聚光束", description: "照射锥形区域内的「隐形」生物若未通过 DC 13 敏捷豁免将被迫显形。")
            ],
            actions: [
                CreatureAction(name: "星辉灼热射线", attackExpression: "1d20+6", damageExpression: "2d8+2", damageType: .starlight, summary: "射程 80 尺，高穿透奥术光线。"),
                CreatureAction(name: "炫目闪光警报", saveAttributeKey: "CON", saveDC: 13, summary: "爆出刺眼白光令 20 尺内直视者「失明」1 轮。")
            ],
            loreSummary: "悬停于古老天文台长廊中的黄铜球体，中央镶嵌一枚不断自转的聚星棱镜。",
            tacticsNote: "始终保持在近战够不到的 20 尺高空，优先照出潜行刺客。"
        ),

        OriginalCreatureTemplate(
            id: "mech.pendulum_duelist",
            name: "摆钟双剑构装侍从",
            epithet: "精密时计护卫",
            category: .clockworkConstruct,
            sizeTier: .medium,
            roleTag: .skirmisher,
            challengeRating: 4,
            experienceValue: 1100,
            armorClass: 17,
            maxHP: 66,
            hitDiceExpression: "9d8+25",
            speedText: "35 尺",
            initiativeBonus: 5,
            strScore: 14, dexScore: 18, conScore: 14, intScore: 8, wisScore: 12, chaScore: 6,
            damageProfile: DamageAffinityProfile(relations: [.venom: .immune, .psychic: .immune, .thunder: .vulnerable]),
            conditionImmunities: ["魅惑", "恐惧", "中毒", "流血"],
            senses: "黑暗视觉 60 尺",
            languages: "无",
            traits: [
                CreatureTrait(name: "节拍反击机制", description: "每回合首名近战攻击未命中它的敌人，会触发一次迅捷刺剑反击。")
            ],
            actions: [
                CreatureAction(name: "同步双细剑连刺", attackExpression: "1d20+7", damageExpression: "2d6+4", damageType: .piercing, summary: "一回合挥出两次精准刺击，命中可叠加「流血」。")
            ],
            loreSummary: "形似修长人偶的精细白铜剑士，胸腔内裸露的黄金摆轮发出永不出错的滴答声。",
            tacticsNote: "节拍高度规律，利用雷霆震荡打乱其内部齿轮共鸣可事半功倍。"
        ),

        OriginalCreatureTemplate(
            id: "mech.boiler_titan",
            name: "高压蒸汽重甲泰坦",
            epithet: "锅炉铸铁行者",
            category: .clockworkConstruct,
            sizeTier: .large,
            roleTag: .brute,
            challengeRating: 6,
            experienceValue: 2300,
            armorClass: 18,
            maxHP: 118,
            hitDiceExpression: "12d10+52",
            speedText: "25 尺",
            initiativeBonus: 0,
            strScore: 21, dexScore: 9, conScore: 19, intScore: 6, wisScore: 10, chaScore: 4,
            damageProfile: DamageAffinityProfile(relations: [.flame: .resistant, .venom: .immune, .psychic: .immune, .frost: .vulnerable], flatReduction: 3),
            conditionImmunities: ["魅惑", "恐惧", "中毒", "衰弱"],
            senses: "热能感应 60 尺",
            languages: "无",
            legendaryTier: .elite,
            traits: [
                CreatureTrait(name: "过热炉芯外泄", description: "受到霜寒攻击后虽承受双倍热胀冷缩伤害，但同时会向周围喷出滚烫蒸汽。")
            ],
            actions: [
                CreatureAction(name: "汽锤重拳", attackExpression: "1d20+9", damageExpression: "3d8+5", damageType: .bludgeoning, summary: "附带 1d8 烈焰蒸汽烫伤并震退 10 尺。"),
                CreatureAction(name: "泄压蒸汽环爆", damageExpression: "4d6", damageType: .flame, saveAttributeKey: "CON", saveDC: 15, isLegendaryAction: true, summary: "向周身 15 尺喷出高温白雾，掩护自身并造成灼烫。")
            ],
            loreSummary: "胸膛燃烧着压缩煤晶的巨型工程机甲，原用于港口船坞搬运千吨铁锚。",
            tacticsNote: "行动缓慢但正面对拼毁天灭地，使用冰霜法术打击锅炉外阀最为致命。"
        ),

        OriginalCreatureTemplate(
            id: "mech.astrolabe_weaver",
            name: "星盘织法魔导机",
            epithet: "黄铜六臂演算机",
            category: .clockworkConstruct,
            sizeTier: .large,
            roleTag: .controller,
            challengeRating: 7,
            experienceValue: 2900,
            armorClass: 17,
            maxHP: 104,
            hitDiceExpression: "13d10+32",
            speedText: "30 尺（磁悬浮）",
            initiativeBonus: 3,
            strScore: 12, dexScore: 16, conScore: 15, intScore: 19, wisScore: 14, chaScore: 8,
            damageProfile: DamageAffinityProfile(relations: [.force: .resistant, .venom: .immune, .psychic: .immune]),
            conditionImmunities: ["魅惑", "恐惧", "中毒", "倒地"],
            senses: "奥术视觉 90 尺",
            languages: "星象符文语、通用语",
            legendaryTier: .elite,
            traits: [
                CreatureTrait(name: "反制陀螺仪", description: "每轮可使用一次反应对 60 尺内施法进行干扰，增加对方施法难度。")
            ],
            actions: [
                CreatureAction(name: "重力力场脉冲", damageExpression: "4d8", damageType: .force, saveAttributeKey: "STR", saveDC: 15, summary: "20 尺球形力场将敌人强行拉向中心并施加「束缚」。"),
                CreatureAction(name: "秘法轨迹射线", attackExpression: "1d20+8", damageExpression: "3d8+4", damageType: .force, summary: "射出三道追踪飞弹，无法被常规掩体完全阻挡。")
            ],
            loreSummary: "旧帝国星象学院遗留的自动演算机，六只黄铜臂分别托举着不同运转周期的天体圆环。",
            tacticsNote: "擅长用重力场聚怪，切忌让小队全员挤在 20 尺半径内。"
        ),

        OriginalCreatureTemplate(
            id: "mech.chronos_sentinel",
            name: "时砂守望哨兵",
            epithet: "流砂塔卫士",
            category: .clockworkConstruct,
            sizeTier: .medium,
            roleTag: .warden,
            challengeRating: 8,
            experienceValue: 3900,
            armorClass: 19,
            maxHP: 132,
            hitDiceExpression: "15d8+64",
            speedText: "30 尺",
            initiativeBonus: 4,
            strScore: 18, dexScore: 16, conScore: 18, intScore: 14, wisScore: 15, chaScore: 10,
            damageProfile: DamageAffinityProfile(relations: [.slashing: .resistant, .piercing: .resistant, .venom: .immune, .psychic: .immune]),
            conditionImmunities: ["魅惑", "恐惧", "中毒", "麻痹", "石化"],
            senses: "真视 60 尺",
            languages: "古星象语",
            legendaryTier: .legendary,
            traits: [
                CreatureTrait(name: "流砂回溯护甲", description: "每场战斗一次，当生命值首度跌至一半以下时，自动清除所有负面状态并回复 25 点临时护盾。")
            ],
            actions: [
                CreatureAction(name: "时停长戟挥砍", attackExpression: "1d20+9", damageExpression: "2d10+5", damageType: .slashing, summary: "命中目标须过 DC 15 感知豁免，否则下轮移动速度减半。"),
                CreatureAction(name: "加速力场切换（传奇动作）", isLegendaryAction: true, summary: "令自身立即获得「风行加速」直至下个回合开始。")
            ],
            loreSummary: "体内灌注着发光金砂的雕花秘银骑士，专门守卫跨时代秘藏档案馆。",
            tacticsNote: "注意留存爆发技能应对其半血自动回溯护盾。"
        ),

        OriginalCreatureTemplate(
            id: "mech.siege_automaton",
            name: "攻城星炮步行机",
            epithet: "移动堡垒",
            category: .clockworkConstruct,
            sizeTier: .huge,
            roleTag: .artillery,
            challengeRating: 10,
            experienceValue: 5900,
            armorClass: 19,
            maxHP: 185,
            hitDiceExpression: "18d12+68",
            speedText: "20 尺",
            initiativeBonus: -1,
            strScore: 22, dexScore: 8, conScore: 20, intScore: 7, wisScore: 11, chaScore: 5,
            damageProfile: DamageAffinityProfile(relations: [.piercing: .resistant, .flame: .resistant, .venom: .immune, .psychic: .immune, .acid: .vulnerable], flatReduction: 4),
            conditionImmunities: ["魅惑", "恐惧", "中毒", "流血", "倒地"],
            senses: "远距测距仪 180 尺",
            languages: "无",
            legendaryTier: .legendary,
            traits: [
                CreatureTrait(name: "四足稳固底盘", description: "免疫强行位移与倒地效果，背甲为自身提供半掩护。")
            ],
            actions: [
                CreatureAction(name: "星铜主炮齐射", damageExpression: "6d8", damageType: .force, saveAttributeKey: "DEX", saveDC: 16, summary: "150 尺射程，半径 20 尺震荡轰炸，地形化为困难碎石。"),
                CreatureAction(name: "重足践踏", attackExpression: "1d20+10", damageExpression: "3d10+6", damageType: .bludgeoning, summary: "驱赶近身缠斗单位，附带击倒。"),
                CreatureAction(name: "副炮散射（传奇动作）", attackExpression: "1d20+9", damageExpression: "2d8+4", damageType: .piercing, isLegendaryAction: true, summary: "对 60 尺内突进者倾泻破甲霰弹。")
            ],
            loreSummary: "架设在四条粗壮液压铁腿上的巨型炮塔，炮管冷却槽中循环流淌着液态水银。",
            tacticsNote: "酸液腐蚀其液压关节，贴身绕背盲区可迫使主炮无法精准瞄准。"
        ),

        OriginalCreatureTemplate(
            id: "mech.star_clock_archon",
            name: "第三星钟终极核心",
            epithet: "万轮律法执行者",
            category: .clockworkConstruct,
            sizeTier: .huge,
            roleTag: .apexBoss,
            challengeRating: 14,
            experienceValue: 11500,
            armorClass: 21,
            maxHP: 268,
            hitDiceExpression: "22d12+125",
            speedText: "35 尺 · 飞行 45 尺",
            initiativeBonus: 4,
            strScore: 24, dexScore: 18, conScore: 22, intScore: 20, wisScore: 18, chaScore: 15,
            damageProfile: DamageAffinityProfile(relations: [.slashing: .resistant, .piercing: .resistant, .starlight: .immune, .venom: .immune, .psychic: .immune]),
            conditionImmunities: ["魅惑", "恐惧", "中毒", "麻痹", "震慑", "流血"],
            senses: "全知星图视觉 120 尺",
            languages: "通晓一切古今语言",
            legendaryTier: .mythic,
            traits: [
                CreatureTrait(name: "整点钟鸣改写", description: "每逢奇数轮次开始，全场所有单位的敏捷与感知豁免规则发生一次对调或重力偏转。")
            ],
            actions: [
                CreatureAction(name: "恒星指针斩击", attackExpression: "1d20+13", damageExpression: "3d10+7", damageType: .starlight, summary: "附带 2d8 力场穿刺，无视常规护盾减免。"),
                CreatureAction(name: "万轮律法射线", damageExpression: "7d8", damageType: .force, saveAttributeKey: "INT", saveDC: 19, summary: "60 尺直线清空，豁免失败者同时陷入「沉默」与「迷乱」。"),
                CreatureAction(name: "齿轮瞬移与重校准（传奇动作）", isLegendaryAction: true, legendaryCost: 2, summary: "瞬间瞬移 40 尺并立刻恢复 20 点临时护盾。")
            ],
            loreSummary: "沉睡在雾港海底星钟最深处的自主天体核心，被未知黑手唤醒后正试图重排海岸线时间律法。",
            tacticsNote: "战役高潮首领级构装体，需结合打断、分散与元素破盾才能突破 21 点重甲。"
        ),

        // MARK: - 古墓霜影亡灵（7 种）
        OriginalCreatureTemplate(
            id: "undead.frost_drowned",
            name: "冰港溺亡水鬼",
            epithet: "永冻锚链尸",
            category: .frostboundUndead,
            sizeTier: .medium,
            roleTag: .skirmisher,
            challengeRating: 0.5,
            experienceValue: 100,
            armorClass: 12,
            maxHP: 22,
            hitDiceExpression: "3d8+8",
            speedText: "25 尺 · 游泳 35 尺",
            initiativeBonus: 1,
            strScore: 14, dexScore: 12, conScore: 14, intScore: 6, wisScore: 9, chaScore: 5,
            damageProfile: DamageAffinityProfile(relations: [.frost: .immune, .venom: .immune, .flame: .vulnerable, .starlight: .vulnerable]),
            conditionImmunities: ["中毒", "恐惧", "流血"],
            senses: "黑暗视觉 60 尺",
            languages: "生前海港残语",
            traits: [
                CreatureTrait(name: "冰水复生", description: "非星辉或烈焰伤害击倒时，有几率在下一轮以 1 HP 重新爬起。")
            ],
            actions: [
                CreatureAction(name: "冻僵枯爪抓撕", attackExpression: "1d20+4", damageExpression: "1d6+2", damageType: .frost, summary: "附加「霜冻」寒气，迟滞目标脚步。")
            ],
            loreSummary: "葬身冰寒外海却因星渊咒雾未能安息的水手尸骸，胸腔内塞满碎冰与锈蚀铁链。",
            tacticsNote: "极其畏惧火炬、烈焰瓶与神圣星辉法术。"
        ),

        OriginalCreatureTemplate(
            id: "undead.lantern_wraith",
            name: "提灯噬魂幽影",
            epithet: "白雾引路鬼",
            category: .frostboundUndead,
            sizeTier: .medium,
            roleTag: .lurker,
            challengeRating: 3,
            experienceValue: 700,
            armorClass: 14,
            maxHP: 52,
            hitDiceExpression: "8d8+16",
            speedText: "飞行 40 尺（穿墙虚体）",
            initiativeBonus: 4,
            strScore: 6, dexScore: 18, conScore: 13, intScore: 11, wisScore: 14, chaScore: 15,
            damageProfile: DamageAffinityProfile(relations: [.slashing: .resistant, .piercing: .resistant, .bludgeoning: .resistant, .shadow: .immune, .frost: .immune, .starlight: .vulnerable]),
            conditionImmunities: ["擒抱", "束缚", "倒地", "麻痹", "中毒", "流血"],
            senses: "黑暗视觉 90 尺",
            languages: "低语回音",
            traits: [
                CreatureTrait(name: "虚体穿壁", description: "可自由穿过实体石墙与门板，但结束回合停留在实心物内会受 1d10 力场挤伤。")
            ],
            actions: [
                CreatureAction(name: "抽魂冷触", attackExpression: "1d20+6", damageExpression: "3d6+2", damageType: .shadow, summary: "命中后使目标最大 HP 临时降低等量数值，直至完成长休。"),
                CreatureAction(name: "恐慌惨嚎", saveAttributeKey: "WIS", saveDC: 13, summary: "30 尺内生灵受精神震骇陷入「恐惧」2 轮。")
            ],
            loreSummary: "提着熄灭青铜灯盏在港口长阶游荡的半透明哀魂，专吸迷途者胸口的温热气息。",
            tacticsNote: "常规物理武器伤害减半，建议由星辉法术、附魔兵器或力场打击。"
        ),

        OriginalCreatureTemplate(
            id: "undead.barrow_knight",
            name: "霜墓古冢誓死骑士",
            epithet: "断誓重铠骸",
            category: .frostboundUndead,
            sizeTier: .medium,
            roleTag: .warden,
            challengeRating: 5,
            experienceValue: 1800,
            armorClass: 18,
            maxHP: 94,
            hitDiceExpression: "11d8+44",
            speedText: "30 尺",
            initiativeBonus: 1,
            strScore: 18, dexScore: 12, conScore: 18, intScore: 10, wisScore: 13, chaScore: 14,
            damageProfile: DamageAffinityProfile(relations: [.frost: .immune, .venom: .immune, .shadow: .resistant, .bludgeoning: .vulnerable]),
            conditionImmunities: ["魅惑", "恐惧", "中毒", "流血"],
            senses: "黑暗视觉 60 尺",
            languages: "古王国誓言语",
            legendaryTier: .elite,
            traits: [
                CreatureTrait(name: "冰霜战阵光环", description: "周围 10 尺敌方治疗效果减半，亡灵友军获得 +2 攻击。")
            ],
            actions: [
                CreatureAction(name: "霜纹双手巨剑", attackExpression: "1d20+8", damageExpression: "2d6+4", damageType: .slashing, summary: "附带 1d8 霜寒与「衰弱」诅咒（DC 14 体质豁免）。"),
                CreatureAction(name: "亡者盾冲（传奇动作）", attackExpression: "1d20+8", damageExpression: "1d8+4", damageType: .bludgeoning, isLegendaryAction: true, summary: "撞倒并打断目标姿势，施加「倒地」。")
            ],
            loreSummary: "身披结霜黑铁半身甲的古老卫士骸骨，眼窝中燃着两点幽冷的苍白鬼火。",
            tacticsNote: "钝击战锤对其脆化骨甲有奇效；切忌近距离打拉锯战。"
        ),

        OriginalCreatureTemplate(
            id: "undead.bone_collector",
            name: "缝骨拼装巨魔",
            epithet: "坟场屠夫",
            category: .frostboundUndead,
            sizeTier: .large,
            roleTag: .brute,
            challengeRating: 6,
            experienceValue: 2300,
            armorClass: 15,
            maxHP: 125,
            hitDiceExpression: "13d10+53",
            speedText: "30 尺",
            initiativeBonus: -1,
            strScore: 20, dexScore: 8, conScore: 19, intScore: 5, wisScore: 9, chaScore: 5,
            damageProfile: DamageAffinityProfile(relations: [.venom: .immune, .piercing: .resistant, .flame: .vulnerable]),
            conditionImmunities: ["魅惑", "恐惧", "中毒", "震慑"],
            senses: "黑暗视觉 60 尺",
            languages: "无",
            traits: [
                CreatureTrait(name: "多骨吸收", description: "战场上每有一名单位阵亡，巨魔可在回合开始吸取残骸回复 12 点 HP。")
            ],
            actions: [
                CreatureAction(name: "铁链骨锯横扫", attackExpression: "1d20+8", damageExpression: "3d8+5", damageType: .slashing, summary: "波及 10 尺内最多两名敌方单位并造成「流血」。"),
                CreatureAction(name: "骸骨投掷", attackExpression: "1d20+7", damageExpression: "2d10+5", damageType: .bludgeoning, summary: "射程 40/100 尺，砸倒击中者。")
            ],
            loreSummary: "由数十具战死者骨骼与锈蚀铁丝粗暴缝合起来的畸形肉山，左肩扛着沉重屠骨锯。",
            tacticsNote: "优先解决场边杂兵或用火焰焚化倒下尸体，阻止其回血。"
        ),

        OriginalCreatureTemplate(
            id: "undead.ash_banshee",
            name: "灰烬哀歌女妖",
            epithet: "熄灯夜哭灵",
            category: .frostboundUndead,
            sizeTier: .medium,
            roleTag: .controller,
            challengeRating: 7,
            experienceValue: 2900,
            armorClass: 15,
            maxHP: 96,
            hitDiceExpression: "15d8+28",
            speedText: "飞行 40 尺",
            initiativeBonus: 4,
            strScore: 6, dexScore: 18, conScore: 14, intScore: 13, wisScore: 15, chaScore: 18,
            damageProfile: DamageAffinityProfile(relations: [.frost: .immune, .shadow: .immune, .sonic: .immune, .starlight: .vulnerable]),
            conditionImmunities: ["魅惑", "恐惧", "倒地", "擒抱", "中毒"],
            senses: "黑暗视觉 90 尺",
            languages: "通晓生前古语",
            legendaryTier: .elite,
            traits: [
                CreatureTrait(name: "绝望灵气", description: "30 尺内所有非亡灵生物的死亡豁免承受 -2 惩罚。")
            ],
            actions: [
                CreatureAction(name: "断肠悲鸣（每场限 1 次）", damageExpression: "6d6", damageType: .psychic, saveAttributeKey: "CON", saveDC: 15, summary: "30 尺内所有听得见声音的目标若失败承受全额伤害并立刻陷入「震慑」1 轮。"),
                CreatureAction(name: "冰灰掠夺之触", attackExpression: "1d20+8", damageExpression: "3d8+4", damageType: .shadow, summary: "穿透护甲直击生命本源。")
            ],
            loreSummary: "披着褪色丧服飘浮在墓园古柏枝头的苍白怨灵，长发随无形寒风翻飞。",
            tacticsNote: "「沉默」法术可完美废掉她的断肠悲鸣，或提前备好耳塞与星辉反制。"
        ),

        OriginalCreatureTemplate(
            id: "undead.crypt_scholar_lich",
            name: "霜印秘典巫妖",
            epithet: "永冻书库执掌者",
            category: .frostboundUndead,
            sizeTier: .medium,
            roleTag: .controller,
            challengeRating: 11,
            experienceValue: 7200,
            armorClass: 18,
            maxHP: 162,
            hitDiceExpression: "19d8+76",
            speedText: "30 尺 · 悬浮 20 尺",
            initiativeBonus: 3,
            strScore: 10, dexScore: 16, conScore: 18, intScore: 21, wisScore: 17, chaScore: 16,
            damageProfile: DamageAffinityProfile(relations: [.frost: .immune, .venom: .immune, .shadow: .immune, .slashing: .resistant, .starlight: .vulnerable]),
            conditionImmunities: ["魅惑", "恐惧", "麻痹", "中毒", "流血"],
            senses: "真视 120 尺",
            languages: "通用语、星象古语、死灵密文",
            legendaryTier: .legendary,
            traits: [
                CreatureTrait(name: "命匣冰晶护盾", description: "巫妖保持专注时每轮开始恢复 10 点临时 HP，破除专注即可削弱其防护。")
            ],
            actions: [
                CreatureAction(name: "凛冬凋零射束", attackExpression: "1d20+10", damageExpression: "4d8+5", damageType: .shadow, summary: "命中附带「衰弱」与 2d6 霜寒撕裂。"),
                CreatureAction(name: "绝对零度棺柩", damageExpression: "7d6", damageType: .frost, saveAttributeKey: "CON", saveDC: 17, summary: "困住单体目标使其进入「麻痹」与「霜冻」，需队友打破冰壳或豁免脱困。"),
                CreatureAction(name: "死灵法术瞬发（传奇动作）", damageExpression: "3d8", damageType: .psychic, saveAttributeKey: "INT", saveDC: 17, isLegendaryAction: true, legendaryCost: 2, summary: "对 60 尺内最多三名目标倾泻灵魂冲击。")
            ],
            loreSummary: "为将百年星象禁书据为己有而主动将心脏封入永冻水晶的狂热大法师骸骨。",
            tacticsNote: "首要目标是用高频小伤逼迫其进行专注检定，打碎冰晶护盾再生效。"
        ),

        OriginalCreatureTemplate(
            id: "undead.pale_horseman",
            name: "苍白霜影无头督军",
            epithet: "永冬末日骑手",
            category: .frostboundUndead,
            sizeTier: .large,
            roleTag: .apexBoss,
            challengeRating: 13,
            experienceValue: 10000,
            armorClass: 20,
            maxHP: 230,
            hitDiceExpression: "20d10+120",
            speedText: "50 尺（幽冥战马疾驰）",
            initiativeBonus: 4,
            strScore: 22, dexScore: 18, conScore: 22, intScore: 14, wisScore: 16, chaScore: 19,
            damageProfile: DamageAffinityProfile(relations: [.frost: .immune, .shadow: .immune, .venom: .immune, .starlight: .vulnerable, .flame: .vulnerable]),
            conditionImmunities: ["魅惑", "恐惧", "中毒", "麻痹", "失明"],
            senses: "盲视 90 尺",
            languages: "死灵心灵震颤",
            legendaryTier: .legendary,
            traits: [
                CreatureTrait(name: "冲锋斩首势能", description: "在直线上移动至少 20 尺后发动骑枪突刺，若命中额外造成 3d8 穿刺伤害并击倒。")
            ],
            actions: [
                CreatureAction(name: "冰魄斩马长镰", attackExpression: "1d20+12", damageExpression: "3d10+6", damageType: .slashing, summary: "20 尺长柄挥扫，命中附带「流血」与 2d6 霜寒。"),
                CreatureAction(name: "亡魂号角呼啸", damageExpression: "5d8", damageType: .shadow, saveAttributeKey: "WIS", saveDC: 18, summary: "40 尺内所有敌人须过感知豁免，失败者陷入「恐惧」并散失临时护盾。"),
                CreatureAction(name: "幽马踏空突袭（传奇动作）", attackExpression: "1d20+12", damageExpression: "2d8+6", damageType: .bludgeoning, isLegendaryAction: true, summary: "无视借机攻击穿插阵型踏击敌方脆皮。")
            ],
            loreSummary: "骑乘一匹由冰雾与马骨拼成的幽蓝骏马、左手提着自己燃烧鬼火头颅的传奇亡灵将军。",
            tacticsNote: "利用狭窄地形限制其 50 尺冲锋路径，并用星辉与烈焰交替轰击。"
        )
    ]
}
