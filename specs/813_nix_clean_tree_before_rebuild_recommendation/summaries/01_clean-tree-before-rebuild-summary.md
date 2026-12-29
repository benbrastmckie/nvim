# Implementation Summary: Recommend a Clean Git Tree Before a NixOS Rebuild

- **Task**: 813 - Make the nix extension recommend a clean git tree before a NixOS rebuild
- **Status**: [COMPLETED]
- **Started**: 2026-12-29T06:48:00Z
- **Completed**: 2026-12-29T07:12:00Z
- **Effort**: ~3 hours (matches plan estimate)
- **Dependencies**: None
- **Artifacts**: plans/01_clean-tree-before-rebuild.md, records/01-probe-transcript.md, records/02-recurring-cost-measurement.md, records/full-sweep-owed.jsonl
- **Standards**: status-markers.md, artifact-management.md, tasks.md, summary-format.md

## Overview

Landed a clean-git-tree recommendation at all four candidate sites in the nix extension's source
store (two guides, the auto-loaded rule file, and the per-dispatch preflight hook), then
redeployed and confirmed the guidance reproduces in the regenerated `.claude/` tree. Phase 1
empirically verified the task description's GROUNDING claims before writing any content, and
corrected two of them against what the probes actually showed.

## What Changed

- `agent-system/extensions/nix/context/project/nix/tools/nixos-rebuild-guide.md` — new "Before
  You Rebuild: Commit or Stage First" section ahead of `## Flake Usage`.
- `agent-system/extensions/nix/context/project/nix/tools/home-manager-guide.md` — parallel
  section ahead of `## Commands`, cross-referencing the rebuild guide rather than duplicating it.
- `agent-system/extensions/nix/rules/nix.md` — new "Clean Tree Before a Rebuild" subsection under
  `## Testing and Verification`, immediately before `### The Gate` (auto-loaded on any `.nix`
  touch via its `paths: **/*.nix` frontmatter).
- `agent-system/extensions/nix/scripts/nix-preflight.sh` — one new non-fatal check: when `.git`
  and `flake.nix` both exist, `git status --porcelain -- '*.nix' 'flake.lock'` and on any output
  emit a `[nix-preflight] NOTE:` line naming the files and recommending a commit, never
  incrementing `warnings` or failing.
- `agent-system/extensions/nix/index-entries.json` — `line_count` corrected for both guides
  (211→241, 245→265) via the narrowed `generate-context-line-counts.sh --write --only` form.
- `agent-system/extensions/nix/EXTENSION.md` — both guide one-liners (lines 29-30) extended with
  a "clean-tree check before rebuild" mention; the `index-entries.json` summaries needed no
  change (already generic enough).

## Decisions

- Corrected the task description's "fails confusingly, or ... reports success while omitting the
  change" framing of a never-tracked `.nix` file: empirically (Phase 1 probes against a scratch
  flake, Nix 2.34.9) both `nix flake check` and `nixos-rebuild build --flake` fail immediately
  with `exit 1` and a specific, actionable error naming the untracked path and the `git add` fix
  — loud, not silent. Confirmed identical behavior for `home-manager build --flake`.
- Narrowed the risk claim to files that were **never** `git add`ed: a tracked file's unstaged
  edits are evaluated correctly (Nix copies the current working-tree content of tracked files
  regardless of staging state), so the landed guidance does not overclaim risk on ordinary WIP
  edits to already-tracked files.
- The one genuinely silent cost is `system.configurationRevision`: on a dirty tree `self.rev` is
  simply absent (no error) and a `self.rev or "unknown"` pattern degrades to the literal string
  `"unknown"`, losing the revision marker with no diagnostic. This is the recommendation's
  strongest motivating case and is stated as such.
- The hard constraint — recommend and offer, never commit autonomously — is stated verbatim (or
  its exact equivalent) at every one of the four landed sites.

## Plan Deviations

