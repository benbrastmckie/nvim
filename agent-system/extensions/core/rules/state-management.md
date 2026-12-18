---
paths: specs/**/*
---

# State Management Rules

## File Synchronization

TODO.md is generated from state.json. Agents update state.json only; `generate-todo.sh` handles TODO.md synchronization. Never edit TODO.md directly for status or artifact changes.

### Canonical Sources
- **state.json**: Machine-readable source of truth and sole authoritative state
  - next_project_number
  - active_projects array with status, task_type
  - Faster to query (12ms vs 100ms for TODO.md parsing)

- **TODO.md**: User-facing rendered view (generated from state.json)
  - Human-readable task list with descriptions
  - Status markers in brackets: [STATUS]
  - Single `## Tasks` section (new tasks prepended at top)

## Artifacts Are Append-Only (With Same-Type Supersession)

`active_projects[].artifacts` is **append-only during the task lifecycle** — the same phrasing
the schema already uses for `memory_candidates`, and the two fields should be read as one
concept. The one sanctioned exception is **same-type 1-for-1 supersession**: every current
writer (`skill_link_artifacts` in `skill-base.sh`, `orchestrator-postflight.sh` Stage 8,
`link_artifact` in `reconcile-task-status.sh`, and `skill-reviser/SKILL.md` Stage 8) removes all
existing entries of the incoming artifact's `type` before adding the one new entry — a "latest
pointer" swap for `report`/`plan`/`summary` links, not a bulk deletion.

**Wholesale `.artifacts = [...]` assignment is prohibited.** An agent updating `specs/state.json`
directly must append via `+=`, or call the sanctioned helper (`skill_link_artifacts` or
equivalent) — never replace the array outright. Replacing the array silently discards every
artifact link not re-included in the replacement, even though the underlying files remain on
disk.

See `context/reference/state-management-schema.md`'s "Enforcement and Update-Pattern Narrative"
section (Artifacts Are Append-Only subsection) for the enforcement mechanism and its known
periodic-not-write-time limitation.

## Status Transitions

### Permissive Model

Any command can run from any non-terminal status. Only terminal states block transitions:

```
Terminal states: [COMPLETED], [ABANDONED], [EXPANDED]

Any non-terminal status -> any command (research, plan, implement, revise)
Any status -> [BLOCKED] (with reason; optionally a structured blocked_cause -- see below)
Any status -> [ABANDONED] (moves to archive)
Any non-terminal -> [EXPANDED] (when divided into subtasks)
[IMPLEMENTING] -> [PARTIAL] (on timeout/error)
[IMPLEMENTING] -> [PR READY] (implementation complete, awaiting PR submission)
[PR READY] -> [IMPLEMENTING] (if issues found during PR review)
[PR READY] -> [COMPLETED] (after /slice PR submission)
[IMPLEMENTING] -> [COMPLETED] (a planless, never-dispatched task, via
  `--allow-planless-direct` -- see docs/architecture/task-status-model.md)

Any non-terminal, unforced status -> [HOLD] (human-initiated only, via `preflight:hold`)
[HOLD] -> prior_status (`preflight:unhold`; refuses if absent/off-enum)
[HOLD] -> one admitted dispatch, status unchanged (forcing flag, or the one-acceptance
  AskUserQuestion path -- task-status-model.md)
```

### Restrictions
- Cannot transition from terminal states (completed, abandoned, expanded)
- Cannot mark COMPLETED without all phases done
- `[HOLD]` excluded from ordinary dispatch; only the admission paths above, or `unhold`, move a
  task off it

### Structured `blocked_cause` and Derived `[BLOCKED]`

`"blocked"` may carry a `blocked_cause` object (`{kind, detail}`), written by a durable
orchestration-failure charge site, never a direct edit. Separately, a non-discharged
`dependencies[]` predecessor renders `[BLOCKED]` in TODO.md/`/orchestrate` as a pure derivation
(`scripts/lib/dependency-liveness-lib.sh`) — never stored, clearing itself automatically. Full
account: `docs/architecture/task-status-model.md`.

## State-First Update Pattern

```bash
# Full state-first update (preferred)
bash .claude/scripts/update-task-status.sh postflight "$task_number" implement "$session_id"

# Manual regeneration after state.json update
bash .claude/scripts/generate-todo.sh
```

See `context/reference/state-management-schema.md`'s "Enforcement and Update-Pattern Narrative"
section for the two-step explanation and the On Write Failure / On Inconsistency Detection error
handling.

**When this call is refused (exit 8 at the lead-call gate, or exit 7 at the landing gate) and no
other remedy applies**: a human can mint a single-use `task_status_write` grant, bound to this
exact invocation, via `/please task-status <exact invocation>`. See
`context/standards/push-consent-relay.md`'s "The First Non-Git Grant Class" section for the
`user_decision` shape a dispatched agent emits to request it, and `git/commands/please.md`'s
Authorizable Commands table for the mint form. This is an additional, approval-gated route for
the lead-call gate specifically — it never replaces the operator-only
`UPDATE_TASK_STATUS_ALLOW_DIRECT=1` hatch, and the landing gate's own consume point is the first
hatch of any kind that gate has had.

## File Scope

`file_scope` is an optional task field set at creation time: it is descriptive/anticipated (not
filesystem-validated) and is never mutated by status-sync. See
[State Management Schema](.claude/context/reference/state-management-schema.md#file-scope-field)
for the full field definition and its contrast with `modified_files`/`files_touched`.

## Schema Reference

For complete field schemas, status values mapping, artifact linking formats, and directory creation patterns, see:
- [State Management Schema](.claude/context/reference/state-management-schema.md)
