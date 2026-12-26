# 上游 harness 同步报告

- **生成时间**：2026-12-26 12:23 (+0800)
- **上游源**：`Y:\RK3562Android\features\.harness`（只读，本次未写入任何文件）
- **目标**：本仓库 `main`，同步起点 HEAD `201a903`（与 `origin/main` 同步）
- **硬约束**：只收框架；`docs/kb/`、`debugdoc/`、KB 正文、评估报告、原理图/客户资料永不入索引
- **本次动作**：逐文件比对 105 个映射项 → 新增 0 项；与上游一致 85 项；内容不同 19 项（全部不覆盖，按规则登记待人工合并：11 项上游 12-26 新改动 + 8 项已知本地保留分叉）；1 项上游知识类文件按硬约束继续未入库。
- **保护清单**：`harness/tests/test-harness.sh`、`harness/bin/check-drift`、`harness/bin/cg-ensure` 与上游逐字节一致；`harness/lib/common.sh` 受保护未覆盖（见第 3 节）。
- 差异片段为 `diff -u 上游 → 仓库`：`-` 为上游侧独有行，`+` 为仓库侧独有行（每项取前 20 行）。

## 1. 因知识内容硬约束未入库（1 项，需人工裁决，未变更）

- `skills/android-selinux/references/cases.md`（上游 10767 B / 128 行，mtime 2026-12-18 11:30）：项目内部 SELinux 调试案例库，属调试知识/项目记录，按不变式 #1 仍不复制、不暂存、不提交。上游 `SKILL.md` 内引用保持悬空。待人工裁去项目细节或归档至 `Y:\RK3562Android\debugdoc`。

## 2. 上游新改动待人工合并（11 项，本次未覆盖）

### `harness/bin/adb-device-guard`

- 上游 mtime：2026-12-26 11:46:43（源 `.harness/bin/adb-device-guard`）
- 摘要：上游 12-26 更新：adb-device-guard 误报修复与参数解析增强（上游 25199 B / 仓库 22163 B）

```diff
--- /y/RK3562Android/features/.harness/bin/adb-device-guard	2026-12-26 11:46:43.266634900 +0800
+++ /d/workspace/user/android_bsp_harness/harness/bin/adb-device-guard	2026-12-16 17:10:43.312350300 +0800
@@ -51,7 +51,7 @@
 
 
 def _simple_commands(scan):
-    for part in re.split(r"(?<!\\)(?:\|\||&&|[;|\n])", scan):
+    for part in re.split(r"(?:\|\||&&|[;|\n])", scan):
         tokens = [t.strip("'\"") for t in part.strip().split()]
         if tokens:
             yield tokens
@@ -101,79 +101,6 @@
             yield rest, has_timeout
 
 
-_ADB_VALUE_OPTS = ("-s", "-H", "-P", "-L", "-t")
-
-
-def _adb_rest(rest):
-    i = 0
```

### `harness/bin/cg-route`

- 上游 mtime：2026-12-26 12:19:00（源 `.harness/bin/cg-route`）
- 摘要：上游 12-26 更新：路径/调用方式调整（上游 4651 B / 仓库 4571 B）

```diff
--- /y/RK3562Android/features/.harness/bin/cg-route	2026-12-26 12:19:00.545345700 +0800
+++ /d/workspace/user/android_bsp_harness/harness/bin/cg-route	2026-12-16 17:10:43.797562500 +0800
@@ -15,9 +15,7 @@
 # 退出码：0 命中；1 未登记（含故意不建库的冷区，不是工具故障）；2 路由表缺失
 set -uo pipefail
 
-SCRIPT_DIR="${BASH_SOURCE[0]%/*}"
-case "$SCRIPT_DIR" in "$0") SCRIPT_DIR=. ;; esac
-SCRIPT_DIR="$(cd "$SCRIPT_DIR" >/dev/null 2>&1 && pwd -P)"
+SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
 # shellcheck source=../lib/common.sh
 source "$SCRIPT_DIR/../lib/common.sh"
 
```

