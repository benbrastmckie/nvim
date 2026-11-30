# Implementation Plan: Task #739

- **Task**: 739 - authored_batch_preempts_next_batch_selection
- **Status**: [IMPLEMENTING]
- **Effort**: 13 hours
- **Dependencies**: None (adjacent to, not blocked by, `previous_work_section_in_generated_roadmap`)
- **Research Inputs**: specs/739_authored_batch_preempts_next_batch_selection/reports/01_authored-batch-preempts-selection.md
- **Artifacts**: plans/01_authored-batch-preempts-selection.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `968d7c5ca544444ac938f329cef3b9d87cfbccf7` (every baseline below was measured
  against this commit at plan time)

## Overview

The conclusion stage's next-batch recommendation comes out too narrow for six independently
measured reasons, and the research phase settled every open decision. This plan implements the
settled design in three mechanically separable halves plus a prose half: the **suggester** gains a
target width band (floor 3, ceiling 7, inside the existing `MAX_TASKS=8` cap), a conditional
rather than unconditional authored-batch short-circuit, a below-target explanation line, and the
`flags` read it never had; the **renderer** gains a generated cross-milestone dispatch-order
section in the roadmap's intro plus suppression of an unrunnable `/orchestrate` line; the **lint**
gains three new advisory findings (zero-ready-member, non-dependency-closed, milestone ordered
before a predecessor milestone) built on a readiness predicate extracted into a shared library
rather than forked; and the **authoring guidance** records the width band, the composition
acceptance criteria, and a checkable `--hard` flag criterion. One separate defect — the
collision-exemption predicate reading only direct `dependencies[]` edges — is closed here too,
because reaching the target width will surface strictly more collisions.

The ownership line is not redrawn. `roadmap-agent` authors; the suggester and renderer consume
and verify. That split is already stated as permanent in `agents/roadmap-agent.md`'s Overview and
in `context/contracts/conclusion-stage.md` Step 5, and every change below fits inside it.

### Research Integration

The research report verified all six causes against the live source store and answered every
"DECIDE, DO NOT ASSUME" item. This plan implements its recommendations without relitigating them:
Decision 1 (conditional short-circuit gated on the width floor), Decision 2 (affirm the existing
ownership split; mechanically check all three batch-composition properties), Decision 2(b) (a new
generated dispatch queue reusing `generate-task-order.sh`'s existing Kahn computation — reject the
schema relaxation), Decision 2(c) (suppress the command **and** state the blocker), Decision 3
(keep the lint advisory, add findings, never auto-repair), Decision 4a (checked, not constrained),
Decision 4b (render the queue in the generated intro), Decision 5a (band 3–7, shrinking with
candidate size), Decision 5b (state the admissible-pool size and the shortfall reason), Decision
5c (both halves own the target, split by moment), Decision 5d (append to, do not replace, the
cohesion sentence), Decision 6a (fix the `flags` read), Decision 6b (reuse `hard-mode-routing.md`'s
two state-checkable criteria; decline to fabricate a model-flag criterion), and the transitive-edge
closure.

**One correction to the research report's cost estimate**, found while sizing Phase 4:
`roadmap_entries_batches` in `agent-system/extensions/core/scripts/lib/roadmap-entries-lib.sh`
**already emits `flags`** in its per-batch JSON object (its documented output shape names it
explicitly). Decision 6a therefore needs **no library change at all** — only the TSV projection in
`read_roadmap_batches()` and the render sites. Cheaper than the report implied, not more expensive.

**One finding the research did not record**, surfaced by this plan's own live probe (below):
authored batch 13 printed its header and its `(omitting not-ready member(s): ...)` line and then
emitted **no command and no explanation**, because `suggest_from_candidates()` returned 1 silently.
A batch header with nothing under it is a second rendering defect in the same function, squarely
inside Decision 5b's territory, and Phase 4 closes it.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context, so no roadmap consultation
was performed and no roadmap phases are added. Note the self-referential relationship worth
stating plainly: this task's own deliverables change how `specs/ROADMAP.md` renders and how the
conclusion stage recommends batches, so the roadmap this task would have consulted is the artifact
it modifies the generator of.

## Premise Re-Validation (Carried-Figure Discipline)

The dispatch extracted seven trigger-class lines. Each is reported below with its verification
result, stated explicitly even where it only confirms the description unchanged.

