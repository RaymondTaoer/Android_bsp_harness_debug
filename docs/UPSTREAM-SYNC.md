# 上游 harness 同步报告

- **生成时间**：2026-12-04 16:35 (+08:00)
- **上游源**：`Y:\RK3562Android\features\.harness`（只读）
- **目标**：本仓库 `main`，起点 HEAD `29c69f4`
- **硬约束**：只收框架；`docs/kb/`、`debugdoc/`、KB 正文、评估报告、原理图/客户资料永不入索引
- **比对口径**：99 个映射项逐文件 `cmp` → 新增 6 / 相同 75 / 内容不同 18。
- **状态**：18 项内容不同 → 18 项已于 **2026-12-04 17:20 由人工裁决并合并**（10 项吸收上游、8 项继续保留本地）；
  本轮结束后比对结果为 **新增 0 / 相同 90 / 差 9**，剩下 9 项全是刻意分叉。合并明细见第 6 节，
  第 2.1 节保留合并前的差异快照作为证据。
  `diff` 摘要用 `diff -u --strip-trailing-cr`（两侧工作区均为 CRLF，否则整文件噪声）；
  `-` 为仓库侧独有行，`+` 为上游侧独有行。

## 1. 新增文件（6 项，已复制）

| 相对路径 | 上游 mtime | 字节 | 用途 |
|---|---|---|---|
| `harness/bin/harness-metrics` | 2026-12-04 08:57 | 7893 | 轻量度量 CLI：record-verify/route/fallback/codegraph 与 report/status/path/prune |
| `harness/bin/harness-metrics-hook` | 2026-12-04 08:54 | 632 | PostToolUse hook 薄壳：只在命令疑似 codegraph/rg/cg-route 时转 Python，恒退 0、不写 stdout |
| `harness/bin/harness-metrics-hook.py` | 2026-12-04 09:01 | 3392 | hook 分类器：解析 hook JSON 按 TSV 追加事件，异常静默 |
| `docs/METRICS.md` | 2026-12-04 09:01 | 4543 | 度量口径：事件列定义、自动写入点、趋势解读 |
| `harness/root-rules/opencode-settings.json` | 2026-12-04 09:43 | 364 | OpenCode 客户端 hook 配置快照（PreToolUse 设备守护 / PostToolUse 度量） |
| `harness/tests/test-metrics.sh` | 2026-12-04 08:58 | 2970 | harness-metrics 回归（临时目录，不碰真实指标） |

新增文件已做敏感词扫描（`Y:/`、`/y/`、`10.188.`、实例路径、客户、原理图、U1003/R1015、EC800M、debugdoc 等）**无命中**，
属纯框架工具与文档。语法校验：三个 shell 脚本 `bash -n` 通过，`harness-metrics-hook.py` 经 `ast.parse` 通过。

> 本轮上游集中在 **2026-12-04 08:45–09:43** 的一次「轻量度量（harness-metrics）」子系统落地：
> 6 个新增文件 + 10 个既有文件的接入改动。上游在此期间明显活跃，不再静止。

## 2. 内容不同（18 项，一律未覆盖）

按不变式「内容不同一律不覆盖」全部保持仓库现状，仅登记。mtime 均为上游侧时间。

### 2.1 本节为合并前快照（10 项，已于 17:20 合并，明细见第 6 节）

#### `harness/bin/cg-route`

- 上游 mtime：2026-12-04 08:52 ｜ 仓库侧独有 4 行 / 上游侧独有 7 行
- 摘要：每次解析都写 metrics（route hit/miss，含 exit 2 与 exit 3 分支），并支持 HARNESS_METRICS_DISABLE 关闭

```diff
--- /d/workspace/user/android_bsp_harness/harness/bin/cg-route	2026-12-03 11:23:58.721964300 +0800
+++ /y/RK3562Android/features/.harness/bin/cg-route	2026-12-04 08:52:43.236610500 +0800
@@ -54,10 +54,13 @@
 route="$(route_for "$target")" || route_rc=$?
 
 case "$route_rc" in
-  0) : ;;
-  3) echo "error: 目标是源码树根，不属于任何一级根；请指定具体一级目录或子路径" >&2; exit 1 ;;
-  2) echo "error: 路由表缺失 $ROOTS_TSV" >&2; exit 2 ;;
-  *) echo "error: 未登记的路径（不属于任何已登记库）：$target" >&2
+  0) metrics_record route "" hit "" "" "" "$target" ;;
+  3) metrics_record route "" miss "" "" "" "$target"
+     echo "error: 目标是源码树根，不属于任何一级根；请指定具体一级目录或子路径" >&2; exit 1 ;;
+  2) metrics_record route "" miss "" "" "" "$target"
+     echo "error: 路由表缺失 $ROOTS_TSV" >&2; exit 2 ;;
+  *) metrics_record route "" miss "" "" "" "$target"
+     echo "error: 未登记的路径（不属于任何已登记库）：$target" >&2
      echo "       已登记：$(awk -F'\t' '!/^#/ && NF>=5 {printf "%s ", $1}' "$ROOTS_TSV" 2>/dev/null)" >&2
      exit 1 ;;
 esac
```

#### `harness/bin/codegraph-smb-mcp`

