# Implementation Plan: Task #548

- **Task**: 548 - Harvest a plan's declared contingency files into file_scope, and stop the
  containment drop from losing a legitimately-modified file
- **Status**: [IMPLEMENTING]
- **Effort**: 2.5 hours
- **Dependencies**: 536 (completed)
- **Research Inputs**: specs/548_plan_contingency_file_scope_and_containment_drop/reports/01_contingency-file-scope-harvest-gap.md
- **Artifacts**: plans/01_scope-hypothesis-contingency-path-obligation.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

ITEM 1 is closed by an authoring obligation, not a parser change: a `**Scope Hypothesis**:` line
naming a specific file path must also list that path in its owning phase's `Files to modify`
block, which the harvester already supports with zero code change. Both named decisions are
answered as documented rulings against already-shipped mechanisms rather than as new code.
Definition of done: the obligation and its `planner-agent.md` Stage 4 pointer are live in the
source store, a behavior-pin fixture reproducing the LadderPumpType shape is in
`test-plan-file-scope-harvest.sh`, the three rulings are recorded, and the tree is redeployed.

### Research Integration

The research report re-derived every claim this record's 36-day-old description makes and found
it materially out of date: five sibling tasks the description names as its own ownership map,
plus a sixth found by `git log -S`, have all landed since filing. ITEM 1 is confirmed still live
and unfixed; ITEM 1 EXTENDED is half-closed by an earlier task's generated-surface stage; both
named decisions resolve against mechanisms that shipped after this record was written.

## Goals & Non-Goals

**Goals**:
- Close ITEM 1 via `plan-format.md` option (b), paired with a `planner-agent.md` Stage 4 rule,
  following the pairing precedent commit `d7760abff` already set twice in the same file.
- Pin the harvester's unchanged, authoring-governed behavior with a regression fixture.
- Record all three rulings (decision 1, decision 2, the `FormalSystem.lean` residual) so a
  future reader does not re-open them.

**Non-Goals**:
- No `--allow-out-of-scope` flag on `git-commit-scoped.sh`, and no change to V10's drop-and-warn
  posture, its fail-open paths, V6's partial-drop gate, or V9's out-of-repository class.
- No second harvest source: `**Scope Hypothesis**:` stays deliberately unparsed.
- No fifth hardcoded generated surface in the harvester.
- No new standards-doc home for the decision-2 rationale. It lands in this task's own artifacts
  per the research's recommendations 3 and 4; promoting it into
  `repo-level-declarations.md` would be an unresearched widening of a declared scope.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A future reader re-opens decision 1 or 2 believing the description is still undecided | M | M | Record each ruling in `## Decisions` and carry all three into the summary, citing sibling work by durable artifact path, never bare record number |
| The Phase 2 fixture is later misread as "ITEM 1 was fixed mechanically" | M | M | Comment it explicitly as a behavior-pin, mirroring the suite's existing "documented 'contributes nothing' behavior" style |
| Territory collision on `index-entries.json`/`__WHOLE_TREE__` with task 789 (`partial`) and on `plan-format.md` with six `not_started` tasks | M | M | Admission is the batching gate's call: shared territory serializes, not excludes. Phase 1's narrowed `--write --only` keeps a sibling's unrelated drift out of this task's commit |

## Decisions

- **ITEM 1 resolves as option (b)** (authoring obligation), not option (a) (second harvest
  source). Option (a) rejected on its merits: it would make the harvester parse free-form prose
  for structured path data, reversing a design choice stated twice in `plan-format.md` and a
  third time in the harvester's own header, and would require distinguishing a contingency PATH
  from a contingency COUNT inside one free-text field. Option (b) costs zero harvester code and
  puts the duplication burden on the author, who already knows which of the two the line asserts.
- **Decision 1: reject the `--allow-out-of-scope` flag.** The record's question ("is a warning a
  sufficient terminus for a V10 drop?") is already answered in production at a *different* site:
  `git-commit-phase.sh`'s `propose_file_scope_addition()` deposits every dropped path into the
  dispatching task's `.return-meta.json`, and the implement postflight unions it into
  `state.json`. `specs/archive/446_close_the_plan_to_file_scope_reconciliation_gap/summaries/01_close-plan-file-scope-gap-summary.md`
  added the mechanical before/after comparison to `general-implementation-agent.md`'s Containment
  Self-Check; `specs/archive/501_cycle_postflight_containment_parity/summaries/01_containment-predicate-parity-summary.md`
  ruled the guarded recovery route "already-landed territory". A new flag would be strictly
  redundant with an already-cheaper honest path, so V10's drop-and-warn posture stands.
