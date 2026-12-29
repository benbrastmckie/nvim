# Implementation Summary: Task #935

- **Task**: 935 - Make the vacuous-definition check distinguish a load-bearing trivial proof from a placeholder
- **Status**: [COMPLETED]
- **Started**: 2026-12-29T07:08:00Z
- **Completed**: 2026-12-29T08:00:00Z
- **Effort**: ~1 hour
- **Dependencies**: None
- **Artifacts**: plans/01_vacuous-check-load-bearing-split.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Replaced the Lean implementation agent's hard-zero vacuous-definition grep with a three-way
classifier (`lean-vacuous-census.sh`) that separates an *untyped* trivial body (introduces a
proposition, always blocking) from a *typed, referenced* trivial body (inhabits a stated
proposition and is consumed elsewhere — non-blocking, with a recorded justification) and a
*typed, unreferenced* or *unparseable* body (still blocking). The agent file, the metadata
schema, and the skill's postflight surfacing stage were updated to match.

## What Changed

- `agent-system/extensions/lean/scripts/lean-vacuous-census.sh` — new. Classifies every
  single-line trivial-bodied declaration (`True`/`Unit`/`trivial`/`Trivial`/`True.intro`/`⟨⟩`)
  into `untyped`, `typed_consumed`, `typed_orphan`, or `unclassified` via a comment/string
  stripper, a bracket-depth-aware ascription detector, and a name-reference census. `--json`
  output; exit 0 iff the blocking count is 0.
- `agent-system/extensions/lean/scripts/tests/test-lean-vacuous-census.sh` — new. 7 cases
  covering the five named fixture shapes plus a combined-run sanity check and the
  usage/missing-target/empty-corpus exit-code contract. All passing.
- `agent-system/extensions/lean/scripts/tests/fixtures/vacuous/*.lean` — 6 new synthetic
  fixtures (the measured `envAssumed`-shaped declaration and its consumer, `untyped.lean`,
  `typed_orphan.lean`, `not_counted.lean`, `unclassified.lean`).
- `agent-system/extensions/lean/manifest.json` — registered the 8 new paths in `provides.scripts`
  via `sync-manifest-scripts.sh --write`.
