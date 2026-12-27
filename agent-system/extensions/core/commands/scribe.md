---
description: Run or report the per-task postflight documentation pass
allowed-tools: Skill
argument-hint: "[N]"
---

# /scribe Command

The on-demand half of the per-task documentation pass `scribe-agent` performs. The mechanically
anchored half runs automatically at a task's own `[IMPLEMENTING]` -> `[COMPLETED]` transition
(see `scripts/postflight-scribe-pass.sh`); this command is for running it again, by hand, or for
checking what it would find without running anything.

## Arguments

- `$1` - Optional task number (unpadded).

## Syntax

```
/scribe N
/scribe
```

- **`/scribe N`**: run the pass for task N right now. Consumes `specs/{NNN}_{SLUG}/.scribe-pending.json`
  if one is already queued for this task (written by an earlier postflight pre-check this
  invocation never got to dispatch); otherwise re-derives the due layers fresh from the task's
  own `modified_files` against the current documentation-layer registry. Reports "no declared
  layer is due" and dispatches nothing when the result is empty either way.
- **`/scribe`** (no argument): read-only. Reports which declared layers are stale against the
  current working tree's own uncommitted and unpushed changes — no agent dispatch, no write of
  any kind.

## Execution

Invoke the Skill tool:
```
skill: "skill-scribe"
args: "{N}"
```

`skill-scribe` resolves the due-layer list (from the carrier, the task's `modified_files`, or
the working tree, per the mode above) and, for `/scribe N` with at least one due layer,
dispatches `scribe-agent` directly via the Agent tool and reports its own returned summary. See
`skills/skill-scribe/SKILL.md` and `agents/scribe-agent.md` for the full contract.

## Output

- `/scribe N` with due layers: `scribe-agent`'s own plain-text summary (layers processed, edits
  made, lint outcomes, commits, draft paths).
- `/scribe N` with none due: a one-line report naming the task and that no declared layer is due.
- `/scribe` (no argument): a table of every declared layer whose `trigger` globs match at least
  one path the working tree currently shows as changed (staged, unstaged, or untracked), and the
  standard each one names — nothing is dispatched or written.

## Examples

### Run the pass for a specific task
```
/scribe 928
```

### Check which layers are stale right now, read-only
```
/scribe
```
