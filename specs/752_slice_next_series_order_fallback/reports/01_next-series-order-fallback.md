# Research Report: Task #752

**Task**: 752 - slice_next_series_order_fallback
**Started**: 2026-12-09T11:30:00Z
**Completed**: 2026-12-09T12:05:00Z
**Effort**: small (one function change, one text correction, one test suite addition)
**Dependencies**: None (the declared dependency edge onto `slice_recut_with_open_pull_request`,
  per the dispatch's `== BATCH NOTE ==`, is a write-territory serialization edge, not a logical
  prerequisite)
**Sources/Inputs**: Codebase (`agent-system/extensions/git/scripts/slice-series.sh`,
  `agent-system/extensions/git/commands/slice.md`,
  `agent-system/extensions/git/scripts/tests/test-slice-series.sh`,
  `.claude-extensions.json`)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary
- `ss_cmd_next` (`agent-system/extensions/git/scripts/slice-series.sh:1179-1212`) walks
  `specs/state.json`'s `roadmap_milestones` array in order and, for each open (non-`closed`)
  milestone id, tests literal equality against `.slices[].id` in the candidate document. A
  document whose slice ids are content names (not milestone ids) matches nothing, so every
  milestone reports `declared=no` and `next` never selects a buildable slice — matching the
  gap described in the dispatch.
- The fix is a document-level, all-or-nothing gate, not a per-milestone one: compute whether
  **any** slice id in the document equals **any** open milestone id. If yes, run the existing
  milestone-order loop completely unchanged (byte-identical behavior, including any individual
  `declared=no` a mixed document can still produce). If no, skip the milestone loop entirely and
  instead return the first slice in `.slices[]` array order whose `state != "merged"`.
- `/slice` STEP 5's `declared=no` branch text (`agent-system/extensions/git/commands/slice.md:800-802`)
  needs a scoping correction, not a rewrite: `declared=no` remains a real, reachable outcome on a
  mixed milestone-keyed/content-keyed document (the per-milestone fallback was explicitly
  rejected), but it should no longer be described as meaning the whole series is out of declared
  slices — it now specifically means this document still has at least one slice id matching an
  open milestone id elsewhere (so the fallback did not engage), and the gap is this one
  milestone's own missing slice.
- `scripts/tests/test-slice-series.sh`'s existing `next` test block (lines 1342-1532) is a solid,
  isolated base to extend in place: it already has `make_repo`, `base_doc`, `write_state_json`
  helpers and a self-enforcing static assertion banning scoring/ranking/topological-sort
  vocabulary in the script — the new fallback logic and its tests must stay inside that
  vocabulary boundary (see Risks below).
- Edit target is the source store (`agent-system/extensions/git/`); `.claude/scripts/slice-series.sh`,
  `.claude/commands/slice.md`, and `.claude/scripts/tests/test-slice-series.sh` are byte-identical
  mechanical mirrors with no hand-authored region — confirmed via `diff` (empty) — so they need a
  redeploy after the source edit, never a direct edit.

## Context & Scope

Researched: the exact selection algorithm and schema `ss_cmd_next` uses today, the series
document schema (particularly `slices[].state` and `slices[].id`), the `/slice` STEP 5 text that
documents `next`'s three outcomes, and the existing `next`-subcommand test coverage and its
static-assertion guard rails. Per the dispatch's `SCOPE DISCIPLINE`, explicitly out of scope: the
size bar, the over-bar advisory demotion, and the STEP 4 prompt arms (owned by
`slice_coherence_governs_amendment` and `slice_preparation_task_offer`).

## Findings

### Codebase Patterns

**`ss_cmd_next` today** (`agent-system/extensions/git/scripts/slice-series.sh:1179-1212`):

```bash
ss_cmd_next() {
  ss_load_document "$1"
  local state_file="specs/state.json"
  [ -f "$state_file" ] || return 0
  local -a milestone_ids
  mapfile -d '' -t milestone_ids < <(jq -j '
    (.roadmap_milestones // [])[] | select((.progress.status // "") != "closed") | (.id | tostring) + "\u0000"
  ' "$state_file" 2>/dev/null)
  local mid
  for mid in "${milestone_ids[@]}"; do
    [ -n "$mid" ] || continue
    local declared slice_state
    if printf '%s' "$SS_DOC" | jq -e --arg id "$mid" '.slices[] | select(.id == $id)' >/dev/null 2>&1; then
      declared="yes"
      slice_state="$(printf '%s' "$SS_DOC" | jq -r --arg id "$mid" '.slices[] | select(.id == $id) | .state // ""')"
    else
      declared="no"
      slice_state=""
    fi
    if [ "$declared" = "yes" ] && [ "$slice_state" = "merged" ]; then
      continue
    fi
    echo "NEXT ${mid} declared=${declared} state=${slice_state:--}"
    return 0
  done
  return 0
}
```

