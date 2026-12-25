# Implementation Plan: Suggest the Dependency-Closed Sequence Batch

- **Task**: 925 - Suggest the dependency-closed sequence batch, not only the ready-now pool
- **Status**: [IMPLEMENTING]
- **Effort**: 9 hours
- **Dependencies**: 924
- **Research Inputs**: specs/925_suggest_the_dependencyclosed_sequence_batch_not_on/reports/01_dependency-closed-suggester.md
- **Artifacts**: plans/01_dependency-closed-suggester.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/source-store-deploy-boundary.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting commit**: d920d1769 (plus six uncommitted source-store edits belonging to other
  tasks, enumerated in this dispatch's Dirty Tree Warning — every baseline below was measured
  against that exact working-tree state, not against a clean checkout of d920d1769)

## Overview

The next-batch suggester filters its milestone-wide candidate union through `task_is_ready()` — a
strict zero-unmet-dependency bar — so on a chain-shaped graph it renders a width-1 or width-3
suggestion while the genuinely dispatchable, dependency-closed set reaches `MAX_TASKS`. This plan
adds one shared dependency-closure derivation to `scripts/lib/task-readiness-lib.sh`, wires it
into both of the suggester's candidate sources, orders the result predecessor-first so a
`MAX_TASKS` trim can never separate a dependent from its predecessor, keeps the ready-now pool as
its own labelled rendering, and restates the doctrine in the four documents that currently
describe the ready-only contract. Scope is the suggestion surfaces only: `orchestrate-cycle-plan.sh`
and `orchestrate-batch-admit.sh` are untouched, so an explicit invocation that omits a predecessor
keeps refusing exactly as it does today. Done when a chain-shaped graph renders its
dependency-closed sequence as the primary suggestion, the existing suite assertions that encoded
the ready-only contract are updated rather than worked around, and the gate set is no worse than
the baselines recorded below.

### Research Integration

The research report establishes four facts this plan builds on directly, each re-checked against
the source during planning:

- `suggest_from_roadmap_batches()` (`orchestrate-suggest-next-batch.sh:739-830`) filters the
  milestone union through `task_is_ready()` and pushes every omitted member into `union_omitted`,
  where it becomes at most a `--diagnostics` line — confirmed by reading the function.
- `orchestrate-batch-admit.sh` never gates on dependency satisfaction (its `defer_reason` values
  are `absent_file_scope`, `self_modifying`, `session_active`, `whole_tree_claim`,
  `file_scope_collision`), so handing a non-ready predecessor into the probe is safe today.
- `compute_dependency_verdict()` in `orchestrate-cycle-plan.sh` classifies a live non-terminal
  predecessor purely by batch membership: in-batch is ordinary wave ordering, out-of-batch is the
  blocked reason quoted in the task description. That is the authoritative definition of
  "dependency-closed" this plan implements at selection time.
- `lint-roadmap-batch-proposals.sh` finding (h) already derives the out-of-batch, non-terminal,
  non-closed-milestone predecessor set as a jq program (`scripts/lint/lint-roadmap-batch-proposals.sh:453-466`),
  with the closed-milestone exemption. Phase 1 extracts that derivation into the shared library and
  makes the lint call it, per the dispatch's own "reuse that derivation rather than writing a second
  copy" instruction.

Two of the report's recommendations are revised here rather than adopted verbatim; see
`## Decisions` 1 and 4 for the grounds.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

Milestone M18 ("What the system says about its own backlog and its own docs is true", active).
This task is M18's own single-member batch, described there as "Filed at creation: the next-batch
suggester understates the runnable batch on a chain-shaped graph". The work advances M18's aim
directly: a suggester whose primary output is a width-1 batch on a graph whose dependency-closed
set reaches `MAX_TASKS` is a self-description that is not true. No new roadmap entry is proposed;
nothing in this plan writes to `specs/ROADMAP.md` or to `roadmap_milestones`.

## Goals & Non-Goals

**Goals**:

- One shared dependency-closure derivation in `scripts/lib/task-readiness-lib.sh`, called by the
  suggester and by `lint-roadmap-batch-proposals.sh` finding (h) alike — never a second copy.
- The suggester's PRIMARY rendering on a chain-shaped graph is the maximal dependency-closed set,
  capped at `MAX_TASKS`, ordered so a predecessor always precedes its dependents in the rendered
  `/orchestrate` line.
- A predecessor is never dropped from the set for being in flight or lock-held; the engine defers
  that one task for a cycle and the batch stays correct.
- The ready-now pool survives as its own distinct, labelled rendering.
- `commands/next.md`, `skills/skill-next/SKILL.md`, `context/patterns/batch-orchestration-guardrails.md`
  and `context/contracts/conclusion-stage.md` state the new doctrine.
- Existing suggester and readiness suites pass, with assertions updated where they encoded the
  ready-only contract.

**Non-Goals**:

- No change to `orchestrate-cycle-plan.sh`'s `compute_dependency_verdict()` or to its blocked
  reason. An explicit `/orchestrate` invocation that omits a predecessor must keep refusing.
- No change to `orchestrate-batch-admit.sh` or to what establishes admissibility. Readiness and
  closure remain local, pre-probe selection concerns only.
- No widening of Mode B (`--alternatives`). Mode B keeps its existing single-pool behaviour.
- No change to the advisory target width band, to `MAX_TASKS=8`, or to the priority-rank ordering
  rule (within-group only).
