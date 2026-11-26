# Research Report: Narrow the Milestone Handoff to Print /slice

**Task**: 702 - Narrow the milestone handoff to print /slice and drop the review.ref write
**Started**: 2026-11-25
**Completed**: 2026-11-25
**Effort**: Small-to-medium (one script rewrite, two suite rewrites, three context-doc edits, one index-entries.json reconciliation, one redeploy)
**Dependencies**: 699 (slice_command_build, completed), 705 (slice_size_signoff_at_proposal_prompt, completed) — both satisfied, so `/slice` already exists in the source store
**Sources/Inputs**: Live source-store files at `agent-system/extensions/core/`; `specs/decisions/slice-command-one-path-to-review.md`; `specs/archive/state.json` (task 692's archived record); `specs/state.json` (task 702's own record)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- Task 692 (`handoff_prints_review_stack`) closed as **written**, before the ruling in
  `specs/decisions/slice-command-one-path-to-review.md` existed to tell it otherwise — its
  "RULING LANDED AFTER THIS RECORD WAS PLANNED" note only asked the implementer not to widen
  scope, not to re-point the deliverable. The live `scripts/milestone-review-handoff.sh` today
  still calls `review-stack-prepare.sh` (`cut`, then `show`), still writes `review.ref`, and
  still prints a success-arm PR/stack listing plus `/please push` lines (one per slice) and a
  `/merge --stack M1` line, exactly matching 692's original Phase-5 deliverable, not the
  ruling's narrowed design.
- The plan this record needs is a straight rewrite of the success/refusal fork in
  `scripts/milestone-review-handoff.sh` into one unconditional branch: detect the finished
  milestone once (unchanged), draft `specs/milestones/<id>-review-handoff.md` and the per-task
  listing (unchanged), write `review.state: "prepared"` only (drop the `ref` key from the
  `state-write.sh` jq expression and its two callers), and print exactly one line, `/slice`, in
  place of everything that currently depends on `review-stack-prepare.sh`.
- `/slice` already exists (`commands/slice.md`, `scripts/slice-series.sh`, both dependencies 699
  and 705 closed `completed`), so the line the handoff will print names a real, built command —
  the territory's "ordered after" constraint is already satisfied.
- `review-stack-prepare.sh` itself is untouched by this record (reserved for a later,
  already-ordered-after successor); the handoff's only change is to stop calling it.
- Both test suites, `scripts/tests/test-milestone-review-handoff.sh` (currently 399 lines) and
  `scripts/tests/test-orchestrate-conclusion-roadmap.sh`'s Case H, assert the *current*
  (review-stack) behavior and must be rewritten to assert the new one-line `/slice` output and
  the dropped `review.ref` write.
- Three context docs genuinely need prose edits for this record's territory
  (`context/contracts/conclusion-stage.md`, and the two roadmap format docs need no behavioral
  edit — see Findings); `context/standards/git-workflow-narrative.md`'s mention is explicitly
  out of scope here per the dispatch, left to the already-ordered-after `delete_review_stack_
  inference_route` successor.
- `index-entries.json`'s `line_count` fields will drift for every edited context file; the
  reconciliation script must run from the **deployed** tree, not the source store (it refuses
  there by design), via the bounded-wait redeploy-then-check idiom.

## Context & Scope

Task 702 exists because task 692, titled `handoff_prints_review_stack`, was planned against an
older design (`specs/decisions/review-slices-are-declared-tasks.md`'s inference route, built on
`review-stack-prepare.sh`) and then *implemented exactly as originally planned* even though a
later ruling — `specs/decisions/slice-command-one-path-to-review.md`, written the same day —
overturned that design and reassigned 692's deliverable to something narrower. 692 is `completed`
and terminal (confirmed in `specs/archive/state.json`); its deliverable is now live in the tree.
Task 702 is a **new** record that reverses that live deliverable, not a duplicate of 692 (692 is
terminal and cannot be re-dispatched).

The ruling's two cited sections, read in full for this research:

- **"One survivor, and what is deleted"**, row 3: `scripts/milestone-review-handoff.sh` is
  **kept, narrowed** — "It still detects a finished milestone once and drafts the summary. It
  prints one line, `/slice`, and no push or merge line. It stops writing `review.ref`;
  `review.state` stays as its own fired-once marker and means nothing about slices."
