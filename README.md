# OMP Playbook

[English](README.md) · [中文](README.zh-CN.md)

An opinionated field manual for running **[OMP (Oh My Pi)](https://oh-my-pi.dev)** as a single, maintainable harness: **one default instance (`~/.omp/agent/`), zero always-on MCP overhead, and read-only `--config` overlays per scene.**

This is not a vague "universal AI methodology." It documents the configuration, ops workflow, and source-verified pitfalls distilled from months of daily use and two major architectural simplifications.

## Why this layout

1. **Zero ambient MCP bloat**: Global `mcp.allowedServers: [__none__]` keeps bare `omp` fast and focused.
2. **Swap tools, not sessions or models**: Thin shell functions (`ompc`, `ompm`, `ompl`, `ompg`) append `--config` only. Sessions stay in one place; model subscriptions stay in global `modelRoles`.
3. **One skills source of truth**: Every skill lives once under `~/.agents/skills/` and is filtered per scene or per invocation (`--skills`, `--skill`, or overlay `customDirectories`).
4. **One credential store**: `omp auth-broker` managed by `launchd` eliminates OAuth drift and duplicate API key copies.

## Documentation

| Guide | English | 中文 |
| --- | --- | --- |
| Architecture evolution (multi-tool → multi-profile → single-instance + overlay) | [evolution.md](docs/evolution.md) | [evolution.zh-CN.md](docs/evolution.zh-CN.md) |
| Configuration, overlays, auth-broker, delegation & session playbook | [playbook.md](docs/playbook.md) | [playbook.zh-CN.md](docs/playbook.zh-CN.md) |
| Source-verified pitfalls & troubleshooting | [troubleshooting.md](docs/troubleshooting.md) | [troubleshooting.zh-CN.md](docs/troubleshooting.zh-CN.md) |

## Templates

Copy and adapt; never commit your live files:

- [`templates/config.yml.example`](templates/config.yml.example) — global default instance (`~/.omp/agent/config.yml`)
- [`templates/mcp.json.example`](templates/mcp.json.example) — central MCP catalog (`~/.omp/agent/mcp.json`)
- [`templates/overlays/`](templates/overlays/) — read-only scene overlays (`code.yml`, `knowledge.yml`, `lite.yml`, `delegate.yml`)
- [`templates/shell/omp-overlays.zsh`](templates/shell/omp-overlays.zsh) & [`omp-overlays.fish`](templates/shell/omp-overlays.fish) — thin passthrough entrypoints
- [`templates/launchd/dev.omp.auth-broker.plist.example`](templates/launchd/dev.omp.auth-broker.plist.example) — macOS `launchd` unit for `auth-broker`

## Companion skills

Standalone, runtime-agnostic Agent Skills maintained alongside this playbook live in [`openrafa/skills`](https://github.com/openrafa/skills) (`npx skills add openrafa/skills`).

## Validation

```bash
bash scripts/validate.sh
```

## License

MIT + NO CLAUDE License ([MITNC-1.0](LICENSE), `LicenseRef-MITNC-1.0`) — Copyright (c) 2026 [Cyame](https://github.com/Cyame).
