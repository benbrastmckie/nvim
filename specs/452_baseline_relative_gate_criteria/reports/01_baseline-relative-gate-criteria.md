# Research Report: Require a Verification Criterion Over a Repo-Wide Gate With Standing
Pre-Existing Findings to Be Baseline-Relative, Not Absolute

**Task**: 452 - Require a verification criterion over a repo-wide gate with standing
pre-existing findings to be baseline-relative, not absolute
**Started**: 2026-11-26
**Completed**: 2026-11-26
**Effort**: medium (one documentation-only plan-format.md section plus propagation; enforcement
likely stays advisory prose)
**Dependencies**: 328, 360, 385, 435, 446, 448, 451 -- all seven CONFIRMED implemented/archived
at research time (see Findings). No outstanding blocker before plan.
**Sources/Inputs**: Direct read of the source store
(`agent-system/extensions/core/context/formats/plan-format.md`,
`.../context/formats/report-format.md`, `.../agents/planner-agent.md`,
`.../scripts/check-task-references.sh`, `.../scripts/verify-deploy.sh`,
`.../scripts/lib/gate-registry-lib.sh`, `.../scripts/validate-artifact.sh`,
`agent-system/extensions/lean/rules/plan-compliance.md`), `specs/state.json`, git history
(`git log --all`), and the archived artifacts for tasks 328/358/360/385/435/446/447/448/451/459/495.
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- Task 452 is **fully unblocked**: all seven declared dependencies (328, 360, 385, 435, 446,
  448, 451) are implemented/archived. The task's own description names dependency "447" as the
  record that must land first and be pointed at; task-number 447 has since been reused
  (post-vault-reset) for an unrelated task, and the actual carried-figure-convention amendment
  work landed across tasks 358/360/435/495/459 instead -- the current, amended convention is
  read directly from the live `report-format.md` (Findings below), so no re-derivation is
  blocked on chasing a stale number.
- `plan-format.md`'s sibling rule (`### Naming a tool's entry point in verification criteria`,
  now at line 938, not line ~498) and the `## Verification Tiers` section (line 401) already
  carry every piece of surrounding vocabulary the new rule needs to sit next to, including a
  fully worked-out gate-subset-legitimacy taxonomy ("Batch-aware deferral" sub-cases (a)/(b)/(c))
  and the `__FULL_SWEEP__` honesty rule -- confirming the dispatch's own claim that this is an
  addition, not an amendment, and that no new scoping tooling is needed.