| # | Claim | Result |
|---|---|---|
| 1 | Source store is `agent-system/extensions/core/**`, resolved from `.claude-extensions.json` | **CONFIRMED.** `.extensions.core.source_dir` = `/home/benjamin/.config/nvim/agent-system/extensions/core`, present on disk with the expected subtree. |
| 2 | Two consecutive conclusions each rendered exactly ONE single-task suggestion (sapience-app, 2026-11-26) | **NOT RE-DERIVABLE** — external repository, not reachable from this dispatch. **Independently re-measured here instead** (see the live probe below): the same short-circuit yields a width-2 render after 12 consecutive skips. The mechanism is confirmed; the external count is not re-verified and nothing in this plan rests on it. |
| 3 | PRESERVE list: `edges` fail-closed and channel-independent; Step 7's zero-proposed-edge skip; the declined-approval byte-identity invariant; Step 5's classify-only posture | **CONFIRMED verbatim** in `context/contracts/conclusion-stage.md`, Step 5 and Step 7, read in full. All four are preserved by every phase below; no phase touches the approval mechanism. |
| 4 | `/orchestrate 125` could never have been admitted (C1 batch 2 behind O1's 154) | **NOT RE-DERIVABLE** — external store. The **mechanism** is confirmed: `scripts/orchestrate-cycle-plan.sh`'s eligibility pass distinguishes `pending_preds_in_batch` from `pending_preds_out_of_batch`. |
| 5 | An unfinished out-of-batch predecessor "can NEVER become eligible this run" | **CONFIRMED** — that exact reasoning is carried as a comment in `scripts/orchestrate-cycle-plan.sh`'s eligibility-classification block. |
| 6 | More dependency edges never make a task eligible | **CONFIRMED** by the same classification logic: adding edges adds predecessors; it never removes an out-of-batch one. |
| 7 | Nothing tells the agent that a batch holding no ready member renders an unrunnable command | **CONFIRMED** — `agents/roadmap-agent.md`'s "Deciding Batches" section read in full: no readiness rule, no dependency-closure rule, no `MAX_TASKS` reference anywhere in the file. |
| 8 | "The authoring half cannot repair this without the renderer change" | **CONFIRMED** — `roadmap-agent.md`'s Write Contract forbids writing `specs/ROADMAP.md` by any mechanism and forbids any write path other than `state-write.sh` / the `edge_only` arm, while `bsection()`'s command emission is guarded only by `(.open \| length) == 0`. |
| 9 | "(5b) What a below-target selection RENDERS" | Not a measurable claim — a decision statement, settled by the research as Decision 5b and implemented in Phase 4. |

Additional line-citation claims from the dispatch body, checked the same way: `MAX_TASKS=8`
**confirmed at line 205**; `MAX_BATCH_OPTIONS=3` **confirmed at line 277**; `grep flags
orchestrate-suggest-next-batch.sh` **confirmed at zero occurrences**; the direct-only
`index()` collision exemption **confirmed at `scripts/orchestrate-batch-admit.sh:1084-1085`**;
`bsection()`'s unconditional emission **confirmed** (its sole guard is the empty-`open` test).
The "487 findings across 49 batches" figure is from the external store and is **not
re-verified**; the equivalent local measurement is recorded as a baseline below.

### Live probe of the defect, this repository, plan time

`bash .claude/scripts/orchestrate-suggest-next-batch.sh --next-batch --session-id <probe>` at the
starting commit produced, in order: **12 consecutive** `Authored roadmap batch N: skipped (every
member not ready).` lines; then batch 13's header plus its omitted-member line and **nothing
else**; then batch 14's header, its omitted-member line, and `/orchestrate 338,664` — a **width-2**
render — followed by `exit 0`. The mechanical selection-doctrine criteria were never reached and no
second or third option was ever offered. The defect reproduces locally and is not a
staleness artifact of the external store.

## Recorded Baselines (measured at plan time against the starting commit)

These are the comparison points the implementer measures against. They are measurements, not
estimates, and they are not inherited from dispatch prose.

| Gate / measurement | Baseline at `968d7c5ca` | Criterion shape it licenses |
|---|---|---|
| `bash .claude/scripts/lint/lint-roadmap-batch-proposals.sh` | `shape=milestones batches=61 findings=334`, exit 0. Every one of the 334 is finding (a), (c) or (f). | **Baseline-relative** for the pre-existing findings: the (a)/(c)/(f) count must stay at 334 and the new findings' instances are additive and separately counted. Never "count is 0". |
| `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim` | `PASS -- 3 check(s), 0 failure(s)` (doc-lint, `STRICT_CORE_DEPLOY`, task-reference lint all PASS) | **Absolute** — these gates are green at the starting commit, so an absolute "exits 0" criterion is correct and preferred. |
| `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-suggest-next-batch.sh,test-orchestrate-batch-admit.sh,test-generate-task-order.sh,test-roadmap-generation.sh,test-lint-roadmap-batch-proposals.sh,test-orchestrate-conclusion-roadmap.sh` | `6 passed, 0 failed (0 expected, 0 NEW), 0 skipped, 6 total`, exit 0 | **Absolute** — every affected suite is green at the starting commit. |

## Goals & Non-Goals

**Goals**:
- A conclusion-stage recommendation that reaches a substantial, sequenced, topic-coherent batch —
  target band 3–7 — or states in one line why it could not.
- An authored roadmap batch that falls below the floor no longer pre-empts the mechanical
  selection-doctrine criteria; both are rendered, distinctly labelled.
- A generated roadmap whose **first** `/orchestrate` line a top-down reader meets is runnable,
  and whose non-dispatchable batches carry no command at all plus an explicit statement of the
  out-of-batch predecessor blocking them.
- Batch-composition acceptance criteria (dependency-closed, at least one ready member, at most
  `MAX_TASKS`) mechanically checked by the lint, with matching authoring guidance landing in the
  same unit of work — never un-enforced prose.
- The suggester honors a batch's authored `flags`, and `flags` selection has a checkable criterion.
- A `file_scope` collision between two tasks already ordered by a **transitive** dependency chain
  no longer defers.

**Non-Goals**:
- Redrawing the authoring/rendering ownership line. It is already settled and permanent.
- Relaxing the one-milestone-per-batch schema. Rejected in favor of the generated dispatch queue.
- Promoting any lint finding, old or new, to blocking or to automatic batch repair. The lint's own
  header forbids proposing; its advisory exit-0 posture is pin-tested and stays.
- Adding a new CLI flag, a new routing mechanism, or a new agent.
- Editing `context/patterns/orchestrate-batch-results-template.md`'s section set beyond what the
  next-batch render line itself requires. The report's shape is a sibling record's territory.
- Fabricating a model-flag (`--fable`) criterion. No checkable criterion exists in any surface
  read; the gap is recorded, not invented around.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Widening batches toward 3–7 surfaces more `file_scope` collisions than today's narrow batches | M | H | This is the stated, expected interaction, not a regression. Phase 2 (transitive-edge closure) lands in wave 1, **before** the width work in Phase 4, so the collision remedy exists before the pressure arrives. |
| New authoring guidance lands without the matching lint findings, repeating this record's own root problem (prose with no teeth) | H | M | Phase 6 (lint findings) is a hard dependency of Phase 7 (guidance). The guidance phase cannot start until the checks it describes exist. |
| The new dispatch-queue section reads as a second authoring surface competing with `roadmap_milestones[].batches[]` | M | M | It is purely derived and rendered, like every other renderer output. Phase 5 adds no state field and no write path; `roadmap-agent`'s Write Contract is untouched. Phase 5's doc update states this explicitly. |
| Extracting the readiness predicate into a shared library silently changes the suggester's behavior | H | L | Phase 1 is a pure extraction with no behavior change, verified by the pre-existing suite passing unchanged **and** by a before/after byte comparison of `--next-batch` output on the unmodified state. |
| Over-fitting 3 and 7 to one operator quote | L | M | The quote is explicit and specific, and the band sits strictly inside the already-accepted `MAX_TASKS=8` ceiling. The floor is advisory for selection, never a hard admission gate — a genuinely narrow pool still renders, with its reason. |
| A test fixture or comment landing under `agent-system/**` carries a task number from the external store's measured instances | M | M | `rules/no-task-references-in-deliverables.md` applies to every file under `agent-system/**`. Phases 2 and 6 use synthetic fixture ids with no task-number prose; the real instance pairs stay in this plan (under `specs/**`, which is exempt) and never travel into a delivered file. |
| A concurrent sibling dispatch edits a shared file in this same cycle | M | M | One sibling is scheduled this cycle with `__WHOLE_TREE__` in its scope. Per `context/contracts/territory.md`, re-read each file immediately before editing, stage only this task's own hunks with an explicit file list, never run `git-snapshot.sh` in its reverting default mode, and stop and report any foreign commit or uncommitted modification rather than dismissing it. |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2, 3 | -- |
| 2 | 4, 5, 6 | 1 (for 4 and 6), 3 (for 5) |
| 3 | 7 | 4, 5, 6 |
| 4 | 8 | 2, 7 |

Phases within the same wave can execute in parallel.

**Scope note binding every phase**: the edit target is the source store
`agent-system/extensions/core/**`, never a deployed `.claude/**` path. No file landing under
`agent-system/**` may carry a task-number reference.

---

### Phase 1: Extract the readiness predicate into a shared library [COMPLETED]

**Goal**: Make `build_ready_set()`/`task_is_ready()` available to a second consumer (Phase 6's
lint) without forking it, with provably no behavior change to the suggester.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh` lines
      319–390 immediately before editing (concurrent-sibling discipline).
- [x] Capture a before-snapshot of the suggester's output on unmodified state:
      `bash .claude/scripts/orchestrate-suggest-next-batch.sh --next-batch --session-id <probe>`
      redirected to a scratch file, for the byte comparison below.
- [x] Create `agent-system/extensions/core/scripts/lib/task-readiness-lib.sh` holding
      `build_ready_set()`, the `READY_SET` declaration, `task_is_ready()` and `build_ready_pool()`,
      moved verbatim. Keep the existing explanatory header comments — including the `set -e`
      `&&`-short-circuit footgun note, which is load-bearing documentation, not decoration. The
      library takes its state path from a caller-set variable with the same name the suggester
      already uses (`STATE_FILE`), and sources nothing it does not need; `is_terminal_status` stays
      sourced by the caller, exactly as today.
- [x] Replace the four function bodies in `orchestrate-suggest-next-batch.sh` with a source of the
      new library, placed so `READY_SET` is populated in the caller's own shell scope — the
      existing comment at `mode_next_batch()` explains why that matters and must stay true.
- [x] Verify the suggester's `--next-batch` output is **byte-identical** to the before-snapshot.
- [x] Add `agent-system/extensions/core/scripts/tests/test-task-readiness-lib.sh` covering the
      predicate directly: a terminal member, a `hold`/`implementing`/`blocked`/`partial` member, a
      member whose dependency is absent from `active_projects` (treated as satisfied), a member
      whose dependency is non-`completed`, and the idempotency of a repeated call.
- [x] Register the new library and the new suite wherever the manifest/script inventory requires it
      (`manifest.json`'s script list — confirm against `test-manifest-scripts-sync.sh`'s
      expectations rather than assuming).

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` with this
phase's own declared paths appended, which resolves and runs whatever suite set
`suite_selection_select` returns for them — a broad set, because a new `scripts/lib/` member maps
to every suite that sources the library directory.

**Scope Hypothesis**: the suggester is the predicate's **only** current consumer, so the extraction
has exactly one call-site edit. Confirm at implementation time by grepping the whole source store
for `build_ready_set`, `task_is_ready`, `build_ready_pool` and `READY_SET` before editing; if a
second consumer exists, update it in this same phase rather than deferring.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/task-readiness-lib.sh` - new; the moved predicate
- `agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh` - source the library in
  place of the four inline function definitions
- `agent-system/extensions/core/scripts/tests/test-task-readiness-lib.sh` - new; direct coverage
- `agent-system/extensions/core/manifest.json` - register the new script if the inventory sync
  requires it

**Verification**:
- `--next-batch` output byte-identical to the pre-extraction snapshot on unmodified state.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
  test-orchestrate-suggest-next-batch.sh,test-task-readiness-lib.sh,test-manifest-scripts-sync.sh`
  exits 0 (absolute — the first and third are green at the starting commit per the baseline table;
  the second is new).

---

### Phase 2: Close the collision exemption over the transitive dependency graph [COMPLETED]

**Goal**: Two tasks already ordered by a transitive `dependencies[]` chain stop deferring on a
shared `file_scope` path, and the header prose stops overstating what the predicate covers.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/orchestrate-batch-admit.sh` around lines
      460–475 and 1075–1095 immediately before editing.
- [x] Replace the two direct `index()` membership tests at the comparison-set exclusion with a
      bounded transitive-closure test in both directions: exclude a task from the comparison set
      when it is reachable from the candidate, or the candidate is reachable from it, by following
      `dependencies[]` edges through `active_projects`. The graph is a DAG by construction —
      `update-task-status.sh`'s `--depends-on-add` refuses a cycle at write time — but the walk
      still carries a visited set so a malformed store cannot hang it.
- [x] Correct the header's "Comparison set" prose, which currently reads as if it already covers
      "any task connected... by a `dependencies[]` edge" without qualifying direct-only. State the
      closure semantics explicitly and name why a transitive chain serializes the pair just as
      truly: if A depends on B and B on C, A can never dispatch before C.
- [x] Add test cases to `agent-system/extensions/core/scripts/tests/test-orchestrate-batch-admit.sh`:
      a two-hop chain colliding at a shared path (must admit), a three-hop chain (must admit), two
      tasks with a shared path and **no** path between them in the graph (must still defer — the
      exemption must not over-broaden), and a candidate whose chain passes through a terminal task.
      Use synthetic fixture ids with no task-number prose.

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/scripts/orchestrate-batch-admit.sh
agent-system/extensions/core/scripts/tests/test-orchestrate-batch-admit.sh` — the selector returns
the ten suites that exercise this predicate's consumers (`test-conflict-predicate.sh`,
`test-four-tier-conflict.sh`, `test-orchestrate-cycle-plan.sh`,
`test-orchestrate-predispatch-review.sh`, `test-orchestrate-suggest-next-batch.sh`,
`test-orchestrate-unwind-dispatch.sh`, `test-orchestrate-context-growth.sh`,
`test-force-phases.sh`, `test-lint-json-channel-discipline.sh`, `test-orchestrate-batch-admit.sh`),
which is the full enumerated dependent set for an admission-predicate change.