- **Decision 2: reject widening a lint-ledger file into a default-permitted scope.** Both
  existing mechanisms exclude this class on an articulable axis, so a third bespoke literal would
  misclassify it: `engine_written_state_paths` widens paths the orchestration engine itself
  writes, never anything an implementing agent edits; `derived_artifact_probes`'
  `derived_output_dirs` widens a path a build-free `check_command` can verify against its inputs.
  A `scripts/nolints.json`-class file is implementer-edited AND its correctness is a semantic
  judgment (which hypotheses a proof does not read) that no build-free command can verify — only
  its syntactic well-formedness. The deposit-and-recover loop above already covers this shape.
- **ITEM 1 EXTENDED's `FormalSystem.lean` residual is out of this task's reach.** The harvester's
  header directs that a genuine trigger-glob-to-path coupling be declared as a
  `coupled_generated_surfaces` / `derived_artifact_probes` entry in the owning repository's
  `.claude-extensions.json`, not hardcoded a fifth time. That repository is BimodalLogic, so per
  `rules/source-store-deploy-boundary.md`'s task-siting subsection the work belongs there.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1, 2 |

Phases within the same wave can execute in parallel.

### Phase 1: Author the Contingency-Path Declaration Obligation [COMPLETED]

**Goal**: The obligation is live in `plan-format.md`, pointed at from `planner-agent.md` Stage 4,
and cross-referenced from the harvester's own header, with no harvester behavior change.

**Tasks**:
- [x] Add a `### Scope-Hypothesis contingency-path declaration obligation` subsection to
      `plan-format.md`, immediately after `### Counts-are-hypotheses obligation` and before
      `### Scope-Hypothesis / task-list self-consistency obligation`: a `**Scope Hypothesis**:`
      line naming a specific file path MUST also list that path in the owning phase's
      `Files to modify` block, even when the file may never materialize if the hypothesis's
      triggering condition does not hold. State the measured consequence of omitting it (a
      contingency file taken at implementation time is dropped from the commit pathspec by V10,
      forcing a revert of the split) and an `Enforcement level` paragraph. *(completed)*
- [x] In that same subsection, explicitly REAFFIRM — do not reverse — the adjacent
      "`**Scope Hypothesis**:` is deliberately not a harvest source for `file_scope`" sentence:
      the obligation is on the author to duplicate the path into the structured field, never on
      the harvester to parse prose. Note why a contingency PATH differs from a contingency COUNT.
      *(completed)*
- [x] Add Stage 4 item 17 to `planner-agent.md` ("Declare a Contingency Path Named in a Scope
      Hypothesis in the Same Phase's `Files to modify`"), with a MUST NOT clause, pointing at the
      new subsection by name — matching items 11-16's existing shape. *(completed)*
- [x] Add a matching MUST NOT entry to `planner-agent.md`'s `**MUST NOT**:` list. *(completed)*
- [x] Add one cross-reference sentence to `plan-file-scope-harvest.sh`'s header grammar section,
      beside its existing "deliberately never treated as a second harvest source" statement,
      naming the new authoring obligation as where the gap is closed instead. Header comment
      only — no executable change. *(completed)*
- [x] Regenerate the coupled `line_count` for the edited context doc with the narrowed form:
      `bash .claude/scripts/generate-context-line-counts.sh --write --only agent-system/extensions/core/context/formats/plan-format.md`
      *(completed: 1627 -> 1665, confirmed clean via --check)*

**Timing**: 1.25 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's four declared paths covers the edit; one `suite_selection_select` call over the whole set
at plan time returned, with no sentinel, exactly: test-backfill-file-scope.sh,
test-context-reachability.sh, test-deploy-orphans.sh, test-engine-written-state-paths-lib.sh,
test-generate-context-line-counts.sh, test-index-entries-schema.sh,
test-install-uninstall-extension.sh, test-lean-challenge-snapshot.sh,
test-lean-plan-compliance-check.sh, test-manifest-scripts-sync.sh,
test-orchestrate-build-dispatch.sh, test-phase-heading-patterns.sh,
test-plan-file-scope-harvest.sh, test-resume-scan-nonconformance.sh,
test-roadmap-command-registration.sh, test-skill-base-lifecycle.sh, test-validate-artifact.sh —
prose plus one tool-regenerated JSON number has no executable surface beyond these, so no
cross-cutting behavior needs the `full` battery.

**Scope Hypothesis**: asserts a 4-file edit set, a 17-suite selector resolution, and
`plan-format.md`'s `line_count` of `1627` (carried from
`agent-system/extensions/core/index-entries.json`, read at plan time). Confirm at HEAD by
re-running the selector and the `--only` regeneration rather than trusting these figures.