- `check-task-references.sh` already accepts an optional `PATH_SCOPE` argument and
  `verify-deploy.sh` already accepts `--only-gate N[,M,...]`, exactly as the dispatch's folded-in
  2026-11-04 paragraph states -- both re-confirmed live in this research pass, not merely
  carried from the prior record. These solve a **different** problem (narrowing a non-final
  phase's own in-phase check to its edit scope) than the one this task's new rule must solve
  (phrasing the criterion for a gate that MUST run at full repo scope, at the final phase or the
  orchestration batch-gate close, and is not green at HEAD).
- `scripts/lib/gate-registry-lib.sh` / `scripts/gate-registry.data` already carry a declared-but-
  unconsumed `input_corpus` field per gate -- a plausible future hook for a mechanical "is this
  gate repo-wide" check, but not wired for that purpose today. This supports ruling enforcement
  advisory-prose-only for now, matching the sibling entry-point rule's own posture.
- Recommended placement: a new `###` subsection immediately after
  `### Naming a tool's entry point in verification criteria` (plan-format.md line ~948, before
  `### Verification sweep independence`), propagated into `planner-agent.md`'s existing
  "8. Assign a Verification Tier per Phase" step (around line 216) as one or two new bullets that
  point at the new section rather than restating it.

## Context & Scope

This is a documentation-only (`meta`) task: add a new rule to `plan-format.md` governing how a
phase's verification criterion must be phrased when it invokes a gate whose scope exceeds the
phase's own edit scope (a repo-wide lint, a tree-wide grep, a multi-check aggregator) and that
gate is not green at the task's starting commit. The rule must state when it binds, what the
criterion must say, where the baseline comes from (and why dispatch-prose inheritance is
forbidden), the escape hatch for a gate that IS green or a deliberate in-scope cleanup, and rule
on mechanical enforcement. It must not restate the carried-figure/counts-are-hypotheses
conventions (point at them), must not weaken the full-tier invariant, and must preserve every
existing heading string in `plan-format.md`.

Four cited incident shapes (all CARRIED-UNVERIFIED from BimodalLogic's issue logs, not
re-measurable from this repository, exactly as the dispatch states):
- (a) a standing-count gate (`check-task-references.sh --quiet`, 198 pre-existing Boneyard hits)
- (b) a standing-count gate with a single pre-existing non-finding hit (vacuous-definition grep)
- (c) a multi-check aggregator (`check-module-invariants.sh`) where one sub-check has a
  pre-existing finding while the others are green -- requires per-check, not per-exit-code,
  phrasing
- (d) the inverse failure: a dispatch-prose-inherited baseline claim that was stale and wrong in
  the dangerous direction (dismissing what was actually a new, real failure)

## Findings

### Dependency graph is fully satisfied -- task is unblocked

`specs/state.json`'s live entry for project 452 lists `dependencies: [328, 360, 385, 435, 446,
448, 451]`. Checking each against `specs/archive/` and its `.return-meta.json`:

| Dep | Archive slug | `.return-meta.json` status |
|-----|---------------|------------------------------|
| 328 | `systematic_script_and_test_corpus_efficiency` | `implemented` |
| 360 | `validate_carried_unverified_names_a_source` | `implemented` |
| 385 | `lean4_plan_with_zero_lean_goals` | `implemented` |
| 435 | `reword_dead_lifecycle_command_prose_per_class` | `implemented` |
| 446 | `close_the_plan_to_file_scope_reconciliation_gap` | `implemented` |
| 448 | `contain_deliberate_break_source_mutations` | `implemented` |
| 451 | `snapshot_lean_challenge_at_plan_time` | `implemented` |

All seven are `implemented`. 451's own plan (`specs/archive/451_.../plans/01_challenge-snapshot-
observer-wiring.md`) confirms it touched `plan-format.md` but confined its edits to the
lean-gated `## Lean Challenge Statements` section (same disjoint-section pattern the dispatch
already recorded for task 385) -- there is no overlap with where this task's new section will
land.

### The "447" dependency is stale by vault renumbering, not by error

The dispatch text names dependency "447" as "the record that AMENDS the carried-figure
convention this rule must point at rather than fork," and says it "should land first." Task-
number 447 is **not** in 452's current `dependencies` array (correctly dropped), and `git log
--all` shows only two commits for "task 447" ever: `3d377ffb9 task 447 phase 1-4: upgrade todo
memory harvest pipeline` and `8395c2476 task 447: complete implementation` -- an unrelated task
that reused the number after a vault reset (`state-management.md`'s "vault operation (task
number reset)" mechanic; `report-format.md`'s own "Cross-Record Decision Citation" section
documents exactly this hazard: "A vault operation renumbers active records ... a number cited
today can denote an entirely different record after the next renumbering"). The real amendment
work landed, piecemeal, across:

- `73a7e96f3 task 358 phase 2: state the carried-figure discipline in report-format.md` (origin)
- `560e68f4d`/`058d6368e`/`dc58272cc`/`79cf65bad task 360 ...` (enumeration completeness,
  verification-independence rule, corpus-dependent-recommendation trigger, enforcement map)
- `65f636aa5 task 435 phase 4` (incidental touch to core/context/standards and formats)
- `f28f29f37 task 495 phase 2: establish the canonical contract in the format standards`
- `b01acdfeb task 459 phase 1: Name the Cross-Record Decision-Citation Convention`

None of these landed under number 447. This is recorded as a `minor` issue
(`stale-task-number-reference`) in this task's issue log rather than acted on further, because
the live convention is directly readable (next finding) -- no blocked re-derivation results.

### The current, amended Carried-Figure Discipline convention (report-format.md lines 79-288)

Already covers, in full: the six trigger-class shapes for a carried figure; the
`CARRIED-UNVERIFIED: {source}` mark and its advisory-only well-formedness check in
`validate-artifact.sh`; a distinct `CORPUS-UNVERIFIED` mark for a recommendation whose adoption
asserts a measurable corpus property; an "Enumeration completeness" obligation with a
`COVERAGE-UNVERIFIED` mark; **the verification-independence rule** ("a verification sweep MUST
NOT reuse the pattern family of the sweep it verifies ... stated here once, and `plan-format.md`
points to it rather than restating"); and an explicit "Placement record" paragraph stating this
section is the single authoritative home for both report and plan artifacts. `plan-format.md`'s
own `### Verification sweep independence` subsection (line 950) already points here by name.
This is the convention this task's new rule must point at, not fork -- confirmed directly, no
dependency on resolving the stale "447" reference.

