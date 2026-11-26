# Implementation Plan: Task #452

- **Task**: 452 - Require a verification criterion over a repo-wide gate with standing pre-existing findings to be baseline-relative, not absolute
- **Status**: [IMPLEMENTING]
- **Effort**: 3.3 hours
- **Dependencies**: 328, 360, 385, 435, 446, 448, 451 (all seven confirmed `implemented`/archived at research time -- no outstanding blocker)
- **Research Inputs**: specs/452_baseline_relative_gate_criteria/reports/01_baseline-relative-gate-criteria.md
- **Artifacts**: plans/01_baseline-relative-gate-criteria.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

Add one new `###`-level subsection to `context/formats/plan-format.md`, sited as a direct sibling
of `### Naming a tool's entry point in verification criteria`, stating when a phase's verification
criterion MUST be phrased baseline-relative rather than absolute: whenever the criterion invokes a
gate whose scope exceeds the phase's own edit scope AND that gate is not green at the task's
starting commit. The rule must cover both incident shapes the cited cases exhibit -- a
standing-finding-COUNT gate ("no new findings relative to the recorded baseline") and a multi-check
AGGREGATOR whose single exit code conflates independent checks ("INV, C15 and C2 PASS; C16
baseline-unchanged") -- state that the baseline is measured at PLAN time against the starting
commit and recorded IN the plan (never inherited as dispatch prose), preserve the sibling rule's
own anti-vacuity warning, and carry an explicit escape hatch for a gate that IS green and for a
deliberate in-scope cleanup. The rule is then echoed in the plan-format enforcement checklist,
propagated into the planner's own contract, and pointed at from the Lean plan-compliance rule for
the aggregator case. Enforcement is ruled **advisory prose only**; `validate-artifact.sh` and its
test are deliberately NOT touched (see Reasoned Exclusions). Done when all four files carry the
rule or its pointer, the deploy has landed, and the pinned existing headings and the
point-don't-fork relationship to `report-format.md` are confirmed intact.

### Research Integration

- The report's located insertion point is confirmed live at plan time: `### Naming a tool's entry
  point in verification criteria` begins at `plan-format.md:938` and ends at line 948;
  `### Verification sweep independence` begins at line 950. The dispatch description's "around
  line 498" citation is stale by ~440 lines, exactly as the dispatch's own "re-derive before
  editing" warning anticipated.
- The report's core analytical finding is adopted: `## Verification Tiers` already solves the
  *scoping* half (how a non-final phase legitimately narrows which gates and paths run) via
  `verify-touched.sh`, `verify-deploy.sh --only-gate`, `check-task-references.sh`'s `PATH_SCOPE`
  argument, and the three-way markdown sub-case taxonomy (a)/(b)/(c) at lines 510-539. Nothing in
  the file addresses the *wording* half -- how to phrase the pass/fail condition for a gate that
  MUST run at full scope and is not green at HEAD. The new section supplies only the wording half
  and must name the existing scoping facilities rather than imply a tool gap.
- The report's "447 is stale by vault renumbering" finding is adopted in full: the amendment to
  the carried-figure convention is read directly from the live `report-format.md`
  `## Carried-Figure Discipline` section, not chased through a renumbered task identifier. No
  phase below depends on resolving that number.
- **One research characterization is corrected at plan time.** The report describes
  `gate-registry.data`'s `input_corpus` field as "declared-but-unconsumed" in a way that reads as
  though it were empty. Re-derived directly: the field is **fully populated for all 31 registered
  gates**, with a real grammar -- gate 4 (the task-reference lint) declares `@repo,!specs/**`,
  gates 3/5/6/7/8 declare `@extensions,.claude` or `@extensions`, and several declare explicit
  path globs; `scripts/lib/gate-registry-lib.sh:57-59` confirms it is "declarative only ... loaded
  and queryable, but not yet resolved or consumed by any caller". The enforcement ruling is
  unchanged by this correction, but its stated grounds must be the sharper pair in Decisions
  below, not "the field is not populated yet".

### Prior Plan Reference

No prior plan. This is the task's first planning round (`next_artifact_number: 2`, one linked
report artifact, no linked plan).

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and no roadmap flag is set; `specs/ROADMAP.md` was
not consulted and is not modified by this plan.

## Recorded Baselines (measured at plan time)

Measured directly at plan authoring time, against this task's starting commit, so the phases below
compare against a number this plan commits to rather than one the implementer discovers mid-phase.
This section exists because this plan is itself subject to the rule it adds.

