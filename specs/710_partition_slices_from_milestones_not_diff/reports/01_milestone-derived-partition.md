# Research Report: Task #710

**Task**: 710 - Partition slices from roadmap milestones, not from the diff
**Started**: 2026-11-25T18:20:00Z
**Completed**: 2026-11-25T19:10:00Z
**Effort**: ~0.9 hours
**Dependencies**: Task 709, Task 705 (both completed)
**Sources/Inputs**: Codebase (agent-system/extensions/core/commands/slice.md,
scripts/slice-series.sh, scripts/lib/milestone-maturity-lib.sh, scripts/tests/test-slice-series.sh),
specs/state.json (roadmap_milestones, M9), specs/decisions/slice-command-one-path-to-review.md,
specs/705_slice_size_signoff_at_proposal_prompt/ artifacts, context/reference/state-management-schema.md
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The two files this record owns are small and already sited correctly: STEP 4 of
  `commands/slice.md` (the proposal draft) and `ss_check_bar()` in `scripts/slice-series.sh` (the
  over-bar refusal). Both changes are prose/control-flow edits, not new subsystems.
- **Load-bearing finding**: the inversion and the advisory demotion each directly reverse an
  explicit ruling in a *governing decision record*,
  `specs/decisions/slice-command-one-path-to-review.md` — not just an incidental implementation
  detail. The plan must add a dated `**Amended by**` note to that record (its "Basis" and "The
  size bar" sections), not only edit the two implementation files. See Findings and Decisions.
- **Field-choice finding**: "member tasks' recorded file scope" must resolve to the `file_scope`
  field, not `modified_files` — the latter does not survive task archival (measured: 0 of a
  sampled archived task's own directories exist on disk), while `file_scope` persists into
  `specs/state.json` and `specs/archive/state.json` for every member task. Sibling task 716's
  description uses the word "modified_files" loosely for the same source; the plan should settle
  on `file_scope` and treat 716's phrasing as imprecise, not as a conflicting requirement.
- STEP 1 of `commands/slice.md` already resolves the ready-to-cut milestone (`candidate`, via
  `milestone_maturity_candidate`) for the admission check, but STEP 4 currently never uses that
  value for anything — it re-derives a path-shaped grouping from the diff instead. The fix wires
  STEP 1's already-resolved candidate (and, per 711's own description, potentially every
  not-yet-covered milestone in `roadmap_milestones` array order within the diff range) through to
  STEP 4's draft step.
- `ss_check_bar()`'s refusal (exit 28, `over_bar_no_reason`) is a single, isolated `case` arm
  (lines 363-371 of `scripts/slice-series.sh`); demoting it to advisory is a small, contained
  change with a clear existing-suite blast radius (two assertions in
  `scripts/tests/test-slice-series.sh` currently assert exit 28 for this condition and must be
  rewritten to assert the advisory outcome instead).
- Baseline measured live: `test-slice-series.sh` reports **45 passed, 0 failed** against the
  source store as of this research pass.

## Context & Scope

This is the keystone record of a five-task batch (710 -> 711 -> 716 -> 714 -> 715, serialized at
width 1 because every member claims both `commands/slice.md` and `scripts/slice-series.sh`).
Scope for *this* record only:

1. Invert STEP 4's proposal-drafting source in `commands/slice.md` from
   diff+directory-structure+hint to milestone-membership-derived, with the diff retained only as
   a defect detector for paths attributable to no task.
2. Demote the `over_bar_no_reason` condition in `scripts/slice-series.sh`'s `ss_check_bar()` from
   a hard refusal (exit 28) to an advisory, per-row sign-off surfaced at the (already-built, by
   705) STEP 4 proposal prompt.

Explicitly out of scope (owned by sibling batch members, confirmed by reading their own
descriptions): the `specs/` exclusion from the file-set union (716), one-slice-at-a-time
selection/build and `next`/`build --only` (711), deriving the pull-request body text from the
milestone (714), and an `abandon` subcommand (715). This research does not design those pieces
and the recommendations below deliberately stop at 710's own boundary.

Both predecessors (709, 705) are completed and their deliverables were read live to confirm they
match what this record's description assumes:

- 709 landed `integration_branch` in `.claude-extensions.json`,
  `scripts/lib/milestone-maturity-lib.sh` (the `milestone_maturity_candidate` /
  `milestone_maturity_evaluate` predicate), and STEP 1's admission check in `commands/slice.md` —
  all confirmed present and matching the description's assumption.
- 705 landed the `adjust bar` option in STEP 4's `AskUserQuestion` (between `approve` and
  `revise`), confirmed present in the live file. This is the affordance 710's description says the
  over-bar sign-off must reuse, "never a separate prompt, and never a withheld approve option."

