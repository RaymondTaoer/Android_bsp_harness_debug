# 上游 harness 同步报告

- **生成时间**：2026-12-24 17:30 (+08:00)
- **上游源**：`Y:\RK3562Android\features\.harness`（只读，本次未写入任何文件）
- **目标**：本仓库 `main`，同步起点 HEAD `f1df0b0`（与 `origin/main` 同步）
- **硬约束**：只收框架；`docs/kb/`、`debugdoc/`、KB 正文、评估报告、原理图/客户资料永不入索引
- **本次动作**：逐文件比对 105 个映射项 → 新增 0 项；上游自 2026-12-18 13:53 起无任何文件改动（本轮为巡检，无上游新内容）；8 项内容不同保留本地版本（全部为已知本地分叉）；1 项上游知识类文件按硬约束继续未入库。
- **人工裁决（2026-12-22）**：逐项复核 8 项差异的上游侧与本地侧，确认上游侧均无本地缺失的修复或新增功能，8 项全部为本地增强/刻意分叉 → **裁决保留本地版本，无待合并项**（明细见第 2 节）。
- **比对结果**：与上游一致 96 / 内容不同 8（均已裁决保留本地） / 有意未入库 1（见第 1 节）。
- 差异片段为 `diff -u 上游 → 仓库`：`-` 为上游侧独有行，`+` 为仓库侧独有行（每项取前 20 行）。

## 1. 因知识内容硬约束未入库（1 项，需人工裁决）

### `skills/android-selinux/references/cases.md`（上游 10767 B / 128 行，mtime 2026-12-18 11:30，未变更）

- **未复制、未暂存、未提交**。内容为「Android SELinux 案例库（RK3562 CODESYS HMI / Android 13）」：按现象 → AVC → 根因 → 修复 → 落盘位置记录的实战调试案例，含具体项目/APK/固件路径与修复结论，属于项目内部调试知识/记录，按不变式 #1 不得进入 Git 索引。
- 该文件仍保留在上游源码树原位；`harness/skills/android-selinux/SKILL.md` 中仍引用 `references/cases.md`（仓库内该引用当前无对应文件）。
- **待人工决定**：① 若属通用技能资料，请人工裁去项目细节后另立框架文档再入库；② 若属项目调试记录，应归档到 `Y:\RK3562Android\debugdoc` 并从技能目录移除/改为指针。

## 2. 已人工裁决保留的本地差异（8 项，保留本地版本）

2026-12-22 人工逐项复核结论：以下 8 项上游侧均无本地缺失的修复或新增功能，全部为本地增强或刻意分叉，**裁决保留本地版本（不覆盖、不吸收）**。后续定时同步仍按差异登记，不再视为待合并项。

### `harness/bin/kb-init`

- 上游 mtime：2026-11-14 17:12（10580 B） / 仓库 11146 B
- 上游侧独有 0 行 / 仓库侧独有 7 行
- 摘要：已知刻意分叉：本地多出解决台账 `docs/debug/resolved-ledger.tsv` 初始化块（L-b 层，+7 行），上游无此段。保留本地版本。

```diff
--- Y:/RK3562Android/features/.harness/bin/kb-init
+++ harness/bin/kb-init
@@ -121,6 +121,14 @@
 EOF
 )"
 
+# ---- 解决台账（L-b 层：一行一问题，rg 快查；层级与闸门三问见 KB_PLAN 4.4）----
+# 表头行用真实 TAB 分隔（printf 生成，避免 heredoc 里 TAB 被编辑器改写成空格）。
+put "docs/debug/resolved-ledger.tsv" "$(cat <<'EOF'
+# 解决台账 resolved-ledger —— 一行一问题，rg 症状关键词快查；完整排查文档见同目录 *.md
+# 追加前先 rg 去重；落盘层级与闸门三问见 KB_PLAN.md 4.4；TAB 分隔 5 列。
+EOF
+)$(printf 'date\t症状/签名\t根因一句话\t修法\t关联(文件/文档)')"
+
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
```

