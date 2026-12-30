# Implementation Plan: Memory precondition before a local build -- default refusal and derived floor

- **Task**: 815 - Local build safety: make the memory refusal the default and reconcile the guard's ratio model with a derived absolute floor
- **Status**: [IMPLEMENTING]
- **Effort**: 5 hours
- **Dependencies**: None
- **Research Inputs**: specs/815_memory_precondition_before_local_build/reports/01_memory-precondition-default-and-floor.md
- **Artifacts**: plans/01_memory-precondition-default-and-floor.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

`lake-build-guard.sh` already reads memory pressure correctly before every guarded build; the two
open questions are what it does with that reading and how the threshold is expressed. This plan
flips `build` mode from warn-and-proceed to defer-by-default with an explicit opt-out, settles
every live call site that must keep proceeding under pressure, and adds the task's absolute floor
as an opt-in caller-supplied parameter pair rather than a new hardcoded internal default --
reconciling it with the guard's standing ratios-only commitment by amending that commitment at the
site to name the carve-out. Done means: the flip and the floor are both implemented, every live
caller is settled, the before/after timing comparison is recorded against a plan-committed
baseline, the refusal's cost is stated in the record, and the deployed tree is back in step with
the source store.

### Research Integration

The research report's four decisions are adopted unchanged: flip the default with a
`--proceed-on-pressure` opt-out; add the absolute floor as opt-in caller-supplied parameters with
an overridable peak-buffer constant; amend the ratios-only comment at its site to record the
carve-out; and treat the exit-76-vs-result-band distinguishability as already met and only needing
documentation. Its provenance finding is load-bearing and is what rules out a hardcoded default:
the "20 GiB / peak + 10 GiB" figures are one consuming repository's own plan, derived from that
repository's measured 48.6 GiB control peak on a 62 GiB machine, not a measurement this shared
script may assert for every consumer.

Three of the report's own residual items were re-checked at plan time rather than carried:

- **Its contention risk is retired.** Both task numbers it flagged with an `overlaps-open` verdict
  against `lake-build-guard.sh` are confirmed ARCHIVED (`specs/archive/670_two_root_contract_dispatch_and_commit_scripts`,
  `specs/archive/533_lake_build_guard_stale_replay_env_lean_file`), and a live `file_scope` sweep
  of `active_projects` finds this task as the only claimant of any of its target paths.
- **Its "re-run the caller grep" recommendation found a real gap.** See Decision 1 below -- a third
  live caller exists that neither the report nor the task description names.
- **Its timing recommendation is now a plan-committed baseline** rather than an implement-time
  assumption. See Decision 5.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context, so no roadmap consultation
was performed and no roadmap item is claimed. Work this plan discovered that belongs on the
roadmap (the cloud-routing integration point named under Non-Goals) is recorded as a follow-up for
`/roadmap`, not written as a roadmap entry here.

## Goals & Non-Goals

**Goals**:
- `build` mode defers on memory pressure by default, with an explicit `--proceed-on-pressure`
  opt-out that restores today's warn-and-proceed behavior exactly.
- Every live caller that must keep attempting a real build under pressure passes that opt-out
  explicitly, with its reasoning recorded at the call site.
- An absolute `MemAvailable` floor and an optional caller-supplied target peak are available as
  opt-in parameters, additive to (never replacing) the existing ratio and PSI signals, with the
  peak buffer itself a named overridable constant.
- The guard's ratios-only commitment is amended at its own site to record the carve-out as
  deliberate and bounded.
- A refusal is documented as distinguishable from a build failure on its merits, and its cost is
  stated plainly: the build does not start, and nothing routes to rented hardware.
- Before/after timings of the guard's invocation-to-verdict path are recorded against the baseline
  this plan commits to, with verdicts above the threshold confirmed unchanged.
- The deployed tree is regenerated so the source-store changes actually reach the builds that run
  through `.claude/scripts/lake-build-guard.sh`.

**Non-Goals**:
- Any hardcoded absolute default inside the guard. The floor ships unset; a consumer supplies its
  own measured figure.
