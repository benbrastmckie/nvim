# Implementation Plan: Task #509

- **Task**: 509 - Make a redeploy phase declarable without polluting `file_scope`, and bar a
  pre-redeploy phase from asserting a deployed-vs-source drift gate
- **Status**: [IMPLEMENTING]
- **Effort**: 4 hours
- **Dependencies**: Task 446 (completed/archived), Task 452 (completed/archived)
- **Research Inputs**: specs/509_redeploy_phase_declaration_and_gate_criterion/reports/01_redeploy-phase-gate-criterion.md
- **Artifacts**: plans/01_redeploy-phase-gate-criterion.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `357012374`

## Overview

Half (i) of this record is already discharged in substance by archived task 446 and requires no
new rule — confirmed here by direct live read, not by trusting the research report. The only
residue is the dispatch's own VERIFY clause, which asks for a pinned harvest dry-run over a plan
containing a redeploy phase; the existing suite pins the two component behaviors separately but
not the combined three-entry shape the citing incident actually hit, so one fixture closes it.

Half (ii) is genuinely open: a new sibling subsection in `plan-format.md`'s `## Verification
Tiers`, propagated to `rules/plan-format-enforcement.md` and `agents/planner-agent.md` Stage 4
item 8, ruling advisory-prose-only on mechanical enforcement. Edits land in the source store
(`agent-system/extensions/core/**`) and are published by a final redeploy phase.

This plan is deliberately authored in the shape the new rule prescribes, making it the rule's
first worked instance: no pre-redeploy phase asserts a clean drift gate, and each such phase
defers gate 3 by name to Phase 4.

### Carried-Figure Re-Validation

The dispatch's Premise Re-Validation section flagged three lines. Each was checked against live
state; results stated explicitly, including where the description is confirmed unchanged.

| Carried claim | Verdict | Evidence |
|---|---|---|
| Source store is `agent-system/extensions/core/**`, redeploy via `deploy-headless.sh` | **CONFIRMED** | `.claude-extensions.json` resolves `core.source_dir` to `/home/benjamin/.config/nvim/agent-system/extensions/core`; directory exists locally |
| Gate 3 structurally cannot pass pre-redeploy; gate 4 passes cleanly | **CONFIRMED in kind, corrected in detail** | Gate 3 measured RED at `357012374`. But its red cause here is *not* this task's work (see baseline row below) |
| The line-count fix script "refuses to run outside a deployed tree" | **CORRECTED** | It refuses only when invoked as the *source-store* copy (`../..` resolves to a bogus root). The deployed copy `.claude/scripts/generate-context-line-counts.sh` runs fine and writes *to* the source store by design. No redeploy of this task's edits is needed to fix a `line_count` |
| Research report's "39-case suite" | **CORRECTED** | Live run: **53 assertions passed, 0 failed**, highest case number 32 |
| Half (i) already closed by task 446 | **CONFIRMED** | `plan-format.md:145-151` + `:242-263`; `plan-file-scope-harvest.sh:427-437` (`DEPLOYED_TREE_RE='^\.claude(/.*)?$'`); planner-agent Stage 4 items 9-10; test Cases 22/24/25/29 |
| Drift-gate set = gates 3, 5, 13 | **CONFIRMED** | `gate-registry.data`: exactly these three carry `input_corpus` `@extensions,.claude`. Gate 9 (`.claude/skills,.claude/extensions`) and gate 16 are deployed-only, correctly excluded |

### Measured Baselines (at starting commit `357012374`)

| Gate / check | Baseline | Note |
|---|---|---|
| Gate 3 (doc-lint, drift) | **RED — exactly 1 FAIL** | `deployed script content drift: scripts/lean-challenge-snapshot.sh`. Attributed by `git log` to concurrent sibling task 462's commit `28d3b23f1`, undeployed, entirely outside this task's `file_scope` |
| Gate 6 (agent contracts lint) | **GREEN** (0 failures) | Covers `core/agents/planner-agent.md` (`lint-agent-contracts.sh:341`) |
| Gate 20 (eager context budget) | **GREEN** | 72664 B, 0 volatile hits. `plan-format.md` is lazily loaded (0 `@`-imports resolved), so growing it cannot trip this gate |
| `generate-context-line-counts.sh --check` | **GREEN** — 613/613 exact, 0 mismatch | Run from the deployed copy |
| `test-plan-file-scope-harvest.sh` | **GREEN** — 53 passed, 0 failed | |
| `index-entries.json` `line_count` for `formats/plan-format.md` | **1446**, matching `wc -l` exactly | Coupled surface; see Phase 2 |

Because gate 3 is already red at the starting commit for a reason outside this task, the
preceding `### Baseline-relative criteria` rule *also* binds on it here, independently of the new
rule. Every criterion below that names gate 3 is therefore phrased baseline-relative against the
measured 1-FAIL baseline, never absolutely.

### Research Integration

Findings adopted: half (i) closed (re-verified); siting as a third sibling after `###
Baseline-relative criteria...` (line 999) and before `### Verification sweep independence` (line
1065); three-site propagation mirroring task 452's precedent; drift-gate set derived from the
registry rather than frozen in prose; advisory-only enforcement lean.

Findings extended by this plan's own measurement: the line-count-script correction above, which
materially changes the rule's content (it now distinguishes two red causes with different
discharge points, so an author does not over-defer as the citing incident did), and the live
cross-task gate-3 baseline, which supplies the rule's worked example.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in the delegation context and no `roadmap_flag` was set; Stages
2.5/2.6 were skipped. `specs/ROADMAP.md` is not read or written by this plan.

### Territory Re-Check (performed at plan time, as the dispatch requires)

The dispatch asked whether the five unedged `plan-format.md` co-declarers have converged. All
five are **archived/completed**, so no edge is needed: `specs/archive/493_plan_format_tier_justification_fixes`,
`specs/archive/464_plan_cross_phase_line_budget_consistency`,
`specs/archive/360_validate_carried_unverified_names_a_source`,
`specs/archive/459_cross_task_traceability_and_changelog_verdict`,
`specs/archive/504_lean_goals_block_harvest_contract`. Both blanket-prefix declarers are archived
too (`specs/archive/435_reword_dead_lifecycle_command_prose_per_class`,
`specs/archive/448_contain_deliberate_break_source_mutations`). Both filed dependencies (446,
452) are archived, so their sections are free to extend.

The only live concurrency is sibling task 462 (`implement`), whose real files are all in the lean
extension and disjoint from this task's. The two tasks share only the `__WHOLE_TREE__` sentinel —
an expected admission-time serialization signal, not a file conflict. See Risks.

## Goals & Non-Goals

**Goals**:
- Record the half (i) ruling (option 3 was already implemented) and close the dispatch's VERIFY
  clause with one combined redeploy-shape fixture.
- Add the half (ii) sibling rule to `plan-format.md`, stating WHEN / WHAT / WHERE / not-a-deviation.
- Propagate it to `rules/plan-format-enforcement.md` and `agents/planner-agent.md` Stage 4 item 8.
- Rule explicitly on mechanical enforcement and record the ruling with its reasoning.
- Publish via redeploy.

**Non-Goals**:
- Any change to gate 3, 5, or 13's own pass/fail logic (HARD CONSTRAINT: do not weaken gate 3).
- A `validate-artifact.sh` mechanical check (ruled against in Phase 2; reasoning recorded).
- `hoist_batch_gate_deferral_directive`'s subject (plan-literal vs. dispatch-level deferral
  directives). Cited only as corroborating evidence.
- The `plan-format-enforcement.md` whole-tree-claim echo gap the research noted — pre-existing,
  outside this record's ASK, left for a future record.
- Re-implementing half (i)'s harvester or format rule.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Phase 4's whole-tree redeploy also deploys sibling task 462's in-flight lean script, clearing a drift this task did not own | M | H | Expected, not a defect: a whole-tree regeneration cannot be partial. Phase 4 records that its gate-3 improvement includes the sibling's file, and asserts gate 3 baseline-relative rather than claiming credit for an absolute green |
| Sibling 462 commits further source-store work between this plan's measurement and Phase 4, re-reddening gate 3 | M | M | Phase 4's criterion is baseline-relative and attributes any residual drift by `git log`, distinguishing a sibling's file from this task's own |
| New prose carries task-number or record-versioning language into `agent-system/**` | M | M | Every authoring phase's task list names the two rules explicitly; Phase 4 runs the task-reference lint (gate 4) and gate 24 |
| Editing `plan-format.md` makes the `index-entries.json` `line_count` stale, which is commit-blocking under the hard default of `INDEX_TRUTH_GATE_MODE` | M | H | Declared as a coupled surface in Phase 2's own `Files to modify` and regenerated in that same phase — not deferred |
| The new subsection bloats an already-long standard | L | M | Target ≤45 lines, pointing at the sibling sections by name rather than restating them, per the dispatch's HARD CONSTRAINT |
| A mechanical check, if built, misfires | L | M | Ruled advisory-only in Phase 2 with two concrete misfire mechanisms recorded |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 2 |
| 3 | 4 | 1, 2, 3 |

Phases within the same wave can execute in parallel. Phases 1 and 2 touch disjoint files.

---

### Phase 1: Pin the Combined Redeploy-Phase Harvest Shape [COMPLETED]

**Goal**: Close the dispatch's half (i) VERIFY clause by pinning, in one fixture, the exact
three-entry shape a redeploy phase produces — the sentinel, a real source-store path, and an
explicitly-named deployed `.claude/**` path in the same `Files to modify` block — demonstrating
the chosen representation (sentinel survives, deployed paths refused) in a single dry-run.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/tests/test-plan-file-scope-harvest.sh` Cases
      22, 24, 25 and 29 immediately before editing (sibling-concurrency rule), confirming the
      helper names (`assert_json_array_eq`, `common_test_pass`/`common_test_fail`) and the
      highest existing case number. *(completed: highest existing case was 32)*
- [x] Append one new case, numbered after the current highest, whose fixture is a redeploy phase
      declaring in ONE block: `` `__WHOLE_TREE__` ``, a real source-store path, and two or three
      deployed `.claude/**` paths (mirroring the citing incident's triple). *(completed: Case 33,
      three deployed paths)*
- [x] Assert the harvested array contains exactly the sentinel and the real source-store path,
      in order; assert exit 0; assert stderr names each refused `.claude/**` entry. *(completed)*
- [x] Add a one-line comment above the case recording that this is the redeploy-phase shape, with
      no task-number reference and no record-versioning language. *(completed)*
- [x] Run the suite and confirm every pre-existing assertion still passes unchanged. *(completed:
      53 -> 56 passed, 0 failed)*

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: The edit is confined to one test file, whose touched path
`suite_selection_select` maps to exactly two suites — `test-plan-file-scope-harvest.sh` and
`test-skill-base-lifecycle.sh` — both run here via
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-plan-file-scope-harvest.sh,test-skill-base-lifecycle.sh`,
which together cover every code path the edit can affect.

**Scope Hypothesis**: One new case, raising the suite from a measured 53 passing assertions to
roughly 56-57 (one array assertion, one exit-code assertion, one or two stderr assertions), with
all 53 existing assertions unchanged. Confirm at implementation time by comparing the summary
line before and after; if any pre-existing assertion count or outcome shifts, stop — that means
the fixture perturbed shared state rather than adding to it.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-plan-file-scope-harvest.sh` - append one
  combined redeploy-shape fixture and its assertions

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-plan-file-scope-harvest.sh,test-skill-base-lifecycle.sh`
  reports 0 failures across both selected suites.
- `bash agent-system/extensions/core/scripts/tests/test-plan-file-scope-harvest.sh` reports
  `Failed: 0`, with a passing-assertion count strictly greater than the measured baseline of 53.
- The new case's own assertions appear by name in the output.
- Gate 3 (doc-lint) is NOT asserted by this phase: this file is a source-store script whose
  deployed copy will drift until Phase 4. Deferred by name to Phase 4.

---

### Phase 2: Add the Pre-Redeploy Drift-Gate Rule to plan-format.md [COMPLETED]

**Goal**: Add one `###`-level sibling subsection stating the half (ii) rule, and rule on
mechanical enforcement, keeping the coupled `line_count` surface consistent in this same phase.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/context/formats/plan-format.md` lines 987-1072
      immediately before editing, confirming `### Baseline-relative criteria for a gate that is
      not green at the starting commit` still ends just before `### Verification sweep
      independence` (measured at line 1065 at plan time). *(completed: span unchanged)*
- [x] Insert the new subsection between those two headings, titled to name its own trigger (for
      example `### Pre-redeploy criteria for a deployed-vs-source drift gate`), covering:
      *(completed)*
      - **WHEN it binds**: a phase's criterion invokes a gate that structurally compares the
        deployed tree against the source store, AND the same plan contains a later phase
        declaring `` `__WHOLE_TREE__` ``. Identify such a gate from `scripts/gate-registry.data`
        (an `input_corpus` naming both `@extensions` and `.claude`, whose gate body's `[SKIP]`
        branch states it compares against the source store) — never a gate-number list frozen in
        prose.
      - One short paragraph distinguishing it from the preceding sibling: that rule binds on a
        gate not green at the STARTING commit; this one binds on a gate the task's OWN earlier
        phases turn red by committing correct-but-undeployed source-store edits. A plan can
        satisfy the preceding rule fully and still carry this defect.
      - **WHAT the criterion must say instead**: a dischargeable verdict — the phase's own scoped
        suites and source-store-only lints — plus the drift gate deferred BY NAME to the later
        redeploy phase, identified by phase number. Never an absolute "exits 0"/"passes cleanly".
      - The two-discharge-point distinction, so an author does not over-defer: content drift for
        an earlier phase's committed edits genuinely waits for the redeploy, whereas a SOURCE
        `index-entries.json` `line_count` staleness from this phase's own doc edit is fixable in
        that same phase via the deployed `scripts/generate-context-line-counts.sh --write`, which
        writes to the source store and needs only an already-deployed `scripts/` tree to run
        from. Point at `### Coupled-generated-surface declaration obligation` by name.
      - **WHERE legitimately asserted**: at or after the plan's own redeploy phase, which is also
        where a fix requiring a deployed tree can run.
      - **Not a deviation**: a deferral stated up front in the plan is the correct shape; a phase
        that defers the drift gate and passes everything in its own power has met its criterion
        exactly, and recording a deviation there mislabels a correct outcome.
      - **Enforcement level**: advisory prose only, with the ruling's reasoning (below).
- [x] Record the mechanical-enforcement ruling in that `Enforcement level` line, naming two
      concrete misfire mechanisms: (a) absolute-vs-deferred is a natural-language judgment — a
      legitimately baseline-relative criterion such as "gate 3 baseline-unchanged at 1 FAIL"
      contains no deferral keyword yet is correct, so keying on deferral-word absence false-flags
      it; (b) a criterion may invoke `check-extension-docs.sh` directly instead of
      `verify-deploy.sh --only-gate 3`, so a check keyed on gate numbers would pass a plan
      carrying the identical defect and give false assurance. Mirror the sibling sections'
      phrasing rather than inventing a new one. *(completed)*
- [x] Keep the subsection to roughly 45 lines or fewer, pointing at the sibling sections and at
      `` `__WHOLE_TREE__` `` by name instead of restating their mechanics. *(completed: 42 lines)*
- [x] Verify no task-number reference and no record-versioning language ("no longer",
      "previously", "formerly", "supersedes") entered the new prose. *(completed: grep clean)*
- [x] Regenerate the coupled surface in this same phase:
      `bash .claude/scripts/generate-context-line-counts.sh --write`, then confirm the
      `formats/plan-format.md` entry's `line_count` matches `wc -l` of the edited file.
      *(completed: 1446 -> 1488, matching `wc -l`)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: The edit is one documentation subsection plus its derived `line_count`
entry; `bash .claude/scripts/generate-context-line-counts.sh --check` is the covering check for
the only mechanically-derived surface the edit moves.

**Scope Hypothesis**: Two files, one inserted subsection of ≤45 lines, raising
`plan-format.md` from a measured 1446 lines to roughly 1485-1491 and its `index-entries.json`
`line_count` by the same delta, with no other entry's `line_count` changing. Confirm at
implementation time: `generate-context-line-counts.sh --check` must report exactly 613 entries
with 0 mismatch after the `--write`, and `git diff` on `index-entries.json` must show exactly one
changed `line_count` line.

**Files to modify**:
- `agent-system/extensions/core/context/formats/plan-format.md` - insert the new `###`
  subsection between the baseline-relative section and `### Verification sweep independence`
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: the entry for
  the plan-format file, whose `line_count` is regenerated in this same phase because the
  check that detects its staleness is commit-blocking, since `INDEX_TRUTH_GATE_MODE` defaults
  to the hard setting

**Verification**:
- `bash .claude/scripts/generate-context-line-counts.sh --check` reports 0 numeric mismatch, 0
  null, 0 missing source across all 613 entries (baseline: 613/613 exact).
- `grep -n '^### ' agent-system/extensions/core/context/formats/plan-format.md` shows the new
  heading sited between the baseline-relative heading and `### Verification sweep independence`.
- `bash .claude/scripts/check-task-references.sh` reports no new finding for the edited file.
- Gate 3 (doc-lint) is NOT asserted by this phase. Its deployed-vs-source content-drift lane
  cannot clear until the redeploy, and it is additionally red at the starting commit for a
  sibling's reason. Deferred by name to Phase 4, where it is asserted baseline-relative. This
  deferral is stated here up front and is not a deviation.

---

### Phase 3: Propagate to the Enforcement Checklist and the Planner Contract [COMPLETED]

**Goal**: Mirror task 452's established three-site propagation so a plan author meets the rule in
the checklist and the planning agent meets it in its own contract, not only in the format file.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/rules/plan-format-enforcement.md` (68 lines at plan
      time; its existing baseline-relative paragraph occupies lines 59-68, ending the file) and
      confirm the paragraph is still present and still carries its own
      `**Current enforcement level**:` line. *(completed: confirmed unchanged)*
- [x] Append one new paragraph after it, pointing at the new `plan-format.md` subsection by its
      exact heading name, stating the rule in one or two sentences, and closing with
      `**Current enforcement level**: advisory prose only, with no corresponding
      scripts/validate-artifact.sh check.` *(completed)*
- [x] Re-read `agent-system/extensions/core/agents/planner-agent.md` Stage 4 item 8 and confirm
      the existing baseline-relative `MUST`/`MUST NOT` bullet pair is still present (measured at
      roughly lines 250-258 at plan time) and that item 9 still begins
      `**Declare a Whole-Tree-Claim Phase Honestly**`. *(completed: confirmed unchanged)*
- [x] Insert one `MUST` bullet and one `MUST NOT` bullet into item 8, directly after the existing
      baseline-relative bullets and before item 9. The `MUST` bullet: when a phase's criterion
      names a deployed-vs-source drift gate and a later phase declares `` `__WHOLE_TREE__` ``,
      phrase the criterion as the phase's own dischargeable suites plus that gate deferred by
      name to the redeploy phase. The `MUST NOT` bullet: do not phrase an absolute clean pass on
      such a gate before the redeploy phase, and do not defer a source-store `line_count` fix
      that the editing phase can make itself. Both point at the new subsection by name.
      *(completed)*
- [x] Leave item 9 untouched — it already fully covers half (i) and is a disjoint concern.
      *(completed: grep -c returns 1)*
- [x] Verify no task-number reference and no record-versioning language entered either file.
      *(completed: clean)*

**Timing**: 1 hour

**Depends on**: 2

**Verification Tier**: interface

**Tier Justification**: The edit changes an agent contract file that `lint-agent-contracts.sh`
covers by name (`core/agents/planner-agent.md`, that script's line 341), so gate 6 is the
specific covering check and no cheaper local run exercises it.

**Scope Hypothesis**: Two files, one appended paragraph and one inserted bullet pair; no existing
paragraph or bullet reworded, and item 9 byte-unchanged. Confirm at implementation time with
`git diff --stat` (expect two files, additions only, no deletions outside the insertion points)
and by confirming item 9's text is absent from the diff.

**Files to modify**:
- `agent-system/extensions/core/rules/plan-format-enforcement.md` - append one echo paragraph
  with its own enforcement-level line
- `agent-system/extensions/core/agents/planner-agent.md` - insert one `MUST`/`MUST NOT` bullet
  pair into Stage 4 item 8

**Verification**:
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 6` reports PASS with 0 failures
  (baseline: PASS, 0 failures), confirming the planner contract edit did not break the agent
  contracts lint.
- `bash .claude/scripts/check-task-references.sh` reports no new finding for either file.
- `grep -c 'Declare a Whole-Tree-Claim Phase Honestly' agent-system/extensions/core/agents/planner-agent.md`
  returns 1, confirming item 9 is intact.
- Gate 3 (doc-lint) is NOT asserted by this phase, for the same structural reason as Phases 1-2.
  Deferred by name to Phase 4.

---

### Phase 4: Redeploy and Verify [COMPLETED]

**Goal**: Publish the source-store edits into the deployed tree and assert the drift gate at the
one point in this plan where it is legitimately assertable.

**Tasks**:
- [x] Confirm Phases 1-3 are committed and the working tree holds no uncommitted edit of this
      task's own files. *(completed)*
- [x] Check `git log` and `git status` for sibling task 462 activity since the plan-time
      measurement, and record what the redeploy will carry that is not this task's own.
      *(completed: sibling task 462 had already run its own redeploy, commit `453c4e41f`,
      clearing the measured baseline FAIL independently of this task)*
- [x] Redeploy with the bounded-wait idiom the tooling requires:
      `timeout 540 bash .claude/scripts/deploy-headless.sh`, with the Bash tool timeout raised to
      600000 (not its 120000 ms default), per `context/patterns/external-process-wait.md` Rule 1.
      *(completed)*
- [x] Re-run `bash .claude/scripts/generate-context-line-counts.sh --check` and confirm it still
      reports 0 mismatch after the redeploy. *(completed: 613/613 exact)*
- [x] Run gate 3 and attribute every residual finding by `git log` to either this task or a
      sibling, recording the attribution. *(completed: gate 3 is PASS, 0 FAIL post-redeploy,
      better than the measured 1-FAIL baseline; deploy-headless.sh's own internal full sanity
      pass separately surfaced 1 unrelated gate-4 finding, attributed to a pre-existing stray
      untracked file outside this task's file_scope — see issues.jsonl)*
- [x] Run the scoped touched-path checks for this task's own files, then defer the complete gate
      battery to the orchestration close. *(completed: verify-touched.sh, 13 suites, 13 passed,
      0 owed)*

**Timing**: 0.75 hours

**Depends on**: 1, 2, 3

**Verification Tier**: full

**Commit Mode**: per-substep

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration through the deploy script. Per
  the whole-tree-claim declaration rule, the sentinel is the honest declaration and no deployed
  path is named here — which is exactly the representation half (i) of this record ruled on,
  making this phase its own worked example.

**Verification**:
- `timeout 540 bash .claude/scripts/deploy-headless.sh` completes successfully and the deployed
  copies of all four edited source files match their sources.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3` reports **no NEW finding
  relative to the measured baseline of exactly 1 FAIL** at starting commit `357012374` (that
  baseline FAIL being sibling task 462's `scripts/lean-challenge-snapshot.sh` content drift,
  which this whole-tree redeploy is expected to clear as an unavoidable side effect). Phrased
  baseline-relative, not absolutely, because gate 3 was already red at the starting commit for a
  reason outside this task's scope. Any residual finding must be attributed by `git log` to a
  sibling's file before this criterion is judged met.
- `bash .claude/scripts/generate-context-line-counts.sh --check` reports 613 entries, 0 mismatch.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 6` reports PASS (baseline: PASS).
- `bash agent-system/extensions/core/scripts/tests/test-plan-file-scope-harvest.sh` reports
  `Failed: 0`.
- The complete gate set is **deferred to the orchestration close** (Move 4), which is where this
  orchestration invocation's once-per-invocation full battery is discharged. This phase's own
  in-dispatch obligation is the scoped touched-path checks above plus that explicit deferral, not
  an independent full-battery invocation.

---

## Testing & Validation

- [x] `test-plan-file-scope-harvest.sh`: `Failed: 0`, assertion count above the 53 baseline.
      *(completed: 56 passed, 0 failed)*
- [x] `generate-context-line-counts.sh --check`: 0 mismatch, 0 null, 0 missing source.
      *(completed: 613/613 exact)*
- [x] Gate 6: PASS, 0 failures (unchanged from baseline). *(completed)*
- [x] Gate 3: no new finding relative to the measured 1-FAIL baseline, with residual findings
      attributed. *(completed: PASS, 0 FAIL post-redeploy)*
- [x] `check-task-references.sh`: no new finding for any of the four edited source files.
      *(completed: confirmed clean for all five edited files; one pre-existing, unrelated
      repo-root finding recorded separately in issues.jsonl)*
- [x] The new `plan-format.md` subsection is sited between the baseline-relative subsection and
      `### Verification sweep independence`, and is ≤45 lines. *(completed: 42 lines)*
- [x] No task-number reference or record-versioning language in any file landing under
      `agent-system/**`. *(completed: grep clean across all five edited files)*

## Artifacts & Outputs

- A new `###` subsection in `agent-system/extensions/core/context/formats/plan-format.md`.
- An echo paragraph in `agent-system/extensions/core/rules/plan-format-enforcement.md`.
- A `MUST`/`MUST NOT` bullet pair in `agent-system/extensions/core/agents/planner-agent.md`
  Stage 4 item 8.
- One combined redeploy-shape fixture in
  `agent-system/extensions/core/scripts/tests/test-plan-file-scope-harvest.sh`.
- A regenerated `line_count` in `agent-system/extensions/core/index-entries.json`.
- A redeployed `.claude/` tree.
- The recorded half (i) ruling and the recorded mechanical-enforcement ruling, both carried in
  the prose above and in this task's summary.

## Rollback/Contingency

All five edits are additive to existing files, so reverting is a per-file `git revert` of the
phase commit followed by a redeploy. Take a non-reverting checkpoint before Phase 4
(`bash .claude/scripts/git-snapshot.sh 509 --no-revert`) because that phase regenerates the whole
deployed tree while a sibling is live.

If Phase 4's gate 3 reports a finding attributable to this task's own files, the contingency is to
fix forward within Phase 4 rather than revert, since the deployed tree is a disposable artifact
and a partial redeploy is not a valid resting state. If the redeploy itself fails, the deployed
tree is regenerable from the source store at any time by re-running `deploy-headless.sh`, so no
source-store revert is required to restore a working state.
