# Disposition Record: Mechanically Coupled Pair Path Dropped by V10 Containment

## Subject

This task's own description asserts a structural gap: "`scripts/update-task-status.sh`'s
`--file-scope-add` is RESTRICTED to `operation=postflight` ... i.e. it fires AFTER the phase's
commits. The widening surface and the moment the widening is needed are on opposite sides of the
commit," concluding "There is no sanctioned in-dispatch remedy for a MECHANICALLY COUPLED pair
file."

## Refuted Premise, Beside Its Live-Code Contradiction

That premise is false against the live script. Re-derived at this dispatch's own HEAD:

- `agent-system/extensions/core/scripts/update-task-status.sh`'s own flag-validation error text
  (raised when `--file-scope-add` is combined with a disallowed `operation`/`target_status`
  pair) reads: `"--file-scope-add is only valid with (operation=postflight and target_status in
  {research, plan, implement}) or (operation=preflight and target_status=implement) ..."` — a
  second, narrower branch, gated to `operation=preflight` + `target_status=implement` only,
  exists specifically to fire *before* a phase's commit. On a task already at `implementing`
  this branch resolves to the script's own status-no-op path (the `state_is_noop` branch inside
  the preflight handler) and performs *only* the `file_scope` union-merge.
- `emit_file_scope_notice()` is defined as a dedicated function in the same script and is called
  at both the preflight no-op-merge site (inside the `state_is_noop == true` branch) and the
  postflight merge site (the closing `state-write.sh` call shared by every postflight target) —
  the stderr announcement the task description itself proposed as candidate shape (b) already
  exists, verbatim, at both call sites.
- `agent-system/extensions/core/context/standards/git-staging-scope.md`'s
  "Staging-Layer Containment Filter (a Refinement of the Fail-Safe Direction Above)" section
  names the two-step combination — the preflight widening call followed by a `--task`-bearing
  scoped follow-up commit — as "the one sanctioned route," and explains why the widening call
  must land first: a follow-up commit issued before it is vetoed by the same V10 guard against
  the still-unwidened scope.

The task's own candidate shape (b) is therefore not a gap to fill; it is already built,
documented, and in production use.

## Disposition

**No new mechanism is added by this task.** The remedy the task's description asks for already
exists, is documented in two standards surfaces, and is covered by test fixtures in
`test-git-commit-phase.sh` (deposit, idempotence, fail-open, deployed-tree refusal, source-store
exclusion, repeat-drop annotation) and in `test-update-task-status.sh` (the preflight
status-no-op widening branch and the postflight lead-call gate). This record's sole deliverable
is itself: a citable settlement of the design question the task posed, naming the rejected
alternatives and crediting the records that built and confirmed the mechanism.

## The One Procedure (Pointer, Not a Third Restatement)

An implementing agent that hits a V10 drop for a mechanically coupled pair path follows the
procedure as already documented at its two homes, rather than a new description of it here:

1. `agents/general-implementation-agent.md`'s "Mechanical follow-up-commit trigger" passages
   (the per-objective green-substep site and the per-phase Phase Checkpoint Protocol site both
   carry an identical copy).
2. `context/standards/git-staging-scope.md`'s "Staging-Layer Containment Filter (a Refinement of
   the Fail-Safe Direction Above)" section, which gives the same two-step route and the reasoning
   for its ordering.

## Rejected Alternatives and Grounds

- **Candidate shape (a) — a repo-declared pairing manifest consulted inside
  `git-commit-scoped.sh`'s own containment predicate.** Rejected, not deferred. A bespoke
  manifest literal baked into V10 would be a third live widening rule layered over a decision two
  existing, narrower-purpose widening mechanisms (`engine_written_state_paths`,
  `derived_artifact_probes`) already decline to absorb for articulable reasons. Task 548's own
  Decision 2 independently rejects a closely related widening (a lint-ledger-class literal baked
  into the same predicate) on grounds that generalize directly to shape (a). Nothing in the
  codebase's history suggests shape (a) is still under consideration; it was never built, and
  this record finds no indication it should be.
