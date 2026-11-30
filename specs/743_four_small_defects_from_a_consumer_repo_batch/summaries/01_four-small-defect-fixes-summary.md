# Implementation Summary: Task #743

- **Task**: 743 - Four independent, small defects from a consumer-repo batch
- **Status**: [COMPLETED]
- **Started**: 2026-11-30T16:39:18Z
- **Completed**: 2026-11-30T17:40:00Z
- **Effort**: ~1 hour
- **Dependencies**: None live (740 discharged pre-implementation)
- **Artifacts**: plans/01_four-small-defect-fixes.md, reports/01_four-small-defects-reproduction.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Fixed four independent, small defects, each with a measured live reproduction: an octal-arithmetic
hazard in `validate-artifact.sh`'s cross-phase ceiling check, a `from_entries` fold order in
`lib/project-number-inuse.sh` that contradicted its own header comment, a missing
`completion_data`/`completion_summary` obligation in `typescript-implementation-agent.md`, and a
meta strong-anchor literal (`specs/`) in `lib/task-type-detect.sh` that force-routed any
description mentioning a `specs/` path. All five plan phases (four independent fixes plus one
regression close) completed with their own regression fixtures green and the three affected
suites plus one unaffected-neighbour control confirmed at or above baseline.

## What Changed

- `agent-system/extensions/core/scripts/validate-artifact.sh` — base-10 (`10#`) coercion at both
  arithmetic sites (the per-unit-word accumulation and the ceiling-total sum) that consume a
  `grep`-extracted leading-zero digit string, with a comment at each site naming the hazard.
  `_ceiling_value` deliberately left uncoerced (only ever feeds `test`'s decimal comparison).
- `agent-system/extensions/core/scripts/tests/test-validate-artifact.sh` — two new fixtures,
  `ceiling(i)` (the loud `09` octal-error case) and `ceiling(j)` (the silent `017`
  mis-evaluates-as-15 case), both driven via `$VALIDATE_SRC`.
- `agent-system/extensions/core/scripts/lib/project-number-inuse.sh` — reordered
  `pnum_inuse_set`'s `+` concatenation so the active-numbers term is built in LAST (after all
  three archive terms), making a dual-membership number resolve to `active_projects` under
  `from_entries`'s last-key-wins fold, matching the function's own header comment. Corrected the
  one header-comment clause describing the order ("built into the object first" -> "...last").
- `agent-system/extensions/core/scripts/tests/test-validate-state.sh` — new Check 12 Fixture (i):
  a `next_project_number` present in both `active_projects` and the sibling archive's
  `archived_projects`, asserting the FAIL message names `active_projects`.
- `agent-system/extensions/core/scripts/lib/task-type-detect.sh` — removed `"specs/"` from
  `_dtd_strong_anchor_meta`'s fixed-string list; added `specs` to the weak-signal `meta` keyword
  row (`DTD_WEAK_THRESHOLD=2`).
