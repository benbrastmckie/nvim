# Research Report: Task #820

**Task**: 820 - Redesign the task-status model and derive BLOCKED for dependency-gated tasks
**Started**: 2026-12-14T06:16:50Z
**Completed**: 2026-12-14T06:27:53Z
**Effort**: large (5 questions, 14-file declared scope, cross-cutting)
**Dependencies**: 809 (completed), 816 (completed)
**Sources/Inputs**: Codebase (source store `agent-system/extensions/core/**`), specs/state.json,
specs/CHANGE_LOG.md, specs/archive/, live code reading (no web search needed — this is an
internal-system design task)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The REQUIRED GROUNDING inventory is complete: the task-status enum is a closed 13-value set
  anchored jointly by `context/schemas/state-schema.json` and `scripts/lib/status-vocabulary.sh`
  (byte-equal by test); `context/standards/status-markers.md` is a human-readable gloss, not an
  independent source. A full writer/reader/clearer table for every value and every derived
  signal (`failed_tasks`, `needs_human`, `blocked[]` rows, `dependency_rationale`,
  `hold_until_condition`) is in Findings below.
- **Both records cited as PRIOR ART (`carry_reason_on_dependency_edges`,
  `decide_disposition_for_terminal_dependency_edges`) are ABANDONED, not completed, and carry
  zero artifacts.** Their substantive outcomes exist anyway, implemented under other work:
  `dependency_rationale[pred] = {kind, consumes}` (semantic|serialization) is live and
  validated (`validate-state.sh` Check 14), and the "disposition for a terminal dependency edge"
  question is already answered in code — `orchestrate-cycle-plan.sh` classifies a predecessor
  that reached a non-completed terminal status (or is itself failed) as a permanent
  `failed_tasks` member with cause `"dependency"`, distinct from an ordinary same-batch wait.
  This is reported per the task's own instruction rather than worked around.
- **The FIFTH QUESTION's claimed defect (a correctly-superseded dispatch being mis-charged as
  `HANDOFF_STALE_OR_ABSENT`) appears to already be fixed**, by a `META_SUPERSEDED_NOOP` case arm
  (`orchestrate-recover-outcome.sh` + `orchestrate-cycle-postflight.sh`) that reads exactly the
  `.dispatch/<seq>.superseded.json` sidecar the precheck contract specifies, routes to
  `verdict="defer"`, and explicitly forbids falling through to the off-schema/defect path. This
  predates task 820 (introduced by a prior, already-merged change, not part of this task's dirty
  tree). Recommend a live reproduction at plan/implement time to confirm before closing this
  acceptance criterion, rather than assuming either way.
- **The FOURTH QUESTION's fix is narrower than the dispatch text implies.** Admission is
  *already* correctly wired at both `commands/orchestrate.md` and
  `orchestrate-cycle-plan.sh`'s `task_has_forced_phase()`/`effective_group` layer, exactly as
  `status-markers.md`'s own "Forcing-Flag Override" section documents. The hold-sticky guard in
  `update-task-status.sh` is *also* already correct by that same documented design (it is
  supposed to no-op the status write during a forced dispatch, keeping `status=="hold"`
  throughout and after). The ONLY defect is `orchestrate-check-dispatch-fresh.sh` bucketing
  `hold` into the same case arm as the three genuinely terminal statuses. A minimal, in-scope fix
  is identified: the loop-guard file already carries a durable, per-dispatch-seq `forced` boolean
  (`pending_dispatch.forced`, written by `orchestrate-cycle-plan.sh`'s existing
  `--record-pending` call) that the precheck already fetches but discards — reading it closes
  the gap with no new CLI argument, no touch to `orchestrate-build-dispatch.sh`, and no touch to
  `scripts/skill-base.sh`.
- **The "at most one interactive acceptance" requirement has a concrete, in-scope mechanism**:
  have the hold triage arm in `orchestrate-cycle-plan.sh` push a `pending_ask_user[]` entry
  instead of (or in addition to) today's silent `blocked[]` row; after the operator's "admit for
  one dispatch" answer is recorded via `orchestrate-record-decision.sh`, write
  `.force_phases_remaining[$t] = [<phase>]` directly onto the current invocation's multi-task
  state file. The *existing*, unmodified force-phases consumption logic in
  `orchestrate-cycle-plan.sh` then treats the next cycle exactly as if `--force-phases` had named
  it — no new consumption code, and the task reverts to ordinary hold routing afterward because
  `status` itself never changed.
