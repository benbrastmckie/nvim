# Research Report: Task #932

**Task**: 932 - Rewrite /slice around the two landing workflows, cut by commit range
**Started**: 2026-12-26T22:10Z
**Completed**: 2026-12-26T22:45Z
**Effort**: Large (2,356-line command + 4,067-line script + 5,676-line test suite)
**Dependencies**: 931 (complete) — see Findings for the explicit hand-off this task must honor
**Sources/Inputs**: Codebase (full read of `commands/slice.md`, `slice-landing-modes.md`,
`README.md`, structural read of `scripts/slice-series.sh` and `scripts/tests/test-slice-series.sh`,
`repo-level-declarations.md`'s `landing_lines`/`slice_plan_dir` sections,
`milestone-maturity-lib.sh` caller survey), task 931's own summary/plan artifacts, `state.json`
task record for 932
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **Task 931 left an explicit, named hand-off for this task**: its summary's Follow-ups section
  states verbatim that task 932 "rewrites `commands/slice.md`'s two work-ref-only lookup sites
  and its series-lock refusal text to consume `series-find` and the keyed `landing-mode`
  accessors this task lands; `slice.md` itself was deliberately not touched" by 931. This
  directly contradicts a literal reading of item 4's "script subcommands left with no caller go
  with them" as applied to `series-find` — that subcommand currently has **no caller** in
  `slice.md`, but the correct disposition is to **wire it in**, not remove it. This is the single
  most important correction this research surfaces.
- **Confirmed, independently**: for the four arms item 4 actually names (goal grain, prep-task,
  append, repair), removing them orphans **no `slice-series.sh` subcommand**. Every subcommand
  those arms call (`check`, `build --only`) is also the backbone of the surviving `--pr`/`--stack`
  workflows; the goal-grain machinery (`goal_maturity_*`) lives entirely in core's
  `milestone-maturity-lib.sh` and has no caller in `slice-series.sh` at all; the prep-task arm's
  external calls (`audit-task-proposals.sh`, `state-write.sh`, `manage-topics.sh`) are
  core scripts with many other callers. Item 4's final sentence is conditionally true but
  **vacuous for these four removals** — no in-scope subcommand becomes dead as a direct result.
- **`cut_commit` is already a mature, tested, grain-agnostic primitive** in `slice-series.sh`
  (ordering/ancestry refusals 37/38, mixed-mode refusal 39, immutability under re-cut, a
  dedicated tree-build primitive). Making commit-range the *default* grain is very likely a
  **command-text/drafting-logic change** (which boundaries to choose, including a new
  per-task-in-no-milestone case) more than a script-level change — the script does not care
  *why* a `cut_commit` was chosen, only that the chain is ordered and non-mixed.
- **A real architectural gap exists**: task 931 enables a `pr` series against one target and a
  `squash` series against a *different* target from the same work ref to coexist (this is exactly
  the DONE WHEN scenario). But `slice.md`'s STEP 1 and STEP 2 both detect "the" in-flight series
  by **work-ref-only** matching, before any target is chosen — a single-match assumption that
  breaks once two per-target series can coexist. The repo's own `landing_lines` declaration
  (`repo-level-declarations.md`) is the mechanism that makes resolving this tractable: it gives a
  finite, named set of `(remote, branch)` pairs to probe with `series-find --work-ref --target`
  rather than a single ambiguous scan.
- The milestone-maturity refusal ladder, the bar/`over_bar_reason` machinery, and the STEP 6
  reviewer-pool/body-gate/eligibility-selection apparatus are the largest removable/shrinkable
  blocks by line count; a rough tally of the named-for-removal sections totals in the
  1,000–1,300 line range in `commands/slice.md` alone, consistent with (if slightly under) the
  description's own ~1,700-line estimate once narrative prose around each is included.