### The sibling rule and its neighborhood (plan-format.md lines 938-957)

`### Naming a tool's entry point in verification criteria` (line 938) is exactly as the dispatch
describes: it mandates naming the repo's sanctioned entry point (never a bare binary) and
mandates checking exit status rather than relying only on a stdout diff ("a tool broken
identically on both sides of that diff makes 'no new findings' vacuously true"). Its own
**Enforcement level** line states plainly: "advisory prose only — there is no corresponding
`scripts/validate-artifact.sh` check today." Immediately following it, `### Verification sweep
independence` (line 950) is a short pointer-only subsection. This is the natural insertion point
for the new rule: after line 938's section, before (or after) line 950's, as a direct sibling.
Line numbers have moved substantially from the dispatch's "around line 498" citation (now ~938),
confirming the dispatch's own "re-derive before editing" warning was warranted.

### `## Verification Tiers` (plan-format.md lines 401-951) already solves the *scoping* half

This section is far larger and more developed than the dispatch's summary suggests. It already:

- Defines the `prose < local < interface < full` tier ladder and the final-phase/orchestration-
  batch-gate-close invariant ("tiering governs GRANULARITY ONLY ... The complete gate set is
  owed once per invocation, discharged before that invocation's tasks are done, deferred and
  never forgiven").
- Names `verify-touched.sh` as the one command "narrow" means for a non-final phase, and gives a
  three-way sub-case taxonomy for a non-final markdown-only phase's honest covering check:
  (a) every touched path under `specs/**` -> `validate-artifact.sh` / prose read-through, never
  `--only-gate`; (b) a source-store non-`specs/**` markdown edit -> `--only-gate 3,4 <repo_root>`
  with the source-store repo root as `TARGET` (never the bare `source_dir`, which lacks a
  deployed `.claude/` tree and makes gate0 exit 2); (c) a deploy-consumer-tree path with no
  mapped suite -> `--only-gate 4` only (naming gate 3 would hit the zero-check-under-filter
  condition, since doc-lint has nothing to check outside the source store).
- Explicitly separates "narrowing which checks run for cost reasons" from "evidence that the
  full run's doc-sync-pin obligations hold" -- a `--skip-slow` or `--only`/`--only-gate` pass is
  never read as equivalent to the full run for that phase's own purpose.

**This confirms the dispatch's own analysis precisely**: the existing machinery already answers
"how do I legitimately narrow which gates/paths run for a non-final phase's own edit scope," but
says nothing about "how do I phrase the pass/fail condition for a gate that MUST run at full
scope (the final phase, or the orchestration batch-gate close) when that gate is not green at
HEAD." Narrowing scope and phrasing a baseline-relative verdict are two different, non-
substitutable responses to two different situations -- narrowing is illegitimate at the point a
`full`-tier gate is owed in full, which is exactly where the four cited incidents occurred.

### `### Counts-are-hypotheses obligation` (plan-format.md lines 665-693) already distinguishes
the right axis

This section already draws the exact line the dispatch asks to preserve rather than fork: "Any
count, file list, or scope estimate asserted in a plan is a hypothesis requiring
implementation-time confirmation" (forward-looking) is explicitly contrasted with "Carried
figures are a different object from this obligation, and are at least as strict ... subject to
the Carried-Figure Discipline in `context/formats/report-format.md`." A standing pre-existing-
findings count (what this task's new rule needs) is a *third* object again: not a forward-
looking estimate, and not something carried from another record either -- it is a fact the
*plan itself measures once, at plan time, against the task's starting commit*, and then holds
fixed as a load-bearing comparison point for its own later verification criteria. The new rule
should name this distinction explicitly (closest analogue: a carried figure's "re-derive at
authoring time" obligation, but the thing being fixed is a comparison baseline the plan commits
to, not a quotation from another record) rather than forcing it into either existing box.

### The two already-existing scoping facilities (re-confirmed live, not carried)

- `check-task-references.sh`'s own usage header (lines 40-48) documents `[--quiet] PATH_SCOPE`
  exactly as the dispatch's folded-in paragraph states, including that a scope on-disk-but-
  gitignored prints a `[SKIP] ... gitignored (not scanned)` stderr line rather than passing
  silently.
- `verify-deploy.sh` accepts `--only-gate N[,M,...]` (confirmed at its "Gate selection" comment,
  line 263), and the "Verification Tiers" section's sub-cases (b)/(c) above already document the
  conditions under which a gate subset is legitimate and the zero-check-under-filter failure
  mode it must avoid.

Both are re-confirmed live and behave as the folded-in paragraph describes. As that paragraph
argues, the new rule must *name* these facilities for the scoping half of the problem (a non-
final phase narrowing its own in-phase check) rather than implying new tooling is needed -- but
must separately introduce the baseline-relative *wording* convention for the full-scope-gate
half, since nothing today supplies that wording.

### `validate-artifact.sh` structure and the enforcement-feasibility question

`validate-artifact.sh`'s existing advisory-only checks (the `CARRIED-UNVERIFIED`/
`CORPUS-UNVERIFIED`/`COVERAGE-UNVERIFIED` well-formedness check, ~line 209; the Files-to-modify
authoring-shape scan) are all syntactic/well-formedness checks on a fixed literal token or
heading presence -- none attempts semantic judgment about whether a given gate is "repo-wide" or
whether a plan's prose correctly characterizes HEAD's state. `scripts/lib/gate-registry-lib.sh`
and its sibling `scripts/gate-registry.data` (the declarative registry migrated gates 0+ read
from) already carry a per-gate `input_corpus` field, documented as "declarative only as of its
introduction -- loaded and queryable, but not yet resolved or consumed by any caller." This is
the one piece of existing machinery that could, in principle, let a future check distinguish a
repo-wide gate from a scoped one mechanically (by consulting each registered gate's
`input_corpus`), but it is not wired for that purpose today, and the registry does not cover
every verification-criterion-nameable tool (e.g. `check-task-references.sh` itself is invoked
directly by many plans' criteria, not only via a registered `verify-deploy.sh` gate id). Building
a mechanical "absolute criterion over a known repo-wide gate" check today would therefore mean
either hand-maintaining a second gate list (drift risk against `gate-registry.data`) or deferring
until `input_corpus` is consumed elsewhere first. Combined with the dispatch's own hard
constraint ("fail open and advisory-first... A false flag on a legitimate absolute criterion
would push planners toward vaguer criteria, which is worse than the defect being fixed"), this
supports ruling enforcement **advisory prose only, matching the sibling entry-point rule's own
posture** -- not a new `validate-artifact.sh` check in this pass.

### `planner-agent.md`'s existing Verification-Tier step is the correct propagation point

Step 8, "Assign a Verification Tier per Phase" (lines 216-233), already instructs the planner to
set `**Verification Tier**:`, apply the final-phase/uncertain-phase strictest-tier tie-break, and
(for a non-final phase) name a `**Tier Justification**:` pointing at `plan-format.md`'s
`## Verification Tiers` section for "the two narrowing mechanisms (`run-all.sh --only`,
`verify-deploy.sh --only-gate`)." This is the natural site for one or two new bullets instructing
the planner, when a phase's criterion names a gate not green at the starting commit, to phrase it
baseline-relative and point at the new plan-format.md section -- consistent with every other
bullet in this step, which names the authoritative section rather than restating its content.

### `lean/rules/plan-compliance.md` has no existing verification-criterion-phrasing content

This file (in 452's `file_scope`) governs plan-execution fidelity for `.lean` files (not
re-deriving decomposition mid-implementation) and the Lean Challenge Statements' Statement
Fidelity precedence rule. It currently contains nothing about verification-criterion phrasing or
baselines. Its inclusion in `file_scope` is consistent with case (c)'s aggregator shape
(`check-module-invariants.sh`, a Lean-specific multi-check gate) being a Lean-domain instance of
this task's general rule; whether it needs an edit at all, or only a pointer back to
`plan-format.md`'s new section (per the existing "point, don't fork" pattern this whole corpus
uses), is a plan-time decision, not a research-time one -- no existing content here to reconcile
against.

## Decisions

- **Treat the stale "447" dependency reference as resolved by direct re-derivation, not by
  chasing the renumbered successor.** The current `report-format.md` Carried-Figure Discipline
  section is read live in this report (Findings above); its content, not its authorship
  provenance under some other task number, is what the new rule must point at. No further
  action needed to "find task 447."
- **The new rule binds at the point a `full`-tier gate is owed in full (final phase / batch-gate
  close), not at the point of non-final-phase scoping.** The existing `--only-gate`/`PATH_SCOPE`
  narrowing mechanisms and the new baseline-relative wording convention are companions solving
  disjoint problems; the plan must state both without conflating them.
- **Enforcement recommendation: advisory prose only**, siblings with `### Naming a tool's entry
  point in verification criteria`. A mechanical check is deferred, not rejected outright --
  `gate-registry.data`'s unconsumed `input_corpus` field is named as the plausible future hook,
  should a later task choose to wire it.

## Recommendations

- Add a new `###`-level subsection to `plan-format.md` immediately after `### Naming a tool's
  entry point in verification criteria` (currently ending at line 948) and before
  `### Verification sweep independence` (currently starting at line 950) -- same heading depth
  and placement pattern as its sibling, preserving both existing heading strings verbatim. Title
  candidate: `### Baseline-relative criteria for a non-green repo-wide gate` (exact wording is a
  plan-time authoring decision; the dispatch's SCOPE section already specifies the required
  content: WHEN it binds, WHAT the criterion must say, WHERE the baseline comes from (recorded at
  plan time against the starting commit, never inherited as dispatch prose -- state case (d)'s
  asymmetry argument explicitly: a plan-time-measured baseline cannot decay silently, a
  dispatch-prose-inherited one decays in the dangerous direction), the escape hatch, and a
  statement that this governs *both* a standing-count gate (cases a/b) and a multi-check
  aggregator (case c, phrased per-check: "INV, C15 and C2 PASS; C16 baseline-unchanged" rather
  than by a single exit code).
- In the same new subsection, explicitly name `check-task-references.sh`'s `PATH_SCOPE` argument
  and `verify-deploy.sh --only-gate` as the existing facilities for the *companion*, non-final-
  phase scoping problem, cross-referencing `## Verification Tiers`' sub-case taxonomy (a)/(b)/(c)
  rather than restating it -- this discharges the dispatch's "name them rather than implying a
  tool gap" instruction in the rule's own text, not only in this report.
- Add one or two bullets to `planner-agent.md`'s step 8 ("Assign a Verification Tier per Phase",
  around line 216) instructing the planner to phrase a phase's criterion baseline-relative
  whenever it names a gate not green at the starting commit, pointing at the new plan-format.md
  subsection by name.
- For `lean/rules/plan-compliance.md`, add at most a short pointer sentence (if the plan
  determines one is warranted for the Lean-aggregator case) rather than a parallel statement of
  the rule -- consistent with every "point, don't fork" precedent already found in this corpus
  (plan-format.md -> report-format.md for carried figures and verification-independence).
- Rule on enforcement explicitly in the new subsection's own text (not only in this report):
  state **advisory prose only**, modeled on the sibling entry-point rule's own
  "**Enforcement level**: advisory prose only" line, and name `gate-registry.data`'s unconsumed
  `input_corpus` field as the reasoned-exclusion basis (a mechanical check would either hand-
  maintain a second, drift-prone gate list or need that field consumed first) -- matching this
  corpus's existing pattern of recording *why* a check is deferred, not leaving it unstated (see
  `report-format.md`'s own two reasoned-exclusion bullets under its Carried-Figure Discipline
  Enforcement level).
- Do not touch `scripts/validate-artifact.sh` or `scripts/tests/test-validate-artifact.sh` in
  this task's plan, since the enforcement ruling above is advisory-prose-only -- consistent with
  the dispatch's own territory-edge note that task 360 (also touching `validate-artifact.sh`) is
  "only relevant if this record adds a validate-artifact.sh check," which this recommendation
  does not.

## Risks & Mitigations

- **Risk**: a future reader could misread "baseline-relative" as license to let a gate quietly
  regress. **Mitigation**: the new subsection must restate (not merely cross-reference) the
  sibling entry-point rule's own warning in its immediate vicinity -- "no new findings" must mean
  the gate still runs at full scope with its exit status checked, never a stdout-diff-only
  comparison -- since the two rules sit side by side and a reader of one should not miss the
  other's constraint.
- **Risk**: conflating the baseline-relative wording convention (this task) with the `--only-
  gate`/`PATH_SCOPE` scoping mechanisms (already existing) in the authored text, implying either
  that scoping away from Boneyard is an acceptable substitute for full-scope running at the final
  phase, or that baseline tracking is needed even when simple scoping already suffices for a
  non-final phase. **Mitigation**: the plan should keep these as two clearly separated
  paragraphs/bullets in the new subsection, explicitly naming which phase-shape (final/batch-
  close vs. non-final-with-known-blast-radius) each answers.
- **Risk**: the four cited incidents are all CARRIED-UNVERIFIED from BimodalLogic's issue logs
  and not re-measurable from this repository. **Mitigation**: none needed beyond what the
  dispatch already states -- this report does not attempt to re-verify them, and the plan should
  continue citing them as carried-unverified rather than re-asserting them as locally confirmed.

## Context Extension Recommendations

- **Topic**: `plan-format.md`'s verification-criteria guidance has grown large enough (the
  `## Verification Tiers` section alone spans ~550 lines) that a future reader locating "how do I
  phrase a criterion against a non-green gate" has to read past a great deal of scoping-mechanism
  detail first. **Gap**: no index or short cross-reference table exists at the top of
  `## Verification Tiers` linking its subsections (tier ladder, final-phase invariant, batch-aware
  deferral, entry-point naming, baseline-relative phrasing once added, verification-sweep
  independence) by name. **Recommendation**: out of scope for this task (documentation-only
  addition, not a reorganization), but worth flagging for a future `meta` task if this section
  continues to grow.