- **Starting commit**: `60433451c` (`git rev-parse --short HEAD` at plan time). The working tree
  additionally carried uncommitted sibling-task edits and 9 untracked files at measurement time --
  both measurements below were taken over that live tree, which is the state the implementer will
  actually face, and both passed.
- **Repo-wide task-reference lint** -- `bash .claude/scripts/check-task-references.sh --quiet`:
  **exit 0**, `repo (excluding specs/): 0 occurrence(s)`, `PASS: 0 unexempted task-reference
  occurrences`. **GREEN at the starting commit.**
- **Gate 3 + gate 4 subset** -- `bash .claude/scripts/verify-deploy.sh --only-gate 3,4
  /home/benjamin/.config/nvim`: **exit 0**, `PASS -- 3 check(s), 0 failure(s)` (doc-lint PASS,
  `STRICT_CORE_DEPLOY` undeployed-event-files PASS, task-reference lint PASS). **GREEN at the
  starting commit.**

**Consequence for this plan's own criteria**: because both repo-wide gates this plan's phases name
are green at the starting commit, this plan's verification criteria are correctly phrased
**absolutely** (`exits 0`), under the very escape hatch Phase 1 is authoring. This is the plan's
own worked instance of that escape hatch, not an exemption from the rule. Should either baseline
have moved by implementation time, the implementer re-measures, records the new figure in the
phase's verification notes, and switches that criterion to the baseline-relative form the new
section prescribes -- it does not silently report a failure as pre-existing.

## Goals & Non-Goals

**Goals**:
- Add one new `###` subsection to `plan-format.md`, between `### Naming a tool's entry point in
  verification criteria` and `### Verification sweep independence`, stating the baseline-relative
  criterion rule: WHEN it binds, WHAT the criterion must say (both the count shape and the
  aggregator shape), WHERE the baseline comes from and why dispatch-prose inheritance is forbidden,
  the escape hatch, and its own `**Enforcement level**:` line.
- Name `check-task-references.sh`'s `PATH_SCOPE` argument and `verify-deploy.sh --only-gate` in the
  new section's own text as the existing facilities answering the *companion* scoping problem,
  cross-referencing the `## Verification Tiers` sub-case taxonomy rather than restating it.
- Echo the new rule as one paragraph with its enforcement level in
  `rules/plan-format-enforcement.md`, matching the shape that file already uses for every other
  plan-format verification-criteria rule.
- Add bullets to `agents/planner-agent.md`'s step 8 instructing the planner to phrase a criterion
  baseline-relative when it names a gate not green at the starting commit, and to record the
  measured baseline in the plan.
- Add a short pointer in `lean/rules/plan-compliance.md`'s `## Related Context` for the
  Lean-domain multi-check aggregator case.
- Rule on enforcement explicitly, in the landed prose, with its reasoned-exclusion grounds stated.

**Non-Goals**:
- No `validate-artifact.sh` check and no `test-validate-artifact.sh` extension (see Reasoned
  Exclusions). The dispatch's VERIFY clause for that work is explicitly conditional -- "If a
  validate-artifact.sh check lands" -- and it does not land.
- No reorganization of `## Verification Tiers`, no subsection index for it, and no change to any
  existing heading string anywhere in `plan-format.md`.
- No restatement or forking of the Carried-Figure Discipline or the counts-are-hypotheses
  obligation. The new section points at both and states how a recorded baseline interacts with
  them.
- No new scoping tooling. Both facilities the rule names already exist and are re-confirmed live.
- No change to the `full`-tier invariant, the final-phase rule, or the batch-aware deferral
  contract.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A future reader misreads "baseline-relative" as license to let a gate quietly regress | H | M | Phase 1 restates the sibling rule's anti-vacuity warning in the new section's own immediate vicinity (gate still RUNS at full scope, exit status still checked, never a stdout-diff-only comparison), rather than only cross-referencing it -- the two sit side by side and a reader of one must not miss the other's constraint |
