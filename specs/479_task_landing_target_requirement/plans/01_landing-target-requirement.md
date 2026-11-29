# Implementation Plan: Task #479

- **Task**: 479 - Require every task to name a landing target: a creation-time gate on
  report-only task descriptions, and a research-phase completion contract naming where findings
  land
- **Status**: [IMPLEMENTING]
- **Effort**: 6.5 hours
- **Dependencies**: 360 (`validate_carried_unverified_names_a_source`) and 438
  (`dependency_edge_rationale_semantic_check`) — both confirmed terminal (`completed`); neither
  blocks this round. The declared edge exists so the two serialize on
  `context/formats/report-format.md`, not as a content dependency.
- **Research Inputs**: `specs/479_task_landing_target_requirement/reports/01_landing-target-requirement.md`
- **Artifacts**: plans/01_landing-target-requirement.md (this file)
- **Standards**:
  - `.claude/context/formats/plan-format.md`
  - `.claude/context/standards/status-markers.md`
  - `.claude/rules/artifact-formats.md`
  - `.claude/rules/state-management.md`
  - `.claude/rules/source-store-deploy-boundary.md`
  - `.claude/rules/no-task-references-in-deliverables.md`
  - `.claude/rules/no-record-versioning-in-deliverables.md`
- **Type**: meta
- **Lean Intent**: false

## Overview

This task adds one concept — a **landing target** — and wires it into the two places a task's
destination can be declared: at creation (a gate on report-only descriptions) and at research
close (a contract naming where the findings will land). The concept is defined exactly once, in a
new source-store file `context/standards/task-creation-standard.md`; every other touched file
points at that definition by path and section name rather than restating it. Five linear phases:
author the definition, wire the two creation surfaces, wire the two halves of the research-close
contract, add the declared-abandonment escape hatch to state and archival, then redeploy and
close. All edits land under `agent-system/extensions/core/**` (the resolved source store), never
under a deployed `.claude/**` tree.

### Research Integration

The research report's findings are adopted with two scope consequences and one correction:

- **Scope widening, adopted**: `context/contracts/phase-closure.md` (declared scope) contains no
  return-metadata field machinery — its 227 lines are single-dispatch phase-opening sequencing
  only. The `landing_target` field specification therefore lands in
  `context/formats/return-metadata-file.md`, following that file's own
  `### fieldname (optional)` convention (Type / Include if / field table / Consumer).
  `phase-closure.md` carries a short cross-reference only. The dispatch file authorizes the
  planner to widen with cause; this is the cause.
- **Scope widening, adopted**: the declared-abandonment escape hatch needs a schema home
  (`context/schemas/state-schema.json`), a writer-side acknowledgement
  (`scripts/validate-state.sh`'s `KNOWN_ENTRY_FIELDS`, which a live drift test pins against the
  schema — see Phase 4), an abandon-path mention (`context/patterns/task-abandon-mode.md`) and an
  archival behaviour (`commands/todo.md`).
