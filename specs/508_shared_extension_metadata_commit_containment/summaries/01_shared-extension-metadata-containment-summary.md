# Implementation Summary: Task #508

- **Task**: 508 - Where shared extension metadata (`index-entries.json`) belongs in the Containment model, and how the repo-wide `--write` sync tools stop sweeping a concurrent sibling's unrelated entries into one task's commit
- **Status**: [COMPLETED]
- **Started**: 2026-12-02T18:38:17Z
- **Completed**: 2026-12-02T21:48:00Z
- **Effort**: ~3.5 hours
- **Dependencies**: manifest_registration_dropped_from_phase_commit (landed; ruling honored)
- **Artifacts**: plans/01_shared-extension-metadata-containment.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Landed both halves of the shared-extension-metadata containment record across seven phases. Half
(1) widened the engine-written-state allowlist library so every extension's `index-entries.json`
is admitted at all three Containment sites with no site edit required, and amended the library's
admission bar so the new members are not governed by a criterion that would otherwise forbid
them. Half (2) gave both repo-wide `--write` sync tools (`generate-context-line-counts.sh`,
`sync-manifest-scripts.sh`) an entry-level `--only` narrowing mode, so a per-task invocation can
no longer rewrite, stage, or sweep a concurrent sibling's unrelated drift into one commit, while
the unnarrowed whole-corpus `--write` and the whole-corpus `--check` both stay available and
unchanged.

## What Changed

- `agent-system/extensions/core/scripts/lib/engine-written-state-paths-lib.sh` — widened
  `engine_written_state_paths()` from 3 to 27 literal members (one
  `agent-system/extensions/<ext>/index-entries.json` per extension); amended the admission-bar
  criterion (b) with a two-sense "declarable" carve-out; added `manifest.json` to the
  rejected-candidates list; added a staleness note for future extension authors.
- `agent-system/extensions/core/scripts/tests/test-engine-written-state-paths-lib.sh` — count
  assertion updated 3→27; added three representative-membership cases; added a `manifest.json`
  membership-creep tripwire.
- `agent-system/extensions/core/scripts/generate-context-line-counts.sh` — restructured argument
  parsing into a `while` loop; added `--write --only PATH[,PATH...]` entry-level narrowing with
  refuse-on-malformed (five conditions); `--check` stays whole-corpus and unconditionally refuses
  `--only`.
- `agent-system/extensions/core/scripts/tests/test-generate-context-line-counts.sh` — new file,
  this script's first dedicated suite (22 assertions).
- `agent-system/extensions/core/scripts/sync-manifest-scripts.sh` — same `--only` narrowing
  convention, filtering which missing entries `_sync_rewrite_scripts_array` inserts while leaving
  the `git ls-files`/`jq` diff and `--check` whole-corpus.
- `agent-system/extensions/core/scripts/tests/test-manifest-scripts-sync.sh` — added a second
  fixture extension and 22 new narrowing assertions.
- `agent-system/extensions/core/manifest.json` — registered the new suite in `provides.scripts`
  via a narrowed `sync-manifest-scripts.sh --write --only` call (single-line, alphabetically
  positioned).
- `agent-system/extensions/core/docs/guides/creating-extensions.md` — documented the
  new-extension registration obligation for `engine-written-state-paths-lib.sh`.

## Decisions

- Ruling (1a) adopted as the research report recommended: widen the library rather than route
  through a different mechanism, since all three Containment sites already source it with zero
  per-site logic.
- `--only` resolves against `EXT_GIT_ROOT` (defaults to `REPO_ROOT`) in `sync-manifest-scripts.sh`
  and `REPO_ROOT` directly in `generate-context-line-counts.sh`, matching each script's own
  existing base-path convention rather than inventing a third one.
- `manifest.json` stays deliberately excluded from the allowlist (a different, already-landed
  mechanism admits it); this was re-asserted as a tripwire test, not merely prose.

## Plan Deviations

- **Phase 6**: the plan's literal "exits 0" criterion for `verify-deploy.sh --skip-slow --only-gate 3,4`
  did not hold when run at that point in the wave ordering — gate 3 (doc-lint) failed solely on a
  Phase 5 deployed-vs-source drift residual (`test-manifest-scripts-sync.sh`) already deferred to
  Phase 7's redeploy in Phase 5's own notes. Phase 6's own edit was independently confirmed clean
  (diff read-through, task-reference/record-versioning lints). Recorded via `issue-record.sh`.
- No other deviations; all other phases followed the plan as written.

## Verification

- Build: N/A (bash/JSON, no build step)
- Tests: Passed — `test-engine-written-state-paths-lib.sh` (14/14), `test-generate-context-line-counts.sh`
  (22/22, new suite), `test-manifest-scripts-sync.sh` (37/37) — all re-verified against the
  redeployed tree in Phase 7
- Files verified: Yes — `generate-context-line-counts.sh --check` (604/604 exact) and
  `sync-manifest-scripts.sh --check` (0 missing, 0 absent across all extensions) both green
  against the real redeployed tree
- Deploy: `deploy-headless.sh` landed clean (42 checks, 0 failures,
  `RESULT=landed_verify_clean`); no foreign `index-entries.json` modification appeared from the
  whole-corpus `line_count` auto-repair

## Impacts

- Every future task that edits a context file now has its extension's `index-entries.json`
  `line_count` correction admitted at all three Containment sites, closing the recurring
  drop-as-scope-excursion defect the originating batch's eleven citations described.
- A future task invoking `generate-context-line-counts.sh --write --only` or
  `sync-manifest-scripts.sh --write --only` with its own touched paths can no longer sweep a
  concurrent sibling's unrelated drift into its own commit — the provenance hazard half (2)
  targets.
- Two follow-up records remain genuinely open and are NOT scheduled by this task (out of
  territory, recorded via `issue-record.sh` at plan time): the stale three-member statement in
  `context/standards/git-staging-scope.md`, and narrowing `deploy-headless.sh`'s own whole-corpus
  `--write` call site.

## Follow-ups

- During verification, two different wide (`verify-touched.sh`) batch selections each surfaced
  two suites with transient `(NEW)` failures that both reproduced as clean passes when re-run in
  isolation immediately afterward (`test-lint-agent-contracts.sh`,
  `test-verify-deploy-gate-selection.sh` in Phase 3; `test-orchestrate-recover-outcome.sh`,
  `test-stall-reprompt-wiring.sh` in Phase 7). None of the four suites has any relationship to
  this task's own touched files; all four were recorded via `issue-record.sh` as load-induced
  flakiness from concurrent `/orchestrate` sibling batches sharing one machine, not a regression.
- `check-record-versioning.sh` reports a handful of ADVISORY (non-blocking, not currently wired
  into any gate) findings on ordinary English uses of "previously"/"previously-last" describing
  an array's structural position, in files this task touched (three of the four occurrences are
  pre-existing text unchanged from the starting commit). No action taken: 0 BLOCKING findings
  everywhere, and no enforcement gate currently consumes this check.
- Phase 3's new suite (`test-generate-context-line-counts.sh`) was initially created without the
  executable bit (both source-store and already-deployed copies); found and fixed during Phase
  5's verification, folded into that phase's own commit.

## References

- Plan: `specs/508_shared_extension_metadata_commit_containment/plans/01_shared-extension-metadata-containment.md`
- Research report: `specs/508_shared_extension_metadata_commit_containment/reports/01_shared-extension-metadata-containment.md`
- Phase handoffs: `specs/508_shared_extension_metadata_commit_containment/handoffs/phase-{1,2,3,4,5,6}-handoff-*.md`
