---
name: handoff
description: 跨会话接力卡。用于新会话开始要接续上一次调查、长 bug hunt 收尾、上下文即将耗尽、给子代理写 brief，以及需要把「做了什么/怎么验证/改了哪些文件/当前阻塞/下一步/实验设计」固定成可复核文件的场合。不适用于判定验收结果（那是 verify-<feature>.sh 的职责）。
---

# handoff：跨会话接力

## 何时用

- **新会话第一件事**：项目里有 `features/<feature>/` 上下文时，先 `handoff show <feature>`；
- 一轮调查结束、上下文快满、或要换模型/换人继续 → `handoff new`；
- 要给子代理派活 → 把 `handoff show` 的输出直接当 brief 的一部分；
- 需要回溯"当时为什么走了这条错路" → `handoff show <feature> --all` 看归档。

## 两端接力（服务器 ↔ Windows，2026-11-23）

本树被两端共享同一份文件。跨主机交接按租约执行：
1. **服务器**：`handoff new` 写卡——改动文件、产物路径（树内相对路径）、Windows 侧要执行的验证命令、期望结果；
2. **Windows**：先 `bash features/.harness/bin/harness-lease claim device --ttl 120 --note "<feature>"`，跑 `flash-verify` 与设备验证，把实测结果回填同一张卡，再 `release`；
3. 卡片与产物一律用**树内相对路径**，不要写 `Y:\` 或 `/home/...`（另一端的路径命名空间不同）。

## 为什么必须有

AOSP 规模的长调查会积累失败假设、半读的文件、成堆调试日志，直到上下文被噪声淹没。
固定形状的接力卡只把**还成立的事实**带过去，新会话不用重新探索，
而且新会话对旧假设没有执念，往往正是它发现之前走错了方向。

**不要用 `/compact` 代替落文件**：compaction 要先读全量上下文才产出摘要，
且专丢失败假设与命令输出——恰恰是调试里最贵的部分。落文件是单向成本。

## 命令

```bash
# 新会话开始
bash features/.harness/bin/handoff show <feature>

# 一轮收尾（三段 HUMAN 必须显式给；改码上机/全量编译前另填实验设计）
bash features/.harness/bin/handoff new <feature> \
  --note '定位到 4G_PWRON 与 4G_RST 被接插件符号误并，已改 cg-slice 锚点校验' \
  --blocker '无' \
  --next '跑 features/<feature>/verify-<feature>.sh 看 STATIC 段；若 SKIP 先 sync 库' \
  --hypothesis '接插件符号误并导致复位被拉低' \
  --variable '仅拆开 4G_PWRON / 4G_RST 符号' \
  --falsifier '拆开后 4G 仍无法注册，则否定符号误并假设' \
  --refute-n 1 --budget 5

# 中途只刷新自动段（不动人工段）
bash features/.harness/bin/handoff capture <feature>

