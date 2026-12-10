# Implementation Summary: Task #792

- **Task**: 792 - Give the solver cloud offload a cost model, a ledger, and a range estimate
- **Status**: [COMPLETED]
- **Started**: 2026-12-10T00:05:00Z
- **Completed**: 2026-12-10T05:20:00Z
- **Effort**: ~5 hours agent time
- **Dependencies**: 791 (cloud offload transport) - [COMPLETED]
- **Artifacts**: plans/01_cost-model-ledger-estimator.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Implemented the four pieces the research and plan called for, in dependency order: a
git-tracked price table with per-figure provenance, a cost library with staleness checking, a
ledger that annotates the cloud offload transport's existing per-machine run records with cost
and machine-load data, and an estimator that prints a labelled cost range (never a point
figure) plus a break-even comparison, both of which refuse to fabricate a number they do not
have the basis for. Registered all five new files across the solver extension's four
registration surfaces and stated the load-independent-unit position the repository already
documents, inventing none.

## What Changed

- `agent-system/extensions/solver/context/project/solver/domain/offload-pricing.json` — New
  git-tracked price table: five Hetzner shapes (CCX53 across hel1/fsn1/nbg1/sin, CCX43 hel1),
  account-level snapshot/IPv4 rates, per-location-class traffic allowances, and the
  `server_backup`/volume non-wants with their own grounds. Every entry carries its own
  `currency`/`vat_rate`/`read_at`/`source`.
- `agent-system/extensions/solver/context/project/solver/domain/offload-pricing.md` — New
  schema note: the read-the-API-not-the-page rule, the non-wants, and why the ledger is the
  only machine-readable spend record (`GET /v1/invoices`/`GET /v1/billing` both 404).
- `agent-system/extensions/solver/scripts/lib/solver-offload-cost-lib.sh` — New sourced-only
  library: `cost_table_path`, `cost_lookup_shape`, `cost_account_level_entry`,
  `cost_traffic_class_entry`, `cost_entry_is_stale` (`COST_STALENESS_THRESHOLD_DAYS=30`),
  `cost_billed_hours` (ceiling to the hour), `cost_snapshot_amortized_usd`, `cost_egress_usd`,
  `cost_rental_total_usd`. Every dollar-figure helper returns `{amount_usd, currency, vat_rate}`.
- `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` — Two additive
  helpers: `runstate_record_cost`, `runstate_record_load`, through the existing
  `_runstate_write_atomic` path, renaming/removing nothing.
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` — One load-capture call site in
  the provision step: a single `/proc/meminfo` `MemAvailable` snapshot, not a continuous trace.
- `agent-system/extensions/solver/scripts/solver-offload-ledger.sh` — New script:
  `record-cost <run_id>`, `record-load <run_id> [<bytes>]`, `view [--target X]`.
- `agent-system/extensions/solver/scripts/solver-offload-estimate.sh` — New script: labelled
  range (`ledger-spread` / `ledger-spread (same-shape, not same-target)` / `stated-spread` /
  `cannot estimate`), cold-start/snapshot/egress legs, `STALE` flagging, and a break-even
  comparison that only decides a verdict when `--local-value-per-hour` is given.
- Three new test suites (`test-solver-offload-cost.sh`, `test-solver-offload-ledger.sh`,
  `test-solver-offload-estimate.sh`) plus one fixture
  (`tests/fixtures/offload/pricing-fixture.json`); `test-solver-offload-runstate.sh` extended for
  the two new additive helpers.
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` — New
  `## Cost Model` section (pointers to all four pieces) and THE UNIT statement (z3/cvc5
  `rlimit`, non-comparable across backends, does not reach Lake-target granularity; Lake's own
  job count named as a proxy, not a resource unit).
- `agent-system/extensions/solver/README.md`, `EXTENSION.md`, `manifest.json`,
  `index-entries.json` — all five new files registered; both of `cloud-offload.md`'s own
  registration descriptions reviewed and updated to name the cost model.
