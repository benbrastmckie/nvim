# Decision: No Offload Command — Implicit Routing Instead

## Decision

Cloud offload is reached implicitly: an agent already doing solver/Lean work receives
`<solver-cloud-context>` in its own dispatch (Stage 3.5 of `orchestrate-build-dispatch.sh`) and
decides, in context, whether offloading the build it is about to run is warranted. No dedicated
offload-style command is added. This is a deliberate choice, not an oversight — a command
was considered and rejected.

## Rationale

1. **The agent already has every fact a command would exist to collect.** The injected block
   states that offload exists, what it would cost (via the estimator's own ledger-derived
   range), and what is already authorized (the standing ceiling, or a per-invocation
   `--offload-ceiling` override). A dedicated command's main job — gathering these same facts
   from the user before acting — is already done ambiently, at the exact moment the agent is in
   a position to judge whether the build in front of it actually warrants the expense.

2. **A command would invert the stated goal.** The task this decision serves asks for "the
   offload something whichever agent is already doing the solving reaches for when it is
   warranted" — i.e., offload should be a tool the solving agent reaches for mid-task, not a
   separate pre-emptive step the user takes before the agent even knows whether the build will
   be slow enough to matter. An offload command run by the user ahead of time would require
   the user to pre-empt a judgment the agent is strictly better placed to make once it is
   actually running the build and can see its own progress.

3. **The one genuine constraint the task named does not force a command either.** A dispatched
   subagent cannot call `AskUserQuestion` directly — that tool is withheld from every Agent-tool
   dispatch of a named `subagent_type`. This looked, at first, like it might force a
   user-facing command as the only way to ask "spend money?" mid-task. It does not: the
   existing `user_decision` + `pending_ask_user[]` relay already implements exactly "park the
   question, surface it at the next turn boundary, where the user is at a keyboard" — the same
   mechanism every other blocking question in this system already uses. No new relay, and no
   new command, was needed to satisfy this constraint.

## Ground Established During Research

- **No standing-ceiling, authorization, or budget concept existed anywhere in the solver
  extension before this task.** `solver-offload-run.sh` ran unconditionally once invoked, with
  no confirm gate of any kind.
- **No agent prompt in the solver or lean extension mentioned "offload" at all**, confirmed by a
  direct grep of both agents' prompt files. Nothing made an implementing agent even aware the
  transport existed — the injection closes that gap directly; a command would not have, since a
  command only helps a user who already knows to reach for it.
- **The verification-stage hook point already existed and was already wired end-to-end** (the
  `hooks.verification` manifest key, resolved by `skill_run_extension_hook`), but served no
  caller that compared an actual cost against an expected one. This made the "notice" half of
  the design (recording an over-cost candidate after the fact) a natural extension of an
  existing mechanism rather than a reason to introduce a new one.

## If This Decision Is Revisited

Re-open this decision only if the implicit route is found to be infeasible in practice, or to
cost more in agent judgment errors than it saves in user friction — the exact escape hatch the
task that produced this record names. If that happens, add the command and record, in a
revision to this document, what specifically made the implicit route insufficient; do not
silently route around this decision without recording why.
