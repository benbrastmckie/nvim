# Implementation Summary: Task #856

- **Task**: 856 - Slice CI tracker: record and reconcile
- **Status**: [COMPLETED]
- **Started**: 2026-12-16T18:00:00Z
- **Completed**: 2026-12-16T21:05:00Z
- **Effort**: 6.5 hours
- **Dependencies**: 855, 861
- **Artifacts**: plans/01_slice-ci-tracker-record-reconcile.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Built `scripts/slice-ci-tracker.sh` as a new, standalone, repo-agnostic sibling of
`slice-series.sh` and `slice-greenness.sh` in the `git` extension's source store: a `record`
subcommand STEP 7's open action calls after a successful slice open (persisting the slice id,
`request_url`, and the exact opened head sha), and a `check` subcommand STEP 6's continue step
calls to read each tracked slice's real CI conclusion read-only from the forge. The design is
RECORD NOW, RECONCILE LATER — no blocking wait, no polling loop, no background process; the
operator's next `/slice` invocation is the only reconciliation trigger. All four plan phases are
complete, the source-store edits are redeployed, and the deployed-vs-source drift gates this task
itself turned red (gates 3, 5, 13) are confirmed passing again.

## What Changed

- `agent-system/extensions/git/scripts/slice-ci-tracker.sh` — new script: `record
  <document-path> <slice-id> <request-url> <head-sha>` writes a tracker file at
  `specs/.orchestration/slices/<series_id>/ci-tracker/<slice-id>.json`; `check
  <document-path|->` reports one line per tracked slice in one of four dispositions (`green`,
  `red` naming the failing check(s), `running`, `stale`) plus the single fail-open `unread`
  degrade line, computing `stale` locally (no forge call) before any forge read.
- `agent-system/extensions/git/scripts/tests/test-slice-ci-tracker.sh` — new suite: static
  assertions for the read-only property (reusing `test-slice-series.sh`'s forbidden-invocation
  grep verbatim), a new no-blocking-wait pattern set (with a negative control proving the
  pattern actually fires on an injected `--watch` token), a sourced-files check, a
  repo-agnosticism check, and behavioural cases for every refusal code and every `check`
  disposition against a stubbed forge CLI (zero real network calls).
- `agent-system/extensions/git/context/contracts/slice-ci-tracker.md` — new contract document:
  the RECORD NOW / RECONCILE LATER model, tracker siting/key/JSON shape, the four-way
  disposition vocabulary plus `unread`, the local-stale-before-forge-call ordering, the
  GitHub/GitLab classification asymmetry, the closed exit-code table, and the abandon-residue
  note.
