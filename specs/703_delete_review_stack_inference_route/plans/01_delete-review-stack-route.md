# Implementation Plan: Task 703

- **Task**: 703 - delete_review_stack_inference_route
- **Status**: [IMPLEMENTING]
- **Effort**: 2.5 hours
- **Dependencies**: narrow_handoff_to_print_slice (satisfied, completed); the ordering edge onto slice_bar_measurement_and_declaration is void (that record was abandoned before creation and its own closing commit drops this edge)
- **Research Inputs**: specs/703_delete_review_stack_inference_route/reports/01_delete-review-stack-route.md
- **Artifacts**: plans/01_delete-review-stack-route.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md, source-store-deploy-boundary.md, no-task-references-in-deliverables.md, no-record-versioning-in-deliverables.md
- **Type**: meta
- **Lean Intent**: false

## Overview

Delete the review-stack inference route from the source store: the 1,572-line
`scripts/review-stack-prepare.sh` and its 1,136-line suite outright, their two `manifest.json`
rows and one `suite-classification.data` row, the whole `review_base` declaration surface in
`context/standards/repo-level-declarations.md` plus the two Overview clauses that introduce the
key, and the review-stack manifest row in `context/standards/orchestrator-runtime-files.md`. The
ref-plumbing technique the deleted script was cited as implementing is KEPT and re-pointed to
`/slice`'s own script (`scripts/slice-series.sh`) in both documents that cite it. Done when a
source-store search for the script's name, for `review_base` and for `--review-base` returns
nothing, the manifest/classification lints and `generate-context-line-counts.sh --check` are
clean, and `deploy-headless.sh` reports a clean verify with the two files absent from the
deployed tree.

### Research Integration

The research report settles every open question the record's description left to the plan phase:

- **Both ordering predecessors are resolved.** `narrow_handoff_to_print_slice` is complete —
  `scripts/milestone-review-handoff.sh` no longer names the script or writes `review.ref`, and
  its suite's static absence assertion ("Case 11") already passes. The edge onto
  `slice_bar_measurement_and_declaration` is void: that record was abandoned before creation and
  its abandonment commit states the edge is dropped because `repo-level-declarations.md` is no
  longer touched by that line of work. Nothing in this plan re-verifies that chain.
- **`context/standards/git-workflow-narrative.md` carries two edits, not one** — the
  compare-and-swap citation AND a stale "Milestone Completion: Prepare, Never Push" paragraph
  still describing the pre-narrowing handoff behaviour (`review.ref`, `/please`/`/merge`). This
  is the `review.ref` mention the description says was left for this record. Both land in a file
  already in territory; no widening.
- **`index-entries.json` is a regeneration target, not a hand-edit target.** Its three affected
  entries' `summary`/`keywords` text names neither `review_base` nor the script (confirmed live:
  a grep of the whole file for `review_base`/`review-stack`/`review stack` returns nothing), so
  only the `line_count` field moves.
- **The re-pointing target inside `slice-series.sh` — left to plan time by the research — is
  identified**: `ss_cmd_build()` constructs each slice commit with `git commit-tree` and advances
  each slice ref with the three-argument compare-and-swap `git update-ref`, overlaying the slice
  tree via `ss_overlay_slice_tree()`. That is the live implementation of exactly the idiom the
  two documents describe.

### Premise Re-Validation (Carried-Figure Discipline)

The dispatch extracted two description lines as carried-figure triggers. Both were re-measured
live against the source store today, after the research round:

1. **"SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/**" — confirmed unchanged.**
   `.claude-extensions.json`'s `.extensions.core.source_dir` resolves to
   `/home/benjamin/.config/nvim/agent-system/extensions/core`, and every path this plan names
   exists under it. All edits land there; `.claude/**` is touched only by the redeploy.
2. **"1,572 lines, 74,125 bytes; 1,136 lines; two manifest rows; one classification row" —
   every figure confirmed exact, no drift.** `wc -l` returns 1,572 and 1,136; `stat` returns
   74,125 bytes; `manifest.json` carries the two rows at lines 324 and 485;
   `suite-classification.data` carries the one row at line 197.

Two further figures were re-measured and are reported here because they did move or were
refined:

