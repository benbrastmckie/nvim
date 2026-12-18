# /orchestrate State Machine Specification

**Status**: Current architecture — result of the unified workflow refactor's /orchestrate state machine component.

**See Also**: `handoff-schema.md`

---

## Overview

The `/orchestrate` command runs a fire-and-forget autonomous loop that drives one or more tasks
through their full lifecycle (research → plan → implement → complete) without user confirmation
between phases. The state machine is implemented inside `skill-orchestrate` (Pattern C:
Orchestrator/Routing skill) as a single four-move loop — see "The Orchestration Loop
(Batch-of-One and Multi-Task)" below — driven by `orchestrate-cycle-plan.sh`,
`orchestrate-build-dispatch.sh`, and `orchestrate-cycle-postflight.sh`. A batch of one task is not
a special case: it is the same loop with `task_numbers` of length one.

---

## Complete State Table

| State | Detected By | Action | Success Next | Failure Next |
|-------|-------------|--------|--------------|--------------|
| `not_started`, no `--fast` (default) | `state.json status = "not_started"`, effort ≠ `fast` | `dispatch(research, task_n)` — research-first default: an un-researched task is researched before it is planned (see "The `needs_research` Fork" below, now the `--fast` escape hatch, for how the prior plan-first default is still reachable) | `researching` | increment cycle, loop |
| `not_started`, `--fast` | `state.json status = "not_started"`, effort = `fast` | `dispatch(plan, task_n)` — `--fast` preserves the pre-research-first plan-first behavior: the planner itself requests a research phase via a `needs_research` verdict when the description does not suffice (see the `needs_research` fork footnote below) | `planned` | increment cycle, loop |
| `researching` | `status = "researching"` | `dispatch(research, task_n)` — the resting state for BOTH the research-first default's direct `not_started → research` dispatch and a planner's `needs_research` verdict reached under `--fast` (`postflight:needs_research`, see the `needs_research` fork footnote below) — the same resting state, reused rather than minting a new one. `--fast` never skips a research phase already in flight or explicitly requested: only `not_started`'s OWN routing reads effort. Also still reachable from a dead prior session's stale lock (see "Convergence: `researching`/`planning` Dispatch Rather Than Exit" below) | `researched` | increment cycle, loop |
| `researched` | `status = "researched"` | `dispatch(plan, task_n)` | `planned` | increment cycle, loop |
| `planning` | `status = "planning"` | `dispatch(plan, task_n)` — CONVERGED with `researched` (see "Convergence: `researching`/`planning` Dispatch Rather Than Exit" below) | `planned` | increment cycle, loop |
| `planned` | `status = "planned"` | `dispatch(implement, task_n, orchestrator_mode=true)` | `implemented` | check blockers |
| `implementing` | `status = "implementing"` | `dispatch(implement, task_n, orchestrator_mode=true)` — resume | `implemented` | check blockers |
| `partial` (with handoff) | `.orchestrator-handoff.json` has a continuation pointer in either accepted form — nested `continuation_context.handoff_path` or flat top-level `continuation_path` (see `docs/architecture/handoff-schema.md`'s "Two Accepted Forms") | `dispatch(implement, task_n, continuation_context, orchestrator_mode=true)` (normalized to `{ handoff_path, orchestrator_mode: true }`) | `implemented` | check blockers |
| `partial` (with blockers) | `.orchestrator-handoff.json` has non-empty `blockers` array | `dispatch_blocker_escalation()` → revise → implement | `implemented` | increment cycle |
| `partial` (no handoff, cycle limit) | `sum(cycle_counts) >= BATCH_CYCLE_BUDGET` — the shared batch-wide pool, never a single task's own `cycle_count` against its own slice (see "MAX_CYCLES Enforcement" below) | Report state, exit | — | — |
| `partial` (infra cap) | `infra_failures >= MAX_INFRA_FAILURES` | Report connectivity issue, exit | — | — |
| `blocked`, discharged | `status = "blocked"`, all `dependencies[]` reached `status: "completed"`, and handoff carries no blockers | `dispatch(<phase>, task_n)` where `<phase>` is named by `previous_status` (research/plan/implement) -- EXCEPT when `previous_status` routes to `implement` and this task still carries an outstanding `blocker-research` obligation (`aux_pending[t].kind == "blocker-research"`), in which case the post-triage override in `orchestrate-cycle-plan.sh` withholds the implement dispatch and routes to `needs_human` instead, naming the outstanding obligation; an explicit forcing flag still admits one dispatch past this override, logged as an audible bypass rather than granted silently | `researched`/`planned`/`implemented`, or `needs_human` when withheld | increment cycle |
| `blocked`, not discharged | `status = "blocked"`, and a dependency is outstanding, empty `dependencies[]`, a dependency is stuck non-completed-terminal, handoff blockers are present, or `previous_status` is missing | Read blockers from `state.json`, `dispatch_blocker_escalation()` | `planned` | increment cycle |
| `completed` | `status = "completed"` | Report success, exit | — | — |
| `abandoned` | `status = "abandoned"` | Report abandoned status, exit | — | — |
| `expanded` | `status = "expanded"` | Report expanded status, exit | — | — |

Each `dispatch(...)` call in the table above now performs the preflight status transition (to
`researching`/`planning`/`implementing`) immediately before invoking the Agent tool, so these
in-flight states are entered during the work window rather than only after the dispatch returns.
This is implemented via `skill_preflight_update()` (see `.claude/scripts/skill-base.sh`), called
from `orchestrate-cycle-plan.sh`'s own per-task live-dispatch loop — covering both effort modes
and every batch size uniformly, since the four-move loop rewrite deleted the single-task engine's
former "Stage 4: State Handlers" section entirely and consolidated per-task dispatch preflight
into this one script call site — immediately before that task's corresponding Agent dispatch
(composed in `skill-orchestrate/SKILL.md`'s Move 2), mirroring the `skill_postflight_update()`
call `orchestrate-cycle-postflight.sh` makes (Move 3) after the dispatch returns.

### Convergence: `researching`/`planning` Dispatch Rather Than Exit

The single-task engine's `researching` and `planning` state handlers (deleted along with the rest
of that engine by the four-move loop rewrite) exited the whole invocation with a warning
("another session is actively researching/planning — wait and re-run"), under the premise that a
live sibling session owned the in-flight work. That premise was already provably false whenever
those handlers were reachable at all, and the one surviving engine's design (see "Dependency
Gating Model" below) never re-introduces it: a task's own status among
`{researching, planning, ...}` never by itself removes it from eligibility, and
`orchestrate-cycle-plan.sh`'s per-task `task-lock.sh acquire` reclaims a stale lock (left behind
by a dead prior session) with a warning rather than refusing — a task stranded in `researching` or
`planning` is re-classified and re-dispatched (research or plan, respectively) exactly like any
other non-terminal status, never treated as a reason to exit. A task genuinely in flight under a
FRESH foreign lock is still never concurrently dispatched: the acquire refuses (exit 1) and the
task is deferred to a later cycle, never excluded and never added to `failed_tasks`.

The `partial` no-handoff/no-blockers sub-state (a normal shape for a base-mode dispatch, which
never writes a handoff) now dispatches `implement` on every cycle where budget remains, sourcing
resume context from the prior dispatch's `.return-meta.json`; the `partial` (no handoff, cycle
limit) row above is reached through the same generic end-of-cycle check that governs every other
non-terminating row, not through a dedicated early exit.

### The `needs_research` Fork (the `--fast` Escape Hatch)

The DEFAULT lifecycle is `research → plan → implement`: a fresh (`not_started`) task, with no
`--fast` on the invocation, dispatches straight to RESEARCH — no planner assessment step runs
first. This is the research-first default the classifier's `not_started` row encodes (see
`orchestrate-triage-classify.sh`'s own header table and the "Complete State Table" above).

`--fast` inverts this for that one invocation: a `not_started` task dispatches straight to the
PLANNER instead, exactly as the (now-retired) research-on-demand default did. The planner opens
with an assessment step (`agents/planner-agent.md`) — if the task description plus what it can
read in the codebase suffices to write a plan meeting `plan-format.md`, it plans normally
(`planned`, converging with the ordinary `researched → dispatch(plan) → planned` row above). If
not, it writes NO plan and returns `status: needs_research` in its `.return-meta.json`, carrying
a focused `research_questions` array naming what a research phase must establish. This verdict is
`--fast`'s safety net: skipping the default research phase never strands a task whose description
genuinely does not suffice — the planner can still send it to research.

`orchestrate-cycle-postflight.sh` resolves a `needs_research` outcome to its OWN verdict
(`verdict=needs_research`, `halt=false` — never the off-schema catch-all) and writes state.json
status `researching` — the SAME resting state `preflight:research` already produces for the
research-first default's own direct dispatch, reusing the existing
`researching → dispatch(research)` classifier row rather than minting a new one — plus the
`research_questions` array (see `context/reference/state-management-schema.md`'s Research
Questions Field). The NEXT cycle's classifier therefore routes the task to `research` exactly as
it would for the research-first default's own `not_started`-turned-`researching` task;
`orchestrate-cycle-plan.sh` reads the persisted `research_questions`, joins them into a single
string, and composes it with any user-typed `focus_prompt` (the `$2+` text from the
`/orchestrate` command line — see `commands/orchestrate.md`) into ONE `--focus` value passed to
`orchestrate-build-dispatch.sh` (an already-built, already phase-gated flag — no change needed
inside that script): when `focus_prompt` is non-empty, the composed value is two labelled
segments joined by a newline — `From the user: <focus_prompt>` first, then
`Research questions: <joined research_questions>` — so neither source silently replaces the
other; when `focus_prompt` is empty, the composed value is the bare joined
`research_questions` string with no label (byte-for-byte identical to the no-user-focus case).
Either way the research agent's dispatch file carries a `User focus:` block naming exactly what
to answer. Once research completes (`researched`), the task proceeds to `plan` as normal.

The `needs_research` verdict is NOT unreachable on the research-first default path either: a
plan dispatch with no research artifact still arises from a forced `--plan`/`--force-phases plan`
round, or from a `planning` status stranded by a dead session. `planner-agent.md`'s assessment
step skips itself whenever a `research_path` is present, so the ordinary research-first path
(`research` → report → `plan`) never triggers it — the planner already has what it needs.

`--research` (the phase-forcing flag) is independent of BOTH the default and `--fast`: it forces
the research phase first on a fresh task through the existing `force_phases_remaining` queue,
overriding the classifier's effort-conditional default outright, and bypasses the planner's
assessment entirely. A task that already has a report is never asked again (the planner's
assessment step only fires when no report exists for the current round). `--hard` is explicitly
NOT `--fast`: only the literal effort value `fast` alters `not_started` routing, so `--hard`
keeps the research-first default.

---

## Route-Verdict Policy: Mapping a Stored Verdict to the Next Dispatch

A task's already-persisted `route_verdict` (`specs/state.json`, written by a research or plan
round's `.return-meta.json` `next` key through `update-task-status.sh`'s `--route-verdict=`
flag — see `context/contracts/route-verdict.md` for the two closed verdict sets) is consumed by
one named function, `apply_route_verdict_policy`, inside `orchestrate-cycle-plan.sh`'s decision
pass.

**A second producer: creation-time writes.** Task creation (`/task`, `/meta`, `/spawn`) may
write a `route_verdict` before any research or plan round has run, through
`state-write.sh --route-verdict-creation=<json>` — the creation-safe, validated, BINDING write
primitive described in `context/contracts/route-verdict.md`'s creation-time narrowing
subsection. This write synthesizes a fixed, deliberate sentinel pair rather than a real dispatch
sequence number: `phase: "creation"` and `dispatch_seq: 0`. `apply_route_verdict_policy` consumes
a creation-time verdict with **no phase gate of its own** — the `verdict_seq` resolution below
already admits `dispatch_seq: 0` as a real (if sentinel) sequence value, because jq's `//`
substitutes only on `null`/`false`, so `0` survives and is never mistaken for an unresolvable
seq. Only three research-round values are legal at creation time (`implement_direct`,
`light_plan`, `phased_plan` — a narrowing of the research-round set; `needs_more_research` and
`divide` are refused at the write layer itself, before this function ever sees them), and the
`implement_direct` admission gate below branches on `rphase == "creation"` to use the task's own
description as its spec source instead of a research report.

The function lives in the POST-TRIAGE seam, placed strictly AFTER the existing
blocker-research override (the one that withholds implement readmission while a
blocker-research obligation is outstanding) and strictly BEFORE the per-task `force_phases`
consumption step, so an explicit `/orchestrate --research|--plan|--implement` forcing flag
structurally bypasses it exactly as it already bypasses the blocker-research override — the
forced branch never consults `triage_group[$t]` at all. It reads only `specs/state.json` (the
task's own `route_verdict`, `route_verdict_history`, `effort_budget`, `depth_budget`,
`route_verdict_usage`) plus this invocation's own multi-task state file; it never edits
`orchestrate-triage-classify.sh`'s live routing table or the degraded fallback table beside it —
both stay byte-identical for the no-verdict case, which is every task today (no agent emits a
`route_verdict` yet).

