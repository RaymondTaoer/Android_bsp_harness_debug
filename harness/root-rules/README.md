# 根规则快照

本目录是以下文件的**只读快照**，用于让 harness 独立仓能版本化根规则：

| 快照 | 源（唯一事实源） |
|---|---|
| `CLAUDE.md` | `<tree>/CLAUDE.md` |
| `AGENTS.md` | `<tree>/AGENTS.md` |
| `claude-settings.json` | `<tree>/.claude/settings.json` |
| `codex-config.toml` | `<tree>/.codex/config.toml` |

修改规则请改**源文件**，然后：

```bash
bash features/.harness/bin/sync-root-rules
bash features/.harness/bin/repo-git harness add features/.harness/root-rules
bash features/.harness/bin/repo-git harness commit -m "harness: sync root rules"
```

`sync-root-rules --check` 会报告漂移；`harness-doctor` 完整模式也会提示。
不要直接编辑本目录的快照。
