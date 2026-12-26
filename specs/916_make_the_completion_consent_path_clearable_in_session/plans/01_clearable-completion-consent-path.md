# Implementation Plan: Task #916

- **Task**: 916 - Make the completion consent path clearable in-session
- **Status**: [IMPLEMENTING]
- **Effort**: 7 hours
- **Dependencies**: 798, 896, 930
- **Research Inputs**: None (no research round ran this cycle; the task description is itself a
  specification carrying the defect, the measured evidence, the work list, and the acceptance bar)
- **Artifacts**: plans/01_clearable-completion-consent-path.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

Three defects make a `task_status_write` grant unusable without a terminal and, together, form a
loop with no exit. The plan fixes the grant's *lifetime* first (one minted grant must cover a
whole invocation, not one gate), then the gates that spend it, then the `/please task-status`
command that mints it but refuses to run anything, then the standards and docs that describe the
path. The approval itself is never weakened: PHASE 0.4 keeps refusing exactly what it refuses
today, `UPDATE_TASK_STATUS_ALLOW_DIRECT` stays operator-only, and nothing an agent can set by
itself is added.

The load-bearing design choice is a **consume-once, check-many** primitive scoped to a single
process — `pg_grant_consume_argv_once`, a memoizing wrapper over the existing
`pg_grant_consume_argv`. It is chosen over the two alternatives the task description names:

- *Defer consumption from PHASE 0.4 to PHASE 0.6* was rejected. PHASE 0.4 would need a
  non-consuming probe, and an invocation that clears PHASE 0.4 but never reaches PHASE 0.6's
  refusal branch (the ordinary case: landing verification passes) would leave the grant live and
  reusable. That genuinely weakens single-use.
- *Refusal-message wording alone* was rejected as the whole fix — it is the cheapest item on the
  list and is included (Phase 2), but it does not make one grant clear two gates, which is half
  of DONE WHEN.

### Research Integration

No research report exists for this round. The description's VERIFIED EVIDENCE block (one
`push_grant_consumed` line recorded for the exact argv while the task stayed at `implementing`;
the hand-found escape via `UPDATE_TASK_STATUS_LEAD_CALL=1`) was re-derived against live code
during planning and holds: `pg_grant_consume_argv` deletes on use
(`agent-system/extensions/core/scripts/lib/push-grant-lib.sh:1104-1106`), and
`update-task-status.sh` calls it at both PHASE 0.4 (line 1531) and PHASE 0.6 (line 1783) with
`task_status_write`.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context, so no roadmap consultation
was performed. Nothing in this plan writes to `specs/ROADMAP.md`; any roadmap-worthy follow-up is
recorded for `/roadmap`, which owns those entries.

## Goals & Non-Goals

**Goals**:
- One minted `task_status_write` grant survives whatever gate sequence a finalizing
  `postflight <N> implement` write traverses, reaching the state write.
- `/please task-status <invocation>` executes the authorized invocation after one
  `AskUserQuestion`, like every other `/please` class — no terminal command of the user's own.
- PHASE 0.4's refusal message names remedies that actually work, first: the cooperative lead-side
  signal (via a legitimate lead-side issuer, never set by hand) and
  `reconcile-task-status.sh <N> <session_id>` with its summary-artifact precondition stated.
- The hold-lift asymmetry is documented where the "at most one interactive acceptance" claim
  lives, so the LIFTING side has a stated counterpart to ADMITTING.
- Before-and-after timings of the gate sequence and the grant hook are recorded, with a
  verdict-unchanged check: every existing refusal still refuses.

**Non-Goals**:
- Weakening what PHASE 0.4 protects. Its purpose — stopping a dispatched implementer from
  completing a task mid-flight with phases still open — is unchanged. Only the approval PATH
  changes.
- Widening, relaxing, or replacing `UPDATE_TASK_STATUS_ALLOW_DIRECT`. It stays operator-only,
  loud, and never agent-settable.
- Adding any consume point at PHASE 0.5 or at either tamper guard. Those stay unconditionally
  unreachable by this or any grant class.
- Changing `pg_grant_consume_argv` itself, or any of its three existing `git_command` call sites
  (`guard-git-push.sh`, `guard-destructive-git.sh` x2). They stay byte-identical.
- Teaching an agent to set `UPDATE_TASK_STATUS_LEAD_CALL=1` on its own invocation. The refusal
  message names the lead-side ISSUERS that carry it, never the variable as something to set.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A memoized "already consumed" marker is preloaded from the environment, laundering a gate pass with no grant ever minted | H | L | The memo store is a bash associative array `declare -A`'d unconditionally at library load, which bash cannot populate from the environment at all. Phase 1 asserts this empirically (an exported same-named variable does not become the array) rather than assuming it. |
