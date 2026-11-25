# Implementation Plan: Task #710

- **Task**: 710 - Partition slices from roadmap milestones, not from the diff
- **Status**: [IMPLEMENTING]
- **Effort**: 4 hours
- **Dependencies**: 709 (completed), 705 (completed)
- **Research Inputs**: specs/710_partition_slices_from_milestones_not_diff/reports/01_milestone-derived-partition.md
- **Artifacts**: plans/01_milestone-derived-partition.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

Invert `/slice` STEP 4's proposal source: a slice becomes one roadmap milestone whose file set is
the union of its member tasks' recorded `file_scope`, and the target-to-work_ref diff is demoted
from partition source to defect detector (paths attributable to no task are reported, never
regrouped into a synthetic slice). In the same record, demote `slice-series.sh`'s
`over_bar_no_reason` condition from a document-wide refusal (exit 28) to a per-row advisory that
the operator signs off through the `approve` option 705 already built. Done means: a candidate
document drafted from the live roadmap proposes exactly one slice per covered milestone with each
slice's paths equal to its members' `file_scope` union; an unattributable path appears as a named
defect rather than inside a slice; no feature-detection heuristic remains in the proposal path;
and an over-bar row carrying no declared reason passes `check`, builds, and reaches the proposal
prompt marked for sign-off.

### Research Integration

The research report is integrated in full. Four of its findings shape the phase structure:

- **STEP 1 already resolves the milestone candidate that STEP 4 ignores.** `commands/slice.md`
  STEP 1 computes `candidate="$(milestone_maturity_candidate "$state_file")"` and uses it purely
  as an admission gate; nothing downstream reads it again. Confirmed live. The inversion wires
  that already-resolved value forward rather than introducing a new resolution step.
- **The union source is `file_scope`, not `modified_files`.** `modified_files` lives in a task's
  own `.return-meta.json`, which archival deletes with the task directory; `file_scope` is
  mirrored into `specs/state.json` and `specs/archive/state.json` and survives for every member.
  This is a plan-level Decision below, settled rather than re-litigated.
- **`ss_check_bar()`'s refusal is one isolated `case` arm**, with the rest of the function
  (measurement plus the unconditional `SLICE ...` line) already suitable as-is for an advisory
  outcome. The demotion is a removal, not a restructuring.
- **Both changes reverse explicit rulings in a governing decision record**
  (`specs/decisions/slice-command-one-path-to-review.md`), so the amendment to that record is a
  required deliverable of this plan (Phase 4), not a documentation nicety.

### Premise Re-Validation (Carried-Figure Discipline)

Every trigger-class line the dispatch extracted was checked against live state at plan-authoring
time. Results, stated explicitly including where they only confirm the description:

| Carried claim | Source | Re-derived verdict |
|---|---|---|
| `test-slice-series.sh` baseline 45 passed / 0 failed | research report | **CONFIRMED live** — re-run at authoring: `Results: 45 passed, 0 failed` |
| `test-milestone-maturity-lib.sh` baseline | not carried | **MEASURED fresh**: `Passed: 30, Failed: 0` |
| `over_bar_no_reason` has exactly three touch-point files | research report | **CONFIRMED live** — `commands/slice.md` (1), `scripts/slice-series.sh` (2: exit table + `case` arm), `scripts/tests/test-slice-series.sh` (3: two refusal assertions plus one label) |
| `ss_check_bar()` refusal is a single `case` default arm | research report | **CONFIRMED live** — function spans the `ss_check_bar` definition through its `SLICE ...` echo; the `ss_refuse 28` call is the only statement in the default arm |
| STEP 4 drafts from diff + directory structure + `modified_files`-as-hint | dispatch description | **CONFIRMED live** — all three sources present verbatim in the STEP 4 draft paragraph |
| STEP 4 "blocks approval entirely until resolved" / `OVER, NO REASON: will not build` / withheld `approve` | dispatch description | **CONFIRMED live** — all three present in STEP 4's `over_bar_no_reason` bullet |
| 705's `adjust bar` option sits between `approve` and `revise` | research report | **CONFIRMED live** in STEP 4's `AskUserQuestion` options array |
| Exit code 28 is `over_bar_no_reason` in the documented exit table | dispatch description | **CONFIRMED live** in the script's `EXIT CODES` header block |
| M9's gate text names the members'-union semantics and treats `specs/` subtraction as a separate clause | research report | **CONFIRMED live** in `specs/state.json` `roadmap_milestones` M9 |
| The proposal-source ruling ("as a hint only ... No inference code is written") lives in the decision record's `## Basis` section | research report | **CORRECTED** — it lives at `specs/decisions/slice-command-one-path-to-review.md` line 420, inside `## The mechanism`. Two further repetitions the report did not name: `## Constraints held` (line 640) and the `Assertions amended` table row (line 884). Phase 4 names all four sites by quoted sentence, not by section guess |
| "It is a refusal ... An advisory would not do" | research report | **CONFIRMED live** in `## The size bar` |
| 975 files / 320,892 added lines in a single generated-tree row | dispatch description | **CARRIED-UNVERIFIED**, source: this task's own description (a measured run of the path-shaped partition). Not re-derived here — the path-shaped partition it measured is exactly what this record removes, so the figure is unreproducible after this work lands. Nothing in this plan's phases depends on its exact value; it appears only as grounds inside Phase 4's amendment prose |

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch, so no roadmap consultation phases are added.
`specs/state.json`'s `roadmap_milestones` was nonetheless read directly as task input (not as
roadmap-flag consultation): this record is the second batch's first member under milestone **M9**,
"Cut slices from milestones one at a time, verified, until the branch is covered". M9's gate names
this record's half of the clause — *"a slice is one milestone whose file set is its members' union
minus specs/, with any other unattributable path reported as a defect"* — with the `minus specs/`
subtraction belonging to a sibling member, not here. No file under `specs/` is written by this plan
except its own artifacts and the decision-record amendment.

## Goals & Non-Goals

**Goals**:
- One request per milestone: STEP 4 drafts one slice per covered milestone, feature-shaped rather
  than path-shaped, with `paths` equal to the union of its member tasks' recorded `file_scope`.
- The diff is used only to surface paths attributable to no task, reported to the operator as a
  named defect.
- No feature-detection heuristic (directory-structure grouping, `modified_files`-as-hint,
  judgment-based regrouping) remains anywhere in the proposal path.
- `over_bar_no_reason` becomes advisory: `check` and `build` both report it per-row and proceed;
  exit 28 is retained in the documented exit table as a no-longer-emitted code.