- **"Successors"**, row 4: **Narrow the handoff** (692, revised), territory
  `scripts/milestone-review-handoff.sh`, its suite, `context/contracts/conclusion-stage.md`,
  ordered after successor 1 (`/slice` build) "so the line it prints names a command that
  exists." A same-section amendment (dated 2026-11-24) adds that successor 3 (delete the
  inference route / `review-stack-prepare.sh`) is in turn ordered **after** successor 4, through
  it after successor 1 — because the handoff is `review-stack-prepare.sh`'s only caller today,
  and deleting the script before the handoff stops calling it would turn every milestone handoff
  into the refusal arm. **This ordering is exactly why task 702 exists before the inference
  route is deleted**: 702 must land first.

## Findings

### Codebase Patterns

**Current `scripts/milestone-review-handoff.sh` (370 lines, not 366 — see "Carried figures"
below).** Structure, with exact line anchors against the live file:

- Lines 1–17 (header): documents the script as calling `review-stack-prepare.sh` to cut and show
  the milestone's review stack, printing that stack on success or a refusal line plus
  `/please push <integration branch>` alone on refusal. This entire framing is what must change.
- Line 81: `rsp_script="${SCRIPT_DIR}/review-stack-prepare.sh"` — the only resolution of that
  script in this file.
- Lines 232–245: milestone-done detection and integration-branch resolution. **Unchanged** by
  this record — task 702's own territory note says so, and nothing in the ruling's row 3 touches
  this logic.
- Lines 248–255: per-task listing loop (`task_review_line`, shared-paths flag). **Unchanged.**
- Lines 257–287: the `review-stack-prepare.sh cut --milestone` / `show --stack-id` call pair,
  its success/refusal branching (`rsp_ok`, `rsp_reason_line`, `rsp_show_output`). **Deleted** —
  this whole block goes, along with `rsp_script` at line 81.
- Lines 290–340: drafts `specs/milestones/<id>-review-handoff.md`. The per-task listing and
  "Review Unit" / shared-paths sections (lines 296–312) are unchanged. The `if [ "$rsp_ok" =
  "true" ]` fork (lines 314–339, "## Review Stack" vs "## Next Step") is replaced by one
  unconditional block: state that the handoff was prepared only, and print the single line
  `/slice`.
- Lines 342–350: the `--dry-run` note and the `state-write.sh` call. The jq filter at line 347,
  `.review = {"state": "prepared", "ref": $ref, "updated": $today}`, must drop the `"ref": $ref`
  key (and its `--arg ref "$ref"` binding, since `review_ref` at line 246 becomes unused for the
  write — though it may still be useful for the drafted summary's branch-name line, which is
  unrelated to the `review.ref` *state field*). The `--dry-run` message at line 343 must also
  drop `review.ref=${review_ref}` from its text.
