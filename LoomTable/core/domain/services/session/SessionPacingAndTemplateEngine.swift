//
//  SessionPacingAndTemplateEngine.swift
//  LoomTable
//
//  【职责说明】：提供 5 套 100% 原创多幕跑团剧本模板库（场景序列 + 议程清单）与实时跑团节奏剖析引擎（单幕超时预警、基调配比诊断与余时分配建议）。
//  【设计模式】：原型目录 (Prototype Catalog) + 策略分析引擎 (Strategy Analyzer)。
//  【设计原则】：遵循单一职责原则 (SRP) 与版权零抄袭红线。
//

import Foundation

// MARK: - 1. 多幕跑团剧本模板库

/// 【职责说明】：描述单套原创跑团模板内的预置幕次蓝图。
/// 【设计模式】：原型值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SessionTemplateSceneBlueprint: Identifiable, Codable, Sendable, Equatable, Hashable {
    public let id: String
    public let title: String
    public let mood: SceneMoodTag
    public let suggestedMinutes: Int
    public let atmosphereNote: String
    public let gmCueNote: String

    public init(
        id: String,
        title: String,
        mood: SceneMoodTag,
        suggestedMinutes: Int,
        atmosphereNote: String,
        gmCueNote: String
    ) {
        self.id = id
        self.title = title
        self.mood = mood
        self.suggestedMinutes = max(5, suggestedMinutes)
        self.atmosphereNote = atmosphereNote
        self.gmCueNote = gmCueNote
    }
}

/// 【职责说明】：完整的跑团开团议程与场景剧本模板（适合不同跑团夜晚类型一键套用）。
/// 【设计模式】：原型蓝图结构体。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SessionBlueprintTemplate: Identifiable, Sendable, Equatable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let recommendedDurationMinutes: Int
    public let styleBadge: String
    public let accentHex: String
    public let scenes: [SessionTemplateSceneBlueprint]
    public let agendaTitles: [(title: String, category: String, priority: Int, detail: String)]

    public init(
        id: String,
        title: String,
        subtitle: String,
        recommendedDurationMinutes: Int,
        styleBadge: String,
        accentHex: String,
        scenes: [SessionTemplateSceneBlueprint],
        agendaTitles: [(title: String, category: String, priority: Int, detail: String)]
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.recommendedDurationMinutes = recommendedDurationMinutes
        self.styleBadge = styleBadge
        self.accentHex = accentHex
        self.scenes = scenes
        self.agendaTitles = agendaTitles
    }

    public static func == (lhs: SessionBlueprintTemplate, rhs: SessionBlueprintTemplate) -> Bool {
        lhs.id == rhs.id
    }
}

/// 【职责说明】：内置 5 套全原创多幕跑团剧本模板目录。
/// 【设计模式】：静态目录工厂。
/// 【设计原则】：遵循开闭原则 (OCP)。
public enum SessionBlueprintCatalog {

