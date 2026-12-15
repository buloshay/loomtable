//
//  OriginalSampleLoreExpansionCatalog.swift
//  LoomTable
//
//  【职责说明】：为原创示例战役《雾港星钟 · 潮汐密约》提供 100% 原创的设定集 Wiki 深度扩展资料与一键扩容世界观包（8 NPC / 6 地点 / 4 任务 / 6 物品 / 4 派系 / 8 大事记）。
//  【设计模式】：静态工厂与扩展目录 (Expansion Pack Factory)。
//  【设计原则】：遵循单一职责原则 (SRP) 与版权原创红线（无歌词、无外部作品名称），同时保持既有基线示例计数不变。
//

import Foundation

/// 【职责说明】：承载一键装载「雾港深层设定集扩容包」的完整数据包。
/// 【设计模式】：不可变数据包 DTO。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct LoreExpansionPackBundle: Sendable {
    public let npcs: [NPC]
    public let locations: [Location]
    public let quests: [Quest]
    public let items: [Item]
    public let factions: [Faction]
    public let chronicleEvents: [ChronicleEvent]
}

/// 【职责说明】：生成与《雾港星钟 · 潮汐密约》世界观严丝合缝的深度档案及扩容包。
/// 【设计模式】：工厂模式 (Factory)。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum OriginalSampleLoreExpansionCatalog {

    /// 【业务意图】：为基线示例战役生成 6 条初始编年史大事记（涵盖百年前契约起源、3 座星钟建立、近年异常与近两幕团务）。
    public static func makeInitialChronicleEvents(
        campaignId: UUID,
        harborSquareId: UUID,
        clocktowerId: UUID,
        clockmakerId: UUID,
        merchantId: UUID,
        ferrymanId: UUID,
        guildId: UUID,
        consortiumId: UUID,
        session1Id: UUID,
        session2Id: UUID,
        referenceDate: Date
    ) -> [ChronicleEvent] {
        let day: TimeInterval = 86_400
        return [
            ChronicleEvent(
                campaignId: campaignId,
                title: "初铸三钟 · 《潮汐密约》签署",
                summary: "初代海港议会与 [[司钟匠公会]] 在白雾海湾联合铸成三座黄铜星钟，以恒定潮汐护佑商路；契约原件被封印在 [[外礁第三星钟塔]] 地底。",
                category: .worldHistory,
                source: .manual,
                inGameDate: InGameCalendarDate(year: 318, monthIndex: 0, day: 1),
                inGameDateLabel: "星钟历 318 年 · 初霜月 1 日",
                linkedEntityIds: [guildId, clocktowerId],
                gmSecretNote: "初代签名者并非只用黄金换取平静海域，而是约定百年期满需以三位守钟人寿数续签。",
                isPinnedMilestone: true,
                isRevealedToPlayers: true,
                tags: ["世界起源", "百年契约"],
                isSample: true,
                createdAt: referenceDate.addingTimeInterval(-30 * day)
            ),
            ChronicleEvent(
                campaignId: campaignId,
                title: "第三星钟首次午夜逆转七格",
                summary: "立冬后的第一个寒夜，[[外礁第三星钟塔]] 在无风状态下骤然倒转七格，内港潮位异常跌落四尺。",
                category: .calendarOmen,
                source: .manual,
                inGameDate: InGameCalendarDate(year: 418, monthIndex: 8, day: 22),
                inGameDateLabel: "星钟历 418 年 · 落霞月 22 日",
                linkedEntityIds: [clocktowerId],
                gmSecretNote: "此日恰好是百年密约到期前三个朔望周期的起始日。",
                isPinnedMilestone: true,
                isRevealedToPlayers: true,
                tags: ["星象异变", "退潮"],
                isSample: true,
                createdAt: referenceDate.addingTimeInterval(-20 * day)
            ),
            ChronicleEvent(
                campaignId: campaignId,
                title: "首席钟匠布伦南深夜失踪",
                summary: "[[老钟匠布伦南]] 留下一张未写完的擒纵轮草图后离开工坊，从此音讯全无；[[司钟匠公会]] 内部秘而不宣。",
                category: .characterArc,
                source: .manual,
                inGameDate: InGameCalendarDate(year: 418, monthIndex: 9, day: 6),
                inGameDateLabel: "星钟历 418 年 · 霜降月 6 日",
                linkedEntityIds: [clockmakerId, guildId],
                gmSecretNote: "布伦南带着调包后的假星盘核心前往礁洞，试图在暴雪前独自毁掉契约石碑。",
                isPinnedMilestone: false,
                isRevealedToPlayers: true,
                tags: ["失踪案", "核心人物"],
                isSample: true,
                createdAt: referenceDate.addingTimeInterval(-14 * day)
            ),
            ChronicleEvent(
                campaignId: campaignId,
                title: "盐冠海商联合公开悬赏",
                summary: "[[卡蜜拉·盐冠]] 代表 [[盐冠海商联合]] 于 [[雾港鱼灯广场]] 颁布五百银索尔赏金令，招募精通星象与潜行的调查小队。",
                category: .factionShift,
                source: .manual,
                inGameDate: InGameCalendarDate(year: 418, monthIndex: 9, day: 10),
                inGameDateLabel: "星钟历 418 年 · 霜降月 10 日",
                linkedEntityIds: [merchantId, consortiumId, harborSquareId],
                gmSecretNote: "盐冠商团已私下准备好两艘武装打捞驳船。",
                isPinnedMilestone: false,
                isRevealedToPlayers: true,
                tags: ["悬赏", "商团"],
                isSample: true,
                createdAt: referenceDate.addingTimeInterval(-10 * day)
            ),
            ChronicleEvent(
                campaignId: campaignId,
                title: "第 01 幕 · 雾起鱼灯广场",
                summary: "小队汇聚 [[雾港鱼灯广场]]，挫败企图烧毁渡口航标账本的蒙面水手；零点钟声敲响时外港海面所有灯塔火焰变绿三秒。",
                category: .sessionRecap,
                source: .autoSession,
                inGameDate: InGameCalendarDate(year: 418, monthIndex: 9, day: 11),
                inGameDateLabel: "星钟历 418 年 · 霜降月 11 日",
                sessionNumber: 1,
                linkedSessionId: session1Id,
                linkedEntityIds: [harborSquareId, consortiumId],
                gmSecretNote: "水手袖口沾有 [[盐冠海商联合]] 专用防潮火漆。",
                isPinnedMilestone: true,
                isRevealedToPlayers: true,
                tags: ["第一幕", "团务实录"],
                isSample: true,
                createdAt: referenceDate.addingTimeInterval(-8 * day)
            ),
            ChronicleEvent(
                campaignId: campaignId,
                title: "第 02 幕 · 渡口幽灯与黑曜石门扉",
                summary: "自 [[摆渡人瓦伦]] 处购得黑袍人目击情报，确认 [[外礁第三星钟塔]] 石堤将在 [[霜降朔潮夜]] 露头，水下现出黑曜石门扉。",
                category: .discovery,
                source: .autoSession,
                inGameDate: InGameCalendarDate(year: 418, monthIndex: 9, day: 14),
                inGameDateLabel: "星钟历 418 年 · 霜降月 14 日",
                sessionNumber: 2,
                linkedSessionId: session2Id,
                linkedEntityIds: [ferrymanId, clocktowerId, harborSquareId],
                gmSecretNote: "武装潜水长已先一步潜入石堤背面礁窟埋伏。",
                isPinnedMilestone: true,
                isRevealedToPlayers: true,
                tags: ["第二幕", "重要发现"],
                isSample: true,
                createdAt: referenceDate.addingTimeInterval(-1 * day)
            )
        ]
    }

    /// 【业务意图】：构建《雾港星钟 · 潮汐密约》设定集一键扩容包（新增 8 位 NPC、6 处地点、4 项任务、6 件物品、4 个派系与 8 条深层编年事件），全部 100% 原创并相互 `[[链接]]`。
    public static func makeLoreExpansionPack(
        campaignId: UUID,
        existingLocations: [Location],
        existingFactions: [Faction],
        existingNPCs: [NPC]
    ) -> LoreExpansionPackBundle {
        let harborSquare = existingLocations.first { $0.name.contains("鱼灯") }
        let clocktower = existingLocations.first { $0.name.contains("第三星钟") }
        let bellGuild = existingFactions.first { $0.name.contains("司钟") }
        let saltConsortium = existingFactions.first { $0.name.contains("盐冠") }
        let brennan = existingNPCs.first { $0.name.contains("布伦南") }
        let camilla = existingNPCs.first { $0.name.contains("卡蜜拉") }

        // 4 个新派系
        let starlightCollegeId = UUID()
        let lanternKeepersId = UUID()
        let abyssalChoirId = UUID()
        let dockhandUnionId = UUID()

        // 6 处新地点
        let observatoryId = UUID()
        let archiveVaultId = UUID()
        let lanternPromenadeId = UUID()
        let sunkenCathedralId = UUID()
        let smugglersCisternId = UUID()
        let coralLighthouseId = UUID()

        // 8 位新 NPC
        let npcArchivistId = UUID()
        let npcLighthouseMasterId = UUID()
        let npcDocksBossId = UUID()
        let npcDiverCaptainId = UUID()
        let npcCultOracleId = UUID()
        let npcApprenticeId = UUID()
        let npcBlackMarketFenceId = UUID()
        let npcHarborMagistrateId = UUID()

        // 6 件新物品
        let itemTuningForkId = UUID()
        let itemObsidianKeyId = UUID()
        let itemSaltedLedgerId = UUID()
        let itemFogLanternId = UUID()
        let itemBellCoreShardId = UUID()
        let itemPearlSealRingId = UUID()

        // 4 项新任务
        let questArchiveCipherId = UUID()
        let questLighthouseSignalId = UUID()
        let questSmugglerDrainId = UUID()
        let questSunkenChoirId = UUID()

        let locations: [Location] = [
            Location(
                id: observatoryId,
                campaignId: campaignId,
                parentLocationId: harborSquare?.id,
                name: "高崖星象观象台",
                scale: .landmark,
                regionSubtitle: "雾港北崖 · 铜穹顶建筑群",
                summary: "建于百年礁岩制高点的黄铜穹顶观象台，保存着 [[雾港星钟历]] 历代潮汐与星轨手稿。",
                sensoryAtmosphere: "夜风穿过黄铜窥管发出笛鸣，案头弥漫旧羊皮与松节油的味道。",
                gmSecrets: "穹顶底座隐含一条手动校准杆，可把星钟共振波暂时偏转至海湾外。",
                hazardRating: 2,
                isExplored: true,
                controllingFactionId: starlightCollegeId,
                mapCoordinateX: 0.44,
                mapCoordinateY: 0.22,
                mapLayerKey: "harbor",
                tags: ["学社", "星象", "档案"],
                emblem: .astrolabe,
                wikiProfile: LocationWikiProfile(
                    category: .sanctum,
                    governanceAndOrder: "星象学社学术自治 · 夜间凭铜牌入内",
                    dangerNotes: "低危；但地下室封存着受星陨辐射的残缺星盘。",
                    rumors: [
                        LocationRumorEntry(title: "观象台天窗夜半反光", content: "每逢退潮夜，有人看到穹顶面向 [[外礁第三星钟塔]] 闪烁暗语光点。", isTrue: true, isRevealedToPlayers: true)
                    ],
                    residentNPCIds: [npcArchivistId],
                    linkedQuestIds: [questArchiveCipherId],
                    playerLoreNotes: "馆长 [[埃德温·星抄]] 欢迎研究正统星历的旅人，但严禁任何人翻阅地下三层禁柜。"
                )
            ),
            Location(
                id: archiveVaultId,
                campaignId: campaignId,
                parentLocationId: observatoryId,
                name: "潮汐密档地库",
                scale: .dungeonOrInterior,
                regionSubtitle: "观象台地下三十尺 · 防水铅室",
                summary: "由三重防潮铜门隔绝的深层文献库，存放着初代《潮汐密约》抄本与各岛沉船清单。",
                sensoryAtmosphere: "干燥得近乎冰冷，墙面嵌着吸湿海盐晶砖，脚步声会产生长达两秒的回响。",
                gmSecrets: "第三号铁柜底层暗格藏有 [[盐冠海商联合]] 初代船主私印与黑金交易收据。",
                hazardRating: 4,
                isExplored: false,
                controllingFactionId: starlightCollegeId,
                mapCoordinateX: 0.46,
                mapCoordinateY: 0.25,
                mapLayerKey: "underdark",
                tags: ["密室", "谜题", "古文献"],
                emblem: .ancientScroll,
                wikiProfile: LocationWikiProfile(
                    category: .dungeon,
                    governanceAndOrder: "学社首席与议会双钥匙共管",
                    dangerNotes: "设有声波警铃与窒息防盗砂闸。",
                    linkedQuestIds: [questArchiveCipherId],
                    linkedItemIds: [itemSaltedLedgerId],
                    playerLoreNotes: "传说只有持 [[星钟共鸣音叉]] 才能无声开启第二道内门。"
                )
            ),
            Location(
                id: lanternPromenadeId,
                campaignId: campaignId,
                parentLocationId: harborSquare?.id,
                name: "防波堤鲸油长廊",
                scale: .district,
                regionSubtitle: "内港东翼 · 栈桥与仓库带",
                summary: "绵延半海里的木石混合防波堤，二十四盏铁笼鲸油灯日夜不熄，是水手与码头工人的集散地。",
                sensoryAtmosphere: "海浪不断拍击堤脚木桩，烤咸鱼摊的浓烟混着湿麻绳的腥味。",
                gmSecrets: "第 17 号灯柱基座中空，是黑市走私团伙的干货交接箱。",
                hazardRating: 3,
                isExplored: true,
                controllingFactionId: dockhandUnionId,
                mapCoordinateX: 0.25,
                mapCoordinateY: 0.65,
                mapLayerKey: "harbor",
                tags: ["码头", "黑市", "工人同盟"],
                emblem: .anchorShield,
                wikiProfile: LocationWikiProfile(
                    category: .settlement,
                    governanceAndOrder: "码头互助盟夜间巡查 · 官府警卫少至",
                    dangerNotes: "夜间常有劫货冲突或海雾迷失风险。",
                    residentNPCIds: [npcDocksBossId, npcBlackMarketFenceId],
                    linkedQuestIds: [questSmugglerDrainId],
                    playerLoreNotes: "只要在长廊酒馆点一杯「双倍苦盐麦酒」，[[老舵手加雷斯]] 便会透露最近谁雇佣了潜水员。"
                )
            ),
            Location(
                id: coralLighthouseId,
                campaignId: campaignId,
                name: "礁冠三号灯塔",
                scale: .landmark,
                regionSubtitle: "海峡南端孤礁 · 守望外海",
                summary: "由白珊瑚石砌成的古老灯塔，[[洛迦·铁锚]] 曾在此独守七年；如今灯焰在浓雾夜会莫名偏色。",
                sensoryAtmosphere: "塔顶玻璃透镜发出持续的低频嗡鸣，海鸥绕塔盘旋却不敢落脚。",
                gmSecrets: "灯塔地基压着一根通往 [[海底沉钟圣堂]] 的古老青铜共鸣柱。",
                hazardRating: 5,
                isExplored: false,
                controllingFactionId: lanternKeepersId,
                mapCoordinateX: 0.68,
                mapCoordinateY: 0.74,
                mapLayerKey: "harbor",
                tags: ["灯塔", "海雾", "守望"],
                emblem: .lighthouse,
                wikiProfile: LocationWikiProfile(
                    category: .pointOfInterest,
                    governanceAndOrder: "灯塔守望团轮值 · 每半月补给一次",
                    dangerNotes: "暗礁急流环绕，大退潮外行船极易触礁。",
                    residentNPCIds: [npcLighthouseMasterId],
                    linkedQuestIds: [questLighthouseSignalId],
                    linkedItemIds: [itemFogLanternId]
                )
            ),
            Location(
                id: smugglersCisternId,
                campaignId: campaignId,
                parentLocationId: harborSquare?.id,
                name: "旧港排水蓄水暗渠",
                scale: .dungeonOrInterior,
                regionSubtitle: "雾港地下 · 潮汐水位随海涨落",
                summary: "百年前修建的拱顶砖石暗渠网，退潮时可通行至内港大多数仓库与 [[雾港鱼灯广场]] 地下。",
                sensoryAtmosphere: "头顶石缝滴水回声清脆，墙砖上涂满磷光苔藓与走私者刻下的方向箭号。",
                gmSecrets: "深处有一段与 [[深渊潮吟会]] 秘密祭坛相连的封堵水闸。",
                hazardRating: 6,
                isExplored: false,
                controllingFactionId: nil,
                mapCoordinateX: 0.34,
                mapCoordinateY: 0.62,
                mapLayerKey: "underdark",
                tags: ["暗渠", "地城", "走私线"],
                emblem: .arcaneKey,
                wikiProfile: LocationWikiProfile(
                    category: .dungeon,
                    governanceAndOrder: "无主暗区 · 走私帮派与下水道巡鼠栖息",
                    dangerNotes: "涨潮期每隔四小时水位暴涨三尺，极具溺水风险。",
                    linkedQuestIds: [questSmugglerDrainId]
                )
            ),
            Location(
                id: sunkenCathedralId,
                campaignId: campaignId,
                parentLocationId: clocktower?.id,
                name: "海底沉钟圣堂",
                scale: .dungeonOrInterior,
                regionSubtitle: "第三星钟下方百尺 · 黑曜石穹窟",
                summary: "百年来被封死在海水与结界之下的黑色石砌礼拜堂，堂心悬浮着一枚持续发出低频脉动的深海星陨。",
                sensoryAtmosphere: "完全隔绝海浪声，耳膜却像被一只无形巨钟轻轻叩击；水面漂浮着星尘般的蓝色荧光。",
                gmSecrets: "这里是当年初代议会献祭签署《潮汐密约》的真正祭坛，也是 [[深渊潮吟会]] 企图唤醒星陨的终极节点。",
                hazardRating: 9,
                isExplored: false,
                controllingFactionId: abyssalChoirId,
                mapCoordinateX: 0.80,
                mapCoordinateY: 0.33,
                mapLayerKey: "underdark",
                tags: ["终章秘境", "高危", "星陨"],
                emblem: .thornCrown,
                wikiProfile: LocationWikiProfile(
                    category: .ruin,
                    governanceAndOrder: "古代星陨封印区 · 禁绝常人踏足",
                    dangerNotes: "高能奥术共振 + 水压裂隙 + 狂热教团精锐守卫。",
                    residentNPCIds: [npcCultOracleId],
                    linkedQuestIds: [questSunkenChoirId],
                    linkedItemIds: [itemBellCoreShardId, itemObsidianKeyId]
                )
            )
        ]

        let factions: [Faction] = [
            Faction(
                id: starlightCollegeId,
                campaignId: campaignId,
                name: "雾港星象学社",
                motto: "仰观星轨，不欺毫厘",
                emblem: .astrolabe,
                influenceTier: 6,
                reputationScore: 48,
                headquartersLocationId: observatoryId,
                leaderNPCId: npcArchivistId,
                publicAgenda: "研究天体潮汐律动，编纂全港公开航海历法与星图。",
                hiddenAgenda: "暗中测算第三星钟内部星陨核的苏醒倒计时，准备了紧急抽离装置。",
                allyFactionIds: bellGuild.map { [$0.id] } ?? [],
                rivalFactionIds: [abyssalChoirId],
                tags: ["学术", "星象", "盟友"],
                wikiProfile: FactionWikiProfile(
                    influenceScope: "高崖观象台 · 港务档案室",
                    resourcesAndStrength: "掌握古星象密文破译、测绘仪具与少数防御型法术卷轴",
                    memberNPCIds: [npcArchivistId],
                    controlledLocationIds: [observatoryId, archiveVaultId],
                    linkedQuestIds: [questArchiveCipherId],
                    partyStandingHistory: [
                        FactionStandingLog(previousScore: 20, newScore: 48, reason: "沈砚舟归档整理出残缺潮汐年鉴", sessionNumber: 1, inGameDateLabel: "霜降月 11 日")
                    ]
                )
            ),
            Faction(
                id: lanternKeepersId,
                campaignId: campaignId,
                name: "灯塔守望团",
                motto: "长夜有尽，微光不灭",
                emblem: .lighthouse,
                influenceTier: 5,
                reputationScore: 62,
                headquartersLocationId: coralLighthouseId,
                leaderNPCId: npcLighthouseMasterId,
                publicAgenda: "维护白雾海湾外缘七座海礁灯塔，指引商船与渔民归港。",
                hiddenAgenda: "团内资深老兵早就知道海底古钟的秘密，世代以油灯结界压制海雾中钻出的诡异生物。",
                allyFactionIds: bellGuild.map { [$0.id] } ?? [],
                tags: ["守望者", "海上救援", "敬崇"],
                wikiProfile: FactionWikiProfile(
                    influenceScope: "外海七座灯塔与暗礁救生栈桥",
                    resourcesAndStrength: "熟悉全海域暗礁航道、信号焰火系统与防雾结界油灯",
                    memberNPCIds: [npcLighthouseMasterId],
                    controlledLocationIds: [coralLighthouseId],
                    linkedQuestIds: [questLighthouseSignalId]
                )
            ),
            Faction(
                id: dockhandUnionId,
                campaignId: campaignId,
                name: "防波堤码头同盟",
                motto: "同系一条锚缆，共担风浪险滩",
                emblem: .anchorShield,
                influenceTier: 6,
                reputationScore: 15,
                headquartersLocationId: lanternPromenadeId,
                leaderNPCId: npcDocksBossId,
                publicAgenda: "保障码头装卸工、小船夫与夜班巡守的工钱与安全。",
                hiddenAgenda: "暗中默许部分夜间暗渠走私，以换取黑市紧缺的冬季煤油与药剂补贴孤寡。",
                rivalFactionIds: saltConsortium.map { [$0.id] } ?? [],
                tags: ["草根势力", "耳目众多", "中立"],
                wikiProfile: FactionWikiProfile(
                    influenceScope: "防波堤鲸油长廊 · 全内港仓库区",
                    resourcesAndStrength: "数百名熟练水手与工匠眼线，掌控夜间船只调度",
                    memberNPCIds: [npcDocksBossId, npcBlackMarketFenceId],
                    controlledLocationIds: [lanternPromenadeId],
                    linkedQuestIds: [questSmugglerDrainId]
                )
            ),
            Faction(
                id: abyssalChoirId,
                campaignId: campaignId,
                name: "深渊潮吟会",
                motto: "旧约当焚，深潮重临",
                emblem: .thornCrown,
                influenceTier: 7,
                reputationScore: -65,
                headquartersLocationId: sunkenCathedralId,
                leaderNPCId: npcCultOracleId,
                publicAgenda: "（隐秘结社，对外不存在公开身份）",
                hiddenAgenda: "故意将 [[外礁第三星钟塔]] 擒纵轮调成倒转七格，以在 [[霜降朔潮夜]] 彻底打开 [[海底沉钟圣堂]] 的封印。",
                rivalFactionIds: [bellGuild?.id, starlightCollegeId, lanternKeepersId].compactMap { $0 },
                tags: ["反派结社", "密教", "高危"],
                wikiProfile: FactionWikiProfile(
                    influenceScope: "海底黑曜石窟与被渗透的部分夜班守卫",
                    resourcesAndStrength: "狂热潮吟祭司、重装水鬼护卫与星陨共振秘术",
                    memberNPCIds: [npcCultOracleId, npcDiverCaptainId],
                    controlledLocationIds: [sunkenCathedralId],
                    linkedQuestIds: [questSunkenChoirId]
                )
            )
        ]

        let npcs: [NPC] = [
            NPC(
                id: npcArchivistId,
                campaignId: campaignId,
                name: "埃德温·星抄",
                titleOrRole: "雾港星象学社首席馆长",
                speciesOrOrigin: "银鬓学者",
                factionId: starlightCollegeId,
                homeLocationId: observatoryId,
                disposition: .friendly,
                vitalStatus: .alive,
                appearanceSummary: "身披缀满黄铜星座扣的深蓝绒袍，鼻梁上架着双镜片折叠老花镜。",
                voiceAndMannerisms: "说话旁征博引，紧张时会下意识擦拭怀里的银质半圆仪。",
                publicGoals: "协助小队破译 [[外礁第三星钟塔]] 的古老齿轮密码。",
                secretAgenda: "年轻时曾是 [[老钟匠布伦南]] 的同窗，暗自愧疚当年没能劝阻布伦南独自接任守钟契约。",
                combatArmorClass: 11,
                combatMaxHP: 18,
                tags: ["学社", "智囊", "旧友"],
                emblem: .astrolabe,
                wikiProfile: NPCWikiProfile(
                    personalityTraits: "严谨仁厚，对星图误差有近乎强迫的执念。",
                    motivations: "保住布伦南性命的同时，彻底破解百年密约的续签困局。",
                    alignmentOrEthos: "守序善良",
                    playerVisibleDescription: "学社最德高望重的编历人，愿意无偿向小队开放二层星图阅览室。",
                    gmPrivateNotes: "知晓 [[潮汐密档地库]] 第二道声波暗门的音阶组合。",
                    relationships: [
                        NPCRelationshipEdge(
                            targetEntityId: brennan?.id ?? npcApprenticeId,
                            targetKind: .npc,
                            targetDisplayName: brennan?.name ?? "老钟匠布伦南",
                            relationKind: .ally,
                            intensity: 5,
                            note: "三十载生死挚友，暗中留有加密通信方式"
                        )
                    ],
                    linkedLocationIds: [archiveVaultId],
                    linkedQuestIds: [questArchiveCipherId],
                    linkedItemIds: [itemTuningForkId]
                )
            ),
            NPC(
                id: npcLighthouseMasterId,
                campaignId: campaignId,
                name: "维拉·长明",
                titleOrRole: "灯塔守望团大执事",
                speciesOrOrigin: "礁岛老兵",
                factionId: lanternKeepersId,
                homeLocationId: coralLighthouseId,
                disposition: .devoted,
                vitalStatus: .alive,
                appearanceSummary: "左颊有一道被海风冻伤的旧疤，披风下常年挎着一盏不熄的防风铜灯。",
                voiceAndMannerisms: "话语干脆利落，习惯用军用旗语手势辅助比划方向。",
                publicGoals: "守住外海灯塔信号网，防止浓雾夜里商船触礁沉没。",
                secretAgenda: "准备在关键时刻炸毁外礁连接栈桥以阻断海底怪潮上岸。",
                combatArmorClass: 16,
                combatMaxHP: 42,
                tags: ["灯塔", "战友", "可靠"],
                emblem: .lighthouse,
                wikiProfile: NPCWikiProfile(
                    personalityTraits: "坚毅果断，极其护短。",
                    motivations: "绝不再让任何一位灯塔学徒死在浓雾之中。",
                    alignmentOrEthos: "守序中立",
                    playerVisibleDescription: "曾手把手教导过 [[洛迦·铁锚]] 的前辈，对冒险小队给予无条件信任。",
                    gmPrivateNotes: "手中保管着最后一盏能照穿幻雾的 [[蓝焰守夜风灯]]。",
                    linkedQuestIds: [questLighthouseSignalId],
                    linkedItemIds: [itemFogLanternId]
                )
            ),
            NPC(
                id: npcDocksBossId,
                campaignId: campaignId,
                name: "老舵手加雷斯",
                titleOrRole: "防波堤码头同盟总管",
                speciesOrOrigin: "雾港本土老水手",
                factionId: dockhandUnionId,
                homeLocationId: lanternPromenadeId,
                disposition: .neutral,
                vitalStatus: .alive,
                appearanceSummary: "缺了两根左手指头，臂弯里永远夹着一本浸满咸水渍的排班薄。",
                voiceAndMannerisms: "嗓门洪亮，谈买卖时爱用船舷撞击声打比方。",
                publicGoals: "只要价钱公道且不伤及码头弟兄，谁的活都能帮忙周旋。",
                secretAgenda: "对 [[卡蜜拉·盐冠]] 扣押工人薪饷的做法早已忍无可忍。",
                combatArmorClass: 13,
                combatMaxHP: 30,
                tags: ["工会", "线人", "码头"],
                emblem: .anchorShield,
                wikiProfile: NPCWikiProfile(
                    personalityTraits: "务实重义，眼里揉不得商团官僚的沙子。",
                    motivations: "确保冬季封航前工人们手里都有足够的粮食与煤油。",
                    alignmentOrEthos: "混乱善良",
                    playerVisibleDescription: "在 [[防波堤鲸油长廊]] 一言九鼎的人物。",
                    relationships: [
                        NPCRelationshipEdge(
                            targetEntityId: camilla?.id ?? npcHarborMagistrateId,
                            targetKind: .npc,
                            targetDisplayName: camilla?.name ?? "卡蜜拉·盐冠",
                            relationKind: .rival,
                            intensity: 4,
                            note: "长期因码头税率与工伤抚恤金公开对立"
                        )
                    ],
                    linkedQuestIds: [questSmugglerDrainId]
                )
            ),
            NPC(
                id: npcDiverCaptainId,
                campaignId: campaignId,
                name: "铁肺柯林斯",
                titleOrRole: "盐冠打捞队潜水队长",
                speciesOrOrigin: "雇佣潜海佣兵",
                factionId: saltConsortium?.id,
                homeLocationId: harborSquare?.id,
                disposition: .hostile,
                vitalStatus: .alive,
                appearanceSummary: "穿着拼接铜铆钉的厚重潜水皮革衣，腰间挂满水下钢叉与配重铅块。",
                voiceAndMannerisms: "因长期深潜耳膜受损，说话总是嘶哑且大声。",
                publicGoals: "替雇主打捞外礁沉船中的金砖与古老仪器。",
                secretAgenda: "实际上私下同时收了 [[深渊潮吟会]] 的重金，企图杀人灭口。",
                combatArmorClass: 15,
                combatMaxHP: 46,
                tags: ["佣兵", "打捞队", "宿敌"],
                emblem: .crossedBlades,
                wikiProfile: NPCWikiProfile(
                    personalityTraits: "贪婪狠辣，只认金索尔不认旧情。",
                    motivations: "捞完这票黄金沉船便买船远走南洋。",
                    alignmentOrEthos: "中立邪恶",
                    playerVisibleDescription: "带领武装打捞手封锁外礁石堤背面的强悍头目。",
                    gmPrivateNotes: "战斗时随身携带一枚能暂时抵御水压的 [[黑曜石圣堂秘钥]]。",
                    linkedItemIds: [itemObsidianKeyId],
                    creatureTemplateId: "mob.syndicate_captain"
                )
            ),
            NPC(
                id: npcCultOracleId,
                campaignId: campaignId,
                name: "潮吟祭司·莫拉",
                titleOrRole: "深渊潮吟会首席祝祷者",
                speciesOrOrigin: "海渊契约者",
                factionId: abyssalChoirId,
                homeLocationId: sunkenCathedralId,
                disposition: .hostile,
                vitalStatus: .alive,
                appearanceSummary: "全身笼罩在缀满银色贝壳碎片的潮湿黑袍中，面容隐于黄铜镂空面具之后。",
                voiceAndMannerisms: "说话伴随似有若无的远海钟鸣回响，仿佛声音同时从四个方向传来。",
                publicGoals: "外人从未见过其真面目，只在码头谣言中被称作「黑袍督工」。",
                secretAgenda: "打算在 [[霜降朔潮夜]] 用失踪钟匠作为替代祭品，彻底粉碎三座星钟的束缚。",
                combatArmorClass: 16,
                combatMaxHP: 78,
                tags: ["幕后反派", "Boss", "密教"],
                emblem: .thornCrown,
                isRevealedToPlayers: false,
                wikiProfile: NPCWikiProfile(
                    personalityTraits: "狂热而冷静，深信毁灭旧秩序才能换取海洋恩赐。",
                    motivations: "彻底唤醒沉睡于 [[海底沉钟圣堂]] 的深海星陨核心。",
                    alignmentOrEthos: "守序邪恶",
                    playerVisibleDescription: "仅在摆渡人口中出现的神秘黑袍人影。",
                    gmPrivateNotes: "与第 1 幕被抓水手及钟塔倒转事件直接相连；持有关键 [[星陨核心碎晶]]。",
                    linkedQuestIds: [questSunkenChoirId],
                    linkedItemIds: [itemBellCoreShardId],
                    creatureTemplateId: "mob.corrupt_bell_warden"
                )
            ),
            NPC(
                id: npcApprenticeId,
                campaignId: campaignId,
                name: "学徒托比",
                titleOrRole: "司钟匠公会末席学徒",
                speciesOrOrigin: "雾港孤儿",
                factionId: bellGuild?.id,
                homeLocationId: harborSquare?.id,
                disposition: .friendly,
                vitalStatus: .alive,
                appearanceSummary: "袖口永远沾满黑机油与粉笔灰，脖子挂着一枚歪斜的小铜哨。",
                voiceAndMannerisms: "语速飞快，激动时会用手指在空中比划齿轮啮合比。",
                publicGoals: "恳求冒险小队救回师父 [[老钟匠布伦南]]。",
                secretAgenda: "师父临行前曾偷偷把半把备用维修工具和 [[星钟共鸣音叉]] 塞进他的工具箱。",
                combatArmorClass: 11,
                combatMaxHP: 12,
                tags: ["学徒", "联络人", "善良"],
                emblem: .starClock,
                wikiProfile: NPCWikiProfile(
                    personalityTraits: "机灵忠诚，虽然胆小却死守师父的秘密。",
                    motivations: "证明自己不是拖油瓶，帮师父完成最后的校钟任务。",
                    alignmentOrEthos: "中立善良",
                    playerVisibleDescription: "每天都会到 [[雾港鱼灯广场]] 门口张望的少年工匠。",
                    relationships: [
                        NPCRelationshipEdge(
                            targetEntityId: brennan?.id ?? npcArchivistId,
                            targetKind: .npc,
                            targetDisplayName: brennan?.name ?? "老钟匠布伦南",
                            relationKind: .mentor,
                            intensity: 5,
                            note: "视师父如再生父母"
                        )
                    ]
                )
            ),
            NPC(
                id: npcBlackMarketFenceId,
                campaignId: campaignId,
                name: "「半枚铜」菲奥娜",
                titleOrRole: "暗渠黑市鉴宝中间人",
                speciesOrOrigin: "外邦行商",
                factionId: dockhandUnionId,
                homeLocationId: lanternPromenadeId,
                disposition: .wary,
                vitalStatus: .alive,
                appearanceSummary: "总是把一枚锯成两半的古老金索尔当成耳坠佩戴，指尖缠着防割丝线。",
                voiceAndMannerisms: "每句话都要先算一遍风险与利润，爱笑但笑意不达眼底。",
                publicGoals: "高价收购来路不明的精密机械零件与旧航海日志。",
                secretAgenda: "经手过阿芙拉接单的那只无字铅盒的转运押金。",
                combatArmorClass: 14,
                combatMaxHP: 26,
                tags: ["黑市", "情报商", "铅盒线索"],
                emblem: .waxSeal,
                wikiProfile: NPCWikiProfile(
                    personalityTraits: "精明市侩，但极其信守「不卖主顾性命」的行规。",
                    motivations: "在雾港封航前攒够购置一艘快速纵帆船的本钱。",
                    alignmentOrEthos: "绝对中立",
                    playerVisibleDescription: "长廊暗巷茶馆常驻的鉴定师，什么稀奇古怪的印章都认得。",
                    gmPrivateNotes: "知道委托 [[阿芙拉·灰羽]] 运送铅盒的中介特征。"
                )
            ),
            NPC(
                id: npcHarborMagistrateId,
                campaignId: campaignId,
                name: "市政裁判官·霍尔顿",
                titleOrRole: "海港议会轮值法务官",
                speciesOrOrigin: "大陆委派官僚",
                factionId: saltConsortium?.id,
                homeLocationId: harborSquare?.id,
                disposition: .wary,
                vitalStatus: .alive,
                appearanceSummary: "头戴浆洗得笔挺的灰色毡帽，腰挂镀银海港宪章铜匣。",
                voiceAndMannerisms: "开口闭口皆是港务条例第几条第几款。",
                publicGoals: "在暴雪封航前稳住物价与港务税收入。",
                secretAgenda: "受制于 [[卡蜜拉·盐冠]] 手中的巨额赌债借据，被迫对打捞船违规出海睁一只眼闭一只眼。",
                combatArmorClass: 12,
                combatMaxHP: 20,
                tags: ["官员", "政治", "可施压"],
                emblem: .ancientScroll,
                wikiProfile: NPCWikiProfile(
                    personalityTraits: "表面刻板清廉，实则胆小贪财。",
                    motivations: "安稳熬完这届任期调回大陆首府。",
                    alignmentOrEthos: "守序中立",
                    relationships: [
                        NPCRelationshipEdge(
                            targetEntityId: camilla?.id ?? npcDocksBossId,
                            targetKind: .npc,
                            targetDisplayName: camilla?.name ?? "卡蜜拉·盐冠",
                            relationKind: .debt,
                            intensity: 4,
                            note: "被握有三万银索尔的地下赌局欠条",
                            isSecretToPlayers: true
                        )
                    ]
                )
            )
        ]

        let items: [Item] = [
            Item(
                id: itemTuningForkId,
                campaignId: campaignId,
                ownerNPCId: npcArchivistId,
                name: "星钟共鸣音叉",
                category: .toolKit,
                rarity: .rare,
                quantity: 1,
                weightUnit: 0.5,
                valueDescription: "420 银索尔",
                requiresAttunement: false,
                chargesCurrent: 3,
                chargesMax: 3,
                mechanicsSummary: "敲击后可与三百尺内星钟铜轮产生共振，自动校准一扇机械暗门或使构装生物陷入短暂震慑。",
                loreDescription: "叉柄刻有 [[司钟匠公会]] 初代大匠徽记与 [[潮汐密档地库]] 专属频率刻痕。",
                gmHiddenProperties: "在 [[海底沉钟圣堂]] 敲击会提前耗尽所有充能，但可免除一轮音波伤害。",
                isIdentified: true,
                tags: ["密钥", "声学机械"],
                wikiProfile: ItemWikiProfile(
                    estimatedValueGold: 420,
                    currencyUnit: "银索尔",
                    holderKind: .npc,
                    holderLabel: "埃德温·星抄",
                    linkedQuestIds: [questArchiveCipherId],
                    custodyHistory: [
                        ItemCustodyRecord(fromHolderName: "老钟匠布伦南", toHolderName: "埃德温·星抄", toHolderKind: .npc, toEntityId: npcArchivistId, inGameDateLabel: "星钟历 418 年 · 霜降月 5 日", reason: "布伦南失踪前托付老友代为保管，防备公会内鬼")
                    ]
                )
            ),
            Item(
                id: itemObsidianKeyId,
                campaignId: campaignId,
                ownerNPCId: npcDiverCaptainId,
                name: "黑曜石圣堂秘钥",
                category: .arcaneRelic,
                rarity: .mythic,
                quantity: 1,
                weightUnit: 0.8,
                valueDescription: "无价圣物",
                requiresAttunement: true,
                chargesCurrent: 2,
                chargesMax: 2,
                mechanicsSummary: "持有者获得水下呼吸与 30 尺黑暗视觉，并可开启 [[海底沉钟圣堂]] 的石封门扉。",
                loreDescription: "通体呈深海玻璃质地，内部仿佛封存着一缕缓慢旋转的磷光水涡。",
                gmHiddenProperties: "同时也是启动/暂停星陨祭坛的三枚枢纽匙之一。",
                isIdentified: false,
                tags: ["密钥", "水下", "高危"],
                wikiProfile: ItemWikiProfile(
                    estimatedValueGold: 1500,
                    currencyUnit: "银索尔",
                    holderKind: .npc,
                    holderLabel: "铁肺柯林斯",
                    linkedQuestIds: [questSunkenChoirId],
                    custodyHistory: [
                        ItemCustodyRecord(fromHolderName: "深渊潮吟会祭坛", toHolderName: "铁肺柯林斯", toHolderKind: .npc, toEntityId: npcDiverCaptainId, inGameDateLabel: "星钟历 418 年 · 霜降月 12 日", reason: "莫拉赐予打捞队长用于潜入外礁暗门")
                    ]
                )
            ),
            Item(
                id: itemSaltedLedgerId,
                campaignId: campaignId,
                storedLocationId: archiveVaultId,
                name: "百年潮汐校准总账",
                category: .clueDocument,
                rarity: .uncommon,
                quantity: 1,
                weightUnit: 2.2,
                valueDescription: "重要历史文献",
                mechanicsSummary: "完整记录百年前三座星钟首次并网时的齿轮相位差与签字人亲笔花押。",
                loreDescription: "封面包覆防潮海象皮，纸页边缘残留盐晶与百年火漆印。",
                gmHiddenProperties: "末页夹着一张与 [[沈砚舟]] 祖父字迹相同的补充条款。",
                isIdentified: true,
                tags: ["证据", "密约真相"],
                wikiProfile: ItemWikiProfile(
                    estimatedValueGold: 180,
                    currencyUnit: "银索尔",
                    holderKind: .locationStash,
                    holderLabel: "潮汐密档地库",
                    linkedQuestIds: [questArchiveCipherId],
                    custodyHistory: [
                        ItemCustodyRecord(fromHolderName: "初代海港议会", toHolderName: "潮汐密档地库", toHolderKind: .locationStash, toEntityId: archiveVaultId, inGameDateLabel: "星钟历 318 年 · 初霜月 2 日", reason: "铸钟仪式次日入库永久封存")
                    ]
                )
            ),
            Item(
                id: itemFogLanternId,
                campaignId: campaignId,
                ownerNPCId: npcLighthouseMasterId,
                name: "蓝焰守夜风灯",
                category: .arcaneRelic,
                rarity: .rare,
                quantity: 1,
                weightUnit: 2.0,
                valueDescription: "360 银索尔",
                requiresAttunement: true,
                chargesCurrent: 4,
                chargesMax: 4,
                mechanicsSummary: "消耗 1 充能驱散半径 40 尺内的魔法海雾与隐形遮蔽 10 分钟。",
                loreDescription: "灯芯浸泡过深海发光鲸脂，哪怕倾盆暴雨也无法浇灭。",
                gmHiddenProperties: "照向 [[潮吟祭司·莫拉]] 时会让其伪装幻象出现闪烁破绽。",
                isIdentified: true,
                tags: ["照明", "破隐", "灯塔"],
                wikiProfile: ItemWikiProfile(
                    estimatedValueGold: 360,
                    currencyUnit: "银索尔",
                    holderKind: .npc,
                    holderLabel: "维拉·长明",
                    linkedQuestIds: [questLighthouseSignalId]
                )
            ),
            Item(
                id: itemBellCoreShardId,
                campaignId: campaignId,
                ownerNPCId: npcCultOracleId,
                name: "星陨核心碎晶",
                category: .arcaneRelic,
                rarity: .uniqueRelic,
                quantity: 1,
                weightUnit: 1.2,
                valueDescription: "世所罕见",
                requiresAttunement: true,
                chargesCurrent: 3,
                chargesMax: 3,
                mechanicsSummary: "蕴含纯粹星象潮汐力场，可使一名施法者在施放星象或水系法术时提升 1 个环阶。",
                loreDescription: "百年前从 [[外礁第三星钟塔]] 主轴上剥落的一块幽蓝金属晶体。",
                gmHiddenProperties: "若归位插回第三星钟主轴，可彻底平息海底异常潮汐，但也会剥夺持有者的临时魔力。",
                isIdentified: false,
                tags: ["唯一圣物", "星陨", "主线关键"],
                wikiProfile: ItemWikiProfile(
                    estimatedValueGold: 3200,
                    currencyUnit: "银索尔",
                    holderKind: .npc,
                    holderLabel: "潮吟祭司·莫拉",
                    linkedQuestIds: [questSunkenChoirId]
                )
            ),
            Item(
                id: itemPearlSealRingId,
                campaignId: campaignId,
                storedLocationId: smugglersCisternId,
                name: "盐冠副官纹章戒",
                category: .treasure,
                rarity: .uncommon,
                quantity: 1,
                weightUnit: 0.1,
                valueDescription: "145 银索尔",
                mechanicsSummary: "凭借此戒可在白雾海湾任意码头仓库调阅三日内的货物入库底单。",
                loreDescription: "银戒面嵌着一颗刻有六分仪纹路的海湾黑珍珠。",
                gmHiddenProperties: "失踪副官最后出现地点正是 [[旧港排水蓄水暗渠]]。",
                isIdentified: true,
                tags: ["信物", "商团"],
                wikiProfile: ItemWikiProfile(
                    estimatedValueGold: 145,
                    currencyUnit: "银索尔",
                    holderKind: .locationStash,
                    holderLabel: "旧港排水蓄水暗渠",
                    linkedQuestIds: [questSmugglerDrainId]
                )
            )
        ]

        let quests: [Quest] = [
            Quest(
                id: questArchiveCipherId,
                campaignId: campaignId,
                title: "潮汐密档的百年密码",
                category: .investigation,
                status: .active,
                priority: .high,
                giverNPCId: npcArchivistId,
                primaryLocationId: observatoryId,
                summary: "协助 [[埃德温·星抄]] 进入 [[潮汐密档地库]]，取出 [[百年潮汐校准总账]] 并核查百年前密约的真实签署名单。",
                objectives: [
                    QuestObjective(title: "从学徒托比手中取回星钟共鸣音叉", isCompleted: false),
                    QuestObjective(title: "通过地库第二道声波砂闸机关", isCompleted: false),
                    QuestObjective(title: "破译总账末页隐藏的补充条款", isCompleted: false)
                ],
                rewardSummary: "星象学社高阶借阅权 + 《潮汐密约》真实文本",
                failureConsequence: "盐冠商团派人强行封存地库，关键史料被销毁。",
                gmTwistNotes: "总账末页出现沈砚舟祖父的亲笔签名，把主角个人身世直接拉入主线风暴中心。",
                sessionStartedNumber: 2,
                tags: ["档案破译", "个人羁绊"],
                wikiProfile: QuestWikiProfile(
                    clientOrSponsorName: "雾港星象学社",
                    clientFactionId: starlightCollegeId,
                    stages: [
                        QuestStage(
                            stageOrder: 1,
                            title: "取得声波密钥",
                            detail: "联系 [[学徒托比]] 或与 [[埃德温·星抄]] 校准音叉频率。",
                            completionCondition: "持有星钟共鸣音叉",
                            branches: [
                                QuestBranchOption(title: "说服托比主动交出音叉", conditionDescription: "魅力/说服 DC 12", consequenceNote: "托比成为忠实情报帮手"),
                                QuestBranchOption(title: "由沈砚舟用星盘频率强行复刻", conditionDescription: "奥秘 DC 15", consequenceNote: "消耗 1 点星矩法印但无需惊动公会")
                            ]
                        ),
                        QuestStage(
                            stageOrder: 2,
                            title: "潜入地库读档",
                            detail: "解开 [[潮汐密档地库]] 内的机械防盗机关。",
                            completionCondition: "拿到《百年潮汐校准总账》"
                        )
                    ],
                    clues: [
                        QuestClueEntry(title: "地库铜门音阶刻痕", summary: "门环旁刻着与第三星钟相同的七阶音律。", status: .discovered, sourceEntityId: observatoryId, sourceEntityKind: .location, sourceEntityName: "高崖星象观象台", discoveredInSessionNumber: 2)
                    ],
                    relatedNPCIds: [npcArchivistId, npcApprenticeId],
                    relatedLocationIds: [observatoryId, archiveVaultId],
                    relatedItemIds: [itemTuningForkId, itemSaltedLedgerId]
                )
            ),
            Quest(
                id: questLighthouseSignalId,
                campaignId: campaignId,
                title: "礁冠灯塔的绿焰警讯",
                category: .factionContract,
                status: .rumored,
                priority: .normal,
                giverNPCId: npcLighthouseMasterId,
                primaryLocationId: coralLighthouseId,
                summary: "第 1 幕零点变绿的灯塔火光并非偶然：[[维拉·长明]] 请求调查 [[礁冠三号灯塔]] 底座共鸣柱下的水下异响。",
                objectives: [
                    QuestObjective(title: "乘小艇登临礁冠三号灯塔", isCompleted: false),
                    QuestObjective(title: "清理攀附在底座铜柱上的深海寄生物", isCompleted: false)
                ],
                rewardSummary: "借用 [[蓝焰守夜风灯]] + 灯塔守望团全力支援",
                failureConsequence: "外海灯塔熄灭，商船团大面积迷航。",
                gmTwistNotes: "共鸣柱下方刻着指引向 [[海底沉钟圣堂]] 的第二处秘道坐标。",
                tags: ["灯塔", "护航"],
                wikiProfile: QuestWikiProfile(
                    clientOrSponsorName: "灯塔守望团",
                    clientFactionId: lanternKeepersId,
                    relatedNPCIds: [npcLighthouseMasterId],
                    relatedLocationIds: [coralLighthouseId],
                    relatedItemIds: [itemFogLanternId]
                )
            ),
            Quest(
                id: questSmugglerDrainId,
                campaignId: campaignId,
                title: "暗渠黑金与丢失的副官戒",
                category: .bountyOrErrand,
                status: .active,
                priority: .normal,
                giverNPCId: npcDocksBossId,
                primaryLocationId: smugglersCisternId,
                summary: "[[老舵手加雷斯]] 愿用夜间船队通行证交换小队清理 [[旧港排水蓄水暗渠]] 中的诡异水患，并顺道找回丢失的副官纹章戒。",
                objectives: [
                    QuestObjective(title: "在退潮窗口进入旧港排水暗渠", isCompleted: false),
                    QuestObjective(title: "查明走私货物为何在暗渠内离奇失踪", isCompleted: false)
                ],
                rewardSummary: "码头同盟夜间渡船权 + 145 银索尔",
                failureConsequence: "下城区防波堤彻底失去秘密补给线。",
                gmTwistNotes: "副官其实是被 [[深渊潮吟会]] 灭口，尸体卡在第三道排水闸门后。",
                tags: ["暗渠", "探索"],
                wikiProfile: QuestWikiProfile(
                    clientOrSponsorName: "防波堤码头同盟",
                    clientFactionId: dockhandUnionId,
                    relatedNPCIds: [npcDocksBossId, npcBlackMarketFenceId],
                    relatedLocationIds: [lanternPromenadeId, smugglersCisternId],
                    relatedItemIds: [itemPearlSealRingId]
                )
            ),
            Quest(
                id: questSunkenChoirId,
                campaignId: campaignId,
                title: "决战 · 海底沉钟圣堂",
                category: .mainChronicle,
                status: .blocked,
                priority: .urgent,
                giverNPCId: nil,
                primaryLocationId: sunkenCathedralId,
                summary: "在 [[霜降朔潮夜]] 结束之前阻止 [[潮吟祭司·莫拉]] 粉碎星陨封印，救回 [[老钟匠布伦南]] 并重写《潮汐密约》。",
                objectives: [
                    QuestObjective(title: "集齐黑曜石圣堂秘钥与星陨核心碎晶", isCompleted: false),
                    QuestObjective(title: "在沉钟圣堂中枢做出最终抉择：重铸星钟或放归深海星陨", isCompleted: false)
                ],
                rewardSummary: "决定白雾海湾未来百年的潮汐命运",
                failureConsequence: "百尺海啸淹没雾港内港，第三星钟彻底沉海。",
                gmTwistNotes: "布伦南提出用三座星钟的自动化齿轮矩阵替代活人寿数献祭，需要小队在战斗中协同保护机械校准仪式三轮。",
                tags: ["终章决战", "主线高潮"],
                wikiProfile: QuestWikiProfile(
                    clientOrSponsorName: "雾港存亡契约",
                    clientFactionId: bellGuild?.id,
                    stages: [
                        QuestStage(
                            stageOrder: 1,
                            title: "破门入堂",
                            detail: "使用 [[黑曜石圣堂秘钥]] 开启 [[外礁第三星钟塔]] 底层黑曜石门扉。",
                            completionCondition: "小队全员进入沉钟圣堂"
                        ),
                        QuestStage(
                            stageOrder: 2,
                            title: "终局抉择",
                            detail: "击败 [[潮吟祭司·莫拉]] 并在星陨祭坛前选择雾港的未来。",
                            completionCondition: "完成祭坛仪式或销毁密封石碑",
                            branches: [
                                QuestBranchOption(title: "新式齿轮续约", conditionDescription: "归位星陨核心碎晶并守住布伦南 3 轮", consequenceNote: "彻底废除活人献祭，星钟恢复恒定运转"),
                                QuestBranchOption(title: "解放星陨归海", conditionDescription: "击碎初代密约石碑", consequenceNote: "港口告别人工潮汐护盾，但永远摆脱古老诅咒")
                            ]
                        )
                    ],
                    relatedNPCIds: [npcCultOracleId, npcDiverCaptainId, brennan?.id].compactMap { $0 },
                    relatedLocationIds: [sunkenCathedralId, clocktower?.id].compactMap { $0 },
                    relatedItemIds: [itemObsidianKeyId, itemBellCoreShardId]
                )
            )
        ]

        let events: [ChronicleEvent] = [
            ChronicleEvent(
                campaignId: campaignId,
                title: "星象学社录得星陨脉冲异常",
                summary: "[[高崖星象观象台]] 铜摆仪记录到源自外海的周期性零点脉冲，[[埃德温·星抄]] 秘密封存了观测数据。",
                category: .discovery,
                source: .manual,
                inGameDate: InGameCalendarDate(year: 418, monthIndex: 8, day: 18),
                inGameDateLabel: "星钟历 418 年 · 落霞月 18 日",
                linkedEntityIds: [observatoryId, npcArchivistId],
                tags: ["学社档案", "预兆"]
            ),
            ChronicleEvent(
                campaignId: campaignId,
                title: "盐冠暗中签发沉船打捞密令",
                summary: "[[铁肺柯林斯]] 率领十名武装潜水手夜间换装进驻外礁背风湾。",
                category: .factionShift,
                source: .manual,
                inGameDate: InGameCalendarDate(year: 418, monthIndex: 9, day: 8),
                inGameDateLabel: "星钟历 418 年 · 霜降月 8 日",
                linkedEntityIds: [npcDiverCaptainId, camilla?.id].compactMap { $0 },
                isRevealedToPlayers: false,
                tags: ["商团暗线"]
            ),
            ChronicleEvent(
                campaignId: campaignId,
                title: "礁冠三号灯塔海图异象",
                summary: "[[礁冠三号灯塔]] 底层石室的潮汐水位标尺自动上升三寸，[[维拉·长明]] 敲响全团警戒钟。",
                category: .calendarOmen,
                source: .manual,
                inGameDate: InGameCalendarDate(year: 418, monthIndex: 9, day: 12),
                inGameDateLabel: "星钟历 418 年 · 霜降月 12 日",
                linkedEntityIds: [coralLighthouseId, npcLighthouseMasterId],
                tags: ["灯塔警报"]
            ),
            ChronicleEvent(
                campaignId: campaignId,
                title: "托比藏匿共鸣音叉",
                summary: "[[学徒托比]] 在师傅失踪次日将 [[星钟共鸣音叉]] 藏入鱼灯广场东侧木炭窖。",
                category: .characterArc,
                source: .manual,
                inGameDate: InGameCalendarDate(year: 418, monthIndex: 9, day: 7),
                inGameDateLabel: "星钟历 418 年 · 霜降月 7 日",
                linkedEntityIds: [npcApprenticeId, itemTuningForkId],
                isRevealedToPlayers: false,
                tags: ["关键器物"]
            )
        ]

        return LoreExpansionPackBundle(
            npcs: npcs,
            locations: locations,
            quests: quests,
            items: items,
            factions: factions,
            chronicleEvents: events
        )
    }
}
