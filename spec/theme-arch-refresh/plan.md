# Implementation Plan: 主题、设计系统与个性化设置升级

**Input**: Feature specification from `spec/theme-arch-refresh/spec.md`

## Summary

本次改造在现有 HarmonyOS Stage / ArkTS + ArkUI V2 单页壳层架构上，以“主题与设置基础设施升级”为主线，不引入 MVVM 目录迁移或第三方设计系统。核心做法：

1. 将 `common/Theme.ets` 升级为带完整浅色/深色配对的 `ThemeSpec` 注册表，并新增强调色解析、可读性保障与背景预设模块。
2. 新增密度/字阶/间距/圆角/动效的视觉令牌模块，以及纯函数的表面/材质计算模块，修复 `surface*()` 忽略 `custom`/`wall` 主题、发光开关持久化不一致、代理地址未序列化等缺陷。
3. 建立 `model/SettingSchema.ets` 作为设置项单一权威定义源，覆盖默认值、校验、分组、标签、当前值摘要、搜索索引、重置范围与可移植导出字段；`SettingsCodec` 改为消费该定义并增加 schema v2 迁移与便携配置导入导出。
4. 新增共享 UI 原语（卡片、分组标题、设置行、页面标题、空态），供设置中心、设置子页与相关页面复用，消除重复样式。
5. 在现有设置中心内扩展强调色、背景预设、外观模式（跟随系统/浅色/深色）、密度/行高/减弱动效/触感、布局预设与首页/导航/快捷入口排序显隐、设置搜索、配置备份恢复；保持现有三标签外观页与子页路由兼容。

## Technical Context

**Language/Version**: ArkTS / ArkUI（HarmonyOS 26.0.0 / API 26），Stage 模型，单 HAP `entry` 模块  
**Primary Dependencies**: 现有系统 Kit（`@kit.ArkData`、`@kit.ArkUI`、`@kit.NetworkKit`、`@kit.CoreFileKit`、`@kit.MediaLibraryKit`、`@kit.SensorServiceKit`、`@kit.BasicServicesKit` 等）与 `@ohos/lottie`、`@pura/spinkit`；本次原则上不新增第三方依赖  
**State Management**: 延续项目现有 State Management V2（`@ComponentV2` + `@ObservedV2`/`@Trace` 单例 `AppStore`），不做 V1/V2 或 MVVM 迁移  
**Storage**: `@kit.ArkData` preferences（`matchday`/`settings`）保留；设置 schema 升级到 v2 并兼容旧键；配置备份采用本地剪贴板/文本  
**Testing**: Hypium 本地纯逻辑单测（`entry/src/test/LocalUnit.test.ets`、`List.test.ets`）+ `arkts_check` + `devecocli build` + 真机 UI 回归  
**Target Platform**: HarmonyOS 手机、折叠屏、平板与宽屏设备  
**Project Type**: 移动应用（Stage 模型，单模块 ArkUI 应用）  
**Performance Goals**: 主题/强调色/背景/密度切换在 1 秒内完成界面刷新；调色板与表面计算按配置缓存；不引入明显启动与列表滑动退化  
**Constraints**: 单轮迭代交付；兼容旧版设置与现有用户数据；不扩展数据源、联网抓取、feed、ICS、通知/实况窗链路；不破坏离线优先能力  
**Scale/Scope**: 约 73 个既有 `.ets` 文件；新增/调整集中在 `common/`、`model/`、`view/settings/`、`SettingsPage`、`ProfilePage`、`Index`、`Store` 与少量视图；新增约 6-9 个 `.ets` 文件与 1 个共享组件文件组

## Project Structure

### Documentation (this feature)

```text
spec/theme-arch-refresh/
├── spec.md              # 需求规格
├── plan.md              # 本实现计划
└── tasks.md             # 后续 Phase 3 生成
```

### Source Code (repository root)

