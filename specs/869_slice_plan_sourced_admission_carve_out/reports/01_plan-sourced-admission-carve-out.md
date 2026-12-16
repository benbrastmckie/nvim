# Research Report: Task #869

**Task**: slice_plan_sourced_admission_carve_out - Cut a validated slice plan without the milestone verdict it does not depend on
**Started**: 2026-12-16T21:11:53Z
**Completed**: 2026-12-16T22:40:00Z
**Effort**: medium (one command file, one test file, one redeploy)
**Dependencies**: 856 (serialization, completed), 861 (shared-territory precondition, completed)
**Sources/Inputs**: Codebase read of `agent-system/extensions/git/commands/slice.md`,
`agent-system/extensions/git/scripts/slice-series.sh`,
`agent-system/extensions/git/scripts/tests/test-slice-series.sh`,
`agent-system/extensions/core/scripts/lib/batch-admission-lib.sh`,
`agent-system/extensions/core/context/standards/repo-level-declarations.md`; repo-wide grep for
cross-references to `slice.md`'s step numbers.
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The defect is confirmed exactly as described, against the current source store
  (`agent-system/extensions/git/commands/slice.md`, 1378 lines): STEP 2's "Otherwise" branch
  (lines 306-311) STOPs on `admission_verdict == "refuse"` before STEP 4's plan lookup (lines
  445-461) is ever reached, so a validated, hand-authored plan is structurally unreachable
  whenever the resolved milestone (or goal) is immature.
- Both facts needed for the carve-out (the live-diff-resolved **target** and the current
  **work_ref**) are already available at the exact point the STOP fires — STEP 2's "Otherwise"
  branch runs only after a fresh target has been chosen. This makes it possible to perform the
  plan match *at the gate itself*, no earlier.
