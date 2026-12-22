# Implementation Summary: Task #835

- **Task**: 835 - Fix orchestrate and task-creation surface defects
- **Status**: [COMPLETED]
- **Started**: 2026-12-13T23:47:00Z
- **Completed**: 2026-12-14T02:25:00Z
- **Effort**: ~3 hours
- **Dependencies**: None
- **Artifacts**: plans/01_fix-orchestrate-task-surface-defects.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Fixed five independently measured defects in the core extension's orchestrate and
task-creation surfaces, plus the defect-1 class sweep the task required. All six plan phases
completed and committed; the deployed tree was regenerated from the edited source store three
times as follow-on fixes surfaced.

## What Changed

- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` — removed the rendered `$1`
  and `$2+` positional tokens (Move 1's waiter loop now uses a `SECONDS`-based deadline with no
  positional parameter; the Setup paragraph's prose no longer names `$2+`), and guarded
  `cycle_log` with `: "${cycle_log:?}"` before the first redirect that uses it.
- `agent-system/extensions/core/skills/skill-spawn/SKILL.md`,
  `skill-roadmap/SKILL.md`, `skill-zulip/SKILL.md`, `skill-refresh/SKILL.md` — remedied the same
  bare-positional-token class (`$1`/`$2`/`$3`/`$*`) across all four remaining skill bodies the
  sweep surfaced, each replaced with named extraction from `$ARGUMENTS`.
- `agent-system/extensions/core/commands/task.md` — Step 5.5's candidate-extraction regex's
  second alternative now admits an optional leading `/`, so an absolute path named in a
  description survives extraction with its leading slash intact.
- `agent-system/extensions/core/scripts/tests/test-audit-task-proposals.sh` — added Fixture H
  (6 cases, including a binding proof against a frozen pre-fix pattern) covering the absolute-path
  extraction fix, resolving `commands/task.md` source-store-first; later paired with the required
  `common_test_declare_subject` call and a `run-all.sh` roster entry.
- `agent-system/extensions/core/scripts/git-commit-scoped.sh` — `commit_benign_noop=true` keeps
  exit 1 exclusively; every other nonzero commit attempt now exits the new dedicated code 10.
  Header exit-code table updated accordingly.
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` — the first
  `case "$commit_rc"` silences exit 1 and adds a `10)` arm carrying the non-blocking WARNING that
  previously (incorrectly) fired on exit 1.
- `agent-system/extensions/core/scripts/lib/redeploy-checkpoint-lib.sh` — added a silent `1)` arm
  to its own `case "$_pdr_commit_rc"`, closing the same defect-4 symptom at a second call site
  found at plan time.
- `agent-system/extensions/core/scripts/git-commit-phase.sh` — header note recording that inner
  exit code 10 also passes through, alongside the existing 8/9 passthrough note.
- `agent-system/extensions/core/scripts/tests/test-git-commit-scoped.sh`,
  `test-orchestrate-cycle-postflight.sh` — updated two existing fixtures (EE1, Case 981) that
  encoded the pre-fix conflated exit-code contract, and added Case 982 covering exit 10.
- `agent-system/extensions/core/scripts/tests/test-lint-state-writer-boundary.sh` — converted the
  three `pipefail`-plus-`| grep -q` SIGPIPE-race sites to capture-then-match.

## Decisions