```text
D:\lkr\DSH_PROGRAM\FC_tools\harmony-app\
├── entry/src/main/ets/
│   ├── common/
│   │   ├── Theme.ets                 # 升级：McPalette 语义扩展、ThemeSpec 注册表、浅/深配对、强调色解析、可读性保障、别名兼容
│   │   ├── VisualTokens.ets          # 新增：密度/间距/圆角/字阶/行高/行高指标令牌与取值函数
│   │   ├── SurfaceEngine.ets         # 新增：纯函数表面/边缘/毛玻璃/遮罩/效果计算（替换 Store 中 surface* 等逻辑）
│   │   ├── Backgrounds.ets           # 新增：背景预设定义（纯色/渐变/纹理）与解析
│   │   ├── MotionPrefs.ets           # 新增：减弱动效/触感偏好开关、动效时长与曲线辅助（Theme 中动效函数迁入或转发）
│   │   ├── McCard.ets                # 新增：共享卡片表面容器（统一 surface/effect/blur/border/radius/padding）
│   │   ├── McSettingRows.ets         # 新增：共享设置原语（分组/开关/跳转/选择/输入/滑块/页面标题/空态）
│   │   ├── Haptic.ets                # 调整：受触感偏好控制
│   │   └── I18n.ets                  # 调整：补充设置/主题/备份/布局等相关中英文标签访问
│   ├── model/
│   │   ├── SettingSchema.ets         # 新增：设置项/分组/搜索索引/可移植字段/默认值/校验/摘要的单一权威定义
│   │   ├── SettingsCodec.ets         # 重构：消费 SettingSchema，schema v2，序列化/导入导出/分范围重置，修复 proxy/glow 等
│   │   ├── Store.ets                 # 调整：新增/迁移设置字段、解析后的主题/模式/强调色/背景状态、Surface 委托、布局/快捷入口/预设方法、设置搜索
│   │   ├── StoreConfig.ets           # 调整：新增布局预设注册表、快捷入口默认顺序、主题/背景/密度相关 ID 约定
│   │   └── Types.ets                 # 按需补充纯设置模型类型（如导入结果、布局预设接口）
│   ├── view/
│   │   ├── SettingsPage.ets          # 重构：使用共享原语，设置搜索、主题/语言/外观模式/强调色、壁纸/背景预设、材质/密度/可读性/动效、备份入口
│   │   ├── settings/
│   │   │   ├── SettingsDockPage.ets  # 升级为“布局与导航”：布局预设、首页卡片、快捷入口、导航模式/模块顺序
│   │   │   ├── SettingsBackupPage.ets# 新增：配置导出/导入（剪贴板+文本区）与结果反馈
│   │   │   ├── SettingsNotifyPage.ets# 重构：复用 McSettingRows
│   │   │   ├── SettingsLivePage.ets  # 重构：复用 McSettingRows
│   │   │   ├── SettingsNamesPage.ets # 重构：复用 McSettingRows
│   │   │   ├── SettingsDataPage.ets  # 调整：重置范围与备份入口/说明
│   │   │   └── SettingsAboutPage.ets # 按需复用原语
│   │   ├── ProfilePage.ets           # 调整：设置路由支持 backup；搜索定位跳转
│   │   ├── HomePage.ets              # 调整：使用当前密度/令牌与主题表面；首页卡片编辑兼容
│   │   ├── FloatingDock.ets          # 调整：动效/表面/密度/主题响应
│   │   └── [Explore/Fixtures/Standings/TeamData/News/Club/...] # 仅做颜色语义/密度令牌/共享表面替换，避免大面积重构
│   ├── pages/Index.ets               # 调整：外观模式与系统深浅色监听、主题/背景预设渲染、全局动效偏好同步、状态栏/导航适配
│   ├── widget/pages/NextMatchCard.ets# 调整（如时间允许）：读取序列化主题色，协调浅/深色
│   └── entryability/EntryAbility.ets # 按需：恢复字体/主题偏好逻辑保持兼容
└── entry/src/test/
    ├── LocalUnit.test.ets            # 扩展：Theme/SurfaceEngine/SettingSchema/SettingsCodec/Backgrounds/LayoutPresets 单测
    └── List.test.ets                 # 如需注册新测试
```

**Structure Decision**: 沿用项目现有架构（`pages/` 壳层、`view/` 业务视图、`common/` 通用能力、`model/` 状态与模型、`service/` 外部服务），不引入 `viewmodel/` 或 MVVM 目录迁移。新增文件集中放在既有 `common/`、`model/`、`view/settings/` 责任边界内：主题/令牌/表面/背景/动效/共享组件归 `common/`，设置定义与编解码归 `model/`，设置子页归 `view/settings/`。不拆分 `ExplorePage`/`FixturesPage` 等大页面，仅进行主题语义色与密度令牌替换，控制回归风险与单轮交付范围。

## Complexity Tracking

