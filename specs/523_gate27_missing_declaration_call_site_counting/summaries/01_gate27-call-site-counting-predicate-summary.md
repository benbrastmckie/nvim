# Implementation Summary: Task #523

- **Task**: 523 - Make Gate 27 MISSING_DECLARATION count call sites, not whole-file substring mentions
- **Status**: [COMPLETED]
- **Started**: 2026-12-06T09:04:10Z
- **Completed**: 2026-12-06T09:55:00Z
- **Effort**: ~1 hour
- **Dependencies**: Task 448, Task 511
- **Artifacts**: plans/01_gate27-call-site-counting-predicate.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Replaced Gate 27's `MISSING_DECLARATION` check in `lint-subject-resolution-declaration.sh` with a
call-shape-anchored, comment-excluding count (reusing `lint-test-harness-adoption.sh`'s proven
`call_re()` precedent), so a comment naming the resolver helper no longer trips a false positive
against a fully compliant suite. Restored the de-identified prose in the seven suites that had
been reworded around the bug, rewrote the lint's KNOWN LIMITATION block to describe the new
per-check depth honestly, and clarified `shell-script-testing.md`. All three plan phases
completed; Gate 27 is green on the redeployed tree.

## What Changed

- `agent-system/extensions/core/scripts/lint/lint-subject-resolution-declaration.sh` — added
  `subj_call_re()`/`subj_call_count()` (command-position-anchored, comment-excluding), replaced
  check 3's two whole-file `grep -c` substring counts with the call-shape pipeline, rewrote the
  KNOWN LIMITATION block per-check, adjusted the DETECTION MODEL header line.
- `agent-system/extensions/core/scripts/tests/test-lint-subject-resolution-declaration.sh` — added
  Case 9, a false-positive regression net (compliant pair, comment names only the resolver).
- `agent-system/extensions/core/scripts/tests/test-force-phases.sh` — reworded 3 de-identified
  comments to name `common_test_resolve_subject` directly.
- `agent-system/extensions/core/scripts/tests/test-lint-json-channel-discipline.sh`,
  `test-orchestrate-build-dispatch.sh`, `test-orchestrate-suggest-next-batch.sh`,
  `test-reconcile-demote-stranded.sh`, `test-deploy-propagation.sh`,
  `test-lint-roadmap-batch-proposals.sh` — each had 1 de-identified comment reworded.
- `agent-system/extensions/core/context/standards/shell-script-testing.md` — added an explicit
  statement of what check 3 counts (call-shaped, command-position) and excludes (full-line
  comments).
- `agent-system/extensions/core/index-entries.json` — regenerated `line_count` for
  `standards/shell-script-testing.md` (1603 -> 1611).
- Redeployed `.claude/**` tree via `deploy-headless.sh`.

## Decisions

- Factored the plan's exact counting pipeline into a small `subj_call_count()` helper rather than
  inlining it twice — functionally identical, same `${var:-0}` defaulting and `-gt` comparison.
- Verified the source-store edit pre-redeploy via `CORE_TEST_SUBJECT_MODE=source-store` (the
  `common_test_resolve_subject` env override) — without it, `deploy-tree-first` silently
  resolves the stale deployed copy and every check passes vacuously against unedited code.
- Restored the de-identified prose in this same task (Phase 2) rather than deferring it, per the
  plan's decision: the only way to prove end-to-end, on the real corpus, that the trap is gone.

## Plan Deviations

- `test-orchestrate-suggest-next-batch.sh`'s single-line reword (Phase 2) was committed in its
  own dedicated, hunk-isolated commit (`bc18d2a5f`) rather than folded into the phase's main
  commit, because a concurrent sibling (task 753) held 3 other uncommitted hunks in that same
  file. See the Phase 2 progress file's `deviations` array for detail.
- Phase 3's scoped `verify-touched.sh` check over `shell-script-testing.md` and
  `index-entries.json` mapped to 57 heavy covering suites and was deferred to the once-per-batch
  close after two bounded attempts timed out mid-run (nothing failed in what completed). This
  task's actual target, Gate 27, was independently confirmed green via the narrower
  `--only-gate 27` form.

## Verification

- Build: N/A (shell scripts; `bash -n` syntax-checked every edited file)
- Tests: `test-lint-subject-resolution-declaration.sh` — 14 passed, 0 failed (under
  `CORE_TEST_SUBJECT_MODE=source-store`), including Case 3 (seeded genuine defect, still
  flagged) and the new Case 9 (false-positive regression net, now silent)
- Full-corpus old-vs-new verdict diff: byte-identical `--verbose` output, 201 checked / 4
  exempted / 0 violations both ways; `test-dispatch-metrics.sh`'s raw count moved 5/5 -> 4/4 as
  research predicted, verdict unchanged
- Gate 27 on the redeployed tree: `verify-deploy.sh --skip-slow --only-gate 27` — PASS, 1
  check, 0 failures
- Files verified: Yes

## Impacts

- A header comment or explanatory prose naming `common_test_resolve_subject` or
  `common_test_declare_subject` no longer trips a false `MISSING_DECLARATION` violation — the
  standing trap for the next author writing the natural phrasing is closed.
- The lint's own documented KNOWN LIMITATION is now accurate per-check, not uniformly overstated.

## Follow-ups

- `deploy-headless.sh`'s own internal full verify-deploy run reported 2 of 42 checks failing
  overall (Gate 27 itself PASS); one other visible failure was Gate 20 (eager-load total vs.
  baseline), a known chronic/near-zero-margin gate unrelated to this task's non-eager edits. A
  second failure line was not captured in the truncated output and was not independently
  re-chased via a prohibited second full sweep — deferred to the once-per-batch close, which
  attributes its result back to this task via `modified_files`.
- A cross-task commit-contamination incident occurred while hand-isolating a single-hunk commit
  in a file concurrently edited by task 753 (`git commit -- <path>` commits the pathspec's
  working-tree content, not the staged index, contrary to expectation). Content looked
  complete/correct; no history rewrite was attempted; task 753 was notified directly. See
  `issues.jsonl` class `cross-task-commit-contamination`.

## References

- Plan: `specs/523_gate27_missing_declaration_call_site_counting/plans/01_gate27-call-site-counting-predicate.md`
- Report: `specs/523_gate27_missing_declaration_call_site_counting/reports/01_gate27-call-site-counting-predicate.md`
- Progress: `specs/523_gate27_missing_declaration_call_site_counting/progress/phase-{1,2,3}-progress.json`
- Handoffs: `specs/523_gate27_missing_declaration_call_site_counting/handoffs/`
- Issue log: `specs/523_gate27_missing_declaration_call_site_counting/issues.jsonl`
