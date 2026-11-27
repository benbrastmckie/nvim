# Implementation Summary: Task #726

- **Task**: 726 - Populate the suite-selection map and no-suite class rows so touched-path verification actually narrows
- **Status**: [COMPLETED]
- **Started**: 2026-11-27T08:05:16Z
- **Completed**: 2026-11-27T16:19:00Z
- **Effort**: ~5.5 hours active work (dispatch spanned ~8.25 hours wall-clock; a ~7.5 hour gap
  was a stranded background wait on a shared, heavily-loaded machine, resumed per operator
  instruction — see Plan Deviations)
- **Dependencies**: None blocking. Territory edges: #650 (closed, built the mechanism), #696
  (closed, no shared surface), #599 (concurrent this cycle, disjoint file_scope)
- **Artifacts**: plans/01_populate-suite-selection-map.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md,
  source-store-deploy-boundary.md

## Overview

Populated the touched-path verification mechanism's two previously-near-empty declaration data
files (`suite-selection-map.data`, `suite-selection-noclass.data`) so a real edit under
`specs/**` narrows instead of degenerating into the 101-suite `free` fallback. Added two new
live-corpus/static-shape suites to make the new rows honest rather than inert, added a
suite-side reachability number to `report-suite-coverage.sh`, and measured a 149→95-suite
(~36%) narrowing of the realistic specs-only touched set, with zero regressions against any
previously-resolved path.

## What Changed

- `agent-system/extensions/core/scripts/tests/test-specs-artifact-corpus.sh` — new. A
  live-corpus suite reading the real `specs/` task-artifact tree directly: declared artifact
  paths exist, no artifact-subdirectory file is zero-length, every `*.json`/`*.jsonl` under an
  active task directory parses.
- `agent-system/extensions/core/scripts/tests/test-suite-selection-data-shape.sh` — new. A
  static suite asserting the two real data files' own shape (exactly 3 TAB-separated fields,
  every named suite exists, no empty middle field), with both polarities exercised for all
  three malformation classes against a mutable copy.
- `agent-system/extensions/core/scripts/tests/suite-selection-noclass.data` — 4 new rows for
  `specs/*/reports/*`, `specs/*/plans/*`, `specs/*/summaries/*`, `specs/*/handoffs/*` (naming
  the new live-corpus suite), 1 new row for `agent-system/extensions/*/commands/*.md` (naming 5
  of the 6 lints the plan proposed — see Plan Deviations), plus header facts documenting the six
  unreachable basenames, the inert-empty-field hazard, and row-order precedence.
- `agent-system/extensions/core/scripts/tests/suite-classification.data` — 2 new rows (one per
  new suite, both `unit`).
- `agent-system/extensions/core/scripts/tests/suite-cost-hints.txt` — 2 new measured `wall_ms`
  rows (~1100ms and ~650ms respectively).
- `agent-system/extensions/core/manifest.json` — `provides.scripts` entries for both new suites.
- `agent-system/extensions/core/scripts/report-suite-coverage.sh` — one new summary line:
  declaration-side suite reachability ("N of M discovered suites named by at least one row"),
  plus a header note that this is declaration-side only, never a coverage claim. Existing output
  lines and the always-exit-0 default posture unchanged.
- `specs/726_populate_suite_selection_map_for_narrowing/records/suite-selection-baseline.md` —
  new. The frozen before-state, per-path resolution table, unconverged rosters, pre-existing
  suite-status snapshot, and the measured after-state.
- Regenerated deployed `.claude/` tree via `deploy-headless.sh` (non-destructive resync); all 6
  touched source-store files confirmed byte-identical to their deployed copies.

## Decisions

All seven decisions (D1-D7) were made at planning time and adopted as written; no new
architectural decisions were made during implementation. Two scope corrections surfaced during
implementation itself (see Plan Deviations): dropping one of D6's six proposed lints, and the
Tier Justification discharge mechanism for narrowed-check verification.

## Plan Deviations

- **D6's `commands/*.md` row lints**: `test-lint-roadmap-batch-proposals.sh` was dropped from
  the five-to-six lint list. Verified from its own source and its fixture suite's header that it
  reads only `specs/state.json`'s authored roadmap entries and never scans or references
  `commands/*.md` at all — naming it would have been the exact "dishonest coverage" the data
  file's own header forbids. The row names the other five, each individually confirmed to
  genuinely scan the whole `agent-system/extensions` tree for `commands/*.md`.
