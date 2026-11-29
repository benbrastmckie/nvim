# Research Report: Task 479 - Require every task to name a landing target

- **Task**: 479 - Require every task to name a landing target: a creation-time gate on
  report-only task descriptions, and a research-phase completion contract naming where findings
  land
- **Started**: 2026-11-29T00:00:00Z
- **Completed**: 2026-11-29T01:00:00Z
- **Effort**: medium
- **Dependencies**: 360 (validate_carried_unverified_names_a_source), 438
  (dependency_edge_rationale_semantic_check) — both confirmed `completed` (see Findings); neither
  blocks this round.
- **Sources/Inputs**:
  - `agent-system/extensions/core/context/standards/task-management.md`
  - `agent-system/extensions/core/context/standards/status-markers.md`
  - `agent-system/extensions/core/context/formats/report-format.md`
  - `agent-system/extensions/core/context/formats/return-metadata-file.md`
  - `agent-system/extensions/core/context/contracts/phase-closure.md`
  - `agent-system/extensions/core/context/patterns/task-abandon-mode.md`
  - `agent-system/extensions/core/context/schemas/state-schema.json`
  - `agent-system/extensions/core/commands/task.md`
  - `agent-system/extensions/core/commands/todo.md`
  - `agent-system/extensions/core/context/workflows/meta-interview.md`
  - `agent-system/extensions/core/docs/reference/standards/multi-task-creation-standard.md`
  - `specs/state.json`, `specs/archive/state.json`, `.gitignore`, `git log`
- **Artifacts**: this report (`specs/479_task_landing_target_requirement/reports/01_landing-target-requirement.md`)
- **Landing Target**: document/manual section — the eventual plan/implement phases land this
  task's output as prose in `agent-system/extensions/core/context/standards/task-creation-standard.md`
  (new file), with pointer-only edits in `commands/task.md`, `context/workflows/meta-interview.md`,
  `context/formats/report-format.md`, and `context/contracts/phase-closure.md`, plus a scope
  widening recommended below into `context/formats/return-metadata-file.md`,
  `context/schemas/state-schema.json`, `context/patterns/task-abandon-mode.md`, and
  `commands/todo.md`. This is a "document or manual section" landing under the very definition
  this task is asked to author — not a report, and not a library module in the executable-code
  sense (these are prose standards the agent system runs by reading, but they are shipped,
  durable, and outside `specs/`, matching the admissible kind).
- **Standards**: report-format.md, return-metadata-file.md, status-markers.md, this file

## Executive Summary

- The two-halves design in the task description is sound and buildable against the live
  source store; all five scoped files exist except one: `context/standards/task-creation-standard.md`
  **does not exist yet** and must be authored from scratch as the single place "landing target"
  is defined (Decisions, below).
- `context/contracts/phase-closure.md` (in scope) contains no return-metadata field machinery at
  all — it governs single-dispatch phase-opening sequencing only. The actual schema for
  `.return-meta.json` fields lives in `context/formats/return-metadata-file.md`, which is **not**
  in the declared file scope. Recommend widening scope to include it (the dispatch file itself
  authorizes the planner to narrow or widen with cause).
- The "motivating evidence" record, `cross_task_traceability_and_changelog_verdict`, is no longer
  open — it is `completed` and archived (archived 2026-11-18). It did **not** strand: its own
  plan+implement phases landed Decision 5 as a documentation-only convention in
  `report-format.md`/`summary-format.md`/`plan-format.md` with a mirror in `validate-artifact.sh`.
  Under the new gate's four admissible kinds, that is a "document or manual section" landing —
  see the explicit ruling in Decisions.
- The task description's framing of archival harm ("`/todo` archives into `specs/archive/`,
  which is gitignored") is **not true in this repository** — `specs/archive/` is tracked in git
  here (confirmed via `.gitignore`, `git ls-files`, and `commands/todo.md`'s own staging code),
  and the identically-worded claim already present in the source store's own
  `context/patterns/task-abandon-mode.md` is therefore inconsistent with this repo's observed
  behavior. The underlying risk the task is built to prevent is real in repositories where a
  consumer's own `.gitignore` does exclude `specs/archive/` (apparently including BimodalLogic,
  referenced in the task description but not independently verifiable from here) — the design
  should proceed, but should not assert gitignored-archival as a universal property of this
  framework.
