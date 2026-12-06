# Implementation Plan: Task #776

- **Task**: 776 - Battery invocation cost profile and fix
- **Status**: [NOT STARTED]
- **Effort**: 14 hours
- **Dependencies**: None (the serializing edge runs FROM #586 TO this record, not the reverse)
- **Research Inputs**: specs/776_battery_invocation_cost_profile_and_fix/reports/01_invocation-cost-profile.md
- **Artifacts**: plans/01_battery-invocation-cost-fix.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/context/reference/artifact-numbering-and-versioning.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/state-management.md
  - .claude/rules/source-store-deploy-boundary.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `bf835af42ef65177242a319b32eaf13fc4a6a214`

## Overview

The agent-system shell battery's per-orchestration cost is pinned by two scope-deferred decisions
and one unbuilt compensating mechanism. This plan lands all three on merit: it builds the
battery-entry census no existing probe emits (deliverable A), adopts `--skip-unchanged` as a
per-caller opt-in at `orchestrate-batch-gate.sh`'s Capture and Confirm — the only two call sites
where no redeploy boundary sits between the paired snapshots (A/deliverable C), builds the
periodic full-sweep cadence from the existing owed-ledger primitives (deliverable D), adopts
`--gate8-touched` at the batch close gated on that cadence (C), and demonstrates the saving with a
captured before/after rather than projecting it (deliverable E). Definition of done: a measured
before/after census showing the reduction, a per-call-site ruling table in which every row
including every unchanged row cites the property that justifies it, and the batch gate's
attestation contract (provisional-`[COMPLETED]` semantics, red-close demotion, owed-sweep
discharge) demonstrably intact.

### Research Integration

The research report (`reports/01_invocation-cost-profile.md`) supplies the structural argument this
plan builds on and is adopted in full for (A) and (B):

- **(A) adopted as designed.** Capture and Confirm are two absolute snapshots of one unchanged
  tree combined by `comm -12` **intersection** (`deploy_baseline_confirm_new_findings`), not a
  `comm -13` difference. The asymmetric-cache-skip hazard `deploy-baseline-lib.sh`'s header names
  requires a redeploy *between* the two snapshots; no redeploy happens between Capture and
  Confirm. Verified live against the source at plan time. The per-caller opt-in sentinel shape
  (Recommendation 1) is adopted verbatim: it keeps the shared library's SENTINEL/FINDING-line
  normalization intact, which is the exact thing the original deferral worried about losing.
- **(B) answered, not re-deferred.** Full-depth Capture establishes the one property nothing else
  in an `/orchestrate` run establishes: all five non-batch-gate snapshots pass `--skip-slow`,
  which omits gate 8 entirely, so the once-per-invocation Capture is the only point where the
  complete shell battery runs against the fully-merged post-redeploy state of every task in the
  batch. Keeping *one* full-depth entry was right; running it *twice* unconditionally was not.
  Confirm's gate selection narrows to exactly the set Capture indicted — for free, via the
  existing per-gate cache, with no new selector to build.
- **Instrumentation (Recommendation 3) adopted** as Phase 1, and is what turns deliverable A from
  a one-off manual profiling exercise into a standing mechanical census.
- **Recommendation 4 adopted as-is**: the report's own `--timings` numbers are
  contention-contaminated and are handed to #586 as a comparison input, not asserted here as a
  corrected baseline. No suite disposition is ruled on in this plan.

**Where this plan departs from the research report, and why.** The report's Decisions section
ruled (C)/(D) "sound in principle but deferred to a follow-on task." This plan builds them
instead, on measured evidence the report did not have — see `## Decisions` below.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and no `roadmap_flag` is set; `specs/ROADMAP.md`
was not consulted and no roadmap phases are added.

### Premise Re-Validation (dispatch Carried-Figure obligation)

Every flagged line in the dispatch's Premise Re-Validation block was checked against live state at
plan time. Results stated explicitly, including where the description is confirmed unchanged:

| Dispatch claim | Live verdict (2026-12-06, commit `bf835af`) |
|---|---|
| "four of five `deploy_findings_snapshot` call sites pass `--skip-slow`" | **WRONG — corrected.** All **five** non-batch-gate call sites pass it (`orchestrate-cycle-plan.sh:1063/1131/1207`, `command-gate-out.sh:235/258`). Confirms the research report's own correction. |
| "six `deploy_findings_snapshot` callers plus Capture and Confirm" | **WRONG — corrected.** **Seven** call sites total: five non-batch-gate plus `orchestrate-batch-gate.sh:329` (Capture) and `:345` (Confirm). "Six" counts the library's exported *functions*, not call sites. |
| "`orchestrate-batch-gate.sh:329/:345` alone runs full depth, comment reading 'Capture: full depth (no --skip-slow)'" | **CONFIRMED** verbatim at those lines. |
| "the unconditional filter is justified by a cache skip landing on one side of this stage's own pre/post findings diff" | **CONFIRMED** as the stated rationale in both `deploy-baseline-lib.sh`'s function header and `batch-gate-stage.md`'s rejection bullet; **and confirmed inapplicable** to Capture/Confirm, which combine via `comm -12` intersection with no redeploy between them. |
| "`records/full-sweep-owed.jsonl` with its `recorded_ts`/`discharged_ts`-null-until-paid shape ... `orchestrate-batch-gate.sh`'s owed-sweep discharge (already gated on `scope == "full"`) ... `report-suite-coverage.sh`'s whole-tree unconverged backlog" | **CONFIRMED.** All three primitives exist. Discharge is gated on `gate_exit_code -eq 0` AND not `--dry-run` AND `scope == "full"`. The ledger's only writer today is `verify-touched.sh`/`unmapped-fallback-lib.sh`'s OWED-NOT-PAID path. |
| "the primitives ... are unused for this" | **CONFIRMED, and sharpened.** Nothing writes an owed row when the batch close itself takes the narrowed path. A repository running only narrowed closes accrues no full-sweep obligation at all — an existing coverage-*visibility* gap the cadence closes independent of `--gate8-touched`. |
| "`agent-system/extensions/core/**` is the edit target, never `.claude/**`" | **CONFIRMED.** `.claude-extensions.json` resolves `extensions.core.source_dir` to `/home/benjamin/.config/nvim/agent-system/extensions/core`. |
| "`--gate8-touched` ... absent a periodic full-sweep cadence would trade that signal away ... with nothing yet built to compensate" | **CONFIRMED** as the contract's first reason. Its **second**, "independent" reason is **measurably overstated** — see `## Decisions` D3. |

## Goals & Non-Goals

**Goals**:

- A standing, mechanical battery-entry census: one durable row per `deploy_findings_snapshot`
  entry carrying site, depth, gate selection, wall clock, pid, and a spawn delta (deliverable A).
- `--skip-unchanged` adopted at Capture and Confirm as a per-caller opt-in, with all five pre/post
  callers left byte-identical (deliverable C's cache-eligibility column).
- A per-call-site ruling table over all seven call sites in which every row — including every row
  preserving today's behavior — cites the property that justifies it.
- The periodic full-sweep cadence built on the existing owed-ledger primitives (deliverable D).
- `--gate8-touched` adopted at the batch close, gated on the cadence so no coverage is traded.
- A captured before/after census demonstrating the saving (deliverable E).
- The batch gate's attestation contract intact: provisional-`[COMPLETED]` semantics, the
  red-close demotion path through `orchestrate-close-status-bind.sh`, and owed-sweep discharge.

**Non-Goals**:

- Any suite disposition (delete/keep/demote) or suite-corpus verdict — #586 owns the corpus. The
  `--timings` data this plan touches is handed over as an input, never ruled on.
- `test-gate-cache-equivalence.sh`'s own disposition, cited only as a cost input.
- Fixing the pre-existing defects the research pass surfaced
  (`test-lint-unit-integration-boundary.sh`, `test-gate-out-repair-reporting.sh` Case 6b,
  `test-verify-deploy-context-budget.sh`'s over-baseline eager-load total).
- Re-generating `suite-cost-hints.txt`. Research Recommendation 4 hands that to #586.
- Any change to the `specs/.gate-lock` mutex's fail-open posture, to detachment mechanics, or to
  the five pre/post callers' own depth or cache policy.
- Editing `orchestrate-cycle-plan.sh` or any other file in a concurrent sibling's declared
  territory this cycle (tasks 753 and 523) — see Risks.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A cache hit masks a real finding at Capture because some gate's `input_corpus` is under-declared | H | L | Identical to the risk `--skip-unchanged` already carries everywhere it is used today; `verify-deploy.sh`'s documented fail-open posture degrades any sentinel/corrupt/version-mismatched entry to a MISS, never a false pass. Phase 3 adds a `test-gate-cache-equivalence.sh`-style case asserting the new opt-in behaves identically to the existing per-gate equivalence proof. |
| `--gate8-touched` narrowing trades away the batch's one unconditional full-coverage suite signal | H | M | The non-negotiable invariant. Phase 5 is gated on Phase 4's cadence: narrowing is permitted only while a full sweep is not owed/overdue, and the cadence forces full depth when it is. Phase 5 is the one droppable increment in this plan — dropping it leaves the cadence standing with its own existing consumer (the narrowed tier) and the ruling recorded. |
| Measuring against a contention-contaminated baseline over/understates the win | M | H | Before and after measured with the same harness, same explicit TARGET, same flags, with `/proc/loadavg` captured into each census run's own header row. Two sibling tasks are dispatched this same cycle on this tree, so contamination is expected, not hypothetical: the plan reports load alongside every figure and never presents a single run as a clean isolated baseline. |
| A suite failure observed during verification is a concurrent sibling's in-flight edit, not this task's regression | M | M | `test-orchestrate-cycle-plan.sh` is in the selected suite set for Phases 1, 3, 4 and 5, and `orchestrate-cycle-plan.sh` is task 753's declared territory this cycle. Per the dispatch's own territory note (point 4), check `git log` and the file's own mtime before attributing such a failure to this task; report a foreign commit or foreign uncommitted modification rather than dismissing it. |
| The battery under investigation is the same battery that verifies this record's own redeploy | M | H | Named explicitly in the task description. Mitigated by the captured before/after (never a single post-change run) and by expecting the instrumentation to appear in its own census — which Phase 6 records as a finding rather than filtering out. |
| An unflushed or interleaved census write corrupts a row under concurrent batteries | L | M | One `printf` of one complete line per entry, append mode, `O_APPEND` single-write semantics; the reader tolerates and counts malformed lines rather than aborting. The emitter is fail-open and never aborts a snapshot. |
| `test-verify-deploy-context-budget.sh` is already red at the starting commit and sits in the selected set for four phases | M | H | Measured at plan time (below) and every criterion naming it is phrased baseline-relative, never absolute. |

### Measured baselines at the starting commit

Measured at plan time against commit `bf835af42ef65177242a319b32eaf13fc4a6a214`, via
`run-all.sh --only test-deploy-baseline-lib.sh,test-orchestrate-batch-gate.sh,test-gate-cache-lib.sh,test-verify-deploy-context-budget.sh,test-verify-touched.sh --quiet`:

| Suite | Baseline verdict at `bf835af` |
|---|---|
| `test-deploy-baseline-lib.sh` | PASS |
| `test-orchestrate-batch-gate.sh` | PASS |
| `test-gate-cache-lib.sh` | PASS |
| `test-verify-touched.sh` | PASS |
| `test-verify-deploy-context-budget.sh` | **FAIL — 11 passed, 2 failed (NEW)**. Cause: gate20 eager-load total 75013 B over the recorded baseline 72700 B, which breaks that suite's own fixture-cleanliness precondition. Pre-existing and unrelated to this task. |

Every phase criterion naming `test-verify-deploy-context-budget.sh` is therefore phrased
**baseline-unchanged at 11 passed / 2 failed**, never "exits 0". A plan phase may not assert an
absolute pass on it, and no phase of this plan takes its repair into scope.

Because that suite is red for an eager-load-budget reason, **no phase of this plan may add a file
to the orchestrator's eager-load set.** All context additions in Phase 7 are lazy, plain
backticked path references, consistent with this repository's existing loading model.

## Decisions

- **D1. `--skip-unchanged` IS adopted at `orchestrate-batch-gate.sh`'s Capture and Confirm**,
  reversing the deferral recorded in `batch-gate-stage.md`'s "Decisions Carried as Contract"
  section. The grounds are affirmative and structural, not residual scope: the hazard the filter
  exists to prevent requires a redeploy between the paired snapshots, and no redeploy happens
  between Capture and Confirm, which are two absolute snapshots of one static tree combined by
  intersection rather than difference. This is the row the task description asked to have stated
  affirmatively "so this is never re-proposed on scope grounds again."
- **D2. The five pre/post callers keep the unconditional filter, and the reason is stated
  affirmatively.** A redeploy boundary genuinely exists between their paired snapshots, so a cache
  hit landing on one side only is a real correctness hole exactly as the library header states.
  This is a structural property of those call sites, not a scope limitation, and the mechanism
  chosen (a per-caller opt-in sentinel that those five never pass) leaves them byte-identical.
- **D3. (C)/(D) are built here, not deferred — departing from the research report's own
  recommendation, on measured evidence the report did not have.** The report ruled the cadence
  "sound in principle but deferred to a follow-on," reasoning that (A) alone removes the dominant
  doubling cost and that `--gate8-touched` trades coverage. Three plan-time measurements change
  that calculus:
  1. `batch-gate-stage.md`'s **second, claimed-independent** reason for rejecting
     `--gate8-touched` is overstated. It asserts that `specs/**` paths "carry no row in
     `suite-selection-map.data` or `suite-selection-noclass.data`, so they resolve OWED and select
     the whole unmapped-fallback set rather than narrowing to anything useful." Measured:
     `suite-selection-map.data` has 0 `specs/` rows but `suite-selection-noclass.data` has 4, and
     `suite_selection_select specs/state.json specs/TODO.md` returns **96 real suites of 200
     (48%)** — not OWED, not the whole corpus. A 52% narrowing is a real reduction.
  2. For a source-store batch — the common case in this repository — the narrowing is far larger.
     `suite_selection_select` over this plan's own Phase 3 file set returns **14 of 200 suites
     (93% narrowing)**.
  3. With the second reason removed, the **only** surviving objection to `--gate8-touched` is the
     first one: the missing compensator. That is precisely what deliverable D asks to be built,
     and the task description names (C) as "the gate that unlocks both (A) and (B) without trading
     coverage for wall clock." Deferring it again would reproduce exactly the pattern this record
     was created to break.

  Both measurements are recorded here as plan-time figures against commit `bf835af`, to be
  re-derived at implementation time rather than inherited.
- **D4. The cadence is coverage-additive and has an existing consumer, so it is not dead code.**
  A clean NARROWED close today discharges nothing and *defers* pre-existing owed rows, but writes
  no new obligation for the ~20 gates it skipped. A repository running only narrowed closes
  therefore accrues no full-sweep obligation at all. The cadence closes that visibility gap
  independent of `--gate8-touched`, which is why Phase 4 stands on its own and Phase 5 is the
  separable increment.
- **D5. The before/after measurement vehicle is a `deploy_findings_snapshot`-level two-pass
  harness with an explicit TARGET, not an invocation of the source-store
  `orchestrate-batch-gate.sh`.** Checked at plan time rather than assumed: that script sets
  `PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"`, and `common_repo_root` is a naive
  two-levels-up, not a git-root walk. From the source-store copy it resolves to
  `agent-system/extensions`, which holds no `.claude/` subtree, so `verify-deploy.sh`'s gate0
  would exit 2 and every snapshot would fold to a `[SENTINEL]` line. The harness passes the
  repository root explicitly as TARGET instead, which also satisfies `verify-deploy.sh`'s own
  `TARGET_REPO CONTRACT` (a root holding both a deployed `.claude/` tree and
  `agent-system/extensions`).
- **D6. Site attribution is derived, so the five non-batch-gate call sites need no edit.** The
  census emitter reads an optional `DEPLOY_SNAPSHOT_CENSUS_SITE` override and otherwise derives
  the site from `${BASH_SOURCE[1]}`/`${BASH_LINENO[0]}` — verified working for a sourced function
  at plan time. The override exists because `_bg_bounded_snapshot` calls the snapshot function
  inside `timeout ... bash -c`, a child shell where `BASH_SOURCE` cannot see the real caller; only
  `orchestrate-batch-gate.sh`, which is in this task's own territory, sets it. This keeps
  `orchestrate-cycle-plan.sh` — task 753's declared territory this cycle — entirely untouched.
- **D7. The census log is sited at `specs/.orchestration/census/{session_id}.jsonl`.** This
  inherits the disposition already established for `specs/.orchestration/batch/{session_id}.json`
  and `specs/.orchestration/archive/`: durable provenance, untracked, already covered by
  `runtime-file-patterns.sh`'s `**/.orchestration/` directory class (no new pattern member), and
  out of `reap-session-runtime-files.sh`'s reach, whose candidate globs are literal non-recursive
  filenames directly under `specs/.orchestration/` or `specs/`.
- **D8. `test-gate-cache-equivalence.sh`'s nesting and the two-simultaneous-process observation
  are accepted as explained, not treated as defects to fix.** Per the research report: the
  nesting is that suite's own real-interface design with `RUN_ALL_NESTED`/`VERIFY_DEPLOY_NESTED`
  firing correctly, and the concurrency is `orchestrate-batch-gate.sh`'s documented fail-open
  `specs/.gate-lock` policy. Both are re-derived in Phase 6's census rather than asserted.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |
| 6 | 6 | 5 |
| 7 | 7 | 6 |
| 8 | 8 | 7 |

Phases within the same wave can execute in parallel. This plan is fully sequential: the
before-measurement must precede the fix, every later measurement must observe the code that
landed before it, and Phase 7's ruling-table rows cite Phase 6's measured figures.

---

### Phase 1: Battery-entry census instrumentation [NOT STARTED]

**Goal**: Emit one durable census row per `deploy_findings_snapshot` entry, attributed per call
site, so deliverable A is a standing mechanical measurement rather than a one-off manual pass.

**Tasks**:

- [ ] Re-derive the seven call sites and the five-of-five `--skip-slow` finding live before
      editing (`grep -n "deploy_findings_snapshot" agent-system/extensions/core/scripts/*.sh`);
      record the result even if it only confirms the table in this plan's Premise Re-Validation.
- [ ] Add `deploy_findings_census_record` to `scripts/lib/deploy-baseline-lib.sh`: appends one
      JSON object per line to `specs/.orchestration/census/{session_id}.jsonl` with fields
      `ts`, `site`, `depth` (`full` | `skip-slow` | `only-gate:<list>`), `gate_selection`,
      `wall_ms`, `pid`, `ppid`, `spawn_delta`, `loadavg`, `session_id`. One `printf` of one
      complete line, append mode. **Fail-open and silent on any write failure** — it must never
      abort or alter a snapshot, and must never emit on stdout (which the caller captures).
- [ ] Call it from inside `deploy_findings_snapshot`, wrapping the existing
      `bash "$verify_deploy_path" ...` invocation to capture `wall_ms`, and deriving `depth`/
      `gate_selection` from the already-filtered arg list.
- [ ] Derive `site` from `${DEPLOY_SNAPSHOT_CENSUS_SITE:-}` when set, else from
      `${BASH_SOURCE[1]##*/}:${BASH_LINENO[0]}`. Confirm the five non-batch-gate callers need no
      edit (see D6) before concluding the derivation works; if it does not, STOP and report rather
      than editing `orchestrate-cycle-plan.sh`, which is task 753's declared territory this cycle.
- [ ] Export `DEPLOY_SNAPSHOT_CENSUS_SITE="batch-gate:${_bgbs_label}"` inside
      `_bg_bounded_snapshot` in `scripts/orchestrate-batch-gate.sh`, before the `timeout` call, so
      Capture and Confirm are attributed through the `bash -c` child boundary.
- [ ] Capture `spawn_delta` from `/proc/stat`'s `processes` field sampled either side of the
      invocation. Record it in the row's own schema documentation as a **system-wide** counter,
      never attributed to this one invocation — the research report's own honesty constraint.
- [ ] Add `scripts/report-battery-census.sh`: reads one or all census files and reports entries
      total, entries per site, per-entry depth and wall clock, aggregate battery-seconds, and the
      spawn-delta range. Tolerate and count malformed lines rather than aborting.
- [ ] Add `scripts/tests/test-battery-census.sh` covering: a row is emitted per entry; the
      override wins over derivation; derivation attributes a sourced caller correctly; a
      non-writable census directory is fail-open and silent and leaves the snapshot's stdout
      byte-identical; the reader tolerates a malformed line.
- [ ] Register the new suite wherever this repository's suite inventory requires it, and re-run
      the selector over this phase's declared paths afterward to confirm it resolves.

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/lib/deploy-baseline-lib.sh agent-system/extensions/core/scripts/orchestrate-batch-gate.sh` covers the shared library and its dependents via `test-batch-gate-pending-marker.sh`, `test-deploy-baseline-lib.sh`, `test-gate8-expected-new-distinction.sh`, `test-gate-cache-lib.sh`, `test-gate-out-derived-staleness.sh`, `test-gate-out-self-attribution.sh`, `test-orchestrate-batch-gate.sh`, `test-orchestrate-close-status-bind.sh`, `test-orchestrate-conclusion-roadmap.sh`, `test-orchestrate-cycle-plan.sh`, `test-orchestrate-unwind-dispatch.sh`, `test-slice-greenness.sh`, `test-verify-deploy-context-budget.sh` and `test-verify-touched.sh`; this phase's two new files map to no suite at all, so they are covered by running the new suite directly (named in Verification below), never by a selector claim.

**Scope Hypothesis**: four files, two of them new, and **zero** edits to any of the five
non-batch-gate call sites. Confirm by diffing `git status --short` against this phase's declared
`Files to modify` list before committing; the two new files resolve to no mapped suite today, so
`verify-touched.sh` will record an OWED-NOT-PAID row for them in
`records/full-sweep-owed.jsonl` — expected, and discharged by the orchestration close.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/deploy-baseline-lib.sh` - add `deploy_findings_census_record`; call it from `deploy_findings_snapshot` around the `verify-deploy.sh` invocation
- `agent-system/extensions/core/scripts/orchestrate-batch-gate.sh` - export `DEPLOY_SNAPSHOT_CENSUS_SITE` in `_bg_bounded_snapshot` before the `timeout` call
- `agent-system/extensions/core/scripts/report-battery-census.sh` - new census reader/aggregator
- `agent-system/extensions/core/scripts/tests/test-battery-census.sh` - new suite for the emitter and the reader

**Verification**:
- `test-battery-census.sh` passes, including the fail-open case asserting a snapshot's stdout is
  byte-identical when the census directory is unwritable.
- `test-deploy-baseline-lib.sh`, `test-orchestrate-batch-gate.sh`, `test-gate-cache-lib.sh` and
  `test-verify-touched.sh` all PASS (absolute — each measured green at `bf835af`).
- `test-verify-deploy-context-budget.sh` **baseline-unchanged at 11 passed / 2 failed** (measured
  red at `bf835af`; not in scope).
- The scoped `verify-touched.sh` invocation named in Tier Justification returns no NEW failure
  beyond the recorded baseline.

---

### Phase 2: Before-census and before-cost measurement [NOT STARTED]

**Goal**: Capture the "before" half of deliverable E — the two-pass Capture/Confirm cost under
today's unconditional filter — on the instrumented code, with ambient load recorded.

**Tasks**:

- [ ] Write the measurement harness to the scratchpad (not to the repository): source the
      source-store `scripts/lib/deploy-baseline-lib.sh` and call `deploy_findings_snapshot` twice
      against `agent-system/extensions/core/scripts/verify-deploy.sh` with the repository root
      passed **explicitly** as TARGET, reproducing Capture then Confirm over one unchanged tree.
      Per D5, do **not** invoke the source-store `orchestrate-batch-gate.sh` — its `PROJECT_ROOT`
      resolves to `agent-system/extensions`, which has no `.claude/` subtree.
- [ ] Record `/proc/loadavg` and the concurrent-sibling situation immediately before the run, and
      again after. Two sibling tasks are dispatched this same cycle; report load with every
      figure.
- [ ] Run detached with a hard timeout and writer liveness via `kill -0` on the captured PID, per
      `context/patterns/bounded-build-waiter.md`. Never `ps | grep` or `pgrep -f`; one waiter per
      log. Budget generously — a two-pass full-depth battery is the dominant cost this record
      exists to measure.
- [ ] Copy the resulting census rows to `records/census-before.jsonl` and the harness's own
      stdout/stderr to `records/measure-before.log`, both under this task's directory.
- [ ] Record, in `records/census-before.jsonl`'s accompanying notes: entries, per-entry depth and
      gate selection, each entry's wall clock, aggregate battery-seconds, spawn delta, and the
      load figures. State explicitly that this is a contention-affected sample, not a clean
      isolated baseline.

**Timing**: 1.5 hours (largely detached wall clock)

**Depends on**: 1

**Verification Tier**: prose

**Tier Justification**: every path this phase writes lies entirely under `specs/**`, and none is a report/plan/summary artifact, so `plan-format.md`'s markdown sub-case (a) resolves to the `prose` row's diff read-through; no suite covers `specs/**` content and `--only-gate 3,4` is never the answer there (`specs/**` is the task-reference lint's own exempt tree by design).

**Scope Hypothesis**: this phase writes only under
`specs/776_battery_invocation_cost_profile_and_fix/records/` and modifies no source-store file.
Confirm with `git status --short` before committing: any source-store path appearing in the diff
means the harness was written to the repository by mistake and must be moved to the scratchpad.

**Files to modify**:
- `specs/776_battery_invocation_cost_profile_and_fix/records/census-before.jsonl` - the before-census rows and their notes
- `specs/776_battery_invocation_cost_profile_and_fix/records/measure-before.log` - harness stdout/stderr with the load figures

**Verification**:
- `records/census-before.jsonl` exists, is non-empty, and contains at least two rows attributed
  to the two-pass harness with non-null `wall_ms` on each.
- Both rows show `depth: full` — confirming the "before" state really is two full-depth passes,
  which is the quantity Phase 4's "after" is compared against.
- Diff read-through confirms every written hunk lies under this task's `records/` directory.

---

### Phase 3: (A) per-caller `--skip-unchanged` opt-in, adopted at Capture and Confirm [NOT STARTED]

**Goal**: Land the fix the prior record declined on scope: make the cache-skip path reachable for
exactly the two call sites where no redeploy boundary sits between the paired snapshots, leaving
the other five byte-identical.

**Tasks**:

- [ ] Re-read `scripts/lib/deploy-baseline-lib.sh` and `scripts/orchestrate-batch-gate.sh`
      immediately before editing — two sibling tasks are live on this tree this cycle.
- [ ] Add an `--allow-skip-unchanged` sentinel to `deploy_findings_snapshot`: stripped from the
      arg list and **never forwarded** to `verify-deploy.sh`, and when present, it stops the
      function filtering out a subsequent literal `--skip-unchanged`. Absent the sentinel,
      behavior is exactly today's — filter plus the loud stderr warning.
- [ ] Rewrite that function's header rationale to adjudicate **per call site** rather than
      globally, stating affirmatively why the five pre/post callers keep the filter (a redeploy
      boundary exists between their snapshots) and why Capture/Confirm do not need it (two
      absolute snapshots of one static tree, combined by `comm -12` intersection).
- [ ] Add `--allow-skip-unchanged --skip-unchanged` to `bg_only_gate_args` at both
      `orchestrate-batch-gate.sh` call sites, and update the "Capture: full depth (no
      `--skip-slow`)" comment block to record that depth is unchanged while cache eligibility now
      differs.
- [ ] Confirm the declared-`closing_gate` branch is untouched: `_bg_closing_gate_snapshot` has its
      own CLI and must not receive either flag.
- [ ] Extend `scripts/tests/test-deploy-baseline-lib.sh`: sentinel absent, `--skip-unchanged`
      still filtered with the warning (regression guard on the existing cases); sentinel present,
      `--skip-unchanged` passes through; the sentinel itself never reaches the invoked script;
      other args still pass through unaffected; the exit-2 `[SENTINEL]` fold and the
      `--override-batch-gate-deferral` append both survive.
- [ ] Extend `scripts/tests/test-orchestrate-batch-gate.sh`: Capture and Confirm each carry both
      flags; the narrowed tier's `--only-gate` selection still composes; the declared-closing-gate
      branch carries neither; and `gate_exit_code`, red-close record, and owed-sweep discharge
      gating are all unchanged (existing Cases 31/32/34 must still pass).
- [ ] Add the cache-equivalence case the research report's risk mitigation names: assert the new
      opt-in behaves identically to `test-gate-cache-equivalence.sh`'s existing per-gate
      equivalence proof. Site it in `test-orchestrate-batch-gate.sh` rather than inside
      `test-gate-cache-equivalence.sh`, whose own 543s cost and disposition belong to #586.

**Timing**: 2 hours

**Depends on**: 2

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/lib/deploy-baseline-lib.sh agent-system/extensions/core/scripts/orchestrate-batch-gate.sh agent-system/extensions/core/scripts/tests/test-deploy-baseline-lib.sh agent-system/extensions/core/scripts/tests/test-orchestrate-batch-gate.sh` covers the shared library and every dependent of it via `test-batch-gate-pending-marker.sh`, `test-deploy-baseline-lib.sh`, `test-gate8-expected-new-distinction.sh`, `test-gate-cache-lib.sh`, `test-gate-out-derived-staleness.sh`, `test-gate-out-self-attribution.sh`, `test-orchestrate-batch-gate.sh`, `test-orchestrate-close-status-bind.sh`, `test-orchestrate-conclusion-roadmap.sh`, `test-orchestrate-cycle-plan.sh`, `test-orchestrate-unwind-dispatch.sh`, `test-slice-greenness.sh`, `test-verify-deploy-context-budget.sh` and `test-verify-touched.sh`.

**Scope Hypothesis**: four files, all existing, and **zero** net behavior change for the five
pre/post callers. Confirm the latter mechanically, not by reading: assert in
`test-deploy-baseline-lib.sh` that a call without the sentinel produces byte-identical forwarded
args and the same stderr warning as before, and confirm `git diff --stat` touches no file outside
this list.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/deploy-baseline-lib.sh` - add the `--allow-skip-unchanged` sentinel and rewrite the header's per-call-site rationale
- `agent-system/extensions/core/scripts/orchestrate-batch-gate.sh` - add both flags at Capture and Confirm; update the depth/cache comment block
- `agent-system/extensions/core/scripts/tests/test-deploy-baseline-lib.sh` - new sentinel cases plus the unchanged-default regression guard
- `agent-system/extensions/core/scripts/tests/test-orchestrate-batch-gate.sh` - Capture/Confirm flag assertions, attestation-unchanged guards, and the cache-equivalence case

**Verification**:
- `test-deploy-baseline-lib.sh` and `test-orchestrate-batch-gate.sh` both PASS (absolute — both
  measured green at `bf835af`), with existing Cases 31/32/34 still passing.
- `test-gate-cache-lib.sh` and `test-verify-touched.sh` PASS (absolute — measured green at
  `bf835af`).
- `test-verify-deploy-context-budget.sh` **baseline-unchanged at 11 passed / 2 failed**.
- The scoped `verify-touched.sh` invocation named in Tier Justification returns no NEW failure
  beyond the recorded baseline.

---

### Phase 4: (D) the periodic full-sweep cadence [NOT STARTED]

**Goal**: Build the compensating mechanism `batch-gate-stage.md` named as not yet built, from the
existing owed-ledger primitives, so a narrowed suite signal has a named place where its lost
property is re-established.

**Tasks**:

- [ ] Re-derive the three primitives live before building on them: `full-sweep-owed.jsonl`'s
      `recorded_ts`/`discharged_ts` shape, the `scope == "full"`-gated discharge in
      `orchestrate-batch-gate.sh`, and `report-suite-coverage.sh`'s whole-tree backlog. Confirm
      (D4) that nothing currently writes an owed row when the close itself narrows.
- [ ] Add `scripts/lib/full-sweep-cadence-lib.sh` exporting: a recorder that writes a whole-tree
      full-sweep obligation row when a close completes without an unnarrowed full-depth suite
      sweep; a staleness predicate answering "is a full sweep owed or overdue now?" from the
      recorded rows plus a cadence bound; and a discharge helper reusing the existing
      `discharged_ts`-null-until-paid convention rather than a divergent copy.
- [ ] Choose and document the cadence bound explicitly, with its derivation, as an
      env-overridable constant in the same style as `BATCH_GATE_BATTERY_TIMEOUT_SEC`. State the
      choice between a batch-count bound, a wall-clock bound, or both, and why — the research
      report deliberately left this open for the record that builds it.
- [ ] Wire the recorder into `orchestrate-batch-gate.sh` so a clean **narrowed** close now records
      a whole-tree obligation instead of leaving the gap D4 identifies, and so a clean **full**
      close discharges it alongside the existing per-path owed rows.
- [ ] Preserve "owed is never forgiven": rows are appended once and never deleted; the only
      mutation to an existing row is a discharge stamp. A red close, a `--dry-run`, and a
      timed-out battery each discharge nothing.
- [ ] Surface the cadence state in the `batch_gate` JSON record and in
      `context/patterns/orchestrate-batch-results-template.md`'s existing OWED SWEEP line, so an
      overdue sweep is visible in the consolidated output rather than only on disk.
- [ ] Add `scripts/tests/test-full-sweep-cadence.sh`: a clean narrowed close records an
      obligation; a clean full close discharges it; a red close, a dry-run, and a timeout each
      discharge nothing; the staleness predicate flips at the bound; the recorder is idempotent
      within one session; a missing or malformed ledger is fail-safe toward "owed", never toward
      "clean".
- [ ] Extend `scripts/tests/test-orchestrate-batch-gate.sh` for the wiring, keeping existing
      Cases 31/32/34 passing.

**Timing**: 2 hours

**Depends on**: 3

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/lib/full-sweep-cadence-lib.sh agent-system/extensions/core/scripts/orchestrate-batch-gate.sh agent-system/extensions/core/context/patterns/orchestrate-batch-results-template.md agent-system/extensions/core/index-entries.json agent-system/extensions/core/scripts/tests/test-orchestrate-batch-gate.sh` covers the batch-gate stage, the edited template and the index surface via `test-batch-gate-pending-marker.sh`, `test-context-reachability.sh`, `test-deploy-orphans.sh`, `test-engine-written-state-paths-lib.sh`, `test-gate8-expected-new-distinction.sh`, `test-generate-context-line-counts.sh`, `test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`, `test-manifest-scripts-sync.sh`, `test-orchestrate-batch-gate.sh`, `test-orchestrate-close-status-bind.sh`, `test-orchestrate-conclusion-roadmap.sh`, `test-orchestrate-cycle-plan.sh`, `test-roadmap-command-registration.sh` and `test-verify-touched.sh`; this phase's one new file maps to no suite at all, so it is covered by running the new cadence suite directly (named in Verification below), never by a selector claim.

**Scope Hypothesis**: five files, two of them new, and **no** change to any existing
`full-sweep-owed.jsonl` row's schema — the cadence row is a sibling record in the same shape, not
a migration. Confirm by asserting in `test-full-sweep-cadence.sh` that a pre-existing per-path
owed row written by `verify-touched.sh` is still read and discharged unchanged by the existing
owed-sweep block.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/full-sweep-cadence-lib.sh` - new: recorder, staleness predicate, discharge helper, cadence bound
- `agent-system/extensions/core/scripts/orchestrate-batch-gate.sh` - wire the recorder and discharge; carry cadence state in the `batch_gate` record
- `agent-system/extensions/core/context/patterns/orchestrate-batch-results-template.md` - surface an overdue sweep on the existing OWED SWEEP line
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: the template edit above moves its own `line_count` entry
- `agent-system/extensions/core/scripts/tests/test-full-sweep-cadence.sh` - new suite for the cadence
- `agent-system/extensions/core/scripts/tests/test-orchestrate-batch-gate.sh` - wiring cases, existing Cases 31/32/34 still passing

**Verification**:
- `test-full-sweep-cadence.sh` passes, including the fail-safe-toward-owed case for a malformed
  ledger.
- `test-orchestrate-batch-gate.sh` PASSES (absolute — measured green at `bf835af`) with Cases
  31/32/34 intact.
- `test-verify-touched.sh` PASSES (absolute — measured green at `bf835af`), confirming the
  existing OWED-NOT-PAID writer is unaffected.
- The scoped `verify-touched.sh` invocation named in Tier Justification returns no NEW failure
  beyond the recorded baseline.
- `index-entries.json`'s `line_count` for the edited template is **deferred to Phase 8's
  redeploy**, which auto-repairs it (`check-extension-docs.sh` Rule R is not commit-blocking in
  this repository — no `pre-commit` hook is installed, verified at plan time).

---

### Phase 5: (C) `--gate8-touched` adopted at the batch close, gated on the cadence [NOT STARTED]

**Goal**: Narrow Gate 8's own suite selection at the batch close, with the lost full-coverage
property re-established at the named place Phase 4 built — satisfying the invariant rather than
trading coverage for wall clock.

**Tasks**:

- [ ] Re-derive the narrowing figures live rather than inheriting D3's plan-time numbers: run
      `suite_selection_select` once over a representative specs-only touched set and once over a
      representative source-store set, and record both counts against the live total suite count.
      If either has moved materially from 96/200 and 14/200, re-assess before proceeding.
- [ ] Supply the batch's own union of `invocation_modified_files` to `verify-deploy.sh`'s existing
      `--gate8-touched PATH[,PATH...]` input at Capture and Confirm — the convergence point
      `batch-gate-stage.md`'s "Suite-Level Narrowing Convergence (Gate 8)" section already
      records for a future caller.
- [ ] **Gate the narrowing on the cadence**: narrow only while Phase 4's staleness predicate says
      no full sweep is owed or overdue. When one is, force the unnarrowed full-depth suite sweep
      and discharge the obligation. Fail-safe toward the full sweep on any inconclusive input —
      an absent, empty or unresolvable `invocation_modified_files` union must never buy a
      narrowing, mirroring the existing narrowed-tier predicate's own posture.
- [ ] Force the unnarrowed sweep after a red close as well, so a dirty result is never followed by
      a narrowed re-check that could cache or select its way past the finding.
- [ ] Record the narrowing decision and its reason in the `batch_gate` JSON and in the stderr
      line, in the same shape as the existing `NARROWED: scope=narrowed ... reason:` line, so a
      narrowed suite selection is never silent at the report surface. This directly addresses the
      invariant's "a silently skipped entry is indistinguishable at the report surface from one
      that ran clean."
- [ ] Extend `scripts/tests/test-orchestrate-batch-gate.sh`: narrowing applies when the cadence is
      satisfied; narrowing is refused when a sweep is owed/overdue; narrowing is refused on an
      inconclusive union; a red close forces the unnarrowed sweep; the attributed/unattributed
      split and the red-close demotion path are unchanged.
- [ ] If Phase 4's cadence cannot be shown to hold under these cases, **stop and descope this
      phase** rather than narrowing without a working compensator: mark it
      `[COMPLETED WITH EXCLUSIONS]` with a `#### Reasoned Exclusions` record, and carry the
      affirmative ruling into Phase 7 unchanged. The cadence from Phase 4 still stands on its own
      consumer (D4).

**Timing**: 2 hours

**Depends on**: 4

**Verification Tier**: full

**Tier Justification**: this phase changes which shell suites the batch close's one unconditional full-coverage signal actually runs, a cross-cutting attestation surface that no narrowed suite subset can verify about itself — a narrowed run cannot demonstrate that the suites it skipped would have passed.

**Scope Hypothesis**: two files, both existing, and **no** change to the narrowed *gate*-selection
tier, which is a different axis (`--only-gate 10`, skipping Gate 8 entirely) from Gate 8's own
suite-level touched-paths input. Confirm by asserting in `test-orchestrate-batch-gate.sh` that a
`scope == "narrowed"` close still carries no `--gate8-touched` at all, since it never runs Gate 8.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-batch-gate.sh` - supply `--gate8-touched` at Capture and Confirm, gated on the cadence predicate; record the decision in the `batch_gate` record and the stderr line
- `agent-system/extensions/core/scripts/tests/test-orchestrate-batch-gate.sh` - narrowing-applied, narrowing-refused, inconclusive-union, red-close-forces-full, and attestation-unchanged cases

**Verification**:
- `test-orchestrate-batch-gate.sh` PASSES (absolute — measured green at `bf835af`) including every
  new case and existing Cases 31/32/34.
- `test-full-sweep-cadence.sh` still passes, confirming the gating reads the cadence rather than
  reimplementing it.
- In-dispatch obligation under `/orchestrate`: the scoped touched-path check
  `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/orchestrate-batch-gate.sh agent-system/extensions/core/scripts/tests/test-orchestrate-batch-gate.sh`,
  returning no NEW failure beyond the recorded baseline. The complete gate set is **deferred to
  the orchestration close** (`context/contracts/batch-gate-stage.md`'s once-per-invocation stage),
  not independently run here.

---

### Phase 6: After-census, before/after comparison, and the invocation census [NOT STARTED]

**Goal**: Deliverables A and E — demonstrate the saving with a captured measurement rather than
projecting it, and deliver the invocation census the owner reports not having.

**Tasks**:

- [ ] Re-run Phase 2's harness unchanged — same explicit TARGET, same flags, same detached bounded
      waiter — and capture `records/census-after.jsonl` and `records/measure-after.log`.
- [ ] Record `/proc/loadavg` and the concurrent-sibling situation around this run too, and state
      the comparison's load conditions on both sides. Do not present either side as a clean
      isolated baseline.
- [ ] Run **the source-store copy**,
      `bash agent-system/extensions/core/scripts/report-battery-census.sh`, over both census
      files — never `.claude/scripts/report-battery-census.sh`, which does not yet exist at this
      point in the plan (Phase 1 created the reader in the source store and Phase 8's redeploy has
      not run). This is the true-read mechanism for a pre-redeploy step: invoke the source store's
      own edited copy directly. Write
      `records/invocation-census.md`: entries end to end, attributed per call site, with each
      entry's depth, gate selection and measured wall clock, plus the spawn count — labelled as a
      system-wide counter, never attributed to one invocation.
- [ ] State the before/after delta per entry and in aggregate battery-seconds. Where the delta is
      smaller than the research report projected, say so plainly rather than presenting the
      projection as the result.
- [ ] Record the research report's own prediction and whether this measurement corroborates or
      overturns it: that Confirm, not Capture, is where the win lives, because gate 8's
      `@extensions` `input_corpus` makes it cache-MISS on Capture for any batch touching
      `agent-system/**`.
- [ ] Note where the instrumentation appears in its own census — the recursive hazard the task
      description names — and keep those rows rather than filtering them out.
- [ ] Hand the `--timings` material to #586 as an input: copy the research report's raw comparison
      table into `records/timings-for-586.md` with an explicit note that it is
      contention-contaminated and that no suite disposition is ruled on here.

**Timing**: 1.5 hours (largely detached wall clock)

**Depends on**: 5

**Verification Tier**: prose

**Tier Justification**: every path this phase writes lies entirely under `specs/**`, and none is a report/plan/summary artifact, so `plan-format.md`'s markdown sub-case (a) resolves to the `prose` row's diff read-through; no suite covers `specs/**` content.

**Scope Hypothesis**: this phase writes only under
`specs/776_battery_invocation_cost_profile_and_fix/records/` and modifies no source-store file.
Confirm with `git status --short` before committing.

**Files to modify**:
- `specs/776_battery_invocation_cost_profile_and_fix/records/census-after.jsonl` - the after-census rows
- `specs/776_battery_invocation_cost_profile_and_fix/records/measure-after.log` - harness stdout/stderr with load figures
- `specs/776_battery_invocation_cost_profile_and_fix/records/invocation-census.md` - deliverable A: the invocation census and the before/after comparison
- `specs/776_battery_invocation_cost_profile_and_fix/records/timings-for-586.md` - the `--timings` material handed to the suite-corpus consumer

**Verification**:
- `records/census-after.jsonl` exists and is non-empty, and at least one of its two harness rows
  shows a materially lower `wall_ms` than its Phase 2 counterpart, or the shortfall is recorded
  explicitly with its cause.
- `records/invocation-census.md` states entries, per-site attribution, per-entry depth, gate
  selection, wall clock, and the spawn count — the five quantities deliverable A names.
- The before/after delta is stated as a measured figure with both sides' load conditions, never as
  a projection.
- Diff read-through confirms every written hunk lies under this task's `records/` directory.

---

### Phase 7: Contract amendments — the ruling table and the three rulings [NOT STARTED]

**Goal**: Land deliverables B, C and D as durable contract text, so every decision is recorded on
merit and none is re-proposable on scope grounds.

**Tasks**:

- [ ] Re-read `context/contracts/batch-gate-stage.md` immediately before editing.
- [ ] **Replace** the `--skip-unchanged` rejection bullet in "Decisions Carried as Contract" with
      the per-call-site adjudication (D1/D2): adopted at Capture and Confirm on affirmative
      structural grounds; retained unconditionally for the five pre/post callers because a
      redeploy boundary genuinely exists between their paired snapshots. State the retained case
      affirmatively, as the task description requires.
- [ ] **Add the per-call-site ruling table (deliverable C)** covering all seven call sites —
      `orchestrate-cycle-plan.sh:1063/1131/1207`, `command-gate-out.sh:235/258`,
      `orchestrate-batch-gate.sh` Capture and Confirm — with columns for required depth
      (`full` / `--skip-slow` / `--only-gate N`), cache eligibility under D1, and the evidence for
      the row. **Every row cites its justifying property, including every row preserving today's
      behavior.** Correct the count to seven and the depth finding to five-of-five in the same
      edit; reference call sites by script and function/stage name alongside the line number, so
      the table does not rot on the next edit.
- [ ] Note in the table that `command-gate-out.sh`'s pair is the non-`/orchestrate` postflight
      path and so is not charged against an `/orchestrate` run's own census — the research
      report's own scoping correction.
- [ ] **Amend "Suite-Level Narrowing Convergence (Gate 8)"** for deliverable B and the (C)
      adoption: state affirmatively what full-depth Capture establishes that no `--skip-slow`
      snapshot does, record that the second claimed-independent reason for rejecting
      `--gate8-touched` was measurably overstated (with the live figures from Phase 5), and
      describe the cadence gating that now makes the narrowing admissible.
- [ ] **Add the (D) cadence ruling** and the cadence's own contract: the ledger shape, the bound
      and its derivation, what discharges an obligation, what never does (red close, `--dry-run`,
      timeout), and the fail-safe-toward-owed posture.
- [ ] **Add an "Invocation Cost Instrumentation" section** documenting the census log's schema,
      its site-attribution mechanism, its durability, and the system-wide caveat on
      `spawn_delta` — the research report's own Context Extension Recommendation, so a future cost
      investigation does not have to re-derive "no probe emits this."
- [ ] **Add the `specs/.orchestration/census/{session_id}.jsonl` row** to
      `context/standards/orchestrator-runtime-files.md`, with the same disposition as the
      `batch/` and `archive/` rows (durable provenance, untracked, covered by the existing
      `**/.orchestration/` directory class, out of the reaper's literal-glob reach). Verify that
      claim mechanically against `reap-session-runtime-files.sh`'s candidate globs rather than
      assuming it, as the neighboring rows' own notes record doing.
- [ ] Keep every addition a **lazy** plain backticked path reference. Do not add any file to the
      orchestrator's eager-load set — the gate20 eager-load total is already over baseline (see
      Measured baselines), and growing it would deepen a pre-existing red this task does not own.
- [ ] Add no task-number references to any file outside `specs/**`
      (`.claude/rules/no-task-references-in-deliverables.md`): cite `batch-gate-stage.md` section
      headings, script and function names, and the measured figures, never record numbers.
- [ ] Add no record-versioning language to these deliverables
      (`.claude/rules/no-record-versioning-in-deliverables.md`): the amended bullets state the
      current adjudication on its own merits, with no "previously", "no longer", "supersedes", or
      disposition table mapping an earlier draft's decision onto this one.

**Timing**: 2 hours

**Depends on**: 6

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/contracts/batch-gate-stage.md agent-system/extensions/core/context/standards/orchestrator-runtime-files.md agent-system/extensions/core/index-entries.json` covers these documentation surfaces via `test-audit-task-proposals.sh`, `test-context-reachability.sh`, `test-deploy-orphans.sh`, `test-deploy-propagation.sh`, `test-engine-written-state-paths-lib.sh`, `test-generate-context-line-counts.sh`, `test-handoff-dispatch-identity.sh`, `test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`, `test-manifest-scripts-sync.sh`, `test-orchestrate-build-dispatch.sh`, `test-roadmap-command-registration.sh`, `test-runtime-file-tracking.sh` and `test-session-runtime-files.sh` — the selector's full real-suite output for this phase's declared paths.

**Scope Hypothesis**: three files, all existing, and **no** new eager-loaded context entry.
Confirm the latter by re-running `test-verify-deploy-context-budget.sh` after the edit and
checking its reported eager-load total has not grown beyond the 75013 B measured at `bf835af`; a
growth means a reference was added as an `@`-import rather than a plain path and must be
corrected in this phase.

**Files to modify**:
- `agent-system/extensions/core/context/contracts/batch-gate-stage.md` - replace the `--skip-unchanged` rejection bullet; add the seven-row per-call-site ruling table; amend the Gate 8 convergence section; add the (D) cadence ruling and the Invocation Cost Instrumentation section
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` - add the census log row with its disposition
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: both edits above move their own `line_count` entries

**Verification**:
- `bash .claude/scripts/validate-artifact.sh` is not applicable to these paths; instead
  `test-context-reachability.sh`, `test-index-entries-schema.sh` and `test-runtime-file-tracking.sh`
  PASS.
- `bash agent-system/extensions/core/scripts/check-task-references.sh` reports no task-number
  reference introduced outside `specs/**` by these edits.
- `test-verify-deploy-context-budget.sh` **baseline-unchanged at 11 passed / 2 failed**, with its
  reported eager-load total not grown beyond 75013 B.
- Gate 3 (doc-lint) and Gate 5 (declared-vs-deployed parity) are **deferred by name to Phase 8's
  redeploy**: these source-store edits make the deployed tree legitimately stale until that phase
  runs, so no absolute clean pass on a deployed-vs-source drift gate is asserted here.
- `index-entries.json`'s `line_count` reconciliation is likewise deferred to Phase 8, which
  auto-repairs it during regeneration.

---

### Phase 8: Redeploy, re-verify, and close [NOT STARTED]

**Goal**: Regenerate the deployed tree from the source store, reconcile every coupled generated
surface, and verify the whole change with the attestation contract intact.

**Tasks**:

- [ ] Take a durable, non-reverting checkpoint before the regeneration:
      `bash .claude/scripts/git-snapshot.sh 776 --no-revert`. **Not** the default reverting form —
      two sibling tasks are live on this tree this cycle and a revert would discard their work.
- [ ] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree, which also
      auto-repairs `index-entries.json`'s `line_count` entries for the context files Phases 4 and
      7 edited.
- [ ] Confirm the regeneration landed every new file: `report-battery-census.sh`,
      `lib/full-sweep-cadence-lib.sh`, and both new test suites must now exist under the deployed
      `.claude/` tree.
- [ ] Re-derive the census one final time against the **deployed** copy, confirming the
      instrumentation is live on the path an `/orchestrate` run actually uses — the first point in
      this plan where a deployed-tree read is a true read of this task's own edits.
- [ ] Verify the attestation contract explicitly, not by inference: the
      provisional-`[COMPLETED]` semantics, the red-close demotion path through
      `orchestrate-close-status-bind.sh`, and owed-sweep discharge gating all still hold.
- [ ] Confirm no file outside this task's declared scope was modified, and that no sibling's
      in-flight edit was staged: `git status --short` reviewed, then targeted explicit-file-list
      staging only — never `git add -A`, `git add .`, a directory or glob pathspec, or
      `git commit -am`.

**Timing**: 1 hour

**Depends on**: 7

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`
- `agent-system/extensions/core/index-entries.json` - reconciled by the regeneration's own auto-repair

**Verification**:
- In-dispatch obligation under `/orchestrate`: the scoped touched-path check over this task's
  whole touched set —
  `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/lib/deploy-baseline-lib.sh agent-system/extensions/core/scripts/lib/full-sweep-cadence-lib.sh agent-system/extensions/core/scripts/orchestrate-batch-gate.sh agent-system/extensions/core/scripts/report-battery-census.sh agent-system/extensions/core/scripts/tests/test-battery-census.sh agent-system/extensions/core/scripts/tests/test-full-sweep-cadence.sh agent-system/extensions/core/scripts/tests/test-deploy-baseline-lib.sh agent-system/extensions/core/scripts/tests/test-orchestrate-batch-gate.sh agent-system/extensions/core/context/contracts/batch-gate-stage.md agent-system/extensions/core/context/standards/orchestrator-runtime-files.md agent-system/extensions/core/context/patterns/orchestrate-batch-results-template.md` —
  returning no NEW failure beyond the recorded baseline. **The complete gate set is deferred to
  the orchestration close** (`context/contracts/batch-gate-stage.md`'s once-per-invocation batch
  gate stage), not independently run in this dispatch.
- Gate 5 (declared-vs-deployed parity/content-hash equality) and Gate 13 (whole-tree orphan
  detection) PASS absolutely post-redeploy — both measured green at this task's starting commit
  before any edit, which is what justifies an absolute criterion here rather than a
  baseline-relative one.
- Gate 3 (doc-lint) PASSES post-redeploy, discharging the deferral Phase 7 recorded.
- `test-verify-deploy-context-budget.sh` **baseline-unchanged at 11 passed / 2 failed**.
- `records/invocation-census.md` records a final deployed-tree census entry, confirming the
  instrumentation is live on the path `/orchestrate` uses.

---

## Testing & Validation

- [ ] `test-battery-census.sh` passes, including the fail-open unwritable-directory case asserting
      a snapshot's stdout is byte-identical.
- [ ] `test-full-sweep-cadence.sh` passes, including the fail-safe-toward-owed malformed-ledger
      case.
- [ ] `test-deploy-baseline-lib.sh` passes, including the unchanged-default regression guard
      proving the five pre/post callers' forwarded args and stderr warning are byte-identical.
- [ ] `test-orchestrate-batch-gate.sh` passes with existing Cases 31/32/34 intact alongside every
      new Capture/Confirm, cadence-gating and attestation case.
- [ ] `test-gate-cache-lib.sh` and `test-verify-touched.sh` pass (both measured green at
      `bf835af`).
- [ ] `test-verify-deploy-context-budget.sh` is baseline-unchanged at 11 passed / 2 failed, with
      its eager-load total not grown beyond 75013 B.
- [ ] Post-redeploy: Gate 3, Gate 5 and Gate 13 pass absolutely.
- [ ] The before/after census shows a measured reduction in aggregate battery-seconds for the
      Capture/Confirm pair, with both sides' load conditions stated.
- [ ] The attestation contract is verified explicitly: provisional-`[COMPLETED]` semantics,
      red-close demotion via `orchestrate-close-status-bind.sh`, owed-sweep discharge gating.
- [ ] Every row of the seven-row ruling table cites a justifying property, including every row
      preserving today's behavior.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lib/deploy-baseline-lib.sh` — census emitter and the
  `--allow-skip-unchanged` per-caller opt-in
- `agent-system/extensions/core/scripts/lib/full-sweep-cadence-lib.sh` — the cadence (new)
- `agent-system/extensions/core/scripts/orchestrate-batch-gate.sh` — Capture/Confirm cache
  adoption, site attribution, cadence wiring, cadence-gated `--gate8-touched`
- `agent-system/extensions/core/scripts/report-battery-census.sh` — census reader (new)
- `agent-system/extensions/core/scripts/tests/test-battery-census.sh` — new suite
- `agent-system/extensions/core/scripts/tests/test-full-sweep-cadence.sh` — new suite
- `agent-system/extensions/core/scripts/tests/test-deploy-baseline-lib.sh` — extended
- `agent-system/extensions/core/scripts/tests/test-orchestrate-batch-gate.sh` — extended
- `agent-system/extensions/core/context/contracts/batch-gate-stage.md` — the seven-row ruling
  table, the three rulings, the instrumentation contract section
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` — the census log
  row
- `agent-system/extensions/core/context/patterns/orchestrate-batch-results-template.md` — overdue
  sweep surfaced on the OWED SWEEP line
- `agent-system/extensions/core/index-entries.json` — reconciled `line_count` entries
- `specs/776_battery_invocation_cost_profile_and_fix/records/census-before.jsonl` and
  `measure-before.log` — deliverable E's "before"
- `specs/776_battery_invocation_cost_profile_and_fix/records/census-after.jsonl` and
  `measure-after.log` — deliverable E's "after"
- `specs/776_battery_invocation_cost_profile_and_fix/records/invocation-census.md` — deliverable A
- `specs/776_battery_invocation_cost_profile_and_fix/records/timings-for-586.md` — deliverable B's
  material, handed to the suite-corpus consumer

## Rollback/Contingency

**Per-phase descoping, preferred over rollback.** Phase 5 is the one genuinely droppable
increment: if Phase 4's cadence cannot be shown to hold, mark Phase 5
`[COMPLETED WITH EXCLUSIONS]` with a `#### Reasoned Exclusions` record enumerating its remaining
items, and carry the affirmative (C)/(D) ruling into Phase 7 unchanged. The cadence from Phase 4
still stands on its own existing consumer (D4), and nothing already landed needs reverting.
Phases 1-4 are each independently valuable and committed per green sub-step.

**If a landed change must actually be reverted.** The source-store edits are confined to the files
enumerated in Artifacts & Outputs, each committed per green sub-step, so a single-file or
single-phase revert is the first resort — fix forward or revert the specific commit, never discard
uncommitted work to reach a passing build. Where a genuine working-tree rollback is unavoidable,
follow `context/contracts/recovery.md`'s rollback rung for the exact invocation shape, including
its out-of-scope override flag. **Two sibling tasks are live on this tree this cycle**, so a
whole-tree revert would discard their work: scope any rollback to this task's own `file_scope` and
report rather than proceed if it cannot be so scoped.

**If the redeploy itself misbehaves.** Phase 8's `--no-revert` checkpoint is the restore point. The
battery under investigation is the same battery that verifies this record's own redeploy, so a
post-redeploy failure must be checked against the Phase 6 census and the recorded baselines before
being attributed to this change — and against `git log` and sibling territory before being
attributed to this task at all.

**If coverage would be reduced.** The invariant is non-negotiable: abandon the narrowing rather
than ship it without a working compensator. Converting a slow check into an absent one, or into a
cache hit that can mask a real finding, is the failure mode this plan is built to avoid.
