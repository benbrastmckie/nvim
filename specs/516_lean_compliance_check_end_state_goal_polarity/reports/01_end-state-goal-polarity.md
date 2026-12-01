# Research Report: Task #516

**Task**: 516 - lean_compliance_check_end_state_goal_polarity
**Started**: 2026-12-01T20:24:17Z
**Completed**: 2026-12-01T21:10:00Z
**Effort**: medium
**Dependencies**: 493, 504, 515, 579 (state.json) -- all four now `implemented`/archived; see
Findings for the staleness this corrects.
**Sources/Inputs**:
- Codebase: `agent-system/extensions/lean/scripts/lean-plan-compliance-check.sh`,
  `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh`,
  `agent-system/extensions/lean/agents/lean-implementation-agent.md`,
  `agent-system/extensions/lean/rules/plan-compliance.md`,
  `agent-system/extensions/core/context/formats/plan-format.md`,
  `agent-system/extensions/core/scripts/lib/phase-heading-patterns.sh`,
  `agent-system/extensions/core/scripts/update-task-status.sh`,
  `agent-system/extensions/lean/scripts/tests/test-lean-plan-compliance-check.sh`
- Consumer-repo verification (read-only): `~/Projects/BimodalLogic/specs/archive/867_formalize_gabbay_separation_ztime/` (`issues.jsonl`, `handoffs/`, `metrics.jsonl`) -- the originating task, now archived there.
- This repo's own archived predecessor tasks: `specs/archive/{504,493,385,360,515}_*/.return-meta.json`
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The defect is real and mechanically reproduced: `lean-plan-compliance-check.sh`'s single
  global `**Goal Polarity**` field cannot express "these names are the plan's end-state
  deliverables, not yet reachable" -- confirmed by direct read of the originating repo's own
  archived issue, handoff, and metrics records (not merely the carried summary).
- **Recommended decision: a variant of option (c), "gate the check on plan completion"** --
  implemented entirely inside `lean-plan-compliance-check.sh` by sourcing the already-canonical,
  already-tested `scripts/lib/phase-heading-patterns.sh` library (the same one
  `update-task-status.sh --phase-check` uses) to count `### Phase N: ... [STATUS]` headings in
  the plan file it already receives as an argument. No plan-format.md change, no new CLI
  argument, and **no change to `lean-implementation-agent.md`'s invocation line** are needed.
  This is cheaper than the dispatch's own framing of (c) assumed.