- A sibling task, `stranded_research_task_detector` (480, `not_started`), is the designated
  retrospective/advisory consumer of the `landing_target` field this task defines — 479 should
  define the field and the gate; 480 builds the periodic scan. Recommend 479's deliverable stop
  at defining and wiring the contract, not at building a detector.
- Recommend a shared, single-definition design mirroring an existing precedent already in this
  codebase: numbered "Components" in `multi-task-creation-standard.md` (Component 0, 4a, 4b) are
  defined once and referenced identically by both `/task` and `/meta` — the landing-target gate
  should follow the same shape so `/task`'s Create Task Mode and `/meta`'s interview cannot drift
  against each other.

## Context & Scope

This is a **meta** task whose own deliverable is prose in the agent-system source store, per
`rules/source-store-deploy-boundary.md`: all edits land under `agent-system/extensions/core/**`,
never under a deployed `.claude/` tree. This dispatch is research-only; it does not edit any
source-store file. It re-derives the dispatch's file scope and the "motivating evidence" claim
against the live source store and the live `specs/state.json`/`specs/archive/state.json`, per
the carried-figure obligation (this task record's own `created` timestamp is 2026-11-04, 25 days
before this research round, and nothing in the description had been independently re-verified at
composition time).

Two declared dependencies, 360 (`validate_carried_unverified_names_a_source`) and 438
(`dependency_edge_rationale_semantic_check`), are both confirmed `completed` in
`specs/archive/state.json`/`specs/state.json` respectively — this task is unblocked. The
`report-format.md` content read for this report already carries the Carried-Figure Discipline
sections that 360 landed, confirming the file is current relative to that dependency.

## Findings

### The five-file scope: four exist, one does not

- `agent-system/extensions/core/commands/task.md` — exists, 345 lines. Create Task Mode (the
  default, no-flag path) is deliberately kept inline per its own "Editor guard" comment; Step 3
  (description improvement) and Step 5.5 (Backlog Reconciliation Check) are the natural
  insertion points for a landing-target check, immediately before Step 6's `state-write.sh` call.
- `agent-system/extensions/core/context/workflows/meta-interview.md` — exists, 698 lines.
  Interview Stage 3 (`IdentifyUseCases`) is where each task's scope/breakdown is captured; Stage
  4.6 (`BacklogReconciliation`, Component 4b) runs immediately before Stage 5
  (`ReviewAndConfirm`, the mandatory user-confirmation gate). A new Stage (e.g. 4.7) between
  4.6 and 5 is the natural insertion point, mirroring how 4a/4b were themselves inserted as
  numbered components shared with `/task`.
