# Implementation Summary: Task #921

- **Task**: 921 - Efficiency criterion for open tasks
- **Status**: [COMPLETED]
- **Started**: 2026-12-24T17:13:00Z
- **Completed**: 2026-12-24T17:55:00Z
- **Effort**: 0.75 hours
- **Dependencies**: None
- **Artifacts**: plans/01_efficiency-criterion-open-tasks.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

All 24 open tasks now state an efficiency class in their description: 5 are class (a), 7 class
(b), 12 class (c), and every class (c) task owes before-and-after measurement in its own DONE
WHEN. The three unchosen branches are resolved in the descriptions of 906, 912 and 818, each with
grounds and a named recommendation. Only `description` and `last_updated` changed; no status
moved and nothing outside `specs/` was edited.

## What Changed

- `specs/state.json` — `description` and `last_updated` of 21 open tasks, written in one guarded
  `state-write.sh` call. 921, 922 and 923 already carried a class line and were left as they were.
- `specs/TODO.md` — regenerated from `specs/state.json` by `--regen-todo`.
- `specs/921_efficiency_criterion_for_open_tasks/records/efficiency-classification.json` —
  created: class, basis, old and new description per open task, and the pre-write baseline.

Classification, by the costliest path the deliverable adds work to:

| Class | Tasks |
|-------|-------|
| (a) no runtime cost | 640, 679, 818 (under its recommended verdict), 888, 921 |
| (b) bounded cost | 437, 718, 808, 833, 887, 906 (under its recommended branch), 912 |
| (c) recurring cost | 813, 815, 830, 883, 891, 905, 916, 917, 918, 919, 922, 923 |

The three resolutions:

- **906** recommends NO-SUITE-BY-CLASS. A resolver would add a Lake build to every Lean-touching
  phase close; the class adds one data row and no build. The resolver stays as the alternative,
  taken only if research shows per-path Lean verification is independently owed, and is then
  class (c). A proposed `file_scope` addition is recorded for its own dispatch:
  `scripts/tests/suite-selection-noclass.data` and `scripts/lib/unmapped-fallback-lib.sh`.
- **912** recommends the document-font-list gate: one check per document, and span-level cost
  only for a document that lists CMEX10. It asks for a document with no CMEX10 font to convert
  byte-for-byte as before. A proposed `file_scope` is recorded, since none is declared.
- **818** states network, a secret, unmeasured latency, partial failure and 282 to 374 input
  tokens per call as what an integration costs, weighed in the verdict against a baseline of
  zero. It recommends no integration unless research shows a benefit at one site that outweighs
  that cost.

## Decisions

- **The task's explicit DONE WHEN governed over the Description Budget.**
  `context/standards/task-creation-standard.md` sets a 3,000-character ceiling and sends an
  over-ceiling amendment to a report artifact. Nine of the 21 targets were already over it. Every
  addition was kept as short as states the criterion: ten of the twelve targets that started at
  or under the ceiling stay there. Two cross it: 912 (2,943 to 3,696; it had 57 characters of
  room and carries a resolution) and 918 (2,972 to 3,109; it had 28).
- **"Already states a concern" was decided by reading, not by keyword.** The six are 808, 813,
  818, 883, 887 and 918. 905, 679 and 888 match "token" only as a lexer token, an auth token and
  an agent-name token.
- **"Classify only" was read as "add no second criterion where one exists".** 918 already owes
  timings and got the class line alone. 813 and 883 name a cost but owed no timing, and both
  land on recurring paths, so DONE WHEN 1 required the timing sentence there.
- **A class is stated under the recommended branch** for 906 and 818, with the other branch's
  class and its owed measurement named beside it.
- **888 is class (a)** although it adds one list member to `engine_written_state_paths()`:
  nothing it lands executes, and its one eagerly loaded file is already bounded at 60 lines.

## Plan Deviations

- **Task 1.4** altered: additions were shortened to respect the 3,000-character Description
  Budget. They remain purely additive outside the three resolutions.
- **Task 2.4** altered: the scoped touched-path run exited 1 on one suite killed at the 600 s
  per-suite bound under load. That suite was re-run alone and passed, instead of re-running all
  109.

## Verification

- Build: N/A
- Tests: Passed, with one substituted re-run (below)
- Files verified: Yes

DONE WHEN, each shown against the live store:

1. 24 of 24 open descriptions match `EFFICIENCY CLASS: \((a|b|c)\)`; 12 of 12 class (c)
   descriptions name before-and-after measurement.
2. The 906, 912 and 818 diffs were read through: each names its recommendation and grounds.
3. `validate-state.sh --deep specs/state.json` exits 0 with 26 passed, 3 warnings, 0 failed,
   identical to the pre-write baseline. The three warnings predate this task (912 has no
   `file_scope` key; 923's dependency rationale has an empty `consumes`). `specs/TODO.md`
   carries all 24 class lines.
4. A structural diff of the store against a pre-write copy, with `description` and
   `last_updated` removed, is equal. 24 of 24 statuses equal their `status_before`. This task
   wrote only paths under `specs/`.

Scoped tier, per the dispatch's Batch Gate Deferral directive:
`verify-touched.sh --task-dir <task dir> specs/state.json specs/TODO.md` resolved 109 suites and
ran about 14 minutes under a load average of 22 to 31. Result: 106 passed, 1 skipped, 2 failed,
both on the 600 s per-suite bound. `test-gate-cache-equivalence.sh` is rostered as load-sensitive
and was reported EXPECTED. `test-orchestrate-cycle-plan.sh` was reported NEW; it had logged 661
PASS and 0 FAIL lines when killed, and its cost hint is 107 s. Re-run alone it passed 748 of 748
in 443 s. No path was left owed. The complete gate set was deferred to the batch stage and was
not run in this dispatch.

## Impacts

- Each of the 21 revised tasks meets its efficiency class at its own next dispatch. The twelve
  class (c) tasks cannot close without recorded before-and-after figures.
- 906, 912 and 818 no longer leave the expensive branch to whichever dispatch implements them.
- 906 and 912 each carry a proposed `file_scope` their own dispatch must apply. No `file_scope`
  was edited here.

## Follow-ups

- The description of 906's own task says `verify-touched.sh` is invoked from
  `orchestrate-build-dispatch.sh` and `orchestrate-batch-gate.sh`. Neither executes it: the first
  writes its invocation into each implement dispatch's directive, and the second only discharges
  the owed rows it leaves. 906 now states the path as found. The cost conclusion is unchanged.
- Sibling task 922's commits carried this task's writes: `2fd106a16` the `specs/state.json`
  descriptions and `66bffb7cc` the regenerated `specs/TODO.md`, because the phase-commit wrapper
  stages both files unconditionally. HEAD holds both as written; only the attribution in history
  differs, and this task's own phase-2 commit holds task-directory files alone.
- A description-only write to `specs/state.json` costs a 109-suite scoped run in which no suite
  reads a description field. This is the same gap the plan recorded, now measured at about 14
  minutes under load.
- 808's campaign of repeated rentals has no stated run count or total price. It was classified
  only, as the task instructs for a description that already states a cost.

## References

- `specs/921_efficiency_criterion_for_open_tasks/plans/01_efficiency-criterion-open-tasks.md`
- `specs/921_efficiency_criterion_for_open_tasks/records/efficiency-classification.json`
- `specs/921_efficiency_criterion_for_open_tasks/issues.jsonl`
- `.claude/context/standards/task-creation-standard.md`, "Description Budget"
