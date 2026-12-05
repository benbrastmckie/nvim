# Implementation Summary: Task #688

- **Task**: 688 - dispatch_redeploy_clears_staleness_verdict
- **Status**: [COMPLETED]
- **Started**: 2026-12-02T00:00:00Z
- **Completed**: 2026-12-02T01:10:00Z
- **Effort**: 4.5 hours
- **Dependencies**: serialized against the open record `cycle_postflight_containment_parity` (no overlap encountered; neither record touched `scripts/orchestrate-cycle-postflight.sh` during this dispatch)
- **Artifacts**: plans/01_dispatch-redeploy-clears-staleness-verdict.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Made a dispatch-performed deploy observable to the postflight completion-deploy gate by adding a
second, admissive-only freshness stage: a `v1:`-tagged digest of an extension's git-tracked
working-tree content, consulted only when the existing commit-hash comparison already reads
stale. A commit-hash-stale extension whose content is provably unchanged since the stamp is now
admitted to FRESH; a genuinely stale extension is still refused exactly as before.

## What Changed

- `agent-system/extensions/core/scripts/lib/deploy-freshness-lib.sh` — added
  `deploy_content_digest <source_dir>` (git-tracked-set digest, two batched git processes
  regardless of file count) and wired it into `_deploy_freshness_status_one`'s existing
  commit-hash comparison as a second, admissive-only, lazy stage.
- `agent-system/extensions/core/scripts/tests/test-deploy-freshness.sh` — ten new library-level
  cases for the digest primitive (determinism, three sensitivity directions, ignored-churn
  blindness, three failure modes, the `v1:` tag) and six new stage-2 verdict cases.
- `agent-system/extensions/core/scripts/tests/test-postflight-deploy-gate.sh` — an optional
  digest parameter on the fixture's state writer (every pre-existing call site unchanged) plus
  three new end-to-end cases: the admitted direction (reproduces the measured defect's exact
  sequence), the still-refused direction (a further undeployed edit beyond the stamp), and the
  migration path (no digest field at all).
- `lua/neotex/plugins/ai/shared/extensions/state.lua` — `M.resolve_source_content_digest`,
  resolving the bash algorithm's single home source-store-first then deployed-fallback, wired
  into `M.mark_loaded` beside `source_git_head`.
- `lua/neotex/plugins/ai/shared/extensions/state_spec.lua` — four new cases covering the
  resolver's three outcomes and `mark_loaded`'s nil-omission behavior.
- `agent-system/extensions/core/context/patterns/regeneration-is-manual-only.md` — appended a
  `### Two-Stage Freshness: Commit-Hash Plus Content Digest` section recording the mechanism,
  the ordering hazard it absorbs, the admissive-only direction, and remaining limitations.
- `agent-system/extensions/core/index-entries.json` — regenerated `line_count` for the file
  above (937 -> 987).
- `.claude-extensions.json` — re-stamped by `deploy-headless.sh`'s redeploy (engine-written).

## Decisions

- Scoped the digest to the git-tracked file set, matching the commit-hash comparison's own
  domain exactly, rather than a `find`-based glob — measured to avoid both a large cost
  increase and false-stale churn from gitignored build trees (a venv, `__pycache__`).
- Folded the live worktree executable bit into the digest, not just the index mode, so an
  unstaged `chmod` is never a blind spot.
- Left `update-task-status.sh`'s PHASE 0.5 call site untouched — it consumes only the
  library's three-way verdict, so the whole fix fits inside the library's internal comparison.

## Plan Deviations

- None (implementation followed plan).

## Verification

- Build: N/A
- Tests: Passed — every phase's declared verification tier ran green (Phase 1: 11 suites/0
  failed; Phase 2: 11 suites/0 failed; Phase 3: PlenaryBustedFile 6/6, module load, 1 bash suite;
  Phase 4: 7 suites/0 failed, 38/38 fixture cases; Phase 5: 9 suites/0 failed,
  check-task-references.sh/check-record-versioning.sh both 0 BLOCKING; Phase 6: union of 20
  suites against the DEPLOYED copies, 0 failed, plus `PlenaryBustedFile` 6/6 against the deployed
  tree).
- Files verified: Yes — deployed copies confirmed byte-identical to source-store originals;
  `.claude-extensions.json`'s `core` entry carries both `source_git_head` and a `v1:`-tagged
  `source_content_digest`; `deploy_freshness_status` confirmed `FRESH` live and `STALE` against a
  perturbed throwaway copy.

## Impacts

- A dispatch that runs `deploy-headless.sh` as its own terminal phase (verified green) and then
  commits that phase is no longer refused by the postflight completion-deploy gate on the
  resulting one-commit-behind revision stamp, closing the class of defect that previously cost an
  entire extra orchestration cycle per occurrence.
- The gate's refusal criterion for a genuinely stale tree is unchanged — no admission surface was
  added for any case where tracked content actually differs.

## Follow-ups

- Two verification-noise items, both confirmed out of this task's scope and non-blocking: (1)
  `verify-deploy.sh`'s gate 20 (orchestrator context budget: 74784 B vs. 72700 B baseline)
  failed for reasons unrelated to this task's `file_scope` (neither `commands/orchestrate.md`
  nor `skill-orchestrate/SKILL.md` was touched here) — deferred to the once-per-batch close per
  the dispatch's Batch Gate Deferral directive. (2) `test-stall-reprompt-wiring.sh` failed once
  inside a 102-suite `--jobs auto` OWED-fallback parallel run but passed cleanly (24/24) when
  re-run standalone immediately after — recorded as a flaky-test issue, not a regression.
- A pre-existing, foreign (not caused by this task) uncommitted `.claude-extensions.json` diff
  was observed at the start of Phase 6; it was superseded cleanly by this phase's own
  `deploy-headless.sh` run and required no action.

## References

- `specs/688_dispatch_redeploy_clears_staleness_verdict/plans/01_dispatch-redeploy-clears-staleness-verdict.md`
- `specs/688_dispatch_redeploy_clears_staleness_verdict/reports/01_dispatch_redeploy_clears_staleness_verdict.md`
- `specs/688_dispatch_redeploy_clears_staleness_verdict/handoffs/phase-1-handoff-20261202T000500Z.md` through `phase-6-handoff-20261202T011000Z.md`