- 上游 mtime：2026-12-04 08:56 ｜ 仓库侧独有 0 行 / 上游侧独有 23 行
- 摘要：新增 metricsAppend：MCP 调用只记事件与叶子库路径，不记 query 内容，写失败不影响查询

```diff
--- /d/workspace/user/android_bsp_harness/harness/bin/codegraph-smb-mcp	2026-12-03 14:58:07.868525000 +0800
+++ /y/RK3562Android/features/.harness/bin/codegraph-smb-mcp	2026-12-04 08:56:11.050468700 +0800
@@ -22,6 +22,7 @@
 
 const childProcess = require("node:child_process");
 const fs = require("node:fs");
+const os = require("node:os");
 const path = require("node:path");
 const readline = require("node:readline");
 
@@ -73,6 +74,28 @@
 const isWindows = process.platform === "win32";
 const toolTimeout = toPositiveInt(process.env.CODEGRAPH_MCP_TOOL_TIMEOUT_MS, 240000);
 
+// 轻量度量：只记录事件计数与叶子库路径，不记录 query 内容。写失败不影响查询。
+const metricsDir = process.env.HARNESS_METRICS_DIR ||
+  path.join(treeRoot, "features", ".harness", ".state", "metrics");
+
+function metricsAppend(event, result, note) {
+  try {
```

#### `harness/bin/harness-doctor`

- 上游 mtime：2026-12-04 08:59 ｜ 仓库侧独有 1 行 / 上游侧独有 1 行
- 摘要：脚本存在性清单补 harness-metrics 与 harness-metrics-hook

```diff
--- /d/workspace/user/android_bsp_harness/harness/bin/harness-doctor	2026-12-03 16:51:03.226378000 +0800
+++ /y/RK3562Android/features/.harness/bin/harness-doctor	2026-12-04 08:59:10.239712500 +0800
@@ -281,7 +281,7 @@
 fi
 
 # ---- 5. 生成器与索引位置 ----
-for s in sync-agent-rules cg-route cg-build-server cg-sync-changed codegraph-smb-mcp codegraph-mcp-guard cg-audit verify-codegraph-timer repo-git sync-root-rules; do
+for s in sync-agent-rules cg-route cg-build-server cg-sync-changed codegraph-smb-mcp codegraph-mcp-guard cg-audit verify-codegraph-timer repo-git sync-root-rules harness-metrics harness-metrics-hook; do
   [[ -f "$HARNESS_ROOT/features/.harness/bin/$s" ]] && ok "存在 features/.harness/bin/$s" || fail "缺少 features/.harness/bin/$s"
 done
 [[ -f "$HARNESS_ROOT/CLAUDE.md" ]] && ok "根约束 CLAUDE.md 存在" || fail "缺少根 CLAUDE.md"
```

#### `harness/bin/sync-root-rules`

- 上游 mtime：2026-12-04 08:59 ｜ 仓库侧独有 0 行 / 上游侧独有 1 行
- 摘要：快照清单新增 .opencode/settings.json 映射为 opencode-settings.json

```diff
--- /d/workspace/user/android_bsp_harness/harness/bin/sync-root-rules	2026-12-03 16:42:37.172978900 +0800
+++ /y/RK3562Android/features/.harness/bin/sync-root-rules	2026-12-04 08:59:10.192710400 +0800
@@ -34,6 +34,7 @@
   "$HARNESS_ROOT/CLAUDE.md|CLAUDE.md"
   "$HARNESS_ROOT/AGENTS.md|AGENTS.md"
   "$HARNESS_ROOT/.claude/settings.json|claude-settings.json"
+  "$HARNESS_ROOT/.opencode/settings.json|opencode-settings.json"
   "$HARNESS_ROOT/.codex/config.toml|codex-config.toml"
 )
 
```

#### `docs/USAGE.md`

- 上游 mtime：2026-12-04 08:59 ｜ 仓库侧独有 0 行 / 上游侧独有 3 行
- 摘要：命令索引新增 harness-metrics report/status/record-* 与 harness-metrics-hook 三行

```diff
--- /d/workspace/user/android_bsp_harness/docs/USAGE.md	2026-12-04 08:21:39.038087700 +0800
+++ /y/RK3562Android/features/.harness/docs/USAGE.md	2026-12-04 08:59:31.349676100 +0800
@@ -82,6 +82,9 @@
 | `install-windows-mcp.ps1` | 同上，ASCII 薄壳转调 Node |
 | `publish-scrub` | 发布前清理敏感/临时内容 |
 | `harness-lease enter|status|leave` | 双主机协作租约 |
+| `harness-metrics report [--days N|--today|--all]` | 验收 RESULT 分布、INCOMPLETE 比例、route 命中率、ripgrep 占比周趋势 |
+| `harness-metrics status/path/prune/record-*` | 今日视图、数据路径、保留期清理、手工记录 |
+| `harness-metrics-hook` | PostToolUse hook 入口（自动记 CLI codegraph/ripgrep，不手动调用） |
 | `repo-git harness|debugdoc ...` | 在两个独立仓执行 git（Samba 端可提交；不碰 AOSP 主仓） |
 | `harness-git ...` | 等价 `repo-git harness`（兼容旧用法） |
 | `sync-root-rules [--check]` | 把根 `CLAUDE.md`/`AGENTS.md`/客户端配置快照进 harness 仓 |
```

#### `harness/lib/common.sh`

