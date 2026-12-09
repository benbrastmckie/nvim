# Implementation Summary: Task #789

- **Task**: 789 - Fix shared-pool budget narrowing and the remedy-blind convergence guard in `orchestrate-cycle-plan.sh`
- **Status**: [COMPLETED]
- **Started**: 2026-12-09T05:26:00Z
- **Completed**: 2026-12-09T06:35:00Z
- **Effort**: 1.2 hours
- **Dependencies**: None
- **Artifacts**: plans/01_cycle-budget-convergence-guard.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Both false-early-stop defects in `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh`
are fixed in the source store and redeployed. The shared work-cycle pool is now sized from the
session's registered batch (the persisted `.task_numbers`), so a narrowed rolling re-admit call
cannot shrink it; the convergence guard now classifies each call as progress, remedy, re-admit
or idle, so an aux-only remedy cycle and a zero-dispatch re-admit call no longer advance the idle
tally, while a second, bounded tally still ends a remedy that never completes. Each fix carries
an INVARIANT comment naming the regression cases that pin it, a runtime warning, and the doc
text describing it.

## What Changed

- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh`
  - Pool: `batch_cycle_budget = batch_width * per_task_max_cycles`, with `batch_width` read from
    the persisted `.task_numbers | length`. The write stays unconditional, so `--hard` is still
    re-derived on every call. An empty or unreadable persisted `.task_numbers` falls back to the
    positional count with a loud stderr WARNING instead of producing a zero pool.
  - New non-fatal stderr WARNING when a positional or `--in-flight-tasks` number is not in the
    registered batch; the pool is not widened for it.
  - `convergence_guard_evaluate()` rewritten around four classes (progress / remedy / re-admit /
    idle). New state field `remedy_cycles_since_dispatch`, `//=`-initialised; the run stops when
    it exceeds `(MAX_BLOCKER_ESCALATIONS + 1) * batch_width`. Both stops keep
    `stop_reason: convergence_guard`; the remedy stop has its own message (count, each aux row's
    task and kind, the carrier file probably not being written), and the idle message now states
    that remedy cycles and re-admit calls are excluded from its count. A one-line stderr note is
    emitted on every remedy cycle and every zero-dispatch re-admit call.
  - Two INVARIANT comment blocks (pool write; guard) with explicit "do not simplify/unify"
    warnings; the eligibility gate's duplicate wording reduced to a pointer; `--in-flight-tasks`
    usage text corrected (it claimed a single effect).
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh`
  - New Group 54 (13 assertions, Cases A-E): narrowed call keeps the pool at 15; the same call
    under `--hard` yields 39; 6 cycles spent batch-wide does not `MAX_CYCLES`-block the
    re-admitted candidate; an out-of-batch number warns and leaves the pool alone; an empty
    persisted `.task_numbers` is never a zero pool.
  - Group 40: Cases F and I inverted; Cases K (remedy bound, at and past it), L (re-admit call
    leaves both tallies unchanged) and M (same call without the flag is idle and stops) added.
    Group 40 is now 36 assertions.
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - `ntasks`
  defined as the registered batch width; the guard's field description rewritten to the four
  classes with the new field; a paragraph in "Rolling Dispatch in Move 2/3" stating a re-admit
  call neither resizes the pool nor counts as an idle cycle.
- `agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md` -
  "Relationship to the existing convergence guard" now says which calls the guard counts.
- `agent-system/extensions/core/index-entries.json` - `line_count` for the guardrails file,
  2532 to 2539.
- `.claude-extensions.json` - deploy ledger rewritten by the redeploy.

## Decisions

- Pool width comes from the persisted batch, not a conditional write: a conditional write would
  also freeze the `--hard` re-derivation.
- A remedy cycle leaves the idle tally unchanged rather than resetting it, and an idle cycle
  leaves the remedy streak unchanged; only a real dispatch resets either. Alternating idle and
  remedy cycles therefore still stop at 3 idle cycles.
- The remedy bound is not optional: the `probe` aux kind is confirm-then-clear with no
  re-emission cap, so the relaxed guard needs a replacement stop for a carrier never written.
- `--in-flight-tasks` admission semantics are untouched. Its presence additionally marks a call
  as a re-admit call for the guard, which is stated in the usage block and the architecture doc.
- Premise re-validation: every claim in the task description was re-checked against live code
  at `e948d8d1b` before editing and confirmed unchanged - the positional-count derivation and
  unconditional write, the comment's "2-task batch has 10 and a 3-task batch 15" wording, the
  `--in-flight-tasks` usage text, the dispatch-only guard predicate, the six-cause stop message,
  and source/deployed byte-identity (`cmp`). The measured "15 to 5, then 6/5" stop was
  reproduced exactly by running Group 54 against a sandbox copy of the script with the old
  derivation restored.

## Plan Deviations

- **Task 1.5** altered: Group 54 gained Case E for the zero-pool fallback added with the
  derivation; Case C uses the measured dependency-ordered shape (one in-flight sibling, one
  completed predecessor).
- **Task 2.4** altered: with no stop verdict there is no `stop.message`, so Case I's
  attribution-wording assertion became an assertion that the waiting candidate is deferred
  (Cases H and J still pin the attribution clause). Group 54 also installs its own collaborator
  stubs so it does not depend on what an earlier group left installed.
- **Task 2.6** altered: the line-count generator was run in its narrowed
  `--write --only <path>` form so a concurrent sibling's drift could not enter this commit.
- **Task 3.1** altered: `deploy-headless.sh` was run with `--skip-verify`
  (`RESULT=landed_verify_skipped`, exit 4) under the dispatch's Batch Gate Deferral directive,
  rather than letting its inline gate sweep run.

## Verification

- Build: N/A
- Tests: Passed
  - Baseline at `e948d8d1b`, source store: exit 0, 689 passed, 0 failed.
  - After Phase 1, source store: 702 passed, 0 failed. After Phase 2: exit 0, 715 passed,
    0 failed.
  - Each new or inverted assertion observed failing against the pre-change logic, by mutating
    only the suite's sandbox copy of the script: Group 54 with the positional-count derivation,
    7 of 13 fail (Cases A, B, C, D), including the literal
    `MAX_CYCLES reached (6/5 shared batch work cycles for this run)` block; Group 40 with the
    remedy and re-admit classes disabled inside the guard, 11 of 36 fail (Cases F, I, K, L).
  - `verify-touched.sh` over the touched paths: Phase 1, 30 suites, 30 passed; Phase 2,
    38 suites, 38 passed; Phase 3 against the redeployed tree, 38 suites, 38 passed, 0 NEW,
    0 owed. Phases 1 and 2 ran before the redeploy and so executed the previously deployed
    suite; only the Phase 3 run exercises the new code through that path.
  - `check-task-references.sh` and `check-record-versioning.sh`: exit 0 on each of the five
    touched source-store files.
- Phase 3 declares `Verification Tier: full`. It was discharged against the scoped tier above;
  the complete gate set (`verify-deploy.sh`) was deferred to the once-per-invocation batch-level
  stage and not run independently in this dispatch.
- Files verified: Yes (`cmp` silent for the script, the test file and both docs, source vs.
  deployed)

## Impacts

- A rolling `/orchestrate` batch keeps its full cycle pool for the life of the session; the
  "MAX_CYCLES reached" stop with tasks still undispatched no longer follows a re-admit call.
- A blocker-research then plan-revision chain gets the cycles its own withhold reserves for it;
  a stuck remedy still stops, with a message that points at the missing carrier.
- The multi-state file gains one field, `remedy_cycles_since_dispatch`. No migration: it is
  `//=`-initialised and ignored by the prior engine.
