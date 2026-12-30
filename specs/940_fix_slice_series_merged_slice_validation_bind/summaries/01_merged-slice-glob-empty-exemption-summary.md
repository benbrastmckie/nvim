# Implementation Summary: Task #940

- **Task**: 940 - Fix the slice-series merged-slice validation bind
- **Status**: [COMPLETED]
- **Started**: 2026-12-30T02:53:00Z
- **Completed**: 2026-12-30T03:48:00Z
- **Effort**: ~1 hour
- **Dependencies**: None
- **Artifacts**: plans/01_merged-slice-glob-empty-exemption.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Closed the three-way validation bind that made a paths-mode slice series unvalidatable once any
of its slices merged while a still-open slice depended on it. A slice the DURABLE series document
records as `merged` is now exempt from `ss_check_assignment_and_globs`'s zero-hit `25 glob_empty`
refusal, disclosed per glob by an always-printed `merged_slice_glob_exempt=` line. Keeping the
merged slice declared is now the configuration `check` admits, which also removes the pressure
that drove an operator into the `26` and `29` refusals; the two prose surfaces that directed them
there were corrected to say so.

## What Changed

- `agent-system/extensions/git/scripts/slice-series.sh` — added `_ss_durable_doc` (factored out of
  `ss_check_locked_slice_paths`'s inlined durable-path derivation, which is now re-pointed at it)
  and `_ss_durable_merged_ids_json`; the glob-table `jq` pass now emits a third `kind`,
  `slice_merged`, for a slice the durable document records as merged, passed in as
  `--argjson merged`; that kind is an ordinary slice owner for the 23/24 partition and
  discriminates only in the zero-hit loop, where it accumulates into `SS_MERGED_GLOB_EXEMPT`
  instead of refusing; new `ss_print_merged_exempt_notes` printer called from both `ss_cmd_check`
  and `ss_cmd_build`; exit-code table entry for `25` and the function doc comment extended.
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` — `make_bind_repo`/`bind_doc`
  fixture helpers plus three cases: the narrow contrast against the existing `glob_empty` case,
  a fail-closed case (a candidate claiming merged with no durable document still refuses 25), and
  the end-to-end bind regression asserting both halves (`check` exit 0 AND `build` reporting the
  open slice built rather than `waiting`).
- `agent-system/extensions/git/commands/slice.md` — STEP 6 item 1 corrected: dropping a merged id
  that a still-open slice depends on is refused, and the guidance is inverted to keep such a slice
  declared. The same claim is corrected where the D9 "re-derive, never rebase" subsection repeats
  it.
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` — carve-out sentence
  on the repair-direction corollary: a durable-merged slice's zero-hit glob has nothing left to
  narrow.
- `agent-system/extensions/core/index-entries.json` — regenerated `line_count` (1327 -> 1332).

## Decisions

- The exemption keys on the **durable** document, never the candidate. `ss_check_locked_slice_paths`
  compares a candidate's locked slices on `paths` and `old_path_claims` only — never `state` — so a
  re-drafted candidate can agree on every locked path while resetting `state` to `proposed`. A
  candidate-keyed exemption would be silently erasable by exactly that re-draft, reopening the bind
  by a different door. The suite case makes this asymmetry explicit: its candidate still declares
  the slice `proposed`, so the pass is attributable to the durable document alone.
- Every degraded case fails CLOSED (no durable document, unparseable bytes, no merged slice) — the
  merged-id set resolves to `[]`, no `slice_merged` row is emitted, and behavior is exactly as
  before the exemption existed. An untracked series has no legitimately merged slice.
- Remedy A only. Remedy B (teaching `ss_check_depends_on` to resolve a durable-merged target)
  passes `check` but leaves `build` in a silent exit-0 `waiting` stall, which the end-to-end
  regression's build half is what distinguishes.
- `index-entries.json`'s `summary` for `repo-level-declarations.md` was left unedited. Its clause
  "a glob_empty or path_in_two_slices refusal is fixed at the candidate" remains accurate as the
  general rule the carve-out qualifies rather than overturns, and the summary serves index
  retrieval, which a narrow state-based exception does not change. `core/README.md` was re-confirmed
  by grep to carry no row for that file, matching research; no undeclared path was edited.

## Plan Deviations

- **Task 2.1** altered: the correction was applied to a second site in the same declared file —
  slice.md's D9 "re-derive, never rebase" subsection makes the same "dropping a merged slice is
  never refused" claim a second time. Correcting STEP 6 while leaving that paragraph asserting the
  opposite would leave the file self-contradicting. Same declared path, directly entailed by the
  same correction, and the static check's pinned substring `may be dropped by a re-cut` is
  preserved.
- **Task 3.2** altered: `diff -q` equality was additionally confirmed for
  `.claude/context/standards/repo-level-declarations.md`, which Phase 2 edited but the plan's
  three-file list omitted.

## Verification

- Build: N/A (shell; `bash -n` clean on both edited scripts)
- Tests: Passed. Baseline measured at HEAD before editing: `test-slice-series.sh` 340 passed / 0
  failed, and the Phase 1 eight-suite tier 8/8. After: 343 passed / 0 failed — exactly the three
  new cases — and the eight-suite tier 8/8, both against the source store
  (`CORE_TEST_SUBJECT_MODE=source-store`; the suite resolves its subject deploy-tree-first, so
  without the override it exercises the stale deployed mirror). Phase 2's twelve-suite tier:
  11/0 under the override plus `test-deploy-orphans.sh` 12/0 without it — see Follow-ups.
  Phase 3: `verify-touched.sh --task-dir <task dir>` over the five touched paths selected 18
  suites, 18 passed / 0 failed, 0 project gates, 0 owed, 0 no-suite-by-class, exit 0.
- Deploy: `deploy-headless.sh` RESULT=landed_verify_clean; verify-deploy fast gates PASS, 43
  checks / 0 failures, discharging the deployed-vs-source comparison gates 3, 5 and 13 that
  Phases 1 and 2 deferred by name. All four edited source files are `diff -q`-equal to their
  deployed mirrors.
- Batch-aware deferral honored: the complete gate set is deferred to the once-per-invocation
  batch close, never independently re-run as this phase's own criterion.
- Files verified: Yes

## Impacts

- A series whose merged slice is depended on by a still-open one is now validatable and
  rebuildable with no manual intervention; it was previously unreachable in all three available
  configurations.
- `check` and `build` both gain a new output line (`merged_slice_glob_exempt=`) on any run where
  the exemption applies. Nothing downstream parses it; it is a disclosure, in the same mould as
  `not_landing_degraded=`.
- Behavior is unchanged for every series with no durable-merged slice: the merged-id set resolves
  to `[]` and no `slice_merged` row is emitted.

## Follow-ups

- `slice-series.sh narrow` still emits the unvalidatable configuration: it strips a merged id from
  a remaining slice's `depends_on`, producing the configuration that refuses `29`. The plan names
  this an explicit non-goal; the fix is to have `narrow` retain a durable-merged slice rather than
  omit it, which composes with this change and needs no `ss_check_depends_on` edit.
- `CORE_TEST_SUBJECT_MODE=source-store` set for a whole `run-all.sh --only` pass propagates into
  the scratch deploy `test-deploy-orphans.sh` performs, failing its fast gates at the source-store
  suite roster lint. Not caused by this work — already recorded verbatim in another task's issue
  log — and worked around the same way, by splitting the covering run. The lint itself reports 0
  violations over 293 files in the real tree. A durable fix would have the suite neutralize the
  override for the scratch deploy it spawns.
- The pattern "an accurate declaration with nothing left to match" has no
  `context/patterns/` note; the plan lists one as a non-goal.

## References

- specs/940_fix_slice_series_merged_slice_validation_bind/plans/01_merged-slice-glob-empty-exemption.md
- specs/940_fix_slice_series_merged_slice_validation_bind/reports/01_merged-slice-validation-bind.md
- specs/940_fix_slice_series_merged_slice_validation_bind/records/three-way-bind-probe.sh
- specs/940_fix_slice_series_merged_slice_validation_bind/records/remedy-a-prototype.py
