# 轻量度量（harness-metrics）

目的：不改验收逻辑、不新增门禁，只记录每次运行的事实，用连续周趋势判断
harness 是在改善还是退化。

## 记录什么、在哪

- 数据文件：`features/.harness/.state/metrics/events.tsv`（本地状态，**不进 git**，
  不进上下文）。
- 每行一个事件，列：

```text
epoch  iso  host  event  feature  result  pass  fail  skip  value  note
```

| event | 何时写 | result | 说明 |
|---|---|---|---|
| `verify` | `verify-<feature>.sh` 结束前 | PASS / FAIL / INCOMPLETE | pass/fail/skip 为四段汇总计数 |
| `route` | 每次 `cg-route <path>` | hit / miss | note 为查询路径；`--list` 不记 |
| `codegraph` | SMB 适配器每次 MCP 调用；PostToolUse 捕获 CLI 调用 | ok / error | note 为叶子库路径或 `cli`，**不记录 query 内容** |
| `fallback` | PostToolUse 捕获 `rg`/`ripgrep`/递归 `grep` | ripgrep | 回退率的代理指标 |

自动写入点：

1. `features/<feature>/verify-<feature>.sh` 与模板 `templates/verify-feature.sh`；
2. `features/.harness/bin/cg-route`；
3. `.claude/settings.json` / `.opencode/settings.json` 的 `PostToolUse` hook：
   - `Bash` matcher 捕获 CLI `codegraph` / `rg` / 递归 `grep`；
   - `mcp__codegraph__.*` matcher 捕获服务器侧 MCP 调用；
4. `features/.harness/bin/codegraph-smb-mcp`（Windows/SMB MCP 调用）。

> 避免重复计数：服务器侧 MCP 由 hook 记录；Windows 侧由适配器记录，hook 检测到
> Windows 时跳过 MCP 事件。CLI 与 MCP 的 `codegraph` 事件在报告中合并统计。

写失败绝不影响主流程；`HARNESS_METRICS_DISABLE=1` 可关闭。

## 指标定义

| 指标 | 公式 | 用途 |
|---|---|---|
| `incomplete%` | INCOMPLETE / verify_total | 验收环境缺口是否在收敛 |
| `route hit%` | hit / (hit + miss) | 路径能否落到已登记叶子库；**miss 是覆盖指标，不是工具故障**，冷区（`harness.conf` 的 `COLD_PREFIXES`）miss 属预期 |
| `ripgrep share` | ripgrep / (ripgrep + codegraph_ok) | 回退率**代理**：代码检索中 ripgrep 的占比 |

`ripgrep share` 不是严格的“失败后回退率”：按规则检索 `.xml/.dts/.mk` 等非代码
文件也会计入。看趋势而不是看单次绝对值；若长期上升，配合 `route hit%` 判断是
路由问题还是检索习惯问题。

## 报告

```bash
bash features/.harness/bin/harness-metrics report --days 28
bash features/.harness/bin/harness-metrics status          # 今天
bash features/.harness/bin/harness-metrics path            # 数据文件路径
```

示例：

```text
# harness metrics  file=.../events.tsv  cutoff=...  events=42
Verify : total=6 PASS=2 FAIL=1 INCOMPLETE=3  incomplete=50.0%
Route  : total=18 hit=15 miss=3  hit_rate=83.3%
Search : codegraph_ok=11 codegraph_err=1 ripgrep=7  ripgrep_share=38.9%

WEEK       VERIFY PASS FAIL  INC    INC%  ROUTE   HIT%    CG    RG    RG%
2026-W48        4    2    1    1   25.0%     12  91.7%     8     3  27.3%
2026-W49        2    0    0    2  100.0%      6  66.7%     3     4  57.1%
```

判读建议：

- `incomplete%` 连续下降 → 环境缺口在收敛；
- `route hit%` 下降 → 出现未登记路径/路由表漂移，先跑 `cg-route --list` 与 `cg-audit`；
- `ripgrep share` 上升且 `codegraph_err` 增加 → 索引/适配器问题；
- `ripgrep share` 上升但 `route hit%` 稳定 → 多是按规则检索非代码文件，不是退化。

## 手工记录 / 新 verify 接入

```bash
bash features/.harness/bin/harness-metrics record-verify <feature> <result> [pass] [fail] [skip] [note]
bash features/.harness/bin/harness-metrics record-route hit|miss [path]
bash features/.harness/bin/harness-metrics record-fallback [ripgrep]
bash features/.harness/bin/harness-metrics record-codegraph [ok|error]
```

新的 `verify-<feature>.sh`（从模板复制）在收尾处已经包含：

```bash
metrics_record verify "$FEATURE" "$verdict" "$pass" "$fail" "$skip" \
  "demo=$demo log=${build_log:-none} metrics=${metrics_csv:-none}"
```

只要 `source features/.harness/lib/common.sh`，就会自动记录。

## 限制与维护

- 数据只在本机 `.state`，跨机器不合并；Windows 与服务器各自统计。
- PostToolUse hook 依赖启动目录加载根 `.claude/settings.json`；**从叶子目录直接
  `claude` 不会触发**（2026-11-30~12-14 实测 61 条可捕获命令记录 0 条）。用
  `bash features/.harness/bin/harness-session` 启动（cwd=树根 + `--add-dir`），
  hooks 与 skills 才会加载。关键趋势以服务器侧为准。
- `rg`/`grep` 分类是启发式；不记录命令全文，只记事件。
- 保留期默认不清理；需要时：
  ```bash
  bash features/.harness/bin/harness-metrics prune --days 180
  ```