- `agent-system/extensions/core/scripts/tests/test-task-type-detect.sh` — a positive-control
  fixture (`specs/` + `orchestrate` reaches `meta` via the weak-signal threshold) and a
  negative-control fixture against the real manifest set, using the research phase's own
  reproduction description, whose measured result is `typescript` (claimed by that extension's
  own `keyword_overrides` before task-type-detect.sh's own ladder runs) — not `meta`.
- `agent-system/extensions/typescript/agents/typescript-implementation-agent.md` — a new Stage
  6a ("Generate Completion Data") carrying the same `completion_data`/`completion_summary`
  obligation `general-implementation-agent.md` already has, a worked example adapted to a
  TypeScript implementation's own completed work, the field added to the copyable Stage 7 JSON
  template, and a new numbered MUST DO item (8) pointing at `return-metadata-file.md`'s own
  section.

## Decisions

- Defect 2's fix target is `lib/project-number-inuse.sh`, not `lib/task-lookup-lib.sh` as the
  original description cited — re-confirmed independently during planning and again at
  implementation time (`task-lookup-lib.sh` has zero `from_entries` occurrences; its header
  comment and behavior already agree).
- Defect 2 resolves in favor of the comment's stated intent (active wins): the diagnostic is more
  actionable naming the live active bucket, and both consumers (`state-write.sh`'s
  `--allocate-into` refusal, `validate-state.sh`'s Check 12) are presence-only, so nothing
  depends on the prior label.
- Defect 2's regression fixture lands in the existing `test-validate-state.sh` rather than a new
  standalone suite, avoiding a coupled `manifest.json` `provides.scripts` registration for no
  added coverage.
- Defect 3's remedy is "require it in the agent contract", not "derive it from the handoff" —
  `completion_summary` lives exclusively in `.return-meta.json` by design; a postflight fallback
  would introduce a second outcome channel for a deliberately single-channel field.
- Defect 4 demotes `specs/` to the weak-signal tier rather than deleting it outright, so a
  description pairing it with a second genuine meta signal still reaches `meta`.
- Defect 1's fix covers every leading-zero token (not only `08`/`09`): `017` silently
  mis-evaluates as 15 under octal, a quieter corruption than the loud error case, so base-10
  coercion applies uniformly.

## Plan Deviations

- **Phase 3 verification**: the plan's literal verification command (no env var) runs
  `test-task-type-detect.sh` against the stale deployed copy, since that suite sources its
  subject whole-suite via `common_test_resolve_subject` in `deploy-tree-first` mode (no
  per-fixture `$_SRC` driver like Phases 1/2's suites). `CORE_TEST_SUBJECT_MODE=source-store`
  (the suite's own documented override) was required to test the source-store fix pre-redeploy.
  Recorded via `issue-record.sh` (class `verification-driver-gap`, severity minor) — not a
  defect in the fix itself.
- **Phase 5 verification**: the first full seven-path `verify-touched.sh` sweep (23 suites)
  reported 1 transient FAIL in `test-gate-out-repair-reporting.sh`'s own contamination-guard
  self-check, caused by sibling task 609's commit (`505538bf0`) landing on this shared tree
  mid-run — exactly the dispatch's own territory-note hazard, not a regression. Confirmed via
  `git log` and by re-running the suite in isolation (21/21) and the full sweep again (23/23, 0
  failed). Recorded via `issue-record.sh` (class `sibling-concurrency-false-positive`, severity
  minor).

## Verification

- `test-validate-artifact.sh`: 163 passed, 0 failed (baseline 157/157 + 6 new assertions).
- `test-validate-state.sh`: 104 passed, 0 failed (baseline 103/103 + 1 new fixture).
- `test-task-type-detect.sh` (via `CORE_TEST_SUBJECT_MODE=source-store`): 12 passed, 0 failed
  (baseline 10/10 + 2 new fixtures).
- `test-task-lookup-lib.sh` (unaffected-neighbour control): 13 passed, 0 failed — matches the
  research baseline exactly.
- `grep -c 'completion_summary'` on `typescript-implementation-agent.md`: present in both the
  prose instruction and the JSON template.
- Scoped `verify-touched.sh --task-dir <task_dir> <all seven touched paths>`: 23 suites
  selected, 23 passed, 0 failed (after the transient sibling-concurrency re-run noted above).
- Build: N/A (no compiled artifact). Tests: Passed. Files verified: Yes.

## Impacts

- `validate-artifact.sh`'s cross-phase ceiling check no longer errors on `08`/`09` Scope
  Hypothesis tokens or silently mis-sums other leading-zero tokens.
- A project number live in both `active_projects` and the archive now reports
  `active_projects` in diagnostics, matching documented intent; allocation behavior is
  unchanged (both consumers are presence-only).
- A description whose only meta-adjacent content is a bare `specs/` path mention no longer
  force-routes to `meta`; `specs/` paired with a second genuine meta signal still reaches `meta`.
- A completed TypeScript implementation task will now carry a non-empty `completion_summary`
  once an agent follows the new Stage 6a obligation, closing the "WARNING: task completed with
  empty completion_summary (reason=NONE)" gap this task's dispatch description cited.
- The deployed `.claude/` tree still carries the pre-fix copies of all four edited files and will
  pick up the fixes at the next ordinary regeneration — none of the four files is in
  `orchestrator-critical-paths.json`, so Move 1's inter-cycle redeploy checkpoint will not fire
  for them. Every new/edited fixture in Phases 1-3 was authored (or, for Phase 3, run) against the
  source-store copy specifically for this reason.

## Follow-ups

- A mechanical lint extending `lint-agent-contracts.sh` with a presence check (modeled on its
  existing Check H) over every `agent-system/extensions/*/agents/*-implementation-agent.md`,
  asserting each mentions `completion_data` and `completion_summary` — nothing checks this
  mechanically today, which is why Phase 4's omission shipped silently. Recorded as a follow-up
  in the plan, deliberately out of scope here.
- `test-task-type-detect.sh` has no per-fixture source-store driver (unlike
  `test-validate-artifact.sh`'s `$VALIDATE_SRC` / `test-validate-state.sh`'s
  `resolve_content_gated`); a future task could add one so a plain invocation of this suite
  tests the source-store fix without requiring `CORE_TEST_SUBJECT_MODE=source-store` to be set
  explicitly.

## References

- Plan: `specs/743_four_small_defects_from_a_consumer_repo_batch/plans/01_four-small-defect-fixes.md`
- Report: `specs/743_four_small_defects_from_a_consumer_repo_batch/reports/01_four-small-defects-reproduction.md`
- Phase handoffs: `specs/743_four_small_defects_from_a_consumer_repo_batch/handoffs/`
