---
paths: "**/*.lean"
---

# Plan Compliance Rules

## Path Pattern

Applies to: **/*.lean

## Core Principle

When an implementation plan exists for a `.lean` file, the plan is the contract. The agent's
job is to execute the plan's task sequence, not to re-derive its own decomposition. A plan
already reflects deliberate choices about lemma structure, proof order, and scope; discarding
that work mid-implementation to substitute a different approach destroys the planning investment
and produces divergent, hard-to-review proofs.

Motivation: repeated observed failures in formal-proof implementation, where an agent produced
many successive plan revisions because each implementation dispatch re-derived its own
decomposition instead of executing the existing plan's task sequence — discarding prior planning
effort every cycle.

## Forbidden Patterns

The following rationalizations are explicitly banned when a plan exists for the file being
edited:

- **Assessing what's "truly minimal"** — the plan already made this judgment; re-assessing it
  mid-implementation is scope renegotiation, not execution
- **Inventing an alternative approach** — do not substitute your own proof strategy for the
  plan's specified one, even if you believe yours is better
- **Skipping intermediate theorems** the plan specifies, to jump directly to a final result
- **Inlining proofs** instead of following the plan's decomposition into named lemmas
- **Routing through different helper lemmas** than the plan specifies
- **"Cleaner approach" rationalizations** — a cleaner-seeming shortcut discovered mid-proof is
  not license to abandon the plan's decomposition
- **Weakening a recorded Challenge statement** — adding a hypothesis, specialising a quantifier,
  or restating a strictly weaker claim under the same name. See "Statement Fidelity" below.

## Statement Fidelity

Everything above governs *decomposition* fidelity — following the plan's chosen lemma structure
and proof order. It says nothing about whether a declaration's *signature* is part of the
contract, which leaves a gap: a same-named, strictly weaker restatement of a theorem violates
nothing in the rule as written above, yet is a more serious defect than any decomposition
deviation, because it passes a name-existence check while proving less than what was intended.

**When a plan carries a `## Lean Challenge Statements` section** (see
`context/formats/plan-format.md`), the named declarations' **signatures** — not only their
identifiers — are part of the contract this rule enforces. The section fixes the exact intended
statement of each theorem before implementation begins; an implementation that proves a
same-named but different (typically weaker) statement has not executed the plan, regardless of
whether the declaration name matches.

**Precedence when a Verification criterion disagrees with the pinned block.** A plan's own
Verification prose can disagree with its pinned `## Lean Challenge Statements` block about
declaration order, or about anything else the block fixes. When that happens, the pinned block
wins. The reason is mechanical, not stylistic: the block is pinned before implementation begins
and is immutable by design thereafter — the paragraph above already forbids quietly editing a
recorded Challenge to match what was implemented — whereas a Verification criterion is ordinary
plan prose, authored with no comparable fixity guarantee. An implementer who resolves such a
divergence by favoring the Verification criterion instead has silently edited the contract.

**Authoring prohibition: do not create the divergence in the first place.** A plan author who
pins a Challenge block MUST NOT then write an order-dependent Verification criterion — a
"precedes", "follows", or "checked by line number" criterion — whose required order differs from
the order of declarations already fixed by that block. The block is the order of record; a
criterion merely restating it adds nothing, and a criterion contradicting it is unsatisfiable as
written.

**What an implementer does when the divergence occurs anyway.** This gap cannot be closed by
authoring discipline alone, so an implementer who meets a plan carrying both a pinned block and
a contradicting order-dependent criterion resolves the divergence in favour of the pinned block
and records the divergence, rather than silently choosing between the two prose sources.

**Mechanical check**: `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh --check`
compares each named theorem's pinned signature (recorded at snapshot time, before
implementation) against the current working tree's same-named declaration, independently of
whether Comparator is ever wired in — see
`context/project/lean4/domain/challenge-snapshot.md` for the full design. This check now has a
real call site: the `lean-challenge-observe` post-task observer runs it at the implement-side
resting statuses. **Its verdict is retained as ADVISORY ONLY** nonetheless, because the evidence
needed to consider promoting it to blocking (real-run history, plus a precondition fix on a
known false-ambiguity defect) does not yet exist — see the design record's `## Gate Strength:
Advisory Only` section for the full ruling. A drift finding from `--check` MUST NOT be treated as
grounds to fail a task, set `verification_passed` false, or downgrade a status on its own. Treat
a `--check` drift finding the same way any other plan-compliance concern is treated under this
rule: as a signal to investigate, not an automatic verdict.

**If a drift finding turns out to reflect a genuinely wrong recorded statement** (the plan
itself specified something that should not have been specified), the sanctioned route is the
same escalate-rather-than-substitute behavior this rule already mandates above: mark the phase
`[BLOCKED]` and raise it. Do not quietly change the implementation to match a different, more
convenient statement, and do not quietly edit the recorded Challenge to match what was
implemented — either move silently launders the exact defect this section exists to catch.

**Unmeasured-pin case.** The checks above all presuppose a pin whose compile status was actually
confirmed at plan time. `context/formats/plan-format.md`'s "Measured, Unpinned, and
Gate-Dependent Pins" subsection defines the three values a plan records for each pinned
identifier — `measured` (the `--dry-run --compile` command was run, evidence recorded),
`unpinned` (the default; never run), and `gate-dependent` (the command SKIPped — no toolchain or
Lake project detectable in the environment it ran in). **This is Statement Fidelity's own
plan-time half, not a separate rule**: a `measured` pin that does not actually compile is the
exact same defect this section's precedence and divergence rules already govern, surfaced one
step earlier — at plan time instead of at the Final Verification Stage spot-check. Marking a pin
`measured` without recording its evidence, or marking it `measured` to avoid surfacing a real
compile failure, is never a legitimate way to resolve that disagreement — the point of measuring
is to surface it while it is still cheap to fix, never to weaken or suppress it.

**Enforcement level (Unmeasured-pin case)**: advisory-first. `lean-plan-compliance-check.sh`'s
Final Verification Stage spot-check reports an `unpinned` or absent marker (including a
`measured` marker with no recorded evidence) and a `gate-dependent` marker each as their own named
advisory finding, per identifier, consistent with this rule's own existing ADVISORY-ONLY posture
for the `--check` drift finding above — neither finding fails the plan, sets
`verification_passed` false, or downgrades a status on its own. **Promotion criterion**: the
same criterion named in `plan-format.md`'s own "Enforcement level (Measured pins)" subsection —
promote the `unpinned`/absent-marker finding once a default-mode sweep of every non-terminal
lean/lean4 plan under `specs/` shows zero plans with an unmeasured pin and no outstanding
`gate-dependent` case. The `gate-dependent` finding is never promoted on that schedule, for the
same reason given there: it tracks environment availability, not authoring diligence.

## Required Behavior

- Follow the plan's exact task sequence, step-by-step, in the order given
- Implement each specified lemma/theorem as its own step, even if a later step could subsume it
- If a step genuinely cannot be completed as written, stop and escalate (see below) rather than
  silently substituting a different step

## Relationship to Plan Deviations

`general-implementation-agent.md` and `cslib-implementation-agent.md` document a sanctioned
"Plan Deviations" mechanism: an implementation agent may skip, alter, or defer a plan step with
only a post-hoc inline annotation, no pre-approval gate. **For files matching this rule's glob,
that mechanism is not a substitute for compliance.** A would-be deviation on a `.lean` file must
first be raised as a blocker to the user — mark the phase `[BLOCKED]` and explain what was tried
and why the plan step cannot be executed as written. Do not silently annotate and proceed past
it. This narrows the general policy for formal-proof files only; the general policy remains
unchanged for all other file types.

## Related Context

- **Literature Fidelity** (`lean4.md`): governs following a *literature source* (paper,
  textbook). This rule governs following the *plan*. Both matter and neither substitutes for
  the other — a task can have a literature source, a plan, both, or neither.
- **H2 anti-analysis** (`anti-analysis.md`): governs pace and analysis-output ratio, gated
  behind `--hard`. This rule applies unconditionally, in every mode, whenever a plan exists.
- **Baseline-relative gate criteria** (`context/formats/plan-format.md`'s "Baseline-relative
  criteria for a gate that is not green at the starting commit" subsection): when a plan's
  verification criterion names a Lean multi-check aggregator gate and one sub-check carries a
  pre-existing finding, the criterion is read per-check rather than by the script's exit code
  alone — see that subsection for the full rule.
