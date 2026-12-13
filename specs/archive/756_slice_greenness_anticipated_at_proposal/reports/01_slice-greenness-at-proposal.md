# Research Report: Task #756

**Task**: 756 - slice_greenness_anticipated_at_proposal
**Started**: 2026-12-09T11:23:42Z
**Completed**: 2026-12-09T12:10:00Z
**Effort**: medium
**Dependencies**: shares write territory with tasks 748, 750, 752 (batch-serialized; see dispatch)
**Sources/Inputs**: Codebase read (commands/slice.md, scripts/slice-series.sh,
scripts/slice-greenness.sh, scripts/validate-artifact.sh, scripts/lib/verification-scope-lib.sh,
scripts/lib/batch-admission-lib.sh, scripts/git-commit-scoped.sh,
context/standards/repo-level-declarations.md, context/contracts/slice-greenness-check.md,
rules/git-workflow.md, scripts/tests/test-slice-series.sh)
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- Part (a)'s "unverifiable greenness" condition and part (b)'s "predicted-gate-status" condition
  are two DIFFERENT repo-declaration states, not one boolean: `closing_gate` absence is what
  actually produces `slice-greenness.sh`'s post-build exit-20 skipped report, while
  `project_gates` presence is what makes a NAMED, pre-build prediction possible via
  `coupled_generated_surfaces` trigger matches. A repository can have one declared and not the
  other; STEP 3/STEP 4's new reporting must distinguish all three states (neither declared / only
  `project_gates` declared / `closing_gate` declared), not collapse them into a single
  red/green/unverifiable flag.
- The per-slice prediction algorithm part (b) needs has no existing implementation anywhere in
  this codebase, but its two halves already exist as separate, proven primitives that only need
  composing: (1) `scripts/validate-artifact.sh`'s inline `_cgs_*` helpers already do exactly the
  "does this path set trigger this `coupled_generated_surfaces` entry, and is the generated path
  missing from the set" test, today at plan-acceptance time against a phase's `Files to modify`;
  (2) `verification_scope_project_gates` (`scripts/lib/verification-scope-lib.sh`) already reads
  each declared gate's `input_corpus` (a path-prefix list), today only for an advisory, non-
  computed listing inside `orchestrate-build-dispatch.sh`'s Batch Gate Deferral directive. Nobody
  currently intersects the two.
- Implementing (1) as a second, real consumer of the `_cgs_*` reader trips a promotion the
  declarations doc already names by name: `context/standards/repo-level-declarations.md`'s
  "Single-consumer inline-reader decision" paragraph records that a second consumer is "the
  recorded trigger to promote it to `scripts/lib/`" as `scripts/lib/coupled-surface-lib.sh` — an
  unclaimed filename today. This is not optional tidiness; the doc's own text treats the
  promotion as already decided, contingent only on a second caller existing.