## Appendix

Search queries / commands used:
- `jq -c '.active_projects[] | select(.project_number==452)' specs/state.json`
- `git log --all --pretty=format:'###%H %s' --name-only | awk '...'` (commits touching both
  `planner-agent.md` and `validate-artifact.sh`)
- `git log --oneline --all -- agent-system/extensions/core/context/formats/report-format.md`
- `git log --all --oneline | grep -iE "carried.figure|carried.unverified|rederiv"`
- `grep -n "^#\{1,4\} " agent-system/extensions/core/context/formats/plan-format.md`
- `grep -n "^#\{1,4\} " agent-system/extensions/core/context/formats/report-format.md`
- Direct reads: `plan-format.md` lines 401-1010 (Verification Tiers through Lean Challenge
  Statements), `report-format.md` lines 79-350 (Carried-Figure Discipline through Cross-Record
  Decision Citation), `planner-agent.md` lines 205-235, `check-task-references.sh` lines 1-70,
  `verify-deploy.sh` gate-comment greps, `scripts/lib/gate-registry-lib.sh` lines 1-60,
  `lean/rules/plan-compliance.md` full file, `validate-artifact.sh` lines 289-340.
- Dependency/archive cross-check: `find specs/archive -maxdepth 1 -type d -name "<N>_*"` and
  `jq -r '.status' <archive>/.return-meta.json` for N in {328, 360, 385, 435, 446, 447, 448, 451}.
