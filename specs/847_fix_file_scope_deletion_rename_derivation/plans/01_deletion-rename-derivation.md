# Implementation Plan: Capture deletions and rename pairs when a milestone's member file_scope is derived and validated

- **Task**: 847 - Capture deletions and rename pairs when a milestone's member file_scope is derived and validated
- **Status**: [COMPLETED]
- **Effort**: 5.25 hours
- **Dependencies**: None
- **Research Inputs**: specs/847_fix_file_scope_deletion_rename_derivation/reports/01_deletion-rename-derivation.md
- **Artifacts**: plans/01_deletion-rename-derivation.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting Commit**: eb462f1ec

## Overview

A milestone's slice territory is derived as the deduplicated union of its member tasks' recorded
`file_scope`, and that declaration is never reconciled against the difference it will later be cut
over. The fix lands on two independent, narrow seams: the derivation resolves a declared path
through the live rename map so a stale pre-rename declaration emits its current location, and a
new status-aware refusal in `slice-series.sh` makes an unclaimed deletion (or the old half of a
rename) a named refusal instead of a silently-excluded path that leaves a red slice passing
`check` cleanly. Done when both seams are in place with regression coverage, `commands/slice.md`'s
STEP 4 contract no longer pre-empts the new refusal, and the deployed tree is regenerated.

### Research Integration

The research report pinned the actual root cause of the K4 sighting to `commands/slice.md` STEP 4,
not to `slice-series.sh`: STEP 4's "the diff is a defect detector" fold pre-absorbs every diff path
unclaimed by a slice into the candidate document's `not_landing` array *before* `check` runs, and
STEP 4's own prose says so explicitly ("`23 path_unassigned` is pre-empted by this step's own
defect-detector fold above ... so no path can reach `check` unassigned"). `ss_overlay_slice_tree`
then applies only the diff entries matching a slice's own globs, so the deletion never lands and
the target-side copy survives on the slice ref. Renames and already-landed paths are *already*
caught today as `25 glob_empty` — only a never-declared deletion escapes every existing refusal.
The report's recommendation of **both** seams, the proposed exit code **36
`unclaimed_deletion_or_rename`**, and the regression recipe are adopted; one of its clauses is
narrowed, see Decision D3.

### Premise Re-Validation

Checked at plan time against live source-store state at commit `eb462f1ec`. Every claim the
dispatch's Premise Re-Validation section extracted is confirmed unchanged, with one line-citation
drift noted:

- **"a path whose change is a pure DELETION is never declared"** — confirmed mechanically.
  `ss_check_assignment_and_globs` (`slice-series.sh:354`) enumerates via
  `git diff --name-only -z` (line 356), which is status-blind: a deleted path is indistinguishable
  from a modified one in that list.
- **"`sf1-v2/kernel/test/kit/index.ts` ... the file survived from origin/main on the slice ref"** —
  the mechanism is confirmed in this repository's own code (`ss_overlay_slice_tree`,
  `slice-series.sh:648`, overlays only `ss_slice_diff_entries`' per-slice glob subset). The
  consumer-repository sighting itself is NOT re-verified here and is not relied on as a fact: it
  is evidence of the mechanism, and Phase 4 re-checks it against the redeployed copy.
- **"`check` catches only the second and third of these, and only as `glob_empty`"** — confirmed.
  A declared path matching zero diff paths refuses `25 glob_empty` for a slice-kind glob
  (`slice-series.sh:419-431`); a zero-hit `not_landing` glob degrades to a reported no-op.
- **"a territory containing a deletion that the candidate does not declare"** (the regression-test
  requirement) — confirmed as genuinely uncovered: `make_repo` (`test-slice-series.sh:89-99`) only
  ever *adds* files between the target and work branches, so no existing fixture produces a
  deletion or rename at all.
- **Line-citation drift (immaterial)**: the report cites `ss_check_locked_slice_paths` at
  `slice-series.sh:434-480`; it is actually at line 450. No other cited range drifted. Nothing in
  this plan depends on that range.

Independently re-derived at plan time, not carried from the report: the script's exit-code table
runs `10`-`11` and `20`-`35` contiguously (`slice-series.sh:160-200`), so **36 is in fact the next
free code**; and `--find-renames` appears nowhere in `slice-series.sh` today.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context, and `roadmap_flag` is not
set — no roadmap phases are added and no roadmap consultation was performed.

### Prior Ruling: Extended, Not Contradicted

