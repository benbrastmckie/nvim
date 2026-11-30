# Implementation Summary: Oversized Plan Phase-Count Advisory

- **Task**: 689 - Oversized plan phase-count advisory in pre-dispatch review
- **Status**: [COMPLETED]
- **Started**: 2026-11-29T19:16:00Z
- **Completed**: 2026-11-29T21:40:00Z
- **Effort**: ~2.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_phase-count-advisory.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Added a new report-only advisory class (Class K) to `orchestrate-predispatch-review.sh`: for
each admitted batch candidate with a plan artifact on disk, it resolves that candidate's newest
plan file, counts conforming `### Phase N:` headings, and warns when the count exceeds a
declared threshold of 10, naming the task, the count, and `/task --expand` as the remedy. The
class is strictly advisory -- it never blocks, defers, fails, alters a status, or changes the
script's exit code. Work landed in the source store (`agent-system/extensions/core/**`) and was
published to the deployed `.claude/` tree by a closing redeploy.

## What Changed

- `agent-system/extensions/core/scripts/orchestrate-predispatch-review.sh` -- sources
  `lib/phase-heading-patterns.sh`; declares `PHASE_COUNT_ADVISORY_THRESHOLD=10` with its
  rationale comment; adds the Class K computation loop (project-name resolution, newest-plan
  lookup, whole-file non-conforming-heading gate before any filtered count, threshold
  comparison) and its report section (placed after Class G, before the pre-existing `exit 0`);
  updates the header's class count from TEN to ELEVEN and adds the Class K paragraph.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-predispatch-review.sh` -- adds
  the `lib/phase-heading-patterns.sh` sandbox declaration (`require_file` + `setup_sandbox` cp
  line) and four new scenarios (12-15) covering the firing, at-threshold-silent,
  no-plan-artifact, and non-conforming-suppressed cases, each asserting `$LAST_EXIT -eq 0`.
- `agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md` -- adds a
  Classification Table row for the new class (ADVISORY) and a cross-reference note naming both
  phase-count-derived advisories (`cycle_budget_advisory` and Class K) and the distinct question
  each answers.
- `agent-system/extensions/core/scripts/tests/test-lint-fixture-dependency-declaration.sh` --
  updated its own Case 7 self-test fixture (a seeded copy of `orchestrate-predispatch-review.sh`
  used to test the lint tool's OPTIONAL-vs-MANDATORY classification) to declare the new
  mandatory `lib/phase-heading-patterns.sh` dependency, which Class K's sourcing line introduced.
- A regenerated deployed `.claude/` tree carrying all of the above (confirmed: deployed
  `orchestrate-predispatch-review.sh` carries Class K and the ELEVEN-classes header).

## Decisions

- Class K's placement in the report is after Class G, immediately before the script's
  pre-existing `exit 0` -- one of the two sanctioned alternatives, chosen because it leaves
  every pre-existing section's output order byte-identical.
- The threshold (10, fires at 11+) is not re-derived; it points at
  `docs/architecture/orchestrate-state-machine.md`'s already-measured 127-task sample by name,
  matching the boundary `cycle_budget_advisory` already uses, with the mode-unaware residual
  explicitly accepted and documented at the declaration site.
- Class K reads only the candidate's own plan file (via `lib/phase-heading-patterns.sh`'s
  primitives) -- no subprocess call to `orchestrate-batch-admit.sh`, no `state.json` write on
  any path, consistent with the script's existing forbidden-calls contract.

## Plan Deviations

- **Task 5.3** altered: the plan's literal "non-red `RESULT=` from `deploy-headless.sh`" criterion
  could not be satisfied absolutely. Of the fast-gate failures that surfaced, one (the lint
  tool's own Case 7 self-test fixture under-declaring Class K's new mandatory dependency) was
  genuinely attributable to this task's own work and was fixed. The remaining two (an
  Orchestrator context budget overage on `commands/orchestrate.md`/`skills/skill-orchestrate/SKILL.md`)
  were caused by concurrent sibling task 741's own already-committed Phase 1 work, entirely
  outside this task's declared file_scope -- fixing them would mean editing files actively owned
  by a concurrently-dispatched sibling. Closed via a `#### Reasoned Exclusions` record under
  Phase 5 in the plan rather than retried further; Phase 5 closed `[COMPLETED WITH EXCLUSIONS]`.
- A real defect was found and fixed mid-implementation (not a plan deviation, but worth noting
  for the record): Class K's initial project_name-resolution `jq` call was missing the `-n` flag
  every other `jq` call in the script uses, silently producing zero rows and masking every
  firing case. Caught by Phase 3's own Scenario 12 before being committed; fixed and reverified.

## Verification

- Build: N/A (bash scripts, no build step)
- Tests: `test-orchestrate-predispatch-review.sh` -- 48 passed, 0 failed (37 baseline + 11 new
  assertions). `test-lint-fixture-dependency-declaration.sh` -- 18 passed, 0 failed.
  `lint-fixture-dependency-declaration.sh` -- 0 violations across 16 selected suites.
  `shellcheck -S warning` -- clean on all four edited shell files.
- Files verified: Yes -- deployed `.claude/scripts/orchestrate-predispatch-review.sh` confirmed
  carrying `Class K` (8 occurrences) and the `ELEVEN classes` header, zero `TEN classes` residue.
  Scoped `verify-touched.sh` over all four of this task's own touched paths: 5 suites selected,
  5 passed, 0 failed, 0 owed.

## Impacts

- `/orchestrate`'s pre-dispatch review now surfaces, once per invocation, a structural
  "this plan is probably too big for one dispatch" signal at admission time, independent of the
  mid-run `cycle_budget_advisory` mechanism, closing the gap the originating record (a 7-phase
  plan admitted as a single task, discovered oversized only after two partial dispatches) named.
- No change to any blocking/admission behavior, exit code, or `state.json` write path -- purely
  additive and advisory.

## Follow-ups

- None owned by this record. Dividing the specific 7-phase task that motivated this signal
  remains a separate `/task --expand` operation, explicitly excluded from this deliverable by
  the dispatch's own description.
- The two residual `deploy-headless.sh` fast-gate failures (Orchestrator context budget overage
  on `skills/skill-orchestrate/SKILL.md`) are task 741's (or the operator's) to resolve -- not a
  follow-up owned by this record, since this task's own work neither caused nor can fix them.

## References

- Plan: `specs/689_oversized_plan_phase_count_advisory/plans/01_phase-count-advisory.md`
- Research: `specs/689_oversized_plan_phase_count_advisory/reports/01_phase_count_advisory.md`
- Reference implementation copied from: `orchestrate-cycle-plan.sh`'s `cycle_budget_advisory`
  block
- Documentation updated: `context/patterns/batch-orchestration-guardrails.md`
