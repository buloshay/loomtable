# 织局 · LoomTable

> **桌面角色扮演游戏（TTRPG）的战役创作台与开团指挥台**  
> iOS 原生应用（SwiftUI + SwiftData + Metal + CoreHaptics + AVAudioEngine + ActivityKit + WidgetKit + AppIntents · iOS 17+ · 零第三方依赖）

---

## 一、产品定位与核心特性

「织局 LoomTable」面向主持人（GM/守秘人/地下城主）与玩家（PL）双角色，提供规则系统无关（Rule-Agnostic）的跨流派战役创作与桌台辅助体验，原生适配奇幻 d20、秘境调查 d100、叙事五象及任意自订规则。

### 第 1 步（工程地基）已落地能力
1. **星图羊皮纸非标设计系统（Arcane Atlas）**：双主题抽象工厂（深墨星图夜幕 / 烛光羊皮纸昼卷）、4 个 Metal 表面/光影着色器、6 套程序化 Canvas 矢量母题、12+ 成套定制控件，零系统裸外观控件。
2. **全量领域模型与 SwiftData 持久化**：覆盖 Campaign、SessionLog、Character、NPC、Location、Quest、Item、Faction、DiceRoll、CombatEncounter、CombatantEntry、ChronicleEvent、WikiVisitRecord 等持久化 `@Model` 实体。
3. **沉浸式 4 幕 Onboarding**：状态机驱动的星盘罗盘旋转故事流，支持首局设定与一键预载原创示例战役。
4. **战役管理工作台**：搜索、阶段过滤、排序策略、生命周期状态流转、级联删除与可撤销恢复。
5. **角色阁完整 CRUD**：支持规则切换自动重塑属性模板、实时战斗 HP 加减与长休恢复（均走 Command 可撤销栈）。
6. **团务日志基础**：支持在战役内录入分幕日志、参团角色点名、状态推演与 GM 火漆密注揭封开关。
7. **原创示例战役一键装载**：100% 原创世界观《雾港星钟 · 潮汐密约》。

### 第 2 步（角色卡构建工作台 + 角色阁深化 + 战役关联闭环）已落地能力
8. **8 步式角色构建工作台（`CharacterBuilderWorkbenchView`）**：
   - **16 套全原创职业成长蓝图（`ArchetypeCatalog`）**、**12 套血统与 14 套社会背景**；
   - **三方案属性锻造引擎（`AttributeGenerationStrategy`）**（27 点点购、标准数组、4d6 去最低/3d6 随机）；
   - **技能/豁免/被动感知与 30 项专长先决引擎**、**142 件原创装备目录**、**125 道原创法术与施法引擎**；
   - **短休/长休与 1~20 级升级向导**、**程序化纹章工坊与 6 大文化名称随机器**。
9. **角色阁深化与全景导出**：五维过滤、2~3 名角色横评对比（`CharacterComparisonView`）、单页综合角色卷 2x PNG 长图导出。
10. **战役关联闭环**：GM 视角小队指挥汇总看板、角色阁多选批量导入战役与可撤销退回常备库。

### 第 3 步（奥术骰子引擎 + 先攻战斗追踪指挥台）已落地能力
11. **奥术物理多面骰引擎（`features/dice/` + `core/domain/services/dice/`）**：
    - 全语法递归下降 AST 解析器（`StandardDiceExpressionEvaluator`），双模式概率分布图（`DiceProbabilityEngine` + `DiceProbabilityChartCanvas`），自研 120Hz 2D 刚体物理桌面（`DicePhysicsWorld` + `PhysicsDiceArenaCanvas`）及 6 种材质声学冲量合成，22 套预设与修正值溯源回放。
12. **先攻战斗追踪指挥台（`features/combat/` + `core/domain/services/combat/`）**：
    - 5 态可撤销状态机、44 种原创生物模板 + 24 种原创条件目录、抗性/免疫/弱点/临时 HP/专注检定/死亡豁免自动结算、GM 与玩家双视图及战斗回顾写入编年。

