# Implementation Summary: Task #739

- **Task**: 739 - authored_batch_preempts_next_batch_selection
- **Status**: [COMPLETED]
- **Started**: 2026-11-30T05:42:00Z
- **Completed**: 2026-11-30T10:35:00Z
- **Effort**: ~5 hours
- **Dependencies**: None (adjacent to `previous_work_section_in_generated_roadmap`)
- **Artifacts**: plans/01_authored-batch-preempts-selection.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Implemented all 8 phases of the settled plan fixing the conclusion stage's next-batch
recommendation, which previously terminated on a single narrow authored batch instead of
reaching a substantial, sequenced batch. The fix spans a shared readiness-predicate extraction,
a transitive dependency-closure fix to the admission predicate, a new machine-readable
dispatch-queue mode, a target-width band with a conditional short-circuit and `flags` support in
the suggester, a derived dispatch-order section and unrunnable-command suppression in the
roadmap renderer, three new advisory lint findings, and matching authoring guidance.

## What Changed

- `agent-system/extensions/core/scripts/lib/task-readiness-lib.sh` — new; `build_ready_set()`/
  `task_is_ready()`/`build_ready_pool()` extracted verbatim from the suggester so the lint can
  share the same predicate.
- `agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh` — sources the new
  library; adds `TARGET_WIDTH_FLOOR=3`/`TARGET_WIDTH_CEILING=7`, a per-candidate size estimator
  and `effective_target_for()`; makes the authored-roadmap-batch short-circuit CONDITIONAL on
  reaching that target; reads and renders a batch's `flags` field on its joint-batch line only;
  adds below-target and silent-header explanatory messaging.
- `agent-system/extensions/core/scripts/orchestrate-batch-admit.sh` — the comparison-set
  collision exclusion now closes over the TRANSITIVE dependency graph (`dep_closure()`, a new
  bounded jq walk) instead of only direct `dependencies[]` edges.
- `agent-system/extensions/core/scripts/generate-task-order.sh` — new `--dispatch-queue` mode
  emitting the existing Kahn-wave computation as `wave<TAB>task_ids_csv` lines.
- `agent-system/extensions/core/scripts/roadmap-integration.sh` — renders a new "Dispatch
  order" section in the intro (derived from `--dispatch-queue`, omitted when empty); suppresses
  a batch's `/orchestrate` line and states the blocking out-of-batch predecessor(s) instead,
  when one of its own open members depends on a non-terminal task outside the batch.
- `agent-system/extensions/core/scripts/lint/lint-roadmap-batch-proposals.sh` — three new
  advisory findings: (g) zero-ready-member batch, (h) non-dependency-closed batch (narrower than
  the pre-existing REJECTED-BY-DESIGN intra-batch-edge case), (i) milestone ordered before a
  transitive-predecessor milestone.
- `agent-system/extensions/core/agents/roadmap-agent.md`,
  `context/formats/roadmap-entry-template.md`,
  `context/patterns/batch-orchestration-guardrails.md`,
  `context/contracts/conclusion-stage.md` — matching authoring guidance: the target-width band,
  the three composition acceptance criteria, the milestone-order check, a checkable `--hard`
  criterion, and documentation of the conditional short-circuit and the three new lint findings.
- `agent-system/extensions/core/index-entries.json` — `line_count` reconciliation for the three
  edited indexed `context/**` files (mechanical, via `deploy-headless.sh`).
- `specs/ROADMAP.md` — regenerated from live state; carries the new Dispatch order section and
  the dispatchability gate's effect.
- Seven test suites amended or added: `test-task-readiness-lib.sh` (new, 12 cases),
  `test-orchestrate-batch-admit.sh` (+4 cases), `test-generate-task-order.sh` (+5 cases),
  `test-orchestrate-suggest-next-batch.sh` (+7 cases), `test-roadmap-generation.sh` (+5 cases,
  plus one pre-existing case's isolation fixed), `test-lint-roadmap-batch-proposals.sh` (+7
  cases), and `test-orchestrate-conclusion-roadmap.sh` (registered two new library
  dependencies in its own isolated scratch harness, fixing a sibling regression this task's own
  Phase 6 edit caused).