**Files to modify**:
- `agent-system/extensions/core/context/formats/plan-format.md` - new obligation subsection
- `agent-system/extensions/core/agents/planner-agent.md` - Stage 4 item 17 plus MUST NOT entry
- `agent-system/extensions/core/scripts/plan-file-scope-harvest.sh` - header cross-reference only
- `agent-system/extensions/core/index-entries.json` - regenerated `line_count` for the edited doc

**Registration descriptions reviewed**: this phase ADDS a subsection rather than rewriting
`plan-format.md`'s content, so its `index-entries.json` `summary` ("Implementation plan file
format specification") and its extension `README.md` row both still describe it accurately. Read
both against the new subsection, record the conclusion, and change neither unless the read says
otherwise.

**Verification**:
- Re-derive the suite set rather than trusting this plan's count, then run it from the source
  store (not `verify-touched.sh`, which resolves `run-all.sh` from the deployed mirror first —
  these edits are not deployed until Phase 3):
  `SUITES=$(source agent-system/extensions/core/scripts/lib/suite-selection-lib.sh; suite_selection_select <this phase's four declared paths> | paste -sd,)`
  then `bash agent-system/extensions/core/scripts/tests/run-all.sh --only "$SUITES"` green.
- `bash .claude/scripts/generate-context-line-counts.sh --check` reports no drift for
  `plan-format.md` (it reports the whole corpus by design; a pre-existing sibling drift elsewhere
  is not this phase's failure and must not be swept into this phase's commit).
- Any deployed-vs-source drift gate is NOT asserted clean here: it is deferred by name to
  Phase 3, which declares `__WHOLE_TREE__`.

---

### Phase 2: Behavior-Pin the Unharvested Contingency Path [COMPLETED]

**Goal**: A fixture reproducing the measured LadderPumpType shape pins the harvester's current,
unchanged behavior, so a future change to it is visible rather than silent.

**Tasks**:
- [x] Extend `test-plan-file-scope-harvest.sh` (never replace it) with one new case: a fixture
      plan phase whose `**Scope Hypothesis**:` names a contingent path
      (`FormalSystem/Metalogic/Decidability/RaySummary/LadderPumpType.lean`) that is NOT present
      in that phase's `Files to modify`, asserting the harvester's output EXCLUDES it while the
      phase's declared paths survive. *(completed: added as Case 34; 57 cases pass, 0 fail)*
- [x] Add the case to the numbered case list in the suite's header comment. *(completed)*
- [x] Comment the assertion explicitly as a BEHAVIOR-pin, not a fix-pin: this is documented,
      authoring-governed behavior, and the authoring obligation added in Phase 1 — not the
      harvester — is what closes the gap. Mirror the suite's existing "not a parse error; this is
      documented 'contributes nothing' behavior" comment style. *(completed)*

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/scripts/tests/test-plan-file-scope-harvest.sh` resolves (one
`suite_selection_select` call at plan time, no sentinel) to exactly
`test-plan-file-scope-harvest.sh` and `test-skill-base-lifecycle.sh`; the edit adds one case to a
single self-contained suite that drives the source-store harvester directly per its own header,
so nothing outside those two suites can observe it.

**Scope Hypothesis**: this phase asserts a 1-file edit and a 2-suite selector resolution. Confirm
at HEAD by re-running the selector over the declared path before relying on either figure.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-plan-file-scope-harvest.sh` - one new
  behavior-pin case plus its header-list entry

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-plan-file-scope-harvest.sh,test-skill-base-lifecycle.sh`
  green, with the new case's name present in the suite's own PASS output (not merely a green
  aggregate).
- The suite's total case count rose by exactly one, and no pre-existing case was modified or
  removed.

---

### Phase 3: Record the Rulings, Redeploy, and Close [COMPLETED]

**Goal**: The three rulings are durable in this task's artifacts, the deployed tree carries
Phases 1-2, and the whole-tree drift Phase 1 deferred is discharged.

**Tasks**:
- [x] Carry all three rulings from this plan's `## Decisions` into the summary's own
      `## Decisions` section, citing sibling work by durable artifact path, never bare number.
      *(completed)*