    public static let allTemplates: [SessionBlueprintTemplate] = [
        SessionBlueprintTemplate(
            id: "tpl.session.investigation_night",
            title: "迷雾调查解谜夜",
            subtitle: "三幕递进式线索网：委托切入 → 现场勘查 → 暗线反扑",
            recommendedDurationMinutes: 180,
            styleBadge: "悬疑调查",
            accentHex: "#5B6EE1",
            scenes: [
                SessionTemplateSceneBlueprint(
                    id: "inv.s1",
                    title: "第一幕 · 潮湿密信与委托初探",
                    mood: .intrigue,
                    suggestedMinutes: 40,
                    atmosphereNote: "壁炉火光将委托人的影子拉长在石墙上，窗外偶有夜巡铜铃经过。",
                    gmCueNote: "投放 1 条公开线索 + 1 个隐藏在言辞中的动机矛盾点。"
                ),
                SessionTemplateSceneBlueprint(
                    id: "inv.s2",
                    title: "第二幕 · 封锁旧档与现场搜证",
                    mood: .exploration,
                    suggestedMinutes: 65,
                    atmosphereNote: "尘封柜架散发霉味，蜡油滴痕指向一块曾被频繁撬动的地砖。",
                    gmCueNote: "确保核心线索有至少两条获取途径，避免单次检定卡关。"
                ),
                SessionTemplateSceneBlueprint(
                    id: "inv.s3",
                    title: "第三幕 · 灭口阻截与真相拼图",
                    mood: .combat,
                    suggestedMinutes: 50,
                    atmosphereNote: "雨声掩盖了脚步，持有相同徽记的第三方清道夫破门而入。",
                    gmCueNote: "留一名可抓捕审问的活口，或让撤退反派掉落关键信物。"
                ),
                SessionTemplateSceneBlueprint(
                    id: "inv.s4",
                    title: "终幕 · 子夜对账与下集悬念",
                    mood: .cliffhanger,
                    suggestedMinutes: 25,
                    atmosphereNote: "油灯熄灭前，新拼出的地图坐标指向从未被海图记载的暗礁。",
                    gmCueNote: "复述本场三条关键收获，在揭开大反派署名时直接收幕。"
                )
            ],
            agendaTitles: [
                ("核对「三线索原则」备用证物卡", "线索投放", 3, "防止单一技能检定失败导致调查停滞"),
                ("准备委托人公开立场与隐藏底牌", "人物调度", 2, "留意小队对委托酬金与安全保障的试探"),
                ("预置清道夫小队先攻模板", "战斗备战", 2, "视现场时间弹性调节增援波次")
            ]
        ),
        SessionBlueprintTemplate(
            id: "tpl.session.dungeon_delve",
            title: "遗迹地城潜行夜",
            subtitle: "资源消耗与机关博弈：门扉解禁 → 巡逻周旋 → 密室夺宝",
            recommendedDurationMinutes: 210,
            styleBadge: "地城探索",
            accentHex: "#3D8B74",
            scenes: [
                SessionTemplateSceneBlueprint(
                    id: "delve.s1",
                    title: "第一幕 · 遗迹前厅与星象门锁",
                    mood: .exploration,
                    suggestedMinutes: 45,
                    atmosphereNote: "石柱刻满残缺星轨，每转动一环齿轮便有细沙自穹顶簌簌落下。",
                    gmCueNote: "提示火把与法术照明时长，鼓励玩家利用工具熟练。"
                ),
                SessionTemplateSceneBlueprint(
                    id: "delve.s2",
                    title: "第二幕 · 巡逻哨线与声响陷阱",
                    mood: .intrigue,
                    suggestedMinutes: 55,
                    atmosphereNote: "走廊尽头回荡着青铜守卫沉重规律的踏步声。",
                    gmCueNote: "提供潜行绕行、声东击西与正面强攻三种解法。"
                ),
                SessionTemplateSceneBlueprint(
                    id: "delve.s3",
                    title: "第三幕 · 沉没圣坛正面对决",
                    mood: .combat,
                    suggestedMinutes: 75,
                    atmosphereNote: "半浸水面的石台限制移动，中央星盘每隔两轮释放一次脉冲。",
                    gmCueNote: "善用地形高低差与可破坏机关作为战局翻盘点。"
                ),
                SessionTemplateSceneBlueprint(
                    id: "delve.s4",
                    title: "终幕 · 喘息清点与撤离倒计时",
                    mood: .revelation,
                    suggestedMinutes: 35,
                    atmosphereNote: "圣坛归位后地底水位缓慢上涨，众人带着遗物退回地面星夜。",
                    gmCueNote: "及时结算物品流转归属与短休生命骰消耗。"
                )
            ],
            agendaTitles: [
                ("确认遗迹前厅机关触发条件与豁免 DC", "机关陷阱", 3, "清楚标注可察觉征兆，避免纯猜谜"),
                ("核查队伍照明、补给与负重上限", "资源追踪", 2, "关注重甲角色在水域地形的机动惩罚"),
                ("预填圣坛遗物属性与流转记录", "战利品", 2, "战斗结束立即归档入角色行囊")
            ]
        ),
        SessionBlueprintTemplate(
            id: "tpl.session.faction_gala",
            title: "派系晚宴交涉夜",
            subtitle: "社交棋局与暗流博弈：礼仪试探 → 密室密谈 → 摊牌立约",
            recommendedDurationMinutes: 165,
            styleBadge: "权谋交涉",
            accentHex: "#C89B54",
            scenes: [
                SessionTemplateSceneBlueprint(
                    id: "gala.s1",
                    title: "第一幕 · 钟鸣迎宾与派系席次",
                    mood: .downtime,
                    suggestedMinutes: 35,
                    atmosphereNote: "水晶吊灯下银器碰撞，三位派系代表各自占据大厅角落互不相让。",
                    gmCueNote: "为每名玩家安排一名主动搭讪或带有往事关联的宾客。"
                ),
                SessionTemplateSceneBlueprint(
                    id: "gala.s2",
                    title: "第二幕 · 阳台密谈与利益交换",
                    mood: .intrigue,
                    suggestedMinutes: 60,
                    atmosphereNote: "海风吹散大厅喧嚣，露台暗影处有人递出涂蜡密约。",
                    gmCueNote: "记录每次承诺对 PC ↔ 派系声望值的实时增减。"
                ),
                SessionTemplateSceneBlueprint(
                    id: "gala.s3",
                    title: "第三幕 · 宴席变故与立场表态",
                    mood: .revelation,
                    suggestedMinutes: 45,
                    atmosphereNote: "侍从托盘上的银杯骤然碎裂，一方指控另一方暗中勾结海盗。",
                    gmCueNote: "迫使小队在公开场合站队或提出折中证词。"
                ),
                SessionTemplateSceneBlueprint(
                    id: "gala.s4",
                    title: "终幕 · 夜色散场与密信留白",
                    mood: .cliffhanger,
                    suggestedMinutes: 25,
                    atmosphereNote: "马车碾过湿漉漉的石街，门缝里滑进一张没有署名的致谢便签。",
                    gmCueNote: "更新派系声望并宣布下周受邀或通缉状态变化。"
                )
            ],
            agendaTitles: [
                ("梳理三大派系公开议程与隐藏诉求", "势力关系", 3, "确保各方提出的筹码彼此冲突"),
                ("点名核对各 PC 与派系初始关系度", "声望矩阵", 2, "交涉后实时微调声望滑条"),
                ("准备至少 2 条无伤大雅的宴会插曲", "氛围节奏", 1, "冷场时用于点燃社交对话")
            ]
        ),
        SessionBlueprintTemplate(
            id: "tpl.session.climactic_finale",
            title: "终章高潮决战夜",
            subtitle: "多阶段史诗 Boss 战：突入防线 → 仪式核心 → 尘埃落定",
            recommendedDurationMinutes: 220,
            styleBadge: "终章决战",
            accentHex: "#B54434",
            scenes: [
                SessionTemplateSceneBlueprint(
                    id: "fin.s1",
                    title: "第一幕 · 暴风前夕与誓言战备",
                    mood: .downtime,
                    suggestedMinutes: 30,
                    atmosphereNote: "盟友火炬在海岸线上连成弧线，众人最后一次核查法术位与药剂。",
                    gmCueNote: "确认所有盟友支援增益与最终战斗简报。"
                ),
                SessionTemplateSceneBlueprint(
                    id: "fin.s2",
                    title: "第二幕 · 突破外围枢纽防线",
                    mood: .combat,
                    suggestedMinutes: 60,
                    atmosphereNote: "奔涌的潮汐与落石封锁退路，精锐护卫试图拖延小队脚步。",
                    gmCueNote: "允许玩家消耗部分次级资源快速压制外围小兵。"
                ),
                SessionTemplateSceneBlueprint(
                    id: "fin.s3",
                    title: "第三幕 · 星钟核心双阶段对决",
                    mood: .combat,
                    suggestedMinutes: 95,
                    atmosphereNote: "巨型黄铜摆锤凌空划过，Boss 在半血后启动逆向共振形态。",
                    gmCueNote: "同步切换灵动岛为战斗视图，严格启用回合提示计时。"
                ),
                SessionTemplateSceneBlueprint(
                    id: "fin.s4",
                    title: "终幕 · 黎明降临与角色尾声",
                    mood: .revelation,
                    suggestedMinutes: 35,
                    atmosphereNote: "狂风骤歇，第一缕晨光穿过破碎钟面洒在伤痕累累的众人肩头。",
                    gmCueNote: "留足时间让每位玩家描述角色战后第一句独白，并导出纪念手卡。"
                )
            ],
            agendaTitles: [
                ("核对 Boss 传奇抗性、阶段转换血线与场景动作", "首领机制", 3, "提前在先攻台录入全部敌方模板"),
                ("开启灵动岛战斗先攻视图", "桌面同步", 2, "让全桌快速感知轮次与行动顺位"),
                ("预留 30 分钟战后尾声与玩家手卡汇总", "收团规划", 2, "高潮战役切忌虎头蛇尾")
            ]
        ),
        SessionBlueprintTemplate(
            id: "tpl.session.session_zero",
            title: "零号团 · 世界观启幕",
            subtitle: "开团定调与人物羁绊织网：安全准则 → 羁绊串联 → 初次试炼",
            recommendedDurationMinutes: 150,
            styleBadge: "零号建团",
            accentHex: "#DF7435",
            scenes: [
                SessionTemplateSceneBlueprint(
                    id: "s0.s1",
                    title: "第一幕 · 桌规共识与红黄牌边界",
                    mood: .downtime,
                    suggestedMinutes: 35,
                    atmosphereNote: "羊皮纸卷宗刚刚展开，众人围绕核心主题与安全界限达成默契。",
                    gmCueNote: "把双方确认的桌规补充写入战役 `houseRulesNotes`。"
                ),
                SessionTemplateSceneBlueprint(
                    id: "s0.s2",
                    title: "第二幕 · 角色初次亮相与羁绊织网",
                    mood: .intrigue,
                    suggestedMinutes: 50,
                    atmosphereNote: "每位冒险者用十秒画面定格出场瞬间，并选定身旁同伴的一段旧日渊源。",
                    gmCueNote: "为每两名 PC 建立至少一条相互信任或竞争的钩子。"
                ),
                SessionTemplateSceneBlueprint(
                    id: "s0.s3",
                    title: "第三幕 · 试水冲突与第一枚命运骰",
                    mood: .exploration,
                    suggestedMinutes: 45,
                    atmosphereNote: "集合广场突现小型骚乱，正好让小队首次配合检验技能与先攻流程。",
                    gmCueNote: "用一次轻量化 2 轮遭遇跑通掷骰、伤疗与时间线笔记。"
                ),
                SessionTemplateSceneBlueprint(
                    id: "s0.s4",
                    title: "终幕 · 首封委托书与下周团期",
                    mood: .cliffhanger,
                    suggestedMinutes: 20,
                    atmosphereNote: "加盖火漆的委托书正式交付，下一幕的启程时间在日历上敲定。",
                    gmCueNote: "立即在开团台排定下一场团期以点亮「下次团聚」小组件。"
                )
            ],
            agendaTitles: [
                ("确认全部玩家角色卡属性、法术与装备无误", "角色检视", 3, "核对被动察觉与初始行囊"),
                ("确定战役核心安全准则与跑团节律", "桌规共建", 3, "明确缺席处理与替补机制"),
                ("建立首个共享 NPC 联系人与据点地点", "世界锚点", 2, "全部挂钩进设定集 Wiki")
            ]
        )
    ]
}

