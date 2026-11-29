# Research Report: Task #438

**Task**: 438 - Dependency edge rationale semantic check
**Started**: 2026-11-28
**Completed**: 2026-11-28
**Effort**: medium (prose/doc changes across 4-6 authoring sites; no schema change recommended)
**Dependencies**: None
**Sources/Inputs**: Codebase (`agent-system/extensions/core/**`), BimodalLogic source record
(`/home/benjamin/Projects/BimodalLogic/specs/archive/811_ladder_periodicity_dependency_edge_recut/issues.jsonl`,
`specs/state.json`, `specs/archive/state.json`)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The source incident re-verifies cleanly against the live BimodalLogic tree: the refuted edge
  (task 809 -> 734) is gone (809's `dependencies` is now `[805]`), the 807 -> 809 serialization
  edge survives, and 734 is still `[HOLD]` — the dispatch's SCOPE NOTE holds; no edge re-fix is
  needed.
- The semantic/serialization distinction genuinely has no persisted home today: `dependencies[]`
  is a flat array of task-number integers everywhere it is written or read, and the only place
  a "why" is ever rendered (`(auto: file overlap)` / `(auto: edge added)`) is a human-facing
  Component 7 confirmation-summary string that is never written back to `specs/state.json`.
- Reshaping `dependencies[]` itself (e.g. to an array of `{task, kind}` objects) would touch 11
  production scripts that currently treat it as a flat integer array via shape-sensitive jq
  (`map(tostring)`, `index($cnum)`, `+= $dep | unique`, self-reference `index($e.project_number)`)
  plus `state-schema.json`'s `additionalProperties: false` definition and ~20 test files. This
  is a real, non-trivial migration cost.
- **Recommendation for the open design question**: do NOT reshape `dependencies[]`. Add a new,
  **additive, optional sibling field** (e.g. `dependency_rationale`, an object keyed by
  stringified predecessor task number) that records the discriminator and, for a semantic edge,
  the consumed declaration/file/source-section. This is zero-breakage for all 11 current
  consumers (none of which need to read the new field) and is the standard low-cost pattern this
  schema already uses for metadata that doesn't participate in dependency-graph traversal (see
  `parent_task`, which is deliberately a field *beside* `dependencies`, not folded into it).
  Prose-only is rejected as insufficient: the whole failure mode in the source incident was that
  nothing persisted past the confirmation-summary turn, so a later audit (months on, in a
  different session) had to re-derive the answer from scratch instead of reading it.
