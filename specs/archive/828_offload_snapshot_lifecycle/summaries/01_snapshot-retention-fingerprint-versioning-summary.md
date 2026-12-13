# Implementation Summary: Task #828

- **Task**: 828 - Offload snapshot lifecycle
- **Status**: [COMPLETED]
- **Started**: 2026-12-12T17:01:05Z
- **Completed**: 2026-12-12T18:45:00Z
- **Effort**: ~1.75 hours
- **Dependencies**: 825 (serialization)
- **Artifacts**: plans/01_snapshot-retention-fingerprint-versioning.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Fixed two separable defects sharing `solver-offload-snapshot.sh` and its shared libraries in the
solver extension's cloud-offload transport. First, `dispose_owned_by_label`
(`lib/solver-offload-dispose-lib.sh`) was destroying every label-matched target regardless of
type, so `solver-offload-snapshot.sh --create`'s own EXIT trap deleted the warm snapshot it had
just paid a full cold build to produce; added a type-scoped exclusion so any target resolved to
type `snapshot` is reported `[RETAINED]` and never passed to `provider_destroy`, under any
classification and under dry-run alike. Second, `fingerprint_stamp` emitted a bare `fp:<hex>`
token with no record of which digest recipe produced it, so a prior widening of
`fingerprint_compute`'s input set had made every existing stamp silently unmatchable with no
diagnostic; added a `FINGERPRINT_RECIPE_VERSION`-stamped `fp:v<N>:<hex>` token, a legacy-tolerant
parse helper, and a strictly non-deciding reuse diagnostic at `solver-offload-snapshot.sh`'s
`--find`/`--create` lookup-miss sites distinguishing a recipe-version change from a repository
move.

## What Changed

- `agent-system/extensions/solver/scripts/lib/solver-offload-dispose-lib.sh` -- type-scoped
  snapshot dispose-exclusion inside `dispose_owned_by_label` (checked before the dry-run branch,
  so both real and dry-run calls share one code path), `[RETAINED]` message vocabulary mirroring
  `[DESTROYED]`'s classification wording, durable leak trace preserved for a real-call leaked
  snapshot, header documentation of the exclusion and `provider_snapshot_delete` as the
  deliberate single-id deletion path it does not touch.
- `agent-system/extensions/solver/scripts/solver-offload-snapshot.sh` -- snapshot
  intent/`id_known` run-record bookkeeping in `--create` (mirroring the existing server
  bookkeeping); new `fingerprint_reuse_diagnostic` function (uses the OPTIONAL
  `provider_snapshot_list_all`, guarded by `declare -F`, since `provider_snapshot_find` returns
  only an id, never description text); wired into `--find` on an exact-token lookup miss, and
  into `--create` via a new diagnostic-only exact-token lookup that never changes `--create`'s
  own build decision.
- `agent-system/extensions/solver/scripts/solver-offload-reap.sh` -- comments trued up to name
  the lib-side type exclusion as the mechanism actually enforcing the "reap never destroys
  snapshots" promise, rather than asserting it as a bare, previously only-incidentally-true
  claim.
