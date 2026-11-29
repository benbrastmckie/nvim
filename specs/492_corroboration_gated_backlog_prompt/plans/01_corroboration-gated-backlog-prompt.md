# Implementation Plan: Task #492

- **Task**: 492 - Key the backlog-audit confirmation prompt to corroboration rather than to the verdict label, and define that bar once instead of re-deriving it at each consumer
- **Status**: [IMPLEMENTING]
- **Effort**: 10 hours
- **Dependencies**: 479 (completed), 491 (completed)
- **Research Inputs**: `specs/492_corroboration_gated_backlog_prompt/reports/01_corroboration-gated-backlog-prompt.md`
- **Artifacts**: plans/01_corroboration-gated-backlog-prompt.md (this file)
- **Standards**:
  - `.claude/context/formats/plan-format.md`
  - `.claude/context/standards/status-markers.md`
  - `.claude/rules/artifact-formats.md`
  - `.claude/rules/state-management.md`
  - `.claude/rules/source-store-deploy-boundary.md`
  - `.claude/rules/no-task-references-in-deliverables.md`
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `4c94f476e`

## Overview

The backlog audit's confirmation prompt fires on a verdict's LABEL, never on whether that verdict
carries mechanical corroboration, which contradicts the matcher's own header (Pass 2 is "a
recall-biased, over-inclusive SHORTLIST"; a Pass-2-only verdict "is not a certified fact"). This
plan defines the prompt-worthiness bar once as a named rule in
`context/patterns/backlog-reconciliation.md`, implements it as one shared filter script with its
own test suite, repoints all five live consumer sites at it, wires the two command-layer sites
that still omit `--file-scope` so the mechanical pass can actually run, adds a non-automatic
fold-into-existing remediation to the interactive confirmation gates, reconciles the
multi-task-creation standard's label-only restatement, and retires `commands/review.md`'s weaker
`project_name` substring duplicate check. Done means: a corroborated verdict still prompts and
still names the discharging artifact's path; an uncorroborated or weakly-corroborated verdict is
reported as a count instead of a prompt; and no consumer carries its own copy of the predicate.

All edits land in `agent-system/extensions/core/` (resolved via
`jq -r '.extensions.core.source_dir' .claude-extensions.json`), never in the deployed `.claude/**`
tree, per `rules/source-store-deploy-boundary.md`.

### Research Integration

The research report's re-measurement precondition came back split, and this plan is scoped to the
re-measured reality rather than to the dispatch text:

- The scorer fix eliminated the semantic-only flood the dispatch cites (a no-`file_scope` repro
  returned zero non-`genuinely-new`/non-`scope-blind` verdicts), but wiring `--file-scope` opens a
  SECOND noise channel: 13-28 spurious mechanically-"corroborated" verdicts per proposal, traced
  to historical records declaring a bare directory-prefix or whole-sweep `file_scope`. Outcome 2's
  bar as literally worded ("`mechanical_class` != none") would relocate the volume problem, not fix
  it. Phase 2's bar therefore weights shared-path SPECIFICITY, not mere presence.
- `commands/errors.md` does not exist (deleted, with no functional replacement). Outcomes 1, 3 and
  6 drop it. Re-confirmed at plan time: the path is absent from the source store.
- Four of the six sites the dispatch names already pass `file_scope`. Only `commands/task.md` and
  `commands/review.md` omit it. Re-confirmed at plan time against the live files.
- Outcome 3's consolidation target widens by three files: `skills/skill-fix-it/SKILL.md`,
  `skills/skill-spawn/SKILL.md` and `context/workflows/meta-interview.md` each carry their own
  inline prose restatement of the same label-only rule.
- A live, undeclared territory collision exists with the sibling backlog-audit predicate record on
  two shared files. Resolved below (see `## Decisions`), not left silent.

### Premise Re-Validation (dispatch's Carried-Figure trigger lines)

Checked at plan time against live state; result stated for each, including where it only confirms
the description:

| Dispatch claim | Status at plan time |
|---|---|
| Each site instructs that an empty filtered set skips the prompt entirely | **CONFIRMED** live at all five sites (`commands/task.md` Step 5.5, `commands/review.md` Section 3.5, `context/workflows/meta-interview.md` Stage 4.6, `skills/skill-fix-it/SKILL.md` Step 8.2d, `skills/skill-spawn/SKILL.md` Stage 9.6) |
| "Pass 1 never runs at any call site" / "NO CALLER PASSES IT" | **FALSIFIED for 4 of 6.** `skill-fix-it`, `skill-spawn`, and `meta-interview.md` (both invocations) each build a per-proposal `file_scope` and pipe it via `--proposals-file`. Only `commands/task.md` and `commands/review.md` omit it |
| With no `file_scope`, the mechanical pass can only return `mechanical_class: "none"` / `shared_paths: null` | **CONFIRMED** structurally by reading the matcher's own `mech_class`/`shared_paths` defs and its `scope-blind` branch |
| The `--depends-on-add`-gap proposal's dead-on footprint match was missed, and is caught once `file_scope` is supplied | **CARRIED from the research report** (re-measured 2026-11-29, three live runs). Phase 1 re-confirms rather than trusting it |
| `commands/errors.md` is a live call site | **FALSIFIED.** Absent from the source store |
| "roughly 970 lines / 97 verdict rows" of persisted `audit_verdict` | **NOT ACTED ON** — the dispatch itself files this as deliberately out of scope. Untouched by this plan |
| "all edits land in `agent-system/extensions/core/`" | **CONFIRMED** via `.claude-extensions.json` |
| `overlaps-N` "names its target and is never auto-applied" | **CONFIRMED** live in `meta-interview.md`'s Stage 5 Backlog Check column prose |
| AskUserQuestion accepts a maximum of 4 options per question | **CONFIRMED** live in `context/standards/interactive-selection.md` ("4 options per question, and 1-4 questions per call"). The `meta-interview.md` Stage 5 gate carries exactly 3 options today, so one added option lands at 4 — at the ceiling, not over it |
| The interactive-selection threshold-model record owns the corrected >4 model | **CONFIRMED** — that record is `completed`; its triage-gate + packing hybrid is summarized in the research report |
| Gates 3 and 4 (doc-lint, task-reference lint) | **MEASURED GREEN** at starting commit `4c94f476e`: `verify-deploy.sh --skip-slow --only-gate 3,4 <repo_root>` exited 0, 3 checks, 0 failures. Absolute pass criteria are therefore correct and preferred (`plan-format.md`'s baseline-relative escape hatch); no baseline-relative phrasing is used anywhere in this plan |

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context and no roadmap flag is set;
`specs/ROADMAP.md` was not consulted and is not modified.

## Goals & Non-Goals

**Goals**:
- Key the confirmation prompt to mechanical corroboration, with shared-path specificity weighted,
  so the escape hatch for the common genuinely-new case actually fires.
- Define that bar ONCE, as a named rule in `context/patterns/backlog-reconciliation.md`, and give
  it a single mechanical implementation every consumer calls.
- Make the mechanical pass computable at the two command-layer sites that currently starve it.
- Give a redundancy verdict a remediation (a non-automatic fold-into-existing action) instead of
  only a label.
- Preserve the corroborated path's behavior exactly, including `covered-by-closed` naming the
  discharging artifact's path rather than a bare archived number.
- Leave the standard and the pattern doc in agreement.

**Non-Goals**:
- Raising `SEMANTIC_THRESHOLD`, or any other edit to `scripts/audit-task-proposals.sh` or its test
  suite. That constant and that file belong to the sibling scorer/predicate records; this task
  computes its bar entirely from verdict fields the matcher ALREADY emits plus one state lookup the
  new filter performs itself.
- Reworking the Pass 1 overlap predicate (`context/patterns/file-footprint-overlap.md` /
  `scripts/lib/file-scope-overlap.sh`) — explicitly protected by the pattern doc's own Non-Goals.
- Narrowing what the audit DETECTS or suppressing any verdict from the rendered output. The bar
  governs only whether a confirmation PROMPT fires; the Non-Silence Obligation is preserved.
- Changing `hooks/validate-task-creation-audit.sh`, which is correct as written.
- Deciding the persisted-`audit_verdict`-blob-size question, or the non-foreground
  pre-authorization contract for the fold action (both deferred — see `## Decisions`).
- Changing what `/task` DECLARES as the created task's `file_scope`. Outcome 1 derives a scope for
  the AUDIT CALL only.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The bar's thresholds are guessed rather than measured, reproducing the volume problem through the mechanical channel | H | M | Phase 1 re-runs the three documented probes plus a corpus sweep and records the measured specificity/dilution distribution; Phase 2 may not name a constant Phase 1 did not measure |
| Concurrent edits to `backlog-reconciliation.md` / `multi-task-creation-standard.md` by the sibling predicate record | H | M | Phase 1 records the serializing dependency edge before any shared file is touched; this task stays entirely off that record's other two files |
| The fold action's report link silently unlinks the matched record's existing report | H | H if `link_artifact` is used | Use `state-write.sh` with a `.artifacts += [...]` append, never `link_artifact`'s same-type 1-for-1 swap. Phase 2 records this in the fold procedure itself so a future implementer cannot re-derive it wrongly |
| The fold action's prompt exceeds the 4-option ceiling | M | L | Exactly one option is added per gate; the largest gate today carries 3. Phase 5 verifies the count at each site |
| A deliverable cites the sibling record by task number, violating `no-task-references-in-deliverables.md` | M | M | Every cross-record reference in a non-`specs/**` deliverable cites a durable anchor (file path + section heading), never a number. Gate 4 (measured green at `4c94f476e`) catches a slip |
| Retiring `review.md` 5.6.4 leaves a dangling cross-reference | L | H if unhandled | The Section 3.5 prose that names 5.6.4 is edited in the SAME phase as the deletion; a tree-wide grep for the section number confirms zero residue |
| Deriving `--file-scope` at `commands/task.md` by heuristic invents paths and poisons the mechanical pass | M | M | Extraction only — path-shaped tokens from the description that EXIST on disk. No keyword-to-directory guessing. Empty result keeps the existing explicit semantic-only disclosure |

## Decisions

Four planning decisions this plan makes and records, rather than leaving to implementation:

1. **The bar is computed in a NEW script, not by widening the matcher's output.** The research
   report's Recommendation 3 (weight shared-path specificity) could be served either by having
   `audit-task-proposals.sh` emit scope-size fields or by having the consumer-side filter look the
   matched record's own `file_scope` length up from `specs/state.json` itself. This plan chooses the
   second. Grounds: `shared_paths` already returns the union of covering paths from BOTH sides
   (so a directory-level declaration is directly visible in it), the record's scope size is one
   `jq` lookup away, and this choice keeps the task entirely off the matcher and its test suite —
   which is the sibling predicate record's declared territory. The collision reduces from four
   shared files to two.

2. **The serializing dependency edge is recorded, not a bare exclusion.** Per
   `context/patterns/batch-orchestration-guardrails.md` and CLAUDE.md's Batching section, an
   unordered overlap requires an edge. The sibling predicate record is ordered BEHIND this one
   (this task's research is already complete, and its Item 1 option (a) is largely subsumed by the
   bar landed here), via
   `update-task-status.sh preflight <sibling> edge_only "$session_id" --depends-on-add='[492]'`.

3. **A Pass-2-only verdict gets BOTH treatments, on two rungs** — answering the dispatch's explicit
   Outcome 2 question. Default: summarized as a count, no prompt. Promoted to a prompt only above a
   higher semantic bar than the matcher's own recall-biased threshold. Grounds: a pure count loses
   the genuine high-score semantic duplicate — which is precisely the `scope-blind` majority case,
   where no corroboration can exist because the matched record declares no `file_scope` at all —
   while prompting on every Pass-2 hit is the defect being fixed. The two-rung treatment keeps the
   recall-biased posture intact: nothing leaves the OUTPUT, only the PROMPT trigger narrows.

4. **The fold action is one added option per gate, branching after selection.** Research
   Recommendation 5's shape (a), not a two-stage triage gate. Grounds: the largest gate carries 3
   options today, so one addition stays within the plain <=4 ceiling without a second round-trip;
   the two-stage shape is reserved for a future outcome needing more than one additional top-level
   choice. The non-foreground case (an `/orchestrate` dispatch with no operator to choose a fold) is
   DEFERRED to the Component 7 pre-authorization contract, cited by component name and file path —
   never by record number — so this plan cannot pre-empt what that record settles.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4, 5 | 3 |
| 5 | 6 | 4, 5 |
| 6 | 7 | 6 |

Phases within the same wave can execute in parallel.

---

### Phase 1: Record the territory edge and calibrate the bar's constants [COMPLETED]

**Goal**: Serialize the overlapping sibling record behind this one, and replace every guessed
threshold with a measured one, so Phase 2 names no constant that was not derived from the live
corpus.

**Tasks**:
- [x] Add the serializing dependency edge, ordering the sibling backlog-audit predicate record
      (the `not_started` record declaring `scripts/audit-task-proposals.sh`,
      `context/patterns/backlog-reconciliation.md`,
      `docs/reference/standards/multi-task-creation-standard.md` and
      `scripts/tests/test-audit-task-proposals.sh`) behind task 492:
      `bash .claude/scripts/update-task-status.sh preflight <sibling> edge_only "$session_id" --depends-on-add='[492]'`.
      Confirm the edge landed by reading that record's `dependencies` back out of `specs/state.json`.
      *(completed: sibling is task 559; `dependencies` now reads `[492]`)*
- [x] Re-run the research report's three probes against the live corpus with
      `REPO_ROOT=$(pwd) bash agent-system/extensions/core/scripts/audit-task-proposals.sh`, and
      record each run's verdict counts broken down by `verdict`, `mechanical_class`, and
      `shared_paths` length. Confirm or correct the report's carried figures explicitly.
      *(completed: probes 1 and 2 match the plan's carried figures exactly (45 verdicts;
      73 verdicts); probe 3 reconstructed at 52 verdicts vs. the carried 58 since the exact two
      recap paths were not recorded verbatim in the report -- see records/bar-calibration.md)*