- `scripts/tests/test-slice-series.sh` carries **95 grep-based static assertions against
  `commands/slice.md`'s own text** (STEP labels, bullet wording, flag names). This is the
  dominant cost driver for the test-file edit, independent of any script-level change: every
  renumbered STEP or reworded bullet in the command risks breaking a static-text test, not just a
  behavioral one.
- The "measured case" (sapience-app, 2026-12-26: three tasks in no milestone, 41+7+9 commits
  ahead of `dev`) is a claim about a different repository's live state at task-authoring time and
  **cannot be independently verified from this repository** — see Risks & Mitigations.

## Context & Scope

Task 932 asks for a ground-up simplification of `/slice`, re-centering it on exactly two
operator workflows (`--pr` and `--stack`), with commit-range (`cut_commit`) division as the
default instead of path-grain (`narrow`) division, a sharply reduced prompt surface ("one
proposal, one approval" plus "one question before requests are opened"), the demotion of the
milestone-maturity admission refusal to an advisory note, the bar becoming purely informational,
and the removal of arms (goal grain, prep-task, append, repair) the two workflows do not need —
provided research confirms they have no other caller. Research was scoped to: read the full
current `commands/slice.md` (2,356 lines), the `slice-landing-modes.md` contract, the
`README.md`, the structural shape of `slice-series.sh` and its test suite, and to verify (via
`grep`/caller survey) every claim in item 4 about "no caller" before the plan treats it as
settled. Research explicitly did **not** attempt to design the new drafting algorithm, the
consolidated single-question UX, or the resolved STEP numbering — those are plan-phase
judgment calls, flagged below as open questions.

## Findings

### Codebase Patterns

**Current structure of `commands/slice.md` (2,356 lines), by STEP, with what each does and
whether it is named for removal/change:**

| Section | Lines (approx) | Disposition per task description |
|---|---|---|
| Vocabulary / Usage / flag parsing | 1–187 | Mostly kept; `--pr`/`--stack` resolution stays, `--plan`/`--skip-review` semantics are the ones item 3 says to flip (review pass "kept behind a flag" — currently default-ON with an opt-out flag) |
| STEP 1: resolution, reconcile, landing-mode resolution, admission (goal/milestone maturity ladder) | 105–408 | The goal/milestone maturity ladder (254–373) and its STOP-deferral wiring are what item 3 downgrades to a printed note; the landing-mode "series" source (154–163) is one of the two work-ref-only lookup sites task 931 names |
| STEP 2: target prompt, in-flight-series detection, carve-out (zero/one/stale/more-than-one) | 412–556 | The carve-out (499–556) exists only to route *around* the milestone refusal — removing the refusal removes the carve-out's reason to exist. The in-flight-series detection (417–432) is the second work-ref-only lookup site task 931 names |
| STEP 2.5: review-and-revise pass | 559–650 | Kept, but item 3 asks its *default* to flip to off (flag-gated) |
| STEP 3: bar line + greenness line | 652–701 | Bar becomes "anything but a printed figure" — i.e. drop the OVER marker/`over_bar_reason` UX, keep (or simplify) the one printed line |
| STEP 4: proposal drafting (milestone-grain path-grain default, goal-grain branch, commit-cut branch), `check`, triggers (A)/(B), proposal table, response handling | 705–1301 | The **goal-grain branch** (892–928) is removed outright (item 4). The **milestone-grain path-grain-is-default** structure inverts: commit-range becomes default, `narrow`-based path-grain becomes on-request. The existing commit-cut branch (853–890) is the closest analog to the new default and is reused/generalized, not invented from scratch |
| STEP 4a: `--plan` terminal step | 1393–1456 | Not explicitly named for removal; its role narrows once the carve-out it used to unblock is gone (open question below) |
| STEP 4b: prep-task arm | 1274–1391 | Removed (item 4) |
| STEP 4c: append arm | 1458–1545 | Removed (item 4) — "a re-cut on the same line does the job" |
| STEP 4d: repair arm | 1547–1606 | Removed (item 4) — same rationale |
| STEP 5: on approval, `--stack` builds whole series, `--pr` builds whole series, item 1's append/repair/continuation/refusal classification | 1609–1860 | Item 1's four-way classification (1634–1686) exists to route into STEP 4c/4d; removing those arms likely collapses this to "check passes → write and build; check refuses → print and stop" |
| STEP 6: continue step — append-ready-milestone offer, eligible-to-open multi-select, reviewer-pool assembly, per-slice body gate, reviewer question, stack-mode landing push, merge-up, rebuild-due, greenness, CI tracker, base-retarget | 1863–2141 | The single largest block (≈280 lines). Item 2's "one question before requests are opened" requires collapsing the current 3 separate question surfaces (which slices to open / per-slice body approval / per-slice reviewer pick) into one. The append-ready-milestone offer bullet (1882–1899) partially overlaps with STEP 4c's removal and needs a replacement path if a re-cut cannot be driven from `/slice`'s own continue step |
| STEP 7: open/retarget, the only forge-write step | 2144–2213 | Kept — this is the mechanism that actually opens requests for `--pr` |
| Closing narrative sections (visible stack/re-derive, one-invocation-one-target, hand-authored plans, Agent Restrictions) | 2215–2357 | Narrative explaining removed arms (D9's repair exception, append-vs-continuation) needs matching edits once STEP 4c/4d text is gone |

**`cut_commit` is a mature script-level primitive, not something to build from scratch.**
`slice-series.sh` already validates (at `check`/`build` time): no mixing of `cut_commit` and
`paths` in one document (exit 39), ordering/ancestry of a `cut_commit` chain (exits 37/38),
immutability of a locked slice's `cut_commit` under re-cut (same footing as `paths`), and has its
own commit-cut tree-build primitive (`ss_cut_commit_tree`). This machinery is wholly
grain-agnostic — it does not know or care whether a `cut_commit` came from "a milestone's last
touching commit" or "a task's last touching commit." This strongly suggests the heavy lifting for
item 1 ("division by commit range is the default... one per completed milestone and one per
completed task for work in no milestone") is a **command-text drafting-logic problem**
(how to choose and order the boundary commits, generalizing the existing milestone-only
commit-cut branch at `slice.md:853-890` to also walk completed, no-milestone tasks) rather than a
`slice-series.sh` change. No existing helper resolves "a single task's own last-touching commit"
the way `milestone_maturity_member_file_scope` + the git-log walk already resolves it for a
milestone's member union — but the per-task case is simpler (the task's own recorded
`file_scope`, no union needed), so the same walk-and-intersect pattern generalizes directly.

**No existing predicate enumerates "completed tasks not in any milestone."** An analogous,
already-live mechanism exists for *open* tasks (`## Open tasks in no batch` in
`roadmap-integration.sh`/`roadmap-format.md`: `active_projects[]` minus
`roadmap_milestones[].batches[].task_ids` membership), but nothing today does the completed-task
equivalent across both `active_projects` (status `completed`, not yet archived) and
`specs/archive/state.json`'s `completed_projects`/`archived_projects` arrays. This is new
derivation logic the plan needs to design (membership test: a task id in neither any milestone's
`task_ids` nor its `done_ids` union, status completed in either live or archived state).

**Confirmed by caller survey — no `slice-series.sh` subcommand is orphaned by removing the four
named arms:**
- `goal_maturity_candidate`/`goal_maturity_evaluate`/`goal_maturity_member_groups` live in
  `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` (**core**, outside this
  task's EDIT TARGETS) and have exactly one live caller anywhere in the repository:
  `commands/slice.md`'s STEP 1/STEP 4 goal-grain prose. `slice-series.sh` itself contains **zero**
  references to "goal" at all. Removing the goal-grain branch deletes prose only; the core lib
  functions become unreferenced-by-`/slice` but are explicitly out of this task's EDIT TARGETS
  (left in place, untouched, with their own standalone test coverage in
  `test-milestone-maturity-lib.sh`).
- The prep-task arm's external calls (`audit-task-proposals.sh`, `state-write.sh`,
  `manage-topics.sh`) are core scripts with many other live callers
  (`commands/task.md`, `commands/review.md`, `skill-fix-it`, `skill-spawn`, etc.) — removing
  STEP 4b's call site orphans nothing.
- Append (STEP 4c) and repair (STEP 4d) call only `check` and `build --only` — the two most
  heavily used subcommands in the surviving workflows. `ss_check_locked_slice_paths`'s D9
  superset-by-deletion-only allowance (the script-level rule that makes a "repair" admissible at
  all) is a general correctness invariant independent of STEP 4d's guided UI; it has no reason to
  be removed from the script even though the guided command-text arm around it is removed — "a
  re-cut on the same line does the job" reads most naturally as: the generic
  approve-then-write-and-build path already produces the same outcome `check` already allows,
  without a bespoke prompt.
- `slice-series.sh`'s actual subcommand set (`check`, `narrow`, `build`, `status`, `next`,
  `defer`, `abandon`, `reconcile`, `merge-up`, `landing-mode`, `series-find`) is unchanged by
  these four removals — none of the four reaches a subcommand no retained workflow also reaches.

**`series-find` and the keyed `landing-mode get/set --work-ref --target` forms currently have NO
live caller in `commands/slice.md` — but this is the opposite of orphaned code.** Task 931's own
plan/summary explicitly built these as the intended mechanism for task 932 to consume, and its
summary's Follow-ups section states this in so many words (quoted in the Executive Summary).
`repo-level-declarations.md`'s `landing_lines` declaration (a repo-authored array of
`{id, remote, branch, mode}` entries) is the companion piece: it gives `series-find`/keyed
`landing-mode get` a `source=declared` resolution step and gives `slice.md` a **finite, named set
of targets to probe** instead of an ambiguous single work-ref-only scan. The two work-ref-only
lookup sites task 931 names are: STEP 1's "series" source for landing-mode resolution
(`slice.md:158-163`) and STEP 2's in-flight-series detection for the target-prompt candidate set
(`slice.md:417-432`). Both currently assume **at most one** in-flight series per work ref; task
931's own per-line model allows **one per target**, and the DONE WHEN criterion for this task
(`--stack` against a second line while a `pr` series is in flight on a first) is exactly the case
that breaks the current single-match assumption.

