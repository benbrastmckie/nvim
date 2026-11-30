# Implementation Summary: Task #665

- **Task**: 665 - Record the last dispatching orchestration batch in a displaced "Previous work" section of the generated roadmap
- **Status**: [COMPLETED]
- **Started**: 2026-11-30T00:00:00Z
- **Completed**: 2026-11-30T04:00:00Z
- **Effort**: ~4 hours
- **Dependencies**: None
- **Artifacts**: plans/01_previous-work-roadmap-section.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Added a new top-level `specs/state.json` key, `roadmap_previous_batch`, holding exactly one
displaced record of the most recent DISPATCHING `/orchestrate` invocation's batch. The record is
written by `orchestrate-conclusion-roadmap.sh` before the classify/regenerate, gated solely on a
non-empty `.dispatch_start_ts`, and rendered as a `## Previous work` section in the generated
roadmap immediately after the milestone summary table. Each new dispatching invocation replaces
the record wholly; a non-dispatching invocation leaves the prior record untouched; an absent or
empty record renders no section at all.

## What Changed

- `agent-system/extensions/core/context/schemas/state-schema.json` — new top-level
  `roadmap_previous_batch` property (bounded object: `session_id`, `recorded_at`, `tasks[]`).
- `agent-system/extensions/core/scripts/validate-state.sh` — `roadmap_previous_batch` added to
  `KNOWN_TOP_LEVEL_FIELDS`.
- `agent-system/extensions/core/context/reference/state-management-schema.md` — new field row
  after `roadmap_context`.
- `agent-system/extensions/core/scripts/roadmap-integration.sh` — `MS_RENDER_JQ` binds
  `roadmap_previous_batch` as `$pw` and emits the guarded `## Previous work` section between the
  milestone table and `### Dispatch order`, reusing the existing `L`/`BS`/`X`/`BE` line protocol
  and `format_task_row` unchanged.
- `agent-system/extensions/core/context/formats/roadmap-format.md` — Part 1 intro example, a new
  **Previous work** bullet (displacement, outcome vocabulary and precedence, membership,
  title-snapshot caveat, write-time timestamp, the documented `### Dispatch order` nesting
  consequence), and new `roadmap_previous_batch.*` rows in State Fields and Bounds.
- `agent-system/extensions/core/scripts/tests/test-roadmap-generation.sh` — 6 new regression
  cases (single-task render/position, mixed-outcome ordering, absent-key no-section,
  empty-tasks no-section, print-idempotence, destructive-overwrite refusal with a record
  present).
- `agent-system/extensions/core/scripts/orchestrate-conclusion-roadmap.sh` — new write block
  before the verdict `case` entirely: derives the dispatched roster from `.dispatch_start_ts`,
  resolves each task's title (`task_lookup_entry`) and outcome (completed/failed/current-status/
  unknown precedence), composes the record and lands it via `state-write.sh` (plain-assignment
  replace), then fires a second, separate scoped commit of `specs/state.json` alone. Both the
  write and its commit are non-fatal (named `WARNING:` on failure). Adds one stdout outcome line.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-roadmap.sh` —
  `mt_state_write` extended with optional `dispatch_start_ts`/`completed_tasks`/
  `current_statuses` arguments (defaulting to today's shapes); 7 new cases (a)-(g) covering the
  single-record write, displacement, zero-dispatch no-write, the `partial` outcome path, the
  classic-verdict write-without-regenerate path, `--dry-run`, and the refused-candidate
  membership rule.
- `agent-system/extensions/core/context/patterns/roadmap-update.md` — Live Callers entry 1
  documents the new write.
- `agent-system/extensions/core/context/contracts/conclusion-stage.md` — one additive paragraph
  in Step 5, before "Preflight classify".
- `agent-system/extensions/core/index-entries.json` — `line_count` reconciled for all four
  touched docs, via the Phase 5 deploy.

## Decisions

- Schema shape: a new top-level key (`roadmap_previous_batch`), never nested inside
  `roadmap_context` (a category error against that object's bounded-prose purpose).
- Placement: `## Previous work` renders immediately after the milestone summary table, before
  `### Dispatch order` (one documented consequence: `Dispatch order` now nests beneath it in a
  table-of-contents view — stated, not worked around).
