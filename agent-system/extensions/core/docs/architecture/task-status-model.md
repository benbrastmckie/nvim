# Task Status Model

This record states the task-status model as shipped: the closed status enum, the transition
table, the per-value writer/reader/clearer assignment, the derived signals that sit outside the
enum and why, where the dependency-liveness derivation lives, and the hold liftability model
including the one-acceptance admission path.

## The Closed Status Enum

The single source of truth is `context/schemas/state-schema.json`'s `definitions.taskStatus.enum`
and `scripts/lib/status-vocabulary.sh`'s `STATUS_VOCABULARY_ENUM` array, kept byte-equal by a
dedicated drift test. This document and `rules/state-management.md`'s prose are glosses over that
pair, never independent sources — where they disagree, the schema and the library win.

Thirteen values: `not_started`, `researching`, `researched`, `planning`, `planned`,
`implementing`, `pr_ready`, `completed`, `blocked`, `abandoned`, `partial`, `expanded`, `hold`.

`revising`/`revised` are deliberately absent. They are dead vocabulary: unreachable through
`update-task-status.sh`'s `map_status()`, absent from the state-management schema, and explicitly
skipped by the plan-revision skill's own documented design.

## Transition Table

| Value | Writer (preflight/postflight) | Reader(s) | Clearer / exit |
|---|---|---|---|
| `not_started` | Initial task creation (`state-write.sh`) | Permissive-model routing (any command runs from here) | Any command moves off it |
| `researching` | Two producers reach this same resting state with no field distinguishing which: ordinary `preflight:research`, or a planner's `postflight:needs_research` decline under a fast-path effort flag (consult `research_questions`, non-empty only on the decline path) | Permissive routing | `postflight:research` → `researched` |
| `researched` | `postflight:research` | Permissive routing; plan-phase readers | Any command |
| `planning` | `preflight:plan` | Permissive routing | `postflight:plan` → `planned` |
| `planned` | `postflight:plan`; a plan-revision skill also writes `planned` directly on success, skipping an intermediate status by design | Permissive routing; implement-phase readers | Any command |
| `implementing` | `preflight:implement` | Permissive routing | `postflight:implement` → `completed`/`partial`, the planless-direct transition below, or a lead-call-gate refusal (no transition at all) |
| `pr_ready` | `postflight:implement` when the task's own type requires a pull-request submission step | The pull-request workflow | Submission → `completed`; a review finding sends it back to `implementing` |
| `completed` | `postflight:implement` (ordinary); the planless-direct transition (below); `/slice`-equivalent submission from `pr_ready` | Archival; every terminal-state guard | Terminal, with two narrowly-gated exceptions that demote back to `partial` on an undemonstrated scoped commit or a close-battery attribution — neither invents a new status |
| `blocked` | `postflight:blocked` (postflight-only target); the durable orchestration-failure charge (below) | `orchestrate-triage-classify.sh`, which converges a stored `blocked` row with an empty `dependencies[]` to a `needs_human` routing verdict; TODO.md's own rendering | Any command (permissive model) |
| `abandoned` | Task abandonment, backlog consolidation | Archival | Terminal |
| `partial` | `postflight:implement` on a demonstrated resumable partial: phase accounting present-but-incomplete, or an agent-reported continuation pointer | The next cycle's own re-classification, which resumes at the first incomplete phase | Any command |
| `expanded` | Task division into children | Dependency-discharge checks treat it as terminal | Terminal (never widened to include `hold`) |
| `hold` | `preflight:hold` only — the one deliberate exception to "preflight marks in-progress, postflight finalizes," because a hold is always human-initiated, never a dispatch outcome | Excluded from ordinary status-derived dispatch; admissible for exactly one forced dispatch through the one-acceptance path below | `preflight:unhold`, which restores the exact recorded `prior_status` and refuses loudly when that value is absent or off-enum — never a default |

## A Planless, Never-Dispatched Task's Direct-Completion Transition

A task completed directly — no plan artifact ever existed, no dispatch was ever minted — has a
named, mechanically-gated door to `completed`: `postflight implement --allow-planless-direct`.
Both preconditions are checked by the script itself, never trusted from the caller:

1. No `artifacts[]` entry of type `plan` exists for the task, and no plan file exists under its
   own plans directory.
2. The task's durable dispatch-sequence counter is absent or zero, read through the same
   consumption-time freshness primitive the dispatch-freshness precheck already uses.

