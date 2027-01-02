# 架构说明

本文描述 MatchdaySiu 的分层结构、状态流转与关键数据链路，帮助贡献者快速上手。

## 总览

- **平台**：HarmonyOS 26.0.0（API 26），Stage 模型，单 HAP 模块 `entry`。
- **语言与 UI**：ArkTS + ArkUI 声明式 UI。
- **状态管理**：V2 — `@ComponentV2` + `@ObservedV2` / `@Trace`，全局单一 `AppStore` 实例。
- **数据来源**：内嵌 `rawfile/data` 快照（离线优先）+ ESPN 公开接口（联网刷新）。
- **第三方依赖**：`@ohos/lottie`（MIT，探索页空态动画）、`@pura/spinkit`（Apache-2.0，启动加载动画）；`@ohos/hypium`、`@ohos/hamock` 仅用于测试。

```text
AppScope/                     应用级配置与图标
entry/src/main/
├── ets/
│   ├── entryability/         EntryAbility：设置窗口样式、加载 pages/Index、解析深链/卡片参数
│   ├── entryformability/     EntryFormAbility：服务卡片数据读取与刷新
│   ├── entrybackupability/   备份扩展
│   ├── widget/pages/         ArkTS 服务卡片页面（NextMatchCard）
│   ├── pages/Index.ets       唯一页面入口，负责启动初始化、响应式布局与模块切换
│   ├── model/
│   │   ├── Types.ets         所有 JSON 数据模型（interface）
│   │   ├── Store.ets         全局 AppStore 与业务逻辑（数据加载、筛选、状态）
│   │   ├── StoreConfig.ets   首页卡片、模块、底栏、布局预设与刷新间隔常量
│   │   ├── SettingSchema.ets 设置项单一权威定义（默认值/校验/分组/搜索/可移植/重置范围）
│   │   ├── SettingsCodec.ets 设置读写校验、schema v2 迁移、序列化、便携导出导入与分范围重置
│   │   ├── NameCatalog.ets   中文名、自定义叫法、国家/球场与名称规范化
│   │   ├── ExploreSearch.ets 探索页别名、模糊匹配与打分
│   │   └── Radar.ets         球员/俱乐部六维雷达派生计算
│   ├── common/               主题/视觉令牌/表面引擎/背景预设/动效偏好/共享卡片与设置原语、国际化、图标、响应式、按钮/标签、雷达/折线图、状态条、天气、提示
│   ├── service/
│   │   ├── Live.ets          ESPN 联网刷新与缓存
│   │   ├── LiveCenter.ets    主队实时比赛中心（轮询/事件/终场保留与同步）
│   │   ├── DataFeed.ets      每日快照 feed 拉取与合并
│   │   ├── RefreshAll.ets    全量刷新编排（live + feed + fx）
│   │   ├── Fx.ets            EUR/CNY 参考汇率
│   │   ├── Weather.ets       Open-Meteo 地理编码与比赛天气
│   │   ├── provider/         MatchProvider 接口与 EspnProvider 实现
│   │   ├── Calendar.ets      系统日历写入
│   │   ├── Reminder.ets      开赛提醒同步
│   │   ├── Notify.ets        通知/通知栏
│   │   ├── LiveView.ets      实况窗
│   │   ├── Stream.ets        直播链接解析与内嵌播放
│   │   ├── IcsExport.ets     .ics 导出（文件选择器）
│   │   └── IcsFormat.ets     纯 iCalendar 格式化函数（无 Kit 依赖，可单测）
│   └── view/                 主页、赛程、排名、阵容、数据、俱乐部、新闻、探索、我的等视图
│       ├── PlayerInsight.ets 球员雷达/生涯/身价面板
│       ├── StreamPanel.ets   直播导入与播放浮层
│       └── settings/         设置中心拆出的布局与导航/配置备份/通知/数据更新/球员叫法/数据/关于子页
└── resources/
    ├── base/ dark/           资源与深色配色
    └── rawfile/              内嵌数据、队徽、联赛标志
```

## 启动流程

