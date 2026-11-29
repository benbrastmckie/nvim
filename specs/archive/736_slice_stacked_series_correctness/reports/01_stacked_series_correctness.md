# Research Report: Stacked-series correctness in /slice

**Task**: 736 - Fix three stacked-series correctness defects in /slice
**Started**: 2026-11-28T00:00:00Z
**Completed**: 2026-11-28T00:00:00Z
**Effort**: medium
**Dependencies**: None (this record runs first among its sibling group; see Ordering below)
**Sources/Inputs**: Codebase (`agent-system/extensions/core/commands/slice.md`,
`agent-system/extensions/core/scripts/slice-series.sh`,
`agent-system/extensions/core/scripts/tests/test-slice-series.sh`,
`agent-system/extensions/core/docs/guides/user-guide.md`,
`agent-system/extensions/core/context/standards/orchestrator-runtime-files.md`)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The source-store copies of `commands/slice.md` and `scripts/slice-series.sh` are
  byte-identical to the deployed `.claude/` copies right now (verified by hash), so the
  dispatch's line references hold against the live source store. (The deploy-freshness
  warning for extension `core` is real but does not affect these two specific files at this
  moment — verify again before editing, since a sibling task in this same orchestration cycle
  touches overlapping territory.)
- All three defects are confirmed exactly as described, with one additional finding: the
  command's own prose (STEP 4's proposal table, and the "visible-stack" / "What a later
  `/slice` does once a parent merges" sections of `user-guide.md`) already *documents* the
  intended stacked-base and re-derive-on-merge behavior — it is the one place (STEP 7, and the
  `status`/`build` base-resolution arms) that does not yet implement it. This is a
  documentation/implementation gap, not a design gap: the target behavior was already decided
  in prose terms, just never wired to the forge call or the drift check.
- Recommended resolution for all three "WHAT TO SETTLE" questions, with rationale, below.
  Research recommends answers; planning should treat them as strong defaults, not dogma.

## Context & Scope

Researched `commands/slice.md` (463 lines) and `scripts/slice-series.sh` (1070 lines) in the
source store, cross-checked against `scripts/tests/test-slice-series.sh` (1508 lines) for
existing fixture/assertion conventions, and against `docs/guides/user-guide.md`'s `/slice`
section for already-documented operator-facing intent. No web research was needed; this is a
closed, self-contained bash/markdown correctness problem.

## Findings

### Codebase Patterns

**Defect 1 confirmed — STEP 7 ignores the dependency base.** `commands/slice.md`'s STEP 7
(script lines are markdown, but the relevant block sits right after the heading `### STEP 7:
The open step`) unconditionally runs:
```
gh pr create --base <target> --head slice/<series_id>/<id> ...
glab mr create --target-branch <target> --source-branch slice/<series_id>/<id> ...
```
for *every* slice, GitHub and GitLab alike. But STEP 4's own proposal table already prints a
distinguishing `opens against` column per slice (`<target>` for an undependent slice,
`<target>, after a merges` for a dependent one) and the "visible-stack" narrative in both
`commands/slice.md` and `user-guide.md` explicitly describes "opening a dependent slice early,
against its one unmerged dependency's own branch" as a sanctioned mode. The base the open step
*should* use for a stacked slice is already a named concept in this record's own prose; only
the forge-call site never reads it.

**What is *not* yet documented anywhere**: what happens to an already-open request's base once
its dependency merges. Neither `commands/slice.md` nor `user-guide.md` describes a retarget
step — the existing "What a later `/slice` does once a parent merges" narrative
(`user-guide.md` line ~669) only covers re-deriving the slice's *content* and re-printing its
push line; it says nothing about the forge request's base field. This is new design, not a
gap-fill of existing intent.

**Defect 2 confirmed — `status` has no own-path content check.** `ss_cmd_status`
(`scripts/slice-series.sh` lines ~903-922) computes `rebuild_due` purely from
`current_base != rec_base` (a commit-identity comparison), where `current_base` is either
`SS_TARGET_COMMIT` (no unmerged deps) or the one unmerged dependency's recorded `.commit`. It
never re-examines the slice's own declared `paths` against the live work ref. The script
*does* already have the exact machinery needed to detect this: `ss_slice_diff_entries` and
`ss_overlay_slice_tree` (lines ~513-567) resolve a slice's own glob paths against
`SS_TARGET_COMMIT`/`SS_WORK_COMMIT` using the identical `:(glob)<glob>` pathspec construction
the builder uses, and `ss_slice_content_matches_target` (lines ~821-839) already implements the
general shape of "does this slice's built content match some other commit's content on this
slice's own paths" — it just compares against `SS_TARGET_COMMIT` (used for the `merged` test),
not against the live `SS_WORK_COMMIT`. The same primitive, pointed at `SS_WORK_COMMIT` instead
of `SS_TARGET_COMMIT`, is exactly defect 2's missing check: "does the slice's built commit's
content, on its own declared paths, still match what the live work ref holds for those same
paths?" A mismatch is own-path drift, independent of base movement.

