# Research Report: Task #880

**Task**: 880 - Three additions to slice-series.sh: cut at a completion commit, re-cut a pushed slice in place, exclude declared generated paths from the bar
**Started**: 2026-12-18T09:00:00Z
**Completed**: 2026-12-18T10:30:00Z
**Effort**: large (three additive mechanisms, one script + one command file + one test suite + one decision-record amendment)
**Dependencies**: None
**Sources/Inputs**:
- Codebase: `agent-system/extensions/git/scripts/slice-series.sh`, `commands/slice.md`, `context/contracts/slice-greenness-check.md`, `context/contracts/slice-ci-tracker.md`
- `specs/decisions/slice-command-one-path-to-review.md` (the record this task amends)
- `specs/state.json`, `specs/TODO.md` (task 880's own description and MEASURED FACTS)
- `specs/archive/866_repair_a_pushed_slice_without_closing_its_request/`, `specs/archive/655_branch_aware_orchestration_and_squash_landing/` (both archived, empty of artifacts — candidacy only)
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The repository already has one working slice mechanism (`slice-series.sh`): a **path-grain**
  model where each slice declares `paths` globs, every path in the `target..work_ref` diff must
  be assigned to exactly one slice (or `not_landing`), and a slice's tree is built by **overlay**
  (read-tree a base, then apply only that slice's own diff entries). `commands/slice.md` already
  derives each slice's `paths` from the union of a roadmap milestone's member tasks' `file_scope`
  (amended by a prior task, 710, cited in the decision record). This is the mechanism the fixture
  described in task 880 defeats: when two milestones' member tasks both touch one shared file,
  no partition of that file between two `paths` globs is possible, and the live model's own
  exhaustiveness check (23/24/25) has no escape for it.
- Addition 880 ("commit-cut") is best built as a **second, per-slice build mode**, selected by a
  new slice-level field naming a commit (the milestone's own completion commit on the work ref's
  first-parent history) in place of `paths`. Its tree is not an overlay of selected diff entries
  onto a base — it is **that commit's own tree, with the standing/declared `not_landing` set
  removed**, which is exactly what the task description states ("each tree equal to the named
  commit's tree less the not-landing set"). This sidesteps the shared-file problem entirely,
  because a commit-cut slice does not partition the diff by path at all — it inherits whatever
  the named commit already contains, the same way a later milestone's completion commit already
  contains an earlier one's work by git ancestry.
- The existing schema already has the two fields a chain of commit-cut slices needs:
  `base_commit` and `base_slice` (recorded today for the overlay model's own stacking). The
  `slice-greenness-check.md` contract already memoizes per distinct commit and diffs a dependent
  slice against its own base's capture rather than the series target — exactly the comparison a
  chain of milestone-completion-commit slices needs, and nothing in that contract requires an
  overlay-built tree, so it should need no change for this addition.
- Additions 866 (re-cut in place) and 655 (declared generated paths) are both archived
  candidacy records with **no artifacts of their own** (both directories are empty except a
  stray `.return-meta.json` for 655). Everything knowable about their intended shape comes from
  task 880's own description text and the decision record's existing design. Both land as
  narrow, mechanically scoped additions to the already-built machinery (D9's lock check for 866;
  the already-reserved `not_landing_generated=` disclosure line at
  `scripts/slice-series.sh:789` for 655) rather than new subsystems.
- The MEASURED FACTS block in the dispatch (543/1,296-path figures, and four first-parent cuts
  of 130/950/262/224 files) is itself marked `[CARRIED-UNVERIFIED: task 880]` in the source
  record and cites an external repository (`sapience-app`) this research could not reach to
  re-derive. It is carried here on the same footing — see Appendix.

## Context & Scope

Task 880 is `task_type: meta`, status `[RESEARCHING]`, with no declared dependencies. Its edit
targets are all under `agent-system/extensions/git/` (the source store, resolved via
`.claude-extensions.json`'s `.extensions.git.source_dir`) plus one decision record under
`specs/decisions/`. The task's own description names three additive mechanisms and marks two of
the three (866, 655) as references to separately-numbered, now-archived candidacy records that
carry no built code and no surviving artifacts — this research treats their description text in
the dispatch as the sole available specification for them.

Scope of this research: read the live `slice-series.sh` implementation closely enough to state,
concretely, where and how a commit-cut build mode, a re-cut-in-place repair, and a
generated-paths bar exclusion would attach to the existing check/build pipeline, refusal-code
table, and series-document schema — without writing any code (this is a research dispatch, not
an implementation one). Out of scope: measuring or reproducing the `sapience-app` figures cited
in MEASURED FACTS (that repository is not part of this working tree and was not fetched).

## Findings

### Codebase Patterns

**The live script is one big pipeline, not several independent subsystems.** `ss_cmd_check`
(`scripts/slice-series.sh:775`) runs, in order: `ss_resolve_commits` -> `ss_check_ancestor` ->
`ss_check_no_unclaimed_deletions` -> `ss_check_assignment_and_globs` ->
`ss_check_locked_slice_paths` -> `ss_check_depends_on`, then prints counts and
`ss_check_bar`. `ss_cmd_build` (line 1078) routes through the identical validation entry point
before building, per the script's own header ("Refuses whatever `check` refuses by routing
through the same validation entry point"). Any new mode has to either pass through this same
gate unchanged for its own data, or be given a parallel gate the existing one explicitly skips
for commit-cut slices — the cleanest reading of the task text ("every existing path-grain case
passes unchanged") is the latter: existing checks keep operating on `paths`-bearing slices
exactly as today, and a slice carrying the new field takes a different, additive branch.

**The one-diff-at-a-time assumption.** `ss_check_assignment_and_globs` and
`ss_check_no_unclaimed_deletions` both compute **one** `git diff --name-only
"$SS_TARGET_COMMIT" "$SS_WORK_COMMIT"` for the whole document and require every path in it to be
claimed by exactly one slice's `paths` (or `not_landing`). This is the check a shared file
defeats: if milestone A's `file_scope` and milestone B's `file_scope` both include the same
path, the milestone-derivation drafter in `commands/slice.md` (`milestone_maturity_member_file_scope`,
cited around line 525) would need to put that path's glob in two slices' `paths`, which is
exactly `path_in_two_slices` (exit 24) — there is no accepted third option in the current model.
Commit-cut has to avoid participating in this per-path partition at all for the shared file to
stop being a problem.

**The overlay primitive (`ss_overlay_slice_tree`, line 850) is base-plus-diff-entries, not
"the commit's own tree".** It `read-tree`s a *base treeish*, then per path either
`update-index --cacheinfo` (add/replace from the work ref's blob) or `--force-remove` (delete),
driven entirely by `ss_slice_diff_entries`'s pathspec-filtered diff. There is no existing code
path that simply reads a commit's whole tree and subtracts `not_landing` globs from it — building
that is squarely the new work addition 880 requires. It is a strictly simpler primitive than the
existing overlay (no per-path add/remove loop at all): `git read-tree <named-commit>` into the
private index, then `git update-index --force-remove` for every tracked path matching a
`not_landing` glob (slice's own `not_landing`, plus `SS_STANDING_NOT_LANDING`, i.e. `specs/**`),
then `write-tree`.

**Chained bases are already a first-class schema concept.** Each slice already records
`base_commit` and `base_slice` (the id of the slice its tree was overlaid onto, empty when that
was the target) — this is exactly what a second, third, ... commit-cut slice in the same series
needs: slice 2's "base" is slice 1's own built commit, not the series target. `ss_resolve_unmerged_base`
(line 1004) already resolves a multi-dependency base among unmerged siblings via
`git merge-base --is-ancestor`, which is also the right primitive for validating "a cut carrying
another milestone's unfinished work names it before approval" — i.e., checking the named commit
against the milestones its own member tasks have (not) completed.

**`slice-greenness-check.md`'s memoization already assumes a chain, not a flat set.** Its "Why A
Single Global Baseline Is Wrong" section states the exact shape a commit-cut chain produces: "a
dependency chain produces (`sliceB` depends on `sliceA`, so `sliceB`'s tree is `sliceA`'s commit
plus `sliceB`'s own paths overlaid)". A commit-cut slice's tree is not built by "`sliceA`'s
commit plus `sliceB`'s own paths overlaid" in the overlay sense, but it IS "sliceA's commit,
extended" in exactly the ancestry sense this contract's memoization-by-distinct-commit and
diff-against-own-base model already handles generically (it memoizes by **commit sha**, not by
how the commit was built). This suggests the greenness contract needs no change for addition 880
— only `slice-series.sh`'s own build path does.

**D9 (`ss_check_locked_slice_paths`, line 612) is the attachment point for addition 866.** It
already distinguishes `proposed` (freely re-divisible) from `pushed`/`open`/`merged` (locked):
today a locked slice's `paths`/`old_path_claims` are immutable and a `pushed`/`open` slice's id
cannot be dropped at all (only `exit 29`, `locked_slice_paths`). Task 880's 866 addition ("a
pushed slice missing one declared deletion is repaired... Refused when it would move a path
between slices, change dependencies or retarget") reads as a **narrow, explicit exception** to
this same lock: allow a `pushed`/`open` slice's `paths` to gain one additional `old_path_claims`-
or `paths`-shaped deletion entry, but refuse (reusing exit 29, per the task's "Exits 29 and 33
are unchanged for existing callers") any redeclaration that moves a path to a *different* slice,
touches `depends_on`, or changes `base_commit`/target. This is consistent with the file's own
present documentation style (a same-numbered exit code carrying an additional named condition,
as exit 28 already does for the bar).

**`exit 33` (`abandon_open_request`) is the other half of 866's "already grantable" force-push
claim.** `ss_cmd_abandon`'s pass-1 reconciliation (cited at the script header, D9) performs the
only two read-only forge calls the whole script makes (`gh pr view` / `glab mr view`), confined
to `ss_forge_request_reconciled`. The task text's claim that `--force-with-lease` is "already
grantable: no /please work is owed" matches `rules/pr-prohibition.md`'s existing scoped
exception for `/please <push request>` (`guard-git-push.sh`) — a force push under an explicit
user-typed grant is not a new consent surface, only a new call site for the existing one, and the
push itself still happens in the user-invoked command file (`commands/slice.md`), never in the
script, which is the standing invariant (D9's header: "Grepping this file for any of the
forbidden WRITE-shaped invocations... returns nothing").

**Addition 655's attachment point is already reserved, unused.** `ss_cmd_check` prints a fixed,
always-identical line today: `not_landing_generated=none declared; every path counts toward the
bar` (line 789) — a placeholder with no backing field. `ss_check_bar` (line 733) computes `files`/
`lines` per slice via `git diff --numstat` over the slice's own `paths` pathspecs with no
generated-path exclusion logic at all. The task's instruction ("declared generated paths
collapse in review and leave the slice line count, through the existing `not_landing_generated`
place") is a direct, mechanical fit: add a document- or slice-level `generated` (or similarly
named) glob list, exclude matching paths from `ss_check_bar`'s `numstat` pathspec set (or from
its line-sum only, per the task's "leave the slice line count" wording — files may still be
listed), and replace the fixed placeholder line with a real disclosure
(`not_landing_generated=<n> paths excluded` or `none declared`, mirroring
`ss_print_standing_line`'s "zeros shown as zeros" convention). The decision record's own
amendment history already names this consumer: "The declaration of generated paths is owned by
`branch_aware_orchestration_and_squash_landing` (655); until it exists every path counts and
prompt 2 says so" (`slice-command-one-path-to-review.md`, "What is counted").

**No literal branch name anywhere.** All three additions' design surfaces (commit resolution,
`not_landing`, the bar) are already repo-agnostic in the live script — no branch or remote
literal appears in `slice-series.sh` today, consistent with the task's own "No literal branch
name in any deliverable" requirement for addition 866.

### External Resources

Not applicable — this is a closed, in-repository mechanism with no external library or API
surface; no web research was performed.

### Generated/Derived Companion Surfaces

- `scripts/tests/test-slice-series.sh` (3,208 lines) is a fixture-driven regression suite, not a
  generator output, but it is the one surface every one of the three additions' "DONE WHEN" bar
  explicitly names ("All three additions pass their cases in `test-slice-series.sh`") — any
  implementing plan must add new fixture cases there, following the suite's own declared
  per-phase convention (its header comment enumerates "Phase 1" / "Phase 2" / "Phase 3" and later
  additions as they land) rather than inserting ad hoc cases.
- `context/contracts/slice-greenness-check.md` and `context/contracts/slice-ci-tracker.md` are
  hand-authored contract documents, not generated — the task's EDIT TARGETS list only the
  greenness-check contract, and per the Findings above it plausibly needs no edit at all for
  addition 880 (its memoization model already generalizes); it was likely listed defensively.
  Confirm this at planning time by checking whether a commit-cut slice's `base_commit`/`commit`
  pair is already sufficient input to `slice-greenness.sh`'s own commit-discovery logic, rather
  than assuming a contract edit is required.
- `manifest.json` and `suite-classification.data` (the git extension's own installed-file
  manifest and test-classification data) are not named in this task's EDIT TARGETS and should
  stay untouched unless a new script file is added — none of the three additions, as described,
  adds a new script; all three extend `slice-series.sh` in place.
- None identified beyond the above.

## Recommendations

- **Model addition 880 as a per-slice alternate build mode selected by a new field**, e.g. a
  slice-level `cut_commit` (naming the milestone's completion commit) used in place of `paths`
  when present. Keep `paths`-bearing slices on the existing overlay/assignment pipeline entirely
  unchanged, satisfying "every existing path-grain case passes unchanged" by construction (a new
  field a slice doesn't declare changes nothing about how that slice is checked or built today).
- **Give commit-cut slices their own tree primitive**: `git read-tree <cut_commit>` into the
  private index, then `update-index --force-remove` for every path matching the slice's own
  `not_landing` entries plus `SS_STANDING_NOT_LANDING`, then `write-tree` — a strict subset of
  `ss_overlay_slice_tree`'s existing operations (no per-path add/replace branch is needed, since
  the whole tree already comes from one read-tree). This is the literal reading of "each tree
  equal to the named commit's tree less the not-landing set."
- **Reuse `base_commit`/`base_slice` for chaining**, and validate ancestry with the same
  `git merge-base --is-ancestor` primitive `ss_check_ancestor` and `ss_resolve_unmerged_base`
  already use, for all four stated acceptance cases: (a) target an ancestor of `cut_commit`
  (new refusal code if not — "an off-history or out-of-order commit is refused by name"); (b)
  each successive commit-cut slice's named commit an ancestor-or-equal of the next, in series
  order ("out-of-order ... refused by name"); (c) a branch merged before the cut is trivially an
  ancestor once (a) and (b) hold, needing no separate check beyond stating it; (d) cross-reference
  the milestone each `cut_commit` nominally closes against `roadmap_milestones` member-task
  status, surfacing (never silently dropping) any member whose task is not yet terminal — "names
  it before approval" reads as a `check`-time disclosure line, parallel to
  `ss_print_degraded_notes`/`ss_print_standing_line`, not a hard refusal.
- **Give each new exit code its own number**, following the script's own convention (one named
  reason per number) rather than overloading an existing one — except where the task text
  explicitly says an existing code is reused (866's "Exits 29 and 33 are unchanged for existing
  callers" means 866 extends 29's and 33's *conditions*, not that 880 should reuse them for an
  unrelated refusal).
- **For 866, extend `ss_check_locked_slice_paths` with a narrowly-scoped allowance**: a
  `pushed`/`open` slice may gain exactly one additional deletion-shaped `old_path_claims`/`paths`
  entry without tripping exit 29, while any other field change on a locked slice (a different
  slice's claim of the same path, `depends_on`, `base_commit`/target) still refuses with 29
  exactly as today. Keep the push itself in `commands/slice.md` under the existing `/please`
  grant path; do not add any push/forge call to the script.
- **For 655, add the exclusion at the numstat layer of `ss_check_bar`**, keyed off a document- or
  slice-level declared generated-paths list, and replace the fixed placeholder at line 789 with a
  real count-bearing disclosure line, following `ss_print_standing_line`'s "zeros shown as zeros"
  convention so a series with no generated-path declaration still prints an explicit `none
  declared`, not a blank line.
- **Treat 866 and 655 as the lower-risk, smaller two of the three** when sequencing an
  implementation plan: both attach to already-built, well-isolated functions (`ss_check_locked_slice_paths`,
  `ss_check_bar`) with a single clear exit code or print-line to extend. Addition 880 is the
  larger piece of new design (a second tree-build primitive, new ancestry/order refusals, and a
  milestone-maturity cross-check) and is also the one the task's own HELD status gates on ("the
  re-cut (866) is a measured defect and the first to admit if slicing resumes") — confirm with
  the operator at plan time whether 866 should be sequenced and landed independently of 880/655
  rather than in one combined phase, since the task's own description frames 866 as the most
  urgent of the three but 880 as the headline addition this task is named for.

## Decisions

- Scoped this research to the live `agent-system/extensions/git/` source store (resolved via
  `.claude-extensions.json`), not the deployed `.claude/` mirror, per
  `rules/source-store-deploy-boundary.md`.
- Did not attempt to fetch or inspect the external `sapience-app` repository cited in MEASURED
  FACTS; its figures are carried here exactly as marked in the source record (see Appendix),
  since this repository has no access path to that repository's live state.
- Treated archived tasks 866 and 655 as candidacy text only (their task directories hold no
  report, plan, or description artifact of their own — only task 880's own dispatch text
  describes them), rather than attempting to reconstruct a fuller specification for either from
  commit history: `git log --all --grep` hits for "task 866"/"task 655" all belong to earlier,
  unrelated tasks that reused those same numbers before a vault operation renumbered the task
  store — none is evidence about the current archived candidacy records.
- Did not propose exact new exit-code numbers (e.g. for an off-history/out-of-order `cut_commit`
  refusal) — the script's own convention assigns the next free number at the point a change is
  actually authored against the live file, and guessing one now risks colliding with unrelated
  concurrent work on the same file.

## Risks & Mitigations

- **Risk**: a commit-cut slice's `cut_commit` could be declared out of order relative to another
  commit-cut slice's `cut_commit` in the same series (e.g. slice B's named commit is an ancestor
  of slice A's, not a descendant), silently producing a build whose "stack" order does not match
  git ancestry. **Mitigation**: validate pairwise ancestry across all commit-cut slices in a
  series at `check` time (not just target-to-first-commit), refusing by name per the task's own
  "an off-history or out-of-order commit is refused by name."
- **Risk**: mixing `paths`-bearing and `cut_commit`-bearing slices in one series could let a path
  be claimed by both a path-grain slice's glob and silently included in a later commit-cut
  slice's full-tree snapshot (since a commit-cut slice's tree is not filtered by any per-path
  assignment check). **Mitigation**: at minimum, document this interaction explicitly in the
  series schema comment and decide at plan time whether the exhaustiveness check should be
  extended to detect a path claimed by a path-grain slice that the commit-cut slice's own
  `cut_commit` tree also differs on from its base — this research did not reach a design
  recommendation here because the task's own fixture is a pure two-milestone, all-commit-cut
  case, and a plan should state explicitly whether mixed series are in scope at all.
- **Risk**: 655's generated-path exclusion, applied carelessly, could exclude a path from the
  line *and* file count, contradicting the task's narrower wording ("leave the slice line count")
  and the decision record's own framing ("excluded from the line count and still listed").
  **Mitigation**: exclude only from the lines sum in `ss_check_bar`'s numstat parsing; keep the
  file counted (matching the decision record verbatim).
- **Risk**: addition 866's "refused when it would... retarget" could be read as forbidding any
  change to `base_commit`, which a legitimate rebuild-due re-derive already changes today when a
  parent slice merges (`ss_resolve_unmerged_base`). **Mitigation**: scope 866's new refusal to a
  *redeclaration under `defer`/re-cut while the slice is `pushed`/`open`*, not to the script's own
  existing rebuild-on-merge path, which must keep moving `base_commit` as it already does.

## Context Extension Recommendations

- **Topic**: commit-cut (per-commit, non-overlay) slice construction.
- **Gap**: `context/contracts/slice-greenness-check.md` documents the overlay-chain topology in
  detail but has no sentence addressing a slice whose tree is not built by overlay at all. Once
  addition 880 is implemented, a one-paragraph addendum there confirming (or correcting) this
  research's finding that no contract change is needed would close the gap for the next reader,
  rather than leaving it to be re-derived.
- **Recommendation**: add that confirming paragraph as part of the addition-880 implementation
  plan's own verification step, not as a separate task.

## Appendix

- Search queries used: `grep -n "not_landing_generated\|force-with-lease\|milestone\|completion_commit\|first-parent\|commit-cut\|not_landing\b"` and similar targeted greps over `scripts/slice-series.sh`, `commands/slice.md`, and both contract files; `git log --oneline --all --grep="task 866"` / `--grep="task 655"`; `git log --oneline --all -- agent-system/extensions/git/scripts/slice-series.sh`.
- `jq '.extensions.git.source_dir'` on `.claude-extensions.json` resolved the source store to `agent-system/extensions/git` (commit `465659c3bee4fecc8af4c0ea630f0c3467aa452d` at load time).
- MEASURED FACTS carried verbatim from the dispatch, already marked `[CARRIED-UNVERIFIED: task 880]` at its source and not independently re-derived here (no access to the `sapience-app` repository from this working tree): "A dependency-closed slice of 543 paths still failed the staleness gate, and closing it further led towards the whole 1,296-path difference. The same difference cut at four first-parent commits gave four stacked requests of 130, 950, 262 and 224 files with no merge conflict."
- `specs/archive/866_repair_a_pushed_slice_without_closing_its_request/` contains no files at all (directory absent from a `find -type f` listing against the live tree); `specs/archive/655_branch_aware_orchestration_and_squash_landing/` contains only `.return-meta.json`, itself the record of a different (654/655-numbered) meta-task-creation event, not a description of the generated-paths mechanism — consistent with both being candidacy-only, never-implemented records.