1. `EntryAbility.onWindowStageCreate()` 设置沉浸式窗口样式并加载 `pages/Index`。
2. `Index.aboutToAppear()` 调用 `AppStore.init(context)` 与断点 / 自动主题监听。
3. `AppStore.init()` 依次完成：
   - 读取关键快照（meta/standings/当前月赛程）并设置 `ready = true`；
   - 读取 `preferences('matchday')` 中的设置（语言、主题、主队、通知、刷新间隔等）；
   - 分帧异步加载其余数据（squads/clubs/transfers/market/球员名/cards/team_stats/hotnews/player_careers），通过 `@Trace dataVersion` 触发已挂载视图刷新；
   - 读取沙箱 `filesDir/live.json` 中的联网缓存并按数据源合并；
   - 非首页页面通过 `import lazy` 按需加载，首屏只加载主页与底栏。
4. 首页 `Index` 根据窗口宽度与用户配置渲染左侧导航（宽屏）或底部导航（手机），并承载各模块视图。

## 状态与响应式刷新

- `AppStore` 中的字段全部以 `@Trace` 装饰，视图通过 `@ComponentV2` 直接读取；修改字段即触发最小范围刷新。
- 主队切换（`homeId`）后，主页、赛程、排名、阵容、数据、俱乐部、新闻等视图通过计算属性 / 过滤方法自动重算。
- 语言切换通过 `common/I18n.ets` 中的 `t(zh, en)` 与 `isEn()` 实时读取当前语言。
- 主题与磨玻璃参数集中在 `common/Theme.ets`，由 `AppStore` 中的主题字段驱动调色板。

## 主题、视觉令牌与设置基础设施

- **主题注册表**：`common/Theme.ets` 为 paper/mist/night/sand/fog 各提供浅色与深色配对 `ThemeSpec`，`appearanceMode`（auto/light/dark）结合 `systemDark` 解析变体；`custom` 与 `wall` 主题生成独立调色板，不再退化到默认主题。
- **强调色与可读性**：`resolveAccentPalette()` 支持 `theme/preset/club/wall` 来源，派生柔和底色、Hero 背景与导航选中态，并用亮度对比度自动校正/回退。
- **表面引擎**：`common/SurfaceEngine.ets` 为纯函数，`AppStore.surface*()/edgeColor()/cardEffect()/bgBlur()` 只保存配置并委托计算；`common/Backgrounds.ets` 提供纯色/渐变/纹理预设与自定义壁纸回退。
- **视觉令牌**：`common/VisualTokens.ets` 提供紧凑/标准/舒适三档密度、字号缩放与行高系数；`common/MotionPrefs.ets` 同步减弱动效/触感偏好；共享组件 `McCard`/`McSettingRows` 统一消费主题、表面与令牌。
- **设置单一权威定义**：`model/SettingSchema.ets` 登记每个持久化设置项的默认值、校验、分组、页面、标签、关键词、可移植与重置归属；`SettingsCodec` 消费该定义并支持 schema v2，修复 `proxy` 未序列化与 `glow` 读回不一致。
- **便携配置**：`SettingsBackupPage` 通过剪贴板/文本区导出导入 `{ schemaVersion: 2, kind: 'matchdaysiu-settings', settings }`，仅包含外观、布局、通知与数据偏好，排除缓存/已读/收藏/搜索历史/自定义叫法/直播链接/个人资料/壁纸/快照。
- **布局自定义**：`StoreConfig.LAYOUT_PRESETS`（默认/观赛/极简）配合 `layoutPreset` 与 `quickOrder`，手动调整布局字段自动标记为 `custom`；`SettingsDockPage` 管理布局预设、首页卡片、快捷入口与导航模块。
- **回归测试**：主题配对、强调色对比度、表面边界、视觉令牌、动效偏好、背景解析、布局预设、搜索、便携配置与 v1→v2 迁移/重置均有 Hypium 单测覆盖。

## 数据与网络

- **内嵌快照**：`resources/rawfile/data/matches/YYYY-MM.json` 按月分片，`meta.json` 保存赛季、赛事、主队列表与月度索引；其余 JSON 按模块拆分，按需加载（例如球员照片分片 `player_photos_N.json`）。
- **联网刷新**：`service/Live.ets` 只做编排（主队联赛优先、分批请求、缓存写入、提醒同步、时间戳语义），具体抓取交给可插拔的 `MatchProvider`：
  - `service/provider/MatchProvider.ets` 定义 `fetchFixtures` / `fetchStandings` / `fetchNews` / `fetchSummary` / `abort` 接口；
  - `service/provider/EspnProvider.ets` 是 ESPN 实现，内部维护主站与镜像候选列表，单次请求失败后自动切换到另一候选；未来接入 Football-Data.org / TheSportsDB 只需新增实现并在 `createProvider()` 注册。
  - 刷新全部失败时保留原有数据与上次成功时间戳，不覆盖 `liveAt`，页面继续使用内嵌快照；三方页面通过 `dataStampText()` 显示数据时间。
