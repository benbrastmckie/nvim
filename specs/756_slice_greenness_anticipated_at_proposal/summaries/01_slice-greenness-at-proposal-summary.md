# Implementation Summary: Task #756

- **Task**: 756 - slice_greenness_anticipated_at_proposal
- **Status**: [COMPLETED]
- **Started**: 2026-12-09T11:30:00Z
- **Completed**: 2026-12-09T15:10:00Z
- **Effort**: ~4 hours
- **Dependencies**: Shares write territory (`commands/slice.md`, `scripts/tests/test-slice-series.sh`) with tasks 748, 750, 752 -- batch-serialized, not excluded
- **Artifacts**: plans/01_slice-greenness-at-proposal.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`/slice` previously learned a division's gate greenness only after each slice was built. This
task adds proposal-time REPORTING over the already-shipped mechanisms: a three-state
greenness-verifiability statement at STEP 3/STEP 4, and a per-slice predicted-gate-status
forecast in STEP 4's proposal table, derived from declared `coupled_generated_surfaces` trigger
matches intersected with `verification_scope.project_gates[].input_corpus`. It separately closes
one unrelated leak in the same command file: STEP 4a of `/slice --plan` now commits the plan file
it writes, rather than leaving it uncommitted in the tracked `slice_plan_dir`.

## What Changed

- `agent-system/extensions/core/scripts/lib/coupled-surface-lib.sh` -- new; the four
  `_cgs_*` reader functions promoted out of `validate-artifact.sh`'s own inline helper block,
  byte-identical behavior, now a shared library with a second consumer.
- `agent-system/extensions/core/scripts/validate-artifact.sh` -- sources the promoted library in
  place of the removed inline block; every call site unchanged.
- `agent-system/extensions/core/manifest.json` -- registers the new library.
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` -- records the
  promotion as done, naming both consumers; corrects the stale "sole current reader" See Also
  line.
- `agent-system/extensions/core/index-entries.json` -- extends the summary for
  `repo-level-declarations.md` to name `coupled_generated_surfaces`/`verification_scope`;
  regenerates the derived `line_count`.
- `agent-system/extensions/git/commands/slice.md` -- STEP 1 sources `verification-scope-lib.sh`
  and resolves `closing_gate`/`project_gates`; STEP 3 prints the three-state
  greenness-verifiability line; STEP 4's standing sentence names the resolved state and the
  proposal gains a new `forecast` block (per-slice predicted RED/GREEN against declared project
  gates), invoking the new `slice-gate-forecast.sh`; STEP 4a now commits the plan file it writes
  (or overwrites) via `git-commit-scoped.sh` with an explicit single-file pathspec, on both
  write paths, with a named warning on commit failure; the `allowed-tools` frontmatter gains the
  new script's grant.
- `agent-system/extensions/git/scripts/slice-gate-forecast.sh` -- new; the per-slice
  predicted-gate forecast, fail-open end-to-end (including a jq-less environment, since
  `project_gates` is resolved before the candidate document is even read).
- `agent-system/extensions/git/manifest.json` -- registers the new script and its test suite.
- `agent-system/extensions/core/rules/git-workflow.md` -- adds the `Write/update slice plan`
  System Operations row.
- `agent-system/extensions/git/scripts/tests/test-slice-gate-forecast.sh` -- new; 14 cases
  covering usage refusals, the undeclared-repository no-op, the declared-with-predicted-red
  path, the GREEN (covered) path, and every fail-open negative.
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` -- adds the two DONE-WHEN
  static assertions, a fourth declared subject, and the STEP 4a clean-`slice_plan_dir` fixture.
- A regenerated `.claude/` deploy tree.

## Decisions

- Three greenness states, never a boolean: `closing_gate` alone governs the "unverifiable"
  statement; `project_gates` alone governs the predicted-red report.
- The forecast lives in a sibling script (`slice-gate-forecast.sh`), never a seventh
  `slice-series.sh` subcommand -- `slice-series.sh` is byte-unchanged by this task.
