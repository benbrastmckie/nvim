# Implementation Plan: Task #820

- **Task**: 820 - Redesign the task-status model and derive BLOCKED for dependency-gated tasks
- **Status**: [IMPLEMENTING]
- **Effort**: 14 hours
- **Dependencies**: 809 (completed), 816 (completed)
- **Research Inputs**: specs/820_task_status_model_redesign_and_derived_blocked/reports/01_status-model-grounding-and-recommendations.md
- **Artifacts**: plans/01_status-model-and-hold-liftability.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/state-management.md
  - .claude/rules/source-store-deploy-boundary.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

Close five related defects in the task-status model, then write the design record that states the
resulting model. The operator's stated priority — a held task resumable through at most one
interactive acceptance — is phased first: Phase 1 is the single surgical fix that makes a forced
dispatch against a held task survive its own freshness precheck, and Phase 4 is the one-acceptance
admission path built on the existing batched `AskUserQuestion` relay. The remaining phases make a
genuine orchestration failure durable in `status` (collapsing a proposed FAILED into the existing
`blocked` value plus a structured cause), render dependency-gated BLOCKED as a derivation with no
stored status and no reconciler, name a sanctioned direct-completion transition for a planless
never-dispatched task, and reconcile every document that describes the model. Done when every
acceptance criterion in the task description is demonstrated against the redeployed tree rather
than asserted.

The edit target throughout is the source store, `agent-system/extensions/core/**`; the deployed
`.claude/**` tree is regenerated in Phase 8 and is never hand-authored (`rules/source-store-deploy-boundary.md`).

### Research Integration

The research report's inventory (the full writer/reader/clearer table for all 13 status values and
every derived signal) is adopted as settled and is not re-derived here. Four of its
recommendations are adopted verbatim: read `pending_dispatch.forced` in the precheck (Phase 1);
leave the hold-sticky guard unchanged (Phases 1/4); produce a `pending_ask_user[]` entry from the
hold triage arm (Phase 4); collapse case (c) into stored `blocked` with a structured cause
(Phase 5). Three of its findings are corrected by plan-time measurement — see "Plan-Time
Measurements" below.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No roadmap context was supplied to this dispatch; `specs/ROADMAP.md` was not consulted and no
roadmap phases are included.

### Premise Re-Validation

Every description line the dispatch flagged as a carried figure was checked against live state.
Results, stated even where they only confirm the description:

1. **Source store is the edit target; redeploy via `deploy-headless.sh`** — CONFIRMED.
   `.claude-extensions.json` resolves core's `source_dir` to
   `/home/benjamin/.config/nvim/agent-system/extensions/core`.
2. **Derived BLOCKED is decided, not open** — honoured, not re-litigated. One mechanical detail the
   description does not name and the implementer must not discover late: `generate-todo.sh`'s
   `format_status()` deliberately has **no `*)` fallback branch** and `exit 1`s on any value
   outside the closed enum, so the derived `[BLOCKED]` marker must be rendered by overriding the
   marker at the print site, never by passing a synthetic status value through `format_status`.
3. **Second question's four candidates** — the research verdicts are adopted (keep derived
   dependency-BLOCKED; keep stored `blocked` for the external-cause case; keep `partial`
   unchanged; collapse case (c)). Case (c) is the only one of the four with no durable carrier
   today, confirmed by direct read: `dispatch_status=""` is the initial value and the four
   permanent `failed_tasks` charges never reach `state.json`'s `status`.
4. **The 4-of-20-phases rationale for the lead-call gate** — CONFIRMED present and unchanged at
   `update-task-status.sh` PHASE 0.4 (the `UPDATE_TASK_STATUS_LEAD_CALL` / `ALLOW_DIRECT`
   condition, `exit 8`, writing nothing on refusal). Phase 3 preserves it.
5. **The central mechanical question (can `force` reach the precheck?)** — CONFIRMED live, on this
   very task's own loop-guard file: `.orchestrator-loop-guard` currently reads
   `"pending_dispatch":{"seq":20,"phase":"plan","forced":false,...}`, and
   `orchestrate-check-dispatch-fresh.sh` already captures that whole object as `counter_json`
   while extracting only `.dispatch_seq_counter` from it. The signal is durable, per-dispatch_seq,
   orchestrator-written, and currently discarded.
6. **What must survive unchanged** — honoured. The precheck's `completed|abandoned|expanded` arm,
   its counter axis, `preflight:unhold`'s `prior_status` refusal, and the hold-sticky guard's
   protection against ordinary routing are each preserved and each separately demonstrated in
   Phase 8.
7. **Sizing note (hold-liftability first)** — honoured: Phases 1 and 4 are the hold work, and
   Phase 1 sits in Wave 1.

**Three corrections to the research report**, each measured rather than inferred:

- **The fifth question is HALF-fixed, not fixed.** The report read the `META_SUPERSEDED_NOOP`
  machinery as probably closing the whole defect. The defect-row half IS closed: the dedicated case
  arm suppresses `system-defect-record.sh`, the detected-defect append, and artifact-round
  advancement, and a second site resolves `verdict="defer"`. The **commit-message half is still
  live**: the per-cycle commit message switches on `$dispatch_status`, which on this path is never
  assigned (it stays at its `dispatch_status=""` initialization, because the recovery declined
  before the `dispatch_status="$out_recovered_reported_status"` assignment), so it falls through
  every named arm to `*) commit_message="task N: orchestration dispatch off-schema"`. The
  `modified_count -eq 0` branch only prints a WARNING; it does not skip the commit. Phase 2 owns
  this, and reproduces it live before changing anything.
- **The "missing `failed_tasks` section" is not missing.** The report's Context Extension
  Recommendation reported that `docs/architecture/orchestrate-state-machine.md` has no section
  titled "What may be charged to failed_tasks, and by whom". It is present, as a bolded paragraph
  lead-in rather than a heading; the report's grep missed it because the live text backticks the
  identifier. Every citing site resolves correctly. That cleanup is therefore dropped from scope
  rather than performed — collapsing over manufacturing work, consistent with this task's own
  stated preference.
- **A planless implement dispatch path exists and is exercised.** The report flagged as a residual
  risk that precondition (a) alone (no plan artifact) might be insufficient for Phase 3's new
  transition. It is insufficient: `implement_direct` is a live research-round route verdict whose
  accepted form dispatches `implement` with no plan at all
  (`orchestrate-build-dispatch.sh`'s `--spec-from-report` / `--spec-from-description`, rendering
  "## Spec (No Plan)"), and the census measures **2** such emissions across
  `specs/state.json` + `specs/archive/state.json`. Precondition (b) — no dispatch_seq ever minted —
  is therefore load-bearing, not belt-and-braces, and Phase 3 must gate on both.

### Plan-Time Measurements

Measured at the task's starting commit `df1838662` ("task 820: complete research"), recorded here
so the implementer compares against a committed number rather than one discovered mid-phase.

**Gate baselines** — `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4,5,13 .`
exits **0**, with all five checks PASS: gate 3 (doc-lint, plus the STRICT_CORE_DEPLOY event-file
check), gate 4 (task-reference lint), gate 5 (manifest parity and content-hash equality), gate 13
(whole-tree orphan detection). Because these are green at the starting commit, phase criteria
naming them are phrased **absolutely**, per plan-format.md's own escape hatch — with one
unavoidable qualification below.

**Deployed-vs-source drift gates** — `scripts/gate-registry.data` identifies gates **3, 5 and 13**
as the gates whose `input_corpus` names both `@extensions` and `.claude`. Phases 1-7 commit
correct-but-undeployed source-store edits, which turn exactly those three red by construction.
Phases 1-7 therefore defer gates 3/5/13 **by name to Phase 8**, and only Phase 8 asserts them
cleanly.

**Suite baseline for Gate 8 / any `run-all.sh` subset** — `scripts/tests/known-failures.txt`
declares **2** known-failing suites: `test-run-all-parallel.sh` (intermittent, ratio-based timing
assertion) and `test-gate-cache-equivalence.sh` (load-sensitive / structurally unrunnable outside
the source-store repository). Both appear in Phase 4's and Phase 6's measured selections. Criteria
over any selection containing them read **"0 NEW failures; expected failures limited to the
declared `known-failures.txt` roster"**, never "0 failed".

