# unity-dev-rules

A Claude Code plugin that provides Unity coding skills and four entry skills for syncing the `my-cursor-rules` repo. It no longer copies anything into `~/.claude` on session start.

Install: `/plugin install unity-dev-rules@ortlinde-tools`

## Entry Skills (manual only)

| Skill | Purpose |
|-------|---------|
| `/init-machine` | One-time machine setup: global `CLAUDE.md` stub, rules, agents, legacy cleanup (including moving old `~/.agents/skills` mirror copies to the legacy backup). |
| `/init-project` | Pull rules + postmortem seed into the current project and create the `CLAUDE.md` / `CLAUDE.local.md` template. |
| `/pull-rules` | Pull the latest rules into the current project (never overwrites local postmortem). |
| `/push-rules` | Push project rules and postmortem categories back to the rules repo. |

The four entry skills run only in Claude Code (they need `${CLAUDE_PLUGIN_ROOT}`; Cursor does not substitute it). All four run `scripts/sync-rules.ps1` (Windows PowerShell 5.1). The rules repo location comes from `-SyncDir`, `$env:RULES_SYNC_DIR`, or `syncDir:` in `~/.claude/MEMORY.md`.

Sync behavior:

- Every Pull/Machine run first does `git pull --ff-only` on the rules clone (warns and uses the local clone if that fails). It throws if the clone is mid-rebase/merge or has unmerged files, so conflict markers are never copied.
- Rules are synced with a hash-based 3-way state stored in `<project>/.cursor/.rules-sync.json` (sha256 of the content last pulled; `.cursor/` is already git-excluded for team repos). `/pull-rules` overwrites a rule only if it was not edited locally; locally edited files are backed up to `.cursor/.rules-backup/<timestamp>/` before being replaced, with a warning (run `/push-rules` before `/pull-rules` next time).
- `/push-rules` pushes only repo-tracked rules edited since the last pull. If the repo copy also changed, it reports CONFLICT and skips the file (pull, merge the backup, then push). Project-only rules never leak. Unpushed local commits in the rules clone are retried.
- A SyncDir path containing whitespace is rejected (the `@import` in the CLAUDE.md stub would break).

Known limitation (phase 2): files removed upstream in the rules repo are not pruned from projects or `~/.claude`. Pull only adds/updates, and never overwrites a locally newer rule (it warns instead).

## Knowledge Skills

| Skill | Purpose |
|-------|---------|
| `coding-standards` | Unity naming conventions, file structure, SOLID principles, and formatting rules. Invoke before writing or reviewing any code. |
| `design-lessons` | Style and design lessons learned from real issues (naming, responsibility placement, validation, logging, refactoring, testing, diagnosis, performance). Complements `coding-standards`. |
| `deliberate-development` | Three-phase protocol (Understand -> Design -> Implement) for new features and architectural changes. |
| `self-review` | Risk & compliance checklist plus Self-Analysis Report templates. Trigger after code modifications >50 lines or refactoring. |
| `sharelogger-usage` | Replaces Debug.Log / Console.WriteLine with ShareLogger.Instance calls. Trigger whenever logging code is added or modified. |

## Cursor / Codex

Cursor imports the plugin's knowledge skills directly from the Claude Code plugin cache; nothing is mirrored to `~/.agents/skills`. Codex is not supported for these skills.

## Upgrading

On upgrade to 2.0.1, `/init-machine` moves copies previously mirrored into `~/.agents/skills` (dirs containing `.managed-by-my-cursor-rules`) to `~/.claude/.legacy-backup/<timestamp>/agents-skills/`. Unmarked dirs are never touched.

### From 1.x

Run `/init-machine` once. Old copies in `~/.claude/skills` and `~/.claude/commands` (`pullRules`, `pushRules`, `syncSkills`) are moved to `~/.claude/.legacy-backup/<timestamp>/`. The `/pullRules`, `/pushRules`, `/syncSkills` commands are removed; use the new entry skills instead.

## References

Each skill includes reference documents under its `references/` subdirectory:

- `coding-standards/references/unity-style-guide.md` - Naming table, class layout, formatting rules
- `coding-standards/references/architecture-patterns.md` - SOLID examples, Strategy/Factory/State patterns
- `coding-standards/references/refactoring-guide.md` - Extract Method/Class, Parameter Object techniques
- `self-review/references/risk-checklist.md` - Consolidated checklist (style + Unity risk patterns)
- `self-review/references/analysis-report.md` - Pass / Warning / STOP report templates