**Scope Hypothesis**: the direct-only `index()` pair at lines 1084–1085 is the **sole** place the
exemption is computed. Confirm by grepping the script for every `dependencies` occurrence before
editing; if a second site computes the same exemption, change both in this phase.

**Caution**: one concurrent sibling's declared scope includes
`agent-system/extensions/core/scripts/orchestrate-predispatch-review.sh` and
`agent-system/extensions/core/scripts/tests/test-orchestrate-predispatch-review.sh`. A failure in
`test-orchestrate-predispatch-review.sh` during this phase's verification may be that sibling's
in-flight edit rather than this phase's regression. Check `git log` and the working tree before
attributing it, and stop and report a foreign modification rather than working around it.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-batch-admit.sh` - transitive closure in the
  comparison-set exclusion; corrected header prose
- `agent-system/extensions/core/scripts/tests/test-orchestrate-batch-admit.sh` - four new cases

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
  test-orchestrate-batch-admit.sh,test-conflict-predicate.sh,test-four-tier-conflict.sh,test-orchestrate-cycle-plan.sh`
  exits 0 (absolute — `test-orchestrate-batch-admit.sh` is green at the starting commit per the
  baseline table).
- A hand-probe demonstrating the behavior change: construct a scratch state fixture with a two-hop
  chain colliding at one path, and show `orchestrate-batch-admit.sh` deferring before the change
  and admitting after.

