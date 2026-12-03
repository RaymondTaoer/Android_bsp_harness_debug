# CodeGraph 定期增量同步

CodeGraph 的数据库按叶子库拆分。`codegraph sync` 只更新该库中变化的文件，
不需要在普通代码修改后重建整个源码树。

## 检测与执行

在服务器本地盘执行：

```bash
cd <服务器本地源码树根>
bash features/.harness/bin/cg-sync-changed --dry-run
bash features/.harness/bin/cg-sync-changed
```

脚本只处理以下叶子库：

- `pendingChanges` 中 added/modified/removed 任一非 0；
- `worktreeMismatch` 非空；
- `reindexRecommended=true`，使用完整 `--force`；
- `.codegraph` 尚不存在，使用初始化。

普通同步调用 `cg-build-server --sync-only --only <叶子库> --no-bench`，
因此继续使用 `codegraph-build` 租约、串行日志和现有工具链。

## systemd user timer

仓库已提供：

- `features/.harness/systemd/rk3562-codegraph-sync.service`
- `features/.harness/systemd/rk3562-codegraph-sync.timer`

计划为周一至周六、08:00 到 21:00 每小时一次；22:00 到次日 08:00
以及周日跳过。为保证严格跳过，不使用 `Persistent=true`。

服务器默认源码树路径是 `%h/workspace/RK3562Android`。如果不同，修改
service 中的 `RK3562_ROOT`。

systemd timer 使用系统时区。部署前必须确认：

```bash
timedatectl
```

预期时区为 `Asia/Shanghai`。如果服务器使用 UTC，`OnCalendar` 会在错误的
本地时段触发，不能只依赖 service 内的二次检查。

```bash
mkdir -p ~/.config/systemd/user
ln -sf "$PWD/features/.harness/systemd/rk3562-codegraph-sync.service" \
  ~/.config/systemd/user/
ln -sf "$PWD/features/.harness/systemd/rk3562-codegraph-sync.timer" \
  ~/.config/systemd/user/
systemctl --user daemon-reload
systemctl --user enable --now rk3562-codegraph-sync.timer
loginctl enable-linger "$USER"
systemctl --user list-timers rk3562-codegraph-sync.timer
journalctl --user -u rk3562-codegraph-sync.service -n 100 --no-pager
```

## 首次 CodeGraph 版本升级

如果 `codegraph status -j` 显示 `reindexRecommended=true`，首次需要对该叶子库
完整重建一次：

```bash
bash features/.harness/bin/cg-sync-changed --force --only <叶子库>
```

完成后再次执行 `--dry-run`，预期显示 `OK`，不再重复重建。

## 同步后的边界体检

每轮同步后（或怀疑"查不到/查错库"时）运行：

```bash
bash features/.harness/bin/cg-audit          # 快检：游离/嵌套库、SMB 写入证据、体量
bash features/.harness/bin/cg-audit --deep   # 整树扫描，服务器本地用
```

`RESULT FAIL` 的重点通常是：

- `SMB 写入证据`：Windows 客户端仍在 SMB 上直接 `serve --mcp`；安装
  `install-windows-mcp.ps1` 并关掉旧会话。
- `嵌套索引` / `游离索引`：把 `.codegraph` 移到
  `features/.harness/.state/quarantine-*/`，不要留在树内。

## 注意

- 只在服务器本地盘运行写同步，不在 Windows 的 SMB 映射盘运行。
- Windows 的 `Y:`、`Z:` 或其他 SMB/NFS 项目只查询服务器索引。`Y:` 使用
  `features/.harness/bin/codegraph-smb-mcp` 只读适配器；服务根是整个项目，
  每次 `codegraph_explore` 由调用方传叶子库 `projectPath`。不要把 MCP 的
  `--path` 固定为某一个子目录，否则会破坏整棵树的跨库路由。
- Windows 本地盘项目继续使用普通 `codegraph serve --mcp` 和 watcher，不套用
  SMB 只读策略。
- 当前计划是周一至周六 08:00 到 21:00 每小时一次；BSP 源码不是持续高频修改，
  不需要更短的周期。
- `codegraph serve --mcp` 的默认 watcher 可辅助即时更新，但 MCP 进程退出后
  watcher 也停止，因此仍建议保留 systemd timer 作为兜底。
- 每轮默认最多执行 3 个初始化/全量重建，总运行时间上限 4 小时；其余叶子库
  留到下一时段。状态查询默认 30 秒超时，避免单个库卡住整个 oneshot 服务。
- Windows 客户端健康检查：

```bash
codex mcp get codegraph
claude mcp get codegraph
```

两者都应显示只读适配器，而不是绑定 `device/rockchip` 等单个叶子目录。

服务器部署后使用只读验收脚本：

```bash
cd <服务器本地源码树根>
bash features/.harness/bin/verify-codegraph-timer
bash features/.harness/bin/verify-codegraph-timer --probe
```

第一项检查 enable、linger、时区、下次触发、service 结果、PATH 和最近日志；
`--probe` 额外执行 `cg-sync-changed --dry-run`，但不写索引。
