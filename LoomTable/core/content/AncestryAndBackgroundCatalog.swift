//
//  AncestryAndBackgroundCatalog.swift
//  LoomTable
//
//  【职责说明】：提供「织局 LoomTable」12 套原创血统/出身目录与 14 套原创角色社会背景目录（含天生特质、语言、工具熟练与人格钩子）。
//  【设计模式】：原型目录模式 (Catalog / Prototype)。
//  【设计原则】：遵循单一职责原则 (SRP)、开闭原则 (OCP) 与 100% 原创版权红线。
//

import Foundation

/// 【职责说明】：原创血统/族裔蓝图（定义基础速度、天然特质、感官特性与语言）。
/// 【设计模式】：不可变蓝图值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct AncestryBlueprint: Identifiable, Sendable, Equatable, Hashable {
    public let id: String
    public let title: String
    public let regionTag: String
    public let tagline: String
    public let baseSpeed: Int
    public let attributeSuggestion: String
    public let grantedLanguages: [String]
    public let traits: [TraitEntry]

    public init(
        id: String,
        title: String,
        regionTag: String,
        tagline: String,
        baseSpeed: Int = 30,
        attributeSuggestion: String,
        grantedLanguages: [String],
        traits: [TraitEntry]
    ) {
        self.id = id
        self.title = title
        self.regionTag = regionTag
        self.tagline = tagline
        self.baseSpeed = baseSpeed
        self.attributeSuggestion = attributeSuggestion
        self.grantedLanguages = grantedLanguages
        self.traits = traits
    }
}

/// 【职责说明】：原创角色过往背景蓝图（定义额外技能熟练、工具、语言与性格/理想/羁绊/弱点模板）。
/// 【设计模式】：不可变蓝图值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct BackgroundBlueprint: Identifiable, Sendable, Equatable, Hashable {
    public let id: String
    public let title: String
    public let tagline: String
    public let grantedSkills: [String]
    public let grantedTools: [String]
    public let grantedLanguages: [String]
    public let featureTrait: TraitEntry
    public let samplePersonality: String
    public let sampleIdeal: String
    public let sampleBond: String
    public let sampleFlaw: String

    public init(
        id: String,
        title: String,
        tagline: String,
        grantedSkills: [String],
        grantedTools: [String] = [],
        grantedLanguages: [String] = [],
        featureTrait: TraitEntry,
        samplePersonality: String,
        sampleIdeal: String,
        sampleBond: String,
        sampleFlaw: String
    ) {
        self.id = id
        self.title = title
        self.tagline = tagline
        self.grantedSkills = grantedSkills
        self.grantedTools = grantedTools
        self.grantedLanguages = grantedLanguages
        self.featureTrait = featureTrait
        self.samplePersonality = samplePersonality
        self.sampleIdeal = sampleIdeal
        self.sampleBond = sampleBond
        self.sampleFlaw = sampleFlaw
    }
}

/// 【职责说明】：集中管理 12 套原创血统/出身与 14 套原创角色背景目录。
/// 【设计模式】：静态目录注册表。
/// 【设计原则】：遵循开闭原则 (OCP)。
public enum AncestryAndBackgroundCatalog {

