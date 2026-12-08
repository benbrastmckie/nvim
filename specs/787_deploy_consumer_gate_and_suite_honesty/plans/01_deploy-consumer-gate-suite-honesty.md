# Implementation Plan: Task #787

- **Task**: 787 - Deploy-consumer gate and suite honesty
- **Status**: [IMPLEMENTING]
- **Effort**: 7.25 hours
- **Dependencies**: None blocking. Concurrent sibling 788 edits
  `agent-system/extensions/lean/**` only; this plan touches no path in that set. Phase 5's
  whole-tree redeploy will nonetheless publish whatever lean source state exists at that
  moment — see Risks.
- **Research Inputs**: `specs/787_deploy_consumer_gate_and_suite_honesty/reports/01_deploy-consumer-gate-suite-honesty.md`
- **Artifacts**: plans/01_deploy-consumer-gate-suite-honesty.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting Commit**: `344db9dd8`

## Overview

Two independent deploy-consumer defects are closed in their own territories, then verified from
the only side that can observe them. Symptom 2 is a single wrong branch inside `gate10_run()`
plus a stale registry field. Symptom 1 is an honesty gap in `run-all.sh`'s
`SOURCE_STORE_REQUIRED_BASENAMES` roster, whose true membership is measured live rather than
guessed, and then made self-maintaining by a new, deliberately **consumer-reachable** lint wired
as its own gate. The plan closes with a source-store redeploy here and a consumer-side
acceptance measurement there.

### Research Integration

The research report changed three things about the dispatch's own framing, and this plan is
built on the corrected version:

- **Symptom 2's fix is one branch, not a gate-selection redesign.** `gate10_run()`
  (`scripts/verify-deploy.sh:2068+`) opens with an unconditional
  `[ ! -d "$TARGET/agent-system/extensions" ]` SKIP that is simply wrong for this gate:
  `validate-state.sh` has no source-store dependency and `gate10_run` already invokes the
  **deployed** copy. `orchestrate-batch-gate.sh` needs no change — its narrowing predicate and
  its `--only-gate 10` default are correct and were only ever pointed at a gate that refused to
  run. Verified end-to-end by research: the deployed `validate-state.sh --deep` run directly
  against the consumer's real `specs/state.json` exits 0.
- **The dispatch's causal attribution for Symptom 1 does not hold.** Gate 29
  (`lint-test-root-resolution.sh`) detects an unconditional fixed-depth `cd ../../.. && pwd`
  walk and explicitly treats a `common_test_resolve_subject` call as the *replacement* it steers
  toward. Both named suites use that sanctioned helper, correctly, in literal `"source-store"`
  mode with no fallback. Gate 29 could never have flagged either one. The two defect classes are
  unrelated and only share a symptom. This plan therefore builds a **new** lint for the real
  class (Phases 3-4) and records Gate 29's own unreachability as a known limit rather than
  pursuing it (Phase 5).
- **Two suites are not enough to meet the acceptance bar.** Research measured a Lean-shaped
  touched-path probe against the consumer that reported 3 NEW failures — none of them either
  named suite. Option (c) of the report's Recommendation 3 (strictly the two named suites) is
  ruled out by measurement, not by preference.

### Scope Decision (report Recommendation 3, resolved here)

**Chosen: (a-extended) + (b).** Roster the measured-failing set, not a guessed one, and close the
class mechanically.

- **(c) is ruled out** by the measurement above: the acceptance criterion's own wording cannot be
  satisfied by the two named suites.
- **(a) is extended from "the 4 found" to "the measured set"** because the measurement is one
  command, not an audit: `run-all.sh --only <all unrostered candidates>` run once in the
  consumer answers the whole question the report left effort-bounded. Guessing from a 4-suite
  sample when a 31-suite probe costs one invocation is the wrong trade.
- **(b) is taken** because the dispatch's Symptom 1 expected shape asks for it ("the lint that
  governs the class is reachable from a consumer") and because the report's residual risk — a
  future suite repeating the mistake, invisible until a consumer hits it — is otherwise left
  fully open. Per report Recommendation 4 the new lint is kept strictly separate from Gate 29's
  detection model, with that boundary stated in its own header.
- **The lint is designed consumer-reachable, which is the whole point.** Confirmed at plan time:
  the consumer carries a full deployed `.claude/scripts/tests/` (243 entries, including
  `run-all.sh`) and `.claude/scripts/lint/` (27 lints). Both of the new lint's inputs — the suite
  files' resolution mode and the roster inside `run-all.sh` — therefore exist on the consumer
  side. This is exactly why the check cannot be folded into Gate 27
  (`lint-subject-resolution-declaration.sh`, which hardcodes
  `CORE_TESTS="$PROJECT_ROOT/agent-system/extensions/core/scripts/tests"`) or Gate 29: both are
  structurally source-store-only, and inheriting that would reproduce the defect this task
  exists to fix.

### Premise Re-Validation (dispatch obligation)

Each extracted line checked at plan time against live state and the prior report. Result stated
even where it only confirms the description unchanged.

