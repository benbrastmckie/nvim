# Implementation Plan: Task #789

- **Task**: 789 - Fix shared-pool budget narrowing and the remedy-blind convergence guard in `orchestrate-cycle-plan.sh`
- **Status**: [IMPLEMENTING]
- **Effort**: 3 hours
- **Dependencies**: None
- **Research Inputs**: specs/789_orchestrate_cycle_budget_and_convergence_guard/reports/01_cycle-budget-convergence-guard.md
- **Artifacts**: plans/01_cycle-budget-convergence-guard.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Two predicates in `orchestrate-cycle-plan.sh` produce false early stops: the shared cycle pool is
re-derived from one call's positional count, so a rolling re-admit call shrinks it; and the
convergence guard counts a remedy (aux-only) cycle and a mid-cycle re-admit call as idle. Each
fix lands with the regression test that pins it, an invariant comment naming that test, and the
doc sentence describing it; a final phase redeploys. Done when a narrowed call cannot shrink the
pool, an aux-only cycle does not advance the idle tally, and a remedy that never completes still
ends the run.

### Research Integration

Defect sites, the two passing tests that encode defect 2 (Group 40 Cases F and I) and the doc
sentence to correct come from the report. Re-checked at `d15168276`: the budget write, the guard
predicate, the `--in-flight-tasks` usage text and source/deployed byte-identity are as described.
One finding beyond the report: the `probe` aux kind is confirm-then-clear with no re-emission
cap, so today's guard is all that stops a probe whose carrier is never written (Decision 3).

## Decisions

1. **Pool width = persisted `.task_numbers | length`**, read after the `//=` merge, times the
   freshly derived `per_task_max_cycles`. Rejected: a conditional budget write, which freezes the
   `--hard` re-derivation. `--in-flight-tasks` admission semantics are untouched.
2. **The guard classifies each call, in order**: a real dispatch row is progress (both tallies
   reset); else an aux row is a remedy cycle (idle tally unchanged, remedy streak +1); else a
   non-empty `in_flight_tasks_arr` is a re-admit call, not a cycle boundary (both unchanged);
   else idle (idle tally +1, stop at 3). Rejected: resetting the idle tally on a remedy cycle,
   which lets alternating idle and remedy cycles run without bound.
3. **A remedy streak is bounded.** A second counter, aux-only cycles since the last real
   dispatch, stops the run once it exceeds the longest designed remedy chain,
   `(MAX_BLOCKER_ESCALATIONS + 1) * batch width`. It reuses `stop_reason: convergence_guard` (no
   new enum member, so no consumer changes) with its own message. Rejected: capping `probe`
   re-emission, which changes aux semantics outside this task.
4. **Both the aux term and the in-flight term are implemented**, each with its own test: the
   observed stop happened with a sibling in flight.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 1, 2 |

### Phase 1: Pool width from the persisted batch [COMPLETED]

**Goal**: A narrowed positional call leaves `batch_cycle_budget` at full batch width.

**Tasks**:
- [x] Before editing, record the suite's result at the starting commit, invoked from the source
  store: `bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh`. *(completed: exit 0, 689 passed / 0 failed at e948d8d1b)*
- [x] Derive one `batch_width` from `mt_get '.task_numbers | length'` (after the `//=` merge) and
  compute `batch_cycle_budget` from it; keep the unconditional write and the fresh
  `per_task_max_cycles` derivation. *(completed)*
- [x] Emit a non-fatal stderr WARNING when a positional or `--in-flight-tasks` number is absent
  from the persisted `.task_numbers`; the budget is not changed. *(completed)*
- [x] Rewrite the comment above the budget write as an INVARIANT block (width comes from the
  persisted set, never `task_args`; a re-admit call is narrower by design; the pinning test
  group by name), and reduce the duplicate wording at the eligibility gate to a pointer to it. *(completed)*
- [x] Add a test group (live mode, one state file across calls): (A) a full-width 3-candidate
  call then a 1-positional call carrying the other two in `--in-flight-tasks` leaves the budget
  at 15; (B) that narrowed call under `--hard` yields 39; (C) with `cycle_counts` summing to 6
  its candidate is not `MAX_CYCLES`-blocked; (D) an out-of-set positional number warns and
  leaves the budget unchanged. *(deviation: altered — Case E added for the zero-pool fallback; Case C uses the measured dependency-ordered shape)*
- [x] State-machine doc, "MAX_CYCLES Enforcement": define `ntasks` as the invocation's registered
  batch width, independent of any one call's positional count. Current design only. *(completed)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's three declared paths covers the edit; the selector, run once over that whole set at plan time, returned 30 suite basenames and no sentinel.

