# Windows 客户端访问 SMB CodeGraph

## 边界

- `Y:`、`Z:` 等 SMB/NFS 项目的索引由服务器本地工作区维护。
- Windows 客户端只查询，不运行 `init/sync/index`，也不启动文件 watcher。
- Windows 本地盘项目仍使用普通 `codegraph serve --mcp`，可以建库和使用 watcher。

## 两条硬规则（2026-12-03 事故后补）

1. **workspace 开在树根** `Y:\RK3562Android`。Claude/Codex 的
   `.claude/settings.json`、`.mcp.json`、`.codex/config.toml` 是 workspace
   作用域，不会从 `device/rockchip/rk3562` 这类叶子目录向上继承。在叶子目录
   打开会话时，全局 `codegraph serve --mcp` 会以该目录为根建库并开 watcher。
2. **Windows 全局 MCP 用 `codegraph-mcp-guard`**。它从 cwd 向上找 harness：
   SMB 树 → 只读适配器；Windows 本地盘项目 → 正常 `serve --mcp`。这样即使
   用户从叶子目录启动，也不会在 Samba 上写索引。

安装（Node，先 dry-run 再 `--apply`）：

```powershell
node Y:\RK3562Android\features\.harness\bin\install-windows-mcp.js
node Y:\RK3562Android\features\.harness\bin\install-windows-mcp.js --apply
```

也可以用 `install-windows-mcp.ps1`（只是转调上面的 Node 脚本）。为什么不用
PowerShell 直接改 JSON：PS 5.1 的 `ConvertFrom-Json` 会把仅大小写不同的键
（如 `deepseek-v4.1-flash[1M]` / `[1m]`）判为重复键并拒绝整个 `~/.claude.json`；
Node 的 `JSON.parse` 区分大小写，能完整保留。写回时会整文件格式化（语义不变）
并先备份。

脚本会：把 guard 复制到 `%LOCALAPPDATA%\rk3562-harness\`（Y: 未挂载也能启动
本地项目）、备份 `~/.claude.json`、把全局 `mcpServers.codegraph` 指向副本、
把树内 project 作用域里覆盖用的 `codegraph` 条目也重指向 guard（保留其 `env`
等自定义键）。同时修补 `~/.codex/config.toml` 的全局
`[mcp_servers.codegraph]`：只替换 `command`/`args`，保留 `startup_timeout_sec`
/`tool_timeout_sec`/`env`，并先备份；加 `--no-codex` 可跳过。

> 两个安装脚本都刻意使用**纯 ASCII 英文输出**。Windows PowerShell 5.1 会把
> 无 BOM 的 UTF-8 `.ps1` 按本机 ANSI（中文系统为 cp936）解析；JSON 解析则受
> 大小写重复键限制。因此真正的配置修改在 Node 里做，`.ps1` 只做转调。

手动兜底（脚本无法运行时）：

```powershell
New-Item -ItemType Directory -Force "$env:LOCALAPPDATA\rk3562-harness"
Copy-Item Y:\RK3562Android\features\.harness\bin\codegraph-mcp-guard `
  "$env:LOCALAPPDATA\rk3562-harness\codegraph-mcp-guard.js" -Force
Copy-Item $env:USERPROFILE\.claude.json "$env:USERPROFILE\.claude.json.bak"
# 然后把全局 mcpServers.codegraph 改成：
#   { "type": "stdio", "command": "node",
#     "args": ["C:\\Users\\<you>\\AppData\\Local\\rk3562-harness\\codegraph-mcp-guard.js"],
#     "alwaysLoad": true }
```

## Windows 本地盘工程：明确不受影响

guard 的判定顺序是：

1. `--local` / `HARNESS_MCP_LOCAL=1` → 本地可写；
2. 找到 harness 树且存在 `features/.harness/.smb-tree` → 只读适配器；
3. 其余情况（没有 harness，或 harness 树没有 SMB 标记）→ **正常
   `codegraph serve --mcp`**，可建库、可 sync、可开 watcher。

因此 `D:\workspace\...` 这类本地工程：

- 不含 harness → 直接走本地可写 server，行为与安装 guard 前一致；
- 如果工程自己有 project 级 `.mcp.json` / `.claude.json` 的 `codegraph`
  条目，它会覆盖全局 guard，原样保留；
- 安装器只改 `$TreeRoot`（`Y:\RK3562Android`）下的 project 条目，不会碰本
  地盘工程。

唯一的例外是把整棵共享树**复制**到本地盘：`.smb-tree` 也会被复制过去，
guard 会误判为 SMB。删除该标记，或设 `HARNESS_MCP_LOCAL=1` 即可。

## Y: 的只读适配器

`features/.harness/bin/codegraph-smb-mcp` 是项目级 MCP 服务：

- 服务根是整个 `Y:\RK3562Android`，不绑定任何叶子目录；
- 每次 `codegraph_explore` 都由调用方传 `projectPath`；
- 连接和 `tools/list` 不扫描源码，因此不会因 SMB 启动扫描而超时；
- 工具执行时才调用 `codegraph explore -p <projectPath>`。

Codex 项目配置（推荐直接指向 guard，它会在 SMB 树内自动切到适配器）：