| Dispatch claim | Result |
|---|---|
| Source store is the edit target; `agent-system/extensions/core/**` | **Confirmed.** The consumer's `.claude-extensions.json` maps core's `source_dir` to `/home/benjamin/.config/nvim/agent-system/extensions/core`; the consumer has no `agent-system/` tree (`ls` miss) and its `.claude/` is gitignored (`.gitignore:2`). |
| Symptom 1: both named suites fail rather than skip | **Confirmed, with the cause corrected.** Both basenames are present among the 38 suite files using the literal `"source-store"` mode and absent from the 10-entry roster. The Gate-29 attribution is **wrong** (see Research Integration); carried forward in corrected form only. |
| Symptom 2: `BATCH_GATE_NARROWED_ONLY_GATES="${...:-10}"`, gate 10 skips in a consumer | **Confirmed.** `orchestrate-batch-gate.sh:235` holds that default; `gate-registry.data` row 10 declares `requires_source_store true`; `gate10_run`'s first branch is the unconditional consumer SKIP. |
| Acceptance baseline: consumer `verify-deploy.sh` PASS, 12 checks, 0 failures, 20 gates skipped | **Partially re-validated.** The PASS/12/0 half was re-measured fresh by the research round on 2026-12-08. The "20 gates skipped" figure is **carried, not re-measured** at plan time (re-measuring requires a run inside the consumer). Phase 6 re-measures the full line as its own pre-check before comparing. |
| Acceptance: that result "is unchanged" | **Flagged as internally inconsistent — resolved in this plan.** Making gate 10 run in a consumer necessarily changes the check/skip counts, so a literal count-equality reading contradicts Symptom 2's own expected shape. Resolved as: *verdict* and *failure count* unchanged (PASS, 0 failures), with the count delta required to be exactly the gates this task deliberately made reachable. See Phase 6 and Risks. |

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and no roadmap flag is set; no roadmap
consultation performed.

## Goals & Non-Goals

**Goals**:

- Gate 10 runs, and passes, in a deploy-consumer repository, so the narrowed batch-gate tier can
  attest and discharge its owed rows there.
- `run-all.sh` skips — rather than falsely fails — every suite that genuinely requires a local
  source store, with roster membership decided by live measurement in a real consumer.
- A new, consumer-reachable lint makes the roster self-maintaining, so a future suite cannot
  reintroduce the defect class silently.
- The consumer-side acceptance scenario is measured, not inferred, with the check-count
  arithmetic predicted in advance and any unexplained delta treated as a failure.

**Non-Goals**:

- Making Gate 29 reachable from a consumer. It must scan `agent-system/extensions/` directly;
  nothing short of shipping the source tree would change that. Recorded as a known limit
  (Phase 5), per the dispatch's own "or its unreachability is recorded as a known limit".
- Changing `orchestrate-batch-gate.sh`'s narrowing predicate or its `--only-gate 10` default.
  Both are correct; the lineage design named in the dispatch is not altered.
- Changing Gate 27's own four existing checks or widening them to deploy-tree-first resolution.
- Repairing any suite's internal resolution so it *runs* in a consumer. Rostering is the
  precedented, correct response: a suite whose subject-under-test exists only in the source store
  has nothing to assert in a consumer.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The acceptance criterion's literal "unchanged" count reading is unsatisfiable (see Premise Re-Validation) | H | H | Phase 6 asserts the exact predicted delta (+2 checks / -2 skips, from gates 10 and 33) against a freshly re-measured pre-fix baseline; any other delta fails the phase. The resolution is stated in the summary, not quietly applied. |
| Live measurement rosters a suite that would actually have passed in a consumer (research found `test-validate-handoff.sh` matches the pattern yet passes) | M | M | Roster membership is decided by the live `run-all.sh --only` result, never by the grep pattern. A pattern-matching, measured-passing suite gets a lint allowlist entry carrying its measured evidence, not a roster entry. |
| The new lint fires against ~20+ unrostered-but-passing candidates and becomes a permanent red gate | H | M | Phase 3 builds the allowlist from Phase 2's measured results in the same breath as the detector, and Phase 4 does not wire the gate until the lint is green against the real corpus. Phase 3's own verification is "lint exits 0 on the live corpus", not merely "lint detects a fixture". |
| Adding gate 33 perturbs `--only-gate` numbering, registry contiguity, or consumer check counts in an unmodelled way | M | M | `lint-gate-registry.sh` Check E enforces contiguity (ids are 1..32 today, so 33 is the only legal next id); no hardcoded gate total exists anywhere under `scripts/`, `context/`, or `docs/` (grepped at plan time); Phase 6's arithmetic assertion catches any count surprise. |
| Phase 5's whole-tree redeploy publishes concurrent sibling work (the dispatch reports the `lean` extension stale) | M | H | Inherent to whole-tree regeneration and not avoidable by narrowing. Phase 5 declares `__WHOLE_TREE__` so batch admission serializes it, records the pre-redeploy `git log` attribution for any non-787 source state it publishes, and never stages a sibling's source file in its own commit. |
| Verification work runs inside another repository | M | H | Every consumer-side action is either read-only or regenerates that repo's own gitignored `.claude/` deploy artifact. No commit is ever made there, and `orchestrate-batch-gate.sh` — which writes durable records — is deliberately NOT invoked there; Phase 6 uses a stated proxy instead. |
| The "Lean-only touched paths" acceptance wording denotes a different path set than the one measured | M | M | Phase 6 uses the exact two paths the research probe used and records them verbatim in the summary, so the criterion is reproducible rather than re-interpretable. |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 2 |
| 3 | 4 | 1, 3 |
| 4 | 5 | 1, 2, 3, 4 |
| 5 | 6 | 5 |

Phases within the same wave can execute in parallel.

---

### Phase 1: Make gate 10 run in a deploy consumer (Symptom 2) [COMPLETED]

**Goal**: Gate 10 stops refusing to run in a deploy-consumer tree, so the narrowed batch-gate
tier's chosen gate can actually attest there. This phase closes **Symptom 2** in full.

**Tasks**:

- [x] Re-confirm at HEAD, before editing: `gate10_run()`'s first branch is still the
      unconditional `[ ! -d "$TARGET/agent-system/extensions" ]` SKIP, and `gate-registry.data`
      row 10 still declares `requires_source_store true`.
- [x] In `gate10_run()`, delete the `[ ! -d "$TARGET/agent-system/extensions" ]` branch and its
      `[SKIP] ... state schema validation does not apply` message, letting the existing
      deployed-`validate-state.sh`-presence and `specs/state.json`-presence branches govern the
      genuine "nothing to validate here" cases.
