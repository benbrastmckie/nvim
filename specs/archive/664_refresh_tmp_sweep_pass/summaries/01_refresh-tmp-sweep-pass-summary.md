# Implementation Summary: Task #664

- **Task**: 664 - Add a /tmp sweep pass to /refresh for dead scratchpad sessions and agent-test litter
- **Status**: [COMPLETED]
- **Started**: 2026-12-01T00:00:00Z
- **Completed**: 2026-12-01T03:45:00Z
- **Effort**: ~4 hours
- **Dependencies**: None declared. Live shared `file_scope` overlap with open task 586 (`__WHOLE_TREE__` claim only) -- no dependency edge, by the user's explicit choice; mitigated by this task's placement decision (skill Steps, not `claude-refresh.sh` edits), which removes the real-path overlap entirely.
- **Artifacts**: plans/01_refresh-tmp-sweep-pass.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`/refresh` now reaches `/tmp`. Two new age-threshold-gated sweeps -- dead Claude Code scratchpad
session directories under `/tmp/claude-$UID`, and four enumerated agent-test litter families
directly under `/tmp` -- are implemented as one new standalone script
(`reap-tmp-sweep.sh`, two subcommands) wired in as two new `skill-refresh/SKILL.md` Steps
(4.7/4.8), never as new internal passes inside `claude-refresh.sh`. Both Pass Inventory tables
(`SKILL.md` and `commands/refresh.md`) now carry 14 rows, agreeing row-for-row on gate and
destructiveness, with the previously-undocumented `run_tmp_fixture_pass` backfilled as row 6.
All five plan phases completed, the source-store edits were redeployed, and the deployed tree's
end-to-end behavior was verified directly.

## What Changed