| The new section conflates the baseline-relative wording convention with the `--only-gate`/`PATH_SCOPE` scoping mechanisms, implying either that scoping away from the non-green corpus substitutes for full-scope running, or that baseline tracking is needed where simple scoping suffices | H | M | Phase 1 keeps these as two explicitly separated paragraphs, each naming which phase shape it answers (full-scope gate owed in full, vs. non-final phase with a known blast radius) |
| A sibling task's in-flight edit to `plan-format.md` (599 declares it; 385/446-class work has touched it before) collides at the insertion point | M | M | Re-read `plan-format.md` immediately before editing per the dispatch's concurrency note; locate the insertion point by heading-string grep, never by the line numbers recorded here; stage only this task's own hunks |
| The authored prose accidentally carries a task-number reference or record-versioning language into `agent-system/**` | M | L | Phase 5 runs the repo-wide task-reference lint; Phase 1-4 prose is authored with durable anchors (heading names, filenames) only, and the rule's history is never narrated in the landed text |
| The four cited incidents are CARRIED-UNVERIFIED from another repository's issue logs and not re-measurable here | L | H | Acceptance is a prose read-through against the described measured states, not a re-measurement; the plan and the landed prose both continue to treat them as carried, never as locally confirmed |
| Adding a section changes a byte or section count some generated surface derives | L | L | Checked at plan time: `plan-format.md` carries zero `branch-gated:begin` markers (gate 19 is marker-keyed and sees nothing here), is a lazily-loaded format file absent from the eager-context surface `measure-eager-context.sh` measures (gate 20), and no file in `agent-system/**` pins a `plan-format.md:NNN` line number. No coupled generated surface is owed beyond the deploy's own whole-tree regeneration, declared in Phase 5 |

## Decisions

- **Enforcement is advisory prose only, matching the sibling entry-point rule's own posture.** The
  grounds are two, and both are stated in the landed prose as a reasoned exclusion rather than left
  implicit: (i) **registry coverage boundary** -- `gate-registry.data`'s populated `input_corpus`
  field could in principle let a lint recognize a repo-wide gate (gate 4 declares `@repo,!specs/**`),
  but the registry covers only `verify-deploy.sh`'s own numbered gates, while plan criteria routinely
  name tools like `check-task-references.sh` directly; a check keyed on the registry would miss
  exactly those invocations, and a hand-maintained second list would drift against
  `gate-registry.data`. (ii) **undecidability at lint time** -- whether a named gate is green at the
  task's starting commit, and whether an absolute criterion is paired with a deliberate in-scope
  cleanup, are both facts a static scan of the plan text cannot determine. Flagging without them
  false-flags the legitimate absolute case, which the dispatch names as worse than the defect being
  fixed. `input_corpus`'s unconsumed state is named as the plausible future hook should a later
  record choose to wire it.
- **The rule binds at the point a full-scope gate is owed, not at the point of non-final-phase
  scoping.** The existing narrowing mechanisms and the new wording convention are companions
  solving disjoint problems; the new section states both and explicitly refuses to let either
  substitute for the other.
- **A recorded baseline is a third object, named as such, not forced into either existing box.** It
  is neither a forward-looking `**Scope Hypothesis**:` estimate nor a figure carried from another
  record: it is a measurement the plan itself makes once, against the starting commit, and then
  holds fixed as a load-bearing comparison point. The new section says this and points at both
  existing obligations (`### Counts-are-hypotheses obligation` here, `## Carried-Figure Discipline`
  in `report-format.md`) rather than restating either.
- **`rules/plan-format-enforcement.md` is added to this task's edit scope at plan time.** It was not
  in the task's declared `file_scope`, but it already carries a one-paragraph echo plus enforcement
  level for every other plan-format verification-criteria rule, including the sibling entry-point
  rule at lines 52-57. Omitting the new rule there would leave that checklist silently incomplete.
  Declared in Phase 2's `Files to modify` so the harvest extends `file_scope` accordingly.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3, 4 | 1 |
| 3 | 5 | 2, 3, 4 |

Phases within the same wave can execute in parallel. Phases 2, 3 and 4 each point at the new
section by its heading string, so the heading must exist first; they touch three disjoint files and
do not interact with each other.

### Phase 1: Author the Baseline-Relative Criterion Rule in plan-format.md [COMPLETED]

**Goal**: The new `###` subsection exists in `plan-format.md`, sited between the sibling
entry-point rule and the verification-sweep-independence rule, stating the complete rule with its
own enforcement-level line.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/context/formats/plan-format.md` immediately before
      editing (a sibling task declares this same file this cycle). Locate the insertion point by
      grepping for the two bracketing heading strings, never by the line numbers recorded in this
      plan. *(completed: grep confirmed bracketing headings at lines 938/950, matching the plan's
      Scope Hypothesis)*
- [x] Insert a new `###` subsection immediately after the sibling section's closing
      `**Enforcement level**:` sentence and immediately before `### Verification sweep
      independence`. Suggested heading: `### Baseline-relative criteria for a gate that is not
      green at the starting commit`. Both bracketing heading strings stay byte-identical.
      *(completed)*
