# Implementation Summary: Task #854

- **Task**: 854 - Stop verify-touched.sh passing silently when it selects no suites
- **Status**: [COMPLETED]
- **Started**: 2026-12-15T09:56:32Z
- **Completed**: 2026-12-15T10:41:24Z
- **Effort**: ~45 minutes
- **Dependencies**: None (task 848 depends on this task, not the reverse)
- **Artifacts**: plans/01_zero-suite-gate-map-wiring.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`verify-touched.sh` no longer treats a selection with zero real covering suites as an
indistinguishable pass. Two complementary mechanisms landed: a declaring repository's own
`verification_scope.project_gates` entries are now read and invoked directly by
`verify-touched.sh` itself (ahead of its OWED-NOT-PAID fallback), and a run that still resolves
zero real coverage with at least one owed path refuses loudly with a non-zero exit and a
`FINDING`-prefixed verdict. The two documentation surfaces that described the old, silent
behavior were corrected to match, and the source-store edits were redeployed with no residual
drift against this task's own touched paths.

## What Changed

- `agent-system/extensions/core/scripts/verify-touched.sh` — added `project_gates` resolution,
  a classification-and-invocation stage ahead of OWED (one invocation per matched gate, honoring
  `accepts_paths`), a `PROJECT-GATE` resolution-summary section, a zero-coverage refusal predicate
  (exit 3, `FINDING`-prefixed verdict, gated on `overall_rc` already being 0 so a genuine failure
  is never relabeled), and header narrative covering both.
- `agent-system/extensions/core/scripts/lib/verification-scope-lib.sh` — corrected the
  `Consumers:` header line to name `verify-touched.sh` as a reader of function (f)
  (`verification_scope_project_gates`).
- `agent-system/extensions/core/scripts/tests/test-verify-touched.sh` — four new project-gates
  fixture cases (M–P: matched-gate classification, `accepts_paths` true/false, a non-covering
  declared gate leaving OWED intact, a failing gate flipping `overall_rc`); Case G's exit-code
  assertion updated for the new refusal; a new mixed-run contrast case (Q) confirming the refusal
  is narrow; Case L extended to assert the three verdict strings are pairwise byte-distinct.
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` — the
  `project_gates` field bullet now names both direct consumers (`verify-touched.sh` and the
  composed directive) and states the refusal condition; the Decisions Settled `project_gates`
  bullet corrected to drop its now-false "no loud-failure exception" claim; two new fail-open
  table rows (matched-gate coverage, zero-coverage refusal); a new "Two entry points, diverging
  unmapped-path behavior" paragraph distinguishing `verify-touched.sh` from
  `verify-deploy.sh --gate8-touched`.
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` — the
  `NO APPLICABLE NARROWING FORM` clause's composed prose now states the refusal condition instead
  of asserting the OWED-NOT-PAID classification alone "already covers this case".
- `agent-system/extensions/core/index-entries.json` — `line_count` for
  `standards/repo-level-declarations.md` measured and updated to 934 at HEAD; `summary` field
  extended to name the new direct-consumer split and the two-entry-point content.
- A regenerated `.claude/**` deploy tree (gitignored, not itself a git change) carrying all four
  edited source-store files byte-identical to their source-store originals.

## Decisions

- The project-gates classification-and-invocation stage lives inside `verify-touched.sh` itself,
  not `suite-resolver-lib.sh`, because the latter's published output shape (`SELECT` /
  `UNRESOLVED` only) is asserted by its own conformance check, and invoking a command does not
  belong in a pure-resolution library.
- The zero-coverage refusal flips `overall_rc` to a dedicated, non-colliding exit code (3,
  distinct from the preflight's 2 and a genuine failure's 1), based on a caller enumeration
  confirming `verify-touched.sh` has zero mechanical executing callers outside its own fixture
  suite.
- The refusal predicate is additionally gated on `overall_rc` already being 0, so a genuine
  suite or project-gate failure is reported by the existing failure verdict rather than
  relabeled as the zero-coverage refusal.

## Plan Deviations

- Case O (this task's own Phase 1 fixture addition, reusing Case G's unmapped path) needed its
  exit-code/verdict expectation updated in Phase 2 for the same reason as Case G itself, since
  both exercise the same now-refused zero-coverage condition.
- `index-entries.json`'s `line_count` for `repo-level-declarations.md` was measured and updated
  directly in Phase 3 (934) rather than deferred entirely to Phase 4's auto-repair, since the
  edit was trivial and the plan's own Scope Hypothesis permitted either timing.

## Verification

- Build: N/A (shell scripts; `bash -n` and `shellcheck -S warning` clean on every edited script)
- Tests: Passed — `test-verify-touched.sh` (35/35 cases, including the four new project-gates
  cases, the updated Case G, the new mixed-run Case Q, and the extended Case L), plus every suite
  named across Phases 1–3's narrowing selector output (24 distinct suites total, 0 failures)
- Files verified: Yes — all four edited source-store files confirmed byte-identical in the
  redeployed `.claude/**` tree; this task's own scoped `verify-touched.sh` invocation over its 6
  touched paths passed cleanly against the deployed tree (24 suites selected, 0 owed, exit 0)

## Impacts

- A repository declaring `verification_scope.project_gates` now gets real mechanical coverage
  from a plain `verify-touched.sh` invocation, not only when a dispatch reads the composed
  `## Batch Gate Deferral` directive's prose by hand.
- A repository whose touched-path set resolves to zero real coverage (no suite, no
  `NO-SUITE-BY-CLASS` lint, no project gate) now gets an unmistakable, non-zero `FINDING` refusal
  instead of a silent pass.
- A repository declaring nothing, on any path that resolves to a real suite, is unaffected
  (confirmed: Case D's narrowed-subset behavior is byte-for-byte unchanged).

## Follow-ups

- `orchestrate-batch-gate.sh`'s owed-ledger discharge condition (discharging on any clean
  full-scope close rather than on genuine re-verification of the owed path) was deliberately left
  as a follow-up by the plan's own research, not folded into this task.
- `verify-deploy.sh --gate8-touched`'s own sentinel-to-full-sweep collapse on an unmapped path is
  a different entry point, left to the separate task already tracking it.
- The redeploy's `verify-deploy.sh` fast-gate battery showed 1/43 checks failing (eager-load
  baseline exceeded) at the time of this task's own redeploy, attributable to a concurrently
  dispatched sibling task's own in-progress, not-yet-redeployed command registration — not a
  regression from this task's own edits. Deferred to the once-per-batch close per the dispatch's
  own Batch Gate Deferral directive.

## References

- `specs/854_verify_touched_zero_suite_gate_map/reports/01_zero_suite_gate_map_research.md`
- `specs/854_verify_touched_zero_suite_gate_map/plans/01_zero-suite-gate-map-wiring.md`
