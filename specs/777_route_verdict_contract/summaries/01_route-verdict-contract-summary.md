# Implementation Summary: Task #777

- **Task**: 777 - Route-verdict vocabulary, storage and validation contract
- **Status**: [COMPLETED]
- **Started**: 2026-12-06T17:18:00Z
- **Completed**: 2026-12-06T20:45:00Z
- **Effort**: ~3.5 hours
- **Dependencies**: None declared
- **Artifacts**: plans/01_route-verdict-contract.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Defined the route-verdict contract every later task in the orchestration route-policy series
consumes: two closed verdict sets (five research-round values, six plan-round values), the
`next` proposal key carried on `.return-meta.json`/`.orchestrator-handoff.json`, the
documented-optional `route_verdict`/`route_verdict_history` fields on a `specs/state.json` task
entry, validator enforcement across all three validators, the full write path through
`update-task-status.sh`, and a cross-harness round-trip fixture proving the shape survives the
SF-1 kernel's reader with no field lost. All six plan phases completed; no agent emits a route
verdict yet and no orchestrator script acts on one — both are later series tasks' scope.

## What Changed

- `agent-system/extensions/core/context/contracts/route-verdict.md` — new contract document: the
  four-way "verdict" disambiguation, both closed sets, the `hold_until` condition vocabulary, the
  dual SF-1 mapping table, the verdict-history bound, and the cross-harness round-trip fixture.
- `agent-system/extensions/core/scripts/lib/route-verdict-vocabulary.sh` — new sourced executable
  anchor for both sets and the hold_until condition shape predicate.
- `agent-system/extensions/core/scripts/tests/test-route-verdict-vocabulary.sh` — new 68-case
  fixture suite for the library.
- `agent-system/extensions/core/context/formats/return-metadata-file.md` — new `### next
  (optional)` section plus the fourth-vocabulary cross-link.
- `agent-system/extensions/core/context/schemas/state-schema.json` — `route_verdict` and
  `route_verdict_history` on `definitions.projectEntry`.
- `agent-system/extensions/core/context/schemas/orchestrator-handoff-schema.json` — optional
  `next` property mirroring the return-meta shape.
- `agent-system/extensions/core/docs/architecture/handoff-schema.md` — `### next (optional)`
  subsection with the `clears_when` cross-reference.
- `agent-system/extensions/core/context/reference/state-management-schema.md` — Route Verdict
  Field section (overwrite-current/append-history asymmetry).
- `agent-system/extensions/core/scripts/validate-return-meta.sh` — Check 7: presence-guarded
  `next` shape and wrong-set validation.
- `agent-system/extensions/core/scripts/validate-state.sh` — `KNOWN_ENTRY_FIELDS` additions plus
  Check 15: advisory route_verdict/route_verdict_history shape check.
- `agent-system/extensions/core/scripts/validate-handoff.sh` — Check 3c: mirrored `next` check.
- `agent-system/extensions/core/scripts/update-task-status.sh` — `--route-verdict=<json-object>`
  and `--dispatch-seq=<int>` flags, eager validation, and the overwrite-plus-append-and-trim
  write composed correctly alongside `--research-questions`.
