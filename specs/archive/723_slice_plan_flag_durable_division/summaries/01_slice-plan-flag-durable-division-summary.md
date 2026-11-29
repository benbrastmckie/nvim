# Implementation Summary: Task #723

- **Task**: 723 - Add a `--plan` flag to `/slice` for a durable, revisable slice division
- **Status**: [COMPLETED]
- **Started**: 2026-11-28T20:50:00Z
- **Completed**: 2026-11-28T22:25:00Z
- **Effort**: ~2.5 hours
- **Dependencies**: 710, 711, 714, 715, 716, 736 (all completed)
- **Artifacts**: plans/01_slice-plan-flag-durable-division.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Added a durable plan stage to `/slice`: the `--plan` flag runs the existing resolution/target/
bar/proposal steps (STEP 1-4) unchanged and, on approval, writes the candidate series document
to a tracked plan directory and stops — no series document under
`specs/.orchestration/slices/`, no `next`, no `build`, no refs, no push line. The no-flag path
now prefers a present plan over milestone derivation as STEP 4's proposal source while keeping
the explicit "approve" gate untouched, and a plan whose `check` now fails against the current
work ref is refused by name rather than silently re-derived. `scripts/slice-series.sh` is
byte-for-byte unchanged, confirmed mechanically.

## What Changed

- `agent-system/extensions/core/scripts/lib/batch-admission-lib.sh` — added
  `batch_admission_slice_plan_dir`, a new absence-tolerant sibling-key reader resolving the
  declared `slice_plan_dir` or the default `.slice-plans`, built on the existing `_bal_declared`
  helper alongside `batch_admission_integration_branch`.
- `agent-system/extensions/core/scripts/tests/test-batch-admission-lib.sh` — added Case 20 (9
  assertions) pinning the declared/default/malformed/normalization behavior of the new reader.
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` — added `## The
  slice_plan_dir Declaration` section (schema, meaning, Live reader sentence, fail-open table),
  updated the `## Overview` enumeration, and added a `### Sibling-Key Index` table listing all
  six declared sibling keys.
- `agent-system/extensions/core/commands/slice.md` — added `--plan` argument parsing; `plan_dir`
  resolution and its printed resolution line; the content-matched plan lookup (work_ref.name +
  target.remote/target.branch, with named refusal on ambiguity); STEP 4's plan-source branch
  (uses a matched plan instead of re-deriving from milestones, with the no-plan branch left
  textually unmodified); the `not_landing` self-exclusion for the plan directory; the staleness
  refusal (branched by whether `--plan` is on the current invocation — stop-and-direct on the
  no-flag path, the adjust/revise loop on a `--plan` re-run); the "moved" block for a `--plan`
  re-run; the new STEP 4a terminal step (writes the plan and stops); STEP 5's pre-write
  in-flight-collision refusal; and a `## Hand-authored and declared plans` section documenting
  `slice-series.sh check <path>` as the sanctioned way to validate an operator-authored plan.
- `agent-system/extensions/core/index-entries.json` — `line_count` entry for
  `standards/repo-level-declarations.md` reconciled (517 -> 568) by `deploy-headless.sh`'s
  auto-repair.
- The deployed `.claude/` tree — regenerated; all edited source-store files confirmed to match
  their deployed copies byte-for-byte.

## Decisions

