# Implementation Plan: Stacked-series base resolution and own-path drift in /slice

- **Task**: 736 - Fix three stacked-series correctness defects in /slice
- **Status**: [IMPLEMENTING]
- **Effort**: 5 hours
- **Dependencies**: None (this record runs first of its five-member serialized group)
- **Research Inputs**: specs/736_slice_stacked_series_correctness/reports/01_stacked_series_correctness.md
- **Artifacts**: plans/01_stacked-series-base-and-drift.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/state-management.md
  - .claude/rules/source-store-deploy-boundary.md
- **Type**: meta
- **Lean Intent**: false

## Overview

`/slice` treats a stacked series as if every slice sat directly on the target. Three defects
follow: the open step opens every slice against the target regardless of its real base; `status`
computes `rebuild_due` from base-commit identity alone and so never notices that a built slice's
own declared paths have drifted on the work ref; and two or more unmerged dependencies refuse a
base unconditionally even when one of them is an unambiguous descendant-most tip. All three are
fixed in `scripts/slice-series.sh` by deriving the base once, there, and persisting/reporting it
as data (`base_slice`), with `commands/slice.md` reading that field rather than recomputing the
logic in prose. Done means: a stacked slice opens against its dependency's branch on both forge
arms, an already-open request retargets when its dependency merges, own-path drift is reported,
a linear dependency chain resolves to its tip, a genuine diamond still refuses but says so
distinctly, and all of it is pinned by regression cases in `scripts/tests/test-slice-series.sh`.

### Research Integration

The research report (`reports/01_stacked_series_correctness.md`) confirmed all three defects
against live source and settled the four open questions; this plan adopts its recommendations
and records them as Decisions D1-D4 below. Its three mechanically load-bearing findings are
carried forward: (a) `ss_slice_content_matches_target` is already the exact shape the own-path
drift check needs, pointed at `SS_WORK_COMMIT` instead of `SS_TARGET_COMMIT`; (b) the
single-unmerged-dependency arm's two-step commit lookup (`commit_for[dep]`, else the document's
recorded `.commit`) is already the per-candidate lookup an N-dependency ancestor test needs; and
(c) the existing suite case "a slice with two unmerged dependencies is reported waiting and not
built" is already a genuine-diamond fixture (`sliceA` and `sliceB` both declare
`depends_on: []`), so it is relabeled rather than replaced, and the resolvable-chain case is the
one that must be written new.

The report's Context Extension Recommendation is adopted: `docs/guides/user-guide.md` and
`context/standards/orchestrator-runtime-files.md` both document the current, defect-carrying
behavior and are added to this plan's scope (Phase 4) rather than left to drift.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch, and no roadmap phases are therefore included
(`roadmap_flag` absent).

### Premise Re-Validation

Every trigger-class claim the dispatch flagged was re-checked against live state at plan time.
Starting commit: `5a32c3c056c09d3cc866666c1c0e3f096bffddc3`.

| Dispatch claim | Re-derived result |
|---|---|
| Source store is the edit target; deployed `.claude/**` copies are regenerated | CONFIRMED. All four subject files are byte-identical between `agent-system/extensions/core/` and `.claude/` at the starting commit (`md5sum`: slice.md `8eef18e6`, slice-series.sh `a9966aae`, test-slice-series.sh `f70ef49d`, user-guide.md `2c553d7e`). Line counts also match the report: 463 / 1070 / 1508 / 976. |
| DEFECT 2: `status` lines ~903-922 compute `rebuild_due` from `current_base != rec_base` only | CONFIRMED unchanged. `ss_cmd_status` begins at line 848; the `rebuild_due` block spans lines 903-922 exactly; no own-path content comparison exists anywhere in it. |
| DEFECT 3: `build` line ~749 `>= 2` arm, and the matching status branch at ~916-922 | CONFIRMED. `ss_cmd_build`'s `[ "${#unmerged_deps[@]}" -ge 2 ]` arm is at line 749; the status counterpart leaves `current_base` empty for 2+ unmerged deps at lines 916-917, so `rebuild_due` can never fire from that branch. |
| "21 files drifted" measurement | CARRIED-UNVERIFIED. An sf1-engine measurement from 2026-11-25 in an external repository, not re-derivable here and not load-bearing for any phase below — it motivates the fix, it does not size it. |
| RE-DERIVE, NEVER REBASE is unchanged by all three fixes | CONFIRMED as a constraint this plan honors: no phase below adds a rebase, restack, or three-way merge. `commands/slice.md`'s "The visible stack and re-derive, never rebase" section is read, not rewritten, except for the retarget sentence Phase 3 adds. |
| Serializes at width 1 with four sibling records; runs FIRST of the five | Not re-derivable at plan time (a scheduling fact owned by admission, not by this plan) and not acted on by any phase below. |

Two gate baselines were measured at the starting commit, so every criterion below is phrased
absolutely rather than baseline-relative (per plan-format.md's "Baseline-relative criteria"
escape hatch, which prefers an absolute criterion when the named gate IS green):

- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 <repo_root>` -> **PASS**,
  3 checks, 0 failures.
- `bash .claude/scripts/tests/run-all.sh --only test-slice-series.sh` -> **PASS**, 1 suite,
  0 failed. Same suite run against the source-store subject
  (`CORE_TEST_SUBJECT_MODE=source-store`) -> **85 passed, 0 failed**.

## Goals & Non-Goals

**Goals**:
- Derive a stacked slice's base once, in `scripts/slice-series.sh`, and persist it as a new
  per-slice `base_slice` field plus report it on both the `build` and `status` output lines.
- Open a stacked slice's request against `slice/<series_id>/<base_slice>` rather than the
  target, on the GitHub arm and the GitLab arm equally, and retarget an already-open request to
  the target once its dependency merges.
- Report own-path drift: a built slice whose declared paths have changed on the work ref since
  it was built.
- Resolve a base for two or more unmerged dependencies when one of their commits has every
  other as an ancestor; keep refusing a genuine diamond, reported distinctly from `waiting`.
- Pin all three defects with regression cases in `scripts/tests/test-slice-series.sh`.
- Keep the deployed tree and the source store in sync by redeploying at the end.

**Non-Goals**:
- No rebase, restack, or three-way merge is introduced anywhere; re-derive stays the only
  rebuild mechanism.
- No forge call moves out of, or appears outside, `commands/slice.md`'s STEP 7.
- No new outward-facing capability in `scripts/slice-series.sh`: it still never pushes, checks
  out, merges, or invokes a forge CLI, and its static assertion must still pass.
- No repository-specific branch name, slice id, or path name lands under `agent-system/**`.
- The four sibling records sharing this territory (durable division, greenness check, reviewer
  selection, submission ergonomics) are out of scope; this record changes only base resolution,
  drift reporting, and the open/retarget step.
- `scripts/slice-series.sh`'s `next`, `check`, and `abandon` subcommands are not touched.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The suite's subject resolution is `deploy-tree-first`, so a source-store-only edit is silently verified against the PRE-EDIT deployed copy and new assertions appear to fail (or old ones to pass) for the wrong reason | H | H | Every suite run in Phases 1-3 is invoked as `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-slice-series.sh`. Measured working at plan time (85 passed, 0 failed). The deployed-mode run is deferred to Phase 5, after the redeploy. |
| Appending fields to the `STATUS` line breaks an existing anchored assertion | M | L | Only one assertion in the suite is `$`-anchored on a `SLICE`/`STATUS` line: `^SLICE sliceC waiting unmerged_depends_on=sliceA,sliceB$` (line 682), which Phase 1 relabels deliberately. Every other `SLICE`-line assertion is an unanchored prefix grep, and `status_field` extracts by key name. Phase 1's and Phase 2's verification re-runs the whole suite, not only the new cases. |
| A drift check that resolves the declared globs differently from the builder becomes a false-positive generator | H | L | The new helper reuses the identical `:(glob)<glob>` pathspec construction from the slice's own `.paths`, mirroring `ss_slice_content_matches_target` exactly, and uses `git diff --name-only` (not a tree-object-id or whole-tree comparison) so a cosmetic mode-only churn does not register. Phase 2's regression case pairs a positive drift case with a negative one (base moved on an unrelated path, drift must stay `no`). |
| The retarget is a second forge MUTATION, and routing it through STEP 6 (which already has the detection) would violate the single-forge-call-site invariant in spirit while passing a literal reading | H | M | Phase 3 states explicitly, in STEP 7's own heading and body, that STEP 7 now covers two forge actions (open and retarget), both reachable only from an explicit operator "yes" at STEP 6; STEP 6 only ever prints what is due, as it already does for rebuild-due and stale-target. Phase 3's verification greps `commands/slice.md` to confirm every `gh`/`glab` occurrence still sits inside STEP 7. |
| Persisting a new document field changes a schema whose field-by-field documentation lives in the script's own header comment and in `orchestrator-runtime-files.md` | M | M | `base_slice` is purely additive with an empty-string default, so no existing consumer breaks. Phase 1 updates the script's header schema block in the same phase that adds the field; Phase 4 updates the `orchestrator-runtime-files.md` row's field enumeration. |
| A `verify-touched.sh` call mixing the unmapped `user-guide.md` with a mapped path triggers the OWED-NOT-PAID fallback and runs the whole free-cost-class battery (observed previously at several minutes, auto-backgrounded) | M | M | Phase 4 runs that call DETACHED under `context/patterns/bounded-build-waiter.md`'s bounded `kill -0` wait rather than in the foreground, and additionally names the `--only-gate 3,4` subset for the unmapped prose path per plan-format.md's markdown sub-case (b). |
| A sibling task is dispatched on this same working tree this cycle (declared: one, with disjoint `file_scope`), and Phase 5's redeploy regenerates the WHOLE deployed tree including any sibling's in-flight source-store edits | M | M | Phase 5 declares `` `__WHOLE_TREE__` `` so the admission gate can serialize a competing whole-tree claim. Before each edit the implementer re-reads the file (per the dispatch's concurrency note), stages only this task's own hunks by explicit file list, and treats a build failure outside this task's own `file_scope` as possibly a sibling's in-flight edit rather than its own regression. |
| `git merge-base --is-ancestor` trips the suite's static no-forge/no-merge assertion | H | L | Already disproven: the assertion's pattern is `\bgit[[:space:]]+merge([[:space:]]|$)`, which `git merge-base` does not match (a `-` follows `merge`), and `ss_check_ancestor` already uses this exact call at line 285 with the assertion passing today. Phase 1 nonetheless names the static assertion in its own verification criteria. |

## Decisions

- **D1 — The base is derived in the script, persisted on the document, and read by the command
  prose.** `ss_cmd_build` already computes `parent` for every slice it builds; it additionally
  persists which dependency that commit came from as a new per-slice `base_slice` field (empty
  string when the base is the target, else the chosen dependency's `id`), written in the same
  `jq` update that already writes `commit`/`base_commit`/`ref`/`state`. `commands/slice.md`'s
  STEP 6 and STEP 7 only ever READ that field; neither recomputes the
  single-vs-multi-unmerged-dependency logic in markdown. Grounds: the dispatch's own stated
  preference, plus the mechanical gain that defect 1 becomes script-testable (assert
  `base_slice` equals the expected dependency id or `""`) with no need to test prose.
  `status`, which never writes to the document, reports a parallel non-persisted field instead
  (D5).
- **D2 — Own-path drift gets its own reported field AND feeds `rebuild_due`.** `rebuild_due`
  remains the single trigger STEP 6 branches on, widened to
  `(base moved) OR (own paths drifted)`; a new read-only `own_path_drift` field reports the
  cause separately. Grounds: re-deriving is the correct action for either cause, so STEP 6's
  trigger logic loses nothing by the union — but an operator reading a `status` line in
  isolation gains the ability to tell "the target moved" from "the work ref grew", which are
  different diagnoses even where they share a remedy. This mirrors `merged` and `rebuild_due`
  already being separate fields that interact.
- **D3 — Drift is compared by content, over the slice's own glob pathspecs, against the live
  work ref.** A new `ss_slice_content_matches_work_ref <id> <built-commit>` mirrors
  `ss_slice_content_matches_target` structurally, building the identical `:(glob)<glob>`
  pathspec list from the slice's own `.paths` and running
  `git diff --name-only <built-commit> "$SS_WORK_COMMIT" -- "${pathspecs[@]}"`; non-empty means
  drift. Grounds: reusing the builder's own glob-to-pathspec construction is exactly what the
  dispatch's constraint 3 requires, and `SS_WORK_COMMIT` is already resolved live on every
  `status` call via `ss_resolve_work_ref_commit`, so no new resolution machinery is needed.
- **D4 — `waiting` narrows; the genuine diamond gets its own word.** After this change the
  resolvable-chain case no longer reaches the refusal branch at all — it simply builds on the
  resolved tip. `waiting` is retained for its remaining meaning only: a dependency whose commit
  cannot yet be resolved. The genuine diamond (2+ unmerged dependencies, no single one of their
  resolved commits an ancestor of every other) prints
  `SLICE <id> blocked ambiguous_base=<dep1,dep2,...>`. Grounds: the two cases call for
  different operator actions — build the dependency first, versus change the series'
  declared edges — so they warrant different verbs, and the dispatch requires the diamond be
  reported distinctly from plain `waiting`.
- **D5 — The `STATUS` line gains exactly three fields, appended after `rebuild_due`:**
  `own_path_drift=<yes|no> base_slice=<id|-> base_state=<resolved|waiting|ambiguous>`. Grounds:
  one field per job. `base_state=resolved` with `base_slice=-` means the target;
  `base_state=resolved` with an id means stacked on that slice; `base_state=ambiguous` is the
  diamond; `base_state=waiting` is an unresolvable dependency. Folding the two reserved words
  into `base_slice` itself was rejected: slice ids derive from milestone ids, so a reserved word
  would sit in the same namespace as a legitimate id and could collide.
- **D6 — The retarget is a second forge action inside STEP 7, never a new step and never in
  STEP 6.** `gh pr edit <url> --base <target>` / `glab mr update <url> --target-branch <target>`
  join `gh pr create` / `glab mr create` under STEP 7's single explicit-"yes" gate. Grounds: the
  load-bearing invariant is a human being able to audit "does anything outside STEP 7 call
  gh/glab" by reading one heading, and that stays mechanically checkable only if the second
  mutation lives under the same heading.
- **D7 — `own_path_drift` is gated on `merged != yes`, exactly as `rebuild_due` already is.** A
  merged slice is covered and needs no re-derive, so reporting drift on it would name an action
  with no consumer. Grounds: consistency with the field it sits beside, and with STEP 6's
  existing "a merged marking" branch, which acts on `merged=yes` before any rebuild branch.
- **D8 — Phases 1-3 verify against the source-store subject explicitly.** The suite resolves its
  subject `deploy-tree-first`, so an unqualified run tests the pre-edit deployed copy. Every
  pre-redeploy suite run is therefore invoked with `CORE_TEST_SUBJECT_MODE=source-store`.
  Grounds: measured at plan time — that override resolves the source-store copy and the suite
  passes 85/85 against it.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |

Phases within the same wave can execute in parallel.

### Phase 1: Multi-dependency base resolution and the persisted `base_slice` field [COMPLETED]

**Goal**: `ss_cmd_build` resolves a base for two or more unmerged dependencies when one is the
descendant-most tip, refuses a genuine diamond with a distinct message, and persists which
dependency the base came from.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/slice-series.sh` immediately before
  editing (a sibling task is dispatched on this same tree this cycle). *(completed)*
- [x] Add a shared resolution helper near `ss_slice_content_matches_target`, e.g.
  `ss_resolve_unmerged_base <id> <dep...>`: for each unmerged dependency id, resolve its commit
  by the existing two-step lookup (the caller's freshly built map where one exists, else the
  document's recorded `.commit`); if any is unresolvable, report `waiting` with that dependency
  named; otherwise select the one candidate commit that has every other candidate's commit as
  an ancestor, tested with `git merge-base --is-ancestor`, taking the first such candidate in
  declared `depends_on` order for determinism when two candidates share a commit; if no
  candidate qualifies, report the ambiguous-base case with every candidate id named. The helper
  echoes the resolved commit and the owning slice id, and signals which of the three outcomes
  occurred; it performs no write and no forge call. *(completed: placed immediately before
  ss_cmd_build, not after it as ss_slice_content_matches_target sits; takes a <commit-map-name>
  parameter, "-" meaning no live map, so both build and status Phase 2 can share it)*
- [x] Rework `ss_cmd_build`'s dependency arms (currently the `-ge 2` arm at line 749, the
  `-eq 1` arm, and the `else` target arm) to call that one helper for every non-empty unmerged
  set, so the single- and multi-dependency cases share one resolution path. The zero-unmerged
  case keeps `parent="$SS_TARGET_COMMIT"` with an empty owning slice id. *(completed)*
- [x] On the ambiguous outcome, print
  `SLICE ${id} blocked ambiguous_base=<dep1,dep2,...>` (comma-joined in declared order) and
  `continue` without building, exactly as the present `waiting` arm does. On the unresolvable
  outcome, keep printing `SLICE ${id} waiting unmerged_depends_on=<dep>` unchanged. *(completed)*
- [x] Persist `base_slice` in the per-slice `jq` update alongside `commit`/`base_commit`/`ref`/
  `state`: the owning dependency's id, or `""` when the base is the target. *(completed)*
- [x] Append `base_slice=${base_slice:--}` to `build`'s own per-slice built line, after
  `base_commit=`. *(completed)*
- [x] Add `base_slice` to the script's own header schema block (the per-slice field list that
  currently documents `id`/`title`/`paths`/`depends_on`/`over_bar_reason`/`state`/`ref`/
  `commit`/`base_commit`/`request_url`), describing it as the id of the slice whose commit this
  slice's tree was overlaid onto, empty when that was the target. *(completed)*
- [x] Relabel the existing genuine-diamond case in
  `agent-system/extensions/core/scripts/tests/test-slice-series.sh` (the case asserting
  `^SLICE sliceC waiting unmerged_depends_on=sliceA,sliceB$`): keep the fixture and both
  `depends_on: []` declarations exactly as they are — it is already a genuine diamond — and
  change only the asserted string to the new `blocked ambiguous_base=` form and the case label
  to name the ambiguous-base outcome. *(completed)*
- [x] Add a NEW regression case for the resolvable linear chain: a four-slice fixture where
  `b` declares `depends_on: ["a"]` and `c` declares `depends_on: ["a","b"]`; assert `c` builds
  (state `built`, non-empty `commit`), that its recorded `base_commit` equals `b`'s commit, that
  its recorded `base_slice` is `b`, and that no `waiting` or `blocked` line is printed for `c`.
  Pair it with `assert_untouched`, as every other build case does. *(completed: fixture uses the
  suite's existing sliceA/sliceB/sliceC naming convention rather than literal a/b/c)*
- [x] Add an assertion to an existing single-dependency build case that its dependent slice's
  recorded `base_slice` equals the dependency's id, and to an existing independent-slice case
  that `base_slice` is empty. *(completed)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: interface

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts exactly two files are touched
(`scripts/slice-series.sh`, `scripts/tests/test-slice-series.sh`) and that exactly ONE existing
assertion in the suite is `$`-anchored on a `SLICE` line and therefore needs relabeling (the
`sliceC waiting` case at line 682 as of the starting commit). Confirm at implementation time by
re-running `grep -n 'SLICE ' agent-system/extensions/core/scripts/tests/test-slice-series.sh`
and checking every hit for a `$` anchor before editing; if a second anchored assertion has
appeared, relabel it too rather than letting the suite fail.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/scripts/slice-series.sh
agent-system/extensions/core/scripts/tests/test-slice-series.sh` resolves to the single suite
`test-slice-series.sh` (measured at plan time via `suite_selection_select` over both paths as
one call), which is the one suite exercising every build-arm base-resolution path, the document
field writes, and the static no-push/no-forge assertion this phase's edits could break.

**Files to modify**:
- `agent-system/extensions/core/scripts/slice-series.sh` - new shared base-resolution helper; `ss_cmd_build`'s dependency arms reworked onto it; `base_slice` persisted and printed; header schema block extended
- `agent-system/extensions/core/scripts/tests/test-slice-series.sh` - genuine-diamond assertion relabeled; new resolvable-linear-chain case; `base_slice` assertions added to two existing build cases

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-slice-series.sh` passes with zero failures and a pass count strictly greater than the 85 measured at the starting commit.
- That same run's static-assertion case ("slice-series.sh contains no push/checkout/switch/merge/rebase/replay/gh/glab invocation") is among the passes.
- `grep -c 'base_slice' agent-system/extensions/core/scripts/slice-series.sh` is non-zero and the header schema block documents the field.
- `grep -nE '(sf1|integration/work|basework|featwork)' agent-system/extensions/core/scripts/slice-series.sh` returns no hit outside the test fixtures (the script stays repo-agnostic; `basework`/`featwork` are fixture branch names and belong only in the suite).

---

### Phase 2: Own-path drift and the status arm's base resolution [COMPLETED]

**Goal**: `status` reports own-path drift and resolves a base by the same rule `build` uses,
including the multi-dependency and ambiguous cases.

**Tasks**:
- [x] Re-read `scripts/slice-series.sh` immediately before editing. *(completed)*
- [x] Add `ss_slice_content_matches_work_ref <id> <slice-commit>` immediately beside
  `ss_slice_content_matches_target`, structurally identical to it but diffing against
  `SS_WORK_COMMIT` rather than `SS_TARGET_COMMIT`: build the `:(glob)` pathspec list from the
  slice's own `.paths`, return non-zero when no pathspec is declared, and return true (exit 0)
  when `git diff --name-only <slice-commit> "$SS_WORK_COMMIT" -- "${pathspecs[@]}"` is empty.
  *(completed)*
- [x] In `ss_cmd_status`, compute `own_path_drift`: `no` when the slice is `merged=yes` (D7) or
  when there is no local commit to compare, otherwise `yes` exactly when
  `ss_slice_content_matches_work_ref "$id" "$local_commit"` is false. *(completed)*
- [x] Rework the `current_base` computation (lines 903-922 at the starting commit) to call
  Phase 1's shared helper for any non-empty unmerged-dependency set, replacing the present
  `-eq 1`-only branch and the `-ge 2` fall-through that leaves `current_base` empty. Set
  `base_state` to `resolved`, `waiting`, or `ambiguous` from the helper's outcome, and
  `base_slice` to the owning dependency's id (or `-` for the target, or `-` when unresolved).
  *(completed: current_base/base_state/base_slice are now computed unconditionally, not only
  inside the `merged != yes` branch, so the STATUS line always carries a real value -- only
  rebuild_due itself stays gated on merged != yes, unchanged)*
- [x] Widen `rebuild_due` to `yes` when EITHER the resolved current base differs from the
  recorded `base_commit` (the present condition, unchanged) OR `own_path_drift` is `yes`
  (D2), still gated on `merged != yes`. *(completed)*
- [x] Append the three new fields to the `STATUS` line in the order fixed by D5:
  `own_path_drift=${own_path_drift} base_slice=${base_slice} base_state=${base_state}`, after
  the existing `rebuild_due=` field. *(completed)*
- [x] Add a NEW regression case for own-path drift: build a slice, assert `status` reports
  `rebuild_due=no own_path_drift=no`, then add a commit on the WORK ref touching a path inside
  that slice's own declared globs, and assert `status` now reports `own_path_drift=yes` and
  `rebuild_due=yes` while `merged` stays `no` and nothing durable is written. *(completed)*
- [x] Add the negative half of that case to the existing moved-base case: after the target moves
  on an UNRELATED path, assert `rebuild_due=yes` (already asserted) AND `own_path_drift=no` —
  a base-only move must not be reported as own-path drift. *(completed)*
- [x] Add a status-arm assertion to the Phase 1 diamond fixture: `status` reports
  `base_state=ambiguous` for the diamond slice, and to the linear-chain fixture:
  `base_state=resolved base_slice=b` for the chained slice. *(completed: fixture naming is
  sliceB, not literal "b"; also moved the `status_field` helper definition earlier in the file,
  ahead of its original Phase 3 section, since these two earlier cases now call it too)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: interface

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts the same two files as Phase 1 and that the `STATUS`
line's existing consumers extract fields by key name rather than by position — so appending
three fields breaks nothing. Confirm at implementation time with
`grep -n 'status_field\|STATUS ' agent-system/extensions/core/scripts/tests/test-slice-series.sh`
and by re-reading `status_field`'s own definition before appending.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/scripts/slice-series.sh
agent-system/extensions/core/scripts/tests/test-slice-series.sh` resolves to the single suite
`test-slice-series.sh` (measured at plan time as one call over both paths), the one suite
covering every `status` field this phase adds and the squash-merge content test the new helper
sits beside.

**Files to modify**:
- `agent-system/extensions/core/scripts/slice-series.sh` - new `ss_slice_content_matches_work_ref` helper; `ss_cmd_status`'s base resolution reworked onto Phase 1's helper; `own_path_drift` computed; `rebuild_due` widened; three fields appended to the STATUS line
- `agent-system/extensions/core/scripts/tests/test-slice-series.sh` - new own-path-drift case; negative drift assertion on the existing moved-base case; status-arm assertions on the diamond and linear-chain fixtures

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-slice-series.sh` passes with zero failures and a pass count strictly greater than Phase 1's.
- The new own-path-drift case's positive and negative halves both pass, demonstrating drift is reported for a work-ref change inside the slice's own globs and NOT reported for a target-only move.
- The static no-push/no-forge assertion is among the passes.
- `grep -n 'SS_TARGET_COMMIT' agent-system/extensions/core/scripts/slice-series.sh` confirms the new helper uses `SS_WORK_COMMIT`, leaving `ss_slice_content_matches_target` itself unchanged.

---

### Phase 3: The open step derives its base, and gains the retarget action [COMPLETED]

**Goal**: `commands/slice.md` opens a stacked slice against its dependency's branch on both
forge arms by reading `base_slice`, and retargets an already-open request to the target once its
dependency merges — with every forge call still inside STEP 7.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/commands/slice.md` immediately before editing.
  *(completed)*
- [x] Rewrite STEP 7 item 2 to derive the base from the series document's recorded `base_slice`
  for the slice being opened: when it is empty, the base is the target (as now); when it names a
  dependency, the base is `slice/<series_id>/<base_slice>`. State the derivation once and apply
  it to BOTH arms — `gh pr create --base <derived-base> --head slice/<series_id>/<id> ...` and
  `glab mr create --target-branch <derived-base> --source-branch slice/<series_id>/<id> ...`.
  State explicitly that the command never recomputes the base from `depends_on` (D1).
  *(completed)*
- [x] Add the retarget action to STEP 7 as its own numbered item, reachable only from an
  explicit operator "yes" at STEP 6: for GitHub `gh pr edit <request_url> --base <derived-base>`;
  for GitLab `glab mr update <request_url> --target-branch <derived-base>`. On success record
  nothing new beyond leaving `request_url` and `state` as they are; on failure print the CLI's
  error verbatim and leave the series document untouched for that slice, matching the open
  arm's existing failure handling. *(completed)*
- [x] Update STEP 7's heading and its closing paragraph so both state that this step covers two
  forge actions — opening a request and retargeting an open one — and that it remains the only
  place in this command, the script, or anywhere else in this record that calls a forge CLI
  (D6). *(completed)*
- [x] Add a "base retarget due" bullet to STEP 6 item 3, in the same "only what is due" shape as
  its siblings: for each slice that has a `request_url` and whose `status` line's `base_slice`
  differs from its own recorded `base_slice` in the series document, print the old and new base
  and offer to retarget; "yes" runs STEP 7's retarget item for that slice. State that STEP 6
  itself only prints and asks — it performs no forge call. *(completed)*
- [x] Update STEP 6's "A rebuild due" bullet to mention that `rebuild_due=yes` now covers two
  causes, and that `status`'s `own_path_drift` field names which, with the same remedy
  (`build --only <id>`, re-derive never rebase) either way. *(completed)*
- [x] Update STEP 6 item 2 so the printed state line includes the new fields. *(completed)*
- [x] Update STEP 4's proposal-table `opens against` column so a dependent slice's projected
  base reads as that dependency's own branch rather than `<target>, after a merges`, derived by
  the same rule, without otherwise changing the table's shape or its six fixed lines.
  *(completed)*
- [x] Update the "The visible stack and re-derive, never rebase" section to state what happens
  to an already-open request's base when its dependency merges (it retargets to the target, from
  STEP 7, on an explicit "yes" at STEP 6) — the one thing this record owns that was documented
  nowhere before. *(completed)*
- [x] Confirm no task number and no record-versioning language is introduced
  (`rules/no-task-references-in-deliverables.md`,
  `rules/no-record-versioning-in-deliverables.md`): the new prose states the current design
  only, with no "previously", "no longer", or "v1" framing. *(completed: verified via
  check-task-references.sh (0 findings) and a grep of the diff's added lines for
  previously/no longer/formerly/used to/withdrawn/supersede/v1/carried forward (0 hits))*

**Timing**: 1 hour

**Depends on**: 2

**Verification Tier**: prose

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts exactly one file is touched
(`agent-system/extensions/core/commands/slice.md`) and that every forge-CLI occurrence in it
currently sits inside STEP 7. Confirm at implementation time with
`grep -nE '\b(gh|glab)\b' agent-system/extensions/core/commands/slice.md` and by checking each
hit's line number against STEP 7's own line range before and after the edit; the count rises by
exactly the two retarget invocations.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/commands/slice.md` returns `__FULL_SWEEP__` and nothing else
(measured at plan time — no suite maps to this path, the normal result for a pure-guidance
markdown edit), so the covering check is plan-format.md's markdown sub-case (b):
`bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
together with the `prose` row's diff read-through.

**Files to modify**:
- `agent-system/extensions/core/commands/slice.md` - STEP 7 derives the base from `base_slice` on both forge arms and gains the retarget action; STEP 6 gains a base-retarget-due bullet and reports the new fields; STEP 4's `opens against` column and the visible-stack section updated

**Verification**:
- Diff read-through confirms every changed hunk is markdown prose with no executable surface.
- `bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim` exits 0 and reports 0 failures (absolute criterion: this gate pair was measured PASS at the starting commit `5a32c3c05`).
- `grep -nE '\b(gh|glab)\b' agent-system/extensions/core/commands/slice.md` shows every hit inside STEP 7's line range, and STEP 7's closing paragraph still asserts it is the only forge call site.
- Both the GitHub and the GitLab arm name the derived base, not the target unconditionally, for the open action and for the retarget action alike.
- `bash .claude/scripts/check-task-references.sh agent-system/extensions/core/commands/slice.md` reports no findings.

---

### Phase 4: Sync the two prose surfaces that document the old behavior [COMPLETED]

**Goal**: `docs/guides/user-guide.md` and `context/standards/orchestrator-runtime-files.md` state
the new behavior rather than the defect-carrying one.

**Tasks**:
- [x] Re-read both files immediately before editing. *(completed)*
- [x] In `docs/guides/user-guide.md`'s `### /slice Command` section, extend the "What a later
  `/slice` does once a parent merges" paragraph to state the retarget: an already-open
  dependent's request base moves to the target once its parent merges, offered at the continue
  step and performed only from the open step on an explicit "yes". *(completed)*
- [x] In the same section, extend the visible-stack-cost paragraph so "against its unmerged
  parent's branch" reads as what the mechanism now actually does rather than a mode only
  reachable via `revise`, consistent with Phase 3's STEP 4 column. *(completed)*
- [x] In the same section's continue-step summary (currently "re-building and re-printing the
  push line for a slice whose base has moved"), state that a rebuild is also due when the
  slice's own declared paths have changed on the work ref. *(completed)*
- [x] In `context/standards/orchestrator-runtime-files.md`, extend the series-document row's
  Written-by cell so its per-slice field enumeration reads
  `commit`/`base_commit`/`base_slice`/`ref`/`state`. *(completed)*
- [x] Confirm no task number and no record-versioning language is introduced in either file.
  *(completed: check-task-references.sh reports 0 findings on both files; grep of added lines
  for previously/no longer/formerly/used to/withdrawn/supersede/v1/carried forward found 0 hits)*

**Timing**: 0.5 hours

**Depends on**: 3

**Verification Tier**: prose

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts exactly two files are touched and that
`orchestrator-runtime-files.md` contains exactly one row enumerating the series document's
per-slice fields. Confirm at implementation time with
`grep -n 'base_commit' agent-system/extensions/core/context/standards/orchestrator-runtime-files.md`
before editing; if a second enumeration has appeared, update both.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/docs/guides/user-guide.md
agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` returns a mixed
output over this phase's two paths (measured at plan time as one call), whose real suites are
`test-audit-task-proposals.sh`, `test-deploy-orphans.sh`, `test-deploy-propagation.sh`,
`test-handoff-dispatch-identity.sh`, `test-runtime-file-tracking.sh` and
`test-session-runtime-files.sh` — the runtime-file and deploy suites that pin this standard's own
row contract; `user-guide.md` itself maps to no suite, so the `prose` row's diff read-through
plus the gate 3,4 subset covers it.

**Files to modify**:
- `agent-system/extensions/core/docs/guides/user-guide.md` - the `/slice` section's merge-retarget, visible-stack-cost, and continue-step paragraphs
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` - the series-document row's per-slice field enumeration gains `base_slice`

**Verification**:
- Diff read-through confirms every changed hunk is markdown prose.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/docs/guides/user-guide.md agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` run DETACHED under `context/patterns/bounded-build-waiter.md`'s bounded `kill -0` wait (this call is expected to trip the OWED-NOT-PAID fallback for the unmapped `user-guide.md` path and run the free-cost-class battery) exits 0 with zero failures.
- `bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim` exits 0 and reports 0 failures.
- `bash .claude/scripts/check-task-references.sh agent-system/extensions/core/docs/guides/user-guide.md agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` reports no findings.

---

### Phase 5: Redeploy and close [COMPLETED]

**Goal**: the deployed `.claude/` tree carries this work, and the whole change is verified at the
scope this dispatch owns.

**Tasks**:
- [x] Re-read nothing new; confirm Phases 1-4 are committed and the working tree holds no
  uncommitted hunks belonging to this task. *(completed: git status --porcelain -- agent-system/
  specs/736_.../ showed only the sibling task 744's own orchestrate-cycle-plan.sh dirty, none of
  this task's)*
- [x] Redeploy with the bounded-wait idiom
  (`context/patterns/external-process-wait.md` Rule 1): `timeout 540 bash
  .claude/scripts/deploy-headless.sh`, with the Bash tool's own timeout set to 600000.
  *(completed: deploy landed; deploy-headless.sh's own bundled fast-gate battery reported
  RESULT=landed_verify_red due to a pre-existing, repo-wide gate 24
  (lint-dead-command-recommendations.sh, 99 violations across 30 files) unrelated to any of
  this task's five files -- recorded via issue-record.sh; see Carried Non-Blocking Findings
  below)*
- [x] Confirm all five edited source-store files are byte-identical to their deployed `.claude/`
  counterparts afterward (`md5sum` per pair). *(completed: all five pairs byte-identical)*
- [x] Re-run the subject suite in its ordinary deployed mode, with no
  `CORE_TEST_SUBJECT_MODE` override, so the deployed copy itself is exercised. *(completed: 1
  passed, 0 failed)*
- [x] Run the scoped touched-path check over this task's own five source-store paths and record
  its verdict. *(completed: 101 passed, 0 failed, 1 owed, 1 no-suite-by-class, across all 5
  paths)*
- [x] Record in the phase's own verification notes that the complete gate set is deferred to the
  orchestration close (`context/contracts/batch-gate-stage.md`), not independently run here.
  *(completed: see note below)*

**Timing**: 0.5 hours

**Depends on**: 4

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts the redeploy touches no source-store file of its own
and that exactly five source-store files changed across Phases 1-4. Confirm at implementation
time with `git diff --name-only 5a32c3c056c09d3cc866666c1c0e3f096bffddc3 -- agent-system/`
before redeploying.

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`; no source-store file is edited here

**Verification**:
- `timeout 540 bash .claude/scripts/deploy-headless.sh` completes and reports no failure.
- All five source-store/deployed pairs are byte-identical by `md5sum` after the redeploy.
- `bash .claude/scripts/tests/run-all.sh --only test-slice-series.sh` passes in ordinary deployed mode, with no `CORE_TEST_SUBJECT_MODE` override and zero failures — this is the run that proves the fix reached the deployed tree, which a source-store-only run cannot.
- Scoped touched-path check: `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/slice-series.sh agent-system/extensions/core/scripts/tests/test-slice-series.sh agent-system/extensions/core/commands/slice.md agent-system/extensions/core/docs/guides/user-guide.md agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` run DETACHED under the bounded `kill -0` waiter, exits 0 with zero failures.
- The complete gate set is explicitly DEFERRED to the orchestration close under `/orchestrate`, per plan-format.md's non-negotiable invariant; this phase runs no independent full-battery invocation. A standalone, non-orchestrated run of this plan instead runs `bash .claude/scripts/verify-deploy.sh` directly here.

---

## Testing & Validation

Each of the three defects has its own regression case, as the dispatch requires:

- [x] **Defect 1** — a stacked slice's derived base is its unmerged dependency, not the target:
  pinned by the `base_slice` assertions added to the existing single-dependency build case
  (Phase 1) and by the linear-chain case asserting `base_slice=b` (Phases 1 and 2). The forge
  arms themselves are markdown and are verified by Phase 3's grep and diff read-through, not by
  the suite — which is why D1 puts the derivation in the script, where it IS testable.
  *(completed)*
- [x] **Defect 2** — a built slice whose own declared paths drifted on the work ref reports
  drift: pinned by Phase 2's new own-path-drift case (positive half), with the negative half
  asserting a target-only move does NOT report drift. *(completed)*
- [x] **Defect 3** — a linear chain `a <- b` with `c` depending on both resolves to `b`: pinned
  by Phase 1's new linear-chain case. The genuine diamond still refuses and is reported
  distinctly: pinned by the relabeled existing diamond case and by Phase 2's
  `base_state=ambiguous` status assertion. *(completed)*
- [x] The static no-push/no-checkout/no-merge/no-forge assertion passes after every phase that
  touches the script. *(completed: passing after Phases 1, 2, and 5's deployed-mode re-run)*
- [x] The repo-agnosticism static assertion passes: no repository-specific branch name, slice
  id, or path name appears anywhere under `agent-system/**` outside the suite's own fixtures.
  *(completed: verified via grep across all five edited files, 0 hits outside the suite)*
- [x] `assert_untouched` passes for every new build case: HEAD, the shared index, and tracked
  working-tree content are undisturbed. *(completed)*
- [x] The whole subject suite passes in source-store mode after Phases 1-2, and in ordinary
  deployed mode after Phase 5's redeploy. *(completed: 91 passed/0 failed source-store after
  Phase 2; 1 passed/0 failed deployed-mode after Phase 5's redeploy)*

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/slice-series.sh` — shared base-resolution helper, the
  `ss_slice_content_matches_work_ref` drift helper, `base_slice` persisted and printed, three new
  `STATUS` fields, widened `rebuild_due`, the `blocked ambiguous_base=` refusal, extended header
  schema block.
- `agent-system/extensions/core/scripts/tests/test-slice-series.sh` — two new cases (resolvable
  linear chain, own-path drift), one relabeled case (genuine diamond), and added assertions on
  three existing cases.
- `agent-system/extensions/core/commands/slice.md` — STEP 7 derives the base on both forge arms
  and gains the retarget action; STEP 6 gains the base-retarget-due bullet; STEP 4's column and
  the visible-stack section updated.
- `agent-system/extensions/core/docs/guides/user-guide.md` — `/slice` section's retarget,
  visible-stack-cost, and continue-step paragraphs.
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` — series-document
  row's per-slice field enumeration.
- The regenerated `.claude/` deploy tree (Phase 5; gitignored, not an artifact of record).
- `specs/736_slice_stacked_series_correctness/summaries/01_*-summary.md` at implementation close.

## Rollback/Contingency

Every change is a tracked edit to five source-store files under `agent-system/extensions/core/`,
committed per green sub-step, so reverting is ordinary git history work: revert the phase commits
in reverse order and redeploy once with `timeout 540 bash .claude/scripts/deploy-headless.sh` to
restore the deployed tree.

If a revert is needed while uncommitted work is present, snapshot first per
`context/contracts/recovery.md`'s rollback rung — `bash .claude/scripts/git-snapshot.sh 736`
with the task number explicit, adding `--allow-out-of-scope` only if that call refuses on a
path outside this task's declared `file_scope` — and only then run the destructive command.

Per-phase contingencies:

- **Phase 1 or 2 cannot keep the static no-forge assertion green**: the assertion is the
  load-bearing invariant, not the feature. Stop and report rather than widening the assertion's
  grep or its exclusion list; a base-resolution helper that needs a forbidden git verb is the
  wrong design and the ancestor test (`git merge-base --is-ancestor`, already in the script) is
  the sanctioned one.
- **The resolvable-chain case cannot be made to build**: this would mean the ancestor relation
  does not actually hold in the fixture. Re-check the fixture's commit topology before changing
  the resolution rule — a chain whose tip is not a descendant of its sibling IS a diamond and
  must refuse.
- **Phase 3's forge-arm change cannot be expressed without a second forge call site**: leave
  STEP 7 as the single site and report the blocker; the invariant is worth more than the
  retarget convenience, and the retarget can be carried by a later record if it genuinely needs
  a different home.
- **Phase 5's redeploy fails or reports drift in a file outside this task's `file_scope`**: treat
  it as possibly a concurrent sibling's in-flight edit rather than this task's regression, check
  `git log` to confirm the work is not this task's own, and STOP and report rather than
  redeploying over it or dismissing it.
