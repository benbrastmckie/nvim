# Implementation Summary: Task #710

- **Task**: 710 - Partition slices from roadmap milestones, not from the diff
- **Status**: [COMPLETED]
- **Started**: 2026-11-25T19:11:00Z
- **Completed**: 2026-11-25T20:52:00Z
- **Effort**: ~1.75 hours
- **Dependencies**: 709 (completed), 705 (completed)
- **Artifacts**: plans/01_milestone-derived-partition.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Inverted `/slice` STEP 4's proposal source from a diff/directory-structure heuristic to a
milestone-membership-derived partition: a slice is now one roadmap milestone whose `paths` is
the union of its member tasks' recorded `file_scope`, and the target-to-work_ref diff is demoted
to a defect detector that surfaces paths attributable to no task rather than partitioning
anything. In the same record, demoted `slice-series.sh`'s `over_bar_no_reason` condition from a
document-wide refusal (exit 28) to a per-row advisory the operator signs off at the existing
proposal prompt. All five phases completed, redeployed, and verified end to end against real
repository data.

## What Changed

- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` — added
  `milestone_maturity_member_file_scope <state_file> <archive_file> <milestone_id>`: the
  deduplicated, sorted union of a milestone's member tasks' `file_scope`, reading both
  `active_projects` and the flattened archive, with the same degrade-to-empty-output contract
  the file's existing functions already use.
- `agent-system/extensions/core/scripts/tests/test-milestone-maturity-lib.sh` — six new union
  test cases (two-batch union, dedup, archived member, member with absent/empty `file_scope`,
  unknown milestone id, missing state file).
- `agent-system/extensions/core/scripts/slice-series.sh` — removed `ss_check_bar()`'s
  `ss_refuse 28 over_bar_no_reason` call; the function now reports the over-bar condition per-row
  via its existing `SLICE ...` line and refuses nothing. Exit code 28 is retained in the
  documented `EXIT CODES` table, annotated as no longer emitted by anything.
- `agent-system/extensions/core/scripts/tests/test-slice-series.sh` — rewrote the two exit-28
  assertions to assert the advisory outcome instead, and added a new case asserting `build`
  (not only `check`) completes for a document whose over-bar slice declares no reason.
- `agent-system/extensions/core/commands/slice.md` — STEP 4's draft-source paragraph now derives
  one slice per covered milestone from `milestone_maturity_member_file_scope`, never from the
  diff, directory structure, or `modified_files` as a hint; the diff is used only to compute an
  unattributable remainder declared on `not_landing` and enumerated under a new printed `defect`
  line; the `over_bar_no_reason` refusal bullet was replaced with the advisory sign-off
  description.
- `specs/decisions/slice-command-one-path-to-review.md` — four dated `**Amended by**` notes at
  every site whose ruling this work reverses (`## The mechanism`, `## Constraints held`,
  `## The size bar`, and the `Assertions amended` table), each preserving the original ruling's
  text in place.

## Decisions

- The union source is `file_scope`, never `modified_files` (settled in the plan; `modified_files`
  lives only in a task's own `.return-meta.json`, deleted along with the task directory at
  archival).
- The advisory demotion covers both an absent `over_bar_reason` and an invalid-reason-string case
  as one branch, matching the pre-existing `case single_file | generated_tree) : ;; *)`
  structure.
- `depends_on` for the milestone-derived slices is a linear chain in roadmap array order; the
  first included slice declares no edge.

## Plan Deviations

- **Phase 5.2**: the live `roadmap_milestones` contiguous-ready-run was empty at implementation
  time (M9, the only non-closed milestone, refuses `member_not_done` naming this very task, 710,
  which was still mid-implementation). Demonstrated the union/defect/advisory-bar mechanism
  directly against M9's real `file_scope` union and a real `git diff` instead of through a live
  STEP 1 "ready" admission — the only way to exercise real data at this point in this task's own
  lifecycle without faking the mechanism this plan actually changed. Recorded in
  `progress/phase-5-progress.json`'s `deviations` array and in the plan's own Phase 5
  verification notes.
- Two plan-text inaccuracies were discovered and reconciled in place (Phase 3's verification grep
  vs. its own required `modified_files` negation sentence; Phase 4's "already exercised twice"
  marker-convention claim, where only one exact-form instance existed). Both are recorded as
  non-blocking issues and in each phase's own verification notes.

## Verification

- Build: N/A (no compiled artifact)
- Tests: Passed — `test-milestone-maturity-lib.sh` 42/0 (30 baseline + 6 new cases, post-redeploy
  default resolution), `test-slice-series.sh` 46/0 (45 baseline + 1 new case, post-redeploy
  default resolution)
- Files verified: Yes — `bash -n` and `shellcheck` clean on both edited shell files;
  `deploy-headless.sh` RESULT=landed_verify_clean (41 checks, 0 failures); deployed copies of all
  three edited source-store files byte-identical to their source-store originals
- Real-data end-to-end: `check` on a real M9-derived document returned `OK`,
  `assigned=14 unassigned=0 in_two_slices=0 not_landing=48`, one `SLICE M9` line; a real
  over-bar/no-reason variant passed both `check` (`over=yes reason=-`) and `build` (slice built)
  without refusal
- Scoped touched-path check (`verify-touched.sh`, Batch Gate Deferral): 97 passed, 1 failed — the
  one failure (`test-lint-state-writer-boundary.sh`) confirmed isolated, unrelated to any file
  this task touched, and non-reproducible standalone (28/0 alone). Complete gate set deferred to
  the orchestration batch close.

## Impacts

- `/slice` STEP 4 no longer drafts synthetic path-shaped groupings; every proposal is now a real
  historical state (one milestone's worth of real commits), which is the only kind that can be
  built, tested, or reviewed in isolation.
- A path touched outside the task system is now loudly reported as a defect rather than silently
  folded into a slice.
- An over-bar milestone slice carrying a legitimately large generated tree no longer blocks the
  entire work branch from being cut; the operator signs it off once at the existing prompt.
- Surfaced a real, pre-existing data-quality defect in task 709's own `file_scope` declaration
  (a `__WHOLE_TREE__` sentinel and an absolute-path duplicate), logged for future cleanup.

## Follow-ups

- Task 709's `file_scope` carries a `__WHOLE_TREE__` sentinel and an absolute-path duplicate of
  `.claude-extensions.json`; a future cleanup pass (or a convention in
  `milestone_maturity_member_file_scope` for excluding non-literal/sentinel entries) would avoid
  a `glob_empty` refusal the next time M9 (or any milestone with a similarly-declared member) is
  actually cut.
- `test-milestone-maturity-lib.sh`'s local `pass()`/`fail()` wrappers double-increment
  `PASSED`/`FAILED` (pre-existing, unrelated to this task's edits; logged non-blocking).
- The `specs/` exclusion from the union/defect computation (a sibling record's scope) is
  expected to land next; until then, the defect list is `specs/`-heavy by design.

## References

- Plan: `specs/710_partition_slices_from_milestones_not_diff/plans/01_milestone-derived-partition.md`
- Research report: `specs/710_partition_slices_from_milestones_not_diff/reports/01_milestone-derived-partition.md`
- Amended decision record: `specs/decisions/slice-command-one-path-to-review.md`