- Declared key name `slice_plan_dir` (a directory, matching the plan's "one invocation, one
  target" requirement that a plan directory, not a single file, be declared) rather than the
  research report's file-shaped suggestion `slice_plan_path`.
- Default plan directory: `.slice-plans`, repo-root-relative, outside `specs/` entirely (always
  discoverable even where `specs/` is wholly or partly gitignored).
- The plan directory is self-excluded via the series document's own `not_landing` array rather
  than a script change, a `SS_STANDING_NOT_LANDING` addition, or placement under `specs/`.
- The staleness refusal on a matched plan's failing `check` branches on whether `--plan` is on
  the *current* invocation (not merely whether a plan was matched): no `--plan` stops and names
  the remedy; `--plan` present treats the refusal as the reason the operator ran it and offers
  the adjust/revise loop instead.
- STEP 5 gained a pre-write, read-then-stop in-flight-collision refusal; `abandon` remains the
  only code path that ever deletes a series document.

## Plan Deviations

- Ran `deploy-headless.sh` once, early (during Phase 3 rather than waiting for Phase 4), to
  reconcile deployed-vs-source drift accumulated from Phase 1 and Phase 2's undeployed
  source-store edits — Phase 3's own declared verification (`verify-deploy.sh --skip-slow
  --only-gate 3,4`) could not pass while that drift existed. This does not violate the dispatch's
  Deploy Ordering constraint, which only forbids a source-store edit landing after the LAST
  deploy run; no further source edits landed after this interim deploy except Phase 3's own
  `commands/slice.md` edit, which was already complete and committed. Recorded in
  `issues.jsonl` (class: verification gap, severity: minor). Phase 4's own formally scheduled
  redeploy then ran as a confirmatory, no-op-finding pass.

## Verification

- Build: N/A (markdown/shell, no build step)
- Tests: Passed — `test-batch-admission-lib.sh` 101/101; the touched-path suites selected for
  Phases 1, 2, and 4 (via `verify-touched.sh`) all green (7, 7, and 6 suites respectively, 0
  failed); `verify-deploy.sh --skip-slow --only-gate 3,4` PASS (3 checks, 0 failures) for Phase
  3; `test-slice-series.sh` 91/91, including the static no-push/no-forge/checkout/merge
  assertion.
- Files verified: Yes — `git diff --name-only` names no file under
  `agent-system/extensions/core/scripts/` after Phase 3's `commands/slice.md` edit, confirming
  `slice-series.sh` is unedited; all three edited source-store files match their deployed
  `.claude/` copies byte-for-byte; `index-entries.json`'s `line_count` for
  `repo-level-declarations.md` matches the file's live `wc -l` (568).
- No task-number reference and no record-versioning language found in any added line under
  `agent-system/**` (grep of each phase's diff against both prohibition pattern sets, zero
  hits each time).

### Mechanically Confirmed vs. Operator-Only

**Mechanically confirmed by this dispatch:**
- The new reader's declared/default/malformed/normalization behavior (Phase 1's suite).
- The documentation's default and fail-open table matching Phase 1's suite, case for case
  (Phase 2).
- `commands/slice.md`'s no-plan branch of STEP 4 is textually unchanged (diff read-through: the
  milestone-derivation paragraphs appear only as unmodified context).
- `git diff --name-only` names no file under `agent-system/extensions/core/scripts/` — the
  "`slice-series.sh` unchanged" claim is a mechanical fact, not an assertion.
- `slice-series.sh`'s static no-push/no-forge assertion still passes (`test-slice-series.sh`).
- `index-entries.json` reconciliation.

**Operator-only** (require running `/slice`, which no agent may invoke per
`rules/pr-prohibition.md` and the command's own `## Agent Restrictions`):
- `/slice --plan` on a branch with ready milestones leaves a plan file and no series document
  and no slice refs. Operator check: run `/slice --plan` on such a branch and inspect
  `specs/.orchestration/slices/` (should gain nothing) and the declared/default plan directory
  (should gain one file).
- A hand-edit to that plan (regrouping two slices) survives a second `/slice --plan` and appears
  in the no-flag proposal table. Operator check: edit the written plan file by hand, re-run
  `/slice --plan`, confirm the edit is preserved and the moved block reflects reality; then run
  `/slice` (no flag) and confirm the table reflects the hand-edited grouping.
- `/slice` with no plan present behaves byte-identically to before. Operator check: on a
  work-ref/target pair with no plan file present, run `/slice` and compare against pre-change
  behavior (now also mechanically supported by the diff read-through above).
- A plan made stale by a new commit is refused by name on the no-flag path, naming
  `/slice --plan`. Operator check: write a plan, commit an additional change that leaves a path
  unassigned, then run `/slice` (no flag) and confirm the refusal names `check`'s own reason plus
  the `/slice --plan` remedy line.
- An existing hand-authored nine-slice seed is accepted as a plan unmodified once its directory
  is declared. Operator check: declare `slice_plan_dir` (or place the seed at the default
  `.slice-plans`), run `bash .claude/scripts/slice-series.sh check <seed-path>` to confirm it
  validates, then run `/slice` (no flag) and confirm it is picked up as the proposal source with
  no modification.

## Impacts

- Operators can now author or review a slice division over days as a tracked, revisable plan
  file before anything is built or pushed — closing the gap that previously forced a manual `cp`
  onto the in-flight series path to use a hand-authored division.
- No change to `/slice`'s outward-facing capability: `--plan` writes one local file and stops;
  the push/pull-request/forge surface is untouched.

## Follow-ups

- None beyond the operator-only verification items listed above, which require a live `/slice`
  invocation this dispatch cannot perform.

## References

- Plan: `specs/723_slice_plan_flag_durable_division/plans/01_slice-plan-flag-durable-division.md`
- Research: `specs/723_slice_plan_flag_durable_division/reports/01_slice_plan_flag_durable_division.md`