- `agent-system/extensions/core/context/formats/report-format.md` — exists, 416 lines. Its
  five required section headings (`## Executive Summary`, `## Context & Scope`, `## Findings`,
  `## Decisions`, `## Recommendations`) are closed and mechanically checked
  (`validate-artifact.sh`'s `REPORT_SECTIONS`, exact-text any-depth-prefix match) — a new
  heading is not the right mechanism for the report-side half of the completion contract. The
  **Metadata (required)** field list (Task/Started/Completed/Effort/Dependencies/Sources-Inputs/
  Artifacts/Standards) is the correct insertion point: a new required `- **Landing Target**:`
  metadata field, parallel to the existing eight, keeps the mechanism additive to a list already
  checked for presence rather than colliding with the closed heading set.
- `agent-system/extensions/core/context/contracts/phase-closure.md` — exists, 228 lines, but its
  entire content is single-dispatch phase-opening **sequencing** (close-before-open,
  cheapest-closure-first, stop-at-a-closed-phase-boundary, marker/commit synchrony, no fan-out to
  phase sub-agents, issue-log recording). It contains **no return-metadata field schema at all**.
  The dispatch file's own annotation for this path ("the return-metadata half and the terminus
  rule") does not match what the file actually contains.
- `agent-system/extensions/core/context/standards/task-creation-standard.md` — **does not
  exist**. Confirmed by listing every file under `context/standards/` (34 files, none named
  this) and by confirming every other hit for the string `task-creation-standard` anywhere in
  the source store is a substring match inside `multi-task-creation-standard.md`'s filename, not
  a distinct reference. This file must be authored from scratch.

### The actual home for `.return-meta.json` field schema is out of declared scope

`agent-system/extensions/core/context/formats/return-metadata-file.md` (1054 lines) is the
normative schema for `.return-meta.json` — status vocabulary, the `artifacts` shape, and every
optional field (`user_decision`, `comparator`, `gate`, `claim_invalidations`,
`proposed_file_scope`, etc.) is specified there, each following the same shape: a `### fieldname
(optional)` section stating **Type**, **Include if**, a field table, and **Consumer**. A new
`landing_target` field for research-phase `.return-meta.json` belongs here, following that exact
convention — it is not in the declared file scope. The dispatch file explicitly authorizes "the
planner may narrow or widen with cause"; this is cause.

### The motivating evidence record is closed, and did not strand

`cross_task_traceability_and_changelog_verdict` (project 459) is **not** an open record in this
backlog — it is `completed`, with `archived_at: 2026-11-18T17:37:22Z`, in
`specs/archive/state.json`'s `completed_projects[]`. Its own description self-classified as
"RESEARCH-AND-DESIGN, VERDICT-FIRST... The deliverable is a recorded design with a verdict, not a
landed mechanism" — exactly the framing task 479's description cites as a live instance of the
pattern being abolished. But the record's actual lifecycle did not stop at that verdict: its
research report (artifact 01) issued several verdicts, one of them (Decision 5) actionable, and
a follow-on plan (artifact 01, three phases, all `[COMPLETED]`) implemented that decision —
adding a named, advisory cross-record decision-citation convention to `report-format.md`, with
pointer bullets in `summary-format.md` and `plan-format.md`, and a documentation-only mirror in
`validate-artifact.sh`. Its `completion_summary` states this plainly, and the actual prose this
report quoted above (report-format.md's "Cross-Record Decision Citation" section,
`## Amending a Prior Verdict`, etc.) is the landed artifact. See the explicit ruling in
Decisions.

### The "gitignored archive" premise does not hold in this repository

The task description states: "`/todo` archives into `specs/archive/`, which is gitignored, so an
uncleared research task's report and probes leave version control entirely at the moment they
are archived." Re-derived against this repository:

- `.gitignore` (123 lines, grepped in full for `archive`) contains no rule excluding
  `specs/archive/`; the one `archive` match is an unrelated comment about `.stale-*`/`.exhausted-*`
  guard-file naming.
- `git log --all -p -- .gitignore | grep archive` shows no commit ever added such a rule.
- `git ls-files specs/archive/459_cross_task_traceability_and_changelog_verdict/` lists the task's
  `.return-meta.json`, `plans/`, `handoffs/`, `progress/`, etc. as tracked files — they were
  committed, not merely left on disk.
- `agent-system/extensions/core/commands/todo.md` itself stages and commits `specs/archive/`
  paths (`stage_paths+=("$orphan_dir" "specs/archive/${dir_name}")`), which only makes sense if
  the directory is tracked.

The identical "gitignored" claim already appears, independent of this task, in the source
store's own `context/patterns/task-abandon-mode.md` ("Because `specs/archive/` is gitignored,
this `mv` removes every file under the directory from version control... absent from every fresh
clone"). That claim is false for this repository as measured. The risk the task targets is real
for a consumer repository that chooses to gitignore its own `specs/archive/` (apparently
including BimodalLogic, cited in the description as the repository where four such tasks
accumulated and where `check-evidence-probes.sh`'s header documents the loss — this is
[CARRIED-UNVERIFIED: task 479's own description, BimodalLogic repository not accessible from
this session] and could not be independently re-verified here). The design (the `specs/evidence/`
carve-out in particular) correctly hedges against exactly that per-repo variability — a tracked,
CI-guarded location is safe regardless of whether a given repo's `.gitignore` excludes
`specs/archive/` — but `task-creation-standard.md`'s own prose should not restate "archival
deletes everything" as a universal framework property when it is, in fact, repository-specific.

### `specs/evidence/` is a real but minimally-documented convention

The only other mention of `specs/evidence/` anywhere in the core source store is
`task-abandon-mode.md`'s line 73 ("the file must be re-pointed, or promoted into
`specs/evidence/`, before archival, and that discipline is manual"). No directory, script, or
CI-guard for `specs/evidence/` exists yet in this repository's source store. The admissible-kind
definition this task writes will be the first place `specs/evidence/` is actually specified as a
landing-target kind rather than mentioned in passing.

### A precedent for shared, single-definition multi-surface gates already exists

`multi-task-creation-standard.md` defines numbered Components (0 "Task-Count Reasoning", 4a
"File Footprint Capture and Overlap Detection", 4b "Backlog Reconciliation") exactly once, each
referenced **by name and path** from both `commands/task.md` and
`context/workflows/meta-interview.md` rather than restated in each. `commands/meta.md` even
states outright: "This command is the reference implementation for the multi-task creation
standard." The landing-target creation-time gate (Half 1) is a structurally identical
problem — one rule, two creation surfaces (`/task` single-task Create Mode,
`/meta` multi-task interview) — and should take the same shape: defined once in
`task-creation-standard.md`, referenced by name from both surfaces' insertion points identified
above.

### Existing concrete examples of the "index/ledger row" admissible kind

`commands/task.md`'s own Command Integration section already names two live examples of the
"theorem-index or ledger row" admissible kind this task must define: `SORRY_REGISTRY.md` and
`TACTIC_REGISTRY.md` ("must keep IMPLEMENTATION_STATUS.md, SORRY_REGISTRY.md, and
TACTIC_REGISTRY.md in sync when they change task/plan/implementation status or sorry/tactic
counts"). `agent-system/extensions/core/index-entries.json` (seen in task 459's `file_scope`) is
a further concrete example — a tracked, maintained index outside `specs/`.

### `declared_abandon_on_completion` has no existing schema field to build on

`context/schemas/state-schema.json`'s `projectEntry.properties` enumerates 29 fields; none
represents a prospective, creation-time-declared intent to abandon on completion. The closest
existing precedent is the `[HOLD]` marker's paired fields (`hold_reason`, `held_at`,
`prior_status` — all three machine-checked schema fields, `status-markers.md`'s `[HOLD]`
section), which is the right shape to imitate: a boolean-or-reason pairing rather than a bare
flag, so the declared intent carries a stated reason from the moment of creation.

## Decisions

- **Scope widening, with cause**: `context/formats/return-metadata-file.md` must be added to
  this task's file scope. `context/contracts/phase-closure.md`, as scoped, contains no field
  schema machinery to extend; the actual `landing_target` field specification belongs in
  `return-metadata-file.md`, following that file's own `### fieldname (optional)` convention
  (Type / Include if / field table / Consumer). `phase-closure.md` may still carry a short,
  non-duplicating cross-reference connecting "a research dispatch's terminus" to the new field,
  since that file already frames reachability-to-COMPLETED as its subject (`## Why [PARTIAL] is
  costly`), but the schema itself must not be redefined there — this follows the same
  single-definition discipline `report-format.md`'s own "Placement record" paragraph states for
  Carried-Figure Discipline ("a new standalone contract document... rejected", "stating the full
  rule in both format documents... rejected").
- **Ruling on `cross_task_traceability_and_changelog_verdict` (task 459), in writing, as required
  by this task's acceptance criteria**: the new landing-target definition **admits** this
  record's realized outcome. Decision 5's landing — a named, documentation-only convention added
  to `report-format.md` (with pointer bullets in `summary-format.md`/`plan-format.md` and a
  mirror in `validate-artifact.sh`) — is a "document or manual section" under the four admissible
  kinds this task defines. No corrective action is owed on the archived record: it is terminal
  (`completed`), it never rested stranded at `[RESEARCHED]`, and it already used an admissible
  kind in practice before the kind was ever named. Separately, and only as a forward-looking
  authoring note: task 459's own description text, read in isolation at creation time ("deliverable
  is a recorded design with a verdict, not a landed mechanism"), is exactly the shape Half 1's
  creation-time gate is built to catch — the record's good outcome came from its plan/implement
  phases discovering a real target afterward, not from the description naming one up front.
  `task-creation-standard.md` should cite this record by its durable project-name slug as a
  worked example of a description that *would* trip the new gate yet whose eventual work still
  landed in an admissible kind — demonstrating the gate's "refusal carrying a concrete suggested
  landing target" guardrail would have produced the right proposal (a documentation convention in
  the standards files already in its `file_scope`) rather than blocking a run that, in fact,
  turned out fine.
- **`specs/evidence/` stays a four-kind member, not a default**: of the four admissible kinds,
  `specs/evidence/` is the only in-`specs/` location, and it qualifies narrowly because it is
  tracked and CI-guarded, unlike `specs/archive/`. `task-creation-standard.md` must state this
  distinction explicitly (tracked-and-guarded vs. plain `specs/archive/`) rather than leave a
  reader to infer why one `specs/`-rooted path is admissible and the sibling archival path is
  not.
- **The gitignored-archive framing is repository-conditional, not a framework universal**: any
  prose this task adds (and any future edit to `task-abandon-mode.md`) should state the risk as
  "a consumer repository whose own `.gitignore` excludes `specs/archive/`" rather than asserting
  it as this framework's behavior — see Findings above. This is a ground-overturned, not an
  outcome-overturned, correction relative to the task description's framing: the underlying
  motivation (archival can silently destroy ungoverned artifacts in some repos) still fully
  justifies the `specs/evidence/` carve-out; only the stated universality of the premise is wrong.
- **479 defines; 480 detects — no overlap**: this task's deliverable stops at the gate, the
  definition, and the two completion-contract halves. The periodic advisory scan over the
  existing backlog for already-stranded tasks is sibling task 480
  (`stranded_research_task_detector`, `not_started`), which explicitly consumes "what it would
  lose on archival" framing that depends on 479's `landing_target` field existing first. 479
  should not attempt to build that scan.

## Recommendations

1. **Author `context/standards/task-creation-standard.md` as a new file**, structured like its
   nearest sibling `task-management.md` (Purpose / Core Principles / standards sections), stating
   the "landing target" definition exactly once: the four admissible kinds verbatim (library
   module; theorem-index or ledger row — citing `SORRY_REGISTRY.md`/`TACTIC_REGISTRY.md`/
   `index-entries.json` as live examples; document or manual section; a tracked probe under
   `specs/evidence/`), the explicit non-example ("a report under `specs/{NNN}_{SLUG}/reports/` is
   NOT a landing target"), the `declared_abandon_on_completion` escape hatch and its required
   paired reason field, and the worked precedent for task 459 from Decisions above.
2. **Add a single shared "Landing Target Declaration" component**, referenced by name from both
   `commands/task.md` (inserted at Step 3/Step 5.5, before the `state-write.sh` call at Step 6)
   and `context/workflows/meta-interview.md` (inserted as a new Stage between 4.6
   `BacklogReconciliation` and 5 `ReviewAndConfirm`), mirroring the existing Component 0/4a/4b
   precedent in `multi-task-creation-standard.md` so the two creation surfaces cannot drift. The
   refusal/re-prompt path must carry a concrete suggested target inferred from the description's
   own file-scope/subject matter (per the task's own load-bearing guardrail), not a free-text
   box.
3. **Add the `declared_abandon_on_completion` escape hatch to `state-schema.json`**, as a
   boolean paired with a required-when-true `declared_abandon_reason` string — the same
   boolean-plus-reason shape `[HOLD]`'s `hold_reason` already establishes. Wire `/task --abandon`
   (`task-abandon-mode.md`) and `/todo`'s archival path (`commands/todo.md`) to check this field:
   when true, archival proceeds silently (the no-durable-output case was declared, not
   discovered); when a task reaches archival-eligible status with neither this flag nor a
   resolved `landing_target` ever recorded on its research/implement return metadata, archival
   should emit a named, non-blocking warning naming what is being discarded (feeding, not
   duplicating, task 480's periodic scan).
4. **Add a `- **Landing Target**:** required metadata field to `report-format.md`'s existing
   Metadata (required) list** (sibling of Task/Started/Completed/etc.), not a new section
   heading — the five required headings are closed and mechanically matched, and a sixth heading
   risks colliding with that check or inviting a near-miss like the already-documented
   `## Recommended Next Steps`/`## Context Extension Recommendations` cases.
5. **Add a `landing_target` field specification to `context/formats/return-metadata-file.md`**
   (requires the scope widening in Decisions), following that file's own per-field convention:
   Type (object), Include if (status is `researched`), a field table covering `resolved`
   (boolean), `kind` (enum over the four admissible kinds, or `null`), `target` (string
   description/path, or `null`), and an `obstruction` object (required when `resolved` is
   `false`) carrying the located-obstruction's reason and what would resolve it — modeled on the
   existing `user_decision`/`comparator`/`gate` optional-object fields' own shape in the same
   file. A `located obstruction` outcome is `resolved: false` with a populated `obstruction`
   object; it is a complete, non-`partial`/non-`blocked` research outcome, analogous to how
   `needs_research` is already a complete, non-failure planner outcome in the same status
   vocabulary.
6. **Add a short cross-reference in `context/contracts/phase-closure.md`**, pointing at
   `task-creation-standard.md`'s definition and `return-metadata-file.md`'s field spec, tying
   "a research dispatch's terminus" into the file's existing "Why `[PARTIAL]` is costly" framing
   — a pointer, never a restatement, per the single-definition discipline already established in
   this codebase.
7. **Cite task 459 by its durable `project_name` slug**, never by its numeric id, anywhere this
   task's own deliverables reference it as a worked example — per
   `rules/no-task-references-in-deliverables.md`, which applies to every file landing under
   `agent-system/**`.

## Risks & Mitigations

- **Risk**: a creation-time gate that is too strict blocks legitimate exploratory/triage tasks
  (e.g. `/fix-it`-discovered findings whose eventual landing target is genuinely unknown at
  creation time). **Mitigation**: the description's own guardrail already requires inference-
  then-propose over free-text, and the `declared_abandon_on_completion` escape hatch exists
  precisely for the "no durable output, and that's fine" case — the gate should accept either a
  named target, an inferred-and-confirmed target, or the declared mark, never leave a fourth
  silent path.
- **Risk**: duplicating the "landing target" field schema between `report-format.md`'s metadata
  list and `return-metadata-file.md`'s field table drifts the two definitions apart over time.
  **Mitigation**: this report recommends `task-creation-standard.md` as the sole place the
  *concept* and its four kinds are defined; both format files should cross-reference that
  section by name for the vocabulary, each only specifying its own container's required-ness and
  shape, exactly as `report-format.md`'s own Carried-Figure Discipline section already models for
  itself and `plan-format.md`.
- **Risk**: retrofitting every already-`researched`/`planned` task in the live backlog with a
  `landing_target` is out of this task's scope and could be mistaken for part of it.
  **Mitigation**: explicitly out of scope per the Decisions ruling above — task 480 owns
  retrospective detection; 479 owns the forward-looking contract only.

## Context Extension Recommendations

None — this is a meta task operating entirely within `agent-system/extensions/core/**` prose
standards; the gap this task closes (no `task-creation-standard.md` file) is itself the
deliverable, not an unrelated documentation gap to flag separately.

## Appendix

- Search queries / commands used: `find context/standards -iname "*.md"`; `grep -rln
  "task-creation-standard"`; `jq` queries against `specs/state.json` and
  `specs/archive/state.json` for project 459, 438, 360, 480; `grep -n archive .gitignore`;
  `git log --all -p -- .gitignore | grep archive`; `git ls-files
  specs/archive/459_cross_task_traceability_and_changelog_verdict/`; `grep -n "gitignored|specs/archive"
  commands/todo.md`.
- `specs/archive/state.json` entry for project 459 (`completed_projects[]`), read in full,
  confirmed the `completion_summary` and both artifact entries (report, plan) quoted in Findings.
- `context/schemas/state-schema.json`'s `definitions.projectEntry.properties` keys, read via a
  small Python/jq probe, enumerated for the "no existing abandonment-declaration field" finding.
