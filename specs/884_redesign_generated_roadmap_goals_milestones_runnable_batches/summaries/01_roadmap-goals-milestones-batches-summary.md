# Implementation Summary: Task #884

- **Task**: 884 - Redesign the generated roadmap: goals and their milestones at the top, runnable batches in the body, nothing else
- **Status**: [COMPLETED]
- **Started**: 2026-12-17T18:00:00Z
- **Completed**: 2026-12-18T00:40:00Z
- **Effort**: ~6.5 hours
- **Dependencies**: None open
- **Artifacts**: plans/01_roadmap-goals-milestones-batches.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`specs/ROADMAP.md` now holds four sections and nothing else: the goals with one line per milestone
under each, "Available now" with the batches that can really run and the blockers worth clearing,
one section per open milestone with its aim and batches, and one line of open task ids in no
batch. Everything in it derives from stored state on every render, it re-renders automatically
wherever `specs/TODO.md` does, and two consecutive renders are byte-identical. The file went from
532 lines to 326, and the authored repository-context arrays that drove most of the growth are
retired after their text was archived.

## What Changed

- `agent-system/extensions/core/scripts/lib/task-readiness-lib.sh` — `build_ready_set()` carries
  `roadmap_ext_blocked` as a fifth field in its existing single `jq` pass, excluding such a task
  with reason `status:ext_blocked`, placed in the ladder as terminal > status > ext-blocked >
  waiting
- `agent-system/extensions/core/scripts/lib/pending-decision-lib.sh` — created: the shared answer
  to "does this task owe the operator a blocking decision", read from the task directory's own
  `.return-meta.json` cross-checked against `.decisions.json`, fail-quiet on every error path
- `agent-system/extensions/core/scripts/roadmap-integration.sh` — the render plan rewritten around
  the four sections; a readiness seam that runs the shared predicate once in a shell pre-pass and
  passes its result in with `--argjson`; per-batch runnability with a fixed seven-rung reason
  ladder; the honest blocker ranking; derived milestone completion and the merged exit; the
  milestone table, previous-work block, dispatch-order wave list, context section, review/gate/
  progress lines and annotation suffixes all deleted, along with the
  `generate-task-order.sh --dispatch-queue` shell-out
- `agent-system/extensions/core/scripts/state-write.sh` — `--regen-todo` widened to render the
  roadmap alongside `specs/TODO.md`, after the mutex release, non-fatally, gated on the store
  having milestones
- `agent-system/extensions/core/scripts/lib/engine-written-state-paths-lib.sh` — `specs/ROADMAP.md`
  admitted to the engine-written path set, with the rationale rewritten to the real ground
- `agent-system/extensions/core/scripts/validate-state.sh` — a 60-character bound on batch `flags`,
  the one rendered authored string that had none
- `agent-system/extensions/core/context/schemas/state-schema.json` — `flags` `maxLength: 60`
- `agent-system/extensions/core/agents/roadmap-agent.md` — cut back to goals, milestones, batches,
  order and edges; batches now ordered by what can actually run; forbidden from writing the
  retired arrays
- `agent-system/extensions/core/agents/planner-agent.md` — the mandated roadmap-review /
  roadmap-regeneration phase pair removed; its read of the rendered file updated
- `agent-system/extensions/core/agents/general-research-agent.md` — its read of the rendered file
  rewritten against the four-section set
- `agent-system/extensions/core/context/formats/roadmap-format.md` — rewritten as the generation
  contract the landed renderer implements
- `agent-system/extensions/core/context/patterns/roadmap-update.md` — the caller contract rewritten
  for the automatic render
- `agent-system/extensions/core/context/formats/roadmap-entry-template.md`,
  `context/reference/state-management-schema.md`, `skills/skill-roadmap/SKILL.md`,
  `commands/roadmap.md`, `merge-sources/claudemd.md`, `README.md`,
  `scripts/lint/lint-roadmap-batch-proposals.sh` — updated for the retired arrays and the new
  rendered shape
- `agent-system/extensions/core/scripts/tests/test-pending-decision-lib.sh` — created, 10 cases
- `agent-system/extensions/core/scripts/tests/test-state-write-roadmap-regen.sh` — created, 9 cases
- `agent-system/extensions/core/scripts/tests/test-roadmap-generation.sh` — rewritten for the new
  shape, 102 cases
- `agent-system/extensions/core/scripts/tests/test-task-readiness-lib.sh`,
  `test-validate-state.sh`, `test-engine-written-state-paths-lib.sh`,
  `test-orchestrate-conclusion-roadmap.sh`, `test-migrate-roadmap-to-milestones.sh` — new cases and
  repairs
- `agent-system/extensions/core/scripts/tests/suite-classification.data`,
  `scripts/tests/run-all.sh`, `manifest.json`, `index-entries.json` — registrations and reconciled
  line counts
- `specs/state.json` — the three retired `roadmap_context` arrays removed; eight milestones linked
  to goals
- `specs/archive/roadmap-retained-prose-20261217.md` — created: the archived prose
- `specs/ROADMAP.md` — regenerated

## Decisions

- **A zero-member milestone falls back to its authored `progress.status`.** Measured: all 15 closed
  milestones in this repository carry zero members, because the closing convention drops a closed
  milestone's ids. A purely derived "at least one member" rule would push every historically-closed
  milestone into the BODY as an empty open section — relocating the pile-up rather than ending it.
  A milestone WITH members ignores `progress.status` entirely, exactly as planned.
- **Member tokens derive from the shared readiness map, not a second display derivation.**
  `status_token()`/`token_rank()` were deleted; the token now comes from `READY_REASON`, so a
  member's rendered state and its batch's runnability verdict cannot disagree.
