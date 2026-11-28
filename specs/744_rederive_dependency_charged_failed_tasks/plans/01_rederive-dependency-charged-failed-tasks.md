# Implementation Plan: Task #744

- **Task**: 744 - Re-derive dependency-charged failed_tasks entries instead of trusting them for the life of a session
- **Status**: [IMPLEMENTING]
- **Effort**: 5.25 hours
- **Dependencies**: None declared in `specs/state.json`
- **Research Inputs**: `specs/744_rederive_dependency_charged_failed_tasks/reports/01_rederive-dependency-charged-failed-tasks.md`
- **Artifacts**: plans/01_rederive-dependency-charged-failed-tasks.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

`orchestrate-cycle-plan.sh` charges a task into the per-session `failed_tasks` set when a
dependency verdict says the task can never proceed, then skips that task unconditionally for the
rest of the session — including after the dependency problem is fixed in `specs/state.json`. This
plan adds a provenance tag at the one charge site whose cause is a pure function of current
repository state, re-derives only tagged entries at the top of each cycle (retracting the ones
whose cause is gone), and makes every persisted `failed_tasks` exclusion emit a reasoned
`blocked[]` row every cycle so the batch can never again report `all_terminal` with all three
output arrays empty while a live task sits undispatched. Done when the new regression group
reproduces the measured sequence mechanically, the engine suite is green, the rule is documented
in `orchestrate-state-machine.md`, and the tree is redeployed with a clean verify.

### Research Integration

The research report is adopted in full. Its load-bearing findings drive the phase split:

- The defect is a **placement** bug, not a missing capability: section (a) already reads
  `dependency_lists[$t]` fresh from `specs/state.json` for every task in the batch every cycle,
  strictly before the `failed_tasks` filter in section (c) ever runs. Re-verified at plan time —
  the `continue` sits at `orchestrate-cycle-plan.sh:1701`, the dependency recomputation at
  1711-1757, and the charge at 1758.
- Exactly **five** `.failed_tasks` write sites exist, of which exactly **one** is re-derivable:
  `orchestrate-cycle-plan.sh:1758` (the dependency verdict). The other four
  (`orchestrate-cycle-plan.sh:2122` needs_human; `orchestrate-cycle-postflight.sh:2590`
  off-schema/failed/blocked dispatch; `skill-orchestrate/SKILL.md:290` infra-failure cap;
  `skill-orchestrate/SKILL.md:305` generic `verdict == failed`) are judgments about this
  session's own dispatch history and stay permanent-for-the-session.
- `failed_tasks` is a bare array of task numbers with no cause field, so a blanket re-check is
  unsafe: a task charged by one of the four non-re-derivable sites that happens to have no
  outstanding dependency problem would be wrongly un-charged. Provenance tagging is a
  precondition, not a refinement.
- Part (b) of the defect is closed by emitting a `blocked[]` row every cycle an exclusion
  persists — the pattern the three OTHER exclusion mechanisms in the same script
  (`MAX_INFRA_FAILURES`, the shared cycle-budget pool, the identical-dispatch convergence guard)
  already follow — rather than renaming or splitting the `all_terminal` `stop_reason`, which has
  consumers in `SKILL.md`, `orchestrate-conclusion-roadmap.sh` and
  `orchestrate-state-machine.md`.

### Premise Re-Validation (dispatch-flagged carried figures)

Every figure the dispatch flagged was re-derived at plan time against live source at starting
commit `5a32c3c056c09d3cc866666c1c0e3f096bffddc3`. All confirmed unchanged; none needed
correction.

| Carried claim | Re-derivation result |
|---|---|
| Source store is the edit target; `agent-system/extensions/core/**` | CONFIRMED. `.claude-extensions.json` resolves `core` to `/home/benjamin/.config/nvim/agent-system/extensions/core`. |
| A `failed_tasks` entry is written once and never re-evaluated; the all-terminal check counts a member as done | CONFIRMED in code. `orchestrate-cycle-plan.sh:1683` (`(b)`) and `:1701` (`(c)`) both `continue` on `in_json_array "$t" "$failed_tasks_json"` with no re-derivation anywhere. |
| The charging blocked-row text "a predecessor dependency reached a non-completed terminal status or is itself failed; this task can never proceed" | CONFIRMED verbatim at `orchestrate-cycle-plan.sh:1759`. |
| Five `.failed_tasks` write sites at the lines named in the research report | CONFIRMED verbatim by two independently-shaped greps: `orchestrate-cycle-plan.sh:1758`, `:2122`; `orchestrate-cycle-postflight.sh:2590`; `skill-orchestrate/SKILL.md:290`, `:305`. |
| `suite-classification.data` already classifies `test-orchestrate-cycle-plan.sh` as `integration` | CONFIRMED at `suite-classification.data:171` (`integration`, `invokes:deploy-headless.sh,verify-deploy.sh`). |
| Sibling records #577 and #609 are `not_started` and neither is a dependency of this task | CONFIRMED from `specs/state.json`; this task's `dependencies` is `[]`. Both siblings' declared `file_scope` overlaps this plan's on `orchestrate-cycle-plan.sh`, `test-orchestrate-cycle-plan.sh` and `orchestrate-state-machine.md`. |

