# Research Report: delete_review_stack_inference_route

**Task**: delete_review_stack_inference_route (meta)
**Started**: 2026-11-26T00:00:00Z
**Completed**: 2026-11-26T00:00:00Z
**Effort**: medium
**Dependencies**: narrow_handoff_to_print_slice (satisfied, completed); the ordering edge onto slice_bar_measurement_and_declaration (void — that record was abandoned before creation; see Findings)
**Sources/Inputs**: `specs/decisions/slice-command-one-path-to-review.md`, the source store under `agent-system/extensions/core/`, git history, `specs/state.json`/`specs/TODO.md`
**Artifacts**: this report
**Standards**: report-format.md, source-store-deploy-boundary.md, no-task-references-in-deliverables.md, no-record-versioning-in-deliverables.md

## Executive Summary

- Both ordering predecessors are resolved: `narrow_handoff_to_print_slice` (task 702) is
  completed and `scripts/milestone-review-handoff.sh` no longer calls
  `review-stack-prepare.sh` or writes `review.ref`. The second named predecessor,
  `slice_bar_measurement_and_declaration`, was abandoned before it was ever created (task 701,
  "abandon bar measurement") and its own closing commit explicitly drops this record's edge
  onto it because `context/standards/repo-level-declarations.md` is "no longer touched" by
  that abandoned line of work. This record is unblocked.
