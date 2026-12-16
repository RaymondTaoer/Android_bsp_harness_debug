# 上游 harness 同步报告

- **生成时间**：2026-12-16 16:53 (+08:00)
- **上游源**：`Y:\RK3562Android\features\.harness`（只读，本次未写入任何文件）
- **目标**：本仓库 `main`，起点 HEAD `4d3d78e`（与 `origin/main` 同步）
- **硬约束**：只收框架；`docs/kb/`、`debugdoc/`、KB 正文、评估报告、原理图/客户资料永不入索引
- **比对口径**：100 个映射项逐文件 `diff -q` → 新增 2 / 相同 75 / 内容不同 23。
- **状态**：上游 2026-12-14 ~ 12-16 有一轮更新（新增 `harness-session` 启动器，`cg-route` 冷区、`cg-audit --fast`、`harness-doctor --full` 等）。本次只收新增 2 个文件；23 项内容不同按规则**不覆盖**、全部登记，待人工合并。
- 差异片段为 `diff -u 上游 → 仓库` 前 20 行：`-` 为上游侧独有行，`+` 为仓库侧独有行。

## 1. 新增文件（2 个，已同步）

- `harness/bin/harness-session` ← 上游 `.harness/bin/harness-session`（2647 B，mtime 2026-12-15 10:08:33，可执行）
- `harness/bin/harness-session.cmd` ← 上游 `.harness/bin/harness-session.cmd`（339 B，mtime 2026-12-14 17:38:30）

仓库侧无「上游已删除」的文件需要处理（`harness/skills/reserved/` 为仓库独有占位，保留）。

## 2. 内容不同（23 项，未覆盖）

### `harness/bin/adb-device-guard`

- 上游 mtime：2026-12-15 10:08（22163 B） / 仓库 19599 B
- 上游侧独有 82 行 / 仓库侧独有 16 行
- 摘要：上游扩充 Bash 命令解析（`_simple_commands`/`_adb_vars`/`_command_parts`/`_adb_invocations`，SELFTEST 45/45）；仓库为旧版实现（36/36）。未覆盖，待人工合并。

```diff
--- Y:/RK3562Android/features/.harness/bin/adb-device-guard
+++ harness/bin/adb-device-guard
@@ -50,57 +50,6 @@
 VIRT_FS = ("/proc", "/sys", "/dev")
 
 
-def _simple_commands(scan):
-    for part in re.split(r"(?:\|\||&&|[;|\n])", scan):
-        tokens = [t.strip("'\"") for t in part.strip().split()]
-        if tokens:
-            yield tokens
-
-
-def _adb_vars(scan):
-    names = set()
-    for m in re.finditer(
-        r"(?:^|[;&|\n]\s*)(?:export\s+|local\s+)?([A-Za-z_]\w*)=(['\"]?)([^;'\"\n]*)\2",
-        scan,
-    ):
-        if re.search(r"(?:^|\s)adb(?:\.exe)?(?:\s|$)", m.group(3)):
```

### `harness/bin/cg-audit`

- 上游 mtime：2026-12-15 09:36（10790 B） / 仓库 10388 B
- 上游侧独有 13 行 / 仓库侧独有 8 行
- 摘要：上游新增 `--fast`（跳过逐库树扫描，SMB/客户端用）及 `--fast` 与 `--deep` 互斥校验；仓库无此参数。未覆盖，待人工合并。

```diff
--- Y:/RK3562Android/features/.harness/bin/cg-audit
+++ harness/bin/cg-audit
@@ -8,8 +8,7 @@
 # 本脚本只读：不建库、不 sync、不删文件。
 #
 # 用法：
-#   cg-audit                常规检查（含逐库 .codegraph 扫描）
-#   cg-audit --fast         跳过逐库树扫描（SMB/客户端用，秒级）
+#   cg-audit                常规检查（快）
 #   cg-audit --deep         扫描整棵树里的 .codegraph（服务器本地用）
 #   cg-audit --strict       WARN 也返回 1
 #   cg-audit --skip-adapter 不做适配器 tools/list 冒烟
@@ -21,11 +20,10 @@
 # shellcheck source=../lib/common.sh
 source "$SCRIPT_DIR/../lib/common.sh"
 
-deep=0; fast=0; strict=0; skip_adapter=0; writer_window=900
+deep=0; strict=0; skip_adapter=0; writer_window=900
 while (($# > 0)); do
   case "$1" in
```

### `harness/bin/cg-route`

- 上游 mtime：2026-12-14 17:41（4571 B） / 仓库 3770 B
- 上游侧独有 18 行 / 仓库侧独有 1 行
- 摘要：上游新增 `COLD_PREFIXES` 冷区识别与提示（`cold_prefix_for`），未登记路径若命中冷区明确说明非故障；仓库无此段。未覆盖，待人工合并。

```diff
--- Y:/RK3562Android/features/.harness/bin/cg-route
+++ harness/bin/cg-route
@@ -12,7 +12,7 @@
 #   cg-route --quiet <path>    机器可读：dir<TAB>tag<TAB>db_root
 #   cg-route --list            列出路由表
 #
-# 退出码：0 命中；1 未登记（含故意不建库的冷区，不是工具故障）；2 路由表缺失
+# 退出码：0 命中；1 不属于任何已登记一级根；2 路由表缺失
 set -uo pipefail
 
 SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
@@ -50,18 +50,6 @@
 target="${1:-}"
 if [[ -z "$target" ]]; then usage >&2; exit 1; fi
 
-# 冷区是配置里的显式决定，不是路由失败；只在 miss 时读 conf，避免热路径开销。
-cold_prefix_for() {
-  local t="$1" p conf="${HARNESS_CONF:-$HARNESS_ROOT/features/harness.conf}"
-  [[ -f "$conf" ]] || return 1
-  # shellcheck disable=SC1090
```

### `harness/bin/handoff`