    public static let allAncestries: [AncestryBlueprint] = [
        AncestryBlueprint(
            id: "anc.harbor_mortal",
            title: "雾港自由民",
            regionTag: "自由港群岛",
            tagline: "适应力极强、善与各方势力斡旋的海港凡人后裔",
            baseSpeed: 30,
            attributeSuggestion: "任意两项属性 +1 或多面技能",
            grantedLanguages: ["通用语", "港湾手语"],
            traits: [
                TraitEntry(title: "四海通融", sourceTag: "出身特质", detail: "额外获得一项自选技能熟练与一门通行地方语言。")
            ]
        ),
        AncestryBlueprint(
            id: "anc.reef_ironborn",
            title: "礁岛铁裔",
            regionTag: "北方寒礁群",
            tagline: "骨骼致密、能在冷海狂涛中屏息久战的坚毅海民",
            baseSpeed: 25,
            attributeSuggestion: "体质 +2 · 力量 +1",
            grantedLanguages: ["通用语", "铁裔古语"],
            traits: [
                TraitEntry(title: "铜铸肺腑", sourceTag: "血统特质", detail: "水下屏息时间翻倍，对寒冷伤害与剧毒豁免具备抗性。"),
                TraitEntry(title: "磐石下盘", sourceTag: "血统特质", detail: "承受推拉强制位移时距离减半。")
            ]
        ),
        AncestryBlueprint(
            id: "anc.star_descendant",
            title: "星裔学脉",
            regionTag: "星轨观象塔",
            tagline: "双眸泛着微弱银辉、天生对天体引力与法网敏感的旅者",
            baseSpeed: 30,
            attributeSuggestion: "智力 +2 · 魅力 +1",
            grantedLanguages: ["通用语", "古星象文"],
            traits: [
                TraitEntry(title: "星夜视界", sourceTag: "血统特质", detail: "在微光与无灯星夜中拥有 60 尺清晰夜视能力。"),
                TraitEntry(title: "微光星引", sourceTag: "血统特质", detail: "天生习得「微缩星灯」戏法，迷途时总能感知正北方位。")
            ]
        ),
        AncestryBlueprint(
            id: "anc.cliff_nightkin",
            title: "崖巢夜行族",
            regionTag: "海岸峭壁群",
            tagline: "身形矫健、足底如猫般无声且擅于高空跃迁的夜幕族裔",
            baseSpeed: 35,
            attributeSuggestion: "敏捷 +2 · 感知 +1",
            grantedLanguages: ["通用语", "崖壁哨音语"],
            traits: [
                TraitEntry(title: "夜枭敏视", sourceTag: "血统特质", detail: "拥有 60 尺黑暗视觉并豁免部分强风导致的远程劣势。"),
                TraitEntry(title: "轻羽落地", sourceTag: "血统特质", detail: "自 20 尺以内坠落时只要敏捷检定通过即可不受伤害。")
            ]
        ),
        AncestryBlueprint(
            id: "anc.clockwork_forged",
            title: "黄铜机魂造物",
            regionTag: "司钟秘造工坊",
            tagline: "以星陨发条与炼金铜壳承载独立灵魂的精密人形构造体",
            baseSpeed: 30,
            attributeSuggestion: "体质 +2 · 智力 +1",
            grantedLanguages: ["通用语", "机械制图语"],
            traits: [
                TraitEntry(title: "免食不眠", sourceTag: "构造体特质", detail: "无需饮食呼吸，每日仅需进入 6 小时待机校准即可完成长休。"),
                TraitEntry(title: "铆接甲壳", sourceTag: "构造体特质", detail: "天生内建 +1 自然护甲加值，且免疫常规疾病。")
            ]
        ),
        AncestryBlueprint(
            id: "anc.sylvan_mosskin",
            title: "林渊苔息族",
            regionTag: "古柏迷雾林",
            tagline: "发丝间常伴草木清香、能倾听林间鸟兽低语的自然半精灵裔",
            baseSpeed: 30,
            attributeSuggestion: "感知 +2 · 敏捷 +1",
            grantedLanguages: ["通用语", "林语"],
            traits: [
                TraitEntry(title: "密林隐步", sourceTag: "血统特质", detail: "在雨雾、落叶或灌木轻度遮蔽中即可尝试躲藏。"),
                TraitEntry(title: "草木亲和", sourceTag: "血统特质", detail: "可向小型林鸟与野兽传达简单情绪和警告。")
            ]
        ),
        AncestryBlueprint(
            id: "anc.dune_sandwalker",
            title: "沙海日晷裔",
            regionTag: "南陆赤砂境",
            tagline: "适应极度酷暑与风沙的长途商旅守护民族",
            baseSpeed: 30,
            attributeSuggestion: "敏捷 +2 · 魅力 +1",
            grantedLanguages: ["通用语", "南陆沙语"],
            traits: [
                TraitEntry(title: "炙阳耐受", sourceTag: "血统特质", detail: "天然适应高温环境，缺水存活时间延长至常人三倍。"),
                TraitEntry(title: "砂影瞬步", sourceTag: "血统特质", detail: "每短休一次可令自身足迹在砂砾中完全隐没。")
            ]
        ),
        AncestryBlueprint(
            id: "anc.abyssal_tideblood",
            title: "渊海潮血者",
            regionTag: "深海裂谷边缘",
            tagline: "耳后生有微细鳃裂、能潜入深海遗迹而无惧水压的神秘混血",
            baseSpeed: 30,
            attributeSuggestion: "魅力 +2 · 体质 +1",
            grantedLanguages: ["通用语", "深渊海语"],
            traits: [
                TraitEntry(title: "水陆双栖", sourceTag: "血统特质", detail: "拥有 30 尺游泳速度并可在水下自由呼吸。"),
                TraitEntry(title: "深水抗压", sourceTag: "血统特质", detail: "免疫普通深海高压与冷水侵袭。")
            ]
        ),
        AncestryBlueprint(
            id: "anc.frost_giantkin",
            title: "霜崖巨脉人",
            regionTag: "极北冰川走廊",
            tagline: "身材高大魁梧、能徒手扛起船锚与巨木的北境混血勇士",
            baseSpeed: 30,
            attributeSuggestion: "力量 +2 · 体质 +1",
            grantedLanguages: ["通用语", "北境古部族语"],
            traits: [
                TraitEntry(title: "泰坦肩背", sourceTag: "血统特质", detail: "最大负重与推拉举重上限均以体型大一档（双倍）计算。"),
                TraitEntry(title: "冰原石肤", sourceTag: "血统特质", detail: "每短休一次可用反应抵消 1d12+体质调整值 点即将承受的伤害。")
            ]
        ),
        AncestryBlueprint(
            id: "anc.lantern_emberkin",
            title: "烛火炽血裔",
            regionTag: "熔炉群岛",
            tagline: "血液中流淌微弱火山余温、掌心随时可燃起照明火星的族裔",
            baseSpeed: 30,
            attributeSuggestion: "智力 +1 · 魅力 +2",
            grantedLanguages: ["通用语", "焰纹古语"],
            traits: [
                TraitEntry(title: "余烬抗性", sourceTag: "血统特质", detail: "对火焰伤害具有天然抗性。"),
                TraitEntry(title: "暖烛指火", sourceTag: "血统特质", detail: "弹指即可点燃火把或篝火，严寒天气不易失温。")
            ]
        ),
        AncestryBlueprint(
            id: "anc.archive_oldblood",
            title: "旧都学院遗民",
            regionTag: "旧城区学者聚落",
            tagline: "世代守护前朝文献与古钟记录的调查世家子弟",
            baseSpeed: 30,
            attributeSuggestion: "智力 +2 · 感知 +1",
            grantedLanguages: ["通用语", "古拉丁典籍文"],
            traits: [
                TraitEntry(title: "典籍记忆", sourceTag: "出身特质", detail: "看过的地图或数字密码在 7 天内可精确回忆九成细节。")
            ]
        ),
        AncestryBlueprint(
            id: "anc.wind_archipelago",
            title: "群岛帆翼族",
            regionTag: "东海群岛航线",
            tagline: "常年随风帆穿梭七海、骨骼轻灵且极度擅长船桅攀爬的海族",
            baseSpeed: 30,
            attributeSuggestion: "敏捷 +2 · 魅力 +1",
            grantedLanguages: ["通用语", "七海商语"],
            traits: [
                TraitEntry(title: "桅杆平衡", sourceTag: "出身特质", detail: "在颠簸甲板、绳索与屋脊上保持完美平衡，攀爬不减速。")
            ]
        )
    ]