### `harness/bin/codegraph-prompt-hook`

- 上游 mtime：2026-12-26 11:59:00（源 `.harness/bin/codegraph-prompt-hook`）
- 摘要：上游 12-26 重写：直接读 codegraph-roots.tsv 生成子项目清单（上游 3163 B / 仓库 2691 B）

```diff
--- /y/RK3562Android/features/.harness/bin/codegraph-prompt-hook	2026-12-26 11:59:00.166882500 +0800
+++ /d/workspace/user/android_bsp_harness/harness/bin/codegraph-prompt-hook	2026-12-18 13:53:19.386606700 +0800
@@ -1,76 +1,69 @@
 #!/usr/bin/env bash
 # CodeGraph prompt-hook 包装：仅本工程启用 + 限制长会话累积。
-# 子项目清单直接由 codegraph-roots.tsv 生成：codegraph prompt-hook 在 SMB 树根
-# 要扫描整树（实测约 100s），清单本身是静态路由表，本地生成避免阻塞每次提交。
+# 同一 session 内：子项目 nudge 只注入一次；相同输出去重；单次截断；会话累计预算封顶。
 set -uo pipefail
 
 if [[ "${CODEGRAPH_NO_PROMPT_HOOK:-}" == "1" || "${CODEGRAPH_PROMPT_HOOK:-}" == "0" ]]; then
   exit 0
 fi
 
-payload=""
-IFS= read -r -d '' payload || true
+payload="$(cat)"
 [[ -n "$payload" ]] || exit 0
 
-script_dir="${BASH_SOURCE[0]%/*}"
```

### `harness/bin/harness-doctor`

- 上游 mtime：2026-12-26 11:31:41（源 `.harness/bin/harness-doctor`）
- 摘要：上游 12-26 更新：Python 探测跳过 WindowsApps 占位 shim（上游 14382 B / 仓库 14282 B）

```diff
--- /y/RK3562Android/features/.harness/bin/harness-doctor	2026-12-26 11:31:41.329821100 +0800
+++ /d/workspace/user/android_bsp_harness/harness/bin/harness-doctor	2026-12-16 17:10:44.355959600 +0800
@@ -25,9 +25,7 @@
 # （command -v 能命中，但执行任何参数都退出 49、无输出，2026-11-26 实测）。
 PY=""
 for c in python3 python; do
-  path="$(command -v "$c" 2>/dev/null)" || continue
-  case "$path" in */WindowsApps/*|*AppInstallerPythonRedirector*) continue ;; esac
-  if "$c" -c 'import sys' >/dev/null 2>&1; then
+  if command -v "$c" >/dev/null 2>&1 && "$c" -c 'import sys' >/dev/null 2>&1; then
     PY="$c"; break
   fi
 done
```

### `harness/bin/harness-metrics-hook`

- 上游 mtime：2026-12-26 11:49:27（源 `.harness/bin/harness-metrics-hook`）
- 摘要：上游 12-26 更新：bash 侧分类快路径（上游 2623 B / 仓库 632 B）

```diff
--- /y/RK3562Android/features/.harness/bin/harness-metrics-hook	2026-12-26 11:49:27.085024300 +0800
+++ /d/workspace/user/android_bsp_harness/harness/bin/harness-metrics-hook	2026-12-11 09:31:27.409343500 +0800
@@ -1,12 +1,11 @@
 #!/usr/bin/env bash
-# PostToolUse hook wrapper. Reads stdin once; fast-paths classification in bash
-# (no Python spawn per rg/grep on Windows) and keeps the common path cheap.
+# PostToolUse hook wrapper. Reads stdin once; only invokes Python for commands
+# that could be codegraph / ripgrep / cg-route, keeping the common path cheap.
 # Always exits 0 and never writes stdout (must not pollute tool output).
 set -uo pipefail
 
-SCRIPT_DIR="${BASH_SOURCE[0]%/*}"
-input=""
-IFS= read -r -d '' input || true
+SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
+input="$(cat 2>/dev/null || true)"
 [[ -n "$input" ]] || exit 0
 
 case "$input" in
@@ -14,57 +13,7 @@
```

