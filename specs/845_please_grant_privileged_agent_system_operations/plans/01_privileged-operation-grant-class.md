# Implementation Plan: Task #845

- **Task**: 845 - Give /please a privileged-operation grant class, so any agent-system operation behind an agent-prohibited hatch or a doorless gate is reachable after one approval
- **Status**: [IMPLEMENTING]
- **Effort**: 7 hours
- **Dependencies**: Task 840 (completed) -- supplies the grant mint/consume primitives this task extends
- **Research Inputs**: specs/845_please_grant_privileged_agent_system_operations/reports/01_privileged-operation-grant-class.md
- **Artifacts**: plans/01_privileged-operation-grant-class.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Open the `/please` grant mechanism to its first non-git class: `task_status_write`, bound
byte-for-byte to the exact `update-task-status.sh` invocation that will run, consumed inside that
script at the two gates no agent can otherwise reach -- PHASE 0.4 (lead-call, exit 8, operator-only
hatch) and PHASE 0.6 (landing, exit 7, no hatch at all). PHASE 0.5 is deliberately excluded: its
remedy (redeploy) is already agent-reachable. Done when a grant mints and is consumed for a status
write no other route could reach, and every existing grant class, the never-list and both tamper
guards behave identically under the existing suites.

### Research Integration

The report's hatch inventory and its design-gap-vs-stale-deploy separation (four independent
`central-errors.jsonl` refusals, none fixable by redeploying) are the record DONE WHEN asks for --
already written in reports/01, not re-authored here. Its recommendations 1-5 become Phases 1-3;
recommendation 6 is settled in Decisions.

### Premise Re-Validation

Both flagged description lines were checked against reports/01 and live source. "ANY privileged
agent-system operation, task-status writes first" is an owner directive, not a measurable claim;
carried forward unchanged. For the hatch inventory and "no previously refused act becomes
grantable": PHASE 0.4 confirmed live at `update-task-status.sh:1223`, PHASE 0.6 at `:1431`, and
`task-landing-verify.sh` confirmed to carry no `ALLOW`/`BYPASS`/`OVERRIDE` env of any kind.

**One correction.** The report asserts exactly two operator-only hatches tree-wide, on a
case-SENSITIVE grep for the literal `OPERATOR-ONLY` (which returns one file). A case-insensitive
sweep returns five; discarding one false positive (`subagent-postflight.sh` -- prose about jq's
alternative operator) and two test/doc echoes leaves a genuine **third** knob the inventory missed:
`SELF_ATTRIBUTION_GATE_MODE` (`hard|warn|off`) at `deploy-baseline-lib.sh:190`, documented
"Operator-only -- never set in committed config". It matters because it sits in the same
landing/self-attribution gate family this task opens a grant route into, so Phase 3's disposition
deliverable covers all three, not two.

## Goals & Non-Goals

**Goals**: one non-git grant class bound to an exact `update-task-status.sh` argv, mintable only by
a human `/please` line; consumption at PHASE 0.4 and PHASE 0.6 only, fail-closed, reusing the
existing verification path unmodified; the authorizable-operation list with refusal reasons and
every operator-only hatch's disposition written down durably.

**Non-Goals**: approver identity, the act-class-to-quorum table, ladder-amendment unanimity
(archived follow-on, context only); any change to an existing grant class, the never-list, or
either tamper guard; a grant route into PHASE 0.5 or into either tamper guard.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A pre-redeploy suite run resolves the stale DEPLOYED copy and reports a false green | H | H | Prefix every pre-redeploy suite invocation in Phases 1-3 with `CORE_TEST_SUBJECT_MODE=source-store`, the sanctioned true-read mode in `common.sh`'s `common_test_resolve_subject`; the deploy-tree-first default is what misleads |
| Generalizing `pg_grant_consume_argv` breaks an existing `git_command` call site | H | M | Add the action-class parameter with `git_command` as its default, so every existing 2-argument call site is byte-identical; assert with the guard suites run unmodified |
| A loose binding lets a grant be replayed against a different task or target status | H | M | Bind via the same `pg_argv_canonicalize` + base64 `ARGV` field `git_command` uses, compared byte-for-byte; no second matching shape |
| Wiring a check into PHASE 0.6 weakens the landing gate for its other callers | H | M | Gate the branch on a live, verifying, fresh, unconsumed, HEAD-matched, argv-exact grant via `pg_grant_consume_argv` unchanged; no new permissive default. Acceptance bar: existing suites identical for every grantless case |

