# Implementation Plan: Task #711

- **Task**: 711 - Build one slice at a time, in declared roadmap order
- **Status**: [IMPLEMENTING]
- **Effort**: 4.25 hours
- **Dependencies**: Task 710 (completed)
- **Research Inputs**: specs/711_build_one_slice_at_a_time/reports/01_build-one-slice-at-a-time.md
- **Artifacts**: plans/01_build-one-slice-at-a-time.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

`scripts/slice-series.sh` exposes exactly three document-level subcommands and no per-slice
selector, so `build` materializes every buildable slice in one invocation. This plan adds a
`next` subcommand that names the single next uncovered slice by `roadmap_milestones` array order,
a `build --only <id>` selector that materializes exactly that one slice, and the `/slice` STEP 5
change that prints exactly one push line. Done means: `next` returns one id and follows the
declared array order with no other input changed; `build --only <id>` creates one ref and leaves
every other slice's recorded fields byte-identical; a `/slice` run prints a single push line; and
the changed files contain no scoring, weighting, or fan-out-counting code.

### Premise Re-Validation (Carried-Figure Discipline)

Every trigger-class line the dispatch extracted was checked against live state at plan-authoring
time. Results stated explicitly, including where they only confirm the description unchanged:

| Carried claim | Verdict | Evidence |
|---|---|---|
| `slice-series.sh` is `{check\|build\|status}` at document level only, no per-slice selector | **CONFIRMED unchanged** | `ss_main`'s `case` has exactly three arms plus two refusal arms; `ss_usage` prints `{check\|build\|status} <document-path\|->`; `ss_cmd_build` does `mapfile ... jq -j '.slices[].id'` then loops over all of them |
| "a real run produced 44 branches from a single call" | **CARRIED-UNVERIFIED** (source: task description) | Not re-derivable: `git for-each-ref 'refs/heads/slice/*'` returns 0 refs today, and the only durable series document holds 1 slice. The structural claim this number illustrates is confirmed above, and no phase below depends on the number |
| `/slice` STEP 5 prints a stack of push lines | **CONFIRMED unchanged** | `commands/slice.md` STEP 5 item 4 prints `a built <sha> /please push ...` / `b waits on a` — one line per slice from `build`'s own output |
| `roadmap_milestones` is already an ordered array carrying the declared priority | **CONFIRMED unchanged** | `specs/state.json` holds 9 entries in array order (`M9, M5, M8, M4, M6, M7, M2, M1, M3`); 7 `active`, 2 `planned`, **zero `closed`** |
| Coverage is readable from the series document's own `slices[].state` plus `request_url` | **CONFIRMED unchanged** | Both fields are in the schema header; `state`'s closed enum includes `merged`; nothing in the script writes `merged` (only `commands/slice.md` STEP 6 does), so by the time `next` runs the field is already authoritative |
| Every batch member claims `commands/slice.md` and/or `scripts/slice-series.sh` | **CARRIED, not independently re-derived** (source: task description) | This plan's own declared file set is consistent with it; sibling records' scopes were not read |
| No three-tier ranker exists to remove | **CONFIRMED** (re-derived) | `grep -rn "infrastructure first\|fan-out\|topological"` over the two directories returns nothing; the exclusion is preventive |

### Research Integration

The research report's structural findings are adopted in full: `next` is a narrower filter over
the same ordered array `milestone_maturity_candidate` already reads (not a new ranking
mechanism); coverage is `state == "merged"` on the slice whose `id` matches the milestone's `id`;
`build --only` is one `continue` inside `ss_cmd_build`'s existing loop, leaving parent
resolution, overlay, compare-and-swap and document rewrite untouched. The report left four
questions open for this plan; all four are settled under `## Decisions` below.

Two findings this plan adds beyond the report, both confirmed at authoring time:

- **The suite resolves the DEPLOYED script by default.** `test-slice-series.sh` calls
  `common_test_resolve_subject "slice-series.sh" "deploy-tree-first" ...`, so running the suite
  after a source-store-only edit tests the stale deployed copy (it emits a staleness WARNING but
  still returns the deployed path). The sanctioned override is
  `CORE_TEST_SUBJECT_MODE=source-store`, and it is written into every phase's verification
  criteria below. This is why phases 1-3 need no per-phase redeploy and carry no whole-tree claim.
