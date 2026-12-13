# Implementation Summary: Task #750

- **Task**: 750 - Slice recut with open pull request
- **Status**: [COMPLETED]
- **Started**: 2026-12-09T11:40:23Z
- **Completed**: 2026-12-09T14:50:00Z
- **Effort**: ~3 hours
- **Dependencies**: territory-serialization edge onto the sibling record sharing
  `commands/slice.md` and `scripts/tests/test-slice-series.sh` (batch candidate, not a logical
  prerequisite)
- **Artifacts**: plans/01_recut-open-pr-disposition.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Implemented the open-pull-request disposition for `/slice` re-cutting: a `pushed`/`open` slice's
declared `paths` are now immutable (Decision D9), the resulting dead end is named directly in
STEP 5's existing refusal, `abandon` gained read-only forge reconciliation so it notices once an
operator closes a blocking request by hand, and the already-correct merged-prefix exclusion
(dropping a fully-merged slice from a fresh re-cut) is now pinned by a regression test. All work
landed in the git extension's source store and was redeployed.

## What Changed

- `agent-system/extensions/git/scripts/slice-series.sh` — added `ss_check_locked_slice_paths`
  (new exit code `29`, reason `locked_slice_paths`), called from both `ss_cmd_check` and
  `ss_cmd_build` immediately after `ss_check_assignment_and_globs`: refuses a candidate that
  redeclares a different `paths` set for a `pushed`/`open`/`merged` slice it still declares, or
  that drops a `pushed`/`open` slice's id entirely. Dropping a `merged` slice's id is exempt
  (see Decisions below). Added `ss_forge_request_reconciled`, consulted only from
  `ss_cmd_abandon`'s pass-1 `request_url` refusal branch: queries `gh pr view`/`glab mr view`
  read-only and clears the refusal on an unambiguous `CLOSED`/`MERGED` result, failing closed
  (today's verbatim exit-33 message) on everything else. The remote-ref-only refusal (no
  `request_url`) now names `git fetch --prune <remote>` as the operator's remedy. Updated the
  file's header invariant and `EXIT CODES` table accordingly.
- `agent-system/extensions/git/commands/slice.md` — STEP 5 item 1's D8 refusal now names each
  blocking (`pushed`/`open`) slice's `id`, `state`, and `request_url`, states that `abandon`
  refuses while any request is open, and names the escape. Added a "re-derive, never rebase"
  subsection documenting D9's paths-immutability rule, the `merged`-drop exemption, and
  `abandon`'s read-only forge reconciliation. Corrected a now-stale claim in "Agent Restrictions"
  that the script contains no forge invocation at all.
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` — added 11 new cases: the D9
  lock (drop/change refusal, an identical-candidate pass, a no-durable-document pass), the
  unchanged base-move `rebuild_due=yes` precedent for an open slice, the recut-shaped
  merged-prefix regression, `abandon`'s fail-closed case (no forge tool reachable), and two
  static assertions tying the `slice.md` prose to this behavior. Also widened the file's two
  pre-existing static NEVER-CALLS assertions (and the script's own header claim) to permit the
  two new read-only `gh pr view`/`glab mr view` calls while still catching every forge-write
  verb — a necessary scope addition the new calls themselves required.
- Redeployed the `.claude/` tree via `deploy-headless.sh` (whole-tree regeneration).

## Decisions

- **D9 (new)**: a slice's declared `paths` become immutable once it first reaches `pushed`,
  while it remains declared; a still-`proposed` slice may be freely redivided.
- **Merged-drop exemption** (refinement discovered during this task's own Phase 4 regression
  testing, not in the original plan text): dropping a `merged` slice's id from a fresh candidate
  is exempt from the "ceases to exist" refusal. The plan's research had asserted this case was
  "already satisfied by two shipped mechanisms, needs a regression test, not new code" — writing
  that regression test revealed the as-shipped lock check would have refused it, breaking
  ordinary series continuation after every merge. Fixed in place; the paths-changed refusal is
  unaffected and still covers all three locked states.
- **Reconciliation: read-only forge query, fail-closed**, consulted only in the branch where
  `abandon` would otherwise refuse — matching the plan's chosen option (a).

## Plan Deviations

- **Mid-implementation correctness fix** (Phase 4, retroactively annotated on Phase 2's
  checklist too): `ss_check_locked_slice_paths`'s drop-refusal was narrowed to exclude `merged`
  slices, for the reason given under Decisions above. Filed via `issue-record.sh` under class
  "research finding invalidated".
- No other deviations; every other task item was implemented as planned.

## Verification

- Build: N/A (no compiled build step)
- Tests: `test-slice-series.sh` — 129 passed, 0 failed (full suite, post-redeploy); every
  phase's own scoped `verify-touched.sh` selection passed at the time of that phase's commit.
- Files verified: Yes — all three source-store files land cleanly in the deployed tree; the
  deploy-freshness warning for `core` cleared.

## Impacts

- An operator attempting to re-cut a series with an open pull request now gets a named refusal
  (which slice, what state, what request URL) instead of a bare validation error, and a real
  escape path once they close the request by hand.
- `abandon` no longer gets permanently stuck on a request the operator already closed on the
  forge.
- Continuing a series after any slice merges is unaffected (confirmed by the correctness fix and
  its regression test) — this was a risk this task's own first-pass implementation introduced
  and then caught before shipping.

## Follow-ups

- None required by this task. One out-of-scope, pre-existing finding was observed and deferred:
  `skills/skill-orchestrate/SKILL.md` exceeds its configured context-budget ceiling (unrelated
  to this task's edit scope; recorded via `issue-record.sh` and left to the batch orchestration
  close).

## References

- Plan: `specs/750_slice_recut_with_open_pull_request/plans/01_recut-open-pr-disposition.md`
- Research report: `specs/750_slice_recut_with_open_pull_request/reports/01_slice-recut-open-pr-disposition.md`
- Handoffs: `specs/750_slice_recut_with_open_pull_request/handoffs/phase-{1..5}-handoff-*.md`
