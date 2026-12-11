# 上游 harness 同步报告

- **生成时间**：2026-12-11 09:34 (+08:00)
- **上游源**：`Y:\RK3562Android\features\.harness`（只读）
- **目标**：本仓库 `main`，起点 HEAD `a97a9a0`
- **硬约束**：只收框架；`docs/kb/`、`debugdoc/`、KB 正文、评估报告、原理图/客户资料永不入索引
- **比对口径**：68 个映射项逐文件 `diff -q` → 新增 0 / 相同 61 / 内容不同 7。
- **状态**：上游自 2026-12-04 合并后无新增文件；7 项内容不同全部是历次人工裁决保留的**刻意分叉**，本轮未覆盖、仅登记。
- 差异片段为 `diff -u 上游 → 仓库` 前 20 行：`-` 为上游侧独有行，`+` 为仓库侧独有行。

## 1. 新增文件

无。逐项比对未发现「上游有、仓库无」的文件。

## 2. 内容不同（7 项，一律未覆盖）

### `harness/bin/kb-init`

- 上游 mtime：2026-11-14 17:12
- 上游侧独有 0 行 / 仓库侧独有 7 行
- 摘要：本地多出解决台账 docs/debug/resolved-ledger.tsv 的初始化块（L-b 层），上游无此段；本地新增，不回退。

```diff
--- /y/RK3562Android/features/.harness/bin/kb-init	2026-11-14 17:12:14.000000000 +0800
+++ /d/workspace/user/android_bsp_harness/harness/bin/kb-init	2026-12-11 09:31:27.418404800 +0800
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
   put "docs/$d/README.md" "$(render "$KB_SRC/CATEGORY.md.template" "$d" "${PURPOSE[$d]}")"
```

### `harness/lib/common.sh`

- 上游 mtime：2026-12-04 08:52
- 上游侧独有 3 行 / 仓库侧独有 5 行
- 摘要：**受保护**。上游把 canon_path() 改成对 /x/ 开头路径跳过 cygpath；本地保留无条件 cygpath 归一口径（否则 Y:/ 与 /y/、C:/.../Temp 与 /tmp 重新分叉，路由前缀永不匹配）。另本地多一段合并记录注释。

```diff
--- /y/RK3562Android/features/.harness/lib/common.sh	2026-12-04 08:52:43.160604700 +0800
+++ /d/workspace/user/android_bsp_harness/harness/lib/common.sh	2026-12-11 09:31:27.456233700 +0800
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

- 上游 mtime：2026-12-02 11:12
- 上游侧独有 1 行 / 仓库侧独有 19 行
- 摘要：本地保留「问题落盘闸门（三问）」整节与 R6 闸门口径；上游 R6 只写按命名规范落盘。

```diff
--- /y/RK3562Android/features/.harness/skills/debugdoc-kb/SKILL.md	2026-12-02 11:12:10.674123700 +0800
+++ /d/workspace/user/android_bsp_harness/harness/skills/debugdoc-kb/SKILL.md	2026-12-11 09:31:27.480456600 +0800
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
```

### `harness/tests/test-harness.sh`

- 上游 mtime：2026-12-03 16:38
- 上游侧独有 187 行 / 仓库侧独有 1 行
- 摘要：**受保护**。上游多 187 行：legacy 布局守卫 + 第 10–13 节用例（log-digest/build-digest、cg-slice、handoff、context-budget/agents-slim）。本地缺这四节，属**待人工合并的实质缺口**；本地独有的 --no-index 下 .codegraph 断言转 SKIP 的修复不能回退。

```diff
--- /y/RK3562Android/features/.harness/tests/test-harness.sh	2026-12-03 16:38:16.245591200 +0800
+++ /d/workspace/user/android_bsp_harness/harness/tests/test-harness.sh	2026-12-11 09:31:27.511128400 +0800
@@ -26,16 +26,6 @@
   esac
 done
 
-# The current split harness lives under features/.harness. Older test fixtures
-# expect a flat features/install.sh layout; fail fast instead of cascading 100+ errors.
-if [[ ! -f "$REPO_DIR/install.sh" ]]; then
-  echo "RESULT INCOMPLETE: legacy harness fixture requires features/install.sh"
-  echo "This tree uses the split layout; run:"
-  echo "  bash features/.harness/tests/smoke-harness.sh"
-  echo "  bash features/.harness/tests/test-smb-adapter.sh"
-  exit 3
-fi
-
 PASS=0; FAIL=0; SKIP=0
 ok()   { PASS=$((PASS + 1)); printf 'PASS  %s\n' "$1"; }
 bad()  { FAIL=$((FAIL + 1)); printf 'FAIL  %s\n' "$1"; [[ -n "${2:-}" ]] && printf '      %s\n' "$2"; }