Key facts for the fix:
- `milestone_ids` is already exactly "the set of open milestone ids, in `roadmap_milestones`
  array order" — precisely the set the fallback-trigger condition needs to test against.
- The schema comment (`slice-series.sh:118-119`) names the closed `state` enum:
  `"proposed" | "built" | "pushed" | "open" | "merged"`. Only `"merged"` means covered (Decision
  D4, restated at line 1175-1176); every other value, including `"open"` with a stale
  `request_url`, is not covered (test case (8), lines 1491-1507, pins this).
- "Series order" is not a separate persisted field — it is the document's own `.slices[]` array
  order, exactly as `base_doc` in the test file declares it and as the header schema comment
  (`slice-series.sh:111-162`) documents it.
- The function currently does one single pass over milestones and returns on the first
  unmerged/unknown hit. The fallback needs a *second*, independent single pass over `.slices[]`
  in document order, taken only when the first pass's matching test (not its loop) comes up
  universally empty.

**`/slice` STEP 5's three `next` branches** (`agent-system/extensions/git/commands/slice.md:784-804`):
```
- declared=yes: build --only <id> ...
- declared=no: print one line naming the milestone next reported with no matching
  slice in this series, and stop without building — this series has run out of declared
  slices for the roadmap's current order; a fresh STEP 4 draft is what continuing needs.
- next prints nothing (every milestone closed or covered): print one line stating
  nothing is left to cut, and stop.
```
Once the fallback exists, the `declared=yes` branch needs **no change at all**: the fallback, by
construction, only ever selects an id that *is* declared in the document (it comes from
`.slices[]` itself), so it always reports `declared=yes` and item 1's `build --only <id>` call is
already correct for it. Only the `declared=no` branch's prose is wrong once the fallback exists,
and only in one specific way: it currently reads as if `declared=no` always means the whole
series is exhausted of useful slices. After the fix, `declared=no` can only still occur on a
document that has **at least one** slice id matching an open milestone id elsewhere (otherwise
the fallback would have engaged and this code path is never reached) — so the correct framing is
narrower: *this one milestone* has no matching slice, the document's mixed shape is exactly why
the fallback did not activate for it, and a fresh STEP 4 draft addressing that one milestone (not
necessarily the whole series) is what continuing needs.

**Deploy mechanics**: `.claude-extensions.json`'s `extensions.git.source_dir` is
`/home/benjamin/.config/nvim/agent-system/extensions/git`; `installed_files` lists
`.claude/scripts/slice-series.sh`, `.claude/commands/slice.md`, and
`.claude/scripts/tests/test-slice-series.sh` among the mirrored targets. A `diff` between each
source-store file and its `.claude/` mirror is empty (byte-identical), confirming no hand-authored
sub-region survives regeneration in any of the three files this task touches. Edit only the
source-store copies, then redeploy.

### External Resources

None consulted — this is a pure internal-script, internal-documentation task with no external
API or library surface.

### Generated/Derived Companion Surfaces

- `.claude/scripts/slice-series.sh` — mechanical mirror of
  `agent-system/extensions/git/scripts/slice-series.sh`, owned by the deploy/regeneration
  pipeline keyed off `.claude-extensions.json`'s `extensions.git.source_dir`. No hand-authored
  region; goes stale the instant the source-store copy changes until the next redeploy.
- `.claude/commands/slice.md` — same mirror relationship for
  `agent-system/extensions/git/commands/slice.md`.
- `.claude/scripts/tests/test-slice-series.sh` — same mirror relationship for
  `agent-system/extensions/git/scripts/tests/test-slice-series.sh`.