Either precondition failing refuses loudly, naming which one, with no state write and no plan-file
stamp — never a default and never a silent degrade to the ordinary cooperative signal. This
transition is a mechanically-gated addition alongside the existing operator-only escape hatch that
protects every other `postflight implement` write; that escape hatch is unchanged and stays
operator-only. The measured case the ordinary gate exists to prevent — a dispatch mid-flight with
phases still open — fails precondition 1 outright (a plan and minted dispatches both exist) and
precondition 2 independently, so this addition cannot reopen it. A real routing path that mints a
dispatch with no plan artifact at all is excluded specifically by precondition 2, since it always
mints a dispatch sequence even without a plan. That path completes through the ordinary
lead-signalled `postflight implement`: when the task's route verdict is `implement_direct` and it
has neither a recorded plan artifact nor a plan file, the plan-file stamp is skipped, because there
is nothing to stamp. A missing plan in any other case stays fatal.

## Derived Signals That Are Not Enum Members, and Why

Several signals answer "is this task currently blocked, in some sense" without being — or ever
becoming — a stored status value. Each is kept out of the enum because durably storing it would
either go stale the instant the underlying condition changes, or duplicate a question the enum
already answers.

- **Dependency-gated BLOCKED** (below): re-derived from the live dependency graph every time it
  is rendered. Never written to `state.json`.