| The memo key is too coarse and one grant clears a gate for a *different* invocation in the same process | H | L | Key on `<action_class>` + the canonicalized argv, the same two fields the matching itself uses. `update-task-status.sh` handles exactly one invocation per process, so a second argv in-process cannot arise today; the key makes it safe if it ever does. |
| `/please` executing `update-task-status.sh` widens the command's exec surface | M | M | The widening is to one named script path, mirroring the existing `git-push-granted.sh` entry; the argv was already displayed and approved at the `AskUserQuestion`, and the grant stays argv-exact and single-use. The command still refuses to guess a correction (STOP, ask for a retype). |
| The executed command's argv does not canonicalize to the bound argv, so the grant is not consumed and the write refuses for an unrelated reason | M | M | `UTS_ORIGINAL_ARGV_TEXT` is `basename($0) $*`, so `bash .claude/scripts/update-task-status.sh <rest>` reproduces the bound text exactly. Phase 3 states this as the correctness condition and requires a STOP when the typed argv's first token is not `update-task-status.sh`. |
| A pre-redeploy step reads the stale deployed `.claude/scripts/update-task-status.sh` and silently proves nothing | H | M | Every pre-redeploy test and timing invocation targets the source-store copy directly (mechanism (ii) of plan-format.md's true-read obligation); declared per phase. |
| `index-entries.json` `line_count` drifts from the edited context notes | L | H | Phase 4 regenerates it with `generate-context-line-counts.sh --write --only ...` in the editing phase itself, not deferred. |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |

Phases within the same wave can execute in parallel. This plan's waves are each a single phase:
every boundary is a real ordering edge, not a thematic grouping. Phase 2 cannot call a primitive
Phase 1 has not added. Phase 3's rewritten command contract asserts that one grant covers the
whole invocation, which is true only after Phase 2. Phase 4's standard describes the finished
mechanism of 1-3 and measures timings across all of them. Phase 5 must observe every source-store
edit before regenerating the deployed tree.

---

### Phase 1: Consume-once, check-many grant primitive [COMPLETED]

**Goal**: Add a process-scoped memoizing consume path to `push-grant-lib.sh` so one minted grant
can satisfy several gates inside a single invocation while still being spent exactly once, and
cover it with a direct suite.

**Tasks**:
- [x] Add `pg_grant_consume_argv_once <command_text> <consumer> [action_class]` to
      `push-grant-lib.sh`, structurally beside `pg_grant_consume_argv` and delegating to it on a
      memo miss. On a successful delegate: record the memo key and return 0. On a memo hit:
      return 0 WITHOUT touching the grant store and WITHOUT buffering a second
      `push_grant_consumed` audit event. On a miss with no matching grant: return non-zero, with
      no audit event — the same "no grant is never observably distinct from grant consumed"
      contract `pg_grant_consume_argv` already states. *(completed)*
- [x] Declare the memo store as `declare -A PG_ARGV_CONSUME_MEMO=()` at library top level
      (unconditional, at load), keyed by `<action_class>` and `pg_argv_canonicalize(<command_text>)`
      joined by a separator that cannot occur in either field. *(completed: keyed with ASCII
      0x1E Record Separator)*
- [x] Set a caller-readable discriminator (`PG_CONSUME_ONCE_REUSED=1` on a memo hit, `0` on a
      fresh consume) before each 0-return, so a caller can report accurately which of the two
      happened rather than claiming a consumption that did not occur. Phase 2 depends on this.
      *(completed)*
- [x] Write the function header stating, as the load-bearing safety property, that the memo
      store cannot be preloaded from the environment: bash does not import associative arrays
      from the environment, and the `declare -A ... =()` at load resets it unconditionally
      regardless. *(completed)*
- [x] Leave `pg_grant_consume_argv` and all three of its existing call sites untouched; state in
      the new function's header why a separate function rather than a change to the existing one
      (those call sites are single-gate, single-process consumers whose behaviour must stay
      byte-identical, and the distinct name makes the one-invocation-many-gates semantics visible
      at the call site). *(completed: pg_grant_consume_argv untouched, verified via `git diff`
      showing only additions)*
- [x] Add `agent-system/extensions/core/scripts/tests/test-push-grant-consume-once.sh` covering,
      each as its own case: (a) a fresh consume deletes the grant and returns 0 with
      `PG_CONSUME_ONCE_REUSED=0`; (b) a second call with the same argv and class returns 0 with
      `PG_CONSUME_ONCE_REUSED=1`, the grant store unchanged (already empty) and exactly ONE
      `push_grant_consumed` audit record total; (c) a call with a different argv in the same
      process returns non-zero (the memo is not a blanket pass); (d) a call with a different
      action class for the same argv returns non-zero; (e) with no grant ever minted, the first
      call returns non-zero and no memo entry is recorded, so a later call after a grant IS
      minted still consumes it; (f) an exported shell variable named `PG_ARGV_CONSUME_MEMO` does
      not seed the memo — the first call still requires a real grant. *(completed: 12 assertions,
      all pass)*
- [x] Do NOT add a cost-hint line for the new suite to
      `agent-system/extensions/core/scripts/tests/suite-cost-hints.txt`. The hint is advisory
      only (its absence produces an INFO line from `run-all.sh`, never a failure), and touching
      that file widens this phase's covering suite set by eight suites in the `run-all`/
      `verify-deploy` family for no functional gain — measured at plan time, see `## Decisions`.
      *(completed: confirmed via INFO line in run-all.sh output, non-fatal)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: the wrapper is expected to be roughly 30-45 added lines in
`push-grant-lib.sh` with no change to any existing line, and the new suite roughly 150-220 lines.
Confirm at implementation time with `git diff --stat` over the phase's own paths rather than
asserting it. The environment-laundering immunity claim in the header is a HYPOTHESIS until case
(f) of the new suite passes — if bash on this host turns out to import the name in any form,
replace the claim with whatever the measurement shows and add an explicit `unset`/re-`declare`
guard rather than publishing an unverified safety claim.

**Tier Justification**: the selector, run once over this phase's whole `Files to modify` set,
returns `test-guard-destructive-git.sh`, `test-guard-gh-write.sh`, `test-guard-git-push.sh`,
`test-orchestrate-build-dispatch.sh`, `test-please-grant.sh`, `test-postflight-landing-gate.sh`
and `test-update-task-status.sh` — the three existing `pg_grant_consume_argv` call sites' own
suites are in that set, which is exactly the regression surface an additive change to this
library can break (the output was mixed, so the unmapped-path sentinel is not reproduced here).

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/push-grant-lib.sh` - add `pg_grant_consume_argv_once`, the `PG_ARGV_CONSUME_MEMO` store, and the `PG_CONSUME_ONCE_REUSED` discriminator
- `agent-system/extensions/core/scripts/tests/test-push-grant-consume-once.sh` - new suite, six cases

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-push-grant-consume-once.sh,test-guard-destructive-git.sh,test-guard-gh-write.sh,test-guard-git-push.sh,test-orchestrate-build-dispatch.sh,test-please-grant.sh,test-postflight-landing-gate.sh,test-update-task-status.sh`
  passes clean. The source-store runner is named deliberately, not `verify-touched.sh`: this
  phase's edit is a source-store edit and the redeploy phase has not run, so a deployed-mirror
  run would prove nothing about it (plan-format.md's own WARNING on `verify-touched.sh`'s
  deploy-tree-first resolution). The seven pre-existing suites in that list were measured green
  at the starting commit (see `## Decisions`), so an absolute clean pass is the honest criterion.
- `git diff -- agent-system/extensions/core/scripts/lib/push-grant-lib.sh` shows only additions —
  no modified or deleted line in `pg_grant_consume_argv` or any existing function.

---

### Phase 2: Both gates spend one grant; PHASE 0.4's refusal names remedies that work [COMPLETED]

**Goal**: Make a single minted grant cover the whole finalizing `postflight <N> implement`
invocation across PHASE 0.4 and PHASE 0.6, and replace PHASE 0.4's refusal message — which today
names only routes that cannot work — with one that leads with the two that do.

**Tasks**:
- [x] PHASE 0.4 (lead-call gate): switch its consume call from `pg_grant_consume_argv` to
      `pg_grant_consume_argv_once`, keeping the surrounding `declare -F` guard, the
      `--dry-run` exclusion, and the two signal checks exactly as they are. Guard on
      `declare -F pg_grant_consume_argv_once` specifically, so a repository on an older deploy of
      the library degrades to "no grant" rather than erroring. *(completed)*
- [x] PHASE 0.6 (landing gate): switch its consume call to `pg_grant_consume_argv_once` as its
      own task item, with the same `declare -F` guard change. This is the second direction of the
      pair and is sized and verified separately from PHASE 0.4's: the two gates differ in when
      they run (0.4 before any predicate, 0.6 only after `task-landing-verify.sh` has already run
      to completion and returned a conclusive refusal code), and the grant must never suppress
      0.6's predicate run or its `LANDING-REFUSED` output. *(completed)*
- [x] Make both gates' `[grant-consumed]` NOTE text accurate against `PG_CONSUME_ONCE_REUSED`:
      a fresh consume keeps today's wording; a memo hit says the grant was consumed EARLIER IN
      THIS INVOCATION and names the gate that spent it, so the stderr record never implies a
      second consumption that no audit event backs. *(completed: UTS_TSW_CONSUMED_AT tracks
      which gate performed the real consume)*
- [x] Rewrite PHASE 0.4's refusal message so the remedies are ordered by what actually works,
      with the operator-only hatch last:
      1. Route the write through a legitimate lead-side issuer, which carries
         `UPDATE_TASK_STATUS_LEAD_CALL=1` itself — naming `reconcile-task-status.sh`,
         `orchestrator-postflight.sh`'s Stage 7, `command-gate-out.sh`, and `skill-base.sh`'s
         `skill_postflight_update()`. The message MUST name the ISSUERS, never the variable as
         something the reader may set: an agent setting it directly is laundering the signal, and
         the message must not read as an invitation to do that.
      2. `bash .claude/scripts/reconcile-task-status.sh <N> <session_id>`, **with its precondition
         stated inline**: it reaches a `status=implementing` task only when a summary artifact
         exists for it (its own trigger is "status=implementing but summary exists, replaying
         postflight"), and it applies its own phase-accounting, deploy-overlap and landing-proof
         checks before writing. A task with phases closed but no summary is not reached by this
         route, and the message must say so rather than overclaim it.
      3. `/please task-status <exact invocation>` — now a route that completes in-session (Phase
         3), described as such.
      4. The `preflight <N> implement <session_id> --file-scope-add=[...]` no-transition call, for
         the mid-dispatch scope-widening case it actually serves (it performs no completion, and
         the message should keep saying so).
      5. `UPDATE_TASK_STATUS_ALLOW_DIRECT=1`, kept last, kept labelled OPERATOR-ONLY, kept with
         the "an agent MUST NOT set it" sentence verbatim.
      *(completed: all five remedies present in that order)*
- [x] Update the block comment above PHASE 0.4 so its prose matches the new call and the new
      message; keep the existing statement of the gate's purpose unchanged. *(completed; also
      updated the general push-grant-lib.sh defensive-sourcing comment for consistency)*
- [x] Extend `test-update-task-status.sh`'s Case 25 with the one-grant-two-gates integration
      case: mint exactly ONE `task_status_write` grant, run a finalizing
      `postflight <N> implement` that traverses PHASE 0.4 and then reaches PHASE 0.6, and assert
      the state write happened (status reached `completed`) with exactly one
      `push_grant_consumed` record for that argv. This is the direct demonstration DONE WHEN's
      second clause asks for. *(completed: Case 25f)*
- [x] Add refusal-message content assertions to `test-update-task-status.sh`: an unsignalled,
      ungranted finalizing call still exits 8 and still writes nothing, AND its stderr names the
      lead-side issuers and `reconcile-task-status.sh` with its summary precondition. The
      exit-8-and-no-write half is the "every existing refusal still refuses" check for this gate.
      *(completed: Case 25g)*
- [x] Extend `test-postflight-landing-gate.sh` for the PHASE 0.6 half: a grant already spent at
      PHASE 0.4 in the same invocation still authorizes PHASE 0.6, and `task-landing-verify.sh`'s
      own refusal exit code and `LANDING-REFUSED` output still appear on stderr (not suppressed).
      *(completed: new case demonstrates fresh-consume-at-0.4 then memo-hit-at-0.6, with exactly
      one push_grant_consumed audit record)*

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: interface

**Commit Mode**: per-substep

**Scope Hypothesis**: exactly two `pg_grant_consume_argv` call sites in `update-task-status.sh`
pass `task_status_write` (observed at the starting commit at lines 1531 and 1783). Confirm with
`grep -n 'pg_grant_consume_argv' agent-system/extensions/core/scripts/update-task-status.sh` at
HEAD before editing, and treat the line numbers as stale hints, not addresses. Deliberately
EXCLUDED from this phase: any consume point at PHASE 0.5 and at either tamper guard — the task
list above touches neither, and no task in it requires one.

**Tier Justification**: the gate's refusal contract is consumed across the lifecycle rather than
inside one module, so the covering set is the changed script's own suite plus its enumerated
direct dependents; the selector, run once over this phase's whole `Files to modify` set, returns
`test-backfill-file-scope.sh`, `test-dependency-liveness-lib.sh`, `test-force-phases.sh`,
`test-gate-out-derived-staleness.sh`, `test-gate-out-repair-reporting.sh`,
`test-gate-out-self-attribution.sh`, `test-handoff-dispatch-identity.sh`,
`test-lean-plan-compliance-check.sh`, `test-lint-agent-contracts.sh`,
`test-lint-fixture-dependency-declaration.sh`, `test-lint-lifecycle-status-var.sh`,
`test-orchestrate-batch-gate.sh`, `test-orchestrate-close-status-bind.sh`,
`test-orchestrate-context-growth.sh`, `test-orchestrate-cycle-plan.sh`,
`test-orchestrate-cycle-postflight.sh`, `test-orchestrate-recover-message-findings.sh`,
`test-orchestrate-suggest-next-batch.sh`, `test-orchestrate-unwind-dispatch.sh`,
`test-please-grant.sh`, `test-postflight-deploy-gate.sh`, `test-postflight-landing-gate.sh`,
`test-reconcile-handoff-status.sh`, `test-redeploy-checkpoint-promotion.sh`,
`test-resume-scan-nonconformance.sh`, `test-skill-base-lifecycle.sh` and
`test-update-task-status.sh` — of which `test-update-task-status.sh`,
`test-postflight-landing-gate.sh`, `test-postflight-deploy-gate.sh`,
`test-orchestrate-cycle-postflight.sh`, `test-reconcile-handoff-status.sh`,
`test-gate-out-derived-staleness.sh` and `test-skill-base-lifecycle.sh` are the gate's own
callers' suites.

**Files to modify**:
- `agent-system/extensions/core/scripts/update-task-status.sh` - PHASE 0.4 and PHASE 0.6 consume calls, both NOTE texts, PHASE 0.4's refusal message and its block comment
- `agent-system/extensions/core/scripts/tests/test-update-task-status.sh` - Case 25 one-grant-two-gates integration case and the refusal-message content assertions
- `agent-system/extensions/core/scripts/tests/test-postflight-landing-gate.sh` - the PHASE 0.6-after-0.4 case and the not-suppressed assertions

**Verification**:
- The full 27-suite selector output for this phase's path set (enumerated in the Tier
  Justification above) passes clean, run from the SOURCE STORE:
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <that list>`.
  **Declared true-read mechanism**: mechanism (ii) of plan-format.md's true-read
  obligation — every invocation in this phase targets the source store's own edited copy
  directly, never the deployed `.claude/scripts/` mirror, which still carries Phase 1's and this
  phase's pre-edit content until Phase 5 redeploys. All 27 were measured green at the starting
  commit (see `## Decisions`), so an absolute clean pass is the honest criterion.