### 第 4 步（战役设定集 Wiki + 星图关系网 + 编年史时间线）已落地能力
13. **五类设定集 Wiki 深度条目（`features/wiki/` + `WikiDeepModels`）**：NPC、地点（含 Step 6 `LocationMapEmbedContract`）、任务（6 态状态机 + 多阶段分支 + 线索板）、物品（流转交接直达角色行囊）与派系（PC ↔ 派系声望矩阵）。
14. **双向链接与「星图关系网」**：`[[条目名]]` 自动正反向索引与自研交互式力导向星图（Tarjan SCC 有向环高亮）。
15. **编年史时间线与自定义历法**：含《雾港星钟海历》12 月 + 双月相实时绘制、缩尺标尺与「上次发生了什么」前情回顾。
16. **全站检索、GM 备团工坊与羊皮纸长图导出**：跨 8 类实体的加权检索、自动备团清单推导（`GMPrepChecklistGenerator`）与原创剧情钩子生成器。

### 第 5 步（当前交付 · 团务深化：Session 运行时 + Live Activity 灵动岛 + Widget 小组件矩阵 + App Intents）新增真实能力
17. **Session 运行时引擎与开团/收团双指挥台（`features/sessions/` + `core/domain/services/session/`）**：
    - **5 态运行时状态机（`SessionRuntimeStateMachine`）**：强约束流转 `筹备中 (preparing) → 进行中 (running) ⇄ 中场暂停 (paused) → 收团复盘 (concluded) → 火漆归档 (archived)`，全动作经 `MutateSessionRuntimeCommand` 入撤销栈并同步映射至 `SessionPhase`；
    - **多段精准计时与黄铜星钟表盘（`BrassSessionChronometerCanvas`）**：支持跨多段暂停/继续无漂移累加时长，收团时自动精确回写 `durationMinutes`；
    - **轻量场景序列与切幕打点**：内置 5 套原创多幕跑团剧本模板（`SessionBlueprintCatalog` + `SessionAgendaTemplateSheet`）与实时节奏剖析器（`SessionPacingAnalyzer`），切幕自动闭合上一幕分段、开启当前幕分段并写入时间线标记，同时通过 `SessionSceneMapHook` 为 Step 6 剧场模式预留嵌入地图接入点；
    - **出席追踪与缺席悬念**：覆盖 PC 与 NPC 点名，PC 缺席自动生成上下文挂钩的悬念钩子并支持一键写入 `cliffhanger`；
    - **开团台（`SessionConsoleView`）**：单屏集成倒计时/正计时星钟、场景快速切幕条、一键消费 `GMPrepChecklistGenerator` 与 `SessionAgendaInsertionService` 议程、时间线实时笔记（支持 `[[双向链接]]` 与 GM 私密隔离）、快速掷骰及战斗追踪入口；
    - **收团台与玩家手卡（`SessionWrapUpView` + `SessionPlayerHandoutExportView` + `SessionHandoutCustomizationPanels`）**：自动汇总本场掷骰（含大成功/大失败）、战斗遭遇、Wiki 变动与编年大事，一键回写公开战报，支持逐条编辑与一键复制脱敏群聊文本、导出 2x 羊皮纸长图版「玩家手卡」（严格剥离 GM 密注），并提供 GM 私记火漆保险库封存。
18. **Live Activity 灵动岛实时团务（`LoomTableSessionActivityAttributes` + `LoomTableSessionLiveActivity` + `LiveActivitySessionManager`）**：
    - 支持 **开团时钟模式**（实时计时/暂停指示、当前场景名、灵动岛展开态显示在席人数与下一待办议程进度条）与 **战斗先攻模式**（当前轮次、行动者姓名/阵营/HP、下一顺位与回合倒计时）双视图无缝切换；
    - 完整覆盖开始、更新、战斗切换、结束与过期自动清理（`pruneStaleActivities`），`InMemoryLiveActivityController` 与 `ActivityKitLiveActivityController` 严格遵循 LSP。
