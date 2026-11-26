# Implementation Plan: Task #696

- **Task**: 696 - Narrow the orchestration batch-gate stage's own verify-deploy invocation
- **Status**: [IMPLEMENTING]
- **Effort**: 4 hours
- **Dependencies**: None blocking. Serializing edges owed only if the implementation ends up
  editing `scripts/verify-deploy.sh` or `lib/deploy-baseline-lib.sh` (task 586) or
  `lib/suite-selection-lib.sh` / the suite-selection data files (task 726) — this plan is
  deliberately designed so that neither happens; see Goals & Non-Goals.
- **Research Inputs**: `specs/696_narrow_batch_gate_stage_verify_deploy_invocation/reports/01_narrow-batch-gate-verify-deploy.md`
- **Artifacts**: plans/01_narrow-batch-gate-verify-deploy.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

The batch-gate stage fires on the wrong predicate (`.implement_agents` non-empty) and then runs
the complete, unnarrowed `verify-deploy.sh` battery twice with no bound on its wall clock. This
plan adopts remedy (a) in a **refined** form — a corpus-matched narrowed tier, not a bare no-op —
and remedy (d) as an internal timeout; it explicitly rejects remedies (b) and (c) and records why.
When no task's `invocation_modified_files` intersects the deploy tree, the stage substitutes a
single corpus-matched gate selection (`--only-gate 10`) for the full battery, marks the resulting
`batch_gate` record as narrowed, withholds every discharge path that means "a complete unnarrowed
battery was clean", and still removes the batch-gate-pending marker so unfiltered verification is
not left wedged. All edits land in the source store and are redeployed.

### Research Integration

The research report verified causes 1, 2, and 3 against current source and corrected cause 4: the
540-second kill-0 loop the dispatch attributes to this stage belongs to a *different* dispatch
(`orchestrate-cycle-plan.sh`), while this stage's own launch is fire-and-forget and never awaited
(`context/contracts/batch-gate-stage.md`, "Detachment Mechanics"). The report's two
remedy/contract collisions are adopted as this plan's rejection rationale for (b) and (c). Two
additional mechanisms this plan carries were found at plan time and are not in the report:

1. **Marker symmetry.** The existing trigger no-op exits at script line ~141, *before* the
   batch-gate-pending marker removal at the script's tail. That is safe today only because the
   marker's writer (`orchestrate-cycle-plan.sh`, the `_bgp_implement_count` block) gates on the
   **same** `.implement_agents` predicate — writer and no-op are mutually exclusive by
   construction. A new `invocation_modified_files`-based skip breaks that symmetry: the marker
   *would* exist, and leaving it would make every unfiltered `verify-deploy.sh`/`run-all.sh`
   invocation refuse itself (DEFERRED) for up to `BATCH_GATE_MARKER_STALE_SEC` (default 3600s).
   The narrowed path must therefore still reach marker removal.
2. **Gate 10 is not optional for a specs-only batch.** `gate-registry.data` declares gate 10's
   `input_corpus` as exactly `specs/state.json,specs/TODO.md`, and `validate-state.sh`'s own live
   caller enumeration confirms gate 10 (`--deep`, no `--strict`) is the only lifecycle-reachable
   deep state validation — no per-task postflight runs it. A total no-op on a specs-only batch
   would therefore drop the one gate whose declared corpus actually matches that batch's own
   edits. This is why remedy (a) lands here as a narrowed tier rather than a bare skip.

### Premise Re-Validation (Carried-Figure Discipline)

Each extracted trigger line was checked against live state at plan time. Results, stated
explicitly even where unchanged:

| Carried claim | Status at plan time |
|---|---|
| Cause 1: trigger reads `.implement_agents`, never `.invocation_modified_files` | **Confirmed unchanged.** `orchestrate-batch-gate.sh` lines 137-142; `.invocation_modified_files` already read at the Attribute step (line ~248). |
| Cause 2: Capture/Confirm pass no narrowing flag | **Confirmed unchanged.** Both calls pass only `"$PROJECT_ROOT"`; the header still states "full depth (no `--skip-slow`), explicit TARGET, exactly once". |
| Cause 3: `--skip-unchanged` "simply not passed" | **Confirmed, but understated.** `deploy_findings_snapshot()` in `lib/deploy-baseline-lib.sh` *unconditionally filters it out* with a stderr warning, for all six call sites. Passing it at this call site is structurally unreachable, not merely omitted. |
| Cause 4: no timeout in `orchestrate-batch-gate.sh` | **Confirmed unchanged.** `grep -c timeout` over the script returns 0. |
| Cause 4: "540-second kill-0 wait window" for this stage | **Stale / misattributed.** This stage's launch is fire-and-forget, never awaited. The 540s idiom belongs to the `orchestrate-cycle-plan.sh` dispatch. The 18-minute cost floor is real; the "three wait rounds per invocation" arithmetic is not. |
| Remedy (c): `--gate8-touched` narrows a specs-only batch to the empty set | **False.** `specs/**` paths carry no map/class row, so `lib/unmapped-fallback-lib.sh` classifies them OWED and selects the whole fallback set. Also explicitly rejected for this call site by `context/contracts/batch-gate-stage.md`'s "Suite-Level Narrowing Convergence (Gate 8)" section. |
| Non-negotiable invariant (complete gate set once per deploy-tree-touching batch) | **Confirmed still carried** by `batch-gate-stage.md`'s Trigger section. Preserved by this plan: the narrowed tier fires only when the batch does **not** touch the deploy tree, is labelled narrowed in the record, and discharges nothing. |
| "tests/test-gate-lock.sh and tests/test-lint-unit-integration-boundary.sh are currently red" | **Half stale.** Re-run 2026-11-26: `test-gate-lock.sh` is **GREEN** (27 passed, 0 failed). `test-lint-unit-integration-boundary.sh` is **still RED** (14 passed, 1 failed; 4 violations across 212 discovered suites). The baseline-relative acceptance criterion below names **one** standing red suite, not two. |
| "184 test-*.sh suites on disk" / "roughly 210 suite files" | **Drifted.** 183 under the core source store; 212 discovered across the deployed tree. No figure in this plan depends on the exact count. |
| "7 map rows / 2 noclass rows" (remedy (c) data) | **Not re-measured** — remedy (c) is rejected below, so the figure is not load-bearing for this plan. Owned by task 726. |

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was supplied in this dispatch; no roadmap phases are added.

## Goals & Non-Goals

**Goals**:
- Gate the batch-gate stage's own expensive battery on what the batch actually touched, reusing
  the existing `scopes_overlap` predicate from `lib/file-scope-overlap.sh` rather than authoring a
  second one.
- Substitute a corpus-matched narrowed gate selection for the full battery on a
  non-deploy-tree-touching batch, and label it as narrowed in the durable `batch_gate` record so
  no consumer can read it as a full-battery pass.
- Bound each Capture/Confirm invocation's wall clock internally, so a runaway surfaces as a
  blocking finding instead of as silent detached wall clock.
- Keep `context/contracts/batch-gate-stage.md` in exact agreement with what lands, and record the
  rejected alternatives on their own merits.
- Extend `scripts/tests/test-orchestrate-batch-gate.sh` with the two cases the dispatch asks for
  (specs-only batch narrows; deploy-tree-touching batch still runs the full battery once).

**Non-Goals**:
- **Remedy (b) (`--skip-unchanged`) is rejected.** `deploy_findings_snapshot()` filters the flag
  out unconditionally and documents why: a cache skip landing on one side of a pre/post findings
  diff is a correctness hole. Adopting (b) would require amending that shared library's policy for
  all six of its call sites, or bypassing the function and losing its SENTINEL/FINDING-line
  normalization. Neither is in scope here, and `lib/deploy-baseline-lib.sh` sits adjacent to task
  586's declared territory. The narrowed tier below delivers the cost reduction (b) was reaching
  for without touching the cache path at all.
- **Remedy (c) (`--gate8-touched`) is rejected.** Two independent reasons, either sufficient:
  `batch-gate-stage.md` already records a settled decision against narrowing this exact call site
  absent a periodic full-sweep cadence that does not yet exist; and `specs/**` paths resolve OWED
  to the whole unmapped fallback set, so (c) narrows a specs-only batch to 156 suites rather than
  to nothing. (a) and (c) are not additive — (a) already covers the case (c) was approximating.
