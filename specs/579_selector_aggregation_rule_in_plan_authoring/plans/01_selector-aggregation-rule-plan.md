# Implementation Plan: Task #579

- **Task**: 579 - Record the selector's full-path-set aggregation rule in the Tier Justification authoring contract
- **Status**: [IMPLEMENTING]
- **Effort**: 1 hour
- **Dependencies**: 509 (completed), 564 (completed) -- both verified landed
- **Research Inputs**: specs/579_selector_aggregation_rule_in_plan_authoring/reports/01_selector-aggregation-rule-research.md
- **Artifacts**: plans/01_selector-aggregation-rule-plan.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: 6d152fd8f

## Overview

The task description carries three authoring-contract asks. Research established, and this plan
re-verified by direct read of the live source store, that asks (1) and (2) already landed in
`context/formats/plan-format.md` as a side effect of the
`fix_validateartifactsh_tier_justification_false_po` record's own contract-text phase. Only ask
(3) -- extending `agents/planner-agent.md`'s one-line tier-bullet pointer so it carries the
run-once-over-the-whole-set invocation rule rather than leaving it to be inferred -- remains a
genuine gap. The plan therefore makes exactly one substantive edit, in one file, and spends its
second phase verifying (not rewriting) the already-compliant `plan-format.md` text plus
discharging this task's own prescribed verification and redeploy.

### Premise Re-Validation (Carried-Figure Discipline)

Every carried figure the dispatch extracted was checked against live state. Results stated
explicitly, including where they only confirm the description:

- **CONFIRMED unchanged** -- `source_dir` resolution. `jq -r '.extensions.core.source_dir'
  .claude-extensions.json` yields `/home/benjamin/.config/nvim/agent-system/extensions/core`,
  and that directory exists. The source store is the edit target; the deployed `.claude/` tree
  is not.