- Found a fourth authoring site the dispatch's own enumeration doesn't name:
  `agents/spawn-agent.md` already requires dependency reasoning ("state WHY task B depends on
  task A... about implementation details... NOT just 'A must be done first'") — this is a
  pre-existing, unreferenced precedent for point 2 that the new canonical doc should absorb and
  every site (including this one) should point at, rather than each restating its own version of
  "say why."

## Context & Scope

Researched the authoring-path guidance gap named in the dispatch: a `dependencies[]` edge
carries two unrelated rationales (semantic consumption vs. file-overlap serialization) with no
way to tell them apart after the fact, which let a spurious semantic edge (task 809 -> 734 in
the BimodalLogic repository) silently strand two transitively-blocked tasks behind an
external `[HOLD]` for a full batch run. The scope is guidance — updating the authoring-site
documentation that governs how `dependencies[]` edges get declared — not re-fixing the
already-corrected BimodalLogic edges (confirmed untouched; see Findings below).

## Findings

### Source-Record Re-Verification (dispatch Acceptance criterion 4)

Re-checked every claim in the dispatch's SOURCE RECORD and SCOPE NOTE against the live
BimodalLogic tree rather than trusting the dispatch's own 42-day-old description:

- `specs/811_ladder_periodicity_dependency_edge_recut/` is now archived at
  `specs/archive/811_ladder_periodicity_dependency_edge_recut/issues.jsonl`. The named entry
  (`iss_1792217671298_27DB6g`, class `dependency-modeling`, severity `costly`) is present
  verbatim and its `what_happened` text matches the dispatch's SOURCE RECORD summary almost word
  for word (disjoint `FormalSystem` subtrees, no cross-reference under
  `specs/evidence/seam-gluing-ray-product/`, R2-route Handbook sections 809 never consumes).
- `specs/archive/state.json`'s `completed_projects[]` entry for `project_number: 809` has
  `dependencies: [805]` — the 734 edge is gone, confirming the SCOPE NOTE's "809's dependencies
  are now `[805]`" claim.
- The same archive entry for `project_number: 807` has `dependencies: [809]` — the serialization
  edge survives, confirming "the 807 -> 809 serialization edge is preserved."
- `specs/state.json`'s `active_projects[]` entry for `project_number: 734` has `status: "hold"`,
  confirming "task 734's hold, probe and report are untouched."

No corrective work is needed or attempted in BimodalLogic; this task's edit target is the
authoring guidance in this repository's source store only, per the dispatch's EDIT TARGET and
SCOPE NOTE.

### Where the Two Rationales Currently Live, and Where the Distinction Is Lost

Three authoring-adjacent sites each state part of the distinction, confirming the dispatch's
own citations exactly as given, with current line numbers:

1. `docs/reference/standards/multi-task-creation-standard.md`:
   - **Component 4** ("Dependency Declaration", lines 221-261) is the SEMANTIC path: an
     interactive interview ("Do any tasks depend on others?") with no requirement to name what
     is consumed.
   - **Component 4a** ("File Footprint Capture and Overlap Detection", lines 263-316) is the
     SERIALIZATION path: a fully automatic, non-semantic edge added whenever two proposed
     tasks' `file_scope` arrays overlap, explicitly described as deriving from "file footprint
     alone."
   - **Component 7**'s confirmation-summary table (lines 443-485) is the only place the two are
     ever visually distinguished: a Component-4a-added edge is annotated `(auto: file overlap)`
     in the Dependencies cell; a Component-4b `overlaps-open` edge gets `(auto: edge added)` in
     the Backlog Check column. Both annotations are rendered **once**, in a confirmation
     message shown to a human before task creation, and **never written into `specs/state.json`**
     — confirmed by inspecting every production write site below.
2. `context/patterns/multi-task-operations.md`'s "File Footprint Overlap as a Serialization
   Edge" section (lines 612-655) states flatly: "Wave assignment... treats any `dependencies[]`
   edge as a serialization constraint" — i.e. the *consumer* side (orchestrator wave
   computation) is rationale-blind by design; it does not need to know which kind an edge is,
   which is exactly why nothing forces the kind to be recorded.
3. `context/reference/state-management-schema.md`'s "Dependencies Field" section (lines 353-371)
   documents `dependencies` with only "Task numbers that must complete before this task can
   start" — no rationale slot at all. The serializing-edge *derivation* is described one section
   later, under "File Scope Field" (lines 427-ff), confirming the dispatch's claim that the two
   conventions are split across sections of the same schema doc with nothing tying them together
   as a single, nameable distinction.

### A Fourth, Previously Un-Cited Authoring Site: `spawn-agent.md`

`agents/spawn-agent.md` (the agent behind `/spawn`, which researches a blocker and proposes new
tasks to unblock it) already contains a "Dependency reasoning" requirement (line 84):

> For each dependency, explicitly state WHY task B depends on task A. The reason must be about
> implementation details (what choices/decisions from A affect how B is done), not just "A must
> be done first".

This is independently-evolved, unreferenced-elsewhere prose that already does roughly what
dispatch point 2 asks for (name what's consumed, reject lexical/topical proximity as a
justification) — but it: (a) is not connected to the semantic/serialization vocabulary at all
(spawn-agent's own file_scope-overlap auto-add, lines 89-90, is the *serialization* half, stated
right next to the *semantic* reasoning requirement with no label distinguishing them); (b) is
scoped only to spawn-agent's own proposal rendering, not persisted into `state.json` either; (c)
is a second, independently-worded copy of the "name the why" idea that the new canonical doc
should absorb by reference rather than leaving as a third free-standing restatement alongside
Component 4 and Component 4's own guidance.

### Single-Task Creation (`/task`) Has No Dependency-Declaration Step At All

