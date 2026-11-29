# Implementation Summary: Task #715

- **Task**: 715 - Add an abandon subcommand for a discarded slice series
- **Status**: [COMPLETED]
- **Started**: 2026-11-25T23:10:00Z
- **Completed**: 2026-11-26T00:35:00Z
- **Effort**: ~1.5 hours
- **Dependencies**: 711 (completed), 714 (completed)
- **Artifacts**: plans/01_abandon-subcommand.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`scripts/slice-series.sh` gained a fifth subcommand, `abandon <document-path>`, that deletes a
discarded series' document and every local ref it records while printing each removal. The
implementation added two new exit codes (32, 33), a two-pass validate-then-delete function, suite
coverage for every VERIFY BY behavior, a discoverability line in `commands/slice.md`, and a
factual correction to `orchestrator-runtime-files.md`. All four source-store files were redeployed
to `.claude/` and the deployed mirror was verified byte-identical.

## What Changed

- `agent-system/extensions/core/scripts/slice-series.sh` — added `ss_cmd_abandon()` (two explicit
  passes: a read-only refusal pass, then a delete pass, so a refusal never leaves an earlier
  slice's ref deleted out from under a request still open), the fifth `ss_main` case arm, exit
  codes 32 (`abandon_stdin_unsupported`) and 33 (`abandon_open_request`), and header/usage
  documentation updates (subcommand count four -> five, fifth bullet, `USAGE` line, `ss_usage()`
  text, both usage-error strings, and an extension to the "never writes outside that directory"
  sentence covering the new deletion).
- `agent-system/extensions/core/scripts/tests/test-slice-series.sh` — a new `abandon` section
  (placed after the `status` section) with seven fixture-driven cases: a built local-only series
  (every ref plus the document removed, each removal printed); a never-built series ("no local ref
  to remove" per slice); a `request_url` on the *second* slice (refuses, deletes nothing — proving
  the two-pass discipline rather than a lucky ordering); a remote ref seeded locally (refuses,
  deletes nothing); `abandon -` (refuses before loading); no document argument (usage error); and a
  missing document path (`document_unreadable`). The two refusal cases each carry a second
  assertion checking ref/document survival, not just the exit code.
- `agent-system/extensions/core/commands/slice.md` — one informational line in STEP 6, between the
  per-slice state lines and the `AskUserQuestion` list, naming the `abandon` invocation, what it
  removes, and its refusal condition. The `AskUserQuestion` list still has exactly its four
  original bullets.
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` — the
  series-document row's Reader column now lists `next`/`abandon` alongside the original three
  subcommands; its Cleanup column states `abandon`'s actual behavior instead of "never explicitly
  cleaned up by the script".
- A regenerated `.claude/` deploy tree (gitignored; not separately committed) carrying all four
  changes, confirmed byte-identical to the source store.

## Decisions

- Implemented `ss_cmd_abandon()` exactly per the research report's recommendation 4 and the plan's
  Phase 1 task — no deviation from the designed body.
- Ran the plan's own prescribed falsification experiment in Phase 2: temporarily combined the
  two-pass check-then-delete into a single per-slice loop, confirmed the `request_url`-on-second-
  slice case fails (the first slice's ref is deleted before the refusal on the second slice
  fires), then restored the file from a scratchpad backup and confirmed via `diff`/`git diff
  --stat` that the working tree matched the prior commit exactly before continuing — the
  experiment was never committed.
- Extended (rather than restructured) the header's "never writes outside that directory" sentence
  to also cover the one deletion `abandon` performs, per the plan's own judgment call.

## Plan Deviations

- None (implementation followed plan).

## Verification

- Build: N/A (bash scripts; `bash -n` clean on both edited scripts)
- Tests: `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-slice-series.sh`
  — 85 passed, 0 failed (pre-redeploy); `bash .claude/scripts/tests/test-slice-series.sh`
  (deployed, default resolution) — 85 passed, 0 failed
- Files verified: Yes — `diff` confirms the deployed `.claude/` mirror is byte-identical to the
  source store for all three deployed-and-tested files
- The static no-push/no-forge grep (`\bgit[[:space:]]+(push|checkout|switch|rebase)\b|...`)
  returns nothing against both the source-store and the deployed script
- `deploy-headless.sh` (`timeout 540`, bounded-wait idiom): `RESULT=landed_verify_clean`, 41
  checks, 0 failures, no NEW finding
- A hand-walked throwaway sandbox (outside the suite) confirmed all three VERIFY BY behaviors
  directly: a local-only abandon removes every ref plus the document, printing each removal, and
  leaves no in-flight `.json` document behind (a following `/slice`-style resolution would reach a
  fresh cut); a pushed remote ref refuses (33), names the slice and ref, deletes nothing; a
  recorded `request_url` refuses (33), names the slice, deletes nothing
- Scoped `bash .claude/scripts/verify-touched.sh` over all four changed source-store paths: 98
  passed, 0 failed, 0 NEW
- `bash .claude/scripts/check-task-references.sh` exits 0
- The complete gate set is deferred to the orchestration close per
  `context/contracts/batch-gate-stage.md` (this dispatch's own Batch Gate Deferral directive) and
  was not independently run in this dispatch

## Impacts

- An operator (or `/slice`) can now discard a wrong cut cleanly: `abandon <document-path>` removes
  the series document and its local refs with a full accounting, closing the gap where a stale
  document would otherwise be "exactly one in-flight series" that silently captures the next
  `/slice` invocation.
- `scripts/slice-series.sh` remains purely local: no push, checkout, merge, fetch, or forge call
  was added; an open request is named and refused, never closed by this script.
- `orchestrator-runtime-files.md`'s series-document row no longer asserts a false "never
  explicitly cleaned up" claim.

## Follow-ups

- Orphaned `specs/.orchestration/slices/<series_id>/` per-slice body-file directories survive an
  `abandon` by design (accepted residual per the plan's own non-goals; noted in the suite's own
  section comment so a future reader does not mistake it for an oversight).
- No lint cross-checks the script's header exit-code table against its `ss_refuse` call sites;
  the drift risk is real and recorded as a residual, not closed here (per the plan's Non-Goals).
- A transient, load-sensitive failure in `test-lint-state-writer-boundary.sh` was observed once
  during a narrower `verify-touched.sh` run (Phase 3) and did not reproduce in the broader Phase 4
  run; `git log`/`git diff` confirm zero overlap with this record's edits in either case
  (recorded via `issue-record.sh`, class `verification-collision`, severity `minor`) — no action
  needed from this record.

## References

- Plan: `specs/715_slice_series_abandon_subcommand/plans/01_abandon-subcommand.md`
- Research report: `specs/715_slice_series_abandon_subcommand/reports/01_abandon-subcommand-design.md`
- Phase handoffs: `specs/715_slice_series_abandon_subcommand/handoffs/`
