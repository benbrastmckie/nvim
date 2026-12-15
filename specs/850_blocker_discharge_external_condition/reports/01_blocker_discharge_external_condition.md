# Research Report: Blocker discharge for an external-world condition

**Task**: 850 - Blocker discharge for an external-world condition
**Started**: 2026-12-15T00:00:00Z
**Completed**: 2026-12-15T00:00:00Z
**Effort**: medium
**Dependencies**: None
**Sources/Inputs**: Codebase (scripts/lib/transient-blocker-lib.sh, scripts/orchestrate-cycle-plan.sh, scripts/orchestrate-triage-classify.sh, scripts/orchestrate-admit-held-task.sh, scripts/validate-handoff.sh, scripts/tests/test-force-phases.sh), docs (docs/architecture/handoff-schema.md, docs/architecture/orchestrate-state-machine.md, context/contracts/route-verdict.md, context/patterns/hold-until-evaluation.md, context/contracts/wrap-up.md), cross-repo evidence (~/Projects/Sapience/sapience-hackathon's specs/028_.../issues.jsonl and specs/events.jsonl)
**Artifacts**: - this report (specs/850_blocker_discharge_external_condition/reports/01_blocker_discharge_external_condition.md)
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The two deliverables are real and independently fixable. SOURCE STORE IS THE EDIT TARGET for
  both: every file named below is under `agent-system/extensions/core/` (resolved via
  `.claude-extensions.json`'s `.extensions.core.source_dir`), never the deployed `.claude/**`
  mirror.
- Deliverable 1 (external-condition discharge): the codebase already contains a directly
  analogous, already-shipped mechanism — `hold_until`'s condition vocabulary
  (`context/contracts/route-verdict.md`) — that deliberately did **not** widen `clears_when` to
  add a command-executing kind, for a stated reason (`clears_when` is re-evaluated every cycle by
  the triage classifier, which has a "neither executes anything" charter;
  `hold_until`'s own `command_exits_zero` is evaluated only for currently-held tasks, a narrower
  surface, and still needed a dedicated allowlist directory to stay safe). Recommended design:
  do **not** add a command-executing predicate to `clears_when`. Instead add `path_exists`
  (the zero-execution positive counterpart of the existing `path_absent` kind, already precedented
  verbatim in `hold_until`'s own vocabulary) as the third `clears_when` kind, paired with a new,
  human-invoked sanctioned writer script that creates a per-blocker sentinel file once a human has
  personally verified the external fact. This combines both options the task description poses
  ("a third predicate kind" and "a sanctioned blocker-discharge writer") into one cheap, safe
  design rather than treating them as mutually exclusive alternatives.
- The system already computes a stable, content-derived "blocker identity" digest
  (`orchestrate-cycle-postflight.sh`'s `partial_blocker_identity`, a 16-hex-char `sha256sum` of
  the blocker's `phase`+`target`/`description`) for issue-log deduplication. This is the natural
  key for both the `clears_when` sentinel path and the new writer script's argument — no new
  identity scheme needs inventing.
- Deliverable 2 (forced-phase run-termination) is a narrowly-scoped, surgical fix: the
  `forced_round_complete` classification in `scripts/orchestrate-cycle-plan.sh` (section (f),
  around line 3065-3072) fires whenever a task's `force_phases_remaining` queue is empty AND was
  seeded this run, **regardless of what the task's own natural, status-derived classification
  would independently say**. The fix this research recommends: only treat the round as complete
  when the natural route is a phase **outside** the set this run's `--force-phases` named;
  when the natural route still lands inside that set (the common case for a `partial` outcome
  that needs another same-phase dispatch), let it fall through to ordinary routing instead of
  blocking. This preserves the exact guarantee the existing fix was written to protect (never
  silently advance to an *unrequested* phase — see the worked example in
  `docs/architecture/orchestrate-state-machine.md`) while removing the over-broad side effect task
  850 observed. `MAX_CYCLES` (a separate, whole-run cycle budget) remains as the independent
  safety valve against runaway iteration, so this relaxation does not remove the only bound.
- Deliverable 1 does not make deliverable 2 moot: a handoff already written without a
  `clears_when` entry (as the measured incident's was) has no retroactive discharge path short of
  a human editing the handoff file directly (no sanctioned writer for that exists today), so
  `--force-phases` remains the real-world escape hatch going forward too, for any blocker an
  authoring agent did not anticipate at write time.

## Context & Scope

Scope: research only, for a `meta` task whose declared edit target is this source store, not the
deployed `.claude/**` tree. The task names two separable deliverables and asks that the design be
researched before a plan is written; no code was changed in this phase.

The measured premise (recorded ~1 day before this dispatch; not independently re-verified here
beyond confirming the referenced cross-repo artifact exists) is a `/orchestrate` run in a sibling
repository (`~/Projects/Sapience/sapience-hackathon`) where a task's `implement` phase was
blocked on a pinned dependency (Veil) defect that could only be fixed by a human pushing a commit
to a fork (`pr-prohibition.md` forbids an agent from pushing). Once the owner pushed the fix, the
handoff's `blockers[]` array (authored before the push, with no `clears_when`) kept routing the
task to `needs_human`; the only route through within that invocation was `--force-phases
implement`, which additionally — and separately — terminated the task's participation in the rest
of that run. The task description itself flags its own citation into that repo's
`specs/028_.../issues.jsonl` as `[UNRESOLVED PRIOR-ART PATH: not found under specs/ or
specs/archive/]`; that repo's `issues.jsonl` does exist and corroborates the dependency-defect and
owner-push narrative (entries `iss_1797223906791_QXzeEu` through `iss_1797283051077_LzOtBp`), but
no entry there or in that repo's `events.jsonl` names `clears_when` or `force-phases` verbatim —
the exact moment of the triage/force-phases friction is not independently recoverable from that
repo's own artifacts, consistent with the task's own "unresolved" flag. This research instead
verified the mechanism directly in this repo's code and documentation, which is sufficient to
confirm both defects are real, reproducible by inspection, and not already fixed.

## Findings

### Codebase Patterns

**`clears_when` today (`scripts/lib/transient-blocker-lib.sh`, documented in
`docs/architecture/handoff-schema.md`'s `### clears_when` subsection).** Exactly two predicate
kinds, both read-only and non-executing: `task_status_is` (reads `specs/state.json` via
`task_lookup_entry`) and `path_absent` (an existence check, guarded against traversal/absolute
paths). `orchestrate-triage-classify.sh`'s `partial` branch re-evaluates every `blockers[]`
entry's `clears_when` set every cycle and withdraws fully-satisfied entries from the effective
blocker count, routing `needs_human -> implement`. The vocabulary's own header states the
invariant plainly: "neither executes anything." `handoff-schema.md` explicitly lists a
git-invoking predicate as "Deliberately excluded... Named as a possible later extension
conditional on revisiting the charter paragraph first" — this is precisely the gap task 850 is
asking to close.

**`hold_until`'s condition vocabulary is the directly analogous, already-solved case**
(`context/contracts/route-verdict.md`'s "The hold_until Condition Vocabulary" section;
evaluator in `context/patterns/hold-until-evaluation.md` and
`scripts/orchestrate-cycle-plan.sh`'s `evaluate_hold_until_conditions()`, line ~1666). Five
closed kinds: `task_status_is`, `path_exists` (the **positive** counterpart `clears_when` lacks),
`command_exits_zero`, `date_after`, `human_only`. The contract is explicit that this is modelled
on `clears_when` but kept as "a **separate schema**, not an extension of `clears_when`" precisely
because `command_exits_zero` executes something and `clears_when` is re-evaluated every cycle by
the classifier, which the authors did not want to turn into a second place subprocesses run.
`command_exits_zero`'s safety is entirely carried by a dedicated allowlist directory
(`scripts/hold-conditions/`, see its own `README.md`): a bare-basename pattern with no `/`
(blocking all traversal), a `realpath` resolve-and-contain check against that one directory, and
only then `timeout 10 bash "$resolved"` with no arguments and no shell interpolation of the
agent-supplied value. A script placed there is "Operator-authored, not agent-authored" — a
plan-round agent selects a script *by name* from a fixed, human-reviewed set; it never supplies
code. `hold_until`'s `path_exists` and `command_exits_zero` evaluation logic sit side by side at
`scripts/orchestrate-cycle-plan.sh` lines 1693-1699 and 1708-1734 respectively — the `path_exists`
arm is four lines and executes nothing; the `command_exits_zero` arm is the one that needed the
allowlist machinery.

**A stable, content-derived blocker identity already exists.**
`scripts/orchestrate-cycle-postflight.sh` (around line 2074-2136) computes
`partial_blocker_identity` as a 16-hex-char `sha256sum` prefix over the sorted
`phase + "|" + (target or description)` strings of a `partial` handoff's `blockers[]`, and tags
issue-log entries with `tags.blocker_identity` for deduplication across dispatches
(`scripts/tests/test-orchestrate-cycle-postflight.sh` tests this). The sibling repository's own
`issues.jsonl` carries the identical pattern in live data (`"tags":{"blocker_identity":
"ce3c1c941edff78e"}`), confirming this identity scheme is already the system's working concept of
"which blocker, specifically" independent of array index (array index is fragile: a handoff can
be re-authored or re-ordered across dispatches).

**`clears_when`'s authoring model assumes the condition is mechanically re-checkable by the
*authoring* agent at write time** (`context/contracts/wrap-up.md`'s "When the blocker is
self-clearing, state the re-check as `clears_when`..." paragraph). The motivating case named
there is a concurrency/territory stop (a sibling task holding a file) — something the authoring
agent already knows how to re-check. The task 850 scenario is structurally different: the
condition ("a human pushes a fix to a fork") depends on a *future* human action the authoring
agent cannot predict or verify in advance. This is a second reason (beyond "no git-invoking
predicate") that today's two-kind vocabulary cannot express it, and it argues for a write path
the *human* controls at the moment they learn the fact, not only a smarter predicate kind.

**`validate-handoff.sh`'s shape validator hardcodes the two-kind enum** (lines ~535-554): a
`case "$cw_kind" in task_status_is) ... ; path_absent) ... ; *) log_fail "unrecognized kind" ...
esac`. A third kind needs a matching arm here, and the matching `oneOf` branch in
`context/schemas/orchestrator-handoff-schema.json` (lines ~113-135) needs a third `oneOf` member.
Both are small, mechanical, directly modelled on the existing `path_absent` arm/branch.

**Forced-phase run-termination (`scripts/orchestrate-cycle-plan.sh`, section (f), lines
~3034-3079 and the `forced_round_complete` bucketing arm at lines ~3358-3372).** Per-task
`force_phases_remaining` is seeded once, from the CLI's uniform `--force-phases` value
(`canonical_force_phases_json`, identical across every eligible task this invocation — see the
comment at line 3035-3037), into every eligible task on first sight this run. Each cycle: if the
queue is non-empty, pop the first entry and force-dispatch it (`effective_group[$t]=<popped
phase>`). If the queue is empty **and** `forced_round_seeded[$t]` is true (seeded by this run),
`effective_group[$t]="forced_round_complete"` **unconditionally** — the task is excluded via a
`blocked[]` row for the rest of this run, with no further check of what the task's own
status-derived classification (`triage_group[$t]`, already computed) would say. This is "THE fix"
for a documented, different defect (`docs/architecture/orchestrate-state-machine.md`'s worked
example at lines 1357-1393): before this fix, a task forced with `--research` only would, once
research completed within the same run, silently fall through to ordinary routing and get
dispatched to `plan` too — advancing further than the human explicitly asked for. The fix as
written is strictly broader than that one guarantee requires: it also blocks the case where the
task's *natural* route is the *same* phase that was just forced (e.g. `implement` returned
`partial`, status stays `implementing`, and ordinary routing for `implementing` is `implement`
again) — which is exactly task 850's observed symptom, and is not the scenario the fix's own
worked example is protecting against.

**`MAX_CYCLES` is a separate, independent safety valve** (multiple sites in
`scripts/orchestrate-cycle-plan.sh`, e.g. line ~2469's blocked-row emission "MAX_CYCLES reached
(.../... shared batch work cycles for this run)"). It caps total cycles for the whole run
regardless of forcing state, so relaxing `forced_round_complete`'s over-broad condition does not
remove the only bound on runaway same-run iteration.

**Existing test coverage**: `scripts/tests/test-force-phases.sh` (712 lines) already exercises
force-phases/forced-round-complete behavior; any fix to deliverable 2 must keep this green and
add a case for "natural route stays inside the forced set after the queue empties."

### External Resources

None consulted — this is a self-contained internal-architecture question; the relevant prior art
(`hold_until`'s condition vocabulary, its allowlist directory, and the blocker-identity digest)
is all in-repo and directly reusable, so no external documentation or library was needed.

### Generated/Derived Companion Surfaces

None identified. Every file this task touches (`transient-blocker-lib.sh`,
`orchestrate-cycle-plan.sh`, `validate-handoff.sh`, `handoff-schema.md`,
`orchestrator-handoff-schema.json`, `orchestrate-state-machine.md`, `test-force-phases.sh`, and a
new writer script) is hand-authored; none is rendered from another file by a generator (the
handoff markdown doc and the JSON schema are two independently hand-maintained descriptions of
the same shape — no tooling keeps them in sync, so both need the same hand-edit when the kind set
changes, which the plan should call out as two edits, not one).

## Decisions

- Treat the task's own two-deliverable framing as correct and separable: deliverable 1 is a
  routing-mechanism extension plus a new writer script; deliverable 2 is a one-site classification
  fix. Neither depends on the other being implemented first, and this research recommends they
  ship as independently plannable (and independently revertable) units, consistent with the task
  description's own "to be treated as separable" instruction.
- Reject widening `clears_when` with a command-executing kind (the literal "state an
  external-world condition" reading taken most directly). The codebase already weighed this exact
  tradeoff for `hold_until` and declined to reuse `clears_when` for it, for a reason (classifier
  charter + every-cycle re-evaluation surface) that applies with at least equal force to
  `clears_when`'s own, larger population of `partial`-with-blockers candidates. No new evidence
  from this task's single measured incident justifies re-opening that decision.
- Recommend the combined `path_exists` + sanctioned-writer design (see Recommendations) as the
  one deliverable-1 implementation, rather than presenting the task description's "or" as a
  genuine fork to choose between at plan time.

## Recommendations

**Deliverable 1 — add `path_exists` to `clears_when`, plus a sanctioned discharge-writer
script.**

1. `scripts/lib/transient-blocker-lib.sh`: add `_tbl_path_exists_satisfied()`, the positive
   mirror of `_tbl_path_absent_satisfied()` (same traversal/absolute-path/containment guards,
   inverted `[ -e "$resolved" ]` test), and a `path_exists)` arm in `_tbl_predicate_satisfied()`.
   Zero execution risk — identical risk profile to the existing `path_absent` kind.
2. `scripts/validate-handoff.sh`: add a matching `path_exists)` arm (lines ~535-554) alongside
   `path_absent)`.
3. `context/schemas/orchestrator-handoff-schema.json`: add a third `oneOf` branch for
   `{"kind": "path_exists", "path": ...}` (lines ~113-135).
4. `docs/architecture/handoff-schema.md`'s `### clears_when` subsection: update "exactly two
   kinds" to three, document `path_exists`, and add one sentence distinguishing it from
   `hold_until`'s same-named kind (same predicate, different schema/evaluator, exactly as
   `hold_until`'s own doc already does for its `task_status_is`/`path_absent`-shaped kinds).
5. New sanctioned writer script (e.g. `scripts/discharge-blocker.sh <task_number>
   <blocker_identity>`), human-invoked only (never from inside an agent dispatch, mirroring
   `/please`'s human-only posture for other irreversible-adjacent actions): validates the task's
   handoff carries an open blocker whose content-derived identity
   (`orchestrate-cycle-postflight.sh`'s existing sha256-prefix algorithm, reused verbatim rather
   than reinvented) matches the given value, then creates an empty sentinel file at a fixed,
   predictable path such as `specs/{NNN}_{SLUG}/.blocker-discharged-<identity>`. A blocker's
   authoring agent that already knows the re-check is a future human action writes
   `clears_when: [{"kind": "path_exists", "path": "specs/{NNN}_{SLUG}/.blocker-discharged-<identity>"}]`
   proactively (the sentinel need not exist yet — `path_exists` is false, hence unsatisfied, until
   it does). The human later runs the writer once they have personally confirmed the external
   fact by whatever means they choose (checking `git ls-remote`, watching CI, reading an email) —
   the orchestrator itself never executes anything to learn this, preserving `clears_when`'s
   charter untouched. Log the discharge via `issue-record.sh` (`kind: win`, class something like
   `blocker resolved`, mirroring the sibling repo's own `iss_1797205542638_ERlEKQ` "blocker
   resolved" win entry) for traceability.
6. This design answers the task description's "or" with "both, combined": the "third predicate
   kind" is `path_exists` (cheap, zero-execution, already precedented); the "sanctioned
   blocker-discharge writer" is the human-invoked script that makes that predicate satisfiable for
   a condition no authoring agent could check in advance. Treat them as one deliverable at plan
   time, not two plan-time alternatives.
7. This does not retroactively help a handoff already written without a `clears_when` entry
   (the measured incident's case) — for that, `--force-phases` remains the route, which is why
   deliverable 2 stays independently necessary.

**Deliverable 2 — narrow `forced_round_complete` to only fire when the natural route leaves the
forced set.**

1. In `scripts/orchestrate-cycle-plan.sh`'s section (f) (around line 3065), change the
   `elif [ "$seeded_this_run" = "true" ]` branch: before assigning
   `effective_group[$t]="forced_round_complete"`, check whether `triage_group[$t]` (already
   computed, same global used by the final `else` branch) is a member of
   `canonical_force_phases_json` (the same uniform, already-canonicalized set every task in this
   invocation was seeded from). If it is a member, fall through to the ordinary-routing branch
   (`effective_group[$t]="${triage_group[$t]:-skip}"`, `forced_this_cycle[$t]="false"`) instead of
   blocking. If it is not a member (or `triage_group[$t]` is empty/unrecognized), keep today's
   `forced_round_complete` behavior unchanged.
2. This is deliberately narrower than "never block a forced-round-complete task": the documented
   worked example this fix must continue to satisfy (`orchestrate-state-machine.md` lines
   1357-1393, `--research`-only forced, task naturally advances to `plan` once researched) still
   blocks under this change, because `plan` is not a member of the forced set `{research}`. Only
   the specific over-broad case — natural route lands back inside the set the human already named
   — is relaxed.
3. Update the `forced_round_complete` bucketing arm's comment (lines ~3358-3372) and
   `docs/architecture/orchestrate-state-machine.md`'s worked example section to add a second,
   contrasting worked example (forced `implement`, partial outcome, natural route stays
   `implement`, continues within the same run) alongside the existing one.
4. Add a case to `scripts/tests/test-force-phases.sh` for this contrasting scenario, and confirm
   the existing `--research`-only test still blocks at the plan transition (regression guard for
   the original fix this change narrows).
5. No change needed to `MAX_CYCLES` or any other gate; it remains the backstop against runaway
   same-run iteration once this relaxation is in place.

**Sequencing**: either deliverable can be planned/implemented first; they touch disjoint files
(deliverable 1: `transient-blocker-lib.sh`, `validate-handoff.sh`,
`orchestrator-handoff-schema.json`, `handoff-schema.md`, a new writer script; deliverable 2:
`orchestrate-cycle-plan.sh`'s section (f)/bucketing arm, `orchestrate-state-machine.md`,
`test-force-phases.sh`), so no ordering dependency exists between them at the plan level.

## Risks & Mitigations

- **Risk**: adding a third `clears_when` kind is perceived as reopening the "no git-invoking
  predicate" exclusion. **Mitigation**: `path_exists` executes nothing — it is the same risk
  class as the existing `path_absent` kind, already shipped, and the design explicitly keeps the
  command-executing capability (`command_exits_zero`) out of `clears_when`, consistent with the
  documented rationale for why `hold_until` got its own schema instead of extending `clears_when`.
- **Risk**: a human-invoked writer script that creates a file by task number + identity could be
  mis-targeted (wrong task, wrong blocker) if the identity isn't re-derived and checked against
  the live handoff. **Mitigation**: require the script to recompute
  `partial_blocker_identity`-style digest from the task's current handoff and refuse (loudly) if
  the supplied identity does not match any open blocker — never a bare "touch this path" with no
  validation.
- **Risk**: narrowing `forced_round_complete` could reintroduce the original silent-advancement
  defect if the membership check is implemented against the wrong set (e.g. against
  `force_phases_remaining[$t]`, which is already empty by construction at this point, rather than
  the uniform `canonical_force_phases_json`). **Mitigation**: the plan should name
  `canonical_force_phases_json` explicitly as the set to check, and the regression test from the
  existing worked example is the acceptance check that catches a wrong implementation.
- **Risk**: scope creep into generalizing `clears_when` further (e.g. adding `date_after` or
  other `hold_until` kinds) beyond what task 850 asks for. **Mitigation**: this report
  recommends exactly one new kind (`path_exists`), chosen because it is already zero-cost and
  zero-risk, not because the task asked for a general vocabulary expansion.

## Context Extension Recommendations

None. The relevant architecture (`clears_when`, `hold_until`, the blocker-identity digest, and
the forced-phases state machine) is already thoroughly documented in
`docs/architecture/handoff-schema.md`, `context/contracts/route-verdict.md`,
`context/patterns/hold-until-evaluation.md`, and `docs/architecture/orchestrate-state-machine.md`.
The only documentation gap is the one this task's own implementation will close (a third
`clears_when` kind and a new writer script need their own doc updates, captured in
Recommendations above, not a pre-existing gap in unrelated context).

## Appendix

Search queries / commands used:
- `grep -rn "clears_when" docs/ context/` (handoff-schema.md, route-verdict.md, wrap-up.md,
  orchestrator-handoff-schema.json)
- Read `scripts/lib/transient-blocker-lib.sh` in full
- `grep -n "needs_human|clears_when|transient_blocker_discharged_count|blockers"
  scripts/orchestrate-triage-classify.sh`
- `grep -rn "force-phases|force_phases|forced round complete|FORCE_PHASES"
  scripts/ docs/ context/`
- Read `scripts/orchestrate-cycle-plan.sh` sections 3030-3110 (per-task force_phases consumption)
  and 3320-3410 (bucketing arms including `forced_round_complete`)
- Read `docs/architecture/orchestrate-state-machine.md` lines 1330-1420 (worked examples)
- Read `context/contracts/route-verdict.md` lines 120-210 (hold_until Condition Vocabulary)
- Read `context/patterns/hold-until-evaluation.md` in full
- Read `scripts/hold-conditions/README.md` in full
- `grep -n "blocker_identity" scripts/orchestrate-cycle-postflight.sh
  scripts/tests/test-orchestrate-cycle-postflight.sh`
- `grep -n "clears_when|path_absent|task_status_is" scripts/validate-handoff.sh`
- Cross-repo: `grep -n ... ~/Projects/Sapience/sapience-hackathon/specs/028_.../issues.jsonl` and
  `.../specs/events.jsonl` (confirmed the dependency-defect/owner-push narrative; did not find a
  literal `clears_when`/`force-phases` citation there, consistent with the task description's own
  "unresolved prior-art path" flag)
- Evidence citation checked: `iss_1797223906791_QXzeEu` exists in
  `specs/central-errors.jsonl` (this repo) and in the sibling repo's `issues.jsonl`.
