# Implementation Summary: Task #925

- **Task**: 925 - Suggest the dependency-closed sequence batch, not only the ready-now pool
- **Status**: [COMPLETED]
- **Started**: 2026-12-25T02:32:00Z
- **Completed**: 2026-12-25T04:40:00Z
- **Effort**: ~2.5 hours
- **Dependencies**: 924
- **Artifacts**: plans/01_dependency-closed-suggester.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

The next-batch suggester's primary candidate source now renders the maximal dependency-closed
subset of a milestone's whole authored union as its primary suggestion whenever that closure is
strictly larger than the ready-only union, predecessor-first and capped at `MAX_TASKS`, in both
of the suggester's candidate sources (the milestone-wide union and the single mechanical
fallback criterion). The ready-now pool survives as its own labelled, secondary line. Four
documents that previously described the ready-only contract now state the new doctrine. All
four plan phases completed and are committed.

## What Changed

- `agent-system/extensions/core/scripts/lib/task-readiness-lib.sh` — added `DISPATCHABLE_SET` /
  `task_is_dispatchable()`, `DEP_EDGES`/`DEPENDENTS_OF` adjacency, `closed_milestone_task_ids_json()`,
  `out_of_batch_nonterminal_predecessors()` (finding (h)'s shared predicate),
  `compute_dependency_closure()` (upward/downward fixed-point pull, in-flight-predecessor-only
  restriction, dependency-closed-definition prune, deterministic cycle exclusion,
  predecessor-first ordering via Kahn's algorithm), and `dependency_closure_capped()` (the
  closure-preserving cap entry point).
- `agent-system/extensions/core/scripts/lint/lint-roadmap-batch-proposals.sh` — finding (h)'s
  inline jq program replaced by a call to `out_of_batch_nonterminal_predecessors()`.
- `agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh` — both candidate
  sources (`suggest_from_roadmap_batches()`, `mode_next_batch()`'s mechanical fallback loop) now
  compute and conditionally render the closure; `run_candidate_round()` gained a
  closure-preserving shrink cascade; the conflict-free-subset second pass now preserves
  predecessor-first order; `render_diagnostics_footer()` gained a closure-width-vs-ready-width
  segment; `_render_omission_reasons()` gained honesty-preserving `RENDERED_SET_LOOKUP` wiring;
  the empty-ready-pool bail-out in `mode_next_batch()` was reordered to run after
  `suggest_from_roadmap_batches()`.
- `agent-system/extensions/core/scripts/tests/test-task-readiness-lib.sh` — 8 new fixtures
  (p)-(v) for the closure derivation (chain closure, in-flight predecessor, isolated
  implementing task dropped, hold-predecessor cascade, closed-milestone exemption,
  closure-preserving cap in two parts, cycle termination).
- `agent-system/extensions/core/scripts/tests/test-orchestrate-suggest-next-batch.sh` — fixtures
  (s) and (cc) updated per Decision 4 (both are now closure-widened renders); two new
  integration-level fixtures (zz1) MAX_TASKS cap, (zz2) closed-milestone exemption.
- `agent-system/extensions/core/commands/next.md`,
  `agent-system/extensions/core/skills/skill-next/SKILL.md`,
  `agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md`,
  `agent-system/extensions/core/context/contracts/conclusion-stage.md` — the new doctrine stated.
- `agent-system/extensions/core/index-entries.json` — `line_count` refreshed for the two edited
  context files (575→591, 2569→2590).
- The deployed `.claude/**` tree — redeployed twice (the second pass after fixing 5 new
  shellcheck findings the first pass's edits had introduced).

## Decisions

- Decision 1's closure scope (present, non-terminal, not hold/blocked/roadmap_ext_blocked) is
  computed as `DISPATCHABLE_SET`, distinct from `READY_SET`; an `implementing`/`partial` member
  is in scope but survives the closure only as a justified predecessor.
- Downward pull requires a genuine connectivity condition (at least one dependency already in
  the growing closure) beyond the literal "all dependencies resolve" reading, to avoid absorbing
  an unrelated, already-ready task that merely has one completed dependency of its own.
- A dependency cycle is excluded deterministically (never included via an arbitrary fallback
  order) — discovered and fixed mid-phase after the literal task wording's "ascending order"
  cycle fallback conflicted with the plan's own stated requirement.
- `out_of_batch_nonterminal_predecessors()` (finding (h)'s shared predicate) is kept narrower
  than, and separate from, `compute_dependency_closure()`: finding (h) must still report a
  hold/blocked predecessor as a defect, which the closure deliberately excludes rather than
  reports.

## Plan Deviations

- **Phase 1**: `closed_milestone_task_ids()` was named `closed_milestone_task_ids_json()`
  instead (returns a JSON array, matching both consumers' actual needs). A second cascading-
  exclusion rule (the "dependency-closed definition" prune, rule (b)) was added alongside the
  in-flight-predecessor restriction inside the same fixed-point filter — not an explicit task
  bullet, but required for Decision 1's "cascade their exclusion to their dependents" sentence to
  actually hold (fixture (s) at the lib level covers it).
- **Phase 2**: `mode_next_batch()`'s empty-ready-pool bail-out had to move to run AFTER
  `suggest_from_roadmap_batches()` rather than before it — a chain-shaped graph can have a
  globally empty ready pool and still render via the closure. A latent Phase 1 gap (a seed
  member entirely outside `DISPATCHABLE_SET`, e.g. `blocked` with no dependencies, stayed in the
  closure since nothing caught it) was found and fixed by fixtures (n)/(q) in this suite once the
  mechanical-fallback wiring exercised that code path; fixed via a new rule (a2) in
  `_closure_apply_inflight_restriction()`. The sixth named fixture type — "a member deferred
  mid-round taking its dependents out with it" as a suggester-level, end-to-end integration
  fixture (a real `orchestrate-batch-admit.sh` `session_active` defer via a live `task-lock.sh`
  queue entry) — is deferred to a future task; the cascade mechanism itself is covered at the
  unit/code-path level and by the full suite staying green after it was added.
- **Phase 4**: the first redeploy pass surfaced 5 NEW shellcheck findings (SC2207/SC2034) this
  task's own Phase 1/2 edits had introduced; fixed in a forward commit (no revert), then
  redeployed a second time, landing clean at the baseline's 3 translation-only, zero-Rule-R
  figure.

## Verification

- Build: N/A (bash/markdown)
- Tests: Phase-scoped suites all PASSED (source-store true-read in Phases 1-2, deployed-copy
  true-read in Phase 4); see the per-check comparison below.
- Files verified: Yes

### Per-Check Comparison Against the Measured Baselines Table

| Check | Baseline (plan time) | This task's result | Disposition |
|---|---|---|---|
| Gate 3 (doc-lint) | FAIL — 3 issues, all `translation`, zero Rule R | FAIL — 3 issues, all `translation`, zero Rule R | **Baseline-unchanged, exactly** |
| Gate 7 (routing wiring) | FAIL — 275 passed, 2 failed, both `translation` | Re-confirmed identical 2 `translation` failures after redeploy | **Baseline-unchanged** |
| Gate 9 (postflight boundary) | FAIL — 35 checked, 1 violation (`skill-typst-research/SKILL.md`) | Re-confirmed identical 1 violation after redeploy | **Baseline-unchanged** |
| Gate 22 (shellcheck) | Not separately itemized in the baseline table (part of the 44-check fast-gate sweep) | 5 NEW findings surfaced from this task's own Phase 1/2 edits, fixed in a forward commit before the final redeploy | **Fixed, not deferred — 0 findings at close** |
| Gate 8 / suite corpus | 156 passed, 5 failed (1 expected, 4 NEW: `test-gate-cache-equivalence.sh` expected; `test-orchestrate-unwind-dispatch.sh`, `test-routing-resolution.sh`, `test-run-all-selection.sh`, `test-verify-deploy-context-budget.sh` NEW) | `verify-touched.sh`'s broad `index-entries.json`-driven widening surfaced 2 of those same already-known NEW failures (`test-routing-resolution.sh`, `test-verify-deploy-context-budget.sh`); neither is new relative to this task | **Baseline-unchanged — confirmed pre-existing, not introduced by this task** |
| The 9 suites this task touches | All 9 PASSED at baseline | All 9 PASSED against the deployed copy (one of the 9, `test-orchestrate-suggest-next-batch.sh`, carries a known PRE-EXISTING environment-load flake on fixture (i), orthogonal to this task's own changes, reproduced both passing and failing on identical code) | **Asserted absolutely — 9/9 green on a clean run** |
| Eager-context ceiling | 81,499 B | 81,499 B, unchanged | **Confirmed identical** |
| Complete gate set (full `verify-deploy.sh`) | FAIL, 4 of 44 at `--only-gate 1..32` | Deferred to the once-per-invocation batch close (this orchestration's own batch-gate-pending marker defers an unfiltered run, exactly as at plan time) | **Deferred, never forgiven — per `context/contracts/batch-gate-stage.md`** |

## Impacts

- `/next` and the conclusion stage's Step 7 now agree on the dependency-closed primary rendering
  doctrine, sharing one derivation (`task-readiness-lib.sh`'s `compute_dependency_closure()`).
- An explicit `/orchestrate` invocation's own admission semantics are completely unaffected —
  `orchestrate-cycle-plan.sh` and `orchestrate-batch-admit.sh` were not touched.
- A chain-shaped roadmap batch now surfaces its genuinely dispatchable sequence as the primary
  suggestion rather than a width-1 render, matching what `/orchestrate` can actually run in one
  dependency-aware invocation.

## Follow-ups

- A dedicated suggester-level integration fixture for "a member deferred mid-round (a genuine
  `orchestrate-batch-admit.sh` `session_active` defer via a live `task-lock.sh` queue entry)
  taking its dependents out of the rendered set with it" was deferred — see Plan Deviations.
  The underlying cascade mechanism (inside `run_candidate_round()`) is implemented and covered
  at the unit/code-path level.
- `test-routing-resolution.sh` and `test-verify-deploy-context-budget.sh` remain failing,
  unrelated to this task (already NEW at this task's own plan-time baseline) — carried forward
  for whichever task owns closing that gap.

## References

- `specs/925_suggest_the_dependencyclosed_sequence_batch_not_on/reports/01_dependency-closed-suggester.md`
- `specs/925_suggest_the_dependencyclosed_sequence_batch_not_on/plans/01_dependency-closed-suggester.md`