### `docs/KNOWLEDGE-BASE.md`

- 上游 mtime：2026-12-03 16:39（1754 B） / 仓库 8757 B
- 上游侧独有 22 行 / 仓库侧独有 105 行
- 摘要：本地大幅扩充（8757 B vs 上游 1754 B），包含方法论与项目约定；上游为简版。保留本地版本。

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
- 上游侧独有 1 行 / 仓库侧独有 4 行
- 摘要：本地模板扩充（3542 B vs 上游 3209 B），多出解决台账入口与落盘闸门口径；保留本地版本。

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
- 上游侧独有 0 行 / 仓库侧独有 20 行
- 摘要：本地模板扩充（16075 B vs 上游 14432 B），含落盘分级等本地规划；保留本地版本。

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
+2. **平台级、会复发？** SELinux、PMS、预装、dts、RIL、boot 链路等；
+3. **git 查不到？** 知识是「为什么」，不是「改了什么」——git log 与
+   `handoff` 已覆盖后者，重复落盘是双重事实源。
+
```

### `harness/lib/common.sh`

- 上游 mtime：2026-12-04 08:52（14481 B） / 仓库 14617 B
- 上游侧独有 3 行 / 仓库侧独有 5 行
- 摘要：**受保护**：上游把 `canon_path()` 改为对 `/x/` 开头路径跳过 cygpath；本地保留无条件 cygpath 归一口径（否则 `Y:/` 与 `/y/`、`C:/.../Temp` 与 `/tmp` 分叉，路由失效），另多合并记录注释。保留本地版本。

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
+# C:/Users/.../Temp 与 /tmp 重新分叉，路由前缀永不匹配。canon_path() 保持本地实现。
```

### `harness/skills/debugdoc-kb/SKILL.md`

- 上游 mtime：2026-12-02 11:12（4776 B） / 仓库 6253 B
- 上游侧独有 1 行 / 仓库侧独有 19 行
- 摘要：已知刻意分叉：本地保留「问题落盘闸门（三问）」整节与 R6 口径；上游 R6 仅写按命名规范落盘。保留本地版本。