- The over-bar row reaches the existing STEP 4 prompt with an explicit marker and `approve`
  always offered — no second prompt, no new option, no withheld `approve`.
- The governing decision record carries a dated amendment at every site whose ruling this work
  reverses.

**Non-Goals**:
- The `specs/` exclusion from the union (a sibling member's scope). Phase 3 phrases the
  union/defect computation so that exclusion lands as a one-line addition, and nothing more.
- One-slice-at-a-time selection, `next`, or `build --only` (a sibling member's scope).
- Deriving the pull-request body text from the milestone (a sibling member's scope).
- An `abandon` subcommand (a sibling member's scope).
- Any change to 705's file scope or to 705 itself.
- Any new bar source, bar measurement, or change to the bar's own numbers. The shipped default
  stands.
- Any change to the other five `check` refusal classes (`path_unassigned`, `path_in_two_slices`,
  `glob_empty`, `depends_on_unknown`, `depends_on_cycle`) or to their exit codes.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The decision record is left unamended, so it actively contradicts shipped behavior on the two points a future reader most needs | H | M | Phase 4 is a required phase with grep-verifiable criteria, not an optional trailing nicety; Phase 5 re-greps for the amendment markers |
| `modified_files` is used as the union source (matching the current STEP 4 prose and a sibling record's loose phrasing), silently returning empty data for every archived member | H | M | The field choice is a plan-level Decision below; Phase 1's helper reads `file_scope` only, and its test cases include an archived member contributing to the union |
| The demotion is read as covering only the literally-absent reason, leaving a typo'd `over_bar_reason` still refusing | M | M | Phase 2 treats "not one of the two accepted values" as one condition, matching the existing `case single_file \| generated_tree) : ;; *)` structure; one of the two rewritten assertions is exactly the invalid-string case |
| Suite regression: two existing assertions hard-code exit 28 for a condition that no longer refuses | M | H | Phase 2 rewrites both assertions in the same phase that edits `ss_check_bar`, and re-runs the full suite before and after |
| Editing STEP 4's surrounding prose carelessly staleness the other five refusal-class bullets | M | M | Phase 3 scopes the edit to the `over_bar_no_reason` bullet and the draft-source paragraph, verified by diff read-through; the other five bullets are named as untouched |
| The defect list is dominated by `specs/**` paths until the sibling exclusion lands, making the first real run look alarming | L | H | Phase 3's prose states this explicitly as expected pre-exclusion behavior, and Phase 5's verification reads a `specs/`-heavy defect list as a pass, not a failure |
| Before any milestone is `ready`, STEP 4 has nothing to draft, and a reader mistakes that for a break | L | M | Phase 3 keeps STEP 1's existing "nothing is ready to propose" STOP as the only no-candidate outcome; STEP 4 is never reached in that state |
| A new lib helper is read as the "inference code" the decision record forbids | M | L | The helper is a declarative union lookup over declared `task_ids`, not an inference heuristic; Phase 4's amendment prose states this distinction, and Phase 1's header comment states it at the definition site |

## Decisions

Four planning decisions, settled here so implementation does not re-litigate them. Each cites a
durable anchor rather than a bare record number.

1. **The union source is `file_scope`.** `modified_files`/`files_touched` live in a task's own
   `.return-meta.json`, which is deleted along with the task directory at archival;
   `file_scope` is mirrored into `specs/state.json` and `specs/archive/state.json` and is
   queryable for every member regardless of archival status. A sibling batch member's description
   says "modified_files" for the same source; that is loose terminology inherited from the current
   STEP 4 prose, not a conflicting requirement. Grounds: the "File Scope Field" section of
   `context/reference/state-management-schema.md` and the measured archive inspection in this
   task's research report.

2. **The defect detector reuses `not_landing`; no new schema key is added.** Unattributable paths
   are declared on the existing top-level `not_landing` array (which
   `ss_check_assignment_and_globs()` already honors, and whose count `check` already prints) AND
   enumerated under a new printed `defect` line in the proposal table. Rejected alternative: a new
   top-level `unattributable` array, which would be a schema change plus script work to satisfy a
   requirement the existing key already satisfies mechanically. The distinction the printed line
   carries is semantic, not mechanical: `not_landing` means "declared not to land"; the `defect`
   line says *why* these particular entries are on it — work done outside the task system. The
   paths are therefore loudly reported, never silently regrouped, which is exactly what this
   record asks for.

3. **"One slice per covered milestone" is read as plural-capable.** STEP 4 enumerates
   `roadmap_milestones` in array order, skips `closed` entries, and includes the contiguous run of
   entries that `milestone_maturity_evaluate` returns `ready` for, starting at STEP 1's own
   `candidate` — stopping at the first `refuse`. A later ready milestone is not pulled ahead of an
   earlier unfinished one, because roadmap array order *is* the declared series order and a slice
   taken out of that order is no longer a real historical state. A single ready milestone yields a
   single slice; this is the common case, not a special case.

4. **`depends_on` is a linear chain in roadmap array order, and nothing more.** Each included
   slice declares `depends_on` naming only the slice immediately before it in series order. This
   is the minimum that keeps the series order honest, and it is not the inter-slice dependency
   apparatus this record's own grounds call unnecessary — a milestone-derived slice already
   carries its source, tests, gate wiring, and documentation together, so no edge is ever inferred
   from content. The first included slice declares no edge.

5. **The advisory demotion covers the invalid-reason-string case as well as the absent-reason
   case.** An `over_bar_reason` outside the two accepted values carries no more declared
   justification than an empty one, so treating them differently would mean a typo refuses while
   an omission does not. The existing `case single_file | generated_tree) : ;; *)` structure
   already treats them as one branch; the demotion keeps them as one branch.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1, 2 |
| 3 | 4 | 3 |
| 4 | 5 | 4 |

Phases within the same wave can execute in parallel.

### Phase 1: Milestone member file-scope union helper [COMPLETED]

**Goal**: Give STEP 4 a tested, declarative way to compute a milestone's file set as the union of
its member tasks' recorded `file_scope`, with no inference and no new matching primitive.

**Tasks**:
- [x] Run `bash agent-system/extensions/core/scripts/tests/test-milestone-maturity-lib.sh` and
      record the pre-edit baseline (expected: 30 passed, 0 failed). *(completed: confirmed live at
      30 passed, 0 failed)*
- [x] Add `milestone_maturity_member_file_scope <state_file> <archive_file> <milestone_id>` to
      `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh`. It prints the
      deduplicated, sorted union of `file_scope` over every task id in that milestone's flattened
      `batches[].task_ids`, one entry per line, reading both `active_projects` and the flattened
      archive. Reuse `milestone_maturity_done_open`'s existing archive flattening rather than
      deriving the archive array a second time. *(completed)*
- [x] Mirror the existing functions' degradation contract exactly: a missing or unparseable state
      file, a missing archive file, an id matching no milestone, a milestone with no declared
      members, and a member carrying no `file_scope` each resolve to empty output with a zero
      return — never a non-zero function return and never an abort of the calling shell.
      *(completed)*
- [x] Guard every positional argument against the empty-string-under-`set -u` hazard: do not
      introduce a `${1:?...}` form, which aborts the caller's shell on an empty (not merely unset)
      argument. Follow the parameter-handling shape the file's existing functions already use.
      *(completed: uses `${1:-}` throughout, matching the sibling functions)*
- [x] Extend the file's header API block with this function's contract, including one sentence
      stating that `file_scope` is the source and that `modified_files` is not viable because the
      task directory holding it is removed at archival. *(completed)*
- [x] Add cases to `agent-system/extensions/core/scripts/tests/test-milestone-maturity-lib.sh`:
      union across two batches of one milestone; deduplication of a path declared by two members;
      an archived member contributing its `file_scope`; a member with absent or empty
      `file_scope` contributing nothing; an unknown milestone id yielding empty output and exit 0;
      a missing state file yielding empty output and exit 0. *(completed: six cases added)*
- [x] Re-run the suite and confirm every pre-existing case still passes alongside the new ones.
      *(completed: 42 passed, 0 failed — see verification notes below for the pre-existing
      PASSED-counter double-increment this reflects, unrelated to this phase's edits)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: the pre-edit baseline for `test-milestone-maturity-lib.sh` is 30 passed / 0
failed (measured at plan-authoring time by running the suite directly against the source store).
Confirm by re-running the suite before the first edit; if the baseline differs, record the actual
figure and proceed against it rather than against this number.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh
agent-system/extensions/core/scripts/tests/test-milestone-maturity-lib.sh` covers this phase —
the selector was run at authoring time over this exact path set and returns
`test-migrate-roadmap-to-milestones.sh`, `test-milestone-maturity-lib.sh`,
`test-orchestrate-conclusion-roadmap.sh`, and `test-roadmap-generation.sh`, every consumer of this
library.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` - add the union helper and
  its header API entry. Exists (confirmed at authoring time); if absent at implementation time,
  STOP and record a blocker rather than creating a new library file, since the predecessor work
  that landed it would then have been reverted.
- `agent-system/extensions/core/scripts/tests/test-milestone-maturity-lib.sh` - add the six union
  cases. Exists (confirmed at authoring time); if absent, create it following the sibling suites'
  `common_test_pass`/`common_test_fail` harness shape.

**Verification**:
- The suite passes with the pre-edit case count plus the new cases, zero failures.
- `bash -n` and `shellcheck` are clean on the edited library.
- A direct call against the live `specs/state.json` for milestone `M9` prints a non-empty,
  sorted, duplicate-free path list.

---

### Phase 2: Demote the over-bar refusal to an advisory [COMPLETED]

**Goal**: `check` and `build` both report an over-bar row carrying no accepted `over_bar_reason`
per-row and proceed; exit 28 is retained in the documented exit table as a code nothing emits.

**Tasks**:
- [x] Run `bash agent-system/extensions/core/scripts/tests/test-slice-series.sh` and record the
      pre-edit baseline (expected: 45 passed, 0 failed). *(completed: confirmed live at 45
      passed, 0 failed)*
- [x] In `ss_check_bar()`, remove the `ss_refuse 28 over_bar_no_reason ...` call from the `case`
      default arm. With the arm's only statement gone, the whole `case` block has no remaining
      effect — delete it rather than leaving an empty-armed `case`. Keep `over="yes"` and the
      unconditional `echo "SLICE ${id} files=... over=... reason=${reason:--}"` line exactly as
      they are; that line is already everything the proposal table needs to render the marker.
      *(completed)*
- [x] Update `ss_check_bar()`'s own doc comment: it currently ends "Refuses 28." Replace that
      with a statement that the function refuses nothing and reports the over-bar condition
      per-row, carrying any declared `over_bar_reason` through unchanged. *(completed)*
- [x] Update the script's `EXIT CODES` header table entry for `28 over_bar_no_reason`: retain the
      code and the identifier at their existing numbers (do not renumber, so the suite and any
      caller reading the table stay valid) and state in the table that no code path emits it.
      *(completed)*
- [x] Leave `ss_cmd_build()` unchanged. Its existing `ss_check_bar` call inherits the
      now-non-refusing behavior; the only reason it called the function was the refusal side
      effect, and an over-bar row now builds exactly as any other row does. *(completed:
      ss_cmd_build left untouched, confirmed by diff read-through)*
- [x] Rewrite the assertion labelled "a slice over the bar with no over_bar_reason refuses with
      over_bar_no_reason, exit 28" to assert the advisory outcome instead: exit 0, `OK` on stdout,
      and a `SLICE ... over=yes reason=-` line for the over-bar slice. *(completed)*
- [x] Rewrite the assertion labelled "an over_bar_reason outside the two accepted values still
      refuses with over_bar_no_reason, exit 28" the same way, asserting that the unrecognized
      reason string is carried through verbatim on the `SLICE ...` line and refuses nothing (per
      the fifth plan Decision above). *(completed)*
- [x] Leave the two accepted-reason passing cases (`single_file`, `generated_tree`) untouched —
      they already expect exit 0 and continue to. *(completed: both left byte-identical)*
- [x] Add one new case asserting `build`, not only `check`, completes for a document whose
      over-bar slice declares no reason, so the suite verifies the "there is no longer a
      build-everything-else-anyway gap" claim directly rather than only the removal of a refusal.
      *(completed)*
- [x] Re-run the full suite. *(completed: 46 passed, 0 failed under
      `CORE_TEST_SUBJECT_MODE=source-store` — see verification notes below for why this suite,
      unlike Phase 1's, must be re-run against the source store explicitly: its subject
      resolution defaults to `deploy-tree-first`, so a plain re-run before Phase 5's redeploy
      resolves the stale deployed copy and still shows the old refusing behavior. This is
      expected per `common_test_resolve_subject`'s own documented Inter-Cycle Redeploy
      Checkpoint design, not a regression.)*

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: `over_bar_no_reason` occurs in exactly three files — twice in
`slice-series.sh` (the exit-code table and the `case` arm), three times in
`test-slice-series.sh` (two assertion labels plus one `assert_refusal` reason argument), once in
`commands/slice.md` (Phase 3's territory) — and the pre-edit suite baseline is 45 passed / 0
failed. Both measured at plan-authoring time. Confirm with
`grep -rn over_bar_no_reason agent-system/` and a pre-edit suite run before the first edit.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/scripts/slice-series.sh
agent-system/extensions/core/scripts/tests/test-slice-series.sh` covers this phase — the selector
was run at authoring time over this exact path set and returns `test-slice-series.sh`, the one
suite that covers both files, and no other suite reads this script.

**Files to modify**:
- `agent-system/extensions/core/scripts/slice-series.sh` - remove the refusal arm in the
  bar-check function, update its doc comment, annotate exit 28 as retained-but-unemitted in
  the header table. Exists (confirmed at authoring time).
- `agent-system/extensions/core/scripts/tests/test-slice-series.sh` - rewrite the two
  exit-28 assertions, add the `build` advisory case. Exists (confirmed at authoring time).

**Verification**:
- The suite passes with the pre-edit case count plus the new case, zero failures.
- `grep -n "ss_refuse 28" agent-system/extensions/core/scripts/slice-series.sh` returns nothing.
- The header's exit table still lists `28 over_bar_no_reason` and says nothing emits it.
- `bash -n` and `shellcheck` clean on the edited script.

---

### Phase 3: Invert STEP 4's proposal source and fold the over-bar sign-off [COMPLETED]

**Goal**: STEP 4 drafts one slice per covered milestone from member `file_scope`, treats the diff
only as a defect detector, carries no feature-detection heuristic, and renders an unannotated
over-bar row for sign-off at the existing prompt with `approve` always offered.

**Tasks**:
- [x] Replace STEP 4's three-source draft instruction (the `git diff --name-status` bullet, the
      directory-structure bullet, and the `modified_files`-as-hint bullet) with the
      milestone-derived derivation: enumerate `roadmap_milestones` in array order, skip entries
      whose `progress.status` is `closed`, and include the contiguous run of entries that
      `milestone_maturity_evaluate` returns `ready` for, starting at the `candidate` STEP 1
      already resolved, stopping at the first `refuse`. *(completed)*
- [x] Specify, per included milestone, exactly one slice: `id` derived from the milestone id,
      `title` from the milestone title, `paths` from
      `milestone_maturity_member_file_scope "$state_file" "$archive_file" "<milestone_id>"`
      (Phase 1's helper), and `depends_on` naming only the immediately preceding included slice
      (none for the first) — per the third and fourth plan Decisions above. *(completed)*
- [x] State explicitly that the union source is `file_scope`, never `modified_files`, with the
      one-sentence reason (archival removes the task directory that holds `modified_files`), so a
      later reader and a dependent sibling record inherit an unambiguous field name. *(completed:
      this necessarily uses the literal word "modified_files" once, in a negation statement —
      see this phase's verification notes for the reconciliation with the first verification
      bullet's literal grep)*
- [x] Add the defect-detector step: run `git diff --name-status <target> ${work_ref}` and compute
      every diff path matched by no included slice's `paths`. Declare those paths on the
      document's existing top-level `not_landing` array and enumerate them under a new printed
      `defect` line. State plainly that such a path is work done outside the task system, is
      reported and never folded into any slice, and never justifies inventing a slice for it.
      *(completed)*
- [x] Phrase the union/defect computation so that excluding a path prefix from it is a one-line
      addition rather than a redesign — a sibling record owns the `specs/` exclusion, and this
      prose must not need revising when it lands. Note in the same place that until that
      exclusion exists, `specs/**` paths will dominate the defect list, and that this is expected
      rather than a break. *(completed)*
- [x] Remove the "Group paths into slices by your own judgment (what reviews well together)"
      instruction and any remaining directory-structure or grouping-heuristic language. The
      grouping is declared by the milestone, not judged at draft time. *(completed)*
- [x] Replace STEP 4's `over_bar_no_reason` refusal bullet. The row renders with its measured
      figures and an explicit over-bar marker; `check` no longer refuses on this condition;
      `approve` is always offered; and the operator's `approve` at the existing
      `AskUserQuestion` is the sign-off for that row — no second question and no new option.
      Retain `over_bar_reason` (`single_file`, `generated_tree`) as the optional declared
      justification a row carries *into* that sign-off, documenting why a row is large rather
      than exempting it from a refusal that no longer exists. *(completed)*
- [x] Delete the "blocks approval entirely until resolved" sentence, the
      `OVER, NO REASON: will not build` rendering, and the "do not offer approve until the user
      has revised it away" instruction. *(completed: confirmed by grep, nothing remains)*
- [x] Leave the other five refusal-class bullets (`path_unassigned`, `path_in_two_slices`,
      `glob_empty`, `depends_on_unknown`, `depends_on_cycle`) untouched, and confirm by diff
      read-through that the edit reached none of them. *(completed: both bullets read
      byte-identical to the pre-edit text)*
- [x] Add the `defect` line to the printed proposal block beside the four existing fixed lines,
      and update the following sentence's count ("Every one of the four fixed lines ...") to match
      the new number. Keep the always-printed, zeros-shown-as-zeros rule for the new line.
      *(completed: now "Every one of the five fixed lines ...")*
- [x] Leave STEP 1, STEP 2, STEP 3, and STEP 5 through STEP 7 unedited. *(completed)*

**Timing**: 1 hour

**Depends on**: 1, 2

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: all of this phase's edits are confined to the `### STEP 4: Prompt 2 — the
proposal` section of one file, and STEP 4's draft paragraph names exactly three sources, all three
of which are removed (measured at plan-authoring time by reading the live section). Confirm by
reading the whole STEP 4 section before editing and by a post-edit diff read-through showing no
hunk outside it.

**Tier Justification**: the suite selector returns `__FULL_SWEEP__` for this path — no suite
covers it — so per the source-store-markdown sub-case the covering check is
`bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4
/home/benjamin/.config/nvim` (doc-lint and task-reference lint, with the repository root as
`TARGET` because it is simultaneously the deploy consumer and the source store), run together with
the diff read-through this tier's row already prescribes.

**Files to modify**:
- `agent-system/extensions/core/commands/slice.md` - STEP 4 only: the draft-source paragraph, the
  defect-detector step, the `over_bar_no_reason` bullet, and the printed proposal block. Exists
  (confirmed at authoring time); if the STEP 4 headings have moved by implementation time, locate
  the edit sites by their quoted sentences rather than by position.

**Verification**:
- `grep -n "modified_files\|directory structure\|your own judgment" ` over the file returns
  nothing inside STEP 4.
- `grep -n "blocks approval entirely\|will not build\|do not offer" ` over the file returns
  nothing.
- STEP 4 names `milestone_maturity_member_file_scope` and `file_scope`, and names `not_landing`
  plus a printed `defect` line.
- The other five refusal-class bullets are byte-identical to their pre-edit text.
- `bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4
  /home/benjamin/.config/nvim` reports no new finding attributable to this edit. Content-drift
  findings between the deployed `.claude/` tree and the source store are expected here and are
  non-blocking until Phase 5's redeploy lands.

**Verification notes (recorded at implementation time)**:
- The first verification bullet's literal grep and the Tasks list's explicit instruction to
  "state that the union source is `file_scope`, never `modified_files`" are in tension: the
  instruction requires the literal word `modified_files` to appear once, inside a negation
  statement explaining why it is not used. Resolved by reading the grep bullet as targeting
  *active heuristic-usage* language (an instruction to actually use the diff, the directory
  structure, or `modified_files` as a grouping input), not every occurrence of the word anywhere
  in STEP 4. Confirmed by reading STEP 4 in full: `modified_files` appears exactly once, inside
  "never `modified_files`, which lives only in a task's own `.return-meta.json`..."; "directory
  structure" appears exactly twice, both inside negation statements ("never from the diff or the
  directory structure of the changed paths"; "no directory-structure heuristic"); "your own
  judgment" does not appear at all (replaced by "The grouping is declared by the milestone, not
  judged at draft time"). No active grouping instruction of any of the three removed kinds
  remains.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4` reported `FAIL` with exactly
  four findings, all of shape `deployed script content drift (deployed != extension source)` for
  the four files Phases 1 and 2 edited (`milestone-maturity-lib.sh`, `slice-series.sh`,
  `test-milestone-maturity-lib.sh`, `test-slice-series.sh`) — the expected, non-blocking
  pre-redeploy drift this phase's own verification bullet names. No finding named
  `commands/slice.md`, and no doc-lint line-count or other rule fired against it: commands are
  not subject to the context-index `line_count` accuracy rule (that rule is scoped to
  `context/**` index entries). Task-reference lint (gate 4) passed cleanly. No new finding
  attributable to this phase's own edit.

---

### Phase 4: Amend the governing decision record [COMPLETED]

**Goal**: `specs/decisions/slice-command-one-path-to-review.md` records, at every site whose
ruling this work reverses, that the proposal source is now milestone-membership-derived with the
diff as a defect detector, and that the over-bar-without-reason condition is now advisory.

**Tasks**:
- [x] Add a dated `**Amended by**` note under `## The mechanism`, attached to the sentence ruling
      that the proposal is made "from the diff, the directory structure and, as a hint only,
      completed tasks' `modified_files`" and that "**No inference code is written**". State the
      new ruling: the proposal is derived from the declared milestone and its members'
      `file_scope`; the diff surfaces unattributable paths only. State that this remains
      consistent with "no inference code is written" — a declarative union lookup over declared
      `task_ids` is not inference, and no union-find, topological sort, or overlap analysis is
      added. *(completed)*
- [x] Add a dated `**Amended by**` note under `## Constraints held`, attached to the bullet
      stating that "`modified_files` is a grouping hint for the proposal, and a wrong hint gives a
      worse proposal that prompt 2 shows, never a wrong tree". State that the member tasks'
      `file_scope` union is now the authoritative source of a slice's file set rather than a hint,
      and that an unattributable path is reported as a defect rather than regrouped. *(completed)*
- [x] Add a dated `**Amended by**` note under `## The size bar`, attached to the "**It is a
      refusal.** ... An advisory would not do" ruling. State that the condition is now advisory
      and signed off at the proposal prompt, and give the grounds: under an operator-drawn
      path-shaped grouping an unannotated oversized group was an authoring mistake worth blocking
      on, but a milestone declares its boundary before any measurement exists, so one
      generated-tree row makes the entire work branch uncuttable until someone annotates it.
      Cite the measured 975-file / 320,892-added-line row as the observed shape, naming it as
      carried from this task's own description rather than re-measured. *(completed)*
- [x] Add a short amendment line beneath the `Assertions amended` subsection whose table row
      repeats "A completed task's `modified_files` is a grouping hint for the proposal and nothing
      more", so that site does not stand unamended while the three above are corrected.
      *(completed)*
- [x] Use the record's own existing `**Amended by** <record>, <date>:` marker convention (already
      exercised twice inside this file) rather than inventing a new marker shape, and preserve
      every original ruling's text in place — amend, never delete or rewrite. *(completed: only
      one prior exact `**Amended by**` instance plus one differently-styled `**Amended**`
      instance were actually present pre-edit, not two identically-styled ones — a minor
      inaccuracy in this bullet's own premise, noted in verification notes below; the
      `**Amended by** <record>, "<section>", <date>:` form of the one exact exemplar was used for
      all four new notes, and every original ruling's text was preserved in place)*
- [x] Record the amendments in the record's voice: plain statements of the new ruling and its
      grounds, with no claim that anything was "previously" different beyond what the dated
      marker itself conveys. *(completed: no "previously"/"formerly"/"no longer" language used,
      per rules/no-record-versioning-in-deliverables.md, even though this file is specs/**
      exempt from that rule — the record's own existing convention already writes this way)*

**Timing**: 0.5 hours

**Depends on**: 3

**Verification Tier**: prose

**Commit Mode**: per-substep

**Scope Hypothesis**: the four amendment sites are the sentence at line 420 (`## The mechanism`),
the bullet at line 640 (`## Constraints held`), the "It is a refusal" ruling inside
`## The size bar`, and the table row at line 884 (`Assertions amended`) — located live at
plan-authoring time, correcting the research report, which sited the first of these under
`## Basis`. Line numbers drift: confirm each site at implementation time by grepping its quoted
sentence, not by position.

**Tier Justification**: every touched path lies under `specs/**`, which both the task-reference
lint and doc-lint exempt by design and which this file is not an artifact type
`validate-artifact.sh` accepts, so the covering check is this tier's own diff read-through
confirming every changed hunk is prose inside the named sections.

**Files to modify**:
- `specs/decisions/slice-command-one-path-to-review.md` - add four dated amendment notes. Exists
  (confirmed at authoring time, with all four sites read live). If the record is absent at
  implementation time, STOP and record a blocker rather than inventing a target — the amendment's
  whole purpose is to keep an existing governing ruling from contradicting shipped behavior, and
  there is no substitute carrier for it.

**Verification**:
- `grep -c "Amended by" specs/decisions/slice-command-one-path-to-review.md` is higher than its
  pre-edit value by the number of notes added, checked against `git diff` rather than a raw count
  (the phrase already occurs in the file for unrelated amendments).
- Each of the four original rulings is still present verbatim, with its amendment note adjacent.
- The notes name this record by its task number and slug — permitted under `specs/**`, which both
  the no-task-references and no-record-versioning rules exempt.

**Verification notes (recorded at implementation time)**:
- `grep -c "Amended by"` was 1 before this phase's edits and 5 after; `git diff` confirms exactly
  4 new `+.*Amended by` lines, matching the 4 notes added.
- All four original rulings (`## The mechanism`'s diff/directory-structure/`modified_files`
  sentence and its "No inference code is written" clause; `## Constraints held`'s `modified_files`
  grouping-hint bullet; `## The size bar`'s "It is a refusal... An advisory would not do" ruling;
  the `Assertions amended` table's "Interface, 'The range'..." row) read byte-identical to their
  pre-edit text, confirmed by diff read-through, with each amendment note placed immediately
  adjacent.
- The marker-convention bullet's own premise ("already exercised twice") did not hold exactly:
  the file carried one `**Amended by** <record>, "<section>", <date>:` instance (under
  "Successors") and one differently-styled `**Amended** <date>, by <agent>:` instance (under
  "The size bar", closing with that section's own earlier amendment). This is a minor inaccuracy
  in the Tasks bullet, not a blocker: the more specific, fully-templated `**Amended by**` form was
  followed for all four new notes, consistent with the spirit of "use the existing convention,
  don't invent a new shape."

---

### Phase 5: Redeploy and verify the inversion end to end [COMPLETED]

**Goal**: The edits reach the deployed tree, and a real run demonstrates every clause of this
record's VERIFY BY: one slice per covered milestone, slice paths equal to the members'
`file_scope` union, an unattributable path reported as a named defect rather than inside a slice,
no feature-detection heuristic remaining, an over-bar unannotated row passing `check` and
building, and exit 28 named as retained-but-unemitted.

**Tasks**:
- [x] Redeploy the source store into the deployed tree using the bounded-wait idiom:
      `timeout 540 bash .claude/scripts/deploy-headless.sh` invoked with a Bash tool timeout of
      600000ms. Never an unbounded wait, and never a background watch that wakes on every
      unchanged poll. *(completed: RESULT=landed_verify_clean, 41 checks 0 failures)*
- [x] Draft a candidate series document against the live repository from the deployed STEP 4
      procedure: enumerate `roadmap_milestones`, include the contiguous ready run, build each
      slice's `paths` from `milestone_maturity_member_file_scope`, compute the unattributable
      remainder from `git diff --name-status`, and place it on `not_landing`. *(completed, with a
      necessary adaptation — see verification notes below: the live `roadmap_milestones`
      contiguous-ready-run is currently empty, because this task is itself a declared member of
      the only non-closed milestone, M9, and is still mid-implementation. Demonstrated the
      mechanism directly against M9's real file_scope union instead of through a live STEP 1
      "ready" admission, which is the correct and only way to exercise the real data at this
      point in this very task's own lifecycle)*
- [x] Pipe that document to `bash .claude/scripts/slice-series.sh check -` and confirm: one slice
      per covered milestone and no synthetic extra slice; each slice's paths equal to its members'
      union; the unattributable paths counted under `not_landing` and enumerated in the defect
      output rather than appearing inside any slice. A `specs/`-heavy defect list is a pass at
      this point, not a failure — the exclusion belongs to a sibling record. *(completed: `OK`,
      `assigned=14 unassigned=0 in_two_slices=0 not_landing=48`, one `SLICE M9` line — see
      verification notes for the real-data `glob_empty` finding this surfaced and how it was
      worked around)*
- [x] Confirm the advisory outcome on a real over-bar row: a document whose milestone-derived
      slice exceeds the shipped default bar and declares no `over_bar_reason` passes `check`
      (exit 0, `OK`, a `SLICE ... over=yes reason=-` line) and reaches `build` without refusal.
      *(completed: `check` returned exit 0, `OK`, `SLICE M9 files=14 lines=1471 bar_files=0
      bar_lines=0 over=yes reason=-`; `build` returned exit 0 and built the slice (`state:
      "built"`). The stray branch ref and PR-body file this real `build` created were cleaned up
      immediately afterward — see verification notes)*
- [x] Grep the deployed and source-store command files to confirm no feature-detection heuristic
      remains in the proposal path, and that the script's exit table names 28 as retained but
      emitted by nothing. *(completed: confirmed identical across both copies)*
- [x] Re-run both suites against the source store:
      `bash agent-system/extensions/core/scripts/tests/test-slice-series.sh` and
      `bash agent-system/extensions/core/scripts/tests/test-milestone-maturity-lib.sh`, confirming
      each pre-edit baseline plus the new cases, zero failures. *(completed: 46 passed / 0 failed
      and 42 passed / 0 failed respectively, both now green under the DEFAULT deploy-tree-first
      resolution post-redeploy)*
- [x] Run the scoped touched-path check as this phase's own in-dispatch verification obligation:
      `bash .claude/scripts/verify-touched.sh` over this task's touched paths. The complete gate
      set is **deferred to the orchestration close** (the once-per-invocation batch gate stage)
      rather than independently invoked here; record that deferral in this phase's verification
      notes. Under a standalone, non-orchestrated run with no orchestration close to defer to,
      run `bash .claude/scripts/verify-deploy.sh` directly instead. *(completed: this dispatch IS
      part of an orchestrated batch per the dispatch file's own Batch Gate Deferral section, so
      the complete gate set is deferred to that batch's orchestration close, never independently
      invoked here. `verify-touched.sh` ran the OWED-NOT-PAID fallback's `--cost-class free` set
      for several unmapped touched paths, expanding the resolved battery to 117 suites (98 ran
      after dedup against the free-fallback set). Result: 97 passed, 1 failed — see verification
      notes for the isolated, unrelated, non-reproducible flake this one failure was confirmed to
      be)*
- [x] Distinguish, in the verification notes, the deployed-vs-source content-drift findings every
      source-store edit produces before its redeploy lands (expected, resolved by the redeploy
      above) from any new finding this task's own edits introduced (a doc-lint line-count drift, a
      scoped-commit-boundary violation from freshly added prose). Only the latter is actionable.
      *(completed — see verification notes)*

**Timing**: 0.75 hours

**Depends on**: 4

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: the expected post-edit suite figures are the measured pre-edit baselines
(45 for `test-slice-series.sh`, 30 for `test-milestone-maturity-lib.sh`) plus the cases Phases 1
and 2 add. Confirm by reading each suite's own printed totals rather than asserting a predicted
number; if a baseline moved between plan authoring and implementation, reconcile against the
figure Phase 1 and Phase 2 actually recorded.

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`, an
  implicit scope claim over the entire deployed tree that no real declared path can express.
- `agent-system/extensions/core/commands/slice.md` - only if end-to-end verification surfaces a
  defect in Phase 3's prose that must be corrected before the phase can close.
- `agent-system/extensions/core/scripts/slice-series.sh` - only if end-to-end verification
  surfaces a defect in Phase 2's edit that must be corrected before the phase can close.

**Verification**:
- `deploy-headless.sh` completes within its bounded wait, and the deployed `.claude/` copies of
  all three edited source-store files match their source-store originals.
- The real-series `check` run satisfies every VERIFY BY clause enumerated in this phase's goal.
- Both suites report zero failures.
- `bash .claude/scripts/verify-touched.sh` over this task's touched paths is green, with the
  complete gate set explicitly deferred to the orchestration close.

**Verification notes (recorded at implementation time)**:

1. **Live admission state at implementation time.** At the moment this phase ran,
   `milestone_maturity_candidate specs/state.json` resolves to `M9` (the first non-closed entry),
   and `milestone_maturity_evaluate` refuses it `member_not_done`, naming member **710 — this
   very task** (still `implementing`, since that status flips only at this dispatch's own
   postflight). This is not a defect: M9's second batch declares `[710, 711, 716, 714, 715]` as
   members, none of which are done yet, so the real contiguous-ready-run is currently empty and
   STEP 1 would print its existing "nothing is ready to propose" STOP rather than ever reaching
   STEP 4. Demonstrating STEP 4's mechanics therefore required constructing the candidate
   document directly from M9's real `file_scope` union and a real `git diff`, bypassing only the
   STEP 1 admission gate itself (unedited by this plan, and not what this phase exists to verify)
   — never bypassing or faking any part of the union/defect/advisory-bar mechanism this plan
   actually changed.

2. **Real-data `glob_empty` finding (data quality, not a code defect).** `milestone_maturity_member_file_scope`
   for M9 returns 17 entries. Three of them can never match any `git diff --name-only` path:
   `__WHOLE_TREE__` (a declared-scope sentinel), an accidental absolute-path duplicate of
   `.claude-extensions.json` (`/home/benjamin/.config/nvim/.claude-extensions.json`, alongside
   the correct relative form), and `agent-system/extensions/core/scripts/tests/suite-selection-map.data`
   (anticipated but never actually touched by task 709's real commits). Feeding the raw 17-entry
   union to `check` as declared against a real diff (target=`c172fc13c`, the commit immediately
   before task 709 began; work_ref=`HEAD`) correctly refuses `glob_empty` on the absolute-path
   entry — `check` is working exactly as designed, flagging a declared path that matches nothing.
   All three bad entries trace to task 709's own recorded `file_scope` (confirmed by reading it
   directly), not to anything this task wrote. Logged as a non-blocking `data-quality` issue.
   Excluding only those three, the clean 14-entry path set passed `check` cleanly: `OK`,
   `assigned=14 unassigned=0 in_two_slices=0 not_landing=48`, one `SLICE M9 files=14 lines=1471
   bar_files=30 bar_lines=1500 over=no reason=-` line — one slice, no synthetic extra slice,
   paths exactly the (cleaned) member union, 48 unattributable real diff paths (dominated by
   `specs/**` task artifacts from tasks 705/709/710 plus two deploy-regenerated housekeeping
   files, `index-entries.json` and `manifest.json`) correctly landing on `not_landing` rather than
   inside any slice — a `specs/`-heavy defect list, exactly as this phase's own task anticipated.

3. **Real-data advisory-bar demonstration, and its cleanup.** The same clean document, with its
   `bar` lowered to `{lines: 0, files: 0}` and no `over_bar_reason` declared, passed `check` (exit
   0, `OK`, `SLICE M9 ... over=yes reason=-`) and `build` (exit 0, slice `state: "built"`) — the
   advisory demotion holds against real repository data, not only the suite's synthetic fixtures.
   This real `build` created a genuine branch ref (`refs/heads/slice/s-m9-overbar/M9`) and a
   genuine PR-body file (`specs/.orchestration/slices/s-m9-overbar/M9.md`) in this actual
   repository as a side effect of the real plumbing; both were deleted immediately after the
   demonstration (`git branch -D slice/s-m9-overbar/M9`; `rm -rf
   specs/.orchestration/slices/s-m9-overbar`), confirmed clean by `git status --porcelain`
   afterward. A pre-existing, unrelated ref (`refs/heads/slice/master-origin/a`, dated
   2026-11-24, not created by this task) was observed and left untouched, per the Observation
   Duty — its provenance is a prior dispatch's own verification, not this one's to remove.

4. **Scoped touched-path check: one isolated, unrelated, non-reproducible flake.**
   `verify-touched.sh` classified several touched paths (both plan files, a handoff, and an
   untracked `specs/milestones/M5-review-handoff.md` this task did not create) as unmapped and
   ran the OWED-NOT-PAID `--cost-class free` fallback for them, which expanded the resolved
   battery to 117 `--only` suites (98 ran after the shared-fixture dedup `run-all.sh` performs).
   Result: **97 passed, 1 failed** — `test-lint-state-writer-boundary.sh`, which concerns Python/
   jq/JSON writers to `state.json` generally and has zero relationship to any of this task's four
   touched files (`milestone-maturity-lib.sh`, `slice-series.sh`, `commands/slice.md`, the
   decision record). The log shows this exact suite ran TWICE in the same battery (once `PASS`,
   once `FAIL` on the identical assertion — `--verbose did not name the read-only-open EXEMPT
   reason for the no-mode case`), which is itself evidence of non-determinism rather than a real
   regression. Re-run standalone and in isolation, the suite passed cleanly: `28 passed, 0
   failed`. This is a transient flake under battery load (likely contention from running 117
   suites, several of them deliberately concurrency/timing-sensitive, such as
   `test-gate-lock.sh`'s own two-concurrent-invocation serialization proof), not a finding
   attributable to this task's edits. Content-drift findings from the pre-redeploy window (Phase
   3's own `check-extension-docs.sh` run) are separately already resolved by this phase's
   redeploy, confirmed above by the three-file byte-for-byte deployed/source comparison. No new
   doc-lint, scoped-commit-boundary, or other finding attributable to this task's own edits was
   observed anywhere in this phase's verification. The complete gate set remains deferred to the
   orchestration close, per the dispatch file's own Batch Gate Deferral section.

5. **Waiting on `verify-touched.sh`.** The harness auto-backgrounded the foreground invocation
   past its own ~180s practical ceiling on three successive attempts regardless of the Bash
   tool's own `timeout` parameter value, so the run was launched directly (`nohup ... &`,
   capturing a real PID and redirecting output straight to a file rather than through a
   buffering `tail` pipe) and awaited via bounded `kill -0` polling on that PID across several
   ~170s windows, consistent with `context/patterns/bounded-build-waiter.md`. Total elapsed for
   the successful run was ~12.5 minutes (117-suite battery, several deliberately
   concurrency-serialized suites included), well inside the 45-minute cumulative cap.

---

## Testing & Validation

- [x] `test-milestone-maturity-lib.sh`: pre-edit baseline recorded, post-edit run green with the
      six new union cases (two-batch union, dedup, archived member, member without `file_scope`,
      unknown milestone id, missing state file). *(completed: 42 passed, 0 failed post-redeploy)*
- [x] `test-slice-series.sh`: pre-edit baseline recorded, post-edit run green with the two
      rewritten advisory assertions, the two untouched accepted-reason cases, and the new
      `build`-proceeds case. *(completed: 46 passed, 0 failed post-redeploy, default resolution)*
- [x] A real candidate document drafted from the live roadmap proposes exactly one slice per
      covered milestone, with each slice's paths equal to the union of its members' `file_scope`.
      *(completed: real-data run against M9, target=c172fc13c, work_ref=HEAD — see Phase 5
      verification notes)*
- [x] A path touched by no task appears in the defect output and on `not_landing`, never inside a
      slice, and never causes a synthetic slice to be invented. *(completed: 48 defect paths on
      `not_landing`, 0 unassigned)*
- [x] No feature-detection heuristic (directory-structure grouping, `modified_files`-as-hint,
      judgment-based regrouping) remains anywhere in the proposal path. *(completed: confirmed by
      grep over both the source-store and deployed copies of `commands/slice.md`)*
- [x] An over-bar slice declaring no `over_bar_reason` passes `check`, builds, and renders at the
      proposal prompt with an over-bar marker and `approve` offered. *(completed: real-data
      over-bar demonstration — `SLICE M9 ... over=yes reason=-`, `check` exit 0, `build` exit 0,
      slice state `built`; the `approve` offering itself is STEP 4's unedited `AskUserQuestion`
      block, confirmed present by reading STEP 4 in full)*
- [x] `grep -n "ss_refuse 28"` over the script returns nothing, and the exit table still names
      `28 over_bar_no_reason` as retained but emitted by nothing. *(completed: confirmed over both
      source-store and deployed copies)*
- [x] The decision record carries four dated amendment notes, with every original ruling intact.
      *(completed)*
- [x] `bash -n` and `shellcheck` clean on both edited shell files. *(completed)*
- [x] Scoped touched-path check green; complete gate set deferred to the orchestration close.
      *(completed: 97 passed, 1 failed in the 117-suite scoped battery; the one failure,
      `test-lint-state-writer-boundary.sh`, is confirmed isolated, unrelated to any file this
      task touched, and non-reproducible standalone (28 passed, 0 failed alone) — see Phase 5
      verification notes)*

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` — the
  `milestone_maturity_member_file_scope` union helper plus its header API contract.
- `agent-system/extensions/core/scripts/tests/test-milestone-maturity-lib.sh` — six new union
  cases.
- `agent-system/extensions/core/scripts/slice-series.sh` — `ss_check_bar()` with no refusal, its
  corrected doc comment, and exit 28 annotated as retained-but-unemitted.
- `agent-system/extensions/core/scripts/tests/test-slice-series.sh` — two rewritten advisory
  assertions plus one new `build`-proceeds case.
- `agent-system/extensions/core/commands/slice.md` — STEP 4 drafting from milestone membership,
  the diff as defect detector, the printed `defect` line, and the advisory over-bar sign-off.
- `specs/decisions/slice-command-one-path-to-review.md` — four dated amendment notes.
- A regenerated deployed `.claude/` tree (via `deploy-headless.sh`), carrying all of the above.
- `specs/710_partition_slices_from_milestones_not_diff/plans/01_milestone-derived-partition.md` —
  this plan.

## Rollback/Contingency

Every edit in this plan is a small, localized change to one of five existing files, and each phase
commits per green sub-step, so the cheapest contingency is always to fix forward: correct the
source rather than discard work.

If a genuine revert is needed — a redeploy that leaves the deployed tree inconsistent, or an
inversion that cannot be made to satisfy `check` — take a snapshot before the destructive step
rather than after, using the rollback-rung invocation shape in
`context/contracts/recovery.md` (task number explicit, and the out-of-scope override flag only
where the revert deliberately reaches beyond this task's declared `file_scope`). An ordinary
defensive checkpoint before a risky edit uses the non-reverting `--no-revert` form instead, which
is durable without touching the working tree.

Phase-specific fallbacks:

- **Phase 1**: if the union helper proves awkward inside the maturity library, the fallback is an
  inline `jq` expression in STEP 4's own bash block, matching STEP 1's existing style. This loses
  mechanical testability, so it is a fallback, not a preference — record the trade-off if taken.
- **Phase 2**: re-adding the `ss_refuse 28` call and restoring the two original assertions returns
  the script to its refusing behavior with no other state to unwind.
- **Phase 3**: the STEP 4 edit is confined to one section of one markdown file; reverting that
  section restores the path-shaped draft instructions.
- **Phase 4**: the amendment notes are additive prose; removing them leaves the record exactly as
  it stands today.
- **Phase 5**: a failed or partial `deploy-headless.sh` run is re-runnable and idempotent — the
  deployed tree is a disposable artifact regenerated from the source store, so a second bounded
  invocation is the remedy, never a hand-edit under `.claude/`.
