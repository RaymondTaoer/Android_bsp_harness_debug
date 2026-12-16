# harness 命令索引

> 入口都在 `features/.harness/bin/`。所有脚本只用 bash + coreutils，Windows
> 端用 Git Bash 执行；设备命令只在连接设备的 Windows 端运行。

## 会话启动（避免丢 hooks / skills）

Claude Code 的 project settings/skills 只按**启动目录**加载，不向父目录继承。
从 `device/...` 等叶子目录直接 `claude` 会丢失树根 `.claude/settings.json`
（metrics / adb guard hooks）和 `codegraph-nav`、`handoff` 等 skills。

用启动器代替直连：

```bash
bash features/.harness/bin/harness-session          # 以当前目录为工作目录
bash features/.harness/bin/harness-session --dir device/rockchip/rk3562/rk3562_t
bash features/.harness/bin/harness-session --isolate   # 不加载用户级 settings/hooks
bash features/.harness/bin/harness-session --dry-run   # 只看将执行的命令
```

它先 `cd` 到树根（保证 `CLAUDE_PROJECT_DIR` 正确），再用 `--add-dir` 注入工作目录；
其余参数原样传给 `claude`。IDE/桌面快捷方式把启动命令指向它即可。

`--isolate` 会加 `--setting-sources project,local`：跳过用户级 settings/hooks（例如
其他项目的全局 guard），项目 hooks/skills 与用户级 MCP 仍生效；代价是用户级
permissions/env 也不加载。

## 退出码与输出约定

| 码 | 含义 |
|---|---|
| 0 | PASS / 无失败（WARN 不影响，除 `--strict`） |
| 1 | FAIL / 断言未通过 |
| 2 | 参数或配置错误 |
| 3 | 数据不可用（缺库、超时、环境未就绪）→ 消费方必须记 `INCOMPLETE` |

验收类脚本末行固定输出 `RESULT PASS|FAIL|INCOMPLETE`；`busy/retry`、`SKIP`、
`TIMEOUT` 都不是 PASS。

---

## 路由与查询

| 命令 | 用途 |
|---|---|
| `cg-route <path>` | 路径 → 叶子库、`projectPath`、CLI 形式。`--status` 额外看 HEAD 新鲜度；`--list` 列路由表 |
| `cg-assert fresh <root>` | 单库新鲜度（秒级，首选） |
| `cg-assert langs <root>` | 实测已索引语言；也是库完整性探针 |
| `cg-assert exists <root> <sym>` | 符号是否存在（带 SMB 超时） |
| `cg-assert impact <root> <sym> [repos.tsv]` | 影响面是否越界（带 SMB 超时） |
| `cg-assert env [--probe] [--only <root>]` | 全库存在性/新鲜度；`--only` 只查一个库 |
| `cg-audit [--fast|--deep] [--strict] [--writer-window N]` | 游离/嵌套索引、Windows 在 SMB 上写索引的证据、体量、langs；`--fast` 跳过逐库树扫描（SMB/客户端用） |
| `cg-bench [root...]` | 单库体量 + query 延迟验收（默认 512/1024MB、8s） |
| `cg-slice <file>#<symbol>` / `file:line` | 只读符号/行区间，避免整文件 Read |
| `codegraph-smb-mcp` | SMB 只读 MCP 适配器（不要手动跑，由 guard 调用） |
| `codegraph-mcp-guard` | Windows 全局 MCP 守卫：SMB 树→适配器，本地盘→可写 serve |

MCP 默认只有 `codegraph_explore`；`callers/callees/impact/node/files/status`
用 CLI。

## 建库与同步（仅服务器本地盘）

| 命令 | 用途 |
|---|---|
| `cg-roots sync [--langs]` | 由 `harness.conf:ROOTS` 生成路由表 |
| `cg-exclude [--prune-stale] [--dry-run]` | 逐库生成 `codegraph.json` 排除项 |
| `cg-build-server [--check] [--sync-only --only <root>]` | 串行建库/同步 + 自动 cg-bench |
| `cg-sync-changed [--dry-run] [--force --only <root>]` | 只同步变化的叶子库（systemd timer 调用） |
| `verify-codegraph-timer [--probe]` | 检查 systemd timer、时区、下次触发、最近日志 |
| `cg-retire-old-libs.sh` | 退役旧库（先 dry-run） |