One carried claim is CORRECTED, not merely confirmed: the dispatch's VERIFY BY asks for "the
suite classified in `suite-classification.data` as a data edit." No such edit is owed — see
Decisions below.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and no roadmap flag was set; `specs/ROADMAP.md`
was not consulted and is not modified by this plan.

## Goals & Non-Goals

**Goals**:
- Tag a `failed_tasks` entry charged by the dependency verdict with its cause, at the charge site,
  on the per-session multi-task state file.
- Re-derive a dependency-tagged entry at the top of every cycle from current `specs/state.json`,
  retracting it (entry and tag) once its charging cause is gone, so the next cycle of the SAME
  session dispatches the task.
- Keep ONE implementation of the dependency verdict, shared by the re-derivation step and the
  existing eligibility pass.
- Emit a reasoned `blocked[]` row every cycle a `failed_tasks` exclusion persists, for every
  cause, so the batch can never report `all_terminal` with empty `dispatch[]`, `deferred[]` and
  `blocked[]` while a non-terminal task is excluded.
- Reproduce the measured sequence mechanically in `test-orchestrate-cycle-plan.sh`.
- Document which charge sites are reconsidered and which are permanent-for-the-session.

**Non-Goals**:
- Changing the charging RULES for any cause (the opposite half of the field, owned elsewhere).
- Touching the `needs_human` charge site at `orchestrate-cycle-plan.sh:2122` — its remedy is
  entangled with an aux-revision timing problem and is a sibling record's claimed territory.
- Changing `orchestrate-cycle-postflight.sh` or `skill-orchestrate/SKILL.md` charge behavior;
  sites C/D/E stay permanent-for-the-session by design.
- Renaming, splitting, or adding a `stop_reason` value.
- Adding an operator-facing `--clear-failed`/`--retry` flag.
- Making `failed_tasks` wholesale ephemeral.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A loosely-gated re-check un-charges entries from the four non-re-derivable causes that happen to have no dependency problem, trading this silent bug for a different one | H | M | Gate retraction strictly on the provenance tag's value. Phase 4 Case D pins the negative: an untagged member with `dependencies: []` is never retracted. |
| A second copy of the dependency predicate drifts from the first — the exact surface this defect already demonstrates | H | M | Phase 2 extracts the predicate into one function before Phase 3 calls it; no inline copy is ever written. |
| Extracting the predicate silently changes eligibility behavior | H | L | Phase 2 is a pure refactor with no behavior change; its gate is the existing engine suite green with zero fixture edits. Any fixture that needs editing in Phase 2 is a signal the refactor changed behavior, not a signal to edit the fixture. |
| A retracted predecessor is not seen by its dependent in the same cycle, so a chain takes N cycles and emits a misleading "predecessor failed" row meanwhile | M | M | Phase 3 iterates retraction to a fixed point, bounded by the `failed_tasks` member count. Phase 4 Case E pins it. |
| `verify-touched.sh` resolves `run-all.sh` through the DEPLOYED mirror, so it cannot exercise a source-store edit until a redeploy lands — an in-phase check could pass against stale code | H | H (measured, see Decisions) | Phases 1-4 name the source-store `run-all.sh --only` pass directly as their in-phase check; `verify-touched.sh` is reserved for Phase 5, after the redeploy. |
| Sibling records #577/#609 later schedule concurrent work on the three shared files | M | L | Both are `not_started` and neither is dispatched this cycle. Re-check their live status before editing; if a later batch schedules them together, add a dependency edge and run as a sequence rather than excluding one. |
| The in-session plan cache replays a prior composition verbatim, making a same-session multi-cycle fixture assert nothing | M | M | A cycle that builds zero real dispatch rows never writes `plan_cache`, so the measured sequence's first cycle leaves no cache; where a fixture's first cycle DOES dispatch, pass `--no-plan-cache` (or `del(.plan_cache)` between runs, the Group 18 idiom). Phase 4 states which each case uses. |

## Decisions

- **Scope the fix to the dependency charge site only.** `orchestrate-cycle-plan.sh:1758` is the
  one write site that is a pure function of durable repository state. The other four are
  judgments about this session's own dispatch history and are left exactly as they are.