## Decisions

- The candidate-size estimator shrinks the effective target width from the ceiling (7) toward
  the floor (3) as aggregate candidate size grows, so a batch of large tasks never gets
  force-filled toward 7 merely to hit a count.
- `AUTHORED_BATCH_FLAGS` is scoped only to the joint-batch render lines, never the
  ordered-sequence (colliding-pair) line, since flags belong to the authored joint-batch
  concept.
- Finding (g) (zero-ready-member batch) fires only when the batch has at least one genuinely
  OPEN member that is not ready — an all-terminal or all-absent-member batch is a done batch or
  an unresolvable-member problem (`validate-state.sh` Check 13's own territory), not a defect.
- The dispatch-order section's transitive-closure logic (finding (i), and the renderer's own
  blocker computation) are each self-contained, independent implementations — no shared library
  for "transitive dependency closure" exists today, and extracting one was out of this task's
  scope (recorded as a Sapience note below).

## Plan Deviations

- None (implementation followed plan). One procedural wrinkle, not a plan deviation: a small
  fix to `test-orchestrate-conclusion-roadmap.sh` (registering two new library dependencies in
  its own isolated scratch, needed because this task's Phase 6 edit broke it) falls outside
  task 739's declared `file_scope`. It is staged but not committed — see Follow-ups below.

## Verification

- Build: N/A (bash/jq scripts; no compiled build step)
- Tests: Passed — every phase's declared verification suite set passed (34 pre-existing
  suites, 0 unexpected failures beyond one baseline-recorded pre-existing red
  `test-gate-cache-equivalence.sh`, already EXPECTED at the starting commit); 40 new test cases
  added across 6 suites, all passing; `verify-deploy.sh --skip-slow --only-gate 3,4` PASS (3
  checks, 0 failures); `check-task-references.sh --quiet agent-system/` 0 occurrences.
- Files verified: Yes — every deployed copy of a changed script/doc confirmed byte-identical to
  its source-store original.

## Impacts

- `/orchestrate`'s conclusion stage now recommends a substantial, sequenced batch (target band
  3-7) instead of a single narrow authored batch, live-verified against this repository's own
  state (widths 4/7/7 rather than terminating at a joint batch of 2).
- `specs/ROADMAP.md` now leads a top-down reader to a runnable command first and states the
  real cross-milestone dispatch order before any per-milestone block; a batch blocked by an
  out-of-batch predecessor states so explicitly instead of rendering an unrunnable command.
- The admission predicate (`orchestrate-batch-admit.sh`) now recognizes a transitively-ordered
  pair as already serialized, reducing false-positive `file_scope_collision` defers as batch
  widths grow toward the new target band.
- The authored-batch lint gained three findings giving `roadmap-agent` mechanical feedback on
  the same three composition properties its own updated guidance now states as criteria.

## Follow-ups

- `agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-roadmap.sh`'s fix
  (registering `task-classification-lib.sh`/`task-readiness-lib.sh` in its own scratch) is
  staged but uncommitted, outside task 739's declared `file_scope`. Reported via this return's
  `modified_files` and the mechanically-deposited `proposed_file_scope`; needs either a
  `file_scope` widening + commit, or a small follow-up task.
- Decision 3's disposition (whether the lint's ~487-and-rising findings should become a
  blocking authoring gate, stay advisory, or feed back as automatic batch repair) was settled
  by the research as "stay advisory" and implemented that way; no further action needed unless
  that disposition is revisited.
- No shared "transitive dependency closure" library exists yet — two independent
  implementations now exist (`orchestrate-batch-admit.sh`'s `dep_closure()`, Phase 2; the
  lint's own same-named `dep_closure()`, Phase 6). A future pass could extract one if a third
  consumer appears.

## References

- Plan: `specs/739_authored_batch_preempts_next_batch_selection/plans/01_authored-batch-preempts-selection.md`
- Report: `specs/739_authored_batch_preempts_next_batch_selection/reports/01_authored-batch-preempts-selection.md`
- Handoffs: `specs/739_authored_batch_preempts_next_batch_selection/handoffs/phase-{1..8}-handoff-*.md`
