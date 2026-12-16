---
name: codegraph-nav
description: 在一棵树被切成多个隔离 codegraph 库的 BSP/Android 源码里定位与检索代码。用于"这个符号在哪、谁调用它、改动影响面多大"这类结构性问题，以及需要判断该用哪个子库、该不该回退 ripgrep 的场景。
---

# codegraph 检索与路由

## 适用范围

- 目标文件位于**已安装 harness 的源码树**之下的**代码检索、调用链、引用、影响面**分析；
- 树的库清单不写死，**永远以路由表为准**：

  ```bash
  bash features/.harness/bin/cg-route --list    # 已登记的库 + 库路径
  ```

- **库可以是 L2/L3 子目录**：大体量目录按耦合边界切成多个小库。`projectPath`
  不是"一级顶层目录"，而是 `cg-route` 命中的**最长前缀目录**。传一级目录时
  codegraph 会**静默返回"请用内置工具"提示、不报错** —— 这是最隐蔽的一类
  "查不到"。
- **projectPath 必须恰好等于叶子库根**：`kernel-5.10/drivers/media/i2c` 这类
  子目录即使自带 `.codegraph` 也会被适配器拒绝（多为旧版残留索引）。适配器
  会返回正确根路径，照抄即可。`cg-audit` 负责发现游离/嵌套库。
- **语言不限于 C/Java**：codegraph 支持 kotlin（`.kt`/`.kts`）、rust（`.rs`）、python、go、csharp、swift、dart、scala、php、ruby 等，但**是否可查取决于该库索引里是否真有这门语言**。判定方法：

  ```bash
  bash features/.harness/bin/cg-assert langs <root>   # 实测语言分布（同时是完整性探针）
  ```

  文件语言在该库输出里 → 可用 codegraph；不在 → ripgrep。

- 不适用于：`.aidl` / `.hidl` / `.dts` / `.dtsi` / `.bp` / `.mk` / `.xml` / `.json` / `.sh` 的查询，也不适用于被 `codegraph.json` 排除的目录（`out/` `build/` `tests/` `gen/` 等）—— 这些一律 ripgrep。

## 第一步：确定归属库（不要凭记忆）

根 `AGENTS.md` 里**不应内嵌库清单**：库会随 `harness.conf` 变化，写死就过期。
用 `bash features/.harness/bin/context-budget` 检查常驻体积与这条反模式；
需要瘦身时用 `agents-slim --dry-run` 生成候选（不覆盖原件）。

```bash
bash features/.harness/bin/cg-route <任意文件或目录>
```

输出含：归属库、`mcp_server`、`mcp_arg`、`mcp_tools`、`cli`、`db_status`。

- 库清单由 `features/harness.conf` 的 `ROOTS` 决定，由 `cg-roots sync` 生成路由表；
- 别名行（`ALIASES`，如 `kernel=kernel-<ver>`）只做路由，不额外建库；
- 树根本身不归属任何库，`cg-route` 会拒绝；
- **同名子目录按最长前缀匹配，勿凭目录名猜**：例如顶层 `packages/` 与
  `frameworks/base/packages/`、以及切成子库后的 `frameworks/base/core` 与
  `frameworks/base/services`，判据永远是 `cg-route` 的输出。

> **已核实（codegraph 1.6.7）**：MCP 默认只暴露 `codegraph_explore`
> （上游 `DEFAULT_MCP_TOOLS = {explore}`）。没有 `codegraph_callers` 等 7 个
> MCP 工具；它们用 CLI：
> `codegraph query|node|callers|callees|impact|files|status -p <projectPath> ...`
> （`status` 用位置参数，不是 `-p`）。若确实需要更多 MCP 工具，服务器需显式设
> `CODEGRAPH_MCP_TOOLS=explore,search,node,...`，并同步更新本文件。
> 选根靠**参数 `projectPath`**，不存在 `mcp__codegraph_<根>` 这类按根拆分的
> server，也不存在 `--root` 参数。

## 第二步：查询