- None (implementation followed plan). One operational mistake occurred and is logged in the
  task's `issues.jsonl` (not a plan deviation): Phase 3's `verify-touched.sh` invocation was run
  once without the dispatch's required `--task-dir` flag before being corrected, causing the
  declared OWED fallback suite set to run twice instead of once (the second run was reaped
  mid-sweep by the harness's background-process lifecycle before completing a second time). The
  durable `records/full-sweep-owed.jsonl` record is correct and complete regardless; no further
  full-sweep re-run was attempted.

## Verification

- Phase 1: the narrowed 11-suite `run-all.sh --only` set passed; `verify-deploy.sh --skip-slow
  --only-gate 3,4` passed; `generate-context-line-counts.sh --check` reported no drift for the
  two guide entries.
- Phase 2: `shellcheck` on `nix-preflight.sh` clean; six-condition probe confirmed `exit 0`
  throughout with the three pre-existing verdict lines byte-identical; `verify-deploy.sh
  --skip-slow --only-gate 3,4`'s one failure was isolated (via a direct `check-extension-docs.sh`
  call) to exactly the two deployed-vs-source drift findings the plan defers to Phase 3 — no
  other finding.
- Phase 3: `deploy-headless.sh` completed with 43 checks passed (`RESULT=landed_verify_clean`);
  all four deployed surfaces (both guides, `rules/nix.md`, `nix-preflight.sh`) reproduce the new
  content; `.claude/context/index.json` carries the corrected `line_count` values; the original
  gap grep now matches; `check-extension-docs.sh` reports `[nix] OK` and
  `generate-context-line-counts.sh --check` reports 0 mismatch for nix — the deployed-vs-source
  drift gate deferred from Phases 1 and 2 is discharged. The scoped touched-path check
  (`verify-touched.sh --task-dir ... <6 paths>`) resolved 11 suites selected, 0 project gates, 4
  owed (recorded durably), 0 no-suite-by-class, `exit 0`. The full gate set remains deferred to
  the batch-level orchestration close, per the dispatch's Batch Gate Deferral directive.

## Notes

- Probe transcripts: `records/01-probe-transcript.md` (untracked-file and
  `configurationRevision` claims, NixOS and home-manager). Recurring-cost measurement:
  `records/02-recurring-cost-measurement.md` (`rules/nix.md` +1138 bytes; `nix-preflight.sh`
  timing unchanged at ~5ms/run in this flake-less repository; six-condition probe table).
- `agents/nix-implementation-agent.md` stayed out of scope per the task description, deferred
  behind the bounded-wait agent-contract rewrite.

## Impacts

- Any agent working on a `.nix` file in a consuming repository now sees the clean-tree
  recommendation via `rules/nix.md`'s auto-load, and any `research`/`plan`/`implement` dispatch
  in a nix-task repository with both `.git` and `flake.nix` sees the preflight NOTE when a `.nix`
  or `flake.lock` file is untracked or modified.
- `EXTENSION.md`'s Context list entries for both guides now mention the clean-tree check,
  slightly widening what a reader scanning that list learns without opening either file.

## Follow-ups

- None required by this task's DONE WHEN bar. A possible future follow-up (explicitly deferred,
  not part of this task): extending `agents/nix-implementation-agent.md` itself with the
  recommendation, ordered after the bounded-wait agent-contract rewrite the task description
  names.

## References

- Plan: `specs/813_nix_clean_tree_before_rebuild_recommendation/plans/01_clean-tree-before-rebuild.md`
- Probe transcript: `specs/813_nix_clean_tree_before_rebuild_recommendation/records/01-probe-transcript.md`
- Recurring cost measurement: `specs/813_nix_clean_tree_before_rebuild_recommendation/records/02-recurring-cost-measurement.md`
- Owed record: `specs/813_nix_clean_tree_before_rebuild_recommendation/records/full-sweep-owed.jsonl`
