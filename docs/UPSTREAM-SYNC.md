# 上游 harness 同步报告

- **生成时间**：2026-12-02 14:25 (+08:00)
- **上游源**：`Y:\RK3562Android\features\.harness`（只读，项目实际运行中的框架）
- **目标仓库**：`D:\workspace\user\android_bsp_harness`，分支 `main`
- **当前状态**：**待人工合并 0 项**；剩余差异 7 项 = 有意分叉 6 + 保护文件 1
- **比对口径**：61 个映射项逐文件 `diff -q` → **NEW=0 / SAME=56 / DIFF=7**

> 硬性不变式：仓库只装框架，不装知识内容。`docs/kb/`、`debugdoc/`、`KB.md` / `KB_PLAN.md` 等
> 内部资产永不进入 Git 索引。本报告只记录框架文件差异，不含任何项目知识内容。

## 1. 2026-12-02 本轮动作

### 1.1 新增并已提交（2 项，commit `08a3198`）

| 相对路径 | 上游 mtime | 说明 |
|---|---|---|
| `harness/bin/pre-build-check` | 2026-12-02 10:44 | 全量编译前闸门（pre-build battery） |
| `harness/bin/publish-scrub` | 2026-12-02 11:22 | 出门脱敏扫描（发布前敏感内容候选扫描） |

### 1.2 已完成合并（7 项，以 RK3562 实际内容为准）

按「参考 RK3562 实际 harness 布局」完成合并：仓库这 7 个文件此前均停留在上游旧快照
（10-28 / 11-14 / 11-23），无本地独有内容，故直接以 RK3562 现行版本对齐；
`features/.harness/...` 路径约定两侧一致，`HARNESS_ROOT` 由脚本位置推导，无需改写路径。

| 相对路径 | 上游 mtime | 合并内容 |
|---|---|---|
| `harness/bin/flash-verify` | 2026-12-02 11:13 | 新增 `--self-check` 验证器自检；FAIL≠SKIP 契约；自检前置于设备/产物检查 |
| `harness/bin/handoff` | 2026-12-02 11:20 | 新增第 6 段「实验设计」（假设/变量/证伪/反驳计数/预算/换层状态）；`check --require-experiment` |
| `harness/bin/sync-skills` | 2026-12-02 11:26 | 修 Git Bash 下 `find\|xargs` exec 溢出导致空哈希、进而假 skip 的缺陷 |
| `harness/bin/verify-build` | 2026-12-02 11:09 | 补 FAIL≠SKIP 契约；有 SKIP 项时总结果压成 INCOMPLETE(3) |
| `harness/skills/deploy-and-accept/SKILL.md` | 2026-12-02 11:10 | 补 FAIL≠SKIP 强制条款（查询失败 ≠ 不存在） |
| `harness/skills/flash-verify/SKILL.md` | 2026-12-02 11:10 | 补 `--self-check` 用法与「自检失败则判定作废」 |
| `harness/skills/handoff/SKILL.md` | 2026-12-02 11:12 | 补实验设计字段、示例与「五段 + 实验设计」形状 |

合并后逐项复核：7 个文件与 RK3562 **完全一致**（`diff -q` 无输出）；4 个 bash 脚本 `bash -n` 通过。

**冒烟验证**（临时树 `/tmp/hs`，未污染仓库）：

- `handoff init/new` 正确写入第 6 段；`--refute-n 3` 触发强制换层提示；
  `check --require-experiment` 未填实验设计 → `RESULT INCOMPLETE`；默认只 `WARN` 且 `RESULT PASS`
- `flash-verify --self-check` → `PASS 自检通过：extract_stamp + 缓存往返一致`，无设备时按约 `INCOMPLETE`
- `sync-skills --dry-run` → `wrote=20 skipped=0 failed=0`，不再出现由空哈希引起的假 skip

### 1.3 合并后比对

`NEW=0 / SAME=56 / DIFF=7`。DIFF 全部为既有裁决结果，无新增待合并项。

