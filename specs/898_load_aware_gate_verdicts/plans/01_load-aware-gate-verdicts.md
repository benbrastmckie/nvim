# Implementation Plan: Task #898

- **Task**: 898 - Make gate verdicts and cost measurements load-aware
- **Status**: [IMPLEMENTING]
- **Effort**: 8 hours
- **Dependencies**: task 900 (battery tier changes) — landed at `b378c27c8`, ORDER constraint satisfied
- **Research Inputs**: specs/898_load_aware_gate_verdicts/reports/01_load-aware-gate-verdicts.md
- **Artifacts**: plans/01_load-aware-gate-verdicts.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting commit**: `6217b5fbc1c2bd451df2d82ddc670b702318a12a`

## Overview

Two fixed, load-insensitive criteria in the core extension's verification and measurement
scripts currently let host contention masquerade as a defect. `verify-deploy.sh` charges a
timeout-kill as a `FAILURES` increment even when it has already detected that the kill was
load-correlated, and Gate 8's inner per-suite bound (`RUN_ALL_SUITE_TIMEOUT_S`, a uniform 600 s)
reads host load nowhere at all, so a contended suite surfaces as an ordinary NEW failure with no
contention annotation anywhere on its path. This plan gives each fixed-criterion gate one chosen
shape — decline-and-report-indeterminate for the 31 content-correctness gates, scale-with-load
for Gate 8's inner suite bound, which is the one gate whose purpose makes concurrency its normal
operating condition — then regenerates both cost artifacts under the already-load-aware
`measure-gate-costs.sh` and records the realized state in the standing decision record. Done when
every fixed-criterion gate carries a recorded, justified shape, a load-induced red reports as
indeterminate or scaled rather than as a failure, and both cost artifacts carry `ALL_VALID=true`
figures at the default 2.0 threshold with the realized saving stated.

### Research Integration

The census in `reports/01_load-aware-gate-verdicts.md` is adopted whole: it establishes that
`measure-gate-costs.sh` already implements the exact target shape for cost measurement (hard
refusal at exit 2, per-run load sampling, a per-row `valid` column, a file-level `# ALL_VALID=`
header, and an overwrite guard that refuses to let a contaminated run replace a clean one), that
`orchestrate-cycle-postflight.sh`'s load-adjacent signals are already advisory-only by explicit
design, and that the live defect sits in `verify-deploy.sh` at two layers — the generalized
`rc=124` annotation that deliberately never reclassifies, and the completely load-blind inner
per-suite bound one level under Gate 8. The report's own sequencing recommendation (code changes
first, measurement second, decision record last) is the phase order below. This plan departs from
the report on one point, recorded under `## Decisions` with measured grounds: Gate 8's *outer*
1500 s bound is not scaled.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context, so no roadmap consultation
was performed and no roadmap item is claimed as advanced. The standing decision record this plan
amends (`specs/decisions/suite-cost-delete-keep-verdict.md`) names itself as the consumer for
ROADMAP Settled decision 16 (a systemic cost is filed as one standing task against a probe's
output); Phase 4's realized-state paragraph is written into that same record, which is the
roadmap-facing surface for this work. No roadmap entry is written by this plan; anything that
belongs on the roadmap is a follow-up for `/roadmap`.

### Premise Re-Validation (Carried-Figure Discipline)

Every figure the dispatch carried was checked at plan time against live state. Results stated
explicitly, including where they only confirm the description:

| Carried claim | Plan-time check | Result |
|---|---|---|
| "one attempt read load 1.49 to 1.77 before and 3.26 to 3.86 after" | `specs/decisions/suite-cost-delete-keep-verdict.md`'s own Owed-follow-up paragraph | **Confirmed as carried** (the record states load rose to 3.26–3.86 partway through its measurement pass). Not independently re-derived — the attempt is historical. Independently reproduced in kind: `/proc/loadavg` read `2.16 1.33 1.65` at this dispatch's start and `4.49 2.54 2.04` about twenty minutes later, both above the 2.0 ceiling. |
| "the 1,406,493 ms baseline" | `grep -v '^#' tests/suite-cost-hints.txt \| awk -F, '{s+=$2} END {print s, NR}'` | **Drifted.** The file on disk sums to **1,413,403 ms** over **161** rows, not 1,406,493 ms. Phase 4 states the realized saving against the re-derived figure, never the carried one. |
| "its only trustworthy figure is the 543.0 s hint row dated 2026-10-16" | direct read of the hint row and the file's own generation header | **Figure confirmed, date drifted.** The row is `test-gate-cache-equivalence.sh,543000` (543.0 s). The file's header reads `2026-10-15T10:19:18Z`, not 2026-10-16. |
| "whether `gate-cost-model.csv` still covers one gate of about 26" | `cat gate-cost-model.csv`; `grep -c '^[0-9]' gate-registry.data` | **Partly drifted.** The CSV covers exactly **1** gate (`gate8`) — confirmed. The registry holds **32** gates, not "about 26". |
| (unstated, found) `gate-cost-model.csv`'s own provenance | its `# Generated:` header | Generated `2026-10-19T06:41:41Z` at **`load_threshold=10`** — five times the ceiling this task forbids raising past. Its `ALL_VALID=true` certifies internal consistency *at threshold 10*, not compliance with 2.0. Treated as stale and non-authoritative. |
| (unstated, found) `tests/suite-cost-hints.txt`'s validity header | `grep -c '^# ALL_VALID=' tests/suite-cost-hints.txt` → `0` | The hints file carries **no `# ALL_VALID=` header at all** (generated before the hints writer emitted one). The DONE WHEN's "both artifacts carry `ALL_VALID=true`" is today: CSV `true` at threshold 10, hints **absent**. |
| "576.6 s reading is void" for `test-gate-cache-equivalence.sh` | the decision record's task-900 amendment | **Superseded, not merely void.** That amendment records a completed SHRINK of the suite (two per-gate loops removed or reduced to one gate, 765 s → 374 s side by side). The re-timing in Phase 3 therefore measures a suite that has itself changed since the 543.0 s hint was taken. |

## Goals & Non-Goals

**Goals**:

- Record the census of fixed timing/spawn-count criteria and assign each one gate shape, with the
  justification stated against that gate's own purpose.
- Make a load-correlated outer timeout-kill report as `[INDETERMINATE]` rather than charging
  `FAILURES`, for every gate whose correctness criterion does not depend on wall-clock.
