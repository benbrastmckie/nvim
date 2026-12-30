# Implementation Summary: Task #815

- **Task**: 815 - Local build safety: make the memory refusal the default and reconcile the guard's ratio model with a derived absolute floor
- **Status**: [COMPLETED]
- **Started**: 2026-12-30T06:10:58Z
- **Completed**: 2026-12-30T06:55:28Z
- **Effort**: ~2.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_memory-precondition-default-and-floor.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`lake-build-guard.sh`'s `build` mode now defers on detected memory pressure by default (exit 76,
no build launched) instead of warn-and-proceeding, with an explicit `--proceed-on-pressure`
opt-out. An opt-in absolute `MemAvailable` floor (`--min-available-gib`) and an optional
caller-supplied target peak plus an overridable buffer (`--target-peak-gib`,
`LAKE_BUILD_GUARD_PEAK_BUFFER_GIB`, default 10) are additive to the existing ratio/PSI signals,
never a replacement, and ship unset by default -- the guard's "ratios and percentages only"
internal-defaults commitment is amended at its own site to record this as a deliberate, bounded
carve-out rather than eroded silently. Both live script callers
(`lean-sorry-census.sh`, `lean-comparator-run.sh`) now pass `--proceed-on-pressure` explicitly,
with their reasoning recorded; the comparator's exit-status handling documents why a 76 can no
longer reach its fallthrough. The deployed tree was regenerated (`deploy-headless.sh`,
`RESULT=landed_verify_clean`) so the flip actually reaches real builds.

## What Changed

- `agent-system/extensions/core/scripts/lake-build-guard.sh` — flipped `build` mode's
  `DEFER_ON_PRESSURE` default to `true`; added `--proceed-on-pressure` opt-out; added the opt-in
  absolute floor (`--min-available-gib` / `LAKE_BUILD_GUARD_MIN_AVAILABLE_GIB`) and the
  caller-supplied target-peak-plus-buffer (`--target-peak-gib` /
  `LAKE_BUILD_GUARD_TARGET_PEAK_GIB` / `LAKE_BUILD_GUARD_PEAK_BUFFER_GIB`), additive OR with the
  existing ratio/PSI signals; amended the internal-defaults comment with the carve-out rationale;
  extended the header USAGE/EXIT CODES/`print_help` text for the new default and parameters,
  including 76's structural disjointness from `result` mode's verdict band and the refusal's cost.
- `agent-system/extensions/core/scripts/tests/test-lake-build-guard.sh` — added cases 37-44
  (defer-by-default, `--proceed-on-pressure`, `--defer-on-pressure` still accepted, the absolute
  floor via flag and env var, the target-peak-plus-buffer arithmetic, the buffer override,
  unset-parameters-unchanged); suite now reports 62 passing lines (up from 54).
- `agent-system/extensions/lean/scripts/lean-sorry-census.sh` — added `--proceed-on-pressure` to
  the cross-check's guarded build invocation; rewrote the adjacent reasoning comment.
- `agent-system/extensions/lean/scripts/lean-comparator-run.sh` — added `--proceed-on-pressure`
  to `inner_argv`; added an explicit comment at `classify_verdict()`'s fallthrough recording why
  exit 76 can no longer reach it.
- `agent-system/extensions/lean/scripts/tests/test-lean-sorry-census.sh` — added an
  argv-logging seam to `make_stub_guard()` and Fixture M, asserting `--proceed-on-pressure`'s
  presence in the captured guard argv.
- `agent-system/extensions/lean/scripts/tests/test-lean-comparator-run.sh` — extended Case G1's
  existing argv assertion to also require `--proceed-on-pressure`.
- `agent-system/extensions/lean/context/project/lean4/operations/multi-instance-optimization.md`
  — corrected the PSI-and-swap-preflight bullet to state defer-by-default with the opt-out
  flag named, plus the refusal's cost.
- `agent-system/extensions/lean/index-entries.json` — regenerated `line_count` (198 -> 201) for
  the edited document.
- `.claude-extensions.json` — rewritten by `deploy-headless.sh` as a side effect of the Phase 3
  redeploy.
- `specs/815_memory_precondition_before_local_build/records/guard-timing-baseline.md` — created:
  plan-time baseline, Phase 1 and Phase 3 re-measurements, the three-way comparison, the
  verdict-unchanged confirmation, and the refusal-cost statement.

## Decisions

- Picked the explicit-comment disposition (not a named verdict branch) for `lean-comparator-run.sh`'s
  exit-76 handling, since `--proceed-on-pressure` is now unconditional at that call site and a
  branch for a structurally-unreachable exit code would be dead code.
- `index-entries.json`'s `summary` field for `multi-instance-optimization.md` and the (absent)
  `README.md` row were both re-checked at HEAD and left unchanged: the document's overall topic
  is unaffected by this task's edit, and no `README.md` row exists to update.

## Plan Deviations

- **Phase 3, Task 1** altered: the plan's Decision 3 premise ("a pure content-identical key
  reordering") no longer held at implementation time -- the dirty `.claude-extensions.json`
  carried real `source_git_head` changes from two sibling tasks' (940, 936) own already-landed
  deploys. Recorded honestly in `records/guard-timing-baseline.md` rather than silently affirmed;
  did not block the redeploy.

## Verification

- Build: N/A (shell scripts; no compiled build)
- Tests: Passed — `test-lake-build-guard.sh` (62 passing lines), the Phase 1 7-suite set, the
  Phase 2 14-suite set (one pre-existing, unrelated `[SKIP]`: `test-lean-vacuous-census.sh`, not
  executable, last touched by a different commit two days prior), `deploy-headless.sh`'s own
  43-check verification (Gates 3 and 5 both `[PASS]`)
- Files verified: Yes

## Impacts

- Every caller of `lake-build-guard.sh build` that does not pass `--proceed-on-pressure` now
  defers (exit 76) under detected memory pressure instead of warn-and-proceeding. The two live
  script callers were updated to opt out explicitly; the five agent-facing invocation-shape
  documents named as Non-Goals in the plan were reviewed and correctly need no edit, since
  deferral under pressure is the behavior they already want for a long build.
- A consumer repository or caller with its own measured memory headroom can now supply
  `--min-available-gib`/`--target-peak-gib` to add an absolute floor on top of the existing
  ratio/PSI signals; the guard itself ships no absolute default.

## Follow-ups

- None.

## References

- `specs/815_memory_precondition_before_local_build/plans/01_memory-precondition-default-and-floor.md`
- `specs/815_memory_precondition_before_local_build/reports/01_memory-precondition-default-and-floor.md`
- `specs/815_memory_precondition_before_local_build/records/guard-timing-baseline.md`
