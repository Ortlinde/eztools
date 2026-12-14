---
name: push-rules
description: Push the current project rules and postmortem categories back to the my-cursor-rules repo (commit, rebase, push).
disable-model-invocation: true
shell: powershell
---

# 推送規則

用 PowerShell 工具執行：

```
powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_PLUGIN_ROOT}/scripts/sync-rules.ps1" -Mode Push -ProjectDir "<current working directory>"
```

並回報 commit 與 push 的結果（若無變更會顯示 nothing to push）。若失敗，只把錯誤訊息回報給使用者，不要自行執行 `rebase --skip`、`reset` 或 force push。

- 若錯誤訊息表示找不到 SyncDir：只問使用者一次 my-cursor-rules 的 clone 路徑（或建議執行 `git clone https://github.com/Ortlinde/my-cursor-rules <path>`），然後加上 `-SyncDir "<path>"` 重跑。