- 上游 mtime：2026-12-14 17:39（22089 B） / 仓库 21518 B
- 上游侧独有 13 行 / 仓库侧独有 3 行
- 摘要：上游 `handoff init` 支持在 `features/<name>` 不存在时自动创建最小目录并提示；仓库要求目录已存在。未覆盖，待人工合并。

```diff
--- Y:/RK3562Android/features/.harness/bin/handoff
+++ harness/bin/handoff
@@ -16,7 +16,7 @@
 # 脚本**不替人写结论**；HUMAN 段留 TODO 时 handoff check 判 INCOMPLETE。
 #
 # 用法：
-#   handoff init <feature>              # features/<feature> 不存在时自动创建最小目录
+#   handoff init <feature>
 #   handoff new <feature> --note "..." --blocker "..." --next "..."
 #     可选实验设计：--hypothesis "..." --variable "..." --falsifier "..." --refute-n N --budget N
 #   handoff capture <feature>          只刷新 AUTO 段，不动 HUMAN 段
@@ -42,8 +42,7 @@
   cat <<'EOF'
 usage: handoff <init|new|capture|show|check|list> [feature] [options]
 
-  init     建第一份 current.md（五段+实验设计骨架，HUMAN 段留 TODO）；
-           features/<name> 不存在时自动创建最小目录（完整 feature 上下文另跑 prepare-feature）
+  init     建第一份 current.md（五段+实验设计骨架，HUMAN 段留 TODO）
   new      把 current.md 归档成 handoff-NNN.md，再建新一份；自动 capture
            --note "..."          本轮做了什么
```

### `harness/bin/harness-doctor`

- 上游 mtime：2026-12-15 09:37（14282 B） / 仓库 13214 B
- 上游侧独有 23 行 / 仓库侧独有 4 行
- 摘要：上游新增 `--full` 与 SMB 树默认降级 `--quick` 逻辑（含 `.smb-tree`/网络盘检测）；仓库无此参数。未覆盖，待人工合并。

```diff
--- Y:/RK3562Android/features/.harness/bin/harness-doctor
+++ harness/bin/harness-doctor
@@ -8,9 +8,8 @@
 # （2026-11-23 实测：.claude/settings.json 写死 Y:/ 导致服务器上每条 Bash 被拦）。
 #
 # 用法：
-#   bash features/.harness/bin/harness-doctor          # 人读体检（SMB 树默认 --quick）
+#   bash features/.harness/bin/harness-doctor          # 人读体检
 #   bash features/.harness/bin/harness-doctor --quick  # 跳过全库扫描（普通源码修改）
-#   bash features/.harness/bin/harness-doctor --full   # 强制完整模式（SMB 上建议 timeout 600 + 后台）
 #   bash features/.harness/bin/harness-doctor --strict # 有 WARN 也返回非 0
 #
 # 退出码：0 无 FAIL；1 有 FAIL；2 环境错误
@@ -30,12 +29,11 @@
   fi
 done
 
-strict=0; quick=0; full=0
+strict=0; quick=0
 while (($# > 0)); do
```

### `harness/bin/kb-init`

- 上游 mtime：2026-11-14 17:12（10580 B） / 仓库 11146 B
- 上游侧独有 0 行 / 仓库侧独有 8 行
- 摘要：已知刻意分叉：本地多出解决台账 `docs/debug/resolved-ledger.tsv` 初始化块（L-b 层，+8 行），上游无此段。保留本地版本。

```diff
--- Y:/RK3562Android/features/.harness/bin/kb-init
+++ harness/bin/kb-init
@@ -120,6 +120,14 @@
 - [ ] 结构变化后重跑 `bash features/.harness/bin/kb-index`
 EOF
 )"
+
+# ---- 解决台账（L-b 层：一行一问题，rg 快查；层级与闸门三问见 KB_PLAN 4.4）----
+# 表头行用真实 TAB 分隔（printf 生成，避免 heredoc 里 TAB 被编辑器改写成空格）。
+put "docs/debug/resolved-ledger.tsv" "$(cat <<'EOF'
+# 解决台账 resolved-ledger —— 一行一问题，rg 症状关键词快查；完整排查文档见同目录 *.md
+# 追加前先 rg 去重；落盘层级与闸门三问见 KB_PLAN.md 4.4；TAB 分隔 5 列。
+EOF
+)$(printf 'date\t症状/签名\t根因一句话\t修法\t关联(文件/文档)')"
 
 # ---- 内容仓目录 ----
 for d in "${DOCS_DIRS[@]}"; do
```

### `harness/examples/codegraph-roots.rk3562.tsv`

- 上游 mtime：2026-12-14 17:55（3888 B） / 仓库 4172 B
- 上游侧独有 3 行 / 仓库侧独有 5 行
- 摘要：数据行一致，仅表头注释不同（本地 5 行写明生成物/最长前缀/MCP 只暴露 explore，上游 3 行简表头）。保留本地版本。

```diff
--- Y:/RK3562Android/features/.harness/codegraph-roots.tsv
+++ harness/examples/codegraph-roots.rk3562.tsv
@@ -1,6 +1,8 @@
-# 本文件由 cg-roots sync 生成，勿手改（改 features/harness.conf 后重新生成）
-# 列：dir<TAB>tag<TAB>db_rel<TAB>langs<TAB>db_root
-# langs 为 unknown 时跑 cg-assert langs <root> 实测；或 cg-roots sync --langs
+# harness/examples/codegraph-roots.rk3562.tsv —— 由 cg-roots sync 生成的路由表样例
+# 事实源：features/harness.conf 的 ROOTS；修改配置后重跑 cg-roots sync，勿手改数据行。
+# 列：dir<TAB>tag<TAB>db_rel<TAB>langs<TAB>db_root；按最长前缀匹配，projectPath 取命中的叶子库根。
+# langs=unknown 时先跑 cg-assert langs <root> 实测。MCP 默认只暴露 codegraph_explore；
+# callers/impact/node/files/status 用 CLI，且 projectPath 必须恰好等于叶子库根。
 #dir	tag	db_rel	langs	db_root
 kernel-5.10/drivers/gpu	kernel-5.10	kernel-5.10/drivers/gpu/.codegraph	c,cpp	kernel-5.10/drivers/gpu
 kernel-5.10/drivers/net	kernel-5.10	kernel-5.10/drivers/net/.codegraph	c,cpp,objc	kernel-5.10/drivers/net
```

