# Implementation Summary: Task #776

- **Task**: 776 - Battery invocation cost profile and fix
- **Status**: [COMPLETED]
- **Started**: 2026-12-06T11:00:00Z
- **Completed**: 2026-12-06T14:50:00Z
- **Effort**: ~4 hours (dominated by detached, contention-affected shell-battery wall clock, not agent compute)
- **Dependencies**: None (the serializing edge runs FROM the suite-corpus record TO this one, not the reverse)
- **Artifacts**: plans/01_battery-invocation-cost-fix.md (this implementation), reports/01_invocation-cost-profile.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Landed all three decisions the plan identified as pinning the agent-system shell battery's
per-orchestration cost: a per-call-site `--skip-unchanged` cache opt-in at the batch-gate stage's
Capture/Confirm, a periodic full-sweep cadence compensating for `--gate8-touched` suite-level
narrowing, and a standing battery-entry census instrumentation that answers "how many times is
the battery entered, at what depth, with what spawn cost" — a question no prior probe in this
codebase could answer. All eight plan phases completed; the batch gate's attestation contract
(provisional-`[COMPLETED]` semantics, red-close demotion, owed-sweep discharge) verified intact
throughout.

## What Changed

- `agent-system/extensions/core/scripts/lib/deploy-baseline-lib.sh` — added
  `deploy_findings_census_record` and wrapped `deploy_findings_snapshot` with timing/depth/site
  derivation; added the `--allow-skip-unchanged` sentinel (per-call-site cache opt-in); fixed a
  census env-var leak into nested calls found live during measurement.
- `agent-system/extensions/core/scripts/lib/full-sweep-cadence-lib.sh` — new: the compensating
  cadence (recorder, staleness predicate, discharge helper, 24h default bound).
- `agent-system/extensions/core/scripts/orchestrate-batch-gate.sh` — census site/session
  attribution; `--allow-skip-unchanged --skip-unchanged` at Capture/Confirm; `--gate8-touched`
  narrowing gated on the cadence, with Confirm broadening to unnarrowed on a dirty Capture
  result; cadence recording/discharge wiring; new `batch_gate` JSON fields.
- `agent-system/extensions/core/scripts/report-battery-census.sh` — new: census reader/aggregator.
- `agent-system/extensions/core/scripts/tests/test-battery-census.sh` — new, 7 cases.
- `agent-system/extensions/core/scripts/tests/test-full-sweep-cadence.sh` — new, 16 cases.
- `agent-system/extensions/core/scripts/tests/test-deploy-baseline-lib.sh` — extended (sentinel cases).
- `agent-system/extensions/core/scripts/tests/test-orchestrate-batch-gate.sh` — extended from 35
  to 109 cases (cache opt-in, cadence wiring, gate8-touched narrowing, confirm-broadening).