- `verification_scope_project_gates` is resolved BEFORE the candidate document is even read, so
  a jq-less environment fails open end-to-end rather than only within the declaration-reading
  functions in isolation.
- STEP 4a's commit fires on both the fresh-write and overwrite-an-already-matched-plan paths.

## Plan Deviations

- Phase 3 ("Preserve the fail-open posture... no jq...") was discharged by resolving
  `project_gates` before document validation rather than adding a separate jq-presence guard --
  an implementation detail within the plan's own stated goal, not a deviation from it.
- Phase 6: a first redeploy landed with `RESULT=landed_verify_red` due to an exec-bit regression
  on the two new files (written via a tool that doesn't set the executable bit). Fixed with a
  mode-only commit and a second, genuinely final redeploy.
- Added one GREEN-path case to `test-slice-gate-forecast.sh` beyond the plan's explicitly named
  cases -- additive coverage, not a deviation from what was required.

## Verification

- Build: N/A (bash scripts; `bash -n` and `shellcheck` clean on both new scripts)
- Tests: Passed -- `test-validate-artifact.sh`, `test-manifest-scripts-sync.sh`,
  `test-index-entries-schema.sh`, `test-generate-context-line-counts.sh`,
  `test-slice-series.sh` (137 passed against the source store and, post-redeploy, against the
  deployed tree), `test-slice-gate-forecast.sh` (14 passed), `test-validate-no-task-references.sh`,
  `test-guard-destructive-git.sh`, `test-suite-selection-dual-copy.sh` (post-redeploy).
- Files verified: Yes -- `diff -q` confirms every deployed copy matches its source-store
  original.
- Gates 3/5/13 (deployed-vs-source drift): PASS, no drift for any path this plan touched.
- `validate-context-budgets.sh`: violations unchanged at 10 relative to the starting commit.

## Impacts

- A division whose declared project gates would go red is now visible BEFORE any ref is built,
  letting the operator revise the division via the existing adjust-bar/revise/approve/cancel
  loop rather than discovering the red verdict only after a build.
- `/slice --plan` no longer leaves an uncommitted file in `slice_plan_dir`, closing a leak that
  previously cost a whole `/orchestrate` cycle when the next invocation's admission check found
  the tree dirty.
- `coupled_generated_surfaces` now has two consumers, matching the promotion trigger
  `repo-level-declarations.md` already named by name.

## Follow-ups

- Two non-blocking findings surfaced by `deploy-headless.sh`'s own verification pipeline during
  Phase 6, both recorded via `issue-record.sh` and deferred to the once-per-invocation batch
  close (see that gate's own accounting, not this task's):
  1. Gate 20 (eager-load context-budget ceiling): the live total now exceeds the recorded
     baseline by 42 B, partly attributable to this task's own single `git-workflow.md` table row
     -- an already-named, accepted risk in this plan's Risks & Mitigations table. Re-deriving
     the baseline is a deliberate, reviewed, append-only-commentary operation
     `orchestrator-context-budget.json`'s own header documents extensively; out of this task's
     scope.
  2. `skills/skill-orchestrate/SKILL.md`'s own ceiling overshoot: confirmed via `git log` to be
     caused entirely by concurrent, unrelated commits landed by a different process during this
     dispatch's run, not by any file this task touched.
- Declaring `verification_scope.project_gates`/`coupled_generated_surfaces` in a consumer
  repository (e.g. BimodalLogic) remains a separate, repo-local `/meta --local` act, per this
  plan's own Non-Goals.
- This task's part (b) output (a division leaving derived artifacts stale in every slice but the
  last) is the natural feed into task 748's "preparation required" trigger definition; this task
  does not define that trigger set itself.

## References

- `specs/756_slice_greenness_anticipated_at_proposal/reports/01_slice-greenness-at-proposal.md`
- `specs/756_slice_greenness_anticipated_at_proposal/plans/01_slice-greenness-at-proposal.md`
- `specs/756_slice_greenness_anticipated_at_proposal/handoffs/` (per-phase handoffs, phases 1-6)