## Findings

### Codebase Patterns

**STEP 1 already resolves a milestone candidate that STEP 4 ignores.** `commands/slice.md` STEP 1
(lines 58-85) sources `milestone-maturity-lib.sh`, computes `candidate="$(milestone_maturity_candidate
"$state_file")"`, and runs `milestone_maturity_evaluate` purely as an admission gate (refuse if not
ready, print `milestone <candidate> is ready to cut` if ready). Nothing downstream — STEP 2
(target selection), STEP 3 (bar), or STEP 4 (proposal draft) — reads `$candidate` again. STEP 4's
own instructions (lines 201-247) draft the candidate series document from three sources: "the
target->work_ref difference", "the directory structure of the changed paths", and "completed
tasks' `modified_files` ... used only as a hint toward grouping — never as a source of truth and
never required." This is exactly the asymmetry the task description names: the milestone is
already resolved and already proven mature by STEP 1, but STEP 4 re-derives a different,
path-shaped grouping from scratch instead of using it.

**`milestone_maturity_evaluate`'s own doc comment states the design intent this inversion relies
on**: "ready to cut" means "dispatched, with all declared work done" (every member task either
terminal-in-`active_projects` or present in the archive's completed/abandoned/archived lists), not
"the milestone has closed." By the time STEP 4 runs for a `ready` candidate, every member task id
in `roadmap_milestones[].batches[].task_ids` for that milestone is guaranteed done — so the union
of their `file_scope` is a stable, fully-available quantity at draft time, with no partial-member
race to guard against.

**The roadmap milestone M9 (this very work) already states the intended post-710 gate text**,
written ahead of implementation: `specs/state.json`'s `roadmap_milestones[].gate` for `M9` reads
*"a slice is one milestone whose file set is its members' union minus specs/, with any other
unattributable path reported as a defect"* — confirming both the union-of-members' semantics and
that the `specs/` subtraction is a *separate* clause (716's, not this record's).

**`ss_check_bar()` is a small, isolated refusal site.** `scripts/slice-series.sh` lines 330-375:
for each slice, it measures `files`/`lines` via `git diff --numstat` over the slice's own glob
pathspecs, and if either exceeds the bar:
```
over="yes"
case "$reason" in
  single_file | generated_tree) : ;;
  *) ss_refuse 28 over_bar_no_reason "..." ;;
esac
```
then unconditionally echoes one `SLICE <id> files=... lines=... over=... reason=...` line. The
refusal is the *only* line inside the `case` default arm; everything else in the function (the
measurement, the print) already runs unconditionally per-slice and is suitable as-is for an
advisory outcome — the change is removing the `ss_refuse` call (or making it conditional on a flag
this record does not need to add, since the description asks for "advisory" unconditionally, not a
new mode), not restructuring the function. `ss_cmd_build()` calls `ss_check_bar` before iterating
slices (line 475) purely for its refusal side effect — `build` discards the printed lines today
and relies on `ss_refuse`'s `exit`. Once `ss_refuse` is removed from this path, `ss_cmd_check`'s
existing per-slice "SLICE ..." lines already carry everything `commands/slice.md` STEP 4 needs to
render the over-bar marker in its proposal table (`over=yes reason=-` for an unannotated
oversized row) without any new script output being invented.

**Exit code 28 and the `over_bar_no_reason` identifier have exactly three occurrences repo-wide**,
all three already read in this research pass: `commands/slice.md`'s STEP 4 refusal-reason list
(lines 223-228), `scripts/slice-series.sh`'s header exit-code table (line 106) and `ss_check_bar`
(line 370), and `scripts/tests/test-slice-series.sh` (two assertions, lines 251-284). No fourth
touch point exists (`grep -rln over_bar_no_reason agent-system/` returns exactly these three
files).

**Suite baseline, measured live**: `bash agent-system/extensions/core/scripts/tests/test-slice-series.sh`
→ `Results: 45 passed, 0 failed` (run directly against the source store, bypassing deployed-mirror
resolution, matching 705's own measured baseline). Two of those 45 cases must change behavior
under this record:
- Line 257: `"a slice over the bar with no over_bar_reason refuses with over_bar_no_reason, exit 28"` —
  must become an assertion of the advisory outcome (exit 0, `OK`, with the per-slice line showing
  `over=yes reason=-`), not exit 28.
- Line 283: `"an over_bar_reason outside the two accepted values still refuses with
  over_bar_no_reason, exit 28"` — same: an unrecognized reason string is not one of the two
  accepted values, so under the new rule it is treated the same as no reason at all (advisory,
  not a refusal) — this is the natural reading of "the over-bar-without-reason condition becomes
  advisory", since an invalid reason carries no more declared justification than an absent one.
  The plan should state this explicitly rather than leave it implicit, since the dispatch's own
  prose names only the "no declared reason" case verbatim.
- The two passing-case assertions (lines 261-278, `single_file`/`generated_tree` with exit 0) are
  unaffected — they already expect success and continue to.

**`file_scope` vs. `modified_files`, measured.** `context/reference/state-management-schema.md`
is explicit: `file_scope` is "prospective... set at task-creation time" and additively widened at
research/plan postflight (and, via `git-commit-phase.sh`'s drop-and-propose mechanism, at implement
postflight too); `modified_files`/`files_touched` are "retrospective... set during/after
implementation" and live only in a task's own `.return-meta.json` (summed from per-phase
`files_touched` in progress files) — they are "never merged or reconciled" into `file_scope`.
Measured directly: `specs/archive/state.json` carries 552 `completed_projects` + 48
`archived_projects` = 600 archived task records, every one of which carries `file_scope` as a
field; none carries `modified_files`. A spot-check for task 45 (`archived_projects`, abandoned)
confirms its task directory (`specs/45_*`) no longer exists anywhere on disk — the `.return-meta.json`
that would have held `modified_files` is gone, and today's repository holds only 72 task
directories under `specs/[0-9]*_*` total, versus ~650 completed+active+archived project records.
**`modified_files` is therefore not a mechanically viable union source for any already-archived
member task; `file_scope` is the only field guaranteed queryable for every member regardless of
archival status.** Sibling task 716's own description nonetheless calls the source
"completed tasks' modified_files" in its ORDERING CONSTRAINT paragraph — this is almost certainly
loose terminology (716 was likely authored referencing the *current* STEP 4 prose, which itself
says "modified_files", rather than against the schema distinction), not a considered field choice
that conflicts with this finding. The plan should pick `file_scope` and say so explicitly, so 716
(which depends on 710) inherits an unambiguous field name rather than re-deriving it.

### External Resources

No external (web) research was needed or performed: this is a closed, fully-specified
in-repository mechanism with no external library, API, or third-party tool involved. All findings
above are from direct codebase and `specs/` inspection.

### The Decision-Record Conflict (load-bearing, not merely informational)

`specs/decisions/slice-command-one-path-to-review.md` is the governing ruling behind
`commands/slice.md`/`scripts/slice-series.sh` as they exist today (decided 2026-11-24). It states,
in its own voice, **exactly** the two premises this task's description reverses:

1. **"Basis" section**: *"The proposal ... is made by the command's model from the diff, the
   directory structure and, **as a hint only**, completed tasks' `modified_files`. ... **No
   inference code is written**."* And under "Constraints held": *"`modified_files` is a grouping
   hint for the proposal, and a wrong hint gives a worse proposal that prompt 2 shows, **never a
   wrong tree**."*
2. **"The size bar" section**: *"**It is a refusal.** `build` does not build a slice over the bar
   unless its row carries a reason. ... **An advisory would not do**: size is the one failure the
   evidence shows (E4), and an advisory is what the builders that produced no merged work already
   have."*

Both are deliberate, evidenced rulings (not oversights) made by the same decision record this
very batch's earlier member (705) already amended once (for the bar-approval mechanism — see
below) and that explicitly used the `**Amended by** <record>, <date>:` convention twice already
for its own prior content (the "Successors" section, both 2026-11-24). This record's own text (the
"WHY, RECORDED SO IT IS NOT RE-LITIGATED" section of the dispatch) makes a genuine, evidenced
argument for reversing both premises — a milestone-derived slice is a real, buildable, testable
state, where a path-partitioned one is a synthetic tree that never existed; and the measured
975-file/320,892-line single generated-tree row shows the "operator chose the grouping" premise
behind the hard refusal no longer holds once the grouping is milestone-declared rather than
operator-drawn. That argument is sound on its own terms, but it is an argument *against this
specific decision record's stated reasoning*, and the record's own established convention
(exercised twice within itself already) is to record such a reversal as a dated `**Amended by**`
note on the ruling being overturned, not to let the ruling stand unamended while the implementation
silently diverges from it. (`specs/decisions/**` is within `specs/**`, so both
`rules/no-record-versioning-in-deliverables.md` and `rules/no-task-references-in-deliverables.md`
exempt it — citing this task by number/slug and using the amendment marker here is fully
permitted, unlike inside `agent-system/**`.)

