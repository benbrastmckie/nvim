# Implementation Summary: Task #932

- **Task**: 932 - Rewrite /slice around the two landing workflows, cut by commit range
- **Status**: [COMPLETED]
- **Started**: 2026-12-26T22:30:00Z
- **Completed**: 2026-12-27T02:30:00Z
- **Effort**: ~4 hours
- **Dependencies**: 931 (complete)
- **Artifacts**: plans/01_rewrite-slice-two-workflows.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md

## Overview

Re-authored `agent-system/extensions/git/commands/slice.md` from 2,356 lines around the two
workflows the operator actually drives — `--pr` and `--stack` — with commit-range division as
the default drafting grain (Decision D4), one approval on the division, the per-landing-line
`series-find`/keyed `landing-mode` wiring moved into STEP 2 (Decision D5), and every arm neither
workflow reaches removed (`--plan` and its whole terminal step, the prep-task arm, the
goal-grain branch, the append/repair arms, the reviewer pool, and `slice-series.sh`'s orphaned
`next` subcommand). Re-synchronized `test-slice-series.sh`'s and `test-slice-greenness.sh`'s
static `$CMD`-text assertions against the new prose, redeployed, and confirmed the suite GREEN
and the deployed-vs-source drift gate clean.

## What Changed

- `agent-system/extensions/git/commands/slice.md` — re-authored end to end, 2,356 -> 831 lines
  (above the 600-line target and this plan's own ~705-line D6 budget; recorded honestly, not
  asserted as conformant).
- `agent-system/extensions/git/scripts/slice-series.sh` — removed `ss_cmd_next`, its dispatch
  arm, its usage line, and every stale cross-reference comment; 4,067 -> 3,968 lines.
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` — removed every assertion
  keyed to a removed surface (STEP 4a/4b/4c/4d, the prep-task arm, `over_bar`/`slice_grain`
  UX, `--skip-review`, `--plan`, the orphaned `next` behavioral test block); rewrote every
  surviving static assertion against the new STEP structure; added coverage for `series-find
  --work-ref`, the keyed `landing-mode` forms, the series-lock refusal's target-naming, and the
  one-multiSelect/no-reviewer-pool shape; 5,676 -> 4,762 lines.
- `agent-system/extensions/git/scripts/tests/test-slice-greenness.sh` — re-synchronized its own
  6 static `$CMD`-text assertions over `--local-greenness` wiring (discovered mid-Phase-5; this
  suite was outside the plan's declared Phase 3 scope).
- `agent-system/extensions/git/context/contracts/slice-landing-modes.md` — added "Finding 'The'
  In-Flight Series Before a Target Is Chosen" section stating D5's resolution order verbatim;
  186 -> 216 lines.
- `agent-system/extensions/git/README.md` — `## Landing Modes` section now names the
  `series-find` probe and the keyed `landing-mode` accessors instead of leaving the mechanism
  implicit.