无超出既有架构的复杂度偏离；所有新增职责均落在现有分层边界内，不新增模块或构建目标。

## Research & Decisions

### 官方最佳实践参考

- **Decision**: 视觉与交互参考 HarmonyOS 官方最佳实践中的分层架构设计（`bpta-layered-architecture-design`）、深色模式适配（`bpta-dark-mode-adaptation`）、多设备设置界面（`bpta-multi-settings-application-page`）、应用内主题换肤（`theme-skinning`）以及多设备响应式布局/断点资料。
- **Rationale**: 用户要求参考华为官方优秀案例；这些资料直接覆盖本次的主题配对、设置信息架构、深浅色语义和断点适配方向，且与项目现有 ArkUI V2 架构兼容。
- **Alternatives considered**: 只按现有代码风格做局部修补；或引入外部设计系统。前者无法系统解决主题一致性与设置扩展问题，后者增加依赖与迁移成本，均不采用。

### 主题注册表与浅/深配对

- **Decision**: 将主题标识保留为 `paper/mist/night/sand/fog/custom/wall` 家族，每个内置家族在 `ThemeSpec` 中同时提供 `light` 与 `dark` 两套 `McPalette`；新增 `appearanceMode`（`auto/light/dark`）决定解析哪一套，`autoTheme` 保留为兼容镜像。强调色作为独立解析层叠加到解析后的调色板。
- **Rationale**: 保留用户熟悉主题名称与已存键值；配对调色板能让“跟随系统”对所有主题生效，并修复当前 `autoTheme` 仅切换 `paper/night` 的问题。强调色独立于主题家族，才能支持预设/主队/壁纸取色且不丢失主题表面。
- **Alternatives considered**: 为每个主题拆成独立的 light/dark 主题 ID（需要迁移旧键且主题列表膨胀）；或继续用单一 `night` 主题表示深色（无法满足任意主题跟随系统）。

### 强调色与可读性

- **Decision**: 强调色来源支持 `theme`（跟随主题）、`preset`（固定色板）、`club`（当前主队主色）、`wall`（壁纸取色）。解析时由强调色派生 `accent/accentSoft/navActive/heroBg/onAccent`，并用相对亮度对比度检查自动选择可读前景色；对比度不足时向可读方向微调强调色，失败则回退主题强调色。
- **Rationale**: 既提供个性化，又避免浅色/亮色强调色导致白字不可读；主队色能力复用快照中的球队颜色字段（缺失时安全回退）。
- **Alternatives considered**: 只提供预设色板（个性化不足）；或允许任意强调色不校正（可读性风险）。

### 表面与材质计算解耦

- **Decision**: 新增纯函数 `SurfaceEngine`（输入调色板、毛玻璃级别/强度、卡片透明度、原生/合成模式、背景图与遮罩、密度令牌，输出表面色、柔和表面、强表面、边缘色、效果参数、模糊样式、遮罩透明度）；`AppStore` 仅保存配置并委托计算。所有调用统一使用 `themePalette()` 解析后的调色板，而非直接 `palette(theme)`。
- **Rationale**: 修复 `custom/wall` 主题在 `surface*()` 中退化到 `PAPER` 的缺陷；纯函数可单测，减少 Store 职责膨胀；集中边缘色/表面透明度计算（当前硬编码白色边缘在深色/自定义主题下不一致）。
- **Alternatives considered**: 只在 Store 方法内把 `palette(this.theme)` 替换为 `themePalette()`；改动小但仍无法测试且继续耦合。计划采用提取与修复并行。

### 视觉令牌（密度/字阶/圆角/间距）

- **Decision**: 新增 `VisualTokens`，定义 `compact/standard/comfortable` 三档密度及字号/行高缩放系数，输出卡片内边距、分段间距、列表行高、圆角与字号层级辅助值；设置页、共享组件、设置子页优先使用令牌，核心页面逐步替换硬编码 padding/radius/fontSize。
- **Rationale**: 满足“界面密度/可读性”与“统一圆角/间距/字阶”的要求，并为共享组件提供一致输入；保留现有全局 `fontScale` 机制，新增行高系数 `lineHeightScale`。
- **Alternatives considered**: 在每个视图内乘密度系数（重复且易遗漏）；或直接改系统字体缩放代替密度（只能缩放文字，不能调整间距与行高）。

### 设置单一权威定义与 schema v2