- **A per-invocation failed-tasks ledger**: an in-memory array scoped to one orchestration
  invocation's own multi-task state file, never `state.json`. One of its five charge causes is
  itself re-derivable (a dependency edge pointing at a permanently dead predecessor, recomputed to
  a fixed point every cycle and retracted the moment the predecessor's disposition changes) and is
  excluded from the durable mechanism below for exactly that reason — see the keep-or-collapse
  table's first row. The other four charges are the permanent, durable case handled next.
- **A triage-classifier verdict** (not a status): a task the classifier reads as needing a human
  is routed accordingly, but the verdict itself is recomputed every cycle, never stored.
- **A per-dependency-edge rationale field**: durable, but orthogonal to status — it records why an
  edge exists (a semantic consumption relationship, or an automatic serialization edge over a
  shared file-scope collision), not whether the edge currently blocks anything.
- **A machine-liftable hold condition**: set only by an accepted route-verdict proposing a
  standing, machine-evaluated lift condition, distinct from the one-shot human admission path
  below. The two mechanisms are deliberately never conflated: a one-time admission never sets this
  field, and widening what kinds of condition it accepts is out of this record's scope.

## Dependency-Gated BLOCKED: A Derivation, Never a Stored Status

A task whose `dependencies[]` names a predecessor that has not reached a discharging disposition
renders `[BLOCKED]` in TODO.md and in the orchestration engine's own per-cycle output — computed
fresh every time, with nothing written to `state.json` and no reconciler that can fall out of
sync.

**Where it is computed.** One sourced library, `scripts/lib/dependency-liveness-lib.sh`, is the
single classification both readers consult, so they cannot drift apart:

- `dependency_liveness_classify_status`: a pure function of one predecessor's status string.
  A `completed` predecessor, or an absent one (not found in the active task list — an archived
  task is always terminal-and-completed), discharges the edge. A predecessor at a non-completed
  terminal status is the permanent case. Any other status is an ordinary live wait.
- `dependency_liveness_check_task`: a convenience wrapper that walks one task's own
  `dependencies[]` against the state document and reports whether any predecessor still blocks,
  which one, and that predecessor's own status.

**Who calls it, and how.** The orchestration engine's own per-cycle dependency-admission logic
delegates its terminal/completed classification to the shared predicate, keeping its own
batch-membership and dangling-edge logic — concepts with no meaning outside a live, multi-task
cycle — unchanged. TODO.md's generator sources the same library and renders the derived
`[BLOCKED]` marker by **overriding the marker at the print site** — never by passing a synthetic
value through the status-to-marker formatter, which has no fallback branch and refuses on
anything outside the closed enum.

**Legibility, not masking.** The derivation never hides the task's own resting status: the
rendered entry carries the derived `[BLOCKED]` marker alongside a line naming the task's actual
stored status and which predecessor is holding it.

**Why this is correct by construction.** Because the predicate re-reads the state document every
time it is called, the marker clears itself the moment a holding predecessor reaches a discharging
disposition — no write, no reconciliation step, and no window in which the rendering can go stale
relative to the graph it describes.

**Session-ephemeral signals it never sees.** The shared predicate reads only the durable state
document. A predecessor charged against the per-invocation failed-tasks ledger for a reason that
has not yet produced a durable status write is a signal that lives only inside one live
orchestration session's own in-memory state, and this predicate cannot and does not consult it —
the durable charge mechanism in the next section is what closes that gap.

## A Durable Status for a Genuine Orchestration Failure

Four charge causes against the per-invocation failed-tasks ledger are permanent for the life of
that one orchestration session and never retracted mid-session: a triage classifier's verdict that
a task needs direct human attention; a dispatch outcome that is off-schema, reports failure, or
reports an unstructured block; a corroborated-infrastructure-failure cap being reached; and a
generic failure verdict with no more specific signal attached. Each of these additionally and
durably writes `status = blocked` with a structured cause, through the sanctioned status writer —
never a direct edit of the state document — so a fresh orchestration session, and TODO.md, can see
a genuine failure that the prior session already detected.

The structured cause is an object carrying a closed `kind` enum (one member per charge cause
above) plus a required, non-empty free-text detail — never bare prose alone. A cause object
present while the task's own status is not `blocked` is an orphan and is rejected by the state
validator, as is an off-enum `kind` or an empty detail. The re-derivable dependency-edge cause
named in the previous section is deliberately excluded from this enum: writing it durably would
reintroduce exactly the staleness the derived-BLOCKED design exists to avoid.

Writing this durable cause is idempotent per occurrence: a charge site writes it only when no
cause is already recorded for the task, so a task that stays in a charged state across many cycles
of the same session is stamped exactly once, not on every re-evaluation.

## Keep-or-Collapse Verdicts for Every Candidate State

Four candidate meanings were weighed against one standard: name the question the candidate alone
answers, then name its own writer, reader, and clearer. A candidate that fails the test collapses
into an existing value rather than being preserved for symmetry.

| Candidate | Verdict | Reasoning |
|---|---|---|
| Blocked on a dependency | Keep, as a derivation, never a stored status | Answers "can this task's own predecessors ever let it proceed": writer is the shared dependency-liveness predicate, re-derived every time it runs; reader is TODO.md and the orchestration engine's own output; clearer is itself, automatically, the moment the holding predecessor's disposition changes. |
| Blocked on an external, in-repository cause | Keep the existing stored `blocked` value; no new state | Already answers "is an unstructured, non-dependency cause preventing progress, needing a human": writer is the postflight-only `blocked` target; reader is the triage classifier, which converges an empty-dependency stored-blocked row to a needs-human routing verdict; clearer is any command under the permissive model. A cross-repository prerequisite is a narrower, explicitly non-gating advisory concern owned elsewhere and never touches `status` at all. |
| A genuine orchestration failure needing human intervention | Collapse into the existing stored `blocked` value, carrying the structured cause above | Before this record, this answered no durable question: the four permanent charges lived only in one session's own ephemeral memory. An augmented `blocked` already answers "a system detected a failure needing a human," distinguishing itself from a human-initiated pause (`hold`) and from a resumable-progress claim (`partial`) — collapsing here is preferred over preserving a dedicated value for symmetry alone. |
| Cycle-budget exhaustion with real progress banked | Keep `partial`, unchanged | Already answers exactly this today: writer is `postflight:implement` on a demonstrated resumable partial; reader is the next cycle's own re-classification, which resumes at the first incomplete phase; clearer is any command. Durable already; needed no change. |

## Hold Liftability

A hold is a human-initiated pause, never a dispatch outcome — the one status whose writer is a
`preflight` call rather than a `postflight` one. Lifting it ordinarily restores the task's own
recorded prior status through an explicit unhold call, which refuses loudly rather than guessing
when that recorded value is absent or outside the closed enum.

### One-Acceptance Admission

Resuming a held task costs the operator at most one interactive acceptance, through the batched
question-and-answer relay the orchestration loop already runs once per cycle — never a hand-run
privileged script invocation, and never a new confirmation gate inserted between two phases of an
already-admitted dispatch.

**The admission path.** Encountering a held, unforced task during a cycle's own admission pass
produces one question naming the task, its recorded hold reason, and the phase an admission would
run (derived from the task's own recorded prior status); the two standing options are "admit for
one dispatch" and "keep held," with "keep held" recommended by default. The same cycle's existing
exclusion row — the task stays absent from dispatch this cycle regardless of the answer — is
pushed alongside this question, never replaced by it. No duplicate question accumulates for a task
that stays held and unanswered across further cycles of the same invocation.

On an "admit for one dispatch" answer, a single-purpose script writes exactly one field on the
current invocation's own multi-task state: a one-item forced-phase queue for that task, at the
phase derived from its recorded prior status. It writes nothing else — never the task's `status`,
never the standing machine-liftable condition field, and never the marker that would make a
CLI-sourced forcing flag's own exhaustion-tracking treat this as a flag-driven run. That last
omission is exactly what makes the admission a true one-shot: once the seeded phase is consumed,
ordinary hold routing resumes on its own, with no further bookkeeping.

**Why the admitted dispatch actually runs.** The orchestration loop's own four moves — plan,
dispatch, finalize, and branch — all execute within one cycle's body, and the branch move (which
contains both the batched question relay and the decision to loop back) runs every cycle, not once
at the very end of the whole invocation. A cycle whose only outcome for a held task is the
admission question still reaches the branch move, asks and records the answer, and then evaluates
whether to loop back for another cycle — by which point the admission has already seeded the
forced-phase queue the very next cycle consumes.

**What survives unchanged.** The mechanism that makes a force-admitted dispatch against a held
task survive its own freshness check narrows only the hold case: it requires the exact matching,
force-flagged pending-dispatch record for this dispatch's own sequence number, failing closed —
to the SUPERSEDED verdict — on anything else, including an absent record or a sequence mismatch.
The three genuinely terminal statuses and the sequence-counter axis of that same check are
untouched. A dispatch carrying no forcing signal at all still reads as superseded against a held
task, and the hold-sticky write guard still treats an ordinary status write against a held task as
a no-op. A held task is therefore never reachable by ordinary, unacknowledged routing — only by
the one acknowledged admission above.

**Resolving the apparent tension with "no confirmation gates."** The orchestration loop is
documented as running with no confirmation gates between lifecycle phases. The batched
question-and-answer relay this admission path joins is already a standing, pre-existing exception
to that claim, asked once per cycle about whether to proceed at all — never inserted between two
phases of a dispatch already under way. A hold-admission question is one more member of that same
exception, not a second one: it costs the operator nothing beyond the one batched question, and an
admitted dispatch then runs its own phases with no further gate.

### Lifting a Held Task: the Finalizing-Write Counterpart

The "at most one interactive acceptance... never a hand-run script" claim above is stated for
ADMITTING a held task one dispatch at a time. LIFTING one — ending the hold outright rather than
admitting a single dispatch through it — has no stated counterpart, and the two are not
symmetric in cost.

**Lifting itself is free.** `preflight <N> unhold <session_id>` carries no grant requirement at
all and restores the task's own recorded `prior_status` directly, without consulting PHASE 0.4
or any other gate. Nothing about the unhold call itself costs more than ADMITTING a dispatch
does.

**The asymmetry arrives one step later, not at the unhold call.** A held task's `prior_status`
is commonly `implementing` — a task paused mid-implementation — so lifting it restores
`implementing`, not a terminal state. The write that actually FINISHES that task is the
finalizing `postflight <N> implement`, and that write is exactly what PHASE 0.4's lead-call gate
and PHASE 0.6's landing gate guard. An operator who holds and later lifts a task whose work is
in fact fully landed — the only reason they are lifting it rather than leaving it held — still
has to clear a consent gate whose purpose is to stop a DISPATCHED IMPLEMENTER from completing a
task mid-flight with phases still open. That case cannot arise here: the phases are closed,
which is precisely why the hold is being lifted. The gate does not know that, and is not asked
to — it refuses unconditionally regardless of who is asking or why.

**The gate stays exactly as strict for a held task as for any other — this is not a hold-specific
exemption, and none is added.** What changed is the approval PATH, in-session, for every task
reaching this gate regardless of hold history: the consume-once/check-many grant primitive
(`pg_grant_consume_argv_once`) lets one minted `task_status_write` grant clear both PHASE 0.4 and
PHASE 0.6 in a single invocation, and `/please task-status <invocation>` now runs that invocation
itself after one confirmation — see `context/standards/push-consent-relay.md`'s "The First
Non-Git Grant Class" section. `reconcile-task-status.sh <N> <session_id>` is the second route:
it reaches a `status=implementing` task — held or not — only when a summary artifact already
exists for it, applying its own phase-accounting, deploy-overlap, and landing-proof checks before
writing; a task with phases closed but no summary written is not reached by this route. Together
these close the asymmetry this section opens with: LIFTING a held task whose work has landed now
costs the operator one `/please` confirmation or one `reconcile-task-status.sh` call, the same
order of cost ADMITTING a dispatch already has, rather than a dead end.

### A Correctly-Declined Dispatch Charges Nothing

A dispatch that recognizes its own supersession at the consumption-time freshness check and
declines before doing any work charges no defect of any class and produces a commit message naming
the benign outcome, never the catch-all message reserved for a genuinely unrecognized outcome. The
discriminator already in scope at that point — the recovery path's own decline reason — is what
the message-selection logic keys on, rather than inventing a new signal: a declined-as-superseded
outcome is recognized ahead of the ordinary dispatch-status switch, and only an outcome that
reaches neither that recognized case nor any in-vocabulary status falls through to the genuinely
off-schema message.
