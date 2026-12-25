# 数据说明

## 内嵌快照

`entry/src/main/resources/rawfile/data/` 为 2026/27 赛季数据快照，生成于 2026-12-24（UTC+8）。

| 文件 | 内容 |
|---|---|
| `meta.json` | 赛季、赛事配置、主队列表、月度索引、数量统计 |
| `matches/YYYY-MM.json` | 按月分片的比赛赛程（2026-08 至 2027-05，共 10 个文件） |
| `standings.json` | 六项赛事积分榜 |
| `squads.json` | 各队阵容、常规首发、上一场首发与阵型坐标 |
| `club_info.json` | 俱乐部资料与荣誉室 |
| `team_stats.json` | 球队战绩卡、场均数据、榜单与总身价 |
| `transfers.json` | 转入转出名单 |
| `market_values.json` | 球员身价 |
| `cards.json` | 黄红牌数据 |
| `match_timeline.json` | 比赛事件时间线 |
| `hotnews.json` | 新闻快照 |
| `player_names.json` / `player_names_zh.json` | 球员英文 / 中文名映射 |
| `player_photos_0.json` ～ `player_photos_15.json` | 球员照片分片 |

资源目录：

- `rawfile/logos/`、`rawfile/logos_small/`：111 支球队队徽（大 / 小两套）。
- `rawfile/leagues/`：12 张联赛标志（6 项赛事各含浅色 / 深色版）。

## 数据来源与字段

- 静态快照与联网接口均来自 ESPN 公开页面 / 接口。
- 赛程时间同时提供 UTC（`start_utc`）与北京时间（`date_cst`、`time_cst`、`weekday_cst`）；`time_confirmed` 表示开球时间是否已确认。
- `is_past` 区分已结束 / 未开赛；已结束场次保留最终比分，未开赛场次保留赛程。
- 进行中的场次不写入快照，赛后可刷新纳入；欧冠尚未产生对阵的场次不包含在内。

## 更新赛季数据

当前仓库只包含数据快照，不附带抓取 / 生成脚本。更新数据时：

1. 从 ESPN 公开接口抓取本赛季五大联赛与欧冠赛程、积分榜、阵容、球队数据与新闻。
2. 按 `model/Types.ets` 中的 interface 字段结构生成对应 JSON，并保持文件名与按月分片规则不变。
3. 更新 `meta.json` 中的赛季、生成时间、月度索引与 `counts`。
4. 重新运行 `devecocli build` 并覆盖安装验证。

## 联网缓存

- 实时数据缓存位置：应用沙箱 `filesDir/live.json`。
- 缓存包含数据源、更新时间与比分 / 积分榜 / 新闻增量，不会写回 `rawfile` 快照。
- 在设置中心切换镜像、恢复默认设置或清除应用数据后，缓存会被重置或忽略。

## 版权与使用限制

应用内展示的球队名称、队徽、联赛标志、球员照片、新闻内容版权归 ESPN、各俱乐部、各联赛及相关权利人所有，本项目仅用于学习与个人使用。详见 README 中的“免责声明”章节。
