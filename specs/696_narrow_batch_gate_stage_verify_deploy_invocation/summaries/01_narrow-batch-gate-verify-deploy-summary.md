# Implementation Summary: Task #696

- **Task**: 696 - Narrow the orchestration batch-gate stage's own verify-deploy invocation
- **Status**: [COMPLETED]
- **Started**: 2026-11-26T18:00:00Z
- **Completed**: 2026-11-26T19:50:00Z
- **Effort**: ~2 hours
- **Dependencies**: None blocking (serializing edges owed to tasks owning adjacent territory,
  per the plan's own Dependencies field; neither `scripts/verify-deploy.sh` nor
  `lib/suite-selection-lib.sh`/the suite-selection data files were touched, as the plan required)
- **Artifacts**: plans/01_narrow-batch-gate-verify-deploy.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Implemented all four phases of the plan: a deploy-tree overlap predicate that decides whether
`orchestrate-batch-gate.sh`'s shared verify-deploy battery runs the complete gate set
(`scope: "full"`) or a single corpus-matched gate (`scope: "narrowed"`, `--only-gate 10`); an
internal wall-clock bound (`BATCH_GATE_BATTERY_TIMEOUT_SEC`, default 1800s) on each
Capture/Confirm snapshot; a full amendment of `context/contracts/batch-gate-stage.md` recording
the new mechanism and the three rejected alternatives (`--skip-unchanged`, `--gate8-touched`, a
bare total no-op); and a redeploy with baseline-relative close verification.

## What Changed

