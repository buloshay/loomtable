//
//  OriginalSampleAtlasFactory.swift
//  LoomTable
//
//  【职责说明】：构造 100% 原创的内置示例战役数据集《雾港星钟 · 潮汐密约》，用于一键装载体验与集成测试。
//  【设计模式】：工厂方法模式 (Factory Method)，产出完整关联的战役、角色、NPC、地点、任务、物品、阵营、团务与战斗预设。
//  【设计原则】：遵循单一职责原则 (SRP) 与版权原创红线，所有名称、历史、机构与人物全原创编写。
//

import Foundation

/// 【职责说明】：承载一键装载产出的完整原创世界观数据集。
/// 【设计模式】：不可变数据包 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SampleAtlasBundle: Sendable {
    public let campaign: Campaign
    public let characters: [Character]
    public let npcs: [NPC]
    public let locations: [Location]
    public let quests: [Quest]
    public let items: [Item]
    public let factions: [Faction]
    public let sessions: [SessionLog]
    public let diceRolls: [DiceRoll]
    public let encounter: CombatEncounter
    public let chronicleEvents: [ChronicleEvent]
}

/// 【职责说明】：生成完全原创、全关系闭环的示例战役《雾港星钟 · 潮汐密约》。
/// 【设计模式】：工厂模式 (Factory)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum OriginalSampleAtlasFactory {

    /// 固定基准时间戳偏移，便于列表自然呈现近期开团顺序
    public static func makeSampleBundle(referenceDate: Date = Date()) -> SampleAtlasBundle {
        let campaignId = UUID()
        let day: TimeInterval = 86_400

        // 1. 原创战役
        let campaign = Campaign(
            id: campaignId,
            title: "雾港星钟 · 潮汐密约",
            subtitle: "铜钟停摆的潮汐自由港，藏着一桩被海水抹去的百年契约",
            synopsis: """
            立于无尽白雾海湾尽头的「雾港」，是一座依靠三座巨型黄铜星钟校准潮汐与航道的孤立自由港。
            自去年深秋起，位于外港礁石上的第三星钟在午夜总会自动倒转七格，退潮时更露出了地图上从未记载的黑曜石台阶。
            受雇于海港议会与星象学社的冒险小队，必须在冬季大风雪封锁航线之前，查明潮汐异常与失踪钟匠的去向。
            """,
            rulesetKind: .classicFantasy,
            customRulesetName: "",
            userRole: .gameMaster,
            phase: .active,
            accentHex: "#C89B54",
            emblem: .starClock,
            worldEra: "星钟历 418 年",
            currentInGameDate: "霜降月 14 日 · 朔潮夜",
            sessionCadence: "每周五晚 20:00",
            houseRulesNotes: "1. 关键调查检定允许以故事羁绊换取优势；2. 每次长休需消耗一份淡水或灯油补给；3. 允许玩家主动提出失败代价。",
            tags: ["海港悬疑", "黄铜蒸汽", "星象奇幻", "原创示范"],
            isSample: true,
            createdAt: referenceDate.addingTimeInterval(-14 * day),
            updatedAt: referenceDate.addingTimeInterval(-1 * day),
            lastPlayedAt: referenceDate.addingTimeInterval(-1 * day)
        )

        // 2. 原创地点 ID 预分配，建立完整外键链接
        let harborSquareId = UUID()
        let brassClocktowerId = UUID()

        // 3. 原创阵营 ID 预分配
        let bellkeepersGuildId = UUID()
        let saltcrownConsortiumId = UUID()

        // 4. 原创 NPC ID 预分配
        let npcClockmakerId = UUID()
        let npcMerchantId = UUID()
        let npcFerrymanId = UUID()
        let encounterId = UUID()

        // 5. 三位完整原创玩家角色
        let char1Id = UUID()
        let char2Id = UUID()
        let char3Id = UUID()

        let shenYanzhou = Character(
            id: char1Id,
            campaignId: campaignId,
            name: "沈砚舟",
            epithet: "观星抄录师",
            playerName: "林致",
            isPlayerCharacter: true,
            rulesetKind: .classicFantasy,
            ancestryOrOrigin: "南境迁民",
            archetypeOrClass: "织星学者",
            subclassOrSpecialty: "天文秘契派",
            background: "海港档案馆抄书吏",
            ethos: "求真审慎",
            levelOrTier: 3,
            experiencePoints: 1450,
            attributes: [
                AttributeEntry(key: "STR", label: "力量", score: 9),
                AttributeEntry(key: "DEX", label: "敏捷", score: 14),
                AttributeEntry(key: "CON", label: "体质", score: 12),
                AttributeEntry(key: "INT", label: "智力", score: 17, isPrimary: true),
                AttributeEntry(key: "WIS", label: "感知", score: 15, isPrimary: true),
                AttributeEntry(key: "CHA", label: "魅力", score: 11)
            ],
            maxHP: 22,
            currentHP: 19,
            temporaryHP: 2,
            armorOrDefense: 13,
            initiativeBonus: 2,
            speedOrMobility: 30,
            willpowerCurrent: 14,
            willpowerMax: 15,
            resourcePools: [
                ResourcePool(name: "星矩法印", currentValue: 3, maximumValue: 4, recoveryCadence: "长休回满"),
                ResourcePool(name: "观测透镜电荷", currentValue: 2, maximumValue: 2, recoveryCadence: "黎明重置")
            ],
            skills: [
                SkillEntry(name: "星象与奥秘", governingAttributeKey: "INT", proficiencyRank: 2),
                SkillEntry(name: "古文破译", governingAttributeKey: "INT", proficiencyRank: 1),
                SkillEntry(name: "夜间察觉", governingAttributeKey: "WIS", proficiencyRank: 1),
                SkillEntry(name: "潜行隐蔽", governingAttributeKey: "DEX", proficiencyRank: 0)
            ],
            traits: [
                TraitEntry(title: "星盘定锚", sourceTag: "职业秘技", detail: "消耗 1 枚星矩法印，使 30 尺内友军在下一次检定中避免大失败。"),
                TraitEntry(title: "雾港旧档通晓", sourceTag: "背景专长", detail: "在港务厅与修道院翻阅古旧航海图时无需进行基础检索检定。")
            ],
            equipmentSummary: "黄铜袖珍星盘、防潮羊皮卷筒、煤气风灯、银墨羽毛笔与短匕首。",
            backstory: "三年前因一页残缺的《潮汐年鉴》只身来到雾港，却在档案室深处发现自己祖父的名字出现在百年前失踪船长的证词末尾。",
            personalityTraits: "说话前习惯用指节轻敲怀表盖，随身携带三本不同颜色的笔记。",
            ideals: "一切看似超自然的灾厄背后，都有被刻意隐去的刻度与因果。",
            bonds: "决意找回失踪的老钟匠布伦南，他是唯一见过完整星图底稿的人。",
            flaws: "面对未解的古文字密码时容易忽略身后的物理危险。",
            portraitSigil: .astrolabe,
            accentHex: "#C89B54",
            isArchived: false,
            isSample: true,
            archetypeTemplateId: "tpl.star_scholar",
            savingThrows: [
                SavingThrowEntry(attributeKey: "STR", label: "力量豁免"),
                SavingThrowEntry(attributeKey: "DEX", label: "敏捷豁免"),
                SavingThrowEntry(attributeKey: "CON", label: "体质豁免"),
                SavingThrowEntry(attributeKey: "INT", label: "智力豁免", isProficient: true),
                SavingThrowEntry(attributeKey: "WIS", label: "感知豁免", isProficient: true),
                SavingThrowEntry(attributeKey: "CHA", label: "魅力豁免")
            ],
            proficiencies: CharacterProficiencies(
                armorProficiencies: ["无甲常服"],
                weaponProficiencies: ["渡鸦短匕", "黄铜观测短杖"],
                toolProficiencies: ["袖珍黄铜星盘", "银墨羽毛笔"],
                languages: ["通用语", "古星象文", "港湾手语"]
            ),
            equipmentItems: EquipmentCatalog.makeStarterLoadout(fromIds: [
                "eq.wpn.brass_quarterstaff",
                "eq.wpn.iron_dagger",
                "eq.arm.scholar_coat",
                "eq.tool.pocket_astrolabe",
                "eq.foc.observation_lens",
                "eq.gear.gas_storm_lantern"
            ]),
            spellbook: CharacterSpellbook(
                castingAttributeKey: "INT",
                castingStyleLabel: "全环阶施法",
                recoversSlotsOnShortRest: false,
                slotPools: [
                    SpellSlotPool(circle: 1, currentSlots: 3, maxSlots: 4),
                    SpellSlotPool(circle: 2, currentSlots: 2, maxSlots: 2)
                ],
                knownSpells: SpellCatalog.makeStarterSpells(fromIds: [
                    "sp.c0.starlight_spark",
                    "sp.c0.constellation_lamp",
                    "sp.c1.astral_missiles",
                    "sp.c1.astrolabe_shield",
                    "sp.c1.detect_leyline",
                    "sp.c2.star_step_blink"
                ])
            ),
            vitality: CharacterVitalityProfile(hitDieKind: .d6, hitDiceSpent: 0),
            heraldry: CharacterHeraldryConfig(
                coreEmblem: .astrolabe,
                shieldStyle: .astrolabeRing,
                pattern: .concentricRings,
                primaryHex: "#C89B54",
                secondaryHex: "#141F36",
                mottoRibbon: "万象归轨",
                constellationSeed: 42
            ),
            createdAt: referenceDate.addingTimeInterval(-12 * day),
            updatedAt: referenceDate.addingTimeInterval(-1 * day)
        )

        let luojia = Character(
            id: char2Id,
            campaignId: campaignId,
            name: "洛迦·铁锚",
            epithet: "防波堤守卫",
            playerName: "陈骁",
            isPlayerCharacter: true,
            rulesetKind: .classicFantasy,
            ancestryOrOrigin: "礁岛铁裔",
            archetypeOrClass: "潮汐护卫",
            subclassOrSpecialty: "重甲破浪手",
            background: "退役灯塔工兵",
            ethos: "信守誓言",
            levelOrTier: 3,
            experiencePoints: 1450,
            attributes: [
                AttributeEntry(key: "STR", label: "力量", score: 17, isPrimary: true),
                AttributeEntry(key: "DEX", label: "敏捷", score: 11),
                AttributeEntry(key: "CON", label: "体质", score: 16, isPrimary: true),
                AttributeEntry(key: "INT", label: "智力", score: 10),
                AttributeEntry(key: "WIS", label: "感知", score: 12),
                AttributeEntry(key: "CHA", label: "魅力", score: 11)
            ],
            maxHP: 34,
            currentHP: 26,
            temporaryHP: 0,
            armorOrDefense: 18,
            initiativeBonus: 0,
            speedOrMobility: 25,
            willpowerCurrent: 12,
            willpowerMax: 12,
            resourcePools: [
                ResourcePool(name: "坚盾壁垒", currentValue: 2, maximumValue: 2, recoveryCadence: "短休恢复"),
                ResourcePool(name: "信号焰火弹", currentValue: 3, maximumValue: 4, recoveryCadence: "港口补给")
            ],
            skills: [
                SkillEntry(name: "角力与破门", governingAttributeKey: "STR", proficiencyRank: 2),
                SkillEntry(name: "水文与绳结", governingAttributeKey: "WIS", proficiencyRank: 1),
                SkillEntry(name: "威吓震慑", governingAttributeKey: "CHA", proficiencyRank: 1)
            ],
            traits: [
                TraitEntry(title: "锚链拦截", sourceTag: "护卫本能", detail: "当邻近 5 尺内的同伴遭受近战袭击时，可用反应将盾牌横挡其前。"),
                TraitEntry(title: "铜铸肺腑", sourceTag: "出身特质", detail: "在水下屏息时间翻倍，并免疫常规海雾寒症。")
            ],
            equipmentSummary: "镶铆青铜塔盾、重型船用战锤、盐渍锁子甲、三十尺麻绳钩爪。",
            backstory: "曾在外海三号灯塔独守七个寒冬。那场将她小队吞没的异常大潮里，她听见海水深处传来与港内星钟完全一致的敲击声。",
            personalityTraits: "话少声沉，每次进陌生房间前必先检查门闩与逃生窗。",
            ideals: "只要我还能举起盾牌，背后的人就不用回头。",
            bonds: "发誓守护雾港现存的所有灯塔学徒，不再重演当年孤立无援的惨剧。",
            flaws: "对海商议会的高官抱有根深蒂固的不信任。",
            portraitSigil: .anchorShield,
            accentHex: "#3D8B74",
            isArchived: false,
            isSample: true,
            archetypeTemplateId: "tpl.tidal_sentinel",
            savingThrows: [
                SavingThrowEntry(attributeKey: "STR", label: "力量豁免", isProficient: true),
                SavingThrowEntry(attributeKey: "DEX", label: "敏捷豁免"),
                SavingThrowEntry(attributeKey: "CON", label: "体质豁免", isProficient: true),
                SavingThrowEntry(attributeKey: "INT", label: "智力豁免"),
                SavingThrowEntry(attributeKey: "WIS", label: "感知豁免"),
                SavingThrowEntry(attributeKey: "CHA", label: "魅力豁免")
            ],
            proficiencies: CharacterProficiencies(
                armorProficiencies: ["轻甲", "中甲", "重甲", "盾牌"],
                weaponProficiencies: ["简易兵器", "军用近战", "投掷标枪"],
                toolProficiencies: ["水文测深锤"],
                languages: ["通用语", "港湾手语"]
            ),
            equipmentItems: EquipmentCatalog.makeStarterLoadout(fromIds: [
                "eq.wpn.ship_warhammer",
                "eq.arm.salt_chainmail",
                "eq.shd.riveted_bronze_tower",
                "eq.gear.hemp_rope_30"
            ]),
            vitality: CharacterVitalityProfile(hitDieKind: .d10, hitDiceSpent: 0),
            heraldry: CharacterHeraldryConfig(
                coreEmblem: .anchorShield,
                shieldStyle: .heater,
                pattern: .perChevron,
                primaryHex: "#3D8B74",
                secondaryHex: "#141F36",
                mottoRibbon: "盾在人在",
                constellationSeed: 19
            ),
            createdAt: referenceDate.addingTimeInterval(-12 * day),
            updatedAt: referenceDate.addingTimeInterval(-2 * day)
        )

        let afra = Character(
            id: char3Id,
            campaignId: campaignId,
            name: "阿芙拉·灰羽",
            epithet: "雾夜信使",
            playerName: "苏璃",
            isPlayerCharacter: true,
            rulesetKind: .classicFantasy,
            ancestryOrOrigin: "崖巢夜行族",
            archetypeOrClass: "影隙游侠",
            subclassOrSpecialty: "索道潜行者",
            background: "地下情报递送人",
            ethos: "实用主义",
            levelOrTier: 3,
            experiencePoints: 1450,
            attributes: [
                AttributeEntry(key: "STR", label: "力量", score: 10),
                AttributeEntry(key: "DEX", label: "敏捷", score: 18, isPrimary: true),
                AttributeEntry(key: "CON", label: "体质", score: 12),
                AttributeEntry(key: "INT", label: "智力", score: 13),
                AttributeEntry(key: "WIS", label: "感知", score: 13),
                AttributeEntry(key: "CHA", label: "魅力", score: 14, isPrimary: true)
            ],
            maxHP: 24,
            currentHP: 24,
            temporaryHP: 0,
            armorOrDefense: 16,
            initiativeBonus: 4,
            speedOrMobility: 35,
            willpowerCurrent: 13,
            willpowerMax: 13,
            resourcePools: [
                ResourcePool(name: "影步钩索", currentValue: 3, maximumValue: 3, recoveryCadence: "短休整理")
            ],
            skills: [
                SkillEntry(name: "屋脊潜行", governingAttributeKey: "DEX", proficiencyRank: 2),
                SkillEntry(name: "精密撬锁", governingAttributeKey: "DEX", proficiencyRank: 2),
                SkillEntry(name: "黑话与套话", governingAttributeKey: "CHA", proficiencyRank: 1),
                SkillEntry(name: "高空平衡", governingAttributeKey: "DEX", proficiencyRank: 1)
            ],
            traits: [
                TraitEntry(title: "盲区伏击", sourceTag: "游侠技法", detail: "从阴影或高处发动首轮突袭时，附带额外穿透伤害。"),
                TraitEntry(title: "雾港暗道熟稔", sourceTag: "街头耳目", detail: "知晓码头区七条不被巡逻队知晓的排水暗渠。")
            ],
            equipmentSummary: "双联手弩、黑曜石镀层短剑、滑索铁爪、多格伪装披风、万能铜丝组。",
            backstory: "自幼在雾港屋脊与船桅间讨生活。三天前有人匿名付了双倍金币托她往第三星钟送一只无字铅盒，交货后雇主却人间蒸发。",
            personalityTraits: "永远站在视野最广的屋角或门框边，习惯把硬币在指缝翻滚。",
            ideals: "情报和退路一样，永远要准备两份以上。",
            bonds: "暗中照顾下城区孤儿信使团的三名孩子。",
            flaws: "一旦觉得被人当成棋子利用，会不计后果地立刻反咬一口。",
            portraitSigil: .ravenQuill,
            accentHex: "#5B6EE1",
            isArchived: false,
            isSample: true,
            archetypeTemplateId: "tpl.mist_courier",
            savingThrows: [
                SavingThrowEntry(attributeKey: "STR", label: "力量豁免"),
                SavingThrowEntry(attributeKey: "DEX", label: "敏捷豁免", isProficient: true),
                SavingThrowEntry(attributeKey: "CON", label: "体质豁免"),
                SavingThrowEntry(attributeKey: "INT", label: "智力豁免", isProficient: true),
                SavingThrowEntry(attributeKey: "WIS", label: "感知豁免"),
                SavingThrowEntry(attributeKey: "CHA", label: "魅力豁免")
            ],
            proficiencies: CharacterProficiencies(
                armorProficiencies: ["轻甲"],
                weaponProficiencies: ["简易兵器", "手弩", "短剑"],
                toolProficiencies: ["万能铜丝撬锁组"],
                languages: ["通用语", "港湾暗语行话"]
            ),
            equipmentItems: EquipmentCatalog.makeStarterLoadout(fromIds: [
                "eq.wpn.dual_hand_crossbow",
                "eq.wpn.obsidian_shortsword",
                "eq.arm.studded_courier_coat",
                "eq.tool.universal_pickset",
                "eq.gear.zipline_grapnel"
            ]),
            vitality: CharacterVitalityProfile(hitDieKind: .d8, hitDiceSpent: 0),
            heraldry: CharacterHeraldryConfig(
                coreEmblem: .ravenQuill,
                shieldStyle: .kite,
                pattern: .diagonalBend,
                primaryHex: "#5B6EE1",
                secondaryHex: "#141F36",
                mottoRibbon: "无痕而行",
                constellationSeed: 73
            ),
            createdAt: referenceDate.addingTimeInterval(-11 * day),
            updatedAt: referenceDate.addingTimeInterval(-2 * day)
        )

        // 6. 两位原创阵营（含 Step 4 深度档案与 PC↔派系关系矩阵）
        let factions = [
            Faction(
                id: bellkeepersGuildId,
                campaignId: campaignId,
                name: "司钟匠公会",
                motto: "齿合则海平，刻停则厄生",
                emblem: .starClock,
                influenceTier: 7,
                reputationScore: 35,
                headquartersLocationId: brassClocktowerId,
                leaderNPCId: npcClockmakerId,
                publicAgenda: "维持三座黄铜星钟百年如一日的精准报时与潮汐预报，驻守 [[外礁第三星钟塔]]。",
                hiddenAgenda: "第三星钟内部并非纯机械驱动，其核心封存着一枚随时可能苏醒的深海星陨。",
                rivalFactionIds: [saltcrownConsortiumId],
                tags: ["工匠", "星钟", "守秘"],
                isSample: true,
                wikiProfile: FactionWikiProfile(
                    influenceScope: "三座黄铜星钟塔 · 内港天文测绘坊",
                    resourcesAndStrength: "掌握精密发条工坊、星象校准图册及全港应急排水暗道密钥",
                    memberNPCIds: [npcClockmakerId],
                    controlledLocationIds: [brassClocktowerId],
                    partyStandingHistory: [
                        FactionStandingLog(previousScore: 0, newScore: 20, reason: "沈砚舟主动上交残缺《潮汐年鉴》并协助比对刻痕", sessionNumber: 1, inGameDateLabel: "霜降月 11 日"),
                        FactionStandingLog(previousScore: 20, newScore: 35, reason: "小队在废旧工坊妥善保护了布伦南的半页擒纵草图", sessionNumber: 2, inGameDateLabel: "霜降月 14 日")
                    ],
                    characterRelations: [
                        CharacterFactionStanding(characterId: char1Id, characterName: "沈砚舟", score: 50, rankOrTitle: "特邀星图顾问", note: "因祖父旧档获公会元老破格信任"),
                        CharacterFactionStanding(characterId: char2Id, characterName: "洛迦·铁锚", score: 30, rankOrTitle: "灯塔战友", note: "曾多次护送工匠登塔维修"),
                        CharacterFactionStanding(characterId: char3Id, characterName: "阿芙拉·灰羽", score: 15, rankOrTitle: "守密信使", note: "公会暂未察觉她截留了无字封条")
                    ]
                )
            ),
            Faction(
                id: saltcrownConsortiumId,
                campaignId: campaignId,
                name: "盐冠海商联合",
                motto: "白雾遮眼时，唯有黄金指路",
                emblem: .waxSeal,
                influenceTier: 8,
                reputationScore: -10,
                headquartersLocationId: harborSquareId,
                leaderNPCId: npcMerchantId,
                publicAgenda: "掌控 [[雾港鱼灯广场]] 盐铁税权与外洋远航特许状，维持港口商业运转。",
                hiddenAgenda: "企图借第三星钟停摆造成的潮汐退却，打捞百年前沉没于暗礁下的黄金船骸。",
                rivalFactionIds: [bellkeepersGuildId],
                tags: ["商团", "议会", "野心"],
                isSample: true,
                wikiProfile: FactionWikiProfile(
                    influenceScope: "内港码头税关 · 议会席位半数 · 私掠护航队",
                    resourcesAndStrength: "雄厚银索尔储备、两艘武装打捞驳船与港口治安官暗线",
                    memberNPCIds: [npcMerchantId],
                    controlledLocationIds: [harborSquareId],
                    partyStandingHistory: [
                        FactionStandingLog(previousScore: 0, newScore: 10, reason: "正式接下卡蜜拉的悬赏委托", sessionNumber: 1, inGameDateLabel: "霜降月 11 日"),
                        FactionStandingLog(previousScore: 10, newScore: -10, reason: "挫败蒙面水手毁灭账本行动，引起商团副官猜忌", sessionNumber: 1, inGameDateLabel: "霜降月 11 日")
                    ],
                    characterRelations: [
                        CharacterFactionStanding(characterId: char1Id, characterName: "沈砚舟", score: -5, rankOrTitle: "受雇调查员", note: "被视作爱钻牛角尖的学者"),
                        CharacterFactionStanding(characterId: char2Id, characterName: "洛迦·铁锚", score: -35, rankOrTitle: "旧部宿怨", note: "三号灯塔失守旧案让双方互相敌视"),
                        CharacterFactionStanding(characterId: char3Id, characterName: "阿芙拉·灰羽", score: 5, rankOrTitle: "地下耳目", note: "商团试图拉拢她监视同伴")
                    ]
                )
            )
        ]

        // 7. 两位原创地点（含世界地图归一化坐标与 Step 4 传闻/到访履历）
        let locations = [
            Location(
                id: harborSquareId,
                campaignId: campaignId,
                name: "雾港鱼灯广场",
                scale: .district,
                regionSubtitle: "内港中枢 · 湿漉石板区",
                summary: "由鲸油灯柱环绕的半圆形交易广场，正中央矗立着刻满历年大潮水位的青铜潮汐碑；[[卡蜜拉·盐冠]] 与 [[摆渡人瓦伦]] 常于此现身。",
                sensoryAtmosphere: "咸腥的海雾混着烤麦饼与煤焦油的气味，远处不时传来船坞铁链撞击的回响。",
                gmSecrets: "潮汐碑底座第十二块青石板可以旋转，下方通往 [[司钟匠公会]] 早年预留的应急排水道。",
                hazardRating: 2,
                isExplored: true,
                controllingFactionId: saltcrownConsortiumId,
                mapCoordinateX: 0.36,
                mapCoordinateY: 0.58,
                mapLayerKey: "harbor",
                tags: ["交易中枢", "情报聚点"],
                emblem: .lighthouse,
                isSample: true,
                wikiProfile: LocationWikiProfile(
                    category: .settlement,
                    governanceAndOrder: "海港议会与盐冠武装巡逻队联合维持昼夜秩序",
                    dangerNotes: "低危贸易区；午夜浓雾后巷偶有水手械斗与灭口伏击。",
                    rumors: [
                        LocationRumorEntry(title: "潮汐碑半夜渗水", content: "每到退潮最深时，碑座第十二块石板缝隙会冒出带铁锈味的温水。", isTrue: true, isRevealedToPlayers: true),
                        LocationRumorEntry(title: "商团私船暗夜卸货", content: "有人看见无灯旗驳船从鱼灯码头东侧暗闸进出。", isTrue: true, isRevealedToPlayers: false)
                    ],
                    residentNPCIds: [npcMerchantId, npcFerrymanId],
                    playerLoreNotes: "雾港的心脏地带，所有外地货船登记、悬赏告示与渡口雇船皆汇聚于此。"
                )
            ),
            Location(
                id: brassClocktowerId,
                campaignId: campaignId,
                name: "外礁第三星钟塔",
                scale: .landmark,
                regionSubtitle: "外港断崖 · 退潮方可达",
                summary: "高达四十寻的铸铁与黄铜混合塔楼，由 [[司钟匠公会]] 建造，唯有每日两次退潮露出石堤时才能徒步接近。",
                sensoryAtmosphere: "耳畔充斥着巨型摆轮停滞后的低频嗡鸣，铜壁凝结着发凉的白霜与盐粒。",
                gmSecrets: "钟摆顶端的星象盘已被人为替换成黑曜石铭文盘，每到午夜会倒转七格打开水下密门。",
                hazardRating: 6,
                isExplored: false,
                controllingFactionId: bellkeepersGuildId,
                mapCoordinateX: 0.78,
                mapCoordinateY: 0.31,
                mapLayerKey: "harbor",
                tags: ["核心秘境", "机械谜题"],
                emblem: .starClock,
                isSample: true,
                wikiProfile: LocationWikiProfile(
                    category: .ruin,
                    governanceAndOrder: "公会禁入维修区（现已因 [[老钟匠布伦南]] 失踪而陷入停摆）",
                    dangerNotes: "高危秘境：湿滑暗礁、涨潮淹没风险、失控发条陷阱与先遣武装潜水员。",
                    rumors: [
                        LocationRumorEntry(title: "塔底黑曜石门扉", content: "[[摆渡人瓦伦]] 亲眼见到黑袍人在午夜提着发光铅盒走上石堤。", isTrue: true, isRevealedToPlayers: true)
                    ],
                    residentNPCIds: [npcClockmakerId],
                    playerLoreNotes: "外海三座星钟中年代最古老的一座，塔身铜板刻满初代航海星图。"
                )
            )
        ]

        // 8. 三位原创 NPC（含性格/动机/纹章/双轨描述/有向羁绊图）
        let npcs = [
            NPC(
                id: npcClockmakerId,
                campaignId: campaignId,
                name: "老钟匠布伦南",
                titleOrRole: "司钟匠公会首席技师（已失踪）",
                speciesOrOrigin: "雾港老居民",
                factionId: bellkeepersGuildId,
                homeLocationId: brassClocktowerId,
                disposition: .friendly,
                vitalStatus: .missing,
                appearanceSummary: "左眼戴着三层折叠黄铜放大镜，手指关节因常年接触润滑油而呈深褐色。",
                voiceAndMannerisms: "语速缓慢且严格按节奏停顿，像秒针走字。",
                publicGoals: "在暴雪来临前修复 [[外礁第三星钟塔]] 的擒纵机构，保护学徒免受伤害。",
                secretAgenda: "发现当年初代议会签订的《潮汐密约》其实是以自身寿数献祭给海湾古星象，试图销毁契约原件。",
                combatArmorClass: 12,
                combatMaxHP: 18,
                quickStatNotes: "精于机械解除与星象算学，战斗力较弱，随身携带公会密钥。",
                tags: ["关键失踪者", "工匠", "线索核心"],
                emblem: .arcaneKey,
                isRevealedToPlayers: true,
                isSample: true,
                wikiProfile: NPCWikiProfile(
                    personalityTraits: "寡言固执却心地仁厚，宁可自己扛下全责也不愿牵连年轻学徒。",
                    motivations: "彻底改写《潮汐密约》，让雾港不再依赖活人献祭换取平静海潮。",
                    alignmentOrEthos: "守序善良 · 工匠誓言",
                    playerVisibleDescription: "[[司钟匠公会]] 最权威的首席技师，失踪前曾留下半张星钟校准草图，随身常佩 [[黄铜潮汐六分仪]] 的同源零件。",
                    gmPrivateNotes: "正是他托人向 [[阿芙拉·灰羽]] 发出匿名铅盒委托，企图先把真星象盘核心转移出塔外。",
                    heraldry: CharacterHeraldryConfig(
                        coreEmblem: .arcaneKey,
                        shieldStyle: .astrolabeRing,
                        pattern: .concentricRings,
                        primaryHex: "#56B497",
                        secondaryHex: "#141F36",
                        mottoRibbon: "守时护港",
                        constellationSeed: 108
                    ),
                    relationships: [
                        NPCRelationshipEdge(
                            targetEntityId: npcMerchantId,
                            targetKind: .npc,
                            targetDisplayName: "卡蜜拉·盐冠",
                            relationKind: .suspicion,
                            intensity: 4,
                            note: "怀疑商团故意拖延灯塔与星钟拨款，暗藏打捞沉船的图谋",
                            isSecretToPlayers: true
                        ),
                        NPCRelationshipEdge(
                            targetEntityId: npcFerrymanId,
                            targetKind: .npc,
                            targetDisplayName: "摆渡人瓦伦",
                            relationKind: .ally,
                            intensity: 3,
                            note: "曾多次夜间搭瓦伦的渡船往返外礁，互有救命旧情"
                        )
                    ],
                    linkedLocationIds: [harborSquareId]
                )
            ),
            NPC(
                id: npcMerchantId,
                campaignId: campaignId,
                name: "卡蜜拉·盐冠",
                titleOrRole: "盐冠海商联合副主席",
                speciesOrOrigin: "本土贵族",
                factionId: saltcrownConsortiumId,
                homeLocationId: harborSquareId,
                disposition: .wary,
                vitalStatus: .alive,
                appearanceSummary: "一袭墨绿色丝绒大衣领口别着珍珠六分仪胸针，神情永远克制体面。",
                voiceAndMannerisms: "说话带商港礼貌腔，喜欢在问话前先替对方斟满热茶。",
                publicGoals: "悬赏五百银索尔请冒险小队重启 [[外礁第三星钟塔]]，确保商船按时入港。",
                secretAgenda: "暗中雇佣打捞队在退潮期间偷取沉船货物，实际上并不希望星钟立刻恢复正常潮位。",
                combatArmorClass: 14,
                combatMaxHP: 28,
                quickStatNotes: "随行有两名重弩保镖，擅长外交施压与金钱收买。",
                tags: ["雇主", "双面势力"],
                emblem: .waxSeal,
                isRevealedToPlayers: true,
                isSample: true,
                wikiProfile: NPCWikiProfile(
                    personalityTraits: "优雅、冷酷、极擅风险对冲，从不把鸡蛋放在同一艘货船上。",
                    motivations: "在冬季封航前捞出百年前「黄金圣玛丽号」沉船金库，一举买断海港议会席位。",
                    alignmentOrEthos: "守序邪恶 · 商业至上",
                    playerVisibleDescription: "[[盐冠海商联合]] 最具手腕的实权人物，亦是《[[倒转七格的星钟之谜]]》任务的表面雇主。",
                    gmPrivateNotes: "第 1 幕在码头试图销毁账本的蒙面水手正是由她副官直接指派。",
                    heraldry: CharacterHeraldryConfig(
                        coreEmblem: .waxSeal,
                        shieldStyle: .diamondSeal,
                        pattern: .quartered,
                        primaryHex: "#DF7435",
                        secondaryHex: "#1C2B47",
                        mottoRibbon: "金路恒通",
                        constellationSeed: 221
                    ),
                    relationships: [
                        NPCRelationshipEdge(
                            targetEntityId: npcClockmakerId,
                            targetKind: .npc,
                            targetDisplayName: "老钟匠布伦南",
                            relationKind: .rival,
                            intensity: 4,
                            note: "视为阻挠沉船打捞计划的最大绊脚石",
                            isSecretToPlayers: true
                        )
                    ]
                )
            ),
            NPC(
                id: npcFerrymanId,
                campaignId: campaignId,
                name: "摆渡人瓦伦",
                titleOrRole: "夜间渡口守夜艄公",
                speciesOrOrigin: "外海流浪者",
                factionId: nil,
                homeLocationId: harborSquareId,
                disposition: .neutral,
                vitalStatus: .alive,
                appearanceSummary: "裹着厚重的涂蜡帆布雨衣，手提一盏泛着淡蓝幽光的铜网风灯。",
                voiceAndMannerisms: "嗓音沙哑低沉，每次只收一枚无缺口的铜币才开口说话。",
                publicGoals: "在浓雾封港时安全运送夜行客人往返内外码头。",
                secretAgenda: "曾亲眼目睹黑袍人在午夜登上 [[外礁第三星钟塔]] 的石堤，手中提着一只会发光的铅盒。",
                combatArmorClass: 13,
                combatMaxHP: 22,
                quickStatNotes: "熟悉暗礁水文，能辨认海水异常流向。",
                tags: ["目击证人", "水路向导"],
                emblem: .crescentMoon,
                isRevealedToPlayers: true,
                isSample: true,
                wikiProfile: NPCWikiProfile(
                    personalityTraits: "谨小慎微、守口如瓶，对钱币成色与潮汐风向有着本能敏锐。",
                    motivations: "攒够半艘新渔船的木料，并暗中报答当年 [[老钟匠布伦南]] 的搭救之恩。",
                    alignmentOrEthos: "绝对中立 · 摆渡守则",
                    playerVisibleDescription: "常驻 [[雾港鱼灯广场]] 东侧渡口，知晓所有外海暗礁与退潮时刻表。",
                    gmPrivateNotes: "若小队出示司钟匠旧徽记，他会主动免费提供暗礁通道地图。",
                    relationships: [
                        NPCRelationshipEdge(
                            targetEntityId: npcClockmakerId,
                            targetKind: .npc,
                            targetDisplayName: "老钟匠布伦南",
                            relationKind: .debt,
                            intensity: 4,
                            note: "十年前暴风夜被布伦南拉上塔基救过一命"
                        )
                    ]
                )
            )
        ]

        // 9. 两项原创任务（含多阶段、分支选项、线索板与关联实体）
        let questMainId = UUID()
        let questLeadBoxId = UUID()
        let quests = [
            Quest(
                id: questMainId,
                campaignId: campaignId,
                title: "倒转七格的星钟之谜",
                category: .mainChronicle,
                status: .active,
                priority: .urgent,
                giverNPCId: npcMerchantId,
                primaryLocationId: brassClocktowerId,
                summary: "查明 [[外礁第三星钟塔]] 为何在午夜倒转七格，并搜寻失踪首席钟匠 [[老钟匠布伦南]] 的下落。",
                objectives: [
                    QuestObjective(title: "在鱼灯广场向摆渡人瓦伦打听午夜石堤目击情报", isCompleted: true, note: "已确认黑袍人与铅盒线索"),
                    QuestObjective(title: "从司钟匠公会档案馆比对百年前的潮汐校准日志", isCompleted: false),
                    QuestObjective(title: "趁朔夜大退潮潜入第三星钟塔底层机械室", isCompleted: false)
                ],
                rewardSummary: "500 银索尔赏金 + 海港议会特别通行火漆印",
                failureConsequence: "大风雪前港口潮汐彻底失控，整座内港商船将搁浅封航。",
                gmTwistNotes: "一旦重启星钟正转，压制海底黑曜石阶梯的封印也会短暂开启。",
                sessionStartedNumber: 1,
                tags: ["主线", "倒计时"],
                isSample: true,
                wikiProfile: QuestWikiProfile(
                    clientOrSponsorName: "盐冠海商联合 / 海港议会",
                    clientFactionId: saltcrownConsortiumId,
                    stages: [
                        QuestStage(
                            stageOrder: 1,
                            title: "第一阶段：渡口问询与外港侦察",
                            detail: "从 [[雾港鱼灯广场]] 查访夜间目击者并测定异常潮汐共振波。",
                            completionCondition: "确认石堤露头时间与黑袍人目击证词",
                            isCompleted: true,
                            branches: [
                                QuestBranchOption(title: "以铜币向摆渡人瓦伦购买证词", conditionDescription: "支付诚意酬金或出示工会信物", consequenceNote: "获得石堤精确退潮窗口", isChosen: true),
                                QuestBranchOption(title: "直接夜探码头仓库搜查航标账本", conditionDescription: "潜行与撬锁成功", consequenceNote: "提前暴露在盐冠眼线视野中", isChosen: false)
                            ]
                        ),
                        QuestStage(
                            stageOrder: 2,
                            title: "第二阶段：突破石堤前哨与登塔",
                            detail: "在大退潮窗口穿过石堤，突破先遣潜水员封锁进入 [[外礁第三星钟塔]]。",
                            completionCondition: "解锁塔底维修暗门并找到布伦南留下的机械密函",
                            isCompleted: false,
                            branches: [
                                QuestBranchOption(title: "使用 [[铅封无字信函]] 的齿轮密码开锁", conditionDescription: "需先用盐水显影信纸背面", consequenceNote: "无声潜入，避免触发塔内警报"),
                                QuestBranchOption(title: "强行破除铜门并正面对决潜水长", conditionDescription: "战斗或力量破门成功", consequenceNote: "塔内敌人进入戒备状态")
                            ]
                        )
                    ],
                    clues: [
                        QuestClueEntry(
                            title: "逆行潮汐碑刻痕",
                            summary: "青铜潮汐碑基座存在违背历年周期的七格逆向凿痕。",
                            status: .decoded,
                            sourceEntityId: harborSquareId,
                            sourceEntityKind: .location,
                            sourceEntityName: "雾港鱼灯广场",
                            discoveredInSessionNumber: 1,
                            gmInterpretation: "证明倒转并非自然磨损，而是有人按固定历法刻人为调试。"
                        ),
                        QuestClueEntry(
                            title: "午夜黑袍人与发光铅盒",
                            summary: "[[摆渡人瓦伦]] 目睹黑袍人在午夜提着微光铅盒走上外礁石堤。",
                            status: .discovered,
                            sourceEntityId: npcFerrymanId,
                            sourceEntityKind: .npc,
                            sourceEntityName: "摆渡人瓦伦",
                            discoveredInSessionNumber: 2,
                            gmInterpretation: "铅盒内即为被调包替换出去的星象核心组件。"
                        ),
                        QuestClueEntry(
                            title: "防潮火漆密印来源",
                            summary: "蒙面水手所携铜扣与 [[盐冠海商联合]] 专用封蜡完全一致。",
                            status: .rumored,
                            sourceEntityId: saltcrownConsortiumId,
                            sourceEntityKind: .faction,
                            sourceEntityName: "盐冠海商联合",
                            discoveredInSessionNumber: 1,
                            gmInterpretation: "提示雇主卡蜜拉隐瞒了真实打捞动机。"
                        )
                    ],
                    relatedNPCIds: [npcClockmakerId, npcMerchantId, npcFerrymanId],
                    relatedLocationIds: [harborSquareId, brassClocktowerId],
                    chainedQuestIds: [questLeadBoxId],
                    linkedEncounterIds: [encounterId],
                    transitionHistory: [
                        QuestStatusTransitionLog(fromStatus: .rumored, toStatus: .active, reason: "小队于第 1 幕正式接取悬赏契约", sessionNumber: 1)
                    ]
                )
            ),
            Quest(
                id: questLeadBoxId,
                campaignId: campaignId,
                title: "无字铅盒的真正雇主",
                category: .personalArc,
                status: .active,
                priority: .high,
                giverNPCId: nil,
                primaryLocationId: harborSquareId,
                summary: "追查阿芙拉三天前接下的匿名运送委托，弄清那只微温铅盒究竟落入了谁的手中，并解开 [[铅封无字信函]] 的秘密。",
                objectives: [
                    QuestObjective(title: "核对码头暗巷中转站的账本墨迹", isCompleted: false)
                ],
                rewardSummary: "揭开黑市幕后买家身份",
                failureConsequence: "铅盒内核心零件被强行激活，引发钟塔能量过载。",
                gmTwistNotes: "雇主其实正是布伦南自己，他企图把假零件调包送出塔外。",
                sessionStartedNumber: 2,
                tags: ["个人弧线", "暗线"],
                isSample: true,
                wikiProfile: QuestWikiProfile(
                    clientOrSponsorName: "阿芙拉·灰羽（私人追查）",
                    clientFactionId: bellkeepersGuildId,
                    stages: [
                        QuestStage(
                            stageOrder: 1,
                            title: "追查匿名中介墨迹",
                            detail: "对比 [[司钟匠公会]] 旧封蜡与下城区地下中间人的账簿笔迹。",
                            completionCondition: "锁定委托铅盒的真正买家或发件人"
                        )
                    ],
                    clues: [
                        QuestClueEntry(
                            title: "司钟匠公会旧式封蜡印",
                            summary: "[[铅封无字信函]] 封条虽无落款，但蜡质与公会二十年前档案封条一致。",
                            status: .discovered,
                            sourceEntityId: bellkeepersGuildId,
                            sourceEntityKind: .faction,
                            sourceEntityName: "司钟匠公会",
                            discoveredInSessionNumber: 2,
                            gmInterpretation: "指向布伦南本人的私下安排。"
                        )
                    ],
                    relatedNPCIds: [npcClockmakerId],
                    relatedLocationIds: [harborSquareId]
                )
            )
        ]

        // 10. 两件原创物品（含估值、流转台账与关联任务）
        let itemSextantId = UUID()
        let itemLetterId = UUID()
        let items = [
            Item(
                id: itemSextantId,
                campaignId: campaignId,
                ownerCharacterId: char1Id,
                name: "黄铜潮汐六分仪",
                category: .arcaneRelic,
                rarity: .rare,
                quantity: 1,
                weightUnit: 1.5,
                valueDescription: "约 280 银索尔",
                requiresAttunement: true,
                isAttuned: true,
                chargesCurrent: 2,
                chargesMax: 3,
                mechanicsSummary: "消耗 1 充能可感知方圆三百尺内机械齿轮共振与水下暗流方向，对探查 [[外礁第三星钟塔]] 尤为有效。",
                loreDescription: "表背刻有「致星钟守夜人」的微雕铭文，指针在接近黑曜石台阶时会剧烈震颤。",
                gmHiddenProperties: "当三充能同时耗尽时，会释放一段十秒的百年前钟声幻听。",
                isIdentified: true,
                tags: ["星象仪具", "探知"],
                isSample: true,
                wikiProfile: ItemWikiProfile(
                    estimatedValueGold: 280,
                    currencyUnit: "银索尔",
                    holderKind: .playerCharacter,
                    holderLabel: "沈砚舟",
                    ownerFactionId: nil,
                    linkedQuestIds: [questMainId],
                    sourceEquipmentCatalogId: "eq.tool.pocket_astrolabe",
                    custodyHistory: [
                        ItemCustodyRecord(fromHolderName: "司钟匠公会旧库", toHolderName: "老钟匠布伦南", toHolderKind: .npc, toEntityId: npcClockmakerId, inGameDateLabel: "星钟历 412 年", reason: "作为首席技师晋升信物授予"),
                        ItemCustodyRecord(fromHolderName: "海港档案馆旧箱", toHolderName: "沈砚舟", toHolderKind: .playerCharacter, toEntityId: char1Id, sessionNumber: 1, inGameDateLabel: "星钟历 418 年 · 霜降月 11 日", reason: "沈砚舟自祖父遗物与旧档交接箱中继承同调")
                    ]
                )
            ),
            Item(
                id: itemLetterId,
                campaignId: campaignId,
                ownerCharacterId: char3Id,
                name: "铅封无字信函",
                category: .clueDocument,
                rarity: .common,
                quantity: 1,
                weightUnit: 0.1,
                valueDescription: "无市价，极重要线索",
                requiresAttunement: false,
                mechanicsSummary: "用盐水轻拭信纸背面，可显现出 [[外礁第三星钟塔]] 内部维修暗门的齿轮密码。",
                loreDescription: "阿芙拉随铅盒一并截留下的附带封条，封蜡印纹与 [[司钟匠公会]] 旧印一致。",
                gmHiddenProperties: "密码顺序对应倒转七格后的黄道十二宫序号。",
                isIdentified: false,
                tags: ["关键物证"],
                isSample: true,
                wikiProfile: ItemWikiProfile(
                    estimatedValueGold: 0,
                    currencyUnit: "银索尔",
                    holderKind: .playerCharacter,
                    holderLabel: "阿芙拉·灰羽",
                    linkedQuestIds: [questLeadBoxId, questMainId],
                    custodyHistory: [
                        ItemCustodyRecord(fromHolderName: "匿名黑市委托人", toHolderName: "阿芙拉·灰羽", toHolderKind: .playerCharacter, toEntityId: char3Id, sessionNumber: 1, inGameDateLabel: "星钟历 418 年 · 霜降月 8 日", reason: "送货后雇主蒸发，阿芙拉私下保留附带封条信函")
                    ]
                )
            )
        ]

        // 11. 两篇原创团务日志
        let sessions = [
            SessionLog(
                id: UUID(),
                campaignId: campaignId,
                sessionNumber: 1,
                title: "雾起鱼灯广场",
                playedAt: referenceDate.addingTimeInterval(-8 * day),
                durationMinutes: 195,
                phase: .sealed,
                inGameDateRange: "霜降月 11 日黄昏 — 午夜",
                summary: "小队三人因各自线索汇聚雾港鱼灯广场，接下盐冠海商联合的正式委托，并在浓雾码头挫败了一名企图销毁渡口航标账本的蒙面水手。",
                chronicleNotes: "沈砚舟在潮汐碑基座识别出罕见的逆行刻痕；洛迦凭借灯塔服役履历认出潮位已偏离正常均值七尺；阿芙拉从屋脊截获一枚带着齿轮徽记的铜扣。",
                gmSecretNotes: "蒙面水手受卡蜜拉手下副官指使，而非布伦南一方；下回若审问失败可转为在黑市追踪同一批防潮火漆。",
                cliffhanger: "当零点钟声敲响时，外港迷雾中传来的却是一声沉闷的逆向齿轮咬合声，所有灯塔火焰同时变绿三秒。",
                mvpCharacterId: char2Id,
                participatingCharacterIds: [char1Id, char2Id, char3Id],
                featuredLocationIds: [harborSquareId],
                experienceAwarded: 450,
                resourceDeltaNote: "全队获得预支路费 100 银索尔，消耗 1 发信号焰火弹。",
                tags: ["序章", "码头冲突"],
                runtimeProfile: SessionRuntimeProfile(
                    runtimeStatus: .archived,
                    startedAt: referenceDate.addingTimeInterval(-8 * day),
                    endedAt: referenceDate.addingTimeInterval(-8 * day + 195 * 60),
                    timingSegments: [
                        SessionTimingSegment(
                            startedAt: referenceDate.addingTimeInterval(-8 * day),
                            endedAt: referenceDate.addingTimeInterval(-8 * day + 195 * 60)
                        )
                    ],
                    scenes: [
                        SessionSceneEntry(
                            orderIndex: 0,
                            title: "鱼灯广场潮汐碑会合",
                            locationId: harborSquareId,
                            locationName: "雾港鱼灯广场",
                            atmosphereNote: "海雾漫过青石板，鱼灯微光照亮潮汐碑基座的逆行刻痕。",
                            moodTag: .exploration,
                            timingSegments: [
                                SessionTimingSegment(
                                    startedAt: referenceDate.addingTimeInterval(-8 * day),
                                    endedAt: referenceDate.addingTimeInterval(-8 * day + 110 * 60)
                                )
                            ],
                            status: .completed,
                            mapEmbedHook: SessionSceneMapHook(linkedLocationId: harborSquareId, mapLayerKey: "harbor_surface")
                        ),
                        SessionSceneEntry(
                            orderIndex: 1,
                            title: "浓雾码头航标阻截战",
                            locationId: harborSquareId,
                            locationName: "雾港鱼灯广场",
                            atmosphereNote: "蒙面水手企图在零点钟声前焚毁渡口航标账本。",
                            moodTag: .combat,
                            timingSegments: [
                                SessionTimingSegment(
                                    startedAt: referenceDate.addingTimeInterval(-8 * day + 110 * 60),
                                    endedAt: referenceDate.addingTimeInterval(-8 * day + 195 * 60)
                                )
                            ],
                            status: .completed,
                            mapEmbedHook: SessionSceneMapHook(linkedLocationId: harborSquareId, mapLayerKey: "harbor_dock")
                        )
                    ],
                    wrapUpArchive: SessionWrapUpArchive(
                        isGMSecretArchiveSealed: true,
                        gmSecretSealedAt: referenceDate.addingTimeInterval(-7 * day)
                    )
                ),
                createdAt: referenceDate.addingTimeInterval(-8 * day),
                updatedAt: referenceDate.addingTimeInterval(-7 * day)
            ),
            SessionLog(
                id: UUID(),
                campaignId: campaignId,
                sessionNumber: 2,
                title: "渡口幽灯与潮汐密约",
                playedAt: referenceDate.addingTimeInterval(-1 * day),
                durationMinutes: 210,
                phase: .recapped,
                inGameDateRange: "霜降月 14 日深夜",
                summary: "向摆渡人瓦伦打听出午夜黑袍人的目击情报，确认通往外礁第三星钟塔的石堤将在明夜大退潮时完全露头。",
                chronicleNotes: "团队利用黄铜六分仪首次测得外礁水下存在人造金属共振；沈砚舟与洛迦在公会废旧工坊内找到布伦南留下的半页草图。",
                gmSecretNotes: "卡蜜拉的打捞船已提前在外礁背面抛锚，小队进入钟塔第二层时会正面撞上先遣武装潜水员。",
                cliffhanger: "石堤尽头的水雾渐渐散开，露出半截被海藻缠绕、正缓缓打开的黑曜石门扉。",
                mvpCharacterId: char1Id,
                participatingCharacterIds: [char1Id, char2Id, char3Id],
                featuredLocationIds: [harborSquareId, brassClocktowerId],
                experienceAwarded: 550,
                resourceDeltaNote: "沈砚舟消耗 1 枚星矩法印，六分仪剩余 2 次充能。",
                tags: ["调查推进", "伏笔回收"],
                runtimeProfile: SessionRuntimeProfile(
                    runtimeStatus: .preparing,
                    scheduledStartAt: referenceDate.addingTimeInterval(3 * day),
                    scenes: [
                        SessionSceneEntry(
                            orderIndex: 0,
                            title: "摆渡人码头夜询",
                            locationId: harborSquareId,
                            locationName: "雾港鱼灯广场",
                            atmosphereNote: "渡口幽灯在潮风里晃动，瓦伦压低帽檐讲述午夜黑袍人的去向。",
                            moodTag: .intrigue,
                            gmCueNote: "可用水文或威吓试探瓦伦是否隐瞒盐冠打捞船的停泊点。",
                            status: .queued,
                            mapEmbedHook: SessionSceneMapHook(linkedLocationId: harborSquareId, mapLayerKey: "harbor_pier")
                        ),
                        SessionSceneEntry(
                            orderIndex: 1,
                            title: "外礁退潮石堤潜行",
                            locationId: brassClocktowerId,
                            locationName: "外礁第三星钟塔",
                            atmosphereNote: "湿滑礁石在退潮中露头，塔底黑曜石门扉缓缓打开。",
                            moodTag: .exploration,
                            gmCueNote: "切换至「石堤前哨：潮汐打捞手伏击」先攻遭遇。",
                            status: .queued,
                            mapEmbedHook: SessionSceneMapHook(linkedLocationId: brassClocktowerId, mapLayerKey: "outer_reef_tower")
                        )
                    ],
                    agendaItems: [
                        SessionAgendaItem(title: "承接鱼灯广场绿焰钟声悬念", categoryLabel: "待回收悬念", priorityScore: 3, isCompleted: true),
                        SessionAgendaItem(title: "向摆渡人瓦伦核实外礁石堤退潮窗口", categoryLabel: "进行中任务", priorityScore: 2, isCompleted: true),
                        SessionAgendaItem(title: "推进「石堤前哨：潮汐打捞手伏击」遭遇", categoryLabel: "待开战遭遇", priorityScore: 3, isCompleted: false)
                    ],
                    attendanceRecords: [
                        SessionAttendanceRecord(entityId: char1Id, kind: .playerCharacter, displayName: "沈砚舟", playerName: "林默", status: .present),
                        SessionAttendanceRecord(entityId: char2Id, kind: .playerCharacter, displayName: "洛迦·铁锚", playerName: "陈骁", status: .present),
                        SessionAttendanceRecord(entityId: char3Id, kind: .playerCharacter, displayName: "阿芙拉·灰羽", playerName: "苏芮", status: .present),
                        SessionAttendanceRecord(entityId: npcFerrymanId, kind: .npc, displayName: "摆渡人瓦伦", status: .cameo)
                    ],
                    linkedEncounterIds: [encounterId]
                ),
                createdAt: referenceDate.addingTimeInterval(-1 * day),
                updatedAt: referenceDate.addingTimeInterval(-1 * day)
            )
        ]

        // 12. 两条示例骰子记录
        let diceRolls = [
            DiceRoll(
                id: UUID(),
                campaignId: campaignId,
                sessionId: sessions[1].id,
                characterId: char1Id,
                rollerName: "沈砚舟",
                label: "奥秘与星象检定",
                expression: "1d20+6",
                mode: .normal,
                outcomes: [DieOutcome(dieKind: .d20, faceValue: 18)],
                modifier: 6,
                totalResult: 24,
                isCriticalSuccess: false,
                isCriticalFailure: false,
                rolledAt: referenceDate.addingTimeInterval(-1 * day)
            ),
            DiceRoll(
                id: UUID(),
                campaignId: campaignId,
                sessionId: sessions[1].id,
                characterId: char3Id,
                rollerName: "阿芙拉·灰羽",
                label: "屋脊潜行先攻",
                expression: "1d20+4",
                mode: .advantage,
                outcomes: [
                    DieOutcome(dieKind: .d20, faceValue: 7, isDropped: true),
                    DieOutcome(dieKind: .d20, faceValue: 20, isDropped: false)
                ],
                modifier: 4,
                totalResult: 24,
                isCriticalSuccess: true,
                isCriticalFailure: false,
                rolledAt: referenceDate.addingTimeInterval(-1 * day)
            )
        ]

        // 13. 一场预设战斗遭遇（供后续先攻模块直接激活）
        let encounter = CombatEncounter(
            id: encounterId,
            campaignId: campaignId,
            sessionId: sessions[1].id,
            title: "石堤前哨：潮汐打捞手伏击",
            locationId: brassClocktowerId,
            status: .preparing,
            currentRound: 1,
            activeTurnIndex: 0,
            environmentNotes: "湿滑礁石地形（敏捷豁免失败滑倒）；每两轮海浪拍击石堤边缘。",
            combatants: [
                CombatantEntry(
                    encounterId: encounterId,
                    linkedCharacterId: char3Id,
                    displayName: "阿芙拉·灰羽",
                    side: .party,
                    initiativeScore: 19,
                    tieBreakerBonus: 4,
                    currentHP: 24,
                    maxHP: 24,
                    armorClass: 15
                ),
                CombatantEntry(
                    encounterId: encounterId,
                    linkedCharacterId: char1Id,
                    displayName: "沈砚舟",
                    side: .party,
                    initiativeScore: 14,
                    tieBreakerBonus: 2,
                    currentHP: 19,
                    maxHP: 22,
                    temporaryHP: 2,
                    armorClass: 13
                ),
                CombatantEntry(
                    encounterId: encounterId,
                    linkedCharacterId: char2Id,
                    displayName: "洛迦·铁锚",
                    side: .party,
                    initiativeScore: 11,
                    tieBreakerBonus: 0,
                    currentHP: 26,
                    maxHP: 34,
                    armorClass: 17
                ),
                CombatantEntry(
                    encounterId: encounterId,
                    displayName: "盐冠武装潜水长",
                    side: .enemy,
                    initiativeScore: 15,
                    tieBreakerBonus: 2,
                    currentHP: 32,
                    maxHP: 32,
                    armorClass: 15,
                    notes: "手持重鱼叉与防潮铜网"
                ),
                CombatantEntry(
                    encounterId: encounterId,
                    displayName: "外礁巡逻弩手 ×2",
                    side: .enemy,
                    initiativeScore: 12,
                    tieBreakerBonus: 1,
                    currentHP: 18,
                    maxHP: 18,
                    armorClass: 13
                )
            ]
        )

        // 14. Step 4 六条初始编年史大事记
        let chronicleEvents = OriginalSampleLoreExpansionCatalog.makeInitialChronicleEvents(
            campaignId: campaignId,
            harborSquareId: harborSquareId,
            clocktowerId: brassClocktowerId,
            clockmakerId: npcClockmakerId,
            merchantId: npcMerchantId,
            ferrymanId: npcFerrymanId,
            guildId: bellkeepersGuildId,
            consortiumId: saltcrownConsortiumId,
            session1Id: sessions[0].id,
            session2Id: sessions[1].id,
            referenceDate: referenceDate
        )

        return SampleAtlasBundle(
            campaign: campaign,
            characters: [shenYanzhou, luojia, afra],
            npcs: npcs,
            locations: locations,
            quests: quests,
            items: items,
            factions: factions,
            sessions: sessions,
            diceRolls: diceRolls,
            encounter: encounter,
            chronicleEvents: chronicleEvents
        )
    }
}
