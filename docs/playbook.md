# OMP Single-Instance Playbook

[English](playbook.md) · [中文](playbook.zh-CN.md)

A practical setup guide for running OMP with one default instance (`~/.omp/agent/`), a central `mcp.json`, and read-only `--config` overlays.

## 1. Global baseline (`~/.omp/agent/`)

1. Copy [`templates/config.yml.example`](../templates/config.yml.example) to `~/.omp/agent/config.yml`.
   - Set `mcp.allowedServers: [__none__]` so bare `omp` starts with zero MCP servers. (`[]` means *unrestricted* in OMP; use an unregistered sentinel name like `__none__` and never name a real server `__none__`.)
   - Set your default model under `modelRoles.default` (for example `<provider>/<model>:<thinking-level>`).
   - Enable `auth.broker.url: http://127.0.0.1:8765` if you share credentials across processes via the broker.
2. Copy [`templates/mcp.json.example`](../templates/mcp.json.example) to `~/.omp/agent/mcp.json` and define all MCP servers in one place. Do **not** put `mcp.mcpServers` inside `config.yml` — that block is ignored.

## 2. Scene overlays (`~/.omp/overlays/`)

Copy [`templates/overlays/`](../templates/overlays/) to `~/.omp/overlays/`. Each file stays under 10 lines and only changes tool visibility or retry policy:

| Command | Overlay | What it enables |
| --- | --- | --- |
| `omp` | *(none)* | Default instance, zero MCP |
| `ompc` | `code.yml` | Coding MCP servers (e.g., docs lookup, reverse engineering) + quota reset wait policy |
| `ompm` | `knowledge.yml` | Knowledge/publishing/map MCP servers + quota reset wait policy |
| `ompl` | `lite.yml` | Zero MCP (`__none__`), `skills.enabled: false`, `lsp.enabled: false` |
| `ompg` | `delegate.yml` | Single external delegation MCP only (`enableProjectConfig: false`, `shared: false`) + isolated `skills.customDirectories` |

Overlays never pin models. When a provider hits quota or you want a different model for one run, pass `--model` directly:

```sh
ompg --model <provider>/<model>
```

### Thin shell entrypoints

Source [`templates/shell/omp-overlays.zsh`](../templates/shell/omp-overlays.zsh) or [`templates/shell/omp-overlays.fish`](../templates/shell/omp-overlays.fish). Every function only adds `--config` and forwards all other arguments verbatim:

```zsh
ompc() { omp --config "$HOME/.omp/overlays/code.yml" "$@"; }
ompm() { omp --config "$HOME/.omp/overlays/knowledge.yml" "$@"; }
ompl() { omp --config "$HOME/.omp/overlays/lite.yml" "$@"; }
ompg() { omp --config "$HOME/.omp/overlays/delegate.yml" "$@"; }
```

### Config precedence

From lowest to highest precedence:
1. Global `~/.omp/agent/config.yml`
2. Project `<cwd>/.omp/config.yml`
3. `PI_CONFIG_FILES` (colon-separated on macOS/Linux)
4. CLI `--config` (repeatable)

> Note: A later `skills.customDirectories` **replaces** earlier lists instead of merging. Scene overlays are read-only; changing settings interactively inside a session still persists to the global config file.

## 3. Ad-hoc skill and MCP selection

When you do not want a permanent overlay, filter inline:

```sh
omp --skills 'map-*,web-publish'                  # filter discovered skills
ompl --skill "$HOME/.agents/skills/web-publish"   # load one skill in lite mode
omp --only-mcp docs-lookup                        # connect one defined MCP server
```

All shared skills live once under `~/.agents/skills/` (managed via `npx skills add`). Remember that filtering `mcp.allowedServers` controls which MCP tools are exposed — it does **not** isolate OS credentials or filesystem permissions.

## 4. Cross-app delegation pattern

For workflows where OMP coordinates an external agent exposed via MCP (for example, a desktop agent helper):

1. Create an isolated overlay like [`templates/overlays/delegate.yml`](../templates/overlays/delegate.yml):
   - Allow only the delegation MCP server.
   - Set `enableProjectConfig: false` and `shared: false` so project MCP definitions cannot leak in and sessions do not share MCP processes.
   - Point `skills.customDirectories` at a dedicated folder (e.g., `~/.omp/overlays/delegate-skills/`) containing **only** a symlink to the delegation skill. Because OMP discovers skills from parent directories, this keeps unrelated sibling skills out of every other scene.
2. Keep responsibilities clear: OMP breaks down the task, writes a tight task brief (scope, target files, acceptance criteria), dispatches it, polls/reads the result artifact, and **verifies diffs and tests itself** before reporting done.
3. Only delegate directories and files you allow the external app to read; prompt instructions do not shrink OS-level folder permissions.

## 5. Auth Broker & upgrade routine (macOS)

Running `omp auth-broker serve` under `launchd` gives all OMP processes a single credential writer and prevents OAuth refresh-token races.

1. Adapt [`templates/launchd/dev.omp.auth-broker.plist.example`](../templates/launchd/dev.omp.auth-broker.plist.example) and place it at `~/Library/LaunchAgents/dev.omp.auth-broker.plist`.
2. After upgrading OMP via Homebrew, the old broker binary may stay resident in memory. Restart it during an idle window:

```zsh
brew upgrade can1357/tap/omp
omp --version
launchctl kickstart -k "gui/$(id -u)/dev.omp.auth-broker"
sleep 3
omp auth-broker status
```

Expected: `OK http://127.0.0.1:8765`, with the reported version matching `omp --version`. If it fails, inspect:

```zsh
launchctl print "gui/$(id -u)/dev.omp.auth-broker"
tail -n 50 ~/.omp/logs/auth-broker.err.log
```

## 6. Session management

All sessions live under `~/.omp/agent/sessions/<dir-encoded>/<timestamp>_<sessionId>.jsonl`.

| Action | Command |
| --- | --- |
| Pick a session (interactive) | `/resume` or `omp --resume` (`Tab` toggles all projects) |
| Resume by ID prefix | `omp --resume <id>` |
| Continue last terminal session | `omp --continue` |
| Fork current session | `/fork` |
| Clear provider state, keep file | `/fresh` |
| Export HTML / clipboard / encrypted share | `/export [path]`, `/dump`, `/share` |
| Ephemeral run (no disk session) | `omp --no-session` |

When resuming across directories:
- If the original directory was moved/deleted, OMP offers to **re-root** the session to the current directory.
- If the original directory still exists, OMP offers to **fork** it instead of mutating the old project's thread.
- In non-TTY scripts, pass an explicit session ID prefix or use `--no-session`.

## 7. Deterministic verification

Do not ask the model which skills or MCP servers are loaded. Inspect directly:

```sh
# Confirm shell functions are defined (zsh / fish)
whence -w ompc ompm ompl ompg
type -t ompc ompm ompl ompg

# Check effective MCP allowlist
omp config get mcp.allowedServers
omp config get mcp.allowedServers --config ~/.omp/overlays/delegate.yml

# List discovered skills deterministically without a model call
omp --mode rpc --no-session --no-tools </dev/null \
  | grep -o '"skill:[a-z0-9-]*"' | sort -u
```

For MCP servers, only a real tool call proves end-to-end connectivity (credentials, process startup, transport, and return payload).