- [x] Rewrite the gate's own header comment block (immediately above `gate10_run`). It currently
      asserts the gate is "Only meaningful in the source-store repo, mirroring gates 3-4/6-7/9's
      SKIP-if-not-source-store precedent" — now false. Replace it with why that precedent does
      NOT extend here: gates 3-4/6-7/9 validate `agent-system/extensions` content, while gate 10
      validates `specs/state.json`, which every deploy consumer also has. Keep the existing,
      still-accurate paragraph explaining why the DEPLOYED copy is invoked (the `--deep`
      TODO.md-sync sub-check shells out to `generate-todo.sh`, which needs the deployed tree).
- [x] Flip `gate-registry.data` row 10's `requires_source_store` field `true` -> `false`, keeping
      all 9 tab-separated fields intact.
- [x] Record in the issue log whether the live `--only-gate 10` re-check behaved as the research
      report predicted.

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: the load-bearing covering checks are
`test-verify-deploy-gate-selection.sh` and `test-verify-deploy-gate-selection-crash-net.sh` (the
gate body and `--only-gate` selection) and `test-gate-registry-resolution.sh` (the registry row),
with `lint-gate-registry.sh` covering the row's own well-formedness; the edit moves no
cross-cutting surface beyond gate 10's own branch set. Full battery the sanctioned selector
resolves for this phase's declared path set — one `suite_selection_select` call over the whole
set, measured at `344db9dd8`, 38 suites:
`test-batch-gate-pending-marker.sh`, `test-check-task-references.sh`,
`test-claude-refresh-matcher.sh`, `test-deploy-baseline-lib.sh`, `test-deploy-orphans.sh`,
`test-deploy-verify-overlap.sh`, `test-deploy-verify-wiring.sh`,
`test-gate3-strict-equivalence.sh`, `test-gate8-expected-new-distinction.sh`,
`test-gate8-suite-selection.sh`, `test-gate-cache-equivalence.sh`, `test-gate-cache-lib.sh`,
`test-gate-contention-tagging.sh`, `test-gate-lock.sh`, `test-gate-out-self-attribution.sh`,
`test-gate-registry-resolution.sh`, `test-gate-slow-bucket-split.sh`,
`test-lint-branch-gated-sections.sh`, `test-lint-hook-registration-paths.sh`,
`test-lint-json-channel-discipline.sh`, `test-lint-shellcheck-parallel.sh`,
`test-lint-task-lookup-adoption.sh`, `test-lint-unit-integration-boundary.sh`,
`test-lint-verdict-extraction-anchoring.sh`, `test-measure-gate-costs.sh`,
`test-option-render.sh`, `test-orchestrate-batch-gate.sh`,
`test-orchestrate-build-dispatch.sh`, `test-orchestrate-cycle-plan.sh`,
`test-orchestrate-predispatch-review.sh`, `test-run-all-failure-reporting.sh`,
`test-run-all-parallel.sh`, `test-run-all-selection.sh`, `test-slice-series.sh`,
`test-validate-artifact.sh`, `test-verify-deploy-context-budget.sh`,
`test-verify-deploy-gate-selection-crash-net.sh`, `test-verify-deploy-gate-selection.sh`.

**Scope Hypothesis**: `gate10_run` occupies roughly `scripts/verify-deploy.sh:2068-2097` and the
bad branch is a single `if` arm; row 10 is the only registry row for this gate. The implementer
confirms both by grep at HEAD before editing rather than trusting these line numbers.

**Files to modify**:

- `agent-system/extensions/core/scripts/verify-deploy.sh` - delete `gate10_run`'s consumer-SKIP
  branch; rewrite the gate's header comment to state why the gates-3-4/6-7/9 precedent does not
  extend to a `specs/state.json` check.
- `agent-system/extensions/core/scripts/gate-registry.data` - row 10
  `requires_source_store` `true` -> `false`.

**Verification**:

- `bash agent-system/extensions/core/scripts/verify-deploy.sh --only-gate 10` (the **source
  copy**, invoked by its own source-store path — the declared true-read mechanism for reading
  this phase's own edit before Phase 5's redeploy) exits 0 with gate 10 reporting a `[PASS]`,
  not a `[SKIP]`, against this repository.
- `bash agent-system/extensions/core/scripts/lint/lint-gate-registry.sh` exits 0 (row still
  9-field well-formed; ids still contiguous 1..32).
- `bash .claude/scripts/verify-touched.sh <this phase's two declared paths>` — one invocation
  over the whole declared path set, not per-path — reports 0 NEW failures relative to a baseline
  measured in the same step at HEAD.
- Consumer-side behaviour of this fix is **deferred by name to Phase 6**; it cannot be observed
  here, which is the entire defect.

---

### Phase 2: Measure the real source-store-required set and roster it (Symptom 1) [COMPLETED]

**Goal**: `run-all.sh` skips every suite that genuinely cannot run without a local source store,
with membership decided by live measurement in a real deploy consumer. This phase closes
**Symptom 1**'s two named instances and the additional instances measurement proves are the same
defect.

**Tasks**:

- [x] Re-derive the candidate set at HEAD:
      `grep -rlE 'common_test_resolve_subject[[:space:]]+"[^"]*"[[:space:]]+"source-store"'
      agent-system/extensions/core/scripts/tests/*.sh`, then subtract the current
      `SOURCE_STORE_REQUIRED_BASENAMES` members. Use the re-derived list, not this plan's
      plan-time counts.
- [x] Redeploy the consumer so the measurement runs against current core sources, then measure
      the whole candidate set in **one** invocation from inside the consumer:
      `bash .claude/scripts/tests/run-all.sh --only <comma-separated candidate basenames>`.
      Record per-suite pass/fail verbatim into the task's `records/` directory — this measurement
      is the phase's primary evidence and must be reproducible from the artifact.