- Peak-memory instrumentation for an ordinary local `lake build`. None exists, and the "peak + 10
  GiB" rule therefore ships as a parameter a caller MAY supply, never one the guard derives.
- Any cloud-default routing on refusal. The solver extension's rental transport stays a separate,
  explicitly-authorized path; wiring exit 76 to it is new scope for a later task.
- Re-opening concurrency. Lake 5.0.0 exposes no `-j`/`--jobs` and does not forward Lean's own
  thread flag; the guard's header already records this and nothing here changes it.
- Mid-build memory monitoring. The guard is a pre-launch gate and stays one -- see Decision 4.
- Editing the agent-facing prose that documents `build`-mode invocation shapes
  (`lean/rules/lean4.md`, `operations/long-builds.md`, `lean-implementation-agent.md`,
  `skill-lake-repair/SKILL.md`, `domain/comparator-integration.md`). Each was read at plan time and
  each stays correct after the flip -- an agent reading a `76` and its stderr lines learns exactly
  what happened, and deferral under pressure is the behavior those documents already want for a
  long build. They are reviewed-and-left, not overlooked.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A default flip silently changes behavior for a caller nobody enumerated | H | M | Already materialized once at plan time (Decision 1). Phase 2 settles both live script callers; Phase 1's task list re-runs the caller census at HEAD before editing, since the tree moves between plan and implement |
| A guard refusal reads as a build failure to a downstream consumer | H | M | Exit 76 is structurally disjoint from `result` mode's own band; Phase 1 documents that cross-reference, and Phase 2 makes the comparator's handling of a refusal explicit rather than leaving it to fall through to `unclassified_failure` |
| The source-store edit never reaches a real build | H | H | `.claude/scripts/lake-build-guard.sh` is what every lean rule, agent, and skill actually invokes. Phase 3's redeploy is what closes this; without it the task's DONE WHEN is not met |
| Gate 5 (content-hash equality) is green at the starting commit and this task's own edits redden it | M | H | Measured green at `7d51115c6` (Decision 3). Phases 1-2 phrase their criteria over source-store suite runs only and defer the drift gate by name to Phase 3; Phase 3's redeploy clears it |
| `.claude-extensions.json` is already dirty from another actor's deploy, and Phase 3 rewrites it | M | M | Declared in Phase 3's `Files to modify` so `git-commit-scoped.sh`'s containment guard does not drop it. The pending diff is a pure key reordering, content-identical; Phase 3 re-reads it before committing and stages only that file plus its own targets |
| Another task regenerates the whole deployed tree concurrently | M | M | Phase 3 declares the `` `__WHOLE_TREE__` `` sentinel, which is exactly the signal `orchestrate-batch-admit.sh` reads to serialize two whole-tree claimants |
| An opt-in floor nobody sets is dead code | L | M | Accepted deliberately: unset-by-default is the correct default for a shared script with no basis for asserting a figure. Phase 1's tests cover the parameter paths so the mechanism is proven even while no consumer opts in |

## Decisions

1. **A third live caller is in scope, widening the task's declared edit targets by one file plus
   its test suite.** The task description names two bounding call sites and the research report
   confirmed those two. A plan-time re-run of the report's own recommended caller census found
   `agent-system/extensions/lean/scripts/lean-comparator-run.sh:545` invoking
   `"$GUARD_BIN" build --dir "$WORKDIR" --no-share -- env "$COMPARATOR_PATH" config.json` with no
   deferral flag. After the flip this call site would defer under pressure, and its own
   exit-status handling routes anything it does not recognize to `emit_verdict
   unclassified_failure` -- so a refusal would be reported as a Comparator failure. That is
   precisely the refusal-vs-merit-failure confusion this task's own DONE WHEN forbids, introduced
   by this task's own change, so settling it is in scope rather than deferred. The widening is
   declared, not silent: Phase 2 lists the script and `test-lean-comparator-run.sh` in its `Files
   to modify`, and `plan-file-scope-harvest.sh` will carry both into this task's `file_scope`.

