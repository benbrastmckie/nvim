# Research Report: Task #574

**Task**: 574 - Name shared pool semantics in cycle budget docs
**Started**: 2026-11-27T00:00:00Z
**Completed**: 2026-11-27T00:00:00Z
**Effort**: documentation correction, no behavior change
**Dependencies**: None (territory contention with tasks 514/519/520/565/613 on shared files, no dependency edge filed — matches this backlog's existing non-exclusion convention; re-check at admission time)
**Sources/Inputs**: direct read of `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh`; grep across `agent-system/extensions/core/{docs,commands,context,scripts}`; `scripts/lib/suite-selection-lib.sh`; originating issue entry `iss_1794090304994_akHoH2` in `specs/archive/420_warn_plan_size_exceeds_cycle_budget/issues.jsonl`
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The implemented mechanism is confirmed exactly as the dispatch description states: a shared,
  batch-wide pool (`batch_cycle_budget = ntasks * per_task_max_cycles`, no clamp) that the
  eligibility gate tests against the SUM of every batched task's `cycle_counts`. There is no
  `min(..., 25)` anywhere in `orchestrate-cycle-plan.sh`.
- Five sites state the unimplemented clamped formula `MAX_CYCLES_MT = min(task_count * 5, 25)`
  verbatim: `docs/guides/user-guide.md`, `docs/architecture/orchestrate-state-machine.md` (MT
  Exit Conditions section — which contradicts that same file's own correct MAX_CYCLES
  Enforcement section a few hundred lines earlier), `context/patterns/task-lock.md`,
  `scripts/task-lock.sh`, `scripts/reap-session-runtime-files.sh`.
- Per-task framing of what is actually a pool stop appears in the state-transition table row
  (`cycle_count >= MAX_CYCLES`), the "On cycle limit" prose ("Task {N} reached MAX_CYCLES
  limit"), `docs/guides/user-guide.md`'s Cycle Budgets subsection ("the task is left
  `[PARTIAL]`"), and `commands/orchestrate.md`'s MAX_CYCLES Reached termination-list entry.
- The `MAX_TASKS bounds the pool by construction` comment in `orchestrate-cycle-plan.sh` is
  TRUE but uncited: `MAX_TASKS=8` is enforced upstream in `commands/orchestrate.md` (contract:
  `orchestrate-state-machine.md`'s own `### Batch Size Cap (MAX_TASKS)` section), before
  `task_args` ever reaches `orchestrate-cycle-plan.sh`. Recommend citing it, not deleting it.
- Naming spread is real and asymmetric: `MAX_CYCLES` appears in 7 files, `MAX_CYCLES_MT` in 5,
  while the code's own names `BATCH_CYCLE_BUDGET`/`PER_TASK_CYCLES` (used in the one section that
  already gets this right) appear in only 1 file each — i.e. the correct section introduced
  clearer names that were never propagated outward.
- `suite_selection_select` on the full touched-path set returns the `__FULL_SWEEP__` sentinel
  (triggered by the unmappable markdown doc paths) unioned with ~60 named suites, including
  `test-orchestrate-cycle-plan.sh`, `test-task-lock-reap.sh`, `test-task-lock-liveness.sh`,
  `test-task-lock-queue.sh`, `test-session-registry.sh`, and `test-session-runtime-files.sh`.
  None of the doc-referencing tests found (`test-handoff-reader-parity.sh`,
  `test-lint-postflight-boundary.sh`, `test-orchestrate-build-dispatch.sh`,
  `test-resume-scan-nonconformance.sh`, `test-routing-resolution.sh`,
  `test-stall-reprompt-wiring.sh`, `test-session-runtime-files.sh`) pin the literal clamped
  formula or per-task stop phrasing as asserted text, so the corrections are not expected to
  break any doc-sync pin — but a full `run-all.sh` pass (forced by the sentinel) is the only way
  to confirm that mechanically rather than by assertion.

## Context & Scope

This is a documentation-and-contract correction only (explicitly non-goal: no change to how the
budget is computed, clamped, charged, or enforced). The task originates from
`iss_1794090304994_akHoH2` (task 420's research phase), which flagged that the dispatch
description for a different task had attributed a single-task "N cycles left" framing to what is
actually a shared pool, and warned that "a plan/implement phase that naively implements a
per-task subtraction instead of reading the pool would silently disagree with the mechanism that
actually enforces MAX_CYCLES." This task's job is to eliminate that disagreement at its source:
the architecture doc, the user guide, the command reference, and the script header comments
that describe the budget to a future reader (human or agent) before that reader ever looks at
`orchestrate-cycle-plan.sh` itself.

The edit target is the source store (`agent-system/extensions/core/**`), resolved via
`.extensions.core.source_dir` in `.claude-extensions.json`; the deployed `.claude/` tree is
regenerated from it and must not be hand-edited. A redeploy via `deploy-headless.sh` is required
after the prose edit, per the dispatch description.

## Findings

### Codebase Patterns

**Re-derived mechanism (VERIFY item 1), quoted from `scripts/orchestrate-cycle-plan.sh`:**

```bash
per_task_max_cycles=5
[ "$hard_mode" = "true" ] && per_task_max_cycles=13
...
batch_cycle_budget=$(( ${#task_args[@]} * per_task_max_cycles ))
mt_set --argjson b "$batch_cycle_budget" '.batch_cycle_budget = $b'
```

and the eligibility-gate / advisory reads, both against the pool, never a per-task slice:

```bash
_pool_used=$(mt_get '[.cycle_counts[]? // 0] | add // 0')
_pool_budget=$(mt_get '.batch_cycle_budget // 0')
if [ "$_pool_used" -ge "$_pool_budget" ]; then ...
```

```bash
adv_pool_used=$(mt_get '[.cycle_counts[]? // 0] | add // 0')
adv_pool_budget=$(mt_get '.batch_cycle_budget // 0')
```

There is no `min(`, no `25`, and no per-task-isolated comparison anywhere in this script. Each
batched task's own `cycle_counts[t]` is incremented independently at dispatch-completion time
(`.cycle_counts[$t] = $v`), but the GATE sums across all tasks before comparing — exactly the
"charge is per-task, the gate is pooled" split the file's own comment states at the top of the
budget block (line ~587-590).

**Confirmed self-contradiction inside `orchestrate-state-machine.md` itself**: the "MAX_CYCLES
Enforcement" section (correct) gives
`BATCH_CYCLE_BUDGET=$(( ntasks * PER_TASK_CYCLES ))` with no clamp and explicitly narrates the
pool semantics ("A task may therefore spend more cycles than its own `PER_TASK_CYCLES`
contribution when a sibling needs fewer"). The later "MT Exit Conditions" section (incorrect)
states `MAX_CYCLES_MT = min(task_count * 5, 25)` as a bare fact with no caveat — two sections of
the same file giving two different formulas for the same quantity.

**`MAX_TASKS` — where the batch-width cap actually lives** (requested by the description before
repeating or deleting the "bounds the pool by construction" claim): `commands/orchestrate.md`
enforces `MAX_TASKS=8` and truncates `validated_tasks` to the first 8 *before* dispatch, citing
`orchestrate-state-machine.md`'s own `### Batch Size Cap (MAX_TASKS)` section (`MAX_TASKS=8`,
same truncation code, reproduced verbatim). So the claim is true and should be kept with a
citation to that section, not deleted — `orchestrate-cycle-plan.sh` never itself enforces a
batch-width cap; it inherits an already-truncated `task_args`.

**Five sites stating the unimplemented clamped formula** (dispatch's enumerated set, confirmed
verbatim):
1. `docs/guides/user-guide.md:502` — `` `MAX_CYCLES_MT = min(task_count * 5, 25)` ``
2. `docs/architecture/orchestrate-state-machine.md:1109` — same, inside "MT Exit Conditions"
3. `context/patterns/task-lock.md:1287` — `` `MAX_CYCLES_MT = min(task_count * 5, 25)` `` cycles
4. `scripts/task-lock.sh:321` — `# MAX_CYCLES_MT = min(task_count * 5, 25) cycles)` (comment only)
5. `scripts/reap-session-runtime-files.sh:48` — `# MAX_CYCLES_MT = min(task_count * 5, 25) cycles` (comment only)

There is also a sixth occurrence of the formula, same file as #2, at
`docs/architecture/orchestrate-state-machine.md:1482` (the MT state-field glossary: `` `max_cycles` (`min(task_count * 5, 25)`) ``) — not separately named by the dispatch description but the
same claim, same file, and in scope under point (2) of THE ASK.

**Per-task framing of the pool stop** (dispatch's two named sites, confirmed verbatim, plus one
more found in the same sweep):
- `docs/architecture/orchestrate-state-machine.md:34` (state table): `` `cycle_count >= MAX_CYCLES` `` — single counter against single bound.
- `docs/architecture/orchestrate-state-machine.md:246`: `"Task {N} reached MAX_CYCLES limit. Run /orchestrate {N} again to continue..."`
- `docs/guides/user-guide.md:509`: `"the task is left [PARTIAL]"` with no pool attribution.
- `commands/orchestrate.md:358`: `` **MAX_CYCLES Reached**: report status, provide `/orchestrate {N}` resume instruction `` — silent on pool attribution (lower severity than the three above since it names no false single-counter formula, but still omits the pool framing the rest of the ask requires naming "wherever... the stop condition is described").

**Additional residue found during this research, not separately enumerated by the dispatch but
within the scope of asks (1) and (3)** — recommended for the plan phase to fold in rather than
treat as new scope:
- `docs/architecture/orchestrate-state-machine.md:1113-1114` ("MT Exit Conditions" section,
  immediately after the clamped-formula line): *"The shared `MAX_CYCLES_MT` counter still
  increments once per wave cycle regardless of any individual task's infra verdict..."* — this
  describes a single incrementing counter. The implementation has no such counter: it is a
  per-task map (`cycle_counts[t]`) summed at gate-check time, never incremented as one shared
  integer. This is the same per-task/pool conflation as the MEASURED RESIDUE's shape (1), just
  inverted (a map misdescribed as a scalar counter, rather than a scalar misdescribed as
  per-task).
- `docs/architecture/batch-admit-schema.md:488` names `` `MAX_CYCLES_MT` `` in passing (no
  formula, no per-task claim) — a candidate for point (3)'s naming ruling if the plan reduces the
  name set, but carries no factual error on its own and is not required reading to fix the other
  five sites.
- `orchestrate-cycle-plan.sh:718`'s own comment ("MAX_TASKS bounds the pool by construction")
  could cite `commands/orchestrate.md`'s MAX_TASKS Guard / `orchestrate-state-machine.md`'s Batch
  Size Cap section by name, closing the "establish where, if anywhere" instruction with a
  pointer rather than leaving the claim bare. This is a comment-only edit in a file otherwise
  out of the description's five-named-comment-file list; flagging for the plan to decide whether
  it is in scope (the description's edit target is the whole source store, so it is reachable,
  but VERIFY (3) only names `task-lock.sh` and `reap-session-runtime-files.sh` as
  comment-in-scope files — the plan should rule explicitly on whether to include this one).

**`--hard` multiplier framing** (ask point 4): two sites frame the `--hard` cycle count as a
multiplier applied to a single finished number rather than a per-task input to the pool sum:
- `docs/architecture/orchestrate-state-machine.md:230`: `` the bound (`MAX_CYCLES` base, `MAX_CYCLES`×2.6≈13 under `--hard`) ``
- `docs/guides/user-guide.md:503`: `` the budget is multiplied roughly 2.6x (`MAX_CYCLES` x 2.6 ~= 13 for a single task) ``

Both are numerically consistent with the code (5 × 2.6 = 13) for the single-task reduction, so
neither is factually wrong in isolation, but both risk being read as "take the finished budget
and multiply it by 2.6" rather than "`per_task_max_cycles` is 13 under `--hard`, and the pool sums
that per-task value across however many tasks are batched." The ask's point (4) wants the latter
framing stated directly (`per_task_max_cycles=13`, applied per contributing task before the pool
is summed) rather than the multiplier phrasing, even though the two are arithmetically
equivalent for `ntasks=1`.

### Naming Spread (ask point 3)

Grep counts across `docs/`, `commands/`, `context/` in the source store:
- `MAX_CYCLES` (word-bounded): 7 files — `orchestrate-state-machine.md`, `user-guide.md`,
  `handoff-schema.md`, `orchestrate.md`, `infra-failure-discrimination.md`,
  `batch-orchestration-guardrails.md`, `orchestrator-runtime-files.md`
- `MAX_CYCLES_MT`: 5 files — `orchestrate-state-machine.md`, `handoff-schema.md`,
  `user-guide.md`, `batch-admit-schema.md`, `task-lock.md`
- `BATCH_CYCLE_BUDGET`: 1 file — `orchestrate-state-machine.md` only
- `PER_TASK_CYCLES`: 1 file — `orchestrate-state-machine.md` only

The code's own variables are `per_task_max_cycles` / `batch_cycle_budget` (lowercase,
`orchestrate-cycle-plan.sh`); the doc-only uppercase `PER_TASK_CYCLES` / `BATCH_CYCLE_BUDGET`
pair introduced in the one correct section was never propagated to the other sites, which kept
using the older `MAX_CYCLES` / `MAX_CYCLES_MT` pair that predates the pool model. This is a
contributing cause of the misreading exactly as the description states: a reader who only sees
`MAX_CYCLES` (singular, no MT suffix) in the state table or the termination list has no textual
cue that a pool, not a counter, is meant.

`docs/architecture/handoff-schema.md`'s single `MAX_CYCLES / MAX_CYCLES_MT caps` mention is
explicitly OUT OF SCOPE per the dispatch description ("left to the naming ruling in point (3) and
is not declared by this record") — confirmed present at line 472, not touched by this research
and not recommended for editing under this task.

### External Resources

Not applicable — this is a closed-corpus documentation-consistency task with no external
dependency; no web research was needed or performed.

## Recommendations

1. **Pool-stop framing (ask 1)**: at every site enumerated above under "Per-task framing," name
   the bound as the batch-wide pool and the tested quantity as the sum of `cycle_counts`
   explicitly, while preserving the batch-of-one reduction as a stated special case (the existing
   MAX_CYCLES Enforcement section already models the right phrasing: keep its "single-task
   invocation is simply the batch-of-one special case" sentence as the template for the other
   sites' wording).
2. **Clamp removal (ask 2)**: remove `min(..., 25)` from all six confirmed occurrences (the five
   named plus the sixth glossary occurrence in the same file) and replace with the unclamped
   `ntasks * per_task_max_cycles` statement. Do not add a 25-cap to the code — the description is
   explicit that this task changes no behavior, and the two comment-only script sites
   (`task-lock.sh`, `reap-session-runtime-files.sh`) should get the corrected formula in their
   *comments* without touching the hardcoded `240`-minute threshold values those comments
   justify (the real worst case under `--hard` with `MAX_TASKS=8` is `8 * 13 = 104` cycles, still
   comfortably inside the existing 240-minute reap window — the threshold itself needs no
   change, only the comment's justification arithmetic).
3. **Naming ruling (ask 3)**: either (a) standardize on `PER_TASK_CYCLES` / `BATCH_CYCLE_BUDGET`
   (the names the one already-correct section uses, closest to the code's own
   `per_task_max_cycles` / `batch_cycle_budget`) across all sites, retiring `MAX_CYCLES_MT` and
   reserving `MAX_CYCLES` only for the single-task default-mode scalar it already describes
   correctly elsewhere (e.g. the loop guard schema's `max_cycles` field, which is a genuinely
   different, non-MT field shape — see Findings above), or (b) keep both name pairs but add one
   explicit synonym-table sentence (in `orchestrate-state-machine.md`'s MAX_CYCLES Enforcement
   section, which already anchors the correct model) stating which names denote which quantity.
   Recommend (a) given the asymmetric grep counts above — the correct names are already in the
   corpus and under-used, not absent.
4. **`--hard` multiplier (ask 4)**: restate both sites as `per_task_max_cycles=13` applied before
   the sum, dropping the "×2.6" framing (or keeping it only as a parenthetical sanity-check
   figure, not the primary statement).
5. **`MAX_TASKS` citation**: when editing `orchestrate-state-machine.md`'s MT Exit Conditions
   section anyway (for items 2-4 above), the plan should decide whether to also add the
   `commands/orchestrate.md` MAX_TASKS-Guard citation to `orchestrate-cycle-plan.sh:718`'s
   comment in the same pass — low cost, directly closes the description's own "establish where...
   before repeating that claim" instruction, and is comment-only.
6. Leave `docs/architecture/handoff-schema.md` (out of scope, explicit) and
   `context/contracts/phase-closure.md` (different budget, explicit) untouched, and leave
   `docs/architecture/batch-admit-schema.md`'s passing `MAX_CYCLES_MT` mention untouched unless
   the plan adopts naming option (a) above, in which case it is one more mechanical rename site.

## Decisions

- Confirmed via direct code read (not asserted from the dispatch description) that the
  implemented mechanism is an unclamped, per-task-contributing shared pool, matching the
  description's claim exactly — no correction to the description's own technical claim was
  needed.
- Confirmed the `MAX_TASKS` batch-width cap exists and is enforced upstream
  (`commands/orchestrate.md`), resolving the description's open question in favor of **keep and
  cite**, not delete, the `orchestrate-cycle-plan.sh:718` comment's "bounds the pool by
  construction" claim.
- Treated `docs/architecture/orchestrate-state-machine.md:1113-1114`'s "shared counter increments
  once per wave cycle" line and `batch-admit-schema.md`'s passing mention as in-scope-but-not-
  separately-dispatched findings for the plan phase to fold into the same edit pass, rather than
  spawning a new task, since both sit inside files/sections this task already touches for other
  reasons.

## Risks & Mitigations

- **Risk**: `docs/architecture/orchestrate-state-machine.md` is contended by five other open
  records (territory section of the dispatch) with no dependency edge filed. **Mitigation**: this
  task's edits are confined to the state-transition table row, the "On cycle limit" prose, the MT
  Exit Conditions section, and the two multiplier-framing lines — distinct sections from what the
  other five records are understood to touch, matching the existing non-exclusion convention
  (batch rather than exclude if co-admitted; re-check at admission time).
- **Risk**: editing `scripts/task-lock.sh` and `scripts/reap-session-runtime-files.sh` could
  accidentally touch executable lines instead of comments. **Mitigation**: both confirmed
  occurrences (line 321 and line 48 respectively) are inside `#`-prefixed comment blocks that
  justify an already-hardcoded `240`-minute default; the plan/implement phase should diff-review
  that only comment lines changed, per VERIFY (3)'s explicit stop-and-report instruction if not.
- **Risk**: a full `run-all.sh` sweep (forced by the `__FULL_SWEEP__` sentinel for the unmappable
  markdown paths) is costly. **Mitigation**: the narrow suite set
  (`test-orchestrate-cycle-plan.sh`, `test-task-lock-reap.sh`, `test-task-lock-liveness.sh`,
  `test-task-lock-queue.sh`, `test-session-registry.sh`, `test-session-runtime-files.sh`) is a
  reasonable first pass if a full sweep is deferred, since none of the touched files change
  executable behavior; a full sweep remains the authoritative check before closing the task per
  the "HONESTY CONSTRAINT" `suite-selection-lib.sh` itself documents (a selected subset is not
  proof doc-sync pins hold).

## Context Extension Recommendations

- **Topic**: canonical cycle-budget variable names.
- **Gap**: no single context file states the authoritative name pair for the shared pool
  quantity (`per_task_max_cycles`/`batch_cycle_budget` in code vs. the doc corpus's
  `MAX_CYCLES`/`MAX_CYCLES_MT`/`PER_TASK_CYCLES`/`BATCH_CYCLE_BUDGET` spread documented above).
  `orchestrate-state-machine.md`'s MAX_CYCLES Enforcement section is the closest candidate but is
  not labeled as the canonical glossary.
- **Recommendation**: once the plan phase settles the naming ruling (ask 3), consider adding a
  short "Canonical Names" callout at the top of the MAX_CYCLES Enforcement section stating the
  one name pair and that other historical names (if kept) are synonyms — this would have
  prevented the five-site drift this task corrects and gives future edits one place to check
  before introducing a new name.

## Appendix

### Search queries / commands used

```
jq -r '.extensions.core.source_dir' .claude-extensions.json
grep -n "per_task_max_cycles\|batch_cycle_budget\|BATCH_CYCLE_BUDGET\|PER_TASK_CYCLES\|MAX_CYCLES\|cycle_counts" scripts/orchestrate-cycle-plan.sh
grep -n "min(task_count \* 5, 25)\|MAX_CYCLES_MT" docs/guides/user-guide.md docs/architecture/orchestrate-state-machine.md context/patterns/task-lock.md scripts/task-lock.sh scripts/reap-session-runtime-files.sh commands/orchestrate.md
grep -rln "MAX_CYCLES_MT" / "BATCH_CYCLE_BUDGET" / "PER_TASK_CYCLES" / "\bMAX_CYCLES\b" docs/ commands/ context/
grep -rn "MAX_TASKS" . (excluding tests/)
suite_selection_select scripts/task-lock.sh scripts/reap-session-runtime-files.sh scripts/orchestrate-cycle-plan.sh docs/architecture/orchestrate-state-machine.md docs/guides/user-guide.md commands/orchestrate.md context/patterns/task-lock.md
```

### References

- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` (lines ~587-592, ~715-722,
  ~1790-1815, ~2660-2672, ~3191-3195)
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` (lines 34, 198-250,
  827-839, 1075-1120, 1482)
- `agent-system/extensions/core/docs/guides/user-guide.md` (lines 498-511)
- `agent-system/extensions/core/commands/orchestrate.md` (lines 251-259, 358)
- `agent-system/extensions/core/context/patterns/task-lock.md` (lines ~1278-1292)
- `agent-system/extensions/core/scripts/task-lock.sh` (lines ~315-326)
- `agent-system/extensions/core/scripts/reap-session-runtime-files.sh` (lines 42-52)
- `agent-system/extensions/core/docs/architecture/batch-admit-schema.md` (line 488)
- `agent-system/extensions/core/docs/architecture/handoff-schema.md` (line 472 — out of scope)
- Originating entry: `iss_1794090304994_akHoH2`,
  `specs/archive/420_warn_plan_size_exceeds_cycle_budget/issues.jsonl`