- `agent-system/extensions/solver/scripts/lib/solver-offload-fingerprint-lib.sh` --
  `FINGERPRINT_RECIPE_VERSION` constant; `fingerprint_stamp` now emits `fp:v<VERSION>:<hex>`;
  new `fingerprint_parse_token` helper (legacy bare `fp:<hex>` parses as version `unversioned`,
  never a parse error); `fingerprint_matches` updated to compare via that helper so a
  recipe-version mismatch and a hash mismatch are distinguishable on stderr (both still return
  non-zero, unchanged contract).
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-dispose.sh` -- 4 new cases
  (anticipated/leak/recovered snapshot classifications plus dry-run) proving a labeled snapshot
  never reaches the stub `provider_destroy` log under any classification, and `[RETAINED]`
  prints on stdout.
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-fingerprint.sh` -- rewrote
  the pre-existing "accepts correct token" case to use a properly versioned token
  (current-version match), and added same-version hash mismatch, version mismatch, legacy bare
  token, direct `fingerprint_parse_token` unit cases, and an `fingerprint_stamp` shape check.
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` -- "Snapshot
  reporting, not snapshot reaping" and "Disposal" passages rewritten to state the type-scoped
  exclusion as the mechanical enforcement mechanism; new passage recording the `fp:v<N>:<hex>`
  shape, the `unversioned` legacy reading, and the reuse diagnostic's two outcomes.
- `agent-system/extensions/solver/README.md` -- Context Tree registration description and review
  conclusion updated for `cloud-offload.md`'s new subjects.
- `agent-system/extensions/solver/index-entries.json` -- `summary` and `line_count` updated for
  `cloud-offload.md`'s rewritten content (confirmed carried through the merged
  `.claude/context/index.json` post-redeploy).
- Whole tree redeployed via `deploy-headless.sh` (`RESULT=landed_verify_clean`, 43/43 checks).

## Decisions

- Scoped the dispose-exclusion entirely inside `dispose_owned_by_label`, keyed on the generic
  `type` string the provider contract already returns, rather than touching the provider adapter
  (sibling task 829's territory) or threading a new parameter through three call sites.
- Used `provider_snapshot_list_all` (OPTIONAL in the fourteen-function contract) for the reuse
  diagnostic's second lookup rather than `provider_snapshot_find`, since the latter returns only
  an id and the diagnostic needs the snapshot's own description text to extract its recipe
  version.
- `--create` gained a new, diagnostic-only exact-token lookup it did not previously have, gated
  so it never changes `--create`'s own unconditional build decision -- the plan's wording implied
  reusing an existing lookup, but `--create` had none to reuse.

## Plan Deviations

- None of substance. `--create`'s diagnostic required adding a lookup that did not exist there
  before (see Decisions above); this is a minimal, scope-consistent addition, not a deviation
  from the plan's intent.

## Verification

- Build: N/A (shell scripts; `bash -n` clean on every edited file)
- Tests: Passed -- `run-all.sh --only test-solver-offload-dispose.sh,test-solver-offload-fingerprint.sh,test-solver-offload-provider-seam.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-runstate.sh` green at every phase boundary (source-store and, after redeploy, deployed-tree invocations alike). `test-solver-offload-dispose.sh`: 20/20. `test-solver-offload-fingerprint.sh`: 17/17.
- Manually exercised (not a permanent fixture) all 4 `fingerprint_reuse_diagnostic` outcomes
  (version-change, hash-change, silence on empty set, silence when the adapter lacks
  `provider_snapshot_list_all`) by extracting the real function body from
  `solver-offload-snapshot.sh` and stubbing the provider seam -- all 4 correct.
- Redeploy: `RESULT=landed_verify_clean`, 43/43 checks passed, including the deployed-vs-source
  drift gate. Confirmed via direct `diff` that `cloud-offload.md` is byte-identical between
  source and deployed tree, and the merged `.claude/context/index.json` entry reflects the
  rewritten `summary`/`line_count`.
- Phase 3's scoped `verify-touched.sh --task-dir ... <9 touched paths>` narrowing (per this
  dispatch's Batch Gate Deferral directive): 30/31 selected suites passed, plus 102/102 on the
  separate OWED fallback set. The one failure, `test-gate-cache-equivalence.sh`, is a
  pre-registered EXPECTED/known-flaky timeout (`.claude/scripts/tests/known-failures.txt`,
  corroborated by an existing triage report at
  `specs/170_isolate_shell_suites_from_host_state/reports/02_corpus-triage-ledger.md`) --
  run-all.sh's own summary read "1 expected, 0 NEW" -- confirmed unrelated to this task's edit
  scope (gate-cache mechanics vs. this task's solver-extension docs/libs) and recorded
  non-blocking via `issue-record.sh`.
- Files verified: Yes -- all nine touched source-store files confirmed present and syntactically
  valid (`bash -n` for shell; `python3 -c "import json"` for the two JSON files touched).

## Impacts

- `solver-offload-snapshot.sh --create` no longer destroys its own deliverable: a warm dependency
  snapshot now survives the run that creates it.
- `solver-offload-reap.sh`'s "reap never destroys snapshots" promise is now mechanically
  enforced (via the shared disposal authority) rather than incidentally true.
- A future widening of `fingerprint_compute`'s input set (as already happened once, per the
  lib's own "WIDENED COVERAGE" header) is now diagnosable: an operator reading a lookup-miss
  diagnostic can distinguish a recipe-version change from an actual repository move.
- `solver-offload-reap.sh` and `solver-offload-run.sh` (sibling task 827/829 territory) are
  unaffected in their own call sites' behavior for non-snapshot resources -- the exclusion is
  purely additive and type-scoped.

## Follow-ups

- None required by this task. The plan's own Rollback/Contingency section records a fallback
  (an explicit caller-passed retain flag) should the type-exclusion ever prove too broad, but no
  evidence surfaced during implementation suggesting that fallback is needed.
- `test-gate-cache-equivalence.sh`'s general load-sensitivity remains tracked at its existing
  home (`specs/170_isolate_shell_suites_from_host_state/reports/02_corpus-triage-ledger.md`),
  unaffected and not expanded by this task.

## References

- Plan: `specs/828_offload_snapshot_lifecycle/plans/01_snapshot-retention-fingerprint-versioning.md`
- Research report: `specs/828_offload_snapshot_lifecycle/reports/01_snapshot-lifecycle-fingerprint-versioning.md`
- Phase handoffs: `specs/828_offload_snapshot_lifecycle/handoffs/phase-{1,2,3}-handoff-*.md`