Note that `SS_WORK_COMMIT` is already resolved *live* on every `status` call (via
`ss_resolve_work_ref_commit`, which does a fresh `git rev-parse` against `work_ref.name`) — the
live work-ref tip is already available at exactly the point this check would run; no new
resolution machinery is needed, only a new comparison.

**Defect 3 confirmed — and the existing suite already has a (mislabeled) regression
fixture for the genuine-diamond case.** `ss_cmd_build`'s `>= 2` arm
(`scripts/slice-series.sh` lines 749-754) and `ss_cmd_status`'s matching arm (lines 916-917,
which leaves `current_base` empty for 2+ unmerged deps, so `rebuild_due` can never fire from
that branch) both give up unconditionally. Critically,
`scripts/tests/test-slice-series.sh`'s existing case "a slice with two unmerged dependencies is
reported waiting and not built" (lines ~631-692) is *already* a genuine-diamond fixture:
`sliceC` depends on `sliceA` and `sliceB`, which are declared with `"depends_on": []` each —
i.e. no ancestor relationship between them. This is exactly the case that must *keep* refusing
under defect 3's fix; it is not a false positive to remove, only a message this record must
change to be *distinguishable* from plain `waiting` (its current assertion string
`^SLICE sliceC waiting unmerged_depends_on=sliceA,sliceB$` will need updating to whatever new
vocabulary planning settles on in point 4 below). The *missing* fixture is the dispatch's named
chain case: `a <- b`, with `c` declaring `depends_on: ["a","b"]` — this does not exist in the
suite today and must be added new.

**Base-resolution plumbing for defect 3 already half-exists.** The single-unmerged-dependency
arm (`build` lines 755-764) already resolves a dependency's commit from either `commit_for[dep]`
(freshly built this run) or the document's own recorded `.commit` field (built in an earlier
run) — exactly the lookup a multi-dependency ancestor test needs for each candidate. Extending
to N unmerged deps only requires: resolve each unmerged dep's commit via that same two-step
lookup, then pick the one commit (if any) that is a `git merge-base --is-ancestor` ancestor-of
(or equal to) itself is trivially true, so really: the one commit that has *every other*
candidate's commit as an ancestor. If no such commit exists, it's a genuine diamond.

**Repo-agnosticism and the static forge-call assertion are both easy to keep green.** The
suite's static assertion (lines 171-178) greps the *script* for push/checkout/switch/
merge/rebase/replay/gh/glab tokens outside its own header comment — a `base_slice` or
`current_base_slice` field computed and printed/persisted by the script is pure data, not a
forge invocation, so it does not trip this assertion. The forge call itself only ever lives in
`commands/slice.md`'s STEP 7, which is markdown, outside this suite's grep target entirely.

### External Resources

Not applicable — this is a closed, repository-internal correctness problem with no external
library or API surface.

## Recommendations

Addressing the dispatch's four "WHAT TO SETTLE" points, in order:

**1. Where the stacked base is derived: in the script, persisted on the document, at build
time — not recomputed in command prose.** `ss_cmd_build` already computes `parent` (the exact
base commit) for every slice it builds. Recommend it *additionally* persist which dependency
(if any) that commit came from — e.g. a new per-slice field `base_slice` (empty string when the
base is the target, else the chosen dependency's `id`) written alongside `commit`/
`base_commit`/`ref`/`state` in the same `jq` update that already fires per built slice. STEP 7
and STEP 6's "request to open" bullet then only ever *read* `.slices[].base_slice` from the
series document — never recompute the single-vs-multi-unmerged-dependency logic a second time
in markdown prose. This is the dispatch's own stated preference ("a base the script already
computes for build is the same base the open step needs") and it is backed by a concrete
mechanical gain: it also makes defect 1's regression case script-testable (assert
`base_slice` equals the expected dependency id or `""`), which the dispatch's own "Tests"
section requires, without needing to test markdown prose at all.

Because `status` is documented as never writing to the document, it should *not* persist a
"current" base_slice — but it already computes `current_base` (a commit) for the `rebuild_due`
comparison, and can print a parallel, non-persisted `current_base_slice=<id|->` field on its own
output line purely for an operator/STEP-6 to read. This gives STEP 6 everything it needs to
decide "the dependency just merged, so the already-open request's base must retarget" without
any new resolution logic of its own: when a slice's `state` is `open` (has a `request_url`) and
`status` reports `rebuild_due=yes` *because* its one previously-unmerged dependency's state
just flipped to `merged`, the recorded `base_slice` (non-empty) no longer matches the dependency
set, and the retarget is due. Concretely: STEP 6 detects this (comparing the persisted
`base_slice` against the live dependency state, exactly as it already detects `rebuild_due`)
and prints the fact, same as it already prints a bare `rebuild_due` line; it must **not**
retarget in STEP 6 itself.

