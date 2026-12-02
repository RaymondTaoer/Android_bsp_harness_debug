# 上游 harness 同步报告

- **生成时间**：2026-12-02 12:20 (+08:00)
- **上游源**：`Y:\RK3562Android\features\.harness`（只读）
- **目标仓库**：`D:\workspace\user\android_bsp_harness`，分支 `main`，同步前 HEAD `bddd784`
- **比对口径**：61 个映射项逐文件 `diff -q`
- **本次结果**：**新增 2** / 相同 47 / 内容不同 **14**
  （内容不同 = 待人工合并 7 + 有意分叉 6 + 保护文件 1）

> 硬性不变式：仓库只装框架，不装知识内容。`docs/kb/`、`debugdoc/`、`KB.md` / `KB_PLAN.md` 等
> 内部资产永不进入 Git 索引。本报告只记录框架文件的差异，不含任何项目知识内容。

## 1. 本次新增并已复制（2 项）

| 相对路径 | 上游 mtime | 大小 | 说明 |
|---|---|---|---|
| `harness/bin/pre-build-check` | 2026-12-02 10:44 | 13.5 KB | 全量编译前闸门（pre-build battery），判定「值不值得花这一次全量」 |
| `harness/bin/publish-scrub` | 2026-12-02 11:22 | 6.3 KB | 出门脱敏扫描，对将要发出的文件字节做敏感内容候选扫描 |

两个脚本 shebang 均为 `#!/usr/bin/env bash`，已通过 `bash -n` 语法检查，权限 `755`。
`install.sh` 用 `chmod +x "$DST"/bin/*` 通配，无需登记脚本清单。

## 2. 内容不同（14 项，均不覆盖）

### 2.1 上游新增能力，待人工合并（7 项）

### `bin/flash-verify`

- 上游 mtime：2026-12-02 11:13
- 差异规模（仓库→上游）：-17 / +52 行
- 判定：上游新增 `--self-check`（合成 banner 往返自检）与 FAIL≠SKIP 契约

```diff
--- /d/workspace/user/android_bsp_harness/harness/bin/flash-verify	2026-11-14 17:12:14.000000000 +0800
+++ /y/RK3562Android/features/.harness/bin/flash-verify	2026-12-02 11:13:07.004577100 +0800
@@ -17,12 +17,21 @@
 #
 # 用法：
 #   flash-verify --serial <S> [--kernel-image <path>] [--boot-img <path>]
-#                [--expect '<node>:<prop>=<value>']...
+#                [--expect '<node>:<prop>=<value>']... [--self-check]
 #
 #   <node> 为设备树节点路径（可空或 "/" 表示根节点），<prop> 为属性名：
 #     --expect '/soc/ethernet@ffa80000:status=okay'
 #     --expect ':compatible=<vendor>,<board> <vendor>,<soc>'
 #
+# FAIL≠SKIP 契约（消费方必须遵守）：
+#   空输出 / 超时 / 传输失败 / 回读为空 → 一律 FAIL 或 INCOMPLETE，禁止当 PASS。
+#   RESULT INCOMPLETE ≠ 失败，但也**绝不是成功**——消费方不得据此声称补丁有效或无效。
+#   验证器本身可能坏（实测：某宿主 iflag=direct 稳定读错缓冲）；对结论有疑义时先
+#   --self-check 验证「验证方法本身」，自检失败则本轮所有判定作废。
+#
+# --self-check：在正式判定前先验证抽取/缓存逻辑本身（合成 banner 往返比对），
```

### `bin/handoff`

- 上游 mtime：2026-12-02 11:20
- 差异规模（仓库→上游）：-7 / +125 行
- 判定：上游新增实验设计参数（--hypothesis/--variable/--falsifier/--refute-n/--budget）

