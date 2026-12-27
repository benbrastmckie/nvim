# Implementation Summary: Task #929

- **Task**: 929 - Declare each extension's documentation layers in its manifest
- **Status**: [COMPLETED]
- **Started**: 2026-12-27T07:17:01Z
- **Completed**: 2026-12-27T08:55:00Z
- **Effort**: ~1.5 hours
- **Dependencies**: 926 (COMPLETED)
- **Artifacts**: plans/01_declare-extension-documentation-layers.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Added a `documentation` block declaring thirteen layers across eleven extensions
(`books`, `typst` x2, `lean`, `literature`, `git`, `sapience`, `logos`, `nvim`, `approvals`,
`present`, `cslib`), authored the one standard document the `git` extension's layer provably
lacked, replaced the fictional worked example in `docs/guides/creating-extensions.md` with two
real declarations, and redeployed to verify the loaded-subset registry.

## What Changed

- `agent-system/extensions/books/manifest.json` — added `documentation.books-manual` (no lint)
- `agent-system/extensions/typst/manifest.json` — added `documentation.typst-chapter-quality`
  and `documentation.typst-element-placement`, each with a blocking lint
- `agent-system/extensions/lean/manifest.json` — added `documentation.lean-authorship-headers`
  (no lint)
- `agent-system/extensions/literature/manifest.json` — added
  `documentation.literature-sub-index` (no lint)
- `agent-system/extensions/sapience/manifest.json` — added `documentation.sapience-orientation`
  (`relative_to: source_store`, no lint)
- `agent-system/extensions/logos/manifest.json` — added `documentation.logos-manual` (blocking
  lint)
- `agent-system/extensions/nvim/manifest.json` — added `documentation.nvim-directory-readmes`
  (no lint)
- `agent-system/extensions/approvals/manifest.json` — added
  `documentation.approval-review-records` (no lint)
- `agent-system/extensions/present/manifest.json` — added `documentation.grant-proposal-prose`
  (array `standard`, no lint)
- `agent-system/extensions/cslib/manifest.json` — added `documentation.cslib-pr-description`
  (array `standard`, no lint)
- `agent-system/extensions/git/context/contracts/slice-pr-body-contract.md` — Created: the
  pull-request body file's path convention, per-field source table, write-once guarantee,
  mechanical-assembly guarantee, and degrade path, relocated from
  `scripts/slice-series.sh`'s own header comment rather than authoring new judgment
- `agent-system/extensions/git/manifest.json` — added the new context file to
  `provides.context`, plus `documentation.slice-pr-body`
- `agent-system/extensions/git/index-entries.json` — added the matching registration entry
- `agent-system/extensions/git/README.md` — added the new contract to the context-contract list
- `agent-system/extensions/core/docs/guides/creating-extensions.md` — replaced the fictional
  `books` worked example (citing two files that never existed) with two real declarations
  copied verbatim from the `logos` (real standard + real deployed blocking lint) and `lean`
  (real standard, deliberately no lint) manifests
- `specs/929_declare_each_extensions_documentation_layers_in_it/records/registry-verification.md`
  — Created: the recorded post-redeploy registry listing and gate comparison
- A regenerated `.claude/` tree and `.claude-extensions.json` (Phase 4's redeploy)

## Decisions

- `git`'s missing standard was closed by authoring one document (relocating
  `ss_write_pr_body_if_absent`'s own existing specification) rather than leaving the layer
  undeclared, per the plan's own `## Decisions` roster.
- `present` and `cslib` were included even though both are unloaded in this repository: both
  cite standards verified to exist, and the task's own DONE WHEN says *every* extension that
  owns a layer declares it.
- Core's five generic structural layers were not replicated per-extension; `check-extension-docs.sh`
  already enforces them uniformly, independent of any manifest declaration.
- `sapience`'s non-default `trigger` was excluded (no sapience document states the
  reconciliation obligation it would express) and recorded as a follow-up for `/roadmap`.

## Plan Deviations

- None (implementation followed plan). The only correction during execution was an exploratory
  mis-invocation of `verify-touched.sh` against Phase 3 (declared tier `prose`, not `full`) that
  produced a stray `records/full-sweep-owed.jsonl` entry; this was recorded as a non-blocking
  issue and Phase 3 was discharged via its own declared `verify-deploy.sh --skip-slow
  --only-gate 3,4` criterion instead. No phase task was skipped or altered.

## Verification

- Build: N/A (manifest/markdown declarations only, no executable surface changed)
- Tests: Passed — `check-extension-docs.sh` exit 0 (0 `documentation.*` findings, 0 drift FAILs,
  improved from the recorded baseline of 4 drift FAILs); `check-task-references.sh` exit 0 (0
  occurrences, improved from the recorded baseline of 1); `verify-deploy.sh` (unfiltered) exit 0
  with 43 checks, 0 failures at redeploy; the scoped `verify-touched.sh` touched-path check over
  `.claude-extensions.json` — 49 suites, 49 passed, 0 failed, 0 owed
- Files verified: Yes — all eleven edited `manifest.json` files parse; every cited `standard`
  path and `lint` basename resolves; `doc_layers_resolve` lists exactly the expected
  loaded-subset (9 names: core + 8 loaded declaring extensions) and full (12 names) registries

## Impacts

- `scripts/check-extension-docs.sh`'s documentation-layer validation (Rule Y) now has thirteen
  real declarations to validate across these eleven extensions, instead of zero.
- A consumer repository loading a subset of these extensions now sees exactly that subset's
  documentation layers (plus core's) in its deployed registry — the mechanism this task exists
  to exercise.
- `docs/guides/creating-extensions.md`'s worked example is now independently verifiable rather
  than fictional.

## Follow-ups

- The documentation-layer ownership boundary test (the "owns a prose deliverable's presentation
  quality" test implicit in `typst`'s scope-claim versus `latex`'s scope-disclaimer) is excluded
  from this task's scope (declarations only) and recorded as a follow-up for `/roadmap`.
- `sapience`'s non-default `trigger` relationship is excluded until a sapience document actually
  states the reconciliation obligation it would express.

## References

- `specs/929_declare_each_extensions_documentation_layers_in_it/reports/01_declare_extension_documentation_layers.md`
- `specs/929_declare_each_extensions_documentation_layers_in_it/plans/01_declare-extension-documentation-layers.md`
- `specs/929_declare_each_extensions_documentation_layers_in_it/records/registry-verification.md`