- 上游 mtime：2026-12-04 08:52 ｜ 仓库侧独有 1 行 / 上游侧独有 31 行
- 摘要：保护文件。上游新增 metrics_record 全家族；同时把 canon_path 改成对 /x/ 跳过 cygpath，会破坏本地 Y 盘与 /y 路径收敛，本地实现必须保留

```diff
--- /d/workspace/user/android_bsp_harness/harness/lib/common.sh	2026-12-03 17:59:00.704116100 +0800
+++ /y/RK3562Android/features/.harness/lib/common.sh	2026-12-04 08:52:43.160604700 +0800
@@ -61,7 +61,9 @@
     *) p="$(norm_path "$PWD")/$p" ;;
   esac
   p="$(norm_path "$p")"
-  if command -v cygpath >/dev/null 2>&1; then
+  # Git Bash already gives us the stable /y/... form for drive paths. Avoid a
+  # costly cygpath round-trip through SMB when the path is already canonical.
+  if command -v cygpath >/dev/null 2>&1 && [[ ! "$p" =~ ^/[A-Za-z]/ ]]; then
     w="$(cygpath -w "$p" 2>/dev/null || true)"
     [[ -n "$w" ]] && p="$(norm_path "$w")"
   fi
@@ -363,6 +365,35 @@
   fi
 }
 
+# ---- 轻量度量（本地 TSV，不进上下文、不进 git） ----
+#
+# 事件表：epoch<TAB>iso<TAB>host<TAB>event<TAB>feature<TAB>result<TAB>pass<TAB>fail<TAB>skip<TAB>value<TAB>note
```

#### `harness/root-rules/CLAUDE.md`

- 上游 mtime：2026-12-04 09:43 ｜ 仓库侧独有 0 行 / 上游侧独有 7 行
- 摘要：新增 debugdoc 文档定位行、错误路径须查 index json 的段落，以及验收自动写 metrics 的说明

```diff
--- /d/workspace/user/android_bsp_harness/harness/root-rules/CLAUDE.md	2026-12-03 17:19:04.766140000 +0800
+++ /y/RK3562Android/features/.harness/root-rules/CLAUDE.md	2026-12-04 09:43:44.935192900 +0800
@@ -11,9 +11,15 @@
 | 叶子库、`projectPath`、健康与体量 | `cg-route --list`、`cg-assert`、`cg-bench`、`cg-audit` |
 | 跨会话接力 | `handoff` |
 | 设备、刷机、专项流程 | `.claude/skills/`、`features/.harness/docs/` |
+| debugdoc 文档定位 | `debugdoc/KB.md` 路由表 → `debugdoc/index/debugdoc-*.md`；全量清单 `index/_index.json`、`_idmap.json`（只 rg，禁整读） |
 
 主目标 RK3562 Android 13 AOSP。库清单禁止凭记忆维护。
 
+提示词含 `debugdoc` 且用户直接给出文档路径时，先核实该路径；路径不存在、内容不符或
+类别错位，**立即查 `debugdoc/index/_index.json` 总清单**（辅以 L1 分类索引和
+`docs/debug/resolved-ledger.tsv`）按主题/关键词命中正确文档，不得停在被给的错误路径
+上，也不得臆测其内容。命中后按 `KB.md` 的 R3–R6 披露与引用规则执行。
+
 ## 2. 双主机边界
 
 - 服务器：源码搜索、CodeGraph 建库/同步、编译、源码级调试。
@@ -87,6 +93,9 @@
 `features/<feature>/assertions.tsv`，不得代码预置。`RESULT PASS` 才算通过；
```

#### `harness/root-rules/claude-settings.json`

- 上游 mtime：2026-12-04 09:43 ｜ 仓库侧独有 0 行 / 上游侧独有 20 行
- 摘要：新增 PostToolUse 两组 hook：Bash 与 mcp__codegraph__ 前缀接入 harness-metrics-hook

```diff
--- /d/workspace/user/android_bsp_harness/harness/root-rules/claude-settings.json	2026-12-03 17:19:04.771944300 +0800
+++ /y/RK3562Android/features/.harness/root-rules/claude-settings.json	2026-12-04 09:43:44.939565700 +0800
@@ -18,6 +18,26 @@
           }
         ]
       }
+    ],
+    "PostToolUse": [
+      {
+        "matcher": "Bash",
+        "hooks": [
+          {
+            "type": "command",
+            "command": "bash \"$CLAUDE_PROJECT_DIR/features/.harness/bin/harness-metrics-hook\""
+          }
+        ]
+      },
+      {
+        "matcher": "mcp__codegraph__.*",
+        "hooks": [
```

#### `harness/templates/verify-feature.sh`

- 上游 mtime：2026-12-04 08:54 ｜ 仓库侧独有 5 行 / 上游侧独有 11 行
- 摘要：判定改为 verdict 变量化，收尾统一 metrics_record 与 RESULT 输出，退出码随 verdict

