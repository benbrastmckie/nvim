# Implementation Plan: Task #741

- **Task**: 741 - Hung dispatch classification and failed-task scope release
- **Status**: [IMPLEMENTING]
- **Effort**: 7 hours
- **Dependencies**: None
- **Research Inputs**: specs/741_hung_dispatch_classification_and_failed_task_scope_release/reports/01_hung-dispatch-and-scope-release.md
- **Artifacts**: plans/01_hung-dispatch-scope-release.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `e7c2d8f20` (`task 741: complete research`)

## Overview

Three loop-control defects in `/orchestrate`'s multi-task engine are fixed as narrow, additive
changes to machinery that already exists: (1) a dispatch the lead stops because its agent hung has
no documented classification, even though the receiving mechanism (`stranded_suspected` via
`dispatch-strand-probe.sh`) already works — so this is a documentation fix plus retiring a dead
error-category name, not a new subsystem; (2) a task charged to `failed_tasks` keeps claiming its
`file_scope` for the rest of the invocation, because `orchestrate-batch-admit.sh` has no
visibility into that array at all — fixed by threading the list in through a new flag and
excluding its members from the comparison set, plus making the convergence-guard stop message name
the actual blocker; (3) the in-batch `file_scope` tie-break is a pure ascending-task-number fold
that never consults `is_in_flight`, so a task mid-implementation loses to a merely-planned lower
number — fixed by making the fold's own visit order progress-aware while leaving the
self-modification and absent-`file_scope` tie-breakers' documented guarantees untouched.

Done when: all three behaviors are changed in the source store, each pinned by a test in the
existing suite for the script it touches, the two tie-breakers that share the changed fold are
pinned as UNCHANGED, and every contract document that states the old behavior is reconciled.

### Research Integration

Findings integrated from `reports/01_hung-dispatch-and-scope-release.md`:

- Defect 1's premise was narrowed by research: the classification mechanism exists and is already
  correctly gated (commit/heartbeat conjunction, one re-prompt, idempotent per `dispatch_seq`).
  What is missing is a sentence in `SKILL.md`'s Move 3, a negative indicator in
  `infra-failure-discrimination.md` ruling out `--transport-error true` for a self-initiated stop,
  and resolution of the dangling `delegation_hang` name. Phase 1 implements exactly that and
  builds no new mechanism.
- Defect 2's root cause: `orchestrate-batch-admit.sh`'s comparison set is filtered only by
  `state.json`'s `.status` via `is_terminal`, and `orchestrate-cycle-plan.sh` passes it only
  `--invocation-count`, `--session-id`, and optionally `--phase-map` — no `failed_tasks` list
  exists at that boundary. Research recommends remedy (a) (release the claim) as primary with
  remedy (b)'s message-naming folded in regardless; this plan does both (Phases 2-4).
- Defect 3's root cause: the in-batch deferral direction is `$other_num < $c` over a fold that
  visits `($cands | sort)`, and `is_in_flight` is computed in that same fold but read only on the
  `cross_batch` branch. Research warns the same ascending-first-match convention is documented as
  load-bearing for the self-modification and absent-`file_scope` tie-breakers; Phase 5 is designed
  so those two are structurally untouched (both designate a candidate by `min` over `$cands`,
  computed outside the fold).

### Premise Re-Validation

Per the dispatch's Carried-Figure Discipline obligation, every trigger-class claim in the task
description was checked against the research report and against live source-store state in this
dispatch. Results, stated explicitly including where the description is confirmed unchanged:

| Description claim | Verdict this dispatch |
|---|---|
| "No sanctioned classification exists" for a lead-stopped hang | CORRECTED (research, re-confirmed here): `dispatch-strand-probe.sh` exists and `skill-orchestrate/SKILL.md`'s Move 3 reads `stranded_suspected` into `pending_stall_reprompt[]`/`stall_ledger` with a `stall_reprompted[]` idempotency key. The gap is documentation, not mechanism. |
| "`error-handling.md` already names `delegation_hang`" | CONFIRMED and re-measured: exactly ONE occurrence in the whole source store, `rules/error-handling.md:11`. Nothing else references the string. |
| "observed: 86 minutes with no file write, commit, process or reply" | CARRIED-UNVERIFIED (source: task description). A past run's wall-clock observation; no on-disk record of that run was re-read. Nothing in this plan depends on the figure. |
| "The command contract says a failed task never blocks siblings in its own wave" | CONFIRMED verbatim at `commands/orchestrate.md:39` and `docs/guides/user-guide.md:409`. |
| Deferral reason text "file_scope overlap with non-terminal task #N (not in this batch)" | CONFIRMED: composed in `orchestrate-batch-admit.sh`'s `file_scope_collision` branch, with "not in this batch" selected by `collision_scope`. |
| "Two planned siblings were stranded this way with 18 cycles of budget unused" | CARRIED-UNVERIFIED (source: task description). Historical run accounting; the defect's mechanism is independently confirmed, so no figure is load-bearing here. |
| Convergence-guard message "names a tie-breaker defect, a deploy checkpoint or a session chain" | PARTIALLY CORRECTED (research, re-read verbatim here): the live message names an acquire-time lock conflict, an `orchestrate-build-dispatch.sh` failure, an identity-seq mismatch, the identical-dispatch halt, an H1 phase-selection refusal, an unresolvable project_name, and (as least likely) a tie-breaker defect. It mentions neither a deploy checkpoint nor a session chain at this call site. The substance of the gap — the message never names the failed task or its waiters — is CONFIRMED. |
| "ends the run after three consecutive zero-dispatch cycles" | CONFIRMED: `convergence_guard_evaluate()` fires at `new_counter -ge 3`. |
| "the task already at 5 of 20 implementation phases" was deferred | MECHANISM CONFIRMED (`is_in_flight` is never consulted on the in-batch branch; the direction filter is `$other_num < $c`). The 5-of-20 figure itself is CARRIED-UNVERIFIED (source: task description) and nothing here depends on it. |
| "no phase-progress field exists in `state.json`" (research claim) | CONFIRMED by re-measuring the union of `active_projects[]` keys in live `specs/state.json`: no `current_phase`, `phases_completed`, or equivalent. `status` is the only progress signal available, which is why Phase 5's preference key is `is_in_flight`. |

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context, and no roadmap phases are
included (`roadmap_flag` absent).

