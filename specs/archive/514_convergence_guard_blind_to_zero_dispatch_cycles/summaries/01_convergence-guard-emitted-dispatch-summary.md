# Implementation Summary: Task #514

- **Task**: 514 - Convergence guard blind to zero-dispatch cycles
- **Status**: [COMPLETED]
- **Started**: 2026-11-27T00:00:00Z
- **Completed**: 2026-11-27T03:45:00Z
- **Effort**: ~4 hours
- **Dependencies**: None (declared file_scope overlapped #420 and #487; serialized mechanically by the admission gate's file-scope collision deferral)
- **Artifacts**: plans/01_convergence-guard-emitted-dispatch.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

The `## Convergence guard` block in `orchestrate-cycle-plan.sh` compared the cycle's read-only
lock-probe result (`probed_dispatch`) against a zero threshold, when seven downstream narrowing
paths (admission defer, acquire-time lock failure, acquire error, build failure, identity-seq
mismatch, the identical-dispatch halt, and an H1 hard-mode phase-selection refusal) could still
exclude every probed survivor before a dispatch row was ever built. On that whole stall class the
guard's `else` branch reset `.consecutive_no_dispatch_cycles` to 0 even though the cycle emitted
nothing, making `stop_reason="convergence_guard"` unreachable and leaving the loop to spin until
an operator intervened. This task re-sites the guard as a function evaluated at each of the two
terminal emit sites (dry-run and live) against that path's own fully-populated
`out_dispatch_rows`, refreshes the guard's self-contradicting `stop_message`, adds the guard's
first regression coverage, and corrects two doc passages that asserted the superseded predicate.

## What Changed

- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` — the guard's `if`/`else`
  block became a `convergence_guard_evaluate()` function at the same position (narrative comment
  updated in place), predicate switched from `probed_dispatch` to `out_dispatch_rows`/
  `eligible_tasks`, and two calls added immediately before the dry-run and terminal
  `emit_and_exit` calls respectively. The function sets `stop_reason`/`stop_message` and the
  persisted counter only — it never calls `emit_and_exit` itself, so the live site's
  `.cycle_count` write, batch-gate-pending marker, and close-battery-obligations block all still
  run ahead of it. `stop_message` now names every exclusion class the guard covers.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` — new Group 40,
  covering Cases A-G (build-failure exclusion, acquire-time exclusion, the legitimate reset,
  the now-reachable stop verdict, the dry-run path, an aux-only composition, and an H1
  hard-mode refusal). All seven cases are genuine discriminators against the superseded
  predicate. 487 passed, 0 failed (472 baseline + 15 new assertions).
- `agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md` — the
  "Relationship to the existing convergence guard" paragraph restated to describe what the
  guard now does (compares the emitted dispatch set, covering every zero-dispatch cause) while
  preserving its point that the forward-progress invariant is a separate, independently
  detected legibility layer.
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` — the
  `consecutive_no_dispatch_cycles` field semantics corrected to the real increment/reset
  conditions, including the aux-only-counts-as-zero note.
- `agent-system/extensions/core/index-entries.json` — regenerated line-count entry for
  `batch-orchestration-guardrails.md` (declared 2345 -> 2348), a mechanical consequence of the
  Phase 3 doc edit.
- Regenerated `.claude/` deploy tree (gitignored, not a tracked artifact) via
  `deploy-headless.sh`; all four touched files' deployed mirrors confirmed byte-identical to
  the source store.

## Decisions

- Re-site, don't duplicate: the guard's evaluation moved to a function called from both
  terminal emit sites, rather than inlining two copies of the predicate logic.
- The function sets globals only and never calls `emit_and_exit` itself, so it cannot skip the
  live site's trailing side-effect blocks on the cycle it fires.
- An aux-only composition counts as no dispatch, inherited for free from reusing
  `out_dispatch_rows` — consistent by construction with the pre-existing `plan_cache` write
  guard's identical predicate.
- The identical-dispatch halt's cycle now also increments this counter (deliberate: that cycle
  genuinely emitted nothing, and the halt sets no `stop_reason`, so no verdict collision arises).

## Plan Deviations

- **Phase 2, Case E altered**: the plan's literal Case E assertion (a `--dry-run` cycle with the
  counter pre-seeded to 2 on disk should reach `.stop.reason == "convergence_guard"`) is
  unreachable by construction, verified empirically: `orchestrate-cycle-plan.sh`'s `mt_json`
  initializer gates its READ of the mt_state_file on `dry_run != true` — the same condition
  `mt_save()` already gates its WRITE on — so `--dry-run` never reads a pre-existing counter
  value, not only never persists one. A single dry-run invocation can therefore only move the
  in-memory counter 0 -> 1, never reach the threshold of 3, regardless of this task's own fix;
  this is pre-existing, unrelated behavior. Case E was implemented to pin the corrected,
  actually-true behavior instead (guard reached, dispatch empty, deferred non-empty, no stop
  verdict, on-disk file byte-identical before/after). Recorded via `issue-record.sh` (class:
  "plan premise defect", severity: minor) and in the test file's own in-place comment.
- No other deviations. Cases F and G (marked best-effort in the plan) were both constructible
  from existing suite fixtures with no fallback needed.

## Verification

- Build: N/A (bash scripts; `bash -n` passed on every edited script)
- Tests: Passed — `test-orchestrate-cycle-plan.sh` 487/487 (source store and deployed copy both
  confirmed), `verify-touched.sh` over all four touched paths: 28/28 suites passed, 0 owed
- Files verified: Yes — byte-identity confirmed for all four deployed mirrors

## Impacts

- `stop_reason="convergence_guard"` is now reachable for every zero-dispatch stall class,
  including the dominant real-world acquire-time lock conflict, closing the defect that
  previously required an operator to notice and kill a spinning `/orchestrate` run.
- The guard's `stop_message` now accurately names the exclusion classes an operator should
  investigate, rather than pointing primarily at the self-modification tie-breaker.
- No change to the threshold (3), the `stop_reason` token, the probe/acquire split, the
  `plan_cache` write guard, or `emit_and_exit`'s own contract — all explicitly out of scope and
  confirmed byte-unchanged.

## Follow-ups

- None required for this task's own scope. The two deploy-headless.sh fast-gate findings
  observed during Phase 4 (a pre-existing, untracked stray file's task-reference hit, and a
  load-correlated gate24 timeout) are both confirmed unrelated to this task's four touched
  files; the complete gate set is deferred to the orchestration's batch close per this
  dispatch's Batch Gate Deferral directive, not re-run independently here.

## References

- Plan: specs/514_convergence_guard_blind_to_zero_dispatch_cycles/plans/01_convergence-guard-emitted-dispatch.md
- Research: specs/514_convergence_guard_blind_to_zero_dispatch_cycles/reports/01_convergence-guard-blind-spot.md
- Issue log: specs/514_convergence_guard_blind_to_zero_dispatch_cycles/issues.jsonl
- Phase handoffs: specs/514_convergence_guard_blind_to_zero_dispatch_cycles/handoffs/