- **The suite's static source assertion permits only two files, not all of `lib/`.** Its grep is
  `grep -nE '^\s*(source|\.)\s+"?\$\{?SCRIPT_DIR\}?/' "$SS" | grep -v 'lib/common\.sh' | grep -v
  'deploy-root-guard\.sh'`, so sourcing `lib/milestone-maturity-lib.sh` would fail it despite the
  pass message reading "sources nothing outside lib/". Settled in Decision D7.

### Prior Plan Reference

No prior plan for this record.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and `roadmap_flag` is not set, so no roadmap
phases are added. `specs/state.json`'s `roadmap_milestones` array is read below as *input data*
to the mechanism being built, which is a different thing from roadmap consultation: this plan
neither reads nor writes `specs/ROADMAP.md`.

## Goals & Non-Goals

**Goals**:
- A `next` subcommand on `slice-series.sh` returning the single next uncovered slice, selected by
  `roadmap_milestones` array order and nothing else.
- The minimal coverage fact `next` requires — per milestone, whether it has a merged request —
  read from the series document's existing `slices[].state`, with no new field and no new ledger.
- A `build --only <id>` selector that materializes exactly that one slice and leaves every other
  slice's recorded fields unchanged.
- `/slice` STEP 5 printing exactly one push line, the next slice, never a stack.
- Strict serialization as the normal mode: one `/slice` invocation builds one slice.

**Non-Goals**:
- Any ranking, scoring, weighting, or fan-out-counting heuristic. The array order already carries
  the priority signal; reordering it via `/roadmap` is the supported way to change what `next`
  returns.
- A coverage ledger, a new series-document field, or any transcription of milestone counts or
  rosters into the series document. The generated `specs/ROADMAP.md` stays the one place coverage
  is displayed.
- `status` rework beyond what the coverage read needs — `ss_cmd_status` is not modified at all.
- Work-branch disposition, a terminal series state, or any end-of-life decision.
- Enforcing or exploiting the `depends_on`-collapses-to-an-ordering-hint consequence. It falls out
  of the existing default flow; no code change implements it.
- Touching `lib/milestone-maturity-lib.sh`, its suite, `ss_cmd_status`, or the `/slice` frontmatter
  and README description line.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The suite verifies the stale deployed script after a source-store-only edit, so a phase reports green against code it did not change | H | H | Every phase's verification criteria name `CORE_TEST_SUBJECT_MODE=source-store` explicitly; the staleness WARNING on stderr is a second, independent signal to watch for |
| Sourcing `lib/milestone-maturity-lib.sh` trips the suite's static source assertion | M | H | Decision D7: inline the identical jq filter with a pointer comment; source nothing new |
| `next` names a milestone with no slice declared in the given document, and `build --only` then refuses on it | M | M | Decision D6: `next` reports `declared=yes\|no` so the caller never blindly pipes an undeclared id into `build --only`; STEP 5 branches on it |
| A duplicated `"closed"` status literal in `slice-series.sh` drifts from `milestone_maturity_candidate`'s | L | M | The inlined filter carries a doc comment naming `milestone_maturity_candidate` as the function it is the un-`head`-ed twin of, so a future change has a findable pointer |
| The one existing durable series document (`specs/.orchestration/slices/master-origin.json`) uses slice id `a`, not a milestone-derived id, so `next` matches no slice in it and reports every milestone uncovered | L | H (that document exists today) | Correct by design, not a break: "no matching slice" means "not yet cut", which is exactly what that legacy document represents. Covered by a dedicated `declared=no` test case in Phase 1; no migration of that document is attempted |
| A stale `request_url` on a slice whose state is `open` is read as coverage | M | L | Decision D4: coverage keys on `state == "merged"` alone; a dedicated test asserts an `open` slice carrying a `request_url` is NOT covered |
| STEP 5 and STEP 6 drift, one scoped to `--only` and the other still calling `build` unscoped | M | M | Decision D2 narrows STEP 6's rebuild-due bullet in the same phase as STEP 5; the two are changed together, never separately |
| `--only` with a typo'd id silently builds nothing and reads as success | M | M | Decision D3: a named refusal with its own exit code, not a silent no-op |

## Decisions

- **D1 — STEP 5 builds only the next slice; it does not build everything and print one line.**
  The report flagged both readings as defensible. This plan takes the build-scoping reading:
  STEP 5 calls `next`, then `build --only <that id>`. Rationale: the record's own charter
  sentence is "add per-slice selection and make strict serialization the normal mode", and item
  (c) exists precisely to make this possible. Building 44 refs and printing 1 push line would
  leave the remainder unreported — strictly worse than today, where at least every built ref is
  printed. "Exactly ONE push line" is then a consequence of having built exactly one slice, not a
  cosmetic filter over a wide build.
