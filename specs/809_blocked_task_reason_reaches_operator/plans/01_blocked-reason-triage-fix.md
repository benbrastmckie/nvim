# Implementation Plan: Surface a blocked task's own reason on the first cycle

- **Task**: 809 - Blocked task reason reaches operator
- **Status**: [IMPLEMENTING]
- **Effort**: 2 hours
- **Dependencies**: None
- **Research Inputs**: specs/809_blocked_task_reason_reaches_operator/reports/01_blocked-reason-triage-fix.md
- **Artifacts**: plans/01_blocked-reason-triage-fix.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

A non-discharged `blocked` task with an empty `dependencies[]` array is classified `skip` by the
live classifier, falls into the dispatch switch's silent catch-all, and produces no `blocked[]`
row, no log line, and no reason — three idle cycles later the run stops on `convergence_guard`
with a cause list that omits the real cause. Two source-store edits close it: converge that one
classifier row to `needs_human` (the value the degraded fallback table already uses), and give
`skip` its own logging arm so any future group with no case arm announces itself. Done when the
converged row is asserted in both named test suites and an end-to-end fixture shows a
`blocked[]` row carrying the classifier's own reason on the first cycle.

### Research Integration

The report localizes the fix to `orchestrate-triage-classify.sh`'s `($deps | length) == 0` arm,
distinguishes it from the dependency-outstanding arm (left alone: a same-batch wait is not a
dead end, and converging it would charge `failed_tasks` every cycle a healthy chain is still in
progress), and establishes that the Group 13 fixture is a coverage *omission*, not a wrong
assertion.

### Premise Re-Validation (Carried-Figure Discipline)

Checked against the report and live source at HEAD; all three extracted lines hold, with one
line-number drift:

- The stale header justification exists verbatim at `orchestrate-triage-classify.sh:167-168`
  ("Converging `single` to `skip` here / would introduce a new defect"), inside the ~160-182
  range cited. The single-engine facts it depends on are still stated in
  `commands/orchestrate.md` and `skills/skill-orchestrate/SKILL.md`.
- The two engine-conditional rows are at lines **583** (empty `dependencies[]` — the target) and
  **594** (dependency outstanding — out of scope), not the report's ~576/~587. The fallback
  table's `blocked) triage_group[$t]="needs_human"` is at 2466 and the dispatch switch at 3197
  with its `skip|terminal|exit_partial|"")` catch-all at 3252, as described. A second
  `case "$g" in` at 3013 is an unrelated phase-map builder, not a dispatch switch.
- Both named test files exist; `check_fixture "mt" 127 "absent" "skip"` sits at line 411.
- The KNOWN KNOCK-ON (no postflight means nothing reads the handoff's `blockers[]`) is confirmed
  out of scope and is not planned here.

Both suites copy their system under test from the source store into a sandbox
(`cp "$CORE_DIR/..." "$WORKDIR/.claude/scripts/"`), so they exercise the edited source directly
and no redeploy phase is needed. Production `/orchestrate` behaviour lands with the ordinary
deploy pipeline, not a plan-authored regeneration step.

## Goals & Non-Goals

**Goals**:
- The empty-`dependencies[]` non-discharged `blocked` row returns `needs_human` for every
  engine value, agreeing with the fallback table, with its reason string preserved.
- A `skip` verdict is logged with its task number, group, and reason instead of vanishing.
- Both named suites assert the converged row, and one fixture proves it end to end.

**Non-Goals**:
- The dependency-outstanding row (line 594) stays engine-conditional.
- The discharged `blocked` case and the `unknown` row are untouched.
- The handoff-relay knock-on is not addressed here.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

### Phase 1: Converge the empty-dependencies blocked row and retire its stale justification [COMPLETED]

**Goal**: The live classifier returns `needs_human` for a non-discharged `blocked` task with an
empty `dependencies[]` array regardless of engine, and the header paragraph justifies the
remaining divergence on grounds that are still true.

**Tasks**:
- [x] Confirm the line-411 fixture goes RED first: copy the pre-fix classifier
      (`git show HEAD:agent-system/extensions/core/scripts/orchestrate-triage-classify.sh`),
      change the expected group to `needs_human`, run the suite, capture the RED output for the
      commit body — the convention documented in `context/standards/shell-script-testing.md` and
      already applied in this suite's own comment block near line 420. *(completed: RED
      confirmed in a scratch copy — 91 passed, 1 failed, the flipped fixture expecting
      needs_human got group=skip)*
