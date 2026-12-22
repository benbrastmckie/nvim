# Implementation Summary: Task #910

- **Task**: 910 - Slice squash and PR landing modes, remembered
- **Status**: [COMPLETED]
- **Started**: 2026-12-21
- **Completed**: 2026-12-21
- **Effort**: ~3 hours across 5 phases
- **Dependencies**: None
- **Artifacts**: plans/01_slice-landing-modes.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Gave `/slice` a landing mode chosen by flag (`--pr` or `--squash`) and remembered per repository.
`--pr` keeps the existing push-branch-then-open-request path; `--squash` lands the already-built,
already-one-commit slice directly on the target branch via one printed `/please push` line, opens
no request, skips the reviewer and body gates, and records the slice `merged` on the next
invocation once the target contains it. The mode is remembered in a durable per-repo record under
`specs/.orchestration/` and resolved with a printed source (`flag`, `last used`, `series`, or
`default`).

## What Changed

- `agent-system/extensions/git/scripts/slice-series.sh` — added the `landing-mode get|set`
  subcommand over `specs/.orchestration/slice-landing-mode.json`, optional `landing_mode`
  validation in `check`/`reconcile`, and a structural squash no-stack gate in `build` (a dependent
  slice builds on the target only after its predecessor has landed).
- `agent-system/extensions/git/commands/slice.md` — wired the two flags, their mutual-exclusion
  refusal (printed ahead of STEP 1), STEP 1's mode resolution and printed `mode=<pr|squash>
  source=<...>` line, the series-lock carry-forward (naming the other flag on a continue is
  refused by name), and the squash-mode terminal path in STEP 5/6/7 that prints the open
  `git_command` `/please push` form and performs no forge write.
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` — added coverage for
  `landing-mode get/set`, `check`/`reconcile` with `landing_mode` present and absent, the squash
  no-stack build behavior, and static checks over the command prose's mutual-exclusion text and
  STEP 1/5/6 wiring. Suite count rose from the 209/0 baseline to 225/0.
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` — cross-referenced
  the new per-repo landing-mode record.
- `agent-system/extensions/git/README.md` — documented the landing-mode surface.
- `agent-system/extensions/core/index-entries.json` — `line_count` reconciliation for the moved
  entries (Phase 4).
- `.claude-extensions.json` — rewritten by `deploy-headless.sh` as a side effect of regenerating
  the deployed tree from the source store.

## Decisions

- The printed mode-resolution parenthetical needed a fourth variant (`from series`) beyond the
  plan's literal three (`flag | last used | default`), because an in-flight series' own recorded
  `landing_mode` is a distinct source from the per-repo last-used record; printing it as "last
  used" would misattribute it (Phase 2 deviation, see below).
- The squash path reaches the target branch through the existing open `git_command` `/please
  push` grant class — no new grant class was introduced, no autonomous push is made, and `/slice`
  stays user-only throughout.

## Plan Deviations

- **Task 2 (printed landing line)** altered: added a fourth "from series" printed variant so an
  in-flight series' own recorded `landing_mode` is never misattributed to the per-repo last-used
  record.

## Verification

- Build: N/A (shell/markdown)
- Tests: Passed — `test-slice-series.sh` reports 225 passed, 0 failed both against the deployed
  tree (no `CORE_TEST_SUBJECT_MODE`) and against the source store (`CORE_TEST_SUBJECT_MODE=source-store`),
  an identical count confirming the redeploy carried every edit.
- Files verified: Yes

## Impacts

- A repository that lands slices as single commits directly on the target branch no longer needs
  a manual, out-of-band landing step or a hand-edit of slice state afterward; `--squash` and the
  remembered-mode default cover that workflow inside `/slice` itself.
- `reconcile` now recognizes a squash-landed slice (content-match against the target) and closes
  its fully-terminal milestone, keeping `ROADMAP.md` and `state.json` in sync without an operator
  touching them by hand.

## Follow-ups

- `test-batch-admission-lib.sh` case (21e) — a git-subprocess-count invariant in
  `_bal_layer3_last_commits` (`agent-system/extensions/core/scripts/lib/batch-admission-lib.sh`)
  — failed NEW (not in `known-failures.txt`) during Phase 5's scoped touched-path check
  (`count_1=1651 count_10=1816` instead of 1/1, reproduced 3/3 runs). The failing file and its
  test are both git-clean and were last touched by an unrelated, much older task; this task's own
  six edit targets have no functional relationship to it. Recorded via `issue-record.sh`
  (`iss_1797881576096_xrYtXj`) as unrelated to this task's work; disposition is deferred to the
  once-per-batch orchestration close rather than fixed here, since `batch-admission-lib.sh` is
  outside this task's declared edit targets.
- The complete gate set (beyond the scoped touched-path check run in Phase 5) is deferred by name
  to the once-per-invocation batch orchestration close, per this dispatch's Batch Gate Deferral
  directive — not forgiven, just not independently run a second time in this dispatch.

## References

- `specs/910_slice_squash_and_pr_landing_modes_remembered/plans/01_slice-landing-modes.md`
- `specs/910_slice_squash_and_pr_landing_modes_remembered/reports/01_slice-landing-modes-research.md`
- `specs/910_slice_squash_and_pr_landing_modes_remembered/progress/phase-1-progress.json` through `phase-5-progress.json`
