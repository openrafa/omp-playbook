# OMP 单一实例实战手册

[English](playbook.md) · [中文](playbook.zh-CN.md)

一份可直接落地的 OMP 配置与运维指南：单一默认实例（`~/.omp/agent/`）、集中管理 `mcp.json`、只读 `--config` Overlay 按场景切换工具。

## 1. 全局基准（`~/.omp/agent/`）

1. 将 [`templates/config.yml.example`](../templates/config.yml.example) 复制到 `~/.omp/agent/config.yml`。
   - 设置 `mcp.allowedServers: [__none__]`，让裸 `omp` 默认不连任何 MCP。（在 OMP 里 `[]` 表示**不限制**；用未注册的哨兵名 `__none__` 匹配零项，也不要给真实服务取这个名字。）
   - 在 `modelRoles.default` 配置全局默认模型（例如 `<provider>/<model>:<thinking-level>`）。
   - 使用本地凭据代理时配置 `auth.broker.url: http://127.0.0.1:8765`。
2. 将 [`templates/mcp.json.example`](../templates/mcp.json.example) 复制到 `~/.omp/agent/mcp.json`，把所有 MCP 服务集中定义在这里。不要写在 `config.yml` 的 `mcp.mcpServers` 下——那是无效配置。

## 2. 场景 Overlay（`~/.omp/overlays/`）

将 [`templates/overlays/`](../templates/overlays/) 复制到 `~/.omp/overlays/`。每个文件不超过 10 行，只控制工具范围与重试策略：

| 命令 | Overlay | 加载内容 |
| --- | --- | --- |
| `omp` | *(无)* | 默认实例，零 MCP |
| `ompc` | `code.yml` | 编码类 MCP（如文档查询、逆向）+ 配额重置等待策略 |
| `ompm` | `knowledge.yml` | 知识库/静态发布/地图类 MCP + 配额重置等待策略 |
| `ompl` | `lite.yml` | 零 MCP（`__none__`），同时关闭 `skills.enabled` 与 `lsp.enabled` |
| `ompg` | `delegate.yml` | 仅连单个外部委派 MCP（`enableProjectConfig: false`、`shared: false`）+ 独立 `skills.customDirectories` |

场景文件**不绑定模型预设**。某次需要临时切模型或避开额度限制时，直接传 `--model`：

```sh
ompg --model <provider>/<model>
```

### 薄壳入口函数

引入 [`templates/shell/omp-overlays.zsh`](../templates/shell/omp-overlays.zsh) 或 [`templates/shell/omp-overlays.fish`](../templates/shell/omp-overlays.fish)。函数只追加 `--config`，其余参数原样透传：

```zsh
ompc() { omp --config "$HOME/.omp/overlays/code.yml" "$@"; }
ompm() { omp --config "$HOME/.omp/overlays/knowledge.yml" "$@"; }
ompl() { omp --config "$HOME/.omp/overlays/lite.yml" "$@"; }
ompg() { omp --config "$HOME/.omp/overlays/delegate.yml" "$@"; }
```

### 配置层优先级

从低到高依次读取：
1. 全局 `~/.omp/agent/config.yml`
2. 项目 `<cwd>/.omp/config.yml`
3. `PI_CONFIG_FILES`（macOS/Linux 上用冒号分隔）
4. 命令行 `--config`（可重复传入）

> 注意：后面的 `skills.customDirectories` 会**替换**前面的目录列表，而不是合并。Overlay 文件只读；会话内的持久化设置变更仍会写回全局配置文件。

## 3. 临时筛选技能与 MCP

不需要长期维护新场景文件时，直接用参数临时过滤：

```sh
omp --skills 'map-*,web-publish'                  # 筛选已发现的技能
ompl --skill "$HOME/.agents/skills/web-publish"   # 轻量模式显式加载单个技能
omp --only-mcp docs-lookup                        # 只连接一个已定义的 MCP 服务
```

共享技能统一放在 `~/.agents/skills/`（用 `npx skills add` 安装管理）。注意：`mcp.allowedServers` 只筛选暴露给会话的服务，**不能**隔离本机凭据或文件系统权限。