- The new Case 25 integration case passes: one minted grant, one `push_grant_consumed` record,
  status reaches `completed`.
- The refusal-message assertions pass: exit 8, nothing written, and the stderr naming of the two
  working remedies.

---

### Phase 3: `/please task-status` executes the authorized invocation [COMPLETED]

**Goal**: Remove the dead-end gate. `/please task-status <invocation>` displays the exact
command, asks once via `AskUserQuestion`, and runs it — like every other `/please` class — so the
user sees the status transition complete with no terminal command of their own.

**Tasks**:
- [x] Widen `please.md`'s `allowed-tools` frontmatter with an entry for the status-write script,
      spelled to mirror the existing `Bash(.claude/scripts/git-push-granted.sh:*)` entry's own
      form (the precedent for a `bash <path> ...` invocation in this same file). Add nothing
      broader: one named script path, not a directory or a wildcard. *(completed)*
- [x] Rewrite the section currently titled "Non-Git Open Form (`task-status`): No Execution From
      This Command" into an execution flow, retitled to say what it now does. Keep the argv
      binding description unchanged (exact invocation argv, never a looser tuple). *(completed:
      retitled "Executes After One Confirmation")*
- [x] STEP 2 of that section: compute `argv` as `$ARGUMENTS` with the `/please` prefix already
      removed by the harness and the leading `task-status ` stripped, internal whitespace
      collapsed to single spaces — the identical normalization `please-grant.sh` applied at mint
      time. Display `Action: run exactly: bash .claude/scripts/update-task-status.sh {argv-tail}`,
      where `{argv-tail}` is `argv` with its leading `update-task-status.sh` token removed.
      *(completed)*