`commands/task.md`'s "Create Task Mode" (lines 44-226) never mentions `dependencies` — a single
`/task "description"` invocation has no interview step for declaring a dependency on an
existing task. This means a `dependencies[]` edge on a singly-created task (if any) is either
hand-specified by the task description itself, or added later via a plan/revise path or an
operator-run `--depends-on-add`. The dispatch's "task creation and any plan/revise path that
adds an edge" framing is correctly broad: it is not only the multi-task Component 4/4a machinery
that needs the canonical pointer, but any site capable of writing a `dependencies[]` edge,
including a currently-silent one like `/task`'s single-creation path (where, today, no guidance
exists to extend regardless of distinction).

### `reviser-agent.md`'s "dependencies" Language Is a Different Concept, Not a Gap of This Kind

`agents/reviser-agent.md` (Stage 5a, lines 72-93) mentions "Adjust dependencies if new
information changes the order" and "Rebuild dependency analysis / wave table" — but cross-
checking against the rest of the file (dependency-adjustment language appears only inside plan
synthesis, and line 111/268 explicitly state state.json/TODO.md writes happen in the skill's
postflight, never in the agent itself) shows this refers to a plan's **internal phase ordering**
within one task's own plan document, not a cross-task `dependencies[]` edge in `specs/state.json`.
This is not a second instance of the same bug class and does not need the same fix — flagging it
here only so a future reader does not mistake the surface-level keyword match for another
authoring site that silently adds state.json edges.

### Cost of the Two Candidate Resolutions to the Open Design Question

The dispatch deliberately leaves open whether point 1 (two rationales, one field) should be
closed with prose alone or with a recorded discriminator that survives into `state.json`, and
asks that the ruling be made "from the measured cost of each option against the number of
consumers that read `dependencies[]`." Measured:

**Option A — reshape `dependencies[]` itself** (e.g. `[{"task": 734, "kind": "semantic",
"consumes": "..."}]` in place of `[734]`): touches every one of the 11 production scripts found
to read `.dependencies` directly via jq with flat-integer-array-shaped expressions:
`generate-task-order.sh`, `generate-todo.sh`, `update-task-status.sh`,
`orchestrate-batch-admit.sh`, `orchestrate-cycle-plan.sh`, `orchestrate-predispatch-review.sh`,
`orchestrate-suggest-next-batch.sh`, `orchestrate-triage-classify.sh`, `roadmap-integration.sh`,
`validate-state.sh`, and `scripts/lib/file-scope-overlap.sh`. Concrete shape-sensitive
expressions that would break: `map(tostring) | join(",")` (TODO.md rendering, twice),
`index($cnum)` / `index($e.project_number)` (overlap and self-reference detection),
`+= $dep | unique` (the `--depends-on-add` write itself), and the dangling-predecessor scan in
`orchestrate-cycle-plan.sh`. Also requires a `state-schema.json` definition change (currently
`additionalProperties: false`-governed array-of-integers) and touches an estimated 20+ test
files that assert on the current shape. **This is the expensive option** and is not recommended.

**Option B — prose only, no persisted field**: zero schema/script cost, but does not close the
actual failure mode. The source incident's own entry says the spurious edge survived
undetected because nothing short of a full re-investigation at batch-conclusion time could tell
a semantic edge from a serialization one — exactly the gap prose closes only going forward, at
authoring time, for an author who reads and follows it. It gives a future auditor (a different
session, months later, exactly the position task 811's investigation was actually in) nothing
new to read off the record itself. **Rejected as incomplete** given the stated reason-for-
guidance is explicitly the invisibility of the failure until batch-conclusion (dispatch point 3).

**Option C — additive sibling field, `dependencies[]` unchanged** (recommended): add a new,
optional, per-task object field — e.g. `dependency_rationale: {"734": {"kind": "serialization"}}`
or, for a semantic edge, `{"kind": "semantic", "consumes": "<declaration/file/section>"}` — keyed
by stringified predecessor task number, written only by whichever authoring site adds the edge
(Component 4's interview result, Component 4a's auto-add, `spawn-agent.md`'s proposal, or a
manual `--depends-on-add` call) and read only by a future auditor or lint, never by wave
computation. This is a **zero-breakage** addition: none of the 11 production consumers above
touch a field they don't already read, so none require any code change. The cost is bounded to:
(i) one new entry in `state-schema.json`'s `definitions.projectEntry.properties` (and
`additionalProperties: false` already means an *unlisted* field is rejected, so this is a
required, not optional, one-line addition for the field to validate at all); (ii) one addition to
`validate-state.sh`'s `KNOWN_ENTRY_FIELDS`; (iii) a decision (left to the plan phase) on whether
`--depends-on-add` gains an optional rationale argument or whether only the interactive/
automatic authoring sites populate it. This mirrors the existing `parent_task` field precedent:
`state-management-schema.md`'s own text states `parent_task` is "explicitly distinct from
`dependencies[]`" and "absent from the Kahn-algorithm dependency-wave computation entirely" —
the schema already has exactly one precedent for a sibling field that augments a `dependencies`-
adjacent edge without living inside the array itself.