```diff
--- /d/workspace/user/android_bsp_harness/harness/bin/handoff	2026-11-14 17:12:14.000000000 +0800
+++ /y/RK3562Android/features/.harness/bin/handoff	2026-12-02 11:20:52.988273300 +0800
@@ -18,9 +18,10 @@
 # 用法：
 #   handoff init <feature>
 #   handoff new <feature> --note "..." --blocker "..." --next "..."
+#     可选实验设计：--hypothesis "..." --variable "..." --falsifier "..." --refute-n N --budget N
 #   handoff capture <feature>          只刷新 AUTO 段，不动 HUMAN 段
 #   handoff show <feature> [--all]      新会话第一件事
-#   handoff check <feature>
+#   handoff check <feature> [--require-experiment]
 #   handoff list
 #
 # 位置：默认 features/<feature>/handoff/。
@@ -41,19 +42,27 @@
   cat <<'EOF'
 usage: handoff <init|new|capture|show|check|list> [feature] [options]
 
-  init     建第一份 current.md（五段骨架，HUMAN 段留 TODO）
+  init     建第一份 current.md（五段+实验设计骨架，HUMAN 段留 TODO）
```

### `bin/sync-skills`

- 上游 mtime：2026-12-02 11:26
- 差异规模（仓库→上游）：-1 / +16 行
- 判定：上游修复 Git Bash 下 `find|xargs` exec 溢出导致的空哈希假 skip

```diff
--- /d/workspace/user/android_bsp_harness/harness/bin/sync-skills	2026-10-28 16:39:44.620050600 +0800
+++ /y/RK3562Android/features/.harness/bin/sync-skills	2026-12-02 11:26:26.979954500 +0800
@@ -34,8 +34,18 @@
   *) echo "error: --client 只支持 claude|opencode|all" >&2; exit 2 ;;
 esac
 
+# 目录内容哈希。注意：Git Bash 上 `xargs -0 sha256sum` / `find -exec` 都会报
+# "environment is too large for exec()" 并输出空流，sha256(空)=e3b0…
+# 导致两侧哈希一致的**假 skip**（实测 2026-12-02）——故用 bash 循环逐文件哈希
+# （shell 直接 spawn 正常，只有 find/xargs 的 exec 会炸），并把空哈希当失败显式报错。
+EMPTY_HASH='e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855'
 dir_hash() {
-  ( cd "$1" && find . -type f -print0 | sort -z | xargs -0 sha256sum 2>/dev/null | sha256sum | cut -d' ' -f1 )
+  (
+    cd "$1" 2>/dev/null || exit 1
+    while IFS= read -r f; do
+      [[ -n "$f" ]] && sha256sum "$f" 2>/dev/null
+    done < <(find . -type f 2>/dev/null)
+  ) | sort | sha256sum | cut -d' ' -f1
 }
```

### `bin/verify-build`

- 上游 mtime：2026-12-02 11:09
- 差异规模（仓库→上游）：-1 / +7 行
- 判定：上游补 FAIL≠SKIP 契约注释，SKIP 压成 INCOMPLETE(3)

```diff
--- /d/workspace/user/android_bsp_harness/harness/bin/verify-build	2026-10-29 10:01:03.958787000 +0800
+++ /y/RK3562Android/features/.harness/bin/verify-build	2026-12-02 11:09:34.004930400 +0800
@@ -10,7 +10,13 @@
 # 用法：
 #   verify-build --log <file> [--artifact <path>]... [--since <epoch>] [--marker <text>]
 #
-# 退出码：0 PASS；1 FAIL；3 INCOMPLETE（环境未就绪：日志缺失）
+# FAIL≠SKIP 契约（消费方必须遵守）：
+#   空输出 / 超时 / 传输失败 / mtime 不可读 → 一律 FAIL 或 INCOMPLETE，禁止当 PASS。
+#   SKIP 在本工具里只意味着「该项无法判定」，它把总结果压成 INCOMPLETE(3)；
+#   消费方**不得**把 INCOMPLETE 当成功，也不得把「没跑」当「通过」。
+#   验证工具自身的空输出/超时 = FAIL，永不静默通过（先在已知内容上自检过再信它）。
+#
+# 退出码：0 PASS；1 FAIL；3 INCOMPLETE（环境未就绪：日志缺失；或有 SKIP 项）
 set -uo pipefail
 
 SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
```

