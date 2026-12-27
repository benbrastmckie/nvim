# Implementation Summary: Task #640

- **Task**: 640 - Guard derived percentage claims (add outer-span-vs-per-pair-sum bug class to census-methodology.md)
- **Status**: [COMPLETED]
- **Started**: 2026-12-26
- **Completed**: 2026-12-26
- **Effort**: small (single doc edit)
- **Dependencies**: None
- **Artifacts**: reports/01_guard-derived-percentage-claims.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, census-methodology.md

## Overview

Added a fifth bug class to `census-methodology.md`'s catalogue: a ratio or percentage over
delimited regions measured by outer span (first opening delimiter to last closing delimiter)
instead of summing each pair's own interior. This directly implements the research report's
Recommendation 2 verbatim, plus the heading/intro renumbering from Recommendation 1.

## What Changed

- `agent-system/extensions/core/context/standards/census-methodology.md` — renamed `## The Four
  Bug Classes` to `## The Five Bug Classes` (and the matching intro-sentence "four" → "five");
  appended a new `### Bug class 5: a ratio or percentage over delimited regions, measured by
  outer span instead of summing each pair's own interior` entry after bug class 4 and before
  `## Tool Boundaries`, containing the 94%-vs-7% worked example (`docs/ci.md`, 1,372/1,457 vs.
  103/1,457 lines) and an authoring-discipline instruction tying a published derived percentage
  to Part 3 (cross-check) of the existing Three-Part Rule. The entry's own `**Addressed by**`
  line states plainly that no `census-count.sh` subcommand implements this method.

## Decisions

- Followed the research report's finding that the live file already held four bug classes (not
  three, as the task description's 56-day-old premise stated) — the new entry is the fifth, a
  pure renumbering with no scope change.
- No change to `census-count.sh`, its tests, or any hook/lint — explicitly out of scope per the
  task description and confirmed unnecessary by the report's subcommand-inventory finding.

## Plan Deviations

- None (implementation followed the research report's Recommendations verbatim; this task had
  no plan artifact — route verdict `implement_direct`).

## Verification

- Build: N/A (prose-only doc change)
- Tests: N/A
- Files verified: Yes — `git grep` confirms no other source-store file references "Four Bug
  Classes"; `check-task-references.sh` passes with 0 unexempted occurrences on the changed file.
- Scoped gate check: `verify-touched.sh --task-dir ... census-methodology.md` found zero
  real coverage (no mapped suite, lint, or gate for this prose-only context-standards file) and
  refused with a `FINDING`-prefixed OWED verdict (exit 3) rather than a pass, per this dispatch's
  own NO APPLICABLE NARROWING FORM guidance. The path is recorded in this task's own
  `records/full-sweep-owed.jsonl` and deferred, not forgiven, to the once-per-batch
  `verify-deploy.sh` close at the end of this /orchestrate invocation.

## Impacts

- Future authors/reviewers of a derived ratio or percentage over delimited regions (e.g. a
  "generated" markup census) now have a named bug class and worked example to check against, and
  an explicit instruction to state numerator/denominator and cross-check per Part 3 before
  publishing such a figure.

## Follow-ups

- None.

## References

- specs/640_guard_derived_percentage_claims/reports/01_guard-derived-percentage-claims.md
- agent-system/extensions/core/context/standards/census-methodology.md