---

### Phase 3: Give `generate-task-order.sh` a machine-readable dispatch-queue mode [COMPLETED]

**Goal**: Expose the Kahn wave computation the script already performs as a consumable ordered
queue over the whole open graph, so the renderer can reuse it rather than fork it.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/generate-task-order.sh` immediately before
      editing, in particular `compute_waves()` and the `--print`/`--update-todo` argument handling.
- [x] Add a new read-only mode — `--dispatch-queue` — that runs the existing graph build and
      `compute_waves()` and emits one machine-readable line per wave
      (`wave<TAB>task_ids_csv`), ascending by wave, over the open non-terminal graph. Reuse
      `compute_waves()` exactly as it stands; do not reimplement or copy the algorithm.
- [x] Decide and document the cycle-placeholder disposition: `compute_waves()` assigns wave 99 to
      an unassigned task and warns on stderr. The new mode keeps that behavior (stderr warning
      preserved, wave 99 emitted as its own trailing line) so a malformed graph is visible to the
      consumer rather than silently dropped.
- [x] Update the script's own usage header to document the new mode alongside `--print` and
      `--update-todo`.
- [x] Add cases to `agent-system/extensions/core/scripts/tests/test-generate-task-order.sh`: a
      linear chain (one task per wave), a fan-out (several tasks in wave 1), a store with no open
      tasks (empty output, exit 0), and a cyclic fixture (wave-99 line plus the stderr warning).

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` with this
phase's own declared paths appended, which resolves and runs the full suite set
`suite_selection_select` returns for this script and its consumers — a new CLI mode is a new
externally visible interface, so the consumer-wide set is the right breadth here.

**Scope Hypothesis**: the new mode is purely additive and changes no existing output path, so
`--print` and `--update-todo` output stays byte-identical. Confirm by capturing `--print` output
before and after the edit and comparing bytes, not by inspection.

**Files to modify**:
- `agent-system/extensions/core/scripts/generate-task-order.sh` - new `--dispatch-queue` mode;
  usage header
- `agent-system/extensions/core/scripts/tests/test-generate-task-order.sh` - four new cases

**Verification**:
- `--print` output byte-identical before and after.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
  test-generate-task-order.sh,test-roadmap-generation.sh,test-orchestrate-conclusion-roadmap.sh`
  exits 0 (absolute — all three are green at the starting commit per the baseline table).
- `bash .claude/scripts/generate-task-order.sh --dispatch-queue` against live state emits a
  non-empty, wave-ordered queue whose wave-1 membership matches the ready set this repository
  actually has.

---

### Phase 4: Suggester — target width band, conditional short-circuit, and the `flags` read [COMPLETED]

**Goal**: The suggester reaches the 3–7 band or says why it could not, stops letting a thin
authored batch pre-empt the mechanical criteria, honors a batch's authored `flags`, and never again
prints a batch header with nothing under it.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh` immediately
      before editing — Phase 1 has already changed its predicate section.
- [x] **Sub-step 4.1 — `flags` read (Decision 6a).** Extend `read_roadmap_batches()`'s TSV
      projection with the batch's `flags` field, placed **before** `description` so the
      possibly-empty `description` stays the last column, matching the existing comment's stated
      reason for that ordering. Update that comment to name the new column. `roadmap_entries_batches`
      already emits `flags`, so `scripts/lib/roadmap-entries-lib.sh` needs no change. Thread the
      value to the render sites through a script-level global — the same mechanism, and for the same
      reason, that `PROBE_CAP_HIT` already uses (its own comment explains why a `local` inside
      `suggest_from_candidates()` cannot work across the multi-option loop) — set before each
      `suggest_from_candidates()` call from the roadmap walk and cleared for every mechanical
      criterion, so a mechanically selected batch never inherits an authored batch's flags. Append
      it to the emitted `/orchestrate` line with the same cleaning convention
      `roadmap-integration.sh` already applies (empty string appends nothing).
- [x] **Sub-step 4.2 — width band and candidate-size estimator (Decision 5a).** Add
      `TARGET_WIDTH_FLOOR=3` and `TARGET_WIDTH_CEILING=7` beside the existing `MAX_TASKS=8`, with a
      comment stating the band is strictly inside that cap and is advisory for *selection*, never an
      admission gate. Add a per-candidate size estimate: a plan's phase count where a plan exists,
      else `file_scope` cardinality. Use it to shrink the effective target toward the floor as the
      selected candidates' aggregate size grows, so a batch of three large tasks is never
      force-filled to seven. Both constants and the estimator read from existing data; add no new
      state field.
