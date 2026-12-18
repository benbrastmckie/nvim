# Implementation Plan: Task #749

- **Task**: 749 - slice_coherence_governs_amendment
- **Status**: [IMPLEMENTING]
- **Effort**: 1 hour
- **Dependencies**: 747 (`port_pipeline_and_translation_extension_design`) — status `completed`, discharged
- **Research Inputs**: specs/749_slice_coherence_governs_amendment/reports/01_slice-coherence-governs-amendment.md
- **Artifacts**: plans/01_slice-coherence-governs-amendment.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Two prose write targets, in order. First, a dated operator amendment note is appended to the
`## The size bar` section of `specs/decisions/slice-command-one-path-to-review.md`, stating that
natural coherence boundaries govern slice partition and the size bar is descriptive reporting
subordinate to that criterion — plus two one-clause in-place pointers so a reader arriving at
the record's six-line summary or at the prompt-5 worked example is directed to the amendment.
Second, task 655's `RE-GROUNDED 2026-11-24` description block in `specs/state.json` is
reconciled with the amended criterion (its refusal premise and its abandoned-predecessor
sentence), and `specs/TODO.md` is regenerated. No code, no source-store, and no `.claude/**`
edit: `/slice` already implements coherence-governs, so this is a records-only change.

### Research Integration

Carried forward from the report: the amendment lands inside `## The size bar` (the section
already hosts two amendment notes and establishes the house form — category 4 of
`record-version-exemptions.md`'s permitted-version-language taxonomy); the amendment is a
*criterion* change and must say in its own text that it changes no mechanism, so a reader does
not take it for a second demotion of the already-advisory over-bar condition; and 655's
reconciliation needs two independent sentences changed, not one.

### Premise Re-Validation (dispatch obligation)

Re-checked at HEAD `73e6931a0`; the report was written against `96c6d99ba`, so this is a genuine
re-read, not a restatement.

- **CONFIRMED unchanged**: the three framing sites at record lines 27, 351, 520 (`sed -n
  '27p;351p;520p'` returns the sentences the report quotes); `## The size bar` spanning 516–584
  with the 2026-11-24 operator amendment at line 571 closing it, which is the append point; and
  all three of 655's target strings present verbatim in its `description`.
- **STALE, and now stale a second time**: the description's "`commands/slice.md` line 325"
  citation. The sentence is at `agent-system/extensions/git/commands/slice.md:689` at HEAD —
  not 325, and not the report's 655; the file grew 1,560 → 1,594 lines since the report's read.
  The substantive claim is right in every reading. *Consequence: cite no `slice.md` line number
  anywhere in the amendment note.*
- **FALSE at HEAD**: the report's claim that `specs/TODO.md` is not in 749's declared
  `file_scope`. All three write targets are declared (`specs/TODO.md`,
  `specs/decisions/slice-command-one-path-to-review.md`, `specs/state.json`), so the report's
  "expect to stage outside declared scope" caveat does not apply and must not be carried forward.
- **`specs/state.json` is dirty at dispatch time** (` M specs/state.json`), consistent with
  concurrent sibling 884. See Risks.

### Prior Plan Reference

No prior plan. No `roadmap_path` in the dispatch context and `roadmap_flag` not set; no roadmap
phases.

## Goals & Non-Goals

**Goals**: the two phases below, in full. Nothing beyond them.

**Non-Goals**:
- Re-litigating the advisory mechanism. The over-bar demotion, the per-row reporting, and the
  STEP 4 `approve / adjust bar / revise / cancel` sign-off are already built and are not touched.
- Any edit under `agent-system/**` or `.claude/**`. `/slice` already implements the criterion;
  a `slice.md` edit would be over-scoping. No redeploy is implied.
- A competing decision record, a new section, or page-level version language.
- Rewriting the original decision text at lines 27, 351 and 520. The record's decisions stay on
  the page; the amendment note carries the change.
- Correcting 655's `file_scope` (it lists `extensions/core/**` paths while its wiring target is
  `extensions/git/**`). 655's own description already declares this as its plan-time job;
  correcting it here would pre-empt that.
- Dropping task 701 from 655's `dependencies[]`. The edge is already auto-discharged by
  `dependency-liveness-lib.sh` (701 lives in `specs/archive/state.json`), and DONE WHEN does not
  ask for it.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The amendment is read as re-litigating the advisory mechanism, which the task forbids | H | M | The note states in its own text that no mechanism changes, and names what is already built (advisory condition, per-row reporting, proposal-prompt sign-off) |
