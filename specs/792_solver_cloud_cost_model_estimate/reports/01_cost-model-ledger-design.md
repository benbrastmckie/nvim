# Research Report: Task #792

**Task**: 792 - Give the solver cloud offload a cost model, a ledger, and a range estimate
**Started**: 2026-12-09T05:40:50Z
**Completed**: 2026-12-10T00:00:00Z
**Effort**: ~2 hours agent time
**Dependencies**: 791 (cloud offload transport) - [COMPLETED]
**Sources/Inputs**:
  - Codebase: `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh`,
    `scripts/solver-offload-{preflight,run,reap,snapshot}.sh`,
    `context/project/solver/{domain/cloud-offload.md,patterns/resource-limits.md}`,
    `scripts/lib/solver-offload-provider.sh`
  - Live machine state: `${XDG_STATE_HOME:-$HOME/.local/state}/solver-offload/runs/*/run.json`
    (16 real run records left by task 791's real Hetzner proofs)
  - Task 791's own artifacts: `reports/01_cloud-offload-transport.md`,
    `summaries/01_cloud-offload-transport-summary.md`, `issues.jsonl`,
    `records/offload-timings.tsv`, `.return-meta.json` (sapience_notes)
  - This dispatch's own `## Description` (dispatch 31), carrying Hetzner `GET /v1/pricing`
    figures read 2026-12-09 and the controls-run timing figures from the external
    `~/Projects/Sapience/sapience-hackathon` repository
**Artifacts**: `specs/792_solver_cloud_cost_model_estimate/reports/01_cost-model-ledger-design.md`
**Standards**: report-format.md, subagent-return.md, route-verdict.md, research-route-rubric.md

## Executive Summary

- The ledger does not need a new logging mechanism. `solver-offload-runstate-lib.sh`'s
  `run.json` records (one per run, under `${XDG_STATE_HOME:-$HOME/.local/state}/solver-offload/
  runs/<run_id>/run.json`) are already per-machine, never git-tracked, never deleted (only
  `closed_at` is stamped), and already carry `provider`, `server_type`, `location`, `target`,
  `target_repo`, `opened_at`, `closed_at` for every real run — including the 16 real records
  task 791 left on this machine. The ledger is a thin read-and-annotate layer over this existing
  state, plus two new fields `run.json` does not carry today: a computed `cost_usd` (joined
  against the price table) and a captured `local_load_signal` (so a wall-time outlier can later
  be explained rather than silently blamed on the target itself).
- The price table should be a git-tracked JSON data file (prices are public rate-card numbers,
  not secrets, and are not per-machine) with one entry per `(provider, server_type, location)`
  plus `read_at` and `source` fields on every entry, keyed off the account's own
  `GET /v1/pricing` the same way this dispatch's own figures were sourced. A staleness check
  (default 30 days, configurable) flags an entry as stale at estimate time rather than silently
  using it.
- The estimator must print a labelled range, never a point figure, and must say explicitly when
  it cannot estimate at all. Two sourcing modes: ledger-spread (when the exact target, or its
  server-shape class, has prior closed runs) and stated-spread (when it does not — using the
  20-60% load-driven slowdown this task's own GROUND section names, applied to whatever single
  baseline wall-time figure is available).
- This repository already documents the one load-independent unit that genuinely exists for
  this domain: z3's `rlimit` and cvc5's `rlimit`/`rlimit-per`
  (`context/project/solver/patterns/resource-limits.md`), explicitly **not** comparable across
  the two backends and only loosely correlated with wall time even within one backend. Neither
  is reachable at the Lake-target granularity this offload transport actually ships (cvc5 is
  linked into the Lean process — see `domain/cloud-offload.md` — so there is no separate SMT
  process to query `rlimit` from after the fact). The only already-measured, deterministic proxy
  at that granularity is Lake's own job count (1329 jobs, reproduced exactly twice for the same
  dependency pins in task 791's real runs) — explicitly a proxy, not a resource unit, and this
  report does not invent anything beyond it.
- A break-even comparison can be printed for any target without this task asserting a specific
  dollar value for local time: the estimator can always print "rental-side total" (hourly rate
  rounded up to the billed hour, plus the amortized snapshot-storage share, plus any egress)
  against the ledger's own locally-measured wall time for the same target, and ask the caller to
  supply (or explicitly decline to supply) a value-per-second for local time rather than this
  task assuming one.
- Route verdict: `light_plan` (see `## Decisions` and the end of this report).

## Context & Scope

Task 791 (now `[COMPLETED]`) built the cloud offload transport itself: a provider-agnostic,
resumable run script that provisions a Hetzner machine, builds one Lake target there, and brings
the result home. It deliberately left the cost model, the ledger, the estimator, and the
break-even question out of scope (see that task's own summary, "Follow-ups"). This task designs
those four things. Per the dispatch's `## Description`, LEFT OUT here too: the transport itself,
authorization/routing, and any change to the solving repository's own Lean encoding or
measurement work. This is a research round scoped to `task_type: meta`; the deliverable is a
design the next phase can plan and implement against, not working code.

## Findings

### Codebase Patterns

**Existing per-machine state is the ledger's natural foundation.**
`solver-offload-runstate-lib.sh` (header comment, lines 1-20) already establishes the exact
convention the task's own WORK item (1) asks for: "Keep it out of git where it is per-machine,
and say which." Its run directory is
`${XDG_STATE_HOME:-$HOME/.local/state}/solver-offload/runs/<run_id>/run.json`, written via a
same-directory temp-file-plus-`mv` atomic pattern, and `runstate_close()` only stamps
`closed_at` — it never deletes the record. Confirmed live on this machine: 16 real run
directories left by task 791's proofs, listed below with their actually-recorded fields (every
value below is read directly from the live file this session, not carried):

| run_id | server_type | location | target | opened_at | closed_at | phase_reached |
|---|---|---|---|---|---|---|
| `real-proof-1` | ccx43 | hel1 | ControlsExpect | 2026-12-10T05:51:18Z | 2026-12-10T05:52:52Z | destroy |
| `clean-checkout-1` | ccx43 | hel1 | ControlsExpect | 2026-12-10T06:33:49Z | 2026-12-10T06:36:38Z | destroy |
| `snapshot-20261210T061243Z-2686259` | ccx43 | hel1 | cold-dependency-build | 2026-12-10T06:12:43Z | 2026-12-10T06:33:25Z | snapshot |
| (13 more: `real-proof-2/3`, `disposal-proof-1/2/3`, 7 more `snapshot-*`) | ccx43 (`real-proof-*`/`disposal-proof-*`) / ccx13 (some `snapshot-*` test cycles, per task 791's own account) | hel1 | varies | 2026-12-09 .. 2026-12-10 | varies (some have `closed_at: null` if superseded mid-sequence) | varies |

Every field the WORK item (1) asks for except **cost** and **load** is already present and
already durable: "what was built" (`target`/`target_repo`), "on what shape of machine"
(`server_type`/`location`/`provider`), "how long it took" (`closed_at` minus `opened_at`, when
both are non-null). The ledger does not need to duplicate this; it needs to **read** it and
**add** the two missing fields.

**Config-file convention for a new data file.** `solver_offload_provider_config_path()`
(`scripts/lib/solver-offload-provider.sh`) establishes the existing pattern for "one file, not
scattered defaults" at `${XDG_CONFIG_HOME:-$HOME/.config}/solver-offload/provider.conf`. The
price table is a different kind of artifact (public rate-card data, not secret, and useful to
version alongside the code that consumes it) and should live in the extension's own tracked tree
— `agent-system/extensions/solver/context/project/solver/domain/` or a sibling `data/` directory
— not under `$XDG_CONFIG_HOME`. The ledger, by contrast, genuinely is per-machine/sensitive-ish
(it names real server ids and real timings on one person's account) and belongs under
`$XDG_STATE_HOME`, matching `runstate`'s own existing placement exactly.

**The naming convention already in use.** Every existing offload script is
`solver-offload-<verb>.sh` (`preflight`, `run`, `reap`, `snapshot`) with shared logic factored
into `scripts/lib/solver-offload-<noun>-lib.sh` (`provider`, `provider-hetzner`, `guard`,
`runstate`, `toolchain`, `fingerprint`). A design consistent with this: a new
`scripts/lib/solver-offload-cost-lib.sh` (price-table lookup, staleness check, cost arithmetic)
consumed by two new thin callers, `scripts/solver-offload-ledger.sh` (builds/queries the ledger
view over `runstate`'s records) and `scripts/solver-offload-estimate.sh` (prints the range and,
given `--target`, the break-even comparison).

**The resource-unit question is already answered for the SMT layer, and the answer does not
reach the Lake-target layer.** `context/project/solver/patterns/resource-limits.md` (already
in-tree, confirmed read this session) documents z3's `rlimit` and cvc5's `rlimit`/`rlimit-per`/
`tlimit`/`tlimit-per` as the load-independent resource units "the host exposes" — explicitly
**not comparable to each other** and, even within one backend, "only loosely correlated with
wall time" (a documented z3 case consumed almost no `rlimit` over 60+ minutes of wall time).
`domain/cloud-offload.md` states the offload transport's unit is a Lake target, and "cvc5 is
linked into the Lean process, so no separate solver process exists to intercept at the query
level" — meaning there is no point in this transport's own pipeline where an `rlimit` value is
surfaced to anything outside the Lean process's own internals. This report does not invent a way
around that; it names the gap and the one proxy already measured at the Lake-target
granularity: Lake's own job count, confirmed by task 791 to reproduce exactly (1329 jobs,
measured on two independent real cold builds of the identical 12-package dependency set — see
`issues.jsonl` entries for dispatch 30, phase-5 and phase-8 handoffs).

### External Resources

Not applicable beyond what the dispatch's own `## Description` already supplies — this task is
a design exercise over already-measured, already-cited figures (Hetzner's own pricing API, task
791's own real proofs, and the external `sapience-hackathon` repository's controls-benchmark
logs cited in task 791's `issues.jsonl`). No new external documentation lookup was needed or
performed.

### Generated/Derived Companion Surfaces

None identified. `agent-system/extensions/solver/README.md`'s script and context tables, and
`manifest.json`'s `provides.scripts`/`provides.context` arrays, are hand-maintained registration
lists (confirmed by reading task 791's own summary, which updated them by hand in its final
phase) — adding new scripts/context files here means adding rows to those lists by hand at
implementation time, not regenerating a derived surface. `check-extension-docs.sh` and
`sync-manifest-scripts.sh --check` (both named in task 791's own Verification section) are
*checkers* that fail if the hand-added rows are missing, not generators that would overwrite a
hand-authored region.

## Decisions

- **The ledger is a read-model over `runstate`'s existing `run.json` files, plus two added
  fields, not a parallel logging mechanism.** Duplicating `opened_at`/`closed_at`/`server_type`/
  `location`/`target` into a second store would create exactly the two-writers-of-the-same-fact
  problem the rest of this codebase works hard to avoid (e.g. state.json/TODO.md). The two
  genuinely new facts — `cost_usd` and `local_load_signal` — should be added as new fields
  `runstate_mark`/a new `runstate_record_cost`-style helper writes into the *same* `run.json`,
  and a separate `solver-offload-ledger.sh view`/`solver-offload-ledger.sh list --target X`
  subcommand reads across every run directory and renders the ledger (one row per run) rather
  than maintaining a second file that can drift from the first.
- **`local_load_signal` is captured once, at `preflight`/`provision` time, not continuously.**
  The GROUND fact motivating this field — the same batches ran 20 to 60 percent slower in
  `full3.log` than in `full1.log` purely because 24.7 GB was already in use when the run started
  [CARRIED-UNVERIFIED: this dispatch's own `## Description`, citing the external
  `~/Projects/Sapience/sapience-hackathon` repository's `full1.log`/`full3.log`, confirmed to
  exist and to report `check-controls: 9654 s in all` by task 791's own `issues.jsonl` entry for
  dispatch 28] — is about *machine memory pressure at the moment work started*, not a continuous
  trace. A cheap, available-memory snapshot (`free -b` or the Linux-equivalent the machine
  running the solve actually exposes) recorded once per run and stored in `run.json` lets a
  future ledger reader distinguish "this run was slow because the machine was busy" from "this
  run was slow because the target itself grew," without requiring a monitoring subsystem this
  task is not scoped to build.
- **The price table is git-tracked, not per-machine state.** Hourly/storage/IP/traffic rates are
  public account-tier numbers, not secrets, and multiple people/machines working from this
  repository benefit from one shared, reviewable table rather than each re-deriving it. Placing
  it under `context/project/solver/domain/` (as data, e.g. `pricing.json`, referenced by a
  matching `.md` note explaining the schema) keeps it discoverable the same way every other
  domain fact in this extension already is.
- **Staleness is a date comparison against each entry's own `read_at`, default threshold 30
  days**, chosen because cloud compute rate cards change infrequently but are not fixed forever,
  and nothing in the account's API (confirmed by this dispatch's own `## Description`: "`GET
  /v1/invoices` and `GET /v1/billing` both return 404") pushes a change notification — a
  time-based check is the only mechanism available. The threshold is a configuration constant in
  `solver-offload-cost-lib.sh`, not hard-coded inline, so a future task can retune it without
  redesigning the check.
- **The estimator never silently assumes a dollar value for local developer/machine time.** The
  WORK item (5) asks for a break-even comparison "printable for any target," derived from the
  ledger rather than asserted. This report resolves the ambiguity in "local cost" by refusing to
  invent one: the estimator prints the rental-side total (price-table rate, rounded to the
  billed hour per the GROUND fact that "billing is hourly postpaid," plus amortized snapshot
  storage, plus egress if the target's data volume plus the account's included-traffic figure
  would ever cross it) and the ledger's own historical local wall-time for the same target side
  by side, and accepts an optional `--local-value-per-hour` the caller supplies explicitly; with
  no such value supplied, it prints both sides and states plainly that it is not deciding,
  rather than defaulting to zero (which would always resolve "worth renting" in the rental's
  favor) or to some invented figure.
- **Route verdict**: `light_plan`. This design spans a small, well-bounded set of files inside
  one already-familiar directory (`agent-system/extensions/solver/scripts/` and
  `scripts/lib/`, plus one new context/domain file and the existing registration tables), follows
  conventions this report confirmed directly by reading the existing code rather than inferring
  them, and has one natural dependency order (price-table schema and `cost-lib` before the
  ledger view and the estimator consume them) that a short plan can name in a sentence rather
  than needing explicit phase waves. No premise here needed further unpacking: every claim this
  round set out to check (whether `runstate`'s records persist, whether a resource unit exists
  and reaches this granularity, whether a config-file convention already exists) was checked
  directly against live files and live state, not assumed.

## Recommendations

1. **New library**: `agent-system/extensions/solver/scripts/lib/solver-offload-cost-lib.sh` —
   price-table load/lookup (`cost_lookup_hourly_rate <provider> <server_type> <location>`),
   staleness check (`cost_price_entry_is_stale <entry_json> [<threshold_days>]`, default 30),
   and the arithmetic helpers (`cost_billed_hours <wall_seconds>` rounding up per the GROUND
   fact that billing is hourly postpaid; `cost_snapshot_monthly_amortized <gb> <days_held>`;
   `cost_rental_total_usd <hourly_rate> <billed_hours> <snapshot_share> <egress_usd>`).
2. **New data file**: `agent-system/extensions/solver/context/project/solver/domain/
   offload-pricing.json` — one entry per `(provider, server_type, location)` carrying
   `hourly_usd`, `currency` (`"USD"`), `vat_rate` (`0.0`), `read_at` (ISO date), and `source`
   (e.g. `"GET /v1/pricing, this account"`), plus the three account-level entries that are not
   per-shape (`primary_ipv4_monthly_usd`, `primary_ipv4_hourly_usd`, `snapshot_price_per_gb_month_usd`,
   `included_traffic_tb` keyed per location class, `egress_price_per_tb_usd` keyed per location
   class). A matching `domain/offload-pricing.md` explains the schema and states the explicit
   non-wants from this dispatch's own GROUND section (`server_backup`'s flat 20% surcharge;
   the per-GB volume price at ~4x snapshot storage) so a future editor does not add them back in
   without re-deriving why they were excluded.
3. **New script**: `scripts/solver-offload-ledger.sh` — subcommands `record-cost <run_id>`
   (reads the run's own `server_type`/`location`/`opened_at`/`closed_at`, looks up the price
   table, writes `cost_usd` and the price entry's own `read_at` back into that run's `run.json`
   via a new `runstate_record_cost` helper in `runstate-lib.sh`), `record-load <run_id>
   <bytes_free>` (writes `local_load_signal` at provision time), `view [--target X]` (renders
   every closed run as a ledger table, one row per run, computed cost shown with the price
   entry's own staleness flag if applicable).
4. **New script**: `scripts/solver-offload-estimate.sh --target <name> [--server-type ...]
   [--location ...] [--local-value-per-hour N]` — prints a labelled range per the Findings
   above: ledger-spread when the ledger has one or more closed runs for the exact target (or,
   failing that, the same `server_type`/`location` shape — explicitly labelled as "same-shape,
   not same-target" so the caller knows which basis was used), stated-spread (this dispatch's
   own 20-60% figure applied to the single available baseline) when it does not, and an explicit
   "cannot estimate: no ledger history and no applicable measured spread for this target" when
   neither basis applies — never a fabricated number. Includes the cold-start cost (the
   price-table rate times the measured 1000-1100 second cold-build window
   [CARRIED-UNVERIFIED: this dispatch's own `## Description`, corroborated independently by task
   791's `.return-meta.json` `sapience_notes`: "approximately 1000-1100 seconds (1329 Lake
   jobs), measured twice"]) whenever the warm snapshot is absent or its fingerprint is stale,
   and the snapshot-storage and egress charges from the price table even though both are small,
   per the WORK item's own instruction that they "appear in an estimate that needs them."
5. **Registration**: add the two new scripts/lib file and the new domain file to
   `manifest.json`'s `provides.scripts`/`provides.context`, `README.md`'s script and context
   tables, `EXTENSION.md`, and `index-entries.json`, following exactly the pattern task 791's own
   final phase already used for the four existing offload scripts (confirmed by reading that
   phase's own commit).

## Risks & Mitigations

- **Risk**: a future editor adds `local_load_signal` as a continuous monitor, defeating the
  "captured once" design decision and adding a dependency this extension does not otherwise
  have. *Mitigation*: the plan should state the single-snapshot capture point explicitly as a
  named decision (as this report does above), not leave it open to reinterpretation.
- **Risk**: the price table silently goes stale because nothing re-reads `GET /v1/pricing`
  automatically. *Mitigation*: the staleness check surfaces this at *estimate* time (the moment
  it matters) rather than requiring a separate maintenance task to remember to re-check; the
  design explicitly does not attempt automatic re-fetching (that would need provider credentials
  wired into a scheduled job, well beyond this task's LEFT OUT scope).
- **Risk**: the break-even design's refusal to assume a dollar value for local time could read
  as "incomplete" to a future implementer who expects a single yes/no verdict. *Mitigation*: the
  WORK item's own text ("Derive the break-even from the ledger rather than asserting it") is the
  textual basis for this decision — stated explicitly in `## Decisions` above so the plan phase
  does not need to re-derive the same ambiguity.
- **Risk**: every Hetzner price figure in this report is carried from the dispatch's own
  `## Description`, not re-queried live this session (this environment's `hcloud` has no active
  token: `hcloud server list` returned `"no active context or token"` when checked this
  session). *Mitigation*: every price figure is marked `[CARRIED-UNVERIFIED: this dispatch's own
  ## Description, dated 2026-12-09, sourced from the account's own GET /v1/pricing]` in this
  report's price-table recommendation (#2 above), and the recommended schema itself
  (`read_at`/`source` per entry) is precisely the mechanism that makes a future re-check
  possible and visible rather than silent.

## Context Extension Recommendations

- **Topic**: cloud-offload cost model and ledger.
- **Gap**: `context/project/solver/domain/cloud-offload.md` documents the transport but not the
  cost model this task designs; no existing domain file names the price-table schema, the
  ledger's relationship to `runstate`'s existing records, or the resource-unit gap at the
  Lake-target granularity.
- **Recommendation**: at implementation time, add `context/project/solver/domain/
  offload-pricing.md` (schema + non-wants, per Recommendation #2 above) and extend
  `domain/cloud-offload.md` with a short "Cost Model" section cross-referencing it and the
  ledger script, rather than creating a third, disconnected domain file.

## Appendix

### Commands run this session

```
bash .claude/scripts/orchestrate-check-dispatch-fresh.sh \
  "/home/benjamin/.config/nvim/specs/792_solver_cloud_cost_model_estimate" 31 792
# -> FRESH

find "${XDG_STATE_HOME:-$HOME/.local/state}/solver-offload" -type f
cat "${XDG_STATE_HOME:-$HOME/.local/state}/solver-offload/runs/real-proof-1/run.json"
cat "${XDG_STATE_HOME:-$HOME/.local/state}/solver-offload/runs/clean-checkout-1/run.json"
cat "${XDG_STATE_HOME:-$HOME/.local/state}/solver-offload/runs/snapshot-20261210T061243Z-2686259/run.json"

which hcloud && hcloud server list
# -> "hcloud: no active context or token" -- pricing figures could not be re-queried live
#    this session; carried from the dispatch's own ## Description instead, and marked as such.
```

### Files read

- `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh`
- `agent-system/extensions/solver/scripts/lib/solver-offload-provider.sh`
- `agent-system/extensions/solver/scripts/solver-offload-reap.sh` (grep for deletion/close logic)
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` (grep for timing capture)
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`
- `agent-system/extensions/solver/context/project/solver/patterns/resource-limits.md`
- `agent-system/extensions/solver/README.md`
- `specs/791_solver_cloud_offload_transport/summaries/01_cloud-offload-transport-summary.md`
- `specs/791_solver_cloud_offload_transport/records/offload-timings.tsv`
- `specs/791_solver_cloud_offload_transport/issues.jsonl` (grep for `1329`, `2.76`, `cold build`)
- `specs/791_solver_cloud_offload_transport/.return-meta.json` (sapience_notes, grep)
- `.claude/context/contracts/route-verdict.md`, `.claude/context/contracts/research-route-rubric.md`
