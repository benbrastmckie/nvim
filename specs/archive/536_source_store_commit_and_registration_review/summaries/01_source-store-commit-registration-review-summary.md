# Implementation Summary: Task #536

- **Task**: 536 - Source-store-aware commit path and plan-time registration-description review
- **Status**: [COMPLETED]
- **Started**: 2026-12-09
- **Completed**: 2026-12-09
- **Effort**: ~3 hours
- **Dependencies**: 524 (completed; its ruling was consulted, not re-litigated)
- **Artifacts**: plans/01_source-store-commit-registration-review.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Closed two independent gaps. Part 1 made commit routing for a `SOURCE_STORE`-classified path
explicit and documented (gap b), and ruled the cross-repository foreign-hunk case on measured
zero-caller evidence rather than building unused lease infrastructure (gap a). Part 2 added a
plan-time Registration-description review obligation to `plan-format.md` and `planner-agent.md`
so a plan that rewrites a registered context note's content must enumerate that note's own
registration descriptions as review targets, then self-applied that new obligation to this
plan's own edits before closing.

## What Changed

- `agent-system/extensions/core/context/standards/source-store-deploy-boundary-narrative.md` —
  new "Commit Routing for a SOURCE_STORE-Classified Path" subsection (the sanctioned
  `commit-source-store-path.sh` route, the one V10-veto recovery exception, the hand-run-plumbing
  prohibition) and a new "Concurrency Qualifier: Cross-Repository Staging Has the Same Gap, at a
  Different Scope" subsection, cross-referencing `git-staging-scope.md`'s single-repository
  statement of the same finding.
- `agent-system/extensions/core/agents/general-implementation-agent.md` — added a `SOURCE_STORE`
  conditional branch to the canonical V10 recovery site's step 2 (routes to
  `commit-source-store-path.sh` instead of `git-commit-scoped.sh` when the dropped path
  classifies `SOURCE_STORE`), and a single naming clause (not a duplicated branch) at the second
  V10 site, which was found to restate rather than purely delegate by reference.
- `agent-system/extensions/core/scripts/commit-source-store-path.sh` — added a "KNOWN LIMITATION"
  header paragraph recording the cross-repository foreign-hunk limitation as accepted on measured
  zero-caller evidence.
- `agent-system/extensions/core/context/formats/plan-format.md` — new
  "**Registration-description review obligation.**" subsection after the existing
  Coupled-generated-surface obligation.
- `agent-system/extensions/core/agents/planner-agent.md` — Stage 4 item 16 (cross-reference to
  the new obligation) and a matching Critical Requirements MUST NOT item 16.
- `agent-system/extensions/core/index-entries.json` — corrected the narrative doc's `summary` to
  enumerate its two new sections; reviewed `plan-format.md`'s `summary` and concluded no change
  was needed (generic enough); reconciled every `line_count` via
  `generate-context-line-counts.sh --write` (unnarrowed).
- `core` extension redeployed; `.claude/**` mirror confirmed byte-identical (md5) to the source
  store for every edited file.

## Decisions

- **Phase 2 Branch A taken** (documentation-only): measured the caller population across every
  repository on this machine declaring `core.source_dir` into this source store (10
  repositories) and found zero active tasks with a concurrently-dispatched, same-path
  `file_scope` collision in any consuming repository. Only cslib (one `not_started` task, no
  sibling) and BimodalLogic's archive (82 abandoned/migrated entries, several with
  prose-overlapping paths among each other but never executed concurrently) reference
  `agent-system/` paths in `file_scope` at all. Branch B's `user_decision` escalation was
  therefore not needed.
- **plan-format.md's registered-note `summary` left unchanged**: reviewed against the new
  content and concluded, as a reached conclusion rather than an assumption, that "Implementation
  plan file format specification" remains accurate.
- **No `README.md` edit**: confirmed at implementation time (re-run grep) that
  `agent-system/extensions/core/README.md` carries no descriptive row for either rewritten note.
- **No new `### Enforcement level (...)` subsection** for the Registration-description
  obligation: that paired-heading pattern in `plan-format.md` is reserved for obligations with an
  actual `scripts/validate-artifact.sh` check; a purely judgment-only obligation states its
  no-mechanical-check rationale inline instead (matching the precedent of the existing
  Counts-are-hypotheses obligation).

## Plan Deviations

- **Phase 1, task 5** (verify the second V10 recovery site): the site was found to RESTATE the
  two-step remedy rather than purely delegate by reference, exactly as the phase's own Scope
  Hypothesis anticipated as a possible outcome. A single naming clause was added there instead of
  duplicating the full branch text, per the plan's explicit instruction for that case.
- **Phase 2, Branch B task**: skipped — Branch A was taken since the measured caller population
  was empty, so Branch B's escalation path did not apply.
- **Process deviation (non-content)**: Phase 1's own closing commit landed with its plan heading
  still reading `[IN PROGRESS]` — the mark-completed step was executed after, not before, that
  commit. Repaired via the Stage 5a marker-repair backstop before Phase 2's commit; recorded in
  the issue log. No content was lost; only the commit attribution of the marker fix landed one
  phase later than ideal, which is itself recorded as a separate, resolved issue.

## Verification

- Build: N/A (markdown/shell documentation changes only)
- Tests: Per-phase scoped suites (`verify-touched.sh`) all passed at each phase boundary;
  `bash -n` and `shellcheck` clean on `commit-source-store-path.sh`.
- `check-extension-docs.sh core`: 0 issues (PASS: all extensions OK) after Phase 4's
  redeploy and `generate-context-line-counts.sh --write` reconciliation.
- `check-deploy-freshness.sh core`: rc=0, no staleness, confirmed post-redeploy.
- Files verified: Yes (md5-identical source-store vs. deployed mirror for every edited file).
- One pre-existing, unrelated full-battery gate failure was observed and recorded non-fatally
  (the orchestrator context budget gate on `skills/skill-orchestrate/SKILL.md`, already at its
  current byte count at the starting commit, untouched by this task) and one EXPECTED/0-NEW
  timeout (`test-gate-cache-equivalence.sh`, registered load-sensitive/timeout-prone) — neither
  is a regression this task introduced.

## Impacts

- An agent following `general-implementation-agent.md`'s V10 recovery procedure now has an
  explicit, sanctioned route for a `SOURCE_STORE`-classified dropped path, closing the gap that
  forced the originating incident to improvise git plumbing.
- A future plan that rewrites a registered context note's content is now held, by
  `plan-format.md`'s obligation and `planner-agent.md`'s matching MUST NOT bullet, to enumerating
  that note's registration descriptions as review targets rather than assuming them stable.

## Follow-ups

- None. Part 1's foreign-hunk case is recorded as an accepted limitation on measured evidence,
  not a deferred build item; Part 2 is a prose obligation with no planned mechanical gate (prose
  accuracy is not mechanically decidable, stated explicitly in the obligation itself).

## References

- Plan: `specs/536_source_store_commit_and_registration_review/plans/01_source-store-commit-registration-review.md`
- Research report: `specs/536_source_store_commit_and_registration_review/reports/01_source_store_commit_and_registration.md`
- Progress files: `specs/536_source_store_commit_and_registration_review/progress/phase-{1,2,3,4}-progress.json`
- Issue log: `specs/536_source_store_commit_and_registration_review/issues.jsonl`
