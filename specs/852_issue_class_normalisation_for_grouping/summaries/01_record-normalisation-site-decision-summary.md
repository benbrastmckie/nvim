# Implementation Summary: Task #852

- **Task**: 852 - Issue class normalisation for grouping
- **Status**: [COMPLETED]
- **Started**: 2026-12-15T06:26:10Z
- **Completed**: 2026-12-15T07:25:00Z
- **Effort**: ~1 hour
- **Dependencies**: None
- **Artifacts**: plans/01_record-normalisation-site-decision.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

The task's deliverable was to decide and record whether issue-log `class` normalisation belongs
at write time (`issue-record.sh`), at group time (the aggregator), or both. The research round
had already established that the mechanism is live (`scripts/lib/class-fold.jq`) and that the
reported fragmentation does not reproduce; what was missing was a durable record of *which* site
owns normalisation and *why* the other two candidates are rejected. This implementation lands
that record as a new `### Where Normalisation Lives` subsection in `context/formats/issue-log.md`,
reconciles the coupled `index-entries.json` `line_count`, extends that entry's `summary`, and
redeploys.

## What Changed

- `agent-system/extensions/core/context/formats/issue-log.md` — added `### Where Normalisation
  Lives` under `## Class Value Shape` (after the case/separator-fold paragraph, before
  `### Promoting a Class`): states that normalisation is group-time-only via
  `scripts/lib/class-fold.jq`, that write time (`issue-record.sh`'s `issue_fold_class()`) is
  non-mutating and warn-only, why write-time mutation and a second mutating site are both
  rejected, and that a semantic merge is a one-line `class_aliases` edit.
- `agent-system/extensions/core/index-entries.json` — extended the `formats/issue-log.md` entry's
  `summary` to name the class-normalisation site decision; `line_count` reconciled from 397 to
  420 via `generate-context-line-counts.sh --write`.
- Regenerated `.claude/` deploy tree and `.claude-extensions.json` via `deploy-headless.sh`.

## Decisions

- Discharged the deliverable as a documentation record rather than a code change: the decision
  already holds in live code, so re-implementing it would create a second mechanism (plan D1).
- The record lands in `context/formats/issue-log.md`, not `class-fold.jq`'s header, because the
  missing piece is the *site* decision, which belongs with the field's own contract (plan D2).
- Extended `index-entries.json`'s `summary` rather than leaving it unchanged, since the new
  subsection is a reader-facing addition to what this file documents (plan D3's owed
  registration clause).

## Plan Deviations

- Phase 2's fourth task ("if a post-deploy fast gate FAILs, attribute it...") was not exercised:
  no post-deploy fast gate FAILed. `deploy-headless.sh`'s own internal verify-deploy pass (43
  checks) and the scoped `verify-touched.sh` pass (43 suites, 0 owed, 0 no-suite-by-class) were
  both green, so the conditional never fired.

## Verification

- Build: N/A (documentation-only change plus redeploy)
- Tests: Passed — Phase 1's nine selector-named suites (`run-all.sh --only ...`) all passed
  against the source store; `verify-deploy.sh --skip-slow --only-gate 3,4` passed (doc-lint,
  task-reference lint). Phase 2's redeploy ran `deploy-headless.sh`'s own internal verification
  (43 checks, 0 failures) and the scoped `verify-touched.sh --task-dir ... .claude-extensions.json`
  check (43 suites selected, all passed, 0 owed, 0 no-suite-by-class).
- Files verified: Yes — deployed `.claude/context/formats/issue-log.md` carries the new
  subsection at the same location as the source, and both the source file, the deployed file,
  and `.claude/context/index.json`'s entry agree on `line_count: 420`.
- The full project-wide gate set was deferred to the once-per-invocation batch-gate stage per
  this dispatch's Batch Gate Deferral directive (a `batch-gate-pending` marker was live), and was
  never independently run in full by this dispatch.

## Impacts

- A reader asking "where does issue-log `class` normalisation live, and may I add a new mutating
  site?" can now answer from `context/formats/issue-log.md` alone, without reading three scripts.
- No executable behavior changed: `issue-record.sh`'s warn-only posture, the 18-class seed enum,
  and `class-fold.jq`'s logic are all untouched, matching the plan's Non-Goals.

## Follow-ups

- None. Semantic alias curation (collapsing a genuinely new synonym into `class_aliases`) remains
  a deliberately deferred, separately-evidenced follow-up per the plan's Non-Goals — not owed by
  this task.

## References

- specs/852_issue_class_normalisation_for_grouping/plans/01_record-normalisation-site-decision.md
- specs/852_issue_class_normalisation_for_grouping/reports/01_issue-class-normalisation-grouping.md
- agent-system/extensions/core/context/formats/issue-log.md
- agent-system/extensions/core/index-entries.json
