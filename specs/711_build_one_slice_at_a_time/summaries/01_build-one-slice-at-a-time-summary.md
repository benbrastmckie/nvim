# Implementation Summary: Task #711

- **Task**: 711 - Build one slice at a time, in declared roadmap order
- **Status**: [COMPLETED]
- **Started**: 2026-11-25T20:25:00Z
- **Completed**: 2026-11-25T21:05:00Z
- **Effort**: ~1.75 hours
- **Dependencies**: Task 710 (completed)
- **Artifacts**: plans/01_build-one-slice-at-a-time.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Added per-slice selection to `scripts/slice-series.sh` and made strict serialization the normal
mode for `/slice`. A new `next` subcommand returns the single next uncovered slice by
`roadmap_milestones` array order, reading coverage from the series document's own
`slices[].state`. A new `build --only <id>` selector materializes exactly one slice, leaving
every other slice's recorded fields byte-identical. `/slice` STEP 5 now calls `next` then
`build --only <id>` and prints exactly one push line per invocation, never a stack.

## What Changed

- `agent-system/extensions/core/scripts/slice-series.sh` — added `ss_cmd_next` (reads
  `specs/state.json`'s `roadmap_milestones` in array order, inlines the non-closed-milestone
  filter with a pointer comment to `milestone_maturity_candidate`, reports
  `NEXT <id> declared=yes|no state=<value|->`, performs no git resolution, writes nothing); added
  `--only <id>` parsing in `ss_main`'s `build` arm, a pre-loop `only_slice_unknown` (exit 31)
  existence refusal, and one early `continue` inside `ss_cmd_build`'s existing per-slice loop;
  updated the SUBCOMMANDS/USAGE/EXIT CODES header blocks and `ss_usage`/refusal messages to the
  four-subcommand set.
- `agent-system/extensions/core/scripts/tests/test-slice-series.sh` — added a `write_state_json`
  fixture helper; 9 `next` behavioral cases plus a no-ranker static assertion (Phase 1); 5
  `build --only` cases (Phase 2). Suite is 64/64 green both under
  `CORE_TEST_SUBJECT_MODE=source-store` (pre-redeploy) and with no override (post-redeploy).
- `agent-system/extensions/core/commands/slice.md` — STEP 5 now calls `next`, branches on
  `declared=yes` (build `--only <id>`, print one push line), `declared=no` (name the undeclared
  milestone, stop), or exhaustion (print nothing-left, stop); the `waits on` sample block is
  removed. STEP 6's rebuild-due bullet narrowed to `build --only <id>`. STEP 4's "approve" option
  description corrected to "build the next slice" (was "build every slice that can be built",
  which contradicted the new behavior).
- The deploy tree (`.claude/scripts/slice-series.sh`, `.claude/scripts/tests/test-slice-series.sh`,
  `.claude/commands/slice.md`) was regenerated via `deploy-headless.sh` and confirmed
  byte-identical to the source-store originals.

## Decisions

- Followed the plan's own D1-D9 verbatim (build-scoping STEP 5 reading, STEP 6 narrowed together
  with STEP 5, exit 31 for an unknown `--only` id, coverage keyed on `state == "merged"` alone,
  exhaustion prints nothing/exits 0, no re-application of the maturity predicate inside `next`,
  the inlined jq filter rather than sourcing `lib/milestone-maturity-lib.sh`, no git resolution in
  `next`, and the "stack of reviewable slices" wording left unchanged).
- No ranking, scoring, weighting, or fan-out-counting mechanism was introduced anywhere — verified
  by a static grep assertion added to the suite and by the same grep over all three changed files
  in Phase 4.

## Plan Deviations

- **Phase 2 test fixture** (not a plan task, a fixture bug caught during implementation): the
  `--only` single-ref-isolation test initially used `git for-each-ref 'refs/heads/slice/*'` to
  count created refs; git's ref-pattern glob does not cross `/`, so it matched zero refs even on
  a correct build. Fixed by scoping the glob to the series id (`refs/heads/slice/s1/*`).
  Implementation was correct throughout; only the test assertion was wrong.
