# Implementation Plan: Task #559

- **Task**: 559 - Stop one low-specificity shared path from producing duplicate-of-open, and settle Component 7 under /orchestrate
- **Status**: [IMPLEMENTING]
- **Effort**: 3 hours
- **Dependencies**: `corroboration_gated_backlog_prompt` (the `--audit-verdict` argv-overflow record) — measured discharged: completed and archived, and the argv ceiling landed at `959ad3db1` (2026-12-15)
- **Research Inputs**: specs/559_backlog_audit_duplicate_predicate_component7/reports/01_duplicate-predicate-component7.md
- **Artifacts**: plans/01_duplicate-predicate-component7.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Research refuted the record's own premise: Item 1's measured miscalibration was repaired by the
IDF-weighted Jaccard scorer (`345ee91db`, 2026-11-29), all three candidate predicate shapes
already exist at the prompt layer in `backlog-prompt-filter.sh`, and Item 2's "open question" is
categorically answered by a `multi-task-creation-standard.md` section that landed twelve days
before the deferral paragraph citing this record. The remaining work is a narrow documentation
reconciliation plus one uncovered regression fixture — **not** a predicate change.
`audit-task-proposals.sh` drops out of the file scope entirely.

Two phases: the fixture lands first so the documentation passage can cite it by name as a durable
anchor, then the documentation reconciliation closes the deferral loop and regenerates the one
coupled generated surface.

### Research Integration

Carried from the report and acted on directly (light tier: not re-verified here): the supersession
measurement, the Proposal Packet convention's categorical Forbidden shape, the stale
`skill-meta` Stage 2.5 / `meta-builder-agent` Stage 3D pointer, the single uncovered fixture
shape, and the `index-entries.json` `line_count` coupling. No prior plan; no roadmap consultation
(`roadmap_path` absent, `roadmap_flag` unset).

### Carried-Figure Check (premise re-validation)

The dispatch flagged two description lines. Result, stated explicitly:

1. "`meta-builder-agent` cannot call `AskUserQuestion` at all (withheld from dispatched
   subagents)" — **confirmed unchanged**, verified in the report against
   `agent-frontmatter-standard.md`'s "Tool Withholding from Dispatched Subagents (Measured)"
   section. The Phase 2 clause must stay consistent with it.
2. "dropped edge(s) on source-repository task(s) 858" — **provenance only, not load-bearing**. The
   report corrected the related "SIX open records" figure to five, of which the 858 pair is the one
   legitimate match. No step here depends on either figure.

## Goals & Non-Goals

**Goals**:
- Pin the `overlaps-open`-not-`duplicate-of-open` branch for the one-low-specificity-shared-path,
  sub-threshold-semantic shape with a hermetic regression fixture.
- Record the measured supersession in `backlog-reconciliation.md` so the next reader does not
  re-derive it.
- Close the Component 7 / Fold two-document deferral loop and answer all three of the record's
  sub-questions explicitly.
- Fix Component 7's stale reference-implementation pointer.

**Non-Goals**:
- Modifying `audit-task-proposals.sh`'s verdict branches or thresholds (research Recommendation 1).
- Wiring `backlog-prompt-filter.sh` into `agents/meta-builder-agent.md` and
  `skills/skill-meta/SKILL.md` — outside this record's scope and behavioural, not documentary;
  file separately (research Recommendation 6).
- Redeploying the `.claude/` tree. No phase here claims `__WHOLE_TREE__`.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| `hooks/validate-task-creation-audit.sh` blocks a heredoc writing a fixture corpus to a `*state.json`-shaped path mentioning `active_projects` (hit once in research) | M | H | Name the corpus file `hermetic_corpus.json` — never `*state.json` |
| Retiring a deferral paragraph orphans a genuinely open sub-question | M | L | Phase 2 dispositions all three named sub-questions explicitly rather than deleting outright |
| Core's deployed tree is already stale at the starting commit, so a deployed-vs-source drift gate is non-green before this task begins | L | H | Pre-existing, out of scope; no phase redeploys. Treat such a failure as baseline, not this task's regression |
| Four siblings dispatch this cycle on this shared tree | M | M | No declared-scope overlap (747: `specs/`; 878: `validate-state.sh`; 879: git extension). Re-read each file immediately before editing; stage only this task's own hunks |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

### Phase 1: Pin the low-specificity-overlap branch with a regression fixture [COMPLETED]

**Goal**: Add the one fixture no existing case covers — a proposal sharing exactly one
low-specificity path with an open record at a sub-threshold semantic score must yield
`overlaps-open` with `mechanical_class: overlap`, never `duplicate-of-open`. Fixture A asserts the
inverse, so the pair pins both sides of the `audit-task-proposals.sh:461-469` branch.