- **Recommend Shape 2** (SCOPE item 1's second option: keep step order unchanged, make the
  bind conditional): shape 1 (reordering STEP 4 ahead of STEP 2) would force renumbering steps
  that are cited by literal string (`STEP 4a`) inside `batch-admission-lib.sh`'s printed remedy
  text and inside a `test-orchestrate-build-dispatch.sh` fixture, plus prose citations in
  `context/standards/repo-level-declarations.md` and `slice-gate-forecast.sh`'s own contract
  comment. Shape 2 confines the new logic to one branch already singled out by cross-reference
  elsewhere in the file (STEP 2's in-flight-series detection already says "mirroring... STEP 2's
  own... detection" when STEP 4 wants to reuse logic) — this file's own idiom is to point at an
  earlier description rather than duplicate it, and shape 2 follows that idiom.
- **Recommend refusing the carve-out on the goal-grain path.** The plan-document schema
  (`series_id`, `target`, `work_ref`, `bar`, `not_landing`, `slices`) carries no grain concept at
  all — a plan cannot declare itself "for this goal" vs "for this milestone." A goal token in the
  free-text description is an explicit, grain-specific operator request; silently satisfying it
  with a milestone-agnostic plan document would substitute the operator's intent rather than
  honor it. The carve-out should therefore require `slice_grain == "milestone"` as a precondition
  alongside the two facts SCOPE item 2 already names.
- A concrete three-way outcome for the new gate check is derivable from the SCOPE text and from
  STEP 4's existing plan-source handling, and is detailed in Findings and Decisions below:
  zero matches -> unchanged refusal; exactly one match passing `check` -> carve-out, printing
  both facts; exactly one match failing `check` -> the existing staleness refusal/remedy fires
  (not the plain admission refusal); more than one match -> the existing "refuse by name" message
  fires. One open question for the plan phase is called out explicitly: whether a failing-check
  single match should print the admission context alongside the staleness remedy, or the
  staleness remedy alone (matching STEP 4's unchanged text exactly).
- Test-suite precedent for a *static* (non-behavioral) assertion of step-ordering and
  conditionality already exists in `test-slice-series.sh` (assertions 11-15, added by the
  declared-dependency task), anchored on `grep -n` line numbers for named headings/phrases and
  `awk`-bounded step bodies. The new boundary should follow the same idiom.

## Context & Scope

This is a research round for a `meta` task whose own description is already a near-complete
specification (evidence chain, scope items, explicit non-scope, DONE WHEN). The research
objective was therefore not to establish whether the defect exists (the description already
demonstrates it with line-level citations against the live sf1-engine measurement) but to:

1. Verify the defect against *this* repository's source store (the actual edit target), since
   the description's evidence was measured in a different, consuming repository.
2. Resolve the one open design choice SCOPE item 1 explicitly defers ("weigh them on their own
   merits") — which of the two step-order shapes to implement — using concrete evidence of each
   shape's blast radius.
3. Resolve SCOPE item 4's goal-grain disposition with a concrete recommendation and its
   rationale, grounded in the plan-document schema.
4. Identify the exact code locations (line ranges) the implementation plan will edit, and the
   test-suite idiom/precedent it should follow for SCOPE item 8.

Dependencies 856 and 861 are both `completed` in `specs/state.json`; task 861
(`scope_milestone_gate_to_fresh_cut_path`) is the one whose own change this task reads and relies
on (the `admission_verdict`/`admission_message` deferral and the STEP 2 "Otherwise" STOP site)
-- confirmed present and matching the description's evidence chain exactly.

## Findings

### Codebase Patterns

**Current STEP 1 (resolution).** `agent-system/extensions/git/commands/slice.md:76-234`.
`plan_dir` is resolved once, early, at line 91 (`batch_admission_slice_plan_dir .`), and printed
at line 231 regardless of which grain or verdict follows. Two grains share one gate variable:

- Goal-grain refuse sets `admission_verdict="refuse"` and `admission_message` at lines 150-164,
  then **falls through** into the shared work-ref/remote resolution (line 163's own "IMMEDIATELY
  CONTINUE... skipping the milestone-grain bullets").
- Milestone-grain refuse sets the same two variables at lines 179-197, with the same
  fall-through.
- `slice_grain` is recorded as `"goal"` (line 166) or `"milestone"` (line 170) in each branch —
  available for the rest of the command's execution, including STEP 2.

**Current STEP 2 STOP site (the bind).** Lines 238-311. Item 1 (lines 243-256) detects an
in-flight series for the work ref; immediately after, if `admission_verdict == "refuse"` **and**
no in-flight series was found, it prints `$admission_message` and STOPs (line 251-256) — this is
the "continue path is never gated" half task 861 already built. The remaining candidate-set
construction (remote default branch, PR bases, free entry; lines 257-268), the AskUserQuestion
prompt (lines 284-300), and the **second** bind site both exist further down: lines 305-311,
inside the "Otherwise" branch (reached only when a *fresh* target was chosen rather than
"continue"). **This second site is where the target has just been resolved** — by the time line
306-311 executes, both `work_ref` (set earlier in STEP 1, line 203) and the just-chosen target
are concrete values. This is the earliest point in the whole command where a (work_ref, target)
pair is known **and** an admission refusal is pending.

**Current STEP 4 plan lookup.** Lines 445-461. Three outcomes already specified: zero matches
(fall through to milestone/goal-derived drafting), exactly one match (use it verbatim, skip the
drafting paragraph, "A hand-authored plan whose slices are not one-per-milestone is admissible
here whenever `check` passes"), more than one match (refuse by name, naming every matching path,
STOP, "silently picking one is the exact failure mode this plan exists to close"). The staleness
handling for a plan-sourced match that fails `check` is specified separately at lines 599-612:
without `--plan` on the invocation, print `check`'s refusal verbatim plus "Stale plan: re-run
`/slice --plan` to update it before continuing." and STOP; with `--plan`, enter the same
adjust-bar/revise/approve/cancel loop STEP 4's unmatched-proposal branch already offers.

**The plan-document schema carries no grain field.** Confirmed by `base_doc()` in
`test-slice-series.sh:114-120` and every other fixture in that file: a series/plan document is
`{series_id, target: {remote, branch, commit}, work_ref: {name, commit}, bar, not_landing,
slices: [...]}`. There is no `slice_grain`, no `milestone_id`, no `goal_id` anywhere in the
schema. A plan is purely a (work_ref, target) -> slices mapping; it has no way to declare "I am
the drafting source for milestone X" or "for goal Y." This is a structural fact, not an oversight
to fix — `milestone_maturity_member_file_scope` and `goal_maturity_member_groups` are STEP 4's
own *drafting* inputs when no plan exists, never something a plan document references back to.

**Blast radius of renumbering (shape 1).** A repo-wide grep for literal `STEP 1`/`STEP 2`/`STEP
4` citations tied to `slice.md`, outside the command file and its own test suite, found:
- `agent-system/extensions/core/scripts/lib/batch-admission-lib.sh:463` — a **printed remedy
  string**, `/slice --plan (STEP 4a)`, emitted into the dirty-tree-warning `layer2_writer` field
  at runtime. This is not documentation; it is live output text.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh:2609` — a test
  fixture literal embedding that same `/slice --plan (STEP 4a)` string inside a JSON blob,
  asserted against.
- `agent-system/extensions/git/scripts/slice-gate-forecast.sh:5,39` — its own header comment
  cites "STEP 5's" and "commands/slice.md STEP 3's coarser" framing as part of that script's
  documented contract with the command.
- `agent-system/extensions/core/context/standards/repo-level-declarations.md:442,491,571,770-775`
  — five separate prose citations of `commands/slice.md`'s STEP 1 and STEP 4 describing the
  architecture (candidate resolution happens at STEP 1, per-milestone/per-goal drafting at STEP
  4) as a documented fact other context readers rely on.
- Dozens of `specs/archive/**` and `specs/**` artifacts (reports, plans, summaries, handoffs)
  cite specific step numbers from the time they were written; these are historical records, not
  live contracts, but they illustrate how deeply the step numbering is treated as stable
  vocabulary across this task family's own history.

Shape 1 (moving STEP 4's plan lookup logically ahead of STEP 2's bind) is not merely "cite the
same step out of its numeric position" — SCOPE item 1 itself frames it as a step-order change in
"a command whose steps are cited by number throughout its own text and by the gate-forecast
script's contract," which this grep confirms literally, including one live runtime string that
would need to change in lockstep with any renumbering.

### Precedent for the recommended shape's test style

`test-slice-series.sh:2454-2520` (assertions 11-15, installed by task 861) is the direct
precedent for how this record's own boundary should be tested. The pattern used there:
- Locate heading line numbers via `grep -n '^### STEP N: '`.
- Slice the file body between two heading line numbers with `sed -n`.
- Assert presence/absence of exact phrases within that bounded body (`grep -c` for an exact
  count, `grep -q` for presence).
- Assert *relative line-number ordering* between two named anchors (assertion 13: the new
  gate-STOP site's line number is asserted `-lt` the `"If continue..."` arm's line number) —
  this is the existing idiom for "ordering, not just behavior," which SCOPE item 8 explicitly
  asks the new tests to use ("Assert the ordering or conditionality property statically where the
  existing suite's style allows, not only behaviourally").

This confirms a concrete, reusable template for SCOPE item 8's two static assertions:
1. A line-number-ordering assertion showing the plan-lookup-for-the-gate logic sits inside (or
   immediately guards) the same "Otherwise" branch bind site, strictly above any point where the
   STOP's text is unconditionally reached.
2. A phrase-presence assertion inside the bounded "Otherwise" branch body proving the carve-out
   text (both the non-silence printing from SCOPE item 6, and the `slice_grain == "milestone"`
   guard from SCOPE item 4) is present.

Behavioral coverage (SCOPE item 8's other half) is bounded by the fact that `slice.md` is a
Markdown-instruction file executed by an agent, not a bash script `test-slice-series.sh` can
invoke directly — the existing suite's "behavioral" tests are all against `slice-series.sh`
(the `check`/`build` subcommands), never against the `.md` command's own control flow. The two
genuinely testable behavioral facts here both live in `slice-series.sh check`'s own existing exit
codes (no new code needed): a plan document that passes `check` is the carve-out's second
required fact, and a plan document that fails `check` on a refusing code is the staleness case —
both are already covered by existing fixtures elsewhere in this test file. The new tests'
behavioral value is in asserting the schema-level facts (`check` pass/fail on a representative
plan document), not in simulating the agent's own step traversal, which stays a static/textual
assertion.

### Generated/Derived Companion Surfaces

None identified. `commands/slice.md` is deployed to `.claude/commands/slice.md` by the ordinary
`deploy-headless.sh` mirror (confirmed by `test-slice-series.sh:49-51`'s
`common_test_resolve_subject` deploy-tree-first resolution, which is the standard source-store ->
deploy-tree mirroring already covered by `rules/source-store-deploy-boundary.md`, not a
second, independently-maintained generated artifact). No other file is mechanically regenerated
from `commands/slice.md`'s content.

## Decisions

- **Shape (SCOPE item 1): the second shape is chosen** — step order in `commands/slice.md`
  stays unchanged; the admission bind becomes conditional on the plan lookup instead of moving
  STEP 4 ahead of STEP 2. Reason: the renumbering shape 1 implies has a confirmed blast radius
  outside the command file itself, including a literal runtime string
  (`batch-admission-lib.sh:463`'s `/slice --plan (STEP 4a)`) and a test fixture asserting that
  exact string (`test-orchestrate-build-dispatch.sh:2609`), plus prose contracts in
  `slice-gate-forecast.sh` and `repo-level-declarations.md`. Shape 2 touches none of these.
- **Goal-grain disposition (SCOPE item 4): refuse the carve-out when `slice_grain == "goal"`.**
  Reason: the plan-document schema (`series_id`, `target`, `work_ref`, `bar`, `not_landing`,
  `slices`) has no grain field at all, so a plan cannot declare which grain it was authored for;
  a free-text goal token is an explicit, grain-specific operator request that a grain-blind plan
  document should not be allowed to silently stand in for.
- **Where the new logic lives: STEP 2's "Otherwise" branch (lines 305-311), not a new step.**
  Reason: this is the earliest point where both facts the match needs (`work_ref`, the
  just-resolved `target`) are concrete values and an admission refusal is still pending — the
  target is not yet known at STEP 1's own refusal sites (lines 150-197).
- **Not decided here (left open for the plan phase)**: whether the staleness-refusal message
  (single matching-but-failing plan, admission verdict refuse) should also print the admission
  context, or print only the existing staleness text. See Recommendations item 2 and Risks &
  Mitigations.

## Recommendations

1. **Implement SCOPE item 1's second shape** (bind conditional, step order unchanged). Insert the
   plan lookup — using the same matching description STEP 4 already states (work_ref live
   `git rev-parse` comparison; `target.remote`/`target.branch` equality against the
   just-resolved target) — into STEP 2's "Otherwise" branch (lines 305-311), gated on
   `admission_verdict == "refuse"` **and** `slice_grain == "milestone"`. Word STEP 4's own
   plan-lookup paragraph to point back at this earlier description ("the same lookup already
   performed above, when admission_verdict was refuse; otherwise perform it now") rather than
   keep two independently-maintained copies of the matching rule — this mirrors the file's
   existing cross-reference idiom (e.g. STEP 4's own in-flight-series mirroring language at line
   448).
2. **Implement the three-way (really four-way) outcome** inside that gated check, composed from
   SCOPE item 2 and STEP 4's existing staleness text verbatim wherever possible:
   - Zero matches: fall through unchanged — print `$admission_message`, STOP, exactly as today.
   - Exactly one match, `check` passes: carve-out. Print `$admission_message` (the refusal that
     no longer stops the operator) **and** a line naming the plan path being cut instead (SCOPE
     item 6's non-silence requirement), then continue to STEP 2.5 exactly as the `ready` path
     does. STEP 4's own plan lookup re-runs later and finds the same single match, going straight
     to "Validate the candidate document" as it already does.
   - Exactly one match, `check` fails: print `check`'s own refusal verbatim plus the existing
     "Stale plan: re-run `/slice --plan`..." remedy line, then STOP — the same text STEP 4 already
     prints on this case (lines 602-606), relocated to fire here instead of (never in addition
     to) falling through to STEP 4. **Open question for the plan phase** (flagged rather than
     decided here): should the admission refusal text also be shown alongside the staleness
     remedy in this specific combination (refuse-verdict + stale-match), so the operator sees
     both facts even though the carve-out did not fire? Arguments both ways are in Risks &
     Mitigations below; recommend deciding this explicitly in the plan rather than leaving it
     implicit.
   - More than one match: refuse by name, naming every matching path, STOP — the same text STEP
     4 already prints on this case (lines 459-461), relocated here.
3. **Decide SCOPE item 4 by refusing the goal-grain carve-out.** Gate the new lookup on
   `slice_grain == "milestone"` explicitly; when `slice_grain == "goal"`, the existing unconditional
   STOP at lines 306-311 fires exactly as it does today, with no plan lookup attempted at all.
   State the reason in `commands/slice.md` itself (SCOPE item 7 already requires a residual
   statement; this is a second, related but distinct statement — the goal case is a refusal by
   *design*, not a gap): a free-text goal token is an explicit, grain-specific request the
   operator typed, and the plan schema has no field that could confirm a given plan was actually
   authored *for* that goal rather than merely matching its (work_ref, target) pair by
   coincidence.
4. **State the residual (SCOPE item 7)** immediately after the carve-out's own text, naming
   explicitly that a plan-sourced cut can now proceed while the milestone's members are still
   non-terminal, and that the milestone layer (`roadmap_milestones[].progress.status`) and what
   has actually landed on the branch can therefore disagree until the members catch up — this is
   the intended effect of the operator's own ruling (SCOPE's own framing), not a defect.
5. **Tests**: add the two static assertions described in Findings (ordering + phrase-presence,
   following the `test-slice-series.sh:2454-2520` precedent exactly), plus:
   - A static assertion that the new gate's guard text names `slice_grain == "milestone"`
     explicitly (regression guard for the goal-grain refusal decision).
   - A static or lightweight-behavioral assertion (reusing `check` against a representative
     passing and a representative failing plan document, the same `base_doc`/`install_durable_doc`
     fixture helpers already in the file) proving the two schema-level facts the carve-out
     depends on are independently testable without any new `slice-series.sh` code.
   - A regression assertion that the existing admission refusal (no matching plan at all) still
     prints the unchanged headline/per-member-report/route-line triple — reusing whatever fixture
     the dependency task's own tests already use for that assertion, since SCOPE item 3 asks this
     to be "demonstrated rather than asserted."
6. Leave `milestone_maturity_evaluate`, `goal_maturity_evaluate`, and
   `milestone-maturity-lib.sh` untouched, per the description's own explicit non-scope — this
   research found nothing that would require touching them; the fix is entirely in the caller
   (`commands/slice.md`).
7. After the doc and test edits land, run `verify-deploy.sh` in the source store following a
   redeploy via `deploy-headless.sh`, per the description's own DONE WHEN — this is a terminal,
   ordering-sensitive step (must run after both other edits), supporting a `phased_plan` shape
   for the implementation round.

## Risks & Mitigations

- **Risk**: duplicating the plan-match description between STEP 2 and STEP 4 drifts out of sync
  over time (one site updated, the other not). **Mitigation**: word STEP 4's paragraph as a
  pointer back to STEP 2's description (per Recommendation 1) rather than a second independent
  prose copy — this file already uses that idiom elsewhere.
- **Risk**: the stale-single-match combination (admission refuse + one matching plan that fails
  `check`) could show a confusing double message, or conversely an operator could read a
  staleness-only message and wrongly conclude that re-running `--plan` alone clears the whole
  refusal, when the milestone is still immature too. **Mitigation**: not resolved here by design
  (flagged as an open question in Recommendation 2) — whichever text is chosen, it should state
  explicitly that re-running `--plan` only refreshes the plan's own validity, and that the
  carve-out additionally requires `check` to pass before the admission refusal stops binding.
- **Risk**: a future reader renumbers or reorders `commands/slice.md`'s steps for an unrelated
  reason and does not realize `batch-admission-lib.sh:463`'s printed string needs to move with
  it. **Mitigation**: out of this task's scope to fix generally, but worth noting in the
  implementation plan as a "do not touch" boundary — this task's own chosen shape (2) avoids
  triggering this risk at all, which is itself evidence for choosing shape 2 over shape 1.
- **Risk**: SCOPE item 5 ("no new bypass anywhere else") could be violated accidentally if the
  new gate check is implemented as a broad "if plan_dir has any file, skip admission" shortcut
  rather than the precise (work_ref, target, `slice_grain`, `check`-passing) conjunction.
  **Mitigation**: the implementation plan should explicitly enumerate the four-way outcome from
  Recommendation 2, and the non-ancestor/no-remote/locked-paths refusals (SCOPE item 5's own
  named invariants) are structurally unreachable from this change since they fire at points in
  STEP 1/STEP 2 that run before (non-ancestor, no-remote) or entirely outside (locked-paths,
  which is `slice-series.sh`'s own `check`/`build`-time predicate) the new gate.

## Context Extension Recommendations

None. The existing pointers (`rules/source-store-deploy-boundary.md`,
`context/standards/repo-level-declarations.md`'s "slice_plan_dir Declaration" section, and
`test-slice-series.sh`'s own static-assertion idiom) already cover everything this task's
implementation will need; no new context file is warranted for a change confined to one command
file and its existing test suite.

## Appendix

- Search queries / commands used:
  - `grep -n "admission_verdict\|admission_message\|STEP 1\|STEP 2\|STEP 3\|STEP 4\|milestone_maturity_candidate\|goal_maturity_evaluate\|plan_dir\|slice_plan_dir" agent-system/extensions/git/commands/slice.md`
  - `grep -n "Hand-authored and declared plans\|^## Decisions\|Decision D[0-9]" agent-system/extensions/git/commands/slice.md`
  - `grep -rln "slice\.md.*STEP\|STEP [0-9].*slice\.md" agent-system/ specs/`
  - `grep -n "STEP [0-9]" agent-system/extensions/git/scripts/slice-gate-forecast.sh agent-system/extensions/core/scripts/lib/batch-admission-lib.sh agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh agent-system/extensions/core/context/standards/repo-level-declarations.md`
  - `grep -n "admission_verdict\|admission_message\|in-flight series\|STOP STEP 1 deferred\|fresh cut\|fresh-cut" agent-system/extensions/git/scripts/tests/test-slice-series.sh`
  - `jq` queries against `specs/state.json` confirming tasks 856 and 861 are `completed`.
- References: `agent-system/extensions/git/commands/slice.md:1-1378`,
  `agent-system/extensions/git/scripts/tests/test-slice-series.sh:114-120,2454-2520`,
  `agent-system/extensions/core/scripts/lib/batch-admission-lib.sh:36-70,463`,
  `agent-system/extensions/core/context/standards/repo-level-declarations.md:442,491,571,770-775`.