- **The description's "eleven files" is now 12** (research's own re-measurement, re-confirmed
  live today). The two extra files are static-absence assertions
  (`tests/test-slice-series.sh`, `tests/test-milestone-review-handoff.sh`) that need no edit and
  pass before and after deletion. This is a corrected measurement, not a scope change — the
  description explicitly consigns its figures to re-measurement.
- **The 10 `review_base` lines in `repo-level-declarations.md` are confirmed exactly** (lines 16,
  17, 19 in the Overview; lines 379-415 in the section), and the section's bound is confirmed by
  heading grep: `## The \`review_base\` Declaration` at 379, next heading
  `## Fail-Open-on-Absence Guarantee` at 416. One refinement to the description's accounting: the
  Overview clause at line 17 also names `scripts/review-stack-prepare.sh` itself, so this file
  is a script-name site as well as a `review_base` site — it is the same edit either way.

## Goals & Non-Goals

**Goals**:
- Delete `scripts/review-stack-prepare.sh` and `scripts/tests/test-review-stack-prepare.sh` from
  the source store, with their two `manifest.json` rows and one `suite-classification.data` row.
- Remove the `review_base` declaration surface entirely: the whole section in
  `context/standards/repo-level-declarations.md`, both Overview clauses that introduce it, and
  the review-stack manifest row in `context/standards/orchestrator-runtime-files.md`.
- Keep the `git commit-tree` + compare-and-swap `git update-ref` technique documented, re-pointed
  to `scripts/slice-series.sh` as its live implementation in both citing documents.
- Correct the stale "Milestone Completion: Prepare, Never Push" paragraph left behind by the
  handoff narrowing, in the same already-territoried file.
- Leave the source store searchable-clean for the script's name, `review_base` and
  `--review-base`, with the manifest/classification lints and the line-count check green and the
  deployed tree regenerated without the two files.

**Non-Goals**:
- Retiring consumer-repository builders — each is retired by its own repository.
- Editing the three files that merely mention the script name without needing a change:
  `scripts/slice-series.sh`'s self-contained disclaimer comment,
  `tests/test-slice-series.sh`'s and `tests/test-milestone-review-handoff.sh`'s static absence
  assertions, and `tests/test-orchestrate-conclusion-roadmap.sh`'s descriptive comment. All four
  sites assert or note the script's ABSENCE from another file and remain accurate — three of
  them arguably clearer — once the script is gone.
- Any other `/merge` reference. The `/merge` mentions inside the two deleted files disappear with
  them; every other one belongs to `remove_merge_command`.
- Widening into `scripts/milestone-review-handoff.sh`, its suite, or
  `tests/test-orchestrate-conclusion-roadmap.sh`. Confirmed at research time that none of the
  three still names the script; had one still done so, that would have been the predecessor's
  unfinished work, not a reason to widen.
- Hand-editing `index-entries.json` content. Only its `line_count` fields move, and they move by
  regeneration.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The `review_base` section cut mis-bounds and swallows part of `## Fail-Open-on-Absence Guarantee` | H | M | Re-run `grep -n "^## "` on the file immediately before editing rather than trusting the line numbers recorded here; delete from the `review_base` heading up to, but not including, the next `## ` heading. A concurrent sibling or an earlier phase can shift line numbers. |
| Deleting the review-stack manifest row leaves the adjacent slice-series row citing a row that no longer exists | M | H (certain if unhandled) | Phase 2 explicitly repairs the two dangling clauses in the slice-series row ("the same third disposition as the batch record, queue archive, and review-manifest rows above" and "exactly like the review-stack manifest beside it ... that row's own entry names"), stating the commit-between-pushes hazard inline instead of by cross-reference. |
| A sibling task's in-flight edit to a shared file is mistaken for this task's own regression, or is swept into this task's commit | M | M | One sibling (research phase) is scheduled this cycle with a disjoint `file_scope` — no path overlaps this plan's. Still: re-read each file immediately before editing, stage only this task's own explicit file list (never a directory or glob), never run `git-snapshot.sh` in its reverting default form, and stop and report any foreign commit or modification rather than proceeding. |
| `index-entries.json`'s `summary`/`keywords` prose implicitly paraphrases the deleted material in wording a literal grep missed | L | L | A grep of the whole file for `review_base`, `review-stack` and `review stack` returns nothing, so only `line_count` moves; Phase 4 re-reads the three affected entries after the prose edits land, before relying on the line-count regenerator alone. |
| A backlog or proposal audit flags this deletion as duplicating `restack_review_stack_when_parent_merges` | L | M | Expected and pre-empted by the record itself: the restack subcommand is deleted with the rest of the script, so the match is the reversal of a closed deliverable, not a duplicate. The implementation summary states this explicitly. |
| The redeploy hangs or times out | M | L | Bounded-wait idiom only: `timeout 540` on the command with a Bash tool timeout of 600000, per `context/patterns/external-process-wait.md` Rule 1. Never an unbounded watch. |

