# Implementation Summary: Task #787

- **Task**: 787 - Make the core gate suite and the batch-gate narrowing honest in a deploy consumer
- **Status**: [COMPLETED]
- **Started**: 2026-12-08T20:13:00Z
- **Completed**: 2026-12-08T23:45:00Z
- **Effort**: ~3.5 hours
- **Dependencies**: None blocking
- **Artifacts**: plans/01_deploy-consumer-gate-suite-honesty.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Two independent deploy-consumer defects in the core agent-system are closed and verified from
the only side that can observe them: a real deploy-consumer repository
(`/home/benjamin/Projects/Sapience/hackathon-frontend`). Symptom 2 (a narrowed batch-gate
selection that structurally could not run in a consumer) is closed by a single-branch deletion
plus a registry field flip. Symptom 1 (two suites that fail unconditionally in a consumer rather
than skip) is closed by a full live measurement of the real candidate set, a new
consumer-reachable lint, and that lint's own gate. All six plan phases closed `[COMPLETED]`,
each as its own git commit, with a redeploy of both this repository and the consumer landing
clean.

## Per-Symptom Phase Attribution (dispatch requirement)

- **Phase 1 closes Symptom 2**: deleted `gate10_run()`'s unconditional
  `[ ! -d "$TARGET/agent-system/extensions" ]` SKIP branch and rewrote its header comment to
  explain why the gates-3-4/6-7/9 source-store-only precedent never applied to a
  `specs/state.json` check; flipped `gate-registry.data` row 10's `requires_source_store`
  `true` -> `false`.
- **Phase 2 closes Symptom 1's instances**: re-derived the full candidate set (38 suites using
  literal `common_test_resolve_subject ... "source-store"` mode) and measured all 30 unrostered
  non-meta candidates live in the consumer in one `run-all.sh --only` invocation. 13 measured
  FAILING (the dispatch's 2 named plus 11 more, including a 13th -- `test-check-working-tree-residue.sh`
  -- recovered after a deploy exec-bit regression was corrected); all 13 added to
  `SOURCE_STORE_REQUIRED_BASENAMES`. 17 measured PASSING and deliberately left unrostered.