- `agent-system/extensions/core/scripts/orchestrate-batch-gate.sh` — deploy-tree overlap
  predicate (`scopes_overlap()` against the batch's union of `invocation_modified_files`),
  `BATCH_GATE_NARROWED_ONLY_GATES` (default `10`) passed as `--only-gate` on both Capture and
  Confirm calls under `scope: "narrowed"`; `scope`/`narrowed_reason` fields on the `batch_gate`
  record; owed-sweep and open-close-obligation discharge both additionally gated on
  `scope == "full"`; a declared `closing_gate` command forces `scope` back to `"full"`
  (no `--only-gate` meaning against an arbitrary CLI); `BATCH_GATE_BATTERY_TIMEOUT_SEC` (default
  `1800`) wraps both the `verify-deploy.sh`-default and the `closing_gate`-declared snapshot via
  an `export -f`-based `_bg_bounded_snapshot` helper, synthesizing a label-stable, unattributed
  `[CLOSE-BATTERY-TIMEOUT]` finding on expiry.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-batch-gate.sh` — an
  args-logging verify-deploy stub variant, plus 7 new cases (29-35): narrowed scope passes
  `--only-gate 10` on both calls and still removes the marker; a deploy-tree-touching batch stays
  unnarrowed (no `--only-gate`, exactly twice); a narrowed clean run leaves `full-sweep-owed.jsonl`
  undischarged while a full clean run still discharges it; an empty `invocation_modified_files`
  map yields `scope: "full"`; a timed-out battery yields an unattributed timeout finding with no
  discharge and no leaked gate-lock; a narrowed clean run discharges no stale foreign marker or
  `close-battery-red.jsonl` row. Also added `lib/file-scope-overlap.sh` to the test sandbox's
  fixture copy list (a gap the new cases exposed). 84/84 cases pass.
- `agent-system/extensions/core/context/contracts/batch-gate-stage.md` — amended Trigger,
  Suite-Level Narrowing Convergence, Owed-Sweep Discharge, Open Close Obligations, Evidence Base,
  and Detachment Mechanics; added a new "The Narrowed Tier" subsection; recorded all three
  rejected alternatives in Decisions Carried as Contract.

## Decisions

- A declared `verification_scope.closing_gate` command never receives the narrowed
  `--only-gate` tier — `scope` is forced back to `"full"` whenever one is declared, independent
  of the deploy-tree predicate's own verdict, since an arbitrary repository-specific CLI has no
  notion of `--only-gate`. Not addressed by the research/plan (the `closing_gate` mechanism
  landed via a different task between the report and plan dates); decided during implementation.
- The wall-clock bound uses `export -f <function>` + `timeout N bash -c '"$fn" "$@"'` rather than
  the plan's literal prescription of sourcing `lib/common.sh`/`lib/deploy-baseline-lib.sh` in the
  child shell. Both candidate functions are self-contained (no dependency on any other sourced
  library function), so exporting the function by name avoids the `read -d ''`-heredoc-under-
  `set -e` hazard entirely rather than routing around it; confirmed working by direct test before
  landing. Recorded as a deviation in `progress/phase-2-progress.json` and annotated inline in
  the plan.
- The synthesized `[CLOSE-BATTERY-TIMEOUT]` finding's text is deliberately label-independent
  (identical whether Capture or Confirm timed out) — the Confirm step intersects by exact line
  match, so a label-varying line would never reproduce itself and would be silently dropped as
  flaky instead of staying blocking.
- Phases 1 and 2 landed in one combined commit (not two), since both edit the same Capture/Confirm
  region of one script and the plan itself anticipated this ("Phases 1 and 2 edit the same
  Capture/Confirm region of one script").

## Plan Deviations

- **Phase 2, task "Wrap each ... in `timeout ... bash -c '...'`, sourcing lib/common.sh and
  lib/deploy-baseline-lib.sh in the child shell"**: altered to `export -f` + direct call. See
  Decisions above for the full rationale.
- **Phases 1 and 2 commit granularity**: landed together in one commit rather than two separate
  phase commits, because the diffs are interleaved in the same function bodies (plan-anticipated
  shared-region constraint).
- **Testing & Validation addendum (Case 35)**: discovered during Phase 4's own checklist review
  that the plan's top-level `## Testing & Validation` section named a case ("a clean narrowed run
  removes no stale foreign marker and discharges no close-battery-red.jsonl row") not yet covered
  by Phase 1's test additions. Added, redeployed, and re-verified before closing.

## Verification

- Build: N/A (shell scripts + markdown)
- Tests: `test-orchestrate-batch-gate.sh` 84/84 passing (from both source store and deployed tree)
- Files verified: Yes — deployed copies of all three changed files confirmed byte-identical to
  the source store via `diff -q`
- `shellcheck`: clean on both changed shell files (only the two pre-existing SC1091 info notes,
  confirmed unchanged from the pre-edit baseline, remain)
- `deploy-headless.sh`: 41/41 checks passed, 0 failures
- Baseline-relative close: `tests/test-gate-lock.sh` 27/27 green (not exempt, confirmed still
  green — no regression); `tests/test-lint-unit-integration-boundary.sh` unchanged at 14
  passed/1 failed/4 violations (the plan's own stated pre-existing baseline, re-confirmed
  byte-for-byte)
- The complete, unnarrowed gate battery is explicitly deferred to the orchestration close (this
  task's own Batch Gate Deferral directive), never run independently in this dispatch

## Impacts

- A specs-only `/orchestrate` batch's shared verify-deploy stage now substitutes a single gate
  (`--only-gate 10`) for the full battery, closing the measured 45-minute/18-minute-floor waste
  this record was opened against — without weakening the non-negotiable invariant that the
  complete gate set still runs, once, for any batch that does touch the deploy tree (deferred,
  never forgiven).
- A runaway Capture/Confirm battery now surfaces as a bounded, loud, blocking, unattributed
  finding (`BATCH_GATE_BATTERY_TIMEOUT_SEC`, default 1800s) instead of unbounded detached wall
  clock.
- `context/contracts/batch-gate-stage.md` and the landed code now agree exactly on the narrowing
  shape and the rejected alternatives.

## Follow-ups

- None from this task's own scope. Adjacent, independently-owned territory recorded by the
  dispatch (suite/gate wall-clock cost consumer; suite-selection map population for narrowing)
  remains untouched, as the plan's Non-Goals required.

## References

- Plan: `specs/696_narrow_batch_gate_stage_verify_deploy_invocation/plans/01_narrow-batch-gate-verify-deploy.md`
- Report: `specs/696_narrow_batch_gate_stage_verify_deploy_invocation/reports/01_narrow-batch-gate-verify-deploy.md`
- Changed files: `agent-system/extensions/core/scripts/orchestrate-batch-gate.sh`,
  `agent-system/extensions/core/scripts/tests/test-orchestrate-batch-gate.sh`,
  `agent-system/extensions/core/context/contracts/batch-gate-stage.md`