## Decisions

- **The deletion is split from the registry-row removal only by file, not by phase.** Removing a
  script while its `manifest.json`/`suite-classification.data` rows still name it leaves the
  manifest-sync lint red, so both halves land in one phase and the lint is the phase's own exit
  criterion.
- **The two documentation surfaces are separated into two phases** (the `review_base`
  declaration surface; the ref-plumbing re-pointing) because they are independent edits with
  different failure modes — a mis-bounded section cut versus a re-point that must name a real
  implementation site — and separating them keeps each phase's verification legible.
- **`index-entries.json` is declared in every phase that moves a line count, and regenerated in
  the last.** Per `plan-format.md`'s coupled-generated-surface obligation, the declaration is
  owed in the phase that moves the quantity; because the detecting check
  (`check-extension-docs.sh` Rule R / `generate-context-line-counts.sh --check`) is not
  commit-blocking in this repository, the regeneration itself may legitimately land in a later
  phase, and does.
- **The ref-plumbing citations are re-pointed to `ss_cmd_build()` in `scripts/slice-series.sh`,
  named by function rather than by line number**, so the citation survives any later edit to
  that file.
- **The ordering edge onto `slice_bar_measurement_and_declaration` is treated as void, not
  pending** — resolving the record's own hedge ("may be reversed with no other change if
  deleting first is preferred") in favour of "void": there is no live predecessor to wait on.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 1, 2, 3 |

Phases within the same wave can execute in parallel. This plan is fully sequential: Phases 2 and
3 are ordered after each other only because both declare the same coupled generated surface
(`index-entries.json`), not because either's content depends on the other's.

### Phase 1: Delete the script, its suite, and their registry rows [COMPLETED]

**Goal**: The two files are gone from the source store and no registry still names them, with the
manifest/classification correspondence lint green.

**Tasks**:
- [x] Re-read `manifest.json` around lines 324 and 485 and
      `scripts/tests/suite-classification.data` around line 197 immediately before editing, in
      case a sibling has shifted them.
- [x] Delete `agent-system/extensions/core/scripts/review-stack-prepare.sh` (1,572 lines) and
      `agent-system/extensions/core/scripts/tests/test-review-stack-prepare.sh` (1,136 lines)
      with `git rm`.
- [x] Remove the `"review-stack-prepare.sh"` entry from `manifest.json`'s scripts array (it sits
      between `"report-suite-coverage.sh"` and `"roadmap-integration.sh"`) and the
      `"tests/test-review-stack-prepare.sh"` entry from its tests array (between
      `"tests/test-return-meta-status-vocabulary.sh"` and
      `"tests/test-roadmap-command-registration.sh"`). Single-line removals; check the adjacent
      comma remains valid JSON.
- [x] Remove the `test-review-stack-prepare.sh	unit	-` row from
      `scripts/tests/suite-classification.data` (tab-separated; one line).
- [x] Confirm `manifest.json` still parses (`jq . manifest.json >/dev/null`).
- [x] Run `bash agent-system/extensions/core/scripts/tests/test-manifest-scripts-sync.sh` and
      confirm green.
- [x] Commit this phase's four paths explicitly (never a directory or glob add).

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's four declared paths is the covering check — it derives, resolves and runs the narrowed suite set for the corpus-wide script/test registry correspondence, which is the whole blast radius of a script deletion plus its two registry rows and the only surface no cheaper read-through reaches.

