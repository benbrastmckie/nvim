# Implementation Summary: Task #744

- **Task**: 744 - Re-derive dependency-charged failed_tasks entries instead of trusting them for the life of a session
- **Status**: [COMPLETED]
- **Started**: 2026-11-28T17:00:00Z
- **Completed**: 2026-11-28T19:02:00Z
- **Effort**: ~5.5 hours
- **Dependencies**: None declared in `specs/state.json`
- **Artifacts**: plans/01_rederive-dependency-charged-failed-tasks.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`orchestrate-cycle-plan.sh` charged a task into the per-session `failed_tasks` set when a
dependency verdict said the task could never proceed, then skipped that task unconditionally for
the rest of the session — including after the dependency problem was fixed in
`specs/state.json` — and the all-terminal check counted that member as done, so the batch could
report the success verdict `all_terminal` with `dispatch[]`, `deferred[]` and `blocked[]` all
empty while a live task sat silently excluded. This implementation tags the one re-derivable
charge site (the dependency verdict) with its cause, re-derives and retracts only tagged entries
at the top of every cycle to a fixed point, and makes every persisted exclusion emit a reasoned
`blocked[]` row every cycle, closing the silent-drop path while leaving the four other,
session-history-judgment charge sites untouched and permanent-for-the-session by design.

## What Changed

- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` — added `failed_tasks_cause: {}`
  to the multi-task state file's initialization filter; the dependency charge site now tags
  `failed_tasks_cause[$t] = "dependency"` in the same write that appends the task number; the
  section-(c) dependency-recomputation block was extracted into one shared function,
  `compute_dependency_verdict()`, called from both the eligibility pass and a new re-derivation
  step; the new step (placed between sections (a) and (b), since (b)'s `emit_and_exit` can fire
  before (c) ever runs) re-derives every dependency-tagged `failed_tasks` entry to a fixed point,
  retracts the ones whose cause is gone, and emits a reasoned `blocked[]` row for every exclusion
  that still persists.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` — appended Group 42
  (Cases A-F), a regression group reproducing the measured sequence (charge, fix the cause, run
  the next cycle in the same session, dispatch rather than silently drop), plus the negative
  cases that keep the fix from becoming an unsafe blanket re-check (an untagged entry never
  retracts), the reaffirmation rule (every persisted exclusion gets a row every cycle), and
  fixed-point propagation (a chain of two charged tasks retracts in one cycle, not two).
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` — the "What may be
  charged to `failed_tasks`, and by whom" section now documents the re-derivation rule, the
  five-site reconsidered/permanent classification, and the reaffirmation-row rule; the
  `mt_state_file` field reference now documents `failed_tasks_cause`.
- A regenerated deployed tree (`.claude/**`), produced by `deploy-headless.sh`, not hand-authored.

## Decisions

- Scoped the fix to the one dependency charge site that is a pure function of current repository
  state; the other four `failed_tasks` write sites are judgments about the session's own dispatch
  history and were left untouched, by design, as permanent-for-the-session.
- Retraction is gated strictly on the `failed_tasks_cause` tag's value, never on the dependency
  verdict alone — an untagged entry is never retracted, which is what keeps a blanket re-check
  from wrongly un-charging an entry from one of the four other causes.
- The re-derivation step lives inline in `orchestrate-cycle-plan.sh`, in a new step between
  sections (a) and (b), rather than in a separate reconcile script, so the dependency predicate
  has exactly one implementation shared by both the eligibility pass and the re-derivation step.
- Part of the all-terminal silence is closed by a reasoned `blocked[]` row every cycle an
  exclusion persists, the same convention the engine's other three exclusion mechanisms already
  use, rather than renaming or splitting the `all_terminal` stop-reason value.
- No `suite-classification.data` edit was made — the suite already carries a row there.
- No operator-facing `--clear-failed`/`--retry` flag was added; correct re-derivation makes the
  measured incident's fresh-session workaround unnecessary for the dependency cause.

## Plan Deviations

- None (implementation followed the plan in full).

## Verification

- Build: N/A (shell scripts; `bash -n` clean on both edited files)
- Tests: Passed — the full `test-orchestrate-cycle-plan.sh` suite ran 512/512 clean on a
  confirmed non-contended retry; the scoped `verify-touched.sh` discharge over this task's three
  touched paths ran 29/29 clean (exit 0) against the deployed mirror after redeploy.
- Files verified: Yes
- Non-vacuousness: confirmed by temporarily disabling the new re-derivation step and observing
  Cases A, B, C, D and E of the new regression group go red, then restoring the step and
  confirming the file was byte-identical to its committed state.
- `deploy-headless.sh` landed both times it was run (`RESULT=landed_verify_red`, exit 3 — a
  documented LANDED outcome), with its sole fast-gate finding both times (gate24,
  `lint-dead-command-recommendations.sh`, unrelated to any file this task touched) self-flagged
  `[CONTENTION]`/load-correlated under this multi-task batch's concurrent sibling load.
- Three separate full-suite or inline-verify runs during this implementation reported transient,
  unrelated-suite failures (`test-git-commit-scoped.sh` in Phase 2; `test-handoff-dispatch-identity.sh`
  and `test-stall-reprompt-wiring.sh` in Phase 5's pre-redeploy check) that each passed cleanly on
  an immediate re-run — all diagnosed as concurrent-sibling resource contention under this batch,
  not regressions from this task's own edits, and recorded in `issues.jsonl`.

## Impacts

- A task whose `failed_tasks` exclusion was caused by a dependency problem that gets fixed mid-session
  is now dispatched on the next cycle of the SAME `/orchestrate` session, without needing a fresh
  session id.
- A batch can no longer report `stop.reason == "all_terminal"` with `dispatch[]`, `deferred[]` and
  `blocked[]` all empty while a non-terminal task sits excluded by `failed_tasks`: every persisted
  exclusion now names itself in `blocked[]` every cycle.

## Follow-ups

- None required by this task's scope. The four non-dependency `failed_tasks` charge sites remain
  permanent-for-the-session by design; any future work to make one of them re-derivable is a
  separate, independently-scoped decision.

## References

- Plan: `specs/744_rederive_dependency_charged_failed_tasks/plans/01_rederive-dependency-charged-failed-tasks.md`
- Report: `specs/744_rederive_dependency_charged_failed_tasks/reports/01_rederive-dependency-charged-failed-tasks.md`
- Architecture doc: `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md`
