# Implementation Summary: Task #629

**Completed**: 2026-11-29
**Duration**: ~1.5 hours

## Overview

Corrected the stale "expected RED" / "a green A/B means the diagnosis is wrong" prose in
`test-deploy-propagation.sh` to an accurate standing account of why Assertions A and B are green
(the retired `load_all_globally` engine vs. the live `manager.load`/`manager.resync_all` ->
`loader.copy_category` path, which carries no allow-list post-filter), then generalized the
still-production-dead allow-list match in `sync.lua`'s `sync_scan` so it also admits a flat
category's subdirectory-nested `provides` entry, adding one regression case that covers the
previously-uncovered shape. The deployed `.claude/` mirror was then refreshed to match.

## What Changed

- `agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh` -- six comment/`echo`
  sites reframed from "expected RED" to an accurate account of why A/B are green; no assertion
  logic touched.
- `lua/neotex/plugins/ai/claude/commands/picker/operations/sync.lua` -- new full-relative-path
  arm ordered ahead of the `top_dir` arm in `sync_scan`'s allow-list post-filter, plus an
  extended anchor-invariant comment documenting the three-arm order.
- `lua/neotex/plugins/ai/claude/commands/picker/operations/sync_spec.lua` -- one new case
  covering a flat category's subdirectory-nested `provides` entry (positive and negative
  halves), plus a header-comment update naming the newly guarded shape.

## Decisions

- Took the task's acceptance criterion's framing at face value but found neither literal branch
  applied: Assertions A/B were already green (via engine retirement, not a filter fix), so the
  resolution was correcting the suite's own stale prose rather than editing any assertion.
- Generalized the dead `sync_scan` filter anyway (research's Recommendation 2), since the change
  was a single `elseif` arm with zero production callers and closes a real test-coverage gap
  (Finding 6: a correct-at-the-time fix silently invalidated by later manifest growth, caught by
  no prior test).
- No task numbers were introduced into either edited non-`specs/**` file; all new prose cites
  only durable anchors (`load_all_globally`, `scan_all_artifacts`, `sync_scan`, `manager.load`,
  `manager.resync_all`, `loader.copy_category`).

## Plan Deviations

- Phase 2: a new `it(...)` description line initially exceeded ~100 characters (123 chars);
  shortened to 101 chars (consistent with this file's own pre-existing slightly-over-100 lines)
  rather than widening scope with a line-wrap refactor.

## Verification

- `agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh`: 11 passed, 0 failed,
  exit 0, both before and after the Phase 1 edit; `git diff --staged` confirmed only
  comment/`echo` lines changed.
- `lua/.../sync_spec.lua` (PlenaryBustedFile): 6 successes, 0 failures, 0 errors (5 pre-existing
  cases unchanged, 1 new case green).
- Read-only live-manifest reproduction: `scan_all_artifacts("scripts")` now returns 382 entries
  (prior baseline: 116) and includes the canary `scripts/lib/phase-heading-patterns.sh`.
- `bash .claude/scripts/tests/run-all.sh --only test-consumer-freshness.sh,test-deploy-freshness.sh,test-deploy-orphans.sh,test-deploy-propagation.sh,test-run-all-shared-fixture.sh`:
  5 passed, 0 failed.
- Phase 3 redeploy: `deploy-headless.sh` ran clean (its own internal `verify-deploy.sh` pass: 42
  checks, 0 failures); `diff -q` between source-store and deployed copies of
  `test-deploy-propagation.sh` reports them identical; the deployed copy prints
  `11 passed, 0 failed` with the corrected closing text.
- Neovim startup and module loading verified clean after every phase.

## Notes

The batch-gate-deferral directive's scoped narrowing form
(`verify-touched.sh --task-dir ... <touched paths>`) surfaced two pre-existing, unrelated failing
suites (`test-issue-record.sh` cases w/y, `test-stall-reprompt-wiring.sh`) via its cost-class-free
fallback for `sync_spec.lua` (which has no suite-selection-map row, recorded OWED in
`records/full-sweep-owed.jsonl`). Both are confirmed deterministic/pre-existing and unrelated to
this task's 3-file diff; recorded via `issue-record.sh` rather than treated as a Phase 3 blocker.
The complete gate battery remains deferred to the once-per-batch orchestration close, per the
dispatch's Batch Gate Deferral directive.
