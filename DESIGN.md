# DESIGN.md — 「星图羊皮纸 · Arcane Atlas」设计语言规范

## 1. 美学基调与核心母题
- **意象锚点**：烛光 × 陈年羊皮纸 × 精密黄铜星盘 × 深墨星象图。
- **拒绝平庸红线**：全应用禁止裸用未深度定制的 iOS 原生默认外观（如原生列表分组底板、系统标准圆角表单框、系统默认 `.alert` 弹窗与原生底部 TabBar）。
- **视觉母题**：
  - **多面骰（Polyhedral Dice）**：`d4 / d6 / d8 / d10 / d12 / d20` 几何棱面作为引导流、空状态、品牌标识的核心图形。
  - **黄铜星盘与等高线（Astrolabe & Contours）**：全部通过 SwiftUI `Canvas` 实时数学绘制，无需静态位图素材即可在任何分辨率保持锐利。
  - **火漆印记（Wax Seal）**：锯齿有机轮廓印章用于团务封卷状态、GM 秘密遮蔽与破坏性删除确认警告。

---

## 2. 抽象主题工厂与双主题色板

通过 `IArcaneThemeFactory` 协议提供两套严格对仗的产品族，由 `ArcaneThemeManager` 在运行时无闪烁切换：

### 2.1 深墨星图（夜幕模式 · `MidnightAtlasThemeFactory`，默认）
| 语义令牌 | 色值 | 用途 |
| :--- | :--- | :--- |
| `canvasBackground` | `#0E1628` | 主画布深墨夜幕底色 |
| `cardSurface` | `#141F36` | 战役卡片与卷宗主体表面 |
| `cardElevatedSurface` | `#1C2B47` | 浮层、撤销条、轻提示高亮面板 |
| `inputSlotBackground` | `#0B1220` | 凹槽输入框与属性徽章内嵌底色 |
| `primaryText` | `#F4EBD7` | 羊皮纸象牙白主标题与正文 |
| `secondaryText` | `#B5BBD0` | 雾银蓝次级说明文字 |
| `brassPrimary` | `#C89B54` | 主动作黄铜金、装饰分割线 |
| `brassBrightHighlight` | `#E5C17B` | 聚焦态高光边线、星点与活跃态主文字 |
| `candleAccent` | `#DF7435` | 烛橙暖晕、示例标识与警示重点 |
| `waxSealCrimson` | `#D95F4D` | 朱砂火漆印记、危急血量、删除确认 |
| `emeraldSuccess` | `#56B497` | 活跃开团徽章、治疗与成功轻提示 |

### 2.2 烛光羊皮纸（昼卷模式 · `CandlelightParchmentThemeFactory`）
| 语义令牌 | 色值 | 用途 |
| :--- | :--- | :--- |
| `canvasBackground` | `#EDE0C6` | 温暖米白羊皮纸底卷 |
| `cardSurface` | `#F8F1E3` | 亮米白手抄纸卡表面 |
| `cardElevatedSurface` | `#F5ECD9` | 浮层与次级按钮表面 |
| `inputSlotBackground` | `#DECBA6 (55%)` | 凹陷羊皮纸写字槽 |
| `primaryText` | `#231B14` | 深乌贼墨主笔迹 |
| `secondaryText` | `#5B4A38` | 温润褐墨辅文 |
| `brassBorderStroke` | `#8E6930` | 古铜压边描线 |
| `waxSealCrimson` | `#B54434` | 深朱砂火漆印章 |

---

## 3. 排版与字阶系统 (`ArcaneTypography`)

- **标题字体（手抄本衬线体）**：`Font.system(..., design: .serif)`
  - `displayHero`: 30pt Bold（Onboarding 叙事大标题）
  - `pageTitle`: 23pt Bold（导航页头与详情卷首标题）
  - `sectionHeader`: 17pt Semibold（区块标题，左侧固定配 3pt 黄铜竖条）
  - `cardTitle`: 16pt Semibold（列表与战役卡片标题）
- **正文与符文标签**：
  - `bodyNarrative`: 15pt Regular（长文梗概与日志正文）
  - `captionNote`: 13pt Regular（辅助说明、副标题）
  - `microRune`: 11pt Semibold Rounded（胶囊标签、状态微章）
