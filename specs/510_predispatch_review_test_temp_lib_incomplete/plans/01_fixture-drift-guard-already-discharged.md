# Implementation Plan: Task #510

- **Task**: 510 - Fix a missing lib dependency in the predispatch-review test fixture
- **Status**: [IMPLEMENTING]
- **Effort**: 0.75 hours
- **Dependencies**: None
- **Research Inputs**: specs/510_predispatch_review_test_temp_lib_incomplete/reports/01_fixture-lib-derive-mechanism.md
- **Artifacts**: plans/01_fixture-drift-guard-already-discharged.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

Both halves of this record's ask are already discharged by landed, green, gate-wired machinery,
re-verified live at plan time. The literal defect (scenario 10 red on a missing
`lib/project-number-inuse.sh`) was fixed upstream; the deeper "derive rather than enumerate so it
cannot drift again" ask is satisfied by `scripts/lint/lint-fixture-dependency-declaration.sh`,
gate 30 of `verify-deploy.sh`, which derives each fixture suite's mandatory `lib/` dependency set
from the scripts that suite copies and fails the gate on any omission. No new guard is therefore
built here. The remaining work is small and documentary: correct the one materially wrong claim in
this round's research report so it does not propagate, and leave a durable pointer in the fixture
suite's own header so the next reader of its five hand-maintained `require_file` lines does not
hand-add a redundant suite-local guard.

### Premise Re-Validation (dispatch `## Premise Re-Validation` obligation)

Every trigger-shaped claim in the dispatch `## Description` was checked against live state at plan
time, at starting commit `1d0b67800`. Results stated explicitly, including where they only confirm
the report:

| Description claim | Verdict | Live evidence |
|---|---|---|
| "scenario 10 ... fails 2 of 34 assertions" | **FALSE (moot)** — confirms the research report | `bash agent-system/extensions/core/scripts/tests/test-orchestrate-predispatch-review.sh` -> `Results: 48 passed, 0 failed` |
| "the fixture builds a temp `lib/` holding only `common.sh`, `task-lookup-lib.sh` and `file-scope-overlap.sh`" | **FALSE (moot)** | `setup_sandbox()` (lines 66-77) copies five libs: `common.sh`, `task-lookup-lib.sh`, `file-scope-overlap.sh`, `project-number-inuse.sh`, `phase-heading-patterns.sh`; the matching `require_file` block (lines 41-56) names the same five |
| "`state-write.sh` also sources `lib/project-number-inuse.sh`, which the fixture omits" | **Source claim TRUE, omission claim FALSE** | the fixture carries it with an explanatory comment at lines 50-52 |
| "prior art: `fix_test_fixtures_missing_task_lookup_lib` fixed this same defect class" | **TRUE** | `specs/archive/206_fix_test_fixtures_missing_task_lookup_lib` exists and is that record |
| "a derive-rather-than-enumerate fix is what stops a third recurrence" | **Already built** — this CONTRADICTS the research report | `agent-system/extensions/core/scripts/lint/lint-fixture-dependency-declaration.sh` exists (record `specs/archive/604_fixture_dependency_declaration_drift_lint`), is gate 30 in `verify-deploy.sh:2840-2853`, is registered in `agent-system/extensions/core/manifest.json:268`, is documented at `context/standards/shell-script-testing.md:118`, its own suite reports `18 passed, 0 failed`, and a live-corpus run reports `Suites selected: 16` / `Total violations: 0` with `test-orchestrate-predispatch-review.sh` explicitly `[SELECTED]` |

### Research Integration

The report's first half is confirmed verbatim: the described defect is not reproducible and was
fixed upstream. Its second half is **superseded by live evidence** and this plan does not act on
it. The report concludes the derive-based detector "remains a separate, larger follow-up
candidate" and scopes a suite-local derive-and-assert guard as the actionable remainder. That
detector is in fact built, green, and gate-wired (table above), and it already selects this exact
suite, so the recommended suite-local guard would duplicate it: a second, narrower implementation
of the same derivation, maintained by hand, inside a file the corpus-wide detector already covers.
The report's validated regex finding stands as a correct independent derivation of the same
dependency set and is not contradicted — only its availability conclusion is.

The report's own "add a short regression note at the derive-and-assert call site" recommendation
is retained and relocated: with no new call site, the honest site for that note is the fixture
suite's existing `require_file` block (Phase 2).

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and no roadmap flag is set; no roadmap
consultation was performed.

## Goals & Non-Goals

**Goals**:
- Record, in this task's durable artifacts, that both halves of the ask are discharged, with the
  live commands and outputs that establish it.
- Correct the research report's one materially wrong availability claim so a later reader or
  implementer does not rebuild the detector.
- Leave one durable pointer in the fixture suite's header crediting gate 30 as the drift guard for
  its hand-maintained `require_file` list.
- Close the record with no production behavior change, stated plainly rather than implied.