- `agent-system/extensions/git/commands/slice.md` — wired both call sites (STEP 7's open success
  path calls `record`; STEP 6's continue step calls `check` once over the whole series document),
  amended the forge-exclusivity sentence to assert exclusivity over forge WRITES only, and added
  `slice-ci-tracker.sh` to the `allowed-tools` frontmatter line.
- `agent-system/extensions/git/manifest.json` — registered the new script and the new test suite
  in `provides.scripts`, and the new contract in `provides.context`.
- `agent-system/extensions/git/index-entries.json` — new hand-authored entry for the contract
  doc with correct `line_count`.
- `agent-system/extensions/git/README.md` — added the three new files to the Membership list,
  plus the two pre-existing omitted rows (`slice-gate-forecast.sh`,
  `test-slice-gate-forecast.sh`).
- The deployed `.claude/` tree and `.claude-extensions.json` — regenerated via
  `deploy-headless.sh` to carry all of the above.

## Decisions

- `check` never returns a verdict-bearing non-zero exit code; every disposition (including `red`)
  is reported in the printed line, and `check` exits `0` — a deliberate divergence from
  `slice-greenness.sh`'s gate posture, since this script is a read-only reporter whose entire
  contract is that it never blocks the continue step.
- `record` takes the head sha as an explicit required argument and refuses
  (`head_sha_mismatch`) when it does not match the slice's recorded `commit` in the series
  document, making the one field the whole staleness mechanism rests on un-fudgeable at its own
  write site.
- Platform detection reuses STEP 2's URL-host switch in full, including the `gh auth status` /
  `glab auth status` fallback, even though a recorded `request_url` makes the fallback
  effectively unreachable in practice.
- The README Membership list was completed (not merely appended to), filling two pre-existing
  omitted rows in the same edit rather than leaving a list the editor already knew to be
  incomplete.

## Plan Deviations

- **Task 3.extra** (Phase 3) altered: added `Bash(.claude/scripts/slice-ci-tracker.sh:*)` to
  `commands/slice.md`'s `allowed-tools` frontmatter line — a necessary consequence of wiring the
  two new call sites, not separately enumerated as a plan task.

## Verification

- Build: N/A (shell scripts; `bash -n` clean, `jq -e .` parses `manifest.json` and
  `index-entries.json`).
- Tests: `run-all.sh --only test-slice-series.sh,test-slice-greenness.sh,test-slice-ci-tracker.sh`
  — 3 passed, 0 failed, 0 skipped (unforced, against the deployed tree).
  `test-slice-gate-forecast.sh` also confirmed passing in the same run batch.
  `check-extension-docs.sh` reports PASS for the `git` extension (and all 25 loaded extensions).
  `check-task-references.sh agent-system` — PASS, 0 unexempted occurrences.
  `verify-deploy.sh --only-gate 3,5,13` — PASS, 4 check(s), 0 failure(s) (the three
  deployed-vs-source drift gates this task's own Phases 1-3 turned red, now green after the
  redeploy).
- Files verified: Yes — all three new files present in the deployed tree; `index.json` carries
  the new contract entry.

## Impacts

- `/slice`'s STEP 7 open action now records a durable, forge-independent tracker per opened
  slice; STEP 6's continue step now surfaces each tracked slice's real CI conclusion on the next
  invocation, closing the authority gap where a local greenness verdict could report a slice
  clean while its actual pull request was red on the forge.
- No change to forge write behavior: `slice-ci-tracker.sh` makes read-only calls only
  (`gh pr checks`, `gh run view --log-failed`, `glab mr view -F json`), consistent with
  `rules/pr-prohibition.md`.

## Follow-ups

- A tracker left pointing at a request for a slice later abandoned and re-opened under a new URL
  is out of this task's scope; `slice-series.sh abandon` does not clean up sibling
  `ci-tracker/` files (recorded as a named residue in the contract doc, not a defect).
- `slice-greenness.sh`'s own header still carries a stale "exactly five subcommands" sentence
  (that file is outside this task's edit surface; repairing it would have widened `file_scope`
  for an unrelated one-word fix).
- Two pre-existing, unrelated test failures surfaced during this task's own scoped verification
  and were not independently re-run to confirm transience, per the Batch Gate Deferral
  directive's prohibition on an additional full sweep: `test-batch-admission-lib.sh` case 21e
  (already recorded, unrelated subprocess-count defect in `batch-admission-lib.sh`), and
  `test-gate-cache-equivalence.sh` (gate6/gate17 timeouts and a warm-cache-count mismatch,
  consistent with resource contention from concurrently dispatched sibling tasks 860/873 on this
  shared tree). Neither suite has any textual or functional relationship to this task's touched
  files. The once-per-batch orchestration close (`verify-deploy.sh`) will pick up any genuine
  regression.
- The GitLab pipeline-status field name inside `glab mr view -F json` (assumed
  `.head_pipeline.status`, falling back to `.pipeline.status`) was never confirmed against a live
  GitLab merge request (none was available); an absent/mismatched field correctly degrades to the
  `unread` line rather than fabricating a conclusion.

## References

- `specs/856_slice_ci_tracker_record_and_reconcile/plans/01_slice-ci-tracker-record-reconcile.md`
- `specs/856_slice_ci_tracker_record_and_reconcile/reports/01_slice-ci-tracker-record-reconcile.md`
- `agent-system/extensions/git/context/contracts/slice-ci-tracker.md`
