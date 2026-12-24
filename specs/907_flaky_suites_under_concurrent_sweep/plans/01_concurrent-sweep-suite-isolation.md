# Implementation Plan: Task #907

- **Task**: 907 - Make test-handoff-dispatch-identity.sh and test-orchestrate-recover-outcome.sh pass under a concurrent run
- **Status**: [IMPLEMENTING]
- **Effort**: 1.5 hours
- **Dependencies**: None
- **Research Inputs**: reports/01_concurrent-sweep-fixture-contention.md
- **Artifacts**: plans/01_concurrent-sweep-suite-isolation.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Both suites write a fixture file and only then capture `window_start=$(now_ts)`, while the script
under test rejects any file whose mtime is older than `window_start`. A whole-second tick landing
between the two turns a fresh fixture stale. `test-orchestrate-recover-outcome.sh` additionally
captures stderr in fixed `/tmp/caseN.stderr` files that another suite also writes. Phase 1 fixes
both suites; Phase 2 lands a guard that runs the pair concurrently and is proven to fail against
the unfixed suites. Done when the pair passes concurrently with the race forced on.

### Research Integration

The report's fixed-path finding and its ordering finding for the identity suite both hold. Two
points in it are corrected here, from probes run at planning time on scratch copies:

- **The recover-outcome suite has the ordering race too**, which the report does not mention.
  Forcing a 1.1s gap at the capture fails 6 of its 10 checks (cases 1-4, 7, 8), and the identity
  suite then fails 8 of 13. Scoping the stderr paths alone would leave this suite flaky.
- The report places the fixture's `git commit` inside the identity suite's race window.
  `commit_fixture` runs before the handoff is written, so the real window is only the `jq` write
  to the capture. The fix is the same.

The two named suites share no path with each other. The fixed-path collision partner is
`test-orchestrate-check-dispatch-fresh.sh`. A guard that merely runs the pair side by side would
therefore almost always pass on the unfixed code; hence the forced-delay design in Phase 2.

**Non-Goals**: changing either script under test, or `LOAD_SENSITIVE_BASENAMES` (serializing would
hide the defect); any redeploy. Two adjacent defects are left out and recorded in this task's
issue log as follow-ups: the `/tmp/caseN.stderr` paths in
`test-orchestrate-check-dispatch-fresh.sh`, which can still collide between two simultaneous
sweeps, and the bare `window_start=$(now_ts)` captures in `test-orchestrate-cycle-postflight.sh`.

## Decisions

- **Capture `window_start` before the fixture write, less 5 seconds.** Ordering removes the race
  however slow the host is. The margin covers a file mtime coming from the kernel's coarser clock,
  which can read slightly behind `date`. `$(( $(now_ts) - 5 ))` is already the prevailing form in
  `test-orchestrate-cycle-postflight.sh`.
- **The guard forces the race with a `date` shim on `PATH`** that sleeps 1.1s on exactly
  `date -u +%s`, then execs the real `date`. This makes detection deterministic. CPU load does
  not: 60 runs of the unfixed recover-outcome suite under 16 busy loops on a 24-core host
  produced no failure.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

### Phase 1: Remove the ordering race and the fixed paths [COMPLETED]

**Goal**: neither suite's verdict depends on elapsed time during fixture setup or on a path
outside its own `$WORKDIR`.

**Tasks**:
- [x] In `test-handoff-dispatch-identity.sh`'s `run_case()`, move the capture between
      `setup_sandbox` and `make_case_dir`, as `window_start=$(( $(now_ts) - 5 ))`. Add a short
      comment saying why it must precede the fixture write. *(completed)*
- [x] In `test-orchestrate-recover-outcome.sh`, for cases 1-4 and 6-8, move the capture above
      `write_meta` in the same form. Case 5 already uses `- 100` before its write; leave it.
      *(completed)*
- [x] In the same suite, replace every `/tmp/caseN.stderr` with `"$WORKDIR/caseN.stderr"`,
      including case 2's `grep` read-back. *(completed)*
