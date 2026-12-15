# Implementation Summary: Task #847

- **Task**: 847 - Capture deletions and rename pairs when a milestone's member file_scope is derived and validated
- **Status**: [COMPLETED]
- **Started**: 2026-12-15T11:14:21Z
- **Completed**: 2026-12-15T13:15:00Z
- **Effort**: ~2 hours
- **Dependencies**: None
- **Artifacts**: plans/01_deletion-rename-derivation.md (this implementation's plan)
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

A milestone's slice territory was derived as the deduplicated union of its member tasks'
recorded `file_scope`, a declaration that is never reconciled against the difference it is
later cut over. This landed the fix on two independent seams: the derivation now resolves a
declared path through the live rename map, and a new status-aware refusal
(`ss_check_no_unclaimed_deletions`, exit code `36 unclaimed_deletion_or_rename`) in
`slice-series.sh` makes an unclaimed deletion or rename a named refusal instead of a silently
excluded path. `commands/slice.md`'s STEP 4 defect-detector fold was narrowed so it stops
pre-empting the new refusal, and the deployed tree was regenerated and the three original
sightings re-checked against live state.

## What Changed

- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` — added
  `_mml_resolve_renames` and two optional trailing arguments (`target_commit`,
  `work_ref_commit`) to `milestone_maturity_member_file_scope`, threaded straight through
  `goal_maturity_member_groups`'s own internal call. Omitting either argument reproduces
  today's output byte for byte (verified by diff). A renamed-and-heavily-edited file that
  git's similarity heuristic reports as delete+add is left unchanged — a graceful degrade, not
  a silent miss, since the companion validation seam independently catches the `D` side.
- `agent-system/extensions/core/scripts/tests/test-milestone-maturity-lib.sh` — Case group 9g:
  a real throwaway git repository exercising rename-following, an unresolvable-commit degrade,
  and a non-repository-CWD degrade.
- `agent-system/extensions/git/scripts/slice-series.sh` — new `ss_check_no_unclaimed_deletions`
  (self-contained, its own `git diff --find-renames --name-status -z` invocation), the shared
  `_ss_path_matches_glob` helper (factored out of `ss_check_assignment_and_globs`'s own idiom),
  the two call sites (`ss_cmd_check`, `ss_cmd_build`, both before
  `ss_check_assignment_and_globs`, after `ss_check_ancestor`), and the `36` exit-code table row.
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` — the K4 deletion regression
  fixture, the `not_landing`-independence case (the one that actually reproduces K4's own
  silent-OK symptom against the pre-fix script), the standing-`specs/**`-exemption case, the
  rename case, and the dead-trigger guard extended to pin `unclaimed_deletion_or_rename`.
- `agent-system/extensions/git/commands/slice.md` — STEP 4's two call-site bullets now pass the
  resolved target/work_ref commits into the derivation; the defect-detector fold now excludes a
  `D`-status path and the old half of an `R###` pair so the new check fires instead of being
  pre-empted; the reachable-refusal-set sentence, the `23 path_unassigned` pre-emption bullet,
  the three-code remedy paragraph, and the `check`-refusal bullet list are all updated to match.
- Regenerated deployed `.claude/**` tree (this repository and the consumer repository
  `sf1-engine`, both via `deploy-headless.sh`).

## Decisions

- **D1–D6** (recorded in the plan): both seams are warranted (derivation prevents, validation
  catches); the new check runs before `ss_check_assignment_and_globs`; the standing
  `specs/**` exclusion is exempt from the new check but a document `not_landing` glob is not;
  the derivation never injects an undeclared deletion into the union; the authoring seam is
  rejected; exit code `36` is the next free code.

## Plan Deviations

- **Phase 3's own Verification claim** ("no step in this phase reads its subject from the
  deployed `.claude/**` tree ... so no pre-redeploy true-read mechanism is needed") was checked
  at implement time and found inaccurate: `test-slice-series.sh` resolves both `slice-series.sh`
  and `commands/slice.md` via `common_test_resolve_subject`'s deploy-tree-first default, the
  same staleness hazard already hit in Phase 2. Corrected in place (annotated with a
  strikethrough correction) rather than silently left wrong; verification was still performed
  correctly via the dual-mode strategy (default-mode for the other suites,
  `CORE_TEST_SUBJECT_MODE=source-store` to true-read the edited subject).
- Sightings 1 and 3 could not be reproduced exactly as the task record described: the specific
  milestones involved (A1, SS1, and K4's own roadmap entry) have all since closed, with their
  `batches` emptied by this codebase's own roadmap-closing convention. Reported as
  deferred/no-longer-live-state findings rather than asserted from the record — see Verification
  below for what was actually measured in their place.

## Verification

- Build: N/A (bash/markdown)
- Tests: Phase-scoped suites all green at each phase (4/4, 4/4, 6/6), and the full 10-suite
  union green after the Phase 4 redeploy (10 passed, 0 failed, 0 skipped).
- Files verified: Yes
- `deploy-headless.sh`: PASS, 43 checks, 0 failures (this repository); PASS, 14 checks,
  0 failures (`sf1-engine`, the consumer repository).
- `verify-deploy.sh --only-gate 3,5,13`: PASS, 4 checks, 0 failures.
- `verify-touched.sh` over the five touched paths (post-redeploy): 10/10 suites passed, 0 owed,
  0 no-suite-by-class.
- Sighting 2 (K4 deletion): reproduced and fixed live. After redeploying `sf1-engine`, `check`
  against `specs/.orchestration/slices/integration-work-to-main-k4.json` refuses exit 36
  `unclaimed_deletion_or_rename`, naming `sf1-v2/kernel/src/fixture/index.ts` (status D) — the
  first unclaimed D/R path in diff order. The literal path the task record cited
  (`sf1-v2/kernel/test/kit/index.ts`) is independently confirmed still an undeclared deletion in
  the live diff and absent from the k4 slice's own declared paths, so it too would refuse 36 if
  encountered first; the mechanism catches the sighting's own defect class even though branch
  drift since the sighting was recorded moved which path is hit first.
- Sighting 3 (A1/SS1 renames): deferred. Both milestones closed 2026-12-14 (after the sighting's
  `recorded_at`), with `batches: []` per the roadmap-closing convention. No live member
  declaration remains to reproduce the specific cross-milestone disagreement. Every other
  currently open milestone with non-empty batches (O6, S2, S3, K6, S4, AO1, L1, SS2, PA1, A2,
  DE1, SF2-1..4) was checked directly: 3-argument vs 5-argument
  `milestone_maturity_member_file_scope` output is byte-identical for all of them.
- Sighting 1 (19 hand-repaired entries): covered by the same all-open-milestones check — no
  re-staleness found; the mechanism that would resolve a recurrence without an operator edit is
  directly demonstrated by Phase 1's own regression suite against a real git repository.

## Impacts

- A future `/slice` run over a milestone whose member declared a path at its pre-rename
  location will resolve it to the live location with no operator edit, once `commands/slice.md`
  passes STEP 2's resolved commits through (now wired).
- A future `/slice` candidate whose territory contains an unclaimed deletion or rename will be
  refused by name (`36 unclaimed_deletion_or_rename`) at `check`/`build` time, rather than
  shipping a slice inconsistent with the work ref and discovering it only downstream (as K4
  did).
- The complete gate set for this orchestration cycle is still owed at the once-per-invocation
  batch close (not discharged independently by this task).

## Follow-ups

- Repairing the nine ready milestones' existing stale declarations, and dispositioning the 962
  unassigned difference paths, remain out of scope here — each is its own separate task in the
  consumer repository, per the original task's own OUT OF SCOPE section.
- The sf1-engine K4 candidate itself still has at least one unclaimed deletion
  (`sf1-v2/kernel/src/fixture/index.ts`, and the originally-cited
  `sf1-v2/kernel/test/kit/index.ts`) that this task's mechanism now refuses rather than lands;
  resolving those declarations is a consumer-repository task, not this one.

## References

- `specs/847_fix_file_scope_deletion_rename_derivation/plans/01_deletion-rename-derivation.md`
- `specs/847_fix_file_scope_deletion_rename_derivation/reports/01_deletion-rename-derivation.md`
- `specs/847_fix_file_scope_deletion_rename_derivation/progress/phase-{1,2,3,4}-progress.json`
