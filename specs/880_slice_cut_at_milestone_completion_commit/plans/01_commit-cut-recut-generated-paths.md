# Implementation Plan: Task #880

- **Task**: 880 - Three additions to slice-series.sh: cut at a completion commit, re-cut a pushed slice in place, exclude declared generated paths from the bar
- **Status**: [IMPLEMENTING]
- **Effort**: 12.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/880_slice_cut_at_milestone_completion_commit/reports/01_commit-cut-milestone-slice.md
- **Artifacts**: plans/01_commit-cut-recut-generated-paths.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/state-management.md
  - .claude/rules/source-store-deploy-boundary.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

Three additive mechanisms land in the git extension's `slice-series.sh`, all strictly additive to
the live path-grain model so that every existing path-grain case keeps passing unchanged: a
per-slice commit-cut build mode whose tree is a named completion commit's own tree less the
not-landing set (880), a narrow exception to the locked-slice immutability rule letting a pushed
slice gain one declared deletion and be re-cut in place (866), and a declared-generated-paths
list excluded from the bar's line count through the already-reserved `not_landing_generated=`
disclosure place (655). Scope is confined to the source store at
`agent-system/extensions/git/` plus one decision record under `specs/decisions/`. Done when all
three additions pass their own cases in `test-slice-series.sh` and the amendment note is in
`specs/decisions/slice-command-one-path-to-review.md`.

### Premise Re-Validation

The dispatch flagged two description lines under the Carried-Figure Discipline. Both were checked
against the research report and live state; the results are stated here even where they only
confirm the description:

1. **"HELD with the candidacy record it follows"** — **no longer current, and this changes no
   scope.** `specs/state.json`'s entry for this task reads `status: "planning"`,
   `prior_status: null`, `hold_until_condition: null` (read at plan time): no hold is in force
   now. The description's HELD line describes the record's state when it was last written
   (2026-12-16, per the dispatch's Recorded Starting Position), not the present. The ordering
   claim it carries ("the re-cut (866) is... the first to admit if slicing resumes") is honoured
   by this plan's own sequencing: 866 lands in Phase 1, ahead of the headline 880 addition.
   Both archived candidacy directories named in the description exist as named
   (`specs/archive/866_repair_a_pushed_slice_without_closing_its_request/`,
   `specs/archive/655_branch_aware_orchestration_and_squash_landing/`).
2. **MEASURED FACTS (543 paths / 1,296-path difference / four cuts of 130, 950, 262, 224
   files)** — **still not re-derived; carried on exactly the same footing.** These figures
   describe an external repository (`sapience-app`) that is not part of this working tree and
   has no access path from it. The research report reached the same conclusion and recorded it
   in its own Appendix. Nothing in this plan's phase sizing, file targets, or verification
   criteria depends on any of those five numbers; they motivate the task and are not inputs to
   it.

### Research Integration

The research report's attachment-point findings were re-checked against the live script at plan
time and are carried forward as the design basis:

- `ss_cmd_check` (`scripts/slice-series.sh:775`) is one ordered pipeline
  (`ss_resolve_commits` -> `ss_check_ancestor` -> `ss_check_no_unclaimed_deletions` ->
  `ss_check_assignment_and_globs` -> `ss_check_locked_slice_paths` -> `ss_check_depends_on` ->
  prints -> `ss_check_bar`), and `ss_cmd_build` (line 1078) calls the same functions rather
  than duplicating them. Every addition below is a branch inside that pipeline, never a parallel
  one.
- The one-diff-at-a-time partition in `ss_check_assignment_and_globs` /
  `ss_check_no_unclaimed_deletions` is exactly what a shared file defeats; a commit-cut slice
  must therefore not participate in the per-path partition at all.
- `ss_overlay_slice_tree` (line 850) is base-plus-diff-entries, not "the commit's own tree". The
  commit-cut primitive is a strict simplification of it: one `read-tree` of the named commit,
  `update-index --force-remove` per not-landing match, `write-tree`.
- `base_commit` / `base_slice` and `ss_resolve_unmerged_base` (line 1004, which already uses
  `git merge-base --is-ancestor`) are the existing chaining and ancestry primitives; no new
  chaining concept is needed.
- `ss_check_locked_slice_paths` (line 612) is 866's attachment point; its two refusal sites
  compare sorted `paths` and sorted `old_path_claims` against the durable document at
  `specs/.orchestration/slices/<series_id>.json`.
- `ss_check_bar` (line 733) computes `files`/`lines` from `git diff --numstat` over the slice's
  own glob pathspecs with no exclusion logic, and `ss_cmd_check:789` prints the fixed
  placeholder `not_landing_generated=none declared; every path counts toward the bar`. That
  placeholder is 655's reserved, currently unbacked attachment point.
- **Confirmed at plan time, resolving a question the report left open**: the CI tracker's `stale`
  disposition needs no code at all for 866. `context/contracts/slice-ci-tracker.md` already
  computes `stale` first and locally by comparing the tracker's recorded `head_sha` against the
  slice's current built `commit` in the document, before any forge call. A re-cut moves that
  `commit`, so the pre-repair verdict reports `stale` as a consequence of the existing
  mechanism. This is a fixture assertion in Phase 1, not a mechanism to build, and
  `scripts/slice-ci-tracker.sh` is correctly absent from this task's edit targets.
- **Confirmed at plan time**: the force-with-lease consent path already exists.
  `commands/slice.md` already prints `/please push <remote> slice/<series_id>/<id>
  --force-with-lease` on its rebuild-due branch (line 1373) and already discloses the
  force-with-lease consequence before approval (line 793). The description's "already
  grantable: no /please work is owed" holds; 866 adds a new call site for that existing grant,
  never a new consent surface.

### Prior Plan Reference

No prior plan. This is the task's first plan round.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context, so no roadmap consultation
was performed and no roadmap item is claimed as advanced. Work this plan discovers that belongs
on the roadmap is left to `/roadmap`, which owns those entries.

## Goals & Non-Goals

**Goals**:

- A per-slice commit-cut build mode: a slice naming a milestone's completion commit builds a tree
  equal to that commit's own tree less the not-landing set, with no participation in the per-path
  partition, so a tree no path partition divides is still sliceable.
- Pairwise and target-relative ancestry validation for commit-cut slices, with an off-history or
  out-of-order commit refused by its own named exit code.
- A check-time disclosure naming any milestone whose member tasks are not yet terminal when its
  completion commit is cut, surfaced before approval.
- A narrow exception to the locked-slice rule: a `pushed`/`open` slice may gain one declared
  deletion and be re-cut in place with its request still open, with the supersession recorded
  (both commits, the paths added, the reason).
- A declared-generated-paths list excluded from the bar's **line** count while still listed,
  replacing the fixed `not_landing_generated=` placeholder with a real count-bearing disclosure.
- Every existing path-grain case in `test-slice-series.sh` passing unchanged.
- The amendment note in `specs/decisions/slice-command-one-path-to-review.md`.

**Non-Goals**:

- Re-deriving or reproducing the `sapience-app` figures in MEASURED FACTS (no access path from
  this tree; see Premise Re-Validation above).
- Any push, forge write, or PR/MR operation from `slice-series.sh`. The script's
  no-write invariant is preserved and re-asserted statically; the push stays in
  `commands/slice.md` under the existing typed `/please` grant.
- A bare `git push --force`. Only `--force-with-lease` under a user-typed grant.
- Any new script file. All three additions extend `slice-series.sh` in place, so
  `agent-system/extensions/git/manifest.json` and `suite-classification.data` stay untouched.
- Any literal branch or remote name in any deliverable.
- Changing `scripts/slice-ci-tracker.sh` or `scripts/slice-greenness.sh` behaviour (see
  Research Integration: neither needs a change).
- Reconstructing a fuller specification for archived 866/655 beyond this task's own description
  text (both candidacy records carry no artifacts of their own).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A commit-cut slice declared out of order relative to another in the same series silently builds a stack whose order does not match git ancestry | H | M | Phase 2 validates pairwise ancestry across all commit-cut slices in the series at `check` time, not only target-to-first-commit, refusing by its own named code |
| A mixed series (path-grain and commit-cut slices together) lets a path be claimed by a path-grain glob and also swept into a later commit-cut slice's full-tree snapshot | H | M | **Mixed series are declared out of scope for this task** (see Decisions below). Phase 2 refuses a document mixing the two modes by its own named exit code, documents the interaction in the schema comment, and leaves the question to a successor rather than guessing a resolution the task's own fixture does not exercise |
| 655's exclusion applied to both the file and the line count, contradicting the record's own "excluded from the line count and still listed" | M | M | Phase 1 excludes only from the `lines` sum in `ss_check_bar`'s numstat parsing; the file stays counted. A fixture asserts `files` unchanged and `lines` reduced on the same fixture |
| 866's "refused when it would retarget" read as forbidding any `base_commit` change, breaking the existing rebuild-on-merge path that legitimately moves it | H | M | Phase 1 scopes the new refusal to a redeclaration while the slice is `pushed`/`open`; `ss_resolve_unmerged_base`'s own rebuild path keeps moving `base_commit` as today. A fixture asserts the existing rebuild path still moves it |
| New exit code numbers collide with concurrent work on the same file | M | L | Each phase re-reads the live EXIT CODES table and claims the next free number at authoring time rather than trusting this plan's suggested 37/38/39 (see each phase's Scope Hypothesis) |
| New suite cases pass against the stale deployed mirror and hide a source-store defect (or fail spuriously before redeploy) | H | H | Every pre-redeploy phase runs the suite with `CORE_TEST_SUBJECT_MODE=source-store`, the sanctioned override for this suite's `deploy-tree-first` subject resolution; Phase 6 redeploys and re-runs without the override |
| The decision-record amendment lands in a section whose prior amendment already demoted a refusal to an advisory, and reads as a second demotion of the same condition | M | M | Phase 5's size-bar amendment note carries an explicit "this changes no mechanism" paragraph naming the already-built mechanisms, per the distinction recorded for criterion-vs-mechanism amendments |