- [x] In the `($deps | length) == 0` arm, replace the `$grp` ternary with the unconditional
      `group:"needs_human"`, and collapse the reason string's `(if $engine == "mt" then "mt
      skips" else "single needs human" end)` parenthetical to a single engine-independent
      clause. Keep the rest of the reason text verbatim — `out_blocked_rows` carries it through
      unchanged. *(completed)*
- [x] Rewrite the header paragraph to state the current single-engine design on its own terms,
      citing `commands/orchestrate.md`'s deleted-engine statement and
      `skills/skill-orchestrate/SKILL.md`'s "no separate single-task code path" as durable
      anchors, plus the fallback-parity requirement against
      `orchestrate-cycle-plan.sh`'s degraded table. Re-justify the dependency-outstanding row in
      its own paragraph on semantic grounds. *(completed)*
- [x] Flip the line-411 assertion to `needs_human`, update its label text, and correct the
      "unchanged divergent shape" wording in the comment block above the empty-deps fixture pair.
      Leave the dependency-outstanding fixture pair and its comment alone. *(completed)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: interface

**Scope Hypothesis**: The target row is `orchestrate-triage-classify.sh:583`, the stale
paragraph spans roughly lines 167-182, and the assertion to flip is
`test-orchestrate-triage-classify.sh:411`; confirm each at implementation time with
`grep -nE 'if \$engine == "mt" then "skip"' agent-system/extensions/core/scripts/orchestrate-triage-classify.sh`
and `grep -n 'check_fixture "mt" 127' agent-system/extensions/core/scripts/tests/test-orchestrate-triage-classify.sh`
before editing — line numbers drifted from the report's own estimates once already.

**Tier Justification**: The classifier's group value for this row is an output contract consumed
by `orchestrate-cycle-plan.sh`, so the covering check is the direct source-store suite run
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-force-phases.sh,test-lint-json-channel-discipline.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-context-growth.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-cycle-postflight.sh,test-orchestrate-retract-blocked-phase.sh,test-orchestrate-suggest-next-batch.sh,test-orchestrate-triage-classify.sh,test-orchestrate-unwind-dispatch.sh,test-routing-resolution.sh`
(the suites `suite_selection_select` returns for this phase's whole declared path set), run
against the source store rather than through `verify-touched.sh`, whose own DUAL-MODE header
makes it read the not-yet-redeployed `.claude/` mirror first.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-triage-classify.sh` - converge the
  empty-deps row's group to `needs_human`; rewrite the stale header justification
- `agent-system/extensions/core/scripts/tests/test-orchestrate-triage-classify.sh` - flip the
  line-411 expectation and correct the fixture comment