### `docs/KNOWLEDGE-BASE.md`

- 上游 mtime：2026-12-03 16:39（1754 B） / 仓库 8757 B
- 上游侧独有 22 行 / 仓库侧独有 132 行
- 摘要：本地大幅扩充（8757 B vs 上游 1754 B，+132/-22），包含方法论与项目约定；上游为简版。保留本地版本。

```diff
--- Y:/RK3562Android/features/.harness/docs/KNOWLEDGE-BASE.md
+++ docs/KNOWLEDGE-BASE.md
@@ -1,32 +1,142 @@
-# 知识库与 harness 的分工
+# 调试知识库的规则架构设计
 
-两者都沉淀信息，但职责不同，不要混放。
+> 本文说明**为什么这么设计、以及它如何成为 harness 的一部分**。
+> 规则正文随骨架部署到 `<树>/debugdoc/KB_PLAN.md`；L0 常驻入口是 `<树>/debugdoc/KB.md`。
+> 框架仓库只保存**通用模板与协议**，不保存任何项目内部资料。
 
-| 层 | 位置 | 存什么 | 谁消费 |
+## 1. 要解决的问题
+
+BSP 调试会在源码树里沉淀大量异构材料：原理图 PDF、评估记录、方案评审、补丁、
+复现脚本、上机日志、trace、截图、录音。它们有三个特点：
+
+1. **总量远超上下文**：一次全量加载会瞬间打爆 token 预算；
+2. **无引用链**：结论散落在文档里，无法追溯到证据；
+3. **多工具不一致**：不同 AI 客户端各读各的，容易「凭印象」给出结论。
```

### `docs/METRICS.md`

- 上游 mtime：2026-12-14 17:42（4800 B） / 仓库 4543 B
- 上游侧独有 5 行 / 仓库侧独有 3 行
- 摘要：上游更新：补充 `route hit%` 冷区说明与 `harness-session` 启动方式（上游 4800 B / 仓库 4543 B）。未覆盖，待人工合并。

```diff
--- Y:/RK3562Android/features/.harness/docs/METRICS.md
+++ docs/METRICS.md
@@ -39,7 +39,7 @@
 | 指标 | 公式 | 用途 |
 |---|---|---|
 | `incomplete%` | INCOMPLETE / verify_total | 验收环境缺口是否在收敛 |
-| `route hit%` | hit / (hit + miss) | 路径能否落到已登记叶子库；**miss 是覆盖指标，不是工具故障**，冷区（`harness.conf` 的 `COLD_PREFIXES`）miss 属预期 |
+| `route hit%` | hit / (hit + miss) | 路径能否落到已登记叶子库 |
 | `ripgrep share` | ripgrep / (ripgrep + codegraph_ok) | 回退率**代理**：代码检索中 ripgrep 的占比 |
 
 `ripgrep share` 不是严格的“失败后回退率”：按规则检索 `.xml/.dts/.mk` 等非代码
@@ -95,10 +95,8 @@
 ## 限制与维护
 
 - 数据只在本机 `.state`，跨机器不合并；Windows 与服务器各自统计。
-- PostToolUse hook 依赖启动目录加载根 `.claude/settings.json`；**从叶子目录直接
-  `claude` 不会触发**（2026-11-30~12-14 实测 61 条可捕获命令记录 0 条）。用
-  `bash features/.harness/bin/harness-session` 启动（cwd=树根 + `--add-dir`），
-  hooks 与 skills 才会加载。关键趋势以服务器侧为准。
+- PostToolUse hook 依赖 workspace 加载根 `.claude/settings.json`；在叶子目录启动
```

### `docs/USAGE.md`

- 上游 mtime：2026-12-15 10:09（6710 B） / 仓库 5477 B
- 上游侧独有 24 行 / 仓库侧独有 2 行
- 摘要：上游新增「会话启动（避免丢 hooks / skills）」整节与 `cg-audit --fast` 说明；仓库无此节。未覆盖，待人工合并。

```diff
--- Y:/RK3562Android/features/.harness/docs/USAGE.md
+++ docs/USAGE.md
@@ -2,28 +2,6 @@
 
 > 入口都在 `features/.harness/bin/`。所有脚本只用 bash + coreutils，Windows
 > 端用 Git Bash 执行；设备命令只在连接设备的 Windows 端运行。
-
-## 会话启动（避免丢 hooks / skills）
-
-Claude Code 的 project settings/skills 只按**启动目录**加载，不向父目录继承。
-从 `device/...` 等叶子目录直接 `claude` 会丢失树根 `.claude/settings.json`
-（metrics / adb guard hooks）和 `codegraph-nav`、`handoff` 等 skills。
-
-用启动器代替直连：
-
-```bash
-bash features/.harness/bin/harness-session          # 以当前目录为工作目录
-bash features/.harness/bin/harness-session --dir device/rockchip/rk3562/rk3562_t
-bash features/.harness/bin/harness-session --isolate   # 不加载用户级 settings/hooks
-bash features/.harness/bin/harness-session --dry-run   # 只看将执行的命令
```

### `docs/device-guard-hook.md`

- 上游 mtime：2026-12-15 10:09（5584 B） / 仓库 4890 B
- 上游侧独有 11 行 / 仓库侧独有 2 行
- 摘要：上游更新：adb 变量形式误报说明、`--isolate` 启动提示、SELFTEST 45/45 期望。未覆盖，待人工合并。

```diff
--- Y:/RK3562Android/features/.harness/docs/device-guard-hook.md
+++ docs/device-guard-hook.md
@@ -17,7 +17,7 @@
 |---|---|---|---|
 | 1 | 访问 `/proc/iep` | `cat /proc/iep/x`、`adb shell 'cat /proc/iep'` | `cat /proc/cpuinfo`（单文件安全） |
 | 2 | 对 `/proc` `/sys` `/dev` 递归 `grep -r` / `find` | `grep -r foo /proc`、`find /dev -name tty*` | `ripgrep` 源码树、`grep -r` 不带虚拟 FS 路径 |
