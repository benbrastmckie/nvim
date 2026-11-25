# Implementation Summary: Task #709

- **Task**: 709 - Declare the work branch and its maturity predicate
- **Status**: [COMPLETED]
- **Started**: 2026-11-25T16:14:57Z
- **Completed**: 2026-11-25T18:35:00Z
- **Effort**: ~2.3 hours
- **Dependencies**: 699 (completed)
- **Artifacts**: plans/01_work-branch-and-maturity-predicate.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Declared this repository's `integration_branch` value (`master`) in `.claude-extensions.json`,
extracted the previously-duplicated member done-ness rule into one shared library consumed by
both its prior call sites, added a "ready to cut" maturity predicate (a candidate resolver plus
a five-clause admission evaluator) with a paired test suite, wired a pre-proposal admission
check into `/slice`'s STEP 1, and documented both the declaration's second reader and the
predicate's ruling. All five plan phases are `[COMPLETED]` and individually committed.

## What Changed

- `.claude-extensions.json` — added the top-level `integration_branch: "master"` key.
- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` — new: the single home of
  the member done-ness rule (`milestone_maturity_done_open`), the candidate resolver
  (`milestone_maturity_candidate`), and the maturity predicate (`milestone_maturity_evaluate`,
  a five-value clause ladder).
- `agent-system/extensions/core/scripts/roadmap-integration.sh` — sources the new library;
  `MS_RENDER_JQ` calls the shared def instead of deriving `$done`/`$open` inline. Verified
  byte-identical `--print` output before/after.
- `agent-system/extensions/core/scripts/milestone-review-handoff.sh` — sources the new library;
  its `DERIVE_JQ` calls the shared def for `$done`, keeping its own narrower per-batch `open`
  derivation untouched.
- `agent-system/extensions/core/scripts/tests/test-milestone-maturity-lib.sh` — new: 30-case
  paired suite covering all five clauses, the ready case, the done-by-archive case, the
  candidate resolver's closed-skipping, clause-ladder ordering, and graceful degradation.
- `agent-system/extensions/core/scripts/tests/suite-classification.data` — classification row
  for the new suite.
- `agent-system/extensions/core/commands/slice.md` — new admission block at the head of STEP 1:
  checks the integration-branch declaration (refuse on mismatch, fail-open advisory when
  undeclared), resolves the candidate milestone, and evaluates the maturity predicate (refuse
  with the named clause, or print a resolution line and continue).
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` — names `/slice`
  as `integration_branch`'s second reader; adds a "## The Maturity Predicate" subsection
  documenting the library, its caller, the clause enum, and D1's ruling.
- `agent-system/extensions/core/manifest.json` — registered the new lib and test files in
  `provides.scripts` (required for `deploy-headless.sh` to deploy them).
- `agent-system/extensions/core/scripts/tests/test-roadmap-generation.sh`,
  `test-orchestrate-conclusion-roadmap.sh`, `test-migrate-roadmap-to-milestones.sh` — repaired
  each suite's own isolated `.claude/scripts/` fixture builder to include the new library
  dependency, required for the suites to keep passing post-extraction.
- `agent-system/extensions/core/index-entries.json` — mechanically-regenerated line-count sync
  for the declarations standard's index entry (457 -> 505 lines).

## Decisions

- The shared done-ness def returns `{archived, done, open}` (not just `{done, open}`), since
  `roadmap-integration.sh`'s title-lookup reduce also needs the flattened `archived` array —
  keeps the extraction a true single source rather than a partial one.
- `milestone_not_dispatched` sits LAST in the five-clause ladder, not first: a `planned`
  milestone whose only problem is an unfinished member refuses naming that member, matching the
  record's own worked example (`roadmap_milestones[0]` is M9, whose only declared member is 709
  itself).
- Status literals (`partial`, `blocked`, `planned`) are vetted through
  `status_vocabulary_is_valid` at library-load time rather than passed as bare literals, per the
  plan's explicit instruction to use `status-vocabulary.sh`.
- No change to `commands/slice.md`'s `allowed-tools` frontmatter: `commands/review.md` already
  sources a shared library under the same narrow allowlist, so the insertion follows that
  established precedent.

## Plan Deviations

- **Phase 2**: registered the new library in `manifest.json`'s `provides.scripts` (required for
  deploy) and repaired three test suites' own isolated fixture builders to copy it — neither was
  an explicit plan task but both were required and are covered by `__WHOLE_TREE__`.
- **Phase 3**: added `# shellcheck disable=SC2034` comments on the three ready-path
  result-variable assignments, matching `batch-admission-lib.sh`'s own precedent.
- **Phase 4**: registered the Phase 3 test file in `manifest.json` (caught by this phase's
  deploy doc-lint) and fixed two shellcheck findings surfaced by the same deploy.

## Verification

- Build: N/A (shell/markdown)
- Tests: `test-milestone-maturity-lib.sh` 30/30; `test-roadmap-generation.sh` 79/79;
  `test-milestone-review-handoff.sh` 19/19; `test-orchestrate-conclusion-roadmap.sh` 35/35;
  `test-migrate-roadmap-to-milestones.sh` 20/20; `test-batch-admission-lib.sh` 92/92;
  `test-review-stack-prepare.sh` 61/61; `test-slice-series.sh` 45/45;
  `test-skill-base-lifecycle.sh` 72/72; `test-migrate-roadmap-next-to-state.sh` 23/23.
  `verify-touched.sh`'s full scoped sweep (121 + 98 suites): 0 NEW failures attributable to this
  task (one pre-existing EXPECTED failure, one flake independently reproduced clean standalone).
- Files verified: Yes — every source-store file byte-matches its deployed copy;
  `roadmap-integration.sh --print` byte-identical across the Phase 2 extraction;
  `check-task-references.sh`/`check-record-versioning.sh` clean (0 blocking) over
  `agent-system/extensions/core`; live-verified `/slice`'s admission block refuses
  `member_not_done` naming member 709 against this repository's real state (the record's own
  VERIFY BY case), and fixture-verified both the `partial`-member refusal and the
  `completed`-member ready transition.

## Impacts

- `/slice` now refuses to propose a series against a work branch or milestone that is not
  declared mature, closing the gap the batch's own M9 milestone exists to fill.
- The member done-ness rule has exactly one home; a future change to it cannot silently
  desynchronize the renderer and the review-handoff script.
- `roadmap_milestones[0]` (M9) is currently its own only declared member, so the first `/slice`
  invocation after this lands will refuse with `member_not_done` naming that member — expected
  behavior, not a defect, per the plan's own D3 ruling.

## Follow-ups

- Three unordered territory overlaps the plan's Risks table named still need dependency edges
  (`update-task-status.sh --depends-on-add`) before those records dispatch: 702 against
  `milestone-review-handoff.sh`, 665 against `roadmap-integration.sh`, and 703/646 against
  `repo-level-declarations.md`/`suite-classification.data`. This is an orchestration-level
  action, not performed by this implementation dispatch.
- 3 pre-existing, unrelated unclassified-suite violations surfaced by
  `lint-unit-integration-boundary.sh` under the lean/sapience extensions — not caused by this
  task and out of its file_scope.

## References

- Plan: specs/709_declare_work_branch_and_maturity_predicate/plans/01_work-branch-and-maturity-predicate.md
- Report: specs/709_declare_work_branch_and_maturity_predicate/reports/01_work-branch-and-maturity-predicate.md
- Progress files: specs/709_declare_work_branch_and_maturity_predicate/progress/phase-{1..5}-progress.json
- Handoffs: specs/709_declare_work_branch_and_maturity_predicate/handoffs/phase-{1..5}-handoff-*.md