- [x] State **WHEN the rule binds**: a phase's verification criterion invokes a gate whose scope
      exceeds the phase's own edit scope (a repo-wide lint, a tree-wide grep, a multi-check
      aggregate sweep) AND that gate is not green at the task's starting commit. *(completed)*
- [x] State **WHAT the criterion must then say**, covering BOTH shapes in distinct sentences, since
      one wording does not express the other:
      - a standing-finding-COUNT gate: a baseline-relative verdict -- "no NEW findings relative to
        the recorded baseline", or "baseline-unchanged at N" -- never an absolute "exits 0" or
        "count is 0";
      - a multi-check AGGREGATOR whose single exit code conflates independent checks: a PER-CHECK
        assertion naming which sub-checks must pass and which is held at baseline (the operable
        shape is of the form "INV, C15 and C2 PASS; C16 baseline-unchanged"), read per-check rather
        than by the script's exit code alone. *(completed)*
- [x] State **WHERE the baseline comes from**: measured at PLAN time against the task's starting
      commit (naming that commit) and recorded IN the plan, so the implementer compares against a
      number the plan committed to rather than one it discovers mid-phase and could rationalize.
      *(completed)*
- [x] State the **asymmetry argument** for why the dispatch-prose route is forbidden, not merely
      that plan-time measurement is required: a baseline inherited as dispatch or hand-off prose
      decays silently and in the DANGEROUS direction -- a stale "this gate currently exits 1 for a
      pre-existing reason" note has an implementer dismiss a genuinely NEW failure as pre-existing
      -- whereas a baseline measured at plan time against a named starting commit cannot decay
      without the comparison itself becoming visibly stale. *(completed)*
- [x] State how a recorded baseline **interacts with the two existing obligations without forking
      either**: it is not the forward-looking estimate `### Counts-are-hypotheses obligation`
      governs, and not a figure carried from another record subject to
      `context/formats/report-format.md`'s `## Carried-Figure Discipline`; it is a measurement the
      plan makes once and holds fixed. Point at both sections by name; restate neither.
      *(completed)*
- [x] Preserve the **anti-vacuity constraint** in the new section's own text: "no new findings"
      means the gate still RUNS at full repo scope and its exit status is still checked. A
      stdout-diff-only comparison never satisfies a baseline-relative criterion -- a tool broken
      identically on both sides of that diff makes "no new findings" vacuously true. Cross-reference
      the sibling section for the full rationale. *(completed)*
- [x] State the **escape hatch** explicitly, in its own paragraph: an absolute criterion remains
      correct and PREFERRED when the gate IS green at the starting commit; and a plan may
      legitimately demand an absolute result as a deliberate in-scope cleanup, in which case the
      cleanup is part of the task's scope and MUST appear in a phase's `Files to modify`.
      *(completed)*
- [x] In a separately marked paragraph, name the existing facilities answering the **companion
      scoping problem** -- `scripts/check-task-references.sh`'s optional `PATH_SCOPE` argument
      (documented in its own usage header) and `scripts/verify-deploy.sh --only-gate N[,M,...]` --
      and cross-reference `## Verification Tiers`' existing three-way markdown sub-case taxonomy
      and its zero-check-under-filter condition. State that these are not a substitute for
      baseline-relative phrasing where a full-scope gate is owed in full, and that baseline
      tracking is not required where simple scoping already covers a non-final phase's own blast
      radius. *(completed)*
- [x] Add the section's own `**Enforcement level**:` line stating **advisory prose only** with no
      corresponding `scripts/validate-artifact.sh` check, and record the two reasoned-exclusion
      grounds from this plan's Decisions section (registry coverage boundary; undecidability of
      green-at-HEAD and of a deliberate in-scope cleanup at lint time), naming
      `gate-registry.data`'s unconsumed `input_corpus` field as the plausible future hook.
      *(completed)*