| 目的 | 命令 |
|---|---|
| 一次拿到符号源码 + 调用路径 | `codegraph explore -p <projectPath> "<符号或自然语言>"` |
| 精确符号查找 | `codegraph query -p <projectPath> -l 20 "<符号>"` |
| 单符号源码 + 上下游 | `codegraph node -p <projectPath> "<符号>"` |
| 谁调用它 | `codegraph callers -p <projectPath> "<符号>"` |
| 改动影响面 | `codegraph impact -p <projectPath> "<符号>"` |

参数纪律（三端不一样，**不要混**）：

- CLI：`codegraph explore -p <projectPath> "<query>"`
- MCP：`codegraph_explore({ query: "<query>", projectPath: "<cg-route 命中的目录绝对路径>" })`
- SSE / HTTP 客户端：`projectPath=<cg-route 命中的目录绝对路径>`

`--root` **不是** codegraph MCP 的参数；MCP 侧一律用 `projectPath`。

## 第三步：先验库的新鲜度与体量

```bash
bash features/.harness/bin/cg-assert fresh <root>  # 单库新鲜度（首选，秒级）
bash features/.harness/bin/cg-bench <root>         # 单库 db 大小 + query 延迟 + 达标判定
bash features/.harness/bin/cg-audit                # 游离/嵌套库、SMB 写入证据、体量（秒级）
```

`cg-assert env --probe` 现在要对 36+ 个库逐串行探测（每库 45s），已不适合日常；
只在明确需要全库连通性时用，并优先 `cg-assert fresh`。

- **体量阈值**：单库 `≤0.5 GB / ≤6,000 索引文件`（硬红线 1 GB / 10,000），
  `query -l 1 < 8s`、`explore < 15s`。超红线 → 继续排除或再切一层，
  **不要靠调大客户端超时掩盖**。
- **慢的不是搜词，是图遍历**：大库里 `edges` 关系边及其索引约占 38%，
  FTS 全文索引只占约 4%。所以按高内聚边界切库（跨库边会消失）比按文件数平均切有效。
- `STALE` / `MISSING` / `UNKNOWN` / `CORRUPT` / `ERROR` / `TIMEOUT` → 静态结论
  **一律标为"环境未就绪"**，不得当作事实；
- **超时可能伪装成"查不到"**：codegraph 的查询池有 45s 软超时，超时返回
  **SUCCESS 形状的「busy, retry」提示而非报错**。收到这类文本要判为
  `INCOMPLETE`（环境未就绪），不能当"符号不存在"；
- `codegraph status` 在 GB 级库上可能 >2 分钟，**禁止**在会话或 hook 里调用；
- 库只反映"上次索引时的状态"：最近改动过的文件必须用 `read` 复核；
- **网络盘（SMB / 映射盘）上 codegraph 极慢**：`query` / `files` 单根可能 >90s。
  harness 已加超时（`CG_PROBE_TIMEOUT` 默认 45s、`CG_FILES_TIMEOUT` 默认 90s），
  超时记 `TIMEOUT`（环境未就绪），**不谎报 CORRUPT**。查大库前先想清楚是否值得；
- **绝不要用 `taskkill /IM node.exe` 清理残留进程** —— 会连带杀掉调用方自身的 node 进程
  （MCP 服务与主进程）。需要回收时按 PID 用 `taskkill /F /T /PID <pid>`；
- 大应用目录（Settings / Dialer / IMS 之类）符号集很大，**先 `query` 精确定位再 `explore`**，避免噪声淹没结论。

## 读源码：用 `cg-slice`，不要 Read 整个文件

找到符号之后，下一步是读它的实现。AOSP 里 `ActivityManagerService.java`、
`View.java` 动辄 2~3 万行，为看一个方法就整文件 Read 是最常见的 token 浪费。
统一走 `features/.harness/bin/cg-slice`：

```bash
# 知道符号名 → 索引给精确起止行（还能拿 kind / signature / qualifiedName）
bash features/.harness/bin/cg-slice --file frameworks/base/Foo.java --symbol onCreate
bash features/.harness/bin/cg-slice frameworks/base/Foo.java#onCreate          # 简写

# 日志/报错里给了 file:line → 直接切那一带，不依赖索引
bash features/.harness/bin/cg-slice frameworks/base/Foo.java:128 --context 2

# 不知道名字 → 先只列符号地图，别读正文
bash features/.harness/bin/cg-slice --file frameworks/base/Foo.java --map
```

输出头部必读四项：

