# Research Report: Task #749

**Task**: 749 - slice_coherence_governs_amendment
**Started**: 2026-12-17T17:45:00Z
**Completed**: 2026-12-17T18:05:00Z
**Effort**: small (two prose edits: one amendment note, one description reconciliation)
**Dependencies**: 747 (`port_pipeline_and_translation_extension_design`) — status `completed`, discharged
**Sources/Inputs**:
- `specs/decisions/slice-command-one-path-to-review.md` (934 lines, read at HEAD `96c6d99ba`)
- `agent-system/extensions/git/commands/slice.md` (1,560 lines) and its deploy mirror `.claude/commands/slice.md`
- `agent-system/extensions/git/scripts/slice-series.sh`
- `specs/state.json`, `specs/archive/state.json`, `specs/TODO.md`
- `.claude/scripts/lib/dependency-liveness-lib.sh`
- `.claude/context/standards/record-version-exemptions.md`
**Artifacts**: - `specs/749_slice_coherence_governs_amendment/reports/01_slice-coherence-governs-amendment.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **Every premise claim in the task description checks out against live state, except one line
  number.** The over-bar condition is advisory in both the command prose and the script; the
  STEP 4 `approve / adjust bar / revise / cancel` sign-off exists and records a replaced bar as
  `chosen at prompt`. The description's citation of "`commands/slice.md` line 325" is stale: the
  sentence it names is at line 655 in both the source store and the deployed mirror. The claim is
  right; only the locator is wrong.
- **The criterion gap is real and is confined to three sentences of one document.** The decision
  record still frames the bar as the governing test in exactly three places: the headline ruling
  (line 27), the worked prompt-5 example (line 351), and the bullet that opens the size-bar
  section (line 520). No file under `agent-system/**` or `.claude/**` frames it that way; `/slice`
  itself has already been rewritten to the advisory shape. So this is a records-only change.
- **The amendment belongs at the end of the `## The size bar` section**, following the two
  amendment notes that section already carries (one dated 2026-11-25 by
  `partition_slices_from_milestones_not_diff`, one dated 2026-11-24 by the operator). That
  position and that form are the record's own established convention and are category 4 of
  `record-version-exemptions.md`'s permitted-version-language taxonomy.
- **`/slice`'s grouping policy already implements coherence-governs**, which makes the amendment a
  record of settled practice rather than a new rule: the partition is declared by the milestone or
  goal, and `commands/slice.md` already forbids "regrouping by what reviews well together" and any
  directory-structure or diff-shaped heuristic. Nothing in the command splits a unit to reach the
  bar. The "no slice absorbs unrelated work" requirement is likewise already mechanical
  (`path_in_two_slices` exit 24; `unclaimed_deletion_or_rename` exit 36).
- **Task 655's reconciliation needs two sentences changed, not one.** Its re-grounding paragraph
  states that a slice "is refused when it is over a size bar" and derives its own urgency from the
  bar being "wrong, on the high side" — a refusal-accuracy argument. Under the amended criterion
  the generated-path exclusion survives on report-accuracy grounds instead. Separately, that same
  paragraph names `slice_bar_measurement_and_declaration` (701) as the record leaving the
  exclusion-list place and as 655's ordering predecessor; 701 is **abandoned**, and the place it
  was supposed to leave exists today anyway.

## Context & Scope

Researched: what the coherence-governs criterion must say, where exactly it lands, what in task
655 consumes the superseded semantics, and whether anything outside those two records still
depends on bar-as-refusal.

Constraints honoured: the task forbids re-litigating the advisory mechanism, forbids a competing
record, and forbids page-level version language. `specs/**` is exempt from both
`no-task-references-in-deliverables.md` and `no-record-versioning-in-deliverables.md`, so task
numbers and a dated amendment note are both permitted in the two files at issue. Task 749's
declared `file_scope` is `specs/decisions/slice-command-one-path-to-review.md` and
`specs/state.json` — exactly the two write targets this research concludes are needed.

Out of scope and confirmed unnecessary: any edit under `agent-system/**` or `.claude/**`. No
redeploy is implied.

## Findings

### Premise verification (task description against live state)

| Claim in the description | Verdict | Evidence |
|---|---|---|
| The over-bar-without-reason condition is already advisory, not a refusal | **CONFIRMED** | `slice-series.sh` `ss_check_bar` doc comment: "Refuses nothing"; it prints `SLICE <id> ... over=yes reason=<r>` and returns. Exit code 28 `over_bar_no_reason` is documented "RETAINED, EMITTED BY NOTHING" |
| `commands/slice.md` line 325 says an over-bar slice is never a reason `check` or `build` refuses | **CONFIRMED in substance, line number stale** | The sentence is at `agent-system/extensions/git/commands/slice.md:655` and at `.claude/commands/slice.md:655`; both files are 1,560 lines. Line 325 is unrelated text. Line 325 of the *decision record* is also unrelated |
| The interactive `approve / adjust bar / revise / cancel` sign-off is built at STEP 4 and records a replaced bar as "chosen at prompt" | **CONFIRMED** | `commands/slice.md:776-797`: the `AskUserQuestion` options array carries `adjust bar` and `revise`; both substitute into the candidate document's `bar` object with `source` recorded as `chosen at prompt` |
| The decision record still frames the bar as the governing test with a recorded-reason escape | **CONFIRMED** | Three sites, enumerated below |
| Task 655 consumes the bar-as-refusal semantics | **CONFIRMED** | Its 2026-11-24 re-grounding paragraph, quoted below |

### The three sites in the decision record that still frame the bar as governing

Search pattern used: `grep -n -i "size bar\|size-bar\|bar is a refusal\|recorded-reason\|recorded reason"`
over `specs/decisions/slice-command-one-path-to-review.md`, cross-checked with a
differently-shaped second pattern, `grep -rn "over the bar\|over-bar\|size bar\|slice_bar\|over_bar" --include=*.md` over
`agent-system/` and `specs/decisions/` together. The two patterns agree on the same three
framing sites; the enumeration below is complete for this document.

1. **Line 27**, item 4 of "The ruling in six lines": *"The size bar is a refusal with a
   recorded-reason escape. Its method is portable and its numbers are not."* This is the headline
   statement of the superseded criterion and the one most likely to be read in isolation.
2. **Line 351**, inside prompt 5's worked output block: `d  not built: over the bar with no reason`.
   A rendered example of a refusal that the command no longer performs.
3. **Line 520**, the first bullet of `## The size bar`: *"**It is a refusal.** `build` does not
   build a slice over the bar unless its row carries a reason... An advisory would not do..."*

Sites 1 and 2 carry no amendment note of their own. Site 3 is already followed (lines 526-537) by
the 2026-11-25 note demoting the condition to advisory — that note changed the *mechanism* but
left the *criterion* ("the bar is the test; a reason is the escape") standing, which is precisely
the gap this task names.

### The two amendment notes the size-bar section already carries

Both are in `## The size bar` and establish the house form:

- `**Amended by** task 710 (partition_slices_from_milestones_not_diff), 2026-11-25:` — the
  advisory demotion, with its grounds (a milestone declares its boundary before any measurement
  exists) and a carried, explicitly-not-re-measured figure.
- `**Amended** 2026-11-24, by the operator, exercising the preference the preceding paragraph
  reserves:` — withdrawing bar sources (1) and (2), leaving the shipped default of 1,500 lines /
  30 files as the sole source, and naming `slice_size_signoff_at_proposal_prompt` as the owner of
  the replacement sign-off. A matching note appears at line 805 in the successor section.

`.claude/context/standards/record-version-exemptions.md:80` lists "Dated cross-document amendment
note" as category 4 of the permitted-version-language taxonomy, with the form
`**Amended by** <doc>, <date>: ...`. The new note is an operator ruling, so the bare
`**Amended** <date>, by the operator:` form (the second example above) is the closer match.

### What the amendment must assert

Drawn from the operator ruling as the description states it, and bounded by the prohibition on
re-litigating the mechanism:

1. Slice boundaries are governed by natural coherence boundaries. Coherence is the governing
   criterion; the bar is subordinate to it.
2. The size bar is descriptive reporting only, never a gate. It reports; it does not decide.
3. A coherent unit is never split to get under the bar.
4. An over-bar slice is not a defect, and needs no recorded reason to be legitimate — the
   `over_bar_reason` values remain available as annotations, not as escapes from a test.
5. The separate requirement that no slice absorb unrelated work binds in full and is untouched:
   relaxing size is not a licence to fuse.

The note should also say explicitly that it changes no mechanism — the advisory behaviour, the
per-row reporting, and the proposal-prompt sign-off are already built and are not revisited —
so that a later reader does not mistake it for a second demotion.

### How `/slice` already implements coherence-governs

This is corroboration, not a work item; it is what makes the amendment a record of settled
practice rather than a new rule the command would have to be rebuilt for.

- **The partition is declared, never judged at draft time.** `commands/slice.md:534` (milestone
  grain) and `:568` (goal grain): *"The grouping is declared by the milestone, not judged at draft
  time: no directory-structure heuristic, no `modified_files`-as-hint, and no regrouping by what
  'reviews well together'."* The goal branch restates it and adds that it *"supplies a different
  grouping INPUT, never a different grouping POLICY."*
- **The diff cannot drive the partition.** `commands/slice.md:576`: *"The diff is a defect
  detector, never a partition source."*
- **Nothing instructs splitting to reach the bar.** A search for `coheren|split|unrelated
  work|absorb` across `commands/slice.md` returns four hits, none of which is a size-driven split:
  the only `split` in an operator-facing position is a free-text *example* of what `revise` may be
  asked to do (line 795), beside `"bar 2,000 / 40"` — i.e. adjusting the bar is offered on equal
  footing with regrouping.
- **The no-fusion requirement is mechanical, not advisory.** `path_in_two_slices`
  (`slice-series.sh:381`, exit 24) is independent of any `depends_on` edge, and
  `unclaimed_deletion_or_rename` (exit 36) refuses a deletion or rename nobody declared rather
  than folding it into a holdback. `specs/**` is held back by a standing exclusion.
- **The bar is already reported, not applied.** `ss_check_bar` emits one `SLICE ...` line per row
  carrying `over=yes/no` and the declared reason verbatim; `check` and `build` both proceed past
  it. The proposal table prints `lines / bar` as a column and marks a row `OVER` or
  `OVER: <reason>`, then offers `approve` unconditionally — *"no second question, and 'approve' is
  always offered"* (`commands/slice.md:659-660`).

### Task 655 — what consumes the superseded semantics

655 (`branch_aware_orchestration_and_squash_landing`, status `not_started`, `task_type: meta`) was
re-grounded on this decision record on 2026-11-24. Its first paragraph carries the dependency:

> A slice is a declared set of paths cut from the work-branch tip, and **it is refused when it is
> over a size bar** ("The size bar"). That bar counts added lines over the slice's paths, and
> "What is counted" in the same section excludes paths declared generated from the line count
> while still listing them. The declaration of generated paths is this record's. Until it exists
> every path counts toward the bar and the /slice proposal prompt says so, **which makes the bar
> wrong, on the high side**, in any repository that commits generated files: the ruling calls this
> a hard edge from the accuracy of the bar onto this record, not from the bar's existence.

Two things in that paragraph are stale, and they are independent:

1. **The refusal premise.** "It is refused when it is over a size bar" is false of the built
   command and false under the amended criterion. The argument built on it — that an inaccurate
   bar is urgent because it drives a wrong refusal — needs re-grounding. The *conclusion* survives
   intact on different grounds: an over-counting bar misleads the operator's read of the proposal
   table, which is the surface the operator approves from, and the `generated` line already
   printed there (`none declared; every path counts toward the bar`) is a standing, visible
   admission of a known inaccuracy. Report accuracy, not refusal accuracy.
2. **The predecessor.** The second paragraph says *"The count lives in the /slice script, in the
   place `slice_bar_measurement_and_declaration` leaves for an exclusion list; this record is
   ordered after that record and wires its declaration into that place."*
   `slice_bar_measurement_and_declaration` is task 701 and is **abandoned** — withdrawn by the
   record's own 2026-11-24 operator amendment ("The successor that owned the measurement is
   abandoned"). 655's `dependencies[]` still lists 701. The exclusion-list place nevertheless
   exists today, placed by the command's own build: `slice-series.sh` emits
   `not_landing_generated=none declared; every path counts toward the bar` from `ss_cmd_check`,
   and `commands/slice.md:673` renders the matching ` generated ` row in the proposal table. So
   the wiring target is live even though the named predecessor is not.

**The stale edge does not block 655.** `dependency-liveness-lib.sh` treats a predecessor absent
from `.active_projects[]` as archived-and-completed and discharges the edge (exit 0); 701 lives in
`specs/archive/state.json`'s `archived_projects`, not in live state. This is prose staleness only.

Also noted, and flagged by 655's own "CARRIED STATE TO CORRECT AT PLAN TIME" section: 655's
`file_scope` lists seven `agent-system/extensions/core/**` paths, while the exclusion-list wiring
target lives in `agent-system/extensions/git/**` (`scripts/slice-series.sh`, `commands/slice.md`).
Correcting that is 655's own plan-time job, already declared as such; it is named here only so the
reconciliation does not silently inherit it.

### Nothing else consumes bar-as-refusal

A repository-wide search for the framing (`over the bar|over-bar|size bar|slice_bar|over_bar`
across `agent-system/**/*.md` and `specs/decisions/*.md`) returns hits only in
`specs/decisions/slice-command-one-path-to-review.md` and
`agent-system/extensions/git/commands/slice.md`. Every hit in the latter is already in the
advisory shape. The successor-table row at decision-record line 777 that states the
bar-accuracy edge onto 655 is already withdrawn by the 2026-11-24 note at line 805, so it needs
no separate treatment.

### Generated/Derived Companion Surfaces

- **`specs/TODO.md`** — generated from `specs/state.json` by `.claude/scripts/generate-todo.sh`.
  Editing task 655's `description` forces regeneration: TODO.md renders descriptions verbatim
  (655's entry at line 61, its description block below it). No column of it is hand-authored; it
  is wholly regenerated. Task 749's declared `file_scope` does not list `specs/TODO.md`, so the
  implementation should expect to stage a regenerated file outside its declared scope and say so
  rather than treating it as drift.
- `.claude-extensions.json` declares no `coupled_generated_surfaces` array (checked; key absent),
  so the advisory repo-level baseline contributes nothing here.
- **No deploy coupling.** Neither write target is under `agent-system/**` or `.claude/**`, so
  `deploy-headless.sh` is not implicated and no redeploy is needed.

## Recommendations

### 1. Append one dated amendment note to `## The size bar`

Place it after the existing 2026-11-24 operator amendment that closes the section (ending
"...the sign-off is owned by `slice_size_signoff_at_proposal_prompt`."), so the section reads in
amendment order. Suggested shape, matching the section's own house form:

> **Amended** 2026-12-01, by the operator: the bar is not the governing test. Slice boundaries are
> governed by natural coherence boundaries — the declared milestone or goal the partition is cut
> from — and the bar is descriptive reporting subordinate to that criterion. A coherent unit is
> never split to get under the bar, and an over-bar slice is not a defect: it needs no recorded
> reason to be legitimate, and `over_bar_reason`'s two values survive as annotations on a report,
> never as escapes from a test. This changes no mechanism. The over-bar condition is already
> advisory, the figures are already reported per row, and the sign-off at the proposal prompt is
> already built; none of that is revisited here. What is amended is the criterion the first bullet
> of this section states and item 4 of "The ruling in six lines" summarises. The requirement that
> no slice absorb unrelated work is untouched and binds in full: relaxing size is not a licence to
> fuse, and the mechanical guards against fusing (`path_in_two_slices`,
> `unclaimed_deletion_or_rename`, the standing `specs/**` exclusion) stand unchanged.

The note's own text should name the two other framing sites (line 27's item 4, and prompt 5's
`d  not built: over the bar with no reason` example) so a reader arriving at either is directed
here. Whether to also edit those two sites in place is the one open judgment below.

### 2. Decide: amendment note alone, or note plus in-place pointers

Two defensible dispositions, both within the "no competing record, no page-level version
language" constraint:

- **(a) Note alone.** Strictly minimal, matches the record's existing practice (the 2026-11-25
  note left its own bullet's "It is a refusal" lede standing). Cost: a reader of line 27 or
  line 351 in isolation gets the superseded criterion with no signal that it was amended.
- **(b) Note plus two one-clause pointers.** Append `(amended; see "The size bar")` to item 4 at
  line 27 and to the `d` line's surrounding prose at line 351. Preserves the original text —
  no rewriting of a decision the record made — while closing the isolation-read gap.

**Recommendation: (b).** The record's six-line summary is explicitly a navigation surface, and the
whole point of this task is that the criterion is read from there. The cost is two clauses; the
alternative leaves the amendment discoverable only by reading 500 lines in.

### 3. Reconcile task 655's description

Edit `specs/state.json`'s entry for `project_number: 655`, in its `RE-GROUNDED 2026-11-24` block
only. Leave the `=== ORIGINAL DESCRIPTION BELOW, UNCHANGED ===` portion untouched. Three changes:

- Replace "it is refused when it is over a size bar" with the reporting framing: an over-bar slice
  is reported, not refused.
- Re-ground the urgency argument: the generated-path exclusion matters because the bar is a
  *report the operator approves from*, and an over-counting report misleads that read — not
  because it drives a wrong refusal. The conclusion (both readers read one declaration; the
  exclusion still belongs in the count) is unchanged.
- Re-point the predecessor sentence: name the exclusion-list place as it exists today
  (`slice-series.sh`'s `not_landing_generated` line and the proposal table's `generated` row)
  rather than as something `slice_bar_measurement_and_declaration` will leave. Say plainly that
  that record is abandoned, so a future reader does not chase it.

Dropping 701 from 655's `dependencies[]` array is **optional and not required by DONE WHEN** — the
edge is already auto-discharged. If the implementation does drop it, it must not touch the other
twelve entries.

Regenerate `specs/TODO.md` via `.claude/scripts/generate-todo.sh` after the state edit.

### 4. Leave the dependency edge 655 -> 749 to the planner

The dispatch's own planner note is explicit that the edge belongs on 655, not on 749, and that it
is deliberately not declared as a dependency of this record. Research confirms the ordering is
right: the criterion must be recorded before 655 re-grounds on it. No action in this report.

### 5. No code or source-store change

Nothing under `agent-system/**` or `.claude/**` needs editing. `/slice` already implements the
criterion. A plan that proposes a slice.md edit is over-scoping.

## Decisions

- **The amendment lands in `## The size bar`, not in a new section and not in a new record.** The
  section is where the decision lives, it already hosts two amendment notes, and the task forbids
  a competing record.
- **The amendment is a criterion change, not a second mechanism demotion.** The note must say so
  explicitly, because the mechanism was already demoted by the 2026-11-25 note and a reader could
  otherwise read the two as duplicates.
- **655's reconciliation is prose-only, in `state.json`.** No new task, no plan edit, no change to
  655's status or `file_scope` — the latter is already flagged for correction at 655's own plan
  time and correcting it here would pre-empt that.
- **The stale `commands/slice.md` line-number citation is recorded, not propagated.** The
  amendment note should not cite a line number in a file it does not own; line numbers in
  `slice.md` have already moved once.

## Risks & Mitigations

- **Risk: the amendment is read as re-litigating the advisory mechanism**, which the task
  explicitly forbids. *Mitigation*: the note states in its own text that no mechanism changes and
  names what is already built.
- **Risk: "no defect" is over-read as "size never matters."** *Mitigation*: the bar stays printed,
  the sign-off stays, and the note says the bar is reporting — a report the operator is still
  shown and still approves from.
- **Risk: "relaxing size" is read as licence to fuse unrelated work.** *Mitigation*: the task
  description makes this an explicit requirement; the note restates it and cites the mechanical
  guards, which are unchanged.
- **Risk: concurrent sibling writes to `specs/state.json`.** Tasks 884 (implement) and 881 (plan)
  are dispatched this same cycle and 884's `file_scope` includes `specs/state.json` and
  `__WHOLE_TREE__`. *Mitigation*: re-read `specs/state.json` immediately before editing, edit only
  655's `description` field via a targeted jq write, stage only `specs/state.json`,
  `specs/TODO.md` and the decision record by explicit file list, never a directory or glob add,
  and never run `git-snapshot.sh` in its reverting default mode.
- **Risk: a jq rewrite of `specs/state.json` reflows every unrelated record's formatting**, making
  a sibling's concurrent diff unreadable. *Mitigation*: see
  `.claude/context/patterns/jq-escaping-workarounds.md`'s "jq Rewrites Reflow Unrelated JSON
  Formatting" section for the trigger condition and the copyable recipe; prefer a bounded in-place
  edit of the single description string over piping the whole file through jq.

## Context Extension Recommendations

None. This is a `meta` task, and the one convention it depends on — the dated cross-document
amendment note — is already documented as category 4 of
`.claude/context/standards/record-version-exemptions.md`'s taxonomy, with a worked example. No
gap was found.

## Appendix

### Searches run

- `grep -n -i "size bar\|size-bar\|bar is a refusal\|recorded-reason\|recorded reason"` over the decision record
- `grep -rn "over the bar\|over-bar\|size bar\|slice_bar\|over_bar" --include=*.md agent-system/ specs/decisions/`
- `grep -n -i "bar" agent-system/extensions/git/commands/slice.md`
- `grep -n -i "coheren\|split\|unrelated work\|absorb" agent-system/extensions/git/commands/slice.md`
- `grep -n -i "generated\|over_bar\|check_bar" agent-system/extensions/git/scripts/slice-series.sh`
- `grep -n "never a reason" .claude/commands/slice.md`
- `jq` over `specs/state.json` and `specs/archive/state.json` for tasks 655, 701, 705, 747, 749
- `grep -n "abandoned\|completed\|discharg" .claude/scripts/lib/dependency-liveness-lib.sh`

No web search was used: every question was answerable from the local tree, and the subject matter
is wholly internal to this repository.

### Key line references

| Fact | Location |
|---|---|
| "The size bar is a refusal with a recorded-reason escape" | `specs/decisions/slice-command-one-path-to-review.md:27` |
| `d  not built: over the bar with no reason` | same file, line 351 |
| `## The size bar` section opens | same file, line 516 |
| "**It is a refusal.**" | same file, line 520 |
| 2026-11-25 advisory-demotion amendment note | same file, lines 526-537 |
| 2026-11-24 operator amendment (sources 1 and 2 withdrawn) | same file, from line 571 |
| 2026-11-24 operator amendment in the successor section | same file, from line 805 |
| "An over-bar slice is never a reason `check` (or `build`) refuses" | `agent-system/extensions/git/commands/slice.md:655` |
| ` generated    none declared; every path counts toward the bar` | same file, line 673 |
| `approve / adjust bar / revise / cancel` options array | same file, lines 776-797 |
| "The grouping is declared by the milestone, not judged at draft time" | same file, line 534 |
| "The diff is a defect detector, never a partition source" | same file, line 576 |
| `ss_check_bar` — "Refuses nothing" | `agent-system/extensions/git/scripts/slice-series.sh:728` |
| exit 28 `over_bar_no_reason` — "RETAINED, EMITTED BY NOTHING" | same file, line 201 |
| `not_landing_generated=` emission | same file, line 789 |
| Amendment-note form, taxonomy category 4 | `.claude/context/standards/record-version-exemptions.md:80` |