- **Decision**: 新增 `SettingSchema` 描述每个设置项的 key、默认值、类型/值域、分组、页面归属、标签、摘要、是否可移植、是否属于外观/布局重置范围；`SettingsCodec` 的默认值、解析校验、序列化、重置字段和导入导出均消费该定义。新增 `schemaVersion: 2` 的便携配置格式，同时保留旧 JSON 键读取与迁移。
- **Rationale**: 解决当前设置字段在 `AppStore`、`McSettingsTarget`、`applyStoredSettings`、`serializeSettings`、两个重置函数之间重复维护及漂移的问题，并直接修复 `proxy` 未序列化、`glow` 写入 `'1'/'0'` 但按 `'true'` 解析等已知缺陷。
- **Alternatives considered**: 继续手工扩展五处字段列表（新增设置仍易遗漏）；或在 Store 字段上反射生成（ArkTS 严格模式不适合且不可控）。

### 可移植配置备份

- **Decision**: 配置导出/导入采用剪贴板 + 可编辑文本区，载荷为带 `schemaVersion: 2`、`kind: "matchdaysiu-settings"` 与 `settings` 对象的 JSON 文本。可移植集合限定为外观、布局、通知与数据偏好；排除缓存、已读新闻、收藏、搜索历史、最近浏览、自定义名称、直播链接、个人资料/头像、壁纸文件、feed/汇率缓存等。导入时按 schema 白名单校验、越界钳制、未知键忽略并返回结果摘要。
- **Rationale**: 无需新增文件选择器/云服务权限，跨设备复制粘贴即可恢复；白名单避免把个人数据或缓存带出，符合规格边界。
- **Alternatives considered**: 使用 DocumentViewPicker 导出文件（增加交互与异常路径）；或导出全部设置（泄露个人与缓存数据，且恢复语义过重）。

### 设置搜索与信息架构

- **Decision**: 在设置根页顶部增加搜索框，基于 `SettingSchema` 的分组标签、设置标题、说明、关键词与当前摘要做本地中英文匹配；结果列表展示所属分组、设置项标题与摘要，点击跳转对应设置页（`theme`/`wallpaper`/`material`/`dock`/`notify`/`live`/`data`/`names`/`backup`/`about`）。设置根页分组统一为外观、布局、通知与数据、备份与关于。
- **Rationale**: 设置项增多后无需用户逐页查找；复用 schema 元数据可避免搜索索引与 UI 漂移，且不需要改动每个子页做高亮定位。
- **Alternatives considered**: 每个子页内部搜索（入口分散）；或仅靠关键词跳转分组（无法定位具体设置项）。

### 布局预设与快捷入口顺序

- **Decision**: 在 `StoreConfig` 增加布局预设注册表（`default`、`matchday`、`minimal`），每个预设定义首页卡片顺序、导航模块顺序、导航模式、快捷入口隐藏与顺序；新增 `layoutPreset` 与 `quickOrder` 设置字段。手动调整任一布局字段后标记 `layoutPreset='custom'`；一键恢复默认布局同时恢复卡片、导航、快捷入口与预设标记。
- **Rationale**: 复用已有 `homeCards`/`dockModules`/`dockMode`/`quickHidden` 能力，补齐快捷入口排序（当前仅支持显隐）与一键方案，且不影响既有布局状态。
- **Alternatives considered**: 只增加预设按钮不改数据模型（无法表示自定义与预设状态）；或完全自定义工作台（超出单轮范围）。

### 动效与触感偏好

- **Decision**: 新增 `MotionPrefs` 全局轻量偏好模块（由 Store 在加载设置与修改设置时同步），提供受 `reduceMotion` 控制的动效时长/曲线辅助；`Haptic` 的反馈函数受 `haptic` 开关控制；`Index` 页面切换、浮层、`FloatingDock`、装饰动效等优先通过辅助函数取值，减弱动效时使用最小/无动画并跳过装饰动画。
- **Rationale**: 避免向所有组件透传偏好参数，保持现有调用方式；同时满足可读性与舒适度偏好。
- **Alternatives considered**: 在每个组件读取 Store 字段（侵入面大）；或只删除个别动画（无法全局响应开关）。

### 性能与验证