// MARK: - 2. 模板注入服务与实时节奏剖析引擎

/// 【职责说明】：实时评估跑团进度、场景耗时均衡度与单幕超时风险的诊断快照。
/// 【设计模式】：分析报告值对象。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public struct SessionPacingDiagnostic: Sendable, Equatable {
    public enum Severity: String, Sendable, Equatable {
        case balanced
        case advisory
        case warning

        public var badgeLabel: String {
            switch self {
            case .balanced: return "节奏稳健"
            case .advisory: return "节奏提示"
            case .warning: return "节奏预警"
            }
        }

        public var accentHex: String {
            switch self {
            case .balanced: return "#56B497"
            case .advisory: return "#E5C17B"
            case .warning: return "#DF7435"
            }
        }
    }

    public let severity: Severity
    public let elapsedMinutes: Int
    public let targetDurationMinutes: Int
    public let remainingMinutes: Int
    public let activeSceneMinutes: Int
    public let combatShareRatio: Double
    public let headlines: [String]
    public let recommendation: String

    public init(
        severity: Severity,
        elapsedMinutes: Int,
        targetDurationMinutes: Int,
        remainingMinutes: Int,
        activeSceneMinutes: Int,
        combatShareRatio: Double,
        headlines: [String],
        recommendation: String
    ) {
        self.severity = severity
        self.elapsedMinutes = elapsedMinutes
        self.targetDurationMinutes = targetDurationMinutes
        self.remainingMinutes = remainingMinutes
        self.activeSceneMinutes = activeSceneMinutes
        self.combatShareRatio = combatShareRatio
        self.headlines = headlines
        self.recommendation = recommendation
    }
}