- The three additional defect-1 sweep hits (`skill-spawn`, `skill-roadmap`, `skill-zulip`) plus
  `skill-refresh` (against the research report's deprioritization) were folded into this task
  rather than deferred, per the plan's own `## Decisions`.
- Exit code 10 is the new "genuine commit failure" code for `git-commit-scoped.sh`, per its own
  header's prior note that 10 was unconsumed.

## Plan Deviations

- **Phase 1**: self-caused `gate20` per-file-ceiling regression (the initial edit pushed
  `skill-orchestrate/SKILL.md` 101 B over its 25,500 B ceiling) found and fixed inline by
  tightening the three edits.
- **Phase 4**: added two existing test fixtures (`test-git-commit-scoped.sh`'s EE1,
  `test-orchestrate-cycle-postflight.sh`'s Case 981 + new Case 982) not in the plan's declared
  file list, required to keep the regression suite from enforcing the pre-fix (buggy) contract.
- **Phase 6**: fixed two further source-store issues mid-phase, each requiring its own redeploy —
  a `gate20` ceiling regression from a concurrent sibling's own edit landing on the same shared
  file, and two lint findings (`lint-subject-resolution-declaration.sh`,
  `lint-source-store-suite-roster.sh`) surfaced by Phase 3's own Fixture H addition.

## Verification

- Build: N/A (no build step for this task type)
- Tests: `test-audit-task-proposals.sh` 30/30, `test-lint-state-writer-boundary.sh` 10/10
  consecutive clean runs (28/28 each), `test-git-commit-scoped.sh` 104/104,
  `test-orchestrate-cycle-postflight.sh` 473/473, repo-wide fenced-bash-block sweep for bare
  positional tokens: 0 hits. `verify-touched.sh`'s scoped 92-suite check over all 15 touched
  paths: 85/92 passed, with every one of the 7 non-passing suites individually investigated and
  attributed away from this task (load-driven timeouts, a pre-existing unrelated
  deploy-propagation gap, a transient discovery race, and files belonging to other concurrently
  dispatched tasks).
- Files verified: Yes — all edits re-read and confirmed present both in the source store and (post
  three redeploys) in the deployed `.claude/**` mirror.
- Gate 4 (task-reference lint): PASS, 0 findings. Gate 13 (whole-tree orphan detection): PASS,
  0 findings. Gate 3 and gate 5 (deployed-vs-source drift) rose above their recorded 2-finding
  baseline, but every byte of this task's own touched-file content was confirmed present and
  correctly deployed by direct diff — the additional drift is entirely concurrent-sibling-authored
  content landing in the shared source store between this phase's redeploys (not tractable to
  chase to zero in a live multi-task batch; see `issues.jsonl` for full per-finding attribution).

## Impacts

- `/orchestrate`'s Move 1 waiter and `cycle_log` handling are now immune to the harness's literal
  `$1`/`$2+` substitution and to a split-execution unset-variable hazard.
- `skill-spawn`, `skill-roadmap`, `skill-zulip`, and `skill-refresh` are likewise immune to the
  same substitution-rendering class.
- `/task`'s mechanical audit pass now reaches an absolute path named in a task description.
- A caller of `git-commit-scoped.sh` (directly or via `git-commit-phase.sh`) can now distinguish
  a benign no-op (exit 1) from a genuine commit failure (exit 10) — `orchestrate-cycle-postflight.sh`
  and `redeploy-checkpoint-lib.sh` no longer print a misleading WARNING for the former.
- `test-lint-state-writer-boundary.sh` no longer has a SIGPIPE-attributable intermittent failure
  under load.

## Follow-ups

- Exit code 10 is deliberately NOT added to `orchestrate-cycle-postflight.sh`'s second
  `case "$commit_rc"` demotion arm (`2|3|4|5`) — recorded in the plan's own `## Reasoned
  Exclusions` as a separable follow-up requiring its own measurement.
- `test-resume-scan-nonconformance.sh`'s narrow guard regex remains unrepaired (pre-existing,
  out of scope, carried forward from the research report).
- The two pre-existing gate 3/5 baseline findings (`orchestrate-triage-classify.sh` and its test)
  were not cleared — they belong to another change's uncommitted source-store edit, not to this
  task.
- Gate 3/5's drift count rose further during Phase 6 due to ongoing concurrent sibling commits
  (task 836 and others); not a regression this task introduced, but worth a fresh baseline
  measurement by whichever task runs the next full gate sweep.

## References

- `specs/835_fix_orchestrate_and_task_creation_surface_defects/plans/01_fix-orchestrate-task-surface-defects.md`
- `specs/835_fix_orchestrate_and_task_creation_surface_defects/reports/01_orchestrate-task-surface-defects.md`
- `specs/835_fix_orchestrate_and_task_creation_surface_defects/issues.jsonl`