- `agent-system/extensions/core/scripts/reap-tmp-sweep.sh` -- Created. Two subcommands,
  `scratchpad-reap` and `litter-reap`, sharing root-resolver/ownership/age-cut/batched-sizer
  helpers. `scratchpad-reap` keys staleness on the recursive newest content mtime (never the
  session directory's own mtime, which can read staler than fresh descendant content),
  excludes the invoking session by its own `$CLAUDE_CODE_SESSION_ID`, and requires both the
  `^-`-prefixed depth-1 name and a `scratchpad/` subdirectory before a depth-2 directory is a
  candidate. `litter-reap` matches four literal, enumerated patterns
  (`skill-task-data.*.json`, `sf1-*-test-*`, `verify-touched-timings.*`, `lb-*`), never a
  wildcard, deliberately excluding `tmp.*` (already covered by `run_tmp_fixture_pass`'s
  `/proc` live-reference check) and the bare `sf1-*` namespace. Both are sized via
  `find -print0 | du --files0-from=-`, never a bare `du -s` glob, and every age comparison is
  epoch-second arithmetic, never a day-granularity `-mtime`/`-mmin` form.
- `agent-system/extensions/core/scripts/tests/test-reap-tmp-sweep.sh` -- Created. 21 fixture-driven
  assertions against synthetic roots (never the real `/tmp`): every candidacy gate in both
  directions, the dangerous-direction dir-mtime-vs-content-mtime divergence, session exclusion
  with both set and unset `$CLAUDE_CODE_SESSION_ID`, `--dry-run` no-op (byte-identical
  before/after manifest) for both subcommands, and the two negative cases
  (`tmp.NNNN`, bare `sf1-plugin-xyz`) proving the litter allow-list is an allow-list.
- `agent-system/extensions/core/scripts/tests/suite-classification.data` -- One new row
  (`test-reap-tmp-sweep.sh unit -`).
- `agent-system/extensions/core/manifest.json` -- Two new `provides.scripts` entries
  (`reap-tmp-sweep.sh`, `tests/test-reap-tmp-sweep.sh`), alphabetically positioned.
- `agent-system/extensions/core/skills/skill-refresh/SKILL.md` -- Steps 4.7 and 4.8 (scratchpad
  and litter sweeps, each with `--dry-run` passthrough and verbatim-echo of the script's own
  output); Pass Inventory table expanded to 14 rows with `run_tmp_fixture_pass` backfilled as
  row 6 and existing rows 6-11 renumbered to 7-12; intro/preamble counts corrected (fourteen
  total, six internal, eight `/refresh`-only).
- `agent-system/extensions/core/commands/refresh.md` -- Identical 14-row table renumbering;
  three new owning subsections ("Leaked Test Fixtures Under /tmp", "Dead Scratchpad Session
  Directories", "Agent-Test Litter Under /tmp"); Options table cells updated to name the new
  sweeps.
- `agent-system/extensions/core/systemd/claude-refresh.service` -- "New-passes ruling" comment
  corrected: `main()` calls six pass functions (not five), naming `run_tmp_fixture_pass`
  explicitly and stating that the two new `/tmp` sweeps are skill Steps never folded into
  `main()`, so this unit's hourly reach is unchanged.

## Decisions

- **Placement (D1)**: skill Steps backed by one standalone script, not new `claude-refresh.sh`
  internal passes. The decisive argument: `claude-refresh.timer`'s shipped `ExecStart` always
  passes `--dry-run`, so an internal pass would be report-only on the hourly cadence and never
  reclaim a byte; the skill-Step age-threshold-only gate deletes past threshold on a plain
  `/refresh` with no flag, which is worth strictly more for daily-regenerating litter. This also
  eliminates the real-path territory conflict with open task 586 outright.
- **One script, two subcommands (D2)**: `reap-tmp-sweep.sh scratchpad-reap` /
  `reap-tmp-sweep.sh litter-reap`, mirroring `task-lock.sh`'s `reap`/`session-reap` shape.
- **Thresholds (D3)**: `SCRATCHPAD_SESSION_REAP_MIN` default 2880 min (48h, from the motivating
  incident's own staleness cut, deliberately longer than `TMP_FIXTURE_REAP_MIN` since a
  scratchpad may hold resumable work); `TMP_LITTER_REAP_MIN` default 360 min (6h, well beyond
  the slowest observed suite-battery runtime, deliberately shorter than both other thresholds
  since this litter regenerates and is worthless within hours).
- **Litter allow-list (D4)**: four families only. `tmp.*` and bare `sf1-*` deliberately excluded
  (see script header and doc subsections for the full rationale).
- **Backfill `run_tmp_fixture_pass` (D5)**: inserted as row 6 in both tables, since both tables'
  own prose claims to be the complete canonical list -- a claim that was false before this task.
- **No `/proc` live-reference check on the scratchpad sweep (D6)**: the 48h threshold already
  covers the case by a wide margin; every other age-threshold-only sweep in this codebase makes
  the same trade.

## Plan Deviations

- None (implementation followed plan). Two non-blocking observations were recorded in the issue
  log rather than acted on as deviations: (1) a pre-existing row-order mismatch between
  `SKILL.md`/`refresh.md`'s table rows 3-5 and `claude-refresh.sh`'s actual `main()` call order,
  which pre-dates this task and is outside this task's declared edit scope to reorder; (2) a
  self-caused `lint-subject-resolution-declaration.sh` false positive from
  `test-reap-tmp-sweep.sh`'s own header-comment prose, fixed in-dispatch before the final
  redeploy (see Verification below).

## Verification

- Build: N/A (shell scripts + markdown).
- Tests: `test-reap-tmp-sweep.sh` -- 21/21 PASS (run from both source store and deployed tree).
  `lint-shellcheck.sh` -- 0 findings on both new files. `sync-manifest-scripts.sh --check` --
  core 477/477, 0 missing/absent. `test-manifest-scripts-sync.sh` -- 21/21 PASS.
  `test-skill-base-lifecycle.sh` -- 72/72 PASS. `check-task-references.sh --quiet agent-system/`
  -- 0 occurrences. `check-extension-docs.sh` -- all extensions PASS.
  `deploy-headless.sh` -- RESULT=landed_verify_clean (42 checks, 0 failures) on the second run,
  after fixing a self-caused gate-27 false positive from a header-comment literal-substring
  match (see Plan Deviations above).
- Files verified: Yes -- all 7 source-store files confirmed byte-identical to their deployed
  copies via `cmp`; `index-entries.json` produced no reconciliation diff (expected no-op); both
  `--dry-run` subcommands ran from the deployed tree with correct per-item output and zero net
  `/tmp` entry-count change; `skill-refresh/SKILL.md` Steps 4.7/4.8 resolve to the deployed
  `.claude/scripts/reap-tmp-sweep.sh`, confirmed present, executable, and runnable.
- Full gate set: deferred to the once-per-invocation batch close per this dispatch's Batch Gate
  Deferral directive -- owed, not forgiven. The in-dispatch scoped obligations
  (`verify-touched.sh` over each phase's own touched paths, gate 4, `check-extension-docs.sh`,
  and `deploy-headless.sh`'s own internal fast-gate battery) were all run directly, as recorded
  per-phase above.

## Impacts

- An operator running `/refresh` now reclaims dead scratchpad session directories and four
  families of agent-test litter directly under `/tmp`, closing the gap the motivating incident
  (32G / 68,871 `/tmp` entries at research time) identified. The hourly `claude-refresh.timer`
  cadence is unaffected -- both new sweeps remain `/refresh`-only by design (D1).
- Both Pass Inventory tables are now internally consistent with their own "complete canonical
  list" claim for the first time, including the previously-undocumented `run_tmp_fixture_pass`.

## Follow-ups

- Widening the `sf1-*` litter allow-list beyond the narrow `sf1-*-test-*` shape needs an
  explicit sibling-pattern list from the user (D4) -- not guessed at here.
- A `/proc` live-reference check on the scratchpad sweep remains a candidate addition should a
  real incident ever demonstrate the 48h threshold alone is insufficient (D6).
- The pre-existing row-3-5 call-order mismatch in both Pass Inventory tables (relative to
  `claude-refresh.sh`'s actual `main()` sequence) was observed but not corrected here, since
  reordering pre-existing rows was outside this task's declared edit scope; a future task could
  reorder both tables' rows 3-5 together if this is judged worth fixing.

## References

- `specs/664_refresh_tmp_sweep_pass/plans/01_refresh-tmp-sweep-pass.md`
- `specs/664_refresh_tmp_sweep_pass/reports/01_refresh-tmp-sweep-research.md`
- `specs/664_refresh_tmp_sweep_pass/progress/phase-1-progress.json` through `phase-5-progress.json`
- `specs/664_refresh_tmp_sweep_pass/handoffs/phase-1-handoff-20261201T003000Z.md` through `phase-4-handoff-20261201T024000Z.md`
