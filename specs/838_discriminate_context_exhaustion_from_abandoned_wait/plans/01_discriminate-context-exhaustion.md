# Implementation Plan: Task #838

- **Task**: 838 - Discriminate context exhaustion from an abandoned wait
- **Status**: [IMPLEMENTING]
- **Effort**: 4 hours
- **Dependencies**: None
- **Research Inputs**: specs/838_discriminate_context_exhaustion_from_abandoned_wait/reports/01_discriminate-context-exhaustion.md
- **Artifacts**: plans/01_discriminate-context-exhaustion.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

`orchestrate-cycle-postflight.sh`'s absent-handoff path emits one defect class, one attributed
path, and one abandoned-wrap-up remedy for two causes with opposite correct remedies: a dispatch
that ended its turn on an unresolved background wait, and one that ran out of context mid-phase
after committing most of its work. The fix is a narrow discrimination at an existing branch
point: a narrated `--context-exhausted` flag mirroring `--quota-exhausted`'s plumbing, a sibling
arm at the quota arm's structural position (ahead of the `case "$decline_reason"` switch, so both
defect classes are bypassed by construction), an additive fourth `mv3_extra_signals` value, two
phase-count fields on the re-prompt entry, and signal-conditioned remedy text in Move 4. No new
detection mechanism, probe, enum value, or schema. Done when the two causes produce
distinguishable output, the context-exhaustion remedy names the open phase instead of prescribing
a full verification re-run, and all three task decisions carry a stated disposition.

### Research Integration

The report resolves decision #1 (non-defect, structural bypass on the quota precedent) and #2
(remedy composed mechanically from `phases_completed`/`phases_total`, already corroborated and in
scope before the arm would run). Decision #3 is not resolvable by reading: the report's Open
Question finds the description's claim that `stall_suspected` was *false* in the measured
occurrence contradicted by that signal's own documented trigger, which the occurrence's facts
appear to satisfy. Phase 1 settles it empirically before any production edit.

### Premise Re-Validation

Re-derived at plan time against live source-store state, not inherited:

- One `HANDOFF_STALE_OR_ABSENT` class, path, and remedy for both causes: **confirmed
  unchanged**. The `*` catch-all inside `if [ ! -f "$handoff_file" ]` is reached for every
  `decline_reason` the `META_SUPERSEDED_NOOP` and
  `STATUS_IN_PROGRESS|STATUS_NOT_SUCCESS|META_DISPATCH_SEQ_MISMATCH` arms do not match, and the
  quota arm is today's only sibling bypass ahead of that switch.
- Source-store edit target: **confirmed** via `.claude-extensions.json`'s `source_dir`; every
  path below is spelled source-store-relative.
- Registration surfaces: **measured**. Both edited notes carry an `index-entries.json` row with a
  `summary` and a `line_count`; **neither has a `README.md` table row**.
- `line_count` drift: **measured non-blocking** — `validate-context-index.sh` warns with a 10%
  tolerance and never fails.
- True-read posture: **measured**. `test-orchestrate-cycle-postflight.sh` copies its script under
  test from `$CORE_DIR`, so every pre-redeploy phase exercises the source-store copy, not the
  deployed mirror.

## Goals & Non-Goals

**Goals**: distinguishable postflight output for the two causes; a context-exhaustion remedy that
names the open phase; a defensible attributed path for each cause; a stated disposition with its
reason for each of the task's three decisions.

**Non-Goals**:
- Weakening the stall conjunction, the abandoned-wrap-up remedy for genuine background waits, or
  the quota branch.
- Any re-prompt budget beyond the single sanctioned one already carried by
  `pending_stall_reprompt[]`'s per-`dispatch_seq` idempotency.
- A new defect-class enum value, a new probe, or a new detection mechanism.

## Risks & Mitigations

| Risk | Impact | Mitigation |
|------|--------|------------|
| Lead misjudges `failureReason`, or the harness does not surface it | M | Flag defaults `false`; a missed classification reproduces today's known-survivable behavior exactly |
| `phases_total=0` yields "resume at phase 1 of 0" | M | Fall back to the generic five-instruction text whenever `phases_total` is 0 |
| A combined `stall+context_exhaustion` label makes Move 4's branch ambiguous | M | Branch on substring membership, context exhaustion winning — stated explicitly, never left implicit in branch ordering |

