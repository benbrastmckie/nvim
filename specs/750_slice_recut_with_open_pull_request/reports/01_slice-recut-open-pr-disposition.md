# Research Report: Task #750

**Task**: 750 - Slice recut with open pull request
**Started**: 2026-12-09
**Completed**: 2026-12-09
**Effort**: medium
**Dependencies**: territory-serialization edge onto the sibling record covering
`agent-system/extensions/git/commands/slice.md` and
`agent-system/extensions/git/scripts/tests/test-slice-series.sh` (batch candidate, not a logical
prerequisite)
**Sources/Inputs**:
- `agent-system/extensions/git/scripts/slice-series.sh` (full read, 1280 lines)
- `agent-system/extensions/git/commands/slice.md` (STEP 1-7 and the closing sections, full read)
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` (grep survey + targeted reads)
- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` (header/doc-comment read)
- Codebase grep across `agent-system/extensions/` and `specs/` for prior art on this exact gap
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- `/slice` has no code path today that can change an already-in-flight series' slice definitions
  at all — confirmed by tracing STEP 2 -> STEP 5 -> STEP 6 -> `abandon`. This is a harder finding
  than "an open slice can be silently invalidated by a recut": recutting a live series while
  *anything* is pushed/open is currently a structural dead end, not a handled-badly case.
- The dead end: `/slice` (no flag) approving a fresh proposal for the same `(work_ref, target)`
  pair refuses at STEP 5 item 1 (Decision D8) because
  `specs/.orchestration/slices/<series_id>.json` already exists, and directs the operator to
  `slice-series.sh abandon` on it; `abandon` itself unconditionally refuses (exit 33,
  `abandon_open_request`) the moment any slice carries a `request_url` or a resolvable remote
  ref. Neither refusal message is aware of the other, so the operator is told to do something
  that will itself refuse, with no named escape offered.