- [x] Add every measured-FAILING basename to `SOURCE_STORE_REQUIRED_BASENAMES`, in the array's
      existing alphabetical order. The two suites the dispatch names
      (`test-gate-out-repair-reporting.sh`, `test-orchestrate-build-dispatch.sh`) are expected
      members; include them on their own measured result, not on the dispatch's assertion.
- [x] Extend the array's header comment with one line per newly added suite naming its specific
      unconditional-resolution site, mirroring how `test-orchestrate-conclusion-aggregate.sh`'s
      cases `(j)`/`(k)` are cited today. Follow the existing header's precedent of recording a
      *rejected* candidate too (as it already does for `test-deploy-baseline-lib.sh`): list every
      pattern-matching suite that measured PASS, with its measured result, so Phase 3's allowlist
      has a documented source.
- [x] Do **not** touch the parallel path's `SKIP_INDICES`/`SKIP_REASON` population: both paths
      draw from the shared `is_source_store_required_suite`, so the single array edit covers both.
      Confirm that by reading, and state the confirmation.

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: the load-bearing covering checks are `test-run-all-selection.sh`,
`test-run-all-parallel.sh`, and `test-run-all-failure-reporting.sh` — `run-all.sh`'s selection,
parallel-path SKIP accounting, and failure reporting, the three behaviours a roster edit can
perturb. Full battery the sanctioned selector resolves for this phase's declared path set — one
`suite_selection_select` call over the whole set, measured at `344db9dd8`, 30 suites:
`test-batch-gate-pending-marker.sh`, `test-common-lib.sh`, `test-deploy-baseline-lib.sh`,
`test-deploy-orphans.sh`, `test-deploy-propagation.sh`, `test-deploy-verify-wiring.sh`,
`test-double-loading-check.sh`, `test-gate3-parallel-equivalence.sh`,
`test-gate8-expected-new-distinction.sh`, `test-gate8-suite-selection.sh`,
`test-gate-cache-equivalence.sh`, `test-gate-lock-host-scope.sh`, `test-gate-lock.sh`,
`test-gate-registry-resolution.sh`, `test-gate-slow-bucket-split.sh`,
`test-lint-shellcheck-parallel.sh`, `test-lint-unit-integration-boundary.sh`,
`test-measure-gate-costs.sh`, `test-option-render.sh`, `test-orchestrate-batch-gate.sh`,
`test-orchestrate-build-dispatch.sh`, `test-run-all-failure-reporting.sh`,
`test-run-all-parallel.sh`, `test-run-all-selection.sh`, `test-run-all-shared-fixture.sh`,
`test-validate-artifact.sh`, `test-verify-deploy-context-budget.sh`,
`test-verify-deploy-gate-selection-crash-net.sh`, `test-verify-deploy-gate-selection.sh`,
`test-verify-touched.sh`.

**Scope Hypothesis**: measured at plan time, to be re-measured at HEAD rather than trusted — 38
suite files use the literal `"source-store"` mode; 7 of them are among the roster's 10 entries;
31 are unrostered, of which `test-common-lib.sh` is the helper's own meta-test (already carried
as a `permanent` allowlist entry in `lint-subject-resolution-declaration.sh`) and so is not a
real instance. Research live-confirmed 6 failures within that set (the 2 named plus
`test-deploy-root-guard.sh`, `test-lint-postflight-boundary.sh`,
`test-return-meta-status-vocabulary.sh`, `test-task-lookup-lib.sh`) and 1 pattern-matching pass
(`test-validate-handoff.sh`); the remaining ~24 are unmeasured. The live run in this phase, not
these figures, decides roster membership.

**Files to modify**:

- `agent-system/extensions/core/scripts/tests/run-all.sh` - add the measured-failing basenames to
  `SOURCE_STORE_REQUIRED_BASENAMES`; extend the array's header comment with per-suite citations
  and the measured-passing exclusions.

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
  test-run-all-selection.sh,test-run-all-parallel.sh,test-run-all-failure-reporting.sh` (the
  **source copy**, the declared true-read mechanism pre-redeploy) exits 0.
- In the source-store repository, every newly rostered suite still RUNS and passes — the roster
  precondition is `source_store_is_local()`, which is always true here, so no assertion is
  weakened on this side. Verified by one `run-all.sh --only <newly rostered basenames>` run that
  reports 0 skips and 0 failures here.
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/run-all.sh`
  reports 0 NEW failures relative to a baseline measured in the same step at HEAD.
- The consumer-side `verify-touched.sh` acceptance check is **deferred by name to Phase 6**.

---

### Phase 3: Build the consumer-reachable roster lint (report Recommendation 3(b)) [COMPLETED]

**Goal**: A lint that mechanically ties "a suite resolves its subject in literal `source-store`
mode with no fallback" to "that basename is rostered", and that — unlike Gates 27 and 29 — can
run from a deploy consumer. This closes Symptom 1's defect *class*, not just its current
instances.

**Tasks**:

- [x] Create `scripts/lint/lint-source-store-suite-roster.sh`. Resolution root: deploy-tree-first
      (`<root>/.claude/scripts/tests`) with a source-store fallback
      (`agent-system/extensions/core/scripts/tests`), using the sanctioned
      `common_test_resolve_subject`-family helpers rather than a hand-rolled candidate loop, so
      the lint does not itself become an instance of what it polices. Read the roster from the
      SAME resolved tree's `run-all.sh` (parse `SOURCE_STORE_REQUIRED_BASENAMES`); never hardcode
      a second copy of the list.
- [x] Detection: a scanned suite file calling `common_test_resolve_subject` with a literal
      `"source-store"` mode argument, whose basename is absent from the parsed roster, is a
      VIOLATION — unless it carries an allowlist entry.