**Scope Hypothesis**: The new group is number 54 (the report counts 53); the suite is green at
`d15168276`; no current caller passes an out-of-set number. Confirm by
`grep -c 'common_test_info "Group'`, by the baseline run above (a suite red at baseline is held
baseline-unchanged, never dismissed), and by reading `skill-orchestrate/SKILL.md`'s drain-loop
paragraph. If a caller does pass one, keep the warning and name the caller in the summary.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - budget derivation, warning, invariant comment
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` - new pool-width group
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - `ntasks` definition

**Verification**:
- The suite exits 0 from the source store, and Case A fails when the derivation is temporarily
  reverted to `${#task_args[@]}`.
- `verify-touched.sh` (source-store form) over the three paths shows no new failure against the
  recorded baseline. Deployed-vs-source drift is deferred to Phase 3.

---

### Phase 2: Remedy-aware, bounded convergence guard [COMPLETED]

**Goal**: Remedy cycles and re-admit calls stop advancing the idle tally; the run still stops.

**Tasks**:
- [x] Implement Decision 2's classification in `convergence_guard_evaluate()` and Decision 3's
  streak counter (`//=`-initialised with the other state fields, bound computed from
  `batch_width`). Leave the `plan_cache` write guard's predicate untouched. *(completed: also corrected the --in-flight-tasks usage text, which claimed a single effect)*
- [x] Give the streak stop its own message: the count, each aux row's task and kind, and that a
  remedy carrier is probably not being written. Keep the idle message's attribution clause and
  cause list, adding that remedy cycles and re-admit calls are excluded from its count. *(completed)*
- [x] Replace the comment above the function with an INVARIANT block: the four classes, why
  this guard and the `plan_cache` guard differ, and the pinning test cases by name. *(completed)*
- [x] Group 40: invert Case F (counter unchanged; keep its `plan_cache`-not-written assertion)
  and Case I (no `convergence_guard` stop, `failed_tasks` still uncharged). Add cases: the
  streak bound fires with the remedy message; a zero-dispatch call carrying `--in-flight-tasks`
  leaves the tally unchanged; the same call without the flag increments it. *(deviation: altered — Case I's stop.message wording assertion replaced by a deferred-row assertion; also made Group 54 install its own collaborator stubs)*
- [x] State-machine doc: rewrite the `consecutive_no_dispatch_cycles` field description to the
  four classes, add the streak field beside it, and add one sentence to "Rolling Dispatch in
  Move 2/3": a re-admit call neither resizes the pool nor counts as an idle cycle. *(completed)*
- [x] `batch-orchestration-guardrails.md`: amend "Relationship to the existing convergence
  guard" to say which calls the guard counts, then run
  `bash .claude/scripts/generate-context-line-counts.sh --write` (not edited by this plan, so
  the deployed copy is a true read). *(deviation: altered — used the narrowed --write --only form on the one path)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's five declared paths covers the edit; the selector, run once over that whole set at plan time, returned 38 suite basenames and no sentinel.

**Scope Hypothesis**: `probe` is the only aux kind without a re-emission cap; aux rows do not
charge `cycle_counts`; the two terminal call sites are the function's only callers; the longest
designed chain is `MAX_BLOCKER_ESCALATIONS` blocker-research rows plus one plan-revision row.
Confirm by reading the aux-decision loop and `grep -n convergence_guard_evaluate`. If a longer
designed chain exists, raise the bound and record its derivation; the bound is not optional.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - guard classification, streak bound, messages, comment
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` - Group 40 Cases F and I inverted, three cases added
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - guard field description, rolling-dispatch sentence
- `agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md` - guard relationship paragraph
- `agent-system/extensions/core/index-entries.json` - regenerated `line_count` for the guardrails file

**Verification**:
- The suite exits 0 from the source store; Cases F and I fail against the pre-change predicate.
- `verify-touched.sh` (source-store form) over the five paths shows no new failure against the
  Phase 1 baseline. Deployed-vs-source drift is deferred to Phase 3.

---

### Phase 3: Redeploy and close [COMPLETED]

**Goal**: The deployed tree carries both fixes.

**Tasks**:
- [x] Run `bash .claude/scripts/deploy-headless.sh` from the repository root and read its
  `RESULT=` line; a not-landed result is a blocker. *(deviation: altered — run with --skip-verify per the dispatch's Batch Gate Deferral directive; RESULT=landed_verify_skipped)*
- [x] `cmp` the source and deployed copies of the script and of the test file. *(completed: script, test file and both docs byte-identical)*
- [x] Run `bash .claude/scripts/check-task-references.sh` and
  `bash .claude/scripts/check-record-versioning.sh`, each scoped to the touched source-store
  files, checking each exit status. *(completed: both exit 0 on each of the 5 files)*
- [x] Stage only this task's paths. The redeploy also carries the uncommitted
  `agent-system/extensions/sapience/settings-fragment.json` into the deployed settings; that
  edit is not this task's and is never staged. *(completed)*

**Timing**: 0.5 hours

**Depends on**: 1, 2

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration via `deploy-headless.sh`

**Verification**:
- Redeploy landed; both `cmp` checks are silent; both lints exit 0 on the touched files.
- `bash .claude/scripts/verify-touched.sh` over every path declared in Phases 1 and 2 shows no
  new failure against the Phase 1 baseline.
- The complete gate set is deferred to the orchestration close, not run independently here; a
  standalone run instead runs `bash .claude/scripts/verify-deploy.sh` directly.

## Testing & Validation

- [x] Regression: a narrowed positional call leaves `batch_cycle_budget` at full batch width. *(completed: Group 54 Cases A-C)*
- [x] Regression: an aux-only cycle does not increment `consecutive_no_dispatch_cycles`. *(completed: Group 40 Case F)*
- [x] A re-admit call with nothing to dispatch does not increment it; the control case does. *(completed: Group 40 Cases L and M)*
- [x] A remedy that never completes still ends the run, with a message naming the remedy rows. *(completed: Group 40 Case K)*
- [x] Each new or inverted assertion was observed failing against the pre-change code. *(completed: sandbox-SUT mutation runs, 7 of 13 and 11 of 36 failing)*
- [x] No task-number or draft-history wording in any file under `agent-system/**`. *(completed: both lints exit 0 on all 5 files)*

## Rollback/Contingency

Each phase is one commit over its declared paths; `git revert` of those commits followed by
`deploy-headless.sh` restores the prior engine. No state migration: the new counter is
`//=`-initialised and ignored by the prior code.
