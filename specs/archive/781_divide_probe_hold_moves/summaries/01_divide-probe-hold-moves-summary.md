# Implementation Summary: Task #781

- **Task**: 781 - Divide, probe and hold-until moves wired end to end
- **Status**: [COMPLETED]
- **Started**: 2026-12-06T00:00:00Z
- **Completed**: 2026-12-07T04:40:00Z
- **Effort**: ~10 hours
- **Dependencies**: 780 (landed)
- **Artifacts**: plans/01_divide-probe-hold-moves.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Filled the three refused-by-name route-verdict slots (`probe`, `divide`, `hold_until`) in
`orchestrate-cycle-plan.sh`'s `apply_route_verdict_policy()`. Each move is now accepted rather
than refused: `probe` schedules one bounded aux question with a one-cycle emission latency and
threads its answer into the following plan dispatch; `divide` creates child tasks with live
`blocked`-status dependency edges onto the parent (never `expanded`); `hold_until` writes a
pending condition that a new once-per-cycle evaluator checks against five closed condition
kinds, lifting the hold automatically when met and surfacing a `human_only`/allowlist-rejected
condition in a new Needs Attention bullet class instead. Six phases landed sequentially (schema
surfaces, validator wiring, then one phase per move, then redeploy), all in the source store,
with a clean final redeploy.

## What Changed

- `agent-system/extensions/core/context/contracts/route-verdict.md` — three new payload/lineage
  subsections (probe `question`, divide `children`, `split_depth`); the `hold_until` evaluator
  pointer; corrected a stale "no orchestrator script acts on a verdict yet" sentence
- `agent-system/extensions/core/context/schemas/state-schema.json` — `route_verdict.question`,
  `route_verdict.children`, `projectEntry.split_depth`, `projectEntry.hold_until_condition`
- `agent-system/extensions/core/context/reference/state-management-schema.md` — field docs for
  the four new fields, including the Divide Lineage Field and extended Hold Fields sections
- `agent-system/extensions/core/context/standards/status-markers.md` — the `[HOLD]`
  machine-liftable carve-out (narrow, additive to the existing human-lift-only rule)
- `agent-system/extensions/core/merge-sources/claudemd.md` — the matching `[HOLD]` line amendment
- `agent-system/extensions/core/scripts/lib/route-verdict-vocabulary.sh` —
  `route_verdict_children_shape_ok`
- `agent-system/extensions/core/scripts/validate-return-meta.sh` / `validate-handoff.sh` — Check
  7 / Check 3c permitted-only-on checks for `question`/`children`; fixed a dormant jq bug in the
  pre-existing `condition`-permitted-only-on check in `validate-return-meta.sh`
- `agent-system/extensions/core/context/formats/return-metadata-file.md` — documented
  `question`/`children`; corrected the same stale "no action side" sentence
- `agent-system/extensions/core/agents/planner-agent.md` / `reviser-agent.md` — emission
  instructions for `question` (probe) and `children` (divide)
- `agent-system/extensions/core/scripts/orchestrate-build-aux-dispatch.sh` — fifth kind `probe`,
  `--probe-question`, the carrier prompt
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` — `MAX_PROBES`,
  `MAX_SPLIT_DEPTH`; the `probe`/`divide`/`hold_until` policy arms (acceptance, admission gates,
  accept-path side effects); the `.probe-result.json` carrier branch and `probe)` aux-emission
  arm; child-task creation via `state-write.sh --allocate-into`; the parent's live-`blocked`
  write; `evaluate_hold_until_conditions()` (all five condition kinds, the allowlist contract,
  the bare-hold carve-out); `held_on_condition_notices`
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` — `--probe-answer` and the
  new `## Probe Answer` dispatch section
- `agent-system/extensions/core/scripts/hold-conditions/README.md` — new allowlist-root contract
- `agent-system/extensions/core/context/patterns/hold-until-evaluation.md` — new pattern doc
- `agent-system/extensions/core/context/patterns/orchestrate-batch-results-template.md` — the new
  "Held on a condition" Needs Attention bullet class
- `agent-system/extensions/core/scripts/validate-state.sh` — `KNOWN_ENTRY_FIELDS` synced with the
  schema additions (`split_depth`, `hold_until_condition`)
