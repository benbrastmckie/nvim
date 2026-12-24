# Implementation Plan: Task #920

- **Task**: 920 - Stop `orchestrate-cycle-plan.sh --dry-run` from writing to the task store
- **Status**: [IMPLEMENTING]
- **Effort**: 3 hours
- **Dependencies**: None
- **Research Inputs**: None (no research round ran; route verdict `light_plan`)
- **Artifacts**: plans/01_dry-run-no-state-writes.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

`auto_serialization_edge()` in `orchestrate-cycle-plan.sh` calls `update-task-status.sh
--depends-on-add` from the admission-decision section both modes share, with no `dry_run` check,
so a documented-as-read-only `--dry-run` writes a durable `dependencies[]` edge whenever two
batch members collide on a file with no edge between them. Phase 1 guards the dry-run path and
reports the edge a live run would add; Phase 2 routes the live write to the state file the run
was given instead of the hardcoded live `specs/state.json`. Done when the `specs/` tree is
byte-identical across a colliding-pair `--dry-run` with the proposed edge in the report, a live
run over the same pair still adds the edge, and the suite passes.

No research report, prior plan, or roadmap path for this round. The description's two code claims
were re-derived at authoring time: the call site at `orchestrate-cycle-plan.sh:3248-3251` in the
`file_scope_collision` case arm, and `update-task-status.sh:341`'s hardcoded
`STATE_FILE="$PROJECT_ROOT/specs/state.json"`.

**Non-Goals**: changing the live path's edge direction or `dependency_rationale` payload; any
redeploy; editing `commands/orchestrate.md` or `skill-orchestrate/SKILL.md`, which already
document `--dry-run` as mutating nothing -- the code is wrong, not the docs.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Phase 2 touches `update-task-status.sh`, in concurrent sibling #798's own `file_scope` | M | M | Re-read before editing; stage only this task's hunks, per the dispatch `concurrency_note` |
| `state-write.sh:915` hard-refuses `--regen-todo` with a non-default `--state-file` | M | M | Make the TODO regen conditional on a default target rather than passing both |
| Deployed `.claude/` is stale for `core`, so `verify-touched.sh` runs a mirror predating the edits | M | H | Treat the direct source-store `run-all.sh --only` pass as the real evidence |

## Decisions

- **Part 2's audit fixes at the call site, inside the SUT.** A reachable write living in a callee
  is guarded by skipping the SUT's own call under `dry_run`, not by editing the callee -- keeping
  the fix in declared territory and avoiding `lib/batch-admission-lib.sh`, which concurrent
  sibling #877 declares. A callee that cannot be guarded from its call site is reported, not
  scope-widened into.
- **Part 3 is a `--state-file` passthrough on `update-task-status.sh`**, forwarded to
  `state-write.sh`'s existing `--state-file`. Writing the edge inline from the SUT would touch one
  fewer file but duplicate what `--depends-on-add` owns: the mandatory write-time
  `validate-state.sh --deep` cycle refusal and the `dependency_rationale` entry. If the
  `--regen-todo` interaction proves larger than the `+40` net-line estimate, fall back to refusing
  the edge write with a loud named warning when `$STATE_FILE` is non-canonical, and say so in the
  summary.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

### Phase 1: Guard the dry-run path, with a failing-first collision fixture [COMPLETED]

**Goal**: `--dry-run` over two unordered tasks sharing a file writes nothing and reports the edge
a live run would add; every other write reachable under `--dry-run` is enumerated and guarded.

**Tasks**:
- [x] Write the failing-first case beside Group 6: two `not_started` tasks with overlapping
      `file_scope` and no edge, checksumming the `specs/` tree either side of a `--dry-run`,
      asserting byte-identity plus the proposed-edge report line. Confirm it FAILS at HEAD first.
      *(completed: Group 6b in test-orchestrate-cycle-plan.sh)*
- [x] Add the `dry_run` branch to `auto_serialization_edge()`: emit a named report line carrying
      both task numbers and the overlapping path, then return before the `update-task-status.sh`
      call. Leave the live arm and the existing pre-check untouched. *(completed)*
- [x] Enumerate every write reachable under `--dry-run`, directly or through a called script: the
      `generate-todo.sh`, `issue-record.sh` and `git-commit-scoped.sh` call sites, the
      `batch_admission_evaluate` / `orchestrate-batch-admit.sh` / `orchestrate-triage-classify.sh`
      / `task-lock.sh` collaborators, and the `mt_set`/`mt_save` runtime-state path. Record it in
      the handoff summary, and guard any unguarded one at the SUT's call site with a suite case.
      *(completed: no additional unguarded write found beyond auto_serialization_edge -- see
      progress/phase-1-progress.json objective 3 for the full enumeration)*
