# Implementation Summary: Task #574

- **Task**: 574 - Name shared pool semantics in cycle budget docs
- **Status**: [COMPLETED]
- **Started**: 2026-11-27T21:09:00Z
- **Completed**: 2026-11-28T02:24:00Z
- **Effort**: ~3 hours
- **Dependencies**: None
- **Artifacts**: plans/01_shared-pool-cycle-budget-docs.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Corrected the cycle-budget contract prose across six source-store files (plus the
`index-entries.json` line-count entry they moved) so the documentation states what
`orchestrate-cycle-plan.sh` actually implements: an unclamped, batch-wide shared cycle pool
(`ntasks * per_task_max_cycles`) whose eligibility gate tests the SUM of every batched task's
`cycle_counts`, never a single task's own count against its own slice. Three defects were fixed
together: a per-task framing of what is a pool stop, a `min(task_count * 5, 25)` formula the
code does not implement (six occurrences), and a four-name spread (`MAX_CYCLES`,
`MAX_CYCLES_MT`, `BATCH_CYCLE_BUDGET`, `PER_TASK_CYCLES`) that was a contributing cause of the
misreading. No behavior changed anywhere.

## Carried-Figure Re-Derivation (VERIFY (1))

Re-derived live from `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` rather than
asserted from the task description:

- **Implemented formula**: `per_task_max_cycles=5` (base), `[ "$hard_mode" = "true" ] &&
  per_task_max_cycles=13` (under `--hard`), `batch_cycle_budget=$(( ${#task_args[@]} *
  per_task_max_cycles ))`. No `min(` and no `25` anywhere in the script.
- **Gate expression**: `_pool_used=$(mt_get '[.cycle_counts[]? // 0] | add // 0')` compared with
  `_pool_budget=$(mt_get '.batch_cycle_budget // 0')` via `if [ "$_pool_used" -ge
  "$_pool_budget" ]`. The plan-size advisory mirrors it.
- **Charge site**: `cycle_counts[$t]` is incremented per task, once, at the point a dispatch row
  is actually built for that task this cycle (`task_new_cycle_count=$(mt_get --arg t "$t"
  '((.cycle_counts[$t] // 0) + 1)')`) -- **not** when an already-charged dispatch is merely
  replayed (`_pd_replay = true` skips the increment and reuses the prior charge). There is no
  single shared scalar counter anywhere in the script.
- **Batch-width cap**: `MAX_TASKS=8`, enforced in `commands/orchestrate.md`'s MAX_TASKS Guard
  against the contract in `orchestrate-state-machine.md`'s `### Batch Size Cap (MAX_TASKS)`
  section. `orchestrate-cycle-plan.sh` itself enforces no width cap -- it inherits an
  already-truncated task list. The comment there claiming "MAX_TASKS bounds the pool by
  construction" is therefore accurate and was kept, with the citation added to the new Canonical
  Names block instead of to that comment (which sits in a concurrently-dispatched sibling task's
  declared file scope this cycle).

## What Changed

- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` -- added a
  Canonical Names block at the top of `## MAX_CYCLES Enforcement`; corrected the state-table
  cycle-limit row, the per-run-budget/`--hard` prose, the "On cycle limit" prose, the MT Exit
  Conditions clamped formula and shared-counter sentence, and the MT state-field glossary line.
- `agent-system/extensions/core/docs/guides/user-guide.md` -- Cycle Budgets subsection: unclamped
  pool formula, `--hard` per-task value, pool attribution on reaching the cap.
- `agent-system/extensions/core/commands/orchestrate.md` -- MAX_CYCLES Reached termination entry:
  pool attribution, citation to the canonical-names section.
- `agent-system/extensions/core/context/patterns/task-lock.md` -- unclamped pool formula in the
  lock-window justification.
- `agent-system/extensions/core/scripts/task-lock.sh` -- header comment only: corrected formula
  in the threshold justification; no executable line, no threshold value changed.
- `agent-system/extensions/core/scripts/reap-session-runtime-files.sh` -- header comment only:
  same.
- `agent-system/extensions/core/index-entries.json` -- `patterns/task-lock.md`'s `line_count`
  entry reconciled (1842 -> 1844) by the redeploy's auto-repair, as the comment edit above moved
  the file's actual line count.

## Decisions

- **Naming**: `PER_TASK_CYCLES` (code: `per_task_max_cycles`) and `BATCH_CYCLE_BUDGET` (code:
  `batch_cycle_budget`) are canonical; `MAX_CYCLES` and `MAX_CYCLES_MT` are kept as historical
  synonyms for the pool bound (never for the per-task contribution), declared once in the new
  Canonical Names block rather than renamed corpus-wide -- a corpus-wide rename would have
  reached `docs/architecture/handoff-schema.md` (declared out of scope) and three further files
  carrying no factual error.