```diff
--- /d/workspace/user/android_bsp_harness/harness/templates/verify-feature.sh	2026-10-30 11:18:47.174164100 +0800
+++ /y/RK3562Android/features/.harness/templates/verify-feature.sh	2026-12-04 08:54:14.827217400 +0800
@@ -256,11 +256,17 @@
 
 echo "SUMMARY PASS=$pass FAIL=$fail SKIP=$skip"
 if (( fail > 0 )); then
-  echo "RESULT FAIL"; exit 1
-elif (( skip > 0 && allow_skip == 0 )); then
-  echo "RESULT INCOMPLETE"; exit 1
+  verdict=FAIL
 elif (( skip > 0 )); then
-  echo "RESULT INCOMPLETE"; exit 0
+  verdict=INCOMPLETE
 else
-  echo "RESULT PASS"; exit 0
+  verdict=PASS
 fi
+metrics_record verify "$FEATURE" "$verdict" "$pass" "$fail" "$skip" \
+  "demo=$demo log=${build_log:-none} metrics=${metrics_csv:-none}"
+echo "RESULT $verdict"
```

#### `harness/tests/smoke-harness.sh`

- 上游 mtime：2026-12-04 08:59 ｜ 仓库侧独有 2 行 / 上游侧独有 9 行
- 摘要：cg-route 用例前置 HARNESS_METRICS_DISABLE=1，避免冒烟污染真实指标

```diff
--- /d/workspace/user/android_bsp_harness/harness/tests/smoke-harness.sh	2026-12-03 16:38:10.110616200 +0800
+++ /y/RK3562Android/features/.harness/tests/smoke-harness.sh	2026-12-04 08:59:10.142708100 +0800
@@ -43,13 +43,13 @@
 
 # ---- 3. cg-route：注册路径命中，冷路径拒绝 ----
 first="${leaves[0]}"
-route_out="$(timeout 20 bash "$BIN/cg-route" "$first" 2>&1)"; route_rc=$?
+route_out="$(HARNESS_METRICS_DISABLE=1 timeout 20 bash "$BIN/cg-route" "$first" 2>&1)"; route_rc=$?
 if (( route_rc == 0 )) && printf '%s' "$route_out" | grep -q '^mcp_arg:.*projectPath='; then
   ok "cg-route 命中：$first"
 else
   bad "cg-route 未按预期命中：$first" "$(printf '%s' "$route_out" | head -3)"
 fi
-timeout 20 bash "$BIN/cg-route" "kernel-5.10/drivers/scsi" >/dev/null 2>&1
+HARNESS_METRICS_DISABLE=1 timeout 20 bash "$BIN/cg-route" "kernel-5.10/drivers/scsi" >/dev/null 2>&1
 (( $? == 1 )) && ok "cg-route 拒绝未登记冷路径" || bad "cg-route 未拒绝冷路径"
 
 # ---- 4. cg-assert fresh：单库状态可判定 ----
@@ -86,6 +86,14 @@
   bad "SMB 适配器回归失败" "$(printf '%s' "$adapter_out" | tail -5)"
```

### 2.2 有意分叉（8 项，本地比上游新，不得反向覆盖）

这 8 项是历次人工裁决保留的本地增强，重跑比对必然出现，不算待合并。

#### `harness/bin/kb-init`

- 上游 mtime：2026-11-14 17:12 ｜ 仓库侧独有 7 行 / 上游侧独有 0 行
- 摘要：本地多出解决台账 resolved-ledger.tsv 的初始化块，属 L-b 层，上游无此段

```diff
--- /d/workspace/user/android_bsp_harness/harness/bin/kb-init	2026-11-17 12:13:59.495359700 +0800
+++ /y/RK3562Android/features/.harness/bin/kb-init	2026-11-14 17:12:14.000000000 +0800
@@ -121,14 +121,6 @@
 EOF
 )"
 
-# ---- 解决台账（L-b 层：一行一问题，rg 快查；层级与闸门三问见 KB_PLAN 4.4）----
-# 表头行用真实 TAB 分隔（printf 生成，避免 heredoc 里 TAB 被编辑器改写成空格）。
-put "docs/debug/resolved-ledger.tsv" "$(cat <<'EOF'
-# 解决台账 resolved-ledger —— 一行一问题，rg 症状关键词快查；完整排查文档见同目录 *.md
-# 追加前先 rg 去重；落盘层级与闸门三问见 KB_PLAN.md 4.4；TAB 分隔 5 列。
-EOF
-)$(printf 'date\t症状/签名\t根因一句话\t修法\t关联(文件/文档)')"
-
 # ---- 内容仓目录 ----
 for d in "${DOCS_DIRS[@]}"; do
   put "docs/$d/README.md" "$(render "$KB_SRC/CATEGORY.md.template" "$d" "${PURPOSE[$d]}")"
```

#### `harness/kb/KB.md.template`

- 上游 mtime：2026-11-14 17:12 ｜ 仓库侧独有 2 行 / 上游侧独有 1 行
- 摘要：本地多出解决台账行与 R6 落盘闸门口径，上游 R6 只写按命名规范落盘