## 4. 跨应用委派模式

当你想让 OMP 编排某个通过 MCP 暴露出来的外部 Agent（例如桌面端助手）时：

1. 建立独立隔离的 Overlay（参考 [`templates/overlays/delegate.yml`](../templates/overlays/delegate.yml)）：
   - 只放行该委派 MCP 服务。
   - 设置 `enableProjectConfig: false` 和 `shared: false`，避免混入项目级 MCP 或与其他会话共享进程。
   - 将 `skills.customDirectories` 指向专用目录（如 `~/.omp/overlays/delegate-skills/`），里面**只放**一个指向目标委派技能的软链。由于 OMP 从父目录发现技能，这样既不会把同包里的其他技能带进来，也不会污染其他场景。
2. 划清职责边界：OMP 负责拆分任务、写明任务书（文件范围、目标、验收标准）、派发并回收结果，最后**由 OMP 自己核对改动与测试输出**。
3. 只委派允许目标应用读取的内容；任务书里的范围约束不会缩小系统层已授予的文件夹权限。

## 5. Auth Broker 与升级运维（macOS）

用 `launchd` 常驻 `omp auth-broker serve`，让所有 OMP 进程共用唯一凭据写入者，避免多进程刷新 OAuth refresh token 互相踢掉。

1. 按本机路径修改 [`templates/launchd/dev.omp.auth-broker.plist.example`](../templates/launchd/dev.omp.auth-broker.plist.example)，放到 `~/Library/LaunchAgents/dev.omp.auth-broker.plist`。
2. Homebrew 升级磁盘上的 `omp` 后，常驻的旧 broker 进程可能仍在运行。选空闲时段重启：

```zsh
brew upgrade can1357/tap/omp
omp --version
launchctl kickstart -k "gui/$(id -u)/dev.omp.auth-broker"
sleep 3
omp auth-broker status
```

预期返回 `OK http://127.0.0.1:8765`，版本号与 `omp --version` 一致。失败时检查：

```zsh
launchctl print "gui/$(id -u)/dev.omp.auth-broker"
tail -n 50 ~/.omp/logs/auth-broker.err.log
```

## 6. Session 管理

会话统一存放在 `~/.omp/agent/sessions/<dir-encoded>/<timestamp>_<sessionId>.jsonl`。

| 操作 | 命令 |
| --- | --- |
| 交互式选择器 | `/resume` 或 `omp --resume`（按 `Tab` 切换全部项目） |
| 按 ID 前缀恢复 | `omp --resume <id>` |
| 续接当前终端上次会话 | `omp --continue` |
| 复制当前会话并切换 | `/fork` |
| 保留文件、清空远端对话状态 | `/fresh` |
| 导出 HTML / 剪贴板 / 端到端加密分享 | `/export [path]`、`/dump`、`/share` |
| 无状态单次运行 | `omp --no-session` |

跨目录恢复行为：
- 原目录已移动或删除 → 提示 **re-root** 到当前目录。
- 原目录仍然存在 → 提示 **fork** 到当前目录，避免污染旧项目历史。
- 非 TTY 脚本环境无法交互确认，应显式指定 session ID 前缀或使用 `--no-session`。

## 7. 确定性验收

不要靠问模型“你现在加载了哪些技能/MCP”，直接用 CLI 与 RPC 输出验证：

```sh
# 确认入口函数已加载（zsh / fish）
whence -w ompc ompm ompl ompg
type -t ompc ompm ompl ompg

# 检查实际生效的 MCP 白名单
omp config get mcp.allowedServers
omp config get mcp.allowedServers --config ~/.omp/overlays/delegate.yml

# 不调用模型，直接读取发现到的技能列表
omp --mode rpc --no-session --no-tools </dev/null \
  | grep -o '"skill:[a-z0-9-]*"' | sort -u
```

MCP 连通性只有**真实调用一次工具**才算端到端通过（同时覆盖进程启动、连接、鉴权和返回解析）。