Note for precision: 705 already added one amendment to this same record's "The size bar" section
(withdrawing the `slice_bar`/75th-percentile sources, 2026-11-24) — but that amendment left the
*refusal* itself (`build` refuses an unannotated over-bar slice) completely intact; it only changed
*where the bar number comes from* and *how the bar is approved* (the `adjust bar` affordance).
710's change is a different, second amendment to the same section: the refusal mechanism itself,
not the bar's source.

## Recommendations

1. **Wire STEP 1's `candidate` into STEP 4.** Replace STEP 4's three-source draft instruction
   (diff + directory structure + modified_files-hint) with: for the milestone(s) in
   `roadmap_milestones` that are both `ready` (per `milestone_maturity_evaluate`, already computed
   in STEP 1 for the array's first open entry — 711's own description confirms `roadmap_milestones`
   array order is the intended multi-milestone selection mechanism, so the plan should decide
   explicitly whether STEP 4 here drafts exactly one slice for STEP 1's single `candidate`, or one
   slice per not-yet-covered milestone whose commits fall in the target->work_ref diff; the
   dispatch's own VERIFY BY text — "exactly one slice per covered milestone" — reads as the latter,
   plural-capable case) and whose commits lie in the diff range, build one slice whose `paths` is
   the union of `file_scope` over every `task_ids` entry across every `batches[]` of that
   milestone (flattened, deduplicated).
