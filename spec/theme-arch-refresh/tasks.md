# Tasks: 主题、设计系统与个性化设置升级

**Input**: Design documents from `spec/theme-arch-refresh/`
**Prerequisites**: plan.md (required), spec.md (required for user stories)

**Tests**: 规格 FR-027 与 plan.md 测试契约要求覆盖关键纯逻辑，因此包含 Hypium 本地单测任务。

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3)
- Include exact file paths in descriptions

## Path Conventions

- 路径均相对仓库根目录 `D:\lkr\DSH_PROGRAM\FC_tools\harmony-app\`
- 源码根：`entry/src/main/ets/`；测试根：`entry/src/test/`
- 特性文档根：`spec/theme-arch-refresh/`

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: 创建与设置、主题、视觉基础设施相关的新纯逻辑模块，为后续保障所有故事复用同一底座。

- [X] T001 [P] 新增视觉令牌模块：实现密度档位（compact/standard/comfortable）、间距/圆角/卡片内边距/设置行高/字阶/行高系数等令牌与取值函数，位于 `entry/src/main/ets/common/VisualTokens.ets`
- [X] T002 [P] 新增纯函数表面计算模块：实现表面/柔和表面/强表面/边缘色/效果参数/模糊/遮罩计算，输入解析后的调色板与表面配置，位于 `entry/src/main/ets/common/SurfaceEngine.ets`
- [X] T003 [P] 新增背景预设模块：定义纯色/渐变/纹理/自定义图片背景预设及解析与回退，位于 `entry/src/main/ets/common/Backgrounds.ets`
- [X] T004 [P] 新增动效与触感偏好模块：提供全局 reduceMotion/haptic 偏好同步与受控动效时长/曲线辅助，位于 `entry/src/main/ets/common/MotionPrefs.ets`

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: 完成主题注册表、设置单一权威定义、编解码升级、Store 接入与共享 UI 原语；这是所有用户故事的前置条件。

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

- [X] T005 升级主题引擎：扩展 `McPalette` 语义令牌，为 paper/mist/night/sand/fog 建立浅/深配对 `ThemeSpec` 注册表，实现外观模式解析、强调色叠加与可读性对比度保障，保留现有 `palette()`/`isNight()`/`glass*`/`motion*` 兼容导出，位于 `entry/src/main/ets/common/Theme.ets`
- [X] T006 新增设置权威定义：集中定义设置项/分组/页面归属/默认值/枚举或范围校验/中英文标签与说明/当前值摘要/搜索关键词/重置归属/可移植字段，位于 `entry/src/main/ets/model/SettingSchema.ets`
- [X] T007 重构设置编解码：消费 `SettingSchema`，增加 schema v2 与 v1 迁移（`appearanceMode`/`autoTheme`/旧键/glow 多态），修复 `proxy` 未序列化与 `glow` 读回不一致，新增便携配置导出/导入、布局重置与新增字段定义，位于 `entry/src/main/ets/model/SettingsCodec.ets`
- [X] T008 接入全局状态：在 `AppStore` 新增 `appearanceMode/accentMode/accentHex/bgSource/bgPreset/density/lineHeightScale/reduceMotion/haptic/layoutPreset/quickOrder/systemDark` 字段与兼容迁移，接入解析后的调色板/模式缓存、背景与强调色解析入口、Surface 委托、动效/触感同步、布局与快捷入口基础方法，位于 `entry/src/main/ets/model/Store.ets`
- [X] T009 创建共享 UI 原语：实现 `McCard` 卡片容器与 `McSettingRows.ets` 中的分组标题/页面标题/开关行/跳转行/选择行/输入行/滑块行/空态，统一消费主题、表面引擎与视觉令牌，位于 `entry/src/main/ets/common/McCard.ets` 与 `entry/src/main/ets/common/McSettingRows.ets`
- [X] T010 [P] 接入偏好与兼容转发：`Haptic.ets` 反馈函数受触感开关控制；`Theme.ets` 动效辅助转发到 `MotionPrefs` 以响应减弱动效，位于 `entry/src/main/ets/common/Haptic.ets` 与 `entry/src/main/ets/common/Theme.ets`
- [X] T011 接入壳层：`Index.ets` 监听系统深浅色并更新 `AppStore.systemDark`，按 `appearanceMode`/解析后主题设置状态栏与沉浸式外观，背景层改用 `Backgrounds` 预设解析并安全回退，同步动效/触感偏好，位于 `entry/src/main/ets/pages/Index.ets`

**Checkpoint**: Foundation ready - user story implementation can now begin

---

## Phase 3: User Story 1 - 统一且完整的主题外观 (Priority: P1) 🎯 MVP

**Goal**: 所有内置、自定义与壁纸主题在浅色/深色下表面、文字、语义状态色、图表、导航与浮层一致。

**Independent Test**: 切换每套主题及关注系统/浅色/深色，浏览主页、赛程、积分榜、探索、个人中心和设置页，检查卡片/导航/按钮/图表/弹层/状态栏是否统一；自定义与壁纸主题表面不退化。

### Tests for User Story 1

- [X] T012 [P] [US1] 新增主题与表面单测：覆盖每套内置主题浅/深配对完整、外观模式解析、强调色可读性、`custom/wall` 表面不退化与 `SurfaceEngine` 边界，位于 `entry/src/test/LocalUnit.test.ets`

### Implementation for User Story 1

- [X] T013 [US1] 替换视图内硬编码语义色/状态色为 `McPalette` 语义令牌，覆盖 `entry/src/main/ets/view/HomePage.ets`、`entry/src/main/ets/view/FixturesPage.ets`、`entry/src/main/ets/view/StandingsPage.ets`、`entry/src/main/ets/view/SquadPage.ets`、`entry/src/main/ets/view/ProfilePage.ets`
- [X] T014 [US1] 更新通用控件与图表对主题解析结果的响应：`McButton`/`McChip`/`DataStatusBar`/`RadarChart`/`RadarCompareChart`/`ValueChart`/`DataFlashOverlay`/`ConfettiOverlay` 使用语义令牌并监听 `theme/appearanceMode/accentMode/accentHex`，位于 `entry/src/main/ets/common/`
- [X] T015 [US1] 更新 `SettingsPage` 主题区：主题预览卡改为读取 `ThemeSpec` 注册表而非硬编码色值，提供跟随系统/浅色/深色外观模式选择与字号，位于 `entry/src/main/ets/view/SettingsPage.ets`
- [X] T016 [US1] 更新 `FloatingDock` 与导航表面/边框/选中态使用解析后调色板与 `SurfaceEngine`，确保深色/自定义/壁纸主题一致，位于 `entry/src/main/ets/view/FloatingDock.ets`

**Checkpoint**: User Story 1 独立可验证

---

## Phase 4: User Story 2 - 强调色与背景个性化 (Priority: P1)

**Goal**: 用户可选择强调色来源（主题/预设/主队色/壁纸取色）与背景预设/自定义壁纸，实时预览并持久化。

**Independent Test**: 在主题与壁纸页切换强调色来源与背景预设，观察按钮/选中态/导航/Hero/图表/背景实时更新；对比度不足自动校正；重启保留；恢复默认外观不影响其他数据。

### Tests for User Story 2

- [X] T017 [P] [US2] 新增强调色与背景单测：覆盖预设/主队缺失回退/壁纸取色、可读性校正、背景预设解析与非法回退、配置持久化，位于 `entry/src/test/LocalUnit.test.ets`

### Implementation for User Story 2

- [X] T018 [US2] 在 `Store` 完成强调色与背景行为：主队主色读取与缺失回退、壁纸取色、强调色/背景缓存与失效、`clearBackground` 异常不再写入无关状态，位于 `entry/src/main/ets/model/Store.ets`
- [X] T019 [US2] `Index.backgroundLayer` 接入 `Backgrounds`：支持主题/纯色/渐变/纹理/自定义照片来源切换、壁纸文件缺失回退预设/主题，保留遮罩/模糊/氛围光，位于 `entry/src/main/ets/pages/Index.ets`
- [X] T020 [US2] 在外观页实现强调色与背景 UI：主题页增加强调色来源芯片/预设色板/主队色/壁纸取色与实时预览；壁纸页增加背景来源/预设网格/遮罩/氛围光/恢复默认，位于 `entry/src/main/ets/view/SettingsPage.ets`

**Checkpoint**: User Story 2 独立可验证

---

## Phase 5: User Story 3 - 界面密度、可读性与动效偏好 (Priority: P2)

**Goal**: 密度/行高/字号/减弱动效/触感偏好可调并统一作用于共享组件与核心页面。

**Independent Test**: 切换密度与行高/字号，检查卡片内边距、列表行高、设置行与文字层级同步变化且不溢出；开启减弱动效与关闭触感后行为符合预期；重启保留。

### Tests for User Story 3

- [X] T021 [P] [US3] 新增视觉令牌与动效偏好单测：覆盖三档密度令牌、字阶/行高系数、`MotionPrefs` 开关与时长辅助，位于 `entry/src/test/LocalUnit.test.ets`

### Implementation for User Story 3

- [X] T022 [US3] 将密度/字阶/圆角/间距令牌应用到共享组件与设置页面：`McCard`、`McSettingRows`、`SettingsPage` 及各 `view/settings/*` 页面替换硬编码 padding/radius/fontSize
- [X] T023 [US3] 将密度与字阶令牌应用到核心业务视图：`entry/src/main/ets/view/HomePage.ets`、`FixturesPage.ets`、`StandingsPage.ets`、`SquadPage.ets`、`TeamDataPage.ets`、`ClubPage.ets`、`NewsPage.ets`、`ExplorePage.ets`、`ProfilePage.ets`、`FloatingDock.ets`
- [X] T024 [US3] 在材质与动效设置页接入密度/行高/减弱动效/触感开关，并让 `Index` 页面切换、`FloatingDock`、`ConfettiOverlay`、`DataFlashOverlay`、`LottieView` 响应减弱动效、`Haptic` 响应触感开关，位于 `entry/src/main/ets/view/SettingsPage.ets`、`entry/src/main/ets/pages/Index.ets`、`entry/src/main/ets/common/`

**Checkpoint**: User Story 3 独立可验证

---

## Phase 6: User Story 4 - 布局与导航自定义 (Priority: P2)

**Goal**: 首页卡片、导航模式/模块、快捷入口支持排序与显隐，提供内置布局预设与恢复默认。

**Independent Test**: 调整首页卡片/导航/快捷入口顺序或显隐、套用默认/观赛/极简预设，返回主界面验证；重启保持；恢复默认布局不影响其他设置；不同断点下布局自适应。

### Tests for User Story 4

- [X] T025 [P] [US4] 新增布局单测：覆盖预设应用后约束满足、`quickOrder` 去重/过滤、手动修改置 `layoutPreset=custom`、恢复默认布局，位于 `entry/src/test/LocalUnit.test.ets`

### Implementation for User Story 4

- [X] T026 [US4] 在 `StoreConfig` 增加布局预设注册表与快捷入口默认 key 顺序；在 `Store` 实现预设应用、恢复默认布局、快捷入口排序/显隐合并、手动修改标记 `custom`，位于 `entry/src/main/ets/model/StoreConfig.ets` 与 `entry/src/main/ets/model/Store.ets`
- [X] T027 [US4] 升级 `SettingsDockPage` 为“布局与导航”：新增布局预设芯片、首页卡片顺序/显隐管理（至少保留 1 张）、快捷入口顺序/显隐管理、保留导航模式与模块顺序/显隐，位于 `entry/src/main/ets/view/settings/SettingsDockPage.ets`
- [X] T028 [US4] 更新 `HomePage` 快捷入口按 `quickOrder` 顺序渲染并在编辑模式支持顺序调整；确认 `FloatingDock`/`Index` 使用自定义导航顺序且手机/平板/宽屏自适应一致，位于 `entry/src/main/ets/view/HomePage.ets`、`entry/src/main/ets/view/FloatingDock.ets`、`entry/src/main/ets/pages/Index.ets`

**Checkpoint**: User Story 4 独立可验证

---

## Phase 7: User Story 5 - 设置搜索、分组体验与配置备份 (Priority: P2)

**Goal**: 设置可搜索/分组统一/摘要清晰；配置可导出为白名单文本并从文本/剪贴板导入恢复；重置范围安全。

**Independent Test**: 搜索“深色/密度/导航”等快速定位；导出配置→重置外观→导入恢复；非法/未知/越界文本安全处理；重置外观/布局不影响收藏/已读/缓存等数据。

### Tests for User Story 5

- [X] T029 [P] [US5] 新增搜索与便携配置单测：覆盖中英文搜索/空结果、导出仅含可移植键、合法/非法/未知/越界/版本不兼容导入、非可移植字段不被覆盖，位于 `entry/src/test/LocalUnit.test.ets`

### Implementation for User Story 5

- [X] T030 [US5] 重构 `SettingsPage` 根页：顶部搜索框与结果列表（分组/标题/摘要/跳转）、外观/布局/通知与数据/备份与关于分组卡片，使用 `McCard`/`McSettingRows` 并接入备份入口；`ProfilePage.openSettings` 支持 `backup` 与搜索定位跳转，位于 `entry/src/main/ets/view/SettingsPage.ets` 与 `entry/src/main/ets/view/ProfilePage.ets`
- [X] T031 [US5] 重构设置子页使用共享原语与当前值摘要：`SettingsNotifyPage`、`SettingsLivePage`、`SettingsNamesPage`、`SettingsDataPage`、`SettingsAboutPage`，并更新重置说明/范围入口，位于 `entry/src/main/ets/view/settings/`
- [X] T032 [US5] 新增配置备份页：导出生成便携 JSON 并写入剪贴板、文本区可编辑、导入读取剪贴板/文本并校验应用、展示成功数量/忽略项/错误反馈；在 `SettingsPage` 与 `ProfilePage` 注册页面标题与路由，位于 `entry/src/main/ets/view/settings/SettingsBackupPage.ets`
- [X] T033 [US5] 补充/整理新增设置、主题、背景、密度、布局、备份、搜索相关中英文文案并确保语言切换刷新设置中心与搜索摘要，位于 `entry/src/main/ets/common/I18n.ets` 与 `entry/src/main/resources/base/element/string.json`、`entry/src/main/resources/en_US/element/string.json`

**Checkpoint**: User Story 5 独立可验证

---

## Phase 8: User Story 6 - 设置基础设施可靠且易扩展 (Priority: P3)

**Goal**: 设置项单一权威定义可靠覆盖、旧版迁移与异常处理安全、主题/表面逻辑解耦可测、重复设置样式消除。

**Independent Test**: 修改代理地址/发光开关/自定义主题后重启值正确；模拟损坏旧配置可安全加载；核对所有持久化设置均在 schema 中登记且新增设置只改一处定义；设置相关页面复用共享原语。

### Tests for User Story 6

- [X] T034 [P] [US6] 新增 schema 完整性与迁移/重置单测：覆盖全部持久化字段均在 `SettingSchema` 中定义、v1→v2 迁移、`proxy`/`glow` 往返、损坏 JSON 安全回退、外观/布局/全部重置边界，位于 `entry/src/test/LocalUnit.test.ets`

### Implementation for User Story 6

- [X] T035 [US6] 审计并加固设置定义与编解码：`SettingSchema` 覆盖所有持久化设置（含新字段与兼容项），`SettingsCodec` 对未知字段/缺失字段/错误类型/越界值统一处理且不产生无关状态副作用，位于 `entry/src/main/ets/model/SettingSchema.ets` 与 `entry/src/main/ets/model/SettingsCodec.ets`
- [X] T036 [US6] 清理重复实现与耦合：移除设置相关页面剩余重复 `sectionTitle`/`switchRow`/`inputRow`/`entryRow` 构建器并改用共享原语；确认 `Store` 主题/表面/强调色计算委托给 `Theme`/`SurfaceEngine` 并正确缓存，位于 `entry/src/main/ets/view/SettingsPage.ets`、`entry/src/main/ets/view/settings/`、`entry/src/main/ets/model/Store.ets`

**Checkpoint**: User Story 6 独立可验证

---

## Phase 9: Polish & Cross-Cutting Concerns

**Purpose**: 清理剩余硬编码、服务卡片协调配色、文档与变更记录、静态检查。

- [X] T037 [P] 全视图清理剩余硬编码卡片表面链与语义色（重点 `HomePage`、`ProfilePage`、`ExplorePage`、`TeamDataPage`、`ClubPage`、`NewsPage`），优先替换为 `McCard`/令牌
- [X] T038 [P] 服务卡片与主应用浅/深色协调：`Store` 写入当前解析主题的卡片配色缓存供 `EntryFormAbility` 传递，`NextMatchCard` 使用序列化配色替代固定十六进制色，位于 `entry/src/main/ets/widget/pages/NextMatchCard.ets`、`entry/src/main/ets/entryformability/EntryFormAbility.ets`、`entry/src/main/ets/model/Store.ets`
- [X] T039 [P] 更新文档与变更记录：补充新模块/设置 schema/个性化能力到 `docs/ARCHITECTURE.md`、`docs/DATA.md`、`README.md`、`README_EN.md` 与 `CHANGELOG.md` 的 `[Unreleased]`
- [X] T040 [P] 对本次改动文件运行 `arkts_check` 并修复静态检查问题（含新增模块与修改视图）

---

## Phase 10: Verification

<!-- verification_scope: build+ui -->

**Purpose**: Build, deploy, and UI-verify the implemented feature

- [X] T041 Build project and fix any compilation errors (invoke `devecocli build`; iterate fix → build until success)
- [X] T042 Deploy application to device/emulator (invoke `devecocli run --skip-build`)
- [X] T043 Run UI verification against deployed application (invoke verify_ui)

---

## 📊 Dependency Graph

```mermaid
graph TD
  Setup["Phase 1 Setup (T001-T004)"] --> Foundational["Phase 2 Foundational (T005-T011)"]
  T001 --> T005
  T002 --> T005
  T004 --> T005
  T001 --> T009
  T005 --> T006
  T005 --> T009
  T005 --> T010
  T006 --> T007
  T007 --> T008
  T008 --> T011
  T003 --> T011
  T004 --> T011
  T009 --> US1["Phase 3 US1 (T012-T016)"]
  T011 --> US1
  US1 --> US2["Phase 4 US2 (T017-T020)"]
  US2 --> US3["Phase 5 US3 (T021-T024)"]
  US3 --> US4["Phase 6 US4 (T025-T028)"]
  US4 --> US5["Phase 7 US5 (T029-T033)"]
  US5 --> US6["Phase 8 US6 (T034-T036)"]
  US6 --> Polish["Phase 9 Polish (T037-T040)"]
  Polish --> Verify["Phase 10 Verification (T041-T043)"]
```

## ⚡ Parallel Execution Guide

| Phase | Tasks | Required Files | Execution Notes |
|---|---|---|---|
| Setup | T001, T002, T003, T004 | `common/VisualTokens.ets`, `common/SurfaceEngine.ets`, `common/Backgrounds.ets`, `common/MotionPrefs.ets` | 四个新文件互不依赖，可并行创建；保持纯逻辑/可单测 |
| Foundational | T005 → T006 → T007 → T008 → T011；T009、T010 可与 T006 后并行 | `common/Theme.ets`, `model/SettingSchema.ets`, `model/SettingsCodec.ets`, `model/Store.ets`, `common/McCard.ets`, `common/McSettingRows.ets`, `common/Haptic.ets`, `pages/Index.ets` | T005/T006/T007/T008/T011 串行推进；T009/T010 只依赖 T001/T004/T005，可与 T007/T008 并行 |
| US1 | T012 与 T013-T016 的测试先行；T014、T016 可在 T013 后并行 | `entry/src/test/LocalUnit.test.ets`, `view/HomePage.ets`, `view/FixturesPage.ets`, `view/StandingsPage.ets`, `view/SquadPage.ets`, `view/ProfilePage.ets`, `common/*`, `view/SettingsPage.ets`, `view/FloatingDock.ets` | 测试先写并预期失败；T013/T015 改同一批页面前先与 T014 的 common 契约对齐；T016 与 T015 文件不冲突可并行 |
| US2 | T017 先行；T018→T019→T020 串行 | `entry/src/test/LocalUnit.test.ets`, `model/Store.ets`, `pages/Index.ets`, `view/SettingsPage.ets` | 依赖 US1 主题契约；Store/Index/SettingsPage 需串行避免冲突 |
| US3 | T021 先行；T022、T023 可并行（不同文件）；T024 依赖 T022/T023 | `entry/src/test/LocalUnit.test.ets`, `common/*`, `view/settings/*`, `view/*`, `pages/Index.ets` | T022 与 T023 修改文件集合不重叠可并行；T024 收口设置开关与动效行为 |
| US4 | T025 先行；T026→T027→T028 串行 | `entry/src/test/LocalUnit.test.ets`, `model/StoreConfig.ets`, `model/Store.ets`, `view/settings/SettingsDockPage.ets`, `view/HomePage.ets`, `view/FloatingDock.ets`, `pages/Index.ets` | 依赖设置 schema/Store 字段；保持现有导航约束（home/settings 固定、2-5 项） |
| US5 | T029 先行；T030/T031/T032 可并行（文件不同，但 T032 路由需与 T030 对齐）；T033 依赖 UI 标签确定 | `entry/src/test/LocalUnit.test.ets`, `view/SettingsPage.ets`, `view/ProfilePage.ets`, `view/settings/*`, `common/I18n.ets`, 资源字符串 | T030/T031 不重叠文件可并行；T032 新建文件可并行，路由注册与 T030 串行确认 |
| US6 | T034 先行；T035→T036 串行 | `entry/src/test/LocalUnit.test.ets`, `model/SettingSchema.ets`, `model/SettingsCodec.ets`, `view/SettingsPage.ets`, `view/settings/*`, `model/Store.ets` | 收口审计，替换剩余重复构建器 |
| Polish | T037, T038, T039, T040 可并行（不同文件集合） | `view/*`, `widget/pages/NextMatchCard.ets`, `entryformability/EntryFormAbility.ets`, `docs/*`, `README*.md`, `CHANGELOG.md` | T040 静态检查应在实现改动基本完成后再运行，必要时串行修复 |
| Verification | T041→T042→T043 串行 | 整个工程 | 先构建修复，再部署，最后按用户故事执行 UI 验证 |

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: 无依赖，可立即开始
- **Foundational (Phase 2)**: 依赖 Setup 完成，阻塞所有用户故事
- **User Stories (Phase 3-8)**: 均依赖 Foundational 完成；按优先级 P1→P2→P3 串行推进
- **Polish (Phase 9)**: 依赖所有用户故事完成
- **Verification (Phase 10)**: 依赖 Polish 完成

### User Story Dependencies

- **US1 (P1)**: Foundational 后即可开始，无其他故事依赖
- **US2 (P1)**: 依赖 US1 的主题解析/表面契约，独立测试强调色与背景
- **US3 (P2)**: 依赖 US1/US2 的令牌与主题基础，独立测试密度/可读性/动效
- **US4 (P2)**: 依赖 Foundational 的设置字段与 US3 的密度令牌，独立测试布局导航
- **US5 (P2)**: 依赖 Foundational 的 schema/便携编解码，独立测试搜索与备份
- **US6 (P3)**: 依赖 US1-US5 完成，收口单一定义与去重

### Within Each User Story

- 测试任务先行并确保覆盖关键纯逻辑
- 数据/Store 逻辑在 UI 集成前完成
- 核心实现完成后进行页面集成与设置入口接入
- 每个故事在 Checkpoint 处独立验证后再进入下一优先级

### Parallel Opportunities

- Setup：T001-T004 四个不同新文件可同时进行
- Foundational：T009/T010 可与 T006 后的 T007/T008 并行
- US1：T014（common）与 T016（FloatingDock）可在 T013 后并行
- US3：T022（共享组件/设置页）与 T023（核心视图）文件集合不重叠，可并行
- US5：T030（SettingsPage/ProfilePage）、T031（设置子页）、T032（新建备份页）可并行
- Polish：T037/T038/T039 不同文件集合可并行；T040 在实现完成后运行

---

## Parallel Example

```text
# Setup 阶段并行创建四个独立基础模块：
Task: "T001 VisualTokens.ets"
Task: "T002 SurfaceEngine.ets"
Task: "T003 Backgrounds.ets"
Task: "T004 MotionPrefs.ets"

# Foundational 后期可并行：
Task: "T009 McCard.ets / McSettingRows.ets"
Task: "T010 Haptic.ets / Theme.ets 动效转发"
```

## Implementation Strategy

### MVP First (User Story 1 Only)

1. 完成 Phase 1 Setup 与 Phase 2 Foundational
2. 完成 Phase 3 US1
3. **STOP and VALIDATE**: 主题/深浅色/自定义/壁纸表面一致性单测与真机验证
4. 继续 US2 强调色与背景，形成外观 MVP

### Incremental Delivery

1. Setup + Foundational → 主题/设置/共享组件底座就绪
2. US1 → 统一主题外观（MVP）
3. US2 → 强调色与背景个性化
4. US3 → 密度/可读性/动效偏好
5. US4 → 布局与导航自定义
6. US5 → 设置搜索/分组/配置备份
7. US6 → 基础设施审计与去重
8. Polish → 硬编码清理、服务卡片协调、文档、静态检查
9. Verification → 构建、部署、真机 UI 验证

---

## Notes

- [P] 任务 = 不同文件、无未完成依赖；同一文件任务需串行
- [Story] 标签映射到 `spec.md` 用户故事，便于追溯
- 每个故事完成后在 Checkpoint 独立验证，避免跨故事回归堆积
- 构建/部署/UI 验证在 Phase 10 由 `spec-verify` 子代理执行；本任务列表仅包含实现与验证任务
- 变更应保持旧键兼容与数据安全，不提交/不修改用户敏感数据与缓存内容到导出配置
