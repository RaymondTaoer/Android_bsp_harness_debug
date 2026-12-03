# Android14_debug 上游同步报告

- **生成时间**：2026-12-03 18:30 (+08:00)
- **上游源**：`Y:\RK3562Android\features\.harness`（只读）
- **分支**：`Android14_debug`；本次与 `main` 同步推进（用户 12-03 裁决）
- **起点**：本分支落后 `main` 两批同步，且有 1 个未推送提交 `728a8cf`（本次一并推送）

## 1. 本次补齐内容

### 1.1 上游 12-03 新增框架文件（21 项，按裁决排除了项目快照）

- **CodeGraph 协调**：`cg-audit`、`cg-sync-changed`、`verify-codegraph-timer`、`cg-route.cmd`、`cg-assert.cmd`、`harness-doctor.cmd`
- **MCP 工具链**：`codegraph-smb-mcp`（只读适配器）、`codegraph-mcp-guard`、`install-windows-mcp.js` / `.ps1`
- **独立仓工具**：`repo-git`、`harness-git`、`sync-root-rules`（仅工具，快照不入库）
- **文档**：`CODEGRAPH-PERIODIC-SYNC.md`、`CODEGRAPH-SMB-CLIENTS.md`、`REPOS.md`、`token-reduction-strategy.md`、`device-guard-hook.md`
- **测试**：`smoke-harness.sh`、`test-smb-adapter.sh`（后者用 main 已验证的 Windows 兼容版）

### 1.2 补齐 main 已有、A14 缺的两批（9 项）

`bin/pre-build-check`、`bin/publish-scrub`、`bin/flash-verify`、`bin/handoff`、`bin/sync-skills`、
`bin/verify-build`、`skills/deploy-and-accept/SKILL.md`、`skills/flash-verify/SKILL.md`、
`skills/handoff/SKILL.md` —— 均以 RK3562 / main 现行版本为准。

### 1.3 吸收上游 12-03 差异（11 项直接更新）

`cg-assert`、`cg-build`、`cg-build-server`、`cg-ensure`、`cg-route`、`context-budget`、
`harness-doctor`、`sync-agent-rules`、`skills/codegraph-nav/SKILL.md`、
`templates/feature-AGENTS.md`、`templates/root-AGENTS.md`。

## 2. 手工合并与保留

| 路径 | 处置 |
|---|---|
| `harness/lib/common.sh` | 上游新函数（路由缓存、网络盘判定、`codegraph_to`、`route_for` 归一化）+ A14 本地 `canon_path()`（`/tmp` 收敛不能回退） |
| `harness/skills/debugdoc-kb/SKILL.md` | 保留落盘闸门三问与台账指引，吸收上游「发布前脱敏」段 |
| `harness/examples/codegraph-roots.rk3562.tsv` | 换成 36 叶子库生成数据，表头改为准确说明 |
| `docs/USAGE.md`、`docs/CODEGRAPH-SCALING.md` | A14 长版保留，仅追加「2026-12-03 新增入口」指针 |
| `bin/kb-init`、`kb/KB.md.template`、`kb/KB_PLAN.md.template`、`docs/KNOWLEDGE-BASE.md` | 有意分叉，保留本地 |
| `tests/test-harness.sh` | A14 本地重写版保留（118 用例） |

## 3. 按裁决不入库

`root-rules/` 5 项（树根规则快照）、`systemd/rk3562-codegraph-sync.*` 2 项（写死项目路径）、
`.smb-tree`、`.installed.tsv`、`.harness-version`、`.state/`、`bin/__pycache__/`；
`docs/kb/`、`debugdoc/` 与 KB 模板始终不入索引。

## 4. 验证

| 项 | 结果 |
|---|---|
| `node --check` | 3 个 JS 脚本通过 |
| `bash harness/tests/test-harness.sh --no-index` | `PASS=118 FAIL=0 SKIP=13` |
| `bash harness/tests/test-smb-adapter.sh` | `pass=12 fail=0`，`RESULT PASS` |
| 知识闸门 | 暂存区 / 提交树 `docs/kb|debugdoc|KB(_PLAN).md` 为空 |

详细说明见 `main` 同名报告与 `docs/CODEGRAPH-SMB-CLIENTS.md`、`docs/REPOS.md`。