```diff
--- /d/workspace/user/android_bsp_harness/harness/kb/KB.md.template	2026-11-17 12:13:59.512290000 +0800
+++ /y/RK3562Android/features/.harness/kb/KB.md.template	2026-11-14 17:12:14.000000000 +0800
@@ -27,9 +27,6 @@
 | 官方 PDF 文档 | rkdocs | `index/rkdocs.md` |
 | 源码符号/调用链 | （走规则正文） | codegraph MCP，见树根规则正文 |
 
-- **解决台账**：`docs/debug/resolved-ledger.tsv`（一行一问题，TAB 分 5 列）。
-  查「某问题当年怎么修的」先 `rg` 台账再翻全文；追加前去重，层级与闸门见 `KB_PLAN.md` 4.4。
-
 ## 3. 披露协议（强制）
 - **R0** 只读本文件。
 - **R1** 任务→类别→只读命中类别 1–2 个 L1 索引（单文件 ≤5KB）。
@@ -37,8 +34,7 @@
 - **R3** 读候选文档头部摘要（L2）后，再决定读全文（L3）。
 - **R4** md 按节读；PDF 先转 md 落盘 `docs/rkdocs-md/` 再读；媒体证据按需单文件。
 - **R5** 单任务预算 ≤50K tokens（L0+L1 ≤3K，L2 ≤5K）；超限先出摘要再问。
-- **R6** 结论必须引用来源（相对路径 / [ID] / `RKDocs:<路径>`）；新结论按**落盘闸门**
-  （闸门三问，见 `KB_PLAN.md` 4.4）分级落盘：≥2 条写全文、1 条记台账、0 条只留 git + handoff。
+- **R6** 结论必须引用来源（相对路径 / [ID] / `RKDocs:<路径>`）；新结论落盘 `docs/` 对应类别。
 - **R7** 索引无条目即如实说明，禁止臆测文档内容。
```

#### `harness/kb/KB_PLAN.md.template`

- 上游 mtime：2026-11-14 17:12 ｜ 仓库侧独有 17 行 / 上游侧独有 0 行
- 摘要：本地多出 4.4 解决台账与落盘闸门整节，含闸门三问

```diff
--- /d/workspace/user/android_bsp_harness/harness/kb/KB_PLAN.md.template	2026-11-17 12:13:59.516825200 +0800
+++ /y/RK3562Android/features/.harness/kb/KB_PLAN.md.template	2026-11-14 17:12:14.000000000 +0800
@@ -133,32 +133,6 @@
 - 引用格式：`[D-0001]`、`[P-0001]`、`[S-0001]`、`RKDocs:<相对路径>`、`debugdoc/docs/debug/xxx.md`。
 - **结论必须带来源引用**；索引/摘要无此条目时明确说「索引无此条目」，禁止臆测文档内容。
 
-### 4.4 解决台账与落盘闸门（防止索引被淹没）
-
-**不是每个已解决的问题都要写成完整文档。** 全部自动落盘有三个代价：
-L1 索引超预算（单索引 ≤5KB）、低复发问题成为噪声、以及把没有四段证据的
-「已解决」写成看似权威的记录（违反诚实性铁律）。按三层分级：
-
-| 层级 | 载体 | 适用 |
-|---|---|---|
-| L-a 默认层 | git 提交信息 + `handoff` 接力卡 | 一次性、低复发问题（不进知识库） |
-| L-b 台账层 | `docs/debug/resolved-ledger.tsv`（一行一问题） | 根因或修法值得记，但不需要全文 |
-| L-c 文档层 | 完整排查文档（4.1 命名 + 4.2 头部） | 闸门三问命中 ≥2 条 |
-
-**闸门三问**（写 L-b / L-c 前逐条判断）：
-1. **根因非显而易见？** 隔着协议层 / 构建系统 / 时序，一眼看不出；
```

#### `docs/KNOWLEDGE-BASE.md`

- 上游 mtime：2026-12-03 16:39 ｜ 仓库侧独有 97 行 / 上游侧独有 22 行
- 摘要：本地 142 行规则架构设计，上游仅 32 行分工简介

```diff
--- /d/workspace/user/android_bsp_harness/docs/KNOWLEDGE-BASE.md	2026-11-17 12:13:59.484270300 +0800
+++ /y/RK3562Android/features/.harness/docs/KNOWLEDGE-BASE.md	2026-12-03 16:39:08.866399200 +0800
@@ -1,142 +1,32 @@
-# 调试知识库的规则架构设计
+# 知识库与 harness 的分工
 
-> 本文说明**为什么这么设计、以及它如何成为 harness 的一部分**。
-> 规则正文随骨架部署到 `<树>/debugdoc/KB_PLAN.md`；L0 常驻入口是 `<树>/debugdoc/KB.md`。
-> 框架仓库只保存**通用模板与协议**，不保存任何项目内部资料。
+两者都沉淀信息，但职责不同，不要混放。
 
-## 1. 要解决的问题
-
-BSP 调试会在源码树里沉淀大量异构材料：原理图 PDF、评估记录、方案评审、补丁、
-复现脚本、上机日志、trace、截图、录音。它们有三个特点：
-
-1. **总量远超上下文**：一次全量加载会瞬间打爆 token 预算；
-2. **无引用链**：结论散落在文档里，无法追溯到证据；
-3. **多工具不一致**：不同 AI 客户端各读各的，容易「凭印象」给出结论。
-
```

#### `harness/examples/codegraph-roots.rk3562.tsv`

- 上游 mtime：2026-12-03 15:04 ｜ 仓库侧独有 5 行 / 上游侧独有 3 行
- 摘要：本地 5 行表头写明生成物、最长前缀与 MCP 只暴露 explore，上游 3 行简表头

