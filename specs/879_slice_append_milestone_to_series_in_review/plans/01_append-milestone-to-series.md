# Implementation Plan: Task #879

- **Task**: 879 - slice: append a milestone to a series while an earlier slice is in review
- **Status**: [NOT STARTED]
- **Effort**: 4.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/879_slice_append_milestone_to_series_in_review/reports/01_append-milestone-to-series.md
- **Artifacts**: plans/01_append-milestone-to-series.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting commit**: `6b7b7a68d6d505047d594bbe58b67b011f3e4c7b`

## Overview

Add an APPEND path to `/slice` so a milestone that completes while an earlier slice is in review
can be stacked on it: the existing series document gains exactly one slice and nothing already in
it changes. The whole effort lands in `agent-system/extensions/git/commands/slice.md` plus new
cases in `agent-system/extensions/git/scripts/tests/test-slice-series.sh` — research established
by live sandbox execution that `slice-series.sh` already does everything the stacking, drift, and
locked-field-preservation requirements ask for, so no script change is needed for the happy path.
Done when both entry points offer append on a byte-identical-locked draft, today's exit-29
refusal stands unchanged otherwise, a both-claimed path is disclosed before approval, a drifted
locked slice is reported and never rebuilt, and the suite plus `verify-deploy.sh` are green after
a redeploy.

### Research Integration

Findings carried into this plan, each executed in the research sandbox rather than read off
source:

- `ss_check_locked_slice_paths` admits append with no special case — a candidate declaring every
  locked id unchanged plus one id more passes `check` with exit 0.
- `build --only <new-id>` stacks the new slice on the locked slice's own commit via the existing
  `depends_on` edge and `ss_resolve_unmerged_base`, leaving the locked slice's recorded fields
  byte-identical (including its PR body file). A bare `build` would re-derive every non-`merged`
  slice, so the arm must name `--only` explicitly.
- `own_path_drift=yes rebuild_due=yes` already reports a drifted locked slice, and
  `build --only <new-id>` leaves it untouched.