### `skills/deploy-and-accept/SKILL.md`

- 上游 mtime：2026-12-02 11:10
- 差异规模（仓库→上游）：-1 / +5 行
- 判定：上游新增 FAIL≠SKIP 契约强制条款

```diff
--- /d/workspace/user/android_bsp_harness/harness/skills/deploy-and-accept/SKILL.md	2026-10-30 11:17:26.943086300 +0800
+++ /y/RK3562Android/features/.harness/skills/deploy-and-accept/SKILL.md	2026-12-02 11:10:29.388229500 +0800
@@ -64,7 +64,12 @@
 | `RESULT FAIL` | 任一断言失败或查询失败 | 非 0 |
 | `RESULT INCOMPLETE` | 环境未就绪（无设备/未构建/未授权） | 非 0 |
 
-`INCOMPLETE` 即使在 `--allow-skip` 下退出 0，也不是验收通过。
+**FAIL≠SKIP 契约（强制）**：
+
+- 空输出 / 超时 / 传输失败 / `adb` 断连 → 一律 **FAIL 或 INCOMPLETE**，禁止当 PASS；
+- 查询失败 ≠ "不存在"，也不得 SKIP 了事——保留退出码并输出 `FAIL <查询失败>`；
+- `INCOMPLETE` 即使在 `--allow-skip` 下退出 0，也**不是验收通过**，消费方不得当成功；
+- 验证步骤自身的空输出/超时 = FAIL，永不静默通过；判定前可先在已知内容上自检验证方法。
 
 ## 明确不做
 
```

### `skills/flash-verify/SKILL.md`

- 上游 mtime：2026-12-02 11:10
- 差异规模（仓库→上游）：-1 / +3 行
- 判定：上游补 `--self-check` 用法说明

```diff
--- /d/workspace/user/android_bsp_harness/harness/skills/flash-verify/SKILL.md	2026-11-23 11:20:21.409597500 +0800
+++ /y/RK3562Android/features/.harness/skills/flash-verify/SKILL.md	2026-12-02 11:10:29.781916600 +0800
@@ -25,9 +25,12 @@
 ```bash
 bash features/.harness/bin/flash-verify --serial <已确认序列号> \
   [--expect '<node>:<prop>=<value>']... \
-  [--kernel-image <path>] [--boot-img <path>]
+  [--kernel-image <path>] [--boot-img <path>] [--self-check]
 ```
 
+`--self-check`：先验证抽取/缓存逻辑本身（合成 banner 往返），自检失败则本轮判定作废——
+「验证工具的空输出/超时 = FAIL，永不静默通过」。
+
 判定 4 项：
 
 | 项 | 抓什么事故 |
```

### `skills/handoff/SKILL.md`

- 上游 mtime：2026-12-02 11:12
- 差异规模（仓库→上游）：-5 / +28 行
- 判定：上游补实验设计字段与示例