### `harness/bin/py-run`

- 上游 mtime：2026-12-26 11:54:04（源 `.harness/bin/py-run`）
- 摘要：上游 12-26 更新：解释器探测跳过 WindowsApps 占位 shim + 缓存（上游 1882 B / 仓库 1459 B）

```diff
--- /y/RK3562Android/features/.harness/bin/py-run	2026-12-26 11:54:04.413911200 +0800
+++ /d/workspace/user/android_bsp_harness/harness/bin/py-run	2026-12-11 09:31:27.428918600 +0800
@@ -1,63 +1,35 @@
 #!/usr/bin/env bash
-# py-run —— 选一个真正可用的 Python 解释器再执行脚本
+# py-run —— 选一个**真正可用**的 Python 解释器再执行脚本
 #
-# Windows 的 python3 可能是 Microsoft Store 占位 shim：存在但执行即退出 49；
-# 直接按 PATH 顺序探测每次都要等它失败数秒，所以跳过 WindowsApps 路径并把选中
-# 解释器缓存在本机；默认 -S 跳过 site 初始化（本仓脚本只用标准库）。
+# 为什么需要它（2026-11-26 实测）：
+#   Windows 上 `python3` 可能只是 Microsoft Store 的占位 shim：
+#   `command -v python3` 存在，但执行任何参数都直接退出 49、没有任何输出。
+#   于是 `python3 adb-device-guard` 的 PreToolUse hook 在 Windows 上**静默失效**
+#   （hook 非 0 退出 = 非阻塞错误，工具照常执行），三条 adb 红线形同虚设。
+#   而服务器上通常只有 python3、没有 python —— 两端必须都能用。
+#
+# 用法：
+#   bash features/.harness/bin/py-run features/.harness/bin/adb-device-guard [args...]
+#   bash features/.harness/bin/py-run --selftest features/.harness/bin/adb-device-guard   # 不建议，见下
```

### `docs/USAGE.md`

- 上游 mtime：2026-12-26 11:50:55（源 `.harness/docs/USAGE.md`）
- 摘要：上游 12-26 更新：prompt-hook 本地生成清单说明（上游 6924 B / 仓库 6710 B）

```diff
--- /y/RK3562Android/features/.harness/docs/USAGE.md	2026-12-26 11:50:55.630162600 +0800
+++ /d/workspace/user/android_bsp_harness/docs/USAGE.md	2026-12-16 17:10:45.311260200 +0800
@@ -25,9 +25,6 @@
 其他项目的全局 guard），项目 hooks/skills 与用户级 MCP 仍生效；代价是用户级
 permissions/env 也不加载。
 
-`UserPromptSubmit` 的 `codegraph-prompt-hook` 直接读取 `codegraph-roots.tsv` 生成子项目
-清单，不再执行 `codegraph prompt-hook` 扫描 SMB 整树（2026-12-26 实测约 100s → 本地生成）。
-
 ## 退出码与输出约定
 
 | 码 | 含义 |
```

### `docs/device-guard-hook.md`

- 上游 mtime：2026-12-26 11:51:09（源 `.harness/docs/device-guard-hook.md`）
- 摘要：上游 12-26 更新：误报修复说明与启动器描述（上游 6142 B / 仓库 5584 B）

