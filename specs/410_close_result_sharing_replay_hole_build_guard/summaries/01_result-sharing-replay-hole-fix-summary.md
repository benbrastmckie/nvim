# Implementation Summary: Task #410

- **Task**: 410 - Close the result-sharing replay hole in `lake-build-guard.sh`: gate sharing on pre==post fingerprint
- **Status**: [COMPLETED]
- **Started**: 2026-11-30T23:00:00Z
- **Completed**: 2026-12-01T00:45:00Z
- **Effort**: ~2.5 hours
- **Dependencies**: None (archived task #170 re-verified as already satisfied, not a live constraint)
- **Artifacts**: plans/01_result-sharing-replay-hole-fix.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`decide_sharing()` in `agent-system/extensions/core/scripts/lake-build-guard.sh` gated result
replay on four record properties but never read the record's own `pre_fingerprint`, so a build
raced by a mid-flight source edit could be replayed as green to a later waiter whose own
fingerprint also incorporated the same edit. Added a fail-closed self-comparison condition
(`pre_fingerprint == post_fingerprint`), brought the header's STALENESS POLICY and all four
in-file condition cross-references into sync, pinned both directions of the narrowing with two
new regression cases, proved the new condition load-bearing with a mutation check, and
redeployed the source-store edits to the deployed `.claude/` tree.

## What Changed

- `agent-system/extensions/core/scripts/lake-build-guard.sh` — `decide_sharing()` now requires
  the record's own `pre_fingerprint` to equal its own `post_fingerprint`, fail-closed on a
  missing or empty value (new policy condition 3). The header's STALENESS POLICY enumerates six
  conditions (was five): the new condition 3 inserted with its rationale, `scope_key` renumbered
  3->4, max-age 4->5, `--no-share` 5->6, condition 2's gloss narrowed to what a post-only
  comparison can establish, and all four in-file cross-references (lines ~188, ~480, ~601,
  ~627/636) repaired to the new numbering.
- `agent-system/extensions/core/scripts/tests/test-lake-build-guard.sh` — added case 35 (a build
  raced by a mid-flight source edit is not shared), case 36 (an unraced build still shares,
  pinning the narrowing is precise rather than wholesale), and Mutation M (disabling the new
  condition reopens the hole: the raced sequence wrongly shares while the unraced sequence is
  unaffected). Updated the header's accounting (34->36 acceptance-mapped cases, 36->38
  case-level passes, mutations A-L->A-M, 51->54 declared PASS lines).
- `.claude/scripts/lake-build-guard.sh` and `.claude/scripts/tests/test-lake-build-guard.sh` —
  regenerated via `deploy-headless.sh`; both now byte-identical to their source-store
  counterparts again.

## Decisions

- New condition inserted as policy condition 3 (adjacent to the existing post-fingerprint
  condition, both being fingerprint-fidelity conditions), renumbering `scope_key`/max-age/
  `--no-share` to 4/5/6 rather than appending as condition 6, which would have placed a
  record-internal fidelity condition after the caller-flag condition and left a pre-existing
  numbering error (line 188's "condition 5" for `scope_key`, actually condition 3 pre-fix)
  uncorrected.
- Mutation M was added even though the dispatch's ACCEPTANCE named only the two regression
  cases, matching this suite's house style (every comparable fix carries a mutation A-L) and
  proving the new condition's load-bearingness permanently rather than by one-time observation.
- Fail-closed on a missing/empty `pre_fingerprint`, matching the existing `scope_key` treatment
  verbatim in shape.

## Plan Deviations

- None (implementation followed plan).

## Verification

- Build: N/A (shell scripts; `bash -n` parses both edited files)
- Tests: Passed — `test-lake-build-guard.sh` reports `Passed: 54 / Failed: 0`, exit 0, from both
  the source-store and deployed locations. Case 35, case 36, and Mutation M each appear as
  named `[PASS]` lines.
- Files verified: Yes — both edited files are byte-identical between the source store and the
  deployed `.claude/` tree.
- `verify-touched.sh` scoped to this task's two touched paths: green (6 suites selected, 6
  passed, 0 failed, 0 skipped). The selection widened from the plan's recorded 4-suite baseline
  to 6 (adding `test-lean-comparator-run.sh` and `test-lean-sorry-census.sh`); the plan's own
  Recorded Baselines table already documents this exact discrepancy as resolver-backend-
  dependent (library-direct resolution vs. `verify-touched.sh`'s own backend), not a
  regression — all 6 suites passed.
- The complete gate set is deferred to the once-per-invocation orchestration batch close per
  this dispatch's Batch Gate Deferral directive, not independently run here.
- `deploy-headless.sh`'s own post-deploy fast-gate separately reported 1 of 42 checks FAILED
  (`validate-state.sh --deep`: `TODO.md` out of sync with `specs/state.json`) — unrelated to
  this task's two edited files and attributable to the concurrent 6-sibling batch rather than
  this task's own commits (no uncommitted drift on either file). Recorded non-blocking in the
  issue log; not fixed by this dispatch (out of edit scope, risky to blind-fix against
  actively-written shared state mid-batch).

## Impacts

- Any agent `lake build` invocation routed through `lake-build-guard.sh` and racing a mid-flight
  source edit will no longer have that race's result replayed as a false-green to a later
  waiter; the waiter now runs a real build instead, which the header already documents as always
  safe.
- No change to `compute_fingerprint()`, the result-record schema, or the `REPLAY:`/`STATUS:`
  marker formats — existing consumers are unaffected.

## Follow-ups

- The deploy-headless.sh fast-gate's `TODO.md`/`state.json` desync finding (unrelated to this
  task) is deferred to the batch gate close; if it persists after the batch finishes, it may
  warrant its own task.
- None otherwise.

## References

- Plan: specs/410_close_result_sharing_replay_hole_build_guard/plans/01_result-sharing-replay-hole-fix.md
- Research: specs/410_close_result_sharing_replay_hole_build_guard/reports/01_result-sharing-replay-hole-fix.md
- Edited files: agent-system/extensions/core/scripts/lake-build-guard.sh,
  agent-system/extensions/core/scripts/tests/test-lake-build-guard.sh
