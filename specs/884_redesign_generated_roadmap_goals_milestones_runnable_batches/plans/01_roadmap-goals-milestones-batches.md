# Implementation Plan: Task #884

- **Task**: 884 - Redesign the generated roadmap: goals and their milestones at the top, runnable batches in the body, nothing else
- **Status**: [IMPLEMENTING]
- **Effort**: 22 hours
- **Dependencies**: None open (task 878, named as a dependency in `state.json`, is `completed`)
- **Research Inputs**: `specs/884_redesign_generated_roadmap_goals_milestones_runnable_batches/reports/01_roadmap-goals-milestones-batches.md`
- **Artifacts**: plans/01_roadmap-goals-milestones-batches.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

`specs/ROADMAP.md` is rendered in full from `specs/state.json` by
`agent-system/extensions/core/scripts/roadmap-integration.sh`. The file today carries a
milestone table, a previous-work block, a derived dispatch-order wave list, a rules/conventions/
repository-context section, and one `/orchestrate` line per batch that is printed without ever
testing whether any member can actually run. This plan rewrites the render plan around four
sections (goals with their milestones, "Available now", one body section per open milestone,
one line of unscheduled task ids), extends the already-shared readiness predicate by one field
rather than writing a second one, hangs automatic re-render off the single seam every status
change already funnels through, bounds every authored string that survives, and retires the
authored repository-context arrays after archiving their text. Done when a second render is
byte-identical, every negative case has a fixture that fails when its check is removed, and
every repository with a generated roadmap renders without error.

### Research Integration

The research report's nine recommendations are adopted substantially as written. The load-bearing
findings carried into the phase structure:

- `scripts/lib/task-readiness-lib.sh` already covers hold, blocked, implementing, partial and
  unsatisfied predecessors, and already has two consumers. It is one field short
  (`roadmap_ext_blocked`). Phase 1 adds that clause rather than writing a renderer-local
  predicate.
- The batch-level "can really run" verdict is a composition of `task_is_ready()` with a
  batch-scoped out-of-batch-predecessor test, the shape
  `scripts/lint/lint-roadmap-batch-proposals.sh` finding (h) already uses.
- A pending user decision lives in `specs/{NNN}_{SLUG}/.return-meta.json`'s `user_decision`
  with `blocking: true`, cross-checked against `.decisions.json`; the `.orchestrator-handoff.json`
  mirror is not reliable and `state.json` carries nothing.
- The automatic-update seam is `scripts/state-write.sh`'s `--regen-todo` block, after the mutex
  release — the one chokepoint every status-changing path already passes through.
- The blocker ranking is honest only with the two-clause filter: a dependent that is itself
  held/blocked/partial/in-flight/externally-blocked, or that has a second unsatisfied
  predecessor, is not freed by clearing one blocker.

### Premise Re-Validation (carried figures, re-derived at this commit)

Every figure below was re-measured in this repository at starting commit
`ef212127c856ed8cc33b82d042cc868209ed3f77`. Results are stated whether or not they changed.

| Carried claim | Source | Re-derived result |
|---|---|---|
| Second render is byte-identical | research report | **Confirmed.** Two consecutive `--print` runs compared with `cmp`: identical. |
| Render cost ~1.67 s | research report | **1.85 s** here (same order; machine load differs). |
| This repository: 34 `roadmap_context` items | research report | **Confirmed**: 3 overview + 11 rules + 20 conventions = 34. |
| This repository: `ROADMAP.md` 519 lines | research report | **532 lines** now — the file grew between the research pass and this one, which is the accumulation the task exists to end. |
| This repository: 29 milestones, 15 closed, zero `review.state == "merged"` | research report | **Confirmed**: 29 milestones, 15 `closed`, review states 14 `prepared` + 1 `none`, zero `merged`. |
| This repository: 15 milestone ids named by no goal; `G4` has no `milestone_ids` | research report | **Confirmed**, same 15 ids: `M22, M31, M28, M12, M2, M7, M18, M21, M14, M29, M13, M20, M19, M16, M11`. |
| `validate-state.sh` is a concurrent sibling's sole `file_scope` | research report, Risks | **No longer true.** That sibling is `completed` in `state.json`; `validate-state.sh` is uncontended. The research report's mitigation (an explicit dependency edge) is therefore not needed. |
| The task description's "Goals stored as plain strings (BimodalLogic, Verification, sapience-app, sf1-engine, .dotfiles)" | task description | **Clarified by measurement.** Those are repository names, not goal titles. This repository's five goals are all objects (`G1`-`G5`); BimodalLogic, sapience-app, sf1-engine and `.dotfiles` each store every goal as a bare string, confirmed by reading all five stores. |
| Gate 3 (doc-lint / deployed-vs-source drift) state at the starting commit | not previously measured | **RED: 1 FAIL** — `deployed script content drift: scripts/tests/test-slice-series.sh`. That path belongs to a concurrently-implementing sibling, not to this task. Gate 4 (task-reference lint) is **green**. This is the recorded baseline (see Risks and the per-phase criteria). |

One claim is **CARRIED-UNVERIFIED** and deliberately not re-measured at plan time: the research
report's `generate-todo.sh` cost of 9.60 s, and the derived "+17%" figure for adding the roadmap
render to that seam. Re-measuring it writes `specs/TODO.md` during a cycle with concurrent
siblings on this tree. Phase 4 measures it as its own first task and reports the figure rather
than assuming it.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context and no roadmap flag is set,
so no roadmap-review or roadmap-regeneration phase is added. The task's own subject matter is the
roadmap generator; the generated file is regenerated in Phase 8 as a deliverable of the work, not
as a lifecycle bookkeeping step.

## Goals & Non-Goals

**Goals**:

- The rendered file holds four sections and nothing else: goals with one line per milestone under
  each; "Available now"; one body section per open milestone with its batches; one line of
  unscheduled open task ids.
- A command is printed for a batch only when that batch can really run, decided by the shared
  readiness predicate extended by one field, never by a second implementation.
- "Available now" names the runnable batches and, when there are none, the blockers worth
  clearing, ranked honestly — a task behind a second hold is not counted as freed.
- A completed milestone appears only at the top, marked completed, and leaves the file once its
  review state is `merged`. Completion is derived from members, never from an authored
  `progress.status`.
- The file re-renders on every status change, at the same point that regenerates `TODO.md`,
  non-fatally and with no second writer.
- Every authored string that still renders carries a bound `validate-state.sh` enforces.
- The authored repository-context arrays stop being rendered and stop being written, with their
  text archived first.
- A second render is byte-identical; the renderer reads no clock.

**Non-Goals**:

- The slice-candidacy verdict (`milestone_slice_candidacy_verdict_at_completion`). The operator
  ruled it runs after this task.
- A mechanical writer for `review.state == "merged"`. Its natural home,
  `agent-system/extensions/git/scripts/slice-series.sh`, is the declared sole file scope of a
  sibling task implementing on this same tree right now. Listed as a follow-up below, not done
  here.
- Migrating the four string-shaped repositories' goals to objects. That is authored `/roadmap`
  work per repository and is gated behind a cross-repository reader change; listed, not done.
- Moving still-in-force rules and conventions into each repository's own documents. The task
  description already rules this listed, not done.
- Changing `sf1-engine`'s kernel readers (`sf1-v2/kernel/src/dashboard-export/derive.ts`,
  `src/check/roadmap.ts`). Another repository's call; listed, not done.
