# Implementation Summary: Task #780

- **Task**: 780 - Orchestrator next-move policy consumes stored route verdicts
- **Status**: [COMPLETED]
- **Started**: 2026-12-06T00:00:00Z
- **Completed**: 2026-12-06T05:10:00Z
- **Effort**: ~5 hours
- **Dependencies**: route_verdict_contract (write side, landed)
- **Artifacts**: plans/01_orchestrator-route-policy.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Added a single named policy function, `apply_route_verdict_policy`, to
`orchestrate-cycle-plan.sh`'s decision pass: it reads a task's already-persisted `route_verdict`
off `specs/state.json`, maps it onto an override of `triage_group[$t]` in the existing
post-triage seam, validates every proposal against a per-task effort budget, depth budget, and
admission, and on refusal appends a named entry to `route_verdict_history` while leaving the
classifier's own linear move in place. A companion change to `orchestrate-build-dispatch.sh`
lets an accepted `implement_direct` verdict compose an implement dispatch whose spec is the
research report (no plan artifact), and threads a `light_plan`/`phased_plan` tier onto a
composed plan dispatch. All six phases are complete; the deployed tree was regenerated and this
task's own touched paths verified clean against it.

## What Changed

- `agent-system/extensions/core/context/schemas/state-schema.json` — three new documented-optional
  `projectEntry` properties (`effort_budget`, `depth_budget`, `route_verdict_usage`); extended the
  `disposition` field's description with the `refused:<gate-name>` shape.
- `agent-system/extensions/core/scripts/validate-state.sh` — added the three new field names to
  `KNOWN_ENTRY_FIELDS`.
- `agent-system/extensions/core/context/reference/state-management-schema.md` — new "Route
  Verdict Budget Fields" subsection and three new Field Reference table rows.
- `agent-system/extensions/core/context/contracts/route-verdict.md` — pinned the refusal
  disposition shape (`refused:<gate-name>`) in the Verdict-History Bound section.
