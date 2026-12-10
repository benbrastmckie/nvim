# Cloud Offload Price Table

`offload-pricing.json` is the one git-tracked, machine-readable price table the cost library
(`scripts/lib/solver-offload-cost-lib.sh`), the ledger (`scripts/solver-offload-ledger.sh`), and
the estimator (`scripts/solver-offload-estimate.sh`) all read. It is public rate-card data, not a
secret, and belongs in this extension's own tracked tree rather than `$XDG_STATE_HOME` -- unlike
the ledger's run records, which genuinely are per-machine and stay out of git (see
`cloud-offload.md`'s Cost Model section and `solver-offload-runstate-lib.sh`'s own header).

## Schema

- Top-level `currency`, `vat_rate`, `read_at`, `source`: the account-wide defaults every nested
  object also repeats on itself, so a reader of one nested entry never has to cross-reference the
  top level to know which currency or VAT rate it is in.
- `shapes[]`: one entry per `(provider, server_type, location)`. Every entry carries its own
  `hourly_usd`, `currency`, `vat_rate`, `read_at`, and `source` -- never inherited silently from a
  sibling entry or the top level, so a partial re-read (one shape re-queried, the rest carried)
  stays honest about which entries are fresh and which are not.
- `account_level`: the three account-wide, not-per-shape rates (`snapshot_price_per_gb_month_usd`,
  `primary_ipv4_monthly_usd`, `primary_ipv4_hourly_usd`), each also carrying its own
  `currency`/`vat_rate`/`read_at`/`source`.
- `traffic_by_location_class`: included-traffic and extra-egress rates keyed by location class
  (`eu`, `us`, `sin`), since Hetzner's included-traffic allowance is per location class, not per
  server shape. `location_examples` lists the location codes a lookup should map into each class.
- `not_wanted`: `server_backup` and `volume`, carried with their own grounds rather than silently
  omitted, so a future editor sees why they are absent instead of re-adding them without
  re-deriving the reason.

## Read the API, Not the Page

Where a provider exposes prices through its own API -- as Hetzner does at `GET /v1/pricing`,
account-authenticated -- read the API rather than transcribe a web page. A page transcribed by
hand got three things wrong at once: the currency (EUR figures from the provider's public pricing
page, when this account actually bills in USD), the VAT rate (assumed nonzero; this account's
`vat_rate` is `0.000000`, so net equals gross), and the per-location price split (hand-transcribed
pages do not reliably carry Hetzner's per-location pricing differences). Carrying `currency` and
`vat_rate` as fields on every entry, rather than as an unstated assumption, is what makes a
similar mistake visible on sight rather than silent.

## Staleness Is Visible, Not Silent

Every entry's `read_at` is read by `cost_entry_is_stale` (default threshold 30 days,
`COST_STALENESS_THRESHOLD_DAYS` in the cost library) at estimate time. A stale entry is still
used -- there is no other source -- but the ledger view and the estimator both print `STALE`
beside any figure derived from one, rather than using it silently as though it were current.

If a Hetzner token is present in this environment (`hcloud context`), the current reader should
re-run `GET /v1/pricing` and overwrite the affected entries with a fresh `read_at`. This round,
no active token was present (`hcloud server list` -> `"no active context or token"`), so every
figure in `offload-pricing.json` is carried from the task record's own `## Description` (itself
read 2026-12-09 from the account's own `GET /v1/pricing`) rather than re-read live -- stated here
explicitly rather than left for a reader to assume it was fresh.

## Why the Ledger Is the Only Spend Record

`GET /v1/invoices` and `GET /v1/billing` both return 404 on this account -- there is no
machine-readable billing or spend endpoint at all. An invoice can be had only from the console by
hand. This is what makes the ledger (`scripts/solver-offload-ledger.sh`, reading
`runstate`'s own `run.json` records) the only machine-readable record of what was actually
spent: it is not a convenience layered on top of a billing API, it is the only API-reachable
record there is.

## Billing Model

Hourly postpaid, stopping on delete -- `cost_billed_hours` rounds UP to the next whole hour
(`cost-lib`'s own arithmetic), matching this billing model rather than a fractional-hour charge
that does not exist.