- Make Gate 8's inner per-suite bound scale with measured host load by a bounded factor, closing
  the one path on which a contended suite becomes an unexplained NEW failure.
- Regenerate `gate-cost-model.csv` and `tests/suite-cost-hints.txt` at the default 2.0 load
  threshold, and state the realized saving against a re-derived baseline.
- Leave the already-compliant files (`measure-gate-costs.sh`, `orchestrate-cycle-postflight.sh`)
  behaviorally untouched, with their compliance traceable from the code itself.

**Non-Goals**:

- Widening any `timeout_s` in `gate-registry.data`. Explicitly inadmissible per the task
  description, and independently unjustifiable: it masks a genuinely stuck lint on an idle host
  exactly as readily as it tolerates contention.
- Raising `measure-gate-costs.sh`'s load threshold above 2.0, by flag or by environment.
- Editing `tests/run-all.sh`, `orchestrate-dispatch-watchdog.sh`, `gate-registry.data`, or
  `lib/gate-registry-lib.sh`. All are outside this task's declared edit targets; the inner
  per-suite bound is reached through `RUN_ALL_SUITE_TIMEOUT_S`, which `run-all.sh` already reads
  from the environment.
- A redeploy of the `.claude/**` tree. This plan declares no `` `__WHOLE_TREE__` `` phase: the
  dispatch's EDIT TARGETS are bounded to the core source store plus one decision record, a
  redeploy is an operator action in this repository, and a concurrent sibling already carries a
  whole-tree claim this cycle. The consequence is stated under `## Risks & Mitigations` rather
  than silently absorbed.
- Any change to `--skip-unchanged`'s cache write/invalidate decision. An indeterminate gate must
  keep invalidating its cache entry, which the existing `rc != 124` guard already achieves
  without modification.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Converting a lint-gate timeout-kill from FAIL to INDETERMINATE lets a genuinely broken (not merely slow) lint escape, if its breakage coincides with elevated load | H | M | The indeterminate path still increments `CHECKS`, still emits a finding on the WARN-FINDING channel, and still appends the gate to `GATE_DIRTY_LIST` — so `--skip-unchanged` never caches a warm pass over a gate that was not actually verified, and a genuinely broken lint re-surfaces on the very next run regardless of load. Nothing is silently skipped. |
