# Implementation Summary: Durable Lean Authorship Attribution Rule

- **Task**: 734 - Durable lean authorship attribution rule
- **Status**: [COMPLETED]
- **Started**: 2026-11-26T00:00:00Z
- **Completed**: 2026-11-26T01:35:00Z
- **Effort**: ~1.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_authorship-attribution-rule.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Added a third `**/*.lean`-scoped rule, `authorship-attribution.md`, to the lean extension's
source store, stating the copyright-header `Authors:` maintenance convention (threshold stated
inline, placeholder-only header examples) and registered it in `manifest.json`'s
`provides.rules` array so the manifest-driven descriptor copier actually deploys it. Corrected
`EXTENSION.md`'s Rules summary line, which had asserted only two rules existed. Mechanically
confirmed the rule names no human, repository, or copyright holder, and that a real headless
deploy into a throwaway scratch repository lands the file byte-for-byte.

## What Changed

- `agent-system/extensions/lean/rules/authorship-attribution.md` (new) — the rule: `## Path
  Pattern`, `## Core Principle`, `## When an Edit Earns an Attribution` (inline threshold: earns
  on a declaration/proof/docstring-substance edit; does not earn on an import edit, mechanical
  rename, lint/whitespace repair, typo fix, generated-file regen, or someone else's PR merge),
  `## How to Update the Line`, `## Example`. All person/org slots use `<Original Author>` /
  `<Contributor>` / `<Year>` placeholders.
- `agent-system/extensions/lean/manifest.json` — `provides.rules` now
  `["lean4.md", "plan-compliance.md", "authorship-attribution.md"]`.
- `agent-system/extensions/lean/EXTENSION.md` — Rules summary line corrected from "Rules (both
  apply to `**/*.lean`)" to "Rules (all apply to `**/*.lean`)", naming all three files.

## Decisions

- Followed the plan's drafted content verbatim; no new drafting decisions were made during
  implementation.

## Plan Deviations

- **Phase 3, tasks 3.4/3.5** altered: the plan's own Scope Hypothesis flagged, as a live
  possibility rather than an established fact, that a fresh `git init` + `--minimal-init`
  scratch target might activate no lean extension by default. This occurred — the default
  deploy activates only `core` — so the stated fallback was applied: the lean extension was
  loaded explicitly into the scratch target via the same `manager.load('lean', {force=true,
  project_dir=TARGET})` Lua call `deploy-headless.sh` itself uses to bootstrap `core`, invoked
  directly through `nvim --headless --clean --cmd "set rtp+=<source-repo>"`. Byte-for-byte
  parity (`cmp -s`) was then confirmed on the first attempt.

## Verification

- Build: N/A (markdown + JSON only; no compiled surface).
- Tests:
  - Phase 1: `bash agent-system/extensions/core/scripts/check-extension-docs.sh` exits 0, no
    FAIL naming `rules/authorship-attribution.md`. `jq -r '.provides.rules[]'
    agent-system/extensions/lean/manifest.json` lists all three rule files. `verify-touched.sh`
    over the two Phase-1 files: 40/41-equivalent (40 selected via --only + 98 via the OWED
    fallback) all passed except `test-gate-cache-equivalence.sh`, which timed out at its own
    600s per-suite bound — confirmed via two independent standalone re-runs to be a pre-existing,
    unrelated failure (the suite covers gate-cache equivalence logic, not lean rules or
    manifests).
  - Phase 2: `verify-touched.sh` over `EXTENSION.md` alone: 3/3 passed, exit 0.
  - Phase 3: name-leak grep over the rule file returns only markdown headings and
    angle-bracketed placeholders — no human name, repository, or copyright holder anywhere,
    including inside the fenced example blocks. Scratch-repo deploy landed
    `.claude/rules/authorship-attribution.md` byte-for-byte identical to the source (after the
    Scope Hypothesis fallback). Combined 3-file `verify-touched.sh`: 40 passed / 1 failed (1
    expected, 0 NEW per `run-all.sh`'s own accounting) plus a companion 98/98-passing
    OWED-fallback battery.
  - The complete gate set is deferred to the once-per-invocation batch gate stage per this
    dispatch's Batch Gate Deferral directive; each phase instead ran the narrowed
    `verify-touched.sh` check named in its own Tier Justification.
- Files verified: Yes (all three files confirmed present/correct by direct read and grep after
  each edit).

## Impacts

- Every repository that loads the lean extension now receives, mid-dispatch, an in-context rule
  governing how an implementation agent maintains a `.lean` file's `Authors:` line — closing the
  gap the research report identified (the existing convention previously reached only one
  working copy via an untracked, gitignored local file).

## Follow-ups

- None. The task's SCOPE BOUNDARY explicitly excludes a gate script, a waiver-baseline
  mechanism, and any per-repository contributor list; those remain per-repository concerns.
- A pre-existing, unrelated gap was observed and is noted for awareness only (no action taken,
  out of this task's scope): a fresh `--minimal-init` scratch target's `specs/.gitignore` lacks
  the managed ephemeral-file-tracking block until `init-specs.sh` is run there, which makes
  `check-runtime-file-tracking.sh` FAIL on any such fresh target regardless of this task's
  files.

## References

- Plan: `specs/734_durable_lean_authorship_attribution_rule/plans/01_authorship-attribution-rule.md`
- Report: `specs/734_durable_lean_authorship_attribution_rule/reports/01_lean_authorship_attribution_rule.md`
- Phase handoffs: `specs/734_durable_lean_authorship_attribution_rule/handoffs/`
