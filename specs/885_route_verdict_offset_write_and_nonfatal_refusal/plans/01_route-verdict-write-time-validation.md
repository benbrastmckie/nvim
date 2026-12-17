# Implementation Plan: Route Verdict Write-Time Validation and Nonfatal Refusal

- **Task**: 885 - Route verdict offset write and nonfatal refusal
- **Status**: [IMPLEMENTING]
- **Effort**: 2 hours
- **Dependencies**: None
- **Research Inputs**: specs/885_route_verdict_offset_write_and_nonfatal_refusal/reports/01_route-verdict-offset-write.md
- **Artifacts**: plans/01_route-verdict-write-time-validation.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

An off-set route verdict written by a dispatched agent reaches `update-task-status.sh`, is
correctly refused there by the wrong-set rule, and the refusal takes the status transition
travelling in the same call down with it. The fix moves the membership check upstream to
`skill-base.sh`'s `skill_postflight_update` — the sole mechanical forwarding chokepoint between
the agent's write and the state-write layer — where a bad verdict degrades to "omit
`--route-verdict`/`--dispatch-seq` from this call" with a named warning and a durable defect
record, leaving the status transition to land unconditionally. `update-task-status.sh`'s own
fatal gate is retained verbatim as the backstop for any future non-`skill-base.sh` caller. Done
when a red-first regression case in `test-skill-base-lifecycle.sh` proves the transition lands
despite an off-set verdict and no `route_verdict` entry is written for the bad value.

### Research Integration

The report's four Decisions are adopted unchanged: the owning surface is
`skill_postflight_update`'s two `.next`-read sites; the two writes stay coupled in one call to
`update-task-status.sh`; a refused verdict degrades (warning + `RETURN_META_SCHEMA_VIOLATION`
defect + empty `_rv_args`), never aborts; the post-read-rewrite observation is an instance of
the already-documented woken-predecessor class and needs no new machinery here.

### Premise Re-Validation

- **"Source store is the edit target"** — confirmed. `.claude-extensions.json` resolves
  `core.source_dir` to `/home/benjamin/.config/nvim/agent-system/extensions/core`; every target
  file exists under it.
- **"The refusal cost the `researching -> researched` transition"** — the mechanism is confirmed
  present at `agent-system/extensions/core/scripts/update-task-status.sh:599-601`: the wrong-set
  check calls `is_route_verdict_value_for_phase` and runs `exit 1` inside the eager flag-parsing
  section, before any state-write call. The incident itself was not re-run (light tier does not
  re-verify research findings); the cost claim is carried from the report with its mechanism
  independently re-read.
- **New finding this dispatch, bearing on phase content**: `test-skill-base-lifecycle.sh:49-51`
  resolves its suite-level `SKILL_BASE` **deploy-tree-first**, so a new case using that handle
  would exercise the stale deployed mirror rather than the source-store edit. The same file
  already carries the correct precedent at `:663-682` (`IMPLEMENT_ARM_SKILL_BASE`,
  `common_test_resolve_subject ... "source-store"`), whose fixture builder already overlays
  `route-verdict-vocabulary.sh` into the fixture tree. The new case follows that precedent.

## Goals & Non-Goals

**Goals**: refuse an off-set verdict at write time at a named surface before it reaches the
state-write layer; never let a refused verdict cost a status transition that would otherwise
have landed; anchor red-first coverage at `skill_postflight_update`.

**Non-Goals**: weakening, restructuring, or re-testing `update-task-status.sh`'s own wrong-set
gate; splitting the route-verdict write and the status write into two invocations; new
machinery for the post-postflight-read rewrite observation.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Test written against `update-task-status.sh` directly, passing trivially | H | M | Anchor at `skill_postflight_update` via a fixture `.return-meta.json`, mirroring Group 4c |
| New case resolves the deployed `skill-base.sh` and stays red after the fix | M | H | Use the `source-store` resolution precedent at `test-skill-base-lifecycle.sh:663-682` |
| Defect-record call becomes a second way to lose the transition | H | L | Non-blocking `|| echo "... (non-fatal)"` guard, per the existing convention |
| Sibling task edits the shared tree concurrently | M | M | Re-read before edit; stage only this task's own hunks; narrowed `--write --only` for line counts |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

