# Implementation Summary: Task #838

- **Task**: 838 - Discriminate context exhaustion from an abandoned wait
- **Status**: [COMPLETED]
- **Started**: 2026-12-15T17:50:43Z
- **Completed**: 2026-12-15T20:10:00Z
- **Effort**: ~2.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_discriminate-context-exhaustion.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`orchestrate-cycle-postflight.sh`'s stall/missing-handoff path previously emitted one defect
class, one attributed path, and one abandoned-wrap-up remedy for two causes needing opposite
remedies: a dispatch stuck on an unresolved background wait, and one that ran out of context
mid-phase after committing most of its work. All four plan phases are complete: Phase 1 pinned
the measured shape's stall verdict empirically; Phase 2 added a structural `--context-exhausted`
bypass arm and relay plumbing; Phase 3 narrated the signal on the lead side and conditioned the
re-prompt remedy text; Phase 4 redeployed and confirmed every deferred drift gate and the scoped
touched-path check clean.

## What Changed

- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` — added `--context-exhausted true|false` flag parsing; a `CONTEXT_EXHAUSTED` sibling arm (structurally ahead of the `case "$decline_reason"` switch, after the `QUOTA_EXHAUSTED` arm so quota wins on a conflict) that records no defect, performs no status restore, and never halts the run; folded `context_exhaustion` into the existing `mv3_extra_signals` channel as an additive fourth value; added `phases_completed`/`phases_total` to the `pending_stall_reprompt[]`/`stall_ledger[]` entry shape, sourced from the already-computed plan-heading grep; extended the infra-failure-discrimination guard to also exclude `context_exhausted` cycles.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` — added candidate #1200 (the measured shape's characterization fixture, Phase 1) and the CONTEXT_EXHAUSTED fixture pair (candidates #1160/#1161, Phase 2).
- `agent-system/extensions/core/scripts/tests/test-stall-reprompt-wiring.sh` — added `--argjson pc 0 --argjson pt 0` bindings to its four re-extracted-jq-program invocations, required after the entry shape gained two fields (ripple from Phase 2, not in the plan's declared file list).
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` — added the Idle-notice rule's context-exhaustion branch, `--context-exhausted` threading at the Move 3 postflight call site, and a one-sentence signal-conditioned-remedy pointer in Move 4 (Phase 3).
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` — added the Idle-Notice Variant's Context-Exhaustion Branch subsection, the new "Signal-Conditioned Remedy Text" subsection under Abandoned Wrap-Up (the five-instruction override, precedence rule, and `phases_total=0` fallback), and updated the mt_state_file schema reference for the fifth signal and the two new entry fields (Phase 3).
- `agent-system/extensions/core/context/patterns/infra-failure-discrimination.md` — added "The Context-Exhaustion Class: A Fourth, Independent Signal" section, mirroring the Quota Class's shape (Phase 3).
- `agent-system/extensions/core/context/patterns/context-exhaustion-detection.md` — added a "Scope of this file — agent-side only" section cross-referencing the lead/postflight-side handling this file previously lacked entirely (Phase 3).
- `agent-system/extensions/core/index-entries.json` — updated `infra-failure-discrimination.md`'s summary/keywords to name the quota and context-exhaustion classes it now covers; regenerated both edited notes' `line_count` values (Phase 3).
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` — recorded a dated ceiling move for `skills/skill-orchestrate/SKILL.md` (26500 B -> 28000 B) after compacting the new content to this file's established pointer-dense floor still left it 1002 B over the prior ceiling (Phase 3 ripple).
- Deployed tree regenerated via `deploy-headless.sh` (Phase 4); no source-store edit landed after this run.

## Decisions

- **#1 — context exhaustion is a non-defect outcome, bypassed structurally.** The `CONTEXT_EXHAUSTED` arm sits ahead of the defect-recording switch, exactly like the quota arm's own precedent, removing the attribution decision rather than making it correctly after the fact.
- **#2 — the resume narrowing is composed mechanically.** `phases_completed`/`phases_total` ride on the `pending_stall_reprompt[]` entry, sourced from the plan-heading grep every no-outcome path already computes, so Move 4's remedy composition never has to re-derive them.
- **#3 — resolved empirically in Phase 1, correcting an unverified premise.** The dispatch description claimed `stall_suspected` was *false* in the measured occurrence; candidate #1200's fixture (handoff absent, `.return-meta.json` absent, phase=implement, a commit landed in-window) shows the opposite: `stall_suspected` is computed completely unconditionally (gated only on phase/have_outcome/commit-count, never on `decline_reason`), so it fires `true` in the exact same cycle the `*` catch-all records `HANDOFF_STALE_OR_ABSENT`. **Which path owns the case**: the missing-handoff path owns the *defect-class attribution*, but `stall_suspected` independently owns whether a re-prompt is queued — the two are not mutually exclusive, and a future reader should check the `stall_suspected` block itself (unconditional) rather than infer non-firing from which defect class got recorded.
- **Infra-exempt vs. genuine-work disposition (Phase 2 decision, not pre-stated in the plan's top-level Decisions)**: a context-exhausted cycle is charged as a genuine work cycle, never infra-exempt — mirroring `stall_suspected`'s own precedent (fixture #1000), not the quota class's infra-exempt disposition. Rationale: unlike a transport death or a quota wall, real work was committed and a real dispatch was consumed; infra-exemption would let a dispatch that runs out of context on every attempt escape the cycle budget entirely.
- **Guard-extension decision (Phase 2)**: the infra-failure-discrimination block's `[ "$quota_exhausted" != "true" ]` guard was extended to also exclude `context_exhausted`, for a cleaner log only — `transport_error` is already `false` for a context-exhausted dispatch by construction, so the guard's own condition would already be false either way.

## Plan Deviations

- **Task 2.7** (Phase 2): `test-stall-reprompt-wiring.sh` was not in the plan's declared Files to modify, but adding `phases_completed`/`phases_total` to the `pending_stall_reprompt[]` jq program broke that suite's own re-extracted end-to-end routing proof (unbound `$pc`/`$pt`, jq rc=3). Fixed by binding `--argjson pc 0 --argjson pt 0` at its four call sites plus an explanatory comment; landed via a scoped follow-up commit after widening `file_scope`.
- **Task 3.extra** (Phase 3): `context/config/orchestrator-context-budget.json` was not in the plan's declared Files to modify, but SKILL.md's necessary new content pushed it over its Gate 20 ceiling (28708 B vs. 26500 B). Trimmed to the file's established pointer-dense convention (27502 B, still 1002 B over), then followed this file's own documented house convention: a dated ceiling move to 28000 B recorded in the derivation ledger. This file was also initially missed from the Phase 3 commit itself (its edit had not been added to any progress-file objective's `files_touched`, which `git-commit-phase.sh` derives its stage list from); caught by a post-commit `git status` check and landed via a second scoped follow-up commit.
- No deviation from the plan's own stated Decisions (#1, #2) or Non-Goals: the stall conjunction, the abandoned-wrap-up remedy for genuine background-wait cases, and the quota branch are all unchanged; no new defect-class enum value, no new probe, and no re-prompt budget beyond the single sanctioned one.

## Verification

- Build: N/A (bash/markdown, no build step)
- Tests: Passed — Phase 1: `test-orchestrate-cycle-postflight.sh` (493 assertions, 0 failed, including candidate #1200). Phase 2: the 20-suite selector (`run-all.sh --only ...`) — 20 passed, 0 failed, including the CONTEXT_EXHAUSTED fixture pair (#1160/#1161) and the repaired `test-stall-reprompt-wiring.sh`. Phase 3: the 58-suite selector — 56 of 57 reachable suites passed; the one failure (`test-verify-deploy-context-budget.sh`'s "baseline fixture is not clean") was the pre-redeploy deployed-vs-source drift state the plan explicitly defers to Phase 4, confirmed by re-running Gate 20 directly (clean once the ceiling move landed). `test-gate-cache-equivalence.sh` failed as an already-`known-failures.txt`-registered EXPECTED failure, unrelated to this task. Phase 4: `deploy-headless.sh` → `RESULT=landed_verify_clean` (43/43 checks); `test-deploy-propagation.sh` 11/11 passed; `verify-touched.sh` over all 9 touched paths → rc=0, 49 suites selected, 102 passed/0 failed, 2 OWED (the two markdown pattern files, no suite maps to a prose pattern doc — recorded non-fatally to `records/full-sweep-owed.jsonl`, picked up by the once-per-batch `verify-deploy.sh` close), 0 no-suite-by-class.
- Files verified: Yes (all nine touched paths confirmed present and correctly staged across the four phase commits plus three scoped follow-up commits)

## Impacts

- A dispatch that runs out of context mid-phase after committing real work (the measured
  occurrence this task originated from) no longer has its committed work mischarged as a defect
  against `skill-orchestrate/SKILL.md`, and its one owed re-prompt now tells the lead to resume
  at the specific open phase instead of re-running the entire verification regime in the
  foreground — the single most context-expensive operation available, and exactly the pressure
  that caused the original failure.
- `test-stall-reprompt-wiring.sh`'s own end-to-end routing proof and `skills/skill-orchestrate/SKILL.md`'s Gate 20 context-budget tracking both required small, non-obvious follow-up fixes once the entry shape and file size actually changed — both are now reflected in their own durable records (the test's jq bindings; the budget config's derivation ledger) for a future reader.
- Two markdown pattern files (`infra-failure-discrimination.md`, `context-exhaustion-detection.md`) remain in the touched-path OWED-but-not-yet-suite-covered state (no project gate maps to a prose pattern doc); this is an accepted, non-fatal classification per `verify-touched.sh`'s own contract, not a gap this task left open.

## Follow-ups

- None required for this task's own DONE WHEN bar. A future reader extending the Abandoned
  Wrap-Up relay with a fifth signal should follow the "Signal-Conditioned Remedy Text" pattern
  this task established (read `signal`, override only the one instruction that signal's cause
  makes wrong, leave the rest) rather than inventing a new relay.

## References

- Research report: `specs/838_discriminate_context_exhaustion_from_abandoned_wait/reports/01_discriminate-context-exhaustion.md`
- Plan: `specs/838_discriminate_context_exhaustion_from_abandoned_wait/plans/01_discriminate-context-exhaustion.md`
- `agent-system/extensions/core/context/patterns/infra-failure-discrimination.md`'s "The Context-Exhaustion Class" section
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md`'s "Signal-Conditioned Remedy Text" subsection