## 2. 剩余差异明细（7 项，均不覆盖）

### 2.1 有意分叉（6 项）


#### `kb/KB.md.template`

- 上游 mtime：2026-11-14 17:12
- 差异规模（仓库→上游）：-2 / +1 行
- 判定：有意分叉：仓库多出「解决台账」指引与 R6 落盘闸门表述

```diff
--- harness/kb/KB.md.template	2026-11-17 12:13:59.512290000 +0800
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

#### `kb/KB_PLAN.md.template`

- 上游 mtime：2026-11-14 17:12
- 差异规模（仓库→上游）：-17 / +0 行
- 判定：有意分叉：仓库多出 4.4 节「解决台账与落盘闸门」（三层分级 + 闸门三问）

```diff
--- harness/kb/KB_PLAN.md.template	2026-11-17 12:13:59.516825200 +0800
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

#### `bin/kb-init`

- 上游 mtime：2026-11-14 17:12
- 差异规模（仓库→上游）：-7 / +0 行
- 判定：有意分叉：仓库多出 `resolved-ledger.tsv` 台账文件生成段

```diff
--- harness/bin/kb-init	2026-11-17 12:13:59.495359700 +0800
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

#### `skills/debugdoc-kb/SKILL.md`

- 上游 mtime：2026-12-02 11:12
- 差异规模（仓库→上游）：-19 / +11 行
- 判定：有意分叉：仓库保留「问题落盘闸门三问」整节

```diff
--- harness/skills/debugdoc-kb/SKILL.md	2026-11-17 12:13:59.534247800 +0800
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

#### `skills/codegraph-nav/SKILL.md`

- 上游 mtime：2026-11-14 17:12
- 差异规模（仓库→上游）：-21 / +78 行
- 判定：有意分叉：仓库改为分层建库口径（L2/L3 叶子库 + `cg-route` 最长前缀路由）

```diff
--- harness/skills/codegraph-nav/SKILL.md	2026-11-27 08:57:40.906485700 +0800
+++ /y/RK3562Android/features/.harness/skills/codegraph-nav/SKILL.md	2026-11-14 17:12:14.000000000 +0800
@@ -1,6 +1,6 @@
 ---
 name: codegraph-nav
-description: 在一棵树被切成多个隔离 codegraph 库的 BSP/Android 源码里定位与检索代码。用于"这个符号在哪、谁调用它、改动影响面多大"这类结构性问题，以及需要判断该用哪个一级根、该不该回退 ripgrep 的场景。
+description: 在一棵树被切成多个隔离 codegraph 库的 BSP/Android 源码里定位与检索代码。用于"这个符号在哪、谁调用它、改动影响面多大"这类结构性问题，以及需要判断该用哪个子库、该不该回退 ripgrep 的场景。
 ---
 
 # codegraph 检索与路由
@@ -8,34 +8,44 @@
 ## 适用范围
 
 - 目标文件位于**已安装 harness 的源码树**之下的**代码检索、调用链、引用、影响面**分析；
-- 树的根清单不写死，**永远以路由表为准**：
+- 树的库清单不写死，**永远以路由表为准**：
 
   ```bash
-  bash features/.harness/bin/cg-route --list    # 已登记的根 + 库路径
+  bash features/.harness/bin/cg-route --list    # 已登记的库 + 库路径
```

#### `examples/codegraph-roots.rk3562.tsv`

- 上游 mtime：2026-11-17 12:03
- 差异规模（仓库→上游）：-40 / +39 行
- 判定：有意分叉：仓库为手写 41 行 RK3562 实例，上游为 40 行自动生成样例

```diff
--- harness/examples/codegraph-roots.rk3562.tsv	2026-11-27 08:50:36.078831000 +0800
+++ /y/RK3562Android/features/.harness/codegraph-roots.tsv	2026-11-17 12:03:29.729498300 +0800
@@ -1,41 +1,40 @@
-# features/.harness/codegraph-roots.tsv —— 唯一路由事实源
+# 本文件由 cg-roots sync 生成，勿手改（改 features/harness.conf 后重新生成）
 # 列：dir<TAB>tag<TAB>db_rel<TAB>langs<TAB>db_root