- A fresh search of the source store for the script's name returns **12 files today**, not the
  11 the description carried from 2026-11-24 (the two static-assertion test files
  `test-slice-series.sh` and `test-milestone-review-handoff.sh` are among the 12 but need no
  edit — they assert the name's *absence* and already pass). The description's own figures are
  explicitly carried for re-measurement, not as ground truth; this is the re-measurement.
- The `review_base` literal still appears on exactly 10 lines of
  `context/standards/repo-level-declarations.md` (2 in the Overview, 8 inside the section),
  matching the description's count exactly — that part of the description has not drifted.
- `context/standards/git-workflow-narrative.md` carries two separate things to fix, not one:
  the compare-and-swap citation at its current line ~273 ("exercised today by
  `scripts/review-stack-prepare.sh`"), and a second, larger stale block under "Milestone
  Completion: Prepare, Never Push" that still describes the *pre-narrowing* handoff behavior
  (writing `review.ref`, printing `/please`/`/merge` lines) — left behind by
  `narrow_handoff_to_print_slice`, which changed the script but not this narrative paragraph.
  Both are in this record's named file and territory already; no territory widening needed.
- `index-entries.json` needs no hand edit of content, only regeneration: its `line_count`
  field for `standards/repo-level-declarations.md` (currently 505) will be stale the moment the
  section is deleted, and `generate-context-line-counts.sh --check` is the named verification
  for that drift.

## Context & Scope

This research assembles everything the implementation phase needs to delete
`scripts/review-stack-prepare.sh` and its suite (Builder A, per the ruling's "Basis" section,
deleted because it has no caller to recover review units from and its overlay function is
worth re-deriving, not carving out of 1,572 lines), remove the `review_base` declaration
surface, and re-point the two context documents that cited the deleted script as the live
ref-plumbing/compare-and-swap implementation — all per
`specs/decisions/slice-command-one-path-to-review.md`.

The record's own description carries a pre-condition: confirm that the ordering edges onto
`narrow_handoff_to_print_slice` and `slice_bar_measurement_and_declaration` are both live or
resolved before treating this record as ready, and NOT to widen this record's territory if a
predecessor's work is unfinished elsewhere. Both are confirmed resolved (see Findings).

## Findings

### Codebase Patterns

**Ordering predecessor 1 — `narrow_handoff_to_print_slice` (task 702, completed).**
`agent-system/extensions/core/scripts/milestone-review-handoff.sh` (current header, lines 1-7,
and body around line 275-296) now prints exactly one command, `/slice`, writes only
`review.state`/`review.updated` via `state-write.sh`, and never resolves or invokes
`review-stack-prepare.sh` anywhere in the file. `grep -n "review-stack-prepare\|rsp_script"` over
the handoff script returns nothing. Its suite,
`agent-system/extensions/core/scripts/tests/test-milestone-review-handoff.sh` (lines 345-351),
has a static assertion — "Case 11" — that the handoff file contains no
`review-stack-prepare|review\.ref|/please push|/merge --stack` occurrence, and it currently
passes.
`agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-roadmap.sh` (line 491) is
a comment noting the handoff "never calls review-stack-prepare.sh at all" — not a static
assertion needing a different edit, just a note confirming the same fact. This predecessor's
work is complete; nothing here is unfinished.

**Ordering predecessor 2 — `slice_bar_measurement_and_declaration` — void, not pending.**
`git log` shows commit `803ec9f53` ("task 701: abandon bar measurement; task 705: create size
sign-off", 2026-11-24), whose message states explicitly: *"Task 703 loses its ordering edge
onto 701, which existed only because both edited repo-level-declarations.md; that document is
no longer touched."* The decision record's own "Successors" section carries the matching
amendment: successor 2 (the bar-measurement/declaration successor) was withdrawn and its task
abandoned, and the amendment note states successor 3's (this record's) "ordering edge onto
successor 2 ... is dropped." No directory `specs/*_slice_bar_measurement_and_declaration`
exists; the replacement successor is task 705 (`slice_size_signoff_at_proposal_prompt`,
completed, territorially confined to `commands/slice.md` and its suite per the ruling's "The
size bar" amendment — it does not touch `repo-level-declarations.md`). This record's own
hedge — "The second edge exists for one shared document and may be reversed with no other
change if deleting first is preferred" — is resolved in favor of "reversed/void": there is no
live predecessor to wait on.

**Current occurrences of the script's name and of `review_base`/`--review-base` in the source
store** (`agent-system/extensions/core/`, the edit target per
`rules/source-store-deploy-boundary.md`):

| File | Mentions script name | Mentions `review_base`/`--review-base` | Disposition |
|---|---|---|---|
| `scripts/review-stack-prepare.sh` | itself | yes | **Delete** (1,572 lines) |
| `scripts/tests/test-review-stack-prepare.sh` | itself | yes | **Delete** (1,136 lines) |
| `manifest.json` | 2 rows (line ~324 script list, line ~485 test list) | no | **Delete both rows** |
| `scripts/tests/suite-classification.data` | 1 row (line 197, `test-review-stack-prepare.sh	unit	-`) | no | **Delete the row** |
| `context/standards/repo-level-declarations.md` | no | 10 lines (2 Overview + 8 section, lines 379-415) | **Edit**: delete Overview clause + whole `## The \`review_base\` Declaration` section |
| `context/standards/orchestrator-runtime-files.md` | 1 row (line 69, the review-stack manifest row) | no | **Edit**: delete the row |
| `context/patterns/ref-plumbing-landing.md` | 2 sites (line 9 "Audience"; lines ~24-32, the worked-implementation paragraph) | no | **Edit**: re-point both to `/slice`'s script, keep the technique description |
| `context/standards/git-workflow-narrative.md` | 1 citation (line ~273, compare-and-swap) **plus** a stale descriptive paragraph (lines ~280-292, "Milestone Completion: Prepare, Never Push") | no | **Edit**: re-point the citation; correct the stale paragraph (see below) |
| `scripts/slice-series.sh` | 1 comment (line 536, "self-contained, no source of / extraction from review-stack-prepare.sh") | no | **No edit** — this is `/slice`'s own script disclaiming a dependency on the thing being deleted; the sentence remains true and arguably clearer once the named script no longer exists |
| `scripts/tests/test-slice-series.sh` | static assertion (lines 1030-1037) that `slice-series.sh` never sources/invokes `review-stack-prepare` | no | **No edit** — asserts absence, passes before and after deletion |
| `scripts/tests/test-milestone-review-handoff.sh` | static assertion (lines 345-351, "Case 11") | no | **No edit** — asserts absence, already passes (predecessor 1's work) |
| `scripts/tests/test-orchestrate-conclusion-roadmap.sh` | 1 comment (line 491) | no | **No edit** — descriptive comment, already accurate |

Twelve files total mention the script's name today, against the description's carried figure
of eleven (measured 2026-11-24). The two extra static-assertion files
(`test-slice-series.sh`, `test-milestone-review-handoff.sh`) do not need edits regardless of
which count is right — they assert the name's absence from a *different* file and continue to
pass once the name is gone from the tree generally. This is a difference in the measured
figure, not a scope change: the description's own line says figures are "to be re-measured by
this record's own research, not carried," and this is that re-measurement. The 8 real edit
targets plus the 2 straight deletions total the 10 files the dispatch's TERRITORY section
names explicitly (the two static-assertion files are not separately named there, consistent
with needing no edit).

**`repo-level-declarations.md` exact deletion bounds.** Section headings in the file today
(`grep -n "^## "`): the `review_base` section runs from line 379 (`## The \`review_base\`
Declaration`) up to, but not including, line 416 (`## Fail-Open-on-Absence Guarantee`) — i.e.
delete lines 379-415 inclusive (the closing paragraph at 412-414 is followed by one blank line
at 415). The Overview edit is two separate clauses inside one running paragraph (lines 14-19 of
the file): the clause "`and `review_base`, the branch or commit a stack of review branches is
bottomed on, read by `scripts/review-stack-prepare.sh`." (ending the sentence that lists
`integration_branch`/`worktree_isolation`) and the standalone trailing sentence "`review_base`
is described in its own section immediately after them." Both must go; the surrounding
sentence about `integration_branch`/`worktree_isolation` being read by
`scripts/lib/batch-admission-lib.sh` stays untouched. The document's `## See Also` section
(near the end) does not mention `review_base` or the script and needs no edit.

**`orchestrator-runtime-files.md` row.** Still at line 69 exactly as the ruling/description
cite — a single table row keyed on
`specs/.orchestration/reviews/<stack id>/manifest.json`. Delete the whole row; no other row in
the Class Table references the deleted script.

**`ref-plumbing-landing.md` re-pointing.** Two sites, both in the file's opening material
(before the `---` separator and "The Landing Mechanism" heading):
1. The "Audience" line: "...and `agent-system/extensions/core/scripts/review-stack-prepare.sh`,
   the worked implementation." — re-point to the `/slice` script
   (`agent-system/extensions/core/scripts/slice-series.sh`, per the ruling's "One survivor" row
   and the file's own self-contained-no-dependency comment at line 536).
2. The "Landing Mechanism" closing paragraph: "`scripts/review-stack-prepare.sh` exercises the
   idiom at its review-ref build and restack sites, using `git commit-tree` ... and the
   three-argument compare-and-swap `git update-ref` to advance the review ref." — this sentence
   needs re-pointing to whichever of `/slice`'s own ref-building sites (in `slice-series.sh`)
   now use the same idiom; confirming the exact function/line to cite inside `slice-series.sh`
   is plan-time work (it was outside this record's named territory to audit `slice-series.sh`'s
   internals in depth, but the file's own header comment already disclaims any dependency on
   the deleted script, so the technique is present there to cite).

**`git-workflow-narrative.md` re-pointing — two separate edits, not one.** (a) The
"Landing Is a Verification..." section's closing sentence ("The idiom's compare-and-swap
property is exercised today by `scripts/review-stack-prepare.sh`...") needs the same
script-name re-point as above. (b) Separately, the "Milestone Completion: Prepare, Never Push"
section (the next heading down) still asserts the *pre-narrowing* handoff behavior verbatim:
it says the handoff "records `review.state: \"prepared\"` plus `review.ref` as
`refs/heads/<integration branch>` ... and prints the literal `/please`/`/merge` commands for
the user to run." Reading the live `milestone-review-handoff.sh` (current body, "WHAT IT DOES,
PER MILESTONE" step 5-6 in its own header comment) shows it now writes only
`review.state`/`review.updated` — no `review.ref` field at all — and prints a single `/slice`
line, never `/please` or `/merge`. This paragraph is the "review.ref mention left for this
record by narrow_handoff_to_print_slice" that the dispatch description names explicitly: task
702 changed the script's behavior but did not update this downstream narrative description of
it. Both edits land in the same already-territoried file.

**Manifest/classification removal mechanics.** `manifest.json`'s two arrays are plain
alphabetical JSON string lists; `"review-stack-prepare.sh"` sits between
`"report-suite-coverage.sh"` and `"roadmap-integration.sh"` in the scripts list, and
`"tests/test-review-stack-prepare.sh"` sits between
`"tests/test-return-meta-status-vocabulary.sh"` and `"tests/test-roadmap-command-registration.sh"`
in the tests list — each is a single-line removal with no comma renumbering beyond the two
adjacent lines. `suite-classification.data` is a flat tab-separated file (254 lines); the
`test-review-stack-prepare.sh	unit	-` row is a single-line removal. A dedicated sync/lint
script exists for the manifest/tests correspondence
(`agent-system/extensions/core/scripts/tests/test-manifest-scripts-sync.sh`,
`scripts/sync-manifest-scripts.sh`); these are the "lints" the record's VERIFY BY criterion
refers to as needing to stay green.

**`index-entries.json` is a regeneration target, not a hand-edit target.** It carries a
`line_count` field per indexed file (currently 505 for
`standards/repo-level-declarations.md`); `generate-context-line-counts.sh --check` is the
verification the record names, and it will fail until the count is regenerated after the
section deletion. No content/summary/keyword edit of the three affected entries
(`git-workflow-narrative.md`, `repo-level-declarations.md`, `ref-plumbing-landing.md`) appears
necessary beyond the line-count field — their `summary`/`keywords` text does not mention
`review_base` or the deleted script by name, so re-running the line-count generator should be
the only required `index-entries.json` touch, though the plan should re-verify this once the
prose edits are final (a summary that happened to paraphrase the deleted section would need a
matching update).

**The "`/merge` disappears with the deleted files" claim, confirmed.** `grep -c "/merge"`
returns 9 hits in the test suite and 7 in the script itself — all inside the two files this
record deletes outright. No other file in the edit/delete list mentions `/merge`, consistent
with the description's "NOT THIS RECORD'S" note that every other `/merge` reference belongs to
`remove_merge_command`.

### External Resources

Not applicable — this is a pure source-store deletion/re-pointing task with no external
dependency; no web research was needed or performed.

## Recommendations

1. **Delete** `scripts/review-stack-prepare.sh` and
   `scripts/tests/test-review-stack-prepare.sh` outright; remove their two `manifest.json`
   rows and the one `suite-classification.data` row.
2. **Edit** `context/standards/repo-level-declarations.md`: delete lines 379-415 (the whole
   `## The \`review_base\` Declaration` section, up to but not including the next heading) and
   the two Overview clauses on lines 16 and 19 that introduce the key, leaving the
   `integration_branch`/`worktree_isolation` sentence otherwise intact.
3. **Edit** `context/standards/orchestrator-runtime-files.md`: delete the single Class Table
   row (line 69) for the review-stack manifest.
4. **Edit** `context/patterns/ref-plumbing-landing.md` at both the "Audience" line and the
   "Landing Mechanism" closing paragraph, re-pointing to the `/slice` script
   (`scripts/slice-series.sh`) as the live implementation of the compare-and-swap/`commit-tree`
   technique, preserving the technique description per the ruling's "Basis" section ("Carried
   from A: compare-and-swap ref moves...").
5. **Edit** `context/standards/git-workflow-narrative.md` in two places: the compare-and-swap
   citation (re-point script name), and the "Milestone Completion: Prepare, Never Push"
   paragraph (correct to reflect that the handoff writes only `review.state`/`review.updated`,
   no `review.ref`, and prints only `/slice`, never `/please`/`/merge`).
6. **Regenerate** `index-entries.json`'s line-count fields via
   `generate-context-line-counts.sh` (not a hand edit) for the three edited context files, and
   confirm `--check` is clean.
7. **Redeploy** via `deploy-headless.sh` using the bounded-wait idiom
   (`timeout 540`, Bash tool timeout 600000) and confirm the two deleted files are absent from
   the deployed `.claude/` tree, per the record's VERIFY BY criterion.
8. **Verification order**: run the targeted greps for the script's name, `review_base`, and
   `--review-base` over the source store (expect zero hits outside comments that will also be
   gone) before running `test-manifest-scripts-sync.sh`'s suite and
   `generate-context-line-counts.sh --check`, then redeploy last.
9. No backlog/audit action is needed for the expected `restack_review_stack_when_parent_merges`
   match the description pre-warns about — it is explicitly named as the closed deliverable's
   reversal, not a new duplicate, and should be dispositioned as such if an automated backlog
   audit surfaces it during or after this record's implementation.

## Decisions

- Both ordering predecessors are treated as resolved for planning purposes:
  `narrow_handoff_to_print_slice` is verified complete by direct inspection of the deployed
  caller and its suite; the edge onto `slice_bar_measurement_and_declaration` is treated as
  void per that record's own abandonment commit, which states the edge was dropped. The plan
  phase does not need to re-verify this chain further.
- The re-measured file count (12, not 11) is reported as a correction of a now-stale figure,
  not as a scope change — the two additional files need no edit.
- `context/standards/git-workflow-narrative.md`'s "Milestone Completion: Prepare, Never Push"
  paragraph is treated as in-scope for this record (it is inside an already-territoried file,
  and the dispatch description explicitly flags "a review.ref mention left for this record by
  narrow_handoff_to_print_slice").

## Risks & Mitigations

- **Risk**: deleting the `review_base` section's line range by hand could mis-bound the cut
  (e.g. swallowing part of "Fail-Open-on-Absence Guarantee"). **Mitigation**: the exact heading
  boundaries (line 379 to the line immediately before 416) are confirmed above via
  `grep -n "^## "`; the plan should re-run that grep immediately before editing, since earlier,
  unrelated edits to the file could shift line numbers again.
- **Risk**: `index-entries.json`'s `summary`/`keywords` fields for the three edited files might
  implicitly reference the deleted material in prose not caught by this research's grep-for-
  literal-terms pass. **Mitigation**: re-check those three entries' `summary` text after the
  prose edits land, before relying solely on the line-count regenerator.
- **Risk**: a backlog/proposal audit may flag this deletion as matching
  `restack_review_stack_when_parent_merges` and mis-classify it as a duplicate rather than a
  reversal. **Mitigation**: the description already pre-empts this; the implementation summary
  should state explicitly that the match is expected and is the closed deliverable's reversal.

## Context Extension Recommendations

None — this is a meta/source-store task operating entirely within existing, well-documented
conventions (`source-store-deploy-boundary.md`, `artifact-formats.md`, the ruling record
itself). No undocumented pattern was discovered that would benefit a new context file.

## Appendix

- Search queries used: `grep -rl "review-stack-prepare"` / `"review_base\|--review-base"` over
  `agent-system/`; `grep -n "^## "` over `repo-level-declarations.md`; `git log --oneline` for
  commits touching `repo-level-declarations.md` and for task 701/705/702 history.
- Key references: `specs/decisions/slice-command-one-path-to-review.md` sections "Basis",
  "Review base", "One survivor, and what is deleted", "Successors", "What is discarded"; commit
  `803ec9f53` ("task 701: abandon bar measurement; task 705: create size sign-off").
