# Implementation Plan: Task 593

- **Task**: 593 - Six amendments to the plan-authoring contract
- **Status**: [IMPLEMENTING]
- **Effort**: 5 hours
- **Dependencies**: None
- **Research Inputs**: None (route verdict `light_plan`; the description is a specification)
- **Artifacts**: plans/01_six-plan-authoring-amendments.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Six independent amendments to the plan-authoring contract land in one pass over
`agent-system/extensions/core/context/formats/plan-format.md`, so six records do not serialize on
one file, plus the satellite surfaces that cite it and the two checkers that enforce it. Each rule
states its own enforcement level in the style of the file's existing `### Enforcement level (...)`
subsections: advisory-first, `--strict` promotion today, a stated promotion criterion, and an
honestly-stated residue. Done when all six rules carry an enforcement level in `plan-format.md`
and the Lean compliance suite plus `validate-artifact.sh`'s existing tests pass.

## Decisions

1. **Amendment 3 takes the cheaper second route.** The sanctioned route for a decision-gated plan
   is the EXISTING explicit non-`refutation` value, whose documented response is
   `compliance_check: "skipped"` with a stated reason. No `conditional` enum value is added: the
   mechanism already reaches the honest outcome, and a new value would need new check semantics in
   `lean-plan-compliance-check.sh` plus new fixtures for no gain. `refutation` and mixed-polarity
   behaviour are untouched.
2. **Amendment 6 does not cite "Check D5".** Verified at plan time in `validate-state.sh`: D5 is
   the per-type artifact-loss invariant; dependency-cycle detection belongs to the `--deep`
   block's **dependency-graph integrity** check (dangling dependencies, self-references, cycles).
   The description's `D5` label is carried-unverified. New guidance cites `validate-state.sh
   --deep` and names the dependency-graph integrity check, never `D5`. Which checks run in which
   mode does not change.
3. **Amendment 1's "measured" resolves to an existing command.**
   `lean-challenge-snapshot.sh <task> <project_root> --dry-run --compile` compiles the assembled
   module in a scratch location and exits `74` on a compile failure, but announces a SKIP with the
   exit status unchanged when no toolchain or Lake project is detectable. That SKIP branch is why
   `unpinned` and `gate-dependent` markers are needed beside `measured`.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |

### Phase 1: Survey the Light-Tier Size Residue and Settle Amendment 5 [COMPLETED]

**Goal**: Measure how often a `light` plan exceeds the 10240-byte target and what the overage is,
then choose amendment 5's route from the measurement rather than ahead of it.

**Tasks**:
- [x] For every non-terminal, plan-linked task in `specs/state.json`, resolve the linked plan's
      `**Plan Tier**:` and `wc -c`; record the `light` set, its sizes, and how many exceed 10240.
      *(completed: 2 light plans (593, 888), both over target)*
- [x] For each over-target `light` plan, measure the byte share of enumerated regions (per-phase
      `Files to modify` lists, task checklists, dependency tables) versus prose.
      *(completed: ~28% enumerated in both, prose dominates)*
- [x] Choose ONE route and record it with the figures: (a) an enumeration allowance in
      `plan-format.md`'s `## Plan Tiers` guidance, (b) a `validate-artifact.sh` change measuring
      the plan minus its enumerated regions, or (c) no change. Do NOT raise 10240 until the
      observed size fits. *(completed: route (c), no change — measurement contradicts the
      enumeration-dominance hypothesis; see records/light-tier-size-survey.md)*
- [x] Write the survey, per-plan figures, and chosen route to `records/light-tier-size-survey.md`.
      *(completed)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: prose

**Tier Justification**: `suite_selection_select` over this phase's only declared path returns
`__FULL_SWEEP__` alone — a `specs/**` path maps to no suite by design — so per plan-format.md's
`specs/**` sub-case the honest covering check is the `prose` row's diff read-through.

**Scope Hypothesis**: the overage is hypothesized to be dominated by enumerated regions, making
route (a) or (b) likelier than (c); confirm from the measured split, never from this line. The
12,509-byte figure in the description is itself carried-unverified — re-measure that plan at HEAD.
This plan is itself an over-target `light` plan and belongs in the surveyed set.

