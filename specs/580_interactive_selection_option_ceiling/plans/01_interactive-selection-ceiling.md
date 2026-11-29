# Implementation Plan: Interactive Selection Option Ceiling

- **Task**: 580 - Interactive selection option ceiling
- **Status**: [IMPLEMENTING]
- **Effort**: 3.25 hours
- **Dependencies**: None
- **Research Inputs**: specs/580_interactive_selection_option_ceiling/reports/01_interactive-selection-ceiling.md
- **Artifacts**: plans/01_interactive-selection-ceiling.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `6863bdee284518bdd97c3d159bb2f2e1a9112c55` (`6863bdee2`) — the commit every
  measured baseline in this plan was taken against.

## Overview

`agent-system/extensions/core/context/standards/interactive-selection.md` prescribes
selection behavior in five item-count brackets (1-10, 11-20, 21-50, 51-100, >100) that the
`AskUserQuestion` tool cannot execute: its `options` array is capped at 4 per question. This plan
rewrites the document's capability model against the tool's real, directly-measured schema —
4 options per question AND 1-4 questions per call, a second axis the document never mentions —
settles the >4-item strategy as a triage-gate-plus-packing hybrid, corrects every other capability
claim in the document against that schema, and records the obligated-consumer handoff list as a
task-scoped record rather than inside the durable standard. Definition of done: the standard
states the corrected model once, no consumer file is edited, the coupled `index-entries.json`
line count is reconciled, and the corrected standard is redeployed.

### Research Integration

The research report is integrated in full and its central correction to the task description is
adopted: the real single-call capacity is 4 questions x 4 options, not one question x 4 options,
which moves the threshold at which any ">4 strategy" needs to trigger. The report's recommended
model (Recommendations 1-4) and its handoff ranking (Recommendation 5) are ratified, with three
plan-time amendments recorded under `## Decisions` below.

**Premise re-validation (Carried-Figure Discipline).** Every trigger-class claim the dispatch
carried was re-derived at plan time against live state, not accepted from the description or the
report:

