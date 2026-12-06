# Implementation Summary: Task #767

- **Task**: 767 - Open /slice with a review-and-revise pass over the branch before any division
- **Status**: [COMPLETED]
- **Started**: 2026-12-06T00:00:00Z
- **Completed**: 2026-12-06T02:00:00Z
- **Effort**: ~2 hours
- **Dependencies**: None open
- **Artifacts**: plans/01_slice-branch-review-revise-pass.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Inserted `### STEP 2.5: The review-and-revise pass` into `commands/slice.md` on the STEP 2 ->
STEP 3 edge: a gated, skippable, in-command review of the (work_ref, target) diff that runs
before any division step, surfaces its findings, and applies any approved fixes as one commit
before the division is computed from the post-fix ref. Added static-assertion coverage pinning
the insertion point, the skip arm, the apply arm's ordering, and the `--skip-review`/grant
surface, then redeployed and closed out the gate accounting.

## What Changed

- `agent-system/extensions/git/commands/slice.md` -- new `### STEP 2.5` section (early
  `--skip-review` exit, in-command review instruction citing `code-reviewer-agent.md`'s severity
  vocabulary and `interactive-selection.md`'s Option Rendering Helper, zero-findings case, one
  `AskUserQuestion` with four fixed arms, response-handling bullets committing via
  `git-commit-scoped.sh` and reprinting the post-fix `work_sha`); STEP 2's `**Otherwise**:` clause
  retargeted to STEP 2.5; two new `allowed-tools` grants (`Edit`,
  `Bash(.claude/scripts/git-commit-scoped.sh:*)`) and an extended `argument-hint`; a one-sentence
  boundary note at STEP 4's "never an in-command fix" anchor distinguishing STEP 2.5 from STEP 4b;
  a local-only sentence in `## Agent Restrictions`.
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` -- ten new static assertions
  covering STEP 2.5's insertion point, its options array, the skip-arm and apply-arm
  response-handling bullets (including the never-STEP-4 ordering pin), the
  division-never-precedes-review guard, the single-`AskUserQuestion` pin, `--skip-review`
  parsing, the two new grants, a third independent Agent/Skill-absence re-assertion, and the
  STEP 4b boundary sentence. Two of these were revised mid-phase (see Decisions) to use a native
  bash substring test instead of a piped `grep`, after the first redeploy surfaced a Gate 17
  regression.
- `.claude-extensions.json` -- redeployed `source_content_digest`/`source_git_head` for the `git`
  extension (Phase 5).
- The regenerated deployed `.claude/**` tree (gitignored, not tracked).

## Decisions

- **In-command review, no `Agent` grant** (carried from the prior planning cycle's recorded
  decision): `code-reviewer-agent` is reachable only via the `Agent` tool, and
  `test-slice-series.sh` already carried two independent, deliberately duplicated static
  assertions pinning `commands/slice.md`'s `allowed-tools` line to name neither `Agent` nor
  `Skill`. The review runs in-command on `/slice`'s existing `Read`/`Glob`/`Bash(git:*)` grants,
  reusing `code-reviewer-agent.md`'s severity vocabulary and `interactive-selection.md`'s
  rendering rules by citation only.
- **Exactly one commit per invocation, not per finding**: approved fixes land as one
  `git-commit-scoped.sh` call with an explicit file list, limited to the paths the approved
  fixes edited, with no `--task` argument -- matching the already-supported un-task-scoped call
  shape and giving one well-defined post-fix sha to reprint and divide from.
- **Mid-phase fix, not a Phase 4 reopen**: the first redeploy attempt surfaced a Gate 17
  (`lint-scoped-commit-boundary.sh`) regression -- two of the new test assertions used a piped
  `grep -q 'git-commit-scoped.sh'` on captured text (a content check, never an actual script
  invocation), which the lint's line-oriented detection regex flags regardless of intent; the
  file's own `set -uo pipefail` did not satisfy the lint's literal `grep -qF 'set -o pipefail'`
  exemption (a different literal string than `-uo`). Fixed in place by replacing both checks with
  a native bash `[[ "$var" == *'git-commit-scoped.sh'* ]]` substring test -- no pipe, so the lint
  no longer matches -- re-verified load-bearing the same way as every other new assertion, and
  committed as part of Phase 5's own closing commit rather than reopening Phase 4.

## Plan Deviations

- **Phase 4 verification**: the plan's own Phase 4 verification criterion (run
  `test-slice-series.sh` and `test-slice-greenness.sh` together via the deployed
  `run-all.sh --only ...` with `CORE_TEST_SUBJECT_MODE=source-store`) hit a pre-existing,
  unrelated subject-resolution defect in `test-slice-greenness.sh`'s own bootstrap under that env
  var (it resolves `slice-greenness.sh` from the `git` extension's source directory but expects
  `deploy-root-guard.sh`, which lives in `core`'s source directory, alongside it).
  `test-slice-greenness.sh` has no dependency on `commands/slice.md` at all, so it carries no
  stale-deployed-copy risk and needed no override; ran the two suites separately instead (both
  green). Recorded non-blocking via `issue-record.sh`; not a regression from this task.
- **Phase 5 verification**: fixed a Gate 17 regression surfaced only at redeploy time (see
  Decisions above), in a file already owned by Phase 4's `Files to modify`, rather than reopening
  Phase 4.
- **Phase 5's standalone `verify-deploy.sh` task**: satisfied via `deploy-headless.sh`'s own
  built-in verify-deploy call rather than a second standalone invocation, which was correctly
  refused by the batch-gate-pending marker under this `/orchestrate` batch (`DEFERRED: ... the
  complete gate set is already owed to that session's own once-per-invocation batch-gate stage`)
  -- consistent with, not a deviation from, the plan's own "Under `/orchestrate`..." bullet.

## Verification

- Build: N/A (markdown command file and shell test file)
- Tests: `test-slice-series.sh` -- 119 passed, 0 failed (109 pre-existing + 10 new, all 10
  confirmed load-bearing by breaking each asserted property in place and confirming FAIL, then
  restoring byte-for-byte). `test-slice-greenness.sh` -- 1 passed, 0 failed (unaffected,
  pre-existing suite). Post-redeploy, both suites together via the deployed `run-all.sh` with
  `CORE_TEST_SUBJECT_MODE` unset: 2 passed, 0 failed.
- Gates: `verify-deploy.sh --only-gate 32` (option-rendering lint) PASS throughout. Gate 5
  (manifest category parity + content-hash equality) PASS after redeploy. Gate 17
  (scoped-commit boundary lint) PASS after the mid-phase fix. Gate 20 (orchestrator context
  budget): measured `75013 B`, unchanged from the starting-commit baseline figure -- the one
  pre-existing, accounted-for non-green gate, phrased baseline-relative per the plan.
- Files verified: Yes -- deployed `.claude/commands/slice.md` confirmed to carry STEP 2.5, both
  new grants, and the boundary sentence naming both `STEP 2.5` and `STEP 4b`.

## Impacts

- `/slice` now opens every invocation with a gated, skippable review-and-revise pass over the
  branch's own diff, before any division into slices is proposed, so a late-stage fix lands on
  the branch while it is still one body of work rather than being discovered per-slice after the
  stack is cut.
- The division (STEP 3's bar line, STEP 4's proposal) is now provably computed from the post-fix
  ref: STEP 2.5's commit lands strictly before STEP 3, and `check`/`build` are live working-tree
  reads with no cached figure, so no `slice-series.sh` schema change was needed.
- `/slice`'s `allowed-tools` grants grew by two (`Edit`, the scoped committer), both local-only;
  the command still writes nothing to a remote and mints no push grant.

## Follow-ups

- None.

## References

- `specs/767_slice_branch_review_revise_pass/plans/01_slice-branch-review-revise-pass.md`
- `specs/767_slice_branch_review_revise_pass/reports/01_slice_branch_review_revise_pass.md`
- `specs/767_slice_branch_review_revise_pass/progress/phase-1-progress.json` through
  `phase-5-progress.json`
