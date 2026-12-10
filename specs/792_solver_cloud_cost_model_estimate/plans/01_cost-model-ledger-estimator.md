# Implementation Plan: Task #792

- **Task**: 792 - Give the solver cloud offload a cost model, a ledger, and a range estimate
- **Status**: [IMPLEMENTING]
- **Effort**: 7 hours
- **Dependencies**: 791 (cloud offload transport) - [COMPLETED]
- **Research Inputs**: specs/792_solver_cloud_cost_model_estimate/reports/01_cost-model-ledger-design.md
- **Artifacts**: plans/01_cost-model-ledger-estimator.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Four things, in one dependency order: a git-tracked price table where every figure carries the
date it was read and its source; a cost library that reads it and reports staleness; a ledger
that annotates the transport's already-durable per-machine run records with cost and machine
load; and an estimator that prints a labelled range (never a point figure), names what the range
is made of, can say that it does not know, and prints a break-even comparison without inventing
a value for local time. The load-independent-unit question is answered by stating the position
this repository already documents -- no new unit is invented. Out of scope per the task record:
the transport, authorization, routing, and any change to the solving repository.

### Research Integration

`reports/01_cost-model-ledger-design.md` is adopted as-is and is why the plan has this shape:
`run.json` records already carry every ledger field except cost and load and are never deleted,
so the ledger is a read-and-annotate layer rather than a second logging mechanism; the price
table is public rate-card data belonging in the extension's tracked tree, not
`$XDG_STATE_HOME`; `patterns/resource-limits.md` already names the only genuine load-independent
unit and it does not reach Lake-target granularity; and the break-even is printable without
asserting a dollar value for local time.

### Premise Re-Validation

- Price figures, the USD / `vat_rate: 0.000000` correction, the snapshot/IPv4/traffic rates, the
  `server_backup` and volume non-wants, and the `GET /v1/invoices` + `/v1/billing` 404s:
  CONFIRMED UNCHANGED as carried from the task record (read 2026-12-09 from the account's own
  `GET /v1/pricing`). NOT re-queried live -- `hcloud` has no active token here, as the report
  recorded. Phase 1 carries each figure with its own `read_at`/`source`.
- `runstate` persistence and field set: CONFIRMED live this dispatch -- `runstate_close()` stamps
  `closed_at` and never deletes; records live at
  `${XDG_STATE_HOME:-$HOME/.local/state}/solver-offload/runs/<id>/run.json`.
- Registration surfaces: CONFIRMED live -- `provides.scripts` is a hand-maintained 17-entry
  list, `provides.context` is the single entry `project/solver`, `index-entries.json` holds 9
  entries, `README.md` carries both a script and a context table.
- NEW, correcting the report's "Generated/Derived Companion Surfaces: None identified":
  `index-entries.json`'s `line_count` IS generated, and `check-extension-docs.sh` Rule R reports
  a mismatch. Phase 5 regenerates it in-phase. A `.json` under `context/` is safe -- the
  index-orphan rule is scoped to `*.md` deliberately.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |

One chain: the table's schema before the library reading it, the library before the ledger
computing cost with it, the ledger before the estimator reading its spread, all four before
registration closes.

### Phase 1: Price Table and Its Schema Note [COMPLETED]

**Goal**: a price table in which a stale price is visible as stale rather than quietly wrong.

**Tasks**:
- [x] `offload-pricing.json`: a `shapes` array keyed `(provider, server_type, location)` with
      `hourly_usd`, `currency`, `vat_rate`, `read_at`, `source` on every entry, plus account-level
      `snapshot_price_per_gb_month_usd`, `primary_ipv4_monthly_usd`, `primary_ipv4_hourly_usd`,
      and per-location-class `included_traffic_tb` / `egress_price_per_tb_usd`. Currency and VAT
      rate are fields everywhere, never an assumption anywhere downstream. *(completed)*
- [x] Seed from the task record, each with `read_at: "2026-12-09"` and `source: "GET /v1/pricing,
      account-authenticated"`: CCX53 (32 vCPU / 128 GB) 0.8574 hel1, 1.0088 fsn1 and nbg1, 1.2332
      sin; CCX43 (16 vCPU / 64 GB) 0.4431 hel1; snapshot 0.0199/GB/month; primary IPv4 0.60/month
      and 0.0010/hour; included traffic ~55 TB EU class vs ~6.6 TB US class; extra egress 1.20/TB,
      8.30/TB sin. *(completed)*