2. **The absolute floor is opt-in and caller-supplied; the ratios-only commitment is amended, not
   eroded.** Adopted from the research report's Recommendation 4. The commitment at the guard's
   internal-defaults block is against the guard *asserting* an unexamined constant as its own
   default, not against the unit of measure -- the two are complementary signals answering
   different questions (the existing ratio measures system-wide stress, which legitimately scales
   with machine size; the floor measures one job class's own uncontested headroom, which does
   not). Phase 1 amends the comment at its own site so a future reader sees a deliberate bounded
   carve-out rather than silent tension.

3. **A redeploy phase is owed, and this is measured rather than assumed.** Gates 3 and 5 were both
   measured PASS at starting commit `7d51115c6` via
   `bash .claude/scripts/verify-deploy.sh --only-gate 3,5 /home/benjamin/.config/nvim` (exit 0, "3
   check(s), 0 failure(s)"). Gate 5 is declared in `gate-registry.data` as "Manifest-driven
   category parity + content-hash equality" over `@extensions,.claude`, so a source-store script
   edit left undeployed newly reddens a gate that is green today. Combined with the fact that no
   live build runs through the source-store copy, this makes the redeploy part of the work rather
   than housekeeping.

4. **The flip, not the floor, is what answers the origin incident -- and neither fully does.**
   Re-deriving the origin evidence against the live thresholds: at the reported "lowest available
   memory 0.0 GiB, lowest free swap 3.6 GiB" on this machine's `SwapTotal` of 31.5 GiB, the
   existing ratio checks both fire (0% available against a 10% threshold; 88% swap-in-use against
   a 50% threshold), so `check_memory_pressure` would already have returned true. The sweep
   proceeded to batch 8 because `build` mode's default was warn-and-proceed, not because the
   threshold shape was wrong. A 20 GiB floor would not have fired any earlier than the ratio check
   did at that moment. Recorded honestly as a limitation rather than an argument against the
   floor: the floor's value is refusing while the ratio check is still quiet, which is a different
   and real case. The residual neither change reaches is that the guard checks once before launch
   and never during -- if pressure had recovered by batch 8's own pre-launch check, no pre-launch
   gate of any threshold shape would have stopped it. Mid-build monitoring is named as a Non-Goal
   above, not silently assumed away.

5. **The timing baseline is measured at plan time and committed here.** At `7d51115c6`, seven
   consecutive `bash agent-system/extensions/core/scripts/lake-build-guard.sh preflight --dir
   <fixture>` invocations against a minimal `lakefile.toml` fixture took 40, 40, 42, 40, 42, 40,
   and 41 ms, each exiting 0 (no pressure detected). Machine state at measurement: `MemTotal` 62.1
   GiB, `MemAvailable` 35.7 GiB (57%), swap-in-use 36% of 31.5 GiB, PSI `some`/`full` avg10 both
   0.00. Phase 3 re-measures the same way and compares against these figures. The new floor
   comparison is pure arithmetic over values `check_memory_pressure` already reads, so the
   expectation is no measurable regression -- confirmed by measurement, not asserted from the
   arithmetic.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 1, 2 |

Phases within the same wave can execute in parallel. This plan is fully sequential: each phase has
exactly one real ordering edge into the next, stated per phase below.

### Phase 1: Guard default flip, opt-in absolute floor, and commitment amendment [COMPLETED]

- **Goal:** `build` mode defers on memory pressure by default with an explicit opt-out; an opt-in
  absolute floor and optional target-peak parameter are available alongside the existing ratio and
  PSI signals; the ratios-only commitment records the carve-out; the exit-code documentation states
  the refusal's distinguishability and its cost. The guard's own suite covers all of it.

- **Tasks:**
  - [x] Re-run the caller census at HEAD before editing anything:
    `git grep -n 'lake-build-guard\.sh.* build\|GUARD_BIN" build' -- . | grep -v '^specs/'`.
    Confirm the live script-caller set is still exactly `lean-sorry-census.sh` and
    `lean-comparator-run.sh`; if a fourth has appeared, add it to Phase 2 and say so in the
    phase record rather than silently absorbing or ignoring it. *(completed: re-ran the census;
    confirmed the live script-caller set is still exactly these two -- no fourth caller found)*
  - [x] Add a `--proceed-on-pressure` opt-out to `build` mode's argument parsing (alongside the
    existing `--defer-on-pressure` case), setting `DEFER_ON_PRESSURE=false`. *(completed)*
  - [x] Flip the compiled-in default at the `main()` initialization block from
    `DEFER_ON_PRESSURE=false` to `true`. Keep `--defer-on-pressure` accepted as an explicit,
    now-redundant affirmation rather than removing it -- every documented invocation shape and
    every test that passes it must keep working. *(completed)*
  - [x] Update `cmd_build`'s preflight comment and the warn-and-proceed stderr line so both name
    the new default and the new opt-out flag instead of describing warn-and-proceed as the
    default. *(completed)*
  - [x] Add the opt-in absolute floor: a `--min-available-gib N` flag plus
    `LAKE_BUILD_GUARD_MIN_AVAILABLE_GIB` env var, compared against `/proc/meminfo`'s
    `MemAvailable` inside `check_memory_pressure` and appending its own entry to
    `PRESSURE_REASONS`. Additive OR with the existing signals -- pressure is detected if ANY
    signal fires; never a replacement for the ratio check. *(completed)*
  - [x] Add the optional caller-supplied peak: a `--target-peak-gib N` flag plus
    `LAKE_BUILD_GUARD_TARGET_PEAK_GIB`, and a named overridable
    `LAKE_BUILD_GUARD_PEAK_BUFFER_GIB` defaulting to 10. When the target peak is set and exceeds
    the floor, the effective floor becomes peak plus buffer. All three leave behavior unchanged
    when unset. *(completed)*
  - [x] Amend the internal-defaults block comment so it records the carve-out explicitly: internal
    defaults stay ratios and percentages only, and an absolute floor, where one is needed, comes
    from the caller's own measured workload and is never invented in this script. *(completed)*
  - [x] Extend the header's USAGE block and `print_help` with the three new parameters and the
    changed default. *(completed)*
  - [x] Add a note to the header's EXIT CODES section recording that `76` is structurally disjoint
    from `result` mode's own band (0/20/21/22/23/24/77), so a refusal can never be read as a build
    that failed on its merits -- and stating the refusal's cost plainly: the local build does not
    start, and nothing routes to rented hardware. *(completed)*
  - [x] Extend `tests/test-lake-build-guard.sh`: defer-by-default under simulated pressure (exit
    76, no lock acquired, no result record written); `--proceed-on-pressure` restoring
    warn-and-proceed; `--defer-on-pressure` still accepted; the absolute floor firing via both
    flag and env var; the target-peak-plus-buffer arithmetic; the buffer override; and unset
    parameters leaving verdicts unchanged. Use the existing `LAKE_BUILD_GUARD_MEMINFO_PATH` and
    `LAKE_BUILD_GUARD_PSI_PATH` seams rather than any new mechanism. *(completed: added cases
    37-44; full suite now 62 passing lines)*
  - [x] Record the Decision 5 baseline figures and the current machine state into
    `records/guard-timing-baseline.md`, re-measuring at HEAD with the same fixture shape so Phase
    3 compares like against like. *(completed: re-measured 39-43 ms over 7 runs, overlapping the
    plan-time 40-42 ms range, on a comparable machine state)*

