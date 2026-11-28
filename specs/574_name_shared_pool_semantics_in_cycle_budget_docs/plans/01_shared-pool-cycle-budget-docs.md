# Implementation Plan: Task #574

- **Task**: 574 - Name shared pool semantics in cycle budget docs
- **Status**: [IMPLEMENTING]
- **Effort**: 3 hours
- **Dependencies**: None (territory contention with concurrent tasks 514/519/520/613 — see Risks)
- **Research Inputs**: specs/574_name_shared_pool_semantics_in_cycle_budget_docs/reports/01_shared_pool_cycle_budget_docs.md
- **Artifacts**: plans/01_shared-pool-cycle-budget-docs.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `3623fc2464828ecfceb4d910dc28f87e57b6077e`

## Overview

Correct the cycle-budget contract prose across six source-store files so it states what
`orchestrate-cycle-plan.sh` actually implements: an unclamped, batch-wide shared pool
(`ntasks * per_task_max_cycles`) whose eligibility gate tests the SUM of every batched task's
`cycle_counts`, never a single task's own count against its own slice. Three defects are fixed
together — a per-task framing of what is a pool stop, a `min(task_count * 5, 25)` formula the
code does not implement (six occurrences), and a four-name spread (`MAX_CYCLES`,
`MAX_CYCLES_MT`, `BATCH_CYCLE_BUDGET`, `PER_TASK_CYCLES`) that is a contributing cause of the
misreading. Definition of done: zero residue of the clamped formula and of per-task stop
phrasing in the source store (or each remaining occurrence named as a deliberate exemption), one
authoritative naming block, a diff that touches documentation prose and script header comments
only, and a clean redeploy.

### Research Integration

The research report's findings were re-derived live at plan time (see Carried-Figure
Re-Derivation below) and are adopted in full, with three of its open questions ruled on in
`## Decisions`: the naming option (b over a), the `orchestrate-cycle-plan.sh:718` comment
citation (excluded), and `batch-admit-schema.md` (untouched). The report's recommendation to fold
in the two findings it discovered beyond the dispatch's enumerated set — the
"shared `MAX_CYCLES_MT` counter still increments once per wave cycle" line and the sixth
(glossary) occurrence of the clamped formula, both in `orchestrate-state-machine.md` — is
adopted; both sit inside sections this plan already edits.

### Carried-Figure Re-Derivation

Every mechanical claim this plan acts on was re-measured at plan time against starting commit
`3623fc2`, not inherited from the dispatch description or the research report:

- **Implemented formula, quoted from `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh`**:
  `per_task_max_cycles=5` (line 591), `[ "$hard_mode" = "true" ] && per_task_max_cycles=13`
  (line 592), `batch_cycle_budget=$(( ${#task_args[@]} * per_task_max_cycles ))` (line 721).
  No `min(` and no `25` anywhere in the script. **Confirmed unchanged.**
- **Gate expression** (line 1801-1804): `_pool_used=$(mt_get '[.cycle_counts[]? // 0] | add // 0')`
  compared with `_pool_budget=$(mt_get '.batch_cycle_budget // 0')` via
  `if [ "$_pool_used" -ge "$_pool_budget" ]`. The plan-size advisory mirrors it verbatim at lines
  2667-2668. **Confirmed unchanged** — the description's carried claim is accurate.
