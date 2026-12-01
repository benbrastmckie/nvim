# Implementation Plan: Task #410

- **Task**: 410 - Close the result-sharing replay hole in `lake-build-guard.sh`: gate sharing on pre==post fingerprint
- **Status**: [IMPLEMENTING]
- **Effort**: 4 hours
- **Dependencies**: 170 (declared; archived with status `implemented` — not a live constraint, see Decisions)
- **Research Inputs**: specs/410_close_result_sharing_replay_hole_build_guard/reports/01_result-sharing-replay-hole-fix.md
- **Artifacts**: plans/01_result-sharing-replay-hole-fix.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/context/standards/artifact-management.md
  - .claude/context/reference/tasks.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/source-store-deploy-boundary.md
- **Type**: general
- **Lean Intent**: false

## Overview

`decide_sharing()` in `agent-system/extensions/core/scripts/lake-build-guard.sh` gates result
replay on four record properties (`state`, `post_fingerprint` vs. the waiter's current
fingerprint, `scope_key`, record age) and never consults the record's own `pre_fingerprint`,
which the record already persists. A source edit landing *while* a build is in flight is
therefore captured by `post_fingerprint` but not by `pre_fingerprint`; a later waiter whose own
fingerprint also incorporates that edit satisfies the post-fingerprint condition and replays a
green result for a tree that was never compiled. The fix adds one self-comparison condition —
the record's `pre_fingerprint` must equal its own `post_fingerprint`, failing closed on a
missing or empty value — plus the matching correction to the file header's authoritative
STALENESS POLICY, two regression cases pinning both directions of the narrowing, a mutation
check proving the new condition is load-bearing, and a redeploy so consumer repositories pick
the fix up. Done means: a raced record is refused, an unraced record still replays, the header
enumerates the new condition with condition 2's gloss corrected, the suite is green at its new
declared count, and the deployed tree matches the source store again.

### Research Integration