- **A blocker that frees nothing is reduced to one line of numbers.** Found by inspecting the real
  sf1-engine render: 33 held tasks produced 33 lines, 30 of them scoring zero — the pile-up
  relocated into the new section. Only a blocker that would free at least one open task gets a
  ranked line now.
- **`gate not met` is derived from evidence presence, never from running a check.** The renderer
  never executes a `gate_evidence` `check_command`: that would read the environment and break
  byte-identity, which is a stated property of this file.
- **No render caller was removed.** Each of `/todo` Stage 6.6, `/review` Section 6.8 and
  `orchestrate-conclusion-roadmap.sh` pairs its render with the COMMIT that lands the file, which
  the automatic render does not do.

## Plan Deviations

- **Task 2.1** altered: derived completion needed the zero-member fallback above.
- **Task 2.2** altered: the decision-owed pre-pass landed in Phase 2, which its own reason ladder
  required, rather than Phase 3.
- **Task 2.3** altered: `status_token`/`token_rank` deleted rather than kept.
- **Task 4.1** altered: no caller proved removable. A stated ground was also corrected mid-run —
  `/review` DOES have a render caller at Section 6.8; the `MUST NOT` first read at line 52 is
  scoped to `--brief` mode, which exits before it.
- **Task 5.1** skipped: `progress.note`, `roadmap_annotation` and `review.request` no longer
  render, so requirement (6) does not reach them. The landed authored-string set read off the
  renderer is six fields, of which only batch `flags` lacked a bound.
- **Task 6.1** altered: the narrow scope-hypothesis grep matches 5 files at HEAD, not the 11 the
  plan measured — earlier phases of this task closed the difference.
- **Task 6.2** altered: the Pruning Ledger was deleted rather than updated; it narrated a previous
  rendered shape, which the phase's own instruction and the deliverable rules both forbid.
- **Task 8.1** altered: the mutation sweep ran as a code mutation per check. Deleting an assertion
  cannot make a suite fail — measured, it goes from 100 passed/0 failed to 99 passed/0 failed — so
  the step's stated intent was discharged by breaking the behaviour each check guards instead.
- **Task 8.2** altered: inspection of the real render found the zero-score blocker pile-up above,
  fixed in-phase.
- **Task 8.3** altered: the deployed-mode run caught three regressions every source-store-scoped
  run had missed, repaired in-phase.

## Verification

- Build: N/A
- Tests: Passed. `test-roadmap-generation.sh` 102 cases, `test-pending-decision-lib.sh` 10,
  `test-state-write-roadmap-regen.sh` 9, `test-validate-state.sh` 133,
  `test-orchestrate-conclusion-roadmap.sh` 85, plus every other suite named by each phase. All five
  roadmap-touching suites re-run green in DEPLOYED mode after the final redeploy.
- `deploy-headless.sh`: `RESULT=landed_verify_clean`, 43 checks, 0 failures.
- Gate 3 (deployed-vs-source drift): CLEAN. Its recorded baseline at the starting commit was 1
  FAIL on a sibling's path; that is now resolved too.
- Gate 4 (task-reference lint): PASS, 0 occurrences.
- `validate-state.sh`: exit 0, Check 13 PASS, no new finding attributable to this task's writes.
- Byte-identity: two consecutive `--print` runs are identical and identical to the `--regenerate`d
  file.
- Mutation sweep: 10 distinct code mutations across three suites, every one caught.
- Cross-repository render from this repository's deployed tree: sf1-engine 253 lines,
  sapience-app 257, BimodalLogic 290, `.dotfiles` 48 — each exit 0, nothing written in any of them.
- Files verified: Yes.

## Impacts

- Every status change, by any route, now re-renders the roadmap. Measured cost on live state:
  `generate-todo.sh` 13.17 s / 12.97 s, the post-redesign render 1.66-1.70 s — about +13%. The
  research report's carried 9.60 s / +17% figures were NOT reproduced; the base is 13.0 s here.
- `orchestrate-suggest-next-batch.sh`'s output changes in any repository where
  `roadmap_ext_blocked` is live, since such a task is now excluded from readiness. No task in this
  repository carries the field.
- The measured defect is fixed on real data: sf1-engine's roadmap no longer prints `/orchestrate
  10` for a partial task owing a decision, prints no command for held tasks 213, 64 and 239, and
  states "Nothing is runnable right now." while naming the one decision and two holds that would
  each free a task.
- A render now leaves `specs/ROADMAP.md` modified mid-dispatch; the path is admitted to the
  engine-written set so no Containment site drops it as a scope excursion.

## Follow-ups

See `records/followups.md` for the full account. In brief: no mechanical writer exists for
`review.state == "merged"`, so this repository's 18 completed milestones will persist at the top
until the operator marks them (its natural home is a concurrent sibling's declared territory this
cycle); the four string-shaped stores' goal-object migrations are instructed but not performed;
the `sf1-engine` kernel reader change gates that store's migration; moving the still-in-force
rules into this repository's own documents is listed in `records/retired-roadmap-context.md`;
rolling the deployed tree out to other repositories is a separate operator action; and
`roadmap_annotation` is now a field with no reader.

## References

- `specs/884_redesign_generated_roadmap_goals_milestones_runnable_batches/plans/01_roadmap-goals-milestones-batches.md`
- `specs/884_redesign_generated_roadmap_goals_milestones_runnable_batches/reports/01_roadmap-goals-milestones-batches.md`
- `specs/884_redesign_generated_roadmap_goals_milestones_runnable_batches/records/goal-link-migration.md`
- `specs/884_redesign_generated_roadmap_goals_milestones_runnable_batches/records/retired-roadmap-context.md`
- `specs/884_redesign_generated_roadmap_goals_milestones_runnable_batches/records/followups.md`
- `specs/archive/roadmap-retained-prose-20261217.md`