- Only this repository's deployed tree was regenerated. Other consumer repositories carry the
  prior engine until they redeploy.
- The redeploy also carried the pre-existing uncommitted
  `agent-system/extensions/sapience/settings-fragment.json` edit into the deployed settings;
  that edit is not this task's and was not staged.

## Follow-ups

- `skills/skill-orchestrate/SKILL.md`'s drain-loop paragraph says `--in-flight-tasks` "only
  feeds the V5 contention manifest". That is true of admission and incomplete as a description
  now that the flag also marks a re-admit call for the guard. The file is outside this task's
  declared scope and under an eager-load size ceiling, so it was left unedited.
- The in-session plan-cache replay check runs before the pool write and is keyed on
  `dispatch_seq_counter` and `--force-phases` only, not on the positional task set. A second
  call in one session with a different positional set and no intervening postflight would
  replay the first call's plan verbatim. The drain loop always runs a postflight (which clears
  the cache) before a re-admit call, so this is not reachable there; it is untested.
- No mechanism turns a recurring `/orchestrate` conclusion channel (b) record into an open
  task, which is how this defect was logged twice before being fixed. Out of scope here by the
  task's own description.
- A foreign commit, `b15e99da9` (task 790 creation, touching only `specs/790_*/`,
  `specs/TODO.md` and `specs/state.json`), landed on the shared tree during this dispatch. It
  does not overlap this task's paths.

## References

- specs/789_orchestrate_cycle_budget_and_convergence_guard/plans/01_cycle-budget-convergence-guard.md
- specs/789_orchestrate_cycle_budget_and_convergence_guard/reports/01_cycle-budget-convergence-guard.md
- specs/789_orchestrate_cycle_budget_and_convergence_guard/progress/phase-1-progress.json, phase-2-progress.json, phase-3-progress.json
- agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh ("INVARIANT: the shared work-cycle pool"; "Convergence guard" INVARIANT block)
- agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh (Group 40 Cases F, I, K, L, M; Group 54)
- agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md ("MAX_CYCLES Enforcement"; "Rolling Dispatch in Move 2/3"; "Loop-Owned Runtime State")