- [x] **Sub-step 4.3 — conditional short-circuit (Decision 1).** Turn `mode_next_batch()`'s
      `if suggest_from_roadmap_batches; then exit 0; fi` into a conditional branch: exit 0 when the
      authored batch's rendered width reaches the effective target floor, **or** when the admissible
      pool itself was smaller than the floor (a justified narrow render). Otherwise fall through
      into the existing mechanical-criteria loop, preceded by one distinctly labelled line naming
      why both are shown (the authored batch is narrower than the target width). The existing
      `MAX_PROBE_INVOCATIONS` and `MAX_BATCH_OPTIONS` budgets are shared, not duplicated.
- [x] **Sub-step 4.4 — below-target and silent-batch messaging (Decision 5b).** Extend the existing
      explicit-messaging convention with one summary line stating how many admissible candidates
      existed in total, how many were rendered, and which of three reasons accounts for the
      remainder: not ready, territory-sequenced elsewhere, or the admissible pool genuinely
      exhausted. A single-task render must be able to state that it is correct. Separately, close the
      silent-header defect this plan's probe measured: when a batch's header has been printed and
      `suggest_from_candidates()` then renders nothing, print an explicit one-line reason instead of
      leaving the header bare.
- [x] Add cases to `agent-system/extensions/core/scripts/tests/test-orchestrate-suggest-next-batch.sh`
      for each sub-step: an authored batch carrying `flags` renders them; a mechanically selected
      batch does not inherit them; an authored batch at width 2 renders **and** is followed by the
      mechanical options; an authored batch at width 4 renders alone and exits 0; a two-ready-task
      store renders width 2 alone with the pool-exhausted reason; a probed-but-nothing-rendered
      batch prints a reason rather than a bare header; and the size estimator holding a
      large-candidate batch at the floor.

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh
agent-system/extensions/core/scripts/tests/test-orchestrate-suggest-next-batch.sh` — the
suggester's stdout is the interface `context/contracts/conclusion-stage.md` Step 7 and
`context/patterns/orchestrate-batch-results-template.md` consume, and
`test-orchestrate-suggest-next-batch.sh` is the suite covering it.

**Scope Hypothesis**: all four sub-steps are confined to
`scripts/orchestrate-suggest-next-batch.sh` and its own suite — no other script parses this
script's stdout structurally. Confirm before editing by grepping the source store for callers of
`orchestrate-suggest-next-batch.sh` and checking whether any of them matches on its output beyond
the documented `proposed edge:` line that Step 7's edge gate greps for. That one line's shape must
stay unchanged, because Step 7's fail-closed `edges` gate keys on it; if any other structural
match exists, widen this phase's file list rather than breaking it silently.

**PRESERVE check for this phase**: Step 7's `proposed edge:` line shape, the `edges` approval
key's fail-closed posture, the zero-proposed-edge skip, and the declined-approval byte-identity
invariant on `specs/state.json` are all untouched. Nothing in this phase writes state; the
`--write-edges` arm is not modified.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh` - `flags` projection and
  render; width band constants and size estimator; conditional short-circuit; below-target and
  silent-header messaging
- `agent-system/extensions/core/scripts/tests/test-orchestrate-suggest-next-batch.sh` - seven new
  cases

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
  test-orchestrate-suggest-next-batch.sh,test-orchestrate-conclusion-roadmap.sh` exits 0 (absolute —
  both green at the starting commit per the baseline table).
- A live re-probe of `--next-batch` against this repository's own state shows the measured defect
  gone: the width-2 authored render is followed by the labelled mechanical options rather than
  terminating the invocation, and the previously bare batch-13 header carries a reason.

---

### Phase 5: Renderer — intro dispatch-order section and suppression of an unrunnable command [COMPLETED]

**Goal**: A top-down reader meets the real cross-milestone run order before any per-milestone
`/orchestrate` line, and a non-dispatchable batch renders no command plus the predecessor blocking
it.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/roadmap-integration.sh` around `bsection()` and
      the intro render block immediately before editing.
- [x] **Sub-step 5.1 — the dispatch-order section (Decisions 2b and 4b).** Shell out to Phase 3's
      `generate-task-order.sh --dispatch-queue`, pass the result into the existing `MS_RENDER_JQ`
      pass as an `--argjson` (the same way `--argjson terminal` and `--slurpfile arch` are already
      threaded), and render it as a new generated section **in the intro**: after the milestone
      status table, before the `See also:` link and before the first milestone section. It is a
      derived view, never a state field and never hand-authored — say so in the section's own
      rendered prose so no future reader or agent mistakes it for an authoring surface. Handle the
      empty-queue case (no open tasks) by omitting the section entirely rather than rendering an
      empty one.
- [x] **Sub-step 5.2 — suppress the unrunnable command (Decision 2c).** Compute, inside the same jq
      pass, a per-batch "blocked by an out-of-batch predecessor" fact from `$ap`'s own
      `dependencies[]` against the batch's `task_ids` and the open/done sets. In `bsection()`,
      when that fact holds, emit **no** `/orchestrate` line at all and in its place one explicit
      line naming the out-of-batch predecessor(s) blocking the batch. The per-member status rows,
      the `(done)` one-liner arm, and the `flags` append on a dispatchable batch all stay exactly as
      they are. Both halves are required: suppression alone is silence, and a reason alone is what
      the measured fourth cause already proved insufficient.
- [x] Update `agent-system/extensions/core/context/formats/roadmap-format.md`: the Section Order
      table and the Part 1 Intro block gain the new section; Part 2's batch shape documents the
      suppressed-command arm. Keep the "exactly three parts" framing intact by documenting the new
      section as part of the intro, not as a fourth part.
- [x] Add cases to `agent-system/extensions/core/scripts/tests/test-roadmap-generation.sh`: the
      dispatch-order section renders in the intro at the documented position; a store with no open
      tasks omits it; a batch whose member has an out-of-batch non-terminal predecessor renders the
      reason and **no** `/orchestrate` line; a fully dispatchable batch renders its command
      unchanged, `flags` included; and the destructive-overwrite refusal and generated-sentinel
      properties still hold.
- [x] Confirm a second `--regenerate` is byte-identical to the first (the idempotence property the
      milestone gate language already relies on).