- [x] Confirm the authored prose carries no task-number reference and no record-versioning language
      (this file lands under `agent-system/**`; both rules bind there). *(completed: grep for
      task-number and record-versioning patterns over the new section found none)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim` -- the sub-case (b) covering check for a source-store non-`specs/**` markdown edit, with the source-store repository root (the directory holding `.claude-extensions.json`) as `TARGET`, which is the only form under which both selected gates actually run.

**Scope Hypothesis**: the insertion point is the gap between `plan-format.md:948` (the sibling section's last line) and `plan-format.md:950` (`### Verification sweep independence`), with the file at 1331 lines and 938 as the sibling heading -- all measured at plan time against commit `60433451c`. Confirm at implementation time by grepping for both bracketing heading strings and re-reading the surrounding lines; a sibling task declaring this same file may have moved them.

**Files to modify**:
- `agent-system/extensions/core/context/formats/plan-format.md` - add one new `###` subsection between the two named bracketing headings; no existing heading string altered

**Verification**:
- `grep -c "### Naming a tool's entry point in verification criteria"` and `grep -c "### Verification sweep independence"` each return 1 (both bracketing heading strings intact and unique)
- `grep -n "## Carried-Figure Discipline" agent-system/extensions/core/context/formats/plan-format.md` still returns the pointer occurrences -- the file still POINTS at `report-format.md` for carried figures rather than restating it
- `### Counts-are-hypotheses obligation` is present and textually unchanged
- The new section is ordered between the two bracketing headings in heading-scan output
- The sub-case (b) gate subset above exits 0 (absolute criterion, legitimate: baseline measured green at `60433451c`; re-measure and switch to the baseline-relative form if it has moved)
- Diff read-through confirms both incident shapes (count gate and aggregator) have distinct prescribed wordings, the escape hatch is present, and the anti-vacuity constraint is restated in-place

---

### Phase 2: Echo the Rule in the Plan-Format Enforcement Checklist [COMPLETED]

**Goal**: `rules/plan-format-enforcement.md` carries the new rule as one paragraph with its
enforcement level, matching the shape it already uses for every other plan-format
verification-criteria rule.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/rules/plan-format-enforcement.md` immediately before
      editing. *(completed)*
- [x] Add one paragraph immediately after the existing entry-point-rule paragraph (around lines
      52-57), in the same shape that paragraph uses: a bolded one-sentence statement of the
      obligation, then a pointer of the form "see plan-format.md's <new heading string> subsection
      under ## Verification Tiers", then a `**Current enforcement level**:` line reading advisory
      prose only with no corresponding `scripts/validate-artifact.sh` check. *(completed: paragraph
      landed at the file's end, immediately after the entry-point-rule paragraph, which was the
      file's last paragraph)*
- [x] State both covered shapes compactly in that one sentence (standing-count gate and multi-check
      aggregator) so a reader of the checklist alone is not left with only the count case.
      *(completed)*
- [x] Confirm no task-number reference and no record-versioning language in the added paragraph.
      *(completed)*

**Timing**: 0.4 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim` -- the same sub-case (b) covering check for a source-store non-`specs/**` markdown edit, which is the only check with any bearing on a `rules/` prose file.

**Scope Hypothesis**: the existing entry-point-rule paragraph occupies `plan-format-enforcement.md` lines 52-57, measured at plan time against commit `60433451c`. Confirm at implementation time by grepping for the paragraph's own quoted heading string rather than by line number; the file may have moved.

**Files to modify**:
- `agent-system/extensions/core/rules/plan-format-enforcement.md` - add one echo paragraph with its enforcement level after the existing entry-point-rule paragraph

**Verification**:
- The new paragraph's quoted heading string matches Phase 1's landed heading byte-for-byte (`grep -F` the string from this file against `plan-format.md` and confirm a hit)
- The pre-existing entry-point-rule paragraph is textually unchanged
- The sub-case (b) gate subset exits 0
- Diff read-through confirms the paragraph states both shapes and carries an enforcement-level line

---

### Phase 3: Propagate to the Planner's Own Contract [COMPLETED]

**Goal**: `agents/planner-agent.md`'s step 8 instructs the planner to phrase a criterion
baseline-relative when it names a gate not green at the starting commit, and to record the measured
baseline in the plan.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/agents/planner-agent.md` immediately before editing.
      *(completed)*
- [x] Add one bullet to step 8 ("Assign a Verification Tier per Phase", around line 216) stating:
      when a phase's verification criterion names a gate whose scope exceeds the phase's edit scope,
      measure that gate at plan time against the task's starting commit; if it is not green, phrase
      the criterion baseline-relative (count shape or per-check aggregator shape) and record the
      measured baseline and the commit in the plan. Point at `plan-format.md`'s new subsection by
      its heading string for the full rule, consistent with every other bullet in this step, which
      names the authoritative section rather than restating it. *(completed)*
- [x] Add one `**MUST NOT**:` bullet in the same step: do not inherit a baseline from dispatch or
      hand-off prose, and do not phrase an absolute criterion over a gate measured non-green --
      naming the asymmetry (a stale inherited baseline fails in the direction of dismissing a real
      new failure) in one clause, not a paragraph. *(completed)*
- [x] Keep both bullets in the existing style of that step: short, pointer-first, no restatement of
      `plan-format.md`'s content. *(completed)*
- [x] Confirm no task-number reference and no record-versioning language in the added bullets.
      *(completed)*

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim` -- the sub-case (b) covering check for this source-store markdown edit; the agent-contracts surface (gate 6) is not reachable under a gate subset and is covered by the Phase 5 deploy's own battery.

**Scope Hypothesis**: step 8 ("Assign a Verification Tier per Phase") occupies `planner-agent.md` lines 216-247 and already carries seven bullets including two `**MUST NOT**:` bullets, measured at plan time against commit `60433451c`. Confirm at implementation time by grepping for the step's heading text and re-counting its bullets before inserting.

**Files to modify**:
- `agent-system/extensions/core/agents/planner-agent.md` - add one instruction bullet and one `**MUST NOT**:` bullet to step 8

**Verification**:
- Both new bullets sit inside step 8's bullet list (heading/numbering of steps 8 and 9 unchanged)
- The quoted new-section heading string matches Phase 1's landed heading byte-for-byte
- The pre-existing step 8 bullets (tier vocabulary, final-phase tie-break, `Tier Justification`, `Commit Mode`, counts-are-hypotheses, both existing `MUST NOT` bullets) are all textually unchanged
- The sub-case (b) gate subset exits 0

---

### Phase 4: Point the Lean Aggregator Case at the New Rule [COMPLETED]

**Goal**: `lean/rules/plan-compliance.md` carries a short pointer covering the Lean-domain
multi-check aggregator case, without forking the rule.

**Tasks**:
- [x] Re-read `agent-system/extensions/lean/rules/plan-compliance.md` immediately before editing.
      *(completed)*
- [x] Add one bullet to the existing `## Related Context` section (the file's last section),
      matching the shape of the two bullets already there: name the obligation in a clause, state
      that a Lean multi-check aggregator gate's criterion is read per-check rather than by the
      script's exit code when one sub-check carries a pre-existing finding, and point at
      `plan-format.md`'s new subsection by heading string for the full rule. *(completed)*
- [x] Keep it a pointer only -- no parallel statement of the rule, consistent with the
      point-don't-fork precedent this corpus already uses. *(completed)*
- [x] Confirm no task-number reference and no record-versioning language in the added bullet.
      *(completed)*

**Timing**: 0.3 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim` -- the sub-case (b) covering check; this is a prose-only addition to a `rules/` file with no `.lean` content and no executable surface.

**Scope Hypothesis**: `plan-compliance.md` is 101 lines with five `##` sections, `## Related Context` last at line 95 carrying two bullets, measured at plan time against commit `60433451c`. Confirm at implementation time by re-reading the file's heading scan and that section's bullet list.

**Files to modify**:
- `agent-system/extensions/lean/rules/plan-compliance.md` - add one pointer bullet to `## Related Context`

**Verification**:
- The file's five existing `##` heading strings are unchanged and its YAML front matter `paths:` glob is untouched
- The quoted new-section heading string matches Phase 1's landed heading byte-for-byte
- The bullet is a pointer: it does not restate the WHEN/WHAT/WHERE clauses
- The sub-case (b) gate subset exits 0

---

### Phase 5: Redeploy and Verify the Landed Rule [COMPLETED]

**Goal**: The source-store edits are deployed to the consumer tree and the acceptance checks pass,
including the two cited cases read as acceptance fixtures.

**Tasks**:
- [x] Confirm Phases 1-4 are each committed (one commit per phase per the staging-scope contract,
      this task's own hunks only -- never a directory or glob `git add`). *(completed: commits
      a0cf3bcc4/078d98d8e, 3c4b4884e, 556d5b7ae, eb648ebc0)*
- [x] Run `bash deploy-headless.sh` (whole-tree regeneration) to land the source-store edits into
      the deployed `.claude/` tree. Its own internal verification battery runs as the prescribed
      deploy step's built-in behavior. *(completed: `RESULT=landed_verify_red` -- the deploy
      landed; its internal battery's one failure, `core: Content differs from source:
      commands/task.md`, is sibling task 618's own uncommitted in-flight edit to a file outside
      this task's `file_scope`, confirmed via `git log`/`git status`, not a regression from this
      phase)*
- [x] Confirm the deployed copies match: `diff` each of the four edited source-store files against
      its deployed counterpart under `.claude/` (`context/formats/plan-format.md`,
      `rules/plan-format-enforcement.md`, `agents/planner-agent.md`, and the lean rule's deployed
      path) and confirm each is byte-identical. *(completed: all four `diff` empty)*
- [x] Run the scoped touched-path check over this task's own touched paths:
      `bash .claude/scripts/verify-touched.sh <the four edited paths>`. *(completed: ran with no
      arguments per the dispatch's Batch Gate Deferral directive, which self-derives touched
      paths; surfaced 2 pre-existing NEW-labeled failing suites,
      `test-runtime-file-tracking.sh` and `test-handoff-dispatch-identity.sh`, both attributable
      to concurrent sibling tasks 618 and 551's own uncommitted in-flight edits -- confirmed via
      `git status --short` and cross-referenced against the dispatch's declared Territory; not a
      regression from this task's four edited files)*
- [x] Run `bash .claude/scripts/check-task-references.sh --quiet` repo-wide and confirm exit 0
      (baseline measured green at `60433451c`; if it has moved, record the new figure and read the
      result baseline-relative rather than reporting a failure as pre-existing). *(completed:
      exit 0, `repo (excluding specs/): 0 occurrence(s)` -- baseline unchanged)*
- [x] Pin the acceptance fixtures by prose read-through, not re-measurement (the four cited cases
      are CARRIED-UNVERIFIED from another repository's issue logs and are not re-measurable here):
      confirm that a criterion phrased per the new section is satisfiable under each described
      measured state -- 198 archived pre-existing occurrences left untouched with every touched file
      passing individually (count shape); one pre-existing correct declaration matching the
      vacuous-definition pattern (count shape, baseline of 1 rather than 0); one aggregator with
      three sub-checks green and one carrying a pre-existing finding (per-check shape); and a stale
      inherited baseline claim that the plan-time-measurement requirement would have caught
      (the asymmetry clause). *(completed: all four satisfiable under the landed section's WHAT
      and WHERE clauses -- cases (a)/(b) by the count-shape wording, case (c) by the per-check
      shape whose worked example in the landed text is verbatim "INV, C15 and C2 PASS; C16
      baseline-unchanged", case (d) by the asymmetry paragraph forbidding dispatch-prose
      inheritance)*
- [x] Confirm `scripts/validate-artifact.sh` and `scripts/tests/test-validate-artifact.sh` are
      untouched by this task, per the Reasoned Exclusions below. *(completed: `git status --short`
      over both paths, both source-store and deployed, is empty)*
- [x] Record the full-gate-set deferral explicitly in this phase's verification notes: under
      `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check above
      plus deferral of the complete gate set to the orchestration close -- never an independent
      full-battery invocation as this phase's own criterion. Do NOT run the full
      `verify-deploy.sh` aggregator while sibling sessions are active. *(completed: recorded here
      -- the complete gate set is deferred to the batch's orchestration close per the dispatch's
      Batch Gate Deferral directive; this phase ran only `verify-touched.sh` and the two named
      scoped checks, never an unflagged full `verify-deploy.sh` sweep)*

**Timing**: 0.6 hours

**Depends on**: 2, 3, 4

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed tree
- No source-store file is edited in this phase; it deploys and verifies Phases 1-4's edits

**Verification**:
- `deploy-headless.sh` completes successfully and its internal battery reports no failures
- All four edited files are byte-identical between the source store and their deployed counterparts
- `bash .claude/scripts/verify-touched.sh <the four edited paths>` prints a narrowed-pass verdict over those paths
- `bash .claude/scripts/check-task-references.sh --quiet` exits 0 (recorded baseline: exit 0, 0 occurrences at `60433451c`)
- All four acceptance fixtures are satisfiable under the new wording by prose read-through, recorded as carried-unverified
- `git status --short` shows no modification to `scripts/validate-artifact.sh` or `scripts/tests/test-validate-artifact.sh` attributable to this task
- The complete gate set is recorded as deferred to the orchestration close, not independently run

---

## Reasoned Exclusions

- **`agent-system/extensions/core/scripts/validate-artifact.sh`** and
  **`agent-system/extensions/core/scripts/tests/test-validate-artifact.sh`** -- both are in this
  task's declared `file_scope` and are deliberately NOT edited. The enforcement ruling is advisory
  prose only (see Decisions), so there is no check to add and no test polarity to pin. The
  dispatch's VERIFY clause for this work is explicitly conditional ("If a validate-artifact.sh
  check lands"), and it does not land. Consequence for territory: the dispatch's own note that
  edge 360 is "only relevant if this record adds a validate-artifact.sh check" is now settled --
  that edge is liftable by an operator with `update-task-status.sh --depends-on-remove`.
- **A subsection index for `## Verification Tiers`** -- the research's Context Extension
  Recommendation. Out of scope: this task is a documentation addition, not a reorganization of a
  section with multiple existing consumers. Left for a future record.
- **`context/workflows/task-breakdown.md`** -- not edited. It governs phase decomposition and
  effort sizing, not verification-criterion phrasing; the planner-side propagation point is step 8
  of `planner-agent.md`, which already owns the per-phase verification fields.

## Testing & Validation

- [ ] `### Naming a tool's entry point in verification criteria` and `### Counts-are-hypotheses
      obligation` are both present and textually unchanged in `plan-format.md`
- [ ] `### Verification sweep independence` is present and textually unchanged, and the new section
      is ordered before it
- [ ] `plan-format.md` still POINTS at `context/formats/report-format.md`'s `## Carried-Figure
      Discipline` for carried figures rather than restating it
- [ ] The new section states WHEN it binds, WHAT the criterion must say for BOTH the count shape
      and the aggregator shape, WHERE the baseline comes from, the dispatch-prose asymmetry, the
      escape hatch, the anti-vacuity constraint, the two existing scoping facilities by name, and
      its own enforcement level
- [ ] The new section's heading string appears verbatim in all three pointer sites
      (`plan-format-enforcement.md`, `planner-agent.md`, `lean/rules/plan-compliance.md`)
- [ ] No file landing under `agent-system/**` carries a task-number reference or
      record-versioning language -- `bash .claude/scripts/check-task-references.sh --quiet` exits 0
- [ ] `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
      exits 0 after each of Phases 1-4
- [ ] The deploy has landed and all four files are byte-identical source-store to deployed tree
- [ ] The four acceptance fixtures are satisfiable under the new wording (prose read-through,
      carried-unverified)

## Artifacts & Outputs

- `agent-system/extensions/core/context/formats/plan-format.md` - one new `###` subsection stating the baseline-relative criterion rule
- `agent-system/extensions/core/rules/plan-format-enforcement.md` - one echo paragraph with enforcement level
- `agent-system/extensions/core/agents/planner-agent.md` - one instruction bullet and one `MUST NOT` bullet in step 8
- `agent-system/extensions/lean/rules/plan-compliance.md` - one pointer bullet in `## Related Context`
- The regenerated deployed `.claude/` tree (whole-tree deploy artifact, gitignored)
- `specs/452_baseline_relative_gate_criteria/summaries/01_baseline-relative-gate-criteria-summary.md` - implementation summary

## Rollback/Contingency

Every phase is an additive prose edit to a single markdown file, each committed separately, so the
cheapest contingency is a targeted revert of the offending phase's own commit -- no working-tree
rollback is needed for any ordinary failure here.

If a whole-tree rollback does become necessary (for example a deploy that lands a malformed tree),
take a durable checkpoint first: `bash .claude/scripts/git-snapshot.sh 452 --no-revert` for an
ordinary defensive checkpoint that does not revert the working tree, and see
`context/contracts/recovery.md`'s rollback rung for the exact invocation shape of a genuine
reverting rollback, including its out-of-scope override flag. Do NOT emit a bare reverting
`git-snapshot.sh 452` as a routine precaution -- sibling tasks share this working tree this cycle
and a revert would discard their in-flight edits.

After any revert of a source-store file, re-run `bash deploy-headless.sh` so the deployed tree
matches the reverted source store rather than retaining the reverted prose.