### Phase 1: Red-First Case and Validate-Before-Forward Pre-Check [COMPLETED]

**Goal**: An off-set verdict is refused at `skill-base.sh`, non-fatally, and the status
transition lands — proven by a case that is red before the fix and green after it.

The test and the fix sit in one phase deliberately: a red test committed on its own would leave
`HEAD` with a failing suite, which the commit-per-green-substep mandate forbids. The red
observation is a recorded step inside the phase, not a commit boundary.

**Tasks**:
- [x] Add a group to `test-skill-base-lifecycle.sh` modeled on Group 4c (`:655-700`): resolve
      `skill-base.sh` with `common_test_resolve_subject ... "source-store"` and build a fixture
      repo carrying the source-store `update-task-status.sh` and `route-verdict-vocabulary.sh`
      overlays that builder already installs. *(completed: new Group 4e, reusing IMPLEMENT_ARM_SKILL_BASE/build_route_verdict_fixture)*
- [x] Stage a fixture `.return-meta.json` carrying the incident's own off-set value
      (`next.verdict: "full_plan"`, non-empty `rationale`, `evidence` array) against a
      `researched` postflight arm that should transition cleanly. Assert (a) `specs/state.json`
      advanced to `researched`, and (b) no `route_verdict`/`route_verdict_history` entry exists
      for the off-set value. *(completed)*
- [x] Add the on-set companion case (`next.verdict: "light_plan"` on the `plan` arm) as a
      non-regression guard that a valid verdict still forwards and is still recorded.
      *(deviation: altered — exercised on the research arm, not a plan-round target_status: `light_plan` is a member of `ROUTE_VERDICT_RESEARCH_VALUES` only, not `ROUTE_VERDICT_PLAN_VALUES`, so pairing it with the plan-round set would itself be off-set)*
- [x] Run the suite and RECORD the red output: the off-set case must fail assertion (a) today,
      because the whole `update-task-status.sh` call aborts. Capture that output before editing
      `skill-base.sh` — it is this task's "fails against current behaviour" evidence.
      *(completed: 3 failures captured — exit code, status transition, WARNING text — against a temporarily-restored pre-fix skill-base.sh, then the fix was restored and reconfirmed green)*
- [x] Re-read `skill-base.sh`'s two `_rv_args` construction sites (`:1167-1188`, `:1223-1248`)
      immediately before editing; a sibling may have moved them. *(completed: unmoved)*
- [x] Source `scripts/lib/route-verdict-vocabulary.sh` using the deploy-tree-first /
      source-store-fallback resolution `skill-base.sh` already uses for `status-vocabulary.sh`
      (`:460-468`, `:1092-1100`), guarded by
      `declare -F is_route_verdict_value_for_phase >/dev/null 2>&1` before calling. *(completed)*
- [x] Derive the phase argument exactly as `update-task-status.sh:577-584` does
      (`operation == "research"` -> `research`; `operation == "plan"` and the literal
      `needs_research` arm -> `plan`), so the two surfaces can never disagree about which set
      applies. *(completed)*
- [x] Pre-check membership plus shape at both sites: non-empty `rationale`, `evidence` is an
      array, and `hold_until` requires `route_verdict_hold_condition_shape_ok`. *(completed)*
