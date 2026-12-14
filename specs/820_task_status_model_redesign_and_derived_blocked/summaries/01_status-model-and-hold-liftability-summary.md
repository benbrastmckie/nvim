# Implementation Summary: Task #820

- **Task**: 820 - Redesign the task-status model and derive BLOCKED for dependency-gated tasks
- **Status**: [COMPLETED]
- **Started**: 2026-12-14T06:16:50Z
- **Completed**: 2026-12-14T12:12:00Z
- **Effort**: ~8 phases across two implementing dispatches (one resumed after a context exhaustion mid-wrap-up)
- **Dependencies**: None
- **Artifacts**: plans/01_status-model-and-hold-liftability.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Redesigned the agent system's task-status model across five questions: a derived (never stored)
`[BLOCKED]` for dependency-gated tasks, a keep-or-collapse verdict for every candidate exception
state, a sanctioned direct-completion transition for a planless never-dispatched task, a
one-acceptance hold-admission path removing the need for any hand-run privileged script, and a
fix to a dispatch-accounting defect that mischarged a correctly-aborted superseded dispatch. This
dispatch resumed the final phase (redeploy + full acceptance-criteria demonstration) after a
prior attempt at the same dispatch exhausted its context mid-wrap-up, having done substantial
real work that was left uncommitted and unverified.

## What Changed

- `agent-system/extensions/core/scripts/lib/dependency-liveness-lib.sh` — the single sourced
  dependency-liveness predicate, consumed by `generate-todo.sh` and `/orchestrate`.
- `agent-system/extensions/core/scripts/orchestrate-check-dispatch-fresh.sh` — narrowed status
  axis (`completed|abandoned|expanded` only terminal; `hold` no longer lumped in).
- `agent-system/extensions/core/scripts/update-task-status.sh` — `--allow-planless-direct`
  sanctioned direct-completion transition; hold-sticky guard retained.
- `agent-system/extensions/core/scripts/orchestrate-admit-held-task.sh` — new one-acceptance
  admission writer.
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` — stops mischarging a
  correctly-aborted superseded dispatch as an off-schema defect.
- `agent-system/extensions/core/docs/architecture/task-status-model.md` — the design record:
  enum, transition table, writer/reader/clearer assignment, keep-or-collapse verdicts.
- `agent-system/extensions/core/rules/state-management.md`,
  `agent-system/extensions/core/merge-sources/claudemd.md`,
  `agent-system/extensions/core/commands/orchestrate.md`,
  `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` — documentation reconciled
  with shipped behaviour.
- Three new test suites (`test-dependency-liveness-lib.sh`, `test-orchestrate-admit-held-task.sh`,
  plus extensions to five existing ones) and `suite-classification.data` rows for the two new
  suites.
- `.claude-extensions.json` and the deployed `.claude/` tree — regenerated from source (three
  redeploy passes this dispatch, all `RESULT=landed_verify_clean`, 43/43 checks).

## Decisions

- `[BLOCKED]` for the dependency-gated case is purely derived from the live dependency graph at
  render time; `state.json` never stores it, and there is no reconciler.
- Hold resumption costs at most one interactive acceptance via the existing batched
  `AskUserQuestion` relay — never a hand-run privileged script invocation.
- The direct-completion gap for a planless, never-dispatched task is closed by a narrowly-scoped,
  self-checking escape hatch (`--allow-planless-direct`) rather than weakening the cooperative
  lead-call gate that protects the mid-dispatch case.
- A correctly-aborted superseded dispatch is now distinguished from a genuinely off-schema one
  using the precheck's own sidecar as the discriminator.

## Plan Deviations

- Phase 8 closed `[COMPLETED WITH EXCLUSIONS]` rather than plain `[COMPLETED]`: two of the four
  "NEW" failures this dispatch's own scoped `verify-touched.sh` re-run surfaced
  (`test-gate-slow-bucket-split.sh`, `test-manifest-scripts-sync.sh`) are confirmed pre-existing
  and owned by concurrently in-flight, unrelated work (a deployed-vs-source-store mode assumption
  bug in the former; an untracked file belonging to a different task's manifest declaration in
  the latter). See the plan's own Phase 8 Reasoned Exclusions table for the full evidence.
- This dispatch additionally found and fixed two real defects in this task's own Phase 4/6
  deliverables that the interrupted prior attempt had not caught: a missing
  `suite-classification.data` row for each of the two new test suites, and both suites committed
  non-executable (mode `100644`), which silently made `run-all.sh`'s own discovery skip both in
  every ordinary gate-8 run. Both are fixed and independently re-verified green.

## Verification

- Build: N/A (no compiled artifact)
- Tests: 87/95 passed in the scoped touched-path run (1 expected-known failure, 2 fixed by this
  dispatch, 2 confirmed pre-existing/out-of-scope); the dedicated suites named in Phase 8's
  Testing & Validation section all independently re-verified PASS (including one suite that
  timed out once under heavy concurrent host load and passed 739/739 on an isolated re-run)
- Files verified: Yes — `deploy-headless.sh` run three times this dispatch, all
  `RESULT=landed_verify_clean`; drift gates 3/5/13 clean on the final pass

## Impacts

- `/orchestrate` can now resume a held task with one `AskUserQuestion` acceptance instead of an
  operator hand-running `update-task-status.sh preflight ... unhold`.
- `specs/TODO.md` now renders 29 real dependency-gated tasks as `[BLOCKED]` with no state.json
  write and no reconciler.
- Gate 8 now actually exercises the two new test suites from Phases 4/6 (previously silently
  skipped due to the exec-bit regression this dispatch fixed).

## Follow-ups

- `test-gate-slow-bucket-split.sh`'s case(a) suite-discovery logic assumes the source-store
  per-extension layout and fails under deployed-mode discovery; out of this task's scope but
  worth a future fix.
- The untracked load-generator work (`validate-load-generator.sh`,
  `self-cleaning-load-generator.md`, `test-validate-load-generator.sh`) is a different,
  concurrently in-flight task's uncommitted state, observed but not touched by this dispatch.

## References

- `specs/820_task_status_model_redesign_and_derived_blocked/plans/01_status-model-and-hold-liftability.md`
- `specs/820_task_status_model_redesign_and_derived_blocked/reports/01_status-model-grounding-and-recommendations.md`
- `agent-system/extensions/core/docs/architecture/task-status-model.md`