```diff
--- /d/workspace/user/android_bsp_harness/harness/skills/handoff/SKILL.md	2026-11-23 11:28:11.004933300 +0800
+++ /y/RK3562Android/features/.harness/skills/handoff/SKILL.md	2026-12-02 11:12:10.899750700 +0800
@@ -1,6 +1,6 @@
 ---
 name: handoff
-description: 跨会话接力卡。用于新会话开始要接续上一次调查、长 bug hunt 收尾、上下文即将耗尽、给子代理写 brief，以及需要把「做了什么/怎么验证/改了哪些文件/当前阻塞/下一步」固定成可复核文件的场合。不适用于判定验收结果（那是 verify-<feature>.sh 的职责）。
+description: 跨会话接力卡。用于新会话开始要接续上一次调查、长 bug hunt 收尾、上下文即将耗尽、给子代理写 brief，以及需要把「做了什么/怎么验证/改了哪些文件/当前阻塞/下一步/实验设计」固定成可复核文件的场合。不适用于判定验收结果（那是 verify-<feature>.sh 的职责）。
 ---
 
 # handoff：跨会话接力
@@ -34,22 +34,27 @@
 # 新会话开始
 bash features/.harness/bin/handoff show <feature>
 
-# 一轮收尾（三段 HUMAN 必须显式给）
+# 一轮收尾（三段 HUMAN 必须显式给；改码上机/全量编译前另填实验设计）
 bash features/.harness/bin/handoff new <feature> \
   --note '定位到 4G_PWRON 与 4G_RST 被接插件符号误并，已改 cg-slice 锚点校验' \
   --blocker '无' \
-  --next '跑 features/<feature>/verify-<feature>.sh 看 STATIC 段；若 SKIP 先 sync 库'
```

### 2.2 有意分叉，不覆盖（6 项）

### `bin/kb-init`

- 上游 mtime：2026-11-14 17:12
- 差异规模（仓库→上游）：-7 / +0 行
- 判定：有意分叉：仓库多出「解决台账 resolved-ledger.tsv」生成段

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

### `kb/KB.md.template`

- 上游 mtime：2026-11-14 17:12
- 差异规模（仓库→上游）：-2 / +1 行
- 判定：有意分叉：仓库多出台账指引与 R6 闸门表述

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

### `kb/KB_PLAN.md.template`

- 上游 mtime：2026-11-14 17:12
- 差异规模（仓库→上游）：-17 / +0 行
- 判定：有意分叉：仓库多出 4.4 节「解决台账与落盘闸门」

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

### `skills/debugdoc-kb/SKILL.md`

- 上游 mtime：2026-12-02 11:12
- 差异规模（仓库→上游）：-19 / +11 行
- 判定：有意分叉：仓库保留「问题落盘闸门三问」整节

```diff
--- /d/workspace/user/android_bsp_harness/harness/skills/debugdoc-kb/SKILL.md	2026-11-17 12:13:59.534247800 +0800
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

### `skills/codegraph-nav/SKILL.md`

- 上游 mtime：2026-11-14 17:12
- 差异规模（仓库→上游）：-21 / +78 行
- 判定：有意分叉：仓库改为分层建库（L2/L3 叶子库 + cg-route 最长前缀）

```diff
--- /d/workspace/user/android_bsp_harness/harness/skills/codegraph-nav/SKILL.md	2026-11-27 08:57:40.906485700 +0800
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

### `examples/codegraph-roots.rk3562.tsv`

- 上游 mtime：2026-11-17 12:03
- 差异规模（仓库→上游）：-40 / +39 行
- 判定：有意分叉：仓库为手写 41 行 RK3562 实例，上游为 40 行自动生成样例

```diff
--- /d/workspace/user/android_bsp_harness/harness/examples/codegraph-roots.rk3562.tsv	2026-11-27 08:50:36.078831000 +0800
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

### 2.3 保护文件，不覆盖（1 项）

### `tests/test-harness.sh`

- 上游 mtime：2026-11-14 17:12
- 差异规模（仓库→上游）：-1 / +178 行
- 判定：保护文件：仓库为本地重写（475 行 vs 上游 689 行），含 --no-index 下 .codegraph 断言改 SKIP

```diff
--- /d/workspace/user/android_bsp_harness/harness/tests/test-harness.sh	2026-11-27 08:57:40.921971900 +0800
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


## 3. 待人工合并清单（7 项）

全部为上游 2026-12-02 新增能力，不是回退。按不变式「内容不同一律不覆盖」，保持仓库现状，
需人工逐项裁决是否吸收：

