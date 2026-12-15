---
name: pull-rules
description: "Pull the latest rules and postmortem categories (3-way, local edits backed up) plus postmortem seed from the my-cursor-rules repo into the current project. Claude Code only."
disable-model-invocation: true
shell: powershell
---

# 拉取規則

本 skill 只能在 Claude Code 執行（需要 Claude Code 提供的 plugin 根目錄變數）；在其他工具中，請告知使用者改從 Claude Code 執行。

用 PowerShell 工具執行：

```
powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_PLUGIN_ROOT}/scripts/sync-rules.ps1" -Mode Pull -ProjectDir "<current working directory>"
```

並回報輸出。

- 若錯誤訊息表示找不到 SyncDir：只問使用者一次 my-cursor-rules 的 clone 路徑（或建議執行 `git clone https://github.com/Ortlinde/my-cursor-rules <path>`），然後加上 `-SyncDir "<path>"` 重跑。

若有列出舊產物（legacy），只問使用者一次是否要移到備份；同意才加上 `-RemoveLegacy` 重跑。

- 上游已刪除且本地未修改的檔案會自動移到 `.cursor/.legacy-backup/<stamp>/`，直接回報即可。
- 若出現 `removed upstream but edited locally, kept`，列出檔案並請使用者決定刪除或推回。
- 若出現備份警告，告知備份位置並建議下次先 /push-rules。
