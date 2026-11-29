# Implementation Summary: Task #520

- **Task**: 520 - Emit deploy-ordering instruction in implement dispatch body
- **Status**: [COMPLETED]
- **Started**: 2026-11-27
- **Completed**: 2026-11-27
- **Effort**: ~2.5 hours
- **Dependencies**: None blocking. Non-blocking file-territory overlap on
  `orchestrate-build-dispatch.sh` with open tasks 360, 435, 449, 450, 487 (recorded at the
  dispatch level, no edge asserted).
- **Artifacts**: plans/01_deploy-ordering-instruction.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta

## Overview

Added a static, implement-phase-only `## Deploy Ordering` section to the dispatch body
`orchestrate-build-dispatch.sh` composes, stating that every source-store edit must precede the
phase's final `deploy-headless.sh` run and that none may land after it. The block is gated
solely on `phase=implement` (no plan-derived, territory-derived, or description-derived input),
which keeps it invisible to `test-orchestrate-build-dispatch.sh`'s Group 18 hash-stability pin.
Coverage lands as new Group 24 in that suite, plus a clarifying amendment to Group 18's header
comment stating its pin's true scope. The completion-deploy gate was not touched.

## What Changed

- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` — added the
  `deploy_ordering_instruction` variable (gated solely on `[ "$phase" = "implement" ]`) and its
  emission inside the existing implement-only composition block, positioned after the
  `revision_sentinel` pointer paragraph and before `## Continuation`.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` — narrowed
  Group 18's header comment to state its pin forbids only per-cycle-varying or plan-derived
  content, not any new static section; added Group 24 covering presence on implement (both
  halves of the rule), absence on research/plan, non-suppression under `--clean`, a
  hash-stability companion pin (reusing Group 18's own `cycle_plan_dispatch_hash()`
  extraction), and the mtime/sha256/date/stat re-assertion.

## Decisions

- Phase-only gating, with an in-code comment stating it is a correctness requirement (not a
  stylistic choice): any additional input would make the block sensitive to exactly what Group
  18's pin asserts it ignores.
- Kept every `deploy-headless.sh` reference mid-sentence and quoted (matching
  `deploy_freshness_context`'s shape), so the composer is not reclassified as a GENUINE deploy
  caller by `test-lint-deploy-caller-wrap.sh`.
- Rejected a source-store-presence gate (recorded in the plan's Risks table) — phase-only gating
  is simpler and keeps the Group 18 avoidance argument airtight.

## Plan Deviations

- **Task 3.2** (Group 24 case (e) build `--seq` values) altered: switched from the originally
  drafted alphanumeric form (`24e1`/`24e2`) to purely numeric values (`2401`/`2402`).
  `cycle_plan_dispatch_hash()`'s strip regex for the per-cycle-varying `dispatch_seq` line is
  digits-only (`[0-9]+`), so an alphanumeric seq value survived into the hash input and produced
  a false hash-mismatch failure on first run. Diffing the two dispatch bodies directly confirmed
  the only differing lines were the two already-known per-cycle-varying ones; fixing the seq
  values (not the hash normalizer) resolved it. Recorded as an issue-log entry.
- Case (a)/(d)'s `--clean` flag placement was swapped once during implementation (from an
  initial reversed assignment) to match the plan's literal case labeling exactly — case (a)
  without `--clean`, case (d) with `--clean`, mirroring `sapience_notes_instruction`'s Group 23
  (a)/(b) order. No net effect on coverage; both directions were tested either way.

## Verification

- Build: N/A (bash scripts, no compile step)
- Tests: Passed — `test-orchestrate-build-dispatch.sh`: 257 passed / 0 failed (+8 over the
  recorded 249/0 baseline). `test-lint-deploy-caller-wrap.sh`: 7 passed / 0 failed. Deliberate-
  break check on Group 24 (gate flipped to `research`) produced 4 failures, confirming the group
  has teeth; reverted and re-confirmed 257/0.
- Files verified: Yes — both deployed copies (`.claude/scripts/orchestrate-build-dispatch.sh`,
  `.claude/scripts/tests/test-orchestrate-build-dispatch.sh`) match their source-store
  counterparts after the Phase 4 `deploy-headless.sh` run.

Phase 4 declares **Verification Tier: full**, but this dispatch carried a `## Batch Gate
Deferral` directive naming Phase 4 explicitly, and `verify-deploy.sh` independently refused an
unfiltered run (a live `specs/.gate-lock` batch-gate-pending marker). Discharged against the
scoped tier instead: `verify-touched.sh` over both touched paths selected 9 suites, 9 passed / 0
failed. `deploy-headless.sh`'s own internal fast-gate check separately reported 2 of 41
whole-repo findings (one identified as `dead-command-recommendation lint`, spanning 30 files
across the whole repo, none of them this task's two touched files) — pre-existing/concurrent-
sibling findings, correctly deferred to the once-per-batch close rather than chased down here.

## Impacts

- Every future `/orchestrate` implement-phase dispatch for a source-store-edit task now carries
  an explicit, motivated instruction on deploy ordering, removing the cause of the
  completion-deploy gate's exit-6 refusal (the defect this task was opened to fix) without
  touching the gate itself.
- Research- and plan-phase dispatch bodies are unaffected (confirmed by Group 24 (b)/(c) and a
  manual scratch-fixture spot check).

## Follow-ups

- The sequencing rule could additionally be stated durably in
  `context/standards/source-store-deploy-boundary-narrative.md` as a cross-reference target.
  Raised by the research phase; out of this task's `file_scope` and Scope, so not done here.
  Recorded as an issue-log entry.
- Task 507 (`revisit_pre_sweep_deploy_trigger_ruling`) remains open on the gate/trigger side of
  this same cost; this task is complementary and does not block or get blocked by it.

## References

- Plan: specs/520_emit_deploy_ordering_in_implement_dispatch_body/plans/01_deploy-ordering-instruction.md
- Report: specs/520_emit_deploy_ordering_in_implement_dispatch_body/reports/01_deploy-ordering-instruction.md