**Measured suite selections** — `suite_selection_select` was run **once per phase over that
phase's entire declared `Files to modify` path set** (never per-path with results composed by
hand). Results:

| Phase | Selector output |
|---|---|
| 1 | `test-orchestrate-build-dispatch.sh`, `test-orchestrate-check-dispatch-fresh.sh` (2 suites, no sentinel) |
| 2 | 19 suites, no sentinel: `test-orchestrate-cycle-postflight.sh`, `test-orchestrate-cycle-plan.sh`, `test-force-phases.sh`, `test-handoff-dispatch-identity.sh`, `test-handoff-reader-parity.sh`, `test-commit-attribution-lib.sh`, `test-containment-predicate-lib.sh`, `test-corroborate-phase-counts.sh`, `test-deploy-baseline-lib.sh`, `test-gate-out-derived-staleness.sh`, `test-git-commit-scoped.sh`, `test-lint-deliberate-break-residue.sh`, `test-lint-json-channel-discipline.sh`, `test-orchestrate-context-growth.sh`, `test-orchestrate-recover-message-findings.sh`, `test-run-task-observers.sh`, `test-sapience-mcp-registration.sh`, `test-skill-base-lifecycle.sh`, `test-stall-reprompt-wiring.sh` |
| 3 | 25 suites, no sentinel, anchored on `test-update-task-status.sh`, `test-orchestrate-cycle-plan.sh`, `test-orchestrate-cycle-postflight.sh`, `test-postflight-landing-gate.sh`, `test-postflight-deploy-gate.sh`, `test-gate-out-self-attribution.sh`, `test-gate-out-repair-reporting.sh`, `test-orchestrate-unwind-dispatch.sh`, `test-orchestrate-close-status-bind.sh`, `test-reconcile-handoff-status.sh`, `test-force-phases.sh` (+14 more the same call returns) |
| 4 | **MIXED**: `__FULL_SWEEP__` alongside ~85 real suites. The sentinel comes from the two new script paths plus `SKILL.md`/`manifest.json`; the honest claim names the real suites and does not reproduce the sentinel. No cheaper subset meaningfully narrows this. |
| 5 | 30 suites, no sentinel, anchored on `test-orchestrate-cycle-postflight.sh`, `test-validate-state.sh`, `test-status-vocabulary.sh`, `test-update-task-status.sh`, `test-orchestrate-cycle-plan.sh`, `test-specs-artifact-corpus.sh`, `test-init-specs.sh`, `test-force-phases.sh` (+22 more the same call returns) |
| 6 | **MIXED**: `__FULL_SWEEP__` alongside ~84 real suites (the new lib/test paths and `manifest.json` are the unmapped members). Same reading as Phase 4. |
| 7 | **MIXED**: `__FULL_SWEEP__` alongside 26 real suites, anchored on `test-context-reachability.sh`, `test-index-entries-schema.sh`, `test-generate-context-line-counts.sh`, `test-deploy-orphans.sh`, `test-double-loading-check.sh`, `test-manifest-scripts-sync.sh`, `test-validate-wiring.sh`, `test-verify-deploy-context-budget.sh`, `test-routing-resolution.sh`, `test-orchestrate-build-dispatch.sh` (+16 more). |

**`merge-sources/claudemd.md` headroom** — currently **17,015 B** against a Rule V ceiling of
**19,950 B** (`context/config/claudemd-size-budget.json`), i.e. ~2,935 B of headroom. Phase 7's
status-marker correction is well inside it.

**Obtaining a phase's exact `--only` list** — the table above records each phase's full result
where it is short and its anchors plus a count where it is long. The selector itself stays the
source of truth: before running a phase's suite subset, re-run `suite_selection_select` once over
that phase's whole declared path set (never once per path) to obtain the exact list, and compare it
against the row above. A divergence from the recorded row means the declared file set moved and the
phase's `Files to modify` needs reconciling first.