The research report (`reports/01_result-sharing-replay-hole-fix.md`) is integrated in full: its
located race window (`run_as_holder()`'s `pre_fp` at line 876 vs. `post_fp` at line 895), its
recommended fail-closed condition shape copied from the in-function `scope_key` precedent, its
fixture/concurrency idiom survey of the test suite (`build_fixture()`'s `FAKE_LAKE_SLEEP` and
`FAKE_LAKE_COUNTER` knobs, case 4's background-then-second-call shape, case 19's
identical-build-still-shares precedent, Mutation D's two-fixture mutation shape), and its
dependency resolution for #170. Two of its conclusions are corrected below by live
re-measurement.

#### Premise re-validation (Carried-Figure Discipline)

Every trigger-class line the dispatch flagged was re-checked against live source at starting
commit `19253550854a9cc40ded47f869819e29aa366343`:

| Claim | Verdict |
|-------|---------|
| `decide_sharing()` never reads `pre_fingerprint` | CONFIRMED. The function (`lake-build-guard.sh:603-633`) reads `state`, `post_fingerprint`, `scope_key`, `end_epoch` only. |
| Sharing is gated on four conditions in code | CONFIRMED, and the header enumerates five policy conditions (the fifth, `--no-share`, is enforced at the call site, `lake-build-guard.sh:972`). |
| `pre_fingerprint` is already persisted and read back | CONFIRMED. Written at `write_inflight_record()` (line 515), re-read at `finalize_record()` (line 533), re-written unchanged (line 540). No schema change needed. |
| The race window exists between pre- and post-build fingerprints | CONFIRMED. `run_as_holder()` computes `pre_fp` (line 876) before `run_lake_foreground` (line 890) and `post_fp` (line 895) after it. |
| Condition 2's "result predates the waiter's own edits" gloss | CONFIRMED present in the header's STALENESS POLICY block (lines 199-202). |
| Research's 51-passed/0-failed suite baseline | RE-MEASURED LIVE, UNCHANGED: `Passed: 51 / Failed: 0`, exit 0. |
| Dispatch: "deployed and source were byte-identical when this task was filed" | STILL TRUE TODAY. `diff -q` reports both `lake-build-guard.sh` and `tests/test-lake-build-guard.sh` byte-identical between the source store and `.claude/scripts/`. This **corrects** the research report's Recommendation 4 premise that the deployed `core` tree is stale for these files — it is not. The redeploy is still owed, because the source edit will create the drift. |
| Research: "no cross-references ... except the deployed mirror" | **PARTLY WRONG.** The research report checked only *other files*. There are four **in-file** cross-reference sites that the condition renumbering touches: line 188 (`scope_key (condition 5)`), line 480 (`condition 3 in the STALENESS POLICY above`), line 601 (`Every one of the five conditions`), and line 618 (`per the header's staleness policy condition 3`). Phase 1 must update all four; see Decisions. |

Two further live findings the research report did not surface:

- Line 188's existing `scope_key (condition 5)` is **already wrong today**: the enumerated list
  places `scope_key` at condition 3, not 5 (pre-existing numbering drift, independent of this
  fix).
- `test-lake-build-guard.sh` is registered in `run-all.sh`'s `LOAD_SENSITIVE_BASENAMES` array
  and is named in `scripts/lib/deploy-baseline-lib.sh` as an observed load-flaker. This raises
  the bar on the new race case's timing design — see Risks.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and no roadmap phases are required.

## Goals & Non-Goals

**Goals**:
- `decide_sharing()` refuses to share a record whose own `pre_fingerprint` and
  `post_fingerprint` differ, and fails closed on a missing or empty `pre_fingerprint`.
- The header's STALENESS POLICY enumerates the new condition with its rationale, condition 2's
  gloss is narrowed to what a post-only comparison can establish, and every in-file condition
  cross-reference stays accurate after renumbering.
- Two new regression cases pin both directions: a raced record is refused, an unraced record
  still replays.
- A mutation check proves the new condition is load-bearing rather than decorative (house style
  for this suite; strengthening beyond the dispatch's stated minimum — see Decisions).
- The deployed tree is regenerated so consumer repositories pick the fix up.

**Non-Goals**:
- No change to `compute_fingerprint()` — `stat` and `hash` modes stay exactly as they are.
- No change to the result-record schema, nor to the `REPLAY:`/`STATUS:` marker formats callers
  grep.
- No attempt to detect mid-build edits as they happen; the fix refuses to SHARE a raced result,
  it does not prevent the race.
- No repair of the pre-existing record-versioning phrasing in the header's `REVISED:` preamble
  (see Reasoned Exclusions).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The new race case is timing-sensitive and the suite is already a registered load-flaker (`run-all.sh`'s `LOAD_SENSITIVE_BASENAMES`) | H | M | Do NOT copy case 4's bare `sleep 0.3`. Gate the mid-build edit on an observable state transition using the suite's own bounded `wait_until` helper — poll `<root>/.lake/build-guard.result` for `state=in_flight` via the existing `read_result_field` reader, which proves `pre_fp` was already computed — then `wait "$PID"` on the known holder PID rather than racing another fixed sleep. |
| The new condition over-rejects and silently disables sharing wholesale | H | L | For an unraced build `pre_fp` and `post_fp` are computed over an unchanged tree and are equal by construction. Phase 1's gate is the *existing* suite staying at 51/0 — cases 4, 19, 20, Test E and Mutation D all assert the sharing path positively. Phase 2's inverse case pins it independently. |
| Condition renumbering leaves a stale in-file cross-reference | M | H (4 known sites) | Phase 1 enumerates all four sites (lines 188, 480, 601, 618) as explicit sub-steps, and closes with a `grep -n "condition [0-9]\|five conditions"` sweep over the whole file to confirm no stale reference survives. |
| A sibling task commits to the same tree mid-phase (6 concurrent plan-phase siblings this cycle) | M | M | Re-read each file immediately before editing; stage only this task's own hunks with an explicit file list; never a directory or glob `git add`; never `git-snapshot.sh` in its reverting default mode. No sibling declares either of this task's two files in its `file_scope`. |
| `.lake/` artifacts inside a fixture root perturb the fingerprint | L | L | `collect_fingerprint_files()` excludes `$root/.lake/*`, so the result record and capture files the new cases poll are outside the fingerprinted set. Confirmed by reading that function. |
| Suite header's declared PASS count drifts from reality | M | M | The count is a hand-written doc claim with no mechanical check, so it is updated in the SAME sub-step as each case/mutation addition rather than in a trailing cleanup, keeping every commit self-consistent. |

## Decisions

- **The new condition is inserted as policy condition 3**, immediately after the existing
  post-fingerprint condition, because both are fingerprint-fidelity conditions and adjacency
  keeps the policy narrative coherent. This renumbers `scope_key` to 4, max-age to 5, and
  `--no-share` to 6, which is precisely why Phase 1 must repair the four in-file
  cross-references. The alternative — appending the new condition as #6 to avoid renumbering —
  was rejected: it would place a record-internal fidelity condition after `--no-share`, which is
  a caller flag and not a record property at all, and it would leave line 188's already-wrong
  "condition 5" uncorrected.
- **Line 188's pre-existing numbering error is corrected in Phase 1**, not deferred. The block
  is being renumbered in that same phase; leaving a known-wrong cross-reference inside an edited
  block would be new drift, not preserved scope.
- **Fail-closed on a missing or empty `pre_fingerprint`**, matching the existing `scope_key`
  treatment verbatim in shape (`[ -n "$x" ] && [ "$x" = "$y" ] || return 1`). This also covers
  any hand-written or pre-existing record lacking the field, in the conservative direction the
  header already commits to.
- **Mutation M is in scope**, though the dispatch's ACCEPTANCE names only the two regression
  cases. Every comparable fix in this suite carries a mutation (A-L), the suite's own header
  advertises the mutation section as covering its fixes, and without one the new condition's
  load-bearingness rests on a one-time manual observation rather than a permanent in-suite
  check. This is a deliberate, documented widening of ~35 lines in an already-touched file, not
  a silent one.
- **Dependency #170 is not a live serialization constraint.** Re-verified: it is at
  `specs/archive/170_isolate_shell_suites_from_host_state/` with `.return-meta.json` status
  `implemented`. The dispatch's instruction to serialize behind it is already satisfied by its
  completion; its omission of `test-lake-build-guard.sh` from its own `file_scope` was because
  that suite's memory-axis isolation needed no further edit, not because work was left open.
  Settled at task creation and not re-litigated here — recorded only because the dispatch asked
  that the predecessor's footprint be noted when the task was picked up.
- **Phase ordering puts the fix before the tests.** A tests-first ordering would close Phase 1
  on a deliberately red suite, which phase closure does not admit. Non-vacuousness is instead
  secured permanently by Mutation M (Phase 3), which is strictly stronger than a one-time red
  observation.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |

Phases within the same wave can execute in parallel.

### Phase 1: Add the pre==post sharing condition and bring the STALENESS POLICY into sync [COMPLETED]

**Goal**: `decide_sharing()` refuses a record whose tree moved across its own build, and the
file header's authoritative policy statement describes the code accurately, including every
in-file condition cross-reference.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/lake-build-guard.sh` immediately before
      editing (6 concurrent plan-phase siblings share this tree; none declares this file).
      *(completed)*
- [x] In `decide_sharing()`, immediately after the existing `post_fingerprint` comparison, add
      the self-comparison condition: read `pre_fingerprint` via `get_record_field`, then
      `[ -n "$pre_fp" ] && [ "$pre_fp" = "$post_fp" ] || return 1`. `post_fp` is already in
      scope from the preceding block — do not re-read it. Carry a brief comment in the same
      style as the adjacent `scope_key` block, naming the fail-closed treatment and the policy
      condition number. *(completed)*
- [x] In the header's STALENESS POLICY block, insert the new condition as **condition 3**,
      stating that the record's own `pre_fingerprint` must equal its own `post_fingerprint`
      (the tree did not move while the build that produced the record was running), that a
      missing or empty `pre_fingerprint` is treated as not shareable, and why: the post-build
      fingerprint is computed after the wrapped build exits, so it already incorporates an edit
      made mid-build, and a waiter whose own fingerprint incorporates that same edit would
      otherwise satisfy condition 2 and replay a result for a tree that was never compiled.
      *(completed)*
- [x] Renumber the following conditions in that block: `scope_key` 3 -> 4, max-age 4 -> 5,
      `--no-share` 5 -> 6. *(completed)*
- [x] Narrow condition 2's gloss (currently "This is the 'result predates the waiter's own
      edits' guard") so it claims only what a post-only comparison establishes: that the tree
      has not moved since the build FINISHED. State that condition 3 is what rules out a tree
      that moved DURING the build. *(completed)*
- [x] Update the fingerprint-asymmetry paragraph's "conservative in only one direction" claim
      if, and only if, the new condition makes its current wording inaccurate; re-read it
      before deciding, and leave it alone if it is still true as written. *(completed: re-read —
      still accurate as written, left unchanged)*
- [x] Repair the four in-file cross-reference sites: line 188's `scope_key (condition 5)` ->
      condition 4 (this corrects a pre-existing error, see Decisions); line 480's `condition 3
      in the STALENESS POLICY above` -> condition 4; line 601's `Every one of the five
      conditions` -> six; line 618's `per the header's staleness policy condition 3` ->
      condition 4. Locate each by content, not by the line number quoted here — line numbers
      drift as the header block grows. *(completed)*
- [x] Sweep for survivors: `grep -n 'condition [0-9]\|five conditions\|six conditions'
      agent-system/extensions/core/scripts/lake-build-guard.sh` and confirm every hit names the
      post-renumbering number. *(completed: all hits confirmed post-renumbering)*
- [x] Confirm no task-number reference was introduced (nothing landing under `agent-system/**`
      may cite one). *(completed: diff grep confirmed clean)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/lake-build-guard.sh` — the selector resolves this path to `test-deploy-baseline-lib.sh`, `test-gate-lock.sh`, `test-lake-build-guard.sh`, `test-lean-comparator-run.sh`, `test-lean-sorry-census.sh` and `test-orchestrate-cycle-plan.sh`, of which `test-lake-build-guard.sh` is the suite that actually exercises `decide_sharing()` through real subprocess invocations.

**Files to modify**:
- `agent-system/extensions/core/scripts/lake-build-guard.sh` - add the pre==post condition to `decide_sharing()`; insert the new STALENESS POLICY condition 3, renumber 3-5 to 4-6, narrow condition 2's gloss, and repair the four in-file condition cross-references

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-lake-build-guard.sh` reports
  `Passed: 51 / Failed: 0` and exits 0 — unchanged from the recorded baseline below. This is the
  load-bearing check for this phase: cases 4, 19, 20 and Test E all assert the sharing path
  POSITIVELY, and Mutation D asserts an identical-full-build sequence still shares, so a
  condition that over-rejected and disabled sharing wholesale would turn several of these red
  rather than leaving the count intact.
- `bash agent-system/extensions/core/scripts/verify-touched.sh
  agent-system/extensions/core/scripts/lake-build-guard.sh` is green at its narrowed suite set
  (see the recorded baseline below for the measurement at the starting commit).
- `bash -n agent-system/extensions/core/scripts/lake-build-guard.sh` parses, and
  `shellcheck` (if present) reports no new finding on the edited function.
- The cross-reference grep sweep above returns only post-renumbering numbers.

---

### Phase 2: Pin both directions of the narrowing with two regression cases [COMPLETED]

**Goal**: a raced record is provably refused and an unraced record provably still replays, both
asserted by the suite rather than by inspection.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/tests/test-lake-build-guard.sh` immediately
      before editing. *(completed)*
- [x] Add **case 35** (raced build is not shared): build a fresh fixture root via
      `build_fixture "$WORKDIR/case35"` (a fresh root per case is required, not merely tidy —
      see the suite header's fixture-reuse hazard). Background a first
      `FAKE_LAKE_COUNTER=... FAKE_LAKE_SLEEP=2 run_guard "$CASE35_ROOT" build build &` and
      capture its PID. Wait for the build to be genuinely in flight with the suite's own bounded
      helper — `wait_until 100 '[ "$(read_result_field state
      "$CASE35_ROOT/.lake/build-guard.result")" = "in_flight" ]'` — which proves `pre_fp` has
      already been computed and recorded; do NOT substitute a bare fixed sleep. Then make a real
      content edit to a fingerprinted source (`echo "def foo := 424242" >
      "$CASE35_ROOT/src/Foo.lean"`, size-changing so it is unambiguous within one wall-clock
      second, following case 5's precedent). `wait "$PID"`. Then issue a second, equivalently
      scoped `run_guard "$CASE35_ROOT" build build`, capturing its stderr. Assert: both guard
      invocations exit 0; the fake-lake counter reads **2** (a real second build ran); and the
      second invocation's stderr does **not** contain `lake-build-guard: REPLAY:`. *(completed)*
- [x] Add **case 36** (unraced build is still shared): a fresh fixture root, two sequential
      identically-scoped `run_guard ... build build` calls with no edit between them. Assert:
      both exit 0; the counter reads **1**; and the second invocation's stderr **does** contain
      `lake-build-guard: REPLAY:`. This is deliberately its own case rather than a reuse of case
      19 so that the fix's narrowing effect is pinned independently of case 19's continued
      passing, and it adds the REPLAY-marker assertion case 19 does not make. *(completed)*
- [x] Update the suite header's accounting in the same sub-step as each case lands, so every
      commit is internally consistent: the acceptance-mapped case count (34 -> 36), the
      case-level pass count (36 -> 38, since 12 and 27 each split in two), and the total
      declared `[PASS]` line count (51 -> 53). Add a short clause naming what the two new cases
      cover. *(completed)*
- [x] Confirm no task-number reference was introduced. *(completed: diff grep confirmed clean)*

**Timing**: 1.25 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-lake-build-guard.sh` — the selector resolves this path to `test-deploy-baseline-lib.sh`, `test-gate-lock.sh`, `test-lake-build-guard.sh`, `test-lean-sorry-census.sh` and `test-orchestrate-cycle-plan.sh`, and the edited file IS `test-lake-build-guard.sh`, which is run in full by that pass.

**Scope Hypothesis**: this phase asserts exactly two new cases and a post-phase suite total of
53 passes (51 baseline + 2). Confirm at implementation time by running the suite and reading its
own summary line rather than trusting this arithmetic; if the observed total differs, stop and
reconcile the header's declared count against the real one before closing the phase.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-lake-build-guard.sh` - add case 35 (raced build refused) and case 36 (unraced build still shared); update the header's case and PASS-line accounting

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-lake-build-guard.sh` reports
  `Passed: 53 / Failed: 0` and exits 0.
- Case 35 and case 36 each appear as a named `[PASS]` line in that output.
- The suite header's declared counts match the summary line the run actually printed.
- `bash agent-system/extensions/core/scripts/verify-touched.sh
  agent-system/extensions/core/scripts/tests/test-lake-build-guard.sh` is green.

---

### Phase 3: Prove the new condition is load-bearing with a mutation check [COMPLETED]

**Goal**: disabling the new condition demonstrably breaks case 35 while leaving case 36's
sharing intact, pinning non-vacuousness permanently in the suite rather than in a one-time
observation.

**Tasks**:
- [x] Re-read the test suite immediately before editing. *(completed)*
- [x] Add **Mutation M**, following Mutation D's two-fixture shape verbatim: `sed` the
      `pre_fingerprint` self-comparison line out of a copy of the guard into
      `$MUTANT_DIR/no-prepost.sh` (forcing it always-true), `chmod +x` it, then run two
      scenarios against it on two separate fresh fixture roots — the case-35 raced sequence and
      the case-36 unraced sequence. *(completed)*
- [x] Assert: against the mutant, the raced sequence wrongly shares (**1** invocation instead of
      2, i.e. case 35's assertion goes red), while the unraced sequence still shares (**1**
      invocation, case 36 unaffected). Report an unexpected pair as an explicit
      `common_test_fail` naming both counts — inconclusive and recorded, never silently
      skipped, matching Mutation D's failure branch. *(completed)*
- [x] Keep the mutant's `sed` pattern anchored to the exact line Phase 1 authored, so a future
      reformat of that line turns the mutation red (visibly) rather than making it silently
      vacuous. *(completed: pattern also verified via grep -c == 1 at test-run time, reported in
      the mutation's own pass/fail message)*
- [x] Update the suite header's accounting in the same sub-step: the mutation range (`A-L` ->
      `A-M`), the mutation-check count (12 -> 13), and the total declared `[PASS]` line count
      (53 -> 54). *(completed)*
- [x] Confirm no task-number reference was introduced. *(completed: diff grep confirmed clean)*

**Timing**: 0.75 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-lake-build-guard.sh` — the selector resolves this path to `test-deploy-baseline-lib.sh`, `test-gate-lock.sh`, `test-lake-build-guard.sh`, `test-lean-sorry-census.sh` and `test-orchestrate-cycle-plan.sh`, and the edited file IS `test-lake-build-guard.sh`, which runs the new mutation check in full under that pass.

**Scope Hypothesis**: this phase asserts exactly one new mutation check and a post-phase suite
total of 54 passes (53 + 1). Confirm against the suite's own summary line at implementation time,
not against this arithmetic.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-lake-build-guard.sh` - add Mutation M (disable the pre==post condition; raced sequence must wrongly share, unraced sequence unaffected); update the header's mutation-range and PASS-line accounting

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-lake-build-guard.sh` reports
  `Passed: 54 / Failed: 0` and exits 0.
- Mutation M's `[PASS]` line names both observed invocation counts, so a reader can see the
  mutation actually bit rather than trusting the pass alone.
- Deliberate check that the mutation is not vacuous: confirm the `sed` pattern matches exactly
  one line in the guard (`grep -c` the pattern) — a zero-match `sed` would leave the "mutant"
  byte-identical to the fixed guard and the check would pass for the wrong reason.

---

### Phase 4: Redeploy to the deployed tree and close out [COMPLETED]

**Goal**: consumer repositories pick the fix up — the deployed `.claude/` mirror of both edited
files matches the source store again.

**Tasks**:
- [x] Confirm Phases 1-3 are committed and the source store is the only thing that changed:
      `git status --short` over the two source paths. *(completed: both paths clean)*
- [x] Record the pre-deploy drift as evidence the redeploy is actually needed:
      `diff -q agent-system/extensions/core/scripts/lake-build-guard.sh
      .claude/scripts/lake-build-guard.sh` must now DIFFER (both files were byte-identical at
      the starting commit — see the premise re-validation table). *(completed: both files
      confirmed differing pre-deploy)*
- [x] Run `bash .claude/scripts/deploy-headless.sh` detached, under
      `context/patterns/bounded-build-waiter.md`'s bounded wait: a hard timeout, writer liveness
      via `kill -0` on the captured PID, one waiter per log. Never `ps | grep` or `pgrep -f`.
      *(completed)*
- [x] Verify the deploy landed: `diff -q` now reports both
      `.claude/scripts/lake-build-guard.sh` and `.claude/scripts/tests/test-lake-build-guard.sh`
      byte-identical to their source-store counterparts. *(completed: both files byte-identical;
      deploy-headless.sh's own post-deploy fast-gate separately reported 1/42 FAIL --
      validate-state.sh --deep: TODO.md/state.json desync, unrelated to this task's two edited
      files and attributable to the concurrent 6-sibling batch; recorded as a non-blocking
      issue-log entry, deferred to the batch gate close)*
- [x] If the deploy cannot be run in this dispatch (a blocked or unavailable deploy path), hand
      it off EXPLICITLY in the summary and the handoff's `blockers` array rather than closing
      silently — the dispatch's acceptance admits either a performed redeploy or an explicit
      hand-off, never neither. *(not applicable: the deploy ran and landed successfully)*
- [x] Record the issue-log entries this dispatch's phases accumulated (or attest explicitly that
      there were none). *(completed: 2 issue-log entries recorded -- a transient, unrelated
      case-3 suite flake under concurrent load in Phase 3, and the deploy-headless.sh fast-gate
      TODO.md/state.json desync above)*

**Timing**: 0.75 hours

**Depends on**: 3

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`, which is an implicit scope claim over the entire deployed tree that no real declared path can express

**Verification**:
- Both deployed files are byte-identical to their source-store counterparts (`diff -q` silent on
  each).
- The deployed suite runs green from its deployed location:
  `bash .claude/scripts/tests/test-lake-build-guard.sh` reports `Passed: 54 / Failed: 0`.
- Scoped touched-path check as this phase's own in-dispatch obligation:
  `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/lake-build-guard.sh
  agent-system/extensions/core/scripts/tests/test-lake-build-guard.sh` is green. Measured at the
  starting commit, that invocation selects **4** suites and passes all of them
  (`test-deploy-baseline-lib.sh`, `test-gate-lock.sh`, `test-lake-build-guard.sh`,
  `test-orchestrate-cycle-plan.sh`) — `4 passed, 0 failed, 0 skipped`. Expect that same
  four-suite selection; a different selection means the resolver's corpus moved and should be
  re-read, not assumed equivalent.
- The **complete gate set is deferred to the orchestration close** (the once-per-invocation
  batch gate stage, `context/contracts/batch-gate-stage.md`), not independently run in this
  dispatch. Record that deferral explicitly in this phase's verification notes. Under a
  standalone, non-orchestrated run with no such close to defer to, run
  `bash .claude/scripts/verify-deploy.sh` in full instead.

---

## Recorded Baselines

Measured at plan time against starting commit
`19253550854a9cc40ded47f869819e29aa366343`, and held fixed as the comparison point for every
phase above. Do not substitute a figure discovered mid-phase.

| Gate | Measured result at the starting commit |
|------|----------------------------------------|
| `bash agent-system/extensions/core/scripts/tests/test-lake-build-guard.sh` | `Passed: 51 / Failed: 0`, exit 0. GREEN — so the per-phase criteria above are phrased absolutely (51 -> 53 -> 54), not baseline-relative. |
| Source/deploy parity for the two task files | Byte-identical (`diff -q` silent on both) — the redeploy in Phase 4 is owed because this phase set creates the drift, not because drift pre-existed. |
| `bash agent-system/extensions/core/scripts/verify-touched.sh <both task paths>` | GREEN, exit 0: selects 4 suites (`test-deploy-baseline-lib.sh`, `test-gate-lock.sh`, `test-lake-build-guard.sh`, `test-orchestrate-cycle-plan.sh`) and reports `4 passed, 0 failed (0 expected, 0 NEW), 0 skipped`, with `0 owed, 0 no-suite-by-class` across both touched paths. No `__FULL_SWEEP__` sentinel. |
| `suite_selection_select` over the task's whole file set, called directly against the library | 6 names: the four above plus `test-lean-comparator-run.sh` and `test-lean-sorry-census.sh`. The two figures differ because the direct library call resolved against the deployed/sibling fallback corpus while `verify-touched.sh` used its own default/explicit-map/declared backend; the per-phase Tier Justifications above name the library-level resolution (what the plan validator checks against), and Phase 4's criterion names what `verify-touched.sh` actually runs. Note: only `test-lake-build-guard.sh` genuinely exercises the edited code — the others co-resolve through the selector's literal-basename grep stratum. |

## Reasoned Exclusions

- **The header's `REVISED:` preamble phrasing (line 188 region) is not rewritten.** Its "the
  prior text below governed source change alone" framing is phrasing relative to an unstated
  past, which `rules/no-record-versioning-in-deliverables.md` forbids in deliverables. It is
  pre-existing, it is not what this task was filed to fix, and rewriting that paragraph's
  narrative framing would widen the diff well past the defect. What this plan DOES do inside
  that line is correct its factually wrong condition number (5 -> 4), which is required by the
  renumbering. New prose authored by Phase 1 must not add any further record-versioning
  language.
- **No mid-build-edit DETECTION mechanism is added.** Explicitly a dispatch non-goal; the fix
  refuses to share a raced result.

## Testing & Validation

- [ ] `bash agent-system/extensions/core/scripts/tests/test-lake-build-guard.sh` -> 51/0 after
      Phase 1 (unchanged baseline: the fix narrows sharing without disabling it).
- [ ] Same suite -> 53/0 after Phase 2, with cases 35 and 36 both named in the output.
- [ ] Same suite -> 54/0 after Phase 3, with Mutation M naming both observed invocation counts.
- [ ] Mutation D still passes at every phase (the pre-existing scope_key non-vacuousness check
      must not be collaterally broken).
- [ ] `bash -n` parses the guard and the suite after every edit.
- [ ] `bash agent-system/extensions/core/scripts/verify-touched.sh <this phase's paths>` green at
      each phase.
- [ ] Deployed-vs-source byte identity for both files after Phase 4.
- [ ] `bash .claude/scripts/tests/test-lake-build-guard.sh` -> 54/0 from the deployed location.
- [ ] No task-number reference anywhere under `agent-system/**` in this task's diff.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lake-build-guard.sh` — `decide_sharing()` carries the
  pre==post condition; the STALENESS POLICY enumerates six conditions with condition 2's gloss
  corrected and all four in-file cross-references accurate.
- `agent-system/extensions/core/scripts/tests/test-lake-build-guard.sh` — cases 35 and 36,
  Mutation M, and updated header accounting (36 acceptance-mapped cases, 38 case-level passes,
  mutations A-M, 54 declared `[PASS]` lines).
- A regenerated deployed `.claude/` tree (whole-tree claim, declared in Phase 4).
- `specs/410_close_result_sharing_replay_hole_build_guard/summaries/01_*-summary.md` at
  completion.

## Rollback/Contingency

Each phase is a single-file, self-contained edit committed on its own, so the ordinary recovery
posture is **fix forward**: correct the source rather than discarding work. Per-phase reverts:

- Phase 1 red (the existing suite drops below 51/0): the new condition is over-rejecting. Read
  which case went red — a case-4/19/20/Test E failure means the condition is firing on an
  unraced record, which points at an empty `pre_fingerprint` read rather than at the comparison
  itself. Fix forward; `git revert` of that one commit restores the prior behavior if needed.
- Phase 2 red: case 35 passing for the wrong reason (2 invocations because the second call never
  saw a complete record) is the hazard to rule out first — assert the record's `state=complete`
  before the second call if so. Case 36 red means the fix went too far; that is a Phase 1
  defect, not a Phase 2 one.
- Phase 3 inconclusive: an unexpected invocation-count pair is recorded as a named failure, not
  skipped. A zero-match `sed` pattern is the most likely cause; re-anchor it to the line as
  Phase 1 actually wrote it.
- Phase 4: a redeploy is idempotent and re-runnable; a failed deploy leaves the source store
  correct and committed, so the contingency is to hand the redeploy off explicitly rather than
  to revert any source work.

Should a genuine whole-tree rollback of uncommitted work become necessary, use the
snapshot-then-rollback recipe in `context/contracts/recovery.md`'s rollback rung (including its
out-of-scope override flag) — never a bare precautionary `git-snapshot.sh` in its default
reverting mode, and never while six sibling dispatches share this working tree.