- **Retraction is gated on `has_failed_pred` alone, not on the dangling or out-of-batch
  predicates.** Those two conditions never charged `failed_tasks` at any site, and each already
  emits its own reasoned `blocked[]` row inside section (c)
  (`orchestrate-cycle-plan.sh:1762-1778`). A task retracted from `failed_tasks` while still
  carrying a dangling edge therefore stays fully visible — it just stops being counted as done by
  the all-terminal check, which is the behavior this record exists to produce. The research
  report's recommendation 2 phrased the condition more conservatively ("no longer
  `has_failed_pred` and no longer dangling/out-of-batch-pending"); this plan deliberately
  narrows it to the charging cause and records the reason here.
- **The re-derivation lives inline in `orchestrate-cycle-plan.sh`, in a new step between sections
  (a) and (b), not in a separate reconcile script.** The data (`dependency_lists`) and the only
  consumer of the retraction decision (this script's own eligibility pass) are already in the
  same process in the right order; a separate script would need its own copy of the predicate,
  which is the drift surface this defect demonstrates. The step must sit before (b), not inside
  (c), because (b)'s `emit_and_exit` fires before (c) ever runs on a fully-terminal-or-failed
  batch — the exact measured case.
- **No `suite-classification.data` edit is owed.** The dispatch's VERIFY BY asks for the suite to
  be "classified in `suite-classification.data` as a data edit", which presumes a new suite file.
  `test-orchestrate-cycle-plan.sh` already has a row there (`:171`, `integration`,
  `invokes:deploy-headless.sh,verify-deploy.sh`), re-verified at plan time, and this plan extends
  that existing suite rather than creating a new file. The implementer adds no row. If a future
  change splits the new group into its own file, that file needs a row at that time.
- **No new `stop_reason` value and no operator escape hatch.** Part (b) is closed by the
  `blocked[]`-row-every-cycle convention the script's three other exclusion mechanisms already
  use; `all_terminal` keeps its current name and its external consumers are untouched. Once the
  dependency cause re-derives correctly, the measured incident's workaround (mint a fresh session
  id) is no longer needed for it, and the four remaining causes are deliberately
  permanent-for-the-session with that same documented escape already available.