### Measured suite selection (baseline inputs, measured at the starting commit)

Measured at plan time by calling `suite_selection_select` ONCE per phase's whole
`Files to modify` path set (never once per path), at commit `e7c2d8f20`, against the deployed
`.claude/scripts/lib/suite-selection-lib.sh` — the same corpus `scripts/validate-artifact.sh`
resolves in this repository, so each phase's `**Tier Justification**:` list below is comparable
against the validator's own measurement rather than a different corpus's.

- Phase 1 set (5 paths): 33 real suites, plus `__FULL_SWEEP__` contributed by
  `context/patterns/infra-failure-discrimination.md`, which maps to no suite. Per the mixed-output
  rule the sentinel is not a claimable suite here, so Phase 1's justification names the 33 real
  suites and omits it.
- Phases 2 and 5 set (`orchestrate-batch-admit.sh` + its suite): 10 suites, no sentinel.
- Phases 3 and 4 set (`orchestrate-cycle-plan.sh` + its suite): 27 suites, no sentinel.
- Phase 6 set (4 paths, final phase, no justification owed): 20 suites, no sentinel.

Each list is reproduced in full in the phase's own `**Tier Justification**:` line (Phase 6, the
final phase, carries none by standard).

**Recorded baseline for the shell-suite gate at `e7c2d8f20`.** `scripts/tests/known-failures.txt`
carries exactly three rows at the starting commit: `test-run-all-parallel.sh` (intermittent),
`test-gate-cache-equivalence.sh` (load-sensitive), `test-double-loading-check.sh` (real-defect).
Only the third intersects any phase's selection above (Phase 1), and it was re-measured directly
at the starting commit and **PASSED** (16 passed / 0 failed) — so that manifest row is stale, not
a live failure this plan must work around. The per-suite green/red state of every other suite in
the three selections was NOT measured at plan time (cost), so each phase's criterion below is
phrased baseline-relative: no NEW failing suite relative to this recorded baseline. An
implementer meeting a first-run failure in a suite this task's own edits do not touch confirms
whether it is pre-existing by re-running that one suite from a detached worktree at `e7c2d8f20`
(never by reverting the working tree), records the finding, and treats it as baseline rather than
a regression only once that check confirms it.

## Goals & Non-Goals

**Goals**:
- State in `skill-orchestrate/SKILL.md`'s Move 3 how a dispatch the lead stops for an apparent
  hang is classified, and that `--transport-error true` is the WRONG flag for that case.
- Make the `delegation_hang` error-category name and the implemented mechanism agree.
- Release a `failed_tasks` member's `file_scope` claim for the remainder of the invocation, so a
  sibling overlapping it stops being deferred the moment the failed task can no longer run.
- Make the convergence-guard stop message name the task(s) the deferred tasks are actually
  waiting on, including a `failed_tasks` member, instead of only mechanism-level causes.
- Prefer an already-in-flight candidate over a not-yet-started one when two in-batch candidates
  overlap on a declared path.
- Pin each change, and pin the self-modification and absent-`file_scope` tie-breakers as
  UNCHANGED, in the existing suites.

**Non-Goals**:
- No new progress field in `state.json` (none exists; `status`/`is_in_flight` is the signal used).
- No change to `dispatch-strand-probe.sh`, to postflight's `stranded_suspected` computation, or to
  the one-re-prompt relay in Move 4 — all three already behave correctly for this trigger.
- No change to the `--transport-error` / `MAX_INFRA_FAILURES` path itself; only the documented
  boundary around it.
- No whole-tree regeneration phase. The deployed `.claude/` tree is already flagged stale for
  `core`; redeploy is `/orchestrate`'s own deploy-checkpoint step, not a phase here, so this plan
  declares no `__WHOLE_TREE__` claim.