## 验收与证据

| 命令 | 用途 |
|---|---|
| `pre-build-check --patch ... --require-symbol ...` | 全量编译前否决项（补丁/Kconfig/符号/局部编译） |
| `verify-build --log <file> [--artifact ...] [--since EPOCH]` | 判定已有构建是否成立 |
| `features/<f>/verify-<f>.sh` | STATIC → BUILD → DEVICE → FEATURE 四段验收 |
| `flash-verify` | 证明设备跑的是本次产物（Image ↔ boot.img ↔ /proc/version ↔ DTB） |
| `handoff init|capture|check|show` | 跨会话接力卡；HUMAN 段留 TODO 时 `check` 为 INCOMPLETE |
| `feature-state capture|diff` | feature 基线 |
| `check-drift <feature>` | 写前基线漂移守卫 |

阈值只写在 `features/<feature>/assertions.tsv`，由人维护。

## 设备与测量（Windows 端）

| 命令 | 用途 |
|---|---|
| `adb-device-guard` | PreToolUse 护栏；三条红线（/proc/iep、递归虚拟 FS、无 timeout 的 adb） |
| `boot-timing` | T1/T2/T3/T4、boot_progress、BC 广播归因 |
| `perf-probe` | CPU/温度/中断/进程采样（probe/snap/rank/threads/irq/trend） |
| `ab-experiment` | 可逆 A/B（按包清单禁用/恢复） |

## 维护

| 命令 | 用途 |
|---|---|
| `harness-doctor [--quick|--full|--strict]` | 双主机体检；SMB 树默认 `--quick`，`--full` 强制完整模式（含 cg-audit） |
| `context-budget [--max-lines 120]` | 常驻 token 估算 + 根规则反模式 |
| `sync-agent-rules [--dry-run]` | 生成/清理根与叶子 `AGENTS.md`/`CLAUDE.md` |
| `sync-skills [--dry-run]` | 把 `skills/` 分发到 `.claude/skills`、`.opencode/skills` |
| `install-windows-mcp.js [--apply] [--no-codex]` | Windows：全局 MCP 指向 guard，修补 Claude + Codex 配置 |
| `install-windows-mcp.ps1` | 同上，ASCII 薄壳转调 Node |
| `publish-scrub` | 发布前清理敏感/临时内容 |
| `harness-lease enter|status|leave` | 双主机协作租约 |
| `harness-metrics report [--days N|--today|--all]` | 验收 RESULT 分布、INCOMPLETE 比例、route 命中率、ripgrep 占比周趋势 |
| `harness-metrics status/path/prune/record-*` | 今日视图、数据路径、保留期清理、手工记录 |
| `harness-metrics-hook` | PostToolUse hook 入口（自动记 CLI codegraph/ripgrep，不手动调用） |
| `repo-git harness|debugdoc ...` | 在两个独立仓执行 git（Samba 端可提交；不碰 AOSP 主仓） |
| `harness-git ...` | 等价 `repo-git harness`（兼容旧用法） |
| `sync-root-rules [--check]` | 把根 `CLAUDE.md`/`AGENTS.md`/客户端配置快照进 harness 仓 |

## 测试

| 命令 | 用途 |
|---|---|
| `tests/smoke-harness.sh` | 当前分层布局的只读冒烟（< 30s） |
| `tests/test-smb-adapter.sh` | SMB 适配器 12 项回归（临时假树） |
| `tests/test-harness.sh` | 旧扁平布局测试；本树会提示改用上面两个 |

## 日志与知识库

| 命令 | 用途 |
|---|---|
| `log-digest` / `build-digest` | 大日志/构建输出收敛成摘要，避免原始内容进上下文 |
| `kb-init` / `kb-index` | debugdoc 知识库初始化与索引 |
| `pdf2md` | PDF → Markdown（禁止整本加载 PDF） |
