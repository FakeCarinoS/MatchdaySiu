# Security Policy / 安全策略

## 报告漏洞

请勿在公开 Issue 中披露安全漏洞。请通过 GitHub 仓库页面 `Security > Report a vulnerability` 私信维护者，或在 GitHub 个人资料中公布的联系方式私下反馈。我们会在收到报告后尽快确认并回复。

Please do not report security vulnerabilities through public issues. Use GitHub's private vulnerability reporting (`Security > Report a vulnerability`) or the contact listed on the maintainer's GitHub profile.

## 敏感信息

本仓库不包含任何签名证书、密码或 API Token：

- `build-profile.json5` 中不保留 `signingConfigs`；本地调试签名请使用 DevEco Studio 的自动签名功能。
- 请勿在 Issue、PR 或日志中粘贴 `.p12`、`.cer`、`.p7b`、密码、Personal Access Token 或设备标识。
- 如果你发现仓库历史中意外提交了敏感信息，请立即通过上述方式联系维护者，并同时吊销对应凭据。

## 支持的版本

| 版本 | 支持状态 |
|---|---|
| 0.1.x | 支持安全更新 |