- **D2 — STEP 6's rebuild-due bullet narrows to `build --only <id>`; nothing else in STEP 6
  changes.** The report flagged STEP 6's scope as undecided. STEP 6 currently says "re-run
  `build` for that slice's series", which rebuilds the whole series to refresh one slice. Swapping
  in `--only <id>` makes the call match the sentence that was already written. The merged-marking
  and open-request bullets are reports and factual updates, not builds, and stay per-slice.
  Rationale: this is the cheapest available fix for the STEP 5 / STEP 6 drift risk the report
  named, and it introduces no new mechanism — only (c)'s.
- **D3 — `build --only <id>` naming a slice not declared in the document is a named refusal,
  exit 31 `only_slice_unknown`, writing nothing.** Rationale: the script's stated convention is
  one named reason and one exit code per class, and a typo'd id that silently builds nothing
  would present as a successful build with no ref — the worst available failure shape. Exit 30 is
  taken by `ref_compare_and_swap_conflict` and 28 is retained-but-unemitted, so 31 is the next
  free code. An id that IS declared but already `merged`, or waiting on two or more unmerged
  dependencies, keeps its existing non-refusal line and exit 0.
- **D4 — Coverage keys on `state == "merged"` alone.** `request_url` is supporting context named
  in the record's own item (b), not a second signal to reconcile: a slice can carry a
  `request_url` while its state is `open`, and that is uncovered. Rationale: `state` is the field
  `/slice` STEP 6 writes from the content-based merged test; `request_url` is written at open
  time and never retracted.
- **D5 — Exhaustion prints nothing and exits 0; it is not a refusal.** Rationale: this mirrors
  `milestone_maturity_candidate`'s own empty-output-on-exhaustion convention in the same
  mechanism, so a caller already written against that convention needs no second idiom, and
  `/slice` STEP 1 already has prose for the analogous empty case. The same holds when
  `specs/state.json` is absent or carries no `roadmap_milestones`.
- **D6 — `next` does not re-apply `milestone_maturity_evaluate`, and reports whether the
  milestone it names is declared in the given document.** The VERIFY BY clause asks only for the
  first uncovered milestone in array order. Re-applying the maturity predicate would make `next`
  return nothing whenever the next milestone is not yet mature, silently stalling the
  one-at-a-time loop and duplicating the gate STEP 1 and STEP 4 already run. The cost of leaving
  maturity out is that `next` can name a milestone with no slice in the document, so its output
  carries `declared=yes|no` and `state=<value|->` for the caller to branch on.
- **D7 — Inline the non-closed-milestone jq filter in `slice-series.sh`; do not source
  `lib/milestone-maturity-lib.sh` and do not add a function to it.** Sourcing it would fail the
  suite's static source assertion (see Research Integration above), and adding
  `milestone_maturity_order` there would widen this record's file set to a library and a suite
  outside its declared batch territory. The duplicated filter is one jq expression, not a
  heuristic, and carries a comment naming `milestone_maturity_candidate` as its twin.
- **D8 — `next` performs no git resolution.** It calls `ss_load_document` and then reads JSON; it
  does not call `ss_resolve_commits`, `ss_check_ancestor`, or any check. Rationale: it needs no
  commit, and this keeps it answerable in STEP 6's stale-target case, where the ancestry check is
  exactly what has failed.
- **D9 — The `/slice` frontmatter `description:` and the core README's `/slice` row keep their
  "a stack of reviewable slices" wording.** A stack is still what the series accumulates across
  invocations; only the per-invocation build narrows. Changing them would pull `README.md` and
  the generated `CLAUDE.md` merge surface into this record's file set for a wording nuance.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |

Phases within the same wave can execute in parallel. This plan is fully sequential: phases 1 and
2 edit the same two files, and phase 3 consumes both of their mechanisms.

---

### Phase 1: The `next` Subcommand and Its Coverage Read [COMPLETED]

**Goal**: `slice-series.sh next <document-path|->` names the single next uncovered slice by
`roadmap_milestones` array order, reading coverage from the document's own `slices[].state`.

**Tasks**:
- [x] Add `ss_cmd_next <input_path>`: call `ss_load_document "$input_path"` (reusing its 10/11
      refusals verbatim), then read `specs/state.json` at a fixed relative path — the script
      already does `cd "$PROJECT_ROOT"` at line 130, so no new CLI argument is introduced. *(completed)*