- **Decision**: `AppStore` 缓存解析后的调色板与关键表面结果，缓存键包含主题家族、解析模式、强调色来源/色值、自定义底色、壁纸取色；设置保存继续使用现有防抖写入。新增纯逻辑模块配套 Hypium 单测，并保留 `arkts_check`、`devecocli build`、真机 UI 验证流程。
- **Rationale**: 避免每次属性读取重复解析/混合颜色导致构建抖动；纯逻辑测试可在无设备环境验证迁移、校验、对比度、表面解析与搜索。
- **Alternatives considered**: 每次实时计算（实现简单但可能产生多余对象分配）；或把缓存放到全局变量（状态隔离差、测试困难）。

## Data Model

### 新增/调整的设置字段（schema v2）

| 字段 | 类型/取值 | 默认值 | 说明与校验 |
|---|---|---|---|
| `schemaVersion` | number，固定 `2` | `2` | 持久化与导出格式版本；旧版本缺省视为 v1 迁移 |
| `appearanceMode` | `auto` / `light` / `dark` | 迁移决定：旧 `autoTheme=true` → `auto`；否则旧 `theme=night` → `dark`；其余 → `light` | 外观模式权威字段；`auto` 跟随系统深浅色并解析任意主题的对应配对 |
| `autoTheme` | boolean（兼容镜像） | 迁移后等于 `appearanceMode === 'auto'` | 保留旧键读取与兼容写入，UI 以 `appearanceMode` 为准 |
| `accentMode` | `theme` / `preset` / `club` / `wall` | `theme` | 强调色来源；`theme` 跟随主题、`preset` 用 `accentHex`、`club` 用主队主色、`wall` 用壁纸取色 |
| `accentHex` | `#RRGGBB` | `#0A59F7` | `preset` 使用；非法值回退 `#0A59F7`；保存最近选择 |
| `bgSource` | `theme` / `preset` / `custom` | `theme` | 背景来源；`custom` 使用 `bgUri`，缺失/解码失败时回退 `preset` 或 `theme` |
| `bgPreset` | `aurora` / `stadium` / `paper` / `stripes` 等注册 ID | `aurora` | `bgSource=preset` 时使用；非法值回退 `aurora` |
| `density` | `compact` / `standard` / `comfortable` | `standard` | 密度令牌档位；驱动共享组件与核心页面间距/行高/圆角 |
| `lineHeightScale` | `1.0` / `1.15` / `1.3`（数值区间 1.0-1.3） | `1.0` | 行高系数；越界钳制并按档位取值 |
| `reduceMotion` | boolean | `false` | 减弱动效开关 |
| `haptic` | boolean | `true` | 触感反馈开关 |
| `layoutPreset` | `custom` / `default` / `matchday` / `minimal` | `custom` | 当前布局方案；手动修改布局字段置 `custom` |
| `quickOrder` | string[]（仅含快捷入口合法 key，去重） | `[]`（空表示默认顺序） | 快捷入口顺序；与 `quickHidden` 共同决定显隐与顺序 |

保留并继续持久化：`theme`、`customBg`、`bgUri`、`bgVeilStrength`、`glow`、`frosted`、`glass`、`glassStrength`、`cardOpacity`、`effectMode`、`imStyle`、`fontScale`、`homeCards`、`dockModules`、`dockMode`、`dockGrip`、`dockStyle`、`quickHidden` 及现有通知/数据/个人设置字段。

### 旧版迁移规则

- 旧设置 JSON 无 `schemaVersion`：按 v1 读取现有字段，`appearanceMode` 按上表从 `autoTheme` 与 `theme` 推导；`glow` 同时兼容 `true/false/1/0/'true'/'false'/'1'/'0'`；补充缺失新字段默认值。
- 保留旧键别名：`dockAutoHide` → `dockMode`、`espn_mirror` → `provider='auto'`、`quickHide` 继续保持现有映射；`proxy` 恢复读取并新增写入。
- 非法/越界值：主题/模式/来源/密度/布局预设等枚举不在白名单时回退默认；数值钳制到合法范围；数组去重并过滤非法 key。

### 主题与视觉模型