- Rolling the redeployed tree out to other repositories. Phase 8 proves every repository's state
  renders without error from this repository's own redeployed tree; deploying there is a separate
  operator action.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|---|---|---|---|
| Gate 3 is already RED at the starting commit from a sibling's in-flight edit to `scripts/tests/test-slice-series.sh` | M | Certain (measured) | Baseline recorded above. Every phase before Phase 8 defers the drift gate by name to Phase 8 and asserts only its own scoped suites. Phase 8 asserts no drift FAIL naming a path in this task's own `file_scope`; a residual FAIL naming only a sibling's path is the recorded baseline, not a regression. |
| `roadmap-integration.sh` refuses to run from the source store (measured: exit 1, "must run from a deployed scripts/ tree") so a source-store edit cannot be exercised directly before redeploy | H | Certain (measured) | `scripts/tests/test-roadmap-generation.sh` already resolves the script under test source-store-first and copies it into a scratch `.claude/scripts/` tree before driving it. Every pre-redeploy verification of the renderer runs through that suite. Phases 2 and 3 must additionally switch any lib they edit from `deploy-tree-first` to `source-store` resolution inside that suite, or the suite silently reads a stale deployed copy. |
| The pile-up moves to the top of the file rather than disappearing: 15 closed milestones here, zero `merged` | H | High | The exit condition ships as specified (`review.state == "merged"`), and the absence of a mechanical writer is stated plainly in Phase 6's own output and in the follow-up list, so the operator decides whether to mark them by hand or schedule the writer. Not silently shipped as if solved. |
| A concurrent sibling edits this shared tree during implementation | M | Certain | Re-read every file immediately before editing; stage only this task's own hunks; never a directory or glob `git add`; never `git-snapshot.sh` in its reverting default form. A build failure outside this task's own `file_scope` is possibly a sibling's in-flight edit. |
| The automatic render adds materially to an already-slow seam | M | Medium | Phase 4 measures `generate-todo.sh` and the post-redesign render separately and reports both. Deleting the `generate-task-order.sh --dispatch-queue` shell-out should make the render cheaper than the 1.85 s measured here. If the total is still material, the render moves behind the same mutex-release-first treatment `generate-todo.sh` already gets. |
| A mid-dispatch render leaves `specs/ROADMAP.md` modified outside an `/orchestrate` run | L | Certain | No gate refuses it and no admission warning fires (research-measured: the residue allowlist already covers it, the admission state territory is the whole `specs` directory, and the commit-scope guard drops rather than refuses). Phase 4 picks the disposition explicitly and corrects the now-false rationale comment in `lib/engine-written-state-paths-lib.sh` either way. |
| The renderer gains a render-time computation that reads a clock, breaking byte-identity | H | Low | "Available now", the blocker ranking and the completed-milestone line all derive from stored state only. Phase 8's byte-identity check is the backstop and is a DONE WHEN condition. |
| Four repositories render an empty goal section on day one | M | Certain | The "no goal" line renders honestly from the first commit (Phase 2). Phase 8 renders every repository's state and shows the result. |

## Decisions

- **Abandoned and expanded members count toward milestone completion.** The task description
  leaves this to the plan. `scripts/lib/milestone-maturity-lib.sh`'s
  `milestone_maturity_done_open` already classifies a member as done when it is terminal in
  `active_projects` (`completed`, `abandoned`, `expanded`) or absent-and-archived. This plan
  reuses that set verbatim rather than introducing a stricter one. Requiring literal `completed`
  would make any milestone holding one abandoned member permanently incompletable — reproducing
  the pile-up this task exists to end, and forking a second done-ness rule away from the shared
  library every other maturity consumer already reads.
- **Milestone completion is derived, and the authored `progress.status` stops deciding what
  renders.** `progress.status == "closed"` remains a writable field but no longer gates the
  top-section completed marking or the body-section omission. The goal-maturity sub-bullet's
  current `.status == "closed"` test moves to the derived predicate in the same change, so the
  two cannot disagree.
- **Readiness is composed in shell and passed into jq, not re-derived in jq.** The shared
  predicate is a bash library over associative arrays; the renderer is one jq program. The
  renderer sources the library, builds the ready set and reasons, serializes them to JSON and
  passes them with `--argjson`, exactly as the current code already passes the dispatch queue.
  This is what makes "not written a second time" true in the code rather than only in the prose.
- **The pending-decision read is a new small library, not a `state.json` field.** It reads
  `specs/{NNN}_{SLUG}/.return-meta.json`'s `user_decision.blocking` and cross-checks
  `.decisions.json` for an answering entry. A new state field would need a writer, a clearer and
  a migration for a fact two already-tracked files carry.
- **The dispatch-order wave list is deleted**, and with it the `generate-task-order.sh
  --dispatch-queue` shell-out. Requirement (5) drops it; it is also one of the measured defects
  (held tasks in its first wave).
- **The retained-prose archive reuses `specs/archive/roadmap-retained-prose-YYYYMMDD.md`**, the
  path shape `scripts/migrate-roadmap-to-milestones.sh` already established, rather than a second
  convention.
- **`roadmap_context.output_path` stays.** Only `overview`, `rules` and `conventions` stop being
  rendered and stop being written.
- **This repository's own goal-to-milestone link pass is in scope; the other four repositories'
  are not.** This repository's goals are already objects, so the pass is a `milestone_ids`
  assignment with a recorded rationale. The other four require rewriting bare strings into
  objects, which `roadmap-agent` is forbidden from doing unprompted and which is additionally
  gated on a cross-repository reader change in `sf1-engine`.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4, 5, 7 | 3 |
| 5 | 6 | 4, 5 |
| 6 | 8 | 6, 7 |

Phases within the same wave can execute in parallel. Phase 8 is the final phase: it is the
highest-numbered phase, a terminal node of this graph, and depends transitively on every other
phase (8 -> 6,7 -> 4,5 -> 3 -> 2 -> 1).

---

### Phase 1: Extend the shared readiness predicate and add the pending-decision reader [COMPLETED]

**Goal**: `task-readiness-lib.sh` covers `roadmap_ext_blocked`, and a new small library answers
"does this task owe a user decision" from the two files that durably record it. Both are shared
inputs the renderer consumes in later phases rather than re-deriving.

**Tasks**:

- [x] Re-read `scripts/lib/task-readiness-lib.sh` immediately before editing (a sibling shares *(completed)*
      this tree).
- [x] Add `roadmap_ext_blocked` as a fifth selected field in `build_ready_set()`'s existing *(completed: fifth field fit the existing single jq pass, no second pass needed)*
      single `jq` pass — not a second pass — and exclude a task carrying it, with
      `READY_REASON` value `status:ext_blocked`. Place the clause after the terminal check and
      alongside the existing status-exclusion `case`, so the reason ladder stays
      terminal > status > ext-blocked > waiting.
- [x] Update the library header comment's enumeration of `READY_REASON`'s value set to include *(completed)*
      the new value. The header is load-bearing documentation, not decoration.
- [x] Add `scripts/lib/pending-decision-lib.sh`: a sourced-never-executed library following the *(completed)*
      same conventions as `suite-selection-lib.sh` (sets no shell options, never calls `exit`,
      internal names prefixed and unset before return). It exports one predicate answering
      whether a task owes a blocking user decision: true when
      `specs/{NNN}_{SLUG}/.return-meta.json` carries `user_decision.blocking == true` AND
      `specs/{NNN}_{SLUG}/.decisions.json` holds no entry answering that question. Absent files,
      malformed JSON and a missing `jq` each resolve to false, never to an error.
