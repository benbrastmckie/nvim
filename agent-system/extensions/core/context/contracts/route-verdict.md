# Route-Verdict Contract

Defines the route-verdict vocabulary every research round and every plan round ends in: two
closed sets, the payload shape each verdict carries, the `hold_until` condition vocabulary, the
mapping onto both SF-1 move vocabularies, and the verdict-history bound. Plan-round emission is
wired (`planner-agent`, `reviser-agent`), and `scripts/orchestrate-cycle-plan.sh`'s
`apply_route_verdict_policy()` acts on every landed verdict: `implement`, `revise`, `research`,
`probe`, `divide`, and `hold_until` each have a named accept-or-refuse arm, budget-gated by
`effort_budget`/`depth_budget`.

## Four Senses of "Verdict"

The word "verdict" is already live in three other, unrelated senses in this codebase. A fourth
is defined here. Conflating any of the four is a recurring mistake — do not "fix" a correct
writer of one vocabulary by imposing another's rule. This table mirrors the shape of
`context/formats/return-metadata-file.md`'s "Three distinct vocabularies sharing the same words"
section, which is itself a third instance of the same phenomenon (that section's own table
governs "completed"/"implemented", not "verdict").

| Sense | Owner | Grain | Consumer |
|-------|-------|-------|----------|
| Gate verdict | `scripts/lib/gate-verdict-extract-lib.sh` | Per-line `[PASS]`/`[FAIL]`/`[VIOLATION]` row extracted from a gate producer's output | `verify-deploy.sh`'s gate blocks, folding a producer's rows into FINDING rows |
| Audit verdict | `scripts/state-write.sh`'s `--audit-verdict FILE` flag and the resulting `audit_verdict` entry field | Per-task-creation JSON/NDJSON evidence document proving duplicate-detection was run | The audit-evidence gate; `validate-state.sh`'s advisory check on the `audit_verdict`/`audit_override` entry fields |
| Informal planner verdict | `context/formats/return-metadata-file.md`'s `needs_research` status value | A single status enum member: the planner declined to plan and asks for research | `skill-base.sh`, `orchestrate-recover-outcome.sh`'s recovery arm |
| **Route verdict** (this file) | `context/contracts/route-verdict.md` | A structured `{verdict, rationale, evidence[], condition?}` object ending a research or plan round | `.return-meta.json`'s `next` key; `specs/state.json`'s `route_verdict`/`route_verdict_history` task-entry fields |

Every identifier this contract introduces is spelled `route_verdict` (snake_case field/variable
names) or `route-verdict` (kebab-case file/doc names), never bare "verdict" — the same
disambiguation discipline `return-metadata-file.md` already applies to "status"/"completed".

## The Two Closed Sets

### Research-round verdict set (five members)

Ends every research round. A research-round return may carry only a value from this set.

| Value | Meaning |
|-------|---------|
| `needs_more_research` | The research round could not produce a sufficient report; another research round is needed before planning |
| `implement_direct` | Skip planning entirely; the research report itself is the implementer's spec |
| `light_plan` | A single-phase or near-trivial plan suffices |
| `phased_plan` | A multi-phase plan with explicit phase dependencies and waves is warranted |
| `divide` | The task should be split into child tasks before further research or planning |

### Plan-round verdict set (six members)

Ends every plan round. A plan-round return may carry only a value from this set.

| Value | Meaning |
|-------|---------|
| `research` | The plan round needs to go back to research (a premise could not be settled at plan time) |
| `probe` | One cheap, bounded question needs answering before planning can proceed |
| `revise` | The existing plan needs a new version rather than a fresh one |
| `divide` | The task should be split into child tasks |
| `hold_until` | The plan round pauses until a named, machine-checkable (or explicitly human-only) condition is met — see `## The hold_until Condition Vocabulary` below |
| `implement` | The plan is ready; proceed to implementation |

### The wrong-set rule

A research-round return may carry only a research-set value; a plan-round return may carry only
a plan-set value. `divide` is the one value that is a member of **both** sets — the only verdict
with no wrong-set rejection case. Every other value belongs to exactly one set, and a validator
checking a return's verdict against its own round's set (never the other round's set) is
checking the wrong-set rule.

### Write-time validation surface

The wrong-set rule is enforced twice, at two different points in the same call chain, for two
different reasons. `update-task-status.sh`'s `--route-verdict` validation block is the fatal
backstop: it runs unconditionally, before any state-write call, and `exit 1`s on a wrong-set
value with no write of any kind performed. That gate is correct and is never weakened — it is
the right behavior for a hypothetical future caller that passes it a bad value directly.

The surface that owns write-time validation in the live system is `skill-base.sh`'s
`skill_postflight_update` — specifically its `_skill_route_verdict_precheck` helper, called at
both of the function's two `next`-read sites (the `researched|planned|implemented` arm and the
`needs_research` arm) immediately before either site builds its own `--route-verdict` argument.
This is the sole mechanical chokepoint between a dispatched agent's write to `.return-meta.json`
and the fatal gate above: every `--route-verdict` forward in the entire extension passes through
it, independent of whether the dispatching agent self-checks its own output.