- **ThemeSpec**：主题 id、中文/英文名、浅色 `McPalette`、深色 `McPalette`、预览色（背景/卡片/强调色）、模式提示。
- **McPalette（扩展语义令牌）**：保留现有 `bg/card/cardSoft/ink/inkSoft/muted/line/accent/accentSoft/navBg/navActive/heroBg/heroInk/chip`，新增 `success/warning/danger/info/onAccent/scrim/shadow` 等语义色；避免视图继续散落 `#C0392B/#2E9E6B/#B8891F/#04170F` 等硬编码。
- **AccentResolution**：输入主题解析结果与强调色来源，输出叠加强调色后的调色板及可读性检查结果（`accentAdjusted`、`onAccent`）。
- **BackgroundPreset**：id、中英文名、类型（solid/gradient/pattern）、颜色/渐变角度或图案参数、预览色；至少覆盖纯色、渐变、纹理/图案三类。
- **VisualTokens**：密度档位映射的 `cardPadding`、`sectionGap`、`rowPaddingY`、`rowMinHeight`、`cardRadius`、`chipRadius`、`inputHeight` 等；字阶/行高辅助值。
- **SettingDef / SettingGroup**：`key`、`group`、`page`、`kind`（switch/choice/input/slider/entry/segmented/summary）、默认值、选项/范围、中英文标签与说明、当前值摘要方式、是否可移植、重置归属（appearance/layout/none）、搜索关键词。
- **PortableConfig**：`{ schemaVersion: 2, kind: 'matchdaysiu-settings', settings: Record<portableKey, primitive> }`；导入结果包含成功布尔、已应用键数量、被忽略/修正键列表、用户提示文案键。
- **LayoutPreset**：id、中英文名、`homeCards`、`dockModules`、`dockMode`、`quickHidden`、`quickOrder`；预设必须满足现有约束（首页卡片至少 1 张、底栏 2-5 项且 home/settings 固定、快捷入口 key 合法）。

## Contracts & Interfaces

### 主题与视觉基础设施（`common/`）

- **Theme.ets**：导出 `McPalette`（含语义色扩展）、`ThemeSpec`、`ThemeMode`；提供主题规格列表/按 id 查询、浅深色解析、强调色叠加与可读性保障、背景取色/壁纸色兼容函数；保留现有 `palette()`、`withAlpha()`、`mixToward()`、`isNight()`、`glass*`、`blob*`、`motion*`/`transition*` 的兼容导出，内部转发到新实现，避免全项目导入断裂。`isNight()` 改为依据解析后的外观模式/当前主题解析结果，不再仅判断 `theme === 'night'`。
- **Backgrounds.ets**：导出背景预设列表与按 id 解析函数；`Index.backgroundLayer()` 与外观预览共同消费解析结果；支持纯色/渐变/纹理/自定义图片及遮罩/模糊/氛围光参数。
- **SurfaceEngine.ets**：纯函数接口，输入为解析后的 `McPalette` + 表面配置（毛玻璃/透明度/模式/背景/密度），输出 `surface()`、`surfaceSoft()`、`surfaceStrong()`、`edgeColor()`、`cardEffect()`、`rowEffect()`、`cardBlur()`、`bgBlur()`、`bgVeil()` 等；`AppStore` 现有同名方法保留签名并委托给该模块，保证现有视图调用零改动或最小改动。
- **VisualTokens.ets**：导出密度档位常量、令牌取值函数（输入 `density`、`fontScale`、`lineHeightScale`，输出间距/圆角/行高/字阶辅助值）；支持共享组件与设置页消费。
- **MotionPrefs.ets**：导出偏好同步函数与动效时长/曲线辅助；`Theme.ets` 兼容动效函数转发；`Haptic.ets` 在触感关闭时直接返回。

### 共享 UI 原语（`common/`）

- **McCard.ets**：共享卡片容器，统一读取 `s.surface()/cardEffect()/cardBlur()/edgeColor()` 与密度圆角/内边距；接受内容构建器与可选 tone（普通/柔和/强调）及是否可点击；设置页、设置子页、主页/个人中心等重复卡片链优先替换。
- **McSettingRows.ets**：导出 `McSectionHeader`（标题/说明）、`McPageHeader`（返回/标题/右侧操作）、`McSwitchRow`、`McEntryRow`（图标/标题/摘要/跳转）、`McChoiceRow`（单选/分段选项）、`McInputRow`（标签/输入/提示）、`McSliderRow`（标签/数值/范围）、`McEmptyState`；统一使用主题语义色、系统材质与密度令牌；替换设置相关页面中重复的 `sectionTitle`/`switchRow`/`inputRow`/`entryRow` 构建器。

### 设置定义与编解码（`model/`）