- Kept the literal quoted orchestrator-report string ("Task {N} reached MAX_CYCLES limit...")
  unchanged in `orchestrate-state-machine.md` -- it is the actual code-emitted message, not a
  misstatement to correct; the surrounding prose now attributes the exhaustion to the pool.
- Stated the `--hard` worst case (`MAX_TASKS=8 * PER_TASK_CYCLES=13 = 104` cycles) in the two
  script header comments and `task-lock.md`, replacing the clamped-formula arithmetic those
  comments previously appealed to; the `240`-minute threshold values themselves are unchanged.

## Plan Deviations

- **Task 4.4** (redeploy RESULT check) altered: `deploy-headless.sh` reports
  `RESULT=landed_verify_red` on two consecutive runs, from two findings confirmed unrelated to
  this task -- see Phase 4's `#### Reasoned Exclusions` in the plan for full evidence. (1) A
  task-reference-lint finding in an untracked, pre-existing stray file at the repository root
  (`/home/benjamin/.config/nvim/.return-meta.json`, mtime 2026-11-26, content a completed
  meta-builder-agent report for unrelated tasks), outside `agent-system/**` and outside this
  task's territory to remove. (2) `gate24` (`lint-dead-command-recommendations.sh`) hit its
  internal 30s timeout under this cycle's concurrent multi-task load, self-flagged by the tool as
  load-correlated; confirmed clean (99 pre-existing, unrelated violations, no timeout) when run
  standalone outside the ceiling. The deploy itself landed; this task's own touched files were
  independently confirmed clean. Flagged to the orchestrating session for out-of-task cleanup.

## Verification

- Build: N/A (documentation/comment-only change)
- Tests: Passed -- `verify-touched.sh` run per-phase and once over the complete touched set
  (7 paths): 0 NEW failures throughout. The one recurring failure
  (`test-verify-deploy-context-budget.sh`) is a pre-existing, self-testing EXPECTED case, not a
  regression. One transient flake (`test-stall-reprompt-wiring.sh`, once, under concurrent load)
  did not reproduce on re-run or standalone (20/20).
- Files verified: Yes -- all six source files plus `index-entries.json` confirmed present and
  correct; `scripts/orchestrate-cycle-plan.sh` appears in no hunk of this task's diff; every
  changed line in both `.sh` files begins with `#`.
- Residue sweep (VERIFY (2)): `min(task_count` and `cycle_count >= MAX_CYCLES` return zero hits
  anywhere in the source store. `reached MAX_CYCLES limit` returns exactly one hit (the kept
  literal orchestrator message, a deliberate exemption). `, 25)` returns zero cycle-budget-related
  hits. `2.6` returns only the two deliberate parenthetical sanity figures this plan's own tasks
  requested, plus unrelated hits elsewhere in the corpus.
- No behavior changed (VERIFY (3)): confirmed via `git show --stat` on this task's three edit
  commits -- exactly six source files plus `index-entries.json`; no executable line in either
  `.sh` file changed.
- Suite selection (VERIFY (4)): named per-phase via `verify-touched.sh`'s own resolution summary
  (Phase 1: 7 suites; Phase 2: 6 SELECT + 101 OWED fallback; Phase 3: 55 suites; Phase 4 full
  set: 63 SELECT + 101 OWED fallback) -- not asserted, run and quoted from the tool's own output.

## Impacts

- A reader of `orchestrate-state-machine.md`, `user-guide.md`, or `commands/orchestrate.md` will
  now correctly understand that the cycle budget is a batch-wide pool, not a per-task slice, and
  will find one authoritative statement of the canonical names rather than four unreconciled
  ones.
- `task-lock.md`, `task-lock.sh`, and `reap-session-runtime-files.sh`'s lock/reap-window
  justifications now cite the real worst-case arithmetic (104 cycles) instead of an unimplemented
  clamp, with no change to the actual threshold values they justify.

## Follow-ups

- The stray root-level `/home/benjamin/.config/nvim/.return-meta.json` (completed
  meta-builder-agent report for unrelated tasks, mtime 2026-11-26) should be cleaned up or
  relocated by a future dispatch -- it is outside this task's scope/territory and currently
  causes `check-task-references.sh` (and therefore `deploy-headless.sh`'s fast-gate battery) to
  report a finding unrelated to any task's actual work.
- `gate24` (`lint-dead-command-recommendations.sh`)'s 30s timeout under concurrent multi-task
  load may warrant a longer timeout or a serialized slot in `verify-deploy.sh`'s fast-gate
  battery, independent of this task.

## References

- Plan: specs/574_name_shared_pool_semantics_in_cycle_budget_docs/plans/01_shared-pool-cycle-budget-docs.md
- Report: specs/574_name_shared_pool_semantics_in_cycle_budget_docs/reports/01_shared_pool_cycle_budget_docs.md
- Origin citation: task 420, entry iss_1794090304994_akHoH2 in
  specs/archive/420_warn_plan_size_exceeds_cycle_budget/issues.jsonl