- No retroactive repair of past runs' `failed_tasks` accounting.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Phase 5's change to the shared `$overlaps`/`$hit` fold regresses the self-modification or absent-`file_scope` tie-breaker | H | M | Both designate their candidate via `min` over `$cands`, computed OUTSIDE the fold, so a visit-order change cannot reach them; Phase 5 adds explicit tests asserting both are unchanged, and asserts stdout stays in input order (the fold already re-emits `$cands[]` in input order). |
| Phase 5's change alters the `whole_tree_claim` branch, which reuses `$hit` verbatim | M | H | Treated as an intended, documented consequence rather than a silent one: Phase 5 adds a test pinning the sentinel-collision direction under the new order, and Phase 6 documents it. If the test shows the direction change is undesirable there, scope the progress-aware order to non-sentinel overlaps only and pin that instead. |
| Releasing a failed task's scope claim changes observable scheduling (a previously-deferred sibling now dispatches mid-run) | M | H | This is the intended effect. Phase 2 greps for every consumer of the non-terminal comparison set before changing it, and the new flag is additive — omitting it reproduces today's behavior byte-for-byte, so every other caller is unaffected. |
| A forward-looking progress preference could defer BOTH candidates when the preferred one is itself deferred by another dimension (zero dispatch for the cycle) | H | M | Rejected that design. Phase 5 instead reorders the fold so the preferred candidate is folded FIRST and the existing "peer must itself read `decision == admit`" narrowing is preserved unchanged — a peer that is itself deferred cannot block anyone. |
| `orchestrate-cycle-plan.sh` is ~3400 lines and `orchestrate-batch-admit.sh` ~1170; a block edit could silently duplicate or drop a region | M | M | Small, unique-anchor `Edit` calls only, per `.claude/context/patterns/bounded-block-edit.md`; never a reconstruct-from-slices edit. |
| A sibling task is dispatched concurrently on this same tree (task 689, scope: `orchestrate-predispatch-review.sh` + its test) | M | M | Scopes are disjoint, but `test-orchestrate-predispatch-review.sh` IS in Phases 2/5's selected suite set: a failure there is checked against the sibling's in-flight edits before being treated as this task's regression, per the dispatch's territory note. |

## Decisions

- **Both remedies for defect 2, not one.** The description frames scope release and message
  attribution as alternatives; research found neither strictly dominant and recommended doing
  both. Scope release (Phases 2-3) removes the stranding at its source; message attribution
  (Phase 4) remains valuable for any future deferral whose blocker is not a `failed_tasks` member
  this fix covers, and is cheap because `defer_ledger` is already populated.
- **Fold reordering, not a forward-looking peer check, for defect 3.** A forward-looking rule
  ("let a higher-numbered in-flight peer block me") cannot consult that peer's own verdict, which
  has not been folded yet, so it can defer both candidates. Reordering the fold to visit in-flight
  candidates first keeps the existing admitted-set-only narrowing (`decision == "admit"` on an
  already-folded peer) intact and is therefore provably one-sided. Ties (both or neither in
  flight) fall back to ascending `project_number`, preserving today's determinism.
- **Documentation-only for defect 1.** Building a second classification path was rejected: the
  existing `stranded_suspected` relay already produces the right outcome for a lead-stopped hang
  because its signals are read from disk, git, and lock state rather than from the Agent call's
  return value. `delegation_hang` is repointed at that mechanism rather than deleted, so a reader
  following the error taxonomy lands on the real remedy.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3, 5 | 2 |
| 3 | 4 | 3 |
| 4 | 6 | 1, 4, 5 |

Phases within the same wave can execute in parallel.

### Phase 1: Document the lead-stopped hang classification and resolve `delegation_hang` [COMPLETED]

**Goal**: A lead that stops an apparently hung dispatch can read, in the three places it would
actually look, what to do: run postflight for that row as usual, read `stranded_suspected`, and
never set `--transport-error true` for a self-initiated stop.

**Tasks**:
- [x] In `skills/skill-orchestrate/SKILL.md`'s Move 3, immediately after the existing
      "**After ALL Agent calls from Move 2 complete** (never interleaved with dispatch)" line,
      add a short paragraph stating: a dispatch the lead itself STOPS because it appears hung is
      processed by this same loop, unchanged — `dispatch-strand-probe.sh`'s signals are read from
      disk, git, and lock state, not from the Agent call's return value, so postflight produces
      the same `stranded_suspected` verdict it would for a naturally-returned empty dispatch;
      the row routes into `pending_stall_reprompt[]` for Move 4's one re-prompt, and is NOT
      charged to `failed_tasks` without that re-prompt. *(completed: later re-trimmed to two
      tight sentences at Phase 6 close, after the deploy-headless.sh gate20 ceiling check flagged
      SKILL.md 874 B over ceiling; the ceiling was also raised (reviewed, dated) per
      orchestrator-context-budget.json's own rounding convention -- see this task's issue log)*
- [x] In the same paragraph, state explicitly that `task_transport_error` stays `false` for a
      lead-initiated stop, and name why: `--transport-error true` is reserved for a tool call that
      itself returned a transport/API-layer error with no subagent-authored text at all, and
      misusing it routes the event into the `MAX_INFRA_FAILURES` counter instead of the
      stall/strand re-prompt relay — two different budgets, two different remedies. *(completed)*
- [x] In `context/patterns/infra-failure-discrimination.md`, extend the "**Negative indicator**"
      paragraph (the one about subagent-authored text) with a second negative indicator: a
      lead-initiated stop of a dispatch that has gone silent is NOT a transport error — set
      `dispatch_was_transport_error = false` and let `stranded_suspected` classify it. *(completed)*
- [x] In `rules/error-handling.md`, repoint the `delegation_hang` Operational Errors entry at the
      implemented mechanism by name (`stranded_suspected`, computed by
      `scripts/dispatch-strand-probe.sh`, relayed once via `pending_stall_reprompt[]`), so the
      taxonomy and the implementation stop diverging. Keep the entry; do not delete it. *(completed)*