- `agent-system/extensions/git/index-entries.json` — `summary` for `contracts/slice-landing-modes.md`
  extended; `line_count` regenerated to 216.
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` — fixed two stale
  `/slice --plan` references (a direct, deploy-gate-blocking consequence of removing `--plan`);
  file_scope widened to admit this out-of-extension path.
- `agent-system/extensions/core/index-entries.json` — `line_count` for the above file
  reconciled to 1,207.
- `.claude-extensions.json` and the regenerated `.claude/` deployed tree.

## Decisions

- D4 (commit-range default): the unit-set walk (milestone units + lone-task units) resolves
  every non-closed/non-covered unit's last-touching commit and cuts one `cut_commit` slice per
  unit by default; path-grain `narrow` is available only on request at "revise", and a narrow
  request converts the WHOLE draft to path-grain (never a mix — `check` refuses `39
  mixed_series_cut_commit` otherwise). This last clause was a gap in the first draft of STEP 4,
  found and closed during Phase 3.
- D5 (landing-mode resolution moved to STEP 2): STEP 1 only notes a named flag; STEP 2, once the
  landing line is known, probes `series-find` per declared `landing_lines` entry and resolves
  the mode (flag -> in-flight series' own mode -> `landing-mode get --work-ref --target`'s
  four-step order). The series-lock refusal keys on the `(work ref, target)` survivor.
- STEP 5's append/repair/continuation/refusal four-way classification collapsed to "`check`
  passes -> write and build; `check` refuses -> print it and point at `abandon`" — the
  superset-by-deletion-only repair and the merged-id-drop case are both admitted automatically
  by `check` itself, so no dedicated arm is needed for either.
- STEP 6 collapsed to one `multiSelect: true` AskUserQuestion ("which slices should open now");
  the per-slice body gate becomes a print (the body is shown in full immediately before STEP 7's
  open call, with no second question); the reviewer candidate pool and per-slice reviewer
  question are removed — the command prints one line stating a reviewer is attached on the
  forge, by hand.

## Plan Deviations

- Phase 1's STEP 4 narrow-on-request paragraph never stated the mixed-draft conversion rule
  above; corrected in Phase 3 rather than reopening Phase 1 (recorded via `issue-record.sh`).
- Phase 5 surfaced and fixed forward three further gaps discovered only once the deploy and
  full test run were live: (1) Phase 2's `ss_cmd_next` removal left an orphaned ~280-line
  behavioral test block in `test-slice-series.sh`, invisible while `$SS` resolved
  deploy-tree-first to the stale pre-Phase-2 script; (2) several Phase 3 static assertions
  matched a literal phrase that the command's own markdown line-wrapping split across two
  lines, so the content was present but the single-line `grep` never matched; (3)
  `test-slice-greenness.sh`'s own 6 static `$CMD` assertions, outside this plan's declared
  Phase 3 scope, needed the same re-synchronization. See `progress/phase-5-progress.json`'s
  `deviations` array for the full account of each.
- Fixed two stale `/slice --plan` references in core's `repo-level-declarations.md` (outside
  this task's declared EDIT TARGETS) because they blocked `deploy-headless.sh`'s own
  dead-command-recommendation lint; file_scope was widened via the sanctioned
  `update-task-status.sh preflight ... --file-scope-add` call before landing each such path.

## Verification

- Build: N/A (markdown + shell)
- Tests: `test-slice-series.sh` GREEN (245 passed, 0 failed); `test-slice-greenness.sh` GREEN
  (47 passed, 0 failed); `verify-deploy.sh --only-gate 3,4` PASS (3 checks, 0 failures);
  `deploy-headless.sh` RESULT=landed_verify_clean; this phase's own `verify-touched.sh`
  discharge: 56 suites selected, 0 owed, across the final 9 touched paths.
- Files verified: Yes

## Impacts

- `/slice` is now a ~831-line command (down from 2,356) documenting exactly the two workflows
  the operator uses, with commit-range division as the default — directly addressing the
  motivating case (three tasks in no milestone, 41+7+9 commits ahead of `dev`, which the old
  milestone-only derivation could not divide at all).
- Core's `repo-level-declarations.md` and its `index-entries.json` entry were touched as a
  necessary side effect; no other core surface was altered.

## Follow-ups

- A lower-priority stale `/slice --plan (STEP 4a)` attribution-label string survives in core's
  `scripts/lib/batch-admission-lib.sh` and its own test fixtures (`test-orchestrate-build-dispatch.sh`,
  `test-batch-admission-lib.sh`) — historical labels for an already-written plan file, not live
  recommendations the dead-command lint flags. Left untouched as out of this task's scope;
  recorded via `issue-record.sh`.
- The DONE WHEN scenario's live, two-`landing_lines` cross-target coexistence run is an
  operator acceptance step this plan never claimed as discharged (this repository declares no
  `landing_lines`, and `/slice` is user-only). The script-layer proof
  (`test-slice-series.sh`'s `series-find` coverage, building a `pr` series against target A and
  a `squash` series against target B from one work ref) is confirmed GREEN and unchanged.

## References

- `specs/932_rewrite_slice_command_around_two_workflows/plans/01_rewrite-slice-two-workflows.md`
- `specs/932_rewrite_slice_command_around_two_workflows/reports/01_rewrite-slice-two-workflows.md`
- `specs/932_rewrite_slice_command_around_two_workflows/progress/phase-{1..5}-progress.json`