**Scope Hypothesis**: Exactly two file deletions and exactly three single-line registry removals (two in `manifest.json`, one in `suite-classification.data`) — confirm by re-running `grep -rn "review-stack-prepare" agent-system/extensions/core/manifest.json agent-system/extensions/core/scripts/tests/suite-classification.data` before editing and expecting zero hits after; no other registry, inventory, or count-bearing file in the source store names either script (confirmed by a whole-source-store grep returning 12 files, of which these two plus the two registries are the only ones this phase touches).

**Files to modify**:
- `agent-system/extensions/core/scripts/review-stack-prepare.sh` - deleted outright (all four subcommands)
- `agent-system/extensions/core/scripts/tests/test-review-stack-prepare.sh` - deleted outright
- `agent-system/extensions/core/manifest.json` - remove the two rows naming the deleted files
- `agent-system/extensions/core/scripts/tests/suite-classification.data` - remove the one classification row

**Verification**:
- `test -e` on both deleted paths returns false.
- `grep -rn "review-stack-prepare" agent-system/extensions/core/manifest.json agent-system/extensions/core/scripts/tests/suite-classification.data` returns nothing.
- `jq . agent-system/extensions/core/manifest.json` parses.
- `bash agent-system/extensions/core/scripts/tests/test-manifest-scripts-sync.sh` passes.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over the four paths above is green.

---

### Phase 2: Remove the `review_base` declaration surface [COMPLETED]

**Goal**: No declaration surface for `review_base` remains, and the runtime-files class table no
longer carries the review-stack manifest row or a dangling reference to it.

**Tasks**:
- [x] Re-read `context/standards/repo-level-declarations.md` and re-run
      `grep -n "^## " agent-system/extensions/core/context/standards/repo-level-declarations.md`
      to re-derive the section bounds before cutting — do not trust the line numbers recorded in
      this plan.
- [x] Delete the whole `## The \`review_base\` Declaration` section, from its heading up to but
      not including the next `## ` heading (`## Fail-Open-on-Absence Guarantee`): the schema
      snippet, the prose, the four-row refusal table and the closing paragraph.
- [x] Edit the Overview paragraph: remove the clause `and \`review_base\`, the branch or commit a
      stack of review branches is bottomed on, read by \`scripts/review-stack-prepare.sh\`.` and
      the standalone trailing sentence `\`review_base\` is described in its own section
      immediately after them.` Leave the `integration_branch`/`worktree_isolation` sentence and
      its `scripts/lib/batch-admission-lib.sh` attribution intact, and re-read the resulting
      paragraph to confirm it still reads as one grammatical sentence sequence.
- [x] Confirm the file's `## See Also` section needs no edit (it names neither the key nor the
      script).
- [x] In `context/standards/orchestrator-runtime-files.md`, delete the Class Table row for
      `specs/.orchestration/reviews/<stack id>/manifest.json` and its sibling body files.
- [x] Repair the adjacent `specs/.orchestration/slices/<series id>.json` row's two now-dangling
      references to the deleted row: the disposition clause listing `review-manifest` among the
      rows "above", and the closing comparison "exactly like the review-stack manifest beside
      it, so a tracked series document would invite the same commit-between-pushes hazard that
      row's own entry names" — state the commit-between-pushes hazard inline rather than by
      cross-reference to a row that no longer exists.
- [x] Confirm no other line in `orchestrator-runtime-files.md` references the deleted row
      (`grep -n "review"` and read each hit).
- [x] Commit this phase's paths explicitly.