- [x] If a Hetzner token is present, re-read `GET /v1/pricing` and overwrite with a fresh
      `read_at`. If not (expected), carry the dated figures and say in the note that they are
      carried, not re-read. *(completed: no active hcloud token this round -- "no active context
      or token" -- figures carried as dated, stated explicitly in offload-pricing.md)*
- [x] `offload-pricing.md`: the schema field by field; the read-the-API-not-the-page rule and why
      (currency, VAT rate and per-location split all came out wrong from a transcribed page); the
      non-wants with grounds (`server_backup` a flat 20% surcharge; a volume at 0.0767/GB/month,
      nearly four times snapshot storage); and that `GET /v1/invoices` and `/v1/billing` both
      404, which is what makes the ledger the only machine-readable record of actual spend.
      *(completed)*

**Timing**: 45 minutes

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` over both declared paths returns
`__FULL_SWEEP__` as its entire output (solver is not among `.claude-extensions.json`'s loaded
extensions, so no suite maps either path), so the covering check is the source-store markdown
sub-case `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4
/home/benjamin/.config/nvim` plus `jq empty` over the new JSON.

**Files to modify**:
- `agent-system/extensions/solver/context/project/solver/domain/offload-pricing.json` - new price table
- `agent-system/extensions/solver/context/project/solver/domain/offload-pricing.md` - new schema note

**Verification**:
- `jq empty` parses; every `shapes` entry has all five of `hourly_usd`, `currency`, `vat_rate`,
  `read_at`, `source` non-null.
- The named `--only-gate 3,4` run is clean for the new note.

---

### Phase 2: Cost Library [COMPLETED]

**Goal**: one place for price lookup, staleness and cost arithmetic, with a miss reported as a
miss rather than resolved into a fabricated rate.

**Tasks**:
- [x] `scripts/lib/solver-offload-cost-lib.sh`, sourced-only, following the sibling libs exactly
      (no `set -e`/`-u`/pipefail, never calls `exit`, `_cost_`-prefixed internals unset before
      return, public `cost_*` names as the contract). *(completed: no `_cost_`-prefixed globals
      defined at all -- every internal is a `local` inside a public `cost_*` function, so the
      set-u leak check passes trivially)*
- [x] API: `cost_table_path`; `cost_lookup_shape <provider> <server_type> <location>` (entry JSON
      out; nonzero and empty on a miss); `cost_entry_is_stale <entry_json> [<days>]` with the
      threshold as the named constant `COST_STALENESS_THRESHOLD_DAYS=30`, not an inline literal;
      `cost_billed_hours <wall_seconds>` rounding UP (hourly postpaid);
      `cost_snapshot_amortized_usd <gb> <days_held>`; `cost_egress_usd <gb> <location_class>`
      (zero below the included allowance); `cost_rental_total_usd <hourly> <billed_hours>
      <snapshot_share> <egress>`. Every return carries the entry's `currency` and `vat_rate`.
      *(completed)*
- [x] Fixture table plus suite: lookup hit; miss (empty, nonzero); a fresh and a stale entry
      across the threshold; the ceil boundary 3599 s -> 1 h and 3601 s -> 2 h; amortization;
      egress below and above the allowance. *(completed: 10/10 PASS)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` over all three declared paths returns
`__FULL_SWEEP__` as its entire output -- the solver extension is not loaded in this repository, so no `run-all.sh` suite covers any of them; the covering check is therefore a direct `bash` execution of this phase's own declared test script(s) under `scripts/tests/` (listed in Files to modify below), never a `run-all.sh --only` selection, which would prove nothing here.

**Files to modify**:
- `agent-system/extensions/solver/scripts/lib/solver-offload-cost-lib.sh` - new library
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-cost.sh` - new suite
- `agent-system/extensions/solver/scripts/tests/fixtures/offload/pricing-fixture.json` - new fixture

**Verification**:
- `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-cost.sh` exits 0, every
  case PASS; `bash -n` parses the library; sourcing into a `set -u` shell leaves no `_cost_*`
  names behind.

---

### Phase 3: The Ledger [COMPLETED]

**Goal**: cost and machine load on the transport's existing durable records, one view across
them, and at least one REAL offloaded run carrying both.

**Tasks**:
- [x] Two helpers in `solver-offload-runstate-lib.sh`, through `_runstate_write_atomic` as the
      existing ones do and strictly ADDITIVE in field shape (no rename, no removal, so every
      existing reader is unaffected): `runstate_record_cost <run_id> <cost_usd> <price_read_at>
      [<stale:0|1>]` writing `cost_usd`/`price_read_at`/`price_stale`, and
      `runstate_record_load <run_id> <bytes_available> [<source>]` writing `local_load_signal`.
      *(completed)*
- [x] Capture the load signal ONCE, at provision time, from `/proc/meminfo`'s `MemAvailable` (or
      `free -b`). One call site in `solver-offload-run.sh`'s provision step, with a code comment
      stating that this is deliberately one snapshot at the moment work started, NOT a continuous
      trace -- the fact it exists to explain is memory pressure at run start. *(completed)*
- [x] `scripts/solver-offload-ledger.sh`: `record-cost <run_id>` (reads the run's own
      `server_type`/`location`/`opened_at`/`closed_at`, looks the shape up, writes back the cost
      plus the price entry's `read_at` and staleness), `record-load <run_id> [<bytes>]`, and
      `view [--target X]` -- one row per run: run_id, target, server_type/location, wall seconds,
      cost, load signal, and `STALE` wherever the price entry behind the cost is stale.
      *(completed)*
- [x] Run both `record-` subcommands against at least one real CLOSED run left on this machine by
      the transport task's own real proofs, so the ledger holds a real offloaded run rather than a
      fixture. Name the run_id in the phase's commit message. *(completed: real-proof-1 and
      clean-checkout-1 both annotated with cost_usd and local_load_signal)*
- [x] Extend `test-solver-offload-runstate.sh` for the two helpers (additive round-trip,
      atomicity preserved); add `test-solver-offload-ledger.sh` for `view`, `--target`, and the
      `STALE` flag. *(completed: 12/12 and 7/7 PASS respectively. Deviation: the full suite
      re-run surfaced a real regression -- the new price-table/fixture files tripped
      test-solver-offload-provider-seam.sh's provider-name leak lint -- fixed by renaming the
      fixture/test provider to "stubprov" and adding a precise, documented exemption for the two
      real pricing data files; all 7 solver offload suites now green)*

**Timing**: 2 hours

**Depends on**: 2

**Verification Tier**: local

**Scope Hypothesis**: the report counted 16 real run directories under
`${XDG_STATE_HOME:-$HOME/.local/state}/solver-offload/runs/`, with `real-proof-1` and
`clean-checkout-1` both carrying a non-null `closed_at`. Confirm at HEAD (`find ... -name
run.json | wc -l`, then `jq -r 'select(.closed_at != null) | .run_id'` across them) before
choosing the run to annotate; if neither named run survives, annotate any run with a non-null
`closed_at`, and if none exists, report the DONE WHEN clause "the ledger records a real offloaded
run" as blocked rather than annotating a fabricated record.

**Tier Justification**: `suite_selection_select` over all five declared paths returns
`__FULL_SWEEP__` as its entire output -- the solver extension is not loaded in this repository, so no `run-all.sh` suite covers any of them; the covering check is therefore a direct `bash` execution of this phase's own declared test script(s) under `scripts/tests/` (listed in Files to modify below), never a `run-all.sh --only` selection, which would prove nothing here.

**Files to modify**:
- `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` - two additive helpers
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - one load-capture call site
- `agent-system/extensions/solver/scripts/solver-offload-ledger.sh` - new ledger script
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` - extend
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-ledger.sh` - new suite

**Verification**:
- `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` and
  `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-ledger.sh` both exit 0;
  the two pre-existing offload suites
  (`test-solver-offload-run-dryrun.sh`, `test-solver-offload-provider-seam.sh`) still exit 0,
  since the new fields are additive.
- `view` prints a row for the annotated real run with a non-null cost and load signal, and `jq`
  confirms both fields in that run's own `run.json`.

---

### Phase 4: Estimator and Break-Even [COMPLETED]

**Goal**: a range that names its sources, can say that it does not know, and a break-even
comparison printable for any target without inventing a value for local time.

**Tasks**:
- [x] `scripts/solver-offload-estimate.sh --target <name> [--server-type S] [--location L]
      [--snapshot-absent|--snapshot-stale] [--local-value-per-hour N]`. *(completed; also takes
      --provider, --location-class, --snapshot-gb, --snapshot-days-held, --egress-gb,
      --baseline-wall-seconds)*
- [x] A RANGE, never a point figure, with the basis labelled on the output itself:
      `ledger-spread` when the exact target has prior closed runs; `ledger-spread (same-shape,
      not same-target)` when only the same server_type/location does, so the caller sees which
      basis was used; `stated-spread` otherwise, applying the measured 20-60% load-driven
      slowdown to whatever single baseline wall time is available; and an explicit `cannot
      estimate: no ledger history and no applicable measured spread for this target` when no
      basis applies. No fabricated number in any branch. *(completed)*
- [x] The cold-start leg when the warm image is absent or its fingerprint is stale (the measured
      ~1000-1100 s cold dependency build), and always the snapshot-storage and egress legs even
      though both are small. *(completed)*
- [x] `STALE (read_at YYYY-MM-DD, threshold N days)` beside any figure derived from a stale price
      entry, rather than using it silently. *(completed)*
- [x] Break-even: the rental-side total (hourly rate at billed-hour granularity, plus the
      amortized snapshot share, plus egress) against the ledger's own locally-measured wall time
      for the same target. Apply `--local-value-per-hour` when given; when NOT given print both
      sides and state plainly that the comparison is not being decided -- never default to zero,
      which would always resolve in the rental's favor. Cite the task record's "derive the
      break-even rather than assert it" in the help text. *(completed -- usage text quotes this
      verbatim)*
- [x] `test-solver-offload-estimate.sh`: all three bases, the cannot-estimate path, the
      stale-price path, cold-start included and excluded, break-even with and without
      `--local-value-per-hour`. *(completed: 8/8 PASS)*

**Timing**: 2 hours

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` over both declared paths returns
`__FULL_SWEEP__` as its entire output -- the solver extension is not loaded in this repository, so no `run-all.sh` suite covers any of them; the covering check is therefore a direct `bash` execution of this phase's own declared test script(s) under `scripts/tests/` (listed in Files to modify below), never a `run-all.sh --only` selection, which would prove nothing here.

**Files to modify**:
- `agent-system/extensions/solver/scripts/solver-offload-estimate.sh` - new estimator
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-estimate.sh` - new suite

**Verification**:
- `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-estimate.sh` exits 0.
- Live against the ledger: a labelled range prints for the target annotated in Phase 3 (history)
  and for a target name with none (stated-spread or cannot-estimate), and break-even prints for
  both.

---

### Phase 5: The Unit, Registration, and Closing Verification [COMPLETED]

**Goal**: state the unit position in the domain note, register every new file, correct the
generated surface this phase's own edits move, and close.

**Tasks**:
- [x] Extend `cloud-offload.md` with a `## Cost Model` section: pointers to the table, library,
      ledger and estimator; and THE UNIT stated plainly -- the estimate tightens only when a
      load-independent unit is available; that unit is z3's `rlimit` and cvc5's
      `rlimit`/`rlimit-per` where the host exposes them (`patterns/resource-limits.md`,
      explicitly non-comparable across backends and only loosely correlated with wall time even
      within one); it does NOT reach this transport's Lake-target granularity, because cvc5 is
      linked into the Lean process and no separate solver process exists to query; and the only
      already-measured deterministic proxy at that granularity is Lake's own job count, named as
      a proxy, not a resource unit. Invent no new unit. *(completed)*
- [x] Review BOTH of `cloud-offload.md`'s registration descriptions against its new content and
      record a stated conclusion for EACH -- its `README.md` context-table row and its
      `index-entries.json` `summary` field. Update either where the new section makes the
      existing description incomplete; state "no change required" explicitly where it does not.
      Neither is assumed stable. *(completed: BOTH updated to name the cost model -- the
      existing summaries described the transport but not what this task adds, so neither
      qualified for "no change required")*
- [x] Register the new files: `manifest.json` `provides.scripts` gains the cost library, ledger,
      estimator, three new test files and the new fixture (`provides.context` stays the single
      `project/solver` entry -- confirm, do not add); `README.md` gains the script rows and a
      context row for `offload-pricing.md`; `EXTENSION.md` updated to match;
      `index-entries.json` gains an entry for `project/solver/domain/offload-pricing.md` with
      `load_when`, `summary`, `keywords`, `topics` in the existing entries' shape. *(completed;
      provides.context confirmed unchanged at the single project/solver entry)*
