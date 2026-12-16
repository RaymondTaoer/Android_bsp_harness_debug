# RK3562Android 工作规则

> 树根唯一规则正文；Windows `Y:\RK3562Android` 与服务器共享目录是同一份文件。
> 改规则后执行 `sync-root-rules` 并提交 harness 独立仓。

## 1. 事实源

| 需要什么 | 去哪里 |
|---|---|
| 平台、产品、DTS、构建环境、排除规则 | `features/harness.conf` |
| 叶子库、`projectPath`、健康与体量 | `cg-route --list`、`cg-assert`、`cg-bench`、`cg-audit` |
| 跨会话接力 | `handoff` |
| 设备、刷机、专项流程 | `.claude/skills/`、`features/.harness/docs/` |
| debugdoc 文档定位 | `debugdoc/KB.md` 路由表 → `debugdoc/index/debugdoc-*.md`；全量清单 `index/_index.json`、`_idmap.json`（只 rg，禁整读） |

主目标 RK3562 Android 13 AOSP。库清单禁止凭记忆维护。

提示词含 `debugdoc` 且用户直接给出文档路径时，先核实该路径；路径不存在、内容不符或
类别错位，**立即查 `debugdoc/index/_index.json` 总清单**（辅以 L1 分类索引和
`docs/debug/resolved-ledger.tsv`）按主题/关键词命中正确文档，不得停在被给的错误路径
上，也不得臆测其内容。命中后按 `KB.md` 的 R3–R6 披露与引用规则执行。

## 2. 双主机边界

- 服务器：源码搜索、CodeGraph 建库/同步、编译、源码级调试。
- Windows：adb、设备取证、刷机、最终现象确认；不通过网络 adb 绕过分工。
- SMB/NFS 上的 CodeGraph 只读：禁止 `init/sync/index`、watcher；本地盘项目不受限。
- 写源码/构建前用 `source_is_network_fs` 的实际文件系统类型判断，不看盘符。
- 共享脚本/hook 禁止写死任一端绝对路径；客户端项目级配置可保存本机路径，服务器脚本不得读取。
- AOSP 主仓在 SMB 上禁止 `commit/push/tag`、切分支、reset；写操作在本地副本执行。
- `features/`（harness）与 `debugdoc/` 是独立 git 仓，允许 Samba 端由 Claude/Codex
  提交；不夹带 AOSP 主仓改动。harness 用 `repo-git harness`；改根规则后
  `sync-root-rules`。纪律见 `features/.harness/docs/REPOS.md`。

## 3. CodeGraph 使用

1. 目标路径先跑一次 `cg-route <路径>`，记录叶子库与 `projectPath`；同库同任务复用，
   切库/路由表变更才重跑。PowerShell 无 bash 用 `cmd /c features\.harness\bin\cg-route.cmd`。
2. 路由归属声明一次即可，不必每个 grep/read 前重复。
3. Windows SMB 项目走 `codegraph-mcp-guard`（自动切 `codegraph-smb-mcp` 只读适配器）；
   服务根是整个树，`projectPath` 必须**恰好等于**叶子库根，子目录/嵌套库会被拒绝。
   会话尽量开在树根：settings/MCP 不向叶子目录继承。从叶子目录启动用
   `bash features/.harness/bin/harness-session`（cwd=树根 + `--add-dir`）；
   直接 `claude` 会静默丢掉根 hooks（metrics / adb guard）和 skills。
4. Codex 配置在 `.codex/config.toml`；Claude 在 `.mcp.json` 或 `.claude.json`
   项目作用域。健康检查：`codex mcp get codegraph`、`claude mcp get codegraph`。
5. 查询给准确符号/文件名/聚焦问题，`maxFiles` 1–3；不要用宽泛自然语言换整库源码。
6. `STALE` = 索引落后 HEAD，不是损坏；稳定代码可查，近期改动/缺失符号/调用关系
   必须源码/ripgrep 复核。
7. `MISSING/TIMEOUT/CORRUPT`、真实查询失败或 `parse produced no symbols` 才整体
   回退 ripgrep，并记 `INCOMPLETE`；边界体检用 `cg-audit`。
8. `.xml/.mk/.bp/.dts/.dtsi/.aidl/.sh/.json`、配置/字符串/注释/宏，以及
   `tests/ vts/ samples/ gen/ out/ build/` 一律 ripgrep。
9. 跨叶子库调用链逐段查询，注明“此处跨库，调用链只到本库边界”。
10. 未登记路径若属 `harness.conf` 的 `COLD_PREFIXES`（如 `kernel-5.10/drivers/scsi`、
    `packages/modules/`），是设计上不建库，按规则 8 用 ripgrep，不算失败。

