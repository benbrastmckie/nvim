# Implementation Summary: Task #680

- **Task**: 680 - Gate cache key in deployed repos
- **Status**: [COMPLETED]
- **Started**: 2026-11-27T05:00:00Z
- **Completed**: 2026-11-27T06:15:00Z
- **Effort**: ~1 hour
- **Dependencies**: None
- **Artifacts**: plans/01_gate-cache-deployed-layout.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Of the dispatch's three deliverables, only one required a code edit. Item (1) -- a
`.claude/scripts/...` layout fallback in `gate-cache-lib.sh` for the gate cache's
implementation-digest resolution -- was found already correct and complete by direct read and a
live end-to-end probe; it was recorded as verified-already-satisfied rather than edited, per the
plan's explicit Non-Goal. The real work was a test-fixture defect in
`test-deploy-baseline-lib.sh`'s scratch setup (it unconditionally symlinked a whole
`agent-system/` tree that does not exist in a deployed-only consumer repo) and a missing standing
regression pin for the fallback in `test-gate-cache-lib.sh`. Both were fixed, and the patched
source store was redeployed and re-verified from both layouts.

## What Changed

- `agent-system/extensions/core/scripts/tests/test-deploy-baseline-lib.sh` -- the scratch-setup
  block now branches on `[ -d "$VD_REPO_ROOT/agent-system/extensions" ]`: the source-store case
  keeps the existing whole-directory `agent-system` symlink; the deployed case instead symlinks
  `.claude/scripts/verify-deploy.sh` and `.claude/scripts/lib` individually, with no
  `agent-system` symlink, so `gate_cache_target_mode` correctly reports `deployed`. The stale
  comment above the symlink (which claimed layout-independence that the unconditional `ln -s`
  did not actually provide) was corrected to describe the real branch.
- `agent-system/extensions/core/scripts/tests/test-gate-cache-lib.sh` -- added Case 26, a
  standing regression pin for the `.claude/scripts/...` deployed-layout fallback, on its own
  `$WORKDIR/synth-deployed` scratch root (distinct from Case 12's `synth_vd_dir` and Case 13's
  `synth_root`, and using gate id 199 to avoid any collision with Case 12's memoized state).
  Asserts `gate_cache_target_mode` reports `deployed`, the implementation digest is a real
  non-sentinel value, and a change to the synthetic invoke body is detected through that
  fallback. The suite header's `# Coverage:` bullet list was extended with one line naming this
  coverage.
- A regenerated `.claude/` deploy tree carrying both patched suites (via `deploy-headless.sh`,
  non-destructive resync).

## Decisions

- Confirmed `gate-cache-lib.sh` is unchanged and unedited: all three genuine `.claude/...`
  fallback sites (`gate_cache_resolve_verify_deploy`, `gate_cache_resolve_ref`'s `sh:` case,
  `gate_cache_libdir_digest`) were already present and correct at lines 459/461-462, 520/522,
  551/552; the fourth `agent-system/extensions` occurrence (`gate_cache_target_mode`, line 468)
  is a pure discriminator with nothing to fall back to.
- Used a dedicated scratch root and a distinct gate id for the new regression case so neither
  `gate_cache_libdir_digest`'s per-root memo nor Case 12's memoized state could mask the
  assertion.
- Verified the new case genuinely pins the fallback via a perturbation sanity check: breaking
  `gate_cache_resolve_verify_deploy`'s `.claude` fallback line in a scratch copy of
  `gate-cache-lib.sh` (never the real file) made the new case fail as expected.

## Plan Deviations

- Phase 4, task 4.2: the pre-redeploy `diff -q` found the two patched files already
  byte-identical to their `.claude/` mirrors (a sibling task's own intervening
  `deploy-headless.sh` run had already resynced the whole tree after this task's Phase 2/3
  commits landed), rather than differing as the plan anticipated. The redeploy step still ran as
  a genuine confirmation pass.
- Phase 4, task 4.7: the in-dispatch `verify-touched.sh` obligation's selected suite set hit one
  collateral `EXPECTED` timeout on `test-gate-cache-equivalence.sh` (a suite this task never
  touched) under concurrent sibling load -- `3 passed, 1 failed (1 expected, 0 NEW)`. Both of
  this task's own touched-file suites passed cleanly.

## Verification

- Build: N/A (bash scripts)
- Tests:
  - `test-deploy-baseline-lib.sh`: `30 passed, 0 failed` from the source store and from a
    freshly built deployed-only consumer repo (one more pass than the pre-fix baseline of 29,
    the control case now passing).
  - `test-gate-cache-lib.sh`: `29 passed, 0 failed` from the source store and from a
    deployed-only consumer repo (one more pass than the pre-fix baseline of 28).
  - Perturbation sanity check: breaking the fallback in a scratch copy made the new case fail
    (`28 passed, 1 failed`), confirming it pins the fallback rather than passing through.
  - Acceptance: a second `verify-deploy.sh --skip-unchanged --only-gate 1` in a deployed-only
    repo printed `[SKIP-CACHED] gate1` both before and after this task's changes (item (1) was
    already correct and remains correct).
- Files verified: Yes -- both patched files confirmed byte-identical between source store and
  `.claude/` mirror after redeploy.

## Impacts

- `verify-deploy.sh --skip-unchanged` now has standing test coverage confirming its deployed-only
  cache-key computation works and is pinned against regression, closing the gap that previously
  let the bug go unnoticed (the production code itself was never broken; only the test fixture
  and the regression coverage were).
- Any deployed (consumer) repository running `--skip-unchanged` continues to benefit from a real,
  non-sentinel cache key and `SKIP-CACHED` fast-path behavior, as it already did before this task
  -- now with a test suite that will catch a future regression in that fallback.

## Follow-ups

- None required by this task's three deliverables. The research report's optional
  `context/standards/shell-script-testing.md` note about layout-fragile scratch-target fixtures
  remains a reasonable follow-up but was explicitly out of scope (a Non-Goal).
- An unrelated, untracked repo-root `./.return-meta.json` file (from a different concurrent
  `/orchestrate` conclusion-stage aux dispatch, unrelated to this task) was observed tripping
  `deploy-headless.sh`'s task-reference-lint fast gate during Phase 4's redeploy. Recorded in
  the issue log; not this task's artifact to fix.

## References

- Plan: specs/680_gate_cache_key_in_deployed_repos/plans/01_gate-cache-deployed-layout.md
- Report: specs/680_gate_cache_key_in_deployed_repos/reports/01_gate-cache-deployed-layout.md
- Progress files: specs/680_gate_cache_key_in_deployed_repos/progress/phase-{1,2,3,4}-progress.json
- Handoffs: specs/680_gate_cache_key_in_deployed_repos/handoffs/