- Option (a) (per-phase reachability) is rejected on its own merits: it requires a new
  per-goal-to-phase attribution the plan format does not carry today, imposing a new authoring
  obligation on every Lean plan, for a signal this repository's own precedent
  (`plan-compliance.md`'s Challenge-signature `--check`, kept **advisory only**) already treats
  as acceptable to not have at full strength.
- Option (b) (a third `end-state` polarity value) is rejected on its own merits: it is
  expressible in the existing field, but it discards the divergence signal for the *whole* plan,
  not just the end-state names, and requires every Lean plan author to additionally classify
  their Goals set by hand.
- The four tasks state.json still lists as `516`'s dependencies (493, 504, 515, 579) are **all
  now `implemented`/archived** in this repository -- not `not_started`/`researching`/in-flight as
  the dispatch description states. This is a stale-dependency finding the operator can act on
  directly (see Findings and Decisions).
- A citation detail in the dispatch description is also stale: the cited entry's recorded
  `class` is `tooling`/`severity` `minor`, not the `costly` the dispatch description states. See
  Findings.

## Context & Scope

This record owns only the phase-reachability-versus-divergence question for
`lean-plan-compliance-check.sh`'s must-exist polarity branch: whether a plan-end-state
deliverable, named in `- **Goals**:` but produced only by a later, not-yet-run phase, is
correctly reported `[PENDING]`/deferred rather than `[MISSING]`/failed. It explicitly does not
own the Goals-block harvest contract (#504's territory, already landed -- see Findings), the
Challenge block's precedence/snapshot rules (out of scope per the dispatch), or whether
`compliance_check: "failed"` should be promoted/demoted between blocking and advisory (a
different axis, already settled elsewhere for a sibling check -- see Findings).

## Findings

### Codebase Patterns

**The mechanism, verified against the live script** (`lean-plan-compliance-check.sh`, 524
lines). `goal_polarity` is resolved once (line 145) from a single `grep -oP` over the whole plan
file and branches three ways at lines 148-151/292-296/466-516: absent or non-`refutation` and
not an explicit skip-value -> MUST-EXIST (every harvested name must be present, line 492-503);
`refutation` -> every name must be ABSENT (line 466-481); any other explicit value -> `skipped`.
There is no fourth axis anywhere in the script for "goal exists but its introducing phase has
not run yet" -- the header comment's own admission (lines 22-27) concedes exactly this.

**The invocation site runs the check at the end of *every* implementation dispatch, not only at
the full plan's end**, despite `lean-implementation-agent.md` line 312 documenting intent as
"This verification happens at the END of implementation, after all phases are complete." The
Phase Checkpoint Protocol and per-dispatch "Final Verification Stage" (line 308) fire once per
dispatch turn that reaches a natural stopping point, which for a long plan is routinely a
mid-plan phase boundary, not the plan's actual last phase. This is the actual proximate cause of
the symptom, confirmed below against the originating repository's own records -- but it is
*already* consistent with gating the verdict purely on the plan file's own phase-heading
content (see Decisions): the agent's documented intent ("after all phases are complete") and the
recommended fix align, so no change to the invocation site is required to realize that intent
correctly.

**Plan-format.md already has a mechanically authoritative, phase-count-friendly structure to
hang this off of.** `### Phase N: {name} [STATUS]` (plan-format.md line 96, canonical shape
detailed at lines 297-318) is the one heading grammar three independent consumers already treat
as the authoritative phase-completion signal: `update-phase-status.sh`, `update-plan-status.sh`,
and -- most directly relevant here -- `update-task-status.sh`'s opt-in `--phase-check` backstop,
which "counts conforming headings across the whole plan to decide whether an implement postflight
transition may proceed" (plan-format.md line 301). Its implementation
(`update-task-status.sh` lines 811-934) sources
`agent-system/extensions/core/scripts/lib/phase-heading-patterns.sh` and exposes exactly the two
primitives this record needs for free: `PHASE_HEADING_TOTAL_ERE` / `PHASE_HEADING_DONE_ERE`
(count conforming headings, and those closed as `COMPLETED`/`COMPLETED WITH EXCLUSIONS`), plus
the mandatory ordering rule the library's own header states: a consumer deriving a count from a
`PHASE_HEADING_ERE`-filtered grep MUST call `has_nonconforming_phase_headings <file>` over the
whole file FIRST and take a named INCONCLUSIVE branch on a hit, never trust a partial match. This
library is deployed (`.claude/scripts/lib/phase-heading-patterns.sh`, confirmed present in
`.claude-extensions.json`'s `installed_files`) and has 25+ consumers across core scripts, agents,
and rules -- it is exactly the kind of already-tested, already-canonical dependency
`lean-plan-compliance-check.sh` already reaches for via its own resolution-ladder convention (see
next paragraph), not a new piece of machinery this record would be introducing.

**`lean-plan-compliance-check.sh` already has the resolution-ladder idiom this fix needs.** Its
existing `plan-file-scope-harvest.sh` resolution (lines 231-249: an env-var override, then a
same-directory sibling, then a deployed `.claude/scripts/...` rung, then a source-store
sibling-extension rung at `$pcc_self_dir/../../core/scripts/...`) is the exact pattern to mirror
for `phase-heading-patterns.sh` (source-store rung: `$pcc_self_dir/../../core/scripts/lib/...`).
No lean script currently `source`s a core library (checked via
`grep -rln "source.*core/scripts/lib" agent-system/extensions/lean/scripts/*.sh` -- no hits), so
this would be the first cross-extension *library* source in the lean extension, though the
*script*-invocation form (`plan-file-scope-harvest.sh`) is already cross-extension. The library
itself sets no `set -e`/`set -u`, so sourcing it is safe under the caller's own `set -uo
pipefail`.

**A directly relevant precedent already exists for demoting a similar check to advisory rather
than solving its false-positive class by format changes.** `plan-compliance.md`'s section on
`lean-challenge-snapshot.sh --check` (the signature-drift checker for pinned Challenge
statements) states: "Its verdict is retained as ADVISORY ONLY... A drift finding from `--check`
MUST NOT be treated as grounds to fail a task, set `verification_passed` false, or downgrade a
status on its own." That is a different axis (blocking vs. advisory) from this record's axis
(when the check even applies), but it establishes that this codebase already accepts "the check
contributes a weaker signal for part of a plan's life" as an honest, acceptable outcome for a
Lean compliance mechanism, rather than insisting every such check always run at full strength.

### External Resources

Not applicable -- this is a pure codebase-internal contract question with no external library or
API dependency; no web research was performed.

### Verification Against the Originating Repository (consumer-repo citation check)

The dispatch's citation names a task (`BimodalLogic:867`) that no longer exists under that
number in the live `~/Projects/BimodalLogic` repo -- it has since been archived (consistent with
this codebase's own vault-renumbering convention). The archived directory
(`specs/archive/867_formalize_gabbay_separation_ztime/`) was located and read directly:

- `issues.jsonl`'s `iss_1793993819916_UOHnrR` entry confirms the measured facts verbatim: the
  check failed identically against plan revisions `01` and `03` at "Phase 22.1 of 28", with the
  MISSING list exactly the seven names Phases 25-26 alone produce, and explicitly notes
  "`verification_passed` kept true because every actual gate (full build, sorry census, vacuous
  grep, axiom count, invariants, cycles) measured green" -- i.e. every *other* gate in that same
  dispatch was green; only this one check produced a false red.
- **Discrepancy found**: the dispatch description cites this entry's `class` as `costly`. The
  live record's actual fields are `"class":"tooling","severity":"minor"`. This is a carried-figure
  mismatch, not a confirmed fact -- it does not change the substance of the defect (confirmed
  independently above), but the planner should not cite "costly" as this entry's recorded
  severity/class without correction.
- The sibling entry `iss_1794212991824_ygVLJS` (dispatch 20) confirms the predicted resolution:
  once Phase 26 landed, "`lean-plan-compliance-check` now 'passed' with all seven contract names
  resolving" -- i.e. the check was never wrong about the *eventual* ground truth, only about
  *when* it was safe to assert it.
- `metrics.jsonl` confirms the proximate-cause mechanism above independently: dispatch 17's
  `phases_completed: 23, phases_total: 30` outcome `"completed"` landed with multiple phase
  commits (22.1 and 22.2) in one dispatch turn well short of the plan's full 28/30 phases,
  corroborating that the Final Verification Stage fires once per dispatch turn's own stopping
  point, not once at the literal end of the whole plan.

### Dependency and Territory Staleness

The dispatch description's Territory Edges section states `#504` is `not_started` and `#493` is
`researching` ("currently IN FLIGHT"). Both are stale. Direct read of this repository's own
`specs/state.json` and `specs/archive/*/.return-meta.json` shows:

| Task | Dispatch description says | Actual (`.return-meta.json` `status`) |
|------|---------------------------|----------------------------------------|
| #504 `lean_goals_block_harvest_contract` | `not_started` | `implemented` (archived) |
| #493 `plan_format_tier_justification_fixes` | `researching`, "IN FLIGHT" | `implemented` (archived) |
| #515 `rebase_bounded_wait_guidance_on_180s_ceiling` | (named only as "the predecessor... sharing lean-implementation-agent.md") | `implemented` (archived) |
| #579 `selector_aggregation_rule_in_plan_authoring` | (same) | `implemented` (`specs/579_*`, status `completed` in `state.json`) |

All four entries in `516`'s own `state.json` `dependencies` array (`[493, 504, 515, 579]`) are
therefore now resolved, not merely the one (#579) the dispatch description already flagged as
operator-liftable. `#504`'s harvest work (the Challenge-Statements-preferred harvest and the
leading-identifier-run narrowing) is visible, landed, in the script read above, confirming its
completion independently of the metadata file. `#493`'s and `#579`'s work (plan-format.md's tier
justification text and the planner-agent.md tier-bullet pointer, respectively) is disjoint from
the `## Goal Polarity` section this record touches -- read directly at plan-format.md lines
1224-1252 and found stable and current, with no in-flight edit risk. `#515`'s work is confirmed
to have touched `lean-implementation-agent.md` (via the bounded-build-waiter guidance
propagation its summary names across "9 files including lean/agents/lean-implementation-agent.md"),
and is also complete.

### `lean-challenge-snapshot.sh` (the "second reader") is not implicated

The dispatch's Verification section cautions that the Goals-block range/colon-optional widening
is shared, fragile territory between this script and `lean-challenge-snapshot.sh`'s
`extract_goal_names()`, and instructs finding that second reader before changing either. Direct
grep of `lean-challenge-snapshot.sh` for `Goal Polarity`/phase-related terms found no overlap
(three incidental hits, all unrelated: a comment about renamed bound variables, an unrelated
numbered-example label, and a Phase-3-fallback comment for an unrelated R1/R2 distinction). The
recommended fix below does not touch the Goals-block harvest, the colon-optional range, or any
token-shape rule -- it adds a gate purely around when the existing MUST-EXIST verdict is allowed
to run. The two-readers-must-not-drift caution is therefore not triggered by this change.

## Recommendations

**Adopt option (c), refined into a concrete, self-contained implementation** (not the dispatch's
more conservative framing, which assumed a format or invocation-site change might be needed):

1. In `lean-plan-compliance-check.sh`, resolve `agent-system/extensions/core/scripts/lib/phase-heading-patterns.sh`
   using the same four-rung resolution ladder already used for `plan-file-scope-harvest.sh`
   (env-var override -> same-directory sibling -> deployed `.claude/scripts/lib/...` rung ->
   source-store sibling-extension rung at `$pcc_self_dir/../../core/scripts/lib/...`).
   Unresolvable -> fail-soft, exactly like the existing harvester ladder: proceed with today's
   unconditional MUST-EXIST behaviour (never a hard script failure, never a silent behaviour
   change for a deploy that lacks the library).
2. When resolved, `source` it (it defines no strict-mode directives, so this is safe under the
   caller's `set -uo pipefail`), then, under must-exist polarity only (never under `refutation`
   -- mirroring Decision D6's existing roots-only carve-out for refutation, since a refutation
   plan's success is already verifiable at any point in its execution, not gated on completion):
   - Call `has_nonconforming_phase_headings "$plan_file"` FIRST, per the library's own mandatory
     ordering rule. A hit -> inconclusive -> proceed unconditionally (today's behaviour).
   - Otherwise count `PHASE_HEADING_TOTAL_ERE` and `PHASE_HEADING_DONE_ERE` matches in
     `$plan_file`. Zero total (no conforming phase headings at all -- every pre-R-whatever
     legacy plan, or a plan not yet decomposed into phases) -> inconclusive -> proceed
     unconditionally. This is the same "no data, pass through" convention
     `update-task-status.sh`'s own phase-check already applies, so a plan with no phase headings
     keeps its exact current verdict, exactly as the existing `Goal Polarity` field's own
     "absent -> unaffected" guarantee already promises for a different axis.
   - `DONE < TOTAL` (conclusive, and the plan is not yet complete) -> emit
     `COMPLIANCE_CHECK: skipped (plan not yet complete: ${DONE}/${TOTAL} phases closed; an
     end-state deliverable cannot be judged missing before the phase that produces it has run)`
     and exit 0 -- never run the MUST-EXIST per-name loop or the `replacement_targets` integrity
     sweep in this case (deferring the sweep changes nothing observable: it already silently
     no-ops today against a declaration that does not yet exist).
   - `DONE == TOTAL` (conclusive, plan complete) -> run the existing MUST-EXIST loop and
     integrity sweep exactly as today, unchanged.
3. Document this as a new, explicitly named paragraph in the script's own header comment block,
   following the existing style (see `GOAL POLARITY`, `RESERVED-KEYWORD DENYLIST`, etc.
   paragraphs) -- e.g. `PLAN-COMPLETION GATING (must-exist polarity only)` -- so a future reader
   does not mistake it for original extraction behaviour, consistent with every other deliberate
   change already documented there.
4. No change to `plan-format.md`, no new plan-level metadata field, and no change to
   `lean-implementation-agent.md`'s invocation line (`bash .claude/scripts/lean-plan-compliance-check.sh
   "$plan_file" "${lean_roots[@]}"` at line 380) -- the gate is entirely internal to the script,
   driven by information already present in the one argument it already receives.

**Why not (a).** Per-phase reachability is the only option that distinguishes "pending" from
"genuinely diverged" at every point in a plan's life, which is real signal (a)'s verdict
retains. But it requires inventing a per-goal-to-introducing-phase attribution plan-format.md
does not have today, which is a new authoring obligation on every Lean plan -- a cost this
record's own citation evidence does not show paid for elsewhere. Rejected on that cost, not on
feasibility.

**Why not (b).** Expressible in the existing field with a one-line addition
(`- **Goal Polarity**: end-state`), and genuinely cheaper to implement than (c) in isolation.
Rejected because it is a strictly weaker signal than (c): a plan author who declares `end-state`
loses the divergence check for the *entire* plan from the moment the field is set, for its whole
remaining life, not just until the goals' own phases land -- whereas (c) recovers full-strength
MUST-EXIST enforcement automatically, with no further authoring action, the instant the plan's
own phase headings say it is done. (c) subsumes the benefit (b) offers without (b)'s downside,
using information the plan file already carries.

**The "skipped honest-abstention" precedent favors (c) over both.** The script's own
non-refutation-polarity branch already chooses `skipped` over a wrong verdict when the declared
polarity cannot be expressed. (c) extends that same honesty to a second case the field cannot
express (timing, not polarity) using the identical "I cannot responsibly judge this yet" response
-- a `skipped` is never silently a `passed`.

**"Strip the end-state names out of the Goals block" is explicitly not adopted** -- the full
harvested name set is preserved and will still be checked, unconditionally, once the plan
completes; nothing is removed from the Goals block or from what gets checked.

## Decisions

- **Decision**: adopt option (c) (gate the MUST-EXIST verdict on plan completion), implemented
  via sourcing `phase-heading-patterns.sh` entirely inside `lean-plan-compliance-check.sh`, per
  the Recommendations section above. Options (a) and (b) are rejected on the merits stated there.
- **Decision**: this record does **not** need to touch `lean-implementation-agent.md` (the
  check's invocation site) or `plan-format.md`. The operator-liftable dependency edge the
  dispatch already flagged as conditional on this finding ("if research confirms this record does
  not need to touch that agent file at all") is confirmed liftable.
- **Decision**: the minimum verification bar is at least three fixtures, not the dispatch's
  stated two, because the `DONE == 0` inconclusive-fallback path is itself a distinct regression
  risk (an existing legacy plan with no phase headings must keep its current verdict unchanged):
  (1) a multi-phase plan with end-state deliverables, some phases `[NOT STARTED]`/`[IN PROGRESS]`,
  evaluated before completion -> `skipped`, not `failed`; (2) a companion plan with every phase
  heading `[COMPLETED]` (or `[COMPLETED WITH EXCLUSIONS]`) but a named goal still absent ->
  still `failed` (the regression case proving this is gating, not disabling); (3) a plan with no
  conforming phase headings at all, goals present and satisfied -> unchanged `passed` behaviour
  (inconclusive fallback, never a new skip). A fourth fixture covering a non-conforming heading
  (mirroring `update-task-status.sh`'s own D3 test coverage) is recommended but not the hard
  minimum, since the library's own existing test suite (`test-phase-heading-patterns.sh`) already
  covers that primitive in isolation.
- **Decision**: the stale dependency/territory claims found in Findings (all four of #493, #504,
  #515, #579 are `implemented`, not the mixed not-started/in-flight/unspecified states the
  dispatch description carries) should be corrected at the planning stage rather than carried
  forward; the operator can lift all four dependency edges on task 516 via
  `update-task-status.sh --depends-on-remove`, not only the one (#579) the dispatch description
  itself already flagged as conditionally liftable.

## Risks & Mitigations

- **Risk**: a plan author marks a phase `[COMPLETED]` prematurely (before its deliverables are
  actually present), which would make the new gate open the MUST-EXIST check too early and
  reproduce a (now legitimate) false-positive race against the same phase's own commit. --
  **Mitigation**: this risk already exists identically for every other consumer of
  `PHASE_HEADING_DONE_ERE` (`update-task-status.sh`'s own postflight gate), so it is not a new
  failure mode this change introduces; the phase-heading contract is the one authoritative
  completion signal this codebase already trusts elsewhere for exactly this judgment.
- **Risk**: sourcing a core-extension library from inside a lean-extension script is a new
  cross-extension dependency shape (script-invocation cross-extension calls already exist; a
  `source`-based one does not yet). -- **Mitigation**: the library defines no strict-mode
  directives and no side effects at source time (pure function/variable definitions), and the
  fail-soft resolution ladder (mirroring the existing harvester ladder) means an unresolvable
  library degrades to today's unconditional behaviour rather than a hard failure -- no new crash
  surface.
- **Risk**: deferring the `replacement_targets` integrity sweep until plan completion could, in
  theory, let a mid-plan dispatch publish a weakened delegate without being caught until the
  plan's end. -- **Mitigation**: the sweep already cannot fire meaningfully before the new
  declaration exists (`find_decl_files "$new_name"` returns empty, so the loop body never
  executes) -- today's behaviour already defers this check's *actual effect* to whenever the new
  declaration is created, regardless of plan-completion phrasing; this change only makes that
  existing deferral explicit and intentional rather than incidental.

## Context Extension Recommendations

- **Topic**: cross-extension library sourcing conventions.
- **Gap**: no existing guide documents the `source`-based (as opposed to subshell-invocation)
  cross-extension dependency pattern this record's recommendation would introduce as a first
  instance in the lean extension. `extension-development.md` documents manifest-level
  `dependencies` declarations but not this script-level sourcing-ladder convention.
- **Recommendation**: once this record's implementation lands, consider adding a short pattern
  note (e.g. under `context/guides/extension-development.md` or a new
  `context/patterns/cross-extension-library-sourcing.md`) documenting the four-rung resolution
  ladder convention (env override, same-dir sibling, deployed `.claude/scripts/...` rung,
  source-store sibling-extension rung) as the canonical shape for both script-invocation and
  library-sourcing cross-extension dependencies, since `lean-plan-compliance-check.sh` will then
  contain two independent instances of the same ladder shape with no named convention tying them
  together.

## Appendix

### Search queries / commands used

- `bash .claude/scripts/orchestrate-check-dispatch-fresh.sh ... 22 516` (freshness precheck)
- `python3 -c "... json.load('.claude-extensions.json') ..."` (resolved `source_dir` for `lean`
  and `core` extensions)
- `find agent-system/extensions/lean -iname "*lean-plan-compliance-check*"`
- Full read of `lean-plan-compliance-check.sh` (524 lines)
- `grep -n "Goal Polarity\|end-state" agent-system/extensions/core/context/formats/plan-format.md`
  and read of lines 1190-1280 (Zero Lean Goals, Goal Polarity sections)
- `find agent-system/extensions/lean -iname "*challenge-snapshot*"`;
  `grep -n "lean-plan-compliance-check\|Goal Polarity" agent-system/extensions/lean/agents/lean-implementation-agent.md`
- Read of `lean-implementation-agent.md` lines 296-420 (Final Verification Stage, Steps 0-6) and
  716-755 (Context Management / Handoff Protocol)
- `ls -d ~/Projects/BimodalLogic`; `find ~/Projects/BimodalLogic -name issues.jsonl`;
  `grep -rl "iss_1793993819916_UOHnrR\|gabbay_separation_ztime\|sepZ_sepClauses" ~/Projects/BimodalLogic`
- `jq -c 'select(.entry_id=="iss_1793993819916_UOHnrR")' issues.jsonl` and read of
  `handoffs/phase-22.1-handoff-20261106T193746Z.md`, `grep -i compliance issues.jsonl`,
  `jq -c 'select(.dispatch_seq==17)' metrics.jsonl` (all in the archived BimodalLogic task dir)
- `python3 -c "... json.load('specs/state.json') ..."` (this repo's own dependency list for 516)
- `cat specs/archive/{504,493,385,360,515}_*/.return-meta.json | jq -r .status`
- Read of `agent-system/extensions/core/scripts/lib/phase-heading-patterns.sh` (full file) and
  `update-task-status.sh` lines 811-934 (phase-check backstop)
- `grep -rln "source.*core/scripts/lib" agent-system/extensions/lean/scripts/*.sh` (no hits --
  confirms no prior cross-extension library-sourcing precedent in the lean extension)
- `grep -n "Goal Polarity\|Phase \|phase" agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh`
  (confirms no overlap with the "second reader" caution)
- `grep -oP '# Case C[0-9]+' tests/test-lean-plan-compliance-check.sh | sort -V -u` (next free
  case numbers for the planner: C29 onward)

### References

- `agent-system/extensions/lean/scripts/lean-plan-compliance-check.sh`
- `agent-system/extensions/lean/scripts/tests/test-lean-plan-compliance-check.sh`
- `agent-system/extensions/lean/agents/lean-implementation-agent.md`
- `agent-system/extensions/lean/rules/plan-compliance.md`
- `agent-system/extensions/core/context/formats/plan-format.md`
- `agent-system/extensions/core/scripts/lib/phase-heading-patterns.sh`
- `agent-system/extensions/core/scripts/update-task-status.sh`
- `~/Projects/BimodalLogic/specs/archive/867_formalize_gabbay_separation_ztime/issues.jsonl`
  (external repo, read-only, for citation verification only)
