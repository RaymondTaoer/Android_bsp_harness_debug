# 上游 harness 同步报告

- **生成时间**：2026-12-03 18:10 (+08:00)
- **上游源**：`Y:\RK3562Android\features\.harness`（只读；今天整体独立成仓，3 个提交 `ec78c5a` / `9dfbc9a` / `f2dd82c`）
- **目标**：本仓库 `main` 与 `Android14_debug` 两分支（用户 12-03 裁决：两分支都更新）
- **硬约束**：只收框架；`docs/kb/`、`debugdoc/`、KB 模板、评估报告、原理图/客户资料永不入索引
- **裁决**：项目快照类文件（`root-rules/`、systemd unit）12-03 先排除，**12-04 用户改为入库**（见第 4 节）

## 1. main：本次新增框架文件（22 项）

上游共 29 个 NEW，其中 7 项按裁决排除（见第 4 节），其余 22 项已复制：

| 相对路径 | 上游 mtime | 字节 | 用途 |
|---|---|---|---|
| `harness/bin/cg-assert.cmd` | 2026-12-03 11:21 | 333 | PowerShell 无 bash 时的 `cg-assert` 包装 |
| `harness/bin/cg-audit` | 2026-12-03 16:26 | 10388 | CodeGraph 索引边界体检：游离/嵌套库、SMB 写索引证据、体量、langs |
| `harness/bin/cg-route.cmd` | 2026-12-03 11:21 | 332 | `cg-route` 的 cmd 包装 |
| `harness/bin/cg-sync-changed` | 2026-12-03 10:36 | 6370 | 只增量同步变化的叶子库（systemd timer 调用） |
| `harness/bin/codegraph-mcp-guard` | 2026-12-03 15:29 | 6105 | Windows 全局 MCP 守卫：SMB 树切只读适配器，本地盘走可写 serve |
| `harness/bin/codegraph-smb-mcp` | 2026-12-03 14:58 | 14579 | SMB 只读 MCP 适配器：`projectPath` 必须恰好是叶子库根，只暴露 `codegraph_explore` |
| `harness/bin/harness-doctor.cmd` | 2026-12-03 11:21 | 338 | `harness-doctor` 的 cmd 包装 |
| `harness/bin/harness-git` | 2026-12-03 16:50 | 690 | 只在 harness 独立仓执行 git，避免误操作 AOSP 主仓 |
| `harness/bin/install-windows-mcp.js` | 2026-12-03 15:29 | 10342 | Windows MCP 安装器（node） |
| `harness/bin/install-windows-mcp.ps1` | 2026-12-03 15:18 | 1693 | 上述安装器的 PowerShell 入口 |
| `harness/bin/repo-git` | 2026-12-03 16:50 | 1144 | harness / debugdoc 两个独立仓的 git 封装（绕过 Samba dubious ownership） |
| `harness/bin/sync-root-rules` | 2026-12-03 16:42 | 2263 | 把树根规则/客户端配置快照到 harness 仓（快照于 12-04 补入） |
| `harness/bin/verify-codegraph-timer` | 2026-12-03 14:40 | 7132 | 不触发同步地校验 systemd timer、时区、触发时间与最近日志 |
| `docs/CODEGRAPH-PERIODIC-SYNC.md` | 2026-12-03 15:03 | 4487 | 服务器定时增量同步与边界 |
| `docs/CODEGRAPH-SCALING.md` | 2026-12-03 16:39 | 3703 | 分层建库通用策略（main 原缺） |
| `docs/CODEGRAPH-SMB-CLIENTS.md` | 2026-12-03 15:29 | 8916 | Windows/Mac 客户端接入只读适配器 |
| `docs/device-guard-hook.md` | 2026-11-26 17:35 | 4890 | 设备守护 hook 说明 |
| `docs/REPOS.md` | 2026-12-03 16:51 | 3618 | 三个独立仓（AOSP/harness/debugdoc）的提交边界 |
| `docs/token-reduction-strategy.md` | 2026-12-03 16:39 | 6060 | 常驻 token 精简策略 |
| `docs/USAGE.md` | 2026-12-03 16:51 | 5116 | 命令索引：路由/查询/建库/验收/退出码 |
| `harness/tests/smoke-harness.sh` | 2026-12-03 16:38 | 4374 | 分层布局下的只读冒烟门 |
| `harness/tests/test-smb-adapter.sh` | 2026-12-03 15:00 | 5604 | SMB 适配器回归（叶子根校验、fail-closed、输出上限） |

## 2. main：19 项内容不同的处置

### 2.1 直接吸收上游（11 项）

这些文件仓库侧只是旧快照、无本地独有内容，逐项核对被删行后按上游更新：

`bin/cg-assert`（`env --probe/--only`、路由缓存）、`bin/cg-build` 与 `bin/cg-build-server`（SMB/NFS 写索引拦截、
版本下限）、`bin/cg-route`（`--status`、查询缓存）、`bin/context-budget`（检查多个根入口）、
`bin/harness-doctor`（`--quick/--strict`）、`bin/sync-agent-rules`（36 叶子库、只生成已登记库根）、
`skills/codegraph-nav/SKILL.md`（上游已吸收本地分层口径并补充 `cg-audit`、MCP 只暴露 explore、
`projectPath` 必须等于叶子根等）、`templates/root-AGENTS.md`、`templates/feature-AGENTS.md`。
`bin/cg-ensure` 也直接吸收：本地的 workbuddy 客户端识别与 `CG_PROBE_TIMEOUT` 已被上游保留，
新增的是 Python 配置解析与「SMB 未用只读适配器/no-watch 判 unsafe」。