```diff
--- /y/RK3562Android/features/.harness/docs/device-guard-hook.md	2026-12-26 11:51:09.324406600 +0800
+++ /d/workspace/user/android_bsp_harness/docs/device-guard-hook.md	2026-12-16 17:10:45.501697300 +0800
@@ -5,7 +5,7 @@
 ## 一、拦截器
 
 - 脚本：`features/.harness/bin/adb-device-guard`（Python 3，无扩展名，已 `+x`）
-- 启动器：`features/.harness/bin/py-run`（跳过 WindowsApps 占位 shim，选中解释器缓存在本机，按 `-S` 启动）
+- 启动器：`features/.harness/bin/py-run`（依次探测 `python3`、`python`、`py -3`，只 exec 真正可用的解释器）
 - 行为：从 stdin 读 Claude Code / OpenCode 的 PreToolUse JSON（`tool_input.command`、`cwd`），命中规则则输出 `{"decision":"block","reason":"..."}` 并退出码 1；干净则退出码 0。
 - 仅对 Bash 类工具生效；非 Bash / 空输入 / 坏 JSON / 无 Python → **失败开放**（放行），绝不因脚本故障阻断开发。
 
@@ -33,8 +33,6 @@
 
 > 规则 4 与 `ab-experiment` 内置清单级黑名单是**双重防护**：agent 通过 `ab-experiment apply` 走的禁用路径已被工具黑名单拦截；若 agent 绕过 skill 红线直接裸敲 `pm`，则由本护栏兜底。
 
-> 2026-12-26 修误报：递归 grep 规则只把虚拟 FS 当作 `grep`/`rg` 的实际目标参数（模式串里的 `/dev/fuse`、`/proc/` 及其他命令的 `ip -br` 不触发）；logcat 规则只认真正的 `adb` 子命令或 `adb shell` 首命令（`echo "logcat ..."` 不再被当成流式 logcat）；sepolicy 改写规则只认写命令本身（`grep "type tee"` / `grep "neverallow.*tee"` 不再被当成 `tee` 改写）。`\|` 转义不再被拆成管道。
-
 ## 三、接入（已在仓库注册）
 
 > hook 只从**启动目录**的 `.claude/settings.json` 加载，不向父目录继承。从
```

### `harness/root-rules/AGENTS.md`

- 上游 mtime：2026-12-26 11:56:39（源 `.harness/root-rules/AGENTS.md`）
- 摘要：上游 12-26 更新：项目级约束措辞扩充（上游 4212 B / 仓库 3693 B）

```diff
--- /y/RK3562Android/features/.harness/root-rules/AGENTS.md	2026-12-26 11:56:39.837303600 +0800
+++ /d/workspace/user/android_bsp_harness/harness/root-rules/AGENTS.md	2026-12-16 17:10:45.705669600 +0800
@@ -35,10 +35,6 @@
 ## 修改与验证
 
 - 用户执行 Android 编译、打包和刷机；代理只改源码/配置并给出精确验证命令。
-- 项目相关问题只做项目内约束：不修改 `~/.claude/` 全局 settings/hooks/skills；确需改全局先确认。
-- 明确缺陷直接修，先给 1–3 行根因/假设；交互流程、硬件归属不确定先确认再改，不按猜测实现整版。
-- 界面只显示版本号，时间戳只进文件名；15 个物理按键 IO 由 Debian CODESYS 独占，Android 只通知前台。
-- 设备故障诊断前先确认运行的是当前构建（时间戳/镜像或策略 hash），旧构建结论作废。
 - 修改前检查目标文件的工作树状态，不覆盖用户未提交改动。
 - AOSP 主仓在 SMB 上禁止 `git commit/push/tag`；写操作只在持有本地副本的一端执行。
 - `features/`（harness）与 `debugdoc/` 独立仓允许在 Samba 端提交（Claude/Codex
```

### `harness/root-rules/CLAUDE.md`

- 上游 mtime：2026-12-26 11:56:39（源 `.harness/root-rules/CLAUDE.md`）
- 摘要：上游 12-26 更新：项目级约束措辞扩充（上游 9275 B / 仓库 8191 B）