2. **Use `file_scope`, not `modified_files`, as the union source** — see Findings above for the
   measured reason. State this explicitly in the plan so 716 (which depends on this record and
   uses the imprecise phrase "modified_files" in its own description) inherits the resolved field
   name rather than re-deriving it independently.
3. **Keep the diff as a defect detector exactly as described**: after computing the union of
   member `file_scope` entries, run the existing `git diff --name-status <target> <work_ref>` and
   report (to the operator, in the STEP 4 printed table, not folded into any slice) every diff
   path matched by no member's `file_scope` glob/prefix. This reuses the glob-matching semantics
   `ss_check_assignment_and_globs()` already implements in the script (shell-style wildcard
   `case`/`[[ ]]` match) — no new matching primitive is needed; a candidate document's `slices[].paths`
   for the milestone-derived slice(s) can be built directly from the union of `file_scope` entries
   and handed to the existing `check` subcommand unmodified, since `check` already treats
   `slices[].paths` as opaque glob strings regardless of where the caller derived them from.
4. **Demote `ss_check_bar()`'s refusal arm to advisory**: delete the `ss_refuse 28 ...` call from
   the `case` default arm (leaving `over="yes"` and the unconditional `echo "SLICE ..."` line
   exactly as they are — no other change to the function). Update the header's exit-code table
   (line 106) to state that 28/`over_bar_no_reason` is retained for compatibility but no longer
   emitted by any code path, per the dispatch's own instruction. `ss_cmd_build()` needs no change
   beyond inheriting the now-non-refusing `ss_check_bar` call it already makes.
5. **In `commands/slice.md` STEP 4**: remove the "A row that is over the bar with no reason blocks
   approval entirely until resolved" sentence and the "do not offer `approve`" instruction; replace
   with: the row still renders with an explicit `OVER, NO REASON` (or equivalent) marker in the
   printed table, but `approve` is always offered, and the operator's choice of `approve` at the
   existing STEP 4 `AskUserQuestion` (the same `approve` / `adjust bar` / `revise` / `cancel`
   prompt 705 built) constitutes the sign-off for that row — no second question, no new option.
   `over_bar_reason` (`single_file`/`generated_tree`) remains available as the optional declared
   justification a row carries into that same sign-off, exactly per the dispatch's item 4.
