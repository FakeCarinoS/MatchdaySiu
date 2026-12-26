# 性能与质量体检记录（2026-12-27）

基于当前代码、rawfile 体积与官方文档的一次只读审计结论，以及随后落地的修复。

## 发现的瓶颈

1. **冷启动主线程阻塞**：`AppStore.init()` 在 `ready = true` 前同步读取并解析约 3.7 MB JSON（`squads.json` 854 KB、`transfers.json` 568 KB、`market_values.json` 479 KB、`hotnews.json` 478 KB、`player_names_zh.json` 350 KB、`team_stats.json` 252 KB、`player_names.json` 224 KB、`club_info.json` 115 KB、`cards.json` 94 KB、meta/standings 约 70 KB）。
2. **首屏加载过多页面模块**：`Index.ets` 静态导入全部 8 个模块页面与 `TeamPicker`，`ProfilePage` 静态导入 32 KB 的 `SettingsPage` 及其 6 个子页，首页并不需要它们。
3. **比赛详情首次打开卡顿**：`ensureTimelines()` 在点击比赛时同步解析 1.47 MB 的 `match_timeline.json`。
4. **大文件维护风险**：`FixturesPage.ets` 约 64 KB、`Store.ets` 约 52 KB（前一轮已拆分设置页与部分 Store 逻辑）。
5. **无循环依赖**：46 个 `.ets` 文件、185 条模块依赖、0 个循环依赖；核心中枢为 `Store`（29 个引用）、`Theme`（24）、`I18n`（23）。
6. **测试覆盖偏少**：仅 `IcsFormat` 有本地单测，设置编解码、名称解析、Provider 解析无覆盖。
7. **包体**：rawfile 约 17.9 MB（272 个文件），其中照片分片已按桶懒加载，仍建议定期压缩/裁剪未使用素材。

## 已实施

- 关键快照先就绪，其余数据在 `ready` 后分帧异步加载，`dataVersion` 驱动视图刷新。
- 首页保持静态加载，其余页面与设置页改为 `import lazy`。
- 补充 `NameCatalog` 本地单测（`entry/src/test/LocalUnit.test.ets`）。
- 比赛详情增加 Share Kit 分享；新增 `matchdaysiu://match/<id>` 深链。

## 后续建议

- 将 `match_timeline.json` 改为按联赛/赛事分片或 TaskPool 解析，避免首次打开详情卡顿。
- 拆 `FixturesPage.ets`（详情面板、筛选栏、月历、列表分组）。
- 补 `SettingsCodec`、Provider 解析、`IcsExport` 的本地单测与 UiTest 回归。
- 运行 `hmos-arkui-performance-analysis`、`hmos-lazy-import-analysis` 做真机 Trace 级复核。
