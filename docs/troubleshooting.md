# Troubleshooting & Source-Verified Pitfalls

[English](troubleshooting.md) · [中文](troubleshooting.zh-CN.md)

Every item below was hit in real use and checked against OMP behavior or source code.

## 1. `providers.default` is ignored

Setting `providers.default` in `config.yml` has no effect and emits no error. Set the default model under `modelRoles.default` instead:

```yaml
modelRoles:
  default: <provider>/<model>:<thinking-level>
```

Verify with `omp --mode json --no-session --auto-approve -p 'Reply with exactly OK.'` and inspect the assistant message's `provider` and `model` fields.

## 2. `mcp.mcpServers` inside `config.yml` is dead config

MCP servers are read **only** from `<agentDir>/mcp.json` (user level) or `<cwd>/.omp/mcp.json` (project level). Putting `mcp.mcpServers` inside `config.yml` silently does nothing.

## 3. Empty allowlists mean *unrestricted*, not *empty*

- `mcp.allowedServers: []` allows **all** defined servers. To allow zero servers, use an unregistered sentinel such as `[__none__]`.
- `skills.includeSkills: []` similarly means **unfiltered** (a project-level `.omp/config.yml` with an empty list will undo a tighter restriction).

## 4. Bare `omp` inside an OMP session inherits env vars

Active OMP sessions export `PI_PROFILE`, `PI_CODING_AGENT_DIR`, and `OMP_PROFILE`. Running bare `omp` inside a session's shell inherits those values, which can silently point `omp config path` or RPC probes at a non-default directory. When inspecting the default instance, clear them first:

```sh
env -u PI_PROFILE -u PI_CODING_AGENT_DIR -u OMP_PROFILE \
  omp --mode rpc --no-session --no-tools </dev/null \
  | grep -o '"skill:[a-z0-9-]*"' | sort -u
```

## 5. Auth broker credential precedence & stale snapshots

When using `omp auth-broker`:

- **Appending a key does not revoke the old one:** Calling login again with a new API key can leave multiple active rows in the broker's SQLite store (`auth_credentials`). Disable the old row or log out that provider in the broker's own store before logging in again.
- **`.env` does not override a stored `login` row:** Without an explicit `apiKey: ENV_NAME` reference in `models.yml`, a stored `source: login` key takes precedence over `.env`.
- **Startup snapshot cache (`auth-broker-snapshot.enc`):** Clients use a stale-while-revalidate encrypted snapshot (default 60-minute TTL) even when the broker is online. Short-lived commands like `omp token` can return the cached old key before background revalidation finishes.
  - Fix the authoritative DB row first.
  - For an immediate clean read, pass `OMP_AUTH_BROKER_SNAPSHOT_TTL_MS=0` (bypasses snapshot read/write for that launch) or stop affected clients and remove their stale snapshot file.
- **Local DB caveat:** `omp auth-broker login/logout/serve` acts on the local DB selected by that invocation's environment; make sure it matches the running broker's directory.

Never share or paste raw `/v1/snapshot` payloads, DB credential rows, or `omp token --raw` output.

## 6. Broker version mismatch after upgrading OMP

After `brew upgrade can1357/tap/omp`, the disk binary updates while the `launchd`-managed broker keeps running the old version. Restart it:

```zsh
launchctl kickstart -k "gui/$(id -u)/dev.omp.auth-broker"
sleep 3
omp auth-broker status
```

## 7. `modelRoles.default` and `/settings` UI quirks

- `omp config get modelRoles.default` reports `Unknown setting`; edit `config.yml` directly for `modelRoles`.
- Open `/settings` search panels cache displayed rows. After changing settings via CLI or file edit, close and reopen `/settings` (or restart the session) before trusting what the panel displays.
- Interactive `/settings` writes back to the global YAML file even when launched with a read-only `--config` overlay.

## 8. Custom OpenAI-compatible endpoints without tool parsers

If a self-hosted endpoint (for example, vLLM without a tool parser configured) rejects requests containing `tools` with HTTP 400, set `supportsTools: false` at the **top level** of the model entry in `models.yml` — placing it under `compat:` does not take effect. Always match `data[].id` from `GET /v1/models` rather than marketing aliases.

## 9. Wrapper skills missing from model-visible lists

Skills with `disable-model-invocation: true` in their frontmatter intentionally do not appear in the model-visible skill list returned by RPC probes. That is expected behavior, not a discovery failure.
