# Architecture Evolution

[English](evolution.md) · [中文](evolution.zh-CN.md)

The current single-instance OMP layout did not start out this simple. It took two major simplifications to remove friction that only shows up after months of daily sessions.

## Stage 1 — Multi-tool layering

**Idea:** Use separate CLIs for separate strengths (a structured coding runtime, a lightweight CLI for quick edits, an orchestration plugin for model routing, and a memory-heavy harness for knowledge work), glued together with a shared `~/.agents/` skill directory and a custom profile launcher.

**Why it broke down:**
- **Maintenance tax:** Every provider change, MCP update, or skill upgrade had to be reconciled across different config schemas and runtime behaviors.
- **Unnecessary indirection:** Building a wrapper CLI to paper over incompatible flags (`--skills`, MCP toggles, config overlays) became a product of its own.
- **Context split:** Work on the same repository moved between tools with incompatible session formats.

## Stage 2 — Single runtime (`omp`), multi-`--profile` isolation

**Idea:** Standardize on one runtime (`omp`) and isolate roles with native `--profile <name>` directories (`~/.omp/profiles/<role>/agent/`). Roles covered coding, research, design, knowledge/memory, lite, and meta-configuration.

**What worked:**
- Clean per-role skill allowlists (`skills.includeSkills`) and per-role `mcp.json`.
- Centralized credential sharing via `omp auth-broker` solved OAuth token isolation across profile directories.

**Why it still hurt:**
- **Fragmented sessions:** Hundreds of sessions ended up scattered across 6+ directories. Searching or resuming work required remembering which role started the thread.
- **Duplicated state:** Adding a custom provider, rotating an MCP key, or updating `setupVersion` had to be repeated in every profile directory.
- **Model/subscription churn:** Pinning a default model per role meant changing subscriptions forced edits across every profile, even though the underlying toolset had not changed.
- **Env inheritance traps:** Running bare `omp` inside an active profile shell inherited `PI_PROFILE` and `PI_CODING_AGENT_DIR`, silently pointing diagnostics at the wrong instance.

## Stage 3 (Current) — Single instance + read-only `--config` overlays

**Idea:** Merge everything back into the single default instance `~/.omp/agent/`, default to zero MCP servers (`[__none__]`), and express scenes as tiny read-only YAML overlays (~7–10 lines each).

```text
~/.omp/
├── agent/
│   ├── config.yml          # global modelRoles, theme, auth-broker, mcp.allowedServers: [__none__]
│   ├── mcp.json            # single MCP catalog
│   ├── models.yml          # custom endpoints (optional)
│   └── sessions/           # one unified session history
└── overlays/
    ├── code.yml            # code MCPs + quota wait policy
    ├── knowledge.yml       # knowledge/publishing/map MCPs + quota wait policy
    ├── lite.yml            # zero MCP, skills off, LSP off
    └── delegate.yml        # isolated single-MCP + single-skill delegation dir

~/.agents/
└── skills/                 # single source of truth for all skills
```

## Distilled principles

1. **Isolate tools, not history:** Switch MCP servers and skill visibility per launch, not session databases.
2. **Decouple scenes from model subscriptions:** Overlays never hardcode models. Global `modelRoles` sets defaults; `--model` overrides for one session.
3. **Default closed for MCP:** Ambient MCP servers burn context and hide failure modes. Start at `[__none__]` and opt in explicitly.
4. **Delete layers when one runtime covers the job:** Thin shell functions forwarding `--config` beat custom meta-launchers and multi-directory state machines.
5. **Verify deterministically:** Check effective config and tool visibility via CLI/RPC output, not by asking the model what it thinks is loaded.
