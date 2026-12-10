# Cloud Offload Authorization

## The Policy File

`offload-policy.json` (sibling to `offload-pricing.json`, same provenance/staleness field
shape) carries the standing authorization: `ceiling_usd` (the maximum one offload run may cost
without a blocking `user_decision`), `default_shape` (`provider`/`server_type`/`location`), and
`currency`. Read absent-safely by `solver-offload-policy-lib.sh` (`solver_offload_ceiling_usd`,
`solver_offload_default_shape`): a malformed file, a missing numeric `ceiling_usd`, or the file
simply not existing all produce the SAME outcome.

**An absent policy file means nothing is offloaded.** This is the file's own default posture,
not a fallback value substituted in its place — there is no built-in ceiling, shape, or
provider an agent falls back to when the file is missing. The Stage 3.5 `solver_cloud_context`
injection (`orchestrate-build-dispatch.sh`) degrades to the empty string under the exact same
condition, so a dispatch for a declared task type with no readable policy is indistinguishable,
in the text an agent receives, from a dispatch for an undeclared task type.

## The Per-Invocation Override

`--offload-ceiling N`, threaded through `/orchestrate` exactly as `--lit` is (command-doc row,
`skill-orchestrate/SKILL.md` passthrough, `orchestrate-cycle-plan.sh`'s own parse-and-forward,
`orchestrate-build-dispatch.sh`'s parse arm, one conditional read), overrides the policy's
standing `ceiling_usd` for exactly one invocation. It never replaces or widens `default_shape`,
and it is never persisted anywhere — no sticky state in `specs/state.json`, no row in
`.decisions.json`, nothing that a later cycle without the flag could inherit.

## The Authorization Ladder

An agent that receives `<solver-cloud-context>` in its dispatch and judges offload warranted
for the build it is about to run faces exactly two cases, determined by comparing the
estimate (`solver-offload-estimate.sh`) against the authorized ceiling (the standing
`ceiling_usd`, or `--offload-ceiling` when given):

1. **Under the ceiling.** Offload via `solver-offload-run.sh` and report what it actually cost
   in this cycle's own summary/artifact. This is an ORDINARY AGENT DECISION — no `user_decision`
   is raised, exactly as the agent already decides countless other in-scope implementation
   choices without asking.
2. **Over the ceiling.** Do **not** offload. Record the candidate
   (`solver-offload-ledger.sh record-candidate`, naming the target and the estimate) so the
   missed opportunity is not lost, and return a blocking `user_decision` (shape 2,
   `blocking: true`, per `context/standards/user-decision-contract.md`) naming the EXACT target
   and estimate in `question`. This relays through the existing `pending_ask_user[]` ->
   `AskUserQuestion` path with no new plumbing: the request parks and surfaces at the next turn
   boundary, where the user is at a keyboard and can be asked. Money is spent only against a
   standing authorization or a turn-boundary answer, never against an agent's own judgment in
   the middle of a dispatch — the one invariant this whole ladder exists to hold.

**Money is never spent on an agent's own say-so above the authorized ceiling.** That ceiling is
either the policy file's `ceiling_usd` or an explicit `--offload-ceiling` the user typed for
this run; there is no third source.

## D1's Amendment: Recording the Turn-Boundary Answer Without a Blank Cheque

The ordinary `.decisions.json` / `## Prior Decisions` path is where every other turn-boundary
answer in this system lives (see `context/standards/user-decision-contract.md`), and it is
adequate here — but only once a correction is applied, because its own default behavior would
otherwise produce exactly the blank-cheque outcome this ladder exists to prevent.

**The hazard, confirmed by direct reads, not assumed:** `orchestrate-record-decision.sh`'s own
header states entries are "Additive only: existing entries are never removed or rewritten by a
later append." `orchestrate-build-dispatch.sh` renders *every* entry into *every* later
dispatch for a task under the instruction "Treat these as settled — do not re-ask a question
already answered here." Supersession fires only when the task *description*'s sha256 fingerprint
changes — never when the estimate, target, or amount changes. So an unqualified "yes, $9 for
target X" recorded on one cycle would read, on every later cycle, as a standing authorization —
including a cycle with a different target and a larger estimate.

**The fix: every over-ceiling authorization answer is recorded with `--obligation`**, naming
the exact target and the exact estimate it is claimed to discharge
(`orchestrate-record-decision.sh --obligation "..."`). The dispatch composer's own obligation-
rendering block then directs the receiving agent to verify discharge against THIS phase's own
artifacts before trusting the inherited answer, and to raise a NEW blocking `user_decision`
rather than replay the old one when it does not discharge. This mechanism already exists and is
already tested (the push-consent precedent's Group 16); this task adds no new plumbing, only a
new, obligation-carrying caller of it. Pinned here by a parallel two-cycle test in
`test-orchestrate-build-dispatch.sh`.

**The residual, stated honestly:** this is an instruction-anchored safeguard, not an unforgeable
gate. A future reader comparing it to the push case's `specs/.push-grant/` mechanism (an
independent gate that never even reads `.decisions.json`) should not mistake the two for
equivalent protections — see `no-offload-command-decision.md` for why no equivalent gate was
built here.
