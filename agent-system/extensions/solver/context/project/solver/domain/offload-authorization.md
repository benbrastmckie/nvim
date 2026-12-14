# Cloud Offload Authorization

## The Policy File

`offload-policy.json` (sibling to `offload-pricing.json`, same provenance/staleness field
shape) carries the standing authorization: `ceiling_usd` (the maximum one offload run may cost
without a blocking `user_decision`), `campaign_ceiling_usd` (the maximum the runs opened by one
caller identity may cost in total — see The Cumulative Ceiling below), `default_shape`
(`provider`/`server_type`/`location`), and
`currency`, and `default_solve_site` (where solving belongs — see The Default Solving Site
below). Read absent-safely by `solver-offload-policy-lib.sh` (`solver_offload_ceiling_usd`,
`solver_offload_default_shape`, `solver_offload_default_solve_site`): a malformed file, a
missing numeric `ceiling_usd`, or the file simply not existing all produce the SAME outcome.
`solver_offload_campaign_ceiling_usd` is a fourth reader that validates only its own field and
reads the file directly: an absent `campaign_ceiling_usd` means no cumulative check is made, a
non-numeric one is noted on stderr and then treated as absent, and neither condition affects the
other three readers.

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

## The Default Solving Site

**The ruling of 2026-12-10: solving happens on the cloud. Solving locally is the exception,
taken only when it is asked for. A run that solves in both places is a failure.**

What that replaces is a permission. The dispatch text an agent used to receive said a rented
machine *could* run the build and that offloading was an ordinary decision under the ceiling —
true, but it named no default, so nothing told an agent that it *should*, and nothing recorded
that a local solve had become the exception. The ruling names the default; it does not raise,
lower, or otherwise touch `ceiling_usd`.

Four surfaces carry it. The first three degrade to pre-ruling behaviour when the site is
unresolved; the fourth is plan-side, self-declared, and enforced by no code at all:

1. **The policy field.** `default_solve_site` in `offload-policy.json`, one of exactly two
   values, `cloud` or `local`. Its reader,
   `solver_offload_policy_lib.sh`'s `solver_offload_default_solve_site`, is deliberately NOT
   part of `solver_offload_policy_read`'s whole-policy validation gate: it validates only its
   own field, so a one-character typo means "the site is unresolved, behave exactly as before
   this field existed" and never "nothing is offloaded". `solver_offload_ceiling_usd` and
   `solver_offload_default_shape` keep reading on an unrecognized site value, which is the point
   of the separation and is pinned by two assertions in `test-solver-offload-policy.sh`.
2. **The dispatch block.** `solver_cloud_context` renders in branches rather than one permissive
   paragraph. A resolved `cloud` site tells the dispatch solving BELONGS on a rented machine,
   names the local case as the asked-for exception, and states that a run solving in both places
   is a failure. A resolved `local` site says the converse. An UNRESOLVED site — field absent,
   value unrecognized, or a deployed policy lib predating the reader — renders BYTE-IDENTICALLY
   to the pre-ruling text, asserted as a byte comparison (not a substring match) in
   `test-orchestrate-build-dispatch.sh`'s Group 31.
3. **The explicit ask.** `--solve-local`, threaded through the same six sites as
   `--offload-ceiling` and with the same no-sticky-state posture. It wins over any policy site
   and never touches `default_shape`. The rendered branch instructs the agent to say in its own
   artifact that the local solve was ASKED FOR rather than fallen back to — that instruction is
   what makes the asked-for case distinguishable from a silent fallback by a later reader.
4. **The plan's per-phase annotation.** A plan phase that explicitly states its own solving site
   overrides the dispatch block's resolved site for that one phase only — never by silence or
   omission, which inherits the dispatch block's resolved site exactly as before this entry
   existed. A `local` annotation under a `cloud` resolved default must name one of the four
   admitted reasons from The Authorization Ladder below and record the fallback candidate,
   exactly as an agent-side fallback must. A plan annotation can never raise spending: the
   ceiling keeps exactly two sources (the policy file's `ceiling_usd` or an explicit
   `--offload-ceiling`), and no plan field is a third source. No code enforces any of this — the
   dispatch builder never reads plan content — so this surface is a declared convention, not a
   mechanism, unlike the three above.

## The Authorization Ladder

An agent that receives `<solver-cloud-context>` in its dispatch and judges offload warranted
for the build it is about to run faces exactly two cases, determined by comparing the
estimate (`solver-offload-estimate.sh`) against the authorized ceiling (the standing
`ceiling_usd`, or `--offload-ceiling` when given):

1. **Under the ceiling.** Offload via `solver-offload-run.sh` and report what it actually cost
   in this cycle's own summary/artifact. This is an ORDINARY AGENT DECISION — no `user_decision`
   is raised, exactly as the agent already decides countless other in-scope implementation
   choices without asking.