- [x] Record, as a reasoned exclusion rather than a silent omission, why no new case was added to
      `test-git-commit-scoped.sh` despite the record's verification line naming it: decision 1
      changes no behavior there, and that suite's existing V10 series (Z1-Z10 at the
      `file_scope`-Containment chokepoint, Z11-Z14 deep-glob coverage, Z15-Z18 the
      engine-written-state widening, Z19 the `.claude/`-only strip-to-empty case) already pins
      the drop-and-warn posture the ruling preserves. Verify those case ranges still exist at
      HEAD before citing them. *(completed: all four ranges confirmed present at HEAD via grep)*
- [x] Raise, without acting on it, whether `/home/benjamin/Projects/BimodalLogic/scripts/nolints.json`
      is still uncommitted there. Committing it is NOT this record's deliverable and must not be
      done under a source-store-scoped record; report the observed state only. *(completed:
      found CLEAN, committed by a later task there -- recorded in the summary's Follow-ups)*
- [x] Redeploy: `timeout 540 bash .claude/scripts/deploy-headless.sh` (Bash tool `timeout`
      parameter raised to 600000, per `context/patterns/external-process-wait.md` Rule 1). Note
      the deployed tree was already stale for the `git` extension before this task began.
      *(completed: RESULT=landed_verify_red -- deploy landed; one unrelated, pre-existing Gate
      20 per-file ceiling overage on skill-orchestrate/SKILL.md recorded as a non-blocking
      issue, not caused by or in scope of this task; see summary Follow-ups)*

**Timing**: 0.5 hours

**Depends on**: 1, 2

**Verification Tier**: full

**Scope Hypothesis**: asserts the V10 case ranges named above in
`agent-system/extensions/core/scripts/tests/test-git-commit-scoped.sh` — cited READ-ONLY, so it
is deliberately absent from `Files to modify`, which this plan's own new obligation governs only
for a path the phase may WRITE — and
that the `git` extension's deployed tree was stale at dispatch time (carried from this dispatch's
`<deploy-freshness-context>` block). Confirm both at HEAD — `grep -n` the suite for the Z-series
markers, re-read the freshness state — before citing either.

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration via `deploy-headless.sh`
- `specs/548_plan_contingency_file_scope_and_containment_drop/summaries/01_scope-hypothesis-contingency-path-obligation-summary.md` - the three rulings and the reasoned exclusion

**Verification**:
- `bash .claude/scripts/verify-touched.sh` over this task's touched paths is green, and the
  complete gate set is DEFERRED to the orchestration close (the once-per-invocation batch gate
  stage), not independently invoked here — this task runs under `/orchestrate`.
- Any deployed-vs-source drift gate deferred by Phase 1 is clean at or after this phase's
  redeploy, which is the point at which it is legitimately assertable.

## Testing & Validation

- [ ] The new `test-plan-file-scope-harvest.sh` case passes by name; every pre-existing case is
      untouched and still green.
- [ ] `bash .claude/scripts/validate-artifact.sh <path> plan|summary` accepts this plan and the
      summary.
- [ ] `generate-context-line-counts.sh --check` shows no `line_count` drift for `plan-format.md`.
- [ ] Phase 3's scoped touched-path check is green; the complete gate set is discharged at the
      orchestration close.

## Artifacts & Outputs

- `specs/548_plan_contingency_file_scope_and_containment_drop/plans/01_scope-hypothesis-contingency-path-obligation.md` (this plan)
- `specs/548_plan_contingency_file_scope_and_containment_drop/summaries/01_scope-hypothesis-contingency-path-obligation-summary.md`
- A new obligation subsection in `plan-format.md`; Stage 4 item 17 plus a MUST NOT entry in
  `planner-agent.md`; a header cross-reference in `plan-file-scope-harvest.sh`; one regenerated
  `line_count`; one behavior-pin case in `test-plan-file-scope-harvest.sh`.

## Rollback/Contingency

Every edit is additive prose, one additive test case, and one tool-regenerated number, so
reverting any phase is a scoped `git revert` of that phase's own commit — no data migration, no
dependent state. If a rollback must instead discard uncommitted work, use the
snapshot-then-rollback recipe in `context/contracts/recovery.md`'s rollback rung (including its
out-of-scope override flag), never a bare precautionary checkpoint. A redeploy is idempotent.