- **THIRD QUESTION**: the lead-call-gate discriminates on a cooperative env var
  (`UPDATE_TASK_STATUS_LEAD_CALL=1`), not on situational state. Of the four candidates to test,
  "task lock held" is unreliable (the lock is released by `command-gate-out.sh` *before* the
  status write it wraps). "Plan artifact exists" is a clean, mechanically-checkable, situational
  distinguisher that directly matches the measured case ("no plan artifact, no dispatch, nothing
  in flight"). Recommend naming a new, narrowly-scoped `postflight implement --allow-planless-direct`
  transition gated on the absence of any plan-type artifact and a zero/absent dispatch-seq
  counter for the task — never a bare trust-the-caller flag.
- **SECOND QUESTION verdicts** (one test per candidate, full reasoning in Findings): KEEP derived
  dependency-BLOCKED (already decided, not open); KEEP stored `blocked` for case (b)
  external-cause (it already converges to `needs_human` in the triage classifier per task 809,
  and 798's advisory field owns only the narrower cross-repo sub-case); KEEP `partial` for case
  (d) unchanged (already answers exactly that question, already durable); **COLLAPSE** case (c)
  FAILED into the existing stored `blocked` value carrying a structured cause, rather than
  minting a 14th enum member — today a "genuine orchestration failure needing human
  intervention" is recorded only in a session-ephemeral `failed_tasks` array and in
  `issues.jsonl`/`events.jsonl`, never in the task's own durable `status`, which is the same
  class of defect as the dependency-BLOCKED driving defect.
- Route verdict: `phased_plan`. The five questions compose a genuine multi-phase implementation
  with explicit ordering (operator-stated priority: hold-liftability first), touching many of the
  14 declared files; no file_scope widening was found necessary for any of the five fixes as
  designed above.

## Context & Scope

Researched: the full status-model surface named by the dispatch (status enum, transition table,
hold mechanics, dependency-gated BLOCKED derivation, failed-orchestration signaling, the
direct-completion escape hatch, and the superseded-dispatch postflight charge), grounded
exclusively by reading the live source-store code and the two prior-art closed/abandoned
records, plus the two named sibling tasks (798, 809). No web research was performed — this is an
entirely internal design question with no external prior art to consult. No code was changed;
this is the research round.

## Findings

### Codebase Patterns

#### Required Grounding: the closed status enum and its writer/reader/clearer

**Single source of truth**: `context/schemas/state-schema.json`'s
`definitions.taskStatus.enum` and `scripts/lib/status-vocabulary.sh`'s `STATUS_VOCABULARY_ENUM`
(kept byte-equal by `scripts/tests/test-status-vocabulary.sh`). `context/standards/status-markers.md`
and `context/reference/state-management-schema.md` are human-readable glosses over that pair,
never independent sources — if they disagree, the schema/library wins. `revising`/`revised` were
deliberately deleted as dead vocabulary (unreachable through `update-task-status.sh`'s
`map_status()`, absent from state-management-schema.md, and explicitly skipped by
`skill-reviser/SKILL.md`'s documented decision) — do not reintroduce them.

| Value | Writer (preflight/postflight) | Reader(s) | Clearer / exit |
|---|---|---|---|
| `not_started` | Initial task creation (`state-write.sh`) | Permissive-model routing (any command runs from here) | Any command moves off it |
| `researching` | **Two producers**: `preflight:research` (ordinary dispatch) OR `postflight:needs_research` (planner decline under `--fast`) — same resting state, no signal distinguishing which; consult `research_questions` (non-empty only on the `needs_research` path) | Permissive routing | `postflight:research` → `researched` |
| `researched` | `postflight:research` | Permissive routing; plan-phase readers | Any command |
| `planning` | `preflight:plan` | Permissive routing | `postflight:plan` → `planned` |
| `planned` | `postflight:plan` | Permissive routing; implement-phase readers; `/revise` writes directly to `planned` on success, skipping an intermediate status by design | Any command |
| `implementing` | `preflight:implement` | Permissive routing | `postflight:implement` → `completed`/`partial`, or lead-call-gate refusal (no transition) |
| `pr_ready` | `postflight:implement` with `task_type=="pr"` (or `--allow-pr-ready`) | `/pr`/`/slice` workflow | `/slice` submission → `completed`; PR review issue found → back to `implementing` |
| `completed` | `postflight:implement` (ordinary) | Archival (`/todo`), all terminal-state guards | Terminal, with two sanctioned exceptions: a same-cycle demotion to `partial` on an undemonstrated scoped commit, or a close-battery-attributed demotion to `partial` (both exception paths are narrowly gated, documented in status-markers.md, and never invent a new status) |
| `blocked` | `postflight:blocked` (postflight-only target) | `orchestrate-triage-classify.sh` (converges an empty-`dependencies[]` stored-blocked row to `needs_human`, per task 809); TODO.md "Blocking Reason" prose (no corresponding state.json field exists today) | Any command (permissive model) |
| `abandoned` | `/task --abandon`, backlog consolidation | Archival | Terminal |
| `partial` | `postflight:implement` on a demonstrated resumable partial (phase accounting present-but-incomplete, or an agent-reported continuation handoff) | Next cycle's Move 1 re-classification, re-dispatching from the first incomplete phase | Any command |
| `expanded` | Task-division (`/task --expand`) | Dependency-discharge checks treat it as terminal | Terminal (never widened to include `hold` — see below) |
| `hold` | `preflight:hold` ONLY (the one deliberate exception to "preflight sets in-progress, postflight finalizes" — a hold is always human-initiated, never a dispatch outcome) | Excluded from `/orchestrate`'s default status-derived dispatch and from `command-gate-in.sh`; machine-liftable only via an accepted `hold_until` route verdict's `evaluate_hold_until_conditions()` | `preflight:unhold`, which restores the exact recorded `prior_status` (refuses loudly if `prior_status` is absent or off-enum — never defaults) |

**Derived / session-scoped signals that are NOT task-status enum members**:

- **`failed_tasks[]` / `failed_tasks_cause{}`** — a per-invocation array on the multi-task state
  file (`mt_state_file`), NOT state.json. Five charge sites: one re-derivable
  (`failed_tasks_cause[t]=="dependency"`, re-computed to a fixed point every cycle from current
  `dependencies[]`/statuses — this is the live mechanism answering "disposition for a terminal
  dependency edge", see below) and four permanent-for-the-session (`needs_human`, an
  off-schema/failed/blocked dispatch verdict, the `MAX_INFRA_FAILURES` cap, a generic `failed`
  verdict — none of these four is ever re-derived or retracted mid-session). **This whole
  mechanism resets on every fresh `/orchestrate` invocation** (a new session's `mt_state_file`
  starts empty) — a genuine orchestration failure charged this session is invisible to the next
  session and to TODO.md, which is the gap the SECOND QUESTION's case (c) exists to close.
- **`blocked[]` rows** — the per-cycle, non-fatal, reasoned exclusion list
  `orchestrate-cycle-plan.sh` emits to stderr/dry-run JSON every cycle. This is the DRIVING
  DEFECT's actual production site: for an out-of-batch, live, non-terminal predecessor, the row
  reads `"dependencies[] names non-terminal task(s) N that are not in this batch..."` — computed
  fresh every cycle, never persisted to state.json or TODO.md.
- **`dependency_rationale[pred] = {kind: "semantic"|"serialization", consumes?}`** — a durable
  state.json field per dependency edge (validated by `validate-state.sh` Check 14: no orphaned
  key, no off-enum `kind`, no empty-`consumes` semantic entry). **This is the substance of the
  abandoned `carry_reason_on_dependency_edges` record, already implemented independently.**
- **`needs_human`** — a triage-classifier verdict (`orchestrate-triage-classify.sh`), not a
  status value. Charges `failed_tasks` (permanent-for-session) unless an `aux_dispatch[]` remedy
  was prepared the same cycle (one-cycle withhold, not a new non-charge cause).
- **`hold_until_condition`** — set by an accepted `hold_until` route verdict
  (`context/contracts/route-verdict.md`); the ONE case where `hold` is machine-liftable, via
  `orchestrate-cycle-plan.sh`'s `evaluate_hold_until_conditions()`. A bare operator hold (no
  condition) stays human-lift-only. Out of scope to widen per this task's own constraint, in
  scope to describe (above) and to decide whether the new one-acceptance resume path should set
  it (recommendation below: no — the one-acceptance path is a one-shot admission, not a
  condition-based auto-lift; setting `hold_until_condition` would conflate two different
  liftability mechanisms).

#### Prior art: stale citation, substance already present

Both `carry_reason_on_dependency_edges` (archived #229) and
`decide_disposition_for_terminal_dependency_edges` (archived #230) are recorded in
`specs/CHANGE_LOG.md` as **`abandoned`** ("Abandoned in seventh-pass backlog consolidation"),
not completed, and their archive directories (`specs/archive/229_.../`,
`specs/archive/230_.../`) are empty — zero artifacts, zero rulings to read. The dispatch's
instruction to "read their artifacts and build on their rulings" cannot be followed as written.

However, independent grounding shows both questions those records posed are **already answered
in the live codebase**, apparently by other work:

1. **Carrying a reason on a dependency edge**: `dependency_rationale[pred] = {kind, consumes}`
   (semantic|serialization) is live, read by `orchestrate-cycle-plan.sh` (auto-edge insertion,
   `multi-task-operations.md`), written by `update-task-status.sh --depends-on-add` and
   `skill-spawn`, and shape-checked by `validate-state.sh` Check 14.
2. **Disposition for a dependency edge pointing at a terminal task**: `orchestrate-cycle-plan.sh`'s
   `compute_dependency_verdict()` already distinguishes three cases for a predecessor:
   (a) completed/archived → discharges the edge silently; (b) non-terminal, in-batch → silent,
   ordinary wave ordering; (c) non-terminal, out-of-batch → the DRIVING DEFECT's transient
   `blocked[]` row; (d) **reached a non-completed terminal status (abandoned/expanded) or is
   itself a `failed_tasks` member** → permanently charged to `failed_tasks` with
   `reason: "a predecessor dependency reached a non-completed terminal status or is itself
   failed; this task can never proceed"`. Case (d) is precisely "the disposition for a dependency
   edge pointing at a terminal task."

Per the dispatch's own instruction ("a finding that a proposed new state is already expressible
in the current vocabulary is an acceptable and useful outcome, and should be reported rather
than worked around"), this is reported as exactly that kind of finding, for both cited records.
**The design gap this task must still close is not "invent these semantics" — it is "make the
re-derived, session-ephemeral form of (c)/(d) above durable and visible in state.json/TODO.md
outside a live `/orchestrate --dry-run` session,"** which is the DRIVING DEFECT itself.

#### Scope boundary confirmed (external_prerequisite_declared_and_surfaced, #798)

Read in full. #798 is `not_started`, scoped to a declared, explicitly non-gating advisory field
naming a prerequisite in ANOTHER repository's store (surfaced only at batch-suggestion and
`orchestrate-predispatch-review.sh`, extending that script's existing nine-plus advisory-loud-
never-blocking defect-class precedent). It explicitly rejects building a cross-repository
dependency resolver or reading another store's state.json at admission time. This task's own
scope boundary language against #798 is accurate and requires no correction: #798 owns the
cross-repository non-gating case; this task owns the in-repository `dependencies[]` gating case
and (per the SECOND QUESTION analysis below) the in-repository non-dependency external-cause
case, which is a narrower slice than #798's cross-repo one and does not duplicate it.

#### Related record confirmed (blocked_task_reason_reaches_operator, #809, completed)

Read its completion summary. #809 converged `orchestrate-triage-classify.sh`'s handling of a
STORED `blocked` status with an **empty** `dependencies[]` array from a silent `skip` to an
unconditional `needs_human` (both engines), and added a dedicated `skip)` logging arm so a future
unhandled group announces itself rather than vanishing. This is a direct, confirmed input to the
SECOND QUESTION: the stored `blocked` enum value, when NOT caused by a (now-derived) dependency
edge, already routes to human attention via the triage classifier. No further routing work for
case (b) is needed on top of #809's fix.

### Third Question — the direct-completion escape hatch

`update-task-status.sh`'s PHASE 0.4 "lead-call-gate" refuses `postflight <N> implement` unless
the invocation set `UPDATE_TASK_STATUS_LEAD_CALL=1` (a prefix assignment made by exactly four
named issuers: `skill-base.sh`'s `skill_postflight_update`, `command-gate-out.sh`'s two
invocations, `reconcile-task-status.sh`'s seven invocations, `orchestrator-postflight.sh`'s
Stage 7) or the operator-only `UPDATE_TASK_STATUS_ALLOW_DIRECT=1` escape hatch. The gate's own
condition is a **cooperative signal an agent could set itself** — it proves nothing about the
actual situation; an agent could, in principle, export the same variable.

Of the four candidates named in the dispatch, grounded as follows:

- **Task lock held** — unreliable. `command-gate-out.sh` releases the per-task lock
  **unconditionally, first**, specifically so it runs "regardless of any downstream branch," and
  only afterward performs the status write that the lead-call-gate guards. So even the
  LEGITIMATE lead-side call (`command-gate-out.sh`'s own `postflight implement` invocation) holds
  no lock at the moment the gate evaluates. Lock presence/absence cannot distinguish the two
  cases.
- **`.orchestrator-handoff.json` existing within the dispatch window** — plausible but
  second-order: its existence is itself downstream of a dispatch having run, which is really
  asking the same question as the next candidate, more awkwardly (a handoff can exist and later
  be consumed/cleared; absence is not perfectly conclusive).
- **Live session-registry entry** — tells you a session is active, not whether THIS specific
  task was ever dispatched; too coarse (the lead session itself is always "live").
- **Plan artifact exists at all** — the clean, mechanically-checkable, situational
  distinguisher. The MEASURED case is explicitly "no plan artifact, no dispatch, nothing in
  flight." A task with no plan-type entry in `state.json`'s `artifacts[]` and no file under its
  `plans/` directory structurally cannot have gone through a dispatched implement phase under
  the normal plan→implement flow, because every plan-postflight call site harvests
  `file_scope`/`artifacts` and nothing populates a plan artifact except `postflight:plan`.

**Recommendation**: the gate IS mechanically narrowable, not merely guardable by a trust-the-flag
override. Name a new, narrow transition: `postflight implement <session_id> --allow-planless-direct`
(operator-or-lead-invoked, never agent-invoked per the existing convention), whose own
precondition check — performed BY `update-task-status.sh` itself, not trusted from the caller —
is: (a) no `artifacts[]` entry of `type=="plan"` exists for this task, AND (b) the task's
`dispatch_seq_counter` (read via the same `orchestrate-loop-guard-init.sh --seed` the freshness
precheck already uses) is absent or zero (no dispatch was ever minted for it). Refuse loudly,
naming which precondition failed, if either does not hold — this keeps the mid-dispatch
protection the closed `file_scope_widening_without_status_transition` record established
completely intact: that record's measured failure (4-of-20-phases, with a plan and dispatches in
flight) fails precondition (a) outright, so this new transition cannot reach it. **Residual risk
to confirm at plan time**: verify there is no currently-supported "planless implement dispatch"
path (e.g. an ultra-fast or skip-plan mode) that would make precondition (a) alone insufficient;
if one exists, AND condition (b) together should still exclude it, but this needs a live check
rather than an assumption.

### Fourth Question — hold liftability through one interactive acceptance

**Admission is already correctly wired**, confirmed by reading the code (not merely the
documentation) at both layers:

1. `commands/orchestrate.md`'s task-validation loop: a `hold)` status case arm admits the task
   into `validated_tasks` whenever `$FORCE_PHASES_FLAG` is set, else skips it with a reason
   distinct from the terminal-status skip.
2. `orchestrate-cycle-plan.sh`'s `effective_group` assignment: `task_has_forced_phase()` routes a
   forced phase straight to `"research"/"plan"/"implement"`, bypassing `triage_group[$t]=="hold"`
   entirely — the `hold)` triage arm (which pushes a `blocked[]` row and `continue`s before any
   lock probe, dispatch_seq mint, or `skill_preflight_update` call) is reached ONLY when the task
   was NOT forced this run.

**`status-markers.md`'s own "Forcing-Flag Override" section documents the intended design in
full**, and that design is itself ALREADY correctly implemented by the hold-sticky guard in
`update-task-status.sh`: during a forced dispatch, every write except `preflight:hold`/
`preflight:unhold` is supposed to no-op the STATUS field only (`status` stays `"hold"` the whole
time; every other side effect — TODO.md regen, plan/phase file updates, commits, hooks — runs
normally). This is NOT a bug to fix; the FOURTH QUESTION's own acceptance addendum phrase
("status stays 'hold'... only hold_reason/held_at/prior_status would ever change") describes
exactly this already-shipped behavior.

**The one actual defect** is `orchestrate-check-dispatch-fresh.sh`'s status axis:

```
completed|abandoned|expanded|hold) status_axis="SUPERSEDED"
```

bucketing `hold` with the three genuinely terminal statuses. Because the dispatched agent runs
this precheck FIRST (per `context/contracts/dispatch-freshness-precheck.md`, exactly as this
research dispatch itself did at the start of this run), it aborts as a no-op before doing ANY
work — exactly the measured defect (zero artifacts, a `.dispatch/<seq>.superseded.json`
sidecar, no handoff, no transition), even though admission correctly composed the dispatch file
in the first place.

**Central mechanical question — answered**: the `force`/`forced` signal CAN reach the precheck
honestly, and it already does, unused. `orchestrate-cycle-plan.sh`'s per-task dispatch-building
loop already calls (via `orchestrate-loop-guard-init.sh --record-pending`) a write of
`{seq, phase, forced, dispatch_file, recorded_at, prior_status, ...}` onto the task's
`.orchestrator-loop-guard` file's `pending_dispatch` key — a DURABLE, per-dispatch_seq record,
keyed by the same `dispatch_seq` the precheck is given, carrying a `forced` boolean set from
`forced_this_cycle[$t]` (the SAME variable that already drives `--allow-terminal` elsewhere).
`orchestrate-check-dispatch-fresh.sh` ALREADY fetches this exact JSON via its `--seed` call
(captured as `counter_json`) and currently extracts only `.dispatch_seq_counter` from it,
discarding `.pending_dispatch` entirely.

**Recommended fix** (stays entirely within the declared 14-file scope — no change needed to
`orchestrate-build-dispatch.sh` or `scripts/skill-base.sh`):

```
hold)
  if [ "$(echo "$counter_json" | jq -r --argjson seq "$own_dispatch_seq" \
       '(.pending_dispatch.seq == $seq) and (.pending_dispatch.forced == true)')" = "true" ]; then
    : # force-admitted this dispatch; status axis treats hold as fresh, loudly noted
  else
    status_axis="SUPERSEDED"
    status_reason="persisted status is 'hold' (no force-admitted record for this dispatch_seq)"
  fi
  ;;
```

This narrows the status axis only (exactly as required): the three genuinely terminal statuses'
case arm is untouched; the counter axis is untouched; a stale/retried dispatch at the SAME
dispatch_seq whose `pending_dispatch.seq` no longer matches (e.g. because a newer dispatch was
minted, which would also fail the counter axis) or whose `forced` was never true still correctly
reads SUPERSEDED. No new argument is threaded into the dispatch file, so no agent self-assertion
is trusted — the discriminator is the orchestrator engine's own already-durable record of what
it decided at admission time.

**The one-acceptance resume path, preferring the existing interactive surface**: evaluated FIRST
as instructed, and adopted. `pending_ask_user[]` is currently written only by
`orchestrate-cycle-postflight.sh`; nothing currently writes it at admission time. Recommended
new producer, in `orchestrate-cycle-plan.sh`'s `hold)` triage arm: when the task is held and NOT
already forced, AND no matching entry is already pending, push
`{task: $t, decision: {question: "Task #$t is held [<hold_reason>]. Admit it for one dispatch
(phase=<derived from prior_status>)?", options: ["Admit for one dispatch", "Keep held"],
recommended: "Keep held"}}` instead of a routine `blocked[]` row (or in addition to it, for
visibility — a design-phase choice). Move 4 (already in scope,
`skills/skill-orchestrate/SKILL.md`) surfaces it via the existing batched `AskUserQuestion`
relay and records the answer via the existing `orchestrate-record-decision.sh` call — both
unmodified. The ONE new piece: on an "Admit" answer, write
`.force_phases_remaining[$t] = ["<phase>"]` directly onto the CURRENT invocation's multi-task
state file (a small, explicit write, e.g. as a new flag on `orchestrate-record-decision.sh` or a
dedicated two-line jq call issued from Move 4 itself). The NEXT cycle's existing, UNMODIFIED
force-phases consumption logic (`orchestrate-cycle-plan.sh`'s section (f)) then treats task `$t`
exactly as if `--force-phases <phase>` had named it on the CLI — no new consumption code is
needed. Because this write targets only the per-task queue (never `forced_round_seeded[$t]`),
the task falls back to ordinary status-derived routing (still `hold`, since `status` itself never
changed) the cycle after the one forced dispatch completes — satisfying "admits for exactly one
dispatch, preserves the hold afterward" with no extra bookkeeping.

**Tension resolution** ("no confirmation gates between lifecycle phases"): the existing batched
`AskUserQuestion` relay is ALREADY a standing exception to that claim (it runs once per cycle,
batched, for any accumulated `pending_ask_user[]` entries — e.g. the `needs_human`/ambiguous-
route cases). A hold-admission entry is simply one more member of an already-exceptional
mechanism, not a new kind of gate; the per-PHASE claim ("no confirmation gates between research,
plan, and implement") is unaffected since the admission question is about whether to dispatch at
all, asked once per held task per invocation, not inserted between two phases of one dispatch.

**`hold_until_condition` recommendation**: do NOT set it from the one-acceptance resume path. It
is a distinct, narrower, machine-liftable mechanism (tied to an accepted `hold_until` route
verdict's condition, auto-lifted by `evaluate_hold_until_conditions()`); the new path is a
one-shot admission decided by a human, not a condition becoming true. Conflating them would let
a one-time admission accidentally satisfy a standing condition, or vice versa.

### Fifth Question — superseded-dispatch postflight mischarge

Grounded by reading `orchestrate-recover-outcome.sh` and `orchestrate-cycle-postflight.sh`
directly rather than assuming the dispatch's claim. A dedicated `META_SUPERSEDED_NOOP` path
already exists:

- `orchestrate-recover-outcome.sh` (around its sidecar-check block) reads
  `<task_dir>/.dispatch/<expected_dispatch_seq>.superseded.json` — the EXACT sidecar path the
  freshness-precheck contract specifies — and when present, emits
  `recovered=false, reason="META_SUPERSEDED_NOOP"` ahead of every other decline reason.
- `orchestrate-cycle-postflight.sh`'s case arm for `META_SUPERSEDED_NOOP` is explicitly carved
  out as "a SEPARATE case arm" from the genuine-fault arms, logs a benign NOTE, and its own
  comment enumerates what it MUST NOT do: no `system-defect-record.sh` call, no detected-defect
  append, no artifact-round advancement. A second site computes `verdict="defer"` for this same
  `decline_reason`, with an explicit comment: "MUST NOT fall through to the final else branch...
  which exists specifically for the genuinely-failed case."

`git log -S` on this file shows the `META_SUPERSEDED_NOOP` machinery was introduced by a
previously-landed task (commit message "task 571 phase 6: sidecar no-op and its separate
classification"), predating task 820's own creation and not part of the five files this session
found uncommitted in the working tree. **This strongly suggests the FIFTH QUESTION's defect is
already fixed**, and the dispatch's description may have been written against an earlier
measurement taken before that fix landed.

**Recommendation**: do not assume either way — reproduce the FIFTH QUESTION's exact scenario
live (force a dispatch that aborts via the freshness precheck as SUPERSEDED, then run
`orchestrate-cycle-postflight.sh` against it) at plan/implement time, and record the result as
the acceptance evidence. If reproduction confirms no defect, the acceptance criterion is
satisfied by documenting the finding (with the commit/mechanism named) rather than by writing new
code — collapsing is preferred over manufacturing a fix for an already-closed gap, mirroring this
task's own stated preference for collapse over symmetry.

### Second Question — collapse-or-keep verdicts, one test per candidate

Applying the mandated test (what question does this state alone answer; what writes/clears/reads
it) to each candidate:

| Candidate | Verdict | Reasoning |
|---|---|---|
| (a) blocked-on-a-dependency | **KEEP, as a derivation, never a stored status** (already decided by the operator at task-creation time; not re-litigated here) | Answers "can this task's own predecessors ever let it proceed this run/ever": writer = `orchestrate-cycle-plan.sh`'s `compute_dependency_verdict()`, re-derived every cycle; reader = TODO.md/`/orchestrate` rendering (once wired, per the DELIVERABLE); clearer = itself, automatically, the moment the predecessor terminates — by construction never stale. |
| (b) blocked-on-an-external-cause (in-repo) | **KEEP the existing stored `blocked` value; no new state** | Already answers "is an unstructured, non-dependency external cause preventing progress, needing a human": writer = `postflight:blocked` (operator/agent-directed); reader = `orchestrate-triage-classify.sh`, converged to `needs_human` by #809; clearer = any command (permissive model). The CROSS-REPOSITORY sub-case is narrower still and is #798's advisory field, which is explicitly non-gating and does not touch `status` at all — no overlap, no duplicate value needed. |
| (c) a genuine orchestration failure needing human intervention | **COLLAPSE into the existing stored `blocked` value, carrying a structured cause** (operator's "free to collapse... preferred over preserving a state for symmetry" explicitly invited this) | TODAY this answers no durable question at all: the four permanent `failed_tasks` causes (`needs_human`, off-schema/failed/blocked verdict, `MAX_INFRA_FAILURES`, generic `failed`) live ONLY in the session-ephemeral multi-task state file and in `issues.jsonl`/`events.jsonl` — nothing durable in `state.json`'s own `status` field reflects it, so TODO.md and a fresh `/orchestrate` session cannot see it, which is the exact shape of the DRIVING DEFECT applied to a different cause. Recommend: at the point one of these four causes is CHARGED (in `orchestrate-cycle-postflight.sh`, which is in file_scope), additionally and durably flip `status` to `blocked` with a structured reason (reusing/extending the existing "Blocking Reason" TODO.md field, formalized as a schema field analogous to `hold_reason`) — rather than minting a distinct `failed`/14th enum value. This passes the one-test standard cleanly against derived-BLOCKED (re-derived every cycle vs. durably written once) and against `hold` (human-initiated pause vs. a system-detected failure) and against `partial` (no resumable progress claim implied). |
| (d) cycle-budget exhaustion with real progress banked | **KEEP `partial`, unchanged** | Already answers exactly this question today: writer = `postflight:implement` on a demonstrated resumable partial (phase-accounting present-but-incomplete, or an agent-reported continuation handoff — see `orchestrate-state-machine.md`'s "Partial Recovery Flow"); reader = next cycle's Move 1 re-classification (resumes at the first incomplete phase); clearer = any command. This is durable today (unlike case (c)) and needs no change. |

### Generated/Derived Companion Surfaces

- **TODO.md** is generated from `state.json` by `generate-todo.sh` and must never be hand-edited
  for status. The DELIVERABLE's "TODO.md rendering of derived BLOCKED" requires a new, additive
  rendering rule in `generate-todo.sh` (in scope): when `dependencies[]` names a non-terminal
  task, render `[BLOCKED]` in TODO.md's status-marker position WITHOUT writing `blocked` into
  `state.json`'s `status` field — i.e. `generate-todo.sh` must independently recompute the same
  dependency-liveness check `orchestrate-cycle-plan.sh` already performs (reading
  `dependencies[]` plus each named task's own current `status`/archival state from the SAME
  `state.json` it is already rendering from), rather than reading a precomputed flag. This is a
  SECOND, independent implementation of the dependency-liveness predicate
  (`compute_dependency_verdict`'s core logic), not a shared library call across two otherwise
  unrelated scripts' own territory, unless this task's plan phase decides to factor the predicate
  into a small shared library both scripts source — recommended, to avoid two ad hoc
  reimplementations of the same liveness rule silently drifting apart over time. No part of this
  rendering is hand-authored; it is wholly mechanical once the shared predicate exists.
- **`context/schemas/state-schema.json` / `scripts/lib/status-vocabulary.sh`**: if case (c) is
  collapsed into `blocked` with a NEW structured cause field (rather than a bare prose reason),
  that field's schema entry is a companion surface these two files jointly own and must be kept
  in lockstep (per their own documented byte-equal discipline) — covered by `validate-state.sh`
  Check 14's sibling checks, not a new generator.
- No other coupled generated surface was identified for this task's edit set.

## Recommendations

1. Fix `orchestrate-check-dispatch-fresh.sh`'s status axis to read `pending_dispatch.forced`
   (already durable, already fetched, currently discarded) instead of bucketing `hold` with the
   three terminal statuses. Zero-file-scope-widening.
2. Leave `update-task-status.sh`'s hold-sticky guard and `skill_validate_input`'s terminal-state
   gate UNCHANGED for the hold case — both are already correct per the documented design; no
   fix is needed there.
3. Add a new `pending_ask_user[]` producer in `orchestrate-cycle-plan.sh`'s hold triage arm, and
   a small new write (on an "Admit" answer) of `.force_phases_remaining[$t]` onto the current
   invocation's multi-task state file — reusing, unmodified, the existing force-phases
   consumption logic, the existing `AskUserQuestion` batched relay, and the existing
   `orchestrate-record-decision.sh` writer.
4. Name a new `postflight implement --allow-planless-direct` transition in
   `update-task-status.sh`, gated mechanically on (no plan-type artifact exists) AND (no
   dispatch_seq was ever minted for the task) — never a bare trusted flag — for the THIRD
   QUESTION's direct-completion case.
5. Collapse the SECOND QUESTION's case (c) into the existing stored `blocked` value with a new
   structured cause field, written durably at each of `orchestrate-cycle-postflight.sh`'s four
   permanent `failed_tasks` charge sites, rather than minting a 14th enum value.
6. Implement the DELIVERABLE's TODO.md-renders-derived-BLOCKED requirement as a shared
   dependency-liveness predicate sourced by both `orchestrate-cycle-plan.sh` and
   `generate-todo.sh`, to avoid two independent reimplementations drifting apart.
7. Reproduce the FIFTH QUESTION's scenario live before treating its acceptance criterion as
   requiring any code change; the evidence gathered here suggests it may already be satisfied.
8. Confirm at plan time whether any currently-supported dispatch path can reach `implementing`
   with no plan artifact at all (recommendation 4's residual risk), before finalizing the new
   transition's precondition.

## Decisions

- Treated the two abandoned "prior art" records as having no readable ruling, and independently
  re-derived their substance from the live codebase rather than fabricating a ruling attributed
  to them.
- Did not re-litigate the operator's already-decided derivation-not-storage design for
  dependency-gated BLOCKED, or the scope boundary against #798 — both confirmed accurate by
  grounding, not reopened.
- Chose to recommend collapsing case (c) into `blocked` rather than preserving a dedicated
  `failed` value, per the operator's explicit preference for collapse over symmetry and the
  absence of any question `failed` would answer that an augmented `blocked` cannot.

## Risks & Mitigations

- **Risk**: the `pending_dispatch.forced` fix (Recommendation 1) depends on `--record-pending`
  having already run for this exact `dispatch_seq` before the precheck is ever invoked. Grounded
  as true for the ordinary admission flow (the record-pending call happens inside the same
  per-task composition loop that writes the dispatch file the agent later reads), but should be
  verified end-to-end on a real held task rather than asserted, per the task's own acceptance
  addendum.
- **Risk**: Recommendation 4's plan-artifact-absence precondition could be defeated by a
  not-yet-audited planless dispatch path (flagged explicitly above; needs a plan-time check, not
  assumed clean here).
- **Risk**: collapsing case (c) into `blocked` (Recommendation 5) changes `blocked`'s semantics
  from "human-declared or dependency-implied" to also include "system-detected failure,"
  slightly widening what a reader must disambiguate via the cause field; mitigated by requiring
  the cause field to be present and structured (never bare prose) so a consumer can branch on it
  mechanically rather than re-deriving intent from freeform text.

## Context Extension Recommendations

- **Topic**: the stale cross-reference in `orchestrate-cycle-plan.sh`'s and
  `orchestrate-cycle-postflight.sh`'s own comments to a
  `docs/architecture/orchestrate-state-machine.md` section titled "What may be charged to
  failed_tasks, and by whom", which does not exist in that document today (confirmed by direct
  grep; the heading is not present anywhere in the file).
  **Gap**: readers following that citation from the live code will not find the promised
  authoritative classification. **Recommendation**: either restore that section in
  `orchestrate-state-machine.md` (in scope for this task's own file_scope) summarizing the
  five-charge-site classification this report's Findings section lays out, or correct the
  comments' citation — a small, low-risk cleanup worth folding into this task's own plan given
  how central that classification is to the SECOND QUESTION's answer.

## Appendix

### Search queries / investigation trail

- `jq`-based inspection of `specs/state.json` (task 820's own entry, 798, 809, dependency
  rationale, archived records 229/230) and `specs/CHANGE_LOG.md`.
- `grep -n`/`sed -n` targeted reads (not full-file reads) of: `context/standards/status-markers.md`,
  `context/schemas/state-schema.json`, `scripts/lib/status-vocabulary.sh`,
  `scripts/update-task-status.sh` (lead-call-gate, hold-sticky guard, PHASE 0.4 comments),
  `scripts/orchestrate-check-dispatch-fresh.sh` (full file, 191 lines),
  `scripts/orchestrate-cycle-plan.sh` (dependency-verdict computation, failed_tasks
  re-derivation, hold triage arm, force_phases consumption, pending-dispatch record write),
  `scripts/orchestrate-cycle-postflight.sh` (META_SUPERSEDED_NOOP arms),
  `scripts/orchestrate-recover-outcome.sh` (sidecar read),
  `scripts/orchestrate-loop-guard-init.sh` (`--seed`/`--record-pending` contract),
  `scripts/skill-base.sh` (`skill_preflight_update`, `skill_validate_input`),
  `commands/orchestrate.md` (hold validation branch),
  `skills/skill-orchestrate/SKILL.md` (Move 4 batched AskUserQuestion relay),
  `scripts/orchestrate-record-decision.sh` (decisions-file writer contract).
- `git log --oneline -S "META_SUPERSEDED_NOOP"` to date the Fifth Question's apparent fix.
- `find`/`ls` over `specs/archive/229_*`, `specs/archive/230_*` to confirm the prior-art records
  are empty.

### References

- `agent-system/extensions/core/context/standards/status-markers.md`
- `agent-system/extensions/core/context/schemas/state-schema.json`
- `agent-system/extensions/core/scripts/lib/status-vocabulary.sh`
- `agent-system/extensions/core/scripts/update-task-status.sh`
- `agent-system/extensions/core/scripts/orchestrate-check-dispatch-fresh.sh`
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh`
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh`
- `agent-system/extensions/core/scripts/orchestrate-recover-outcome.sh`
- `agent-system/extensions/core/scripts/orchestrate-loop-guard-init.sh`
- `agent-system/extensions/core/scripts/skill-base.sh`
- `agent-system/extensions/core/commands/orchestrate.md`
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md`
- `agent-system/extensions/core/scripts/orchestrate-record-decision.sh`
- `agent-system/extensions/core/scripts/validate-state.sh`
- `specs/CHANGE_LOG.md`, `specs/archive/229_carry_reason_on_dependency_edges/`,
  `specs/archive/230_decide_disposition_for_terminal_dependency_edges/`
- `specs/809_blocked_task_reason_reaches_operator/` (completed, for its artifacts/summary)