- `agent-system/extensions/core/manifest.json` — `hold-conditions/README.md` added to
  `provides.scripts`
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` —
  `eager_load.baseline_bytes` moved 72700 → 75600 (dated ledger entry; see Decisions)
- `agent-system/extensions/core/index-entries.json` — line_count regen across all edited docs;
  new entry for `hold-until-evaluation.md`
- Test suites: `test-route-verdict-vocabulary.sh`, `test-validate-return-meta.sh`,
  `test-validate-handoff.sh`, `test-orchestrate-build-aux-dispatch.sh`,
  `test-orchestrate-cycle-plan.sh` — new fixtures for every move plus the dormant-bug regression

## Decisions

- Implemented the `hold_until` write/restore using `prior_status` (never `previous_status`,
  which is the different field divide/`/spawn`'s `blocked` status uses) — the plan's own Phase 5
  task bullet said "previous_status preserved," a wording slip against Decision 4's own prose
  and this codebase's established convention (`update-task-status.sh`'s own `preflight:hold`/
  `unhold`).
- `evaluate_hold_until_conditions()` runs once per cycle, before the eligibility loop, so a
  newly-lifted hold is also eligible and dispatched in the SAME cycle — confirmed directly via a
  standalone reproduction.
- The `probe` admission gate (`MAX_PROBES`) is checked and bumped exactly once, inside the policy
  acceptance arm, never re-checked in the aux-emission loop — re-checking there against an
  already-bumped counter would cancel the one probe just admitted (found and fixed during
  implementation).
- Divide's children are allocated via `state-write.sh --allocate-into` (one call per child,
  mutex-safe), never a hand-read/incremented `next_project_number`, mirroring
  `agents/meta-builder-agent.md`'s own precedent; each child creation uses `--audit-override`
  rather than a backlog-reconciliation audit, per Decision 5's "divide stays purely mechanical"
  ruling.
- Decision 6's "parent's own out-of-batch surfacing" needed no new code — it falls out for free
  from the existing out-of-batch non-terminal-predecessor classifier once the parent's own
  `dependencies[]` correctly names the children.
- Gate 20's eager-load-budget overage (2,845 B) was isolated to this task's own 147 B marginal
  contribution via a direct before/after measurement; the remainder predates and is untouched by
  this task's own work (concurrently-landed sibling edits in the same batch). Followed this
  field's own explicit, previously-established precedent for an unattributable pre-existing
  overage: a dated ledger entry plus a `baseline_bytes` move (72700 → 75600, rounded to the next
  100 B).

## Plan Deviations

- None (implementation followed plan). Several plan-prose inaccuracies were discovered and
  corrected during implementation (the Phase 1-5 verification text's "Gate 2" miscitation for a
  check that actually lives under gate 3; the Phase 5 task bullet's `previous_status`/
  `prior_status` wording slip) — these are documentation corrections to the plan's own prose, not
  changes to what was built; every task item was implemented as specified once corrected.

## Verification

- Build: N/A (bash/jq scripts and markdown docs; no build step)
- Tests: Passed — `test-orchestrate-cycle-plan.sh` (630+ cases across Groups 1-47),
  `test-orchestrate-build-aux-dispatch.sh`, `test-route-verdict-vocabulary.sh`,
  `test-validate-return-meta.sh`, `test-validate-handoff.sh`, `test-validate-state.sh`,
  `test-orchestrate-triage-classify.sh`, `test-status-vocabulary.sh`, `test-lint-agent-contracts.sh`
  all green against the source store throughout, and against the redeployed tree at Phase 6
- Files verified: Yes — `verify-deploy.sh --only-gate 1,2,3,4` passes 12/12 post-redeploy (the
  identical shape measured green at the plan's starting commit); `verify-touched.sh` over the
  full 26-path touched set selected 101 suites, all passing except one pre-existing, unrelated
  defect (see Follow-ups); `validate-context-index.sh` reports 323 entries, 0 errors post-redeploy

## Impacts

- `scripts/orchestrate-cycle-plan.sh`'s `apply_route_verdict_policy()` now acts on every verdict
  in both the research-round and plan-round sets — no refused-by-name slot remains.
- A plan-round agent can now propose `probe`/`divide`/`hold_until` and have the orchestrator
  actually carry it out, closing the gap `orchestrator_route_policy` deliberately left for this
  series.
- The route-verdict payload schema gained two new documented-optional keys (`question`,
  `children`) and `projectEntry` gained two new fields (`split_depth`, `hold_until_condition`),
  both backward-compatible (absence means the pre-existing behavior).

## Follow-ups

- `scripts/tests/test-validate-handoff-location.sh` has a pre-existing, unrelated defect (4 of 14
  "content-check" fixtures fail) that predates this task — root-caused to a gap in that test's
  own fixture setup (it never copies `scripts/lib/route-verdict-vocabulary.sh` into its isolated
  scratch workdir, a dependency `validate-handoff.sh` has carried since task 777). Confirmed via
  direct A/B reproduction that this task's edits are not the cause. Not fixed here (outside every
  phase's declared edit scope); recorded as an issue for a future task to pick up.
- Two pure-documentation touched paths (`orchestrate-batch-results-template.md`,
  `hold-until-evaluation.md`) carry no dedicated suite coverage and were classified OWED by
  `verify-touched.sh`, recorded to `records/full-sweep-owed.jsonl`, deferred to the orchestration's
  own once-per-batch close per the dispatch's Batch Gate Deferral contract.
- The `held_on_condition_notices` mt_state field and its documented "Held on a condition" bullet
  class are written and specified, but `skill-orchestrate/SKILL.md`'s own batch-results renderer
  does not yet read or render them — matching the same lag every other sibling notices field
  (`redeploy_skip_notices`, `verify_deploy_baseline_notices`, `detected_defects`) shows in its own
  history; wiring the lead's read side was out of this task's declared scope.

## References

- Plan: specs/781_divide_probe_hold_moves/plans/01_divide-probe-hold-moves.md
- Research: specs/781_divide_probe_hold_moves/reports/01_divide-probe-hold-moves.md
- Progress files: specs/781_divide_probe_hold_moves/progress/phase-{1..6}-progress.json
- Handoffs: specs/781_divide_probe_hold_moves/handoffs/phase-{1..6}-handoff-*.md
