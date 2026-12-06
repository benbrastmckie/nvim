# Implementation Summary: Task #772

- **Task**: 772 - Lint agent contracts suite parallel flake
- **Status**: [COMPLETED]
- **Started**: 2026-12-06T05:56:00Z
- **Completed**: 2026-12-06T06:50:00Z
- **Effort**: ~1 hour
- **Dependencies**: None
- **Artifacts**: plans/01_fix-suite-parallel-flake.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`test-lint-agent-contracts.sh` flaked under parallel execution because 63 of its assertion
sites used an `echo "$out" | grep -q ...` idiom that, under `set -o pipefail`, could have
`grep`'s early exit race `echo`'s still-in-progress writes into a spurious SIGPIPE/141 failure.
All 63 sites were rewritten to pipe-free forms (53 herestrings, 10 via a new
`lines_matching_contain()` helper), the fix was proven across 40 runs of 5 consecutive 8-way
self-competition batches (0 failures, against a measured 1-of-8 pre-fix red control), the hazard
was documented in the core shell-testing standard, and the source store was redeployed.

## What Changed

- `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh` — all 53
  single-stage `echo "$VAR" | grep -qF "..."` sites rewritten to herestring form
  (`grep -qF "..." <<<"$VAR"`); all 10 two-stage `echo "$VAR" | grep -F "..." | grep -q "FAIL"`
  sites routed through a new pipe-free `lines_matching_contain()` helper added above `run_lint()`.
  0 pipe-into-grep sites remain; 73 cases preserved exactly.
- `agent-system/extensions/core/context/standards/shell-script-testing.md` — new section,
  `## pipefail and an early-exiting consumer: a load-dependent assertion miss`, inserted between
  the existing SHELLOPTS/errexit section and the Fixture convention section (1564 -> 1603 lines).
- `agent-system/extensions/core/index-entries.json` — regenerated `line_count` for the
  `standards/shell-script-testing.md` entry (1564 -> 1603), via the narrowed
  `generate-context-line-counts.sh --write --only` form.
- `specs/772_lint_agent_contracts_suite_parallel_flake/records/parallel-flake-measurements.md` —
  new; the pre-fix 8-way control (1 of 8 red), the SIGPIPE-signature confirmation (substring
  present via a pipe-free builtin check against the deterministic lint output), the post-fix
  40-of-40-green proof, the coverage check, and the post-deploy confirmation.
- Deployed `.claude/` tree redeployed twice (once after Phases 1-2, once more after a trailing
  comment-wording fix) so both edited files are byte-identical deployed-vs-source.

## Decisions

- Used the plan's pre-validated `sed` substitutions verbatim; both produced exactly the expected
  site counts (53, then 10) on the first application, with the two compound-condition sites
  (`[ "$frag_code" -eq 1 ] && ...`, `[ "$help_code" -eq 0 ] && ...`) and the
  `"$repaired_fixture"`-as-argument site preserved correctly.
- Confirmed the SIGPIPE signature empirically rather than by inference: dumped `$out` from an
  instrumented scratch-mirror copy of the suite (never touching the repository file) and showed
  the failing assertion's substring was present via a pipe-free `grep -cF`, proving the "not
  found" result was the race, not a genuine absence.
- Discharged Phase 3's deployed-vs-source drift gate via the dispatch's Batch Gate Deferral
  directive's scoped narrowing form (`verify-deploy.sh --only-gate 3,5 --skip-unchanged`) rather
  than an independent full sweep, since this dispatch runs under `/orchestrate`.
- Left a foreign, pre-existing, already-correct uncommitted fix to the `formats/plan-format.md`
  index entry in place (not reverted) since it shares one JSON file with this task's own entry
  and is a complete, correct edit, not partial/broken state; recorded via `issue-record.sh`.

## Plan Deviations

- **Task 3.3** altered: the new `lines_matching_contain()` helper's own explanatory comment
  originally contained the literal substring `| grep -q` as prose, making
  `grep -cE '\| *grep'` on the file report 1 instead of the plan's literal acceptance count of 0
  (not a functional pipe). Reworded the comment and re-deployed as a genuinely new final step.

## Verification

- Build: N/A (shell suite, no build step)
- Tests: Passed — 73/73 standalone; 40/40 across 5 consecutive 8-way self-competition batches;
  deployed suite 73/0 after redeploy
- Files verified: Yes — `bash -n` clean, `diff -q` deployed-vs-source clean on both edited files

## Impacts

- `test-lint-agent-contracts.sh` no longer flakes under parallel/batched `/orchestrate` load,
  removing the recurring diagnosis cost two prior tasks independently paid.
- `shell-script-testing.md` now documents the pipefail/early-exiting-consumer hazard, giving a
  durable reference for the 11 sibling suites recorded as a deliberate follow-up (not fixed here,
  since none was measured to actually flake).

## Follow-ups

- A future task should measure whether any of the 11 sibling suites sharing the idiom shape
  (`sapience/scripts/tests/test-sapience-{publish,project-bind,capture}.sh`;
  `lean/scripts/tests/test-lean-{plan-compliance-check,comparator-run,challenge-snapshot}.sh`;
  `core/scripts/tests/test-{validate-artifact,orchestrate-suggest-next-batch,
  lint-scoped-commit-boundary,git-commit-phase}.sh`; `test-lint-state-writer-boundary.sh`)
  actually flakes before applying the same remedy — recorded via `issue-record.sh`, class
  "deferred scope".
- `specs/769_gate20_eager_load_budget_over_baseline` (pre-existing, not_started, unrelated to
  this task) still needs its own fix; observed during this task's redeploy verification but not
  touched.
- `test-notification-matcher-parity.sh` fails on a missing `.claude/merge-sources/` directory
  that `deploy-headless.sh` does not deploy at all — a pre-existing, unrelated defect, observed
  during this task's verification and recorded via `issue-record.sh`, not fixed here.
- `test-gate-cache-equivalence.sh`'s slow-vs-hung distinction (flagged by the dispatch as a
  related but separate signal) was not investigated in this task, per the dispatch's explicit
  instruction not to fold it in.

## References

- Plan: specs/772_lint_agent_contracts_suite_parallel_flake/plans/01_fix-suite-parallel-flake.md
- Report: specs/772_lint_agent_contracts_suite_parallel_flake/reports/01_lint_agent_contracts_parallel_flake.md
- Measurements: specs/772_lint_agent_contracts_suite_parallel_flake/records/parallel-flake-measurements.md
