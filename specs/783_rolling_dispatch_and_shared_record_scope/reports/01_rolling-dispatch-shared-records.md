# Research Report: Faster Sequencing: Rolling Dispatch and Shared-Record Territory

**Task**: 783 - Faster sequencing: rolling dispatch and shared-record territory
**Started**: 2026-12-06T16:52:00Z
**Completed**: 2026-12-06T17:20:00Z
**Effort**: Large (three distinct mechanisms, each touching orchestration-core scripts)
**Dependencies**: None declared; overlaps-open against task 753 on `orchestrate-batch-admit.sh`
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md`,
  `scripts/orchestrate-cycle-plan.sh`, `scripts/orchestrate-batch-admit.sh`,
  `scripts/git-commit-scoped.sh`, `scripts/lib/territory-contention-lib.sh`,
  `context/patterns/batch-orchestration-guardrails.md`,
  `context/patterns/file-footprint-overlap.md`, `context/contracts/territory.md`,
  `context/schemas/state-schema.json`, `docs/architecture/orchestrate-state-machine.md`
- No web search performed (purely internal orchestration-mechanics question)
**Artifacts**:
- This report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **(a) Rolling dispatch**: the "cycle barrier" is real and precisely located —
  `skill-orchestrate/SKILL.md`'s Move 3 explicitly runs postflight only "After ALL Agent calls
  from Move 2 complete (never interleaved with dispatch)", and Move 2 issues every dispatch in
  ONE message by design (a second message would force sequential, not concurrent, execution).
  Closing this requires asynchronous, per-agent completion signaling, not just reordering shell
  logic — `/orchestrate` runs in the top-level session (its own command frontmatter grants
  `Skill, Agent, ...` directly, not via a subagent), which is the context where backgrounded
  `Agent` dispatch (`run_in_background`/`name`) is plausible; this agent's own harness explicitly
  describes that parameter pair as unavailable only "in this context" (a dispatched subagent),
  implying it is available one level up. This is the central feasibility question the plan phase
  must resolve empirically before committing to an implementation shape — see Decisions below.
- **(b) Shared-record territory class**: the commit-time serialization primitive this goal asks
  for **already exists and is already wired end-to-end**: `git-commit-scoped.sh`'s V5 gate (a
  per-path first-claim lease against `specs/.contention-manifest/${session_id}.json`, built by
  `territory-contention-lib.sh`'s `build_contended_manifest()`) is populated for every task
  co-dispatched in a cycle and consulted whenever `--task <N>` is passed — which it already is,
  at every real commit call site in `orchestrate-cycle-postflight.sh`. What is **missing** is
  purely at the admission layer: today `orchestrate-batch-admit.sh` BLOCKS (defers) any
  `in_batch` `file_scope` overlap unconditionally, so two tasks sharing only a shared-record path
  never reach the same cycle's dispatch set, and the already-built commit-time lease never gets
  exercised for this case. The fix is a new declared-path exemption class consulted at the SAME
  site the self-modification-hazard's critical-path list already is, not a new commit-time
  mechanism.
- **(c) Auto-edge on unordered in-batch overlap**: `orchestrate-cycle-plan.sh` already captures
  everything needed to add the edge automatically — the `file_scope_collision`/`in_batch` defer
  branch (around `scripts/orchestrate-cycle-plan.sh:2226-2234`) already has both task numbers
  (`$rt`, `$ctn`) in hand when it currently only logs a `defer_ledger` entry. `dependency_rationale`
  kind `serialization` and `update-task-status.sh --depends-on-add` already exist (used today only
  for creation-time auto-edging and hand-invoked roadmap authoring) and are idempotent/re-entrant.
  The fix is one new call at that existing branch, not a new primitive.
- All three goals are additive to a maturely-documented admission system
  (`batch-orchestration-guardrails.md`, ~2400 lines) with an explicit, named precedent for exactly
  this shape of change (goal (c) mirrors the already-resolved "Ordering Constraint vs. Exclusion"
  principle; goal (b) mirrors the already-built "Self-Modification Hazard" declared-list pattern).

## Context & Scope

Task 783 is part of the orchestration route-policy series and targets `/orchestrate`'s own
scripts (source store `agent-system/extensions/core/**`, never the deployed `.claude/**` mirror).
Declared `file_scope`:
`scripts/orchestrate-batch-admit.sh`, `skills/skill-orchestrate/SKILL.md`,
`context/patterns/batch-orchestration-guardrails.md`, `scripts/git-commit-scoped.sh`. Research
also had to read `scripts/orchestrate-cycle-plan.sh` and `scripts/lib/territory-contention-lib.sh`
(not in the declared scope, but both are the actual mechanisms goals (b) and (c) hinge on) and
`context/patterns/file-footprint-overlap.md` / `context/contracts/territory.md` (contracts, not
edit targets). The plan phase should treat `orchestrate-cycle-plan.sh` and
`scripts/lib/territory-contention-lib.sh` as likely additional edit targets and widen `file_scope`
accordingly — see Recommendations.

Scope explicitly EXCLUDES: re-designing the three-layer admission system itself (creation-time,
runtime wave/cycle-split, lock-acquisition), re-opening the working-tree/build-isolation decision
(deliberately decided: one shared tree, no per-dispatch worktrees), and anything about `--lit`,
`--hard`, or the route-verdict series' other sibling tasks.

## Findings

### Codebase Patterns

**(a) The cycle barrier — exact location and cause.**
`skill-orchestrate/SKILL.md`'s Move 2 ("Dispatch") instructs: "Issue every Agent call named by
`dispatch[]` AND `aux_dispatch[]` in **one message** (multiple messages force sequential
execution)." Move 3 ("Postflight") then states: "**After ALL Agent calls from Move 2 complete**
(never interleaved with dispatch), run this once per `dispatch[]` row." The loop (Move 1-4)
re-derives eligibility "fresh every cycle from current task statuses plus `dependency_graph`,
never from a pre-computed wave schedule" (`orchestrate-state-machine.md`'s `mt_state_file` field
reference, `waves` field description) — confirming "wave" and "cycle" are the same barrier in
practice; there is no finer-grained scheduling unit inside one cycle. So today: N tasks dispatched
together in a cycle all return to the ONE calling session turn together, and the first task to
finish in reality still waits — inside the model's own turn — for every sibling's Agent call to
resolve before ANY of them gets a postflight run or triggers a new dispatch.

**(a) Where backgrounding is plausible.** `/orchestrate`'s command frontmatter
(`commands/orchestrate.md`) grants `Skill, Agent, Bash(jq:*), Bash(git:*), Read, AskUserQuestion`
directly — `/orchestrate` runs in the TOP-LEVEL session, invoking `skill-orchestrate` in that same
context, not as a dispatched subagent. This repository's own Agent-tool harness note (visible to
THIS research dispatch) states "The `run_in_background` and `name` parameters are not available
**in this context**. Only synchronous subagents are supported" — phrased as a restriction specific
to a dispatched subagent's OWN Agent-tool access, which by construction implies the parameter pair
is available somewhere less restricted, most plausibly the top-level session `/orchestrate` itself
runs in. No code in this repository currently exercises `run_in_background`/`name` for an `Agent`
call (grep across `agent-system/extensions/core/` for `run_in_background` and `notify_when_idle`
in the orchestrator's own scripts/skills returned nothing) — this would be a genuinely new
mechanism, not a dormant one being re-enabled.

**(a) The no-second-message constraint is not a shell artifact.** The reason Move 2 batches every
dispatch into one message is NOT a bash scripting choice — it reflects a documented property of
the Agent tool's own semantics: separate messages are interpreted as sequential, not concurrent.
Any redesign must therefore still issue the full batch's Agent calls together (same message), and
the "rolling" part can only come from each one independently completing and signaling back (via
`run_in_background`+notification, or an SDK streaming primitive), not from splitting Move 2's
single message into several.

**(b) The commit-time serialization primitive already exists, end-to-end.**
`git-commit-scoped.sh`'s header documents Gate V5 explicitly for this exact hazard: "explicit-path
staging alone does not protect against CONCURRENT same-file dispatch: two tasks can each stage
only their own paths, correctly and narrowly, and still bleed into each other's commit when both
touch the SAME file in the SAME shared working tree." The fix already shipped is opt-in via
`--task <task_number>`: a positive pathspec listed in the cycle-scoped contention manifest
(`specs/.contention-manifest/${session_id}.json`) is claimed via a first-claim lease
(`task-lock.sh`'s claim-acquire/claim-release) BEFORE any `git add`; unclaimed proceeds normally,
claimed-by-self is re-entrant, claimed-by-another-live-task REFUSES loudly (exit 3) naming the
holder and the release condition. The manifest itself is built by
`scripts/lib/territory-contention-lib.sh`'s `build_contended_manifest()`, called from
`orchestrate-cycle-plan.sh:2996` as `build_contended_manifest "${probed_dispatch_post_h1[@]}"` —
i.e. over the FULL set of tasks that survived admission into THIS cycle's dispatch, unconditional
on why any two of them ended up co-dispatched. `grep -n -- '--task "$task_number"'
scripts/orchestrate-cycle-postflight.sh` shows `--task` is already passed at every real commit
call site (lines 585, 648, 825, 900, 982, 1068, 1206, 1251, 1563, 1672), so this protection is
LIVE today for any pair that reaches co-dispatch with an overlapping path. **The reason it never
fires for the shared-record case described in the task is that admission never lets such a pair
co-dispatch in the first place** — see next finding.

**(b) The actual gap is purely at admission, not at commit time.** `orchestrate-batch-admit.sh`'s
Classification Table entry (`batch-orchestration-guardrails.md` line ~322) rules `in_batch`
file-scope overlap unconditionally BLOCKING, with **no existing bypass** — confirmed by grepping
`allow_scope_collision` in `orchestrate-cycle-plan.sh`: the only existing override
(`--allow-scope-collision`) is explicitly restricted to `cross_batch` collisions ("never
`in_batch`"), per that flag's own stated scope. So today, two tasks sharing only a shared-record
path are deferred to separate cycles exactly like any other file_scope collision, and the
already-built commit-time lease above never gets a chance to do its job for them.

**(b) Exact precedent to mirror.** The self-modification-hazard dimension already does the shape
of change goal (b) needs: `orchestrate-batch-admit.sh` tests a candidate's `file_scope` against a
FIXED, DECLARED list (`context/reference/orchestrator-critical-paths.json`) using the identical
`overlaps(pathA, pathB)` predicate from `file-footprint-overlap.md`, producing a differently-typed
verdict (`self_modifying`) from the SAME scan rather than a new scan scope
(`file-footprint-overlap.md`'s "Self-modification-hazard application" bullet). A shared-record
class is the same shape: a fixed, declared list of known append-only/shared-record paths, tested
with the same predicate, producing a non-blocking verdict (admit, with a loud advisory — mirroring
`idle_overlap_advisory`/`dirty_scope_advisory`'s existing "loud but never blocks" convention) when
BOTH sides of an `in_batch` collision land on a declared shared-record path.

**(c) The auto-edge hook site already has both task numbers in hand.**
`orchestrate-cycle-plan.sh`'s `file_scope_collision` defer branch (lines ~2226-2234) already reads
`ctn` ("colliding_task_number... captured straight off the admit verdict row itself... so the
convergence guard's attribution clause can name the blocking task structurally, without ever
parsing the `detail` string") alongside `$rt` (the deferred task) and `$cscope`
(`in_batch`/`cross_batch`). Today this information is used ONLY to append one `defer_ledger` entry
(ephemeral, per-session `mt_state_file`, never persisted to `specs/state.json`). `cscope ==
"in_batch"` means BOTH `$rt` and `$ctn` are present in THIS invocation's own candidate set — the
exact situation the task description's "unordered overlap" targets.

**(c) The edge-adding primitive already exists and is idempotent.**
`update-task-status.sh --depends-on-add` (grepped: header comment at
`scripts/update-task-status.sh:253`) already sets BOTH `dependencies[]` and
`dependency_rationale[pred] = {"kind": "serialization"}` in one call, preserves an existing
rationale entry rather than overwriting it, and (per
`scripts/tests/test-update-task-status.sh:972`) "a repeated identical `--depends-on-add` call is a
byte-for-byte no-op" — safe to call every cycle without accumulating duplicate state even before
the edge makes the pair ineligible for re-collision. This is the SAME mechanism Multi-Task
Creation Standard Component 4a already uses for creation-time auto-edging and the one
`batch-orchestration-guardrails.md` already recommends, by hand, to a human/roadmap author
composing a batch ("Default move on an unordered overlap" / "Rendering an unordered territory
overlap in a batch plan" sections) — goal (c) is mechanizing a move this document already
prescribes manually.

**(c) `dependency_rationale`'s `kind` field is validated and MUST NEVER affect wave assignment.**
`state-schema.json` line 442 states explicitly: "Must never affect dispatch eligibility or the
Kahn-algorithm dependency waves; wave assignment stays rationale-blind by design." This is a hard
constraint the auto-edge call must respect — the NEW edge itself changes eligibility (that is its
whole purpose), but its `rationale.kind` tag is audit/display metadata only, consumed by
`validate-state.sh`'s Check 14 (orphaned-key / off-enum-kind / empty-consumes-on-semantic
warnings) and by human-facing rendering, never by the graph solver.

### External Resources

None consulted — this is a closed question about this repository's own orchestration mechanics,
not an external API, library, or published pattern. No web search was performed.

### Generated/Derived Companion Surfaces

- `specs/TODO.md` is generated from `specs/state.json` by `generate-todo.sh` and would be
  regenerated as a side effect of any `dependencies[]`/`dependency_rationale` write goal (c)
  makes — no hand-authored region survives regeneration; this is already the standing rule
  (`.claude/rules/state-management.md`), not a new risk this task introduces.
- `context/reference/orchestrator-critical-paths.json` (read by
  `orchestrate-batch-admit.sh`'s self-modification dimension) is the EXISTING declared-list
  precedent goal (b) should mirror in shape. A new sibling list (its own file, not an edit to
  this one — the two lists have unrelated semantics: "never auto-dispatch a fix to this path
  alongside other work" vs. "this path's overlap is SAFE to co-dispatch") is the recommended
  shape; see Recommendations. Neither list is itself machine-generated from anything else, so
  there is no regeneration-staleness hazard for either.
- `docs/architecture/batch-admit-schema.md` documents `orchestrate-batch-admit.sh`'s verdict
  schema version history by hand (not generated) and would need a new version entry
  (`orchestrate-batch-admit-v8` or whatever the next free version number is) for both the new
  `shared_record` admission dimension (b) and, if implemented inside this same script rather than
  purely in the caller, any new verdict field goal (c) introduces. This file is a narrative
  changelog, not a generator target — it must be hand-updated, not regenerated.
- No other generated/derived surface (lint output, schema-derived doc, compiled manifest) is
  forced stale by any of the three goals' anticipated edits.

## Recommendations

**(a) Rolling dispatch — feasibility gate before design commitment.** Before writing an
implementation plan, run a small, cheap feasibility probe: from the top-level session context
(not a dispatched subagent), issue two `Agent` calls in one message with `run_in_background: true`
and distinct `name`s, where one agent sleeps briefly and the other returns immediately, and
confirm (i) the parameters are accepted (not silently dropped) in that context, and (ii) the
faster agent's completion notification arrives as its own turn BEFORE the slower one finishes,
so logic conditioned on "task A's notification just arrived" can run without having observed task
B's. If confirmed: redesign Move 2/3 so each `dispatch[]` row backgrounds its Agent call
(capturing the returned agent name/id into `mt_state_file`), and Move 3 becomes an event-driven
loop reacting to whichever notification arrives next — running that one task's postflight, then
immediately re-deriving eligibility (same `orchestrate-cycle-plan.sh` admission logic, called
again for just the newly-eligible subset) and dispatching any now-eligible task without waiting
for the remaining in-flight siblings. If NOT confirmed (parameters unavailable even at top level,
or notifications are batched rather than individually delivered): the achievable fallback is
shrinking cycle granularity — splitting what is today one N-task cycle into several smaller
cycles so the barrier each one imposes is cheaper, which only partially satisfies the DONE WHEN
criterion ("starts its dependent before the others return") and should be reported back as a
scope renegotiation, not silently substituted.

**(b) Shared-record territory class.** Add a new declared list (new file, e.g.
`context/reference/shared-record-paths.json`, sibling in shape to
`orchestrator-critical-paths.json` but semantically distinct — see Generated/Derived section
above) naming repo-relative paths known to be shared, append-only records multiple tasks may
legitimately touch concurrently. In `orchestrate-batch-admit.sh`'s `in_batch` collision check,
when the colliding path is a member of this list, do not defer: emit `admit` with a new,
non-blocking advisory field (e.g. `shared_record_admission_advisory`, mirroring
`idle_overlap_advisory`/`dirty_scope_advisory`'s existing shape and "never silent" posture) instead
of a `file_scope_collision` defer. No change is needed to `git-commit-scoped.sh` or
`territory-contention-lib.sh`: `build_contended_manifest()` already runs unconditionally over
whatever set survives admission, and `--task` is already threaded through every commit call site,
so the moment admission stops excluding this pair, the existing V5 lease already protects their
commits. Add the new list and the new admission-table row to
`batch-orchestration-guardrails.md`'s Classification Table and to `batch-admit-schema.md`'s
Version History, per those files' own documented convention for a new admission dimension.

**(c) Auto-edge on unordered in-batch overlap.** At `orchestrate-cycle-plan.sh`'s existing
`file_scope_collision` branch (around line 2226-2234), when `cscope == "in_batch"` AND no
`dependencies[]` edge already exists between `$rt` and `$ctn` in either direction, call
`update-task-status.sh --depends-on-add "$rt" "$ctn"` (deferred task depends on the one that
stayed admitted, consistent with today's "higher project number is the one deferred" convention)
before — or alongside — recording the existing `defer_ledger` entry. Because the call is
idempotent/re-entrant, this is safe to issue every cycle the collision recurs without needing a
separate "have I already added this edge" check, though adding one (a cheap `dependency_rationale`
lookup first) avoids a redundant subprocess call every cycle once the edge is in place. This
converts a recurring, ephemeral per-cycle defer into a one-time, durable, auditable graph edge —
future cycles' ordinary dependency-eligibility gate (cheaper than the overlap scan) then handles
the sequencing without re-running `orchestrate-batch-admit.sh`'s pairwise check for this pair at
all. State this explicitly as mechanizing the move `batch-orchestration-guardrails.md` already
tells a human/roadmap author to make by hand.

**Scope widening for the plan phase.** The declared `file_scope`
(`orchestrate-batch-admit.sh`, `skill-orchestrate/SKILL.md`,
`batch-orchestration-guardrails.md`, `git-commit-scoped.sh`) does not include
`orchestrate-cycle-plan.sh` or `scripts/lib/territory-contention-lib.sh`, yet both are confirmed,
necessary edit targets for goals (b) and (c) above (goal (b)'s admission-table change could land
either inside `orchestrate-batch-admit.sh` itself or in its caller depending on design; goal (c)'s
hook site is squarely inside `orchestrate-cycle-plan.sh`). Recommend widening `file_scope` to
include both before planning, rather than discovering the gap mid-implementation. Also widen to
include `docs/architecture/batch-admit-schema.md` (version-history entry) and
`context/reference/shared-record-paths.json` (new file, goal (b)).

**Test fixtures.** `scripts/tests/test-orchestrate-batch-admit.sh` (1211 lines) and
`scripts/tests/test-orchestrate-cycle-plan.sh` (8356 lines) are the existing suites to extend for
the fixture batch named in DONE WHEN (three tasks, one finishing early; two sharing only a
shared-record path; an unordered overlap auto-edging). `scripts/tests/test-git-commit-scoped.sh`
already exercises V5; goal (b) likely needs no new assertions there, only a fixture proving the
admission layer now lets a shared-record pair reach co-dispatch at all.

## Decisions

- **Goal (a)'s mechanism is NOT yet confirmed feasible** — this report identifies the most
  plausible path (top-level-session `Agent` backgrounding) and the specific probe needed to
  confirm or rule it out, but does not itself run that probe (it would consume this research
  dispatch's own Agent-tool access from a dispatched-subagent context, which the harness note
  above already establishes is the restricted one — the probe must run from `/orchestrate`'s own
  top-level context, not from here). The plan phase should treat this as an open feasibility
  question to resolve FIRST, not a closed design to implement directly.
- **Goals (b) and (c) are NOT open design questions** — both have a fully specified mechanism
  (existing primitives, existing hook sites, existing idempotency guarantees) and are ready for
  direct plan-phase authorship without further research.
- **No new field is proposed on `file_scope` itself** for goal (b); the shared-record declaration
  is a separate, path-keyed global list (mirroring the critical-paths precedent) rather than
  per-task metadata, because the motivating evidence (a fixed diagnostics file in an external
  repository that MANY tasks over time may touch) is a property of the PATH, not of any one task's
  declaration.

## Risks & Mitigations

- **Risk (a)**: backgrounded Agent dispatch may not be available even at the top-level session, or
  notifications may arrive batched rather than individually (defeating the "rolling" property).
  **Mitigation**: the feasibility probe recommended above is cheap (two trivial Agent calls) and
  should run before any Move 2/3 redesign is written, with a named fallback (smaller cycles) if it
  fails.
- **Risk (b)**: a shared-record list that is too permissive (an entry that is NOT actually
  append-only-safe) would silently convert a real corruption hazard into a "never blocks" verdict.
  **Mitigation**: scope the list narrowly and by hand (same posture `orchestrator-critical-paths.json`
  already uses — a short, reviewed, hand-maintained list, not an inferred or auto-populated one),
  and require the advisory to always render loudly (never silent) so a wrong classification is
  visible in the consolidated output even though it never blocks.
- **Risk (c)**: auto-adding a `dependencies[]` edge changes the dependency graph permanently
  (unlike today's recoverable, ephemeral per-cycle defer) — a WRONG auto-edge (e.g. two tasks whose
  overlap is actually fine because the colliding file is within each task's own disjoint sub-tree,
  a false positive in a glob-granularity entry) now persists as an audit-visible but hard-to-reverse
  state.json edge rather than silently re-evaluating next cycle. **Mitigation**: `dependency_rationale`
  kind `serialization` already exists exactly to make an auto-added edge visually distinguishable
  from a hand-reasoned `semantic` one, and `validate-state.sh` Check 14 already flags an orphaned
  or malformed rationale entry — no new mitigation code needed, but the plan should confirm a
  human/roadmap-agent reviewing `dependency_rationale` can tell an auto-added serialization edge
  apart from the pre-existing, already-resolved ambiguity this field was designed to resolve.
- **Risk (general)**: this task overlaps `orchestrate-batch-admit.sh` with task 753
  (`pre_dispatch_surfaces_share_dirty_tree_admission_verdict`, per the audit_verdict already on
  this task's state.json entry). The plan phase should re-check task 753's current status and
  scope before editing this file, and add a `dependencies[]`/`dependency_rationale` edge between
  the two tasks if 753 is still open and its own edits to this script would collide — the same
  mechanism goal (c) of THIS task is designing should, once it exists, catch this pair
  automatically; until it does, this must be done by hand per
  `batch-orchestration-guardrails.md`'s existing "Default move on an unordered overlap" guidance.

## Context Extension Recommendations

- **Topic**: Agent-tool backgrounding availability by session context.
- **Gap**: no `.claude/context/` file currently documents WHERE in this system's own session
  hierarchy (`/orchestrate`'s top-level invocation vs. a dispatched research/plan/implement
  subagent) the `run_in_background`/`name` Agent-tool parameters are actually available, nor any
  worked example of a background-Agent-dispatch-plus-notification pattern. This repository has
  never used the mechanism, so there is nothing to point to today.
- **Recommendation**: once goal (a)'s feasibility probe runs (plan or implement phase), record its
  result as a new pattern file (e.g. `context/patterns/background-agent-dispatch.md`) regardless
  of outcome — a confirmed-infeasible result is exactly as valuable to record as a confirmed-
  feasible one, since the next person to consider this mechanism should not have to re-run the
  same probe from scratch.

## Appendix

### Search queries / greps used

- `grep -rn "dependency_rationale" agent-system/extensions/core/`
- `grep -rln "cycle barrier|rolling dispatch|rolling_dispatch"`
- `grep -n "append-only|append_only|diagnostics|history.jsonl|result.json|shared.record"` across
  `batch-orchestration-guardrails.md`, `orchestrate-batch-admit.sh`, `git-commit-scoped.sh` (no
  hits — confirmed this is a genuinely new concept, not a dormant one)
- `grep -n "hunk|git add -p|patch|append" agent-system/extensions/core/scripts/git-commit-scoped.sh`
- `grep -n "build_contended_manifest|CONTENDED_MANIFEST_DIR"` across `orchestrate-cycle-plan.sh`
  and `scripts/lib/*.sh`
- `grep -n "allow_scope_collision|allow-scope-collision"` across `orchestrate-batch-admit.sh` and
  `orchestrate-cycle-plan.sh`
- `grep -n -- '--task "$task_number"' orchestrate-cycle-postflight.sh`

### Files read in full or substantial part

- `skills/skill-orchestrate/SKILL.md` (full)
- `context/contracts/territory.md` (Cross-Task Territory section)
- `context/patterns/batch-orchestration-guardrails.md` (lines 1-360: selection criteria,
  admission layers, blocking/advisory classification, ordering-vs-exclusion)
- `context/patterns/file-footprint-overlap.md` (full)
- `scripts/lib/territory-contention-lib.sh` (lines 200-334: `build_contended_manifest`)
- `scripts/git-commit-scoped.sh` (lines 1-145: header/gate catalogue)
- `scripts/orchestrate-cycle-plan.sh` (targeted: defer-branch handling, Move references)
- `context/schemas/state-schema.json` (`dependency_rationale`, `file_scope` field definitions)
- `specs/state.json` (task 783's own entry, including `audit_verdict` overlap against task 753)
