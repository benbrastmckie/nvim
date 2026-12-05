# Implementation Summary: Task #399

- **Task**: 399 - Record three measured lean4 gotchas: IO-forced timing harnesses, docstring/set_option order, and shadowed decide
- **Status**: [COMPLETED]
- **Started**: 2026-12-01T00:00:00Z
- **Completed**: 2026-12-01T00:40:00Z
- **Effort**: 0.75 hours
- **Dependencies**: 398
- **Artifacts**: plans/01_profile-proof-pointer-index-sync.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

By the time this task reached implementation, all three measured Lean 4 gotchas it was opened to
record were already correctly landed and indexed in the lean extension's source store, from an
earlier unrelated commit. The implementation plan's own premise re-validation caught this and
narrowed the remaining work to the one genuinely open item: a short, conservatively worded
pointer in `patterns/measurement-harness-strictness.md` steering a future agent toward the
lean-lsp MCP server's `lean_profile_proof` for per-theorem tactic profiling in preference to a
hand-rolled IO timing harness, plus the coupled `index-entries.json` `line_count` the edit moved.
Both phases of that plan executed as written.

## What Changed

- `agent-system/extensions/lean/context/project/lean4/patterns/measurement-harness-strictness.md` — appended a `## See Also` section pointing to `lean_profile_proof` as the preferred tool for per-theorem tactic profiling or proof-cost questions, in preference to a hand-rolled IO timing harness (50 -> 57 lines).
- `agent-system/extensions/lean/index-entries.json` — updated the `line_count` field of this file's own entry from 50 to 57 (no other field or entry changed).
- Deployed `.claude/**` tree — regenerated via `deploy-headless.sh`; the deployed copy of `measurement-harness-strictness.md` confirmed byte-identical to its source-store counterpart.

## Decisions

- The rejected siting options for the three gotchas (a combined gotchas file; folding the
  measurement gotcha into `operations/long-builds.md`) are recorded in the plan's `## Decisions`
  section, in `specs/**`, rather than in the deployed context files — writing rejected
  alternatives into a deliverable would violate `rules/no-record-versioning-in-deliverables.md`.
- The `lean_profile_proof` pointer's wording stays conservative: no claim about the tool's output
  shape, flags, or units; no mention of `mcp-tools-guide.md`'s staleness inside the deliverable
  itself (that staleness is recorded as a follow-up below instead).
- Both halves of the `mcp-tools-guide.md` disposition were done (the pointer here, and the
  follow-up record below), not either/or, per the plan's Decisions section.

## Plan Deviations

- None (implementation followed plan).

## Verification

- Build: N/A
- Tests: Passed — `bash .claude/scripts/check-extension-docs.sh lean` reports `lean PASS` both
  before and after the edit and after the redeploy. The scoped touched-path check
  (`verify-touched.sh --task-dir ... <the two edited paths>`) ran clean on its first invocation
  (102 passed, 0 failed, 1 owed/no-suite-by-class recorded to this task's
  `records/full-sweep-owed.jsonl`); two later re-runs under the same scope surfaced intermittent,
  load-induced flakes in two unrelated core-extension test suites
  (`test-lint-agent-contracts.sh`, `test-lint-state-writer-boundary.sh`) that both pass cleanly
  standalone and have no dependency on the lean extension — recorded as non-blocking issues (see
  Follow-ups). The six suites that actually read `index-entries.json`
  (`test-context-reachability.sh`, `test-deploy-orphans.sh`, `test-index-entries-schema.sh`,
  `test-install-uninstall-extension.sh`, `test-manifest-scripts-sync.sh`,
  `test-roadmap-command-registration.sh`) were additionally run standalone and all pass. The
  complete gate set is deferred to the once-per-batch close per this dispatch's Batch Gate
  Deferral directive, not independently run here.
- Files verified: Yes — `wc -l` matches the recorded `line_count`; `index-entries.json` parses
  and its diff is confined to the single edited field; the markdown diff is confined to the
  appended `## See Also` section; the deployed and source-store copies agree.

## Impacts

- A future agent facing a Lean 4 proof-cost or per-theorem-timing question now has a pointer
  toward `lean_profile_proof` directly inside the file that documents the hand-rolled-harness
  pitfall, reducing the chance of re-paying the IO-forcing mistake the original gotcha recorded.
- No change to enforcement, scripts, hooks, or linters; no change to `long-builds.md` or to any
  heartbeat/recursion-depth policy.

## Follow-ups

- Reconcile `agent-system/extensions/lean/context/project/lean4/tools/mcp-tools-guide.md` against
  the live lean-lsp MCP tool roster declared in the extension's `settings-fragment.json`.
  Concrete findings already in hand, for whoever takes this up: roughly half the live roster has
  no documented entry in the guide, `lean_profile_proof` and `lean_run_code` among them; two of
  the undocumented names are separately listed as blocked in `blocked-mcp-tools.md`, so the
  undocumented-and-usable count is smaller than the raw list; and `lean_minimal_hypotheses` is
  documented in the guide today but absent from the live roster — a discrepancy this follow-up
  should resolve rather than leave unmentioned. Suggested shape: `task_type: meta`, edit target
  `agent-system/extensions/lean/context/project/lean4/tools/mcp-tools-guide.md`.
- Two core-extension test suites (`test-lint-agent-contracts.sh`,
  `test-lint-state-writer-boundary.sh`) showed intermittent failures when run inside a batched
  `run-all.sh` sweep under this cycle's concurrent-dispatch load, while passing cleanly when run
  standalone immediately after. Recorded as issue-log entries at implementation time; no fix
  attempted here since both suites and their subject matter are outside this task's file scope.

## References

- Plan: `specs/399_lean4_context_three_measured_gotchas/plans/01_profile-proof-pointer-index-sync.md`
- Research report: `specs/399_lean4_context_three_measured_gotchas/reports/01_three-measured-gotchas-status.md`