The completed record *A goal-grain entry point for /slice, with the member file_scope union ruled
on* settled that a milestone's territory is the union of its members' declarations. That ruling
stands verbatim: the union operation, its deduplication, and its MERGE-never-order semantics for
goal-level overlap are all unchanged by this plan. What is refined is strictly narrower — what each
declared entry *resolves to* against the live target/work_ref difference. The refinement arrives as
two **optional** trailing arguments, so a caller that omits them gets today's output byte for byte;
the ruling's own behavior is therefore still reachable, not replaced. The derivation deliberately
does NOT inject an undeclared deletion into the union (Decision D4), because attributing an
undeclared path to a member would be the thing the ruling forbids.

## Goals & Non-Goals

**Goals**:
- A declared member path that has since been renamed resolves to its post-rename location in the
  derived union, with no operator edit.
- A deletion, or the old half of a rename, inside a slice series' difference that no slice's own
  `paths` glob claims is a named refusal from `slice-series.sh check`/`build`, not a silent pass.
- `commands/slice.md`'s STEP 4 stops pre-empting that refusal, and its documented reachable-code
  set, its remedy prose, and the static test pinning both are updated in step with the new code.
- Regression coverage reproducing the K4 case: a territory containing an undeclared deletion must
  not pass silently.
- The deployed `.claude/**` tree is regenerated and the three sightings are re-checked against it.

**Non-Goals**:
- Repairing the nine ready milestones' existing stale declarations in the consumer repository
  (its own separate task there).
- Dispositioning the 962 unassigned difference paths in the consumer repository (likewise).
- Changing what is recorded as `file_scope` at task-creation time — the authoring seam is
  explicitly rejected, see Decision D5.
- Any general tightening of `not_landing` or standing-exclusion semantics for ordinary
  modified/added paths.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| `commands/slice.md` is not in this task's recorded `file_scope`, yet the fix is incomplete without it | H | H (certain) | Phase 3 declares it in `Files to modify`, which is how `plan-file-scope-harvest.sh` extends the task's `file_scope`. No sibling in this cycle's territory payload names any `extensions/git/**` path, so the extension introduces no admission overlap. |
