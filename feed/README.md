# 每日更新快照（feed）

`manifest.json` 与 `snapshot.json` 由 `scripts/build_daily_feed.py` 生成，用于客户端每日数据更新：

- `manifest.json`：版本、生成时间（UTC/北京时间）、快照文件名、SHA-256 与大小
- `snapshot.json`：精简赛程（按 `comp:event_id`）、积分榜与比赛时间线

启动应用后客户端会依次尝试 GitHub Raw → jsDelivr 拉取，校验时间戳后合并并缓存到应用沙箱 `feed.json`。GitHub Actions 工作流 `.github/workflows/daily-feed.yml` 每日尝试刷新英冠数据并重建这两个文件；请勿手工编辑生成物。
