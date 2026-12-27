# Implementation Summary: Task #926

- **Task**: 926 - Add a manifest documentation block and a doc-layer registry library
- **Status**: [COMPLETED]
- **Started**: 2026-12-27T07:53:45Z
- **Completed**: 2026-12-27T08:43:38Z
- **Effort**: ~0.9 hours
- **Dependencies**: None
- **Artifacts**: plans/01_manifest-documentation-block-doc-layers.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Added a `documentation` manifest block (modeled on the `observers` precedent: a resolve-ALL,
fan-out declaration, read from the deployed, loaded-only tree) and a new
`scripts/lib/doc-layers-lib.sh` library that resolves every loaded extension's declared layers
into a registry and matches a set of changed paths to the layers they make due. Core declares
its own five base layers, `check-extension-docs.sh` gained a new Rule Y validating the block's
schema, and all four named authoring documents state the block. All edits landed in the core
extension source store, followed by a redeploy that confirmed the deployed mirror and left
`verify-deploy.sh` strictly clean (43 checks, 0 failures).

## What Changed

- `agent-system/extensions/core/scripts/lib/doc-layers-lib.sh` — new: `doc_layers_resolve()`
  (structural clone of `routing_resolve_observers()`) and `doc_layers_match()` (changed-path
  glob matching, cloning `validate-artifact.sh`'s `coupled_generated_surfaces` idiom). Field
  order places the always-populated `trigger` before the jointly-optional `lint`/`lint_tier`
  pair, to avoid a bash `read`/IFS-tab squeeze hazard on mid-line empty fields (see Decisions).
- `agent-system/extensions/core/scripts/tests/test-doc-layers-lib.sh` — new: 15-assertion suite
  covering resolution (present-with-documentation / present-without / absent-extension),
  scalar-vs-array `standard`, trigger-defaults-to-`paths`, the optional lint pair, and
  `doc_layers_match()`'s zero/single/multi-match behavior.
- `agent-system/extensions/core/scripts/tests/run-all.sh` — registered
  `test-doc-layers-lib.sh` in `SOURCE_STORE_REQUIRED_BASENAMES`.
- `agent-system/extensions/core/manifest.json` — registered `lib/doc-layers-lib.sh` and
  `tests/test-doc-layers-lib.sh` in `provides.scripts`; added the `documentation` block with
  five base layers (`readme-extension-md`, `docs-tree`, `context-tree`, `generated-claudemd`,
  `specs-artifacts`).
- `agent-system/extensions/core/scripts/check-extension-docs.sh` — added Rule Y
  (`check_documentation_resolve`): an unknown field, a `standard` element resolving to no
  existing file, a `lint` basename absent from `provides.scripts`, an off-enum `lint_tier`, and
  an unpaired `lint`/`lint_tier` all `fail()`; a declared-but-not-yet-deployed `lint` script
  `advisory()`s. Added the Rule Y row to the rule-letter index comment.
- `agent-system/extensions/core/docs/guides/creating-extensions.md` — new "## Documentation
  Layers" section: schema, matching contract, core's base layers, a no-lint example, and an
  "Adding a Documentation Block to Your Extension" walkthrough.
- `agent-system/extensions/core/context/guides/extension-development.md` — new `documentation`
  row in the Manifest Fields table, pointing at `creating-extensions.md`.
- `agent-system/extensions/core/docs/architecture/extension-system.md` — added `documentation`
  to the `### 1. Manifest` illustrative JSON and its field table.
- `agent-system/extensions/core/context/standards/documentation-standards.md` — new "###
  Declaring Documentation Ownership" pointer subsection after the Key Differences table.
- `agent-system/extensions/core/index-entries.json` — regenerated `line_count` for
  `guides/extension-development.md` (395) and `standards/documentation-standards.md` (371).

## Decisions

- `standard` accepts a string or an array of strings (per the plan's Decision 1); core's
  `specs/**` layer names both no-citation rules it is EXEMPT from, rather than one standard it
  must comply with.
- `trigger` defaults to `paths` when a layer entry omits it; `lint`/`lint_tier` are a paired
  optional (Rule Y fails on one without the other).
- Rule Y is schema validation only — no README-documented sub-check (unlike Rule X's
  `observers` precedent), per the plan's Decision 4.
- `doc-layers-lib.sh`'s TSV field order places `trigger` before `lint`/`lint_tier`: discovered
  via manual smoke testing that `IFS=$'\t' read` squeezes consecutive empty MID-LINE fields
  (bash treats tab as IFS-whitespace and squeezes/strips runs of it even when IFS is set to just
  tab), which would otherwise misalign `trigger` behind the jointly-optional pair. Placing the
  only two fields that can be jointly empty at the very end of the line sidesteps the hazard
  (trailing-empty `read` behavior is safe; mid-line-empty is not).

## Plan Deviations

- **Task 1.6** altered: registering `tests/test-doc-layers-lib.sh` in `provides.scripts` was not
  named by the plan's task 4/6 text, but is required by Rule Q (every file under `scripts/` must
  be declared, including test files) — discovered by running `check-extension-docs.sh` after
  adding core's `documentation` block. Added alphabetically alongside the task 6 edit.

## Verification

- Build: N/A (shell/JSON/markdown)
- Tests: `test-doc-layers-lib.sh` — 15/15 passed (both source-store and deployed forms);
  Phase 1 scoped `verify-touched.sh` run — 61 SELECT suites (57 passed, 1 pre-existing EXPECTED
  failure, 3 NEW failures all independently confirmed pre-existing/environmental or the
  already-deferred pre-redeploy drift — see `records/verify-deploy-baseline.md`) + 103
  OWED-fallback suites (all passed); Phase 2 scoped run — 8/8 named suites passed;
  `check-extension-docs.sh --only core` — clean after redeploy (`PASS: all extensions OK`);
  post-redeploy `verify-deploy.sh` (via `deploy-headless.sh`'s bundled confirmation) — PASS, 43
  checks, 0 failures.
- Files verified: Yes (deployed mirror confirmed to carry `doc-layers-lib.sh`, the
  `documentation` block, and Rule Y; `doc_layers_resolve` against the live deployed tree lists
  core's 5 layers and nothing for any unloaded extension).

## Impacts

- Any future extension can now declare documentation ownership via its manifest's
  `documentation` block; a consuming repository's registry reflects only currently-loaded
  extensions, with zero new merge-target mechanism.
- `check-extension-docs.sh` now catches a malformed `documentation` block at doc-lint time
  (unknown field, dangling `standard`, undeployable `lint`, off-enum `lint_tier`, unpaired
  `lint`/`lint_tier`).
- No consumer yet acts on the registry (explicitly a non-goal of this task) — the seam exists
  for a future task to build on.

## Follow-ups

- A README-documentation sub-check for `documentation` layers (mirroring Rule X's
  `check_observers_documented`) was explicitly out of scope (plan Decision 4) and remains a
  candidate follow-up.
- No consumer of the registry exists yet; a future task could wire `doc_layers_match()` into a
  reconciliation or staleness-detection workflow.

## References

- `specs/926_add_a_manifest_documentation_block_and_a_doclayer_/plans/01_manifest-documentation-block-doc-layers.md`
- `specs/926_add_a_manifest_documentation_block_and_a_doclayer_/reports/01_manifest_documentation_block_and_doc_layer_registry.md`
- `specs/926_add_a_manifest_documentation_block_and_a_doclayer_/records/verify-deploy-baseline.md`
