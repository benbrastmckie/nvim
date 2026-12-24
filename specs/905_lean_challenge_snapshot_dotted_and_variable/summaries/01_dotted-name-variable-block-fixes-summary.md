# Implementation Summary: Task #905

- **Task**: 905 - Make lean-challenge-snapshot.sh carry a dotted declaration name, a
  variable-based Challenge block, and a variable line between two declarations
- **Status**: [COMPLETED]
- **Started**: 2026-12-24T12:00:00Z
- **Completed**: 2026-12-24T13:40:00Z
- **Effort**: ~2 hours
- **Dependencies**: None
- **Artifacts**: plans/01_dotted-name-variable-block-fixes.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta

## Overview

Fixed three measured defects in `lean-challenge-snapshot.sh` that reduced to two one-line
widenings of the script's shared, `os.environ`-exported pattern constants: `LEAN_IDENT_PATTERN`
gained dotted segments (fixing the dotted-declaration-name false ambiguity), and
`LEAN_DECL_BOUNDARY_KW` gained `variable` (fixing both the dropped-variable-line and the
`--compile` exit-74 symptom, which were one root cause observed two ways).
`LEAN_DECL_NAME_KW` was left byte-identical -- a `variable` never contributes a name or has its
body forced, exactly as `abbrev`/anonymous `instance` already behave. Five new regression cases
(R24-R28) and two live mutation checks, each with its own unaffected control, were added to
`test-lean-challenge-snapshot.sh`.

## What Changed

- `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh` -- widened
  `LEAN_IDENT_PATTERN` to accept trailing dotted segments; added `variable` to
  `LEAN_DECL_BOUNDARY_KW`; updated the two adjacent design-comment blocks (boundary-keyword
  three-role split, identifier-shape documentation) to describe both widenings.
- `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md` -- updated
  the `## Surviving Model-Layer Fixtures` heading and prose to include `variable` as a third
  surviving (non-name, non-forced) boundary kind alongside `abbrev`/anonymous `instance`; added
  a new `## Dotted Declaration Names` subsection documenting the identifier-pattern widening.
- `agent-system/extensions/lean/index-entries.json` -- updated the challenge-snapshot.md entry's
  `summary` parenthetical to `(abbrev/anonymous instance/variable)` plus a dotted-names mention;
  `line_count` corrected via `deploy-headless.sh`'s own auto-repair pass (463, confirmed
  463/463 exact via `--check`).
- `agent-system/extensions/lean/scripts/tests/test-lean-challenge-snapshot.sh` -- added Cases
  R24 (dotted name harvests/pins in full, resolves uniquely at `--check` despite a sibling
  dotted declaration sharing the undotted prefix in the same file), R25 (a genuine two-file
  collision on the full dotted name still exits 71, invariant preserved), R26 (a `variable`
  line between two forced theorems survives verbatim and in position), R27 (the variable's own
  identifier never contributes a name), and R28 (a real toolchain compiles the
  variable-dependent module, where the pre-fix script exited 74); plus two live mutation checks
  (reverting `LEAN_IDENT_PATTERN` turns R24 red; dropping `variable` from
  `LEAN_DECL_BOUNDARY_KW` turns R26 red), each with its own unaffected control (R1, R11
  respectively).
- `agent-system/extensions/lean/scripts/tests/fixtures/challenge/plan_dotted_name.md` -- new
  fixture: a plan naming `Ok.adj` under `**Goals**:` and declaring it under
  `## Lean Challenge Statements`.
- `agent-system/extensions/lean/scripts/tests/fixtures/challenge/plan_variable_between.md` --
  new fixture: a forced theorem, a `variable (f : Nat -> Nat)` line, then a second forced
  theorem applying `f` in function-application position (avoiding the `autoImplicit` trap
  research flagged, where a same-shaped invented binder would pass the case even unfixed).
- `agent-system/extensions/lean/manifest.json` -- registered the two new fixture files in
  `provides.scripts` (surfaced by the doc-lint gate at redeploy time; repaired via
  `sync-manifest-scripts.sh --write`).

## Decisions

- Left `LEAN_DECL_NAME_KW` completely untouched, keying name-harvest and body-forcing on the
  narrower, unwidened alternation -- a `variable` line must never contribute a name or have its
  real content overwritten to `:= sorry`, exactly like the existing `abbrev`/anonymous
  `instance` carve-outs.
- Mutation (R24) targets only the `--check` site's own tool copy (the manifest is still
  produced by the fixed tool, so it correctly pins `Ok.adj`). The resulting RED signal surfaces
  as a "missing identifier" exit 71 rather than the original "resolves to more than one
  declaration" wording -- a different surfaced symptom, but an equally conclusive proof that
  R24 depends on the widened pattern, since mutating both the manifest-production and
  `--check` steps together would instead fail earlier, at cross-validation, under this
  fixture's own dotted Goals bullet.

## Plan Deviations

- None (implementation followed plan). The one documented adjustment was within Phase 2's own
  task 5 (the exact mutation-check wording, see Decisions above), not a deviation from any
  checklist item -- both mutation checks were added and both pass.

## Verification

- Build: N/A (bash/Python tooling, no build step)
- Tests: Passed -- `test-lean-challenge-snapshot.sh` 62 passed, 0 failed, 0 skipped (lean/lake
  present in this environment, so the real-toolchain compile cases R23/R28 ran rather than
  skipping); the Phase 1 Tier Justification's 11-suite selector all green;
  `generate-context-line-counts.sh --check` reports no drift.
- Files verified: Yes -- both new fixture files exist and are registered in `manifest.json`;
  `lean-challenge-snapshot.sh`'s two constant lines confirmed post-edit by direct grep.
- Deploy verification: `deploy-headless.sh` run three times (once mid-Phase-1 for the
  line_count auto-repair, once after Phase 2's test/fixture edits, once final after the
  manifest-registration fix). The lean extension's own doc-lint, routing-wiring, and
  manifest-parity checks all report PASS at the final run. The remaining 2-of-43 `verify-deploy`
  fast-gate failures (doc-lint and routing-wiring, both scoped to the `translation` extension)
  are outside this task's scope and attributable to a concurrently-dispatched sibling task
  editing that extension this same cycle -- recorded non-fatally via `issue-record.sh` as a
  baseline finding, not a regression from this task's own edits.

## Impacts

- `lean-challenge-snapshot.sh` (the Challenge-statement snapshot tool backing Comparator
  integration) can now snapshot a plan whose Goals/declarations use a dotted name (namespaced or
  dot-extended theorem names), and a plan whose Challenge block needs a shared `variable` binder
  between two goals -- previously both configurations either produced a false ambiguity refusal
  or silently corrupted/discarded Challenge content.
- No change to any already-passing plan's behavior: `LEAN_DECL_NAME_KW` is untouched, and both
  widenings are purely additive to the boundary/identifier recognition surface.

## Follow-ups

- None. (The plan's own stated Non-Goals -- widening `LEAN_DECL_BOUNDARY_KW` further to
  `structure`/`class`/`inductive`/`section`/`namespace`/`open`, and any change to
  `LEAN_DECL_NAME_KW` or `extract_r1()`'s chunk loop -- remain explicitly out of scope, as
  documented in the plan.)

## References

- `specs/905_lean_challenge_snapshot_dotted_and_variable/plans/01_dotted-name-variable-block-fixes.md`
- `specs/905_lean_challenge_snapshot_dotted_and_variable/reports/01_dotted_variable_fixes.md`
- `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md`