- **Phase 3**: beyond the literal checklist, corrected STEP 4's "approve" `AskUserQuestion` option
  description ("build every slice that can be built" → "build the next slice"), since the old
  text directly contradicted Decision D1 and sat in the same file/step being edited for exactly
  that reason.
- **Phase 4**: the scoped touched-path check (`verify-touched.sh`, no args) widened to 118 suites
  because the shared working tree currently carries other concurrent batch tasks' dirty files, not
  task 711's own. `test-slice-series.sh` (the suite covering this task's edits) passed cleanly.
  Two unrelated suites failed for environmental/concurrency reasons (a 600s per-suite TIMEOUT
  under heavy concurrent load on `test-gate-cache-equivalence.sh`; a "specs/events.jsonl changed
  during the fixture" assumption violated by this being a live multi-task batch session, on
  `test-git-commit-scoped.sh`). Neither failure references or exercises any of this task's three
  edited files. Phase 4 closed as `[COMPLETED WITH EXCLUSIONS]` with a full Reasoned Exclusions
  record rather than `[PARTIAL]`; see the plan file for the five-condition admission-test
  walkthrough.

## Verification

- Build: N/A (shell scripts and markdown; `bash -n` and `shellcheck` clean on `slice-series.sh`)
- Tests: Passed — `test-slice-series.sh` 64/64 green pre-redeploy
  (`CORE_TEST_SUBJECT_MODE=source-store`) and post-redeploy (no override)
- Files verified: Yes — `.claude/scripts/slice-series.sh`, `.claude/scripts/tests/test-slice-series.sh`,
  and `.claude/commands/slice.md` confirmed byte-identical to their source-store originals after
  `deploy-headless.sh`
- All four record VERIFY BY clauses observed directly: (a) `next` on the real series document
  returns exactly one id (`NEXT M9 declared=no state=-`), exit 0; (a, ordering) reordering
  `roadmap_milestones` in a throwaway sandbox copy changed `next`'s answer with no other input
  changed, and the real `specs/state.json` was never touched; (c) `build --only <id>` in a sandbox
  created exactly one ref and left the rest of the series byte-identical; (d) the deployed `/slice`
  STEP 5 prints exactly one push line, traced read-only per `pr-prohibition.md` (never invoked);
  (grep) no scoring/weighting/ranking/fan-out/topological code outside comments/assertion-strings
  in the changed files.

## Impacts

- `/slice` now builds and pushes one slice per invocation by default, matching the record's
  charter of strict serialization. An operator who wants a different next slice reorders
  `roadmap_milestones` via `/roadmap` rather than invoking any ranking mechanism (none exists).
- `depends_on` between slices is now effectively an ordering hint rather than an enforced gate
  under strict serialization, exactly as the record's own "Consequence Worth Recording" section
  anticipated — no code implements or exploits this; it falls out of `next`'s own coverage logic
  (a later slice's sole dependency, by construction the immediately preceding one in series
  order, is always already merged by the time `next` reaches it).

## Follow-ups

- The "## The visible stack and re-derive, never rebase" prose section in `commands/slice.md`
  (after STEP 7) still describes building a dependent slice early against an unmerged
  predecessor via "revise" at STEP 4. Under the new `next`-driven STEP 5, `next` cannot return a
  later slice while an earlier one is unmerged (coverage keys on `state == "merged"` alone), so
  that early-build path is no longer reachable through STEP 5 as written. This section was
  outside this task's declared file/task scope (only STEP 5, STEP 6's rebuild bullet, and STEP
  4's cost line were authorized) and was deliberately left untouched — worth a future look.
- The two environmentally-failed suites from Phase 4's touched-path check
  (`test-gate-cache-equivalence.sh`, `test-git-commit-scoped.sh`) will be independently re-run by
  the orchestration's own once-per-invocation batch-close gate stage, per the dispatch's Batch
  Gate Deferral directive; no further action by this task is needed.

## References

- Plan: specs/711_build_one_slice_at_a_time/plans/01_build-one-slice-at-a-time.md
- Report: specs/711_build_one_slice_at_a_time/reports/01_build-one-slice-at-a-time.md
- Progress: specs/711_build_one_slice_at_a_time/progress/phase-{1,2,3,4}-progress.json