- Two real closed runs on this machine, left by task 791's own real Hetzner proofs
  (`real-proof-1`, `clean-checkout-1`, both `ccx43/hel1/ControlsExpect`), annotated with real
  `cost_usd`/`price_read_at`/`price_stale`/`local_load_signal` via the ledger — outside git,
  under `${XDG_STATE_HOME:-$HOME/.local/state}/solver-offload/runs/`.

## Decisions

- The ledger is a read-and-annotate layer over `runstate`'s existing `run.json` records, never
  a second logging mechanism — only two genuinely new fields (`cost_usd`-family,
  `local_load_signal`) are added, through the same atomic-write helper every existing field
  already uses.
- `local_load_signal` is captured ONCE, at provision time, from `/proc/meminfo`'s
  `MemAvailable` — deliberately a single snapshot explaining memory pressure at run start, never
  a continuous trace this extension does not otherwise build.
- Every dollar-figure arithmetic helper in the cost library returns a JSON object carrying its
  own `currency`/`vat_rate`, not a bare number, so provenance survives the whole arithmetic
  chain into the ledger and the estimator.
- The estimator's same-shape ledger match also requires `provider` equality (a correctness fix
  beyond the plan's literal text), since a `server_type` string is not necessarily unique
  across providers.
- The estimator resolves its default `--provider` the same way every other offload script does
  (`SOLVER_OFFLOAD_PROVIDER` env var, then the shared `provider.conf` file) without sourcing an
  adapter, keeping it provider-agnostic exactly like the cost library and the ledger.
- `cannot estimate` and a price-table lookup miss are two different failure modes with two
  different exit codes: the former is a correct, honest answer (exit 0) about lacking a
  baseline; the latter (exit 1) is about lacking a price for the shape at all.

## Plan Deviations

- None in scope or approach. Two caught-and-fixed regressions (not plan deviations) occurred
  mid-implementation: the new price-table/fixture/test files, and later this task's own
  registration edits, twice re-tripped `test-solver-offload-provider-seam.sh`'s provider-name
  leak lint (a pre-existing invariant from task 791 keeping provider particulars confined to one
  adapter file). Both were fixed in-phase (fixture/test provider renamed to `stubprov`; a
  precise, documented exemption added for the two real pricing data files; the estimator's
  default-provider resolution de-hardcoded) and logged via `issue-record.sh`. All 8 solver
  offload suites are green (82 PASS, 0 failed) as a result.

## Verification

- Build: N/A (bash scripts)
- Tests: Passed — 82/82 across all 8 solver offload suites (cost, ledger, estimate, runstate,
  provider-seam, run-dryrun, fingerprint, guard)
- Files verified: Yes — `check-extension-docs.sh`, `sync-manifest-scripts.sh --check`,
  `generate-context-line-counts.sh --check` all clean for the solver extension; the scoped
  touched-path check (`verify-touched.sh`) ran 59/60 + 102/102 with the one failure
  (`test-gate-cache-equivalence.sh`, a 600s TIMEOUT) marked `(EXPECTED)` — a pre-existing
  baseline failure, 0 NEW, discharged per the baseline-relative-criteria rule. The complete gate
  set remains deferred to the once-per-batch orchestration close per this dispatch's Batch Gate
  Deferral directive.

## Impacts

- The cloud offload transport (task 791) now has a cost model: anyone running
  `solver-offload-run.sh` against a real target can subsequently annotate that run via
  `solver-offload-ledger.sh` and get a non-fabricated range/break-even from
  `solver-offload-estimate.sh` for future runs of the same or a similar target.
- The price table is the authoritative, dated record of this account's real Hetzner rates;
  future price changes are visible as `STALE` rather than silently wrong.

## Follow-ups

- None required by this task's scope. The transport itself, authorization/routing, and any
  change to the solving repository's own encoding or measurement work remain explicitly out of
  scope, per the task record's own LEFT OUT clause.

## References

- `specs/792_solver_cloud_cost_model_estimate/reports/01_cost-model-ledger-design.md`
- `specs/792_solver_cloud_cost_model_estimate/plans/01_cost-model-ledger-estimator.md`
- `specs/792_solver_cloud_cost_model_estimate/handoffs/phase-{1..5}-handoff-*.md`
- `specs/792_solver_cloud_cost_model_estimate/issues.jsonl`
