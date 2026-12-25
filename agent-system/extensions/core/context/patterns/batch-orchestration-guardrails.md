# Batch Orchestration Guardrails

This file documents the *principles* that govern admission control and batch composition for
batched `/orchestrate` invocations — when a guardrail must block dispatch, when it may merely
warn, how both answers should change (or not change) as batch size grows, and which open tasks
belong together in one batch in the first place. The *mechanisms* that implement these
principles already exist and are documented elsewhere; this file cross-references them by path
rather than restating their algorithms. This file defines no new behavior and changes no
skill, command, script, or agent file.

## Batching Is the Default: Selection Criteria and Conflict Resolution

`/orchestrate N[,N-N]` performs dependency-aware wave dispatch uniformly for a batch of one task
or many (see `commands/orchestrate.md`'s Constraints section). Because the mechanism is already
uniform, batching related open tasks into ONE `/orchestrate` invocation is the normal way to work
this system, not a specialized throughput optimization reserved for large backlogs. A single-task
invocation remains fully correct and unpenalized — it is simply the batch-of-one case of the same
mechanism, not a separate default posture.

**Boundary with task-count reasoning at creation time**: this section governs which
*already-created* tasks are RUN together in one `/orchestrate` invocation. How many tasks are
CREATED from a set of findings in the first place is a separate, upstream decision governed by
Component 0 (Task-Count Reasoning) in
`.claude/docs/reference/standards/multi-task-creation-standard.md`. Neither section subsumes the
other, but they are complementary: findings correctly consolidated into one task under Component
0 never reach this section's batching question at all, while tasks correctly left separate under
Component 0 (a genuine `file_scope`/domain/dependency/size divide) are exactly the candidates this
section's selection criteria then decide whether to batch.

### Why batch-as-default, not batch-as-optimization

The strongest argument for batching is not throughput — it is collision visibility. The three
admission layers documented below (creation-time overlap, runtime wave/cycle-split, lock
acquisition) can only compare tasks they can see together, within one invocation's candidate set
or the currently-held-lock set. Two related tasks dispatched from two separate `/orchestrate`
invocations are mutually invisible to every in-batch check — nothing retroactively notices they
should have been serialized. Batching is therefore the mechanism by which a real collision becomes
checkable at all; running related tasks apart does not avoid the collision, it only removes the
machinery's ability to see it.

### The three selection criteria

Three criteria inform which open tasks belong in one batch, and they do not always agree:

- **Shared file territory** — tasks whose declared `file_scope` (or otherwise known intent)
  overlaps in the files they touch.
- **Topic cohesion** — tasks sharing a `topic` field in `specs/state.json`, so one agent's
  research or implementation context warms the next.
- **Graph shape** — the shape of the batch's intra-batch dependency graph: a single connected
  component drains cleanly wave-by-wave, while a set of mutually independent tasks maximizes
  wave-1 width and therefore concurrency.

### The dominance rule

**Shared file territory > topic cohesion > graph shape (width).** Apply in this order:

1. **Shared file territory is mandatory, never optional, for a narrow overlap.** If two open,
   non-terminal candidate tasks touch overlapping files, batch them together whenever both are
   realistic candidates for this invocation — even when doing so collapses the batch to width 1
   (full serialization) and gains nothing from parallel dispatch except collision visibility.
   That visibility is a correctness property, not a throughput optimization, so it outranks width
   every time the two disagree.

   **Narrowness qualifier.** This mandate is scoped to a *narrow* overlap, the same scoping test
   Component 0 of `docs/reference/standards/multi-task-creation-standard.md` already applies at
   task-creation time: "a shared narrow `file_scope` entry or one named acceptance gate — not a
   broad, widely-edited infrastructure file or a directory-root scope." A shared *coarse* path —
   a repository-root gate script, a registration manifest, a shared README, a CHANGELOG, or any
   entry that would independently trip `validate-state.sh` Check 8's coarse-`file_scope`
   WARN — does not, by itself, make every task touching it one mandatory group. Two measured
   instances (re-measured 2026-10-09, superseding the 2026-10-06 figures that first surfaced this
   gap): declaring `agent-system/extensions/core/manifest.json` in a proposed `file_scope` ties 4
   open (non-terminal) tasks into one nominal "mandatory" group in this repo purely via a
   registration file (9 tasks have ever declared it; 4 remain open) — this task's own host-script
   choice for its edge-backfill primitive below deliberately keeps that primitive's own
   registration file out of its `file_scope` specifically to avoid inflating its own mandatory
   group; and in a sibling repository, one directory-rename task declaring roughly 135 paths in
   `file_scope` overlaps nine other open tasks purely through footprint breadth. **Taken
   literally, rule 1 can therefore demand a group larger than `MAX_TASKS` below**, which the cap
   then silently trims — a narrow overlap stays mandatory and untouched by this qualifier; only a
   coarse, repo-wide path is exempted from *triggering* mandatory grouping on its own.

   **Cap-aware fallback.** When a territory-mandatory group (narrow overlaps only) would itself
   exceed `MAX_TASKS`, the batch-size cap's own truncation-precedence rule governs this case
   already — see `### The batch-size cap (MAX_TASKS)` below — list territory-mandatory members
   first so a trim to 8 never splits a territory-mandatory group off the end. This qualifier
   introduces no second, competing fallback.

   **Owner-blocked carve-out.** Rule 1's mandate is suspended when the would-be predecessor
   cannot progress — blocked on an owner action, `[PARTIAL]` behind something no task in this
   system can unblock, or held with no resolving task — because an edge would park a dispatchable
   task behind something permanently stalled. Separation is then correct, and the batch proposal
   (or roadmap batch block) MUST state the reason rather than emit a bare exclusion; omitting the
   reason is itself a defect, since a bare exclusion is indistinguishable from an overlooked
   overlap. Worked instance: a pair overlapping on five
   `components/framed_channel/certificate/*.txt` files in a sibling repository, deliberately left
   unwired for exactly this reason.

   **Default move on an unordered overlap.** When neither the narrowness qualifier nor the
   owner-blocked carve-out applies, the default move for two territory-overlapping candidates
   with no existing ordering is to add a serializing `dependencies[]` edge
   (`update-task-status.sh --depends-on-add`; see that flag's own direction rule) and run them as
   a sequence in the same invocation — never to leave the overlap as an unresolved exclusion.
   **For the `in_batch` case, this move is now MECHANIZED at admission**, not merely a
   prescription for a human or roadmap author to carry out by hand: an unordered `in_batch`
   `file_scope_collision` auto-edges this exact `dependencies[]` entry at the defer loop in
   `orchestrate-cycle-plan.sh` (see "Shared-Record Territory Class" below for the sibling
   mechanism covering a declared append-only path, and the mechanism's own documentation
   alongside it for the auto-edge itself). What remains manual: the `cross_batch` case (never
   auto-edged, since the two tasks may not even be scheduled in the same batch-authoring pass),
   and any ordering an author wants for reasons other than file overlap.
2. **Topic cohesion beats width when filling remaining slots.** Once every territory-mandatory
   member is included, fill any open slots (subject to the batch-size cap below) with
   dispatch-safe same-topic candidates BEFORE adding any off-topic candidate. "Dispatch-safe"
   means non-terminal and not already blocked or held by a foreign lock. An off-topic candidate
   with no territory link to the batch may be added only as filler, once every dispatch-safe
   same-topic candidate is already in — this is a rule, not a judgment call: topic beats width.
   (An off-topic candidate that DOES share territory with a batch member is not filler — rule 1
   already made it mandatory, regardless of topic.)
3. **Graph shape is the residual tie-breaker**, applied only among candidates rules 1-2 already
   selected or left as ties. Prefer whichever addition widens wave 1 (adds a task with no
   in-batch dependency edge) over one that only extends an existing chain — but always include a
   dependent task whose sole prerequisite is already in the batch, since apart from that
   invocation the dependent cannot make progress at all. Wave dispatch handles a mixed graph
   (part chain, part independent singletons) correctly on its own; graph shape is a preference
   between otherwise-equal candidates, never a reason to exclude one.

**Worked resolution of the three pairwise conflicts:**

| Conflict | Winner | Why |
|---|---|---|
| Shared file territory vs. graph shape (width) | Territory | A collision left unbatched is invisible to every admission layer; width is a throughput preference, territory-driven serialization is a correctness requirement. |
| Shared file territory vs. topic cohesion | Territory (rarely actually conflicts) | Topic-cohesive tasks that also share territory were already going to be forced together by territory alone (or by the creation-time auto-`dependencies[]` edge — see `docs/reference/standards/multi-task-creation-standard.md`'s `### 4a. File Footprint Capture and Overlap Detection (Automatic)`); topic cohesion never has a reason to exclude a territory-mandatory task, since excluding it would only lose the visibility gain for no benefit. |
| Topic cohesion vs. graph shape (width) | Topic | Fill open slots with dispatch-safe same-topic candidates before any off-topic filler (rule 2 above). Width only decides ordering *among* the topic-cohesive candidates that pass the fill rule, or among off-topic filler once same-topic candidates are exhausted. |

### The batch-size cap (MAX_TASKS)

A batch is trimmed to its first 8 tasks (`MAX_TASKS=8`; see
`docs/architecture/orchestrate-state-machine.md`'s `### Batch Size Cap (MAX_TASKS)`) before
dispatch. Selection must respect this:

- Keep a proposed batch at 8 or fewer tasks.
- List territory-mandatory members (rule 1) first in the invocation's task-number list, so a trim
  to 8 can never split a territory-mandatory group off the end.
- If a single territory-mandatory group alone exceeds 8 tasks, it cannot be admitted as one
  invocation. Run it as consecutive batches in dependency order instead, and accept — explicitly,
  not silently — that cross-batch collision visibility is lost for the portion split across
  invocations; that loss is the same blind spot the "Why batch-as-default" argument above
  describes for any two tasks run apart.

### Batch-size floor (target width)

A SEPARATE bound from the cap above, at the other end of the range: a rendered next-batch
recommendation targets a width of 3-7 tasks, strictly INSIDE `MAX_TASKS=8`. The two bounds read
together — the cap says "never more than 8"; the floor says "aim for at least 3, usually not
more than 7." Both `orchestrate-suggest-next-batch.sh` (`TARGET_WIDTH_FLOOR`/
`TARGET_WIDTH_CEILING`) and `agents/roadmap-agent.md`'s "Deciding Batches" composition guidance
read from this same band.

- **The band is informational, never a selection gate, at suggestion time.** The suggester's
  primary candidate source is the chosen milestone's own ready-member union, widened across ALL
  of its own authored batches (never a per-candidate-size-adjusted target the union must reach
  before it is allowed to stand alone) — the union renders once it is probe-verified, whatever
  its width, and the band surfaces only as informational text in the suggester's own footer
  line (width vs. the floor-7 band). A single-task render needs no separate justification text:
  the footer's own width figure already says what it is.
- **The suggester mechanizes selection rule 3's own dependent-inclusion principle** ("always
  include a dependent task whose sole prerequisite is already in the batch", above) rather than
  leaving it to human authoring alone. Both of the suggester's candidate sources (the
  milestone-wide union and the single mechanical fallback criterion) compute the maximal
  dependency-closed subset reachable from their own selected candidates --
  `scripts/lib/task-readiness-lib.sh`'s `compute_dependency_closure()` /
  `dependency_closure_capped()`, a shared, predecessor-first-ordered derivation neither candidate
  source re-implements -- and render that closure as the PRIMARY suggestion whenever it is
  strictly larger than the ready-only selection: a chain-shaped graph with only one ready member
  renders its whole genuinely dispatchable, dependency-closed sequence (up to `MAX_TASKS`), not a
  width-1 suggestion, because `/orchestrate` itself dispatches a batch in dependency-aware waves,
  so a predecessor and its dependents can run together, unattended, in one invocation. An
  `implementing`/`partial` predecessor held by a live session is still included in that closure
  (a transient lock only defers that one task for a cycle; it never makes the batch itself
  wrong) but ONLY as a predecessor of an already-included member, never pulled in standalone.
  The ready-now pool (zero unmet dependencies today) survives as its own distinct, labelled
  rendering alongside the closure, never replaced by it. This is a SUGGESTION-
  SURFACE widening only: `orchestrate-cycle-plan.sh`'s own admission predicate
  (`compute_dependency_verdict()`) and its blocked-reason text are unchanged, so an explicit
  `/orchestrate` invocation that omits a predecessor still refuses exactly as it always has --
  see `docs/architecture/orchestrate-state-machine.md` for that admission contract.
- **The floor still targets authoring.** `roadmap-agent`'s own "Deciding Batches" composition
  guidance still aims for the 3-7 band when composing a NEW authored batch, since that is a
  judgment call at authoring time about how much work to group together. That target is
  independent of how the suggester renders an EXISTING milestone's ready union at suggestion
  time — the two are no longer coupled through a shared short-circuit, only through reading the
  same band.
- **Ownership split for width**: the authoring agent (`roadmap-agent`) targets the band when
  composing a batch; the suggester never re-derives or enforces that target against an existing
  milestone's own ready union, because doing so would relitigate an authoring decision the
  suggester has no basis to override.

### Within-group priority ordering and goal scoping

Two strictly additive refinements layer on top of the three selection criteria above, neither
touching which candidates get selected or how they get grouped:

- **Priority ordering is WITHIN a selection-doctrine group only, never across groups.**
  `orchestrate-suggest-next-batch.sh`'s `select_candidates_for_criterion()` orders each of the
  three criteria's own members by `(task_priority_rank, task_number)` ascending --
  `critical(0) > high(1) > medium(2) > unset/unrecognized(3) > low(4)`, read from
  `scripts/lib/task-readiness-lib.sh`'s `READY_PRIORITY_RANK` -- strictly WITHIN each territory
  group, each topic group, or the flat width list. Group partition, group visit order, which
  doctrine runs, and doctrine order are every one of them untouched. This is what provably
  preserves the batch-size cap's own territory-mandatory guarantee above: a `--max-tasks` trim
  can never split a mandatory group off the end, because reordering NEVER happens across a group
  boundary, only inside one.
- **`--goal <value>` scopes WHICH candidate sets get probed, never WHAT establishes
  admissibility.** The value resolves once, before any probe, against exactly two rosters in
  order: `active_topics` (exact, case-insensitive), then `roadmap_milestones[].id` (exact,
  case-insensitive) -- no substring or fuzzy matching, no third matching mode. A topic match
  intersects the ready pool with every task sharing that `topic`, before either the milestone-wide
  union or the single mechanical fallback criterion runs, so both see the scoped pool. A
  milestone match PINS the primary source to that milestone (overriding the maturity-candidate
  pick) AND scopes the mechanical fallback to the union of that milestone's own batches'
  `task_ids` -- so the goal stays effective even when that milestone's whole ready union defers,
  never reverting to the unscoped pool. An unmatched goal renders one explicit line naming both
  rosters checked and probes nothing, rather than a silent fall-through. `--goal` is accepted for
  `--next-batch` (Mode A) only.
- **The `/next` command is the cold-start entry point** for this suggestion mechanism -- see
  `commands/next.md` and `skills/skill-next/SKILL.md`. It is read-only by default and ends in at
  most one `AskUserQuestion` gate that lands a proposed dependency edge through the script's own
  pre-existing `--write-edges` path, never a second implementation of that write.

### Territory is a human judgment, not a machine derivation (scope note)

This document's admission layers (below) derive collisions mechanically from `file_scope`; the
selection criterion here is different — it asks a human proposing a batch to recognize likely
shared territory *before* creation-time auto-edges or runtime admission ever run, since neither
mechanism exists to choose which tasks a human types into one `/orchestrate` invocation in the
first place. This section does not specify or depend on any machine derivation of "shared
territory" as a selection input — `file_scope` declaration granularity, **`file_scope` backfill**
(populating the field itself — see `backfill-file-scope.sh`), and absent-scope admission posture
are owned by the file-scope-lifecycle topic and are out of scope here. Where `file_scope` is
undeclared or coarse, apply this criterion as ordinary human judgment about which tasks are
likely to touch the same code, not as a lookup against a machine-computed set.

**This disclaimer does not extend to dependency-edge backfill.** Adding a serializing
`dependencies[]` edge between two tasks already known to overlap (via `update-task-status.sh
--depends-on-add`) is a distinct operation from `file_scope` backfill above — it does not touch
`file_scope` granularity or declaration at all, it only sequences two tasks whose overlap is
already known. That operation is in scope here and is the default move named by rule 1 above.

### Worked example

Five open tasks share `topic: "x"`: `A`, `B`, `C`, `D`, `E`. Two of them (`A`, `B`) declare
overlapping `file_scope`; a third (`C`) depends on `A`; `D` and `E` are unrelated to any of the
other four and to each other. Applying the rule above: `A` and `B` are mandatory together
(territory, rule 1) and listed first. `C` joins next — topic-cohesive, and its dependency edge to
`A` means it cannot dispatch usefully apart from the same invocation that resolves `A` (rule 3's
"always include a dependent whose prerequisite is already in the batch"). `D` and `E` are optional
adds — topic-cohesive and territory-clean, so batching them costs nothing and both widen wave 1
(rule 2's fill order, then rule 3's width preference). The batch stays at 5, under the cap. The
resulting invocation is `/orchestrate A,B,C,D,E`, whose intra-batch dependency graph is
`{A: [], B: [], C: [A], D: [], E: []}` — wave 1 dispatches `A, B, D, E`, wave 2 dispatches `C` —
and every territory-sharing pair (`A`, `B`) is visible to the admission layers because they were
batched together.

**Variant — territory beats topic.** Suppose a sixth task, `F`, shares no topic with `A`-`E` but
declares a `file_scope` overlapping `A`'s. Rule 1 is unconditional on topic: `F` is mandatory
alongside `A` regardless of the topic mismatch, giving `/orchestrate A,F,B,C,D,E` (territory-
mandatory members `A`, `F`, `B` listed first). `F` is not filler — it was never competing with `D`
or `E` for a slot; it was forced in by rule 1 before rule 2's fill order is even reached.

### Rendering an unordered territory overlap in a batch plan

For an unordered territory overlap — two candidates whose `file_scope` collides with no existing
`dependencies[]` edge between them — a roadmap or batch plan **picks an order and records the
serializing edge**, rendering the pair as a sequence (per rule 1's default-move paragraph above).
A bare "never with" note is never an acceptable *terminal* rendering of a genuine overlap: it
under-renders the finding (the correct response to a real overlap is a sequence, not silence
about it), and — measured against the real overlap predicate in a sibling repository's own
`scripts/lib/file-scope-overlap.sh` — a "never with" note can itself be *false*. Of four such
notes found there, three were genuinely territory-backed (a shared component directory, a shared
gate script, a shared set of certificate files) but a fourth named a pair that is provably
disjoint under that repository's own overlap predicate — the convention had manufactured a false
exclusion. Where an edge is genuinely inadmissible, the owner-blocked carve-out above governs:
the render is then a *reasoned* exclusion naming the blocker, never a bare one.

**Boundary.** The ROADMAP batch-block grammar and the declarative sentence a generator emits
belong to the roadmap-generation and batch-proposal-lint topics, not to this document — this
section states the posture those surfaces render, and does not define the grammar or the lint
itself.

**This rendering prescription is now half-mechanized for the `in_batch` case.** A roadmap or
batch author still picks the order and renders it for a `cross_batch` overlap, or for any
ordering wanted for reasons other than file overlap — but for an unordered `in_batch`
`file_scope_collision`, the edge this section tells an author to pick and record by hand is
auto-added at admission instead (see "Shared-Record Territory Class" below), leaving no
rendering obligation for that specific case: the sequence already exists in `dependencies[]` by
the time any batch plan would otherwise need to express it.

## The Three Existing Admission Layers

Batch admission control in this system is not a single check but three layers, each with a
different scan scope, that together approximate a combined optimistic-pre-check-plus-pessimistic-lock
concurrency strategy:

1. **Creation-time** — the pairwise directory-prefix overlap algorithm defined in
   `file-footprint-overlap.md` is run once across a batch of tasks proposed together at creation
   time, and a serializing `dependencies[]` edge is auto-added for every overlapping pair with no
   existing edge. Scan scope: the creation batch only.
2. **Runtime wave/cycle-split check** — before dispatching any wave or cycle containing 2+ tasks,
   the same overlap algorithm is re-applied to every pair already collected into *this
   invocation's* task set. On overlap with no `dependencies[]` edge, the lower-priority task
   (higher project number) is deferred to a later wave/cycle — never failed. Scan scope: this
   invocation's task set only.
3. **Lock-acquisition-time** — at per-task lock acquire, the acquiring task's `file_scope` is
   compared against every *other currently-held* lock's `file_scope`, repo-wide. A fresh
   overlapping foreign lock causes refusal; a stale one warns and proceeds. Scan scope: every
   currently-held lock, repo-wide.

A fourth, orthogonal dimension is layered on top of the batch-admission layer (layer 2's
cross-batch extension, `orchestrate-batch-admit.sh`): the **self-modification hazard** check. It
is not a new scan scope — it reuses layer 2's existing single-`specs/state.json`-read admission
call — but a different *predicate* evaluated on the same candidate before the pairwise overlap
scan runs at all: does the candidate's own `file_scope` name an orchestrator-critical file? See
"Self-Modification Hazard: The Fourth Admission Dimension" below for the full rationale.

Layers 1-2 are a cheap, no-agent-invoked, optimistic pre-check: they decide whether to even
attempt concurrent dispatch. Layer 3 is a pessimistic enforcement lock: it is the mutex that
actually prevents two concurrent writers. The layers are independently sound, but their scan
scopes do not overlap perfectly — a task that is neither in this invocation's set nor currently
holding a lock is invisible to layers 1-3 simultaneously. Closing that gap is a scan-scope
question, addressed under Non-Negotiables and the Open Design Fork below, not a new-check
question.

**A FIFTH, bounded input — the session registry — narrows this gap further, without eliminating
it.** Both layer 3 (`task-lock.sh`'s `cmd_acquire`) and the layer-2 cross-batch extension
(`orchestrate-batch-admit.sh`) now additionally consult `specs/.sessions/*.json` — a live
registered session's own precomputed, UNIONED `file_scope` across every task it covers (see
`file-footprint-overlap.md`'s "Three Contention Inputs" section for the full asymmetry between
this input and the other two). This closes a specific sub-case the state.json collision scan
alone could not: a session ACTIVELY WORKING a task whose declared `file_scope` alone would not
overlap the candidate, but whose session-wide UNIONED footprint (spanning several covered tasks
at once) does. **What remains genuinely invisible, by design, is narrower than before, and
precisely stated rather than left implicit: a task with no held lock, no live session currently
covering it, AND — the residual case worth naming explicitly — a TERMINAL status.** A terminal
task is excluded from ALL three inputs' scans on purpose (a completed/abandoned/expanded task
will not write anything and must never block dispatch), so this is an intentional non-goal, not
an accidental gap. A genuinely idle, NON-terminal task with no lock and no live session is NOT in
this residual set — its declared `file_scope` remains visible to `orchestrate-batch-admit.sh`'s
pre-existing `specs/state.json` collision scan regardless of lock or session state, exactly as it
was before the session-registry input was added. Do not read the session-registry addition as
having closed MORE than this: it adds one more live signal alongside held locks and
`state.json`, it does not change what `state.json` itself already made visible.

**A SIXTH dimension — the whole-tree-claim convention — closes a hazard class none of the above
five can express: a plan phase that invokes WHOLE-TREE REGENERATION is an implicit scope claim
over the ENTIRE deployed tree, not any one declared path.** Layered onto the SAME layer-2
cross-batch extension as the self-modification and session-registry dimensions (it is a shape
distinction applied to `orchestrate-batch-admit.sh`'s existing collision scan, not a new scan
scope), it serializes two tasks whose real declared `file_scope` sets are strictly disjoint on
paper but whose plans both end in a redeploy phase — exactly the gap no path-overlap predicate
can see, because the claim is never written in any real path at all. See "Whole-Tree Regeneration
Hazard: The Sixth Admission Dimension" below for the full mechanism, the rejected zero-code
alternative, and the explicit non-goal.

## Blocking vs. Advisory: The Criterion

A guardrail is **BLOCKING** — refuse to dispatch, i.e. defer — if and only if **both** of the
following hold:

1. It is computable purely from on-disk structural state, without invoking any agent.
2. The harm of proceeding anyway is silent and hard to detect after the fact (concurrent file
   corruption, acting on stale context, an unmet dependency treated as satisfied).

A guardrail is **ADVISORY** — warn, then continue — when either of these fails: the underlying
signal is inherently a heuristic or estimate rather than a hard fact, or the condition being
flagged is not this invocation's to fix. Advisory never means unlogged or silent; every advisory
signal must still surface a visible warning.

This is a conjunction of two conditions, not a single cost condition. A check that is cheap but
whose signal is a heuristic (for example, a drift-percentage estimate) is still advisory. A check
that is expensive but structural and silently-harmful if skipped is still blocking; cost alone
never demotes a check to advisory.

### Classification Table

| Guardrail | Classification | Why |
|---|---|---|
| File-scope overlap, `in_batch` (creation-time and runtime wave/cycle-split, colliding task is itself one of the invocation's candidates) | BLOCKING | On-disk `file_scope` comparison, no agent invoked; every `in_batch` candidate is imminently dispatched by construction, so an unserialized overlap risks silent concurrent-write corruption discovered only later |
| File-scope overlap, `cross_batch` (colliding task is NOT one of the invocation's candidates) | BLOCKING when the colliding task carries execution evidence (status in `researching`/`planning`/`implementing`); ADVISORY when it does not (NARROWED in `orchestrate-batch-admit-v5`, see `docs/architecture/batch-admit-schema.md`'s Version History) | An overlap against an IN-FLIGHT cross-batch task satisfies both halves of the criterion above exactly as the `in_batch` row does — computable from on-disk state, and the harm of skipping is a silent concurrent write, because that task really is running. An overlap against a provably IDLE cross-batch task (no execution evidence) satisfies neither: there is no second session to write concurrently — the colliding task simply is not running — so the residual concern is ORDERING, not concurrent-write corruption, and ordering is exactly what `dependencies[]` exists to express. That case is surfaced loudly via `idle_overlap_advisory` on an `admit` verdict rather than blocked, so it is never silent even though it does not block. |
| Held lock (lock-acquisition-time) | BLOCKING | On-disk lock state, no agent invoked; proceeding past a live lock risks the same silent corruption |
| Unmet predecessor (dependency-graph eligibility) | BLOCKING | On-disk dependency edge and terminal-status check, no agent invoked; treating an unmet dependency as satisfied is silent and hard to detect after the fact |
| Self-modification hazard (candidate `file_scope` names an orchestrator-critical path) | BLOCKING | Computable from the candidate's own on-disk `file_scope` against a fixed, declared critical-path list — no agent invoked; the harm (an unverifiable orchestrator-machinery fix committed automatically as part of a multi-task dispatch) is silent and hard to attribute later, satisfying both halves of the criterion |
| Heuristic drift-percentage signal | ADVISORY | The signal is an estimate from a fork's plan inspection, not a hard fact — fails condition 1's structural-fact requirement in spirit even though it reads on-disk state, because the *derived* percentage is inherently approximate |
| Absent completion-marker verification signal (`plan_markers_verified` missing or false) | ADVISORY | Per the handoff schema's own documented behavior, this warns but does not block the next lifecycle phase — the condition is logged, not gated, because it is deliberately designed as a non-blocking signal |
| Postflight completion-deploy gate (a source-store-touching task's own `modified_files` overlap `agent-system/extensions/**` AND the deploy is provably stale) | BLOCKING | Computable purely from on-disk state — the refusing task's own `.return-meta.json` `modified_files` plus a path-scoped `git log -1` freshness comparison, no agent invoked; the harm of proceeding (`[COMPLETED]` while the fix is absent from the running `.claude/` tree) is silent and discoverable only much later, as the research for this mechanism found for four already-completed tasks — satisfying both halves of the criterion exactly as the Self-Modification Hazard row above does |
| Absent `file_scope`, `in_batch` (NEW in v6; see "Absent file_scope Hazard" below) | BLOCKING | Computable purely from on-disk state (the candidate's own `file_scope` key/value against the co-dispatch set), no agent invoked; the harm — an undeclared scope silently making the collision guard unable to compare anything, measured live as concurrent edits to a shared orchestrator-critical gate script across eight co-dispatched candidates with zero collision-guard coverage — is silent and hard to detect later, satisfying both halves of the criterion exactly as the `in_batch` file-scope-overlap row above does |
| Absent `file_scope`, `cross_batch` (NEW in v6) | ADVISORY | Fails condition 2 at the measured coverage level this repository currently has: the backfill mitigation this ruling depends on has NOT landed uniformly across the repositories this system deploys into (one deployment repository measured only 42% covered, 2026-09-29), so the candidate false-positive cost of blocking today (stalling legitimate legacy work) is not yet justified by the harm-of-skipping criterion — see the dedicated section below for the full measurement and the recorded promotion criterion |
| Dirty-worktree intersection (candidate's own `file_scope` intersects the currently dirty working tree, `dirty_scope_advisory`, additive no-bump sibling to v7) | ADVISORY | Fails condition 2: the harm of proceeding is a foreign hunk swept into this task's own commit — recoverable after the fact (the foreign hunk can still be identified and committed separately post hoc) and requiring an operator's judgment about what to commit separately, not a silent concurrent-write corruption with no later recovery path. Surfaced loudly via `dirty_scope_advisory` on every verdict it applies to (admit or defer alike) rather than blocked, so it is never silent even though it does not block — the same "loud but non-blocking" posture the idle cross-batch row above already uses |
| Plan-size vs. remaining-cycle-budget (an implement-phase candidate's own plan-derived remaining phase count exceeds a mode-aware multiple of the shared pool's remaining cycles, `cycle_budget_advisory`) | ADVISORY | Fails condition 1 in spirit even though it is computed from on-disk state: the comparison is a measured heuristic estimate of likely non-completion within one invocation, not a hard structural fact — the same heuristic-drift-percentage failure mode the drift-percentage row above records. It also fails condition 2: the harm of a false "likely won't finish" is fully recoverable by the operator simply re-invoking `/orchestrate`, unlike the silent concurrent-write corruption the BLOCKING rows above guard against. Surfaced loudly via `cycle_budget_advisory` on the dispatch row plus a paired stderr line whenever it fires, so it is never silent even though it never blocks, defers, fails, or downgrades anything — see `docs/architecture/orchestrate-state-machine.md`'s MAX_CYCLES Enforcement section for the full threshold, its measured justification, and the two sanctioned remedies |
| Oversized plan phase-count advisory (a candidate's own newest plan artifact carries more conforming phase headings than a declared threshold, Class K in `orchestrate-predispatch-review.sh`) | ADVISORY | Fails condition 1 in spirit for the same reason the row above does: a measured heuristic estimate of likely non-completion within one dispatch, not a hard structural fact — raw phase count is a weak predictor of dispatch count, never a proof of impossibility. Fails condition 2: the harm of a false "too large" signal is fully recoverable — the operator either splits the record with `/task --expand` or simply proceeds, with no concurrent-write corruption risked either way. Surfaced loudly in the pre-dispatch review report (and on stderr when it fires) and never blocks, defers, fails, or alters a status. Computed from the candidate's own plan file alone — no subprocess call, no state.json write on any path |
| Shared-record path overlap, `in_batch` (candidate's own `file_scope` overlap with an admitted peer is confined to a path declared in `context/reference/shared-record-paths.json`, `shared_record_admission_advisory`, additive no-bump sibling to v7) | ADVISORY | Fails condition 2: the overlap is on a path declared append-only-safe — a file every task appends to rather than replaces — so the harm of proceeding is addressed at COMMIT time by the already-live `git-commit-scoped.sh` V5 first-claim lease, not skipped. The lease already serializes the actual write for any positive pathspec two or more co-dispatched tasks declare; this guardrail only stops an admission-time defer that was never protecting anything the commit-time mechanism does not already protect. A pair overlapping on BOTH a shared-record path and a real path still defers on the real path (filter-before-compare; see the dedicated subsection below) — this row covers only the shared-record-confined case. Surfaced loudly via `shared_record_admission_advisory` on every verdict it applies to (admit or defer alike) rather than silently admitted, the same "loud but non-blocking" posture the idle cross-batch and dirty-worktree rows above already use |
| External prerequisite declaration (a candidate names, per `external_prerequisites` entry, a prerequisite living in ANOTHER repository's own `specs/state.json`, Class L in `orchestrate-predispatch-review.sh`) | ADVISORY | Fails condition 1 outright: this is a human-authored declaration, not a computed structural fact, and no admission, defer-gate, or cycle-charge path reads it. Fails condition 2 as well: nothing is skipped by surfacing it loudly rather than blocking — no consumer ever opens, reads, or resolves the named repository, so there is no concurrent-write hazard to guard against in the first place. Surfaced via its own fail-soft jq pass (never joining the shared Class A/B/F/G program, whose failure exits 2), charged against nothing, and never blocks, defers, fails, or alters a status |

**Cross-reference — the two phase-count-derived advisories**: both the `cycle_budget_advisory`
row above and this Class K row derive a signal from the same raw ingredient (a plan's conforming
phase-heading count), but they answer different questions at different times, and neither
subsumes the other. `cycle_budget_advisory` is mid-run and budget-dependent: once a cycle is
already being planned, does this plan's REMAINING work fit the shared pool's REMAINING cycles,
for implement-phase candidates only. Class K is admission-time and budget-independent: before any
cycle is planned, does this plan's TOTAL phase count exceed what one dispatch can plausibly close
at all, for any candidate with a plan on disk. A future third phase-count-derived mechanism
should read both rows here rather than re-deriving either question from scratch.

## Ordering Constraint vs. Exclusion: The Normative Principle

Orthogonal to the Blocking vs. Advisory axis above (which governs whether a guardrail refuses
dispatch AT ALL) is a second axis: when a guardrail DOES refuse, does that refusal resolve on its
own as the system keeps running (an ORDERING CONSTRAINT — defer to a later wave/cycle/invocation)
or does it persist for the lifetime of the current run with no mechanism that clears it (a genuine
EXCLUSION)? **The normative principle this repository holds every admission gate to: a guardrail
should degrade to an ORDERING CONSTRAINT whenever possible, and fall back to a genuine EXCLUSION
only when the exclusion itself is a deliberate, justified safety property — never as an
accidental consequence of a gate's implementation shape.** An exclusion that exists only because
nothing was built to clear it is a defect, not a safety margin; the eligibility-status-gating and
self-modification-deadlock defects this repository has fixed were exactly this shape.

### Gate Catalogue (post-fix)

| Gate | `defer_reason` | Classification | Why |
|---|---|---|---|
| `self_modifying` | `self_modifying` | ORDERING CONSTRAINT | The designated-candidate tie-breaker inside `orchestrate-batch-admit.sh` admits exactly one self-modifying candidate — the lowest task number — every cycle; N co-dispatched self-modifying candidates converge to full dispatch in at most N cycles by construction (see "Self-Modification Hazard" below and `docs/architecture/batch-admit-schema.md`'s tie-breaker documentation). Formerly a de facto EXCLUSION for any 2+ self-modifying co-dispatch, since nothing broke the tie and the guard's only "remedy" was re-running affected tasks in isolation — this is the fixed defect the normative principle above names. |
| `file_scope_collision`, `collision_scope: "in_batch"` | `file_scope_collision` | ORDERING CONSTRAINT | Self-clears once the colliding in-batch task leaves `eligible_tasks` by terminating or failing — see "The Same-Cycle Narrowing and Its Hazard Accounting" above for the two-clause distinction this claim rests on. **Progress-aware fold order (NEW in v8):** the direction of this defer is no longer "the higher-numbered of the pair defers" unconditionally. `orchestrate-batch-admit.sh` folds its candidates in a two-key order — every IN-FLIGHT candidate (status `researching`/`planning`/`implementing`) first, then every other candidate, ascending `project_number` within each of those two groups — and an in_batch collision blocks a candidate only when the PEER THAT PRECEDES IT IN THAT ORDER is itself admitted. Two in-flight candidates (or two non-in-flight candidates) still break ties by ascending `project_number`, preserving today's determinism for that case; what changes is specifically the case where exactly one of a colliding pair is in flight — that one now wins regardless of which number is lower, so a task already mid-implementation is no longer parked behind a merely-planned sibling for that sibling's whole run. See `docs/architecture/batch-admit-schema.md` for the full fold-order mechanics. |
| `file_scope_collision`, `collision_scope: "cross_batch"`, colliding task carries execution evidence | `file_scope_collision` | ORDERING CONSTRAINT (does not self-clear WITHIN this invocation, but is not a permanent whole-invocation exclusion either — a later invocation re-evaluates once the colliding task's status independently changes) | A human resolves batch composition; the candidate is excluded from THIS run only, never permanently barred from ever running. |
| `file_scope_collision`, `collision_scope: "cross_batch"`, colliding task provably idle | (admits, with `idle_overlap_advisory`) | Not a defer at all (NARROWED in v5) | No second session to concurrently edit anything, so nothing is lost by admitting; the suppressed overlap is surfaced loudly rather than silently — see `docs/architecture/batch-admit-schema.md`'s Version History. |
| `session_active` | `session_active` | ORDERING CONSTRAINT | Clears once the contending session releases or its registry entry goes stale — the same convergence `file_scope_collision` already relies on. |
| Held lock (lock-acquisition-time, `task-lock.sh acquire` exit 1) | n/a (not an `orchestrate-batch-admit.sh` verdict; a Move 2 dispatch-time refusal) | ORDERING CONSTRAINT | A fresh foreign lock defers the task out of THIS cycle's dispatch batch only (never added to `failed_tasks`); a stale lock is reclaimed with a warning, not refused at all. |
| `deploy_checkpoint` (inter-cycle redeploy checkpoint failure, branches (a)/(b)) | n/a (a whole-remaining-invocation defer, not a per-task `orchestrate-batch-admit.sh` verdict) | GENUINE, DELIBERATE EXCLUSION | The one gate this repository does NOT narrow to an ordering constraint, and this is correct: a failed or unverifiable redeploy of orchestrator machinery itself genuinely requires human remediation before ANY further dispatch in this invocation can be trusted. Unlike `self_modifying`'s former deadlock, there is no self-clearing condition to wait for — the system cannot safely make forward progress on unverified machinery, so continuing to defer-and-retry would just repeat the same failure every cycle at real cost. This exclusion is deliberate infra-safety, not an accidental byproduct of an under-built convergence mechanism. |
| `blocked` classifier verdict, discharged (`dependencies[]` all `status: "completed"`, no handoff blockers) | n/a (not an `orchestrate-batch-admit.sh` verdict; a `orchestrate-triage-classify.sh` verdict) | ORDERING CONSTRAINT | Self-clears as soon as the classifier next runs after the predecessor's `status` write lands; the dependent is dispatched to the phase its `previous_status` names, converged for both engines. This IS the fix this file's own normative principle already implied before it existed as code: the `blocked` classifier verdict's former unconditional `skip` was never a deliberately justified exclusion for this sub-case, it was an accidental byproduct of the classifier never having been taught to look past the status string. |
| `blocked` classifier verdict, NOT discharged (dependency outstanding, empty `dependencies[]`, a dependency stuck non-completed-terminal, or handoff blockers present) | n/a (not an `orchestrate-batch-admit.sh` verdict; a `orchestrate-triage-classify.sh` verdict) | Whatever the non-discharged classification already is (`skip` for `mt`, `needs_human` for `single`) — a documented, independently-implemented single/mt divergence, not an accidental exclusion | Both former engines independently implemented this divergence in their own handlers (the former single-task engine's Stage 4 `blocked` handler always escalated; Move 2's grouping table, formerly Stage MT-4's, folds the non-discharged sub-case into `skip` so siblings can proceed) — see `orchestrate-triage-classify.sh`'s own audit discriminator for why independent implementation by both sides reads as design, not a bare shared-table assertion. This row is recorded explicitly here so it is never later misread as an accidental omission from this catalogue. |
| Unmet predecessor (dependency-graph eligibility) | n/a (not an `orchestrate-batch-admit.sh` verdict; a Move 1 (the eligibility gate) exclusion) | ORDERING CONSTRAINT | Matches how the Blocking-vs-Advisory table above already classifies this same guardrail (BLOCKING); folded in here so the two tables stop disagreeing by omission. A task excluded from `eligible_tasks` because a predecessor is still in-progress is re-admitted automatically once that predecessor reaches a terminal state — no separate mechanism is needed to clear it. |
| `absent_file_scope` (NEW in v6) | `absent_file_scope` | ORDERING CONSTRAINT | Converges through the identical designated-candidate tie-breaker `self_modifying` already uses — the lowest-numbered absent-scope candidate admits every cycle, so N co-dispatched absent-scope candidates converge to full dispatch in at most N cycles by construction. No override flag exists (unlike `self_modifying`'s `--allow-self-modifying`): the defer self-clears on its own, and the real remedy — declare a `file_scope` — is a one-line `state.json` edit, so no bypass is needed. See "Absent file_scope Hazard" below. |

`defer_reason` values are echoed verbatim from what `orchestrate-batch-admit.sh` actually emits
(per that script's own header and `docs/architecture/batch-admit-schema.md`'s schema) — a
catalogue naming a gate the script does not emit would be a new false premise of exactly the kind
this file exists to prevent.

## Cross-Session Gate-Run Coordination (`.gate-lock`)

A full, unfiltered gate-set battery (`tests/run-all.sh`'s top level, and `verify-deploy.sh`'s
Gate 8 — the complete shell-suite runner) is expensive enough that two concurrent sessions in one
repository each running one independently can inflate wall-clock cost well past what either run
alone would cost, and can look enough like a hang to be mistaken for one. This section documents
the coordination mechanism that serializes those two specific call sites across sessions, keyed
off the SAME named-mutex primitive (`acquire_named_mutex`/`release_named_mutex`) `.scope-lock` and
`.commit-lock` already use, as a third, independent critical section with its own reentrancy flag
(`GATE_MUTEX_HELD`).

### The Lease-vs-Advisory Decision

Two shapes were considered for coordinating a full battery across sessions:

- **A bounded, blocking lease**: a second concurrent run waits, up to a budget, for the first to
  finish, then proceeds. Eliminates the contention outright, at the cost of a bounded stall for
  the waiter — acceptable only if the wait is observable (never indistinguishable from a hang)
  and the budget is bounded well below the mutex's own staleness window, so a crashed holder is
  reclaimed before a waiter could still be waiting on it.
- **Pure advisory coordination**: register intent, detect a sibling's live run, and let the
  caller decide (defer, narrow its own gate selection, or reuse the sibling's result). Cheaper and
  cannot deadlock, but does not by itself guarantee the contention stops — the caller is free to
  ignore the advisory and run anyway.

**Decision: a bounded-wait lease with MANDATORY fail-open, not pure advisory and not an
unbounded lease.** A bounded lease was chosen over pure advisory because advisory coordination
does not satisfy this mechanism's actual goal — stopping two full batteries from genuinely
contending for the same cores — unless every caller voluntarily honors the advisory, which is not
a property a caller can be relied on to provide. An unbounded lease was rejected outright: it
would let a second session stall for the full duration of a sibling's run with no escape, which
is the same class of problem (a run that cannot be told apart from a hang) this mechanism exists
to fix, not reduce. The bounded-wait budget
(`GATE_MUTEX_ACQUIRE_BUDGET_MS`, default 600000ms) is sized to wait out a sibling's ordinary
battery while staying strictly below the holder-declared staleness window
(`GATE_MUTEX_STALE_SEC`, default 1800s) — a waiter's budget exhausting after the window a holder
could have already been reclaimed through would mean a waiter is still waiting on a mutex nobody
is live-holding anymore, defeating the point of bounding the wait at all.

### The Mechanism

`task-lock.sh` exposes the lease as `gate-acquire <session_id> [stale_sec]` /
`gate-release <token>`, close siblings of the existing `commit-acquire`/`commit-release` pair:
same `session_id:pid:claimed_epoch` token shape, same owner-file write, same owner-token-verified
release that warns and skips (never deletes) on a token mismatch, same return-2-naming-the-holder
on acquire timeout, and release always returns 0. `acquire_named_mutex` itself gained one optional
fifth parameter, `progress_label` (empty by default, so every pre-existing caller — `.scope-lock`,
`.commit-lock`, `.contention-claims` — is byte-for-byte unaffected): when a caller's wrapper
passes a non-empty label (`.gate-lock` passes `"gate-lock"`), the wait loop emits a periodic,
holder-identifying progress line to stderr (`[gate-lock] waiting <N>s for session=<holder_session>
pid=<holder_pid> (mutex=specs/.gate-lock)`) at a fixed cadence
(`GATE_MUTEX_PROGRESS_INTERVAL_S`, default 15s) — the mechanism's answer to "a waiting run must
never be indistinguishable from a hang," demonstrated live: a real contended measurement's waiting
invocation printed exactly this line, naming the real holder's session and pid, every 15 seconds
until it acquired.

### The Two Call Sites, and Why Only Gate 8

Two, and only two, places actually run the full battery: `tests/run-all.sh`'s own top level (when
invoked with no `--only` narrowing), and `verify-deploy.sh`'s `gate8_run()` (which is itself one
of 23 gates, and the only one that shells out to the full battery). Every other gate is never
serialized by this mechanism — bracketing all 23 would tax gates that have nothing to do with the
expensive shared resource this mechanism protects. Both call sites invoke the DEPLOYED copy of
`task-lock.sh` (never the source-store copy, which `deploy-root-guard.sh` makes uncallable outside
`.claude/`/`.opencode/`), which is also what makes the mutex land under the ONE repository's
`specs/` tree whose deployed scripts resolve there — repo scoping falls out of that resolution
for free, rather than from new path-comparison code. Two unrelated checkouts on one host never
serialize against each other, because each resolves its own deployed copy's own `PROJECT_ROOT`.

### The Four Skip Conditions

A caller touches `.gate-lock` only when ALL of the following hold; any one failing means the
mutex is never acquired at all, with a named `Note:` line explaining which condition skipped it,
so a lock-free run is always attributable rather than silently unexplained:

1. The suite set was not narrowed by `--only` (`tests/run-all.sh`) — suite narrowing already
   discharges a sub-`full` verification tier, and making a cheap, narrow run wait out a sibling's
   full battery would tax exactly the path tiering exists to make cheap.
2. This invocation was not itself NESTED at entry (`RUN_ALL_NESTED`/`VERIFY_DEPLOY_NESTED` were
   not already `1` when the process started) — the canonical case being Gate 8 invoking
   `tests/run-all.sh`, which must never be treated as a second, competing session.
3. `GATE_MUTEX_HELD` was not inherited from an outer holder — the guest case: whichever of the
   two call sites acquired first exports this flag so the other (nested) call site in the same
   process tree skips its own acquire and runs as a guest instead of attempting (and necessarily
   failing or deadlocking on) a second, non-reentrant acquire.
4. The deployed `task-lock.sh` is present — its absence means coordination is simply unavailable
   in this tree (e.g. a stale or partial deploy), and the correct response is to skip
   coordination with a Note, never to fail the gate over a missing coordination aid.

### Fail-Open Posture

A coordination FAILURE — acquire returns non-zero for any reason other than the four skip
conditions above, most notably the bounded wait budget exhausting against a still-live holder —
is handled by proceeding unserialized with a single, named `WARNING:` line, mirroring
`git-commit-scoped.sh`'s own `.commit-lock` fail-open posture (including that script's documented
refusal to cite an unreproduced result as settled) rather than inventing a second shape. The
WARNING names the mutex, this run's own session string, the holder if known, and the explicit
fail-open worst case stated plainly: contention with a sibling session's battery persists for
this run; verification itself is neither skipped nor altered — the gate's own verdict, finding
lines, and summary output are unaffected by anything in this mechanism. This was demonstrated live
under a forced-zero wait budget: the losing side's run still completed and reported its real,
unaltered verdict, with the WARNING line present. Coordination failing is never, under any
circumstance, a reason to skip or alter verification — that would trade a performance problem for
a correctness one, which is a strictly worse failure mode than the contention this mechanism
exists to reduce.

### Never Kill Another Session's Process

The anti-pattern this mechanism exists to make unnecessary is a machine-wide process kill reaching
into another session's work because a run looked stuck. Nothing in this mechanism signals, kills,
or otherwise reaches into another session's process, ever — a waiter's only two moves are to wait
(bounded, with visible progress) or to proceed unserialized (fail-open, with a visible warning).

### Composability

Composes with `orchestrate-batch-gate.sh`'s deferral (which reduces how OFTEN the gate set runs
per batch — a complementary, unrelated axis from coordinating concurrent RUNS of it) and with
`verify-deploy.sh`'s existing gate-selection surface (`--skip-slow`, `--only-gate`, cost-class
selection): any selection that excludes Gate 8, or narrows `tests/run-all.sh` via `--only`, simply
never reaches the bracket at all, by the first and fourth skip conditions above respectively.

### Classification

Against the Blocking vs. Advisory criterion above: this mechanism is **NEITHER**. That criterion
governs whether a guardrail refuses DISPATCH of a task at all; this mechanism never refuses
dispatch, never refuses verification, and has no admission-time role whatsoever — it defers a
cost-only operation (serializing which session's battery runs first) and always carries a
fail-open escape, which is exactly the property that places it outside the Blocking/Advisory axis
rather than inside either branch of it.

| Gate | `defer_reason` | Classification | Why |
|---|---|---|---|
| `.gate-lock` acquisition (either call site) | n/a (not an `orchestrate-batch-admit.sh` verdict; a dispatch-time, in-process wait inside an already-dispatched task's own verification step) | Self-clearing ORDERING CONSTRAINT | Clears the moment the holder releases, finishes its battery, or goes stale — the identical convergence shape `session_active` and the held-lock row above already rely on. Never a genuine exclusion: a waiter that exhausts its budget proceeds anyway (fail-open), so there is no outcome in which this mechanism permanently blocks anything. |

### Rejected Alternatives

- **Cross-session reuse of a sibling's gate verdict.** Would need an attribution-and-confirmation
  layer that does not exist today — a result is only safely reusable if the reusing caller can
  independently confirm it covers the exact same tree state the reuser would otherwise have
  verified itself, and nothing in this repository currently establishes that confirmation. Left
  for future work rather than built speculatively.
- **Auto-degrading to a narrower gate selection on contention.** Would silently miss the
  complete-gate-set bar on exactly the busiest runs, where contention is likeliest — trading a
  correctness guarantee away precisely when the system is under the most load, which is the
  opposite of what a guardrail protecting that guarantee should do.

## Self-Modification Hazard: The Fourth Admission Dimension

A candidate task whose declared `file_scope` names a file that is itself part of the orchestrator
machinery — the dispatch loop, the admission predicate, the lock, the status gatekeeper — poses a
qualitatively different hazard than an ordinary file-scope collision: the running session that
would admit, commit, and grade that fix is the very machinery the fix changes. This section
records the two tests used to decide which files belong on that list, not merely today's answer,
so a future reader can judge a *newly proposed* file rather than pattern-match on the names below.

### The Two Conjunctive Tests

A file belongs on the critical-path list if and only if **both** hold:

1. **Reachability** — the file is actually read or executed on the MULTI-TASK batch-dispatch
   path. Single-task `/orchestrate` never has siblings to worry about, so a file that is only
   reachable there is out of scope for this specific gate (it may still be sensitive for other
   reasons, but this gate exists to protect *concurrent, batched* dispatch).
2. **Decision-relevance** — a defect in the file yields a silent WRONG admission, wave, lock, or
   completion decision, not a loud failure and not a merely cosmetic one. A file that would fail
   loudly (aborting the run) or that only affects reporting/formatting fails this test even if it
   is reachable.

Both tests must hold. A file that is reachable but not decision-relevant, or decision-relevant
but not reachable from MT dispatch, is excluded.

### Inclusion Table (nine files, with per-file evidence)

Re-applied at the narrowing that added the `scripts/verify-deploy.sh` row below: the other files
already in the table at that time were re-confirmed against both conjunctive tests and were
UNCHANGED — no row's reachability or decision-relevance verdict differed from the prior
evaluation. (The table originally carried a tenth row, a separate one for the standalone
hard-mode engine; that engine has since been merged into `skill-orchestrate/SKILL.md` and
deleted, so its row was folded into row 1 above rather than kept as a separate entry — the table
is nine rows today, not ten.)

| # | Path (relative to the core extension root) | Reachability evidence | Decision-relevance evidence |
|---|---|---|---|
| 1 | `skills/skill-orchestrate/SKILL.md` | The multi-task dispatch state machine itself — Stages MT-1 through MT-5 ARE the MT batch-dispatch path, covering both effort modes (the formerly-separate hard-mode engine, which used to inherit and extend MT-1..MT-5 for `/orchestrate --hard` batch runs, has been merged into this same file and deleted) | A defect here silently mis-routes eligibility, wave/cycle admission, or postflight status — the core decision surface, for both effort modes now that there is only one file |
| 2 | `commands/orchestrate.md` | The command entry point that parses flags and invokes `skill-orchestrate` for MT dispatch; the admission predicate itself is invoked solely at Move 1 (the admission predicate) (row 1) | A defect here silently breaks flag threading into the delegation context, e.g. dropping a key `skill-orchestrate` reads |
| 3 | `scripts/skill-base.sh` | Sourced by preflight/postflight for every dispatched task in a batch | A defect silently corrupts the preflight/postflight/completion-claim gate for every task in the batch, not just one |
| 4 | `scripts/task-lock.sh` | Acquired/released per task inside dispatch (Move 2) | A defect silently breaks the concurrency mutex itself — the last line of defense against two tasks writing the same files |
| 5 | `scripts/update-task-status.sh` | Invoked by postflight for every task a batch dispatches | A defect silently writes a wrong status transition, corrupting `state.json` for the whole batch |
| 6 | `scripts/orchestrate-batch-admit.sh` | THE admission predicate this gate itself extends; called once per wave/cycle | A defect here is maximally silent: it IS the mechanism deciding admission, so a bug in it defeats the very check meant to catch bugs like it |
| 7 | `scripts/orchestrate-triage-classify.sh` | Called once per cycle (Move 2) to route tasks to research/plan/implement | A defect silently misroutes a task to the wrong lifecycle phase |
| 8 | `scripts/orchestrate-cycle-plan.sh` (`--dry-run` mode) | Composes the `--dry-run` report human operators trust to preview a live run | A defect silently misrepresents what a live run would actually do, undermining the one human-facing verification surface for batch composition |
| 9 | `scripts/verify-deploy.sh` | Executed directly from Move 1 (the inter-cycle redeploy checkpoint) on the dispatch path | A defect causing a false PASS is silent and lets a broken deploy be treated as verified — matching row 6's own "a bug in it defeats the very check meant to catch bugs like it" language |

### Exclusion Table (explicitly excluded, with evidence)

**Excluded on the skill's own explicit statement / zero-reference grep** (fails reachability):

| Path | Evidence |
|---|---|
| `scripts/command-gate-in.sh` | `skills/skill-orchestrate/SKILL.md` states explicitly that MT dispatch never sources the single-task gate-in/gate-out scripts — the dispatch path has its own Move 1 initialization instead |
| `scripts/command-gate-out.sh` | Same explicit statement as above — MT dispatch never sources it |
| `scripts/orchestrator-postflight.sh` | Zero references anywhere in `skills/skill-orchestrate/SKILL.md` (confirmed by grep at authoring time) — this script belongs to a different command's postflight, not MT dispatch |
| `scripts/orchestrate-conclusion-aggregate.sh` and `scripts/orchestrate-suggest-next-batch.sh` | Both are Move 5 (Conclusion) scripts: they run strictly AFTER, or entirely independently of, the admission/wave/lock decisions of the invocation they report on, and never feed back into one — the same reachability failure already recorded above for the other Move 5/postflight scripts. `orchestrate-suggest-next-batch.sh` additionally only ever re-presents `orchestrate-batch-admit.sh`'s own verdicts (never re-derives the collision predicate) and writes nothing but a serializing `dependencies[]` edge via `update-task-status.sh --depends-on-add`, strictly outside any admission/wave/lock surface. |

**Reachable but not decision-relevant** (fails decision-relevance — these files are read on the
MT path but a defect in them fails loudly or is merely cosmetic, not a silent wrong decision):

| Path | Evidence |
|---|---|
| `scripts/generate-todo.sh` | Regenerates the human-facing `TODO.md` view from `state.json` — a defect produces a visibly wrong rendered file, not a silent wrong admission/wave/lock/completion decision |
| `scripts/validate-artifact.sh` | Validates artifact format/presence — a defect fails loudly (a validation error) rather than silently corrupting a scheduling decision |
| `scripts/lifecycle-notify.sh` | A notification/logging hook — a defect at worst drops or garbles a notification; it does not feed back into any admission, wave, lock, or completion decision |
| `scripts/deploy-headless.sh` | Executed from Move 1 (the inter-cycle redeploy checkpoint) immediately before `verify-deploy.sh`, so it is reachable on the MT dispatch path, but its primary failure mode is loud (`exit 1`/`2`, triggering the documented failure-path warning and `deferred_deploy_checkpoint` population) — matching the exclusion rationale already used for `validate-artifact.sh` above. Judged call, not an unconsidered omission: a hypothetical silent partial-sync defect (some files copied, some not, exit 0 anyway) would clear decision-relevance and belong in the Inclusion Table instead; the current implementation's failure mode is the loud one, so it stays here. |

### Shared Readiness Concept: Two Bars, One Idea, Two Call Sites

`orchestrate-suggest-next-batch.sh`'s `build_ready_set()` (non-terminal; not itself
hold/implementing/blocked/partial; every `dependencies[]` entry absent-or-completed) and
`roadmap-integration.sh`'s whole-file render (a batch all of whose `task_ids` members are done
collapses to one `(done)` line; a batch with a mix lists only its open members on its
`/orchestrate` line) are the SAME readiness concept — "is this task still something to
act on, or has it already finished" — applied at two different bars for two different purposes.
`build_ready_set()`'s bar is stricter (it also excludes hold/implementing/blocked/partial, which
the render does not need to, since those statuses are non-terminal and still rendered as
live), and the two functions live in different scripts for different consumers (a next-batch
suggestion vs. a roadmap render). They are not unified into one shared function — no live
caller needs both bars at once, and premature unification would couple two scripts that
currently change independently. This row exists so a future reader changing one terminal-status
filter knows to check whether the other should move too, not because either implementation is
wrong as it stands.

### The Deploy-Manual Analysis and the Surviving Hazards

The research behind this gate initially hypothesized that a source-store edit to orchestrator
machinery could corrupt the *currently running* session. That hypothesis does not hold: this
repository's core extension deploys manually (a human runs `<leader>al` -> `[Reload All]` or
`[Regenerate]` to regenerate `.claude/` from `agent-system/extensions/core/`), so a source-store
edit cannot alter a session already in flight. That reversal does not cancel the gate — it redefines what the gate
actually protects. Of the three hazards this reasoning originally identified, hazard 2 below is
now **RETIRED**; hazards 1 and 3 remain live and are the actual, surviving rationale for keeping
this gate:

1. **Verification-gap risk** (live) — a fix to orchestrator machinery is necessarily verified only
   against a scratch deploy-tree copy (per this plan's own SOURCE-STORE RULE), never against the
   live, running system it will eventually become. That gap is real regardless of whether
   redeploy is immediate or manual.
2. **Rollback/commit-granularity risk — RETIRED.** This hazard previously read: "a multi-task
   batch commit mixes N tasks' index rows and diffs into one commit. If the self-modifying task's
   change needs to be reverted, isolating it from sibling tasks' unrelated changes in the same
   commit is harder than it would be for a solo, single-task commit." That batch commit no longer
   exists: MT mode now issues one scoped commit per task per phase transition, inside
   `skill-orchestrate`'s own per-task postflight loop (Move 2's per-task scoped commit), at the same
   granularity a solo run produces — see `docs/architecture/orchestrate-state-machine.md`'s
   "Commit Granularity" subsection. A self-modifying task's change is therefore isolated in its
   own commit, never mixed with a sibling task's diff. **Stated residual, not total elimination**:
   each per-task commit still stages `specs/state.json` and `specs/TODO.md`, which legitimately
   carry other tasks' current index rows (they are shared, wholesale-regenerated index files);
   `--honest-index-rows` labels this in the commit message. This is a labeled, honest residual, not
   a defect, and it does not revive this hazard — reverting a self-modifying task's commit still
   isolates that task's own source-store diff from every sibling's.
3. **Bootstrapping risk — PARTIALLY RETIRED, replaced by a narrower mid-invocation script-swap
   exposure.** This hazard previously read: admission for the task rewriting the admission
   predicate (or any of the other eight files) is decided by the OLD, currently-deployed copy of
   that same machinery. A defect the new candidate is trying to fix cannot fix its own admission
   decision; only a solo run followed by a manual redeploy breaks that circularity. That framing
   is now split into three parts:
   - (i) **Structurally impossible, on a premise that has since changed**: the in-batch,
     correctly-declared form — a candidate whose declared `file_scope` names a critical path,
     admitted alongside a `dependencies[]`-edge-connected sibling in the same invocation — remains
     structurally impossible, but the REASON changed. It previously read on the self-modification
     admission gate excluding such a candidate from the **whole invocation** (the old, never-reset
     `deferred_self_modifying` exclusion set); that premise no longer holds — see "### The
     Same-Cycle Narrowing and Its Hazard Accounting" above. The claim survives on a narrower,
     already-sufficient premise instead: Move 1 (the eligibility gate)'s rule guarantees an
     edge-connected successor is never eligible in the same cycle as its predecessor, regardless of
     the self-modification gate's own scope. "W0 fixes it, W1 still runs stale" still cannot happen
     for a correctly-declared, edge-connected candidate — it just was never actually the
     self-modification gate's whole-invocation scope doing that work.
   - (ii) **The two residual forms the inter-cycle redeploy checkpoint retires**: **declared/actual
     divergence** — a task whose declared `file_scope` does not name a critical path but whose
     actual `modified_files` do, invisible to a gate that only reads `file_scope` pre-dispatch —
     and **cross-invocation staleness** — a correctly-excluded task is later re-run solo, commits
     its fix, and nothing redeploys it before the next invocation picks up stale machinery.
   - (iii) **The replacement exposure, named as such**: seven of the nine critical paths
     (`scripts/skill-base.sh`, `scripts/task-lock.sh`, `scripts/update-task-status.sh`,
     `scripts/orchestrate-batch-admit.sh`, `scripts/orchestrate-triage-classify.sh`,
     `scripts/orchestrate-cycle-plan.sh`, `scripts/verify-deploy.sh`) are shell scripts
     re-invoked via a fresh `bash .claude/scripts/X.sh` subprocess at every use site, so they
     genuinely re-read on-disk bytes; the remaining two (`skills/skill-orchestrate/SKILL.md`,
     `commands/orchestrate.md`) are read once into the
     orchestrator's context at dispatch time and are unaffected for the current turn. A mid-run
     redeploy therefore genuinely swaps executing machinery mid-flight for the seven script paths.
     This is the **same underlying verification-gap tension as hazard 1, now manifesting
     mid-session rather than only cross-session** — not an independent fourth hazard. See
     `### The Inter-Cycle Redeploy Checkpoint` below for the mechanism that retires (ii) and
     contains (iii).
   - (iii-a) **Two distinct sub-cases of the replacement exposure, now that both are closed**:
     "swaps executing machinery mid-flight" in (iii) above bundles together two DIFFERENT
     situations that must not be conflated. The first: a LATER, freshly-started `bash X.sh`
     subprocess (a future cycle, or a sibling call site) reads the redeployed bytes from disk —
     this is the intended, correct outcome of a redeploy landing; nothing hazardous about it. The
     second: the CURRENTLY EXECUTING invocation that itself triggered the redeploy (the checkpoint
     script calling `deploy-headless.sh`, which then overwrites that very script's own deployed
     copy) has ITS OWN byte stream invalidated mid-read — this was the real incident (a live
     `/orchestrate` run died with a spurious mid-file "unbound variable" crash, losing an entire
     batch cycle), verified independently of timing via a synthetic self-rewriting test harness.
     This second sub-case is now closed at both genuine call sites
     (`scripts/orchestrate-cycle-plan.sh` and `scripts/command-gate-out.sh`) by wrapping each
     script's own remaining logic, from the deploy call through true EOF, inside one top-level
     function invoked as the file's last physical statement — see `deploy-headless.sh`'s own
     `SELF-OVERWRITE HAZARD` header for the origin of this pattern, and
     `scripts/tests/test-lint-deploy-caller-wrap.sh` for the structural enforcement that keeps it
     closed for any future caller. The first sub-case was never a hazard and needed no fix.

A later maintainer must not read the disproven live-corruption hypothesis as license to relax or
remove this gate — hazard 1 remains fully live and hazard 3 remains partially live (its
replacement exposure, per (iii) above); together they are, on their own, sufficient rationale to
keep it. Hazard 2 is retained here in retired form, not deleted, so a later reader can see what
changed and why; hazard 3 is now retained in the same style, split into its retired and surviving
parts rather than being deleted either.

### The Same-Cycle Narrowing and Its Hazard Accounting

**The two-clause distinction this section's "structurally impossible" claims rest on**: Stage
MT-3 step 3's eligibility rule historically carried two INDEPENDENT clauses — (1) all
predecessors in the dependency graph are terminal (the DEPENDENCY-TERMINAL-STATE clause), and (2)
status is not `{researching, planning}` (the former IN-FLIGHT-STATUS clause). Every
"structurally impossible" claim in this section — the edge-connected-pair-can-never-co-occupy
argument the paragraph immediately below relies on, and the A1 resolution's dead-code argument
further down — rests SOLELY on clause (1), which no change in this repository's eligibility-gate
work has ever touched. Clause (2) has since been REMOVED entirely (eligibility is no longer
status-gated on an in-flight string at all — see
`skills/skill-orchestrate/SKILL.md` Move 1 (the eligibility gate)), and its removal falsifies none of the
claims here, because none of them ever depended on it. A future reader auditing this section
after any eligibility-rule change should re-derive which of the two clauses (if either survives
under a new name) a given claim actually rests on, rather than assuming "the eligibility rule"
is a single atomic fact.

The self-modification defer originally excluded a candidate from the WHOLE invocation whenever
`--invocation-count` exceeded 1 — never merely from the wave/cycle it was actually co-dispatched
in. That whole-invocation scope has been narrowed to the candidate's actual same-cycle co-dispatch
count (`${#eligible_tasks[@]}` at the skill's own call site), because a
`dependencies[]`-edge-connected pair can never share that count in the first place — Move 1's
eligibility gate guarantees a successor is never eligible until its predecessor leaves
the non-terminal set — so the whole-invocation count fired against pairs that could never
actually co-occur in a dispatch batch. That was a pure false positive, not a safety margin, and
removing it removes no protection against any of the three hazards above.

**Which hazard each unit of remaining strictness pays for, stated per hazard**:

- **Hazard 2 (rollback/commit-granularity) — RETIRED, and whole-invocation scope was never this
  hazard's mitigation anyway.** Once MT mode moved to one scoped commit per task per phase
  transition (Move 2's per-task scoped commit), the commit-granularity concern the original whole-invocation
  scope might have incidentally helped with was already resolved by a DIFFERENT mechanism. The
  narrowing does not touch this hazard's retired status either way.
- **Hazard 3's in-batch form — RETIRED, and whole-invocation scope WAS this form's mitigation, now
  replaced.** The old whole-invocation exclusion is exactly what made "a self-modifying candidate
  admitted alongside a sibling in the same invocation" structurally impossible. The narrowing
  removes that specific protection — but does not reopen the hazard, because same-cycle
  eligibility exclusion (Move 1's eligibility gate) already makes the in-batch, correctly-declared form
  structurally impossible on its own: an edge-connected successor is never eligible in the same
  cycle as its predecessor, narrowed scope or not. The over-protection here was scope wider than
  the eligibility rule already required, not a hazard the wider scope alone was holding back.
- **Hazard 1 (verification gap) — LIVE, and UNAFFECTED BY THE SCOPE CHOICE IN EITHER DIRECTION.**
  A fix to orchestrator machinery is verified only against a scratch deploy-tree copy regardless
  of whether the defer is scoped to the whole invocation or to one cycle — the gap is about
  WHERE verification happens, not how widely a defer excludes a candidate. This is precisely why
  hazard 1 is not itself an argument for whole-invocation scope: it does not distinguish the two
  scope choices. It IS the reason some gate must survive at some scope, which is why this task
  narrows the defer rather than removing it.

**A1 resolution — the dependency-edge exemption asymmetry is explained, not remedied.** The
collision dimension (`file_scope_collision`) excludes from its comparison set any task connected
to the candidate by a `dependencies[]` edge in either direction. The self-modification dimension
applies no equivalent exemption, and this is deliberate, not an oversight: the collision
dimension's comparison set spans EVERY non-terminal task in `specs/state.json` — including tasks
far outside the current wave/cycle — where an edge-connected pair genuinely can and does collide
if left unexempted (an out-of-batch predecessor sitting in `implementing` for many cycles is a
real, live comparison target). The self-modification dimension's comparison, by contrast, is now
scoped to `${#eligible_tasks[@]}` — the current cycle's actual co-dispatch set — and Move 1's
eligibility gate already guarantees an edge-connected pair can never occupy that set
together. An explicit dependency-edge exemption in the self-mod branch would therefore be
unreachable dead code: the condition it would guard against cannot occur once the count is
same-cycle-scoped. The asymmetry between the two dimensions is real, but it is load-bearing only
on the collision side, where the wider comparison set makes the edge case reachable; it is not a
gap in the self-modification check.

**A second, additive exclusion on the SAME comparison set: `failed_tasks` (NEW).** Alongside the
dependency-edge exemption above, the collision dimension's comparison set now also excludes any
task number named on an optional `--failed-tasks <csv>` flag, threaded in by
`orchestrate-cycle-plan.sh` from the current, per-invocation `failed_tasks` list (re-read fresh
every cycle, AFTER that cycle's own dependency-tagged retraction step, so a just-retracted
member is never passed as failed). Status alone cannot express this exclusion the way
`is_terminal` expresses the first one: `failed_tasks` is same-invocation scheduling bookkeeping,
deliberately never written back into a task's own `state.json` `.status` field, so a task
charged to it keeps a non-terminal status string even though nothing will execute it again this
invocation — without this flag it would keep claiming its declared `file_scope` against every
sibling that overlaps it for the rest of the run, stranding siblings behind a task that will
never dispatch again. Omitting the flag reproduces prior behavior byte-for-byte; a failed task
passed as a positional candidate is still handled by the existing admission branches unchanged.

**The `--allow-self-modifying` override — recorded, default off.** Name:
`--allow-self-modifying`. Default: off (`"false"`), threaded through
`scripts/parse-command-args.sh`'s scan and strip chain exactly like every other boolean flag, and
read at the consumer (`skill-orchestrate/SKILL.md` Move 1 (the admission predicate), covering both effort
modes now that the formerly-separate hard-mode engine's own transcription has been merged in and
deleted) — never passed to `orchestrate-batch-admit.sh`, which
always computes and emits the verdict honestly regardless of the flag. Justification for the
default: the narrowing itself trades a HUMAN-PACED solo re-run (where a person decides when to
redeploy after a self-modifying fix) for a self-modifying candidate now potentially running
inside ONE automated invocation, where the inter-cycle redeploy checkpoint auto-redeploys and
auto-verifies with ZERO human review in between. That is precisely the kind of automation hazard
1 warns is uniquely risky for an unverified orchestrator-machinery fix — a fix verified only
against a scratch deploy-tree copy, now also auto-deployed without a human looking at it first.
The override flag is framed as a deliberate, per-invocation, human-intent escape hatch for the
residual co-dispatch case (a genuinely co-dispatched self-modifying candidate that a human has
decided, this one time, should run anyway) — never as a general-purpose weakening of the gate.

### Scope Limitation and Residual Risk

**Residue note (recorded, not restructured here)**: this section's "plain multi-task
implement/research/plan invocation" analysis, and its citations of `commands/research.md`'s,
`commands/plan.md`'s, and `commands/implement.md`'s own Step 2.5, describe an invocation mode
whose command files have no definition anywhere in the source store. Whether the self-
modification-hazard and `file_scope_collision` risk this section analyzes is now moot (the mode
cannot be invoked) or still reachable under `/orchestrate`'s own batch mode by a different name
is unresolved here — re-verifying this section against current reachability is a restructure
beyond this record's per-site reword scope (see Non-Goals), flagged as a named follow-up.

**Corrected (this passage was stale)**: a plain multi-task implement, research, and plan
invocation (`implement N,M`-style) is NOT blind to `orchestrate-batch-admit.sh` — each already runs a Batch Admission
Pre-Check (Step 2.5, "Gap C") that calls it over the whole validated candidate set with
`--invocation-count "${#validated_tasks[@]}"`, so a self-modifying candidate co-dispatched
alongside another candidate in the same plain multi-task batch IS deferred by this gate, exactly
as an `/orchestrate` co-dispatch is. What remains genuinely `/orchestrate`-only is the
**same-cycle narrowing** described above, not gate visibility itself — see the next paragraph.

**Decision, restated after the same-cycle narrowing: restate the acceptance, do not extend
protection.** The narrowing this document records above does NOT transfer to a plain multi-task
implement, research, or plan invocation by analogy, and the reason is specific to what that
invocation mode lacks, not a general judgment that it is lower-risk. The narrowed self-modification
trigger is counted against `${#eligible_tasks[@]}` — a per-CYCLE co-dispatch set produced by
`/orchestrate`'s own Kahn-ordered wave/cycle machinery (Move 1's wave/cycle sequencing). A plain multi-task implement, research, and plan invocation
(`implement N,M`-style) has no wave or cycle computation at all: no
Kahn ordering, no per-cycle eligibility re-evaluation, no concept of "this cycle's co-dispatch
set" for a narrowed trigger to be counted against. There is therefore no unit the narrowing could
even be expressed in for that invocation mode — extending equivalent protection would require first
introducing a wave/cycle concept those commands do not have, which is a materially larger change
than narrowing an existing trigger. A future reader must not assume the narrowing implicitly
covered plain multi-task commands merely because it narrowed the analogous check inside
`/orchestrate`; a follow-up task would be required to extend equivalent protection to those
commands, should that ever be judged necessary. **This conclusion is specific to the
self-modification-hazard trigger and is unaffected by the file_scope-collision two-pass structure
described immediately below** — the two are orthogonal admission dimensions (see "The Three
Existing Admission Layers" above), and closing one's plain-multi-task gap has no bearing on the
other's.

**The `file_scope_collision` `in_batch` case, by contrast, NOW has a bounded plain-multi-task
analogue.** `commands/research.md`'s, `commands/plan.md`'s, and `commands/implement.md`'s Step
2.5 splits `defer_reason == "file_scope_collision"` by `collision_scope`: an `in_batch` hit is
re-sequenced into a new Step 3.5 (Second Pass) that re-runs `orchestrate-batch-admit.sh` over
exactly the deferred singleton/subset, rather than being dropped straight to `skipped_tasks` the
way it always was before. This is bounded at EXACTLY ONE extra pass — never a wave/cycle loop,
never more than the one bonus attempt `/orchestrate`'s multi-cycle machinery can make across many
cycles — and a task still deferred after that one extra pass lands in `skipped_tasks` with the
`"deferred after second pass"` reason, reporting the invocation's overall status as `partial`
rather than a hard failure. See `context/patterns/task-lock.md`'s "Four-Tier Conflict Response"
section (Tier 1) for the full mechanism and `context/patterns/multi-task-operations.md`'s
two-pass specification for the exact structural bound. Every other `file_scope_collision`
flavor (`cross_batch`) and every other defer flavor (`self_modifying`, `session_active`) keeps
the pre-existing single-pass exclude-to-`skipped_tasks` behavior verbatim — only the `in_batch`
file-scope case gained resequencing, and only within the current invocation's own candidate set,
never expanded to pull in an out-of-batch predecessor.

The batch-commit staging gap previously noted here — that the retired end-of-batch commit did not
stage an implementation agent's self-reported `modified_files` per task — is now closed: the
per-task commit described under hazard 2's retirement above stages each task's own `modified_files`
via the same contract the single-task implement dispatch uses (`context/standards/git-staging-scope.md`'s
"Multi-Task Application" subsection).

### The Inter-Cycle Redeploy Checkpoint

This subsection is the single, authoritative statement of the inter-cycle redeploy checkpoint
contract. Every other file that mentions the checkpoint (`regeneration-is-manual-only.md`,
`skills/skill-orchestrate/SKILL.md`, `docs/architecture/orchestrate-state-machine.md`,
`scripts/deploy-headless.sh`, `scripts/verify-deploy.sh`) cross-references this subsection by path
rather than restating it.

The checkpoint's own clean-success branches also run a post-deploy reconcile pass that promotes
any deploy-pending task this exact cycle just unblocked, before this cycle's own status refresh
and dispatch derivation — see "The Postflight Completion-Deploy Gate" section below's "D6's
original closure did not account for the identical-dispatch guard" discussion for the full
mechanism, the paired identical-dispatch streak-freeze backstop, and the marker lifecycle that
keeps the freeze from arming permanently.

**Trigger**: the union of every task dispatched this cycle's actual `modified_files`, compared
against the `scope_roots x critical_paths` expansion of
`context/reference/orchestrator-critical-paths.json` using the directory-prefix overlap predicate
in `context/patterns/file-footprint-overlap.md` (both referenced by path, never restated here).
Non-empty overlap fires the checkpoint.

**Why `modified_files` and not `file_scope`**: the admission gate already performs the
`file_scope` check pre-dispatch (see the Self-Modification Hazard section above); using
post-dispatch `modified_files` is strictly more precise and closes the declared/actual divergence
gap named under hazard 3 above. The cost is a single jq comparison, since the array is already in
scope at Move 2 (the per-task scoped commit) of `skill-orchestrate/SKILL.md`.

**Rejected alternatives, recorded so a later pass cannot rediscover them**:
- **"Always redeploy between cycles"** — rejected. It imposes an unjustified deploy/verify cost
  on every cycle of every batch regardless of relevance, and it maximizes the script-swap window
  named in (iii) above rather than minimizing it.
- **A bare user-supplied opt-in flag** — rejected. It defeats `/orchestrate`'s zero-synchronous-
  confirmation-gates design (see Divergence from External Practice above): the operator cannot
  know in advance which cycle will touch a critical path, so an opt-in flag either fires on every
  invocation (equivalent to the first rejected alternative) or is never set when it matters.

**Considered and found ALREADY SATISFIED — redeploy-boundary serialization ("Direction 3")**: a
proposal to explicitly HOLD the redeploy checkpoint until every in-flight sibling task reaches a
cycle boundary, so no dispatched sibling could ever run against a script mid-swap. This is
distinct from "rejected" above — it is not a bad idea, it targets a hazard that provably cannot
occur under this system's existing architecture, so building it would add complexity with no
behavioral effect. Dispatch is CYCLE-SYNCHRONOUS by construction: the Move 2 BATCHING RULE
requires every cycle's Agent tool calls to be issued in a single orchestrator message and their
handoffs read only after ALL of them return (Move 1's "COMPLETION SEQUENCING" note), and
every dispatched task's own scoped commit (Move 2's per-task scoped commit) lands, unconditionally, BEFORE
the Move 1 redeploy checkpoint for that same cycle ever evaluates (see "Sequencing"
above). There is no cross-cycle concurrency for the checkpoint to race against: by the time a
redeploy fires, every sibling dispatched in that cycle has already returned and committed, and no
sibling from a FUTURE cycle has been dispatched yet. "Hold the redeploy until in-flight siblings
reach a cycle boundary" is therefore already what happens, by construction, on every cycle — there
is no window in which the redeploy could run while a sibling remains mid-dispatch. **No follow-up
task is owed.** This finding is recorded here specifically so a later pass does not re-propose
Direction 3 without first re-deriving this cycle-synchronicity argument.

**Self-overwrite mitigation, and the decision the sibling redundant-verify-deploy-passes task
depends on**: the checkpoint's own `bash "$SCRIPT_DIR/deploy-headless.sh"` call regenerates the
DEPLOYED `.claude/scripts/` tree, including the deployed copy of `orchestrate-cycle-plan.sh`
itself -- the script currently executing the checkpoint. This is the SELF-OVERWRITE HAZARD (see
`deploy-headless.sh`'s own header comment of that name, and `regeneration-is-manual-only.md`'s
Inter-Cycle Self-Modification Checkpoint exception, which records the matching structural
precondition): observed live as a spurious mid-file "unbound variable" crash that lost an entire
batch cycle. The fix wraps `orchestrate-cycle-plan.sh`'s own remaining logic, from the checkpoint
through true EOF, inside one top-level function invoked as the file's last physical statement --
closing the hazard WITHOUT changing which copy of `deploy-headless.sh` this checkpoint invokes: it
is, and remains, the DEPLOYED copy (`$SCRIPT_DIR/deploy-headless.sh`), never the source-store
copy. Two consequences follow directly, recorded here so the sibling task can build on them rather
than re-deriving them: (1) `deploy-headless.sh`'s own internal `--skip-slow` verify depth is
completely untouched by this fix -- the checkpoint's separate, independent full-depth pre/post
`verify-deploy.sh` snapshot pair (see the Failure contract below) is unaffected by anything in
this mitigation; (2) today's fast/full verify-depth split (`deploy-headless.sh`'s own inline fast
check vs. this checkpoint's independent full-depth comparison) is exactly as it was before this
fix, so the sibling task's own redundant-verify-depth work starts from that same, unchanged
baseline.

**Resolved: the sibling redundant-verify-deploy-passes task's outcome — single-capture Gate-8
sharing REJECTED, no code changed**: the decision flagged in the paragraph above was resolved by
that task's own blocking precondition audit, which found the necessary invariance premise FALSE,
not merely unconfirmed. The candidate design would have captured Gate 8 (`tests/run-all.sh`)
exactly once, before `deploy-headless.sh` runs, and reused that one capture identically as both
the pre- and post-redeploy Gate-8 component of the pair described in Gate depth (Defect A) above.
That is unsound because Gate 8 does not test the source store alone: of the `*.sh` files under
`agent-system/extensions/core/scripts/tests/`, 70 belong to the lint-fixture-test family that
resolves a deployed-or-source-store subject-under-test, in three structural shapes measured
directly from that corpus — 20 call the shared `common_test_resolve_candidate`/
`common_test_resolve_subject` helper (`lib/common.sh`) directly, 12 historically hand-duplicated
the lookup as a local function, and 38 used an inline `CANDIDATES`-array `for`-loop with no named
function at all (the shape invisible to a `grep resolve_candidate` measurement, the reason
earlier counts of this family undershot). Every one of the 70 now resolves through
`common_test_resolve_subject` with an explicit, caller-declared mode and prints a mandatory
`[SUBJECT] <absolute path>` declaration naming the copy it actually resolved
(`scripts/lint/lint-subject-resolution-declaration.sh`, gate 27, mechanically enforces this).
The divergence property this checkpoint's pre/post comparison depends on now rests on each
suite's DECLARED MODE, not an implicit candidate-argument order: a suite declaring
`mode=deploy-tree-first` — the majority, and the default when a caller passes no mode — prefers
the DEPLOYED copy of its subject-under-test over the source-store sibling, falling back to the
source-store copy only when the deployed copy is absent; since `.claude/` is always deployed in
this repository, the deployed candidate wins whenever both exist. A pre-redeploy Gate-8 run
therefore exercises the STALE, pre-deploy copies of whatever scripts a deploy-tree-first suite
targets, while a post-redeploy run exercises the FRESH, just-landed copies — precisely the
divergence the pre/post comparison exists to observe, for every suite whose declared mode is
`deploy-tree-first`. A suite instead declaring `mode=source-store` or `mode=deployed` has stated
a correctness requirement, not a preference, and always resolves the same copy regardless of
deploy state — carrying no pre/post divergence of its own, but still contributing no evidence
toward the single-capture design that the deploy-tree-first majority's divergence already
refutes. Reusing one capture for both sides would make the checkpoint categorically blind to any
Gate-8-detectable regression a redeploy itself introduces across the deploy-tree-first suites — a
strictly worse defect than the verify cost being saved, and the same asymmetric-pair hazard the
Gate depth (Defect A) comment above already warns against, generalized from "don't compare full
against fast" to "don't substitute one side's answer for the other's." No code was changed as a
result: `deploy-baseline-lib.sh`, this checkpoint's three `deploy_findings_snapshot` call sites,
`deploy-ledger-lib.sh`, and `command-gate-out.sh` all remain exactly as documented elsewhere in
this section.

**Why a separate, later task made `verify-deploy.sh`'s Gate 8 itself faster instead of extending
this rejection.** The rejection above and `--skip-verify` below both concern WHO RUNS Gate 8 and
WHETHER a result is reused or suppressed; a separate question is how long any one Gate 8 run
costs on its own. A later task made Gate 8 (the `scripts/tests/run-all.sh` call site inside
`verify-deploy.sh`) itself request `run-all.sh`'s own opt-in `--jobs` parallelism (default
`auto`, override `VERIFY_DEPLOY_GATE8_JOBS`) — see
`context/standards/shell-script-testing.md`'s "Suite runtime" section for the mechanism and
measured numbers. This sidesteps the exact invariance premise the rejection above found FALSE:
making each Gate 8 run faster requires no claim that two separate runs (pre- and post-redeploy,
or source-store vs. deployed) would produce the same answer — it changes nothing about WHAT Gate
8 checks or HOW MANY times it is invoked, only how long each invocation takes. That is why this
different mechanism survives where single-capture sharing did not.

**`--only-gate`-narrowed inline verify vs. outright `--skip-verify` suppression — weighed, and
suppression won on this path.** A narrower alternative to `--skip-verify` was considered: keep
`deploy-headless.sh`'s inline verify running, but narrow it with `verify-deploy.sh --only-gate`
to just the gate(s) this checkpoint's own pre/post pair does NOT already cover. On the two actual
`deploy-headless.sh` caller paths (this checkpoint, `command-gate-out.sh`), that narrowed set is
EMPTY: both callers' own pre/post pairs already run the full `--skip-slow` gate set (every gate
except Gate 8), which is exactly what the inline verify also checks — there is no gate left for a
narrowed inline pass to usefully re-check that the caller's own pair does not already cover. A
narrowed pass would therefore still pay real cost (an extra `verify-deploy.sh` process, even with
fewer gates selected) for zero additional information on these two paths — strictly worse than
outright suppression, which pays nothing for the same zero additional information. `--only-gate`
remains the right tool where a caller's OWN coverage is a genuine strict subset of
`deploy-headless.sh`'s inline check (its original, documented use is cheap single-gate test
fixtures, not this checkpoint); it was not the right tool here specifically because, on these two
paths, there is no coverage gap for it to narrow down to.

**Superseded by a LATER task's wall-clock fix — this pair now runs `--skip-slow`, accepting a
narrower version of the exact gap named above**: a subsequent task (the harness-roster/baseline/
wall-clock fix; see `agent-system/extensions/core/scripts/tests/run-all.sh`'s own header for the
roster/manifest half of that work) found the full-depth pre/post pair to be a redundant THIRD
full 105-suite run within one orchestration cycle -- on top of every dispatched implementation
agent's own phase-gate run of the identical battery -- and a measured, dominant contributor to a
single real dispatch consuming roughly 45 minutes of wall clock. That task added `--skip-slow` to
all five `deploy_findings_snapshot` call sites (this checkpoint's three, plus
`command-gate-out.sh`'s two), deferring gate 8 on BOTH sides of every pair rather than sharing one
capture between them (the single-capture idea this section rejects above). This is a STRICTER
version of the coverage loss the single-capture rejection warned about, not a rediscovery of a
solved problem: gate 8 is now skipped entirely by this checkpoint, so the ~40 deploy-tree-first
suites named above receive NO coverage from this checkpoint against a freshly-deployed tree,
whereas the rejected single-capture idea would at least have run gate 8 once. This trade-off was
made deliberately and is flagged, not silently accepted, in that task's own
`orchestrate-cycle-plan.sh` comment (search "DEFECT A / --skip-slow WALL-CLOCK TRADE-OFF") and in
its implementation summary; a narrower follow-up (running only the ~40 deploy-tree-first suites
against gate 8 post-deploy, cheaply, instead of either the full battery or nothing) is recommended
as a separate future task rather than attempted inline with the wall-clock fix.

Two further alternatives that same task considered and rejected/deferred, recorded here so a
later pass does not rediscover them:
- **Cross-cycle whole-snapshot caching in the durable redeploy ledger** (extending
  `deploy-ledger-lib.sh` to carry a findings snapshot keyed on its existing hash state, so a
  later invocation's pre-redeploy capture could be skipped entirely) — rejected. Reaching the
  ledger's `run` decision (see Durable redeploy ledger below) requires the tracked source hash to
  have CHANGED, which is precisely when a cached prior snapshot is stale for any source-only lint
  gate; the one sub-case where reuse would be provably safe (hash unchanged) is already fully free
  via the ledger's existing `skip_hash`/`skip_attributed` decisions. The mechanism buys nothing
  where it is safe and is unsafe where it would matter.
- **Suppressing `deploy-headless.sh`'s own internal `--skip-slow` verify** when this checkpoint is
  about to run a full-depth verify of its own anyway — decided OUT at the time, not implemented
  then, because `deploy-headless.sh` was outside that checkpoint task's own file scope and its
  exit 3 is consumed by several other callers whose contracts had not yet been audited. **This
  follow-up has since LANDED** (the scoped follow-up this paragraph called for): with the
  "full-depth" premise above already corrected to `--skip-slow`-matched depth (see the superseding
  paragraph below), and with the caller-contract audit actually done
  (`scripts/tests/test-lint-deploy-caller-wrap.sh` mechanically re-derives, every run, that exactly
  two files genuinely invoke `deploy-headless.sh`: `scripts/command-gate-out.sh` and this
  checkpoint in `scripts/orchestrate-cycle-plan.sh` — no third caller exists to leave unaudited),
  `deploy-headless.sh` gained an opt-in `--skip-verify` flag, a distinct exit code `4`, and
  `RESULT=landed_verify_skipped` (never read as equivalent to a passed verify). Both of these two
  genuine callers now pass it, since each already takes its own independent `--skip-slow`
  findings-snapshot pair and never reads `deploy-headless.sh`'s own exit code for its real
  clean/red signal. See `context/patterns/regeneration-is-manual-only.md`'s "`--skip-verify`: an
  opt-in suppression for callers with their own baseline" subsection for the full contract,
  rollback (an operational `--skip-verify` removal, no code change needed), and the measured
  saving (this checkpoint's own `deploy-headless.sh` call: ~2m17s to ~8s on a heavily-loaded
  measuring host — materially more than the ~50-70s estimate the inline pass's own isolated cost
  carried under quieter load).

**Failure contract**: the two gates are asymmetric and are evaluated in three branches.

- **(a) `deploy-headless.sh` exit 1 or 2 (the deploy did not land)** — defer all remaining
  not-yet-dispatched tasks for the rest of the invocation, unconditionally, with NO baseline
  consultation whatsoever. A redeploy that did not complete has no meaningful "pre-existing"
  interpretation; this branch is unchanged from before the baseline mechanism existed. **Exit 3 is
  deliberately EXCLUDED from this branch**: it means the deploy LANDED but the inline
  `verify-deploy.sh --skip-slow` check reported one or more findings, which routes to the
  baseline-relative comparison in (b)/(c) below, never here. Both consumers of this contract
  (`scripts/command-gate-out.sh`'s `rc==6` handler and `scripts/orchestrate-cycle-plan.sh`'s
  inter-cycle redeploy checkpoint) now source ONE shared implementation of the (b)/(c) baseline
  comparison, `scripts/lib/deploy-baseline-lib.sh` (`deploy_findings_snapshot`,
  `deploy_baseline_new_findings`), so they cannot re-diverge the way `orchestrate-cycle-plan.sh`
  previously did — it long implemented only two of these three branches, collapsing exit 3 into
  branch (a) rather than reaching (b)/(c) at all, until this defect class was closed.
- **(b) `verify-deploy.sh` failure with at least one CONFIRMED, ATTRIBUTABLE newly-introduced
  finding** relative to the pre-redeploy baseline (see **Baseline mechanism** and
  **Confirmation and attribution filters** below) — defer all remaining not-yet-dispatched tasks
  for the rest of the invocation, unchanged in spirit from the pre-baseline contract, now
  evaluated at finding-level rather than exit-code-level granularity, and now requiring that a
  candidate new finding survive BOTH filters before it may defer anything. The defer message
  (stderr) and the `mt_state_file.defer_ledger` entry's `detail` field both name the specific
  blocking finding(s) verbatim — an operator reading either no longer has to re-run the whole
  gate by hand to discover what was new.
- **(c) `verify-deploy.sh` failure whose findings are ALL already present in the pre-redeploy
  baseline, OR whose every candidate new finding was shown flaky or unrelated to this batch's own
  modified files** — proceed to the next cycle, reported just as loudly as an outright failure.
  This is the third operator-visible state: "we checked, it's broken, it was ALREADY broken
  before this redeploy (or the apparent new breakage isn't real/isn't ours), and we proceeded
  deliberately." It is announced via a banner, a machine marker, and a durable
  `mt_state_file.verify_deploy_baseline_notices` record (see `skills/skill-orchestrate/SKILL.md`'s
  Move 1 for the inter-cycle redeploy checkpoint and Move 3 for the detection mechanism, and
  `context/patterns/orchestrate-batch-results-template.md` for the rendering, emitted by
  Move 4's consolidated output render). A baseline must never become a mechanism for quietly swallowing failures — branch
  (c) exists to make a pre-existing or unattributable failure MORE visible, never less. The
  notice's own `filtered` field distinguishes the two ways this branch can be reached: `false` for
  the original, temporally-pre-existing case (no candidate new finding at all), `true` for the
  filtered sub-case (a candidate new finding existed but was confirmed flaky or shown unrelated) —
  the notice also then carries `flaky_count`/`flaky_findings` and/or
  `unrelated_count`/`unrelated_findings` so the filtered-out findings remain visible, never
  silently discarded.

**Self-attribution screen on branch (c) (temporally-pre-existing vs. causally-attributable)**: a
narrowing filter on branch (c) itself, distinct from the Confirmation/attribution filters below
(which narrow branch (b)'s CANDIDATE NEW findings). Branch (c) fires when a post-redeploy finding
is IDENTICAL to a pre-redeploy finding — but for a check whose verdict is a pure function of
COMMITTED SOURCE-STORE STATE (e.g. `check-extension-docs.sh`'s Rule Q,
`check_undeclared_scripts`, which `git ls-files`s an extension's own `scripts/` tree against its
`provides.scripts` array), the source store does not change between the pre- and post-redeploy
snapshots — only the DEPLOYED tree does. Such a finding is therefore ALWAYS identical pre/post,
regardless of whether the task currently being reconciled is the one that committed the
violation. "Predates this redeploy" (branch (c)'s own test) and "this task caused it" become
indistinguishable in exactly that measurement window, and the original branch (c) applied ZERO
attribution checking — a finding this reconciling task itself committed would be waved through on
the same "pre-existing" basis as a genuinely unrelated, long-standing red gate.

The self-attribution screen closes that gap WITHOUT touching branch (c)'s own batch-level
verdict: the batch still proceeds, still records a `verify_deploy_baseline_notices` entry, exactly
as before. Per DEPLOY-PENDING TASK (at the inter-cycle checkpoint) or per single completing task
(at `command-gate-out.sh`'s `rc==6` site), `deploy_baseline_self_attributable_findings`
(`scripts/lib/deploy-baseline-lib.sh`) screens the branch-(c) findings against that task's OWN
`modified_files`. A positive match withholds ONLY that task from promotion (at the checkpoint:
subtracted from `post_deploy_reconcile_json`, so it stays `implementing` for the next cycle's own
checkpoint to re-screen; at `command-gate-out.sh`: the single postflight re-attempt is not made,
leaving status unchanged) — every OTHER deploy-pending task in the same batch, including one in
the very same `verify_deploy_baseline_notices` entry, still reconciles exactly as before. This
mirrors the Confirmation/attribution filters' own fail-safe-toward-blocking posture applied to the
OPPOSITE branch: `deploy_baseline_self_attributable_findings` fail-safes toward NOT withholding
(an identifier-free finding is never reported as self-attributed) — the inverse polarity of
`deploy_baseline_unattributable_findings`'s fail-safe-toward-blocking, because this filter
NARROWS an already-proceeding branch rather than narrowing an already-blocking one; see
`deploy-baseline-lib.sh`'s own header for the full "DELIBERATE FAIL-SAFE ASYMMETRY" statement.
`SELF_ATTRIBUTION_GATE_MODE` (`hard` default, `advisory` prints and proceeds anyway, `off` skips
the screen entirely — declared once in `deploy-baseline-lib.sh`, consumed identically by both call
sites) is an operator-only override, mirroring `check-extension-docs.sh`'s own
`ORPHAN_GATE_MODE`/`INDEX_TRUTH_GATE_MODE`/`STRICT_CORE_DEPLOY` precedent.

**Correction to the historical `pre=N post=M new=0` framing**: an earlier incident report
characterized the checkpoint's pre/post comparison as COUNT-based (comparing how many findings
existed before vs. after), and proposed converting it to an IDENTITY-based comparison (comparing
WHICH findings exist, via a set difference) as a candidate fix. That framing is factually wrong
and the conversion was never made because there was nothing to convert: `deploy_baseline_new_findings`
has been a `comm -13` set difference over FINDING-LINE IDENTITIES since before the incident this
screen responds to. The `pre=N post=M new=0` diagnostic line this checkpoint emits is that
already-identity-based branch's own summary OUTPUT — `new=0` is not a count comparison's
conclusion, it is the already-computed identity-based set difference's own cardinality, logged
for a human reading the cycle's stderr. The real defect was the absence of a positive
attribution screen within branch (c), described above — not the comparison algorithm, which was
identity-based throughout.

**Confirmation and attribution filters (Defect C — the batch-deferral-attribution fix)**: a
candidate new finding (present post-redeploy, absent pre-redeploy) is passed through two
ADDITIVE filters, in order, before it is allowed to reach branch (b) at all. This extends branch
(c)'s existing "a pre-existing, unrelated red gate must not defer the whole batch" philosophy
from *temporally* pre-existing (identical in both snapshots) to *causally* unattributable (a
candidate new finding this batch still did not cause):

1. **Confirmation** (`deploy_baseline_confirm_new_findings` in `scripts/lib/deploy-baseline-lib.sh`)
   — take ONE additional `verify-deploy.sh --findings` snapshot, at the same full depth as the
   pre/post pair, and keep only candidate findings that REPRODUCE on this re-run. A candidate
   that does not reproduce is dropped as flaky. This directly targets the checkpoint's own
   self-inflicted-load hazard: the checkpoint runs a full deploy plus the entire shell test suite
   immediately before taking its post-redeploy snapshot, which is itself enough ambient load to
   flake a load-sensitive test in that same suite (observed: `test-lake-build-guard.sh`, known
   load-sensitive per its own "pressured fixture" and prior isolation commit). A real breakage
   reproduces on a now-settled re-run; a load-induced flake does not. This filter can only
   SHRINK the candidate set, never grow it, so it cannot weaken the gate against genuine
   regressions.
2. **Attribution** (`deploy_baseline_unattributable_findings` in the same library) — of the
   confirmed findings, drop any that POSITIVELY name an identifier (a `/`-bearing path token, or
   a `.sh`/`.md`/`.lua`/`.json` basename) absent (by basename match) from this batch's own
   `cycle_modified_files` — i.e. a red gate this batch's dispatched work could not plausibly have
   caused. **Fail-safe direction, load-bearing**: a finding naming NO identifier at all is NEVER
   dropped by this filter and stays blocking. Only a POSITIVE non-match (an identifier is named
   and it matches nothing in `cycle_modified_files`) can clear a finding as unrelated; the
   absence of an identifier can never be used as proof of unrelatedness. This is what stops the
   filter from degrading into a blanket disable of Gate 8 (or any other gate) — a finding the
   filter cannot positively clear stays in the blocking set.

Only findings surviving BOTH filters ("blocking") reach branch (b). Both filters are used ONLY by
this checkpoint (`scripts/orchestrate-cycle-plan.sh`) — `scripts/command-gate-out.sh`'s `rc==6`
handler deliberately does NOT apply either one: it gates a single task's own completion, with the
operator present to judge a flake or an unrelated red gate by hand, so an automatic
confirmation/attribution pipeline is unnecessary there. The checkpoint gates an entire batch with
no operator present, which is what makes the automatic pipeline necessary rather than optional.
This asymmetry is intentional and is commented at both call sites; see
`scripts/lib/deploy-baseline-lib.sh`'s own header for the canonical statement.

**Gate depth (Defect A — the fast/full depth disagreement, made explicit rather than silently
resolved)**: the checkpoint's own pre/post snapshot pair runs `verify-deploy.sh` at FULL depth
(no `--skip-slow`) on BOTH sides, and MUST stay symmetric — an asymmetric pair would make every
Gate 8 (shell test suite) finding look "new" simply because the pre-redeploy side never looked
for it, which is a strictly worse bug than any depth mismatch against `deploy-headless.sh`'s own
internal verify. `deploy-headless.sh` itself runs `verify-deploy.sh --skip-slow` internally (its
`deploy_exit -eq 0` == `landed_verify_clean` therefore only ever certifies the FAST subset —
every gate except Gate 8). This asymmetry between the checkpoint's full-depth comparison and
`deploy-headless.sh`'s own fast verify is DELIBERATE, not an oversight — the checkpoint takes its
own independent full-depth snapshots specifically so the baseline comparison sees slow-gate
(Gate 8) findings too, not only the fast subset `deploy-headless.sh` itself already checked. What
changed is that the disagreement is no longer silently resolved in either direction: when
`deploy_exit -eq 0` (deploy-headless.sh's own fast verify passed) yet the full-depth comparison
still finds a blocking finding, the checkpoint emits an explicit stderr "DEPTH NOTE" line and sets
`depth_disagreement: true` on the `defer_ledger` entry, stating plainly that the two verdicts
disagree by DEPTH, not by contradiction — the finding lives in the slow gate `--skip-slow`
deferred, and both verdicts are simultaneously correct at their own depth.

In all three branches: never abort, never silently continue. This is governed by the
`## Defer-Not-Fail: The Standing Default` section above. Abort is rejected because it discards
`mt_state_file` bookkeeping for no benefit, since deferral already halts further exposure.
Silent-continue is rejected outright because the operator would see nothing distinguishing "we
didn't check" from "we checked, it's broken, and we proceeded anyway" — the same reasoning the
Blocking vs. Advisory criterion above applies to any guardrail whose harm is silent and hard to
detect after the fact. Branch (c) does not weaken this: it is a third, EXPLICITLY ANNOUNCED state,
never an unannounced fourth option.

**Baseline mechanism**: the pre/post comparison is a sorted, deduplicated, line-level set
difference over `verify-deploy.sh --findings --quiet` output (see that script's own "Findings
mode" header section for the `FINDING `-prefixed, per-gate-labeled output contract), captured once
immediately before `deploy-headless.sh` runs and once after it succeeds. Exit-code-only comparison
is explicitly insufficient: a gate failing with 2 findings and the same gate failing with 5
findings (3 of them new) produce the identical non-zero exit code, so an exit-code-only comparison
would silently mask a newly-introduced failure hiding inside an already-failing gate — precisely
the scenario branch (b) above exists to still catch.

**Exit-2 resolution**: `verify-deploy.sh` exit 2 ("cannot run") is folded into the same findings
vocabulary as one synthesized `FINDING gate0 ...` sentinel line, rather than special-cased, so the
comparison stays a single uniform set difference with no separate branch of its own. This folding
is implemented once, in `scripts/lib/deploy-baseline-lib.sh`'s `deploy_findings_snapshot`, and
both consumers of this contract source it rather than each carrying their own copy. Two
consequences:
- Pre-redeploy exit 2 and post-redeploy exit 2 with the same reason → the sentinel is present in
  both captured sets → empty difference → **branch (c)**: proceed, reported loudly as "could not
  run, before or after this redeploy — pre-existing condition."
- Pre-redeploy exit 0 or 1, post-redeploy exit 2 → the sentinel is present only in the post set →
  non-empty difference → **branch (b)**: defer, unchanged. A redeploy that succeeded yet cannot be
  verified at all is exactly the verification gap this checkpoint exists to catch, never something
  to wave through on a pre-existing-failure technicality.

**Rejected alternative**: **exit-code-only baseline comparison** — rejected for the masking reason
given in Baseline mechanism above; recorded here so a later pass cannot rediscover and re-adopt it.

**Sequencing**: per-task commits at Move 2 (the per-task scoped commit) already precede any point the checkpoint
can occupy, unconditionally and inside the same per-task loop iteration. Committed-then-redeployed,
in that order, is guaranteed by existing step ordering and is stated here, not built.

**Idempotence guard (WITHIN-invocation only)**: the checkpoint fires only when this cycle's
overlap set contains at least one critical path not already recorded in
`mt_state_file.deployed_critical_paths`. Without it, a task sitting in `implementing` across
several cycles OF THE SAME `/orchestrate` INVOCATION would re-report the same `modified_files`
and re-fire the checkpoint every cycle, at unbounded redundant deploy/verify cost and with the
mid-run script-swap window maximized rather than minimized. `deployed_critical_paths` lives in
the SESSION-SUFFIXED `specs/.orchestration/.orchestrator-multi-state-{session_id}.json` (see the Class Table in
`context/standards/orchestrator-runtime-files.md`), which is minted fresh on every `/orchestrate`
invocation — it therefore has NO memory that lasts BETWEEN invocations. It is written only on the
checkpoint's three success branches (clean, branch (c), the filtered (c)-equivalent) and is never
written on defer (branch (a)/(b)) or on a durable-ledger skip (see "Durable redeploy ledger"
immediately below). This within-invocation scope and its accumulating-set behavior are unchanged
by the durable ledger below: it is its own, distinct, same-cycle deduplication mechanism, not the
same convergence mechanism as the same-cycle narrowing of `deferred_self_modifying` described
above, and not a substitute for cross-invocation memory.

**Durable redeploy ledger (cross-invocation memory)**: `deployed_critical_paths` above cannot, by
construction, tell a NEW `/orchestrate` invocation that a critical path it is about to redeploy
was already verified a moment ago by a PRIOR invocation — every invocation starts that field at
`[]`. A task sitting in `implementing` across separate invocations (the ordinary case) or a task
whose own `file_scope` IS the orchestrator source store (the self-modifying-task class, where the
content hash changes on every cycle BY CONSTRUCTION, since the task's own edits are what change
it) therefore re-triggered a full deploy+verify on every single invocation before this mechanism
existed, at real observed cost (single-digit minutes per firing) and, for the self-modifying
class, with 100% certainty on every cycle. This is closed by a durable, gitignored,
machine-local ledger — `lib/deploy-ledger-lib.sh`, default path
`specs/.orchestrator-deploy-ledger.json` (overridable via `DEPLOY_LEDGER_FILE`) — consulted BEFORE
the checkpoint's first expensive call (`deploy_findings_snapshot`, immediately after the existing
banner). See `context/standards/orchestrator-runtime-files.md`'s Class Table for why a gitignored
file here does NOT mean ephemeral, freshness-blind semantics: every read is hash-gated.

- **Record shape**: one rolling `deploy-ledger-v1` record — an aggregate sha256 and a per-path
  sha256 map over EVERY `critical_paths[].path` entry in
  `context/reference/orchestrator-critical-paths.json` (a missing file hashes to the literal
  `MISSING`), resolved ONLY against the `agent-system/extensions/core` scope root (the other two
  scope roots, `.claude` and `.opencode`, are deploy MIRRORS of it, never the source of truth for
  this hash) — plus `verified_at` (epoch seconds), `verify_outcome`, and the writing batch's
  `task_numbers`.
- **Verify-outcome vocabulary**: three SKIP-ELIGIBLE outcomes mirroring this subsection's own
  branches — `clean` (the success branch above), `pre_existing` (branch (c)), `filtered` (the
  filtered (c)-equivalent sub-branch) — plus two NON-eligible NEGATIVE records, `deploy_failed`
  (branch (a)) and `blocking` (branch (b)), written so an earlier clean record can never vouch for
  a tree a later failed or blocking deploy has since overwritten.
- **Two skip rules, not one, because they cover two DIFFERENT failure modes**:
  - **`skip_hash`** (the ordinary case): the current aggregate hash equals the ledger's aggregate
    AND the ledger is within `DEPLOY_LEDGER_MAX_AGE_SEC` (default 86400s / 24h) of `verified_at`.
  - **`skip_attributed`** (the self-modifying-task case): the ledger is within
    `DEPLOY_LEDGER_RECENT_SEC` (default 1800s / 30min) of `verified_at`, the ledger's
    `task_numbers` intersects the current batch's own `task_numbers` ("the deploy that just
    landed was mine"), AND every critical path whose per-path hash differs from the ledger is
    covered by the current cycle's own `cycle_modified_files` (the same directory-prefix overlap
    predicate this document uses throughout, checked with each changed path expanded across all
    three `scope_roots`). **The hash rule cannot help the self-modifying class at all**: that
    class changes the hash on every single cycle by construction, so `skip_hash` never fires for
    it — only the attributed rule, which recognizes "this batch's own edit", closes that case.
    Shipping only the hash skip would leave the self-modifying-task failure mode fully intact;
    the two rules are complementary, not redundant alternatives.
  - Both rules additionally require a skip-eligible `verify_outcome` and are OVERRIDDEN — forced
    to `run` — whenever any batch task's own `.return-meta.json` carries `deploy_pending: true`,
    so a skip can never starve the postflight completion-deploy gate's backstop (a task refused as
    stale must never be able to stay stuck behind a repeating skip).
- **Fail-safe read**: a missing, malformed, or schema-invalid ledger file, and a CANNOTVERIFY
  current hash state (missing `agent-system/extensions/core` root, missing `sha256sum`, or a jq
  failure), both degrade to "no evidence" and therefore to `run` — never to a skip. Absence of
  evidence can never justify skipping.
- **Env knobs**: `DEPLOY_LEDGER_RECENT_SEC`, `DEPLOY_LEDGER_MAX_AGE_SEC`, `DEPLOY_LEDGER_FILE`
  (test/operator override of the ledger path), and `DEPLOY_LEDGER_SKIP` (`0` forces every
  decision to `run` — an operational kill switch that needs no code revert).
- **Observability**: every skip decision is announced in a loud stderr banner naming the decision,
  the short aggregate hash, the prior verify outcome, the age, and the attributing task numbers
  (for `skip_attributed`), and is recorded in a new `mt_state_file.redeploy_skip_notices[]` entry
  (`{cycle, decision, reason, age_sec, ledger_outcome, changed_paths, attributing_tasks}`) —
  mirroring this document's own "never abort, never silently continue" posture for the checkpoint
  as a whole.
- **Rejected alternative: a bare recency window (no hash rule)** — rejected. A recency-only rule
  would skip a redeploy shortly after ANY prior deploy regardless of what changed since, which is
  strictly weaker evidence than a matching content hash; the hash rule is what lets an ordinary
  (non-self-modifying) task skip safely for up to a full day, not just a half hour.
- **Rejected alternative: a bare content-hash rule (no attributed rule)** — rejected. This is the
  precise scenario named in the "What to build" motivation above: a hash-only rule can NEVER skip
  the self-modifying-task class, since that class's own edits change the hash on every cycle by
  construction. Shipping only this rule leaves the observed failure mode (single-digit minutes of
  wall clock per firing, on every cycle, with certainty) fully intact.

**Concurrency**: the whole-tree overwrite is serialized by a fail-open `specs/.deploy-lock/`
mutex inside `scripts/deploy-headless.sh`, the same acquire/warn-and-proceed shape as the
existing `specs/.commit-lock/` mutex in `scripts/git-commit-scoped.sh`.

### Note on Reachability Durability

The reachability conclusion for the three explicitly-excluded files (`command-gate-in.sh`,
`command-gate-out.sh`, `orchestrator-postflight.sh`) is a fact about the CURRENT MT dispatch
implementation, not a permanent property of those files. If MT dispatch is ever rerouted through
the Skill tool in a way that sources any of them, the reachability test flips for that file and
it should be re-evaluated for inclusion using the same two tests above — not grandfathered out
because it was excluded once.

### The Postflight Completion-Deploy Gate

A sibling mechanism to the Inter-Cycle Redeploy Checkpoint above, addressing a DIFFERENT gap: the
checkpoint above is `/orchestrate`-only (Move 1's inter-cycle redeploy checkpoint). Outside `/orchestrate`, a task whose
implementation edits `agent-system/extensions/**` could reach `[COMPLETED]` while its changes
remained absent from the running `.claude/` tree, because the only staleness signal
(`check-deploy-freshness.sh`) is advisory by contract and always exits 0 (see
`context/patterns/regeneration-is-manual-only.md`'s "Detecting When You're Stale" section). This
subsection is the single authoritative statement of the fix: a check-only, unconditional backstop
inside `scripts/update-task-status.sh` — the one chokepoint every completion path funnels
through, single-task and multi-task alike — plus two serialized, baseline-relative deploy
triggers that make the refusal self-resolving rather than a dead end.

**Trigger predicate (path-based, not `task_type`-based)**: the refusing task's OWN
`.return-meta.json` `modified_files` overlap `agent-system/extensions/**`, tested via
`scopes_overlap()` from `scripts/lib/file-scope-overlap.sh` against the directory-prefix rule in
`context/patterns/file-footprint-overlap.md` — the same overlap predicate the admission layers
above already use, applied here to a completion-time backstop instead of a pre-dispatch gate. A
`general`-typed task can touch the source store too; every other file-scope check in this system
is path-based, and this one follows suit rather than gating on `task_type == "meta"`.

**The check-only contract**: the backstop inside `update-task-status.sh` NEVER invokes the
deploy/regeneration script or the deploy-verification script itself — mechanically enforced by a
`grep -c` test asserting zero literal references to either script's name anywhere in the file
(see `scripts/tests/test-postflight-deploy-gate.sh`'s contract assertion). It performs only a
preflight-cheap, path-scoped `git log -1` comparison per touched extension, via
`scripts/lib/deploy-freshness-lib.sh`'s `deploy_freshness_status` function — the same comparison
algorithm `check-deploy-freshness.sh` uses, factored into one shared library so the two tiers
below share one algorithm. A multi-task implement invocation and `skill-orchestrate` both dispatch per-task
implementation skills in parallel; a deploy fired from inside per-task postflight would race the
fail-open `specs/.deploy-lock` mutex exactly as the Concurrency note above describes for the
Inter-Cycle checkpoint — so the actual redeploy trigger is placed ONLY at the two already-
serialized call sites named below, never inside the check-only backstop itself.

**The conclusiveness convention (six branches, mirroring this document's own Blocking vs.
Advisory posture of defaulting permissive on ambiguity)**: only "overlap AND provably stale" is
conclusive evidence the transition must wait — refuse, new exit code 6. Every other case passes
through: no `.return-meta.json` resolved; empty or absent `modified_files`; no overlap (not
applicable); a missing shared library (D4 — INCONCLUSIVE pass-through, never the loud exit-5 the
two pre-existing shared libraries in `update-task-status.sh` use, since this backstop is
UNCONDITIONAL and a hard environment exit would block completion system-wide on a deploy-ordering
accident); freshness that cannot be verified; and overlap with verified freshness (proceed).

**Exit 6's ordering-constraint semantics**: mirrors the existing `--phase-check=refuse` shape
exactly — no `state.json` write, no plan-file stamp, exit non-zero, self-resuming on the next
postflight retry. The task stays at its current status (typically `implementing`); it is never
pushed to `blocked`, since the remedy is a deploy the serialized trigger sites perform
automatically, not a human-only intervention.

**The two serialized trigger sites and their shared (a)/(b)/(c) baseline contract**: identical in
shape to this document's own Inter-Cycle Redeploy Checkpoint failure contract above — (a) the
redeploy itself fails to land (exit 1 or 2): defer unconditionally, no baseline consultation; (b)
the redeploy lands but introduces at least one NEW `verify-deploy.sh --findings` finding relative
to a pre-redeploy baseline: defer, do not re-attempt; (c) the redeploy lands and every post
finding was already present pre-redeploy (the expected case today, given `deploy-headless.sh`'s
universal exit 3 — see `regeneration-is-manual-only.md`'s "Inline Verification and Exit Code 3"
subsection): announce loudly (a `[PRE-EXISTING VERIFY-DEPLOY FAILURE]`-prefixed banner), then
re-attempt the refused transition exactly once. `verify-deploy.sh` exit 2 is folded into the same
findings vocabulary as one synthesized sentinel line, exactly as this document's own "Exit-2
resolution" subsection above specifies — not special-cased.

- **Single-task path**: `scripts/command-gate-out.sh`'s existing `gate_out_rc` handling, extended
  with an `rc == 6` branch alongside the pre-existing `rc == 4` phase-check branch. This call site
  has no concurrency — it is the true single-task implement-dispatch completion path — so it is safe to
  fire the redeploy directly from here.
- **Multi-task batch path**: `commands/implement.md` Step 4, already serial (it runs once, after
  all of Step 3's parallel dispatches have returned), placed strictly BEFORE the existing per-task
  `.return-meta.json` deletion loop so the deploy-pending evidence survives long enough to drive
  the re-attempt. Detects deploy-pending tasks by reading the `deploy_pending: true` marker
  `skill-base.sh`'s `skill_postflight_update` records into a refused task's own
  `.return-meta.json` on exit 6, then fires ONE redeploy for the whole batch (never once per
  refused task) and re-attempts each deploy-pending task's transition under the same (a)/(b)/(c)
  contract.

**Refusal propagation (the prerequisite for exit 6 to be visible at all)**: `skill_postflight_update`
in `scripts/skill-base.sh` previously invoked `update-task-status.sh` and let its own return value
be determined by whichever statement executed LAST in the function (the non-blocking events-append
call) — silently swallowing `update-task-status.sh`'s own exit code, including the pre-existing
`--phase-check=refuse` exit 4 and now exit 6. It now captures that rc into a local, keeps the
extension-hook and events legs running UNCONDITIONALLY exactly as before, and returns the captured
rc verbatim from the function. Every existing caller was checked (`grep -rn
skill_postflight_update`) and none invokes it under `set -e` in the same shell scope, so this is
not a newly-introduced abort hazard for any of them.

**Classification**: this gate is BLOCKING, not advisory — see the Classification Table below.

**Residual — the `/orchestrate` path (D6) — CLOSED**: `/orchestrate` is covered by the backstop's
refusal (a refused task simply stays non-completed); it has no serialized trigger of its own
analogous to the two single-task/multi-task sites above, and relies entirely on the Inter-Cycle
Redeploy Checkpoint mechanism documented earlier in this file. This residual is now closed by two
changes, landed together:

1. `orchestrate-cycle-postflight.sh`'s `implemented)` arm now captures `skill_postflight_update`'s
   return code (previously discarded) instead of silently swallowing it. On a `postflight_rc == 6`
   deploy-pending refusal, `verdict` resolves to `defer` (not `ok`) and the commit message reads
   `orchestration paused (cycle N)` (not `complete implementation`) — the refusal is now HONEST at
   the postflight layer, matching what actually happened to state.json.
2. The Inter-Cycle Redeploy Checkpoint's own `deploy_pending_any` computation — which already
   existed and already forced `deploy_ledger_decide`'s decision to `run` — was HOISTED out of the
   `matched_count -gt 0` branch and the branch condition widened to
   `matched_count -gt 0 OR deploy_pending_any`. A `meta` task touching ANY file under
   `agent-system/extensions/**`, not only a curated critical path, now reaches the override. The
   checkpoint's announcement names its own reason (the `deploy_pending` marker) on the widened
   path, rather than the old misleading "touched 0 orchestrator-critical path(s)" line.

Both changes route through the SAME already-sanctioned checkpoint call site — no new automated
`deploy-headless.sh` trigger was added anywhere (see the Concurrency Posture paragraph
immediately below). The `deployed_critical_paths` idempotence guard and the durable
`deploy_ledger_decide` ledger (with its hash/attributed skip rules) are consulted on the widened
path exactly as on the pre-existing matched-allowlist path — unchanged, not bypassed.

**Concurrency posture (why the redeploy still lives at the checkpoint boundary, never in
per-task postflight)**: `command-gate-out.sh`'s single-task trigger licenses itself on the grounds
that its call site has NO concurrency — the true single-task implement-dispatch completion path.
`skills/skill-orchestrate/SKILL.md`'s Move 2 issues every `dispatch[]` row's Agent call in ONE
message (genuinely simultaneous); a redeploy fired from inside `orchestrate-cycle-postflight.sh`
would therefore race the fail-open `specs/.deploy-lock` mutex against a sibling task's own
still-in-flight dispatch. The Inter-Cycle Redeploy Checkpoint, by contrast, runs at the START of
`orchestrate-cycle-plan.sh`, strictly BEFORE Move 2 issues that cycle's own dispatch batch — the
one point in the loop with no dispatch in flight — so widening its predicate closes this residual
without opening a third trigger site. **Cost, stated plainly**: convergence for a deploy-pending
refusal is deferred by one cycle (the checkpoint redeploys this cycle; the FOLLOWING cycle's
postflight retry then succeeds) rather than resolved within the same postflight. This is the
argued, deliberate trade this residual's closure makes — strictly preferable to an unserialized
redeploy racing a live batch, which would be a worse defect than the one being fixed. An
end-to-end scripted transcript tracing this exact one-cycle deferral (refusal → checkpoint fires
on the following cycle → retry succeeds → no fresh dispatch against an already-complete plan) is
preserved as a durable artifact alongside the change that closed this residual.

**Explicitly re-considered and re-confirmed split-out** while this same subsection's own
confirmation/attribution filters and Gate depth statement were added above: that work changed the
checkpoint's *verdict* logic (which candidate new findings may defer a batch, and how the
fast/full depth disagreement is reported) — a disjoint mechanism from what D6 was, which concerned
the checkpoint's *trigger* predicate (which cycles fire the checkpoint at all) and the
`deployed_critical_paths` idempotence backing store that predicate depends on. No edit was shared
between the two.

**Commit-granularity residual**: like the Inter-Cycle Redeploy Checkpoint's own freshness signal,
this backstop's freshness comparison is commit-granular, not per-file — an uncommitted
source-store edit at postflight time would make the gate report a false "fresh" (see
`context/patterns/regeneration-is-manual-only.md`'s "Detecting When You're Stale" section for the
same limitation stated for `check-deploy-freshness.sh`). The Commit-Per-Green-Substep Mandate
(`.claude/rules/git-workflow.md`) makes the uncommitted-at-postflight case rare in practice, and
`scripts/verify-deploy.sh` remains the deep, per-file companion for anyone who needs to check
beyond commit granularity.

**D6's original closure did not account for the identical-dispatch guard — a second residual,
now also closed**: the two changes that closed D6 above make the checkpoint retry a deploy-pending
task on the FOLLOWING cycle, but say nothing about what that following cycle's own dispatch
derivation does with a task whose inputs have not changed. A deploy-blocked task NECESSARILY
re-derives a dispatch byte-identical to the one the exit-6 refusal already consumed — that is the
deterministic signature of its own deploy-gated situation, not evidence of non-convergence — yet
`orchestrate-cycle-plan.sh`'s identical-dispatch convergence guard (the Fix 2 hashing block and
its `_idh_streak -ge 2` halt, documented in this file's own identical-dispatch coverage) reads
that re-derivation as churn and halts the task for the rest of the run. Two individually-correct
mechanisms — this gate's exit-6 refusal and the identical-dispatch guard — composed into a trap:
a task the gate refused could go on to be halted by the guard for being finished. Both mechanisms
stay exactly as strict as before; the composition is what needed a structural fix, not either
mechanism in isolation.

*Primary fix — a post-deploy reconcile pass inside the checkpoint itself*: `orchestrate-cycle-plan.sh`
now runs `reconcile-task-status.sh` — the same tool an operator previously had to run by hand
against a stranded deploy-pending task, and which already makes the correct promotion decision —
directly inside the Inter-Cycle Redeploy Checkpoint's own already-serialized window, immediately
after the checkpoint's deploy is confirmed to have landed and BEFORE the cycle's own status
refresh and dispatch derivation run. It fires on exactly the checkpoint's three clean-success
branches (a verify-deploy.sh-clean landing; a landing where every post-redeploy finding predates
the redeploy; a landing where every candidate new finding was confirmed flaky or unrelated to the
batch) and deliberately never on a failed-to-land deploy or on a confirmed, attributable blocking
finding — reconciling a task whose extension is not actually fresh yet would be reconciling on
faith, not evidence. This is the reason the checkpoint's own DEPLOY-PENDING message (below) can
now truthfully say convergence is automatic: by the time the cycle's status refresh reads
`current_statuses[$t]`, a deploy-unblocked task has already been promoted to `completed` by this
reconcile pass, so no second `implement` dispatch is ever derived for it at all — not merely a
dispatch that would have been halted.

*Backstop — a streak-freeze in the identical-dispatch guard*: for the residual paths the reconcile
pass cannot conclude (the deploy itself did not land; a confirmed, attributable finding blocks it;
`reconcile-task-status.sh`'s own phase-accounting backstop refuses the promotion), the guard's Fix
2 hashing block reads the SAME task's own `deploy_pending` flag directly from its
`.return-meta.json` — using the identical `lookup_project` / `task_lookup_dir` resolution the
checkpoint's own `deploy_pending_any` scan already uses — and, when that flag is true and the
dispatch hash matches the previous cycle's for the same phase, leaves `identical_dispatch_streak`
at its current persisted value instead of incrementing it. This is a **freeze, never a
suppression**: the halt threshold itself is completely unmodified, so a task that was never
deploy-pending, or a task whose marker has since been cleared, is held to exactly the same
two-strikes rule as before. The freeze is also scoped to the task's OWN marker, never the
checkpoint's batch-wide `deploy_pending_any` — reading the batch-wide signal instead would let one
sibling's deploy-pending state mask a genuinely churning task's own repeat, which is precisely the
kind of guard-weakening this closure must not introduce.

*Marker lifecycle — why an uncleared marker would have quietly retired the guard*: `skill-base.sh`'s
`skill_postflight_update` sets `deploy_pending` / `deploy_pending_reason` on a refused task's own
`.return-meta.json` when the completion-deploy gate refuses with exit 6. Before this closure,
nothing ever cleared it. `update-task-status.sh` now clears both keys at the single chokepoint
both callers that can ever complete an implement postflight already share — the ordinary
`skill_postflight_update` path and `reconcile-task-status.sh`'s own direct
`postflight … implement` call — immediately once that exact transition's completion write
succeeds, and never on a refusal (a refusal must not clear the record of itself). Without this,
the streak-freeze above would stay permanently armed for any task that was EVER deploy-pending,
even long after its extension became fresh again, silently retiring the identical-dispatch guard
for that task for the rest of its life — a strictly worse outcome than the composition defect this
closure fixes.

*The corrected message*: the checkpoint's own DEPLOY-PENDING notice (emitted from
`orchestrate-cycle-postflight.sh`'s `postflight_rc -eq 6` branch) no longer asserts an
unconditional "no manual action needed" — that assurance did not hold in either incident that
prompted this closure. It now names the two-outcome structure this section documents: the next
cycle's checkpoint deploys and then automatically reconciles the task's status, with manual
action needed only on the residual paths above, where the checkpoint's own named WARNING states
the remedy.

### A Pre-Postflight-Sweep Deploy Trigger: Evaluated, Intentionally Not Built

A proposal to fire the redeploy once per batch, immediately after Move 2's dispatches return and
before Move 3's per-task postflight sweep begins (rather than waiting for the following cycle's
Inter-Cycle Redeploy Checkpoint), was evaluated and deliberately left unimplemented.

**(a) The concurrency objection narrows at that exact boundary.** The Concurrency Posture
paragraph above states the objection as "a sibling task's own still-in-flight dispatch" racing
the fail-open deploy-lock mutex. That phrasing does not describe a hazard at the Move 2/Move 3
boundary itself: Move 3 runs only after every Move 2 Agent call has already returned — the same
cycle-synchronicity argument this document's own Direction-3 discussion already establishes for
the Inter-Cycle Redeploy Checkpoint's position at the start of the following cycle. The hazard
that survives at this boundary is a different one — a separate, concurrently-running
orchestration session racing the same mutex — and that hazard already exists, at the same
degree, at both of today's two sanctioned trigger sites. A once-per-batch pre-sweep deploy would
not add a new category of risk; it would carry the same cross-session risk the existing sites
already accept.

**(b) The structural cost.** Adding this trigger would make its call site a third genuine caller
of the deploy/regeneration script — a caller `scripts/tests/test-lint-deploy-caller-wrap.sh`
mechanically asserts does not exist today, and would have to be deliberately widened to admit.
It would also require re-threading (never duplicating) the existing baseline-relative branches,
confirmation/attribution filters, idempotence guard, and durable ledger onto the new call site,
plus re-verifying the same self-overwrite-hazard wrap discipline the two existing sites already
carry.

**(c) The bounded cost being removed.** The deploy/verify pass is paid once regardless of which
boundary triggers it, and the post-deploy reconcile pass already promotes a deploy-pending task
to completed before the following cycle's own dispatch derivation runs, so nothing is ever
re-implemented or re-dispatched. What a pre-sweep trigger would remove is one additional, largely
empty cycle round trip — not a repeated deploy, verify, or implementation pass.

**(d) The verdict.** A pre-postflight-sweep deploy trigger is judged *safe* at the Move 2/Move 3
boundary. It is left unimplemented on **cost/benefit** grounds: a third mechanically-audited
caller and its attendant re-threading cost more, structurally, than the bounded, already
self-resolving cost it would remove. A later pass re-examining this question should re-derive
this reasoning rather than re-propose the trigger without it.

**Amended 2026-11-11 — re-adjudicated against a measured whole-cycle gate cost, REAFFIRMED.**
Grounds (a) and (b) were re-derived against the tree at amendment time and found unchanged:
Move 2 still issues every dispatch in one message and Move 3 still runs only after all of them
return; `test-lint-deploy-caller-wrap.sh` still asserts exactly two genuine `deploy-headless.sh`
callers, and the baseline-relative branches, confirmation/attribution filters,
`deployed_critical_paths` idempotence guard, and durable `deploy_ledger_decide` ledger ground (b)
names are all still present and still specific to `orchestrate-cycle-plan.sh`'s call site —
`command-gate-out.sh` carries no durable ledger at all, so a third call site would need the full
stack, not a subset. Ground (c) was re-priced against the full
`"stale deploy or source-store boundary"` class across this repository's `issues.jsonl` corpus
(every `specs/**/issues.jsonl`, active and archived): 68 of 397 completed `meta` tasks (~17.1%)
have triggered this exact gate at least once. Of 62 measurable paused-to-reconciled deltas
(paired by commit message and the commit body's `Session:` trailer across `git log --all`), 60
resolved within the SAME `/orchestrate` session at a median of 334s (mean 470s, range
105s-4,136s) — direct support for "largely empty cycle round trip." The remaining 2 deltas
(28,387s and 287,534s) are cross-session resume gaps between separate `/orchestrate`
invocations, not cycle-boundary delays within one running session; a Move 2/Move 3 trigger could
not have closed either, yet they account for roughly 92% of the total measured deferral time in
this corpus. The verdict stands: the addressable cost this proposal would remove is real but
modest (median ~5.6 minutes, ~17% of meta tasks), the structural cost of a third caller is
unchanged, and the dominant share of historically-measured deferral time is a cross-session gap
orthogonal to this proposal entirely.

## Absent file_scope Hazard: The Split Admission Posture

An undeclared `file_scope` (missing key, literal `null`, or empty array) was indistinguishable
from a scope that provably collides with nothing: the admission predicate's absent-scope branch
short-circuited to a bare admit before the collision scan ever ran, and when the absent scope
was the OTHER side of a comparison, the symmetric overlap predicate against `[]` always returned
no match. Two live incidents showed this was never a detected non-collision — the guard was
simply never consulted, because an absent scope gave it nothing to compare:

- **Cross-session** (repository BimodalLogic, `/orchestrate 544,545`): dispatched a two-task
  batch where neither task declared a `file_scope`. A separate, concurrent `/orchestrate` session
  held a broad scope (`FormalSystem/`, `Tests/`, `docs/`, `typst/`, `README.md`) overlapping the
  naming domain one of the two dispatched tasks was mid-rename on. Nothing caught the conflicting
  concurrent edit.
- **In-batch** (repository Logos/Verification, `/orchestrate 66,70,72,76,77,81,84,85`): an 8-task
  batch, every task created without a `file_scope`, reached the implement phase with a dry-run
  admission report showing all 8 admitted, 0 deferred — i.e. it would have run 8 implementers
  concurrently in ONE working tree. Operator inspection of the plans found heavy real overlap: a
  shared script edited by 3 tasks (one a 9-phase refactor of it), a CI workflow job edited by one
  task while deleted by another, a shared doc edited by 4 tasks, and 4 tasks running the full
  local verification gate (which regenerates a committed certificate) over a tree other agents
  were mid-edit on.

### The Split Ruling

The posture is SPLIT by scope kind, decided by measurement rather than preference — this is the
same two-condition Blocking vs. Advisory criterion above, applied to each comparison direction
separately rather than to the guardrail as a whole:

- **`cross_batch`** (the comparison task is NOT one of this invocation's candidates): stays
  **ADVISORY**, via the additive `absent_scope_advisory` verdict field — never blocks admission
  on absence alone. The tradeoff: treating absence as a defer reason closes the silent-passage
  hole above, but risks blocking legitimate work on legacy tasks that predate any `file_scope`
  discipline. A live coverage measurement (`validate-state.sh --strict` Check 10's own
  `missing_key`/`null_value` finding count against non-terminal, plan-bearing tasks, measured
  2026-09-29) found the backfill mitigation this ruling was gated behind has NOT landed
  uniformly: this repository 27/28 (96%), a second deployment repository 32/33 (97%), but the
  THIRD deployment repository where the cross-session incident above was observed live only
  18/43 (42%) covered, with 24 of the 25 gaps being plan-less tasks that `backfill-file-scope.sh`
  correctly, by design, leaves absent. Tightening cross-batch absence to blocking today would
  silently stall legitimate legacy work in exactly the kind of repository the incident came from.

  **Promotion criterion** (recorded now; not performed by this version — mirrors this
  repository's own Verification Tier rollout precedent, "a missing field emits a warning, not an
  error ... promote the warning to an error once no non-terminal plan under `specs/` lacks the
  field"): promote cross-batch absence from `absent_scope_advisory` to the same blocking
  `absent_file_scope` defer the in-batch case already uses, once `validate-state.sh --strict`
  reports ZERO Check 10 `missing_key`/`null_value` findings across every repository this system
  deploys into. Re-derive that coverage measurement before ever flipping this ruling — do not
  promote on elapsed time or a single repository's local coverage alone.

- **`in_batch`** (the comparison task IS one of this invocation's candidates): is **BLOCKING**,
  via the `absent_file_scope` `defer_reason` (see the Gate Catalogue above for its ordering-
  constraint convergence and override-semantics rationale). In-batch absence is EXEMPT from the
  coverage reasoning above entirely — it only ever concerns candidates being CO-DISPATCHED THIS
  CYCLE, so legacy-backlog coverage elsewhere in `state.json` is irrelevant to it. The
  cost/benefit is inverted from the cross-batch case: the cost of wrongly serializing an
  in-batch absent-scope candidate is one extra cycle (identical in shape to the `self_modifying`
  tie-breaker's own cost), while the cost of wrongly admitting all of them was, measured live in
  the in-batch incident above, concurrent edits to a shared script plus concurrent
  certificate-regenerating gate runs across eight co-dispatched candidates with zero
  collision-guard coverage.

A research or plan dispatch is exempt from the `in_batch` blocking rule unconditionally (the same
`--phase-map` phase-aware gate the self-modification dimension already uses): it touches only the
task's own `reports/`/`plans/` subtree, never orchestrator machinery or the files a declared
`file_scope` would otherwise name, so deferring it merely because its undeclared IMPLEMENTATION
footprint happens to match a sibling's would be a pure false positive.

### Closing the Cross-Session Self-Modification Blindness (additive, no-bump sibling)

The cross-session incident above surfaced a second, independent gap: a self-modifying candidate
dispatched SOLO carried no cross-session collision result at all, even with all metadata
correctly populated — the self-modification short-circuit inside `orchestrate-batch-admit.sh`
bypasses the collision scan AND the session-registry pass unconditionally, by design (see
"Self-Modification Hazard" above), so a live foreign session's overlapping covered scope was
never visible on the verdict. The fix is additive, not a precedence change: a self-modifying
ADMIT verdict (solo, phase-exempt, or the tie-break winner) now also runs the session-registry
contention check and, on a hit, carries a `cross_session_hazard` field naming the foreign
session, the task it covers, and the overlapping path — without ever changing the admit decision
itself. The `self_modifying` DEFER branch is deliberately untouched: it already carries its own
reason and remedy, and attaching a second hazard there would wrongly suggest the defer was
caused by the session overlap rather than the tie-breaker. See
`docs/architecture/batch-admit-schema.md`'s Field Definitions and Version History for the full
field contract.

See `docs/architecture/batch-admit-schema.md` for the complete verdict schema (`v7`), the
`absent_scope_advisory`/`cross_session_hazard` field contracts, and the full Version History
entry this ruling landed under.

## Whole-Tree Regeneration Hazard: The Sixth Admission Dimension

Every admission layer and dimension above detects a hazard by intersecting DECLARED `file_scope`
sets. None of them can express a hazard that is never written in any declared path at all: a
plan phase that invokes **whole-tree regeneration** (the deploy script, or the extension
picker's reload/regenerate entries) regenerates the ENTIRE deployed `.claude/` tree
unconditionally from current filesystem state, regardless of what `file_scope` either task
declared.

**The live incident.** Two co-dispatched tasks had STRICTLY DISJOINT `file_scope` — which is
precisely why the batch-admission layer co-dispatched them into the same wave — yet both plans
ended in a redeploy phase. No scope intersection could ever express this hazard: the whole-tree
claim was not written in either task's `file_scope` at all, and the self-modification dimension
(the nearest relative) does not cover it either, since it keys on the candidate's OWN declared
`file_scope` naming a path on the fixed declared critical-path list — it still cannot see a claim
that appears only in a plan's phase content. Observed consequences in that run: one task's
redeploy phase had to self-block at phase entry (caught only by reading `git status`, with no
gate, no warning, and nothing in its plan predicting it, to avoid sweeping the sibling's live
uncommitted edits into the deployed tree); an earlier phase's gate run failed doc-lint on files
outside its own declared scope, caused by the sibling's already-committed-but-not-yet-redeployed
work; and the self-blocked task landed `[PARTIAL]`, which in turn kept a THIRD sibling task
deferred behind it for the rest of the run.

**The rejected zero-code alternative.** The obvious reuse — declare a real wide path (e.g.
`agent-system/`) in the redeploy phase's `Files to modify` and let the EXISTING
`file_scope_collision` branch catch it, with zero new gate code — was evaluated and rejected on
three verified grounds:

1. **No phase exemption exists on the collision scan.** `orchestrate-batch-admit.sh` reads
   `$phase_group` in exactly two places (the `self_modifying` and `absent_file_scope` branches);
   the collision branch never reads it. A real-path sentinel declared this way would defer a
   task's **research and plan** dispatches too, which never redeploy — precisely the false
   positive the two existing phase-aware branches exist to avoid.
2. **A real wide path is the archetype of an existing lint finding.** `validate-state.sh` Check 8
   flags a trailing-slash whole-directory-root `file_scope` entry overlapping at least
   `FILE_SCOPE_COARSE_MIN_OVERLAP` other non-terminal tasks as a declaration-quality defect.
   Adopting a real wide path as the convention would mass-produce the finding that check exists
   to surface.
3. **A real wide path silently loosens the Containment consumer.** `path_covered_by_scope()`
   (consumed by `git-snapshot.sh`) would treat every path under the wide root as in-scope for a
   sentinel-carrying task, maximally weakening the snapshot/commit scope guardrail — a cost the
   zero-code alternative does not weigh at all.

**The chosen mechanism: a reserved, slashless sentinel.** A plan phase that invokes whole-tree
regeneration declares the reserved token `` `__WHOLE_TREE__` `` as its own entry in that phase's
`Files to modify` block, harvested into `file_scope` by the EXISTING `plan-file-scope-harvest.sh`
pipeline with ZERO parser change (that script is already path-shape-agnostic). The sentinel is
deliberately slashless, which makes it structurally INERT against any REAL path in both
consumers of `file_scope` that compare declared paths against each other: the Overlap predicate
(`scopes_overlap_first`) finds no exact match and no directory-prefix relation against a real
path, and the Containment predicate (`path_covered_by_scope`) never treats any real path as
falling under it. See `context/patterns/file-footprint-overlap.md`'s reserved-sentinel note for
the full inertness argument. Two DIFFERENT plans each declaring this same literal token DO
produce an ordinary exact match against EACH OTHER under `scopes_overlap_first` — that is not a
false positive, it is the exact detection signal `orchestrate-batch-admit.sh`'s `whole_tree_claim`
defer_reason reads to recognize a same-claim pair (see `docs/architecture/batch-admit-schema.md`'s
"NEW in v7" precedence paragraph for how this is reached by relabeling the collision scan's own
result in place, rather than a separately-evaluated trailing dimension). A research or plan
dispatch is exempt from the `in_batch` blocking rule unconditionally, same `--phase-map`
rationale as the self-modification and absent-scope dimensions: it never itself regenerates the
deployed tree.

**Migration story: the sentinel is inert on the pre-fix gate.** A plan may adopt this convention
before the admission dimension that reads it ships, with no behavior change — a slashless token
overlaps no real path and covers nothing under either predicate, so declaring it early is a
no-op until the gate lands. A plan written before the convention existed simply declares
nothing and falls back to the pre-existing fail-open `specs/.deploy-lock/` mutex in
`deploy-headless.sh` as the last-resort backstop. No backfill migration is required.

**Explicit non-goal: this does NOT close the stale-deploy READ hazard.** Serializing two
whole-tree-claiming tasks' dispatch removes the wasted wave and the self-block this incident
produced, but it does NOT close the separate hazard observed in the SAME incident: a gate run
failing doc-lint on files outside its own declared scope because the deployed tree lags a
sibling's already-committed-but-not-yet-redeployed source edits. That is a STALE-DEPLOY READ
hazard, not a concurrent-write hazard, and admission-time serialization cannot see it — the
deployed tree is already stale by the time either task's gate run reads it, regardless of
dispatch order. It is already covered, at a one-cycle cost, by the existing inter-cycle redeploy
checkpoint (see "The Inter-Cycle Redeploy Checkpoint" above) and the postflight completion-deploy
gate (see "The Postflight Completion-Deploy Gate" above) — the archived evidence for this
incident shows the checkpoint did catch and correct it. Promoting `deploy-headless.sh`'s
fail-open `specs/.deploy-lock/` mutex to blocking is a separable decision, deliberately left
exactly as it is (the last-resort backstop for a plan written before this convention exists);
its cost/benefit should be measured after this admission-time fix has had time to land, not
bundled into it.

**Progress-aware fold order reverses this section's own measured direction when exactly one
candidate is in flight (NEW in v8).** The `whole_tree_claim` defer reuses `$hit` — the SAME
in-batch overlap lookup the plain `file_scope_collision` branch computes — verbatim, so it
inherits the fold-order change documented in the Gate Catalogue's `in_batch` row above without
any separate code of its own. Measured directly: two in-batch candidates each declaring
`__WHOLE_TREE__` plus disjoint real paths, where the higher-numbered one is in flight
(`implementing`) and the lower-numbered one is not, now admit the IN-FLIGHT candidate and defer
the other against it — the reverse of the plain-ascending direction this section's own
"two co-dispatched tasks" incident narrative describes, which applies only when neither (or
both) candidate is in flight. `scripts/tests/test-orchestrate-batch-admit.sh`'s
`PROGRESS-AWARE-f` case pins this exact direction.

## Shared-Record Territory Class

Goal (b) of the rolling-dispatch-and-shared-record-scope decision: a declared, hand-maintained
list of append-only shared-record paths — files every task appends to rather than replaces, such
as a diagnostics result file or a `history.jsonl`-shaped record — whose `in_batch` `file_scope`
overlap is admitted with a loud advisory instead of deferred.

**What qualifies a path.** A path belongs on this list only if writes to it are genuinely
append-only and safe under concurrent writers — the commit-time V5 first-claim lease in
`git-commit-scoped.sh` already serializes the actual append for any positive pathspec two or more
co-dispatched tasks declare, so an admission-time defer on such a path was never protecting
anything the commit-time mechanism does not already protect. A path that is NOT genuinely
append-only-safe (one task's write can clobber another's) must never be added: the admission-time
defer this class removes is the only protection such a path would otherwise have.

**Hand-maintained, never inferred.** `context/reference/shared-record-paths.json` adopts
`orchestrator-critical-paths.json`'s own `$schema`/`scope_roots`/entries shape and its
loud-degradation-on-absence-or-unparseability posture (an absent or broken file degrades to an
empty list with a named `WARNING`, never a silent empty) — but its `scope_roots` value correctly
differs: every entry is a repo-root-relative singleton with exactly one physical copy, never
triplicated across the three deploy-mirror roots the critical-paths list exists to express, so
`scope_roots` is `[""]` (a no-op prefix) rather than the three-root list. The list stays short and
reviewed by deliberate edit only, exactly like its critical-paths sibling — never auto-populated
or inferred from observed file-write patterns.

**Filter-before-compare, not branch-after-the-hit.** `scripts/lib/file-scope-overlap.sh`'s
`shared_record_filter(scope; $shared)` removes every declared shared-record path from a scope
BEFORE `scopes_overlap_first_preferring_concrete` ever runs, in `orchestrate-batch-admit.sh`'s
collision scan — never branched on after a hit is found. This makes "a shared-record path does
not count as a collision" exactly true, while a real-path collision in the SAME pair is still
fully detectable: a pair overlapping on BOTH a declared shared-record path AND a real path still
defers on the real path, because the real path survives the filter on both sides. The reserved
`__WHOLE_TREE__` sentinel is NEVER filtered — it is not a shared record, and its own admission
dimension (see "Whole-Tree Regeneration Hazard" above) stays completely untouched by this filter.

**The advisory.** `shared_record_admission_advisory` (`{shared_paths, colliding_task_number,
collision_scope, reason}`) is merged into every verdict the branch returns — admit or defer
alike — following `dirty_scope_advisory`/`idle_overlap_advisory`'s own additive, never-silent
convention: a shared-record-confined overlap is never silently admitted, and a real-path
collision that also happens to touch a shared-record path still names the shared path(s) in its
`reason` even though it defers for the real-path reason instead. This is an ADDITIVE, no-bump
sibling to the `orchestrate-batch-admit-v7` schema — see `docs/architecture/batch-admit-schema.md`'s
Version History for the full field contract and consumer-impact statement.

**Interaction with the "Default move on an unordered overlap" and the unordered-overlap
rendering guidance below: half of each is now mechanized.** Both of those sections (see
"Default move on an unordered overlap" above and "Rendering an unordered territory overlap in a
batch plan" above) prescribe what a human or roadmap author should do by hand when two tasks'
`file_scope` entries overlap with no ordering between them. For the `in_batch` case specifically,
that prescription is now partly mechanized by two admission-time behaviors: a
shared-record-confined overlap is handled by THIS class (admitted, advisory only, no manual
action needed at all), and an unordered REAL-path `in_batch` collision now auto-edges a durable
`dependencies[]` entry at the `file_scope_collision)` case arm in `orchestrate-cycle-plan.sh`'s
defer loop (goal (c) of the same decision; see the auto-serialization-edge mechanism documented
alongside it) rather than requiring a hand-added edge. What remains manual: the `cross_batch`
case (an overlap against a task outside this invocation's own candidate set is never auto-edged,
since the two tasks may not even be scheduled in the same batch-authoring pass), and any ordering
an author wants for reasons OTHER than file overlap (a genuine sequencing preference the
mechanized checks have no way to infer).

## Rolling Dispatch (Move 2/3)

Goal (a) of the rolling-dispatch-and-shared-record-scope decision: a returning dispatch's
postflight runs, and newly eligible work is re-admitted and dispatched, without waiting on every
sibling Agent call from the same cycle to return first. Full mechanics:
`docs/architecture/orchestrate-state-machine.md`'s "Rolling Dispatch in Move 2/3" section — this
is a pointer, not a second copy, matching this document's own practice of not restating mechanics
`orchestrate-state-machine.md` already owns.

**What the cycle barrier was.** Before this mechanism, every dispatch in a cycle waited behind
the SLOWEST sibling before any postflight ran at all, and — more consequentially — before any
task newly eligible because a FAST sibling already finished could be admitted and dispatched.
The per-run cycle budget (`MAX_CYCLES_MT`) is spent on waves, not wall-clock time, but a wave that
waits out its slowest member before starting the next one still wastes real time a rolling model
would have used productively.

**What the drain loop changes.** Move 2 now passes `run_in_background: true` and a deterministic
`name` to each dispatch's Agent call; Move 3's entry condition changes from "after ALL Agent
calls complete" to "on EACH completion, not after all of them" — running that one row's
postflight, re-deriving eligibility, and dispatching any newly-eligible task via a second,
narrower `orchestrate-cycle-plan.sh` call before returning to wait for the next completion.

**The contention-manifest union rule.** The narrower re-admit call carries a new
`--in-flight-tasks <csv>` flag naming every still-in-flight sibling from the ORIGINAL wave; this
is unioned into that call's own `build_contended_manifest` invocation so the V5 contention
manifest still protects every still-in-flight sibling's declared path, not only the narrower
call's own newly re-admitted subset — `build_contended_manifest`'s own `< 2` branch would
otherwise strip the manifest (and the V5 lease protection it backs) the moment any one re-admit
call's own newly-admitted subset drops below two tasks, even while two or more ORIGINAL-wave
siblings remain genuinely in flight.

**The degrade-to-barrier behavior.** If the harness rejects or drops `run_in_background`/`name`,
every Agent call from Move 2 already resolved synchronously by the time Move 2's own message
completed, so the drain loop's own entry condition never fires more than once — it reduces to
today's barrier with no further action, silently and safely by construction. See
`context/patterns/background-agent-dispatch.md` for the directly-observed finding motivating
this runtime self-probe design (a dispatched subagent's own Agent tool schema has no
`run_in_background` parameter and states `name` is unavailable in that context) and for what
would actually confirm the top-level session's own capability.

## Admission-Time vs. Mid-Flight: A Knowability Test

The boundary between admission-control checks and mid-flight checks is a **knowability** test,
not a cost test: a problem belongs to admission control if and only if the fact needed to detect
it already exists on disk before any agent is invoked. It belongs to mid-flight detection if and
only if that fact does not exist until an agent has acted.

**Admission-time (fact already on disk before dispatch)**:

- File-scope collision — the `file_scope` arrays of both tasks are already recorded.
- Held lock — the lock's existence and holder are already recorded.
- Unmet predecessor — the dependency edge and the predecessor's terminal status are already
  recorded.
- Stale handoff — the handoff file's mtime is already on disk.

**Mid-flight (fact does not exist until an agent has acted)**:

- Premature completion claims — whether phase headings actually flipped to complete cannot be
  known until the dispatched agent has run and its output can be compared against its self-report.
- Churn — a trend across two or more cycles is only observable after those cycles have occurred.
- Drift — the same: an inspection of what actually changed, only meaningful after the change has
  happened.

Each admission-time example is disambiguated by naming the specific on-disk fact that makes it
knowable before dispatch; each mid-flight example is disambiguated by naming the fact that does
not exist until an agent has acted.

## Batch-Size Scaling: Scope of Deferral, Not Existence of the Check

Batch size changes the **scope of what gets deferred**, never the **existence** of a blocking
check. The runtime wave/cycle-split check and the lock-acquisition refusal both already implement
this correctly: on conflict, only the one lower-priority colliding task is deferred, not the
whole batch. The consequence is explicit: a batch of eight never pays more than one deferred task
for any single conflict, so the existence of a check is orthogonal to how large the batch is
allowed to grow.

**Evidence-gating is not batch-size-gating, and does not conflict with this section**: the
`cross_batch` narrowing in `orchestrate-batch-admit-v5` (see the Classification Table above and
`docs/architecture/batch-admit-schema.md`'s Version History) changes disposition based on whether
the COLLIDING TASK carries execution evidence, never based on how many candidates are in the
current invocation. The check still runs, at full comparison-set scope, for a batch of one exactly
as for a batch of fifty; what changed is which of its outcomes (block vs. advise) a given
colliding task's status produces. This is the opposite of the rejected pattern below (indexing
check strictness to batch size) — it indexes disposition to a per-collision structural fact
(is the other side of this collision provably not running?), which is itself computable from
on-disk state and does not vary with batch size at all.

## Rejected Approaches

**Relaxing a blocking check to advisory as batch size grows** (equivalently, indexing check
strictness to batch size) is rejected, not merely discouraged. The reasoning: this imports the
approval-fatigue / rubber-stamping failure mode — documented for *human* reviewers operating
under volume — into *machine* admission control, where it does not apply. A machine overlap check
does not become harder to run, or less necessary, as concurrency rises; if anything the opposite.
Batching and summarization are the right answer for the human-facing review of a batch's
consolidated outcome (see Divergence from External Practice below); they are the wrong answer for
whether two tasks may safely run concurrently, which is a deterministic, per-pair, machine-checked
question independent of batch size. This is named here explicitly so a later, less-grounded pass
cannot rediscover it and adopt it as a tunable.

**Auto-degrading a zero-dispatch batch into N sequential solo invocations** (Scope D) is rejected
in favor of PRINT-ONLY. Three-part justification:

(a) Each solo run pays its own full research/plan/implement dispatch cost. Silently converting one
zero-dispatch batch invocation into N solo invocations multiplies that cost without the caller's
consent.

(b) This system has zero synchronous confirmation gates by design (see Divergence from External
Practice below) — there is no point mid-run to obtain that consent. The absence of a confirmation
gate is a reason to take the SMALLER action (print the sequence) here, not licence to take the
bigger one (auto-execute it).

(c) Auto-degrading inverts defer-not-fail's own proportionality logic. Defer-not-fail exists to
make the system's response to a transient scheduling conflict SMALLER than the conflict — a
deferred task, not a failed one. Auto-executing N solo runs in response to a batch where nothing
was admitted is a larger response than the conflict warrants, the opposite direction from what
defer-not-fail is for.

The report therefore prints the dependency-ordered solo re-run sequence; the human runs it.

**Converting `commands/orchestrate.md`'s former Kahn's-algorithm pseudocode into an executable
script** was rejected while the pseudocode still existed (recorded alongside the
file_scope_collision two-pass work above, since both were weighed together while adding plain
multi-task resequencing); the pseudocode has since been deleted outright rather than converted,
so this rejection is history, not a live constraint. `skill-orchestrate/SKILL.md` Move 1 (the admission predicate) is now the sole implementation of wave/cycle sequencing, re-deriving eligibility fresh every
cycle rather than consuming any pre-computed wave schedule.

**Adding `file_scope` overlap as a pre-computed `in_degree`/wave-assignment input** (rather than
a purely reactive, dispatch-time defer) is likewise rejected. Cost of adding: it duplicates, in a
pre-computed graph, a decision the executing gate (`orchestrate-batch-admit.sh` /
`task-lock.sh`'s cross-task scan) already re-derives fresh at admission/acquire time every
cycle — creating two independent sources of truth for the same fact that can drift out of sync
with each other (the pre-computed graph could go stale between when it was built and when a
later cycle's live state has since changed). Cost of NOT adding: overlap remains a reactive,
dispatch-time defer rather than a pre-dispatch ordering signal, so a colliding pair is only
discovered at the moment dispatch is attempted, not earlier during wave planning. Both costs are
accepted; the duplication risk of the "adding" cost was judged worse than the reactive-only
discovery timing of the "not adding" cost.

## Defer-Not-Fail: The Standing Default

Deferral is the standing default response to every admission-time conflict, not just the two
already implemented (wave/cycle-split deferral of the lower-priority task, and lock-acquisition
refusal). It generalizes to the two scan-scope gaps this document also flags as non-negotiables
below: a collision with a non-terminal, currently-unlocked task outside the batch, and a declared
dependency whose target lies outside the batch. Both should be deferred, never hard-failed.

The rationale: admission conflicts are transient by construction — they clear once the colliding
or blocking task terminates — whereas this system's failed/blocked states require human
intervention to clear. Treating a transient scheduling conflict as a terminal failure is
disproportionate to the conflict.

### The Forward-Progress Invariant

A zero-dispatch batch — every validated candidate deferred, nothing admitted on any wave or
cycle of the invocation — is a consequence of defer-not-fail applied repeatedly across an entire
run, which is why this subsection follows that section rather than standing alone. Defer-not-fail
says any single conflict is deferred, never failed; it says nothing about what the invocation as a
whole must do when *every* candidate hits some conflict. This subsection names that whole-run
outcome and requires it to be legible, not merely correct.

**Canonical vocabulary, used verbatim at every site that renders or detects this outcome**:

- **Invariant name**: the **forward-progress invariant**.
- **Violation outcome name**: the **zero-dispatch outcome**.
- **Structured field name**: `forward_progress_violated` (boolean).
- **Observation ledger field name**: `defer_ledger`.
- **Human-facing banner**:
  `[ZERO DISPATCH - 0 of N validated candidates dispatched; forward-progress invariant violated]`.
- **Machine-readable marker**: `<!-- forward-progress violated=true dispatched=0 validated=N -->`.

**Statement, precise and cause-agnostic**: the invariant is violated when the validated-candidate
set is non-empty AND no task was dispatched on any cycle of the invocation. The operational test is
`mt_state_file.dispatch_start_ts == {}` at loop exit — that map is already written only at actual
dispatch (three call sites in the skill's Move 2), so detecting the invariant requires no new
dispatch-side bookkeeping. This is true regardless of which defer reason produced it —
`self_modifying`, `file_scope_collision` (`in_batch` or `cross_batch`), or a redeploy-checkpoint
deferral all count identically.

**Detection/rendering split, three loci, named explicitly**:

1. **Detection** — computed once, at the skill's Move 3, as the single source of truth over
   `mt_state_file`.
2. **Rendering (live path)** — the command's Step 5, the human-facing consolidated-output surface.
3. **Rendering (preview path)** — the `--dry-run` reporter, which renders the same vocabulary
   against its own static, single-pass admission analysis.

**Relationship to the existing convergence guard**: the `consecutive_no_dispatch_cycles` guard
compares the cycle's actually-emitted dispatch set (evaluated at each of the two terminal emit
sites, after every admission, acquire, build, identity, identical-dispatch, and H1 exclusion has
had its say), so it covers every zero-dispatch cause — a mutually-colliding self-modifying set
spinning to the cycle cap, an acquire-time lock conflict, a build failure, and the rest — not
only the self-modifying case. It counts only a call that emitted nothing at all: a call whose
only output is an `aux_dispatch[]` row is a remedy cycle (a blocker-research or plan-revision
row in motion) and a zero-dispatch call carrying `--in-flight-tasks` is a rolling re-admit call
with a sibling still running, and neither advances the idle tally. The remedy path is bounded
by its own tally, `remedy_cycles_since_dispatch`, so a remedy that never completes still ends
the run — with a message naming the remedy rows, not the lock and build causes. See
`docs/architecture/orchestrate-state-machine.md`'s "Loop-Owned Runtime State" for the four
classes and the bound. The forward-progress invariant is a separate, GENERAL
outcome-legibility requirement covering every cause, including `file_scope_collision` (both
scopes) and out-of-batch unmet predecessors. This is a legibility requirement layered on top of
the guard, not a widening of it: the invariant is detected independently, at loop exit, regardless
of whether the guard ever fired.

**Empirical finding**: the predecessor narrowing of the self-modification defer (recorded above
under "The Same-Cycle Narrowing and Its Hazard Accounting") did not shrink this requirement. The
remaining zero-dispatch cases are demonstrated true positives of a correctly-working gate, not
artifacts of an over-broad prior rule — the mechanism class is several independent
self-modifying candidates sharing one cycle with no dependency edge to serialize them, which the
same-cycle narrowing neither creates nor removes.

**Exit/status contract (Scope C), confirmed, not changed**: a zero-dispatch invocation does not
mutate `specs/state.json`, does not add any task to `failed_tasks`, and does not mark any task
failed or blocked. This is the standing defer-not-fail default applied to the whole-run outcome,
unchanged by naming it. A no-dispatch cycle DOES still consume a cycle — `cycle_count` increments
unconditionally at Move 1 (the cycle-count increment), after dispatch — and that too is unchanged.

**PRINT-ONLY, not auto-degrade (Scope D)** — see the new `## Rejected Approaches` entry below for
the full justification; this subsection states only the vocabulary, that section states the
reasoning.

## Non-Negotiables

These five hold at any batch size and are never relaxed for throughput:

1. **Never promote to completed on a bare self-reported implementation status.** An outcome check
   on actual plan/artifact marker state (the handoff schema's `plan_markers_verified` field or
   equivalent) must gate it. Self-report is supplementary evidence only, never sufficient evidence
   on its own.
2. **Never narrow file-footprint or lock overlap scanning to the current invocation's task set as
   the only scope.** The scan must also reach non-terminal, currently-unlocked tasks outside the
   batch. Correctness of concurrent-write detection does not become cheaper as concurrency
   increases — it becomes more necessary.
3. **Never silently drop a dependency edge because its target is out of batch.** At minimum, warn
   loudly and exclude the dependent task by default. **Status: the warn-loudly and
   distinguish-subcases clauses are now satisfied; the exclude-by-default clause remains as
   documented in the Open Design Fork below.** `scripts/orchestrate-predispatch-review.sh` runs
   before `commands/orchestrate.md`'s compact STAGE 0 multi-task block discards out-of-batch edges
   to build its intra-batch-only dependency graph, and classifies every raw `dependencies[]` entry on every
   candidate into one of five buckets — `intra_batch` (no finding), `out_of_batch_live`,
   `out_of_batch_terminal`, `archived_satisfied`, and `nonexistent` — warning loudly by task
   number and target for the `out_of_batch_live`, `out_of_batch_terminal`, and `nonexistent`
   subcases, including the terminal one (this Non-Negotiable draws no exception for a terminal
   target). `archived_satisfied` (a dependency that was completed and then archived by `/todo`,
   resolvable only via `specs/archive/state.json`, never `active_projects[]`) is reported at
   informational volume instead — it is satisfied, not a hazard, so it does not warrant the same
   loud treatment as a dangling or out-of-batch-live edge. This is a REVIEW stage only: it never
   excludes on its own account. It does not newly exclude an `out_of_batch_live` or `nonexistent`
   predecessor from live dispatch either — `dependency_graph` (built by `commands/orchestrate.md`'s
   compact STAGE 0 multi-task block) is intra-batch-only, so an out-of-batch edge is simply absent
   from it, and `skills/skill-orchestrate/SKILL.md` Move 1's eligibility check sees no
   predecessor to wait on. Closing that residual live-path exclusion gap is exactly the Open
   Design Fork question below, left unresolved by this warn-only stage on purpose.
4. **Never let human-facing batch approval substitute for or gate machine admission decisions.**
   Which tasks may run concurrently is a deterministic, per-pair, machine-checked question,
   independent of whether or how a human later reviews the batch's outcome.
5. **Never treat the batch-size cap as a correctness control.** It bounds human cognitive load
   over the consolidated output, not the soundness of per-pair admission checks. Raising it is
   safe only if the human-facing review strategy scales with it — the two are orthogonal
   questions and must be reasoned about separately.

## Divergence from External Practice

Stated plainly rather than smoothed over: the external human-in-the-loop literature this system's
design was checked against assumes a human is available to escalate to, synchronously, during a
run. This system assumes the opposite by design — autonomous orchestration has zero synchronous
confirmation gates between lifecycle phases. Escalation, when it happens, is a capped automated
fork sequence, and human review happens only after the fact, via the consolidated batch output and
the commit trail. No synchronous batch-approval gate exists here at all, and this document must
not be read as implying one does.

## Open Design Fork — RESOLVED

For an out-of-batch dependency (Non-Negotiable 3 above), whether the right response is to exclude
the dependent task from the batch, or to auto-expand the batch to include the predecessor, was
previously left unresolved here. **Resolution: exclude the dependent task by default; never
auto-expand the batch.** Both options were defer-not-fail-compatible; they differ in blast radius,
and this is why exclude wins:

- **Precedent**: two structurally identical situations elsewhere in this codebase already chose
  exclude-and-warn over auto-expansion — the now-retired `orchestrate-dry-run-report.sh`'s Step 6
  ("Out-of-batch unmet predecessors", a one-shot static report with no next cycle to defer to) and
  `orchestrate-batch-admit.sh`'s `collision_scope == "cross_batch"` handling (still live). A third,
  newly-diverging answer for the same shape of problem would be an unjustified inconsistency, not
  a considered design choice.
- **Blast radius**: auto-expanding the batch to pull in an out-of-batch predecessor would require
  that predecessor to pass the FULL admission check (self-modification, file_scope collision,
  lock contention, its own predecessors) before the expansion is safe to dispatch alongside —
  strictly more machinery layered onto a path that has had far less production exposure than the
  existing exclude-and-warn precedent.

This resolution is a recorded design decision, not (yet) a live-path behavior change: it applied
to `orchestrate-dry-run-report.sh`'s Step 6 exclusion before that script's retirement, and gives
future work a settled answer for closing the live-path gap described under Non-Negotiable 3 above
— the gap is UNCHANGED by that script's retirement: `orchestrate-cycle-plan.sh`'s live and
`--dry-run` paths alike defer an out-of-batch unmet predecessor to a later cycle exactly as the
rest of the eligibility model does (see Move 1 (the eligibility gate)'s port in that script), never a distinct
permanent exclusion — closing the gap remains future work.
`scripts/orchestrate-predispatch-review.sh` deliberately stays a
report-only REVIEW stage and does not itself implement this exclusion on the live dispatch path
(see that script's own header for the "never a fifth admission gate" framing). The fork is marked
resolved here so the reasoning survives for whichever future change implements the live-path
exclusion; the fork's text is not deleted.

**Accompanying bounded-scope note**: any future widening of the overlap scan (to close the
scan-scope gap in Non-Negotiable 2) should follow the existing bounded-scan precedent — compare
against a bounded set such as non-terminal tasks, never an unbounded scan of every task directory
— or it reintroduces the very cost problem this document exists to keep in check.

## Working-Tree and Build Isolation Posture

This section decides a question the sections above assume settled: when several dispatches run
concurrently against one repository, do they share one working tree and one build directory, or
does each get its own? **The verdict is blanket, not split: every dispatch — every phase, every
`task_type` — runs in the repository's single working tree, and no selection predicate routes any
dispatch to an isolated `git worktree`.** Concurrency safety rests entirely on declared
`file_scope`, `dependencies[]` edges, and the five contention inputs already in service. The three
failure modes below, and the scoring and measurements that follow them, remain valid as the
taxonomy and evidence that were used to reach this verdict — they are retained as history and
reference, not as a live selection rationale, and are not re-scored or re-derived here. Two
further hazard classes were observed later, after this verdict; they are recorded in their own
sibling subsection ("Two Later-Observed Hazard Classes," immediately below) rather than folded
into this retained-history taxonomy, so neither this heading nor its three-item count is made
false by the later finding.

### The Three Failure Modes

All three share one root cause — concurrent dispatch onto shared mutable resources — but each has
its own mechanism, and no single per-mechanism patch closes more than one of them.

- **Mode 1a — working-tree revert.** A reverting snapshot operation (default-mode
  `git stash push -u` with no pathspec) stashes away a sibling dispatch's uncommitted work while
  it is mid-edit. Nothing at any layer catches this unless the affected agent happens to notice
  and restore from the stash.
- **Mode 1b — cross-task commit bleed.** Two dispatches both hold uncommitted edits to one shared
  file. One dispatch commits that file by its correct, explicit whole path — the sanctioned
  staging form — and its commit silently carries the sibling's still-uncommitted lines along with
  it, because **path granularity is the file**: explicit-path staging cannot subdivide a file by
  author. This has been observed twice independently: once as a single shared file carrying three
  foreign rows plus a table header inside an otherwise-correct targeted commit, and again as a
  four-task batch where three of four dispatches' commits swept up a fourth dispatch's
  in-flight rename edits across several shared files — in that second case nothing was reverted
  and no build was mis-attributed; the damage was silent and permanent, directly in history.
- **Mode 2 — build contention.** Two builds against one shared build directory (e.g. a Lean
  project's `.lake/`) collide when at least one bypasses the project's build-serialization guard.
  The guard itself is not missing — where one exists, it correctly implements a lock — but
  participation in it is **opt-in**: any process invoking the build tool directly, including a
  script the agent system does not own and cannot edit, bypasses the lock entirely.

### Two Later-Observed Hazard Classes

Observed after the blanket shared-tree verdict above was reached, in live production use of a
deploy that still ran the deleted worktree-isolation layer. Recorded here, in their own
subsection, rather than folded into "The Three Failure Modes" above, so that taxonomy's own
retained-history framing stays accurate rather than silently becoming a four- or five-item list.
Full evidentiary basis: the re-opening research report's "Live Evidence" findings and
`specs/decisions/worktree-isolation-removal-reaffirmation.md`'s "The Gate Question, Answered."

- **Repo-scanning pollution from in-tree worktree provisioning.** A per-dispatch worktree
  materialized in-tree (e.g. under `.orchestrate-worktrees/`) surfaces in `git status` once its
  matching `.gitignore` rule is absent — but restoring that rule would not, by itself, have closed
  the hazard. `.gitignore` governs only git's own tracking; several of the generator classes
  actually observed walking the repository (`certificate-export.sh`'s fixture suite,
  `status-counts.sh`, `typst-component-index.sh`) use `find`/`grep`-based traversal that does not
  consult `.gitignore` at all, regardless of its content. An in-tree worktree is visible to this
  class of generator whether or not it is gitignored.
- **Mode 2's guard-bypass-via-bare-invocation recurrence.** "Mode 2: An Admission Rule, Not a
  Layer" above already names the residual: participation in a build-serialization guard is
  opt-in, so any process invoking the build tool directly bypasses it. This hazard class is that
  residual's live recurrence, not a new mechanism — direct evidence that it is observed, not
  merely hypothetical. A plan-sanctioned `certify.sh` build driver (406 lines) was found to
  contain zero occurrences of `lake-build-guard`, issuing bare `lake build --wfail`, `lake env`,
  and `lake shake` calls gated only by a `command -v lake` presence check, with no guard
  participation anywhere in the script.

### Why Mode 1b Is the Decisive Evidence

The standing mitigation for concurrent commits is targeted, explicit-path staging: name every
file explicitly, never stage a directory or glob, never `git add -A`. A dispatch that follows this
prescription to the letter still bled a sibling's rows into its commit, because the prescription
addresses **over-staging** (accidentally picking up more files than intended) and mode 1b is a
**same-file, same-path** collision between two legitimate, correctly-scoped commits. **This does
not overturn the over-staging predicate**: an explicit, named multi-file list remains the
sanctioned form and remains fully sufficient against over-broad staging. It is simply insufficient
against concurrent same-file dispatch — a narrower, additional hazard the over-staging predicate
was never designed to catch, and does not need to be widened to catch, because the fix belongs at
a different layer (see Option 3(ii) below).

### The Blanket Shared-Tree Verdict

**Per-dispatch `git worktree` isolation is removed, not narrowed.** Every dispatch — every phase,
every `task_type` — runs in the repository's single working tree. There is no selection predicate
of any kind: no dispatch is routed to isolation by phase, by task family, or by any other
property. The per-dispatch worktree-provisioning script, its former selection predicate, and all
provisioning, landing, releasing and pruning wiring were deleted outright by the removal task
(see `## Related Documents` below). This section records the verdict and the reasoning behind it,
not the removal mechanics.

Concurrency safety rests entirely on declared `file_scope`, `dependencies[]` edges, and the five
contention inputs already built and in service: creation-time auto-dependency edges, the runtime
wave/cycle-split check, the repo-wide held-lock scan at `task-lock.sh acquire`, the
`specs/state.json` collision scan, and the session registry at `specs/.sessions/*.json` carrying
each live session's unioned `file_scope`. Two orchestrations in different sessions of the same
repository may run concurrently in that one working tree when no `file_scope` collision and no
dependency edge relates them; when a conflict exists, the orchestrator refuses and names the task
sets that could run instead.

#### Cost Was Not the Reason

Recorded explicitly so a future reader does not cite the disk-and-latency objection as this
verdict's basis: that objection was measured, in this codebase (see "Measurements That Informed
the Verdict" below), and found small. Isolation was cheap to provision. **It is removed for
reliability and complexity reasons, not cost ones.** An argument from cost against this verdict is
an argument against this repository's own evidence — re-running the measurements below will
reproduce them, not overturn the decision.

#### Three Defects, Every One Induced by the Layer

| Defect | Mechanism | Consequence |
|---|---|---|
| Destructive release on `nothing_to_land` | the now-deleted worktree-provisioning script's `land` subcommand derived `nothing_to_land` from a pure branch-ancestry test (`merge-base --is-ancestor`) and never inspected the working tree; the orchestration postflight step folded that verdict into the same success branch as `landed` and immediately released | Silent destruction of uncommitted work. Nearly destroyed verified, sorry-free, build-green work; caught only because an operator inspected the worktree by hand. Nothing in the system would have reported the loss |
| `git-commit-scoped.sh`'s false success inside a worktree | `PROJECT_ROOT` is derived from `BASH_SOURCE[0]`, with no `--repo-root` or `--worktree` flag; every pathspec falls through the WARN-and-drop branch, nothing stages, and the script returns success | A false negative that reads as success to its caller. Produced a commit lacking its required attribution trailers via a manual fallback |
| `lake-build-guard.sh`'s false green via the `cp -al` inode share | `cp -al` of the build directory shares inodes for the guard's own `build-guard.*` state files; the guard's `finalize_record()` truncates in place, so a worktree build overwrote the main tree's record | Reported a successful build while writing no output for the requested module. A false green is the dangerous direction of wrong for a build gate |

No defect of any other origin was ever recorded against this dispatch path. Every known failure in
it was created by it.

#### The Structural Argument

Atomic-rename rebindability — the property that let a hardlink-cloned build directory safely
diverge per worktree (see "Measurements That Informed the Verdict" below) — is a **per-writer**
property, not a property of the clone: a truncate-in-place writer never gets it, hardlink or not.
Consequently, the exclusion list a hardlink-clone layer needs is a hand-maintained enumeration of
named files, and every unrelated script that keeps mutable state under a cloned directory is a
fresh instance of the same hazard — the `lake-build-guard.sh` defect above is one instance, not
the only possible one. A layer whose correctness depends on the ongoing discipline of scripts that
do not know it exists cannot be audited once and then trusted. This reason outlives all three
defects recorded above: it would hold even if every one of them were independently patched.

#### Mode 2: An Admission Rule, Not a Layer

Build contention (mode 2 above) was one of the three failure modes worktree isolation was adopted
to close, and worktree isolation defeated its own mitigation for it: the same shared inode that
made the hardlink clone cheap also let a build-serialization lock file serialize builds *across*
trees, defeating the very build-contention isolation per-dispatch worktrees existed to provide.

Mode 2 is instead closed as a **principle**: build contention is closed by refusing to
co-schedule two MEASURED-build-heavy implement tasks in one cycle. "Measured" is load-bearing —
the governing property is not static `task_type` family membership but each candidate's own
recorded implement-dispatch history: a `task_type` in the build-contention-capable family is only
a *candidacy pre-filter* (could this task contend over a shared build directory at all?), and the
actual verdict comes from that candidate's measured wall-clock history, aggregated
conservatively (never diluted by an old light reading) with a minimum-sample floor before any
*light* verdict is trusted. A candidate with no usable measurement history defaults to *heavy* —
the same refusal this rule always applied, preserved byte-for-byte wherever no evidence yet
exists to relax it. This document states principles only — the admission predicate that enforces
this is implemented in `orchestrate-cycle-plan.sh`'s own header (see `## Related Documents` below
for the pointer); it is not restated here.

**Considered and declined, for now**: a PATH-shim wrapper for unguarded build-tool callers —
the system-level answer, making every direct invocation of the build tool participate in the
serialization lock without editing each caller. It is not adopted; it remains deferred as its own
follow-up with its own feasibility question. Its residual is stated rather than hidden: a bare
invocation of the build tool from outside an orchestration — an operator's own shell, or a script
this system does not own — remains unguarded. That is a different threat model from
in-orchestration contention, and it is the same exposure the opt-in guard carried before worktrees
existed, so removal does not worsen it. If it ever produces an observed harm, the shim is the
answer, and this paragraph is the record that it was weighed.

### Scoring Table

This table is retained as history: it is the comparison that originally produced the now-
superseded split verdict, not a live scoring of a choice still open today.

| Option | Mode 1a | Mode 1b | Mode 2 | Cost | Concurrency effect |
|---|---|---|---|---|---|
| **1 — shared tree, patch per mechanism** | Fixed (mandated non-reverting snapshot mode) | **Not addressed at all** | Fixed only if every caller opts into the build guard | Lowest incremental cost; N-th patch against one root cause | Unchanged |
| **2 — per-dispatch git-worktree isolation** | Fixed (no shared tree to revert) | Fixed (no shared working copy to bleed from) | Fixed (no shared build directory) | Full cold build per worktree unless mitigated; new merge-back machinery | Unchanged — full concurrency preserved |
| **3(i) — hunk-level staging** | Not addressed | Would address it directly, **if buildable** | Not addressed | Ruled out: no hunk/line-to-task attribution mechanism exists anywhere in this codebase; building one costs more than Option 2 and solves less | Unchanged |
| **3(ii) — contended-path commit refusal (first-claim lease)** | Not addressed | Fixed for the shared-tree case: refuses to stage a path a live sibling holds, forcing explicit sequencing instead of silent bleed | Not addressed | Cheap: a lease file and a manifest lookup, reusing an existing lease-with-staleness pattern | Unchanged; a genuine collision serializes only on the contended path, not the whole batch |

Scored honestly: Option 1 fixes one mode and leaves two open (or, generously, a mode-2 opt-in
fix and nothing for 1b) — it is also the fourth-plus patch against the same root cause, each
patch closing one more enumerated hole. Option 2 is the only single option that addresses all
three modes at once. Option 3(i) is infeasible as verified below. Option 3(ii) addresses 1b
cheaply but leaves 1a and 2 open — it is a shared-tree option, not a replacement for isolation.

### Measurements That Informed the Verdict

These measurements are the proof behind "Cost Was Not the Reason" above: they are what was
actually measured when the disk-and-latency objection to worktree isolation was weighed, and they
are retained verbatim rather than restated so a future reader can re-run them directly.

- **Reference-repo scale**: a build directory (`.lake/`) of 16 GiB against roughly 26–27 GiB free
  on the same filesystem.
- **`git worktree add` cost**: ~0.09–0.2 s (measured twice, in two different repositories,
  independently, converging on the same order of magnitude).
- **Hardlink-clone cost for the build directory**: ~0.8 s to clone a 16 GiB tree
  (157,000+ files, confirmed every file's link count exceeded 1 — i.e. genuinely hardlinked, none
  silently falling back to a real copy) — with disk-usage movement on the order of `df`'s own
  1 GiB rounding granularity, not the ~16 GiB a real full copy would cost. The disk objection to
  worktree isolation is real in principle but mitigated by hardlink sharing in practice.
- **Load-bearing assumption, verified empirically, not assumed**: the build tool writes outputs
  via temp-file-then-atomic-rename, not in-place modification. Verified directly: hardlink-clone
  the build directory into a scratch worktree, record a built artifact's inode in both trees
  (identical, confirming the hardlink), edit the corresponding source in the clone only, rebuild
  just that module, and compare again. Result: the clone's rebuilt artifact landed at a **new**
  inode with new content, while the original tree's artifact kept its original inode, content, and
  modification time completely unchanged. This is exactly the unlink-and-create-new-inode
  signature of atomic rename — a hardlink-shared build directory is safe under concurrent
  divergent builds, and each worktree's rebuild transparently un-shares only the files it actually
  changes.
- **Hunk-attribution feasibility (gates Option 3(i))**: no mechanism anywhere in this codebase
  attributes a hunk or line to a task or session. Building one is a bigger, riskier undertaking
  than worktree isolation and would only address mode 1b — Option 3(i) is ruled out on cost and
  coverage grounds together, not preference alone.

### A Corrected Rationale for Hardlink-Over-Symlink

Historical: this subsection records the now-deleted worktree-provisioning script's own internal
hardlink-vs-symlink rationale. The script's removal has landed; the rationale is retained here
as history rather than dropped, since the same reasoning may be relevant to a future
`cp -al`-cloning consumer.

A materialized deploy tree (the directory a dispatched agent's own tooling lives under) must be
physically present inside an isolated worktree, not merely symlinked there — but the reason is
narrower than it first appears, and the narrower, verified reason is the one that should be
carried forward. The originally-suspected mechanism — that a symlinked deploy tree causes a
script's own root-resolution idiom (`cd "$(dirname ...)" && pwd`, walking `..` segments) to
silently re-resolve back to the main tree, defeating isolation while appearing to work — was
tested directly against the exact idiom used in this codebase and **did not reproduce**: both a
symlinked and a hardlink-cloned deploy tree resolved the owning script's root to the isolated
worktree, not the main tree, under the shell in use here. That specific mechanism is not a safe
assumption to design around, and should not be repeated as the justification anywhere this
decision is cited.

**The hardlink-only decision stands regardless, for a different and more directly damaging
reason**: a symlink is not a separate directory. Every write an isolated dispatch makes under its
own deploy-tree path — a build-serialization lock file, a cached result record, a log, any future
ephemeral runtime state — lands physically in the main tree's copy when that path is a symlink,
because there is only one physical directory behind it. That reintroduces exactly the
shared-mutable-resource hazard isolation exists to remove: a lock held by an isolated dispatch's
build would contend with the main tree's own build, and vice versa. A hardlink clone gives each
worktree independent directory entries — individually rebindable via the same atomic-rename
mechanism verified above — while still sharing disk blocks for anything unchanged. Record this as
the operative rationale; the disproven symlink-resolution mechanism is not.

### CoW / Reflink / Overlayfs / Clone-Nothing Evaluation

Later re-examination asked whether any mechanism dissolves the structural argument above (that
atomic-rename rebindability is a per-writer property, not a property of the clone) rather than
merely patching around it. Three candidates were evaluated; full reasoning in
`specs/decisions/worktree-isolation-removal-reaffirmation.md`'s "The Gate Question, Answered."

- **CoW/reflink cloning** (`cp --reflink`, `git worktree add --reflink`, buck2-style CAS
  restores) would dissolve the per-writer hazard structurally — a reflinked file is never shared
  storage, so a write copy-on-writes a private block range regardless of whether the writer
  renames or truncates in place. It does not apply here: this filesystem is `ext4`
  (`findmnt -no FSTYPE /` confirmed on both this repository and a sibling repository), and `ext4`
  has no `FICLONE`/reflink support. This is the blocker — reflink cloning is unavailable without a
  filesystem migration (btrfs, XFS with `reflink=1`, bcachefs, or ZFS 2.2+), several orders of
  magnitude outside any resurrection design's reasonable footprint.
- **Overlayfs** (upper/lower copy-up, running atop the existing `ext4`) is structurally correct
  and available without a filesystem migration: the first write to any lower-layer file triggers a
  whole-file copy-up into the worktree's private upper directory before the write lands, so a
  truncate-in-place writer never touches shared storage — correctness stops depending on the
  writer's discipline. It is not adopted: it requires a new privileged or user-namespace
  mount-management subsystem this system has never needed, stale-mount cleanup on crash is itself
  a fresh instance of the "unrelated script doesn't know this exists" hazard this verdict exists
  to avoid, and it does nothing at all for the repo-scanning hazard above, which concerns the
  worktree appearing in a tree walk, not what happens when a lower-layer file is written.
- **Clone-nothing: share a read-only, content-addressed artifact store instead of cloning a
  writable build directory.** The most promising candidate and the one most practiced externally
  (sccache for Rust, pnpm's content-addressed store, and — directly on point for this system —
  `lake exe cache get`'s own tar-keyed oelean store already built into Lake). Applied here, a
  worktree would get a fresh, never-cloned `.lake/` and populate it from a shared read-only cache,
  so the per-writer hazard does not arise because there is no mutable clone to reason about. It is
  the single most decision-relevant finding of the re-examination, but it is not a worked
  resurrection design by itself: whether it is affordable depends on whether a non-Mathlib Lean
  target in this system has anything resembling Mathlib's shared oelean cache to fall back on for
  the dependency tier, which was left unverified and explicitly flagged as needing its own
  feasibility spike before this path could ground a resurrection.

**Verdict on the gate**: a mechanism that structurally dissolves the per-writer hazard exists in
principle (overlayfs, or clone-nothing-and-reuse-a-content-store), but neither is a drop-in fix
available to this system today — one needs infrastructure this system does not have and would
have to build and operate, the other needs a feasibility spike not yet run. A theoretically
dissolving mechanism that is not actually available to deploy is not, by itself, a basis for
resurrecting per-dispatch worktree isolation now.

### Deliberate Divergences

Historical: this subsection records why a harness-level whole-repo isolation parameter was
refused in favor of a dedicated provisioning script. The posture it argues for is superseded by
the blanket verdict above, but the reasoning is retained because it may be cited again — a future
proposal to relocate an agent's repository copy opaquely would face the same `specs/`-staleness
argument.

- **Script-provisioned worktrees, not a harness-level isolation parameter.** A tracked `specs/`
  directory (carrying every task's state and artifacts) means a fresh worktree holds a
  HEAD-stale, tracked copy of that state — task artifacts must keep being written to the main
  tree by absolute path, and any merge-back step must refuse a branch that touched `specs/**`
  rather than overwrite live state with a stale snapshot. A harness-level whole-repo isolation
  parameter would relocate the agent's entire repository copy opaquely, `specs/` included,
  silently breaking that absolute-path dependency. A dedicated provisioning script keeps the
  worktree's scope to source code and the deploy tree, leaving `specs/` writes on the main tree by
  design. `skill-orchestrate/SKILL.md`'s Move 2 MUST NOT enforces the complementary,
  point-of-use half of this divergence: a dispatch row's `isolation`/`worktree_path` fields must
  never be forwarded to the Agent tool's own `isolation` parameter, because doing so stacks a
  second harness checkout on top of the one this script already provisioned, and the harness then
  refuses all cross-checkout git while still permitting file writes and build runs — a distinct
  failure mode from the `specs/`-staleness argument above.

## Related Documents

This document states principles only. The mechanisms are defined, exactly once each, elsewhere:

- **Working-tree and build isolation posture**: this document's own "The Blanket Shared-Tree
  Verdict" section above decides the shared-tree-vs-isolated-worktree question, a blanket
  shared-tree verdict with no surviving selection predicate. The per-dispatch worktree-
  provisioning script implemented the now-superseded split verdict's provisioning/land/release
  lifecycle; it has been deleted outright, along with its selection predicate and all
  provisioning/land/release/prune wiring. This verdict was later re-opened under new evidence and
  reaffirmed without reinstating the layer; the full gate-question reasoning, the
  CoW/reflink/overlayfs/clone-nothing evaluation summarized above, and the later-observed hazard
  classes above all trace to `specs/decisions/worktree-isolation-removal-reaffirmation.md`. The
  mode-1b contended-path commit refusal in
  `git-commit-scoped.sh` and the staging qualification in
  `context/standards/git-staging-scope.md` are unaffected by the posture change and remain
  exactly as before.
- **Build-contention (mode 2) admission rule**: the "Mode 2: An Admission Rule, Not a Layer"
  subsection above states the never-co-schedule-two-measured-build-heavy-implement-tasks
  principle only; the admission predicate that enforces it IS implemented in
  `orchestrate-cycle-plan.sh`'s own header and bucketing loop today — the measured signal itself
  lives in `scripts/lib/task-classification-lib.sh` (`build_heavy_measure_signal()` and the
  three-rung `task_is_build_heavy_implement()` ladder), with test coverage in
  `scripts/tests/test-orchestrate-cycle-plan.sh`'s Group 32.
- **Overlap algorithm**: `file-footprint-overlap.md` — the directory-prefix overlap predicate and
  its pairwise-set application, used by all three admission layers above.
- **Lock protocol**: `task-lock.md` — the lockfile schema, acquire/heartbeat/release contract, and
  the cross-task `file_scope` overlap check performed at lock-acquisition time.
- **Wave/cycle dispatch**: `commands/orchestrate.md` (the compact STAGE 0 dependency-graph build)
  and `skills/skill-orchestrate/SKILL.md` (the Lifecycle-Cycling Loop, which re-derives eligibility
  fresh every cycle rather than consuming a pre-computed wave schedule, and its runtime
  wave-split step, and the Phase-Aware Dispatch and Per-Task Postflight stage that maps a self-reported implementation
  status to a postflight update).
- **Handoff schema**: `docs/architecture/handoff-schema.md` — the `plan_markers_verified` field
  referenced under the Blocking vs. Advisory and Non-Negotiables sections above, and the token
  budget any future mid-flight signal must fit inside if it needs to reach the state-machine
  loop (see the schema's Context Flatness Constraint, restated in `skill-orchestrate/SKILL.md`'s
  MUST NOT section).
- **Creation-time overlap component**: `docs/reference/standards/multi-task-creation-standard.md`
  — the file-scope capture and overlap-detection component invoked at task-creation time.
- **Self-modification hazard data and schema**: `context/reference/orchestrator-critical-paths.json`
  — the single declaration of the critical-path list (16 entries as of this document's own most
  recent re-count, up from the 13 the system-defect discrimination recursion guard's additions
  originally brought it to — see
  `context/patterns/system-defect-discrimination.md`'s "Recursion guard rule" section) and its
  `scope_roots` expansion rule, consumed by `scripts/orchestrate-batch-admit.sh` for the
  self-modification hazard check AND by the system-defect-discrimination recursion guard as a
  second consumer of the same `self_mod_match` predicate; and
  `docs/architecture/batch-admit-schema.md` — the `self_modifying` / `defer_reason` verdict fields
  this fourth dimension adds to the admission predicate's output.
- **Deliberate-invocation constraint and its automated exception**:
  `context/patterns/regeneration-is-manual-only.md` — the "must be invoked explicitly" constraint
  this document's inter-cycle redeploy checkpoint is the one recorded, additive carve-out against
  (see that file's `## Automated Exception` subsection).