- Outcome vocabulary, first match wins: `completed` / `failed` / the task's ending status
  (lowercased, whitespace collapsed to `-`) / `unknown`. These lowercase tokens are deliberately
  distinct from the uppercase task-status tokens rendered elsewhere.
- Membership: only tasks that actually received a dispatch (keys of `.dispatch_start_ts`); a
  refused candidate is not a member.
- The record's state write gets its own, separate scoped commit of `specs/state.json`; the
  roadmap-regenerate commit is never widened to include it.
- The write runs on every classify verdict (generated, absent, classic, stage, unknown) — state
  writing and file rendering are independent concerns.

## Plan Deviations

- Phase 2: rephrased the Previous-work prose to avoid an apostrophe, since `MS_RENDER_JQ` is
  embedded in a single-quoted bash string and the apostrophe terminated it early (caught by
  `bash -n` before any test ran; recorded in the issue log).
- Phase 4: the territory protocol fired as designed — a first check of `conclusion-stage.md`
  found sibling task 746's uncommitted in-flight edit; stopped without touching the file per the
  plan's own protocol, re-checked shortly after, found it committed cleanly, re-read fresh, and
  added only this task's own hunk. No follow-up dispatch was needed; this resolved within the
  same dispatch.

## Verification

- Build: N/A (shell/jq scripts; `bash -n` and `shellcheck` clean on all edited scripts, no new
  findings).
- Tests: `test-roadmap-generation.sh` 91/91 (85 baseline + 6 new), `test-orchestrate-conclusion-
  roadmap.sh` 53/53 (38 baseline + 15 new assertions across cases a-g), `test-validate-state.sh`
  103/103 (both schema/validator drift cases pass) — all re-run and green against the deployed
  tree after Phase 5's redeploy.
- End-to-end: a 3-run check on a throwaway scratch store confirmed exactly one record/section
  after a dispatching run, full replacement (never two batches) after a second dispatching run
  on a different task, and byte-identical state/file after a third, zero-dispatch run. A
  pre-existing-sections diff (new section excised) was byte-identical to a no-record render.
- Files verified: Yes — all deployed files confirmed byte-identical to their source-store
  originals; all four `index-entries.json` line-count reconciliations confirmed in sync.

## Impacts

- A dispatching `/orchestrate` invocation now leaves a visible, self-displacing trace of what it
  just did in `specs/ROADMAP.md`, closing the gap where a succeeding invocation left none.
- No change to the rendered roadmap for any store that has never had a dispatching invocation
  write a record (the live store's own next regeneration is unaffected until that first write).

## Follow-ups

- Sibling task 746's in-flight edit to `commands/orchestrate.md` pushed that file 39 bytes over
  its configured context-budget ceiling (Gate 20), reported by `deploy-headless.sh`'s own
  verify-deploy fast-gate run during this task's Phase 5 deploy. Confirmed outside this task's
  own scope and not caused by any of this task's commits — logged as an issue for the batch
  close / task 746 to resolve, not fixed here.
- The complete gate set (full `verify-deploy.sh` battery) is deferred to the once-per-invocation
  orchestration close per the Batch Gate Deferral directive; one path (`index-entries.json`) was
  recorded OWED (no map/class row) via the mechanical `verify-touched.sh` fallback and is picked
  up there.

## References

- Plan: specs/665_previous_work_section_in_generated_roadmap/plans/01_previous-work-roadmap-section.md
- Research report: specs/665_previous_work_section_in_generated_roadmap/reports/01_previous-work-roadmap-section.md
- Phase handoffs: specs/665_previous_work_section_in_generated_roadmap/handoffs/