- Path subtraction is mandatory: a new slice also claiming a locked slice's path refuses `24
  path_in_two_slices`.
- **Refuted premise, carried into Phase 1's design**: the continue step's stated trigger does not
  exist. STEP 6 never invokes `next` (the only `slice-series.sh next` call in the file is STEP 5
  item 2), and `ss_cmd_next` cannot report `declared=no` for a successor while the earlier slice
  is `open`. The append trigger must therefore be a NEW undeclared-ready-milestone computation,
  not an edit to an existing `declared=no` branch.
- **New hazard not in the task description**: `ss_check_locked_slice_paths` compares only `paths`
  and `old_path_claims`, never `state`, `commit`, `ref`, or `request_url`. A milestone-derived
  redraft that agrees on paths but resets `state` to `proposed` and drops `request_url` passes
  `check` with exit 0. This is why the candidate must be a jq add over the durable document's own
  bytes.
- **Full overlap is the one genuinely new hole**: a new milestone whose territory is wholly
  claimed by locked slices subtracts to zero paths; `check` passes (`files=0 lines=0`) and
  `build --only` writes an empty commit whose tree equals its parent's.
- The milestone-maturity predicate family does not distinguish "ready and already cut" — an
  already-open milestone keeps resolving as `milestone_maturity_candidate`'s answer, so the append
  arm needs a ready-AND-undeclared filter at the call site.

### Premise Re-Validation (Carried-Figure Discipline)

Every trigger-class line the dispatch extracted was re-derived at plan time against live state at
the starting commit. Result stated explicitly even where it only confirms the description:

| Dispatch line | Plan-time re-derivation | Verdict |
|---|---|---|
| Source store is the edit target under `agent-system/extensions/git/` | `.extensions.git.source_dir` resolves to `/home/benjamin/.config/nvim/agent-system/extensions/git`; all three subject files exist there | CONFIRMED |
| STEP 5 refuses whenever the durable document exists, escape is close-by-hand + `abandon` + re-cut | `commands/slice.md:953` carries the Decision D8 read-then-stop verbatim, naming exit `33` and directing the operator to close the request by hand | CONFIRMED |
| The continue path does not help: `next` answers `declared=no` and STEP 4 redraft meets STEP 5's refusal | REFUTED. `grep -n 'slice-series.sh next' commands/slice.md` returns exactly one line, 973, inside STEP 5 item 2; STEP 6 (line 1050 onward) never calls `next`. The `declared=no` branch is STEP 5's, unreachable on a continue invocation | REFUTED — design adjusted (see Phase 1) |
| `own_path_drift` reports a drifted locked slice and it is never rebuilt as a side effect | `ss_cmd_status` computes `own_path_drift` from `ss_slice_content_matches_work_ref`; `ss_cmd_build`'s `--only` arm skips every other slice before parent resolution, overlay, and compare-and-swap | CONFIRMED |
| A draft changing or dropping a pushed/open slice refuses with exit 29 | `ss_check_locked_slice_paths` carries three `ss_refuse 29 locked_slice_paths` sites (changed `paths`, changed `old_path_claims`, dropped non-`merged` id) | CONFIRMED |
| Exit 29 and exit 33 keep their meanings, asserted by the existing suite; new cases in `scripts/tests/test-slice-series.sh` | Exit table at `scripts/slice-series.sh:206` (`29 locked_slice_paths`) and `:221` (`33 abandon_open_request`); the suite's D9 section (from line 2652) asserts both, using the `base_doc`/`install_durable_doc` fixture convention | CONFIRMED |
| Research's baseline figure: 164 passed, 0 failed | Re-run at the starting commit: `Results: 164 passed, 0 failed`, exit 0 | CONFIRMED |
| Research's byte-identity claim for the three deployed `git` subjects | `cmp` on all three: `commands/slice.md`, `scripts/slice-series.sh`, `scripts/tests/test-slice-series.sh` all identical to source | CONFIRMED |
| Source file sizes cited by research (1422 / 1659 / 2979 lines) | `wc -l` agrees exactly | CONFIRMED |

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and no roadmap flag is set; `specs/ROADMAP.md`
was not consulted and is not written by this plan.

### Plan-Time Gate Baselines

Measured at the starting commit named in the metadata block above, recorded here so the
implementer compares against a number this plan committed to:

| Gate | Measured verdict at `6b7b7a68d` | Note |
|---|---|---|
| `test-slice-series.sh` (direct source-store run) | **164 passed, 0 failed, exit 0 — GREEN** | Absolute criteria are therefore correct and preferred for this suite |
| `verify-deploy.sh --only-gate 3` (doc-lint) | **FAIL, 1 issue** — `deployed script content drift: scripts/tests/test-claude-stop-notify.sh` (core) | Pre-existing `core` staleness named by the dispatch's own deploy-freshness notice |
| `verify-deploy.sh --only-gate 5` (content-hash equality) | **FAIL, 2 findings** — `core: Content differs from source: scripts/tests/test-claude-stop-notify.sh` and `core: ... hooks/claude-stop-notify.sh` | Same cause; cleared by Phase 3's redeploy |
| `verify-deploy.sh --only-gate 13` (whole-tree orphans) | **PASS** | |

Gates 3, 5, and 13 are this repository's deployed-vs-source drift gates, identified from
`scripts/gate-registry.data` by an `input_corpus` naming both `@extensions` and `.claude` — never
a gate-number list frozen in prose. Because Phase 3 declares `` `__WHOLE_TREE__` ``, gates 3 and
5 are phrased in Phases 1 and 2 as deferred BY NAME to Phase 3 rather than asserted absolutely
there.

## Goals & Non-Goals

**Goals**:

- An append path reachable from both places the operator meets the wall: STEP 5's Decision D8
  site, and the continue step (STEP 6).
- The candidate is the durable document plus exactly one slice, constructed as a jq add over the
  durable document's own bytes, with every locked slice's FULL record — not merely its `paths` —
  preserved byte-identically.
- The new slice's `paths` are the new milestone's derived territory less every path a `pushed` or
  `open` slice already claims, matched with `_ss_path_matches_glob`'s own trailing-slash and
  shell-glob semantics.
- A path claimed by both the open slice and the new milestone is named to the operator before
  approval, with a statement of how its later content actually reaches review.
- The new slice stacks: `depends_on` names the series' last unmerged slice that has a commit, so
  the request opens against that slice's branch through the base resolution that already exists.
- One approval — STEP 4's existing proposal prompt — showing the locked slices as context and the
  new slice as the only change.
- A draft that would change or drop a pushed or open slice is refused with exit 29 exactly as it
  is today, and exits 29 and 33 keep their meanings for every existing caller.
- New cases in `scripts/tests/test-slice-series.sh` cover append, refusal, and drift.
- `verify-deploy.sh` passes after the redeploy.

**Non-Goals**:

- Changing a locked slice's declared `paths` — that is the superseding-cut record's subject.
- Reordering slices, or inserting a slice below an open one.
- Any push or forge write; `rules/pr-prohibition.md` reserves those to the user.
- Any change to `ss_cmd_next` or to `slice-series.sh`'s six-subcommand contract. The happy path
  needs none, and widening the script's surface works against the DONE WHEN clause demanding
  exits 29 and 33 keep their meanings.
- A fourth predicate in `milestone-maturity-lib.sh`. The ready-AND-undeclared filter is a one-line
  set difference at the call site; a library predicate would need its own row in
  `repo-level-declarations.md`'s comparison table and its own forbidden-substitution entry.
- A `context/contracts/slice-series.md` contract file and its `index-entries.json` entry. Research
  recommends one, but it answers no DONE WHEN clause here; it belongs in a separate task. Because
  no contract file is added, no `index-entries.json` edit is forced by this work.
- Clearing the pre-existing `core` deploy drift recorded in the baseline table above as a
  deliberate cleanup. Phase 3's redeploy clears it as a side effect; it is not this task's scope.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The arm writes a milestone-derived draft over the durable path, passing `check` while erasing the open request's `state` and `request_url`. `check` will not catch it. | H | M | Construct the candidate by jq-adding to the durable document's own bytes (Phase 1); Phase 2 asserts the locked slice's FULL record, not just `paths`, is byte-identical after the arm. |
| The arm calls bare `build`, re-deriving the open slice and moving its ref out from under its reviewer. | H | M | `--only <new-id>` stated in the command text (Phase 1); Phase 2 asserts the locked slice's `commit` and `ref` are unchanged after the append build. |
| Glob-semantics mismatch in the subtraction — a locked `dir/` entry not subtracting paths beneath it — produces a `24` refusal reading as a data-quality problem. | M | M | Mirror `_ss_path_matches_glob`'s trailing-slash normalization exactly; Phase 2's overlap case covers a directory-shaped locked entry. |
| The ready-AND-undeclared predicate silently regresses to today's behaviour unnoticed, because this repository has no in-flight series to exercise it. | M | H | Fixture-based suite coverage in Phase 2, never a live run. Stated plainly: on today's corpus the subtraction is a no-op and the new rule reduces to current behaviour here. |
| STEP 6 is already long and bullet-dense; another bullet is missed at read time. | M | M | Place the append bullet FIRST among "what is due" — it is the only one that can add a slice, and the operator's stated direction makes it the expected next action when a milestone completes. |
| Full overlap opens a pull request with no changes (empty commit, tree identical to parent). | H | L | Pre-approval stop in the command file (Decision D-1 below), named locked slice(s), remedy stated. |
| A concurrent sibling's in-flight source edit reappears as deploy drift after Phase 3's redeploy, and is misread as this task's regression. | M | M | Phase 3's criterion is scoped to findings attributable to this task's own paths; a `core`-extension finding appearing post-redeploy is attributable to a sibling's in-flight edit per the dispatch's concurrency note, and is reported rather than fixed. |

## Decisions

Two dispositions the research report left explicitly to planning, settled here:

**D-1 — The full-overlap disposition is a command-file pre-approval stop, not a script refusal.**
A new milestone whose derived territory is wholly claimed by locked slices subtracts to an empty
`paths` array; `check` passes and `build --only` writes an empty commit. A script-level refusal
for an empty-`paths` slice would change `check`'s behaviour for every existing caller and risks
catching a legitimately empty declaration elsewhere, against a DONE WHEN clause demanding the
existing exit codes keep their meanings. The command-file stop is the proportionate placement. It
names the locked slice(s) claiming every path and states the remedy: the new milestone's content
reaches review through those slices' own rebuilds, so there is nothing to append. If a future
record prefers a mechanical guard, it should take a NEW exit code rather than widening `25
glob_empty`, which an empty `paths` array cannot reach anyway (it contributes no glob entry to the
zero-hit scan).

**D-2 — Exit 29 is NOT extended to cover a locked slice's `state`, `request_url`, `ref`, or
`commit`.** The locked-state reset hazard is real and `check` does not catch it, but the DONE WHEN
clause requires exit 29 to keep its meaning for every existing caller, and the existing suite
asserts `29` on `paths`/`old_path_claims` grounds specifically. Widening it here would change what
an existing refusal means mid-task. The hazard is instead closed structurally for this arm: the
candidate is a jq add over the durable document's own bytes, so a reset shape cannot arise, and
Phase 2 asserts the locked slice's full record byte-identical after the arm. The hole remains open
for other callers; closing it generally — with a separate named exit code, not a widened 29 — is
recorded here as follow-up work outside this task's scope.

**D-3 — The ready-AND-undeclared predicate lives in `commands/slice.md`, not in
`milestone-maturity-lib.sh`** (research decision, adopted unchanged). A fourth library predicate
would need a row in `repo-level-declarations.md`'s comparison table and its own
forbidden-substitution entry; a one-line set difference at the call site does not earn that.

**D-4 — The continue-step entry point is a new STEP 6 bullet, not an edit to a `declared=no`
branch.** Forced by the refuted premise: no such branch exists on the continue path, and
`ss_cmd_next` will never produce that answer under the append precondition. `ss_cmd_next` and its
single existing caller are left untouched.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

Phases within the same wave can execute in parallel.

### Phase 1: The append arm in commands/slice.md [NOT STARTED]

**Goal**: Both entry points offer append when the draft leaves every locked slice
byte-identical, the candidate is built as a jq add over the durable document, the new slice's
paths are derived by subtraction, the shared-path and full-overlap disclosures are printed before
approval, and today's refusal stands unchanged in every other case.

**Tasks**:

- [ ] **STEP 5 entry point (Decision D8, around `commands/slice.md:953`)**: replace the terminal
      STOP with a branch. When the existing durable document's locked slices are each still
      declared with byte-identical `paths` and `old_path_claims` in the fresh draft, and the draft
      adds exactly one id, offer append; otherwise print today's refusal unchanged. Keep the
      existing printed diagnosis on BOTH branches (the durable path, the `status` output, each
      locked slice's `id`/`state`/`request_url`, and the exit-`33` consequence) — on the append
      branch it is the "locked slices as context" the approval prompt is required to show.
- [ ] **STEP 6 entry point (a new bullet in item 3's "only what is due" list, placed FIRST)**:
      compute the undeclared-ready-milestone set directly in the command file — enumerate
      `roadmap_milestones` in array order, skip `closed`, keep the ids
      `milestone_maturity_evaluate "$state_file" "$archive_file" "<id>"` returns `ready` for, and
      subtract every id the durable document already declares. Offer append for the first
      remaining id. Do NOT call `slice-series.sh next` on this path and do not alter the single
      existing call at line 973.
- [ ] **Candidate construction**: read the durable document at
      `specs/.orchestration/slices/<series_id>.json`, jq-add exactly one slice object, write the
      result to a throwaway candidate path, and `check` that. State explicitly in the command text
      that a milestone-derived redraft must never be written over the durable path, with the
      reason: `ss_check_locked_slice_paths` compares only `paths` and `old_path_claims`, so a
      redraft resetting `state` to `proposed` and dropping `request_url` passes `check` with exit
      0 while erasing the open request's tracking.
- [ ] **Path derivation by subtraction**: the new slice's `paths` are
      `milestone_maturity_member_file_scope "$state_file" "$archive_file" "<new milestone id>" <target> ${work_ref}`
      less every path any `pushed` or `open` slice claims, matched with `_ss_path_matches_glob`'s
      own trailing-slash normalization and shell-glob semantics so a directory-shaped locked entry
      subtracts everything beneath it.
- [ ] **Shared-path disclosure**: add one append-only line below STEP 4's six-line proposal table
      and above the approve question, in the same shape as the existing `moved` block, listing
      each shared path with the locked slice that keeps it, plus one sentence stating that its
      later content reaches review through that slice's own rebuild and not through the new slice.
      Name the second-order consequence in the same block: if the shared path drifted, the locked
      slice is `rebuild_due=yes` and pushing that rebuild needs `--force-with-lease` on a branch
      already under review — the operator's call, surfaced before approval rather than after.
- [ ] **Full-overlap stop (Decision D-1)**: when the subtraction yields an empty `paths` array,
      stop before approval, naming the locked slice(s) that claim every path and stating that the
      new milestone's content reaches review through those slices' rebuilds, so there is nothing
      to append.
- [ ] **Stacking**: `depends_on` names the series' last unmerged slice **that has a commit**. When
      the last unmerged slice is still `proposed` with no commit, disclose that
      `build --only` will print `SLICE <new> waiting unmerged_depends_on=<id>` and exit 0 without
      building, rather than letting an exit-0 run read as a successful append.
- [ ] **Build invocation**: the arm names `build --only <new-id>` explicitly, never a bare
      `build`. State the reason inline: `ss_cmd_build` re-derives every non-`merged` slice each
      invocation, so a bare `build` would rebuild the open slice.
- [ ] **Work-ref bookkeeping**: advance the recorded `work_ref.commit` to the tip the new slice is
      cut from, and say plainly in the command text that this is fallback accuracy and
      self-description — `work_ref.name` already resolves live and `work_ref.commit` is consulted
      only when the name does not resolve. Do not imply the advance is what makes append see the
      new content.
- [ ] **One approval**: reuse STEP 4's existing proposal table and its single `AskUserQuestion`
      with its existing four-option array. Add no second question anywhere in the arm.

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` run once over this phase's whole `Files to
modify` set returns `test-batch-admission-lib.sh`, `test-orchestrate-build-dispatch.sh`,
`test-slice-greenness.sh`, `test-slice-series.sh` — all four real suites, no sentinel — and the
covering check for this source-store edit awaiting redeploy is the direct source-store run
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-batch-admission-lib.sh,test-orchestrate-build-dispatch.sh,test-slice-greenness.sh,test-slice-series.sh`
rather than `verify-touched.sh`, which resolves its subjects from the deployed mirror first.