/// 【职责说明】：负责将选定模板幂等注入 Session，并实时剖析开团节奏与剩余时间分布的领域引擎。
/// 【设计模式】：无状态领域服务。
/// 【设计原则】：遵循单一职责原则 (SRP)。
public enum SessionPacingAndTemplateEngine {

    /// 【业务意图】：将多幕剧本模板的场景序列与议程清单注入指定 `SessionLog`（自动按标题去重）。
    public static func applyTemplate(
        _ template: SessionBlueprintTemplate,
        to session: SessionLog,
        replaceExistingScenes: Bool = false,
        at now: Date = Date()
    ) -> SessionLog {
        var updated = session

        if replaceExistingScenes {
            updated.runtimeProfile.scenes = []
            updated.runtimeProfile.activeSceneId = nil
        }

        var existingSceneTitles = Set(updated.runtimeProfile.scenes.map { $0.title.trimmingCharacters(in: .whitespacesAndNewlines) })
        for bp in template.scenes where !existingSceneTitles.contains(bp.title) {
            existingSceneTitles.insert(bp.title)
            let scene = SessionSceneEntry(
                orderIndex: updated.runtimeProfile.scenes.count,
                title: bp.title,
                atmosphereNote: bp.atmosphereNote,
                moodTag: bp.mood,
                gmCueNote: "\(bp.gmCueNote)（参考时长 \(bp.suggestedMinutes) 分）"
            )
            updated.runtimeProfile.scenes.append(scene)
        }

        var existingAgendaTitles = Set(updated.runtimeProfile.agendaItems.map { $0.title.trimmingCharacters(in: .whitespacesAndNewlines) })
        for item in template.agendaTitles where !existingAgendaTitles.contains(item.title) {
            existingAgendaTitles.insert(item.title)
            updated.runtimeProfile.agendaItems.append(
                SessionAgendaItem(
                    title: item.title,
                    categoryLabel: item.category,
                    priorityScore: item.priority,
                    detail: item.detail
                )
            )
        }

        if updated.durationMinutes == 0 {
            updated.durationMinutes = template.recommendedDurationMinutes
        }
        updated.updatedAt = now
        return updated
    }