## Decisions

- **`pr-prohibition.md` gets a cross-reference, not a sixth prohibited-operation class.** A
  task-status write publishes nothing outward, so it does not belong among that rule's five
  outward-facing classes -- but a reader would otherwise conclude `/please` is git-only. One
  sentence naming the non-git class and pointing at the grant contract resolves it without
  widening the rule.
- **Mint grammar in the git extension, consume path in core.** `/please` is git-extension-provided,
  so a repo without it has no mint route and, correctly, no behaviour change: core finds no grant
  and the gate refuses as today. Core therefore sources `push-grant-lib.sh` defensively, treating
  absence as "no grant".
- **The grant authorizes a gate, not an execution.** Unlike `git_command`, nothing is exec'd from
  the grant: the script matches the canonical argv of its own live invocation and lets its own two
  gates pass once. No new exec surface opens.
- **`pg_argv_canonicalize` is reused unmodified** -- its leading-`git `-strip step cannot fire on
  an `update-task-status.sh ...` text, so no class-conditional behaviour is needed.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 1, 2 |
| 4 | 4 | 3 |

### Phase 1: Register the Class, Generalize the Argv Consume Path, Open the Mint Grammar [COMPLETED]

**Goal**: `task_status_write` is a registered, mintable class whose grant echoes the exact
invocation the execution path will act on, and the authorizable-operation list says so.

**Tasks**:
- [x] Append `task_status_write` to `PG_ACTION_CLASSES` (`push-grant-lib.sh:158`), extending the
      adjacent field-reuse comment to state what `REMOTE`/`REF`/`FORCE` carry for it. *(completed)*
- [x] Generalize `pg_grant_consume_argv` to take an action class as an optional third parameter
      defaulting to `git_command`, replacing the hardcoded `git_command` literals (class filter,
      audit `detail`, audit message). Existing 2-argument call sites must be behaviourally
      byte-identical. *(completed: verified the 3 real 2-argument call sites -- guard-git-push.sh,
      guard-destructive-git.sh x2 -- unchanged, plus a smoke test confirming the default still
      matches only git_command grants)*
- [x] Add a task-status mint arm to `please-grant.sh`, placed with the open-class arm so it is
      reached only after every more specific form fails to match; run `please_never_list_reason`
      on its text before mint, as the open arm does. *(completed)*
- [x] Add the `task_status_write` echo arm naming the exact invocation to run and stating the echo
      is the whole remaining check, mirroring the `git_command` arm. *(completed)*
- [x] Add the `task_status_write` row to `please.md`'s Authorizable Commands table with its refusal
      reasons (never-list; both tamper guards and PHASE 0.5 unreachable by this or any grant; a
      non-matching argv leaves the grant live and unconsumed). *(completed: also added a
      non-executing STEP 2/3 subsection for this form, since the plan's own Decisions state the
      grant authorizes a gate, not an execution -- see deviations)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-deploy-propagation.sh,test-guard-destructive-git.sh,test-guard-gh-write.sh,test-guard-git-push.sh,test-lint-hook-registration-paths.sh,test-orchestrate-build-dispatch.sh,test-please-grant.sh,test-record-stash-provenance.sh,test-solver-offload-provider-seam.sh` covers every consumer of the changed shared library plus the mint hook -- the one-hop dependent set an `interface` edit can break.

**Scope Hypothesis**: three files, and three hardcoded `git_command` literals inside
`pg_grant_consume_argv` with four existing 2-argument call sites tree-wide. Confirm at HEAD with
`grep -rn 'pg_grant_consume_argv' agent-system/extensions/` before editing.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/push-grant-lib.sh` - class registration; action-class parameter on the argv consume path
- `agent-system/extensions/git/hooks/please-grant.sh` - mint arm and echo arm for the new class
- `agent-system/extensions/git/commands/please.md` - Authorizable Commands row with refusal reasons