```diff
--- /y/RK3562Android/features/.harness/root-rules/CLAUDE.md	2026-12-26 11:56:39.379947600 +0800
+++ /d/workspace/user/android_bsp_harness/harness/root-rules/CLAUDE.md	2026-12-16 17:10:45.917862300 +0800
@@ -27,7 +27,6 @@
 - SMB/NFS 上的 CodeGraph 只读：禁止 `init/sync/index`、watcher；本地盘项目不受限。
 - 写源码/构建前用 `source_is_network_fs` 的实际文件系统类型判断，不看盘符。
 - 共享脚本/hook 禁止写死任一端绝对路径；客户端项目级配置可保存本机路径，服务器脚本不得读取。
-- 项目相关问题只做项目内约束：不修改用户级/全局配置（`~/.claude/` 全局 settings/hooks/skills/插件）或全局规则；确需改全局先提出并等用户明确批准。
 - AOSP 主仓在 SMB 上禁止 `commit/push/tag`、切分支、reset；写操作在本地副本执行。
 - `features/`（harness）与 `debugdoc/` 是独立 git 仓，允许 Samba 端由 Claude/Codex
   提交；不夹带 AOSP 主仓改动。harness 用 `repo-git harness`；改根规则后
@@ -72,9 +71,6 @@
 
 - 用户执行编译/打包/刷机；代理改源码/config，给精确目标、预期结果和验证命令，
   不擅自启动长构建。
-- 明确缺陷直接动手：先给 1–3 行根因/关键假设，再修改或运行诊断，不先出长计划空等确认；
-  交互流程、硬件/协议归属等不确定约束先用 1–3 行确认关键假设，不按猜测实现整版。
-- 改 UI/交互前先核对现有页面约定；界面只显示版本号，构建时间戳只进文件名，不上界面。
 - 修改前看目标文件 `git status`/diff，不覆盖用户未提交改动。
 - 不改 `out/ rockdev/ IMAGE/ prebuilts/` 生成物；不把 `kernel/` 当真实内核源码。
 - `system/sepolicy` 随整包验证；禁止单文件替换规避 freeze test。
```

### `harness/root-rules/claude-settings.json`

- 上游 mtime：2026-12-26 11:56:40（源 `.harness/root-rules/claude-settings.json`）
- 摘要：上游 12-26 更新：新增 UserPromptSubmit codegraph-prompt-hook 注册（上游 1303 B / 仓库 1045 B）

```diff
--- /y/RK3562Android/features/.harness/root-rules/claude-settings.json	2026-12-26 11:56:40.307301500 +0800
+++ /d/workspace/user/android_bsp_harness/harness/root-rules/claude-settings.json	2026-12-11 09:31:27.465752100 +0800
@@ -19,17 +19,6 @@
         ]
       }
     ],
-    "UserPromptSubmit": [
-      {
-        "hooks": [
-          {
-            "type": "command",
-            "command": "bash \"$CLAUDE_PROJECT_DIR/features/.harness/bin/codegraph-prompt-hook\"",
-            "timeout": 20
-          }
-        ]
-      }
-    ],
     "PostToolUse": [
       {
         "matcher": "Bash",
```

## 3. 已人工裁决保留的本地差异（8 项，保留本地版本）

2026-12-22 人工逐项复核结论：以下 8 项为本地增强或刻意分叉，保留本地版本（不覆盖、不吸收）。后续定时同步仍按差异登记。

### `harness/bin/kb-init`

- 上游 mtime：2026-11-14 17:12:14（源 `.harness/bin/kb-init`）
- 摘要：已知本地分叉：本地多出解决台账 resolved-ledger.tsv 初始化块（+7 行，上游无此段），保留本地版本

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

### `harness/examples/codegraph-roots.rk3562.tsv`

- 上游 mtime：2026-12-14 17:55:00（源 `.harness/codegraph-roots.tsv`）
- 摘要：已知本地分叉：数据行一致，仅表头注释不同（本地 5 行说明更长），保留本地版本