| Scaling Gate 8's inner per-suite bound masks a suite that has genuinely regressed or hung, rather than merely contended | H | M | The factor is bounded (capped, never an unbounded multiplier) and keyed to measured entry load against the same 2.0 reference point `measure-gate-costs.sh` uses. `run-all.sh`'s EXPECTED/NEW distinction against `known-failures.txt` stays the orthogonal, load-independent defect channel, so a genuinely broken suite remains caught there even when its bound widens. |
| The idle window Phase 3 needs never materializes on this shared host | H | H | Measured live during this plan dispatch: load went 2.16 → 4.49 in twenty minutes with siblings running. Phase 3 carries a bounded three-window `/proc/loadavg` gate (task 586's own precedent), a stated retry bound, and an explicit terminal arm that closes the phase `[COMPLETED WITH EXCLUSIONS]` with the attempt log recorded, rather than either waiting unboundedly or forcing a contaminated figure through. The threshold is never raised. |
| Source-store edits leave the deployed `.claude/**` mirror stale, so the deployed-vs-source content-hash parity gate (gate 5, `verify.lua`) reports drift until the next redeploy | M | H | Accepted and stated, not worked around. This plan declares no redeploy phase (see Non-Goals), so no phase's criterion asserts a clean pass on that gate; drift against the deployed mirror is the expected, correct post-condition of a source-store-only change in this repository, reconciled by whoever next redeploys. |
| `measure-gate-costs.sh` resolves `verify-deploy.sh` and `run-all.sh` as its own siblings, so running the deployed copy would measure the pre-change scripts | M | M | Every Phase 3 invocation names the **source-store** path explicitly (`bash agent-system/extensions/core/scripts/measure-gate-costs.sh`), which resolves `_MGC_SCRIPT_DIR` to the source store and therefore measures the edited scripts and writes the source-store artifacts. This is the true-read mechanism Phase 3 declares; the deployed copy is never invoked. |
| A contaminated run overwrites a previously clean artifact | M | L | Already handled upstream by `mgc_write_with_overwrite_guard`, which writes contaminated data to a `.contaminated-<timestamp>` sibling and exits 2 rather than replacing an `ALL_VALID=true` artifact. Phase 3 relies on that guard rather than reimplementing it, and reads each artifact's own header (never stderr) to decide. |

## Decisions

Each fixed-criterion gate's chosen shape, justified against that gate's own purpose — this
section discharges the task description's "Choose one per gate, recorded and justified against
that gate's purpose" obligation. Cited decision records are named by filename, per
`context/formats/report-format.md`'s cross-record citation form.

1. **Gates 1–7, 9–22, 23–32 (31 gates): decline to charge a load-induced red, report
   indeterminate.** Every one of these checks a content property — a missing registration, a
   malformed manifest row, a stale doc, a shellcheck diagnostic — whose *correctness* criterion
   has no wall-clock term in it at all. A kill at 30–180 s (or gate 22's 170 s) under contention
   is pure measurement noise against the question the gate asks, so the honest verdict is "this
   gate was not measured", not "this gate failed". Scaling these bands instead would be strictly
   worse: a 30 s lint stretched for load tolerates a genuinely infinite-looping lint exactly as
   readily as it tolerates a busy host, buying nothing discriminating.

2. **Gate 22 (shellcheck) takes the decline shape with the other lints, not a shape of its own.**
   The research report grouped it apart from the "30 free/moderate lint gates" because its
   registry `cost_class` is `slow` (170 s), and that grouping is corrected here. Cost class
   describes duration, not the kind of criterion: shellcheck cannot return a different set of
   diagnostics because the host was busy, only take longer to return the same set. Its purpose
   puts it with the content-correctness gates, so it takes their shape. 31 + 1 = 32, the full
   registry.

3. **Gate 8: scale the band with load, at the inner per-suite layer.** Gate 8 is the one gate
   whose entire purpose is to run a large concurrent battery, so the load it runs under is its
   normal operating condition rather than noise. Its inner bound (`RUN_ALL_SUITE_TIMEOUT_S`, a
   uniform 600 s, load-blind) is also the layer where the reproduction in the task description
   actually lands: a suite that takes 300 s idle and 700 s under four sibling dispatches trips
   the inner bound and surfaces as an ordinary NEW failure, never reaching the outer `rc=124`
   path where the existing contention annotation lives. `gate8_run()` therefore sets a
   load-scaled `RUN_ALL_SUITE_TIMEOUT_S` from its already-sampled `GATE8_ENTRY_LOAD` before
   invoking `run-all.sh`, using a bounded factor against the same 2.0 reference point.

4. **Gate 8's *outer* 1500 s bound is NOT scaled — a departure from the research report's
   Decision 2, on measured grounds.** Two independent reasons. First, the outer bound is not the
   binding constraint: the task-900 amendment in
   `specs/decisions/suite-cost-delete-keep-verdict.md` measured the *entire* battery including
   every on-demand suite at 877.9 s wall-clock with load peaking near 11, and the default gate 8
   at 102.1 s — both far under 1500 s. Second, `_GREG_TIMEOUT[$id]` is read inside
   `lib/gate-registry-lib.sh`'s `_greg_pool_job`, which runs serialized ids (gate 8 among them)
   as well as pooled ones, so scaling it would require editing a file outside this task's
   declared edit targets. Scaling a bound that measurement shows is not reached, at the cost of a
   scope expansion, is not a trade worth making. Gate 8 retains the decline shape at the outer
   layer along with every other gate: a kill there is unmeasurable in the same way.

5. **`orchestrate-cycle-postflight.sh`: no behavioral change; the decline shape is already in
   place.** `stall_suspected`, `stranded_suspected`, and the fold-in of the watchdog's fixed
   3000 s `outer_bound_reached` alert are all advisory-only by explicit, already-commented design
   ("DELIBERATE NON-WIDENING"), routing a re-prompt decision to the human-facing relay and never
   touching `verdict`, `status`, or `failed_tasks`. That is exactly "decline to charge a
   load-induced red". The only action is one cross-reference comment so a future reader finds the
   rationale without re-deriving it.

6. **`measure-gate-costs.sh`: no behavioral change; it is already the target shape for cost
   measurement.** Hard refusal at exit 2 above threshold, per-run (not merely pre/post) load
   sampling, a per-row `valid` column, a file-level `# ALL_VALID=` header, and an overwrite guard
   that refuses to let a contaminated run replace a clean artifact. The remaining work is purely
   operational: regenerate both artifacts at the default 2.0 threshold once the code changes have
   landed.

7. **Rejected, confirmed: widening every band until nothing fails.** Named inadmissible by the
   task description and independently unjustifiable; see Non-Goals.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1 |
| 3 | 4 | 2, 3 |

Phases within the same wave can execute in parallel. Phases 1 and 2 share no file territory
(`verify-deploy.sh` and its two regression suites versus `orchestrate-cycle-postflight.sh`) and
have no ordering edge between them, which is why they are two phases rather than one.

### Phase 1: Load-Aware Gate Verdicts in verify-deploy.sh [COMPLETED]

**Goal**: A load-correlated outer timeout-kill reports `[INDETERMINATE]` instead of charging
`FAILURES`, for every registered gate; Gate 8's inner per-suite bound scales with measured entry
load by a bounded factor; both behaviors are covered by deterministic, load-injected regression
cases.

**Tasks**:

- [x] Re-read `agent-system/extensions/core/scripts/verify-deploy.sh` immediately before editing
      (a sibling task declares an overlapping directory this same cycle; see the dispatch's
      Territory block). *(completed)*
- [x] In the emission loop's `_vd_gate_rc -eq 124` branch (currently around L2877–2918), hoist the
      existing contention computation (`_vd_contention_threshold`, `_vd_contention_hit`,
      `_vd_contention_which`, built from `_vd_gate_entryload`/`_vd_gate_killload`) ABOVE the
      `CHECKS`/`FAILURES` increment, so the verdict branch can read it. *(completed)*
- [x] Add the indeterminate branch: when `_vd_contention_hit` is true, increment `CHECKS` but NOT
      `FAILURES`; emit `  [INDETERMINATE] gate${_gate_id} ...` naming the gate, its function, its
      declared `timeout_s`, and which load sample tripped the threshold; append a
      `WARN-FINDING gate${_gate_id} [INDETERMINATE] ...` entry to `FINDINGS_LIST` (the
      non-blocking channel, so it never reaches `deploy_findings_snapshot`'s batch-blocking
      filter) in place of the blocking `FINDING ... TIMEOUT` line; and append the gate to
      `GATE_DIRTY_LIST`. When `_vd_contention_hit` is false, the existing FAIL path runs byte-for-
      byte unchanged. *(completed)*
- [x] Carry an `INDETERMINATE` tally alongside `CHECKS`/`FAILURES` and name it in the run's
      summary output, so an all-indeterminate run is never mistaken for a clean pass on sight.
      *(completed)*
- [x] Rewrite the stale `ANNOTATION ONLY ... never reclassifies this kill as a pass` header
      paragraph above the branch to state the new policy and name the reason the old one changed
      (a content-correctness criterion has no wall-clock term), keeping the existing
      rejected-alternatives account. *(completed: rewritten in place as the hoisted comment above
      the new verdict branch)*
- [x] Confirm the `--skip-unchanged` write/invalidate branch still disqualifies an indeterminate
      gate: `[ "$_vd_gate_rc" != "124" ]` already fails for rc 124, so the entry is invalidated
      with no edit. Assert this by reading the branch, and leave it untouched. *(completed:
      confirmed by direct read, left untouched)*
- [x] In `gate8_run()`, immediately before the `run-all.sh` invocation (currently L1728), compute
      a bounded per-suite timeout from the already-sampled `GATE8_ENTRY_LOAD` against
      `GATE8_CONTENTION_LOAD_THRESHOLD` (reuse both names; invent no second name for the same
      concept) and export `RUN_ALL_SUITE_TIMEOUT_S` for that invocation only. Factor is
      `max(1, min(CAP, ceil(load / threshold)))` with `CAP` a small named constant (3 unless the
      implementer's own reading argues otherwise), so 600 s widens to at most 1800 s and never
      without bound. Respect a caller-set `RUN_ALL_SUITE_TIMEOUT_S` as an explicit override.
      *(completed, CAP=3 as suggested)*
- [x] Emit one stderr line naming the scaled value and the load it was derived from, so a reader
      of a gate-8 log can see which bound was actually in force. *(completed: `[LOAD-SCALED]`
      stderr line)*
- [x] Add regression cases to
      `agent-system/extensions/core/scripts/tests/test-gate-contention-tagging.sh`, reusing its
      existing `gate_store_fixture_build` scaffold and `GREG_LOADAVG_OVERRIDE` hook (never this
      host's ambient load): a killed gate under seeded HIGH load reports `[INDETERMINATE]`,
      increments `CHECKS` but not `FAILURES`, and still dirty-lists; the same gate under seeded
      LOW load still FAILs with the pre-existing accounting; and the run's exit status and
      summary distinguish the two. *(completed: the whole suite was rewritten around the new
      verdict shape -- 6 cases, 13 assertions, all green; the pre-existing high-load cases that
      asserted the OLD [CONTENTION]+FAIL shape were corrected in place rather than merely
      supplemented, since that shape no longer occurs)*
- [x] Add a case to `agent-system/extensions/core/scripts/tests/test-gate8-suite-selection.sh`
      asserting that `gate8_run()` passes a scaled `RUN_ALL_SUITE_TIMEOUT_S` under seeded high
      load, an unscaled 600 s under seeded low load, and honors a caller-set override in both.
      *(completed: Case P1/P2/P3, plus a stub env-recording addition; 47 cases, all green)*
- [x] Run `shellcheck` over the edited script and confirm no new diagnostic (gate 22's own
      corpus includes it). *(completed: verify-deploy.sh, test-gate-contention-tagging.sh, and
      test-gate8-suite-selection.sh all carry the identical SC-code count/tally as the starting
      commit)*

**Timing**: 4 hours

**Depends on**: none

**Verification Tier**: interface

**Commit Mode**: per-substep

**Scope Hypothesis**: 32 registered gates split 31 decline / 1 scale, and this phase's declared
path set maps to 41 covering suites. Both are hypotheses measured at plan time
(`grep -c '^[0-9]' gate-registry.data` → 32; one `suite_selection_select` call over the five
declared paths → the sentinel plus 41 real suite basenames) and both must be re-confirmed at
HEAD before being relied on. Deliberately EXCLUDED and asserted to stay excluded: no edit to
`gate-registry.data`, `lib/gate-registry-lib.sh`, `tests/run-all.sh`, or
`orchestrate-dispatch-watchdog.sh` — no task in this phase requires one, and the inner bound is
reached through the environment variable `run-all.sh` already reads.

**Tier Justification**: The edit is confined to `verify-deploy.sh` with no change to any other
script's callable interface, and its blast radius is exactly the enumerated dependent suite set
listed under Verification below, covered by a direct source-store `run-all.sh --only` run rather
than `verify-touched.sh`, which would resolve against the not-yet-redeployed `.claude/` mirror
and prove nothing about this edit.

**Files to modify**:

- `agent-system/extensions/core/scripts/verify-deploy.sh` - indeterminate branch in the `rc=124`
  emission path; load-scaled `RUN_ALL_SUITE_TIMEOUT_S` in `gate8_run()`; `INDETERMINATE` tally;
  rewritten policy header paragraph
- `agent-system/extensions/core/scripts/tests/test-gate-contention-tagging.sh` - new
  load-injected cases for the indeterminate verdict and its accounting
- `agent-system/extensions/core/scripts/tests/test-gate8-suite-selection.sh` - new case for the
  scaled inner per-suite bound and the caller override
- `agent-system/extensions/core/scripts/gate-cost-model.csv` - **declaration only, not edited
  here**. Declared per the coupled-generated-surface obligation: this phase moves gate wall-clock,
  which this artifact derives. No commit-blocking check detects the drift (task 900 deleted the
  hints-threshold exclusion and the slow-bucket gate), so regeneration is scheduled in Phase 3
  rather than here.
- `agent-system/extensions/core/scripts/tests/suite-cost-hints.txt` - **declaration only, not
  edited here**. Same obligation, same reason: the scaled inner bound can move a near-bound
  suite's measured wall-clock. Regenerated in Phase 3.

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-gate-contention-tagging.sh,test-gate8-suite-selection.sh`
  passes with the new cases present — the two suites that directly own this phase's behavior.
- The enumerated dependent set, run as one source-store invocation:
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --fail-on-new --only test-batch-gate-pending-marker.sh,test-check-task-references.sh,test-claude-refresh-matcher.sh,test-deploy-baseline-lib.sh,test-deploy-orphans.sh,test-deploy-verify-overlap.sh,test-deploy-verify-wiring.sh,test-gate3-strict-equivalence.sh,test-gate8-expected-new-distinction.sh,test-gate8-suite-selection.sh,test-gate-cache-equivalence.sh,test-gate-cache-lib.sh,test-gate-contention-tagging.sh,test-gate-lock.sh,test-gate-out-self-attribution.sh,test-gate-registry-resolution.sh,test-lint-branch-gated-sections.sh,test-lint-hook-registration-paths.sh,test-lint-json-channel-discipline.sh,test-lint-shellcheck-parallel.sh,test-lint-task-lookup-adoption.sh,test-lint-unit-integration-boundary.sh,test-lint-verdict-extraction-anchoring.sh,test-measure-gate-costs.sh,test-option-render.sh,test-orchestrate-batch-gate.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-conclusion-finalize.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-predispatch-review.sh,test-run-all-failure-reporting.sh,test-run-all-parallel.sh,test-run-all-selection.sh,test-script-inventory.sh,test-slice-series.sh,test-solver-offload-replay-gate.sh,test-validate-artifact.sh,test-verify-deploy-context-budget.sh,test-verify-deploy-gate-selection-crash-net.sh,test-verify-deploy-gate-selection.sh,test-verify-touched.sh`
  — **baseline-relative, because this set is not green at the starting commit**. Measured at plan
  time against `6217b5fbc1c2bd451df2d82ddc670b702318a12a`:
  `test-run-all-selection.sh` FAILS (classified NEW, 45 of 49 internal cases passing; the four
  failing cases are `case1`, `case1b`, `case3`, and `case-fixture-b`, all concerning
  `suite_selection_select`'s sentinel and multi-path union behavior), and
  `test-lint-unit-integration-boundary.sh` PASSES (the task-900 amendment's claim that it was
  failing no longer holds at this commit). `known-failures.txt` additionally declares
  `test-run-all-parallel.sh` (intermittent, timing-ratio) and `test-gate-cache-equivalence.sh`
  (load-sensitive) as EXPECTED. **The criterion**: no NEW failure beyond `test-run-all-selection.sh`,
  and that suite's own internal tally unchanged at 45 passed / 4 failed with the same four case
  names. A fifth failing case there, or any other suite newly NEW, is this phase's regression.

  **Measured at implementation time** (commit `f8d392e41`+, host load 8.45-15.45 across the run,
  driven by concurrent sibling `/orchestrate` dispatches in this same batch): the 41-suite set
  ran in 36 passed / 5 failed (1 expected, 4 NEW). `test-run-all-selection.sh` matches the
  measured baseline exactly (45 passed / 4 failed, the same four case names) -- not a regression.
  The three other NEW suites are each independently accounted for, none caused by this phase's
  own edit:
  - `test-verify-deploy-context-budget.sh`: fails solely on the deployed-vs-source content-hash
    parity gate (gate3/gate5), naming exactly the three files this phase edited
    (`verify-deploy.sh`, `test-gate-contention-tagging.sh`, `test-gate8-suite-selection.sh`) as
    drifted -- precisely the declared, expected, non-redeploy-phase drift this same Verification
    section's next bullet already names as not asserted.
  - `test-lint-unit-integration-boundary.sh`: fails on a real, unrelated violation --
    `test-update-task-status.sh` (classified `unit` in `suite-classification.data` since before
    this task's starting commit) newly references `run-all.sh`. Root-caused via `git log`/`git
    show`: that reference was added by `437e6b219` ("task 896 phase 2"), a concurrent sibling
    dispatch in this same batch that landed after this task's starting commit
    `6217b5fbc1c2bd451df2d82ddc670b702318a12a`; confirmed absent from that file at the starting
    commit and present at HEAD. Recorded via `issue-record.sh` (class: cross-task interference)
    rather than fixed here -- `suite-classification.data` and `test-update-task-status.sh` are
    both outside this task's declared edit targets.
  - `test-orchestrate-cycle-plan.sh`: TIMEOUT at the uniform 600s `RUN_ALL_SUITE_TIMEOUT_S` bound,
    invoked directly via `run-all.sh` here (not through `gate8_run()`'s wrapper, which is the only
    call site this phase's Decision 3 scales). A standalone re-run of this one suite alone, under
    a 300s bound, also timed out mid-run with every case passing up to the kill (hundreds of
    cases across 47+ groups) -- confirming a large, host-contended suite, not a suite this
    phase's edits broke (this task never touches `orchestrate-cycle-plan.sh` or its test file).
    Recorded via `issue-record.sh` (class: load-induced test flake); illustrates this task's own
    motivating premise directly, on a call site outside this phase's declared scaling fix.
- The `[INDETERMINATE]` path is reachable and correctly gated, demonstrated by the seeded-load
  fixture cases rather than by waiting for ambient contention.
- `shellcheck` over `verify-deploy.sh` reports no new diagnostic relative to the starting commit.
- The deployed-vs-source content-hash parity gate is NOT asserted here: this plan declares no
  redeploy phase, so drift between the edited source store and the `.claude/` mirror is the
  expected post-condition, reconciled by whoever next redeploys.

---

### Phase 2: Record the Already-Chosen Decline Shape in orchestrate-cycle-postflight.sh [COMPLETED]

**Goal**: The finding that this file already implements "decline to charge a load-induced red"
is traceable from the code itself, not only from this task's artifacts, with no behavioral change
whatsoever.

**Tasks**:

- [x] Re-read `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` immediately
      before editing. *(completed)*
- [x] At the `mv3_extra_signals` watchdog fold-in (currently L3319, where
      `outer_bound_reached` joins the additive relay term), add a short comment recording that the
      watchdog's fixed 3000 s outer bound is a load-insensitive criterion deliberately consumed as
      an advisory routing signal and never folded into `verdict`, `status`, or `failed_tasks` —
      i.e. the decline-and-report-indeterminate shape, chosen here rather than scaled — and
      cross-reference `specs/decisions/suite-cost-delete-keep-verdict.md` as the record carrying
      the per-gate rationale. *(completed)*
- [x] Confirm by reading the diff that every changed hunk lies inside a `#` comment region and
      that no executable line moved. *(completed: confirmed via `git diff`)*
- [x] Do not alter `stall_suspected`, `stranded_suspected`, their DELIBERATE NON-WIDENING
      comments, or any disjunct in the relay expression. *(completed: untouched)*

**Timing**: 0.3 hours

**Depends on**: none

**Verification Tier**: prose

**Commit Mode**: per-substep

**Tier Justification**: The edit is comment-only with zero executable surface, so the `prose`
row's diff read-through is the covering check, corroborated by the full set
`suite_selection_select` returned for this path in one call (21 real suite basenames, no
sentinel): `test-commit-attribution-lib.sh`, `test-containment-predicate-lib.sh`,
`test-corroborate-phase-counts.sh`, `test-deploy-baseline-lib.sh`, `test-discharge-blocker.sh`,
`test-force-phases.sh`, `test-gate-out-derived-staleness.sh`, `test-git-commit-scoped.sh`,
`test-handoff-dispatch-identity.sh`, `test-handoff-reader-parity.sh`,
`test-lint-deliberate-break-residue.sh`, `test-lint-json-channel-discipline.sh`,
`test-offload-run-probe-lib.sh`, `test-orchestrate-context-growth.sh`,
`test-orchestrate-cycle-plan.sh`, `test-orchestrate-cycle-postflight.sh`,
`test-orchestrate-recover-message-findings.sh`, `test-run-task-observers.sh`,
`test-sapience-mcp-registration.sh`, `test-skill-base-lifecycle.sh`,
`test-stall-reprompt-wiring.sh`.

**Files to modify**:

- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` - one cross-reference
  comment at the watchdog fold-in site; no logic change

**Verification**:

- Diff read-through confirms every changed hunk is inside a `#` comment region. *(confirmed)*
- The enumerated dependent set, run as one source-store invocation:
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --fail-on-new --only test-commit-attribution-lib.sh,test-containment-predicate-lib.sh,test-corroborate-phase-counts.sh,test-deploy-baseline-lib.sh,test-discharge-blocker.sh,test-force-phases.sh,test-gate-out-derived-staleness.sh,test-git-commit-scoped.sh,test-handoff-dispatch-identity.sh,test-handoff-reader-parity.sh,test-lint-deliberate-break-residue.sh,test-lint-json-channel-discipline.sh,test-offload-run-probe-lib.sh,test-orchestrate-context-growth.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-cycle-postflight.sh,test-orchestrate-recover-message-findings.sh,test-run-task-observers.sh,test-sapience-mcp-registration.sh,test-skill-base-lifecycle.sh,test-stall-reprompt-wiring.sh`
  reports no NEW failure. This set was not measured at plan time (a comment-only edit's blast
  radius is zero by construction), so if any member is already red at HEAD the implementer records
  that reading as the baseline before editing and phrases the verdict against it, per
  `plan-format.md`'s baseline-relative rule — never dismissing a red as pre-existing without
  having measured it. **Measured at implementation time**: all 21 suites passed (21 passed, 0
  failed, 0 expected, 0 NEW) at host load 8.78-10.80. Notably `test-orchestrate-cycle-plan.sh`,
  which TIMED OUT under this same host's heavier load during Phase 1's verification run, passed
  cleanly here — direct corroboration that the earlier timeout was host-load noise, not a defect.
- `shellcheck` over the edited script reports no new diagnostic. *(confirmed: identical SC-code
  tally against the starting commit)*

---

### Phase 3: Regenerate Both Cost Artifacts Under a Confirmed-Idle Host [COMPLETED WITH EXCLUSIONS]

**Goal**: `tests/suite-cost-hints.txt` and `gate-cost-model.csv` both carry `# ALL_VALID=true`
headers produced at the default 2.0 load threshold against the post-Phase-1 battery, with the
gate-coverage ratio re-derived rather than cited.

**Tasks**:

- [x] Confirm Phase 1 is committed and `agent-system/extensions/core/scripts/verify-deploy.sh`
      carries its edits (these are what the measurement describes). *(completed: Phase 1 closed
      and committed, `c17a5455f`)*
- [x] Gate the window: read `/proc/loadavg` three times at a stated spacing (task 586's
      three-window precedent) and require all three 1-minute samples at or below 2.0, then
      re-check after a settle. Do not proceed on a partial pass. Record each attempt's samples.
      *(completed: window QUALIFIED -- 1.63, 1.45, 1.39, post-settle 1.17, all <= 2.0. See
      `records/idle-window-log.md`.)*
- [x] Regenerate the suite hints first:
      `bash agent-system/extensions/core/scripts/measure-gate-costs.sh --regen-hints --skip-gate-measure`.
      Never pass `--load-threshold`, never set `MEASURE_GATE_COSTS_LOAD_THRESHOLD`. *(attempted;
      see deviation below -- blocked by a mechanism unrelated to load)*
- [x] Read `tests/suite-cost-hints.txt`'s own `# ALL_VALID=` header (never stderr) to judge the
      sample. A `false` header, or a `.contaminated-<timestamp>` sibling plus exit 2, means the
      window failed: discard and retry, never accept. *(deviation: altered -- the header read
      `ALL_VALID=true`, but the file itself had been silently gutted to 0 data rows; this was
      caught by `git diff --stat`, not by the header, and reverted before commit. See
      `records/idle-window-log.md` for the full root-cause account.)*
- [ ] Regenerate the gate cost model: `bash agent-system/extensions/core/scripts/measure-gate-costs.sh`
      (no `--skip-gate-measure`, which would write a cost artifact without the gate measure and is
      explicitly forbidden). Judge by that file's own `# ALL_VALID=` header. *(deviation: skipped
      -- not attempted, since the identical blocking mechanism found on the hints regeneration
      above would recur here too, and attempting it would only risk a second silent-corruption
      write for no new information)*
- [ ] Re-derive, from the freshly written files, each of the figures this task owes: the new hints
      total in ms; the new `test-gate-cache-equivalence.sh` row (the 543.0 s hint predates that
      suite's own completed SHRINK, so this is a re-time of a changed suite, not a re-time of the
      same one); and how many of the 32 registered gates `gate-cost-model.csv` now covers.
      *(deviation: skipped -- no freshly written files exist to derive these from; see Reasoned
      Exclusions below)*
- [ ] Compute the realized saving against the re-derived 1,413,403 ms starting baseline, not the
      carried 1,406,493 ms figure. Carry these numbers forward for Phase 4. *(deviation: skipped,
      same reason)*
- [x] CONTINGENCY, if no qualifying window is reached within the stated retry bound: write
      `specs/898_load_aware_gate_verdicts/records/idle-window-log.md` recording every attempt's
      three-window samples, timestamps, and the concurrent load sources observed, and close this
      phase `[COMPLETED WITH EXCLUSIONS]` with the unregenerated artifact(s) named as a Reasoned
      Exclusion. Never raise the threshold, never hand-edit an artifact, and never interfere with
      another session's processes to manufacture the window. *(completed, with the blocker
      correctly identified as the batch-gate-pending marker rather than a failed idle-load
      window -- the idle-load window itself qualified; see `records/idle-window-log.md` for the
      full account and the "Never raised/hand-edited/interfered-with" confirmations)*

#### Reasoned Exclusions

| Item | Reason | Evidence |
|---|---|---|
| `tests/suite-cost-hints.txt` regeneration | The idle-load window qualified (1.63/1.45/1.39, post-settle 1.17, all <= 2.0), but `measure-gate-costs.sh --regen-hints`'s internal unfiltered `run-all.sh` invocation was DEFERRED (exit 3) by `run-all.sh`'s own Batch-Gate Entry Guard, since this `/orchestrate` invocation is a live multi-task batch and `measure-gate-costs.sh` has no knowledge of that guard or its override flag. The resulting "0 suites measured" was silently reported `ALL_VALID=true`, overwriting the real 161-row data; caught and reverted before commit. The marker clears only at this batch's own end-of-cycle discharge (`orchestrate-batch-gate.sh`), after every task in the batch (including this one) has returned -- structurally unreachable from within this dispatch. | `records/idle-window-log.md`; `specs/.orchestration/batch-gate-pending-sess_1798101957_a7178a.json` (fresh, task_numbers includes 898); `git diff --stat` showing the corrupted write (163 deletions/10 insertions) before revert |
| `gate-cost-model.csv` regeneration | Not attempted: the identical batch-gate-pending blocker found above applies equally to this invocation (also an unfiltered `run-all.sh`/gate-measure pass), and a second attempt would only risk a second silent-corruption write for no new information. | `records/idle-window-log.md` |
| Re-derived hints total, re-timed `test-gate-cache-equivalence.sh`, gate-coverage ratio, realized saving | No freshly regenerated artifact exists to derive these from this dispatch. | `records/idle-window-log.md` |

Admission against `context/standards/status-markers.md`'s `[COMPLETED WITH EXCLUSIONS]` five-condition test: the exclusion is narrowly scoped to Phase 3's own regeneration deliverable (Phases 1 and 2 are fully, independently complete and verified); it is not achievable within this dispatch by any reasonable effort (the blocking marker clears only after this dispatch itself returns); no result was fabricated (the corrupted write was caught and reverted, never committed); the record is evidenced (`idle-window-log.md`, the marker file, the git diff); and the exclusion does not block Phase 4, which has its own explicit contingency task for exactly this outcome ("If Phase 3 reached its terminal arm, state that explicitly instead").

**Timing**: 3 hours (including the bounded idle-window wait)

**Depends on**: 1

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: `--runs` defaults to 2 (minimum 2, refused below), so each artifact is two
full passes: the gate measure covers 32 gates (gate 8 alone measured 662 s in the existing CSV)
and the hints pass runs the full suite battery twice, so the combined measurement is plausibly
multi-hour and must hold load at or below 2.0 throughout. That duration is an estimate from the
existing artifacts' own figures, not a measurement — the implementer confirms it from the actual
run. The contingency file
`specs/898_load_aware_gate_verdicts/records/idle-window-log.md` materializes only if the window
is never reached, and is declared below for that reason. Deliberately EXCLUDED: any
`--load-threshold` flag, any `MEASURE_GATE_COSTS_LOAD_THRESHOLD` export, and any
`--skip-gate-measure` invocation that is not paired with `--regen-hints`; no task in this phase
requires one.

**Tier Justification**: The regenerated files are mechanically written data artifacts with no
callable surface, consumed only by `run-all.sh`'s scheduler and `--max-cost`, and are covered by
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-measure-gate-costs.sh,test-run-all-parallel.sh,test-run-all-selection.sh,test-script-inventory.sh,test-solver-offload-replay-gate.sh,test-verify-deploy-context-budget.sh,test-verify-deploy-gate-selection.sh,test-verify-touched.sh`
— the real suites `suite_selection_select` returned for this phase's whole declared path set in
one call.

**Files to modify**:

- `agent-system/extensions/core/scripts/tests/suite-cost-hints.txt` - regenerated wholesale by
  `measure-gate-costs.sh --regen-hints --skip-gate-measure`; never hand-edited
- `agent-system/extensions/core/scripts/gate-cost-model.csv` - regenerated wholesale by
  `measure-gate-costs.sh`; never hand-edited
- `specs/898_load_aware_gate_verdicts/records/idle-window-log.md` - contingency only; created
  solely on the terminal arm above, recording every idle-window attempt

**Verification**:

- Each regenerated artifact's own `# ALL_VALID=` header reads `true`, read from the written file
  rather than from stderr, with a `# Generated:` line showing `load_threshold=2.0`. **Not met**:
  see the Reasoned Exclusions table above -- neither artifact was regenerated this dispatch.
- No `.contaminated-<timestamp>` sibling was left behind by either invocation (its presence plus
  exit 2 is the overwrite guard refusing a contaminated replacement, and means the run is to be
  retried, not accepted). **Confirmed**: no `.contaminated-*` sibling exists for either artifact;
  the one corrupted write that did occur was caught via `git diff --stat` (not the overwrite
  guard, which never fired since nothing exceeded the load threshold) and reverted before
  commit.
- The gate-coverage ratio is re-derived from the written CSV against
  `grep -c '^[0-9]' gate-registry.data`, and stated as the measured pair. **Not met**: no
  written CSV from this dispatch to derive it from.
- The eight-suite set named under Tier Justification passes, baseline-relative on
  `test-run-all-selection.sh` exactly as Phase 1 records (45 passed / 4 failed, same four case
  names) since that suite is in this set too. **Confirmed**: 6 passed, 2 failed (0 expected, 2
  NEW) at host load 1.12-1.98. The two failures are exactly `test-run-all-selection.sh` (45/4,
  same four case names -- matches baseline) and `test-verify-deploy-context-budget.sh` (expected
  deployed-vs-source drift, per Phase 1's own already-recorded account) -- no other suite in this
  set is newly NEW.
- **True read before redeploy, declared explicitly**: every `measure-gate-costs.sh` invocation in
  this phase names the source-store path, which resolves `_MGC_SCRIPT_DIR` to
  `agent-system/extensions/core/scripts` and therefore invokes the source store's own edited
  `verify-deploy.sh` and `tests/run-all.sh` and writes the source-store artifacts. The deployed
  `.claude/scripts/measure-gate-costs.sh` mirror is never invoked; it would measure the
  pre-Phase-1 scripts and write the deployed mirror's artifacts.

---

### Phase 4: Record the Realized State in the Standing Decision Record [COMPLETED]

**Goal**: `specs/decisions/suite-cost-delete-keep-verdict.md` carries a realized-state paragraph
stating the actual measured figures, the actual gate-coverage ratio, and the actual realized
saving, closing the "Owed follow-up" its own Realized Savings and Residual State section names.

**Tasks**:

- [x] Re-read `specs/decisions/suite-cost-delete-keep-verdict.md` and locate its
      `## Realized Savings and Residual State` section and the "Owed follow-up, named explicitly
      rather than left silent" bullet. *(completed)*
- [x] Append a dated realized-state paragraph in the same amendment shape the record already uses
      for the task-900 amendment, stating: the date and load conditions of the regeneration run;
      both artifacts' actual `# ALL_VALID=` values and generation thresholds; the re-derived hints
      total and the saving realized against the 1,413,403 ms starting baseline measured at this
      plan's starting commit; the re-timed `test-gate-cache-equivalence.sh` figure with the
      explicit note that the 543.0 s hint it replaces predates that suite's own completed SHRINK;
      and whether `gate-cost-model.csv` still covers one gate, stated as the measured
      coverage-of-32 pair rather than the carried "about 26". *(completed, with one deviation:
      no realized SAVING or re-timed `test-gate-cache-equivalence.sh` figure exists to state,
      since Phase 3 closed with both artifacts unregenerated -- the paragraph states this
      explicitly as the terminal-arm outcome rather than inventing a figure)*
- [x] Correct, in the same paragraph, the three carried figures this plan re-derived: the
      1,406,493 ms total (actual 1,413,403 ms over 161 rows), the "about 26" gate count (actual
      32 registered gates), and the hints file's missing `# ALL_VALID=` header at the starting
      commit. *(completed)*
- [x] State the per-gate shapes this task chose, with a pointer to the two files that carry them,
      so the record's reader can find the gate-verdict policy from the cost record. *(completed)*
- [x] If Phase 3 reached its terminal arm, state that explicitly instead: which artifact was not
      regenerated, the recorded idle-window attempts, and that the threshold was not raised.
      *(completed: both artifacts named, the idle-window log cross-referenced, and the
      threshold-never-raised confirmation stated)*

**Timing**: 0.7 hours

**Depends on**: 2, 3

**Verification Tier**: full

**Commit Mode**: per-substep

**Files to modify**:

- `specs/decisions/suite-cost-delete-keep-verdict.md` - appended realized-state paragraph; the
  record's existing sections are not rewritten

**Verification**:

- Correction target confirmed present: the record was read in full at plan time and its
  `## Realized Savings and Residual State` section and "Owed follow-up" bullet both exist. If the
  section is absent at implementation time, append the paragraph as a new dated section at the end
  of the record rather than inventing a host for it, and say so. **Confirmed**: both existed,
  unchanged, and the new paragraph was appended immediately after the existing "Owed follow-up"
  bullet.
- Diff read-through confirms the appended paragraph states only measured figures, with every
  carried figure either re-derived or named as carried. No bare count is cited without the command
  that re-derives it. **Confirmed** via `git diff --stat` (51 insertions, 0 deletions -- purely
  additive) and a full read-through of the diff.
- No figure is copied from this plan's own Premise Re-Validation table without the Phase 3 run
  having confirmed it. **Confirmed**: the three corrected figures (1,413,403 ms/161 rows, 1-of-32
  gate coverage, the missing `ALL_VALID` header) were all independently re-confirmed as still
  true at this phase's own implementation time, not merely copied from the plan-time table.
  Phase 3's own exclusion (neither artifact regenerated) is stated explicitly rather than implied.
- **In-dispatch obligation under `/orchestrate`**: the scoped touched-path check for this phase's
  single `specs/**` path, which `suite_selection_select` maps to no suite — per `plan-format.md`'s
  sub-case (a), a `specs/**` file that is not a report/plan/summary artifact takes the `prose`
  row's diff read-through, not `--only-gate 3,4` (`specs/**` is the task-reference lint's own
  exempt tree and doc-lint has no bearing on it) — **plus** explicit deferral of the complete gate
  set to the orchestration close at the once-per-invocation batch gate stage. This phase runs no
  independent full-battery invocation. **Discharged**: `bash .claude/scripts/verify-touched.sh
  --task-dir "<task_dir>" specs/decisions/suite-cost-delete-keep-verdict.md` ran the NO
  APPLICABLE NARROWING FORM path exactly as this dispatch's own directive anticipates -- zero
  real coverage (no resolved suite, no NO-SUITE-BY-CLASS lint, no project gate for this one
  `specs/**` path), refused with a `FINDING`-prefixed verdict and exit 3 (the expected signal for
  this condition, not a suite failure), and recorded the path as OWED in this task's own
  `records/full-sweep-owed.jsonl`. The prose row's diff read-through above is this phase's real
  discharge; the touched path is deferred to the once-per-batch close, never forgiven.

## Testing & Validation

- [ ] `test-gate-contention-tagging.sh` passes with new cases proving the indeterminate verdict
      fires under seeded high load, does not fire under seeded low load, and never increments
      `FAILURES` when it fires.
- [ ] `test-gate8-suite-selection.sh` passes with a new case proving `RUN_ALL_SUITE_TIMEOUT_S` is
      scaled under seeded high load, left at 600 s under low load, and overridable by a caller.
- [ ] The 41-suite dependent set for Phase 1 shows no NEW failure beyond the recorded
      `test-run-all-selection.sh` baseline (45 passed / 4 failed; `case1`, `case1b`, `case3`,
      `case-fixture-b`).
- [ ] `test-orchestrate-cycle-postflight.sh` passes after the comment-only edit.
- [ ] Both cost artifacts carry `# ALL_VALID=true` at `load_threshold=2.0`, judged from each
      file's own header.
- [ ] `shellcheck` reports no new diagnostic on either edited script.
- [ ] The decision record's appended paragraph states the realized saving against the re-derived
      baseline, and the gate-coverage ratio as a measured pair.
- [ ] Deliberately NOT asserted: a clean pass on the deployed-vs-source content-hash parity gate.
      This plan declares no redeploy phase, so drift between the edited source store and the
      `.claude/**` mirror is the expected post-condition.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/verify-deploy.sh` — indeterminate verdict path, scaled
  inner per-suite bound, `INDETERMINATE` tally, rewritten policy header
- `agent-system/extensions/core/scripts/tests/test-gate-contention-tagging.sh` — new load-injected
  regression cases
- `agent-system/extensions/core/scripts/tests/test-gate8-suite-selection.sh` — new
  inner-bound-scaling case
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` — one cross-reference
  comment
- `agent-system/extensions/core/scripts/tests/suite-cost-hints.txt` — regenerated at threshold 2.0
- `agent-system/extensions/core/scripts/gate-cost-model.csv` — regenerated at threshold 2.0
- `specs/decisions/suite-cost-delete-keep-verdict.md` — appended realized-state paragraph
- `specs/898_load_aware_gate_verdicts/records/idle-window-log.md` — contingency only, written if
  Phase 3 reaches its terminal arm

## Rollback/Contingency

Each phase commits independently per sub-step, so reverting is per-phase rather than wholesale.

- **Phase 1 or 2 regression**: fix forward in the same file. The edits are additive branches
  guarded by an existing load predicate, so disabling the new behavior is a one-line revert of the
  branch condition rather than a tree-level rollback.
- **Phase 3 contamination**: no rollback needed. `mgc_write_with_overwrite_guard` already refuses
  to let a contaminated run replace a clean artifact, diverting it to a
  `.contaminated-<timestamp>` sibling and exiting 2; the previous artifact stays in place. Delete
  the sibling and retry under a fresh window.
- **Phase 4**: the appended paragraph is additive to an existing record; removing it restores the
  prior state with an ordinary edit.
- **If a genuine working-tree rollback is ever needed**: take the snapshot first per
  `context/contracts/recovery.md`'s rollback rung, using its documented invocation shape including
  the out-of-scope override flag. For an ordinary defensive checkpoint before risky work, use
  `git-snapshot.sh --no-revert`, which is durable without reverting the working tree — never the
  bare reverting default as a precaution.
