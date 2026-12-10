#!/usr/bin/env bash
# solver-offload-cost-lib.sh - One place for price-table lookup, staleness, and cost
# arithmetic for the solver extension's cloud offload transport. A lookup miss is reported as
# a miss (nonzero exit, empty output) -- never resolved into a fabricated rate.
#
# Reads agent-system/extensions/solver/context/project/solver/domain/offload-pricing.json by
# default (git-tracked, public rate-card data -- see offload-pricing.md for the schema).
# SOLVER_OFFLOAD_PRICING_TABLE overrides the path, for the test suite's own fixture table.
#
# Every dollar-figure arithmetic helper below returns a JSON object carrying its own
# `currency`/`vat_rate` alongside the amount, never a bare number -- so a caller never has to
# assume which currency/VAT rate an amount is in. `cost_billed_hours` is the one exception: it
# returns a plain integer hour count, not a dollar figure.
#
# Sourced only, never executed directly.

# COST_STALENESS_THRESHOLD_DAYS - the named staleness threshold constant (never an inline
# literal at a call site). Cloud compute rate cards change infrequently but are not fixed
# forever; nothing in the provider's own API pushes a change notification (GET /v1/invoices and
# GET /v1/billing both 404 on this account), so a time-based check is the only mechanism
# available. Retune here, not at each call site.
COST_STALENESS_THRESHOLD_DAYS=30

# cost_table_path -- echoes the resolved price-table path: SOLVER_OFFLOAD_PRICING_TABLE if set
# (the test suite's own fixture), otherwise this extension's own tracked offload-pricing.json,
# resolved from THIS library file's own location (never the caller's SCRIPT_DIR), so a caller
# anywhere gets the right path.
cost_table_path() {
  if [ -n "${SOLVER_OFFLOAD_PRICING_TABLE:-}" ]; then
    echo "$SOLVER_OFFLOAD_PRICING_TABLE"
    return 0
  fi
  local _cost_lib_dir
  _cost_lib_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  echo "${_cost_lib_dir}/../../context/project/solver/domain/offload-pricing.json"
}

# cost_lookup_shape <provider> <server_type> <location> -- echoes the matching `shapes[]` entry
# as JSON (hourly_usd, currency, vat_rate, read_at, source, and the rest of the entry's own
# fields), or returns 1 with NO output on a miss. Never fabricates a rate for an unknown shape.
cost_lookup_shape() {
  local provider="$1" server_type="$2" location="$3"
  local table entry
  table="$(cost_table_path)"
  if [ ! -f "$table" ]; then
    echo "ERROR: cost_lookup_shape: no price table at ${table}" >&2
    return 1
  fi
  entry="$(jq -c --arg p "$provider" --arg s "$server_type" --arg l "$location" \
    '[.shapes[] | select(.provider == $p and .server_type == $s and .location == $l)] | first // empty' \
    "$table" 2>/dev/null)"
  if [ -z "$entry" ] || [ "$entry" = "null" ]; then
    return 1
  fi
  echo "$entry"
}

# cost_account_level_entry -- echoes the table's `account_level` object (snapshot/IPv4 rates
# plus its own currency/vat_rate/read_at/source), or returns 1 with no output if absent.
cost_account_level_entry() {
  local table entry
  table="$(cost_table_path)"
  [ -f "$table" ] || { echo "ERROR: cost_account_level_entry: no price table at ${table}" >&2; return 1; }
  entry="$(jq -c '.account_level // empty' "$table" 2>/dev/null)"
  [ -n "$entry" ] && [ "$entry" != "null" ] || return 1
  echo "$entry"
}

# cost_traffic_class_entry <location_class> -- echoes the table's
# `traffic_by_location_class.<location_class>` object, or returns 1 with no output on a miss.
cost_traffic_class_entry() {
  local location_class="$1" table entry
  table="$(cost_table_path)"
  [ -f "$table" ] || { echo "ERROR: cost_traffic_class_entry: no price table at ${table}" >&2; return 1; }
  entry="$(jq -c --arg c "$location_class" '.traffic_by_location_class[$c] // empty' "$table" 2>/dev/null)"
  [ -n "$entry" ] && [ "$entry" != "null" ] || return 1
  echo "$entry"
}

# cost_entry_is_stale <entry_json> [<threshold_days>] -- returns 0 (true) if the entry's own
# `read_at` is at least <threshold_days> (default COST_STALENESS_THRESHOLD_DAYS) old as of now;
# returns 1 (false) if fresh. Returns 2 on a malformed/missing read_at (never silently "fresh").
cost_entry_is_stale() {
  local entry_json="$1" threshold="${2:-$COST_STALENESS_THRESHOLD_DAYS}"
  local read_at read_epoch now_epoch age_days
  read_at="$(echo "$entry_json" | jq -r '.read_at // empty' 2>/dev/null)"
  if [ -z "$read_at" ]; then
    echo "ERROR: cost_entry_is_stale: entry carries no read_at" >&2
    return 2
  fi
  read_epoch="$(date -u -d "$read_at" +%s 2>/dev/null)" || { echo "ERROR: cost_entry_is_stale: unparseable read_at '${read_at}'" >&2; return 2; }
  now_epoch="$(date -u +%s)"
  age_days=$(( (now_epoch - read_epoch) / 86400 ))
  if [ "$age_days" -ge "$threshold" ]; then
    return 0
  fi
  return 1
}