**Scope Hypothesis**: this phase asserts four edit sites in a single file — STEP 4's disclosure
block (below the six-line proposal table, above the approve question), STEP 5 item 1's Decision D8
branch, a new first bullet in STEP 6 item 3, and the shared append-arm body those three reach.
Carried from the research report's edit-surface finding and re-derived at plan time against
`commands/slice.md` at the starting commit (D8 at line 953, the sole `next` call at 973, STEP 6 at
1050, STEP 4's table and `AskUserQuestion` around 700-770). Confirm at implementation time with
`grep -n 'Decision D8\|^### STEP 6\|slice-series.sh next' agent-system/extensions/git/commands/slice.md`
before editing, since line numbers drift.

**Files to modify**:
- `agent-system/extensions/git/commands/slice.md` - the append arm: STEP 5 D8 branch, new STEP 6 first bullet, candidate construction and path subtraction, shared-path disclosure, full-overlap stop, stacking and build-invocation text, work-ref bookkeeping

**Verification**:
- The existing suite stays green at its recorded absolute baseline: `bash agent-system/extensions/git/scripts/tests/test-slice-series.sh` reports `164 passed, 0 failed`, exit 0 — absolute, because that suite is measured GREEN at the starting commit (see Plan-Time Gate Baselines).
- The four new arms are present in the SOURCE copy, confirmed by `grep -n` over
  `agent-system/extensions/git/commands/slice.md` itself — never over the deployed
  `.claude/commands/slice.md`, which is stale for this edit until Phase 3 redeploys.
- The deployed-vs-source drift gates (3 and 5, identified from `gate-registry.data` by an
  `input_corpus` naming both `@extensions` and `.claude`) are NOT asserted here: this phase's own
  committed source-store edit turns them red by construction, and they are deferred by name to
  **Phase 3**, the redeploy phase.

---

### Phase 2: Suite cases in test-slice-series.sh [NOT STARTED]

**Goal**: Append, refusal, drift, overlap, and full overlap are each covered by a case, following
the existing D9 section's `base_doc`/`install_durable_doc` fixture convention, with static
assertions over the new `slice.md` arms in the same `grep -n "$CMD"` style the file already uses.

**Tasks**:

- [ ] **(a) Append happy path**: a candidate equal to the durable document (one `open` slice with
      a `request_url`) plus one new slice passes `check` with exit 0; `build --only <new-id>`
      reports `base_commit=<locked commit> base_slice=<locked id>`; the new commit's parent is the
      locked slice's commit; and the locked slice's FULL record — not merely its `paths`, but
      `state`, `commit`, `ref`, `base_commit`, `base_slice`, and `request_url` — is byte-identical
      before and after. This is the assertion that closes the locked-state reset hazard per
      Decision D-2.
- [ ] **(b) A draft changing a locked slice's `paths` still refuses `29`** — re-asserted at the
      append call shape, not merely inherited from the existing D9 case.
- [ ] **(c) A draft dropping a locked `open` id still refuses `29`.**
- [ ] **(d) Drift**: after a commit touching a path the locked slice claims, `status` reports
      `own_path_drift=yes rebuild_due=yes` on the locked slice, and `build --only <new-id>` leaves
      both the locked slice's `commit` and its `ref` untouched.
- [ ] **(e) Overlap refuses `24`**, including a directory-shaped locked `paths` entry, so the
      subtraction's trailing-slash semantics are pinned.
- [ ] **(f) Full overlap**: pin Decision D-1's disposition — the script still passes `check` with
      `files=0 lines=0` and `build --only` still writes an empty commit (asserted at the script
      level), and the command file carries the pre-approval stop (asserted statically over `$CMD`).
- [ ] **Static assertions over `commands/slice.md`** in the existing `grep -n "$CMD"` style: the
      STEP 5 append branch preserves the D8 diagnosis on both branches; the new STEP 6 bullet is
      first in item 3's list and does not invoke `next`; the arm names `build --only`; the
      shared-path disclosure and full-overlap stop are both present; and the file still carries
      exactly one `slice-series.sh next` invocation.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` run once over this phase's whole `Files to
modify` set returns `test-slice-ci-tracker.sh`, `test-slice-gate-forecast.sh`,
`test-slice-greenness.sh`, `test-slice-series.sh`, `test-suite-selection-dual-copy.sh` — all real
suites, no sentinel — and the edited suite is itself the covering check, run true from its own
source copy as `bash agent-system/extensions/git/scripts/tests/test-slice-series.sh`.

**Scope Hypothesis**: this phase asserts six behavioural cases (a)-(f) plus a block of static
assertions over the new `slice.md` arms, added on top of the plan-time-measured baseline of 164
passing cases (re-derived at the starting commit, not carried from the research report). The
post-edit total is a hypothesis, not a fact: confirm by running the suite and reading its own
`Results: N passed, 0 failed` line rather than predicting N. Cases (a)-(e) are transcriptions of
behaviour the research sandbox already executed, so their expected outcomes are observations
rather than guesses.

**Files to modify**:
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - new append/refusal/drift/overlap cases in the D9 section's fixture style, plus static assertions over the new `slice.md` arms

**Verification**:
- Behavioural cases (a)-(e), and case (f)'s script-level half, pass on a direct source-store run:
  `bash agent-system/extensions/git/scripts/tests/test-slice-series.sh` — a true read, because
  these cases exercise `slice-series.sh`, whose deployed copy was confirmed byte-identical to
  source at the starting commit (re-confirm with `cmp` before relying on it, since Phase 1 does
  not touch that file but a redeploy has not yet run).
- The static assertions over `$CMD`, and case (f)'s command-file half, read the DEPLOYED
  `.claude/commands/slice.md` under `common_test_resolve_subject`'s `deploy-tree-first` semantics
  and are therefore stale for Phase 1's edit. They are deferred BY NAME to **Phase 3**, the
  redeploy phase, per the true-read obligation's mechanism (i) — run at or after the redeploy. No
  temporary overwrite of the deployed copy is performed, and no pre-redeploy green claim is made
  for them.
- Gates 3 and 5 are likewise deferred by name to **Phase 3**; no absolute pass is asserted on
  either before the redeploy runs.
- No existing case's expected exit code is altered: exits 29 and 33 keep their meanings for every
  existing caller, asserted by the pre-existing D9 and `abandon` cases continuing to pass
  unchanged.

---

### Phase 3: Redeploy, true read, and the close [NOT STARTED]

**Goal**: Regenerate the deployed tree so every subject resolves to current content, run the
whole suite as a true read including the static assertions deferred from Phases 1 and 2, and
confirm the deployed-vs-source drift gates against the recorded plan-time baselines.

**Tasks**:

- [ ] Re-read `agent-system/extensions/git/commands/slice.md` and
      `agent-system/extensions/git/scripts/tests/test-slice-series.sh` immediately beforehand, per
      the dispatch's concurrency note, confirming no sibling has changed them.
- [ ] Redeploy: `timeout 540 bash .claude/scripts/deploy-headless.sh`, invoked with the Bash tool
      `timeout` parameter raised to 600000 (not its 120000ms default), per
      `context/patterns/external-process-wait.md` Rule 1.
- [ ] Re-run the full suite from the source store — now a true read for every subject, including
      `$CMD`: `bash agent-system/extensions/git/scripts/tests/test-slice-series.sh`.
- [ ] Re-measure gates 3 and 5 and compare against the recorded plan-time baselines
      (gate 3: 1 issue; gate 5: 2 findings, both `core`).
- [ ] Run the scoped touched-path check over this task's own declared paths and record it as this
      phase's in-dispatch discharge.

**Timing**: 1 hour

**Depends on**: 2

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed `.claude/**` tree; declared as the reserved sentinel rather than as any real wide path
- `.claude-extensions.json` - rewritten by `deploy-headless.sh` as a side effect of regeneration

**Verification**:
- Full suite green as a true read: `bash agent-system/extensions/git/scripts/tests/test-slice-series.sh`
  exits 0 with `0 failed`, and its passing count is at or above the plan-time baseline of 164 plus
  the cases Phase 2 actually added (read from the suite's own `Results:` line, not predicted).
  Absolute, because this suite is measured GREEN at the starting commit.
- Gate 3 (doc-lint) and gate 5 (content-hash equality) report **no finding attributable to this
  task's own declared paths**, and the pre-existing `core` findings recorded in the Plan-Time Gate
  Baselines table — gate 3's single `scripts/tests/test-claude-stop-notify.sh` drift and gate 5's
  two `core` content differences — are cleared by this phase's regeneration. A NEW `core`-extension
  finding appearing after the redeploy is attributable to a concurrent sibling's in-flight
  source-store edit, not to this task; report it per the dispatch's concurrency note rather than
  fixing it.
- Gate 13 (whole-tree orphan detection) stays PASS, absolute, as measured at the starting commit.
- Scoped in-dispatch discharge under `/orchestrate`:
  `bash .claude/scripts/verify-touched.sh agent-system/extensions/git/commands/slice.md agent-system/extensions/git/scripts/tests/test-slice-series.sh .claude-extensions.json`
  — explicit paths, never the no-argument form, whose default derivation on this shared tree would
  sweep in every concurrent sibling's edits.
- **The complete gate set is deferred to the orchestration close** (the once-per-invocation batch
  gate stage, `context/contracts/batch-gate-stage.md`), not independently run as this phase's own
  criterion. It is owed, deferred, and never forgiven. The task's own DONE WHEN clause
  — `verify-deploy.sh` passes after the redeploy — is discharged at that close.

---

## Testing & Validation

- [ ] `bash agent-system/extensions/git/scripts/tests/test-slice-series.sh` exits 0 with
      `0 failed`, at or above the 164-case plan-time baseline plus Phase 2's additions.
- [ ] With one slice open and a second milestone complete, approving the proposal yields a series
      with both slices, the first slice's recorded fields byte-identical, and the second based on
      the first's branch (suite case (a)).
- [ ] A draft that would change or drop a pushed or open slice is refused with exit 29 exactly as
      it is today (suite cases (b) and (c)).
- [ ] A path claimed by both the open slice and the new milestone is named to the operator before
      approval (static assertion over the STEP 4 disclosure block).
- [ ] A drifted locked slice is reported and not rebuilt (suite case (d)).
- [ ] Exit 29 and exit 33 keep their meanings for every existing caller (pre-existing D9 and
      `abandon` cases pass unchanged).
- [ ] Gates 3, 5, and 13 are green for this task's own paths after the redeploy; the complete
      `verify-deploy.sh` set runs at the orchestration close.

## Artifacts & Outputs

- `agent-system/extensions/git/commands/slice.md` — the append arm at both entry points.
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` — six behavioural cases plus
  static assertions over the new arms.
- `.claude-extensions.json` and the regenerated `.claude/**` deploy tree (Phase 3 side effect).
- `specs/879_slice_append_milestone_to_series_in_review/plans/01_append-milestone-to-series.md` —
  this plan.

## Rollback/Contingency

Every edit is confined to two source-store files plus a regenerated deploy tree, so rollback is a
revert of those two files followed by a redeploy — no durable series document, ref, or forge
object is created by any phase of this plan.

- **Phase 1 or 2 goes wrong**: fix forward in the source file. If a genuine revert of uncommitted
  work is needed, take a snapshot first per `context/contracts/recovery.md`'s rollback rung
  (including its out-of-scope override flag for a deliberate whole-tree case), then revert. Do not
  emit a bare reverting `git-snapshot.sh` as a routine start-of-phase precaution; use
  `--no-revert` for an ordinary defensive checkpoint.
- **Phase 3's redeploy leaves the tree inconsistent**: re-run
  `timeout 540 bash .claude/scripts/deploy-headless.sh`. Never hand-patch a file under
  `.claude/**` as a substitute — that masks the divergence instead of fixing it.
- **The append arm proves unworkable mid-implementation**: reverting `commands/slice.md` restores
  today's exit-29 / Decision-D8 refusal exactly, since no script behaviour is changed by any phase.
