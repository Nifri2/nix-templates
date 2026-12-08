# <id>: <goal in one sentence>

Copy to tasks/<id>.md. Commit it before delegating: worktrees contain committed files only.

## Shared interfaces
Exact types, CLI flags, JSON shapes, API contracts. Fixed before parallel work starts.

## Subtasks
| Name | Agent | Owned paths | Depends on |
|---|---|---|---|

Depends on: subtasks that must be integrated before this worker starts. Empty: it runs in the first wave.

## Acceptance checks
Per subtask, as runnable commands that fail before and pass after.

## Open questions