```diff
--- /d/workspace/user/android_bsp_harness/harness/examples/codegraph-roots.rk3562.tsv	2026-12-03 17:58:54.169425600 +0800
+++ /y/RK3562Android/features/.harness/codegraph-roots.tsv	2026-12-03 15:04:10.638862900 +0800
@@ -1,8 +1,6 @@
-# harness/examples/codegraph-roots.rk3562.tsv —— 由 cg-roots sync 生成的路由表样例
-# 事实源：features/harness.conf 的 ROOTS；修改配置后重跑 cg-roots sync，勿手改数据行。
-# 列：dir<TAB>tag<TAB>db_rel<TAB>langs<TAB>db_root；按最长前缀匹配，projectPath 取命中的叶子库根。
-# langs=unknown 时先跑 cg-assert langs <root> 实测。MCP 默认只暴露 codegraph_explore；
-# callers/impact/node/files/status 用 CLI，且 projectPath 必须恰好等于叶子库根。
+# 本文件由 cg-roots sync 生成，勿手改（改 features/harness.conf 后重新生成）
+# 列：dir<TAB>tag<TAB>db_rel<TAB>langs<TAB>db_root
+# langs 为 unknown 时跑 cg-assert langs <root> 实测；或 cg-roots sync --langs
 #dir	tag	db_rel	langs	db_root
 kernel-5.10/drivers/gpu	kernel-5.10	kernel-5.10/drivers/gpu/.codegraph	c,cpp	kernel-5.10/drivers/gpu
 kernel-5.10/drivers/net	kernel-5.10	kernel-5.10/drivers/net/.codegraph	c,cpp,objc	kernel-5.10/drivers/net
```

#### `harness/skills/debugdoc-kb/SKILL.md`

- 上游 mtime：2026-12-02 11:12 ｜ 仓库侧独有 18 行 / 上游侧独有 1 行
- 摘要：本地保留问题落盘闸门三问整节与 R6 闸门口径，上游改为按命名规范落盘

```diff
--- /d/workspace/user/android_bsp_harness/harness/skills/debugdoc-kb/SKILL.md	2026-12-03 17:58:54.158071000 +0800
+++ /y/RK3562Android/features/.harness/skills/debugdoc-kb/SKILL.md	2026-12-02 11:12:10.674123700 +0800
@@ -31,35 +31,13 @@
 | R3 | 先读候选文档 L2 头部摘要 | 不跳过摘要直接读全文 |
 | R4 | md 按节读；PDF 先转 md 再定向抽取 | 禁止 PDF 整本加载；单次 ≤5K tokens |
 | R5 | 单任务 ≤50K tokens（L0+L1 ≤3K，L2 ≤5K） | 超预算先出摘要再问 |
-| R6 | 结论引用来源；新结论按**落盘闸门**分级落盘（见下节） | 引用 = 相对路径 / `[D-xxxx]` / `RKDocs:<路径>` |
+| R6 | 结论引用来源；新结论按命名规范落盘 | 引用 = 相对路径 / `[D-xxxx]` / `RKDocs:<路径>` |
 | R7 | 索引无条目即如实说明 | 禁止臆测文档内容 |
 
 类别路由（L1 文件）：`schematics` / `manuals` / `eval` / `plan` / `debug` /
 `patch` / `scripts` / `evidence` / `raw` / `rkdocs`，对应
 `debugdoc/index/debugdoc-<类>.md`（官方 PDF 为 `index/rkdocs.md`）。
 
-## 问题落盘闸门（R6 落盘前的强制三问）
-
-**不是每个已解决的问题都要写成完整文档。** 全部自动落盘会淹没 L1 索引预算
-（单索引 ≤5KB），也会把没有证据支撑的「已解决」写成看似权威的记录。
-R6 落盘前先过**闸门三问**：
-
```

#### `harness/tests/test-harness.sh`

- 上游 mtime：2026-12-03 16:38 ｜ 仓库侧独有 1 行 / 上游侧独有 187 行
- 摘要：保护文件。本地为重写版；上游新增 legacy 布局缺 install.sh 时直接 RESULT INCOMPLETE 退出 3

```diff
--- /d/workspace/user/android_bsp_harness/harness/tests/test-harness.sh	2026-12-04 08:21:39.044516700 +0800
+++ /y/RK3562Android/features/.harness/tests/test-harness.sh	2026-12-03 16:38:16.245591200 +0800
@@ -26,6 +26,16 @@
   esac
 done
 
+# The current split harness lives under features/.harness. Older test fixtures
+# expect a flat features/install.sh layout; fail fast instead of cascading 100+ errors.
+if [[ ! -f "$REPO_DIR/install.sh" ]]; then
+  echo "RESULT INCOMPLETE: legacy harness fixture requires features/install.sh"
+  echo "This tree uses the split layout; run:"
+  echo "  bash features/.harness/tests/smoke-harness.sh"
+  echo "  bash features/.harness/tests/test-smb-adapter.sh"
+  exit 3
+fi
+
 PASS=0; FAIL=0; SKIP=0
 ok()   { PASS=$((PASS + 1)); printf 'PASS  %s\n' "$1"; }
 bad()  { FAIL=$((FAIL + 1)); printf 'FAIL  %s\n' "$1"; [[ -n "${2:-}" ]] && printf '      %s\n' "$2"; }
@@ -438,7 +448,221 @@
```

#### `harness/tests/test-smb-adapter.sh`

- 上游 mtime：2026-12-04 08:58 ｜ 仓库侧独有 15 行 / 上游侧独有 4 行
- 摘要：本地 Windows 兼容补丁：cygpath -m 生成原生路径并注入假 shim，上游无此段