- [x] Regenerate the coupled generated surface IN THIS PHASE -- `line_count` derives from each
      note's own length and Rule R reports a mismatch, so the drift these edits create is
      corrected here, not deferred: `bash
      agent-system/extensions/core/scripts/generate-context-line-counts.sh --write --only
      agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md,agent-system/extensions/solver/context/project/solver/domain/offload-pricing.md`
      (the narrowed `--only` form, so no sibling's drift is swept in; confirm the expected path
      spelling against that script's own `--only` contract first). *(completed via the
      deployed-tree copy, `.claude/scripts/generate-context-line-counts.sh`, with the same
      `--only` paths -- the source-store copy refuses to run outside a deployed tree; both line
      counts regenerated exactly: cloud-offload.md 141->181, offload-pricing.md 0->67)*
- [x] Walk the task record's five DONE WHEN clauses one by one and state the evidence for each,
      or state which is not met and why. *(completed -- see "DONE WHEN Walkthrough" below)*

**Deviation (two caught-and-fixed regressions, not plan deviations)**: this phase's own
registration edits (an `index-entries.json` keyword literally `"hetzner"`, and
`solver-offload-estimate.sh`'s hardcoded `PROVIDER="hetzner"` default) re-tripped
`test-solver-offload-provider-seam.sh`'s provider-name leak lint. Fixed by replacing the keyword
with `"rate-card"` and by making the estimator resolve its default provider the same way every
other offload script does (`SOLVER_OFFLOAD_PROVIDER` env var, then the shared `provider.conf`
file via `solver_offload_provider_config_path()`) without sourcing an adapter. All 8 solver
offload suites green afterward (82 PASS, 0 failed). Logged via `issue-record.sh`.

#### DONE WHEN Walkthrough

1. **"the ledger records a real offloaded run"** -- MET. `real-proof-1` and `clean-checkout-1`
   (both `ccx43/hel1/ControlsExpect`, real closed Hetzner runs left by task 791's own proofs) now
   carry `cost_usd`/`price_read_at`/`price_stale`/`local_load_signal` in their own `run.json`,
   written via `solver-offload-ledger.sh record-cost`/`record-load` (Phase 3).
2. **"the estimator prints a range with its sources named for a target with history and for one
   without"** -- MET. `--target ControlsExpect` prints `Range basis: ledger-spread` with a
   `$0.4431-$0.4431` range (live, against the real ledger); `--target TotallyUnknownTarget
   --server-type ccx53 --location sin` prints the honest `cannot estimate: no ledger history and
   no applicable measured spread for this target` (live). All four bases (ledger-spread,
   same-shape, stated-spread, cannot-estimate) are additionally covered by
   `test-solver-offload-estimate.sh` (8/8 PASS).
3. **"a stale price is reported as stale rather than used"** -- MET. `cost_entry_is_stale`
   (10/10 PASS in `test-solver-offload-cost.sh`) and the estimator's own STALE-path test (`view`
   and the estimator both flag `STALE (read_at YYYY-MM-DD, threshold 30 days)` rather than using
   a stale figure silently) are both green.
4. **"the cold start, egress and snapshot charges appear in an estimate that needs them"** --
   MET. The cold-start leg appears only with `--snapshot-absent`/`--snapshot-stale` (verified
   live and in-suite); the snapshot-storage and egress legs are ALWAYS printed as line items
   (zero when their inputs are not given, never silently omitted).
5. **"the break-even comparison is printable for any target"** -- MET. Printed with and without
   `--local-value-per-hour` for a target with ledger history (verdict vs. both-sides-undecided),
   and an honest "no local wall-time baseline available" for a target with none -- never a
   fabricated local-cost figure.

**Timing**: 1 hour

**Depends on**: 4

**Verification Tier**: full

**Files to modify**:
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` - Cost Model and THE UNIT
- `agent-system/extensions/solver/README.md` - script rows, context row, reviewed cloud-offload row
- `agent-system/extensions/solver/index-entries.json` - new entry, reviewed summary, regenerated line_count
- `agent-system/extensions/solver/manifest.json` - provides.scripts additions
- `agent-system/extensions/solver/EXTENSION.md` - registration update

**Verification**:
- In-dispatch obligation under `/orchestrate`: the scoped touched-path check over THIS phase's
  own declared paths (`bash .claude/scripts/verify-touched.sh <this phase's paths>`), plus
  `bash agent-system/extensions/core/scripts/check-extension-docs.sh` and
  `generate-context-line-counts.sh --check` clean for the solver extension. The complete gate set
  is DEFERRED to the orchestration close, not invoked independently here. A standalone,
  non-orchestrated run of this phase instead runs `bash .claude/scripts/verify-deploy.sh`
  directly.
- `bash agent-system/extensions/core/scripts/sync-manifest-scripts.sh --check` clean.
- All five DONE WHEN clauses stated with their evidence.

**Verification notes (as run)**: `check-extension-docs.sh` and `sync-manifest-scripts.sh --check`
both PASS for solver (confirmed clean after the EXTENSION.md line-count trim to 60 lines, Rule
U's own limit). `generate-context-line-counts.sh --check` is clean repo-wide (`solver: 10
entries, 10 exact, 0 mismatch`). The scoped touched-path check
(`verify-touched.sh --task-dir ... <this phase's 6 touched paths>`) ran its full selected-suite
battery: 59/60 + 102/102 PASS, with the one failure (`test-gate-cache-equivalence.sh`, a 600s
TIMEOUT) explicitly marked `(EXPECTED)` by run-all.sh's own tracking -- "1 expected, 0 NEW" --
a baseline-relative discharge per `plan-format-enforcement.md`'s "Baseline-relative criteria for
a gate that is not green at the starting commit" rule: this gate was not green before this
phase's edits and this phase introduces no new finding against it. The complete gate set remains
deferred to the once-per-batch orchestration close per this dispatch's Batch Gate Deferral
directive.

## Testing & Validation

- [x] Every new and extended solver suite exits 0 with all cases PASS, run DIRECTLY: the solver
      extension is not loaded in this repository, so `run-all.sh` never reaches its suites and a
      `--only` selection would prove nothing. *(completed: 82 PASS, 0 failed across all 8 solver
      offload suites)*
- [x] The ledger holds a real offloaded run with non-null cost and load signal (`jq` on that
      run's own `run.json`). *(completed: real-proof-1, clean-checkout-1)*
- [x] The estimator prints a labelled range for a target with history and for one without, and
      the `cannot estimate` branch is reachable and reached in the suite. *(completed)*
- [x] A stale price entry is reported as stale rather than used silently (asserted against a
      fixture entry past the threshold). *(completed)*
- [x] The cold-start, snapshot and egress legs appear in an estimate that needs them.
      *(completed)*
- [x] Break-even prints for any target, with and without `--local-value-per-hour`. *(completed)*
- [x] `check-extension-docs.sh`, `generate-context-line-counts.sh --check` and
      `sync-manifest-scripts.sh --check` clean for the solver extension. *(completed)*

## Artifacts & Outputs

- New: `offload-pricing.json`, `offload-pricing.md`, `solver-offload-cost-lib.sh`,
  `solver-offload-ledger.sh`, `solver-offload-estimate.sh`, three test suites, one fixture.
- Edited: `solver-offload-runstate-lib.sh`, `solver-offload-run.sh`,
  `test-solver-offload-runstate.sh`, `cloud-offload.md`, `README.md`, `EXTENSION.md`,
  `manifest.json`, `index-entries.json`.

## Rollback/Contingency

Every phase is additive: new files are new, and the two edits to existing scripts add fields and
one call site without renaming or removing anything, so an existing reader of `run.json` is
unaffected either way. To revert, drop the new files and revert the two script edits plus the
registration rows -- no migration is needed, because an un-annotated `run.json` is exactly what
the transport already wrote before this task. If a rollback must discard uncommitted work, follow
`context/contracts/recovery.md`'s rollback rung for the snapshot-then-rollback invocation shape
rather than any bare checkpoint call.
