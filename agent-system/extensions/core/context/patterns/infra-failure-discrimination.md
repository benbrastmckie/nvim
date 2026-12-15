# Infrastructure-Failure vs. Work-Cycle Discrimination

Distinguishes an Agent-tool transport/API-layer failure from a genuine `/orchestrate` work
cycle, so the former is charged against a separate, capped `infra_failures` counter instead of
the work-cycle budget (`cycle_count` / `MAX_CYCLES`).

## Why there is no single mechanical signal

An Agent tool call is an LLM tool invocation, observed only at return time by the orchestrator's
own narration. The Move 3 bash that inspects `.orchestrator-handoff.json` runs strictly *after*
the Agent tool call has already returned — by the time bash executes, the distinguishing signal
(did the tool call itself fail at the transport/API layer, or did a subagent run and simply not
write a handoff?) has structurally already been lost to bash. There is no `$?`-style exit code
or bash-observable artifact that captures the tool-call-level outcome directly.

`skill_preflight_update` is written by the *caller* (the orchestrator) before dispatch, so its
presence proves nothing about whether the dispatched subagent ever ran — it is not usable as a
discriminating signal.

## Ordering relative to return-meta outcome recovery

This discrimination rule is **not** the first thing Move 3 tries inside a
missing/stale-handoff branch. Outcome recovery via `.return-meta.json`
(`scripts/orchestrate-recover-outcome.sh`, documented in
`docs/architecture/handoff-schema.md`'s "Outcome Channels" section) is attempted **first**: for
the writer that never produces a handoff by design (research, in any mode — not plan or
implement, which write one whenever `orchestrator_mode: true` regardless of hard/base mode), a
missing handoff is very often a genuine success, not a failure of any kind — infra or otherwise.
Only when
that recovery **also declines** (missing, stale, unparseable, `in_progress`, or non-success
`.return-meta.json`) does control fall through to the two-signal discrimination below. This
narrows *when* the discrimination fires — a corroborated success recovered above never reaches it
— without changing the rule itself: once reached, the classification below is unchanged.

## The two required signals

| Signal | Kind | Where set | Value meaning |
|--------|------|-----------|---------------|
| `dispatch_was_transport_error` | narrated LLM judgment | immediately after each Agent tool call returns | `true` only if the tool call itself returned a transport/API-layer error with **no subagent-authored text at all** |
| `meta_touched` | mechanical bash | Move 3 | `true` if `${TASK_DIR}/.return-meta.json` mtime `>= dispatch_start_ts` |

**Classification**: infra failure **iff** `dispatch_was_transport_error = true` **AND**
`meta_touched = false`. Every other combination preserves pre-existing behavior exactly (charge
a genuine work cycle).

**Positive transport-error indicators** (set `true`): `ENOTFOUND`, `EAI_AGAIN`, `ECONNREFUSED`,
`ECONNRESET`, `ETIMEDOUT`, TLS/handshake failures, a harness-level exception for the tool
invocation itself, or an API-layer error object (`overloaded_error`, `api_error`, 5xx) — **with
no subagent-authored text**.

**Negative indicator** (set `false`, charge the cycle): any subagent-authored text exists, *even
if that text itself describes an error the subagent hit* (e.g. "I hit a network error while
fetching X and am reporting partial findings"). That is the subagent narrating its own
experience — proof it ran.

**Second negative indicator** (set `false`): a lead-initiated stop of a dispatch that has gone
silent (no file write, commit, process, or reply observed) is NOT a transport error — set
`dispatch_was_transport_error = false` and let `stranded_suspected`
(`scripts/dispatch-strand-probe.sh`) classify it instead. The lead's own decision to stop the
call is not a transport/API-layer error on that call; charging it as one would route a
self-initiated stop into the infra-failure budget instead of the stall/strand re-prompt relay
that already exists for exactly this case.

**Either signal alone defaults to charging a genuine cycle.** This conservative default is the
whole point: a permissive rule that exempts on a single signal turns `MAX_CYCLES` into no cap at
all.

## Why `.return-meta.json` is the mechanical probe

Every agent following the early-metadata contract (see
[Early Metadata Pattern](early-metadata-pattern.md)) writes `specs/{NNN}_{SLUG}/.return-meta.json`
with `status: "in_progress"` **before any substantive work** (Stage 0). So an untouched
`.return-meta.json` — one whose mtime predates the dispatch window's `dispatch_start_ts` — is the
strongest available evidence that the subagent never reached its own first tool call.

**Narrowed residual false-negative, scoped to the RECOVERY_DECLINED sub-case**: a subagent that
writes early metadata and then dies to a transport failure is charged a genuine cycle UNLESS the
dispatch also lands inside `orchestrate-cycle-postflight.sh`'s RECOVERY_DECLINED arm (handoff
genuinely absent, `handoff_expected=true`, and return-meta recovery declined) on
`decline_reason = STATUS_IN_PROGRESS`, with neither of its two record-time corroboration signals
set: no commit for the task landed inside the dispatch window, and `dispatch-strand-probe.sh`
did not report a stranded heartbeat. That exact conjunction — `dispatch_was_transport_error =
true` AND record-time-uncorroborated `STATUS_IN_PROGRESS` — is infra-exempt (uncharged,
`verdict=defer`): the agent's own early-metadata write landed and nothing else did, so there is
nothing to resume and a fresh dispatch at the same `dispatch_seq` trivially re-does the lost
work. Every other combination still charges a genuine cycle and keeps the conservative posture
this pattern describes: `decline_reason = META_DISPATCH_SEQ_MISMATCH` or `STATUS_NOT_SUCCESS`; a
present-but-stale or `dispatch_seq`-mismatched handoff (these never reach the RECOVERY_DECLINED
arm at all, since they are recorded and handled before it); and the corroborated-work sub-case —
a commit landed inside the dispatch window, or the heartbeat probe reports stranded — which keeps
its own resume-and-finish remedy (one re-prompt) via `stall_suspected`/`stranded_suspected`,
never this exemption. Outside the RECOVERY_DECLINED arm entirely, `dispatch_was_transport_error =
true AND meta_touched = false` remains the only exemption path, exactly as the Classification
above states.

This exemption is bounded by the same unchanged `infra_failures` counter and its
`MAX_INFRA_FAILURES=3` cap (below) — it is not an unbounded escape from the work-cycle budget;
three transport deaths landing in the RECOVERY_DECLINED shape within one run still halt the run
exactly as three of the original shape would.

## The counter and its cap

`infra_failures` is a per-run counter, `MAX_INFRA_FAILURES=3`, flat and identical across both of
`skill-orchestrate`'s effort-mode branches — not scaled with `MAX_CYCLES` (5 base vs. 13 hard),
because infra tolerance has no relationship to phase count. This matches this codebase's other
small-cap precedents (`MAX_BLOCKER_ESCALATIONS=2`, `MAX_DRIFT_INSPECTIONS=1`).

The counter imitates `burnout_signals_this_session`'s shape exactly: declared in the Stage 2
loop-guard init blob, persisted in `.orchestrator-loop-guard`, read back in **all three** init
paths (resume, fresh, lost-race), and incremented via read-modify-tmp-mv `jq`.

It deliberately **diverges** from `burnout_signals_this_session` on one point:
`burnout_signals_this_session` has no cap of its own, because its increments convert into
cycle-consuming dispatches (it feeds *into* the charged-cycle budget). `infra_failures`
increments deliberately do **not** consume cycle budget, so — unlike burnout — it MUST have an
explicit cap of its own, or the exemption path becomes an unbounded loop.

## Bound

Because an infra-exempt iteration does not increment `cycle_count`, the
`while [ "$cycle_count" -lt "$MAX_CYCLES" ]` condition alone does not advance on such an
iteration. The bound comes from a Stage 7 terminal check that runs at the end of **every**
cycle: once `infra_failures >= MAX_INFRA_FAILURES` the run exits `partial`.

Every iteration charges exactly one of the two counters; both are capped; no iteration charges
neither. The worst-case number of loop iterations in a single invocation is therefore:

```
MAX_CYCLES + MAX_INFRA_FAILURES
  = 5 + 3 = 8   (base mode)
  = 13 + 3 = 16 (hard mode)
```

## Terminal condition

On `infra_failures >= MAX_INFRA_FAILURES`, exit `partial` with a message *distinct* from the
`MAX_CYCLES` message, so a log reader can immediately tell "infra flakiness" apart from "ran out
of work budget". Do **not** fall through to also incrementing `cycle_count` — the cap's entire
purpose is to stay outside the work-cycle budget. Recovery is a fresh `/orchestrate` invocation,
not a consumed cycle.

## Failing safe

Every read of the two signals uses a bash defensive default chosen so a *forgotten* dispatch
site falls back to **charging**:

- `${dispatch_was_transport_error:-false}` — unset means "not infra".
- `${dispatch_start_ts:-9999999999}` — unset means the dispatch window's start is in the far
  future, so `meta_mtime >= window_start` is false, so `meta_touched=false` — which is the
  *permissive* direction on its own. It is safe **only** because it is joined by `AND` with
  `dispatch_was_transport_error` (which defaults to `false`). Both defaults together yield
  "charge".

**The implementer must not weaken the `AND` into an `OR` or a fallthrough.** Either signal alone
must default to charging a genuine work cycle. The quota class below does **not** join this
conjunction — it is a third, independent signal, never a disjunct folded into it.

## The Quota Class: A Third, Independent Signal

A model usage-limit/quota failure is a THIRD, structurally distinct signal from the two-signal
`dispatch_was_transport_error AND meta_touched` conjunction above — never a widening of it, never
folded into `MAX_INFRA_FAILURES`'s per-occurrence cap. It legitimately has subagent-authored
evidence (the Stage-0 `.return-meta.json` write almost always lands before the limit is hit), so
`dispatch_was_transport_error = false` is CORRECT for it — which is exactly why nothing in the
two-signal classification above ever catches it on its own.

**Signal**: `dispatch_quota_exhausted`, narrated LLM judgment, same kind as
`dispatch_was_transport_error` — set when an idle notification's `failureReason` itself names a
usage/rate/quota limit, never parsed by a bash regex (see this signal's own Non-Goals).

**Positive quota indicators** (set `true`): `failureReason` naming a usage limit, a rate limit,
a quota exhaustion, or text to that effect (e.g. "usage limit reached", "rate limit exceeded",
"quota exhausted") for the model or account the dispatch ran under.

**Negative indicator** (set `false`): any `failureReason` that does not itself name a usage/
rate/quota cause — including a stale/absent `dispatch_seq` alone, which routes through the
ordinary Idle-Notice three-term trigger instead (`orchestrate-state-machine.md`'s Idle-Notice
Variant), and a lead-initiated stop, which routes through `stranded_suspected` instead.

**Differing consequences, not merely a differing trigger**: no stall re-prompt is ever owed (a
usage limit binds account-wide for the rest of the session, so re-prompting would hit the
identical wall); the task's pre-dispatch status is restored from the loop guard's own
`pending_dispatch` pre-image rather than left in-flight; and the whole `/orchestrate` invocation
halts immediately via a new `stop.reason: "quota_exhausted"`, rather than accumulating toward
`MAX_INFRA_FAILURES`'s 3x per-occurrence cap — a usage limit does not clear itself within the
same run the way a transient transport error might, so spending further cycles rediscovering it
would contradict the clean-stop goal this class exists to meet. `infra_failures` is still
incremented for auditability, but the stop does not wait for that cap.

**MUST NOT** (mirrors `META_SUPERSEDED_NOOP`'s own shape): no `system-defect-record.sh` call, no
`skill_orchestrate_append_detected_defect` call, no `issue-record.sh` orchestration-defect call,
no artifact-round advancement, and no read or write of any `rd_*` stall/strand corroboration
variable. A quota death is infrastructure, not a defect to attribute to anyone.

## The Context-Exhaustion Class: A Fourth, Independent Signal

A dispatch running out of context mid-phase is a FOURTH, structurally distinct signal — never a
widening of the two-signal conjunction above, never folded into `MAX_INFRA_FAILURES`'s
per-occurrence cap, and never merged into the Quota Class above despite producing the identical
idle-notification shape that class also classifies. Like a quota death, it legitimately has
subagent-authored evidence (the Stage-0 `.return-meta.json` write, and very often several phase
commits beyond it — the measured occurrence that motivated this class closed seven of eight
plan phases, each with its own commit, before dying), so `dispatch_was_transport_error = false`
is CORRECT for it too — exactly why nothing in the two-signal classification above, or in the
Quota Class, ever catches it on its own. "Prompt is too long" is not a quota limit, and a
context window is not a transport/API-layer failure; this class exists because both of those
other classifications' own trigger text genuinely does not match.

**Signal**: `dispatch_context_exhausted`, narrated LLM judgment, same kind as
`dispatch_was_transport_error`/`dispatch_quota_exhausted` — set when an idle notification's
`failureReason` itself names context or prompt-length exhaustion, never parsed by a bash regex
(same Non-Goals posture as the quota signal).

**Positive context-exhaustion indicators** (set `true`): `failureReason` naming a context-window
limit, a prompt-length limit, or text to that effect (e.g. "Prompt is too long", "context window
exceeded", a token-limit message) for the dispatch that ran.

**Negative indicator** (set `false`): any `failureReason` that does not itself name context or
prompt-length exhaustion — including a `failureReason` naming a usage/rate/quota limit instead
(routes to the Quota Class — quota wins on a conflict, see that class's own precedence note and
`orchestrate-cycle-postflight.sh`'s structural `elif` ordering), a stale/absent `dispatch_seq`
alone with no context-length wording (routes through the ordinary Idle-Notice three-term trigger
instead), and a lead-initiated stop (routes through `stranded_suspected` instead).

**Differing consequences — a THIRD consequence class, distinct from both the two-signal
conjunction and the Quota Class, not merely a differing trigger**: UNLIKE the quota class, a
stall re-prompt IS still owed (the committed work is real and per-dispatch recoverable, not an
account-wide wall that a re-prompt would hit again); the task's pre-dispatch status is left
exactly where it is rather than restored (there is nothing to roll back to — the phases already
landed are genuine progress, not a failed attempt); and the whole `/orchestrate` invocation does
NOT halt (unlike a usage limit, context exhaustion is per-dispatch, not account-wide — a fresh
dispatch at the same `dispatch_seq` can simply resume). The one owed re-prompt receives its own
narrowed remedy text — see `docs/architecture/orchestrate-state-machine.md`'s "Signal-Conditioned
Remedy Text" subsection — naming the open phase from the dispatch's own corroborated
`phases_completed`/`phases_total` rather than prescribing a full foreground verification re-run,
which would be the single most context-expensive thing available for a dispatch that just ran
out of context. `infra_failures` is NOT incremented for this class (unlike the quota class) and
`infra_exempt_cycle` stays `false` — see the Disposition note below.

**Disposition — charged as a genuine work cycle, never infra-exempt.** Unlike a transport death
(nothing ran at all) or a quota wall (account-wide, uncontrollable), a context-exhausted
dispatch did real, committed work and consumed a real dispatch; it takes the identical
"resume-and-finish" disposition `stall_suspected` already uses (charged as an ordinary work
cycle, with one free re-prompt), not the quota class's infra-exempt disposition. Treating it as
infra-exempt instead would let a dispatch that runs out of context on every attempt escape the
cycle budget entirely, which is not the failure mode this class exists to excuse.

**MUST NOT** (mirrors the Quota Class's own shape verbatim): no `system-defect-record.sh` call,
no `skill_orchestrate_append_detected_defect` call, no `issue-record.sh` orchestration-defect
call, no artifact-round advancement, and no read or write of any `rd_*` stall/strand
corroboration variable. A context-exhausted dispatch has not malfunctioned — running out of
context is an expected event, not a failure (`context/patterns/checkpoint-before-overflow.md`)
— so there is no defect to attribute to anyone.

## Related Documentation

- [Early Metadata Pattern](early-metadata-pattern.md) - the Stage 0 contract `meta_touched`
  relies on
- [MCP Tool Recovery](mcp-tool-recovery.md) - MCP tool call failure recovery; covers a different
  failure surface (MCP tool calls observed mid-execution, not Agent-tool transport failures
  observed only at return)
- [Error Handling Rule](../../rules/error-handling.md) - general error handling rules
- [Context Exhaustion Detection](context-exhaustion-detection.md) - the agent-side detection
  signals and handoff protocol the Context-Exhaustion Class's lead/postflight-side handling
  complements (see that file's own cross-reference to here)
- [Checkpoint Before Overflow](checkpoint-before-overflow.md) - the "exhaustion is an expected
  event, not a failure" design principle the Context-Exhaustion Class's MUST NOT list rests on