- `agent-system/extensions/lean/agents/lean-implementation-agent.md` — Final Verification Stage
  step 2 now calls the census script instead of the inline grep; `vacuous_count` is restated as
  the BLOCKING count, with the new `vacuous_justified_count` and `vacuous_justifications`
  fields; the summary template and both metadata JSON examples show both counts; Prohibited
  Action #13 is rewritten to state the untyped/typed_consumed/typed_orphan/unclassified rule
  (and, as a byproduct of touching that exact span, a pre-existing misplaced line — an unrelated
  MUST NOT item that had been interjected mid-bullet-list — was relocated to its own line without
  otherwise touching the list's pre-existing duplicate numbering).
- `agent-system/extensions/core/context/formats/return-metadata-file.md` — new
  `### vacuous_justifications (optional)` field spec, modelled on `### comparator (optional)`;
  the two other `verification` block key enumerations in the same file (the `comparator` and
  `gate` sections) were extended to list the new `vacuous_justified_count` sibling key.
- `agent-system/extensions/lean/skills/skill-lean-implementation/SKILL.md` — new Stage 6d
  (reads `vacuous_justifications`/`vacuous_justified_count` from metadata, prints each
  justification, states explicitly it is advisory), plus two new MUST NOT bullets (8, 9)
  mirroring the Comparator stage's own pair.
- `.claude-extensions.json` — deploy bookkeeping update from the final `deploy-headless.sh` run
  (landed as a scoped follow-up commit after the Containment Self-Check dropped it from the
  Phase 3 commit; `file_scope` was widened first).
- `agent-system/extensions/core/index-entries.json` — `line_count` for `return-metadata-file.md`
  auto-repaired by `deploy-headless.sh` (1239 -> 1278).

## Decisions

- Both remedies the task description named were implemented together, exactly as the plan
  specified: a decidable narrowing by declared type (the untyped/typed split) plus a per-site
  recorded justification for the typed-and-consumed case, rather than picking one.
- `vacuous_count` keeps its existing "must be 0" reader contract by being redefined as the
  BLOCKING count (`untyped` + `typed_orphan` + `unclassified`) rather than renamed — every
  existing reader's intent (a hard zero gate) is preserved unchanged; the new information lives
  in the sibling `vacuous_justified_count`/`vacuous_justifications` fields instead.
- An anonymous `instance : T := trivial` was used as the `unclassified` fixture: the detector's
  head-parser requires an identifier immediately after the declaration keyword, so an anonymous
  instance naturally falls through to the fail-closed path — a genuine detector limitation
  (nothing to key the reference census on), not a contrived test case.
- Grepped every reader of `vacuous_count` across the source store (task 7 of Phase 2): the only
  reader outside the lean extension and `return-metadata-file.md` is
  `agent-system/extensions/cslib/agents/cslib-implementation-agent.md`, an independent
  extension's own agent with its own unchanged inline grep. Its intent is already the
  blocking-count semantics and it is not in this plan's `file_scope`, so no edit or pointer was
  made there.
- Reviewed `index-entries.json`'s `formats/return-metadata-file.md` entry per Phase 2's review
  target: its `summary` ("Metadata file schema for subagent returns") stays accurate after the
  new field — it does not enumerate individual fields, so no summary edit was needed.

## Plan Deviations

- None (implementation followed plan). The one byproduct noted above (relocating a
  pre-existing, unrelated misplaced MUST NOT line while rewriting Prohibited Action #13) is a
  structural fix forced by having to choose where that already-present text lands when the
  containing span is rewritten, not a scope change — the list's own pre-existing duplicate
  numbering (two "13."s, two "14."s) was left exactly as found, since fixing it was not part of
  this plan.

## Verification

- Build: N/A (no Lean project build is implicated by this meta-task's own changes)
- Tests: Passed — `test-lean-vacuous-census.sh` (7/7), `sync-manifest-scripts.sh --check` (clean),
  `test-manifest-scripts-sync.sh` + `test-script-inventory.sh` (via `run-all.sh`, both PASS),
  `lint-agent-contracts.sh` against the real repo (0 failures on `lean-implementation-agent.md`),
  `test-lint-agent-contracts.sh` + `test-validate-return-meta.sh` +
  `test-return-meta-status-vocabulary.sh` (via `run-all.sh`, all PASS)
- Files verified: Yes
- Deploy: `deploy-headless.sh` → `RESULT=landed_verify_clean`, `verify-deploy.sh` PASS (43
  checks, 0 failures)
- Touched-path check (per this dispatch's Batch Gate Deferral directive):
  `verify-touched.sh --task-dir ... <12 touched paths>` → 73 suites selected, 0 failed, 0 owed,
  0 no-suite-by-class — a clean narrowed pass, confirming Phase 1's own Scope Hypothesis (the
  new test now resolves via the selector post-deploy).
- `validate-artifact.sh ... plan` reports the plan artifact valid, with 3 advisory WARNs: the
  light-tier size target (16.8KB vs ~10KB — pre-existing plan-authoring content, not edited by
  this dispatch) and two Tier Justification under/over-verification warnings for Phase 1, both
  of which the plan's own Scope Hypothesis already anticipated and explained (the selector
  could not map the new, not-yet-existing paths at plan time).

## Impacts

- A Lean implementation task can now land a genuinely load-bearing trivial proof (typed,
  consumed) at `implemented` status with its justification recorded and visible to postflight,
  instead of being forced into a false-positive verification-gap workaround.
- A genuinely vacuous placeholder (untyped, typed-but-dead, or unparseable) still blocks exactly
  as before — the blocking contract is unchanged in effect, only more precisely scoped.
- `skill-lean-implementation/SKILL.md`'s postflight now surfaces per-site evidence for any
  `typed_consumed` site, advisory-only, with no change to how `status` is determined.

## Follow-ups

- `agent-system/extensions/cslib/agents/cslib-implementation-agent.md` carries its own,
  independent inline vacuous-definition grep with the same hard-zero shape this task replaced
  for Lean. It is out of this plan's scope (not in `file_scope`, a different extension's own
  agent), but a future task could apply the same three-way classification there if cslib proof
  tasks hit the same false-positive pattern.
- `rules/lean4.md`'s own "Vacuous Definitions (PROHIBITED)" section still states a blanket
  prohibition over all trivial-bodied declaration shapes, phrased independently of
  `lean-implementation-agent.md`'s Final Verification Stage. It was not in this plan's named
  edit sites or `file_scope`, so it was left untouched; a future task may want to reconcile its
  wording with the new untyped/typed_consumed/typed_orphan/unclassified contract for full
  consistency, since a reader consulting only that rule file would still see the old blanket
  framing.

## References

- Plan: `specs/935_make_the_vacuousdefinition_check_distinguish_a_loa/plans/01_vacuous-check-load-bearing-split.md`
- `agent-system/extensions/lean/scripts/lean-vacuous-census.sh`
- `agent-system/extensions/lean/scripts/tests/test-lean-vacuous-census.sh`
- `agent-system/extensions/lean/agents/lean-implementation-agent.md`
- `agent-system/extensions/core/context/formats/return-metadata-file.md`
- `agent-system/extensions/lean/skills/skill-lean-implementation/SKILL.md`
