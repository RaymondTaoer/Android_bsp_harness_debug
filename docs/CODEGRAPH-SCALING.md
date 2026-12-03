# CodeGraph 分层建库（Scaling）

## 目标

单库 **≤512MB / ≤6,000 索引文件**（建议），**≤1024MB / ≤10,000**（硬红线）；
`codegraph query -l 1` < 8s，`explore` < 15s。体量是手段，查询延迟才是目的。

超红线时优先 **继续排除非目标源码或再切一层**，不要靠调大客户端超时掩盖。

## 为什么按边界切，而不是按文件数平均切

3GB 级库里 `edges` 关系边及其索引约占 38%，FTS 全文索引只占 4%：慢的是图遍历，
不是搜词。按高内聚边界切（驱动子系统、framework 子目录）能让跨库边消失，收益
远大于文件数平均分配。

## 改造前后（本树实测，2026-11-17）

| 旧一级库 | 体积 / 文件数 | 旧查询 |
|---|---|---|
| `kernel-5.10` | 4619MB / 49916 | query >45s 被 KILL，explore >50s |
| `frameworks` | 3195MB / 27783 | 25.6s |
| `packages` | 2927MB / 30086 | 30.3s |
| `hardware` | 787MB / 13914 | 7.4s |
| `system` | 243MB / 4402 | 4.6s |

分层后（2026-12-03 实测）：36 个叶子库，query 0.18–0.76s，explore 0.4–4.7s
（服务器本地 ext4）。`drivers/net` 1160MB 是唯一超硬红线的库，已登记为
`harness.conf:CG_SIZE_EXCEPTIONS` 的已知例外；若 SMB 端 explore 超时，优先按
`wireless/rockchip_wlan` 与其余部分再切。

## 当前结构

- 叶子库清单唯一事实源：`features/harness.conf` 的 `ROOTS`；
- 路由表由 `cg-roots sync` 生成：`features/.harness/codegraph-roots.tsv`；
- `projectPath` = `cg-route` 命中的**最长前缀目录**，且必须是叶子库根本身；
- 子目录/嵌套 `.codegraph` 会被适配器拒绝（旧版残留索引极易造成“查不到”）；
- 冷区不建库，走 ripgrep：kernel 其余 drivers、`arch/*` 非 arm64、
  `frameworks/base` 其余、非目标厂商 hardware、`external/prebuilts/cts/art` 等。

## 排除策略

`cg-exclude` 按根实况生成每库 `codegraph.json`：

- 目录名候选：`out build gen prebuilts tests docs ...`；
- 文件模式：`*.o *.a *.so *.ko *.dtb *.min.js *.pb.cc ...`；
- `EXTRA_EXCLUDE`：按根过滤，例如 `arch/x86/**` 仅对 u-boot 生效、
  `drm/amd/**` 仅对 `drivers/gpu` 生效、`wireless/<非目标厂商>/**` 仅对
  `drivers/net` 生效。

`.dts/.dtsi/.xml/.mk/.bp/.aidl/.sh/.json` 及字符串/宏搜索一律 ripgrep，不建库。

## 新增或切分一个库

```bash
# 1. 量体：目标目录的 .c/.h/.S 数量与已有库大小
find <dir> -type f \( -name '*.c' -o -name '*.h' -o -name '*.S' \) | wc -l

# 2. 改 features/harness.conf:ROOTS（必要时补 EXTRA_EXCLUDE）
# 3. 重新生成路由表并逐库生成排除项
bash features/.harness/bin/cg-roots sync
bash features/.harness/bin/cg-exclude --prune-stale

# 4. 服务器本地盘建库/同步（不要跨 SMB）
bash features/.harness/bin/cg-build-server --only <root>

# 5. 验收体量与延迟
bash features/.harness/bin/cg-bench <root>

# 6. 边界体检
bash features/.harness/bin/cg-audit
```

改完 `ROOTS` 必须重跑 `cg-roots sync`；`sync-agent-rules --dry-run` 应显示
0 个需更新（叶子入口不内嵌库清单）。

## SMB / 双主机

- 索引只在服务器本地盘建；Windows 的 `Y:/Z:` 只读查询，使用
  `codegraph-mcp-guard`（SMB 树→只读适配器）。
- 共享树必须保留 `features/.harness/.smb-tree` 标记；没有它 guard 会按本地盘
  处理并启用可写 serve。
- 查询不写索引内容（实测 db/wal sha256 不变），但 SQLite WAL 读协调会刷新
  `-shm` mtime，因此共享目录需可写。
- 定期增量同步见 `CODEGRAPH-PERIODIC-SYNC.md`（systemd timer，周一至周六
  08:00–21:00 每小时）。