19. **WidgetKit 小组件矩阵与 App Group 共享容器（`LoomTableShared/` + `LoomTableWidgets/`）**：
    - 通过 `SharedAtlasGroupConfig`（`group.com.loomtable.atlas.shared`，无签名测试环境自动降级至应用沙盒子目录）与 `SharedWidgetSnapshotStore` 向扩展靶提供原子投影快照与共享 SwiftData 存储；
    - **「下次团聚」（`NextGatheringWidget`）**：Small / Medium / Large / 锁屏矩形，实时呈递战役名、距下次团期倒计时或开团进行耗时、以及 GM 筹备完成度；
    - **「战役脉搏」（`CampaignPulseWidget`）**：Small / Medium / Large，呈递进行中任务数、未解悬念、历法双月与最新编年大事；
    - **「命运骰子」（`FateDiceWidget`）**：Small / Medium 交互式小组件，内嵌 `RollFateDieWidgetIntent` / `CycleFatePresetWidgetIntent` 实现桌面一键投掷并推入 `PendingWidgetDiceRoll` 队列于主 App 唤醒时自动落库（支持在 `WidgetCompanionConfigSheet` 内实时画廊预览并自定义 4 个骰式槽位）；
    - **「角色速览」（`CharacterGlanceWidget`）**：Small / Medium + 锁屏圆形/矩形/行内全 5 形态，展示 HP/AC、法术晶槽余量与当前条件；
    - **全量深链路由契约（`LoomTableDeepLink`）**：9 类 `loomtable://` URL 直达对应开团台、收团台、备团工坊、编年史、骰盘、战斗或角色详情。
20. **App Intents 与 Siri 快捷指令（`LoomTableAppIntents` + `LoomTableAppShortcutsProvider`）**：
    - 落地「掷骰 `<表达式>`」「控制开团状态（开始/暂停/结束）」「记入编年史 `<事件>`」「查看备团清单」四组捷径，配套星图羊皮纸摘要卡片（`ArcaneIntentResultSnippetView`）与 Shortcuts App 中文 Siri 短语。

---

## 二、目录分层与工程宪章落地

严格遵循 `/Users/xia/mobile_project/AGENTS.md` 四层隔离架构与双 Target 共享设计：

```text
loomtable/
├── LoomTableShared/               # 主 App 与 WidgetKit Extension 双向共享契约层
│   ├── SharedAtlasGroupStorage.swift      # App Group 容器路径解析与 JSON 原子读写
│   ├── LoomTableActivityAttributes.swift  # ActivityKit 灵动岛属性与双视图载荷
│   ├── WidgetSnapshotModels.swift         # 4 款小组件快照 DTO 与离线骰队列
│   ├── DeepLinkContract.swift             # 9 条 loomtable:// 深链序列化与解析
│   ├── SharedDiceQuickEvaluator.swift     # 零依赖轻量骰式求值器
│   ├── ArcaneWidgetDesignTokens.swift     # 小尺寸星图羊皮纸令牌与背景画布
│   ├── WidgetVisualComponents.swift       # 星盘倒计时环、双月相徽章、盾徽生命环
│   └── WidgetInteractiveIntents.swift     # 桌面交互式命运骰子 AppIntent
├── LoomTableWidgets/              # WidgetKit + Live Activity Extension Target
│   ├── LoomTableWidgetsBundle.swift
│   ├── LoomTableSessionLiveActivity.swift
│   ├── NextGatheringWidget.swift
│   ├── CampaignPulseWidget.swift
│   ├── FateDiceWidget.swift
│   ├── CharacterGlanceWidget.swift
│   └── Resources/ (Info.plist, LoomTableWidgets.entitlements)
└── LoomTable/
    ├── core/
    │   ├── content/               # 100% 原创内容库
    │   ├── domain/
    │   │   ├── models/            # 含 SessionRuntimeModels 等全量领域实体
    │   │   ├── services/          # 含 session/（计时、场景、出席、议程、节奏剖析、纪要手卡、快照投影）
    │   │   ├── strategies/        # IRulesetStrategy + 排序策略
    │   │   ├── states/            # 战役/团务/运行时/引导状态机
    │   │   └── repositories/      # ISP 细粒度仓储协议
    │   ├── persistence/           # 14 个 SwiftData @Model（支持 App Group 共享容器）与无损 Mapper
    │   ├── services/live/         # LiveActivitySessionManager + WidgetAndLiveActivitySyncObserver
    │   ├── intents/               # LoomTableAppIntents + LoomTableAppShortcutsProvider
    │   ├── commands/              # CommandHistoryManager + 全套可撤销命令
    │   ├── events/                # DomainEventBus
    │   ├── routing/               # AppRouter + AtlasModuleRegistry
    │   └── di/                    # AppContainer
    ├── design_system/             # tokens / factory / canvas / decorators / components
    ├── sensory_engine/            # CoreHaptics + AVAudioEngine 纯数学合成 + Observer
    └── features/                  # onboarding / campaigns / characters / dice / combat / wiki / chronicle / sessions / shell
```