**Tasks**:
- [x] Re-read the suite file immediately before editing (sibling-concurrency rule); locate
      Fixtures A, F and G to match their shape. *(completed)*
- [x] Add one hermetic fixture modelled on the `oriented_forest_saturation`-vs-869 pair: a
      proposal whose `file_scope` shares exactly one catch-all path (a `README.md`-shaped entry)
      with the corpus record and nothing else, with unrelated subject-matter text. *(completed: Fixture I)*
- [x] Name the fixture's corpus file **not** `*state.json` (e.g. `hermetic_corpus.json`) — see Risks. *(completed: hermetic_corpus.json / hermetic_archive.json)*
- [x] Assert `verdict == overlaps-open`, `mechanical_class == overlap`, `semantic_score < 0.4`,
      and that `duplicate-of-open` is NOT emitted for the pair. *(completed: measured semantic_score 0)*
- [x] Run the suite; confirm the pre-existing cases still pass alongside the new one. *(deviation: altered — measured 37/37, not 31/31: one new fixture contributing seven assertions; pre-existing 30 confirmed exact)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-audit-task-proposals.sh,test-backlog-prompt-filter.sh` — the direct source-store suite run is the real evidence for a source-store edit with no redeploy phase in this plan (`verify-touched.sh` would resolve the deployed mirror first and prove nothing about the edit); those two suites are the selector's entire output over this phase's declared path set, with no `__FULL_SWEEP__` member.

**Scope Hypothesis**: one new fixture function in one file, no change to any other fixture, and the
suite green at 31/31 (30 pre-existing per the report's measurement + 1 new). Confirm at HEAD by
running the suite before and after the edit; if the pre-existing count differs from 30, report the
measured figure rather than this hypothesis.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-audit-task-proposals.sh` - add the one
  uncovered regression fixture

**Verification**:
- `REPO_ROOT=$(pwd) bash agent-system/extensions/core/scripts/tests/test-audit-task-proposals.sh`
  passes with the new fixture included and zero failures.
- The suite run named in Tier Justification is green.

---

### Phase 2: Close the deferral loop and record the supersession [COMPLETED]

**Goal**: Reconcile the two documents that defer to this record, state the measured supersession
alongside the vocabulary it constrains, and regenerate the one coupled generated surface.

**Tasks**:
- [x] Re-read all three target files immediately before editing (sibling-concurrency rule). *(completed)*
- [x] `multi-task-creation-standard.md`, Component 7 (near line 472): replace the
      `**Open question, not settled here**` paragraph with a pointer to the
      `Requesting a Proposal Packet, Not Filing, From an Autonomous Dispatch` section (near line
      566) that answers it, and state its three implicit points: (i) a task description's own
      pre-authorization is **never** sufficient, and the `/orchestrate` context alone is likewise
      insufficient, the constraint being tool-level and categorical rather than contextual;
      (ii) the Component 7 confirmation table is never rendered as a confirmation surrogate —
      candidate evidence goes to the issue log (`suggested_channel`) plus the dispatch's own
      report/plan/summary; (iii) a fold is foreground-only by the same entailment. *(completed)*