**Timing**: 0.75 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/standards/repo-level-declarations.md agent-system/extensions/core/context/standards/orchestrator-runtime-files.md agent-system/extensions/core/index-entries.json` is the covering check — it derives, resolves and runs the narrowed suite set for the index-entry integrity and runtime-file-classification surfaces these two documents feed, which is the whole blast radius of a markdown section deletion and a class-table row removal.

**Scope Hypothesis**: Exactly 10 lines in `repo-level-declarations.md` name `review_base` (3 in the Overview paragraph, at lines 16, 17 and 19 as measured today — line 17 also carries the script name — and 8 inside the section spanning lines 379-415), and exactly one Class Table row in `orchestrator-runtime-files.md` names the deleted script, plus one adjacent row that references that row without naming the script. Confirm by re-running `grep -n "review_base\|review-stack-prepare" ` over both files before editing and expecting zero hits afterward; the adjacent-row repair is INCLUDED in this phase and is not an exclusion.

**Files to modify**:
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` - delete the `review_base` section entirely and the two Overview clauses that introduce the key
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` - delete the review-stack manifest Class Table row; repair the adjacent slice-series row's two dangling references to it
- `agent-system/extensions/core/index-entries.json` - declared because this phase moves both files' `line_count`; regenerated in Phase 4 (the detecting check is not commit-blocking in this repository)

**Verification**:
- `grep -rn "review_base\|--review-base" agent-system/extensions/core/` returns nothing.
- `grep -n "review-stack-prepare" agent-system/extensions/core/context/standards/repo-level-declarations.md agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` returns nothing.
- `grep -n "^## " ` on `repo-level-declarations.md` shows `## The \`worktree_isolation\` Declaration` followed directly by `## Fail-Open-on-Absence Guarantee`, with no truncation of either.
- Diff read-through of the Overview paragraph confirms it reads correctly without the removed clauses.
- Diff read-through of the repaired slice-series row confirms it no longer refers to a row that is gone.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's two markdown paths is green.

---

### Phase 3: Re-point the ref-plumbing citations and correct the stale handoff paragraph [COMPLETED]

**Goal**: Both documents that cited the deleted script as the live implementation of the
`commit-tree`/compare-and-swap idiom cite `scripts/slice-series.sh` instead, keeping the
technique; and the stale pre-narrowing handoff description is corrected.

**Tasks**:
- [x] Re-read both files immediately before editing.
- [x] In `context/patterns/ref-plumbing-landing.md`, re-point the **Audience** line's "the worked
      implementation" attribution from the deleted script to
      `agent-system/extensions/core/scripts/slice-series.sh`.
- [x] In the same file, rewrite the "The Landing Mechanism" closing paragraph's implementation
      sentence to name `scripts/slice-series.sh`'s `ss_cmd_build()` as the site that exercises
      the idiom — constructing each slice commit with `git commit-tree` over the tree
      `ss_overlay_slice_tree()` builds, and advancing each slice ref with the three-argument
      compare-and-swap `git update-ref` — preserving the technique description and the
      concurrency-safety property the paragraph rests on. Cite by function name, not line
      number.
- [x] In `context/standards/git-workflow-narrative.md`, re-point the "Landing Is a
      Verification..." closing sentence's compare-and-swap attribution the same way.
- [x] In the same file, correct the "Milestone Completion: Prepare, Never Push" paragraph to
      match the live `scripts/milestone-review-handoff.sh`: it records `review.state` and
      `review.updated` only — no `review.ref` field at all — and prints a single `/slice`
      command, never `/please` or `/merge`. Keep the paragraph's standing prohibitions (it never
      mints a push grant, never infers permission from completion, never calls `git push`,
      `git-push-granted.sh`, `gh` or `glab`, and `rules/pr-prohibition.md` plus
      `hooks/guard-git-push.sh` apply unconditionally) exactly as they are.
- [x] Re-read the live `scripts/milestone-review-handoff.sh` before writing that correction, so
      the corrected paragraph describes the script as it actually is rather than as this plan
      reports it.
- [x] Confirm `grep -rn "review-stack-prepare" agent-system/extensions/core/` now returns only
      the four no-edit sites named in Non-Goals.
- [x] Commit this phase's paths explicitly.

