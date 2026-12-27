# Contributing / 参与贡献

感谢你愿意参与改进 MatchdaySiu！提交 Issue 或 Pull Request 前请阅读以下约定。

## 开发环境

- DevEco Studio（支持 API 26）
- HarmonyOS 26.0.0 SDK
- Node.js 与 Hvigor（随 DevEco Studio 提供）

## 本地开发

```bash
git clone https://github.com/FakeCarinoS/MatchdaySiu.git
cd MatchdaySiu
```

1. 用 DevEco Studio 打开工程，等待依赖同步。
2. 在 `File > Project Structure > Signing Configs` 中启用 **Automatically generate signature**。
3. 构建与运行：

   ```bash
   devecocli build
   devecocli run --skip-build
   ```

4. 提交前确认 `devecocli build` 通过；修改 `.ets` 时可先运行 ArkTS 静态检查。

## 代码约定

- 遵循 ArkTS 严格模式：禁止 `any` / `unknown`、类型断言、动态属性访问、无类型对象字面量。
- 状态管理统一使用 V2（`@ComponentV2` + `@Local` / `@Param` / `@ObservedV2` / `@Trace`），不要在同一个 struct 中混用 V1 / V2 装饰器。
- 新增界面文案必须同时提供中英文，通过 `common/I18n.ets` 中的 `t(zh, en)` 输出。
- 纯逻辑优先放入不依赖系统 Kit 的模块（如 `service/IcsFormat.ets`），并补充 Hypium 单测。
- 不提交 `.deveco/`、构建产物、签名证书、密码或 token。

## Git 工作流

- `main` 为受保护分支，始终可发布：禁止直接推送与强制推送，需通过 PR（squash merge）合入，且 CI `Repository Checks` 通过。
- 分支命名：`feature/xxx`、`fix/xxx`、`docs/xxx`、`chore/xxx`，从最新 `main` 拉出，合入后自动删除。
- 提交信息使用 Conventional Commits，例如 `feat(dock): add arc menu`、`fix: correct calendar date filter`、`docs: update releasing guide`。
- 每个 PR 聚焦单一目的，并在描述中说明改动内容、验证方式与截图（如涉及 UI）。
- 克隆后启用仓库钩子（拦截 `.deveco/`、构建产物、签名材料与含签名配置的 `build-profile.json5`）：
  ```bash
  git config core.hooksPath .githooks
  ```
- 用户可见变更需在 `CHANGELOG.md` 的 `## [Unreleased]` 下登记；发布流程见 [docs/RELEASING.md](docs/RELEASING.md)。

## 数据与素材

- 请勿提交新的第三方版权素材（队徽、新闻、球员照片等），除非明确说明授权来源。
- 更新内嵌数据快照时，请同步更新 `CHANGELOG.md` 与 `docs/DATA.md` 中的生成时间与统计信息。

## 行为准则

参与本项目即表示同意遵守 [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md)。