| 字段 | 含义 |
|---|---|
| `anchor=exact` | 索引行号与磁盘内容对得上，边界可信 |
| `anchor=shifted(N)` | 源文件动过但没 sync，已按符号名平移 N 行；**影响面判断前仍要 sync** |
| `anchor=heuristic` | 无索引，边界是 grep + 括号配对推的，**不能据此判断函数体完整性** |
| `file_vs_db=file_newer` | 源文件比索引新；`db_status` 只看 commit，看不出"改了没提交" |

**索引过期不许静默切错**：`--symbol` 会校验索引给的 `startLine` 那一行是否真的
含符号名，±8 行内重定位；找不到就返回 `RESULT INCOMPLETE` 并提示
`cg-build --sync-only`。遇到这个结论，改用 `--line` 按日志行号切，或先 sync，
不要拿旧行号的内容当证据。

`--map` 没有索引时一律 `INCOMPLETE`，不会拿 grep 结果冒充符号表。

## 回退条件（满足任一即改用 ripgrep）

1. 文件语言不在该库 `cg-assert langs <root>` 的输出里（**不要**用固定扩展名白名单代替实测）；
2. 路径命中被 `codegraph.json` 排除的目录（`out/ build/ gen/ tests/ vts/ samples/` 等）；
3. 输出 `parse produced no symbols` 或工具报错；
4. `codegraph query` 无结果，但你知道符号刚新增（索引未同步）；
5. 库状态 `stale` / `missing`，或 `cg-assert langs` 返回 3（库缺失或 `database disk image is malformed`）；
6. `cg-bench` 判 `TIMEOUT` / `OVERSIZE` / `SLOW`，或 MCP 返回 busy/retry 提示；
7. SMB 适配器报 `projectPath must be the leaf-library root`：说明传了子目录/嵌套库，
   改用报错里给出的根；报 `route table missing` 时先让服务器跑 `cg-roots sync`；
8. `cg-route` 报未登记且提示属冷区（`harness.conf` 的 `COLD_PREFIXES`，如
   `kernel-5.10/drivers/scsi`、`packages/modules/`）：设计上不建库，直接用 ripgrep，
   这不是 harness 故障。

回退时明确说一句：「codegraph 解析失败/未同步，切换 ripgrep 检索」。

## Windows / Samba 只读边界

- 在 Windows 上，**workspace 应开在树根** `Y:\RK3562Android`；叶子目录只作为
  `projectPath`。Claude/Codex 的 `.claude/settings.json`、`.mcp.json`、
  `.codex/config.toml` 按 workspace 作用域加载，不会从叶子目录向上继承。
- Windows 全局 MCP 必须走 `features/.harness/bin/codegraph-mcp-guard`
  （安装脚本 `install-windows-mcp.ps1`）。它在 SMB 树内自动切到只读适配器，
  在 Windows 本地盘项目仍用正常 `serve --mcp`。
- 只读适配器只做查询：不 `init` / `sync` / `index`，不启动 watcher。实测一次
  explore 前后 `codegraph.db` 与 `-wal` 的 sha256 不变；仅 SQLite 读协调会刷新
  `-shm` 的 mtime，因此共享目录需可写，但**不会写索引**。
- 发现 `.codegraph/daemon.log` 出现 `File watcher active for Y:\...` 就是违规写入，
  跑 `cg-audit` 定位；不要用 `taskkill /IM node.exe` 清理。

## 输出规范

1. 每次结论前声明：`归属库：<root>，使用 codegraph MCP（projectPath=<root>）`；
2. 跨库链路**逐段切换 `projectPath`**，禁止用一个库查另一个库的符号，
   并说明"此处跨库，调用链只到本库边界"；
3. `impact` 只在**同一个库内**跨文件；跨库影响面由 `cg-assert impact` 配合 `repos.tsv` 判定；
4. 无结果如实说明，禁止编造调用关系。

## 与守卫的配合

改源码前：

```bash
bash features/.harness/bin/check-drift <feature>
bash features/.harness/bin/cg-assert impact <root> "<符号>" features/<feature>/repos.tsv
```

第二行返回 `out-of-scope` 表示改动影响到了 `repos.tsv` 之外的库 —— 先停下来确认范围，再动手。