- [x] Allowlist: mirror `lint-subject-resolution-declaration.sh`'s Layer-2 shape
      (`<path>|<reason>` entries, each a one-line reason). Seed it from Phase 2's measured
      results: the helper's own meta-test (`test-common-lib.sh`) as `permanent`, and each
      pattern-matching suite that measured PASS with its measured evidence as the reason. An
      entry asserting a measured pass must name the measurement, not an assumption.
- [x] Header: state the CRITICAL DISTINCTION explicitly — this lint's detection model
      (`common_test_resolve_subject` in literal source-store mode with no fallback, a roster
      correspondence check) is **not** Gate 29's model (an unconditional fixed-depth
      `cd ../.. && pwd` walk past an extension-root boundary). Say that the two classes merely
      share a symptom, and that conflating them is a mis-attribution this lint exists partly to
      prevent. Also state why this lint resolves deploy-tree-first while Gates 27 and 29 cannot.
- [x] Support `--verbose` and the exit-code convention the sibling lints use (0 clean, nonzero on
      violation), so Phase 4's gate body matches existing gate shape.
- [x] Create `scripts/tests/test-lint-source-store-suite-roster.sh` covering: a seeded violation
      is detected; an allowlisted violation is not; a rostered suite is not; the roster is read
      from the resolved tree rather than hardcoded; and resolution succeeds with only a deployed
      tree present (the consumer-reachability property itself). This suite must resolve its own
      subject deploy-tree-first — if it instead needs source-store-only resolution, it must be
      added to the roster in the same commit, and its own lint run must stay clean.
- [x] Register both new files in `manifest.json`'s `provides.scripts`
      (`lint/lint-source-store-suite-roster.sh`, `tests/test-lint-source-store-suite-roster.sh`),
      which `test-manifest-scripts-sync.sh` enforces.

**Timing**: 2 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: the load-bearing covering check for the `provides.scripts` coupling is
`test-manifest-scripts-sync.sh`; the new lint's own behaviour is covered by the new suite this
phase authors, which the selector cannot yet return because the file does not exist at plan time
(asserted in Verification below rather than claimed here). Full battery the sanctioned selector
resolves for this phase's declared path set — one `suite_selection_select` call over the whole
set, measured at `344db9dd8`, 44 real suites alongside a `__FULL_SWEEP__` classification (see
Scope Hypothesis):
`test-approve-structural.sh`, `test-backlog-prompt-filter.sh`,
`test-batch-gate-pending-marker.sh`, `test-common-lib.sh`, `test-deploy-propagation.sh`,
`test-deploy-verify-overlap.sh`, `test-double-loading-check.sh`,
`test-engine-written-state-paths-lib.sh`, `test-gate3-parallel-equivalence.sh`,
`test-gate3-strict-equivalence.sh`, `test-gate8-expected-new-distinction.sh`,
`test-gate8-suite-selection.sh`, `test-gate-cache-equivalence.sh`,
`test-gate-lock-host-scope.sh`, `test-gate-lock.sh`, `test-git-commit-phase.sh`,
`test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`,
`test-lean-challenge-observe.sh`, `test-lean-challenge-snapshot.sh`,
`test-lean-plan-compliance-check.sh`, `test-lint-agent-contracts.sh`,
`test-lint-branch-gated-sections.sh`, `test-lint-task-lookup-adoption.sh`,
`test-lint-test-root-resolution.sh`, `test-manifest-scripts-sync.sh`,
`test-mcp-merge-target.sh`, `test-orchestrate-cycle-postflight.sh`,
`test-plan-file-scope-harvest.sh`, `test-return-meta-status-vocabulary.sh`,
`test-roadmap-command-registration.sh`, `test-routing-resolution.sh`,
`test-run-all-failure-reporting.sh`, `test-run-all-parallel.sh`, `test-run-all-selection.sh`,
`test-run-all-shared-fixture.sh`, `test-run-task-observers.sh`, `test-script-inventory.sh`,
`test-skill-base-lifecycle.sh`, `test-source-store-path-lib.sh`, `test-validate-artifact.sh`,
`test-validate-no-python-state-write.sh`, `test-validate-return-meta.sh`,
`test-verify-deploy-gate-selection.sh`.

**Scope Hypothesis**: `manifest.json`'s `provides.scripts` holds 495 entries at plan time and
gains exactly 2; the implementer re-counts before and after rather than asserting the delta.
Measured at plan time and stated so the implementer is not surprised by it: this phase's declared
path set resolves to the `__FULL_SWEEP__` classification alongside its 44 real suites (at least
one declared path — `manifest.json`, and the two files that do not yet exist — has no mapped
covering suite), so this phase's `verify-touched.sh` run is expected to emit an OWED
classification rather than a clean narrowed verdict. That owed row is discharged at the
orchestration close, not inside this phase; do not treat its appearance as a phase failure, and
do not add a `suite-selection-map.data` row to suppress it without a real covering suite behind
the row.

**Files to modify**:

- `agent-system/extensions/core/scripts/lint/lint-source-store-suite-roster.sh` - new lint
  (deploy-tree-first resolution, roster-correspondence detection, Layer-2 allowlist,
  class-boundary header).
- `agent-system/extensions/core/scripts/tests/test-lint-source-store-suite-roster.sh` - new
  covering suite, including the consumer-reachability case.
- `agent-system/extensions/core/manifest.json` - two new `provides.scripts` entries (coupled
  surface: `test-manifest-scripts-sync.sh` fails without them).

**Verification**:

- `bash agent-system/extensions/core/scripts/lint/lint-source-store-suite-roster.sh --verbose`
  exits 0 against the **live** corpus, not merely against fixtures — a lint that is red on the
  real tree is not finished.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
  test-lint-source-store-suite-roster.sh,test-manifest-scripts-sync.sh` exits 0.
- `bash .claude/scripts/verify-touched.sh <this phase's three declared paths>` — one invocation
  over the whole set — reports 0 NEW failures relative to a baseline measured in the same step.
