# Research Report: Suggest the Dependency-Closed Sequence Batch

- **Task**: 925 - Suggest the dependency-closed sequence batch, not only the ready-now pool
- **Started**: 2026-12-25T02:32:27Z
- **Completed**: 2026-12-25T02:50:00Z
- **Effort**: ~3 hours (research)
- **Dependencies**: None
- **Sources/Inputs**:
  - `agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh` (full read)
  - `agent-system/extensions/core/scripts/lib/task-readiness-lib.sh` (full read)
  - `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` (`compute_dependency_verdict()`
    and its callers, lines ~2259-2470)
  - `agent-system/extensions/core/scripts/orchestrate-batch-admit.sh` (dependency-related grep,
    confirming scope)
  - `agent-system/extensions/core/scripts/lint/lint-roadmap-batch-proposals.sh` (findings g/h)
  - `agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md`
    ("Batching Is the Default" section, lines 1-250)
  - `agent-system/extensions/core/commands/next.md`, `skills/skill-next/SKILL.md`
  - `agent-system/extensions/core/scripts/tests/test-orchestrate-suggest-next-batch.sh` (header
    coverage inventory, letters a-hh)
- **Artifacts**: this report
- **Standards**: report-format.md, source-store-deploy-boundary.md
- **Landing Target**: `library-module` —
  `agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh`'s
  `suggest_from_roadmap_batches()` function (the milestone-wide primary-source widening step),
  with a new shared closure predicate added to
  `agent-system/extensions/core/scripts/lib/task-readiness-lib.sh`.

## Executive Summary

- The suggester's primary candidate source (`suggest_from_roadmap_batches()`) already widens
  across a milestone's whole authored-batch union, but filters that union through
  `task_is_ready()` — a strict "zero unmet dependencies" bar — so a non-terminal predecessor
  (in flight, or merely pending) and everything that chains off it are silently dropped from the
  union before it is ever probed. This reproduces exactly the measured defect: a chain-shaped
  graph renders a width-1 or width-3 suggestion when the real dependency-closed set reaches
  `MAX_TASKS`.
- `orchestrate-batch-admit.sh` (the real admission predicate every candidate is probed through)
  does **not** gate on dependency satisfaction at all — it only checks territory/self-
  modification/session/whole-tree-claim collisions. Passing a non-ready predecessor into the
  probe is therefore safe today; nothing downstream needs to change to tolerate it.
- `orchestrate-cycle-plan.sh`'s `compute_dependency_verdict()` (the real dispatch engine's
  eligibility gate) already treats an in-batch, non-terminal predecessor as an ordinary wave-
  ordering case — "stay silent, a later cycle dispatches it" — and only emits a blocked
  reason when the predecessor is **out-of-batch**. This is the authoritative definition of
  "dependency-closed": every member's `dependencies[]` resolves to either a terminal status or
  another member of the same candidate set.
- `lint-roadmap-batch-proposals.sh`'s findings (g) (zero-ready-member) and (h) (non-dependency-
  closed) already derive both readiness and dependency-closure as jq predicates over
  `task_ids`/`active_projects[].status`/`.dependencies`, including the closed-milestone
  exemption. This is the predicate to extract into a shared library function, not re-derive.
- `batch-orchestration-guardrails.md`'s existing selection doctrine (rule 3, "always include a
  dependent task whose sole prerequisite is already in the batch") already states the human-
  authoring principle the mechanized suggester needs to implement; the doctrine text needs a
  new paragraph documenting the mechanized widening, parallel to the existing "Decision 2"
  milestone-wide-union paragraph.

## Context & Scope

The task's own SCOPE section is explicit and narrow: only the **suggestion surfaces** change.
`orchestrate-cycle-plan.sh`'s actual admission (the dependency-verdict eligibility gate quoted in
the task description) is out of scope and must keep refusing an explicit invocation that omits a
predecessor, with the same blocked-reason text it already gives. This research confirms that
scope is achievable without touching `orchestrate-cycle-plan.sh` or `orchestrate-batch-admit.sh`
at all — the fix is confined to the suggester's own candidate-selection step and the libraries it
already sources.

## Findings

### Current ready-only widening (the defect site)

`suggest_from_roadmap_batches()` (`orchestrate-suggest-next-batch.sh:739-830`) builds its primary
candidate source as the union of a milestone's authored batches' members, filtered through
`task_is_ready()`:

```
if task_is_ready "$tid" && _goal_in_scope "$tid"; then
  union_filtered+=("$tid")
  ...
else
  union_omitted+=("$tid")
fi
```

`task_is_ready()` (`task-readiness-lib.sh`) is a strict zero-unmet-dependency predicate: a task
is ready only when it is non-terminal, not itself `hold|implementing|blocked|partial`, not
`roadmap_ext_blocked`, **and** every `dependencies[]` entry is either absent-or-completed. A task
whose sole predecessor is non-terminal (in flight, or simply not yet started) fails this bar and
is pushed into `union_omitted`, rendered only as a diagnostic line (`--diagnostics`) or a
terminal/absent `FINDING`, never pulled into the candidate set itself, and never recursively
checked for *its own* predecessors either. The fallback mechanical criteria
(`select_candidates_for_criterion` territory/topic/width, `mode_next_batch()`'s Phase 2 loop)
read from the exact same `ready` array (`build_ready_set()`'s output), so the defect is uniform
across both the primary and the fallback sources.

This exactly reproduces the measured scenario: of 37 open tasks with 2 "ready now," the
suggester's union (and its fallback) can only ever contain those 2 (plus whatever else happens to
have zero unmet dependencies), never the 6 further tasks chained onto them.

### The real admission predicate does not gate on dependency state

`orchestrate-batch-admit.sh` is the ONLY thing that establishes admissibility
(`orchestrate-suggest-next-batch.sh`'s own binding constraint (a) in its header). A targeted grep
of every `.dependencies`/`is_terminal` reference in that script (lines 894, 898, 930, 954, 992,
1040, 1148-1150) shows dependency data used **exclusively** to exempt a dependency-chain-connected
pair from the territory-collision comparison set (the "A1 dependency-edge exemption" documented in
`batch-orchestration-guardrails.md`) — never to decide admit vs. defer on dependency-satisfaction
grounds. `defer_reason` is one of `absent_file_scope`, `self_modifying`, `session_active`,
`whole_tree_claim`, `file_scope_collision` — none of them dependency-related. **Consequence for
the fix**: widening the candidate set to include non-ready predecessors and handing the WHOLE
closure, unmodified, to `probe_candidate_set()` / `suggest_from_candidates()` is safe as-is; no
change to the admission script or its consumers is needed.

### The authoritative "dependency-closed" definition

`orchestrate-cycle-plan.sh`'s `compute_dependency_verdict()` (lines 2259-2331) is the single
source of truth the real dispatch engine uses. For each dependency it classifies the predecessor
as: terminal/completed (satisfied, skip), failed (propagates `has_failed_pred`), dangling
(resolves in neither `active_projects` nor the archive — reported, never silently dropped), or
**live and non-terminal**, in which case it is classified purely by **batch membership**:

```
if printf '%s\n' "${task_args[@]}" | grep -qxF "$_cdv_d"; then
  pending_preds_in_batch=...      # ordinary wave ordering -- stay silent
else
  pending_preds_out_of_batch=...  # this task can NEVER become eligible this run
fi
```

An in-batch, non-terminal predecessor is a **non-issue** — "a later cycle of THIS run will
dispatch the predecessor and then this task becomes eligible." An out-of-batch, non-terminal
predecessor is the one that produces the exact blocked-reason text quoted in the task description
(`orchestrate-cycle-plan.sh:2460`). This is precisely the shape the dispatch's SCOPE section says
to leave untouched, and precisely the shape the suggester's own new widening step must reproduce
as its selection rule: **a member's `dependencies[]` resolves either to a terminal task or to
another member of the same candidate set.**

### The exact predicate already exists, twice, outside the suggester

`lint-roadmap-batch-proposals.sh` already computes both halves of this task's own readiness/
closure requirement as jq programs over `task_ids` against `active_projects[].status`/
`.dependencies`:

- **Finding (g)** (lines 406-433): "no member of this batch satisfies `task_is_ready()`" — the
  zero-ready-member case, built from the SAME `task_is_ready()` function this suggester already
  sources (not re-derived).
- **Finding (h)** (lines 435-471): the dependency-closure predicate itself —

  ```jq
  [ $ids[] as $member
    | ($all[] | select(.project_number == $member) | (.dependencies // [])[])
    | select(. as $d | ($all[] | select(.project_number == $d) | ((.status // "") | is_terminal)) | not)
    | select(IN($ids[]) | not)
    | select(IN($closed[]) | not)
  ]
  ```

  i.e. "every dependency of every batch member that is (a) non-terminal, (b) not itself a batch
  member, and (c) not covered by a closed milestone" — exactly the out-of-batch, non-terminal,
  non-closed-milestone predecessor set `compute_dependency_verdict()` flags. `$closed` is the
  union of every `closed`-milestone's batches' `task_ids` (lines 445-449) — the exemption for "a
  closed milestone's members are done in substance even if a stale non-terminal status lingers."

The dispatch's own instruction ("reuse that derivation rather than writing a second copy")
is directly actionable: finding (h)'s jq program (minus the lint-specific finding-rendering
wrapper) is the closure membership test the suggester needs; the closed-milestone exemption
should travel with it.

### Truncation is not closure-aware today, and must become so

`suggest_from_roadmap_batches()` truncates the ready union with a flat slice,
`union_filtered=("${union_filtered[@]:0:$MAX_TASKS}")` — first-N in authored-batch-then-insertion
order, with no awareness of which members are predecessors of others. The existing
"territory-mandatory-members-first" convention (`select_candidates_for_criterion`'s territory
pass, and the batch-size-cap doctrine in `batch-orchestration-guardrails.md`) already establishes
the precedent this fix needs to extend: **a predecessor must be ordered, and trimmed, before its
dependents** — a cap that keeps a dependent but drops its predecessor would render a batch that is
no longer dependency-closed, defeating the whole point of the fix. Any new closure-widening
code must therefore compute a predecessor-first (topological) order over the closure, and apply
`MAX_TASKS` only after that ordering, exactly as the territory pass already orders its own groups
before any cap is applied.

### Session-held-lock clarification

The dispatch's instruction that "a predecessor MUST NOT be dropped from the set merely because a
live session currently holds it" refers to `task-lock.sh`'s concurrency lock, not to a task's
own `state.json` status. Nothing in `build_ready_set()`, `suggest_from_roadmap_batches()`, or
`orchestrate-batch-admit.sh`'s territory/collision logic inspects lock state when deciding
closure membership — locks are checked only at actual dispatch time (Move 2) and at the
session-registry defer dimension (`defer_reason: "session_active"`), both already outside this
suggester's own candidate-selection step. This confirms the closure-widening fix needs no lock-
awareness of its own: it is purely a `state.json` `status`/`dependencies[]` walk, matching
finding (h)'s own predicate, which also never reads lock state.

### Rendering and documentation surfaces that encode the old contract

- `commands/next.md` (line 11) and `skills/skill-next/SKILL.md` (line 9) both describe the
  suggester as offering "its widest admissible **ready** set" — language that must change to
  name the dependency-closed sequence batch as primary, with the ready-now union demoted to a
  secondary, explicitly labelled option, per the task's DONE WHEN criterion.
- `batch-orchestration-guardrails.md`'s "Batch-size floor" subsection (lines 160-166) already
  documents Decision 2's milestone-wide ready-union widening as "the suggester's primary
  candidate source." That same subsection is the natural landing point for a new paragraph
  documenting the dependency-closure widening on top of it — the two are additive layers on the
  same primary-source step, not competing designs.
- `test-orchestrate-suggest-next-batch.sh`'s own header inventory (letter p) currently documents
  the behavior that must change: "a proper-subset union omits a not-ready member silently by
  default and restores its reason under `--diagnostics`." Once closure-widening lands, an omitted
  member that is itself a dependency of an included member is no longer silently omitted — it is
  pulled into the set. Only a member genuinely unrelated to any included member's dependency edge
  (and not itself a dependency-chain root worth pulling in) keeps the old silent-omission
  behavior. This test's fixtures and the letter-(p) assertion need updating to the new contract,
  not merely re-running.

## Decisions

1. **The fix is confined to candidate selection, never to admission.** Both admission scripts
   (`orchestrate-batch-admit.sh`, `orchestrate-cycle-plan.sh`) already tolerate or already
   implement everything the widened suggestion needs; no change to either is in scope or
   necessary, matching the task's own SCOPE ruling.
2. **The closure predicate is extracted, not re-derived.** `lint-roadmap-batch-proposals.sh`
   finding (h)'s jq program (closed-milestone exemption included) is the one correct definition
   of "out-of-batch, non-terminal, non-closed-milestone predecessor"; a new shared function in
   `task-readiness-lib.sh` (the library both the suggester and the lint already source) should be
   the single implementation both consumers call.
3. **Truncation must preserve closure.** Any `MAX_TASKS` cap applied to the widened set must be
   applied over a predecessor-first (topological) ordering of the closure, not over the current
   insertion-order slice — otherwise a cap can silently break the very property the fix adds.

## Recommendations

1. Add a closure-widening function to `task-readiness-lib.sh` — given a seed set of task numbers
   (the milestone-wide ready union, or, in the non-milestone fallback case, the per-criterion
   selected set), repeatedly pull in any `dependencies[]` member that is non-terminal, not
   already in the set, and not covered by a closed milestone (reusing finding (h)'s exemption),
   until a fixed point is reached or `MAX_TASKS` is hit. Emit the result in predecessor-before-
   dependent order (a stable topological sort over the closure's own intra-set edges), so a later
   `MAX_TASKS` truncation never separates a predecessor from a dependent still in the rendered
   set.
2. Wire this function into `suggest_from_roadmap_batches()` immediately after the existing
   `task_is_ready()` filtering pass (and, parallel to it, into `mode_next_batch()`'s single-
   criterion mechanical fallback), so both the primary and fallback sources benefit uniformly —
   the defect is present in both today.
3. Render the dependency-closed sequence batch as the primary suggestion whenever the closure is
   strictly larger than the ready-only union (the "chain-shaped" trigger named in the task), and
   keep the ready-only union available as its own clearly labelled secondary rendering (e.g. a
   `(ready now: ...)` line) rather than dropping it — satisfying the task's "the ready-now pool
   stays available as a distinct, labelled rendering" requirement.
4. Update `commands/next.md`, `skills/skill-next/SKILL.md`, and
   `batch-orchestration-guardrails.md`'s batch-size-floor subsection to state the new doctrine,
   each pointing at the single shared closure function rather than restating its algorithm.
5. Update `test-orchestrate-suggest-next-batch.sh`'s letter-(p) fixture/assertion (and any sibling
   fixtures asserting the old "non-ready member always silently omitted" behavior) to the new
   contract, and add fixtures covering: a chain-shaped graph rendering the full closure as
   primary; a predecessor covered by a closed milestone correctly excluded from forcing inclusion;
   and a `MAX_TASKS`-exceeding closure truncated without separating a rendered dependent from its
   rendered predecessor.
6. Before any edit, measure and record the current `bash .claude/scripts/verify-deploy.sh`
   baseline exit/finding set, per the task's own DONE WHEN criterion — this is a plan/
   implementation-phase precondition, not a research-phase action, but is flagged here so the
   plan opens with it rather than discovering the requirement mid-implementation.

## Risks & Mitigations

- **Risk**: a widened closure could balloon past `MAX_TASKS` on a deeply-chained graph, silently
  dropping a mid-chain member and leaving a dangling dependent in the rendered set.
  **Mitigation**: truncate only after computing the predecessor-first order (Recommendation 1);
  if the full closure exceeds `MAX_TASKS`, render the explicit reason (mirroring the existing
  territory-mandatory-group-exceeds-cap handling already documented in
  `batch-orchestration-guardrails.md`'s batch-size-cap section) rather than a silently-broken
  partial chain.
- **Risk**: conflating "non-terminal predecessor" with "lock-held predecessor" could wrongly
  exclude a genuinely includable in-flight predecessor. **Mitigation**: confirmed above that
  closure membership never needs to read lock state at all — only `status`/`dependencies[]`.
- **Risk**: widening candidates handed to `orchestrate-batch-admit.sh` could change its verdicts
  in an unexpected way. **Mitigation**: confirmed above that the admission script never gates on
  dependency state, so this is a non-issue, but this should be re-verified with a live probe
  fixture during implementation rather than taken only on this report's word.

## Context Extension Recommendations

None — the relevant context (readiness/closure predicates, admission scope, doctrine text) is
already documented across the files cited above; this task's own fix should extend those files
in place rather than create new context documentation.

## Appendix

- Search queries used: `grep -n "that are not in this batch"`,
  `grep -n "compute_dependency_verdict"`, `grep -n "\.dependencies\b\|is_terminal\|status =="`
  against `orchestrate-batch-admit.sh`, `grep -n "finding\|dependency-closed\|non-dependency-closed\|zero-ready"`
  against `lint-roadmap-batch-proposals.sh`, `grep -n "ready-now\|ready pool\|readiness predicate\|zero unmet\|dependency-closed\|dependency-aware wave"`
  against `batch-orchestration-guardrails.md`.
- References: see Sources/Inputs above for full file list and line ranges cited inline.