- **Correction, carried into the deliverable's own prose**: the "`specs/archive/` is gitignored"
  premise does not hold in this repository (re-measured below). The standard states the archival
  risk as repository-conditional, and the same correction is applied to the identically-worded
  claim already sitting in `context/patterns/task-abandon-mode.md`.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` and no `roadmap_flag` in this dispatch's delegation context; `specs/ROADMAP.md`
was not consulted and is not touched.

## Premise Re-Validation (Carried-Figure Discipline)

Each line the dispatch file extracted as a trigger-class shape, checked against live state at
this dispatch's start. Starting commit: `c1bcb358a783e7cf75e646d3f327b1471bf44f9a`.

| # | Carried claim | Re-derived result |
|---|---------------|-------------------|
| 1 | Source store is the edit target; `.claude/` "currently reports STALE" | **Half confirmed, half overturned (ground, not outcome).** `.extensions.core.source_dir` in `.claude-extensions.json` resolves to `/home/benjamin/.config/nvim/agent-system/extensions/core` — in-repo, so every scoped path is an ordinary repo-relative path and the edit-target half stands unchanged. The STALE half is **false at this dispatch's start**: `bash .claude/scripts/check-deploy-freshness.sh` exits 0. The re-derive-every-citation discipline is kept anyway (every line number and quoted clause below was read from the source store, not from `.claude/`), because freshness at plan time does not survive this task's own edits. |
| 2 | A research-only task "cannot reach [COMPLETED]" | **Overstated as an absolute.** `rules/state-management.md`'s permissive model admits any non-terminal status -> any command, so nothing mechanically bars the transition. The motivating record itself (`cross_task_traceability_and_changelog_verdict`) reached `completed` from a verdict-first description on 2026-11-18 by discovering a destination in its plan/implement phases. What is actually missing is a *declared* destination, which is exactly what this task supplies — the problem statement's force survives; its "cannot" does not. The standard's prose must not assert the absolute. |
| 3 | `specs/evidence/` is "tracked and CI-guarded, unlike `specs/archive/`" | **False for this repository, on both halves.** `specs/archive/` is tracked here: `.gitignore` carries no rule excluding it (`git check-ignore -v specs/archive/state.json` reports not-ignored) and `git ls-files specs/archive/ \| wc -l` reports 7372 tracked files. `specs/evidence/` does not exist in this repository and no CI guard references it. The admissible kind survives — a tracked, guarded probe location is safe *by construction* in a consumer repository that does gitignore its archive — but the standard must state the contrast repository-conditionally, never as a framework universal. |
| 4 | A located obstruction is "itself a complete outcome, not a failure and not a stranding" | **Not a claim about live state; confirmed as new vocabulary.** A case-insensitive grep for "located obstruction" across `agent-system/extensions/core/**` returns zero hits, so Phase 3 is introducing the term, not reusing one. Its "complete outcome" status is a design instruction this plan implements (modelled on `needs_research`, already a complete non-failure outcome in the same status vocabulary). |

## Goals & Non-Goals

**Goals**:

- Define "landing target" exactly once, in `context/standards/task-creation-standard.md`, with
  its four admissible kinds and the explicit statement that a report is not one.
- Gate task creation on a declared destination at both creation surfaces (`/task` Create Task
  Mode, `/meta`'s interview), with a refusal that carries a concrete suggested target inferred
  from the description's own subject matter — never a free-text box.
- Record the one escape hatch (declared abandonment on completion) on the task itself, in
  `state.json`, with a stated archival behaviour.
- Require a research dispatch to carry the landing target in both its report metadata and its
  return metadata, and specify the located-obstruction outcome as complete.
- Rule explicitly, in writing, on `cross_task_traceability_and_changelog_verdict` against the new
  gate.
- Leave every touched file free of task-number references and record-versioning language, and
  leave the deploy fresh.

**Non-Goals**:

- Any retrospective scan of the existing backlog for already-stranded research tasks. That is
  `stranded_research_task_detector`'s work, which consumes the field this task defines; building
  it here would duplicate that record.
- Retrofitting a `landing_target` onto already-`researched` or `planned` tasks in the live
  backlog.
- Mechanical enforcement of the two research-close halves in `scripts/validate-artifact.sh` or
  `scripts/validate-return-meta.sh` (see Reasoned Exclusions).
- Creating `specs/evidence/`, or a CI guard for it, in this repository.
- Any edit to a deployed `.claude/**` path.

## Decisions

- **D1 — The definition's home and the pointer discipline.** `landing target`, its four
  admissible kinds, the report non-example, the creation-time gate contract, the escape hatch and
  the located-obstruction shape are all stated once in
  `context/standards/task-creation-standard.md`. Every other touched file carries a pointer
  naming that file and the section, never a restatement. This follows the single-definition
  discipline `report-format.md`'s own placement record already states for Carried-Figure
  Discipline (a standalone second contract document, and dual statement in two format files, were
  both considered and rejected there).
- **D2 — The cross-surface mechanism is the existing numbered-component precedent.**
  `docs/reference/standards/multi-task-creation-standard.md` already defines Components 0, 4a and
  4b exactly once and has both `/task` and `/meta` reference them by name and path. The
  landing-target gate is the structurally identical problem — one rule, two creation surfaces —
  and reuses that shape rather than inventing a new one. The gate itself is prose executed by an
  agent, exactly as Component 4b's Backlog Reconciliation is; that precedent is why no script is
  added for it.
- **D3 — Ruling on `cross_task_traceability_and_changelog_verdict`, as this task's acceptance
  criteria require.** The new definition **admits** that record's realized outcome. Its work
  landed a named decision-citation convention as prose in
  `context/formats/report-format.md` (`## Cross-Record Decision Citation` and
  `## Amending a Prior Verdict: Ground Overturned vs. Outcome Overturned`, both verified present
  at lines 340 and 307 of the source-store file), with pointer bullets in `summary-format.md`
  (line 71) and `plan-format.md` (lines 77 and 1373). That is a **document or manual section** —
  admissible kind 3. The record is terminal (`completed`, archived 2026-11-18T17:37:22Z) with two
  artifacts recorded; it never rested stranded at `[RESEARCHED]`, and it used an admissible kind
  in practice before the kind had a name. **No corrective action is owed on it**, and it needs
  neither a retrofitted landing target nor the declared-abandonment mark. Separately and
  forward-looking: that record's *description*, read in isolation at creation time, is exactly
  the shape the new gate catches — so the standard cites it as a worked example of a description
  that would trip the gate yet whose eventual work still landed in an admissible kind,
  demonstrating that the inference-and-propose guardrail would have produced the right proposal
  rather than blocking a run that turned out fine. The citation uses the durable form
  `report-format.md`'s own `## Cross-Record Decision Citation` section mandates
  (`{project_name}'s {artifact-type} {NN}, Decision {N}`), never a numeric id.
- **D4 — `specs/evidence/` is a narrow member, not a default, and the archive contrast is
  repository-conditional.** The standard states why one `specs/`-rooted path is admissible and
  the sibling archival path is not — tracked-and-guarded by the consumer repository's own
  construction — and states the archival-loss risk as a property of a repository whose
  `.gitignore` excludes `specs/archive/`, never as this framework's behaviour. Premise
  re-validation row 3 is why. The same correction is applied to the identically-worded sentence
  already in `context/patterns/task-abandon-mode.md`.
- **D5 — The escape hatch's shape imitates `[HOLD]`'s paired fields.** A bare boolean would
  record intent with no reason. `declared_abandon_on_completion` (boolean) pairs with
  `declared_abandon_reason` (string, required when the boolean is true), the same
  boolean-plus-reason shape `hold_reason`/`held_at`/`prior_status` already establish on the same
  object. `definitions.projectEntry` carries `additionalProperties: false` and 32 properties
  today (re-derived; the research report's "29" is superseded by this measurement), so the schema
  edit is mandatory, not optional, for the field to be writable at all.
- **D6 — Archival behaviour, non-blocking.** When the mark is present, archival proceeds
  silently: the no-durable-output case was declared, not discovered. When a task reaches archival
  with neither the mark nor any recorded landing target, `/todo` emits a **named, non-blocking**
  warning naming what is being discarded. Non-blocking by design: a gate whose first act is to
  refuse an operator's archival run is a gate that gets switched off, and the periodic detection
  pass belongs to `stranded_research_task_detector`, which this warning feeds rather than
  duplicates.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Adding two `projectEntry` properties without the matching `KNOWN_ENTRY_FIELDS` entries lands `test-validate-state.sh` red — it pins the schema's property key set against that array as sorted sets (line 1964) | H | H | Phase 4 declares `scripts/validate-state.sh` in its own `Files to modify` and edits both in the same phase; the phase's verification names that suite by basename |
| A new `context/**` file with no `index-entries.json` row trips `check-extension-docs.sh` Rule S (deployed context file with no index entry), a hard FAIL under the default `INDEX_TRUTH_GATE_MODE=hard` | H | H | Phase 1 writes the row in the same phase as the file, with `line_count` reconciled before the phase closes |
| Any edit to an indexed `context/**` file drifts its `line_count` and trips Rule R (same hard gate) | H | H | Every phase that edits an indexed context file declares `index-entries.json` and runs `generate-context-line-counts.sh --write` then `--check` before closing; the baseline is green today (612/612 exact) so the criterion is absolute, not baseline-relative |
| The gate degenerates into a free-text box nobody reads | H | M | The standard specifies three admissible resolutions and no fourth silent path: a named target, an inferred-and-operator-confirmed target, or the declared-abandonment mark. The refusal carries a proposal derived from the description's own subject matter; an accept-any-non-empty-string reading is named and forbidden in the prose |
| The gate blocks legitimate exploratory or triage task creation (`/fix-it`-discovered findings with a genuinely unknown destination) | M | M | The escape hatch exists for exactly that case, and `/fix-it`'s own non-interactive escape valve (already present at `/task` Step 5.5) is honoured by the new step rather than bypassed |
| The gate is wired into two of five creation surfaces, leaving `/review`, `/fix-it` and `/spawn` silently non-conforming | M | H | Phase 2 records per-surface status explicitly in `multi-task-creation-standard.md`'s compliance table, including the not-yet-wired surfaces — visible, not silent |
| The redeploy at Phase 5 reports a drift the earlier phases did not predict | M | L | Phase 5 runs the redeploy under the bounded-wait idiom and re-runs the freshness check; drift is diagnosed against the per-phase criteria already recorded rather than by re-measuring from scratch |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 1 |
| 4 | 4 | 1 |
| 5 | 5 | 2, 3, 4 |

The chain is deliberately linear through `index-entries.json`: phases 2, 3 and 4 each edit at
least one indexed `context/**` file and must therefore each reconcile that one shared bookkeeping
file, so they cannot be run concurrently against one tree despite being logically independent of
each other. Each depends on Phase 1 because each writes a pointer at the definition Phase 1
creates.

---

### Phase 1: Author the landing-target definition [COMPLETED]

**Goal**: One new source-store standard that states the concept once, so every later pointer has
something to point at.

**Tasks**:

- [x] Create `agent-system/extensions/core/context/standards/task-creation-standard.md`,
      structured like its nearest sibling `context/standards/task-management.md` (Purpose / Core
      Principles / per-standard sections). Read that sibling first and match its register.
      *(completed)*
- [x] State the definition once: a landing target is a durable artifact OUTSIDE `specs/` that a
      task's findings will end up in. Enumerate the four admissible kinds: (1) a library module
      (source that ships); (2) a theorem-index or ledger row in a maintained index — cite the
      live examples `SORRY_REGISTRY.md` and `TACTIC_REGISTRY.md` (both already named in
      `commands/task.md`'s Command Integration section) and `index-entries.json`; (3) a document
      or manual section; (4) a tracked probe under `specs/evidence/`.
      *(deviation: altered — `commands/task.md` has no "Command Integration" section; the
      registries are actually named in `context/standards/task-management.md`'s own Command
      Integration section (line 92), and the new standard cites that location instead)*
- [x] State the non-example explicitly: a report under `specs/{NNN}_{SLUG}/reports/` is NOT a
      landing target — the report is the vehicle, the landing target is the destination.
      *(completed)*
- [x] State kind 4's narrowness per D4: it qualifies only because the location is tracked and
      guarded by the consumer repository's own construction, and the archival-loss risk it hedges
      against is a property of a repository whose `.gitignore` excludes `specs/archive/` — never
      asserted as this framework's universal behaviour. Do not write the absolute "a research
      task cannot reach `[COMPLETED]`" (premise row 2); write that it has no *declared*
      destination. *(completed)*
- [x] State the creation-time gate contract: refuse or re-prompt a description whose only
      declared deliverable is a report, a verdict, an investigation or a recommendation; the
      refusal carries a concrete suggested target inferred from the description's own file scope
      or subject matter; exactly three admissible resolutions (named target,
      inferred-and-confirmed target, declared-abandonment mark) and explicitly no fourth silent
      path; an accept-any-non-empty-string reading is named and forbidden. *(completed)*
- [x] State the escape hatch: `declared_abandon_on_completion` + `declared_abandon_reason` on the
      task's own `state.json` entry (D5), pointing at `context/schemas/state-schema.json` for the
      field shape rather than restating it, and at `commands/todo.md` for the archival behaviour.
      *(completed)*
- [x] State the located-obstruction outcome's required content: what was sought, which candidate
      destinations were examined and why each was rejected, what would resolve the obstruction,
      and who or what would resolve it — enough that the record rests honestly rather than merely
      rests. *(completed)*
- [x] Write the worked-example ruling per D3, citing the record in the durable
      `{project_name}'s {artifact-type} {NN}, Decision {N}` form that
      `report-format.md`'s `## Cross-Record Decision Citation` section mandates. No numeric task
      id, no "task N" phrasing, no record-versioning language anywhere in the file.
      *(completed: cites cross_task_traceability_and_changelog_verdict's report 01, Decision 5)*
- [x] Add the `index-entries.json` row for the new file: `path` `standards/task-creation-standard.md`,
      `domain` `core`, `subdomain` `standards`, a one-line `summary`, `line_count`, `keywords`,
      `topics`, and a **non-empty** `load_when` naming `/task` and `/meta` under `commands` (a
      non-empty `load_when` is what makes the file index-reachable; the entry schema requires
      `path`/`domain`/`summary`/`line_count` and forbids any key outside the eleven allowed,
      with `additionalProperties: false`). *(completed)*
- [x] Reconcile `line_count`: `bash .claude/scripts/generate-context-line-counts.sh --write`,
      then `--check`. *(completed: 613/613 exact, 0 mismatch)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/context/standards/task-creation-standard.md agent-system/extensions/core/index-entries.json` covers this phase — measured over the whole set it selects `test-context-reachability.sh`, `test-deploy-orphans.sh`, `test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`, `test-manifest-scripts-sync.sh` and `test-roadmap-command-registration.sh`, the suites that read the bookkeeping row this phase adds.

**Scope Hypothesis**: the new file is expected to need no change to `manifest.json` — `provides.context` lists the `standards` directory wholesale, not per-file, so a new file under it is copied without a manifest edit. Confirm by re-reading `jq -r '.provides.context' agent-system/extensions/core/manifest.json` before closing the phase; if `standards` is absent from that list, add the manifest edit to this phase rather than deferring it.

**Files to modify**:

- `agent-system/extensions/core/context/standards/task-creation-standard.md` - new file; the
  single definition site
- `agent-system/extensions/core/index-entries.json` - new entry for that file, with reconciled
  `line_count`

**Verification**:

- The file exists, is non-empty, and contains the definition, the four kinds, the report
  non-example, the gate contract, the escape-hatch pointer, the located-obstruction content list
  and the D3 ruling.
- `bash .claude/scripts/generate-context-line-counts.sh --check` exits 0 (baseline at the
  starting commit: 612 entries, 612 exact, 0 mismatch — an absolute criterion, measured green).
- `bash .claude/scripts/check-record-versioning.sh --quiet agent-system/extensions/core/context/standards/task-creation-standard.md`
  reports 0 BLOCKING (new file; both baselines for the two paths this phase touches are 0
  BLOCKING / 0 ADVISORY).
- `bash .claude/scripts/verify-touched.sh` over this phase's two paths reports green.

---

### Phase 2: Wire the creation-time gate into both creation surfaces [COMPLETED]

**Goal**: Both task-creation surfaces run the gate before anything is written, from one shared
definition, with the result visible to the operator.

**Tasks**:

- [x] In `commands/task.md`, add a new numbered step **5.6 (Landing Target Declaration)** between
      Step 5.5 (Backlog Reconciliation Check, Component 4b) and Step 6 (the `state-write.sh`
      call) — the last point before anything is persisted. Reference
      `.claude/context/standards/task-creation-standard.md` by path and section name for the
      definition, the four kinds and the refusal shape; restate none of it. *(completed)*
- [x] Give Step 5.6 the same non-interactive escape valve shape Step 5.5 already carries, so a
      programmatic caller (`/fix-it`) that has resolved the declaration upstream is not
      re-prompted. *(completed)*
- [x] Extend Step 6's `state-write.sh` jq filter so the declared-abandonment path writes
      `declared_abandon_on_completion` and `declared_abandon_reason`, following that filter's
      existing `topic` pattern (set, then `del` when absent) so a task that did not take the
      escape hatch carries neither key. *(completed)*
- [x] In `context/workflows/meta-interview.md`, add **Interview Stage 4.7: LandingTargetDeclaration**
      between Stage 4.6 (`BacklogReconciliation`) and Stage 5 (`ReviewAndConfirm`), mirroring how
      4.6 itself was inserted: run over the finalized `task_list[]`, capture a per-task rendered
      cell, and add no second interactive gate of its own. *(completed)*
- [x] Add a **Landing Target** column to Stage 5's confirmation table and its legend, so the
      declaration (or the declared-abandonment mark) is in the summary the user actually
      confirms. Carry Stage 4.6's never-silent posture: a declaration the interview inferred
      rather than the user stated is rendered as inferred. *(completed)*
- [x] In `docs/reference/standards/multi-task-creation-standard.md`, add the gate's per-surface
      status to the `## Current Compliance Status` table and its trailing notes, recording
      `/meta` and `/task` Create Task Mode as wired and `/review`, `/fix-it`, `/task --review`
      and `/spawn` as not yet wired. Point at the standard for the rule; do not restate the four
      kinds here. *(completed)*
- [x] Reconcile `line_count` for `meta-interview.md`:
      `bash .claude/scripts/generate-context-line-counts.sh --write`, then `--check`.
      *(completed: 613/613 exact, 0 mismatch)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-touched.sh` over this phase's four paths covers it — measured, that set selects `test-askuserquestion-rehome.sh`, `test-context-reachability.sh`, `test-deploy-orphans.sh`, `test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`, `test-lint-postflight-boundary.sh`, `test-manage-topics-create-order.sh`, `test-manifest-scripts-sync.sh`, `test-roadmap-command-registration.sh` and `test-task-type-detect.sh`.

**Scope Hypothesis**: `commands/task.md` is expected to need **no** `index-entries.json` row — index entries are `context/`-relative only, and `commands/**` carries none. Confirm with `jq -r '[.entries[] | select(.path | test("task"))] | map(.path)' agent-system/extensions/core/index-entries.json` before closing; if a `commands/`-rooted row exists, reconcile it in this phase rather than deferring.

**Files to modify**:

- `agent-system/extensions/core/commands/task.md` - new Step 5.6; Step 6 jq filter extended for
  the escape-hatch fields
- `agent-system/extensions/core/context/workflows/meta-interview.md` - new Interview Stage 4.7;
  Stage 5 table column and legend
- `agent-system/extensions/core/docs/reference/standards/multi-task-creation-standard.md` -
  per-surface compliance status for the new gate
- `agent-system/extensions/core/index-entries.json` - reconciled `line_count` for
  `workflows/meta-interview.md`

**Verification**:

- Step 5.6 exists in `commands/task.md`, sits between 5.5 and 6, and references the standard by
  path rather than restating the definition (grep the step for the four kinds; they must not
  appear).
- Stage 4.7 exists in `meta-interview.md` and the Stage 5 table carries the new column.
- `bash .claude/scripts/generate-context-line-counts.sh --check` exits 0.
- `bash .claude/scripts/check-record-versioning.sh --quiet <path>` for each of the four paths
  reports 0 BLOCKING and no advisory count above its baseline (measured at the starting commit:
  `commands/task.md` 0/0, `context/workflows/meta-interview.md` 0/0,
  `docs/reference/standards/multi-task-creation-standard.md` 0/0, `index-entries.json` 0/0).
- `bash .claude/scripts/verify-touched.sh` over this phase's four paths reports green.

---

### Phase 3: Wire the research-phase completion contract [COMPLETED]

**Goal**: A research dispatch's report and its return metadata both carry the landing target, and
the located-obstruction outcome is specified as complete.

**Tasks**:

- [x] In `context/formats/report-format.md`, add `- **Landing Target**:` to the existing
      `## Metadata (required)` list as a ninth sibling of Task/Started/Completed/Effort/
      Dependencies/Sources-Inputs/Artifacts/Standards. Do **not** add a new `##` heading: the
      five required headings are a closed, mechanically matched set (`validate-artifact.sh`'s
      `REPORT_SECTIONS`, exact-text any-depth-prefix match) and a sixth risks the near-miss class
      that file already documents. State the field's admissible values by pointing at
      `context/standards/task-creation-standard.md`, and state that a located obstruction is
      recorded in this field rather than left blank. *(completed)*
- [x] Note in the same place that the field is a prose requirement of this standard, not a
      `validate-artifact.sh` check — the same enforcement-level sentence
      `## Cross-Record Decision Citation` already carries for itself, so a reader cannot mistake
      it for a mechanically gated field. *(completed)*
- [x] In `context/formats/return-metadata-file.md`, add a `### landing_target (optional)` section
      following that file's own per-field convention exactly (Type / Include if / field table /
      Consumer): type object at the top level, a sibling of `proposed_file_scope`; include if
      `status` is `researched`; fields `resolved` (boolean), `kind` (one of the four admissible
      kinds, or `null`), `target` (string path or description, or `null`), and `obstruction`
      (object, required when `resolved` is `false`) carrying the located obstruction's content
      per Phase 1's list. Name the planner as the consumer that plans toward the target, and name
      `stranded_research_task_detector` as the retrospective consumer, by its durable slug.
      *(completed)*
- [x] Add the field to that file's `## Schema` JSON block and to its `### Research Success`
      example, so the shape appears where a writing agent actually looks. *(completed)*
- [x] State that a located obstruction is a **complete** research outcome: `status` stays
      `researched`, never `partial`, `blocked` or `failed` — explicitly analogous to
      `needs_research`, already a complete non-failure planner outcome in the same vocabulary.
      *(completed)*
- [x] In `context/contracts/phase-closure.md`, add a short cross-reference under or beside
      `## Why [PARTIAL] is costly` tying a research dispatch's terminus to
      `task-creation-standard.md`'s definition and `return-metadata-file.md`'s field spec. A
      pointer of a few lines, never a restatement — that file owns phase-opening sequencing, not
      field schemas. *(completed)*
- [x] Reconcile `line_count` for all three indexed files:
      `bash .claude/scripts/generate-context-line-counts.sh --write`, then `--check`.
      *(completed: 613/613 exact, 0 mismatch)*

**Timing**: 1.25 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-touched.sh` over this phase's four paths covers it — measured, the set maps entirely to real suites with no unmapped path: `test-context-reachability.sh`, `test-deploy-orphans.sh`, `test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`, `test-lint-agent-contracts.sh`, `test-manifest-scripts-sync.sh`, `test-orchestrate-build-dispatch.sh`, `test-roadmap-command-registration.sh` and `test-validate-return-meta.sh`.

**Scope Hypothesis**: `scripts/validate-return-meta.sh` is expected to need **no** edit — it enforces no allowed-top-level-key list, so an added optional field is inert to it. Confirm by grepping that script for an allowed/known-field array before closing the phase; if one exists, add the field there in this phase rather than leaving the validator to reject a conforming file.

**Files to modify**:

- `agent-system/extensions/core/context/formats/report-format.md` - `- **Landing Target**:` added
  to the required-metadata list, with its enforcement level stated
- `agent-system/extensions/core/context/formats/return-metadata-file.md` -
  `### landing_target (optional)` section, plus the `## Schema` block and `### Research Success`
  example
- `agent-system/extensions/core/context/contracts/phase-closure.md` - short cross-reference to
  the definition and the field spec
- `agent-system/extensions/core/index-entries.json` - reconciled `line_count` for the three
  context files above

**Verification**:

- `grep -n 'Landing Target' agent-system/extensions/core/context/formats/report-format.md`
  reports the field inside the `## Metadata (required)` list, and
  `grep -cE '^##+ (Executive Summary|Context & Scope|Findings|Decisions|Recommendations)$'`
  against that file is unchanged (no heading was added or renamed).
- `grep -n 'landing_target' agent-system/extensions/core/context/formats/return-metadata-file.md`
  reports the field section, the schema block and the Research Success example.
- `bash .claude/scripts/generate-context-line-counts.sh --check` exits 0.
- `bash .claude/scripts/check-record-versioning.sh --quiet <path>` for each path reports 0
  BLOCKING and no advisory count above its baseline (measured at the starting commit:
  `report-format.md` 0/1, `return-metadata-file.md` 0/1, `phase-closure.md` 0/1,
  `index-entries.json` 0/0).
- `bash .claude/scripts/verify-touched.sh` over this phase's four paths reports green.

---

### Phase 4: Record the declared-abandonment mark and its archival behaviour [COMPLETED]

**Goal**: The one escape hatch exists as a real, schema-modelled field on the task, and archival
says what it is discarding when neither the mark nor a landing target was ever recorded.

**Tasks**:

- [x] In `context/schemas/state-schema.json`, add `declared_abandon_on_completion` (boolean) and
      `declared_abandon_reason` (string) to `definitions.projectEntry.properties`, each with a
      description in the same register as `hold_reason`/`held_at`/`prior_status` (required when
      the boolean is true; schema-optional here since only declared entries carry them). The
      object is `additionalProperties: false`, so this edit is what makes the field writable at
      all. *(completed: 32 -> 34 properties)*
- [x] In the same phase, add both field names to `scripts/validate-state.sh`'s
      `KNOWN_ENTRY_FIELDS` array. `test-validate-state.sh` pins the schema's property key set
      against that array as sorted sets, so the two must move together or that suite lands red.
      *(completed: drift test passes, 103/103)*
- [x] In `context/patterns/task-abandon-mode.md`, correct the "`specs/archive/` is gitignored"
      sentence per D4 to the repository-conditional form, and add a pointer to
      `task-creation-standard.md`'s escape-hatch section so a reader of Abandon Mode finds the
      declared-intent path. *(completed)*
- [x] In `commands/todo.md`, collect a per-task landing-target disposition in Step 3 (Prepare
      Archive List), alongside the existing `deferred_expanded_detail[]` collection it already
      models, and render it in Step 4's dry-run output and Step 7's output. A task carrying the
      mark archives silently; a task carrying neither the mark nor any recorded landing target
      produces a named, **non-blocking** warning naming what is being discarded. Archival is
      never refused on this basis (D6). *(completed)*
- [x] Reconcile `line_count` for the two indexed files
      (`patterns/task-abandon-mode.md`, `schemas/state-schema.json`):
      `bash .claude/scripts/generate-context-line-counts.sh --write`, then `--check`.
      *(completed: 613/613 exact, 0 mismatch)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-touched.sh` over this phase's five paths covers it — measured, that set selects `test-assess-repo-health.sh`, `test-context-reachability.sh`, `test-deploy-baseline-lib.sh`, `test-deploy-orphans.sh`, `test-index-entries-schema.sh`, `test-init-specs.sh`, `test-install-uninstall-extension.sh`, `test-lint-roadmap-batch-proposals.sh`, `test-manifest-scripts-sync.sh`, `test-migrate-roadmap-next-to-state.sh`, `test-migrate-roadmap-to-milestones.sh`, `test-orchestrate-suggest-next-batch.sh`, `test-roadmap-command-registration.sh`, `test-specs-artifact-corpus.sh`, `test-status-vocabulary.sh`, `test-todo-archived-projects-scan.sh`, `test-todo-move-pair-staging.sh`, `test-update-task-status.sh` and `test-validate-state.sh` — including the one suite that pins the schema/`KNOWN_ENTRY_FIELDS` equality this phase moves.

**Scope Hypothesis**: `definitions.projectEntry.properties` carries 32 keys at the starting commit (re-derived with `jq`; the research report's "29" is superseded), so this phase takes it to 34 and `KNOWN_ENTRY_FIELDS` from 32 to 34 entries. Confirm both counts with `jq -r '.definitions.projectEntry.properties | length'` and a count of the array's words before closing; a different starting number means the drift test's two sides were already unequal and that must be diagnosed before adding to either.

**Files to modify**:

- `agent-system/extensions/core/context/schemas/state-schema.json` - two new
  `definitions.projectEntry.properties` entries
- `agent-system/extensions/core/scripts/validate-state.sh` - the same two names added to
  `KNOWN_ENTRY_FIELDS`
- `agent-system/extensions/core/context/patterns/task-abandon-mode.md` - gitignored-archive
  sentence corrected to repository-conditional; pointer to the escape-hatch section
- `agent-system/extensions/core/commands/todo.md` - landing-target disposition collected at
  Step 3, rendered at Steps 4 and 7, non-blocking
- `agent-system/extensions/core/index-entries.json` - reconciled `line_count` for the two context
  files above

**Verification**:

- `jq -e '.definitions.projectEntry.properties | has("declared_abandon_on_completion") and has("declared_abandon_reason")' agent-system/extensions/core/context/schemas/state-schema.json`
  exits 0, and both names appear in `KNOWN_ENTRY_FIELDS`.
- `bash agent-system/extensions/core/scripts/tests/test-validate-state.sh` passes, including its
  schema/`KNOWN_ENTRY_FIELDS` sorted-set drift case.
- `grep -n 'gitignored' agent-system/extensions/core/context/patterns/task-abandon-mode.md`
  returns no unconditional assertion (the surviving text, if any, is the
  repository-conditional form).
- `bash .claude/scripts/generate-context-line-counts.sh --check` exits 0.
- `bash .claude/scripts/check-record-versioning.sh --quiet <path>` for each path reports 0
  BLOCKING and no advisory count above its baseline (measured at the starting commit:
  `state-schema.json` 0/0, `validate-state.sh` 0/2, `task-abandon-mode.md` 0/1,
  `commands/todo.md` 0/2, `index-entries.json` 0/0).
- `bash .claude/scripts/verify-touched.sh` over this phase's five paths reports green.

---

### Phase 5: Redeploy and close [COMPLETED]

**Goal**: The source-store edits reach the deployed tree, the repo's own lints are clean over
everything this task touched, and the complete gate set is discharged once at the orchestration
close.

**Tasks**:

- [x] Confirm every acceptance criterion against the files as written: the definition appears
      once and nowhere else (grep the four admissible kinds across
      `agent-system/extensions/core/**`; only `task-creation-standard.md` may enumerate them);
      the refusal names a suggested target rather than opening a free-text box; the escape hatch
      and its archival behaviour are both recorded; report and return metadata both carry the
      landing target; the located-obstruction outcome is specified as complete; the D3 ruling is
      present in writing. *(completed: a residual literal enumeration of the four kinds found in
      `return-metadata-file.md`'s `kind` field-table row during this phase's own grep check —
      fixed in place to a bare pointer; re-grepped clean, only `task-creation-standard.md`
      enumerates the four kinds)*
- [x] Run the task-reference lint over the touched corpus:
      `bash .claude/scripts/check-task-references.sh --quiet` (baseline at the starting commit:
      no findings, measured green via `verify-deploy.sh --skip-slow --only-gate 3,4`).
      *(completed: 0 occurrences, repo-wide)*
- [x] Run `bash .claude/scripts/check-record-versioning.sh --quiet <path>` once per touched path
      and compare against the per-path baselines recorded in Phases 1-4. *(completed: all 12
      touched paths at or below their recorded baseline, 0 BLOCKING throughout)*
- [x] Redeploy, under the bounded-wait idiom:
      `timeout 540 bash .claude/scripts/deploy-headless.sh` with the Bash tool `timeout`
      parameter raised to 600000. *(completed: deploy landed; the internal fast-gate pass
      reported RESULT=landed_verify_red on gate 24 (`lint-dead-command-recommendations.sh`),
      99 pre-existing findings across 30 files none of which this task touched -- git-blame
      confirmed the one finding checked predates this task by months; recorded via
      issue-record.sh and deferred to the orchestration close per the Batch Gate Deferral
      directive)*
- [x] Confirm the deploy is not stale: `bash .claude/scripts/check-deploy-freshness.sh` exits 0.
      *(completed)*
- [x] Run the scoped touched-path check over every path this task touched:
      `bash .claude/scripts/verify-touched.sh <all touched paths>`. *(completed: 101 passed, 0
      failed, across all 12 touched paths and 26 selected suites)*
- [x] Record, in this phase's verification notes, that the complete gate set is **deferred to the
      orchestration close** (`context/contracts/batch-gate-stage.md`'s once-per-invocation batch
      gate stage) rather than independently run here. *(completed: see note immediately below)*

**Verification notes**: this dispatch ran under `orchestrator_mode: true` with a `## Batch Gate
Deferral` directive in its own dispatch file naming this phase's `**Verification Tier**: full`
declaration as the one to discharge against the scoped `verify-touched.sh` narrowing rather than
an independent `verify-deploy.sh` full sweep. The complete gate set -- including gate 24's
pre-existing, cross-repo-wide red state noted above -- is deferred to the once-per-invocation
batch-level close at the end of this `/orchestrate` cycle, attributed back to this task by its
own `modified_files`, never forgiven.

**Timing**: 0.75 hours

**Depends on**: 2, 3, 4

**Verification Tier**: full

**Files to modify**:

- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`
- (no further source-store file is edited in this phase; it verifies, redeploys and closes)

**Verification**:

- `bash .claude/scripts/verify-touched.sh` over every path this task touched reports green —
  this is this phase's own in-dispatch obligation under `/orchestrate`.
- `bash .claude/scripts/check-deploy-freshness.sh` exits 0 after the redeploy.
- `bash .claude/scripts/check-task-references.sh --quiet` reports no findings (absolute criterion;
  measured green at the starting commit).
- Every touched path reports 0 BLOCKING from `check-record-versioning.sh` with no advisory count
  above its recorded baseline.
- **The complete gate set is deferred to the orchestration close**, not run as this phase's own
  criterion. Under a standalone, non-orchestrated run with no such close to defer to, run
  `bash .claude/scripts/verify-deploy.sh` directly instead.

## Reasoned Exclusions

- **`scripts/validate-artifact.sh`'s `REPORT_METADATA` array is NOT extended.** Adding
  `Landing Target` there would make the field a hard ERROR for every `report`-type artifact, not
  only a research dispatch's — `report-format.md`'s own scope covers `/review` and `/analyze`
  reports, which have no research landing target — and would land every currently-passing fixture
  in `scripts/tests/test-validate-artifact.sh` red on arrival. The field is therefore stated as a
  prose requirement with its enforcement level named in place, exactly as
  `## Cross-Record Decision Citation` in the same file already is. A later, separately scoped
  record can add a research-report-only mechanical check if the prose requirement proves
  insufficient.
- **`scripts/validate-return-meta.sh` gains no `landing_target` check.** That validator enforces
  no allowed-top-level-key list, so the new optional field is inert to it, and a
  `status: researched` conditional requirement there would fail every pre-existing
  `.return-meta.json` in the backlog that a future run happens to re-validate. Mechanical
  detection over the existing corpus is `stranded_research_task_detector`'s subject.
- **No `specs/evidence/` directory or CI guard is created here.** The kind is defined; standing
  one up in this repository (which has no such directory today) is a separate concern from
  naming it as admissible.
- **`merge-sources/claudemd.md` is not touched.** Promoting the new standard into the merged
  `CLAUDE.md` would grow the eager-load total that gate 20 pins against a 72000-byte baseline,
  for a file every consumer reaches lazily through its index entry and the two pointers Phase 2
  adds. The index entry plus pointers is the cheaper and conventional wiring.
- **`/review`, `/fix-it`, `/task --review` and `/spawn` are not wired to the gate.** Four further
  creation surfaces is a materially larger change than the two the task names, and each has its
  own interaction model. Phase 2 records their status explicitly in the compliance table so the
  gap is visible rather than silent.

## Testing & Validation

- [ ] `bash .claude/scripts/generate-context-line-counts.sh --check` exits 0 at the end of every
      phase that touched an indexed `context/**` file (baseline: 612/612 exact).
- [ ] `bash agent-system/extensions/core/scripts/tests/test-validate-state.sh` passes after
      Phase 4.
- [ ] `bash .claude/scripts/check-task-references.sh --quiet` reports no findings.
- [ ] `bash .claude/scripts/check-record-versioning.sh --quiet <path>` reports 0 BLOCKING for every
      touched path, with no advisory count above its recorded baseline.
- [ ] `bash .claude/scripts/check-deploy-freshness.sh` exits 0 after the Phase 5 redeploy.
- [ ] `bash .claude/scripts/verify-touched.sh <all touched paths>` reports green.
- [ ] The complete gate set runs once at the orchestration close.

## Artifacts & Outputs

- `agent-system/extensions/core/context/standards/task-creation-standard.md` (new)
- `agent-system/extensions/core/index-entries.json` (new entry + reconciled `line_count` values)
- `agent-system/extensions/core/commands/task.md` (Step 5.6; Step 6 filter)
- `agent-system/extensions/core/context/workflows/meta-interview.md` (Stage 4.7; Stage 5 table)
- `agent-system/extensions/core/docs/reference/standards/multi-task-creation-standard.md`
  (per-surface compliance status)
- `agent-system/extensions/core/context/formats/report-format.md` (`- **Landing Target**:`)
- `agent-system/extensions/core/context/formats/return-metadata-file.md`
  (`### landing_target (optional)`, schema block, Research Success example)
- `agent-system/extensions/core/context/contracts/phase-closure.md` (cross-reference)
- `agent-system/extensions/core/context/schemas/state-schema.json` (two `projectEntry` properties)
- `agent-system/extensions/core/scripts/validate-state.sh` (`KNOWN_ENTRY_FIELDS`)
- `agent-system/extensions/core/context/patterns/task-abandon-mode.md` (corrected claim; pointer)
- `agent-system/extensions/core/commands/todo.md` (archival disposition, non-blocking)
- A regenerated `.claude/**` deploy tree
- `specs/479_task_landing_target_requirement/summaries/01_landing-target-requirement-summary.md`
  at completion

## Rollback/Contingency

- Every phase is a prose or JSON edit under `agent-system/extensions/core/**` with a scoped,
  per-phase commit, so reverting a single phase is a single-commit revert followed by a redeploy.
- Before any phase whose edit set feels risky, take a durable checkpoint that does **not** revert
  the working tree: `bash .claude/scripts/git-snapshot.sh 479 --no-revert`. The default
  (reverting) form belongs only to a genuine rollback.
- If Phase 4's schema/`KNOWN_ENTRY_FIELDS` pairing lands `test-validate-state.sh` red, fix
  forward by bringing the two sides back into equality; never discard uncommitted work to reach a
  passing suite (`rules/error-handling.md`'s write-gating constraint).
- If the Phase 5 redeploy reports drift or staleness that the per-phase criteria did not predict,
  stop at that boundary and record the discrepancy rather than re-running the deploy repeatedly:
  the source store is the authority and the deployed tree is reproducible from it.