- [x] In `docs/architecture/orchestrate-state-machine.md`, add one sentence to the existing
      stall/strand re-prompt discussion stating that a lead-initiated stop is one of the inputs
      that reaches `stranded_suspected` (reference the section by heading, never by line number).
      *(completed: added at end of "### The Strand Variant" first mechanism paragraph)*
- [x] Re-run `grep -rn 'delegation_hang' agent-system/extensions/core` and confirm the only
      occurrences are the (now repointed) entry itself. *(completed: single hit, rules/error-handling.md:11)*
- [x] Reconcile `index-entries.json`'s `line_count` for
      `patterns/infra-failure-discrimination.md` (156 at the starting commit) in this same phase.
      *(completed: updated 156 -> 164)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's five declared paths covers the edit — `suite_selection_select` over that exact set returns
`test-approve-structural.sh`, `test-askuserquestion-rehome.sh`, `test-conflict-predicate.sh`,
`test-context-reachability.sh`, `test-deploy-orphans.sh`, `test-deploy-propagation.sh`,
`test-double-loading-check.sh`, `test-four-tier-conflict.sh`, `test-gate-cache-lib.sh`,
`test-guard-git-push.sh`, `test-handoff-dispatch-identity.sh`, `test-handoff-reader-parity.sh`,
`test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`,
`test-lint-branch-gated-sections.sh`, `test-lint-postflight-boundary.sh`,
`test-lint-task-lookup-adoption.sh`, `test-lit-pipeline.sh`, `test-manifest-scripts-sync.sh`,
`test-orchestrate-build-dispatch.sh`, `test-orchestrate-conclusion-roadmap.sh`,
`test-orchestrate-context-growth.sh`, `test-orchestrate-cycle-plan.sh`,
`test-orchestrate-cycle-postflight.sh`, `test-orchestrate-recover-message-findings.sh`,
`test-resume-scan-nonconformance.sh`, `test-roadmap-command-registration.sh`,
`test-routing-resolution.sh`, `test-session-runtime-files.sh`, `test-skill-base-lifecycle.sh`,
`test-stall-reprompt-wiring.sh`, `test-validate-wiring.sh` and
`test-verify-deploy-context-budget.sh` (a mixed output: `context/patterns/infra-failure-discrimination.md`
is itself unmapped, so the sentinel is not a claimable suite here and the real suites above are
what cover the declared set).

**Scope Hypothesis**: `delegation_hang` has exactly one occurrence in the source store
(`rules/error-handling.md:11`) — measured in this dispatch at `e7c2d8f20`, re-derived from the
research report's own claim rather than carried. Confirm at implementation time with
`grep -rn 'delegation_hang' agent-system/extensions/core`; if a second occurrence has appeared,
repoint it the same way rather than leaving the taxonomy split.