@@ -448,221 +438,7 @@
```

### `harness/tests/test-metrics.sh`

- 上游 mtime：2026-12-04 08:58
- 上游侧独有 3 行 / 仓库侧独有 11 行
- 摘要：本地守卫：仅当存在真实源码树（features/harness.conf 与 device/ 同时存在）才断言 cg-route 自记录，否则 SKIP；上游写法在框架仓内必假红。

```diff
--- /y/RK3562Android/features/.harness/tests/test-metrics.sh	2026-12-04 08:58:39.238254100 +0800
+++ /d/workspace/user/android_bsp_harness/harness/tests/test-metrics.sh	2026-12-11 09:31:27.513638600 +0800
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

- 上游 mtime：2026-12-04 08:58
- 上游侧独有 4 行 / 仓库侧独有 15 行
- 摘要：本地 Windows 兼容补丁：cygpath -m 转原生路径并注入假 shim；上游无此段。

```diff
--- /y/RK3562Android/features/.harness/tests/test-smb-adapter.sh	2026-12-04 08:58:39.190251800 +0800
+++ /d/workspace/user/android_bsp_harness/harness/tests/test-smb-adapter.sh	2026-12-11 09:31:27.514145500 +0800
@@ -29,7 +29,12 @@
 command -v node >/dev/null 2>&1 || { echo "SKIP: 本机无 node（无法测 adapter）"; exit 0; }
 
 T="$(mktemp -d "${TMPDIR:-/tmp}/smb-adapter.XXXXXX")" || exit 1
-cleanup() { (( KEEP == 1 )) && echo "保留临时目录：$T" || rm -rf "$T"; }
+# Git Bash 的 /tmp/... 在 JSON 参数里原样传给 Windows node，会被 path.resolve
+# 解释成 C:/tmp/... 而误判为树外路径。有 cygpath 时转成 Windows 原生盘符形式，
+# 同时保留 POSIX 形式供 PATH/rm 使用。
+T_UNIX="$T"
+command -v cygpath >/dev/null 2>&1 && T="$(cygpath -m "$T")"
+cleanup() { (( KEEP == 1 )) && echo "保留临时目录：$T" || rm -rf "$T_UNIX"; }
 trap cleanup EXIT
 
 PASS=0; FAIL=0
@@ -54,14 +59,20 @@
 exit 0
 EOF
 chmod +x "$T/fakebin/codegraph"
```

### `harness/examples/codegraph-roots.rk3562.tsv`

- 上游 mtime：2026-12-03 15:04
- 上游侧独有 3 行 / 仓库侧独有 5 行
- 摘要：数据行完全一致，仅表头注释不同：本地 5 行写明生成物/最长前缀/MCP 只暴露 explore，上游 3 行简表头。

```diff
--- /y/RK3562Android/features/.harness/codegraph-roots.tsv	2026-12-03 15:04:10.638862900 +0800
+++ /d/workspace/user/android_bsp_harness/harness/examples/codegraph-roots.rk3562.tsv	2026-12-11 09:31:27.447693000 +0800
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

## 3. 未同步项与仓库独有

- **按规则不同步**：`.state/`、`.installed.tsv`、`.harness-version`、`.smb-tree`、任何 `.codegraph/`、`bin/__pycache__/`。
- **仓库有、上游无（保留不删）**：本报告、`harness/examples/codegraph-roots.example.tsv`，以及此前登记过的仓库独有脚本（`cg-build`、`cg-ensure`、`cg-exclude`、`cg-roots`、`bootstrap.sh`、`templates/feature-drift-ignore` 等）。
- **映射例外**：上游 `codegraph-roots.tsv` 对应仓库 `harness/examples/codegraph-roots.rk3562.tsv`（上游是生成物，仓库留样例）。

## 4. 验证

- `bash harness/tests/test-harness.sh --no-index`：见本次提交门禁结果（FAIL=0 才允许提交）。

## 5. 知识内容闸门

- `git add -A` 后暂存区与 `git ls-tree -r HEAD` 均以 `^docs/kb/|^debugdoc/|(^|/)KB(_PLAN)?\.md$` 校验，输出为空。
- 历史全量 `git log --all --name-only` 扫描：无 `docs/kb/`、`debugdoc/`、`KB.md`、`KB_PLAN.md` 命中。
- `docs/kb/` 未被删除、未被同步；未用 `git clean -x`；无 `push -f`、无历史改写。

## 6. 历史合并明细

2026-12-04 的人工裁决与逐文件合并明细（10 项吸收上游、8 项保留本地 + test-metrics 守卫）已随该次提交进入 git 历史；
本报告按定时任务口径只登记当次比对结果。旧版全文可用 `git show a97a9a0:docs/UPSTREAM-SYNC.md` 取回。