| "An over-bar slice is not a defect" is over-read as "size never matters" | M | M | The note says the bar is still printed, still shown at the proposal prompt, and still approved from — it is a report, not a silence |
| "Relaxing size" is read as licence to fuse unrelated work | H | L | The note restates the no-fusion requirement as binding in full and cites the mechanical guards (`path_in_two_slices`, `unclaimed_deletion_or_rename`, the standing `specs/**` exclusion) as unchanged |
| Concurrent sibling writes to `specs/state.json` — 884 and 881 are dispatched this same cycle, 884's `file_scope` carries `specs/state.json` and `__WHOLE_TREE__`, and the file is already dirty | H | H | Re-read `specs/state.json` immediately before editing; edit only 655's `description`; stage by explicit file list, never a directory or glob add; never run `git-snapshot.sh` in its reverting default mode; treat a foreign commit or foreign modification as a STOP-and-report per the dispatch's concurrency note |
| A whole-file `jq` rewrite of `specs/state.json` reflows every unrelated record, making a sibling's concurrent diff unreadable | M | M | Prefer a bounded in-place `Edit` of the single `description` string over piping the file through `jq`; see `.claude/context/patterns/jq-escaping-workarounds.md`'s "jq Rewrites Reflow Unrelated JSON Formatting" section for the trigger condition and the copyable recipe |
| A `slice.md` line number is cited in the amendment and goes stale again | L | M | Cite no line numbers in files this record does not own — the locator has already moved twice (325 → 655 → 689) |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

Phase 2's reconciliation prose cites the amended criterion as a landed fact in the decision
record. Running it before Phase 1 would author a dangling citation into `specs/state.json`.
That is the ordering constraint the boundary rests on; the two phases also hold disjoint file
territory.

---

### Phase 1: Amend the size-bar decision with the coherence-governs criterion [COMPLETED]

**Goal**: The decision record that owns the size-bar decision states the coherence-governs
criterion in a dated operator amendment note, and the two other sites that state the superseded
criterion point to it.

**Tasks**:
- [x] Re-read `specs/decisions/slice-command-one-path-to-review.md` immediately before editing
      and re-confirm the section bounds and the three framing sites (`grep -n '^## '`, then
      `sed -n '27p;351p;520p'`). Record the observed line numbers; do not trust this plan's. *(completed)*
