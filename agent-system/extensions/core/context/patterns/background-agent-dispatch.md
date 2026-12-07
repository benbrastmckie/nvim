# Background Agent Dispatch: Harness Capability, Recorded Directly

This records a directly-observed finding about whether the Agent tool's `run_in_background`/
`name` parameters -- the capability rolling dispatch (Move 2/3's drain loop) depends on -- are
available from a dispatched subagent's own tool surface, so a future implementer does not have
to re-derive the same evidence from scratch. A confirmed-infeasible result is recorded as
explicitly as a confirmed-feasible one would be.

## What Was Checked, and From Where

The check was performed from INSIDE an `implement`-phase dispatch (a general-implementation-agent
subagent, launched by a top-level `/orchestrate` session's own Move 2) -- the same kind of
context an `implement`/`plan`/`research` dispatch always runs in. Two independent pieces of
evidence were available directly in that dispatch's own tool definitions, without needing an
external probe script:

1. **The Agent tool's own JSON parameter schema, as exposed to this subagent, has no
   `run_in_background` field at all.** Unlike the Bash tool (whose schema DOES declare
   `run_in_background`), the Agent tool's `parameters` object in this context lists only
   `description`, `effort`, `isolation`, `mode`, `model`, `name`, `prompt`, `subagent_type`,
   `team_name` -- `run_in_background` is simply absent, not merely rejected at call time.
2. **The Agent tool's own "Usage notes" state outright: "The `run_in_background` and `name`
   parameters are not available in this context. Only synchronous subagents are supported."**
   This is a direct, first-party statement from the harness itself, not an inference from a
   failed call.

## The Finding

**From a dispatched subagent's own Agent tool, backgrounded dispatch is confirmed unavailable --
not merely untested, but structurally absent from the tool's own schema in that context.** This
is exactly what the plan's own Decision record anticipated ("Neither a plan dispatch nor an
implement dispatch can run that probe -- both are subagents, and the Agent tool's
`run_in_background`/`name` parameters are unavailable to a subagent by the harness's own
statement; only the top-level session `/orchestrate` runs in can") -- confirmed here from direct,
first-party evidence inside an actual dispatch, not merely asserted.

**This finding does NOT determine whether the TOP-LEVEL session running `/orchestrate` itself
(not a dispatched subagent) has these parameters available on its OWN Agent tool.** A dispatched
subagent cannot observe the top-level session's own tool schema from the inside; only a real
top-level `/orchestrate` invocation, attempting Move 2's backgrounded dispatch itself, can
confirm or refute that. This document does not claim that confirmation, and no implementer
should read the finding above as settling it either way.

## Why the Design Already Accounts for This

The rolling-dispatch mechanism (`docs/architecture/orchestrate-state-machine.md`'s "Rolling
Dispatch in Move 2/3" section) was deliberately designed to self-probe at RUNTIME rather than
depend on a pre-committed feasibility verdict, for exactly this reason: no dispatch in the
engine's own call chain (research, plan, or implement) can run the probe itself, and a stale
recorded "confirmed feasible"/"confirmed infeasible" verdict would still need re-validating
against the live harness on every change to the tool surface. The runtime degrade (if the
parameters are rejected, dropped, or simply resolve synchronously, the drain loop reduces to
today's barrier with no further action) is strictly better than a one-time probe: it needs no
pre-confirmed capability, and its failure mode is today's already-correct behavior, not a stale
verdict.

## What Would Actually Confirm Feasibility

A real top-level `/orchestrate` invocation, dispatching two or more tasks in one cycle, observing
whether one task's postflight and re-admission genuinely proceed before every sibling's own Agent
call has returned. Nothing short of that run constitutes confirmation. Until such a run is
recorded, treat the rolling-dispatch mechanism as delivered-but-not-end-to-end-confirmed: the
shell-observable half (the drain-loop's re-admit step, the manifest union rebuild) has its own
independent fixture coverage in `scripts/tests/test-orchestrate-cycle-plan.sh`, but the harness-
capability half named by the task's own DONE WHEN criterion ("one finishes early starts its
dependent before the others return") is not something any shell fixture can exercise.