- `scripts/slice-series.sh build` (and therefore STEP 6's "rebuild due" remedy) does **not**
  special-case `state: "open"` or `state: "pushed"` — only `state: "merged"` is skipped in the
  build loop (`agent-system/extensions/git/scripts/slice-series.sh:837`). An open/pushed slice
  whose base moves is already, by existing design, silently re-overlaid and its ref force-moved
  by compare-and-swap, with the operator told to `--force-with-lease` push the result
  (`commands/slice.md:985-992`, `:1078-1089`, the "re-derive, never rebase" section). This is an
  **existing, already-shipped precedent** for tolerating an open PR's commit being superseded —
  but it exists only for the base-moved case (a dependency merging), never for a change to the
  slice's own declared `paths`.
- The "already-merged prefix stays excluded from a fresh cut" half of the task's DONE WHEN is, on
  inspection, **already satisfied by two independent, already-built mechanisms** that need
  documenting/testing rather than building: (1) a merged slice's content is physically part of
  `target`'s tip once merged, so any future `target..work_ref` diff never surfaces those paths
  again; (2) the milestone-grain drafter (`commands/slice.md` STEP 4) skips every milestone whose
  `progress.status == "closed"`, and the milestone-maturity library's own design note states that
  status is set only after the merge lands (`milestone-maturity-lib.sh:34-38`). Neither mechanism
  needs new code; what is missing is an explicit regression test exercising a *second* `/slice`
  pass after a real merge to prove the exclusion holds for a recut, not just for the original cut.
- The genuinely open design question is narrower than the full task title suggests: it is not
  "can a re-cut happen at all" (today it structurally cannot, full stop, once anything is open)
  but "what should the disposition be once someone wants one" — and that choice has a direct,
  compliance-relevant knock-on for `abandon`'s refusal test, detailed in Decisions below.

## Context & Scope

**What was evaluated**: the current, as-deployed behavior of `/slice` and
`scripts/slice-series.sh` with respect to a series that has at least one slice in `state: "open"`
(a pull request has been opened against it) or `state: "pushed"`, when the operator wants the
series re-cut — either because a fresh `/slice --plan` draft disagrees with the live series'
grouping, or because the operator directly re-approves a proposal for the same `(work_ref,
target)` pair. The three originally reported review-stack-prepare.sh defects named in this
dispatch's grounding section are out of scope here and were not re-examined; that script is
confirmed absent from the live tree (`find` below).

**Constraints honored**:
- No destructive action was taken against the repository; this is a read-only research pass.
- `/slice` is user-only and must never close, reopen, or push to a pull request itself — any
  disposition recommended below preserves that: every remedy sketched routes through either a
  read-only forge query (the same class of call STEP 2 already makes to list the operator's own
  open PRs) or an explicit operator-typed follow-up (`/please push ... --force-with-lease`,
  closing the PR by hand), never a forge write performed by this command.
- Edits, when this record reaches an implement phase, belong in the source store
  (`agent-system/extensions/git/`), never under a deployed `.claude/**` tree — confirmed via
  `.claude-extensions.json`'s `.extensions.git.source_dir` resolving to
  `agent-system/extensions/git` on this machine.

```
$ find agent-system -iname "review-stack-prepare.sh"
(no output)
```

## Findings

### Codebase Patterns

**The six subcommands and their state awareness** (`scripts/slice-series.sh:9-59`, header
comment, cross-checked against each `ss_cmd_*` function body):
- `check`/`build` share one validation entry point (`ss_cmd_check`'s functions, reused by
  `ss_cmd_build`) that is purely structural — every difference path assigned to exactly one slice
  or `not_landing`, no cycle, bar measured per row. None of these five checks reads `.state` at
  all; `state` is consulted only inside `ss_cmd_build`'s per-slice loop
  (`scripts/slice-series.sh:830-920`), where the *only* branch on it is
  `if [ "$state" = "merged" ]; then echo "... already merged; skipped"; continue; fi`
  (`scripts/slice-series.sh:836-840`). `proposed`, `built`, `pushed`, and `open` all fall through
  to the same overlay-and-compare-and-swap path, unconditionally.
- `status` reports per-slice facts (`local_ref`, `remote_ref`, `merged`, `rebuild_due`,
  `own_path_drift`, `base_slice`, `base_state`, `open_deferred`) but performs no git resolution
  that would gate a rebuild on `state` either — `rebuild_due` is computed purely from base drift
  and own-path content drift (`scripts/slice-series.sh:1084-1090`), independent of whether the
  slice is `built`, `pushed`, or `open`.
- `abandon` is the one subcommand that *does* gate on state-adjacent facts, but via two different
  signals, not the `state` field itself: a non-empty `request_url`, or a resolvable
  `refs/remotes/<remote>/slice/<series>/<id>` ref (`scripts/slice-series.sh:1160-1172`). Both
  refusals use the same exit code (33, `abandon_open_request`) and message shape, and there is no
  override flag of any kind — confirmed by reading the full function
  (`scripts/slice-series.sh:1147-1190`) and by grep (`grep -n "force" scripts/slice-series.sh`
  returns only the `--force-with-lease` *string the command tells the operator to type*, never an
  internal flag name).

**Where a live series' slice definitions could change, traced end to end**:
1. STEP 2 (`commands/slice.md:230-236`) detects an in-flight series for the current work ref by
   live `git rev-parse` comparison and, when found, lists it **first** as `continue <series_id>`,
   which skips straight to STEP 6. STEP 6 never re-derives slice groupings; it only reports
   `status` and reacts to `merged`/`rebuild_due`/retarget-due facts already described above.
2. STEP 4's plan lookup (`commands/slice.md:383-399`) operates on `<plan_dir>/*.json` — a
   directory distinct from `specs/.orchestration/slices/`, the durable series location. A `--plan`
   re-run (STEP 4a, `commands/slice.md:741-757`) writes only to `<plan_dir>/<series_id>.json` and
   explicitly **STOPs**: "writes no document under `specs/.orchestration/slices/`, calls neither
   `next` nor `build`, creates no refs." So revising and approving a plan while a same-identity
   series is already in flight cannot, by itself, touch the live series — the updated plan sits
   inert until some later `/slice` invocation acts on it.
3. The only remaining route to STEP 5 (the step that would actually write
   `specs/.orchestration/slices/<series_id>.json`) is choosing a *non-continue* target at STEP 2.
   Because `series_id` is derived from `(work_ref, target)` only
   (`commands/slice.md:765-766`, "allocate a `series_id`... never a task number"), choosing the
   same target that the in-flight series already uses reproduces the identical `series_id`. STEP
   5 item 1 then finds the path already exists and refuses by name (Decision D8,
   `commands/slice.md:766-772`), printing the existing `status` and directing the operator to
   `abandon`. If any slice in that series is `pushed`/`open`, `abandon` refuses too (exit 33), as
   established above. **No subcommand and no command step provides any way past this**: there is
   no `build --force`, no `abandon --force`, and no merge-the-new-plan-into-the-live-series
   operation anywhere in the script or the command prose.

This confirms the task's "THE GAP" framing needs a slight sharpening for whoever plans the fix:
the gap is not primarily about *consequences* of a recut (though those exist too, via the
unconditional-rebuild finding above) — it is that recutting while anything is open is currently
refused with no actionable remedy at all, which is itself the more pressing defect to name and
fix, ahead of (or alongside) deciding what a permitted recut should preserve.

**The one already-shipped precedent for invalidating an open commit**: the base-moved rebuild
path. `commands/slice.md:985-992` ("A rebuild due") has `/slice` re-run
`build --only <id>` unconditionally for *any* slice `status` reports `rebuild_due=yes` for —
including one that is already `open` — then print `/please push <remote> slice/<series>/<id>
--force-with-lease` (force, because it was already pushed). `commands/slice.md:1078-1089` names
this explicitly as the accepted cost of a "visible stack" (opening a dependent early, against its
own unmerged dependency): "after the dependency merges, every already-pushed dependent is rebuilt
on the new base and needs one further typed `--force-with-lease` push." This establishes, as
already-accepted product behavior, that an open PR's commit *can* be silently superseded locally
and the operator told to force-push the correction — but only ever for a *base* change, never for
a change to a slice's own declared `paths`/membership. `own_path_drift`
(`scripts/slice-series.sh:1074-1090`) detects drift in the *content* at a slice's existing,
unchanged glob set (e.g. someone edited a file the slice already claims) — it has no way to
detect that the glob set itself was redeclared, because by the time `status`/`build` run, the
loaded document's `.paths` for that id already IS whatever was last written; nothing compares it
against a "previous" paths list, because the schema records no history (confirmed: the
`no-record-versioning-in-deliverables.md` project rule and the series schema's own field list in
`scripts/slice-series.sh:106-135` carry no such field, and none should be added per that rule).

**The already-merged-prefix exclusion is pre-existing, on two independent paths**:
1. Git-level: `target`'s resolved commit is read live every invocation
   (`ss_resolve_target_commit`, `scripts/slice-series.sh:274-289`), and a merged slice's paths are
   by definition already present at that tip (that is what "merged" means under the content-based
   test, `ss_slice_content_matches_target`, `scripts/slice-series.sh:930-949`). Any later
   `git diff --name-only <target> <work_ref>` therefore never re-surfaces those paths — there is
   nothing for a fresh cut to assign them to, and no defect-path fold would catch them either
   (they are not in the diff at all).
2. Milestone-level (for the default `slice_grain == "milestone"` drafter only): STEP 4's drafter
   explicitly `skipping every entry whose progress.status is closed`
   (`commands/slice.md:415-416`), and `milestone-maturity-lib.sh:34-38`'s design-decision comment
   states the closing convention is applied only "after the merge" — i.e. by the time a milestone
   could recut-collide with a merged slice, that milestone's own status has already flipped to
   `closed` and the drafter will not propose a slice for it again.

Both mechanisms are structural, not something this record needs to build. What is missing is
test coverage proving it for the *recut* scenario specifically (a second `/slice` pass after a
real merge, not just the single-pass assertions the current suite runs) — see Recommendations.

### External Resources

None consulted. This is a self-contained internal-tooling question with no external library or
API surface; no web search was performed.

### Generated/Derived Companion Surfaces

None identified. `scripts/slice-series.sh` and `commands/slice.md` are both hand-authored source
files in `agent-system/extensions/git/`; the deployed `.claude/` mirror is a pure copy (no
generator transforms it), and `specs/.orchestration/slices/*.json` / `<plan_dir>/*.json` are
runtime data this script itself writes, not build artifacts with a separate owning generator.

## Decisions

No implementation decisions were made during this research pass — this dispatch is `phase:
research` and the task's own DONE WHEN clause defers "the disposition is defined and implemented"
to a later plan/implement phase. The following observations are presented as decisions that *need
making*, each framed so a planner can adopt one option without further investigation:

1. **Whether an open/pushed slice's grouping can change at all.** Recommend: **no** — preserve
   the existing "re-derive, never rebase" ethos (`commands/slice.md:1091-1095`) by extending it
   one notch: a slice's declared `paths` become immutable the moment it first reaches `pushed`.
   Only its *content at those same paths* and its *base* may still change (both already handled
   today — own-path-drift rebuild and base-moved rebuild respectively). A recut may freely
   redivide anything still `proposed`, and must leave every `pushed`/`open`/`merged` slice's
   `paths` byte-for-byte as recorded. This is the option that requires the least new mechanism and
   extends an already-accepted precedent rather than inventing a new risk class.
2. **What the operator is told when a recut would conflict with an open slice.** Recommend:
   replace Decision D8's current refusal (`commands/slice.md:766-772`, "refuse by name... direct
   the operator to STEP 6's abandon") with a refusal that **names the specific blocking
   slice(s) and their `request_url`s directly**, and states plainly that `abandon` will also
   refuse while any of them stay open — rather than two refusals the operator must chain together
   themselves to discover the dead end. This is a prose/behavior change to STEP 5, not a schema
   change.
3. **Whether `abandon`'s refusal should ever become escapable, and how.** This is the one decision
   with real design weight, flagged here rather than resolved: `abandon` refuses purely on local
   evidence (`request_url` non-empty, or a resolvable remote-tracking ref) and never queries the
   forge to see whether that PR is, in fact, already closed or merged by content elsewhere. Two
   concrete options for the plan phase to choose between:
   - **(a) Read-only forge reconciliation**: before refusing, `abandon` (or a new, narrowly-scoped
     subcommand) queries the PR's live state via `gh pr view <url> --json state` /
     `glab mr view <url>` (read-only — the same class of call STEP 2 already makes to list the
     operator's own open PRs) and treats a `CLOSED`/`MERGED` result as clearing the refusal for
     that slice. This keeps the "operator closes PRs by hand" invariant intact (nothing here
     closes anything) while letting `/slice` catch up once they have.
   - **(b) No reconciliation; operator-asserted local override**: add an explicit,
     separately-named override (e.g. `defer`'s own pattern of a narrow, auditable field flip)
     that the operator must invoke only after confirming by hand that the PR is closed. Weaker
     than (a) because it trusts an assertion the tool could have verified cheaply, but avoids any
     new forge-read dependency inside `abandon`'s refusal path.
   Recommend (a) on the grounds that STEP 2 already performs an equivalent read-only forge query
   in the same command, so no new capability class is introduced — but this is presented as a
   recommendation for the plan phase to confirm, not a decision made here.

## Recommendations

1. **Fix the dead end first** (Decision 2 above): rewrite STEP 5 item 1's refusal message in
   `commands/slice.md` to name the specific `pushed`/`open` slice(s) and state the `abandon`
   consequence up front, so the operator is never sent to a second command that will itself
   refuse with no escape named. This is the smallest, lowest-risk fix and is valuable independent
   of whichever reconciliation option (3a/3b) the plan phase picks.
2. **Lock a pushed/open slice's `paths` field** (Decision 1 above) by adding a new structural
   check — alongside `ss_check_assignment_and_globs`, not inside it — that, given the existing
   durable document at the candidate's own `series_id` path (when one exists), refuses any
   candidate whose `pushed`/`open`/`merged` slice ids have a `paths` array differing from the
   durable document's recorded one. This reuses the existing refusal convention (one named reason,
   one exit code) rather than inventing a new error-reporting shape.
3. **Pick and implement one of options 3a/3b** for `abandon`'s reconciliation, then re-enable the
   STEP 5 -> `abandon` path for the now-closed case. Option 3a is the one this report recommends,
   contingent on the plan phase re-confirming the forge-read is acceptable inside `abandon`
   (today a read-only, no-mutation call; `allowed-tools` for `commands/slice.md` already grants
   `Bash(gh:*)`/`Bash(glab:*)`, so no new tool grant is needed — confirmed by reading the
   frontmatter at `commands/slice.md:3`).
4. **Add suite coverage, in `scripts/tests/test-slice-series.sh`, using the existing
   `assert_refusal`/`status_field` helper conventions already in that file**, for:
   - A candidate document whose `pushed`/`open` slice redeclares different `paths` than the
     durable document at the same `series_id` is refused by the new check in Recommendation 2.
   - `build`'s current (and, per Decision 1, intentionally unchanged) behavior of rebuilding an
     `open` slice on `rebuild_due`, so a future change cannot silently narrow that already-shipped
     base-move precedent without a visibly failing test.
   - A second `check`/`build` pass, after a slice is marked `merged`, against a *freshly drafted*
     document for the same `(target, work_ref)` pair, asserting the merged slice's paths are
     absent from `diff_total` — the regression test for the "already-merged prefix stays excluded"
     half of the DONE WHEN clause that today has no dedicated recut-shaped test (only within-one-
     document `merged` detection is currently asserted, per the grep survey of
     `test-slice-series.sh` lines 1492-1503 and the `rebuild_due`-area tests around lines 999-1025).
   - A static prose check in the same file (following the file's own established pattern of
     grep-based assertions against `commands/slice.md`, e.g. the STEP 4b boundary-sentence check
     near that file's end) that the rewritten STEP 5 refusal text from Recommendation 1 actually
     names the blocking slice and the `abandon` consequence, so the prose fix cannot silently
     regress once implemented.
5. For the plan phase: record whichever decisions from the Decisions section above are adopted
   using the next free decision letter in this feature's own sequence. A grep for `D[0-9]+`
   across both `commands/slice.md` and `scripts/slice-series.sh` at authoring time of this report
   found the set `{D2, D3, D4, D5, D7, D8}` already in use (no `D1`/`D6`/`D9` occurrence in either
   file under that exact pattern) — re-run the same grep at plan time rather than trusting this
   count, since this is itself a carried figure from this research pass:
   `CARRIED-UNVERIFIED: this report's own grep, re-run at plan time`.

## Risks & Mitigations

- **Risk**: locking a `pushed`/`open` slice's `paths` (Recommendation 2) could make a genuinely
  necessary correction (e.g. a milestone's `file_scope` was wrong and the PR should never have
  claimed those paths) impossible to fix except by closing and reopening the PR by hand.
  **Mitigation**: this is the deliberate, narrow cost of the recommended disposition — it trades
  a rare manual-reopen cost for never silently invalidating review content without an explicit,
  named refusal. The alternative (silently allowing a `paths` change under an open PR) risks an
  operator force-pushing content a reviewer never saw, with no refusal at all to stop it.
- **Risk**: Option 3a (read-only forge reconciliation inside `abandon`) adds a network-dependent
  code path to a subcommand that was previously pure-local; a forge outage or auth failure would
  need a defined degrade (fail closed to today's refusal, most likely) rather than a hang or an
  ambiguous partial state. **Mitigation**: this is exactly the kind of fail-open/fail-closed
  choice the plan phase should pin down explicitly before implementing 3a; flagged here as an
  open question, not resolved.
- **Risk**: the sibling record sharing write territory on `commands/slice.md` and
  `scripts/tests/test-slice-series.sh` (the batch note in this dispatch) could land conflicting
  edits to the same STEP 5/abandon prose or the same test file region if implemented out of
  sequence. **Mitigation**: the dispatch's own territory note already prescribes serialization
  within one `/orchestrate` batch rather than exclusion — honor that at plan/implement time rather
  than re-deciding it here.

## Context Extension Recommendations

- **Topic**: the `/slice` recut-while-open disposition itself.
- **Gap**: no `context/` file documents the state-machine interaction between `slices[].state`
  and a recut; the only authoritative source today is the prose in `commands/slice.md` plus the
  script's own header comment, both of which this report had to trace by hand across several
  hundred lines to reconstruct the dead end described above.
- **Recommendation**: once Decisions 1-3 are implemented, add a short subsection to
  `commands/slice.md`'s own "The visible stack and re-derive, never rebase" section (rather than a
  new standalone context file) naming the `paths`-immutability rule for `pushed`/`open`/`merged`
  slices alongside the existing base-move precedent it now sits beside — keeping the one place
  that already documents "what /slice silently redoes to an open PR" complete, instead of
  splitting that narrative across two files.

## Appendix

**Search queries / commands used**:
- `find agent-system -iname "review-stack-prepare.sh"` (confirmed absent)
- `grep -n "open\b" agent-system/extensions/git/commands/slice.md`
- `grep -n "rebuild_due\|force-with-lease" agent-system/extensions/git/commands/slice.md agent-system/extensions/git/scripts/slice-series.sh`
- `grep -n "abandon_open_request\|state.*open\b" agent-system/extensions/git/scripts/tests/test-slice-series.sh`
- `grep -on "D[0-9][0-9]*" agent-system/extensions/git/commands/slice.md | cut -d: -f2 | sort -u -V`
- `grep -on "D[0-9][0-9]*" agent-system/extensions/git/scripts/slice-series.sh | cut -d: -f2 | sort -u -V`
- `grep -n "closed\|progress" agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh`
- Full reads of `scripts/slice-series.sh` (1-1065, 1065-1280) and `commands/slice.md` (1-100,
  225-1138 in segments)

**References**:
- `agent-system/extensions/git/scripts/slice-series.sh`
- `agent-system/extensions/git/commands/slice.md`
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh`
- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh`