### 六大设计模式落地点索引
| 设计模式 | 落地位置 | 核心职责 |
| :--- | :--- | :--- |
| **抽象工厂 (Abstract Factory)** | `IArcaneThemeFactory`、`MidnightAtlasThemeFactory`、`CandlelightParchmentThemeFactory` | 统一生产深墨夜幕 / 烛光羊皮纸整套色彩、边线与着色器令牌家族 |
| **策略模式 (Strategy)** | `IRulesetStrategy`、三方案属性生成、`ISensoryProfileStrategy` | 规则修正值演算、列表排序以及 19 种材质震动/声波参数注入 |
| **状态模式 (State)** | `ICampaignLifecycleState`、`ISessionLifecycleState`、`ISessionRuntimeState`、`CombatStateFactory`、`QuestLifecycleStateMachine` | 消除深层分支判断，强约束状态合法跃迁与界面动作标签 |
| **观察者模式 (Observer)** | `DomainEventBus`、`SensoryDomainEventObserver`、`WidgetAndLiveActivitySyncObserver` | 领域事件自动触发界面局部刷新、多感官反馈及桌面小组件/灵动岛同步 |
| **装饰器模式 (Decorator)** | `ParchmentGrainDecorator`、`BrassFiligreeBorderDecorator`、`CandlelightGlowDecorator` | 通过 ViewModifier 链式叠加纸纹着色器、黄铜角标与暖晕 |
| **命令模式 (Command)** | `IUndoableCommand`、`CommandHistoryManager`、`MutateSessionRuntimeCommand`、`IngestPendingWidgetRollsCommand` 等 | 全操作支持撤销/重做，备忘录快照无损还原 |

---

## 三、全项目总体路线图

- **Step 1（基座）**：工程脚手架、星图羊皮纸设计系统、领域模型与 SwiftData 持久化、多感官合成引擎。
- **Step 2（角色工作台）**：16 套职业成长蓝图、属性生成三方案、专长/装备/法术目录、短长休与升级、纹章工坊与长图导出。
- **Step 3（桌台双引擎）**：全语法骰子解析、双模式概率分布图、自研 2D 刚体物理骰盘、5 态先攻战斗追踪台与 44 种生物模板。
- **Step 4（设定集 Wiki 与编年史）**：五类 Wiki 深度条目、`[[双向链接]]`、星图关系网、编年史历法、GM 备团工坊与羊皮纸导出。
- **Step 5（当前交付 · 团务深化与桌面生态）**：Session 运行时与开团/收团双台、ActivityKit 灵动岛双视图、4 款多尺寸 WidgetKit 小组件矩阵、4 组 App Intents / Siri 快捷指令。
- **Step 6（世界交互地图与剧场模式）**：基于 `Location.mapCoordinateX/Y`、`LocationMapEmbedContract` 与 `SessionSceneMapHook` 的手绘星图多图层缩放钉点、迷雾系统与心智地图/战斗网格剧场模式。
- **Step 7（生态与同步）**：CloudKit 私有/共享库同步、Markdown/PDF 整卷宗导出、StoreKit 2 赞助解锁体系。