6. **Amend the decision record.** Add a dated `**Amended by** specs/710_partition_slices_from_milestones_not_diff,
   2026-11-25:` note (or equivalent, naming this task by its slug/number — permitted inside
   `specs/**`) under both `specs/decisions/slice-command-one-path-to-review.md`'s "Basis" section
   (the "as a hint only"/"No inference code" sentence and the "Constraints held" bullet on
   `modified_files`) and its "The size bar" section (the "It is a refusal... An advisory would not
   do" sentence), stating plainly that the proposal source is now milestone-membership-derived with
   the diff as a defect detector, and that the over-bar-without-reason condition is now advisory,
   with the evidence this task's own description cites (the 975-file/320,892-line measured run).
   This is a real, in-scope deliverable of this record, not a documentation nicety: leaving the
   ruling unamended means the decision record actively contradicts the shipped behavior on the two
   points that matter most to a future reader trying to understand why `/slice` works the way it
   does.
7. **Update the suite** (`scripts/tests/test-slice-series.sh`, lines 251-284) per the Findings
   section above: the two refusal-asserting cases (no-reason, and an invalid-reason-string) become
   assertions of the advisory outcome; the two accepted-reason cases are untouched. Add one new
   case (not present today) asserting that an over-bar slice with *no* declared reason is NOT
   refused and still produces `OK` plus a `SLICE ... over=yes reason=-` line, mirroring the
   existing `single_file`/`generated_tree` passing-case shape exactly, so the suite directly
   verifies the dispatch's own VERIFY BY clause rather than only the removal of a refusal.
8. **Do not implement 711/716/714/715's own scope here.** STEP 4's draft instructions should leave
   explicit room for a later record to add the `specs/` exclusion (716) before the defect check and
   per-slice selection (711) without this record needing to be revised — e.g. by stating the
   union/defect computation in terms general enough that "exclude specs/" is a one-line addition,
   not a redesign. This is advisory for the plan's phrasing, not a concrete code requirement of
   this record.

## Decisions

- **File-set union source is `file_scope`, not `modified_files`.** Decided here based on the
  measured non-persistence of `modified_files` across archival (see Findings); the plan should
  treat this as settled rather than re-litigating it, and should note the terminology mismatch
  against 716's description so a later reader is not confused by the two different words for the
  same resolved field.
- **The decision record amendment is in scope for this task**, not a separate follow-up. Both
  reversed rulings live in a record this record's own batch predecessor (705) already amended
  once under the established `**Amended by**` convention; adding this record's own amendment is
  the same kind of action, confined to `specs/decisions/**` (exempt from both the
  no-task-references and no-record-versioning rules), and costs nothing beyond prose.
- **The over_bar_no_reason advisory demotion covers both the absent-reason and the
  invalid-reason-string cases**, not only the literally-absent case the dispatch's prose names.
  Rationale: an invalid reason string carries no more declared justification than an empty one —
  treating them differently would mean a slice with a typo'd `over_bar_reason` value refuses while
  one with none at all does not, which inverts the intended leniency. The plan should state this
  explicitly in its own text rather than leave it to be inferred at implementation time.
- **One slice per covered milestone is read as potentially plural** (not necessarily exactly one
  slice total per `/slice` invocation), based on the dispatch's own VERIFY BY wording ("exactly one
  slice per covered milestone") and on 711's description, which explicitly handles multi-milestone
  selection via `roadmap_milestones` array order. The plan should confirm this reading explicitly
  rather than silently narrowing to "exactly one slice, full stop."

## Risks & Mitigations

| Risk | Mitigation |
|------|------------|
| Leaving the governing decision record unamended, so it actively contradicts the shipped `/slice` behavior on both the proposal-source and the over-bar-refusal points | Treat the amendment (Recommendation 6) as a required deliverable of this record's plan, verified by grep for the new `**Amended by**` text, not an optional nicety |
| Silently narrowing the field choice to `modified_files` (matching 716's loose phrasing and the *current* STEP 4 prose) without checking persistence, producing a union computation that silently returns empty/stale data for any archived member task | Use the measured finding above (`file_scope` persists, `modified_files` does not survive archival) and state the chosen field explicitly in the plan |
| Treating the `over_bar_no_reason` demotion as applying only to the literally-absent-reason case, leaving an invalid-reason-string still refusing (asymmetric, counter to the leniency intent) | Plan and implementation treat "not one of the two accepted values" as one condition, not two, matching the existing `case ... single_file \| generated_tree) : ;; *) ...` structure, which already treats them as the same branch |
| Assuming STEP 4 drafts exactly one slice when the real need (per 711) is one slice per not-yet-covered milestone in roadmap order | Plan explicitly states the multi-milestone draft shape before implementation, rather than discovering the mismatch when 711 is dispatched |
| Suite regression: forgetting that two existing assertions (lines 257, 283) hard-code exit 28 for a condition that no longer refuses | Update both assertions in the same phase that edits `ss_check_bar`, and re-run the full suite (45-case baseline) before and after |
| `commands/slice.md` STEP 4's refusal-reason list for `check`'s other refusal classes (`path_unassigned`, `depends_on_cycle`, etc.) is left stale if the surrounding prose is edited carelessly | Scope the STEP 4 edit precisely to the `over_bar_no_reason` bullet and the draft-source paragraph; leave the other five refusal-class bullets untouched, verified by diff read-through |

## Context Extension Recommendations

- **Topic**: the `file_scope` vs. `modified_files` persistence distinction.
- **Gap**: `context/reference/state-management-schema.md` already documents the prospective-vs-
  retrospective contrast in prose, but does not state the concrete, falsifiable consequence this
  research measured directly (that `modified_files` is physically unavailable for any archived
  task, because its home file is deleted from disk on archival, while `file_scope` survives in
  `specs/archive/state.json`). A future task reaching for "the recorded files a completed task
  touched" has no existing pointer to this consequence and could repeat the same investigation.
- **Recommendation**: add one short paragraph to `state-management-schema.md`'s existing "Contrast
  with `modified_files`/`files_touched`" subsection stating this consequence directly (archived
  tasks retain `file_scope` only; `modified_files`/`files_touched` do not survive archival because
  the task directory holding them is removed), so a later cross-task file-set computation (such as
  this record's own union, or a future audit) does not need to re-derive it from first principles.

## Appendix

**Search queries / commands used**:
- `grep -n "^### 710\." specs/TODO.md` and surrounding context for the full task description.
- `jq`-driven inspection of `specs/state.json`'s `roadmap_milestones` array (M9 entry in full) and
  `specs/archive/state.json`'s `completed_projects`/`archived_projects` counts and field sets.
- `find /home/benjamin/.config/nvim/agent-system -iname "slice*"` to resolve source-store paths.
- `grep -rln "over_bar_no_reason\|over_bar_reason" agent-system/` to confirm the exhaustive
  three-file touch-point set.
- `bash agent-system/extensions/core/scripts/tests/test-slice-series.sh` — live baseline run, 45
  passed / 0 failed.
- `ls -d specs/45_*` / `find specs -maxdepth 1 -iname "45_*"` — confirmed an archived task's
  directory no longer exists on disk, establishing the `modified_files`-non-persistence finding.
- Full reads of `agent-system/extensions/core/commands/slice.md` (410 lines),
  `agent-system/extensions/core/scripts/slice-series.sh` (719 lines),
  `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh`, and the relevant sections
  of `specs/decisions/slice-command-one-path-to-review.md` ("Basis", "The size bar", "Constraints
  held", "Successors", "Rejected alternatives").

**References**:
- `agent-system/extensions/core/commands/slice.md` (STEP 1 lines 52-119; STEP 4 lines 201-278)
- `agent-system/extensions/core/scripts/slice-series.sh` (exit-code table lines 85-110;
  `ss_check_bar()` lines 330-375; `ss_cmd_build()` lines 458-580)
- `agent-system/extensions/core/scripts/tests/test-slice-series.sh` (lines 251-284)
- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh`
- `specs/decisions/slice-command-one-path-to-review.md`
- `specs/705_slice_size_signoff_at_proposal_prompt/summaries/01_size-signoff-proposal-prompt-summary.md`
- `specs/709_declare_work_branch_and_maturity_predicate/` artifacts
- `context/reference/state-management-schema.md` ("File Scope Field" section)
- `specs/state.json` `roadmap_milestones` M9 entry