- **Charge site** (lines 3191-3195): `.cycle_counts[$t]` is incremented for the dispatched task
  under a condition; there is no single shared scalar counter anywhere. The increment's exact
  guard condition is deliberately NOT quoted here — Phase 1 re-reads it before writing the
  replacement sentence (see that phase's Scope Hypothesis).
- **Six clamped-formula occurrences, all confirmed present at the lines named**:
  `docs/architecture/orchestrate-state-machine.md:1109` and `:1482`,
  `docs/guides/user-guide.md:502`, `context/patterns/task-lock.md:1287`,
  `scripts/reap-session-runtime-files.sh:48`, `scripts/task-lock.sh:321`.
- **Per-task stop phrasing, confirmed present**: `orchestrate-state-machine.md:34`
  (`` `cycle_count >= MAX_CYCLES` ``) and `:246-248` ("Task {N} reached MAX_CYCLES limit"),
  `user-guide.md:509` ("the task is left `[PARTIAL]`"), `commands/orchestrate.md:358`
  (MAX_CYCLES Reached).
- **`--hard` multiplier framing, confirmed present**: `orchestrate-state-machine.md:230`
  (`` `MAX_CYCLES`×2.6≈13 ``) and `user-guide.md:503` ("multiplied roughly 2.6x").
- **Batch-width cap, where it actually lives**: `MAX_TASKS=8`, enforced in
  `commands/orchestrate.md:251-259` (its MAX_TASKS Guard) against the contract in
  `orchestrate-state-machine.md:827-839` (`### Batch Size Cap (MAX_TASKS)`).
  `orchestrate-cycle-plan.sh` never enforces a width cap itself — it inherits an
  already-truncated `task_args`. The "MAX_TASKS bounds the pool by construction" comment at
  line 718 is therefore TRUE. **Resolved in favor of keep, not delete.**
- **Source store resolved**: `jq -r '.extensions.core.source_dir' .claude-extensions.json` ->
  `/home/benjamin/.config/nvim/agent-system/extensions/core`. **Confirmed.**
- **`index-entries.json` coupling**: `patterns/task-lock.md` carries `line_count: 1842` there.
  **Confirmed** — relevant to Phase 3's declaration.
- **Suite selection**: `suite_selection_select` was run once per phase over that phase's whole
  `Files to modify` set; the per-phase Tier Justification lines below quote those runs.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context, and no `roadmap_flag` is
set; no roadmap consultation applies.

## Goals & Non-Goals

**Goals**:
- State the pool semantics explicitly wherever remaining budget, the budget bound, or the stop
  condition is described: the bound is the batch-wide pool, the tested quantity is the SUM of
  every batched task's `cycle_counts`, and a single task's own count is not the gate — keeping
  the batch-of-one reduction stated wherever a single-task example would otherwise generalize
  wrongly.
- Remove the unimplemented `min(task_count * 5, 25)` clamp from all six occurrences, replacing it
  with the unclamped `ntasks * PER_TASK_CYCLES` statement and citing where the batch-width cap
  (`MAX_TASKS=8`) actually is enforced.
- Rule on the naming spread in one authoritative place, and stop any in-scope site from using
  `MAX_CYCLES` for the per-task quantity.
- State the `--hard` value as `per_task_max_cycles=13`, applied per contributing task before the
  pool is summed, rather than as a 2.6x factor on a finished single-task budget.
- Redeploy the corrected source store and confirm mechanically that the diff touched prose and
  comments only.

**Non-Goals**:
- No change to how the budget is computed, clamped, charged, or enforced. No new cap, flag, or
  override. In particular: the clamp is removed from the PROSE, never added to the CODE.
- No change to the plan-size advisory's threshold or its firing condition.
- No change to the `240`-minute reap/lock thresholds that the two script comments justify — only
  the comments' own justification arithmetic changes.
- No hand-authored file under any deployed `.claude/**` tree.
- No edit to `context/contracts/phase-closure.md` (a different budget: the dispatch's own context
  and tool-call headroom), `docs/architecture/handoff-schema.md` (declared out of scope by the
  task description), or `docs/architecture/batch-admit-schema.md` (see Decisions).
- No task-number reference and no record-versioning language in any file landing under
  `agent-system/**` — the corrected prose states the current contract only, never that a prior
  wording was wrong, was removed, or previously said something else.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| `docs/architecture/orchestrate-state-machine.md` is contended by five open records and sits in concurrent task 514's declared `file_scope` this same cycle | H | H | Phase 1's edits are confined to five named regions (state table row, the per-run-budget/`--hard` prose, the "On cycle limit" prose, the MAX_CYCLES Enforcement anchor, the MT Exit Conditions section, the MT state-field glossary line). Re-read the file immediately before each edit; stage this task's hunks only, by explicit file list; if a foreign uncommitted modification or foreign commit appears, STOP and report per the dispatch's concurrency note |
| An edit to `scripts/task-lock.sh` or `scripts/reap-session-runtime-files.sh` crosses out of the comment block into an executable line | H | L | Both occurrences are inside `#`-prefixed header comment blocks. Phase 3 reviews `git diff` for those two files and confirms every changed line begins with `#`; if an executable line would change, STOP and report rather than proceeding (the task's own VERIFY (3) instruction) |
| `orchestrate-cycle-plan.sh` is in concurrent task 514's `file_scope`; a comment edit there would collide for no required benefit | M | M | Excluded by ruling — see Decisions. This plan touches that file not at all; the MAX_TASKS establishment lands as a citation in the docs instead |
| A corrected sentence about the per-cycle charge is itself wrong (the increment is conditional, not unconditional) | M | M | Phase 1 re-reads `orchestrate-cycle-plan.sh`'s charge site and its guard condition before writing the replacement, and states only what that read supports |
| Editing `context/patterns/task-lock.md` moves its `line_count` entry in `index-entries.json` | L | H | Declared in Phase 3's `Files to modify` and regenerated in Phase 4. `check-extension-docs.sh` Rule R is not commit-blocking in this repository and `deploy-headless.sh` auto-repairs the entry, so same-phase regeneration is not owed |
| A redeploy lands but fails its own fast-gate battery (`RESULT=landed_verify_red`) | M | L | Phase 4 reads the deploy script's `RESULT=` line explicitly; a red verification is fixed in the source store and redeployed, never accepted as landed |

## Decisions

- **Naming ruling (the task's ask 3): synonym declaration, not corpus-wide rename.** The research
  report offered (a) rename every site to `PER_TASK_CYCLES`/`BATCH_CYCLE_BUDGET` or (b) keep both
  name pairs and state the synonymy in one place. This plan adopts **(b)**, for three reasons
  that (a) cannot answer: option (a) reaches `docs/architecture/handoff-schema.md`, which the
  task description declares out of scope AND which concurrent task 519 declares in its own
  `file_scope` this same cycle; it reaches three further files
  (`context/patterns/infra-failure-discrimination.md`,
  `context/patterns/batch-orchestration-guardrails.md`,
  `context/standards/orchestrator-runtime-files.md`) that carry no factual error and are named
  nowhere in the task's asks; and the task's own ask 3 is satisfied disjunctively ("Either reduce
  it to one name per concept **or** state in one place which names are synonyms for which
  quantity"). The ruling is therefore: `PER_TASK_CYCLES` (code: `per_task_max_cycles`) and
  `BATCH_CYCLE_BUDGET` (code: `batch_cycle_budget`) are canonical; `MAX_CYCLES` and
  `MAX_CYCLES_MT` are historical synonyms for the pool bound. One qualification makes this more
  than bookkeeping: `MAX_CYCLES` is currently used for BOTH quantities — as the pool bound in the
  state table and as the per-task value 5 in the `--hard` line — so a synonym declaration alone
  would be incoherent. Every in-scope site that uses `MAX_CYCLES` for the PER-TASK quantity is
  therefore rewritten to `PER_TASK_CYCLES`, leaving `MAX_CYCLES` denoting the pool bound
  uniformly.
- **`orchestrate-cycle-plan.sh:718`'s comment citation: excluded.** The task description asks
  that the "MAX_TASKS bounds the pool by construction" claim be established before being repeated
  or deleted. The establishment is done (see Carried-Figure Re-Derivation) and the claim is kept.
  Editing the comment to carry the citation is optional, and two considerations rule against it:
  the task's VERIFY (3) names `scripts/task-lock.sh` and `scripts/reap-session-runtime-files.sh`
  as the comment-in-scope script files, and concurrent task 514 declares
  `orchestrate-cycle-plan.sh` in its `file_scope` this cycle. The citation lands in Phase 1's
  canonical-names block instead, where it is more useful to a reader of the contract.
- **`docs/architecture/batch-admit-schema.md`: untouched.** Its single passing `MAX_CYCLES_MT`
  mention carries no formula and no per-task claim, and under naming option (b) it needs no
  rename.
- **No new cap in the code.** The clamp is removed from the prose. The stated pool arithmetic's
  worst case under `--hard` at the width cap is `8 * 13 = 104` cycles; this plan records that
  figure as context for the two script comments' justification arithmetic, not as a bound to
  enforce anywhere.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 2, 3 |

Phases within the same wave can execute in parallel.

### Phase 1: Canonical-Names Anchor and the Architecture Document [COMPLETED]

**Goal**: Establish the one authoritative statement of the pool model and the name set in
`orchestrate-state-machine.md`'s `## MAX_CYCLES Enforcement` section, then correct that same
file's five divergent regions so it no longer contradicts itself.

**Tasks**:
- [x] Re-read `docs/architecture/orchestrate-state-machine.md` lines 198-290 (the already-correct
      MAX_CYCLES Enforcement section) and `scripts/orchestrate-cycle-plan.sh` lines 585-600,
      710-725, 1790-1810, and the charge site near 3185-3200, including the increment's guard
      condition. Write nothing until this read is done. *(completed)*
- [x] Add a short **Canonical Names** block at the top of the `## MAX_CYCLES Enforcement`
      section stating: the two canonical names and the code variables they correspond to
      (`PER_TASK_CYCLES` / `per_task_max_cycles` = each batched task's contribution, 5 base and
      13 under `--hard`; `BATCH_CYCLE_BUDGET` / `batch_cycle_budget` = the pool all batched tasks
      draw from, `ntasks * PER_TASK_CYCLES`, unclamped); that `MAX_CYCLES` and `MAX_CYCLES_MT`
      elsewhere in the corpus denote the pool bound, not a per-task counter; that the quantity the
      gate tests is `sum(cycle_counts)` against `BATCH_CYCLE_BUDGET`; and that batch WIDTH, not
      the pool arithmetic, is what `MAX_TASKS=8` caps, citing this file's own
      `### Batch Size Cap (MAX_TASKS)` section and `commands/orchestrate.md`'s MAX_TASKS Guard
      by name. *(completed)*
- [x] Correct the state-transition table's cycle-limit row (line 34) so the condition is the pool
      comparison (`sum(cycle_counts) >= BATCH_CYCLE_BUDGET`) rather than a single counter against
      a single bound. *(completed)*
- [x] Correct the per-run-budget prose (around line 230) to state `PER_TASK_CYCLES` as 5 base and
      13 under `--hard`, applied per contributing task before the pool is summed; drop the
      `MAX_CYCLES`x2.6 framing (keep 2.6 at most as a parenthetical sanity figure, never as the
      primary statement). *(completed)*
- [x] Correct the "On cycle limit" prose (around line 246) so the report attributes exhaustion to
      the pool rather than to one task, while keeping the resume instruction and the batch-of-one
      reduction intact. *(completed)*
- [x] Replace the MT Exit Conditions clamped formula (line 1109) with the unclamped pool formula,
      and correct the "shared `MAX_CYCLES_MT` counter still increments once per wave cycle"
      sentence (lines 1113-1114) to describe what the code does: the charge lands in the per-task
      `cycle_counts` map for the dispatched task and the gate re-sums it each cycle — there is no
      single shared scalar counter. State the increment's condition only as the code read in the
      first task supports. *(completed)*
- [x] Correct the MT state-field glossary line (line 1482) so `max_cycles` is described as
      holding the unclamped pool value. *(completed)*
- [x] Re-grep this file for `min(task_count` and for any remaining single-counter stop phrasing;
      expect zero. *(completed: zero residue except the quoted literal orchestrator report message, which the task is not asking to change)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: prose

**Commit Mode**: per-substep

**Scope Hypothesis**: six regions in one file are asserted here (lines 34, ~230, ~246, ~1109 with
1113-1114, 1482, plus the new block in the 198-290 section), re-derived live at plan time against
commit `3623fc2` rather than carried from the research report. Line numbers drift under
concurrent edits to this contended file: re-grep for each region's anchor text immediately before
editing rather than trusting these numbers, and confirm the region count is still six.

**Tier Justification**: `suite_selection_select` over this phase's one path returns seven real
suites and no sentinel, so `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` (covering
`test-handoff-reader-parity.sh`, `test-lint-postflight-boundary.sh`,
`test-orchestrate-build-dispatch.sh`, `test-resume-scan-nonconformance.sh`,
`test-routing-resolution.sh`, `test-session-runtime-files.sh`, `test-stall-reprompt-wiring.sh`)
covers this markdown-only edit, which has no compile or elaboration surface.

**Files to modify**:
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - add the
  Canonical Names block; correct the state-table cycle-limit row, the per-run-budget and `--hard`
  prose, the "On cycle limit" prose, the MT Exit Conditions formula and shared-counter sentence,
  and the MT state-field glossary line

**Verification**:
- `grep -n 'min(task_count' agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md`
  returns nothing.
- `git diff -- agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` reads
  as prose-only hunks inside the six named regions, with no change outside them.
- The file no longer gives two different formulas for the same quantity: the MAX_CYCLES
  Enforcement section and the MT Exit Conditions section agree.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md`
  exits green.

---

### Phase 2: User-Facing Surfaces [COMPLETED]

**Goal**: Make `docs/guides/user-guide.md`'s Cycle Budgets subsection and
`commands/orchestrate.md`'s termination list state the pool model, the unclamped formula, and the
`--hard` per-task value, pointing at Phase 1's canonical-names anchor.

**Tasks**:
- [x] Re-read `docs/guides/user-guide.md` lines 496-515 and `commands/orchestrate.md` lines
      245-265 and 350-365 immediately before editing. *(completed)*
- [x] Replace `user-guide.md`'s `MAX_CYCLES_MT = min(task_count * 5, 25)` bullet (line 502) with
      the unclamped pool statement: the budget is one shared pool, `task_count * PER_TASK_CYCLES`
      with no clamp, and the gate tests the sum of every batched task's cycle counts against it;
      note that batch width is separately capped at `MAX_TASKS=8` (this file already states that
      cap at line 382 — cite it rather than restating the mechanism). *(completed)*
- [x] Replace the `--hard` bullet (line 503) with `PER_TASK_CYCLES` = 13 under `--hard`, applied
      per contributing task before the pool is summed. *(completed)*
- [x] Correct the "On reaching the cap" prose (line 509) so a reader sees that siblings' spending
      is what can reach the cap, and that a single-task run is the batch-of-one case where the
      per-task and pool readings coincide. *(completed)*
- [x] Correct `commands/orchestrate.md`'s MAX_CYCLES Reached termination entry (line 358) to name
      the pool as what was exhausted, keeping the `/orchestrate {N}` resume instruction. *(completed)*
- [x] Point both files at `orchestrate-state-machine.md`'s MAX_CYCLES Enforcement section for the
      canonical names, by section name. *(completed)*

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: prose

**Commit Mode**: per-substep

**Scope Hypothesis**: four edit sites across two files are asserted (`user-guide.md:502`, `:503`,
`:509`; `commands/orchestrate.md:358`), re-derived live at plan time against commit `3623fc2`.
Confirm by re-grepping for `min(task_count`, `2.6`, and `MAX_CYCLES` in both files before editing;
line numbers drift.

**Tier Justification**: `suite_selection_select` over this phase's two paths returns the sentinel
alongside six real suites (a mixed output, so the honest claim names the real suites and not the
sentinel): `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/docs/guides/user-guide.md
agent-system/extensions/core/commands/orchestrate.md` covers this markdown-only edit via
`test-deploy-baseline-lib.sh`, `test-double-loading-check.sh`, `test-force-phases.sh`,
`test-orchestrate-cycle-plan.sh`, `test-session-runtime-files.sh`, and
`test-verify-deploy-context-budget.sh`.

**Files to modify**:
- `agent-system/extensions/core/docs/guides/user-guide.md` - Cycle Budgets subsection: unclamped
  pool formula, `--hard` per-task value, pool attribution on reaching the cap
- `agent-system/extensions/core/commands/orchestrate.md` - MAX_CYCLES Reached termination entry:
  pool attribution

**Verification**:
- `grep -rn 'min(task_count' agent-system/extensions/core/docs/guides/user-guide.md agent-system/extensions/core/commands/orchestrate.md`
  returns nothing.
- Neither file states the `--hard` budget as a multiplier on a finished single-task number.
- `git diff` for both files reads as prose-only hunks.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/docs/guides/user-guide.md agent-system/extensions/core/commands/orchestrate.md`
  exits green.

---

### Phase 3: Lock and Reap Surfaces (Comment-Only in Both Scripts) [COMPLETED]

**Goal**: Correct the clamped formula where the lock-window and reap-threshold justifications
depend on it — one context pattern file and two script header comments — without touching a
single executable line or either hardcoded threshold value.

**Tasks**:
- [x] Re-read `context/patterns/task-lock.md` around line 1287, `scripts/task-lock.sh` around
      line 321, and `scripts/reap-session-runtime-files.sh` around line 48 immediately before
      editing, confirming each occurrence still sits inside a comment or prose region. *(completed)*
- [x] Replace the clamped formula in `context/patterns/task-lock.md` with the unclamped pool
      statement, keeping the surrounding argument about lock-window duration intact and citing
      `orchestrate-state-machine.md`'s MAX_CYCLES Enforcement section by name for the canonical
      names. *(completed)*
- [x] Replace the clamped formula in `scripts/task-lock.sh`'s header comment. The threshold value
      the comment justifies does not change; only the arithmetic the comment appeals to does. The
      worst case to state is `MAX_TASKS=8` x `PER_TASK_CYCLES=13` under `--hard` = 104 cycles. *(completed)*
- [x] Replace the clamped formula in `scripts/reap-session-runtime-files.sh`'s header comment on
      the same terms. *(completed)*
- [x] Review `git diff` for the two `.sh` files and confirm that every changed line begins with
      `#`. If any executable line would change, STOP and report rather than committing — this is
      the task's own VERIFY (3) instruction, not a discretionary check. *(completed: confirmed, every changed line begins with # in both files)*
- [x] Do NOT hand-edit `index-entries.json`; its `line_count` entry for `patterns/task-lock.md`
      is regenerated in Phase 4. *(completed: not hand-edited, deferred to Phase 4 redeploy as planned)*

**Timing**: 0.75 hours

**Depends on**: 1

**Verification Tier**: prose

**Commit Mode**: per-substep

**Scope Hypothesis**: exactly one clamped-formula occurrence in each of the three files is
asserted (`context/patterns/task-lock.md:1287`, `scripts/task-lock.sh:321`,
`scripts/reap-session-runtime-files.sh:48`), re-derived live at plan time against commit
`3623fc2`; and `patterns/task-lock.md`'s `index-entries.json` `line_count` is asserted as 1842 at
that commit. Confirm both by re-grepping and re-reading the entry before editing — a hand edit to
`index-entries.json` is explicitly excluded from this phase, so the entry is declared, not
written, here.

**Tier Justification**: `suite_selection_select` over this phase's four paths returns 55 real
suites and no sentinel, so `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/context/patterns/task-lock.md
agent-system/extensions/core/scripts/task-lock.sh
agent-system/extensions/core/scripts/reap-session-runtime-files.sh
agent-system/extensions/core/index-entries.json` covers this comment-and-prose-only edit; the
selector's full output over this phase's set, named here rather than abbreviated, is
`test-audit-task-proposals.sh`, `test-backfill-file-scope.sh`, `test-conflict-predicate.sh`,
`test-context-reachability.sh`, `test-deploy-orphans.sh`, `test-dispatch-strand-probe.sh`,
`test-force-phases.sh`, `test-four-tier-conflict.sh`,
`test-gate8-expected-new-distinction.sh`, `test-gate8-suite-selection.sh`,
`test-gate-lock-host-scope.sh`, `test-gate-lock.sh`, `test-gate-out-derived-staleness.sh`,
`test-gate-out-repair-reporting.sh`, `test-gate-out-self-attribution.sh`,
`test-git-commit-phase.sh`, `test-git-commit-scoped.sh`, `test-handoff-dispatch-identity.sh`,
`test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`,
`test-manage-topics-create-order.sh`, `test-manifest-scripts-sync.sh`,
`test-migrate-roadmap-next-to-state.sh`, `test-migrate-roadmap-to-milestones.sh`,
`test-milestone-review-handoff.sh`, `test-orchestrate-batch-admit.sh`,
`test-orchestrate-batch-gate.sh`, `test-orchestrate-churn.sh`,
`test-orchestrate-conclusion-aggregate.sh`, `test-orchestrate-conclusion-roadmap.sh`,
`test-orchestrate-context-growth.sh`, `test-orchestrate-cycle-plan.sh`,
`test-orchestrate-cycle-postflight.sh`, `test-orchestrate-predispatch-review.sh`,
`test-orchestrate-recover-message-findings.sh`, `test-orchestrate-suggest-next-batch.sh`,
`test-orchestrate-unwind-dispatch.sh`, `test-phase-heartbeat.sh`,
`test-postflight-deploy-gate.sh`, `test-reconcile-demote-stranded.sh`,
`test-redeploy-checkpoint-promotion.sh`, `test-roadmap-command-registration.sh`,
`test-run-all-parallel.sh`, `test-session-registry.sh`, `test-session-runtime-files.sh`,
`test-skill-base-lifecycle.sh`, `test-state-write-concurrency.sh`,
`test-state-write-large-payload.sh`, `test-state-write-regen-timing.sh`,
`test-state-write-spill-names.sh`, `test-task-landing-verify.sh`,
`test-task-lock-liveness.sh`, `test-task-lock-queue.sh`, `test-task-lock-reap.sh`, and
`test-update-task-status.sh`.

**Files to modify**:
- `agent-system/extensions/core/context/patterns/task-lock.md` - unclamped pool formula in the
  lock-window justification
- `agent-system/extensions/core/scripts/task-lock.sh` - header comment only: corrected formula in
  the threshold justification; no executable line, no threshold value change
- `agent-system/extensions/core/scripts/reap-session-runtime-files.sh` - header comment only: same
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: the `line_count`
  entry for `patterns/task-lock.md` moves as a side effect of the prose edit above. Declared here
  because this is the phase that moves the quantity; regenerated in Phase 4, which is permitted
  because `check-extension-docs.sh` Rule R is not commit-blocking in this repository and
  `deploy-headless.sh` auto-repairs the entry

**Verification**:
- `grep -rn 'min(task_count' agent-system/extensions/core/context/patterns/task-lock.md agent-system/extensions/core/scripts/task-lock.sh agent-system/extensions/core/scripts/reap-session-runtime-files.sh`
  returns nothing.
- `git diff -- agent-system/extensions/core/scripts/task-lock.sh agent-system/extensions/core/scripts/reap-session-runtime-files.sh`
  shows only lines beginning with `#` on both the removed and added sides.
- The `240`-minute threshold values in both scripts are byte-identical to their pre-edit state.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/patterns/task-lock.md agent-system/extensions/core/scripts/task-lock.sh agent-system/extensions/core/scripts/reap-session-runtime-files.sh agent-system/extensions/core/index-entries.json`
  exits green.

---

### Phase 4: Residue Sweep, No-Behavior-Change Confirmation, and Redeploy [COMPLETED WITH EXCLUSIONS]

**Goal**: Show mechanically that the residue is zero or deliberately exempt, that no behavioral
file changed, and that the corrected source store redeploys cleanly.

**Tasks**:
- [x] Grep the WHOLE source store (`agent-system/extensions/core/`) for the clamped formula
      (`min(task_count`) and for per-task stop phrasing (`cycle_count >= MAX_CYCLES`,
      `reached MAX_CYCLES limit`). Record the result. Any remaining occurrence is named as a
      deliberate exemption with its reason — the expected exemption set is
      `docs/architecture/handoff-schema.md` (declared out of scope by the task description, and
      in a concurrent sibling's declared file scope), `context/contracts/phase-closure.md` (a
      different budget entirely), and `docs/architecture/batch-admit-schema.md` (passing mention,
      no formula; see Decisions). An occurrence outside that set is a defect to fix, not an
      exemption to add. *(completed: `min(task_count` returns zero hits anywhere in the source
      store; `cycle_count >= MAX_CYCLES` returns zero hits; `reached MAX_CYCLES limit` returns
      exactly one hit, the literal quoted orchestrator-report string in
      orchestrate-state-machine.md:260, which the Phase 1 task explicitly kept unchanged while
      correcting its surrounding attribution -- a fourth, newly-identified exemption beyond the
      three anticipated, named here with its reason)*
- [x] Use a verification pattern independent of the one the edits were authored against: in
      addition to the literal-formula grep, grep for `, 25)` and for `2.6` across the source
      store so a reworded-but-still-wrong occurrence cannot pass by evading the literal pattern.
      *(completed: `, 25)` returns zero cycle-budget-related hits (one unrelated hit in
      slice-series.sh's refusal-code comment); `2.6` returns only the two deliberate parenthetical
      sanity figures this plan's own tasks asked for (orchestrate-state-machine.md,
      user-guide.md) plus unrelated section-number/duration hits in unrelated files)*
- [x] Confirm no behavioral file changed: `git diff --stat` over the task's own files shows six
      source files plus `index-entries.json`, and `git diff` shows prose and `#`-comment lines
      only. `scripts/orchestrate-cycle-plan.sh` must appear in no hunk of this task's diff.
      *(completed: confirmed via `git show --stat` on this task's own three phase commits
      (7ca98ae4a, 79af0dc9f, e1bac0d5b) -- exactly the six named source files plus
      index-entries.json; a combined-diff scan confirms every changed line in both `.sh` files
      begins with `#`; `orchestrate-cycle-plan.sh` appears in none of this task's commits)*
- [x] Redeploy: `bash agent-system/extensions/core/scripts/deploy-headless.sh` (resolve the
      script's actual invocation form from its own header first). Read the `RESULT=` line
      explicitly: `landed_verify_red` is NOT success — fix the flagged source-store issues and
      redeploy rather than accepting a landed-but-red tree. *(deviation: the deploy LANDED
      ("Resynced 8 extension(s)") but `RESULT=landed_verify_red` on two consecutive runs, from two
      findings confirmed unrelated to this task -- see `#### Reasoned Exclusions` below. Neither
      finding is fixable within this task's scope; recorded as a reasoned exclusion rather than a
      fabricated clean result)*
- [x] Confirm the redeploy reconciled `index-entries.json`'s `line_count` for
      `patterns/task-lock.md`, and stage it with this task's own files. *(completed: 1842 -> 1844,
      matching `wc -l` on the edited file; staged in this phase's commit)*
- [x] Run the scoped touched-path check over this task's complete touched set, then record in the
      phase's verification notes that the complete gate set is deferred to the orchestration
      close rather than independently run here. *(completed: `verify-touched.sh` over all seven
      touched paths -- SELECT: 63 passed, 1 failed (1 expected pre-existing self-test case in
      test-verify-deploy-context-budget.sh, 0 NEW); OWED fallback (triggered for user-guide.md,
      no suite mapping): 101 passed, 0 failed, 0 NEW. Zero NEW failures across the complete
      touched set. The complete gate set (full `verify-deploy.sh`/`run-all.sh` battery beyond this
      narrowed check) remains owed once per invocation, deferred to the orchestration close per
      the Batch Gate Deferral directive, never forgiven)*

**Timing**: 0.75 hours

**Depends on**: 2, 3

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: the expected exemption set is asserted as exactly three files
(`handoff-schema.md`, `phase-closure.md`, `batch-admit-schema.md`), derived from the task
description's own out-of-scope declarations plus the research report's sweep. Confirm by running
the residue greps over the whole source store and reconciling the actual hit list against that
set — an unexpected hit is a defect, and the set is not widened to accommodate one.

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`, an
  implicit scope claim over the entire deployed tree that no real declared path can express
- `agent-system/extensions/core/index-entries.json` - regenerated by the redeploy, which
  reconciles the line-count entry Phase 3 moved

**Verification**:
- The two residue greps over the whole source store return only the three named exemptions, each
  with its stated reason; the independent `, 25)` / `2.6` sweep adds no further hit.
- `git diff` over this task's files shows documentation prose and `#`-prefixed script comment
  lines only, and does not touch `scripts/orchestrate-cycle-plan.sh`.
- `deploy-headless.sh` reports a `RESULT=` value other than `landed_verify_red`, and
  `index-entries.json`'s `patterns/task-lock.md` entry matches the edited file.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` run with this task's complete
  touched path set as explicit `PATH...` arguments exits green. This is this phase's own
  in-dispatch obligation under `/orchestrate`; the complete gate set remains owed once per
  invocation and is explicitly deferred to the orchestration close (the once-per-invocation batch
  gate stage), never forgiven. A standalone, non-orchestrated run of this phase instead runs
  `bash agent-system/extensions/core/scripts/verify-deploy.sh` directly.

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| `deploy-headless.sh` RESULT=`landed_verify_red` is not fully cleared; two findings remain, both confirmed unrelated to this task | (1) `check-task-references.sh` flags one task-reference occurrence in `/home/benjamin/.config/nvim/.return-meta.json` at the **repository root** -- outside `agent-system/**` entirely, outside this task's declared files, and outside this dispatch's authority to delete (not this task's territory). (2) `gate24` (`lint-dead-command-recommendations.sh`) hit its internal 30s timeout inside `verify-deploy.sh`'s fast-gate battery, flagged by the tool itself as "possibly load-correlated, never auto-passed" | (1) The stray file is untracked (`git status --porcelain` shows `?? .return-meta.json`), has mtime 2026-11-26 16:01 -- over 21 hours before this dispatch's own first edit -- and its content is a completed meta-builder-agent report for unrelated tasks 738/739 (already committed per `git log --oneline -- specs/738*`, `specs/739*`). It references no file this task touched. (2) Run standalone outside the 30s ceiling, `lint-dead-command-recommendations.sh` completes in seconds and reports 99 pre-existing violations, none in any of this task's six source files or `index-entries.json`; the timeout reproduced identically across two consecutive `deploy-headless.sh` runs, consistent with contention under this cycle's concurrent multi-task batch, not a defect this task introduced. This task's own six touched files plus `index-entries.json` were independently confirmed clean by three separate per-phase `verify-touched.sh` runs (all green except one documented pre-existing EXPECTED self-test case) and by this phase's own combined touched-path check (0 NEW failures). The deploy itself LANDED ("Resynced 8 extension(s)"); only its own internal fast-gate verification battery is affected, by findings outside this task's scope and authority to remedy. Flagged to the orchestrating session for out-of-task cleanup. |

---

## Testing & Validation

- [ ] `grep -rn 'min(task_count' agent-system/extensions/core/` returns only deliberate,
      individually named exemptions.
- [ ] No source-store site states the `--hard` cycle allotment as a multiplier applied to a
      finished single-task budget.
- [ ] `orchestrate-state-machine.md` gives one formula for the pool, consistently, in every
      section that states one.
- [ ] Exactly one place states which names denote which quantity, and no in-scope site uses
      `MAX_CYCLES` for the per-task quantity any more.
- [ ] The diff touches documentation prose and `#`-prefixed script comments only; the `240`-minute
      thresholds and every executable line in `task-lock.sh` and
      `reap-session-runtime-files.sh` are unchanged.
- [ ] `verify-touched.sh` is green over each phase's own touched paths, named explicitly.
- [ ] `deploy-headless.sh` lands without a red verification battery.
- [ ] No task-number reference and no record-versioning language appears in any added line under
      `agent-system/**`.

## Artifacts & Outputs

- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` (corrected; new
  Canonical Names block)
- `agent-system/extensions/core/docs/guides/user-guide.md` (corrected)
- `agent-system/extensions/core/commands/orchestrate.md` (corrected)
- `agent-system/extensions/core/context/patterns/task-lock.md` (corrected)
- `agent-system/extensions/core/scripts/task-lock.sh` (header comment only)
- `agent-system/extensions/core/scripts/reap-session-runtime-files.sh` (header comment only)
- `agent-system/extensions/core/index-entries.json` (regenerated)
- Regenerated deployed `.claude/` tree (deploy artifact, not a hand-authored output)
- `specs/574_name_shared_pool_semantics_in_cycle_budget_docs/summaries/01_shared-pool-cycle-budget-docs-summary.md`
  at completion, quoting the re-derived formula and gate expression as the task's VERIFY (1)
  requires

## Rollback/Contingency

Every phase is a prose or comment edit to a tracked file, so reverting is a per-file `git revert`
or a targeted checkout of the pre-edit blob from the starting commit
(`3623fc2464828ecfceb4d910dc28f87e57b6077e`), followed by a redeploy to bring the deployed tree
back in line. No schema, no state, and no executable line changes, so no data migration or
state repair is implicated.

If a rollback must discard uncommitted work while the tree is dirty, take the snapshot first per
`context/contracts/recovery.md`'s rollback rung (which names the invocation shape, including its
out-of-scope override flag) rather than emitting a bare precautionary snapshot — and note that
under this cycle's concurrency the reverting default mode is prohibited outright by the dispatch's
own territory note, so a sibling's in-flight edits are never reverted on this task's behalf.

If a concurrent sibling has already changed one of this task's files, STOP and report rather than
merging or reverting its hunks: the dispatch's concurrency note makes an observed foreign commit
or foreign uncommitted modification a report-and-halt condition, not a conflict to resolve
locally.
