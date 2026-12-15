---
name: self-review
description: "Thin wrapper for the code review process: run the code-reviewer agent and report its Self-Analysis Report. Use when finishing code modifications over 50 lines, refactoring, adding a class/method/interface, or touching lifecycle/event code."
---

# Self-Review Protocol

The review checklist, decision logic, and report templates live in the `code-reviewer` agent (`global/agents/code-reviewer.md` in the my-cursor-rules repo). This skill only says when to run it and how to use the result.

## When to Run

Run the review when ANY applies:
- Modified or added more than 50 lines
- Refactored existing functionality
- Added a new class, method, or interface
- Modified architecture or dependencies
- Touched Unity lifecycle or the event system
- Made unrequested optimizations

Exempt (still give a one-line summary): fewer than 10 lines AND only comments/formatting; deleting unused code only; a pure data class (POCO/DTO) with no logic; the user says to skip review.

## Process

1. Delegate to the `code-reviewer` agent (read-only). If it cannot be launched, do an abbreviated inline check against the `my-base-rules` / `my-csharp-rules` rule files and the postmortem patterns.
2. The reviewer bar is "Would a staff engineer approve this code?"; a not-clearly-yes answer is a Warning.
3. Relay the reviewer's decision (Proceed / Warning / STOP) and every finding as a summary; give the full report on request.

## Decision Notes

- STOP follows the reviewer's decision logic (including "3 or more violations").
- Performance, Boxing, Circular dependencies, and Magic values are Warning-level `design-lessons` items; they do not count toward the STOP violation count.
- Size limits come from the size table in `my-base-rules`; do not restate numbers here.

## References

- [references/risk-checklist.md](references/risk-checklist.md): where each checklist area is defined
- [references/analysis-report.md](references/analysis-report.md): where the report templates live
