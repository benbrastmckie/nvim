# Implementation Plan: Task #438

- **Task**: 438 - Dependency edge rationale semantic check
- **Status**: [IMPLEMENTING]
- **Effort**: 9 hours
- **Dependencies**: None
- **Research Inputs**: specs/438_dependency_edge_rationale_semantic_check/reports/01_dependency-edge-rationale.md
- **Artifacts**: plans/01_dependency-edge-rationale.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/state-management.md
  - .claude/context/standards/tasks.md
  - .claude/rules/source-store-deploy-boundary.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: 6863bdee2

## Overview

Close the authoring-path gap that let a `dependencies[]` edge be filed as a semantic dependency
when it was a serialization edge at best. The deliverable is one new canonical context file
defining the two-rationale vocabulary, the semantic-edge checkability requirement, and the
`[HOLD]`-transitivity cost that justifies paying the check at filing time; plus an additive,
optional `dependency_rationale` sibling field in `specs/state.json` that persists the
discriminator past the confirmation-summary turn; plus one-line pointers from every authoring
site that can write a `dependencies[]` edge. `dependencies[]`'s own array-of-integers shape is
not touched.

Every edit lands under the source store at `agent-system/extensions/core/`, never under
`.claude/**`, per `.claude/rules/source-store-deploy-boundary.md`. The final phase redeploys.

### Research Integration

The research report is integrated as follows:

- Its ruling on the dispatch's OPEN DESIGN QUESTION is adopted: **Option C** (additive
  `dependency_rationale` sibling field) over Option A (reshape `dependencies[]`, rejected on a
  measured 11-production-script + schema + ~20-test-file cost) and Option B (prose-only, rejected
  as leaving the audit gap open).
- Its canonical-file siting is adopted: `context/patterns/dependency-edge-rationale.md`, sibling
  to `patterns/file-footprint-overlap.md` and `patterns/backlog-reconciliation.md`, which already
  serve the identical define-once-reference-by-path role for the same Component 4a/4b machinery.
- Its fourth authoring site (`agents/spawn-agent.md`'s unreferenced "Dependency reasoning"
  paragraph) is adopted as a pointer target, with its Risk-3 mitigation honored: spawn-agent
  loads `@`-imports eagerly but references `patterns/file-footprint-overlap.md` by plain path, so
  a bare pointer is NOT eagerly loaded — the edit keeps a short inline checkable sentence
  alongside the pointer rather than replacing the prose with a pointer alone.
- Its Risk-1 mitigation is adopted as a first-class phase step, not an afterthought: the
  `state-schema.json` definition edit and the `validate-state.sh` `KNOWN_ENTRY_FIELDS` edit land
  together in Phase 2, because `scripts/tests/test-validate-state.sh`'s schema-to-validator drift
  assertion fails on either one alone.

Three obligations the research did not name, found during plan-time verification and folded in:

1. **Renumber survival.** `commands/todo.md` Step 5.7.7 renumbers `project_number`,
   `dependencies`, and `parent_task` during a vault operation. A `dependency_rationale` object
   keyed by stringified predecessor task number carries task numbers in its KEYS, so it needs its
   own Step 5.7.7 item or a vault operation silently orphans every entry. Phase 2 adds it.
2. **A wider writer set than the three sites the report named.** `dependencies[]` is also written
   into `specs/state.json` by `skills/skill-spawn/SKILL.md` (lines ~391, ~414, ~461-462),
   `skills/skill-fix-it/SKILL.md` (lines ~321, ~617), and `skills/skill-meta/SKILL.md`
   (`external_dependencies`, line ~140). Phase 5 reaches all three.
3. **A commit-blocking coupled generated surface.** `index-entries.json` carries a `line_count`
   per registered `context/**` entry; `scripts/check-extension-docs.sh`'s Rule R
   (`INDEX_TRUTH_GATE_MODE` defaults to `hard`) fails on a mismatch on every `verify-deploy.sh`
   run. Every phase that creates or edits a registered `context/**` file therefore declares
   `index-entries.json` in its own `Files to modify` and regenerates in that same phase.

### Premise Re-Validation (dispatch Acceptance criterion 4)

Re-verified at plan time against the live source store at commit `6863bdee2`, not inherited from
the dispatch description or from the research report:

| Claim | Verdict |
|-------|---------|
| `docs/reference/standards/multi-task-creation-standard.md`'s "Auto-Derived Dependency Annotation" rule requires `(auto: file overlap)` in the Component 7 confirmation summary only | CONFIRMED. The rule is at line 479; the annotation appears in the Component 7 table at line 455 and in the shared-convention note at line 466. No write-back to `specs/state.json` anywhere in the file. |
| `context/patterns/multi-task-operations.md`'s "File Footprint Overlap as a Serialization Edge" section states wave assignment "treats any `dependencies[]` edge as a serialization constraint" | CONFIRMED verbatim at line 614 (section heading at line 612). |
| `context/reference/state-management-schema.md`'s `dependencies` row reads only "Task numbers that must complete before this task can start" | CONFIRMED. "Dependencies Field" section at line 353; the row's Description column is that sentence and nothing else. The `file_scope` derivation is a separate section at line 427, two sections later. |
| `dependencies[]` is a flat array of integers in the schema | CONFIRMED. `context/schemas/state-schema.json` lines 405-411: `"type": "array"`, `"items": {"type": "integer"}`. |
| `parent_task` is the sibling-field precedent | CONFIRMED. `state-management-schema.md` line 372 ("Parent Task Field"): "explicitly distinct from `dependencies[]`", "absent from the Kahn-algorithm dependency-wave computation entirely". Schema definition at line 412. |
| `agents/spawn-agent.md` already carries an unreferenced dependency-reasoning requirement | CONFIRMED at line 84, worded as the report quotes it, stated immediately before the Component 4a file-overlap auto-add paragraph (lines 86-93) with no label distinguishing the two. |
| `commands/task.md` single-creation mode has no dependency-declaration step | CONFIRMED: no `dependencies` occurrence anywhere in the file. |
| `--depends-on-add` takes a JSON array of numbers and is documented as the serializing-edge backfill primitive | CONFIRMED. `scripts/update-task-status.sh` header section at lines 134-206; validation at line 433 (`type == "array" and (all(.[]; type == "number"))`). |
| `validate-state.sh`'s `KNOWN_ENTRY_FIELDS` omits any rationale field | CONFIRMED. Array at lines 891-898; 31 field names, none of them a rationale field. |
| The new canonical path is free | CONFIRMED: `context/patterns/dependency-edge-rationale.md` does not exist. |
| BimodalLogic is already corrected and out of scope | ACCEPTED from the research report, which re-derived it against the live external tree (809 `dependencies: [805]`, 807 -> 809 preserved, 734 still `hold`). Not re-derived a second time here; no phase of this plan touches that repository. |

