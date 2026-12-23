# OMP Playbook

[English](README.md) · [中文](README.zh-CN.md)

一份面向实战的 **[OMP (Oh My Pi)](https://oh-my-pi.dev)** 单一实例使用与运维手册：**只保留一个默认实例（`~/.omp/agent/`），默认零常驻 MCP，通过只读 `--config` Overlay 按场景切换工具。**

这不是一套泛泛而谈的“通用 AI 方法论”，而是经历两次架构收敛、长期日常使用和源码级排障后沉淀下来的具体实践。

## 核心取舍

1. **默认零 MCP 开销**：全局 `mcp.allowedServers: [__none__]`，裸 `omp` 启动干净、无无关工具干扰。
2. **换场景只换工具，不切会话、不绑模型**：薄壳函数（`ompc`、`ompm`、`ompl`、`ompg`）只追加 `--config`，会话全部留在同一实例，模型订阅由全局 `modelRoles` 统一控制。
3. **技能单一事实来源**：所有技能平铺在 `~/.agents/skills/`，按需通过 `--skills`、`--skill` 或 overlay 的 `customDirectories` 筛选。
4. **单一凭据底座**：macOS 上用 `launchd` 常驻 `omp auth-broker`，避免多副本同步 OAuth refresh token 与 API Key。

## 文档索引

| 主题 | 中文 | English |
| --- | --- | --- |
| 架构演进（多工具 → 多 Profile → 单一实例 + Overlay） | [evolution.zh-CN.md](docs/evolution.zh-CN.md) | [evolution.md](docs/evolution.md) |
| 配置、Overlay、auth-broker 运维、跨应用委派与会话管理 | [playbook.zh-CN.md](docs/playbook.zh-CN.md) | [playbook.md](docs/playbook.md) |
| 源码级踩坑与故障排查 | [troubleshooting.zh-CN.md](docs/troubleshooting.zh-CN.md) | [troubleshooting.md](docs/troubleshooting.md) |

## 脱敏模板

按需复制并替换占位符，切勿提交真实配置：

- [`templates/config.yml.example`](templates/config.yml.example) — 全局默认实例配置（`~/.omp/agent/config.yml`）
- [`templates/mcp.json.example`](templates/mcp.json.example) — 集中管理的 MCP 目录（`~/.omp/agent/mcp.json`）
- [`templates/overlays/`](templates/overlays/) — 只读场景叠加层（`code.yml`、`knowledge.yml`、`lite.yml`、`delegate.yml`）
- [`templates/shell/omp-overlays.zsh`](templates/shell/omp-overlays.zsh) 与 [`omp-overlays.fish`](templates/shell/omp-overlays.fish) — 参数透传的薄壳入口函数
- [`templates/launchd/dev.omp.auth-broker.plist.example`](templates/launchd/dev.omp.auth-broker.plist.example) — macOS `auth-broker` 常驻模板

## 配套开源 Skills

可独立安装的跨运行时 Agent Skills 见 [`openrafa/skills`](https://github.com/openrafa/skills)（`npx skills add openrafa/skills`）。

## 校验

```bash
bash scripts/validate.sh
```

## 许可

MIT + NO CLAUDE License（[MITNC-1.0](LICENSE)，`LicenseRef-MITNC-1.0`）— Copyright (c) 2026 [Cyame](https://github.com/Cyame)。