- `agent-system/extensions/core/context/contracts/batch-gate-stage.md` — per-call-site ruling
  table (7 rows), amended Gate 8 convergence section, Full-Sweep Cadence section, Invocation
  Cost Instrumentation section.
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` — two new rows
  (census log, cadence ledger).
- `agent-system/extensions/core/context/patterns/orchestrate-batch-results-template.md` — OWED
  SWEEP line's new cadence-overdue annotation.
- `agent-system/extensions/core/manifest.json` — registered the four new files.
- `specs/776_battery_invocation_cost_profile_and_fix/records/*` — the before/after census,
  measurement logs, invocation census writeup, and `--timings` handoff to the suite-corpus record.

## Decisions

- `--skip-unchanged` adopted at Capture/Confirm (two absolute snapshots of one static tree,
  combined by intersection, never a before/after redeploy comparison — the asymmetric-cache-skip
  hazard cannot arise there) and kept unconditionally filtered at the five genuine pre/post
  callers (a real redeploy boundary sits between their snapshots).
- `--gate8-touched` adopted at the batch close, gated on a newly-built full-sweep cadence so
  narrowing never trades coverage for cost without a named compensator.
- The cadence recorder fires on EITHER narrowing axis (`scope: "narrowed"` or `--gate8-touched`
  applied), regardless of `gate_exit_code` — a design decision beyond the plan's own literal text,
  required to make "force the unnarrowed sweep after a red close" meaningful; discharge stays
  strictly gated on a clean, truly-full close.

## Plan Deviations

- Phase 3's sentinel/cache-arg edits were drafted and smoke-tested before Phase 1's own commit
  landed, so they were swept into Phase 1's commit rather than Phase 3's. No functional impact;
  recorded in issues.jsonl.
- Phase 2's "before" harness sourced the TRUE pre-fix `deploy-baseline-lib.sh` (extracted via
  `git show` from the starting commit) rather than the live working tree, which already carried
  the Phase 3 fix by the time Phase 2 ran — a direct consequence of the sequencing slip above.
- A real census env-var leak defect (site/session overrides inherited by nested
  `deploy_findings_snapshot` calls triggered inside a shell suite's own fixtures) was found live
  during Phase 6's own measurement and fixed in a dedicated commit before finalizing that
  phase's deliverables.
- A manifest.json registration for the two Phase 4 files was staged but never committed in
  Phase 4 (a progress-file bookkeeping gap, not a scope gap) — caught during Phase 8's
  pre-redeploy review and landed in a dedicated follow-up commit.
- A shellcheck SC1090 finding (6 occurrences, test-battery-census.sh's subshell-scoped sources)
  surfaced on Phase 8's first redeploy attempt and was fixed in a dedicated commit before the
  redeploy was re-run clean.

## Verification

- Build: N/A (shell scripts; no build step)
- Tests: `test-deploy-baseline-lib.sh` 42/42, `test-orchestrate-batch-gate.sh` 109/109,
  `test-full-sweep-cadence.sh` 16/16, `test-battery-census.sh` 7/7 — all passing.
- Files verified: Yes. Post-redeploy: Gate 5 (declared-vs-deployed parity) and Gate 13
  (whole-tree orphan detection) PASS absolutely; Gate 3 (doc-lint) passes; the complete,
  unnarrowed `verify-deploy.sh` battery shows zero NEW findings beyond this task's own
  consistently-documented pre-existing baseline (gate20 eager-load drift; gate31
  `test-gate-cache-equivalence.sh`/`test-verify-deploy-context-budget.sh`; gate8
  `test-gate-lock.sh`/`test-lint-unit-integration-boundary.sh`).

## Impacts

- A future cost investigation can read `records/*` and the census log directly instead of
  re-deriving "no probe emits this" from scratch, as this task's own research phase had to.
- The suite-corpus-owning record (serialized AFTER this one) now has a real, if
  contention-affected, `--timings` profile (`records/timings-for-586.md`) as an input.
- The batch gate's own cost is measurably, if modestly, reduced (≈1.7–1.9% in contended
  conditions); the larger, more reliable value is structural — the fast path is now reachable at
  all, and `--gate8-touched`'s own narrowing (independent of cache warmth) addresses the
  dominant Gate 8 cost directly when the cadence permits it.

## Follow-ups

- The measured before/after delta was smaller than the research report's own optimistic framing
  predicted, with a root cause identified (concurrent tree edits between Capture and Confirm
  defeat Gate 8's cache-hit premise, since its `input_corpus` is the whole deploy tree) — worth
  a future, genuinely isolated re-measurement once no sibling task is concurrently dispatched.
- `session_id` resolves to `"unknown"` for the five non-batch-gate census call sites (by design,
  per D6's own scoping — two of those call sites sit in a concurrent sibling task's own declared
  territory this cycle); a future record could add session attribution there if a clean
  single-run isolation becomes valuable enough to justify editing those files.
- Two pre-existing, unrelated defects were found and logged during measurement
  (`test-lint-unit-integration-boundary.sh`'s classification gap;
  `test-gate-out-repair-reporting.sh` Case 6b's `SKILL_VALIDATE_FIXED_FILES` leak) — out of this
  record's own scope, recorded via `issue-record.sh`.

## References

- Plan: `specs/776_battery_invocation_cost_profile_and_fix/plans/01_battery-invocation-cost-fix.md`
- Report: `specs/776_battery_invocation_cost_profile_and_fix/reports/01_invocation-cost-profile.md`
- Records: `specs/776_battery_invocation_cost_profile_and_fix/records/*`
- Contract: `agent-system/extensions/core/context/contracts/batch-gate-stage.md`