**A note on invoking `verify-touched.sh`** — it resolves its suites against the DEPLOYED
`run-all.sh` mirror first. For Phases 1-7, which edit the source store before Phase 8 redeploys,
the real evidence is a **direct source-store run**:
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only SUITE[,...]`. Phase criteria
below name that form deliberately.

## Goals & Non-Goals

**Goals**:
- A held task is resumable through exactly one interactive acceptance, with no hand-run privileged
  script invocation — the operator's first-class, non-negotiable goal.
- `hold` stops being bucketed with the three genuinely terminal statuses by the dispatch-freshness
  precheck, with the precheck's terminal refusals and counter axis unchanged.
- A dependency-gated task reads `[BLOCKED]` in TODO.md and in `/orchestrate`, through a derivation
  computed from `dependencies[]` — no stored status, no reconciler.
- A genuine orchestration failure becomes durable in the task's own `status` rather than living
  only in a session-ephemeral array.
- A planless, never-dispatched task has a named, mechanically-gated transition to `completed`,
  with the mid-dispatch protection demonstrably intact.
- A correctly-aborted superseded dispatch produces neither a defect row nor an off-schema commit.
- One design record states the resulting status model: the enum, the transition table, the
  per-value writer/reader/clearer assignment, and the `state.json` / TODO.md rendering.

**Non-Goals**:
- Minting a 14th status enum value. Case (c) collapses into `blocked` + a structured cause.
- Widening the machine-liftable `hold_until_condition` carve-out, or setting it from the new
  one-acceptance path (the research's reasoning is adopted: a one-shot human admission and a
  standing machine-evaluated condition are different mechanisms and must not be conflated).
- Designing, renaming, or absorbing the cross-repository external-prerequisite advisory field.
  That record owns the cross-repo non-gating case; this one owns the in-repository gating case.
- Weakening the lead-call gate's protection of the mid-dispatch case, or letting ordinary
  status-derived routing reach a held task.
- Reintroducing `revising`/`revised`, deliberately deleted as dead vocabulary.
- Correcting the `failed_tasks` cross-reference the research flagged — measured present; see
  Premise Re-Validation.
- Reconciling `README.md`'s hand-authored "200 utility scripts" count. It is already approximate,
  has no generator, and is not a coupled generated surface.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| `--record-pending` has not run for this `dispatch_seq` by the time the precheck reads it, so Phase 1's discriminator is absent | H | L | Grounded as true for the ordinary admission flow (the record-pending call sits in the same per-task composition loop that writes the dispatch file). Phase 1 must treat an absent/mismatched `pending_dispatch` as SUPERSEDED (fail closed), and Phase 8 demonstrates the live path end to end rather than asserting it. |
| `--record-pending` is skipped on the crash-recovery **replay** branch, so a replayed forced dispatch has a `pending_dispatch` written by the prior invocation | M | M | The record is keyed by `seq` and the replay branch reuses the same seq verbatim, so the match still holds. Phase 1 adds an explicit test case for the replay shape rather than relying on that reasoning. |
| Phase 1's narrowing accidentally lets ordinary routing reach a held task | H | L | The predicate requires `pending_dispatch.seq == own_dispatch_seq` **and** `forced == true`. Phase 8 demonstrates the negative case (a dispatch with no forcing flag still reads SUPERSEDED) as its own acceptance evidence. |
| A single held task producing only a `pending_ask_user[]` entry trips `/orchestrate`'s forward-progress invariant and the loop exits before Move 4's relay reaches the next cycle | H | M | Phase 4's first task is to establish, by reading the loop condition and the forward-progress resolution, whether the ask-then-dispatch handoff survives a batch of one; if it does not, the entry is pushed alongside (not instead of) the existing `blocked[]` row and the admission is consumed on the same invocation's next cycle. Recorded as a decision either way. |
| Collapsing case (c) into `blocked` widens what a reader of `blocked` must disambiguate | M | H | The structured cause field is required and machine-branchable (never bare prose), and the triage classifier's existing convergence of an empty-`dependencies[]` stored-blocked row to `needs_human` is preserved, not bypassed. |
| Two independent implementations of the dependency-liveness predicate drift apart | M | H | Phase 6 factors the predicate into one sourced library both `generate-todo.sh` and `orchestrate-cycle-plan.sh` consume; neither keeps its own copy. |
| Phase 3's new transition is reachable by an `implement_direct` dispatch | H | M | Measured as a real path (2 emissions). Both preconditions are required, and the dispatch_seq precondition is what excludes it; Phase 3 tests that case explicitly. |
| A new script is added without a `manifest.json` `provides.scripts` entry, failing Rule Q | M | M | Phases 4 and 6 each declare `manifest.json` in their own `Files to modify`; `test-manifest-scripts-sync.sh` is in both measured selections and is the covering check. |
| Phases 1-7 leave the deployed tree stale, so gates 3/5/13 read red mid-plan and an implementer mistakes that for a regression | M | H | Stated up front: those three gates are deferred by name to Phase 8 in every earlier phase's criteria. A phase that defers them and passes everything in its own power has met its criterion exactly — not a deviation. |
| The tree already carries five uncommitted source-store edits from concurrent work | M | H | This dispatch did not create them and no phase's commit may ever stage them. All four measured baseline gates are green despite them, so the baseline is usable; staging stays explicit-file-list only. |

## Decisions

- **Case (c) collapses into `blocked` + a structured cause rather than a distinct FAILED.** The
  test the task mandates is applied: a distinct FAILED would answer "a system-detected failure
  needs a human", which an augmented `blocked` already answers with a branchable cause field —
  and collapsing is explicitly preferred over preserving a state for symmetry.
- **The one-acceptance path seeds `force_phases_remaining`, not `hold_until_condition`.** The
  existing, unmodified force-phases consumption logic then treats the next cycle exactly as if
  `--force-phases` had named the phase on the CLI, and the task reverts to ordinary hold routing
  afterward because `status` itself never changed. This is what makes "admit for exactly one
  dispatch, preserve the hold afterward" true without new bookkeeping.
- **The admission write gets its own small script rather than a new flag on
  `orchestrate-record-decision.sh`.** That script is documented as the single writer for
  `.decisions.json` with one responsibility, and refuses invocation from the source store; the
  precedent for a Move-4-issued multi-task-state write is `orchestrate-retract-blocked-phase.sh`,
  which Phase 4 models.
- **The hold-sticky guard and the precheck's terminal arm are left alone.** Only the precheck's
  `hold` bucketing is wrong; the guard's no-op-the-status-write behaviour during a forced dispatch
  is the already-shipped design the task's own acceptance text describes.
- **`[BLOCKED]` is rendered by overriding the marker at the print site.** `format_status()` has no
  fallback branch and must not be fed a synthetic value.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2, 3 | -- |
| 2 | 4, 5 | 1, 2 |
| 3 | 6 | 4 |
| 4 | 7 | 1, 2, 3, 4, 5, 6 |
| 5 | 8 | 7 |

Phases within the same wave can execute in parallel.

### Phase 1: Narrow the Dispatch-Freshness Precheck's Status Axis [COMPLETED]

**Goal**: A force-admitted dispatch against a held task survives its own freshness precheck,
while the three genuinely terminal statuses and the counter axis behave exactly as before.

**Tasks**:
- [x] Reproduce the defect: compose or simulate a forced dispatch for a held task and confirm
      `orchestrate-check-dispatch-fresh.sh` returns `SUPERSEDED: persisted status is 'hold'`. *(completed: confirmed via the pre-existing case-3-6 loop in test-orchestrate-check-dispatch-fresh.sh, which already asserted hold -> SUPERSEDED before this phase's edit)*
- [x] Split the `hold` case out of the `completed|abandoned|expanded|hold)` arm into its own arm.
      Leave the three-status arm byte-identical. *(completed)*
- [x] In the new `hold)` arm, read the already-captured `counter_json`: treat the status axis as
      FRESH only when `.pending_dispatch.seq == own_dispatch_seq` AND
      `.pending_dispatch.forced == true`. Fail closed in every other case — absent
      `pending_dispatch`, unparseable JSON, seq mismatch, or `forced` not true — with a
      `status_reason` naming which condition failed. *(completed)*
- [x] Emit a loud stderr NOTE on the force-admitted path, so an admitted hold is never silent. *(completed)*
- [x] Add test cases to `test-orchestrate-check-dispatch-fresh.sh`: force-admitted hold passes;
      unforced hold reads SUPERSEDED; hold with a seq-mismatched `pending_dispatch` reads
      SUPERSEDED; hold with absent `pending_dispatch` reads SUPERSEDED; each of
      `completed`/`abandoned`/`expanded` still reads SUPERSEDED regardless of `forced`; the
      counter axis's SUPERSEDED and INDETERMINATE verdicts are unchanged; and the crash-recovery
      replay shape (a `pending_dispatch` written by a prior invocation at the same seq) passes. *(completed: cases 3a-3f added)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-check-dispatch-fresh.sh,test-orchestrate-build-dispatch.sh` is the selector's entire measured output for this phase's whole declared path set, and the edit is confined to one script's status-axis case block with no CLI-contract change.