- [x] On failure: print `WARNING: [skill-base] ...` naming the wrong-set rule AND the writing
      surface (`skill-base.sh`'s own route-verdict forward site), matching the existing warning
      convention at `:1184`/`:1240`; record a `RETURN_META_SCHEMA_VIOLATION` defect via
      `system-defect-record.sh` modeled on `orchestrate-cycle-postflight.sh:676-683` (same class,
      same `--dispatched-agent`/`--attributed-path` precedence), wrapped non-blocking; leave
      `_rv_args` empty with no placeholder; fall through to the existing
      `update-task-status.sh postflight ...` call unchanged.
- [x] Re-run the suite and confirm both cases GREEN, then commit. *(completed: 90 passed/1 failed in the standalone suite run — the 1 failure is the suite's own contamination guard, a known transient false-positive from concurrently-running sibling /orchestrate dispatches writing to other tasks' files in the shared specs/ tree, not this task's fixtures; the 23-suite scoped run below is clean)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-corroborate-phase-counts.sh,test-force-phases.sh,test-gate-out-derived-staleness.sh,test-gate-out-repair-reporting.sh,test-gate-out-self-attribution.sh,test-handoff-dispatch-identity.sh,test-lint-task-lookup-adoption.sh,test-manage-topics-create-order.sh,test-mint-dispatch-seq.sh,test-orchestrate-batch-gate.sh,test-orchestrate-build-aux-dispatch.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-close-status-bind.sh,test-orchestrate-context-growth.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-cycle-postflight.sh,test-orchestrate-recover-message-findings.sh,test-orchestrate-unwind-dispatch.sh,test-postflight-marker-schema.sh,test-skill-base-lifecycle.sh,test-task-type-detect.sh,test-update-task-status.sh,test-validate-return-meta.sh` — the suite set `suite_selection_select` returns for this phase's two declared paths, run against the source-store `run-all.sh` rather than via `verify-touched.sh`, whose deployed-mirror-first resolution would not read this pre-redeploy edit.

**Scope Hypothesis**: two files touched, both `_rv_args` sites edited symmetrically, and no new
forwarding call site anywhere. Confirm by `git status --short` showing only those two paths
modified under the source store, and by
`grep -rln -- "--route-verdict" agent-system/extensions/core/scripts/*.sh` still returning
exactly `update-task-status.sh`, `state-write.sh`, and `skill-base.sh`.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-skill-base-lifecycle.sh` - source-store-resolved group exercising an off-set and an on-set verdict through `skill_postflight_update`
- `agent-system/extensions/core/scripts/skill-base.sh` - validate-before-forward pre-check at both `_rv_args` construction sites

**Verification**:
- Recorded red output exists for the off-set case before the `skill-base.sh` edit, and the same
  case passes after it.
- The on-set case passes throughout: a valid verdict is still forwarded and still recorded.
- `bash -n agent-system/extensions/core/scripts/skill-base.sh` is clean.
- The 23-suite source-store `--only` run above is green, including
  `test-update-task-status.sh` (Case 21 a-n unchanged — the wrong-set rule itself is untouched).

---

### Phase 2: Record the Owning Surface, Reconcile Line Counts, Redeploy [COMPLETED]

**Goal**: The write-time validation surface and the single-read invariant are stated durably, and
the fix is live in the deployed tree.

**Tasks**:
- [x] Add to `context/contracts/route-verdict.md` a subsection naming
      `skill-base.sh`'s `skill_postflight_update` as the surface owning write-time membership
      validation, and stating the degrade-not-abort behaviour a refusal produces. *(completed: new "Write-time validation surface" subsection)*
- [x] Add to `context/formats/return-metadata-file.md` the single-read invariant: postflight
      reads `.return-meta.json` exactly once, synchronously, and any later write by a resumed or
      woken dispatch is never re-ingested — cross-referencing
      `context/patterns/dispatch-report-not-termination.md` as the general hazard class.
      *(completed: new "Single-Read Invariant (Postflight)" subsection under Schema)*
- [x] Review both notes' registration descriptions against the new content: the `summary` fields
      for `contracts/route-verdict.md` and `formats/return-metadata-file.md` in
      `agent-system/extensions/core/index-entries.json`, and any corresponding row in the core
      extension's `README.md`. Record an explicit conclusion for each — these are additive
      subsections rather than content rewrites, so "no description change required" is the
      expected outcome, but record it only after reading both descriptions against the new text.
      *(completed: both summaries read against the new text; neither needs a change — both are
      additive subsections, not a reframing of either document's subject. No README.md row
      exists for either path (grep returned no matches), so there is no row to review.)*
- [x] Reconcile the coupled `line_count` entries with
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write --only agent-system/extensions/core/context/contracts/route-verdict.md,agent-system/extensions/core/context/formats/return-metadata-file.md`
      — the narrowed form, so a concurrent sibling's unrelated drift is not swept into this
      commit. `check-extension-docs.sh` Rule R fails `verify-deploy.sh` gate 3 on a stale
      `line_count`, so this is commit-blocking and belongs in this same phase.
      *(deviation: altered — the source-store copy of generate-context-line-counts.sh refuses
      to run (fails loudly: "must run from a deployed scripts/ tree"), so the deployed copy was
      invoked instead with the identical `--write --only` arguments:
      `bash .claude/scripts/generate-context-line-counts.sh --write --only
      agent-system/extensions/core/context/contracts/route-verdict.md,agent-system/extensions/core/context/formats/return-metadata-file.md`
      — it still rewrites the SOURCE index-entries.json per its own header contract. 2 entries
      changed; `--check` afterward reports 0 mismatches across all extensions.)*
- [x] Redeploy: `bash .claude/scripts/deploy-headless.sh`.
- [x] Re-run `test-skill-base-lifecycle.sh` post-redeploy, so the suite-level, deploy-tree-first
      `SKILL_BASE` handle also exercises the fixed code.

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: full

**Scope Hypothesis**: two context files edited additively, two `line_count` entries corrected,
whole deployed tree regenerated. Confirm by `generate-context-line-counts.sh --check` reporting
no drift for the two paths after the narrowed write.

**Files to modify**:
- `agent-system/extensions/core/context/contracts/route-verdict.md` - name the owning write-time validation surface and its degrade behaviour
- `agent-system/extensions/core/context/formats/return-metadata-file.md` - state the single-read invariant
- `agent-system/extensions/core/index-entries.json` - corrected `line_count` for the two edited entries (coupled generated surface)
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed `.claude/**` tree

**Verification**:
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/skill-base.sh agent-system/extensions/core/scripts/tests/test-skill-base-lifecycle.sh agent-system/extensions/core/context/contracts/route-verdict.md agent-system/extensions/core/context/formats/return-metadata-file.md agent-system/extensions/core/index-entries.json`
  is green — run post-redeploy, so its deployed-mirror-first resolution reads the landed fix.
- Under `/orchestrate`, the complete gate set is deferred to the orchestration close
  (`context/contracts/batch-gate-stage.md`); this phase's own in-dispatch obligation is the
  scoped touched-path check above, not an independent full-battery `verify-deploy.sh`
  invocation. A standalone, non-orchestrated run instead runs
  `bash .claude/scripts/verify-deploy.sh` in full here.
- The deployed-vs-source drift gate is clean only after `deploy-headless.sh` has run in this
  phase; no earlier phase asserts it.

## Testing & Validation

- [x] The off-set-verdict case in `test-skill-base-lifecycle.sh` is red before the
      `skill-base.sh` edit and green after it, with the red output recorded. *(completed)*
- [x] A valid, on-set verdict still forwards and is still recorded in
      `route_verdict`/`route_verdict_history`. *(completed)*
- [x] `test-update-task-status.sh` Case 21 (a-n) unchanged and green — the wrong-set rule was
      not weakened. *(completed)*
- [x] `test-route-verdict-vocabulary.sh` green — the shared library was not touched. *(completed)*
- [x] Post-redeploy scoped touched-path check green; the complete gate set is discharged at the
      orchestration close. *(completed: verify-touched.sh over the 5 touched paths -- 33 suites, 0 failed, 0 owed)*

## Artifacts & Outputs

The five source-store files enumerated in the two phases' `Files to modify` blocks, plus the
regenerated deployed `.claude/**` tree.

## Rollback/Contingency

Each phase commits independently, so reverting is a `git revert` of the owning commit followed
by `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree. No destructive
working-tree operation is required; if one becomes necessary, take a durable checkpoint first
per `context/contracts/recovery.md`'s rollback rung rather than a bare precautionary snapshot.
Reverting Phase 1 alone restores the current fatal coupling and removes the new coverage with it.
