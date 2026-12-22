# Implementation Summary: Task #878

- **Task**: 878 - Extend validate-state.sh's glob-shaped file_scope check so terminal tasks are not structurally invisible to it
- **Status**: [COMPLETED]
- **Started**: 2026-12-17T16:28:00Z
- **Completed**: 2026-12-17T17:30:00Z
- **Effort**: ~1 hour
- **Dependencies**: None
- **Artifacts**: plans/01_glob-scope-check-terminal-tasks.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Check 11 of `validate-state.sh` scanned only non-terminal `active_projects`, so a terminal
task's malformed `file_scope` entries were structurally invisible to it and its PASS line
asserted a universal negative it had never tested. The scan now covers the full
`active_projects` population, terminal entries included; terminal findings carry their own WARN
text whose stated consequence actually applies to a finished task; and the check names the
population it scanned on every verdict it emits, including an explicit statement that the
archive arrays are covered by no check at all. Four new assertions across two gated regression
fixtures pin the behaviour, and the deployed tree was regenerated and confirmed byte-identical.

## Premise Re-Validation

Each trigger line the dispatch extracted, checked against live state rather than carried:

- **Source store is the edit target** (`agent-system/extensions/core/**`): confirmed. Both edited
  files live there; `.claude/**` was changed only by `deploy-headless.sh`, never hand-authored.
- **The 306-entry false PASS in an external repository**: not re-derivable from this repository
  and not re-derived here. It was independently re-derived from git history by the research
  report, which also reproduced the PASS verbatim. Carried on that evidence, labelled as such.
- **"A gate consults a narrower population than the one that can carry the fault"**: confirmed
  against live code before editing. The old jq program bound `$nonterm` and iterated only it.
- **"Presumably a deliberate cost or noise decision"**: contradicted by the live file. The
  narrowing's only stated rationale was population-consistency with Checks 8/9/10, and no cost
  or noise argument appears anywhere in the script. The widening was therefore made on evidence
  rather than deferred to.
- **Line anchors `:173`, `:1101`, `:1155`**: all three re-read live before editing and all three
  resolved exactly as described.
- **Live glob count re-measured at HEAD** rather than carried: 0 glob-shaped entries across 353
  non-terminal and 486 terminal `file_scope` entries in this repository's own store, so the
  widening produces no new finding here. This matches the report's machine-wide measurement
  (5 new findings across 27 stores, none in this one).

## What Changed

- `agent-system/extensions/core/scripts/validate-state.sh` — Check 11's jq program now iterates
  the full `active_projects` array and carries a derived `terminal` boolean into each finding
  beside `project_number` and `entry`, alongside two new denominators (non-terminal and terminal
  `file_scope` entry counts). The existing non-terminal WARN text is unchanged byte-for-byte. A
  second WARN text fires for terminal findings, naming the consequence that still applies to a
  finished task: `milestone_maturity_member_file_scope` reads the entry and
  `_mml_resolve_renames`'s exact-match substitution leaves it unrewritten. The PASS line, a new
  leading summary WARN line, and the truncation line each carry a shared scope statement naming
  both populations scanned and stating that the archive arrays are covered by no check. Three
  comment sites corrected: the header summary bullet, the `--strict` cross-reference
  parenthetical (which had labelled the flag as though it were a check), and the check-site
  rationale.
- `agent-system/extensions/core/scripts/tests/test-validate-state.sh` — a new content-gated
  block with two fixtures and four assertions: a completed task carrying a trailing-asterisk
  entry fires the terminal WARN while a non-terminal control keeps the original message verbatim
  (base exit 0); the same fixture exits 1 under `--strict`; a glob-free mixed-population fixture
  pins both counts and the archive-exclusion clause in the PASS line; and that fixture still
  exits 0 under `--strict`, which is what proves the scope statement rides `log_pass` rather than
  incrementing `WARNINGS`.
- Regenerated deployed `.claude/**` tree via `deploy-headless.sh`.

## Decisions

- **Widened the population rather than only reporting the narrowing.** The two were framed as
  alternatives. Widening alone would have replaced one ambiguity with a subtler one — a PASS
  would then mean "none among `active_projects`", silently excluding an archive a live consumer
  reads — so the scope statement was kept as a property of the widened output, not as a
  substitute for it.
- **The scope statement rides `log_pass`, never a new `log_warn`.** There is no info channel in
  this script and every `log_warn` increments `WARNINGS`, so a scope statement emitted as a WARN
  would make `--strict` exit 1 against every store unconditionally. One of the new assertions
  exists specifically to catch a future regression of this.