- [x] Run the source-store suite and confirm green. *(completed: 1 passed, 0 failed)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh
agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` covers this phase's
whole declared path set -- the selector, run once over that exact set, returned no
`__FULL_SWEEP__` sentinel and these 29 real suites: test-orchestrate-cycle-plan.sh (where this
edit's own behavior lives), test-batch-gate-pending-marker.sh, test-dependency-liveness-lib.sh,
test-deploy-baseline-lib.sh, test-deploy-ledger-lib.sh, test-force-phases.sh,
test-gate-out-self-attribution.sh, test-git-commit-scoped.sh, test-handoff-dispatch-identity.sh,
test-handoff-reader-parity.sh, test-lint-deploy-caller-wrap.sh,
test-lint-json-channel-discipline.sh, test-mint-dispatch-seq.sh, test-orchestrate-batch-gate.sh,
test-orchestrate-build-dispatch.sh, test-orchestrate-churn.sh,
test-orchestrate-context-growth.sh, test-orchestrate-cycle-postflight.sh,
test-orchestrate-predispatch-review.sh, test-orchestrate-record-decision.sh,
test-orchestrate-retract-blocked-phase.sh, test-orchestrate-triage-classify.sh,
test-orchestrate-unwind-dispatch.sh, test-postflight-deploy-gate.sh,
test-redeploy-checkpoint-promotion.sh, test-resume-scan-nonconformance.sh,
test-routing-resolution.sh, test-session-registry.sh, test-session-runtime-files.sh.

**Scope Hypothesis**: that `auto_serialization_edge()` is the only unguarded reachable write, the
script's other `specs/state.json` writes already being `dry_run`-guarded, is the description's
hypothesis -- confirm by enumerating every write at HEAD, not by trusting the comments asserting
it. The `+40` net-line figure is likewise a hypothesis; measure the diff.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - dry-run branch in the edge
  helper, plus any call-site guard the audit finds
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` - new
  colliding-pair dry-run no-mutation group

**Verification**:
- The new case fails at HEAD and passes after the guard lands (demonstrated, not asserted).
- `specs/` tree checksum byte-identical across the colliding-pair `--dry-run`, with both task
  numbers and the overlapping path in the report.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
  test-orchestrate-cycle-plan.sh` green -- the direct source-store run is the real evidence, the
  deployed mirror being stale for `core`.

---

### Phase 2: Route the live edge write to the given state file [COMPLETED]

**Goal**: a live run pointed at a non-default `--state-file` writes the edge to that file, never
to the live `specs/state.json`; live edge behavior is otherwise unchanged.

**Tasks**:
- [x] Re-read `update-task-status.sh` and `state-write.sh` at HEAD (a sibling may have moved
      either), confirming `STATE_FILE` is still hardcoded and `--state-file` still unsupported.
      *(completed: confirmed at HEAD after sibling task 798's concurrent edits -- STATE_FILE was
      still hardcoded, no --state-file flag existed, update-task-status.sh's --depends-on-add
      call site was still the live write path -- Scope Hypothesis's CONTINGENCY path confirmed)*
- [x] Add `--state-file PATH` to `update-task-status.sh`, forwarded to `state-write.sh
      --state-file`, defaulting to today's value when absent, with the `--regen-todo` step made
      conditional on the resolved target being the default live path. *(completed:
      --state-file=PATH, equals-joined to fit this script's single-token arg loop, threaded
      through all 9 state-write.sh call sites in update_state_json())*
- [x] Pass `--state-file "$STATE_FILE"` from the live arm of the edge helper. *(completed)*
- [x] Add suite cases: the live run over Phase 1's colliding pair still adds the edge, and the
      edge lands in the `--state-file` target with the live `specs/state.json` untouched.
      *(completed: Group 48 Case F in test-orchestrate-cycle-plan.sh)*
- [x] Run the source-store suites for both changed scripts and confirm green. *(completed:
      test-orchestrate-cycle-plan.sh and test-update-task-status.sh both 1 passed/0 failed,
      run directly from the source store -- see the phase's own Verification notes for the
      verify-touched.sh contamination-guard caveat)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: full

**Scope Hypothesis**: `update-task-status.sh` is a CONTINGENCY path -- edited only if the edge is
still written through it after Phase 1, which the Decisions above expect but do not assume. The
alternative (routing the write through `state-write.sh --state-file` from the SUT) touches only
Phase 1's two files. Measure which applies at HEAD before editing, and confirm the
`--regen-todo`/non-default-target refusal is handled either way.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - pass the run's state file
  into the live edge write
- `agent-system/extensions/core/scripts/update-task-status.sh` - contingency: `--state-file`
  passthrough and conditional TODO regen
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` - live-path edge
  and state-file-targeting cases

**Verification**:
- The live run over Phase 1's pair still adds the edge, `dependency_rationale` kind
  `serialization` unchanged, landing in the `--state-file` target while the repository's live
  `specs/state.json` stays byte-identical across that run.
- In-dispatch obligation under `/orchestrate`: `bash .claude/scripts/verify-touched.sh` over this
  phase's declared touched paths, plus the direct source-store run
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
  test-orchestrate-cycle-plan.sh,test-update-task-status.sh`. The complete gate set is DEFERRED
  to the orchestration close (`context/contracts/batch-gate-stage.md`), never run independently
  here.

## Testing & Validation

- [ ] Failing-first: the colliding-pair dry-run case fails at HEAD, passes after Phase 1.
- [ ] `specs/` tree byte-identical across a colliding-pair `--dry-run`, proposed edge reported.
- [ ] Live run over the same pair still adds the edge, to the `--state-file` target only.
- [ ] `test-orchestrate-cycle-plan.sh` green from the source store; `test-update-task-status.sh`
      green if Phase 2's contingency path was taken.
- [ ] Complete gate set deferred to the orchestration close.

## Artifacts & Outputs

- `specs/920_dry_run_writes_dependency_edge/plans/01_dry-run-no-state-writes.md` (this plan)
- Modified: the two declared source-store scripts, plus `update-task-status.sh` on the
  contingency path; a completion summary under the task's `summaries/`

## Rollback/Contingency

Both phases are additive guards on one script plus its suite; reverting is a `git revert` of the
phase commits. A rollback that must discard uncommitted work follows
`context/contracts/recovery.md`'s rollback rung for the snapshot-then-rollback shape, never a
bare reverting snapshot call. If Phase 2 proves wider than its estimate, land Phase 1 alone -- it
independently closes the reported defect -- and report Part 3 as remaining work.