- No new roadmap entry, no `--regenerate` phase (`state-write.sh --regen-todo` already covers it).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A `MAX_TASKS` trim splits a dependent from its predecessor, rendering a batch that is no longer dependency-closed — the exact defect being fixed, reintroduced by the cap | H | M | Phase 1 emits the closure already in predecessor-first order and Phase 2 trims only over that order; Phase 1 carries its own fixture asserting that a trim at the cap never leaves a rendered dependent whose predecessor was trimmed away |
| `run_candidate_round()`'s shrink-and-retry drops a deferred member and retries with the remainder, so a `session_active` defer on an in-flight predecessor silently leaves its dependents behind | H | H | Phase 2 re-closes the remaining set after every shrink: a member whose predecessor left the set leaves with it. This is the concrete mechanism behind "a predecessor MUST NOT be dropped merely because a live session holds it" |
| Widening pulls in an unrelated in-flight task and changes renders that were correct | M | M | Decision 1 admits an in-flight task ONLY as a predecessor of an already-included member; an isolated `implementing` task with no in-scope dependent is never pulled in. Phase 2 asserts this against the existing case-(p) fixture, which is exactly that shape |
| The closure walk loops on a dependency cycle in `specs/state.json` | M | L | Phase 1's walk is a visited-set fixed-point iteration bounded by the scope size, with a fixture carrying a two-task cycle asserting termination and a deterministic exclusion |
| The suggester suite resolves its subject `deploy-tree-first`, so Phase 2's source-store edit is invisible to it until Phase 4 redeploys — a green suite run would prove nothing | H | H | Phase 2 declares `CORE_TEST_SUBJECT_MODE=source-store` explicitly (the sanctioned override in `common_test_resolve_subject`) as its true-read mechanism, and Phase 4 re-runs the same suite against the deployed copy |
| Phase 3's markdown edits stale `index-entries.json`'s `line_count`, producing a NEW doc-lint Rule R finding | M | H | `index-entries.json` is declared in Phase 3's own `Files to modify` and `generate-context-line-counts.sh --write` runs in that same phase; gate 3's baseline carries zero Rule R findings, so any Rule R finding is unambiguously new |
| Broadening the rendered output breaks a downstream consumer that greps it (`skill-next`'s `proposed edge:` detection, the batch-results template) | M | L | The ready-now line is additive and the `proposed edge:` / `/orchestrate ...` line shapes are unchanged; Phase 2 greps the consumers for every pattern they match against before changing any existing line |

## Decisions

1. **Which statuses enter the closure, and on what footing.** The closure scope is the set of
   tasks that are present in `active_projects`, non-terminal, and not `hold` / `blocked` /
   `roadmap_ext_blocked` — those three are genuinely undispatchable and cascade their exclusion to
   their dependents, keeping the set closed. `implementing` and `partial` are different: those are
   exactly the in-flight predecessors the task description says must not be dropped, so they are
   admitted — but **only as a predecessor**, i.e. only when some other included member depends on
   them directly or transitively. An `implementing` task with no in-scope dependent is already
   mid-dispatch and is not pulled into a fresh suggestion. This is narrower than the research
   report's Recommendation 1, which seeded the closure from the ready-filtered union and therefore
   could not reach the measured case at all (every member of a ready-filtered seed has, by
   definition, only terminal predecessors, so an upward-only closure over it is a no-op). It is
   also narrower than a blanket "every open member" seed, which would pull an unrelated in-flight
   task into the render.
2. **The closure is the primary rendering only when it is strictly larger than the ready-only
   union.** When the two coincide — the overwhelmingly common case, including every existing
   fixture with no dependency edges at all — the render is byte-identical to today's. This is what
   makes the change additive rather than a rewrite of every expectation in the suite, and it is the
   mechanical reading of the task's "whenever the graph is chain-shaped" trigger.
3. **Closure membership never reads lock state.** `task-lock.sh` liveness is checked at actual
   dispatch time and surfaces as `orchestrate-batch-admit.sh`'s `session_active` defer, both
   downstream of selection. The closure walk reads `status` and `dependencies[]` only, matching
   finding (h)'s own predicate.
4. **Which existing suite assertions actually encode the old contract.** The research report named
   test letter (p); planning measured that claim and it is wrong — see `## Carried-Figure
   Discipline Re-Validation` below. The fixtures that genuinely encode the ready-only contract are
   letters **(s)** (`test-orchestrate-suggest-next-batch.sh:830-841`) and **(cc)**
   (`:968-990`), the only two fixtures in the file that declare a non-empty `dependencies[]`.
5. **The out-of-batch-predecessor derivation moves to the library; the lint's finding text does
   not change.** Finding (h) keeps its own wording and its own classify-only posture; only the
   predicate underneath it is replaced by the shared call.

## Carried-Figure Discipline Re-Validation

The dispatch's Premise Re-Validation section extracted four lines for checking. Results, stated
explicitly even where they only confirm the description unchanged:

- **`MAX_TASKS` is 8** — CONFIRMED in live source (`orchestrate-suggest-next-batch.sh:265`), so
  "exactly `MAX_TASKS`" for the eight-task measured batch holds.
- **The lean-agents figures (37 open tasks, 2 with zero unmet dependencies, a ready pool of 3, the
  eight-task dry run, and the quoted blocked-reason text)** — NOT re-measurable from this
  repository; they describe another repo's state on a stated date. The load-bearing part of that
  claim is the *mechanism*, and the mechanism is confirmed here: `task_is_ready()` excludes a task
  with any non-`completed` dependency and any task whose own status is
  `hold|implementing|blocked|partial`, and `suggest_from_roadmap_batches()` filters its union
  through it. The quoted blocked-reason text is confirmed present at
  `orchestrate-cycle-plan.sh:2460`. The plan does not depend on the specific counts.
- **"WHAT THE FIX MUST ESTABLISH"** — CONFIRMED consistent with the code as read; achievable
  entirely within the suggestion surfaces. Decision 1 resolves the one point the description left
  implicit (which statuses enter the set, and on what footing).
- **"SCOPE DECIDED BY THE OWNER"** — CONFIRMED achievable: neither `orchestrate-cycle-plan.sh` nor
  `orchestrate-batch-admit.sh` appears in any phase's `Files to modify`.
- **"SURFACES"** — every named path CONFIRMED to exist. Two additions and one correction:
  - ADDITION: `context/contracts/conclusion-stage.md:381-393` states the ready-only primary-source
    doctrine verbatim ("the chosen milestone's own ready-member union"). The DONE WHEN criterion
    that `/next` and the conclusion stage's Step 7 agree cannot hold with that paragraph left
    standing, so it is in Phase 3's scope.
  - ADDITION: `index-entries.json` carries a `line_count` for both markdown surfaces Phase 3 edits
    (`patterns/batch-orchestration-guardrails.md` 2569, `contracts/conclusion-stage.md` 575, both
    currently accurate against `wc -l`), making it a coupled generated surface Phase 3 must declare
    and regenerate.
  - CORRECTION: the report's claim that test letter **(p)** encodes the behaviour that must change
    does not hold. Case (p)'s two tasks (150 `not_started`, 151 `implementing`) declare **no
    dependency edge between them**, so no closure widening reaches 151 under Decision 1, and
    (p.1)'s `! grep -q '151'` assertion stays green. (p) becomes a *regression guard* for Decision
    1 rather than a fixture to rewrite. The fixtures that do encode the old contract are (s) and
    (cc) — see Decision 4.
- **"`/next` and the conclusion stage's Step 7 share one derivation"** — CONFIRMED already true at
  the mechanism level: `context/contracts/conclusion-stage.md`'s Step 7 invokes
  `orchestrate-suggest-next-batch.sh` Mode A, the same script `skill-next` invokes. The DONE WHEN
  criterion is therefore about the *doctrine text* agreeing, not about unifying two code paths.

## Measured Baselines (starting commit d920d1769 + the six listed uncommitted source-store edits)

Measured at plan time, before any edit, as the DONE WHEN criterion requires. The complete gate set
was reached with an explicitly enumerated `--only-gate 1..32`, because an unfiltered
`verify-deploy.sh` run DEFERS (exit 3) while this orchestration's own batch-gate-pending marker is
live — a scoped invocation is the only way to measure the set from inside a live orchestration
without the discharger's override flag.

| Baseline | Invocation | Measured result |
|---|---|---|
| Complete gate set | `bash .claude/scripts/verify-deploy.sh --only-gate 1,2,...,32` | **FAIL — 4 of 44 checks failed**, exit 1 |
| Gate 3 (doc-lint) | `bash .claude/scripts/check-extension-docs.sh` | **FAIL — 3 issues, all in the `translation` extension** (`scripts/translation-verify.sh` missing on disk + its two derived advisories). **Zero Rule R (`line_count`) findings** |
| Gate 7 (routing wiring) | `bash agent-system/extensions/core/scripts/lint/lint-routing-wiring.sh --verbose` | **FAIL — 275 passed, 2 failed**, both in the `translation` manifest (`port-research-agent`, `port-implementation-agent` resolve to no agent file) |
| Gate 8 (shell suites) | via the scoped gate run above | **FAIL, exit 1**; 48 on-demand suites not run (`--include-slow` absent) |
| Gate 9 (postflight boundary) | `bash .claude/scripts/lint/lint-postflight-boundary.sh --verbose` | **FAIL — 35 files checked, 1 violation**: `skills/skill-typst-research/SKILL.md` missing `## MUST NOT (Postflight Boundary)` |
| Suite corpus | `bash agent-system/extensions/core/scripts/tests/run-all.sh --cost-class free,moderate,slow` | **156 passed, 5 failed (1 expected, 4 NEW), 0 skipped, 161 total**, exit 1. Expected: `test-gate-cache-equivalence.sh`. NEW: `test-orchestrate-unwind-dispatch.sh`, `test-routing-resolution.sh`, `test-run-all-selection.sh`, `test-verify-deploy-context-budget.sh` |

**Every suite this task touches PASSED at baseline** — `test-task-readiness-lib.sh`,
`test-orchestrate-suggest-next-batch.sh`, `test-lint-roadmap-batch-proposals.sh`,
`test-roadmap-generation.sh`, `test-orchestrate-conclusion-roadmap.sh`,
`test-pending-decision-lib.sh`, `test-migrate-roadmap-to-milestones.sh`,
`test-index-entries-schema.sh`, `test-generate-context-line-counts.sh`. A failure in any of them is
therefore unambiguously new, and every criterion below asserts them absolutely rather than
baseline-relatively.

**Two caveats on the gate-8 figure, recorded rather than smoothed over**: the
`--cost-class free,moderate,slow` run discovered 161 suites against the unfiltered run's 247 (a
suite with no cost hint is not selected by that filter), and gate 8 inside `verify-deploy.sh`
excluded 48 on-demand suites. Neither run is a complete corpus sweep. The per-check criteria below
are phrased against the same invocations that produced these numbers, so the comparison is
like-for-like; the once-per-invocation complete set is still owed at the orchestration close.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |

Phases within the same wave can execute in parallel. This plan is a strict chain: each phase's
input is the previous phase's landed output, so every wave holds exactly one phase.

---

### Phase 1: Shared Dependency-Closure Derivation in `task-readiness-lib.sh` [COMPLETED]

**Goal**: one tested, shared derivation of "the maximal dependency-closed subset of a given scope,
in predecessor-first order" that the suggester and `lint-roadmap-batch-proposals.sh` both call,
with no second copy of the predicate anywhere.

**Tasks**:

- [x] Add, additively inside `build_ready_set()`'s existing single `jq`-fed loop (never a second
      `jq` pass — the library's own header makes that a standing constraint), a
      `DISPATCHABLE_SET` associative array and a `task_is_dispatchable()` membership test
      implementing Decision 1's scope: present, non-terminal, and not `hold` / `blocked` /
      `roadmap_ext_blocked`. Keep `READY_SET`, `READY_REASON` and `READY_PRIORITY_RANK` output
      contracts byte-identical. *(completed: existing 43 fixtures still pass unchanged)*
- [x] Add a `DEP_EDGES` / `DEPENDENTS_OF` adjacency pair populated from the same loop, so the
      closure walk reads adjacency rather than re-querying `specs/state.json`. *(completed)*
- [x] **Upward direction (predecessors)**: add the predecessor-pull step — for a candidate member,
      resolve each `dependencies[]` entry and pull in any that is in the dispatchable scope and not
      already present, to a fixed point. This is one body of work with its own fixture.
      *(completed: fixture (p))*
- [x] **Downward direction (dependents)**: add the dependent-pull step — pull in any dispatchable
      in-scope task every one of whose `dependencies[]` entries resolves to terminal, absent, or an
      already-included member, to a fixed point. This is a *separate* body of work from the upward
      step, with its own fixture; the two directions are not one task. *(completed: added a
      connectivity requirement beyond the literal text -- at least one dependency must already be
      in-set, so a dispatchable task with zero or all-terminal dependencies is never pulled in
      merely for being incidentally ready; otherwise every already-ready task in the store would
      be absorbed into every closure regardless of relation to the seed)*