- **No edit to `scripts/verify-deploy.sh`.** `--only-gate` already exists and already accepts a
  comma-separated id list; no change to the aggregator is needed. This keeps task 586's territory
  untouched.
- **No edit to `lib/suite-selection-lib.sh`, the suite-selection data files, or
  `lib/unmapped-fallback-lib.sh`.** Task 726's territory; reachable only through rejected remedy
  (c).
- **No edit to `orchestrate-build-dispatch.sh`'s `## Batch Gate Deferral` directive.** Task 599's
  surface (dispatch-time guidance to an agent) is distinct from this record's close-time
  invocation, and stays distinct.
- **No new repository-level declaration surface.** If task 599 stands one up for narrowing forms,
  the narrowed tier's gate list below is the value that surface should carry; this plan hardcodes
  it in one place with a named re-verification trigger rather than pre-building a declaration
  nobody consumes yet.
- No suite-cost work: deleting, optimizing, or demoting an indicted slow suite is task 586's
  subject and is not re-litigated here.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Narrowed path skips marker removal, wedging every unfiltered verification for up to 3600s | H | M | Phase 1 routes the narrowed path through the existing tail (marker removal always reached); a dedicated test case asserts the marker file is gone after a narrowed run. |
| A narrowed run's record is read downstream as a full-battery pass | H | M | Explicit `scope` / `narrowed_reason` fields on the `batch_gate` record; owed-sweep and close-obligation discharge gated on `scope == "full"` in addition to `gate_exit_code -eq 0`; contract amendment in Phase 3 states the distinction. |
| Owed-sweep rows stay open longer than today on a run of specs-only batches | M | H | Accepted deliberately and stated in the contract: the full-sweep obligation is deferred, never forgiven, and is discharged by the next batch that does touch the deploy tree. This is the honest reading of the non-negotiable invariant, not a weakening of it. |
| `--only-gate` whose every named gate SKIPs exits 2, which `deploy_findings_snapshot` turns into a `[SENTINEL]` finding | M | L | Gate 10 reads `specs/state.json`, which always exists in an orchestrated repo, so it never SKIPs. Phase 1 asserts a clean narrowed run produces zero findings against a healthy fixture. |
| `timeout ... bash -c 'source lib; fn'` re-sourcing proves non-hermetic (missing `common.sh`, `set -e` interaction with the lib's `read -d ''` heredoc) | M | M | Phase 2 requires the implementer to confirm the child-shell source works before committing; the documented fallback is a backgrounded subshell plus the `kill -0` bounded-waiter idiom from `context/patterns/bounded-build-waiter.md`. Either shape is internal to one file. |
| Added test cases trip gate 31's `lint-unit-integration-boundary` classification | L | L | New cases reuse the suite's existing stub helpers and introduce no heavyweight tool dependency; the suite's existing classification row is unchanged. Note that this lint is the one standing red suite (4 pre-existing violations) — a 5th violation would be a regression, the existing 4 are not. |
| Concurrent sibling (task 703) also declares `__WHOLE_TREE__` and edits `agent-system/extensions/core/**` | M | M | Re-read every file immediately before editing; stage only this task's own hunks by explicit file list; never run `git-snapshot.sh` in its reverting default mode; treat a build failure outside this plan's file list as possibly a sibling's in-flight edit. |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |

Phases are strictly sequential: Phases 1 and 2 edit the same Capture/Confirm region of one
script, Phase 3 documents what both landed, and Phase 4 deploys and verifies all of it.

---

### Phase 1: Deploy-tree predicate and corpus-matched narrowed tier [COMPLETED]

**Goal**: The stage consults what the batch actually touched and substitutes a corpus-matched
narrowed gate selection for the full battery when nothing under the deploy tree changed, without
ever presenting that narrowed run as a full-battery pass and without stranding the pending marker.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/orchestrate-batch-gate.sh` immediately before
      editing (concurrent sibling on the same tree). *(completed)*
- [x] Source `lib/file-scope-overlap.sh` using the same deploy-tree-first / source-store-fallback
      candidate-list resolution `update-task-status.sh`'s deploy-check block already uses,
      including the `if ! . "$LIB"; then` guard (a bare source aborts under `set -e` because of
      the library's `read -r -d ''` heredoc). *(completed)*
- [x] Compute the batch's union of `.invocation_modified_files[]` across every entry (not only
      `.task_numbers`), as a JSON array. *(completed)*
- [x] Decide the scope with `scopes_overlap "$union_json" '["agent-system", ".claude"]'`: a
      non-empty result means `scope=full` (today's behavior, byte-for-byte); an empty result means
      `scope=narrowed`. Treat an **absent or empty** union as `scope=full` — inconclusive input
      must never buy a narrowed run, mirroring the deploy-check block's own
      inconclusive-passes-through posture. *(completed)*
- [x] Introduce one named constant for the narrowed tier's gate selection, defaulting to `10`,
      overridable via `BATCH_GATE_NARROWED_ONLY_GATES` following this codebase's existing env-var
      override convention. Comment it with its derivation (gate 10's declared `input_corpus` in
      `gate-registry.data` is exactly `specs/state.json,specs/TODO.md`, and gate 10 is the only
      lifecycle-reachable `validate-state.sh --deep` caller) and its re-verification trigger (a
      new or changed `input_corpus` row that matches a non-deploy-tree path). *(completed)*
- [x] Under `scope=narrowed`, pass `--only-gate "$BATCH_GATE_NARROWED_ONLY_GATES"` through to both
      the Capture and the Confirm call. Keep the Capture/Confirm pair, the flaky-drop logic, and
      the attribution step unchanged. Under `scope=full`, pass nothing new. *(completed)*
- [x] Emit a distinct, loud stderr line for the narrowed case naming the scope, the gate
      selection, and the reason (no deploy-tree intersection), so an operator can tell a narrowed
      run from a full one in the log alone. *(completed)*
- [x] Add `scope` (`"full"` | `"narrowed"`) and `narrowed_reason` (null under `full`) to the
      `batch_gate` record built by the closing `jq -n`. *(completed)*
- [x] Gate the owed-sweep discharge on `scope = "full"` in addition to its existing
      `gate_exit_code -eq 0` and not-`--dry-run` conditions. Under `scope=narrowed`, take the
      existing else-branch that reports rows as still open. *(completed)*
- [x] Gate the Open Close Obligations discharge (stale-marker removal and
      `close-battery-red.jsonl` stamping) on `scope = "full"` the same way. *(completed)*
- [x] Leave the Red-Close Per-Task Record write ungated on scope: a narrowed run's *own* confirmed
      findings are real findings and are recorded normally. *(completed)*
- [x] Confirm the narrowed path flows through to the script tail so the batch-gate-pending marker
      is removed exactly as on a full run. Do **not** add an early `exit 0` for the narrowed case. *(completed)*
- [x] Extend `agent-system/extensions/core/scripts/tests/test-orchestrate-batch-gate.sh`: add an
      args-logging verify-deploy stub variant (the existing `write_fake_verify_two_call` does not
      record argv) and cases asserting — (i) a specs-only batch's stub receives
      `--only-gate 10` on both calls, the record carries `scope: "narrowed"`, and the marker file
      is removed; (ii) a batch whose `invocation_modified_files` include an
      `agent-system/extensions/...` path receives **no** `--only-gate`, exactly twice, and the
      record carries `scope: "full"`; (iii) a narrowed clean run leaves an open
      `full-sweep-owed.jsonl` row undischarged and reports it as still open; (iv) a full clean run
      still discharges it (regression guard on the existing behavior); (v) an empty/absent
      `invocation_modified_files` map yields `scope: "full"`. *(completed)*
- [x] Run `shellcheck` on both changed files and fix any new finding. *(completed)*

**Timing**: 1.75 hours

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts exactly two files change and that the narrowed tier is a
single gate (`10`). The implementer confirms both: that no other file needs editing to reach
`scopes_overlap` and `--only-gate` (both already exist and need no change), and that gate 10 is
still the only row in `gate-registry.data` whose declared `input_corpus` matches a
non-deploy-tree path — by re-reading that file's `input_corpus` column at implementation time. If
another row now matches, add its id to the default constant and say so in the commit message.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/orchestrate-batch-gate.sh agent-system/extensions/core/scripts/tests/test-orchestrate-batch-gate.sh` selects test-batch-gate-pending-marker.sh, test-gate8-expected-new-distinction.sh, test-orchestrate-batch-gate.sh, test-orchestrate-close-status-bind.sh, test-orchestrate-conclusion-roadmap.sh, test-orchestrate-cycle-plan.sh and test-verify-touched.sh, which covers every consumer of this script's trigger, record shape, and marker contract.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-batch-gate.sh` - deploy-tree predicate,
  narrowed `--only-gate` substitution, `scope`/`narrowed_reason` record fields, scope-gated
  owed-sweep and close-obligation discharge
- `agent-system/extensions/core/scripts/tests/test-orchestrate-batch-gate.sh` - args-logging stub
  variant plus five new cases

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-batch-gate.sh` exits 0 with
  every pre-existing case still passing and the five new cases passing.
- The `verify-touched.sh` invocation named in Tier Justification passes over its selected suites.
- `shellcheck` reports no new finding on either changed file.

---

### Phase 2: Internal wall-clock bound on each Capture/Confirm invocation [COMPLETED]

**Goal**: A runaway battery surfaces as a loud, blocking, batch-level finding rather than as
unbounded detached wall clock — implemented internally to this script, since no caller-side wait
for this stage exists to change.

**Tasks**:
- [x] Re-read `orchestrate-batch-gate.sh` immediately before editing. *(completed)*
- [x] Introduce `BATCH_GATE_BATTERY_TIMEOUT_SEC` (default `1800`, env-overridable) with a comment
      deriving the figure: the contract's own record of a two-pass battery running past 28 minutes
      against roughly 210 suite files, so a per-snapshot bound of 30 minutes leaves headroom
      while keeping the stage's worst case bounded and known. *(completed)*
- [x] Wrap each of the two `deploy_findings_snapshot` invocations in `timeout
      "$BATCH_GATE_BATTERY_TIMEOUT_SEC" bash -c '...'`, sourcing `lib/common.sh` and
      `lib/deploy-baseline-lib.sh` in the child shell and forwarding the verify-deploy path, the
      project root, and any narrowed `--only-gate` argument from Phase 1 as positional parameters.
      **Confirm the child-shell source actually works before committing** — in particular that
      `lib/common.sh` is sourced first and that the library's `read -r -d ''` heredoc does not
      abort the child under `set -e`. If it does not work cleanly, use the documented fallback
      instead: run the snapshot in a backgrounded subshell writing to a temp file and bound it with
      the hard-timeout / `kill -0`-on-captured-pid waiter from
      `context/patterns/bounded-build-waiter.md` (never `ps | grep`, never `pgrep -f`, one waiter
      per log). *(deviation: altered — neither the primary child-shell-sourcing form nor the
      documented bounded-waiter fallback was used; `export -f` makes the target function
      (`deploy_findings_snapshot` or `_bg_closing_gate_snapshot`, both self-contained with no
      dependency on any OTHER sourced library function) directly callable by name in the
      `timeout ... bash -c` child with no re-sourcing step at all, which sidesteps the
      `read -d ''`-heredoc-under-`set -e` hazard entirely rather than routing around it.
      Confirmed working by direct test before landing, per this task's own instruction, with the
      additional confirmation that the exact same label-stable FINDING line must be emitted on
      timeout regardless of which call expired, so the Confirm step's own exact-line-match
      reproduction check does not silently drop a persistently-timing-out finding as flaky.)*
- [x] Apply the same bound to the `_bg_closing_gate_snapshot` branch, so a declared `closing_gate`
      command is bounded identically — a repository's own closing gate is exactly as capable of
      running away. *(completed)*
- [x] On timeout (exit 124 from `timeout`, or the waiter's expiry branch), synthesize a
      `FINDING gate0 [CLOSE-BATTERY-TIMEOUT] ...` line naming the bound and which snapshot
      (Capture or Confirm) expired, modelled on `_bg_closing_gate_snapshot`'s existing
      `[CLOSING-GATE-UNUSABLE]` pattern. The line carries no task identifier, so it lands in the
      unattributed set and stays blocking — never dropped, never assigned to one arbitrary task. *(completed)*
- [x] Confirm the timeout path still releases the `specs/.gate-lock` mutex (the release block sits
      after the Capture/Confirm region on every path; verify no new early exit bypasses it). *(completed)*
- [x] Confirm the timeout path does not discharge owed-sweep or close obligations: a timeout
      produces a finding, so `gate_exit_code` is nonzero and the existing gates already hold —
      assert this rather than assuming it. *(completed)*
- [x] Add test cases: a stub that sleeps past a tiny `BATCH_GATE_BATTERY_TIMEOUT_SEC` produces the
      `[CLOSE-BATTERY-TIMEOUT]` finding in the unattributed set, exits nonzero, discharges nothing,
      and leaves no gate-lock directory behind. *(completed)*
- [x] Run `shellcheck` on both changed files. *(completed)*

**Timing**: 1.25 hours

**Depends on**: 1

**Verification Tier**: local

**Commit Mode**: per-substep

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/orchestrate-batch-gate.sh agent-system/extensions/core/scripts/tests/test-orchestrate-batch-gate.sh` selects test-batch-gate-pending-marker.sh, test-gate8-expected-new-distinction.sh, test-orchestrate-batch-gate.sh, test-orchestrate-close-status-bind.sh, test-orchestrate-conclusion-roadmap.sh, test-orchestrate-cycle-plan.sh and test-verify-touched.sh, which cover this script's finding-synthesis, gate-lock, and record contracts.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-batch-gate.sh` - bounded Capture/Confirm and
  closing-gate invocations, `[CLOSE-BATTERY-TIMEOUT]` synthesized finding
- `agent-system/extensions/core/scripts/tests/test-orchestrate-batch-gate.sh` - timeout-path cases

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-batch-gate.sh` exits 0 with
  the new timeout cases passing and every Phase 1 case still passing.
- A timeout fixture run leaves no `specs/.gate-lock` directory behind (asserted in-suite).
- `shellcheck` reports no new finding.

---

### Phase 3: Contract amendment — record the chosen shape and the rejected alternatives [COMPLETED]

**Goal**: `context/contracts/batch-gate-stage.md` agrees exactly with the code that landed, and
carries the rejected alternatives on their own merits, so the contract and the code never state
contradicting things about whether this call site narrows.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/context/contracts/batch-gate-stage.md` immediately
      before editing. *(completed)*
- [x] Amend the **Trigger** section: the stage's scope is now decided by the batch's union of
      `invocation_modified_files` against the deploy tree, not by `.implement_agents` alone.
      `.implement_agents` still gates whether the stage runs at all; the new predicate decides
      `full` versus `narrowed`. State the inconclusive-input rule (absent or empty union means
      `full`). *(completed)*
- [x] Amend the **Suite-Level Narrowing Convergence (Gate 8)** section: it currently records that
      this call site "never carries `--gate8-touched` and stays unnarrowed by design." That
      statement remains true — this change narrows by GATE selection, never by Gate 8's own
      suite-level touched-paths input — and the section must say so explicitly rather than being
      left to read as contradicted. Record the `--gate8-touched` rejection on its merits: absent a
      periodic full-sweep cadence, and with `specs/**` paths resolving OWED to the whole unmapped
      fallback set, suite-level narrowing buys nothing for the case that motivated this change. *(completed)*
- [x] Add a new subsection stating the **narrowed tier**: its predicate, its gate selection and
      that selection's derivation from `gate-registry.data`'s declared `input_corpus`, the two
      env-var overrides, and the rule that a narrowed run is never presented as a full-battery
      pass (the `scope` field, the distinct stderr line). *(completed)*
- [x] Amend **Owed-Sweep Discharge** and **Open Close Obligations**: discharge now additionally
      requires `scope == "full"`. State the accepted consequence plainly — an owed row waits for
      the next batch that does touch the deploy tree. Name the invariant this preserves: the
      complete gate set is deferred, never forgiven. *(completed)*
- [x] Amend the marker paragraph under Trigger's "Single-task invariance": the narrowed path still
      removes the batch-gate-pending marker, and say why — nothing is owed to a full battery that
      will never run for this invocation, and leaving the marker would wedge every unfiltered
      verification for up to `BATCH_GATE_MARKER_STALE_SEC`. *(completed)*
- [x] Add the wall-clock bound to **The Executable Stage Body** / **Detachment Mechanics**: each
      snapshot is internally bounded; the bound is internal because this stage's launch is
      fire-and-forget and has no caller-side wait to change. *(completed)*
- [x] Record in **Decisions Carried as Contract**: `--skip-unchanged` rejected (the shared
      findings-snapshot function filters it unconditionally; a cache skip on one side of a pre/post
      diff is a correctness hole, and amending that policy would change all six of its call sites);
      `--gate8-touched` rejected (as above); a bare total no-op rejected (it would drop gate 10,
      the only lifecycle-reachable deep state validation, for exactly the specs-only batches it was
      meant to make cheap). Phrase each on its own merits, with no reference to task numbers and no
      narration of this document's own draft history. *(completed)*
- [x] Verify no task-number reference and no record-versioning language landed anywhere under
      `agent-system/**` in this phase's diff. *(completed)*

**Timing**: 0.75 hours

**Depends on**: 2

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts the amendment is confined to one file. The implementer
confirms no second declaration surface restates the narrowing posture — by grepping
`agent-system/extensions/core/` for the "stays unnarrowed by design" / full-sweep-cadence phrasing
and for `--gate8-touched` before committing. If a second carrier exists (for example
`verify-deploy.sh`'s own forced-dirty note), bring it into agreement in the same phase rather than
leaving two surfaces disagreeing.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/contracts/batch-gate-stage.md` selects test-orchestrate-build-dispatch.sh, the one suite covering this contract's dispatch-directive consumer.

**Files to modify**:
- `agent-system/extensions/core/context/contracts/batch-gate-stage.md` - Trigger, Suite-Level
  Narrowing Convergence, new narrowed-tier subsection, Owed-Sweep Discharge, Open Close
  Obligations, Executable Stage Body / Detachment Mechanics, Decisions Carried as Contract

**Verification**:
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/contracts/batch-gate-stage.md` passes.
- `bash .claude/scripts/check-task-references.sh` reports no new occurrence.
- Diff read-through confirms every amended section's statement matches the landed code, and that
  the contract and the code no longer state contradicting things about narrowing.

---

### Phase 4: Redeploy and close verification [COMPLETED]

**Goal**: The source-store changes are live in the deployed tree and the whole change is verified
against this repository's standing baseline.

**Tasks**:
- [x] Re-read the three changed source-store files to confirm no sibling edit landed on top. *(completed)*
- [x] Run `bash agent-system/extensions/core/scripts/deploy-headless.sh` to regenerate the
      deployed `.claude/**` tree from the source store. Note that this script runs its own
      internal verification battery as an ordinary side effect of landing the deploy; that is the
      prescribed deploy step's own behavior, not an additional agent-chosen sweep. *(completed)*
- [x] Confirm the deployed copies of all three files match the source store. *(completed)*
- [x] Run the scoped touched-path check over this task's own changed paths:
      `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/orchestrate-batch-gate.sh agent-system/extensions/core/scripts/tests/test-orchestrate-batch-gate.sh agent-system/extensions/core/context/contracts/batch-gate-stage.md` *(completed)*
- [x] State the acceptance criterion against this repository's standing baseline, not against an
      absolute clean gate: **one** suite is pre-existing red,
      `tests/test-lint-unit-integration-boundary.sh` (14 passed, 1 failed; 4 violations across 212
      discovered suites as of 2026-11-26). `tests/test-gate-lock.sh` was green at plan time and is
      therefore **not** exempt — a failure there is a regression. Any additional failing suite, or a
      5th violation in the unit/integration boundary lint, is this change's regression. *(completed)*
- [x] Defer the complete gate set to the orchestration close: this phase does not invoke an
      independent full battery of its own. *(completed)*

**Timing**: 0.5 hours

**Depends on**: 3

**Verification Tier**: full

**Commit Mode**: per-substep

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`
- `agent-system/extensions/core/scripts/orchestrate-batch-gate.sh` - no content change; re-read
  and deploy-verified
- `agent-system/extensions/core/scripts/tests/test-orchestrate-batch-gate.sh` - no content change;
  re-read and deploy-verified
- `agent-system/extensions/core/context/contracts/batch-gate-stage.md` - no content change;
  re-read and deploy-verified

**Verification**:
- `deploy-headless.sh` exits 0 and the deployed copies of the three files match the source store.
- The scoped touched-path check above passes over its selected suites.
- `bash .claude/scripts/tests/test-orchestrate-batch-gate.sh` passes from the deployed tree.
- Under `/orchestrate`, the complete gate set is explicitly deferred to the orchestration close
  (Move 4's batch-gate stage), which discharges it once for the batch — not invoked independently
  here.

---

## Testing & Validation

- [x] A specs-only batch's narrowed run passes `--only-gate 10` on both the Capture and Confirm
      calls, records `scope: "narrowed"`, and removes the batch-gate-pending marker. *(completed)*
- [x] A deploy-tree-touching batch runs the full battery exactly once (two snapshots, no
      `--only-gate`) and records `scope: "full"`. *(completed)*
- [x] An absent or empty `invocation_modified_files` map yields `scope: "full"` (inconclusive input
      never buys a narrowed run). *(completed)*
- [x] A clean narrowed run leaves an open `full-sweep-owed.jsonl` row undischarged and reports it
      as still open; a clean full run still discharges it. *(completed)*
- [x] A clean narrowed run removes no stale foreign marker and discharges no
      `close-battery-red.jsonl` row; a clean full run still does both. *(completed)*
- [x] A snapshot exceeding `BATCH_GATE_BATTERY_TIMEOUT_SEC` yields an unattributed
      `[CLOSE-BATTERY-TIMEOUT]` finding, a nonzero `gate_exit_code`, no discharge, and no leaked
      `specs/.gate-lock`. *(completed)*
- [x] Every pre-existing case in `test-orchestrate-batch-gate.sh` still passes. *(completed)*
- [x] `shellcheck` reports no new finding on the changed shell files. *(completed)*
- [x] Baseline-relative close: one standing red suite
      (`tests/test-lint-unit-integration-boundary.sh`, 4 pre-existing violations). No other failing
      suite, and no 5th violation. *(completed)*

## Artifacts & Outputs

- Modified `agent-system/extensions/core/scripts/orchestrate-batch-gate.sh`
- Modified `agent-system/extensions/core/scripts/tests/test-orchestrate-batch-gate.sh`
- Modified `agent-system/extensions/core/context/contracts/batch-gate-stage.md`
- Regenerated deployed `.claude/**` tree (disposable deploy artifact, gitignored)
- Execution summary at `specs/696_narrow_batch_gate_stage_verify_deploy_invocation/summaries/01_narrow-batch-gate-verify-deploy-summary.md`

## Rollback/Contingency

Each phase commits separately, so reverting is a per-phase `git revert` of that phase's commit
followed by a redeploy. Should a defensive checkpoint be wanted before Phase 1's edits, use
`bash .claude/scripts/git-snapshot.sh 696 --no-revert` — never the default reverting form, which
would discard a concurrent sibling's in-flight work on this shared tree. If Phase 2's child-shell
sourcing proves unworkable and the bounded-waiter fallback also proves too invasive, Phase 2 can
be dropped in full: Phases 1, 3, and 4 stand alone and deliver the cost reduction, with the
contract amendment in Phase 3 adjusted to drop only the wall-clock-bound paragraph. Phase 1 cannot
be dropped without dropping Phase 3's narrowed-tier subsection with it, since the contract must
never describe behavior the code does not have.
