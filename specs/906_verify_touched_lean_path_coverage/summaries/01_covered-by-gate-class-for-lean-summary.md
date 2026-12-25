# Implementation Summary: Task #906

- **Task**: 906 - verify_touched_lean_path_coverage
- **Status**: [COMPLETED]
- **Started**: 2026-12-25T17:25:00Z
- **Completed**: 2026-12-25T19:10:00Z
- **Effort**: ~2.5 hours
- **Dependencies**: 877 (serialization)
- **Artifacts**: plans/01_covered-by-gate-class-for-lean.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Landed a zero-cost `COVERED-BY-GATE` disposition in `verify-touched.sh`'s classification chain so
a Lean-only touched set stops resolving to a standing owed obligation. A reserved sentinel
(`__COVERED_BY_PROJECT_GATE__`) in `suite-selection-noclass.data`'s `lints` field now declares a
path class as covered by a project gate that is mandatorily run elsewhere in the same phase close
(the Lean case: `lake build`), never owed and never re-run by `verify-touched.sh` itself. The
`project_gates` resolver branch was deliberately not taken — it already exists and would add a
redundant, minutes-long second `lake build` to every Lean-touching phase close.

## What Changed

- `agent-system/extensions/core/scripts/lib/unmapped-fallback-lib.sh` — new disposition (d)
  `COVERED-BY-GATE` in `unmapped_fallback_classify`; `_umf_noclass_lookup` now also returns the
  matched row's `reason`; new `UNMAPPED_FALLBACK_COVERED_BY_GATE_SENTINEL` constant.
- `agent-system/extensions/core/scripts/verify-touched.sh` — preflight exempts an exact sentinel
  match from the suite-existence check (still refusing a mixed or empty row); new
  `COVERED-BY-GATE` classification branch (`COVERED_BY_GATE_LINES`, never unioned into
  `MAIN_SUITES`); new resolution-summary block modelled on `PROJECT-GATE`; covered-by-gate count
  added to the pass verdict line and to the zero-coverage `FINDING` refusal line.
- `agent-system/extensions/core/scripts/tests/suite-selection-noclass.data` — new `*.lean` row
  (placed last, the broadest unqualified glob in the file) plus a header paragraph documenting
  the sentinel's format contract.
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` — new "Resolver vs.
  Class: The Decision Rule" subsection; the fail-open table's refusal-condition row amended to
  name the new disposition.
- `agent-system/extensions/core/index-entries.json` — `repo-level-declarations.md`'s registration
  summary extended to describe the new subsection; `line_count` regenerated to 1034.
- Tests: `test-suite-selection-data-shape.sh` (sentinel exemption plus two polarity cases),
  `test-unmapped-fallback-lib.sh` (classify cases, two precedence-ordering cases), and
  `test-verify-touched.sh` (sandbox Case R: pure covered-by-gate set; Case S: mixed
  covered-by-gate-plus-owed set still refuses).

## Decisions

- A sentinel, not an empty field or a second data file — the sentinel must be the entire `lints`
  field; a mixed row is refused as malformed.
- The zero-coverage refusal predicate is not exempted by a covered-by-gate path: a pure
  covered-by-gate set never reaches it, but a mixed set with one genuinely owed path still
  refuses, since covered-by-gate asserts a gate ran elsewhere, never that this invocation ran
  anything.
- No `project_gates` declaration added: a Lean-touching phase cannot close without `lake build`
  already having run.
- `lakefile.lean` and `lean-toolchain` were probed via a direct `suite_resolver_resolve` call and
  already resolve `SELECT` through the default backend's own basename/grep pairing (never
  `UNRESOLVED`), so no contingency row was added for either, confirming the plan's Scope
  Hypothesis.

## Plan Deviations

- None (implementation followed plan). One mid-implementation correction is recorded as an issue,
  not a plan deviation: the first draft of the Phase 1 test fixtures reused the real
  task-description Lean filenames (`SpecialCases.lean`, `Examples/CanConditions.lean`) as fixture
  arguments inside the real, non-sandboxed `test-unmapped-fallback-lib.sh` and
  `test-verify-touched.sh`. `suite-selection-lib.sh`'s stratum (b) grep-based reference lookup
  pairs a touched path's bare basename against every real `test-*.sh` file's own text content, so
  this planted an accidental basename-collision `SELECT` pairing that contaminated the Phase 2
  production measurement (2 of 4 Lean paths resolved `SELECT` instead of `COVERED-BY-GATE`).
  Fixed before Phase 2's recorded measurement by renaming the fixtures to clearly-fictional
  basenames (`FixtureCoveredByGate.lean`, `fixtures/nested/FixtureNested.lean`).

## Verification

- Build: N/A (shell/data-file project)
- Tests: Passed — `test-unmapped-fallback-lib.sh` (24/24), `test-verify-touched.sh` (39/39),
  `test-suite-selection-data-shape.sh` (14/14), all run `CORE_TEST_SUBJECT_MODE=source-store`
  pre-redeploy and re-confirmed through the deployed entry point post-redeploy.
- Files verified: Yes — both required dispatch measurements (four Lean paths, then two) exit `0`
  with a `COVERED-BY-GATE` summary block and zero new owed rows, confirmed both pre-redeploy
  (source-store) and post-redeploy (deployed, byte-for-byte match).
- `bash .claude/scripts/verify-deploy.sh --only-gate 3,5,13 .`: gates 5 (content-hash parity) and
  13 (orphan detection) PASS; gate 3 (doc-lint) FAILs solely on two extensions outside this
  task's `file_scope` — `translation` (pre-existing missing agent files, unrelated to this work)
  and `git` (a concurrent sibling task's in-flight source edit, confirmed newer than its own
  deployed copy by mtime). The `core` extension itself is PASS post-redeploy.

## Impacts

- Every Lean-touching task from here on classifies its touched `.lean` paths `COVERED-BY-GATE`
  at zero added runtime cost; the `records/full-sweep-owed.jsonl` owed roster stops growing from
  Lean-only touched sets. The 15 pre-existing open rows from prior tasks are unaffected (never
  retroactively discharged) and remain subject to the existing `orchestrate-batch-gate.sh` sweep.
- The `COVERED-BY-GATE` disposition and its sentinel are now general-purpose: any future
  repository-specific gate that is already mandatorily run elsewhere in the same phase close can
  declare the same zero-cost class instead of a `project_gates` resolver entry, per the new
  "Resolver vs. Class" decision rule.

## Follow-ups

- None required for this task's own scope. Unrelated, independently observed drift (not
  actioned, per territory discipline and extension-scope boundaries): `translation` extension's
  manifest references two missing agent files and a missing verification script; a concurrent
  sibling task's in-flight edit to the `git` extension's `slice-series.sh`/`test-slice-series.sh`
  was mid-flight at this task's redeploy; `skill-typst-research/SKILL.md` is independently
  missing a required postflight-boundary section. All three are recorded in this task's
  `issues.jsonl` with full attribution.

## References

- `specs/906_verify_touched_lean_path_coverage/reports/01_lean-path-coverage-gap.md`
- `specs/906_verify_touched_lean_path_coverage/plans/01_covered-by-gate-class-for-lean.md`
- `agent-system/extensions/core/context/standards/repo-level-declarations.md`