All three are redeployed together by the same `deploy-headless.sh` pass; there is no partial
mirror. Implementation must edit the three source-store files and redeploy under the
bounded-wait idiom (per the dispatch's own instruction), never hand-edit any `.claude/**` copy.

## Recommendations

1. **Implement the fallback as a second pass inside `ss_cmd_next`, gated by a single boolean
   computed before either loop runs.** Suggested shape (illustrative, not a final diff):
   - After computing `milestone_ids` as today, compute `any_match` by testing, for the whole
     document at once, whether any declared slice id equals any entry of `milestone_ids` (a
     single `jq` call comparing the two id sets is enough — no per-slice loop is needed to decide
     this one boolean).
   - If `any_match` is true: run the existing `for mid in "${milestone_ids[@]}"` loop completely
     unchanged — this is what keeps a milestone-keyed (or any-match mixed) document
     byte-identical.
   - If `any_match` is false (and only then): iterate `.slices[]` in document array order (a
     single `jq -j` emitting `id`/`state` pairs, mirroring the existing `mapfile -d ''` idiom
     already used for `milestone_ids`), and `echo "NEXT ${id} declared=yes state=${state:--}"`
     for the first entry whose `state != "merged"`, `return 0` immediately after. If every slice
     is `merged`, fall through to the existing `return 0` with no output — identical to today's
     exhaustion convention, so STEP 5's third branch ("`next` prints nothing") needs no change.
   - This keeps the function's existing read-only contract, its single-echo-then-return
     discipline, and its "no git resolution" property intact.
2. **Word choice matters mechanically, not just stylistically.** The suite's own static assertion
   (`test-slice-series.sh:1538-1543`) greps the whole script, case-insensitively, for
   `score|weight|rank|fan.?out|topolog` outside comment-only lines and fails the suite if any hit
   appears. "Array order" / "document order" / "series order" are the vocabulary already in use
   (including in the function's own existing docstring at lines 1172-1178) and are safe; avoid
   "first-ranked", "priority order" (the word "priority" itself is fine — only "rank"/"weight"/
   "score"/"fan-out"/"topological" are banned), or anything that reads as a sort/scoring
   algorithm in both the implementation and its comments.
3. **Correct STEP 5's `declared=no` prose narrowly**, per the Findings above: state that
   `declared=no` now specifically means this milestone has no matching slice *and* the document
   has at least one slice id matching some other open milestone (which is why the document-level
   fallback did not engage) — not that the series overall has run out of slices. Do not touch the
   `declared=yes` or "prints nothing" branches; neither changes.
4. **Extend `scripts/tests/test-slice-series.sh`'s existing `next` block in place** (immediately
   after case (9), before the static ranking-vocabulary assertion at line 1534, so the new cases
   stay grouped with the other `next` coverage) rather than adding a separate section. Minimum
   coverage implied by the `DONE WHEN` clause:
   - A wholly content-keyed document (no slice id matches any open milestone id) with one
     `merged` and one not-yet-merged slice: `next` returns `NEXT <second-id> declared=yes
     state=<...>` — the fallback path, order determined by `.slices[]` array position, not by
     `roadmap_milestones`.
   - The same content-keyed document with `roadmap_milestones` reordered: the answer is
     unchanged (proves selection comes from the document's own array order, not the milestone
     array, mirroring existing case (5)'s "reorder changes the answer" check but as its negative
     counterpart for the fallback path).
   - A content-keyed document where every slice is `merged`: `next` prints nothing, exit 0 (mirrors
     case (6) for the fallback path).
   - A **mixed** document — one slice id equal to an open milestone id, one slice id that is
     pure content-keyed — must still exercise the ordinary milestone-order loop end-to-end,
     including reproducing a `declared=no` outcome for whichever milestone the content-keyed
     slice does not satisfy. This is the test that pins the "rejected per-milestone reading" boundary:
     presence of *any* match anywhere in the document must suppress the fallback for the *whole*
     document, even though this specific milestone still has no match.
   - Re-run (or leave untouched and re-verify green) every existing milestone-keyed case
     (2)-(9): all must stay byte-identical, since every one of their fixture documents' slice ids
     (`sliceA`, `sliceB`) is deliberately chosen to equal the milestone ids the fixtures declare
     (`write_state_json` entries also use `sliceA`/`sliceB`/`m0`), so `any_match` is true in all of
     them and the milestone loop runs exactly as before.
5. **No change needed to `ss_cmd_build`, `ss_cmd_check`, `ss_cmd_status`, `ss_cmd_abandon`, or
   `ss_cmd_defer`.** The dispatch's `DONE WHEN` and `SCOPE DISCIPLINE` both scope this record to
   `ss_cmd_next` and the one STEP 5 text block; none of the other five subcommands reads
   `roadmap_milestones` or is affected by this fallback.

## Decisions

- Confirmed via direct code read: the resolved design decision stated in the dispatch (fallback
  triggers at document level — any slice id in the document matching any open milestone id
  suppresses the fallback for the entire document, not just for the matched milestone) is
  consistent with, and cleanly implementable against, the current `ss_cmd_next` structure without
  restructuring the function's existing single-pass, single-echo, early-return shape — it only
  needs one new guard boolean and one new (conditional) loop.
- The "first non-merged slice in series order" wording in the `DONE WHEN` clause is confirmed to
  mean `.slices[]` array order as declared in the JSON document (the only order concept the
  schema defines), not `depends_on` dependency order and not build/ref-resolution order — `next`
  performs no git resolution today (by design, per its own docstring) and the fix should not
  introduce any.
- No scope expansion found or recommended: STEP 4, STEP 4a, STEP 4b, STEP 6, the size bar, and the
  over-bar advisory text are all untouched by this record's own findings, consistent with the
  dispatch's `SCOPE DISCIPLINE` instruction.

## Risks & Mitigations

- **Risk**: an implementer's comment or variable name (e.g. "priority-ranked", "topological
  fallback") accidentally trips the suite's static vocabulary assertion
  (`test-slice-series.sh:1538`), failing the whole suite on an unrelated static check.
  **Mitigation**: stick to "array order" / "document order" / "series order" / "declaration
  order" throughout the diff and its comments (see Recommendation 2).
- **Risk**: implementing the fallback as a per-milestone (rather than whole-document) condition
  would silently resurrect the rejected reading the dispatch explicitly names, breaking any mixed
  milestone-keyed/content-keyed plan's selection stability. **Mitigation**: compute the
  document-level `any_match` boolean once, before either loop, and never re-evaluate it
  per-milestone or per-slice inside the loop.
- **Risk**: forgetting to redeploy after the source-store edit leaves `.claude/scripts/slice-series.sh`
  and `.claude/commands/slice.md` stale, so manual testing against the deployed command would
  observe pre-fix behavior. **Mitigation**: redeploy under the bounded-wait idiom immediately
  after the source-store edit and the test-suite green run, per the dispatch's explicit
  instruction.
- **Risk**: the STEP 5 text correction over-corrects into a full rewrite that drifts from the
  surrounding step's established voice/structure (numbered items, "print exactly one line"
  conventions) or inadvertently touches the `declared=yes` / exhaustion branches, which are
  explicitly unaffected. **Mitigation**: scope the edit to the `declared=no` bullet's prose only,
  as identified in Findings/Recommendation 3.

