---
name: push-rules
description: "Push the current project rules and postmortem categories back to the my-cursor-rules repo (commit, rebase, push). Claude Code only."
disable-model-invocation: true
shell: powershell
---

# 推送規則

本 skill 只能在 Claude Code 執行（需要 Claude Code 提供的 plugin 根目錄變數）；在其他工具中，請告知使用者改從 Claude Code 執行。

用 PowerShell 工具執行：

```
powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_PLUGIN_ROOT}/scripts/sync-rules.ps1" -Mode Push -ProjectDir "<current working directory>"
```

並回報 commit 與 push 的結果（若無變更會顯示 nothing to push）。若失敗，只把錯誤訊息回報給使用者，不要自行執行 `rebase --skip`、`reset` 或 force push。

- 若錯誤訊息表示找不到 SyncDir：只問使用者一次 my-cursor-rules 的 clone 路徑（或建議執行 `git clone https://github.com/Ortlinde/my-cursor-rules <path>`），然後加上 `-SyncDir "<path>"` 重跑。
- 若結束碼為 3（CONFLICT）：表示有檔案在 repo 端也被改過而被略過（其餘安全的檔案已 commit 並 push）。向使用者回報並列出這些檔案，說明解法：先執行 `/pull-rules`（本地版本會備份到 `.cursor/.rules-backup/<時間戳>/`），從備份合併內容，再重新 `/push-rules`。不要強制覆蓋或 force push。
