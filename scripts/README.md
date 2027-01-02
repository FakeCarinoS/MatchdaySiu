# 脚本说明

脚本均由项目根目录执行，Python 脚本使用标准库或 Pillow。

| 脚本 | 作用 |
|---|---|
| `build_app_icon.py` | 从 `docs/design/appicon.png` 生成鸿蒙分层图标、前景/背景与启动图标（需 Pillow） |
| `build_daily_feed.py` | 从 `entry/src/main/resources/rawfile/data` 生成 `feed/snapshot.json` 与 `feed/manifest.json` |
| `fetch_eng2.py` | 增量抓取 ESPN 英冠数据并合并进内嵌快照（缓存 `.cache/eng2`） |
| `zh_names_tool.py` | 审计 / 翻译 / 合并中文名（字段、俱乐部、教练、联赛等） |
| `build_player_careers.py` | 从 Kaggle player-scores bulk zip 生成多赛季生涯与身价数据 |
| `convert_player_careers.py` | 将上游/Android 的 `player_careers.json` 转为鸿蒙数据格式 |
| `release.ps1` | 构建签名 HAP、提交版本、推送 tag 并在 GitHub 创建 Release（需 UTF-8 BOM） |

## 常用命令

```powershell
# 重新生成图标
python scripts/build_app_icon.py

# 重建每日更新快照
python scripts/build_daily_feed.py

# 手动发布新版本（先 commit 并 push main）
powershell -ExecutionPolicy Bypass -File scripts/release.ps1 -Version 0.1.7
```