- `agent-system/extensions/core/index-entries.json` — regenerated `line_count` for exactly the
  three entries above (scoped `--only` run; did not disturb a concurrent sibling's own additions
  to this shared file).
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` — the core change:
  `apply_route_verdict_policy` and `route_verdict_policy_refuse`, the five new per-task state
  maps in the existing slurp loop, the once-only consumption gate, the full verdict-to-override
  mapping, the effort/depth budget gates, the `implement_direct` admission gate and `revise`
  advisory gate, the three named unsupported-move refusals, the `mt.route_verdicts`
  accept/refusal writer, and the `--spec-from-report`/`--plan-tier` forwarding in the
  `build_args` block. Two defects found and fixed during this same implementation (see Decisions).
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` — `--spec-from-report`
  (skips `plan_path` resolution, resolves the research report, emits `## Spec (No Plan)` in
  place of `## Plan`) and `--plan-tier light|phased` (emits `- plan_tier: <value>` in `##
  Identity`), both byte-identical-when-absent (measured, not only asserted).
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` — Group 47 (24 new
  cases): the four DONE-WHEN fixtures plus the no-verdict invariance, all run in LIVE mode so
  `route_verdict_history`/`route_verdict_usage` persistence is directly inspectable. 563 → 587
  passed, 0 failed.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` — Group 29 (12
  new cases): `--spec-from-report`/`--plan-tier` composition-half assertions. 301 → 313 passed,
  0 failed.
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` — new
  "## Route-Verdict Policy: Mapping a Stored Verdict to the Next Dispatch" section (with a
  "### The `--fast` Decision" subsection recording that `--fast` survives as an effort-only
  alias and that the `needs_research` fork stays live and compatible), and a new `route_verdicts`
  field entry in the `mt_state_file` Field Reference section.

## Decisions

- `apply_route_verdict_policy` is defined immediately above its own call loop in the post-triage
  seam, not textually adjacent to `resolve_agent` (which is defined later in the file) — bash
  requires a function to be defined before it is reached in execution order inside the enclosing
  `orchestrate_cycle_plan_main`, and `resolve_agent`'s own definition site is after this call
  loop.
- Fixture (a)'s budget-boundary count was built against `effort_budget`'s own documented default
  (3 ACCEPTED overrides, a 4th refused), not the plan's literal "a third is refused" narrative,
  which is inconsistent with that documented default. Annotated inline in the plan and in the
  Plan Deviations section below.
- `--fast` survives as a decided, documented alias (end state: lowers reasoning effort only); its
  `not_started` plan-first routing row is retained until a research agent actually emits
  `implement_direct` in practice.

## Plan Deviations

- **Fixture (a)** (Phase 5): built and verified against the effort_budget field's own documented
  boundary (3 accepted rounds, a 4th refused) rather than the plan's literal 2-accepted/3rd-refused
  narrative count, which is inconsistent with that field's own documented default and with the
  actually-implemented gate. See the plan's own Fixture (a) checklist annotation.
- **`deploy-headless.sh` exit code** (Phase 6): exited 3 (not 0) due to two pre-existing,
  already-tracked issues unrelated to this task (a known eager-load budget overage recorded in a
  prior session, and a flaky 40s gate timeout under concurrent batch load). The deploy itself
  landed correctly; this task's own scoped discharge (drift-freshness check plus
  `verify-touched.sh` over its own 10 touched paths) both passed cleanly. See the plan's own
  Phase 6 checklist annotation.

## Verification

- Build: N/A (bash scripts; `bash -n` and `shellcheck -S warning` clean throughout, zero new
  findings at every phase boundary)
- Tests: `test-orchestrate-cycle-plan.sh` 563 → 587 passed, 0 failed;
  `test-orchestrate-build-dispatch.sh` 301 → 313 passed, 0 failed; every other phase-scoped
  suite battery (Phases 1-4) green at or above its measured starting baseline throughout
- Files verified: Yes (every created/modified file confirmed present and non-empty at each
  phase boundary)
- Deployed-tree discharge: `check-deploy-freshness.sh` exit 0 (no stale path);
  `verify-touched.sh --task-dir ...` over this task's own 10 touched paths against the deployed
  tree: 51 suites, 0 failed, 0 owed. The complete gate set is deferred to the batch close per
  this dispatch's own Batch Gate Deferral directive.

## Impacts

- Three new documented-optional fields on a `specs/state.json` task entry
  (`effort_budget`/`depth_budget`/`route_verdict_usage`) — inert for every existing task today
  (absence reads as the documented default), only becoming live once an agent emits a
  `route_verdict`.
- `orchestrate-conclusion-roadmap.sh`'s pre-existing "route verdicts: N re-routed" read of
  `mt_json.route_verdicts` now has a writer — a dangling consumer closed at no extra cost.
- `--spec-from-report`/`--plan-tier` are new, currently-unused (byte-identical-when-absent)
  composition primitives, ready for the moment a research or plan agent actually emits
  `implement_direct`/`light_plan`/`phased_plan`.
- Two real defects in `orchestrate-cycle-plan.sh` were found and fixed before ever reaching
  production: a `--dry-run` path that silently mutated `specs/state.json` (now correctly
  inert), and a `find`-under-`pipefail` pattern that would have silently killed the entire
  orchestration process the first time the `implement_direct_no_report`/`revise_without_plan`
  gates ran against a not-yet-existing directory (now guarded).

## Follow-ups

- No agent yet emits `implement_direct`/`light_plan`/`phased_plan`/`probe`/`divide`/`hold_until`
  — this task is read/act-side only, per its own Non-Goals. A later series task builds the
  `probe`/`divide`/`hold_until` target moves themselves (this task only refuses them by name).
- The pre-existing eager-load budget overage (Gate 20) and the flaky gate17 timeout observed
  during this task's own redeploy remain open, tracked separately (see
  `specs/events.jsonl`'s prior conclusion-proposal entry); neither is this task's own scope.

## References

- Plan: `specs/780_orchestrator_route_policy/plans/01_orchestrator-route-policy.md`
- Research report: `specs/780_orchestrator_route_policy/reports/01_orchestrator-route-policy.md`
- Progress files: `specs/780_orchestrator_route_policy/progress/phase-{1..6}-progress.json`
- Handoffs: `specs/780_orchestrator_route_policy/handoffs/phase-{1..6}-handoff-*.md`