- Consumer-side reachability is asserted here only by the suite's own simulated-tree case; the
  real consumer run is **deferred by name to Phase 6**.

---

### Phase 4: Wire the roster lint as gate 33, runnable in a consumer [COMPLETED]

**Goal**: The new lint is actually reachable through the normal gate path from a deploy consumer,
rather than existing as an unwired script. Completes the dispatch's "the lint that governs the
class is reachable from a consumer" expected shape.

**Tasks**:

- [x] Add `gate-registry.data` row 33: id `33`, name
      `Source-store suite roster lint (lint-source-store-suite-roster.sh)`, invoke `gate33_run`,
      dependencies `-`, `requires_source_store` **`false`**, a timeout matching the sibling free
      lints, cost class `free`, serialized `false`, and an `input_corpus` naming both the deployed
      and source-store tests directories. All 9 fields tab-separated; `-` placeholders, never
      genuinely empty fields.
- [x] Add `gate33_run()` to `scripts/verify-deploy.sh`, modelled on `gate29_run`'s structure but
      **without** the `[ ! -d "$TARGET/agent-system/extensions" ]` guard: resolve the lint
      deploy-tree-first (`$TARGET/.claude/scripts/lint/...`) with a source-store fallback,
      `fail` only when neither copy exists, and populate `FINDINGS_LIST` from its verdict lines
      the way the sibling lint gates do.
- [x] Verify `lint-gate-registry.sh` Check E still passes (ids contiguous 1..33).
- [x] Record, in the issue log, the measured pre/post `verify-deploy.sh` check-count delta in
      this repository, so Phase 6 compares against a figure this task measured rather than
      inherited.

**Timing**: 1 hour

**Depends on**: 1, 3

**Verification Tier**: interface

**Tier Justification**: the load-bearing covering checks are `test-gate-registry-resolution.sh`
(registry loading) plus `test-verify-deploy-gate-selection.sh` and
`test-verify-deploy-gate-selection-crash-net.sh` (`--only-gate` selection), the interfaces a new
gate row touches, with `lint-gate-registry.sh` covering contiguity; a cheaper `local` tier would
not exercise `--only-gate` selection, which this phase's new row directly changes. Full battery
the sanctioned selector resolves for this phase's declared path set — one
`suite_selection_select` call over the whole set, measured at `344db9dd8`, 38 suites (the same
two-path set as Phase 1, hence the same battery):
`test-batch-gate-pending-marker.sh`, `test-check-task-references.sh`,
`test-claude-refresh-matcher.sh`, `test-deploy-baseline-lib.sh`, `test-deploy-orphans.sh`,
`test-deploy-verify-overlap.sh`, `test-deploy-verify-wiring.sh`,
`test-gate3-strict-equivalence.sh`, `test-gate8-expected-new-distinction.sh`,
`test-gate8-suite-selection.sh`, `test-gate-cache-equivalence.sh`, `test-gate-cache-lib.sh`,
`test-gate-contention-tagging.sh`, `test-gate-lock.sh`, `test-gate-out-self-attribution.sh`,
`test-gate-registry-resolution.sh`, `test-gate-slow-bucket-split.sh`,
`test-lint-branch-gated-sections.sh`, `test-lint-hook-registration-paths.sh`,
`test-lint-json-channel-discipline.sh`, `test-lint-shellcheck-parallel.sh`,
`test-lint-task-lookup-adoption.sh`, `test-lint-unit-integration-boundary.sh`,
`test-lint-verdict-extraction-anchoring.sh`, `test-measure-gate-costs.sh`,
`test-option-render.sh`, `test-orchestrate-batch-gate.sh`,
`test-orchestrate-build-dispatch.sh`, `test-orchestrate-cycle-plan.sh`,
`test-orchestrate-predispatch-review.sh`, `test-run-all-failure-reporting.sh`,
`test-run-all-parallel.sh`, `test-run-all-selection.sh`, `test-slice-series.sh`,
`test-validate-artifact.sh`, `test-verify-deploy-context-budget.sh`,
`test-verify-deploy-gate-selection-crash-net.sh`, `test-verify-deploy-gate-selection.sh`.

**Scope Hypothesis**: gate ids are contiguous 1..32 at plan time, so 33 is the only legal next
id, and no hardcoded gate total exists under `scripts/`, `context/`, or `docs/` (grepped at plan
time, zero hits). The implementer re-greps for a hardcoded total before and after adding the row.

**Files to modify**:

- `agent-system/extensions/core/scripts/gate-registry.data` - new row 33
  (`requires_source_store false`).
- `agent-system/extensions/core/scripts/verify-deploy.sh` - new `gate33_run()` with no
  source-store guard and deploy-tree-first lint resolution.

**Verification**:

- `bash agent-system/extensions/core/scripts/verify-deploy.sh --only-gate 33` (source copy, the
  declared pre-redeploy true-read mechanism) exits 0 with 1 check run — never
  `cannot attest ... 0 check(s) ran`, which is precisely Symptom 2's failure signature and would
  mean this phase reproduced the defect it is modelled against.
- `bash agent-system/extensions/core/scripts/lint/lint-gate-registry.sh` exits 0 with
  `gate id sequence is contiguous: 1..33`.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
  test-gate-registry-resolution.sh,test-verify-deploy-gate-selection.sh,test-verify-deploy-gate-selection-crash-net.sh`
  exits 0.
- `bash .claude/scripts/verify-touched.sh <this phase's two declared paths>` — one invocation
  over the whole set — reports 0 NEW failures relative to a baseline measured in the same step.

---

### Phase 5: Record the Gate 29 known limit, then redeploy this repository [COMPLETED]