**Files to modify**:
- `specs/593_pinned_lean_challenge_signature_measurement/records/light-tier-size-survey.md` - the survey, per-plan figures, and chosen route

**Verification**:
- The record names every `light` plan measured, its size, its enumerated/prose split, and one
  explicitly chosen route with a stated reason.
- Diff read-through of the record; no suite maps to a `specs/**` path.

---

### Phase 2: Land All Six Rules in plan-format.md [COMPLETED]

**Goal**: One pass over `plan-format.md` adding all six rules, each with its own enforcement-level
subsection in the file's established style.

**Tasks**:
- [x] **A1 measured pins** (`## Lean Challenge Statements`): define `measured` operationally — the
      `--dry-run --compile` command, the evidence (exit status plus the compile verdict), and where
      it is recorded (beside the pinned declarations) — plus `unpinned` and `gate-dependent` for
      the SKIP and no-toolchain branches, and what the compliance checker does with an unmeasured
      pin. State that Statement Fidelity is unchanged: the point is to surface disagreement at plan
      time, never to license weakening a pin. *(completed: new `### Measured, Unpinned, and
      Gate-Dependent Pins` subsection plus a `<!-- lean-challenge-pin-status:... -->` marker
      convention)*
- [x] **A2 symmetric pairs** (`## Implementation Phases (format)`): a phase claiming both
      directions of a pair, a biconditional, or a round trip sizes and schedules each direction
      separately; an iteration or closure obligation on an already-landed primitive is its own
      named task item. *(completed: new `### Symmetric-pair phase sizing obligation` subsection)*
- [x] **A3 decision gates** (`## Goal Polarity`): name the existing explicit non-`refutation` value
      plus its `skipped` verdict as the sanctioned route (Decision 1). Add no enum value; leave
      `refutation` and mixed-polarity text unchanged. *(completed: no enum value added)*
- [x] **A4 generated files** (`### Counts-are-hypotheses obligation` and the Files-to-modify
      obligations): separate generator-written files from hand-edited read-only ones as distinct
      categories, and settle how a generator-written file meets the Scope-Hypothesis obligation and
      a sibling's `file_scope` claim — so a risk table and a phase's regeneration surface cannot
      disagree. *(completed: new `### Generated files are a distinct category from hand-edited
      files` subsection)*
