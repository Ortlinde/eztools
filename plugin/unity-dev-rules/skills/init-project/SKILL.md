---
name: init-project
description: "Initialize the current project: pull rules and postmortem seed from my-cursor-rules, create CLAUDE.md template, update git exclude. Claude Code only."
disable-model-invocation: true
shell: powershell
---

# 初始化專案

本 skill 只能在 Claude Code 執行（需要 Claude Code 提供的 plugin 根目錄變數）；在其他工具中，請告知使用者改從 Claude Code 執行。

先問使用者一次：「這是團隊 repo 還是個人 repo？」

接著檢查專案目錄是否有 `.git`；若沒有，再問使用者一次：「這個專案使用哪種版本控制？(p4 / svn / none)」，並把答案以 `-Vcs <答案>` 傳入。若有 `.git`，不需詢問（腳本會自動設為 git）。

用 PowerShell 工具執行（個人 repo 時加上 `-Personal`；有詢問版本控制時加上 `-Vcs`）：

```
powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_PLUGIN_ROOT}/scripts/sync-rules.ps1" -Mode Init -ProjectDir "<current working directory>"
```

並回報輸出。

- 若錯誤訊息表示找不到 SyncDir：只問使用者一次 my-cursor-rules 的 clone 路徑（或建議執行 `git clone https://github.com/Ortlinde/my-cursor-rules <path>`），然後加上 `-SyncDir "<path>"` 重跑。

若有列出舊產物（legacy），告知使用者可用 `/pull-rules` 處理。