- **Two WARN texts, not one.** The existing message's stated consequence — invisibility to
  dispatch-time collision detection — is false for a finished task, so emitting it over a
  terminal entry would have traded a false PASS for a false explanation.
- **A new content gate rather than the existing one.** The `"Check 10"`/`"Check 11"` labels exist
  in every historical copy of the script, so reusing that gate would have let the new fixtures
  resolve against a pre-widening deployed copy and fail spuriously instead of skipping.
- **`.claude-extensions.json` left unstaged** despite appearing in the plan's Phase 3 file list.
  It was already dirty in this shared working tree before the dispatch began and the deploy
  rewrites it wholesale, so staging it would have swept a concurrent process's uncommitted change
  into this task's commit.

## Plan Deviations

- **Phase 1, the `... and N more` task** altered: that line only fires above the 10-item display
  cap, so a findings-present verdict with 10 or fewer findings would have carried no population
  statement at all. A leading summary WARN line, modelled on Check 10's own, was added alongside
  the extended truncation line, so the population travels with every verdict rather than only
  with PASS and truncation. Additive; no existing fixture asserts a warning count or the absence
  of any string it contains.
- **Phase 3's `.claude-extensions.json` entry** skipped: pre-existing dirty path rewritten
  wholesale by the deploy (see Decisions above).

## Verification

- Build: N/A
- Tests: Passed. Phase 1's declared 11-suite selection green against the source store (11 passed,
  0 failed). Phase 2's declared 4-suite selection green. `test-validate-state.sh` reports 130
  passed, 0 failed, including all four new assertions. Re-run against the deployed mirror after
  redeploy: green.
- Gate discrimination proved rather than assumed: a scratch harness carrying the pre-change
  validator at its source-store path, with no deployed candidate, makes both new fixture blocks
  SKIP on the gate instead of failing. The in-repo run resolves to the source-store copy, which
  is the true-read mechanism the plan declared for the pre-redeploy phases.
- Batch gate deferral honoured: Phase 3's `full` tier was discharged against the scoped
  `verify-touched.sh --task-dir ... <PATH...>` form (11 suites selected, 0 project gates, 0 owed,
  0 no-suite-by-class, across 2 touched paths). No independent full gate-set sweep was run; the
  complete set is deferred to the once-per-invocation batch close. The one full `verify-deploy.sh`
  pass that did execute is `deploy-headless.sh`'s own internal verification, intrinsic to the
  redeploy step the plan mandates rather than an independently chosen sweep.
- Byte-identity: `diff` of source-store vs deployed copies produced zero output for both files.
- Live store: `validate-state.sh specs/state.json` exits 0, Check 11 PASS reads "scanned 353
  non-terminal and 486 terminal active_projects file_scope entry(ies)".

## Impacts

- A store carrying glob-shaped `file_scope` entries on terminal tasks now exits 1 under
  `--strict` where it previously exited 0. No enumerated caller is affected: the refreshed caller
  enumeration confirms no caller passes `--strict` against a live store, and the one caller that
  passes it at all does so only against its own synthetic fixtures.
- Base-mode behaviour is unchanged in posture: Check 11 remains WARN-only and its PROMOTION
  CRITERION paragraph stands verbatim. What changed is the advisory's reach.
- The header `--strict` section's caller enumeration was stale at four entries and is now seven,
  split into production and test callers. The newly named production caller is
  `update-task-status.sh`'s `--depends-on-add` write-time cycle check, whose exit status is never
  consulted.

## Follow-ups

- The archive population remains covered by no check: this repository's `specs/archive/state.json`
  carries 7,027 scope entries, 28 of them glob-shaped. A parallel check over
  `archived_projects`/`completed_projects` is a separate change against a different check set
  with its own entry shapes and its own `--archive --fix` refusal posture. The boundary is now
  named in the check's own output rather than left implicit.
- `context/patterns/file-footprint-overlap.md` carries a stale "3 of 249" figure for live
  glob-shaped entries; the live counts are 0 of 839 active and 28 of 7,027 archived. Outside this
  task's edit target.

## References

- specs/878_validate_state_glob_scope_check_terminal_tasks/plans/01_glob-scope-check-terminal-tasks.md
- specs/878_validate_state_glob_scope_check_terminal_tasks/reports/01_glob-scope-check-terminal-tasks.md
- agent-system/extensions/core/scripts/validate-state.sh
- agent-system/extensions/core/scripts/tests/test-validate-state.sh
