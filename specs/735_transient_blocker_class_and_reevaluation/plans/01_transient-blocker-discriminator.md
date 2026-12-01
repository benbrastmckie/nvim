# Implementation Plan: Task #735

- **Task**: 735 - Distinguish a transient blocker from a permanent one instead of length-counting both
- **Status**: [IMPLEMENTING]
- **Effort**: 7.75 hours
- **Dependencies**: 473 (completed), 518 (completed), 556 (completed), 577 (completed)
- **Research Inputs**: specs/735_transient_blocker_class_and_reevaluation/reports/01_transient-blocker-reevaluation.md
- **Artifacts**: plans/01_transient-blocker-discriminator.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `0a1e70123`

## Overview

A `blockers[]` entry gains one new optional field, `clears_when`: a non-empty array of bounded,
enumerated, read-only predicate objects stating the condition whose satisfaction means the
blocker no longer holds. `orchestrate-triage-classify.sh`'s `partial` branch re-evaluates those
predicates at classification time and withdraws every entry whose predicate set is satisfied
from the effective blocker count, routing the task to `implement` instead of `needs_human`. The
discriminator is therefore not an author-asserted label the classifier trusts — it is an
author-supplied *check* the classifier re-runs, which is what makes the mechanism self-bounding.
A blocker with no `clears_when` is never discharged, so every handoff written before this change
keeps exactly today's routing, and "permanent" is modelled as the absence of the field rather
than as a second label that would be dead weight.

### Chosen Candidate and Why (answering the dispatch's A/B/C/D)

**Candidate B, carried by a single field.** The decisive argument against Candidate A (a bare
`kind: "transient"` / `transient: true` label the classifier trusts) is that it replaces a
*visible* failure with an *invisible* one. Today a mislabelled-permanent blocker strands the task
at a human-escalation row, where an operator sees it. Under a trusted label, a blocker mislabelled
transient routes the task to `implement` every cycle forever: the implement dispatch re-hits the
same cause, writes a new transient-labelled blocker, and the loop never escalates. A trusted
label needs an independent loop bound to be safe at all, and the classifier is read-only, so it
cannot maintain a counter.

A re-evaluated predicate needs no counter: the label alone never routes to `implement`, the
predicate must positively discharge. If the condition has not cleared, the predicate fails and
the task routes to `needs_human` exactly as today — self-bounding by construction.

- **Candidate A** is subsumed, not adopted: the *presence* of `clears_when` is the transience
  declaration, so no separate `kind` enum is added. A decorative second field would regress
  against task 556's own just-completed retirement of the dead `.severity`/`.resolution` fields.
- **Candidate C** (rule territory collisions out of `blockers[]` entirely, write
  `continuation_path` instead) is **not adopted, and is complementary rather than rejected**. It
  needs no classifier change — continuation presence already outranks `blockers[]` content — but
  it relies on an authoring agent correctly reclassifying the situation at write time, which is
  the same honesty dependency as Candidate A with none of B's verification. It is, however,
  additive underneath B: an agent MAY write both. Phase 1 states this explicitly in
  `wrap-up.md` rather than foreclosing it.