# 收尾自检（实验设计未填只 WARN；要强制用 --require-experiment）
bash features/.harness/bin/handoff check <feature>
```

首次使用先 `handoff init <feature>`；`features/<feature>` 不存在时会自动创建最小目录
（完整 feature 上下文另跑 `prepare-feature`）。`handoff list` 看哪些 feature 有接力卡。

> 不要把 handoff 命令接在 `| tail` / `| head` 后面：管道会把非 0 退出码变成 0，
> 失败会被当成成功（2026-11/12 实测）。需要截断时先重定向到文件，或加 `set -o pipefail`。

全量编译前先 `bash features/.harness/bin/pre-build-check`（见该脚本头注释）。

## 五段 + 实验设计

| 段 | 谁填 | 含义 |
|---|---|---|
| 1. 做了什么 | **HUMAN** | 一轮的目的与结果，一句话 |
| 2. 怎么验证的 | AUTO | 只列证据产物路径 + mtime + `RESULT` 行，**不重述结论** |
| 3. 改了哪些文件 | AUTO | 按 `repos.tsv` 的根分别列 git 状态 |
| 4. 当前阻塞 | **HUMAN** | 现象 + 复现命令 + 已排除的假设；没有就写「无」 |
| 5. 下一步 | **HUMAN** | 具体动作 + 文件路径 + 判定标准 |
| 6. 实验设计 | **HUMAN** | **假设 / 变量 / 证伪 / 反驳计数 / 反驳预算 / 换层状态**——改码进入全量编译或上机前必填 |

`handoff capture` 只替换 AUTO 段，HUMAN 段逐字保留；`handoff new` 把上一份
归档成 `handoff-NNN.md` 再建新的，编号不复用。

### 实验设计字段（单变量 + 可证伪 + 反驳预算）

| 字段 | 要求 |
|---|---|
| 假设 | 可证伪的一句：什么坏了、为何本改动能解释 |
| 变量 | **本轮只动的一个东西**；多于一个先拆开 |
| 证伪 | 先写死「什么结果出现即否定本假设」，再动手 |
| 反驳计数 | 本症状第 N 次被推翻；**N≥3 必须换层再搜**，禁止同层第 4 次微调 |
| 反驳预算 | 轻 hunt=5 / 重 hunt=15（与会话 ≤2h 预算并行记账）；**超预算只交「已排除清单」**，不再硬撑 |
| 换层状态 | N≥3 时强制换层：驱动 → DT/时钟/电源域 → 加载顺序/overlay → 供电/硬件；本层结论只写「已排除」 |

## 纪律（必须遵守）

1. **HUMAN 三段必须显式给**。脚本不会替你写结论；留 `TODO` 时 `handoff check`
   返回 `RESULT INCOMPLETE`。写不出下一步就如实写「未定」，不要用「继续排查」这种空话。
2. **AUTO 段只是指针**：`clean` 只代表该根本次 `git status` 无输出，
   **不代表验证通过**；`采集超时`/`采集失败` 一律显示「状态未知」，不能当成干净。
   工具刻意不做全树扫描（Samba 上 `git status` 实测 >200s 会挂死）。
3. **handoff 不是验收报告**。结论以四段证据 STATIC→BUILD→DEVICE→FEATURE 和
   `verify-<feature>.sh` 的 `RESULT` 行为准；`--demo` 产物、未跑的脚本、
   只存在于对话里的输出都不算证据。
4. **收尾前跑 `check`**，`INCOMPLETE` 就补齐，别把空壳留给下一个会话。
5. **位置默认 `features/<feature>/handoff/`，常被 `.gitignore` 忽略**——`init` 会
   如实报告。需要跨人/跨机器接力时设 `HANDOFF_DIR` 指向一个**未被忽略**的
   独立仓内路径（例如 `debugdoc/handoff`）。别假装它会被版本控制带走。
6. 一份 handoff 只描述一轮；不要在同一份里追加流水账，用 `new` 开新的。
7. **实验设计未填不挡 check（默认 WARN）**，但改码进入全量编译或上机验证前必须填全；
   需要硬门禁时用 `handoff check --require-experiment` 或 `HANDOFF_REQUIRE_EXPERIMENT=1`。
8. **反驳预算与换层**：`--refute-n`≥3 时 `check` 强制要求换层状态已记录；
   反驳计数超 `--budget` 时 `check` 警告「只交已排除清单」。结论里**没有验证过的
   改动不得写成「已修复」**——空输出/超时/查询失败一律标 FAIL 或 INCOMPLETE。
9. **接力卡外发前脱敏**：handoff 发给外部/贴 issue 前跑
   `bash features/.harness/bin/publish-scrub <handoff 文件>`（校准值、序列号、内网
   主机名不外发；详见 debugdoc-kb skill「对外发布前脱敏」）。

## 与四段证据的关系

| | handoff | verify-<feature>.sh |
|---|---|---|
| 回答 | "上次做到哪、接着做什么" | "这次改动能不能验收" |
| 结论 | 不下结论，只给指针 | `PASS` / `FAIL` / `INCOMPLETE` |
| 谁写阈值 | 不涉及 | **必须由人写** `assertions.tsv` |

两者不互相替代：handoff 里写「验证通过」是无效的，必须指向 verify 的输出。