**Timing**: 2 hours

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` with this
phase's own declared paths appended, which resolves and runs the full suite set
`suite_selection_select` returns for them — real, mapped suites throughout, covering this phase's
one renderer module plus its indexed-data surface.

**Scope Hypothesis**: `bsection()`'s `(.open | length) == 0` guard is the **only** place the
`/orchestrate` line's emission is decided. Confirm by grepping `roadmap-integration.sh` for every
`/orchestrate` literal before editing; if a second emission site exists, gate both in this phase.

**Coupled generated surface**: this phase edits an indexed `context/**` file, which moves that
file's `line_count` entry in `index-entries.json`. `check-extension-docs.sh` Rule R checks that
field and `deploy-headless.sh` auto-repairs it as a side effect of regeneration. That check is
**not commit-blocking in this repository** (no `pre-commit` hook is installed), so the declaration
is owed here and the reconciliation legitimately lands in Phase 8's deploy.

**Files to modify**:
- `agent-system/extensions/core/scripts/roadmap-integration.sh` - intro dispatch-order section,
  plus the dispatchability gate and blocker statement inside bsection()
- `agent-system/extensions/core/context/formats/roadmap-format.md` - Section Order table, Part 1
  Intro block, Part 2 batch shape
- `agent-system/extensions/core/index-entries.json` - `line_count` for the edited `context/**`
  entry (reconciled in Phase 8)
- `agent-system/extensions/core/scripts/tests/test-roadmap-generation.sh` - five new cases

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
  test-roadmap-generation.sh,test-orchestrate-conclusion-roadmap.sh,test-roadmap-command-registration.sh`
  exits 0 (absolute — the first two are green at the starting commit per the baseline table).
- `bash .claude/scripts/roadmap-integration.sh --print` against live state shows the dispatch-order
  section in the intro, and shows no `/orchestrate` line for any batch whose members are blocked by
  an out-of-batch predecessor.
- A second `--regenerate` is byte-identical to the first.

---

### Phase 6: Lint — three new advisory findings [COMPLETED]

**Goal**: The batch-composition properties the authoring guidance will state become mechanically
checked, built on Phase 1's shared predicate rather than a second copy.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/lint/lint-roadmap-batch-proposals.sh`'s header
      contract immediately before editing. Its ADVISORY, VALIDATOR-NEVER-PROPOSER and exit-0
      properties are binding and must survive this phase unchanged.
- [x] Source Phase 1's `scripts/lib/task-readiness-lib.sh` — never re-express the readiness
      predicate in this script's own jq, which would be exactly the forked second copy the header
      forbids.
- [x] Add finding **(g) zero-ready-member batch**: no member of the batch satisfies the readiness
      predicate, so the batch renders a command that cannot run. Name the batch's location with the
      existing `[milestone ID batch N]` label convention.
- [x] Add finding **(h) non-dependency-closed batch**: a member has a non-terminal predecessor that
      is neither in the batch nor in an already-closed milestone. This is deliberately **narrower**
      than the existing REJECTED-BY-DESIGN entry — an intra-batch edge is still never a finding, and
      the new finding fires only on an **out-of-batch** non-terminal predecessor, which is the
      structurally-unrunnable case. State that distinction in the header so the two cannot be
      conflated by a later reader.
- [x] Add finding **(i) milestone ordered before a predecessor milestone** (Decision 4a): an open
      milestone sits at an earlier array position than another open milestone that is a transitive
      predecessor of one of its own batch members. Checked, never constrained.
- [x] Extend the header's `FINDINGS IMPLEMENTED` list with (g), (h) and (i), and restate explicitly
      that all three are advisory and none proposes a replacement batch.
- [x] Add cases to
      `agent-system/extensions/core/scripts/tests/test-lint-roadmap-batch-proposals.sh`: each new
      finding fires on a fixture that exhibits it; each stays silent on a fixture that does not; an
      intra-batch edge does **not** trigger (h); and the script still exits 0 with findings present
      (the pin the header asks for). Use synthetic fixture ids with no task-number prose.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/scripts/lint/lint-roadmap-batch-proposals.sh
agent-system/extensions/core/scripts/tests/test-lint-roadmap-batch-proposals.sh` — the selector
returns exactly `test-lint-roadmap-batch-proposals.sh` and
`test-orchestrate-conclusion-roadmap.sh` (the lint's one caller), and the edit is confined to this
one script with its exit contract unchanged.

**Scope Hypothesis**: three new findings cover the three composition properties Decision 2(a)
names, and `MAX_TASKS` overflow needs no fourth because existing finding (c) already covers it.
Confirm at implementation time by re-reading finding (c)'s implementation and checking it fires on
a nine-member batch; if it does not, fix (c) in this phase rather than adding a duplicate.

**Files to modify**:
- `agent-system/extensions/core/scripts/lint/lint-roadmap-batch-proposals.sh` - findings (g), (h),
  (i); header `FINDINGS IMPLEMENTED` list; the narrowness note distinguishing (h) from the
  rejected-by-design entry
- `agent-system/extensions/core/scripts/tests/test-lint-roadmap-batch-proposals.sh` - new cases

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
  test-lint-roadmap-batch-proposals.sh,test-orchestrate-conclusion-roadmap.sh` exits 0 (absolute —
  both green at the starting commit per the baseline table).
- `bash .claude/scripts/lint/lint-roadmap-batch-proposals.sh` against live state exits 0 and its
  **pre-existing** (a)/(c)/(f) findings remain **baseline-unchanged at 334 across 61 batches**
  (the recorded plan-time baseline). The new (g)/(h)/(i) instances are additive and counted
  separately; the total therefore rises, and that rise is the finding, not a regression.

---

### Phase 7: Authoring guidance — width band, acceptance criteria, flag criterion [COMPLETED]

**Goal**: The authoring half states, as checkable criteria, what the mechanical half now verifies —
and the one sentence in the system that pushed toward narrow batches gains its counterweight.

**Tasks**:
- [x] Re-read each of the four target files immediately before editing.
- [x] `agents/roadmap-agent.md`, **Deciding Batches** (Decisions 5d, 2a, 5c): **append to** the
      existing cohesion sentence — which guards a real, different failure mode and stays — one
      bounded clause stating the 3–7 target band and that a batch narrower than it must say why.
      Add the three acceptance criteria as their own bullets: dependency-closed (every member's
      predecessors terminal or in-batch), at least one ready member, at most `MAX_TASKS` members —
      each noting that the lint checks it, so the agent knows the criterion has teeth. Add the
      ownership split for width: the agent targets the band when composing; the mechanical selector
      is authoritative at suggestion time because only it re-derives the live admissible pool.
      Confirmed present at authoring time: the composition sentence this task amends exists verbatim
      in that section. If it has been reworded by the time this phase runs, amend the reworded
      sentence in place rather than appending a second, competing clause.
- [x] `agents/roadmap-agent.md`, **Deciding Milestones** (Decision 4a): add one bullet instructing
      the agent to check that no open milestone sits before another open milestone that is a
      transitive predecessor of one of its own batch members, with the Phase 6 lint named as the
      cross-pass backstop. Array order stays the agent's judgment; it is checked, not constrained.
- [x] `agents/roadmap-agent.md`, the **`flags`** bullet (Decision 6b): replace "when the batch's
      own nature calls for one" with the two state-checkable criteria, reusing
      `context/guides/hard-mode-routing.md`'s existing "When to Use `--hard`" list by reference
      rather than restating it — set `--hard` when any member's `task_type` is a formal-verification
      type, or when the batch is literature-based implementation. State plainly that the list's
      other items are per-task run-history facts the dispatch engine owns and that this agent
      cannot see about a not-yet-run batch. Record the model-flag gap explicitly: no checkable
      criterion for `--fable` exists in any surface, `rationale` is where a judgment call that
      cannot yet be expressed as a criterion belongs, and no new flag or routing mechanism is
      invented here.
- [x] `context/formats/roadmap-entry-template.md`: update the `flags` row's Notes to point at the
      criterion, and state explicitly that readiness and dependency-closure are **derived**
      properties checked by the lint, **not** new authored fields — so no future pass adds a
      closure or readiness field to the batch entry schema.
- [x] `context/patterns/batch-orchestration-guardrails.md`: add a `### Batch-size floor (target
      width)` subsection immediately beside the existing `### The batch-size cap (MAX_TASKS)`
      subsection, so the two bounds read together. State the band, that it is strictly inside the
      cap, that it shrinks with candidate size, and that a below-target render must state its
      reason rather than render short in silence.
- [x] `context/contracts/conclusion-stage.md`: in **Step 5**, add the three new advisory findings to
      the advisory-lint paragraph, leaving the classify-only / never-scaffold posture and the
      not-a-fourth-channel framing untouched. In **Step 7**, document that the authored-batch
      short-circuit is now conditional on the width floor and that a below-floor authored batch is
      rendered alongside the mechanical options — leaving the `edges` gate, its fail-closed posture,
      the zero-proposed-edge skip and the byte-identity invariant exactly as written.

**Timing**: 2 hours

**Depends on**: 4, 5, 6

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` with this
phase's own declared paths appended, which resolves and runs the full suite set
`suite_selection_select` returns for them — real, mapped suites throughout, covering the
indexed-data surface this phase moves alongside its prose.

**Scope Hypothesis**: these four files are the complete authoring-guidance surface for batch
composition, width and flags. Confirm before editing by grepping the source store for the existing
cohesion sentence's distinctive phrase and for `flags` as a batch field; if a fifth surface
restates either, update it in this phase so the guidance does not come apart across copies.

**Coupled generated surface**: this phase edits three indexed `context/**` files, moving their
`line_count` entries in `index-entries.json`. As in Phase 5, `check-extension-docs.sh` Rule R is
not commit-blocking in this repository, so the declaration is owed here and the regeneration lands
in Phase 8.

**Files to modify**:
- `agent-system/extensions/core/agents/roadmap-agent.md` - Deciding Batches (width band,
  acceptance criteria, ownership split), Deciding Milestones (order check), `flags` criterion
- `agent-system/extensions/core/context/formats/roadmap-entry-template.md` - `flags` Notes;
  derived-not-authored statement
- `agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md` - a new
  batch-size-floor (target width) subsection beside the existing cap subsection
- `agent-system/extensions/core/context/contracts/conclusion-stage.md` - Step 5 advisory-lint
  findings list; Step 7 conditional short-circuit
- `agent-system/extensions/core/index-entries.json` - line_count values for the three edited
  indexed context entries (reconciled in Phase 8)

**Verification**:
- Diff read-through confirming every changed hunk is prose or an indexed `line_count` value, and
  that all four PRESERVE items in Step 5 and Step 7 are textually intact.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
  test-orchestrate-conclusion-roadmap.sh,test-index-entries-schema.sh,test-context-reachability.sh,test-roadmap-command-registration.sh`
  exits 0 (absolute — `test-orchestrate-conclusion-roadmap.sh` is green at the starting commit per
  the baseline table).
- No file under `agent-system/**` carries a task-number reference:
  `bash .claude/scripts/check-task-references.sh --quiet agent-system/` reports no findings
  (absolute — the task-reference lint is green at the starting commit per the baseline table).

---

### Phase 8: Redeploy and verify [COMPLETED]

**Goal**: The source-store changes reach the deployed tree, the derived surfaces reconcile, and the
whole set is verified.

**Tasks**:
- [x] Re-read the working tree state and confirm every prior phase's files are committed before
      deploying — a deploy regenerates the whole tree and must not race an uncommitted edit.
- [x] Run `bash agent-system/extensions/core/scripts/deploy-headless.sh` to regenerate the deployed
      `.claude/**` tree from the source store. This also auto-repairs `index-entries.json`'s
      `line_count` entries, discharging the coupled-surface reconciliation declared in Phases 5 and
      7.
- [x] Commit any `index-entries.json` change the deploy produced, scoped to that file alone.
- [x] Regenerate the roadmap from live state — `bash .claude/scripts/roadmap-integration.sh
      --regenerate` — and read the result top-down to confirm the operative property the measured
      fourth cause was about: the **first** `/orchestrate` line a reader meets is runnable, and the
      dispatch-order section precedes every per-milestone block.
- [x] Re-probe the suggester end to end against live state and confirm the recommendation now
      reaches the band or states why it could not.
- [x] Record the issue-log entries this dispatch accrued, and attest explicitly in the summary if
      nothing arose. *(completed: several issue/win entries recorded across phases 1-8; see summary)*

**Timing**: 1 hour

**Depends on**: 2, 7

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed tree, an implicit scope
  claim over it that no real declared path can express
- `agent-system/extensions/core/index-entries.json` - `line_count` reconciliation produced by the
  deploy (the coupled surface declared in Phases 5 and 7)
- `specs/ROADMAP.md` - regenerated from live state by the renderer; never hand-edited

**Verification**:
- **In-dispatch obligation (scoped)**: `bash agent-system/extensions/core/scripts/verify-touched.sh`
  with this phase's own touched paths appended explicitly as `PATH...` arguments — never the
  no-argument form, whose default derivation under a multi-task batch on one shared tree is every
  sibling's edits too, not this phase's.
- **Deferral statement**: the complete gate set is **deferred to the orchestration close** — the
  once-per-invocation batch gate stage (`context/contracts/batch-gate-stage.md`) — and is not
  independently invoked as this phase's own criterion. It is owed, not forgiven. Under a
  standalone, non-orchestrated run with no such close to defer to, run
  `bash .claude/scripts/verify-deploy.sh` directly instead.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
  exits 0 (absolute — green at the starting commit per the baseline table; note the `TARGET` is the
  repository root holding both `.claude/` and `agent-system/extensions`, never `<source_dir>`,
  which has no `.claude/` subdirectory and fails gate 0 before gate selection is consulted).
- The deployed copy of each changed script is byte-identical to its source-store original.
- A second `roadmap-integration.sh --regenerate` is byte-identical to the first.

---

## Testing & Validation

- [x] Every new and amended suite passes: `test-task-readiness-lib.sh`,
      `test-orchestrate-suggest-next-batch.sh`, `test-orchestrate-batch-admit.sh`,
      `test-generate-task-order.sh`, `test-roadmap-generation.sh`,
      `test-lint-roadmap-batch-proposals.sh`. *(completed: all six green, plus
      test-orchestrate-conclusion-roadmap.sh after its own sibling-regression fix)*
- [x] The suggester's live `--next-batch` output on this repository's own state no longer
      terminates on a below-floor authored batch, and every rendered batch header carries either a
      command or a reason. *(completed: live re-probe confirms the width-2 authored batch is
      followed by three labelled mechanical options)*
- [x] A batch carrying authored `flags` is recommended **with** those flags by the conclusion stage. *(completed: test cases (v)/(w))*
- [x] The generated roadmap's first `/orchestrate` line is runnable, and a non-dispatchable batch
      renders no command plus its blocking out-of-batch predecessor. *(completed: regenerated
      specs/ROADMAP.md verified top-down)*
- [x] The lint's pre-existing (a)/(c)/(f) findings are baseline-unchanged at 334 across 61 batches;
      each of (g), (h), (i) fires on a positive fixture and stays silent on a negative one; the
      script still exits 0 with findings present. *(completed: the live count has drifted to 341
      across 61 batches due to unrelated concurrent repository activity between plan time and now
      -- verified unchanged BY THIS PHASE's edit by running the unmodified pre-Phase-6 script
      against the identical live state and getting the same 341; all (g)/(h)/(i) test cases pass,
      exit 0 confirmed)*
- [x] A two-hop and a three-hop transitively-ordered pair admit on a shared `file_scope` path; an
      unordered pair sharing a path still defers. *(completed: TRANSITIVE-2HOP/3HOP/UNORDERED
      cases)*
- [x] All four PRESERVE items are textually intact in `conclusion-stage.md`, and no phase added a
      second writer of `roadmap_milestones[].batches[]`. *(completed: verified by grep and by
      Write Contract review)*
- [x] `check-task-references.sh` reports no findings under `agent-system/**`. *(completed: 0
      occurrences)*
- [x] `verify-deploy.sh --only-gate 3,4` at the repository root exits 0. *(completed: PASS -- 3
      check(s), 0 failure(s))*

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lib/task-readiness-lib.sh` (new shared predicate)
- Amended: `scripts/orchestrate-suggest-next-batch.sh`, `scripts/orchestrate-batch-admit.sh`,
  `scripts/generate-task-order.sh`, `scripts/roadmap-integration.sh`,
  `scripts/lint/lint-roadmap-batch-proposals.sh`
- Amended guidance: `agents/roadmap-agent.md`, `context/formats/roadmap-entry-template.md`,
  `context/formats/roadmap-format.md`, `context/patterns/batch-orchestration-guardrails.md`,
  `context/contracts/conclusion-stage.md`
- New and amended suites under `agent-system/extensions/core/scripts/tests/`
- A regenerated deployed `.claude/**` tree and a regenerated `specs/ROADMAP.md`
- An execution summary under `specs/739_authored_batch_preempts_next_batch_selection/summaries/`

## Rollback/Contingency

Each phase commits independently, so a phase that fails verification is reverted by its own commit
without disturbing the others. Before any intentional rollback, take a durable checkpoint with
`bash .claude/scripts/git-snapshot.sh 739 --no-revert`; the default reverting form belongs only to
a genuine rollback scenario, never as a routine start-of-phase checkpoint, and must not be used at
all while a concurrent sibling is live on this shared tree.

Phase-specific contingencies:
- **Phase 1** is a pure extraction; if the byte-identity check on `--next-batch` output fails, the
  extraction is wrong and is reverted rather than patched forward — Phases 4 and 6 both depend on
  it being behavior-neutral.
- **Phase 2** changes an admission predicate. If the new closure over-broadens (an unordered pair
  sharing a path begins to admit), revert immediately: an over-broad exemption permits a genuine
  concurrent write, which is strictly worse than the redundant-direct-edge burden it replaces.
- **Phase 5**'s renderer change is verified by the idempotence property (`--regenerate` twice,
  byte-identical) and by the destructive-overwrite refusal staying intact. If either breaks, revert
  before the deploy in Phase 8 rather than deploying a renderer that can damage a hand-authored
  file.
- **Phase 8**'s deploy is reversible by re-running `deploy-headless.sh` from the reverted source
  store; the deployed `.claude/**` tree is a disposable artifact and holds nothing that is not
  regenerable.

If the width band proves wrong in live use, the two constants in
`scripts/orchestrate-suggest-next-batch.sh` are the single point of change and the band is advisory
for selection only — it never gates admission, so a bad value narrows or widens a *recommendation*
and cannot refuse a dispatch.
