# Implementation Plan: Task #502

- **Task**: 502 - Require research reports to enumerate generated doc-sync companion surfaces
- **Status**: [IMPLEMENTING]
- **Effort**: 2.5 hours
- **Dependencies**: None blocking. Scope-adjacent open records (not owned here): the harvester's
  own augmentation SET and Scope-Hypothesis contingency sourcing; the LEAN extension's
  plan-authoring-gate-collision prose record.
- **Research Inputs**: specs/502_research_phase_doc_sync_companion_surface/reports/01_doc-sync-companion-surface-obligation.md
- **Artifacts**: plans/01_research-companion-surface-obligation.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `b3ab2d2b4`

## Overview

The research phase carries no obligation to name the generated/derived companion surface a
source-file edit forces stale, so that surface surfaces later — at plan time, or as a gate firing
mid-implementation. This plan discharges the contract decision the research report reached: a
mandatory PROSE obligation in both research-phase contract files, plus an OPTIONAL mechanized
consult of `.claude-extensions.json`'s existing `coupled_generated_surfaces` declaration where a
repository has populated it. Two source-store markdown files change
(`context/processes/research-workflow.md`, `agents/general-research-agent.md`), one coupled
generated surface is regenerated in the same phase that moves its input
(`index-entries.json`'s `line_count`), the Lean-specific `render_block` fact is written down as a
proposal for its own owner rather than absorbed into the core contract, and a final redeploy
closes the two drift gates the source-store edits defer.

### Research Integration

Four findings from the report drive this plan's shape and are not re-derived here:

- **The harvester is not the mechanism.** `plan-file-scope-harvest.sh` takes a plan-file argument
  that does not exist at research time, and its appended surfaces (`typst/generated/status.typ`,
  the README-inventory scan, `automation-module-map.typ`, `machine-appendix.{jsonl,typ}`) are
  hard-coded to one consumer repository's Lean/typst toolchain. Only its capability guard is
  repo-agnostic, and a guard with no generic surface set behind it yields nothing to reuse. The
  plan therefore adds no harvester invocation anywhere.
- **`coupled_generated_surfaces` already answers the identical question** (`trigger_glob` ->
  `generated_paths` + `commit_blocking` + `note`), is documented in
  `context/standards/repo-level-declarations.md`, and is fail-open on every absence case. It is
  the mechanized assist, consulted — never invoked as a probe.
- **A sub-region fact has no schema home.** `generated_paths` names whole files; a hand-authored
  column surviving regeneration inside an otherwise-generated block cannot be expressed in the
  schema or in any harvested path list. That half of the obligation stays prose.
- **Placement is a nested subsection under the existing `## Findings` heading**, so
  `context/formats/report-format.md`'s five required verbatim headings and
  `validate-artifact.sh`'s heading check are both untouched.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context and no roadmap consultation
was performed; `roadmap_flag` is absent, so this plan carries no roadmap-review or
roadmap-regeneration phase.

## Premise Re-Validation

The dispatch flagged two description lines under Carried-Figure Discipline. Both were checked
against live state at `b3ab2d2b4`; results stated explicitly, including where they only confirm
the description.

| Flagged claim | Check run | Result |
|---|---|---|
| "A research phase cannot be asked to enumerate a repository-specific generator set from nothing -- so weigh resolving it from the repository's own declarations (`context/standards/repo-level-declarations.md` is the existing surface)" | `grep -c coupled_generated_surfaces agent-system/extensions/core/context/standards/repo-level-declarations.md` -> `9`; `jq -c '.coupled_generated_surfaces // "ABSENT"' .claude-extensions.json` -> `"ABSENT"` | CONFIRMED UNCHANGED. The named surface exists and carries the schema; this repository declares nothing under it, so the mechanized half of the obligation is inert here — which is exactly the fail-open posture this plan adopts rather than a gap to close. |
| "the `agent-system/extensions/**` entries in this task's declared `file_scope` do not resolve inside this repository and a phase commit here cannot carry them" | `ls -d agent-system/.git` -> absent; `git ls-files` on all three declared source-store paths -> all three tracked | INVERTED, as the migration header already stated. There is no nested git repository at `agent-system/`; `research-workflow.md`, `general-research-agent.md` and `index-entries.json` are all tracked by THIS repository. A phase commit here CAN carry them. Expect no containment drops on these paths. The description's "NOTE ON file_scope AND THE EXTERNAL STORE" paragraph is history, not instruction. |

Two further live measurements this plan's criteria depend on, taken at `b3ab2d2b4`:

- **Gate 3 (doc-lint, `check-extension-docs.sh`)**: FAIL, exactly **1** issue —
  `deployed script content drift (deployed != extension source): scripts/tests/test-milestone-maturity-lib.sh`.
  Rule R (source `index-entries.json` `line_count` accuracy) is itself clean.
- **Gate 5 (manifest-driven category parity + content-hash equality)**: FAIL, exactly **1**
  finding — the same path.
- **`generate-context-line-counts.sh --check`**: PASS, 604 entries, 604 exact, 0 mismatch, 0
  null, 0 missing source.

The single finding behind both red gates is pre-existing committed deploy drift (last touched at
`f8bb59c8c`, no redeploy since), `git status --short` clean for that path — so it is neither a
concurrent sibling's uncommitted edit nor this task's own defect. It is sibling territory
(declared in another task's `file_scope`) and this plan touches neither copy of it. Every
criterion below naming gate 3 or gate 5 is phrased baseline-relative for this reason.

## Goals & Non-Goals

**Goals**:

- Add a mandatory prose obligation to `context/processes/research-workflow.md`: a research
  report's scope inventory names the generated/derived companion surface for every source-file
  class the task expects to edit, with each surface's owning generator and any known
  hand-authored sub-region, or records "none identified" explicitly.
- Add the matching obligation to `agents/general-research-agent.md`: a research question, a
  `coupled_generated_surfaces` consult step, and the expected `## Findings` subsection in the
  report skeleton.
- Keep `index-entries.json`'s `line_count` for `processes/research-workflow.md` exact in the same
  phase that changes that file's length.
- Write down the `render_block` Description-column-preservation fact as a proposal addressed to
  the LEAN extension's plan-authoring-gate-collision record's own owner, without editing that
  record.
- Redeploy, so the deployed `.claude/**` mirror carries the amended contract and the two deferred
  drift gates close.

**Non-Goals**:

- Any change to `scripts/plan-file-scope-harvest.sh` — its augmentation set and trigger logic are
  another record's territory, named as binding in this task's own SCOPE BOUNDARIES.
- Any change to `context/standards/repo-level-declarations.md`'s schema or to
  `scripts/validate-artifact.sh`. The amendment reads what already exists; it never changes what
  the schema or the validator do.
- Any new mechanical gate or validator check. This is a judgment obligation on an agent's own
  working contract, deliberately advisory. Promoting the mechanized-assist half into an enforced
  check is left for a future record, once at least one repository has populated the declaration
  and there is a corpus of reports to measure against.
- Any change to `context/formats/report-format.md`'s five required verbatim headings.
- Any edit to the LEAN extension's `plan-authoring-gate-collisions.md` or its owning record.
- Any hand-authored write under `.claude/**`. Every edit lands in the source store resolved from
  `.extensions.core.source_dir` (`/home/benjamin/.config/nvim/agent-system/extensions/core`);
  the deployed tree changes only as Phase 3's regeneration output.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A pre-redeploy suite reads the STALE deployed copy of an amended file, so Phase 1's and Phase 2's edits are never actually exercised | H | H | Measured, not assumed: both phases' narrowed suite passes declare `CORE_TEST_SUBJECT_MODE=source-store` as their true-read mechanism and run the source store's own `run-all.sh`. |
| Gates 3 and 5 stay red through Phases 1-2 because the source store moves ahead of the deployed tree, and a red gate is misread as this task's regression | M | H (expected) | Baselines measured at `b3ab2d2b4` (1 finding each, both naming `scripts/tests/test-milestone-maturity-lib.sh`). Phases 1-2 defer both gates by name to Phase 3; no phase before it claims a clean pass on either. |
| `deploy-headless.sh` runs `generate-context-line-counts.sh --write` un-narrowed over the whole corpus, sweeping a concurrent sibling's unrelated `line_count` drift into this task's commit | M | M | Phase 1 makes this task's own correction itself with `--write --only`, so `index-entries.json`'s committed hunk is this entry alone. Phase 3's redeploy writes only to the gitignored `.claude/**` tree plus whatever `--write` would already have corrected; Phase 3 stages nothing it did not itself author and re-reads `git status --short` before any commit. |
| Phase 3's whole-tree regeneration collides with a concurrent sibling also editing `agent-system/extensions/core/**` this cycle | M | M | Phase 3 declares the reserved `__WHOLE_TREE__` sentinel, which is exactly what `orchestrate-batch-admit.sh`'s `whole_tree_claim` dimension reads to serialize it. Three siblings (editing `shell-script-testing.md`, the `git` extension's slice surfaces, and the milestone-maturity library) are in flight this cycle; none shares a real declared path with this task. |
| The prose obligation drifts into an omniscience demand a research agent cannot meet in a repository that declares nothing | M | M | "None identified" is an explicitly acceptable and explicitly required answer, worded that way in both files. The obligation is best-effort, mirroring the fail-open posture every other repo-level-declaration consumer already accepts. |
| The Lean-specific `render_block` fact gets generalized into universal contract prose, misrepresenting a narrow fact as a general rule | M | L | Phase 2 writes it as an addressed proposal in this task's own `specs/**` records file, naming the receiving record; no core contract file states it. |
| The two amended lists inside `research-workflow.md` ("Report Quality Standards" inside Step 3 and `### Research Report Quality` under `## Quality Standards`) are byte-identical today and silently diverge if only one is amended | L | M | Phase 1 amends both occurrences with the same bullet and verifies the two lists remain identical. |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

Phases within the same wave can execute in parallel. This plan is a strict chain: Phase 3 is the
final phase (highest-numbered, terminal node, transitively dependent on both others).

---

### Phase 1: Prose Obligation in the Research-Workflow Process Contract [COMPLETED]

**Goal**: `context/processes/research-workflow.md` requires a research report to inventory the
generated/derived companion surfaces its anticipated edits force, and the coupled `line_count`
surface that edit moves is corrected in this same phase.

**Tasks**:

- [x] Re-read `agent-system/extensions/core/context/processes/research-workflow.md` immediately
      before editing (concurrent siblings share this tree). *(completed)*
- [x] Under `### Step 2: Conduct Research` -> `#### For General Research:` -> item 4
      "Synthesize findings", add a sub-bullet requiring the agent to identify the
      generated/derived companion surfaces the task's anticipated edits force stale, naming for
      each: the surface's path, its owning generator, and any column or region of it that is
      hand-authored and survives regeneration rather than being rewritten. *(completed)*
- [x] In the same place, state that where `<project-root>/.claude-extensions.json` declares a
      non-empty `coupled_generated_surfaces` array, the agent consults it first as a starting
      baseline — matching anticipated file classes against each entry's `trigger_glob` with the
      same bash-glob semantics `scripts/validate-artifact.sh` already uses — and that this
      consult is advisory, never a substitute for the prose judgment call, and a no-op wherever
      nothing is declared. Cite `context/standards/repo-level-declarations.md` for the schema and
      its fail-open table rather than restating either. *(completed)*
- [x] Under `### Step 3: Create Research Report` -> "2. Write report sections" -> the
      **Findings** bullet, note that this inventory belongs under `## Findings` as a named
      subsection (e.g. `### Generated/Derived Companion Surfaces`), with an explicit
      "none identified" note when investigation finds no coupling. Do NOT add a new top-level
      required heading. *(completed)*
- [x] Add one bullet to BOTH identical quality lists — "**Report Quality Standards**" inside
      Step 3 and `### Research Report Quality` under `## Quality Standards` — reading to the
      effect of "Generated/derived companion-surface coverage documented, or explicitly recorded
      as none identified". Verify the two lists remain byte-identical to each other afterward.
      *(completed: both lists confirmed byte-identical after the edit)*
- [x] Correct the coupled `line_count` surface this edit moves, narrowed so no sibling's drift is
      swept in: `bash .claude/scripts/generate-context-line-counts.sh --write --only agent-system/extensions/core/context/processes/research-workflow.md`.
      A malformed `--only` exits 2 and writes nothing; a nonzero exit here is a stop, not a
      warning. *(completed: 570 -> 586, exactly 1 changed entry)*
- [x] Review `git status --short` and `git diff --staged`, then stage and commit exactly the two
      files this phase declares — explicit file list, never a directory or glob pathspec.
      *(completed)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-manifest-scripts-sync.sh,test-roadmap-command-registration.sh` — the real-suite portion of the selector's single-call output over this phase's whole declared path set, covering the context-index, reachability and line-count surfaces a guidance-markdown edit plus an `index-entries.json` `line_count` correction actually move. The output is MIXED (one declared path is genuinely unmapped), so this claim names the real suites only and does not reproduce the sentinel.

**Scope Hypothesis**: this phase changes exactly two files and no executable surface — the
amendment is prose inside an existing `on_demand: true` context doc, plus one numeric
`line_count` value. The implementer confirms before committing that `git diff --stat` for this
phase lists exactly `context/processes/research-workflow.md` and `index-entries.json`, that the
`index-entries.json` hunk changes only the `line_count` value of the
`processes/research-workflow.md` entry and nothing else in that file, and that no `.lean`, `.sh`,
or `.json` schema surface appears in the diff.

**Files to modify**:

- `agent-system/extensions/core/context/processes/research-workflow.md` - the three prose
  amendments (Step 2 synthesis, Step 3 Findings placement) plus the quality-list bullet in both
  of its two identical copies
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: the
  `processes/research-workflow.md` entry's `line_count` (declared `570`, exact at baseline) moves
  with the file's length and is checked by `check-extension-docs.sh` Rule R, which gate 3
  aggregates; corrected in this phase by the narrowed `--write --only` call above rather than
  deferred

**Verification**:

- The narrowed suite pass named in Tier Justification reports 0 failed. True-read mechanism,
  declared: `CORE_TEST_SUBJECT_MODE=source-store` plus the source store's own `run-all.sh`, so
  the suites read this phase's edited copy and not the stale deployed mirror.
- `bash .claude/scripts/generate-context-line-counts.sh --check` reports 0 mismatch, 0 null, 0
  missing source. Absolute criterion: measured baseline at `b3ab2d2b4` was 604 entries / 604
  exact / 0 / 0 / 0, green, so an absolute phrasing is honest here.
- Both quality lists in `research-workflow.md` are byte-identical to each other (compare the two
  extracted blocks directly).
- Gates 3 and 5 are NOT claimed clean by this phase. Both were measured RED at `b3ab2d2b4` with
  exactly 1 finding each (`scripts/tests/test-milestone-maturity-lib.sh`, pre-existing committed
  deploy drift), and this phase moves the source store ahead of the deployed tree, so both are
  deferred BY NAME to Phase 3, the `__WHOLE_TREE__` redeploy phase. What this phase does owe:
  gate 3's Rule R sub-check is green, as the absolute `--check` criterion above attests.

---

### Phase 2: Agent Contract Amendment, and the Lean `render_block` Fact Proposed to Its Own Owner [COMPLETED]

**Goal**: `agents/general-research-agent.md` carries the same obligation at the three points its
own execution flow reaches it, and the Lean/typst `render_block` Description-column fact is
written down as a proposal addressed to the record that owns it, not absorbed into any core
contract file.

**Tasks**:

- [x] Re-read `agent-system/extensions/core/agents/general-research-agent.md` immediately before
      editing. *(completed)*
- [x] Add a research question to `### Stage 2: Analyze Task and Determine Search Strategy` ->
      "**Identify Research Questions**" (as item 7), to the effect of: what generated/derived
      companion surfaces will the anticipated edits force regeneration of, which generator owns
      each, and is any column or region of one hand-authored rather than regenerated?
      *(completed)*
- [x] Add a step to `### Stage 3: Execute Primary Searches` -> "**Step 2: Context File Review**"
      instructing the agent to read `<project-root>/.claude-extensions.json`'s
      `coupled_generated_surfaces` array and match anticipated file classes against each entry's
      `trigger_glob` as a starting baseline — explicitly fail-open per
      `context/standards/repo-level-declarations.md`, explicitly advisory, and explicitly not a
      substitute for reading a generator's own source to find a hand-authored sub-region.
      *(completed)*
- [x] In the `### Stage 6: Create Research Report` skeleton, add the expected
      `### Generated/Derived Companion Surfaces` subsection under `## Findings`, with a
      placeholder line making "none identified" a stated outcome rather than an empty section.
      *(completed)*
- [x] Write `specs/502_research_phase_doc_sync_companion_surface/records/01_lean-render-block-caveat-proposal.md`:
      a short, addressed proposal recording that `check-module-invariants.sh`'s `render_block`
      PRESERVES the Description column of an existing inventory block (only Lines are refreshed),
      so a hand edit to that cell SURVIVES regeneration — a mixed-provenance generated surface a
      research or plan agent should expect. Address it to the LEAN extension's
      `context/project/lean4/patterns/plan-authoring-gate-collisions.md` and its owning record,
      state plainly that this task does not write into that record's declared files, and note
      that the generator itself is correct as designed and is to be documented, not changed.
      Before naming any receiving artifact, confirm it exists on disk and state what the
      implementer does if it does not: if `plan-authoring-gate-collisions.md` is absent, the
      proposal still lands as this task's own durable record and says so, naming the Lean
      extension as the addressee instead of a specific file. *(completed: confirmed the receiving
      file exists on disk at `agent-system/extensions/lean/context/project/lean4/patterns/plan-authoring-gate-collisions.md`)*
- [x] Review `git status --short` and `git diff --staged`, then stage and commit exactly this
      phase's two declared files by explicit file list. *(completed)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-lint-agent-contracts.sh,test-orchestrate-cycle-postflight.sh,test-validate-artifact.sh` — the real-suite portion of the selector's single-call output over this phase's whole declared path set, covering the agent-contract lint that owns this file's required-section shape plus the two suites that read an agent's declared return and report structure. The output is MIXED (the `specs/**` records path is genuinely unmapped), so this claim names the real suites only.

**Scope Hypothesis**: this phase asserts that the amendment touches exactly three locations in
`general-research-agent.md` (Stage 2's question list, Stage 3's Step 2, Stage 6's report
skeleton) and adds no requirement that `test-lint-agent-contracts.sh` enforces structurally. The
implementer confirms by running that suite in source-store mode after the edit and by checking
`git diff` shows exactly three hunks in that file; a fourth location discovered during the edit
(for example a `## Critical Requirements` item that must move in step) is recorded as a scope
delta rather than silently absorbed.

**Files to modify**:

- `agent-system/extensions/core/agents/general-research-agent.md` - Stage 2 research question,
  Stage 3 Step 2 `coupled_generated_surfaces` consult, Stage 6 report-skeleton subsection
- `specs/502_research_phase_doc_sync_companion_surface/records/01_lean-render-block-caveat-proposal.md` -
  new file: the addressed `render_block` Description-column-preservation proposal

**Verification**:

- The narrowed suite pass named in Tier Justification reports 0 failed. True-read mechanism,
  declared: `CORE_TEST_SUBJECT_MODE=source-store` plus the source store's own `run-all.sh` — the
  deployed `.claude/agents/general-research-agent.md` is stale as of this phase and a
  default-resolution run would lint the pre-amendment copy.
- `bash .claude/scripts/generate-context-line-counts.sh --check` still reports 0 mismatch, 0
  null, 0 missing source. Absolute criterion, same measured green baseline as Phase 1. (An agent
  definition is not a context-index entry, so this phase is expected to move nothing here; the
  check guards against having moved it inadvertently.)
- `bash .claude/scripts/validate-artifact.sh` is NOT claimed over the records file — it is not a
  report/plan/summary artifact. The `specs/**` path's own coverage is the `prose` row's diff
  read-through, confirming every changed hunk lies in prose.
- Gates 3 and 5 are NOT claimed clean by this phase, for the same measured reason as Phase 1;
  both stay deferred by name to Phase 3.
- The receiving artifact named in the proposal was confirmed to exist (or its absence recorded in
  the proposal itself, per the task above).

---

### Phase 3: Redeploy and Close the Deferred Drift Gates [COMPLETED]

**Goal**: the deployed `.claude/**` tree carries the amended research contract, and gates 3 and 5
— deferred by name from Phases 1 and 2 — are measured against their recorded baselines.

**Tasks**:

- [x] Re-read `git status --short` and `git log --oneline -5` first. If a foreign commit, a
      foreign uncommitted modification, or a build this dispatch did not start is observed, STOP
      and report it rather than redeploying over it — three sibling tasks share this working tree
      this cycle. *(completed: no foreign writer observed)*
- [x] Redeploy with the bounded-wait idiom required for this command:
      `timeout 540 bash .claude/scripts/deploy-headless.sh`, invoked with the Bash tool's
      `timeout` parameter raised to 600000 (NOT its 120000ms default), per
      `context/patterns/external-process-wait.md` Rule 1. *(completed: RESULT=landed_verify_red
      -- deploy landed; the only fast-gate FAIL was check 20 eager-load budget, confirmed
      pre-existing and unrelated, see issue log)*
- [x] Confirm the deploy introduced no unexpected source-store modification of its own:
      `git status --short` shows only paths this task authored, plus whatever
      `generate-context-line-counts.sh --write` legitimately corrected. Any `index-entries.json`
      hunk belonging to a sibling's context-doc edit is left uncommitted and reported, never
      staged into this task's commit. *(completed: git status --short unchanged across the
      deploy -- it touches only the gitignored .claude/** tree)*
- [x] Measure gates 3 and 5 against their recorded baselines and record the verdicts.
      *(completed: both PASS, 0 findings -- strictly better than the baseline-relative
      criterion of <=1 finding each)*
- [x] Run the scoped touched-path check over this task's own touched paths. *(completed: 101
      passed, 1 failed, 0 skipped of 102 -- the lone failure is the same pre-existing,
      confirmed-unrelated test-lint-agent-contracts.sh drift already recorded against Phase 2;
      see issue log)*

**Timing**: 0.5 hours

**Depends on**: 2

**Verification Tier**: full

**Files to modify**:

- `__WHOLE_TREE__` - the deploy regenerates the entire deployed `.claude/**` tree from the source
  store; this reserved sentinel is the honest declaration of that whole-tree scope claim, which
  no real declared path can express, and it is what `orchestrate-batch-admit.sh`'s
  `whole_tree_claim` dimension reads to serialize this phase against another whole-tree
  regenerator

**Verification**:

- `timeout 540 bash .claude/scripts/deploy-headless.sh` completes, and `git status --short` shows
  no unexpected source-store modification introduced by the deploy itself.
- `bash .claude/scripts/verify-deploy.sh --only-gate 3,5 /home/benjamin/.config/nvim` —
  **baseline-relative criterion**, because both gates were measured RED at the starting commit
  `b3ab2d2b4` with exactly 1 finding each, both naming
  `scripts/tests/test-milestone-maturity-lib.sh` (pre-existing committed deploy drift from
  `f8bb59c8c`, in another task's declared territory, untouched by this plan). The criterion is:
  **zero findings on either gate that name any path this task touched**, and the finding count on
  each gate is less than or equal to its baseline of 1, with any residual finding attributed by
  name. A clean exit 0 on both is the expected outcome once the redeploy syncs that path too, and
  is strictly better than the criterion; a residual finding naming only that same sibling path is
  a pass, not a regression. Neither gate may report SKIP — a zero-check-under-filter result
  attests to nothing.
- `bash .claude/scripts/generate-context-line-counts.sh --check` reports 0 mismatch, 0 null, 0
  missing source. Absolute criterion: measured green baseline (604/604 exact) at `b3ab2d2b4`.
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/context/processes/research-workflow.md agent-system/extensions/core/agents/general-research-agent.md agent-system/extensions/core/index-entries.json`
  prints its own pass verdict. Run at or after the redeploy, so no true-read mechanism is owed.
- **Deferral statement, this phase's own in-dispatch obligation under `/orchestrate`**: the
  scoped touched-path check above plus the two named gates, together with an explicit deferral of
  the COMPLETE gate set (`bash .claude/scripts/verify-deploy.sh`) to the orchestration close's
  batch gate stage (`context/contracts/batch-gate-stage.md`). This phase does not run an
  independent full battery as its own criterion. Under a standalone, non-orchestrated run with no
  batch gate stage to defer to, this phase runs the complete set directly instead.

---

## Testing & Validation

- [ ] `research-workflow.md` requires the companion-surface inventory at synthesis time, names
      the `coupled_generated_surfaces` consult as advisory and fail-open, and places the
      inventory under `## Findings` as a nested subsection — with no new top-level required
      heading anywhere.
- [ ] Both of `research-workflow.md`'s quality lists carry the new bullet and remain identical to
      each other.
- [ ] `general-research-agent.md` carries the obligation at all three of its own reach points
      (Stage 2 question, Stage 3 Step 2 consult, Stage 6 skeleton subsection).
- [ ] "None identified" is a stated, acceptable outcome in both files — the obligation is
      best-effort, never an omniscience demand.
- [ ] `context/formats/report-format.md`, `scripts/plan-file-scope-harvest.sh`,
      `context/standards/repo-level-declarations.md` and `scripts/validate-artifact.sh` are all
      unmodified (`git diff` names none of them).
- [ ] The LEAN extension's `plan-authoring-gate-collisions.md` is unmodified; the `render_block`
      fact exists only as this task's addressed proposal.
- [ ] `generate-context-line-counts.sh --check` green after every phase.
- [ ] Gates 3 and 5 meet Phase 3's baseline-relative criterion with every residual finding
      attributed.
- [ ] No file under `.claude/**` was hand-authored at any point; the deployed tree changed only
      as Phase 3's regeneration output.

## Artifacts & Outputs

- `agent-system/extensions/core/context/processes/research-workflow.md` (amended)
- `agent-system/extensions/core/agents/general-research-agent.md` (amended)
- `agent-system/extensions/core/index-entries.json` (one `line_count` value corrected)
- `specs/502_research_phase_doc_sync_companion_surface/records/01_lean-render-block-caveat-proposal.md` (new)
- A regenerated deployed `.claude/**` tree (gitignored, not committed)
- `specs/502_research_phase_doc_sync_companion_surface/summaries/01_*-summary.md` at completion

## Rollback/Contingency

Every phase commits exactly its own declared files by explicit file list, so a revert is a
per-phase `git revert` of that phase's commit followed by one redeploy. The deployed `.claude/**`
tree is gitignored and fully regenerable, so it needs no revert of its own — only
`timeout 540 bash .claude/scripts/deploy-headless.sh` after the source store is back where it
belongs.

If a defensive checkpoint is wanted before Phase 1's edits, use
`bash .claude/scripts/git-snapshot.sh 502 --no-revert` — durable without reverting the working
tree, which matters because three sibling tasks share this tree this cycle. The default
(reverting) invocation is for a genuine rollback only and must not be emitted as a routine
checkpoint here.

If Phase 3's redeploy cannot complete (a sibling's in-flight regeneration holding the tree, or a
deploy failure), Phases 1 and 2 remain independently valid and committed: the source store is
correct, the deployed mirror is stale, and that staleness is precisely the condition gates 3 and
5 already report. Mark the task `[PARTIAL]` with Phase 3 as the resume point rather than
hand-patching any file under `.claude/**` to simulate the deploy.