- [x] Inline the non-closed-milestone filter, in array order, as
      `jq -r '(.roadmap_milestones // [])[] | select((.progress.status // "") != "closed") | (.id | tostring)'`
      — the un-`head`-ed twin of `milestone_maturity_candidate`. Add a doc comment naming that
      function as the single place the status literal is also spelled (D7). *(completed)*
- [x] For each id in that order, look up the slice in the loaded document whose `id` equals it.
      Covered means `state == "merged"` and nothing else (D4). The first id that is not covered
      is the answer. *(completed)*
- [x] Print exactly one line for the answer:
      `NEXT <id> declared=yes|no state=<slice state|->` — `declared=no state=-` when no slice in
      the document carries that id (D6). *(completed)*
- [x] On exhaustion (every milestone closed or covered), on a missing `specs/state.json`, and on
      an absent or empty `roadmap_milestones`: print nothing and exit 0 (D5). *(completed)*
- [x] Perform no git resolution: do not call `ss_resolve_commits`, `ss_check_ancestor`, or any
      `ss_check_*` (D8). Write nothing — `next` is a pure read-only report, and its doc comment
      states that discipline explicitly the way `ss_cmd_status`'s already does. *(completed)*
- [x] Wire `next` into `ss_main`'s `case` using the identical
      `shift; [ "$#" -ge 1 ] || ss_usage; ss_cmd_next "$1"` shape the other three arms use. *(completed)*
- [x] Update, in the same edit, all four places that enumerate the subcommand set: the
      `SUBCOMMANDS (exactly three; ...)` header block, the `USAGE` header block, `ss_usage`'s
      string, and both refusal-arm messages in `ss_main`. *(completed)*
- [x] Add a `make_repo`-adjacent fixture helper that writes a `specs/state.json` carrying a
      `roadmap_milestones` array into the sandbox repo (the existing `make_repo` writes none). *(completed)*
