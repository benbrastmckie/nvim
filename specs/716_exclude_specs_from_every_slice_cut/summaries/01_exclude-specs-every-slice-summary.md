# Implementation Summary: Task #716

- **Task**: 716 - Exclude specs/ from every slice cut
- **Status**: [COMPLETED]
- **Started**: 2026-11-25T21:43:00Z
- **Completed**: 2026-11-25T23:10:00Z
- **Effort**: ~1.5 hours
- **Dependencies**: 710, 711 (both landed)
- **Artifacts**: plans/01_exclude-specs-every-slice.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`specs/` is now excluded from every `/slice` cut by two complementary changes to
`slice-series.sh`, neither of which touches how a slice's commit is built: a standing
`specs/**` holdback that classifies an otherwise-unassigned `specs/` difference path as
not-landing whether or not a series document declares it, and a kind-scoped degrade that turns a
zero-hit `not_landing` glob into a reported no-op instead of a refusal (a slice's own glob still
refuses with `glob_empty`, exit 25, unchanged). `commands/slice.md`'s STEP 4 was updated to
describe both new disclosure lines and to stop instructing an operator to enumerate `specs/**`
into the defect list. The source-store edits were redeployed and both the source-store and
deployed-tree copies of the regression suite pass.

## What Changed

- `agent-system/extensions/core/scripts/slice-series.sh` — added a guarded, availability-flagged
  source of `scripts/lib/specs-ignore-lib.sh` (mirroring `git-commit-scoped.sh`'s V13 pattern);
  split the zero-hit glob loop by kind (`slice` still refuses 25; `notland` appends to a new
  `SS_NOTLAND_DEGRADED` array, classified `gitignored` or `no matching difference path`); added
  `ss_print_degraded_notes` (prints `not_landing_degraded=` lines) and `ss_print_standing_line`
  (prints the always-present `not_landing_standing=specs/** hits=<n>` line); added
  `SS_STANDING_NOT_LANDING=("specs/**")` and `SS_STANDING_HITS`, consulted only in the per-path
  classification's final `else` branch (after both a slice hit and a declared `not_landing` hit
  have been ruled out, so a slice's own claim always wins); updated the header's exit-25 table
  entry, clause (b)/(c), and the `not_landing` schema key description.
- `agent-system/extensions/core/scripts/tests/test-slice-series.sh` — inverted the pre-existing
  `not_landing` zero-hit case to assert the degrade (exit 0, `not_landing_degraded=` note); added
  a `make_repo_gitignored` fixture and case exercising the `gitignored` reason classification;
  added a case asserting the degrade also fires under `build`; added a `make_repo_with_specs`
  fixture and two cases for the standing holdback (an unclaimed `specs/` path is held back, and a
  slice's own `paths` claim on a `specs/` path still wins); extended the existing happy-path
  assertion to also check the standing line's `hits=0` disclosure. 68 cases pass in total.
- `agent-system/extensions/core/commands/slice.md` — STEP 4's defect-detector paragraph now
  states the standing exclusion and the sanctioned override (claim the path in a slice's own
  `paths`) instead of the old "expected at this point, not a break" placeholder; the refusal
  bullet list narrows `glob_empty` to a slice's own glob and names the `not_landing_degraded=`
  note; the printed proposal block gained a `specs excluded` row, and the "five fixed lines"
  sentence now reads six.
- The redeployed `.claude/` tree carries all three changes (confirmed byte-identical to the
  source-store copies via `diff -q`).

## Decisions

- Departed deliberately from the research report's gitignore-keyed degrade gate (see the plan's
  own "The departure, and why" — reconfirmed, not re-argued, during implementation): the degrade
  is unconditional for `not_landing`-kind globs, because any path a holdback glob fails to catch
  still trips the more specific `path_unassigned` backstop (23). `specs-ignore-lib.sh` is
  consulted only to choose the printed note's wording (`gitignored` vs. `no matching difference
  path`), never to gate the degrade itself.
- The standing set (`SS_STANDING_NOT_LANDING`) is intentionally not configurable — no env
  override, no per-document opt-out — per the plan's Non-Goals; the only sanctioned way to land a
  `specs/` path in a slice is to declare it in that slice's own `paths`.
- Both new test fixtures (`make_repo_gitignored`, `make_repo_with_specs`) are dedicated helpers
  rather than mutations of the shared `make_repo`, so the pre-existing happy-path count
  assertions stay byte-unchanged and the new `.gitignore`/`specs/` content lives in each helper's
  own base commit (avoiding a spurious extra diff path that would otherwise trip
  `path_unassigned`).

## Plan Deviations

- **Task 2.6** (case iv, "a non-`specs/` unassigned path still refuses with `path_unassigned`,
  exit 23"): not added as a new case — it is already pinned, byte-unchanged, by the pre-existing
  `path_unassigned` suite case (dropping `sliceB` leaves its paths unassigned, and they are not
  `specs/` paths). Recorded in Phase 2's progress file `deviations` array and annotated inline on
  the plan checklist.

## Verification

- Build: N/A (bash scripts and markdown; no compiled build step).
- Tests: `CORE_TEST_SUBJECT_MODE=source-store bash
  agent-system/extensions/core/scripts/tests/test-slice-series.sh` — 68 passed, 0 failed
  (confirmed incrementally after Phases 1 and 2). `bash .claude/scripts/tests/test-slice-series.sh`
  against the redeployed tree — 68 passed, 0 failed, no stale-copy warning.
- A manual `check` against the live `specs/.orchestration/slices/master-origin.json` document
  (with its declared `not_landing: ["specs/**"]` entry emptied on a throwaway copy, run with
  `DEPLOY_ROOT_GUARD_SELF_CORRECT=1` against the source-store script) produced no
  `path_unassigned` refusal for any `specs/` path; only the pre-existing, out-of-scope
  `.claude-extensions.json` refusal remained.
- `bash .claude/scripts/verify-touched.sh <touched files>` resolved `test-slice-series.sh`
  correctly for the two script files, and classified `commands/slice.md` as an unmapped path
  (`OWED` -> `__FULL_SWEEP__`), which ran the complete suite battery twice in this dispatch (once
  in Phase 3, once in Phase 4) with 0 failures and 0 new findings both times — expected per the
  plan's own Tier Justification for a pure-guidance markdown file, though redundant the second
  time (recorded as a minor process issue).
- `deploy-headless.sh`'s own fast-gate verification: `RESULT=landed_verify_clean`, 41 checks, 0
  failures — no new finding introduced by this task's own edits.
- Files verified: Yes (all three deployed files confirmed byte-identical to their source-store
  copies).

## Impacts

- Every future `/slice check` and `/slice build` run, against this repository or any other
  repository this extension is deployed into, now holds `specs/**` back structurally rather than
  depending on an operator remembering to declare it in a series document's `not_landing` array.
- A series document's `not_landing` array can now safely name a path that happens to match zero
  difference paths (under either a tracked-and-unchanged or an untracked-but-not-ignored
  posture) without refusing the whole document — the live `master-origin.json` document's
  previously-blocking `specs/**` entry no longer needs to be cleared by hand.
- `commands/slice.md` no longer instructs an operator to enumerate `specs/**` into the defect
  list, and the proposal table now discloses the standing exclusion's hit count on every run.

## Follow-ups

- A cross-reference in `context/standards/orchestrator-runtime-files.md`'s "Fresh-Repo Default:
  Whole `specs/` Tree Ignored" section noting that the tracked posture now reaches the same
  "never appears in a pull request" outcome through the standing slice exclusion rather than
  through a gitignore rule (recorded in the plan's own Follow-Ups section; not implemented here,
  out of this task's declared `file_scope`).
- A `context/index.json` entry (or topic tag) covering `specs-ignore`/gitignore-posture, per the
  research report's Context Extension Recommendation, now additionally motivated by
  `slice-series.sh` becoming the library's second consumer (also recorded, not implemented here).
- Process note for future similar phase sequences: when an unmapped markdown path's own
  `verify-touched.sh` classification forces a full-battery sweep in one phase, prefer reusing
  that result (or `verify-deploy.sh --only-gate N --skip-unchanged`) rather than re-invoking the
  same unmapped-path check again in a later phase of the same dispatch.

## References

- `specs/716_exclude_specs_from_every_slice_cut/plans/01_exclude-specs-every-slice.md`
- `specs/716_exclude_specs_from_every_slice_cut/reports/01_specs-exclusion-not-landing.md`
- `specs/716_exclude_specs_from_every_slice_cut/progress/phase-{1,2,3,4}-progress.json`
- `specs/716_exclude_specs_from_every_slice_cut/handoffs/phase-{1,2,3}-handoff-*.md`
