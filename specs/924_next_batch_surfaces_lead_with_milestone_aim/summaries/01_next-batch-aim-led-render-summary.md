# Implementation Summary: Task #924

- **Task**: 924 - Make both next-batch surfaces lead with the milestone aim
- **Status**: [COMPLETED]
- **Started**: 2026-12-25T02:35:00Z
- **Completed**: 2026-12-25T05:10:00Z
- **Effort**: ~2.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_next-batch-aim-led-render.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Rebuilt `orchestrate-suggest-next-batch.sh`'s Mode A render around two shared helpers — an
aim-led header and one compact diagnostics footer — widened the primary candidate source from a
single authored batch to the chosen milestone's whole ready-member union across all its own
batches, and reduced the three mechanical selection-doctrine options to one honest fallback.
Phase 2 retired every prose surface that restated the old render shape so the script stays its
single definition, then redeployed.

## What Changed

- `agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh` — added
  `milestone_meta()`, `render_aim_header()`, `render_diagnostics_footer()`, and `_join_sep()`;
  rewrote `suggest_from_roadmap_batches()` to union a milestone's ready members across ALL its
  own batches (never a batch-at-a-time walk, never a size-adjusted-target short-circuit);
  gated per-task admit/defer lines and per-member readiness-reason detail behind a new
  `--diagnostics` flag (default off), while terminal/absent members keep an unconditional
  `FINDING` line; reduced `MAX_BATCH_OPTIONS` from 3 to 1 so the mechanical fallback renders
  only the first selection-doctrine criterion to yield a probe-verified set; removed the
  now-dead `candidate_size_units()`/`effective_target_for()`/`LARGE_TASK_SIZE_UNIT` machinery and
  the `phase-heading-patterns.sh` source it alone needed; updated header sections (f)/(g).
- `agent-system/extensions/core/scripts/tests/test-orchestrate-suggest-next-batch.sh` — rewrote
  every case whose assertions encoded the old shape (notably (k) through (ii)); retired cases
  (x)/(y)/(z)/(bb), which tested the now-removed size-adjusted-target gating; added case (n2)
  for the footer collapse and (p.2) for `--diagnostics` restoring detail; redesigned case (kk)
  to test the milestone-goal-stays-scoped-through-a-defer invariant directly. 62 cases, 62
  passing.
- `agent-system/extensions/core/context/patterns/orchestrate-batch-results-template.md` — the
  `### Next Batch` block now states it IS the suggester's stdout verbatim and names only the two
  render invariants (aim-led opening, one footer line), dropping the old restatement of the
  authored-batch walk, the three mechanical options, and the band semantics.
- `agent-system/extensions/core/context/contracts/conclusion-stage.md` — Step 7's width-floor
  paragraph rewritten to the milestone-wide union and single-fallback rule; fixed a sibling
  "multi-option" reference a few lines above it.
- `agent-system/extensions/core/skills/skill-next/SKILL.md`, `commands/next.md` — updated to the
  new render shape; confirmed the `proposed edge:` approval-gate trigger line is never gated
  behind `--diagnostics` (survives the footer collapse unconditionally).
- `agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md` — the
  "Batch-size floor (target width)" subsection asserted the retired render shape (the Scope
  Hypothesis's named contingency fired); rewritten to the band-is-informational-only framing,
  plus the adjacent goal-scoping bullet's stale "authored-batch walk" wording.
- `.claude-extensions.json`, `agent-system/extensions/core/index-entries.json` — regenerated as
  deploy side effects (`deploy-headless.sh`'s own pre-deploy `line_count` auto-repair).

## Decisions

- Per-task admit/defer verdicts collapse into the footer by default because the admitted set is
  already named completely by the rendered `/orchestrate ...` command line itself — restating it
  per-task was redundant information, not new information.
- A terminal or absent (stale) omitted member keeps its own loud `FINDING` line regardless of
  `--diagnostics`: an authoring defect, never routine diagnostics (Decision 3 widened from
  "terminal" alone to "terminal or absent", since both are the same class of authoring defect).
- Decision 2's milestone-wide widening pins the primary source to exactly ONE milestone (the
  maturity candidate, or the `--goal`-matched one). When that one milestone has nothing, the
  fallback is the generic mechanical criterion over the whole ready pool — never a different
  milestone's own batch. This retires the old stable-partition behavior (cases (hh)'s pre-change
  shape) deliberately: Decision 2's whole point is picking one milestone to lead with, not the
  next-best batch wherever it lives.
- `render_external_prerequisites()`'s output stays unconditional (never gated behind
  `--diagnostics`): it is substantive, advisory content about a real external blocker, not
  mechanical diagnostics.

## Plan Deviations

- Cases (x)/(y)/(z)/(bb) in the test suite tested the pre-widening size-adjusted-target-band
  short-circuit (`effective_target_for()`/`candidate_size_units()`/`LARGE_TASK_SIZE_UNIT`),
  which Decision 2's milestone-wide widening retires outright — there is no longer a "narrower
  than target -> also show mechanical options" branch to test. Retired these four cases (and the
  now-dead script functions) rather than mechanically updating assertions for logic that no
  longer exists.

## Verification

- Build: N/A (bash scripts, no build step)
- Tests: `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-suggest-next-batch.sh,test-task-readiness-lib.sh` — 62/62 and the readiness-lib suite both pass (re-confirmed against the redeployed tree via `verify-touched.sh`).
- `deploy-headless.sh` landed; its own fast-gate pass's one in-scope finding (shellcheck SC2034
  on the retired `ready_pool_size` parameter) was fixed directly. The remaining 3 fast-gate
  findings (translation extension's undeployed agent files/script; `skill-typst-research`'s
  missing postflight-boundary section) are pre-existing, out of this task's `file_scope`, and
  attributed to a concurrently in-flight sibling task in this same `/orchestrate` batch per this
  dispatch's own Batch Gate Deferral directive — deferred to the once-per-batch close, not fixed
  here.
- `verify-touched.sh --task-dir ... <this plan's touched paths>` against the deployed tree: 44
  selected suites (40 passed; the 2 failures are the SAME translation-extension root cause) plus
  the OWED fallback set for `orchestrate-batch-results-template.md`'s no-mapped-suite path (103
  passed, 0 failed), recorded to `records/full-sweep-owed.jsonl`.
- Files verified: Yes.

## Impacts

- `/next` and the conclusion-stage `### Next Batch` block both now open with the milestone's aim
  in prose a reader can act on, collapsing the previous machinery-first render (authored-batch
  skip lines, per-task admit verdicts, band arithmetic, selection-doctrine option labels) into
  one footer line restorable via `--diagnostics`.
- A milestone whose ready members span several authored batches now renders the full union in
  one command, rather than stopping at the first batch alone or dual-rendering a mechanical
  fallback alongside a narrow authored batch.

## Follow-ups

- None from this task's own scope. The translation extension's missing agent files and
  `skill-typst-research`'s missing postflight-boundary section remain outstanding, owned by
  other in-flight tasks, surfaced here only as observed verification findings.

## References

- `specs/924_next_batch_surfaces_lead_with_milestone_aim/plans/01_next-batch-aim-led-render.md`
- `specs/924_next_batch_surfaces_lead_with_milestone_aim/progress/phase-1-progress.json`
- `specs/924_next_batch_surfaces_lead_with_milestone_aim/progress/phase-2-progress.json`
- `specs/924_next_batch_surfaces_lead_with_milestone_aim/records/full-sweep-owed.jsonl`