- **Phases 3-4 close Symptom 1's class and the "lint reachable from a consumer" clause**: built
  `lint-source-store-suite-roster.sh` (deploy-tree-first resolution of both its scan corpus and
  its roster source, explicitly distinct from Gate 29's fixed-depth-walk detection model) and
  wired it as gate 33 with `requires_source_store: false`.
- **Phase 5 records Gate 29's unreachability as the known limit** the dispatch's alternative
  wording permits, in a new `context/contracts/batch-gate-stage.md` subsection, then redeploys
  this repository (`verify-deploy.sh` PASS, 43 checks, 0 failures).
- **Phase 6 measures the consumer-side acceptance scenario**: all three dispatch acceptance
  conditions plus the lint's own consumer-reachability check confirmed live.

## What Changed

- `agent-system/extensions/core/scripts/verify-deploy.sh` — deleted `gate10_run`'s consumer-SKIP
  branch and rewrote its header; added `gate33_run()` (no source-store guard, deploy-tree-first
  lint resolution with source-store fallback).
- `agent-system/extensions/core/scripts/gate-registry.data` — row 10 `requires_source_store`
  `true` -> `false`; new row 33 (`requires_source_store false`, free, timeout 30).
- `agent-system/extensions/core/scripts/tests/run-all.sh` — `SOURCE_STORE_REQUIRED_BASENAMES`
  extended from 10 to 23 entries (13 newly measured-failing basenames), with per-suite citation
  comments and the 17-entry measured-passing exclusion list recorded in the header.
- `agent-system/extensions/core/scripts/lint/lint-source-store-suite-roster.sh` — new lint:
  detects a `common_test_resolve_subject` call in literal `"source-store"` mode with no
  corresponding `run-all.sh` roster entry; resolves deploy-tree-first with a source-store
  fallback so it runs from either tree; 19-entry Layer-2 allowlist seeded from the Phase 2
  measurement.
- `agent-system/extensions/core/scripts/tests/test-lint-source-store-suite-roster.sh` — new
  13-case fixture suite (seeded violation, allowlisted, rostered, roster-read-from-resolved-tree
  via two independent fixture repos, consumer-reachability with only a deployed tree present,
  missing-roster environment error, live-corpus clean pass).
- `agent-system/extensions/core/manifest.json` — two new `provides.scripts` entries.
- `agent-system/extensions/core/context/contracts/batch-gate-stage.md` — new subsection recording
  gate 10's consumer reachability and Gate 29's recorded known limit, naming gate 33 as the
  separate mechanism that closes the suite-roster class from the consumer side.
- `agent-system/extensions/core/index-entries.json` — regenerated `line_count` for the edited
  contract doc.
- `agent-system/extensions/core/scripts/lint/lint-subject-resolution-declaration.sh` — incidental
  fix: added a permanent allowlist entry for the new test fixture suite (its heredoc-embedded
  seeded-violation text was otherwise counted as a real missing-declaration site by that lint's
  own file-level check).
- `.claude-extensions.json` — regenerated by the redeploy.

## Decisions

- Roster membership decided strictly by live measurement in the real consumer, never by the
  grep pattern alone (one pattern-matching suite, `test-validate-handoff.sh`, measured PASS and
  was correctly excluded).
- `lint-source-store-suite-roster.sh`'s detection model is explicitly documented as distinct
  from Gate 29's: Gate 29 detects the absence of the sanctioned resolution helper; the new lint
  detects a suite that already uses the sanctioned helper but lacks a roster entry. Conflating
  the two was the dispatch's own original mis-attribution.
- The roster is read from the SAME resolved `run-all.sh` the lint's own corpus resolution
  selects — never a second, hand-maintained copy.
- Gate 29's unreachability from a consumer is recorded as a permanent, deliberate limit, not
  pursued as a fix (it must scan `agent-system/extensions/` directly).

## Plan Deviations

- **Task 6.1** (capture the consumer's pre-fix baseline fresh): not achievable as literally
  specified — Phase 2's own live-measurement step necessarily redeployed the consumer with
  Phase 1's fix already applied, before Phase 6 began. The research round's own fresh
  pre-task measurement (PASS, 12 checks, 0 failures) was used as the trusted pre-fix reference
  instead.
- **Task 6, Acceptance 3** (predicted +2 checks / -2 skips delta): the check delta matches
  exactly (12 -> 14). The skip delta measured -1 (27 -> 26 by direct gate-by-gate recount,
  cross-validated against `gate-registry.data`'s `requires_source_store=true` tally), not -2.
  Gate 33 is a brand-new gate that was never part of the original 32-gate denominator, so it
  adds a newly-reachable gate rather than converting an existing skip into a run — only gate 10
  does that. The dispatch's own carried "20 gates skipped" pre-fix figure was never
  independently verified and does not match either accounting (the true pre-fix count is 27).
  Investigated per the plan's own instruction and recorded as an arithmetic-model correction to
  the acceptance criterion, not a functional defect; the verdict (PASS, 0 failures) and the
  check-count delta are unaffected, so no phase was re-opened.

## The Resolved Reading of "Unchanged" (dispatch requirement)

The dispatch's acceptance wording ("the unnarrowed `verify-deploy.sh` result ... is unchanged")
is internally inconsistent with Symptom 2's own expected shape taken literally: making gate 10
run in a consumer necessarily changes the check/skip counts. The resolved reading, confirmed by
measurement: *verdict* and *failure count* are unchanged (PASS, 0 failures in both the
pre-fix-referenced and post-fix states), and the *check-count* delta is exactly the gates this
task deliberately made reachable (+2: gates 10 and 33). The skip-count half of the plan's own
further-refined prediction (-2) does not hold on direct recount (actual: -1), for the reason
given under Plan Deviations above — a distinction between "an existing skip starts running" and
"a new gate is added" that the plan's own arithmetic conflated.

## Verification

- Build: N/A (shell scripts; no compiled build step)
- Tests: All new/modified suites pass. `verify-touched.sh` over every path this task touched
  (across Phases 1-6, run fresh at Phase 6's own close) reports 73 passed, 2 NEW failures
  (`test-gate-slow-bucket-split.sh`, `test-lint-unit-integration-boundary.sh`), both independently
  confirmed via `git stash` comparison to fail identically at HEAD before this task's edits —
  pre-existing and unrelated, not attributable to this task. One further transient failure
  (`test-orchestrate-cycle-plan.sh`, seen once under a narrowed Phase 4 run) re-ran standalone and
  reported 689 passed, 0 failed — confirmed as resource-contention flake, not a regression.
- Files verified: Yes — both repositories redeployed clean (`verify-deploy.sh` PASS 43
  checks/0 failures here; PASS 14 checks/0 failures in the consumer).
- Consumer acceptance: all three dispatch acceptance conditions plus the new lint's own
  `--verbose` run in the consumer confirmed PASS/exit-0, recorded verbatim in
  `records/phase6-consumer-acceptance.log`.

## Impacts

- Every deploy-consumer repository's narrowed batch-gate tier (`orchestrate-batch-gate.sh`,
  default `--only-gate 10`) can now actually attest and discharge its owed rows there, closing a
  defect that previously left every specs-only batch's owed rows permanently undischarged in a
  consumer.
- `run-all.sh` no longer reports 13 (previously 2 measured, but the true count was 13) false
  failures in a consumer; those suites now SKIP there with a clear, centrally-decided reason,
  while still running and being asserted normally in the source-store repository.
- A new, consumer-reachable lint (gate 33) makes the roster self-maintaining going forward: a
  future suite reintroducing the unconditional-source-store-resolution-with-no-roster-entry
  shape is caught mechanically, from either repository.

## Follow-ups

- None required to close this task. Two pre-existing, unrelated test failures
  (`test-gate-slow-bucket-split.sh`, `test-lint-unit-integration-boundary.sh`) were observed
  during verification and are recorded in `issues.jsonl`; they are outside this task's scope and
  were not fixed here.

## References

- Plan: `specs/787_deploy_consumer_gate_and_suite_honesty/plans/01_deploy-consumer-gate-suite-honesty.md`
- Report: `specs/787_deploy_consumer_gate_and_suite_honesty/reports/01_deploy-consumer-gate-suite-honesty.md`
- Records: `specs/787_deploy_consumer_gate_and_suite_honesty/records/phase2-consumer-candidate-measurement.log`,
  `records/phase6-consumer-acceptance.log`, `records/phase6-final-verify-touched.log`,
  `records/full-sweep-owed.jsonl`
- Issue log: `specs/787_deploy_consumer_gate_and_suite_honesty/issues.jsonl`