**Files to modify**:
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` - Move 3: the lead-stopped-hang paragraph and the `--transport-error` prohibition
- `agent-system/extensions/core/context/patterns/infra-failure-discrimination.md` - second negative indicator for a lead-initiated stop
- `agent-system/extensions/core/rules/error-handling.md` - repoint the `delegation_hang` entry at `stranded_suspected`/`dispatch-strand-probe.sh`
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - one sentence in the stall/strand re-prompt discussion
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: `line_count` for the edited `patterns/infra-failure-discrimination.md` entry

**Verification**:
- `bash agent-system/extensions/core/scripts/verify-touched.sh <this phase's five paths>` reports
  no NEW failing suite relative to the recorded baseline above (a suite already failing at
  `e7c2d8f20` is held baseline-unchanged and named in the phase's notes).
- `grep -rn 'delegation_hang' agent-system/extensions/core` returns only the repointed entry, and
  that entry names both `stranded_suspected` and `dispatch-strand-probe.sh`.
- `grep -n 'transport-error' agent-system/extensions/core/skills/skill-orchestrate/SKILL.md`
  shows the new prohibition adjacent to the existing `task_transport_error` comment.

---

### Phase 2: `--failed-tasks` flag and comparison-set exclusion in `orchestrate-batch-admit.sh` [COMPLETED]

**Goal**: `orchestrate-batch-admit.sh` can be told which task numbers are charged to
`failed_tasks` for this invocation, and excludes them from the cross-task comparison set so they
stop claiming territory — while an invocation that omits the flag behaves exactly as today.

**Tasks**:
- [x] Before editing, grep for every consumer of this script's verdicts and of the non-terminal
      comparison set (`grep -rn 'orchestrate-batch-admit.sh' agent-system/extensions/core`) and
      record in the phase notes that none relies on a failed task's claim persisting. *(completed:
      the only real caller is `orchestrate-cycle-plan.sh:2082`; every other hit is a doc/lib
      cross-reference or a test. No consumer relies on a failed task's claim persisting.)*
- [x] Add a `--failed-tasks <csv>` flag to the argument scan: optional, comma-separated integers,
      malformed value is a usage error (exit 2) with the same posture as `--invocation-count` and
      `--phase-map`. Document it in the header's flag block, including that omitting it preserves
      today's behavior byte-for-byte. *(completed)*
- [x] Pass the parsed list into the jq program as a `--argjson` array and extend the
      `$comparison_set` filter so a task whose `project_number` is a member is excluded alongside
      the existing `is_terminal` exclusion. Add an inline comment stating why status alone cannot
      express this (`failed_tasks` is same-invocation scheduling bookkeeping and is deliberately
      never written back into `state.json`'s `.status`). *(completed)*
- [x] Record in the header that this exclusion applies to the comparison set only — a failed task
      passed as a positional candidate is still handled by the existing branches, and no verdict
      field changes, so the `orchestrate-batch-admit-v7` schema is unchanged. *(completed)*
- [x] Add cases to `scripts/tests/test-orchestrate-batch-admit.sh`: (a) a candidate overlapping a
      non-terminal, non-failed task still defers `file_scope_collision`; (b) the same candidate
      with that task passed via `--failed-tasks` is ADMITTED; (c) omitting the flag reproduces
      (a) exactly; (d) a malformed `--failed-tasks` value exits 2. *(completed: 4 new FAILED-TASKS-*
      cases, all passing; full suite 20/20)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/scripts/orchestrate-batch-admit.sh
agent-system/extensions/core/scripts/tests/test-orchestrate-batch-admit.sh` covers this script
plus its dependents — `suite_selection_select` over that exact set returns
`test-conflict-predicate.sh`, `test-force-phases.sh`, `test-four-tier-conflict.sh`,
`test-lint-json-channel-discipline.sh`, `test-orchestrate-batch-admit.sh`,
`test-orchestrate-context-growth.sh`, `test-orchestrate-cycle-plan.sh`,
`test-orchestrate-predispatch-review.sh`, `test-orchestrate-suggest-next-batch.sh` and
`test-orchestrate-unwind-dispatch.sh`.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-batch-admit.sh` - new `--failed-tasks` flag, header documentation, comparison-set exclusion
- `agent-system/extensions/core/scripts/tests/test-orchestrate-batch-admit.sh` - four new cases pinning the exclusion, the no-flag default, and the usage error

**Verification**:
- `bash agent-system/extensions/core/scripts/verify-touched.sh <this phase's two paths>` reports
  no NEW failing suite relative to the recorded baseline.
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-batch-admit.sh` passes,
  including the four new cases.
- A manual invocation with and without `--failed-tasks` over the same fixture produces verdicts
  that differ only for the overlapping candidate.

---

### Phase 3: Thread `failed_tasks` from `orchestrate-cycle-plan.sh` into admission [COMPLETED]

**Goal**: Every cycle's admission call carries the current `failed_tasks` list, so the exclusion
Phase 2 added actually fires in the live loop.

**Tasks**:
- [x] In `orchestrate-cycle-plan.sh`'s section (d), build the flag value from the already-read
      `failed_tasks_json` (re-read at that point rather than reusing a value captured before the
      dependency-tagged re-derivation step, so a retracted entry is never passed as failed) and
      append `--failed-tasks "<csv>"` to `admit_args` only when the list is non-empty. *(completed)*
- [x] Keep the existing degraded-path behavior unchanged: if `orchestrate-batch-admit.sh` exits
      non-zero, every candidate is still admitted with the existing warning. *(completed: branch
      untouched)*
- [x] Add an inline comment at the call site naming the contract: the list is same-invocation
      scheduling state from `mt_state_file`, never `state.json` status, and is re-read per cycle.
      *(completed)*
- [x] Add cases to `scripts/tests/test-orchestrate-cycle-plan.sh`: (a) with a seeded
      `failed_tasks` member whose `file_scope` overlaps an eligible sibling, that sibling is
      dispatched rather than deferred, and no `file_scope_collision` `defer_ledger` entry naming
      the failed task is written; (b) with an empty `failed_tasks`, the deferral still occurs;
      (c) a dependency-tagged entry retracted earlier in the same cycle is NOT passed in the flag.
      *(completed: Group 43 Cases A/B/C, 519/519 total passing)*

**Timing**: 1 hour

**Depends on**: 2

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh
agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` covers the changed
caller plus its dependents — `suite_selection_select` over that exact set returns
`test-batch-gate-pending-marker.sh`, `test-deploy-baseline-lib.sh`, `test-deploy-ledger-lib.sh`,
`test-force-phases.sh`, `test-gate-out-self-attribution.sh`, `test-git-commit-scoped.sh`,
`test-handoff-dispatch-identity.sh`, `test-handoff-reader-parity.sh`,
`test-lint-deploy-caller-wrap.sh`, `test-lint-json-channel-discipline.sh`,
`test-mint-dispatch-seq.sh`, `test-orchestrate-batch-gate.sh`,
`test-orchestrate-build-dispatch.sh`, `test-orchestrate-churn.sh`,
`test-orchestrate-context-growth.sh`, `test-orchestrate-cycle-plan.sh`,
`test-orchestrate-cycle-postflight.sh`, `test-orchestrate-predispatch-review.sh`,
`test-orchestrate-record-decision.sh`, `test-orchestrate-triage-classify.sh`,
`test-orchestrate-unwind-dispatch.sh`, `test-postflight-deploy-gate.sh`,
`test-redeploy-checkpoint-promotion.sh`, `test-resume-scan-nonconformance.sh`,
`test-routing-resolution.sh`, `test-session-registry.sh` and
`test-session-runtime-files.sh`.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - section (d): build and append `--failed-tasks` to `admit_args`
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` - three new cases pinning the wiring, the empty-list default, and the retraction interaction

**Verification**:
- `bash agent-system/extensions/core/scripts/verify-touched.sh <this phase's two paths>` reports
  no NEW failing suite relative to the recorded baseline.
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` passes,
  including the three new cases.
- A `--dry-run` cycle over a fixture with a seeded `failed_tasks` member shows the previously
  deferred sibling in `dispatch[]`.

---

### Phase 4: Convergence-guard stop message names the blocking task and its waiters [COMPLETED]

**Goal**: When the run stops after three zero-dispatch cycles, the message names the task(s) the
deferred tasks were actually waiting on — including a `failed_tasks` member — instead of only a
closed list of mechanism-level causes.

**Tasks**:
- [x] Capture `colliding_task_number` from the admission verdict alongside the fields already
      captured (`decision`, `defer_reason`, `reason`), and add it as a structured field on the
      `file_scope_collision` and `whole_tree_claim` `defer_ledger` entries, so attribution never
      requires parsing the `detail` string. *(completed)*
- [x] In `convergence_guard_evaluate()`, before composing `stop_message`, walk `defer_ledger` for
      entries from the cycles counted by this guard whose `defer_reason` is
      `file_scope_collision` or `whole_tree_claim`, and build an attribution clause naming each
      distinct colliding task number and the deferred task numbers waiting on it. Mark a
      colliding task that is a current `failed_tasks` member explicitly as failed-this-session,
      with the fresh-session remedy already used by the `blocked[]` reaffirmation row. *(completed:
      deviation -- "the cycles counted by this guard" is implemented as array-position windowing
      against defer_ledger from the start of this cycle's own admission loop, not a `cycle` field
      range, because mt_state_file's `.cycle_count` scalar is long-vestigial and stays 0 for the
      life of a session; see progress file's approaches_tried for the measured finding)*
- [x] Prepend that attribution clause to the existing mechanism-level sentence rather than
      replacing it; when the ledger yields no attribution, the message is exactly today's text.
      *(completed)*
- [x] Add cases to `scripts/tests/test-orchestrate-cycle-plan.sh` Group 40: (a) three
      zero-dispatch cycles with seeded `file_scope_collision` ledger entries produce a
      `stop.reason == "convergence_guard"` whose message names the colliding task number and each
      waiting task number; (b) a colliding task that is also a `failed_tasks` member is labelled
      as such; (c) with no collision entries, the message is byte-identical to today's. *(completed:
      Cases H/I/J, 525/525 total passing)*

**Timing**: 1 hour

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's two paths covers the edit — `suite_selection_select` over that exact set returns
`test-batch-gate-pending-marker.sh`, `test-deploy-baseline-lib.sh`, `test-deploy-ledger-lib.sh`,
`test-force-phases.sh`, `test-gate-out-self-attribution.sh`, `test-git-commit-scoped.sh`,
`test-handoff-dispatch-identity.sh`, `test-handoff-reader-parity.sh`,
`test-lint-deploy-caller-wrap.sh`, `test-lint-json-channel-discipline.sh`,
`test-mint-dispatch-seq.sh`, `test-orchestrate-batch-gate.sh`,
`test-orchestrate-build-dispatch.sh`, `test-orchestrate-churn.sh`,
`test-orchestrate-context-growth.sh`, `test-orchestrate-cycle-plan.sh`,
`test-orchestrate-cycle-postflight.sh`, `test-orchestrate-predispatch-review.sh`,
`test-orchestrate-record-decision.sh`, `test-orchestrate-triage-classify.sh`,
`test-orchestrate-unwind-dispatch.sh`, `test-postflight-deploy-gate.sh`,
`test-redeploy-checkpoint-promotion.sh`, `test-resume-scan-nonconformance.sh`,
`test-routing-resolution.sh`, `test-session-registry.sh` and
`test-session-runtime-files.sh`, of which `test-orchestrate-cycle-plan.sh`'s Group 40 is the
only check that exercises `convergence_guard_evaluate()`.

**Scope Hypothesis**: the attribution needs no new field from `orchestrate-batch-admit.sh` —
`colliding_task_number` is already present on the `file_scope_collision` and `whole_tree_claim`
verdicts. Confirm at implementation time by inspecting one live verdict
(`jq -r '.colliding_task_number'` over a fixture run) before adding any field to that script; if
it is absent for a reason this plan missed, add it there rather than parsing `detail`.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - `colliding_task_number` on two `defer_ledger` entry shapes; attribution clause in `convergence_guard_evaluate()`
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` - three new Group 40 cases

**Verification**:
- `bash agent-system/extensions/core/scripts/verify-touched.sh <this phase's two paths>` reports
  no NEW failing suite relative to the recorded baseline.
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` passes,
  including existing Group 40 cases C and D unchanged.
- The no-collision case's message compares byte-identical to the pre-change text.

---

### Phase 5: Progress-aware in-batch tie-break in `orchestrate-batch-admit.sh` [COMPLETED]

**Goal**: When two in-batch candidates overlap on a declared path and exactly one is already
in flight, the in-flight one is admitted and the other defers — with the self-modification and
absent-`file_scope` tie-breakers, and the verdicts' stdout order, provably unchanged.

**Tasks**:
- [x] Replace the fold's iteration order `($cands | sort)` with a progress-aware order: in-flight
      candidates first (`is_in_flight` over each candidate's own `state.json` status), then
      ascending `project_number` within each group. Compute that order ONCE, before the fold.
      *(completed: `$fold_order`)*
- [x] Replace the in-batch direction predicate `$other_num < $c` with "the peer precedes `$c` in
      that same fold order", keeping the existing admitted-set-only narrowing
      (`(($acc.results[...].decision) // "admit") == "admit"`) exactly as written, so a peer that
      is itself deferred still cannot block anyone. *(completed)*
- [x] Verify and assert that the final emit stage still re-emits `$cands[]` in INPUT order, so
      the reordering is invisible to every consumer that reads verdicts positionally. *(completed:
      unchanged -- confirmed by Case 2's existing out-of-ascending-order assertion, still passing)*
- [x] Leave `$designated_sm_candidate` and `$designated_absent_candidate` untouched — both are
      `min` over `$cands`, computed outside the fold — and add an inline comment recording that
      the ascending-first-match convention those two document is unaffected by the fold's visit
      order. *(completed)*
- [x] Update the header's "Determinism" paragraph and the in-batch deferral-rule paragraph to
      state the new two-key order and that ties fall back to ascending `project_number`.
      *(completed)*
- [x] Add cases to `scripts/tests/test-orchestrate-batch-admit.sh`: (a) a lower-numbered
      `planned` candidate and a higher-numbered `implementing` candidate overlapping on one path
      — the `implementing` one is admitted, the `planned` one defers `file_scope_collision`;
      (b) both in flight — ascending `project_number` wins, as today; (c) neither in flight —
      ascending `project_number` wins, as today; (d) the self-modification tie-breaker still
      designates the lowest task number under the new order; (e) the absent-`file_scope`
      tie-breaker likewise; (f) a `whole_tree_claim` sentinel collision under the new order is
      pinned to whichever direction the implementation produces, and that direction is stated in
      the test's own comment so Phase 6 can document it. *(completed: PROGRESS-AWARE-a..f, 26/26
      total passing. Measured direction for (f): the in-flight, higher-numbered sentinel
      candidate is now admitted and the not-in-flight, lower-numbered one defers whole_tree_claim
      citing it -- the REVERSE of WHOLE-TREE-CODISPATCH's plain-ascending direction, since
      whole_tree_claim reuses $hit (and therefore $fold_order) verbatim.)*

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/scripts/orchestrate-batch-admit.sh
agent-system/extensions/core/scripts/tests/test-orchestrate-batch-admit.sh` covers the changed
fold plus its dependents — `suite_selection_select` over that exact set returns
`test-conflict-predicate.sh`, `test-force-phases.sh`, `test-four-tier-conflict.sh`,
`test-lint-json-channel-discipline.sh`, `test-orchestrate-batch-admit.sh`,
`test-orchestrate-context-growth.sh`, `test-orchestrate-cycle-plan.sh`,
`test-orchestrate-predispatch-review.sh`, `test-orchestrate-suggest-next-batch.sh` and
`test-orchestrate-unwind-dispatch.sh`, which includes every consumer of this script's verdicts
plus both overlap-predicate suites.

**Scope Hypothesis**: the change is confined to the fold's visit order and the one in-batch
direction predicate; `$designated_sm_candidate`, `$designated_absent_candidate`, and the verdict
schema are untouched. Confirm at implementation time by diffing the changed hunks against those
three surfaces before running the suite, and by cases (d) and (e) above — if either tie-breaker
moves, revert to scoping the new order to non-sentinel `file_scope_collision` overlaps only.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-batch-admit.sh` - progress-aware fold order, in-batch direction predicate, header Determinism and deferral-rule paragraphs
- `agent-system/extensions/core/scripts/tests/test-orchestrate-batch-admit.sh` - six new cases pinning the new preference, both fallbacks, both untouched tie-breakers, and the sentinel direction

**Verification**:
- `bash agent-system/extensions/core/scripts/verify-touched.sh <this phase's two paths>` reports
  no NEW failing suite relative to the recorded baseline.
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-batch-admit.sh` passes,
  including all six new cases and every pre-existing case unchanged.
- Verdict stdout for a fixture with deliberately non-ascending positional arguments is still in
  input order.

---

### Phase 6: Reconcile the contract documents and close [COMPLETED]

**Goal**: Every document that states the old behavior now states the new one, including the
`commands/orchestrate.md` claim the description cites, and the task's touched paths are verified
with the complete gate set deferred to the orchestration close.

**Tasks**:
- [x] In `docs/architecture/orchestrate-state-machine.md`'s "What may be charged to
      `failed_tasks`, and by whom" section, add a bullet recording that a `failed_tasks` member's
      `file_scope` claim is released for the remainder of the invocation (threaded in as
      `--failed-tasks`), and that the convergence guard's stop message now names a blocking task
      and its waiters. *(completed)*
- [x] In `context/patterns/batch-orchestration-guardrails.md`, document (i) the comparison-set
      exclusion alongside the existing A1 dependency-edge-exemption account, and (ii) the
      progress-aware in-batch order alongside the existing Determinism/tie-breaker account,
      including the direction Phase 5's case (f) pinned for a `whole_tree_claim` sentinel
      collision. *(completed)*
- [x] In `commands/orchestrate.md`, amend the "A failed task never blocks siblings in its own
      wave" line to name the mechanism that makes it true (scope-claim release at admission), so
      the contract and the implementation agree rather than coinciding. *(completed)*
- [x] Check whether `docs/guides/user-guide.md`'s copy of the same sentence needs the same clause;
      if it reads correctly without one, record that decision in the phase notes rather than
      editing it. *(completed: decision recorded via issue-record.sh -- left unedited, a terse
      user-facing summary with no surrounding mechanism detail on that page)*
- [x] Reconcile `index-entries.json`'s `line_count` for
      `patterns/batch-orchestration-guardrails.md` (2348 at the starting commit) in this same
      phase. *(completed: deviation -- the recorded 2348 baseline was already stale by the time
      this phase ran. Concurrent sibling task 689 (declared file_scope territory on this same
      file) landed its own committed edit to this file first, already reconciling line_count to
      2359 before this phase started. Reconciled to the file's actual current count, 2385, after
      this phase's own additions on top of that baseline.)*
- [x] Record, in the phase's verification notes, that the complete gate set is DEFERRED to the
      orchestration close (Move 4's once-per-invocation batch gate stage) and was not
      independently invoked by this dispatch. *(completed -- see this phase's own Verification
      section below)*

**Timing**: 1 hour

**Depends on**: 1, 4, 5

**Verification Tier**: full

**Scope Hypothesis**: `index-entries.json` tracks a `line_count` for
`patterns/batch-orchestration-guardrails.md` (2348) and for
`patterns/infra-failure-discrimination.md` (156), measured at `e7c2d8f20`; `docs/**` and `rules/**`
are NOT line-count-indexed, so no other edited file in this plan owes an index reconciliation.
Confirm at implementation time with
`jq -r '.entries[] | select(has("line_count")) | .path' agent-system/extensions/core/index-entries.json`
before assuming the set is closed.

**Files to modify**:
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - scope-release and message-attribution bullet in the `failed_tasks` charging section
- `agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md` - comparison-set exclusion and progress-aware in-batch order
- `agent-system/extensions/core/commands/orchestrate.md` - name the mechanism behind the never-blocks-siblings claim
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: `line_count` for the edited `patterns/batch-orchestration-guardrails.md` entry

**Verification**:
- `bash agent-system/extensions/core/scripts/verify-touched.sh <this phase's four paths>` reports
  no NEW failing suite relative to the recorded baseline above — this is this phase's own
  in-dispatch obligation under `/orchestrate`.
- The complete gate set (`bash .claude/scripts/verify-deploy.sh`) is DEFERRED to the
  orchestration close's once-per-invocation batch gate stage, not run independently by this
  dispatch; the phase's notes state that deferral explicitly. Outside `/orchestrate` (a
  standalone run with no batch close to defer to), this phase runs the complete gate set directly.
- `grep -n 'never blocks siblings' agent-system/extensions/core/commands/orchestrate.md` shows the
  amended clause, and the state-machine and guardrails sections each name the new behavior.

## Testing & Validation

- [ ] `bash agent-system/extensions/core/scripts/tests/test-orchestrate-batch-admit.sh` passes with
      the ten new cases (four from Phase 2, six from Phase 5) and no pre-existing case changed.
- [ ] `bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` passes with
      the six new cases (three from Phase 3, three from Phase 4) and Group 40's existing cases
      unchanged.
- [ ] The self-modification and absent-`file_scope` tie-breakers are asserted UNCHANGED by
      dedicated cases, not merely unbroken by omission.
- [ ] Omitting `--failed-tasks` reproduces pre-change admission verdicts on the same fixture.
- [ ] The convergence-guard message with no collision ledger entries is byte-identical to the
      pre-change text.
- [ ] `grep -rn 'delegation_hang' agent-system/extensions/core` returns only the repointed entry.
- [ ] Per-phase `verify-touched.sh` runs report no NEW failing suite relative to the baseline
      recorded in this plan; the complete gate set is discharged once at the orchestration close.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/orchestrate-batch-admit.sh` (new `--failed-tasks` flag,
  comparison-set exclusion, progress-aware fold order)
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` (flag wiring,
  `colliding_task_number` ledger field, convergence-guard attribution)
- `agent-system/extensions/core/scripts/tests/test-orchestrate-batch-admit.sh` (+10 cases)
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` (+6 cases)
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md`,
  `agent-system/extensions/core/rules/error-handling.md`,
  `agent-system/extensions/core/context/patterns/infra-failure-discrimination.md`,
  `agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md`,
  `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md`,
  `agent-system/extensions/core/commands/orchestrate.md`,
  `agent-system/extensions/core/index-entries.json`
- `specs/741_hung_dispatch_classification_and_failed_task_scope_release/summaries/01_*-summary.md`

## Rollback/Contingency

Every phase is a separate commit against a single-file or two-file scope, so the cheapest
contingency is a forward fix or a targeted `git revert` of the offending phase commit — no
working-tree discard is needed, and none is authorized here.

If Phase 5's new fold order turns out to move the self-modification or absent-`file_scope`
tie-breaker (cases (d)/(e) fail), narrow the change instead of reverting the whole phase: apply
the progress-aware order only to non-sentinel `file_scope_collision` overlaps and leave the fold's
own iteration at `($cands | sort)`.

If Phase 2/3's scope release produces an unwanted scheduling change in practice, the flag is
additive: omitting `--failed-tasks` at the Phase 3 call site restores the previous behavior
without touching Phase 2's code, and Phase 4's message attribution remains valuable on its own.

If a genuine rollback of uncommitted work ever becomes necessary during implementation, follow
`context/contracts/recovery.md`'s rollback rung for the exact snapshot-then-rollback invocation
shape (including its out-of-scope override flag); for an ordinary defensive checkpoint before a
risky edit, use `bash .claude/scripts/git-snapshot.sh 741 --no-revert`, which is durable without
reverting the working tree.