**Non-Goals**:
- Building a suite-local derive-and-assert guard. Explicitly declined: `lint-fixture-dependency-declaration.sh`
  (gate 30) already covers this suite, green, and a second hand-maintained derivation inside the
  same file is redundancy without coverage gain.
- Re-applying the already-landed `lib/project-number-inuse.sh` fix.
- Touching any other fixture suite, the lint tool, or its own test suite.
- Widening into the lint's known residual blind spot (a dependency expressed through a variable
  holding a whole source command, which no regex-based derivation reaches). That is the lint's
  own documented floor-not-ceiling limit, not this record's scope.
- Redeploying `.claude/**` to clear the dispatch's reported core staleness. Gate 30 reads the
  source store directly, so staleness does not affect any check this plan names, and a whole-tree
  regeneration would serialize this comment-only change against four concurrent siblings.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| An implementer follows the research report's recommendation instead of this plan and builds the redundant suite-local guard | M | M | Phase 2's header comment and this plan's Non-Goals both name the covering lint by path and gate number; Phase 1 writes the same correction into the report itself, so the stale recommendation cannot be read without the correction beside it |
| The "no production change needed" conclusion is wrong because gate 30's derivation misses a dependency this suite actually needs | H | L | Already falsified by direct measurement, not inference: the suite itself runs 48/0, so no dependency it needs is absent. Gate 30's clean verdict is a floor check (a derived name must be present), never a completeness proof — recorded as such rather than overclaimed |
| A concurrent sibling edits the same file | M | L | None of the four concurrent siblings (570, 577, 740, 742) declares this suite or any lint path in its `file_scope`. Phase 2 still re-reads the file immediately before editing and stages only its own single file, per the dispatch territory note |
| The comment added in Phase 2 goes stale if gate 30 is renumbered or the lint renamed | L | L | The comment cites the lint by script path first and gate number second, so a renumbering degrades the pointer rather than breaking it |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

Phases within the same wave can execute in parallel.

### Phase 1: Correct the research report's superseded availability claim [COMPLETED]

**Goal**: The task's own research artifact states the live, re-verified position, so the
superseded "detector remains unbuilt" conclusion cannot be read in isolation.

**Tasks**:
- [x] Re-read `specs/510_predispatch_review_test_temp_lib_incomplete/reports/01_fixture-lib-derive-mechanism.md`
      in full before editing. *(completed)*
- [x] Append a new final section, `## Correction: derive-based detector already exists`, recording:
      the lint's path (`agent-system/extensions/core/scripts/lint/lint-fixture-dependency-declaration.sh`),
      the record that built it (`specs/archive/604_fixture_dependency_declaration_drift_lint`), its
      gate wiring (gate 30, `verify-deploy.sh:2840-2853`), its manifest registration
      (`agent-system/extensions/core/manifest.json:268`), its documentation anchor
      (`context/standards/shell-script-testing.md:118`), and the two measured outputs
      (`18 passed, 0 failed` for its own suite; `Suites selected: 16` / `Total violations: 0` with
      this suite `[SELECTED]` for the live-corpus run). *(completed: all figures re-measured live, matched plan exactly)*
- [x] In that same section, state which of the report's conclusions survive (the defect is moot;
      the derivation regex is a correct independent derivation) and which do not (the
      "remains a follow-up candidate" availability claim, and the suite-local guard recommendation
      that rests on it). *(completed)*
- [x] Do not delete or rewrite any existing report section; the correction is additive. *(completed)*

**Timing**: 0.25 hours

**Depends on**: none

**Verification Tier**: prose

**Tier Justification**: The edit is an additive markdown section in a `specs/**` report with no
executable surface, covered by `bash .claude/scripts/validate-artifact.sh specs/510_predispatch_review_test_temp_lib_incomplete/reports/01_fixture-lib-derive-mechanism.md report` plus the `prose` tier's diff read-through.

**Files to modify**:
- `specs/510_predispatch_review_test_temp_lib_incomplete/reports/01_fixture-lib-derive-mechanism.md` - append one `## Correction` section; no existing section altered

**Verification**:
- `bash .claude/scripts/validate-artifact.sh specs/510_predispatch_review_test_temp_lib_incomplete/reports/01_fixture-lib-derive-mechanism.md report` exits 0.
- Diff read-through confirms every changed hunk is inside the appended section and no prior
  section lost content.
- `grep -c 'lint-fixture-dependency-declaration' <report>` is at least 1.

---

### Phase 2: Point the fixture suite's `require_file` block at its covering lint, and close [COMPLETED]