- **缓存隔离**：缓存记录数据源与时间戳，启动时根据当前镜像配置决定是否恢复。
- **列表渲染**：赛程列表使用 `LazyForEach` + 自定义 `IDataSource`（`McDateGroupSource`）按日期分组懒加载，筛选/月份/实时数据变化时通过 `@Monitor` 触发数据源刷新。
- **数据模型**：所有 JSON 结构在 `model/Types.ets` 中以 `interface` 声明，解析后按字段类型归一化。

## 持久化与导出

- **设置**：`@kit.ArkData` preferences（文件名 `matchday`），由 `SettingsCodec` 序列化/校验；UI 修改走 280ms 防抖写入，重置、切换数据源、页面隐藏时立即 flush。
- **已读新闻**：随设置一起持久化。
- **背景图**：系统图片选择器选中后复制到应用沙箱，重启保留。
- **日历导出**：`IcsFormat.ets` 生成 RFC 5545 文本，`IcsExport.ets` 通过 `DocumentViewPicker` 保存 `.ics`；长行折行与拼接在 TaskPool 子线程完成。
- **分享与深链**：比赛详情通过 `service/Share.ets` 调用 Share Kit 分享文本；`module.json5` 声明 `matchdaysiu://match/<id>` 隐式深链，`EntryAbility` 解析后写入 `pendingMatchId` 并切到赛程页。
- **服务卡片**：`form_config.json` 声明 `NextMatchCard`（2×2 / 2×4），`EntryFormAbility` 从 preferences 的 `card_cache` 读取下一场主队信息；`AppStore` 在主队/语言/实时数据变化时刷新该缓存。卡片点击通过 `postCardAction` 路由到 `EntryAbility` 并打开对应比赛详情。
- **实况窗**：`service/LiveView.ets` 在主队比赛进行中调用 Live View Kit 的 SCORE 模板创建/更新本地实况窗，比赛结束后停止；调用前检查 `isLiveViewEnabled()`，未开通权益或关闭开关时静默降级。实况窗展示依赖 AGC 开通「实况窗服务」权益，后台更新需后续接入 Push Kit。
- **底部导航**：`AppStore.dockMode` 支持 `smart`（智能收纳）/ `orb`（仅悬浮球）/ `dock`（仅底栏）；`smart` 模式下滚动由 `noteScrollStart` 置 `dockCollapsed`，`FloatingDock.ets` 将完整胶囊整体 `translate/opacity` 退场并显示 52vp 悬浮球，点击悬浮球直接恢复底栏；`orb` 模式下悬浮球常驻，点击调用 `orbTap` 以操作手一侧为圆心按 6°–84° 扇形展开其余板块（`position` + 错峰 `transition` + `motionCurve`），选择后 `go(key)` 切页并收起；`dock` 模式不触发收纳。使用 `@kit.MultimodalAwarenessKit` 的 `operatingHandChanged` 自动跟随操作手（API 15+，`ohos.permission.DETECT_GESTURE`），无能力/无权限时降级到右侧；`SettingsCodec` 兼容旧键 `dockAutoHide` 迁移到 `dockMode`。
- **系统日历**：`Calendar.ets` 申请日历读写权限后创建本地账户事件并设置提醒。

## 测试

- 纯逻辑放在不依赖系统 Kit 的模块中（如 `IcsFormat.ets`），使用 Hypium 本地单测：
  - `entry/src/test/List.test.ets`
  - `entry/src/test/LocalUnit.test.ets`
- 在 DevEco Studio 中右键 `entry/src/test` 运行本地测试。

## 扩展指引

- **新增页面模块**：在 `MODULES` 中注册 key，在 `common/I18n.ets` 补充中英文标签，在 `pages/Index.ets` 的模块 switch 中挂载新视图，并在 `view/` 下新建 `@ComponentV2` 组件。
- **新增数据文件**：先在 `model/Types.ets` 定义 interface，再在 `AppStore` 中添加加载与状态字段。
- **新增联网数据源**：在 `service/Live.ets` 中实现抓取与归一化，结果统一交给 `applyLive()` 合并。
