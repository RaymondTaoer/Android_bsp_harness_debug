# 设备安全 PreToolUse 护栏（device-guard-hook）

> 目的：把 `adb-device-debug` 的三条红线 + 2026-10-31 实测 brick 教训 + 2026-11-26 使用洞察，从"约定遵守"升级为"机械拦截"，防止 agent 内联裸敲命令把 RK3562 整机搞挂 / brick / 卡死 / 在共享盘上制造 git 分叉。

## 一、拦截器

- 脚本：`features/.harness/bin/adb-device-guard`（Python 3，无扩展名，已 `+x`）
- 启动器：`features/.harness/bin/py-run`（依次探测 `python3`、`python`、`py -3`，只 exec 真正可用的解释器）
- 行为：从 stdin 读 Claude Code / OpenCode 的 PreToolUse JSON（`tool_input.command`、`cwd`），命中规则则输出 `{"decision":"block","reason":"..."}` 并退出码 1；干净则退出码 0。
- 仅对 Bash 类工具生效；非 Bash / 空输入 / 坏 JSON / 无 Python → **失败开放**（放行），绝不因脚本故障阻断开发。

> **为什么必须经 py-run**（2026-11-26 实测）：Windows 上 `python3` 可能是 Microsoft Store 占位 shim —— `command -v python3` 能命中，但执行任何参数都退出 49 且无输出。直接写 `python3 ...` 会让 hook **静默失效**（非阻塞错误 = 工具照常执行），三条红线形同虚设。服务器通常只有 `python3`、Windows 上 `python3` 坏而 `python` 好，`py-run` 两端都能选中可用解释器。

## 二、拦截规则

| # | 规则 | 触发示例 | 放行示例 |
|---|---|---|---|
| 1 | 访问 `/proc/iep` | `cat /proc/iep/x`、`adb shell 'cat /proc/iep'` | `cat /proc/cpuinfo`（单文件安全） |
| 2 | 对 `/proc` `/sys` `/dev` 递归 `grep -r` / `find` | `grep -r foo /proc`、`find /dev -name tty*` | `ripgrep` 源码树、`grep -r` 不带虚拟 FS 路径 |
| 3 | 连续 `adb logcat` 无 `-d` 无 `timeout`；`adb wait-for-*` 无 `timeout` | `adb logcat`、`adb wait-for-device` | `adb logcat -d`、`timeout 30 adb -s <serial> wait-for-device` |
| 4 | 裸敲 `pm disable/uninstall` 系统硬依赖包 | `pm disable-user com.android.sdksandbox` | `pm disable-user com.android.music`（非硬依赖） |
| 5 | 宿主脚本改写 `system/sepolicy` | `sed -i ... system/sepolicy/private/...` | `grep -rn sepolicy system/sepolicy` |
| 6 | 无授权刷机 / 清数据 | `adb sideload`、`fastboot flash`、`rm -rf /data` | `rm -rf /data/local/tmp/pkg` |
| 7 | SMB/UNC 网络盘上的 git 写操作 | cwd=`Y:\...` 时 `git commit/push` | `git status`、本地盘 `git commit` |

规则 4 的硬依赖包（整 token 匹配，避免 `com.android.music` 误中 `android` 子串）：
`com.android.sdksandbox`、`com.android.systemui`、`com.android.launcher3`、`com.android.settings`、`android`。

> 红线 #3 与 #5 只检查真正的 `adb`/`fastboot` 调用（含 `A="adb ..."; $A ...` 变量形式）；
> 在 `grep`/`sed`/`echo` 里检索或打印这些词不会被误拦（2026-12-14 修：读本文档的命令
> 曾被误判为 adb 调用）。用户级 hook 若仍误报，可用
> `harness-session --isolate` 启动（不加载用户级 settings/hooks）。

> 规则 4 与 `ab-experiment` 内置清单级黑名单是**双重防护**：agent 通过 `ab-experiment apply` 走的禁用路径已被工具黑名单拦截；若 agent 绕过 skill 红线直接裸敲 `pm`，则由本护栏兜底。

## 三、接入（已在仓库注册）

> hook 只从**启动目录**的 `.claude/settings.json` 加载，不向父目录继承。从
> `device/...` 等叶子目录直接 `claude` 不会加载根 hook；请用
> `bash features/.harness/bin/harness-session` 启动（cwd=树根 + `--add-dir`）。

仓库根：
- `.claude/settings.json`（Claude Code 格式）
- `.opencode/settings.json`（OpenCode 格式，best-effort）

两者都注册了：

```jsonc
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash",   // OpenCode 用 "bash"
        "hooks": [
          { "type": "command",
            "command": "bash \"$CLAUDE_PROJECT_DIR/features/.harness/bin/py-run\" \"$CLAUDE_PROJECT_DIR/features/.harness/bin/adb-device-guard\"" }
        ]
      }
    ]
  }
}
```

> OpenCode 用相对路径：`bash features/.harness/bin/py-run features/.harness/bin/adb-device-guard`。
> 不要直接写 `python3 ...`（原因见第一节）。不要写死 `Y:\...` 或 `/home/...`（两端共享同一份文件，2026-11-23 实测过写死盘符会把另一端的每条 Bash 拦死）。

## 四、自检与回归

```bash
bash features/.harness/bin/py-run features/.harness/bin/adb-device-guard --selftest
# 期望 "SELFTEST 45/45 passed"（含文档检索误报 + 变量形式用例）
```

样本覆盖：/proc/iep、递归 grep/find 虚拟 FS、连续 logcat、wait-for 无 timeout、pm 禁用硬依赖、sepolicy 宿主改写、adb sideload / fastboot flash / rm -rf 系统根（block 类）；boot-timing/perf-probe/ab-experiment 合法命令、adb get-state/reboot、`logcat -d`、带 timeout 的 verify、git status、单文件 `cat /proc/cpuinfo`、`rm -rf /data/local/tmp/...`（allow 类）；网络盘 git 写（host_guard 类）。

## 五、设计纪律

- **只拦危险命令**，不限制源码编辑 / 只读 git / 编译 / 普通 shell 操作——避免把护栏变成开发阻力。
- **失败开放**：脚本自身异常（坏 JSON、无输入、Python 缺失）一律放行，护栏坏了也比误伤开发好。
- **与红线同源**：规则与 `adb-device-debug/SKILL.md` 保持一致，改一处要同步另一处。
- **扩展新规则**：在 `analyze()` / `host_guard()` 中追加 `if re.search(...) ... return True, "原因"`，并在 `--selftest` 补样本。
