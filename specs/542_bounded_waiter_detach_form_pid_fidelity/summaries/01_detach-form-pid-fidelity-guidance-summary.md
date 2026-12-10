# Implementation Summary: Task #542

- **Task**: 542 - Record the launch-side PID-fidelity condition on the bounded-waiter detach form
- **Status**: [COMPLETED]
- **Started**: 2026-12-10T20:23:21Z
- **Completed**: 2026-12-10T21:10:00Z
- **Effort**: ~1 hour
- **Dependencies**: 439 (completed), 538 (implemented)
- **Artifacts**: plans/01_detach-form-pid-fidelity-guidance.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Added two additive guidance passages to the core extension's `bounded-build-waiter.md`: a
positive launch-side PID-fidelity condition reachable from Rule 2 (the detach form must be one
whose `$!` is the writer itself, naming `setsid`'s fork-based breakage and `nohup`'s exec-based
safety), and a PID-file persistence mechanism for the already-prescribed multi-call wait sequence.
Both land in the source store only, with the derived `line_count` reconciled and a clean
redeploy.

## What Changed

- `agent-system/extensions/core/context/patterns/bounded-build-waiter.md` — added a continuation
  paragraph under Rule 2 stating the launch-side condition (the detach form's `$!` must name the
  writer itself; `setsid` forks and breaks it, `nohup` execs and is safe; failure signature is a
  silent early resolve against a still-running writer), and a paragraph in
  `### Sizing a Wait Near the Per-Call Ceiling` stating the PID-file persistence step for the
  multi-call sequence (stdout to a log, `$!` written to a PID file in the launching command,
  re-read from that file before each following call's `kill -0` loop), citing
  `skills/skill-orchestrate/SKILL.md` Move 1 as the in-tree precedent. 25 lines added; file grew
  from 516 to 541 lines.
- `agent-system/extensions/core/index-entries.json` — `line_count` for `patterns/bounded-build-waiter.md`
  regenerated from 516 to 541 via `generate-context-line-counts.sh --write --only`; `summary`
  field reviewed against the landed content and left unchanged (still accurate).
- Deployed `.claude/**` mirror regenerated via `deploy-headless.sh`.

## Decisions

- Both passages state the condition as a positive property with a test, not a list of banned
  wrapper names, per the dispatch's explicit instruction — this keeps the two `nohup`-bearing
  passages elsewhere in the file (the quoted incident command and the generic gate-script
  example) consistent rather than contradicted.
- `generate-context-line-counts.sh` was run via the already-deployed `.claude/scripts/` copy
  rather than the source-store copy, since the source-store copy refuses to run outside a
  deployed tree; this reads/regenerates a derived index value and is not itself a source-store
  edit, so it does not conflict with the deploy-ordering constraint.
- No edit to `## Canonical Agent-Contract Bullet (Generated-Copy Source)`, no edit to
  `external-process-wait.md` (including its optional pointer sentence), and no gates-specific
  carve-out or fixed-threshold language — all explicit non-goals, confirmed untouched by diff.

## Plan Deviations

- None (implementation followed plan).

## Verification

- Build: N/A
- Tests: Phase 1's named 15-suite subset (source-store mode): 15 passed, 0 failed. Phase 2's
  `lint-agent-contracts.sh`: 541 passed, 0 failed (Check H section all PASS). Phase 2's scoped
  `verify-touched.sh` (deployed mirror, post-redeploy, over both touched source-store paths): 15
  suites selected, all passed, 0 owed.
- Files verified: Yes — `jq empty` on `index-entries.json` succeeds; `line_count` (541) matches
  `wc -l`; `git diff HEAD~1 HEAD` for the edited file shows exactly the two intended hunks.
- `deploy-headless.sh`: `RESULT=landed_verify_clean`.

## Impacts

- A caller detaching a local writer behind a forking wrapper (e.g. `setsid`) now has an explicit,
  positive rule to check against, reachable directly from Rule 2 rather than left implicit.
- A caller using the multi-call wait sequence across a Bash-call boundary now has the missing
  mechanical step (PID-file persistence) stated where the sequence itself is prescribed, with an
  in-tree precedent to copy.
- No behavioral change to any script; this is a documentation-only addition to a reference file
  already linked from `external-process-wait.md` and the generated-copy contract bullet.

## Follow-ups

- A mechanical hook backstop for the forking-wrapper shape (a `validate-bounded-waiter.sh` leg
  analogous to its existing name-matching leg) is judged NOT worth proposing right now: the shape
  has no name-matching leg to key off, and no safe discriminating conjunction was found — a bare
  `setsid` is legitimate in other contexts, so a one-leg match on it alone would be exactly the
  false-positive machine that hook's own header already forbids for this family. If a future
  change finds a safe three-leg (or stronger) conjunction specific to the forking-wrapper shape,
  it would close the one class of detach-fidelity failure this guidance can currently only
  document, not catch.
- The hook false-positive class named in this record's provenance (writing documentation about
  the banned name-matching shape can itself assemble all three legs of
  `validate-bounded-waiter.sh`'s conjunction inside a Bash heredoc) did not recur while authoring
  these two passages — both landed via the Edit tool with no block — but remains a live risk for
  a future editor of this same file's prose, reported to the dispatching lead separately rather
  than addressed here.

## References

- Plan: specs/542_bounded_waiter_detach_form_pid_fidelity/plans/01_detach-form-pid-fidelity-guidance.md
- Report: specs/542_bounded_waiter_detach_form_pid_fidelity/reports/01_detach-form-pid-fidelity-guidance.md
- Edited file: agent-system/extensions/core/context/patterns/bounded-build-waiter.md