```diff
--- Y:/RK3562Android/features/.harness/skills/debugdoc-kb/SKILL.md
+++ harness/skills/debugdoc-kb/SKILL.md
@@ -31,13 +31,35 @@
 | R3 | 先读候选文档 L2 头部摘要 | 不跳过摘要直接读全文 |
 | R4 | md 按节读；PDF 先转 md 再定向抽取 | 禁止 PDF 整本加载；单次 ≤5K tokens |
 | R5 | 单任务 ≤50K tokens（L0+L1 ≤3K，L2 ≤5K） | 超预算先出摘要再问 |
-| R6 | 结论引用来源；新结论按命名规范落盘 | 引用 = 相对路径 / `[D-xxxx]` / `RKDocs:<路径>` |
+| R6 | 结论引用来源；新结论按**落盘闸门**分级落盘（见下节） | 引用 = 相对路径 / `[D-xxxx]` / `RKDocs:<路径>` |
 | R7 | 索引无条目即如实说明 | 禁止臆测文档内容 |
 
 类别路由（L1 文件）：`schematics` / `manuals` / `eval` / `plan` / `debug` /
 `patch` / `scripts` / `evidence` / `raw` / `rkdocs`，对应
 `debugdoc/index/debugdoc-<类>.md`（官方 PDF 为 `index/rkdocs.md`）。
 
+## 问题落盘闸门（R6 落盘前的强制三问）
+
+**不是每个已解决的问题都要写成完整文档。** 全部自动落盘会淹没 L1 索引预算
+（单索引 ≤5KB），也会把没有证据支撑的「已解决」写成看似权威的记录。
+R6 落盘前先过**闸门三问**：
+
+1. **根因非显而易见？** —— 隔着协议层 / 构建系统 / 时序，一眼看不出（如 ZIP2ZIP
+   剥 APK 签名、density 影响导航栏）。
+2. **平台级、会复发？** —— SELinux、PMS、预装、dts、RIL、boot 链路等下次还会遇到。
+3. **git 查不到？** —— 知识是「为什么」，不是「改了什么」；git 提交 + `handoff`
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
- **因硬约束不入库**：`skills/android-selinux/references/cases.md`（见第 1 节）。
- **仓库有、上游无（保留不删）**：本报告、`docs/DESIGN.md`、`docs/CODEGRAPH.md`、`docs/TROUBLESHOOTING.md`、
  `harness/examples/codegraph-roots.example.tsv`、`harness/skills/reserved/`，以及此前登记过的仓库独有脚本
  （`cg-build`、`cg-ensure`、`cg-exclude`、`cg-roots`、`bootstrap.sh`、`templates/feature-drift-ignore` 等）。
- **映射例外**：上游 `codegraph-roots.tsv` 对应仓库 `harness/examples/codegraph-roots.rk3562.tsv`；上游根 `LEASE-PROTOCOL.md` 对应仓库 `harness/docs/LEASE-PROTOCOL.md`（一致）；上游 `docs/*` 对应仓库根 `docs/*`。
- **受保护清单**：`harness/lib/common.sh` 仍为本地版本（未覆盖）；`harness/tests/test-harness.sh`、`harness/bin/check-drift`、`harness/bin/cg-ensure` 与上游逐字节一致。

## 4. 验证

| 命令 | 结果 |
|---|---|
| `git status --porcelain`（起点） | 空（干净） |
| 回归 `bash harness/tests/test-harness.sh --no-index` | `SUMMARY PASS=118 FAIL=0 SKIP=14` —— **PASS**（约 9 分 31 秒） |
| `git ls-tree -r --name-only HEAD` 闸门复验 | 空 |

## 5. 知识内容闸门

- 提交前：`git add -A` 后以 `^docs/kb/|^debugdoc/|(^|/)KB(_PLAN)?\.md$` 校验暂存区，输出为空。
- 提交后：`git ls-tree -r --name-only HEAD` 同口径复验，输出为空。
- 未删除 `docs/kb/`，未使用 `git clean -x`，未改写历史；`skills/android-selinux/references/cases.md` 按硬约束未入库。

## 6. 历史

- 2026-12-04：人工裁决 18 项差异，10 项吸收上游、8 项保留本地（明细见 `git show a97a9a0:docs/UPSTREAM-SYNC.md`）。
- 2026-12-11：定时同步，0 新增、7 项差异登记（提交 `b9e475b`）。
- 2026-12-12：吸收 `test-harness.sh` 上游用例（第 10–14 节 + legacy 守卫），差异收敛到 6 项（提交 `72ff496`）。
- 2026-12-14：定时巡检，上游自 12-04 起无改动，0 新增、差异维持 6 项，仅刷新本报告（提交 `4d3d78e`）。
- 2026-12-16：定时同步，新增 2 个 `harness-session*`，23 项差异登记待合并（提交 `c63cc71`）。
- 2026-12-16（晚）：人工执行合并，吸收上游 15 项，保留 8 项本地分叉，回归通过后提交（`d9d0e54`）。
- 2026-12-18：定时同步，上游新技能 `android-selinux` 与 `codegraph-prompt-hook` 等 4 个新文件；入库 3 项，`references/cases.md` 按知识硬约束未入库；8 项本地差异维持不变（提交 `a5fe0d7`）。
- 2026-12-22：定时巡检，上游自 12-18 13:53 起无改动；0 新增、8 项已知本地差异维持不变，仅刷新本报告（提交 `cab7185`）。
- 2026-12-22（晚）：人工裁决本轮 8 项差异，逐项复核确认均为本地增强/刻意分叉（上游侧无缺失功能），全部保留本地版本，待合并项清零；无 harness 代码改动，仅更新本报告。
- 2026-12-24：定时巡检，上游自 12-18 13:53 起无改动（8 项差异大小/行数/mtime 与上轮逐一相符）；0 新增、8 项已知本地差异维持不变，仅刷新本报告（提交见 `git log`）。