-| 3 | 连续 `adb logcat` 无 `-d` 无 `timeout`；`adb wait-for-*` 无 `timeout` | `adb logcat`、`adb wait-for-device` | `adb logcat -d`、`timeout 30 adb -s <serial> wait-for-device` |
+| 3 | 连续 `adb logcat` 无 `-d` 无 `timeout`；`adb wait-for-*` 无 `timeout` | `adb logcat`、`adb wait-for-device` | `adb logcat -d`、`timeout 30 adb logcat -d` |
 | 4 | 裸敲 `pm disable/uninstall` 系统硬依赖包 | `pm disable-user com.android.sdksandbox` | `pm disable-user com.android.music`（非硬依赖） |
 | 5 | 宿主脚本改写 `system/sepolicy` | `sed -i ... system/sepolicy/private/...` | `grep -rn sepolicy system/sepolicy` |
 | 6 | 无授权刷机 / 清数据 | `adb sideload`、`fastboot flash`、`rm -rf /data` | `rm -rf /data/local/tmp/pkg` |
@@ -26,18 +26,9 @@
 规则 4 的硬依赖包（整 token 匹配，避免 `com.android.music` 误中 `android` 子串）：
 `com.android.sdksandbox`、`com.android.systemui`、`com.android.launcher3`、`com.android.settings`、`android`。
 
-> 红线 #3 与 #5 只检查真正的 `adb`/`fastboot` 调用（含 `A="adb ..."; $A ...` 变量形式）；
-> 在 `grep`/`sed`/`echo` 里检索或打印这些词不会被误拦（2026-12-14 修：读本文档的命令
-> 曾被误判为 adb 调用）。用户级 hook 若仍误报，可用
-> `harness-session --isolate` 启动（不加载用户级 settings/hooks）。
-
```

### `harness/kb/KB.md.template`

- 上游 mtime：2026-11-14 17:12（3209 B） / 仓库 3542 B
- 上游侧独有 1 行 / 仓库侧独有 5 行
- 摘要：本地模板扩充（3542 B vs 上游 3209 B，+5/-1），多出本地知识库字段/约定；上游无。保留本地版本。

```diff
--- Y:/RK3562Android/features/.harness/kb/KB.md.template
+++ harness/kb/KB.md.template
@@ -27,6 +27,9 @@
 | 官方 PDF 文档 | rkdocs | `index/rkdocs.md` |
 | 源码符号/调用链 | （走规则正文） | codegraph MCP，见树根规则正文 |
 
+- **解决台账**：`docs/debug/resolved-ledger.tsv`（一行一问题，TAB 分 5 列）。
+  查「某问题当年怎么修的」先 `rg` 台账再翻全文；追加前去重，层级与闸门见 `KB_PLAN.md` 4.4。
+
 ## 3. 披露协议（强制）
 - **R0** 只读本文件。
 - **R1** 任务→类别→只读命中类别 1–2 个 L1 索引（单文件 ≤5KB）。
@@ -34,7 +37,8 @@
 - **R3** 读候选文档头部摘要（L2）后，再决定读全文（L3）。
 - **R4** md 按节读；PDF 先转 md 落盘 `docs/rkdocs-md/` 再读；媒体证据按需单文件。
 - **R5** 单任务预算 ≤50K tokens（L0+L1 ≤3K，L2 ≤5K）；超限先出摘要再问。
-- **R6** 结论必须引用来源（相对路径 / [ID] / `RKDocs:<路径>`）；新结论落盘 `docs/` 对应类别。
+- **R6** 结论必须引用来源（相对路径 / [ID] / `RKDocs:<路径>`）；新结论按**落盘闸门**
+  （闸门三问，见 `KB_PLAN.md` 4.4）分级落盘：≥2 条写全文、1 条记台账、0 条只留 git + handoff。
 - **R7** 索引无条目即如实说明，禁止臆测文档内容。
```

### `harness/kb/KB_PLAN.md.template`

- 上游 mtime：2026-11-14 17:12（14432 B） / 仓库 16075 B
- 上游侧独有 0 行 / 仓库侧独有 26 行
- 摘要：本地模板扩充（16075 B vs 上游 14432 B，+26 行），含落盘分级等本地规划；上游无。保留本地版本。

```diff
--- Y:/RK3562Android/features/.harness/kb/KB_PLAN.md.template
+++ harness/kb/KB_PLAN.md.template
@@ -133,6 +133,32 @@
 - 引用格式：`[D-0001]`、`[P-0001]`、`[S-0001]`、`RKDocs:<相对路径>`、`debugdoc/docs/debug/xxx.md`。
 - **结论必须带来源引用**；索引/摘要无此条目时明确说「索引无此条目」，禁止臆测文档内容。
 