- **Timing:** 2.5 hours

- **Depends on:** none

- **Verification Tier:** local

- **Tier Justification:** A direct source-store run of this phase's own suites --
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-deploy-baseline-lib.sh,test-gate-lock.sh,test-guard-local-solve.sh,test-lake-build-guard.sh,test-lean-comparator-run.sh,test-lean-sorry-census.sh,test-orchestrate-cycle-plan.sh`
  -- is the covering check; `suite_selection_select` was run once over this phase's whole declared
  path set and returned exactly these seven suite basenames alongside the sentinel for the
  `specs/**` records file, and the sentinel is deliberately not claimed here.

- **Scope Hypothesis:** The guard edit is hypothesized to touch three regions of one file (argument
  parsing, `check_memory_pressure`, and the header/help text) with no change to any other
  function, and the live script-caller set is hypothesized to be exactly the two named in Phase 2.
  Confirm both at implementation time: the first by reading the diff against the function
  boundaries before committing, the second by the caller-census command in this phase's first
  task. The seven suite basenames in the Tier Justification above and the 40-42 ms timing figures
  in Decision 5 are carried from this plan's own plan-time measurements against commit
  `7d51115c6`, named here as their source; re-measure at HEAD rather than trusting either.

- **Files to modify**:
  - `agent-system/extensions/core/scripts/lake-build-guard.sh` - deferral default flip, opt-out flag, opt-in floor and peak parameters, amended commitment comment, header USAGE/EXIT CODES and help text
  - `agent-system/extensions/core/scripts/tests/test-lake-build-guard.sh` - coverage for the new default, the opt-out, and all three new parameters
  - `specs/815_memory_precondition_before_local_build/records/guard-timing-baseline.md` - the re-measured invocation-to-verdict baseline and machine state

- **Verification:**
  - The source-store suite run named in the Tier Justification above passes, with its exit status
    checked, not only its output read.
  - A simulated-pressure `build` invocation with no flags exits 76 and acquires no lock; the same
    invocation with `--proceed-on-pressure` proceeds with the warning line.
  - With all three new parameters unset, every verdict above the threshold is unchanged against
    the recorded baseline -- same exit codes, same `PRESSURE_REASONS` content.
  - Gate 5's deployed-vs-source content-hash equality is NOT asserted here. It is expected to go
    red the moment this phase commits, and is deferred by name to Phase 3's redeploy; the
    source-store suite run above is this phase's real evidence, since `verify-touched.sh` would
    run the deployed mirror against the unchanged deployed guard and prove nothing about this edit.

---

### Phase 2: Settle every live call site and the reader-facing contract [COMPLETED]

- **Goal:** Both live script callers pass the opt-out explicitly with their reasoning recorded, the
  comparator reports a refusal as a refusal rather than an unclassified failure, and the lean
  operations doc states the new default and the refusal's cost to its readers.

- **Tasks:**
  - [x] Add `--proceed-on-pressure` to `lean-sorry-census.sh`'s cross-check invocation and rewrite
    the adjacent comment block: the call site's intent is unchanged (a verification read-out whose
    value is a correct count must always attempt a real build, since a deferred build under-counts
    silently rather than failing loudly), but it is now an explicit opt-out rather than a
    deliberate non-passing of a flag. *(completed)*
  - [x] Add `--proceed-on-pressure` to `lean-comparator-run.sh`'s `inner_argv`, with a comment
    recording the same reasoning the existing `--no-share` comment uses: the Comparator run is a
    verdict-producing read-out, so it always attempts the real run. *(completed)*
  - [x] Decide and implement how a refusal surfaces at the comparator if the opt-out is ever
    removed: either a named verdict branch for exit 76 distinct from `unclassified_failure`, or an
    explicit comment at the exit-status handling recording that 76 cannot occur because the opt-out
    is passed unconditionally. Pick one and state which in the phase record -- do not leave the
    fall-through unexamined. *(completed: picked the explicit-comment disposition -- a named
    branch for an exit code this call site structurally cannot produce, now that
    --proceed-on-pressure is unconditional, would be dead code asserting what the comment already
    states)*
  - [x] Extend `tests/test-lean-sorry-census.sh` and `tests/test-lean-comparator-run.sh` to assert
    the new flag's presence in each captured guard argv, mirroring the comparator suite's existing
    Case G1 argv assertion rather than inventing a new mechanism. *(completed: extended Case G1
    directly in the comparator suite; added an argv-logging seam to make_stub_guard() and a new
    Fixture M in the census suite, following the same convention)*
  - [x] Correct `multi-instance-optimization.md`'s PSI-and-swap-preflight bullet so it states
    defer-by-default with the opt-out flag named, instead of implying warn-and-proceed is the
    default. Leave the "Why there is no lean lifecycle hook" reason intact -- it reads correctly
    under either default and needs no edit. *(completed)*
  - [x] Add one sentence to the same document stating the refusal's cost: a refused build did not
    start, and nothing routes to rented hardware. *(completed: folded into the same bullet edit
    above)*
  - [x] Review this document's two registration descriptions against the edited content and reach a
    stated conclusion about each, rather than assuming either is stable: its `index-entries.json`
    `summary` (currently "Optimizing multiple Lean-LSP instances") and its extension `README.md`
    row. Plan-time reading found NO `README.md` row for this path, so only the `summary` is a live
    target; re-grep `agent-system/extensions/lean/README.md` at HEAD and record the conclusion
    either way. If a row has appeared, add that file to this phase's `Files to modify` before
    editing it and note the widened suite set in the phase record. *(completed: re-grepped both at
    HEAD -- README.md still carries no row for this path, confirming the plan-time reading;
    index-entries.json's summary "Optimizing multiple Lean-LSP instances" remains accurate, since
    the document's overall topic is unchanged by this phase's edit -- no row/summary edit needed)*
  - [x] Regenerate the source-store line count for the edited document in this same phase via
    `bash .claude/scripts/generate-context-line-counts.sh --write` -- this writes to the source
    store and needs only the already-deployed `scripts/` tree, so it does not wait on Phase 3.
    *(completed: line_count updated 198 -> 201)*

- **Timing:** 1.5 hours

- **Depends on:** 1

- **Verification Tier:** local

- **Tier Justification:** A direct source-store run of this phase's own suites --
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-lean-challenge-snapshot.sh,test-lean-comparator-run.sh,test-lean-mcp-preflight-check.sh,test-lean-sorry-census.sh,test-lean-src-roots.sh,test-lean-vacuous-census.sh,test-manifest-scripts-sync.sh,test-roadmap-command-registration.sh`
  -- is the covering check; `suite_selection_select` was run once over this phase's whole declared
  path set and returned exactly these fourteen suite basenames alongside the sentinel, and the
  sentinel is deliberately not claimed here.

- **Scope Hypothesis:** Two script call sites and one prose bullet are hypothesized to be the whole
  of the reader-facing and caller-facing surface needing change, with the five agent-facing
  invocation-shape documents named under Non-Goals reviewed-and-left. The absent `README.md` row
  for `multi-instance-optimization.md` is carried from this plan's own plan-time grep of
  `agent-system/extensions/lean/README.md`. Confirm all three at implementation time: re-read the
  five Non-Goal documents against the landed flag names before closing the phase, and re-grep the
  `README.md` rather than trusting this plan's reading of it.

- **Files to modify**:
  - `agent-system/extensions/lean/scripts/lean-sorry-census.sh` - explicit opt-out on the cross-check invocation, rewritten reasoning comment
  - `agent-system/extensions/lean/scripts/lean-comparator-run.sh` - explicit opt-out on `inner_argv`, and a decided disposition for a 76 at the exit-status handling
  - `agent-system/extensions/lean/scripts/tests/test-lean-sorry-census.sh` - argv assertion for the new flag
  - `agent-system/extensions/lean/scripts/tests/test-lean-comparator-run.sh` - argv assertion for the new flag, alongside the existing Case G1
  - `agent-system/extensions/lean/context/project/lean4/operations/multi-instance-optimization.md` - corrected preflight bullet stating the new default, plus the refusal-cost sentence
  - `agent-system/extensions/lean/index-entries.json` - regenerated `line_count` for the edited document, and the `summary` field as a reviewed target

  `agent-system/extensions/lean/README.md` is deliberately NOT declared above. The
  registration-description obligation names an extension's `README.md` row "where one exists", and
  a plan-time grep of that file found no row for `multi-instance-optimization.md`. Declaring a file
  the phase does not modify would over-declare this task's `file_scope` and widen the phase's
  covering suite set by twenty-two suites for no edit. The obligation is discharged by the review
  task above, which re-greps at HEAD and records the conclusion either way; if a row has appeared
  by then, add the file to this block before editing it.

- **Verification:**
  - The source-store suite run named in the Tier Justification above passes, with its exit status
    checked.
  - Each captured guard argv in both lean suites contains the opt-out flag.
  - The census's own cross-check output is byte-identical to its pre-change output for a fixture
    under no pressure -- the opt-out preserves today's behavior exactly, it does not merely
    approximate it.
  - Both registration descriptions have a stated conclusion recorded, not an assumed one.
  - Gate 5's deployed-vs-source content-hash equality is again NOT asserted here; it stays red from
    Phase 1's commit and is deferred by name to Phase 3.

---

### Phase 3: Redeploy, after-timings, and close [COMPLETED]

- **Goal:** The deployed tree is back in step with the source store so the new default reaches the
  builds that actually run through it; the after-timings are measured and compared against this
  plan's committed baseline; the verdicts above the threshold are confirmed unchanged.

- **Tasks:**
  - [x] Re-read `.claude-extensions.json`'s working-tree state before deploying. The pending diff
    at plan time was a pure content-identical key reordering from another actor's deploy; confirm
    it is still only that, and say so in the phase record, before regenerating over it.
    *(deviation: the premise no longer held at implementation time -- a normalized diff showed
    real `source_git_head`/`source_content_digest` changes for `core`/`git`/`lean`, tracing to
    two sibling tasks' (940, 936) own already-landed source-store commits, not merely a key
    reorder. Recorded in full in `records/guard-timing-baseline.md`'s "Phase 3:
    `.claude-extensions.json` working-tree state before deploying" section. Did not block the
    redeploy: `deploy-headless.sh` regenerates the whole tree unconditionally regardless of what
    the pending diff contained.)*
  - [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree.
    *(completed: `RESULT=landed_verify_clean`, 43 check(s), 0 failure(s); Gates 3 and 5 both PASS)*
  - [x] Re-measure the invocation-to-verdict timing the same way Phase 1 recorded the baseline --
    same fixture shape, same invocation, seven runs -- now against the DEPLOYED
    `.claude/scripts/lake-build-guard.sh`, and append the after-figures and the comparison to
    `records/guard-timing-baseline.md`. *(completed: 43, 40, 41, 41, 39, 41, 42 ms, all exit 0,
    overlapping both prior ranges)*
  - [x] Confirm verdicts above the threshold are unchanged: with the three new parameters unset,
    the same inputs produce the same exit codes and the same `PRESSURE_REASONS` content as the
    recorded baseline. Report the comparison, not an assertion that it held. *(completed: same
    exit 0 / empty PRESSURE_REASONS across all three measurements; separately reconfirmed the
    deployed guard's defer-by-default verdict (exit 76) against a deliberately pressured fixture,
    matching test-lake-build-guard.sh's case 37)*
  - [x] Record in the same file what a refusal costs -- a stopped build, never a rental -- closing
    the task's last DONE WHEN clause in the durable record rather than only in script comments.
    *(completed)*

- **Timing:** 1 hour

- **Depends on:** 1, 2

- **Verification Tier:** full

- **Files to modify**:
  - `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`
  - `.claude-extensions.json` - rewritten by `deploy-headless.sh` as a side effect of regeneration
  - `specs/815_memory_precondition_before_local_build/records/guard-timing-baseline.md` - after-timings, the baseline comparison, the verdict-unchanged result, and the refusal-cost statement

- **Verification:**
  - Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
    -- `bash .claude/scripts/verify-touched.sh` over this phase's own touched paths, valid here
    because the redeploy has landed and the deployed mirror now carries this task's edits -- plus
    an explicit deferral of the complete gate set to the orchestration close. The complete set is
    owed once per invocation and is discharged there, not independently re-run by this phase. A
    standalone, non-orchestrated run of this plan instead runs
    `bash .claude/scripts/verify-deploy.sh` directly here.
  - Gates 3 and 5 are asserted green HERE, where the assertion is legitimate: both were measured
    PASS at starting commit `7d51115c6` (Decision 3) and the redeploy restores content-hash
    equality, so an absolute clean pass is the correct criterion at this point in the plan rather
    than a baseline-relative one.
  - The recorded after-timings show no measurable regression against the committed 40-42 ms
    baseline, with the figures printed rather than characterized.

**Batch Gate Deferral discharge (recorded per this dispatch's own directive)**: this phase ran
`deploy-headless.sh` (a mandated task step, not a verification choice) whose own internal fast
gates discharge Gates 1-7 and 9-32 (43 checks, 0 failures; Gate 8's shell test suite deferred via
the deploy's own `--skip-slow` default). Separately, this phase's own narrowing obligation ran
`bash .claude/scripts/verify-touched.sh --task-dir <task_dir> <this phase's own touched paths>`
(the guard script and its test suite, both lean call sites and their test suites, the operations
doc, `index-entries.json`, `.claude-extensions.json`, and this phase's own
`records/guard-timing-baseline.md`): 102 of 103 resolved suites passed. The one failure
(`test-suite-selection-data-shape.sh`'s "live-corpus class coverage: .md(1 open)") is the
NO-APPLICABLE-NARROWING-FORM case the directive itself names: `records/guard-timing-baseline.md`
is a `specs/**` prose record with no suite/gate class declared for bare `.md`, so
`verify-touched.sh`'s own OWED-NOT-PAID fallback recorded it as owed rather than silently passing
it. Per the directive, this is deferred -- never forgiven -- to the once-per-invocation
`orchestrate-batch-gate.sh` close, which discharges it; it is not re-run or hand-fixed by this
phase. The complete (`run-all.sh`, unflagged) shell test suite is likewise deferred to that same
once-per-batch close, consistent with Gate 8's own deferral above.

## Testing & Validation

- [x] `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-lake-build-guard.sh` passes from the source store after Phase 1. *(completed: 62 passing lines)*
- [x] Both lean suites' argv assertions pass from the source store after Phase 2. *(completed: Case G1 and Fixture M)*
- [x] Each phase's own declared suite set (Tier Justifications above) passes with its exit status checked. *(completed: Phase 1's 7-suite set, Phase 2's 14-suite set, both exit 0)*
- [x] A no-flag `build` under simulated pressure exits 76, acquires no lock, and writes no result record. *(completed: case 37)*
- [x] `--proceed-on-pressure` restores warn-and-proceed byte-for-byte. *(completed: case 38)*
- [x] `--defer-on-pressure` is still accepted and still behaves as before. *(completed: case 39)*
- [x] With the three new parameters unset, no verdict changes against the recorded baseline. *(completed: case 44, and the Phase 1/3 timing re-measurements)*
- [x] The absolute floor fires via flag and via env var; the target-peak-plus-buffer arithmetic is correct; the buffer override takes effect. *(completed: cases 40-43)*
- [x] Gates 3 and 5 pass after Phase 3's redeploy. *(completed: both [PASS] in the deploy-headless.sh run)*
- [x] Before/after timings are recorded with figures, and the comparison is reported. *(completed: records/guard-timing-baseline.md)*

## Artifacts & Outputs

- `specs/815_memory_precondition_before_local_build/plans/01_memory-precondition-default-and-floor.md` (this file)
- `specs/815_memory_precondition_before_local_build/records/guard-timing-baseline.md` (baseline, after-timings, verdict comparison, refusal-cost statement)
- `specs/815_memory_precondition_before_local_build/summaries/01_memory-precondition-default-and-floor-summary.md`

## Rollback/Contingency

Each phase commits independently and is revertable on its own. Phase 1's guard edit is the only
one with behavioral reach; reverting that commit restores warn-and-proceed as the default and
leaves the two call sites passing a flag the guard no longer recognizes, so Phases 1 and 2 revert
together or not at all -- revert Phase 2's commit first, then Phase 1's.

Phase 3's redeploy is not independently revertable by a git revert of its own commit alone: the
deployed tree is regenerated, not edited, so restoring it means re-running
`bash .claude/scripts/deploy-headless.sh` after the source-store reverts have landed, not
reverting the deploy commit.

If the working tree must be restored before a revert, take the snapshot first per
`context/contracts/recovery.md`'s rollback rung, using its stated invocation shape including the
out-of-scope override flag for the deliberate whole-tree case -- Phase 3's regeneration reaches
well outside this task's declared `file_scope`, so the ordinary scoped form will refuse.

A contingency short of reverting: if the default flip proves disruptive to a caller discovered
after landing, the opt-out flag already exists at every call site, so the narrow fix is adding it
to the newly-found caller rather than restoring the old default.