## Recommendations

1. **Create one new canonical file**, `context/patterns/dependency-edge-rationale.md` (sibling
   to `context/patterns/file-footprint-overlap.md` and `context/patterns/backlog-reconciliation.md`,
   which already serve the identical "define once, reference by path from every authoring site"
   role for the same Component-4a/4b machinery). It should state, in full:
   - The two-rationale vocabulary (semantic vs. serialization) as two named, mutually exclusive
     kinds a `dependencies[]` edge can carry.
   - The checkability requirement: a semantic edge must name the specific declaration, file, or
     source section consumed — lexical/topical proximity is explicitly insufficient, with the
     734/809 "shared vocabulary, different objects" case named as the generalizable failure
     mode (SH1 witnessing vs. definability-fixpoint self-reference, same prose, different
     fixtures).
   - The asymmetry reversal: over-declare `file_scope` (false positive costs one wave), but
     under-assert a semantic edge (false positive costs a hold-transitive stall discovered only
     at batch conclusion) — stated as two different directions explicitly, not implied from one
     shared sentence.
   - The `[HOLD]`-transitivity cost as the explicit, stated reason the check belongs at filing
     time, not deferred to an audit.
   - The resolved design-question answer (Option C above): the `dependency_rationale` sibling
     field's shape, its optionality, and the explicit statement that `dependencies[]`'s own
     array-of-integers shape is unchanged and remains what every consumer script reads for
     ordering.
2. **Point every current authoring site at the new file by path, deleting duplicated
   restatement**:
   - `multi-task-creation-standard.md` Component 4 (semantic) and Component 4a (serialization) —
     each gets a one-line pointer plus the requirement to populate `dependency_rationale` for any
     edge it adds.
   - `multi-task-operations.md`'s "File Footprint Overlap as a Serialization Edge" section — add
     a pointer noting that the *consumer* (wave assignment) stays rationale-blind by design, but
     the *edge-adding* call (`--depends-on-add`, cross-batch backfill) should populate the new
     field as `kind: serialization`.
   - `state-management-schema.md`'s "Dependencies Field" section — document the new
     `dependency_rationale` sibling field immediately after it (mirroring how `parent_task` is
     documented immediately after `dependencies` today), with a pointer to the canonical file
     rather than restating the vocabulary.
   - `agents/spawn-agent.md`'s "Dependency reasoning" paragraph (line 84) — replace the
     independently-worded restatement with a pointer to the canonical file, and connect its
     existing file_scope-overlap auto-add (lines 89-90) to the `serialization` kind explicitly
     so the two are no longer stated back-to-back with no label.
   - `commands/task.md` — note (even though single-task creation has no dependency interview
     today) that if a future revision adds one, it must point at the canonical file; this task's
     own scope does not require adding the interview itself.
3. **Leave `scripts/update-task-status.sh --depends-on-add`'s JSON-array-of-numbers contract
   unchanged** for the required path (ordering), and treat an optional second argument or a
   paired `--depends-on-add-rationale` flag as a plan-phase implementation decision, not a
   research-phase ruling — the measured cost above only needs to establish that the *array
   itself* must not change shape, not pre-design the flag surface.
4. **Do not touch BimodalLogic.** The corrective edge change there is already landed and
   verified above; this task's deliverable is the authoring guidance in
   `agent-system/extensions/core/` only.

## Decisions