- [x] Add test cases to `test-slice-series.sh`: (1) `next` with no document argument exits 2;
      (2) `next` returns the first non-closed milestone with no merged slice, in array order;
      (3) a `closed` milestone is skipped; (4) a milestone whose matching slice is `merged` is
      skipped and the next one returned; (5) **reordering `roadmap_milestones` changes `next`'s
      answer with no other input changed** (the record's own VERIFY BY clause); (6) exhaustion
      prints nothing and exits 0; (7) a milestone with no slice in the document reports
      `declared=no`; (8) a slice with a `request_url` but `state: "open"` is NOT treated as
      covered; (9) a `next` run writes nothing durable. *(completed)*
- [x] Add a static assertion to the suite: the changed script contains no scoring, weighting, or
      fan-out-counting code — `grep -nEi 'score|weight|rank|fan.?out|topolog'` over
      `slice-series.sh`'s non-comment lines returns nothing. *(completed)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: This phase asserts 9 new behavioral test cases plus 1 new static
assertion, and that `next` requires no change to `ss_cmd_status`, `ss_cmd_check`, or
`ss_cmd_build`. Confirm at implementation time by counting the `common_test_pass` calls added
and by `git diff --stat` showing the three existing `ss_cmd_*` function bodies unchanged. If the
fixture helper forces a change to `make_repo` itself, that is an expected widening, not a
contradiction — record it rather than working around it.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/slice-series.sh agent-system/extensions/core/scripts/tests/test-slice-series.sh` resolves this phase's whole declared set to the single suite `test-slice-series.sh`, which is the only suite covering `slice-series.sh`'s subcommand surface.

**Files to modify**:
- `agent-system/extensions/core/scripts/slice-series.sh` - add `ss_cmd_next`, wire it into `ss_main`, update the SUBCOMMANDS/USAGE/EXIT CODES header blocks and both refusal messages
- `agent-system/extensions/core/scripts/tests/test-slice-series.sh` - add the milestone-state fixture helper, 9 `next` cases, and the no-ranker static assertion

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-slice-series.sh` exits 0 with every pre-existing case still passing and the new cases passing. The env var is mandatory here: without it the suite resolves the deployed copy and verifies code this phase did not change.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/slice-series.sh agent-system/extensions/core/scripts/tests/test-slice-series.sh` is green.
- `bash -n agent-system/extensions/core/scripts/slice-series.sh` and `shellcheck` report no new findings.
- Diff read-through confirms the SUBCOMMANDS header no longer says "exactly three" while `ss_main` offers four.

---

### Phase 2: The `build --only <id>` Selector [COMPLETED]

**Goal**: `build --only <id>` materializes exactly that one slice and leaves every other slice's
recorded fields byte-identical.

**Tasks**:
- [x] Parse `--only <id>` in `ss_main`'s `build` arm before the document positional, setting a
      single variable passed to `ss_cmd_build`. `--only` with no value exits 2 via `ss_usage`. *(completed)*
- [x] Inside `ss_cmd_build`'s existing `for id in "${ids[@]}"` loop, add one early `continue`
      when the filter is set and `$id` does not match it. Leave parent resolution,
      `ss_overlay_slice_tree`, `git commit-tree`, the compare-and-swap, the per-slice jq document
      update, and `ss_write_pr_body_if_absent` exactly as they are. *(completed)*
- [x] Before the loop, when a filter is set, verify the id is declared in the document; if it is
      not, `ss_refuse 31 only_slice_unknown "..."` and write nothing (D3). *(completed)*
- [x] A filtered id that is already `merged` keeps the existing
      `SLICE <id> already merged; skipped` line and exit 0; one waiting on two or more unmerged
      dependencies keeps its existing waiting line and exit 0. *(completed)*
- [x] Update the `EXIT CODES` header table with `31 only_slice_unknown`, and the `SUBCOMMANDS`
      and `USAGE` header blocks plus `ss_usage` with the `build [--only <id>]` form. *(completed)*
- [x] Add test cases: (1) `build --only <id>` creates exactly one ref and every other slice's
      `commit`/`ref`/`base_commit`/`state` in the rewritten document are byte-identical to their
      pre-run values; (2) `build --only <unknown-id>` refuses with exit 31 and the document is
      byte-identical afterward; (3) `build --only <already-merged-id>` prints the merged-skip line
      and exits 0 with the document unchanged; (4) plain `build` with no `--only` still builds
      every buildable slice (regression against the existing two-slice and dependent-slice
      cases); (5) `build --only` with no id value exits 2. *(completed)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: This phase asserts 5 new test cases and that the `--only` filter is one
`continue` plus one pre-loop existence check, with no other line of `ss_cmd_build` changed.
Confirm at implementation time with `git diff` on `ss_cmd_build` showing only those two
additions; if parent resolution turns out to need a change (for instance because a filtered
slice's unmerged dependency is no longer built in the same invocation), that is a real finding
to record and re-scope against, not something to patch around silently.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/slice-series.sh agent-system/extensions/core/scripts/tests/test-slice-series.sh` resolves this phase's whole declared set to the single suite `test-slice-series.sh`, which carries every existing `build` case this selector must not regress.

**Files to modify**:
- `agent-system/extensions/core/scripts/slice-series.sh` - add `--only` parsing, the pre-loop existence refusal, the in-loop filter, and the exit-code/usage header updates
- `agent-system/extensions/core/scripts/tests/test-slice-series.sh` - add the 5 `--only` cases

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-slice-series.sh` exits 0, with the pre-existing `build` cases (one-slice, independent two-slice, dependent-slice, two-unmerged-deps-waiting, deleted-path, union check) all still passing.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/slice-series.sh agent-system/extensions/core/scripts/tests/test-slice-series.sh` is green.
- The record's own VERIFY BY clause for (c) is exercised directly by test case (1): one ref created, the rest of the series untouched.

---

### Phase 3: `/slice` STEP 5 Prints Exactly One Push Line [COMPLETED]

**Goal**: `commands/slice.md` builds and prints one slice per invocation, never a stack.

**Tasks**:
- [x] In STEP 5, between the durable write (item 1) and the build (item 2), insert a `next` call:
      `bash .claude/scripts/slice-series.sh next specs/.orchestration/slices/<series_id>.json`. *(completed)*
- [x] Branch on its output: when it reports `declared=yes`, run
      `bash .claude/scripts/slice-series.sh build --only <id> specs/.orchestration/slices/<series_id>.json`
      and print exactly one line, `<id>  built  <short sha>   /please push <remote> slice/<series_id>/<id>`,
      followed by the existing always-printed `then: /slice` line. When it reports `declared=no`,
      print one line naming the milestone that has no slice in this series and stop without
      building — a fresh STEP 4 draft is what that case needs. When `next` prints nothing, print
      one line stating nothing is left to cut and stop. *(completed)*
- [x] Delete the multi-line sample block that shows `a built ...` / `b waits on a` together, and
      replace STEP 5's "Print one line per slice, from `build`'s own output" instruction with the
      single-line instruction above. The `waits on` shape disappears from STEP 5 entirely:
      under `--only` there is never a second slice in the same invocation to report on. *(completed)*
- [x] Amend STEP 5's item 2 prose, which currently explains that `build`'s only per-slice outcome
      here is a slice waiting on two or more unmerged dependencies, so it describes the
      single-slice invocation instead. *(completed)*
- [x] In STEP 6, change the rebuild-due bullet's "re-run `build` for that slice's series" to
      `build --only <id>` for that one slice (D2). Change nothing else in STEP 6: the
      open-request, merged-marking, and stale-target bullets stay exactly as written. *(completed)*
- [x] Leave the `allowed-tools` frontmatter unchanged — `Bash(.claude/scripts/slice-series.sh:*)`
      already covers both new invocation shapes — and leave the `description:` line unchanged (D9). *(completed)*
- [x] Re-read STEP 4's cost line (`cost <n> slices: <n> typed pushes, one at a time, then 1
      /slice to open them`) and confirm it is still accurate under the narrowed STEP 5; adjust the
      wording only if it now mis-describes what approval causes. *(completed: cost line itself
      needed no change -- it describes the whole series' aggregate push/open cost, which is
      unaffected by per-invocation scoping; deviation: altered -- the adjacent "approve"
      AskUserQuestion option description also described what approval causes and was
      self-contradictory under D1, so it was corrected too, beyond the literal checklist item)*

**Timing**: 1 hour

**Depends on**: 2

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: This phase asserts the change is confined to STEP 5's build-and-print
items, STEP 6's one rebuild-due bullet, and possibly STEP 4's cost line — one file, no frontmatter
change. Confirm at implementation time with `git diff --stat` showing one changed file and a
read-through confirming no other STEP's instructions moved.

**Tier Justification**: `suite_selection_select` returns `__FULL_SWEEP__` as its entire output for this phase's one declared path, so no suite covers it; per the source-store non-`specs/**` markdown case the covering check is `bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim` alongside the single-file diff read-through.

**Files to modify**:
- `agent-system/extensions/core/commands/slice.md` - STEP 5's build-and-print items, STEP 6's rebuild-due bullet, and STEP 4's cost line if it no longer describes what approval causes

**Verification**:
- `bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim` is green (doc-lint and the task-reference lint; the repository root is passed explicitly because it is simultaneously the deploy consumer and the source store, and a bare `source_dir` TARGET would fail gate0).
- Diff read-through confirms STEP 5 contains exactly one `/please push` line in its printed output and the `waits on` sample is gone.
- `grep -c '/please push' agent-system/extensions/core/commands/slice.md` shows the push-line shape appearing only where STEP 5 and STEP 6's rebuild bullet each print one.
- No task-number reference and no record-versioning language is introduced — this file lands under `agent-system/**`.

---

### Phase 4: Redeploy and Verify the Mechanism End to End [COMPLETED WITH EXCLUSIONS]

**Goal**: The edited source store is deployed, and the record's four VERIFY BY clauses are
observed against the deployed tree.

**Tasks**:
- [x] Redeploy with the bounded-wait idiom: `timeout 540 bash agent-system/extensions/core/scripts/deploy-headless.sh`
      with the Bash tool timeout set to 600000 (per `context/patterns/external-process-wait.md`
      Rule 1). Confirm `.claude/scripts/slice-series.sh` and `.claude/commands/slice.md` now carry
      the new content. *(completed: deploy-headless.sh's own built-in verify-deploy.sh pass
      reported 41 checks/0 failures; diff confirmed .claude/scripts/slice-series.sh,
      .claude/scripts/tests/test-slice-series.sh, and .claude/commands/slice.md are byte-identical
      to their source-store originals)*
- [x] VERIFY BY (a): run `next` against the real series document
      (`specs/.orchestration/slices/master-origin.json`) and confirm it returns exactly one id and
      exits 0. *(completed: `NEXT M9 declared=no state=-`, exit 0 -- the real series document's
      only slice id "a" matches no roadmap_milestones id, so every milestone reports uncovered,
      exactly as the plan's own risk table anticipated)*
- [x] VERIFY BY (a, ordering): reorder `roadmap_milestones` in a throwaway copy of
      `specs/state.json`, re-run `next` against it with no other input changed, and confirm the
      answer changes. **Do not mutate the real `specs/state.json`** — reordering it is `/roadmap`'s
      own authority, not this phase's. *(completed: in a throwaway sandbox, order (m1,m2) ->
      `NEXT m1`; order (m2,m1) -> `NEXT m2`, no other input changed; the real specs/state.json was
      never touched)*
- [x] VERIFY BY (c): in a sandbox (the suite's own `make_repo` fixture, or a throwaway clone),
      confirm `build --only <id>` creates exactly one ref and leaves the rest of the series
      untouched. Do not run `build` against the live repository's durable series document.
      *(completed: `build --only sliceA` created exactly one ref
      (refs/heads/slice/s1/sliceA) and sliceB's recorded fields were byte-identical before/after;
      the live repository's durable series document was never touched)*
- [x] VERIFY BY (d): trace `commands/slice.md` STEP 5 as deployed and confirm it prints exactly
      one push line. `/slice` is user-only and MUST NOT be invoked here (`rules/pr-prohibition.md`
      and the command's own Agent Restrictions section) — this is a read of the deployed
      instructions, not an invocation. *(completed: deployed STEP 5 prints exactly one
      `/please push` sample line; the `waits on` shape is gone; not invoked)*
- [x] VERIFY BY (grep): `grep -nEi 'score|weight|rank|fan.?out|topolog'` over the changed files
      returns nothing outside comments, confirming no ranker was introduced. *(completed: zero
      non-comment hits in the deployed and source-store slice-series.sh; the only hits in
      test-slice-series.sh are the static assertion's own grep/strings, and in slice.md a "no
      ranking" prose denial -- neither is ranker code)*
- [x] Run the scoped touched-path check over everything this task touched, and record in the
      phase's verification notes that the complete gate set is deferred to the orchestration
      close rather than independently run here. *(completed with exclusions -- see Reasoned
      Exclusions below: the no-argument `verify-touched.sh` run widened to 118 suites because the
      shared working tree currently carries other concurrent batch tasks' dirty files; the one
      suite covering this task's own edits (test-slice-series.sh) passed; two unrelated suites
      failed for reasons attributable to live concurrent-session activity, not this task's code)*

**Timing**: 0.75 hours

**Depends on**: 3

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: This phase asserts the redeploy changes only the deployed mirrors of the
three source-store files this task edited. Confirm at implementation time by diffing
`.claude/scripts/slice-series.sh` and `.claude/commands/slice.md` against their source-store
originals after the deploy; a wider deployed-tree delta means another extension's content moved
and is a finding to record, not to absorb silently.

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`, which is an implicit scope claim over the entire deployed tree

**Verification**:
- `bash .claude/scripts/verify-touched.sh` (no arguments, deriving its own touched-path set) is green — this is this phase's own in-dispatch obligation under `/orchestrate`. **Run with 2 of 118 selected suites failing; see Reasoned Exclusions below.**
- The complete gate set (`bash .claude/scripts/verify-deploy.sh`) is **deferred to the orchestration close**, discharged by the once-per-invocation batch gate stage, not independently run in this dispatch.
- `CORE_TEST_SUBJECT_MODE` is deliberately NOT set for the post-deploy suite run: after the redeploy the deployed copy is the current one, and the default `deploy-tree-first` resolution is now verifying the right file.
- All four VERIFY BY clauses above observed and their outputs recorded.

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| `test-gate-cache-equivalence.sh` (one of 118 suites the no-argument `verify-touched.sh` selected) | Unrelated to this task's edits: the suite exercises `verify-deploy.sh`'s gate-caching mechanism, has no reference to `slice-series.sh`, `test-slice-series.sh`, or `commands/slice.md`, and was pulled into the 118-suite selection only because the shared working tree currently carries other concurrent batch tasks' dirty files (confirmed: 15 of the 18 derived "touched" paths belong to tasks 586/664/665/707/708/709/716/718/milestones, not 711). It ran 11 of its 12 documented sub-cases to a clean PASS, then hit a 600s per-suite TIMEOUT -- a resource-contention artifact of running 118 suites concurrently with sibling `/orchestrate` batch dispatches, not a logic failure in any sub-case reached. | Log excerpt: "TIMEOUT: ...test-gate-cache-equivalence.sh exceeded the 600s per-suite bound and was killed" preceded by 11 `[PASS]` sub-case lines and zero `[FAIL]` sub-case lines; `grep -l 'slice-series\|slice\.md' test-gate-cache-equivalence.sh` returns no match. |
| `test-git-commit-scoped.sh` (one of 118 suites the no-argument `verify-touched.sh` selected) | Unrelated to this task's edits: the suite's sole failure is its own "Fixture containment" assertion that this live repository's `specs/events.jsonl` does not change during its AA8/AA9/AA10 sub-cases -- an assumption of exclusive repo access that does not hold while this is an actively-running, multi-task `/orchestrate` batch session (this task's own `update-phase-status.sh`/heartbeat side effects and/or sibling dispatches append to `specs/events.jsonl` during normal operation). 92 of 93 sub-cases in this suite passed, including every case that exercises the script's actual commit-scoping logic; the one failure is the environmental fixture-containment check itself, not a scoping regression. `grep -l 'slice-series\|slice\.md' test-git-commit-scoped.sh` returns no match. | Log excerpt: "[FAIL] Fixture containment: this repository's own specs/events.jsonl CHANGED during AA8/AA9/AA10 -- before=10a0fca6...340cf1 after=ec49f118...6744e7" with "Results: 92 passed, 1 failed" on the same suite run. |

Both exclusions satisfy the five-condition admission test: (1) a deliberate decision, not an
abandoned attempt -- cross-checked against `test-slice-series.sh` (the suite that DOES cover this
task's three edited files), which passed cleanly in this same run; (2) tightly scoped to these
two named suites, not "the rest of the phase"; (3) each carries a stated reason above; (4) each
is evidenced by a quoted log excerpt; (5) no residual work remains for a future dispatch of this
task -- the complete gate set (which includes these same two suites) is independently and
already deferred to the orchestration's once-per-invocation batch-close stage per this dispatch's
own Batch Gate Deferral directive, so re-verifying them is that stage's job, never a follow-up
task 711 itself would need to carry.

---

## Testing & Validation

- [ ] `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-slice-series.sh` passes after each of phases 1 and 2, with every pre-existing case still green.
- [ ] `bash agent-system/extensions/core/scripts/tests/test-slice-series.sh` passes after the Phase 4 redeploy with no env override.
- [ ] `next` on the real series document returns one id, and reordering `roadmap_milestones` in a throwaway copy changes that id with no other input changed.
- [ ] `build --only <id>` in a sandbox creates exactly one ref and leaves every other slice's recorded fields byte-identical.
- [ ] `commands/slice.md` STEP 5, as deployed, prints exactly one push line.
- [ ] A grep over the changed files finds no scoring, weighting, or fan-out-counting code.
- [ ] `bash -n` and `shellcheck` on `slice-series.sh` report no new findings.
- [ ] Gates 3 and 4 (doc-lint, task-reference lint) pass over the repository root after the markdown edit.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/slice-series.sh` — a fourth subcommand `next`, a `--only <id>` selector on `build`, exit code 31 `only_slice_unknown`, and updated SUBCOMMANDS/USAGE/EXIT CODES header blocks.
- `agent-system/extensions/core/scripts/tests/test-slice-series.sh` — a milestone-state fixture helper, 14 new behavioral cases, and one new static assertion.
- `agent-system/extensions/core/commands/slice.md` — STEP 5 narrowed to one `next` + `build --only` + one push line; STEP 6's rebuild-due bullet narrowed to `build --only`.
- The regenerated `.claude/` deploy tree (Phase 4), which is a disposable artifact, not a deliverable.
- `specs/711_build_one_slice_at_a_time/summaries/01_build-one-slice-at-a-time-summary.md` at completion.

## Rollback/Contingency

Phases 1-3 are additive source-store edits on `master` with per-substep commits, so the cheapest
revert is `git revert` of the phase commits — no working-tree discard is needed and none should
be attempted.

If a genuine rollback of uncommitted work becomes necessary, take the snapshot first per
`context/contracts/recovery.md`'s rollback rung (`bash .claude/scripts/git-snapshot.sh 711`, task
number explicit), then run the destructive command; the guard hook refuses it otherwise. For an
ordinary defensive checkpoint before risky work, use `git-snapshot.sh --no-revert` instead, which
is durable without reverting the tree.

If Phase 4's redeploy produces a wider deployed-tree delta than this task's three files, do not
revert the deploy: the deployed tree is regenerated from the source store by construction, so the
correct response is to record the finding and re-run `deploy-headless.sh` once the source-store
cause is understood. Nothing in this plan writes to `specs/state.json`'s `roadmap_milestones` or
to `specs/ROADMAP.md`, so no roadmap rollback is possible or needed.