---

## 四、后续步骤标准化接入点与契约规范

### 1. Step 5 团务运行时与桌面生态契约（已交付）
- **Shared App Group & SwiftData 共享容器**：通过 `SharedAtlasGroupConfig`（`group.com.loomtable.atlas.shared`）与 `SharedWidgetSnapshotStore` 共享数据库及小组件投影快照。
- **模块注册表已激活**：`ModuleRegistry.swift` 中 `ext.session_live` 为 `.activeInStep1`，由 `WidgetAndLiveActivitySyncObserver` 自动维护 `WidgetCenter` 与 `ActivityKit` 同步。
- **深链路由表（`LoomTableDeepLink`）**：
  - `loomtable://session/console/<sessionId>?campaignId=<uuid>` → 开团指挥台
  - `loomtable://session/detail/<sessionId>?campaignId=<uuid>` → 团务卷宗详情
  - `loomtable://session/wrapup/<sessionId>?campaignId=<uuid>` → 收团结算台
  - `loomtable://campaign/<campaignId>` → 战役详情指挥台
  - `loomtable://gmprep/<campaignId>` → GM 备团工坊
  - `loomtable://chronicle/<campaignId>` → 编年史时间线
  - `loomtable://dice/roll?expr=<expr>&label=<label>&campaignId=<uuid>` → 预填骰子盘
  - `loomtable://combat/<encounterId>` → 先攻战斗追踪台
  - `loomtable://character/<characterId>` → 角色详情卡

### 2. 世界交互地图与剧场模式（Step 6 标准化接入契约）
- **地点与场景双端字段契约**：
  - `Location` 提供 `mapCoordinateX: Double?`、`mapCoordinateY: Double?`、`mapLayerKey: String`、`isExplored: Bool` 与 `wikiProfile.mapEmbedContract: LocationMapEmbedContract`（网格类型、每格米数与剧场背景风格）；
  - `SessionSceneEntry` 已内置 `mapEmbedHook: SessionSceneMapHook`（`linkedLocationId`、`mapLayerKey`、`theaterBackdropStyle`、`gridTypeRaw`、`gridScaleMeters`、`isTheaterMapLinked`），开团台 `SessionConsoleView` 当前场景聚光灯卡片已预留「嵌入地图 / 剧场模式接入点」槽位（`sessionConsole.mapHookSlot`），Step 6 可直接从该槽位切入交互世界地图画布或剧场战术网格。
- **视觉底座与灵动岛拓展**：直接扩展 `ContourMapCanvas`、`StarMapCanvas` 与 `ConstellationGraphCanvas` 的坐标变换图层；`LoomTableSessionActivityAttributes.ContentState` 可平滑新增剧场区域/坐标指示字段联动灵动岛。

### 3. CloudKit 同步、Markdown/PDF 导出与商业化（Step 7）
- **Schema 兼容性**：`AtlasSwiftDataModels.swift` 内全部 14 个 `@Model`（含 Step 5 新增 `SessionLogRecord.runtimeProfileData`）均已赋默认值，嵌套结构经 `PersistenceJSONCodec` 编码为 `Data`，可直接对接 `ModelConfiguration(..., cloudKitDatabase: .automatic)`。

---

## 五、本地构建与全量验证

```bash
# 1. 使用 XcodeGen 重新生成双 Target 工程
cd /Users/xia/mobile_project/loomtable && xcodegen generate

# 2. 全量编译（主 App + LoomTableWidgets Extension）
cd /Users/xia/mobile_project/loomtable && xcodebuild build \
  -project LoomTable.xcodeproj \
  -scheme LoomTable \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  CODE_SIGNING_ALLOWED=NO

# 3. 全量运行单元测试 + UI 端到端测试
cd /Users/xia/mobile_project/loomtable && xcodebuild test \
  -project LoomTable.xcodeproj \
  -scheme LoomTable \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  CODE_SIGNING_ALLOWED=NO
```