    public static let allBackgrounds: [BackgroundBlueprint] = [
        BackgroundBlueprint(
            id: "bg.harbor_archivist",
            title: "海港档案馆抄书吏",
            tagline: "熟知历年航运日志、潮汐表与沉船证词的考据人员",
            grantedSkills: ["奥秘 / 星象", "历史 / 典籍"],
            grantedTools: ["银墨羽毛笔与羊皮卷筒"],
            grantedLanguages: ["古星象文"],
            featureTrait: TraitEntry(title: "雾港旧档通晓", sourceTag: "背景特长", detail: "在港口、修道院或学者会馆查阅公开历史卷宗时享有免检定特权。"),
            samplePersonality: "说话前习惯用指节轻敲怀表盖，随身携带三本不同颜色的笔记。",
            sampleIdeal: "一切看似超自然的灾厄背后，都有被刻意隐去的刻度与因果。",
            sampleBond: "决意找回失踪的老师父，他是唯一见过完整星图底稿的人。",
            sampleFlaw: "面对未解的古文字密码时容易忽略身后的物理危险。"
        ),
        BackgroundBlueprint(
            id: "bg.retired_lighthouse_sapper",
            title: "退役灯塔工兵",
            tagline: "曾驻守孤岛礁塔对抗狂风恶浪的资深海防士兵",
            grantedSkills: ["运动 / 攀爬", "察觉 / 警觉"],
            grantedTools: ["水文测深锤"],
            featureTrait: TraitEntry(title: "灯塔防线旧谊", sourceTag: "背景特长", detail: "各地灯塔守卫与港口哨兵都会把你视为同袍并提供免费食宿与哨所情报。"),
            samplePersonality: "话少声沉，每次进陌生房间前必先检查门闩与逃生窗。",
            sampleIdeal: "只要我还能举起盾牌，背后的人就不用回头。",
            sampleBond: "发誓守护雾港现存的所有灯塔学徒，不再重演当年孤立无援的惨剧。",
            sampleFlaw: "对官僚议会的高官抱有根深蒂固的不信任。"
        ),
        BackgroundBlueprint(
            id: "bg.underground_courier",
            title: "地下情报递送人",
            tagline: "穿梭屋脊与排水暗渠、替匿名雇主递送密函的夜行信使",
            grantedSkills: ["潜行 / 灵巧", "巧手 / 撬锁"],
            grantedTools: ["万能铜丝撬锁组"],
            grantedLanguages: ["港湾暗语行话"],
            featureTrait: TraitEntry(title: "雾港暗道熟稔", sourceTag: "背景特长", detail: "知晓几乎所有城镇下水暗渠与不被巡逻队知晓的屋檐捷径。"),
            samplePersonality: "永远站在视野最广的屋角或门框边，习惯把硬币在指缝翻滚。",
            sampleIdeal: "情报和退路一样，永远要准备两份以上。",
            sampleBond: "暗中照料下城区孤儿信使团的三名孩子。",
            sampleFlaw: "一旦觉得被人当成棋子利用，会不计后果地立刻反咬一口。"
        ),
        BackgroundBlueprint(
            id: "bg.guild_clock_apprentice",
            title: "司钟匠公会学徒",
            tagline: "自幼在巨型黄铜齿轮与报时星钟下成长的精密器械匠",
            grantedSkills: ["调查 / 考据", "巧手 / 撬锁"],
            grantedTools: ["司钟齿轮维修盒"],
            featureTrait: TraitEntry(title: "公会修理工牌", sourceTag: "背景特长", detail: "凭公会铜牌可平价采购黄铜构件，并向各地钟匠工坊借用精密熔炉。"),
            samplePersonality: "无论走到哪里都习惯倾听机械钟表或门锁发出的微弱滴答声。",
            sampleIdeal: "精密的秩序能让脆弱的凡人在残酷海洋上安居。",
            sampleBond: "亲手修复当年因故障停摆的那座家乡小星钟。",
            sampleFlaw: "强迫症般讨厌任何歪斜、生锈或运转卡顿的物件。"
        ),
        BackgroundBlueprint(
            id: "bg.deepsea_salvager",
            title: "沉船打捞潜手",
            tagline: "冒着海怪与暗流风险从旧舰残骸打捞遗物的水下老手",
            grantedSkills: ["运动 / 攀爬", "生存 / 追踪"],
            grantedTools: ["水文测深锤"],
            featureTrait: TraitEntry(title: "黑市鉴宝眼", sourceTag: "背景特长", detail: "一眼即可判断打捞上来的古董属于哪一年代及最安全销赃渠道。"),
            samplePersonality: "讲话带着浓重海风咸味，遇到珍稀宝物会忍不住估算成金币数。",
            sampleIdeal: "沉入海底的财宝属于敢潜下去捞起它的勇者。",
            sampleBond: "一定要偿清当年那艘救命打捞船遗留的维修欠款。",
            sampleFlaw: "遇到闪烁金光的未知宝箱时往往比同伴快半步伸手。"
        ),
        BackgroundBlueprint(
            id: "bg.wandering_chronicle_bard",
            title: "七海巡演说书人",
            tagline: "辗转酒馆与商船甲板传唱英雄史诗的流浪艺人",
            grantedSkills: ["表演 / 奏乐", "说服 / 交涉"],
            grantedTools: ["十弦旅人风琴"],
            featureTrait: TraitEntry(title: "酒馆舞台食宿", sourceTag: "背景特长", detail: "只要每晚登台演奏一曲，全城绝大多数酒馆与旅店都会提供免费晚饭与床铺。"),
            samplePersonality: "会把队友最狼狈的逃跑经历也润色成激动人心的史诗段子。",
            sampleIdeal: "只有被记住与传颂的故事，才能超越死亡长存。",
            sampleBond: "四处收集失传的古海歌谱，拼出完整乐章。",
            sampleFlaw: "为了打听一段好故事，有时会故意卷入不必要的八卦麻烦。"
        ),
        BackgroundBlueprint(
            id: "bg.plague_ship_surgeon",
            title: "远洋船医与药师",
            tagline: "在风浪摇晃的底舱中缝合创口与调配解毒剂的战地医师",
            grantedSkills: ["医药 / 包扎", "自然 / 地理"],
            grantedTools: ["战地止血急救包", "便携炼金试剂箱"],
            featureTrait: TraitEntry(title: "悬壶码头通行", sourceTag: "背景特长", detail: "码头医馆、修道院与贫民窟诊所总愿意向你提供基础药物补给与庇护所。"),
            samplePersonality: "手势极其沉稳，看待再恐怖的伤势也如同检视一卷修补图纸。",
            sampleIdeal: "在荒蛮与灾厄中保住同伴的脉搏，就是对死神最好的还击。",
            sampleBond: "誓要找出十年前那场海上怪病背后的炼金毒素源头。",
            sampleFlaw: "习惯用过度冷静的医学词汇评价生死，令常人觉得冷漠。"
        ),
        BackgroundBlueprint(
            id: "bg.fallen_noble_envoy",
            title: "没落世家外交官",
            tagline: "家道中落但仍保有印章、礼仪与盘根错节旧识网络的贵族后裔",
            grantedSkills: ["历史 / 典籍", "说服 / 交涉"],
            grantedTools: ["外交官火漆印章匣"],
            grantedLanguages: ["王室外交语"],
            featureTrait: TraitEntry(title: "旧勋礼遇", sourceTag: "背景特长", detail: "上流社会与地方治安官基于体面往往愿意给足你一席体面会谈的机会。"),
            samplePersonality: "即便衣角沾满泥泞，端起茶杯的小指角度依旧一丝不苟。",
            sampleIdeal: "名望应当用来庇护无力发声者，而非沦为掠夺工具。",
            sampleBond: "重振家族覆灭前守护的那座边境灯塔领地。",
            sampleFlaw: "自尊心极强，极难低头向曾看不起自己的商贾求助。"
        ),
        BackgroundBlueprint(
            id: "bg.forensic_tabloid_reporter",
            title: "旧都悬案调查记者",
            tagline: "怀揣左轮与速写本追踪都市怪谈与权贵丑闻的无畏撰稿人",
            grantedSkills: ["侦查细微", "洞察 / 察言"],
            grantedTools: ["秘档勘察放大镜组"],
            featureTrait: TraitEntry(title: "报馆排版人脉", sourceTag: "背景特长", detail: "可通过报社夜班渠道迅速验证人物履历并匿名散布全城风声。"),
            samplePersonality: "任何对话都会下意识拆解成导语、证词与嫌疑人动机。",
            sampleIdeal: "真相或许会迟到，但印在头版上的铅字永不沉默。",
            sampleBond: "仍在追查去年冬季离奇停刊的前任总编失踪案。",
            sampleFlaw: "明明知道前方暗藏陷阱，仍忍不住想再多拍一张证据速写。"
        ),
        BackgroundBlueprint(
            id: "bg.temple_bell_acolyte",
            title: "晨曦钟楼见习修士",
            tagline: "自小在礼拜堂与海风钟声中照料灯火、抄录经卷的虔诚侍奉者",
            grantedSkills: ["宗教 / 典仪", "洞察 / 察言"],
            grantedLanguages: ["圣钟古典语"],
            featureTrait: TraitEntry(title: "神殿庇护所", sourceTag: "背景特长", detail: "同信仰圣殿与巡礼修院会为你及同行同伴提供免费治疗仪式与简朴食宿。"),
            samplePersonality: "每当感到紧张时，指尖会无意识轻抚胸前小铜铃圣徽。",
            sampleIdeal: "黑夜越深，灯塔的光芒就越应当毫不犹豫地亮起。",
            sampleBond: "受大司祭所托将一枚刻有星标的古老铜铃送往远方。",
            sampleFlaw: "对背弃誓言的叛道者容易表现出过度严苛的谴责。"
        ),
        BackgroundBlueprint(
            id: "bg.smuggler_quartermaster",
            title: "雾夜走私船大副",
            tagline: "熟悉免税暗港、双层货舱与海防巡逻作息表的狡黠船员",
            grantedSkills: ["欺瞒 / 套话", "巧手 / 撬锁"],
            grantedTools: ["双轴水银罗盘"],
            featureTrait: TraitEntry(title: "黑潮船帮口令", sourceTag: "背景特长", detail: "只需对上码头暗语，即可悄悄搭乘不登记乘客名单的夜间快船。"),
            samplePersonality: "先看退路和后门，最后才看雇主桌上的金币袋。",
            sampleIdeal: "海洋是自由的，不该被贪婪的关税锁链层层捆绑。",
            sampleBond: "无论走多远，绝不拖欠老船长半枚银星币的恩情。",
            sampleFlaw: "绝不相信任何穿官方制服的人主动提供的好意。"
        ),
        BackgroundBlueprint(
            id: "bg.wilderness_cartographer",
            title: "未知星界测绘师",
            tagline: "背负等高线尺板与罗盘绘制无人涉足之险境地图的勘探专家",
            grantedSkills: ["生存 / 追踪", "自然 / 地理"],
            grantedTools: ["测绘师等高线仪具"],
            featureTrait: TraitEntry(title: "地形精准速绘", sourceTag: "背景特长", detail: "凡走过之地皆可瞬间推算海拔、水源走向与最安全的伏击/扎营高地。"),
            samplePersonality: "每到一处高坡总会停下脚步用炭笔在羊皮边角添画几笔。",
            sampleIdeal: "把地图上的每一块「未知迷雾」填满真实等高线。",
            sampleBond: "寻找传说中每隔百年才露出一夜的黑曜石沉没岛屿。",
            sampleFlaw: "遇到未标注过的迷宫岔路时，宁愿绕远路也要测完每条支线。"
        ),
        BackgroundBlueprint(
            id: "bg.saltcrown_bodyguard",
            title: "商队重装保镖",
            tagline: "受雇护送高价值星砂与秘银货车的全副武装职业护卫",
            grantedSkills: ["威吓 / 震慑", "察觉 / 警觉"],
            grantedTools: ["铜管战信号角"],
            featureTrait: TraitEntry(title: "商路护卫通行契", sourceTag: "背景特长", detail: "凭旧日护卫契约可向沿途商栈申请马匹补给与武器基础养护。"),
            samplePersonality: "吃饭总背靠墙壁面对大门，手边兵器绝不离一臂之距。",
            sampleIdeal: "拿了雇主的银币，就得把货物和性命一并安稳送到终点。",
            sampleBond: "在一次伏击中替我挡箭而伤残的搭档如今隐居在雾港。",
            sampleFlaw: "过于务实，对没有报酬的单纯善举往往心存疑虑。"
        ),
        BackgroundBlueprint(
            id: "bg.astral_expedition_cook",
            title: "远征队随行炊事官",
            tagline: "坚信「一锅热汤能稳住任何濒临崩溃队伍」的传奇后勤多面手",
            grantedSkills: ["自然 / 地理", "医药 / 包扎"],
            grantedTools: ["采药师干燥皮囊"],
            featureTrait: TraitEntry(title: "星野暖胃宴", sourceTag: "背景特长", detail: "长休或短休时利用沿途香料烹制暖汤，全队额外获得少量精神安定恢复。"),
            samplePersonality: "背包里除了锅铲与海盐，总还有两包随时能分给流浪汉的干粮。",
            sampleIdeal: "无论冒险多艰难，都不该让同伴空着肚子去面对怪物。",
            sampleBond: "立志尝遍大陆南北七大自由港的所有海鲜汤秘方。",
            sampleFlaw: "绝不允许任何人在自己精心照料的营地篝火旁浪费食物。"
        )
    ]

    public static func ancestry(id: String) -> AncestryBlueprint? {
        allAncestries.first { $0.id == id }
    }

    public static func background(id: String) -> BackgroundBlueprint? {
        allBackgrounds.first { $0.id == id }
    }
}