## Decisions

- **#1 — context exhaustion is a non-defect outcome, bypassed structurally.** Adopted from the
  report: the quota arm's own precedent ("infrastructure, not a defect to attribute to anyone")
  applies, and placing the arm ahead of the defect switch removes the attribution decision rather
  than making it correctly.
- **#2 — the resume narrowing is composed mechanically, not left to the lead.** Adopted:
  `phases_completed`/`phases_total` are already corroborated before the arm would run. This is
  what makes the measured recovery reproducible rather than lucky.
- **#3 — which path owns the measured case.** Deliberately deferred to Phase 1, which settles it
  by observation rather than by restating an unverified premise.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |

### Phase 1: Pin the Measured Shape's Stall Verdict [COMPLETED]

**Goal**: Settle decision #3 by observation — which path owns a dispatch that dies mid-phase
after committing — so Phase 2's `signal_label` design and Phase 3's branch condition rest on
measured behavior, not on the description's unverified claim.

**Tasks**:
- [x] Add a characterization fixture to `scripts/tests/test-orchestrate-cycle-postflight.sh`
      reproducing the measured occurrence's shape: handoff absent, `handoff_expected=true`,
      `phase=implement`, `.return-meta.json` missing or unparseable so `decline_reason` falls to
      the `*` catch-all, and at least one commit landed inside the dispatch window. *(completed:
      candidate #1200)*
- [x] Observe the emitted `stall_suspected` value, the resulting `signal_label`, and which branch
      recorded the defect; write assertions matching what the script actually does. *(completed:
      stall_suspected=true AND HANDOFF_STALE_OR_ABSENT both fire, since stall_suspected's trigger
      is computed unconditionally and does not read decline_reason — decision #3 resolved: the
      `*` catch-all owns defect-class attribution; stall_suspected fires independently of it)*
- [x] Record the resolution via `issue-record.sh` and carry it into the summary, so a later reader
      does not look in the wrong path. *(completed)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only` over
the selector's measured output for this phase's declared path covers the one suite file edited.

**Scope Hypothesis**: Expected to add one fixture block to one existing test file and change no
production code; confirm at HEAD by re-reading the suite's existing stall and quota fixture
blocks first, since their helper names are the ones to reuse.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` - new characterization fixture for the measured shape

**Verification**:
- Source-store suite run (never the deployed mirror, which this phase does not update):
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-corroborate-phase-counts.sh,test-handoff-dispatch-identity.sh,test-lint-deliberate-break-residue.sh,test-orchestrate-context-growth.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-cycle-postflight.sh,test-orchestrate-recover-message-findings.sh,test-stall-reprompt-wiring.sh`
- The deployed-vs-source drift checks (`STRICT_CORE_DEPLOY` inside `verify-deploy.sh`'s doc-lint
  gate, and `test-deploy-propagation.sh`) are deferred by name to Phase 4's redeploy and are not
  expected clean here.
- The fixture's stall verdict is recorded as observed, with the decision #3 disposition stated.

---

### Phase 2: Context-Exhaustion Arm and Relay Plumbing [COMPLETED]

**Goal**: A `--context-exhausted true` dispatch bypasses both defect classes, folds
`context_exhaustion` into the existing extra-signals channel, and carries its phase counts on the
re-prompt entry; behavior is byte-identical when the flag is absent.

**Tasks**:
- [x] Parse `--context-exhausted true|false` (default `false`) at the argument loop, mirroring
      `--quota-exhausted`; update the script's own usage block and header output contract.
      *(completed)*
- [x] Add the arm inside `if [ ! -f "$handoff_file" ]` as a sibling checked ahead of the
      `case "$decline_reason"` switch, with an explicit precedence rule when both flags are true:
      quota wins, because a usage limit binds account-wide and halts the run. *(completed)*
- [x] Mirror the quota arm's MUST NOT list verbatim: no `system-defect-record.sh`, no
      `skill_orchestrate_append_detected_defect`, no "orchestration defect" `issue-record.sh`, no
      artifact-round advancement, no `rd_*` stall/strand corroboration read or write. *(completed)*
- [x] Diverge from quota, with the reason in the code comment: no pre-dispatch status restore
      (the committed work is real), no `quota_halt`, no run halt (this is per-dispatch and
      recoverable this run). Emit a distinct stderr notice. *(completed)*
- [x] Decide and implement whether the cycle is infra-exempt or charged as genuine work, stating
      the disposition in the comment; the `[ "$quota_exhausted" != "true" ]` guard at the
      infra-discrimination block is the precedent to extend or deliberately not extend.
      *(completed: charged as genuine work, never infra-exempt, mirroring stall_suspected's own
      precedent; the guard was extended to also exclude context_exhausted, for a cleaner log
      only — transport_error is already false for this arm by construction)*
- [x] Set `mv3_extra_signals` to include `context_exhaustion` as a fourth value alongside
      `outer_bound`/`idle_notice`, changing neither `stall_suspected`'s nor
      `stranded_suspected`'s own trigger expression. *(completed)*
- [x] Add `phases_completed`/`phases_total` to the `pending_stall_reprompt[]`/`stall_ledger[]`
      entry shape alongside `signal`. *(completed; sourced from the already-computed
      recovered_completed/recovered_total plan-heading grep)*
- [x] Add the CONTEXT_EXHAUSTED fixture pair mirroring the quota pair: flag-true (no defect
      record, no status restore, no halt, `context_exhaustion` in `signal`, phase counts on the
      entry) and flag-omitted (behavior unchanged). *(completed: candidates #1160/#1161)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: the `pending_stall_reprompt[]` entry gains two fields read by call sites
in other files, so the covering check is a source-store `run-all.sh --only` pass over the
selector's measured output for this phase's declared paths: test-commit-attribution-lib.sh, test-containment-predicate-lib.sh, test-corroborate-phase-counts.sh, test-deploy-baseline-lib.sh, test-discharge-blocker.sh, test-force-phases.sh, test-gate-out-derived-staleness.sh, test-git-commit-scoped.sh, test-handoff-dispatch-identity.sh, test-handoff-reader-parity.sh, test-lint-deliberate-break-residue.sh, test-lint-json-channel-discipline.sh, test-orchestrate-context-growth.sh, test-orchestrate-cycle-plan.sh, test-orchestrate-cycle-postflight.sh, test-orchestrate-recover-message-findings.sh, test-run-task-observers.sh, test-sapience-mcp-registration.sh, test-skill-base-lifecycle.sh, test-stall-reprompt-wiring.sh.

**Scope Hypothesis**: Expected to be one flag-parse line, one header-contract edit, one inserted
arm, one `mv3_extra_signals` assignment, and two jq field additions in one script, plus the
fixture pair. Every line number in the research report is a hypothesis — locate each site at HEAD
by its surrounding text, never by line number.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` - flag parse, sibling arm, extra-signals fold-in, entry-shape fields, header contract
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` - the CONTEXT_EXHAUSTED fixture pair

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-commit-attribution-lib.sh,test-containment-predicate-lib.sh,test-corroborate-phase-counts.sh,test-deploy-baseline-lib.sh,test-discharge-blocker.sh,test-force-phases.sh,test-gate-out-derived-staleness.sh,test-git-commit-scoped.sh,test-handoff-dispatch-identity.sh,test-handoff-reader-parity.sh,test-lint-deliberate-break-residue.sh,test-lint-json-channel-discipline.sh,test-orchestrate-context-growth.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-cycle-postflight.sh,test-orchestrate-recover-message-findings.sh,test-run-task-observers.sh,test-sapience-mcp-registration.sh,test-skill-base-lifecycle.sh,test-stall-reprompt-wiring.sh`
- The flag-omitted fixture proves today's output is byte-identical.
- Drift gates (`STRICT_CORE_DEPLOY`, `test-deploy-propagation.sh`) deferred by name to Phase 4.

---

### Phase 3: Lead-Side Narration and Signal-Conditioned Remedy [COMPLETED]

**Goal**: The lead narrates the signal, threads the flag, and composes a remedy naming the open
phase for this cause, leaving the background-wait remedy untouched.

**Tasks**:
- [x] In `skills/skill-orchestrate/SKILL.md`'s idle-notice rule, add `task_context_exhausted`
      beside `task_quota_exhausted` as a narrated judgment, with positive indicators (a
      `failureReason` naming context/prompt-length exhaustion) and negative ones (a quota string
      routes to the quota branch; a stale `dispatch_seq` alone routes to the ordinary three-term
      trigger). Thread `--context-exhausted` through the postflight invocation. *(completed)*
- [x] In Move 4's re-prompt composition, branch on `signal` containing `context_exhaustion`:
      replace instruction #1 (re-run verification in the foreground) with a resume naming
      `phases_completed + 1` of `phases_total` and forbidding re-verification of closed phases;
      keep instructions #2–#5 unchanged. State the precedence rule (context exhaustion wins over
      a combined `stall+context_exhaustion` label) and the `phases_total=0` fallback to the
      generic five explicitly. *(completed; full prose lives in orchestrate-state-machine.md's
      new "Signal-Conditioned Remedy Text" subsection, SKILL.md carries a pointer-dense summary)*