- [x] State the correctness condition explicitly in that section: the script captures
      `UTS_ORIGINAL_ARGV_TEXT` as `basename($0) $*`, so running
      `bash .claude/scripts/update-task-status.sh <argv-tail>` reproduces the bound argv exactly
      and the grant matches. If `argv`'s first token is NOT `update-task-status.sh`, STOP and ask
      the user to retype — do not guess a correction, which would be unminted and would fail
      closed at consume time for an unrelated reason. *(completed)*
- [x] STEP 3: `AskUserQuestion` with `"Yes, run bash .claude/scripts/update-task-status.sh
      {argv-tail}"` / `"Cancel"`. Keep the Cancel arm's existing revoke behaviour
      (`bash .claude/scripts/git-push-granted.sh --revoke`) unchanged. *(completed)*
- [x] STEP 4: run the command directly, and on failure display its stderr verbatim and STOP — no
      retry with a different spelling, no widening of the request, matching the open-class form's
      own failure handling in the same file. *(completed)*
- [x] Update the `task-status` row of the grant table near the top of `please.md` so its
      consumption description matches: one grant covers the whole invocation's gate sequence
      (PHASE 0.4 and PHASE 0.6), and this command now runs that invocation after one
      confirmation. PHASE 0.5 and both tamper guards stay named as unconditionally unreachable.
      *(completed)*
- [x] Update `please-grant.sh`'s `task_status_write` echo arm so the mint-time text matches the
      new reality: `/please` will run the invocation after one confirmation, and one grant covers
      the whole invocation's gate sequence rather than one gate. *(completed)*