**Goal**: A future reader of the suite's five hand-maintained `require_file` lines learns that a
corpus-wide derive-based lint already guards that list, and the record closes with its verification
evidence captured.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/tests/test-orchestrate-predispatch-review.sh`
      lines 36-78 immediately before editing (concurrent-sibling discipline), confirming the
      `require_file` block and `setup_sandbox()` still carry the five libs this plan measured.
      *(completed: unchanged)*
- [x] Insert one short comment block immediately after the final `require_file` line of that block
      (currently the `lib/phase-heading-patterns.sh` entry, line 56) stating that this
      hand-maintained list is guarded against omission drift by
      `scripts/lint/lint-fixture-dependency-declaration.sh` (gate 30 of `verify-deploy.sh`), which
      derives the mandatory `lib/` set from the scripts this suite copies; that the guard is a
      floor check (a derived name must be present) and not a completeness proof; and that this
      list has drifted stale twice before, citing the two archived records by NAME
      (`206_fix_test_fixtures_missing_task_lookup_lib`, `569_repair_stale_fixture_lib_dependency_lists`)
      and the record that built the lint (`604_fixture_dependency_declaration_drift_lint`). *(completed)*
- [x] MUST NOT write "task 206", "task 569", "task 604", or any `task N` form in this comment —
      the file is outside `specs/**`, where `rules/no-task-references-in-deliverables.md` applies;
      the suite's own header already states this constraint. Cite the archived record names only.
      *(completed: verified via check-task-references.sh, 0 occurrences)*
- [x] Add nothing executable: no new function, no new `require_file`, no derivation code. The
      change must be comment-only. *(completed: diff is comment lines only)*
- [x] Stage and commit only this one file plus Phase 1's report, by explicit file list — never a
      directory or glob pathspec. *(completed)*

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: full

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-orchestrate-predispatch-review.sh` - one
  comment-only insertion after the `require_file` block; no executable line added, removed, or
  reordered

**Verification**:
- In-dispatch scoped touched-path check:
  `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-orchestrate-predispatch-review.sh specs/510_predispatch_review_test_temp_lib_incomplete/reports/01_fixture-lib-derive-mechanism.md`
  (deploy-target form `bash .claude/scripts/verify-touched.sh ...` where that path resolves
  instead). `suite_selection_select` over this phase's touched set returns
  `test-lint-fixture-dependency-declaration.sh` and `test-orchestrate-predispatch-review.sh`;
  both were measured green at starting commit `1d0b67800` (`18 passed, 0 failed` and
  `48 passed, 0 failed` respectively), so the criterion is absolute, not baseline-relative: both
  must still report 0 failed.
- `bash agent-system/extensions/core/scripts/lint/lint-fixture-dependency-declaration.sh --verbose`
  exits 0 and still reports `Total violations: 0` with this suite `[SELECTED]` (measured at
  `1d0b67800`: `Suites selected: 16`, `Total violations: 0`).
- `git diff` on the suite file shows comment lines only — every added line begins with optional
  whitespace then `#`, and no existing non-comment line is modified.
- `bash .claude/scripts/check-task-references.sh` (or the gate 4 equivalent) reports no new
  task-number occurrence for the edited suite file.
- **Complete gate set deferred to the orchestration close**: under `/orchestrate`, the full
  `verify-deploy.sh` battery is discharged once per invocation at the batch gate stage
  (`context/contracts/batch-gate-stage.md`), not independently re-run by this phase. This phase's
  own obligation is the scoped check above plus this deferral. A standalone, non-orchestrated run
  of this phase instead runs `bash .claude/scripts/verify-deploy.sh` directly.

---

## Testing & Validation

- [ ] `test-orchestrate-predispatch-review.sh` reports 0 failed (baseline `48 passed, 0 failed`).
- [ ] `test-lint-fixture-dependency-declaration.sh` reports 0 failed (baseline `18 passed, 0 failed`).
- [ ] `lint-fixture-dependency-declaration.sh --verbose` exits 0 with `Total violations: 0`.
- [ ] `validate-artifact.sh` passes on the corrected research report.
- [ ] The suite diff is comment-only and carries no `task N` reference.

## Artifacts & Outputs

- `specs/510_predispatch_review_test_temp_lib_incomplete/reports/01_fixture-lib-derive-mechanism.md` (corrected, additive section)
- `agent-system/extensions/core/scripts/tests/test-orchestrate-predispatch-review.sh` (one comment block)
- `specs/510_predispatch_review_test_temp_lib_incomplete/summaries/01_*-summary.md` (implementation summary, stating the no-production-change disposition explicitly)

## Rollback/Contingency

Both edits are additive and comment-only. To revert, `git revert` the phase commits, or drop the
appended report section and the inserted comment block; nothing executable changes, so no behavior
regression is possible from either phase.

If the implementer's own re-measurement contradicts this plan's premise — if
`lint-fixture-dependency-declaration.sh` is absent, non-green, or does not select this suite, or
if the fixture suite reports any failure — then the premise of this plan is void. In that case stop
and report rather than improvising: the correct response is a fresh round against the live
position, not building the suite-local guard this plan declined on the strength of a gate-30
verdict that no longer holds.