+### 4.4 解决台账与落盘闸门（防止索引被淹没）
+
+**不是每个已解决的问题都要写成完整文档。** 全部自动落盘有三个代价：
+L1 索引超预算（单索引 ≤5KB）、低复发问题成为噪声、以及把没有四段证据的
+「已解决」写成看似权威的记录（违反诚实性铁律）。按三层分级：
+
+| 层级 | 载体 | 适用 |
+|---|---|---|
+| L-a 默认层 | git 提交信息 + `handoff` 接力卡 | 一次性、低复发问题（不进知识库） |
+| L-b 台账层 | `docs/debug/resolved-ledger.tsv`（一行一问题） | 根因或修法值得记，但不需要全文 |
+| L-c 文档层 | 完整排查文档（4.1 命名 + 4.2 头部） | 闸门三问命中 ≥2 条 |
+
+**闸门三问**（写 L-b / L-c 前逐条判断）：
+1. **根因非显而易见？** 隔着协议层 / 构建系统 / 时序，一眼看不出；
```

### `harness/lib/common.sh`

- 上游 mtime：2026-12-04 08:52（14481 B） / 仓库 14617 B
- 上游侧独有 3 行 / 仓库侧独有 5 行
- 摘要：受保护：上游把 `canon_path()` 改为对 `/x/` 开头路径跳过 cygpath；本地保留无条件 cygpath 归一口径（否则 `Y:/` 与 `/y/`、`C:/.../Temp` 与 `/tmp` 分叉），另多合并记录注释。未覆盖。

```diff
--- Y:/RK3562Android/features/.harness/lib/common.sh
+++ harness/lib/common.sh
@@ -61,9 +61,7 @@
     *) p="$(norm_path "$PWD")/$p" ;;
   esac
   p="$(norm_path "$p")"
-  # Git Bash already gives us the stable /y/... form for drive paths. Avoid a
-  # costly cygpath round-trip through SMB when the path is already canonical.
-  if command -v cygpath >/dev/null 2>&1 && [[ ! "$p" =~ ^/[A-Za-z]/ ]]; then
+  if command -v cygpath >/dev/null 2>&1; then
     w="$(cygpath -w "$p" 2>/dev/null || true)"
     [[ -n "$w" ]] && p="$(norm_path "$w")"
   fi
@@ -370,6 +368,10 @@
 # 事件表：epoch<TAB>iso<TAB>host<TAB>event<TAB>feature<TAB>result<TAB>pass<TAB>fail<TAB>skip<TAB>value<TAB>note
 # 用途：验收 RESULT 分布 / INCOMPLETE 比例、cg-route 命中率、codegraph 与 ripgrep 使用量。
 # 写失败绝不影响主流程；HARNESS_METRICS_DISABLE=1 可关闭。
+#
+# 【合并记录 2026-12-04】函数体取自上游同名实现。上游同时对 canon_path() 做了
+# “/x/ 开头的盘符路径跳过 cygpath”的改动，本地**未采纳**：那会让 /y/... 与 Y:/...、
```

### `harness/root-rules/AGENTS.md`

- 上游 mtime：2026-12-16 09:05（3693 B） / 仓库 3103 B
- 上游侧独有 6 行 / 仓库侧独有 0 行
- 摘要：上游更新：新增 `harness-session` 启动要求、`COLD_PREFIXES` 冷区说明、代码注释规则；仓库旧版。未覆盖，待人工合并。

```diff
--- Y:/RK3562Android/features/.harness/root-rules/AGENTS.md
+++ harness/root-rules/AGENTS.md
@@ -21,16 +21,12 @@
 - SMB 项目的 MCP 使用 `features/.harness/bin/codegraph-mcp-guard`：它在 SMB 树内
   自动切到 `codegraph-smb-mcp` 只读适配器，Windows 本地盘项目仍用正常 serve。
   会话尽量开在树根；叶子目录只作为 `projectPath`（settings/MCP 不向上继承）。
-  从叶子目录启动用 `bash features/.harness/bin/harness-session`（cwd=树根 +
-  `--add-dir`），否则根 hooks/skills 不加载。
 - `projectPath` 必须**恰好是** `cg-route` 给出的叶子库根；子目录/嵌套库会被拒绝。
 - 查询应给准确符号或文件名，`maxFiles` 通常 1 到 3。`STALE` 可有限查询，
   但近期改动和关键调用关系必须用源码复核。
 - `MISSING/TIMEOUT/CORRUPT`、真实查询失败或解析失败才整体回退。不得把失败
   写成“符号不存在”。
 - 索引边界体检用 `bash features/.harness/bin/cg-audit`（游离/嵌套库、SMB 写入证据）。
-- `harness.conf` 的 `COLD_PREFIXES`（如 `kernel-5.10/drivers/scsi`、`packages/modules/`）
-  是设计上不建库的冷区；`cg-route` 报未登记属预期，直接用 ripgrep，不算失败。
 
 ## 修改与验证
 
@@ -42,8 +38,6 @@
```

### `harness/root-rules/CLAUDE.md`

- 上游 mtime：2026-12-16 09:05（8191 B） / 仓库 6773 B
- 上游侧独有 23 行 / 仓库侧独有 1 行
- 摘要：上游更新：新增 `harness-session` 启动说明、规则 10（`COLD_PREFIXES` 冷区）、第 9 节「代码注释」规范全文；仓库旧版。未覆盖，待人工合并。

```diff
--- Y:/RK3562Android/features/.harness/root-rules/CLAUDE.md
+++ harness/root-rules/CLAUDE.md
@@ -39,9 +39,7 @@
 2. 路由归属声明一次即可，不必每个 grep/read 前重复。
 3. Windows SMB 项目走 `codegraph-mcp-guard`（自动切 `codegraph-smb-mcp` 只读适配器）；
    服务根是整个树，`projectPath` 必须**恰好等于**叶子库根，子目录/嵌套库会被拒绝。