- [x] Run both suites from the source store. *(completed: 13/13 and 10/10, same totals as
      before; case 3 still STALE HANDOFF, cases 2/5 still DISPATCH_SEQ MISMATCH)*

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's two paths; the selector, run once over both, returned test-handoff-dispatch-identity.sh,
test-handoff-reader-parity.sh, test-mint-dispatch-seq.sh, test-orchestrate-cycle-postflight.sh,
test-orchestrate-recover-outcome.sh and test-stall-reprompt-wiring.sh.

**Scope Hypothesis**: seven captures to move and eight `/tmp` redirects plus one read-back in the
recover-outcome suite, one capture in the identity suite. Confirm with
`grep -nE 'window_start=|/tmp/'` on both files before and after.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-handoff-dispatch-identity.sh` - capture order
- `agent-system/extensions/core/scripts/tests/test-orchestrate-recover-outcome.sh` - capture order, scoped stderr paths

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
  test-handoff-dispatch-identity.sh,test-orchestrate-recover-outcome.sh` is green with the same
  check totals as before (13 and 10). Use this source-store run as the evidence; the deployed
  `core` mirror is stale.
- Identity case 3 (3600s backdate) still reports `STALE HANDOFF`, and cases 2 and 5 still report
  `DISPATCH_SEQ MISMATCH`.
- `grep -n '/tmp/'` finds nothing in the recover-outcome suite.

---

### Phase 2: Land the concurrent-pair regression guard [COMPLETED]

**Goal**: a suite that runs the pair concurrently, demands both pass, and fails if either defect
returns.

**Tasks**:
- [x] Create `test-handoff-recover-outcome-concurrent.sh` (executable), using `lib/common.sh`'s
      `common_test_workdir_init` and pass/fail helpers. All output and the shim live in `$WORKDIR`.
      *(completed)*
- [x] Build the `date` shim, resolving the real `date` before altering `PATH`. Have it log each
      delayed call to a per-instance file. *(completed)*
- [x] Launch two instances of each suite at once with the shim on `PATH`, `wait` on each PID, and
      assert each exits 0. On failure, print that instance's `[FAIL]` lines. Assert each instance
      logged at least one delayed call, so the guard cannot pass vacuously if a suite stops using
      `date -u +%s`. *(completed)*
- [x] Run the same four instances once more without the shim, asserting exit 0. *(completed)*
- [x] Assert statically that neither suite redirects to a literal `/tmp/` path. The delay cannot
      force a path collision, so this check is what covers that defect. *(completed)*
- [x] Do not add an inner timeout; `run-all.sh` already bounds each suite. *(completed)*
- [x] Register the suite: a `manifest.json` entry beside `tests/test-handoff-reader-parity.sh`,
      and a tab-separated `unit` / `-` row in `suite-classification.data`. Leave the generated
      `suite-cost-hints.txt` alone. *(completed)*
- [x] Prove it fails on the unfixed suites: run its checks against copies of both taken from the
      commit before Phase 1, with `SCRIPT_DIR` in the copies pointed at the real `tests/`
      directory. Record the failing output in the summary. *(completed: all 4 shimmed instances
      exit 1 against the pre-Phase-1 copies -- see summary for the captured output)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: full

**Scope Hypothesis**: the guard costs about 20s; planning-time probes measured 10s for the four
shimmed instances. Measure it. `lint-unit-integration-boundary.sh` already reports 6 violations
for other suites with no classification row, so confirm at HEAD that the count does not rise.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-handoff-recover-outcome-concurrent.sh` - new guard suite
- `agent-system/extensions/core/manifest.json` - register the suite
- `agent-system/extensions/core/scripts/tests/suite-classification.data` - classification row

**Verification**:
- The guard is green on the fixed suites and red on the pre-Phase-1 copies, both demonstrated.
- `run-all.sh --only` from the source store is green over the guard, both named suites and
  `test-manifest-scripts-sync.sh`.
- `lint-unit-integration-boundary.sh` does not name the new suite.
- Scoped check over this phase's paths with `bash
  agent-system/extensions/core/scripts/verify-touched.sh`. The complete gate set, including the
  deployed-versus-source drift gates that need a redeploy, is deferred to the orchestration close.

## Testing & Validation

- [ ] Both named suites pass alone and concurrently, with and without the forced delay.
- [ ] The guard fails against the pre-Phase-1 suites.
- [ ] No previously green suite in the touched set regresses.