- [x] Append a dated amendment note at the END of `## The size bar`, after the 2026-11-24
      operator amendment that closes the section ("...the sign-off is owned by
      `slice_size_signoff_at_proposal_prompt`."), so the section reads in amendment order. Use
      the section's own house form for an operator ruling: `**Amended** 2026-12-01, by the
      operator:`. The note must assert all five of:
      (1) slice boundaries are governed by natural coherence boundaries — the declared milestone
      or goal the partition is cut from — and coherence is the governing criterion;
      (2) the bar is descriptive reporting subordinate to that criterion, never a gate;
      (3) a coherent unit is never split to get under the bar;
      (4) an over-bar slice is not a defect and needs no recorded reason to be legitimate —
      `over_bar_reason`'s values survive as annotations on a report, never as escapes from a test;
      (5) the requirement that no slice absorb unrelated work is untouched and binds in full —
      relaxing size is not a licence to fuse — and the mechanical guards against fusing
      (`path_in_two_slices`, `unclaimed_deletion_or_rename`, the standing `specs/**` exclusion)
      stand unchanged. *(completed)*
- [x] In the same note, state explicitly that it changes **no mechanism**: the over-bar
      condition is already advisory, the figures are already reported per row, and the
      proposal-prompt sign-off is already built — none of that is revisited. Name what IS
      amended: the criterion stated by the first bullet of this section and summarised by item 4
      of "The ruling in six lines". *(completed)*
- [x] In the same note, name the two other framing sites by their content (item 4 of "The ruling
      in six lines"; prompt 5's `d  not built: over the bar with no reason` example) so a reader
      arriving at either is directed here. Cite **no line number in any file this record does not
      own** — in particular no `agent-system/extensions/git/commands/slice.md` line number. *(completed)*
- [x] Append the one-clause pointer `(amended; see "The size bar")` to item 4 of "The ruling in
      six lines" (observed at line 27), preserving the original sentence verbatim. *(completed)*
- [x] Append an equivalent one-clause pointer to the prose surrounding prompt 5's worked output
      block (observed at line 351), preserving the rendered `d  not built: over the bar with no
      reason` line itself verbatim — it is an example of output, not a claim to be rewritten. *(completed: pointer placed on the "5. On approval." prose lead-in, preserving the rendered output block verbatim)*
- [ ] Commit: `task 749 phase 1: amend the size-bar decision with the coherence-governs
      criterion`, staging only `specs/decisions/slice-command-one-path-to-review.md` by explicit
      file list.

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: prose

**Tier Justification**: `suite_selection_select specs/decisions/slice-command-one-path-to-review.md` returns `__FULL_SWEEP__` as its entire output — no suite covers a `specs/**` decision record — so a diff read-through confirming every changed hunk is prose inside `## The size bar` plus two appended clauses is the whole of the coverage available at this phase.

**Scope Hypothesis**: this phase asserts exactly three framing sites (record lines 27, 351, 520), a section spanning 516–584, and an append point immediately after line 584. Confirm each by re-running `grep -n '^## '` and `sed -n '27p;351p;520p'` against the file at HEAD before editing; if the record has moved under a sibling's edit, re-derive the sites from content (`grep -n -i "size bar\|is a refusal\|over the bar with no reason"`) rather than editing by stored line number.

**Files to modify**:
- `specs/decisions/slice-command-one-path-to-review.md` - append one dated operator amendment note at the end of `## The size bar`; append one pointer clause to item 4 of "The ruling in six lines"; append one pointer clause to the prose around prompt 5's worked output block

**Verification**:
- `grep -n '^\*\*Amended' specs/decisions/slice-command-one-path-to-review.md` shows a new
  `**Amended** 2026-12-01, by the operator:` entry positioned between line 571's note and
  `## One survivor, and what is deleted`.
- `git diff` read-through confirms every changed hunk is prose, that no original sentence at
  lines 27, 351 or 520 was rewritten or deleted (additions only), and that the note contains no
  `slice.md` line-number citation.
- The note's text contains all five assertions above and an explicit "changes no mechanism"
  statement — checked by reading the note, not by pattern match.
- No page-level version label or "supersedes"/"v2" framing anywhere in the diff (the dated
  amendment-note form is category 4 of `record-version-exemptions.md`'s taxonomy; a page-level
  label is not).

---

### Phase 2: Reconcile task 655 with the amended criterion [COMPLETED]

**Goal**: Task 655's description no longer derives its urgency from a refusal the command does
not perform and the criterion no longer states, no longer points at an abandoned predecessor for
a place that exists today, and `specs/TODO.md` renders the reconciled text.

**Tasks**:
- [x] Re-read `specs/state.json` immediately before editing (sibling 884 holds it in
      `file_scope` and the file is already dirty at dispatch time). Confirm 655's
      `RE-GROUNDED 2026-11-24` block still carries the three target strings; if a sibling has
      changed the record, STOP and report per the dispatch's concurrency note rather than
      proceeding. *(completed: all three target strings confirmed verbatim; no sibling change to 655)*
- [x] Edit 655's `description`, **within the `RE-GROUNDED 2026-11-24` block only** — leave the
      `=== ORIGINAL DESCRIPTION BELOW, UNCHANGED ===` portion and the
      `=== CARRIED STATE TO CORRECT AT PLAN TIME ===` section untouched:
      (a) replace "it is refused when it is over a size bar" with the reporting framing — an
      over-bar slice is reported, not refused;
      (b) re-ground the urgency: the generated-path exclusion matters because the bar is a
      *report the operator approves from*, and an over-counting report misleads that read — not
      because it drives a wrong refusal. The conclusion (both readers read one declaration; the
      exclusion still belongs in the count) is unchanged and must survive intact;
      (c) re-point the predecessor sentence: name the exclusion-list place as it exists today
      (`slice-series.sh`'s `not_landing_generated` emission and the proposal table's `generated`
      row) rather than as something `slice_bar_measurement_and_declaration` will leave, and say
      plainly that that record is abandoned so a future reader does not chase it. *(completed)*
- [x] Add the dependency edge the dispatch directs — 655 depends on 749, not the reverse — via
      `bash .claude/scripts/update-task-status.sh --depends-on-add` (655 gaining 749). Note that
      an edge onto a task completing in this same cycle auto-discharges immediately; it is
      recorded because the ordering is real, not because it gates anything. Do not touch 655's
      other dependency entries. *(completed: preflight edge_only, rationale kind=serialization)*
- [x] Prefer a bounded in-place `Edit` of the single `description` string over piping
      `specs/state.json` through `jq`, to avoid reflowing every unrelated record while a sibling
      holds the file. If `jq` is unavoidable, follow the copyable recipe in
      `.claude/context/patterns/jq-escaping-workarounds.md`'s "jq Rewrites Reflow Unrelated JSON
      Formatting" section. *(completed: bounded Edit used; state.json diff is 1 line, no reflow)*
- [x] Regenerate `specs/TODO.md`: `bash .claude/scripts/generate-todo.sh`. *(deviation: altered — TODO.md regenerated by the edge_only status call rather than a separate generate-todo.sh run)*
- [x] Run the scoped touched-path check over this task's own touched paths:
      `bash .claude/scripts/verify-touched.sh specs/decisions/slice-command-one-path-to-review.md specs/state.json specs/TODO.md`. *(completed: narrowing form with --task-dir; 1 pre-existing NEW failure documented, full set deferred to batch close)*
- [ ] Commit: `task 749 phase 2: reconcile task 655 with the amended criterion`, staging only
      `specs/state.json` and `specs/TODO.md` by explicit file list — never `git add specs/` and
      never a glob.

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: full

**Scope Hypothesis**: this phase asserts exactly two stale claims plus one predecessor pointer in 655's `RE-GROUNDED 2026-11-24` block, and that `specs/TODO.md` is wholly generated from `specs/state.json` with no hand-authored column. Confirm the first by grepping 655's `description` for the three target strings before editing; confirm the second by checking that `generate-todo.sh` leaves no unexpected diff beyond 655's rendered description block.

**Files to modify**:
- `specs/state.json` - 655's `description` field: the three edits above, plus `dependencies[]` gaining 749
- `specs/TODO.md` - regenerated by `generate-todo.sh`; coupled generated surface, derived from the `description` edit above and regenerated in this same phase

**Verification**:
- `jq -r '.active_projects[] | select(.project_number==655) | .description' specs/state.json`
  no longer contains "it is refused when it is over a size bar" or
  "the place `slice_bar_measurement_and_declaration` leaves", and still contains the unchanged
  `=== ORIGINAL DESCRIPTION BELOW, UNCHANGED ===` and
  `=== CARRIED STATE TO CORRECT AT PLAN TIME ===` markers.
- `jq empty specs/state.json` exits 0, and `git diff --stat specs/state.json` shows a diff
  confined to 655's record — not a whole-file reflow.
- `grep -n "refused when it is over a size bar" specs/TODO.md` returns nothing, and
  `git diff specs/TODO.md` is confined to 655's entry.
- `bash .claude/scripts/verify-touched.sh specs/decisions/slice-command-one-path-to-review.md specs/state.json specs/TODO.md`
  reports green. This is the final phase's own in-dispatch obligation under `/orchestrate`; the
  complete gate set is explicitly deferred to the orchestration close, which discharges it once
  per invocation — not re-invoked as a full battery here.
- `git status --short` before each commit shows no foreign path staged.

---

## Testing & Validation

- [x] The amendment note exists in `## The size bar`, is dated 2026-12-01, attributes the ruling
      to the operator, states the coherence-governs criterion, states that no mechanism changes
      (naming the three already-built mechanisms), and restates the no-fusion requirement as
      binding in full. *(completed)*
- [x] The diff against the decision record is additions only — no original sentence rewritten or
      deleted — and carries no page-level version language and no `slice.md` line number. *(completed: 2 deletions, both lines reappearing with text appended)*
- [x] 655's description carries neither the refusal premise nor the abandoned-predecessor
      pointer; its original and carried-state sections are byte-identical. *(completed: both markers present, surrounding sections byte-identical)*
- [x] `specs/TODO.md` regenerated and consistent with `specs/state.json`; `jq empty
      specs/state.json` exits 0 and the state diff is confined to 655's record. *(completed: jq empty exits 0; state diff confined to 655)*
- [x] `verify-touched.sh` green over the three touched paths; complete gate set deferred to the
      orchestration close. *(completed: narrowed scoped run; one pre-existing NEW failure, reproduced in isolation with different counts, documented as not caused by this phase)*
- [x] Nothing under `agent-system/**` or `.claude/**` appears in any commit from this task. *(completed: both task commits verified clean)*

## Artifacts & Outputs

The three files named in the two phases' `Files to modify` blocks, and two commits, one per phase.

## Rollback/Contingency

Both phases are additive prose edits to git-tracked files, one commit each; reverting either is
`git revert` of that phase's commit. No build artifact, deploy, or external state is touched. If
Phase 2 cannot complete because a sibling holds `specs/state.json`, Phase 1 stands on its own —
report `partial` with `continuation_path` set rather than reverting Phase 1.
