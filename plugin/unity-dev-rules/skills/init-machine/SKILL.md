---
name: init-machine
description: "Set up this machine from the my-cursor-rules repo: global CLAUDE.md stub, rules, agents, and legacy cleanup. Claude Code only."
disable-model-invocation: true
shell: powershell
---

# 初始化本機

本 skill 只能在 Claude Code 執行（需要 Claude Code 提供的 plugin 根目錄變數）；在其他工具中，請告知使用者改從 Claude Code 執行。

用 PowerShell 工具執行：

```
powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_PLUGIN_ROOT}/scripts/sync-rules.ps1" -Mode Machine -ProjectDir "<current working directory>"
```

並回報輸出。

- 若錯誤訊息表示找不到 SyncDir：只問使用者一次 my-cursor-rules 的 clone 路徑（或建議執行 `git clone https://github.com/Ortlinde/my-cursor-rules <path>`），然後加上 `-SyncDir "<path>"` 重跑。
- 若結束碼為 2（DIFF）：用 `git diff --no-index` 顯示 `~/.claude/CLAUDE.md` 與 `<SyncDir>/global/claude-global.md` 的差異，詢問使用者是否採用 repo 版本；同意才加 `-Adopt` 重跑（若先前傳過 `-SyncDir`，重跑時要一併保留 `-SyncDir` 與 `-Adopt`）。
- 完成後提醒使用者重啟 Claude Code，並用 `/memory` 確認；檢查 `~\.claude\agents\` 內有 coder.md、code-reviewer.md、complexity-triage.md，並在新 session 請 Claude 列出可用的 subagents（三個都應出現）。
- 若輸出有 moved ... `.legacy-backup`（repo 已移除的 managed 規則或 agent），回報檔案清單。
