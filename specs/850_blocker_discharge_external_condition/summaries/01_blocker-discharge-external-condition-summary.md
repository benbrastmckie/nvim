# Implementation Summary: Task #850

- **Task**: 850 - Blocker discharge for an external-world condition
- **Status**: [COMPLETED]
- **Started**: 2026-12-15T08:37:00Z
- **Completed**: 2026-12-15T10:10:00Z
- **Effort**: ~1.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_blocker-discharge-external-condition.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Fixed two separable defects in the orchestration engine's blocker/forcing machinery. (1)
`blockers[].clears_when` could not state an external-world condition (e.g. a human-verified
dependency fix landing in a fork), so such a blocker stayed `needs_human` forever; added a third,
zero-execution `path_exists` predicate kind plus a sanctioned, human-invoked-only writer
(`discharge-blocker.sh`) that re-derives the blocker's identity from the live handoff before
creating the sentinel. (2) `--force-phases` admission also unconditionally terminated a task's
participation in the rest of the run once its forced queue emptied, even when the task's own
natural routing still agreed with what was forced; narrowed `forced_round_complete` to fire only
when the natural route disagrees with the forced phase set. Both deliverables landed in the
source store and were redeployed; the deployed tree now matches source byte-for-byte for the
three key files.

## What Changed

- `agent-system/extensions/core/scripts/lib/transient-blocker-lib.sh` — added `_tbl_path_exists_satisfied()` (positive mirror of `_tbl_path_absent_satisfied()`, same containment guard) and a `path_exists)` dispatch arm; updated the vocabulary header comment to three kinds
- `agent-system/extensions/core/scripts/validate-handoff.sh` — added a `path_exists)` case arm; updated both "expected task_status_is or path_absent" message strings to name all three kinds
- `agent-system/extensions/core/context/schemas/orchestrator-handoff-schema.json` — added a third `oneOf` branch for `clears_when`'s `path_exists` kind
- `agent-system/extensions/core/docs/architecture/handoff-schema.md` — documented the third `clears_when` kind, its relationship to `hold_until`'s same-named kind, and `discharge-blocker.sh` as the sanctioned writer
- `agent-system/extensions/core/scripts/tests/test-transient-blocker-lib.sh` — added satisfied/unsatisfied/absolute-path/traversal cases for `path_exists`
- `agent-system/extensions/core/scripts/tests/test-validate-handoff.sh` — added Accept/Reject cases for a well-formed and a missing-`path` `path_exists` predicate
- `agent-system/extensions/core/scripts/discharge-blocker.sh` — new human-invoked-only writer: recomputes the `partial_blocker_identity` digest from the live handoff, refuses loudly on mismatch (exit 2) or missing/empty-blockers handoff (exit 1), else idempotently creates `.blocker-discharged-<identity>` and logs a `kind: win` via `issue-record.sh`
- `agent-system/extensions/core/scripts/tests/test-discharge-blocker.sh` — new suite: identity match, mismatch refusal, missing-handoff refusal, no-blockers refusal, idempotent re-run, unresolvable-task refusal
- `agent-system/extensions/core/manifest.json` — `provides.scripts` entries for both new script files (via `sync-manifest-scripts.sh --write`)
- `agent-system/extensions/core/docs/reference/utility-scripts-inventory.md` — new entry for `discharge-blocker.sh`
- `agent-system/extensions/core/README.md` — `Scripts` component count 200 → 202
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` — narrowed the `elif [ "$seeded_this_run" = "true" ]` branch in section (f): falls through to ordinary routing when the task's natural route (`triage_group[$t]`) is a member of this cycle's `canonical_force_phases_json`, otherwise keeps today's `forced_round_complete` termination; updated the `forced_round_complete)` bucketing-arm comment to state the narrowed condition
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` — added a contrasting worked example (forced `--implement`, `partial` outcome, natural route stays `implement`, task continues in the same run) beside the existing `--research`-only one
- `agent-system/extensions/core/scripts/tests/test-force-phases.sh` — added a forced-implement/natural-route-matches regression case (candidate #4); confirmed the pre-existing `--research`-only forced-round case (candidate #2) still blocks at the `plan` transition unchanged

## Decisions

- `path_exists` is purely additive and read-only, never a command-executing kind, consistent with `clears_when`'s own charter and `hold_until`'s separate same-named kind (separate schemas, separate evaluators, deliberately not unified).
- `discharge-blocker.sh` is human-invoked only, mirroring `/please`'s posture — never callable by an agent inside an ordinary dispatch, since the fact it records is by construction something only a human can attest to; it re-derives identity from the live handoff rather than trusting the caller's argument.
- The Phase 3 narrowing checks membership against `canonical_force_phases_json` (this cycle's own `--force-phases` value), never against the already-emptied `force_phases_remaining[$t]` — checking the emptied queue would trivially never match and defeat the guard entirely.

## Plan Deviations

- **Task 2.2** (register `test-discharge-blocker.sh` in `run-all.sh`) altered: no edit to `run-all.sh` was needed or made. `run-all.sh` discovers `test-*.sh` suites dynamically via glob (confirmed: a structurally identical prior suite, `test-orchestrate-record-decision.sh`, has no entry in `run-all.sh` either, and `--only` validates against the dynamically discovered basename set, not a static array). Placing the file under `scripts/tests/` with the naming convention already registers it.

## Verification

- Build: N/A (bash scripts; `bash -n` syntax checks passed for every edited/new script)
- Tests: Passed — `run-all.sh --only test-transient-blocker-lib.sh,test-validate-handoff.sh` (Phase 1); `run-all.sh --only test-discharge-blocker.sh,test-manifest-scripts-sync.sh` plus `sync-manifest-scripts.sh --check` and `check-extension-docs.sh` (Phase 2); `run-all.sh --only test-force-phases.sh,test-orchestrate-cycle-plan.sh` (Phase 3, including the pre-existing `--research`-only regression case); a post-redeploy scoped touched-path sweep over all 14 touched source-store paths via `verify-touched.sh` (Phase 4) — 96 passed, 1 EXPECTED/0 NEW failure (`test-gate-cache-equivalence.sh`, a pre-registered flaky/timing-sensitive suite unrelated to this task), 0 owed
- Files verified: Yes — deployed `discharge-blocker.sh`, `lib/transient-blocker-lib.sh`, and `orchestrate-cycle-plan.sh` confirmed byte-identical to their source-store copies after `deploy-headless.sh` (`RESULT=landed_verify_clean`, 43 checks/0 failures)

## Impacts

- A blocker discharged by a human-verified external action (e.g. a pushed dependency fix) now routes to `implement` within the same cycle it is discharged, instead of requiring an indefinite `--force-phases` escape hatch.
- A task forced into a phase that also matches its own natural routing now continues participating in the rest of the same `/orchestrate` run once its forced queue empties, rather than being terminated for the run and requiring a fresh invocation.

## Follow-ups

- `context/contracts/route-verdict.md`'s hold_until vocabulary table still reads "`clears_when`'s two kinds (`task_status_is`, `path_absent`)" — now stale text since `clears_when` carries a third kind (`path_exists`). This file was not in Phase 1's declared edit scope, so it was left untouched; a future pass should update that cross-reference.

## References

- `specs/850_blocker_discharge_external_condition/reports/01_blocker_discharge_external_condition.md`
- `specs/850_blocker_discharge_external_condition/plans/01_blocker-discharge-external-condition.md`