| 路径 | 上游 mtime | 上游引入的能力 |
|---|---|---|
| `harness/bin/flash-verify` | 2026-12-02 11:13 | `--self-check`（合成 banner 往返自检）+ FAIL≠SKIP 契约 |
| `harness/bin/handoff` | 2026-12-02 11:20 | 实验设计参数 `--hypothesis / --variable / --falsifier / --refute-n / --budget`，`check --require-experiment` |
| `harness/bin/sync-skills` | 2026-12-02 11:26 | 修复 Git Bash 下 `find \| xargs -0 sha256sum` 触发 exec 溢出、输出空流导致「空哈希假 skip」 |
| `harness/bin/verify-build` | 2026-12-02 11:09 | FAIL≠SKIP 契约注释；有 SKIP 项时总结果压成 INCOMPLETE(3) |
| `harness/skills/deploy-and-accept/SKILL.md` | 2026-12-02 11:10 | FAIL≠SKIP 强制条款（查询失败 ≠ 不存在，禁止 SKIP 了事） |
| `harness/skills/flash-verify/SKILL.md` | 2026-12-02 11:10 | `--self-check` 用法说明 |
| `harness/skills/handoff/SKILL.md` | 2026-12-02 11:12 | 实验设计字段与示例（可证伪假设 / 单一变量 / 否证条件） |

其中 `bin/sync-skills` 的修复值得优先吸收：仓库现有版本在 Git Bash 下会算错目录哈希，
可能导致「两边哈希一致」的假 skip。

## 4. 有意分叉登记（6 项，不覆盖）

仓库版本比上游新或更完整，属既有裁决结果，**不得反向覆盖**：

| 路径 | 分叉内容 |
|---|---|
| `harness/bin/kb-init` | 多出「解决台账 `resolved-ledger.tsv`」生成段（+8 行） |
| `harness/kb/KB.md.template` | 多出台账指引与 R6 闸门表述（+3 行） |
| `harness/kb/KB_PLAN.md.template` | 多出 4.4 节「解决台账与落盘闸门」（+26 行） |
| `harness/skills/debugdoc-kb/SKILL.md` | 保留「问题落盘闸门三问」整节（+21 行） |
| `harness/skills/codegraph-nav/SKILL.md` | 改为分层建库口径（L2/L3 叶子库 + `cg-route` 最长前缀路由） |
| `harness/examples/codegraph-roots.rk3562.tsv` | 手写 41 行 RK3562 实例；上游为 40 行自动生成样例 |

## 5. 保护文件（1 项，不覆盖）

| 路径 | 说明 |
|---|---|
| `harness/tests/test-harness.sh` | 本地重写（475 行 vs 上游 689 行）；含 `--no-index` 下 `.codegraph` 断言改 SKIP 的修复 |

`harness/lib/common.sh`（`canon_path()`）、`harness/bin/check-drift`（`.drift-ignore`）、
`harness/bin/cg-ensure`（`CG_PROBE_TIMEOUT` + 客户端识别）本次比对为 **SAME**，无需处置。

## 6. 未同步项与仓库独有

按规则排除、**不属于差异**：

- `.state/`、`.installed.tsv`、`.harness-version`、`bin/__pycache__/`、任何 `.codegraph/`
- 上游 `docs/device-guard-hook.md`、`docs/token-reduction-strategy.md`：不在仓库白名单内，历次均未同步

仓库独有（上游无对应文件，保留）：`docs/DESIGN.md`、`docs/CODEGRAPH.md`、
`docs/TROUBLESHOOTING.md`、`docs/KNOWLEDGE-BASE.md`、`harness/bootstrap.sh` 的根级部署形态、
`harness.conf.example`、`install.sh`、`uninstall.sh`。

## 7. 知识内容闸门

- 暂存区：`git diff --cached --name-only | grep -E '^docs/kb/|^debugdoc/|(^|/)KB(_PLAN)?\.md$'` → 空
- 推送前已提交树：`git ls-tree -r --name-only HEAD | grep -E '^docs/kb/|^debugdoc/'` → 空
- `docs/kb/` 本地镜像保留在工作区，由 `.gitignore` 覆盖，未提交、未删除、未同步