### 2.2 手工合并（3 项，均保留本地增强）

| 路径 | 合并方式 |
|---|---|
| `harness/lib/common.sh` | 取上游全部新函数（`query_roots_tsv` 查询端缓存、`source_is_network_fs` / `network_fs_type` 网络盘判定、`codegraph_to` 超时封装、`route_for` 反斜杠与尾斜杠归一化、`db_status` HEAD-only 标记），但**保留本地 `canon_path()`**：上游为省 cygpath 对 `/x/` 跳过转换，会让 `/tmp/x` 与 `/c/Users/.../Temp/x` 再次分叉，导致路由失败 |
| `harness/skills/debugdoc-kb/SKILL.md` | 取上游新版（含「对外发布前脱敏」`publish-scrub` 强制段），保留本地 R6「落盘闸门」行、「问题落盘闸门三问」整节与解决台账指引 |
| `harness/examples/codegraph-roots.rk3562.tsv` | 数据行换成上游 36 个叶子库生成物；表头重写为准确说明（生成物、最长前缀、MCP 只暴露 explore），删掉旧表头里「一级目录 + 8 个 MCP 工具」的过期描述 |

### 2.3 保留本地（5 项，有意分叉）

`tests/test-harness.sh`（本地重写版；上游改成旧布局直接 INCOMPLETE，新用例拆到 smoke/test-smb-adapter）、
`bin/kb-init`、`kb/KB.md.template`、`kb/KB_PLAN.md.template`（本地多出解决台账与落盘闸门）、
`docs/KNOWLEDGE-BASE.md`（本地 142 行架构设计，上游 32 行分工简介）。

### 2.4 Windows 兼容补丁（本地新增，需人工回推上游）

`harness/tests/test-smb-adapter.sh` 在 Git Bash 下原始版本 4 项失败、注入路径转换后 8/12，
根因是 Windows Node 不认 `/tmp/...` 且适配器绕过 PATH 直接调真实 npm shim。本地补了三处：
`cygpath -m` 生成原生路径供 JSON 参数与 Node 使用、保留 POSIX 路径供 PATH/清理、
注入 `CODEGRAPH_CLI_SHIM` 假 shim，并把“注册库根被接受”断言改为不依赖分隔符。最终 **12 PASS / 0 FAIL**。

## 3. 验证

| 项 | 结果 |
|---|---|
| shell 脚本 `bash -n` | 全部通过（Node/`.cmd`/`.ps1` 由 shebang 过滤，记 SKIP） |
| `node --check` | `codegraph-smb-mcp`、`codegraph-mcp-guard`、`install-windows-mcp.js` 全部通过 |
| `bash harness/tests/test-harness.sh --no-index` | `PASS=80 FAIL=0 SKIP=13` |
| `bash harness/tests/test-smb-adapter.sh` | `pass=12 fail=0`，`RESULT PASS` |
| `bash harness/tests/smoke-harness.sh`（框架仓内） | `RESULT INCOMPLETE`：需要真实安装树与已建库，框架仓无路由表，属预期 |
| 知识闸门 | 暂存区与已提交树 `docs/kb|debugdoc|KB(_PLAN).md` 均为空 |

## 4. 项目实例快照（2026-12-04 用户裁决改为入库）

原按「只收框架」排除的 7 项，经用户 12-04 裁决改为入库，均原样复制、与上游逐字节一致：

| 路径 | 内容 | 注意 |
|---|---|---|
| `harness/root-rules/AGENTS.md` | 树根全局入口快照 | 属实例规则正文 |
| `harness/root-rules/CLAUDE.md` | 树根规则正文快照 | 属实例规则正文；唯一事实源仍是 `<tree>/CLAUDE.md` |
| `harness/root-rules/README.md` | 快照机制说明 | 由 `sync-root-rules` 生成/校验 |
| `harness/root-rules/claude-settings.json` | Claude 客户端 MCP 配置快照 | 仅超时/hook，无凭据 |
| `harness/root-rules/codex-config.toml` | Codex 客户端 MCP 配置快照 | **含写死的 `Y:/RK3562Android/...` 实例路径**，其他树使用前须改 |
| `harness/systemd/rk3562-codegraph-sync.service` | 定时同步 unit | 含 `RK3562_ROOT=%h/workspace/RK3562Android` 实例路径 |
| `harness/systemd/rk3562-codegraph-sync.timer` | 定时同步 timer | Mon–Sat 08..21 每小时 |

仍不入库：`.smb-tree`（SMB 标记）、`.installed.tsv`、`.harness-version`、`.state/`、`bin/__pycache__/`；
`docs/KNOWLEDGE-BASE.md` 上游版未覆盖本地版（见 2.3）。

## 5. 知识内容闸门

- `docs/kb/` 本地镜像仍在，由 `.gitignore` 覆盖；未提交、未删除、未同步
- 未使用 `git clean -x`；无历史改写、无强推