**Measured gate baseline at the starting commit** (`6863bdee2`):
`bash scripts/tests/run-all.sh --quiet --only test-validate-state.sh,test-update-task-status.sh`
reported `2 passed, 0 failed (0 expected, 0 NEW), 0 skipped, 2 total`, rc 0. Both suites are
GREEN at the starting commit, so the phase criteria naming them below are stated absolutely
rather than baseline-relative. Neither suite appears in `scripts/tests/known-failures.txt`.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` in the delegation context and no `roadmap_flag`; no roadmap phases added.

## Goals & Non-Goals

**Goals**:

- State the semantic/serialization distinction ONCE, in
  `context/patterns/dependency-edge-rationale.md`, and reference it by path from every authoring
  site — never restate it per site (dispatch Acceptance 1).
- Require a semantic edge to name the specific consumed declaration, file, or source section at
  the point the edge is filed, and persist that naming (dispatch Acceptance 2).
- Record the `[HOLD]`-transitivity cost as the stated reason the check belongs at filing time
  (dispatch Acceptance 3).
- Persist the discriminator into `specs/state.json` via an additive, optional
  `dependency_rationale` field, with full schema/validator/doc/renumber plumbing so the field
  validates and survives a vault operation.
- Keep `dependencies[]`'s own flat-integer-array shape byte-identical, so none of the 11
  production consumers that read it need any change.

**Non-Goals**:

- Re-fixing the BimodalLogic edges (already landed and committed there; dispatch SCOPE NOTE).
- Reshaping `dependencies[]` into an array of objects (Option A, rejected on measured cost).
- Making anything READ `dependency_rationale` for ordering, wave computation, or dispatch
  eligibility. The field is audit-facing only; wave assignment stays rationale-blind by design.
- Adding a dependency-declaration interview to `commands/task.md`'s single-creation mode. The
  plan adds the forward-looking pointer the research recommended, not the interview itself.
- Adding a new `--depends-on-rationale=` flag to `update-task-status.sh`. Ruled out in Decisions
  below.
- Retiring or repairing `roadmap_items` or any other unrelated state.json field.

## Decisions

- **The open design question resolves to Option C**, as the research ruled: an additive, optional
  `dependency_rationale` object field beside `dependencies[]`, keyed by stringified predecessor
  task number. Zero readers, so zero consumer breakage; the cost is the schema/validator/doc/
  renumber plumbing in Phase 2 plus the writer edits in Phases 3 and 5.
- **Field shape**: `dependency_rationale` is an object. Each key is the stringified task number of
  a predecessor that appears in the same entry's `dependencies[]`. Each value is an object with
  `kind` (required, enum `semantic` | `serialization`) and `consumes` (a string naming the
  consumed declaration, file, or source section — REQUIRED when `kind` is `semantic`, absent
  otherwise). Convention is omit-the-key when absent, never `null`, mirroring `parent_task`.
- **An ABSENT entry means `unlabelled`, never `semantic`.** This is stated in the canonical file
  and is what makes the field safely optional: every edge filed before this convention lands, and
  every edge filed by a site that does not populate it, reads as unlabelled rather than as a
  spurious semantic block. The canonical file gives the disambiguation procedure for an unlabelled
  edge (check `file_scope` overlap first; a bare edge between two tasks with overlapping
  `file_scope` and no named consumed artifact is a serialization edge).
- **No new `update-task-status.sh` flag.** `--depends-on-add` is documented in its own header
  (lines 134-141) as the serializing-edge backfill primitive. Its recorded `kind` is therefore a
  CONSTANT (`serialization`), written inside the single existing `state-write.sh` invocation the
  flag already rides, with no caller-facing surface change and no new sibling flag to validate,
  test, or document. The canonical file states plainly that this flag files serialization edges
  only, and that a semantic edge is filed at task creation or by a plan/revise path that records
  what is consumed. This was the plan-phase decision the research deliberately deferred here.
- **Rejected: prose-only (Option B).** Not re-litigated; the research's reason stands — the
  incident's own cost was that nothing persisted past the confirmation-summary turn, so a later
  audit in a different session had to re-derive the whole question.
- **Rejected: a blocking validator check on the new field.** Phase 4's key-consistency check is
  WARN-only, joining `validate-state.sh`'s existing advisory-first posture for Checks 3/4 and
  8-11, with a written PROMOTION CRITERION comment. A blocking check on a field most live entries
  will not carry would fail every repository on day one through no fault of its own — the same
  failure mode `priority` and `research_questions` each hit before admission (see
  `state-management-schema.md`'s "Unknown-field enforcement posture" section).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| `state-schema.json` edited without `KNOWN_ENTRY_FIELDS` (or vice versa) — `test-validate-state.sh`'s drift assertion fails both directions | H | M | Both edits are tasks of the SAME phase (Phase 2), and that phase's verification runs `test-validate-state.sh`, which contains the drift assertion. |
| A vault operation orphans every `dependency_rationale` entry because its keys are task numbers | H | L | Phase 2 adds the Step 5.7.7 renumber item explicitly, as its own checklist item (not interleaved into item 3's array logic), mirroring exactly how `parent_task` was added there. |
| `spawn-agent.md` compliance regresses because the canonical file is referenced by plain path and is not eagerly loaded at the relevant stage | M | M | Confirmed at plan time: `spawn-agent.md`'s Context References use `@`-imports but `patterns/file-footprint-overlap.md` is referenced by plain path. Phase 5 keeps a short inline checkable sentence alongside the pointer rather than substituting a bare pointer. |
| Rule R (`index-entries.json` `line_count`) blocks the commit after a `context/**` edit | M | H | Every phase touching a registered `context/**` file declares `index-entries.json` in its own `Files to modify` and runs `generate-context-line-counts.sh --write` in that same phase. |
| The field lands but stays empty in practice, so the audit benefit never materializes | M | M | Phase 3 makes the one programmatic edge-adding primitive self-labelling at zero caller cost; Phase 5 reaches all three SKILL.md writers; Phase 4's advisory check surfaces a key that does not correspond to a live edge. The absence-means-unlabelled rule means a partially-populated field is still sound, not misleading. |
| Concurrent sibling task 580 edits `context/standards/interactive-selection.md` in this same tree | L | H | That path is in no phase of this plan; the file sets are disjoint. Re-read any file immediately before editing, stage only this task's own hunks, and never run `git-snapshot.sh` in its reverting default mode (dispatch Territory block). |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3, 4 | 2 |
| 4 | 5 | 2, 3, 4 |
| 5 | 6 | 1, 2, 3, 4, 5 |

Phases within the same wave can execute in parallel.

### Phase 1: Author the Canonical Dependency-Edge-Rationale File [COMPLETED]

**Goal**: One new context file that is the single home for the two-rationale vocabulary, the
semantic-edge checkability requirement, the asymmetry reversal against `file_scope`, the
`[HOLD]`-transitivity cost, and the `dependency_rationale` field contract — so every later phase
can point at it instead of restating it.

**Tasks**:

- [x] Create `agent-system/extensions/core/context/patterns/dependency-edge-rationale.md` with
      these sections, each stated once: *(completed)*
  - **The two rationales.** A `dependencies[]` edge carries EITHER a semantic rationale (this
    task consumes a declaration, a result, or a source the predecessor produces) OR a
    serialization rationale (the two tasks have an unordered `file_scope` overlap and must not
    land in one wave). Name them as two mutually exclusive kinds. State that the field expressed
    both with nothing recording which, and that wave assignment is rationale-blind BY DESIGN
    (cite `context/patterns/multi-task-operations.md`'s "File Footprint Overlap as a
    Serialization Edge" section) — which is exactly why nothing forced the kind to be recorded.
  - **A semantic edge must be checkable at the point it is filed.** Require naming the specific
    declaration, file, or source section consumed. State that topical or lexical proximity is
    explicitly insufficient, and name the generalizable trap with the measured case: 734's live
    half is stab WITNESSING (an SH1 witness-direction predicate over a chosen mosaic set); 809's
    gate 8 is stab SELF-REFERENCE (a definability fixpoint obstruction on a coprime-cycle
    object). Shared vocabulary, different objects, different fixtures, neither feeding the other.
  - **The asymmetry runs the OTHER way from `file_scope` — state both directions explicitly, in
    one table or two labelled sentences, never one shared sentence.** Over-declare `file_scope`
    (a missed collision serializes silently; a false one costs one orchestration wave — cite
    Component 4a's own guidance). Under-assert a semantic edge: a SPURIOUS semantic edge is the
    expensive error.
  - **Why the check belongs at filing time: the `[HOLD]`-transitivity cost.** An unchecked
    semantic edge onto a task that later goes to `[HOLD]` silently converts every transitive
    successor into a non-dispatchable task, and that failure is invisible from any single task's
    own record — it surfaces only at a batch run's conclusion stage. State this plainly as the
    stated reason an author spends the check at filing time rather than deferring it to an audit.
  - **The `dependency_rationale` field contract** (shape per Decisions above), with the explicit
    statement that `dependencies[]`'s own array-of-integers shape is UNCHANGED and remains what
    every consumer script reads for ordering.
  - **Absence means `unlabelled`, never `semantic`**, plus the disambiguation procedure for an
    unlabelled edge.
  - **`update-task-status.sh --depends-on-add` files serialization edges only**, and records
    `kind: serialization` for every edge it adds. A semantic edge is filed at task creation or by
    a plan/revise path that records what is consumed.
  - A **Related Documentation** section pointing at `patterns/file-footprint-overlap.md`,
    `patterns/multi-task-operations.md`, `reference/state-management-schema.md`, and
    `docs/reference/standards/multi-task-creation-standard.md`.
- [x] Add the matching entry to `agent-system/extensions/core/index-entries.json`, modelled
      field-for-field on the `patterns/file-footprint-overlap.md` entry (`domain: "core"`,
      `subdomain: "patterns"`, a one-line `summary`, `line_count`, `keywords`, `topics:
      ["orchestration"]`, and `load_when.commands` covering at least `/task`, `/meta`,
      `/orchestrate`, `/spawn`, `/revise`). Do NOT add `planner-agent` or any other
      cross-domain-shared agent to `load_when.agents[]`. *(completed)*
- [x] Run `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write` so
      the new entry's `line_count` matches `wc -l`, then confirm `--check` is clean.
      *(completed: ran via deployed .claude/scripts/ copy per the script's own deployed-tree
      requirement; 135 was already exact, --check passed)*
- [x] Verify no task-number reference leaked into the new file: it lives under
      `agent-system/extensions/**`, so `.claude/rules/no-task-references-in-deliverables.md`
      applies. Describe the incident by its durable anchors (the stab-witnessing vs.
      stab-self-reference contrast, the predicate names, the Handbook sections) and never by task
      number. *(completed: check-task-references.sh reports 0 occurrences)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/context/patterns/dependency-edge-rationale.md
agent-system/extensions/core/index-entries.json` is the covering check — this phase adds one new
file and one index entry, with no existing symbol, signature, or executable surface touched.

**Files to modify**:

- `agent-system/extensions/core/context/patterns/dependency-edge-rationale.md` - NEW. The
  canonical file.
- `agent-system/extensions/core/index-entries.json` - new `patterns/dependency-edge-rationale.md`
  entry; also the coupled generated surface for its `line_count`.

**Verification**:

- The new file exists and is non-empty, and each of the seven sections above is present.
- `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check` exits 0.
- `bash agent-system/extensions/core/scripts/verify-touched.sh <the two paths above>` is green.
- `bash agent-system/extensions/core/scripts/check-task-references.sh` reports no finding against
  the new file (or the repo-wide run's finding count is unchanged from its pre-phase value).

---

### Phase 2: Plumb the `dependency_rationale` Field — Schema, Validator Field Set, Schema Doc, Renumber Path [COMPLETED]

**Goal**: Make the field VALIDATE and SURVIVE. Without the schema definition, every write is
rejected by `additionalProperties: false`; without the `KNOWN_ENTRY_FIELDS` entry, every
`validate-state.sh` run WARNs and the drift test fails; without the Step 5.7.7 item, a vault
operation orphans every entry.

**Tasks**:

- [x] Add a `dependency_rationale` property to
      `agent-system/extensions/core/context/schemas/state-schema.json`'s
      `definitions.projectEntry.properties`, placed immediately after `dependencies` and before
      `parent_task` so the three dependency-adjacent fields read as one group. Model the
      `description` on `parent_task`'s (line 412): documented-optional; audit-facing only; must
      never affect dispatch eligibility or the Kahn-algorithm waves; omit-the-key when absent,
      never `null`; validated advisory-first. Type it as an object with
      `additionalProperties` constrained to `{kind, consumes}` with `kind` required and enumerated
      `semantic` | `serialization`. *(completed)*
- [x] Add `dependency_rationale` to `agent-system/extensions/core/scripts/validate-state.sh`'s
      `KNOWN_ENTRY_FIELDS` array (lines 891-898). This is REQUIRED, not optional: the
      schema-to-validator drift test in `scripts/tests/test-validate-state.sh` asserts the two
      sets are byte-equal as sorted sets in BOTH directions. *(completed; drift test passes)*
- [x] Add a `dependency_rationale` row to
      `agent-system/extensions/core/context/reference/state-management-schema.md`'s "Project
      Entry Fields" table (the table starting at line 155), and a new
      `### Dependency Rationale Field` section placed immediately AFTER "Dependencies Field"
      (line 353) and before "Parent Task Field" — mirroring how `parent_task` is documented
      immediately after `dependencies` today. The section carries the field table, the
      absence-means-unlabelled rule, the renumber-survival note, and a pointer to
      `context/patterns/dependency-edge-rationale.md` for the vocabulary. Do NOT restate the
      semantic/serialization definitions here. *(completed)*
- [x] Add a one-line pointer to the canonical file in the EXISTING "Dependencies Field" section,
      so a reader who lands on `dependencies` finds the distinction without reading further.
      *(completed)*
- [x] Add a new numbered item to `agent-system/extensions/core/commands/todo.md`'s Step 5.7.7
      renumber checklist (lines 661-676), after the existing `parent_task` item 4: rewrite
      `dependency_rationale`'s KEYS, subtracting 1000 from any key whose integer value exceeds
      1000, leaving a key pointing at a task not being renumbered untouched. State why it is its
      own item rather than folded into item 3 (the keys are object keys, not array members),
      exactly as item 4 states its own reason. *(completed: added as item 5, renumbered the two
      trailing items to 6 and 7; no stale item-number references found elsewhere in the file)*
- [x] Run `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write`
      (`context/reference/state-management-schema.md` is a registered index entry whose
      `line_count` is 814 before this phase and will change). *(completed: 814 -> 854;
      state-schema.json also changed 718 -> 737; --check clean)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/context/schemas/state-schema.json
agent-system/extensions/core/scripts/validate-state.sh
agent-system/extensions/core/context/reference/state-management-schema.md
agent-system/extensions/core/commands/todo.md
agent-system/extensions/core/index-entries.json` is the covering check — `interface` rather than
`local` because the schema definition and the validator's field array are a two-file pair bound
by a drift assertion, which is a cross-file consistency a single-module check cannot see.

**Scope Hypothesis**: this phase asserts that `commands/todo.md` Step 5.7.7 is the ONLY site that
rewrites task numbers during a vault operation, and that `state-schema.json` +
`KNOWN_ENTRY_FIELDS` are the only two places a new entry field must be declared. Confirm at
implement time by grepping the source store for `parent_task` (the sibling field whose own
landing established both obligations) and checking that every hit is either one of the four files
this phase touches or a file that only READS the field; if a fifth declaration or renumber site
turns up, add it to this phase rather than deferring it.

**Files to modify**:

- `agent-system/extensions/core/context/schemas/state-schema.json` - new
  `definitions.projectEntry.properties.dependency_rationale`.
- `agent-system/extensions/core/scripts/validate-state.sh` - `KNOWN_ENTRY_FIELDS` gains
  `dependency_rationale`.
- `agent-system/extensions/core/context/reference/state-management-schema.md` - Project Entry
  Fields row, new `### Dependency Rationale Field` section, pointer in "Dependencies Field".
- `agent-system/extensions/core/commands/todo.md` - new Step 5.7.7 renumber item.
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: `line_count` for
  `reference/state-management-schema.md`.

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --only
  test-validate-state.sh` passes, including the schema-to-validator drift assertion. The suite is
  GREEN at the starting commit (`6863bdee2`), measured above, so this criterion is absolute.
- A hand-built fixture `state.json` entry carrying a well-formed `dependency_rationale` object
  draws no Check 4 unknown-field WARN from `bash
  agent-system/extensions/core/scripts/validate-state.sh <fixture>`.
- `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check` exits 0.
- `bash agent-system/extensions/core/scripts/verify-touched.sh <the five paths above>` is green.

---

### Phase 3: Make `--depends-on-add` Self-Labelling [COMPLETED]

**Goal**: The one programmatic edge-adding primitive records its own rationale, at zero caller
cost and with no new flag surface — so a serialization backfill is never again an unlabelled edge.

**Tasks**:

- [x] In `agent-system/extensions/core/scripts/update-task-status.sh`, extend the SINGLE existing
      `state-write.sh` invocation that the `--depends-on-add` union-merge rides inside so it also
      sets `dependency_rationale["<pred>"] = {"kind": "serialization"}` for each predecessor in
      the flag's array. Never a second write. Preserve an existing entry for a key rather than
      overwriting it, so a repeated call stays idempotent exactly as the `+= $dep | unique`
      union-merge already is. *(completed; also extended the --dry-run preview to render the
      same diff)*
- [x] Add a paragraph to the flag's own header-comment section (lines 134-206) recording that the
      flag now records `kind: serialization` for every edge it adds, that this is a CONSTANT
      rather than a caller argument because the flag IS the serializing-edge primitive by its own
      documented contract, and that a semantic edge is filed elsewhere — with a pointer to
      `context/patterns/dependency-edge-rationale.md`. Do not restate the vocabulary.
      *(completed)*
- [x] Add a case to `agent-system/extensions/core/scripts/tests/test-update-task-status.sh`:
      after a `--depends-on-add` call, the dependent's `dependency_rationale` carries one
      `{"kind": "serialization"}` entry per added predecessor and no entry for any other task;
      a second identical call leaves the object byte-identical (idempotence); `--dry-run` writes
      nothing. *(completed: extended Case 17c and 17h; full suite 85 passed, 0 failed)*
- [x] Confirm the write still passes the flag's MANDATORY WRITE-TIME CYCLE REFUSAL path
      unchanged — the scratch-copy `validate-state.sh --deep` run now sees the new field, which
      is why Phase 2's schema and `KNOWN_ENTRY_FIELDS` edits must already be landed. *(confirmed:
      Cases 17a/17b, the cycle-refusal cases, still pass against the extended write)*

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh <this
phase's two paths>` is the covering check — the edit is confined to one script plus its own
suite, changing no externally visible signature and adding no caller-facing flag.

**Files to modify**:

- `agent-system/extensions/core/scripts/update-task-status.sh` - the `--depends-on-add` write
  gains the rationale entries; header-comment section gains the recording paragraph.
- `agent-system/extensions/core/scripts/tests/test-update-task-status.sh` - new cases.

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --only
  test-update-task-status.sh` passes. The suite is GREEN at the starting commit (`6863bdee2`),
  measured above, so this criterion is absolute.
- `bash agent-system/extensions/core/scripts/verify-touched.sh <the two paths above>` is green.
- A manual `--dry-run` `--depends-on-add` call against a fixture prints the preview and leaves
  the fixture byte-identical.

---

### Phase 4: Advisory Key-Consistency Check in `validate-state.sh` [COMPLETED]

**Goal**: The one mechanical thing that keeps a hand-written `dependency_rationale` honest — a key
that names no live edge, or a `semantic` entry that names nothing consumed, is surfaced rather
than left to a future auditor.

**Tasks**:

- [x] Add a new WARN-only check to `agent-system/extensions/core/scripts/validate-state.sh`,
      placed with the existing advisory family (Checks 8-11) rather than among the hard-FAIL
      checks. It reports, per `active_projects[]` entry:
  - a `dependency_rationale` key that is not a member of that entry's own `dependencies[]`
    (an orphaned rationale, which is exactly what a missed vault renumber would produce);
  - a `kind` value outside the two-value enum;
  - a `kind: "semantic"` entry with an absent or empty `consumes` string — the mechanical half of
    dispatch Acceptance 2.
  *(completed, as Check 14, placed physically right after the project_number-uniqueness check,
  at the end of the base-mode check sequence — base mode, not --deep-only, since Phase 4's own
  verification criterion runs a plain `validate-state.sh` call)*
- [x] Write the check's PROMOTION CRITERION comment block in the same shape Checks 3/4 already
      use: state the concrete bar that would move it to hard-FAIL (every live repository's
      `active_projects[]` carrying a complete, orphan-free `dependency_rationale` for every
      `dependencies[]` member). *(completed)*
- [x] Do NOT report a `dependencies[]` member with no `dependency_rationale` entry. Absence means
      unlabelled by design (see Decisions); flagging it would make the check fire on every
      pre-existing edge in every repository and would contradict the field's own optionality.
      *(completed; C14e regression-guards this explicitly)*
- [x] Add cases to `agent-system/extensions/core/scripts/tests/test-validate-state.sh`: a
      well-formed object draws no finding; an orphaned key, an off-enum `kind`, and a `semantic`
      entry with empty `consumes` each draw exactly one WARN; an entry with no
      `dependency_rationale` at all draws none; `--strict` promotes each WARN to exit-blocking.
      *(completed: C14a-e plus C14-strict; full suite 103 passed, 0 failed)*

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh <this
phase's two paths>` is the covering check — the edit adds one self-contained advisory check to
one script plus its own suite, touching no other check's logic and no externally visible
signature.

**Files to modify**:

- `agent-system/extensions/core/scripts/validate-state.sh` - new advisory check plus its
  PROMOTION CRITERION comment block.
- `agent-system/extensions/core/scripts/tests/test-validate-state.sh` - new cases.

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --only
  test-validate-state.sh` passes. The suite is GREEN at the starting commit (`6863bdee2`),
  measured above, so this criterion is absolute.
- `bash agent-system/extensions/core/scripts/validate-state.sh specs/state.json` exits 0 against
  this repository's own live state file and reports no new WARN attributable to the new check
  (no live entry carries the field yet).
- `bash agent-system/extensions/core/scripts/verify-touched.sh <the two paths above>` is green.

---

### Phase 5: Point Every Authoring Site at the Canonical File [COMPLETED]

**Goal**: Dispatch Acceptance 1's second half — every site that declares or adds a
`dependencies[]` edge references the canonical file BY PATH and populates
`dependency_rationale` for any edge it writes, with no site restating the distinction.

**Tasks**:

- [x] `docs/reference/standards/multi-task-creation-standard.md`:
  - Component 4 (line 221, the SEMANTIC path): add a one-line pointer to
    `context/patterns/dependency-edge-rationale.md` plus the requirement that a declared edge name
    what is consumed and be recorded as `kind: semantic` with a `consumes` value. Extend the
    "Custom Dependency Input" interview shape (lines 238-245) so the consumed declaration, file,
    or source section is capturable from that path — per the research's Risk-2 mitigation, a
    naming requirement with no interview slot to carry it is un-populatable.
  - Component 4a (line 263, the SERIALIZATION path): add a one-line pointer plus the requirement
    that an auto-added overlap edge be recorded as `kind: serialization`.
  - The "Auto-Derived Dependency Annotation" rule (line 479): record that the `(auto: file
    overlap)` annotation is now ALSO persisted, as `kind: serialization` in
    `dependency_rationale`, rather than living only in the confirmation summary. Keep the
    confirmation-summary annotation exactly as it is.
  *(completed, including the External Dependencies question's matching extension)*
- [x] `context/patterns/multi-task-operations.md`, "File Footprint Overlap as a Serialization
      Edge" (line 612): add a pointer noting that the CONSUMER (wave assignment) stays
      rationale-blind by design — this is the one site where that fact is already stated and
      should stay — but that the edge-ADDING call records `kind: serialization`. One line; do not
      restate the vocabulary. *(completed)*
- [x] `agents/spawn-agent.md`: replace the independently-worded "Dependency reasoning" paragraph
      (line 84) with a pointer to the canonical file PLUS one retained inline checkable sentence
      (the pointer alone is not eagerly loaded — the file's Context References use `@`-imports
      while `patterns/file-footprint-overlap.md` is referenced by plain path). Connect the
      adjacent Component 4a file-overlap auto-add paragraph (lines 86-93) to the `serialization`
      kind explicitly, so the semantic and serialization halves are no longer stated back-to-back
      with no label. Add `dependency_rationale` to the per-proposed-task field table (lines
      75-83) so a spawned task carries it from creation. *(completed)*
- [x] `commands/task.md`: add the forward-looking note the research recommended — single-task
      creation has no dependency-declaration step today, and if a future revision adds one it must
      point at the canonical file. Do not add the interview. *(completed)*
- [x] `skills/skill-spawn/SKILL.md`: the state.json writes at lines ~391, ~414, and ~461-462
      populate `dependency_rationale` alongside `dependencies` — `kind: serialization` for a
      Component-4a overlap edge (the auto-add at lines ~309-311), `kind: semantic` with the
      consumed artifact for an edge the blocker analysis derived. *(completed: Stage 9.5's
      auto-add now also sets dependency_rationale[later][earlier]={"kind":"serialization"};
      Stage 11's write resolves it index->task-number alongside dependencies; Stage 13's
      parent-dependencies write records kind:semantic for every spawned child, since the parent
      genuinely consumes each child's resolution of its own blocker)*
- [x] `skills/skill-fix-it/SKILL.md`: the `dependencies` writes at lines ~321 and ~617 record the
      matching rationale entry. *(completed: both the Stage 8.2b draft illustration and the
      actual Step 9.1 write now carry dependency_rationale, kind:semantic, naming the learn-it
      task's investigation findings as what is consumed)*
- [x] `skills/skill-meta/SKILL.md`: the `external_dependencies` mapping at line ~140 records the
      matching rationale entry. *(completed; see DEVIATION note below — the actual write this
      forwards to lives in agents/meta-builder-agent.md, added to this phase's scope)*
- [x] Run `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write`
      (`context/patterns/multi-task-operations.md` is a registered index entry whose `line_count`
      is 691 before this phase and will change). *(completed: multi-task-operations.md and
      workflows/meta-interview.md both changed; --check clean)*
- [x] Confirm no site restates the distinction: each edit is a pointer plus at most one inline
      checkable sentence. A site that grew a second copy of the vocabulary violates dispatch
      Acceptance 1 and must be cut back. *(confirmed: every edit above points at the canonical
      file and states at most the asymmetric half relevant to that site, never the full
      vocabulary)*

**DEVIATION (recorded, not deferred — per this phase's own Scope Hypothesis instruction to add
rather than defer an eighth writer found at implement time)**: re-running the writer grep found
TWO sites beyond the seven above:
- `agents/meta-builder-agent.md` is the ACTUAL write site `skill-meta/SKILL.md`'s
  `external_dependencies` line only forwards data into — added to scope: its "Merge
  dependencies" pseudocode and `state-write.sh` call now resolve and write
  `dependency_rationale` alongside `dependencies`, fed by a new parallel
  `dependency_rationale{}` capture threaded through `context/workflows/meta-interview.md`'s
  Stage 2 (Question 5/5b, extended to ask what each edge consumes) and Component 4a's auto-add
  (now `kind: serialization`).
- `agents/roadmap-agent.md` adds edges exclusively via `update-task-status.sh
  --depends-on-add`/`edge_only` — given a pointer plus an explicit documented limitation: its
  sole write path records `kind: serialization` unconditionally even when its own "Deciding
  Edges" judgment is genuinely semantic, since `edge_only` carries no path to name a consumed
  artifact. Accepted as a known constraint (consistent with Decisions' rejection of a new
  `--depends-on-add` flag surface), not fixed by inventing a second write path.

**Timing**: 2 hours

**Depends on**: 2, 3, 4

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh <this
phase's eight paths>` is the covering check — every edit is a prose pointer plus one regenerated
`line_count`, with no behavioral surface and no cross-cutting symbol touched.

**Scope Hypothesis**: this phase asserts that the authoring-site set is exactly these seven files
(`multi-task-creation-standard.md`, `multi-task-operations.md`, `spawn-agent.md`, `task.md`,
`skill-spawn/SKILL.md`, `skill-fix-it/SKILL.md`, `skill-meta/SKILL.md`) and that
`agents/reviser-agent.md` is correctly EXCLUDED because its "adjust dependencies" language at
Stage 5a refers to a plan's internal phase ordering, not a cross-task `dependencies[]` edge in
`specs/state.json`. Confirm at implement time by re-running the writer grep over
`agent-system/extensions/core/{docs,context,agents,commands,skills,scripts}` for `dependencies`
and `depends-on-add`, and check every hit against this list; add any eighth writer found to this
phase rather than deferring it. Note that the exclusion of `reviser-agent.md` concerns a
cross-task state.json edge only — nothing in this phase's task list requires editing that file,
so the exclusion and the task list are consistent.

**Files to modify**:

- `agent-system/extensions/core/docs/reference/standards/multi-task-creation-standard.md` -
  Component 4 pointer + interview-shape extension; Component 4a pointer; annotation-rule note.
- `agent-system/extensions/core/context/patterns/multi-task-operations.md` - one-line pointer in
  the serialization-edge section.
- `agent-system/extensions/core/agents/spawn-agent.md` - pointer + retained inline sentence;
  serialization label on the 4a paragraph; field-table row.
- `agent-system/extensions/core/commands/task.md` - forward-looking note.
- `agent-system/extensions/core/skills/skill-spawn/SKILL.md` - rationale written alongside
  `dependencies`.
- `agent-system/extensions/core/skills/skill-fix-it/SKILL.md` - rationale written alongside
  `dependencies`.
- `agent-system/extensions/core/skills/skill-meta/SKILL.md` - rationale written alongside
  `external_dependencies`.
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: `line_count` for
  `patterns/multi-task-operations.md` and `workflows/meta-interview.md`.
- `agent-system/extensions/core/agents/meta-builder-agent.md` - DEVIATION addition: the actual
  `dependency_rationale` write site for /meta-created tasks (resolves and writes it alongside
  `dependencies` in Interview Stage 6).
- `agent-system/extensions/core/context/workflows/meta-interview.md` - DEVIATION addition:
  Stage 2 Question 5/5b extended to capture `consumes`; Component 4a's auto-add now also records
  `kind: serialization`; new `dependency_rationale{}` in the Stage 3 Capture Summary.
- `agent-system/extensions/core/agents/roadmap-agent.md` - DEVIATION addition: pointer plus a
  documented known-limitation note on its `edge_only`-only write path.

**Verification**:

- `grep -rn 'dependency-edge-rationale.md' agent-system/extensions/core/` returns a hit in each of
  the seven authoring sites plus `reference/state-management-schema.md` (from Phase 2),
  `scripts/update-task-status.sh` (from Phase 3), and the two DEVIATION sites
  (`agents/meta-builder-agent.md`, `agents/roadmap-agent.md`). CONFIRMED: 15 files matched.
- No site contains a second definition of the semantic/serialization distinction: read each
  changed hunk and confirm it is a pointer plus at most one inline checkable sentence. CONFIRMED.
- `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check` exits 0.
  CONFIRMED.
- `bash agent-system/extensions/core/scripts/verify-touched.sh <the eight paths above plus the
  three DEVIATION paths>` is green except one expected, self-resolving finding: gate3
  (`check-extension-docs.sh`, inside `test-verify-deploy-context-budget.sh`'s own baseline
  fixture) reports deployed/source drift on `scripts/validate-state.sh` — Phase 4's edit,
  undeployed until Phase 6 per this plan's own Deploy Ordering section; recorded as a
  non-blocking issue, not a regression in this phase's own edits (101 of 101 OTHER suites in
  that run passed; no other Phase 1-4-edited script was flagged).
- `bash agent-system/extensions/core/scripts/check-task-references.sh` reports no new finding.
  CONFIRMED: 0 occurrences.

---

### Phase 6: Redeploy and Close [COMPLETED]

**Goal**: Land the source-store changes into the deployed `.claude/` tree via the sanctioned
deploy path, and confirm every acceptance criterion against the deployed result.

**Tasks**:

- [x] Redeploy via the bounded-wait idiom from the dispatch's EDIT TARGET section: `timeout 540
      bash .claude/scripts/deploy-headless.sh`, with the Bash tool `timeout` raised to 600000.
      Never hand-patch a deployed file. *(completed)*
- [x] Read the deploy's `RESULT=` line. `landed_verify_red` is NOT acceptable: the deploy
      succeeded but the tree failed its own fast-gate battery. Fix the flagged source-store issues
      and redeploy rather than accepting a landed-but-red deploy.
      *(deviation: altered — `RESULT=landed_verify_red`, 1 of 41 checks failed: gate 24
      `lint-dead-command-recommendations.sh`, 99 pre-existing violations across 30 files.
      Confirmed via `git show` against the starting commit that every violation inside this
      task's 15 edited files is pre-existing content this task never wrote, and
      `scripts/tests/known-failures.txt` already records gate 24 as a standing, owned-elsewhere
      defect. Treated as baseline-relative per plan-format.md's rule for a gate not green at the
      starting commit: zero new gate-24 findings from this task. Not re-deployed again — the
      deploy itself landed correctly (every edited file verified byte-identical, source vs.
      deployed). Recorded via issue-record.sh.)*
- [x] Confirm the deploy landed the new context file at
      `.claude/context/patterns/dependency-edge-rationale.md` and registered it in
      `.claude/context/index.json`. *(completed: confirmed present, byte-identical to source,
      and indexed)*
- [x] Run the scoped touched-path check over every path this task touched: `bash
      .claude/scripts/verify-touched.sh <every path from Phases 1-5>`. The COMPLETE gate set is
      deferred to the orchestration close (`context/contracts/batch-gate-stage.md`'s
      once-per-invocation batch gate stage) — this phase does NOT invoke the full battery
      independently. *(completed: 101 suites selected, 101 passed, 0 failed; the same
      pre-existing gate-24-dependent suite — test-verify-deploy-context-budget.sh — surfaced
      again, for the same already-documented reason)*
- [x] Walk the four dispatch acceptance criteria explicitly and record the verdict for each:
      (1) distinction stated once and referenced by path from every authoring site; (2) semantic
      edge requires naming the consumed declaration/file/source section at filing time;
      (3) `[HOLD]`-transitivity cost recorded as the stated reason for the check; (4) every cited
      path, heading, and quoted line re-verified (the Premise Re-Validation table above is the
      record; confirm it still holds after five phases of edits).
      *(completed — see "## Acceptance Criteria Verdicts" below)*
- [x] Record any issue or win via `bash .claude/scripts/issue-record.sh` as it arises, per the
      dispatch's Issue Log section. *(completed throughout all six phases)*

**Timing**: 1 hour

**Depends on**: 1, 2, 3, 4, 5

**Verification Tier**: full

**Commit Mode**: per-substep

**Files to modify**:

- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`.
- `agent-system/extensions/core/index-entries.json` - `deploy-headless.sh` runs
  `generate-context-line-counts.sh --write` itself before every deploy, so this file may be
  rewritten by the deploy.

**Verification**:

- The deploy reports `RESULT=landed` (not `landed_verify_red`, not a failure). *(VERDICT:
  reports `landed_verify_red`; treated as baseline-relative — see Phase 6's own task-list
  annotation above for the full account. Zero new findings attributable to this task.)*
- `.claude/context/patterns/dependency-edge-rationale.md` exists and matches the source-store
  file; `.claude/context/index.json` carries its entry. CONFIRMED.
- `bash .claude/scripts/verify-touched.sh <every path from Phases 1-5>` is green. The complete
  gate set is explicitly DEFERRED to the orchestration close, per plan-format.md's Verification
  Tiers section — this phase's own in-dispatch obligation is the scoped check plus this deferral,
  never an independent full-battery invocation. CONFIRMED: 101 of 101 suites passed; the sole
  cross-cutting finding is the same pre-existing gate-24 condition.
- All four dispatch acceptance criteria recorded as met, each with its own evidence line. See
  "## Acceptance Criteria Verdicts" below.

---

## Acceptance Criteria Verdicts

1. **The semantic/serialization distinction is stated once in a single canonical location and
   referenced by path from every authoring site that declares or adds an edge, never restated at
   each site.** MET. Stated once in
   `agent-system/extensions/core/context/patterns/dependency-edge-rationale.md`. 15 files in the
   source store reference it by path (`grep -rl 'dependency-edge-rationale.md'
   agent-system/extensions/core/`): the 7 planned authoring sites, 2 additional authoring sites
   found at implement time (`agents/meta-builder-agent.md`, `agents/roadmap-agent.md`), the
   schema/doc/validator/write-primitive sites from Phases 2-3, the canonical file's own
   self-reference, and `index-entries.json`'s path string. Every edit was a pointer plus at most
   one inline checkable sentence — no site grew a second copy of the vocabulary.
2. **The authoring path for a semantic edge requires naming the consumed declaration, file, or
   source section at the point the edge is filed.** MET. Every interview-shaped authoring site
   (multi-task-creation-standard.md Component 4, meta-interview.md's Question 5/5b,
   spawn-agent.md's Dependency reasoning, skill-fix-it's learn-it/fix-it pairing) now requires
   naming what is consumed, persisted as `dependency_rationale[pred].consumes`. Mechanically
   checked (WARN-level, not schema-blocking, per Decisions) by `validate-state.sh`'s Check 14: a
   `kind: semantic` entry with an absent or empty `consumes` draws a named finding.
3. **The `[HOLD]`-transitivity cost is recorded as the stated reason for the check.** MET. Stated
   in `dependency-edge-rationale.md`'s "Why the Check Belongs at Filing Time" section.
4. **Re-verify every file path, section heading, and quoted line cited above against the tree as
   it then stands rather than trusting this description.** MET. The Premise Re-Validation table
   above (plan-authoring time) was re-spot-checked after all five edit phases: Component 4/4a
   line numbers, the Auto-Derived Dependency Annotation rule, `parent_task`'s sibling-field
   precedent, and `KNOWN_ENTRY_FIELDS`'s pre-edit array all matched. No cited claim was found
   stale.

---

## Testing & Validation

- [x] `test-validate-state.sh` passes, including the schema-to-validator drift assertion and the
      new advisory-check cases (absolute criterion; suite measured GREEN at `6863bdee2`).
      *(103 passed, 0 failed)*
- [x] `test-update-task-status.sh` passes, including the new `--depends-on-add` rationale and
      idempotence cases (absolute criterion; suite measured GREEN at `6863bdee2`). *(85 passed,
      0 failed)*
- [x] `generate-context-line-counts.sh --check` exits 0 after every phase that touches a
      registered `context/**` file. *(clean after every phase)*
- [x] `validate-state.sh` against this repository's own live `specs/state.json` exits 0 with no
      new WARN from the new check. *(confirmed)*
- [x] A fixture entry carrying a well-formed `dependency_rationale` object validates against
      `state-schema.json` and draws no unknown-field WARN. *(confirmed, Phase 2 fixture and
      Phase 4's C14a)*
- [x] `verify-touched.sh` green over each phase's own `Files to modify` set. *(green for Phases
      1-5; Phase 6's own run surfaced only the pre-existing gate-24 finding, see Phase 6 above)*
- [x] `deploy-headless.sh` reports `RESULT=landed`. *(DEVIATION: reports `landed_verify_red` for
      a pre-existing, already-documented, unrelated reason — see Phase 6's task-list annotation)*
- [x] `check-task-references.sh` reports no new finding (every edit lands under
      `agent-system/extensions/**`, outside the `specs/**` exemption). *(0 occurrences)*
- [x] The complete gate set is discharged at the orchestration close, not inside any phase.
      *(honored throughout — no phase ran an independent full battery)*

## Artifacts & Outputs

- `agent-system/extensions/core/context/patterns/dependency-edge-rationale.md` (new canonical
  file), deployed to `.claude/context/patterns/dependency-edge-rationale.md`.
- A `dependency_rationale` field modelled in `context/schemas/state-schema.json`, accepted by
  `scripts/validate-state.sh`, documented in `context/reference/state-management-schema.md`,
  renumber-safe via `commands/todo.md` Step 5.7.7, written by
  `scripts/update-task-status.sh --depends-on-add` and by the three SKILL.md creation writers.
- A new advisory check in `scripts/validate-state.sh` with its PROMOTION CRITERION block.
- Pointers from seven authoring sites, with no site restating the distinction.
- An implementation summary at `specs/438_dependency_edge_rationale_semantic_check/summaries/`.

## Rollback/Contingency

- Every phase is independently revertible by file: the plan adds a new context file, one new
  schema property, one new validator check, one new array member, prose pointers, and an
  augmented write inside an existing `state-write.sh` invocation. Nothing is deleted and nothing
  changes an existing field's shape, so a per-phase `git revert` of that phase's commit restores
  the prior behavior exactly.
- Before any risky step, take a NON-REVERTING defensive checkpoint: `bash
  .claude/scripts/git-snapshot.sh 438 --no-revert`. Do NOT use the default reverting form — a
  concurrent sibling (task 580) is live in this same working tree, and the dispatch's Territory
  block forbids the reverting default.
- If Phase 2's schema edit turns out to break a consumer this plan did not find, the field is
  optional and nothing reads it: revert Phase 2 through Phase 5's rationale-writing hunks and keep
  Phase 1's canonical file, which alone satisfies dispatch Acceptance criteria 1-3. That degraded
  outcome is the prose-only Option B the research rejected — acceptable as a fallback, not as the
  target.
- If `deploy-headless.sh` reports `landed_verify_red`, fix the flagged source-store issues and
  redeploy. Never hand-patch a deployed file under `.claude/**` to make a gate pass.