- **等宽数值体系（`.monospacedDigit()`）**：
  - `numericLarge` (24pt) / `numericMedium` (17pt) / `numericSmall` (13pt)，确保 HP 增减与属性调节时数字绝对不发生水平抖动。

---

## 4. Metal 着色器与视觉装饰器 (`ArcaneAtlasShaders.metal` + `ArcaneVisualDecorators.swift`)

| 着色器 / 装饰器 | 视觉机理 | 应用范围 |
| :--- | :--- | :--- |
| `parchmentGrainEffect` / `ParchmentGrainDecorator` | 融合高频微粒噪点、纤维斑块、横向手抄纸纹与四角陈化暗角 | 全屏底景与 `ArcaneCard` 表面 |
| `candlelightAuraEffect` / `CandlelightGlowDecorator` | 以顶部为火源的指数衰减烛橙暖晕与双频呼吸微闪 | 活跃战役卡、空状态卡、火漆确认框 |
| `brassSheenEffect` | 金属拉丝纹路配合周期性斜向高光扫光 | 黄铜关键徽章与高光饰件 |
| `starlightTwinkleEffect` | 网格化伪随机星点按错峰频率产生夜幕闪烁 | 夜幕模式底景星尘增强 |
| `BrassFiligreeBorderDecorator` | 双层嵌套圆角细线 + 四角精密黄铜直角饰角 | 全部卡片容器 |

---

## 5. 自定义控件清单 (`LoomTable/design_system/components/`)

1. `ArcaneButton`：4 种变体（`brassPrimary` / `parchmentSecondary` / `ghostOutline` / `crimsonDestructive`），带 `scaleEffect(0.97)` 机械弹簧阻尼。
2. `ArcaneCard`：集成纸纹、可选等高线、可选烛光暖晕与黄铜四角饰角。
3. `ArcaneTextField` / `ArcaneTextEditor`：完全屏蔽系统默认边框，凹槽底色 + 聚焦点亮黄铜外框 + 一键清空。
4. `ArcaneSegmentedControl`：使用 `matchedGeometryEffect` 的滑动黄铜滑块。
5. `ArcaneChipTag`：胶囊形符文筛选/状态标签。
6. `ArcaneStepper`：圆形黄铜拨轮步进器。
7. `ArcaneToggleRow`：自定义金属拨珠开关。
8. `ArcaneListRow`：左侧 `ArcaneSigilCanvas` + 中间文本 + 右侧状态插槽。
9. `ArcaneStatBadge`：规则自适应属性方格（突出主属性高亮）。
10. `ArcaneHealthBar`：四等分刻度 + 血量三段变色（翡翠→烛橙→朱砂）+ 护盾层。
11. `ArcaneEmptyState`：星盘罗盘 + 多面骰矢量组合插画空状态引导。
12. `ArcaneTopBar` / `ArcaneTabBar` / `ArcaneUndoBar` / `ArcaneToastBanner` / `ArcaneConfirmDialog`：全套非标导航框架与火漆弹窗。

---

## 6. 多感官物理质感映射 (`sensory_engine`)

| 感官策略 | 触觉特征 | 程序化声学合成 | 触发时机 |
| :--- | :--- | :--- | :--- |
| `brassLatch` | 高锐度短脉冲 (`sharpness 0.85`) | 880Hz + 1760Hz 极短铜扣轻弹 | Tab 切换、HP 微调、主题切换、选项点击 |
| `parchmentTurn` | 柔和低锐度脉冲 (`sharpness 0.25`) | 68% 滤波粉红噪 + 320Hz 柔和擦响 | 引导翻页、打开详情、修改保存 |
| `waxSealStamp` | 厚重双脉冲 (`intensity 0.90 + 0.45`) | 148Hz 低沉双响落印 | 状态封卷、打开删除警示、验证报错 |
| `diceClatter` | 错峰双次清脆敲击 | 520Hz + 780Hz 混合木质敲击 | 一键装载示例战役 |
| `quillStroke` | 轻灵点触 (`intensity 0.48`) | 660Hz + 990Hz 清澈铜铃泛音 | 创建战役、角色、团务日志 |
| `arcaneRewind` | 等幅双脉冲回溯 | 440Hz -> 660Hz 时光回响 | Command 撤销 / 重做 |