| A new exit code silently desynchronizes `slice-series.sh`'s table, `slice.md`'s reachability prose, and the static test that pins them | H | M | Phase 2 owns the table; Phase 3 owns the prose and the static assertion, and depends on Phase 2 so the two never land apart. Phase 3's own task list makes the prose edit and the assertion edit one change. |
| Placing the new check before `ss_check_assignment_and_globs` changes which code an existing fixture sees | M | L | No existing fixture produces a `D` or `R` status at all (see Phase 2's Scope Hypothesis); confirmed by grep and the suite run before relying on it. |
| Refusing on a deleted `specs/**` path would make `check` refuse after any routine task archival | H | H if unmitigated | Decision D3 exempts the standing `specs/**` exclusion from the new check, and Phase 2 adds a fixture pinning that exemption. |
| `git diff --find-renames` similarity detection is heuristic: a renamed-and-heavily-edited file shows as delete+add | L | M | Graceful degrade, not a silent miss: the derivation substitutes nothing (identical to today, no regression) and the new validation independently catches the `D` side. Stated in the lib's own header comment by Phase 1. |
| The derivation's git call runs in the caller's CWD, since the lib takes no repo directory | M | M | Phase 1 guards it: a failed `git rev-parse --git-dir`, an unresolvable commit argument, or a non-zero diff invocation each skip substitution silently, preserving the file's existing degrade-to-empty-never-abort contract. Pinned by a negative test case. |
| Phase 4's `__WHOLE_TREE__` claim collides with concurrent sibling 853, which also declares it | L | M | Correct and intended: `orchestrate-batch-admit.sh`'s `whole_tree_claim` dimension serializes the two redeploys rather than interleaving them. No action needed beyond declaring the sentinel honestly. |
| One extra `git diff --find-renames --name-status` per `check`/`build` invocation | L | L (certain) | Accepted: `check`/`build` already run a `--name-only` diff, a `merge-base --is-ancestor`, and a per-slice `--name-status` diff; one more plumbing call does not change the profile. |

## Decisions

- **D1 — The correction belongs at BOTH the derivation and the validation seam, not one alone.**
  Derivation (rename-following) is necessary and sufficient for the A1/SS1 rename sighting but
  structurally cannot address the K4 sighting: there is no declared entry to reconcile for a
  never-declared deletion. Validation (a status-aware refusal) is necessary and sufficient for the
  K4 sighting, and is the seam the dispatch itself identifies as the one that would have CAUGHT
  that failure. Derivation is the seam that PREVENTS a stale declaration; both are warranted, which
  is why both are planned.

- **D2 — The new check runs BEFORE `ss_check_assignment_and_globs`, not after.** The research
  recommended calling it immediately after. This plan deliberately places it before, and states
  why: once Phase 3 stops STEP 4 from pre-folding `D`/`R` paths into `not_landing`, an unclaimed
  deletion reaching a check-after ordering would be refused by the generic `23 path_unassigned`
  first — losing the status information that is the whole point of the new code, and inverting
  `test-slice-series.sh`'s dead-trigger guard, which asserts `23` is NOT reachable on the
  fresh-draft branch. Running the specific check first keeps `23` unreachable for a `D`/`R` path
  (it is caught as `36`) while leaving it unreachable for an ordinary modified path (still folded
  into `not_landing`), so the guard's existing assertion survives intact and the more informative
  code wins. The new check is self-contained — its own diff invocation, its own refusal — so the
  reordering touches nothing `ss_check_assignment_and_globs` computes.

- **D3 — The standing `specs/**` exclusion IS exempt from the new check; a document-declared
  `not_landing` glob is NOT.** This narrows the research's literal wording ("regardless of whether
  it is also matched by a `not_landing` glob or the standing `specs/**` exclusion") on the standing
  half only. Grounds: `specs/**` is categorically never reviewable content, and deletions and
  renames under it are routine and intended — a task directory moving to `specs/archive/` on every
  `/todo` run is exactly a rename pair. Refusing on those would make `check` refuse after any
  archival, with no correct remedy available: the one sanctioned escape (declare the path in a
  slice's own `paths`, which always wins over the standing holdback) would force task artifacts
  into a reviewable slice, contradicting the standing exclusion's own stated purpose. A
  document-declared `not_landing` entry is the opposite case: it is precisely the K4 failure this
  task exists to catch, and it has a correct remedy — declare the deletion in the owning slice's
  `paths`, so it lands with the content it belongs to. The asymmetry is therefore between a
  categorical, never-reviewable tree and an ordinary per-candidate declaration, not between two
  arbitrary glob sources.

- **D4 — The derivation follows renames only; it never injects an undeclared deletion into the
  union.** A deletion nobody declared belongs to no member, so the union has no principled basis to
  attribute it to one, and doing so would contradict the prior ruling rather than extend it. The
  validation seam is what answers for an undeclared deletion.

- **D5 — The authoring seam is rejected as an independent fix.** Nothing about how `file_scope` is
  recorded at task creation needs to change: the two seams above are strictly more general, since
  they require no discipline from whoever authors a task's declaration, and they also cover a
  declaration that was correct when written and went stale afterwards — which is every sighting
  here. Per-task repair of already-stale declarations stays out of scope per the dispatch.

- **D6 — Exit code 36, `unclaimed_deletion_or_rename`.** Independently confirmed at plan time as
  the next free code: `slice-series.sh`'s own table runs `10`-`11` and `20`-`35` with no gaps
  (`slice-series.sh:160-200`). `28` is retained-but-unemitted and stays unrenumbered, as its own
  table row directs.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1, 2 |
| 3 | 4 | 3 |

Phases within the same wave can execute in parallel. Phases 1 and 2 own disjoint files
(`extensions/core/**` versus `extensions/git/**`) and share no ordering edge, so they are one wave.
Phase 3 depends on Phase 1 (it passes the new arguments Phase 1 introduces) and on Phase 2 (it
documents the exit code Phase 2 adds), and it additionally shares `test-slice-series.sh` with
Phase 2 — that shared territory is resolved by the ordering edge, not by an exclusion. Phase 4
depends on Phase 3 and therefore transitively on every other phase, which is what makes it the
final phase.

### Phase 1: Rename-Following in the Member File-Scope Derivation [COMPLETED]

**Goal**: `milestone_maturity_member_file_scope` resolves each declared path through the live
target->work_ref rename map, so a declaration authored at a path's pre-rename location emits its
current location; `goal_maturity_member_groups` inherits the behavior rather than deriving a
second rule.

**Tasks**:
- [x] Extend the signature to
      `milestone_maturity_member_file_scope <state_file> <archive_file> <milestone_id> [<target_commit> <work_ref_commit>]`.
      When both trailing arguments are non-empty, build an old-path -> new-path map from the `R###`
      lines of `git diff --find-renames --name-status <target_commit> <work_ref_commit>` and
      substitute each declared entry's path through that map before the existing `unique | sort`
      union step (`milestone-maturity-lib.sh:316-345`). *(completed: added the `_mml_resolve_renames`
      helper and restructured the function to substitute before the final `sort -u`)*
- [x] Guard every new git invocation so the function keeps its stated degrade-to-empty-never-abort
      contract: skip substitution silently when `git rev-parse --git-dir` fails, when either
      argument does not resolve under `git rev-parse --verify`, or when the diff invocation returns
      non-zero. Omitting the two arguments must reproduce today's output byte for byte. *(completed:
      verified byte-for-byte via before/after diff over Case group 9's fixtures)*
- [x] Thread the same two optional trailing arguments through
      `goal_maturity_member_groups <state_file> <archive_file> <goal_id> [<target_commit> <work_ref_commit>]`
      to its single internal call (`milestone-maturity-lib.sh:544`). *(completed)*
- [x] Extend the top-of-file doc-comment block entry for `milestone_maturity_member_file_scope`
      (`milestone-maturity-lib.sh:82-94`) with: the optional-arguments paragraph, the
      rename-substitution behavior, the explicit heuristic-degrade statement (a
      renamed-and-heavily-edited file detected as delete+add substitutes nothing, identical to
      today), and the byte-for-byte-when-omitted guarantee. Add the matching sentence to
      `goal_maturity_member_groups`'s own header entry. The file is deliberately self-documenting
      via this block, so no separate standards page is created. *(completed)*
- [x] Add a `test-milestone-maturity-lib.sh` case to Case group 9 using a real throwaway git
      repository (new to this suite — group 9's existing fixtures pass no repository at all): a
      work branch that renames a path a member declares; assert the three-argument call still emits
      the OLD path and the five-argument call emits the NEW path. *(completed: Case group 9g)*
- [x] Add the negative cases: a five-argument call with unresolvable commit arguments, and one made
      from a non-repository working directory, each emitting exactly the three-argument output.
      *(completed)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-migrate-roadmap-to-milestones.sh,test-milestone-maturity-lib.sh,test-orchestrate-conclusion-roadmap.sh,test-roadmap-generation.sh` is `suite_selection_select`'s exact output over this phase's whole declared path set, measured at plan time, and covers the single library file this phase changes plus every suite that reads it.

**Scope Hypothesis**: Case group 9's existing fixtures pass no git repository at all, so adding two
optional trailing arguments cannot change their results. Confirm at implement time by capturing the
three-argument output for a fixture milestone at HEAD before editing and diffing it against the
post-edit output, rather than inferring byte-for-byte equivalence from the signature's shape.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` - optional target/work_ref arguments, rename substitution, threading through `goal_maturity_member_groups`, header-comment extension
- `agent-system/extensions/core/scripts/tests/test-milestone-maturity-lib.sh` - rename-resolution case plus the two degrade cases

**Verification**:
- The `run-all.sh --only` command named in Tier Justification above passes with 4 of 4 suites
  green. This is phrased absolutely rather than baseline-relative because all four were measured
  green at starting commit `eb462f1ec` (`10 passed, 0 failed, 0 skipped` over the full ten-suite
  measurement set).
- The captured before/after three-argument output diff is empty.
- Gates 3, 5 and 13 — the deployed-vs-source drift gates, identified from
  `scripts/gate-registry.data` by an `input_corpus` naming both `@extensions` and `.claude` — are
  NOT asserted here. This phase commits a source-store edit with no redeploy, so they are deferred
  by name to **Phase 4**. All three were measured PASS at the starting commit; the deferral is
  owed regardless, because this phase's own commit is what turns them red.

---

### Phase 2: A Status-Aware Refusal for an Unclaimed Deletion or Rename [COMPLETED]

**Goal**: `slice-series.sh check` and `build` refuse a candidate whose target->work_ref difference
contains a deletion, or the old half of a rename, that no slice's own `paths` glob claims — so the
K4 failure becomes a refusal rather than a red pull request.

**Tasks**:
- [x] Add `ss_check_no_unclaimed_deletions`, self-contained: it runs its own
      `git diff --find-renames --name-status -z "$SS_TARGET_COMMIT" "$SS_WORK_COMMIT"`, deliberately
      NOT reusing or altering `ss_check_assignment_and_globs`'s `--name-only` enumeration
      (`slice-series.sh:356`), so that well-covered function's behavior carries no risk.
      *(completed)*
- [x] For every `D`-status path and every `R###` line's OLD path, test membership against each
      slice's own `paths` glob using the same intentional unquoted-RHS `[[ "$p" == $pat ]]` idiom at
      `slice-series.sh:384`. Factor that idiom into one small shared helper both functions call
      rather than copying it. *(completed: `_ss_path_matches_glob`)*
- [x] Exempt a path matched by `SS_STANDING_NOT_LANDING` (`specs/**`, `slice-series.sh:261`). Do
      NOT exempt a path matched only by a document-declared `not_landing` glob. See Decision D3.
      *(completed)*
- [x] Refuse `36 unclaimed_deletion_or_rename`, naming the path and its status letter in the
      message. *(completed)*
- [x] Call it from `ss_cmd_check` (`slice-series.sh:610`) and from the `build` path
      (`slice-series.sh:882`) **before** `ss_check_assignment_and_globs`, after
      `ss_check_ancestor`. See Decision D2. *(completed)*
- [x] Add the `36` row to the script's own exit-code table immediately after the `35` row
      (`slice-series.sh:199`), following that table's two-column convention exactly. *(completed)*
- [x] Add the K4 regression fixture to `test-slice-series.sh`, extending `make_repo`'s pattern
      (`test-slice-series.sh:89-99`): a target-branch file that the work branch DELETES and that no
      slice's `paths` claims; assert `check` refuses `36` naming the path. This is the case that
      must not pass silently. *(completed: measured 23->36 against the pre-fix script, not a
      silent pass -- see the not_landing-independence case below for the fixture that reproduces
      K4's own exit-0-OK symptom)*
- [x] Add the `not_landing`-independence case: the same deletion explicitly covered by a document
      `not_landing` glob still refuses `36`. *(completed: this is the fixture that reproduces K4's
      own silent-pass symptom -- measured exit 0 OK against the pre-fix script)*
- [x] Add the standing-exemption case: a deleted `specs/**` path does not refuse. *(completed)*
- [x] Add the rename case: the work branch renames a path whose OLD location no slice claims and
      whose NEW location one slice does; assert `36` names the old path. *(completed)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-slice-gate-forecast.sh,test-slice-greenness.sh,test-slice-series.sh,test-suite-selection-dual-copy.sh` is `suite_selection_select`'s exact output over this phase's whole declared path set, measured at plan time, and covers the changed script plus the two sibling slice tools that read its exit-code contract.

**Scope Hypothesis**: no existing `test-slice-series.sh` fixture produces a deletion or a rename
between the target and work branches — `make_repo` only ever adds files — so inserting the new
check ahead of `ss_check_assignment_and_globs` changes no existing assertion's expected refusal
code. Confirm at implement time by grepping the suite for `git rm`, `git mv` and `--find-renames`
and by the suite run itself, before relying on it.

**Files to modify**:
- `agent-system/extensions/git/scripts/slice-series.sh` - new `ss_check_no_unclaimed_deletions`, the shared glob-match helper, the two call sites, and the `36` exit-code table row
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - the K4 deletion regression case plus the `not_landing`-independence, standing-exemption, and rename cases

**Verification**:
- The `run-all.sh --only` command named in Tier Justification above passes with 4 of 4 suites
  green. Absolute phrasing is correct here: all four were measured green at starting commit
  `eb462f1ec`.
- Each new case is demonstrated to fail before the check lands and pass after, rather than only
  passing at the end — the K4 case specifically must be seen to exit 0 with `OK` against the
  unmodified script, which is what reproduces the silent pass.
- Gates 3, 5 and 13 are deferred by name to **Phase 4** for the same reason stated in Phase 1.

---

### Phase 3: Reconcile commands/slice.md's STEP 4 Contract with Both Seams [COMPLETED]

**Goal**: STEP 4 passes the resolved commits into the derivation, stops pre-empting the new
refusal by folding `D`/`R` paths into `not_landing`, and documents `36` in its reachable-code set
and remedy prose — with the static test that pins that prose updated in the same change.

**Tasks**:
- [x] STEP 4's milestone-grain bullet (`commands/slice.md:452-459`): pass STEP 2's already-resolved
      target and work_ref commits as the new fourth and fifth arguments to
      `milestone_maturity_member_file_scope`. *(completed)*
- [x] STEP 4's goal-grain bullet (`commands/slice.md:464-479`): pass the same two arguments to
      `goal_maturity_member_groups`. *(completed)*
- [x] STEP 4's defect-detector fold (`commands/slice.md:491-500`): restrict the fold to paths whose
      status is neither `D` nor `R`. A `D`-status path, and the old half of an `R###` pair, are left
      genuinely unclaimed so the new check fires instead of being pre-empted. Leave the `specs/**`
      sentence unchanged — the standing holdback still applies, and Decision D3 keeps it exempt
      from the new check too. *(completed)*
- [x] STEP 4's reachable-refusal-set sentence (`commands/slice.md:518-520`): add
      `36 unclaimed_deletion_or_rename` to the set. Keep `23 path_unassigned` out of that sentence —
      Decision D2's ordering means `23` stays unreachable on this branch. *(completed)*
- [x] Rewrite the `23 path_unassigned` pre-emption bullet (`commands/slice.md:522-524`) to state the
      narrowed fold accurately: a modified or added path matched by no slice is still folded into
      `not_landing` before `check` runs, while a `D`/`R` path no longer is. *(completed)*
- [x] Extend the "Both reachable codes" paragraph (`commands/slice.md:529-537`) to three codes,
      giving `36` its own remedy sentence parallel to `24`'s and `25`'s: the remedy is to declare the
      deletion in the owning slice's own `paths` so it lands with the content it belongs to, never a
      `not_landing` entry. *(completed)*
- [x] Add `36` to the `check`-refusal bullet list at `commands/slice.md:511-517`. *(completed)*
- [x] Extend the dead-trigger guard in `test-slice-series.sh` (the assertion over the
      `reachable refusal set here is exactly` window, around line 1943) to also require
      `unclaimed_deletion_or_rename` within that window, so the new code is pinned exactly as
      `path_in_two_slices` and `glob_empty` already are, and the `path_unassigned`-absence assertion
      is preserved unchanged. *(completed)*

**Timing**: 1 hour

**Depends on**: 1, 2

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-batch-admission-lib.sh,test-orchestrate-build-dispatch.sh,test-slice-gate-forecast.sh,test-slice-greenness.sh,test-slice-series.sh,test-suite-selection-dual-copy.sh` is `suite_selection_select`'s exact output over this phase's whole declared path set, measured at plan time, and covers the static assertions over `slice.md`'s own prose plus the two dispatch-side suites that read that file.

**Scope Hypothesis**: the dead-trigger guard asserts only the presence of `path_in_two_slices` and
`glob_empty` and the absence of `path_unassigned` within a three-line window starting at
`reachable refusal set here is exactly`, so naming a third code in that sentence satisfies it.
Confirm at implement time by reading the assertion and running the suite; if adding the third code
pushes the sentence past three lines, widen the assertion's window in the same edit rather than
compressing the prose to fit.

**Files to modify**:
- `agent-system/extensions/git/commands/slice.md` - STEP 4's two call-site bullets, the narrowed defect-detector fold, the reachable-code set, the rewritten pre-emption bullet, the three-code remedy paragraph, and the `check`-refusal bullet list. Not in this task's recorded `file_scope` today; declaring it here is how `plan-file-scope-harvest.sh` extends it.
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - the dead-trigger guard extended to pin the new code

**Verification**:
- The `run-all.sh --only` command named in Tier Justification above passes with 6 of 6 suites
  green. Absolute phrasing is correct: all six were measured green at starting commit
  `eb462f1ec`.
- The dead-trigger guard is observed to pin `unclaimed_deletion_or_rename` and to still assert
  `path_unassigned`'s absence — both read from the suite's own PASS line, not inferred.
- Gates 3, 5 and 13 are deferred by name to **Phase 4**, same reason as Phases 1 and 2.
- ~~No step in this phase reads its subject from the deployed `.claude/**` tree...~~ *(deviation:
  altered — checked at implement time and found NOT accurate. `test-slice-series.sh`, one of
  this phase's own six Tier Justification suites, resolves both `slice-series.sh` and
  `commands/slice.md` via `common_test_resolve_subject`'s deploy-tree-first default, which
  prefers the not-yet-redeployed deployed copy over the edited source-store file, with only an
  advisory stderr WARNING (same hazard already recorded in Phase 2). Verified instead via the
  same dual-mode strategy as Phase 2: the other 5 suites ran in default mode, and
  `test-slice-series.sh` was re-run with `CORE_TEST_SUBJECT_MODE=source-store` to true-read the
  edited `slice.md`/`slice-series.sh` pre-redeploy — 141 of 141 cases passed, including the
  updated dead-trigger guard. See `progress/phase-3-progress.json`'s deviations entry.)*

---

### Phase 4: Redeploy, Re-Check the Three Sightings, and Close [COMPLETED]

**Goal**: the deployed `.claude/**` tree carries both seams, the deferred drift gates are
discharged, and the three sightings are re-checked against the redeployed copy rather than asserted
from the record.

**Tasks**:
- [x] Regenerate the deployed tree: `bash .claude/scripts/deploy-headless.sh`. *(completed: PASS,
      43 checks, 0 failures)*
- [x] Discharge the drift gates deferred by name from Phases 1-3:
      `bash .claude/scripts/verify-deploy.sh --only-gate 3,5,13`. *(completed: PASS, 4 checks
      [gate 3 fires two sub-checks], 0 failures)*
- [x] Run the scoped touched-path check over this task's whole touched set:
      `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh agent-system/extensions/core/scripts/tests/test-milestone-maturity-lib.sh agent-system/extensions/git/scripts/slice-series.sh agent-system/extensions/git/scripts/tests/test-slice-series.sh agent-system/extensions/git/commands/slice.md`.
      This runs after the redeploy deliberately: `verify-touched.sh` resolves its suites against the
      deployed `.claude/scripts/tests/run-all.sh` mirror first, so it proves nothing about a
      source-store edit until that mirror has been regenerated. *(completed: 10/10 suites passed
      against the now-current deployed tree, 0 owed, 0 no-suite-by-class)*
- [x] Re-check sighting 2 (the K4 deletion) in the consumer repository `sf1-engine` against its own
      redeployed copy: re-run `bash .claude/scripts/slice-series.sh check` on milestone K4's
      candidate and confirm it now refuses `36` naming `sf1-v2/kernel/test/kit/index.ts`, rather
      than passing cleanly. Record the observed exit code and message. *(completed, with a
      measured correction to the literal path named: after redeploying sf1-engine, `check`
      against `specs/.orchestration/slices/integration-work-to-main-k4.json` refuses exit 36
      `unclaimed_deletion_or_rename`, naming `sf1-v2/kernel/src/fixture/index.ts` (status D) --
      the FIRST unclaimed D/R path in diff order, not the literal path the task record cited.
      Independently confirmed via `git diff --find-renames --name-status origin/main
      integration/work -- sf1-v2/kernel/test/kit/index.ts` that the originally-cited path is
      ALSO still an undeclared `D` in the live diff and is not among the k4 slice's own declared
      `paths` (checked directly), so it too would refuse 36 if encountered first -- the
      mechanism is confirmed catching the sighting's own defect class, even though the specific
      first-hit example differs from the record's literal citation because the consumer repo's
      branches have moved since the sighting was recorded.)*
- [x] Re-check sighting 3 (the A1/SS1 renames): confirm the derived union now emits the post-rename
      `vision/design/...` paths, and that the disagreement with the open task declaring the same
      post-rename path now surfaces as `24 path_in_two_slices` naming the shared path — a named,
      informative refusal — rather than two uninformative `25 glob_empty` refusals. This is the
      DONE WHEN criterion that the disagreement be resolved by the mechanism rather than by hand.
      *(completed, as a deferred-verification finding, not an assertion from the record: checked
      directly in sf1-engine's live `specs/state.json` and found that BOTH A1 and SS1 closed on
      2026-12-14 -- after the sighting was recorded -- with `batches: []`, emptied by this
      codebase's own documented roadmap-closing convention [`milestone-maturity-lib.sh`'s header:
      "the roadmap-closing convention drops a closed milestone's completed member ids"]. No live
      member declaration remains to reproduce the specific disagreement against. Every currently
      open milestone with non-empty batches [O6, S2, S3, K6, S4, AO1, L1, SS2, PA1, A2, DE1,
      SF2-1..4] was checked directly: the 3-argument and 5-argument
      `milestone_maturity_member_file_scope` outputs are byte-identical for every one of them
      against `origin/main`..`integration/work`, meaning none currently declares a stale
      pre-rename path either. The mechanism itself is independently demonstrated by Phase 1's own
      regression suite against a real git repository; a live re-check of THIS specific
      disagreement is no longer possible because the milestones that carried it have since
      closed.)*
- [x] Re-check sighting 1 (the 19 hand-repaired entries): confirm that a renamed member path now
      resolves without an operator edit, so the class of repair that record performed is no longer
      needed. Do not re-assert the count of 19 — it is a figure from that record, not a measurement
      this task makes. *(completed: covered by the same check as sighting 3 above -- every
      currently open milestone's member declarations are already rename-clean [3-arg and 5-arg
      outputs byte-identical], consistent with the cited prior record's repair having already
      fixed the specific staleness it addressed, and with no new staleness having crept in
      since. The mechanism that would resolve a future recurrence without an operator edit is
      directly demonstrated by Phase 1's own regression suite.)*
- [x] If the consumer repository is unreachable from this dispatch, record each unreachable sighting
      explicitly as a deferred verification in the summary. Do NOT assert any of the three from the
      task record's own prose. *(completed: the consumer repository WAS reachable and was
      redeployed and checked directly; no sighting required the unreachable-fallback branch.
      Sighting 3's finding is nonetheless reported as a deferred/no-longer-live-state finding,
      per the same non-assertion discipline, because the milestones it described have since
      closed.)*
- [x] The complete gate set is deferred to the orchestration close (the once-per-invocation batch
      gate stage, `context/contracts/batch-gate-stage.md`); this phase does not invoke the full
      battery independently under `/orchestrate`. *(completed: not run independently here, per
      the dispatch's own Batch Gate Deferral directive.)*

**Timing**: 0.75 hours

**Depends on**: 3

**Verification Tier**: full

**Scope Hypothesis**: the consumer repository `sf1-engine` is reachable from this dispatch's host
and its milestone K4, A1 and SS1 candidates are still in the state the task record describes.
Neither half is verified at plan time — the record's own Recorded Starting Position disclaims
re-verification of external state. Confirm both at implement time before running any re-check, and
take the deferred-verification branch above rather than assuming either.

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`; the sentinel is the honest declaration of that implicit claim over the entire deployed tree. No real source file is edited by this phase.

**Verification**:
- `deploy-headless.sh` exits 0 and the regenerated tree contains both seams.
- `verify-deploy.sh --only-gate 3,5,13` passes all three. Absolute phrasing is correct: all three
  were measured PASS at starting commit `eb462f1ec`, and this phase runs after the redeploy that
  restores them.
- `verify-touched.sh` over the five touched paths reports a clean verdict.
- Each of the three sightings is reported with its observed outcome, or explicitly recorded as
  deferred — never asserted unobserved.
- The complete gate set is owed to this orchestration and discharged at its close, not here.

## Testing & Validation

- [x] `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-milestone-maturity-lib.sh,test-migrate-roadmap-to-milestones.sh,test-orchestrate-conclusion-roadmap.sh,test-roadmap-generation.sh,test-slice-series.sh,test-slice-gate-forecast.sh,test-slice-greenness.sh,test-suite-selection-dual-copy.sh,test-batch-admission-lib.sh,test-orchestrate-build-dispatch.sh` passes 10 of 10 — the union of all four phases' selector outputs, measured green at starting commit `eb462f1ec` (`10 passed, 0 failed, 0 skipped`). *(completed: re-run after the Phase 4 redeploy, 10 passed, 0 failed, 0 skipped)*
- [x] The K4 regression case is observed to pass silently (exit 0, `OK`) against the unmodified
      `slice-series.sh` and to refuse `36` against the modified one. A case that only ever passes
      after the fix does not demonstrate it reproduces the defect. *(completed: measured in a
      scratch sandbox -- see Phase 2's progress notes for the exact before/after transcript)*
- [x] The three-argument `milestone_maturity_member_file_scope` output is byte-for-byte identical
      before and after Phase 1, verified by diff rather than by inspection. *(completed: diffed,
      empty)*
- [x] `bash .claude/scripts/verify-deploy.sh --only-gate 3,5,13` passes after the Phase 4 redeploy.
      *(completed: PASS, 4 checks, 0 failures)*
- [x] The complete gate set is discharged at the orchestration close. *(deferred to the
      once-per-invocation batch close per this dispatch's own Batch Gate Deferral directive --
      not run independently here)*

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` - rename-following derivation
- `agent-system/extensions/core/scripts/tests/test-milestone-maturity-lib.sh` - rename and degrade cases
- `agent-system/extensions/git/scripts/slice-series.sh` - `ss_check_no_unclaimed_deletions` and exit code 36
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - the K4 regression case, three companion cases, and the extended dead-trigger guard
- `agent-system/extensions/git/commands/slice.md` - STEP 4's narrowed fold, updated call sites, and three-code reachability and remedy prose
- Regenerated deployed `.claude/**` tree
- `specs/847_fix_file_scope_deletion_rename_derivation/summaries/01_deletion-rename-derivation-summary.md`

## Rollback/Contingency

Each phase commits independently, so reverting is a per-phase `git revert` of that phase's own
commit; the two seams are mutually independent at runtime, so reverting Phase 1 alone leaves the
new refusal working and reverting Phase 2 alone leaves rename-following working. Only Phase 3's
`commands/slice.md` prose is coupled to both — reverting Phase 2 without reverting Phase 3 would
leave the documented reachable set naming a code the script no longer emits, so revert the two
together or not at all.

If uncommitted work must be discarded to reach a clean tree first, take a durable checkpoint with
`bash .claude/scripts/git-snapshot.sh 847 --no-revert` before any destructive command; for a
genuine rollback that reverts the working tree, follow `context/contracts/recovery.md`'s rollback
rung for the exact invocation shape, including its out-of-scope override flag.

If Phase 4's redeploy leaves the deployed tree inconsistent, re-run
`bash .claude/scripts/deploy-headless.sh` rather than hand-editing anything under `.claude/**` —
that tree is a disposable deploy artifact and a hand edit there is silently wiped by the next
regeneration.