- [x] In `docs/architecture/orchestrate-state-machine.md`, mirror the narration in the
      Idle-Notice Variant and add a short Abandoned Wrap-Up subsection stating that remedy text is
      signal-conditioned, so a future fifth signal extends a documented pattern. *(completed)*
- [x] In `context/patterns/infra-failure-discrimination.md`, add the new signal as a fourth
      independent signal, in the shape that file already uses for the quota class. *(completed:
      "The Context-Exhaustion Class" section)*
- [x] In `context/patterns/context-exhaustion-detection.md`, add the lead-side/postflight-side
      cross-reference the file currently lacks entirely. *(completed)*
- [x] Review both edited notes' `index-entries.json` `summary` fields against the new content and
      reach a stated conclusion for each. Re-confirm the `README.md` review target (measured at
      plan time as carrying no row for either note) and state that conclusion rather than
      assuming it. *(completed: infra-failure-discrimination.md's summary updated to name the
      quota/context-exhaustion classes it already covers; context-exhaustion-detection.md's
      summary stays accurate, no edit needed; README.md confirmed to still carry no row for
      either note, no edit made)*
- [x] Regenerate the two `line_count` values:
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write --only <paths>`.
      *(completed via the deployed `.claude/scripts/` copy, since the source-store copy refuses
      to run outside a deployed tree; wrote to the source index-entries.json as designed)*
- [x] Use no task-number references and no record-versioning language in any file landing under
      `agent-system/**`. *(completed; verified via check-task-references.sh/check-record-
      versioning.sh over agent-system/extensions/core: 0 unexempted occurrences)*

**Timing**: 1 hour

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: the selector's measured output for this phase's declared set is a mixed
output, so the covering check is the source-store `run-all.sh --only` pass over the real suite
basenames it named (enumerated in Verification below), not a sentinel claim.

**Scope Hypothesis**: Expected to be four markdown edits plus one `index-entries.json` metadata
update; `README.md` is declared as a review target that may yield no edit at all, since the
plan-time measurement found no row for either note.

**Files to modify**:
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` - narration, flag threading, signal-conditioned Move 4 remedy
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - Idle-Notice Variant mirror, signal-conditioned-remedy subsection
- `agent-system/extensions/core/context/patterns/infra-failure-discrimination.md` - fourth independent signal
- `agent-system/extensions/core/context/patterns/context-exhaustion-detection.md` - lead-side and postflight-side cross-reference
- `agent-system/extensions/core/index-entries.json` - summary review for both notes, line_count regeneration
- `agent-system/extensions/core/README.md` - registration-description review target; no edit expected

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-approve-structural.sh,test-askuserquestion-rehome.sh,test-check-record-versioning.sh,test-check-task-references.sh,test-conflict-predicate.sh,test-context-reachability.sh,test-deploy-orphans.sh,test-double-loading-check.sh,test-engine-written-state-paths-lib.sh,test-force-phases.sh,test-four-tier-conflict.sh,test-gate3-parallel-equivalence.sh,test-gate3-strict-equivalence.sh,test-gate-cache-equivalence.sh,test-gate-cache-lib.sh,test-generate-context-line-counts.sh,test-guard-git-push.sh,test-handoff-dispatch-identity.sh,test-handoff-reader-parity.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-lean-src-roots.sh,test-lint-agent-contracts.sh,test-lint-branch-gated-sections.sh,test-lint-dead-command-recommendations.sh,test-lint-extension-readme-table.sh,test-lint-postflight-boundary.sh,test-lint-task-lookup-adoption.sh,test-lit-pipeline.sh,test-manifest-scripts-sync.sh,test-milestone-review-handoff.sh,test-orchestrate-batch-admit.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-conclusion-finalize.sh,test-orchestrate-conclusion-roadmap.sh,test-orchestrate-context-growth.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-cycle-postflight.sh,test-orchestrate-dispatch-watchdog.sh,test-orchestrate-recover-message-findings.sh,test-orchestrate-retract-blocked-phase.sh,test-plan-file-scope-harvest.sh,test-record-version-patterns.sh,test-resume-scan-nonconformance.sh,test-roadmap-command-registration.sh,test-routing-resolution.sh,test-script-inventory.sh,test-session-runtime-files.sh,test-skill-base-lifecycle.sh,test-slice-gate-forecast.sh,test-slice-greenness.sh,test-slice-series.sh,test-solver-offload-provider-seam.sh,test-stall-reprompt-wiring.sh,test-validate-state.sh,test-verify-deploy-context-budget.sh`
- Each registration description has a stated conclusion; `line_count` drift is clean.
- Drift gates (`STRICT_CORE_DEPLOY`, `test-deploy-propagation.sh`) deferred by name to Phase 4.

---

### Phase 4: Redeploy and Close [COMPLETED]

**Goal**: The source-store changes reach the deployed tree, the drift gates deferred from every
earlier phase come clean, and the complete gate set is handed to the orchestration close.

**Tasks**:
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree. *(completed:
      RESULT=landed_verify_clean, 43/43 checks passed)*
- [x] Confirm the deferred drift checks now pass: `STRICT_CORE_DEPLOY` inside `verify-deploy.sh`'s
      doc-lint gate, and `test-deploy-propagation.sh`. *(completed: verify-deploy.sh's gate3/gate5
      content-drift findings are gone post-deploy; test-deploy-propagation.sh 11/11 passed)*
- [x] Run the scoped touched-path check over this task's own touched paths:
      `bash .claude/scripts/verify-touched.sh <touched paths>`. *(completed: rc=0, 49 suites
      selected, 102 passed/0 failed, 2 OWED (infra-failure-discrimination.md,
      context-exhaustion-detection.md -- markdown pattern files with no mapped suite, recorded
      non-fatally to records/full-sweep-owed.jsonl per contract), 0 no-suite-by-class)*
- [x] Confirm the DONE WHEN bar: distinguishable output for the two causes, a remedy naming the
      open phase, a defensible attributed path for each, and a stated disposition per decision.
      *(completed -- see this phase's own closing summary)*

**Timing**: 0.5 hours

**Depends on**: 3

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration via the deploy script

**Verification**:
- `bash .claude/scripts/verify-touched.sh` over this task's touched paths passes, and the
  complete gate set is explicitly deferred to the orchestration close
  (`context/contracts/batch-gate-stage.md`), not invoked independently here.

## Testing & Validation

- [ ] The measured shape's stall verdict is pinned by a characterization fixture, and decision #3
      has a stated disposition naming which path owns the case.
- [ ] `--context-exhausted true` produces no `HANDOFF_STALE_OR_ABSENT` and no `RECOVERY_DECLINED`
      record, no status restore, and no run halt.
- [ ] Omitting the flag leaves today's output byte-identical.
- [ ] A queued re-prompt entry for this signal carries `phases_completed`/`phases_total`, and the
      composed remedy names the open phase instead of prescribing a full verification re-run.
- [ ] The background-wait remedy, the stall conjunction, and the quota branch are unchanged.

## Artifacts & Outputs

- Modified: `scripts/orchestrate-cycle-postflight.sh`,
  `scripts/tests/test-orchestrate-cycle-postflight.sh`, `skills/skill-orchestrate/SKILL.md`,
  `docs/architecture/orchestrate-state-machine.md`,
  `context/patterns/infra-failure-discrimination.md`,
  `context/patterns/context-exhaustion-detection.md`, `index-entries.json` (all source-store).
- Regenerated: the deployed `.claude/**` tree.
- Summary artifact recording all three decision dispositions.

## Rollback/Contingency

Each phase lands its own commit, so rollback is reverting the phase commits in reverse order and
re-running `deploy-headless.sh`. For an uncommitted working tree, follow
`context/contracts/recovery.md`'s rollback rung for the snapshot-then-rollback invocation shape,
including its out-of-scope override flag; never a bare reverting snapshot as a routine
checkpoint. The design is additive and default-off, so a reverted change restores today's
behavior exactly.
