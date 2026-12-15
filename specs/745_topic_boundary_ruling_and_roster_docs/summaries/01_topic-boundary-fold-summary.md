# Implementation Summary: Task #745

- **Task**: 745 - Rule on the agent-system / core-agent-system topic boundary and document it or fold the split
- **Status**: [COMPLETED]
- **Started**: 2026-12-15
- **Completed**: 2026-12-15
- **Effort**: 2 hours
- **Dependencies**: None
- **Artifacts**: plans/01_topic-boundary-fold.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Executed disposition (b) ruled by the research report: the `agent-system` / `core-agent-system`
topic split was stale, tracking no documented or mechanically-enforceable distinction. Folded
every live `core-agent-system`, `agent-system-quality`, and mis-cased `nix extension` entry into
a single flat topic, reconciled `active_topics` to agree exactly with the live-entry set in both
directions, recorded the flat-roster rule and its worked example in the source store, and
redeployed.

## What Changed

- `specs/state.json` — 14 task entries (`860, 859, 849, 842, 757, 454, 480, 566, 605, 768, 769,
  745, 824, 813`) folded/normalized to `agent-system` or `nix-extension`; `active_topics` reduced
  from 17 values to 12, dropping `core-agent-system`, `opencode`, `lean-extension`,
  `typescript-extension`, `orchestrate-triage`, and the mis-cased `nix extension`.
- `specs/TODO.md` — regenerated to match.
- `agent-system/extensions/core/context/formats/task-order-format.md` — new "Roster Agreement
  and the One-Topic-Per-Concept Rule" subsection under Topic Taxonomy, stating the
  `active_topics`-is-canonical invariant and citing this repository's `agent-system` /
  `core-agent-system` case as the worked example.
- `agent-system/extensions/core/context/patterns/topic-assignment-pattern.md` — note under the
  Mode C path heuristic table recording it as deliberately path-only, consistent with a flat
  roster by design.
- `agent-system/extensions/core/index-entries.json` — `line_count` fields regenerated for both
  edited files.
- Deployed `.claude/**` tree redeployed via `deploy-headless.sh` to carry the source-store edits.

## Decisions

- The documented roster is `active_topics` itself, not a second hardcoded enumeration in
  `task-order-format.md` — avoids the document going stale as tasks are created/folded/archived.
- `agent-system-quality` (one `not_started` entry, absent from `active_topics`) folds to
  `agent-system` by the same rule this task rules, not just the pair the description named.
- The mis-cased `nix extension` value normalizes to `nix-extension` (kebab-case, matching the
  `solver-extension` naming convention), not Mode C's stale `nix-config` row.
- `completed`-status entries carrying `core-agent-system` (16 at close) are left alone; archival
  removes them from `active_projects` in its own pass.

## Plan Deviations

- **Phase 1, task 6**: the plan's Scope Hypothesis named 3 orphaned `active_topics` values
  (`opencode`, `lean-extension`, `typescript-extension`). Re-measurement at HEAD found a 4th:
  `orchestrate-triage` carried zero live entries (only 2 completed-only entries), so it was
  removed too under the roster-agreement criterion.
- **Phase 3, task 1**: skipped the plan's literal unscoped `verify-deploy.sh` baseline-measurement
  task. This dispatch's own Batch Gate Deferral directive (a multi-task `/orchestrate` batch)
  requires discharging this phase's declared full verification tier against a scoped narrowing
  instead of an independent full sweep; the plan's own Phase 3 verification bullet 2 already
  anticipates this under `/orchestrate`. Ran a scoped `verify-touched.sh --task-dir` call over
  this task's 5 actually-touched paths instead.

## Verification

- Build: N/A
- Tests: Passed (with transient, confirmed-non-regression retries — see Follow-ups)
- Files verified: Yes

- `jq` confirms zero live entries carry `core-agent-system`; `active_topics` (12 values) agrees
  exactly with the live-topic set, both directions.
- `grep -rn "core-agent-system" agent-system/` and `.claude/context/` both resolve to the stated
  rule's worked example, not zero hits.
- `check-task-references.sh`: PASS, 0 occurrences. No record-versioning phrase present in either
  edited file's added lines.
- `generate-context-line-counts.sh --check`: clean (619/619 exact).
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <8 Phase-2 suites>`: 8
  passed, 0 failed.
- `bash .claude/scripts/tests/run-all.sh --only test-manage-topics-create-order.sh`: 1 passed,
  0 failed.
- `deploy-headless.sh`: RESULT=landed_verify_clean on its second run (43/43 checks); the first
  run's single gate6 timeout was confirmed load-correlated by an isolated retry (0 failed, 22s).
- Scoped `verify-touched.sh --task-dir` over this task's 5 touched paths: the 2 source-store
  markdown files resolved to OWED (recorded to `records/full-sweep-owed.jsonl`, deferred to the
  once-per-batch close per the dispatch's own directive, never forgiven); its two run-all.sh
  batteries (112 + 102 suites) showed 2 transient failures (`test-gate-cache-equivalence.sh`,
  already classed EXPECTED/pre-existing; `test-orchestrate-cycle-plan.sh`, a 600s TIMEOUT),
  both confirmed load-correlated, not regressions, by isolated re-runs (739/739 passed in the
  latter case).

## Impacts

- Future topic assignment for agent-system-layer work has exactly one documented target
  (`agent-system`); the `topic-assignment-pattern.md` Mode C heuristic's existing
  `.claude/`/`specs/` → `agent-system` mapping already matches the flat roster and needed no
  behavioral change.
- `manage-topics.sh` required no code change — its existing `set`/`add`/`remove` primitives were
  sufficient for the fold, as the plan anticipated.

## Follow-ups

- This dispatch's shared `specs/` and `.claude/` trees were under heavy concurrent write/test
  load from sibling `/orchestrate` dispatches throughout the run, producing several transient
  test/gate timeouts that cleared on isolated retry (`test-gate-cache-equivalence.sh`,
  `test-backfill-file-scope.sh`, `test-git-commit-scoped.sh`, `test-orchestrate-conclusion-roadmap.sh`,
  `test-orchestrate-cycle-plan.sh`, `test-skill-base-lifecycle.sh`, and one `gate6`
  (`lint-agent-contracts.sh`) deploy-time timeout). All recorded via `issue-record.sh`
  (class `flaky-verification`); none traced to this task's own edits.
- The two source-store markdown edits were recorded OWED by `verify-touched.sh` (no suite/gate
  maps to a pure-doc path); deferred to the once-per-batch `verify-deploy.sh` close per this
  dispatch's Batch Gate Deferral directive, never forgiven.
- Mode C's stale `nix-config` path-heuristic row (vs. the surviving `nix-extension` topic) is an
  out-of-scope staleness finding per the plan's Decisions — not fixed here; candidate for its own
  task if desired.

## References

- specs/745_topic_boundary_ruling_and_roster_docs/reports/01_topic-boundary-ruling.md
- specs/745_topic_boundary_ruling_and_roster_docs/plans/01_topic-boundary-fold.md
- agent-system/extensions/core/context/formats/task-order-format.md
- agent-system/extensions/core/context/patterns/topic-assignment-pattern.md
