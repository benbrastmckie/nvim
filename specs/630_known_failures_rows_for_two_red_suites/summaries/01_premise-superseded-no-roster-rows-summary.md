# Implementation Summary: Task #630

- **Task**: 630 - Give test-deploy-propagation.sh and test-gate-registry-resolution.sh declared known-failures rows
- **Status**: [COMPLETED]
- **Started**: 2026-11-29T18:43:48Z
- **Completed**: 2026-11-29T19:05:00Z
- **Effort**: ~0.5 hours
- **Dependencies**: Task 629 (completed)
- **Artifacts**: plans/01_premise-superseded-no-roster-rows.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

The task's description asked for dated, attributed `known-failures.txt` rows for two suites it
claimed were red. Research (and this implementation's own live re-measurement, twice, at both
the starting commit and again post-redeploy) confirmed both suites are green under the real Gate
8 mechanism, so the description's premise was stale: both defects it named had already been
fixed independently (task 629's header correction for `test-deploy-propagation.sh`; commit
`a4e32ff9e` for `test-gate-registry-resolution.sh`'s case32 gate-29 cascade). Rather than
authoring a dishonest row for a passing suite, this implementation discharged the task's real
intent by appending a dated, attributed deliberate-exclusion comment note to
`agent-system/extensions/core/scripts/tests/known-failures.txt`, mirroring the file's existing
`test-typst-element-lint.sh` exclusion note, then redeployed and re-verified the roster's
EXPECTED/NEW signal is unaffected.

## What Changed

- `agent-system/extensions/core/scripts/tests/known-failures.txt` — appended a 14-line,
  `#`-prefixed deliberate-exclusion note naming `test-deploy-propagation.sh` and
  `test-gate-registry-resolution.sh`, citing the live tally evidence, each suite's specific
  attribution (header wording / fix commit), and the re-add condition. No pipe-delimited row
  added for either suite; no existing line modified or removed.
- `.claude/scripts/tests/known-failures.txt` — regenerated deployed mirror via
  `deploy-headless.sh --skip-verify`; confirmed byte-identical to the source-store file via
  `diff`. (Gitignored deploy artifact; not a git-tracked change.)

## Decisions

- **GREEN branch taken.** Both suites were re-measured live at the implementation-time starting
  commit (`c4911fb35e47a0037bfa515c077ac003f29a638d`) and again after the redeploy, both times
  via the real Gate 8 code path (`run-all.sh --only test-deploy-propagation.sh,test-gate-registry-resolution.sh`),
  both times returning `2 passed, 0 failed (0 expected, 0 NEW), 0 skipped, 2 total`. The plan's
  RED-branch contingency (authoring attributed pipe-delimited rows) was not needed.
- **No pipe-delimited row authored for either suite.** A row for a passing suite has no failure
  to annotate and would pre-annotate a genuine future regression as EXPECTED — the opposite of
  the roster's purpose. The task's real intent (a considered, attributed judgment about these two
  suites) was discharged via the comment note instead.
- **The complete Gate 8/Gate 29 battery and the full `verify-deploy.sh` gate set were deferred to
  the once-per-invocation orchestration-close batch gate stage**, per this dispatch's own Batch
  Gate Deferral directive. This phase's own scoped discharge was two `verify-touched.sh` runs
  (Phase 2 over the source-store path alone; Phase 3 over both the source-store and deployed
  paths), both selecting the same 4 suites
  (`test-gate8-expected-new-distinction.sh`, `test-orchestrate-cycle-plan.sh`,
  `test-run-all-failure-reporting.sh`, `test-run-all-selection.sh`) that read this manifest, all
  passing with 0 owed.

## Plan Deviations

- **Task 2.3** altered: Phase 2's literal verification wording ("`grep -c` probes identical to
  Phase 1's recorded values") cannot hold once a prose note names both suites — the naive
  substring probe reads `3`/`3`, not `0`/`0`, exactly as the file's pre-existing
  `test-typst-element-lint.sh` exclusion note already demonstrates (`grep -c test-typst-element-lint`
  returns `1`, not `0`, for the identical reason). Verified the real invariant instead: the
  anchored `^basename\.sh|` pipe-row pattern stayed at `0` for both suites, and the file's total
  pipe-delimited row count stayed at `3`, both before and after the edit. Logged via
  `issue-record.sh` (class `verification-criterion-imprecision`, severity `minor`).

## Verification

- Build: N/A (comment-only edit plus a standard redeploy)
- Tests: Passed — both named suites PASS under `run-all.sh --only`, identically before and after
  the edit/redeploy; all 4 `verify-touched.sh`-selected suites PASS in both Phase 2 and Phase 3
  runs; `deploy-headless.sh --skip-verify` exited `4` (the documented expected outcome).
- Files verified: Yes — `diff` between source-store and deployed `known-failures.txt` is empty;
  `git diff` on the source-store file shows only the intended 14 added comment lines; no
  task-number reference in the added hunk.

## Impacts

- The roster now carries an explicit, dated record of why `test-deploy-propagation.sh` and
  `test-gate-registry-resolution.sh` are not rostered, so a future contributor re-encountering
  the stale original task description will find the current, correct status in-tree rather than
  re-filing the same work.
- The roster's binary EXPECTED/NEW signal for these two suites is unchanged and will correctly
  flag either suite as NEW if it genuinely regresses in the future.

## Follow-ups

- Task 631 remains `[NOT STARTED]` although commit `a4e32ff9e` already applied the fix
  (`test-gate-registry-resolution.sh`'s case32 gate-29 cascade clearance) that its description
  appears to describe. A future pass over task 631 should reconcile its status against this
  already-landed fix rather than re-investigate it. (Recorded via `issue-record.sh`, class
  `stale-task-status`, severity `minor` — this task's own record only; no edit made under
  `agent-system/extensions/**` for it.)
- The complete Gate 8 suite battery and the full `verify-deploy.sh` gate set remain deferred to
  the once-per-invocation orchestration-close batch gate stage, per this task's Batch Gate
  Deferral directive — not yet discharged by this dispatch alone.

## References

- Plan: `specs/630_known_failures_rows_for_two_red_suites/plans/01_premise-superseded-no-roster-rows.md`
- Research report: `specs/630_known_failures_rows_for_two_red_suites/reports/01_premise-restale-check.md`
- Progress files: `specs/630_known_failures_rows_for_two_red_suites/progress/phase-{1,2,3}-progress.json`
- Handoff: `specs/630_known_failures_rows_for_two_red_suites/handoffs/phase-2-handoff-20261129T185040Z.md`