**On the retarget call site**: recommend broadening STEP 7 to cover two forge-mutating actions
gated behind the same explicit "yes" — opening a new request (`gh pr create` / `glab mr
create`), and retargeting an already-open one (`gh pr edit <url> --base <target>` / `glab mr
update <url> --target-branch <target>`) — both still only reachable from an explicit operator
answer at STEP 6, never automatically. This keeps the existing, load-bearing invariant "only
STEP 7 invokes the forge" true in letter and spirit (STEP 6 only ever *prints* what is due, as
it already does for rebuild-due and stale-target cases) while giving the retarget a home. An
alternative — a new STEP 7b — is viable too; the constraint that matters is forge calls staying
behind one explicit per-invocation "yes" and in one documented place, not the specific step
number.

**2. Own-path drift: a separate, distinctly-named field, not folded into `rebuild_due`.**
The dispatch's own framing names the deciding fact directly: a caller's reaction to "your base
moved" (re-derive onto the new base) differs from its reaction to "your own paths moved"
(re-derive the same slice, same base, because new content landed on the work ref under paths
this slice already owns). STEP 6's existing "A rebuild due" bullet already re-runs
`build --only <id>` unconditionally for *either* cause — re-deriving is the correct action for
both — so collapsing them costs nothing operationally for STEP 6's own trigger logic. But
collapsing them *does* cost an operator (or a future caller) the ability to tell "the target
moved" from "the work ref grew" when reading a `status` line in isolation, which is exactly the
diagnostic clarity defect 2's own motivating case needed (21 files drifted silently, reported as
`rebuild_due=no`). Recommend: keep `rebuild_due` as the single trigger STEP 6 branches on
(`rebuild_due = (base moved) OR (own paths drifted)`), and add a second, read-only reported
field — e.g. `own_path_drift=yes/no` — so a caller that cares can distinguish cause from
effect. This matches the existing precedent of `merged` and `rebuild_due` already being
reported as separate fields on one `STATUS` line even though they interact (a merged slice's
`rebuild_due` is forced to `no` regardless of base movement).

**3. Comparison mechanism: reuse `ss_slice_diff_entries`'s own pathspec construction, compare
content not just names.** Recommend a new helper, e.g. `ss_slice_content_matches_work_ref
<id> <built-commit>` — structurally the mirror of the existing `ss_slice_content_matches_target`
(lines 821-839), but diffing `<built-commit>` against `SS_WORK_COMMIT` instead of
`SS_TARGET_COMMIT`, using the identical `:(glob)<glob>` pathspec list built from the slice's own
`.paths`. Reusing the *same* glob-to-pathspec construction the builder uses (rather than a
second, independent glob resolution) is exactly what the dispatch's constraint 3 requires — any
divergent glob semantics between the drift check and the builder is a false-positive generator
by construction. A content-based diff (`git diff --name-only <built-commit> <SS_WORK_COMMIT>
-- pathspecs`, non-empty means drift) is preferable to a tree-object-id comparison because it is
the same test shape `ss_slice_content_matches_target` already uses for the `merged` test, and
is restricted to the same slice-owned pathspecs rather than the whole tree.

**4. Vocabulary for the genuine-diamond sub-state.** Recommend keeping `waiting` for the
cases that remain genuinely blocked on an as-yet-unbuilt single dependency (the existing
`unmerged_depends_on=<dep>` message when that dependency's commit cannot yet be resolved,
lines 762-763 of `slice-series.sh`) and introducing a distinct word for the new,
irreducibly-ambiguous case — e.g. `SLICE <id> blocked ambiguous_base=<dep1,dep2,...>` — reserved
for exactly the case where 2+ unmerged dependencies exist and no single one of their resolved
commits is a `git merge-base --is-ancestor` ancestor-of every other. The resolvable-chain case
(`a <- b`, `c` depends on both) should not print `waiting` or `blocked` at all — it should
simply build, using the resolved tip (`b`) as `parent`, exactly as the existing single-dependency
arm already does. This means defect 3's fix is not "waiting gets a sub-state" so much as
"waiting (now) only ever means `>=2 unmerged deps with no resolvable tip`, replacing most of
what used to trigger it unconditionally" — the dispatch's own phrasing ("reported DISTINCTLY
from the resolvable chain case") is satisfied because the resolvable chain case no longer
reaches the waiting/blocked branch at all.

## Decisions