**Verification**:
- The nine suites above pass under `CORE_TEST_SUBJECT_MODE=source-store`, every existing grant
  class's cases unchanged.
- A mint of the new form yields a grant whose `ACTION_CLASS` is `task_status_write` and whose
  decoded `ARGV` equals the canonicalized invocation text byte-for-byte.
- Deployed-vs-source content drift is expected RED from this commit onward and is deferred by name
  to Phase 4; this phase asserts no clean pass on it.

---

### Phase 2: Consume the Grant at PHASE 0.4 and PHASE 0.6 [COMPLETED]

**Goal**: A live, matching grant lets exactly those two gates pass for exactly that one invocation;
everything else about both gates is unchanged.

**Tasks**:
- [x] Source `push-grant-lib.sh` defensively (absent library => "no grant", behaviour identical to
      today). *(completed)*
- [x] At PHASE 0.4, reconstruct this invocation's canonical argv and attempt
      `pg_grant_consume_argv "<text>" update-task-status.sh task_status_write` as a third
      alternative alongside -- never a replacement for -- `UPDATE_TASK_STATUS_LEAD_CALL=1` and
      `UPDATE_TASK_STATUS_ALLOW_DIRECT=1`. On no match, exit 8 as today. *(completed)*
- [x] At PHASE 0.6, attempt the same consume only AFTER `task-landing-verify.sh` returns a
      conclusive refusal code (10-13), so a grant never suppresses the predicate's own run or its
      `LANDING-REFUSED` output. On no match, exit 7 as today. *(completed)*
- [x] Emit a loud line on each consumed pass naming the class, the gate, and the grant's short sha.
      *(completed)*
- [x] Record in the header that PHASE 0.5 is deliberately not a consume point, and why.
      *(completed)*