- [x] Same section: fix the stale reference-implementation pointer. Replace "`skill-meta`
      Stage 2.5 (Pre-Confirmation)" with `skill-meta`'s actual Stage 2, "Run the Interview
      (Pre-Delegation — `AskUserQuestion` Runs Here)", and drop the non-existent
      `meta-builder-agent` "Stage 3D (Confirmed Task Creation)" citation — confirm at HEAD that no
      such heading exists before dropping it, and substitute a real heading if one has appeared. *(deviation: altered — Stage 3D confirmed absent; substituted meta-builder-agent's real Stages 5-6, labelled "Task Creation/Status Updates", rather than bare-dropping the citation)*
- [x] `backlog-reconciliation.md`, Pass 1 Disclosed Residual (near lines 72-85, which already
      discusses the catch-all-path case): add one short passage stating the measured outcome — a
      lone low-specificity shared path at a sub-threshold semantic score yields `overlaps-open`,
      not `duplicate-of-open`, and the Corroboration Bar demotes the uncorroborated case to a
      count. Cite the Phase 1 fixture and the section names; cite **no task number**
      (`rules/no-task-references-in-deliverables.md`). *(completed: cites Fixture I and Fixture A's 310-analog; check-task-references.sh PASS, 0 occurrences)*
- [x] Same file, `Fold Into Existing` -> "Foreground-only today" bullet (near lines 289-293):
      retire the matching deferral, pointing at the now-settled Component 7 clause. *(completed)*
- [x] Review this note's registration descriptions against the new content and state a conclusion
      for each: (1) the `index-entries.json` `summary` for the entry keyed
      `patterns/backlog-reconciliation.md` (currently "Two-pass (mechanical file-footprint +
      semantic token-overlap) backlog comparison and verdict vocabulary for task-creation
      reconciliation against open and closed records"); (2) an extension `README.md` row —
      confirmed at plan time that `agent-system/extensions/core/README.md` carries **no** per-note
      table or row for this file, so the index `summary` is the sole registration description.
      Re-confirm at HEAD and record "no README row exists" rather than assuming it. *(completed: (1) index summary remains accurate, NO EDIT MADE; (2) re-confirmed at HEAD — no README row exists)*
- [x] Regenerate the coupled `line_count` (currently `355`, exact at plan time) with the narrowed
      write form: `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh
      --write --only context/patterns/backlog-reconciliation.md`. Do **not** regenerate the entry
      wholesale — its `summary`, `keywords`, `topics`, `load_when` and `on_demand` fields are
      hand-authored and the generator rewrites `line_count` only. *(deviation: altered — the named command is unrunnable twice over (source-store copy refused; `--only` takes a repo-root-relative path); ran the byte-identical deployed copy, which changed exactly 1 of 621 entries, 355 → 370)*

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: full

**Scope Hypothesis**: three edited files plus one generated-field regeneration; the
`backlog-reconciliation.md` change is two passages (one added, one retired) and the
`multi-task-creation-standard.md` change is one paragraph replaced plus one pointer corrected.
Confirm at HEAD by reading each named section before editing; if a section has moved or a
paragraph is already gone (a sibling or a later commit), report the measured state rather than
this hypothesis.

**Files to modify**:
- `agent-system/extensions/core/docs/reference/standards/multi-task-creation-standard.md` -
  Component 7: retire the deferral, state the three implicit points, fix the stale pointer
- `agent-system/extensions/core/context/patterns/backlog-reconciliation.md` - add the
  supersession passage; retire the Fold deferral bullet
- `agent-system/extensions/core/index-entries.json` - regenerate the `line_count` of the
  entry keyed `patterns/backlog-reconciliation.md`; review its `summary` against the new content
- `agent-system/extensions/core/README.md` - registration-description review target (expected
  no-op: confirmed at plan time to carry no row for this note)

**Verification**:
- `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check` reports zero
  mismatch for core.
- Scoped touched-path check over this phase's declared paths is green, and the complete gate set
  (`verify-deploy.sh`) is **explicitly deferred to the orchestration close** per plan-format.md's
  batch-aware deferral — this phase does not invoke the full battery independently.
- A deployed-vs-source drift gate is non-green at the starting commit for the core extension (the
  dispatch's own deploy-freshness context says so) and no phase here redeploys; treat such a
  failure as baseline, not this task's regression.
- Both of the record's items have a stated disposition in a durable document, and no task number
  appears in any edited deliverable file.

## Testing & Validation

- [x] `REPO_ROOT=$(pwd) bash agent-system/extensions/core/scripts/tests/test-audit-task-proposals.sh`
      green, new fixture included. *(completed: 37 passed, 0 failed)*
- [x] `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-audit-task-proposals.sh,test-backlog-prompt-filter.sh`
      green. *(completed: 2 passed, 0 failed)*
- [x] `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check` reports
      zero mismatch for core. *(completed via the deployed copy: 621 entries, 0 mismatch, CHECK PASSED)*
- [x] `audit-task-proposals.sh` is unmodified (`git diff --stat` shows it absent). *(completed: confirmed absent)*
- [x] No `task N` reference appears in any edited file outside `specs/**`. *(completed: check-task-references.sh PASS on all three edited files)*

## Artifacts & Outputs

- One regression fixture in `test-audit-task-proposals.sh`; a supersession passage and a retired
  deferral bullet in `backlog-reconciliation.md`; a settled Component 7 clause with a corrected
  reference pointer in `multi-task-creation-standard.md`; a regenerated `line_count` in
  `index-entries.json`.
- A follow-up candidate for the unwired Corroboration Bar at the two `/meta` surfaces (research
  Recommendation 6) — surfaced through the Proposal Packet convention, not created by this dispatch.

## Rollback/Contingency

Every change is additive or a bounded in-place replacement, each revertable with a scoped
`git revert` of its own phase commit; the two phases are independently revertable. No script
behaviour changes, so there is no runtime rollback surface.