2. **Over the ceiling.** Do **not** offload on the agent's own say-so — spending above the
   ceiling is never a decision this ladder lets an agent make unilaterally. Record the candidate
   first, always
   (`solver-offload-ledger.sh record-candidate`, naming the target and the estimate) so the
   missed opportunity is not lost, then take exactly one of two outcomes:
   - **Park with a blocking `user_decision`** (shape 2, `blocking: true`, per
     `context/standards/user-decision-contract.md`) naming the EXACT target and estimate in
     `question`, where the phase judges the local run itself unaffordable or unsafe. This relays
     through the existing `pending_ask_user[]` -> `AskUserQuestion` path with no new plumbing:
     the request parks and surfaces at the next turn boundary, where the user is at a keyboard
     and can be asked.
   - **Fall back to a local solve**, on one of four admitted reasons — the target cannot travel
     (its sources are untracked, so the bundle does not carry them); the estimate exceeds the
     authorized ceiling and it has not been raised; cloud is unavailable (no token, provider
     failure, dedicated-vCPU limit reached, preflight refusal); or the solve is cheap enough that
     the offload round trip costs more than it saves — ANNOUNCING the fallback and its reason in
     the agent's own artifact. A SILENT fallback — taking the local solve without naming a
     reason and without recording the candidate — stays forbidden.

   Money is spent only against a standing authorization or a turn-boundary answer, never against
   an agent's own judgment in the middle of a dispatch — the one invariant this whole ladder
   exists to hold. A local fallback spends nothing: it is the cheap side of the ladder, never a
   second way to authorize cloud spend.

**Money is never spent on an agent's own say-so above the authorized ceiling.** That ceiling is
either the policy file's `ceiling_usd` or an explicit `--offload-ceiling` the user typed for
this run; there is no third source.

A `cloud` default solving site therefore cannot deadlock a build whose estimate exceeds the
ceiling: the over-ceiling arm now has three named escapes rather than none. The operator can
pass `--solve-local` to ask for the local solve outright; the parked blocking `user_decision` can
surface at the next turn boundary and the ceiling can be raised for that run; or the agent itself
can take the announced local fallback on one of the four admitted reasons above. The first two
escapes are never a silent agent-side fallback by construction — one is an explicit operator
ask, the other a turn-boundary answer — and the third is an agent-side fallback by design, but
never a SILENT one: the named reason and the recorded candidate are what keep it distinguishable
from the fallback the ruling forbids.

### Where the Cross-Task Advisory Sits in This Ladder

When `<solver-cloud-context>` also carries a cross-task advisory (another task scheduled the
same `/orchestrate` cycle has declared a cloud-sited solve -- see
`context/project/solver/domain/warm-queue-collection-decision.md`), that advisory is
INFORMATIONAL INPUT to the implementing agent's own decision above, sitting below this ladder's
default-site resolution and above nothing else: it never raises the authorized ceiling, never
mandates a rental, and never substitutes for the over-ceiling park-and-ask step. Knowing that a
sibling task declared the same repository and root package only means the agent may, if it
already judges offload warranted on this ladder's own terms, name several `--target` flags in
one `solver-offload-run.sh` invocation rather than two separate ones -- it never changes which
of the two cases above applies, or what either case requires.

### The Cumulative Ceiling

The two cases above bound ONE run. Nothing in them bounds how many under-ceiling runs an agent
chains, and a chain of individually authorized rentals is exactly how a campaign comes to spend
a multiple of what its plan budgeted. `campaign_ceiling_usd` bounds the chain.

Before each rental — `solver-offload-run.sh`'s `preflight` step, and
`solver-offload-snapshot.sh --create`, both ahead of any provider create call — the transport
runs `solver-offload-ledger.sh check-campaign` against the policy's value. The check sums the
recorded cost of every run record opened under the caller's own identity, adds one billed hour
of the requested shape, and refuses the rental when the total exceeds the ceiling. The sum's
rules (what an open sibling, a zero-cost run, and an unknown cost each contribute) are in
`cloud-offload.md` under "The Cumulative Ceiling".

- **What the campaign is.** The caller identity is the agent session (`CLAUDE_CODE_SESSION_ID`,
  or `SOLVER_OFFLOAD_OWNER` when set), so the ceiling spans every dispatch and every
  `/orchestrate` invocation that session makes, and the subagents of one session share it.
  Nothing is persisted for it — no counter, no sticky state in `specs/state.json`; the run
  records are its only input.
- **Where a refusal lands.** A refusal is the over-ceiling arm (case 2 above), reached by a
  different comparison: record the candidate, then park with a blocking `user_decision` or take
  the announced local fallback, whose admitted reason here is that the estimate exceeds the
  authorized ceiling and it has not been raised. A refusal is never retried around — not under
  a fresh run id, not under a different owner identity, not by editing the policy file in the
  middle of a dispatch.
- **A refusal that names a record.** When the check refuses because one of the caller's records
  has an unknown cost or an unpriced shape, the sum cannot be taken at all. That is the
  operator's to resolve (`solver-offload-ledger.sh record-cost <run_id>`, or a price-table
  entry), not the agent's; the agent takes the over-ceiling arm exactly as above.
- **Raising it.** The operator edits `campaign_ceiling_usd` in the policy file. `--offload-ceiling`
  overrides `ceiling_usd` only and does not touch it; there is no per-invocation override for
  the cumulative ceiling.

The two ceilings differ in what holds them. The per-run comparison is the agent's own, made from
its dispatch text: no code compares an estimate against `ceiling_usd`. The cumulative ceiling is
checked by the transport itself, so a rental the check does not admit does not happen. With no
`campaign_ceiling_usd` readable the check is skipped and the chain is unbounded.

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