**`scripts/tests/test-slice-series.sh` couples heavily to `commands/slice.md`'s literal text**,
not just to `slice-series.sh`'s behavior. The suite resolves `commands/slice.md` as a fourth
"subject" (`CMD`) alongside the three scripts, and contains 122 references to `"$CMD"` with 95
actual `grep`-against-`$CMD` static assertions (checking exact STEP labels, bullet wording,
flag names, `allowed-tools` content). Keyword density against features named for
removal/change: `slice_grain` (9), `STEP 4b` (24), `STEP 4c` (8), `STEP 4d` (4), `prep task`/
`create prep task` (14), `over_bar` (36), `STEP 2.5` (31). This is the dominant source of
test-file churn for this task — most of it is about keeping static text-assertions synchronized
with the rewritten prose, independent of whatever genuinely new script behavior (if any) the
commit-range default needs.

**The bar is already fully non-gating at the script level.** `ss_check_bar`'s own doc comment
states exit code 28 (`over_bar_no_reason`) is "RETAINED, EMITTED BY NOTHING" — an over-bar slice
has never refused `check` or `build`; it is reported per-row only. Item 3's "the bar as anything
but a printed figure" is therefore a pure **command-text/UX simplification** (drop the
`over_bar_reason` field's "adjust bar"/"OVER: <reason>" dance from the proposal table and the
`revise` response arm), not a script-behavior change, though `over_bar_reason` as a schema field
could still be dropped from `slice-series.sh` if the plan decides the script should stop
accepting/rendering it at all.

