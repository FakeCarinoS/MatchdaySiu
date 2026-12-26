# 架构说明

本文描述 MatchdaySiu 的分层结构、状态流转与关键数据链路，帮助贡献者快速上手。

## 总览

- **平台**：HarmonyOS 26.0.0（API 26），Stage 模型，单 HAP 模块 `entry`。
- **语言与 UI**：ArkTS + ArkUI 声明式 UI。
- **状态管理**：V2 — `@ComponentV2` + `@ObservedV2` / `@Trace`，全局单一 `AppStore` 实例。
- **数据来源**：内嵌 `rawfile/data` 快照（离线优先）+ ESPN 公开接口（联网刷新）。
- **第三方依赖**：无运行时依赖；`@ohos/hypium`、`@ohos/hamock` 仅用于测试。

```text
AppScope/                     应用级配置与图标
entry/src/main/
├── ets/
│   ├── entryability/         EntryAbility：设置窗口样式、加载 pages/Index
│   ├── entrybackupability/   备份扩展
│   ├── pages/Index.ets       唯一页面入口，负责启动初始化、响应式布局与模块切换
│   ├── model/
│   │   ├── Types.ets         所有 JSON 数据模型（interface）
│   │   └── Store.ets         全局 AppStore 与业务逻辑（数据加载、筛选、持久化）
│   ├── common/               主题、国际化、图标、响应式、动效、通用按钮/标签
│   ├── service/
│   │   ├── Live.ets          ESPN 联网刷新与缓存
│   │   ├── Calendar.ets      系统日历写入
│   │   ├── Reminder.ets      开赛提醒同步
│   │   ├── Notify.ets        通知/通知栏
│   │   ├── IcsExport.ets     .ics 导出（文件选择器）
│   │   └── IcsFormat.ets     纯 iCalendar 格式化函数（无 Kit 依赖，可单测）
│   └── view/                 主页、赛程、排名、阵容、数据、俱乐部、新闻、设置等视图
└── resources/
    ├── base/ dark/           资源与深色配色
    └── rawfile/              内嵌数据、队徽、联赛标志
```

## 启动流程

1. `EntryAbility.onWindowStageCreate()` 设置沉浸式窗口样式并加载 `pages/Index`。
2. `Index.aboutToAppear()` 调用 `AppStore.init(context)` 与断点 / 自动主题监听。
3. `AppStore.init()` 依次完成：
   - 读取 `preferences('matchday')` 中的设置（语言、主题、主队、通知、刷新间隔等）；
   - 读取 `rawfile/data` 中的赛季元数据、月度赛程、积分榜、阵容、俱乐部、球队数据、转会与新闻快照；
   - 读取沙箱 `filesDir/live.json` 中的联网缓存并按数据源合并；
   - `ready = true` 后渲染主界面。
4. 首页 `Index` 根据窗口宽度与用户配置渲染左侧导航（宽屏）或底部导航（手机），并承载各模块视图。

## 状态与响应式刷新

- `AppStore` 中的字段全部以 `@Trace` 装饰，视图通过 `@ComponentV2` 直接读取；修改字段即触发最小范围刷新。
- 主队切换（`homeId`）后，主页、赛程、排名、阵容、数据、俱乐部、新闻等视图通过计算属性 / 过滤方法自动重算。
- 语言切换通过 `common/I18n.ets` 中的 `t(zh, en)` 与 `isEn()` 实时读取当前语言。
- 主题与磨玻璃参数集中在 `common/Theme.ets`，由 `AppStore` 中的主题字段驱动调色板。

## 数据与网络

- **内嵌快照**：`resources/rawfile/data/matches/YYYY-MM.json` 按月分片，`meta.json` 保存赛季、赛事、主队列表与月度索引；其余 JSON 按模块拆分，按需加载（例如球员照片分片 `player_photos_N.json`）。
- **联网刷新**：`service/Live.ets` 只做编排（主队联赛优先、分批请求、缓存写入、提醒同步、时间戳语义），具体抓取交给可插拔的 `MatchProvider`：
  - `service/provider/MatchProvider.ets` 定义 `fetchFixtures` / `fetchStandings` / `fetchNews` / `abort` 接口；
  - `service/provider/EspnProvider.ets` 是 ESPN 实现，内部维护主站与镜像候选列表，单次请求失败后自动切换到另一候选；未来接入 Football-Data.org / TheSportsDB 只需新增实现并在 `createProvider()` 注册。
  - 刷新全部失败时保留原有数据与上次成功时间戳，不覆盖 `liveAt`，页面继续使用内嵌快照；三方页面通过 `dataStampText()` 显示数据时间。
- **缓存隔离**：缓存记录数据源与时间戳，启动时根据当前镜像配置决定是否恢复。
- **列表渲染**：赛程列表使用 `LazyForEach` + 自定义 `IDataSource`（`McDateGroupSource`）按日期分组懒加载，筛选/月份/实时数据变化时通过 `@Monitor` 触发数据源刷新。
- **数据模型**：所有 JSON 结构在 `model/Types.ets` 中以 `interface` 声明，解析后按字段类型归一化。

## 持久化与导出

- **设置**：`@kit.ArkData` preferences（文件名 `matchday`），采用 JSON 字符串整体存取。
- **已读新闻**：随设置一起持久化。
- **背景图**：系统图片选择器选中后复制到应用沙箱，重启保留。
- **日历导出**：`IcsFormat.ets` 生成 RFC 5545 文本，`IcsExport.ets` 通过 `DocumentViewPicker` 保存 `.ics`。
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