```diff
--- /y/RK3562Android/features/.harness/codegraph-roots.tsv	2026-12-14 17:55:00.580342200 +0800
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

### `docs/KNOWLEDGE-BASE.md`

- 上游 mtime：2026-12-03 16:39:08（源 `.harness/docs/KNOWLEDGE-BASE.md`）
- 摘要：已知本地分叉：本地模板大幅扩充（8757 B vs 上游 1754 B），保留本地版本

```diff
--- /y/RK3562Android/features/.harness/docs/KNOWLEDGE-BASE.md	2026-12-03 16:39:08.866399200 +0800
+++ /d/workspace/user/android_bsp_harness/docs/KNOWLEDGE-BASE.md	2026-12-11 09:31:27.333818600 +0800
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

- 上游 mtime：2026-11-14 17:12:14（源 `.harness/kb/KB.md.template`）
- 摘要：已知本地分叉：本地多出解决台账入口与落盘闸门口径，保留本地版本

```diff
--- /y/RK3562Android/features/.harness/kb/KB.md.template	2026-11-14 17:12:14.000000000 +0800
+++ /d/workspace/user/android_bsp_harness/harness/kb/KB.md.template	2026-12-11 09:31:27.450721600 +0800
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

- 上游 mtime：2026-11-14 17:12:14（源 `.harness/kb/KB_PLAN.md.template`）
- 摘要：已知本地分叉：本地多出 4.4 解决台账与落盘闸门整节，保留本地版本

```diff
--- /y/RK3562Android/features/.harness/kb/KB_PLAN.md.template	2026-11-14 17:12:14.000000000 +0800
+++ /d/workspace/user/android_bsp_harness/harness/kb/KB_PLAN.md.template	2026-12-11 09:31:27.452229500 +0800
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

### `harness/skills/debugdoc-kb/SKILL.md`

- 上游 mtime：2026-12-02 11:12:10（源 `.harness/skills/debugdoc-kb/SKILL.md`）
- 摘要：已知本地分叉：本地保留「问题落盘闸门（三问）」整节与 R6 口径，保留本地版本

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

### `harness/tests/test-metrics.sh`

- 上游 mtime：2026-12-04 08:58:39（源 `.harness/tests/test-metrics.sh`）
- 摘要：已知本地分叉：本地 cg-route 自记录用例仅在真实源码树存在时断言，框架仓内 SKIP，保留本地版本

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

### `harness/lib/common.sh`

- 上游 mtime：2026-12-26 12:18:55（源 `.harness/lib/common.sh`）
- 摘要：**受保护**：上游 12-26 改动未覆盖；本地保留 canon_path() 无条件 cygpath 归一口径与 HARNESS_LIB_DIR 兼容，避免 /y/ 与 Y:/ 等路径分叉致路由失效

```diff
--- /y/RK3562Android/features/.harness/lib/common.sh	2026-12-26 12:18:55.863226000 +0800
+++ /d/workspace/user/android_bsp_harness/harness/lib/common.sh	2026-12-11 09:31:27.456233700 +0800
@@ -13,15 +13,7 @@
 
 set -u
 
-case "${OSTYPE:-}" in
-  msys*|cygwin*|win32*) HARNESS_OS=windows ;;
-  *) HARNESS_OS=linux ;;
-esac
-case "${BASH_SOURCE[0]}" in
-  */*) HARNESS_LIB_DIR="${BASH_SOURCE[0]%/*}" ;;
-  *) HARNESS_LIB_DIR=. ;;
-esac
-HARNESS_LIB_DIR="$(cd "$HARNESS_LIB_DIR" >/dev/null 2>&1 && pwd -P)"
+HARNESS_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd -P)"
 
 norm_path() {
   local p="${1//\\//}"
@@ -35,10 +27,10 @@
```

## 4. 未同步项与仓库独有

