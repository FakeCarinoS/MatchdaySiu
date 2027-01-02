# Release Process / 发布流程

本项目从 `v0.1.3` 起采用标准的 Git 工作流与发布节奏，本文档说明维护者如何发布新版本。

## 分支模型

- `main`：始终可发布、受保护。只通过 Pull Request 合入（squash merge），不允许直接推送与强制推送。
- 短期分支：`feature/xxx`、`fix/xxx`、`docs/xxx`、`chore/xxx`，合入后自动删除。
- 发布以 tag `vX.Y.Z` + GitHub Release 标记，不单独开 `release/*` 分支。

## 日常开发

1. 从最新 `main` 拉分支：
   ```bash
   git checkout main
   git pull
   git checkout -b fix/some-bug
   ```
2. 修改代码，在 `CHANGELOG.md` 的 `## [Unreleased]` 下补充条目（用户可见变更必填）。
3. 提交前：
   ```bash
   arkts_check <改动的 .ets 文件>
   devecocli build
   ```
   若为 UI 改动，真机/模拟器回归并留存截图。
4. 提交（Conventional Commits，如 `fix(dock): ...`、`feat: ...`、`docs: ...`），推送分支并开 PR。
5. 等待 CI `Repository Checks` 通过，squash merge 到 `main`。

## 本地 Git 钩子

仓库自带 `.githooks/pre-commit`，会拦截本地 IDE 产物（`.deveco/`、`.homegraph/`）、构建产物/签名材料（`.hap`、`.p12` 等）以及含签名信息的 `build-profile.json5`。克隆后执行一次：

```bash
git config core.hooksPath .githooks
```

## 发布新版本

发布前先确认 `main` 干净且已同步 `origin/main`，`CHANGELOG.md` 的 `## [Unreleased]` 已写好本次变更。

### 方式一：脚本（推荐）

```powershell
powershell -ExecutionPolicy Bypass -File scripts/release.ps1 -Version 0.1.4
```

脚本会依次：校验工作区/分支 → 同步版本号（`AppScope/app.json5`、`AppInfo.ets`、README 徽章与安装包名、`CHANGELOG.md` 归档并新建 `Unreleased`）→ `devecocli build` → 还原临时签名的 `build-profile.json5` → 提交 `chore: release vX.Y.Z` → 打 tag 并推送 → 创建 GitHub Release 并上传 `MatchdaySiu-vX.Y.Z-debug.hap`。需要 `GITHUB_TOKEN` 环境变量（未设置时会尝试 `git credential`）。

### 方式二：手动

1. 修改 `AppScope/app.json5`（`versionName` / `versionCode`）、`entry/src/main/ets/common/AppInfo.ets`（`APP_VERSION` / `APP_BUILD`）、`README.md` 与 `README_EN.md` 中的版本徽章和 HAP 文件名。
2. `CHANGELOG.md` 把 `## [Unreleased]` 改为 `## [X.Y.Z] - YYYY-MM-DD`，并在其上方新增空的 `## [Unreleased]`。
3. `devecocli build`，复制 `entry/build/default/outputs/default/entry-default-signed.hap` 为 `MatchdaySiu-vX.Y.Z-debug.hap`。
4. `git checkout -- build-profile.json5` 还原临时签名配置。
5. `git add -A` → `git commit -m "chore: release vX.Y.Z"` → `git tag vX.Y.Z` → 推送 `main` 与 tag。
6. 在 GitHub Releases 新建 Release，填写 CHANGELOG 摘要并上传 HAP。

> `versionCode` 规则：`major * 10000000 + 1000000 + minor * 10000 + patch * 1000`（如 `0.1.4` → `1014000`），每次发布必须递增。

## 维护提醒

- `scripts/release.ps1` 必须保存为 **UTF-8 with BOM**，否则 Windows PowerShell 5.1 按 ANSI 解析会导致 Release「附件」中文乱码。
- 发布前如需刷新每日更新快照，先运行 `python scripts/build_daily_feed.py` 并提交 `feed/`（详见 `feed/README.md`）。
- 品牌图标修改后更新 `docs/design/appicon.png`，运行 `python scripts/build_app_icon.py` 重新生成各端图标资源。
- 使用本地签名配置构建签名 HAP 时，可通过 `git update-index --skip-worktree build-profile.json5` 避免签名信息被提交，发布后记得清除该标记。