索引写入只在服务器本地盘；SMB 客户端用 no-watch/只读代理，本地盘项目可用 watcher。
同步与接入见 `docs/CODEGRAPH-PERIODIC-SYNC.md`、`docs/CODEGRAPH-SMB-CLIENTS.md`。

## 4. Feature 与规则加载

- 根 `AGENTS.md` 的 feature 段只是候选；只有路径和需求都属于该 feature 才读其
  `AGENTS.md`，无关任务不跑 drift/verify、不把 `INCOMPLETE` 噪声带进交付。
- `features/CURRENT_FEATURE` 不扩大修改范围；完成后清除或替换。
- 根 `CLAUDE.md`、当前 feature/方案文档同一会话只完整读一次；文件改动或上下文压缩后重读。
- 叶子入口只生成在已登记库根，不沿三层目录复制规则正文；从树内三级目录启动可向上
  找到根入口，复制到树外/隔离 workspace 才需另放轻量指针。

## 5. 修改、构建与测试

- 用户执行编译/打包/刷机；代理改源码/config，给精确目标、预期结果和验证命令，
  不擅自启动长构建。
- 修改前看目标文件 `git status`/diff，不覆盖用户未提交改动。
- 不改 `out/ rockdev/ IMAGE/ prebuilts/` 生成物；不把 `kernel/` 当真实内核源码。
- `system/sepolicy` 随整包验证；禁止单文件替换规避 freeze test。
- 改 `features/.harness/`、hooks、生成器或根规则后跑完整 `harness-doctor`；
  `--quick` 仅快速自检。普通业务源码不默认全库 doctor。
- 全量编译前先 `pre-build-check`；失败不得进入 build/handoff。
- harness 多目录改动先 `--dry-run`，再定向刷新；仅模板/入口结构变化才全量清理旧指针。

## 6. 设备安全

- Linux 服务器不连接设备、不安装/调用 adb。
- 设备命令必须显式指定序列号或 `ANDROID_SERIAL`；禁止取 `adb devices` 第一台。
- 禁止读 `/proc/iep`；禁止递归扫描 `/proc`、`/sys`、`/dev`。
- `logcat` 必须有界（`-d -t N`）；禁止无超时长命命令。
- 刷机/清数据/`fastboot flash|erase`/`adb sideload`/`pm clear` 必须有用户对该设备的明确授权。
- 应用层调试优先 `android-cli` skill；系统/刷机验收走 `flash-verify`；回退 adb 需说明原因。

## 7. 证据与完成

`done = 构建通过 + 产物身份一致 + 安装/部署成功 + 设备证据 + 文档落盘`；缺一项只能报未完成。
设备证据必须来自本轮产物，先证明产物身份再下结论。

`STATIC -> BUILD -> DEVICE -> FEATURE` 按需裁剪；阈值由人写入
`features/<feature>/assertions.tsv`，不得代码预置。`RESULT PASS` 才算通过；
`0` PASS、`1` 失败、`2` 参数/配置错、`3` 数据不可用或 SKIP。

验收脚本自动写 metrics；用 `harness-metrics report --days 28` 看 RESULT/INCOMPLETE、
cg-route 命中率与 ripgrep 占比趋势。数据只在 `.state/metrics/`，见 docs/METRICS.md。

## 8. 输出与协作

- 不编造调用关系、文件位置、构建或设备结果。
- 长输出先在脚本/日志收敛，对话只留结论、证据和未决风险。
- 跨会话交接先 `handoff show`；短任务结束写一条 handoff，不重复完整设计文档。
- 同症状连续三次不收敛必须换层排查，避免同层第 4 次微调。

## 9. 代码注释

所有在本项目工作的 agent 必须遵守。来源 `C:\Users\nt_DL\.claude\Comments_Policy.md`，
以下为全量正文（Windows 路径在 Linux 服务器不可达，故内联；本节为唯一准绳）。

写注释仅当满足以下**任一**条件：
1. **写为什么，不写是什么**：代码的意图或非显然约束无法从代码本身推断（例如绕过外部 bug 的
   workaround、解释魔数的业务规则、历史坑点）。
2. **导出 API 契约**：导出的函数/类型，其契约（前置条件、副作用、不变量）未被签名和类型系统
   完整表达。

其余一律**不写注释**——描述代码做什么、复述变量名、解释显然的控制流都不写。

形式：只写一行短句。不写多段 docstring，不写横幅式注释块。

优先级：本规则**覆盖**任何「注释密度/风格与周边代码保持一致」的隐含要求。若周边代码存在
「是什么」注释，不得照抄。本节是是否写注释的唯一事实源。