- **CONFIRMED unchanged** -- ask (1)'s substance is already present. `plan-format.md`'s
  Verification Tiers section already reads "Run the selector ONCE over the phase's WHOLE `Files
  to modify` set, never once per path with the per-path results unioned by hand afterward",
  naming the single-multi-path-invocation reason explicitly.
- **CONFIRMED unchanged** -- ask (2)'s substance is already present, and already re-derived
  against the post-dependency compositional semantics. The `__FULL_SWEEP__` case bullet states
  the mixed-output rule ("the selector's output is a MIXED output ... the honest claim is a
  suite-list claim naming the real suites, never a sentinel claim") and spells out the three
  (a)/(b)/(c) sub-cases.
- **CONFIRMED unchanged** -- ask (3) is still open. `agents/planner-agent.md`'s tier bullet
  names the two narrowing mechanisms and the `__FULL_SWEEP__` honesty case, and says nothing
  about invocation shape. This is the one real gap.
- **STALE, corrected here** -- the description's claim that "suite_selection_select loops its
  arguments and returns the sentinel immediately on the first path `_ssl_resolve_one` cannot
  map, discarding suites already accumulated for earlier paths" no longer describes the live
  library. The live function accumulates compositionally: an unmappable path contributes the
  sentinel as one more member of the running union and the loop `continue`s, so earlier paths'
  real suites are not discarded. The plan is written against the live compositional behavior,
  not the quoted short-circuit behavior.
- **STALE, deliberately out of scope** -- the description cites
  `context/standards/shell-script-testing.md`'s stratum-3 statement as a canonical source for
  ask (1). That statement still reads "one unmappable path escalates everything", which
  describes the superseded short-circuit model and is now an inaccurate account of the live
  selector. Retargeting ask (1)'s citation there, as literally worded, would propagate incorrect
  guidance by reference. See Decisions.
- **REFUTED as stated, measured** -- the description presents
  `verify-deploy.sh --skip-slow --only-gate 3,4 <repo_root>` as the verification command without
  stating its outcome. Measured at starting commit `6d152fd8f`: gate 3 PASSES; gate 4 FAILS with
  exactly 1 unexempted occurrence, in `/home/benjamin/.config/nvim/.return-meta.json` (an
  untracked stray orchestrator runtime file at the repository root, not under either of this
  task's two files). The gate is therefore not green at the starting commit and this plan's
  criterion naming it is phrased baseline-relative rather than as an absolute clean pass.

### Research Integration

Research's central finding -- that the task's effective scope collapsed from three asks to one
because a dependency's own contract-text phase already discharged asks (1) and (2) -- is adopted
and independently re-verified above rather than taken on trust. Research's two scoping
recommendations are also adopted: keep `plan-format.md`'s accurate existing citation rather than
retargeting it to the now-stale `shell-script-testing.md`, and flag that staleness as a
separately-scoped follow-up instead of silently widening this task's declared two-file edit
surface.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context; no roadmap consultation
performed and no roadmap phases added.

## Goals & Non-Goals

**Goals**:
- Extend `agents/planner-agent.md`'s tier-bullet pointer so a planner reading only that file
  learns the run-once-over-the-whole-declared-path-set invocation rule.
- Verify, without editing, that `plan-format.md`'s measurement obligation and `__FULL_SWEEP__`
  case bullet still carry asks (1) and (2) at implementation time.
- Discharge the task's own prescribed verification (gates 3,4 from the repository root; a
  rule-compliance diff read-through; the selector self-check) and redeploy.

**Non-Goals**:
- No change to `scripts/validate-artifact.sh`, its warning text, or its pass/fail behavior.
- No change to `scripts/lib/suite-selection-lib.sh` or its PUBLIC API header.
- No change to `context/standards/shell-script-testing.md`, including its stale stratum-3
  statement -- recorded as a follow-up, not fixed here.
- No weakening of any tier, no relaxation of the measurement obligation, no new plan field.
- No edit to `plan-format.md`'s substantive prose: asks (1) and (2) are already satisfied there,
  and ask (1) explicitly forbids restating the mechanism a third time or forking its wording.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Implementer reads only the description's literal asks (1)-(3) and duplicates text already live in `plan-format.md`, forking its wording a second time | M | M | Phase 2 opens with a read-first verification step; Phase 1's task list scopes the only edit to `planner-agent.md` and states plainly that `plan-format.md` is read-only this round |
| Retargeting ask (1)'s citation to `shell-script-testing.md` as literally worded propagates the superseded discard/escalate model by reference | M | L | Decision recorded below; Phase 2 verifies the existing `suite-selection-lib.sh` citation is intact rather than changing it |
| Line numbers in the description and research drift before implementation | L | H | Every target is anchored by quoted text and section name; Phase 1 and Phase 2 both re-locate by grep, never by line number |
| The pre-existing gate-4 failure is misread as caused by this task's edits | M | M | Baseline measured and recorded above (1 occurrence, `.return-meta.json`, repo root); Phase 2's criterion is phrased as "baseline unchanged, no new occurrence under either edited file" |
| Pointer edit grows into a second full restatement of `plan-format.md`'s prose | L | M | Phase 1 constrains the addition to the existing one-sentence-pointer shape, by reference only |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

Phases within the same wave can execute in parallel.

### Phase 1: Carry the Invocation Rule in the Planner Tier-Bullet Pointer [COMPLETED]

**Goal**: A planner reading `agents/planner-agent.md` alone learns that the selector is run once
over the phase's whole declared `Files to modify` set, never once per path with results composed
by hand.

**Tasks**:
- [x] Re-locate the tier bullet by grep, not line number: search `agents/planner-agent.md` for
      the existing pointer sentence containing `the two narrowing mechanisms` and
      `the __FULL_SWEEP__ honesty case`. *(completed)*
- [x] Extend that existing one-line pointer with a short clause carrying the invocation rule --
      that the selector is run ONCE over the phase's whole declared `Files to modify` path set,
      never once per path with the per-path results composed by hand. Keep the addition inside
      the established one-sentence-pointer shape. *(completed)*
- [x] Keep the addition a pointer, not a second exposition: do not restate the mechanism, the
      mixed-output rule, or the (a)/(b)/(c) sub-cases that `plan-format.md` already owns; refer
      to that section for them, as the existing sentence already does. *(completed)*
- [x] Confirm the edit introduces no task-number reference and no record-versioning language
      (no "previously", "no longer", "formerly", "v1"/"v2", "supersedes"), since the file lands
      under `agent-system/**`. *(completed: verified via diff read-through)*
- [x] Leave `plan-format.md` untouched in this phase -- it is read-only this round. *(completed)*

**Timing**: 0.4 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: this phase changes exactly one file and extends exactly one existing
sentence, and `context/formats/plan-format.md` needs no edit at all because asks (1) and (2) are
already live there. The implementer confirms this before editing by grepping
`plan-format.md` for `ONCE over the phase` and for `MIXED output`; if BOTH match, the hypothesis
holds and `plan-format.md` stays read-only. If either has disappeared or been reworded away from
the invocation rule or the mixed-output rule, the hypothesis is refuted: stop, record the
divergence via `issue-record.sh`, and treat restoring that text as in-scope work for this task
rather than proceeding as if only the pointer were missing.

**Tier Justification**: measured by running `suite_selection_select` ONCE over this phase's whole
declared `Files to modify` set (the single path below), which returns
`test-plan-file-scope-harvest.sh`; that suite is the covering check, and no cheaper tier covers
the harvester's reading of this file's authoring-contract text.

**Files to modify**:
- `agent-system/extensions/core/agents/planner-agent.md` - extend the tier-bullet pointer with
  the run-once-over-the-whole-declared-path-set invocation rule

**Verification**:
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/agents/planner-agent.md`
  passes (resolves to `test-plan-file-scope-harvest.sh`).
- Grep confirms the extended pointer now contains the invocation rule and still names both
  narrowing mechanisms and the `__FULL_SWEEP__` honesty case.
- Diff read-through confirms no task-number reference and no record-versioning language.

---

### Phase 2: Verify the Already-Compliant Contract Text, Then Redeploy [COMPLETED]

**Goal**: Confirm `plan-format.md` still carries asks (1) and (2) with its accurate citation
intact, discharge this task's prescribed verification including the selector self-check, and
redeploy so the deployed tree matches the source store.

**Tasks**:
- [x] Read-through verification only, no edit: confirm `plan-format.md`'s measurement-obligation
      paragraph still carries the run-once-over-the-whole-set rule, and that its `__FULL_SWEEP__`
      case bullet still carries the mixed-output rule and the three (a)/(b)/(c) sub-cases.
      *(completed: both anchors confirmed present, unedited)*
- [x] Confirm that paragraph's citation still points at `scripts/lib/suite-selection-lib.sh`'s
      PUBLIC API header and has not been retargeted to
      `context/standards/shell-script-testing.md`. Both files exist and were read at planning
      time; if the citation has been retargeted since, restore the
      `suite-selection-lib.sh` target and record the divergence via `issue-record.sh`.
      *(completed: citation still targets suite-selection-lib.sh, no retargeting needed)*
- [x] Run `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
      with `TARGET` the repository root holding both a deployed `.claude/` tree and the
      `agent-system` source store -- never `<source_dir>`, which has no `.claude/` subdirectory
      and fails at gate0 before gate selection is consulted. *(completed: gate 3 PASS, gate 4 at baseline)*
- [x] Compare gate 4's output against the recorded baseline rather than expecting a clean pass:
      1 pre-existing unexempted occurrence, in `.return-meta.json` at the repository root, at
      starting commit `6d152fd8f`. *(completed: confirmed exactly 1 occurrence, same file, unchanged)*
- [x] Diff read-through of the edited file for the task-reference and record-versioning rules.
      *(completed: no task-number reference, no record-versioning language)*
- [x] Self-check this task's own subject matter: confirm this plan validates with 0 Tier
      Justification warnings under
      `bash .claude/scripts/validate-artifact.sh specs/579_selector_aggregation_rule_in_plan_authoring/plans/01_selector-aggregation-rule-plan.md plan`.
      *(completed: 0 warnings)*
- [x] Redeploy via `deploy-headless.sh` and confirm the deployed copy of
      `agents/planner-agent.md` matches the source-store copy. *(completed: diff confirms match)*
- [x] Record, as a follow-up recommendation rather than an edit here, that
      `context/standards/shell-script-testing.md`'s stratum-3 statement still describes the
      superseded short-circuit model and needs correcting to the compositional
      union-with-floor-sentinel behavior. *(completed: recorded in summary Follow-ups)*

**Timing**: 0.6 hours

**Depends on**: 1

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed tree

**Verification**:
- Gate 3 passes.
- Gate 4 is at exactly its recorded baseline -- 1 pre-existing occurrence in `.return-meta.json`
  at the repository root -- with no new occurrence under `agents/planner-agent.md` or
  `context/formats/plan-format.md`. An absolute clean pass is not the criterion, because the
  gate was already failing at the starting commit for an unrelated stray file.
- `validate-artifact.sh` reports 0 Tier Justification warnings for this plan.
- The deployed `.claude/agents/planner-agent.md` matches the source-store copy after redeploy.
- Under `/orchestrate`, the complete gate set is not invoked independently here; it is deferred
  by name to the orchestration close, which owns the once-per-invocation full battery.

---

## Testing & Validation

- [ ] `verify-touched.sh` passes for the edited source-store path.
- [ ] Gate 3 passes; gate 4 matches the recorded baseline with no newly attributable occurrence.
- [ ] This plan validates with 0 Tier Justification warnings.
- [ ] Deployed and source-store copies of `agents/planner-agent.md` agree after redeploy.
- [ ] No task-number reference and no record-versioning language under `agent-system/**`.

## Artifacts & Outputs

- Edited `agent-system/extensions/core/agents/planner-agent.md` (tier-bullet pointer extended).
- Regenerated deployed `.claude/` tree.
- A recorded follow-up recommendation covering `shell-script-testing.md`'s stale stratum-3
  statement.

## Decisions

- **Keep `plan-format.md`'s existing citation; do not retarget it.** Ask (1) asked that the
  invocation rule cite `shell-script-testing.md`'s canonical statement. That statement was
  verified at planning time to still describe the superseded short-circuit model, while the live
  selector is compositional. The existing citation to `suite-selection-lib.sh`'s PUBLIC API
  header satisfies ask (1)'s actual intent -- cite an accurate canonical source rather than fork
  the wording -- and is the correct target given the two candidates' current state. This is a
  planning judgment call on known-accurate evidence, not an open question.
- **Scope the only edit to `agents/planner-agent.md`.** Asks (1) and (2) are already live and
  ask (4) requires keeping every word of the existing obligation intact, so re-editing
  `plan-format.md` would risk exactly the duplicate-restatement ask (1) forbids.
- **Two phases rather than one.** A single-phase plan's only phase is its final phase and
  carries no `Tier Justification` line, which would make this task's own prescribed selector
  self-check vacuous. A guidance amendment about composing a Tier Justification by running the
  selector once over the full path set should itself carry a measured Tier Justification; the
  non-final Phase 1 provides one.
- **`shell-script-testing.md`'s staleness is a follow-up, not scope creep.** It sits outside the
  declared `file_scope` and outside both this record's and its dependency's non-goal boundaries.

## Rollback/Contingency

The change is a single-sentence markdown extension in one source-store file. To revert: restore
`agent-system/extensions/core/agents/planner-agent.md` from the starting commit `6d152fd8f` and
re-run `deploy-headless.sh` to regenerate the deployed tree. No executable surface, schema, or
state file is touched, so no data migration or state repair is involved. If the Phase 1 Scope
Hypothesis is refuted (either `plan-format.md` anchor missing), stop before editing and re-plan
rather than rolling forward.
