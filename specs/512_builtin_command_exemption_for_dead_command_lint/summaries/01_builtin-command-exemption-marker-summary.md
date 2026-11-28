# Implementation Summary: Task #512

- **Task**: 512 - Built-in command exemption for dead-command lint
- **Status**: [COMPLETED]
- **Started**: 2026-11-28T00:00:00Z
- **Completed**: 2026-11-28T00:50:00Z
- **Effort**: ~1.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_builtin-command-exemption-marker.md, summaries/01_builtin-command-exemption-marker-summary.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Added a generic, per-line `builtin-cmd-ok` inline exemption marker to
`lint-dead-command-recommendations.sh`, following the `task-ref-ok`/`version-ok` plain-substring
idiom, amended the lint's own header to record the amended decision, and added a new test case
(positive, negative control, and ordering assertion) to the lint's suite. Redeployed and verified.
A significant finding emerged during implementation: the task's originating motivation (two live
gate-24 `/ide` findings) is no longer accurate -- see Decisions below.

## What Changed

- `agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh` -- added a
  `BUILT-IN COMMAND EXEMPTION` header section amending the no-hardcoded-allowlist decision;
  inserted the marker check (`[[ "$text" == *builtin-cmd-ok* ]]`) as the first statement of the
  shared `classify_cmd_flag()` function (used by both Layer 2a and Layer 2b), tested against raw
  text threaded in as a new third parameter from both call sites.
- `agent-system/extensions/core/scripts/tests/test-lint-dead-command-recommendations.sh` -- added
  Case 11 (built-in exemption marker): positive case, negative control, and an ordering-assertion
  sub-case.
- Both files' deployed `.claude/` copies, regenerated via `deploy-headless.sh` (mechanical,
  traceability only).

## Decisions

- **Insertion point moved** from inside `classify_line()` (as the plan's text, authored before an
  intervening refactor, describes) to the shared `classify_cmd_flag()` function, since the
  VALID_SET lookup had since moved there, now shared by Layer 2a (Next:-or-Run shape) and Layer 2b
  (widened backtick/quoted-reference shape). The marker now covers both shapes, strictly after a
  candidate command is extracted and strictly before the VALID_SET lookup, matching the plan's
  required ordering guarantee exactly.
- **Major premise correction** (Carried-Figure Discipline): the task's originating claim --
  `verify-deploy` gate 24 reporting two live findings at `memory-setup.md:93` and
  `memory-troubleshooting.md:34` for a Claude Code native `/ide` recommendation -- is no longer
  accurate. Both lines use a backtick-quoted `/ide` reference (Layer 2b's widened shape, not
  Layer 2a's Next:/Run shape as assumed). An unrelated prior task already added a
  `CLAUDE_CODE_BUILTINS` exact-name exclusion set (consulted only by Layer 2b) that already names
  `ide`; that commit landed 2026-11-26, after this task's plan was recorded (2026-11-06) but
  before this dispatch. A fresh `--only-gate 24` run and a direct full-corpus
  `lint-dead-command-recommendations.sh --verbose` run both confirm **zero** `/ide` findings
  anywhere in the corpus today. Gate 24 is red only for its pre-existing, already-documented
  ~99-line residual baseline (the widened-shape false-positive taxonomy's known class),
  unaffected by this task.
- **Cross-Record Handoff correction**: the plan's Cross-Record Handoff section expected a sibling
  record (`reword_dead_lifecycle_command_prose_per_class`) to apply the new marker to the two
  `/ide` lines to clear gate 24. That follow-up is **not needed** -- those lines are already
  clean. The sibling record's own separate, unrelated defect at `memory-setup.md` (an unrunnable
  `/research --remember` invocation) is untouched by this correction and still needs that
  record's own attention.
- The generic `builtin-cmd-ok` marker mechanism itself remains valuable and was implemented as
  planned: it closes a real structural gap (a future Next:/Run-shaped recommendation of a
  built-in, which `CLAUDE_CODE_BUILTINS` -- Layer-2b-only -- does not reach), proven by the new
  test case. Widening `CLAUDE_CODE_BUILTINS`'s own reach into Layer 2a, instead of adding the
  marker, was weighed live once the set's existence was discovered, and set aside in the header's
  own amendment text, in favor of staying faithful to the plan's authored decision.
- A self-inflicted near-miss was caught and fixed during Phase 1: an early header-prose draft
  wrote the literal substring `Next:/Run` (slash), which itself matches Layer 2a's own regex
  (cmd="Run") -- exactly the self-referential trap this file's own top-of-file note warns about.
  Fixed by using the file's established hyphenated idiom (`Next:-or-Run`) instead.
- Per this dispatch's Batch Gate Deferral directive (multi-task `/orchestrate` batch), Phase 3's
  verification was discharged via the scoped `verify-touched.sh --task-dir ... <touched paths>`
  invocation (2 suites selected, both PASS, 0 owed) rather than an independently-run complete
  `verify-deploy.sh`/`run-all.sh` sweep. The complete gate set is deferred to the once-per-batch
  close, never forgiven.

## Plan Deviations

- **Phase 1**: marker check placed in the shared `classify_cmd_flag()` function rather than
  inside `classify_line()` at the plan's cited line numbers, due to an intervening upstream
  refactor. Same ordering guarantee preserved.
- **Phase 2**: new case appended as Case 11 (after the suite's existing Case 10) rather than Case
  6 (after Case 5), since the suite had already grown to 10 cases by the time of this dispatch.
  Content and assertions match the plan's description exactly.
- **Phase 3**: the "surviving findings are exactly the two `/ide` lines" expectation does not
  hold (see Decisions); the actual surviving findings are the pre-existing, unrelated ~99-line
  residual baseline. Verification was discharged via the scoped `verify-touched.sh` form per the
  dispatch's Batch Gate Deferral directive rather than an independent full gate-set run.

## Verification

- Build: N/A (shell script change)
- Tests: `test-lint-dead-command-recommendations.sh` PASS (via `verify-touched.sh` scoped
  discharge; 2 suites selected, both PASS, 0 owed). Also independently confirmed green via a
  development-only `run-all.sh --only` check and via direct fixture runs against the source-store
  lint.
- `lint-shellcheck.sh` clean on both touched files.
- `deploy-headless.sh`: `RESULT=landed_verify_red` (exit 3), 1 of 41 checks failed (gate 24,
  pre-existing baseline, unaffected by this task). Deployed copies diff-confirmed identical to
  the source store.
- `grep -rn builtin-cmd-ok agent-system/ .claude/` confirms the token appears only in the lint,
  its test suite, and their deployed copies.
- Files verified: Yes.

## Impacts

- Future authors of a `Next:`/`Run`-prefixed recommendation of a genuine Claude Code built-in
  command now have a sanctioned, generic, auditable exemption marker, with no new maintained
  name list.
- The two `/ide` lines originally motivating this task require no further action from any
  sibling record.

## Follow-ups

- None for this record's own scope. (The sibling record `reword_dead_lifecycle_command_prose_per_class`
  retains its own, separate, unrelated `/research --remember` defect, outside this record's
  file_scope.)

## References

- `specs/512_builtin_command_exemption_for_dead_command_lint/plans/01_builtin-command-exemption-marker.md`
- `specs/512_builtin_command_exemption_for_dead_command_lint/reports/01_builtin-command-exemption-mechanism.md`
- `specs/512_builtin_command_exemption_for_dead_command_lint/progress/phase-1-progress.json`,
  `phase-2-progress.json`, `phase-3-progress.json`
- `agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh`
- `agent-system/extensions/core/scripts/tests/test-lint-dead-command-recommendations.sh`