## Decisions

- **All three additions stay in one task and one plan, sequenced 866+655 before 880.** The
  research flagged whether 866 should land independently as a question for the operator. The
  task as filed bundles all three and its DONE WHEN names all three, so splitting is outside
  what this plan may decide; the urgency the description gives 866 ("the first to admit if
  slicing resumes") is instead honoured by sequencing it into Phase 1, ahead of the headline
  880 work. No `user_decision` is raised for this: the scope question was already answered by
  how the task was filed.
- **Phase 1 carries both 655 and 866 rather than splitting them into two phases.** They are
  mutually independent (different functions: `ss_check_bar` versus
  `ss_check_locked_slice_paths`) but share file territory in `slice-series.sh`,
  `commands/slice.md`, and `test-slice-series.sh`, so they can never be dispatched
  concurrently. With no ordering edge between them and no territory separation available, a
  boundary between them would be thematic only. Their task lists below stay in two clearly
  labelled sub-step groups so each lands as its own green commit.
- **Both Phase 1 additions precede 880.** Each is a predecessor of a different function 880 must
  extend: 655 establishes the bar-exclusion surface that 880's own commit-cut bar measurement
  must honour, and 866 establishes the narrow-exception structure in
  `ss_check_locked_slice_paths` that 880's `cut_commit` immutability clause extends. Landing them
  first means each is written once, against the final shape of the function.
- **Mixed path-grain / commit-cut series are out of scope and refused by name.** The task's own
  fixture is a pure two-milestone, all-commit-cut case, and the research reached no design
  recommendation for the mixed interaction. A named refusal is honest, cheap, and reversible by a
  successor; silently admitting the mix would let a path reach review through two slices at once.
- **An unfinished-milestone cut is a disclosure, not a refusal.** The description says such a cut
  "names it before approval", which is a check-time disclosure line parallel to
  `ss_print_standing_line` and `ss_print_degraded_notes`, consumed by the command file's approval
  prompt — not a hard refusal that would make an in-flight milestone uncuttable.
- **The commit-cut selector field is named `cut_commit`.** One new per-slice string field, absent
  or empty on every existing document, so a document that does not declare it is checked and
  built exactly as today.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |
| 6 | 6 | 5 |

Phases within the same wave can execute in parallel. Every wave here holds exactly one phase:
all six phases write to overlapping file territory in `agent-system/extensions/git/`, so no two
can be dispatched concurrently, and each successive wave carries a real ordering edge stated in
its phase's **Depends on** rationale.

**Measured plan-time baseline** (starting commit `5a62e91fdc7bd5da8224d743e60ba1572475b180`):
`CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/git/scripts/tests/test-slice-series.sh`
-> **176 passed, 0 failed**. The suite is green at the starting commit, so every phase's
criteria below are phrased absolutely (0 failed) rather than baseline-relative; the pass count is
recorded so a later regression is attributable.

**Standing true-read mechanism for every pre-redeploy phase.** `test-slice-series.sh` resolves
its subjects `deploy-tree-first` (`common_test_resolve_subject`, verified live), so an
unqualified run resolves the **deployed** `.claude/scripts/slice-series.sh` and proves nothing
about a source-store edit awaiting redeploy. Every phase before Phase 6 therefore runs the suite
with `CORE_TEST_SUBJECT_MODE=source-store`, the one recognized override for this suite's stated
preference (mode vocabulary: `deployed` | `source-store` | `deploy-tree-first`; the first two are
correctness requirements and are never overridden, the third is a preference the environment
variable overrides). This override was exercised at plan time to produce the baseline above.

---

### Phase 1: Generated-path bar exclusion (655) and locked-slice re-cut in place (866) [IN PROGRESS]

**Goal**: Land the two additions that attach to already-built, well-isolated functions: the bar's
declared-generated-paths exclusion through the reserved `not_landing_generated=` place, and the
narrow locked-slice exception letting a pushed slice gain one declared deletion and be re-cut in
place with its request still open.

**Tasks**:

Sub-step group A — 655, declared generated paths:

- [x] Add a declared-generated-paths list to the series-document schema (document-level, with the
      per-slice form only if the fixture needs it), documented in the schema block at the top of
      `scripts/slice-series.sh` alongside `not_landing`, stating explicitly that a generated path
      still LANDS and is still listed — it is excluded from the line count only, never held back.
      *(completed: document-level `generated_paths` key)*
- [x] Exclude matching paths from the `lines` sum in `ss_check_bar`'s numstat parsing only. Leave
      the `files` count and the printed `SLICE ... files=` field unchanged, matching
      `specs/decisions/slice-command-one-path-to-review.md`'s "What is counted" wording verbatim
      ("excluded from the line count and still listed"). *(completed)*
- [x] Replace the fixed placeholder at `ss_cmd_check`'s `not_landing_generated=none declared;
      every path counts toward the bar` line with a real count-bearing disclosure, following
      `ss_print_standing_line`'s zeros-shown-as-zeros convention: a series declaring nothing still
      prints an explicit `none declared` line, never a blank one.
      *(completed: `ss_print_generated_line`, called from both `ss_cmd_check` and `ss_cmd_build`)*
- [x] Confirm the declaration is inert and silent in a repository that ignores `specs/` — the
      description's own requirement. Nothing is committed differently by this addition.
      *(completed: `generated_paths` only affects the printed lines= disclosure and sum, never a
      commit/write path; confirmed by design, orthogonal to the specs/ ignore status)*
- [x] Add fixture cases: (i) a declared generated path reduces `lines` and leaves `files`
      unchanged on the same fixture; (ii) a series with no declaration prints `none declared` and
      every existing bar row is byte-identical to today's; (iii) the disclosure line's count
      matches the number of paths actually excluded. *(completed: 3 new cases)*
- [x] Commit this group as its own green sub-step. *(completed: landed together with group B in
      one phase commit -- see Phase 1's own commit note below)*

Sub-step group B — 866, re-cut in place:

- [x] Extend `ss_check_locked_slice_paths` with a narrowly-scoped allowance: a `pushed`/`open`
      slice's candidate `paths` / `old_path_claims` may be a **superset** of the durable set by
      deletion-shaped entries only, without tripping exit 29. Every other divergence on a locked
      slice still refuses 29 exactly as today — a path moved to a different slice, a dropped
      `pushed`/`open` id, a changed `depends_on`, a changed target. *(completed: a changed
      `depends_on` and a series-level retarget are now explicitly checked and refused too, since
      neither was previously checked at all)*
- [x] Scope the new refusal to a redeclaration while the slice is `pushed`/`open`. Do **not**
      touch `ss_resolve_unmerged_base`'s existing rebuild-on-merge path, which legitimately moves
      `base_commit` today and must keep doing so. *(completed)*
- [x] Record the supersession in the series document: both commits (pre-repair and post-repair),
      the paths added, and the reason. Write it on the build path, where both commits are already
      in hand (`ss_cmd_build` already rewrites `commit`/`base_commit`/`base_slice`/`ref`/`state`
      per slice); carry the added-path delta from the check that computed it. Add the field to the
      schema block. *(completed: per-slice `supersession` field)*
- [x] Hold exits 29 and 33 unchanged for existing callers: 29 keeps its reason string and
      conditions for every case the allowance does not name, and 33 (`abandon_open_request`) is
      untouched. Assert both with fixtures. *(completed: no new exit code introduced; 33 untouched
      by this phase)*
- [x] Add the repair flow to `commands/slice.md`: the re-cut is proposed, approved, built with
      `build --only <id>`, and pushed with the existing typed `/please push <remote>
      slice/<series_id>/<id> --force-with-lease` line — the same grant path STEP 7's rebuild-due
      branch already prints. No new consent surface, and no agent-performed push.
      *(completed: new STEP 4d, gated by STEP 5 item 1's new repair branch)*
- [x] Add fixture cases: (i) a pushed slice gaining one declared deletion passes `check` and
      `build --only` replaces its head; (ii) moving a path between slices still refuses 29;
      (iii) a `depends_on` or target change on a locked slice still refuses 29; (iv) the CI
      tracker reports the pre-repair verdict `stale` after the re-cut, which follows from the
      tracker's existing local `head_sha`-versus-current-`commit` comparison and needs no new
      code; (v) the static no-forge-write assertion still holds over the script's non-comment
      lines; (vi) a new static assertion that no bare `git push --force` (as distinct from
      `--force-with-lease`) appears in either `slice-series.sh` or `commands/slice.md`.
      *(completed: 7 new cases, including both depends_on and retarget as separate cases, plus a
      STEP 4d existence assertion)*
- [x] Commit this group as its own green sub-step. *(deviation: altered — landed as one phase
      commit together with group A, not two separate commits, because both groups' edits were
      authored in the same dispatch before any intermediate checkpoint and share the same three
      files (`slice-series.sh`, `commands/slice.md`, `test-slice-series.sh`); splitting
      after the fact would require hunk-level patch surgery rather than file-level staging. Both
      groups are independently green and independently reviewable in the diff)*

**Timing**: 2.5 hours

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase is estimated at roughly 70 lines of script change across two
functions plus one schema block, one `commands/slice.md` section, and about 9 new suite cases.
The counts, and the claim that 655 needs no change outside `ss_check_bar` and the placeholder
line, are hypotheses to confirm at HEAD before editing: re-read `ss_check_bar`,
`ss_check_locked_slice_paths`, and the `not_landing_generated=` print site, and re-count the
suite's passing total, rather than trusting these figures. No new exit code is claimed by this
phase (866 extends exit 29's conditions and leaves 33 alone), so no exit-number collision risk
applies here.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/git/scripts/slice-series.sh agent-system/extensions/git/commands/slice.md agent-system/extensions/git/scripts/tests/test-slice-series.sh` covers this phase's declared set — the selector run over that whole set at plan time returned `test-batch-admission-lib.sh`, `test-delivery-cause-report.sh`, `test-orchestrate-build-dispatch.sh`, `test-slice-ci-tracker.sh`, `test-slice-gate-forecast.sh`, `test-slice-greenness.sh`, `test-slice-series.sh`, `test-suite-selection-dual-copy.sh`, with no unmapped path — and because this edit is a source-store edit awaiting Phase 6's redeploy, the real pre-redeploy evidence is the direct source-store run named in Verification below.

**Files to modify**:

- `agent-system/extensions/git/scripts/slice-series.sh` - schema block: declared-generated-paths list and the per-slice supersession field; `ss_check_bar` line-sum exclusion; `ss_cmd_check`'s `not_landing_generated=` disclosure; `ss_check_locked_slice_paths` narrow allowance; build-path supersession write
- `agent-system/extensions/git/commands/slice.md` - the re-cut repair flow, reusing the existing typed force-with-lease grant line
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - roughly 9 new cases across both sub-step groups, including the two static assertions (no forge write, no bare force)

**Verification**:

- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/git/scripts/tests/test-slice-series.sh` reports **0 failed** and a passing total at or above the 176 measured at the starting commit, with every pre-existing case still passing (no case renamed or removed to accommodate a new one).
- The 655 fixture shows `files` unchanged and `lines` reduced on the same fixture, and a series with no declaration prints an explicit `none declared` disclosure line.
- The 866 fixtures show: the single-deletion re-cut admitted; a path moved between slices, a `depends_on` change, and a target change each still refusing 29; the tracker's pre-repair verdict reported `stale`.
- `grep -nE 'git push( |$)' agent-system/extensions/git/scripts/slice-series.sh` returns nothing outside the header comment, and no bare `--force` (without `-with-lease`) appears in either edited file.

---

### Phase 2: Commit-cut schema, mode branching, and check-time refusals (880) [IN PROGRESS]

**Goal**: Teach `check` about a slice that names a completion commit instead of declaring paths:
the new field, the branch that keeps such a slice out of the per-path partition entirely, the
ancestry and ordering refusals, the mixed-series refusal, and the unfinished-milestone
disclosure.

**Tasks**:

- [x] Add the per-slice `cut_commit` field to the schema block in `scripts/slice-series.sh`,
      documented beside `paths`: a commit on the work ref's first-parent history naming the
      milestone's completion commit, used **in place of** `paths`. State explicitly that a slice
      declaring neither is checked and built exactly as before this field existed, and that a
      slice declaring both is refused (see the mixed-series refusal below). *(completed)*
- [x] Branch the per-path partition: `ss_check_assignment_and_globs` and
      `ss_check_no_unclaimed_deletions` skip `cut_commit`-bearing slices entirely, so a shared
      file no partition divides never reaches `path_in_two_slices` (24) or
      `path_unassigned` (23) on account of a commit-cut slice. Confirm by fixture that a
      path-grain-only document's counts (`diff_total`, `assigned`, `unassigned`, `in_two_slices`,
      `not_landing`) are byte-identical to today's.
      *(completed: `SS_ANY_CUT_COMMIT` guard, set by the new `ss_check_cut_commit_mode`; fixture
      880 (viii))*
- [x] Extend `ss_check_locked_slice_paths` so a `pushed`/`open`/`merged` commit-cut slice's
      `cut_commit` is immutable on the same footing as `paths` and `old_path_claims`, reusing
      exit 29 and composing with Phase 1's narrow allowance rather than bypassing it.
      *(completed)*
- [x] Give commit-cut slices a bar measurement in `ss_check_bar` (today they would measure
      `files=0 lines=0`, since the function reads `paths` only): measure the cut tree against the
      slice's own base, and apply Phase 1's declared-generated-paths line exclusion to that
      measurement too. *(completed: chained via `SS_CUT_PARENT`, not_landing-filtered, with
      655's generated-paths exclusion applied to the resulting lines= sum)*
- [x] Add the ancestry refusal: the resolved target must be an ancestor of each `cut_commit`, and
      each `cut_commit` must be on the resolved work ref's history. An off-history commit is
      refused with its own named reason and its own exit code. *(completed: exit 37,
      cut_commit_off_history)*
- [x] Add the ordering refusal: across all commit-cut slices in the series, in document order,
      each `cut_commit` must be an ancestor of the next. An out-of-order commit is refused with
      its own named reason and its own exit code. Use `git merge-base --is-ancestor`, the same
      primitive `ss_check_ancestor` and `ss_resolve_unmerged_base` already use. *(completed: exit
      38, cut_commit_out_of_order)*
- [x] Add the mixed-series refusal: a document declaring both a `paths`-bearing slice and a
      `cut_commit`-bearing slice, or one slice declaring both fields, is refused with its own
      named reason and exit code (see Decisions — mixed series are out of scope for this task).
      Document the rejected interaction in the schema comment so the next reader does not
      re-derive it. *(completed: exit 39, mixed_series_cut_commit)*
- [x] Add the unfinished-milestone disclosure: for each `cut_commit`, cross-reference the
      milestone its slice id names against `specs/state.json`'s `roadmap_milestones` member-task
      statuses and print one disclosure line naming any member whose task is not terminal.
      Parallel to `ss_print_standing_line` / `ss_print_degraded_notes` — printed from both
      `ss_cmd_check` and `ss_cmd_build`, never a refusal, and degrading silently to no line when
      no milestone resolves for the slice id (the same degrade `ss_write_pr_body_if_absent`
      already takes for a legacy letter-id series). *(completed:
      `ss_print_unfinished_milestone_notes`)*
- [x] Extend the EXIT CODES table in the script header with each new code and its one named
      reason, following the file's own one-reason-per-number convention. *(completed: 37, 38, 39
      -- the live table's next free numbers, confirmed at edit time)*
- [x] Add fixture cases, each committed as its own green sub-step where it stands alone: a
      two-milestone commit-cut document passing `check`; an off-history commit refused by name;
      an out-of-order pair refused by name; a mixed document refused by name; a `cut_commit`
      change on a pushed slice refusing 29; an unfinished-milestone disclosure line printed; and
      the full existing path-grain suite unchanged. *(completed: 8 new cases (i)-(viii), including
      both a single-slice and a two-slice mixed-series variant; landed as one phase commit, same
      deviation rationale as Phase 1)*

**Timing**: 3 hours

**Depends on**: 1

Phase 1 establishes both of the surfaces this phase extends: `ss_check_bar`'s generated-path
line exclusion (which this phase's new commit-cut bar measurement must honour) and
`ss_check_locked_slice_paths`'s narrow-allowance structure (which this phase's `cut_commit`
immutability clause composes with). Landing Phase 1 first means each is written once against
the final shape of its function instead of being re-touched.

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase is estimated at roughly 120 lines of script change across five
functions plus the schema and EXIT CODES blocks, and about 7 new suite cases. It additionally
assumes **three** new exit codes are needed (off-history, out-of-order, mixed-series) and that
the next free numbers are **37, 38, 39** — the live table's current maximum is 36. Confirm all of
this at HEAD before editing: re-read the EXIT CODES block and claim whatever the next free
numbers actually are rather than these, since concurrent work on the same file could have taken
them; and re-read `ss_check_bar` after Phase 1 landed rather than assuming its pre-Phase-1 shape.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/git/scripts/slice-series.sh agent-system/extensions/git/scripts/tests/test-slice-series.sh` covers this phase's declared set — the selector run over that whole set at plan time returned `test-delivery-cause-report.sh`, `test-slice-ci-tracker.sh`, `test-slice-gate-forecast.sh`, `test-slice-greenness.sh`, `test-slice-series.sh`, `test-suite-selection-dual-copy.sh`, with no unmapped path — and the real pre-redeploy evidence for this source-store edit is the direct source-store run named in Verification below.

**Files to modify**:

- `agent-system/extensions/git/scripts/slice-series.sh` - `cut_commit` schema key and the mixed-mode prohibition note; EXIT CODES table entries; partition skips in `ss_check_assignment_and_globs` and `ss_check_no_unclaimed_deletions`; `cut_commit` immutability in `ss_check_locked_slice_paths`; commit-cut bar measurement in `ss_check_bar`; new ancestry/ordering/mixed-series checks; the unfinished-milestone disclosure printer
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - roughly 7 new `check`-level cases plus the path-grain-unchanged assertion

**Verification**:

- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/git/scripts/tests/test-slice-series.sh` reports **0 failed**, with every case from the starting baseline and from Phase 1 still passing.
- A two-milestone commit-cut document over a fixture whose shared file defeats every path partition passes `check` without reaching 23, 24, or 25.
- An off-history `cut_commit`, an out-of-order pair, and a mixed path-grain/commit-cut document each refuse with their own named reason string and their own distinct exit code, asserted by code **and** by reason text.
- A path-grain-only document's printed counts are byte-identical to the pre-phase output (captured before the edit and diffed).

---

### Phase 3: The commit-cut tree primitive and build path (880) [IN PROGRESS]

**Goal**: Build a commit-cut slice: a tree equal to the named commit's own tree less the
not-landing set, chained through the existing `base_commit` / `base_slice` fields, so a
two-milestone series builds two stacked slices over a tree no path partition divides.

**Tasks**:

- [x] Add the commit-cut tree primitive beside `ss_overlay_slice_tree`: a private
      `GIT_INDEX_FILE` (mktemp, removed after `write-tree`, exactly as the overlay does),
      `git read-tree <cut_commit>`, then `git update-index --force-remove` for every tracked path
      matching the slice's own `not_landing` entries or `SS_STANDING_NOT_LANDING`, then
      `write-tree`. No per-path add/replace branch is needed — the whole tree arrives from the
      one `read-tree`. Touch no real repo state: HEAD, the shared index, and the working tree
      stay untouched, as for every other command in this script. *(completed: `ss_cut_commit_tree`)*
- [x] Branch `ss_cmd_build` to call the new primitive for a `cut_commit`-bearing slice and
      `ss_overlay_slice_tree` for every other slice, leaving the parent resolution,
      compare-and-swap, per-slice jq document update, and `ss_write_pr_body_if_absent` shared and
      unchanged. *(completed)*
- [x] Chain successive commit-cut slices through the existing `base_commit` / `base_slice` fields
      and `ss_resolve_unmerged_base`, so slice 2's parent is slice 1's own built commit and not
      the series target. Add no new chaining concept.
      *(deviation: altered — chaining is positional among SS_CUT_IDS (document order), inlined
      directly in the build loop rather than reusing `ss_resolve_unmerged_base`, because a
      commit-cut slice typically declares no `depends_on` at all for that function's
      multi-candidate resolution to operate over; the same single-candidate
      commit_for-then-recorded-.commit fallback shape is preserved, just inlined rather than
      called through that function)*
- [x] Confirm `build --only <id>` still materializes exactly one commit-cut slice and leaves every
      other slice's recorded fields byte-identical (refusal 31 unchanged for an undeclared id).
      *(completed: fixture (v); refusal 31 unchanged by regression -- its own existing cases
      still pass unaffected, since this phase never touched that check)*
- [x] Add the two-milestone fixture: a repository whose shared file defeats every path partition,
      a two-slice commit-cut series, and assertions that each slice's tree equals the named
      commit's tree less the not-landing set (compare tree object ids against an independently
      constructed expected tree, not against a path listing). *(completed)*
- [x] Add the ancestry fixture: a branch merged before the cut is an ancestor of the built slice
      commit — asserted with `git merge-base --is-ancestor`, which follows from the cut tree and
      needs no separate production check. *(completed)*
- [x] Add the merge-back fixture: merging the landed result back leaves `specs/**` intact, i.e.
      the standing not-landing exclusion holds through the commit-cut primitive's
      `--force-remove` arm just as it does through the overlay. *(completed)*
- [x] Re-assert statically that the script still performs no push and no forge write after the
      new primitive lands. *(completed by regression: the existing re-asserted static check
      still passes unaffected)*

**Timing**: 3 hours

**Depends on**: 2

`ss_cmd_build` refuses whatever `check` refuses by routing through the same validation
functions, so no fixture can exercise the build path until Phase 2's `check` admits a
commit-cut document. This is a hard ordering edge, not a preference.

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase is estimated at roughly 60 lines of script change (one new
function plus one branch in `ss_cmd_build`) and about 5 new suite cases, including one new
multi-commit fixture repository. The claim that the new primitive is a strict subset of
`ss_overlay_slice_tree`'s operations, and that no change to `ss_resolve_unmerged_base` is needed
for chaining, are hypotheses to confirm by re-reading both functions at HEAD before editing.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/git/scripts/slice-series.sh agent-system/extensions/git/scripts/tests/test-slice-series.sh` covers this phase's declared set — the same plan-time selector run as Phase 2 over this identical path set returned `test-delivery-cause-report.sh`, `test-slice-ci-tracker.sh`, `test-slice-gate-forecast.sh`, `test-slice-greenness.sh`, `test-slice-series.sh`, `test-suite-selection-dual-copy.sh`, with no unmapped path — and the real pre-redeploy evidence for this source-store edit is the direct source-store run named in Verification below.

**Files to modify**:

- `agent-system/extensions/git/scripts/slice-series.sh` - the commit-cut tree primitive beside `ss_overlay_slice_tree`; the build-path branch in `ss_cmd_build`
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - the two-milestone shared-file fixture and roughly 5 build-level cases

**Verification**:

- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/git/scripts/tests/test-slice-series.sh` reports **0 failed**, with every case from Phases 1-2 and the starting baseline still passing.
- On the two-milestone fixture, `build` produces two slice commits whose trees each equal the named commit's tree less the not-landing set, verified by tree object id against an independently built expected tree.
- A branch merged before the cut is an ancestor of the corresponding slice commit (`git merge-base --is-ancestor` exits 0).
- Merging the landed result back leaves `specs/**` byte-identical.
- `git status --porcelain` in the fixture repository is unchanged across the build (HEAD, index, and working tree untouched), and the static no-push / no-forge-write assertions still pass.

---

### Phase 4: Command-file commit-cut drafting and approval disclosure [IN PROGRESS]

**Goal**: Give `commands/slice.md` the commit-cut drafting path — selecting a milestone's
completion commit, carrying the unfinished-milestone disclosure into the approval prompt, and
naming the resulting slices — so the mechanism built in Phases 2-3 is reachable through the one
user-invoked command.

**Tasks**:

- [x] Add the commit-cut drafting branch beside the existing milestone-derived path-grain
      drafting (`milestone_maturity_member_file_scope`): when the operator's milestones cannot be
      partitioned by path, draft each slice with `cut_commit` set to that milestone's own
      completion commit on the work ref's first-parent history, declaring no `paths`.
      *(completed: new subsection inside the `slice_grain == "milestone"` branch, resolving the
      completion commit by walking `git log --first-parent --reverse` and confirming it with the
      operator)*
- [x] Carry Phase 2's unfinished-milestone disclosure line into the approval prompt, printed
      above the approve question in the same block style as the existing shared-path disclosure,
      so a cut carrying another milestone's unfinished work names it before approval rather than
      after. *(completed)*
- [x] State, in the cost line before approval, that a commit-cut slice's boundary is the named
      commit's tree and not a path declaration — so an operator reading the proposal knows the
      subtraction that produced it is the not-landing set, not a partition. *(completed)*
- [x] Use no literal branch or remote name anywhere in the new text, consistent with the rest of
      the file. *(completed; asserted statically)*
- [x] Add static suite assertions over `commands/slice.md`: the commit-cut drafting branch exists
      and names `cut_commit`; the unfinished-milestone disclosure is printed before the approve
      question; the file still carries no forge-write or bare-force invocation.
      *(completed: 5 new static assertions; the forge-write/bare-force re-assertion is scoped to
      this phase's own new text, never the whole file, since STEP 7 legitimately carries
      gh/glab forge-write invocations elsewhere by design)*

**Timing**: 2 hours

**Depends on**: 3

The command file's drafting branch names the field, the refusals, and the disclosure line that
Phases 2 and 3 define; drafting it earlier would describe a mechanism that does not yet exist,
and its static assertions would pin text against an unbuilt surface.

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase is estimated at roughly one new drafting section plus two
amended prompt blocks in `commands/slice.md` and about 3 new static suite assertions. The
assumption that the existing `milestone_maturity_member_file_scope` drafting step needs no change
(only a sibling branch beside it) is a hypothesis to confirm by re-reading that step at HEAD.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/git/commands/slice.md agent-system/extensions/git/scripts/tests/test-slice-series.sh` covers this phase's declared set — the selector run over that whole set at plan time returned `test-batch-admission-lib.sh`, `test-orchestrate-build-dispatch.sh`, `test-slice-ci-tracker.sh`, `test-slice-gate-forecast.sh`, `test-slice-greenness.sh`, `test-slice-series.sh`, `test-suite-selection-dual-copy.sh`, with no unmapped path — and the real pre-redeploy evidence for this source-store edit is the direct source-store run named in Verification below.

**Files to modify**:

- `agent-system/extensions/git/commands/slice.md` - the commit-cut drafting branch, the unfinished-milestone disclosure in the approval prompt, and the cost-line statement
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - roughly 3 new static assertions over `commands/slice.md`

**Verification**:

- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/git/scripts/tests/test-slice-series.sh` reports **0 failed**, with every case from Phases 1-3 and the starting baseline still passing.
- The new static assertions pass: the drafting branch names `cut_commit`, and the unfinished-milestone disclosure appears above the approve question.
- No literal branch or remote name appears in any text this phase added (`grep` over the added hunks).
- The existing forge-line and allowed-tools static assertions over `commands/slice.md` still pass unchanged.

---

### Phase 5: Decision-record amendment and greenness-contract addendum [IN PROGRESS]

**Goal**: Record what was built: the dated amendment note in
`specs/decisions/slice-command-one-path-to-review.md` covering all three additions, and the
one-paragraph addendum to `context/contracts/slice-greenness-check.md` confirming (or correcting)
that its memoization model already generalizes to a slice whose tree is not built by overlay.

**Tasks**:

- [x] Amend `## The mechanism` with a dated `**Amended by**` note in the record's own existing
      convention: the script now has a second per-slice build mode, selected by `cut_commit`,
      whose tree is the named commit's own tree less the not-landing set rather than a base
      overlaid with selected diff entries. Name the as-built refusals and the disclosure.
      *(completed)*
- [x] Amend `## The size bar`'s `What is counted` bullet: the declaration of generated paths now
      exists, replacing that bullet's "until it exists every path counts and prompt 2 says so"
      with what is now true — paths declared generated are excluded from the line count and still
      listed, disclosed on every run through the `not_landing_generated=` line. *(completed)*
- [x] **Include, in the size-bar note, an explicit paragraph stating that this amendment changes
      no mechanism**, naming the already-built mechanisms it leaves intact (the over-bar-advisory
      behaviour that section's prior 2026-11-25 amendment established, and `ss_check_bar`'s
      refuse-nothing contract). Without it, a criterion amendment landing in a section whose
      prior amendment already demoted a refusal to an advisory reads as a second demotion of the
      same condition; the distinction between what the mechanism does and which test it serves is
      not self-evident from the note's position in the section. *(completed)*
- [x] Amend the record where the locked-slice/force-with-lease rules live (`## Grants` and the
      `Order of opening` paragraph under `## The mechanism`) with the 866 addition: a pushed
      slice may be repaired in place with its request still open, under a typed
      `--force-with-lease` grant, with the supersession recorded; the refusals that still hold
      are named. *(completed: one amendment note in each of the two named locations)*
- [x] Add the one-paragraph addendum to `context/contracts/slice-greenness-check.md` confirming
      that its memoization-by-distinct-commit and diff-against-own-base model applies unchanged
      to a commit-cut slice (it memoizes by commit sha, not by how the commit was built).
      **Correct it instead if Phase 3's build fixtures showed otherwise** — reach the conclusion
      from what was built, not from this plan's expectation. *(completed: confirmed unchanged,
      consistent with Phase 3's own fixtures -- no correction needed)*
- [x] **Review both of that contract's registration descriptions against its new content and
      reach a stated conclusion about each**, rather than assuming either is stable: its row in
      `agent-system/extensions/git/README.md` (confirmed present at plan time, line 19, where the
      file is named alongside `contracts/slice-ci-tracker.md`), and its `summary` field in
      `agent-system/extensions/git/index-entries.json` (confirmed present at plan time, currently
      "Repo-agnostic per-slice greenness facility: memoization-over-distinct-commits mo..."). If
      the addendum makes either description incomplete, update it in this phase; if not, record
      "no registration change required" **as a conclusion reached after reading both against the
      new content**.
      *(completed, conclusion: **no registration change required** for either. The README.md row
      is a bare membership listing (the file's path only, no content description) and remains
      accurate as-is. The index-entries.json `summary` describes the existing
      memoization-over-distinct-commits model, which the new paragraph only confirms generalizes
      unchanged -- it adds no new capability the summary would need to name. The `line_count`
      field (176 -> 186 after this phase's one-paragraph addition) is the one coupled value that
      DOES need reconciling, scheduled in Phase 6 as the plan already declares.)*
- [x] Use no literal branch name and no new task-number citation outside what the record's own
      existing convention already uses within `specs/**`. *(completed: task-number citations
      follow the record's own existing "task NNN (slug)" convention, used only within
      specs/decisions/ -- specs/** is the standing exemption -- and never in
      slice-greenness-check.md, which is outside specs/** and carries none)*

**Timing**: 1.5 hours

**Depends on**: 4

The amendment note states what now exists across the script and the command file, so it is
written once, after all three mechanisms and the command surface have landed, rather than
describing an intention that later phases might have changed. The greenness addendum likewise
reports Phase 3's observed build behaviour, not a prediction of it.

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase is estimated at four amendment notes in the decision record plus
one paragraph in the greenness contract. It further assumes the amendment targets exist as named
— all five were confirmed present on disk at plan time (`specs/decisions/slice-command-one-path-to-review.md`
at 965 lines with `## The mechanism`, `## The size bar`'s `What is counted` bullet, and
`## Grants` all located; `context/contracts/slice-greenness-check.md` at 176 lines; the
`README.md` row; the `index-entries.json` entry with `line_count: 176`). If any target has moved
or been renamed by the time this phase runs, locate its successor section by heading and record
the substitution in the commit message rather than inventing a new section. The two registration
descriptions are declared below as review targets that may or may not change; whether either is
edited is the conclusion of the review step above, not a prediction.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh specs/decisions/slice-command-one-path-to-review.md agent-system/extensions/git/context/contracts/slice-greenness-check.md agent-system/extensions/git/index-entries.json agent-system/extensions/git/README.md` covers this phase's declared set — the selector run over that whole set at plan time returned a MIXED output, `__FULL_SWEEP__` (for the unmapped `specs/**` path, so no sentinel claim is made here) alongside these 29 real suites: test-audit-task-proposals.sh, test-check-record-versioning.sh, test-check-task-references.sh, test-context-reachability.sh, test-deploy-orphans.sh, test-engine-written-state-paths-lib.sh, test-gate3-parallel-equivalence.sh, test-gate3-strict-equivalence.sh, test-gate-cache-equivalence.sh, test-generate-context-line-counts.sh, test-index-entries-schema.sh, test-install-uninstall-extension.sh, test-lean-src-roots.sh, test-lint-agent-contracts.sh, test-lint-dead-command-recommendations.sh, test-lint-extension-readme-table.sh, test-manifest-scripts-sync.sh, test-milestone-review-handoff.sh, test-orchestrate-batch-admit.sh, test-plan-file-scope-harvest.sh, test-record-version-patterns.sh, test-roadmap-command-registration.sh, test-script-inventory.sh, test-slice-ci-tracker.sh, test-slice-gate-forecast.sh, test-slice-greenness.sh, test-slice-series.sh, test-solver-offload-provider-seam.sh, test-validate-state.sh.

**Files to modify**:

- `specs/decisions/slice-command-one-path-to-review.md` - dated amendment notes in `## The mechanism`, `## The size bar`'s `What is counted` bullet (with the explicit no-mechanism-change paragraph), `## Grants`, and the `Order of opening` paragraph
- `agent-system/extensions/git/context/contracts/slice-greenness-check.md` - the one-paragraph commit-cut addendum
- `agent-system/extensions/git/index-entries.json` - this edit moves the greenness contract's derived `line_count` (currently 176) and may require its `summary` to be updated; declared here as the coupled generated surface, with regeneration scheduled in Phase 6 because the check that detects the drift (`check-extension-docs.sh` Rule R) is not commit-blocking in this repository
- `agent-system/extensions/git/README.md` - review target: the greenness contract's registration row (line 19), edited only if the addendum makes it incomplete

**Verification**:

- `bash .claude/scripts/validate-artifact.sh` is not applicable here (no `specs/**` report/plan/summary artifact is edited); instead, the decision-record and contract hunks are verified by diff read-through confirming each changed hunk is prose inside the named section, with no cross-reference broken.
- The size-bar amendment note contains an explicit statement that no mechanism changes, naming the over-bar-advisory behaviour and `ss_check_bar`'s refuse-nothing contract.
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/git/scripts/tests/test-slice-series.sh` reports **0 failed** (this phase touches no executable surface, so the expectation is an unchanged pass).
- The registration-description review reached a stated conclusion for each of the two descriptions, recorded in the phase's commit message or notes — not left implicit.
- `bash .claude/scripts/tests/run-all.sh --only test-index-entries-schema.sh` passes, so any `index-entries.json` edit is schema-valid.

---

### Phase 6: Redeploy and close [IN PROGRESS]

**Goal**: Bring the deployed `.claude/**` mirror into sync with the source-store edits, reconcile
the derived `index-entries.json` line counts, and confirm the whole addition set green against the
deployed tree under the suite's ordinary (non-overridden) subject resolution.

**Tasks**:

- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree from the
      source store. This also reconciles the `index-entries.json` `line_count` Phase 5 moved, as a
      side effect of regeneration. *(completed: two runs -- the first surfaced 2 shellcheck
      SC2034 findings this task's own Phase 2/3 edits introduced, which were fixed as a further
      source-store edit and the deploy re-run per the dispatch's Deploy Ordering rule; the second
      run landed `[deploy-headless] RESULT=landed_verify_clean`, 43/43 fast-gate checks. 176 ->
      186 line_count reconciled)*
- [x] Re-run the suite **without** the `CORE_TEST_SUBJECT_MODE` override, so it resolves the
      deployed `.claude/scripts/slice-series.sh` — the one run that proves the deployed mirror,
      and not only the source store, carries all three additions.
      *(completed: 204 passed, 0 failed, unqualified)*
- [x] Confirm the deployed-versus-source drift signal is clean after the redeploy.
      *(completed: `[deploy-headless] RESULT=landed_verify_clean`)*
- [x] Record the final pass count against the 176 measured at the starting commit.
      *(completed: 204 passed, 0 failed -- 28 new cases across all three additions, at or above
      the 176 baseline, with every pre-existing case still passing)*

**Timing**: 0.5 hours

**Depends on**: 5

Redeploy is last by construction: regenerating the tree before Phase 5's records land would
leave the deployed mirror stale again, and the suite's `deploy-tree-first` resolution means
this is the first point at which an unqualified suite run tests the new code.

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase assumes `deploy-headless.sh` regenerates the whole tree and
rewrites `.claude-extensions.json` as a side effect, and that the only derived quantity needing
reconciliation is the greenness contract's `line_count`. Confirm by inspecting
`git status --short` after the deploy run and reconciling whatever actually moved, rather than
only the one file this plan predicts.

**Files to modify**:

- `__WHOLE_TREE__` - whole-tree regeneration claim: this phase invokes `deploy-headless.sh`, an implicit scope claim over the entire deployed tree that no real declared path expresses
- `.claude-extensions.json` - rewritten by `deploy-headless.sh` as a side effect of regeneration
- `agent-system/extensions/git/index-entries.json` - the greenness contract's derived `line_count`, reconciled here by the deploy run

**Verification**:

- `bash agent-system/extensions/git/scripts/tests/test-slice-series.sh` (no `CORE_TEST_SUBJECT_MODE` override, so it resolves the deployed copy) reports **0 failed** and a pass total at or above 176.
- In-dispatch obligation under `/orchestrate`: `bash .claude/scripts/verify-touched.sh agent-system/extensions/git/scripts/slice-series.sh agent-system/extensions/git/commands/slice.md agent-system/extensions/git/scripts/tests/test-slice-series.sh agent-system/extensions/git/context/contracts/slice-greenness-check.md agent-system/extensions/git/index-entries.json agent-system/extensions/git/README.md specs/decisions/slice-command-one-path-to-review.md` — the scoped touched-path check over this task's whole touched set — passes. **The complete gate set is deferred to the orchestration close** (`context/contracts/batch-gate-stage.md`'s once-per-invocation batch gate stage), not independently run as this phase's own criterion. Under a standalone, non-orchestrated run with no such close to defer to, `bash .claude/scripts/verify-deploy.sh` runs here directly instead.
- `git status --short` shows no unreconciled derived artifact left behind by the deploy run.

---

## Testing & Validation

- [x] `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/git/scripts/tests/test-slice-series.sh` reports 0 failed at the close of every phase from 1 through 5, with a pass total at or above the 176 measured at starting commit `5a62e91fdc7bd5da8224d743e60ba1572475b180`.
- [x] `bash agent-system/extensions/git/scripts/tests/test-slice-series.sh` (unqualified, deployed-copy resolution) reports 0 failed after Phase 6's redeploy. *(204 passed, 0 failed)*
- [x] **880**: a two-milestone commit-cut series over a fixture whose shared file defeats every path partition builds two slices, each tree equal to the named commit's tree less the not-landing set (verified by tree object id); a branch merged before the cut is an ancestor of the slice; a cut carrying another milestone's unfinished work names it before approval; an off-history commit and an out-of-order commit are each refused by their own name and code; merging the landed result back leaves `specs/**` intact; every existing path-grain case passes unchanged.
- [x] **866**: a pushed slice missing one declared deletion is repaired with its request still open and its head replaced; a path moved between slices, a `depends_on` change, and a target change each still refuse 29; exits 29 and 33 are unchanged for existing callers; the CI tracker reports the pre-repair verdict as stale; the supersession records both commits, the paths added, and the reason; the suite asserts no-forge-write and no-bare-force statically.
- [x] **655**: a declared generated path is excluded from the slice's line count and still listed (files unchanged, lines reduced); a series declaring nothing prints an explicit `none declared` disclosure; nothing is committed differently; the declaration is inert and silent in a repository that ignores `specs/`.
- [x] No literal branch or remote name appears in any deliverable this task writes. *(verified: zero hits for the test fixture's own branch/remote names in any of the four edited deliverable files)*
- [x] The amendment note is present in `specs/decisions/slice-command-one-path-to-review.md`, covering all three additions, with the size-bar note carrying its explicit no-mechanism-change paragraph.

## Artifacts & Outputs

- `agent-system/extensions/git/scripts/slice-series.sh` - three additive mechanisms: the `cut_commit` build mode with its own tree primitive and refusals, the locked-slice narrow allowance with its supersession record, and the generated-path bar exclusion with its real disclosure line.
- `agent-system/extensions/git/commands/slice.md` - the commit-cut drafting branch, the unfinished-milestone approval disclosure, and the 866 repair flow.
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - roughly 24 new cases across all three additions, including the two-milestone shared-file fixture and the new static assertions.
- `agent-system/extensions/git/context/contracts/slice-greenness-check.md` - the commit-cut addendum.
- `agent-system/extensions/git/index-entries.json` - reconciled derived `line_count` (and `summary`, if the review concludes it needs it).
- `agent-system/extensions/git/README.md` - the greenness contract's registration row, if the review concludes it needs updating.
- `specs/decisions/slice-command-one-path-to-review.md` - four dated amendment notes.
- `specs/880_slice_cut_at_milestone_completion_commit/summaries/01_*-summary.md` - completion summary.

## Rollback/Contingency

Every phase lands as one or more green per-sub-step commits scoped to this task's declared
`file_scope`, so reverting is `git revert` of the phase's own commits — no working-tree
destruction is needed and none is planned.

If a phase must be abandoned mid-way with uncommitted edits in the tree, take a durable,
non-reverting checkpoint first with
`bash .claude/scripts/git-snapshot.sh 880 --no-revert`, which preserves the work without
touching the working tree. Only a genuine rollback — deliberately discarding uncommitted work to
return to a known-good state — uses the default reverting form; see
`context/contracts/recovery.md`'s rollback rung for the exact invocation shape, including its
out-of-scope override flag, and run it only when the intent really is to discard.

Three partial-completion fallbacks, in order of preference:

1. **Phase 1 lands, Phases 2-6 do not.** 655 and 866 are independently useful and independently
   complete; the task is marked `[PARTIAL]` with 880 outstanding. Nothing built in Phase 1
   depends on 880 existing.
2. **Phases 1-3 land, Phases 4-6 do not.** The mechanism is built and tested but not reachable
   through `commands/slice.md`; the task is `[PARTIAL]`. The script is additively safe in this
   state — a document that declares no `cut_commit` behaves exactly as before.
3. **Phases 1-5 land, Phase 6 does not.** The source store is correct and the deployed mirror is
   stale, which is the ordinary pre-redeploy condition this repository already tolerates; the
   next `deploy-headless.sh` run from any source reconciles it. Note explicitly in the summary
   that the deployed mirror is behind, so the stale-mirror suite failure mode is not mistaken
   for a code defect.

Because every addition is strictly additive and gated on a field or declaration no existing
document carries, an abandoned intermediate state never breaks an existing path-grain series.