## Context Extension Recommendations

- **Topic**: `ss_cmd_next`'s selection algorithm and the document-level fallback rule.
- **Gap**: no `.claude/context/**` file documents `ss_cmd_next`'s selection contract outside the
  script's own header/function comments and `/slice`'s STEP 5 prose; a future reader has to read
  the script itself to learn the array-order/document-level-fallback rule this task introduces.
- **Recommendation**: not urgent enough to warrant a new file on its own — the script's own
  docstring (lines 1172-1178) is the natural, already-consulted home for this rule and should be
  extended in place during implementation rather than spawning a separate context file.

## Appendix

- Files read in full or in relevant part: `agent-system/extensions/git/scripts/slice-series.sh`
  (lines 1-140, 1172-1414), `agent-system/extensions/git/commands/slice.md` (lines 761-850),
  `agent-system/extensions/git/scripts/tests/test-slice-series.sh` (lines 78-260, 1340-1565),
  `.claude-extensions.json` (`extensions.git` object).
- Searches: `grep -n "ss_cmd_next\|cmd next\|\"next\"\|_next_\| next \|test_next"` over
  `test-slice-series.sh`; `grep -n '"merged"\|"open"\|"pushed"\|"built"\|slices\[\]\.state'` over
  `slice-series.sh`; `grep -n "declared=no\|STEP 5\|STEP 4\|ss_cmd_next\|fresh STEP 4"` over
  `slice.md`.
- Verified: `diff` between each of the three source-store files and its `.claude/` mirror is
  empty (confirmed byte-identical for `slice-series.sh` and file-size-identical for all three via
  `ls -la` plus a direct `diff`).
