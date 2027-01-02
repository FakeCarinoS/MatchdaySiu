# MatchdaySiu

[简体中文](README.md) | [English](README_EN.md)

[![Platform](https://img.shields.io/badge/Platform-HarmonyOS%2026.0.0-orange)](https://github.com/FakeCarinoS/MatchdaySiu)
[![Android](https://img.shields.io/badge/Android-MatchdaySiu--Android-3DDC84?logo=android)](https://github.com/FakeCarinoS/MatchdaySiu-Android)
[![Language](https://img.shields.io/badge/Language-ArkTS-blue)](https://github.com/FakeCarinoS/MatchdaySiu)
[![UI](https://img.shields.io/badge/UI-ArkUI-green)](https://github.com/FakeCarinoS/MatchdaySiu)
[![API](https://img.shields.io/badge/API-26-informational)](https://github.com/FakeCarinoS/MatchdaySiu)
[![Version](https://img.shields.io/badge/Version-0.1.6-blue)](https://github.com/FakeCarinoS/MatchdaySiu/releases)
[![License](https://img.shields.io/badge/License-Apache%202.0-lightgrey)](LICENSE)

一款原生 HarmonyOS（ArkTS + ArkUI）足球赛程与主队数据中心，移植自同作者的 Rust + egui 桌面版 `rust-app`。内置五大联赛 + 英冠 + 欧冠本赛季完整赛程快照，离线即可查看赛程、积分榜、阵容、球队数据、俱乐部资料、新闻与探索检索；支持 ESPN 实时刷新、主队比赛实时事件、每日快照更新、比赛天气、欧元/人民币参考汇率与球员雷达/生涯数据，并可将赛程导出为 `.ics` 日历。

## 同系列版本

- **Android 版**：[MatchdaySiu-Android](https://github.com/FakeCarinoS/MatchdaySiu-Android) —— 使用 Kotlin + Jetpack Compose 原生实现的独立移植工程，已对齐 HarmonyOS 版主要页面与能力（主页、赛程日历、排名、阵容、主队数据、主队信息、动态、我的与设置中心），支持 Android 8.0+，同样具备内嵌离线快照、ESPN 联网刷新与本地缓存、系统日历提醒、`.ics` 导出及中英双语。

## 界面预览

| 主页 | 赛程日历 | 比赛详情 |
|:---:|:---:|:---:|
| ![主页](docs/screenshots/home.jpg) | ![赛程日历](docs/screenshots/fixtures.jpg) | ![比赛详情](docs/screenshots/match-detail.jpg) |

| 赛事排名 | 主队阵容 | 主队数据 |
|:---:|:---:|:---:|
| ![赛事排名](docs/screenshots/standings.jpg) | ![主队阵容](docs/screenshots/squad.jpg) | ![主队数据](docs/screenshots/teamdata.jpg) |

| 主队信息 | 主队动态 | 设置中心 |
|:---:|:---:|:---:|
| ![主队信息](docs/screenshots/club.jpg) | ![主队动态](docs/screenshots/news.jpg) | ![设置中心](docs/screenshots/settings.jpg) |

## 目录

- [同系列版本](#同系列版本)
- [功能特性](#功能特性)
- [界面适配](#界面适配)
- [技术架构](#技术架构)
- [项目结构](#项目结构)
- [环境要求](#环境要求)
- [快速开始](#快速开始)
- [权限说明](#权限说明)
- [数据说明](#数据说明)
- [与桌面版的差异](#与桌面版的差异)
- [相关文档](#相关文档)
- [致谢](#致谢)
- [参与贡献](#参与贡献)
- [免责声明](#免责声明)
- [许可证](#许可证)

## 功能特性

| 模块 | 说明 |
|---|---|
| 主页 | 主队概览、下一场比赛、最近战绩、积分位置、射手榜、阵容与快捷入口卡片，可自定义显示卡片与底部导航 |
| 赛程日历 | 2448 场五大联赛 + 英冠 + 欧冠赛事；列表 / 月历双视图；赛事、状态、我的主队筛选；月历点选日期联动筛选；点击查看比分、场地与完整事件时间线面板 |
| 赛事排名 | 西甲、英超、德甲、意甲、法甲、英冠、欧冠七项赛事完整积分榜；主队行高亮；欧冠区 / 欧联区 / 升级附加赛 / 降级区标识 |
| 实时比赛 | 主队下一场到点自动切换「比赛中」，轮询 ESPN 摘要展示比分/分钟/进球助攻/红黄牌/换人；终场保留 24 小时并同步该赛事赛程与积分榜 |
| 每日数据更新 | 启动/回到前台自动检查公开 `feed/manifest.json`，拉取 `snapshot.json` 合并赛程、积分榜与时间线；仅成功更新时短提示；设置「数据更新」页可手动检查 |
| 比赛天气与汇率 | Open-Meteo 展示主场开球时段天气（温度/降水/风速/天气现象）；Frankfurter 参考汇率在球员身价显示约合人民币与汇率日期 |
| 球员与俱乐部洞察 | 探索页球员详情展示赛季表现六维雷达与多赛季生涯/身价曲线；球员对比支持雷达同图叠加与差值视图；俱乐部详情展示六维画像；主队数据页按位置折叠球员列表，点击可看雷达与生涯 |
| 主队阵容 | 常规首发与上一场首发的球场站位图（按原始坐标绘制）、球员资料、替补席 |
| 主队数据 | 国内联赛与欧冠战绩卡、场均进失球与联赛均值对比、进球 / 助攻 / 黄红牌 / 身价前三、总身价、按位置折叠的主队球员列表、转入转出名单 |
| 主队信息 | 俱乐部资料（全称、城市、主场容量、教练、阵容规模、总身价、官网、主色）与荣誉室 |
| 主队动态 | 内嵌新闻流；未读标记与已读持久化；应用内 Web 阅读器（隐藏干扰元素、字号跟随设置），系统浏览器作为次要入口 |
| 直播链接 | 从浏览器分享直播页到应用或粘贴链接并关联到比赛；比赛详情一键观看（应用内全屏 Web 播放，可外跳浏览器）；「我的」页集中管理已保存链接 |
| 设置中心 | 中英双语、设置搜索与分组摘要、五套主题浅/深配对与跟随系统、强调色（主题/预设/主队/壁纸）、背景预设/自定义照片/遮罩/氛围光、三档密度、行高与字号、减弱动效与触感开关、布局预设与首页卡片/导航/快捷入口排序显隐、配置备份导出导入、联网状态与代理/镜像、`.ics` 导出、分范围恢复默认 |

- **离线优先**：所有静态数据（赛程、积分榜、阵容、球员、新闻快照、队徽与联赛标志）内嵌于 `rawfile`，首次启动即可完整使用。
- **联网更新**：通过可插拔 `MatchProvider`（当前实现 `EspnProvider`，支持 ESPN 与镜像自动降级）刷新比分、积分榜与新闻，缓存到应用沙箱并按数据源隔离恢复；界面展示数据截至时间。
- **主队联动**：切换主队后，主页、赛程、排名、阵容、数据、俱乐部与新闻同步刷新。
- **日历集成**：可将比赛写入系统日历并设置开赛提醒，也可按当前主队导出 `.ics` 文件。

## 界面适配

- **响应式布局**：宽屏（≥ 820vp，平板 / 2in1）使用左侧导航 + 内容区；手机使用底部七项导航。
- **窗口形态**：支持全屏、分屏与悬浮窗，窗口最小尺寸 360 × 480vp。
- **国际化**：内置中 / 英双语，可在设置中心即时切换。
- **主题与个性化**：五套内置主题均含浅色/深色配对并支持跟随系统；强调色、背景预设、自定义壁纸、三档密度、字号/行高、减弱动效、触感与布局预设均可实时预览并持久化。

## 技术架构

- **语言与框架**：ArkTS + ArkUI 声明式开发，Stage 模型，API 26（HarmonyOS 26.0.0）。
- **状态管理**：统一 `@ComponentV2` + `@ObservedV2` / `@Trace`，全局状态集中在 `model/Store.ets`。
- **本地持久化**：`@kit.ArkData` preferences（`matchday`）保存设置、已读状态、搜索历史与汇率；`filesDir/live.json` 缓存联网数据，`filesDir/feed.json` 缓存每日快照。
- **网络请求**：`@kit.NetworkKit` HTTP 访问 ESPN 比分 / 积分榜 / 新闻 / 比赛摘要接口（支持镜像）、Open-Meteo 天气与 Frankfurter 汇率。
- **文件与导出**：`@kit.CoreFileKit` 读写沙箱文件，系统文件保存对话框导出 `.ics`，系统图片选择器保存背景图。
- **第三方依赖**：`@ohos/lottie`（MIT）与 `@pura/spinkit`（Apache-2.0）用于空态/加载动效；`hypium` / `hamock` 为测试依赖。
- **数据管线**：`scripts/` 提供英冠抓取、中文名合并、生涯/行情数据生成、每日 feed 构建、图标生成与发版脚本；`.github/workflows/` 负责仓库校验与每日 feed。

## 项目结构

```text
harmony-app/
├── AppScope/                              # 应用级配置与资源（包名、分层图标、名称）
├── entry/                                 # 主入口模块
│   └── src/main/
│       ├── ets/
│       │   ├── common/                    # 主题、国际化、动效、按钮/标签、雷达图/折线图、状态条、天气、提示
│       │   ├── entryability/              # EntryAbility 入口与深链/分享解析
│       │   ├── entrybackupability/        # 备份扩展
│       │   ├── entryformability/          # 服务卡片扩展
│       │   ├── widget/                    # 服务卡片页面
│       │   ├── model/                     # Types、Store、SettingsCodec、NameCatalog、ExploreSearch、Radar
│       │   ├── pages/                     # 页面入口（Index.ets）
│       │   ├── service/                   # Live/LiveCenter/DataFeed/Fx/Weather/RefreshAll、provider、日历/提醒/通知/实况窗/直播/ICS
│       │   └── view/                      # 主页、赛程、排名、阵容、数据、俱乐部、新闻、探索、我的、设置与洞察面板
│       ├── test/                          # Hypium 本地单测
│       ├── resources/
│       │   ├── base/ dark/                # 字符串、颜色、图标、服务卡片等资源
│       │   └── rawfile/
│       │       ├── data/                  # 内嵌 JSON 数据快照（含球员生涯、时间线等）
│       │       ├── logos/ logos_small/    # 球队队徽（120 支）
│       │       └── leagues/               # 联赛标志（14 张，含深色版）
│       └── module.json5                   # 模块配置与权限声明
├── feed/                                  # 每日更新快照 manifest/snapshot
├── scripts/                               # 抓取、中文化、生涯/feed 生成、图标生成、发版脚本
├── docs/                                  # 架构/数据/性能/发版/设计源（design/appicon.png）
├── .github/workflows/                     # CI 校验与每日 feed
├── build-profile.json5                    # 构建配置（提交前请移除签名信息）
├── oh-package.json5                       # 工程依赖
└── hvigor/ hvigorfile.ts                  # Hvigor 构建脚本
```

## 环境要求

| 项目 | 要求 |
|---|---|
| 系统 | HarmonyOS 26.0.0（API 26）及以上 |
| 设备 | phone / tablet / 2in1，或对应版本模拟器 |
| IDE | DevEco Studio（支持 API 26 的版本） |
| 构建 | Hvigor + DevEco CLI（`devecocli`） |

## 快速开始

1. **获取代码**

   ```bash
   git clone https://github.com/FakeCarinoS/MatchdaySiu.git
   cd MatchdaySiu
   ```

2. **在 DevEco Studio 中打开**
   - 首次打开会自动同步依赖（`ohpm install`）。
   - 进入 `File > Project Structure > Signing Configs`，勾选 **Automatically generate signature** 完成调试签名。
   - 打开 `entry/src/main/module.json5` 确认 `deviceTypes` 与目标设备一致。

3. **构建并运行**
   - 连接真机或启动模拟器，点击 **Run** 即可运行。
   - 也可使用命令行：

     ```bash
     devecocli build
     devecocli run --skip-build
     ```

> 本仓库不包含任何签名证书或密码。`build-profile.json5` 中的 `signingConfigs` 仅为本地调试信息，提交到公开仓库前请删除或替换为占位值。

### 下载体验包

[Releases](https://github.com/FakeCarinoS/MatchdaySiu/releases) 页面提供调试签名 HAP（`MatchdaySiu-v0.1.6-debug.hap`），仅供测试体验；如需正式分发或上架，请使用自己的签名配置在 DevEco Studio 中重新构建。

## 权限说明

| 权限 | 用途 |
|---|---|
| `ohos.permission.INTERNET` | 联网刷新比分、积分榜与新闻 |
| `ohos.permission.VIBRATE` | 比赛提醒触发的震动反馈 |
| `ohos.permission.PUBLISH_AGENT_REMINDER` | 发布赛程与开赛提醒 |
| `ohos.permission.READ_CALENDAR` / `ohos.permission.WRITE_CALENDAR` | 将比赛写入系统日历并管理开赛提醒（用户主动触发） |

## 数据说明

- **内嵌快照**：`rawfile/data` 为 2026/27 赛季数据快照（生成于 2026-12-28，北京时间），共 2448 场比赛（已完赛 1126 场、未开赛 1322 场），覆盖西甲、英超、德甲、意甲、法甲、英冠与欧冠。
- **数据来源**：静态快照与联网接口均来自 ESPN 公开页面 / 接口；本应用与 ESPN、各俱乐部及联赛官方均无关联。
- **联网缓存**：实时数据保存在应用沙箱 `filesDir/live.json`，不写回内嵌快照，恢复默认设置或清除应用数据即可重置。
- **已知限制**：Football-Data.org 与 TheSportsDB 数据源尚未接入；欧冠未产生对阵的场次不包含在内。

## 与桌面版的差异

- Football-Data.org 与 TheSportsDB 数据源暂未接入，仅支持 ESPN 与 ESPN 镜像（设置中有说明）。
- 字体自定义、按页面主题覆盖、图标皮肤等桌面专属设置未移植。
- 赛程详情使用底部半模态面板（`bindSheet`）呈现，不含桌面版的可停靠侧栏。

## 相关文档

- [文档索引](docs/README.md)
- [架构说明](docs/ARCHITECTURE.md)
- [数据说明](docs/DATA.md)
- [脚本说明](scripts/README.md)
- [每日快照说明](feed/README.md)
- [更新日志](CHANGELOG.md)
- [第三方声明 NOTICE](NOTICE)
- [贡献指南](CONTRIBUTING.md)
- [安全策略](SECURITY.md)
- [行为准则](CODE_OF_CONDUCT.md)

## 致谢

- 界面与交互设计参考自 [HyperPML](https://github.com/HyperPML) 的 [MatchdaySiuuu](https://github.com/HyperPML/MatchdaySiuuu)（HTML 版），感谢原作者的设计与工作。
- 原项目目前尚未公开上传，以上链接为原作者仓库地址；本项目为独立的 HarmonyOS（ArkTS + ArkUI）实现。
- 数据来源：ESPN 公开页面与接口，详见[免责声明](#免责声明)。

## 参与贡献

欢迎提交 Issue 与 Pull Request：

1. Fork 本仓库并创建特性分支：`git checkout -b feature/your-feature`
2. 遵循现有代码风格（ArkTS 严格模式，禁止 `any`、动态属性访问等）。
3. 提交前确保 `devecocli build` 构建通过。
4. 提交 Pull Request 并清晰描述改动内容与验证方式。

## 免责声明

本项目仅用于学习与个人使用。应用内展示的球队名称、队徽、联赛标志、球员与新闻内容版权归 ESPN、各俱乐部、联赛及相关权利人所有；如权利人认为内容侵权，请联系删除。实时接口为第三方公开接口，可能随时变更或不可用。

## 许可证

本项目基于 [Apache License 2.0](LICENSE) 开源。