- [x] **A5 enumerated plans** (`## Plan Tiers`): apply Phase 1's chosen route. If the route is the
      checker, guidance and implementation must state the same figure. *(completed: route (c), no
      change; "Light-tier size target" paragraph now records the survey's outcome)*
- [x] **A6 `--deep`**: a verification criterion citing the dependency-cycle check must name
      `validate-state.sh --deep`, because the dependency-graph integrity check runs only in the deep
      block (Decision 2). Change nothing about which checks run in which mode. *(completed: worked
      instance added under "Naming a tool's entry point in verification criteria", citing the check
      by description rather than by a lettered ID)*
- [x] Add one `### Enforcement level (...)` subsection per rule: blocking or advisory, `--strict`
      behaviour, promotion criterion, and a residue stated as measured or UNMEASURED with its reason.
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --write` and commit the refreshed
      `line_count` row for `formats/plan-format.md` in this same phase. *(completed: ran
      `--write --only agent-system/extensions/core/context/formats/plan-format.md`; 1 changed,
      `--check` now reports CHECK PASSED)*

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: the covering check is `bash .claude/scripts/verify-touched.sh` over this
phase's two declared paths, which reaches this format contract's cross-module consumers — dispatch
composition, file-scope harvesting, and artifact validation — that a `local` single-file lint would
not, while the deploy-wide surfaces `full` exists for are not touched until Phase 4.

**Files to modify**:
- `agent-system/extensions/core/context/formats/plan-format.md` - all six rules plus six enforcement-level subsections
- `agent-system/extensions/core/index-entries.json` - refreshed `line_count` for the `formats/plan-format.md` row (coupled generated surface)

**Verification**:
- All six rules present, each with an enforcement level stated as blocking or advisory.
- `bash .claude/scripts/verify-touched.sh --task-dir <task_dir> agent-system/extensions/core/context/formats/plan-format.md agent-system/extensions/core/index-entries.json` — green. Because `verify-touched.sh` resolves against the deployed tree first, the real evidence for this still-undeployed source edit is a direct source-store run of the selected suites from `agent-system/extensions/core/scripts/tests/`.
- `bash .claude/scripts/generate-context-line-counts.sh --check` reports CHECK PASSED.
- The deployed-vs-source drift gate is NOT asserted clean here; it is deferred by name to Phase 4's redeploy.

---

### Phase 3: Satellite Surfaces and the Two Checkers [COMPLETED]

**Goal**: Bring the citing surfaces and the enforcing scripts into agreement with the settled text.

**Tasks**:
- [x] `planner-agent.md`: add the authoring obligations for A1 (a lean plan's pin carries a
      `measured`/`unpinned`/`gate-dependent` marker) and A2 (size and schedule each direction of a
      symmetric claim separately) to Stage 4 and the MUST NOT list, each pointing at
      `plan-format.md` rather than restating it. *(completed: items 18/19 plus MUST NOT bullets
      18/19)*
- [x] `hard-mode-routing.md`: record A2 under the H8 phase-sizing technique as the domain
      elaboration for symmetric-pair phases. *(completed)*
- [x] `lean/rules/plan-compliance.md`: extend Statement Fidelity with the unmeasured-pin case and
      its enforcement level, in that file's existing subsection style. *(completed)*
- [x] `lean-plan-compliance-check.sh`: implement A1's unmeasured-pin handling at the Final
      Verification Stage spot-check, advisory-first and consistent with the enforcement level Phase
      2 wrote. Add fixtures to `test-lean-plan-compliance-check.sh` pinning a measured pin, an
      unmeasured pin, each marker, and a no-false-positive negative case. *(completed: 39/39 pass,
      5 new fixtures C35-C39, plus a marker+evidence addition to the pre-existing C22 fixture to
      keep it clean of the new advisory)*
- [x] CONDITIONAL (only if Phase 1 chose the checker route): implement A5 in
      `validate-artifact.sh`'s light-tier size gate so it measures the plan minus its enumerated
      regions. Runs must show it PASSING the enumerated plan Phase 1 re-measured and still WARNING
      on a prose plan of the same size; guidance and implementation state the same figure.
      *(deviation: skipped — Phase 1 chose route (c), no change; `validate-artifact.sh` is
      deliberately left untouched, per this task's own Scope Hypothesis above)*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --write` for the
      `guides/hard-mode-routing.md` row. *(completed: 1 changed (170 -> 175), `--check` now
      reports CHECK PASSED)*

**Timing**: 2 hours

**Depends on**: 2

**Verification Tier**: full

**Tier Justification**: `hard-mode-routing.md` and `lean/rules/plan-compliance.md` are
cross-cutting guidance surfaces belonging to no mapped suite class, so no cheaper tier's narrowing
reaches them; this phase additionally edits the shared index registration, whose consumers span
every loaded extension.

**Scope Hypothesis**: `validate-artifact.sh` is touched ONLY if Phase 1 chose the checker route; it
is declared here so the path is harvested into `file_scope` either way. Confirm Phase 1's recorded
route before editing it; if the route was (a) or (c), record that the file was deliberately left
untouched.

**Files to modify**:
- `agent-system/extensions/core/agents/planner-agent.md` - A1/A2 authoring obligations
- `agent-system/extensions/core/context/guides/hard-mode-routing.md` - A2 under H8
- `agent-system/extensions/lean/rules/plan-compliance.md` - unmeasured-pin case under Statement Fidelity
- `agent-system/extensions/lean/scripts/lean-plan-compliance-check.sh` - A1 unmeasured-pin handling
- `agent-system/extensions/lean/scripts/tests/test-lean-plan-compliance-check.sh` - fixtures for each marker and the negative case
- `agent-system/extensions/core/scripts/validate-artifact.sh` - A5 enumerated-region measurement (conditional on Phase 1's route)
- `agent-system/extensions/core/index-entries.json` - refreshed `line_count` for the `guides/hard-mode-routing.md` row

**Verification**:
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check —
  `bash .claude/scripts/verify-touched.sh --task-dir <task_dir> <this phase's touched paths>` —
  plus an explicit deferral of the complete gate set to the orchestration close. It does not invoke
  the full battery itself.
- `bash agent-system/extensions/lean/scripts/tests/test-lean-plan-compliance-check.sh` passes with
  the new fixtures; `bash agent-system/extensions/core/scripts/tests/test-validate-artifact.sh`
  passes whether or not the conditional edit was taken. Both are run from the source store, since
  `verify-touched.sh` reaches the deployed copies first.
- The deployed-vs-source drift gate is deferred by name to Phase 4's redeploy, not asserted here.

---

### Phase 4: Redeploy and Close [COMPLETED]

**Goal**: Regenerate the deployed tree so every edited source-store file reaches its consumers, and
close the task's verification.

**Tasks**:
- [x] `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree. *(completed:
      landed, RESULT=landed_verify_red -- the deploy itself landed cleanly; the 3/43 fast-gate
      findings all trace to the concurrent sibling task 888's still-mid-authoring `translation`
      extension manifest, not to this task's own touched paths; recorded non-blocking in the
      issue log)*
- [x] Re-check the deployed-vs-source drift gate and `generate-context-line-counts.sh --check`.
      *(completed: `--check` reports CHECK PASSED, 637/637 exact; deployed `plan-format.md` is
      byte-identical to the source-store copy)*
- [x] Confirm the deployed `plan-format.md` carries all six rules with an enforcement level each,
      matching the source. *(completed: diff against source is empty; all six new subsections
      present)*

**Timing**: 30 minutes

**Depends on**: 3

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase runs `deploy-headless.sh`, regenerating the entire deployed tree

**Verification**:
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check —
  `bash .claude/scripts/verify-touched.sh --task-dir <task_dir> <this task's touched paths>` — plus
  an explicit deferral of the complete gate set to the orchestration close (the batch gate stage).
  It does not invoke the full battery itself. A standalone, non-orchestrated run instead invokes
  `bash .claude/scripts/verify-deploy.sh` directly.

## Testing & Validation

- [x] All six rules present in `plan-format.md`, each with an enforcement level stated as blocking
      or advisory (the task's DONE WHEN bar). *(completed)*
- [x] `test-lean-plan-compliance-check.sh` passes with the new unmeasured-pin fixtures.
      *(completed: 39/39 pass)*
- [x] `test-validate-artifact.sh`'s existing tests pass. *(completed: 208/208 pass)*
- [x] If A5 changed the checker: a run shows it passing the re-measured enumerated plan and still
      warning on a prose plan of the same size, guidance and implementation stating one figure.
      *(deviation: N/A -- A5 did not change the checker; route (c), no change, per Phase 1)*
- [x] `generate-context-line-counts.sh --check` reports CHECK PASSED after the redeploy.
      *(completed: 637/637 exact)*

## Artifacts & Outputs

- `specs/593_pinned_lean_challenge_signature_measurement/records/light-tier-size-survey.md`
- Six amended rules plus six enforcement-level subsections in `plan-format.md`
- Amended `planner-agent.md`, `hard-mode-routing.md`, `lean/rules/plan-compliance.md`
- Amended `lean-plan-compliance-check.sh` and its suite; conditionally `validate-artifact.sh`
- A regenerated deployed `.claude/` tree

## Rollback/Contingency

Every phase is additive prose or an advisory-first check, so reverting is per-file. Before any
rollback that would discard uncommitted work, snapshot per `context/contracts/recovery.md`'s
rollback rung (including its out-of-scope override flag for a deliberate whole-tree revert), then
revert. A checker edit that proves too noisy is reverted alone, leaving its prose rule in place at
advisory level — the prose rule stands without the lint.