- **SettingSchema.ets**：导出设置分组与设置项定义表、主题/背景/密度/布局枚举白名单、可移植字段集合、默认值、校验函数、摘要辅助、搜索函数（输入关键词与语言，输出匹配项包含标题/说明/摘要/所属分组/目标页），以及重置范围判定（外观/布局/全部）。
- **SettingsCodec.ets**：保持 `applyStoredSettings(target, text)`、`serializeSettings(target)` 对外入口，内部改为按 `SettingSchema` 解析/校验/序列化；新增便携导出函数与便携导入函数（校验 `kind`/`schemaVersion`，白名单应用，返回导入结果）、布局重置函数、`proxy` 序列化与 `glow` 布尔兼容修复；扩展 `McSettingsTarget`/`McResetTarget` 以包含新字段与相关回调（颜色模式/字体/动效/触感同步、壁纸取色刷新）。
- **Store.ets**：新增 `@Trace` 字段 `appearanceMode`、`accentMode`、`accentHex`、`bgSource`、`bgPreset`、`density`、`lineHeightScale`、`reduceMotion`、`haptic`、`layoutPreset`、`quickOrder`、`systemDark`（运行时非持久化，由 Index 媒体查询更新）；新增方法：解析后的外观模式/主题调色板（缓存）、强调色/背景解析结果、应用/保存外观偏好后的同步副作用（颜色模式、字体、动效/触感偏好、图表重算）、布局预设应用与恢复、快捷入口顺序调整、设置搜索入口（可选委托 schema）、便携配置导出/导入委托；同步修复 `surface*()` 委托、`clearBackground()` 异常处理不再写入无关状态。
- **StoreConfig.ets**：新增 `LAYOUT_PRESETS` 注册表与快捷入口默认 key 顺序常量；保持 `HOME_CARDS`、`MODULES`、`DOCK_MIN/MAX` 兼容。

### 界面路由与交互契约

- 外观三标签（`look` 页面）沿用：`theme` 标签包含语言、外观模式（跟随系统/浅色/深色）、主题家族、强调色来源与色板、跟随系统/字号；`wallpaper` 标签包含背景来源（主题/预设/自定义照片）、背景预设网格、遮罩/模糊/氛围光；`material` 标签包含毛玻璃/透明度/原生材质、界面密度、行高/可读性、减弱动效与触感开关。
- 设置根页新增搜索框与分组：外观（主题/强调色/背景/材质等入口）、布局（布局与导航）、通知与数据、备份与关于（配置备份与恢复入口）。搜索结果点击后通过现有 `onNavigate`/`openSettings` 跳转到对应页；`ProfilePage.openSettings` 支持 `backup` 直达并正确同步 `lookAt`。
- `SettingsDockPage`（布局与导航）新增：布局预设芯片（默认/观赛/极简/自定义）、首页卡片顺序/显隐管理（复用现有 `homeMove/homeToggle/homeCardList`，至少保留 1 张）、快捷入口顺序与显隐管理（新增 `quickMove`/`quickOrder` 方法）、导航模式与模块顺序/显隐；任何手动调整将 `layoutPreset` 置为 `custom`。
- `SettingsBackupPage`：展示导出文本区、导出按钮（生成便携 JSON 并写入系统剪贴板）、导入按钮（读取剪贴板或文本区内容并应用）、结果提示（成功数量/被忽略项/错误原因）；不触碰缓存、已读、收藏、个人媒体。
- 设置相关页面文案全部走 `t()`/`tr()` 并确保语言切换后刷新（沿用现有 `ForEach([this.s.lang])` 模式或明确读取 `s.lang`）。

### 测试契约（Hypium 本地单测）

- 主题：每套内置主题浅/深调色板完整；`resolveThemePalette` 在 `auto/light/dark` 下正确选择；强调色叠加与对比度可读性保障；`custom/wall` 调色板在表面计算中不退化。
- 表面：`SurfaceEngine` 在毛玻璃关闭/不同强度/透明度/原生模式下的输出与边界值正确。
- 设置：v1→v2 迁移（含 `autoTheme`/`theme`/旧键）；`proxy`/`glow` 往返序列化；非法枚举与越界数值回退；外观/布局/全部重置范围互不越界。
- 便携配置：导出仅含可移植键；导入合法/非法/未知/越界/版本不兼容文本的结果与状态变化正确；不覆盖非可移植字段。
- 背景与布局：背景预设解析与非法回退；布局预设应用后满足约束，`quickOrder` 去重/过滤，`layoutPreset` 随手动修改变为 `custom`。
- 搜索：中英文关键词命中分组/设置项，空结果返回空数组。
