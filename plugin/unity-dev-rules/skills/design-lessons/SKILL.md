---
name: design-lessons
description: "Style and design lessons learned from real issues in Unity/C# code. Use when designing, refactoring, naming, placing responsibilities, adding validation, logging or tests, diagnosing problems, or optimizing performance; complements coding-standards."
---

# Design Lessons

Style and design lessons distilled from real issues. These are not bug or safety patterns: those live in the postmortem database. Hard rules live in the `my-base-rules` / `my-csharp-rules` rule files. Each entry is one guideline plus the reason behind it.

## Naming & Constants

- **Replace magic numbers and strings with named constants, enums, or config.** Scattered literals hide intent and must be edited in many places.
- **When renaming one of two overlapping vocabularies, decide each comment/string site by the symbol it describes, not by the word it contains.** Token-based sweeps rewrite text about the other family and leave docs contradicting correct code; grep the untouched family before and after and require an empty diff, and have the reviewer re-derive each site's referent independently of the plan.
- **Do not write comments that restate what the code says.** If a comment explains WHAT, rename or extract a method instead; keep comments for WHY (and never comment values that come from config).

## Responsibility Placement

- **Break circular dependencies with interfaces, events, or dependency injection.** Bidirectional references cause compile/runtime coupling problems.
- Singleton abuse: see the `coding-standards` skill (architecture patterns); do not restate here.
- Single Responsibility: see the `coding-standards` skill (SOLID / architecture patterns); do not restate here.
- **新增資料管線或間接層之前，先查框架層與姊妹系統是否已有同能力的元件。** 只看目標子系統會讓人自造已存在的機制，規劃成本在確認既有能力時歸零。

## Validation & Data Formats

- **資料 JSON 的 `version` 欄位僅供資訊，reader 不得以精確相等比對做為 gate。** 沒有實作 per-version 遷移時，相等比對只會把資料版號與程式碼常數綁死，升版即全面失效；只有真的實作遷移時才依 version 分支。Writer 端可繼續戳印目前版本號；純讀取端沒有 writer 使用的 `CurrentVersion` 常數應一併移除，避免日後又加回相等 gate。

## Logging

- **Choose the log level per call site from the contract: expected-by-design occurrences log Info, invariant violations log Warn/Error.** Warning on expected events becomes background noise and hides real regressions; pass the distinguishing context (bool/enum) into the shared write path so the level is decided with it.

## Refactoring / Moving Code

- **Re-read the target file immediately before implementing against an older plan.** A parallel author may have landed overlapping members; reconcile (delegate to the existing member) or record a reconciliation follow-up instead of adding a second, subtly divergent implementation; never silently refactor a parallel author's code -- surface the duplication to its owner.
- **Before adding to a shared helper or validation gate, grep the folder for inline copies of the same logic, and centralize them in the same change.** Adding a caller-specific helper beside a shared utility leaves the duplication in place; type the API by generic parameter rather than by caller name, and delete the private copies. Before adding a consumer, check whether upstream already provides the validated result; the detection cue is the same validation expression appearing in 2+ places.

## Testing

- **When a test simulates a producer driving a consumer, derive every emitted sample from one monotonic tick/index counter.** Per-segment indexing can emit two samples with the same cumulative value, causing false failures from the test model rather than the code under test; verify algebraically (e.g. cumulative == index / ticksPerUnit).

## Diagnosis

- **靜態資產分析（prefab YAML、序列化欄位快照）只能產生假設；提出診斷前，先檢查它是否與所有既有觀察相容，有矛盾先解釋再採納。** 靜態內容看不到 runtime 動態註冊，且子代理（subagent）看不到對話中的實測歷史，其結論不可自動視為與已知事實相容。診斷順序：列出全部觀察 -> 產生假設 -> 檢查假設是否解釋全部觀察。

## Performance

- **Avoid boxing value types: use generic collections and avoid `object` parameters.** Each box is a GC allocation.
- **Build strings in loops with `StringBuilder`, and join collections with `string.Join`.** Strings are immutable, so each `+` allocates a new string.
- **Never call `FindObjectOfType` / `Find` in `Update`; cache the reference in `Awake`/`Start`.** The search runs every frame.
- GetComponent overuse: see the `coding-standards` skill (Unity Specifics: cache `GetComponent` and other expensive calls); do not restate here.