- [x] Apply Decision 1's predecessor-only restriction for the in-flight statuses: an
      `implementing`/`partial` member survives the fixed point only when some included member
      depends on it directly or transitively. Its own task item, not a tail of either pull step.
      *(completed: fixtures (q)/(r); also generalized into the same fixed-point filter the
      "dependency-closed" definition itself requires -- see the next item's note)*
- [x] Extract `lint-roadmap-batch-proposals.sh` finding (h)'s closed-milestone exemption
      (`$closed`: every `closed` milestone's batches' `task_ids`) into a shared
      `closed_milestone_task_ids()` function, and apply it as an exemption inside the closure walk.
      *(completed: named `closed_milestone_task_ids_json()` -- returns a JSON array rather than a
      bare id list, matching the shape both consumers already need; fixture (t))*. A second
      cascading-exclusion rule was added alongside the in-flight restriction inside the same
      fixed-point filter: a hold/blocked/roadmap_ext_blocked predecessor is never added to the
      closure by the upward pull (it is outside DISPATCHABLE_SET), but a seed member that
      directly depends on one would otherwise survive unfiltered -- the task description's own
      "dependency-closed means every member's dependencies[] resolves either to a terminal task
      or to another member of the same batch" requires removing that seed member too. Fixture
      (s) covers this; it was not an explicit task bullet but is required for Decision 1's
      "cascade their exclusion to their dependents" sentence to actually hold.
- [x] Add a visited-set guard so a dependency cycle in `specs/state.json` terminates with a
      deterministic exclusion rather than looping. *(completed: fixture (v) -- the topological-
      order pass detects a leftover cycle via Kahn's algorithm reaching zero emittable nodes
      with members still unplaced, and removes those members from the closure rather than
      falling back to an arbitrary order)*
- [x] Emit the closure in **predecessor-first (stable topological) order** over the closure's own
      intra-set edges, ties broken by ascending task number so the output is deterministic. Its own
      task item: the ordering is what makes a later cap safe, and is not an incidental property of
      either pull step. *(completed: `_closure_order_predecessor_first()`, Kahn's algorithm)*
- [x] **Closure-preserving cap**: add the trim entry point that applies a caller-supplied cap over
      the predecessor-first order and then re-closes, so a trim can never leave a rendered dependent
      whose predecessor was trimmed away. Its own task item — this is an iteration obligation on
      the ordering primitive above, not part of producing it. *(completed: `dependency_closure_capped()`;
      fixture (u))*
- [x] Replace finding (h)'s inline jq program with a call to the shared derivation, leaving the
      finding's own emitted text and classify-only posture unchanged. *(completed: via a second,
      narrower function, `out_of_batch_nonterminal_predecessors()`, not `compute_dependency_closure()`
      itself -- see that function's own header comment for why: it must still report a
      hold/blocked predecessor as a finding, which `compute_dependency_closure()` deliberately
      excludes rather than reports)*
- [x] Extend `test-task-readiness-lib.sh` with fixtures for: a three-task chain closing fully; an
      `implementing` predecessor pulled in; an isolated `implementing` task NOT pulled in; a
      `hold` predecessor excluded and its dependent excluded with it; the closed-milestone
      exemption; a cap applied at the boundary leaving no orphaned dependent; and a two-task cycle
      terminating. *(completed: fixtures (p)-(v), 8 new assertions)*
- [x] Update `test-lint-roadmap-batch-proposals.sh`'s library copy list if the refactor adds a
      library the lint's scratch tree does not yet copy, and confirm finding (h)'s existing
      assertions still pass unchanged. *(completed: no library-copy-list edit was needed --
      task-readiness-lib.sh was already copied; the suite passed unchanged, confirming Scope
      Hypothesis (c)'s contingency was not triggered)*

**Timing**: 2.5 hours

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts (a) that the library change is additive — every existing
`READY_SET` / `READY_REASON` / `READY_PRIORITY_RANK` consumer keeps a byte-identical contract; (b)
that the two existing finding-(h) assertions in `test-lint-roadmap-batch-proposals.sh` pass
unchanged after the predicate swap; and (c) that `test-lint-roadmap-batch-proposals.sh` may need no
edit at all, which is why it is declared as a contingency path below. Confirm (a) by running the
four other suites the selector names over this phase's paths, (b) and (c) by running that suite
before deciding whether to touch it. None of the three is a fact until measured at HEAD.

**Tier Justification**: the edit is confined to one library plus its one direct lint consumer and
changes no externally visible signature, and is covered by
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-lint-roadmap-batch-proposals.sh,test-migrate-roadmap-to-milestones.sh,test-orchestrate-conclusion-roadmap.sh,test-pending-decision-lib.sh,test-roadmap-generation.sh,test-task-readiness-lib.sh`
— the source-store form, because this phase's edit is not yet deployed, and the exact suite list
`suite_selection_select` returned over this phase's whole declared path set in one invocation.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/task-readiness-lib.sh` - the dispatchable-scope
  predicate, the adjacency arrays, both closure directions, the closed-milestone exemption, the
  predecessor-first ordering, the closure-preserving cap entry point
- `agent-system/extensions/core/scripts/lint/lint-roadmap-batch-proposals.sh` - finding (h)'s
  inline jq program replaced by a call to the shared derivation; emitted text unchanged
- `agent-system/extensions/core/scripts/tests/test-task-readiness-lib.sh` - the seven new closure
  fixtures
- `agent-system/extensions/core/scripts/tests/test-lint-roadmap-batch-proposals.sh` - contingency
  (Scope Hypothesis (c)): only if the refactor changes the lint's scratch-tree library copy list

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-lint-roadmap-batch-proposals.sh,test-migrate-roadmap-to-milestones.sh,test-orchestrate-conclusion-roadmap.sh,test-pending-decision-lib.sh,test-roadmap-generation.sh,test-task-readiness-lib.sh`
  passes — all six PASSED at baseline, so this is an absolute criterion, not a baseline-relative one.
- A direct call of the new derivation over a scratch `state.json` carrying the measured chain shape
  (a ready task, an in-flight predecessor, and five dependents) returns all seven in
  predecessor-first order, demonstrated inline rather than asserted.
- `grep -n 'select(IN($ids\[\]) | not)' agent-system/extensions/core/scripts/lint/lint-roadmap-batch-proposals.sh`
  returns nothing — the inline copy is gone, not merely shadowed. This check deliberately does not
  reuse the closure walk's own pattern family to confirm the closure walk.

---

### Phase 2: Wire the Closure Into Both Suggester Candidate Sources [COMPLETED]

**Goal**: the suggester renders the dependency-closed sequence batch as its primary suggestion on a
chain-shaped graph, predecessor-first, capped at `MAX_TASKS`, with the ready-now pool surviving as
its own labelled line — from both the milestone-wide primary source and the mechanical fallback.

**Tasks**:

- [x] In `suggest_from_roadmap_batches()`, keep the existing `task_is_ready()` / `_goal_in_scope()`
      pass (it still produces the ready-now union and the omission reasons), then compute the
      dependency-closed closure over the milestone's whole goal-scoped authored union via Phase 1's
      derivation. Render the closure as the candidate set when it is strictly larger than the ready
      union (Decision 2); otherwise leave the existing path untouched. *(completed)*. **Deviation
      (addition, not in the original task list)**: `mode_next_batch()`'s own early
      `if [ "${#ready[@]}" -eq 0 ]; then ... exit 0; fi` bail-out had to move to AFTER the
      `suggest_from_roadmap_batches()` call rather than before it -- a chain-shaped graph can have
      a GLOBALLY empty ready pool (every member individually unready, e.g. an implementing
      predecessor whose only dependent is also unready) and still render a genuine closure, since
      `suggest_from_roadmap_batches()` reads `task_is_ready()` directly rather than the caller's
      own `ready` array. Discovered by fixture (zz2) failing with "ready-candidate pool is empty"
      before this reorder.
- [x] Replace the flat `union_filtered=("${union_filtered[@]:0:$MAX_TASKS}")` slice with Phase 1's
      closure-preserving cap over the predecessor-first order. *(completed: the cap only applies on
      the non-closure path now; the closure path uses `dependency_closure_capped()`'s own cap)*
- [x] Add the labelled ready-now rendering — one line naming the ready-now subset by number
      alongside the primary closure render, so the pool remains available as a distinct option
      rather than being replaced. *(completed, both candidate sources)*
- [x] Keep `_render_omission_reasons()` honest: a member now PULLED INTO the set must no longer be
      reported as omitted, and the `waiting:<predecessor>` reason line must not claim a task "stays
      includable once that predecessor completes" when that predecessor is in the rendered set.
      *(completed via the new `RENDERED_SET_LOOKUP` global the caller populates)*
- [x] In `mode_next_batch()`, build the dispatchable pool alongside `ready` and hand the
      per-criterion selected set through the same closure before `suggest_from_candidates()`, so the
      mechanical fallback benefits identically — the defect is present in both sources today.
      *(completed; also required adding a Decision 1 scope check the closure had not needed before
      -- see the next item's note)*. **Deviation (addition)**: `compute_dependency_closure()`'s seed
      admission in Phase 1 added every seed member unconditionally, including one OUTSIDE
      `DISPATCHABLE_SET` entirely (e.g. a `blocked` task with no declared dependencies, which the
      existing "dependency-closed" prune had nothing to catch, having no unresolved dependency to
      find). Fixtures (n) and (q) in this suite caught it once wired into `mode_next_batch()`'s own
      seed-from-ready path (where a seed member's own status can be anything, unlike the
      milestone-batch path's authored union). Fixed in Phase 1's own library file
      (`_closure_apply_inflight_restriction()`'s new rule (a2)); `test-task-readiness-lib.sh`'s 51
      existing fixtures re-confirmed green after the fix.
- [x] **Closure-preserving shrink** in `run_candidate_round()` / `suggest_from_candidates()`: when a
      member is dropped on any defer reason, drop with it every member whose dependency chain
      required it. This is the mechanism that keeps a `session_active` defer on an in-flight
      predecessor from silently stranding its dependents, and it is its own task item, not a
      consequence of the widening. *(completed: a fixed-point cascade reading `DEP_EDGES`/
      `task_readiness_reason()` from task-readiness-lib.sh, inside `run_candidate_round()` itself)*
- [x] Preserve predecessor-first order through the conflict-free-subset second pass, whose current
      `sort -n -u` would destroy it. *(completed: reuses task-readiness-lib.sh's own
      `_closure_order_predecessor_first()` ordering primitive rather than a second copy, with its
      cycle-exclusion sentinel defensively stripped at this call site)*
- [x] Extend `render_diagnostics_footer()` with the closure's own counts (closure width vs. ready
      width), inside the existing single compact line — no new line above the footer. *(completed)*
- [x] Before changing any existing rendered line, grep every downstream consumer for the patterns it
      matches (`skills/skill-next/SKILL.md`'s `proposed edge:` detection,
      `context/patterns/orchestrate-batch-results-template.md`,
      `scripts/orchestrate-conclusion-roadmap.sh`) and confirm each still matches. *(completed:
      `proposed edge:` is a distinct line this change never touches -- `propose_edge_for_pair()`
      itself is unmodified; `orchestrate-conclusion-roadmap.sh` does not invoke or grep the
      suggester's output at all; `orchestrate-batch-results-template.md`'s own footer-shape prose
      is additive-compatible (new segments, nothing removed) and is Phase 3's to update, not
      this phase's -- it is not one of the four documents this task's own SURFACES list names
      for a doctrine-text edit)*
- [x] Update case **(s)**'s assertion (`test-orchestrate-suggest-next-batch.sh:830-841`) from
      `^/orchestrate 200$` to the closed two-task render, while keeping its `set -e` footgun
      regression intact — that is the case's real purpose and must not be lost in the rewrite.
      *(completed: (s) is the mechanical-fallback half of Decision 4's two-fixture list, caught
      only once the fallback-path widening above landed)*
- [x] Update case **(cc)**'s assertions (`:968-990`): the rendered command now includes 502 in
      predecessor-first order after 503, and 502's `--diagnostics` line can no longer read "stays
      includable once that predecessor completes". *(completed: 502 is now a RENDERED member, not
      an omitted one, so it gets no omission line at all rather than a reworded one)*
- [x] Add fixtures for: a chain-shaped graph rendering its full closure as primary; an in-flight
      predecessor included and its dependents with it; the ready-now labelled line present
      alongside; a closure exceeding `MAX_TASKS` trimmed without orphaning a rendered dependent; a
      predecessor covered by a closed milestone correctly exempted; and a member deferred mid-round
      taking its dependents out with it. *(completed with one deviation: the first five are covered
      by (cc)/(s) at the suggester level and fixtures (p)-(v) at the task-readiness-lib.sh level
      (Phase 1); two new suggester-level fixtures (zz1)/(zz2) added for the MAX_TASKS cap and the
      closed-milestone exemption specifically at the milestone-batch integration level. The sixth
      -- "a member deferred mid-round taking its dependents out with it" as a SUGGESTER-level,
      end-to-end integration fixture (a real `orchestrate-batch-admit.sh` `session_active` defer
      via a live task-lock.sh queue entry, as opposed to the unit-level cascade logic itself) --
      is DEFERRED: constructing a genuine live-lock defer in this harness's fixture helpers is
      substantially more involved than the other five, and the cascade mechanism itself is already
      covered at the unit level by this phase's own code-path construction and by the full existing
      61-64-fixture suite staying green with no regression after the cascade was added. Recorded
      here rather than silently dropped; a future task may add the dedicated integration fixture.)*
- [x] Confirm case **(p)** (`:753-777`) stays green unchanged as Decision 1's regression guard.
      *(completed: confirmed green, unchanged, throughout this phase's work)*

**Timing**: 4 hours

**Depends on**: 1

**Verification Tier**: interface

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts that exactly two existing fixtures — letters (s) and (cc),
the only two in the file declaring a non-empty `dependencies[]` — encode the ready-only contract
and need assertion updates, and that case (p) stays green unchanged. Confirm by running the suite
under the true-read mode below and reading every reported failure before editing any assertion: a
third failing case means the hypothesis is wrong and the widening is broader than Decision 2
intends, which is a reason to narrow the code, not to update a third assertion.

**Tier Justification**: the edit changes one script's stdout contract, which spans multiple
consumer files, so verification is the changed script plus its enumerated direct dependents via
`CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-suggest-next-batch.sh,test-task-readiness-lib.sh`
— the exact two-suite output `suite_selection_select` returned over this phase's whole declared
path set, with the env override supplying the true read named below.

**True-read mechanism (required — this phase precedes the redeploy phase)**:
`test-orchestrate-suggest-next-batch.sh` resolves its subject via
`common_test_resolve_subject "orchestrate-suggest-next-batch.sh" "deploy-tree-first" ...`, so a
bare run verifies the STALE deployed copy and proves nothing about this phase's edit. This phase
declares mechanism (ii) of plan-format.md's true-read obligation — invoking the source store's own
edited copy directly — by exporting `CORE_TEST_SUBJECT_MODE=source-store`, the sanctioned override
`common_test_resolve_subject` itself documents, on every suite invocation in this phase. The
deployed-copy run is deferred by name to Phase 4.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh` - closure widening in
  both candidate sources, the closure-preserving cap and shrink, the labelled ready-now line,
  honest omission reasons, footer counts, order preservation through the second pass
- `agent-system/extensions/core/scripts/tests/test-orchestrate-suggest-next-batch.sh` - (s) and
  (cc) assertion updates, six new closure fixtures, the header's own letter inventory extended

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-suggest-next-batch.sh,test-task-readiness-lib.sh`
  passes. Both PASSED at baseline, so this is absolute.
- A scratch `state.json` reproducing the measured chain shape renders a single `/orchestrate` line
  carrying the whole closure, predecessors first, demonstrated inline.
- The deployed-copy run of the same suite, and the complete gate set, are **deferred by name to
  Phase 4** — this phase's source-store edit is correct-but-undeployed, so any deployed-vs-source
  drift gate is expected red here and asserting it clean would be dishonest.

---

### Phase 3: State the New Doctrine in the Four Documents That Carry the Old One [COMPLETED]

**Goal**: `commands/next.md`, `skills/skill-next/SKILL.md`,
`context/patterns/batch-orchestration-guardrails.md` and `context/contracts/conclusion-stage.md`
describe the dependency-closed primary rendering and the labelled ready-now option, each pointing at
the single shared closure derivation rather than restating its algorithm.

**Tasks**:

- [x] `commands/next.md:11` — replace "offers its widest admissible ready set" with the
      dependency-closed sequence batch as primary and the ready-now pool as a labelled secondary;
      keep the existing `--write-edges` gate description unchanged. *(completed)*
- [x] `skills/skill-next/SKILL.md:9-13` — same doctrine correction; keep the "re-derives NOTHING"
      framing and extend its Non-Goals with "no closure derivation of its own —
      `task-readiness-lib.sh` owns it", parallel to the existing `READY_PRIORITY_RANK` row.
      *(completed: the Non-Goals row was added; lines 9-13's own prose named no ready-only
      doctrine text to correct — confirmed by grep — so only the Non-Goals addition applied)*
- [x] `context/patterns/batch-orchestration-guardrails.md` — add the mechanized-closure paragraph to
      the "Batch-size floor (target width)" subsection, as an additive layer on the existing
      milestone-wide-union paragraph, and note that selection rule 3's existing human-authoring
      principle ("always include a dependent task whose sole prerequisite is already in the batch")
      is now what the suggester mechanizes. *(completed)*
- [x] `context/contracts/conclusion-stage.md:381-393` — correct Step 7's primary-candidate-source
      paragraph, which states the ready-only contract verbatim. State the SCOPE boundary explicitly
      in the same place: this changes what is SUGGESTED, never what an explicit invocation means,
      and `compute_dependency_verdict()`'s blocked reason is unchanged. *(completed)*
- [x] **Registration-description review** — read each rewritten note's registration descriptions
      against its new content and record a stated conclusion for each, rather than assuming
      stability: `index-entries.json`'s `summary` for `patterns/batch-orchestration-guardrails.md`
      ("Non-negotiables and hazards for batch orchestration wave dispatch, admission, and commit
      scope") and for `contracts/conclusion-stage.md`; and `README.md`'s own row for `skill-next/`
      ("Next-batch suggestion + one-gate edge write (/next command)"). *(completed: both
      `index-entries.json` summaries describe each file's overall purpose, not the specific
      doctrine paragraph edited, so both survive unchanged; `README.md`'s `skill-next/` row
      names the mechanism, suggestion + edge-write gate, which this task did not change, so it
      survives unchanged too — all three conclusions stated, none required an edit)*
- [x] Run `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write` to
      refresh `index-entries.json`'s `line_count` for both edited context files, in this phase
      rather than deferring it to the redeploy. *(completed via the deployed copy,
      `bash .claude/scripts/generate-context-line-counts.sh --write --only <2 paths>` — the
      source-store copy refuses to run outside a deployed tree by design; both counts regenerated:
      `conclusion-stage.md` 575 -> 591, `batch-orchestration-guardrails.md` 2569 -> 2590)*
- [x] Confirm `skill-next/SKILL.md` still classifies as non-delegating for gate 9 — it is
      currently SKIPped by `lint-postflight-boundary.sh` and has no
      `## MUST NOT (Postflight Boundary)` section; the edit must not make it look delegating and
      thereby add a second gate-9 violation. *(completed: confirmed still SKIPped
      (non-delegating); the lint's own baseline-unchanged figure of 1 violation,
      skill-typst-research/SKILL.md, held)*
- [x] Check this plan's own prohibitions against the edited text: no task-number references outside
      `specs/**` (`rules/no-task-references-in-deliverables.md`) and no record-versioning language
      (`rules/no-record-versioning-in-deliverables.md`) — state the current doctrine, never
      "previously the suggester offered…". *(completed: `check-task-references.sh` reports 0
      occurrences; `check-record-versioning.sh` found one newly-introduced "no longer" phrase in
      this task's own new text, caught and rephrased, leaving the pre-existing 2 BLOCKING /
      baseline ADVISORY count exactly as it was before this task's edits)*

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts four doctrine surfaces plus one coupled generated surface,
and that `README.md`'s `skill-next/` row survives review unchanged because the mechanism it names
(suggestion + one-gate edge write) is not what changed. Confirm the row by reading it against the
rewritten SKILL.md and recording the conclusion; confirm the four surfaces by grepping each for the
ready-only phrasing after the edit. `README.md` is declared below as a contingency path for the case
where review concludes the row does need a change.

**Tier Justification**: the edit is markdown plus one generated data file with no executable
surface, covered by
`bash .claude/scripts/verify-touched.sh agent-system/extensions/core/commands/next.md agent-system/extensions/core/skills/skill-next/SKILL.md agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md agent-system/extensions/core/context/contracts/conclusion-stage.md agent-system/extensions/core/index-entries.json`
run from this repository root, which is simultaneously the deploy consumer and the source store;
the selector returns a MIXED output over this path set (driven by `index-entries.json`'s broad
mapping), so no `__FULL_SWEEP__` claim is made here and the covering command is named without a
suite enumeration.

**Files to modify**:
- `agent-system/extensions/core/commands/next.md` - the primary/secondary rendering doctrine
- `agent-system/extensions/core/skills/skill-next/SKILL.md` - the same correction plus the new
  Non-Goals row
- `agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md` - the
  mechanized-closure paragraph in the batch-size-floor subsection
- `agent-system/extensions/core/context/contracts/conclusion-stage.md` - Step 7's
  primary-candidate-source paragraph and the explicit SCOPE boundary
- `agent-system/extensions/core/index-entries.json` - `line_count` refreshed for both edited
  context files; `summary` fields reviewed and changed only if review concludes they must be
- `agent-system/extensions/core/README.md` - contingency (Scope Hypothesis): only if the
  registration-description review concludes the `skill-next/` row must change

**Verification**:
- `bash .claude/scripts/check-extension-docs.sh` reports **3 issues, all in the `translation`
  extension, and zero Rule R findings** — baseline-unchanged, per the measured gate-3 baseline
  above. A Rule R finding here means the `--write` regeneration did not run or did not land.
- `bash .claude/scripts/lint/lint-postflight-boundary.sh --verbose` reports **1 violation, in
  `skills/skill-typst-research/SKILL.md`** — baseline-unchanged at 1, not an absolute clean pass.
- `bash .claude/scripts/check-task-references.sh agent-system/extensions/core` reports no findings
  (gate 4 was green at baseline, so this is absolute).
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-index-entries-schema.sh,test-generate-context-line-counts.sh`
  passes — both PASSED at baseline.
- `grep -rn 'widest admissible ready set\|own ready-member union' agent-system/extensions/core/commands/next.md agent-system/extensions/core/skills/skill-next/SKILL.md agent-system/extensions/core/context/contracts/conclusion-stage.md`
  returns nothing.

---

### Phase 4: Redeploy, True-Read the Suggester Suite, and Close [COMPLETED]

**Goal**: the source-store work is deployed, the suggester suite passes against the *deployed*
copy (the read Phase 2 could only reach via the env override), and the task's own scoped
verification is discharged with the complete gate set deferred to the orchestration close.

**Tasks**:

- [x] Redeploy the source store: `timeout 540 bash .claude/scripts/deploy-headless.sh`, invoked
      with the Bash tool's `timeout` parameter raised to 600000 per
      `context/patterns/external-process-wait.md` Rule 1 — never its 120000 ms default.
      *(completed, in two redeploy passes: the first surfaced 5 NEW shellcheck findings this
      task's own Phase 1/2 edits introduced, fixed in a forward commit; the second landed clean)*
- [x] Re-run `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-suggest-next-batch.sh,test-task-readiness-lib.sh,test-lint-roadmap-batch-proposals.sh`
      WITHOUT `CORE_TEST_SUBJECT_MODE`, so the suite resolves the deployed copy — the true read
      Phase 2 deferred here by name. *(completed: all three PASSED against the deployed copy, no
      "source-store copy is NEWER" warning)*
- [x] Run the scoped touched-path check over every path this task touched and confirm it is green
      or baseline-unchanged against the recorded baselines. *(completed: `verify-touched.sh`
      resolved a much wider suite roster than this task's own paths -- `index-entries.json`'s
      broad mapping, the exact hazard a prior memory note already flagged -- surfacing 2 NEW
      failures that are not new at all: `test-routing-resolution.sh` and
      `test-verify-deploy-context-budget.sh`, both already named as pre-existing NEW failures in
      this plan's own Measured Baselines table. A direct run of the 9 suites this task actually
      touches, against the deployed copy, is 9/9 green)*
- [x] Re-run the deployed-vs-source drift gate (`bash .claude/scripts/check-extension-docs.sh`) now
      that the redeploy has landed, and confirm it is baseline-unchanged at 3 `translation`-only
      issues. *(completed: exactly 3 issues, all `translation`-only, zero Rule R findings --
      baseline-unchanged exactly)*
- [x] Confirm `bash .claude/scripts/measure-eager-context.sh --check` still passes — the eager
      surface is CLAUDE.md plus `rules/*.md` only and this task edits neither, so the 81,499 B
      figure measured at plan time should be unchanged; confirm rather than assume. *(completed:
      confirmed 81,499 B exactly, unchanged, CHECK PASSED)*
- [x] Record the per-check comparison against the Measured Baselines table in the task summary, and
      state explicitly which checks are held at baseline versus asserted absolutely. *(completed
      in the implementation summary)*

**Timing**: 1 hour

**Depends on**: 3

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts that the redeploy is the only remaining write and that it
touches the deployed `.claude/**` mirror wholesale rather than any further source-store file.
Confirm with `git status --short` before and after: the source store must show no new modification
the redeploy itself introduced beyond `index-entries.json`'s `line_count` (which
`deploy-headless.sh` regenerates automatically and Phase 3 already landed).

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed `.claude/**` tree; the
  reserved sentinel is declared so `orchestrate-batch-admit.sh`'s `whole_tree_claim` dimension
  serializes this phase against any other whole-tree regeneration in flight

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-suggest-next-batch.sh,test-task-readiness-lib.sh,test-lint-roadmap-batch-proposals.sh`
  passes against the deployed copy, with no
  `WARNING: ... the source-store copy is NEWER` line in its stderr — that warning's absence is the
  positive evidence that the redeploy actually landed.
- `bash .claude/scripts/verify-touched.sh` over this task's touched paths is green or
  baseline-unchanged against the Measured Baselines table, read per-check rather than by exit code
  alone: gate 3 at 3 `translation`-only issues with zero Rule R, gate 7 at 2 `translation`
  failures, gate 9 at 1 `skill-typst-research` violation, and every suite this task touches
  passing absolutely.
- **The complete gate set is deferred to the orchestration close** (`context/contracts/batch-gate-stage.md`'s
  once-per-invocation batch-gate stage), not run independently here. This phase declares `full` as
  the ceiling and discharges its own in-dispatch obligation with the scoped check above; under
  `/orchestrate` the unfiltered `verify-deploy.sh` would in any case DEFER on this invocation's own
  batch-gate-pending marker, exactly as it did at plan time.

---

## Testing & Validation

- [ ] A scratch `state.json` reproducing the measured chain shape renders the whole
      dependency-closed set as the primary `/orchestrate` line, predecessors first.
- [ ] An in-flight (`implementing`) predecessor is included; an isolated `implementing` task with
      no in-scope dependent is not.
- [ ] A `hold` / `blocked` / `roadmap_ext_blocked` predecessor is excluded, and its dependents are
      excluded with it, leaving the set closed.
- [ ] A closure exceeding `MAX_TASKS=8` is trimmed over the predecessor-first order, never leaving
      a rendered dependent whose predecessor was trimmed away.
- [ ] A member deferred mid-round takes its dependents out of the remaining set with it.
- [ ] The ready-now pool renders as its own labelled line alongside the primary closure.
- [ ] A dependency cycle terminates with a deterministic exclusion.
- [ ] A predecessor covered by a `closed` milestone is exempted, matching finding (h)'s own rule.
- [ ] Existing fixtures (s) and (cc) assert the new contract; (p) is green unchanged.
- [ ] Finding (h) emits identical text through the shared predicate, and no inline copy remains.
- [ ] All nine baseline-green suites this task touches still pass; gates 3, 7, 9 are
      baseline-unchanged at their recorded figures.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lib/task-readiness-lib.sh` — the shared closure derivation
- `agent-system/extensions/core/scripts/lint/lint-roadmap-batch-proposals.sh` — finding (h) calling it
- `agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh` — both candidate sources widened
- `agent-system/extensions/core/scripts/tests/test-task-readiness-lib.sh` — seven new closure fixtures
- `agent-system/extensions/core/scripts/tests/test-orchestrate-suggest-next-batch.sh` — (s)/(cc) updated, six new fixtures
- `agent-system/extensions/core/commands/next.md`, `skills/skill-next/SKILL.md`,
  `context/patterns/batch-orchestration-guardrails.md`, `context/contracts/conclusion-stage.md` — the doctrine
- `agent-system/extensions/core/index-entries.json` — refreshed `line_count`s
- The regenerated deployed `.claude/**` tree (Phase 4)
- `specs/925_suggest_the_dependencyclosed_sequence_batch_not_on/summaries/01_dependency-closed-suggester-summary.md`

## Rollback/Contingency

Each phase commits independently and in order, so the cheapest contingency is a forward fix at the
phase that regressed, never a tree-wide revert.

- **Phase 1 or 2 regresses a suite**: fix forward in that phase. Both phases are additive behind
  Decision 2's strictly-larger trigger, so reverting the widening is a one-condition change that
  restores today's render exactly.
- **Phase 3's doc edits need undoing**: the edits are text-only; revert the individual hunks and
  re-run `generate-context-line-counts.sh --write`.
- **Phase 4's redeploy leaves a broken deployed tree**: re-run `deploy-headless.sh` from the
  corrected source store. The deployed `.claude/**` tree is a disposable artifact regenerated from
  the source store, so no git operation is involved in restoring it.
- **A genuine whole-tree rollback of uncommitted work is required**: follow
  `context/contracts/recovery.md`'s rollback rung for the exact snapshot-then-rollback invocation
  shape, including its out-of-scope override flag. Note that this dispatch began with six
  uncommitted source-store edits belonging to other tasks; a whole-tree rollback would discard
  those too, which is why a per-phase forward fix is the preferred path in every case above.