- `agent-system/extensions/core/scripts/skill-base.sh` — read-and-pass arms in both the
  researched|planned|implemented case and the needs_research case.
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` — documentation
  extension only (see Decisions): every status-transition arm already delegates to
  `skill_postflight_update`, so no second code path was needed.
- Six test suites extended: `test-validate-return-meta.sh` (+40 cases), `test-validate-state.sh`
  (+4 fixtures), `test-validate-handoff.sh` (+18 cases), `test-update-task-status.sh` (Case 21,
  17 sub-cases), `test-skill-base-lifecycle.sh` (Group 4d), `test-orchestrate-cycle-postflight.sh`
  (Acceptance 6b).
- `agent-system/extensions/core/manifest.json`, `index-entries.json`, `suite-classification.data`,
  `suite-selection-map.data` — registration/index bookkeeping for the two new source files.
- Five further test fixture builders fixed (surfaced during verification, not planned):
  `test-postflight-deploy-gate.sh`, `test-redeploy-checkpoint-promotion.sh`,
  `test-lint-fixture-dependency-declaration.sh`'s own self-test, `test-orchestrate-cycle-plan.sh`,
  `test-orchestrate-unwind-dispatch.sh` — each needed a one-line
  `route-verdict-vocabulary.sh` copy added to its fixture, since `update-task-status.sh` now
  sources that library unconditionally at startup.

## Decisions

- `hold_until`'s condition vocabulary (`task_status_is`, `path_exists`, `command_exits_zero`,
  `date_after`, `human_only`) is modeled on `clears_when` but kept as its own schema, because
  `command_exits_zero` executes something and `clears_when`'s own invariant is that it never
  does.
- `divide` maps onto the live SF-1 kernel's `skip` triage group (not `needs_human`), since the
  kernel has no live split machinery; `hold_until` maps onto `hold`, which the kernel's `held`
  move kind backs directly.
- `deliver` has no route verdict mapping: it is reached through SF-1's `done_when` gate, never
  through a dispatched child's `next` proposal.
- `disposition` on every `route_verdict_history` entry this task's writer produces is the
  constant `"accepted"` — nothing in this task's scope evaluates or refuses a verdict, so
  `"refused"` is never reachable from this write path (that belongs to the
  orchestrator-route-policy series task).
- `orchestrate-cycle-postflight.sh` needed no separate route-verdict read-and-pass arm: live
  inspection found every status-transition arm there already delegates its write to
  `skill_postflight_update` (skill-base.sh), so the single implementation there covers every
  case; documented via a comment extension rather than a second implementation.
- The SF-1 kernel round-trip criterion is discharged via a documented fixture, not a live kernel
  invocation — a decision the plan made deliberately, and one a same-day volatility finding at
  Phase 6 (the external `sf1-engine` repo's untracked `kernel/src/` tree, present at this task's
  own Phase 1 reading, found entirely absent hours later at Phase 6) retroactively vindicated: a
  criterion depending on re-reading that tree at an arbitrary later moment would have been
  unreliable by construction.

## Plan Deviations

- **Task 5 (state write path)**: added a `--dispatch-seq=<int>` companion flag to
  `update-task-status.sh`, not separately named in the plan's task list but implied by
  `route_verdict_history`'s own Phase 3 schema (no other source for that field existed).
- **Task 5 (orchestrate-cycle-postflight.sh arm)**: satisfied by a documentation extension
  instead of a second code arm (see Decisions above).
- **Task 5 (fixture dependency fixes)**: five test fixture builders needed a one-line
  `route-verdict-vocabulary.sh` copy added, none named in the plan, surfaced by a scoped
  `verify-touched.sh` run and confirmed as real (not stale-SUT) gaps via direct source-store
  re-invocation.
- **Task 6 (round-trip citation)**: the external `sf1-engine` repo's cited files were found
  absent when re-checked at Phase 6; cited instead as a dated, firsthand reading taken at this
  task's own Phase 1, with the volatility recorded explicitly rather than silently re-asserted.
  The optional `bun`-driven confirmation was consequently not attempted (recorded as the outcome,
  per the plan's own non-load-bearing carve-out).

## Verification

- Build: N/A (meta task, shell/markdown/JSON surfaces only)
- Tests: 68/68 (`test-route-verdict-vocabulary.sh`), 63/63 (`test-validate-return-meta.sh`
  internal, for the `next` check alone), 120/120 (`test-update-task-status.sh`), 79/79
  (`test-skill-base-lifecycle.sh`), 440/440 (`test-orchestrate-cycle-postflight.sh`), 38/38
  (`test-postflight-deploy-gate.sh`), 26/26 (`test-redeploy-checkpoint-promotion.sh`), 18/18
  (`test-lint-fixture-dependency-declaration.sh`), 563/563 (`test-orchestrate-cycle-plan.sh`),
  21/21 (`test-orchestrate-unwind-dispatch.sh`) — all via direct, synchronous, foreground
  source-store invocation.
- Files verified: Yes. `generate-context-line-counts.sh --check`: 185/185 exact (core). `jq
  empty` clean on both edited JSON schemas. Embedded round-trip fixture independently parsed and
  shape-validated against the Phase 3 schema.
- `validate-state.sh`: 12 PASS (baseline 11 + 1 for the new Check 15's own clean pass), 12 WARN,
  0 FAIL — baseline-unchanged, both pre- and post-redeploy.
- `deploy-headless.sh`: `RESULT=landed_verify_red` (Gate 20's pre-existing eager-load-total red,
  unrelated to this task; eager-load total confirmed exactly 75398 B, baseline-unchanged, both
  per-file ceilings PASS).
- Deployed-vs-source drift gates 3, 4, 5, 13: all PASS post-redeploy.
- `lint-state-writer-boundary.sh`, `lint-shellcheck.sh`, `lint-fixture-dependency-declaration.sh`
  (live corpus): no findings.
- The once-per-invocation full `run-all.sh`/`verify-deploy.sh` battery is deferred to this
  multi-task `/orchestrate` batch's own close, per this dispatch's Batch Gate Deferral directive
  — never independently run inside this dispatch.

## Impacts

- Every later task in the orchestration route-policy series (research agents emitting a route
  verdict, planner tiers and plan verdicts, the orchestrator acting on a verdict, etc.) now has
  a stable vocabulary, storage shape, and validation surface to build against.
- `update-task-status.sh` gained a new unconditional library dependency
  (`route-verdict-vocabulary.sh`); any future fixture that source-store-first-resolves
  `update-task-status.sh` must copy this library into its fixture's `lib/` directory.

## Follow-ups

- None for this task's own scope. The later series tasks (wiring agent emission, orchestrator
  action, refusal journalling) are explicitly out of scope per `context/contracts/route-verdict.md`'s
  Non-Goals.

## References

- `specs/777_route_verdict_contract/plans/01_route-verdict-contract.md`
- `specs/777_route_verdict_contract/reports/01_route-verdict-contract.md`
- `agent-system/extensions/core/context/contracts/route-verdict.md`
