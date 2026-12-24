# Implementation Summary: Task #533

- **Task**: 533 - Three repairs to Lean guard scripts, each a measured defect
- **Status**: [COMPLETED]
- **Started**: 2026-12-23T18:55:00Z
- **Completed**: 2026-12-23T23:50:00Z
- **Effort**: ~2.5 hours (plan estimated 6.25h; two of three repairs were already substantially or
  wholly landed at plan time, narrowing the actual residual work)
- **Dependencies**: None
- **Artifacts**: plans/01_lean-guard-script-repairs.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Re-derived three named Lean-guard-script repairs against the live tree rather than the task
record's 73-day-old description. REPAIR 1 (stale replay in `lake-build-guard.sh`) was confirmed
already fully landed by measurement — an empty-diff phase. REPAIR 2 (fixture-dependent challenge
statement) had its declaration-boundary mechanism already landed but its actual acceptance
claim — a statement that *depends on* a surviving fixture — unexercised; that gap is now closed.
REPAIR 3 (machine-readable readiness verdict) was implemented from scratch. Documentation and
registration surfaces were reconciled, and the deployed tree was redeployed and verified clean.

## What Changed

- `agent-system/extensions/core/scripts/lake-build-guard.sh` — no edit; Phase 1 confirmed the
  stale-scratch-file fix (`compute_scope_key()`'s content fold), its header policy, and its
  Test D/E/mutation L coverage are already correct and load-bearing (54 passed, 0 failed).
- `agent-system/extensions/lean/scripts/lean-mcp-preflight-check.sh` — `emit_dispatch_block()`'s
  three human-readable `key: value` verdict lines replaced with one `jq -nc` compact JSON line
  (`project_root`, `registration`, `reachability`, `index_expected`); the interpretation prose
  beneath it is unchanged, byte for byte.
- `agent-system/extensions/lean/scripts/tests/test-lean-mcp-preflight-check.sh` — new
  `verdict_line`/`verdict_field` helpers; fixtures J/K/L and Mutation 3's two controls reassert
  against the JSON shape via a real `jq -e .` parse; new Mutation 4 (trailing-garbage corruption
  of the verdict line) demonstrates the parse assertion is load-bearing. 26 passed, 0 failed
  (baseline 24).
- `agent-system/extensions/lean/scripts/tests/fixtures/challenge/plan_fixture_dependent.md` — new
  fixture: an `abbrev Doubled` plus a `theorem doubled_eq` whose own statement names `Doubled`.
- `agent-system/extensions/lean/scripts/tests/test-lean-challenge-snapshot.sh` — new Case R22
  (fixture-dependent assembly: `doubled_eq` forced to `sorry`, `Doubled` verbatim, `Doubled`
  contributes no name, `doubled_eq`'s name harvested), Case R23 (mechanical compile check, ran
  against a real toolchain reachable on this host), and a live mutation (widening
  `LEAN_DECL_NAME_KW` to include `abbrev`) demonstrating R22 is load-bearing, with R12's
  anonymous-instance fixture as the unaffected control. 53 passed, 0 failed, 0 skipped
  (baseline 49).
- `agent-system/extensions/lean/context/project/lean4/tools/mcp-tools-guide.md` — the
  `lean_local_search` readiness passage now describes the JSON verdict's fields instead of the
  retired `key: value` lines; the three-state `index` vocabulary table is unchanged.
- `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md` — new
  "Surviving Model-Layer Fixtures" section recording the five required design rulings (the
  implemented option, rejected alternatives, the invariant's actual scope, the no-proof-smuggling
  argument, and the exit-code disposition).
- `agent-system/extensions/lean/index-entries.json` — `line_count` regenerated for both edited
  markdown files (207→215, 374→443); `challenge-snapshot.md`'s `summary` and `keywords` amended
  to name the new fixture topic; `mcp-tools-guide.md`'s summary and the README's observer row
  reviewed and left unchanged (both still accurate).
- `agent-system/extensions/lean/manifest.json` — registered the new fixture file in
  `provides.scripts` (caught by `test-manifest-scripts-sync.sh`).

## Decisions

- **REPAIR 1 confirmed discharged with an empty diff.** All three confirming reads (header
  policy, `compute_scope_key()`, Test D/E/mutation L) matched the plan's measured state exactly;
  the Scope Hypothesis that no edit was needed held.
- **REPAIR 2's `Prop`-typed-fixture proof-smuggling hole: ruled NOT REAL.** `extract_r1()`'s
  body-forcing unconditionally overwrites the text after a forced declaration's `:=` with the
  literal token `sorry`, regardless of content, so no fixture's proof term can ever discharge a
  graded declaration's body. The only residual channel — a fixture referenced inside a
  statement, trivializing the stated goal — is already possible today by writing a trivial goal
  directly, so the carve-out opens no new hole. No refusal was implemented; no
  `plan_prop_abbrev.md` fixture was authored.
- **No exit-code change for the fixture-dependent case.** The decision gate found no new failure
  mode needing its own code; existing `71`/`0` already cover it.

## Plan Deviations

- None (implementation followed plan). The only unplanned work was a one-line-each lint fix in
  Phase 4's own new prose (a literal `/named-` substring read as a dead command reference by
  `lint-dead-command-recommendations.sh`), discovered and closed during Phase 5's redeploy
  verification, and a manifest registration gap for the new fixture file (`manifest.json`
  `provides.scripts`), both within the same phases that introduced them.

## Verification

- Build: N/A (shell scripts, no build step)
- Tests: `test-lake-build-guard.sh` 54 passed/0 failed; `test-lean-challenge-snapshot.sh`
  53 passed/0 failed/0 skipped; `test-lean-mcp-preflight-check.sh` 26 passed/0 failed — all
  exceed the plan's DONE-WHEN baselines, each with its failing-first mutation demonstrated red
  then green, run against the deployed tree after redeploy.
- `generate-context-line-counts.sh --check`: 625/625 exact, 0 mismatches.
- `check-deploy-freshness.sh`: clean (exit 0, no WARN) immediately after this task's own
  redeploy. A later re-check shows extension `core` stale again, traced to concurrent sibling
  tasks' own in-flight, uncommitted edits (confirmed via `git status`) this task never touched —
  reported, not chased with a second redeploy.
- Files verified: Yes

## Impacts

- A reader of `mcp-tools-guide.md` (or an agent/script) can now parse the `--dispatch-block`
  verdict mechanically rather than only via prose.
- A plan author can now pin a Challenge statement that genuinely depends on a model-layer
  fixture, with the dependency mechanically checked rather than merely hoped for.
- The lean extension's registration surfaces (`index-entries.json`, `manifest.json`,
  `README.md`) stay in agreement with the landed content.

## Follow-ups

- None. The `core`-extension staleness observed at the very end of this dispatch is a concurrent
  sibling task's own in-flight work, not a residual of this task — it is expected to resolve via
  that task's own close or the once-per-batch `verify-deploy.sh` run at the orchestration close.

## References

- `specs/533_lake_build_guard_stale_replay_env_lean_file/plans/01_lean-guard-script-repairs.md`
- `specs/archive/544_fixture_dependent_challenge_statement_pinning/reports/01_namespace-blind-name-matching.md`