**The milestone-maturity refusal is a library-level predicate used well beyond `/slice`.**
`milestone_maturity_evaluate`/`milestone_maturity_candidates` are also called by
`orchestrate-suggest-next-batch.sh` and `orchestrate-conclusion-roadmap.sh` — this confirms the
underlying readiness predicate itself is correctly out of scope (core, used elsewhere); only
`/slice`'s own *consumption* of it (as a hard STOP with a carve-out escape) changes to an
advisory, non-blocking printed note, consistent with item 3's framing ("a guard that only blocks
local, reversible work").

### External Resources

Not applicable — this is a pure internal-codebase architecture task with no external library or
API surface. No web research was performed; everything needed was already in this repository's
own code, tests, and prior-task artifacts.

### Generated/Derived Companion Surfaces

None identified. `commands/slice.md`, `slice-series.sh`, `test-slice-series.sh`,
`slice-landing-modes.md`, and `README.md` are all hand-authored source files with no generator
that derives one from another. (`.claude/` itself is a deploy artifact regenerated from this
source store per `rules/source-store-deploy-boundary.md`, but that is the standing deploy
mechanism, not a per-task companion-surface coupling.) `index-entries.json`/
`.claude-extensions.json` line-count fields are regenerated by `deploy-headless.sh`'s pipeline
(confirmed by task 931's own summary, which needed exactly this reconciliation) — any file this
task edits that carries a `line_count` entry will need the same redeploy-and-reconcile step task
931 already performed, not a hand edit.

## Recommendations

- Treat task 931's Follow-ups note as a **binding part of this task's scope**, not merely
  background: the plan should explicitly wire `series-find --work-ref --target` and the keyed
  `landing-mode get/set --work-ref --target` into STEP 1 and STEP 2's two named lookup sites,
  resolving the multi-landing-line coexistence gap identified above, before — or as part of —
  the broader simplification. This is likely a prerequisite for the DONE WHEN scenario to even be
  possible, not an independent nice-to-have.
- For STEP 1/STEP 2's in-flight-series detection once target is not yet known: iterate
  `batch_admission_landing_lines` (each declared `(remote, branch)` pair) plus any free-entry
  target a prior series was built against, probing each with `series-find --work-ref <ref>
  --target <remote>/<branch>`, rather than a single ambiguous glob-and-match. A repository
  declaring no `landing_lines` at all degrades to the current single-match behavior by
  construction (the declaration's own fail-open guarantee), so this does not regress an
  undeclaring repository.
- For the commit-range default, generalize the existing milestone-only commit-cut branch
  (`slice.md:853-890`) rather than inventing new script-level machinery: walk the work ref's
  first-parent history once, partition it at (a) each ready/completed milestone's own last
  touching commit (reusing `milestone_maturity_member_file_scope`'s existing union-and-walk
  pattern) and (b) each completed, no-milestone task's own last touching commit (the task's own
  `file_scope`, no union needed), in commit order, and declare one `cut_commit` slice per
  resulting range. `slice-series.sh`'s `check`/`build` already validate the resulting chain's
  ordering/ancestry for free.
- Confirm, at plan time, whether `--plan`/STEP 4a survives as a general "write a division for
  later review" feature independent of the carve-out it used to unblock, or whether it is also
  removed as scope beyond "the two workflows" STEP 5 restates. The task description's item 5
  ("the command text documents the two workflows end to end") and the line-count target both
  point toward trimming it, but DONE WHEN does not mention `--plan` either way — this is a
  genuine open question, not a settled removal.
- Collapse STEP 5 item 1's append/repair/continuation/refusal four-way classification once STEP
  4c/4d are gone: the likely correct replacement is "run `check` on the fresh draft; on success,
  write and build; on refusal, print it and point at `abandon` as the escape" — i.e., let the
  script's own structural invariants (D9 immutability, `cut_commit` ordering) do the gatekeeping
  that the guided arms used to narrate.
- For STEP 6's "one question before requests are opened": the plan needs to decide what happens
  to per-slice reviewer assignment and per-slice body-gate review once they can no longer each be
  their own question. Plausible resolutions include: a single multi-select "which of these
  ready slices should open now" question with no per-slice reviewer/body sub-prompts (reviewer
  assignment and body review become hand-managed on the forge afterward), or retaining the body
  print-and-display (no question) while collapsing only the selection and reviewer-pick into one
  combined question. This research did not find a basis in the current code for picking one over
  the other — flag as a plan-level design decision.