- **Candidate D** (age/expiry) is **rejected as a mechanism and also rejected as a secondary
  bound** (the latter answering the research report's Recommendation 5). An unsatisfied predicate
  already routes to `needs_human`, so there is no runaway for an age ceiling to stop; and a
  *satisfied* predicate is evidence, which does not decay. An age ceiling would add a knob that
  prevents no failure mode and would, exactly as the dispatch observes, expire genuine blockers.

### Relation to the existing supersession path (research Recommendation 1)

Task 577 already shipped a blocker re-evaluation route: a fresh `reason == "blocker"`
`.plan-revised.json` sentinel withdraws exactly one blocker (`revision_supersedes`). This plan
adds a **second, independent route to the same `implement` outcome** and composes the two in one
effective-count formula; neither feeds nor replaces the other:

| | supersession (577, shipped) | `clears_when` (this plan) |
|---|---|---|
| Latency | two `/orchestrate` cycles minimum | same cycle, zero aux dispatch |
| Cost | a research-grade `blocker-research` fork plus a `plan-revision` fork | two file reads already in the classifier's genre |
| Fits | a blocker whose resolution is genuinely uncertain and must be investigated | a blocker whose exact re-check the authoring agent already knows |
| Reach | exactly one blocker per sentinel | every entry that carries a satisfied predicate set |

Composition: `undischarged = (blockers|length) - discharged_count`, then
`eff_bc = max(undischarged - (sup ? 1 : 0), 0)`. Branch order in the `partial` arm is
`continuation` -> `blockers` -> `superseded` -> `transient_cleared` -> `empty/absent`, with
`superseded` deliberately kept ahead of the new arm so every one of the six existing supersession
fixtures reports a byte-identical `handoff_state` after this change.

### The predicate vocabulary (bounded, enumerated, read-only)

Exactly two kinds in this change. Neither executes anything; both read data the classifier
already reads.

1. `{"kind": "task_status_is", "task": <int>, "status": "<taskStatus>"}` — true iff the
   archive-aware state lookup (`task_lookup_entry`, already sourced at both call sites) finds that
   project number with that status. This alone discharges the measured symptom: the observed
   blocker was "a sibling task holds `deploy-headless.sh`", and it clears when that sibling
   reaches `completed`.
2. `{"kind": "path_absent", "path": "<repo-root-relative>"}` — true iff the path does not exist.
   Covers the lock-holder-file half of the measured symptom. Guarded: the path must be relative,
   must contain no `..` segment, and must resolve inside `PROJECT_ROOT`; otherwise the predicate
   is treated as unrecognized and fails closed.

**Satisfaction is all-or-nothing and fail-closed.** A blocker is discharged iff `clears_when` is
a non-empty array AND every element is a recognized kind with its required fields AND every
element evaluates true. An empty array, an unrecognized `kind`, a missing required field, a
malformed path, an unparseable handoff, or any jq error means *not discharged* — i.e. today's
routing.

**Deliberately excluded, with reasons** (each stated in `docs/architecture/handoff-schema.md` so
a later reader does not mistake the gap for an oversight):

- Any shell/command string, ever. The classifier's own header states a read-only, no-mutation,
  no-execution charter; this change keeps that charter textually unchanged.
- Any git-invoking predicate (`git_worktree_clean_at_path`, `git_log_contains`). These would give
  the classifier its first subprocess beyond `jq`/`stat`, and the two kinds above already
  discharge the measured symptom. Named as a possible later extension *conditional on* revisiting
  the charter paragraph first.
- `return_meta_status_is`. Tempting, because the measured symptom named a sibling's
  `.return-meta.json` status — but that file is a per-dispatch sidecar, not a durable record, and
  `task_status_is` reads the durable carrier for the same fact.

### Backward compatibility (the dispatch's explicit requirement)

A blocker entry carrying no `clears_when` is never discharged, so a handoff written before this
change routes exactly as it does today. The change is **one-directional by construction**:
`discharged_count >= 0`, so `eff_bc` can only shrink, which means routing can only move
`needs_human -> implement` and never the reverse. Phase 4 locks this invariant with its own
fixture.

### Research Integration

The research report's seven recommendations are each discharged above or in a named phase:
R1 (state the relation to 577's supersession) — the table and formula above, restated in
`handoff-schema.md` in Phase 1. R2 (bounded enumerated vocabulary, never a shell string; consider
siting evaluation outside the classifier) — adopted; evaluation is sited in a new shared library
(Phase 2) rather than inline, which both preserves the classifier's charter and is what lets the
aux-suppression site in Phase 6 reuse the identical logic. R3 (Candidate A's cheapness) —
considered and declined, with the loop-safety argument above. R4 (Candidate C needs no classifier
change) — recorded as additive guidance in Phase 1, not as the mechanism. R5 (age ceiling as a
secondary bound) — explicitly declined, with reasons. R6 (extend, never replace, the existing
`check_fixture`/`check_fixture_full` pattern) — Phase 4. R7 (conform schema, then doc, then
contract prose, in that order) — Phase 1 does all three in that order, and Phase 5 conforms the
validator.

One research framing is narrowed by this plan: the report treats A/B/C as "not mutually
exclusive" and leaves the choice open. This plan closes it — B is the mechanism, C is additive
authoring guidance, A and D are declined — because an implementation phase cannot be written
against an open choice.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and no `roadmap_flag` was set; ROADMAP.md was
not consulted and is not modified by this plan.

## Premise Re-Validation (Carried-Figure Discipline)

The dispatch extracted five trigger-class lines. Each was checked against the research report
and against live state at commit `0a1e70123`. Results, stated even where the description is
confirmed unchanged:

1. **Source-store edit target and the per-extension `jq` nesting** — **CONFIRMED, unchanged.**
   `jq -r '.extensions.core.source_dir' .claude-extensions.json` returns
   `/home/benjamin/.config/nvim/agent-system/extensions/core`; top-level `jq -r '.source_dir'`
   returns `null`, exactly as the description warns.
2. **"`blockers[]` has no way to express that a blocker is TRANSIENT, and `blocker_count` is
   never re-evaluated"** — **FIRST HALF CONFIRMED, SECOND HALF INACCURATE.** No transience field
   exists: `.properties.blockers.items.properties` in
   `context/schemas/orchestrator-handoff-schema.json` carries only
   `phase`/`target`/`verbatim_goal`/`what_was_tried`/`why_it_failed`. But the effective count
   *is* re-evaluated today, by task 577's `revision_supersedes` sentinel read. The claim holds
   only as "there is no re-evaluation of whether the blocker's own named condition still holds."
3. **"There is no predicate, no expiry, and no re-check"** — **PARTLY CORRECTED.** No predicate
   and no expiry: confirmed. "No re-check": inaccurate for the same reason as (2). The
   description's three-line transcription of the `partial` branch is a pre-577 simplification; the
   live branch is the six-term form at `scripts/orchestrate-triage-classify.sh:488-511`, which the
   research report transcribes correctly. This plan is written against the live form.
4. **"The validator record ... owns the element shape, so [it] is almost certainly a predecessor"**
   — **CONFIRMED.** All four declared predecessors are terminal: 473, 518, 556, 577 are each
   `completed` in `specs/state.json`. The element shape is settled as `{phase, target}` required
   plus three optional fields, with `.description`/`.severity`/`.resolution` retired. The new
   field is additive to that object and changes no required field.
5. **The VERIFY BY line** — **CONFIRMED on every limb.** The existing suite
   `scripts/tests/test-orchestrate-triage-classify.sh` (736 lines) carries the
   `check_fixture`/`check_fixture_full` helpers and the six supersession fixtures that the
   three-in-one-run requirement must extend rather than replace. The `verify-touched.sh` hazard is
   real and verified at source: `_vt_resolve_run_all_sh` tries
   `<root>/.claude/scripts/tests/run-all.sh` **before**
   `<root>/agent-system/extensions/core/scripts/tests/run-all.sh`, so a pre-redeploy gate run does
   silently test stale code. Every phase below therefore runs its suites *directly* against the
   source-store file, and no `run-all.sh`/`verify-touched.sh` invocation appears before Phase 7's
   redeploy.

**Measured gate baseline at commit `0a1e70123`** (run directly against the source store, not the
deployed mirror): `test-orchestrate-triage-classify.sh` -> exit 0, **72 passed / 0 failed**;
`test-validate-handoff.sh` -> exit 0, **20 passed / 0 failed**. Both are green, so the per-phase
criteria below may be and are phrased absolutely for these two suites. The full battery
(`run-all.sh`) was **not** measured at plan time; Phase 7's deploy criterion is therefore phrased
per-check rather than as an absolute whole-tree green.

## Goals & Non-Goals

**Goals**:

- Give a `blockers[]` entry a way to carry the re-check its author already knows how to write, in
  a bounded, enumerated, read-only form.
- Have `orchestrate-triage-classify.sh` re-evaluate that re-check and route a discharged
  blocker-bearing `partial` to `implement` in the same cycle, with no aux dispatch.
- Keep the routing of every handoff written before this change byte-identical.
- Keep task 577's supersession path intact and composed with, not replaced by, the new route.
- Conform the schema, the architecture doc, the authoring contract, and the validator to the
  chosen shape in one change, so none drifts.

**Non-Goals** (each with its reason, so a later reader does not read a gap as an oversight):

- **Propagating authoring guidance into agent bodies.** The canonical admission paragraph in
  `context/contracts/handoff-blockers-admission.md` is lint-verified *verbatim* across the derived
  handoff-writer population; editing it forces a resync of every copy, which the
  handoff-authoring-sites record owns. This plan therefore does **not** touch that fenced
  paragraph or any agent body, and sites its authoring guidance in
  `docs/architecture/handoff-schema.md` (the standard-mode field-definition home) and
  `context/contracts/wrap-up.md` (the `--hard` authoring surface) instead.
- **Re-litigating task 518's Acceptance Item 4.** Item 4 rejects inspecting a blocker's *free
  text* to infer blocking-ness. A structured predicate the classifier re-evaluates against state
  is a categorically different register — it reads no prose and infers nothing. The ruling stands
  untouched.
- **Widening the `blocked` arm.** That arm deliberately reads the raw, unsuperseded `$bc`; its
  discharge test is about dependency status, not blocker transience. Unchanged here.
- **Reclassifying anything in the `needs_human -> ... ` direction.** See the one-directional
  invariant above.
- **Any git-invoking or shell-string predicate.** See the excluded-vocabulary list above.
- **Changing `orchestrate-cycle-postflight.sh`'s blocker-description rendering.** Its
  `churn_blockers_json` read is unaffected by an additive field.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A task newly lands in BOTH the main `implement` set and the `blocker-research` aux set in the same cycle — today impossible, because a blocker-bearing `partial` is never in the main set — producing two concurrent dispatches on one task directory | H | H without Phase 6 | Phase 6 suppresses the stale aux signal at the emission site, reusing the same library the classifier calls. This is a hazard *introduced* by this change, so it is in scope, not deferred. |
| Author writes a predicate that is satisfied for a reason unrelated to the blocker (false discharge) | M | M | The vocabulary is deliberately narrow and names durable carriers only; `handoff-schema.md` states that `clears_when` must name the condition the blocker *itself* cited, and Phase 1's guidance says to prefer omitting the field over guessing at one. A false discharge degrades to one wasted `implement` cycle that re-writes the blocker, not to a silent pass. |
| `docs/architecture/handoff-schema.md` is shared with concurrent sibling task 571, dispatched this same cycle on this same working tree | M | M | Phase 1 re-reads the file immediately before editing, stages only this task's own hunks by explicit file list, and never uses a directory or glob pathspec. No dependency edge is added, following 518's recorded precedent of not over-serializing behind single-file overlap on a large document. If a foreign commit or foreign uncommitted modification to that file is observed, STOP and report per the dispatch's concurrency note. |
| New classifier logic silently changes an existing fixture's reported `handoff_state` | M | L | Branch order keeps `superseded` ahead of `transient_cleared`; Phase 3's criterion is the unchanged 72-case green, asserted *before* any new fixture is added. |
| A pre-redeploy gate run tests stale deployed code and reports a false green | H | M | Verified mechanism (see Premise Re-Validation item 5). Every phase runs suites directly against the source-store path; no `run-all.sh`/`verify-touched.sh` call precedes Phase 7's redeploy. |
| New files are created but not registered in `manifest.json`, so they never deploy | M | M | Registration is a task inside the same phase that creates the files (Phase 2), and Phase 7's redeploy is the gate that would catch an omission. |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 5 | 1 |
| 3 | 3, 6 | 2 |
| 4 | 4 | 3 |
| 5 | 7 | 1, 2, 3, 4, 5, 6 |

Phases within the same wave can execute in parallel.

**Narrowed-run idiom every `local`-tier phase below uses.** Resolve the phase's touched paths to
an exact suite basename list with `suite_selection_select` (sourcing
`agent-system/extensions/core/scripts/lib/suite-selection-lib.sh`), then pass that list to the
**source-store** runner and check its exit status:

```
bash agent-system/extensions/core/scripts/tests/run-all.sh --only <resolved,basename,list>
```

Never `verify-touched.sh` before Phase 7's redeploy — it resolves `run-all.sh` from the deployed
mirror in preference to the source store and would silently test stale code (verified mechanism;
see Premise Re-Validation item 5). Each phase below additionally names the one or two suites that
are the **direct behavioral cover** for its own edit — the ones whose result says whether the
change works. The remainder of the selected set is regression breadth, and the narrowed run above
is what discharges it; a phase's Tier Justification naming only its direct cover is naming the
discriminating check, not claiming the selection set is smaller than it is.

---

### Phase 1: Specify the `clears_when` contract (schema, then architecture doc, then authoring contract) [COMPLETED]

**Goal**: Settle the field's exact shape and the predicate vocabulary in the three documents that
define it, in the schema-then-doc-then-prose order task 556 used, so no two can drift.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/context/schemas/orchestrator-handoff-schema.json` and
      `agent-system/extensions/core/docs/architecture/handoff-schema.md` immediately before
      editing either (concurrent sibling 571 declares the latter). *(completed)*
- [x] Add `clears_when` to `.properties.blockers.items.properties` in the schema: an array,
      `minItems: 1`, whose `items` use a two-branch `oneOf` — one branch
      `{"kind": {"const": "task_status_is"}, "task": {"type": "integer"}, "status": {"type": "string"}}`
      with `required: ["kind","task","status"]`, the other
      `{"kind": {"const": "path_absent"}, "path": {"type": "string"}}` with
      `required: ["kind","path"]` — each branch `additionalProperties: false`. Do not touch
      `items.required`; `phase`/`target` stay the only required per-entry fields. *(completed)*
- [x] Verify the edited schema still parses (`jq empty`) and that
      `.properties.blockers.items.required` is unchanged. *(completed)*
- [x] Extend `docs/architecture/handoff-schema.md`'s `### blockers` section with a `clears_when`
      subsection stating: the field's purpose; the two predicate kinds and their required fields;
      the all-or-nothing, fail-closed satisfaction rule; the containment guard on `path_absent`;
      that absence of the field means "permanent" and is also the pre-change-handoff behavior;
      the one-directional invariant; the relation-to-supersession table; and the three
      deliberately excluded predicate classes with their reasons. *(completed)*
- [x] Extend `context/contracts/wrap-up.md`'s `### blocked vs. partial-with-blockers` subsection
      with a short paragraph: when a `partial` blocker is a self-clearing concurrency or territory
      stop, state the re-check as `clears_when` rather than leaving it in prose; prefer omitting
      the field over guessing a predicate; and note that writing `continuation_path` as well
      remains correct and is not mutually exclusive with `clears_when`. Add no record-versioning
      language and no task-number references. *(completed)*
- [x] Confirm by inspection that `context/contracts/handoff-blockers-admission.md`'s fenced
      canonical paragraph is NOT modified (`git diff --stat` must not list it). *(completed:
      confirmed absent from git diff --stat)*
- [x] Stage and commit by explicit file list only — never a directory or glob pathspec.
      *(completed)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: the narrowed run above over these three touched paths, with
`test-validate-handoff.sh` and `test-handoff-reader-parity.sh` as the direct behavioral cover —
they are the only suites that read this schema — plus `jq empty` on the schema itself; the two
prose edits have no mechanical reader at all until Phase 5 wires the validator.

**Files to modify**:
- `agent-system/extensions/core/context/schemas/orchestrator-handoff-schema.json` - add the new
  field to `blockers.items.properties` as a two-branch `oneOf` array
- `agent-system/extensions/core/docs/architecture/handoff-schema.md` - new `clears_when`
  subsection inside `### blockers`
- `agent-system/extensions/core/context/contracts/wrap-up.md` - authoring paragraph added to the
  blocked-vs-partial-with-blockers subsection

**Verification**:
- `jq empty agent-system/extensions/core/context/schemas/orchestrator-handoff-schema.json` exits 0.
- `jq -e '.properties.blockers.items.required == ["phase","target"]'` on that file prints `true`.
- `jq -e '.properties.blockers.items.properties.clears_when.items.oneOf | length == 2'` prints `true`.
- `bash agent-system/extensions/core/scripts/tests/test-validate-handoff.sh` exits 0 with 20
  passed / 0 failed (the measured starting-commit baseline, unchanged by a doc/schema edit).
- `bash agent-system/extensions/core/scripts/tests/test-handoff-reader-parity.sh` exits 0.
- The narrowed run (`run-all.sh --only <suite_selection_select output for these three paths>`,
  source-store runner) exits 0.
- `git diff --stat` lists exactly the three files above and does not list
  `context/contracts/handoff-blockers-admission.md` or any agent body.

---

### Phase 2: New shared library `transient-blocker-lib.sh` plus its unit suite and manifest registration [COMPLETED]

**Goal**: One canonical implementation of predicate evaluation, sourced by both consumers, so the
logic is never hand-copied — the same shape `continuation-pointer-lib.sh` already established for
the classifier.

**Tasks**:
- [x] Create `agent-system/extensions/core/scripts/lib/transient-blocker-lib.sh` as a Class C
      sourced-only library (sets no shell options of its own, per `shell-strict-mode.md`), modelled
      directly on `scripts/lib/continuation-pointer-lib.sh`'s header and contract style.
      *(completed)*
- [x] Implement one public function,
      `transient_blocker_discharged_count <handoff_path> <state_file> <project_root>`, echoing a
      single non-negative integer on stdout: the number of `blockers[]` entries whose
      `clears_when` predicate set is fully satisfied. Echo `0` for a missing or unparseable
      handoff, an absent `clears_when`, an empty `clears_when`, an unrecognized `kind`, a missing
      required field, or any internal error — fail closed on every doubt, exactly as
      `revision_supersedes` already does. *(completed)*
- [x] Implement `task_status_is` via `task_lookup_entry "$task" "$state_file"` (archive-aware;
      both call sites already source `scripts/lib/task-lookup-lib.sh` — the classifier at its
      lib-sourcing block, `orchestrate-cycle-plan.sh` at its guarded-source block). Document the
      dependency in the library header and state that a caller which has not sourced
      `task-lookup-lib.sh` gets `0`, never an error. *(completed)*
- [x] Implement `path_absent` with the containment guard: reject an absolute path, reject any
      `..` segment, reject a path that does not normalize to inside `<project_root>`; a rejected
      path makes the whole entry undischarged. *(completed)*
- [x] Create `agent-system/extensions/core/scripts/tests/test-transient-blocker-lib.sh` following
      `context/standards/shell-script-testing.md` (the `common_test_pass`/`common_test_fail`
      helpers, `mktemp -d` workdir with an EXIT-trap cleanup, inline heredoc fixtures, exit 0 iff
      0 failed). Cover at minimum: no `clears_when` -> 0; empty array -> 0; satisfied
      `task_status_is` -> 1; unsatisfied `task_status_is` -> 0; archived-task `task_status_is` ->
      1; satisfied `path_absent` -> 1; existing path -> 0; absolute path -> 0; `..` traversal ->
      0; unrecognized `kind` -> 0; mixed set with one satisfied and one unsatisfied -> 0; two
      independently discharged entries -> 2; unparseable handoff -> 0. *(completed: 14 cases, all
      pass)*
- [x] Register both new files in `agent-system/extensions/core/manifest.json`'s
      `provides.scripts` array as `lib/transient-blocker-lib.sh` and
      `tests/test-transient-blocker-lib.sh`, keeping the array's existing sort order, then confirm
      `jq empty manifest.json` exits 0. *(completed: 473 -> 475 entries)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: the narrowed run above, whose direct behavioral cover for the
`manifest.json` edit is `test-manifest-scripts-sync.sh` and `test-script-inventory.sh`, plus the
new `test-transient-blocker-lib.sh` invoked directly — it is a brand-new file, so
`suite_selection_select` cannot return it for a path it does not yet map, and no selection set is
the cover for a library nothing sources until Phase 3.

**Scope Hypothesis**: this phase asserts exactly two new files and exactly two new
`provides.scripts` entries, and asserts that no existing function signature in
`scripts/lib/task-lookup-lib.sh` changes. Confirm at implementation time by diffing
`grep -c '"' <(jq -r '.provides.scripts[]' manifest.json)` before and after (expect +2 entries,
471 -> 473) and by diffing `grep -n '^[a-z_]*()' scripts/lib/task-lookup-lib.sh` before and after
(expect byte-identical output). Treat a divergence as a signal to re-derive scope, not to proceed.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/transient-blocker-lib.sh` - NEW; the sole predicate
  evaluator
- `agent-system/extensions/core/scripts/tests/test-transient-blocker-lib.sh` - NEW; unit suite for
  the above
- `agent-system/extensions/core/manifest.json` - register the two new script paths under the
  provides.scripts array

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-transient-blocker-lib.sh` exits 0 with 0
  failed.
- `jq empty agent-system/extensions/core/manifest.json` exits 0.
- `jq -e '[.provides.scripts[] | select(. == "lib/transient-blocker-lib.sh" or . == "tests/test-transient-blocker-lib.sh")] | length == 2'`
  on the manifest prints `true`.
- `bash -n agent-system/extensions/core/scripts/lib/transient-blocker-lib.sh` exits 0.
- `grep -c 'set -e\|set -u\|set -o pipefail' agent-system/extensions/core/scripts/lib/transient-blocker-lib.sh`
  reports 0 (Class C libraries set no shell options).
- The narrowed run over this phase's touched paths exits 0, with
  `test-manifest-scripts-sync.sh` and `test-script-inventory.sh` among its `[PASS]` suites —
  these are the two that would catch a mis-registered or unregistered new script.

---

### Phase 3: Wire the classifier, asserting the existing 72 cases are unchanged [COMPLETED]

**Goal**: Make `orchestrate-triage-classify.sh` compute and consume the discharge count, with the
no-regression invariant asserted *before* any new fixture exists to mask it.

**Tasks**:
- [x] Source `lib/transient-blocker-lib.sh` in the classifier's existing lib-sourcing block,
      alongside `continuation-pointer-lib.sh` and `task-lookup-lib.sh`. *(completed)*
- [x] In the per-partial-or-blocked-candidate loop, compute
      `transient_discharged_count` via the library and add it to every `handoff_info_json` entry —
      including both early-`continue` "absent" writes, which must carry `0` so the jq program's
      `// 0` default is never the thing doing the work. *(completed)*
- [x] In the jq program's `partial` arm, derive
      `$disc` (the new count), `$undisch = ($bc - $disc)`, and
      `$eff_bc = (if $sup then [$undisch - 1, 0] | max else $undisch end)`. Replace the existing
      `$eff_bc` derivation. Add the new `transient_cleared` branch AFTER the `$sup` branch, and
      emit `transient_discharged_count: $disc` on all four `partial` rows. *(completed)*
- [x] Emit `transient_discharged_count: 0` on every non-`partial` row, matching how
      `blocker_count: 0` is already emitted there. *(completed)*
- [x] Update the classifier's header: the precedence table (add the
      `partial + blockers, all discharged` row), the emitted-field documentation (add
      `transient_discharged_count`, and add `"transient_cleared"` to the `handoff_state` value
      list), and the Context Flatness Constraint note (state that the library reads state.json and
      stats paths — no new document genre, no subprocess beyond `jq`/`stat`, charter unchanged).
      *(completed)*
- [x] Confirm the `blocked` arm's own `($bc > 0)` discharge test still reads the raw, unsuperseded,
      undischarged `$bc` — it must be untouched. *(completed: confirmed unchanged by inspection)*
- [x] Run the existing suite directly against the source store and confirm 72 passed / 0 failed,
      unchanged from the measured baseline. *(completed: 72 passed, 0 failed)*

**Timing**: 1.25 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: the narrowed run above, whose direct behavioral cover is
`test-orchestrate-triage-classify.sh` (the classifier's own regression suite) and
`test-orchestrate-cycle-plan.sh` (its one live caller); the rest of the selected set is the
orchestrate-cluster regression breadth the narrowed run discharges. A grep confirms no file
outside the classifier reads `handoff_state` or `blocker_supersession`, so the new
`handoff_state` value reaches no consumer beyond that set.

**Scope Hypothesis**: this phase asserts that adding a new `handoff_state` value breaks no
consumer, on the basis that a repo-wide grep for `handoff_state` and `blocker_supersession` across
`*.sh`/`*.md`/`*.json` returned no hit outside `orchestrate-triage-classify.sh` itself, and that
`orchestrate-cycle-plan.sh` reads only `.group` and `.reason` from the triage output. Re-run both
greps at implementation time before relying on it.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-triage-classify.sh` - source the library,
  compute the discharge count per candidate, add the `transient_cleared` branch plus the new
  discharged-count output field, update the header tables

**Verification**:
- `bash -n agent-system/extensions/core/scripts/orchestrate-triage-classify.sh` exits 0.
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-triage-classify.sh` exits 0
  with **72 passed / 0 failed** — identical to the measured baseline at commit `0a1e70123`. Any
  change in either number at this phase is a regression, not progress.
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` exits 0
  (the classifier's one live caller).
- The narrowed run over this phase's touched path exits 0.
- The emitted row for an existing supersession fixture still reports
  `handoff_state=superseded` — covered by the 72-case run above.

---

### Phase 4: Extend the triage fixture suite with the three-in-one-run demonstration and the RED evidence [COMPLETED]

**Goal**: Satisfy the dispatch's VERIFY BY requirement — discharged, unlabelled, and
still-blocking cases all in one run — and record the mutation-check evidence that the new cases
fail against the pre-change classifier.

**Tasks**:
- [x] Extend `scripts/tests/test-orchestrate-triage-classify.sh` with a new fixture block
      following the existing supersession block's exact style: a fresh `specs/` fixture set in one
      shared `state.json`, literal epoch constants with `touch -d @<epoch>` (never a `sleep` or a
      wall-clock read), and assertions through the existing `check_fixture_full` helper. Extend
      only — delete and rewrite nothing, and leave all 72 existing cases in place. *(completed)*
- [x] Add a `check_fixture_transient` wrapper (a sibling of `check_fixture_full`, not a widening of
      its ~40-call-site signature) that additionally asserts `transient_discharged_count`.
      *(completed)*
- [x] Fixtures, each asserted for both engines:
      (a) one blocker with a satisfied `task_status_is` -> `implement`, `handoff_state=transient_cleared`, count 1;
      (b) one blocker with a satisfied `path_absent` -> `implement`, `transient_cleared`, count 1;
      (c) one blocker with no `clears_when` -> `needs_human`, `handoff_state=blockers`, count 0 (the unlabelled / permanent case, and simultaneously the pre-change-handoff case);
      (d) one blocker with an *unsatisfied* `task_status_is` -> `needs_human`, `blockers`, count 0 (the still-blocking case);
      (e) one blocker whose `clears_when` carries an unrecognized `kind` -> `needs_human`, count 0 (fail-closed);
      (f) one blocker whose `path_absent` path is absolute or contains `..` -> `needs_human`, count 0 (containment guard);
      (g) two blockers, both discharged -> `implement`, `transient_cleared`, count 2 (reach beyond supersession's one-at-a-time limit);
      (h) two blockers, one discharged and one not -> `needs_human`, `blockers`, count 1 (the one-directional invariant: a partial discharge never over-clears);
      (i) a discharged blocker alongside a continuation pointer -> `implement`, `handoff_state=continuation` (continuation still outranks everything);
      (j) a discharged blocker alongside a fresh `reason: "blocker"` sentinel -> `implement`, `handoff_state=superseded` (branch order pins which label wins when both routes fire).
      *(completed: 10 fixtures x 2 engines = 20 new cases, 92 total, 0 failed)*
- [x] Capture the RED evidence without touching the working tree: write the pre-change classifier
      to a scratch path with
      `git show 0a1e70123:agent-system/extensions/core/scripts/orchestrate-triage-classify.sh`,
      point the suite's `TOOL` resolution at that copy for one run, and record that fixtures (a),
      (b), (g), (i-as-count) fail against it while (c)-(f) and (h) pass. Put that evidence in this
      phase's commit body, following the precedent the existing supersession block's own comment
      cites. *(completed with a correction — see this phase's progress-file deviation entry and
      the commit body: the literal 4-field match fails for every fixture pre-change, since the
      transient_discharged_count field did not exist at all; the routing-level breakdown, which is
      the semantically meaningful mutation check, is (a)/(b)/(g) fail on handoff_state/group,
      (i)/(j) pass on routing but fail on the count field alone, (c)/(d)/(e)/(f)/(h) are
      routing-identical regression controls)*
- [x] Add a block comment to the new fixture block naming which fixture is the load-bearing
      mutation check and stating that the RED run is recorded in the commit body, not re-asserted
      at runtime — matching the existing block's convention. *(completed)*

**Timing**: 1 hour

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: the narrowed run above, whose direct behavioral cover is the extended
`test-orchestrate-triage-classify.sh` itself — this phase's only artifact is that suite, so its
own result is the discriminating check; the rest of the selected set
(`test-orchestrate-cycle-plan.sh`, `test-orchestrate-retract-blocked-phase.sh`,
`test-routing-resolution.sh`) is regression breadth the narrowed run discharges.

**Scope Hypothesis**: this phase asserts the suite grows from 72 passing cases to 92 (10 new
fixtures x 2 engines), with zero existing cases removed or renamed. Confirm by comparing the
`Results:` line against the baseline and by `git diff` showing only additions plus the one new
wrapper function; a deletion anywhere in the diff contradicts the hypothesis.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-orchestrate-triage-classify.sh` - new fixture
  block, new `check_fixture_transient` wrapper, updated header scope note

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-triage-classify.sh` exits 0
  with 0 failed and a passed count strictly greater than 72.
- Fixtures (a), (c), and (d) all appear as `[PASS]` lines in the SAME run output — the dispatch's
  explicit "all three in the same test run" requirement.
- `git diff -- agent-system/extensions/core/scripts/tests/test-orchestrate-triage-classify.sh`
  contains no removed `check_fixture`/`check_fixture_full` call and no removed fixture heredoc.
- The narrowed run over this phase's touched path exits 0.
- The RED run against the `git show`-extracted pre-change classifier is captured in the phase
  commit body with the per-fixture pass/fail breakdown.

---

### Phase 5: Conform the validator to the chosen shape [COMPLETED]

**Goal**: Make `validate-handoff.sh` validate `clears_when` when present, so a malformed predicate
is rejected at write time instead of silently failing closed at triage — the VERIFY BY line's
"validator and schema conformed, rather than left to drift."

**Tasks**:
- [x] Extend `scripts/validate-handoff.sh`'s Check 7 per-entry loop: when `clears_when` is present
      on a `blockers[i]`, require it to be a non-empty array each of whose elements is an object
      with a recognized `kind` and that kind's required fields; cite each offender by its own
      index path (`blockers[N].clears_when[M]: ...`), one `[FAIL]` line per offender, matching
      Check 7's existing per-index citation convention. *(completed)*
- [x] Keep an ABSENT `clears_when` entirely silent — no `[FAIL]`, no `[WARN]`, no `[PASS]` noise.
      Absence is the normal case and the backward-compatible one. *(completed)*
- [x] Add the aggregate restatement as a non-blocking `[WARN]` only, with the blocking verdict
      carried entirely by the per-index `[FAIL]` lines — the same split Check 7 already uses.
      *(completed)*
- [x] Extend `scripts/tests/test-validate-handoff.sh` with cases for: absent `clears_when` (passes
      silently); a well-formed `task_status_is`; a well-formed `path_absent`; an empty array
      (fails); an unrecognized `kind` (fails); `task_status_is` missing `status` (fails);
      `path_absent` missing `path` (fails); a non-object element (fails). Extend only. *(completed:
      8 new cases, 28 total, 0 failed)*
- [x] Confirm the write-time path still behaves: `hooks/validate-handoff-location.sh` turns Check
      7's exit 1 into an `exit 2` rejection, so no hook change is needed — verify by inspection and
      state the finding in the phase commit body. *(completed: confirmed by inspection --
      hooks/validate-handoff-location.sh's content-check arm calls validate-handoff.sh and maps
      any non-zero exit to exit 2 regardless of which check produced it, so Check 7's new
      clears_when failures are already covered with no hook edit needed;
      test-validate-handoff-location.sh's 14 cases are unaffected, still 14/0)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: the narrowed run above, whose direct behavioral cover is
`test-validate-handoff.sh` (Check 7's own suite) and `test-validate-handoff-location.sh` (the
write-time hook that wraps it); the rest of the selected set
(`test-handoff-reader-parity.sh`, `test-corroborate-phase-counts.sh`,
`test-orchestrate-cycle-postflight.sh`, `test-validate-return-meta.sh`, `test-validate-state.sh`)
is the handoff-and-metadata regression breadth the narrowed run discharges.

**Files to modify**:
- `agent-system/extensions/core/scripts/validate-handoff.sh` - Check 7 validates `clears_when`
  when present
- `agent-system/extensions/core/scripts/tests/test-validate-handoff.sh` - new cases covering the
  new field's validation

**Verification**:
- `bash -n agent-system/extensions/core/scripts/validate-handoff.sh` exits 0.
- `bash agent-system/extensions/core/scripts/tests/test-validate-handoff.sh` exits 0 with 0 failed
  and a passed count strictly greater than the measured baseline of 20.
- `bash agent-system/extensions/core/scripts/tests/test-validate-handoff-location.sh` exits 0.
- A handoff fixture with NO `clears_when` anywhere produces validator output containing no
  occurrence of the string `clears_when`.
- The narrowed run over this phase's touched paths exits 0.

---

### Phase 6: Suppress the stale blocker-research aux signal when the blocker is discharged [COMPLETED]

**Goal**: Close the one-cycle double-dispatch hazard this change introduces — a task newly
eligible for both the main `implement` set and the `blocker-research` aux set in the same cycle.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh`'s aux-emission loop
      and its `blocker-research)` case arm immediately before editing. *(completed)*
- [x] Source `lib/transient-blocker-lib.sh` in that script's guarded-source block, following the
      exact guarded-source idiom its siblings already use (an explicit error message naming the
      library on failure), not the classifier's unguarded `source`. *(completed)*
- [x] In the `blocker-research)` arm, BEFORE the `MAX_BLOCKER_ESCALATIONS` check, add a guard: if
      the task's own `.orchestrator-handoff.json` exists and
      `transient_blocker_discharged_count` reports a count equal to its `blockers | length` (every
      blocker discharged), clear `aux_pending[t]` without emitting a row, print one explanatory
      stderr line in the script's existing `[orchestrate]` voice, and `continue`. Do not alter the
      escalation counter on this path — nothing was escalated. *(completed)*
- [x] Note in a block comment at that site why the guard cannot instead read the triage verdict:
      the aux-emission loop runs BEFORE the classification step in this script, so `triage_group`
      is not yet populated — which is precisely why the shared library exists rather than a
      reordering. *(completed)*
- [x] Extend `scripts/tests/test-orchestrate-cycle-plan.sh` with a case asserting that a
      fully-discharged blocker-bearing `partial` with a pending `blocker-research` signal emits
      zero `aux_dispatch[]` rows and clears `aux_pending`, and a companion case asserting an
      UNdischarged one still emits its row exactly as today. *(completed: Group 46, 5 new cases,
      556 total, 0 failed. Deviation: the narrowed run also surfaced the same sandbox-wiring gap
      in two OTHER suites not named by this phase's own Files to modify --
      test-force-phases.sh and test-orchestrate-unwind-dispatch.sh, each building an independent
      sandbox of orchestrate-cycle-plan.sh's collaborators -- fixed by extending each suite's own
      lib-copy list, see this phase's progress-file deviation entry)*

**Timing**: 1 hour

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: the narrowed run above, whose direct behavioral cover is
`test-orchestrate-cycle-plan.sh` (the aux-emission loop's own suite) and
`test-orchestrate-triage-classify.sh` (the other consumer of the same library). This script is
central enough that `suite_selection_select` returns roughly 28 suites for it — that whole set is
the `local`-tier run here and is not narrowed further, because the edit sits in the cycle planner
that nearly every orchestrate suite exercises transitively.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - guarded source of the new
  library; discharge guard in the `blocker-research)` aux-emission arm
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` - new cases for the
  suppressed and non-suppressed aux paths

**Verification**:
- `bash -n agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` exits 0.
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` exits 0 with 0
  failed and a passed count strictly greater than its own pre-change count (captured at the start
  of this phase, since this suite's baseline was not measured at plan time).
- The new suppressed-path case and the new non-suppressed-path case both appear as `[PASS]` lines
  in the same run.
- `git diff -- agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` touches only the
  guarded-source block and the `blocker-research)` arm.
- The narrowed run over this phase's touched paths (the full `suite_selection_select` set for
  `orchestrate-cycle-plan.sh`, not a hand-trimmed subset) exits 0.

---

### Phase 7: Redeploy and close [COMPLETED]

**Goal**: Land the source-store change in the deployed tree and discharge the task's verification
obligation.

**Tasks**:
- [x] Confirm every earlier phase is committed and the working tree carries no uncommitted hunk
      belonging to this task. *(completed)*
- [x] Run the four directly-invoked suites once more against the source store as a pre-deploy
      self-check: `test-transient-blocker-lib.sh`, `test-orchestrate-triage-classify.sh`,
      `test-validate-handoff.sh`, `test-orchestrate-cycle-plan.sh`. *(completed: 14/0, 92/0, 28/0,
      556/0)*
- [x] Redeploy with the bounded-wait idiom (`context/patterns/external-process-wait.md` Rule 1):
      `timeout 540 bash .claude/scripts/deploy-headless.sh` with the Bash tool timeout set to
      600000. Never an unbounded wait, no polling filler. *(completed: first run reported
      verify-deploy FAIL 2/42 -- both caused by this task's own Phase 2 edits, fixed here, see
      deviation note below -- second run clean, 42/42)*
- [x] Confirm the two new files landed in the deployed mirror
      (`.claude/scripts/lib/transient-blocker-lib.sh`,
      `.claude/scripts/tests/test-transient-blocker-lib.sh`) — the check that would catch a missed
      `manifest.json` registration. *(completed: both present)*
- [x] Run the scoped touched-path check AFTER the redeploy, never before:
      `bash .claude/scripts/verify-touched.sh` over this task's own touched paths. A pre-redeploy
      run silently tests the stale deployed mirror (verified mechanism; see Premise
      Re-Validation item 5). *(completed: 2 unrelated failures found, see deviation note below)*
- [x] Record any deploy finding that lies outside this task's touched paths as a pre-existing
      observation via `issue-record.sh` and leave it unfixed — it is not this task's to close.
      *(completed)*
- [x] Defer the complete gate battery to the orchestration close (Move 4); do NOT invoke an
      independent full-battery run as this phase's own criterion. *(completed: no independent
      full-battery run invoked)*

**Timing**: 1 hour

**Depends on**: 1, 2, 3, 4, 5, 6

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`; the
  reserved sentinel declares that claim for batch-admission serialization and is deliberately
  slashless so it stays inert against every real path predicate

**Verification**:
- All four directly-invoked source-store suites exit 0 with 0 failed.
- `timeout 540 bash .claude/scripts/deploy-headless.sh` exits 0. If it reports a finding, the
  finding must be shown to name a file this task did not touch, and recorded via
  `issue-record.sh` as pre-existing rather than fixed here. The full battery was not measured at
  the starting commit, so this criterion is per-check and attribution-based, never an absolute
  whole-tree green.
- `.claude/scripts/lib/transient-blocker-lib.sh` and
  `.claude/scripts/tests/test-transient-blocker-lib.sh` both exist after the redeploy.
- `bash .claude/scripts/verify-touched.sh` over this task's touched paths reports no failure,
  run strictly after the redeploy.
- The complete gate set is explicitly deferred to the orchestration close; this phase asserts the
  scoped touched-path result plus that deferral, not an independent full-battery pass.

**Deviation note (first-deploy findings and the post-redeploy touched-path check)**: the first
`deploy-headless.sh` run reported 2 of 42 verify-deploy checks failing, BOTH caused by this
task's own Phase 2 edits (not pre-existing): `lint-dead-command-recommendations.sh` flagged
`transient-blocker-lib.sh`'s own containment-guard comment (an illustrative path string that
happened to start with a slash) as a dead command reference, and
`lint-subject-resolution-declaration.sh` flagged `test-transient-blocker-lib.sh`'s
`TASK_LOOKUP_LIB` resolution for a missing paired `common_test_declare_subject` call. Both fixed
in this phase (reworded the comment; added the missing declaration call) before the second,
clean `deploy-headless.sh` run (42/42). Separately, the post-redeploy `verify-touched.sh` scoped
run surfaced 2 failing suites -- `test-lint-agent-contracts.sh` and `test-stall-reprompt-wiring.sh`
-- neither of which references any file this task touched; both pass cleanly standalone
(`bash scripts/tests/<suite>.sh` directly), and the failure reproduces specifically when either
is invoked through `run-all.sh`'s own harness (even alone, via `--only <single suite>`), pointing
to a pre-existing `run-all.sh`-harness-specific defect unrelated to this task's own edits. Both
findings recorded via `issue-record.sh` per this phase's own task list, left unfixed as
out-of-scope.

---

## Testing & Validation

- [x] A discharged, an unlabelled, and a still-blocking blocker-bearing `partial` are all asserted
      in ONE run of `test-orchestrate-triage-classify.sh` (the dispatch's VERIFY BY requirement).
      *(completed: fixtures (a)/(c)/(d) in the same 92-case run)*
- [x] Every one of the 72 pre-existing triage cases still passes, including all six task-577
      supersession fixtures with byte-identical `handoff_state` values. *(completed)*
- [x] The one-directional invariant is fixture-asserted: a partial discharge (one of two blockers)
      still routes to `needs_human`. *(completed: fixture (h))*
- [x] Fail-closed behavior is fixture-asserted for an unrecognized `kind`, an empty array, and a
      containment-guard violation. *(completed: unrecognized kind and the containment guard in
      both test-orchestrate-triage-classify.sh (e)/(f) and test-validate-handoff.sh; the empty
      array is asserted in test-transient-blocker-lib.sh's own unit suite and
      test-validate-handoff.sh's reject-clears-when-empty-array case)*
- [x] `validate-handoff.sh` rejects every malformed `clears_when` and stays entirely silent on an
      absent one. *(completed)*
- [x] A fully-discharged blocker emits zero `blocker-research` aux rows; an undischarged one still
      emits its row. *(completed: Group 46)*
- [x] Schema, architecture doc, authoring contract, and validator all describe the same shape —
      checked by inspection at Phase 7, since no mechanical cross-lint exists between them.
      *(completed: all four surfaces -- schema, doc, validator, and the shared library -- agree
      on exactly the two kinds task_status_is and path_absent, confirmed by direct extraction
      from each file)*
- [x] No file landing under `agent-system/**` carries a task-number reference or
      record-versioning language. *(completed: swept all 14 touched files with
      check-task-references.sh (0 unexempted occurrences in every file) and
      check-record-versioning.sh (0 BLOCKING in every file; advisory-only findings are
      pre-existing patterns in large shared files, unrelated to this task's additions)*

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lib/transient-blocker-lib.sh` (new)
- `agent-system/extensions/core/scripts/tests/test-transient-blocker-lib.sh` (new)
- Edits to `orchestrate-triage-classify.sh`, `orchestrate-cycle-plan.sh`, `validate-handoff.sh`,
  `orchestrator-handoff-schema.json`, `handoff-schema.md`, `wrap-up.md`, `manifest.json`, and the
  three extended test suites
- `specs/735_transient_blocker_class_and_reevaluation/summaries/01_*-summary.md` at completion
- The regenerated `.claude/` deploy tree (gitignored; produced, never committed)

## Rollback/Contingency

Every phase commits independently and the change is additive at every surface: the new field is
optional, the new library has no caller until Phase 3, and the classifier's new branch sits after
every existing one. Reverting any single phase's commit restores the prior behavior exactly,
because a handoff with no `clears_when` is already indistinguishable from a pre-change handoff.
Should a deeper rollback be needed, take a snapshot first
(`bash .claude/scripts/git-snapshot.sh 735`) and then revert; for an ordinary defensive checkpoint
before risky work, use `git-snapshot.sh --no-revert` instead, never the reverting default.

Contingency on the concurrency risk: if sibling task 571 has committed or is holding
`docs/architecture/handoff-schema.md` when Phase 1 reaches it, STOP and report rather than
proceeding — per the dispatch's concurrency note, after checking `git log` to confirm the work is
not this task's own.