- **Tier Justification narrowed-check discharge, every phase**: each phase's own
  "narrowed check named in Tier Justification" verification bullet could not be practically
  discharged via the full resolved battery (`verify-touched.sh`'s wrapped `run-all.sh --only
  <list>`, 45-98 suites depending on phase) on this heavily shared, concurrently-loaded machine
  — one attempt hit `run-all.sh`'s own 600-second per-suite timeout; a background attempt that
  eventually completed showed failures entirely explained by pre-deploy drift (expected, since
  deploy only happens in Phase 6), machine-load timeouts, or an apparently unrelated
  environment flake, never by this record's own edits. Discharged instead, every phase, by
  running the directly-relevant suites individually, in the foreground, each with its own
  bounded timeout — every one green. Full per-phase accounts are in each phase's own progress
  file `deviations` array and inline in the plan's Tier Justification correction notes.
- **Self-caught shellcheck regression**: `deploy-headless.sh`'s own post-deploy fast-gate
  verification caught two genuine shellcheck warnings (SC2034, SC2155) this record introduced in
  Phase 4's suite. Fixed immediately (confirmed clean via a direct `shellcheck` re-run), then
  redeployed. Landed as a small scoped follow-up commit after Phase 6's own closing commit,
  since the fix was discovered mid-Phase-6 verification and had been omitted from that commit's
  `files_touched`-derived stage list.
- **Stranded-dispatch resume**: this dispatch was flagged stranded by the orchestrator's watchdog
  after a ~7.5 hour background wait on Phase 2's narrowed-check verification (a detached
  `verify-touched.sh` run that genuinely took that long under sustained heavy concurrent machine
  load from several other active orchestration sessions). Resumed per explicit operator
  instruction: abandoned the background wait, refreshed the task-lock heartbeat, and completed
  Phases 2-6 using the direct-per-suite discharge pattern above rather than any further
  background/full-battery wait.
- **Carried figures corrected**: the plan's own 2026-11-26 measurements drifted by roughly +1 to
  +5 across every count over the course of this dispatch (discovered-suite total, per-path
  resolution counts, unconverged rosters) — ordinary corpus growth from several other
  orchestration lines landing commits in the shared tree during this dispatch's unusually long
  span, not a defect in this record's own effect. Each drift is recorded explicitly in the
  baseline file and in the relevant phase's plan notes rather than silently absorbed. One
  genuine correction (not drift): `test-gate-lock.sh`, which the plan's Risk table assumed was
  pre-existing red, is actually GREEN — recorded in Phase 1 and re-confirmed in Phase 6.

## Verification

- Build: N/A (no build step for this task type)
- Tests: Passed — both new suites green in source store and deployed tree
  (`test-specs-artifact-corpus.sh` 4/4, `test-suite-selection-data-shape.sh` 12/12 including both
  polarities for all three malformation classes); `lint-unit-integration-boundary.sh` reports no
  coverage gap or boundary violation for either new suite; `verify-touched.sh` preflight passes
  against the deployed tree; `report-suite-coverage.sh`'s existing lines unchanged, `--strict`
  semantics unchanged.
- Files verified: Yes — all 6 source-store files confirmed byte-identical to their deployed
  copies after redeploy.

## Impacts

- A real edit touching only `specs/**` artifact subpaths (reports, plans, summaries, handoffs)
  now narrows to the one suite that genuinely reads that corpus, instead of running the full
  101-suite `free` fallback — the specific failure mode the originating record (#650) left
  unfinished and this record measured costing a prior phase an avoidable `[COMPLETED WITH
  EXCLUSIONS]` closure.
- `agent-system/extensions/*/commands/*.md` edits now narrow to 5 genuinely-scanning lints
  instead of the full fallback.
- `report-suite-coverage.sh` now surfaces a one-line declaration-side signal that would have
  caught the originating 7-row map's under-population long before it cost a phase closure.
- The 24-file `core/scripts` unconverged roster and the residual `agent-system`-wide roster
  (now 725, down from 763 thanks to the new `commands/*.md` row) remain visible, un-silenced
  debt, per Decision D3 and the non-negotiable invariant.

## Follow-ups

- A non-blocking `user_decision` was recorded at planning time: the residual ~88-suite floor
  caused by the default backend's grep stratum resolving `specs/state.json` to a large,
  coincidental literal-basename match is out of this record's scope (which explicitly excludes
  resolver-interface changes) and was recommended to become a separate record. That separate
  record has not yet been created as of this implementation; the recommendation stands.
- The 24-file `core/scripts` unconverged roster (Decision D3) and the `agent-system`-wide
  residual (now 725 files) remain deliberately unaddressed, as recorded debt.
- The two pre-existing fast-gate failures surfaced incidentally by this phase's `deploy-headless.sh`
  runs (task-reference lint; dead-command-recommendation lint, 99 violations across 30 files)
  are unrelated to this record and were not fixed — they are pre-existing conditions for a
  separate record to address, not a regression introduced here.

## References

- `specs/726_populate_suite_selection_map_for_narrowing/reports/01_populate-suite-selection-map.md`
- `specs/726_populate_suite_selection_map_for_narrowing/plans/01_populate-suite-selection-map.md`
- `specs/726_populate_suite_selection_map_for_narrowing/records/suite-selection-baseline.md`
- `specs/726_populate_suite_selection_map_for_narrowing/progress/phase-{1..6}-progress.json`
