# Implementation Summary: Task #841

- **Task**: 841 - Make `update-task-status.sh`'s no-op branch report a failed state write as a failure instead of printing OK and exiting 0, and close the validator gap that let the malformed input through unreported.
- **Status**: [COMPLETED]
- **Started**: 2026-12-14T19:55:00Z
- **Completed**: 2026-12-14T21:05:00Z
- **Effort**: ~1 hour
- **Dependencies**: None
- **Artifacts**: plans/01_no-op-branch-failure-propagation.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`update-task-status.sh`'s no-op branch previously swallowed a `state-write.sh` failure at six
call sites and still printed `OK:` with exit 0, making a caller-requested mutation's failure
indistinguishable from its success. All six sites now print a named `Error:` line and `exit 2`
directly on failure. A pre-existing non-object `dependency_rationale` is now hard-refused at
`--depends-on-add` argument-validation time, before any transform runs. `validate-state.sh`'s
Check 14 gained a type guard (a non-object `dependency_rationale` draws a named WARN instead of
crashing the jq program) and its call site now checks jq's own exit status rather than reading a
crashed program's empty stdout as a clean PASS.

## What Changed

- `agent-system/extensions/core/scripts/update-task-status.sh` — all six no-op-branch write
  sites (file_scope merge, research_questions/route_verdict write, hold-reason update,
  blocked_cause update, dependencies merge, bare TODO.md regen) now print a named `Error:` line
  and `exit 2` directly on a `state-write.sh` failure, instead of falling through to the
  branch's unconditional `return 0`. A recurrence-guard comment documents the propagation shape
  and its discriminator for any future site added to this branch. A new validation block beside
  the existing `--depends-on-add` existence refusal reads the task's current
  `dependency_rationale` and hard-refuses (exit 1) if it is present and not a JSON object,
  before `map_status()`/the no-op merge filter/the dry-run preview ever run.
- `agent-system/extensions/core/scripts/tests/test-update-task-status.sh` — Case 23 (six
  sub-cases, 23a-23f): each site's forced-failure propagation, via a stub `state-write.sh` that
  always fails, asserting nonzero exit, no `OK:` line, the named mutation in stderr, and no
  state.json change. Case 24: the pre-existing string-valued `dependency_rationale` boundary
  refusal. The pre-existing Case 17c/17c2 idempotence pair was re-confirmed, not modified.
- `agent-system/extensions/core/scripts/validate-state.sh` — Check 14's jq program now binds
  `dependency_rationale` as `$raw` ahead of the `keys`-based comprehension; a non-null, non-object
  `$raw` draws one named finding (actual type + expected shape) instead of crashing `keys[]`/
  `has()` deep inside the program. The call site now captures jq's own exit status: a nonzero
  exit WARNs by name ("treated as inconclusive, not PASS") instead of letting the crash's empty
  stdout reach the pre-existing `[[ -z ]]` branch and read as `log_pass`.
- `agent-system/extensions/core/scripts/tests/test-validate-state.sh` — Case C14f (string-valued
  `dependency_rationale` draws the named WARN, run still exits 0) and C14g (explicit `null` draws
  no finding, same as absence). The pre-existing C14a-C14e fixtures were re-confirmed, not
  modified.
- `.claude-extensions.json` — rewritten by `deploy-headless.sh` as a side effect of whole-tree
  regeneration (Phase 3); no other deployed-tree path changed.

## Decisions

- The no-op-branch fix exits `2` directly from inside the branch rather than `return 1`, which
  would route through the generic "Error: failed to update state.json" line further down the
  script and lose which specific mutation failed.
- The `dependency_rationale` boundary refusal is placed beside the existing `--depends-on-add`
  existence-refusal block (before `map_status()`/the task-existence check), so it also defangs
  the dry-run preview path's identical unguarded `// {}` read without a second edit.
- Check 14's type guard stays WARN-tier (not promoted to FAIL), matching the check's own
  documented promotion criterion and the plan's explicit non-goal.

## Plan Deviations

- None (implementation followed plan).

## Verification

- Build: N/A (bash scripts).
- Tests: `test-update-task-status.sh` 157/157 passed (including the six new forced-failure
  cases and the boundary-refusal case); `test-validate-state.sh` 126/126 passed (including the
  two new Check 14 fixtures). Phase 1's scoped tier (26 suites) and Phase 2's scoped tier (11
  suites) both passed in full against the source-store `run-all.sh`.
- Files verified: Yes — all four edited source-store files confirmed byte-identical to their
  deployed `.claude/**` mirrors after `deploy-headless.sh` (`RESULT=landed_verify_clean`, 43
  checks / 0 failures).
- Phase 3's scoped touched-path check (`verify-touched.sh --task-dir ... <4 touched paths>`):
  34 suites selected, 34 passed, 0 failed, 0 owed, 0 no-suite-by-class, against the deployed
  tree.
- The complete gate set is DEFERRED to the orchestration close under `/orchestrate`, per this
  dispatch's Batch Gate Deferral directive — never independently re-run as this task's own
  criterion.

## Impacts

- Any caller of `update-task-status.sh preflight|postflight ... --depends-on-add=...` (or the
  other five no-op-branch mutation flags) that checks only the exit status now correctly sees a
  failure when the underlying write did not land, instead of a false `OK:`/exit-0.
- `validate-state.sh`'s Check 14 now surfaces a malformed `dependency_rationale` as a named WARN
  on any future repository carrying one, instead of silently reporting PASS via a swallowed jq
  crash.

## Follow-ups

- None.

## References

- specs/841_update_task_status_no_op_branch_silent_write_failure/reports/01_no-op-branch-silent-write-failure.md
- specs/841_update_task_status_no_op_branch_silent_write_failure/plans/01_no-op-branch-failure-propagation.md