```diff
--- /d/workspace/user/android_bsp_harness/harness/tests/test-smb-adapter.sh	2026-12-03 17:58:54.124915500 +0800
+++ /y/RK3562Android/features/.harness/tests/test-smb-adapter.sh	2026-12-04 08:58:39.190251800 +0800
@@ -29,12 +29,7 @@
 command -v node >/dev/null 2>&1 || { echo "SKIP: 本机无 node（无法测 adapter）"; exit 0; }
 
 T="$(mktemp -d "${TMPDIR:-/tmp}/smb-adapter.XXXXXX")" || exit 1
-# Git Bash 的 /tmp/... 在 JSON 参数里原样传给 Windows node，会被 path.resolve
-# 解释成 C:/tmp/... 而误判为树外路径。有 cygpath 时转成 Windows 原生盘符形式，
-# 同时保留 POSIX 形式供 PATH/rm 使用。
-T_UNIX="$T"
-command -v cygpath >/dev/null 2>&1 && T="$(cygpath -m "$T")"
-cleanup() { (( KEEP == 1 )) && echo "保留临时目录：$T" || rm -rf "$T_UNIX"; }
+cleanup() { (( KEEP == 1 )) && echo "保留临时目录：$T" || rm -rf "$T"; }
 trap cleanup EXIT
 
 PASS=0; FAIL=0
@@ -59,20 +54,14 @@
 exit 0
 EOF
 chmod +x "$T/fakebin/codegraph"
```


## 3. 未同步项与仓库独有

- **按规则不同步**：`.state/`、`.installed.tsv`、`.harness-version`、`.smb-tree`（SMB 标记）、`bin/__pycache__/`。
- **仓库独有（上游无对应文件，保留不删）**：`harness/bin/cg-build`、`harness/bin/cg-ensure`、`harness/bin/cg-exclude`、
  `harness/bin/cg-roots`、`harness/bootstrap.sh`、`harness/templates/feature-drift-ignore`、
  `harness/examples/codegraph-roots.rk3562.tsv`（本仓作为样例保留，上游同名文件为生成物）、
  `docs/CODEGRAPH.md`、`docs/DESIGN.md`、`docs/TROUBLESHOOTING.md`、`examples/rk3562/`、`install.sh`、`uninstall.sh`、
  `harness.conf.example`、`docs/UPSTREAM-SYNC.md`（本报告）。
- **映射例外（比对时勿按同名判断）**：`bootstrap.sh` 对 `harness/bootstrap.sh`、
  `codegraph-roots.tsv` 对 `harness/examples/codegraph-roots.rk3562.tsv`、
  `LEASE-PROTOCOL.md` 对 `harness/docs/LEASE-PROTOCOL.md`、`root-rules/` 对 `harness/root-rules/`、
  `systemd/` 对 `harness/systemd/`、`docs/*.md` 对仓库根 `docs/*.md`。

## 4. 验证

| 项 | 结果（合并后 17:2x 复测） |
|---|---|
| `bash harness/tests/test-harness.sh --no-index` | `SUMMARY PASS=80 FAIL=0 SKIP=14` —— **PASS** |
| `bash harness/tests/test-smb-adapter.sh` | `SUMMARY pass=12 fail=0` → **PASS**（`codegraph-smb-mcp` 改动后复测） |
| `bash harness/tests/test-metrics.sh` | `SUMMARY pass=9 fail=0`（1 项 SKIP）→ **PASS**（合并前为 1/9 红） |
| `bash -n` 改动脚本 | `common.sh`、`cg-route`、`harness-doctor`、`sync-root-rules`、`harness-metrics`、`verify-feature.sh`、`smoke-harness.sh` 全部通过 |
| `node --check` / `json` 解析 | `codegraph-smb-mcp` 通过；`claude-settings.json` 可解析 |

### 4.1 合并前缺口（已消除，仅留档）

首次同步只复制了 metrics 的可执行入口、未动受保护的 `lib/common.sh`，导致
`harness-metrics: metrics_record: command not found`、`test-metrics.sh` 为 `pass=1 fail=9`。
该缺口已在人工合并中修掉：`metrics_record()` 整段落入 `lib/common.sh`，`cg-route` 接入埋点，
`test-metrics.sh` 转绿。当时记录的原始判断与处置建议见下，作为决策留档：

`test-metrics.sh` 失败根因不是新文件本身，而是它与受保护文件解耦不开：

```
harness/bin/harness-metrics: line 202: metrics_record: command not found
…（203/208/212/216 行同）
FAIL  verify 分布 / INCOMPLETE 比例 / route 计数 / route 命中率 / ripgrep 占比 / cg-route 自记录
SUMMARY pass=1 fail=9 → RESULT FAIL
```

`metrics_record()` 由上游写进 `lib/common.sh`，而该文件属任务指定的**禁止覆盖**清单（本地 `canon_path()` 不可丢）。
因此本轮只复制了 metrics 的可执行入口，**函数实体仍缺**：

- `harness-metrics record-*` → 报 `metrics_record: command not found`；
- `harness-metrics report/status/prune`、`harness-metrics-hook` 本身可用（不依赖该函数）；
- `cg-route` 尚未接入 metrics（本地版本无 `metrics_record` 调用），故 `test-metrics.sh` 的「cg-route 自记录」必红。