- **Candidate shape (b) and candidate shape (c) are not alternatives to choose between — both are
  already landed, by separate records, and they compose rather than compete.** Shape (b) is the
  preflight-gated widening call plus its `emit_file_scope_notice()` announcement, built by task
  740 (`file_scope_widening_without_status_transition`). Shape (c) is the plan-authoring
  coupled-surface declaration obligation, built by task 597
  (`coupled_generated_surfaces_in_plan_authoring`): a plan-time declaration of a *known* coupled
  pair so it is harvested into `file_scope` before V10 ever has a chance to drop it. Prevention
  (597) plus recovery (740) is the full loop a single mechanism would otherwise have to
  reconstruct alone; this task adds nothing to either half.
- **A new `--allow-out-of-scope`-style bypass flag on `git-commit-scoped.sh`.** Not proposed by
  this task's own candidate shapes, but foreclosed by the same reasoning task 548's Decision 1
  already reaches for a sibling trigger: that record's own design question — "is a warning a
  sufficient terminus for a V10 drop, or does the mechanism need a bypass?" — is already answered
  in production by `git-commit-phase.sh`'s `propose_file_scope_addition()` deposit-and-recover
  loop (the same mechanism task 740 built). The recovery mechanism is agnostic to *why* a path
  was never in `file_scope`; task 548's trigger (an unharvested Scope Hypothesis contingency
  path) and this task's trigger (a mechanically-required pairing no plan phase ever named) are
  different root causes answered by the identical ruling.

## Absorption Question, Settled

The migration note attached to this task's description raised, as its first open question,
whether this record should be absorbed outright into task 548
(`plan_contingency_file_scope_and_containment_drop`), since both share ownership of the same V10
containment guard and the same `plan-file-scope-harvest.sh` contract. This record settles that
question: **no absorption.** Task 548 and this task reach the identical conclusion about the same
underlying mechanism, but from genuinely different triggers — an unharvested Scope Hypothesis
contingency path (548) versus a mechanically-required pairing no plan phase ever named at all
(this task). Task 548 is already completed under its own scope. This task does not need to be
folded into it retroactively; it instead needed only to record, under its own number, that the
question it independently arrived at was already settled by the mechanism 548 and 740 built and
548 confirmed sufficient.

## Provenance

- **Mechanism** — `specs/archive/740_file_scope_widening_without_status_transition/summaries/01_file-scope-widening-without-status-summary.md`.
  Built the preflight-gated, no-status-transition `--file-scope-add` widening call and
  `emit_file_scope_notice()`, landed 2026-11-30 — the sanctioned remedy this task's description
  asked for, predating this task's own description by 20 days without this task's declared
  dependencies naming it.
- **Sufficiency ruling** — `specs/548_plan_contingency_file_scope_and_containment_drop/summaries/01_scope-hypothesis-contingency-path-obligation-summary.md`.
  For a sibling trigger (an unharvested Scope Hypothesis contingency path), independently reaches
  and records the same ruling this task reaches for its own, different trigger: the deposit-and-
  recover mechanism is sufficient, and a new bypass-flag mechanism is not warranted.
- **Prevention layer** — `specs/archive/597_coupled_generated_surfaces_in_plan_authoring/summaries/01_coupled-generated-surfaces-plan-authoring-summary.md`.
  Built the plan-authoring-time coupled-surface declaration obligation — the complementary half
  of the loop alongside the recovery mechanism above, for pairings known at plan-authoring time.
- **Ruled out, not this record's subject** — `specs/553_git_commit_scoped_gate_refusal_diagnostic/summaries/01_gate-refusal-diagnostic-fix-summary.md`.
  A message-only diagnostic fix for a different defect (misattributing a typst-sync pre-commit
  gate refusal). This task's own migration note already ruled this record out as not its
  subject; that ruling stands independently of this record's status, which is noted here only
  for completeness: completed.

## Missing Provenance Edge

This task's declared `dependencies` (548, 553, 597) omit 740, the task that actually discharges
this task's structural objection. Where that missing edge can land — or whether it is
mechanically unavailable given 740's archived status — is resolved separately in this task's own
Phase 2, with its result recorded there rather than duplicated here.
