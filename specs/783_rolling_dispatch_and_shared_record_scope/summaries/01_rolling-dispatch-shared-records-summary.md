# Implementation Summary: Task #783

- **Task**: 783 - Faster sequencing: rolling dispatch and shared-record territory
- **Status**: [COMPLETED]
- **Started**: 2026-12-06T08:48:00Z
- **Completed**: 2026-12-06T23:30:00Z
- **Effort**: ~6 hours
- **Dependencies**: None
- **Artifacts**: plans/01_rolling-dispatch-shared-records.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Implemented all three independent mechanisms the plan scoped: (b) a declared shared-record
path class whose `in_batch` `file_scope` overlap is admitted with a loud advisory instead of
deferred; (c) an automatic `dependencies[]` serialization edge on an unordered `in_batch`
collision; and (a) a rolling-dispatch drain loop for Move 2/3, delivered with a runtime
degrade-to-barrier fallback. All six plan phases completed; the deployed tree matches the source
store after a fix-and-redeploy cycle.

## What Changed

- `agent-system/extensions/core/context/reference/shared-record-paths.json` — new declared
  shared-record path list (repo-root-relative singletons, `scope_roots: [""]`)
- `agent-system/extensions/core/scripts/lib/file-scope-overlap.sh` — added
  `shared_record_filter`/`shared_record_hits` jq defs
- `agent-system/extensions/core/scripts/orchestrate-batch-admit.sh` — loads the shared-record
  list, filters both scopes before the overlap comparison, emits
  `shared_record_admission_advisory`
- `agent-system/extensions/core/scripts/tests/test-orchestrate-batch-admit.sh` — 5 new
  shared-record cases (35/35 total)
- `agent-system/extensions/core/docs/architecture/batch-admit-schema.md` — Version History entry
  for the additive no-bump advisory field
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` — auto-serialization-edge at
  the `file_scope_collision)` case arm; new `--in-flight-tasks` flag unioning still-in-flight
  siblings into `build_contended_manifest`'s own call
- `agent-system/extensions/core/scripts/lib/territory-contention-lib.sh` — documented the
  mid-cycle union caller contract on `build_contended_manifest`'s own header
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` — 13 new cases
  (Groups 48-50: auto-edge, manifest union, integrated three-mechanism fixture; 663/663 total)
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` — Move 2 backgrounding
  fields (`run_in_background`, deterministic `name`), Move 3 drain-loop entry condition and
  degrade rule
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` — new "Rolling
  Dispatch in Move 2/3" section; new `dispatch_agent_names` `mt_state_file` field
- `agent-system/extensions/core/context/patterns/background-agent-dispatch.md` — new; the
  directly-observed harness-capability finding