- [x] Add a mint-echo content assertion to `test-please-grant.sh` for the new text, and confirm
      the existing `task_status_write` cases in that suite — the never-list refusals, the
      missing-prefix non-match, the `--repo-dir` refusal, and the cross-class non-consumption
      check — still pass unchanged. That set is the "every existing refusal still refuses" check
      for the mint hook. *(completed: 83/83 pass; the new assertion runs against the
      source-store copy directly, deploy-tree-first PHOOK would otherwise prove nothing
      pre-redeploy)*

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: interface

**Scope Hypothesis**: the `allowed-tools` pattern spelling for a `bash <path> ...` invocation is
expected to mirror `Bash(.claude/scripts/git-push-granted.sh:*)` — the live precedent in this same
frontmatter at the starting commit. Confirm that entry is still spelled that way at HEAD before
adding the new one, and mirror whatever is actually there rather than this hypothesis.

**Tier Justification**: the `allowed-tools` widening and the mint-echo text form a two-file
contract spanning the command document and the hook, so the covering set is the hook's own suite
plus its enumerated direct dependents; the selector, run once over this phase's whole
`Files to modify` set, returns `test-deploy-propagation.sh`, `test-guard-destructive-git.sh`,
`test-guard-git-push.sh`, `test-lint-hook-registration-paths.sh`,
`test-orchestrate-build-dispatch.sh`, `test-please-grant.sh`, `test-record-stash-provenance.sh`
and `test-solver-offload-provider-seam.sh` (the output was mixed — at least one path mapped to no
suite — so this list names the real suites and does not reproduce the sentinel).

**Files to modify**:
- `agent-system/extensions/git/commands/please.md` - `allowed-tools` frontmatter, the rewritten `task-status` section, and the grant table's `task-status` row
- `agent-system/extensions/git/hooks/please-grant.sh` - the `task_status_write` mint-echo arm
- `agent-system/extensions/git/scripts/tests/test-please-grant.sh` - mint-echo content assertion

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-deploy-propagation.sh,test-guard-destructive-git.sh,test-guard-git-push.sh,test-lint-hook-registration-paths.sh,test-orchestrate-build-dispatch.sh,test-please-grant.sh,test-record-stash-provenance.sh,test-solver-offload-provider-seam.sh`
  passes clean. All eight were measured green at the starting commit (see `## Decisions`).
  Source-store runner named deliberately, as in Phases 1-2.
- `please.md`'s rewritten section contains no sentence asserting that nothing executes from this
  command, and its displayed command is a literal `bash .claude/scripts/update-task-status.sh ...`
  line — read the rendered section end to end, not only the diff hunks, since the retitle makes
  the old claim's survival elsewhere in the section the realistic failure.
- The section's STOP condition for a first token other than `update-task-status.sh` is present.

---

### Phase 4: Standards, the hold-lift asymmetry, and the timing record [COMPLETED]

**Goal**: Bring the standard and the status-model docs in line with the finished mechanism, state
the hold-lift asymmetry where the "at most one interactive acceptance" claim already lives, and
record the before-and-after timings DONE WHEN asks for.

**Tasks**:
- [x] Rewrite `push-consent-relay.md`'s "The First Non-Git Grant Class: `task_status_write`"
      section: one grant covers a whole invocation's gate sequence (consume-once, check-many),
      and `/please task-status` executes the authorized invocation after one confirmation. Update
      the worked `user_decision` example so its option text matches a route that completes.
      *(completed)*