```toml
[mcp_servers.codegraph]
command = "node"
args = ["Y:/RK3562Android/features/.harness/bin/codegraph-mcp-guard"]
```

也可以显式写适配器（效果相同，但只适用于本树）：

```toml
args = ["Y:/RK3562Android/features/.harness/bin/codegraph-smb-mcp", "--root", "Y:/RK3562Android"]
```

Claude 项目级配置使用相同命令。有效叶子 `projectPath` 由 `cg-route` 或叶子入口
提供，例如 `Y:/RK3562Android/device/rockchip`，且必须恰好等于叶子库根。

适配器的硬约束（2026-12-03 起）：

- `projectPath` 必须**恰好等于**路由表里的叶子库根。子目录、嵌套 `.codegraph`
  （如 `kernel-5.10/drivers/media/i2c`）、未登记目录一律返回 `isError: true`，
  并给出正确根路径。宁可报错，也不静默返回旧库的空结果。
- 路由表缺失时 fail-closed（提示先 `cg-roots sync`），不猜库。
- 默认 `maxFiles=2`、单次输出硬上限 64KB；`CODEGRAPH_EXPLORE_MAX_CHARS`
  默认 20000。超限会附截断提示。
- 默认只暴露 `codegraph_explore`（与上游 `DEFAULT_MCP_TOOLS` 一致）；调用
  `codegraph_callers` 等会返回对应的 CLI 命令。

## 只读语义（实测）

一次 `codegraph_explore` 前后对比 `device/rockchip/.codegraph`：

- `codegraph.db` 的 size / mtime / sha256 不变；
- `codegraph.db-wal` 仍为 0 字节且 sha256 不变；
- 只有 `codegraph.db-shm` 的 mtime 刷新（SQLite WAL 读协调）。

结论：适配器**不建库、不增量索引、不写 WAL**；但查询需要 `-shm` 可写，因此
SMB 共享不能以纯只读方式挂载。若需要严格只读文件系统，必须在服务器侧改为
rollback journal 或提供只读快照，当前不做。

## 健康检查

```powershell
codex mcp get codegraph
claude mcp get codegraph
```

预期：

- Codex/Claude 显示命令为 `node`，参数指向 `codegraph-mcp-guard`
  （或项目级 `codegraph-smb-mcp`）；
- Claude 显示 `Connected`；
- 参数中不能出现固定叶子目录，例如 `--path Y:/.../device/rockchip`；
- 不能是直接 `codegraph serve --mcp`（SMB 项目）。

服务器侧：

```bash
bash features/.harness/bin/cg-audit          # 游离/嵌套库 + SMB 写入证据
bash features/.harness/bin/cg-audit --deep   # 整树扫描（服务器本地）
```

`cg-audit` 报 `SMB 写入证据：... watcher 指向 Y:\...` 时，说明仍有 Windows
会话在用直接 serve；关掉该会话并安装 guard 后重跑。

## 端到端验证

已实测以下叶子库可独立查询：

- `device/rockchip`：`build_logo_image`
- `packages/apps/Settings`：`SettingsActivity`

适配器 `initialize` 和 `tools/list` 为亚秒级；实际源码查询取决于叶子库大小和 SMB
延迟，但仍受 `CODEGRAPH_MCP_TOOL_TIMEOUT_MS` 控制。

## 三级目录与 feature

指令文件（`CLAUDE.md` / `AGENTS.md`）会向上查找，从三级目录启动也能拿到根入口
和所属叶子入口。但 **settings / MCP 配置不会向上继承**：它们绑定 workspace
作用域。因此：

- 指令可以开在叶子目录；
- CodeGraph（以及 hook）要么开在树根，要么使用全局 `codegraph-mcp-guard`。
  否则会落到全局默认 server，在 SMB 上建库/开 watcher。

中间层不再重复生成规则。只有把目录复制到树外或做成完全隔离 workspace 时，才需要
手工增加一个轻量指针。

`features/CURRENT_FEATURE` 只是候选。只有任务和路径都明确属于该 feature 时才加载
`features/<name>/AGENTS.md`，无关任务不执行 `check-drift` 或 `verify`。

## 已知限制

- `codex exec` 在 `approval=never` 下可能拒绝外部 MCP 工具调用，即使
  `codex mcp get` 显示已启用。这是 Codex 的调用审批策略，不是 CodeGraph 连接失败。
- 正常交互会话应批准该项目的 MCP server；完全自动化的受信环境才考虑
  `--dangerously-bypass-approvals-and-sandbox`。不要对来源不明的 MCP server 使用。
- Claude 的 user/local scope 同名时可能显示 endpoint 冲突提示；在 `Y:` 中应确认
  实际选中的是 local 只读适配器。
- 查询失败时先检查 `projectPath` 是否**等于** `cg-route` 给出的叶子库根（不是
  子目录、不是嵌套库），再检查服务器索引状态。不要用叶子目录 `--path` 掩盖启动问题。
- MCP 默认只有 `codegraph_explore`；`callers/impact/node/files/status` 用 CLI。
  在 skill 或会话里声称"这些 MCP 工具不存在"之前，先确认是否设了
  `CODEGRAPH_MCP_TOOLS`。