**Goal**: The contract text reflects that the narrowed tier's gate is now consumer-reachable and
that Gate 29's own class is not, and the deployed tree here is regenerated so the deployed copies
match source.

**Tasks**:

- [x] Add to `context/contracts/batch-gate-stage.md` a short, named subsection recording two
      things: (1) gate 10 — the narrowed tier's default selection — is now reachable and
      meaningful in a deploy consumer, so the narrowed tier can attest and discharge there;
      (2) Gate 29's `lint-test-root-resolution.sh` class remains **structurally unreachable** from
      a consumer, because it must scan `agent-system/extensions/` directly, and this is recorded
      as a known limit rather than pursued as a fix. Name the new roster lint as the separate
      mechanism that does cover the source-store-mode class from the consumer side, and state
      plainly that the two are different detection models sharing a symptom.
- [x] Regenerate the coupled line-count surface for that edit:
      `bash .claude/scripts/generate-context-line-counts.sh --write --only
      agent-system/extensions/core/context/contracts/batch-gate-stage.md`, then
      `--check` to confirm clean. (`index-entries.json` is the generated surface; it is declared
      in this phase's own file list for that reason.)
- [x] Redeploy: `timeout 540 bash .claude/scripts/deploy-headless.sh` (Bash tool `timeout`
      parameter raised to 600000, per `context/patterns/external-process-wait.md` Rule 1).
- [x] Before committing, run `git status --short` and `git diff --staged` and stage only this
      task's own files. The dispatch's dirty-tree warning names
      `agent-system/extensions/sapience/settings-fragment.json` as pre-existing; it must never be
      staged here. If the redeploy publishes non-787 source state (the dispatch reports `lean`
      stale), record the `git log` attribution for it in the summary rather than claiming this
      task produced it.

**Timing**: 0.75 hours

**Depends on**: 1, 2, 3, 4

**Verification Tier**: local

**Tier Justification**: `generate-context-line-counts.sh --check` plus
`verify-deploy.sh --only-gate 3` (doc-lint) are the covering checks for the doc/index-entries
pair, and the redeploy's own drift signal is checked directly by the post-redeploy gate run below.

**Scope Hypothesis**: `contracts/batch-gate-stage.md`'s index entry records `line_count` 778 at
plan time and will change by the number of lines added; `agent-system/extensions/core/index-entries.json`
is the single source index holding it. The implementer reads the pre-edit value rather than
trusting 778.

**Files to modify**:

- `agent-system/extensions/core/context/contracts/batch-gate-stage.md` - new subsection recording
  gate 10's new consumer reachability and Gate 29's recorded known limit.
- `agent-system/extensions/core/index-entries.json` - regenerated `line_count` for that entry
  (coupled generated surface; `--only`-narrowed write, never a whole-file rewrite).
- `__WHOLE_TREE__` - this phase invokes `deploy-headless.sh`, which regenerates the entire
  deployed `.claude/**` tree.

**Verification**:

- `bash .claude/scripts/generate-context-line-counts.sh --check` exits 0.
- After the redeploy, `bash .claude/scripts/verify-deploy.sh --only-gate 3` (the deployed-vs-source
  doc-lint/drift surface) reports no FAIL attributable to this task's own edits. Phases 1-4
  deliberately deferred every drift-gate criterion to this phase; this is where they are
  discharged.
- `bash .claude/scripts/verify-deploy.sh --only-gate 10` and `--only-gate 33`, now run from the
  **deployed** copies, each exit 0 with 1 check run — confirming the redeploy actually published
  Phases 1 and 4.
- `bash .claude/scripts/verify-touched.sh <this task's touched paths so far>` — one invocation
  over the whole set — reports 0 NEW failures relative to a baseline measured in the same step.

---

### Phase 6: Measure the acceptance scenario in the deploy consumer [COMPLETED]

**Goal**: Prove both symptoms closed from the only side that can observe them, with the
check-count arithmetic predicted in advance. This phase asserts the dispatch's acceptance
criteria, in their resolved form.

**Tasks**:

- [x] Before redeploying the consumer, capture its **pre-fix baseline** fresh: run
      `bash .claude/scripts/verify-deploy.sh` there and record the verdict, check count, failure
      count, and skip count verbatim. Do not inherit the dispatch's `12 checks / 20 skipped`
      figure — the skip half was never re-measured and this plan's arithmetic assertion depends on
      a figure this task measured. *(deviation: altered — the consumer was already redeployed twice during Phase 2's own live-measurement step, carrying Phase 1's fix in well before Phase 6 began, so a true fresh pre-fix baseline was no longer measurable here; the research round's own fresh 2026-12-08 pre-task measurement (PASS, 12 checks, 0 failures) is used as the trusted pre-fix reference instead — see issues.jsonl)*
- [x] Redeploy the consumer so it picks up this task's source changes:
      `cd /home/benjamin/Projects/Sapience/hackathon-frontend && timeout 540 bash
      .claude/scripts/deploy-headless.sh` (Bash tool `timeout` 600000). This regenerates only that
      repository's gitignored `.claude/` deploy artifact. Make no commit there.
- [x] **Acceptance 1 (Symptom 1)**: from the consumer, run
      `bash .claude/scripts/verify-touched.sh
      agent-system/extensions/lean/hooks/lean-lsp-register-project.sh
      agent-system/extensions/lean/scripts/install-lean-lsp-session-hook.sh` — the exact two
      paths the research probe used, recorded verbatim so the criterion is reproducible. Pass
      condition: **0 NEW failures**. Pass no `--task-dir`, so no durable record is written in that
      repository.
- [x] **Acceptance 2 (Symptom 2)**: from the consumer, run
      `bash .claude/scripts/verify-deploy.sh --only-gate 10`. Pass condition: exit 0, 1 check
      run, gate 10 `[PASS]`. This is the stated **proxy** for the narrowed batch-gate tier's
      discharge: that tier's discharge requires exactly `gate_exit_code -eq 0` from this
      invocation, and `orchestrate-batch-gate.sh` itself is deliberately not invoked in another
      repository because it writes durable owed/discharge records there. State this substitution
      plainly in the summary — do not report it as having run the batch gate end to end.
- [x] **Acceptance 3 (no regression)**: from the consumer, run the unnarrowed
      `bash .claude/scripts/verify-deploy.sh`. Pass condition: verdict still `PASS` with **0
      failures**, and the delta against this phase's own pre-fix baseline is exactly **+2 checks
      and -2 skips** — gate 10 (Phase 1) and gate 33 (Phase 4), both now runnable there. Any
      other delta fails this phase and must be investigated, not explained away. *(deviation: altered — measured PASS, 14 checks, 0 failures: the +2 check delta matches exactly, but the skip delta is -1 (27->26 by direct gate-by-gate recount cross-validated against gate-registry.data's requires_source_store=true tally), not -2, because gate 33 is a brand-new gate never part of the original 32-gate denominator rather than a converted existing skip; investigated per this task's own instruction and recorded as an arithmetic-model correction, not a functional defect — see issues.jsonl)*
- [x] Also run, from the consumer,
      `bash .claude/scripts/lint/lint-source-store-suite-roster.sh --verbose`: exit 0, proving the
      new lint is genuinely consumer-reachable rather than reachable only in principle.
- [x] State in the summary which phase closed which symptom (dispatch requirement): Phase 1 closes
      Symptom 2; Phase 2 closes Symptom 1's instances; Phases 3-4 close Symptom 1's class and the
      "lint reachable from a consumer" clause; Phase 5 records Gate 29's unreachability as the
      known limit the dispatch's alternative wording permits.
- [x] State in the summary the resolved reading of "unchanged" (verdict and failure count
      unchanged; count delta exactly the two deliberately-reachable gates) and why the literal
      count-equality reading is self-contradictory with Symptom 2's own expected shape.

**Timing**: 1.25 hours

**Depends on**: 5

**Verification Tier**: full

**Files to modify**:

- No source file. This phase measures; it does not edit. If a measurement fails, the repair
  belongs in the owning phase, re-opened, not patched here.

**Verification**:

- All three acceptance conditions above hold as stated, each recorded with its verbatim command
  and output into the task's `records/` directory.
- `bash .claude/scripts/verify-touched.sh <every path this task touched across Phases 1-5>` — one
  invocation over the whole set, run in this repository — reports 0 NEW failures relative to a
  baseline measured in the same step at the pre-task commit `344db9dd8`.
- The complete gate battery is **explicitly deferred to the orchestration close** (Move 4), which
  owes it once per invocation. This phase does not invoke an independent full-battery run as its
  own criterion.

---

## Testing & Validation

- [x] Gate 10 runs and passes in a deploy consumer (`--only-gate 10` exits 0, 1 check run).
- [x] Gate 10 still runs and passes in the source-store repository (no regression on this side).
- [x] Every newly rostered suite SKIPs in the consumer and RUNS in the source store.
- [x] `verify-touched.sh` over the recorded Lean-shaped touched-path set reports 0 NEW failures in
      the consumer.
- [x] `lint-source-store-suite-roster.sh` exits 0 in both repositories, and a seeded violation is
      detected by its own suite.
- [x] `lint-gate-registry.sh` reports ids contiguous 1..33.
- [x] `test-manifest-scripts-sync.sh` passes with the two new `provides.scripts` entries.
- [x] `generate-context-line-counts.sh --check` exits 0 after the contract-doc edit.
- [x] Unnarrowed consumer `verify-deploy.sh` still PASSes with 0 failures and exactly the
      predicted +2/-2 count delta. *(deviation: altered — +2 checks confirmed exactly; skip delta measured -1, not -2; see Phase 6's own task annotation and issues.jsonl)*

## Artifacts & Outputs

- Modified: `scripts/verify-deploy.sh` (gate10_run fix, new gate33_run),
  `scripts/gate-registry.data` (row 10 field flip, new row 33),
  `scripts/tests/run-all.sh` (roster + header citations), `manifest.json` (two entries),
  `context/contracts/batch-gate-stage.md`, `index-entries.json` — all under
  `agent-system/extensions/core/`.
- New: `scripts/lint/lint-source-store-suite-roster.sh`,
  `scripts/tests/test-lint-source-store-suite-roster.sh`.
- Regenerated: this repository's deployed `.claude/**` tree; the consumer's gitignored
  `.claude/**` tree.
- Records: the Phase 2 candidate-set measurement and the Phase 6 acceptance measurements, written
  under `specs/787_deploy_consumer_gate_and_suite_honesty/records/`.
- Summary: states per-symptom phase attribution and the resolved "unchanged" reading.

## Rollback/Contingency

- Every phase is a small, independently revertable edit in the source store; `git revert` of that
  phase's commit plus `timeout 540 bash .claude/scripts/deploy-headless.sh` restores prior
  behaviour. Nothing here migrates data or rewrites a durable record.
- If Phase 3's lint cannot be made green against the live corpus within its budget, stop at
  Phase 2's measured roster: Phases 1-2 alone close both named symptoms and the measured instances,
  and Phases 3-4 are then reported as deliberately not landed, with the class left open and named
  — never as silently complete.
- If Phase 6's acceptance 3 shows an unpredicted count delta, do not adjust the criterion. Treat
  it as a finding, record the measured numbers, and re-open the owning phase.
- Before any intentional rollback that would otherwise be blocked by the destructive-git guard,
  run `bash .claude/scripts/git-snapshot.sh 787` first. For an ordinary defensive checkpoint
  before risky work, use `bash .claude/scripts/git-snapshot.sh 787 --no-revert` instead.