-   会话尽量开在树根：settings/MCP 不向叶子目录继承。从叶子目录启动用
-   `bash features/.harness/bin/harness-session`（cwd=树根 + `--add-dir`）；
-   直接 `claude` 会静默丢掉根 hooks（metrics / adb guard）和 skills。
+   会话尽量开在树根：settings/MCP 不向叶子目录继承。
 4. Codex 配置在 `.codex/config.toml`；Claude 在 `.mcp.json` 或 `.claude.json`
    项目作用域。健康检查：`codex mcp get codegraph`、`claude mcp get codegraph`。
 5. 查询给准确符号/文件名/聚焦问题，`maxFiles` 1–3；不要用宽泛自然语言换整库源码。
@@ -52,8 +50,6 @@
 8. `.xml/.mk/.bp/.dts/.dtsi/.aidl/.sh/.json`、配置/字符串/注释/宏，以及
    `tests/ vts/ samples/ gen/ out/ build/` 一律 ripgrep。
 9. 跨叶子库调用链逐段查询，注明“此处跨库，调用链只到本库边界”。
-10. 未登记路径若属 `harness.conf` 的 `COLD_PREFIXES`（如 `kernel-5.10/drivers/scsi`、
-    `packages/modules/`），是设计上不建库，按规则 8 用 ripgrep，不算失败。
 
```

### `harness/skills/adb-device-debug/SKILL.md`

- 上游 mtime：2026-12-15 10:09（10192 B） / 仓库 9888 B
- 上游侧独有 2 行 / 仓库侧独有 2 行
- 摘要：上游更新红线 #3 正确写法（`timeout 30 adb ... logcat -d -t 200`）及 `harness-session`/`--isolate` 接入说明；仓库旧版。未覆盖，待人工合并。

```diff
--- Y:/RK3562Android/features/.harness/skills/adb-device-debug/SKILL.md
+++ harness/skills/adb-device-debug/SKILL.md
@@ -99,14 +99,14 @@
 **拦截的命令类**：
 1. 访问 `/proc/iep`（红线#1，panic）；
 2. 对 `/proc`、`/sys`、`/dev` 递归 `grep -r` / `find`（红线#2，挂死/命中 iep）；