- The per-slice concrete path data part (b) needs (which diff paths actually landed in which
  slice) is not exposed anywhere today: `ss_check_assignment_and_globs` in `scripts/slice-series.sh`
  computes exactly this internally but only emits aggregate counts (`SS_ASSIGNED`,
  `SS_UNASSIGNED`, ...), never a per-slice path list. STEP 4 does NOT need a new
  `slice-series.sh` subcommand (the script's header pins "SUBCOMMANDS (exactly six)" and the
  test suite asserts that count) to get this: STEP 4 already has both `git diff --name-status
  <target> ${work_ref}` and every slice's declared `paths` glob array in hand from its own
  existing "diff is a defect detector" step, so the glob-vs-concrete-path match
  (`ss_check_assignment_and_globs`'s own `[[ "$p" == ${pattern} ]]` idiom, line 384) can be
  re-run in command prose/a new library function without touching the script's subcommand
  surface at all.
- The independent STEP 4a deliverable (commit-the-plan-it-writes) has a direct, in-file
  precedent to copy: STEP 2.5's existing review-fix commit already uses
  `git-commit-scoped.sh` with an explicit single-file-list pathspec and **no** `--task`
  argument, and STEP 4b already mints a non-standard `--session-id "sess_slice_<series_id>"`
  literal for exactly the same "no task context" reason. STEP 4a's commit should follow both
  precedents verbatim, not invent a third convention.
- `rules/git-workflow.md`'s System Operations table has no row for a non-task-scoped `/slice`
  commit today, but the command file itself already uses the `slice:` scope prefix for exactly
  this class of commit (`slice: apply review fixes (<n> findings, <m> files)`, STEP 2.5) — so a
  new `slice: write plan <series_id>` / `slice: update plan <series_id>` message is a one-line
  extension of an already-live convention, not a new one.
- `batch-admission-lib.sh` already contains, verbatim, a layer-2 cause-guess for exactly the
  defect this independent deliverable closes: line 416's
  `"This is the declared slice_plan_dir; commit the division plan here, or discard it, before
  relying on a clean primary tree."` — corroborating that an uncommitted `slice_plan_dir` write
  is a known, already-named condition in this codebase, not a hypothetical.

## Context & Scope

This research covers three independently-scoped pieces of work, all editing
`agent-system/extensions/git/commands/slice.md` (and, for the first two, likely
`agent-system/extensions/git/scripts/slice-series.sh` and
`agent-system/extensions/git/scripts/tests/test-slice-series.sh`):

1. **Part (a)**: STEP 3/STEP 4 must state explicitly, at proposal time, when post-build
   greenness verification is unverifiable for this repository, instead of that only surfacing
   later as `slice-greenness.sh`'s exit-20 skipped report.
2. **Part (b)**: STEP 4's proposal table must report, per proposed slice, a predicted gate-status
   derived from `coupled_generated_surfaces` trigger matches against that slice's own assigned
   paths.
3. **The independent deliverable**: STEP 4a (`/slice --plan`'s terminal step) must commit the
   plan file it writes to `slice_plan_dir`, as its own scoped single-file commit, and stop
   telling the operator to commit something that commit already did.

The dispatch is explicit that none of `slice-greenness.sh`, its `check --only <id>` form, its
exit-20 report, the `verification_scope`/`coupled_generated_surfaces` schemas, or STEP 4's
existing four-armed prompt family are to be rebuilt — this record adds proposal-time reporting
over those, and (separately) closes one commit-timing leak in STEP 4a. Declaring
`verification_scope.project_gates` or `coupled_generated_surfaces` in any consumer repository is
explicitly out of scope here (that is a repo-local `/meta --local` act in the consuming
repository, not work this record does).

## Findings

### Codebase Patterns

**`verification_scope`'s two gate-bearing fields are read by different consumers with different
absence behavior, and this task's part (a)/(b) split tracks that distinction exactly.**
(`context/standards/repo-level-declarations.md` lines 140–324.)

- `closing_gate` (string, optional): a single shell command. `slice-greenness.sh` is its SECOND
  consumer (`verification_scope_closing_gate`, via `deploy-baseline-lib.sh`'s
  `deploy_baseline_command_snapshot`), and deliberately does **not** default to
  `verify-deploy.sh` on absence — it prints the named, reserved exit-20 skipped report instead
  (`context/contracts/slice-greenness-check.md`'s "The Skipped-No-Command Posture" section).
  This is exactly the post-build surfacing part (a) wants pulled forward to proposal time.
- `project_gates` (array, optional): each entry has `name`, `command`, `input_corpus` (path
  prefixes), `accepts_paths`. Read by `verification_scope_project_gates`
  (`scripts/lib/verification-scope-lib.sh:220-248`), consumed ONLY by
  `orchestrate-build-dispatch.sh`'s Batch Gate Deferral directive as a third, repository-specific
  narrowing form alongside `verify-touched.sh` and `verify-deploy.sh --only-gate`. This directive
  **never automatically matches** `input_corpus` against anything — it prints each declared
  gate's name/command/corpus and leaves the reader to judge reach
  (`orchestrate-build-dispatch.sh:1086-1102`: "Each is named with its own `input_corpus` so a
  reader can tell for itself whether it reaches what this phase touched"). `slice-greenness.sh`
  never reads `project_gates` at all.

**Consequence for this record**: "unverifiable" (part a) is governed by `closing_gate` alone,
because that is the only field `slice-greenness.sh`'s post-build check actually consumes.
"Predicted-red" (part b) is necessarily governed by `project_gates` alone, because that is the
only field carrying a per-entry `input_corpus` a trigger-matched `generated_paths` entry can be
tested against; `closing_gate` has no corpus to narrow by, so it can never itself be the subject
of a NAMED per-slice prediction — only of the coarser "declared or not" statement part (a) makes.
A repository can plausibly declare one without the other (e.g. several `project_gates` entries
and no single `closing_gate`, matching the BimodalLogic evidence in the dispatch, which named
four distinct gate commands — `lake exe mk_all --check`, `typst-sync-check.sh`,
`check-module-invariants.sh`, `readme-lint.sh` — not one). STEP 3/STEP 4's new reporting should
therefore render three states explicitly, not a single boolean:

| `closing_gate` | `project_gates` | What STEP 3/4 should say |
|---|---|---|
| absent | absent | Fully UNVERIFIABLE: no declared gate of either kind; `/slice` cannot predict or later confirm greenness for this repository at all. |
| absent | present (N entries) | Partially verifiable: no post-build whole-tree confirmation will run (exit-20 is still coming at STEP 5), but STEP 4's table can predict red/green per slice against the N declared project gates below. |
| present | either | Post-build confirmation WILL run at STEP 5/STEP 6 (today's behavior, unchanged); STEP 4's table additionally predicts against any declared `project_gates`, same as the row above. |

**The `coupled_generated_surfaces` schema and its one existing consumer are a template for part
(b), not a different mechanism.** (`repo-level-declarations.md` lines 77–129;
`scripts/validate-artifact.sh` lines 442–926.)

`coupled_generated_surfaces` entries (`trigger_glob`, `generated_paths`, `commit_blocking`,
`note`) answer "did the author declare this derived artifact?" by comparing a declared path set
against the schema, with bash `[[ path == glob ]]` matching (glob crosses `/`). Today's only
reader is an inline helper block in `validate-artifact.sh` (`_cgs_find_repo_root`,
`_cgs_resolve_repo_root`, `_cgs_load_entries_json`, `_cgs_entries`), consumed by exactly one
call site: a per-PLAN-PHASE loop that, for each phase's own `Files to modify` paths, checks every
declared entry for (1) at least one path matching `trigger_glob`, and (2) at least one declared
`generated_paths` member ABSENT from that same phase's path set — and if both hold, warns
(`validate-artifact.sh:886-925`). This is the identical shape part (b) needs, with "this phase's
`Files to modify` paths" replaced by "this slice's own assigned concrete diff paths."

The declarations doc states its own promotion trigger in so many words
(`repo-level-declarations.md:133-138`): "a second consumer is the recorded trigger to promote it
to `scripts/lib/`" (named target: `scripts/lib/coupled-surface-lib.sh`, confirmed unclaimed —
`ls .claude/scripts/lib/` has no `coupled-surface-lib.sh` or `coupled-generated*` file today,
only the structurally-analogous `derived-artifact-probe-lib.sh` and `verification-scope-lib.sh`).
Implementing part (b) as a second consumer (inside `slice-series.sh` or a new STEP-4-only helper)
is exactly the trigger condition this document already names — the plan should extract
`_cgs_*` out of `validate-artifact.sh` into that named library file, have `validate-artifact.sh`
source it (byte-identical behavior preserved), and have the new STEP 4 logic source it too.
Cross-extension sourcing of a core `scripts/lib/` file from the `git` extension's own scripts is
already an established pattern — `commands/slice.md`'s own STEP 1 already does
`source .claude/scripts/lib/batch-admission-lib.sh` and
`source .claude/scripts/lib/milestone-maturity-lib.sh`, both core-provided — so this is not new
architecture.

**No per-slice concrete path list is exposed by `slice-series.sh` today, and none needs to be
added as a new subcommand.** (`scripts/slice-series.sh` lines 13-15, 354-432.)

The script's own header pins `SUBCOMMANDS (exactly six; any other argument, including none, is a
named refusal)`, and `slice-greenness.sh`'s own contract doc independently states it is "never a
sixth subcommand" of this script — the project's convention is clearly to keep this script's
subcommand surface fixed and put new facilities in sibling scripts or in command prose instead.
`ss_check_assignment_and_globs` (lines 354-432) already computes, per concrete diff path
(`git diff --name-only -z "$SS_TARGET_COMMIT" "$SS_WORK_COMMIT"`), which single slice's `paths`
glob it matches (`[[ "$p" == ${g_pattern[j]} ]]`, line 384) — but only tallies this into aggregate
counters (`SS_ASSIGNED`, `SS_UNASSIGNED`, `SS_TWO`, `SS_NOTLAND`), never into a retrievable
per-slice path list. Two implementation shapes avoid adding a seventh subcommand:
- Extend `ss_cmd_check`'s own *printed output* with additional per-slice lines (output-line
  additions are not subcommand additions — `check` already prints multiple fixed lines today);
  or
- Compute the per-slice assignment directly in STEP 4's own command prose/bash blocks, re-running
  the identical glob-match idiom against the diff STEP 4 already captures
  (`git diff --name-status <target> ${work_ref}`, already named in the "diff is a defect
  detector" paragraph) and each slice's own `paths` array from the candidate document already in
  hand — no script change at all.

Either is consistent with the dispatch's "reporting over existing mechanisms, not a new gate, a
new refusal, or a new declaration schema" constraint; the second additionally avoids touching
`slice-series.sh` (explicitly on the must-not-rebuild list) altogether.

**STEP 4a's commit-the-plan fix has two exact precedents already living in the same command
file**, so no new calling convention needs to be invented:

- STEP 2.5 (`commands/slice.md:349-356`) already calls `git-commit-scoped.sh` with an **explicit
  file list of only the edited paths** and **no `--task` argument**, exactly the shape STEP 4a
  needs for its own single-file `<plan_dir>/<series_id>.json` pathspec — `/slice` never carries a
  task number, so `--task` (which gates `git-commit-scoped.sh`'s file_scope/contention checks
  against a *dispatching task*) is categorically inapplicable here, matching the git-workflow
  rule that `--task` is opt-in and "byte-identical to a caller that omits `--task` entirely" when
  omitted (`git-commit-scoped.sh` header comment).
- STEP 4b (`commands/slice.md:710-718`) already mints a non-standard, explicitly-justified
  `--session-id "sess_slice_<series_id>"` literal for its own `state-write.sh` call, with the
  comment "`state-write.sh` requires only that `--session-id` be non-empty ... a literal composed
  from the series identity needs no extra binary grant." The identical justification applies
  verbatim to STEP 4a's own `git-commit-scoped.sh --session` argument (which also only requires
  non-empty).

**`rules/git-workflow.md`'s System Operations table has no `/slice` row, but the `slice:` scope
prefix is already live in the same command file.** The table (`task {N}: {action}` for
task-scoped commits; `todo:`, `errors:`, `review:`, `sync:` for the four existing non-task-scoped
System Operations) has no entry for a slice-plan write. STEP 2.5's own commit message,
`slice: apply review fixes (<n> findings, <m> files)` (line 353), already establishes a `slice:`
scope prefix for a non-task-scoped `/slice` commit — a new `slice: write plan <series_id>` (fresh
write) / `slice: update plan <series_id>` (overwrite of an already-matched plan) message extends
this existing prefix rather than introducing a new convention. This also answers research
question (ii) from the dispatch: the convention is `slice: {action} {description}`, matching the
file's own documented `{scope}: {action} {description}` shape
(`rules/git-workflow.md`'s "Commit Message Format" section), with `slice` as `{scope}`.

**Research question (i) — fresh vs. overwrite**: STEP 4a's own prose already treats both paths
identically up to the write ("writes the approved candidate document to
`<plan_dir>/<series_id>.json`... On a re-run of an already-matched plan, this overwrites the same
path it was read from; on a fresh plan, this is a new file.") The leak (an uncommitted tracked
path in `slice_plan_dir`) is produced by BOTH paths equally — an overwritten-but-uncommitted plan
is exactly as dirty as a freshly-written one. The commit therefore belongs on both paths; nothing
in the admission-dirty-tree mechanics (`batch-admission-lib.sh`'s state-territory exclusion,
which explicitly excludes `slice_plan_dir`) distinguishes a fresh write from an overwrite.

**Research question (iii) — commit-failure disposition**: `rules/error-handling.md`'s "Non-
Blocking Errors" section lists "Git commit failures" under "Log and continue, report at end," and
the root `.claude/CLAUDE.md`'s own Error Handling section states "Git failures: Non-blocking
(logged, not fatal)." Every existing non-blocking git/write call in `commands/slice.md` itself
follows the identical idiom: print the failure and continue, never roll back a write that already
landed on disk (e.g. STEP 4b's `manage-topics.sh set ... || echo "Warning: ... (non-fatal)"`).
Applying that same posture here: the plan file genuinely IS on disk regardless of commit outcome
(the write precedes the commit attempt), so the "plan written `<path>`" line is true and should
print regardless of commit outcome — but a silently-swallowed commit failure would quietly
reintroduce the exact leak this deliverable exists to close, one step later and now unreported.
The commit failure must therefore be surfaced explicitly (a named warning line instructing the
operator to commit `<plan_dir>/<series_id>.json` by hand), not folded silently into the unchanged
success line.

**`batch-admission-lib.sh` already names this exact defect as a dirty-tree cause-guess.**
(`batch-admission-lib.sh:255-271`, `:413-416`.) `batch_admission_slice_plan_dir` resolves the
declared or default (`.slice-plans`) directory; the dirty-tree-warning renderer's layer-2
cause-guess for a path under that directory is literally: `"This is the declared
slice_plan_dir; commit the division plan here, or discard it, before relying on a clean primary
tree."` This corroborates the dispatch's "THE LEAK" narrative directly from source rather than
only from the cited external incident, and confirms `BATCH_ADMISSION_STATE_TERRITORY=("specs"
".claude-extensions.json" ".memory")` (line 145) indeed excludes `slice_plan_dir` by
construction, exactly as the dispatch's "ALTERNATIVE CONSIDERED AND REJECTED" paragraph assumes.

### Generated/Derived Companion Surfaces

None identified. `commands/slice.md`, `scripts/slice-series.sh`,
`scripts/tests/test-slice-series.sh`, and `context/standards/repo-level-declarations.md` are all
hand-authored; none of them is mechanically regenerated from another source, and none of the
edits this task anticipates (STEP 3/STEP 4 prose, an optional new `scripts/lib/coupled-surface-
lib.sh`, STEP 4a's commit call) touches a generator or a file any generator owns. One doc-only
staleness is worth flagging for the implementer, not a generated-surface defect: if part (b) is
implemented as a second consumer of the `_cgs_*` reader, `repo-level-declarations.md`'s own
"Single-consumer inline-reader decision" sentence ("It is implemented inline rather than
promoted ... because it has exactly one consumer") becomes stale prose in a hand-authored
standards doc and should be updated in the same change, not left to drift.

### External Resources

None consulted — this task is entirely internal-codebase research; no external documentation,
library, or API is implicated.

## Recommendations

1. **Part (a)**: render three explicit states (table above) at STEP 3 (a new printed, no-question
   line, parallel to the existing `bar` line) and/or as an addition to STEP 4's existing
   "No per-slice check ran..." sentence beneath the proposal table — reusing
   `verification_scope_closing_gate`/`verification_scope_project_gates`
   (`scripts/lib/verification-scope-lib.sh`, already sourced the same way STEP 1 sources
   `batch-admission-lib.sh`) and the exact phrase "no `verification_scope.closing_gate` declared
   in this repository" STEP 5 already uses, so the two surfacings (proposal-time and post-build)
   read as the same fact stated twice, not two different claims.
2. **Part (b)**: promote `validate-artifact.sh`'s inline `_cgs_*` helpers to
   `scripts/lib/coupled-surface-lib.sh` (the declarations doc's own named promotion target),
   source it from both `validate-artifact.sh` (unchanged behavior) and the new STEP 4 logic.
   Compute, per proposed slice, its concrete assigned diff paths by re-running
   `ss_check_assignment_and_globs`'s glob-match idiom against STEP 4's already-captured
   `git diff --name-status <target> ${work_ref}` and the slice's own declared `paths` — in STEP
   4's own prose/a new helper, not as a seventh `slice-series.sh` subcommand. For each slice,
   for each declared `coupled_generated_surfaces` entry whose `trigger_glob` matches an assigned
   path AND whose `generated_paths` are not fully covered by that same assigned-path set, test
   each missing `generated_paths` member against every declared `project_gates[].input_corpus`
   (prefix match); report the matching gate name(s) as predicted RED for that slice, with the
   triggering glob and missing generated path(s) named. A slice with no match predicts GREEN
   against the declared gates (never against `closing_gate`, which has no corpus to narrow by —
   see part (a)'s separate statement for that field). Add this as new printed row(s) in STEP 4's
   table/footer, never folded into or confused with the existing, unrelated `generated none
   declared; every path counts toward the bar` line (a different, already-shipped placeholder
   about bar-counting exemptions, not about greenness).
3. **STEP 4a commit fix**: call `git-commit-scoped.sh --message "slice: write plan <series_id>"`
   (or `"slice: update plan <series_id>"` on the overwrite path) `--session
   "sess_slice_<series_id>"` with an explicit single-file pathspec (`-- <plan_dir>/<series_id>.json`)
   and no `--task` argument, on BOTH the fresh-write and overwrite paths, immediately after the
   write and before the printed `plan written` line. On commit success, drop the "commit and
   review the plan" instruction's commit half, keeping "review the plan, or edit it and re-run
   `/slice --plan`". On commit failure, still print "plan written `<path>`" (true regardless) but
   append a named warning instructing the operator to commit that path by hand — never silently
   swallow the failure, which would reintroduce the leak one step later. Add the new row to
   `rules/git-workflow.md`'s System Operations table: `Write/update slice plan` →
   `slice: write plan {series_id}` / `slice: update plan {series_id}`.
4. Add `scripts/tests/test-slice-series.sh` (or a new sibling test file, if the predicted-status
   logic lands outside `slice-series.sh` entirely) coverage for: an undeclared repository
   (neither `closing_gate` nor `project_gates`) producing the UNVERIFIABLE statement; a
   `project_gates`-declared, `closing_gate`-undeclared repository producing a named predicted-RED
   row when a fixture `coupled_generated_surfaces` entry's `trigger_glob` matches a slice's
   assigned path and its `generated_paths` member falls outside that slice's own path set and
   inside a declared gate's `input_corpus`; and the STEP 4a commit fixture the dispatch's DONE
   WHEN names (`/slice --plan` followed immediately by a dirty-tree check finding `slice_plan_dir`
   clean).

## Decisions

- Part (a)'s "unverifiable" condition is governed by `closing_gate` alone; part (b)'s "predicted
  red" condition is governed by `project_gates` alone. The two must be reported as distinct facts
  (three-state table above), never collapsed into one boolean.
- The per-slice concrete-path computation needed for part (b) belongs in STEP 4's own command
  prose (or a new, non-`slice-series.sh` helper), not as a new `slice-series.sh` subcommand —
  the script's subcommand count is explicitly pinned at six and asserted by its test suite.
- STEP 4a's commit fires on both the fresh-write and overwrite paths, using the `slice:` scope
  prefix already established by STEP 2.5, no `--task` argument (matching STEP 2.5's own
  precedent), and the `sess_slice_<series_id>` session-id literal already established by STEP 4b.
- A STEP 4a commit failure never invalidates the already-true "plan written" line, but must
  produce an explicit, named warning — never a silent, Non-Blocking-Errors-style swallow that
  would hide the exact leak this deliverable closes.

## Risks & Mitigations

- **Risk**: implementing part (b) inline inside `commands/slice.md` prose (rather than as a
  tested library function) makes the DONE WHEN's test-suite coverage requirement awkward to
  satisfy, since command-file prose is not directly unit-testable.
  **Mitigation**: extract the predicted-gate-status computation into a small, testable shell
  function (in the new `scripts/lib/coupled-surface-lib.sh` or a sibling helper under
  `agent-system/extensions/git/scripts/`), with `commands/slice.md`'s STEP 4 prose only directing
  the invocation and the print format — mirroring how STEP 1 already delegates its own
  computations to `batch-admission-lib.sh`/`milestone-maturity-lib.sh` functions rather than
  inlining bash logic into the markdown.
- **Risk**: conflating `closing_gate` and `project_gates` in the new reporting (e.g. predicting
  red/green against `closing_gate` using `project_gates`' `input_corpus` matching logic) would
  misrepresent what `closing_gate`'s own post-build check actually verifies, since `closing_gate`
  has no `input_corpus` to narrow by.
  **Mitigation**: keep the two fields' statements textually and structurally separate in STEP
  3/STEP 4's output, per the three-state table in Findings above.
- **Risk**: a second, independent `_cgs_*` reader copy (rather than the promoted shared library)
  would silently diverge from `validate-artifact.sh`'s own fail-open/malformed-entry-dropping
  behavior over time.
  **Mitigation**: perform the promotion to `scripts/lib/coupled-surface-lib.sh` as part of this
  task rather than deferring it, since the declarations doc already names it as the correct next
  step once a second consumer exists.

## Context Extension Recommendations

None — this is a `meta` task; no new context-file gap was identified that existing docs
(`repo-level-declarations.md`, `slice-greenness-check.md`) do not already cover.

## Appendix

- Search queries/greps used: `coupled_generated_surfaces` (repo-wide), `verification_scope_project_gates`,
  `verification_scope_closing_gate`, `input_corpus` (in `orchestrate-build-dispatch.sh`),
  `slice_plan_dir`/`STATE_TERRITORY` (in `batch-admission-lib.sh`), `exactly six`/`SUBCOMMANDS`
  (in `test-slice-series.sh`), `claude-extensions.json`/`verification_scope` (in
  `test-slice-series.sh`).
- Files read in full or substantial part: `agent-system/extensions/git/commands/slice.md` (all
  1194 lines), `context/standards/repo-level-declarations.md` (lines 1-410),
  `context/contracts/slice-greenness-check.md` (full), `scripts/lib/verification-scope-lib.sh`
  (reader-function doc comments and bodies for `closing_gate`/`project_gates`),
  `scripts/validate-artifact.sh` (lines 440-945), `scripts/slice-series.sh` (header and
  `ss_check_assignment_and_globs`), `scripts/lib/batch-admission-lib.sh` (`slice_plan_dir`/state
  territory/dirty-warning cause-guess regions), `scripts/git-commit-scoped.sh` (header/usage/exit
  codes), `rules/git-workflow.md`.