- Verify the `--stack`-mode "stack-mode landing push" bullet in STEP 6, and the "A merged
  marking"/"A declared-but-unbuilt slice"/"A rebuild due" bullets, survive the simplification
  largely as-is: none of them depend on goal grain, prep-task, append, or repair, and all are
  needed by the retained `--stack` workflow's own continuation story.

## Decisions

- Confirmed (not merely asserted) that removing the goal-grain, prep-task, append, and repair
  arms orphans no `slice-series.sh` subcommand — see Findings for the caller survey. Item 4's
  "script subcommands left with no caller go with them" clause is correct in form but has no
  actual target among these four removals.
- Confirmed `series-find` and the keyed `landing-mode` forms are the opposite case: they are
  pre-built, caller-less infrastructure task 931 explicitly left for this task to wire in, not
  dead code to remove. This report treats wiring them in as in-scope for 932's plan, per task
  931's own stated hand-off.
- Did not attempt to resolve the open design questions listed under Recommendations (STEP 4a's
  fate, the shape of STEP 6's single consolidated question, the exact new-default drafting
  algorithm's pseudocode) — these require judgment calls the plan phase is better positioned to
  make with the full line-count/complexity trade-off in view, not facts research can settle.

## Risks & Mitigations

- **The "measured case" (sapience-app, 2026-12-26) cannot be verified from this repository.** It
  describes a different repository's state at the time this task's description was written. Per
  this dispatch's own "Recorded Starting Position" note, no claim in the description has been
  independently re-verified against live external state. Mitigation: treat the specific figures
  (41+7+9 commits, three tasks) as illustrative motivation for item 1's design, not as a fact the
  plan or implementation needs to reproduce or check against; the actual acceptance test is the
  DONE WHEN clause, which is checkable entirely within this repository.
- **Static-text test coupling is the largest underestimated cost.** 95 `grep`-against-`$CMD`
  assertions in `test-slice-series.sh` will break on STEP renumbering or bullet rewording
  independent of any genuine behavior change. Mitigation: budget plan/implementation phases
  assuming most of the test-file diff is mechanical re-synchronization of these assertions, and
  sequence the command-text rewrite and the test-file update together rather than as separable
  phases.
- **The multi-landing-line coexistence gap (STEP 1/STEP 2's work-ref-only lookups) is a
  pre-existing latent bug, not something task 932 introduces.** If the plan treats wiring in
  `series-find`/keyed `landing-mode` as optional polish rather than a prerequisite, the DONE WHEN
  scenario (a `--stack` series against a second line while a `--pr` series is in flight on the
  first) may not actually work end-to-end. Mitigation: sequence this wiring early in the plan,
  not as a trailing cleanup item.
- **`--plan`'s disposition is genuinely ambiguous from the task description alone.** Removing it
  without being asked would be scope beyond what was requested; keeping its full current
  complexity (re-identification/suffix allocation, the hand-authored-plan narrative) without
  updating it to match the new carve-out-free admission model risks leaving stale prose that
  references a mechanism (the carve-out) that no longer exists. Mitigation: the plan should state
  an explicit decision on `--plan` rather than leaving it implicit, and either trim its narrative
  to match the new admission model or make and justify a removal call.
- **The new default commit-range drafting logic touches a boundary-detection algorithm this
  research did not fully specify** (exact git-log walk order, interaction with `narrow`'s
  existing deletion/rename placement rules when path-grain is requested on top of a
  commit-range-first world). Mitigation: the plan phase should write out the new default
  drafting algorithm in full pseudocode/step form before implementation, treating the existing
  milestone-only commit-cut branch (`slice.md:853-890`) as the base to generalize rather than
  starting from a blank page.

## Context Extension Recommendations

- **Topic**: Per-landing-line in-flight series resolution.
- **Gap**: `context/contracts/slice-landing-modes.md` documents what each landing mode pushes and
  under what grant, but does not document *how* `/slice` is meant to resolve "which in-flight
  series, if any, exists for this work ref" once more than one landing line can coexist — that
  design lives only in task 931's own plan/summary artifacts and the `landing_lines`
  declaration's doc comments in `repo-level-declarations.md`, not in a durable contract a future
  reader of `slice-landing-modes.md` alone would find.
- **Recommendation**: once task 932 implements the `series-find`/keyed-`landing-mode` wiring,
  add a short section to `slice-landing-modes.md` (an edit target of this task already) stating
  the resolution order a multi-landing-line-aware `/slice` invocation uses to find "the"
  in-flight series before a target is chosen — closing the gap this research found between the
  contract document and the mechanism task 931 actually built.

## Appendix

**Search queries / commands used**:
- Full `Read` of `commands/slice.md` (both halves, 2,356 lines total).
- Full `Read` of `context/contracts/slice-landing-modes.md` and `README.md`.
- `grep -n` structural scans of `scripts/slice-series.sh` for subcommand dispatch
  (`ss_main`/`ss_cmd_*`), `cut_commit` handling, `ss_check_bar`/`over_bar_reason`,
  `ss_check_locked_slice_paths`, `series-find`/`landing-mode` implementations.
- `grep -rln`/`grep -rn` caller surveys for `goal_maturity_candidate`/`goal_maturity_evaluate`/
  `goal_maturity_member_groups`, `milestone_maturity_evaluate`/`milestone_maturity_candidates`,
  `audit-task-proposals.sh`, `slice-series.sh` (from outside the git extension),
  `pg_series_pinned_commit`, `series-find`, `landing_lines`, across `agent-system/` and `specs/`.
- `grep -c`/`grep -n` keyword-density scans of `scripts/tests/test-slice-series.sh` for
  `"$CMD"`, `slice_grain`, `STEP 4b/4c/4d`, `prep task`, `over_bar`, `STEP 2.5`,
  `skip-review`.
- `jq` reads of `specs/state.json` (task 932's own record: dependencies, `dependency_rationale`,
  `file_scope`) and `specs/archive/state.json` (shape of `archived_projects`/
  `completed_projects`).
- Read of task 931's own summary (`specs/931_slice_per_line_series_mode_and_milestone_state/
  summaries/01_per-line-series-and-milestone-landing-summary.md`) for its Follow-ups section.

**Key references**:
- `agent-system/extensions/git/commands/slice.md` (current, 2,356 lines)
- `agent-system/extensions/git/scripts/slice-series.sh` (4,067 lines; subcommand dispatch at
  `ss_main`, line ~3985)
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` (5,676 lines; `$CMD` subject
  resolution near the top of the file)
- `agent-system/extensions/git/context/contracts/slice-landing-modes.md`
- `agent-system/extensions/git/README.md`
- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` (goal_maturity_* functions;
  out of this task's EDIT TARGETS)
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` (`landing_lines`,
  `slice_plan_dir` declarations)
- `specs/931_slice_per_line_series_mode_and_milestone_state/summaries/
  01_per-line-series-and-milestone-landing-summary.md` (the explicit hand-off to this task)
