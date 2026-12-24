# Implementation Summary: Task #907

- **Task**: 907 - Make test-handoff-dispatch-identity.sh and test-orchestrate-recover-outcome.sh pass under a concurrent run
- **Status**: [COMPLETED]
- **Started**: 2026-12-23
- **Completed**: 2026-12-24
- **Effort**: ~1.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_concurrent-sweep-suite-isolation.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Both named suites failed a `verify-touched.sh` sweep only when run beside their own siblings,
never alone: a whole-second-tick ordering race between a fixture write and the `window_start`
capture that gates the script under test's staleness check, plus a fixed `/tmp/caseN.stderr`
path in the recover-outcome suite that a sibling sweep could also write. Phase 1 fixed both
suites' capture ordering and scoped the stderr paths to `$WORKDIR`. Phase 2 landed a new guard
suite, `test-handoff-recover-outcome-concurrent.sh`, that runs two concurrent instances of each
named suite under a deterministic `date -u +%s` delay shim, demands all four exit 0 and that
each instance actually exercised the shim (non-vacuousness), repeats the pair with no shim, and
statically guards the fixed-path defect returning. The guard was proven to fail against
pre-Phase-1 copies of both suites before being registered into the suite roster.

## What Changed

- `agent-system/extensions/core/scripts/tests/test-handoff-dispatch-identity.sh` (Phase 1) —
  moved the `window_start` capture to precede the fixture write, as `$(( $(now_ts) - 5 ))`.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-recover-outcome.sh` (Phase 1) —
  same capture-ordering fix for cases 1-4 and 6-8 (case 5 already used a `-100` margin);
  replaced every `/tmp/caseN.stderr` literal (including case 2's `grep` read-back) with
  `"$WORKDIR/caseN.stderr"`.
- `agent-system/extensions/core/scripts/tests/test-handoff-recover-outcome-concurrent.sh`
  (Phase 2) — new regression guard: a `date` shim built via `build_date_shim()` (resolves the
  real `date` before PATH is altered; delays the exact two-arg `-u +%s` form by 1.1s, logging
  each delay to a per-instance file), four concurrent shimmed instances (two of each named
  suite) asserted to exit 0 and to have exercised the shim at least once, a second unshimmed
  pass of the same four instances, and a static grep guard against either suite reintroducing a
  literal `/tmp/` redirect.
- `agent-system/extensions/core/manifest.json` (Phase 2) — registered the new suite beside
  `tests/test-handoff-reader-parity.sh`.
- `agent-system/extensions/core/scripts/tests/suite-classification.data` (Phase 2) — added a
  `unit` / `-` row for the new suite.

## Decisions

- Capture `window_start` before the fixture write, with a `-5` second margin, matching the
  prevailing form already used elsewhere in the test corpus — removes the race regardless of
  host speed and covers a kernel mtime clock that can read slightly behind `date`.
- The guard forces the race deterministically via a `date` PATH shim rather than relying on
  host CPU load (60 runs under 16 busy loops on a 24-core host produced no failure during
  planning-time research) or on bare concurrency (two unmodified-timing runs beside each other
  are not reliably slow enough to expose a sub-second race).

## Plan Deviations

- None (implementation followed plan).

## Verification

- Build: N/A (shell scripts).
- Tests:
  - `run-all.sh --only test-handoff-dispatch-identity.sh,test-orchestrate-recover-outcome.sh`
    (Phase 1): green, 13/13 and 10/10 checks (same totals as before the fix).
  - `run-all.sh --only test-handoff-recover-outcome-concurrent.sh` alone (fixed suites): 14/14
    checks pass in ~10.3s, matching the plan's own planning-time probe (~10s for the four
    shimmed instances).
  - `run-all.sh --only test-handoff-recover-outcome-concurrent.sh,test-handoff-dispatch-identity.sh,test-orchestrate-recover-outcome.sh,test-manifest-scripts-sync.sh`
    (source store): green, 4/4.
  - **Non-vacuousness proof**: pre-Phase-1 copies of both suites (from commit `7d8797e60^`,
    `SCRIPT_DIR` hardcoded to the real `tests/` directory so `lib/common.sh` and the real SUT
    scripts still resolve) were run under the same shimmed-concurrent-instance harness in a
    scratch directory. All 4 instances exited 1:
    - `identity-a`/`identity-b`: case1-match, case2-mismatch-inside-window, case4-absent, and
      case5-newer-than-minted all reported `STALE HANDOFF` where the fixed suite reports
      `ACCEPTED`/`DISPATCH_SEQ MISMATCH` — the exact race the plan's research described.
    - `recover-a`/`recover-b`: cases 1-3 expected `rc=0 recovered=true` but got
      `rc=1 recovered=false`; cases 4/7/8 expected reason `META_DISPATCH_SEQ_MISMATCH` but got
      `META_STALE`.

    This confirms the guard is non-vacuous: it would have caught the original regression.
  - `lint-unit-integration-boundary.sh`, run directly from the source store: unchanged at 6
    violations across 221→222 discovered suites (the new suite is classified; it is not a 7th
    violation).
  - Scoped `verify-touched.sh --task-dir ... <3 touched paths>` (per the dispatch's Batch Gate
    Deferral directive): SELECT set (50 suites, deployed-tree mode) reported the pre-existing
    EXPECTED `test-gate-cache-equivalence.sh` plus one NEW,
    `test-lint-unit-integration-boundary.sh`; OWED fallback set (102 suites, covering the new
    file directly) was fully green (102/102, 0 NEW). The NEW failure is a deployed-tree-drift
    artifact (see Follow-ups) unrelated to this task's edits — none of its 16 violating suites
    is this task's new suite or any file it touched.
  - This task's edits overlap `agent-system/extensions/**`, so the mandated final
    `deploy-headless.sh` ran after every source-store edit landed: `RESULT=landed_verify_red`.
    The deploy itself landed (confirmed by diffing the deployed copy of the new suite against
    its source-store original: identical); `verify-deploy.sh`'s own fast-gate battery reported
    6/43 failing, none naming a file this task touched. Per the Batch Gate Deferral directive,
    that complete gate set is deferred to the once-per-batch close.
- Files verified: Yes (new suite file is executable, registered, and both roster files parse).

## Impacts

- A `verify-touched.sh`/`run-all.sh` sweep under concurrent dispatch no longer reports either
  named suite as a spurious NEW failure, restoring the trust a NEW count is meant to carry.
- The new guard suite runs on every future sweep that touches either named suite (or the guard
  itself), catching a regression of either the ordering race or the fixed-path collision before
  it reaches a live multi-task batch.

## Follow-ups

- Two adjacent defects were deliberately left out of this task's scope and recorded in its
  research/plan as follow-ups: the `/tmp/caseN.stderr` paths in
  `test-orchestrate-check-dispatch-fresh.sh` (can still collide between two simultaneous
  sweeps), and the bare `window_start=$(now_ts)` captures in
  `test-orchestrate-cycle-postflight.sh`.
- The deployed-tree-wide `lint-unit-integration-boundary.sh` reading (16 violations across 274
  suites post-redeploy, all in other extensions' suites with no row in core's
  `suite-classification.data`) is a pre-existing, deploy-architecture condition spanning
  multiple extensions, outside this task's scope; logged via `issue-record.sh` (class "gate
  collision") and left to the once-per-batch `verify-deploy.sh` close.

## References

- Plan: `specs/907_flaky_suites_under_concurrent_sweep/plans/01_concurrent-sweep-suite-isolation.md`
- Research: `specs/907_flaky_suites_under_concurrent_sweep/reports/01_concurrent-sweep-fixture-contention.md`
- Phase 1 commit: `7d8797e60` ("task 907 phase 1: Remove the ordering race and the fixed paths")
- Phase 2 commit: `c8d790c5f` ("task 907 phase 2: Land the concurrent-pair regression guard")
