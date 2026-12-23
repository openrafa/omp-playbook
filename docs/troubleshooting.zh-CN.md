# 源码级踩坑与故障排查

[English](troubleshooting.md) · [中文](troubleshooting.zh-CN.md)

以下条目均来自日常实测与 OMP 源码核验。

## 1. `providers.default` 不生效

在 `config.yml` 里写 `providers.default` 既不生效也不报错。默认模型必须写在 `modelRoles.default`：

```yaml
modelRoles:
  default: <provider>/<model>:<thinking-level>
```

验收时用 `omp --mode json --no-session --auto-approve -p 'Reply with exactly OK.'` 读取 assistant 消息里的 `provider` 与 `model`。

## 2. `config.yml` 里的 `mcp.mcpServers` 是死配置

OMP 只从 `<agentDir>/mcp.json`（用户级）或 `<cwd>/.omp/mcp.json`（项目级）读取 MCP 服务定义。写在 `config.yml` 的 `mcp.mcpServers` 下会静默忽略。

## 3. 空白名单表示“不限制”，而不是“零项”

- `mcp.allowedServers: []` 表示允许**全部**已定义服务。需要零 MCP 时，请写未注册的哨兵名（例如 `[__none__]`）。
- `skills.includeSkills: []` 同理表示**不过滤**（项目级 `.omp/config.yml` 写了空列表会反向冲掉更严格的筛选）。

## 4. 在 OMP 会话内跑裸 `omp` 会继承环境变量

运行中的 OMP 会话会导出 `PI_PROFILE`、`PI_CODING_AGENT_DIR` 和 `OMP_PROFILE`。在会话内 shell 直接执行裸 `omp`，可能把 `omp config path` 或 RPC 探测悄悄指向非默认实例。检查默认实例前先清变量：

```sh
env -u PI_PROFILE -u PI_CODING_AGENT_DIR -u OMP_PROFILE \
  omp --mode rpc --no-session --no-tools </dev/null \
  | grep -o '"skill:[a-z0-9-]*"' | sort -u
```

## 5. `auth-broker` 凭据优先级与启动快照缓存

启用 `omp auth-broker` 后常见的三类坑：

- **追加新 Key 不等于撤销旧 Key**：再次 login 不同 API Key 可能在 `auth_credentials` 里保留多条活动行。轮换时必须停用旧行，或在 broker 对应的同一库中 logout 后再 login。
- **`.env` 不会压过已存的 `login` 行**：除非在 `models.yml` 中显式写了 `apiKey: ENV_NAME` 覆盖，否则已存的 `source: login` 凭据优先于普通环境变量。
- **启动快照缓存（`auth-broker-snapshot.enc`）**：即使 broker 在线，客户端启动也会先读取未过期的加密快照（默认 60 分钟 TTL）再后台刷新。短命命令（如 `omp token`）可能在后台校验完成前返回旧 Key。
  - 先修权威 DB 中的旧活动行。
  - 需要新进程立刻避开旧缓存时，启动时设置 `OMP_AUTH_BROKER_SNAPSHOT_TTL_MS=0`，或停止受影响客户端后清理其旧快照文件。
- **命令作用域注意**：`omp auth-broker login/logout/serve` 操作的是当前命令环境选中的本地 DB，执行中央库轮换前确认目录与运行中的 broker 一致。

诊断时不要粘贴或输出原始 `/v1/snapshot`、DB 凭据正文或 `omp token --raw`。

## 6. 升级 OMP 后 broker 版本不一致

`brew upgrade can1357/tap/omp` 更新磁盘二进制后，`launchd` 托管的旧进程可能仍在跑旧版本。选空闲时段重启：

```zsh
launchctl kickstart -k "gui/$(id -u)/dev.omp.auth-broker"
sleep 3
omp auth-broker status
```

## 7. `modelRoles.default` 与 `/settings` 面板现象

- `omp config get modelRoles.default` 会报 `Unknown setting`；改默认模型请直接编辑 `config.yml`。
- 已打开的 `/settings` 搜索面板会缓存显示行；通过 CLI 或编辑器改完配置后，关闭再重开面板（或重启会话）再确认。
- 即使以只读 `--config` overlay 启动，在交互界面里修改的持久化设置仍会写回全局 YAML 文件。

## 8. 自定义 OpenAI 兼容端点未配 tool parser

如自建 vLLM 未启用 tool parser，带 `tools` 的请求会返回 HTTP 400。修复方式是在 `models.yml` 对应模型条目的**顶层**设置 `supportsTools: false`，写进 `compat:` 不生效。模型 ID 以服务端 `GET /v1/models` 返回的 `data[].id` 为准。

## 9. 包装技能不出现在模型可见清单

在 frontmatter 中声明了 `disable-model-invocation: true` 的包装技能，不会出现在 RPC 探测返回的模型可见清单中。这是预期设计，不是加载失败。
