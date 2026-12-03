# 独立仓库管理规则

本树有三类版本库，边界必须分清：

| 仓库 | 位置 | 管什么 | 提交者 |
|---|---|---|---|
| AOSP 主仓 | 树根 `.git` | 源码本体 | 用户 |
| harness 仓 | `features/.git` | harness 工具/配置/规则/文档/feature 阈值 | 代理与用户 |
| debugdoc 仓 | `debugdoc/.git` | 调试过程、方案、评估、证据、PDF 资料 | 代理与用户 |

**共同纪律**

1. 三个仓互不代提交：改 harness 不碰 debugdoc，改 debugdoc 不碰 AOSP。
2. **AOSP 主仓**在 SMB 上禁止 `git commit/push/tag`、切分支或 `reset`；写操作
   在本地副本执行。
   **`features/`（harness）与 `debugdoc/` 两个独立仓允许在 Samba 端由
   Claude/Codex 提交**（用户已授权）。提交前先跑各自检查，并确认没有把
   AOSP 主仓改动夹带进来。两端不要同时写同一个仓；提交前先 `git status`
   确认没有锁文件冲突。
3. 提交前先看 `git status`，只暂存本次相关文件；不把用户未提交改动一起提交。
4. 不提交：密钥/凭据、设备私钥、`/proc` 转储、超大原始日志、临时缓存。
5. 一次提交一个主题；消息格式 `<type>(<scope>): <summary>`，
   type ∈ `feat|fix|docs|kb|evidence|chore|test`。
6. 提交后把结果写进 handoff/feature 文档；`RESULT` 行才是验收结论。

---

## harness 仓（`features/`）

- 初始化：`git -C features init`；当前分支 `main`。
- 入口：`bash features/.harness/bin/repo-git harness ...`（`harness-git` 是兼容别名）。
- 纳入范围与流程见 `features/README.md`。
- `.harness/.state/`、`__pycache__/`、`*.bak-*`、`_probe_tmp/`、`tmpcheck*/`
  已在 `features/.gitignore` 排除。
- 根 `CLAUDE.md` / `AGENTS.md` / `.claude/settings.json` /
  `.codex/config.toml` 不在仓工作树内，用 `sync-root-rules` 生成快照：
  ```bash
  bash features/.harness/bin/sync-root-rules           # 改根规则后
  bash features/.harness/bin/sync-root-rules --check   # 体检
  ```
  **根文件仍是唯一事实源**，不要编辑 `root-rules/` 快照。
- 改 harness 后至少跑：
  ```bash
  bash features/.harness/tests/smoke-harness.sh
  bash features/.harness/tests/test-smb-adapter.sh
  bash features/.harness/bin/harness-doctor
  ```
- 推荐提交粒度：一次能力/修复/文档批次；
  示例：`fix(codegraph): reject nested projectPath; add cg-audit`。

## debugdoc 仓（`debugdoc/`）

- 已经是独立仓（`master`），规则写在 `debugdoc/CLAUDE.md` 的 “Git 管理” 段。
- 每次排查/评估/方案落盘后提交；内容与 `index/` 同批提交，避免索引落后。
- 大文件（原理图、录音、trace）保持受控：单文件 >10MB 先压缩或移出，
  不把一次性原始日志加入仓库。
- 提交前在本仓根执行：
  ```bash
  git status
  git add <本次相关文件>          # 不要 git add -A 扫进无关改动
  git commit -m "docs(debug): ..."
  ```
- 需要跨会话交接时，可让 handoff 落在 debugdoc：
  ```bash
  HANDOFF_DIR=<tree>/debugdoc/handoff bash features/.harness/bin/handoff init <feature>
  ```
  这样接力卡随 debugdoc 一起提交、可跨机器复核。

---

## 常用检查

```bash
# harness 仓状态
bash features/.harness/bin/repo-git harness status
bash features/.harness/bin/repo-git harness log --oneline -5

# debugdoc 仓状态
bash features/.harness/bin/repo-git debugdoc status --short
bash features/.harness/bin/repo-git debugdoc log --oneline -5

# 根规则快照是否落后
bash features/.harness/bin/sync-root-rules --check
```
