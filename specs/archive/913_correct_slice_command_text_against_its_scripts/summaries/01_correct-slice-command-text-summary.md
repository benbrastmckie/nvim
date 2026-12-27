# Implementation Summary: Task #913

- **Task**: 913 - Correct /slice command text against its own scripts and cut per-invocation cost
- **Status**: [COMPLETED]
- **Started**: 2026-12-23T19:40:00Z
- **Completed**: 2026-12-23T20:06:00Z
- **Effort**: 3 hours
- **Dependencies**: None
- **Artifacts**: plans/01_correct-slice-command-text.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Corrected seven measured defects in `agent-system/extensions/git/commands/slice.md` against the
scripts it drives (`slice-series.sh`, `milestone-maturity-lib.sh`), and addressed four
per-invocation cost surfaces, then redeployed so the corrected text reaches the deployed
`.claude/commands/slice.md` an operator's `/slice` actually reads.

## What Changed

- `agent-system/extensions/git/commands/slice.md` — all seven corrections:
  - Fixed two `check <target> ${work_ref} <candidate-path>` examples (STEP 4c/4d) to the real
    one-argument form `check <candidate-path>`; audited every other invocation example in the
    file against `ss_usage` and the real subcommand dispatch (all already correct).
  - Added STEP 5 item 1's missing **continuation branch** between the repair and refusal
    branches, for an all-merged durable document whose draft drops only `merged` ids; narrowed
    the refusal branch's drop condition to `pushed`/`open` ids only.
  - Stated at both `goal_maturity_evaluate`/`milestone_maturity_evaluate` call sites that the
    functions print nothing and set globals, with the milestone loop's verdict lines now
    explicitly keyed off `$MILESTONE_MATURITY_VERDICT`.
  - Gave STEP 2.5 a 50-file/2,000-line degrading threshold, reusing STEP 2's own `--shortstat`
    figures, with a named narrower subject and a distinct zero-findings line when degraded.
  - Added a single-candidate print-and-continue rule to STEP 2, beside the existing free-text
    rule.
  - Added a plan-resume short-circuit in STEP 1 (after the integration-branch check, before the
    maturity loop) that adopts a uniquely-matched plan's target and jumps to STEP 4, skipping
    STEP 2.5's review pass on a `--plan` -> `/slice` round trip.
  - Collapsed STEP 4's four-branch greenness restatement and STEP 5 item 4's two
    greenness-related lines into short back-references to STEP 3's single canonical statement,
    while preserving the literal phrases two existing static tests require (the
    `` `--local-greenness` present/absent`` fork pair at each of STEP 3/4/5/6, and the "claim was
    made" phrasing) and the "this repository's undeclared greenness means..." sentence.
- Deployed `.claude/` tree — regenerated via `deploy-headless.sh`; `.claude/commands/slice.md`
  confirmed byte-identical to the corrected source-store file.
- `.claude-extensions.json` — redeploy digest update, committed as a scoped follow-up after the
  phase-commit wrapper's Containment Self-Check correctly dropped it from the initial phase
  commit (outside the task's originally declared `file_scope`) and proposed the widening.

## Decisions

- Kept STEP 3 as the sole canonical greenness-verifiability statement; STEP 4's and STEP 5's
  restatements became one-line back-references rather than being deleted outright, because two
  existing static tests (`test-slice-greenness.sh`, `test-slice-series.sh`) encode literal-phrase
  and branch-count invariants against this exact text that a full collapse would have broken.
- The plan-resume short-circuit matches on work-ref alone (not target), since no target has been
  resolved yet at that point in STEP 1; a disagreeing or ambiguous match falls through to the
  full path rather than refusing.

## Plan Deviations

- None (implementation followed plan; one approach — collapsing STEP 4's greenness restatement
  to a single unconditional line with no branches — was tried, found to break two static test
  invariants, and corrected within the same objective before committing; recorded in
  `progress/phase-1-progress.json`'s `approaches_tried`).

## Verification

- Build: N/A (markdown command file)
- Tests: Passed — `CORE_TEST_SUBJECT_MODE=source-store run-all.sh --only
  test-batch-admission-lib.sh,test-orchestrate-build-dispatch.sh,test-slice-greenness.sh,test-slice-series.sh`:
  3 of 4 suites fully green (test-orchestrate-build-dispatch.sh, test-slice-greenness.sh 47/47,
  test-slice-series.sh 264/264); test-batch-admission-lib.sh 144/145, with its one failure a
  pre-existing, already-recorded (33 prior occurrences in `central-errors.jsonl`) git-subprocess-
  count flake in core's `batch-admission-lib.sh`, unrelated to this task's sole edit target.
  Re-confirmed against the deployed tree post-redeploy with the same result.
- Files verified: Yes — deployed `.claude/commands/slice.md` byte-identical to source.
- Gate 5 (deployed-vs-source content-hash equality): FAIL (6 findings, 5 pre-existing `core`
  paths + the expected `git: commands/slice.md`) before redeploy, PASS (0 findings) after.

## Impacts

- An operator's next `/slice` invocation reads corrected command text matching the scripts it
  drives, and pays less per-invocation cost on a large-diff branch, a repeated `--plan` round
  trip, and a single-candidate target prompt.
- `ss_usage`'s own omission of the `landing-mode` subcommand was recorded for task 914 (the
  script owner), not fixed here (read-only script).

## Follow-ups

- Task 914 (`slice-series.sh` owner): `ss_usage` omits the `landing-mode` subcommand from its
  printed usage block even though the real dispatch accepts it.
- The pre-existing `test-batch-admission-lib.sh` (21e) git-subprocess-count flake remains open
  (33+ prior occurrences); out of this task's scope (core, not git extension).
- Scope Hypothesis divergence: the plan predicted a net of about -40 lines; the measured result
  is +83 lines (122 insertions, 39 deletions), because three of the four per-invocation-cost
  items added genuinely new control-flow prose rather than removing redundant surface, and the
  fourth's collapse was constrained by two existing static-test invariants.

## References

- `specs/913_correct_slice_command_text_against_its_scripts/plans/01_correct-slice-command-text.md`
- `agent-system/extensions/git/commands/slice.md`