- **Resolved the dispatch's OPEN DESIGN QUESTION**: an additive `dependency_rationale` sibling
  field (Option C) is the correct target, not a `dependencies[]` reshape (Option A, rejected on
  measured 11-production-script + schema + ~20-test-file cost) and not prose-only (Option B,
  rejected as failing to close the actual persistence gap the incident exposed).
- **Scope boundary confirmed**: this task touches only `agent-system/extensions/core/` authoring
  guidance; the BimodalLogic edges are independently re-verified as already correct and are
  explicitly out of scope per the dispatch's SCOPE NOTE.
- **New canonical file sited at `context/patterns/dependency-edge-rationale.md`**, matching the
  existing sibling convention (`file-footprint-overlap.md`, `backlog-reconciliation.md`) rather
  than `context/standards/`, since those two patterns files are the direct precedent for exactly
  this "define the Component-4/4a-adjacent rule once" role.

## Risks & Mitigations

- **Risk**: a plan that implements Option C without updating `state-schema.json`'s
  `additionalProperties: false` definition will have every write silently rejected or every
  validate-state.sh run WARN. **Mitigation**: the plan phase must include the schema-definition
  edit as a first-class phase step, not an afterthought, mirroring how `parent_task` landed with
  its own schema entry.
- **Risk**: adding a rationale-naming requirement to Component 4's interactive interview without
  updating the interview's own JSON question/option shapes (lines 225-255) leaves the new field
  un-populatable from that path. **Mitigation**: the plan phase should extend the "Custom
  Dependency Input" interview shape to optionally capture the consumed declaration/file/section
  text, not just the dependency's target task number.
- **Risk**: `spawn-agent.md`'s existing "Dependency reasoning" prose is already load-bearing
  (agents read and follow it today); replacing it with a bare pointer rather than inlining the
  checkable requirement could regress compliance if the pointed-to file is not loaded in that
  agent's context at the relevant stage. **Mitigation**: verify at plan/implement time whether
  `agents/spawn-agent.md` eagerly loads context files or only on-demand, and if on-demand, keep a
  short restated checkable summary inline alongside the pointer (same pattern
  `multi-task-operations.md` already uses when it both points at and briefly restates
  `file-footprint-overlap.md`'s rule).

## Context Extension Recommendations

- **Topic**: per-edge dependency rationale/provenance.
- **Gap**: `context/reference/state-management-schema.md` documents `dependencies` and
  `file_scope` as the only two fields touching the dependency graph; there is no existing
  context file describing *why* an edge was added, only *that* one exists and *how* it affects
  wave computation.
- **Recommendation**: the new `context/patterns/dependency-edge-rationale.md` file recommended
  above closes this gap; no additional context file is needed beyond it and the schema-doc
  cross-reference named in Recommendations item 2.

## Appendix

- Search queries / commands used: `grep -rn` over
  `agent-system/extensions/core/{docs,context,agents,commands,scripts}` for `dependencies`,
  `depends-on-add`, `depends on`; `jq` queries against both the live BimodalLogic
  `specs/state.json` and `specs/archive/state.json` for `project_number` 734/807/809; direct
  read of the BimodalLogic `issues.jsonl` entry named in the dispatch.
- Key files read: `docs/reference/standards/multi-task-creation-standard.md` (Components 0, 4,
  4a, 4b, 7), `context/patterns/multi-task-operations.md` (Intra-Batch Dependency Resolution,
  File Footprint Overlap as a Serialization Edge), `context/reference/state-management-schema.md`
  (Dependencies Field, Parent Task Field, File Scope Field, Retired Top-Level Fields,
  Unknown-field enforcement posture), `scripts/update-task-status.sh` (`--depends-on-add` header
  comment), `agents/spawn-agent.md`, `agents/reviser-agent.md`, `agents/planner-agent.md`,
  `commands/task.md`.
- External repository paths read (read-only, no edits):
  `/home/benjamin/Projects/BimodalLogic/specs/archive/811_ladder_periodicity_dependency_edge_recut/issues.jsonl`,
  `/home/benjamin/Projects/BimodalLogic/specs/state.json`,
  `/home/benjamin/Projects/BimodalLogic/specs/archive/state.json`.
