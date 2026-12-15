# Implementation Plan: Task #841

- **Task**: 841 - Make `update-task-status.sh`'s no-op branch report a failed state write as a failure instead of printing OK and exiting 0, and close the validator gap that let the malformed input through unreported.
- **Status**: [IMPLEMENTING]
- **Effort**: 4 hours
- **Dependencies**: None
- **Research Inputs**: specs/841_update_task_status_no_op_branch_silent_write_failure/reports/01_no-op-branch-silent-write-failure.md
- **Artifacts**: plans/01_no-op-branch-failure-propagation.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/state-management.md
  - .claude/rules/source-store-deploy-boundary.md
- **Type**: general
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Three self-contained edits, each with a directly-analogous precedent in the file it touches.
(1) The six `state-write.sh` call sites in `update_state_json()`'s no-op branch swallow a write
failure and fall through to `return 0`, so a caller-requested mutation that did not land still
prints `OK:` and exits 0; each gains a named `Error:` line plus a direct `exit 2`, copying the
named-error-then-`exit` shape already in the same function at lines 1890-1904. (2)
`validate-state.sh`'s Check 14 gains a type guard so a non-object `dependency_rationale` becomes a
named WARN instead of a jq crash its error-swallowing call site reads as PASS. (3)
`--depends-on-add` hard-refuses a pre-existing non-object `dependency_rationale` at
argument-validation time, in the shape the file already uses for its other flag validations. Done
when a forced write failure at each of the six sites exits nonzero with no `OK:` line, Check 14
names a string-valued `dependency_rationale` while still passing on absent/null, and the existing
idempotent-replay case passes unchanged.

**Edit target is the source store** (`rules/source-store-deploy-boundary.md`):
`.claude-extensions.json`'s `.extensions.core.source_dir` resolves to
`/home/benjamin/.config/nvim/agent-system/extensions/core`, confirmed at plan time. No
`.claude/**` path is hand-edited; Phase 3 regenerates the deployed mirror.

### Research Integration