- [x] Review that section's "Disposition of Every Operator-Only Hatch" table and reach a stated
      conclusion on each row. Expected conclusion: all three rows stay as they are — this task
      changes the approval PATH, not any hatch — but state it, rather than leaving the table
      silently unexamined beside a rewritten section. *(completed: stated conclusion added
      immediately before the table; all three rows confirmed unchanged; row 1's "this one gate
      only" corrected to "these two gates")*
- [x] Add the LIFTING counterpart to `task-status-model.md`'s "One-Acceptance Admission" section:
      lifting a hold is itself free (`preflight <N> unhold <session_id>` carries no grant
      requirement and restores `prior_status` without consulting PHASE 0.4), but a held
      implement-phase task restores to `implementing`, and the write that FINISHES it is the
      finalizing `postflight <N> implement` the gates guard. State the asymmetry as the defect
      and the in-session clearability (Phases 1-3) plus `reconcile-task-status.sh` with its
      summary precondition as its resolution. Do NOT weaken the gate or carve a hold-specific
      exemption into it. *(completed: new "Lifting a Held Task: the Finalizing-Write Counterpart"
      subsection)*
- [x] Review `status-markers.md`'s own "One-Acceptance Admission" paragraph and
      `merge-sources/claudemd.md`'s `[HOLD]` bullet — the two other homes of the same claim —
      against the new text, and reach a stated conclusion about each. Both assert "never a
      hand-run script" for ADMITTING; decide per file whether the LIFTING asymmetry needs a
      sentence there or whether the `task-status-model.md` pointer each already carries suffices.
      Record the conclusion either way; do not leave either unexamined. *(completed: both files
      reviewed; both already point to task-status-model.md for "the full mechanism" and neither
      overclaims about LIFTING specifically — conclusion: pointer suffices, no edit needed in
      either file)*
- [x] Review `push-consent-relay.md`'s registration descriptions against the rewritten content:
      its `index-entries.json` `summary` field (which today enumerates the class list including
      `task_status_write`) and any `README.md` row for it. No README row exists for this path at
      the starting commit; confirm that at HEAD and record "no README change required" only after
      reading. Reach a stated conclusion on the `summary` field rather than assuming it is stable.
      *(completed: `agent-system/extensions/core/README.md` confirmed to carry no row for
      push-consent-relay.md at HEAD, no README change required; the `summary` field's existing
      wording -- "the non-git task_status_write class" -- makes no execution/non-execution claim
      and stays accurate as written, no edit needed)*
- [x] Regenerate the coupled `line_count` fields in the editing phase itself:
      `bash .claude/scripts/generate-context-line-counts.sh --write --only standards/push-consent-relay.md,standards/status-markers.md`
      (the script runs from the deployed tree but reads and rewrites the SOURCE
      `index-entries.json`, so no redeploy is needed first), then confirm with
      `generate-context-line-counts.sh --check`. Run it only for the notes this phase actually
      edited; if the `status-markers.md` review concludes no edit, narrow the `--only` list
      accordingly. *(completed: status-markers.md review concluded no edit, so narrowed to
      `--only agent-system/extensions/core/context/standards/push-consent-relay.md` -- the
      `--only` value must be the path relative to the repo root, not the bare index-entry path;
      `--check` now reports 653/653 exact)*
- [x] Record before-and-after timings for the two surfaces DONE WHEN names — the gate sequence
      (`update-task-status.sh`'s PHASE 0.4 and PHASE 0.6) and the grant hook
      (`please-grant.sh`) — into
      `specs/916_make_the_completion_consent_path_clearable_in_session/records/gate-timings.md`.
      "Before" is measured at the starting commit `b23d07b9c` (via `git stash`-free means: a
      worktree or `git show` of the pre-edit file into a temp path, never a destructive git
      operation on the dirty tree); "after" is measured at this phase's HEAD. Record each gate's
      and the hook's wall time and the verdict it reached. *(completed)*
- [x] Record the verdict-unchanged check beside those timings: every refusal that refused before
      still refuses. The concrete checks are the ones Phases 2 and 3 added — PHASE 0.4's exit 8
      with no write on an unsignalled, ungranted call; PHASE 0.6's exit 7 with
      `task-landing-verify.sh`'s own output intact; and `please-grant.sh`'s four
      `task_status_write` refusal cases (never-list, missing prefix, `--repo-dir`, cross-class
      non-consumption). State the before and after verdict for each, not only "unchanged".
      *(completed: all four refusal cases and both gates confirmed identical before/after)*

**Timing**: 1.5 hours

**Depends on**: 3

**Verification Tier**: local

**Scope Hypothesis**: two `index-entries.json` `line_count` fields are expected to change —
`standards/push-consent-relay.md` (349 at the starting commit) and `standards/status-markers.md`
(661) — and the second only if the review above concludes an edit is needed there. Confirm with
`generate-context-line-counts.sh --check`, which is authoritative over these figures. The one
contingency path this phase names,
`specs/916_make_the_completion_consent_path_clearable_in_session/records/gate-timings.md`,
materializes unconditionally and is declared below. `agent-system/extensions/core/README.md` is
deliberately NOT declared: a plan-time read confirmed it carries no row for
`push-consent-relay.md`, so no edit to it is anticipated, and declaring it would widen this
phase's covering suite set by roughly nineteen suites in the README-lint, slice and
task-proposal families for a file this phase does not expect to touch (measured at plan time, see
`## Decisions`). If the HEAD re-read in the task list above finds a row after all, admit the path
with `preflight 916 implement <session_id> --file-scope-add='["agent-system/extensions/core/README.md"]'`
rather than editing it undeclared.

**Tier Justification**: the edits are prose plus one regenerated metadata field, and the
selector, run once over this phase's whole `Files to modify` set, returns
`test-context-reachability.sh`, `test-dependency-liveness-lib.sh`, `test-deploy-orphans.sh`,
`test-engine-written-state-paths-lib.sh`, `test-force-phases.sh`,
`test-generate-context-line-counts.sh`, `test-index-entries-schema.sh`,
`test-install-uninstall-extension.sh`, `test-lint-lifecycle-status-var.sh`,
`test-manifest-scripts-sync.sh`, `test-orchestrate-build-dispatch.sh`,
`test-orchestrate-cycle-plan.sh`, `test-orchestrate-cycle-postflight.sh`,
`test-plan-file-scope-harvest.sh` and `test-roadmap-command-registration.sh` (the output was
mixed, so the unmapped-path sentinel is not reproduced here); the regenerated `line_count` has
its own exact covering check in `generate-context-line-counts.sh --check`, and
`test-index-entries-schema.sh` and `test-context-reachability.sh` cover the registry edit itself.

**Files to modify**:
- `agent-system/extensions/core/context/standards/push-consent-relay.md` - the `task_status_write` section and the operator-only-hatch table conclusion
- `agent-system/extensions/core/docs/architecture/task-status-model.md` - the LIFTING counterpart under "One-Acceptance Admission"
- `agent-system/extensions/core/context/standards/status-markers.md` - reviewed against the new text; edited only if the review concludes a sentence is needed
- `agent-system/extensions/core/merge-sources/claudemd.md` - reviewed against the new text; edited only if the review concludes a sentence is needed
- `agent-system/extensions/core/index-entries.json` - regenerated `line_count` for each edited note, and the `summary` field review conclusion for `standards/push-consent-relay.md`
- `specs/916_make_the_completion_consent_path_clearable_in_session/records/gate-timings.md` - the before-and-after timing record and the verdict-unchanged table

**Verification**:
- The 15-suite selector output for this phase's path set (enumerated in the Tier Justification
  above) passes clean, run from the source store:
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <that list>`. All fifteen
  were measured green at the starting commit (see `## Decisions`).
- `bash .claude/scripts/generate-context-line-counts.sh --check` reports no drift.
- The deployed-vs-source drift gate is NOT asserted clean here: this phase makes source-store
  edits that Phase 5 has not yet deployed, so that gate is deferred by name to Phase 5's
  redeploy, which is the phase declaring `` `__WHOLE_TREE__` ``.
- `records/gate-timings.md` exists, is non-empty, and carries a before figure, an after figure,
  and a verdict for each of the three surfaces (PHASE 0.4, PHASE 0.6, `please-grant.sh`).

---

### Phase 5: Redeploy and close [COMPLETED WITH EXCLUSIONS]

**Goal**: Regenerate the deployed `.claude/**` tree from the edited source store so every change
in Phases 1-4 is actually live, and close out against the full gate set.

**Tasks**:
- [x] Redeploy: `timeout 540 bash .claude/scripts/deploy-headless.sh` (Bash tool `timeout`
      parameter raised to 600000, per `context/patterns/external-process-wait.md` Rule 1).
      *(completed; a first redeploy surfaced 2 real shellcheck findings (SC2034, SC2155) in
      Phase 1's own additions, fixed and committed before a second, final redeploy)*
- [x] Confirm the deployed copies now carry the edits: the new `pg_grant_consume_argv_once` is
      present in `.claude/scripts/lib/push-grant-lib.sh`, both gates in
      `.claude/scripts/update-task-status.sh` call it, and `.claude/commands/please.md`'s
      `task-status` section is the rewritten one. *(completed: confirmed via grep against the
      deployed .claude/ tree)*
- [x] Run the deployed-tree narrowed check over this task's whole touched-path set and record
      its verdict. *(completed: see `#### Reasoned Exclusions` below -- the scoped check did not
      exit clean, but every failure traces to a pre-existing, foreign gap unrelated to this
      task's own edits)*
- [x] Record the deployed-vs-source drift gate's verdict, deferred to this phase from Phases 2-4.
      *(completed: DEFERRED -- a full `verify-deploy.sh` run self-deferred on multiple
      `batch-gate-pending` markers from other in-flight orchestrator sessions in this multi-task
      batch; owed to the once-per-invocation batch close, never forgiven)*
- [x] If the redeploy surfaces drift in any file this task did not touch (the four uncommitted
      source-store paths the dispatch's dirty-tree warning named are not this task's), report it
      and do NOT stage or commit it — those paths stay out of this task's commits. *(completed:
      the four dirty-tree-warning paths were never staged by any of this task's commits; a
      fifth, unrelated foreign condition -- task 888's translation extension -- was found and
      reported instead, see Reasoned Exclusions)*

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| `verify-touched.sh`'s scoped check over this task's touched-path set exits 1 (3 failing suites: `test-gate-cache-equivalence.sh`, `test-routing-resolution.sh`, `test-verify-deploy-context-budget.sh`) rather than clean | Every one of the 3 failures traces to the SAME pre-existing, foreign gap: task 888 (translation extension) declares `routing_agents` entries for `port-research-agent`/`port-implementation-agent` in `agent-system/extensions/translation/manifest.json`, but never created the corresponding agent files under `agent-system/extensions/translation/agents/`. This task never touches the `translation` extension; the selector pulled these suites in only because `index-entries.json`/`manifest.json` are broad, project-gate-covered paths. All of task 916's OWN suites (`test-push-grant-consume-once.sh`, `test-update-task-status.sh`, `test-postflight-landing-gate.sh`, `test-please-grant.sh`) pass clean in the same run. | `git log --oneline -- agent-system/extensions/translation/` shows task 888's completion commit (`7367543a4`) as an ancestor of this task's HEAD, predating any of this task's own edits; `check-extension-docs.sh` and `lint-routing-wiring.sh` run directly (outside the touched-path selector) reproduce the identical translation-extension failures with no task-916 file in the picture; `agent-system/extensions/translation/agents/` does not exist on disk. Recorded via `issue-record.sh` (class "scope excursion", severity minor). |

**Timing**: 0.5 hours

**Depends on**: 4

**Verification Tier**: full

**Scope Hypothesis**: the redeploy regenerates the whole `.claude/**` tree; no individual
deployed path is enumerable in advance, which is why the reserved sentinel below is the honest
declaration rather than a real wide path.

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`

**Verification**:
- `bash .claude/scripts/verify-touched.sh <this task's touched-path set>` passes clean. The
  deployed mirror is now current, so `verify-touched.sh`'s deploy-tree-first resolution is a true
  read here for the first time in this plan.
- The deployed-vs-source drift gate reports clean for this task's own paths.
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  above plus an explicit deferral of the complete gate set to the orchestration close; it does
  NOT invoke the full battery independently as its own criterion. A standalone, non-orchestrated
  run of this phase runs the complete set (`bash .claude/scripts/verify-deploy.sh`) directly
  instead.

---

## Testing & Validation

- [ ] One minted `task_status_write` grant traverses PHASE 0.4 and PHASE 0.6 in a single
      finalizing `postflight <N> implement` invocation and reaches the state write, with exactly
      one `push_grant_consumed` audit record for that argv (Phase 2's Case 25 integration case).
- [ ] An unsignalled, ungranted finalizing call still exits 8 and writes nothing (Phase 2).
- [ ] PHASE 0.6 still surfaces `task-landing-verify.sh`'s own refusal code and `LANDING-REFUSED`
      output when a grant authorizes the bypass (Phase 2).
- [ ] `please-grant.sh`'s four `task_status_write` refusal cases still refuse (Phase 3).
- [ ] A memo entry cannot be preloaded from the environment (Phase 1, case (f)).
- [ ] The memo does not pass a different argv or a different action class (Phase 1, cases (c),
      (d)).
- [ ] `generate-context-line-counts.sh --check` reports no drift (Phase 4).
- [ ] Before-and-after timings and verdicts recorded for PHASE 0.4, PHASE 0.6 and
      `please-grant.sh` (Phase 4).

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lib/push-grant-lib.sh` — `pg_grant_consume_argv_once`
- `agent-system/extensions/core/scripts/tests/test-push-grant-consume-once.sh` — new suite
- `agent-system/extensions/core/scripts/update-task-status.sh` — both gates, both NOTE texts,
  PHASE 0.4's rewritten refusal message
- `agent-system/extensions/git/commands/please.md` — `/please task-status` executes
- `agent-system/extensions/git/hooks/please-grant.sh` — mint-echo text
- `agent-system/extensions/core/context/standards/push-consent-relay.md` — the standard
- `agent-system/extensions/core/docs/architecture/task-status-model.md` — the hold-lift
  asymmetry
- `specs/916_make_the_completion_consent_path_clearable_in_session/records/gate-timings.md` —
  timings and verdict-unchanged record

## Decisions

**Starting commit**: `b23d07b9c3be74ec20b8967d0380df43415535f8` (`b23d07b9c`).

**Baseline measurement, taken at plan time against that commit.** Every suite this plan's phase
criteria name was measured green before any edit, so each phase states an absolute clean pass
rather than a baseline-relative count. Two narrowed source-store runs:

- `test-guard-destructive-git.sh`, `test-guard-gh-write.sh`, `test-guard-git-push.sh`,
  `test-orchestrate-build-dispatch.sh`, `test-please-grant.sh`, `test-postflight-landing-gate.sh`,
  `test-update-task-status.sh`, `test-deploy-propagation.sh`,
  `test-lint-hook-registration-paths.sh`, `test-record-stash-provenance.sh`,
  `test-solver-offload-provider-seam.sh`, `test-dependency-liveness-lib.sh`,
  `test-force-phases.sh`, `test-orchestrate-cycle-plan.sh`, `test-orchestrate-cycle-postflight.sh`
  — **15 passed, 0 failed, 0 skipped, 15 total**.
- `test-backfill-file-scope.sh`, `test-gate-out-derived-staleness.sh`,
  `test-gate-out-repair-reporting.sh`, `test-gate-out-self-attribution.sh`,
  `test-handoff-dispatch-identity.sh`, `test-lean-plan-compliance-check.sh`,
  `test-lint-agent-contracts.sh`, `test-lint-fixture-dependency-declaration.sh`,
  `test-lint-lifecycle-status-var.sh`, `test-orchestrate-batch-gate.sh`,
  `test-orchestrate-close-status-bind.sh`, `test-orchestrate-context-growth.sh`,
  `test-orchestrate-recover-message-findings.sh`, `test-orchestrate-suggest-next-batch.sh`,
  `test-orchestrate-unwind-dispatch.sh`, `test-postflight-deploy-gate.sh`,
  `test-reconcile-handoff-status.sh`, `test-redeploy-checkpoint-promotion.sh`,
  `test-resume-scan-nonconformance.sh`, `test-skill-base-lifecycle.sh`
  — **20 passed, 0 failed, 0 skipped, 20 total**.
- `test-context-reachability.sh`, `test-deploy-orphans.sh`,
  `test-engine-written-state-paths-lib.sh`, `test-generate-context-line-counts.sh`,
  `test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`,
  `test-manifest-scripts-sync.sh`, `test-plan-file-scope-harvest.sh`,
  `test-roadmap-command-registration.sh`
  — **9 passed, 0 failed, 0 skipped, 9 total**.

Together these cover the union of every phase's measured selector output. The four uncommitted
source-store paths the dispatch's dirty-tree warning named (the `check-gate-evidence.sh` /
`gate-evidence-lib.sh` family and its suite) appear in no phase's selector output and did not
affect any of the three measurements.

**Two files were deliberately left out of a phase's `Files to modify` because declaring them
costs covering-suite breadth with no functional gain.** Both figures are measured, not estimated —
the selector was run with and without each path over the phase's whole set:

- `agent-system/extensions/core/scripts/tests/suite-cost-hints.txt` (Phase 1): adding it takes
  the phase's covering set from 7 suites to 15, pulling in the `run-all`/`verify-deploy` family
  (`test-measure-gate-costs.sh`, `test-run-all-parallel.sh`, `test-run-all-selection.sh`,
  `test-script-inventory.sh`, `test-solver-offload-replay-gate.sh`,
  `test-verify-deploy-context-budget.sh`, `test-verify-deploy-gate-selection.sh`,
  `test-verify-touched.sh`). The hint is advisory only — its absence produces an INFO line from
  `run-all.sh`, never a failure.
- `agent-system/extensions/core/README.md` (Phase 4): adding it takes the phase's covering set
  from 15 suites to 34, pulling in the README-lint, slice and task-proposal families. A plan-time
  read confirmed the file carries no row for `push-consent-relay.md`, so no edit is anticipated;
  Phase 4's task list still re-reads it at HEAD and names the `--file-scope-add` admission route
  if that read disagrees.

**Why a new function instead of changing `pg_grant_consume_argv`.** Its three existing call sites
(`guard-git-push.sh`, `guard-destructive-git.sh` x2) are single-gate, single-process consumers.
Memoizing there would be inert — each spends at most one grant per process — so the change would
buy nothing and would put three working guards at risk. The distinct name also makes the
one-invocation-many-gates semantics visible where it is called.

**Why not defer PHASE 0.4's consumption to PHASE 0.6.** PHASE 0.4 would need a non-consuming
probe, and the ordinary success path — PHASE 0.4 clears, `task-landing-verify.sh` passes, PHASE
0.6's grant branch never runs — would leave the grant live and reusable. That weakens single-use,
which this task is not permitted to do.

**Defect 3 is resolved by Defects 1 and 2's fixes plus documentation, not by a hold-specific
carve-out.** The gate stays exactly as strict for a held task as for any other. What changes is
that the operator can now clear it in-session, and that the asymmetry between ADMITTING a held
task (one interactive acceptance, documented) and LIFTING one (previously a dead end at the
finalizing write) is stated where the claim lives.

## Rollback/Contingency

Each phase commits on its own green sub-steps, so a failed phase leaves every earlier phase
landed and revertible independently. Phase 1 is purely additive to `push-grant-lib.sh` — reverting
it cannot change any existing guard's behaviour. Phase 2's two call-site switches are the only
behavioural change to a live gate; reverting that single file restores today's behaviour exactly,
at the cost of reinstating the two-gate loop. If a phase needs a working-tree rollback, take a
snapshot first (`bash .claude/scripts/git-snapshot.sh 916`) — that default, reverting form is for
a genuine rollback only; an ordinary defensive checkpoint before risky work uses `--no-revert`.
Phase 5's redeploy is idempotent and re-runnable; a redeploy that surfaces drift in paths this
task did not touch is reported, never staged.