- [x] Add `scripts/tests/test-pending-decision-lib.sh` covering: blocking decision present and *(completed: all six named cases plus four more)*
      unanswered (true); present but answered in `.decisions.json` (false); `user_decision`
      present with `blocking: false` (false); `.return-meta.json` absent (false); malformed JSON
      (false, no error); handoff-only mirror with no return-meta (false — the mirror is measured
      unreliable and is deliberately not read).
- [x] `chmod +x` the new suite. A file written by an agent's Write tool is `0644`, and *(completed)*
      `run-all.sh` silently `[SKIP]`s a non-executable `test-*.sh` rather than erroring.
- [x] Add a row for `test-pending-decision-lib.sh` to `scripts/tests/suite-classification.data` *(completed)*
      (unit or integration, plus a reason). This file is hand-maintained;
      `lint-unit-integration-boundary.sh` fails the whole corpus check without the row.
- [x] Extend `scripts/tests/test-task-readiness-lib.sh` with the `roadmap_ext_blocked` cases: *(completed: fixture (o))*
      excluded from `READY_SET`; `READY_REASON` reads `status:ext_blocked`; a task with the field
      absent or `false` is unaffected; the field does not override a terminal or status exclusion
      that fires first.
- [x] Record in this phase's own notes that `scripts/orchestrate-suggest-next-batch.sh`'s output *(completed: declared below)*
      changes as a consequence in the three repositories where the field is live. This is a
      declared behaviour change, not a silent one.