# cost_billed_hours <wall_seconds> -- echoes the number of whole hours billed, rounding UP
# (hourly postpaid billing, per the price table's own billing model) -- 3599 -> 1, 3600 -> 1,
# 3601 -> 2. Minimum 1 hour for any positive duration.
cost_billed_hours() {
  local wall_seconds="$1"
  if [ -z "$wall_seconds" ] || [ "$wall_seconds" -le 0 ] 2>/dev/null; then
    echo 1
    return 0
  fi
  echo $(( (wall_seconds + 3599) / 3600 ))
}

# cost_snapshot_amortized_usd <gb> <days_held> -- echoes a JSON object {amount_usd, currency,
# vat_rate} for the snapshot's storage share, amortizing account_level.snapshot_price_per_gb_month_usd
# (a monthly rate) over <days_held> / 30.
cost_snapshot_amortized_usd() {
  local gb="$1" days_held="$2" entry rate currency vat_rate amount
  entry="$(cost_account_level_entry)" || return 1
  rate="$(echo "$entry" | jq -r '.snapshot_price_per_gb_month_usd')"
  currency="$(echo "$entry" | jq -r '.currency')"
  vat_rate="$(echo "$entry" | jq -r '.vat_rate')"
  amount="$(awk -v gb="$gb" -v days="$days_held" -v rate="$rate" 'BEGIN { printf "%.6f", gb * rate * (days / 30.0) }')"
  jq -cn --arg amount "$amount" --arg currency "$currency" --argjson vat_rate "$vat_rate" \
    '{amount_usd: ($amount | tonumber), currency: $currency, vat_rate: $vat_rate}'
}

# cost_egress_usd <gb> <location_class> -- echoes a JSON object {amount_usd, currency,
# vat_rate} for egress beyond the location class's own included-traffic allowance (converted
# TB -> GB at 1 TB = 1000 GB). Zero below the included allowance, never a negative amount.
cost_egress_usd() {
  local gb="$1" location_class="$2" entry included_tb egress_rate currency vat_rate included_gb billed_gb amount
  entry="$(cost_traffic_class_entry "$location_class")" || return 1
  included_tb="$(echo "$entry" | jq -r '.included_traffic_tb')"
  egress_rate="$(echo "$entry" | jq -r '.egress_price_per_tb_usd')"
  currency="$(echo "$entry" | jq -r '.currency')"
  vat_rate="$(echo "$entry" | jq -r '.vat_rate')"
  included_gb="$(awk -v tb="$included_tb" 'BEGIN { printf "%.6f", tb * 1000 }')"
  billed_gb="$(awk -v gb="$gb" -v inc="$included_gb" 'BEGIN { d = gb - inc; printf "%.6f", (d > 0 ? d : 0) }')"
  amount="$(awk -v gb="$billed_gb" -v rate="$egress_rate" 'BEGIN { printf "%.6f", (gb / 1000.0) * rate }')"
  jq -cn --arg amount "$amount" --arg currency "$currency" --argjson vat_rate "$vat_rate" \
    '{amount_usd: ($amount | tonumber), currency: $currency, vat_rate: $vat_rate}'
}

# cost_rental_total_usd <hourly_usd> <billed_hours> <snapshot_share_usd> <egress_usd>
# [<currency>] [<vat_rate>] -- echoes a JSON object {amount_usd, currency, vat_rate} summing the
# rental-side total: hourly rate * billed hours, plus the amortized snapshot share, plus egress.
# <currency>/<vat_rate> default to the price table's own top-level fields when omitted, so a
# caller that already has a shape entry in hand need not re-pass them.
cost_rental_total_usd() {
  local hourly="$1" billed_hours="$2" snapshot_share="$3" egress="$4"
  local currency="${5:-}" vat_rate="${6:-}" table amount
  if [ -z "$currency" ] || [ -z "$vat_rate" ]; then
    table="$(cost_table_path)"
    [ -z "$currency" ] && currency="$(jq -r '.currency' "$table" 2>/dev/null)"
    [ -z "$vat_rate" ] && vat_rate="$(jq -r '.vat_rate' "$table" 2>/dev/null)"
  fi
  amount="$(awk -v h="$hourly" -v bh="$billed_hours" -v snap="$snapshot_share" -v eg="$egress" \
    'BEGIN { printf "%.6f", (h * bh) + snap + eg }')"
  jq -cn --arg amount "$amount" --arg currency "$currency" --argjson vat_rate "$vat_rate" \
    '{amount_usd: ($amount | tonumber), currency: $currency, vat_rate: $vat_rate}'
}