**Verification**:
- The flipped fixture is RED against the pre-fix classifier copy and GREEN after the edit, with
  the RED output recorded in the commit body.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <the 11 suites named in
  Tier Justification>` passes.
- `orchestrate-triage-classify.sh mt <N>` against a real `blocked`/empty-`dependencies[]` task
  returns `"group":"needs_human"` with the reason text unchanged apart from the engine
  parenthetical.

---

### Phase 2: Give `skip` its own logging arm and close the cycle-plan coverage gaps [COMPLETED]

**Goal**: A group with no dispatch arm produces a log line naming the group and task, and
`test-orchestrate-cycle-plan.sh` asserts both the fallback table's `blocked` row and the
end-to-end first-cycle `blocked[]` outcome.

**Tasks**:
- [x] Split `skip)` out of the `skip|terminal|exit_partial|"")` arm into its own case that emits
      one stderr line naming the task number, the group, and
      `${triage_reason[$t]:-no reason recorded}` before `continue`-ing, following the stderr
      WARNING shape already used for the degraded-classifier fallback in the same file. Leave
      `terminal|exit_partial|""` in the remaining silent catch-all with its existing comment.
      *(completed)*
- [x] Add a `blocked`/empty-`dependencies[]` fixture task to Group 13's `write_state` block and
      assert its `blocked[]` presence with group `needs_human` under both effort variants,
      mirroring the existing `not_started`/`researching` assertions. Record in the summary that
      the existing fixture asserted nothing about this row — an omission, not a wrong value.
      *(completed: the fallback table's `blocked) triage_group[$t]="needs_human"` row was
      already correct pre-fix — this closes a coverage omission, not a wrong-value defect; the
      new Group 13 assertions passed even against the pre-fix classifier)*
- [x] Add one end-to-end fixture dispatching a lone `blocked`+empty-`dependencies[]` task
      directly as the batch target via `run_sut --session ... -- <N>` through the live
      (non-degraded) classifier, asserting (a) a `blocked[]` row for that task on the FIRST call
      with no `convergence_guard`, and (b) that the row's reason contains "likely externally or
      manually blocked". *(completed: added as Group 56)*
- [x] Confirm each new assertion RED against the pre-fix scripts before the edits land and
      record the RED output in the commit body. *(completed: Group 56's two blocked[]
      assertions went RED against the pre-fix classifier — 724 passed, 2 failed — while the
      stop==null and Group 13 assertions passed even pre-fix, as expected)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: full

**Scope Hypothesis**: The dispatch switch is at `orchestrate-cycle-plan.sh:3197` with its
catch-all at 3252, and Group 13 spans roughly lines 2415-2493 of
`test-orchestrate-cycle-plan.sh`; confirm with
`grep -nE 'skip\|terminal\|exit_partial' agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh`
and `grep -n 'Group 13' agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh`
before editing.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - split `skip)` into its own
  logging case arm
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` - add the
  Group 13 blocked-status fixture and the end-to-end first-cycle regression fixture

**Verification**:
- This phase's own in-dispatch obligation is the scoped touched-path check over its two declared
  paths — the direct source-store run
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <the suites
  suite_selection_select returns for this phase's path set>`, which is the real evidence for a
  source-store edit awaiting redeploy — plus an explicit deferral of the complete gate set to
  the orchestration close (`context/contracts/batch-gate-stage.md`). The complete set is owed
  once per invocation and is not independently re-run here.
- Both named suites pass:
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-triage-classify.sh,test-orchestrate-cycle-plan.sh`.
- The end-to-end fixture shows a first-cycle `blocked[]` row carrying the classifier's reason
  and no `convergence_guard` verdict.
- A group with no case arm logs a line naming the group and task number.

## Testing & Validation

- [x] Each changed or added fixture confirmed RED against the pre-fix scripts, with RED output
      quoted in the corresponding commit body. *(completed)*
- [x] `test-orchestrate-triage-classify.sh` passes with line 411 asserting `needs_human`.
      *(completed)*
- [x] `test-orchestrate-cycle-plan.sh` passes with the Group 13 `blocked` fixture and the new
      end-to-end fixture. *(completed: Group 56)*
- [x] The dependency-outstanding fixture pair (`project_number: 123`) still asserts
      `single -> needs_human` / `mt -> skip`, unchanged. *(confirmed:
      test-orchestrate-triage-classify.sh:395,397)*
- [x] Complete gate set deferred to the orchestration close, not re-run per phase. *(completed:
      11-suite scoped tier run instead, per Batch Gate Deferral)*

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/orchestrate-triage-classify.sh` (converged row, rewritten header)
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` (`skip)` logging arm)
- `agent-system/extensions/core/scripts/tests/test-orchestrate-triage-classify.sh` (flipped assertion)
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` (two new fixtures)
- `specs/809_blocked_task_reason_reaches_operator/summaries/01_*-summary.md`

## Rollback/Contingency

Each phase is one commit over two files, so reverting is `git revert` of that commit — no
working-tree discard is required and no snapshot is needed. If the new `skip` log line proves
too noisy in practice, the arm can be narrowed to log only when `triage_reason[$t]` is non-empty
without reverting the classifier convergence, which is the half the acceptance criterion
depends on.
