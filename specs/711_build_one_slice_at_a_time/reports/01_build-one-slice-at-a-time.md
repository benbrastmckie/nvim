# Research Report: Task #711

**Task**: 711 - Build one slice at a time, in declared roadmap order
**Started**: 2026-11-25T20:10:04Z
**Completed**: 2026-11-25T21:05:00Z
**Effort**: medium
**Dependencies**: Task 710 (completed)
**Sources/Inputs**: - Codebase (agent-system/extensions/core/scripts/slice-series.sh,
  commands/slice.md, scripts/lib/milestone-maturity-lib.sh, scripts/lib/batch-admission-lib.sh,
  context/formats/roadmap-format.md, scripts/milestone-review-handoff.sh,
  scripts/tests/test-slice-series.sh), specs/state.json, specs/TODO.md, task 710's plan/report
**Artifacts**: - specs/711_build_one_slice_at_a_time/reports/01_build-one-slice-at-a-time.md
**Standards**: report-format.md, subagent-return.md, source-store-deploy-boundary.md

## Executive Summary

- `scripts/slice-series.sh` has exactly three subcommands (`check`, `build`, `status`), each
  operating over an entire series document with no per-slice selector; `build` materializes
  every buildable slice in one pass. This is the exact gap this record owns: add a `next`
  subcommand and a `build --only <id>` selector.
- The series document's own schema already carries everything `next` needs: each slice has a
  `state` field (`proposed`/`built`/`pushed`/`open`/`merged`) and a `request_url` field. No new
  ledger field is required — "has a merged request" is exactly `state == "merged"` on the slice
  whose `id` matches the milestone's `id` (slice ids are derived 1:1 from milestone ids per task
  710's STEP 4 inversion, already landed).
- `roadmap_milestones` order is the sole priority signal. `scripts/lib/milestone-maturity-lib.sh`
  already provides `milestone_maturity_candidate` (first non-`closed` entry in array order) and
  `milestone_maturity_evaluate` (the per-milestone "ready to cut" predicate). `next` is a
  narrower, additional filter over the same ordered array — "first entry that is both not closed
  and has no merged slice in this document" — not a new ranking mechanism.
- `commands/slice.md` STEP 5 currently prints one line **per slice** built in that invocation
  (`a built ... /please push ...`, `b waits on a`), which is the "stack of push lines" this
  record's item (d) replaces with exactly one push line (the result of `next`).
- `commands/slice.md`'s own "visible stack" section (lines 395-409) documents that under strict
  serialization `depends_on` becomes an ordering hint, not a gate, because each slice's parent is
  the real current target with every prior slice already merged in — this matches the dispatch's
  own "Consequence Worth Recording" verbatim, and is not a new finding; it is existing design
  intent already written into the command file. No code currently enforces or exploits this
  collapse directly (see Risks).

## Context & Scope

This batch (`core-agent-system` topic) is cutting `/slice`'s "propose and build a stack" command
into a strict single-slice-at-a-time pipeline, serialized at width 1 across a declared batch of
sibling records (710 completed; 711 this record; 714, 715, 716, 723 open, all sharing
`commands/slice.md` and/or `scripts/slice-series.sh`). Task 710 (completed) already inverted
STEP 4 so the proposal is drafted one slice per roadmap milestone (in array order), skipping
`closed` milestones and stopping at the first non-`ready` milestone (via
`milestone_maturity_evaluate`), and demoted the over-bar refusal to a per-row advisory. This
record's scope, per its own description, is narrowly:

1. A `next` subcommand on `slice-series.sh` returning the single next uncovered slice id, by
   roadmap-array order.
2. The minimal coverage fact `next` needs: per milestone, does it have a merged request — read
   from the series document's own `slices[].state`/`.request_url`, never a new field.
3. `build --only <id>` to materialize exactly one slice.
4. `commands/slice.md` STEP 5 printing exactly one push line (the next slice), not a stack.

Explicitly excluded (per the task's "Deliberate Exclusions"): any ranking/scoring heuristic
beyond array order; a coverage ledger beyond item 2; `status` rework beyond what item 2 needs;
work-branch disposition/termination logic.

## Findings

### Codebase Patterns

**`scripts/slice-series.sh` structure** (719 lines, `agent-system/extensions/core/scripts/`):
- Dispatch is a single `case` in `ss_main` (lines 692-717) over exactly three subcommands;
  anything else is a named refusal (`usage_error`, exit 2). A `next` subcommand is added here,
  following the exact same `shift; [ "$#" -ge 1 ] || ss_usage; ss_cmd_<name> "$1"` pattern each
  existing subcommand uses — except `next`'s positional argument is the series document (same as
  the other three), and it additionally needs `specs/state.json` (and the archive file) the way
  `commands/slice.md` already resolves them in STEP 1 (`state_file="specs/state.json"`;
  `archive_file="specs/archive/state.json"` falling back to `/dev/null`). Because the script
  already does `cd "$PROJECT_ROOT"` at the top (line 130), these can be fixed relative paths
  inside the script itself, mirroring how `commands/slice.md` already hardcodes them — `next`
  does not need a new CLI argument for them unless a plan decides otherwise.
