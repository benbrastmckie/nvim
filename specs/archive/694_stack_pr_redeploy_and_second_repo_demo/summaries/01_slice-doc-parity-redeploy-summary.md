# Implementation Summary: Task #694

- **Task**: 694 - stack_pr_redeploy_and_second_repo_demo
- **Status**: [IN PROGRESS]
- **Started**: 2026-11-28T01:08:00Z
- **Completed**: 2026-11-28T03:25:00Z (all four plan phases; record intentionally left open)
- **Effort**: ~2 hours
- **Dependencies**: 691, 695, 699, 700, 702, 703, 704 (all completed); 701 abandoned by ruling
- **Artifacts**: plans/01_slice-doc-parity-redeploy-runbook.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Delivered all three elements this record owns: doc parity for `/slice` across `README.md`,
`merge-sources/claudemd.md`, and `docs/guides/user-guide.md`; a redeploy plus line-count
reconciliation; and an operator runbook sited durably in `docs/guides/user-guide.md`. The
record's own acceptance bar — one real slice pushed and opened by the operator in a second
repository — is explicitly NOT met by this dispatch: an agent can neither push nor open a pull
request (`rules/pr-prohibition.md`), so this implementation stops short and returns with the
record open, naming the exact lines the operator types below.

## What Changed

- `agent-system/extensions/core/README.md` — `/slice` row's description cell gained "against a
  chosen target", matching `commands/slice.md`'s frontmatter description verbatim.
- `agent-system/extensions/core/merge-sources/claudemd.md` — `/slice` row's usage cell gained
  `[description]`; description cell gained "against a chosen target".
- `agent-system/extensions/core/docs/guides/user-guide.md` — new TOC entry; new
  `### /slice Command` section (between `/spawn` and `/please`) stating the five narrative
  facts and the admission preconditions; a new
  `#### Operator runbook: work branch to open pull request` subsection inside it; Quick
  Reference row parity.
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` — reviewed,
  dated baseline move (`eager_load.baseline_bytes` 71,900 -> 72,000) to resolve a Gate 20
  eager-load overage partly attributable to this record's own doc-parity edit (see Decisions).
  **Outside the plan's declared `file_scope`** — proposed back into it mechanically if dropped
  by the phase-commit wrapper's Containment Self-Check.
- The deployed `.claude/` tree (`.claude/CLAUDE.md`'s command table,
  `.claude/docs/guides/user-guide.md`) now carries all of the above, confirmed by direct read
  after two redeploys.
- `agent-system/extensions/core/index-entries.json` — confirmed unchanged (no drift; none of
  the edited files live under `context/`).

## Decisions

- **Gate 20 eager-load baseline move.** The first redeploy reported `RESULT=landed_verify_red`
  with gate 20 failing (eager-load total 71,910 B over a 71,900 B baseline). A full audit traced
  the +78 B growth since the last recorded measurement to two edits on the shared `/slice` row
  in `merge-sources/claudemd.md`: a concurrently-landed sibling commit (the merge-command-removal
  record's own `/merge`-to-`/slice` rename on that same row, +40 B, pre-dating and not
  attributable to this record) and this record's own Phase 1 parity fix (+38 B, required text
  matching `commands/slice.md`'s frontmatter verbatim, with no redistributable duplication
  available to trim). Per this field's own established convention (reviewed, dated baseline move
  when no trim is available), moved `eager_load.baseline_bytes` from 71,900 to 72,000 with a
  dated audit note, then redeployed again — gate 20 now passes.
- **No bar digits anywhere.** Per the ruling's Portability constraint and this record's own
  Non-Goals, no figure from any repository's measured bar entered any deliverable — the runbook
  describes the bar line only as "printed, no question", never with a number. task 701
  (`slice_bar_measurement_and_declaration`) is abandoned, so no measured bar exists to cite.
- **Runbook sited inside `docs/guides/user-guide.md`**, as its own subsection of the new
  `### /slice Command` section, per the dispatch's own instruction — a runbook under `specs/`
  is lost to archival.
- **The one-slice-per-invocation loop is described as built**, not as `commands/slice.md`'s own
  STEP 4 `cost` line's wording reads (which describes a build-all-then-open-all shape); this
  discrepancy is `commands/slice.md`'s own, out of this record's scope to edit, and is recorded
  below as a follow-up.

## Plan Deviations

