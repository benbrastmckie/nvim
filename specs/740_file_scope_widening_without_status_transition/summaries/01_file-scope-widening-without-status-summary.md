# Implementation Summary: Task #740

- **Task**: 740 - file_scope widening without status transition
- **Status**: [COMPLETED]
- **Started**: 2026-11-30T14:10:00Z
- **Completed**: 2026-11-30T15:20:00Z
- **Effort**: ~1 hour
- **Dependencies**: None
- **Artifacts**: plans/01_file-scope-widening-without-status.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Added a no-status-transition `file_scope` widening call to `update-task-status.sh`
(`preflight <N> implement --file-scope-add`), and gated the finalizing
`postflight <N> implement` write so it refuses (with a new exit code and a non-blocking
`STATE_SYNC_DIVERGENCE` defect record) unless it carries a cooperative lead-side signal every
legitimate lead-side issuer now exports. Updated the implementation-agent contract and three
standards files to name the widening call as the sanctioned mid-dispatch remedy, and deployed
the source-store changes into this repository's own `.claude/` tree.

## What Changed

- `agent-system/extensions/core/scripts/update-task-status.sh` — widened the `--file-scope-add`
  allow-list to accept `preflight:implement` (status-no-op merge on an already-`implementing`
  task; a real transition plus a non-no-op NOTICE otherwise); added the "PHASE 0.4" lead-call
  gate (exit 8, non-blocking `system-defect-record.sh` call) before PHASE 0.5/0.6; documented
  exit code 8 and both new environment variables in the header.
- `agent-system/extensions/core/scripts/skill-base.sh`,
  `agent-system/extensions/core/scripts/command-gate-out.sh`,
  `agent-system/extensions/core/scripts/reconcile-task-status.sh`,
  `agent-system/extensions/core/scripts/orchestrator-postflight.sh` — exported
  `UPDATE_TASK_STATUS_LEAD_CALL=1` as a prefix assignment on every legitimate
  `postflight <N> implement` issuer (11 invocation sites total, including 7 in
  `reconcile-task-status.sh`, not the plan's hypothesized 6).
- `agent-system/extensions/core/scripts/tests/test-update-task-status.sh` — rewrote Case 11's
  11f sub-case (the exact pair it used to pin as rejected is now accepted) and added Case 19
  (the status-no-op branch) and Case 20 (the lead-call gate, a-e); repaired three further
  pre-existing direct `postflight implement` calls (Cases 5, 6, 7) with the new prefix. Suite:
  103 passed, 0 failed (baseline 85).
- `agent-system/extensions/core/scripts/tests/test-postflight-deploy-gate.sh` and
  `agent-system/extensions/core/scripts/tests/test-postflight-landing-gate.sh` — unplanned
  touches: both predate the new gate and call `postflight implement` directly; repaired with the
  same `UPDATE_TASK_STATUS_LEAD_CALL=1` prefix (29/0 and 34/0 respectively).
- `agent-system/extensions/core/agents/general-implementation-agent.md` — repaired the
  Containment Self-Check's "Mechanical follow-up-commit trigger" remedy (at both its
  per-objective and per-phase sites) to the correct two-step form: widen `file_scope` with the
  new call FIRST, then issue the scoped follow-up commit (a bare follow-up commit alone is
  vetoed by `git-commit-scoped.sh`'s own V10 containment guard against the still-unwidened
  scope); added a new MUST NOT item prohibiting direct invocation of the finalizing postflight
  write.
- `agent-system/extensions/core/context/standards/git-staging-scope.md` — added the mid-dispatch
  consumer point alongside the existing end-of-task one, with the V10-veto rationale.
- `agent-system/extensions/core/context/formats/return-metadata-file.md` — corrected the
  `proposed_file_scope` field spec's "no second state.json writer" statement to describe the
  complementary mid-dispatch consumer.
- `agent-system/extensions/core/context/standards/postflight-tool-restrictions.md` — added a
  "Mechanical Enforcement" subsection naming the gate, signal, exit code, and defect class.
- A regenerated deployed `.claude/` tree (`deploy-headless.sh`, run twice;
  `RESULT=landed_verify_clean`, 42/0 both times).