-3. 连续 `adb logcat` 无 `-d` 且无 `timeout`、`adb wait-for-*` 无 `timeout`（红线#3，卡死 agent）。正确写法：`timeout 30 adb -s <serial> logcat -d -t 200`、`timeout 30 adb -s <serial> wait-for-device`；
+3. 连续 `adb logcat` 无 `-d` 且无 `timeout`、`adb wait-for-*` 无 `timeout`（红线#3，卡死 agent）；
 4. 直接 `pm disable/uninstall` 系统硬依赖包（`com.android.sdksandbox` / `systemui` / `launcher3` / `settings` / `android`）—— 防 brick（2026-10-31 实测 brick 教训）。
 5. **本机无 adb 时的任何真实 adb 调用**（2026-11-23）：服务器不连设备，直接提示切到 Windows 端，避免反复 `command not found` 重试。
 6. **宿主脚本改写 `system/sepolicy`**（2026-11-26）：`sed -i` / `cp` / `mv` / `tee` / 重定向等写操作；读取/检索放行。
 7. **无授权刷机/清数据**（2026-11-26）：`adb sideload`、`fastboot flash|erase|format`、`rm -rf /data|/system|/vendor|/`。
 8. **网络盘 git 写操作**（2026-11-26）：cwd 或 `git -C` 目标在 SMB/UNC（Windows 的 `Y:\`）时，拦截 `commit/push/tag/merge/rebase/reset/checkout/switch/stash/clean/worktree/...`；提交只在本地盘副本上做。
 
-**接入方式**（Claude Code / OpenCode，已在仓库根 `.claude/settings.json`、`.opencode/settings.json` 注册）。这些 hook 只按启动目录加载：从叶子目录启动请用 `features/.harness/bin/harness-session`，否则护栏不会生效；需要跳过用户级 settings/hooks 时加 `--isolate`。
+**接入方式**（Claude Code / OpenCode，已在仓库根 `.claude/settings.json`、`.opencode/settings.json` 注册）：
 ```json
 { "hooks": { "PreToolUse": [ { "matcher": "Bash",
     "hooks": [ { "type": "command",
```

### `harness/skills/codegraph-nav/SKILL.md`

- 上游 mtime：2026-12-14 17:43（11164 B） / 仓库 10946 B
- 上游侧独有 4 行 / 仓库侧独有 1 行
- 摘要：上游新增第 8 条：`cg-route` 提示属冷区（`COLD_PREFIXES`）时直接用 ripgrep，不算 harness 故障；仓库无此条。未覆盖，待人工合并。

```diff
--- Y:/RK3562Android/features/.harness/skills/codegraph-nav/SKILL.md
+++ harness/skills/codegraph-nav/SKILL.md
@@ -150,10 +150,7 @@
 5. 库状态 `stale` / `missing`，或 `cg-assert langs` 返回 3（库缺失或 `database disk image is malformed`）；
 6. `cg-bench` 判 `TIMEOUT` / `OVERSIZE` / `SLOW`，或 MCP 返回 busy/retry 提示；
 7. SMB 适配器报 `projectPath must be the leaf-library root`：说明传了子目录/嵌套库，
-   改用报错里给出的根；报 `route table missing` 时先让服务器跑 `cg-roots sync`；
-8. `cg-route` 报未登记且提示属冷区（`harness.conf` 的 `COLD_PREFIXES`，如
-   `kernel-5.10/drivers/scsi`、`packages/modules/`）：设计上不建库，直接用 ripgrep，
-   这不是 harness 故障。
+   改用报错里给出的根；报 `route table missing` 时先让服务器跑 `cg-roots sync`。
 
 回退时明确说一句：「codegraph 解析失败/未同步，切换 ripgrep 检索」。
 
```

### `harness/skills/debugdoc-kb/SKILL.md`

- 上游 mtime：2026-12-02 11:12（4776 B） / 仓库 6253 B
- 上游侧独有 1 行 / 仓库侧独有 24 行
- 摘要：已知刻意分叉：本地保留「问题落盘闸门（三问）」整节与 R6 口径（+24 行）；上游 R6 仅写按命名规范落盘。保留本地版本。

```diff
--- Y:/RK3562Android/features/.harness/skills/debugdoc-kb/SKILL.md
+++ harness/skills/debugdoc-kb/SKILL.md
@@ -31,12 +31,34 @@
 | R3 | 先读候选文档 L2 头部摘要 | 不跳过摘要直接读全文 |
 | R4 | md 按节读；PDF 先转 md 再定向抽取 | 禁止 PDF 整本加载；单次 ≤5K tokens |
 | R5 | 单任务 ≤50K tokens（L0+L1 ≤3K，L2 ≤5K） | 超预算先出摘要再问 |
-| R6 | 结论引用来源；新结论按命名规范落盘 | 引用 = 相对路径 / `[D-xxxx]` / `RKDocs:<路径>` |
+| R6 | 结论引用来源；新结论按**落盘闸门**分级落盘（见下节） | 引用 = 相对路径 / `[D-xxxx]` / `RKDocs:<路径>` |
 | R7 | 索引无条目即如实说明 | 禁止臆测文档内容 |
 
 类别路由（L1 文件）：`schematics` / `manuals` / `eval` / `plan` / `debug` /
 `patch` / `scripts` / `evidence` / `raw` / `rkdocs`，对应
 `debugdoc/index/debugdoc-<类>.md`（官方 PDF 为 `index/rkdocs.md`）。
+
+## 问题落盘闸门（R6 落盘前的强制三问）
+
+**不是每个已解决的问题都要写成完整文档。** 全部自动落盘会淹没 L1 索引预算
+（单索引 ≤5KB），也会把没有证据支撑的「已解决」写成看似权威的记录。
+R6 落盘前先过**闸门三问**：
+
```

### `harness/skills/handoff/SKILL.md`

- 上游 mtime：2026-12-14 17:42（7359 B） / 仓库 7019 B
- 上游侧独有 6 行 / 仓库侧独有 1 行
- 摘要：上游新增 `handoff init` 自动建目录说明与「不要接管道（会吞退出码）」提醒；仓库无。未覆盖，待人工合并。

```diff
--- Y:/RK3562Android/features/.harness/skills/handoff/SKILL.md
+++ harness/skills/handoff/SKILL.md
@@ -51,12 +51,7 @@
 bash features/.harness/bin/handoff check <feature>
 ```
 
-首次使用先 `handoff init <feature>`；`features/<feature>` 不存在时会自动创建最小目录
-（完整 feature 上下文另跑 `prepare-feature`）。`handoff list` 看哪些 feature 有接力卡。
-
-> 不要把 handoff 命令接在 `| tail` / `| head` 后面：管道会把非 0 退出码变成 0，
-> 失败会被当成成功（2026-11/12 实测）。需要截断时先重定向到文件，或加 `set -o pipefail`。
-
+首次使用先 `handoff init <feature>`；`handoff list` 看哪些 feature 有接力卡。
 全量编译前先 `bash features/.harness/bin/pre-build-check`（见该脚本头注释）。
 
 ## 五段 + 实验设计
```

### `harness/tests/smoke-harness.sh`

- 上游 mtime：2026-12-15 09:48（4798 B） / 仓库 4790 B
- 上游侧独有 2 行 / 仓库侧独有 2 行
- 摘要：上游更新：metrics 回归 timeout 60→180，`cg-audit` 调用加 `--fast`；仓库旧版。未覆盖，待人工合并。

```diff
--- Y:/RK3562Android/features/.harness/tests/smoke-harness.sh
+++ harness/tests/smoke-harness.sh
@@ -87,7 +87,7 @@
 fi
 
 # ---- 7b. metrics 回归 ----
-metrics_out="$(timeout 180 bash "$TESTS_DIR/test-metrics.sh" 2>&1)"; metrics_rc=$?
+metrics_out="$(timeout 60 bash "$TESTS_DIR/test-metrics.sh" 2>&1)"; metrics_rc=$?
 if (( metrics_rc == 0 )) && printf '%s' "$metrics_out" | grep -q '^RESULT PASS'; then
   ok "metrics 回归通过（$(printf '%s' "$metrics_out" | grep -c '^PASS') 项）"
 else
@@ -95,7 +95,7 @@
 fi
 
 # ---- 8. cg-audit 可运行（FAIL 由 audit 自己报告，不在 smoke 重复判失败）----
-audit_out="$(timeout 180 bash "$BIN/cg-audit" --fast --skip-adapter 2>&1)"; audit_rc=$?
+audit_out="$(timeout 180 bash "$BIN/cg-audit" --skip-adapter 2>&1)"; audit_rc=$?
 case "$audit_rc" in
   0) ok "cg-audit 可运行（$(printf '%s' "$audit_out" | grep '^SUMMARY' | head -1)）" ;;
   1) ok "cg-audit 可运行并报告 FAIL（见 cg-audit 输出）" ;;
```

### `harness/tests/test-metrics.sh`

- 上游 mtime：2026-12-04 08:58（2970 B） / 仓库 3513 B
- 上游侧独有 3 行 / 仓库侧独有 11 行
- 摘要：已知刻意分叉：本地守卫仅当真实源码树（`features/harness.conf` + `device/`）存在才断言 `cg-route` 自记录，否则 SKIP；上游写法在框架仓内必假红。保留本地版本。

```diff
--- Y:/RK3562Android/features/.harness/tests/test-metrics.sh
+++ harness/tests/test-metrics.sh
@@ -47,9 +47,17 @@
 has 'Route  : total=3' && ok "hook 跳过 cg-route（不重复计数）" || bad "hook 重复计数 cg-route" "$OUT"
 
 # ---- 3. cg-route 自记录 ----
-HARNESS_METRICS_DIR="$T" bash "$BIN/cg-route" device/rockchip >/dev/null 2>&1
-OUT="$(bash "$M" report --all 2>&1)"
-has 'Route  : total=4 hit=3' && ok "cg-route 自记录 hit" || bad "cg-route 自记录" "$OUT"
+# 【本地增强 2026-12-04】本用例需要真实源码树：cg-route 的 HARNESS_ROOT 取 bin/../../..，
+# 框架仓内它指向仓库上一级、没有 features/harness.conf，device/rockchip 也不存在，
+# route_for 必判 miss → 用例假红。装好的树里照常断言，不跳过。
+TREE_ROOT="$(cd "$BIN/../../.." && pwd -P)"
+if [[ -f "$TREE_ROOT/features/harness.conf" && -d "$TREE_ROOT/device" ]]; then
+  HARNESS_METRICS_DIR="$T" bash "$BIN/cg-route" device/rockchip >/dev/null 2>&1
+  OUT="$(bash "$M" report --all 2>&1)"
+  has 'Route  : total=4 hit=3' && ok "cg-route 自记录 hit" || bad "cg-route 自记录" "$OUT"
+else
+  echo "SKIP  cg-route 自记录（框架仓无源码树：$TREE_ROOT/features/harness.conf 不存在）"
+fi
```

### `harness/tests/test-smb-adapter.sh`

- 上游 mtime：2026-12-15 09:35（6409 B） / 仓库 6287 B
- 上游侧独有 20 行 / 仓库侧独有 14 行
- 摘要：上游重写 Windows 路径统一逻辑（`cygpath -u`/`-m` 分离 `TP`/`T`）与 fake shim（`codegraph-shim.js`）；仓库为旧版 `T_UNIX` 方案。未覆盖，待人工合并。

```diff
--- Y:/RK3562Android/features/.harness/tests/test-smb-adapter.sh
+++ harness/tests/test-smb-adapter.sh
@@ -29,15 +29,12 @@
 command -v node >/dev/null 2>&1 || { echo "SKIP: 本机无 node（无法测 adapter）"; exit 0; }
 
 T="$(mktemp -d "${TMPDIR:-/tmp}/smb-adapter.XXXXXX")" || exit 1
-# Git Bash: node 是原生 Windows 程序，--root 会被 MSYS 转换而 JSON 里的 projectPath 不会，
-# 导致两者解析到不同根。统一用 Windows 路径传参/读写，PATH 仍用 POSIX 形式。
-if command -v cygpath >/dev/null 2>&1; then
-  TP="$(cygpath -u "$T")"
-  T="$(cygpath -m "$T")"
-else
-  TP="$T"
-fi
-cleanup() { (( KEEP == 1 )) && echo "保留临时目录：$T" || rm -rf "$T"; }
+# Git Bash 的 /tmp/... 在 JSON 参数里原样传给 Windows node，会被 path.resolve
+# 解释成 C:/tmp/... 而误判为树外路径。有 cygpath 时转成 Windows 原生盘符形式，
+# 同时保留 POSIX 形式供 PATH/rm 使用。
+T_UNIX="$T"
+command -v cygpath >/dev/null 2>&1 && T="$(cygpath -m "$T")"
```

## 3. 未同步项与仓库独有

- **按规则不同步**：`.state/`、`.installed.tsv`、`.harness-version`、`.smb-tree`、任何 `.codegraph/`、`bin/__pycache__/`。
- **仓库有、上游无（保留不删）**：本报告、`docs/DESIGN.md`、`docs/CODEGRAPH.md`、`docs/TROUBLESHOOTING.md`、
  `harness/examples/codegraph-roots.example.tsv`、`harness/skills/reserved/`，以及此前登记过的仓库独有脚本
  （`cg-build`、`cg-ensure`、`cg-exclude`、`cg-roots`、`bootstrap.sh`、`templates/feature-drift-ignore` 等）。
- **映射例外**：上游 `codegraph-roots.tsv` 对应仓库 `harness/examples/codegraph-roots.rk3562.tsv`（上游是生成物，仓库留样例）。
- **受保护清单**：`harness/lib/common.sh` 本次仍与上游不同（未覆盖）；`harness/tests/test-harness.sh`、
  `harness/bin/check-drift`、`harness/bin/cg-ensure` 当前与上游逐字节一致。

## 4. 验证（2026-12-16 同步）

| 命令 | 结果 |
|---|---|
| `bash harness/tests/test-harness.sh --no-index` | `SUMMARY PASS=118 FAIL=0 SKIP=14` —— **PASS**（耗时约 9 分 40 秒） |

注：`SKIP=14` 比上次（13）多 1 项，为新增 `harness-session.cmd` 非 shell 脚本跳过 `bash -n` 所致。

## 5. 知识内容闸门

- 提交前：`git add -A` 后以 `^docs/kb/|^debugdoc/|(^|/)KB(_PLAN)?\.md$` 校验暂存区，输出必须为空。
- 提交后：`git ls-tree -r --name-only HEAD` 同口径复验，输出必须为空。
- 未删除 `docs/kb/`，未使用 `git clean -x`，未改写历史。

## 6. 历史

- 2026-12-04：人工裁决 18 项差异，10 项吸收上游、8 项保留本地（明细见 `git show a97a9a0:docs/UPSTREAM-SYNC.md`）。
- 2026-12-11：定时同步，0 新增、7 项差异登记（提交 `b9e475b`）。
- 2026-12-12：吸收 `test-harness.sh` 上游用例（第 10–14 节 + legacy 守卫），差异收敛到 6 项（提交 `72ff496`）。
- 2026-12-14：定时巡检，上游自 12-04 起无改动，0 新增、差异维持 6 项，仅刷新本报告（提交 `4d3d78e`）。
- 2026-12-16：同步上游 12-14 ~ 12-16 更新，新增 2 个 `harness-session*`，23 项差异登记待合并。

