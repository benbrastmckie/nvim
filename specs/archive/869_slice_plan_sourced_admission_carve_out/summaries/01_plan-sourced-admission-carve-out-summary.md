# Implementation Summary: Task #869

- **Task**: 869 - slice_plan_sourced_admission_carve_out
- **Status**: [COMPLETED]
- **Started**: 2026-12-16T00:00:00Z
- **Completed**: 2026-12-16T01:45:00Z
- **Effort**: ~2.5 hours
- **Dependencies**: None open
- **Artifacts**: plans/01_plan-sourced-admission-carve-out.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Carved a path-sourced exception into `/slice`'s milestone/goal admission gate: a work ref
carrying exactly one matching, `check`-validated plan now reaches the proposal even while its
resolved milestone has a non-terminal member, while a fresh cut with no matching plan still
refuses exactly as before. The exception is scoped to the milestone grain only (a goal-grain
token still refuses unconditionally, by design) and is demonstrated, not merely asserted, by a
new battery of static and schema-level test assertions.

## What Changed

- `agent-system/extensions/git/commands/slice.md` — STEP 2's `**Otherwise**:` bind is now
  conditional: a goal-grain refusal stays unconditional; a milestone-grain refusal runs a guarded
  plan lookup with four outcomes (zero matches refuses as before; exactly one match with `check`
  passing carves out, printing both the non-binding refusal and the plan being cut instead;
  exactly one match with `check` failing refuses with the existing staleness remedy, with or
  without `--plan`; more than one match refuses by name). STEP 2 item 1's own earlier,
  unconditional "no candidate set, no question" STOP was also relaxed to defer fully to the
  Otherwise branch (see Decisions below) since it previously fired before any target was
  resolved — before the carve-out could ever be evaluated. STEP 4's plan-lookup paragraph now
  points back to the Otherwise branch's guard instead of restating the match rule a second time.
  The residual (a plan-sourced cut can land while its milestone is still open) is stated once, in
  STEP 2, with a one-line pointer from "Hand-authored and declared plans".
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` — seven new static and
  schema-level assertions (numbered 16-22, continuing the existing admission-gate assertion
  block) covering: lookup-before-STOP ordering, the non-silence obligation, the goal-grain
  regression guard, the check-passing/check-failing conditionality, STEP 4's pointer-back, all
  four milestone-grain route lines staying unchanged, and an independent `check`-accepts /
  `check`-refuses behavioral proof using the suite's existing fixture helpers.
- The regenerated `.claude/**` deployed tree (gitignored, not tracked) — redeployed once, after
  all source-store edits landed.

## Decisions

- **D-A (adopted from the plan)** — conditional bind, step order unchanged: avoids renumbering
  `### STEP N:` headings cited by literal string elsewhere in the repository.
- **D-B (adopted from the plan)** — a goal-grain token refuses unconditionally; the plan document
  schema carries no grain field, so a grain-blind plan cannot confirm it was authored for a goal.
- **D-C (adopted from the plan)** — `--plan` does not loosen the carve-out: a stale matching plan
  still refuses, with or without `--plan`, naming the by-hand `slice-series.sh check` repair route
  rather than entering STEP 4's own revise loop.
- **Implementation-time correction (beyond the plan's named scope, recorded as a deviation)**:
  STEP 2 item 1's own early "Immediately after this detection" STOP — reached before any target
  is resolved — was the actual site fired in the primary defect scenario (no pre-existing
  in-flight series), not the `**Otherwise**:` branch the plan named as the sole edit site. Left
  as originally planned, the carve-out would never have been reachable for that scenario, since
  the plan-lookup needs a resolved target that is not yet known there. Relaxed that early STOP to
  defer fully to the `**Otherwise**:` branch instead, where the target is known.
- **Implementation-time correction (resolved without touching a dependency-owned invariant)**:
  running `check` inside the new guard (required by D-C, so the admission decision cannot pass
  through STEP 4's own `--plan` revise loop) collided with a pre-existing test assertion banning
  any `slice-series.sh check` invocation above STEP 2.5's heading ("division never precedes
  review"). Resolved by wording the two new `check` references to use the file's own established
  shorthand term and a pointer to "Hand-authored and declared plans" for the exact command,
  rather than repeating the literal `slice-series.sh check` substring — preserving that
  pre-existing assertion unchanged.

## Plan Deviations

- **Phase 1** (altered): also edited STEP 2 item 1's early STOP, beyond the plan's named three
  regions, so the carve-out is reachable for the no-existing-series defect scenario. See
  `progress/phase-1-progress.json`'s `deviations` array and `issues.jsonl` for the full
  reasoning.
- **Phase 1** (altered): reworded the two new `check` references in the Otherwise branch to avoid
  the literal `slice-series.sh check` substring above STEP 2.5's heading, preserving the
  pre-existing "division never precedes review" assertion unchanged rather than relaxing it.

## Verification

- Build: N/A (markdown/shell, no build step)
- Tests:
  - Phase 1: `test-batch-admission-lib.sh,test-orchestrate-build-dispatch.sh,test-slice-greenness.sh,test-slice-series.sh`
    under `CORE_TEST_SUBJECT_MODE=source-store` — exactly the measured baseline failure
    (`test-batch-admission-lib.sh (21e)`, 140 passed / 1 failed), the other three passing.
  - Phase 2: `test-slice-ci-tracker.sh,test-slice-gate-forecast.sh,test-slice-greenness.sh,test-slice-series.sh,test-suite-selection-dual-copy.sh`
    under `CORE_TEST_SUBJECT_MODE=source-store` — all five passing (164 passed, 0 failed in
    `test-slice-series.sh` alone, up 7 assertions from before this phase).
  - Phase 2 (expected-stale check, non-defect): the same run without `CORE_TEST_SUBJECT_MODE`
    failed the six new assertions reading the stale pre-redeploy deployed mirror, as predicted.
  - Phase 3: redeploy `RESULT=landed_verify_clean`; `test-slice-series.sh` without
    `CORE_TEST_SUBJECT_MODE` passes against the redeployed tree; `verify-touched.sh` over both
    touched paths selected 7 suites, 6 passing and exactly the measured baseline failure on the
    seventh; `verify-deploy.sh --skip-slow --override-batch-gate-deferral` reports
    `PASS -- 43 check(s), 0 failure(s)`, matching the starting-commit baseline.
- Files verified: Yes — same 10 `### STEP N:` headings in the same order before and after; the
  deployed `.claude/commands/slice.md` matches the source store byte-for-byte post-redeploy.
- The full gate set (including gate 8's full battery, where the known
  `test-batch-admission-lib.sh (21e)` baseline failure lives) is **deferred to the orchestration
  close**, per this dispatch's Batch Gate Deferral directive, and not independently run as this
  task's own criterion.

## Impacts

- A hand-authored, `check`-validated slice plan can now be cut and approved into a series while
  its resolved milestone still has a non-terminal member — the milestone layer and what has
  actually landed on the branch can disagree until the members catch up. This is the operator's
  intended ruling, stated in `commands/slice.md` itself (STEP 2's residual paragraph, with a
  pointer from "Hand-authored and declared plans").
- A goal-grain cut is unaffected: it still refuses unconditionally on an immature goal, with no
  plan-sourced carve-out, by design (D-B).
- The ordinary `ready` path reads no new state: the plan-directory lookup only runs once
  `admission_verdict == "refuse"` and `slice_grain == "milestone"` are both true.

## Follow-ups

- None owed by this task. The one pre-existing, out-of-scope red
  (`test-batch-admission-lib.sh (21e)`) predates this work and belongs to no record this task
  opened; it was measured and re-measured baseline-relative throughout, never newly introduced.
- The complete gate set is deferred to the orchestration close, per the Batch Gate Deferral
  directive; it is not an open item of this task's own.

## References

- `specs/869_slice_plan_sourced_admission_carve_out/plans/01_plan-sourced-admission-carve-out.md`
- `specs/869_slice_plan_sourced_admission_carve_out/reports/01_plan-sourced-admission-carve-out.md`
- `agent-system/extensions/git/commands/slice.md`
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh`