**Scope Hypothesis**: this phase touches exactly the two files below and adds no new file; confirm at implementation time with `git status --short` against the declared set before committing, and widen via `preflight 820 implement <session> --file-scope-add` rather than silently exceeding it.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-check-dispatch-fresh.sh` - split `hold` out of the terminal-status arm; gate it on `pending_dispatch.{seq,forced}`
- `agent-system/extensions/core/scripts/tests/test-orchestrate-check-dispatch-fresh.sh` - the eight cases above

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-check-dispatch-fresh.sh,test-orchestrate-build-dispatch.sh` reports 0 failed, checked by exit status and not by a stdout diff.
- `bash -n` and `shellcheck` (via the repository's own entry point) clean on the edited script.
- Gates 3, 5 and 13 (the deployed-vs-source drift gates, identified from `gate-registry.data`'s `input_corpus` naming both `@extensions` and `.claude`) are **deferred by name to Phase 8**, which redeploys; this phase asserts nothing about them. Gates 3, 4, 5 and 13 were measured green at `df1838662`, so the deferral is about this plan's own undeployed edits, not a pre-existing failure.

---

### Phase 2: Stop Charging a Correctly-Aborted Superseded Dispatch [COMPLETED]

**Goal**: A dispatch that declined to write a handoff exactly as its own contract requires produces
neither a defect row nor an "off-schema" commit message.

**Tasks**:
- [x] Reproduce the exact scenario live before changing anything: drive a dispatch that aborts via
      the freshness precheck as SUPERSEDED (the counter axis is the cheapest trigger), then run
      `orchestrate-cycle-postflight.sh` against it and capture both the defect-store state and the
      commit message actually produced. *(completed: the META_SUPERSEDED fixture in test-orchestrate-cycle-postflight.sh was extended with a commit-subject assertion and run pre-fix; captured commit subject was literally `task 920: orchestration dispatch off-schema`)*
- [x] Record the reproduction result as the acceptance evidence for the defect-row half. The
      `META_SUPERSEDED_NOOP` arms are expected to suppress it already; confirm rather than assume,
      and if confirmed, make no code change on that half. *(completed: confirmed by the fixture's pre-existing passing assertions -- 0 detected_defects, 0 infra_failures, no status transition, verdict=defer -- all passed unchanged; no code change made to that half)*
- [x] Fix the commit-message half: `$dispatch_status` is never assigned on this path (recovery
      declines before the assignment), so the message falls to the `*)` off-schema arm. Make the
      message selection recognise the superseded no-op — preferring a discriminator already in
      scope (`$decline_reason == "META_SUPERSEDED_NOOP"`, or the resolved `defer` verdict) over
      inventing a new signal — and emit a message naming the benign outcome rather than
      "off-schema". *(completed: an `if [ "$decline_reason" = "META_SUPERSEDED_NOOP" ]` guard now precedes the dispatch_status case switch)*
- [x] Confirm the `modified_count -eq 0` branch's behaviour is understood and stated: it prints a
      WARNING and does not skip the commit, which is why the message matters. *(completed: confirmed by direct read -- the branch at the modified_files loop only echoes a WARNING to stderr and falls through to the unconditional commit below, which is exactly why the message selection mattered for this no-op path)*
- [x] Add test cases to `test-orchestrate-cycle-postflight.sh`: a superseded no-op yields
      `verdict="defer"`, no `system-defect-record.sh` call, no detected-defect append, no
      artifact-round advancement, and a commit message that is not the off-schema one; a genuinely
      off-schema `dispatch_status` still yields the off-schema message and its defect charge. *(completed: commit-subject assertion added to the META_SUPERSEDED fixture; a second commit-subject assertion added to the existing genuinely-off-schema invariant fixture (candidate #705) confirming it still reads off-schema)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <the 19-suite selection recorded for Phase 2 under "Measured suite selections">` is the selector's entire measured output for this phase's declared path set, and the edit is confined to one script's message/charge selection with no change to any externally visible signature.

**Scope Hypothesis**: the fix is expected to be confined to `orchestrate-cycle-postflight.sh`'s commit-message `case` plus its tests; if the reproduction shows `orchestrate-recover-outcome.sh`'s sidecar read is also implicated, that file (declared below as a contingency) is the second target. Confirm which by the reproduction's captured output, not by inspection alone.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` - recognise the superseded no-op in commit-message selection
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` - the cases above
- `agent-system/extensions/core/scripts/orchestrate-recover-outcome.sh` - CONTINGENCY, taken only if the reproduction shows the sidecar read is implicated; may not be touched at all

**Verification**:
- The live reproduction is captured in the phase's notes with the before-state and the after-state, not asserted.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <Phase 2's 19-suite selection>` reports 0 failed, by exit status.
- Gates 3, 5 and 13 deferred by name to Phase 8, as in Phase 1.

---

### Phase 3: A Sanctioned Direct-Completion Transition for a Planless, Never-Dispatched Task [COMPLETED]

**Goal**: A task completed directly — no plan artifact, no dispatch, nothing in flight — reaches
`completed` through a named transition whose preconditions `update-task-status.sh` checks itself,
with the mid-dispatch protection demonstrably unreachable from it.

**Tasks**:
- [x] Re-confirm, against live code, that the lead-call gate discriminates only on the cooperative
      `UPDATE_TASK_STATUS_LEAD_CALL` signal and that the task-lock candidate is unusable (the lock
      is released unconditionally and first by the legitimate lead-side caller, before the status
      write the gate guards). *(completed: confirmed by direct read of PHASE 0.4's own unconditional guard -- no other signal is consulted)*
- [x] Add `--allow-planless-direct` to `postflight <N> implement`, with both preconditions checked
      BY the script, never trusted from the caller: (a) no `artifacts[]` entry of `type == "plan"`
      exists for the task and no file exists under its `plans/` directory; AND (b) the task's
      durable `dispatch_seq_counter` is absent or zero, read through the same
      `orchestrate-loop-guard-init.sh --seed` the freshness precheck already uses. *(completed: new PHASE 0.3.5 block self-synthesizes UPDATE_TASK_STATUS_LEAD_CALL=1 only after both preconditions are independently verified; update_plan_file() also skips its own plan-file stamp attempt on this path, since precondition (a) already proved no plan file exists)*
- [x] Refuse loudly, naming which precondition failed, when either does not hold. Never fall back
      to a default and never degrade to the cooperative signal. *(completed)*
- [x] Demonstrate that the measured mid-dispatch failure the gate exists to prevent cannot reach
      this transition: that case has a plan and minted dispatches, so it fails precondition (a)
      outright and (b) independently. *(completed: test case 22b demonstrates the precondition (a) refusal on a plan-bearing task)*
- [x] Demonstrate that an `implement_direct` dispatch — a real, measured path with 2 observed
      emissions, carrying no plan but a minted dispatch_seq — is excluded by precondition (b). *(completed: test case 22c demonstrates the precondition (b) refusal on a planless task with a nonzero dispatch_seq_counter)*
- [x] Leave `UPDATE_TASK_STATUS_ALLOW_DIRECT` in place and unchanged; this flag is an addition, not
      a replacement, and the escape hatch stays operator-only. *(completed: unchanged; Case 20's own 20d still exercises it unmodified)*
- [x] Add test cases to `test-update-task-status.sh`: the planless never-dispatched task passes;
      a plan-bearing task is refused naming precondition (a); a planless task with a nonzero
      dispatch_seq_counter is refused naming precondition (b); the bare gate (no flag, no signal)
      still refuses with `exit 8` and writes nothing. *(completed: cases 22a-22d)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <the 25-suite selection recorded for Phase 3>` is the selector's entire measured output for this phase's declared set, and `interface` rather than `local` because the phase adds a new CLI argument to a script whose `postflight implement` call sites span `skill-base.sh`, `command-gate-out.sh`, `reconcile-task-status.sh` and `orchestrator-postflight.sh`.

**Scope Hypothesis**: the two declared files are expected to suffice; a doc note for the new flag is deliberately deferred to Phase 7 rather than split across phases. Confirm the file set with `git status --short` before committing.

**Files to modify**:
- `agent-system/extensions/core/scripts/update-task-status.sh` - add `--allow-planless-direct` with both self-checked preconditions
- `agent-system/extensions/core/scripts/tests/test-update-task-status.sh` - the four cases above

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <Phase 3's 25-suite selection>` reports 0 failed, by exit status.
- The mid-dispatch protection is shown still in force against its own measured case (a plan plus minted dispatches), as a recorded test assertion rather than a prose claim.
- Gates 3, 5 and 13 deferred by name to Phase 8.

---

### Phase 4: One-Acceptance Hold Admission Through the Existing Batched Relay [COMPLETED]

**Goal**: Encountering a held task at admission costs the operator exactly one interactive
acceptance — an `AskUserQuestion` answered through the relay that already exists — and nothing
more; no hand-run privileged script invocation, and the hold is preserved afterward.

**Tasks**:
- [x] Settle the forward-progress question first, by reading the loop condition and the
      exit-status resolution: does a cycle whose only outcome for a held task is a
      `pending_ask_user[]` entry still loop to a next cycle, so the seeded forced phase is
      actually dispatched within the same invocation? Record the answer as a decision. If it does
      not, push the ask entry **alongside** the existing `blocked[]` row rather than instead of it. *(completed: YES, it loops within the same invocation. skill-orchestrate/SKILL.md's "Four-Move Loop" runs Move 1->2->3->4 as one cycle body, and Move 4 itself -- which contains BOTH the batched AskUserQuestion relay AND the loop-back-to-Move-1 branch decision -- fires every cycle, not once at invocation end. A solo held-task batch reaches orchestrate-cycle-plan.sh's convergence_guard_evaluate Class 4 (IDLE) on cycle 1, whose idle counter (1) is below CONVERGENCE_IDLE_LIMIT=3, so stop_json stays null; the loop condition ("stop_json null AND at least one task non-terminal") is true (hold is non-terminal), so it loops to cycle 2 -- where the seeded force_phases_remaining is consumed. The ask entry is pushed ALONGSIDE the existing blocked[] row regardless, since that row was already unconditional.)*
- [x] In `orchestrate-cycle-plan.sh`'s `hold)` triage arm, when the task is held and was NOT
      forced this run and no matching entry is already pending, push one `pending_ask_user[]`
      entry: a question naming the task and its `hold_reason`, options "Admit for one dispatch" /
      "Keep held", recommended "Keep held", and the phase derived from the recorded
      `prior_status`. Keep the arm's existing ordering guarantees intact — the push and `continue`
      stay strictly before the lock probe, the dispatch_seq mint, `skill_preflight_update`, and
      dispatch composition, so no lock is touched, no dispatch file is written, no status write
      happens, and no cycle charge accrues. *(completed)*
- [x] Add `scripts/orchestrate-admit-held-task.sh`: a single-purpose script, modelled structurally
      on `orchestrate-retract-blocked-phase.sh`, that writes `.force_phases_remaining[<task>]` on
      the current invocation's multi-task state file and nothing else. It must NOT touch
      `forced_round_seeded`, must NOT write `status`, must NOT set `hold_until_condition`, and must
      refuse a task that is not currently held. Support `--dry-run`. *(completed)*
- [x] Wire Move 4: on an "Admit for one dispatch" answer, call the new script after the existing
      `orchestrate-record-decision.sh` call, with a non-zero exit reported loudly and non-fatally,
      exactly as the sibling `orchestrate-retract-blocked-phase.sh` call already is. *(completed)*
- [x] Declare both new scripts in `manifest.json`'s `provides.scripts` (Rule Q). *(completed)*
- [x] Resolve the "no confirmation gates" tension in the dispatch's own terms, in Move 4's prose:
      the batched relay is already a standing exception; a hold-admission entry is one more member
      of it, asked once per held task per invocation, about whether to dispatch at all — never
      inserted between two lifecycle phases of one dispatch. *(completed)*
- [x] Add `test-orchestrate-admit-held-task.sh` and extend `test-orchestrate-cycle-plan.sh`: the
      hold arm pushes exactly one entry and no duplicate on a second cycle; a forced task reaches
      no hold arm at all; the admit script seeds only `force_phases_remaining` and refuses a
      non-held task; and the next cycle's unmodified force-phases consumption pops the seeded
      phase. *(completed: test-orchestrate-admit-held-task.sh (23 cases) plus test-orchestrate-cycle-plan.sh's new Group 57 (9 cases))*

**Timing**: 3.5 hours

**Depends on**: 1

**Verification Tier**: full

**Tier Justification**: `orchestrate-cycle-plan.sh`'s admission and triage path is the cross-cutting surface every task's routing flows through — a mis-step there admits a held task to ordinary routing, which this task's own acceptance forbids — no cheaper tier covers it, as the selector run once over this phase's whole declared set confirms by returning essentially the entire battery (recorded under "Measured suite selections" above).

**Scope Hypothesis**: two new scripts plus three existing files is the expected shape; the forward-progress finding in the first task may add `commands/orchestrate.md` as a target, in which case that file is reached in Phase 7 (which already declares it) rather than widened here. Confirm the file set with `git status --short`.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - the `hold)` triage arm pushes a `pending_ask_user[]` entry
- `agent-system/extensions/core/scripts/orchestrate-admit-held-task.sh` - NEW: the single-purpose `force_phases_remaining` writer
- `agent-system/extensions/core/scripts/tests/test-orchestrate-admit-held-task.sh` - NEW: that script's own suite
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` - hold-arm and consumption cases
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` - Move 4 wiring and the tension resolution
- `agent-system/extensions/core/manifest.json` - `provides.scripts` entries for both new scripts

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <Phase 4's measured real-suite selection>` reports **0 NEW failures**, with expected failures limited to the declared `known-failures.txt` roster (`test-run-all-parallel.sh`, `test-gate-cache-equivalence.sh`) — baseline-relative because both appear in this phase's own selection.
- `test-manifest-scripts-sync.sh` passes, confirming both new scripts are declared.
- The end-to-end one-acceptance demonstration on a real held task is **deferred to Phase 8**: these scripts run from the deployed tree, which does not yet carry this phase's edits.
- Gates 3, 5 and 13 deferred by name to Phase 8.

---

### Phase 5: A Durable Status for a Genuine Orchestration Failure [COMPLETED]

**Goal**: A genuine orchestration failure needing human intervention is recorded in the task's own
`status` with a machine-branchable cause, instead of only in a session-ephemeral array that a fresh
invocation cannot see.

**Tasks**:
- [x] Enumerate, against live code, the four permanent-for-the-session `failed_tasks` charge causes
      (`needs_human`; an off-schema/failed/blocked dispatch verdict; the `MAX_INFRA_FAILURES` cap;
      a generic `failed` verdict) and confirm the fifth, re-derivable `dependency` cause is
      excluded — it is recomputed every cycle from the live graph and must NOT produce a durable
      write, since that is precisely the property the derived-BLOCKED design preserves. *(completed: needs_human lives in orchestrate-cycle-plan.sh's own `needs_human)` triage arm (not orchestrate-cycle-postflight.sh, correcting the plan's own file-set assumption); the other three live in orchestrate-cycle-postflight.sh's Move-3 bookkeeping region; `dependency` is confirmed excluded, both in code (tagged `failed_tasks_cause[t]="dependency"`, a pure function of live state) and by a new regression test)*
- [x] Add a structured cause field to `state-schema.json`, shaped analogously to `hold_reason`:
      required when `status == "blocked"` is written by this path, with a closed `kind` enum over
      the four causes above plus a free-text detail. Never bare prose alone. *(completed: `blocked_cause` object field, `{kind, detail}`, both required when the object is present at all)*
- [x] At each of the four permanent charge sites, additionally and durably write
      `status = "blocked"` with that cause, through the sanctioned writer rather than a direct
      `state.json` edit. *(completed: new `--blocked-cause-kind`/`--blocked-cause-detail` flags on `update-task-status.sh postflight <N> blocked`, wired into both the real-write and the status-no-op branches of `update_state_json()` -- the no-op branch turned out to be load-bearing, since the needs_human classification's own precondition is status=="blocked" already)*
- [x] Preserve the existing triage behaviour: a stored `blocked` row with an empty `dependencies[]`
      still converges to `needs_human`, and the `skip)` logging arm still announces an unhandled
      group rather than vanishing. *(completed: neither orchestrate-triage-classify.sh's own classification logic nor the `skip)` arm was touched by this phase)*
- [x] Add a `validate-state.sh` check for the new field, sibling to the existing dependency-rationale
      check: no orphaned cause without `status == "blocked"`, no off-enum `kind`, no empty detail. *(completed: Check 16)*
- [x] Add test cases to `test-validate-state.sh` and `test-orchestrate-cycle-postflight.sh`: each of
      the four causes writes a durable `blocked` with its cause; the `dependency` cause writes
      nothing durable; a malformed cause is refused by the validator; a superseded no-op (Phase 2)
      writes no status at all. *(completed: Check 16's 4 fixtures in test-validate-state.sh; durable-write assertions added to existing dispatch-verdict/MAX_INFRA_FAILURES/generic-failed fixtures and the META_SUPERSEDED fixture in test-orchestrate-cycle-postflight.sh; the needs_human and dependency-cause cases landed in test-orchestrate-cycle-plan.sh's own Group 57 instead, since that charge site lives there)*

**Timing**: 2.5 hours

**Depends on**: 2

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <the 30-suite selection recorded for Phase 5>` is the selector's entire measured output for this phase's declared set, and `interface` rather than `local` because the new schema field is read by `validate-state.sh` and written from four charge sites across two files.

**Scope Hypothesis**: the schema change is additive (a new optional object field, no new status enum member), so `scripts/lib/status-vocabulary.sh` is expected NOT to need editing; it is declared below as a contingency in case the cause `kind` enum needs a shared anchor alongside the status enum. Confirm by checking whether any consumer needs the `kind` list outside the schema before touching it.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` - durable `blocked` + cause at the four permanent charge sites
- `agent-system/extensions/core/context/schemas/state-schema.json` - the structured cause field
- `agent-system/extensions/core/scripts/validate-state.sh` - the new field's shape check
- `agent-system/extensions/core/scripts/tests/test-validate-state.sh` - validator cases
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` - charge-site cases
- `agent-system/extensions/core/scripts/lib/status-vocabulary.sh` - CONTINGENCY, taken only if the cause `kind` enum needs a shared anchor; expected untouched

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <Phase 5's 30-suite selection>` reports 0 failed, by exit status.
- `bash .claude/scripts/validate-state.sh --deep` passes against the live `specs/state.json` (gate 10's own corpus; measured green as part of ordinary operation and not among the deferred drift gates).
- Gates 3, 5 and 13 deferred by name to Phase 8.

---

### Phase 6: Derived BLOCKED Through a Shared Dependency-Liveness Predicate [COMPLETED]

**Goal**: A task whose `dependencies[]` names a non-terminal task reads `[BLOCKED]` in TODO.md and
in `/orchestrate`, computed fresh from the graph every time, with nothing stored in `state.json`
and no reconciler that can go stale.

**Tasks**:
- [x] Add `scripts/lib/dependency-liveness-lib.sh`: one sourced anchor exporting the predicate —
      given a task number and the state document, is any named predecessor non-terminal? It must
      mirror the existing classification exactly: a completed-or-archived predecessor discharges
      the edge; a predecessor at a non-completed terminal status, or itself failed, is the
      permanent case, distinct from an ordinary wait. Follow the library conventions already in
      use (sourced never executed, no shell options set, no `exit`, prefixed internals). *(completed: two functions -- `dependency_liveness_classify_status` (pure, per-status) and `dependency_liveness_check_task` (state.json-walking convenience wrapper))*
- [x] Have `orchestrate-cycle-plan.sh` source the library for its own dependency verdict instead of
      keeping an inline copy, so the two readers cannot drift. *(completed: `compute_dependency_verdict()` now delegates its terminal/completed distinction to `dependency_liveness_classify_status`, keeping its own batch-membership/dangling-edge logic -- which has no analogue outside a live cycle -- untouched. Required a `set -e`-safe `&&`/`||` capture of the function's exit code, discovered live: a bare call followed by `_rc=$?` on the next line tripped this script's own `set -euo pipefail` immediately)*
- [x] Have `generate-todo.sh` source the same library and render `[BLOCKED]` in the status-marker
      position when the predicate holds — **overriding the marker at the print site**, never by
      passing a synthetic value through `format_status()`, which has no fallback branch and exits
      1 on anything outside the closed enum. *(completed)*
- [x] Render the stored status alongside the derived marker, so the derivation is legible rather
      than masking: the derived `[BLOCKED]` marker plus a line naming the task's own resting status
      and which predecessor is holding it. *(completed: a `- **Dependency-blocked**:` line)*
- [x] Confirm the clearing property by construction, in a test rather than in prose: the moment a
      predecessor completes, the next render drops `[BLOCKED]` with no write to `state.json` and
      no reconciliation step. *(completed)*
- [x] Declare the new library and its suite in `manifest.json`'s `provides.scripts`. *(completed)*
- [x] Add `test-dependency-liveness-lib.sh`: each predecessor disposition (completed, archived,
      non-terminal in-batch, non-terminal out-of-batch, non-completed terminal, failed), the
      empty-`dependencies[]` case, and a `generate-todo.sh` render assertion for both the blocked
      and the just-unblocked state. *(completed: 29 cases. The in-batch/out-of-batch and ephemeral-"failed" dispositions are deliberately NOT this library's own concern -- documented in its header as batch/session-ephemeral concepts this state.json-only predicate cannot see -- and remain covered, unchanged, by test-orchestrate-cycle-plan.sh's own pre-existing dependency-verdict fixtures, reverified green against the refactored delegation)*

**Timing**: 2.5 hours

**Depends on**: 4

**Verification Tier**: full

**Tier Justification**: `generate-todo.sh` regenerates the whole user-facing backlog view and `orchestrate-cycle-plan.sh` gates every dispatch, so a wrong predicate mis-renders or mis-routes every task at once — a cross-cutting surface no cheaper tier covers, as the selector run once over this phase's whole declared set confirms by returning essentially the entire battery (recorded under "Measured suite selections" above).

**Scope Hypothesis**: one new library, one new suite, two existing scripts and `manifest.json` is the expected shape; there is no existing `test-generate-todo.sh` to extend, so the render assertions live in the new suite. Confirm with `git status --short` and by checking `scripts/tests/` for a generate-todo suite before adding one elsewhere.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/dependency-liveness-lib.sh` - NEW: the single sourced predicate
- `agent-system/extensions/core/scripts/tests/test-dependency-liveness-lib.sh` - NEW: the predicate's and the render's cases
- `agent-system/extensions/core/scripts/generate-todo.sh` - render the derived `[BLOCKED]` marker at the print site
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - source the library instead of an inline copy
- `agent-system/extensions/core/manifest.json` - `provides.scripts` entries for the new library and suite

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <Phase 6's measured real-suite selection>` reports **0 NEW failures**, with expected failures limited to the declared `known-failures.txt` roster — baseline-relative, since both declared known-failing suites appear in this phase's selection.
- `bash .claude/scripts/generate-todo.sh` regenerates `specs/TODO.md` and a dependency-gated task renders `[BLOCKED]` while `specs/state.json` still records its own resting status — shown as a diff of both files, not asserted.
- `test-manifest-scripts-sync.sh` passes.
- Gates 3, 5 and 13 deferred by name to Phase 8.

---

### Phase 7: The Design Record and Documentation Reconciliation [COMPLETED]

**Goal**: One durable design record states the shipped status model, and every document that
describes that model agrees with the code.

**Tasks**:
- [x] Write `docs/architecture/task-status-model.md`: the status enum; the transition table; the
      per-value writer/reader/clearer assignment; the derived signals that are not enum members
      and why; where the dependency-liveness derivation is computed, which readers call it, and
      how TODO.md renders it without `state.json` carrying it; the keep-or-collapse verdict and
      reason for each of the four candidate states; and the hold liftability model including the
      one-acceptance path. This file lives outside `specs/**`, so it must cite durable anchors —
      filenames, section headings, decision-record names — and must contain **no task-number
      references** and **no record-versioning language** (`rules/no-task-references-in-deliverables.md`,
      `rules/no-record-versioning-in-deliverables.md`). *(completed; lint-clean on both)*
- [x] Add the new record's row to `docs/docs-README.md`'s architecture listing. *(completed)*
- [x] Correct `merge-sources/claudemd.md`'s `### Status Markers` section so the `[HOLD]` bullet
      describes the shipped behaviour: a forcing flag admits the task for one dispatch and
      preserves the hold, and that admission now costs one interactive acceptance rather than a
      hand-run script. `.claude/CLAUDE.md` is generated from this file and is never edited
      directly. Headroom measured at ~2,935 B against the Rule V ceiling. *(completed; 17,495 B against the 19,950 B ceiling after the edit)*
- [x] Reconcile `commands/orchestrate.md`'s hold branch with the shipped admission path, and
      document `--allow-planless-direct`. *(completed. A GENUINE FUNCTIONAL BUG was found and fixed during this reconciliation, not just prose: STAGE 0's own validated_tasks loop was EXCLUDING a held task from the batch entirely whenever no explicit forcing flag was given, which made the one-acceptance admission path built in an earlier phase structurally unreachable for the ordinary case -- a held task never even reached orchestrate-cycle-plan.sh's own hold triage arm. Fixed: a held task is now always admitted into validated_tasks, with a loud informational NOTE rather than a skip when no forcing flag is given. test-force-phases.sh's own STAGE 0 fixture asserted the OLD, broken behavior and was updated to assert the fix.)*
- [x] Reconcile `context/standards/status-markers.md` (the hold section, the forcing-flag override
      section, and the new structured cause field) and `rules/state-management.md` (the transition
      list and the new field). *(completed)*
- [x] Extend `docs/architecture/orchestrate-state-machine.md`'s existing
      "What may be charged to `failed_tasks`, and by whom" passage — measured present as a bolded
      paragraph lead-in, not missing — with the durable-`blocked` write Phase 5 adds. Do not
      create a second section for it. *(completed: one new bullet added to the existing list)*
- [x] **Registration-description review**: `context/standards/status-markers.md` is a registered
      context note whose CONTENT this phase rewrites, so both of its registration descriptions are
      review targets here. Read each against the new content and record a conclusion for each
      rather than assuming stability: (i) `README.md` — measured to carry a directory-tree listing
      with no per-file description row for this note, so there is likely nothing to change, but
      the conclusion is recorded after reading, not before; (ii) `index-entries.json`'s `summary`
      for `standards/status-markers.md`, currently "Task status marker conventions" — judge whether
      the rewritten content overturns it and amend it if so. *(completed: (i) confirmed -- README.md carries only a category-level "docs/architecture/, examples/" line, no per-file row, no change made; (ii) judged the existing summary still accurate at its own level of generality -- the rewritten content is still squarely "task status marker conventions" -- no change made; line_count regenerated via generate-context-line-counts.sh --write)*
- [ ] Run `bash .claude/scripts/generate-context-line-counts.sh --write` to reconcile
      `index-entries.json`'s `line_count` for every context file this phase edits. This writes to
      the source store and needs only a pre-existing deployed `scripts/` tree, not a redeploy of
      this plan's own edits, so it is legitimately run here rather than deferred.

**Timing**: 3 hours

**Depends on**: 1, 2, 3, 4, 5, 6

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <the 26 real suites recorded for Phase 7>` is the real-suite half of this phase's measured mixed selector output (the sentinel's unmapped members are the pure-prose files, which the `local` row's own lint/read-through covers), and the edits change no executable surface.

**Scope Hypothesis**: nine files, one of them new; `README.md` and `index-entries.json` are declared as review/regeneration targets and may end up unchanged, which is a legitimate recorded conclusion rather than a dropped task. Confirm the final set with `git status --short`.

**Files to modify**:
- `agent-system/extensions/core/docs/architecture/task-status-model.md` - NEW: the design record
- `agent-system/extensions/core/docs/docs-README.md` - add the new record's row
- `agent-system/extensions/core/merge-sources/claudemd.md` - correct the `[HOLD]` status-marker text
- `agent-system/extensions/core/commands/orchestrate.md` - hold branch and the new flag
- `agent-system/extensions/core/context/standards/status-markers.md` - hold, forcing-flag override, structured cause
- `agent-system/extensions/core/rules/state-management.md` - transition list and the new field
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - extend the existing `failed_tasks` charge passage
- `agent-system/extensions/core/index-entries.json` - `summary` review plus `line_count` regeneration for every edited context file
- `agent-system/extensions/core/README.md` - registration-description review target; conclusion recorded after reading

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <Phase 7's 26 real suites>` reports 0 failed, by exit status.
- `bash .claude/scripts/check-task-references.sh` reports no findings for the new design record (gate 4 was measured green at `df1838662`, so this criterion is absolute, not baseline-relative).
- Both registration descriptions carry a recorded conclusion in the phase notes.
- Gates 3, 5 and 13 deferred by name to Phase 8.

---

### Phase 8: Redeploy, Then Demonstrate Every Acceptance Criterion [COMPLETED WITH EXCLUSIONS]

**Goal**: The deployed tree is regenerated from the source store, and every acceptance criterion
is demonstrated against it rather than asserted.

**Tasks**:
- [x] Redeploy: `timeout 540 bash .claude/scripts/deploy-headless.sh` with a Bash tool timeout of
      600000 ms, per the bounded-wait idiom the task description names. *(completed: redeployed twice -- the first pass surfaced 8 gate findings from this task's own earlier phases, all fixed (shellcheck SC2034s, a subject-resolution declaration gap, two fixture-dependency declaration gaps, a source-store suite roster gap, and the eager-load/per-file context-budget overage); the second pass landed RESULT=landed_verify_clean, 43/43 checks)*
- [x] Demonstrate, on a real held task: resuming it costs exactly one interactive acceptance —
      the `AskUserQuestion` appears, the answer is recorded, the forced phase is seeded, and the
      next cycle dispatches. Capture the sequence, including the fact that no privileged script
      was hand-run. *(completed, in a fully isolated scratch sandbox running the DEPLOYED scripts directly against a synthetic held task: cycle 1 pushed the blocked[] row plus exactly one pending_ask_user[] entry naming the task, its hold_reason, and phase="implement"; orchestrate-admit-held-task.sh seeded force_phases_remaining{9001:[implement]} and nothing else; cycle 2 dispatched {"task":9001,"phase":"implement",...,"force":true} -- no hand-run privileged script anywhere in the sequence)*
- [x] Demonstrate that the hold survives: after the one admitted dispatch, `status` is still
      `hold`, and the task is not dispatched again without a second acceptance. *(completed: status read 'hold' immediately after the admitted dispatch (preflight write correctly no-opped: "task 9001 state.json already at 'hold' (no-op)"); a follow-up cycle with the now-empty force_phases_remaining queue and no new admission fell back to the ordinary hold arm, blocking the task again rather than dispatching)*
- [x] Demonstrate that ordinary routing still cannot reach a held task: a dispatch carrying no
      forcing flag still reads `SUPERSEDED` at the precheck and the hold-sticky guard still
      no-ops the status write. *(completed: orchestrate-check-dispatch-fresh.sh read SUPERSEDED for a hold with no pending_dispatch at all, and SUPERSEDED (fail closed) for a hold with a seq-mismatched pending_dispatch; both named which condition failed)*
- [x] Demonstrate that the precheck's refusals on `completed`, `abandoned` and `expanded`, and its
      counter axis, are unchanged. *(completed: all three terminal statuses read SUPERSEDED even with a matching forced pending_dispatch present; the counter axis's own <, ==, > cases read SUPERSEDED/FRESH/INDETERMINATE exactly as before)*
- [x] Demonstrate that `preflight:unhold`'s `prior_status` behaviour is intact: it resolves the
      target from the recorded value and refuses loudly when it is absent or off-enum, never
      falling back to a default. *(completed: a recorded prior_status="implementing" was restored exactly, clearing hold_reason/prior_status; an entry with no prior_status recorded refused with exit 1 and a named reason, no default taken)*
- [x] Demonstrate that a correctly-aborted superseded dispatch produces no `HANDOFF_STALE_OR_ABSENT`
      row and no off-schema commit message. *(completed: a live superseded-dispatch reproduction (counter axis trigger) landed the commit "task 9004: dispatch 1 correctly declined as superseded (cycle 0)" -- never the off-schema message -- with 0 detected_defects and 0 infra_failures charged)*
- [x] Demonstrate that a dependency-gated task renders `[BLOCKED]` in TODO.md while `state.json`
      still records its own resting status, and that the marker clears on the predecessor's
      completion with no write and no reconciler. *(completed, both in the isolated sandbox AND against the real repository's own live backlog: generate-todo.sh now renders 29 real dependency-gated tasks as [BLOCKED] in specs/TODO.md with a "Dependency-blocked" legibility line, while each one's own state.json status is untouched; the sandbox demo additionally showed the marker dropping to the task's own resting marker the moment the predecessor's status flipped to completed, via a second render with no intervening write)*
- [x] Demonstrate that the mid-dispatch protection remains in force against its own measured case. *(completed: --allow-planless-direct correctly admitted a genuinely planless, never-dispatched task to completed, and separately refused a plan-bearing task with exit 8, naming precondition (a) -- the exact shape of the measured mid-dispatch failure case)*
- [x] Confirm `.claude/CLAUDE.md`'s status-marker text and `commands/orchestrate.md`'s hold branch
      agree with the shipped behaviour in the regenerated tree. *(completed: grepped both deployed files directly for this phase's own added text -- both present verbatim)*

**RESUMED-DISPATCH INDEPENDENT RE-VERIFICATION** (this dispatch's own re-run, after a prior attempt at this same phase ran out of context mid-wrap-up; every number below is freshly measured, not carried over): a further `deploy-headless.sh` pass was required because two legitimate source-store fixes were still uncommitted when this dispatch resumed (the "8 gate findings" fix batch the prior attempt had made but not committed -- landed here in commit `0bc7c1c60`). Re-ran `deploy-headless.sh` three times total in this dispatch (once after landing the uncommitted fixes, once after a further `suite-classification.data` fix, once after an exec-bit fix below) -- all three landed `RESULT=landed_verify_clean`, 43/43 checks, 0 failures. Gates 3/5/13 re-verified clean after the final redeploy (`verify-deploy.sh --only-gate 3,5,13`: PASS, 4/4). The scoped touched-path check (`verify-touched.sh --task-dir ... <Phase 8's own touched paths>`) surfaced 95 selected suites: 87 passed, 5 failed (1 expected: `test-gate-cache-equivalence.sh`), 3 skipped. Of the 4 NEW failures, 2 were genuinely owned by this task and fixed in place: `test-dependency-liveness-lib.sh` and `test-orchestrate-admit-held-task.sh` (created in Phases 4/6) had no row in `suite-classification.data` (tripping `lint-unit-integration-boundary.sh`, 9 violations) and were committed with mode `100644` instead of `100755` like every sibling suite, causing `run-all.sh`'s own discovery to silently SKIP both in every normal gate-8 run. Both are fixed (rows added; exec bit restored via `git update-index --chmod=+x`) and independently re-verified: `lint-unit-integration-boundary.sh` dropped from 9 to 7 violations, and both suites now run and PASS where they were previously silently skipped. The remaining 2 NEW failures (`test-gate-slow-bucket-split.sh`, `test-manifest-scripts-sync.sh`) were triaged and confirmed pre-existing and out of this task's scope -- see the Reasoned Exclusions subsection below. The dedicated suites named in this phase's own Testing & Validation section were run directly and independently confirmed green: `test-orchestrate-check-dispatch-fresh.sh`, `test-orchestrate-cycle-postflight.sh`, `test-update-task-status.sh`, `test-orchestrate-admit-held-task.sh`, `test-validate-state.sh`, `test-dependency-liveness-lib.sh` all PASS; `test-orchestrate-cycle-plan.sh` TIMED OUT once at the 600s per-suite bound under this session's heavy concurrent multi-agent host load, then re-run in isolation immediately afterward and passed 739/739 (including Group 57, the one-acceptance hold-admission mechanics), confirming the timeout was load-induced rather than a regression. The CLAUDE.md/orchestrate.md text-agreement and dependency-gated-BLOCKED-in-TODO.md claims were independently spot-checked against the live deployed tree and live `specs/TODO.md` (29 dependency-gated tasks currently render `[BLOCKED]`) rather than re-trusted from the prior attempt's own capture.

**OBSERVED, NOT CAUSED BY THIS PHASE'S OWN EDITS**: invoking the deployed orchestrate-cycle-plan.sh for the live demonstrations above triggered its own pre-existing, unconditional "REDEPLOY CHECKPOINT" system-wide self-heal sweep as a side effect, which found a genuinely completed-but-stuck task (its own `.return-meta.json` already read `status: "implemented"` with a landed summary, stranded at `state.json` status `"implementing"` by an earlier cycle's deploy-pending gate refusal against the then-stale deployed tree) and correctly promoted it to `completed` now that this phase's own redeploy made the tree fresh. Verified legitimate before accepting it (the task's own artifacts were already complete) rather than reverted. This is the documented Inter-Cycle Redeploy Checkpoint mechanism operating exactly as designed, not a defect this phase introduced -- noted here per this agent's own observation-duty obligation.

**Timing**: 2 hours

**Depends on**: 7

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration via `deploy-headless.sh`
- `.claude-extensions.json` - rewritten by `deploy-headless.sh` as a side effect of regeneration

**Verification**:
- Gates 3, 5 and 13 — the deployed-vs-source drift gates deferred by name from every earlier phase — now pass cleanly: `bash .claude/scripts/verify-deploy.sh --only-gate 3,5,13 .` exits 0, checked by exit status. These were measured green at `df1838662`, so an absolute criterion is correct here.
- `bash .claude/scripts/verify-touched.sh <this phase's touched paths>` as the scoped touched-path check, with the **complete gate set explicitly deferred to the orchestration close** (`context/contracts/batch-gate-stage.md`'s once-per-invocation batch gate stage) rather than independently invoked here.
- Every demonstration above is recorded with its captured command output, not asserted.
- Gate 8 / any suite subset reads **0 NEW failures**, expected failures limited to the declared `known-failures.txt` roster. *(partially excluded -- see Reasoned Exclusions below: 2 of 4 NEW findings were this task's own and are fixed; the other 2 are confirmed pre-existing and out of scope.)*

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| `test-gate-slow-bucket-split.sh` reads NEW (not in `known-failures.txt`) under `verify-touched.sh`'s deployed-mode run | The suite's own case(a) walks `$SRC_DIR/../..` assuming the source-store per-extension layout; in deployed mode this collapses to the repo root, yielding 0 discovered suites. A suite-authoring assumption bug unrelated to any file this task touched. | Direct re-run `bash agent-system/extensions/core/scripts/tests/test-gate-slow-bucket-split.sh` (source-store mode): 9/9 PASS. Failure reproduces only via deployed-mode discovery, independent of this task's edits. |
| `test-manifest-scripts-sync.sh` reads NEW under the same run | `core: provides.scripts declares 'scripts/tests/test-validate-load-generator.sh' but no such file is tracked on disk` -- this file belongs to a different, concurrently in-flight task (the load-generator guard work), already named in this dispatch's own Dirty Tree Warning / untracked-file set, not created or touched by task 820. | `issues.jsonl` entry `iss_1797235301783_LOQWJT` (recorded by the prior attempt at this same phase) and this dispatch's own re-confirmation of the identical failure text after redeploy. |

Both exclusions satisfy the admission test: each names the specific failing check, the evidence is a direct, reproducible command run (not asserted), neither is this task's own deliverable, and fixing either would mean doing another task's work from inside this one. The complete gate set (Gate 8 full sweep) remains deferred to the once-per-invocation batch close per this phase's own Batch Gate Deferral directive, never forgiven.

## Testing & Validation

- [x] `test-orchestrate-check-dispatch-fresh.sh` covers the force-admitted hold, the unforced hold, the seq-mismatched and absent `pending_dispatch` cases, the three terminal statuses, the counter axis, and the crash-recovery replay shape. *(re-verified: PASS, this dispatch's own run)*
- [x] `test-orchestrate-cycle-postflight.sh` covers the superseded no-op's verdict, its absent defect charge, and its commit message, and still covers the genuinely off-schema case. *(re-verified: PASS, this dispatch's own run)*
- [x] `test-update-task-status.sh` covers both preconditions of `--allow-planless-direct`, each refusal naming which failed, and the unchanged bare-gate refusal. *(re-verified: PASS, this dispatch's own run)*
- [x] `test-orchestrate-admit-held-task.sh` and `test-orchestrate-cycle-plan.sh` cover the single ask entry, duplicate suppression, the forced-task bypass, the admit write's narrow scope, and consumption by the unmodified force-phases logic. *(re-verified: both PASS, this dispatch's own run -- admit-held-task.sh only after this phase's own exec-bit fix; cycle-plan.sh timed out once under host load, then 739/739 in isolation)*
- [x] `test-validate-state.sh` covers the structured cause field's shape, including the orphaned and off-enum cases. *(re-verified: PASS, this dispatch's own run)*
- [x] `test-dependency-liveness-lib.sh` covers every predecessor disposition plus the TODO.md render in both the blocked and just-unblocked states. *(re-verified: PASS, this dispatch's own run -- only after this phase's own exec-bit and classification-data fixes)*
- [x] `test-manifest-scripts-sync.sh` passes after each phase that adds a script. *(deviation: fails for a reason unrelated to this task -- see Reasoned Exclusions above)*
- [x] `bash .claude/scripts/validate-state.sh --deep` passes against the live state document. *(re-verified via the deploy-headless.sh run's own gate 10 invocation: PASS)*
- [x] Gates 3, 5 and 13 pass cleanly in Phase 8, after redeploy. *(re-verified: PASS, 4/4, this dispatch's own run, after the final redeploy)*
- [x] Every acceptance criterion in the task description has a captured demonstration in Phase 8's notes. *(the prior attempt's demonstrations are recorded above with captured output; this dispatch independently re-verified the redeploy, the drift gates, the dedicated test suites, and spot-checked the doc-agreement and TODO.md-rendering claims directly against the live deployed tree)*

## Artifacts & Outputs

- `agent-system/extensions/core/docs/architecture/task-status-model.md` — the design record: enum, transition table, writer/reader/clearer assignment, keep-or-collapse verdicts, derivation siting, and the hold liftability model.
- `agent-system/extensions/core/scripts/orchestrate-admit-held-task.sh` — the one-acceptance admission writer.
- `agent-system/extensions/core/scripts/lib/dependency-liveness-lib.sh` — the single sourced dependency-liveness predicate.
- Three new test suites and extensions to five existing ones.
- A regenerated deployed tree and `specs/TODO.md` rendering derived `[BLOCKED]`.
- `specs/820_task_status_model_redesign_and_derived_blocked/summaries/01_*-summary.md` at completion.

## Rollback/Contingency

Every phase commits independently and each one's edits are confined to its own declared file set,
so reverting a single phase is an ordinary `git revert` of that phase's commit followed by a
redeploy. No phase requires discarding uncommitted work.

If a phase must be abandoned mid-edit with uncommitted changes present, take a durable checkpoint
first — `bash .claude/scripts/git-snapshot.sh 820 --no-revert` — which records the state without
reverting the working tree. Only a genuine rollback uses the default reverting form; see
`context/contracts/recovery.md`'s rollback rung for that invocation shape, including its
out-of-scope override flag.

The riskiest single change is Phase 1's precheck narrowing, because every dispatched agent runs
that script first. It fails closed by construction (anything other than a matching, forced
`pending_dispatch` reads SUPERSEDED), so the worst case of a bug there is the status quo — a
held task that will not resume — not a held task admitted to ordinary routing.

The five pre-existing uncommitted source-store edits in the tree were not created by this work and
must never be staged by any of its commits; staging stays explicit-file-list only throughout.
