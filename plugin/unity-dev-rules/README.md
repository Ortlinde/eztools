# unity-dev-rules

A Claude Code plugin that provides Unity coding skills and four entry skills for syncing the `my-cursor-rules` repo. It no longer copies anything into `~/.claude` on session start.

Install: `/plugin install unity-dev-rules@ortlinde-tools`

## Entry Skills (manual only)

| Skill | Purpose |
|-------|---------|
| `/init-machine` | One-time machine setup: global `CLAUDE.md` stub, rules, agents, legacy cleanup (including moving old `~/.agents/skills` mirror copies to the legacy backup). |
| `/init-project` | Pull rules + postmortem seed into the current project and create the `CLAUDE.md` / `CLAUDE.local.md` template. |
| `/pull-rules` | Pull the latest rules into the current project (rules and postmortem categories use the 3-way sync; other postmortem content is seed-only). |
| `/push-rules` | Push project rules and postmortem categories back to the rules repo. |

The four entry skills run only in Claude Code (they need `${CLAUDE_PLUGIN_ROOT}`; Cursor does not substitute it). All four run `scripts/sync-rules.ps1` (Windows PowerShell 5.1). The rules repo location comes from `-SyncDir`, `$env:RULES_SYNC_DIR`, or `syncDir:` in `~/.claude/MEMORY.md`.

Sync behavior:

- Every Pull/Machine run first does `git pull --ff-only` on the rules clone (warns and uses the local clone if that fails). It throws if the clone is mid-rebase/merge or has unmerged files, so conflict markers are never copied.
- Rules are synced with a hash-based 3-way state stored in `<project>/.cursor/.rules-sync.json` (sha256 of the content last pulled; `.cursor/` is already git-excluded for team repos). `/pull-rules` overwrites a rule only if it was not edited locally; locally edited files are backed up to `.cursor/.rules-backup/<timestamp>/` before being replaced, with a warning (run `/push-rules` before `/pull-rules` next time).
- Postmortem `categories/*.md` use the same 3-way logic as rules (state keys are `postmortem/categories/<file>`). `README.md` and `changelists/` stay seed-only (added if missing, never overwritten); `project-specific/` is never touched.
- `/push-rules` pushes only repo-tracked rules and category files edited since the last pull. If the repo copy also changed (or there is no baseline), it reports CONFLICT and skips that file; everything else is still committed and pushed, then the script prints a CONFLICT summary and exits with code 3. To resolve: run `/pull-rules` (your version is backed up), merge from the backup, then `/push-rules` again. New files (rules or categories) are not pushed; add them directly in the rules clone. Project-only files never leak. Unpushed local commits in the rules clone are retried.
- Pruning: `/pull-rules` moves files that were removed from the repo to `.cursor/.legacy-backup/<timestamp>/` when the local copy is unmodified (state entry dropped); locally modified ones are kept with a warning. `/init-machine` moves `~/.claude/rules/*.md` and `~/.claude/agents/*.md` that carry the managed marker but have no source in the repo to `~/.claude/.legacy-backup/<timestamp>/`; unmarked files are never touched. `-Preview` prints these actions and writes nothing; it skips the `git pull`, so it shows the current local clone. Pruning is skipped with a warning when the repo has no sources for that area.
- A SyncDir path containing whitespace is rejected (the `@import` in the CLAUDE.md stub would break).

Exit codes: 0 ok, 1 error, 2 CLAUDE.md differs (Machine, needs `-Adopt`), 3 push finished with CONFLICT files. Exit 1 (git failure) takes precedence over 3.

## Knowledge Skills

| Skill | Purpose |
|-------|---------|
| `coding-standards` | Unity naming conventions, file structure, SOLID principles, and formatting rules. Invoke before writing or reviewing any code. |
| `design-lessons` | Style and design lessons learned from real issues (naming, responsibility placement, validation, logging, refactoring, testing, diagnosis, performance). Complements `coding-standards`. |
| `deliberate-development` | Three-phase protocol (Understand -> Design -> Implement) for new features and architectural changes. |
| `self-review` | Pointer to the review checklist and Self-Analysis Report templates. Thin wrapper that runs the `code-reviewer` agent. Trigger after code modifications over 50 lines or refactoring. |
| `sharelogger-usage` | Replaces Debug.Log / Console.WriteLine with ShareLogger.Instance calls. Trigger whenever logging code is added or modified. |

## Cursor / Codex

Cursor imports the plugin's knowledge skills directly from the Claude Code plugin cache; nothing is mirrored to `~/.agents/skills`. Codex is not supported for these skills.

## Upgrading

On upgrade to 2.0.1, `/init-machine` moves copies previously mirrored into `~/.agents/skills` (dirs containing `.managed-by-my-cursor-rules`) to `~/.claude/.legacy-backup/<timestamp>/agents-skills/`. Unmarked dirs are never touched.

### 2.4.0

`/init-project` now fills `Ownership` (`team` or `personal`, from the team/personal answer) and `Version control` (`git`, `p4`, `svn`, `none`) into the generated CLAUDE.md. The new `-Vcs` parameter sets it; without it, a `.git` folder means `git`, otherwise the value stays `unknown` and Init says so. `coding-standards` now uses PascalCase for constants and `static readonly` fields, follows the project's existing namespace convention, keeps attributes on their own line, applies the minimal-viable rule to branching, and splits singleton guidance by ownership (team: existing `.Instance` managers are accepted; personal: dependency inversion). Refactoring is done only on request or within the change's scope, and the `Camera.main` caching advice is removed. Reference examples now use tabs, Allman braces, access modifiers, and `#region` blocks.

### 2.3.0

Skills now point to the `my-base-rules` / `my-csharp-rules` rule files for hard rules and size numbers instead of restating them. `self-review` is a thin wrapper around the `code-reviewer` agent (same exemptions, Warning-level design-lessons items excluded from the STOP count). Member-ordering examples use `[SerializeField]` first, `#region` blocks, `Private Functions`, and `_camelCase` private fields. Files are always UTF-8 without BOM.

### 2.2.1

`sharelogger-usage` now applies only to `.cs` files and defers to the project's CLAUDE.md or project skill when it specifies a different logger.

### Upgrading to 2.2.0

The first `/pull-rules` after upgrading sets baselines for postmortem categories; categories that differ from the repo are backed up to `.cursor/.rules-backup/<stamp>/` and replaced. Merge back only entries you actually added locally, then `/push-rules`.

### From 1.x

Run `/init-machine` once. Old copies in `~/.claude/skills` and `~/.claude/commands` (`pullRules`, `pushRules`, `syncSkills`) are moved to `~/.claude/.legacy-backup/<timestamp>/`. The `/pullRules`, `/pushRules`, `/syncSkills` commands are removed; use the new entry skills instead.

## References

Each skill includes reference documents under its `references/` subdirectory:

- `coding-standards/references/unity-style-guide.md` - Naming table, class layout, formatting rules
- `coding-standards/references/architecture-patterns.md` - SOLID examples, Strategy/Factory/State patterns
- `coding-standards/references/refactoring-guide.md` - Extract Method/Class, Parameter Object techniques
- `self-review/references/risk-checklist.md` - Consolidated checklist (style + Unity risk patterns)
- `self-review/references/analysis-report.md` - Pass / Warning / STOP report templates