- `agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md` — new
  "Shared-Record Territory Class" and "Rolling Dispatch (Move 2/3)" sections, a Classification
  Table row, and updates to the unordered-overlap guidance sections
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` — dated ceiling
  move for `skills/skill-orchestrate/SKILL.md` (29000 B -> 29500 B)
- `agent-system/extensions/core/index-entries.json` — new entries for the two new pattern/data
  files, regenerated `line_count`s

## Decisions

- Shared-record `scope_roots` is `[""]`, not `orchestrator-critical-paths.json`'s literal
  3-entry deploy-mirror list — the seeded paths are repo-root-relative singletons with no mirror
  duplication, so the same 3-root expansion would never match. The loader's expansion treats an
  empty-string root as a no-op prefix.
- `build_contended_manifest`'s mid-cycle union is a documented caller contract (a new
  `--in-flight-tasks` flag on `orchestrate-cycle-plan.sh`), not a new entry point — the existing
  function signature already accepts an arbitrary task-number list.
- Goal (a)'s rolling dispatch self-probes at runtime (degrade-to-barrier) rather than depending
  on a pre-committed feasibility verdict, per the plan's own Decision record.
- `skills/skill-orchestrate/SKILL.md` crossed its per-file ceiling despite two compaction
  passes; executed the plan's own declared contingency (a reviewed, dated ceiling move) rather
  than over-compacting operative content.

## Plan Deviations

- Phase 2 task 1 (`shared-record-paths.json`'s `scope_roots`): altered from the literal
  3-entry deploy-mirror value to `[""]` — see Decisions above.
- Phase 4 task 5 (`build_contended_manifest` union/rebuild): altered from "a new entry point"
  to the plan's own named alternative, "an explicit caller contract."
- Phase 6 task "run deploy-headless.sh": the first redeploy attempt was `landed_verify_red`
  (Gate 18, task-lookup adoption lint, caught a genuine hand-rolled full-record lookup
  introduced in Phase 3); fixed and re-deployed clean on the second attempt.

## Verification

- Build: N/A (meta task, no build step)
- Tests: Passed — `test-orchestrate-batch-admit.sh` 35/35, `test-orchestrate-cycle-plan.sh`
  663/663, both run from the source store pre-redeploy and re-confirmed through the deployed
  mirror post-redeploy
- Files verified: Yes — `deploy-headless.sh` reports `RESULT=landed_verify_clean` (42/42 checks)
- Gates 3, 4, 5 (deployed-vs-source drift): PASS, cleanly
- Gate 20 (orchestrator context budget): PASS, 4/4 checks — fully green, not the 3/4 the plan's
  own recorded starting-commit baseline predicted (that baseline was independently re-measured
  and found stale at Phase 1: a sibling task had already moved `eager_load.baseline_bytes`
  before this dispatch began)

## Impacts

- Two tasks sharing only a declared append-only shared-record path (e.g. `specs/events.jsonl`)
  now co-dispatch in the same cycle instead of serializing at admission time; the commit-time
  V5 first-claim lease in `git-commit-scoped.sh` still protects the actual write.
- An unordered `in_batch` `file_scope` collision now auto-edges a durable `dependencies[]` entry
  with `dependency_rationale` kind `serialization`, converging in at most one extra cycle instead
  of recurring every cycle until an operator hand-adds the edge.
- A top-level `/orchestrate` session's Move 2/3 now carries the mechanics for rolling dispatch
  (per-task backgrounding, a drain loop, a contention-manifest union rule), degrading silently
  and safely to today's barrier if the harness does not support backgrounded Agent dispatch.

## Follow-ups

- **Not end-to-end confirmed**: the task's own DONE WHEN criterion 1's harness-capability half
  ("one finishes early starts its dependent before the others return") cannot be confirmed by
  any shell fixture — only a real top-level `/orchestrate` run with genuinely backgrounded Agent
  calls can confirm or refute it. `context/patterns/background-agent-dispatch.md` records the
  evidence available (a dispatched subagent's own Agent tool has no `run_in_background`
  parameter and states `name` is unavailable in that context) and what would actually confirm
  the remaining half. The mechanism is delivered with its degrade-to-barrier fallback either way.
- `test-validate-handoff-location.sh`'s own 4/14 content-check failures are pre-existing and
  unrelated to this task (confirmed via `git log`/`git diff` — no history on that test file or
  its hook); not fixed here, recorded via `issue-record.sh` across multiple phases.
- `agent-system/extensions/core/index-entries.json` carries one further uncommitted line_count
  drift (the `standards/git-staging-scope.md` entry, 1373 -> 1398) attributable to a
  concurrently-landed sibling task's own content edit to that file, surfaced by this task's own
  `deploy-headless.sh` run but not this task's own content to commit — left uncommitted for that
  sibling's own reconciliation.

## References

- Plan: `specs/783_rolling_dispatch_and_shared_record_scope/plans/01_rolling-dispatch-shared-records.md`
- Research report: `specs/783_rolling_dispatch_and_shared_record_scope/reports/01_rolling-dispatch-shared-records.md`
- Per-phase progress: `specs/783_rolling_dispatch_and_shared_record_scope/progress/phase-{1..6}-progress.json`
- Per-phase handoffs: `specs/783_rolling_dispatch_and_shared_record_scope/handoffs/`