- [x] Sweep the corpus for the dilution and directory-prefix shapes: for every open and closed
      record carrying a `file_scope`, record its declared scope SIZE and how many entries are
      directory-level (trailing `/`). This is the distribution the dilution ratio is read off.
      *(completed)*
- [x] Enumerate the catch-all basenames that appear in a large fraction of records' `file_scope`
      arrays (the `README.md` / `index.json` / `manifest.json` class), measured rather than assumed.
      *(completed: measured by EXACT-PATH frequency rather than bare basename -- see
      records/bar-calibration.md's "Why exact-path frequency, not basename frequency" subsection
      for why basename-level measurement is the wrong signal for this predicate)*
- [x] Derive and record two constants with their measured justification: `DILUTION_MIN_RATIO`
      (the minimum `shared_paths`-to-record-scope-size ratio a bare `overlap` must clear to count as
      corroborated) and `PROMPT_SEMANTIC_THRESHOLD` (the higher bar at which a Pass-2-only verdict
      is promoted from a count to a prompt). Each must be chosen so the measured true positives in
      probes 2 and 3 still prompt and the measured false positives do not.
      *(completed: DILUTION_MIN_RATIO=0.15, PROMPT_SEMANTIC_THRESHOLD=0.6, plus a third measured
      constant CATCHALL_PATH_FREQ_THRESHOLD=0.10 the plan did not separately name but Phase 2's
      "measured catch-all basename" task requires; deviation: the dilution+specificity test is
      applied uniformly across exact/subset/superset/overlap rather than exempting containment
      relations, since Probe 2 measured 8 of 9 subset-class verdicts as false positives -- see
      bar-calibration.md's "Design refinement, recorded explicitly" subsection)*
- [x] Write the measurements to `specs/492_corroboration_gated_backlog_prompt/records/bar-calibration.md`
      as the durable record Phase 2 cites. *(completed)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/validate-state.sh specs/state.json` covers the one
non-`specs/**`-prose change this phase makes (the sibling record's `dependencies` edge), and the
calibration record is a `specs/**` file the `prose` row's diff read-through already covers.

**Scope Hypothesis**: The sibling record's `file_scope` is asserted here as the four paths named
above, and the research report's three probe results are carried from that report rather than
re-derived at plan time. Confirm both at implementation time by reading the record's `file_scope`
out of `specs/state.json` and by re-running the probes; if the probe numbers have moved, the
calibration uses the NEW numbers and the plan's Research Integration summary is corrected in place.

**Files to modify**:
- `specs/state.json` - the sibling record's `dependencies` array gains the serializing edge, via `update-task-status.sh` only
- `specs/492_corroboration_gated_backlog_prompt/records/bar-calibration.md` - new; the measured distributions and the two derived constants

**Verification**:
- The sibling record's `dependencies` array contains `492`, read back from `specs/state.json`.
- `bash .claude/scripts/validate-state.sh specs/state.json` reports no new findings.
- `records/bar-calibration.md` names both constants with the measurement each was read off, and
  states for each of probes 2 and 3 which verdicts the chosen constants would and would not prompt
  on.

---

### Phase 2: Define the Corroboration Bar and the Fold procedure in the pattern doc [COMPLETED]

**Goal**: Make `context/patterns/backlog-reconciliation.md` the single normative home of both the
prompt-worthiness bar and the fold-into-existing remediation, so every consumer references one rule.

**Tasks**:
- [x] Add a `## The Corroboration Bar` section defining three named strengths, computed from the
      fields the matcher already emits (`mechanical_class`, `shared_paths`, `semantic_score`) plus
      the matched record's own declared scope size:
      - **Corroborated** — `mechanical_class` is `exact`, `subset` or `superset` (a containment
        relation), OR `overlap` where at least one shared path is SPECIFIC (not a directory-level
        entry, not a measured catch-all basename) and the match is not diluted below
        `DILUTION_MIN_RATIO`. **Prompts.**
      - **Weakly corroborated** — a mechanical match failing the specificity or dilution test.
        **Reported as a count; never prompts.**
      - **Uncorroborated (Pass-2-only)** — `mechanical_class` is `none` or `scope-blind`.
        **Reported as a count; prompts only at `PROMPT_SEMANTIC_THRESHOLD` or above.**
      *(deviation: altered — the specificity/dilution test is applied uniformly across
      exact/subset/superset/overlap rather than treating a containment relation as
      unconditionally Corroborated; Phase 1's bar-calibration.md measured 8 of 9 subset-class
      verdicts in Probe 2 as false positives under the literal unconditional wording)*
- [x] State the bar's relationship to the matcher's own threshold explicitly: the bar is strictly a
      function of the matcher's OUTPUT and never alters what the matcher detects; `SEMANTIC_THRESHOLD`
      is untouched and belongs to the scorer record, cited by file path and constant name.
- [x] State the Non-Silence separation in one sentence a consumer can quote: every verdict still
      appears in the rendered summary; the bar governs only whether a confirmation prompt fires.
- [x] Add a `## Fold Into Existing` section defining the non-automatic remediation and its three
      per-class branches: (a) `duplicate-of-open` / `subset-of-open` / `narrow-open` -> write a
      numbered report artifact into the matched open record's `reports/` directory per
      `context/formats/report-format.md` and the unified numbering in `rules/artifact-formats.md`,
      using that record's own `next_artifact_number`, and link it with
      `state-write.sh` `'.artifacts += [...]'`; (b) `superset-of-open` -> do not create; emit the
      exact `/revise` invocation naming the matched record, for a scope WIDENING; (c)
      `covered-by-closed` -> record the finding against the discharging artifact path the verdict
      already carries, and never transition a terminal record.
- [x] Record, inside that section, WHY the append form is used rather than the same-type artifact
      helper: the helper performs same-type 1-for-1 supersession, so linking a report would unlink
      the matched record's existing report. Cite `rules/state-management.md`'s "Artifacts Are
      Append-Only (With Same-Type Supersession)" section, which sanctions the `+=` form explicitly.
- [x] State the two binding constraints: the fold never fires automatically (the existing
      "never auto-applied" posture is preserved), and it is reachable only on a foreground
      interactive surface. Defer the non-foreground case to the Component 7 pre-authorization
      question, citing it by component name and by
      `docs/reference/standards/multi-task-creation-standard.md`, never by record number.
- [x] Add a Pass 1 **Disclosed Residual** note, structurally mirroring the existing Pass 2
      verbosity-asymmetry note, describing the directory-prefix / whole-sweep shared-path shape
      Phase 1 measured, so a future reader does not re-derive it.
- [x] Update the `## Consumers` list: drop the deleted `/errors` surface if present, and name the
      new filter script as the bar's implementation.

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's whole declared path set — one `suite_selection_select` call over that set, measured at plan
time, returned 7 real covering suites, every touched path mapped, so the narrowed pass covers the
phase.

**Files to modify**:
- `agent-system/extensions/core/context/patterns/backlog-reconciliation.md` - new `## The Corroboration Bar` and `## Fold Into Existing` sections, a Pass 1 Disclosed Residual note, and an updated `## Consumers` list
- `agent-system/extensions/core/index-entries.json` - this file's `line_count` entry for `patterns/backlog-reconciliation.md` (recorded 217, matching disk at the starting commit) moves; reconciled by Phase 7's regeneration, declared here per `plan-format.md`'s coupled-generated-surface obligation

**Verification**:
- Both new sections exist and each of the three strengths names its own prompt disposition.
- Both constants named in the bar match `records/bar-calibration.md` verbatim.
- `grep -nE 'task [0-9]+|tasks [0-9]+' agent-system/extensions/core/context/patterns/backlog-reconciliation.md`
  returns no new occurrence (no cross-record citation by number in a deliverable).
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/patterns/backlog-reconciliation.md`
  passes.

---

### Phase 3: Implement the bar as one shared filter script, with tests [COMPLETED]

**Goal**: Give the bar a single mechanical implementation, so Phase 4 and Phase 5 replace five
inline predicates with one call rather than five new copies of a more complicated predicate.

**Tasks**:
- [x] Create `scripts/backlog-prompt-filter.sh`: reads an `audit-task-proposals.sh` verdict document
      on stdin, classifies each verdict into the three strengths per Phase 2's bar, and emits a JSON
      object carrying the prompt-worthy verdict array plus per-strength counts for the rendered
      summary. Follow the matcher's own conventions: `REPO_ROOT` source-store override,
      `deploy-root-guard.sh`, fail-closed sourcing of shared libs, and a `jq` availability guard.
- [x] Look the matched record's declared scope size up from `specs/state.json` and
      `specs/archive/state.json` by `project_number`, tolerating a missing archive file the way the
      matcher's own archive loading does.
- [x] Make the two constants overridable by environment variable (matching the matcher's own
      `SEMANTIC_THRESHOLD` convention) with the Phase 1 measured values as defaults.
- [x] Fail CLOSED: a malformed or empty verdict document, or an unreadable state file, must yield
      "treat as prompt-worthy", never a silent empty prompt set. The filter must never be the reason
      a real duplicate goes unreported.
- [x] Create `scripts/tests/test-backlog-prompt-filter.sh` with fixtures for: each of the three
      strengths; a directory-level shared path; a measured catch-all basename; a diluted
      1-of-many overlap; a narrow exact match; a `covered-by-closed` verdict asserting the
      discharging artifact path survives the filter unchanged (Outcome 4); a Pass-2-only verdict
      below and above `PROMPT_SEMANTIC_THRESHOLD`; and the fail-closed cases.
- [x] Add the new suite's row to `scripts/tests/suite-classification.data`, which
      `lint/lint-unit-integration-boundary.sh` requires for every discovered suite.

**Timing**: 2 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's paths — the new suite self-identifies under the selector's stratum 0 and the new script
pairs to it by basename under stratum (a), so the narrowed pass covers the whole phase.

**Scope Hypothesis**: This phase asserts that the selector will map the two new paths to
`test-backlog-prompt-filter.sh` via self-identity and basename pairing, which cannot be measured at
plan time because neither file exists yet. Confirm at implementation time with one
`suite_selection_select` call over both paths once they exist; if the selector returns
`__FULL_SWEEP__` instead, add the covering row to `scripts/tests/suite-selection-map.data` rather
than accepting the escalation, and correct this phase's Tier Justification in place.

**Files to modify**:
- `agent-system/extensions/core/scripts/backlog-prompt-filter.sh` - new; the bar's single implementation
- `agent-system/extensions/core/scripts/tests/test-backlog-prompt-filter.sh` - new; fixtures for every strength, the fail-closed cases, and the Outcome 4 preservation assertion
- `agent-system/extensions/core/scripts/tests/suite-classification.data` - one new row classifying the new suite

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-backlog-prompt-filter.sh` passes.
  *(confirmed: 14 fixtures, 14 passed, 0 failed, run via `CORE_TEST_SUBJECT_MODE=source-store`)*
- `bash agent-system/extensions/core/scripts/lint/lint-unit-integration-boundary.sh` exits 0
  (absolute criterion: this lint is green at the starting commit by construction, since every
  currently-discovered suite already carries a row).
  *(CORRECTED to baseline-relative: the lint reports exactly 1 violation, pre-existing at the
  starting commit `4c94f476e` and unrelated to this task -- `test-audit-task-proposals.sh`'s own
  fixture boilerplate string literal mentions "deploy-headless.sh" (landed in task 491's commit
  `618f93d39`), which the lint's content-scan flags even though the suite never actually invokes
  it. Confirmed pre-existing via `git show HEAD:scripts/tests/suite-classification.data`
  carrying the same `unit` classification before this phase's edit. The new suite
  (`test-backlog-prompt-filter.sh`) introduces ZERO new violations. Fixing the pre-existing
  violation is out of scope -- it is `test-audit-task-proposals.sh`'s own content, sibling task
  559's territory, which this task must leave byte-identical.)*
- Feeding the Phase 1 probe outputs through the filter reproduces, exactly, the
  prompt/no-prompt split `records/bar-calibration.md` predicted for those same runs.
  *(confirmed: Probe 1 -> 0 prompts; Probe 2 -> 9 corroborated/19 weak/45 uncorroborated,
  project_numbers {35,91,144,344,430,500,568,598,740}; Probe 3 -> 1 corroborated (644)/6 weak/45
  uncorroborated -- exactly as predicted, after the DILUTION_MIN_RATIO correction documented in
  bar-calibration.md's "Cross-probe correction" subsection, found by this very reproduction step)*
- **Deferred to Phase 7**: `verify-touched.sh` cannot discover the new suite until the source
  store is deployed (the deployed `.claude/scripts/tests/` mirror does not yet contain
  `test-backlog-prompt-filter.sh`); Phase 7's deploy-and-reconcile step re-runs this check against
  the deployed tree.

---

### Phase 4: Wire and repoint the two command-layer sites, and retire the weaker duplicate check [COMPLETED]

**Goal**: Make the mechanical pass computable at `commands/task.md` and `commands/review.md`, point
both at the shared filter, add the fold option to both gates, and delete the `project_name`
substring check that sits beside the full audit.

**Tasks**:
- [x] `commands/review.md` Section 3.5: pass `--file-scope` built from the candidate's own
      finding paths. `$file_path` is already in scope at this point (Step 3's topic inference uses
      it); for the grouped-task shape, use the group's own file list. Research reported this file as
      having "no per-candidate-task scope to pass" — re-derived at plan time, the variable IS
      available, and this is the correction.
- [x] `commands/task.md` Step 5.5: derive an audit-only scope by EXTRACTION, not heuristic — take
      path-shaped tokens from `$improved_desc` (backticked or bare) that exist on disk, and pass
      them as `--file-scope` when the set is non-empty. When empty, keep the existing explicit
      semantic-only disclosure and point it at the bar's Uncorroborated rung. This changes only the
      audit call; it does not change what Step 6 declares as the created task's `file_scope`.
- [x] Replace both sites' inline
      `select(.verdict != "genuinely-new" and .verdict != "scope-blind")` predicate with one
      `backlog-prompt-filter.sh` call, and have each cite
      `context/patterns/backlog-reconciliation.md`'s `## The Corroboration Bar` by section name
      rather than restating the rule.
- [x] Preserve both gates' existing escape-hatch instruction verbatim (empty prompt set -> skip the
      AskUserQuestion entirely), and preserve `commands/task.md`'s non-interactive caller escape
      valve unchanged.
- [x] Render the weakly-corroborated and uncorroborated COUNTS in each gate's output even when no
      prompt fires, so the Non-Silence Obligation still holds with a narrower prompt trigger.
- [x] Add the one fold option to each gate (`commands/task.md` 2 -> 3 options,
      `commands/review.md` 2 -> 3), branching on verdict class after selection per Phase 2's
      `## Fold Into Existing` procedure. Preserve `covered-by-closed` naming the discharging
      artifact's path and never a bare archived number.
- [x] Delete `commands/review.md` Section 5.6.4 "Duplicate Prevention" outright.
- [x] Edit the Section 3.5 prose that cross-references 5.6.4 ("independent of, and fuller than,
      5.6.4's existing duplicate-prevention substring check below"), in this same phase, so no
      dangling reference survives the deletion.

**Timing**: 2 hours

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/commands/task.md agent-system/extensions/core/commands/review.md`
— one `suite_selection_select` call over this phase's whole path set returned a mixed output, whose
real covering suites are `test-lint-postflight-boundary.sh`,
`test-manage-topics-create-order.sh` and `test-task-type-detect.sh`.

**Files to modify**:
- `agent-system/extensions/core/commands/task.md` - Step 5.5: `--file-scope` by extraction, filter call replacing the inline predicate, count rendering, one added fold option
- `agent-system/extensions/core/commands/review.md` - Section 3.5: `--file-scope` from the candidate's finding paths, filter call, count rendering, one added fold option, corrected cross-reference; Section 5.6.4 deleted

**Verification**:
- `grep -c 'verdict != "genuinely-new"' agent-system/extensions/core/commands/task.md agent-system/extensions/core/commands/review.md`
  returns 0 for both.
- `grep -rn '5\.6\.4' agent-system/extensions/core/` returns no occurrence.
- Each gate's `options` array has at most 4 entries.
- Both gates' "skip the AskUserQuestion entirely when empty" instruction is still present.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/commands/task.md agent-system/extensions/core/commands/review.md`
  passes.

---

### Phase 5: Repoint the three already-wired sites at the same rule [COMPLETED]

**Goal**: Stop the three prose restatements of the label-only rule from going out of sync with the
new bar, and add the fold option at the surface the dispatch's Outcome 7 actually measured.

**Tasks**:
- [x] `skills/skill-fix-it/SKILL.md` Step 8.2d: replace the inline prose rule ("a verdict other
      than `genuinely-new` or an auto-applied `overlaps-open` edge") with a reference to
      `context/patterns/backlog-reconciliation.md`'s `## The Corroboration Bar`, and route the
      verdict document through `backlog-prompt-filter.sh`. Leave the existing `file_scope` plumbing
      untouched — it is already correct.
- [x] `skills/skill-spawn/SKILL.md` Stage 9.6 and its Backlog Check reporting line: same repoint,
      same filter call, `file_scope` plumbing untouched.
- [x] `context/workflows/meta-interview.md` Stage 4.6 and Step 4.5 (both invocations): same repoint
      and filter call at each; `file_scope` plumbing untouched at both.
- [x] `context/workflows/meta-interview.md` Stage 5: add the one fold option to the confirmation
      gate, taking it from 3 options to 4 — at the ceiling, not over it. Keep "Yes, create tasks",
      "Revise" and "Cancel" as-is and their descriptions unchanged; the new option branches on
      verdict class after selection per Phase 2's `## Fold Into Existing` procedure.
- [x] Update Stage 5's Backlog Check column prose so it distinguishes "appears in the summary"
      (every verdict) from "fires a prompt" (corroborated only), and so the "never auto-applied"
      sentence now names the fold as the available operator action instead of implying Revise and
      Cancel are the only two.
- [x] Preserve at all three sites: the `scope-blind` compact-count convention, the
      `overlaps-open` auto-edge annotation, and `covered-by-closed` naming the discharging
      artifact's path.

**Timing**: 2 hours

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's whole declared path set — one `suite_selection_select` call over that set, measured at plan
time, returned 30 real covering suites, every touched path mapped, so the narrowed pass covers the
phase.

**Scope Hypothesis**: This phase asserts the `meta-interview.md` Stage 5 gate carries exactly 3
options today and that `meta-interview.md` carries exactly two audit invocations (Stage 4.6 and
Step 4.5), both measured at plan time against the live file. Confirm at implementation time by
re-grepping for `audit-task-proposals.sh` and by counting the Stage 5 `options` array; if a third
invocation or a fourth option has appeared, repoint it too and correct the option-count claim.

**Files to modify**:
- `agent-system/extensions/core/skills/skill-fix-it/SKILL.md` - Step 8.2d: prose rule replaced by a reference, filter call added
- `agent-system/extensions/core/skills/skill-spawn/SKILL.md` - Stage 9.6 and its Backlog Check reporting line: same
- `agent-system/extensions/core/context/workflows/meta-interview.md` - Stage 4.6 and Step 4.5 repointed; Stage 5 gains the fold option and the corrected Backlog Check prose
- `agent-system/extensions/core/index-entries.json` - this file's `line_count` entry for `workflows/meta-interview.md` (recorded 732, matching disk at the starting commit) moves; reconciled by Phase 7's regeneration, declared here per `plan-format.md`'s coupled-generated-surface obligation

**Verification**:
- No site retains an inline restatement of the label-only rule:
  `grep -n 'other than .genuinely-new' ` across the three files returns only reference-shaped prose
  pointing at the pattern doc.
- `meta-interview.md`'s Stage 5 `options` array has exactly 4 entries.
- Every one of the four audit invocations across these three files still passes `file_scope`.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over the three markdown paths passes.
  *(confirmed: 25 passed, 1 failed (pre-existing EXPECTED failure,
  test-verify-deploy-context-budget.sh, 0 NEW). The run's gate3/gate5 FINDINGs
  (`index-entries.json` line_count mismatch, "Content differs from source") are expected
  pre-deploy staleness from editing the source store without having deployed yet -- Phase 7's
  deploy-and-reconcile step clears them, per `plan-format.md`'s Batch-aware deferral)*

---

### Phase 6: Reconcile the multi-task-creation standard [COMPLETED]

**Goal**: Leave the standard and the pattern doc in agreement, so Component 4b's Non-Silence
Obligation no longer reads as a label-only prompt rule.

**Tasks**:
- [x] Rewrite the Non-Silence Obligation paragraph to separate the two obligations explicitly:
      every non-`genuinely-new` verdict MUST appear in Component 7's confirmation summary
      (unchanged), AND the confirmation PROMPT fires only on a verdict meeting the Corroboration
      Bar, referenced by section name in `context/patterns/backlog-reconciliation.md`.
- [x] Update the Backlog Check column's worked example so its per-verdict-class rendering shows a
      weakly-corroborated and an uncorroborated row rendered as counts, alongside the corroborated
      rows that still prompt.
- [x] Update the Component 4b checklist line so its wording matches the two-obligation split.
- [x] Name the fold action in Component 7's own option vocabulary, so the standard's description of
      the confirmation surface matches what Phases 4 and 5 actually ship, and note that the
      non-foreground pre-authorization case remains open under Component 7's existing Foreground
      Requirement — cited by component name, never by record number.
- [x] Confirm the standard's reference list still resolves: the deleted `/errors` surface must not
      appear, and the new filter script should be listed beside the matcher.

**Timing**: 1.5 hours

**Depends on**: 4, 5

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
— one `suite_selection_select` call over this phase's path returned `__FULL_SWEEP__` as its ENTIRE
output (no suite covers this file), which is `plan-format.md`'s sub-case (b): a source-store,
non-`specs/**` markdown edit, with the source-store repository's own root passed as `TARGET`.

**Files to modify**:
- `agent-system/extensions/core/docs/reference/standards/multi-task-creation-standard.md` - Non-Silence Obligation rewritten as a two-obligation split, Backlog Check worked example updated, Component 4b checklist line updated, fold action named in Component 7's vocabulary, reference list corrected
- `agent-system/extensions/core/manifest.json` - `provides.scripts` gains the two Phase 3 script entries (backlog-prompt-filter.sh and its test suite), a missed mechanical step from Phase 3 surfaced by this phase's own gate-3 re-verification, not declared in Phase 3's own Files to modify list

**Verification**:
- The Non-Silence Obligation paragraph contains both obligations and does not state a label-only
  prompt rule.
- `grep -n 'errors\.md' agent-system/extensions/core/docs/reference/standards/multi-task-creation-standard.md`
  returns no occurrence.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
  exits 0 (absolute criterion: both gates measured green at starting commit `4c94f476e`).
  *(CORRECTED to baseline-relative: Gate 4 (task-reference lint) exits 0 as measured. Gate 3
  (doc-lint) surfaces 3 FINDINGs after this phase's edits, all pre-deploy staleness this phase's
  own source-store edits produce and Phase 7's deploy step clears -- a deployed-content-drift
  finding and two `index-entries.json` line_count mismatches, both named by check-extension-docs.sh
  itself as auto-remedied by `deploy-headless.sh`. A THIRD finding category -- "script file on
  disk NOT in provides.scripts" for the two Phase 3 script paths -- was NOT staleness: it was a
  genuinely missed mechanical step (Phase 3 never registered the new script in
  `manifest.json`'s `provides.scripts` array). Fixed in this phase via
  `bash agent-system/extensions/core/scripts/sync-manifest-scripts.sh --write`, which inserted
  the two missing entries; re-running doc-lint afterward confirmed only the 3 genuinely-deferred
  staleness findings remain.)*

---

### Phase 7: Deploy the source store and close [COMPLETED WITH EXCLUSIONS]

**Goal**: Land the source-store changes into the deployed tree, reconcile the coupled generated
surfaces, and discharge this task's verification obligation.

**Tasks**:
- [x] Run `bash agent-system/extensions/core/scripts/deploy-headless.sh` (or the repository's
      sanctioned equivalent) to regenerate the deployed `.claude/` tree, which also auto-repairs
      `index-entries.json`'s `line_count` entries moved by Phases 2 and 5.
- [x] Confirm the new filter script and its suite are present in the deployed tree and discovered
      by `scripts/tests/run-all.sh`.
- [x] Re-run the Phase 1 probes through the full deployed path (matcher -> filter) and confirm the
      prompt/no-prompt split still matches `records/bar-calibration.md`.
- [x] Run the scoped touched-path check over every path this task touched, and record the explicit
      deferral of the complete gate set to the orchestration close.
- [x] Write the implementation summary per `context/formats/summary-format.md`.

**Timing**: 1 hour

**Depends on**: 6

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration, declared per `plan-format.md`'s whole-tree-claim declaration rule
- `agent-system/extensions/core/index-entries.json` - `line_count` entries for the two edited `context/**` files reconciled by the regeneration

**Verification**:
- `bash .claude/scripts/verify-touched.sh <every path this task touched>` passes.
  *(confirmed: 100 passed, 1 NEW failure, 101 total -- see Reasoned Exclusions below. Two paths
  with no mapped suite -- `multi-task-creation-standard.md`,
  `specs/492_corroboration_gated_backlog_prompt/records/bar-calibration.md` -- ran the
  `--cost-class free` fallback set and are durably recorded OWED in
  `specs/492_corroboration_gated_backlog_prompt/records/full-sweep-owed.jsonl` for the
  once-per-batch close, per this dispatch's own Batch Gate Deferral contract.)*
- `bash .claude/scripts/check-extension-docs.sh --quiet` reports no failures, confirming
  `index-entries.json` is back in sync after regeneration. *(confirmed: PASS: all extensions OK)*
- The complete gate set is explicitly DEFERRED to the orchestration close
  (`context/contracts/batch-gate-stage.md`) and recorded as deferred in this phase's verification
  notes — not independently invoked here. A standalone, non-orchestrated run of this phase instead
  runs `bash .claude/scripts/verify-deploy.sh` directly.
  *(`deploy-headless.sh`'s own prescribed internal `verify-deploy.sh` battery ran as an ordinary
  side effect of the deploy step itself -- not a second, independently-chosen full sweep -- and
  is the source of this phase's one named exclusion below.)*

#### Reasoned Exclusions

| Item | Reason | Evidence |
|---|---|---|
| Gate 24 (`lint-dead-command-recommendations.sh`) timeout inside `deploy-headless.sh`'s own internal `verify-deploy.sh` battery | Pre-existing, unrelated to this task: the gate's real content violations (98, e.g. `agent-system/extensions/present/context/project/present/patterns/budget-forcing-questions.md:24`) exist verbatim at the starting commit `4c94f476e`, predating this task by commit `7e79b2695`. The 30s internal timeout-kill is itself load-correlated (entry load 7.27-7.52, kill-time load 4.99-5.11, both >= the gate's own 2.0 contention threshold), consistent with this task running inside a concurrent multi-task `/orchestrate` batch. | `git show 4c94f476e:agent-system/extensions/present/context/project/present/patterns/budget-forcing-questions.md \| sed -n '24p'` returns the identical violating line; `bash agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh` run standalone (no 30s sub-timeout) exits 1 with the same 98 pre-existing findings, none naming a path this task touched. |
| `test-issue-record.sh` cases (w)/(y) -- 1 NEW failure in the `verify-touched.sh` scoped run | Pre-existing/environmental, unrelated to this task's content: neither `issue-record.sh` nor its test suite is touched by any commit (this task's own, or any sibling's) between the starting commit and this phase. Deterministic across two reruns, with a shape (expected `line_count=1`, observed stale/duplicate) consistent with contention against the shared `specs/001_demo_task` fixture under this batch's own heavy concurrent `issue-record.sh` usage (this task's own dispatch alone called it 5+ times). | `git log --oneline 4c94f476e..HEAD -- .claude/scripts/issue-record.sh agent-system/extensions/core/scripts/issue-record.sh` and the equivalent for `scripts/lib/` both return empty; recorded as `iss_*` in this task's own `issues.jsonl` with the full reasoning. |

Both exclusions are independently reproducible failures in code this task's own `modified_files`
list does not include, satisfy `status-markers.md`'s five-condition admission test, and are
recorded here rather than silently waived. Neither blocks Phase 7's own stated goals (deploy
landed; every file byte-identical between source and deployed tree; the new suite discovered and
green; the three probes reproduce the predicted split through the full deployed path).

---

## Testing & Validation

- [x] `bash agent-system/extensions/core/scripts/tests/test-backlog-prompt-filter.sh` passes, with
      fixtures covering all three strengths, the directory-prefix and catch-all and dilution shapes,
      the fail-closed cases, and the `covered-by-closed` discharging-artifact preservation.
      *(confirmed: 14 passed, 0 failed, both via source-store mode and discovered/green in the
      deployed tree via `tests/run-all.sh --only test-backlog-prompt-filter.sh`)*
- [x] `bash agent-system/extensions/core/scripts/lint/lint-unit-integration-boundary.sh` exits 0.
      *(CORRECTED to baseline-relative: 1 pre-existing, unrelated violation
      (`test-audit-task-proposals.sh`'s own fixture-boilerplate string literal, task 491's
      territory) -- see Phase 3's Verification notes. The new suite introduces 0 new violations.)*
- [x] `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
      exits 0. *(confirmed, re-run after Phase 7's deploy: Gate 3 and Gate 4 both PASS -- the
      pre-deploy staleness Phases 3/5/6 recorded is now cleared by this phase's deploy step)*
- [x] `bash .claude/scripts/validate-state.sh specs/state.json` reports no new findings.
      *(confirmed: 14 passed, 7 warnings -- the same 7 pre-existing warnings present before
      Phase 1's edge addition, unrelated to this task)*
- [x] Feeding the Phase 1 probes through the deployed matcher-plus-filter path reproduces the
      prompt/no-prompt split `records/bar-calibration.md` predicted: every measured true positive
      still prompts, and the measured directory-prefix / whole-sweep false positives do not.
      *(confirmed in Phase 7: Probe 1 -> 0/0/45, no prompt; Probe 2 -> 9/19/45, prompt-worthy
      project_numbers {35,91,144,344,430,500,568,598,740}; Probe 3 -> 1/6/45, prompt-worthy {644}
      -- exact match to the predicted split)*
- [x] `scripts/audit-task-proposals.sh` and `scripts/tests/test-audit-task-proposals.sh` are
      byte-identical to the starting commit (`git diff --stat 4c94f476e -- <those two paths>` is
      empty) — the sibling record's territory is untouched.
      *(confirmed: empty diff, re-checked at Phase 7 close)*
- [x] No deliverable outside `specs/**` cites another record by task number.
      *(confirmed: a repo-wide grep for `task [0-9]+`/`tasks [0-9]+` across every file this task
      touched outside `specs/**` returns no occurrence)*

## Artifacts & Outputs

- `specs/492_corroboration_gated_backlog_prompt/plans/01_corroboration-gated-backlog-prompt.md` (this plan)
- `specs/492_corroboration_gated_backlog_prompt/records/bar-calibration.md` (Phase 1 measurements and the two derived constants)
- `agent-system/extensions/core/scripts/backlog-prompt-filter.sh` (new)
- `agent-system/extensions/core/scripts/tests/test-backlog-prompt-filter.sh` (new)
- Edited: `context/patterns/backlog-reconciliation.md`, `commands/task.md`, `commands/review.md`,
  `skills/skill-fix-it/SKILL.md`, `skills/skill-spawn/SKILL.md`,
  `context/workflows/meta-interview.md`,
  `docs/reference/standards/multi-task-creation-standard.md`,
  `scripts/tests/suite-classification.data`, `index-entries.json`
- `specs/492_corroboration_gated_backlog_prompt/summaries/01_*-summary.md` (Phase 7)
- A serializing `dependencies` edge on the sibling backlog-audit predicate record

## Rollback/Contingency

Every phase commits separately, so a single phase can be reverted with
`git revert <that phase's commit>` without disturbing the others. The one ordering constraint is
that Phases 4, 5 and 6 depend on the filter script from Phase 3 existing; reverting Phase 3 alone
would leave dangling filter calls, so revert Phases 4-6 first or alongside it.

Two changes need explicit attention on a rollback:
- The sibling record's dependency edge from Phase 1 is a state change, not a file change, and is
  not reverted by a `git revert`. Remove it deliberately if this task is abandoned.
- Phase 7's deployed tree is regenerated from the source store, so reverting the source-store
  commits and re-running the deploy restores the prior deployed state; the deployed tree itself is
  never hand-edited.

If a rollback must discard uncommitted working-tree changes, take a durable checkpoint first per
`context/contracts/recovery.md`'s rollback rung (which names the invocation shape, including its
out-of-scope override flag) rather than reverting the tree ad hoc. An ordinary defensive
checkpoint before risky work uses the non-reverting `--no-revert` form instead.
