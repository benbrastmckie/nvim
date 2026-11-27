# Implementation Plan: Task #514

- **Task**: 514 - Convergence guard blind to zero-dispatch cycles
- **Status**: [IMPLEMENTING]
- **Effort**: 4 hours
- **Dependencies**: None (declared file_scope overlaps #420 and #487; serialization, not dependency — the admission gate's file-scope collision deferral handles it mechanically)
- **Research Inputs**: specs/514_convergence_guard_blind_to_zero_dispatch_cycles/reports/01_convergence-guard-blind-spot.md
- **Artifacts**: plans/01_convergence-guard-emitted-dispatch.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: 3623fc246

## Overview

The `## Convergence guard` block in `orchestrate-cycle-plan.sh` tests `probed_dispatch` — the
output of a read-only `task-lock.sh check` probe — as if it were the cycle's emitted dispatch
set. Seven narrowing paths sit between that probe and the array actually emitted
(`out_dispatch_rows`), so on any cycle where every probed survivor is excluded downstream the
guard's `else` branch resets `.consecutive_no_dispatch_cycles` to 0 and `stop_reason=
"convergence_guard"` becomes unreachable for that whole stall class. The fix converts the guard
from an in-place block into a function evaluated at each of the two terminal emit sites — dry-run
and live — against that path's own fully-populated `out_dispatch_rows`, refreshes the
self-contradicting `stop_message`, adds the regression coverage the guard has never had, and
brings the two doc passages that assert the old predicate as a fact back into agreement.

### Research Integration

Key findings carried into this plan:

- The guard sits at `:2246-2259`; `probed_dispatch` is built at `:2219-2244`; the sole live
  `out_dispatch_rows+=` site is `:3232` and the dry-run one is `:2715`. **Re-verified live
  during planning: all of these line numbers are current at the starting commit.**
- Six acquire/build-time exclusion paths (`:2740`, `:2762`, `:2766`, `:2981`, `:3004`, `:3165`)
  plus a **seventh** — the H1 hard-mode per-phase-selection narrowing at `:2598-2609`, which
  research newly identified and which reproduces under `--dry-run` too, since dry-run's
  `out_dispatch_rows` is built directly from `probed_dispatch_post_h1`.
- Remedy directions (a) and (b) are not real alternatives: `out_dispatch_rows` does not exist
  yet at `:2246`, so changing the predicate *requires* re-siting. The actual choice is only
  *what* the re-sited guard compares, which this plan settles as `out_dispatch_rows`.
- The `plan_cache` write guard at `:796` already gates on `${#out_dispatch_rows[@]} -gt 0`
  alone, deliberately excluding `out_aux_dispatch_rows`. Reusing the same array inherits that
  aux-only exclusion for free, with no extra logic — the consistency the task description
  demands falls out of construction.
- `scripts/tests/test-orchestrate-cycle-plan.sh` (6831 lines, 39 groups) has **zero** coverage
  of `convergence_guard`, `consecutive_no_dispatch_cycles`, or `probed_dispatch`.
- The addendum's retraction is correct: the admission-time defer at `:2179-2182` and the
  `__WHOLE_TREE__` sentinel (which lives only in `scripts/lib/file-scope-overlap.sh`) resolve
  *upstream* of `probed_dispatch`, so they are not part of the blind spot.

### Carried-Figure Re-Validation

Checked against live state at the starting commit, per the dispatch's Premise Re-Validation
block. Stated explicitly even where it only confirms the description unchanged:

| Carried claim | Verdict |
|---|---|
| Source store is the edit target; `extensions.core.source_dir` resolves to `agent-system/extensions/core` | **Confirmed** — read from `.claude-extensions.json` during planning |
| Guard predicate is `${#probed_dispatch[@]} -eq 0 && ${#eligible_tasks[@]} -gt 0`, threshold 3, `else` resets to 0 | **Confirmed verbatim** at `:2247-2259` |
| `stop_reason="convergence_guard"` is unreachable for the downstream-exclusion class | **Confirmed by inspection** — the `else` branch's `mt_set '.consecutive_no_dispatch_cycles = 0'` is unconditional whenever `probed_dispatch` is non-empty |
| The no-eligible circuit breaker cannot cover this class; the identical-dispatch halt is a different mechanism | **Confirmed** — the identical-dispatch halt at `:3145-3166` appends an `out_blocked_rows` row and `continue`s; it never sets `stop_reason`, so the two verdicts stay textually distinguishable |
| Six downstream exclusion paths, at the research report's line numbers | **Confirmed**, all six present at the cited lines |
| Seventh (H1) path at `:2598-2609` | **Confirmed**; `probed_dispatch_post_h1` is built there and is what both `:2715` and `:3232` iterate from |
| `mt_save` is a no-op under `--dry-run` | **Confirmed** at `:681-684` (`[ "$dry_run" = "true" ] && return 0`) |
| No existing regression coverage of the guard | **Confirmed** — grep for all three identifiers in the test suite returns nothing |
| Research report's claim that the cited issue-log path `specs/445_.../issues.jsonl` no longer exists | **Confirmed**; expected `specs/**` churn, no bearing on the defect |
| Deployed mirror byte-identical to source store for all four target files | **Confirmed** via `cmp` on each |
| Test suite baseline | **Measured at the starting commit: 472 passed, 0 failed** (`test-orchestrate-cycle-plan.sh`, ~107 s). Suite is green, so this plan's criteria over it are stated absolutely, not baseline-relative |

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch; no roadmap consultation performed and no
roadmap phases added.

## Goals & Non-Goals

**Goals**:

- Make `.consecutive_no_dispatch_cycles` reflect what the cycle actually emitted, so
  `stop_reason="convergence_guard"` is reachable for every zero-dispatch stall class, including
  the dominant acquire-time lock failure.
- Cover all seven narrowing paths, not only the six the task description enumerates.
- Preserve the legitimate reset: a cycle emitting >=1 real dispatch row still clears the counter.
- Settle, deliberately and in a comment, that an aux-only composition counts as **no dispatch**,
  consistent by construction with the `plan_cache` write guard's existing exclusion.
- Settle, deliberately and in a comment, that the guard is evaluated on **both** emit paths
  (dry-run and live), each against its own `out_dispatch_rows`.
- Replace the self-contradicting `stop_message` with one naming the exclusion classes it covers.
- Add the first regression coverage this guard has ever had, in the shape the task names.
- Bring the two doc passages that assert the old predicate as a current fact into agreement.

**Non-Goals**:

- Changing the probe/acquire split itself. The TOCTOU window between `task-lock.sh check` and
  `task-lock.sh acquire` is deliberate and documented (`--dry-run` must never mutate); the defect
  is that the guard reads the probe side as if it were the outcome side.
- Changing the threshold (stays 3), the `stop_reason` token (stays `convergence_guard` — read by
  `skills/skill-orchestrate/SKILL.md`), or `emit_and_exit`'s own contract.
- Merging the identical-dispatch halt into this guard, or making their messages share text.
- Touching `docs/architecture/batch-admit-schema.md`. Its mention of the counter at `:485`
  offers "a tie-breaker defect" as one *example* of a non-convergence mode rather than asserting
  the predicate, so it does not become false; leaving it out keeps the declared scope tight.
- Any edit under `.claude/**` by hand. `.claude/` is a disposable deploy artifact; Phase 4
  regenerates it from the source store via `deploy-headless.sh`.

## Design Decisions

Recorded here so the implementer does not re-litigate them:

1. **Re-site, do not duplicate.** Replace the in-place guard block with a function
   (`convergence_guard_evaluate`) defined at the old block's position — so the narrative comment
   stays where a reader already looks for it — and call it from the two terminal emit sites. The
   function sets the `stop_reason`/`stop_message` globals and returns; it never calls
   `emit_and_exit` itself, leaving each caller in control of which cycle value is emitted.
2. **Predicate**: `[ "${#out_dispatch_rows[@]}" -eq 0 ] && [ "${#eligible_tasks[@]}" -gt 0 ]`.
3. **Live call site**: immediately before the terminal `emit_and_exit "$new_cycle_count"`, i.e.
   *after* the live loop's `done`, after the `.cycle_count` write, after the batch-gate-pending
   marker block, and after the close-battery-obligations block. Siting it earlier, or having it
   call `emit_and_exit` itself, would skip those side effects on the cycle where it fires.
4. **Dry-run call site**: immediately before `emit_and_exit "$cycle_count"` at the end of the
   dry-run row-building block. This is what closes the H1 blind spot on the dry-run side, which
   research found already reproduces today. `mt_save` is a no-op under `--dry-run`, so the
   counter arithmetic there is read-only and the preview reports the verdict without persisting
   it — exactly today's dry-run posture, preserved rather than changed.
5. **Aux-only counts as no dispatch.** Inherited from reusing `out_dispatch_rows`; no extra
   logic. Consistent by construction with the `plan_cache` write guard, whose comment already
   explains why an aux-only composition must not be treated as "something was dispatched".
6. **The identical-dispatch halt's cycle now also increments this counter.** Deliberate: that
   cycle genuinely emitted nothing. No verdict collision arises — that halt writes a blocked row
   and never sets `stop_reason`.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Guard fires at the new live site and skips the `.cycle_count` write / batch-gate marker / close-battery obligations | H | M | Decision 3: site it after all three, and have it only set globals — never call `emit_and_exit` |
| `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` is also in task #574's declared `file_scope`, planning concurrently | M | M | Declared in this plan's own scope so the admission gate serializes the two mechanically; Phase 3 re-reads the file immediately before editing and stages only its own hunks, per the territory contract |
| Breaking the `plan_cache` aux-only exclusion as a side effect (the task description calls it load-bearing) | H | L | Decision 5: the guard reuses `out_dispatch_rows`; the `plan_cache` guard is not edited at all, and Phase 1 forbids touching it |
| A new test case that passes against both the old and new predicate, proving nothing | M | M | Phase 2 asserts all three halves of the shape jointly (`dispatch` empty, `deferred`/`blocked` non-empty, counter incremented); the old predicate cannot satisfy that set, so each case is a genuine discriminator |
| Folding the identical-dispatch halt's cycle into this counter produces a confusing joint verdict | M | L | Verified: that halt sets no `stop_reason`; the two messages stay textually distinct and Phase 1 forbids merging them |
| The dry-run call site breaks the suite's dry-run no-mutation invariant (Group 6) | M | L | `mt_save` is a no-op under `--dry-run` (verified at `:681-684`); Phase 2 re-asserts the mt state file is byte-unchanged after a dry-run that reaches the guard |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 2, 3 |

Phases within the same wave can execute in parallel.

### Phase 1: Re-site the guard's evaluation and switch its predicate to the emitted dispatch set [COMPLETED]

**Goal**: `.consecutive_no_dispatch_cycles` reflects what the cycle actually emitted, on both
emit paths, with a `stop_message` that names the classes it covers.

**Tasks**:

- [x] Re-read `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` immediately
      before editing (a sibling dispatch shares this working tree) and re-derive the current line
      numbers for: the guard block, the dry-run `emit_and_exit` call, and the terminal
      `emit_and_exit` call. Do not trust this plan's numbers.
- [x] Enumerate every `emit_and_exit` call site (`grep -n 'emit_and_exit'`). Confirm that only
      the dry-run exit and the terminal exit are the two *post-composition* sites; every other
      call is an early exit carrying its own stop verdict and must NOT gain a guard call.
- [x] At the old guard block's position, replace the `if`/`else` block with a
      `convergence_guard_evaluate()` function definition carrying the block's narrative comment,
      updated to state: what it compares and why (`out_dispatch_rows`, the finally-emitted set,
      not the read-only probe); that evaluation is deferred to the two terminal emit sites so
      every admission, acquire, build, identity, identical-dispatch, and H1 exclusion has had
      its say first; that an aux-only composition counts as no dispatch, consistent with the
      `plan_cache` write guard's own deliberate exclusion; and that under `--dry-run` the
      arithmetic is read-only because `mt_save` is a no-op there.
- [x] Function body: `[ "${#out_dispatch_rows[@]}" -eq 0 ] && [ "${#eligible_tasks[@]}" -gt 0 ]`
      increments `.consecutive_no_dispatch_cycles` and, at `>= 3`, sets `stop_reason=
      "convergence_guard"` plus the refreshed `stop_message`; the `else` branch resets to 0.
      The function sets globals only and returns — it never calls `emit_and_exit`.
- [x] Refresh `stop_message` to name the exclusion classes the guard now covers: unresolvable
      project_name, lock acquired by another session at acquire time, acquire error,
      `orchestrate-build-dispatch.sh` failure, identity-seq mismatch, the identical-dispatch
      halt, and an H1 hard-mode phase-selection refusal. Retain the `--allow-self-modifying`
      operator hint but no longer present the tie-breaker as the sole or primary cause. Keep the
      wording textually distinct from the identical-dispatch halt's own blocked-row reason.
- [x] Insert `convergence_guard_evaluate` immediately before the dry-run
      `emit_and_exit "$cycle_count"`, after the dry-run row-building loop's `done`.
- [x] Insert `convergence_guard_evaluate` immediately before the terminal
      `emit_and_exit "$new_cycle_count"`, after the `.cycle_count` write, the
      batch-gate-pending marker block, and the close-battery-obligations block.
- [x] Do not edit the `plan_cache` write guard, `emit_and_exit`'s body, the probe loop, the
      threshold, or the `convergence_guard` token.
- [x] `bash -n` the edited file. *(completed: no syntax errors)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` is the covering check for this single-file script edit.

**Scope Hypothesis**: exactly one file and three edit regions (the guard block's position, the
dry-run emit site, the terminal emit site). Confirm by running the `grep -n 'emit_and_exit'`
enumeration task above before editing: if any *other* post-composition emit site exists, the
region count is wrong and the extra site needs a guard call too.

**Files to modify**:

- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - guard block becomes a
  function; two call sites added at the terminal emit paths; `stop_message` refreshed

**Verification**:

- `bash -n agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` exits 0.
- `grep -c 'convergence_guard_evaluate'` returns 3 (one definition, two call sites).
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` reports
  `472 passed, 0 failed` — the measured starting-commit baseline, unchanged.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` passes.
- Diff read-through confirms the `plan_cache` write guard and `emit_and_exit`'s body are
  byte-unchanged.

---

### Phase 2: Regression coverage for the probe-non-empty / dispatch-empty shape [COMPLETED]

**Goal**: the guard gains its first regression coverage, in the shape the task names, with each
case a genuine discriminator against the old predicate.

**Tasks**:

- [x] Re-read `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh`
      immediately before editing; confirm the highest existing group number (39 at planning time)
      and append the new group after it. *(completed: confirmed 39, appended Group 40)*
- [x] Add a group header comment stating the discriminator argument explicitly: each case
      asserts `dispatch` empty **and** `deferred`/`blocked` non-empty **and** the counter
      incremented — a set the old `probed_dispatch` predicate cannot satisfy, since a non-empty
      probe forced its `else` branch to reset the counter to 0.
- [x] Case A (build-failure exclusion): live mode, one eligible candidate whose lock is free, the
      suite's existing `orchestrate-build-dispatch.sh` stub made to exit non-zero. Pre-seed
      `consecutive_no_dispatch_cycles: 0` in the mt state file. Assert `.dispatch | length == 0`,
      `.deferred | length >= 1`, and the counter reads 1.
- [x] Case B (acquire-time exclusion, the dominant real-world path): install a thin fixture
      `task-lock.sh` wrapper that delegates every subcommand to the real script except `acquire`,
      for which it exits 1. Assert the deferred reason names `locked by another session at
      acquire time` and the counter incremented. Restore the real `task-lock.sh` afterwards,
      following the suite's existing restore convention (Groups 21/27/29).
- [x] Case C (legitimate reset preserved): a cycle that genuinely emits >=1 dispatch row, with
      the counter pre-seeded to 2. Assert the counter reads 0 afterwards and `.stop` carries no
      `convergence_guard` reason.
- [x] Case D (the stop verdict is now reachable): counter pre-seeded to 2 plus Case A's
      build-failure stub. Assert `.stop.reason == "convergence_guard"`, `.dispatch | length == 0`,
      the counter reads 3, and `.stop.message` names at least the acquire-time and
      build-failure classes.
- [x] Case E (dry-run path reached, nothing persisted) *(deviation: altered -- empirically verified that --dry-run never READS the mt_state_file either (dry_run != true gates the read, same as the write), so a single dry-run cycle can only move the in-memory counter 0 -> 1 and can never reach the stop threshold regardless of what is pre-seeded on disk; corrected the assertion to pin the actually-true behavior -- guard reached, dispatch empty, deferred non-empty, no stop verdict, on-disk file byte-identical before/after -- and recorded the finding via issue-record.sh)*.
- [x] Case F (aux-only counts as no dispatch) *(completed: constructible from Group 10's blocker-research aux_pending fixture; no fallback needed)*: if the suite's existing aux fixture (Group 10) can
      be reused in live mode to produce `.aux_dispatch | length >= 1` with
      `.dispatch | length == 0`, assert the counter increments and no `plan_cache` is written. If
      that composition is not reachable from the existing fixtures within this phase's budget,
      do not invent new fixture machinery for it: record the decision in the group header comment
      instead, citing the `plan_cache` write guard's identical `out_dispatch_rows`-only predicate
      as the construction-level guarantee, and say so in the handoff.
- [x] Case G (H1 narrowing, best-effort) *(completed: constructible from Group 9 Case A's non-conforming-heading fixture; no fallback needed)*: if a hard-mode implement candidate whose plan file
      triggers an H1 refusal can be built from the suite's existing hard-mode fixtures (Group 8's
      `mode_hard` shape), assert a cycle in which H1 refuses every candidate increments the
      counter. Same fallback rule as Case F — record the decision rather than inventing fixture
      machinery, and say so in the handoff.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` is the covering check for this single-file test-suite edit, running the selector's full output for that path (test-batch-gate-pending-marker.sh, test-deploy-ledger-lib.sh, test-force-phases.sh, test-gate-out-self-attribution.sh, test-mint-dispatch-seq.sh, test-orchestrate-batch-gate.sh, test-orchestrate-churn.sh, test-orchestrate-context-growth.sh, test-orchestrate-cycle-plan.sh, test-orchestrate-cycle-postflight.sh, test-orchestrate-record-decision.sh, test-resume-scan-nonconformance.sh).

**Scope Hypothesis**: one file, 5 required cases (A-E) plus 2 conditional ones (F, G) whose
constructibility from existing fixtures is a hypothesis, not a fact. Confirm by attempting each
conditional case against the existing fixture groups cited; on failure, take the stated fallback
rather than extending the fixture harness, and report which fallback was taken.

**Files to modify**:

- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` - new group
  covering the convergence guard; no existing group altered

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` passes with
  **all 472 baseline cases still passing** plus every new case added by this phase; zero failures.
- Each of Cases A, B and D asserts `dispatch` empty, a non-empty `deferred`/`blocked` array, and
  the counter value jointly — confirmed by diff read-through.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` passes.
- Group 6's dry-run no-mutation case still passes, confirming Case E's new dry-run guard call
  persists nothing.

---

### Phase 3: Bring the two doc passages asserting the old predicate into agreement [COMPLETED]

**Goal**: no doc states the superseded predicate as a current fact.

**Tasks**:

- [x] Re-read both files immediately before editing (`orchestrate-state-machine.md` is also in a
      concurrently planning sibling's declared `file_scope`); if a foreign uncommitted
      modification or foreign commit is present in either, stop and report it per the territory
      contract rather than proceeding.
- [x] In `context/patterns/batch-orchestration-guardrails.md`, correct the "Relationship to the
      existing convergence guard" paragraph: it currently says the guard watches only the
      self-modifying case and that "the guard's trigger condition is unchanged". Restate it as
      what the guard now does — compares the cycle's emitted dispatch set, so it covers every
      zero-dispatch cause, not only the self-modifying one — while preserving the paragraph's
      actual point, that the forward-progress invariant is a separate, independently detected
      legibility requirement layered on top rather than a widening of the guard.
- [x] In `docs/architecture/orchestrate-state-machine.md`, correct the
      `consecutive_no_dispatch_cycles` field semantics in the invocation-scoped field list: it
      currently reads "increments on any cycle where `eligible_tasks` was non-empty but the
      self-modification gate deferred every member of it". Restate as: increments on any cycle
      where `eligible_tasks` was non-empty and the cycle emitted zero real dispatch rows — from
      any cause, admission defer through acquire-time lock failure, build failure, identity
      mismatch, identical-dispatch halt, or H1 refusal — and resets to 0 on any cycle emitting at
      least one. Note that an aux-only composition counts as zero, consistent with the
      `plan_cache` write guard.
- [x] Keep both edits to the passages named above; do not restructure surrounding sections.
- [x] No task-number references and no record-versioning language ("previously", "no longer",
      "v2", "supersedes") in either file — both land under `agent-system/**`. State the current
      design only.

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: prose

**Tier Justification**: `bash .claude/scripts/verify-deploy.sh --only-gate 3,4` run from the repository root (which holds both the deployed `.claude/` tree and `agent-system/extensions`, so neither gate skips) covers doc-lint and the task-reference lint for these two markdown-only edits.

**Scope Hypothesis**: exactly two files and one passage each. Confirm by re-running
`grep -rn 'convergence_guard\|consecutive_no_dispatch_cycles' --include=*.md
agent-system/extensions/core/` before editing: if it returns a markdown site beyond these two and
`docs/architecture/batch-admit-schema.md` (deliberately excluded as a Non-Goal), that site needs
assessment too.

**Files to modify**:

- `agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md` - the
  "Relationship to the existing convergence guard" paragraph
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - the
  `consecutive_no_dispatch_cycles` field semantics in the invocation-scoped field list

**Verification**:

- Diff read-through confirms every changed hunk is prose within the two named passages.
- `bash .claude/scripts/verify-deploy.sh --only-gate 3,4` (from the repository root) passes.
- `grep -nE 'task [0-9]+|previously|no longer|supersed' ` over the two changed files returns no
  hit introduced by this phase.

---

### Phase 4: Redeploy the source store and close the gate obligation [COMPLETED]

**Goal**: the deployed `.claude/` tree carries the fix, and the orchestration's gate obligation
is discharged or explicitly deferred.

**Tasks**:

- [x] Run `bash .claude/scripts/deploy-headless.sh` from the repository root to regenerate the
      deployed tree from the source store. Treat exit `0`/`3`/`4` as landed; a non-landed exit
      (`1`/`2`) is a blocker to report, not to work around. *(completed: exit 3, landed_verify_red -- landed; see verification notes for the two unrelated fast-gate findings)*
- [x] Confirm byte-identity of the deployed mirror against the source store for all four files
      this task touched: `scripts/orchestrate-cycle-plan.sh`,
      `scripts/tests/test-orchestrate-cycle-plan.sh`,
      `context/patterns/batch-orchestration-guardrails.md`,
      `docs/architecture/orchestrate-state-machine.md` (each `cmp -s` between
      `agent-system/extensions/core/<path>` and `.claude/<path>`).
- [x] Run the scoped touched-path check over this task's whole changed set:
      `bash .claude/scripts/verify-touched.sh` with all four paths in one invocation.
- [x] Run `bash .claude/scripts/tests/test-orchestrate-cycle-plan.sh` against the **deployed**
      copy once, confirming the deployed script and suite agree with the source-store result.
- [x] Record the complete gate set as deferred to the orchestration close (Move 4), not run
      independently here.

**Timing**: 0.5 hours

**Depends on**: 2, 3

**Verification Tier**: full

**Scope Hypothesis**: this task's changed set is exactly the four source-store files Phases 1-3
touched, whose deploy mirrors are the four `.claude/**` paths listed below. Confirm by
`git status --short` plus `git log --name-only` over this task's own commits before deploying: if
a fifth path appears, the byte-identity check list and the `verify-touched.sh` invocation must
both be widened to include it. The sentinel entry is this phase's whole-tree claim, not a real
path.

**Files to modify**:

- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`
- `.claude/scripts/orchestrate-cycle-plan.sh` - regenerated from the source store, never
  hand-edited
- `.claude/scripts/tests/test-orchestrate-cycle-plan.sh` - regenerated from the source store
- `.claude/context/patterns/batch-orchestration-guardrails.md` - regenerated from the source store
- `.claude/docs/architecture/orchestrate-state-machine.md` - regenerated from the source store

**Verification**:

- `deploy-headless.sh` reports a landed outcome (exit `0`/`3`/`4`).
- All four `cmp -s` byte-identity checks pass.
- `bash .claude/scripts/verify-touched.sh` over the four touched paths, in one invocation,
  passes.
- `bash .claude/scripts/tests/test-orchestrate-cycle-plan.sh` (deployed copy) passes with zero
  failures.
- The complete gate set is explicitly deferred to the orchestration close under `/orchestrate`;
  on a standalone, non-orchestrated run instead invoke `bash .claude/scripts/verify-deploy.sh`
  directly here.

---

## Testing & Validation

- [ ] `test-orchestrate-cycle-plan.sh` passes with all 472 baseline cases green plus every case
      added by Phase 2, zero failures, in both the source-store and deployed copies.
- [ ] The regression cases jointly assert `dispatch` empty, a non-empty `deferred`/`blocked`
      array, and an incremented counter — a set the superseded predicate cannot satisfy.
- [ ] The legitimate reset path is covered: a genuinely dispatching cycle still clears the
      counter and emits no convergence stop.
- [ ] `stop_reason="convergence_guard"` is demonstrably reachable from a zero-dispatch cycle
      caused by a downstream exclusion.
- [ ] The dry-run no-mutation invariant still holds with the new dry-run guard call in place.
- [ ] The `plan_cache` write guard's aux-only exclusion is byte-unchanged.
- [ ] `verify-touched.sh` over the four touched paths passes.
- [ ] `verify-deploy.sh --only-gate 3,4` passes for the markdown edits.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` — guard re-sited as a
  function, predicate switched to `out_dispatch_rows`, `stop_message` refreshed
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` — new convergence
  guard group
- `agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md` — corrected
  guard-relationship paragraph
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` — corrected
  field semantics
- Regenerated `.claude/` deploy tree
- `specs/514_convergence_guard_blind_to_zero_dispatch_cycles/summaries/01_*-summary.md`

## Rollback/Contingency

Every phase is a separate commit against one or two files, so a single `git revert` of a phase
commit backs out that phase alone. Before any risky edit, take a non-reverting defensive
checkpoint with `bash .claude/scripts/git-snapshot.sh 514 --no-revert` — never the default
reverting form, which is reserved for a genuine rollback and is additionally forbidden while
sibling dispatches share this working tree.

If Phase 1's re-siting turns out to interact badly with a side-effect block at the terminal emit
path, the fallback is to keep the function definition and the dry-run call site while leaving the
live call site at the position immediately after the live loop's `done`, explicitly re-ordering
the `.cycle_count` write and the marker blocks ahead of it — not to revert to the
`probed_dispatch` predicate.

If Phase 4's deploy does not land, the source-store edits are already committed and correct; the
task reports the deploy failure as a blocker rather than hand-editing `.claude/**` to compensate.