| Claim | Re-derivation at plan time | Result |
|---|---|---|
| `options` capped at 4 (minItems 2, maxItems 4) | `sdk-tools.d.ts` `AskUserQuestionInput`, `@minItems 2 / @maxItems 4` on `options` | CONFIRMED |
| Five-bracket Threshold Guidelines table + pseudocode present | Read the target file directly | CONFIRMED |
| "Standard Option Labels" lists "Select all" for ">20 items" | Read the target file directly | CONFIRMED |
| "Keep under 60 characters" / "under 100 characters" guidance present | Read the target file directly | CONFIRMED present in the document; CONFIRMED absent from the tool schema (label's only guidance is "concise (1-5 words)"; `description` carries no length guidance at all) |
| `preview` exists and is unmentioned in the document | `preview?: string` present per option in the schema; `grep -c preview` on the target file returns 0 | CONFIRMED both halves |
| `preview` is single-select only | Tool prose in the installed CLI binary: "previews are only supported for single-select questions (not multiSelect)" — identical in both the markdown and HTML preview-format variants | CONFIRMED |
| `questions` capped at 1-4 per call (the report's own central addition) | `@minItems 1 / @maxItems 4` on `questions`; `multiSelect` is a per-question field | CONFIRMED |
| `header` capped at 12 characters | Schema: "Very short label displayed as a chip/tag (max 12 chars)" | CONFIRMED (document's "1-3 words" is a word count, not the real constraint) |
| `tier-selection.sh` Tier 1/Tier 3 build uncapped option arrays | Read: Tier 1 `jq map()` over grouped issues (no cap); Tier 3 python `options.append()` loop (no cap); Tier 2 hard-codes 3 | CONFIRMED |
| `skill-spawn/SKILL.md` topic picker uses bare-string options | Read: `"options": ["<existing-topic-1>", "<existing-topic-2>", "New topic..."]` | CONFIRMED |
| `meta-interview.md` "not independently broken" | CORRECTED — see `## Decisions` | FALSIFIED |

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch context and no roadmap flag is set; no roadmap
consultation applies.

## Goals & Non-Goals

**Goals**:
- Replace the Threshold Guidelines table and its "Threshold Implementation" pseudocode with a
  model built on the measured 4-options-per-question and 1-4-questions-per-call ceilings, defining
  the `<=4` case and the `>4` case explicitly.
- Settle the `>4` strategy, state how a multiSelect batch's partial selections accumulate across
  questions, and state what happens when the operator abandons mid-batch.
- Restate the "Standard Option Labels" table's "Select all" row in terms of the settled outcome,
  retiring its unreachable ">20 items" premise.
- Correct the document's remaining capability claims (header/label/description limits) and add a
  `preview` section stating what it is and is not for.
- Record the obligated-consumer handoff list for the successor renderer record, as a durable
  task-scoped record.
- Reconcile the coupled `index-entries.json` line count and redeploy the corrected standard.

**Non-Goals**:
- Editing any consumer file. The seven named consumers, and the three additional ones this plan
  adds, are enumerated as a handoff list only; `this record owns the standard only` per the
  dispatch's Required Outcome 5.
- Building the shared option-rendering helper or adopting it anywhere — owned by the sequenced
  successor record.
- Changing the backlog-audit prompt's firing condition or the actions it offers — owned by the
  separate open corroboration-gated-backlog-prompt record.
- Adopting `preview` at any call site. The standard documents the field; no consumer is wired to
  it here.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The dispatch's own verification bullet ("a repo-wide grep finds no surviving prescription of a >4-option single question in the standard **or in any document that cites it**") cannot be met absolutely, because Required Outcome 5 forbids editing those documents | H | Certain — the two obligations are in direct tension as written | Phrase that criterion baseline-relative against the measured starting-commit baseline (below), with an absolute criterion retained only for the one file this task owns. Recorded as a Decision, not a silent narrowing. |
| The packed-questions tier (up to 4 questions in one call) has zero precedent in this codebase, so the standard would prescribe an untested shape | M | M | The standard states the mechanism and its one measured hazard (answer-map keying, below); building and testing a packing helper stays with the successor renderer record, which the handoff record names explicitly. |
| A future `@anthropic-ai/claude-code` version bump silently moves the caps this document now hard-codes | M | M | The standard records the local verification recipe (package path + the exact grep) so the numbers are re-derivable rather than trusted, per the research's Context Extension recommendation. |
| Editing an indexed `context/**` file moves its `index-entries.json` `line_count`, which `check-extension-docs.sh` Rule R checks | M | Certain | Declared in every phase that moves the count; reconciled in the final phase via the sanctioned regenerator. Rule R is not commit-blocking in this repository (verified: no `.git/hooks/pre-commit`), so deferred reconciliation is permitted. |
| A concurrent sibling (`plan` phase, declaring `context/workflows/meta-interview.md`, `docs/reference/standards/multi-task-creation-standard.md`, `commands/task.md` among others) edits a file this plan discusses | M | L | No overlap: this plan's `Files to modify` sets intersect that sibling's `file_scope` in zero paths, precisely because consumers are out of scope. Re-read before each edit and stage only this task's own hunks, per the dispatch's concurrency note. |

## Decisions

- **Decision**: Ratify the research's triage-gate + packing hybrid as the `>4` verdict (closest to
  the dispatch's candidate (c)), keyed to the measured 4-questions x 4-options capacity rather
  than to a single-question primitive. **Grounds**: the tool's own runtime validator docstring
  frames the remedy for "more than 4" as *"group or split if you have more"* — two complementary
  mitigations, not a forced choice between the dispatch's candidates (a) and (b).
- **Decision (amends research Recommendation 2)**: The mid-batch abandonment rule is keyed on the
  text the agent actually receives in `answers`/`response`, **never** on the output's `unanswered`
  field. **Grounds**: that field's own schema docstring states *"The model does not see this field;
  put the text it should read in `answers`"* — so an agent structurally cannot branch on it. The
  research's recommendation named it as the detection mechanism; that half is corrected here.
- **Decision (adds to research Recommendation 1)**: The standard must state that `answers` is a
  map keyed by **question text**, so two questions packed into one call MUST carry distinct
  question text or their answers collide in that map. **Grounds**: measured directly —
  `answers: { [k: string]: string }`, documented as "question text -> answer string; multi-select
  answers are comma-separated". This is a hard constraint on the packing tier that no prior
  record states.
- **Decision (corrects research `## Findings`)**: `context/workflows/meta-interview.md` IS an
  obligated consumer, contrary to the research's "sampled, not found broken" classification, and
  `skills/skill-project-overview/SKILL.md` is a consumer the research did not list at all.
  **Grounds**: a structural scan at plan time (counting `"label":` entries inside each literal
  `"options"` array) finds `meta-interview.md:86` carrying 5 options, and
  `skill-project-overview/SKILL.md` carrying 5 at `:207` and 6 at `:247`. Three further
  documents carry the retired ">20 items" prescription in prose and are added to the handoff
  list: `commands/fix-it.md:163`, `docs/reference/standards/multi-task-creation-standard.md:137`,
  and `context/patterns/task-review-mode.md:193`.
- **Decision**: The obligated-consumer handoff list lives in
  `specs/580_interactive_selection_option_ceiling/records/consumer-handoff.md`, **not** inside
  `interactive-selection.md`. **Grounds**: a per-file defect enumeration is task-scoped and goes
  stale the moment the successor record lands its first fix, whereas the standard is durable;
  `specs/**` is also the sanctioned exempt tree for the task-reference and version-language rules
  that a defect list naturally wants to violate. The standard itself carries only the durable
  half — that the model is stated once there and must not be re-derived at a consumer.
- **Decision**: The dispatch's repo-wide verification bullet is phrased baseline-relative, with
  the baseline measured at plan time against starting commit `6863bdee2` and recorded below.
  **Grounds**: the gate's scope (repo-wide, every citing document) exceeds this task's own edit
  scope (one file), and it is not green at the starting commit, which is exactly the condition
  `plan-format.md`'s "Baseline-relative criteria for a gate that is not green at the starting
  commit" section governs. An absolute criterion is retained for the one file this task owns.

### Measured baselines (starting commit `6863bdee2`)

Independent structural scan — for each literal `"options": [ ... ]` array in every `*.md`/`*.sh`
file under `agent-system/extensions`, count its `"label":` entries and report those exceeding 4:

| Scope | Over-4-option literal blocks |
|---|---|
| `agent-system/extensions` (tree-wide) | **10** |
| `agent-system/extensions/core` | **3** — `context/workflows/meta-interview.md:86` (5), `skills/skill-project-overview/SKILL.md:207` (5), `skills/skill-project-overview/SKILL.md:247` (6) |
| `agent-system/extensions/core/context/standards/interactive-selection.md` | **0** |

Documents naming `interactive-selection.md` in the source store at the starting commit:
`context/formats/command-output.md`, `context/patterns/topic-assignment-pattern.md`, and
`index-entries.json` (the generated index). The two prose citers are reference pointers, not
threshold prescriptions.

`index-entries.json`'s declared `line_count` for `standards/interactive-selection.md` is **272**,
matching `wc -l` of the file at the starting commit.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 2, 3 |

Phases within the same wave can execute in parallel.

### Phase 1: Replace the Capability Model and Settle the >4 Strategy [COMPLETED]

**Goal**: The document's schema block, Threshold Guidelines table, and Threshold Implementation
pseudocode state the measured 4-options-per-question / 1-4-questions-per-call model, and the `>4`
strategy is settled in prose with its accumulation and abandonment rules.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/context/standards/interactive-selection.md`
      immediately before editing (a sibling task is dispatched this same cycle on this tree).
- [x] Rewrite the `## AskUserQuestion Schema` block so it shows the real call shape: a
      `questions` array (1-4 entries), each entry carrying `question`, `header` (max 12 chars),
      `multiSelect` (per question), and `options` (2-4 entries, each `{label, description,
      preview?}`). State that the tool supplies its own "Other" option, so an authored option
      list must not add one.
- [x] Replace the five-bracket `## Threshold Guidelines` table with the capacity-keyed model:
      `N <= 4` (one question, no batching, no grouping); `5 <= N <= 16` (single-call packing —
      partition into up to 4 chunks of up to 4 and issue ONE call carrying up to 4 independent
      `multiSelect` questions, each `header` naming its chunk within the 12-character cap);
      `N > 16` with a natural grouping axis (triage-gate narrowing, then recurse into the packing
      tier); `N > 16` with no grouping axis (batched successive calls, each itself using the
      packing tier, carrying an explicit "N of M" progress statement in the question text).
- [x] Replace the `### Threshold Implementation` pseudocode with pseudocode over the same four
      rows. Remove the `error("Too many items...")` terminal branch — it encodes the retired
      100-item ceiling.
- [x] State the settled `>4` verdict: for any `N > 4`, first ask a single-select triage gate of
      at most 4 options — "Select all N items", "Narrow by {axis}" (only where an axis exists),
      "Choose specific items", "Cancel" — then route per the table above.
- [x] State the accumulation rule: each call's `multiSelect` answers are unioned into one running
      selection set keyed by a stable item identifier carried in the option's `description` or an
      out-of-band index map, never by array position (positions shift between a group list and a
      per-item list rebuilt from a filtered subset).
- [x] State the answer-map constraint: `answers` is keyed by question text, so two questions
      packed into the same call MUST carry distinct question text or their answers collide.
- [x] State the abandonment rule: when the operator skips, dismisses, or replies in chat instead
      of answering, stop issuing further calls, KEEP every selection already accumulated, and
      report the partial result explicitly ("selected 11 of 34 before stopping"). State that this
      is detected from the text delivered in `answers`/`response` — the output's `unanswered`
      field is explicitly not visible to the model and must not be branched on.
- [x] Add the re-derivation recipe: name the installed package path and the exact
      `grep -n -A 45 "AskUserQuestionInput" .../sdk-tools.d.ts` invocation as the way to
      re-verify these caps after a client version bump, so the numbers are checkable rather than
      trusted.

**Timing**: 1.25 hours

**Depends on**: none

**Verification Tier**: prose

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase is expected to rewrite roughly 60-80 lines of a 272-line file
(the schema block, the threshold table, and the pseudocode block, plus the new `>4` prose), and to
touch no file other than the two declared below. Confirm at implementation time with
`git diff --stat` before committing; the 272-line starting figure is measured in
`### Measured baselines` above against the named starting commit, not carried from any other
record. `index-entries.json` is declared here because this edit moves the file's `line_count`,
but is deliberately NOT edited in this phase — its regeneration is scheduled in Phase 4.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/standards/interactive-selection.md agent-system/extensions/core/index-entries.json`
covers this phase's declared set, which `suite_selection_select` maps to
`test-context-reachability.sh`, `test-deploy-orphans.sh`, `test-index-entries-schema.sh`,
`test-install-uninstall-extension.sh`, `test-manifest-scripts-sync.sh` and
`test-roadmap-command-registration.sh` (the markdown path itself maps to no suite).

**Files to modify**:
- `agent-system/extensions/core/context/standards/interactive-selection.md` - schema block, Threshold Guidelines table, Threshold Implementation pseudocode replaced; `>4` verdict, accumulation, answer-map and abandonment rules added
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: this file's `line_count` entry for `standards/interactive-selection.md` moves; declared here, regenerated in Phase 4 (Rule R is not commit-blocking in this repository)

**Verification**:
- `grep -nE '1-10|11-20|21-50|51-100|>100' agent-system/extensions/core/context/standards/interactive-selection.md` returns no match — absolute criterion, correct because this file is the one this task owns and its own occurrence count IS zero after the edit.
- `grep -n 'Hard limit' agent-system/extensions/core/context/standards/interactive-selection.md` returns no match.
- The document states, in prose, all four of: the `<=4` case, the `>4` verdict, the accumulation rule, and the abandonment rule.
- `prose` tier's diff read-through: every changed hunk lies inside markdown prose, with no executable surface touched.

---

### Phase 2: Reconcile the Dependent Sections and Capability Claims [COMPLETED]

**Goal**: Every other section of the document that was premised on the retired bracket model or
on an invented capability limit is restated against the corrected model, and `preview` is
documented.

**Tasks**:
- [x] Re-read the file immediately before editing.
- [x] Restate the `### Standard Option Labels` table's "Select all" row: drop the ">20 items"
      premise entirely and state that "Select all {N} items" is a fixed option inside the triage
      gate, available whenever `N > 4`, independent of how large `N` is.
- [x] Correct `## Header Format Guidelines`: the real constraint is a 12-character cap, not
      "1-3 words". Keep Title Case explicitly labeled as a project convention, not a tool limit.
      Re-check the "Header Examples" table's Good/Bad verdicts against the 12-character cap and
      correct any row the cap falsifies.
- [x] Correct `### Label Best Practices`: "Keep under 60 characters" has no basis in the tool
      schema; restate it as a project readability convention derived from the tool's own
      "concise (1-5 words)" hint, and say so in those terms.
- [x] Correct `### Description Best Practices`: "Keep under 100 characters" has no tool-schema
      basis of any kind; restate it as a project convention and say so.
- [x] Add a `## Preview Field` section: `preview` is an optional per-option field rendered
      side-by-side; it is **single-select only** and unavailable in any `multiSelect` question;
      it is a good fit for the triage-gate and narrowing-axis questions the corrected model
      introduces; it is **not** a substitute for `description`, which remains the only
      per-item detail channel inside a `multiSelect` question. Note that the content format
      varies by client build (markdown in a monospace box, or a self-contained HTML fragment),
      so a consumer adopting it must confirm which variant its client expects.
- [x] Update `### Tiered Selection Pattern` so its Tier 1 example is consistent with the
      4-option cap, and add a worked packed-call example showing 2-3 questions in one call with
      distinct question text and chunk-naming headers.
- [x] Update `## Implementation Examples`: the `/fix-it` bullet's "Threshold handling with
      'Select all' for >20 items" describes the retired model — restate it against the triage
      gate, and mark `/fix-it` as a consumer not yet conformant rather than as a reference
      implementation of the corrected model.
- [x] Update the `## Error Handling` table's "Selection timeout" row: the output carries
      `afkTimeoutMs` when the dialog auto-resolved after idle, which is a distinct outcome from
      an operator-driven skip and is handled by the abandonment rule from Phase 1.
- [x] Add one durable sentence stating that this model is defined here and must not be
      re-derived or restated at a consumer. *(completed: this sentence was already added in
      Phase 1's `## Threshold Guidelines` intro paragraph; no further edit needed here)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: prose

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase is expected to touch roughly 50-70 lines across six existing
sections plus one new `## Preview Field` section, and no file other than the two declared below.
Confirm with `git diff --stat` before committing. As in Phase 1, `index-entries.json` is declared
because the edit moves the `line_count`, and is not itself edited here.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/standards/interactive-selection.md agent-system/extensions/core/index-entries.json`
covers this phase's declared set, which `suite_selection_select` maps to
`test-context-reachability.sh`, `test-deploy-orphans.sh`, `test-index-entries-schema.sh`,
`test-install-uninstall-extension.sh`, `test-manifest-scripts-sync.sh` and
`test-roadmap-command-registration.sh` (the markdown path itself maps to no suite).

**Files to modify**:
- `agent-system/extensions/core/context/standards/interactive-selection.md` - Standard Option Labels, header/label/description guidance, Tiered Selection examples, Implementation Examples, Error Handling restated; `## Preview Field` added
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: `line_count` moves again; declared here, regenerated in Phase 4

**Verification**:
- `grep -nE '>20|> 20|under 60 characters|under 100 characters|1-3 words' agent-system/extensions/core/context/standards/interactive-selection.md` returns no match as an unqualified prescription; any surviving occurrence of the 60/100 figures appears only inside an explicit "project convention, not a tool limit" framing.
- `grep -c preview agent-system/extensions/core/context/standards/interactive-selection.md` is greater than 0, and the `## Preview Field` section states the single-select-only restriction.
- `grep -n '12' agent-system/extensions/core/context/standards/interactive-selection.md` shows the header character cap stated.
- No literal `"options"` array in the file carries more than 4 `"label":` entries (re-run the structural scan from `### Measured baselines`, scoped to this one file; expected 0, baseline-unchanged).
- `prose` tier's diff read-through: every changed hunk lies inside markdown prose.

---

### Phase 3: Record the Obligated-Consumer Handoff List [COMPLETED]

**Goal**: The successor renderer record has a durable, measured enumeration of every consumer the
corrected model obliges to change, with severity, the measured evidence, and the scan recipe to
re-derive it.

**Tasks**:
- [x] Create `specs/580_interactive_selection_option_ceiling/records/` if absent, then write
      `consumer-handoff.md` there.
- [x] Record the **confirmed broken, must change** tier: `scripts/tier-selection.sh` (Tier 1's
      uncapped `jq map()` over grouped issues; Tier 3's uncapped per-issue append loop; Tier 2 is
      unaffected, hard-coding 3 fixed options), and `skills/skill-fix-it/SKILL.md` Step 7 (both
      the `<=20` and `>20` TODO-selection branches, plus the QUESTION-tag selection that reuses
      the same pattern by reference).
- [x] Record the **confirmed secondary defect** tier: `skills/skill-spawn/SKILL.md`'s topic
      picker — bare-string `options` (the schema requires `{label, description}` objects) plus an
      uncapped `existing_topics` render.
- [x] Record the consumers this plan ADDS beyond the dispatch's named seven, with their measured
      evidence: `context/workflows/meta-interview.md:86` (5 options — contradicting the research's
      "not broken" sampling), `skills/skill-project-overview/SKILL.md:207` (5) and `:247` (6),
      `commands/fix-it.md:163`, `docs/reference/standards/multi-task-creation-standard.md:137`,
      and `context/patterns/task-review-mode.md:193` (retired ">20 items" prescriptions in
      prose), plus `docs/examples/fix-it-flow-example.md:548` (a worked example that renders the
      retired shape).
- [x] Record the **at risk transitively** tier: `commands/review.md` Section 5.5 (inherits
      `tier-selection.sh`'s fix) and its stated raw-issue-description fallback, whose shape is
      unspecified in the command file and must be audited before it is exercised past 4 issues.
- [x] Record the **re-audit against the corrected text** tier: `commands/todo.md` and
      `commands/task.md`, each found using 2-4 fixed options at every site inspected.
- [x] Record the seven over-4 blocks outside `extensions/core` (in the `cslib`, `founder`,
      `literature`, `memory`, and `sapience` extensions) as out-of-core follow-on scope the
      successor record should triage separately, so they are not silently lost.
- [x] Record the structural scan recipe (count `"label":` entries per literal `"options"` array;
      report blocks exceeding 4) and the measured starting-commit baselines from
      `### Measured baselines` above, so the successor record can re-derive rather than trust
      this list.
- [x] State explicitly that this record is enumeration only and that no consumer was edited by
      this task.

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: prose

**Commit Mode**: per-substep

**Scope Hypothesis**: the handoff record is expected to enumerate 14 obligated or at-risk paths
in `extensions/core` plus 7 out-of-core over-4 blocks, drawn from the plan-time structural scan
recorded in `### Measured baselines`. Confirm the counts by re-running that scan at
implementation time before writing them down; if the scan disagrees with these figures, the scan
wins and the record states the re-measured numbers with the date.

**Tier Justification**: `suite_selection_select` returns `__FULL_SWEEP__` as its entire output
for this phase's only touched path, so no suite covers it; the covering check is sub-case (a)'s
`prose` diff read-through, since the path lies under `specs/**` and is not a report/plan/summary
artifact that `validate-artifact.sh` accepts a type for.

**Files to modify**:
- `specs/580_interactive_selection_option_ceiling/records/consumer-handoff.md` - new: the enumerated obligated-consumer handoff list, its severity tiers, the measured evidence, and the re-derivation recipe

**Verification**:
- The file exists, is non-empty, and names every one of the dispatch's seven known consumers plus the six additions this plan measured.
- Every `extensions/core` path named in the record resolves on disk (`while read -r p; do test -e "$p" || echo "MISSING: $p"; done` over the extracted path list prints nothing).
- The record states the scan recipe and the starting commit its baselines were taken against.
- `prose` tier's diff read-through: the file is prose with no executable surface.

---

### Phase 4: Reconcile the Coupled Index, Redeploy, and Verify [COMPLETED]

**Goal**: `index-entries.json`'s `line_count` matches the rewritten standard, the corrected
standard is live in the deployed tree, and the dispatch's verification bullets are discharged
against the recorded baselines.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/index-entries.json` immediately before editing (a
      sibling task is dispatched this same cycle).
- [x] Regenerate the coupled line count with the sanctioned regenerator:
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write`, then
      confirm the `standards/interactive-selection.md` entry's `line_count` equals
      `wc -l` of the rewritten file. Stage only this one entry's hunk.
- [x] Redeploy: `bash .claude/scripts/deploy-headless.sh /home/benjamin/.config/nvim`. Treat
      exit 3 as "the tree WAS modified but inline fast-gate verification reported failures" and
      investigate before proceeding; do not read exit 3 as a clean deploy.
- [x] Confirm the deployed copy carries the corrected model:
      `diff agent-system/extensions/core/context/standards/interactive-selection.md .claude/context/standards/interactive-selection.md`
      reports no difference.
- [x] Discharge the dispatch's verification bullet 1 against the recorded baseline (below).
- [x] Discharge the dispatch's verification bullet 2: confirm the corrected model is stated in
      `interactive-selection.md` and is not restated at a consumer, by confirming no consumer
      file changed in this task (below). *(deviation: altered — the plan's literal
      `git diff --name-only 6863bdee2..HEAD -- agent-system/` now also lists concurrent sibling
      tasks' commits on this shared branch tip (confirmed: task 479's declared `file_scope`
      accounts for `commands/task.md` and `context/workflows/meta-interview.md` among the extra
      paths; the remainder are other concurrent batch tasks). Discharged instead via this task's
      own commit provenance — `git show --name-only` over each of this task's own phase commits
      (54684f963, f9aed45aa, 907520232) plus the pending Phase 4 hunk — which lists exactly
      `context/standards/interactive-selection.md` and `index-entries.json` and nothing else,
      preserving the bullet's provenance-not-pattern independence property under concurrent
      dispatch)*
- [x] Run this phase's own in-dispatch scoped check and record the deferral of the complete gate
      set to the orchestration close.

**Timing**: 0.5 hours

**Depends on**: 2, 3

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase expects to change exactly one `line_count` value in
`index-entries.json` (from the starting-commit value of 272 to whatever the rewritten file
measures) and to regenerate the deployed tree. Confirm with `git diff -- agent-system/extensions/core/index-entries.json`
before committing: a diff touching any entry other than `standards/interactive-selection.md` is a
sibling's in-flight edit or an unintended regenerator side effect, and must be investigated
rather than committed.

**Files to modify**:
- `agent-system/extensions/core/index-entries.json` - the `standards/interactive-selection.md` entry's `line_count` reconciled to the rewritten file
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`, an implicit scope claim over the entire deployed tree that no real declared path expresses

**Verification**:
- `bash agent-system/extensions/core/scripts/check-extension-docs.sh` reports no Rule R finding for `standards/interactive-selection.md`.
- `diff` between the source-store standard and `.claude/context/standards/interactive-selection.md` is empty, and `deploy-headless.sh` exited 0 (exit status checked directly, never inferred from captured output).
- **Dispatch verification bullet 1, baseline-relative** (the gate's scope — every document that cites the standard — exceeds this task's edit scope of one file, and it is not green at the starting commit): the structural scan over `agent-system/extensions` is **baseline-unchanged at 10** over-4-option blocks tree-wide and **3** in `extensions/core`, and `interactive-selection.md` itself is **baseline-unchanged at 0**. Any increase in either figure is a NEW finding and fails this criterion. The absolute form of this bullet is deliberately not asserted: the ten standing blocks live in consumer files the dispatch's own Required Outcome 5 forbids this task from editing, and they are carried instead as the Phase 3 handoff record's enumeration.
- **Dispatch verification bullet 2, by provenance rather than by pattern** (deliberately independent of the pattern family Phase 3's enumeration was produced with, per `plan-format.md`'s verification-sweep-independence rule): `git diff --name-only 6863bdee2..HEAD -- agent-system/` lists exactly `agent-system/extensions/core/context/standards/interactive-selection.md` and `agent-system/extensions/core/index-entries.json` and nothing else — proving no consumer was edited and therefore that the model is stated once, in the standard, with no consumer-side re-derivation introduced.
- **In-dispatch obligation for this `full` phase**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/standards/interactive-selection.md agent-system/extensions/core/index-entries.json` over this task's own touched paths, reported green. The complete gate set is **deferred to the orchestration close** (`context/contracts/batch-gate-stage.md`'s once-per-invocation batch gate stage) rather than independently invoked here — this dispatch runs under `orchestrator_mode: true`.

## Testing & Validation

- [x] `grep -nE '1-10|11-20|21-50|51-100|>100|Hard limit' agent-system/extensions/core/context/standards/interactive-selection.md` returns no match.
- [x] The structural scan (count `"label":` entries per literal `"options"` array) reports 0 over-4 blocks in `interactive-selection.md` and is baseline-unchanged at 10 tree-wide / 3 in core.
- [x] `check-extension-docs.sh` reports no Rule R `line_count` finding for the edited file.
- [x] The deployed copy and the source-store copy are byte-identical after redeploy.
- [x] `bash agent-system/extensions/core/scripts/verify-touched.sh` over this task's two source-store paths reports green.
- [x] `git diff --name-only 6863bdee2..HEAD -- agent-system/` lists only this task's two declared source-store paths. *(deviation: altered — discharged via per-commit provenance instead, since concurrent sibling tasks' commits now also appear in the raw diff; see Phase 4 checklist annotation)*
- [x] The handoff record exists and every `extensions/core` path it names resolves on disk.

## Artifacts & Outputs

- `agent-system/extensions/core/context/standards/interactive-selection.md` — the corrected standard (the task's primary deliverable).
- `agent-system/extensions/core/index-entries.json` — reconciled `line_count` for the above.
- `specs/580_interactive_selection_option_ceiling/records/consumer-handoff.md` — the obligated-consumer handoff list for the successor renderer record.
- `.claude/context/standards/interactive-selection.md` — the redeployed copy (a regenerated deploy artifact, not a tracked deliverable).
- `specs/580_interactive_selection_option_ceiling/summaries/01_interactive-selection-ceiling-summary.md` — written at implementation close.

## Rollback/Contingency

Every phase commits per green sub-step, so reverting is a per-commit `git revert` of this task's
own commits — the cheapest and preferred route, and the only one needed for a phase that has
already committed cleanly.

If a rollback of uncommitted work is genuinely required mid-phase (not as a precaution), take a
snapshot first per `context/contracts/recovery.md`'s rollback rung, which names the exact
invocation shape including its out-of-scope override flag for a deliberate whole-tree case, then
retry the destructive command. Do not emit a bare reverting snapshot as a routine start-of-phase
checkpoint; an ordinary defensive checkpoint before risky work uses the non-reverting form.

Contingency specific to this task: the deployed tree is a disposable artifact, so a bad redeploy
is repaired by re-running `deploy-headless.sh` after the source store is correct, never by
hand-editing `.claude/**`. If `generate-context-line-counts.sh --write` rewrites entries beyond
`standards/interactive-selection.md`, discard the unrelated hunks rather than committing them —
they are either a sibling's in-flight edit or a pre-existing drift this task does not own.