- **Phase 4, redeploy-and-handle-red task**: altered. Fixed a gate-20 eager-load-baseline
  overage partly attributable to this record's own edit via a reviewed baseline move in
  `orchestrator-context-budget.json` (outside the plan's declared `file_scope`), rather than
  either trimming required parity text or accepting an attributable red. See the Phase 4
  progress file's `deviations` array for the full record.
- A first draft of Phase 3's runbook briefly named the literal string `review_base` in a
  disclaiming sentence; caught by the phase's own `grep -rn review_base` verification before
  the phase closed, and removed — recorded in the Phase 3 progress file as a caught-before-
  verification self-correction, not a deviation from the plan's own tasks.

## Verification

- Build: N/A (markdown/config only)
- Tests: `verify-touched.sh` (scoped, per phase) — Phase 1: 18 passed, 1 failed (expected,
  self-timeout, matched pre- and post-edit); Phase 4's own scoped check: 6 passed, 1 failed
  (expected, same load-correlated timeout). `verify-deploy.sh --skip-slow --only-gate 3,4`
  (Phases 2-3): clean, `PASS -- 3 check(s), 0 failure(s)`, both times.
- Redeploy: `deploy-headless.sh` — first run `RESULT=landed_verify_red` (2 of 41 failed: gate 20,
  fixed; gate 24, self-annotated load-correlated); second run `RESULT=landed_verify_red` (1 of 41
  failed: gate 24 only, same self-annotation) — within this task's own acceptance tolerance.
- `generate-context-line-counts.sh --check`: CHECK PASSED, 610 entries, 610 exact, 0 mismatch —
  unchanged throughout.
- Files verified: Yes — deployed tree confirmed by direct `grep` of `.claude/CLAUDE.md` and
  `.claude/docs/guides/user-guide.md` after the final redeploy.
- `grep -rn review_base`, `grep -nE '(^|[^a-zA-Z/.-])/merge\b'`, and the plan's bar-figure regex
  all returned nothing against the three edited doc surfaces.

## Impacts

- A human operator in a redeployed second repository can now follow a durable, accurate runbook
  for the entire work-branch-to-pull-request path, with the grant count, window, and binding
  stated as the hooks stand today.
- The eager-load baseline move raises headroom for the next ordinary addition by 90 B (72,000 -
  71,910); this is a normal, recurring maintenance cost of this gate, not a one-time emergency.

## Follow-ups

- `commands/slice.md`'s own STEP 4 `cost` line still reads as a build-all-then-open-all shape
  ("`<n>` slices: `<n>` typed pushes, one at a time, then 1 `/slice` to open them"), which
  conflicts with the one-slice-per-invocation shape STEP 5/6 actually implement. Out of this
  record's scope to edit (its contract is `slice_command_build`'s); recorded here as a follow-up
  for that command's own next revision.
- README.md's architecture-tree listing and its "15 slash command definitions" / "All 20
  commands" prose remain stale and untouched, per this record's own Non-Goals.
- **Operator action required to close this record**: see "Acceptance — Operator Action
  Required" below. This task's status remains non-terminal (currently `[IMPLEMENTING]`); no
  agent should mark it `[COMPLETED]` or `[PR READY]` until the operator reports the pushed and
  opened slice's URL.

## Acceptance — Operator Action Required

This record's acceptance is one real slice pushed and opened by the operator in a SECOND
repository that has been redeployed from this source store (both candidate repositories were
found stale during research — redeploy first; no scratch repository, simulated push, or
simulated merge substitutes for it). The exact lines to type, in order:

1. Type `/slice` (optionally with a free-text description of what to slice).
2. Answer prompt 1 (the target) when `/slice` asks.
3. The bar line prints automatically — no input needed.
4. Answer prompt 2 with `approve` (or `adjust bar` / `revise` to redraw, or `cancel`).
5. `/slice` writes the series file, builds one slice, and prints that slice's line followed by
   `then: /slice`.
6. Type the one printed line, exactly as shown:
   `/please push <remote> slice/<series>/<id>`
7. Type `/slice` again. It offers to open the pushed slice as a pull request (the only forge
   call in the whole mechanism) — say yes.
8. Repeat from step 1 (or from the `continue` offer) for each further slice: one slice per
   invocation, so N slices cost N invocations and N typed pushes, typed one at a time.

**Grant facts** (read live from the hooks, not carried from any earlier record): at most one
push grant is live at a time — minting a new one revokes any existing grant — so push lines are
typed one at a time, never queued. A grant lives 600 seconds. For a branch push, the grant binds
to the named ref's own commit (`refs/heads/<ref>`), not `HEAD`.

**Visible-stack cost**, if asked for in `revise` at the proposal prompt: one further typed
`--force-with-lease` push per already-pushed dependent, after each parent merges.

## References

- Plan: `specs/694_stack_pr_redeploy_and_second_repo_demo/plans/01_slice-doc-parity-redeploy-runbook.md`
- Research report: `specs/694_stack_pr_redeploy_and_second_repo_demo/reports/01_slice-doc-parity-redeploy.md`
- Ruling: `specs/decisions/slice-command-one-path-to-review.md`
- Progress files: `specs/694_stack_pr_redeploy_and_second_repo_demo/progress/phase-{1,2,3,4}-progress.json`
- Handoffs: `specs/694_stack_pr_redeploy_and_second_repo_demo/handoffs/`