A refusal at this surface degrades rather than aborts: it logs a named, non-blocking warning
identifying the wrong-set rule and the writing surface, records a `RETURN_META_SCHEMA_VIOLATION`
defect for durable visibility, and omits `--route-verdict`/`--dispatch-seq` from the call it
makes — the status-transition write in that same call then proceeds unconditionally. A route
verdict is advisory routing metadata; a status transition records that a dispatch's work
finished. The two concerns stay coupled in one call to `update-task-status.sh` (splitting them
into two separate invocations would trade this hazard for a worse one — see that script's own
atomic `route_verdict`-plus-status `state-write.sh` filter), but a refusal of the first must
never cost the second. Before this surface existed, it did: a wrong-set verdict's `exit 1` fired
inside `update-task-status.sh`'s eager flag-parsing section, ahead of its own status-transition
write logic, so a refused verdict took an otherwise-clean status transition down with it.

### The creation-time narrowing of the research set

A third producer — task creation itself (`/task`, `/meta`, `/spawn`) — may record a route
verdict before any research or plan round has run. This is not a third closed set: it is a
three-member **narrowing** of the research-round set above, covering only its accelerating
members.

| Value | Meaning |
|-------|---------|
| `implement_direct` | The description is itself a complete, self-contained work list for a small, single-area change |
| `light_plan` | The description is self-contained but needs edit sites named before implementation |
| `phased_plan` | The description is self-contained and has a real dependency order across phases |

Two research-round members are deliberately excluded from the creation-time set:

- `needs_more_research` — a creation-time proposal of this value is not a free no-op. Accepting
  it would consume one `effort_budget` research round and one `depth_budget` override to produce
  exactly the group a created task already starts in. Absence of a creation-time `route_verdict`
  on a created task already means "start at research" — this is the documented default, and
  needs no field to express.
- `divide` — at creation time the three creation sites are already creating tasks, so "divide
  this task" is expressible by creating the children directly, with no benefit from a verdict
  that reaches the same outcome a step later.

Both exclusions are enforced at the write layer (the creation-safe write primitive on
`state-write.sh`), not merely documented here.

## The Verdict Payload

Every route verdict is carried as an object with this shape:

```json
{
  "verdict": "<one value from the set matching this round's phase>",
  "rationale": "<one-line, non-empty string stating why this verdict>",
  "evidence": ["<signal 1 that produced this verdict>", "<signal 2>"],
  "condition": { }
}
```

- `verdict` (string, required): exactly one member of the set matching the round that produced
  it (research-round set for a research return, plan-round set for a plan return).
- `rationale` (string, required): one line, non-empty.
- `evidence` (array, required): the signals that produced the verdict — may be empty but must be
  present as an array.
- `condition` (object): required when and only when `verdict` is `hold_until`; absent for every
  other verdict value, including `divide`'s shared membership in both sets.

