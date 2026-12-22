# Implementation Plan: Task #552

- **Task**: 552 - Rewrite the two wait patterns around measured harness behavior, and make the copied contract bullet a pointer
- **Status**: [IMPLEMENTING]
- **Effort**: 5 hours
- **Dependencies**: None
- **Research Inputs**: None (no research round; `route_verdict.verdict = light_plan`)
- **Artifacts**: plans/01_bounded-waiter-rewrite-pointer.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Two pattern files (`bounded-build-waiter.md`, `external-process-wait.md`) are rewritten and
shrunk; the bounded-wait MUST/MUST-NOT bullet pair that 25 agent contracts carry as a literal
copy becomes a pointer, with `lint-agent-contracts.sh` Checks H/K/M and that lint's own test
reconciled to the pointer form; `batch-gate-stage.md`'s output-capture prescription is brought
in line with the direct-file-redirect ruling. All edits land in the source store
(`agent-system/extensions/`), never under `.claude/**`.

### The task's stated WHY is falsified — read this before Phase 1

The description's premise ("a foreground call is auto-backgrounded at about 180 s even with the
Bash `timeout` raised to 600000, so the canonical waiter `timeout 540 ... kill -0` cannot run as
documented") was flagged `CARRIED-UNVERIFIED` and was re-derived at plan time, per the dispatch's
Recorded Starting Position obligation. It is **false on this harness**, measured twice on
2026-12-21 with the Bash tool's own `timeout` parameter raised to `600000`:

| Call | Requested | Elapsed (epoch) | Result |
|------|-----------|-----------------|--------|
| `sleep 240` | 240 s | 1797914693 -> 1797914933 = **240 s** | returned synchronously in the foreground |
| `timeout 540 bash -c 'sleep 600'` | 540 s | 1797914946 -> 1797915486 = **540 s** | returned synchronously, inner `exit 124` exactly as documented |

The second call is the canonical waiter's own form and number. It ran exactly as documented.
This **confirms** the measurement already recorded in `external-process-wait.md`'s "The 600s
Ceiling Is Measured, Not Assumed" subsection (2026-11-12: 590 s synchronous, 620 s backgrounded
at the 600 s mark) rather than superseding it.

**Consequence for scope.** The plan is re-aimed accordingly: neither file is rewritten around a
180 s cap or around a harness background-plus-notification path as the prescribed route. The
cited stall (`iss_1794369582063_zvzSyC`, in a consumer repository named `BimodalLogic`) is
treated as the **second recurrence** of the mis-derivation `external-process-wait.md`'s own
"Diagnostic for a sub-600s backgrounding" paragraph already names — its first recurrence,
`iss_1793996881041_SDZX8Y`, is recorded there — not as evidence of a lower ceiling. Making that
diagnostic harder to miss is the durable fix for the defect this task was actually filed about.

Carried constituent 641 is therefore **partly void**: its "no surviving claim of a 600 s
foreground budget" clause and its "chained-bounded-segments prescription is replaced" clause both
rest on the falsified premise, so the 600 s budget stays (it is measured) and the "Sizing a Wait
Near the Per-Call Ceiling" section stays (it is the correct remedy for a job that genuinely
exceeds 600 s, sub-case 3b). What survives of 641 is its hygiene rule — no number in either file
that is not measured or flagged as a safety margin — and that rule is kept in full.
Constituents 561, 454 and 642 are untouched by the falsification and are implemented as written.

### Correction-target existence (confirmed at authoring time)

Every named target was confirmed on disk: `bounded-build-waiter.md` (39,157 B, 541 lines),
`external-process-wait.md` (13,464 B, 206 lines), `batch-gate-stage.md` (64,445 B),
`lint-agent-contracts.sh` (100,423 B), `hooks/validate-bounded-waiter.sh`,
`scripts/tests/test-validate-bounded-waiter.sh`. Two further facts were measured and change the
work list:

- **`scripts/tests/test-lint-agent-contracts.sh` must be edited too, and is NOT in the task's
  declared `file_scope`.** It hardcodes the MUST bullet verbatim as `BOUNDED_WAIT_MUST_LINE`
  (line 140) and carries Check H/M/N fixtures that assert the literal-copy form. Phase 2 adds it.