- The source-store files for this task (`commands/slice.md`, `scripts/slice-series.sh`,
  `scripts/tests/test-slice-series.sh`, all under `agent-system/extensions/core/`) are
  confirmed as the correct edit targets, and were byte-identical to the deployed `.claude/`
  copies at research time — re-verify this immediately before editing, since this research
  dispatch's own territory block names a concurrent sibling task (712/744-class) touching
  overlapping scripts this same orchestration cycle.
- The existing "two independent unmerged dependencies" test fixture in
  `test-slice-series.sh` (lines 631-692, `sliceC` depending on `sliceA`/`sliceB` with no edge
  between them) is a genuine diamond and should be *retained and relabeled* (its assertion
  string updated to the new distinct vocabulary), not replaced — it already covers exactly the
  "genuine diamond still refuses" regression case the dispatch's Tests section requires.
- Recommend persisting a new `base_slice` field on the series document (written by `build`)
  as the single source STEP 7 reads, rather than recomputing stacked-base logic in command
  prose; recommend a non-persisted `own_path_drift` field on `status`'s output line, separate
  from `rebuild_due`; recommend `waiting` narrowed to the single-unresolved-dependency case and
  a new `blocked ambiguous_base=...` phrase (or planning's own preferred wording) reserved for
  the genuine-diamond case.

## Risks & Mitigations

- **Risk**: persisting `base_slice` on the document changes its schema, which
  `scripts/slice-series.sh`'s own header comment documents field-by-field (lines ~96-109).
  **Mitigation**: the header comment must be updated in the same change; this is a pure
  additive field (empty-string default), so no existing consumer of the document breaks.
- **Risk**: broadening STEP 7 to also perform a `gh pr edit --base` / `glab mr update
  --target-branch` call is a second distinct forge *mutation*, not just a second invocation of
  the same call — a careless reading of "only STEP 7 invokes the forge" could be satisfied by
  routing this edit through STEP 6 instead (since STEP 6 already has the detection), which would
  violate the single-forge-call-site invariant in spirit even while not literally placing the
  call outside STEP 7's heading. **Mitigation**: planning should state explicitly, in the
  revised STEP 7 text itself, that it now covers two forge actions (open and retarget), both
  reachable only from an explicit operator "yes", so the invariant's enforcement (a human
  auditing "does anything outside STEP 7 call gh/glab") stays mechanically checkable by reading
  one heading.
- **Risk**: a drift check added to `status` that is too strict (byte-for-byte tree comparison
  including file-mode changes irrelevant to review) could report drift on cosmetic churn.
  **Mitigation**: mirror `ss_slice_content_matches_target`'s existing test shape exactly
  (`git diff --name-only`, not a full tree hash), which already tolerates this correctly for
  the `merged` test today.

## Context Extension Recommendations

- **Topic**: `/slice` stacked-series base resolution and own-path drift.
- **Gap**: `context/standards/orchestrator-runtime-files.md`'s existing row for the series
  document (and `docs/guides/user-guide.md`'s `/slice` section) document the *current*,
  defect-carrying behavior (STEP 7 always opens against `<target>`; rebuild only on base
  movement). Once this record's fix lands, both will need their prose updated to match —
  `user-guide.md`'s "What a later `/slice` does once a parent merges" paragraph in particular
  will need the new retarget behavior stated, since right now it describes only content
  re-derivation.
- **Recommendation**: planning/implementation should update `user-guide.md`'s `/slice`
  section and `slice-series.sh`'s own header-comment schema block in the same change that
  implements the fix, rather than leaving them to drift further from behavior — these are not
  new context files, just existing ones this task's own `file_scope` does not currently name
  (`docs/guides/user-guide.md` is outside the declared `file_scope`; flag this to planning as a
  likely scope addition).

## Appendix

- Search queries / commands used: `grep -n "unmerged_deps\|waiting\|base_commit\|rebuild_due"`,
  `grep -n "retarget\|pr edit\|mr update\|--base\b"`, `md5sum` comparisons between source-store
  and deployed copies of both subject files, targeted `sed -n` reads of
  `commands/slice.md` STEP 1-7 and the matching sections of `scripts/slice-series.sh`
  (`ss_cmd_build`, `ss_cmd_status`, `ss_overlay_slice_tree`, `ss_slice_diff_entries`,
  `ss_slice_content_matches_target`, `ss_resolve_target_commit`/`ss_resolve_work_ref_commit`),
  and `scripts/tests/test-slice-series.sh`'s existing two/three-dependency fixtures.
- References: `agent-system/extensions/core/commands/slice.md`,
  `agent-system/extensions/core/scripts/slice-series.sh`,
  `agent-system/extensions/core/scripts/tests/test-slice-series.sh`,
  `agent-system/extensions/core/docs/guides/user-guide.md`,
  `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md`.