-#   dir      一级目录（相对树根），按最长前缀匹配
-#   tag      逻辑根标签（用于人读声明）
-#   db_rel   .codegraph 相对路径
-#   langs    该根**实测已索引**的源码语言（`codegraph files -p <root>` 统计所得）
-#   db_root  真正承载该库的根（别名行用；正常行与 dir 相同）
-#
-# 【已核实】客户端实际只注册了一个 MCP server：
-#   Claude Code : mcpServers.codegraph = ["codegraph","serve","--mcp"]   (~/.claude.json)
-#   OpenCode    : mcp.codegraph        = ["codegraph","serve","--mcp"]   (opencode.jsonc)
-# 真实工具名（tools.js 中的注册名，仅此 8 个）：
-#   codegraph_explore  codegraph_search  codegraph_node   codegraph_callers
-#   codegraph_callees  codegraph_impact  codegraph_files  codegraph_status
-# 选根参数（tools.js 的 zod schema）：projectPath（绝对路径）
-#
```


### 2.2 保护文件（1 项）

#### `tests/test-harness.sh`

- 上游 mtime：2026-11-14 17:12
- 差异规模（仓库→上游）：-1 / +178 行
- 判定：保护文件：仓库为本地重写（475 行 vs 上游 689 行），含 `--no-index` 下 `.codegraph` 断言改 SKIP

```diff
--- harness/tests/test-harness.sh	2026-11-27 08:57:40.921971900 +0800
+++ /y/RK3562Android/features/.harness/tests/test-harness.sh	2026-11-14 17:12:14.000000000 +0800
@@ -438,7 +438,221 @@
 # =============================================================================
 echo
 echo "=============================================================="
-echo " 10. sync-skills / bootstrap --help / uninstall"
+echo " 10. log-digest / build-digest（日志摄入压缩）"
+echo "=============================================================="
+
+LOGD="$WORK/logs"; mkdir -p "$LOGD"
+{
+  for i in 1 2 3; do
+    printf '11-14 10:00:0%s.000  1001  1001 E AndroidRuntime: FATAL EXCEPTION: main\n' "$i"
+    printf '11-14 10:00:0%s.001  1001  1001 E AndroidRuntime: \tat com.dl.car.MainActivity.onCreate(MainActivity.java:12%s)\n' "$i" "$i"
+  done
+  for i in 1 2; do
+    printf "11-14 10:00:1%s.000  2002  2002 E lowmemorykiller: Kill 'com.x' (1), uid 1000, oom_score_adj 900 to free 8192kB\n" "$i"
+  done
+  printf '[   12.000000] Unable to handle kernel NULL pointer dereference at virtual address 0000000000000018\n'
```


## 3. 未同步项与仓库独有

按规则排除、**不属于差异**：

- `.state/`、`.installed.tsv`、`.harness-version`、`bin/__pycache__/`、任何 `.codegraph/`
- 上游 `docs/device-guard-hook.md`、`docs/token-reduction-strategy.md`：不在仓库白名单内，历次均未同步

仓库独有（上游无对应文件，保留）：`docs/DESIGN.md`、`docs/CODEGRAPH.md`、
`docs/TROUBLESHOOTING.md`、`docs/KNOWLEDGE-BASE.md`、`harness/bootstrap.sh` 的部署形态、
`harness.conf.example`、`install.sh`、`uninstall.sh`。

## 4. 知识内容闸门

- 暂存区：`git diff --cached --name-only | grep -E '^docs/kb/|^debugdoc/|(^|/)KB(_PLAN)?\.md$'` → 空
- 推送前已提交树：`git ls-tree -r --name-only HEAD | grep -E '^docs/kb/|^debugdoc/'` → 空
- `docs/kb/` 本地镜像保留在工作区，由 `.gitignore` 覆盖，未提交、未删除、未同步
