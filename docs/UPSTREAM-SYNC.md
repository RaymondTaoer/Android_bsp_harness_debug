# 上游 harness 同步报告

- **生成时间**：2026-12-16 17:22 (+08:00)
- **上游源**：`Y:\RK3562Android\features\.harness`（只读，本次未写入任何文件）
- **目标**：本仓库 `main`，合并起点 HEAD `c63cc71`（与 `origin/main` 同步）
- **硬约束**：只收框架；`docs/kb/`、`debugdoc/`、KB 正文、评估报告、原理图/客户资料永不入索引
- **本次动作**：人工裁决合并上一轮登记的 23 项差异——**吸收上游 15 项**，**保留本地分叉 8 项**。
- **合并后比对**：100 个映射项逐文件 `diff -q` → 与上游一致 92 / 内容不同 8（即下列保留项）。
- 差异片段为 `diff -u 上游 → 仓库` 前 20 行：`-` 为上游侧独有行，`+` 为仓库侧独有行。

## 1. 本次吸收的上游更新（15 项，已覆盖为上游版本）

- `harness/bin/adb-device-guard` —— 上游扩充 Bash 命令解析与变量形式识别（SELFTEST 45/45）
- `harness/bin/cg-audit` —— 新增 `--fast`（跳过逐库树扫描）与 `--fast`/`--deep` 互斥校验
- `harness/bin/cg-route` —— 新增 `COLD_PREFIXES` 冷区识别与提示，未登记冷区不算故障
- `harness/bin/handoff` —— `handoff init` 在 `features/<name>` 不存在时自动创建最小目录
- `harness/bin/harness-doctor` —— 新增 `--full`、SMB 树默认降级 `--quick`、`harness-session` 体检项
- `harness/tests/smoke-harness.sh` —— metrics 回归 timeout 60→180，`cg-audit` 调用加 `--fast`
- `harness/tests/test-smb-adapter.sh` —— 统一 Windows 路径传参（`cygpath -u`/`-m`）与 npm shim 注入
- `docs/METRICS.md` —— 补充 `route hit%` 冷区说明与 `harness-session` 启动方式
- `docs/USAGE.md` —— 新增「会话启动（避免丢 hooks / skills）」章节与 `--fast`/`--full` 说明
- `docs/device-guard-hook.md` —— 补充 adb 变量形式说明、`--isolate`、SELFTEST 45/45 期望
- `harness/root-rules/AGENTS.md` —— 新增 `harness-session` 启动要求、冷区说明、代码注释规则
- `harness/root-rules/CLAUDE.md` —— 新增 `harness-session` 启动说明、规则 10 冷区、第 9 节「代码注释」
- `harness/skills/adb-device-debug/SKILL.md` —— 更新红线 #3 正确写法与 `harness-session` 接入说明
- `harness/skills/codegraph-nav/SKILL.md` —— 新增冷区（`COLD_PREFIXES`）直接用 ripgrep 的说明
- `harness/skills/handoff/SKILL.md` —— 新增 `handoff init` 自动建目录说明与管道吞退出码提醒

此前一轮新增并已随提交 `c63cc71` 入库：`harness/bin/harness-session`、`harness/bin/harness-session.cmd`。

## 2. 保留的本地差异（8 项，未采用上游）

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
- 摘要：受保护：上游把 `canon_path()` 改为对 `/x/` 开头路径跳过 cygpath；本地保留无条件 cygpath 归一口径（否则 `Y:/` 与 `/y/`、`C:/.../Temp` 与 `/tmp` 分叉），另多合并记录注释。保留本地版本。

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

## 3. 未同步项与仓库独有

- **按规则不同步**：`.state/`、`.installed.tsv`、`.harness-version`、`.smb-tree`、任何 `.codegraph/`、`bin/__pycache__/`。
- **仓库有、上游无（保留不删）**：本报告、`docs/DESIGN.md`、`docs/CODEGRAPH.md`、`docs/TROUBLESHOOTING.md`、
  `harness/examples/codegraph-roots.example.tsv`、`harness/skills/reserved/`，以及此前登记过的仓库独有脚本
  （`cg-build`、`cg-ensure`、`cg-exclude`、`cg-roots`、`bootstrap.sh`、`templates/feature-drift-ignore` 等）。
- **映射例外**：上游 `codegraph-roots.tsv` 对应仓库 `harness/examples/codegraph-roots.rk3562.tsv`（上游是生成物，仓库留样例）。
- **受保护清单**：`harness/lib/common.sh` 仍为本地版本（未覆盖）；`harness/tests/test-harness.sh`、
  `harness/bin/check-drift`、`harness/bin/cg-ensure` 与上游逐字节一致。

## 4. 验证（2026-12-16 合并后）

| 命令 | 结果 |
|---|---|
| `bash harness/tests/test-harness.sh --no-index` | `SUMMARY PASS=118 FAIL=0 SKIP=14` —— **PASS**（约 10 分 24 秒） |
| `bash harness/tests/test-smb-adapter.sh` | `SUMMARY pass=12 fail=0` / `RESULT PASS` |
| `bash harness/bin/py-run harness/bin/adb-device-guard --selftest` | `SELFTEST 45/45 passed` |
| `bash -n`（全部改动脚本） | 全部通过 |

## 5. 知识内容闸门

- 提交前：`git add -A` 后以 `^docs/kb/|^debugdoc/|(^|/)KB(_PLAN)?\.md$` 校验暂存区，输出必须为空。
- 提交后：`git ls-tree -r --name-only HEAD` 同口径复验，输出必须为空。
- 未删除 `docs/kb/`，未使用 `git clean -x`，未改写历史。

## 6. 历史

- 2026-12-04：人工裁决 18 项差异，10 项吸收上游、8 项保留本地（明细见 `git show a97a9a0:docs/UPSTREAM-SYNC.md`）。
- 2026-12-11：定时同步，0 新增、7 项差异登记（提交 `b9e475b`）。
- 2026-12-12：吸收 `test-harness.sh` 上游用例（第 10–14 节 + legacy 守卫），差异收敛到 6 项（提交 `72ff496`）。
- 2026-12-14：定时巡检，上游自 12-04 起无改动，0 新增、差异维持 6 项，仅刷新本报告（提交 `4d3d78e`）。
- 2026-12-16：定时同步，新增 2 个 `harness-session*`，23 项差异登记待合并（提交 `c63cc71`）。
- 2026-12-16（晚）：人工执行合并，吸收上游 15 项，保留 8 项本地分叉，回归通过后提交。