**No-verdict short-circuit and the `needs_human` carve-out.** When a task carries no
`route_verdict`, the function returns immediately, leaving `triage_group[$t]` and
`triage_reason[$t]` exactly as the classifier (or its degraded fallback) set them — this is the
invariant that makes "with no verdict written, every orchestration suite passes unchanged" true.
A `needs_human` group is never overridden by a verdict either, unconditionally: the
blocker-research withhold (or `orchestrate-triage-classify.sh`'s own `blocked`-discharge arm)
already takes precedence, and a verdict is never allowed to re-admit a task that withhold just
excluded.

**Once-only consumption.** The function acts on a verdict only when
`route_verdict_usage.consumed_seq` is absent or strictly less than `verdict_seq` (the
`dispatch_seq` of `route_verdict_history`'s last entry) — so the SAME verdict is never
re-proposed, accepted or refused, on a later cycle. When `verdict_seq` cannot be resolved
(history absent, or its last entry carries no `dispatch_seq`), the proposal is refused by name
under `route_verdict_policy:unresolvable_verdict_seq` rather than retried forever.

**The verdict-to-override mapping.** Every verdict value is sourced from
`scripts/lib/route-verdict-vocabulary.sh` (never hardcoded), keyed off the round that produced it
(`route_verdict_history`'s last entry's own `phase` field, `research` or `plan`):

| Verdict | Round | Mapped group | Additional signal |
|---|---|---|---|
| `needs_more_research` | research | `research` | — |
| `research` | plan | `research` | — |
| `implement_direct` | research | `implement` | `route_spec_from_report[$t]=true` |
| `implement_direct` | creation | `implement` | `route_spec_from_description[$t]=true` (spec-sources the task's own description, never a report; mutually exclusive with the research-round row above by construction) |
| `light_plan` | research | `plan` | `route_plan_tier[$t]=light` |
| `phased_plan` | research | `plan` | `route_plan_tier[$t]=phased` |
| `revise` | plan | `plan` | (unchanged group; `resolve_agent`'s plan arm already selects `reviser-agent` when a plan artifact exists) |
| `implement` | plan | `implement` | — |
| `probe` | either | refused by name (`:probe_unsupported`) | no override |
| `divide` | either | refused by name (`:divide_unsupported`) | no override |
| `hold_until` | plan | refused by name (`:hold_until_unsupported`) | no override |

`implement_direct`'s `route_spec_from_report[$t]` (research-round) / `route_spec_from_description[$t]`
(creation-round) and `light_plan`/`phased_plan`'s `route_plan_tier[$t]` are forwarded,
empty-value-skips-flag, into `orchestrate-build-dispatch.sh`'s `--spec-from-report` /
`--spec-from-description` / `--plan-tier light|phased` flags from `orchestrate-cycle-plan.sh`'s
own `build_args` block. `--spec-from-report` and `--spec-from-description` are mutually
exclusive per dispatch: `orchestrate-build-dispatch.sh` refuses loudly (exit 2) if both are ever
given together, which cannot happen in practice since the case arm above never sets both
`route_spec_from_report[$t]` and `route_spec_from_description[$t]` for the same task.

**Budget fields: documented-optional, absence-means-default, never zero.** `effort_budget`
(default `3`) bounds accepted back-to-research overrides (`needs_more_research`, or the
plan-round `research` verdict); `depth_budget` (default `6`) bounds accepted overrides of any
kind. `route_verdict_usage` (`{research_rounds, overrides, consumed_seq}`) is the policy's own
durable per-task counter object. An absent `effort_budget`/`depth_budget` on a pre-existing task
entry reads as its documented default, never as an exhausted budget. See
`context/reference/state-management-schema.md`'s Route Verdict Budget Fields subsection for the
full field definitions.

**Admission and the budget gates, applied in order before an accept:**
1. Effort-budget gate (`route_verdict_policy:effort_budget_exhausted`) — refuses a back-to-research
   override once `route_verdict_usage.research_rounds` already meets or exceeds `effort_budget`.
2. Depth-budget gate (`route_verdict_policy:depth_budget_exhausted`) — refuses ANY override once
   `route_verdict_usage.overrides` already meets or exceeds `depth_budget`.
3. `implement_direct` admission — two distinct outcomes depending on which round produced the
   verdict, never conflated:
   - Research-round (`route_verdict_policy:implement_direct_no_report`) — refuses when the task
     directory holds no `reports/*.md`: an implement dispatch composed with the research report
     as its spec cannot be built without one. The pre-existing forced-implement no-plan gate
     elsewhere in this script is NOT edited; this is the concrete form of "a plan OR an accepted
     `implement_direct` verdict."
   - Creation-round (`route_verdict_policy:implement_direct_no_spec_source`) — the report count
     is not consulted at all for this branch; instead the task's own `.description` must be
     present and above a minimum substantive length, or the verdict is refused under this
     distinct gate name. The two refusals have different remedies (produce a research report vs.
     write a substantive description) and stay distinguishable in `route_verdict_history`'s
     `disposition` string and in the cycle's stderr line. This is Decision 6's counterweight to
     a wrong creation-time estimate skipping research on something that needed it: the composed
     dispatch's "## Spec (No Plan — Description)" section states that no research round validated
     any claim the description makes about current code, and that the implementer owes premise
     re-validation against live state before acting on any such claim.
4. `revise` advisory (`route_verdict_policy:revise_without_plan`) — the resulting group is `plan`
   either way, so the refusal is recorded for audit and the default move is taken; the group is
   never changed by this one.

**The single refusal writer.** Every refusal — the three unsupported-move gates, the
unresolvable-seq case, and the four gates above — is recorded through one function,
`route_verdict_policy_refuse`, which: appends one `route_verdict_history` entry with
`disposition` set to `refused:<gate-name>` (Pinned in `context/contracts/route-verdict.md`'s
Verdict-History Bound section; no new history-entry key is introduced, so
`validate-state.sh`'s Check 15 required-key set is unchanged), trimmed to the same last-10 bound
the accept path uses; sets `route_verdict_usage.consumed_seq` so the refused verdict is never
re-proposed; mirrors the refusal into the multi-task state file's `route_verdicts` array (see the
`mt_state_file` Field Reference below); leaves `triage_group[$t]` exactly as the classifier set
it — the refusal is audit trail, never itself a routing decision; and emits one `[orchestrate]
ROUTE-VERDICT REFUSED` stderr line naming the task, the verdict, the round, and the refusing
gate, so the refusal is audible in the cycle's own output. Every accept is mirrored into the same
`route_verdicts` array with `disposition: "accepted"`, and both the accept and refusal paths'
own `specs/state.json` writes are skipped under `--dry-run` — the in-memory
`triage_group`/`triage_reason`/`route_verdicts` overrides stay unconditional so a `--dry-run`
preview is still accurate, but neither path ever persists under a dry run, matching every other
mutation in this script.

**No-verdict invariance, pinned by an explicit fixture.** A task entry carrying none of
`route_verdict`, `route_verdict_history`, `effort_budget`, `depth_budget`, or
`route_verdict_usage` produces a decision pass and a composed dispatch identical to the
pre-policy behavior — asserted directly by an explicit suite case
(`scripts/tests/test-orchestrate-cycle-plan.sh`), not only by the pre-existing suites staying
green.

### The `--fast` Decision

**`--fast` survives.** Its target end state is an alias that only lowers reasoning effort, never
a routing mechanism in its own right. Its `not_started` plan-first routing row (the inversion of
the research-first default, described above in "The `needs_research` Fork") is deliberately
RETAINED by this policy: removing it would change the behavior the orchestration suites pin, in
direct conflict with the no-verdict invariance just described, and no research agent emits
`implement_direct` yet, so removing it would leave an un-researched task with no fast path at
all. The row is removed only once a research agent actually emits `implement_direct` in
practice — a condition on live agent behavior, not a point in this document's own history.
`scripts/orchestrate-route-verdict-census.sh` is the check site for this condition: it tallies
`route_verdict_history[].verdict` from `specs/state.json` and `specs/archive/state.json` and
reports the condition MET or NOT MET with the observed count, so a future task reads the
condition from that command rather than re-deriving it by hand.

**MEASUREMENT deferral.** The pre-implementation wall-clock share, the plan-size comparison, and
the route-verdict-accuracy figures are taken once a population of non-route-policy-series tasks
has accumulated enough research/plan rounds to be non-degenerate — `orchestrate-route-verdict-census.sh`'s
own tally is where that population's size is read.

**The `needs_research` fork stays live and compatible.** A plan round's `research` verdict
reaches the research group through this SAME policy function (see the mapping table above); the
fork's own mechanism (`orchestrate-cycle-postflight.sh`'s `needs_research` resolution,
`research_questions` composed into `--focus`) is not removed or altered by this policy — the two
mechanisms converge on the same `research` group through two different entry points (the fork's
own status-and-questions path, and an accepted plan-round `research` verdict), never conflicting.

---

## State Transition Diagram (ASCII)

```
               ┌─────────────────────────────────────────┐
               │           /orchestrate start             │
               └─────────────────────────────────────────┘
                                    │
                             read state.json
                                    │
              ┌─────────────────────┼─────────────────────┐
              │                     │                     │
         not_started           researched             planned /
              │                     │               implementing /
        ┌─────┴──────┐              │                  partial
   no --fast      --fast            │                      │
   (DEFAULT)          │             │                      ▼
        │             ▼             ▼               dispatch implement
        ▼        dispatch plan◄─────┘               (orchestrator_mode)
  dispatch             │                                    │
  research   ┌─────────┴─────────┐                          │
        │    │                   │                          │
        │  needs_research     planned                       │
        │    │                   │                          │
        │    ▼                   │                          │
        │  dispatch research     │                          │
        │    │                   │                          │
        ▼    ▼                   │                          │
     researched                  │                          │
        │                        │                          │
        └──────►dispatch plan────┘ (loops back, see below)  │
                     │                                       │
                     ▼                                       │
                  planned ─────────────────────────────────►│
                                                               │
                                        ┌──────────────────┼──────────────────┐
                                        │                  │                  │
                                    success            partial+           partial+
                                        │              handoff            blockers
                                        ▼                  │                  │
                                   completed       re-dispatch            fork research
                                        │          implement               (warm cache)
                                        ▼           with                       │
                                      EXIT       continuation              read findings
                                              context                          │
                                                    │                     dispatch revise
                                                    │                          │
                                                    │                  re-dispatch implement
                                                    │                          │
                                                    └─────────►────────────────┘
                                                                               │
                                                                         cycle_count++
                                                                               │
                                                              ┌────────────────┤
                                                              │                │
                                                       < MAX_CYCLES      >= MAX_CYCLES
                                                              │                │
                                                           loop back         EXIT
                                                          to dispatch      (partial)
```

The `not_started` branch splits on effort: by DEFAULT (no `--fast`) it goes straight to
`dispatch research`, exactly like `researching`; only under `--fast` does it merge into the same
`dispatch plan` node `researched` always uses. Under `--fast`, the planner itself forks back out
to `dispatch research` on a `needs_research` verdict, looping back to `dispatch plan` once
research completes — the same "loops back" arrow the default path's own
`not_started → research → researched → plan` sequence draws, just reached by a different route.
See "The `needs_research` Fork" above for the full narrative.

---

## MAX_CYCLES Enforcement

**Canonical Names**: `PER_TASK_CYCLES` (code: `per_task_max_cycles`) is each batched task's own
contribution to the budget — 5 in base mode, 13 under `--hard`. `BATCH_CYCLE_BUDGET` (code:
`batch_cycle_budget`) is the pool every batched task draws from: `ntasks * PER_TASK_CYCLES`,
unclamped. `MAX_CYCLES` and `MAX_CYCLES_MT`, used elsewhere in this corpus, are names for that
same pool bound, never for the per-task contribution. The eligibility gate tests
`sum(cycle_counts)` against `BATCH_CYCLE_BUDGET`, never a single task's own count against its own
slice. Batch WIDTH is a separate quantity: `MAX_TASKS=8` caps it (see "Batch Size Cap
(MAX_TASKS)" below and `commands/orchestrate.md`'s MAX_TASKS Guard) — the pool arithmetic above
carries no width cap of its own; `MAX_TASKS` is what keeps batch width, and so the pool, bounded.

**`ntasks` is the invocation's registered batch width**: the length of the `task_numbers` array
persisted in the multi-state file by the invocation's first `orchestrate-cycle-plan.sh` call,
which carries the whole batch positionally. It is independent of any one call's positional
count. A rolling-dispatch re-admit call (see "Rolling Dispatch in Move 2/3") names only its
newly-eligible task(s) positionally and is narrower than the batch by design; it reads the same
pool every other call reads and never resizes it. `PER_TASK_CYCLES`, by contrast, is re-derived
on every call from that call's own `--hard` flag, so the pool write is unconditional. A
positional or `--in-flight-tasks` number absent from the registered `task_numbers` draws a
non-fatal stderr warning and leaves the pool unchanged. `orchestrate-cycle-plan.sh`'s
"INVARIANT: the shared work-cycle pool" block is the implementation; its regression group in
`scripts/tests/test-orchestrate-cycle-plan.sh` ("shared pool width is the registered batch,
never one call's positional count") pins it.

```bash
PER_TASK_CYCLES=5       # Each batched task's contribution to the shared work-cycle pool
BATCH_CYCLE_BUDGET=$(( ntasks * PER_TASK_CYCLES ))   # ntasks = registered batch width, never one call's positional count
MAX_INFRA_FAILURES=3    # Maximum corroborated Agent-tool transport/API failures per invocation

# Loop guard file: specs/{NNN}_{SLUG}/.orchestrator-loop-guard
# Schema:
{
  "session_id": "sess_...",
  "cycle_count": 2,
  "max_cycles": 5,
  "infra_failures": 0,
  "max_infra_failures": 3,
  "last_recovered_phases_completed": 2,   # optional; written only by Move 3's recovery grep
  "last_recovered_phases_total": 6,       # optional; written only by Move 3's recovery grep
  "current_state": "planned",
  "started": "2026-05-22T00:00:00Z",
  "last_updated": "2026-05-22T00:30:00Z"
}
```

The two last_recovered_* fields are optional and diagnostic: they appear only after a
missing/stale-handoff recovery event, are read back with a jq default, and never participate in
any cap or status transition.

The loop guard file is created at the start of an `/orchestrate` invocation and updated after each
dispatch cycle, and the file itself persists between conversational turns. `cycle_count`
(the work-cycle budget) is now PER-RUN, not cumulative: it resets to 0 at the start of every
`/orchestrate` invocation regardless of what a prior run left in the durable file (that prior
value is inert historical data, never read or written for budgeting by the batch engine any
more), and the bound — `PER_TASK_CYCLES=5` base, `13` under `--hard`, contributed per batched task
before the pool is summed (not a 2.6x multiplier on a finished single-task budget, though 13/5 is
≈2.6 as a sanity figure) — is enforced strictly WITHIN that one run. There is no override flag to continue past an exhausted per-run budget --
re-invoking `/orchestrate` (a fresh run, hence a fresh zero-valued count) is the ordinary,
explicit way to continue. What DOES genuinely persist and accumulate across invocations is
`dispatch_seq_counter` (never `cycle_count`): a dispatch_seq value must never repeat within a
task across separate runs, so it is durably seeded and flushed on every dispatch regardless of
the per-run budget's own reset.

In a multi-task `/orchestrate` invocation, the per-run budget is enforced as a SHARED, BATCH-WIDE
POOL rather than an isolated per-task counter: `BATCH_CYCLE_BUDGET` above is the whole batch's
allotment, and the eligibility gate tests the SUM of every batched task's own `cycle_counts`
against that one pool, not any single task's count against its own slice. A task may therefore
spend more cycles than its own `PER_TASK_CYCLES` contribution when a sibling needs fewer; the
pool, not the task, is the bound. A single-task invocation is simply the batch-of-one special
case of this same pool — the "N cycles left" framing below reduces to it exactly.

**On cycle limit**: the task is left in `partial` state. The exhaustion belongs to the shared
pool, not to this one task — a sibling's spending can be what reached the bound even when this
task's own count is low; a single-task run is the batch-of-one case where the two readings
coincide. The orchestrator reports: "Task {N} reached MAX_CYCLES limit. Run `/orchestrate {N}`
again to continue, or `/orchestrate {N} --implement` to resume the implement phase manually."

### Infra-Failure vs. Work-Cycle Discrimination

`cycle_count` and `infra_failures` are two separate, independently capped counters. A missing
`.orchestrator-handoff.json` is charged against `cycle_count` (a genuine work cycle) unless BOTH
of two corroborating signals agree the Agent tool call itself failed at the transport/API layer
with no subagent execution at all — in which case it is charged against `infra_failures`
instead, up to `MAX_INFRA_FAILURES`. See
`context/patterns/infra-failure-discrimination.md` for the full two-signal rule, the conservative
"either signal alone charges" default, and the `MAX_CYCLES + MAX_INFRA_FAILURES` worst-case
iteration bound. On reaching `MAX_INFRA_FAILURES`, the orchestrator exits `partial` with a
message distinct from the `MAX_CYCLES` message, so a log reader can tell "connectivity problem"
apart from "ran out of work budget."

### Plan-Size vs. Remaining-Budget Advisory

At admission time, for every implement-phase candidate, the engine also compares the plan's own
remaining phase count against the shared pool's remaining budget and, when the comparison trips a
mode-aware threshold, attaches an advisory to that candidate's dispatch row. This is ADVISORY
ONLY — the same posture `--gate` already documents for itself: it never blocks a dispatch, never
fails one, never downgrades a status, and never alters `dispatch`/`deferred`/`blocked`/`stop` in
any way. Its only visible effects are a purely additive `cycle_budget_advisory` object on the
dispatch row (entirely absent when the threshold does not trip) and a paired `[orchestrate]`
stderr line.

Both operands come from facts this section already defines:

- **Plan-derived remaining phases**: counted from the candidate's own latest plan file's
  `### Phase N:` headings (total minus those already marked `[COMPLETED]`/
  `[COMPLETED WITH EXCLUSIONS]`), never from a handoff — a plan file exists before a task's first
  dispatch, when the signal is most valuable, and a handoff does not. An inconclusive heading
  scan, or a plan with zero conforming headings (or no plan file at all), suppresses the advisory
  rather than firing it; it is never treated as a blocking condition by this mechanism.
- **Remaining shared-pool cycles**: `BATCH_CYCLE_BUDGET - sum(cycle_counts)` — the exact same two
  values the eligibility gate above already reads, so the advisory can never disagree with the
  mechanism that actually enforces the budget.

The threshold is mode-aware: the advisory fires when
`remaining_phases > remaining_cycles * K`, with `K=2` in base mode and `K=1` under `--hard`. This
is a measured, not asserted, choice. Across a 127-task sample of every implement dispatch in this
repository's own history carrying a known plan size, 117 of 127 (92%) completed their entire plan
in a single implement dispatch regardless of phase count, with observed single-dispatch totals
running as high as 10 — a base-mode multiplier of 1 would false-positive on the bulk of ordinary
plans, while 2 lands exactly on the boundary the data supports (a 10-phase plan against a fresh
5-cycle budget does not fire; an 11-phase plan does). Hard mode's per-phase dispatch behavior is
corroborated directly: one 20-phase plan in that same history required 18 implement dispatches
across more than one invocation, with every advance from partway through onward landing at
exactly +1, zero deviation, across 15 consecutive cycles — an observed near-exact 1:1 ratio that
justifies `K=1` with no added slack.

Raw phase count alone is a weak predictor of single- vs. multi-cycle completion — multi-dispatch
totals in the sample overlap substantially with totals that completed in a single dispatch
elsewhere in the same sample, because `phases_total` cannot see the actual scope of work each
phase names. The advisory is therefore a heuristic signal about likely non-completion in one
invocation, never a proof of impossibility, and a future change to `K` should be re-grounded in a
fresh measurement rather than tightened on raw phase count alone.

The two remedies the advisory names are both already-sanctioned: re-invoking `/orchestrate`
starts a fresh run with a fresh zero-valued budget (the ordinary way to continue past this
signal, identical to the remedy for an actual `MAX_CYCLES` stop above), and a plan materially
larger than one run's likely budget may be a candidate for division into smaller tasks. There is
deliberately no proposal to add a budget-override flag here, for the same reason none exists for
the hard `MAX_CYCLES` stop itself: its absence is intentional, not a gap this signal should paper
over.

---

## Unwinding an Unconsumed Dispatch

Move 1 of the lifecycle-cycling loop (see "The Orchestration Loop" below) mutates six things for
one task before any agent ever runs: the preflight `status`/`last_updated`/`session_id` write in
`specs/state.json`, the task lock, the `.dispatch/{seq}.md` file, the durable
`dispatch_seq_counter` and `pending_dispatch` record in `.orchestrator-loop-guard`, and the run's
ephemeral multi-state file. When Move 2 (the Agent call) never runs against that prepared
dispatch — a crash between Move 1 and Move 2, or an operator deciding the prepared round is
unwanted — all six mutations are stranded. `guard-destructive-git.sh` correctly refuses to let
git undo them on a dirty tree (see `context/standards/git-safety.md`'s "Recovering an Unconsumed
Dispatch" subsection), so hand-editing `specs/state.json` was the only option before this script existed.

**`scripts/orchestrate-unwind-dispatch.sh <task_number> --session SID [--dry-run] [--commit]
[--mt-state FILE]`** is the sanctioned recovery path. It reads the task's `pending_dispatch`
record (see `context/standards/orchestrator-runtime-files.md`'s `pending_dispatch` subsection for
the full field list, including the `prior_*` pre-image `orchestrate-cycle-plan.sh` records at
charge time) and either restores every Move 1 mutation exactly, or refuses and touches nothing.

**Refusal gate** (all must hold, or the script exits 2 without touching anything):
- `pending_dispatch` exists and carries the `prior_*` pre-image (a record predating that pre-image
  is a LEGACY record the script refuses to guess at — hand recovery only, no override flag).
- The record's `dispatch_file` is still on disk (the same proof-of-non-consumption
  `orchestrate-cycle-plan.sh`'s own UNCONSUMED DISPATCH REPLAY check uses).
- Neither `.return-meta.json` nor `.orchestrator-handoff.json` is newer than the dispatch file (an
  agent's Stage 0 writes one of these as its first act, so a newer one proves an agent started).
- The state.json entry's CURRENT `session_id` is one this exact dispatch could have written (bare
  `SID` or `SID_<task_number>`) — a different current value means a later run already advanced
  past this dispatch.
- The task lock is absent, stale, or held by `SID` — a FRESH lock held by a different session
  means another run is live right now.

**Run it BEFORE any manual cleanup.** Once the dispatch file is deleted by hand, the script's own
proof-of-non-consumption gate cannot confirm the dispatch was never issued, and it refuses.

**By-hand only, never automatic.** The orchestrate loop never calls this script itself. Three
reasons: (1) the existing UNCONSUMED DISPATCH REPLAY mechanism already gives the automatic answer
to "a prepared dispatch was never consumed" — resume it without re-charging — and an automatic
unwind would act on the identical signal in the opposite (discarding) direction; (2) no liveness
signal distinguishes "the prior session is gone and the dispatch is unwanted" from "the prior
session is about to reach Move 2" beyond lock staleness, which already backs the resume
interpretation instead; (3) discarding a prepared dispatch is the destructive direction and
should stay an explicit operator choice. `skills/skill-orchestrate/SKILL.md`'s Move 1 section
points an operator (or an orchestrating session deliberately abandoning a prepared row at the
user's request) here.

**Distinct from `reconcile-task-status.sh`**: that script demotes a task whose STATUS has gone
stale relative to its own artifacts (a status/artifact mismatch discovered independently of any
particular dispatch). `orchestrate-unwind-dispatch.sh` instead reverses one SPECIFIC prepared
dispatch's own recorded mutations, keyed by its `pending_dispatch` record — it never inspects or
infers from artifact staleness.

**What to run afterwards, when the underlying work was actually already complete.** An unwind is
sometimes run not because the prepared dispatch is unwanted, but because the task's real work
(summary artifact already present, plan phases already closed) finished through some other path
(hand-completion, a since-superseded session) and the stranded Move 1 mutations are simply in the
way. In that specific case — a `summaries/*.md` file already exists for this round — do **not**
follow the unwind with a direct re-run of `orchestrate-cycle-postflight.sh` or with `/orchestrate`
itself. Either one opens a FRESH dispatch window that the task's existing (and still valid)
`.orchestrator-handoff.json`/`.return-meta.json` predate, and `orchestrate-cycle-postflight.sh`'s
own handoff-identity staleness gate (its stale-mtime and `dispatch_seq`-mismatch checks) —
working exactly as designed, against a timestamp the unwind never touches — then rejects that
genuinely-complete outcome as untrustworthy. Observed
concretely: an `ERROR: STALE HANDOFF` notice, a false `verdict: failed` on work that was in fact
complete, a spurious `HANDOFF_STALE_OR_ABSENT` row in `detected_defects` attributed to
`skills/skill-orchestrate/SKILL.md`, and a misleading "orchestration dispatch off-schema" commit.
None of this is a bug in the staleness gate; it is the gate correctly refusing to trust a handoff
that predates the window a fresh dispatch just opened.

This exoneration covers the handoff-**older**-than-minted direction this scenario describes (the
existing handoff's `dispatch_seq` predates the freshly re-opened dispatch's own minted value) — a
still-live predecessor's artifact, not a composition fault, which is exactly why the attribution
above is `skills/skill-orchestrate/SKILL.md`. A handoff **newer** than the cycle's minted value is
a different case: it is attributed instead to
`agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` (the minting/composition site),
because that direction means the dispatch was composed with a seq this cycle's own mint never
produced — a composition/minting-side authoring fault, not a stale predecessor write the gate is
correctly refusing to trust.

The correct replay path is `reconcile-task-status.sh <task_number> <session_id>` — the same
script named in the paragraph immediately above, used here in its OTHER role: reading the task's
already-complete artifacts directly and reconciling `state.json` to match them, without opening a
new dispatch window at all. Run it right after the unwind, in place of a direct postflight/
`/orchestrate` re-run, whenever the artifacts show the work was already done.

---

## Blocker Escalation: 5-Step Sequence

When a dispatch returns with non-empty `blockers` in the orchestrator handoff:

```
Step 1: DETECT
  Read .orchestrator-handoff.json
  blockers = jq -c '.blockers // []' handoff.json
  If blockers array is non-empty: escalate=true

Step 2: RESEARCH FORK (subagent_type: "fork")
  blocker_desc = jq -r '.[0].description' blockers
  Invoke Agent tool:
    subagent_type: "fork"
    prompt: "Research this blocker for task $N: $blocker_desc. Find root cause and solution path."
    context: { task_number, session_id, blocker, orchestrator_mode: false }
  Read .orchestrator-handoff.json → research findings

Step 3: READ FINDINGS
  findings = jq -r '.summary' .orchestrator-handoff.json
  artifact = jq -r '.artifacts[0].path' .orchestrator-handoff.json

Step 4: REVISE PLAN
  Invoke Agent tool:
    subagent_type: "reviser-agent"
    prompt: "Revise plan for task $N to address blocker: $blocker_desc. Findings: $findings"
    context: { task_number, session_id, research_findings, plan_path, orchestrator_mode: false }
  Reviser reads current plan + research findings, writes new plan version

Step 5: RE-DISPATCH IMPLEMENT
  Invoke Agent tool:
    subagent_type: $IMPLEMENT_AGENT  (resolved by task_type inside orchestrate-cycle-plan.sh's resolve_agent())
    prompt: "Implement task $N following the revised plan."
    context: { task_number, session_id, orchestrator_mode: true, plan_path }
  Fresh implementation with revised plan
```

---

## Context Flatness Guarantee

On the normal path the orchestrator never reads `.orchestrator-handoff.json` directly — it never
opens research reports, plan files, implementation summaries, or the raw handoff object for
comprehension during its state machine loop. Instead, after every dispatch (both engines, Move 3)
it invokes `orchestrate-cycle-postflight.sh`, which performs the sanctioned handoff read (gated by
mtime staleness and the `dispatch_seq` identity check) and every recovery fallback internally, and
returns one compact JSON line the lead actually consumes:

```bash
postflight_json=$(bash .claude/scripts/orchestrate-cycle-postflight.sh "$t" \
  --session "$session_id" --state-file specs/state.json --phase "$phase" \
  --task-dir "$task_dir_rel" --task-type "$task_type" --agent "$agent" \
  --plan-path "$plan_path_for_task" --cycle-count "${cycle_count:-0}" \
  --transport-error "${task_transport_error:-false}" --force-invoked "$force")
dispatch_status=$(echo "$postflight_json" | jq -r '.status')
persisted_status=$(echo "$postflight_json" | jq -r '.persisted_status // "unknown"')
verdict=$(echo "$postflight_json" | jq -r '.verdict')
halt=$(echo "$postflight_json" | jq -r '.halt')
```

**`.status` vs. `.persisted_status`** — the postflight JSON carries both, and they mean
different things. `.status` (`dispatch_status` above) is the dispatched agent's own
**self-report**, verbatim from its handoff or a recovered `.return-meta.json`; it is used ONLY
for `SKILL.md`'s Move 3 diagnostic echo — every loop-control decision there keys off
`$verdict`/`$halt`/`$infra_exempt_cycle`, never `$dispatch_status`. `.persisted_status`
(`persisted_status` above) is what `specs/state.json` actually says for this task after this
postflight ran, read fresh at emit time. The two legitimately differ by design — e.g. an
empty-blocker `partial` performs no transition, so `status=partial` while `persisted_status`
stays whatever it already was — and that divergence is documented behavior, not a defect. This
is the full contract text; `SKILL.md`'s Move 3 section carries only a short pointer back here.

Three narrow, grep-only exceptions to "the lead never reads artifact content" are sanctioned
elsewhere in the loop (adversarial-verification grep, next-phase selection grep, and the phase-marker
recovery grep, the last of which lives *inside* `orchestrate-cycle-postflight.sh` itself, not in
the lead); see the exception table in `docs/architecture/handoff-schema.md` for the full
accounting, and `docs/architecture/orchestrate-cycle-postflight.md`'s own
`## Context Flatness: What Each Read Is Bounded To` section for exactly what that script reads on
the lead's behalf (never restated here).

`orchestrate-triage-classify.sh` carries its own, narrower Context Flatness Constraint (stated in
that script's own header): for a `partial`-status candidate, its per-candidate loop reads only
`.orchestrator-handoff.json` and that SAME candidate's own `.plan-revised.json` sentinel — never a
plan, report, or summary file. This is NOT a fourth
grep-only exception to the three above: it is a second BOUNDED JSON READ of the handoff's own
genre (a fixed, small, schema-pinned file at a fixed path — see
`context/patterns/plan-revision-notification.md` for the sentinel's field list), not an
unstructured grep over artifact prose. The read exists to let a fresh `reason: "blocker"` plan
revision — one newer than the handoff file's own mtime — supersede exactly one entry of the
handoff's `blockers | length` for `partial`-branch classification purposes only; the handoff
itself is never rewritten by the aux path that produced the revision (see "What may be charged to
`failed_tasks`, and by whom" above for the companion charge-side exemption, and
`docs/architecture/handoff-schema.md`'s `blockers` section for the full supersession rule).

This budget measures what the lead reads BACK from `orchestrate-cycle-postflight.sh`
(`postflight_json`, above) — it is not a disk-size budget on what that script writes to
`mt_state_file`. A field written to `mt_state_file` from INSIDE
`orchestrate-cycle-postflight.sh`'s own process, on disk, is budget-neutral by construction: the
lead re-reads the whole file only once, at the terminal consolidated-output render step, never
per-cycle, so accumulating a new per-task map entry on every dispatch never touches this figure.
`completed_tasks`, `descriptions`, `current_statuses`, and `task_summaries` are all instances of
this pattern — each grows across the batch's cycles without appearing anywhere in
`postflight_json`.

Per-task-per-cycle growth is a **measured** figure, not an estimate: **995 bytes** (~249 tokens),
produced by `scripts/tests/test-orchestrate-context-growth.sh` — a disposable 3-task fixture cycle
through the real `orchestrate-cycle-plan.sh` / `orchestrate-build-dispatch.sh` /
`orchestrate-cycle-postflight.sh` call graph. Re-run that suite (deterministic; it prints a
`PER_TASK_PER_CYCLE_BYTES:` line) to reproduce or re-derive the number after a future change,
rather than trusting this sentence. The measured total breaks down as: an amortized share of one
`orchestrate-cycle-plan.sh` call's `plan_json` per cycle (210 B/task on a 3-task batch — this
includes real, currently-unfiltered noise from `update-task-status.sh`'s unredirected preflight
`echo`, not just the clean JSON), the Move 2 pointer prompt plus Context object per task (463 B),
and the Move 3 `orchestrate-cycle-postflight.sh` compact JSON per task (322 B).

---

## Example Flows

### Default Flow (research-first)

The DEFAULT lifecycle for any un-researched task, with no `--fast` on the invocation: research
always runs before planning, regardless of how specification-shaped the description looks.

```
Cycle 1: status=not_started → dispatch research (no --fast: research-first default)
         handoff: {status: "researched", summary: "Confirmed the defect and the fix approach..."}
         state.json: status → researched

Cycle 2: status=researched → dispatch plan
         planner's opening assessment finds a report on disk; plans normally
         handoff: {status: "planned", summary: "4-phase plan created..."}
         state.json: status → planned

Cycle 3: status=planned → dispatch implement (orchestrator_mode=true)
         handoff: {status: "implemented", summary: "All 4 phases complete..."}
         state.json: status → completed

EXIT: Task {N} completed successfully.
```

### `--fast` Flow (specification-shaped task, no research needed)

`--fast` reverts to the pre-research-first plan-first behavior for that one invocation: a task
whose description already carries the defect, the evidence, the work list, and the acceptance
bar needs no research phase at all, so skipping the default research phase costs nothing here.

```
Cycle 1: status=not_started → dispatch plan (--fast: research-first default skipped)
         planner's opening assessment: description + codebase reads suffice
         handoff: {status: "planned", summary: "4-phase plan created..."}
         state.json: status → planned

Cycle 2: status=planned → dispatch implement (orchestrator_mode=true)
         handoff: {status: "implemented", summary: "All 4 phases complete..."}
         state.json: status → completed

EXIT: Task {N} completed successfully.
```

### `--fast` + `needs_research` Escape-Hatch Flow

The escape hatch that keeps `--fast` safe: a task whose plan would otherwise rest on guesses
about facts an agent can establish (an external API, an unfamiliar code path, literature) still
reaches research under `--fast` — but only because the PLANNER asked, not because `--fast` was
absent.

```
Cycle 1: status=not_started → dispatch plan (--fast: research-first default skipped)
         planner's opening assessment: description + codebase reads do NOT suffice
         .return-meta.json: {status: "needs_research", artifacts: [],
                              research_questions: ["Does library X expose a streaming API?", ...]}
         postflight: verdict=needs_research, halt=false
         state.json: status → researching, research_questions persisted

Cycle 2: status=researching → dispatch research
         dispatch file carries "User focus: Does library X expose a streaming API?; ..."
         (research_questions joined via --focus, see "The needs_research Fork" above; if a user
         also typed a $2+ focus string on this /orchestrate invocation, the block instead reads
         two labelled lines -- "From the user: <text>" then "Research questions: <joined>" --
         composed, never replacing one with the other)
         handoff: {status: "researched", summary: "Confirmed X's streaming API..."}
         state.json: status → researched

Cycle 3: status=researched → dispatch plan
         planner's opening assessment now succeeds (report on disk)
         handoff: {status: "planned", summary: "4-phase plan created..."}
         state.json: status → planned

Cycle 4: status=planned → dispatch implement (orchestrator_mode=true)
         handoff: {status: "implemented", summary: "All 4 phases complete..."}
         state.json: status → completed

EXIT: Task {N} completed successfully.
```

### Partial Recovery Flow

```
Cycle 1: status=planned → dispatch implement (orchestrator_mode=true)
         Agent context exhausted after phase 2
         Agent writes continuation handoff to handoffs/phase-2-handoff-T.md
         handoff (flat form — what a live H9 hard-mode wrap-up writer actually emits; see
         handoff-schema.md's "Two Accepted Forms"): {
           status: "partial",
           phases_completed: 2,
           phases_total: 4,
           continuation_path: "specs/593_.../handoffs/phase-2-handoff-T.md"
         }

Cycle 2: read continuation_context from handoff
         dispatch implement with continuation_context embedded
         (orchestrator_mode=true preserved in continuation_context)
         handoff: {status: "implemented", phases_completed: 4, phases_total: 4, ...}
         skill_gate_completion_claim(593, 4, 4, ..., "[orchestrate]") → Case 2/3, ALLOW

EXIT: Task {N} completed successfully.
```

### Completion-Claim Refusal Flow

A `status: "implemented"` handoff does not unconditionally flip the task to `completed`.
`orchestrate-cycle-postflight.sh` — the single shared per-task postflight body for every batch
size and effort mode (Move 3) — calls `skill_gate_completion_claim` before the postflight
transition. On a Case 1 (phase accounting present but incomplete) or Case 3 (phase accounting
absent and `plan_markers_verified` not `true`) refusal:

- No status transition happens this cycle — the task stays `implementing`.
- `cycle_count` still increments (the only exemption is a corroborated infra failure).
- The gate has already logged which case fired to stderr.
- The next cycle's Move 1 re-classifies the task from its still-`implementing` status and
  re-dispatches implement against the same plan, which resumes at the first non-completed phase.
- The existing `MAX_CYCLES` (base) / `MAX_CYCLES_MT` (multi-task) caps bound the retry — a
  persistently misreporting agent exits via the cap, not an infinite loop. See
  `handoff-schema.md`'s `plan_markers_verified` section for the full three-case gate contract and
  the four greppable log-line shapes.

### Blocker Escalation Flow

```
Cycle 1: status=planned → dispatch implement (orchestrator_mode=true)
         Implementation stuck: API not responding
         handoff: {
           status: "partial",
           blockers: [{
             description: "API endpoint returns 404; integration pattern unclear",
             phase: "phase-2",
             severity: "hard"
           }]
         }

Cycle 2: BLOCKER ESCALATION
  Step 2: fork research (is_blocker_escalation=true)
          Prompt: "Research: API endpoint 404 — integration pattern for..."
          Returns: {status: "researched", summary: "Found: use /v2 endpoint instead of /v1..."}

  Step 4: dispatch revise
          Prompt: "Revise plan using research findings: [findings text]"
          Returns: new plan version 02_revised-plan.md

  Step 5: re-dispatch implement (orchestrator_mode=true)
          handoff: {status: "implemented", ...}

EXIT: Task {N} completed successfully.
```

---

## The Orchestration Loop (Batch-of-One and Multi-Task)

**This is the sole design.** There is one engine, not two: a single-task-number invocation is
simply a batch of size one through the same lifecycle-cycling loop, dependency-aware gating, and
parallel-dispatch machinery described below. The former single-task state machine (Stages 0-8,
one dedicated stage per lifecycle state) has been deleted outright — it predated the extraction
of `orchestrate-cycle-plan.sh`/`orchestrate-build-dispatch.sh`/`orchestrate-cycle-postflight.sh`
and duplicated logic those three scripts now own for every batch size uniformly. The historical
single-task Complete State Table and transition diagram above remain accurate as a description of
per-task state transitions — every task in a batch still moves through exactly those states — but
the dispatch/postflight mechanics that drive those transitions are the four-move loop below, run
once per cycle across however many tasks the batch contains (one or many), never a parallel or
alternate code path keyed on batch size.

The loop drives every task in the batch through its full lifecycle (research -> plan -> implement
-> completed) using a lifecycle-cycling loop with dependency-aware gating and parallel dispatch.

### Lifecycle-Cycling Loop (the Four-Move Loop's Move 1 and Move 3)

Steps 1-5 below, plus the `cycle_count++`/`MAX_CYCLES_MT` accounting and the inter-cycle redeploy
checkpoint, are not inline `SKILL.md` prose/jq — they are ONE call
to `scripts/orchestrate-cycle-plan.sh`, made once per cycle by the lead (`SKILL.md`'s own text for
this move is that one call plus a loop of at most ten lines composing the batched Agent-tool
message from the script's `dispatch[]` rows — see `SKILL.md`'s "Move 1: Plan the cycle" and
"Move 2: Dispatch" sections). This diagram states the CONCEPTUAL loop shape, unchanged in
behavior since before the single-task engine's deletion; the EXECUTABLE source of truth for steps
1-5/8 is that script's own header comment (`mt_state_file` field list, the bare-vs-suffixed
`session_id` invariant, the `--dry-run` design, and the re-sited budget-guard/redeploy-checkpoint
timing note — the script runs strictly BEFORE its own cycle's Agent dispatches, so its budget
guard sits at the TOP of each invocation and its redeploy checkpoint consumes the PRIOR cycle's
`cycle_modified_files` rather than the current one). Steps 6-7 (read handoffs, per-task
postflight) are `SKILL.md`'s "Move 3: Postflight" section, which delegates the entire per-task
postflight body to `orchestrate-cycle-postflight.sh` (one call per dispatched task, after every
Move 2 Agent call has returned).

```
┌──────────────────────────────────────────────────┐
│         MT Lifecycle-Cycling While Loop          │
│                                                  │
│  ┌─────────────────────────────────────────┐     │
│  │ 1. Refresh statuses from state.json     │     │
│  │    for every task in task_numbers[]     │     │
│  │    [scripts/orchestrate-cycle-plan.sh]  │     │
│  └──────────────────┬──────────────────────┘     │
│                     │                            │
│  ┌──────────────────▼──────────────────────┐     │
│  │ 2. All-terminal check                   │     │
│  │    all tasks in {completed, abandoned,  │     │─── YES ──► EXIT (success)
│  │    expanded, failed_tasks} AND none of  │     │      (unless a forced phase
│  │    those terminal ones has a PENDING    │     │       is pending -- see below)
│  │    FORCED phase?                        │     │
│  │    [scripts/orchestrate-cycle-plan.sh]  │     │
│  └──────────────────┬──────────────────────┘     │
│                     │ NO                         │
│  ┌──────────────────▼──────────────────────┐     │
│  │ 3. Build eligible_tasks[]               │     │
│  │    Filter each task:                    │     │
│  │    (a) not terminal, UNLESS a forced    │     │
│  │        phase is pending for it (an      │     │
│  │        explicit --research/--plan/      │     │
│  │        --implement admits a terminal    │     │
│  │        task; ordinary dispatch never    │     │
│  │        can)                             │     │
│  │    (b) all predecessors terminal        │     │
│  │    (eligibility is not status-gated on  │     │
│  │    an in-flight string -- see Dependency│     │
│  │    Gating Model below)                  │     │
│  │    [scripts/orchestrate-cycle-plan.sh]  │     │
│  └──────────────────┬──────────────────────┘     │
│                     │                            │
│  ┌──────────────────▼──────────────────────┐     │
│  │ 4. No-eligible circuit breaker          │     │
│  │    eligible_tasks[] is empty?           │     │─── YES ──► EXIT (partial)
│  │    [scripts/orchestrate-cycle-plan.sh]  │     │
│  └──────────────────┬──────────────────────┘     │
│                     │ NO                         │
│  ┌──────────────────▼──────────────────────┐     │
│  │ 5. Phase-aware dispatch decision         │     │
│  │    (classification, admission, forced   │     │
│  │    phases, lock probe, dispatch-file     │     │
│  │    build) -- returns dispatch[] rows     │     │
│  │    [scripts/orchestrate-cycle-plan.sh]  │     │
│  │    ─────────────────────────────────    │     │
│  │    Lead issues ALL Agent calls named by │     │
│  │    dispatch[] in ONE message (concurrent│     │
│  │    parallel execution) [SKILL.md]       │     │
│  └──────────────────┬──────────────────────┘     │
│                     │                            │
│  ┌──────────────────▼──────────────────────┐     │
│  │ 6. Read handoffs for every dispatched   │     │
│  │    task (after ALL Agents complete)     │     │
│  │    [SKILL.md Move 2/Move 3]     │     │
│  └──────────────────┬──────────────────────┘     │
│                     │                            │
│  ┌──────────────────▼──────────────────────┐     │
│  │ 7. Per-task postflight                  │     │
│  │    skill_postflight_update + artifact   │     │
│  │    linking + per-task scoped commit +   │     │
│  │    multi-state update                   │     │
│  │    [SKILL.md Move 2/Move 3]     │     │
│  └──────────────────┬──────────────────────┘     │
│                     │                            │
│  ┌──────────────────▼──────────────────────┐     │
│  │ 8. cycle_count++ / MAX_CYCLES_MT guard  │     │─── HIT ──► EXIT (partial)
│  │    + inter-cycle redeploy checkpoint    │     │       (via `stop` on the
│  │    [scripts/orchestrate-cycle-plan.sh,  │     │        NEXT cycle's call)
│  │     at the TOP of the next invocation]  │     │
│  └──────────────────┬──────────────────────┘     │
│                     │                            │
│                     └──────────────────────────► │
│                        (back to step 1)          │
└──────────────────────────────────────────────────┘
```

### Auxiliary Dispatch (`aux_dispatch[]`)

**Added (task that ported single-task's Stage 5a/5b/6 auxiliary flows into the batch engine)**:
alongside step 5's `dispatch[]` rows, `scripts/orchestrate-cycle-plan.sh` emits a SIBLING array,
`aux_dispatch[]`, for `drift-inspection`/`blocker-research`/`plan-revision`/`divergence-audit`
work — single-task's own Stage 5a Drift Inspection, Stage 5b's H5 three-strikes divergence-audit
dispatch, and Stage 6 Blocker Escalation's research-fork/plan-revision steps, each having no
task-type to route by (their agent is FIXED per kind: `fork`, `fork`, `reviser-agent`, or the
task's own already-resolved research agent). The full decision record — why a sibling array
rather than widening `dispatch[]`'s own `phase` vocabulary, the escalation caps
(`MAX_BLOCKER_ESCALATIONS`/`MAX_DRIFT_INSPECTIONS`), the `.blocker-research.json`/
`.drift-inspection.json` chaining into a follow-on `plan-revision` row, and the hard/base-mode
mutual exclusion between `divergence-audit` and `drift-inspection` — lives in that task's own
plan (Decision 2) and in `orchestrate-cycle-plan.sh`'s header comment; it is not restated here.

Dispatch composition mirrors step 5's own `dispatch[]` loop exactly, as a second adjacent loop in
`SKILL.md`'s Move 2 over `aux_dispatch[]` instead: same single-message batching rule, but
`orchestrator_mode: false` and no `handoff_path`. An aux row NEVER reaches Move 3's per-task
postflight and NEVER contributes to `failed_tasks` — its only effect is a written file or a
revised plan for a LATER cycle's `dispatch[]` to pick up.

The hard-mode burnout circuit-breaker (single-task Stage 3b-hard, deleted along with that engine)
has a counterpart in the one surviving engine too, `SKILL.md`'s own Move 1 "Hard-mode burnout
gate" paragraph: the same three self-checks, reused verbatim rather
than duplicated, with the signal-firing action replaced by one call to
`scripts/orchestrate-churn.sh --burnout-signal`.

#### Blocker-Research Carrier Confirmation (Confirm-Then-Clear)

A `blocker-research` signal's `aux_pending[t]` entry is cleared on CONFIRMATION, never at
emission. When a cycle emits a `blocker-research` aux row, `aux_pending[t]` is deliberately left
set; it is cleared only when a LATER cycle finds a parseable `.blocker-research.json` carrier at
that task's own directory (the hop that chains into a `plan-revision` row) or when
`blocker_escalation_count[t]` reaches `MAX_BLOCKER_ESCALATIONS`. This means a `blocker-research`
aux dispatch that returns without writing its carrier does not silently drop the obligation: the
next cycle re-evaluates `aux_pending[t]` and re-emits a fresh `blocker-research` row, up to the
escalation cap. The `blocker-research` aux prompt itself states that the carrier write is
required every time, unconditionally, regardless of what the dispatch's own returned text says —
the follow-on `plan-revision` hop reads only that file.

When the cap is reached with no carrier ever confirmed, the give-up is audible in three places,
not only on stderr: a `blocked[]` row naming the task and the absent carrier path, and a
non-fatal entry in that task's own durable issue log (`issues.jsonl`), alongside the existing
stderr line. A reader of the run's own output can therefore always tell a `blocker-research`
chain that completed (a `plan-revision` row followed) from one that evaporated (a `blocked[]` row
and an issue-log entry at the cap).

#### Implement Readmission Withheld on an Outstanding Blocker-Research Obligation

A candidate that routes to `implement` — including the `blocked`, discharged row's own
`previous_status`-routed readmission above — is withheld and routed to `needs_human` instead
while `aux_pending[t].kind == "blocker-research"` is still set for that task: the
confirm-then-clear obligation described above has not yet been confirmed by a parseable carrier
or capped out. This override sits in `orchestrate-cycle-plan.sh`'s own post-triage seam,
immediately after classification and before `force_phases` consumption, rather than inside
`orchestrate-triage-classify.sh` or its own blocked-discharge arm — that classifier reads only
`specs/state.json` and a candidate's own `.orchestrator-handoff.json`, and never opens the
per-invocation multi-task state file where `aux_pending` lives. Placing the override at the
post-triage seam applies it identically regardless of which classification engine (the live
classifier or its degraded fallback table) produced the base verdict, so neither routing table
itself changes and the two stay in agreement.

An explicit forcing flag (`--research`/`--plan`/`--implement`) still admits exactly one dispatch
past this override, because the forced-phase branch never consults the classified group at all.
That admission is logged as an override, not granted silently: a stderr warning names the task
and the bypassed `blocker-research` obligation whenever a forced implement dispatch proceeds
while one is outstanding.

### Batch Size Cap (MAX_TASKS)

Before entering multi-task dispatch, the batch size is capped at `MAX_TASKS=8`. A request
exceeding it is **trimmed to the first 8 tasks**, with a loud warning that batching proper is not
yet supported:

```bash
task_count=${#validated_tasks[@]}
MAX_TASKS=8
if [ "$task_count" -gt "$MAX_TASKS" ]; then
  echo "[orchestrate] WARNING: $task_count tasks exceeds MAX_TASKS=$MAX_TASKS."
  echo "Batch size $task_count exceeds MAX_TASKS=$MAX_TASKS; running the first $MAX_TASKS tasks only."
  validated_tasks=("${validated_tasks[@]:0:$MAX_TASKS}")
  # Recalculate waves for the trimmed task list
fi
```

### Dependency Gating Model

Tasks progress through lifecycle phases independently. A task becomes eligible when:
1. Its current status is not terminal (`completed`, `abandoned`, `expanded`) and not in
   `failed_tasks` -- **UNLESS an explicit forced phase is pending for it** (`--research`,
   `--plan`, or `--implement` supplied this invocation, or a not-yet-exhausted
   `force_phases_remaining[]` queue seeded by a prior cycle). A terminal task with a pending
   forced phase is admitted to `eligible_tasks` exactly as if it were non-terminal; a terminal
   task with NO pending forced phase is excluded exactly as before. This exemption is narrow and
   opt-in by construction: ordinary (unforced) dispatch can never reach a terminal task, and an
   `/orchestrate` invocation with no forcing flag on a fully terminal set still stops at the
   All-terminal check with `stop_reason: "all_terminal"`, dispatching nothing -- see "Forced
   Phases on a Terminal or Archived Task" below for the full contract, including status
   preservation and archived-task directory resolution.
2. All of its predecessors in the dependency graph are in a terminal state

**Eligibility is NOT status-gated on an in-flight string.** A task's own status among
`{not_started, researched, planned, implementing, partial, researching, planning}` never by
itself removes it from eligibility — concurrency safety is enforced downstream, by locks and
`file_scope` overlap, not by the status string. A task stranded in `researching`/`planning` by a
dead prior session's stale lock is admitted to `eligible_tasks`, classified by
`scripts/orchestrate-triage-classify.sh` to the phase its status names (`researching` ->
research, `planning` -> plan), and dispatched — `orchestrate-cycle-plan.sh`'s per-task `task-lock.sh acquire`
reclaims the stale lock with a warning. A task genuinely in flight under a FRESH foreign lock is
still never concurrently dispatched: `task-lock.sh acquire` refuses (exit 1) and the task is
removed from that cycle's dispatch batch (never excluded, never added to `failed_tasks`) — this
is the same defer-not-exclude gate `file_scope_collision` already uses.

If a predecessor's status is terminal and non-`completed`, or the predecessor is itself charged
to `failed_tasks`, the dependent task is immediately moved to `failed_tasks` with status
`blocked`. Propagation follows from one of those two conditions specifically — a predecessor
merely carrying a `blocked` *status* that is absent from `failed_tasks` does NOT by itself
propagate; see the complement-rule bullet below for the live, non-terminal case this
distinguishes.

**What may be charged to `failed_tasks`, and by whom.** Because the rule above propagates a
`failed_tasks` entry to every dependent, a spurious entry is not a local inaccuracy — it kills a
whole dependency subtree for the rest of the invocation. Two constraints follow, and both are
load-bearing:

- **A pending user question is not a failure.** When a dispatch returns a `user_decision` payload,
  the verdict is `ask_user` and `orchestrate-cycle-postflight.sh` does NOT charge the task, even
  though the underlying `dispatch_status` may be `failed` or `blocked`. The reason is asymmetry of
  retraction: Move 4 relays the question and records the answer, but no step on that path ever
  removes a `failed_tasks` entry, so charging at dispatch time would make *answering* a blocking
  question the act that kills the task which asked it. An OFF-SCHEMA `dispatch_status` is exempt
  from this exemption and stays charged — `halt` means the outcome cannot be trusted at all, which
  is a protocol violation rather than a resumable question.
- **A never-answered question is still charged, one cycle later and by a different actor.** If the
  question goes unanswered (a non-interactive run, a declined relay, an invocation that ends), the
  next cycle's `orchestrate-triage-classify.sh` classifies the still-blocked task `needs_human` and
  `orchestrate-cycle-plan.sh` charges it there. Postflight is therefore not the safety net for this
  case, and declining to charge at dispatch time forfeits nothing.
- **The `needs_human` charge is withheld for exactly one cycle while that same task's own aux
  remedy is in flight.** `orchestrate-cycle-plan.sh`'s `needs_human` bucket arm checks
  `aux_emit_kind[task]` — populated by the aux decision block that already ran earlier THIS same
  cycle — and, when it is non-empty (an `aux_dispatch[]` row of kind `blocker-research`,
  `drift-inspection`, or `plan-revision` was just prepared for this exact task), withholds the
  charge and emits a `blocked[]` row naming the in-flight remedy instead of the ordinary
  needs_human reason. The classification itself is unchanged — the task stays `needs_human` this
  cycle. This reuses the `ask_user` exemption's own reasoning above: declining to charge while a
  remedy is still being attempted forfeits nothing, because the next cycle's ordinary
  classification is the safety net if the remedy never lands (the aux dispatch fails to build, or
  a later confirmation round never arrives) — at that point the charge fires exactly as before.
  This is a one-cycle DEFERRAL of the SAME `needs_human` charge site named in the next bullet, not
  a sixth write site and not a new permanent cause: once the charge actually fires, it is still
  untagged and still permanent for the rest of the session.
- **A `failed_tasks` entry charged by the dependency verdict is re-derived from current
  `specs/state.json` at the top of every cycle, and every other charge site is
  permanent-for-the-session.** `failed_tasks` has five write sites in total. Exactly one is a
  pure function of current repository state and is reconsidered every cycle:
  `orchestrate-cycle-plan.sh`'s own dependency-verdict charge site, tagged
  `failed_tasks_cause[task] = "dependency"` at charge time. The other four are judgments about
  THIS session's own dispatch history, not repository state, and stay permanent for the rest of
  the session by design, with no tag written at all: the `needs_human` charge in
  `orchestrate-cycle-plan.sh`; and three charge sites all folded into
  `orchestrate-cycle-postflight.sh` (folded in from `skill-orchestrate/SKILL.md`'s former Move 3
  inline bash — see `orchestrate-cycle-postflight.md`'s "What The Script Owns vs. What The
  Callers Own" section) -- the off-schema/failed/blocked dispatch verdict charge, the
  `max-infra-failures`-cap charge, and the generic `verdict == "failed"` (not re-promptable)
  charge. At the top of every cycle,
  before the all-terminal check can ever short-circuit the rest of composition,
  `orchestrate-cycle-plan.sh` re-evaluates the SAME dependency-verdict function every
  dependency-tagged `failed_tasks` member against `dependency_lists` freshly read from
  `specs/state.json`, iterated to a fixed point so a whole retracted chain clears in one cycle
  rather than one task at a time across several. A member whose charging cause has resolved is
  retracted — both the `failed_tasks` entry and its `failed_tasks_cause` key, together, so the two
  can never disagree — and the task is dispatched normally on that same cycle. An untagged entry
  is never retracted, by construction: the re-derivation step is gated strictly on the tag's
  value, never on the dependency verdict alone, so a blanket re-check can never wrongly un-charge
  an entry from one of the four permanent causes.
- **Each of the four permanent charge sites additionally writes a DURABLE `blocked_cause` to
  `specs/state.json`, closing the gap this ephemeral ledger otherwise leaves.** Charging
  `failed_tasks` by itself is scoped to one orchestration invocation's own multi-task state file —
  a fresh invocation, and TODO.md, cannot see it. At the moment each of the four permanent causes
  (`needs_human`; the off-schema/failed/blocked verdict; the `MAX_INFRA_FAILURES` cap; the
  generic failed-and-not-re-promptable verdict) is charged, the SAME site additionally calls
  `update-task-status.sh postflight <N> blocked --blocked-cause-kind=<kind>
  --blocked-cause-detail=<text>` — the sanctioned writer, never a direct edit — so `status`
  itself durably reflects the failure afterward. Idempotent per task per session: a site checks
  for an already-recorded cause before writing, so a task charged repeatedly across many cycles of
  the same session is stamped exactly once. The re-derivable dependency cause above is
  deliberately excluded from this durable write — see
  `docs/architecture/task-status-model.md`'s "A Durable Status for a Genuine Orchestration
  Failure" section for the full field shape and the keep-or-collapse reasoning behind folding
  this case into `blocked` rather than minting a new enum member.
- **Every `failed_tasks` exclusion that persists past the re-derivation step emits a reasoned
  `blocked[]` row every cycle it persists, not only the cycle it was charged.** A dependency-tagged
  entry that is still blocked reaffirms with the same reason text its charge site uses; an
  untagged entry gets a row naming `failed_tasks` as the exclusion and the fresh-session remedy
  (re-invoke `/orchestrate` with a new session to retry). This mirrors the reaffirmation
  convention the engine's other three exclusion mechanisms already use (`MAX_INFRA_FAILURES`, the
  shared cycle-budget pool, and the identical-dispatch convergence guard), and it is what keeps
  `all_terminal` from ever again being reported with `dispatch[]`, `deferred[]` and `blocked[]`
  all empty while a live, non-terminal task sits excluded and unnamed.
- **A `failed_tasks` member's `file_scope` claim is released for the remainder of the
  invocation.** Being charged to `failed_tasks` excludes a task from re-dispatch but, by design,
  never rewrites its `state.json` `.status` to a terminal value — so without a further step, it
  would keep claiming its declared `file_scope` against every sibling that overlaps it, even
  though nothing will execute it again this invocation. `orchestrate-cycle-plan.sh` closes this:
  every cycle, it re-reads the CURRENT `failed_tasks` list (after that same cycle's own
  dependency-tagged retraction step above, so a just-retracted member is never passed as failed)
  and threads it into `orchestrate-batch-admit.sh` via a new `--failed-tasks <csv>` flag, which
  excludes every named task number from the cross-task comparison set a candidate's `file_scope`
  is checked against. The exclusion applies to that comparison set only — a failed task named as
  a positional candidate is still handled by the existing admission branches unchanged, and
  omitting the flag reproduces prior behavior byte-for-byte. The convergence guard's stop
  message (`orchestrate-cycle-plan.sh`'s `convergence_guard_evaluate()`) also now names a
  blocking `failed_tasks` member explicitly, as one of the task numbers it attributes a stall to.
- **A `blocked`-but-not-charged predecessor is a LIVE, non-terminal predecessor, not a propagation
  cause.** `is_terminal_status()` (`scripts/lib/task-classification-lib.sh`) excludes `blocked` —
  only `completed`/`abandoned`/`expanded` are terminal — so `compute_dependency_verdict()`
  (`orchestrate-cycle-plan.sh`) never routes a `blocked`, non-charged predecessor through the
  `has_failed_pred` branch. It is classified exactly like any other live predecessor, by batch
  membership: in-batch, the dependent silently waits for a later cycle of this same run (no
  `blocked[]` row at all); out-of-batch, the dependent gets an honest "not in this batch" row,
  never the "can never proceed" dependency-failure row. A `pending_ask_user[]` entry seeded for
  the predecessor changes nothing here either — `orchestrate-cycle-plan.sh` never reads that
  field. The regression group pinning this (three cases: the live classification, a negative
  control proving the assertion discriminates, and the `pending_ask_user`-present variant) lives
  in `scripts/tests/test-orchestrate-cycle-plan.sh`, appended after its own Group 44.
- **Answering a blocking question retracts the `[BLOCKED]` phase marker an escalating dispatch
  wrote, in Move 4, not at the charge site.** `phase_is_enterable()`
  (`scripts/lib/phase-heading-patterns.sh`) excludes `[BLOCKED]` from
  `PHASE_STATUS_ENTERABLE_ALT`, so a task that is correctly never charged to `failed_tasks` (the
  "pending user question is not a failure" exemption above) and is correctly re-dispatched can
  still have no phase it is allowed to
  enter — the plan heading an escalating dispatch set stays `[BLOCKED]` forever unless something
  retracts it. `scripts/orchestrate-retract-blocked-phase.sh`, called from Move 4 once
  `orchestrate-record-decision.sh` returns successfully for that task and before
  `pending_ask_user` is cleared for it, retracts every `[BLOCKED]` phase heading in the task's
  current plan to `[NOT STARTED]` (never a single guessed match when more than one phase is
  `[BLOCKED]` at once). This is a single-purpose resolver/dispatcher: it performs no heading write
  of its own, delegating that to the existing sanctioned writer,
  `scripts/update-phase-status.sh`. It is deliberately NOT sited inside
  `orchestrate-record-decision.sh` — that script's own header pins a single-responsibility
  contract ("append exactly one schema-valid entry... touches no multi-state file"), the same
  reason the clear-on-answer `failed_tasks` remedy was rejected above — and not as inline
  `SKILL.md` shell, which is not independently testable. A non-zero exit from the retraction call
  is reported and non-fatal: a failed retraction must never abort the relay or lose the answer
  `orchestrate-record-decision.sh` just recorded.

If a predecessor is still in-progress (e.g., `researched`, `planned`), the dependent task waits until the next cycle when the predecessor reaches terminal state.

### Forced Phases on a Terminal or Archived Task

`--research`/`--plan`/`--implement` are the `/orchestrate` phase-forcing flags. Ordinarily they
matter only for a task that has already progressed past the named
phase; this section covers their behavior once that task is TERMINAL (`completed`/`abandoned`/
`expanded`) -- including the case where `/todo` has already moved it out of `active_projects` and
into `specs/archive/{NNN}_{slug}/`.

**Admission is artifact-keyed, not status-keyed.** The three forcing flags are not admitted by
identical rules. `--research` is always admitted regardless of task state. `--plan` is always
admitted too, but resolves to one of two agents depending on artifact state -- `reviser-agent`
when the task already has a plan (`plans/*.md` exists, producing a revision in the current round,
same as `/revise`), or `planner-agent` otherwise. `--implement` is admitted ONLY when a plan
artifact already exists; with no plan, the task is excluded via a `blocked[]` row with reason
`"no plan artifact; run --plan first"` and nothing is dispatched for it. `commands/orchestrate.md`'s
Options table carries only a short summary of each flag plus a pointer back to this section,
which is the authoritative full contract.

**Eligibility exemption, not a reordering.** The forced-phase exemption named in the Dependency
Gating Model above is implemented as a per-task predicate (`task_has_forced_phase`) that guards
the All-terminal check and the eligibility filter, computed from data (`--force-phases`,
`force_phases_remaining[]`) that already exists before either check runs. It deliberately does
NOT reorder `force_phases_remaining` seeding/consumption ahead of those checks -- that ordering,
and the `mt_` state-writing sequence built on it, stays exactly as it was. Only ONE additional
narrow exemption was added: a terminal task with a pending forced phase is not treated as
"nothing left to do".

**Status is never regressed.** A terminal task's `state.json` status is the SAME before, during,
and after a forced round -- `completed` stays `completed`, `abandoned` stays `abandoned`,
`expanded` stays `expanded`. This is enforced by a monotonic-max clamp present on BOTH the
preflight and postflight status writes:
- `skill_preflight_update` (called once per dispatch, before the agent runs) accepts an optional
  `status_clamp_mode="monotonic-max"` argument, passed by `orchestrate-cycle-plan.sh` only when
  the phase was actually forced this cycle. When set, it maps the operation
  (`research`/`plan`/`implement`) to the resting state an unclamped write would produce
  (`researching`/`planning`/`implementing`), compares that against the task's CURRENT status via
  `scripts/lib/status-vocabulary.sh`'s `status_vocabulary_would_regress`, and skips the
  `update-task-status.sh preflight` call entirely on a regression -- emitting a named
  `[monotonic-max]` notice rather than silently doing nothing.
- `skill_postflight_update` already carried this same clamp (added by a prior task); this task
  made its status comparator archive-aware (see below) so it stays correct for an archived task
  too.

BOTH calls need their own clamp because they are separate processes, potentially far apart in
time (a dispatched agent runs between them), with `state.json` as the only persisted
intermediate signal -- an unclamped preflight write would corrupt the very comparator the
postflight clamp reads. A forced `--implement` on a `completed` task is the one case where the
clamp can never actually fire (`postflight:implement` always resolves to `completed`, and
`implemented` is deliberately unranked in `status-vocabulary.sh`), which is part of why forcing
`--implement` on an already-completed task is permitted on the same terms as `--research`/
`--plan`: on the status axis it is the safest of the three, though the user is still knowingly
re-running implementation work against already-shipped code.

**The archive is read-only.** `/todo` moves every terminal task's directory from
`specs/{NNN}_{slug}/` to `specs/archive/{NNN}_{slug}/` and moves its `state.json` entry from
`active_projects` into the sibling `specs/archive/state.json` (`completed_projects` or
`archived_projects`, status normalized -- see `scripts/lib/task-lookup-lib.sh`'s header). A forced
round against such a task:
- Resolves the task's identity and directory via `task_lookup_entry`/`task_lookup_dir`
  (`scripts/lib/task-lookup-lib.sh`), which prefer the active directory when it exists and fall
  back to the archive directory when only that exists -- so the round's dispatch file and new
  `MM_` artifact land NEXT TO the task's existing reports and plans, never into a fresh, wrong,
  empty sibling.
- NEVER writes `specs/archive/state.json`. Both `skill_preflight_update` and
  `skill_postflight_update` skip the `update-task-status.sh` call entirely for a task absent from
  `active_projects` (an archive-absent guard, ahead of the clamp), emitting a named notice rather
  than reaching `update-task-status.sh`'s "task not found in state.json" hard exit.
- Consequently, `next_artifact_number` advance and the `state.json` artifact-link write are both
  no-ops for an archived task (their `jq` updates select an empty set against `active_projects`).
  Completion of a forced round on an archived task is recorded by the artifact FILE itself,
  written into the archive directory -- not by any `state.json` mutation. This asymmetry (a live
  task's round updates both the file AND `state.json`; an archived task's round updates only the
  file) is intended, not a bug.
- `orchestrate-triage-classify.sh` independently reads the same `specs/archive/state.json` (also
  via `task-lookup-lib.sh`, above its own `engine` branch so `single` and `mt` agree), so an
  archived-and-terminal candidate classifies as `group:"terminal"` with its real status on both
  engines -- the classifier and `orchestrate-cycle-plan.sh`'s own `lookup_project` never disagree
  about whether the task exists.
- `task-lock.sh acquire` (the real, mutating lock every live dispatch takes) resolves the SAME
  archive-aware directory independently, via its own `resolve_task_dir()` sourcing
  `task-lookup-lib.sh` -- without this, a forced dispatch against an archived task would pass
  every check above and then fail at lock-acquire time with "could not resolve task directory".

**What does NOT change.** An `/orchestrate` invocation with no phase-forcing flag on a fully
terminal set is completely unaffected by any of the above: `task_has_forced_phase` returns false
for every task, the All-terminal check fires exactly as it always has, and the cycle stops with
`stop_reason: "all_terminal"`, dispatching nothing. Only an EXPLICIT `--research`/`--plan`/
`--implement` (or a not-yet-exhausted `force_phases_remaining[]` queue from a prior explicit
invocation) ever admits a terminal task.

**Worked example** (single task, forced, already archived):

```
Task #N: status=completed, archived by /todo to specs/archive/042_example/

$ /orchestrate N --research

Cycle 1:
Refresh: N=completed (resolved via specs/archive/state.json, not active_projects)
task_has_forced_phase(N): TRUE (--research supplied this invocation)
All-terminal check: skipped for N (forced-phase exemption) -- all_done stays false
Eligible: [N]  (terminal, but forced)
Classify: orchestrate-triage-classify.sh returns group:"terminal" for N (archive read) --
          irrelevant here, since effective_group[N] is overridden to "research" by the
          forced_phases_remaining queue anyway
task-lock.sh acquire: resolves specs/archive/042_example/ (task-lookup-lib.sh), succeeds
Preflight: skill_preflight_update(N, research, ..., "monotonic-max") -- clamp fires
           ([monotonic-max] notice), status write skipped, N stays "completed"
Dispatch: research N -- writes specs/archive/042_example/.dispatch/{seq}.md
After agent completes: 02_{slug}.md report written into specs/archive/042_example/reports/
Postflight: skill_postflight_update(N, research, ..., "researched", ...) -- the
            archive-absent guard fires first (N is not in active_projects), status write
            skipped entirely; N stays "completed" in specs/archive/state.json

Cycle 2 (a second /orchestrate N --research, or none):
Refresh: N=completed (unchanged)
task_has_forced_phase(N): FALSE (force_phases_remaining[N] was popped in cycle 1;
                           no new --research supplied)
All-terminal check: N is terminal AND has no pending forced phase -> all_done stays true
                    for a batch of just N
EXIT: stop_reason="all_terminal" -- exactly the un-forced behavior, now that the one
      requested forced round has already run to completion.
```

Note: "Cycle 2" above is a genuinely SEPARATE `/orchestrate` invocation (a fresh `session_id`,
hence a fresh, empty `mt_state_file`) -- `force_phases_remaining`/`forced_round_seeded` live
only in that ephemeral per-session state, never in the durable guard file, so a new invocation
never sees the prior run's queue at all and the ordinary All-terminal check is the correct exit
path. This is a DIFFERENT scenario from the NON-terminal worked example immediately below, where
"cycle 2" means a second cycle of the SAME run (same `session_id`, same `mt_state_file`) -- the
scenario the stop-after-last-forced-phase fix (below) exists for.

**Worked example** (NON-terminal task, forced, SAME run -- the observed live incident this fix
closes): a task whose forced round completes mid-run must be EXCLUDED for the rest of that run,
never advanced by falling through to ordinary status-derived classification.

```
Task #M: status=not_started (a live, active_projects task -- terminal-ness is not the point here)

$ /orchestrate M --research

Cycle 1 (of this ONE run; same session_id throughout):
Refresh: M=not_started
task_has_forced_phase(M): TRUE (--research supplied this invocation; force_phases_remaining[M]
                           seeded to ["research"], forced_round_seeded[M] set to true)
Classify: effective_group[M] overridden to "research" by the forced queue (status-derived
          classification would have said "research" too here, but forcing still wins the tie)
Dispatch: research M -- writes .dispatch/{seq}.md; force_phases_remaining[M] popped to []
After agent completes: report written; postflight resolves M's status to "researched"

Cycle 2 (SAME run -- e.g. the orchestrating loop's own next iteration, or a "let me just check"
re-invocation of orchestrate-cycle-plan.sh against the SAME mt_state_file/session_id):
Refresh: M=researched
Section (f) three-way branch: force_phases_remaining[M] is now [] (popped in cycle 1) AND
                               forced_round_seeded[M] is true (seeded THIS run) -->
                               effective_group[M] = "forced_round_complete"
                               (the OLD, defective code instead fell through here to
                               triage_group[M], which would have classified "researched" as
                               "plan" and dispatched it -- silently advancing the task with no
                               explicit --plan flag ever given this run)
Bucketing: M is excluded via a blocked[] row, reason "forced round complete: every phase named
           by this run's --research/--plan/--implement flag has been dispatched; this task is
           terminal for this run. Re-invoke /orchestrate to continue." -- BEFORE the lock probe,
           dispatch_seq mint, preflight write, or orchestrate-build-dispatch.sh call
Result: no dispatch row, no dispatch file, no lock taken, no status write, no cycle charged.
        M's status stays "researched" until a genuinely NEW /orchestrate invocation (a fresh
        session_id) advances it via ordinary status-derived classification, or an explicit
        --plan/--force-phases plan is given.
```

**Worked example** (forced `--implement`, `partial` outcome, natural route STAYS `implement` --
the contrasting case the narrowing fix above exists for): a task whose forced round completes
mid-run is excluded for the rest of that run ONLY when its natural route would otherwise have
disagreed with the phase that was forced; when the forced phase and the natural route are the
SAME phase, the task's participation in the rest of this run continues undisrupted.

```
Task #P: status=implementing (a live, active_projects task; already past research/plan)

$ /orchestrate P --implement

Cycle 1 (of this ONE run; same session_id throughout):
Refresh: P=implementing
task_has_forced_phase(P): TRUE (--implement supplied this invocation; force_phases_remaining[P]
                           seeded to ["implement"], forced_round_seeded[P] set to true)
Classify: effective_group[P] overridden to "implement" by the forced queue
Dispatch: implement P -- writes .dispatch/{seq}.md; force_phases_remaining[P] popped to []
After agent completes: the dispatched phase returns `status: "partial"` (e.g. context exhaustion
                        mid-phase, a handoff written); postflight resolves P's status to
                        "partial"

Cycle 2 (SAME run -- the orchestrating loop's own next iteration against the SAME
mt_state_file/session_id):
Refresh: P=partial
Classify: orchestrate-triage-classify.sh's status-derived mapping resolves "partial" to
          triage_group[P]="implement" -- the SAME phase this run's --force-phases named
Section (f) three-way branch: force_phases_remaining[P] is now [] (popped in cycle 1) AND
                               forced_round_seeded[P] is true (seeded THIS run) --> the narrowed
                               guard tests triage_group[P] ("implement") for membership in
                               canonical_force_phases_json (["implement"]) -- a MATCH, so this
                               branch falls through to ordinary routing instead of terminating:
                               effective_group[P] = triage_group[P] = "implement"
                               forced_this_cycle[P] = "false"
                               (the forced_round_complete) bucketing arm is never reached for P;
                               contrast task #M above, whose natural route ("plan") did NOT
                               match its forced set (["research"]) and so WAS terminated)
Dispatch: implement P again -- a second dispatch, in the SAME run, resuming from the handoff the
          first dispatch wrote. No --force-phases flag names "implement" a second time; the
          natural route alone is what continues driving P now.
Result: P's participation in this run is decoupled from the forcing flag having already been
        consumed once -- exactly the Deliverable 2 fix: forced admission no longer also
        terminates the task's participation in the remainder of the run when the natural route
        agrees with what was forced.
```

### Commit Granularity

One commit per task per phase transition, issued inside `orchestrate-cycle-postflight.sh`'s per-task postflight body (Move 3)
(step 5.5) — never a combined end-of-batch commit. MT mode fired exactly one commit at the
very end of a combined batch step, folding every task's diff and index rows into a single,
unrevertable commit; that batch commit is retired, and each task's own change is committed
the moment its own phase transition lands, at the same granularity a single implement-phase
dispatch produces. All commits route through the shared `git-commit-scoped.sh` helper, preserving
path-scoped staging, the `specs/.commit-lock/` commit mutex, and automatic ephemeral-runtime-file
exclusion — see `context/standards/git-staging-scope.md`'s "Multi-Task Application" subsection for
the full per-task scope contract. This section is the source of truth for MT commit granularity.

**Exit-path coverage** — every MT terminal outcome and where its commit is issued:

| Outcome | Commit issued where |
|---------|---------------------|
| `completed` | Move 3's per-task postflight iteration (`orchestrate-cycle-postflight.sh`), (message: complete research/plan/implementation, per that task's `dispatch_status`) |
| `failed` | Move 3's postflight body still runs for a failed dispatch; artifacts and status changes it produced are real, and committed unless the change set is specs-only under an ignored posture, in which case they are real and recorded through the V13 skip channel instead (see `context/standards/absent-specs-git-history.md`'s "The V13 Recording Contract" section) |
| `blocked` | Move 3's postflight body still runs; same reasoning as `failed`, including the same specs-only-under-ignored-posture V13 skip channel |
| Partial (gate-refused, or `MAX_CYCLES_MT` reached mid-loop) | Move 3's postflight body runs at the partial-form message on every cycle that reaches it, including the cycle where `MAX_CYCLES_MT` is hit |
| Deferred self-modifying (a task whose own dispatch is deferred rather than run this cycle) | Never dispatched and never status-mutated this cycle, so it correctly produces no commit this cycle — it becomes eligible, and committable, on a later cycle |
| Deferred-by-redeploy-checkpoint (a task excluded for the remainder of the invocation because the inter-cycle redeploy checkpoint's deploy/verify gate failed) | Never dispatched and never status-mutated for the rest of this invocation; distinct operator remedy from deferred-self-modifying — see `### The Inter-Cycle Redeploy Checkpoint` in `context/patterns/batch-orchestration-guardrails.md` |

**Residue check** (non-blocking, run by Move 4 after the lifecycle-cycling loop exits): warns
only, and never commits — a blanket commit here would recreate exactly the entanglement per-task
commits were introduced to remove.

```bash
residue=$(git status --porcelain -- specs/ 2>/dev/null)
if [ -n "$residue" ]; then
  echo "[orchestrate] WARNING: uncommitted residue under specs/ after batch completion:" >&2
  echo "$residue" >&2
  echo "[orchestrate] Per-task commits are issued inside the skill's per-task postflight; review and commit manually." >&2
fi
```

### Exit Conditions

| Condition | Exit Status | Description |
|-----------|-------------|-------------|
| All tasks terminal | `completed` (if 0 failed) or `partial` | Normal completion |
| No eligible tasks | `partial` | Deadlock or all blocked |
| MAX_CYCLES_MT hit | `partial` | Cycle budget (the shared batch-wide pool) exhausted |

`MAX_CYCLES_MT = task_count * PER_TASK_CYCLES`, unclamped — see "MAX_CYCLES Enforcement" above
for the Canonical Names and the full pool contract; `MAX_CYCLES_MT` here is the same pool bound
that section calls `BATCH_CYCLE_BUDGET`.

**Per-task infra-failure cap**: a missing handoff for an individual task in Move 3 is deferred
(not marked `failed_tasks`) when it corroborates as an infra failure — see
`context/patterns/infra-failure-discrimination.md` — up to `MAX_INFRA_FAILURES = 3` (flat per
task, not scaled by `task_count`). There is no single shared scalar counter: each task's own
`cycle_counts` entry is incremented when a dispatch row is actually built for that task this
cycle (not when an already-charged, unconsumed dispatch is merely replayed), and the gate re-sums
every task's entry against `BATCH_CYCLE_BUDGET` each cycle — so the outer loop remains bounded
independent of any individual task's infra verdict; a task that keeps corroborating as an infra
failure past `MAX_INFRA_FAILURES` falls back to the historical `failed_tasks` behavior rather than
being deferred forever.

### MT Example Flow: 2 Independent Tasks

```
Initial: Task A (not_started), Task B (not_started)
         Dependency graph: {} (no dependencies between A and B)

--- Cycle 1 ---
Refresh: A=not_started, B=not_started
All-terminal: NO
Eligible: [A, B]  (both not_started, no dependencies)
Dispatch: research A + research B  (ONE message, 2 Agent calls)
After agents complete: read handoffs for A and B
Postflight: A -> researched (commit), B -> researched (commit)
cycle_count: 1

--- Cycle 2 ---
Refresh: A=researched, B=researched
All-terminal: NO
Eligible: [A, B]  (researched is not terminal, not in-flight)
Dispatch: plan A + plan B  (ONE message, 2 Agent calls)
After agents complete: read handoffs for A and B
Postflight: A -> planned (commit), B -> planned (commit)
cycle_count: 2

--- Cycle 3 ---
Refresh: A=planned, B=planned
All-terminal: NO
Eligible: [A, B]  (planned -> implement)
Dispatch: implement A + implement B  (ONE message, 2 Agent calls)
After agents complete: read handoffs for A and B
Postflight: A -> completed (commit), B -> completed (commit)
cycle_count: 3

--- Cycle 4 ---
Refresh: A=completed, B=completed
All-terminal: YES -- break

EXIT: All 2 tasks completed. Cycles used: 3/10.
```

---

## Abandoned Wrap-Up: Re-Prompt Once Before Accepting a No-Outcome Verdict

A dispatch can return having done its work and committed it, yet without writing any of its three
closing artifacts (the summary, `.return-meta.json`, `.orchestrator-handoff.json`). The cause is
always the same: the agent detached a build/test sweep and ended its turn waiting for a harness
completion notification instead of finishing in the foreground.
`context/patterns/bounded-build-waiter.md` calls this symptom 2, and
`agents/general-implementation-agent.md`'s "Local Long-Running Command Discipline" already
forbids it outright ("MUST NOT end the turn on an unresolved local background wait"). The rule
being written down is not sufficient — it has been observed violated by two dispatches in a
single batch, one of which had the prohibition restated verbatim in its own dispatch prompt.

**Two detectors feed this one mechanism**, named up front since the rest of this section
describes the first in detail before the second (below) is introduced:
`stall_suspected` (commit-gated: the agent did real work and committed it, then abandoned the
wrap-up) and `stranded_suspected` (heartbeat-based: a dispatch-strand-probe.sh-confirmed
stranded dispatch, which can fire even with ZERO commits — the measured total-loss case neither
`stall_suspected`'s own trigger nor this section's narrative below can see). Both route into the
identical one-re-prompt relay; see "The strand variant: `stranded_suspected`" below for the
second detector's own full contract, deliberately kept as a separate field and a separate
subsection rather than folded into this one's prose.

### Why the loop must treat this case separately

`have_outcome = false` on its own cannot distinguish two outcomes that deserve opposite responses:

| Observation | Correct response |
|---|---|
| No outcome, **and** no commit for this task inside the dispatch window | A genuine failure (transport death, immediate refusal). Accept `verdict=failed`. |
| No outcome, **but** one or more commits for this task inside the dispatch window | An abandoned wrap-up. The work is on disk and committed; only the closing artifacts are missing. |

Accepting `verdict=failed` in the second row discards completed, committed work and charges a
failure to a task that had in fact finished its phases.

### The mechanical signal

`orchestrate-cycle-postflight.sh` emits `stall_suspected` for exactly the second row: phase is
`plan` or `implement`, no outcome was recovered, and `git log --since=@<dispatch_start_ts>` over
the task directory counts at least one commit.

Under a gitignored `specs/` tree, zero commits for a task directory is the expected outcome of
fully successful `plan`-phase work (specs-only by construction in the common case), not evidence
of failure; `stall_suspected`'s commit-gated trigger therefore does not fire for that case.
`stranded_suspected` (see "### The Strand Variant: `stranded_suspected`" below — heartbeat-based,
deliberately not gated on any commit count) is the detector that still covers it. This is a
documented coverage split between two existing detectors, not a request to widen
`stall_suspected` — see "The non-widening ruling, restated" below, which this does not contradict.

It is a git count only — no artifact prose is read, so the Context Flatness Guarantee is
preserved. The field is **advisory**: it never changes
`verdict`, `persisted_status`, or `failed_tasks` bookkeeping, in the same way `report_missing`
does not. The research phase never sets it, because `report_missing` and the D4 message-findings
recovery already own that path.

### Loop obligation

On `stall_suspected = true`, re-prompt **the same dispatch once** before accepting its verdict,
instructing it to:

1. Re-run the verification it was waiting on in the foreground, with a bounded `timeout`,
   redirecting output to a file and grepping that file — never awaiting a harness notification.
2. Treat any error count, error list, or "only N failures remain" claim arriving with the
   re-prompt, or recoverable from the interrupting context, as unverified and non-exhaustive — a
   lower bound at best, never a stopping condition. The re-run's own output in step 1 is the sole
   failure inventory; completion is that re-run reporting clean (or a documented exclusion), never
   agreement with an inherited count.
3. Attribute each failure to its own edits or to pre-existing breakage, with `git log` /
   `git status` overlap evidence.
4. Close every phase with an explicit verdict — `[COMPLETED]`, or
   `[COMPLETED WITH EXCLUSIONS]` plus a `#### Reasoned Exclusions` record — leaving none open.
5. Write all three closing artifacts, then commit them.

A documented exclusion or an honest `partial` is an acceptable result of that re-prompt; returning
again with no artifacts is not. Only one re-prompt is owed: a second no-outcome return on the same
dispatch is a genuine failure and takes the ordinary path.

**Where this actually runs**: `orchestrate-cycle-postflight.sh` itself reads `stall_suspected` per
row (folded in from `skill-orchestrate/SKILL.md`'s former Move 3 inline bash — see
`orchestrate-cycle-postflight.md`'s "What The Script Owns vs. What The Callers Own" section) and,
on the first occurrence for that task's current `dispatch_seq`, accumulates the task to
`pending_stall_reprompt[]` instead of charging `failed_tasks` immediately — issuing no Agent call
itself, since Move 2's "never interleaved with dispatch" rule and the Postflight Boundary both
forbid that. Move 4's branch move then drains `pending_stall_reprompt[]` with a **batched stall
re-prompt relay**, sited directly beside the existing batched `AskUserQuestion` relay (same
"after every task's Move 3 has run this cycle" timing): one Agent call per queued task, re-using
the same `subagent_type` the original dispatch used, carrying the five instructions above. After
each relay call returns, the loop runs `orchestrate-cycle-postflight.sh` once more for that task
and applies the ordinary verdict handling — `failed_tasks` is now reachable, since the re-prompt
has been spent — then moves the entry from `pending_stall_reprompt[]` to `stall_reprompted[]`,
keyed on `{task, dispatch_seq}`. That key is what bounds the obligation to exactly one re-prompt
per dispatch: a second no-outcome return carrying the same `dispatch_seq` finds its key already
present in `stall_reprompted[]` and falls straight through to the ordinary `failed_tasks` path on
its next Move 3 pass, rather than being queued again.

### Signal-Conditioned Remedy Text

The five instructions above are the DEFAULT remedy text, correct for the signal this section
introduced them against (`stall_suspected`, and — unchanged — `stranded_suspected` below). They
are not the only remedy text this relay ever sends: the queued entry's own `signal` field (see
"Routing is identical, labeling is not" below) is read before composition, and a future signal
is free to extend this same pattern — read `signal`, override the one instruction that signal's
own cause makes counterproductive, leave the rest alone — rather than inventing a new relay.

**The one override that exists today**: when `signal` contains `context_exhaustion` (the
Idle-Notice Variant's Context-Exhaustion Branch, below), instruction #1 — "re-run the
verification it was waiting on in the foreground" — is actively wrong. That instruction is
written for a dispatch that detached a build/test sweep and is waiting on a notification; a
context-exhausted dispatch did no such thing; it ran out of context mid-phase after real,
committed progress, and a full foreground verification re-run is the single most
context-expensive operation available, exactly the pressure that caused the original failure.
The override replaces instruction #1 with: resume at phase `phases_completed + 1` of
`phases_total` (both carried on the queued entry, corroborated from the plan's own phase
headings — never left to the lead to re-derive), and explicitly forbid re-verification of any
phase already closed. Instructions #2–#5 are unchanged — they govern failure attribution,
phase-closing discipline, and artifact writing, none of which depend on why the prior dispatch
stopped.

**Precedence when a dispatch carries more than one signal.** `signal` is a `"+"`-joined label
(see "Routing is identical, labeling is not" below), so a single queued entry can legitimately
read `"stall+context_exhaustion"` — the dispatch both committed real work AND ran out of
context, which is in fact the measured shape this whole mechanism was built to handle. In that
case `context_exhaustion`'s override wins: a foreground verification re-run is wrong whether or
not a commit also landed, so the narrowed resume instruction applies regardless of which other
signal(s) co-occur.

**Fallback when the open phase cannot be named.** The override needs a concrete
`phases_total` to resume against. When the queued entry's `phases_total` is `0` — no plan
existed yet at the time `orchestrate-cycle-postflight.sh`'s phase-marker recovery grep ran, or
the grep could not read a plan file — naming "phase `phases_completed + 1` of `0`" would be
nonsense, worse than no narrowing at all. In that one case the override does not apply and the
original, unnarrowed instruction #1 is used instead, exactly as it would be for a plain
`stall_suspected`/`stranded_suspected` entry.

### The Strand Variant: `stranded_suspected`

`stall_suspected` above requires at least one commit landing inside the dispatch window — the
signature of real work that got committed before the wrap-up was abandoned. That conjunction has
a blind spot: the measured total-loss instance that originally motivated this whole mechanism was
a RESEARCH dispatch whose entire contribution was one sentence of returned text ("Waiting for
the Monitor notification that the fixture test has completed..."). It wrote no report, made no
commit, and `stall_suspected`'s own commit-gated trigger could not see it by construction —
accepting `verdict=failed` discarded nothing of substance, but it also meant the loop had no
mechanical signal distinguishing "an agent is stuck waiting on a notification that will never
arrive" from "an agent that genuinely failed and produced nothing."

`stranded_suspected` is the heartbeat-based detector that closes this blind spot.
`orchestrate-cycle-postflight.sh` computes it from `dispatch-strand-probe.sh`'s verdict, captured
EARLY (before the per-task lock is released) and gated on the same `have_outcome != true`
precondition `stall_suspected` uses — but, deliberately, NOT on any commit count, and NOT
restricted to `plan`/`implement`. The probe itself implements the measured conjunction (stale
heartbeat AND artifact quiescence AND commit quiescence over the task directory) rather than
bare heartbeat staleness, which two healthy tasks measured at 32 and 41 minutes past a 30-minute
threshold would otherwise have false-positived on. See
`context/patterns/task-lock.md`'s "`held-live` Interpretation Is Context-Dependent, Not
Universal" subsection for the full per-context contract the probe implements, including the two
signals it deliberately does not use (a process-descendant walk, system load) and the honest
coverage boundary it does NOT close (a dispatch that strands and returns promptly with a still-
fresh heartbeat — `report_missing`'s and the D4 message-findings recovery's ground, unchanged).
A dispatch the lead itself STOPS because it appears hung is one of the inputs that reaches
`stranded_suspected`: the probe's signals are read from disk, git, and lock state, never from
the Agent call's own return value, so a lead-initiated stop produces the same verdict a
naturally-returned empty dispatch would.

**The non-widening ruling, restated**: `stranded_suspected` is a SEPARATE field from
`stall_suspected`, never an added disjunct to that field's own trigger expression. A prior,
on-the-record ruling forbids widening `stall_suspected` itself, and this detector produces no
evidence bearing on that ruling — it is a different observation (heartbeat staleness, not commit
presence) with a different, non-overlapping blind spot, routed into the SAME relay by
`orchestrate-cycle-postflight.sh`'s own folded-in predicate (`$susp or $strand`), never by
merging the two fields into one.

**Routing is identical, labeling is not.** `orchestrate-cycle-postflight.sh` ORs both signals
into the single re-prompt predicate feeding `pending_stall_reprompt[]`/`stall_ledger[]`, keeping
the existing
`stall_reprompted[]` `{task, dispatch_seq}` idempotency key completely unchanged — exactly one
re-prompt per dispatch regardless of which signal (or both) fired. What changes is that each
queued entry now carries a `signal` field (`"stall"`, `"strand"`, `"outer_bound"`, `"idle_notice"`,
or `"context_exhaustion"`, `"+"`-joined when several fire on the same dispatch, e.g.
`"stall+strand"`, `"strand+idle_notice"`, or `"stall+context_exhaustion"`) so an operator reading
the ledger, or a future reader of `pending_stall_reprompt[]`, can always tell which detector(s)
triggered a given entry — no signal is ever collapsed into another's undifferentiated label. The
entry also now carries `phases_completed`/`phases_total` alongside `signal` — corroborated from
the plan's own phase headings, the same figures the phase-marker recovery grep already computes
for every no-outcome path — which is what lets "Signal-Conditioned Remedy Text" above name the
open phase mechanically rather than leaving that narrowing to the lead's own judgment.

**No new recovery path.** The relay Move 4 drains for a `stranded_suspected` entry is the
IDENTICAL batched relay already described above for `stall_suspected`: one fresh `Agent` call per
queued entry, same `subagent_type`, same `dispatch_seq`, followed by a re-run of postflight. This
is deliberate, not an oversight — a message to an already-stranded agent is not a remedy at all
(messages drain at the receiver's next tool round, and a stranded agent takes none), so the only
sanctioned recovery for either signal is stop-postflight-fresh-dispatch, never a message relay.

**The watchdog's own `outer_bound_reached` verdict, documented alongside this same narrative.**
`orchestrate-dispatch-watchdog.sh` (launched beside Move 2, never awaited; polls
`dispatch-strand-probe.sh` per task on its own clock) writes this verdict for every task still
UNRESOLVED when its `--outer-bound` wall-clock elapses, rather than exiting clean and silent as
it once did (the defect this mechanism closes: without it, the longest stall of a batch has no
detector running at all once the bound is reached). It means something narrower than
`stranded`: `stranded` is an OBSERVED verdict (the probe's own measured conjunction fired for
that task); `outer_bound_reached` means only that the watchdog STOPPED WATCHING with the
dispatch still open — weaker evidence, which is exactly why it contributes its own
`outer_bound` signal label (see "Routing is identical, labeling is not" above) rather than
setting `stranded_suspected` itself.

**The launch/reap mechanism's executable home: `orchestrate-dispatch-watchdog.sh`'s own
subcommands.** The pidfile bookkeeping around this launch was folded in from
`skill-orchestrate/SKILL.md`'s own former inline bash (Move 2's reap-before-launch block, Move
4's reap prose) into two subcommands on the watchdog script itself, modelled on `task-lock.sh`'s
own `reap` subcommand (the in-repo precedent): `orchestrate-dispatch-watchdog.sh
reap-before-launch --session SID` reaps the PRIOR cycle's watchdog/inner pid before a fresh
launch overwrites the shared pidfile, and `orchestrate-dispatch-watchdog.sh reap --session SID`
performs Move 4's own non-blocking reap after the loop concludes. Both subcommands preserve the
script's existing positional-grammar default path (no subcommand token) untouched, so the
bare-launch call site in Move 2 is unaffected. See the script's own header for the full
per-subcommand contract.

### Idle-Notice Variant

A third input feeds the same Abandoned-Wrap-Up relay, mechanically distinct from both
`stall_suspected` and `stranded_suspected`: an unbidden harness idle notification for a
dispatched agent, arriving while that task's `.orchestrator-handoff.json` still carries a
`dispatch_seq` other than the one minted for the live dispatch, or none at all.

**The three-term trigger** (a conjunction, never a bare stale seq alone —
`handoff-schema.md`'s `dispatch_seq` section already rules that a stale seq is used for
rejection/recovery attribution only, never as a re-prompt trigger by itself):
1. An idle notification arrives for a dispatched agent.
2. That task's `.return-meta.json` does not report a terminal status (per
   `return-meta-status-vocabulary.sh`'s registry) at the `dispatch_seq` minted for this
   dispatch.
3. One bounded re-check of that same file, after `ORCHESTRATE_IDLE_RECHECK_MIN` (default 4)
   minutes, still reports non-terminal.

**Why the probe cannot serve here (and why this is still a conjunction, never bare staleness).**
An earlier design used `dispatch-strand-probe.sh`'s own measured conjunction (stale heartbeat AND
artifact quiescence AND commit quiescence) as term 3. That probe's heartbeat term is false for as
long as the task lock is fresh — which it always is for the whole window an idle notification can
arrive inside, by construction (the dispatch just went idle; nothing has had time to go stale
yet). Reaching for the probe at this call site could therefore never fire: term 2's own
staleness was already a necessary precondition, so gating on a signal that is guaranteed false
inside that same window silently drops every occurrence. The replacement keeps the measured-
conjunction principle unchanged — it substitutes a signal the dispatch ACTUALLY emits (its own
`.return-meta.json` terminal-status transition) for one that structurally cannot fire here, it
does not loosen term 2 into a bare staleness check. The two signals this mechanism has always
rejected outright stay rejected: a process-descendant walk (the recorded holder pid is commonly a
shared ancestor, so descendants cannot be attributed to one dispatch) and `ps | grep`/`pgrep -f`
(forbidden outright by `bounded-build-waiter.md` Rule 2). `dispatch-strand-probe.sh` remains in
use elsewhere (`stranded_suspected` above, now itself phase-aware — see the note at the end of
this subsection) — only THIS call site stops reaching for it.

**Recorded, not acted on in place.** Move 2 forbids interleaving an Agent call with dispatch and
the Postflight Boundary forbids one in Move 3, so the lead never messages the idle agent and
never awaits a further notice. It instead writes the observation to `mt_state_file`'s
`idle_notice_observed` map (`{task_num: dispatch_seq}`, the same null-safe `jq ... > tmp && mv`
shape the file already uses elsewhere) — unchanged — and ADDITIONALLY writes
`idle_notice_recheck_due[t] = {dispatch_seq, due_epoch}` (same null-safe `jq ... > tmp && mv`
shape, `due_epoch` = now + `ORCHESTRATE_IDLE_RECHECK_MIN` minutes), then proceeds to Move 3 for
that task exactly as before.

**Move 4 drains the bounded re-check — the trigger that gets a never-returning dispatch's task
into a postflight run at all.** For each `idle_notice_recheck_due[]` entry past its own
`due_epoch` whose `.return-meta.json` is still non-terminal at the recorded `dispatch_seq`
(checked via `dispatch-return-meta-probe.sh`, the same universal `.return-meta.json`-reading
carrier `orchestrate-dispatch-watchdog.sh`'s `dispatch_resolved()` also uses), the lead stops
that dispatch and runs `orchestrate-cycle-postflight.sh` for that task directly.
`orchestrate-cycle-postflight.sh`'s own `idle_notice` fold-in (described below) already works
correctly once a postflight run for that task happens; this bounded re-check is specifically
what GETS a never-returning dispatch's task into such a run at all. The recognition logic the
fold-in feeds is unchanged.

**Exactly one re-prompt is owed, through the unchanged relay.**
`orchestrate-cycle-postflight.sh` reads `idle_notice_observed[$t]` for the task it is currently
processing and, on a match against that task's own `expected_dispatch_seq`, appends
`idle_notice` to its own folded-in `extra_signals` — routed into the
identical `pending_stall_reprompt[]`/`stall_ledger[]` relay `stall_suspected` and
`stranded_suspected` already share, keyed on the SAME unchanged `stall_reprompted[]` `{task,
dispatch_seq}` idempotency key. No existing field's trigger expression is widened by this:
`extra_signals` is an additive OR term in the relay predicate, never folded into
`stall_suspected` or `stranded_suspected` themselves. The bounded re-check's own forced
postflight run above is what gets a never-returning dispatch's task INTO this read at all; the
idempotency key then bounds it, exactly as it already bounds every other signal, to one
re-prompt per `dispatch_seq` regardless of how many signals fired.

**`stranded_suspected` is now phase-aware.** `dispatch-strand-probe.sh` declines to assert
`stranded` for `research`/`plan` (returns `unknown` instead) — both of its quiescence terms are
structurally vacuous for those two phases (neither writes an artifact or commits until it
finishes). A reader of the `stranded_suspected` passages above should expect this field to never
fire for a research or plan dispatch; `orchestrate-dispatch-watchdog.sh`'s `outer_bound_reached`
alert (itself resolved via `.return-meta.json`, not `.orchestrator-handoff.json` alone) is the
documented fallback signal for those two phases instead.

**The Quota Branch: a pre-trigger discrimination, not a fourth relay input.** A usage-limit
failure legitimately produces the identical idle-notification shape the three-term trigger
above exists to classify — but it is NEVER routed into that trigger, because its own
`failureReason` already names the cause, closing exactly the ambiguity the three-term
conjunction exists to resolve for a *spurious* notice. When `failureReason` names a usage/rate/
quota limit, the lead does NOT write `idle_notice_observed`, does NOT reach
`pending_stall_reprompt[]`, and does NOT wait for `dispatch-strand-probe.sh` confirmation — it
sets `task_quota_exhausted=true` (plus the narrated `task_quota_reset_hint`/`task_quota_model`/
`task_quota_alternatives`, independently optional) and proceeds straight to Move 3, which passes
these through to `orchestrate-cycle-postflight.sh`'s `--quota-exhausted` flag. This is a
DIFFERENT consequence class from every signal above: no stall re-prompt is ever owed (a usage
limit binds account-wide, so re-prompting would hit the identical wall), the task's
pre-dispatch status is restored rather than left in-flight, and the whole run halts immediately
via `quota_exhausted` rather than accumulating toward a per-occurrence cap. Full classification
contract: `context/patterns/infra-failure-discrimination.md`'s quota-class section.

**The Context-Exhaustion Branch: a second pre-trigger discrimination, opposite consequences from
the Quota Branch.** A dispatch that ran out of context mid-phase can ALSO produce an idle
notification carrying the same ambiguous shape — but, like the quota class, it is never routed
into the three-term trigger, because `failureReason` already names the cause (text naming
context/prompt-length exhaustion, e.g. "Prompt is too long", a context-window or token-limit
message). When `failureReason` names context exhaustion rather than a usage/rate/quota limit,
the lead sets `task_context_exhausted=true` (same narrated-judgment kind as
`task_quota_exhausted`) and proceeds straight to Move 3, which passes it through to
`orchestrate-cycle-postflight.sh`'s `--context-exhausted` flag. **Precedence on a conflict**: a
`failureReason` naming BOTH a quota limit and context exhaustion (rare, but not impossible — a
provider's own message text is not under this system's control) resolves to the Quota Branch,
never this one — a usage limit binds account-wide and halts the run, which dominates a
per-dispatch, this-run-recoverable context limit; `orchestrate-cycle-postflight.sh`'s own
`CONTEXT_EXHAUSTED` arm is reached only as an `elif` after its `QUOTA_EXHAUSTED` arm's `if` has
already been checked, mechanically enforcing the same ordering. This is a THIRD consequence
class, distinct from both the ordinary three-term trigger and the Quota Branch: UNLIKE the quota
class, a stall re-prompt IS still owed (the committed work is real and per-dispatch recoverable,
not an account-wide wall), the task's pre-dispatch status is left exactly where it is rather than
restored (nothing to roll back to — the phases already landed are genuine progress), and the run
does NOT halt (this is per-dispatch, not account-wide). The one re-prompt this class owes gets
its own narrowed remedy text — see "Signal-Conditioned Remedy Text" below — because the
*default* Abandoned Wrap-Up instruction (re-run verification in the foreground) is actively
counterproductive for a dispatch that just ran out of context. Full classification contract:
`context/patterns/infra-failure-discrimination.md`'s Context-Exhaustion Class section.

---

## Prior Decisions vs. Current Description: Precedence

A generated dispatch file can carry two inputs that look equally authoritative but are not: a
"## Prior Decisions" section relaying an answer the lead's batched `AskUserQuestion` relay
settled in an earlier cycle, and the task's own current "## Description", which may have been
amended by an operator or a later cycle *after* that answer was recorded. The two sections carry
no cross-reference to each other in the dispatch file's own text, so a reader — human or
dispatched agent — needs one place that states which one governs. This section is that place;
`orchestrate-build-dispatch.sh` (the composer) and `orchestrate-record-decision.sh` (the writer)
both implement the rule stated here, and a reader of a generated dispatch file applies the same
rule by eye.

The rule, in order:

1. **`.decisions.json` is historical and immutable.** Once an entry is appended by
   `orchestrate-record-decision.sh`, it is never rewritten, edited, or removed by a later cycle —
   see `handoff-schema.md`'s "Decisions File Schema (`.decisions.json`)" section. A superseded
   entry stays on the record exactly as answered; only how it RENDERS in a later dispatch changes.
2. **The task's current `## Description` is always the authoritative instruction.** Whatever a
   Prior Decision settled, the live Description is what the dispatched agent is working from. A
   Prior Decision exists to save the agent from re-asking a question already answered — it is
   never licensed to override a later, more specific instruction sitting elsewhere in the same
   dispatch file.
3. **A Prior Decision renders `POTENTIALLY SUPERSEDED` exactly when its recorded
   `description_fingerprint` does not match the current description's digest.** Both sides
   compute the identical `printf '%s' "<description>" | sha256sum` digest (the one authoritative
   shape, defined in `handoff-schema.md`'s schema section) — the writer at answer time, the
   composer at render time, over the description then current in each case. A mismatch means the
   description has changed since the answer was recorded.
4. **On such a conflict the current Description governs, and the agent follows it, not the
   superseded answer.** The composer never suppresses the superseded entry's text (question,
   answer, cycle, timestamp all stay fully visible) and never silently picks a side — it marks
   the conflict and states the precedence; resolving it in the dispatched agent's own work is
   still the agent's judgment call, exactly as before, but now made with the conflict visible
   rather than hidden behind an unqualified settled-claim.
5. **An entry carrying no `description_fingerprint` cannot be verified, and renders as
   settled.** Absence of the field means "staleness cannot be checked" — never "confirmed not
   stale." This is a known, accepted consequence of the no-mutation constraint in rule 1 above:
   every record written before this field existed (and any record written on a host without
   `sha256sum` available) is permanently unverifiable by this mechanism. A reader must not mistake
   an unmarked old entry for a confirmed-current one — it is simply outside what this detector can
   see. This is the accepted, permanent limitation; it is not a bug to be fixed by retroactively
   mutating existing `.decisions.json` records, which rule 1 forbids.

Two further approximations are accepted deliberately, in both directions:

- **Over-surfacing is preferred to under-surfacing.** An inconsequential description edit (a typo
  fix) flips the digest and marks an entry that still holds in substance. This is accepted: a
  reader re-confirming a still-good answer costs little, while a silently-stale answer treated as
  settled is the failure this mechanism exists to prevent.
- **The fingerprint is taken at recorder-write time, not at the instant the user answered.** The
  two moments are expected to coincide in practice (the write happens in the same loop branch move
  that just received the answer), so this is a negligible approximation, not a race condition this
  mechanism tries to engineer around.

---

## Recording, Emitting, and Adjudicating a Route's Obligation

A Prior Decision can be more than a settled preference — it can be a **route**: an answer chosen
specifically to get past a concrete obstruction. A route carries a claim a plain preference does
not: that the chosen path actually resolves the obstruction it was offered against. Nothing
described in the precedence rule above checks that claim, because staleness (has the description
changed?) and discharge (does the route actually solve the problem?) are different questions. This
section states how the discharge claim is recorded, emitted, and adjudicated, split across three
mechanisms that each do exactly one part and no more:

1. **The writer records the claim.** `orchestrate-record-decision.sh`'s optional `--obligation`
   argument lets the agent proposing a route name, concretely, the specific obligation that route
   is claimed to discharge (schema: `handoff-schema.md`'s "Decisions File Schema" section). The
   writer never evaluates the claim — it only persists it, exactly as it persists `question` and
   `answer`.
2. **The composer emits the claim.** `orchestrate-build-dispatch.sh`'s "## Prior Decisions"
   rendering carries an entry's `obligation` forward as an inline `Obligation: ...` line, and,
   when at least one rendered entry carries one, an instruction to verify discharge before
   beginning phase work. The composer never evaluates whether the route actually discharges the
   named obligation — it only forwards the claim and the duty to check it, the same
   emit-never-adjudicate split `context/formats/report-format.md`'s "Owner ruling — split by
   capability" paragraph already states for this composer's structurally closest existing
   feature (the Premise Re-Validation block).
3. **The receiving agent adjudicates the claim.** Only the dispatched agent, with the phase's own
   artifacts in hand, is positioned to judge whether the route actually resolves the obstruction
   it names. If it does, the agent proceeds on the settled answer exactly as before. If it does
   not, the agent does not re-ask the original question — re-litigating a settled answer is
   exactly what this section's adjacent "Prior Decisions vs. Current Description" rule already
   guards against — it instead returns a NEW, specific blocking `user_decision` naming the second
   obstruction the route leaves unaddressed.

This split is why no mechanical validator sits between recording and dispatching: judging whether
a route discharges an obligation is a semantic relation between two arbitrary spans of text — the
same shape of judgment the Premise Re-Validation block's own design already declined to automate
for the same reason. A route's informed adjudication is therefore the intended working case for
this contract, not a fallback for when something else failed.

---

## Diagnosing Dispatch Liveness: A Probe for External Watchers

This is guidance for a non-mechanical external watcher of a dispatch -- an operator, an
orchestrator session reasoning about a sibling, a teammate relay -- deciding whether a dispatch
that has gone quiet is still working or has actually stranded. It is not a new mechanical signal:
`stall_suspected` above is the worked example of getting this right mechanically, and the two
discriminating signals named here are what a human or an ad hoc judgment call should reach for
when no such mechanical signal is available for the phase in question.

**The two discriminating signals**: artifact mtimes actively advancing (the dispatch's report,
plan, or summary file still being rewritten), and a live child-process tree (the dispatch, or a
subagent it spawned, still running). Either one, observed to be current, is evidence the dispatch
is working, not stranded.

**This guidance is now mechanized, minus one term.** `dispatch-strand-probe.sh` is the
mechanical form of exactly this human judgment call: it mechanizes the artifact-mtime term
verbatim (newest mtime under the task directory, excluding `.lock/` and `.dispatch/`, compared
against the staleness cutoff) plus a commit-quiescence term this guidance does not separately
name, but it deliberately does NOT mechanize the live-child-process-tree term. The recorded holder
pid is commonly a shared ancestor `claude` process (`pid_source: ancestor-claude`), so descendants
cannot be attributed to one specific dispatch, and name-matching process lookups (`ps | grep`,
`pgrep -f`) are forbidden outright by `context/patterns/bounded-build-waiter.md` Rule 2 — the
same prohibition that makes this term mechanizable for a human (who can look at the whole process
tree and use judgment) but not for a script (which cannot safely narrow that tree to one
dispatch). See `context/patterns/task-lock.md`'s "`held-live` Interpretation Is Context-Dependent,
Not Universal" subsection for the probe's full contract, including why a live pid is weaker
evidence in this monitoring context than it legitimately is during lock acquisition.

**The false signal, stated explicitly**: the absence of a handoff file is NOT evidence of a
stall. The research phase never writes one in any mode -- a fact this document already states as
part of `stall_suspected`'s own scoping rationale above (`stall_suspected` applies only when
`phase` is `plan` or `implement`, precisely because the research phase's own missing-report case
is already owned by `report_missing` and the D4 message-findings recovery, not by a handoff
check). More generally, "has not reached its closing write yet" and "never will" are
indistinguishable from presence or absence of that one file alone; this is exactly the
misdiagnosis recorded above for a dispatch later confirmed, by its artifact mtimes advancing
throughout the window, to have been actively working the whole time.

**This guidance does not change `stall_suspected`'s trigger predicate.** It remains scoped
exactly as described above, deliberately, with no new evidence produced here that would justify
reopening it. Widening that predicate with an OR against handoff-absence would destroy its only
discriminating signal: a handoff genuinely not yet due and a handoff that will never arrive are
indistinguishable from absence alone, which is the same freshness problem
`docs/architecture/handoff-schema.md`'s "Readers MUST check freshness" section already states for
a handoff found present but stale -- absence carries even less information than a stale file
does.

**See also**: a live child-process tree that has gone quiet is not always a stall in the sense
this section probes for -- it may be the harness's own auto-backgrounding of an ordinary
foreground call, a distinct shape from an actually-stranded dispatch. See
`context/patterns/bounded-build-waiter.md`'s "Shape Taxonomy: Three Ways a Wait Goes Wrong,
Distinguished by Trigger" section for that distinction.

---

## Rolling Dispatch in Move 2/3

Goal (a) of the rolling-dispatch-and-shared-record-scope decision: a returning dispatch's
postflight runs, and newly eligible work is re-admitted and dispatched, without waiting on every
sibling Agent call from the SAME cycle to return first. This section carries the full mechanics
`skills/skill-orchestrate/SKILL.md` only points at, per that file's own pointer-dense convention
under its per-file eager-load ceiling.

**What the cycle barrier was.** Before this mechanism, Move 2 issued every `dispatch[]` row's
Agent call in one message, and Move 3's per-row postflight loop ran only "after ALL Agent calls
from Move 2 complete" -- a hard barrier. A cycle's own wall-clock cost was therefore bounded below
by its SLOWEST dispatch, not its fastest: a task that returned in two minutes still waited behind
a sibling still running twenty minutes later before its own postflight -- and, more importantly,
before any task NEWLY ELIGIBLE because that fast task completed could be admitted and dispatched
at all. The cycle budget (`MAX_CYCLES_MT`, incremented once per wave regardless of outcome) is
spent on *waves*, not wall-clock time, but a wave that waits out its slowest member before
starting the next one still wastes the real time a rolling model would have used productively.

**The drain-loop model.** Move 2 issues every `dispatch[]` row's Agent call as before, in one
message, but now additionally passes `run_in_background: true` and a deterministic `name`
(`t{task}_ds{dispatch_seq}`, derived from the task number and the `dispatch_seq` this cycle
minted for it -- both already known at Move 2 time) to each call, and records the returned
name/id into `mt_state_file`'s new `dispatch_agent_names` field (see "Loop-Owned Runtime State"
below for its full shape). Move 3's entry condition changes from "after ALL Agent calls from
Move 2 complete" to a DRAIN LOOP: on each completion notification (whichever dispatch finishes
first), run that ONE row's postflight -- the existing per-row body is unchanged; only when it
runs moves, not what it does -- then re-derive eligibility over the remaining task set and
dispatch any newly-eligible task via a SECOND, narrower `orchestrate-cycle-plan.sh` call before
returning to wait for the next completion. This repeats until every `dispatch[]` row from this
cycle (both the original wave and any mid-cycle re-admissions) has had its postflight run.

**The re-admit step.** The second `orchestrate-cycle-plan.sh` call is scoped to the REMAINING
eligible set only -- the tasks not already dispatched this cycle and not yet terminal -- and
carries `--in-flight-tasks <csv>` naming every task number still awaiting its own Move 3
postflight (the original wave's members that have not yet completed, OR an earlier mid-cycle
re-admission that is itself still in flight). The flag is unioned
into that call's own `build_contended_manifest` invocation (see
`scripts/lib/territory-contention-lib.sh`'s own header comment on that function for the full
caller contract), so the V5 contention manifest this narrower call writes still protects every
still-in-flight sibling's declared `file_scope`, not only the newly re-admitted subset this call
itself processes. It does NOT add those task numbers to this call's own eligibility, admission,
or dispatch consideration -- they are not re-evaluated, re-admitted, or re-dispatched by this
call at all; they are already dispatched, from an earlier call this same cycle, and are tracked
here so their OWN already-established contention is not silently dropped.

**A re-admit call neither resizes the pool nor counts as an idle cycle.** It is narrower than
the batch by design, and it is one of several calls inside a single logical cycle. The shared
work-cycle pool is therefore sized from the registered batch width, never from this call's
positional count (see "MAX_CYCLES Enforcement"), and a re-admit call that dispatches nothing
moves neither convergence-guard tally (see the `consecutive_no_dispatch_cycles` field under
"Loop-Owned Runtime State"): with a sibling still running, "this call dispatched nothing" is
not evidence that the batch is stuck. The presence of `--in-flight-tasks` is what marks a call
as a re-admit call for that classification.

**Why the union, not the newly-admitted subset alone.** `build_contended_manifest` OVERWRITES
(or, when passed fewer than two task numbers, REMOVES) the per-session manifest on every call --
it is not a merge across calls. A mid-cycle re-admit call whose own newly-admitted subset happens
to be a single task would, absent the union, call `build_contended_manifest` with just that one
task number; the function's own `< 2` branch would then remove the manifest outright, even if
two or more ORIGINAL-wave siblings are still genuinely in flight and sharing a contended path --
silently stripping `git-commit-scoped.sh`'s V5 first-claim lease protection from an uncommitted
in-flight sibling mid-commit. The union prevents this: as long as the TRUE in-flight count (old
plus new) is two or more, the manifest is rebuilt correctly over all of them, regardless of how
narrow any one re-admit call's own newly-admitted subset is. See
`scripts/tests/test-orchestrate-cycle-plan.sh`'s Group 49 for the fixture pair that demonstrates
both the fix (manifest survives with `--in-flight-tasks` supplied) and the hazard it closes
(manifest is wrongly stripped without it).

**Interaction with the dispatch watchdog and `dispatch_seq` identity.** The dispatch watchdog
(`orchestrate-dispatch-watchdog.sh`, launched once per cycle in Move 2, never awaited) is keyed
on `task:dispatch_seq` pairs exactly as before; a mid-cycle re-admission mints its OWN new
`dispatch_seq` for the task it dispatches (via the second `orchestrate-cycle-plan.sh` call's
ordinary dispatch-seq-minting path), so a newly-admitted task's watchdog alert rows are
distinguished from the original wave's by that fresh `dispatch_seq`, exactly as two tasks within
one ordinary (non-rolling) cycle already are. The watchdog itself needs no change: it already
reads whichever `task:dispatch_seq` pairs it was launched with, and a mid-cycle re-admission's own
newly-dispatched row is a new pair like any other -- it is simply added to the SAME watchdog
invocation's alert file the original wave's pairs already write to, not a second watchdog
process. `dispatch_agent_names` (Move 2's new per-task recording, named above) is a SEPARATE
identity axis from `dispatch_seq`: the former addresses a specific Agent-tool call for the drain
loop's own completion-matching purpose, the latter is the engine's pre-existing per-dispatch
identity used everywhere else (postflight, the watchdog, `defer_ledger`, the contention
manifest). Neither substitutes for the other.

**The degrade rule, stated explicitly.** If the harness rejects or silently drops
`run_in_background`/`name` on the Agent tool call (see `context/patterns/background-agent-
dispatch.md` for the directly-observed finding that a DISPATCHED SUBAGENT's own Agent tool has
no `run_in_background` parameter in its schema at all, and states outright that `name` is
"not available in this context" -- evidence consistent with, though not dispositive of, the same
restriction applying to the top-level session), every Agent call from Move 2 resolves
synchronously exactly as it always has, and the drain loop reduces to today's barrier with NO
further action required: there is no completion notification to drain, because every call has
already returned by the time Move 2's own message completes. This is not a separate code path to
maintain -- it is the natural consequence of the drain loop's own entry condition ("on each
completion notification") never firing more than once, synchronously, for the whole batch. A
degrade is therefore silent and safe by construction, never a broken or half-finished state.

**What is, and is not, confirmed.** The shell-observable half of this mechanism -- the drain
loop's re-admit step composing a correct narrower `orchestrate-cycle-plan.sh` call, and the
contention-manifest union surviving a mid-cycle rebuild -- has its own fixture coverage (Group 49
above). The harness-capability half -- whether a real top-level `/orchestrate` session's Agent
tool actually honors `run_in_background`/`name` so one task's postflight genuinely starts its
dependent before every sibling returns -- is NOT confirmed by any shell fixture, and cannot be:
no suite can exercise the harness's own Agent tool. `context/patterns/background-agent-
dispatch.md` records the evidence available and what would actually confirm the remaining half.
Report this mechanism as delivered-but-not-end-to-end-confirmed, never as confirmed capability.

---

## Move 1's `orchestrate-cycle-plan.sh` Call: Why It Is Sub-Case 3b, Not 3a

`skill-orchestrate/SKILL.md`'s Move 1 invocation block documents this call's full rationale only
in compact form, for eager-context-budget reasons (`skills/skill-orchestrate/SKILL.md` carries
its own per-file eager-load ceiling); this section carries the complete argument instead.

This one call is a sub-case-3b call in `external-process-wait.md` Rule 1's terms, not sub-case
3a: it performs the whole of Move 1 *including* the Inter-Cycle Redeploy Checkpoint (a pre
`verify-deploy.sh --skip-slow` findings snapshot, then `deploy-headless.sh --skip-verify`, then a
post `verify-deploy.sh --skip-slow` snapshot, and on a new finding a further confirm snapshot) —
a composite that can exceed the Bash tool's 600s ceiling even with the `timeout` parameter raised
to its maximum. Raising the parameter alone (sufficient for a 3a call) does NOT resolve this one;
it needs `bounded-build-waiter.md`'s "Sizing a Wait Near the Per-Call Ceiling" shape instead.

A second, sharper reason the `plan_json=$(bash ... )` command-substitution
shape could not stand as written: if the harness backgrounds that call, the captured stdout is
lost outright — there is no log to poll and no way back to the JSON. The shape now documented in
SKILL.md's Move 1 block redirects stdout to a log under the session's own runtime directory and
reads the JSON back from it, so a backgrounded call stays recoverable.

---

## Loop-Owned Runtime State: `mt_state_file` Field Reference

**This is now the only engine's runtime state file** — `specs/.orchestration/.orchestrator-multi-state-${session_id}.json`, initialized once per invocation (including a single-task-number invocation, which is simply a batch of one). The field list below is the authoritative reference; `skill-orchestrate/SKILL.md` itself carries only the initialization call, not this narrative.

Core identity and counters: `session_id`, `task_numbers`, `waves` (diagnostic echo, recorded not consumed — eligibility is re-derived fresh every cycle from current task statuses plus `dependency_graph`, never from a pre-computed wave schedule), `max_cycles` (the unclamped shared pool value, `task_count * PER_TASK_CYCLES`), `cycle_count: 0`, `failed_tasks: []`, `failed_tasks_cause: {}` (map task_num string -> charging cause; written ONLY by the dependency charge site below, with the literal value `"dependency"` — every other charge site writes no tag at all, and an absent key reads as JSON `null`, which never equals `"dependency"`; read only by the per-cycle re-derivation step described in "What may be charged to `failed_tasks`, and by whom" above, which is the ONLY thing that ever deletes a key from this map), `completed_tasks: []`, `current_statuses: {}`, `task_summaries: {}` (map task_num -> the handoff `summary` string from that task's most recent dispatch, upserted unconditionally on `dispatch_status`/verdict at `orchestrate-cycle-postflight.sh`'s WORK (j) block, guarded only on the string being non-empty — overwrite semantics, mirroring `current_statuses`' map convention, no append; read exactly once, at the batch report's terminal render step, never per-cycle, to compose the consolidated output's leading why-account paragraph), `task_dirs: {}`, `research_agents: {}`, `implement_agents: {}`, `descriptions: {}` (map task_num -> task description, written once per task and read by dispatch composition for both prompt interpolation and Dispatch Prep's hard-required `description` precondition), `infra_failures: {}` (map task_num -> count, default 0, flat `MAX_INFRA_FAILURES=3` per task — not scaled by `task_count`), `dispatch_start_ts: {}` (map task_num -> unix seconds, written at dispatch time), `dispatch_seq_counter: 0` (batch-scoped monotonic counter, never repeats a value across the whole batch), `dispatch_seq: {}` (map task_num -> the `dispatch_seq` minted for that task's most recent dispatch).

`deferred_self_modifying: []` — an APPEND-ONLY OBSERVATION LOG (persists across every cycle of this same `mt_state_file`, never reset mid-invocation) of task numbers the self-modification gate has deferred at least once this invocation. It is NOT an eligibility-exclusion set: a task appearing in this log is not thereby excluded from a later cycle's `eligible_tasks`. The defer is re-evaluated fresh every cycle from `eligible_tasks` and the candidate's own `file_scope`, using the same convergence mechanism `file_scope_collision` uses, and clears on its own once the co-dispatched sibling that caused it leaves `eligible_tasks`. A second, independent, per-cycle exit condition also bounds this: the designated-candidate tie-breaker inside `orchestrate-batch-admit.sh` admits exactly one self-modifying candidate (the lowest task number) on every cycle, so N self-modifying candidates converge to full dispatch in at most N cycles by construction.

**In-flight session registry** (adjacent to, not part of, `mt_state_file`): the batch registers under its bare `session_id`, with the full `task_numbers` set as the CSV, via `task-lock.sh session-register`. Best-effort and non-blocking — a registration failure never affects any admission, dispatch, or eligibility decision.

Two invocation-scoped fields backing the inter-cycle redeploy checkpoint (full contract in `context/patterns/batch-orchestration-guardrails.md`'s "The Inter-Cycle Redeploy Checkpoint" subsection; this checkpoint's own `deploy-headless.sh` call passes `--skip-verify`, so a landed deploy on this path exits `4` with `RESULT=landed_verify_skipped` -- a LANDED outcome, routed identically to exit `0`/`3` by the checkpoint's own `-eq 1 || -eq 2` not-landed predicate, never a failure by itself): `deferred_deploy_checkpoint: []` (task numbers excluded for the remainder of the invocation because a checkpoint gate — `deploy-headless.sh` or `verify-deploy.sh` — failed; a distinct set from `deferred_self_modifying`, since the two causes have different operator remedies) and `deployed_critical_paths: []` (critical paths already redeployed this invocation, backing the idempotence guard so the checkpoint does not re-fire on the same path every cycle). Alongside them are `consecutive_no_dispatch_cycles: 0` and `remedy_cycles_since_dispatch: 0`, the convergence guard's two tallies. Every `orchestrate-cycle-plan.sh` call that reaches a terminal emit site with a non-empty `eligible_tasks` is classified into exactly one of four classes, tested in this order: **progress** (at least one real dispatch row) resets both tallies to 0; **remedy** (zero dispatch rows, at least one `aux_dispatch[]` row) leaves `consecutive_no_dispatch_cycles` unchanged and increments `remedy_cycles_since_dispatch`; **re-admit** (zero dispatch rows, zero aux rows, `--in-flight-tasks` non-empty) leaves both unchanged, because a rolling re-admit call is not a cycle boundary; **idle** (none of the above — from any cause, admission defer through acquire-time lock failure, build failure, identity mismatch, the identical-dispatch halt, or an H1 hard-mode phase-selection refusal) increments `consecutive_no_dispatch_cycles`, and the run stops at 3. A remedy cycle never resets the idle tally, so alternating idle and remedy cycles still reach 3. The remedy path carries its own bound: the run stops once `remedy_cycles_since_dispatch` exceeds `(MAX_BLOCKER_ESCALATIONS + 1) * ntasks`, the longest designed remedy chain for the registered batch (per task, `MAX_BLOCKER_ESCALATIONS` blocker-research rows plus the one plan-revision row that consumes the carrier), which is what ends a `probe` row whose carrier is never written. Both stops report `stop.reason: convergence_guard` and are told apart by `stop.message`: the idle message lists the zero-dispatch causes and states that remedy cycles and re-admit calls are excluded from its count; the remedy message names each aux row's task and kind and the carrier file that is probably not being written. This classification is deliberately not the `plan_cache` write guard's predicate, which stays `out_dispatch_rows`-only: that guard asks whether a composition charged a budget and may be replayed for free, this one asks whether the batch is stuck. Also invocation-scoped: `verify_deploy_baseline_notices: []` (an append-only observation log of every checkpoint firing that proceeded past a pre-existing, or confirmed flaky/unrelated, `verify-deploy.sh` failure; entries shaped `{"cycle": <int>, "gate": "verify-deploy.sh", "pre_findings": <int>, "post_findings": <int>, "new_findings": <int>, "post_exit": <int>, "filtered": <bool>}`, where `filtered:false` marks the original, temporally-pre-existing case (`new_findings` always `0`) and `filtered:true` marks the confirmation/attribution-filtered case (`new_findings` is the pre-filter candidate count; the entry additionally carries `flaky_count`/`flaky_findings`, `unrelated_count`/`unrelated_findings`, and `blocking_count: 0` — see `context/patterns/batch-orchestration-guardrails.md`'s "Confirmation and attribution filters" subsection for the full filter pipeline); never read by any eligibility check, all-terminal check, circuit breaker, convergence guard, or admission branch — written for reporting only, read and rendered at the batch-postflight move; never merged into `defer_ledger`).

Two more fields back the **forward-progress invariant** (full contract in `context/patterns/batch-orchestration-guardrails.md`'s "The Forward-Progress Invariant" subsection): `defer_ledger: []` (an append-only observation log of every per-cycle defer/exclusion event, entries shaped `{"task": <int>, "defer_reason": <string>, "collision_scope": <string|null>, "cycle": <int>, "detail": <string>}`, with one `defer_reason`-specific extension: a `"deploy_checkpoint"` entry reached via the confirmation/attribution filter pipeline (see `context/patterns/batch-orchestration-guardrails.md`'s "Confirmation and attribution filters" and "Gate depth" subsections) also carries `depth_disagreement: <bool>`, set `true` when `deploy-headless.sh`'s own `--skip-slow` verify passed yet the checkpoint's own (matching-depth, also `--skip-slow`) comparison still found a blocking finding -- EFFECTIVELY DEAD in real operation since the checkpoint's `deploy-headless.sh` call now always passes `--skip-verify` (see `context/patterns/regeneration-is-manual-only.md`'s `--skip-verify` subsection), so `deploy-headless.sh`'s own verify does not run at all on this path and this field is always `false` there; retained for the fixture test that exercises it directly and for the operational `--skip-verify` rollback path; never read by any eligibility/admission decision, not a fifth admission gate, additive to `deferred_self_modifying` and `deferred_deploy_checkpoint` rather than a replacement) and `detected_defects: []` (an append-only observation log of every system-defect detection that fired during the run; the single canonical definition of the field's contract across the whole engine, since there is only one engine file). `detected_defects` entries are shaped `{"task": <int>, "defect_class": <string>, "attributed_source_path": <string>, "detecting_site": <string>, "cycle": <int>, "detail": <string>, "record_result": <string|null>}`, and `task` is always populated. The append fires whenever the caller's own detection fires and is never gated on `system-defect-record.sh`'s exit code or a suppression value — the recorder's dedup key is cross-run, while this log answers "what fired during THIS run." Each append emits `[orchestrate] [system-defect:auto] queued for postflight summary — defect_class=<CLASS> attributed_path=<PATH> detecting_site=<SITE>` immediately, so a detection is never a silent no-op. **Absolute constraint**: no site in this mechanism may call `AskUserQuestion` — `orchestrator_mode` means no human is watching mid-run, so accumulate-then-render is the deterministic default (this is a distinct, unrelated mechanism from the `user_decision`/`AskUserQuestion` relay the loop's branch move performs; do not conflate the two). `detected_defects` is additive to `defer_ledger` and to `verify_deploy_baseline_notices`, never merged into either — three separate logs, three separate operator remedies. It is never consulted by `exit_status` branch selection: a batch that succeeded and also observed a defect is still a successful batch.

`forward_progress_violated: false` — initialized false, computed and written once at the batch-postflight move from `dispatch_start_ts`; never read by any loop condition. `idle_overlap_ledger: []` — an append-only observation log of every admitted verdict a cycle carries with a non-empty `idle_overlap_advisory`, entries shaped `{"task": <int>, "colliding_task_number": <int>, "colliding_task_status": <string>, "overlapping_path": <string>, "cycle": <int>}`; follows `defer_ledger`'s exact MUST NOT — never read by any eligibility/admission decision, and never merged into `defer_ledger` since the candidates it names were admitted, not deferred.

`route_verdicts: []` — an append-only log of every route-verdict policy decision this invocation
made, entries shaped `{"task": <int>, "verdict": <string>, "phase": "research"|"plan", "from_group":
<string>, "to_group": <string>, "disposition": "accepted"|"refused:<gate-name>"}`. Written by
`apply_route_verdict_policy`/`route_verdict_policy_refuse` (see the "Route-Verdict Policy" section
above) once per accepted or refused proposal; read by `orchestrate-conclusion-roadmap.sh`, which
renders a "route verdicts: N re-routed" clause from it in the batch's own conclusion output. Like
`idle_overlap_ledger` above, this array existed with no writer before this policy; unlike the
durable `route_verdict_history` this mirrors (`specs/state.json`, trimmed to 10, cross-invocation),
`route_verdicts` is this ONE invocation's own in-memory/mt-file log only — never read by any
eligibility, admission, or convergence check.

Three fields back the **stall re-prompt relay** (see "Abandoned Wrap-Up" above for the full
mechanism, including its "The Strand Variant: `stranded_suspected`", "Idle-Notice Variant", and
"Signal-Conditioned Remedy Text" subsections): entries in `pending_stall_reprompt[]` and
`stall_ledger[]` can now originate from `stall_suspected`, `stranded_suspected`, a watchdog
`outer_bound_reached` alert row, an idle-notice observation, and/or a context-exhausted dispatch
(the Idle-Notice Variant's Context-Exhaustion Branch) — `orchestrate-cycle-postflight.sh`'s own
folded-in
`$susp or $strand or ($extra_signals != "")` predicate (folded in from `skill-orchestrate/
SKILL.md`'s former Move 3 inline bash; see `orchestrate-cycle-postflight.md`'s "What The Script
Owns vs. What The Callers Own" section), unchanged idempotency key. `pending_stall_reprompt: []`
— written by `orchestrate-cycle-postflight.sh` on a first-occurrence of any of the five, entries
shaped `{"task": <int>, "dispatch_seq": <int>, "phase": <string>, "agent": <string>, "cycle":
<int>, "signal": <string>, "phases_completed": <int>, "phases_total": <int>}` (`agent` is the
`subagent_type` the original dispatch used, so Move 4's relay can re-dispatch to the same one;
`signal` is `"stall"`, `"strand"`, `"outer_bound"`, `"idle_notice"`, or `"context_exhaustion"`,
`"+"`-joined when several fire on the same dispatch, so a reader can always tell which
detector(s) triggered this entry; `phases_completed`/`phases_total` are corroborated from the
plan's own phase headings — the Context-Exhaustion Branch's own "Signal-Conditioned Remedy Text"
reads these two to name the open phase, every other signal carries them unused); read and
drained by Move 4's batched relay. `stall_reprompted: []` — written by Move 4 once its relay call
and follow-up postflight have run for an entry, shaped `{"task": <int>, "dispatch_seq": <int>}`;
read by `orchestrate-cycle-postflight.sh`'s own folded-in suppression guard to bound the
obligation to exactly one re-prompt per `dispatch_seq`, regardless of which signal(s) fired.
`stall_ledger: []` — an
append-only observation log of every occurrence of any of the five, entries shaped `{"task":
<int>, "dispatch_seq": <int>, "phase": <string>, "cycle": <int>, "signal": <string>,
"phases_completed": <int>, "phases_total": <int>}`, following
`defer_ledger`'s exact MUST NOT: never read by any eligibility, admission, all-terminal, circuit
breaker, or convergence check, and never merged into `defer_ledger` or `idle_overlap_ledger`.

`idle_notice_observed: {}` — map task_num (string) -> the `dispatch_seq` an idle notice was
observed against for that task, written by the Idle-Notice Variant rule at the end of Move 2
(null-safe `jq ... > tmp && mv`, never an Agent call) and read by
`orchestrate-cycle-postflight.sh`'s own folded-in bookkeeping, inside Move 3's per-task loop, to
decide whether to append `idle_notice` to that task's `extra_signals`. Distinct from the three
relay fields above — the sentence introducing them names exactly three on purpose, and this
field is not a fourth member of that count; it is the observation log the idle-notice rule
itself owns, upstream of the relay those three fields back.

`idle_notice_recheck_due: {}` — map task_num (string) -> `{dispatch_seq, due_epoch}`, written
beside `idle_notice_observed` at the SAME Move-2 call site (same null-safe `jq ... > tmp && mv`
shape) and DRAINED by Move 4: for each entry past its own `due_epoch` whose `.return-meta.json`
still reports non-terminal at the recorded `dispatch_seq`, the lead stops that dispatch and runs
`orchestrate-cycle-postflight.sh` for that task directly (see the Idle-Notice Variant subsection
above). This is the mechanism that actually gets a never-returning dispatch's task into a
postflight run at all; `idle_notice_observed`'s own fold-in logic inside that run is unchanged.

`quota_halt: null` — `{reset_hint, model, alternatives}` | `null`, written by
`orchestrate-cycle-postflight.sh`'s QUOTA_EXHAUSTED classification arm (never by SKILL.md
itself) and read-only here, consumed once by `orchestrate-cycle-plan.sh`'s `cycle_plan_admission`
to emit the whole-run `quota_exhausted` stop (see the Idle-Notice Variant's Quota Branch above).
Never cleared: `mt_state_file` is minted fresh per `/orchestrate` invocation, exactly the right
lifetime for a whole-run halt marker, so a later invocation never inherits a stale one.

`dispatch_agent_names: {}` — map task_num (string) -> the deterministic `name`
(`t{task}_ds{dispatch_seq}`) Move 2 passed to that task's own Agent-tool call under rolling
dispatch (see "Rolling Dispatch in Move 2/3" above for the full mechanism), written at dispatch
time and read by the drain loop to correlate an arriving completion notification back to its own
`dispatch[]` row. A SEPARATE identity axis from `dispatch_seq` -- addressing one specific
Agent-tool call for the drain loop's own completion-matching purpose, not the engine's
pre-existing per-dispatch identity used everywhere else. Empty (or absent per-task) under the
degrade path, where no completion-matching is ever needed because every call already resolved
synchronously before Move 2's own message completed.

**Not to be conflated with IDENTICAL DISPATCH HALT**: `orchestrate-cycle-plan.sh`'s
`identical_dispatch_streak`/`identical_dispatch_halted` mechanism is a near-synonymous but
distinct guard. It is a **cross-cycle convergence guard**, keyed on the composed dispatch file's
own content hash, answering "the same instructions keep being re-issued and nothing changes" —
and it halts the task for the rest of the run after a second consecutive identical dispatch.
`stall_suspected` is a **within-dispatch liveness signal**, answering "this one agent went idle
mid-turn without finishing" — and it triggers exactly one re-prompt, never a halt. Neither
substitutes for the other: a task can stall without ever producing an identical dispatch (it
never returned to be compared), and a task can loop on identical dispatches without ever
stalling (each dispatch returns cleanly, just with no new progress).

**Related work, not relied on here.** A per-dispatch cost-and-timing record (recording wall-clock
and token spend per dispatch for later analysis) would make a stall visible *after the fact*, in
a retrospective report — but it neither prevents nor detects one at the time it happens, so it is
not a substitute for `stall_suspected`. Cross-batch session liveness (detecting whether a
concurrent `/orchestrate` invocation on the same repository is still alive) addresses a different
axis entirely: liveness *between* separate batch invocations, not *within* a single dispatch's
own turn. Both are complementary, independent concerns; neither is a dependency of the mechanism
this section documents.

## Consolidated Output and Exit-Status Resolution

After the lifecycle-cycling loop exits (all terminal, no eligible tasks, or the cycle cap reached), the loop's own postflight/branch move:

**Executable source of truth, items 2, 3, 6, 7, 8, 9 (plus `task-lock.sh queue-finish`):**
`scripts/orchestrate-conclusion-finalize.sh`, a third sibling script at the same Move 4/5
boundary as the Batch Gate Stage and the Roadmap-Update Stage below, called unconditionally near
the end of Move 4 (after the batched `AskUserQuestion`/stall-reprompt relays -- a stall
re-prompt's follow-up postflight can move a task into `completed_tasks`/`failed_tasks`, which
this script's own reads must see -- and after the Batch Gate Stage launch and the Roadmap-Update
Stage call). It independently re-reads everything it needs directly from `--state-file`, prints
the resolved `exit_status` on stdout for the caller to capture, and performs items 6-9 as a
single invocation: writing `.return-meta-multi-${session_id}.json`, the non-blocking residue
check, the session-registry release, and the `completed_tasks`-only `.dispatch/` removal; it
also calls `task-lock.sh queue-finish` to archive the queue record (never `rm -f`). **Items 1, 4
and 5 stay lead-side**: item 5 is the consolidated-output template render, whose output must be
HELD for Move 5 Step 6's sole emission site -- a script's own process ends with this call, so it
cannot carry a render across the Agent-tool turn boundary the way the lead's own held variable
does; items 1 and 4 are the reporting narration that render feeds, inseparable from item 5 for
the same reason. This script implements the COMPLETE three-branch `exit_status` precedence
documented above, in the document's own order, so no caller is ever left to finish a partial
precedence from prose.

1. Reads `completed_tasks`, `failed_tasks`, `deferred_self_modifying`, `deferred_deploy_checkpoint`, `dispatch_start_ts`, `defer_ledger`, `idle_overlap_ledger`, `verify_deploy_baseline_notices`, `detected_defects`, `current_statuses`, and `cycles_used` from `mt_state_file`.
2. Computes the forward-progress invariant: `forward_progress_violated = true` when `task_numbers` is non-empty and `dispatch_start_ts` is an empty object at loop exit; otherwise `false`. This is cause-agnostic — true regardless of which `defer_reason` produced the zero-dispatch outcome.
3. Determines `exit_status` (the skill-status vocabulary normatively defined in `context/formats/return-metadata-file.md`, distinct from the `tasks_completed` array's `state.json` vocabulary):
   - `forward_progress_violated == true` -> `"partial"`, taking precedence over the `"implemented"` branch below. Without this precedence a batch that dispatched nothing because every candidate hit `file_scope_collision` would satisfy the `"implemented"` branch with an empty `completed_tasks` array — a batch that did nothing reporting success. This is a status-legibility correction only: no verdict, task status, or `state.json` write is affected.
   - `failed_count == 0` AND every task in `deferred_self_modifying` reached a terminal state by loop exit AND `deferred_deploy_checkpoint` is empty -> `"implemented"`. A task that was deferred at least once but went on to dispatch and complete before loop exit is a success, not a partial — the observation log records history, not an outstanding obligation.
   - `failed_count > 0` OR any task in `deferred_self_modifying` is still non-terminal at loop exit OR `deferred_deploy_checkpoint` is non-empty -> `"partial"`. A non-empty `deferred_deploy_checkpoint` alone still yields `"partial"` — that set retains its permanent-exclusion semantics.
   - `verify_deploy_baseline_notices` and `detected_defects` are NEVER consulted by this branch selection — both are pure observation logs with no bearing on `exit_status`. A batch that ran to completion past a pre-existing `verify-deploy.sh` failure, or that also observed a system-defect detection, is still `"implemented"`.
4. Reports a still-non-terminal `deferred_self_modifying` task at loop exit as **deferred by the
self-modification gate, not yet redispatched** — an outstanding-work item needing operator
attention. A task that was deferred at least one cycle but went on to complete before loop exit
is an observation only (the ledger records both cases; only the still-pending case is reported
in this category). Reports `deferred_deploy_checkpoint` tasks as a distinct
**deferred-by-redeploy-checkpoint** category (different operator remedy: resolve the deploy/verify
failure, redeploy manually, then re-run on the remaining task numbers). Reports
`verify_deploy_baseline_notices` and `detected_defects`, when non-empty, each as their own
distinct category — never folded together, never omitted merely because the batch otherwise
succeeded. `idle_overlap_ledger` is computed and carried into
`.return-meta-multi-${session_id}.json`'s `metadata` (item 6) exactly as every other ledger here,
but is not rendered as its own on-screen category: an admit never affects `exit_status`, and the
operator-facing report keeps only material that failed or needs the operator. When
`forward_progress_violated` is true, the summary additionally leads with a zero-dispatch banner
enumerating every `defer_ledger` entry with its `defer_reason`, and a re-run sequence ordering the
deferred/excluded task numbers predecessor-first from `dependency_graph`.
5. **Renders and stages the consolidated output** (never emits it here): read `context/patterns/orchestrate-batch-results-template.md` and render the batch results using that template exactly — its per-section rendering conditions are contract, not commentary. This is the template's sole caller. The rendered text is held, not printed; Move 5 Step 6 (`context/contracts/conclusion-stage.md`) is this report's sole emission site, folding in that stage's own channels before the combined report is ever shown.
6. Writes `specs/.orchestration/.return-meta-multi-${session_id}.json` with `status` (the closed `"implemented"`/`"partial"`/`"failed"` vocabulary) at top level, and `tasks_completed`, `tasks_failed`, `tasks_deferred_self_modifying`, `tasks_deferred_deploy_checkpoint`, `forward_progress_violated`, `defer_ledger`, `idle_overlap_ledger`, `detected_defects`, `verify_deploy_baseline_notices`, `batch_gate`, `cycles_used`, and `multi_task_mode: true` inside `metadata`. `batch_gate` is the record the Batch Gate Stage below writes (absent/omitted entirely on an invocation whose trigger condition never fired).
7. Runs the non-blocking residue check (`### Commit Granularity` above) — warns only, never commits.
8. Releases the batch's in-flight session registry entry (`task-lock.sh session-release`), unconditionally regardless of `exit_status`, best-effort and non-blocking.
9. For every task in `completed_tasks` only (never `failed_tasks`, never a still-non-terminal task — mirroring the asymmetry that per-dispatch context persists across a partial/timeout exit and is swept only at genuine full completion), removes that task's accumulated `.dispatch/` directory. Best-effort and non-blocking.

### Batch Gate Stage (between steps 4 and 5 above)

Mechanism B of the batch-shared verify-deploy-gate design fires at the Move 4/5 boundary, more
precisely BETWEEN step 4 (reporting) and step 5 (consolidated-output emission) of the numbered
sequence above — after `exit_status` is resolved, before the output that would need to render its
result is emitted. Full contract: `context/contracts/batch-gate-stage.md`. In outline: it runs
the complete `verify-deploy.sh` gate set exactly once for the whole invocation (never once per
task), confirms candidate findings against a second fresh capture to drop flaky ones, and
attributes each confirmed finding to the task(s) whose own accumulated `modified_files` plausibly
caused it — a finding matching no task's files is recorded as a batch-level unattributed finding
and stays blocking. Its companion, Mechanism A, is the `## Batch Gate Deferral` directive
`orchestrate-build-dispatch.sh` composes onto EVERY `implement`-phase dispatch — not only a
plan's final phase — whenever `orchestrate-cycle-plan.sh`'s `build_args` composition sees a
genuine multi-task batch (`.task_numbers | length > 1`); the composer's own gate is on phase and
batch size alone. The final-phase-only RESTRICTION on what the directive actually narrows is the
consuming implementation agent's own obligation, applied at Stage 4 of
`general-implementation-agent.md`: only a plan's declared-`full` final phase discharges against
the directive's scoped tier, and every earlier phase's own (typically narrower) verification tier
runs exactly as declared, deferral or not. Together the two halves mean: the flag reaches every
implement-phase dispatch of the batch, but only the one dispatch whose phase is the plan's final,
`full`-tiered phase actually narrows its in-dispatch obligation to a scoped tier, deferring the
complete gate set's discharge to this stage.

**Single-task and bare-`--implement`-flag invariance, stated once here for the authoritative Move 4/5
boundary reference**: Mechanism A's gate (`.task_numbers | length > 1`) means a single-task
`/orchestrate N` invocation never emits the deferral directive, so that task's own final phase
keeps running the complete gate set inline, byte-for-byte unchanged from before this design
existed. A bare `/implement N` never enters this four-move loop at all, so neither mechanism
exists for it to reach. This stage's own trigger condition (at least one `implement`-phase
dispatch occurred this invocation, read from `.implement_agents`) is a separate, narrower
no-op guard layered on top of that invariance — it stops the stage from firing on a
research-only or plan-only invocation, not from a single-task batch.

### Roadmap-Update Stage (second sibling script, same Move 4/5 boundary site)

`scripts/orchestrate-conclusion-roadmap.sh` is the second script fired at this same boundary,
immediately alongside the Batch Gate Stage above — the mechanical executor of
`context/contracts/conclusion-stage.md`'s Step 5 (roadmap update). It differs from the Batch
Gate Stage on exactly one axis: the Batch Gate Stage is trigger-gated on `.implement_agents`
being non-empty, while this script is UNCONDITIONAL, firing on every exit status and every
invocation shape (`all_terminal`, `no_eligible_stuck`, `max_cycles`, `convergence_guard`,
`quota_exhausted`, every `partial`, single-task and batch alike) — a research-only or plan-only
dispatch still moves a task's status, which
changes what `--regenerate` would render, so gating this step the same way the batch gate is
gated would reintroduce the lead-discretion-dependent skip this design exists to close.
Foreground, not backgrounded (a classify plus an idempotent regenerate is a sub-second
operation, unlike the batch gate's own full `verify-deploy.sh` run). Durable side effects:
`specs/ROADMAP.md`'s scoped commit (or the loud `absent`/`unknown` degrade, recorded to
`specs/events.jsonl`), and the conclusion-stage pending marker
(`specs/.orchestration/.conclusion-pending-<session_id>.json`) that Move 5 Step 6 deletes as its
own final action. Full contract: `context/contracts/conclusion-stage.md`'s Step 5.

### Finalize Stage (third sibling script, same Move 4/5 boundary site)

`scripts/orchestrate-conclusion-finalize.sh` is the third script fired at this boundary, after
the Batch Gate Stage launch and the Roadmap-Update Stage call above -- see the "Executable
source of truth" paragraph at the top of this section for its full contract (items 2, 3, 6, 7,
8, 9 plus `queue-finish`). Unlike the roadmap stage's sub-second regenerate, this stage's own
work (a `.return-meta-multi` write, a residue check, two `task-lock.sh` calls, and a bounded
`.dispatch/` removal loop over `completed_tasks`) is foreground and synchronous, same as the
roadmap stage, never backgrounded.

## Move 5: Conclusion Stage

A fifth, distinct, non-repeating stage, run exactly once per `/orchestrate` invocation, strictly
AFTER the "Consolidated Output and Exit-Status Resolution" sequence above has fully finished —
items 5 through 9 of that section: the consolidated output's render-and-stage (never its
emission, which this stage's own Step 6 performs), the multi-task `.return-meta.json` write, the
residue check, the session-registry release, and the `completed_tasks`-only `.dispatch/`
removal. The Roadmap-Update Stage above has already run, from Move 4, before this sequence even
started. It is never interleaved with that sequence, never run per-task, and never folded into
any per-dispatch postflight (Move 3). Full specification and the executable procedure:
`context/contracts/conclusion-stage.md`; this section is a placement and relationship summary,
not a restatement.

**Placement**: once per invocation, after Move 4's full finalization. There is no Move 5 for an
invocation that dispatched nothing (e.g. all-terminal admission with zero eligible tasks) — the
stage still runs, but its aggregation step over an empty touched-task list yields zero proposals
and the report is correspondingly empty.

**Derivation**: every proposal is derived from the per-task `issues.jsonl` logs of the tasks this
invocation touched, aggregated and grouped by `scripts/orchestrate-conclusion-aggregate.sh`.
Recurring classes across tasks become one proposal with multiple citations; `kind: "win"` entries
are summarised, never actioned; an entry's `suggested_channel` is a hint the orchestrator may
visibly override. This is a derivation from evidence, not from the orchestrator's own
recollection of the run.

**One gate, no cross-firing**: only channel (a), direct fixes, executes a consequence, and it
fires only on its own explicit `AskUserQuestion` approval, recorded in a durable, fail-closed
per-channel ledger (`--record-approval`/`--check-approval`). No channel may fire on another
channel's approval, and channel (a) may not fire without its own recorded approval — mechanically
proven, not only asserted in prose (see the aggregator's own test suite). Channels (b),
agent-system changes, and (c), follow-up tasks, dispatch nothing and create no task; each
instead records its classified proposals as evidence, unconditionally and without a gate, since
recording has no consequence to approve.

**Commit contract, three scopes**: channel (a)'s approved fix paths; channel (b)'s and channel
(c)'s recorded proposals, committing `specs/events.jsonl` alone, once for both; the roadmap
update's `specs/ROADMAP.md` alone. Every invocation goes through `scripts/git-commit-scoped.sh`, never an
undifferentiated combined commit. Full table:
`context/standards/postflight-tool-restrictions.md`'s "Conclusion Stage (Move 5) Tool
Restrictions" section.

**Coexistence with the skeleton-plan follow-up mechanism**: this stage does not overturn or
absorb the narrowly-scoped skeleton-plan strategic-sorry follow-up mechanism documented in
`context/standards/status-markers.md`'s `[COMPLETED]` section and triggered inside
`orchestrate-cycle-postflight.sh`'s `implemented)` case. The two mechanisms are disjoint — one
task-scoped and `sorry_inventory[]`-driven, the other invocation-scoped and
`issues.jsonl`-derived — and both stand exactly as written; see
`context/contracts/conclusion-stage.md`'s own coexistence-boundary section for the full
reasoning record.

**Relationship to `detected_defects` / "System Defects Detected"**: this stage neither consumes
nor replaces that engine-written, unconditional, ungated observation channel (rendered at Move 4
in the consolidated output above). The two are siblings: one gated and proposal-shaped, deriving
from subagent-written evidence; the other unconditional and observation-shaped, deriving from the
orchestrator's own mechanical defect detection. A future reader must not merge them.