`scripts/lib/route-verdict-vocabulary.sh` (defined in this series' next phase) is the sole
executable anchor for both sets and the wrong-set predicate; no validator or consumer holds a
private copy.

### The probe question field

`question` (string) is a documented-optional key on the verdict payload, permitted only when
`verdict` is `probe`. It carries the single bounded question a `probe` verdict asks; the aux
dispatch that answers it reads `.question // .rationale`, so a payload carrying only `rationale`
still produces a usable question. `question` is never required: a `probe` verdict accepted
without it degrades to the `rationale` fallback rather than failing validation. `route_verdict`
carries no `additionalProperties` constraint, so this key is already tolerated by every existing
consumer; this subsection documents the key rather than changing what the schema accepts.

### The divide children field

`children` (array of objects) is a documented-optional key on the verdict payload, permitted only
when `verdict` is `divide`. Each entry has the shape `{title, description, task_type?, effort?}`
— the minimum a child task needs at creation time, mirroring `/spawn`'s own proposal shape
without reusing its interactive review stage. A `divide` verdict whose `children` is absent or
empty is refused by name as `route_verdict_policy:divide_without_children`, the same advisory
refusal shape `revise_without_plan` and `implement_direct_no_report` already use. The proposing
agent names every child it wants created; the policy that acts on the verdict is purely
mechanical and proposes no children of its own.

### Divide lineage depth

`split_depth` (integer) is a documented-optional field on `projectEntry`, distinct from
`depth_budget`/`route_verdict_usage.overrides`. Those budget fields count accepted route-verdict
overrides for one task; `split_depth` counts divide-lineage depth instead, inherited as
`parent.split_depth + 1` on each child a `divide` verdict creates, with absence meaning `0`. A
task's own override count says nothing about how many divide generations produced it, so the
budget fields cannot stand in for this field. `MAX_SPLIT_DEPTH` bounds the lineage; a `divide`
verdict accepted against a parent already at the bound is refused by name as
`route_verdict_policy:split_depth_exhausted`.

## The hold_until Condition Vocabulary

`hold_until`'s `condition` field is a closed five-kind set, shape-validated against the table
below and evaluated by `evaluate_hold_until_conditions()` (see the executability paragraph
further down this section). The vocabulary is modelled on
`docs/architecture/handoff-schema.md`'s `blockers[].clears_when` field
(`scripts/lib/transient-blocker-lib.sh`), which already defines exactly the same kind of object
(a bounded, enumerated, read-only predicate stating when a condition is satisfied), but it is a
**separate schema**, not an extension of `clears_when`. `transient-blocker-lib.sh`'s own header
states its invariant plainly: `clears_when` predicates execute nothing. The description's
`hold_until` additionally wants "a command exits 0" as a condition kind, and adding a
command-executing kind to `clears_when` would break that invariant for every consumer that
re-evaluates it every cycle (`orchestrate-triage-classify.sh`). `hold_until` therefore gets its
own closed kind set instead of widening `clears_when`:

| Kind | Required fields | Meaning |
|------|------------------|---------|
| `task_status_is` | `task` (int), `status` (string) | True when the named task reaches the named status — shape-kin to `clears_when`'s own `task_status_is` kind |
| `path_exists` | `path` (repo-root-relative string) | True when the named path exists — the positive counterpart of `clears_when`'s `path_absent` |
| `command_exits_zero` | `command` (string) | True when the named command exits 0 — the one kind `clears_when` deliberately does not carry, because `clears_when`'s own invariant is that it executes nothing |
| `date_after` | `date` (ISO-8601 date string) | True after the named date |
| `human_only` | `note` (string, the condition in prose) | Deliberately not machine-checkable; the condition is satisfied only by a human decision, recorded in `note` |

**Executability difference from `clears_when`, stated explicitly**: `clears_when`'s two kinds
(`task_status_is`, `path_absent`) are both read-only and are re-evaluated every cycle by
`orchestrate-triage-classify.sh` with no execution risk. `hold_until`'s `command_exits_zero` kind
is the one member of either vocabulary that executes something, which is exactly why it lives in
its own schema rather than inside `clears_when`. The evaluator for this vocabulary is
`evaluate_hold_until_conditions()` in `scripts/orchestrate-cycle-plan.sh`, called once per cycle,
outside the route-verdict policy function, for every task carrying a pending
`hold_until_condition`. `task_status_is`, `path_exists`, and `date_after` are read-only checks
against state, the filesystem, and the clock. `command_exits_zero` is the one command-executing
kind: the evaluator resolves `command` against a fixed allowlist root and invokes the
canonicalized result with no shell interpolation and a bounded timeout — see
`context/patterns/hold-until-evaluation.md` for the full allowlist contract. `human_only` is
never evaluated; it surfaces in Needs Attention instead.

`human_only` is declared as the deliberately non-machine-checkable member: a `hold_until`
verdict carrying a `human_only` condition can never be auto-cleared by any evaluator this or a
later task builds; it resumes only when a human acts.

### Relationship to done_when (not unification)

`hold_until`'s condition and SF-1's `done_when` task-model field (`OPTIONAL_TASK_FIELDS` in
`sf1-v2/kernel/src/model/task.ts`) are structurally kin — both are "a condition gates a
transition" — but they gate different transitions. `done_when` declares when a task is
**finished**; `hold_until` declares when a **paused plan round resumes**. This contract notes
the kinship and explicitly declines to unify the two condition schemas in this task.

## Mapping Table: Route Verdict to SF-1 Move

Every route verdict maps onto exactly one SF-1 move, in **two separate columns**, because the
live kernel does not implement the move union the compatibility ruling names. The ruled union
(`vision/design/adaptive-tasks.md`'s ruling AT1, cited by the task description that bound this
contract to it) names seven members: `research | plan | implement | pr | deliver | ask | split`.
The live kernel instead implements:

- `sf1-v2/kernel/src/cycle-plan/policy.ts` exports `type Move` as a five-kind union —
  `dispatch` (carrying a `phase`) | `terminal` | `held` | `to_person` | `skipped` — with
  `MOVE_KINDS = ["dispatch", "terminal", "held", "to_person", "skipped"]`.
- `sf1-v2/kernel/src/admit/types.ts` defines `PHASES = ["research", "plan", "implement"]` (the
  three phases a `dispatch` move can carry).
- `sf1-v2/kernel/src/triage/types.ts` defines
  `GROUPS = ["research", "plan", "implement", "needs_human", "skip", "hold", "terminal"]` — the
  classification vocabulary the kernel's triage layer actually sorts a task into.
- `vision/design/adaptive-tasks.md` itself states, of the one wired policy (`linear`): "It never
  returns `deliver`, `ask` or `split` — those three moves exist in the union for a later policy
  to reach."

No live `split`, `pr`, `deliver`, or `ask` move exists in code today. The table below therefore
carries both columns rather than asserting a single mapping onto a vocabulary the kernel does
not implement.

| Route verdict | Ruled union member (AT1) | Live kernel `GROUPS` member | Tier / qualifier |
|----------------|---------------------------|------------------------------|-------------------|
| `needs_more_research` | `research` | `research` | — |
| `implement_direct` | `implement` | `implement` | `qualifier=no_plan` |
| `light_plan` | `plan` | `plan` | `tier=light` |
| `phased_plan` | `plan` | `plan` | `tier=phased` |
| `divide` (research round) | `split` | `skip` | — |
| `research` (plan round) | `research` | `research` | — |
| `probe` | `research` | `research` | `qualifier=probe` |
| `revise` | `plan` | `plan` | — |
| `divide` (plan round) | `split` | `skip` | — |
| `hold_until` | `ask` | `hold` | per the SF-1 record's held qualifier |
| `implement` (plan round) | `implement` | `implement` | — |

`divide` maps onto the live kernel's `skip` group (not `needs_human`) because the kernel has no
live split machinery; a divided task's children are scheduled through this repository's own
`/spawn`/`/task --expand` machinery, which the kernel's `skip` group — "no phase applies this
cycle and nobody is asked" — classifies correctly for a task that has handed its work elsewhere.
`hold_until` maps onto the live kernel's `hold` group, which the live `Move` union's `held` kind
(carrying an optional `holdReason`) backs directly — unlike `divide`'s ruled-union mapping onto
`split`, this one has a live, wired-up kernel counterpart already.

### deliver has no route verdict mapping

Stated affirmatively, per the research report's recommendation: no route verdict in either set
maps onto `deliver`. `deliver` is reached through SF-1's `done_when` gate (ruling AT5), never
through a dispatched child's `next` proposal — a task becomes deliverable by satisfying its own
completion condition, not by a research or plan round proposing it. The live kernel implements
no `deliver` move at all today, per the `adaptive-tasks.md` citation above.

## Supersession

This contract supersedes the comparison-only scope of
`adaptive_task_orchestration_for_comparison`. That record's abandonment is tracked separately by
the task that owns it; this contract records the supersession in prose only and takes no further
action on it.

## Cross-Harness Safety Ground

The route verdict travels as the optional `next` key on `.return-meta.json`, and the
cross-harness compatibility ground for adding an optional key to that file is already ruled, not
re-derived here: ruling EC1 in `vision/decisions/task-engine-architecture.md` states that
`.return-meta.json` and `.orchestrator-handoff.json` are both in the compatibility contract with
"unknown keys are tolerated." An additive, documented-optional, absent-by-default `next` key is
therefore safe under that existing ruling.

## Verdict-History Bound

A task entry's `route_verdict_history` array is append-only but bounded: the writer trims it to
the last 10 entries. No per-task history-array precedent on a `specs/state.json` entry existed
before this contract, so the bound is set explicitly here rather than left unbounded — an
unbounded history on a long-lived task would otherwise grow `specs/state.json` indefinitely.
Each history entry carries `verdict`, `phase`, `dispatch_seq`, `timestamp`, and `disposition`
(`accepted`, or `refused` paired with the refusing gate's name). See
`context/reference/state-management-schema.md`'s Route Verdict Field section for the full field
definition and the overwrite-current/append-history asymmetry (`route_verdict` is overwritten;
`route_verdict_history` is appended to and trimmed).

**Refusal disposition shape**: a refused entry's `disposition` is the string
`refused:<gate-name>`, naming the refusing gate inline (e.g. `refused:route_verdict_policy:probe_unsupported`).
This introduces no new history-entry key — the gate name lives inside the existing `disposition`
string, so `disposition`'s required-key membership in the set above is unchanged. See
`context/reference/state-management-schema.md`'s Route Verdict Budget Fields subsection for the
`effort_budget`/`depth_budget`/`route_verdict_usage` fields a refusal gate reads and writes
alongside this disposition.

**A second producer: creation-time writes.** `update-task-status.sh --route-verdict` is the
postflight-only writer for a research- or plan-round verdict. Task creation (`/task`, `/meta`,
`/spawn`) writes a second, narrower kind of history entry through its own creation-safe write
primitive on `state-write.sh`, synthesizing a fixed, deliberate sentinel pair rather than a real
dispatch sequence number: `phase: "creation"` and `dispatch_seq: 0`. This sentinel pair can never
collide with a real round's history entry, because every real `dispatch_seq` is minted starting
from 1 — `0` is not a value any dispatch ever receives, so it is reserved, by construction, for
the creation-time producer alone.

## Cross-Harness Round-Trip Fixture

A complete `specs/state.json` task entry carrying `route_verdict` and a two-entry
`route_verdict_history`, shown verbatim, demonstrating the shape this contract defines:

```json
{
  "id": 9001,
  "title": "Example task carrying a route verdict",
  "status": "planned",
  "task_type": "meta",
  "route_verdict": {
    "verdict": "implement",
    "rationale": "Plan is complete and every phase is scoped.",
    "evidence": ["all six phases verified", "no open premise"]
  },
  "route_verdict_history": [
    {
      "verdict": "phased_plan",
      "phase": "research",
      "dispatch_seq": 3,
      "timestamp": "2026-12-01T00:00:00Z",
      "disposition": "accepted"
    },
    {
      "verdict": "implement",
      "phase": "plan",
      "dispatch_seq": 6,
      "timestamp": "2026-12-05T00:00:00Z",
      "disposition": "accepted"
    }
  ]
}
```

**Mechanical ground for no-field-lost, by citation, not assertion.** Confirmed by direct source
read earlier in this same task's own execution (2026-12-06, during this task's Phase 1 dispatch):
`sf1-v2/kernel/src/model/task.ts`'s header stated "Every object schema here is open: a key the
kernel does not know stays on the value and is written back untouched," and `TaskSchema` was
declared `passthrough(...)` in that same file. `sf1-v2/kernel/src/child/state.ts`'s `stateRead`
function, under its default `view: "task"`, returned the parsed task entry produced by that open
schema — so a task entry carrying `route_verdict` and `route_verdict_history` survives the
reader with no field lost as a property of the schema layer itself, not as an accident of this
particular fixture.

`OPTIONAL_TASK_FIELDS` in that same `task.ts`, read at the same time, already carried
`done_when`, `effort_budget`, and `depth_budget` — none of them `next`. No `next` field existed
on the task model at that reading: the route verdict travels on the return surfaces
(`.return-meta.json`'s `next` key, mirrored optionally on `.orchestrator-handoff.json`) and
lands on `specs/state.json`'s task entry as `route_verdict`/`route_verdict_history`, never as a
task-model field the kernel itself interprets.

**Volatility note, recorded rather than silently re-asserted.** Re-attempting this same read at
this task's own Phase 6 (hours later, same day) found `sf1-v2/kernel/src/` absent from the
external `sf1-engine` checkout entirely — that whole `sf1-v2/kernel/` directory is untracked by
that repository's own git history (confirmed via `git status`), so its presence or absence at
any given moment reflects that repository's own unrelated, concurrent build/worktree state, not
a change to the kernel's actual design. This volatility is exactly why the plan's own Decision
chose the documented-fixture route over a live dependency on invoking the kernel's CLI: a
criterion that could only be discharged by re-reading that external tree at an arbitrary later
moment would have been unreliable by construction, as this same-day disappearance demonstrates
directly. The citations above are retained as a dated, firsthand reading rather than deleted or
re-derived against a currently-absent tree.

An optional, explicitly non-load-bearing, read-only `bun`-driven confirmation against an
isolated copy of a verdict-carrying state fixture was not attempted at Phase 6 for the same
reason: the kernel source tree the confirmation would exercise is the one found absent above.
Its outcome, whichever way it would have come out, would not change this section's conclusion,
because the `passthrough` citation above — read firsthand, dated, and cited by file and quoted
header sentence — is the actual evidence for the no-field-lost claim.
