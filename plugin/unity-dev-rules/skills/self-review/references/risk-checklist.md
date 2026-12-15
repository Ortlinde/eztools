# Risk & Compliance Checklist

The full checklist is maintained in the `code-reviewer` agent (Step 2). This file only maps each area to its source so the two never diverge.

| Area | Source |
|------|--------|
| Encoding, line endings, ASCII, one concept/behavior, SOLID, DRY, scope, size limits | `my-base-rules` rule file (size table is the only place numbers live) |
| One public class per file, member ordering, `#region`, `_camelCase` private fields, lifecycle order | `my-csharp-rules` rule file |
| Null checks, lifecycle order, coroutine cleanup, event unsubscribe, disposal order, ScriptableObject shared state, Editor risks, collection modification, async, closures | postmortem patterns (`postmortem-patterns` rule file and `.cursor/postmortem/categories/`) |
| Performance, Boxing, Circular dependencies, Magic values | `design-lessons` skill; Warning-level, not counted toward STOP |

Event unsubscribe: unsubscribe in the matching `OnDisable` (if subscribed in `OnEnable`) or `OnDestroy` (if subscribed in `Awake`/`Start`).
