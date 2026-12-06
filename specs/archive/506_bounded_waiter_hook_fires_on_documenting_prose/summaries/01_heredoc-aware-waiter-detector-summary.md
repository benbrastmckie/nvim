# Implementation Summary: Task #506

- **Task**: 506 - Stop the bounded-waiter hook refusing a write whose prose documents the anti-pattern the hook enforces
- **Status**: [COMPLETED]
- **Started**: 2026-12-05T22:02:44Z
- **Completed**: 2026-12-05T23:10:00Z
- **Effort**: ~1 hour
- **Dependencies**: None
- **Artifacts**: plans/01_heredoc-aware-waiter-detector.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md, source-store-deploy-boundary.md, no-task-references-in-deliverables.md, no-record-versioning-in-deliverables.md, shell-script-testing.md

## Overview

`validate-bounded-waiter.sh`'s three-leg conjunction (loop + `sleep` + process-name match) now
runs against text with any single, well-formed heredoc's BODY lines blanked, rather than against
the raw command string. A heredoc writing documentation about the forbidden waiter shape is now
ALLOWED; a live self-match waiter — even one sharing a command with a benign heredoc — stays
BLOCKED. The hook also emits a one-time stderr hint, scoped to its own ambiguous-bail path,
redirecting an author to Write/Edit for documentation content. The fix is live in the deployed
`.claude/` tree.

## What Changed

- `agent-system/extensions/core/hooks/validate-bounded-waiter.sh` — added a self-contained
  `strip_heredoc_body()` awk function (single pass, buffers both an original and a filtered
  line array, decides at `END` which to emit based on a final `ambiguous` flag), a guarded
  invocation producing `TESTED_COMMAND` fed to the unchanged three leg regexes, a sentinel
  (`AMBIGUOUS:0`/`AMBIGUOUS:1`) first line surfacing the stripper's ambiguous state as
  `HEREDOC_AMBIGUOUS`, a conditional 3-line Write/Edit stderr hint on the blocking branch when
  `HEREDOC_AMBIGUOUS=1`, and a new "Heredoc-body stripping: Option 1 adopted" header
  decision-record section.
- `agent-system/extensions/core/scripts/tests/test-validate-bounded-waiter.sh` — added 10 new
  assertions: 8 heredoc-awareness fixtures (a, a2, c, e1-e5) plus 2 hint-presence/-absence
  assertions, for 33 total (23 pre-existing + 10 new).
- Regenerated (gitignored, not committed): the deployed `.claude/` tree, via
  `deploy-headless.sh`.

## Decisions

- Adopted the research report's Option 1 (heredoc-aware body stripping before the unchanged
  conjunction), with Option 2 (command-position narrowing) rejected because a quoted shell
  example genuinely sits in command position inside a heredoc body, and Option 3
  (Write/Edit-only authorship as the primary fix) rejected as the primary mechanism but retained
  as a bail-path stderr hint.
- The stripper recognizes exactly one shape with confidence: a single `<<`/`<<-` opener, an
  optional leading quote/backslash, an identifier-charset delimiter (`[A-Za-z_][A-Za-z0-9_]*`),
  closed by an exact (or whitespace-stripped, for `<<-`) terminator. A second opener, a
  non-identifier delimiter, or an unterminated heredoc at end of input all set `ambiguous=1`,
  which falls back to testing the plain, unstripped command — the pre-stripping verdict, never a
  blanket allow.
- Quote characters (`'`, `"`, `\`) inside the awk program are generated via `sprintf("%c", N)`
  rather than injected from bash via `-v`, avoiding any shell/awk quote-nesting hazard.
- The ambiguous signal is surfaced to the bash caller via a literal `AMBIGUOUS:0`/`AMBIGUOUS:1`
  sentinel first line that a `case` statement splits off, rather than a second awk pass; an
  unrecognized or missing sentinel defaults to "not ambiguous" and the unstripped command.
- Fixtures use `<<'EOF'` (no space before the quote), matching the stripper's literal grammar.

## Plan Deviations

- **Task 3.6** (run the complete gate set via `bash .claude/scripts/verify-deploy.sh`) altered:
  this dispatch's own Batch Gate Deferral directive named Phase 3 (declares
  `**Verification Tier**: full`) and required discharging it against the scoped
  `verify-touched.sh --task-dir ... <the two touched files>` narrowing instead of an independent
  full sweep in this dispatch. Selected suites `test-lint-hook-registration-paths.sh` and
  `test-validate-bounded-waiter.sh` both ran green, 0 owed. The complete gate set runs once for
  the whole `/orchestrate` batch at the orchestrator's own close.

## Verification

- Build: N/A
- Tests: Passed — `run-all.sh --only test-validate-bounded-waiter.sh` reports 31 passed against
  the source store (after Phase 1), 33 passed after Phase 2's two hint assertions, and the
  deployed-mode run against `.claude/hooks/` also reports 33 passed.
- Files verified: Yes — both source-store files diff-confirmed to carry the three leg regexes
  byte-identical to their pre-change form; the hook still exits via `exit 2` + stderr with no
  `permissionDecision` key; the deployed `settings.json` registers the hook bare; both
  `check-task-references.sh` and `check-record-versioning.sh` report 0 findings on both files.

## Impacts

- A future author documenting the bounded-waiter anti-pattern (extending or restating the rule
  itself, in a plan, report, or standards document) can now author that content via a Bash
  heredoc without the hook refusing the write, closing the self-reinforcing obstruction recorded
  in the originating issue.
- A refusal that IS a genuine ambiguous-heredoc bail-path case now carries a one-line redirect to
  Write/Edit, so the next author does not need to debug the refusal from scratch.

## Follow-ups

- None. The advisory "name this hazard class generally in a pattern note" recommendation from
  the research report was explicitly out of scope for this task.

## References

- Research report: `specs/506_bounded_waiter_hook_fires_on_documenting_prose/reports/01_heredoc-aware-hook-detector.md`
- Plan: `specs/506_bounded_waiter_hook_fires_on_documenting_prose/plans/01_heredoc-aware-waiter-detector.md`
- Handoffs: `specs/506_bounded_waiter_hook_fires_on_documenting_prose/handoffs/phase-1-handoff-20261205T223000Z.md`,
  `specs/506_bounded_waiter_hook_fires_on_documenting_prose/handoffs/phase-2-handoff-20261205T225000Z.md`