- **按规则不同步**：`.state/`、`.installed.tsv`、`.harness-version`、`.smb-tree`、任何 `.codegraph/`、`bin/__pycache__/`。
- **因硬约束不入库**：`skills/android-selinux/references/cases.md`（见第 1 节）。
- **仓库有、上游无（保留不删）**：本报告、`docs/DESIGN.md`、`docs/CODEGRAPH.md`、`docs/TROUBLESHOOTING.md`、`harness/examples/codegraph-roots.example.tsv`、`harness/skills/reserved/`、`examples/rk3562/` 及文档/根文件。
- **映射例外**：上游 `codegraph-roots.tsv` → 仓库 `harness/examples/codegraph-roots.rk3562.tsv`；上游 `LEASE-PROTOCOL.md` → 仓库 `harness/docs/LEASE-PROTOCOL.md`（一致）；上游 `bootstrap.sh` → 仓库 `harness/bootstrap.sh`（一致）；上游 `docs/*` → 仓库根 `docs/*`。

## 5. 验证

| 命令 | 结果 |
|---|---|
| `git status --porcelain`（起点） | 空（干净） |
| 回归 `bash harness/tests/test-harness.sh --no-index` | `SUMMARY PASS=118 FAIL=0 SKIP=14` —— **PASS**（约 20 分 46 秒） |
| `git ls-tree -r --name-only HEAD` 闸门复验 | 空 |

## 6. 知识内容闸门

- 提交前：`git add -A` 后以 `^docs/kb/|^debugdoc/|(^|/)KB(_PLAN)?\.md$` 校验暂存区，输出为空。
- 提交后：`git ls-tree -r --name-only HEAD` 同口径复验，空。
- 未删除 `docs/kb/`，未使用 `git clean -x`，未改写历史；`skills/android-selinux/references/cases.md` 按硬约束未入库。

## 7. 历史

- 2026-12-04：人工裁决 18 项差异，10 项吸收上游、8 项保留本地（明细见 `git show a97a9a0:docs/UPSTREAM-SYNC.md`）。
- 2026-12-11：定时同步，0 新增、7 项差异登记（提交 `b9e475b`）。
- 2026-12-12：吸收 `test-harness.sh` 上游用例（第 10–14 节 + legacy 守卫），差异收敛到 6 项（提交 `72ff496`）。
- 2026-12-14：定时巡检，上游自 12-04 起无改动，0 新增、差异维持 6 项，仅刷新本报告（提交 `4d3d78e`）。
- 2026-12-16：定时同步，新增 2 个 `harness-session*`，23 项差异登记待合并（提交 `c63cc71`）。
- 2026-12-16（晚）：人工执行合并，吸收上游 15 项，保留 8 项本地分叉，回归通过后提交（`d9d0e54`）。
- 2026-12-18：定时同步，上游新技能 `android-selinux` 与 `codegraph-prompt-hook` 等 4 个新文件；入库 3 项，`references/cases.md` 按知识硬约束未入库；8 项本地差异维持不变（提交 `a5fe0d7`）。
- 2026-12-22：定时巡检，上游自 12-18 13:53 起无改动；0 新增、8 项已知本地差异维持不变，仅刷新本报告（提交 `cab7185`）。
- 2026-12-22（晚）：人工裁决本轮 8 项差异，逐项复核确认均为本地增强/刻意分叉（上游侧无缺失功能），全部保留本地版本，待合并项清零；无 harness 代码改动，仅更新本报告。
- 2026-12-24：定时巡检，上游自 12-18 13:53 起无改动（8 项差异大小/行数/mtime 与上轮逐一相符）；0 新增、8 项已知本地差异维持不变，仅刷新本报告（提交 `201a903`）。
- 2026-12-26：定时同步，上游 12-26 上午集中更新 11 个文件（adb-device-guard、cg-route、codegraph-prompt-hook、harness-doctor、harness-metrics-hook、py-run、USAGE、device-guard-hook、root-rules AGENTS/CLAUDE/claude-settings）；0 新增（cases.md 仍按硬约束未入库），19 项差异登记待人工合并；仅刷新本报告。