**处置建议（需人工）**：人工合并 `lib/common.sh` 时，只需把上游 `metrics_record()` 整段追加到本地版本，
**不要动本地 `canon_path()`**（上游版本对 `/x/` 跳过 cygpath，会让 Y 盘与 `/y/` 路径分叉、路由失败）。
合并后同步接入 `bin/cg-route` 的 `metrics_record` 调用，`test-metrics.sh` 即可转绿。
在此之前该测试保持红色是**预期状态**，已在此登记，不作为回归门禁的一部分
（`test-harness.sh` 不包含 `test-metrics.sh`，故整体回归仍 `FAIL=0`）。

## 5. 知识内容闸门

- `docs/kb/` 本地镜像未被提交、未被删除、未被同步；由 `.gitignore` 覆盖（`git check-ignore` 实测命中）。
- `debugdoc/` 不在本仓库内，权威位置仍是 `Y:\RK3562Android\debugdoc`。
- 提交前暂存区与提交后 `ls-tree HEAD` 均以 `^docs/kb/|^debugdoc/|(^|/)KB(_PLAN)?\.md$` 校验，结果见下节。
- 未使用 `git clean -x`；无 `push -f`、无历史改写。

## 6. 人工合并明细（2026-12-04 17:20 执行）

### 6.1 合并方式与结果

判据：先看「仓库侧独有行」是不是**本地独有增强**。若独有行只是被替换掉的旧行，该文件就没有本地独有价值，
可直接取上游（无损）；只有确实带本地增强的才手工插。

| 相对路径 | 方式 | 结果 |
|---|---|---|
| `harness/bin/cg-route` | 手工加 `metrics_record` 埋点（4 个分支） | 与上游 **逐字节一致** |
| `harness/bin/codegraph-smb-mcp` | 取上游（新增 `metricsAppend` + `require("node:os")`） | 一致 |
| `harness/bin/harness-doctor` | 取上游（脚本清单补两个 metrics 脚本） | 一致 |
| `harness/bin/sync-root-rules` | 取上游（快照清单补 `.opencode/settings.json`） | 一致 |
| `docs/USAGE.md` | 取上游（命令索引 3 行） | 一致 |
| `harness/root-rules/CLAUDE.md` | 取上游（快照，机器生成物） | 一致 |
| `harness/root-rules/claude-settings.json` | 取上游（快照，新增 PostToolUse 两组 hook） | 一致 |
| `harness/templates/verify-feature.sh` | 取上游（`verdict` 变量化 + `metrics_record`） | 一致；已核对 `allow_skip` 语义等价：`INCOMPLETE` 且 `allow_skip==1` 才退 0 |
| `harness/tests/smoke-harness.sh` | 取上游（`cg-route` 用例前置 `HARNESS_METRICS_DISABLE=1`） | 一致 |
| `harness/lib/common.sh` | **手工只追加 `metrics_record()` 整段**，`canon_path()` 保留本地实现 | 仍与上游差 1 处（`canon_path` 的 cygpath 条件），**属预期** |

`common.sh` 的取舍理由已写进代码注释：上游改成「`/x/` 开头的盘符路径跳过 `cygpath`」是为省一次 SMB 往返，
但会让 `Y:/...` 与 `/y/...`、`C:/Users/.../Temp` 与 `/tmp` 重新分叉，路由前缀永不匹配——本地实现必须留。

顺带把 `harness/lib/common.sh` 的工作区换行从 CRLF 归一为 LF（HEAD blob 本就是 LF，归一后内容哈希不变；
`git status` 出现过的 `M` 只是 stat 缓存假阳性）。这样以后与上游 `cmp` 不再被整文件换行噪声污染。

### 6.2 新增第 9 项分叉：`harness/tests/test-metrics.sh`

上游用例直接跑 `cg-route device/rockchip` 并断言 `hit`。但 `cg-route` 的 `HARNESS_ROOT` 取 `bin/../../..`，
在**框架仓**里它指向仓库上一级、没有 `features/harness.conf`，`device/rockchip` 也不存在 → 必然 `miss`，用例假红。
本地加显式守卫：只有检测到真实树（`$TREE_ROOT/features/harness.conf` 与 `device/` 同时存在）才断言，
否则打印 `SKIP  cg-route 自记录（框架仓无源码树）`。装好的树里行为与上游完全一致，强度不降。
这与仓库既有做法一致（`smoke-harness.sh` 在框架仓也是 `INCOMPLETE` 而非假绿）。

### 6.3 合并后状态

| 项 | 结果 |
|---|---|
| 全量比对（99 个映射项） | 新增 **0** / 相同 **90** / 差 **9**（8 项刻意分叉 + `common.sh` 的 `canon_path`） |
| `test-harness.sh --no-index` | `PASS=80 FAIL=0 SKIP=14` |
| `test-smb-adapter.sh` | `pass=12 fail=0` |
| `test-metrics.sh` | `pass=9 fail=0`（1 SKIP） |

**遗留提醒**：`harness/root-rules/claude-settings.json` 与 `opencode-settings.json` 里的 hook 指向
`features/.harness/bin/harness-metrics-hook`，只有在**装好的树**（`features/.harness/` 布局）里才生效；
本框架仓不装 hook，拷到别的树使用前需先跑 `bootstrap.sh`。