- [x] No task-number reference and no record-versioning language in any file landing under *(completed)*
      `agent-system/**`.

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/lib/task-readiness-lib.sh agent-system/extensions/core/scripts/lib/pending-decision-lib.sh agent-system/extensions/core/scripts/tests/test-task-readiness-lib.sh agent-system/extensions/core/scripts/tests/test-pending-decision-lib.sh agent-system/extensions/core/scripts/tests/suite-classification.data` covers the changed library plus its enumerated direct dependents (the next-batch suggester and the batch-proposal lint), which is exactly this edit's blast radius; `suite_selection_select` was run once over this whole declared path set at authoring time and returned a MIXED result, so no sentinel claim is made here.

**Scope Hypothesis**: this phase asserts that `build_ready_set()`'s single `jq` pass can carry a fifth field without a second pass, and that `test-task-readiness-lib.sh` needs no fixture-harness change beyond new cases. Confirm at implementation time by reading the existing `jq` program and the suite's fixture builder before editing; if a second pass turns out to be required, say so and record it rather than silently adding one.

**Files to modify**:

- `agent-system/extensions/core/scripts/lib/task-readiness-lib.sh` - add the `roadmap_ext_blocked` clause and its `READY_REASON` value; update the header's value enumeration
- `agent-system/extensions/core/scripts/lib/pending-decision-lib.sh` - new sourced library: the blocking-user-decision predicate
- `agent-system/extensions/core/scripts/tests/test-pending-decision-lib.sh` - new suite for the above
- `agent-system/extensions/core/scripts/tests/test-task-readiness-lib.sh` - new cases for the ext-blocked clause
- `agent-system/extensions/core/scripts/tests/suite-classification.data` - classification row for the new suite

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-task-readiness-lib.sh,test-pending-decision-lib.sh,test-lint-unit-integration-boundary.sh` passes. This is the direct source-store run, which is the real evidence for a source-store edit that has not been redeployed; `verify-touched.sh` resolves its suites against the deployed mirror first and would not exercise this edit.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-suggest-next-batch.sh,test-lint-roadmap-batch-proposals.sh` passes, confirming the two existing consumers still agree with the extended predicate.
- The deployed-vs-source drift gate (`check-extension-docs.sh`, reached as `verify-deploy.sh --only-gate 3`) is **deferred by name to Phase 8**, the redeploy phase. Its baseline at the starting commit is 1 FAIL on a sibling's path; asserting a clean pass on it before Phase 8 runs would be asserting something this phase cannot discharge.

---

### Phase 2: Rewrite the render plan -- four sections, honest per-batch verdicts, derived completion [COMPLETED]

**Goal**: `roadmap-integration.sh` renders the redesigned file: goals with their milestones at
the top, open-milestone body sections whose batches print a command only when the batch can
really run, one line of unscheduled ids, and nothing else. "Available now" is Phase 3; this phase
lands the structure it slots into.

**Tasks**:

- [x] Re-read `scripts/roadmap-integration.sh` immediately before editing. *(completed)*
- [x] Add the readiness seam: source `lib/task-readiness-lib.sh` (and its prerequisite *(completed: build_readiness_json() serializes READY_REASON, passed with --argjson)*
      `lib/task-classification-lib.sh`) in `render_milestone_file`, call `build_ready_set()`,
      serialize `READY_SET`/`READY_REASON` into one JSON object and pass it to `MS_RENDER_JQ`
      with `--argjson`. Do not re-express the predicate in jq.
- [x] Rewrite `MS_RENDER_JQ`'s top section: for each goal, a heading or bullet with its one-line *(completed)*
      statement, and under it one line per milestone naming title, state, and tasks done of
      total. A goal's milestones come from `milestone_ids`. A milestone named by no goal renders
      under a plain "no goal" line; a dangling id in `milestone_ids` is reported, never dropped
      silently.
- [x] Render a completed milestone only in the top section, marked completed and ready to slice, *(completed)*
      and omit it from the body. Gate its continued presence at the top on
      `review.state == "merged"`: once merged, it leaves the file entirely.
- [x] Derive milestone completion from members via *(deviation: altered -- a zero-member milestone falls back to its authored progress.status == closed, because the closing convention drops a closed milestone's member ids; a milestone with members ignores progress.status entirely as planned)*
      `lib/milestone-maturity-lib.sh`'s `milestone_maturity_done_open`: at least one member, and
      every member in the `done` set. Stop reading `progress.status` for this. Move the goal
      maturity sub-bullet's `.status == "closed"` test onto the same derived predicate.
- [x] Render "gate not met" beside a completed milestone whose gate evidence fails, without *(completed: derived from a declared gate carrying no gate_evidence)*
      changing its completed marking.
- [x] Replace `bsection`'s three arms with a verdict composed from the readiness seam: a batch *(completed: fixed ladder, one reason line)*
      can really run when at least one open member is ready AND no open member names an open
      predecessor outside the batch's own `task_ids`. An intra-batch edge is not disqualifying —
      `/orchestrate` dispatches dependency-aware waves. When the verdict is false, print one line
      naming the single most substantive reason, using a fixed clause ladder: hold >
      externally blocked > in flight > blocked > partial with a decision owed > out-of-batch
      predecessor.
- [x] Omit completed tasks and finished batches from the body entirely. *(completed)*
- [x] Delete from the render plan: the milestone table, the "Previous work" block, the "Dispatch *(completed)*
      order" wave list, the "See also" link, the "Rules, conventions and repo context" section
      and its `listsec` helper, and the roadmap-annotation paragraphs. Delete the
      `generate-task-order.sh --dispatch-queue` shell-out and its `dispatch_queue_json`
      plumbing with the wave list.
- [x] Reduce open tasks in no batch to one line of numbers, so none is lost from view. *(completed)*
- [x] Keep the renderer clock-free: every rendered value derives from stored state. *(completed: byte-identity asserted in the suite)*
- [x] Update the script header's own description of what it renders, and its stderr marker *(completed: marker field set unchanged)*
      documentation if the marker's fields change.
- [x] In `scripts/tests/test-roadmap-generation.sh`: remove the `generate-task-order.sh` fixture *(completed: 84 cases pass; every negative case shown to catch a code mutation)*
      plumbing; add fixtures for each negative case this phase introduces — a completed task, a
      finished batch and a completed milestone each absent from the body; the completed milestone
      present at the top and gone once `review.state == "merged"`; a held, a blocked, an
      externally blocked and a partial-with-decision-owed member each printing no command; a
      milestone under no goal rendering under the "no goal" line rather than being dropped; no
      table and no context section anywhere in the output.
- [x] If this phase edits any library that `test-roadmap-generation.sh` currently resolves *(completed: task-readiness-lib.sh and pending-decision-lib.sh resolve source-store)*
      `deploy-tree-first` (`lib/roadmap-preflight-lib.sh`, `lib/roadmap-entries-lib.sh`,
      `lib/common.sh`), switch that subject's resolution to `source-store` in the same phase.
      Leaving it `deploy-tree-first` makes the suite read a stale deployed copy and report a
      false green on this phase's own edit.
- [x] No task-number reference and no record-versioning language in any file landing under *(completed)*
      `agent-system/**`.

**Timing**: 5 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/roadmap-integration.sh agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh agent-system/extensions/core/scripts/tests/test-roadmap-generation.sh` covers the rewritten renderer plus its enumerated direct dependents (the maturity library's own suite and the conclusion-stage roadmap suite), which is this edit's blast radius; `suite_selection_select` was run once over this whole declared path set at authoring time.

**Scope Hypothesis**: this phase asserts that the render plan's deletions are confined to `MS_RENDER_JQ` plus `render_milestone_file`'s `dispatch_queue_json` block, and that `lib/milestone-maturity-lib.sh` needs no new definition (the existing `milestone_maturity_done_open` suffices for derived completion). Confirm at implementation time by reading both before editing; if a new shared definition is genuinely required, add it to that library rather than inlining a second rule in the renderer, and record the deviation.

**Files to modify**:

- `agent-system/extensions/core/scripts/roadmap-integration.sh` - the readiness seam, the rewritten `MS_RENDER_JQ` render plan, the deletions, the header
- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` - review target for derived completion; extended only if the existing definition proves insufficient
- `agent-system/extensions/core/scripts/tests/test-roadmap-generation.sh` - fixture removal, new negative-case fixtures, subject-resolution mode for any edited lib

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-roadmap-generation.sh,test-milestone-maturity-lib.sh,test-orchestrate-conclusion-roadmap.sh` passes. This suite resolves `roadmap-integration.sh` source-store-first and copies it into a scratch `.claude/scripts/` tree before driving it, which is a true read of this phase's own edit. A direct source-store invocation is not available: the script refuses to run outside a deployed `scripts/` tree (measured, exit 1).
- Each new negative-case fixture is confirmed to fail when its own assertion is removed, before the phase closes.
- The deployed-vs-source drift gate is **deferred by name to Phase 8**, the redeploy phase, for the reason recorded in Phase 1.

---

### Phase 3: "Available now" and the honestly ranked blockers [COMPLETED]

**Goal**: Directly under the goals, the file names the batches that can really run, ordered by
milestone order and then by the number of runnable tasks, each with its `/orchestrate` line. When
nothing is runnable it says so, and names the blockers worth clearing, ranked by how many open
tasks clearing each would really free.

**Tasks**:

- [x] Re-read `scripts/roadmap-integration.sh` immediately before editing. *(completed)*
- [x] Compute the runnable-batch list from the Phase 2 verdict, ordered by milestone order first *(completed)*
      and then by the count of runnable members descending. Render each with its `/orchestrate`
      line and its description.
- [x] Render an explicit "nothing is runnable" line when the list is empty. *(completed)*
- [x] Compute the blocker ranking in the same jq pass, with both correctness clauses: a blocker's *(completed: full open-predecessor set computed, not read from the reason field)*
      score counts an open task that would become ready if this one blocker cleared, EXCLUDING
      any dependent that is itself held, blocked, partial, in flight or externally blocked, and
      EXCLUDING any dependent carrying a second unsatisfied predecessor. The ranking needs each
      dependent's full predecessor set, not `READY_REASON`'s `waiting:<first unsatisfied>` value,
      which names only the first — compute it rather than reading that field.
- [x] Recognize two blocker kinds: a hold (or an external block), and a decision owed. Source *(completed: three recognised -- hold, external block, decision owed)*
      `lib/pending-decision-lib.sh`, evaluate it once per open partial task in the shell
      pre-pass, and pass the result into `MS_RENDER_JQ` with `--argjson` alongside the readiness
      map. Do not read `.orchestrator-handoff.json` as a mirror.
- [x] Render the blockers whether or not any batch is runnable — the task description requires *(completed)*
      them named "in either case".
- [x] Keep the section clock-free. *(completed: byte-identity asserted on the ranking)*
- [x] Add fixtures to `scripts/tests/test-roadmap-generation.sh`: an empty "Available now" naming *(completed: 100 cases pass; each clause shown to catch its own mutation)*
      its ranked blockers; a task behind two holds counted for neither blocker; a dependent that
      is itself held excluded from a blocker's freed count; ordering by milestone order then by
      runnable-task count; a partial task with an unanswered blocking `user_decision` listed as a
      decision owed, and the same task listed as no longer owing one once `.decisions.json`
      answers it.
- [x] No task-number reference and no record-versioning language in any file landing under *(completed)*
      `agent-system/**`.

**Timing**: 3 hours

**Depends on**: 2

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/roadmap-integration.sh agent-system/extensions/core/scripts/lib/pending-decision-lib.sh agent-system/extensions/core/scripts/tests/test-roadmap-generation.sh` covers the renderer plus the newly consumed library and their enumerated dependents; `suite_selection_select` was run once over this whole declared path set at authoring time and returned a MIXED result, so no sentinel claim is made here.

**Scope Hypothesis**: this phase asserts that the blocker ranking is computable inside the existing single `MS_RENDER_JQ` pass given the readiness and decision-owed maps, with no second `jq` invocation, and that the honest ranking collapses the naive count substantially (the research measured 6 inflated entries to 2 on another repository's live state). Confirm at implementation time by computing both variants against this repository's live state and reporting the two counts, rather than carrying the other repository's figures.

**Files to modify**:

- `agent-system/extensions/core/scripts/roadmap-integration.sh` - the "Available now" section, the blocker ranking, the decision-owed pre-pass
- `agent-system/extensions/core/scripts/lib/pending-decision-lib.sh` - consumed here; extended only if the renderer needs a shape the Phase 1 predicate does not expose
- `agent-system/extensions/core/scripts/tests/test-roadmap-generation.sh` - fixtures for the section, the ranking and both correctness clauses

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-roadmap-generation.sh,test-pending-decision-lib.sh,test-orchestrate-conclusion-roadmap.sh` passes, through the same scratch-deployed-tree mechanism Phase 2 names.
- Each new negative-case fixture is confirmed to fail when its own assertion is removed.
- The deployed-vs-source drift gate is **deferred by name to Phase 8**.

---

### Phase 4: Re-render on every status change, and retire the redundant callers [COMPLETED]

**Goal**: The roadmap is re-rendered wherever `TODO.md` is, non-fatally, with no second writer
and no new race; the callers that become redundant are removed; and the false rationale comment
about `specs/ROADMAP.md` is corrected.

**Tasks**:

- [x] Measure and report, before editing: `generate-todo.sh`'s wall time and the post-redesign *(completed: generate-todo.sh 13.17 s / 12.97 s; post-redesign render 1.66-1.70 s; +12.9% -- the carried 9.60 s / +17% figures are NOT reproduced here)*
      renderer's wall time against this repository's live state. Report both figures. The
      research report's 9.60 s / +17% figures are carried unverified and are not to be repeated
      as measured.
- [x] Re-read `scripts/state-write.sh` immediately before editing. *(completed)*
- [x] Add the roadmap render to the `--regen-todo` block — after the mutex release in owned-here *(completed: --regen-todo widened, gated on the store having milestones)*
      mode, inside the outer caller's bracket in guest mode — with the same non-fatal posture
      (`||` warning, never a hard failure) and the same refusal against a non-default
      `--state-file`. Decide and record whether this widens `--regen-todo`'s contract or adds a
      sibling flag that the same call sites pass; prefer widening, since every call site that
      wants one wants the other.
- [x] Confirm every status-changing path reaches it: `update-task-status.sh`'s call sites, *(completed: update-task-status.sh, reconcile-task-status.sh and orchestrate-unwind-dispatch.sh all pass --regen-todo; three TODO-only paths reported below)*
      `reconcile-task-status.sh`, `commands/review.md`, `commands/task.md`. Report any path that
      does not.
- [x] Pick the `specs/ROADMAP.md` git disposition explicitly and correct *(completed: admitted to the engine-written path set, rationale rewritten)*
      `lib/engine-written-state-paths-lib.sh`'s rationale comment either way. That comment's
      stated ground ("no dispatched task writes it inside a phase commit") becomes false the
      moment a status change renders the file mid-dispatch; leaving a false rationale in place is
      the defect this task exists to prevent in miniature.
- [ ] Remove the now-redundant callers. Show each redundant before removing it: whichever of *(deviation: altered -- none proved removable; all three pair their render with the commit that lands it, which the automatic render cannot do)*
      `commands/todo.md`'s call, `commands/review.md`'s call and
      `scripts/orchestrate-conclusion-roadmap.sh` is covered by the automatic render. Keep
      `skill-roadmap`'s own call — it renders after an entry edit, which is not a status change.
- [x] Remove `agents/planner-agent.md`'s mandated roadmap-review / roadmap-regeneration phase *(completed: Stage 2.6 adds no phase now)*
      pair. Its last phase runs `--regenerate` by hand, which double-writes once the render is
      automatic.
- [x] Review `agents/general-research-agent.md`'s read of the rendered file: it must not point at *(completed: rewritten against the four-section set)*
      a section this redesign deletes.
- [x] Add `scripts/tests/test-state-write-roadmap-regen.sh` covering: the render fires on a *(completed: 9 cases pass)*
      `--regen-todo` write; a render failure warns and leaves the state write successful; the
      non-default `--state-file` refusal still fires; the render runs after the mutex release in
      owned-here mode. `chmod +x` it and add its row to `scripts/tests/suite-classification.data`.
- [x] Update `scripts/tests/test-orchestrate-conclusion-roadmap.sh` for whatever this phase *(completed: nothing removed from that script, so no update was needed; suite re-run green)*
      removes from that script.
- [x] No task-number reference and no record-versioning language in any file landing under *(completed)*
      `agent-system/**`.

**Timing**: 3 hours

**Depends on**: 3

**Verification Tier**: full

**Tier Justification**: `state-write.sh` is the single chokepoint every status-changing path in the system funnels through, so a regression here reaches every lifecycle command and every dispatch's postflight at once — a cross-cutting surface no module-scoped or one-hop-dependent tier covers.

**Scope Hypothesis**: this phase asserts that at least one of the three existing callers (`commands/todo.md`, `commands/review.md`, `orchestrate-conclusion-roadmap.sh`) becomes provably redundant once every status change renders. Confirm at implementation time by tracing each caller's trigger against the set of status-changing paths; remove only those shown redundant, and keep with a stated reason any that renders at a point no status change reaches.

**Files to modify**:

- `agent-system/extensions/core/scripts/state-write.sh` - the roadmap render in the `--regen-todo` block
- `agent-system/extensions/core/scripts/lib/engine-written-state-paths-lib.sh` - the disposition decision and the corrected rationale comment
- `agent-system/extensions/core/scripts/orchestrate-conclusion-roadmap.sh` - removed or reduced if shown redundant
- `agent-system/extensions/core/scripts/tests/test-state-write-roadmap-regen.sh` - new suite for the regen seam
- `agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-roadmap.sh` - updated for the above
- `agent-system/extensions/core/scripts/tests/suite-classification.data` - classification row for the new suite
- `agent-system/extensions/core/commands/todo.md` - redundant render call removed if shown redundant
- `agent-system/extensions/core/commands/review.md` - redundant render call removed if shown redundant
- `agent-system/extensions/core/agents/planner-agent.md` - the mandated roadmap phase pair removed
- `agent-system/extensions/core/agents/general-research-agent.md` - its read of the rendered file reviewed against the new section set

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-state-write-roadmap-regen.sh,test-state-write-concurrency.sh,test-state-write-regen-timing.sh,test-update-task-status.sh,test-orchestrate-conclusion-roadmap.sh,test-lint-state-writer-boundary.sh,test-engine-written-state-paths-lib.sh` passes, as the direct source-store run.
- A status change made with no `/orchestrate` run re-renders the file: demonstrated end to end in the new suite's scratch tree, which is a true read of this phase's own source-store edit.
- Under `/orchestrate`, this phase's own in-dispatch obligation is `bash .claude/scripts/verify-touched.sh` over this phase's touched paths; the complete gate set is **deferred to the orchestration close**, not independently invoked here.
- The deployed-vs-source drift gate is **deferred by name to Phase 8**.

---

### Phase 5: Bound every authored string that still renders [COMPLETED]

**Goal**: Every authored string surviving the redesign has a hard length bound `validate-state.sh`
Check 13 enforces, so the file cannot grow with prose.

**Tasks**:

- [x] Enumerate, from the Phase 3 render plan as it actually landed, every authored string that *(completed: the landed set is goal title/aim, milestone title/aim, batch description and batch flags -- narrower than the expected list; gate text, progress.note, review.request and roadmap_annotation no longer render)*
      still renders. The expected set is goal `title`/`aim`/`gate`, milestone
      `title`/`aim`/`gate`, milestone `progress.note`, `review.request`, and batch `description`.
      Confirm it against the landed renderer rather than against this list.
- [x] Re-read `scripts/validate-state.sh` immediately before editing. *(completed)*
- [x] Add Check 13 clauses for every surviving authored string that lacks one. Measured gaps *(deviation: altered -- one clause added (batch flags, 60 characters), the only rendered field with no bound; the three measured gaps no longer render and so get none)*
      today: `progress.note`, `roadmap_annotation` (if it survives — requirement (5) cuts the
      annotation paragraphs, so the expected outcome is that it does not), `review.request`, and
      the `roadmap_context` item bound (moot once those arrays stop being written in Phase 6, but
      `output_path` stays and is not a prose field). The already-bounded milestone and goal fields
      keep their existing bounds.
- [x] Keep Check 13's existing WARN-only, `--strict`-promotable posture. Do not promote it here. *(completed: not promoted)*
- [x] Update `context/schemas/state-schema.json` so the documented bounds and the enforced bounds *(completed: flags maxLength 60, surgical two-line edit with no reflow)*
      agree. The schema is documentation no script validates against; the enforcement is Check 13.
      Both must say the same thing.
- [x] Add cases to `scripts/tests/test-validate-state.sh` for each new clause: a string at the *(completed: at-bound clean, one over fires, absent clean)*
      bound passes, one character over warns, absent passes.
- [x] Reconcile `index-entries.json`'s `line_count` for `schemas/state-schema.json` by running *(completed: 1064 -> 1065, one line changed, no reflow)*
      `bash .claude/scripts/generate-context-line-counts.sh --write` after the edit. That script
      writes to the source store and needs only a pre-existing deployed `scripts/` tree, so it is
      fixable in this phase rather than deferred.
- [x] Review `index-entries.json`'s `summary` for `schemas/state-schema.json` against the edited *(completed: unchanged -- the summary names the file as the task-status enum anchor, which this edit does not touch)*
      content and reach a stated conclusion — change it or record why it still holds. The current
      summary describes the file as the anchor for the task-status enum, which this edit does not
      touch; confirm that reading rather than assuming it.
- [x] No task-number reference and no record-versioning language in any file landing under *(completed)*
      `agent-system/**`.

**Timing**: 2 hours

**Depends on**: 3

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/validate-state.sh agent-system/extensions/core/scripts/tests/test-validate-state.sh agent-system/extensions/core/context/schemas/state-schema.json agent-system/extensions/core/index-entries.json` covers the validator plus its enumerated direct dependents (the status-vocabulary, index-schema and line-count suites); `suite_selection_select` was run once over this whole declared path set at authoring time.

**Scope Hypothesis**: this phase asserts that the surviving authored-string set is the nine fields listed above and that `roadmap_annotation` does not survive requirement (5)'s cut. Confirm against the landed Phase 3 renderer before writing any clause; a field that still renders and is not on this list gets a clause too, and a field on this list that no longer renders gets none.

**Files to modify**:

- `agent-system/extensions/core/scripts/validate-state.sh` - new Check 13 bound clauses
- `agent-system/extensions/core/scripts/tests/test-validate-state.sh` - at-bound / over-bound / absent cases per new clause
- `agent-system/extensions/core/context/schemas/state-schema.json` - documented bounds brought into agreement with Check 13
- `agent-system/extensions/core/index-entries.json` - `line_count` for the edited schema file, regenerated; its `summary` reviewed against the new content

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-validate-state.sh,test-index-entries-schema.sh,test-generate-context-line-counts.sh,test-status-vocabulary.sh` passes, as the direct source-store run.
- `bash .claude/scripts/validate-state.sh` against this repository's live state reports no NEW Check 13 warning beyond those the new bounds are intended to surface, and each intended one is named.
- The deployed-vs-source drift gate is **deferred by name to Phase 8**.

---

### Phase 6: Retire the authored repository-context arrays and rewrite the contracts [COMPLETED]

**Goal**: `roadmap_context.overview`, `rules` and `conventions` stop being written as well as
rendered; their text is archived once, in this repository, with the operator told where; and
every contract document, agent instruction and registration description that describes the old
rendered shape is rewritten to describe the new one.

**Tasks**:

- [x] Write this repository's retained prose once to *(completed: specs/archive/roadmap-retained-prose-20261217.md, 51 lines, 6727 bytes)*
      `specs/archive/roadmap-retained-prose-YYYYMMDD.md`, reusing the path shape
      `scripts/migrate-roadmap-to-milestones.sh` already establishes, including its refusal when
      the target already exists. Name the file explicitly in this phase's output so the operator
      knows where it went — `specs/` is gitignored in some repositories and git cannot restore it.
- [x] Remove the three arrays from this repository's `specs/state.json` only after the archive *(completed: via state-write.sh; roadmap_context is now {} -- output_path was never set in this store, so nothing was lost)*
      file exists and has been read back non-empty. Leave `output_path` in place.
- [x] Cut `agents/roadmap-agent.md` back to goals, milestones, batches, order and edges: it stops *(completed: batches now ordered by what can run; the bare-string and milestone_ids rules preserved)*
      writing `overview`/`rules`/`conventions`, and it orders batches by what can run. Preserve
      its existing rules that a bare-string goal is a permanent valid shape never rewritten
      unprompted, and that `milestone_ids` is a membership judgment no mechanism derives.
- [x] Correct `scripts/lint/lint-roadmap-batch-proposals.sh`'s stale header comments. Its *(completed: comments only, no code change)*
      finding (f) iterates the three arrays through a `// []` default, so it degrades to a silent
      no-op with no code change once they stop being written; only the comments are wrong.
- [x] Rewrite `context/formats/roadmap-format.md` to be the generation contract the landed *(completed: four-section order, derived completion, merged exit, runnability ladder, blocker ranking, bounds, parsing patterns)*
      renderer actually implements: the four-section order, the derived completion rule, the
      merged-ness exit condition, the per-batch runnability verdict and its clause ladder, the
      bounds, the sentinel-based overwrite refusal, and the parsing patterns. Delete the
      three-part section order it documents today.
- [x] Rewrite `context/patterns/roadmap-update.md`'s caller contract: the live-caller list changes *(completed: the automatic seam plus the four explicit callers and why each is kept)*
      when the render becomes automatic at every status change.
- [x] Update `context/formats/roadmap-entry-template.md` for the fields that survive and the *(completed: the six rendered bounded fields named, flags bound added)*
      bounds Phase 5 enforces.
- [x] Update `skills/skill-roadmap/SKILL.md` and `commands/roadmap.md` so neither instructs *(completed)*
      writing the retired arrays.
- [x] Update `merge-sources/claudemd.md`'s `/roadmap` command row, which names *(completed)*
      `roadmap_context` among the entries that command maintains.
- [x] Review and update `README.md`'s `/roadmap` row, which describes the command as maintaining *(completed: changed -- it named context entries that no longer exist)*
      "the milestone, batch and context entries". This is a registration description for a
      surface whose content this phase rewrites; reach a stated conclusion rather than assuming
      it still holds.
- [x] Review each of `index-entries.json`'s `summary` fields for the three rewritten context notes *(completed: all three rewritten; the state-management-schema summary still holds unchanged)*
      against their new content, and reach a stated conclusion for each. All three currently
      enumerate the content this phase replaces: the format file's summary names "the three-part
      section order (intro, milestone sections, rules/conventions/repo context)" and the update
      pattern's names "the four live callers" — both are overturned here.
- [x] Reconcile `index-entries.json`'s `line_count` for the three rewritten context notes by *(completed: 3 entries corrected)*
      running `bash .claude/scripts/generate-context-line-counts.sh --write`.
- [x] List, without doing, the still-in-force rules and conventions that belong in this *(completed: records/retired-roadmap-context.md)*
      repository's own documents. Moving them is each repository's call.
- [x] No task-number reference and no record-versioning language in any file landing under *(completed: check-task-references.sh PASS, 0 occurrences; no version-relative phrasing in any rewritten contract)*
      `agent-system/**`. The rewritten contracts state the current design only and must not
      narrate what the previous rendered shape was.

**Timing**: 3 hours

**Depends on**: 4, 5

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/agents/roadmap-agent.md agent-system/extensions/core/scripts/lint/lint-roadmap-batch-proposals.sh agent-system/extensions/core/context/formats/roadmap-format.md agent-system/extensions/core/context/formats/roadmap-entry-template.md agent-system/extensions/core/context/patterns/roadmap-update.md agent-system/extensions/core/skills/skill-roadmap/SKILL.md agent-system/extensions/core/commands/roadmap.md agent-system/extensions/core/merge-sources/claudemd.md agent-system/extensions/core/README.md agent-system/extensions/core/index-entries.json` covers the edited lint plus the contract-document and registration suites that are its enumerated direct dependents; `suite_selection_select` was run once over this whole declared path set at authoring time and returned a MIXED result, so no sentinel claim is made here.

**Scope Hypothesis**: 29 files under `agent-system/` name `roadmap_context` at the starting commit (`grep -rln 'roadmap_context' agent-system/`), but most legitimately name `output_path`, which stays. The narrower set naming the retired arrays or the rendered context section is 11 files (`grep -rln 'roadmap_context\.\(overview\|rules\|conventions\)\|Rules, conventions and repo' agent-system/`), of which this phase's `Files to modify` covers those that are prose contracts rather than migration-script internals. Re-run both greps at HEAD before editing — a sibling may have moved the counts — and reconcile any file the narrower grep names that this list omits, rather than assuming the list is complete. `specs/archive/roadmap-retained-prose-YYYYMMDD.md` is a contingency path: it materializes only if this repository's store still holds a non-empty array at implementation time (34 items measured at the starting commit, so it is expected to), and it is declared below for that reason.

**Files to modify**:

- `agent-system/extensions/core/agents/roadmap-agent.md` - cut back to goals, milestones, batches, order and edges; batches ordered by what can run
- `agent-system/extensions/core/scripts/lint/lint-roadmap-batch-proposals.sh` - stale header comments corrected; no code change
- `agent-system/extensions/core/context/formats/roadmap-format.md` - rewritten as the landed renderer's generation contract
- `agent-system/extensions/core/context/formats/roadmap-entry-template.md` - surviving fields and Phase 5's bounds
- `agent-system/extensions/core/context/patterns/roadmap-update.md` - caller contract rewritten for the automatic render
- `agent-system/extensions/core/skills/skill-roadmap/SKILL.md` - stops instructing writes to the retired arrays
- `agent-system/extensions/core/commands/roadmap.md` - same
- `agent-system/extensions/core/merge-sources/claudemd.md` - the `/roadmap` command row
- `agent-system/extensions/core/README.md` - the `/roadmap` row as a registration description
- `agent-system/extensions/core/index-entries.json` - `summary` reviewed for each of the three rewritten notes; `line_count` regenerated
- `specs/archive/roadmap-retained-prose-20261217.md` - contingency path: this repository's retained prose, written once before the arrays are dropped
- `specs/state.json` - the three retired arrays removed from `roadmap_context`, `output_path` kept

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-lint-roadmap-batch-proposals.sh,test-roadmap-generation.sh,test-lint-extension-readme-table.sh,test-index-entries-schema.sh,test-generate-context-line-counts.sh,test-context-reachability.sh,test-check-record-versioning.sh` passes, as the direct source-store run.
- The archive file exists, is non-empty, and its path is named in this phase's output.
- `bash .claude/scripts/check-task-references.sh` reports no findings for the edited paths (gate 4 is green at the starting commit, so an absolute criterion is correct here).
- The deployed-vs-source drift gate is **deferred by name to Phase 8**.

---

### Phase 7: Link this repository's milestones to goals, and list the other repositories' passes [COMPLETED]

**Goal**: Every milestone in this repository is either named by a goal's `milestone_ids` or
deliberately left under the "no goal" line with the reason recorded, so the redesigned top
section is useful here from the first render. The four string-shaped repositories' migrations are
listed with an explicit per-repository instruction, not performed.

**Tasks**:

- [x] Re-read `specs/state.json`'s `primary_goals` and `roadmap_milestones` immediately before *(completed: 15 unassigned, same ids as measured at planning time; G4 still carries no milestone_ids and no gate)*
      editing.
- [x] For each milestone named by no goal, decide: assign it to an existing goal's *(completed: 8 assigned, 7 left unassigned with a recorded reason each; no new goal created)*
      `milestone_ids`, or leave it unassigned with a one-line reason. Record every decision.
      Create no new goals.
- [x] Decide `G4` specifically. It carries no `milestone_ids` and no `gate`; its aim is a ranking *(completed: left with no milestone_ids -- its aim is a ranking principle every milestone is rankable under, so members would classify nothing)*
      principle rather than a body of work, so leaving it without milestones may be correct.
      State the conclusion either way.
- [x] Make the state write through the sanctioned writer (`bash .claude/scripts/state-write.sh` *(completed: per-element += keyed on each goal id, never a wholesale assignment)*
      with `--regen-todo`), never by editing `specs/state.json` by hand, and never by a wholesale
      `.primary_goals = [...]` assignment that would discard an entry not re-included.
- [x] Write `specs/884_redesign_generated_roadmap_goals_milestones_runnable_batches/records/goal-link-migration.md`: *(completed: assignments with grounds, the seven unassigned with reasons, the five-step per-repository instruction, and the sf1-engine reader precondition)*
      this repository's assignment decisions and their grounds, plus the per-repository
      instruction template for the four string-shaped stores (BimodalLogic, sapience-app,
      sf1-engine, `.dotfiles`), naming for each the goal objects to create and the
      `milestone_ids` each would carry, and naming the `sf1-engine` precondition — its kernel
      reads `primary_goals` through a string-only filter, so migrating that store's goals to
      objects empties its dashboard export's goals array unless that reader changes first.
- [x] Verify the result by reading `specs/state.json` directly with `jq`: every milestone id *(completed: no duplicate id, no dangling entry, unassigned set is exactly M2 M21 M14 M29 M13 M20 M19)*
      appears in at most one goal's `milestone_ids`, no `milestone_ids` entry is dangling, and
      the unassigned set equals the recorded deliberate set.

**Timing**: 1.5 hours

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh specs/state.json specs/884_redesign_generated_roadmap_goals_milestones_runnable_batches/records/goal-link-migration.md` covers this edit, whose blast radius is one state file plus one record under `specs/**` and which changes no executable surface; `suite_selection_select` was run once over this whole declared path set at authoring time and returned a MIXED result, so no sentinel claim is made here.

**Scope Hypothesis**: 15 of this repository's 29 milestone ids are named by no goal at the starting commit (`M22, M31, M28, M12, M2, M7, M18, M21, M14, M29, M13, M20, M19, M16, M11`), and `G4` carries no `milestone_ids`. Re-derive both with `jq` at HEAD before deciding — a concurrent `/roadmap` pass or a sibling's milestone write could move either figure — and work from the re-derived set.

**Files to modify**:

- `specs/state.json` - `primary_goals[].milestone_ids` assignments, written through the sanctioned writer
- `specs/884_redesign_generated_roadmap_goals_milestones_runnable_batches/records/goal-link-migration.md` - the assignment decisions and the per-repository instruction template

**Verification**:

- `bash .claude/scripts/validate-state.sh` passes with no new finding attributable to this write.
- `jq` reads of `specs/state.json` confirm: no milestone id appears in two goals' `milestone_ids`; no `milestone_ids` entry fails to resolve to a `roadmap_milestones` id; the unassigned set equals the recorded deliberate set.
- The rendered result is **not** asserted in this phase. `roadmap-integration.sh` refuses to run outside a deployed `scripts/` tree, and the deployed copy here is pre-Phase-2; the render of these links is verified in Phase 8, after the redeploy. This is the declared mechanism for the true read.
- The deployed-vs-source drift gate is **deferred by name to Phase 8**.

---

### Phase 8: Redeploy, prove every negative case, render every repository, show the operator [COMPLETED]

**Goal**: The source-store work reaches the deployed tree; every negative-case fixture is shown to
fail when its own check is removed; a second render is byte-identical; every repository with a
generated roadmap renders without error; and the full render for `sf1-engine`'s state is put in
front of the operator.

**Tasks**:

- [x] Redeploy: `timeout 540 bash .claude/scripts/deploy-headless.sh`. Do not hand-patch *(completed: three runs; the final one landed_verify_clean at 43 checks, 0 failures. No .claude/** path hand-patched)*
      `.claude/**` at any point.
- [x] Regenerate this repository's roadmap from the redeployed tree and inspect the result *(completed: 326 lines (was 532); every forbidden surface absent; 18 completed milestones at the top, none with a body section; unscheduled tasks on one line)*
      against every requirement: four sections and nothing else; no table; no rules, conventions,
      repository context, previous work, review line, gate paragraph, annotation paragraph or
      dispatch-order wave list; completed tasks, finished batches and completed milestones absent
      from the body; completed milestones at the top marked completed; open tasks in no batch
      reduced to one line of numbers.
- [x] Byte-identity: two consecutive `--print` runs compared with `cmp`, identical. This is a *(completed: identical, and identical to the --regenerate output)*
      DONE WHEN condition and the backstop against a clock creeping into the render.
- [x] Mutation sweep: for each negative-case fixture added in Phases 2, 3 and 4, remove that *(deviation: altered -- run as a code mutation per check; 10 mutations across 3 suites, every one caught)*
      fixture's own check, confirm the suite fails, and restore it. Record the per-case result.
      A fixture that still passes with its check removed is proving nothing.
- [x] Render every repository with a generated roadmap from this repository's redeployed tree, *(completed: sf1-engine 253, sapience-app 257, BimodalLogic 290, .dotfiles 48 lines, each exit 0, nothing written in any of them)*
      read-only: `bash .claude/scripts/roadmap-integration.sh --print --state <repo>/specs/state.json`
      for `sf1-engine`, `sapience-app`, `BimodalLogic` and `.dotfiles`. Each must exit 0 and
      produce a readable file. Write nothing in any of them. If the foreign-state `--print` form
      does not work, say so and record it rather than working around it silently; rolling the
      deployed tree out to those repositories is out of scope.
- [x] Show the operator the full render for `sf1-engine`'s state, and alongside it the honest *(completed: the sf1-engine render and the merged-ness statement are in this dispatch output and in records/followups.md)*
      statement that `review.state == "merged"` has no mechanical writer today, so this
      repository's 15 closed milestones will persist at the top until the operator marks them or
      the follow-up lands.
- [x] Record the follow-ups this task deliberately did not do: the merged-ness writer in the git *(completed: records/followups.md, six items)*
      extension's slice-series script (whose file is a concurrent sibling's declared sole
      territory this cycle); the four repositories' goal-object migrations; the `sf1-engine`
      kernel reader change; and moving the still-in-force rules and conventions into each
      repository's own documents.

**Timing**: 2.5 hours

**Depends on**: 6, 7

**Verification Tier**: full

**Files to modify**:

- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`
- `.claude-extensions.json` - rewritten by `deploy-headless.sh` as a side effect of regeneration
- `specs/ROADMAP.md` - regenerated from the redeployed tree

**Verification**:

- Under `/orchestrate`, this phase's own in-dispatch obligation is `bash .claude/scripts/verify-touched.sh` over this phase's touched paths, plus the two checks below; the complete gate set is **deferred to the orchestration close** (`context/contracts/batch-gate-stage.md`), not independently invoked here. Run standalone with no orchestration close to defer to, this phase runs `bash .claude/scripts/verify-deploy.sh` in full instead.
- The deployed-vs-source drift gate, deferred here by name from every earlier phase, is discharged now: after the redeploy, `bash .claude/scripts/verify-deploy.sh --only-gate 3 /home/benjamin/.config/nvim` reports no drift FAIL naming any path in this task's own `file_scope`. Its baseline at the starting commit `ef212127c856ed8cc33b82d042cc868209ed3f77` was **1 FAIL** — `scripts/tests/test-slice-series.sh`, a concurrent sibling's path. A residual FAIL naming only that path, or another sibling's, is the recorded baseline and not this task's regression; a FAIL naming one of this task's own paths is.
- `bash .claude/scripts/verify-deploy.sh --only-gate 4 /home/benjamin/.config/nvim` passes cleanly. Gate 4 is green at the starting commit, so an absolute criterion is correct for it.
- Two consecutive renders compare byte-identical under `cmp`.
- Every negative-case fixture is recorded as failing when its own check is removed.
- All four other repositories' states render with exit 0.

---

## Testing & Validation

- [x] `bash agent-system/extensions/core/scripts/tests/run-all.sh` passes against the source store *(completed: every touched suite run at each phase close, and all five roadmap-touching suites re-run green in DEPLOYED mode after the final redeploy)*
      for every suite this task touches or adds, run directly rather than through the deployed
      mirror, at each phase's own close.
- [x] Every new `test-*.sh` file is executable and carries a row in *(completed: both new suites are executable, carry a classification row, are registered in the core manifest, and test-pending-decision-lib.sh carries its source-store roster entry in run-all.sh)*
      `scripts/tests/suite-classification.data`.
- [x] `bash .claude/scripts/validate-state.sh` passes with no finding attributable to this task's *(completed: exit 0, Check 13 PASS; every remaining warning is pre-existing and unrelated)*
      own state writes.
- [ ] Phase 8's byte-identity, mutation sweep, cross-repository render and gate-3 baseline
      comparison all recorded with their results.
- [x] No file landing under `agent-system/**` carries a task-number reference or *(completed: check-task-references.sh PASS, 0 occurrences; no record-versioning phrasing in any rewritten contract)*
      record-versioning language.

## Artifacts & Outputs

- `specs/884_redesign_generated_roadmap_goals_milestones_runnable_batches/plans/01_roadmap-goals-milestones-batches.md` (this file)
- `specs/884_redesign_generated_roadmap_goals_milestones_runnable_batches/records/goal-link-migration.md`
- `specs/archive/roadmap-retained-prose-20261217.md`
- `specs/884_redesign_generated_roadmap_goals_milestones_runnable_batches/summaries/01_roadmap-goals-milestones-batches-summary.md`
- A regenerated `specs/ROADMAP.md`, and the four other repositories' renders shown but not written

## Rollback/Contingency

Every phase lands as its own commit, so reverting is a per-phase `git revert` of that commit
followed by `timeout 540 bash .claude/scripts/deploy-headless.sh` to bring the deployed tree back
into agreement with the source store. Two cases need care:

- **Phase 6's array removal is not recoverable from git in every repository**, because `specs/` is
  gitignored in some of them. The archive file written before the removal is the recovery path,
  which is why its existence and non-emptiness is a gate on the removal rather than a step after
  it.
- **Phase 4's seam touches every status change.** If the automatic render proves too costly or
  destabilizing, the contingency is to revert only the `state-write.sh` hunk and restore the
  callers Phase 4 removed, leaving the renderer rewrite in place — the two are independent.

If an intentional rollback of uncommitted work is needed at any point, take a snapshot first per
`context/contracts/recovery.md`'s rollback rung, including its out-of-scope override flag where
the revert deliberately spans the whole tree. For an ordinary defensive checkpoint before risky
work, use `git-snapshot.sh --no-revert`, which is durable without reverting the working tree.