The report's three fix shapes are adopted unchanged, including its refutation of the dispatch's
own suggested root cause: `// {}` does **not** admit a string silently — a string passes through
untouched and then crashes the downstream `keys`/`has()` call, and Check 14's
`2>/dev/null`-plus-`[[ -z ]]` call site is what converts that crash into a PASS. The report's
*optional* hardening (checking jq's exit status at that call site) is adopted as a required task:
the type guard alone leaves the crash-reads-as-pass footgun live for any future program change.

### Premise Re-Validation

Per the dispatch's Carried-Figure trigger on its DEFECT 2 paragraph, checked against live source:

- **Six no-op-branch `non-fatal` sites — CONFIRMED unchanged**
  (`update-task-status.sh:1573, 1606, 1623, 1639, 1669, 1673`), plus the two out-of-scope sites at
  `1898` (plan file) and `1941` (deploy_pending marker).
- **Check 14's `($entry.dependency_rationale // {}) as $dr` binding — CONFIRMED** at
  `validate-state.sh:1472`, with `log_pass` at `1495`.
- **"Three string-valued entries were present" — NOT reproducible here**: this repository's live
  `specs/state.json` currently holds zero non-object `dependency_rationale` values (the dispatch
  attributes the observation to a consuming repository). Consequence: every Defect-2 and
  boundary-refusal test must build its own synthetic fixture, and no step may "verify the fix" by
  running the validator against live `state.json`.

## Goals & Non-Goals

**Non-Goals** (goals are the Overview's definition of done):
- `state-write.sh`'s own behavior — it refused correctly and left the file untouched.
- The two advisory `non-fatal` sites outside the no-op branch (plan-file update, deploy_pending
  marker clear): genuinely not the caller's requested mutation.
- Promoting Check 14 from WARN to FAIL tier.
- A standards note documenting the caller-requested-mutation-vs-advisory discriminator (the
  report's Context Extension Recommendation) — worthwhile, separate task.

## Risks & Mitigations

- A caller relying on the current silent exit 0 is the defect, not a compatibility requirement;
  only the genuine-failure path changes, never the success/idempotent path.
- Check 14's guard may surface new WARNs where string values already landed — intended, and WARN
  tier is non-blocking until a separately-scoped promotion.
- A seventh no-op-branch site could be added later without the propagation shape; mitigated by the
  in-file recurrence comment Phase 1 adds, not mechanically preventable in this scope.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1, 2 |

Phases 1 and 2 own disjoint files and may run concurrently.

### Phase 1: Failure Propagation and Boundary Refusal in update-task-status.sh [COMPLETED]

**Goal**: every no-op-branch write that carries a caller-requested mutation reports its own
failure, and a pre-existing non-object `dependency_rationale` is refused before any transform runs.

**Tasks**:
- [x] At each of the six sites, keep (or reword) the `Warning:` line, then print
      `Error: task $task_number: <mutation-name> did not land (state-write.sh failed)` naming that
      site's own mutation and `exit 2` **directly** — not `return 1`, which would let line 1826's
      generic `Error: failed to update state.json ...` become the real final line. Exit 2 is
      already documented as "state.json update failed"; add no new code. *(completed: all six
      sites edited at update-task-status.sh; verified via Case 23a-23f)*
- [x] Add one comment at the top of the no-op branch requiring this propagation shape of any future
      site here, naming the discriminator: a swallowed failure is acceptable only where the failed
      thing is not what the caller asked for. *(completed)*
- [x] Add a validation block beside the `--depends-on-add` existence refusal (around lines 744-752),
      guarded by `[[ "$DEPENDS_ON_ADD_LEN" -gt 0 ]]`: read the task's current
      `dependency_rationale` from `STATE_FILE` and, if present and not a JSON object, print a named
      `Error:` and `exit 1` — the shape `--file-scope-add`/`--research-questions`/`--route-verdict`
      already use. This also defangs the dry-run preview path (lines 1521-1533), which makes the
      same unguarded read. *(completed: verified via Case 24)*
- [x] Extend `tests/test-update-task-status.sh`: six cases, one per in-scope site, forcing
      `state-write.sh` to fail deterministically inside the fixture (stub/wrap the fixture's own
      copy — its real transform logic is out of scope) and asserting nonzero exit AND no `OK:` line;
      one boundary case (sibling to 17a-17h) on a string-valued stored `dependency_rationale`
      asserting exit 1 and the named message; and confirm case 17c2 still passes unmodified.
      *(completed: Case 23a-23f, Case 24; 157 passed, 0 failed, 17c/17c2 unaffected)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-backfill-file-scope.sh,test-dependency-liveness-lib.sh,test-force-phases.sh,test-gate-out-derived-staleness.sh,test-gate-out-repair-reporting.sh,test-gate-out-self-attribution.sh,test-handoff-dispatch-identity.sh,test-lean-plan-compliance-check.sh,test-lint-agent-contracts.sh,test-lint-fixture-dependency-declaration.sh,test-lint-lifecycle-status-var.sh,test-orchestrate-batch-gate.sh,test-orchestrate-close-status-bind.sh,test-orchestrate-context-growth.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-cycle-postflight.sh,test-orchestrate-recover-message-findings.sh,test-orchestrate-suggest-next-batch.sh,test-orchestrate-unwind-dispatch.sh,test-postflight-deploy-gate.sh,test-postflight-landing-gate.sh,test-reconcile-handoff-status.sh,test-redeploy-checkpoint-promotion.sh,test-resume-scan-nonconformance.sh,test-skill-base-lifecycle.sh,test-update-task-status.sh` is the measured selector output over this phase's whole declared path set and already includes every orchestration consumer suite that reads this script's exit status, so no broader tier reaches anything this one misses for a single-file behavior change.

**Scope Hypothesis**: exactly six in-scope sites and two out-of-scope ones, at the line numbers
recorded under Premise Re-Validation above, and 26 selector-resolved suites. Confirm by re-running
`grep -n "non-fatal" agent-system/extensions/core/scripts/update-task-status.sh` and the selector
at HEAD before editing; line numbers in particular will have moved if a sibling task touched the
file.

**Files to modify**:
- `agent-system/extensions/core/scripts/update-task-status.sh` - six propagation sites, the
  recurrence-guard comment, the new boundary validation block
- `agent-system/extensions/core/scripts/tests/test-update-task-status.sh` - six forced-failure
  cases, one boundary-refusal case, idempotence re-confirmation

**Verification**:
- The suite list above passes when run through the **source-store** `run-all.sh`, not the deployed
  mirror. True-read mechanism (ii), already established: this suite's own SOURCE-STORE-FIRST
  OVERRIDE block already names `update-task-status.sh`, so each fixture exercises the edited
  source-store copy rather than the stale deployed one.
- Each of the six new cases: nonzero exit, and `OK:` absent from stdout.
- Case 17c2 (repeated identical `--depends-on-add` call) still passes unmodified.
- Any deployed-vs-source drift gate is DEFERRED BY NAME to Phase 3; this phase asserts no clean
  pass on one, since its own committed source-store edit is what turns it red.

---

### Phase 2: Check 14 Type Guard and Call-Site Exit-Status Check [COMPLETED]

**Goal**: a non-object `dependency_rationale` draws a named WARN instead of crashing Check 14's jq
program into a silent PASS, and a future crash on that program can no longer read as PASS either.

**Tasks**:
- [x] Bind `$entry.dependency_rationale` as `$raw` ahead of the `keys`-based comprehension; when
      `$raw != null and ($raw | type) != "object"`, emit one named finding stating the actual type
      and the expected shape; otherwise fall through to `($raw // {}) as $dr` and the existing
      comprehension unchanged. Keep the check at WARN tier. *(completed; verified via C14f)*
- [x] Harden the call site (around line 1493): capture jq's exit status and report a named finding
      when the program itself fails, rather than letting empty stdout plus `[[ -z ]]` reach
      `log_pass`. *(completed)*
- [x] Extend `tests/test-validate-state.sh` with a Check 14 fixture (sibling to C14a-C14e) whose
      `dependency_rationale` is a string, asserting the named WARN appears and the run still exits
      0; plus explicit absent and null fixtures asserting no finding. Resolve the validator under
      test via the existing `resolve_content_gated` source-store-first helper.
      *(completed: C14f string, C14e absent (pre-existing), C14g null; 126 passed, 0 failed)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-deploy-baseline-lib.sh,test-init-specs.sh,test-lint-roadmap-batch-proposals.sh,test-migrate-roadmap-next-to-state.sh,test-migrate-roadmap-to-milestones.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-suggest-next-batch.sh,test-roadmap-command-registration.sh,test-specs-artifact-corpus.sh,test-update-task-status.sh,test-validate-state.sh` is the measured selector output over this phase's whole declared path set and covers every consumer of the validator this phase edits, so no broader tier reaches anything it misses for a guarded, additive change to one jq program.

**Scope Hypothesis**: one Check 14 program and one call site, at `validate-state.sh:1466-1501` as
recorded above, and 11 selector-resolved suites. Confirm with
`grep -n "Check 14" agent-system/extensions/core/scripts/validate-state.sh` and a selector re-run
at HEAD; do not rely on the live `specs/state.json` to contain a malformed entry — build the
fixture.

**Files to modify**:
- `agent-system/extensions/core/scripts/validate-state.sh` - Check 14 type guard, call-site
  exit-status check
- `agent-system/extensions/core/scripts/tests/test-validate-state.sh` - string/absent/null Check 14
  fixtures

**Verification**:
- The suite list above passes when run through the **source-store** `run-all.sh`. True-read
  mechanism (ii): `resolve_content_gated` already tries `source-store` before `deployed`, so the
  fixtures exercise the edited copy.
- A string-valued `dependency_rationale` produces the named WARN and exit 0; absent and null
  produce no finding.
- Existing C14a-C14e fixtures pass unchanged.
- Any deployed-vs-source drift gate is DEFERRED BY NAME to Phase 3.

---

### Phase 3: Redeploy and Final Gate [COMPLETED]

**Goal**: regenerate the deployed tree so both edits take effect, then discharge this task's
scoped verification obligation and defer the complete gate set to the orchestration close.

**Tasks**:
- [x] Confirm `.extensions.core.source_dir` still resolves to this repository's own
      `agent-system/extensions/core` before regenerating. *(completed: confirmed)*
- [x] Run `bash .claude/scripts/deploy-headless.sh` under
      `context/patterns/bounded-build-waiter.md`'s bounded-wait idiom (hard timeout, writer liveness
      via `kill -0` on the captured PID, never `ps | grep` or `pgrep -f`, one waiter per log).
      *(completed: exited 0 after 80s, RESULT=landed_verify_clean, 43 checks/0 failures)*
- [x] Confirm every file this task edited was deployed, and record which OTHER files the
      regeneration deployed, so extra deployment stays attributable. *(completed: all four
      source-store files byte-identical to their deployed copies via diff -q; the only other
      changed file is `.claude-extensions.json`, exactly the side effect this phase's own Files
      to modify list already names -- no other `.claude/**` path changed)*
- [x] Re-run the drift gates Phases 1 and 2 deferred, reporting each verdict relative to its
      measured-at-HEAD baseline rather than as an absolute clean pass. *(completed:
      deploy-headless.sh's own built-in verify-deploy pass -- 43 checks, 0 failures -- is the
      deployed-vs-source drift gate; green, not merely baseline-relative)*
- [x] Contingency: if any earlier step created a NEW script or suite file (not planned), run
      `sync-manifest-scripts.sh --write` and re-check manifest parity. *(not triggered: Phases 1-2
      only modified pre-existing files, per Scope Hypothesis; confirmed via `git show --stat` on
      both phase commits -- no new file in either)*
- [x] Run the scoped touched-path check over this task's own touched paths, as explicit arguments.
      *(completed: `verify-touched.sh --task-dir ... <4 touched paths>` -- 34 suite(s) selected,
      0 owed, 0 no-suite-by-class, 34 passed/0 failed against the deployed tree)*
- [x] State in this phase's verification notes and handoff that the complete gate set is deferred
      to the orchestration close. *(completed: see Verification section below and this dispatch's
      handoff)*

**Timing**: 1 hour

**Depends on**: 1, 2

**Verification Tier**: full

**Scope Hypothesis**: no new script or suite file is created by this task, so
`agent-system/extensions/core/manifest.json` is expected to need no edit; it is declared below only
as the contingency path for the case where that hypothesis is wrong. Confirm by listing the files
Phases 1 and 2 actually created versus modified before deciding whether to run the manifest sync.

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration, declared honestly per
  plan-format.md's whole-tree-claim rule
- `.claude-extensions.json` - rewritten by `deploy-headless.sh` as a side effect of regeneration
- `agent-system/extensions/core/manifest.json` - contingency only, per the Scope Hypothesis above

**Verification**:
- **In-dispatch obligation (scoped)**: `bash .claude/scripts/verify-touched.sh <this task's own
  touched paths, as explicit arguments>` — never the no-argument form, whose default derivation
  under a shared tree sweeps in concurrent siblings' edits. Passes over this task's own paths.
- **Drift gates, now assertable**: each deferred gate passes, or its remaining findings are
  explicable against the baseline measured at HEAD at the start of this phase.
- **Complete gate set**: DEFERRED to the orchestration close under `/orchestrate`
  (`context/contracts/batch-gate-stage.md`), discharged once per invocation, never forgiven and
  never independently re-run as this phase's own criterion.

## Testing & Validation

- [ ] Six forced-failure cases (one per in-scope no-op-branch site): nonzero exit, no `OK:` line.
- [ ] Boundary refusal: exit 1 and a named message, before any transform runs, on a fixture whose
      stored `dependency_rationale` is a string.
- [ ] Idempotence: case 17c2's repeated identical call still a byte-for-byte no-op, exit 0.
- [ ] Check 14: named WARN on a string value, no finding on absent or null, C14a-C14e unchanged,
      run exits 0; and the call site reports rather than swallows a jq program failure.
- [ ] Every selector-resolved suite for each phase's declared path set passes — against the
      SOURCE-STORE `run-all.sh` for Phases 1-2, the deployed copy from Phase 3 on.

## Artifacts & Outputs

The four source-store files enumerated in the phases' `Files to modify` blocks, plus the
regenerated deployed `.claude/**` mirror (Phase 3, never hand-authored).

## Rollback/Contingency

No schema or interface change, so reverting is a per-phase `git revert` of that phase's own
commit. To discard uncommitted working-tree changes instead, follow
`context/contracts/recovery.md`'s rollback rung for the snapshot-then-rollback invocation shape
(including its out-of-scope override flag) — never a bare precautionary checkpoint. A misfired
Phase 3 regeneration is re-run, not hand-repaired: `.claude/**` is disposable.
