# RK3562Android 全局入口

> 完整约束在树根 `CLAUDE.md`。本文件只放高频规则和指针；进入本树后先完整读取
> `CLAUDE.md` 一次，同一会话不重复读取，除非规则文件被修改或上下文被压缩。

## 路径与责任

- 生效判据只看路径。Windows `Y:\RK3562Android`、SMB `Z:` 服务器项目和 Linux
  服务器工作区是不同执行面，不能混用索引写权限。
- `Y:`、`Z:` 等 SMB/NFS 项目在 Windows 只读 CodeGraph。禁止 `codegraph init`、
  `sync`、`index` 和文件 watcher；建库只在服务器本地工作区执行。
- Windows 本地盘项目不受 SMB 限制，可以正常 `init/sync/index` 和使用 watcher。
- 共享 harness 脚本和 hook 禁止写死任一端绝对路径；Windows 专用的
  `.codex/config.toml` / `.mcp.json` 只服务客户端启动，服务器脚本不得读取它们。

## CodeGraph

- 查符号前对目标路径运行一次 `cg-route <路径>`，复用输出中的叶子库
  `projectPath`；切换叶子库时才重跑。冷区直接 `ripgrep`。
  PowerShell 无 `bash` 时用 `cmd /c features\.harness\bin\cg-route.cmd`。
- SMB 项目的 MCP 使用 `features/.harness/bin/codegraph-mcp-guard`：它在 SMB 树内
  自动切到 `codegraph-smb-mcp` 只读适配器，Windows 本地盘项目仍用正常 serve。
  会话尽量开在树根；叶子目录只作为 `projectPath`（settings/MCP 不向上继承）。
  从叶子目录启动用 `bash features/.harness/bin/harness-session`（cwd=树根 +
  `--add-dir`），否则根 hooks/skills 不加载。
- `projectPath` 必须**恰好是** `cg-route` 给出的叶子库根；子目录/嵌套库会被拒绝。
- 查询应给准确符号或文件名，`maxFiles` 通常 1 到 3。`STALE` 可有限查询，
  但近期改动和关键调用关系必须用源码复核。
- `MISSING/TIMEOUT/CORRUPT`、真实查询失败或解析失败才整体回退。不得把失败
  写成“符号不存在”。
- 索引边界体检用 `bash features/.harness/bin/cg-audit`（游离/嵌套库、SMB 写入证据）。
- `harness.conf` 的 `COLD_PREFIXES`（如 `kernel-5.10/drivers/scsi`、`packages/modules/`）
  是设计上不建库的冷区；`cg-route` 报未登记属预期，直接用 ripgrep，不算失败。

## 修改与验证

- 用户执行 Android 编译、打包和刷机；代理只改源码/配置并给出精确验证命令。
- 修改前检查目标文件的工作树状态，不覆盖用户未提交改动。
- AOSP 主仓在 SMB 上禁止 `git commit/push/tag`；写操作只在持有本地副本的一端执行。
- `features/`（harness）与 `debugdoc/` 独立仓允许在 Samba 端提交（Claude/Codex
  均可），提交前先跑各自检查，且不得夹带 AOSP 主仓改动。
- harness、hooks、生成器或根规则修改后运行完整 `harness-doctor`。普通业务源码
  修改只跑与改动相关的静态检查，不默认重扫全库。
- `INCOMPLETE`、`SKIP`、`TIMEOUT`、`busy/retry` 都不是 PASS。
- 代码注释遵守 `CLAUDE.md`「代码注释」规则：仅当「写为什么/非显然约束」或「导出 API 契约」
  时写一行短注释；其余不写，且不复制周边「是什么」注释的风格。所有 agent 必须遵守。

<!-- HARNESS_FEATURE_START -->
## 可选 feature 上下文（由 sync-agent-rules 生成，勿手改）

- 候选：`features/boot-opt/AGENTS.md`。它**不是当前任务的默认上下文**。
- 仅当目标路径和需求都明确属于 `boot-opt` 时才读取，并在同一任务只读一次。
- 仅涉及该 feature 行为或证据时，交付前执行 `features/boot-opt/verify-boot-opt.sh`。
<!-- HARNESS_FEATURE_END -->