## Decisions

- Placed the gate as "PHASE 0.4" (after the opt-in PHASE 0 `--phase-check` backstop, before
  PHASE 0.5), rather than restructuring the existing numbered-phase convention.
- Used `--attributed-path` for the `system-defect-record.sh` call instead of the plan's named
  `--attributed-path-fallback`: live inspection found the fallback flag is never a valid sole
  Signal B source. Also added the required `--message` flag the plan's task list omitted.
- Confirmed the Scope Hypothesis for Phase 4's agent-file edit (only
  `general-implementation-agent.md`) and for the two substantively-affected `context/` files
  (a third incidental grep match, `user-decision-contract.md`, needed no edit — a passing
  cross-reference, not a statement about `proposed_file_scope`'s own contract).

## Plan Deviations

- **Phase 1** verify-touched.sh scoped-battery bullet: substituted the direct suite invocation
  (94/0, then 103/0) plus a manual `--dry-run` probe, since `verify-touched.sh` unconditionally
  prefers the deployed (pre-deploy stale) `run-all.sh` over the source store.
- **Phase 2** Scope Hypothesis: 7 `reconcile-task-status.sh` issuer lines wired, not the
  hypothesized 6.
- **Phase 3**: `system-defect-record.sh` call used `--attributed-path` + `--message` instead of
  the plan's `--attributed-path-fallback` alone (script contract correction). Unplanned touch:
  `test-postflight-deploy-gate.sh` (10 pre-existing invocations repaired).
- **Phase 5**: unplanned touch: `test-postflight-landing-gate.sh` (surfaced only after deploy,
  since that suite tests the deployed tree directly with no source-store-first override).

## Verification

- Build: N/A (no build system)
- Tests: `test-update-task-status.sh` 103/0; `test-skill-base-lifecycle.sh` 72/0;
  `test-reconcile-handoff-status.sh` 20/0; `test-gate-out-self-attribution.sh` 11/0;
  `test-postflight-deploy-gate.sh` 29/0; `test-postflight-landing-gate.sh` 34/0;
  `test-lint-agent-contracts.sh` 61/0; `test-lint-agent-contracts-heartbeat.sh` 6/0.
  `check-task-references.sh` and `check-record-versioning.sh` both clean over the four edited
  contract/standards files.
- Files verified: Yes — end-to-end confirmed against the real task 740 record: the widening
  call merges `file_scope` with status unchanged; the unsignalled refusal exits 8, leaves
  `state.json` byte-unchanged, and appends one real `system_defect` row to `specs/events.jsonl`.
- `deploy-headless.sh` (×2): `RESULT=landed_verify_clean`, its own internal `verify-deploy.sh`
  pass: 42 checks, 0 failures, both times.

## Impacts

- An implementer that discovers a scope gap mid-dispatch now has a non-disruptive, no-status-
  transition remedy (`preflight <N> implement --file-scope-add`) instead of the only prior
  option (`postflight <N> implement`, which also completed the task).
- A dispatched agent's direct call to the finalizing `postflight <N> implement` write is now
  mechanically refused rather than relying on agent compliance with the pre-existing prose
  prohibition.
- Every pre-existing suite that calls `postflight implement` directly against either a
  source-store-overridden or deployed-tree fixture now needs the `UPDATE_TASK_STATUS_LEAD_CALL=1`
  prefix; a future such suite should add it from the start.

## Follow-ups

- None outstanding. The complete gate set (`verify-deploy.sh`'s full battery) is deferred to the
  once-per-`/orchestrate`-invocation batch close, per the dispatch's own Batch Gate Deferral
  directive — not owed by this task individually.

## References

- Plan: `specs/740_file_scope_widening_without_status_transition/plans/01_file-scope-widening-without-status.md`
- Progress files: `specs/740_file_scope_widening_without_status_transition/progress/phase-{1..5}-progress.json`
- Handoffs: `specs/740_file_scope_widening_without_status_transition/handoffs/phase-{1..5}-handoff-*.md`
- Issue log: `specs/740_file_scope_widening_without_status_transition/issues.jsonl`