**Timing**: 0.75 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/patterns/ref-plumbing-landing.md agent-system/extensions/core/context/standards/git-workflow-narrative.md agent-system/extensions/core/index-entries.json` is the covering check — it derives, resolves and runs the narrowed suite set for the context cross-reference reachability and index-entry integrity that a citation rewrite can break, which is the whole blast radius of a prose re-pointing confined to two indexed documents.

**Scope Hypothesis**: Four edit sites across two files — two citations in `ref-plumbing-landing.md` (the Audience line and the Landing Mechanism closing paragraph) and two in `git-workflow-narrative.md` (the compare-and-swap citation and the stale Milestone Completion paragraph). Confirm by re-running `grep -n "review-stack-prepare\|review\.ref\|/please\|/merge"` over both files before editing and expecting zero hits in these two files afterward (`/please` survives elsewhere in `git-workflow-narrative.md` only if a site outside the corrected paragraph carries it legitimately — read each hit rather than deleting on pattern match).

**Files to modify**:
- `agent-system/extensions/core/context/patterns/ref-plumbing-landing.md` - re-point both citations of the deleted script to `scripts/slice-series.sh`'s `ss_cmd_build()`, keeping the technique
- `agent-system/extensions/core/context/standards/git-workflow-narrative.md` - re-point the compare-and-swap citation; correct the stale "Milestone Completion: Prepare, Never Push" paragraph to the live handoff behaviour
- `agent-system/extensions/core/index-entries.json` - declared because this phase moves both files' `line_count`; regenerated in Phase 4 (the detecting check is not commit-blocking in this repository)

**Verification**:
- `grep -rn "review-stack-prepare" agent-system/extensions/core/` returns exactly the four
  no-edit sites: `scripts/slice-series.sh`'s comment, `tests/test-slice-series.sh`'s and
  `tests/test-milestone-review-handoff.sh`'s absence assertions, and
  `tests/test-orchestrate-conclusion-roadmap.sh`'s comment.
- Diff read-through confirms every changed hunk lies in prose and that the re-pointed sentences
  name a function that exists in `scripts/slice-series.sh`
  (`grep -n "ss_cmd_build\|ss_overlay_slice_tree" agent-system/extensions/core/scripts/slice-series.sh`).
- `grep -n "review\.ref" agent-system/extensions/core/context/standards/git-workflow-narrative.md`
  returns nothing.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's two markdown
  paths is green.

---

### Phase 4: Regenerate line counts, verify, and redeploy [COMPLETED]

**Goal**: The derived line counts are reconciled, the record's own VERIFY BY criteria all pass,
and the deployed tree is regenerated without the two deleted files.

**Tasks**:
- [x] Re-read the three affected `index-entries.json` entries
      (`standards/repo-level-declarations.md`, `standards/git-workflow-narrative.md`,
      `patterns/ref-plumbing-landing.md`) plus `standards/orchestrator-runtime-files.md` and
      confirm no `summary`/`keywords` prose paraphrases the deleted material; correct any that
      does before regenerating.
- [x] Run `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh` to
      regenerate the `line_count` fields, then `--check` and confirm clean.
- [x] Run the record's VERIFY BY searches over the source store and confirm each returns nothing:
      the script's name (outside the four no-edit absence-assertion/comment sites),
      `review_base`, `--review-base`.
- [x] Run the scoped touched-path check over every path this task touched:
      `bash agent-system/extensions/core/scripts/verify-touched.sh` with this task's full path
      set, and confirm green.
- [x] Redeploy with the bounded-wait idiom: `timeout 540 bash <deploy-headless.sh>` with a Bash
      tool timeout of 600000, per `context/patterns/external-process-wait.md` Rule 1. Never an
      unbounded watch. *(deviation: altered — the default resync is additive-only and left both
      deleted scripts as gate-13 orphans in the deployed tree; removed them directly from the
      gitignored `.claude/` tree per deploy-orphan-detection.md's targeted-removal remedy, then
      re-ran the redeploy, which reported a clean verify)*
- [x] Confirm the redeploy reports a clean verify, and that
      `.claude/scripts/review-stack-prepare.sh` and
      `.claude/scripts/tests/test-review-stack-prepare.sh` are both absent from the deployed
      tree.
- [x] Under `/orchestrate`, the complete gate set is DEFERRED to the orchestration close (the
      once-per-invocation batch gate stage) rather than invoked independently here; this phase's
      own in-dispatch obligation is the scoped touched-path check above plus this deferral. In a
      standalone, non-orchestrated run with no such close to defer to, run
      `bash .claude/scripts/verify-deploy.sh` directly instead.
- [x] Commit this phase's paths explicitly.

**Timing**: 0.5 hours

**Depends on**: 1, 2, 3

**Verification Tier**: full

**Scope Hypothesis**: Exactly four `index-entries.json` `line_count` fields move (the three edited context files plus `standards/orchestrator-runtime-files.md`), and no `summary`/`keywords` field needs a hand edit — confirm by diffing `index-entries.json` after regeneration and checking that every changed key is `line_count`; a changed `summary` would mean the Phase 4 re-read missed a paraphrase and must be corrected before the regeneration is trusted.

**Files to modify**:
- `agent-system/extensions/core/index-entries.json` - regenerate the `line_count` fields the three prose phases moved
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via the deploy script, an implicit scope claim over the entire deployed tree that no real declared path can express

**Verification**:
- `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check` is clean.
- `grep -rn "review_base\|--review-base" agent-system/extensions/core/` returns nothing.
- `grep -rn "review-stack-prepare" agent-system/extensions/core/` returns only the four no-edit
  sites.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this task's full touched-path
  set is green (the scoped in-dispatch obligation).
- The redeploy reports a clean verify, with both deleted files absent from the deployed
  `.claude/` tree.
- The complete gate set is discharged at the orchestration close, not here — stated explicitly
  rather than claimed as run in this phase.

## Testing & Validation

- [x] `bash agent-system/extensions/core/scripts/tests/test-manifest-scripts-sync.sh` passes with
      both registry rows removed.
- [x] `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check` is
      clean.
- [x] `grep -rn "review_base\|--review-base" agent-system/extensions/core/` returns nothing.
- [x] `grep -rn "review-stack-prepare" agent-system/extensions/core/` returns only the four
      no-edit absence-assertion and comment sites.
- [x] `jq . agent-system/extensions/core/manifest.json` parses.
- [x] `bash agent-system/extensions/core/scripts/verify-touched.sh` is green over each phase's own
      path set and over the task's full set at the close.
- [x] `deploy-headless.sh` reports a clean verify with both deleted files absent from `.claude/`.
- [x] The three no-edit static-absence suites (`test-slice-series.sh`,
      `test-milestone-review-handoff.sh`, and the `test-orchestrate-conclusion-roadmap.sh`
      comment's surrounding suite) still pass — they assert the script's absence and should pass
      more trivially, never fail, after the deletion.

## Artifacts & Outputs

- Two deleted source-store files: `agent-system/extensions/core/scripts/review-stack-prepare.sh`,
  `agent-system/extensions/core/scripts/tests/test-review-stack-prepare.sh`.
- Six edited source-store files: `manifest.json`, `scripts/tests/suite-classification.data`,
  `context/standards/repo-level-declarations.md`,
  `context/standards/orchestrator-runtime-files.md`, `context/patterns/ref-plumbing-landing.md`,
  `context/standards/git-workflow-narrative.md`.
- One regenerated source-store file: `index-entries.json` (`line_count` fields only).
- A regenerated deployed `.claude/` tree without the two deleted files.
- An implementation summary at `specs/703_delete_review_stack_inference_route/summaries/01_delete-review-stack-route-summary.md`
  stating explicitly that the expected backlog match against
  `restack_review_stack_when_parent_merges` is the reversal of a closed deliverable, not a
  duplicate.

## Rollback/Contingency

Each phase commits its own explicit file list, so a bad phase is reverted by reverting that one
commit — `git revert <sha>` for a landed phase, no working-tree discard needed, and no snapshot
required because nothing uncommitted is at risk.

If a phase's edits must be abandoned mid-phase with uncommitted changes present, that is a
genuine rollback: take a snapshot first per `context/contracts/recovery.md`'s rollback rung
(including its out-of-scope override flag where the revert must reach beyond this task's
`file_scope`), then run the destructive command. Never emit a bare reverting `git-snapshot.sh` as
a routine start-of-phase precaution; for an ordinary defensive checkpoint before the Phase 1
deletions, use the durable non-reverting `--no-revert` form instead.

Recovering the deleted script itself needs no snapshot at all: both files are tracked, so
`git show <sha>:<path>` restores either one from history at any later point. If the redeploy in
Phase 4 fails, the source store is already consistent and committed — re-run the deploy rather
than reverting the source-store work, since `.claude/` is a disposable artifact regenerated from
the source store and carries no state of its own to lose.