- Every subcommand's document handling goes through `ss_load_document` (refuses 10/11) and
  `ss_resolve_commits`/`ss_check_ancestor` where ancestry matters. `status` (lines 610-690) is
  the closest existing analogue to what `next` needs to read: it loads the document, then per
  slice looks up `state`, `ref`, `commit`, `base_commit`, computes `merged` via
  `ss_slice_content_matches_target` (a content-based test, true even across a squash merge), and
  prints one line per slice. `next` can reuse `ss_load_document` plus a read-only pass over
  `.slices[]` — it needs none of `status`'s live-ref/remote resolution, only the already-recorded
  `state`/`request_url` fields the task description names.
- Per-slice `state` values are the closed enum from the header comment (lines 68, 35-77):
  `"proposed" | "built" | "pushed" | "open" | "merged"`. `request_url` is a string field, set only
  in STEP 7 of `commands/slice.md` (line 384: "record the URL as that slice's `request_url`").
  Nothing in the script itself ever sets `state` to `"merged"` — `commands/slice.md` STEP 6 does
  that (line 357: "mark its `state` as `merged` in the series document ... no question needed,
  this is a factual update") based on `status`'s own `merged=yes` report. So by the time `next`
  runs, "has a merged request" for a given slice id is simply `state == "merged"` — exactly what
  the task description's item (b) specifies, and it requires zero new write path.
- `ss_cmd_build` (lines 469-581) iterates `.slices[].id` **in document array order**
  (`mapfile ... jq -j '.slices[].id ...'`, line 484), skips any already `state == "merged"`
  (line 493), and otherwise computes a parent (the target commit, or the one unmerged
  `depends_on`'s built commit, or "waiting" if 2+ unmerged deps) and builds every remaining
  slice unconditionally. `build --only <id>` needs to add one filter: skip every slice whose
  `id` is not the requested one, while leaving the rest of the function (parent resolution,
  compare-and-swap, document rewrite) untouched — a minimal, surgical change, not a rewrite.
  The function already writes the updated document back in place (`$input_path`) for both the
  built slice and leaves every other slice's fields exactly as read, since the `jq` update at
  lines 564-568 is keyed by `--arg id "$id"` and only mutates the matching array element.

**`milestone-maturity-lib.sh`** (`scripts/lib/`, 264 lines) is the one home of two things `next`
depends on directly:
- `milestone_maturity_candidate <state_file>` (lines 127-134): prints the `id` of the **first**
  `roadmap_milestones` entry (array order, no ranking) whose `progress.status != "closed"`.
  This is almost, but not quite, what `next` needs: it answers "first open milestone", not
  "first open milestone with no merged slice in THIS series document". A milestone can be open
  (not yet `closed` in `roadmap_milestones`) while its slice is already `state == "merged"` in
  the series document (per `commands/slice.md` STEP 6, marking `state=merged` is a series-
  document fact, independent of and prior to whatever later marks the roadmap milestone itself
  `closed`). So `next` cannot just call this function unmodified; it must additionally consult
  the series document's own slices.
- `milestone_maturity_evaluate <state_file> <archive_file> <milestone_id>` (lines 136-231): the
  full "ready to cut" predicate (`ready`/`refuse` plus a named clause), already used by
  `commands/slice.md` STEP 1 (admission) and STEP 4 (contiguous-run drafting). Whether `next`
  needs to re-apply this predicate is a plan-level question (see Recommendations): the task
  description's own VERIFY BY clause only requires `next` to return "the FIRST uncovered
  milestone in roadmap_milestones order" with no mention of re-checking maturity, and a slice
  that already exists as a drafted, built entry in the series document has, by construction,
  already passed maturity at draft time (STEP 4 only includes milestones that were `ready`).

**`commands/slice.md`** (432 lines) is the one caller `next` and `build --only` serve:
- STEP 5 ("On approval", lines 302-336) currently prints, from `build`'s own output, one line
  per slice processed in that invocation: `built`/`push` for a freshly-built slice, `waits on`
  for one blocked on an unmerged dependency. Item (d) replaces this with: build (or re-build)
  only what `next` identifies, then print exactly one `<id> built <sha> /please push ...` line.
  This is a STEP 5 prose/sequencing change, not a `slice-series.sh` change — `build --only`
  supplies the mechanism, STEP 5's own prose decides when/how to call it.
- STEP 6 ("The continue step", lines 340-372) is the other call site that currently loops over
  every slice `status` reports as due for a rebuild or an open-request offer. Whether STEP 6 also
  narrows to "only the slice `next` names" is explicitly a plan-level decision the dispatch does
  not pre-answer (the task description's item (d) names STEP 5 only) — worth flagging to the
  planner rather than assuming either way.
- The "visible stack and re-derive, never rebase" section (lines 395-409) and the "Consequence
  Worth Recording" paragraph in the task description describe the same fact from two angles:
  under the default (non-"revise") flow, a dependent slice is only opened after its one
  dependency merges, so by the time `build`/`next` run again, every prior slice in the chain is
  already `state == "merged"`, making `depends_on` moot for parent selection (parent is always
  `SS_TARGET_COMMIT`, line 528) — this is already true of the existing code path, not something
  this record needs to newly implement; it falls out of the existing default flow combined with
  `next` returning one milestone at a time.

**Schema confirmation (`roadmap-format.md`, lines 134-141)**: `roadmap_milestones[].id` is
`^[A-Za-z0-9][A-Za-z0-9._-]{0,15}$` and unique; `.progress.status` is one of
`planned`/`active`/`closed`; `.review.state` is a *separate* six-value enum
(`none`/`prepared`/`in_review`/`changes_requested`/`approved`/`merged`) owned by
`scripts/milestone-review-handoff.sh`, which only ever writes the `none -> prepared` transition
(confirmed by grep: no other write site exists in this codebase). This `review.state` field is
unrelated to `/slice`'s per-slice PR tracking — no cross-reference between
`milestone-review-handoff.sh` and `slice-series.sh`/`commands/slice.md` exists today (confirmed
by grep across `agent-system/extensions/core/`). This corroborates the task description's explicit
instruction to read coverage from the series document's own `slices[].state`/`.request_url`
rather than from `roadmap_milestones[].review.state` — the latter is a same-named but distinct
and already-owned field, and reusing it for `/slice`'s purposes would conflate two independent
state machines rather than avoid a "second ledger".

### External Resources

Not applicable — this is a closed, self-contained shell/jq mechanism with no external library or
API surface. No web research was needed or performed.

## Recommendations

- **`next`'s algorithm**: iterate `roadmap_milestones` from `specs/state.json` in array order;
  for each entry, skip if `progress.status == "closed"`; otherwise look up a slice in the input
  series document whose `id` equals the milestone's `id`. If no such slice exists in the document
  (not yet drafted into this series) or it exists with `state != "merged"`, that milestone's id is
  the answer — print it and stop. If every entry is either `closed` or has a `merged` slice,
  print nothing (mirroring `milestone_maturity_candidate`'s empty-output-on-exhaustion
  convention) and let the caller (`commands/slice.md`) decide what "nothing left to cut" means
  for its own prose. This keeps `next` a pure read-only report, consistent with `status`'s own
  "never refuses on a condition check/build would refuse on" design note (slice-series.sh lines
  606-609) — `next`'s equivalent discipline should be stated explicitly in its own doc comment.
- **Exit-code/refusal shape**: follow the file's `ss_refuse` convention for `next`'s own usage
  errors (missing document argument, unreadable/invalid document — reuse `ss_load_document`
  directly rather than re-deriving document validation). Finding zero candidates is not an error
  condition and should not be a refusal; it is a legitimate "nothing left" report, analogous to
  `milestone_maturity_candidate` printing nothing rather than failing.
- **`build --only <id>`**: add an early per-iteration `continue` inside `ss_cmd_build`'s existing
  `for id in "${ids[@]}"` loop (line 489) when an `--only` filter is set and `$id` does not match
  it, leaving every other line of the function (parent resolution, `ss_overlay_slice_tree`,
  compare-and-swap, document rewrite, PR-body write) exactly as-is. A plan should decide whether
  an `--only` value naming a non-existent slice id is a silent no-op (prints nothing, document
  unchanged) or a named refusal (new exit code) — the task's VERIFY BY clause only requires
  "creating exactly one ref and leaving the rest of the series untouched" for a *valid* id, and
  does not specify the invalid-id case, so this is open for the planner to settle, not pre-decided
  by this report.
- **STEP 5's one-push-line change**: the cleanest reading of item (d) is: call
  `slice-series.sh next <document>` once after `check` succeeds at STEP 4, then call
  `slice-series.sh build --only <that-id> <document>` instead of plain `build`, then print exactly
  that one slice's push line. This both satisfies "prints exactly ONE push line" and keeps build
  scoped to one slice per invocation, which is the "make strict serialization the normal mode"
  half of this record's charter — not just a printing change but an actual behavior change to
  what gets built. A plan should confirm this reading against the task description's framing in
  "(d) /slice STEP 5 prints exactly ONE push line" (phrased as a printing change) versus "(c)
  `build --only <id>` selector" (phrased as a build-scoping capability) — it is possible the
  intended design is build-everything-ready-but-print-only-next, in which case STEP 5's `build`
  call stays unscoped and only the printed line narrows. Both readings are defensible from the
  text; the planner should pick one and state the rationale, since it changes what is actually
  materialized in one invocation versus merely what is reported.
- **No ranking heuristic**: confirmed nothing in the current codebase implements or references a
  three-tier ranker ("infrastructure first...") anywhere under `agent-system/extensions/core/` —
  `grep -rn "infrastructure first\|fan-out\|topological" agent-system/extensions/core/scripts/
  agent-system/extensions/core/commands/` returns nothing. The exclusion is preventive, not a
  removal of existing code.

## Decisions

- No decisions were made in this research pass beyond scoping confirmation; the task description
  itself settles the mechanism design (algorithm source: roadmap array order; coverage source:
  series document `state`/`request_url`; no new ledger). This report does not override any of
  those; it locates exactly where in the existing code each applies.

## Risks & Mitigations

- **Risk**: STEP 5 and STEP 6 could drift out of sync if STEP 6 is left calling `build`
  (unscoped) for every `rebuild_due` slice while STEP 5 is narrowed to `--only`. **Mitigation**:
  flag this explicitly to the planner (done above) rather than silently deciding STEP 6's scope
  in this report.
- **Risk**: a stale `request_url` without a corresponding `state == "merged"` (e.g., a request
  opened but not yet merged) must not be read as "covered" by `next`. **Mitigation**: the
  recommended algorithm keys coverage on `state == "merged"` alone (the content-based fact
  `status` already derives), never on `request_url`'s mere presence — `request_url` is named in
  the task description as supporting context, but `state` is the authoritative coverage bit; the
  plan should make this explicit rather than treating "request_url plus state" as two independent
  signals to reconcile.
- **Risk**: a milestone present in `roadmap_milestones` but never drafted into any series document
  (e.g., the operator ran `/slice` before that milestone existed, or started a second series for a
  different target) would have no matching slice entry in the document `next` is given. The
  recommended algorithm treats "no matching slice" the same as "not yet merged" (i.e., still a
  candidate), which matches `commands/slice.md` STEP 4's own behavior (a fresh `/slice` run drafts
  whatever contiguous ready run exists starting at the roadmap's own current candidate) — `next`
  running against an already-approved, already-built document mid-series is the steady-state case
  this record targets, and is not in tension with STEP 4 drafting ahead of it.

## Context Extension Recommendations

- **Topic**: the per-slice `state`/`request_url` coverage model versus `roadmap_milestones[].review.state`.
- **Gap**: no existing context file states explicitly that these are two independent, same-shaped-
  looking but unrelated state machines (one owned by `/slice`+`slice-series.sh`, the other by
  `milestone-review-handoff.sh`); a future contributor skimming `roadmap-format.md`'s `review`
  field could plausibly assume it is the "merged request" signal `/slice`'s mechanism should read,
  which this report found to be incorrect.
- **Recommendation**: once this record and its batch siblings land, add a short cross-reference
  note (either in `roadmap-format.md`'s `review` row or in `commands/slice.md`'s vocabulary
  section) stating the two fields are independent and naming which mechanism owns which.

## Appendix

- Search queries / commands used: `find agent-system -iname "*slice*"`; `jq` queries against
  `specs/state.json` for task 711's own record and its `audit_verdict`; `grep -rn` for
  `review.state`, `request_url`, `slice-series`, `transcribing`, `infrastructure first` across
  `agent-system/extensions/core/`; direct `Read` of `slice-series.sh` (719 lines),
  `commands/slice.md` (432 lines), `milestone-maturity-lib.sh` (264 lines),
  `batch-admission-lib.sh` (349 lines), `roadmap-format.md` (relevant excerpts),
  `milestone-review-handoff.sh` (relevant excerpts), `test-slice-series.sh` (fixture header).
- References: `agent-system/extensions/core/scripts/slice-series.sh`,
  `agent-system/extensions/core/commands/slice.md`,
  `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh`,
  `agent-system/extensions/core/scripts/lib/batch-admission-lib.sh`,
  `agent-system/extensions/core/context/formats/roadmap-format.md`,
  `agent-system/extensions/core/scripts/milestone-review-handoff.sh`,
  `agent-system/extensions/core/scripts/tests/test-slice-series.sh`,
  `specs/710_partition_slices_from_milestones_not_diff/plans/01_milestone-derived-partition.md`.