- Lines 353–367: the stderr summary block (`MILESTONE REVIEW READY`, shared-paths note, the
  `rsp_ok` fork repeating the same success/refusal text on stderr, the HEAD-binding line, "This
  system will not run any of these on its own"). The `rsp_ok` fork here is likewise replaced by
  one line printing `/slice`. The **HEAD-binding line** ("A /please push grant is bound to the
  commit at HEAD...") is specific to the old `/please push`-based flow; since the new output
  prints no `/please`/`/merge` line at all, this line has nothing left to qualify and should be
  dropped along with the fork it decorated (the planner should confirm this reading against the
  ruling's row 3 text, which says the handoff prints "no push or merge line" with no mention of
  retaining a HEAD-binding caveat).

**What stays provably unchanged**: the fires-once-on-transition gate (`review_state != "none"`
skip, line 235), the `b_done == b` gate (line 232), `resolve_integration_branch` (lines 162–177),
`proof_for_task`/`task_review_line` (lines 151–218), and the whole DERIVE_JQ milestone-maturity
block (lines 120–141). None of these call or reference `review-stack-prepare.sh` or `review.ref`.

**`scripts/orchestrate-conclusion-roadmap.sh`** resolves `HANDOFF_SCRIPT` at line 254 and invokes
it; it never names `review-stack-prepare.sh`, `review.ref`, `/please push`, or `/merge` anywhere
in the file (confirmed by direct grep). **No edit needed there**, confirming the dispatch's own
claim.

**Suite 1, `scripts/tests/test-milestone-review-handoff.sh`** (399 lines). Fixture-and-case
inventory, with what each needs to become:

- `RSP="$SCRIPT_DIR/../review-stack-prepare.sh"` (line 20) and `install_scripts`'s copy of it
  (line 52): once the handoff stops calling the script, the fixture no longer needs to install
  it. Keeping the copy is harmless but pointless; removing it tightens the fixture to what the
  narrowed handoff actually touches.
- `make_success_fixture_repo` (lines 113–131): exists solely to make `review-stack-prepare.sh
  cut --milestone` succeed (declares `review_base`, tags `basepoint`, adds a `github.com`-shaped
  bare remote). This entire fixture helper becomes dead code once the success arm it exercises
  (Case 3b) is deleted.
- **Case 1** (fires-once, lines 144–185): asserts `review.ref` is written as
  `refs/heads/${BRANCH}` (lines 165–166, 169) and that refs are untouched (lines 176–179,
  already true and remains true). The `review.ref` assertion must be dropped or inverted to
  assert `review.ref` is **absent/null** post-change; the "fires once" and "no ref written"
  assertions survive.
- **Case 2** (per-task listing, lines 187–206): untouched — the listing format is orthogonal to
  the stack/slice output.
- **Case 3** (refusal-arm output, lines 208–223): today asserts the `REFUSED:
  review-stack-prepare.sh: review_base_undeclared:` line, `/please push ${BRANCH}` alone, the
  HEAD-binding line, "will not run", and no `/merge` line. This entire case is retargeted: there
  is no more refusal arm (nothing to refuse — the script is never called), so the assertion
  becomes "the output is exactly the one-line `/slice` recommendation, with no REFUSED line, no
  `/please`, and no `/merge`."
- **Case 3b** (success-arm output, lines 225–250): today asserts a 2-entry PR listing, two
  `/please push origin review/M1/...` lines, one `/merge --stack M1` line, and a "## Review
  Stack" summary section. **Deleted in full** along with `make_success_fixture_repo` — there is
  no success arm to distinguish from the refusal arm once `review-stack-prepare.sh` is never
  called at all. A single "case 3" (above) now covers the whole output contract for every
  finished milestone, since the new behavior has no fork.
- **Cases 4–9** (shared paths, unattributed task, branch resolution x3, `--dry-run`, no-milestone
  no-op): untouched in substance, except Case 7's `--dry-run` assertion at line 334 greps for
  `review.ref=refs/heads/${BRANCH}` in the dry-run message text, which must be dropped to match
  the narrowed message.
- **Case 10** (static forbidden-call / ref-write checks, lines 377–392): untouched — these greps
  already assert no `git push`/`gh pr`/`glab mr`/ref-writing call exists in the handoff, which
  remains true (and becomes *more* clearly true once the `review-stack-prepare.sh` call is gone,
  since that script is where any such primitive would have been reached transitively).
- A **new case** should assert, per the dispatch's own "VERIFY BY" line, that a search of the
  handoff for `review-stack-prepare`, `review.ref`, `` `/please push` ``, and the old
  `/merge --stack` text returns nothing — mirroring Case 10's static-grep style but targeting
  these four strings specifically, since Case 10's existing greps do not cover them.

**Suite 2, `scripts/tests/test-orchestrate-conclusion-roadmap.sh`, Case H** (lines 487–538).
Asserts, against the live `--dry-run`-free handoff invocation: exit 0 (keeps), a `MILESTONE
REVIEW READY` notice naming `M1` (keeps), the `REFUSED: review-stack-prepare.sh:` line plus
`/please push ${caseH_branch}` plus no `/merge` line (lines 517–522 — **retargeted** to assert
the one-line `/slice` output, no `REFUSED:` line, no `/please`), the summary file existing and
listing the task (keeps), `review.state == "prepared" and review.ref == $ref` in state.json
(line 529 — **retargeted** to assert `review.state == "prepared"` and `review.ref` is **absent**
or `null`), and the no-forbidden-push-invocation static check (keeps, lines 534–537). The
dispatch's own comment (line 492: "which is what makes the refusal arm the arm under test here")
and the surrounding prose at lines 487–493 documenting the refusal-arm choice must also be
rewritten, since there is no refusal arm to choose between anymore.

### Context Documents (in territory)

- **`context/contracts/conclusion-stage.md`** (542 lines), "Milestone push/review handoff"
  subsection (the paragraph beginning "immediately after a successful regenerate"). Currently
  states the handoff "records `review.state: 'prepared'` plus `review.ref` as
  `refs/heads/<integration branch>` via `state-write.sh`, and prints the literal `/please`/
  `/merge` commands for the user to run themselves." This sentence must be rewritten to say the
  handoff records `review.state: "prepared"` only and prints the single `/slice` line. This is
  the one context doc explicitly named by the ruling's own "Successors" row 4 territory, and the
  only context-doc prose edit this record strictly must make for correctness (the other two are
  schema docs, addressed below).
- **`context/formats/roadmap-format.md`** (351 lines), line 76: `- **Review**:
  {review.state}[ on `{review.ref}`][, {review.request}][ (updated {review.updated})]`. This is
  generic render-contract documentation for the `review` object as a schema concept, not a
  description of what the handoff writes. `review.ref` remains a syntactically valid, optional
  schema field (nothing forbids a human or a future writer from setting it by hand), so this
  line is not factually wrong after this record — it merely will render nothing for `ref` on
  every milestone the narrowed handoff touches, which is already how an absent field renders
  today (an absent `review` object already renders state `none`, per the file's own prose two
  lines below). **No edit is strictly required here**; the dispatch's inclusion of this file in
  territory is almost certainly for the index-entries.json line-count reconciliation it shares
  with the other two context files, not for a prose change. The planner should confirm this
  reading rather than assume a prose edit is owed.
- **`context/formats/roadmap-entry-template.md`** (138 lines), line 39: the `review.ref` row of
  the milestone-entry field table, documenting it as an optional string field of the `review`
  object. Same reasoning as above — this is schema documentation for a field that remains valid
  to set, not a description of this one writer's behavior. **No edit is strictly required.**
- **`context/standards/git-workflow-narrative.md`** (324 lines) — **confirmed out of scope** for
  this record. Its "Milestone Completion: Prepare, Never Push" section (around line 270–293)
  describes the handoff writing `review.ref` and printing `/please`/`/merge` commands, and its
  "Landing Is a Verification" section (line 273) calls `review-stack-prepare.sh` "the idiom's
  compare-and-swap property is exercised today by" that script. Both passages are stale after
  this record, but the dispatch explicitly assigns this file's rewrite to the already-ordered-
  after `delete_review_stack_inference_route` successor, "rather than editing it twice." The
  plan for 702 should say so explicitly and not touch this file.

### `index-entries.json` Reconciliation

`generate-context-line-counts.sh` recomputes `line_count` for every `index-entries.json` entry
from `wc -l` against the deployed tree, and **refuses to run from the source store** ("This
looks like the agent-system source store, where '../..' resolves to a bogus repo root"). Current
baseline, run from the deployed `.claude/scripts/` copy, is clean: `core: 178 entries, 178 exact,
0 mismatch, 0 null, 0 missing source`. Current source-store line counts for the three in-
territory context files, confirmed by direct `wc -l`, exactly match their indexed
`line_count` values (conclusion-stage.md 542, roadmap-format.md 351, roadmap-entry-template.md
138) — so **today** there is nothing to reconcile; the reconciliation is needed only if/when the
implementation phase edits `conclusion-stage.md`'s prose (which changes its line count). If the
plan decides roadmap-format.md/roadmap-entry-template.md need no edit (see above), their entries
need no reconciliation either. The reconciliation step is therefore conditional on which files
the implementing plan actually edits, not an unconditional action against all three — the plan
should scope it to "`generate-context-line-counts.sh --write` from the deployed tree, for
whichever of the three in-territory context files were actually edited," run after redeploy,
followed by the `--check` verification the dispatch's "VERIFY BY" line requires.

### `/slice` Existence (ordering precondition)

Confirmed built and complete: `commands/slice.md` (462 lines, `argument-hint`, `User Only: YES`)
and `scripts/slice-series.sh` (1,070 lines) plus its suite `scripts/tests/test-slice-series.sh`
(1,508 lines) exist in the source store. Both this record's listed dependencies, task 699
(`slice_command_build`) and task 705 (`slice_size_signoff_at_proposal_prompt`), are `completed`
in `specs/state.json`. The ordering constraint in the ruling's "Successors" table ("4 | Narrow
the handoff | ... | 1, so the line it prints names a command that exists") is therefore already
satisfied — no blocker here.

### `review-stack-prepare.sh` (confirmed out of scope)

Still present and executable in the source store (`scripts/review-stack-prepare.sh`, 1,572
lines; suite `scripts/tests/test-review-stack-prepare.sh`), with its `manifest.json` and
`suite-classification.data` rows intact. This record does not delete it, does not edit it, and
does not touch its suite — only removes the handoff's two call sites into it (`cut
--milestone`, `show --stack-id`). Its deletion is reserved for the already-ordered-after
`delete_review_stack_inference_route` successor, which (per the ruling's amendment note) depends
on this record landing first precisely because the handoff is its only caller.

## Recommendations

1. **Rewrite `scripts/milestone-review-handoff.sh`** (lines 1–17 header, 81, 257–350, 353–367 as
   itemized above) to remove the `review-stack-prepare.sh` call pair and its two-way fork
   entirely, replacing both the drafted-summary section and the stderr summary with one
   unconditional "prints `/slice`" path, and to drop `review.ref` from the `state-write.sh` jq
   filter, its `--arg ref` binding, and the `--dry-run` message text. Keep `review.state:
   "prepared"` as the sole write, matching the ruling's "`review.state` stays as its own
   fired-once marker" language. Decide explicitly (and record the decision) whether the
   HEAD-binding stderr line is dropped along with the fork it decorated, since no `/please`/
   `/merge` line survives for it to qualify.
2. **Rewrite `scripts/tests/test-milestone-review-handoff.sh`**: delete `make_success_fixture_
   repo` and Case 3b in full; retarget Case 3 to assert the single `/slice` line with no
   `REFUSED:`/`/please`/`/merge` text; retarget Case 1's `review.ref` assertion to assert absence
   instead of presence; drop Case 7's `review.ref=` text match; add the dispatch's named static
   search (no `review-stack-prepare`, `review.ref`, `` `/please push` ``, or old `/merge --stack`
   text anywhere in the handoff) as a new case alongside Case 10. Simplify `install_scripts` to
   stop copying `review-stack-prepare.sh` once nothing exercises it.
3. **Rewrite Case H of `scripts/tests/test-orchestrate-conclusion-roadmap.sh`** to assert the new
   one-line output and the dropped `review.ref` field, and rewrite its surrounding comment
   (currently documents choosing the refusal arm deliberately) to describe the new, forkless
   behavior.
4. **Edit `context/contracts/conclusion-stage.md`**'s "Milestone push/review handoff" paragraph
   to match the new behavior (drops the `review.ref` write and the `/please`/`/merge` print,
   states the single `/slice` print).
5. **Leave `context/formats/roadmap-format.md` and `context/formats/roadmap-entry-template.md`
   unedited** unless the plan author decides the schema docs should additionally note that
   `review.ref` is no longer written by any current producer (an optional clarity improvement,
   not a correctness fix) — the field stays valid schema either way. If edited anyway for
   clarity, reconcile their `index-entries.json` line counts in the same pass as item 6.
6. **Do not touch `context/standards/git-workflow-narrative.md`** — reserved for the
   already-ordered-after `delete_review_stack_inference_route` successor, per the dispatch's own
   instruction to say so in the plan rather than editing it twice.
7. **Redeploy** via the bounded-wait idiom (`timeout 540 bash .claude/scripts/deploy-headless.sh`,
   Bash tool timeout raised to 600000ms), then run `generate-context-line-counts.sh --write` from
   the deployed tree for `conclusion-stage.md` (and the two format docs only if item 5's optional
   edit was taken), then `--check` to confirm clean, satisfying the dispatch's "VERIFY BY" line.
8. **Do not edit `scripts/orchestrate-conclusion-roadmap.sh`** — confirmed to name none of the
   seven `review.ref`-bearing files and to call the handoff by its stable path alone.
9. **Do not edit `manifest.json`** — the handoff script and its suite keep their existing rows
   unchanged (the script is kept, not deleted or renamed); only `review-stack-prepare.sh`'s own
   rows would be touched by the later, out-of-scope successor.

## Decisions

- Confirmed task 702 is a genuine reversal of a terminal task's (692's) live deliverable, not a
  duplicate — 692 is `completed`/terminal in `specs/archive/state.json` and cannot be
  re-dispatched; its own audit trail shows it implemented its *original* Phase-5 description
  (the pre-ruling design) rather than the ruling's narrowed one.
- Confirmed the two schema-documentation files in territory (`roadmap-format.md`,
  `roadmap-entry-template.md`) do not require a prose edit for correctness, since `review.ref`
  remains valid (if now unused) schema; flagged this as a planning decision rather than deciding
  it unilaterally in this research pass.
- Confirmed `context/standards/git-workflow-narrative.md` is correctly excluded from this
  record's territory per the dispatch's own explicit instruction.
- Confirmed the `index-entries.json` reconciliation is conditional on which context files the
  implementation actually edits (currently all three in-territory docs sit at their correctly
  indexed line counts, so there is nothing to reconcile until an edit changes one).

## Risks & Mitigations

- **Risk**: dropping the HEAD-binding stderr line without the planner's explicit sign-off could
  silently remove a safety-relevant caveat if a future edit reintroduces a `/please`/`/merge`
  line. **Mitigation**: the plan should state this decision explicitly (drop vs. keep) rather
  than let it fall out of the rewrite incidentally.
- **Risk**: `generate-context-line-counts.sh` must run from the **deployed** tree; running it
  (even in `--check` mode) from the source store produces a hard refusal, not a stale report.
  **Mitigation**: sequence the redeploy before any `--check`/`--write` call, per the dispatch's
  own bounded-wait instruction.
- **Risk**: deleting `make_success_fixture_repo` and Case 3b leaves no suite coverage asserting
  that a *successful* milestone-done detection behaves correctly when `review-stack-prepare.sh`
  is present but unused. **Mitigation**: this is not a regression — the new design has no success
  arm to distinguish, since the script is never invoked; Case 1 (fires-once) and the retargeted
  Case 3 together already cover every finished-milestone path once the fork is removed.
- **Risk**: a stale carried figure (366 lines) in the task description could mislead an
  implementer into thinking the file is shorter than it is, if they skim the description instead
  of re-measuring. **Mitigation**: flagged explicitly below; the implementing plan should quote
  the measured 370-line figure, not the carried one.

## Context Extension Recommendations

- **Topic**: none identified. This task operates entirely within already-documented territory
  (the ruling, the conclusion-stage contract, the roadmap format docs); no undocumented pattern
  surfaced during this research that would benefit a dedicated context file.

## Appendix

### Carried-Figure Discipline

The task description's line-count figures were explicitly marked as subject to re-measurement
("Figures in this description were measured on 2026-11-24 ... and are to be re-measured by this
record's own research, not carried"). Re-measured today:

| Figure carried in description | Re-measured value | File |
|---|---|---|
| 366 lines | **370 lines** | `scripts/milestone-review-handoff.sh` |
| 399 lines | 399 lines (confirmed) | `scripts/tests/test-milestone-review-handoff.sh` |
| 599 lines (suite, not stated in description but checked) | 599 lines (confirmed) | `scripts/tests/test-orchestrate-conclusion-roadmap.sh` |
| 7 files naming `review.ref` | 7 files (confirmed, same set) | see list below |

The handoff script's actual length is 370 lines, not 366 as carried in the description — a
4-line discrepancy. The implementing plan should use 370 as its baseline, and should not be
surprised if its own line-anchored edits land 4 lines later than a plan drafted against the
carried figure would expect.

### The Seven `review.ref`-Naming Files (confirmed set)

1. `context/contracts/conclusion-stage.md` (in territory; prose edit recommended)
2. `context/formats/roadmap-entry-template.md` (in territory; no edit strictly required)
3. `context/formats/roadmap-format.md` (in territory; no edit strictly required)
4. `context/standards/git-workflow-narrative.md` (NOT in territory; reserved for a later successor)
5. `scripts/milestone-review-handoff.sh` (in territory; edited)
6. `scripts/tests/test-milestone-review-handoff.sh` (in territory; edited)
7. `scripts/tests/test-orchestrate-conclusion-roadmap.sh` (in territory; Case H edited)

### Search Queries / Commands Used

- `jq -r '.extensions.core.source_dir' .claude-extensions.json` — resolved the source store.
- `grep -n "^## \|^### " specs/decisions/slice-command-one-path-to-review.md` — located the two
  cited sections by heading.
- `grep -rn '"ref":\s*\$ref\|review\.ref\s*=\|\.ref = \$ref\|review\[.ref.\]'` over
  `agent-system/` and `.claude/` — confirmed no other writer of `review.ref` exists.
- `bash .claude/scripts/generate-context-line-counts.sh --check` — confirmed the clean baseline
  and the deployed-tree requirement.
- `wc -l` against every file named in the dispatch's territory and evidence sections.
- Direct reads of `scripts/milestone-review-handoff.sh`,
  `scripts/tests/test-milestone-review-handoff.sh`, the relevant sections of
  `scripts/tests/test-orchestrate-conclusion-roadmap.sh`, `context/contracts/conclusion-stage.md`,
  `context/formats/roadmap-format.md`, `context/formats/roadmap-entry-template.md`,
  `context/standards/git-workflow-narrative.md`, and `specs/archive/state.json`'s archived
  record for task 692.