    /// 【业务意图】：根据当前已运行时间、各场景基调耗时分布与待办议程剩余量，输出实时节奏诊断。
    public static func analyzePacing(
        for session: SessionLog,
        targetDurationMinutes: Int = 180,
        at now: Date = Date()
    ) -> SessionPacingDiagnostic {
        let totalSecs = SessionTimingAndSceneEngine.elapsedSeconds(for: session, at: now)
        let elapsedMins = totalSecs / 60
        let safeTarget = max(30, targetDurationMinutes)
        let remainingMins = max(0, safeTarget - elapsedMins)

        let activeScene = session.runtimeProfile.activeScene
        let activeSceneMins = activeScene.map { $0.elapsedSeconds(asOf: now) / 60 } ?? 0

        let breakdown = SessionTimingAndSceneEngine.sceneBreakdown(for: session, at: now)
        let totalSceneSecs = max(1, breakdown.reduce(0) { $0 + $1.seconds })
        let combatSecs = breakdown
            .filter { $0.scene.moodTag == .combat }
            .reduce(0) { $0 + $1.seconds }
        let combatRatio = Double(combatSecs) / Double(totalSceneSecs)

        var headlines: [String] = []
        var severity: SessionPacingDiagnostic.Severity = .balanced

        if elapsedMins > safeTarget {
            severity = .warning
            headlines.append("总耗时已超出预设 \(elapsedMins - safeTarget) 分钟，建议尽快切入收束幕")
        } else if remainingMins <= 25 && session.runtimeProfile.scenes.contains(where: { $0.status == .queued }) {
            severity = .warning
            headlines.append("距离预设收团仅余 \(remainingMins) 分钟，仍有未上演幕次")
        }

        if activeSceneMins >= 60 {
            if severity == .balanced { severity = .advisory }
            headlines.append("当前场景「\(activeScene?.title ?? "未命名")」已持续 \(activeSceneMins) 分钟")
        }

        if totalSceneSecs > 600 && combatRatio > 0.65 {
            if severity == .balanced { severity = .advisory }
            headlines.append("本场战斗密度偏高（占 \(Int(combatRatio * 100))%），可穿插短休或角色互动")
        }

        if !session.runtimeProfile.unresolvedAbsenceHooks.isEmpty {
            headlines.append("仍有 \(session.runtimeProfile.unresolvedAbsenceHooks.count) 条缺席悬念待回应")
        }

        let uncompletedAgenda = session.runtimeProfile.agendaItems.filter { !$0.isCompleted }.count
        let recommendation: String
        if headlines.isEmpty {
            recommendation = uncompletedAgenda > 0
                ? "节奏从容平稳，后续还剩 \(uncompletedAgenda) 项议程可依序推进。"
                : "核心议程均已完结，可根据桌台气氛自然收束并生成玩家手卡。"
            headlines.append("各幕次衔接均衡，时间充裕")
        } else if severity == .warning {
            recommendation = "建议立即投放一条直通高潮或收尾悬念的线索，并预留 10 分钟在收团台汇总玩家手卡。"
        } else {
            recommendation = "适时抛出次级转折或切换幕次，保持玩家注意力新鲜度。"
        }

        return SessionPacingDiagnostic(
            severity: severity,
            elapsedMinutes: elapsedMins,
            targetDurationMinutes: safeTarget,
            remainingMinutes: remainingMins,
            activeSceneMinutes: activeSceneMins,
            combatShareRatio: combatRatio,
            headlines: headlines,
            recommendation: recommendation
        )
    }
}