- **`verify-touched.sh` cannot be the in-phase check for a source-store code edit.** Measured at
  plan time: invoked at its source-store path over this plan's three touched paths, it printed
  `Mode: deployed (scripts root: /home/benjamin/.config/nvim/.claude/scripts)` and ran the
  deployed mirror's suites. Its own dual-mode resolver prefers `<root>/.claude/scripts/tests/run-all.sh`
  over the source-store copy, so a source-store edit is invisible to it until a redeploy lands.
  Under plan-format.md's "Unmappable criterion" rung, Phases 1-4 therefore run the covering check
  directly against the source store, and Phase 5 runs `verify-touched.sh` itself after the
  redeploy. **The source-store-equivalent invocation, used verbatim by every one of Phases 1-4**
  (`$PATHS` is that phase's own `Files to modify` set, minus any `__WHOLE_TREE__` sentinel):

  ```bash
  # 1. Resolve the covering suite set the same way verify-touched.sh does -- the FULL selector
  #    output, never a hand-picked subset.
  source agent-system/extensions/core/scripts/lib/suite-selection-lib.sh
  SUITES=$(suite_selection_select $PATHS | paste -sd, -)
  # 2. Run it against the SOURCE STORE: run-all.sh's own location-based mode detection resolves
  #    this path to source-store mode, so the freshly edited file is what gets exercised.
  bash agent-system/extensions/core/scripts/tests/run-all.sh --only "$SUITES"
  ```

  Running the full selector output rather than a hand-picked `--only` list is what keeps the
  direct run equivalent to the check the Tier Justification names; a narrower list would be a
  weaker claim than the tier requires.

### Measured Baseline (starting commit `5a32c3c056c09d3cc866666c1c0e3f096bffddc3`)

Measured at plan time, recorded here so the implementer compares against a number this plan
committed to:

- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md`
  → **GREEN**: `29 passed, 0 failed (0 expected, 0 NEW), 0 skipped, 29 total`; `0 owed, 0
  no-suite-by-class` across 3 touched paths. The selector returned 27-29 real suite basenames and
  **no `__FULL_SWEEP__` sentinel** for every path set in this plan.
- `bash agent-system/extensions/core/scripts/verify-deploy.sh --skip-slow`
  → **NOT MEASURABLE at plan time, by design.** It returned, without running a gate:
  `DEFERRED: a batch-gate-pending marker exists and this invocation is unfiltered -- the complete
  gate set is already owed to that session's own once-per-invocation batch-gate stage.` This is
  the correct behavior, not a gate failure: the complete set is owed once per `/orchestrate`
  invocation and is discharged at the orchestration close. No number is invented for it here, and
  no phase criterion below rests on one. `--override-batch-gate-deferral` is explicitly NOT used —
  this dispatch is not that session's discharger.

Because the narrowed gate is GREEN at the starting commit, every phase's criteria below are
phrased ABSOLUTELY (exit 0, zero failures), which plan-format.md names as correct and preferred
in that case. No baseline-relative wording is used or needed for it. The one gate that could not
be measured is the complete set, which no phase criterion asserts a result for — it is deferred,
per the non-negotiable invariant.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |

Phases within the same wave can execute in parallel. This plan is fully sequential: every phase
edits `orchestrate-cycle-plan.sh` or depends on its final shape, so no two phases may run
concurrently on the shared tree.

---

### Phase 1: Provenance tag at the dependency charge site [COMPLETED]

**Goal**: The per-session multi-task state file records, at charge time, that a `failed_tasks`
entry's cause was the dependency verdict — the precondition every later phase depends on.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` immediately before
      editing (a sibling task is dispatched this same cycle on this shared tree). *(completed)*
- [x] Add `| .failed_tasks_cause //= {}` to the `mt_json` initialization filter, adjacent to the
      existing `| .failed_tasks //= []` line, so the field is a map keyed by task-number string.
      *(completed)*
- [x] At the dependency charge site, extend the existing single `mt_set` call so the same write
      that appends the task number also sets `.failed_tasks_cause[$t] = "dependency"`. One write,
      not two — the entry and its provenance must never be able to disagree. *(completed)*
- [x] Add a short comment at the charge site stating that this is the one re-derivable cause, that
      the tag is what gates re-derivation, and that an untagged entry is permanent-for-the-session.
      *(completed)*
- [x] Verify by inspection that the four other write sites are untouched and therefore write no
      tag: an absent key reads as JSON `null`, which never equals `"dependency"`, so those causes
      are fail-safe-permanent with no edit to them at all. *(completed: confirmed SKILL.md:290,305
      and orchestrate-cycle-postflight.sh:2590 and orchestrate-cycle-plan.sh:2130 all untouched)*

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh`, run over this phase's `Files to modify` set, is the covering check for this one-file edit; the Decisions entry on its deployed-mirror resolution gives the source-store-equivalent invocation the implementer runs in its place before a redeploy has landed.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - add `failed_tasks_cause` to the state-file initialization filter and write the `"dependency"` tag in the dependency charge site's existing `mt_set` call

**Verification**:
- `bash -n agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` exits 0.
- The source-store-equivalent invocation from Decisions, over this phase's `Files to modify` set,
  exits 0 with zero failures (the selected suites are green at the starting commit — 29 passed,
  0 failed; this phase must not regress them). The command's exit status is checked, never only a
  diff of its stdout.
- `grep -c 'failed_tasks_cause' agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh`
  reports at least 2 (the initialization and the charge-site write) — a count to confirm at
  implementation time, not a fact asserted here.

---

### Phase 2: Extract the dependency verdict into one shared function [COMPLETED]

**Goal**: The dependency predicate exists exactly once in the script, callable from both the
eligibility pass and the re-derivation step Phase 3 adds — so no second copy can ever drift.

**Tasks**:
- [x] Re-read the file immediately before editing. *(completed)*
- [x] Extract the dependency-recomputation block in section (c) — the `while IFS= read -r d` loop
      that computes `has_failed_pred`, `all_preds_done`, `dangling_preds`,
      `pending_preds_in_batch` and `pending_preds_out_of_batch` from `dependency_lists[$t]` — into
      one shell function defined before section (b). *(completed: compute_dependency_verdict())*
- [x] Have the function take the task number and read the same inputs the inline block reads
      (`dependency_lists`, `failed_tasks_json`, `task_args`, `lookup_project`,
      `is_terminal_status`), setting its five results as named globals the caller reads — the
      mechanism the surrounding code already uses — so the extraction is mechanical rather than a
      rewrite. Follow the helper-function placement convention this script already uses for its
      other sourced/local helpers. *(completed)*
- [x] Replace the inline block in section (c) with a call to the function, leaving every branch
      that consumes its results (the charge, the dangling row, the out-of-batch row, the
      `all_preds_done` skip) byte-for-byte as it is. *(completed)*
- [x] Document on the function that it is the single source of truth for the dependency verdict,
      naming its two callers. *(completed)*
- [x] Confirm NO fixture in `test-orchestrate-cycle-plan.sh` needed editing. If one did, treat
      that as evidence the extraction changed behavior and revert rather than adjusting the
      fixture. *(completed: git diff on the suite file is empty)*

**Timing**: 0.75 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh`, run over this phase's `Files to modify` set, is the covering check for this one-file pure refactor; the Decisions entry on its deployed-mirror resolution gives the source-store-equivalent invocation the implementer runs in its place before a redeploy has landed.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - hoist the section (c) dependency-recomputation block into one function defined before section (b); call it from section (c)

**Verification**:
- `bash -n agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` exits 0.
- The source-store-equivalent invocation from Decisions, over this phase's `Files to modify` set,
  exits 0 with zero failures AND this phase's diff contains zero edits to the suite file — a pure
  refactor that needed a fixture change is not a pure refactor.
- `git diff -- agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` is empty
  for this phase.

**Verification note**: the inline scoped `--only` run reported `test-git-commit-scoped.sh` as a
NEW failure (26/27). Re-run standalone (no `--only` concurrency with the other 26 suites), it
passed 93/93. This script's own git-commit-dependent suite is sensitive to concurrent sibling
commits landing on this shared working tree mid-batch; the standalone green re-run is treated as
this phase's real result, not the inline run's transient collision.

---

### Phase 3: Re-derive tagged entries, retract the cleared ones, and reaffirm every persisted exclusion [COMPLETED]

**Goal**: A dependency-tagged `failed_tasks` entry whose cause is gone is retracted at the top of
the cycle and the task is dispatched; every exclusion that persists emits a reasoned `blocked[]`
row that cycle, so no cause can produce an empty-output `all_terminal`.

**Tasks**:
- [x] Re-read the file immediately before editing. *(completed)*
- [x] Add a new step between sections (a) and (b) — placed there specifically because (b)'s
      `emit_and_exit` fires before section (c) ever runs on a fully-terminal-or-failed batch,
      which is the measured case. *(completed: new "(a3)" step, textually just after
      compute_dependency_verdict()'s definition and before the "(b)" banner)*
- [x] For each task in `task_args` that is non-terminal AND in `failed_tasks`: if
      `.failed_tasks_cause[<task>]` is `"dependency"`, call Phase 2's function and, when
      `has_failed_pred` is false, delete both the `failed_tasks` entry and its
      `failed_tasks_cause` key. Leave every other member untouched. *(completed)*
- [x] Iterate that pass to a fixed point, bounded by the number of `failed_tasks` members, so a
      dependent whose charged predecessor is retracted in this same cycle is retracted too rather
      than waiting a cycle and emitting a misleading "predecessor failed" row. *(completed)*
- [x] Re-read `failed_tasks_json` from the in-memory state after the fixed point and `mt_save`, so
      sections (b), (c) and the circuit breaker all see the retracted set. *(completed)*
- [x] For every member still excluded after the fixed point, append a `blocked[]` row, mirroring
      the shape the three other exclusion mechanisms in this script already use: a
      dependency-tagged entry reaffirms with the same reason text the charge site emits; an
      untagged entry gets a row naming `failed_tasks` as the exclusion and the fresh-session
      remedy. Emit at most one row per task per cycle — section (c)'s own `continue` on a
      `failed_tasks` member already prevents a second row from the charge site. *(completed)*
- [x] Add a comment recording that re-derivation is gated strictly on the tag, that an untagged
      entry is permanent-for-the-session by design, and that the reaffirmation row is what keeps
      `all_terminal` from being a silent success verdict. *(completed)*
- [x] Emit a one-line stderr notice when a retraction actually fires, so an operator can see the
      engine un-charge a task rather than inferring it from a dispatch appearing. *(completed)*

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh`, run over this phase's `Files to modify` set, is the covering check for the changed engine plus the one enumerated direct dependent that reads the same multi-task state file; the Decisions entry on its deployed-mirror resolution gives the source-store-equivalent invocation the implementer runs in its place before a redeploy has landed.

**Scope Hypothesis**: This phase is hypothesized to touch exactly one file and to need no change to `orchestrate-cycle-postflight.sh` or `skill-orchestrate/SKILL.md`, because neither reads `failed_tasks_cause` and an absent key is fail-safe-permanent there (carried from the research report's five-write-site classification table, re-derived at plan time). Confirm by grepping both files for `failed_tasks_cause` after this phase and finding zero hits; if either turns out to need the field, record the widened scope rather than silently editing beyond the declared set. **Confirmed**: zero hits in both files; scope stayed exactly one file.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - add the re-derivation/retraction step between sections (a) and (b), with fixed-point propagation and a reaffirmation `blocked[]` row for every persisted exclusion

**Verification**:
- `bash -n agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` exits 0.
- The source-store-equivalent invocation from Decisions, over this phase's `Files to modify` set,
  exits 0 with zero failures. Exit status is checked, not only stdout. The selector's output for
  this path already includes `test-orchestrate-cycle-postflight.sh`, the enumerated direct
  dependent this phase's `interface` tier is declared against.
- Group 10 Case I still passes unchanged — it pre-seeds `failed_tasks: [1002]` with no cause tag
  and asserts `stop.reason == "all_terminal"`, so it is the live proof that an untagged entry is
  still not retracted. Its `all_terminal` assertion must survive; only a new `blocked[]` row
  accompanies it.

---

### Phase 4: Regression group reproducing the measured sequence [COMPLETED]

**Goal**: The measured sequence — charge, fix the cause, run the next cycle in the SAME session —
is pinned mechanically, together with the negative cases that keep the fix from becoming a blanket
re-check.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh`
      immediately before editing; append a new group after the last existing group rather than
      inserting among them. *(completed: appended as Group 42, confirming the Scope Hypothesis's
      predicted group number)*
- [x] Build the group on the two idioms already in this suite: Group 10 Case I's literal `jq -n`
      pre-seed of `.orchestrator-multi-state-{session}.json`, and Group 18's same-`--session`
      multi-`run_sut` sequence with `write_state` rewriting `specs/state.json` between calls.
      *(completed)*
- [x] **Case A (the measured sequence)**: a task whose only dependency is a record in a
      non-completed terminal status. Cycle 1: assert a `blocked[]` row naming the predecessor
      reason, assert the task is in the state file's `failed_tasks`, and assert
      `failed_tasks_cause` tags it `"dependency"`. Then `write_state` with the blocking cause
      removed. Cycle 2, SAME session: assert the task is dispatched, assert `stop.reason` is not
      `all_terminal`, and assert both the `failed_tasks` entry and its `failed_tasks_cause` key
      are gone. *(completed)*
- [x] **Case B (the silence is closed)**: a batch of one terminal task plus one non-terminal task
      pre-seeded into `failed_tasks` with NO cause tag. Assert `blocked[]` carries a row for the
      excluded task naming `failed_tasks` — i.e. the output is not the measured all-empty triple —
      and assert `stop.reason` is still `all_terminal` (the entry is genuinely unretractable, so
      the verdict is correct; only the silence was the defect). *(completed)*
- [x] **Case C (reaffirmation, not retraction)**: a dependency-tagged entry whose blocking cause is
      still present. Assert the row is re-emitted on the second cycle of the same session and the
      entry stays charged. *(completed)*
- [x] **Case D (provenance gating — the unsafe-blanket-recheck negative)**: a non-terminal task
      pre-seeded into `failed_tasks` with no cause tag AND with `dependencies: []`, so a
      tag-blind re-check would pass and wrongly retract it. Assert it stays charged and
      undispatched, with a reaffirmation row. *(completed)*
- [x] **Case E (fixed-point propagation)**: two dependency-charged tasks, the second depending on
      the first. Remove the first's blocking cause and assert BOTH are retracted in the SAME
      cycle, not one cycle apart. *(completed)*
- [x] **Case F (the dispatch's second assertion, explicitly)**: a batch containing a live,
      non-terminal, non-charged task never reports `stop.reason == "all_terminal"`. *(completed)*
- [x] For any case whose first cycle builds a real dispatch row, pass `--no-plan-cache` (or
      `del(.plan_cache)` between runs, the Group 18 idiom) so the second cycle genuinely
      recomposes instead of replaying cycle 1's output verbatim. State in a comment which
      mechanism each case relies on and why. *(completed: Cases A, C, E carry `--no-plan-cache`
      with a comment on why it is defensive-only in each; Cases B, D, F need no second cycle)*
- [x] Add a header comment on the group recording that it is a regression guard for the measured
      sequence and naming the three invariants it pins (tagged entries re-derive, untagged entries
      do not, no exclusion is silent). *(completed)*
- [x] Add no row to `suite-classification.data` — the suite is already classified there; see
      Decisions. *(completed: no edit made)*

**Timing**: 1.5 hours

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh`, run over this phase's `Files to modify` set, is the covering check for this suite-only edit; the Decisions entry on its deployed-mirror resolution gives the source-store-equivalent invocation the implementer runs in its place before a redeploy has landed.

**Scope Hypothesis**: Six cases in one new group in one file is the estimate; the group number is whatever follows the suite's current last group (41 at plan time) and must be read off the file at implementation time rather than hardcoded from this plan. Confirm the case count and the group number against the file as written, and record any divergence.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` - append the new regression group (Cases A-F) exercising re-derivation, retraction, provenance gating, fixed-point propagation, and the closed all-terminal silence

**Verification**:
- `bash -n agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` exits 0.
- The source-store-equivalent invocation from Decisions, over this phase's `Files to modify` set,
  exits 0 with zero failures, and the new group's cases appear as PASS lines in its output — a
  silent zero-assertion group is not a pass.
- Non-vacuousness: confirm Case A fails when Phase 3's re-derivation step is stubbed out (revert
  it temporarily, observe the case go red, restore). A regression case that passes against the
  unfixed engine asserts nothing.

**Verification note**: the first full-suite run after appending Group 42 exited 1 with 19
failures starting at Group 26 (unrelated file region), several naming a literal
`ERROR: ... jq is not available.` on stderr. `command -v jq` succeeded immediately afterward and
an identical, unmodified re-run of the full suite passed 512/512, including all 16 Group 42
assertions — diagnosed as transient concurrent-sibling resource contention under this multi-task
batch (the same class of flake Phase 2 recorded for `test-git-commit-scoped.sh`), not a
regression from this phase's edit. Non-vacuousness was then confirmed by wrapping Phase 3's
`(a3)` step in `if false; then ... fi`: the full suite re-run went to 503 passed, 9 failed, with
Cases A (3 assertions), B (1), C (1), D (1) and E (2) all correctly going RED. The guard was
removed and `git status --porcelain` on `orchestrate-cycle-plan.sh` confirmed byte-identical to
the committed Phase 3 state before the final `bash -n` re-check.

---

### Phase 5: Document the rule, redeploy, and close the gate [COMPLETED]

**Goal**: A future reader can see from the architecture document which charge sites are
reconsidered and which are permanent, the new state field is in the schema reference, and the
source-store change is live in the deployed tree with a clean verify.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md`
      immediately before editing. *(completed)*
- [x] In the existing "What may be charged to `failed_tasks`, and by whom" section, add a third
      constraint alongside the two already there: a dependency-derived entry is RE-DERIVED from
      current `specs/state.json` at the top of each cycle and retracted once its cause is gone,
      while every other cause is permanent-for-the-session because it is a judgment about this
      session's own dispatch history. Enumerate the five charge sites by script and condition,
      naming which is reconsidered — so the classification does not have to be re-derived by the
      next reader. *(completed)*
- [x] In the same section, state the reaffirmation rule: a persisted exclusion emits a reasoned
      `blocked[]` row every cycle, the same convention the script's three other exclusion
      mechanisms follow, which is why `all_terminal` can no longer be reported with all three
      output arrays empty while a non-terminal task is excluded. *(completed)*
- [x] In the `mt_state_file` field reference, add `failed_tasks_cause: {}` to the enumeration
      beside `failed_tasks: []`, describing it as a map from task-number string to charging cause,
      written only by the dependency charge site and read only by the re-derivation step.
      *(completed)*
- [x] Confirm both edit targets exist before editing (they did at plan time: the "What may be
      charged" section and the `mt_state_file` field reference are both present in this file). If
      either has moved or been restructured by sibling work, place the content in whatever section
      now owns that subject rather than recreating a heading. *(completed: both present unchanged)*
- [x] Use no task-number reference and no record-versioning language anywhere in the deliverable
      edits (`rules/no-task-references-in-deliverables.md`,
      `rules/no-record-versioning-in-deliverables.md`): state the current design only, with no
      "previously", "no longer", or "supersedes" framing. *(completed: check-task-references.sh
      and check-record-versioning.sh both run clean against the new text; see Verification note)*
- [x] Redeploy the source store: `timeout 540 bash agent-system/extensions/core/scripts/deploy-headless.sh`
      run with a Bash tool timeout of 600000 ms, per the bounded-wait idiom in
      `context/patterns/external-process-wait.md` Rule 1. Treat its inline verify result as a
      required output, not an aside. *(completed: RESULT=landed_verify_red, exit 3 -- a documented
      LANDED outcome; see Verification note for the attribution)*
- [x] Run the scoped touched-path check over this task's own paths and record its verdict.
      *(completed: 29 passed, 0 failed, 0 owed, exit 0)*
- [x] Record explicitly, in the phase's closing notes, that the complete gate set is deferred to
      the orchestration close rather than independently run here. *(completed below)*

**Timing**: 1 hour

**Depends on**: 4

**Verification Tier**: full

**Files to modify**:
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - add the re-derivation rule and the five-site reconsidered/permanent classification to the existing "What may be charged to `failed_tasks`, and by whom" section, the reaffirmation-row rule to the same section, and `failed_tasks_cause` to the `mt_state_file` field reference (both target sections confirmed present at plan time)
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`, an implicit scope claim over the entire deployed tree that no real declared path expresses

**Verification**:
- `deploy-headless.sh` reports a LANDED outcome — exit `0`, `3`, or `4`
  (`RESULT=landed_verify_skipped`), all three of which that script documents as landed; exits `1`
  and `2` are the not-landed outcomes. Its exit status is checked, not only its stdout.
- If `deploy-headless.sh`'s own inline `verify-deploy.sh --skip-slow` pass DEFERS with
  `a batch-gate-pending marker exists and this invocation is unfiltered`, that deferral is the
  EXPECTED outcome under `/orchestrate` (measured at plan time — see Measured Baseline) and is not
  a gate failure: the complete set is owed to the orchestration close. Do NOT pass
  `--override-batch-gate-deferral` to force it; the scoped touched-path check below is this
  phase's own discharge.
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md`
  exits 0 with zero failures — absolute wording, correct here because this gate was measured GREEN
  at the starting commit (29 passed, 0 failed, 0 owed; see Measured Baseline).
- `bash .claude/scripts/check-task-references.sh agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md`
  reports no finding, exit status checked.
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  above; the complete gate set is owed once per invocation and is DEFERRED to the orchestration
  close (`context/contracts/batch-gate-stage.md`), never forgiven and never independently
  re-invoked here. A standalone, non-orchestrated run of this phase instead runs
  `bash .claude/scripts/verify-deploy.sh` directly.

**Verification note**: `deploy-headless.sh`'s inline verify did NOT defer this time (a
batch-gate-pending marker was present on disk, but the inline pass still ran the fast-gate
battery rather than short-circuiting on it) — this differs from the Measured Baseline's own
standalone `verify-deploy.sh --skip-slow` run, which did defer; the two call sites are not
guaranteed to behave identically, and this plan's Verification bullet above already phrased the
deferral as conditional ("if ... DEFERS") rather than certain. The fast-gate run reported
`RESULT=landed_verify_red` (exit 3) both times it was run, in both runs failing exactly 1 of 41
checks: gate24 (`lint-dead-command-recommendations.sh`) killed on its own 30s timeout, with the
gate framework's own `[CONTENTION]` annotation reporting entry/kill-time system load of
8.93/6.64 and 9.43/6.87 respectively (both well over its own >= 2.0 contention threshold) under
this multi-task batch's concurrent sibling load. Gate24 scans the whole corpus for dead command
recommendations and has no relationship to any file this task touched. Exit 3 is one of the
three documented LANDED outcomes this phase's Verification bullet names, so the criterion is
satisfied; the scoped touched-path check immediately below is this phase's real discharge and it
is fully clean (29 passed, 0 failed, 0 owed, exit 0).

---

## Testing & Validation

- [ ] `bash -n` clean on both edited shell files.
- [ ] The source-store-equivalent invocation from Decisions, over the union of every phase's
      `Files to modify` set, exits 0 with zero failures against the source store.
- [ ] The new regression group's Case A fails against a stubbed-out Phase 3 and passes with it in
      place (non-vacuousness demonstrated in both directions).
- [ ] Group 10 Case I's `all_terminal` assertion still passes, proving an untagged entry is still
      never retracted.
- [ ] `deploy-headless.sh` reports a LANDED outcome (exit `0`, `3`, or `4`); an inline-verify
      batch-gate deferral is expected under `/orchestrate` and is not a failure.
- [ ] `verify-touched.sh` over this task's three paths exits 0 with zero failures after the
      redeploy.
- [ ] No task-number reference and no record-versioning language in any file landing under
      `agent-system/**`.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` — `failed_tasks_cause` schema
  field, the tagged charge, the extracted dependency-verdict function, and the
  re-derivation/retraction/reaffirmation step.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` — the new regression
  group (Cases A-F).
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` — the
  re-derivation rule, the five-site reconsidered/permanent classification, the reaffirmation-row
  rule, and the new state field in the schema reference.
- A regenerated deployed tree (`.claude/**`), produced by `deploy-headless.sh`, not hand-authored.
- `specs/744_rederive_dependency_charged_failed_tasks/summaries/01_*-summary.md` at completion.

## Rollback/Contingency

Each phase is one commit, so the cheapest rollback is `git revert` of the offending phase commit
followed by a redeploy — no working-tree discard is involved and no snapshot is needed.

If uncommitted work must be discarded instead, that is a genuine rollback: take a durable
snapshot first via the rollback rung in `context/contracts/recovery.md` (including its
out-of-scope override flag for the deliberate whole-tree case) before any
`git reset`/`checkout`/`clean`. Do not emit a bare reverting `git-snapshot.sh` call as a routine
start-of-phase checkpoint; an ordinary defensive checkpoint uses `--no-revert`, which is durable
without touching the working tree.

Phase-specific contingencies:
- If Phase 2's extraction cannot be made behavior-preserving, revert Phase 2 and implement Phase 3
  by widening section (c)'s own loop in place instead of adding a step before (b) — accepting that
  the all-terminal path then needs its own separate reaffirmation emission, and recording that as a
  deviation. Never resolve it by writing a second copy of the predicate.
- If the redeploy's inline verify reports a finding attributable to this change, revert the phase
  commits in reverse order and redeploy to restore the starting state; the deployed tree is a
  disposable artifact and is always recoverable from the source store.