- [x] Leave `--dry-run` consuming nothing: a dry run must not spend a single-use grant.
      *(completed)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-backfill-file-scope.sh,test-dependency-liveness-lib.sh,test-force-phases.sh,test-gate-out-derived-staleness.sh,test-gate-out-repair-reporting.sh,test-gate-out-self-attribution.sh,test-handoff-dispatch-identity.sh,test-lean-plan-compliance-check.sh,test-lint-agent-contracts.sh,test-lint-fixture-dependency-declaration.sh,test-lint-lifecycle-status-var.sh,test-orchestrate-batch-gate.sh,test-orchestrate-close-status-bind.sh,test-orchestrate-context-growth.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-cycle-postflight.sh,test-orchestrate-recover-message-findings.sh,test-orchestrate-suggest-next-batch.sh,test-orchestrate-unwind-dispatch.sh,test-postflight-deploy-gate.sh,test-postflight-landing-gate.sh,test-reconcile-handoff-status.sh,test-redeploy-checkpoint-promotion.sh,test-resume-scan-nonconformance.sh,test-skill-base-lifecycle.sh,test-update-task-status.sh` is the selector's full covering set for this script -- every caller of the four completion paths that end in this one call.

**Files to modify**:
- `agent-system/extensions/core/scripts/update-task-status.sh` - defensive library sourcing; grant consume branch at PHASE 0.4 and PHASE 0.6; PHASE 0.5 exclusion note

**Verification**:
- Every suite above passes under `CORE_TEST_SUBJECT_MODE=source-store`; every grantless case in
  `test-update-task-status.sh` and `test-postflight-landing-gate.sh` keeps its existing exit code.
- With no grant live, `postflight <N> implement` from a non-lead caller still exits 8, and a
  landing-refused task still exits 7 with its `LANDING-REFUSED` line intact.
- Deployed-vs-source content drift stays deferred by name to Phase 4.

---

### Phase 3: Suite Coverage for the New Class, and the Recorded Dispositions [COMPLETED]

**Goal**: The new class's end-to-end behaviour, the unweakened never-list and tamper guards, and
the mid-dispatch protection are asserted by suite; the hatch dispositions and the grant contract's
first non-git worked example are written down.

**Tasks**:
- [x] Extend `test-please-grant.sh`: the new form mints with the right class and `ARGV`; a
      never-list category is still refused before mint; neither tamper guard becomes reachable.
      *(completed: 6 new cases, 62 total passing)*
- [x] Extend `test-update-task-status.sh` / `test-postflight-landing-gate.sh`: mint-then-consume
      lands the status write for a landing-gate-refused, planned-and-dispatched task; the grant is
      spent exactly once; a grant for a different task number or target status does not match;
      `--dry-run` spends nothing; and a dispatched implementer with neither grant nor `LEAD_CALL`
      is still refused exit 8 (the mid-dispatch protection case). *(completed: Case 25 added to
      test-update-task-status.sh (167 total passing); a grant-alternative-at-PHASE-0.6 block
      added to test-postflight-landing-gate.sh (40 total passing))*
- [x] Record in `push-consent-relay.md` the first non-git worked example (agent emits a
      `user_decision` naming the exact invocation; the human types the `/please` line; nothing mints
      until they do) and the disposition of every operator-only hatch: all stay exactly as they
      are, operator-only and never agent-settable, the new grant being an additional
      approval-gated route for PHASE 0.4 only, never a replacement for any of them. *(completed)*
- [x] Add the one-sentence cross-reference to `pr-prohibition.md` (per Decisions). *(completed)*
- [x] Add a pointer in `state-management.md` naming the grant route available to an agent whose
      status write is refused. *(completed)*

**Timing**: 2 hours

**Depends on**: 1, 2

**Verification Tier**: interface

**Tier Justification**: `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-backfill-file-scope.sh,test-dependency-liveness-lib.sh,test-force-phases.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-cycle-postflight.sh,test-plan-file-scope-harvest.sh,test-please-grant.sh,test-postflight-deploy-gate.sh,test-postflight-landing-gate.sh,test-record-stash-provenance.sh,test-skill-base-lifecycle.sh,test-solver-offload-provider-seam.sh,test-update-task-status.sh,test-validate-wiring.sh` is the selector's covering set for the three suite files and three documents this phase touches.

**Scope Hypothesis**: three operator-only hatches to dispose of --
`UPDATE_TASK_STATUS_ALLOW_DIRECT`, `GUARD_ALLOW_HISTORY_REWRITE`, `SELF_ATTRIBUTION_GATE_MODE`
(see Premise Re-Validation). Re-confirm at HEAD with
`grep -rlin 'operator.only' agent-system/extensions/core/hooks agent-system/extensions/core/scripts`,
discard prose false positives, and record whatever that sweep actually returns, not this count.

**Files to modify**:
- `agent-system/extensions/git/scripts/tests/test-please-grant.sh` - mint, never-list, tamper-guard cases for the new class
- `agent-system/extensions/core/scripts/tests/test-update-task-status.sh` - end-to-end consume, single-use, non-matching, dry-run, PHASE 0.4 mid-dispatch cases
- `agent-system/extensions/core/scripts/tests/test-postflight-landing-gate.sh` - the landing-refused task's grant-authorized pass
- `agent-system/extensions/core/context/standards/push-consent-relay.md` - first non-git worked example; hatch dispositions
- `agent-system/extensions/core/rules/pr-prohibition.md` - one-sentence non-git cross-reference
- `agent-system/extensions/core/rules/state-management.md` - pointer to the grant route for a refused status write

**Verification**:
- Every suite above passes under `CORE_TEST_SUBJECT_MODE=source-store`, new cases included.
- `push-consent-relay.md`'s registration descriptions are both read against the new content and a
  conclusion recorded for each -- its `index-entries.json` `summary`, and its extension
  `README.md` row where one exists -- amending, or recording "no registration change required",
  only after reading both.
- `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write` run if the
  doc edits move any source `index-entries.json` `line_count`.
- Deployed-vs-source content drift stays deferred by name to Phase 4.

---

### Phase 4: Redeploy and Live End-to-End Demonstration [COMPLETED]

**Goal**: The class works in the deployed tree, demonstrated on a real refused status write, with
the complete gate set discharged.

**Tasks**:
- [x] Redeploy the source store so `.claude/**` carries every edit from Phases 1-3. *(completed:
      required trimming pr-prohibition.md/state-management.md and a reviewed, dated eager-load
      baseline move -- see deviations)*
- [x] Demonstrate live, in order: a `postflight ... implement` refused by PHASE 0.6; a human
      `/please` line minting the matching grant; the same invocation then landing the state write;
      a second run finding no grant (single-use spent). *(completed against the real deployed
      tree, on a disposable fixture -- see progress file)*
- [x] Confirm the drift gate deferred from Phases 1-3 now passes clean. *(completed: manifest
      parity/content-hash equality PASS; one unrelated, pre-existing orphan-file finding
      recorded, not caused by this task -- see deviations)*

**Timing**: 1.5 hours

**Depends on**: 3

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration by the deploy script

**Verification**:
- `bash .claude/scripts/verify-touched.sh` over this task's touched paths passes in the deployed
  tree; the drift gate deferred from Phases 1-3 is now clean.
- The complete gate set is deferred to the orchestration close
  (`context/contracts/batch-gate-stage.md`), not invoked independently here.
- The live demonstration shows the refusal, the mint, the authorized write, and the spent grant.

## Testing & Validation

- [x] Every existing grant class behaves identically under the existing suites -- no exit code or
      output changes for any grantless invocation. *(verified: all three suite files' existing
      cases pass unmodified across Phases 1-3)*
- [x] No previously refused act becomes grantable: PHASE 0.5, both tamper guards
      (`guard-git-push.sh` Responsibility B, `guard-gh-write.sh` Responsibility B) and every
      never-list category stay unreachable by this or any grant. *(verified: PHASE 0.5 untouched;
      guard-git-push.sh's git_command-default consume path cannot cross-consume a
      task_status_write grant, test-please-grant.sh case (7); guard-gh-write.sh's own consume
      calls always pass a hardcoded, never-defaulted action class, structurally excluded)*
- [x] The PHASE 0.4 mid-dispatch protection is shown still in force against its own measured case
      (a dispatched implementer with no grant and no `LEAD_CALL`, refused exit 8).
      *(verified: Case 25e)*
- [x] A grant is single-use, HEAD-bound, argv-exact, and spends nothing under `--dry-run`.
      *(verified: Case 25b/25c/25d and the PHASE 0.6 grant-alternative block in
      test-postflight-landing-gate.sh)*
- [x] Every operator-only hatch remains exactly as documented, operator-only. *(verified and
      recorded: push-consent-relay.md's "Disposition of Every Operator-Only Hatch" table)*

## Artifacts & Outputs

- The six source files and three suite files listed per phase.
- `specs/845_.../summaries/01_*-summary.md` recording the live demonstration transcript.
- `push_grant_minted` / `push_grant_consumed` audit events in `specs/events.jsonl` for the
  demonstrated mint and consume.

## Rollback/Contingency

Each phase is one scoped commit, so a single `git revert` of that commit restores prior behaviour;
the class is additive and nothing depends on it. Before any rollback that would discard uncommitted
work, snapshot per `context/contracts/recovery.md`'s rollback rung, including its out-of-scope
override flag for a deliberate whole-tree revert. If PHASE 0.6 cannot be made safe, land Phases 1
and 3 with PHASE 0.4 as the only consume point and record PHASE 0.6 as a named exclusion -- the
doorless gate then stays doorless, which is the status quo, not a regression.
