# Implementation Summary: Task #909

- **Task**: 909 - Reconcile landed slices and milestones when `/slice` starts
- **Status**: [COMPLETED]
- **Started**: 2026-12-21T00:00:00Z
- **Completed**: 2026-12-21T00:00:00Z
- **Effort**: ~2 hours
- **Dependencies**: None
- **Artifacts**: plans/01_reconcile-landed-milestones.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Added a new `reconcile` subcommand to `slice-series.sh` that brings the slice and milestone
layers up to date before anything reads them, wired it as the unconditional first executable
step of `/slice`'s STEP 1 (ahead of the admission check), and redeployed. A squash-landed slice
is now recognized by content and marked `merged` on every invocation, and a milestone whose
slice has landed and whose declared members are all terminal is closed in both fields its two
readers consult (`progress.status` and `review.state`), with the roadmap regenerated through
the existing `state-write.sh --regen-todo` chain.

## What Changed

- `agent-system/extensions/git/scripts/slice-series.sh` — added `ss_cmd_reconcile` (globs
  `specs/.orchestration/slices/*.json`, degrades and skips any document that fails to parse or
  whose target/work_ref fail to resolve, generalizes the content-based `merged=yes` test from a
  report to a write, then closes every fully-terminal landed milestone via one batched
  `state-write.sh --regen-todo` call), registered it in `ss_main`'s dispatch and usage text, and
  updated the file's header documentation (now seven subcommands, not six).
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` — added
  `install_reconcile_scripts` (installs `state-write.sh`, `roadmap-integration.sh`,
  `generate-todo.sh`, `task-lock.sh` into the sandbox), `install_reconcile_milestone_state`, and
  `make_reconcile_repo`, plus fixture cases covering all three DONE WHEN scenarios (squash-land
  + close, second-invocation no-op, open-member-stays-open), a degrade-and-skip case for
  malformed/unresolvable documents, and a static check pinning STEP 1's wiring in
  `commands/slice.md`. Also widened a pre-existing static assertion's exclusion from the literal
  string `lib/common.sh` to a generic `/lib/` match, since the new required
  `source "${SCRIPT_DIR}/lib/milestone-maturity-lib.sh"` line tripped it despite the check's own
  stated intent already covering any `lib/` file.
- `agent-system/extensions/git/commands/slice.md` — inserted the `reconcile` call as STEP 1's
  first executable step, ahead of the admission check's own `source` lines, with its output
  printed verbatim and a dirtiness-gated scoped commit (`git-commit-scoped.sh`, literal session
  `"sess_slice_reconcile"`) over exactly `specs/state.json` and `specs/ROADMAP.md`.

## Decisions

- Wrote a dedicated `install_reconcile_milestone_state`/`make_reconcile_repo` fixture pair
  rather than extending the existing `install_milestone_fixture`, whose hardcoded milestone id
  and member shape do not fit the milestone-grain match (slice id == milestone id) or the
  open-member variant this subcommand's fixtures need.
- Used the literal `"sess_slice_reconcile"` for the STEP 1 commit's `--session` value: `/slice`
  has no `$session_id` variable at STEP 1 and no series id yet to compose one from; this matches
  STEP 4a's/STEP 5's own `sess_slice_<series_id>` precedent and its stated rationale
  (`git-commit-scoped.sh` needs only a non-empty attribution string).

## Plan Deviations

- **Task 1 (sandbox script list)**: confirmed empirically rather than assumed — the plan's named
  four scripts (`state-write.sh`, `roadmap-integration.sh`, `generate-todo.sh`, `task-lock.sh`)
  suffice; `generate-todo.sh`'s own `generate-task-order.sh` dependency is a non-fatal warning
  path left uninstalled, since the fixtures assert against `state.json`/`ROADMAP.md`, never
  `TODO.md`.
- **Task 1 (fixture seeding)**: wrote a dedicated fixture helper instead of extending
  `install_milestone_fixture` (see Decisions above).
- **Task 2 (`--session` value)**: used a fixed literal instead of a nonexistent `$session_id`
  variable (see Decisions above).
- **Phase 3 verification**: closed `[COMPLETED WITH EXCLUSIONS]` — `deploy-headless.sh`'s clean
  verify and the dispatch's `--task-dir`-qualified `verify-touched.sh` invocation each surfaced
  exactly one pre-existing, unrelated finding (a shellcheck warning dated 2026-12-18, and a
  flaky git-subprocess-count assertion in `test-batch-admission-lib.sh` reproduced identically
  against the pristine starting-commit worktree). See the plan's own `#### Reasoned Exclusions`
  table under Phase 3 for the full record.

## Verification

- Build: N/A
- Tests: `test-slice-series.sh` — 209 passed, 0 failed, both source-store (pre-redeploy) and
  deployed-copy (post-redeploy) resolution; baseline at the starting commit was 204 passed, 0
  failed.
- Files verified: Yes

## Impacts

- `/slice` no longer offers a milestone whose first cut already landed as still-cuttable work,
  and no longer renders a landed-and-fully-terminal milestone as `ready to slice` in
  `specs/ROADMAP.md`. The hand reconciliation an operator previously performed between a landing
  and the next cut is removed.
- A milestone with an open member whose earlier cut landed correctly stays open; reconciling
  that case was explicitly left to future `/slice`/`/roadmap` work, per the plan's own
  Non-Goals.

## Follow-ups

- Two pre-existing, unrelated findings were observed and recorded (not fixed, out of this
  task's edit scope): a shellcheck `SC2034` warning at
  `agent-system/extensions/core/scripts/tests/test-recap-session-stop.sh:287`, and a flaky
  git-subprocess-count assertion ("(21e)") in `test-batch-admission-lib.sh` that appears
  sensitive to ambient concurrent load. Neither blocks this task; both are recorded in
  `issues.jsonl` for separate attention.
- The reopen-after-closing asymmetry (a milestone closed by `reconcile` that later gains a
  brand-new open member stays excluded from `milestone_maturity_candidate`) is an explicit
  Non-Goal of this task's plan, recorded there as a follow-up for `/roadmap`.

## References

- `specs/909_slice_reconcile_landed_milestones_at_invocation/plans/01_reconcile-landed-milestones.md`
- `specs/909_slice_reconcile_landed_milestones_at_invocation/reports/01_reconcile-landed-milestones.md`
