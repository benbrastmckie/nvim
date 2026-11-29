# Research Report: Task #716

**Task**: 716 - Exclude specs/ from every slice cut
**Started**: 2026-11-25T00:00:00Z
**Completed**: 2026-11-25T00:00:00Z
**Effort**: medium
**Dependencies**: 710 (partition slices from milestones, not diff), 711 (next/build --only) — both already landed
**Sources/Inputs**: - Codebase exploration (agent-system/extensions/core/scripts/slice-series.sh, commands/slice.md, context/standards/orchestrator-runtime-files.md, scripts/lib/specs-ignore-lib.sh, scripts/git-commit-scoped.sh), live repository git state, specs/state.json roadmap context, specs/.orchestration/slices/master-origin.json (live series document)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The repository already owns the exact primitive this task needs:
  `agent-system/extensions/core/scripts/lib/specs-ignore-lib.sh`'s `path_is_gitignored` /
  `specs_tree_is_gitignored`, index-aware `git check-ignore` wrappers already consumed by
  `git-commit-scoped.sh`'s V13 classification gate for precisely the same "is this path ignored,
  and therefore its absence from a diff/pathspec expected rather than an error" question. The
  implementation for 716 should reuse this library rather than invent a second mechanism.
- The dispatch's "CURRENT STATE" claim — "the root `.gitignore` carries a `/specs/` block, so
  nothing under specs/ reaches the difference against main at all" — does **not** match the
  live repository as verified directly (`git check-ignore`, and the project's own
  `specs_tree_is_gitignored` predicate both report NOT ignored; `git status` shows tracked
  `specs/**` files as `M` and new task directories as plain untracked `??`, not the silent
  absence an ignore rule would produce). This is flagged prominently below — see Findings,
  "Current-state discrepancy" — for the plan phase to account for explicitly.