- **The hook and its test are insulated from the prose rewrite.** `validate-bounded-waiter.sh`
  names `bounded-build-waiter.md` only in comments and stderr guidance; it never reads the file at
  runtime. `test-validate-bounded-waiter.sh` resolves `HOOK` from its own `SCRIPT_DIR`. Neither
  needs an edit, and the description's own carve-out (no lint extension beyond Rule 2 unless a
  violation recurs) is honored — nothing here builds one.

### Registration-description review targets

Both pattern files are registered context notes whose content this plan rewrites, so their
registration descriptions are review targets, enumerated in the phases that rewrite them.
Measured at authoring time: `agent-system/extensions/core/README.md` carries **no row** for
`bounded-build-waiter.md`, `external-process-wait.md`, or `batch-gate-stage.md` (grep returned
zero hits), so `index-entries.json` is the only registration surface. Its
`external-process-wait.md` summary reads "for a subagent blocked on a long external process",
which already understates Rule 1's own any-caller binding and will understate it further after
the rewrite — expect to update it. Its `bounded-build-waiter.md` summary ("Bounded, PID-liveness,
one-waiter-per-log idiom for blocking on a detached local command") is accurate as written;
confirm against the rewritten content rather than assuming either way.

## Goals & Non-Goals

**Goals**:
- Both pattern files state the harness behavior as measured, carry no unmeasured number, and are
  smaller than today.
- No agent contract carries a literal copy of the bullet pair; each carries a pointer.
- `lint-agent-contracts.sh` Checks H, K, M and that lint's own test agree with the pointer form.
- `batch-gate-stage.md` prescribes a direct file redirect for output capture.

**Non-Goals**:
- Building `hooks/validate-bounded-waiter.sh` coverage beyond Rule 2 (explicitly carved out).
- Rewriting either file around a 180 s cap or a background-plus-notification prescription.
- Removing the "Sizing a Wait Near the Per-Call Ceiling" section or the 600 s figure.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Phase 1's shrink perturbs the two lint anchor lines, reddening Checks H/K/M before Phase 2 converts the carriers | H | M | Phase 1 preserves both anchor lines byte-for-byte; its verification re-runs the lint |
| Implementer re-derives the 180 s figure from the description rather than this plan's measurement | H | M | The measurement table above, plus a Phase 1 task that writes it into the file itself |
| Concurrent sibling (task 908, undeclared scope) edits a shared file | M | L | Re-read immediately before each edit; stage only this task's own hunks |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

### Phase 1: Re-aim and shrink the two pattern files [COMPLETED]

**Goal**: Both files state measured harness behavior, carry no unmeasured number, land the 561
and 454 rulings, and are smaller than today — with the lint anchors untouched.

**Tasks**:
- [x] Re-read both files at HEAD (sibling task 908 declares no scope). *(completed)*
- [x] In `external-process-wait.md`: add the 2026-12-21 measurements (240 s and the canonical
      `timeout 540` form, both synchronous, inner `exit 124`) to the "600s Ceiling Is Measured,
      Not Assumed" subsection as a second confirming bracket; strengthen the sub-600s diagnostic
      to name `iss_1794369582063_zvzSyC` as the second recurrence beside the existing
      `iss_1793996881041_SDZX8Y`, and state plainly that a sub-600s backgrounding is evidence the
      call's own `timeout` parameter was not raised. *(completed)*
- [x] State 454's criterion: the foreground form is chosen when the result is needed **this
      turn**; name "a notification that arrived but was not consumed before the turn ended" as
      its own distinct failure shape. *(completed)*
- [x] State 561's two rulings in `bounded-build-waiter.md`: a bound is sized from the writer's
      worst case **under concurrent load**, not its solo runtime; output is captured by a direct
      file redirect, never a `tail -N` pipe — the pipe also costs the `124` exit status. Cite the
      540 s/900 s observation as `[CARRIED-UNVERIFIED: task 561]`. *(deviation: altered — the
      literal `[CARRIED-UNVERIFIED: task 561]` bracket was not written into the deliverable file;
      `guard-destructive-git`'s PreToolUse Edit hook blocked it under
      `no-task-references-in-deliverables.md`, which binds this file (outside specs/**) and
      overrides the plan's literal instruction. Stated the same finding as a plain measured fact
      with no task-number citation instead.)*
- [x] Apply 641's surviving hygiene rule: every number in both files is either measured (with its
      measurement named) or explicitly flagged as a safety margin. Keep the 600 s figure and the
      540-versus-600 margin paragraph — both are measured. *(completed)*
- [x] Shrink both files. `bounded-build-waiter.md` is the larger target (541 lines): the
      historical rulings sections ("Item 1 Ruling", "Item 3 Ruling", "Item 4 Ruling", "Rule 5
      Non-Propagation Ruling", "Brittleness Note") are the compression surface — compress the
      rejected-candidate narration, keep each ruling's conclusion. *(completed: bounded-build-waiter.md
      541->516 lines / 39,157->37,237 bytes; external-process-wait.md 206->203 lines /
      13,464->13,039 bytes, despite added content)*
- [x] **Do not alter either lint anchor line.** Checks H and M extract
      `canonical idiom VERBATIM` and ``arm a `Monitor` to watch a local verification`` from this
      file by `grep -F`; Check K extracts the four `NOTIFICATION_PHRASE:` / `BACKGROUND_PHRASE_*`
      / `PROHIBITIVE_MARKER_PATTERN:` anchor lines. Retargeting the copy block is Phase 2's job.
      *(completed: both anchor blocks confirmed byte-identical after the edit; lint-agent-contracts.sh
      re-run with 0 FAIL, Checks H/K/M all clean)*
- [x] Review both `index-entries.json` summaries against the rewritten content and reach a stated
      conclusion on each (see "Registration-description review targets" above). *(completed:
      external-process-wait.md's summary updated to state the any-caller binding explicitly;
      bounded-build-waiter.md's summary confirmed accurate as written, left unchanged)*
- [x] Regenerate line counts: `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh`.
      *(completed: ran the deployed `.claude/scripts/generate-context-line-counts.sh --write --only`
      form, narrowed to this phase's two paths -- the source-store copy refuses to run directly)*

**Timing**: 2.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-audit-task-proposals.sh,test-context-reachability.sh,test-deploy-orphans.sh,test-detect-noop-bash.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-lake-build-guard.sh,test-lint-agent-contracts-await-notification.sh,test-lint-agent-contracts-blockers-admission.sh,test-lint-agent-contracts-handoff-section.sh,test-lint-agent-contracts-heartbeat.sh,test-lint-agent-contracts.sh,test-manifest-scripts-sync.sh,test-orchestrate-build-dispatch.sh,test-roadmap-command-registration.sh` is `suite_selection_select`'s complete output, run once over this phase's whole declared path set with no `__FULL_SWEEP__` sentinel; the source-store form is named because these edits are not yet redeployed.

**Scope Hypothesis**: Both files are assumed smaller after the rewrite than their authoring-time
sizes (39,157 B / 13,464 B). Confirm by `wc -c` against HEAD before and after, not against those
figures. The claim that the rulings sections are the dominant compression surface is likewise a
hypothesis — measure section sizes at HEAD before choosing what to cut.

**Files to modify**:
- `agent-system/extensions/core/context/patterns/bounded-build-waiter.md` - re-aim, land 561/641 rulings, shrink; anchors preserved
- `agent-system/extensions/core/context/patterns/external-process-wait.md` - add the confirming measurement, strengthen the diagnostic, land 454's criterion, shrink
- `agent-system/extensions/core/index-entries.json` - `summary` review for both paths; `line_count` regenerated

**Verification**:
- Both files smaller than at HEAD (`wc -c`), and no number in either lacks a measurement or a
  safety-margin flag.
- `bash agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` is no redder than at
  HEAD — Checks H, K and M specifically must not newly FAIL, proving the anchors survived.
  Measure the HEAD baseline first; this plan deliberately records none (light tier).
- The narrowed suite run named in Tier Justification passes.
- The deployed-vs-source drift gate is **deferred by name to Phase 3**, which redeploys; an
  absolute clean pass on it is not claimable here.

---

### Phase 2: Convert the literal copies to a pointer, reconcile the lint and its test [COMPLETED]

**Goal**: One pointer form, propagated to every carrier, with Checks H/K/M and
`test-lint-agent-contracts.sh` asserting the pointer instead of the literal bullet pair.

**Tasks**:
- [x] Retarget `bounded-build-waiter.md`'s "Copy this exact text" block to a pointer source:
      the behavioral MUST/MUST-NOT core stays stated canonically in this file; what each agent
      body carries becomes a short pointer line naming this file by path. Keep the
      "Generated-Copy Source, Not an `@`-Import" reasoning — a pointer must still be literal text
      in each agent body, because `@`-references do not resolve at subagent spawn time. *(completed:
      section renamed "Copy this exact pointer text"; two short pointer lines, each naming
      `context/patterns/bounded-build-waiter.md` by path, replace the old full bullets. Also
      reconciled `core/agents/general-implementation-agent.md`'s own fuller elaboration with a
      clarifying parenthetical per the file-list note, without deleting its prose.)*
- [x] Replace the literal copy in each carrying agent contract with the pointer form. *(completed:
      24 carriers converted, 2 lines each, 48 total replacements, list numbering preserved in
      every file -- verified by script output and spot-checks)*
- [x] Reconcile Check H: it currently extracts the two bullet anchors and requires both verbatim
      in each of 14 in-scope implementation agents — switch it to assert the pointer form.
      *(completed: `expected_must`/`expected_mustnot` now grep the two pointer-line anchor
      substrings; all 14 in-scope implementation agents PASS)*
- [x] Reconcile Check M: same two anchors, 9 in-scope research agents — same switch. Keep its
      curated in-scope/exclusion arrays and Check N's completeness net intact. *(completed:
      identical extraction fix; all 9 in-scope research agents PASS; in-scope/exclusion arrays
      and Check N untouched)*
- [x] Reconcile Check K: it reads the four forbidden-shape anchor lines from the same fenced
      block. The pointer form removes the prohibitive marker from each agent body, so re-verify
      that no converted file now trips Check K's window predicate; if any does, the pointer line
      itself must carry a prohibitive marker rather than widening the predicate. *(completed: no
      code change needed -- the pointer lines no longer contain either backgrounding phrase at
      all, so Check K's window predicate finds zero matches in all 24 converted files; re-ran the
      full lint, 0 FAIL, Check K clean. The four anchor lines themselves are untouched.)*
- [x] Update `test-lint-agent-contracts.sh`: `BOUNDED_WAIT_MUST_LINE` (line 140) and every Check
      H/M/N fixture that asserts the literal-copy form, including the conforming-positive,
      missing-bullet-negative and near-miss-paraphrase fixtures. *(completed: updated the two
      constants only -- every fixture interpolates them via `$BOUNDED_WAIT_MUST_LINE`/
      `$BOUNDED_WAIT_MUSTNOT_LINE` rather than hardcoding a second copy, so the conforming-positive
      fixture updated automatically; the near-miss-paraphrase and missing-bullet fixtures use
      independent hardcoded text by design and needed no change. Full suite: 80 passed, 0 failed.)*
- [x] Regenerate line counts. *(completed: bounded-build-waiter.md 523 lines / 37,741 bytes --
      still below its Phase 1 starting point and well below the original 541/39,157)*

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-askuserquestion-rehome.sh,test-context-reachability.sh,test-deploy-baseline-lib.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-gate-cache-equivalence.sh,test-gate-cache-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-lake-build-guard.sh,test-lean-plan-compliance-check.sh,test-lint-agent-contracts-await-notification.sh,test-lint-agent-contracts-blockers-admission.sh,test-lint-agent-contracts-handoff-section.sh,test-lint-agent-contracts-heartbeat.sh,test-lint-agent-contracts.sh,test-lit-pipeline.sh,test-manifest-scripts-sync.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-cycle-postflight.sh,test-resume-scan-nonconformance.sh,test-roadmap-command-registration.sh,test-run-all-selection.sh,test-skill-base-lifecycle.sh,test-suite-selection-data-shape.sh,test-validate-artifact.sh,test-verify-deploy-context-budget.sh` covers the anchor-text change whose call sites span the carriers, the lint, and the lint's own test — these are every real suite `suite_selection_select` returned over this phase's whole declared path set, run once. That output ALSO carried `__FULL_SWEEP__` alongside them (at least one declared path, most likely a contract in an extension not loaded in this repository or the `agent-template.md` contingency, maps to no suite); the sentinel is not a claimable suite name and is deliberately not reproduced above — its unmapped member is deferred to the orchestration close, which Phase 3 defers to by name.

**Commit Mode**: atomic-batch

**Scope Hypothesis**: 25 agent contracts under `*/agents/` carry the literal bullet, measured at
authoring time by `grep -rln 'pid=$!' agent-system/extensions/*/agents/`; the full list is this
task's own `file_scope` minus the six non-agent entries. Two refinements to confirm at HEAD:
`lean/agents/lean-implementation-agent.md` matches three times (the bullet at line 789 plus a
worked example at 357 and prose at 362 — only the bullet is converted), and
`core/context/templates/agent-template.md` was measured to carry **no** copy, so no template
conversion is expected. Re-run the grep at HEAD; do not trust these counts. The atomic-batch
declaration is required because Checks H/K/M are red by construction between the first conversion
and the last — that red is expected, not a failure.

**Files to modify**:
- `agent-system/extensions/core/context/patterns/bounded-build-waiter.md` - copy block becomes the pointer source
- `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` - Checks H, K, M reconciled
- `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh` - hardcoded bullet constant and Check H/M/N fixtures (NOT in the task's declared `file_scope`; added here)
- `agent-system/extensions/core/context/templates/agent-template.md` - contingency only: convert if it is found to carry a copy at HEAD, or if Phase 2's reconciliation makes its absence a new FAIL; measured to carry none at authoring time
- `agent-system/extensions/core/index-entries.json` - `line_count` regenerated
- `agent-system/extensions/books/agents/books-implementation-agent.md` - pointer
- `agent-system/extensions/books/agents/books-research-agent.md` - pointer
- `agent-system/extensions/core/agents/general-implementation-agent.md` - pointer (the bullet pair's authoritative prose home; reconcile with the pointer rather than deleting the prose)
- `agent-system/extensions/core/agents/general-research-agent.md` - pointer
- `agent-system/extensions/cslib/agents/cslib-implementation-agent.md` - pointer
- `agent-system/extensions/cslib/agents/cslib-research-agent.md` - pointer
- `agent-system/extensions/cslib/agents/pr-review-implementation-agent.md` - pointer
- `agent-system/extensions/email/agents/email-implementation-agent.md` - pointer
- `agent-system/extensions/latex/agents/latex-implementation-agent.md` - pointer
- `agent-system/extensions/lean/agents/lean-implementation-agent.md` - pointer (line 789 only)
- `agent-system/extensions/nix/agents/nix-implementation-agent.md` - pointer
- `agent-system/extensions/nix/agents/nix-research-agent.md` - pointer
- `agent-system/extensions/nvim/agents/neovim-implementation-agent.md` - pointer
- `agent-system/extensions/nvim/agents/neovim-research-agent.md` - pointer
- `agent-system/extensions/python/agents/python-implementation-agent.md` - pointer
- `agent-system/extensions/python/agents/python-research-agent.md` - pointer
- `agent-system/extensions/rust/agents/rust-implementation-agent.md` - pointer
- `agent-system/extensions/rust/agents/rust-research-agent.md` - pointer
- `agent-system/extensions/solver/agents/solver-implementation-agent.md` - pointer
- `agent-system/extensions/solver/agents/solver-research-agent.md` - pointer
- `agent-system/extensions/typescript/agents/typescript-implementation-agent.md` - pointer
- `agent-system/extensions/typescript/agents/typescript-research-agent.md` - pointer
- `agent-system/extensions/typst/agents/typst-implementation-agent.md` - pointer
- `agent-system/extensions/web/agents/web-implementation-agent.md` - pointer
- `agent-system/extensions/web/agents/web-research-agent.md` - pointer

**Verification**:
- `grep -rln 'canonical idiom VERBATIM' agent-system/*/agents/ agent-system/extensions/*/agents/`
  returns nothing (642's bar: no carrying contract holds a divergent copy). *(verified with one
  named caveat: `agent-system/*/agents/` does not exist in this repo (exit 2, as expected); the
  `agent-system/extensions/*/agents/` form returns exactly one hit --
  `core/agents/general-implementation-agent.md`, the file Classification Rule names as the
  bullet pair's authoritative prose origin and the one explicitly-recorded Check H exclusion, not
  a carrying contract -- so 642's bar (no CARRYING contract holds a divergent copy) is met.)*
- `bash agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` passes (the DONE WHEN
  bar). Run the source-store copy — it resolves `AGENTS_ROOT` to
  `$REPO_ROOT/agent-system/extensions`, so it reads these edits directly with no redeploy.
  *(verified: 0 FAIL, Checks H/K/M all clean)*
- The narrowed suite run named in Tier Justification passes. *(verified with two named,
  non-blocking exceptions: (1) `test-gate-cache-equivalence.sh` fails exactly as the run-all.sh
  roster already marks EXPECTED, unrelated to this task; (2) `test-run-all-selection.sh`'s 4
  failures (case1/case1b/case3/case-fixture-b, all about a dynamically-derived
  zero-text-reference-script fixture, `coupled-surface-lib.sh`, landed 2026-12-09) and
  `test-verify-deploy-context-budget.sh`'s 1 failure (cascading from the deployed-vs-source drift
  gate, gate5) reproduce identically against the Phase 1 commit in an isolated `git worktree`
  checkout -- confirmed pre-existing and independent of this phase's edits. The drift-gate
  failure is additionally the exact case this plan's own "Drift gate deferred by name to Phase 3"
  bullet (below) already anticipates; Phase 3's redeploy discharges it, same as Phase 1.)*
- Drift gate deferred by name to Phase 3, as in Phase 1.

---

### Phase 3: Output-capture form, redeploy, and close [COMPLETED]

**Goal**: `batch-gate-stage.md` prescribes a direct file redirect; the deployed tree is current;
the task's own gates are green.

**Tasks**:
- [x] Re-read `batch-gate-stage.md`'s detached-launch prescription (the `nohup ... &` step with
      the pid written to `specs/.orchestration/.batch-gate-pid-${session_id}`, around line 703,
      plus its "Detachment Mechanics" section) and bring it in line with 561's ruling: output is
      captured by a direct file redirect, never a `tail -N` pipe. Measured at authoring time: the
      file contains no `tail -N` pipe today — every "tail" occurrence is the prose sense ("the
      script's own tail"). Confirm at HEAD, then state the redirect explicitly on the launch form
      if it is absent, rather than inventing a defect. *(completed: confirmed at HEAD -- no defect
      existed; `SKILL.md`'s own launch already used a direct redirect. Added an explicit statement
      of the direct-redirect requirement to both step 2's prose and a new Detachment Mechanics
      bullet in `batch-gate-stage.md`, since its prose previously elided the capture form entirely
      with "...".)*
- [x] Review the `batch-gate-stage.md` `index-entries.json` summary against the edit; regenerate
      line counts. *(completed: summary reviewed, confirmed accurate as written -- it describes
      the gate's purpose, not this implementation-level detail; line_count regenerated 825->831)*
- [x] Redeploy: `bash agent-system/extensions/core/scripts/deploy-headless.sh`. The dispatch
      reports core as STALE relative to the source store before this task's edits, so this
      discharges pre-existing drift as well as this task's own. Use the plain foreground form
      with the Bash tool's `timeout` parameter raised to `600000` — measured today to work
      exactly as documented (see Overview). *(completed: the plain foreground form ran exactly as
      documented. First attempt landed but surfaced a genuine self-introduced
      dead-command-recommendation lint FAIL -- bounded-build-waiter.md's new pointer-source prose
      wrote the literal substring "/outer-`timeout`", misparsed as a dead slash-command; fixed by
      rewording, confirmed 0 violations, then redeployed again. The second deploy's only remaining
      fast-gate FAIL is task-reference lint on `test-git-commit-phase.sh`'s literal `--task 999`
      CLI-flag fixture -- a file this task never touched, committed well before this task started,
      confirmed pre-existing and out of scope.)*
- [x] Run `bash agent-system/extensions/core/scripts/tests/test-validate-bounded-waiter.sh` from whichever path
      resolves (source store: `agent-system/extensions/core/scripts/tests/`) to confirm the hook
      is unregressed — expected green and untouched, since no phase edits the hook. *(completed:
      33 passed, 0 failed, exactly as expected)*

**Timing**: 0.5 hours

**Depends on**: 2

**Verification Tier**: full

**Files to modify**:
- `agent-system/extensions/core/context/contracts/batch-gate-stage.md` - output-capture form stated as a direct file redirect
- `agent-system/extensions/core/index-entries.json` - `summary` review; `line_count` regenerated
- `__WHOLE_TREE__` - this phase runs `deploy-headless.sh`, regenerating the entire deployed tree

**Verification**:
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  — `bash .claude/scripts/verify-touched.sh <this task's touched paths>` — plus an explicit
  deferral of the complete gate set to the orchestration close (Move 4's batch gate). It does not
  invoke the full battery itself. *(completed: `verify-touched.sh --task-dir ... <3 touched
  paths>` -- 17 suite(s) selected, 0 project gate(s), 0 owed, 0 no-suite-by-class -- 17 passed, 0
  failed)*
- `bash agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` passes. *(completed:
  0 FAIL, 12 warnings unrelated to this task, against both the source-store and deployed copies)*
- `test-validate-bounded-waiter.sh` passes. *(completed: 33 passed, 0 failed)*
- The deployed-vs-source drift gate, deferred by name from Phases 1 and 2, is discharged here by
  the redeploy. Measure its HEAD baseline before claiming a clean pass; this plan records none.
  *(completed: redeployed via `deploy-headless.sh`'s plain foreground form; fast-gate battery
  landed at 1 of 43 checks failing -- the pre-existing, out-of-scope task-reference finding named
  above, confirmed unrelated to this task's own edits. The gate5 drift findings this task's own
  edits would have produced, plus the pre-existing drift the dispatch's own deploy-freshness-context
  already flagged before this task started, are both discharged: deployed content for every file
  this task touched now matches source verbatim.)*

## Testing & Validation

- [x] Both pattern files are smaller than at HEAD and state only measured numbers or
      explicitly-flagged safety margins. *(verified: bounded-build-waiter.md 541->523 lines,
      39,157->37,753 bytes; external-process-wait.md 206->203 lines, 13,464->13,039 bytes)*
- [x] Both state the harness's actual behavior: the 600 s foreground ceiling with the tool
      `timeout` parameter raised, confirmed 2026-12-21, and the sub-600s-backgrounding diagnostic.
      *(verified)*
- [x] No agent contract carries a literal copy of the bullet pair. *(verified with the one named
      caveat: `general-implementation-agent.md`, the explicitly-excluded authoritative prose
      home, still carries its own independent elaboration -- not a carrying contract)*
- [x] `bash agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` passes. *(verified:
      0 FAIL against both the source-store and the redeployed copy)*
- [x] `test-validate-bounded-waiter.sh` passes. *(verified: 33 passed, 0 failed)*
- [x] `test-lint-agent-contracts.sh` passes. *(verified: 80 passed, 0 failed)*

## Artifacts & Outputs

- Rewritten `bounded-build-waiter.md` and `external-process-wait.md` (both smaller).
- Pointer form in 25 agent contracts; reconciled `lint-agent-contracts.sh` and its test.
- Updated `batch-gate-stage.md`; regenerated `index-entries.json` line counts; redeployed
  `.claude/` tree.

## Rollback/Contingency

Each phase commits separately (Phase 2 as one atomic batch), so `git revert` of a phase's commit
restores the prior state. Before Phase 2's batch, take a non-reverting checkpoint:
`bash .claude/scripts/git-snapshot.sh 552 --no-revert`. If Phase 2's Check K re-verification
finds the pointer form trips the window predicate and no prohibitive-marker-carrying pointer line
resolves it, stop and report rather than widening the predicate — the predicate's narrowness is
load-bearing.