- The scenario the task is built around is real and already self-documented as a known gap:
  `commands/slice.md` STEP 4 says outright, "(Until a declared `specs/` exclusion from this union
  lands, this defect list will be dominated by `specs/**` paths — expected at this point, not a
  break.)" Task 716 is the closure of that already-named gap, not a speculative future problem.
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md`'s "Fresh-Repo
  Default: Whole `specs/` Tree Ignored" section confirms the mechanism that produces the
  "untracked" state generically: a **different class of consumer repository** (one that never
  tracked `specs/`) gets a root-level `/specs/` gitignore block automatically from
  `init-specs.sh`. This nvim config repository is explicitly named there as "the reference case"
  for the opposite, always-tracked posture, and never receives that block. So the two-state
  problem the task describes is completely real across the agent-system's consumer-repo
  population — it just is not reproducible in *this* repo's checkout as it stands right now.
- Recommended mechanism: in `ss_check_assignment_and_globs`'s `glob_empty` branch (lines ~295-303
  of `slice-series.sh`), for a zero-hit `not_landing` glob only (never a slice's own glob), check
  `path_is_gitignored "$PROJECT_ROOT" "${g_pattern[j]}"` before refusing. If ignored, print a note
  and continue (no-op) instead of calling `ss_refuse`; otherwise refuse exactly as today. A quick
  live probe confirms `git check-ignore` treats a glob-suffixed string like `specs/**` as an
  ordinary candidate path and resolves it correctly against a parent-directory ignore rule, so
  `path_is_gitignored` can be called directly on the stored `not_landing` pattern string with no
  suffix-stripping needed.

## Context & Scope

Task 716 is a `meta` task whose declared `file_scope` is already narrow and precise:
`agent-system/extensions/core/scripts/slice-series.sh`,
`agent-system/extensions/core/commands/slice.md`, and
`agent-system/extensions/core/scripts/tests/test-slice-series.sh`. The owner's requirement:
`specs/` must be tracked on the work branch while being excluded from every slice/PR cut from it
— two states of the one tree that must both hold, plus a graceful transition between the
"interim: specs/ untracked" and "target: specs/ tracked" orders so that a `not_landing` glob
naming `specs/**` is a hard `glob_empty` refusal (exit 25) under the interim state and load-bearing
under the target state. The research scope was: (1) pin down exactly how and where the current
`glob_empty` refusal fires; (2) determine the actual current gitignore/tracking state of this
repository's `specs/` tree, since the task description asserts a specific current state; (3) find
any existing reusable mechanism for "is this path/tree gitignored" rather than re-deriving one;
(4) locate related, already-in-flight or already-landed work (`/slice` command family: tasks 710,
711, 714, 715, 717, and an unresolved sibling record about a durable `/slice --plan`) that this
change must stay consistent with.

No web research was needed or performed — this is an entirely internal, self-contained shell/git
mechanism with no external library or API surface.

## Findings

### Codebase Patterns

**The exact refusal site.** `agent-system/extensions/core/scripts/slice-series.sh`'s
`ss_check_assignment_and_globs` (lines 244-304) computes, for every glob declared either by a
slice's own `paths` or by the document's top-level `not_landing` array, how many diff paths it
matches (`g_hits[j]`). After classifying every diff path (assigned / in-two-slices / not-landing /
unassigned, exit 23/24 as appropriate), it loops over every declared glob a second time
(lines 295-303) and calls `ss_refuse 25 glob_empty ...` for any glob with zero hits — with one
message for a slice's own glob (`"slice '<id>' glob '<pattern>' matches zero paths..."`) and a
separate message for a `not_landing` glob (`"not_landing glob '<pattern>' matches zero paths..."`).
This is unconditional today: there is no distinction between "this glob is wrong" and "this glob
correctly names a known-ignored path that simply isn't in the diff right now."

**The reusable ignore-awareness primitive already exists.**
`agent-system/extensions/core/scripts/lib/specs-ignore-lib.sh` is a small, already-deployed
(`.claude/scripts/lib/specs-ignore-lib.sh` confirmed present) sourced-only library exposing
exactly two rc-based boolean predicates, both index-aware (a tracked path is never
misclassified as ignored):

- `specs_tree_is_gitignored <repo_root>` — `git -C <repo_root> check-ignore -q -- specs`
- `path_is_gitignored <repo_root> <path>` — same, for one arbitrary path

Its header states the fail-open contract explicitly (rc 0 = definitely ignored; anything else =
treat as not ignored), and its only current consumer is `git-commit-scoped.sh`'s V13
classification gate, around line 844-964, which answers the structurally identical question for a
different purpose: "a pathspec that `git add` silently dropped because it is gitignored — is that
an expected skip, or a real staging failure?" The integration pattern there is directly
transplantable:

```bash
# git-commit-scoped.sh, abbreviated
if source "${SCRIPT_DIR}/lib/specs-ignore-lib.sh" 2>/dev/null; then
  specs_ignore_lib_available=1
fi
...
if [ -n "$specs_ignore_lib_available" ] && path_is_gitignored "$root_resolved" "$p"; then
  # expected, non-failure classification
fi
```

`slice-series.sh` already resolves a `PROJECT_ROOT` (line 140, via `common_repo_root`,
overridable by `REPO_ROOT`) that is exactly the `repo_root` argument both library functions need,
so wiring this in needs no new root-resolution logic.

**`git check-ignore` behaves correctly on a glob-suffixed candidate string.** A live probe in this
repository, `git check-ignore -v -- 'specs/**'` and `git check-ignore -v -- specs`, both currently
report "not ignored" (exit 1, correctly reflecting the live tracked state — see below). This
confirms `check-ignore` treats a string like `specs/**` as an ordinary literal candidate path
(not as a shell glob to expand) and correctly resolves it against a parent-directory ignore rule
such as `/specs/`, because the candidate path textually falls under that directory. This means
`path_is_gitignored "$PROJECT_ROOT" "${g_pattern[j]}"` can be called directly on the stored
`not_landing` pattern string with no suffix-stripping or normalization step — a meaningfully
smaller change than it might first appear.

**`commands/slice.md` already names this exact gap.** STEP 4 (building the candidate series
document) computes `not_landing` as every diff path matched by no included slice's `paths` — "The
diff is a defect detector, never a partition source" — and its own prose already says: "(Until a
declared `specs/` exclusion from this union lands, this defect list will be dominated by
`specs/**` paths — expected at this point, not a break.)" Task 716 is the closure of this
already-acknowledged, already-named gap; it is not inventing a new concern.

**Existing test coverage for `glob_empty` on `not_landing`.**
`agent-system/extensions/core/scripts/tests/test-slice-series.sh` already has an assertion at
(approximately) line 230-232: "a not_landing glob matching zero difference paths refuses with
glob_empty, exit 25" — using a scratch `git init -q` repository (the test file's established
pattern: `mktemp -d`, `git init -q -b "$BRANCH_TARGET" "$d"`, built-up commits, then
`slice-series.sh check`/`build` invoked against the scratch repo). This existing case encodes
exactly the refusal behavior for a *non-ignored* zero-hit glob and must keep passing unchanged;
the new behavior needs an additional case using a scratch repo whose `.gitignore` actually ignores
the probed path, asserting the no-op/note outcome instead of a refusal. This gives the
plan/implementation phase a concrete, already-proven harness to extend rather than build from
scratch.

**Live series document, inspected directly.** The durable-but-gitignored runtime state
(`specs/.orchestration/slices/master-origin.json`, under the `**/.orchestration/` gitignore
pattern and therefore invisible to `git log`) currently declares
`"not_landing": ["specs/**"]`. Running the deployed `bash .claude/scripts/slice-series.sh check
specs/.orchestration/slices/master-origin.json` against the live repository right now produces
`REFUSED: ... path_unassigned: path '.claude-extensions.json' is not assigned to any slice and
does not match not_landing` (exit 23) — **not** `glob_empty`. This is additional direct evidence
that, as the repository stands today, the `specs/**` `not_landing` glob has plenty of matches
(the `specs/` tree is tracked, so it is well-represented in the diff) and the `glob_empty`
scenario described in the dispatch is not currently reproducible against this live document. The
`path_unassigned` refusal observed is an unrelated, pre-existing data-coverage gap in that
particular in-flight series document (a diff path the declared slice doesn't claim) and is not in
scope for this task.

**A sibling roadmap record independently corroborates the two-posture split.** A
`roadmap_milestones` description in `specs/state.json` for an unrelated-but-adjacent `/slice
--plan` proposal states, in its own "WHAT TO SETTLE" section: "specs/ is gitignored in some
deployed repositories and tracked in others, and a plan under specs/ is excluded from every slice
by the specs/ exclusion (716) -- which may be exactly right or exactly wrong depending on whether
the plan is itself a deliverable." This independently confirms the cross-repository population
genuinely splits between the two postures (matching `orchestrator-runtime-files.md`'s
documentation), and flags a real downstream dependency: whatever mechanism 716 builds will be
consulted by that later `/slice --plan` work when deciding where a durable plan file may safely
live. This record also places 716 inside a width-1-serialized batch alongside 710 (landed), 711
(landed), 714 ("request body", not yet started), 715 ("abandon", not yet started), and the
`/slice --plan` record itself — all sharing `commands/slice.md` and/or `scripts/slice-series.sh`.

**Central-errors evidence from other consumer repositories.** `specs/central-errors.jsonl`
contains several entries (e.g. `cen_1795178061663_129a7f` from `sf1-engine`, dated 2026-11-20)
stating plainly: "this repository's `.gitignore` blankets the entire `specs/` tree (a deliberate,
documented fresh-repo-default posture per `context/standards/orchestrator-runtime-files.md`,
unrelated to this task)" — and a `git-commit-phase.sh`-side note that a gitignored `specs/**` path
is silently dropped as a non-failure, "the same non-failure... behavior... already applies to
every other specs/** path." This is strong, independent, cross-repository confirmation that the
whole-tree-ignored posture is real, common, and already has an established non-failure handling
convention on the *commit* side (`git-commit-scoped.sh`'s V13 gate) that the *slice* side
(`slice-series.sh`) simply has not yet adopted the equivalent of.

### Current-state discrepancy (important for the plan phase)

The dispatch's "CURRENT STATE" section asserts: "the root `.gitignore` carries a `/specs/` block,
so nothing under specs/ reaches the difference against main at all." Direct verification against
the live repository at research time contradicts this specific claim:

- `grep -n specs .gitignore` and `grep -n specs specs/.gitignore` show no blanket `/specs/` or
  `specs/*` pattern anywhere (only narrow, specific ignores: `/specs/tmp/`, `.literature.db`,
  lock-file classes, `**/.dispatch/`, `**/.orchestration/`, etc).
- `git check-ignore -v -- specs/664_refresh_tmp_sweep_pass/` (and several other new, genuinely
  untracked task directories) returns exit 1 (not ignored) for every one tested.
- The project's own canonical predicate, sourced and called directly —
  `specs_tree_is_gitignored "/home/benjamin/.config/nvim"` — returns false (not ignored).
- `git status --porcelain` shows tracked `specs/**` files as ordinary `M` entries and new task
  directories as plain `??` (untracked-but-visible), which is the signature of "nothing has been
  `git add`ed yet," not of a gitignore rule (an ignored path would not appear in plain
  `git status` output at all without `--ignored`).
- No branch in this repository (including the in-progress `slice/master-origin/a` slice branch
  and the `slice` branch) carries a `/specs/` line in its `.gitignore`.
- No commit in this repository's history ever added a literal `/specs/` or `specs/*` pattern to
  `.gitignore` (checked via `git log -p -- .gitignore` across all refs).

Separately, the in-flight slice branch `slice/master-origin/a` (539 touched paths vs. `master`,
most of them under `specs/`) is itself direct, concrete evidence that `specs/**` paths are
currently abundant in a real diff against a real target — i.e., the repository's *actual* current
posture matches the task's described **target** state (tracked), not the described **interim**
state (untracked). It is possible the "interim" untracked state described in the dispatch existed
transiently in an uncommitted local edit (e.g. a trial `git rm -r --cached specs/` or a
since-reverted `.gitignore` edit) at the moment the live `glob_empty` refusal was actually hit, and
was reverted or re-tracked again before this research dispatch ran; the live series document still
carries `not_landing: ["specs/**"]` unchanged, so the "clearing" the task description refers to
cannot be independently located in any committed or currently-live artifact this research could
inspect (the durable series documents under `specs/.orchestration/slices/` are themselves
gitignored, so no git history exists for them even if they were edited and reverted). This does
not change the implementation requirement — the task is correct that both postures are real
possibilities and the mechanism must handle both — but the plan phase should not assume the
*current* checkout is presently in the "untracked" interim state, and should verify directly (as
above) rather than trusting the dispatch's current-state narrative at face value when writing
verification steps.

### External Resources

Not applicable — no external documentation, library, or API was consulted. This is a
self-contained internal shell/git mechanism; all relevant material lives in this repository's own
source store.

## Recommendations

1. **Reuse `specs-ignore-lib.sh`, do not reimplement.** Source it from `slice-series.sh` with the
   same guarded, non-fatal pattern `git-commit-scoped.sh` already uses (`source ... 2>/dev/null`
   plus a `declare -F`/availability flag), so a missing or stale deployed copy degrades to
   today's unconditional-refusal behavior rather than crashing the script. Call
   `path_is_gitignored "$PROJECT_ROOT" "${g_pattern[j]}"` only inside the `not_landing`-kind
   branch of the zero-hit loop (lines ~295-303) — never for a slice's own glob, where a zero-hit
   is always a genuine authoring mistake regardless of gitignore state.
2. **Degrade, don't silently vanish.** When a `not_landing` glob's zero-hit is explained by
   `path_is_gitignored`, print a note (parallel to the existing always-printed
   `not_landing_generated=...` line at `ss_cmd_check`, e.g. a new
   `not_landing_degraded=<pattern> (gitignored; zero matches treated as no-op)` line) rather than
   silently dropping it — the task description's own framing ("degrade to a no-op with a reported
   note rather than refusing the whole document") matches this. `ss_check_assignment_and_globs`'s
   counters (`SS_NOTLAND` etc.) stay untouched by this path since no diff path is affected; only
   the `glob_empty` refusal for that one glob is suppressed.
3. **No change to slice-glob `glob_empty` semantics.** Only the `not_landing`-kind branch should
   consult the ignore predicate. A slice's own `paths` glob matching zero diff paths remains an
   unconditional refusal exactly as today.
4. **Flip `.gitignore` only as the plan phase actually designs it, not pre-emptively here.** The
   task description states "Flipping the .gitignore is part of the work," but given the
   current-state discrepancy above, the plan should decide explicitly whether this task needs to
   *change* this repository's current (tracked) posture at all, or whether its scope is purely the
   general-purpose `glob_empty`-degrade mechanism that makes the untracked posture (whenever it
   occurs, here or in another consumer repo) safe. Given this repo is documented as "the reference
   case" for the always-tracked posture, deliberately switching it to the fresh-repo-default
   untracked posture would be a significant, separately-notable repository-level decision — confirm
   with the owner whether that switch is actually wanted for *this* repository, or whether the
   task's real target is the mechanism (which benefits every consumer repo, tracked or not)
   regardless of this repo's own current posture.
5. **Extend `test-slice-series.sh`, reusing its scratch-repo harness.** Add a case alongside the
   existing "a not_landing glob matching zero difference paths refuses with glob_empty, exit 25"
   assertion (~line 230-232): a second scratch repo whose `.gitignore` actually ignores the probed
   `not_landing` path, asserting `check`/`build` succeed (no refusal) and the new note is printed.
   Keep the existing non-ignored case passing unchanged — it is the control case proving the
   degrade path is conditional, not a blanket demotion of `glob_empty` to a warning.
6. **Document the per-glob scope of the new note line** in `commands/slice.md`'s STEP 4 refusal
   list (currently: `path_unassigned` / `path_in_two_slices` / `glob_empty` — regroup the paths),
   so an operator reading the printed proposal understands why a `not_landing` entry sometimes
   shows as degraded rather than causing a visible failure.

## Decisions

- No implementation decisions were made during this research pass (research is read-only); the
  recommendations above are proposals for the plan phase, not committed designs.
- Decision to flag, rather than silently correct, the current-state discrepancy: verified facts
  are reported with their exact evidence (git commands and their output) so the plan phase can
  make an informed call rather than inheriting an unverified premise.

## Risks & Mitigations

- **Risk**: the plan interprets "flip the gitignore" literally and switches this repository to
  the fresh-repo-default whole-`specs/`-ignored posture, which `orchestrator-runtime-files.md`
  explicitly calls out as losing all `specs/` git history durability going forward ("If specs/
  durability matters for a given repository, track it instead"). **Mitigation**: confirm with the
  owner at plan time whether the *mechanism* (safe `glob_empty` degrade) alone satisfies the
  requirement, independent of flipping this repository's own posture; the owner's own quoted
  statement ("I want specs/ to be tracked in my working branch, but untracked in any slice I
  submit as a PR") describes a **per-slice** exclusion outcome, which `not_landing` already
  achieves once `glob_empty` stops blocking it — it does not, on its face, require this
  repository's `specs/` tree to ever be gitignored at all.
- **Risk**: a guarded `source` of `specs-ignore-lib.sh` silently falls back to old behavior if the
  deployed copy is stale or missing, masking a real deploy-drift bug as "degrade unavailable,
  falling back to refuse." **Mitigation**: mirror `git-commit-scoped.sh`'s existing pattern
  exactly (it already solved this with an availability flag plus `declare -F` check) rather than
  inventing a new fallback convention; the redeploy step this task's dispatch already requires
  (`deploy-headless.sh`) keeps the deployed copy in parity.
- **Risk**: treating every zero-hit `not_landing` glob whose *literal text* happens to resolve
  under an ignored path as a no-op could mask a genuine typo in an otherwise-unrelated glob that
  coincidentally sits under an ignored directory. **Mitigation**: this is an inherent, accepted
  precision/recall tradeoff already made identically on the commit side by `git-commit-scoped.sh`
  V13; scope the new check narrowly (per-glob, not per-document) so only the specific zero-hit
  glob that is actually ignored degrades, and keep the printed note visible (not silent) so an
  operator reviewing the proposal table can still notice.

## Context Extension Recommendations

- **Topic**: `specs-ignore-lib.sh` indexing.
  **Gap**: `.claude/context/index.json` has zero entries for `specs-ignore-lib.sh` (confirmed by
  direct query: no `path` match for `"specs-ignore"`), even though it is already a live,
  consumed, documented library. `orchestrator-runtime-files.md` itself is indexed only under the
  generic `orchestration` topic, with no topic tag distinguishing its "Fresh-Repo Default" /
  gitignore-posture content from its other (ephemeral-file-tracking) content.
  **Recommendation**: once 716 lands and `slice-series.sh` becomes a second consumer of
  `specs-ignore-lib.sh`, add an index entry (or a topic tag on the existing
  `standards/orchestrator-runtime-files.md` entry) covering `specs-ignore`, `gitignore-posture`,
  or similar, so a future task reasoning about specs/-tracking posture across consumer repos can
  find this material by topic search rather than by already knowing the exact filename.

## Appendix

### Search queries / commands used

- `grep -rn "glob_empty\|not_landing\|exit 25" agent-system/extensions/core/scripts/slice-series.sh`
- `git check-ignore -v -- specs/664_refresh_tmp_sweep_pass/ ... specs/716_exclude_specs_from_every_slice_cut/`
- `bash -c 'source .../specs-ignore-lib.sh; specs_tree_is_gitignored "/home/benjamin/.config/nvim"'`
- `git log -p --all -- .gitignore | grep -nE '^[+-]/specs/$|^[+-]specs/\*|^[+-]/specs$'`
- `git diff --name-only master slice/master-origin/a | grep -c '^specs/'`
- `cat specs/.orchestration/slices/master-origin.json | jq '{series_id, not_landing, ...}'`
- `bash .claude/scripts/slice-series.sh check specs/.orchestration/slices/master-origin.json`
- `grep -rn "specs-ignore-lib\|path_is_gitignored\|specs_tree_is_gitignored" agent-system/extensions/core/scripts/git-commit-scoped.sh`
- `jq -r '.entries[] | select(.path | test("specs-ignore")) | ...' .claude/context/index.json`

### References

- `agent-system/extensions/core/scripts/slice-series.sh` (lines 1-407: header/exit-code table,
  `ss_check_assignment_and_globs`, `ss_cmd_check`)
- `agent-system/extensions/core/scripts/lib/specs-ignore-lib.sh` (full file)
- `agent-system/extensions/core/scripts/git-commit-scoped.sh` (lines ~840-970: V13 gate, the
  precedent integration pattern)
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` (lines 592-725:
  "Fresh-Repo Default: Whole `specs/` Tree Ignored" and "Verification")
- `agent-system/extensions/core/commands/slice.md` (STEP 4, lines ~201-269)
- `agent-system/extensions/core/scripts/tests/test-slice-series.sh` (scratch-repo harness,
  `glob_empty` assertions ~lines 221-232)
- `specs/.orchestration/slices/master-origin.json` (live, gitignored series document)
- `specs/state.json` (task 716's recorded `file_scope`; a sibling roadmap-milestone description
  independently corroborating the tracked/ignored posture split and ordering constraints)
- `specs/central-errors.jsonl` (cross-repository corroboration of the fresh-repo-default posture,
  entries `cen_1795178061663_129a7f` and others)
