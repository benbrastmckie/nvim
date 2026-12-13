#!/usr/bin/env bash
# solver-offload-estimate.sh - Prints a RANGE (never a point figure) for the cost of offloading
# <target>, naming what the range is made of, and explicitly says when it does not know rather
# than fabricating a number. Also prints a break-even comparison against the ledger's own
# locally-measured wall time for the same target, without asserting a dollar value for local
# developer/machine time unless the caller supplies one.
#
# Usage:
#   solver-offload-estimate.sh --target NAME [--provider P] [--server-type S] [--location L]
#                               [--snapshot-absent|--snapshot-stale]
#                               [--snapshot-gb N] [--snapshot-days-held N]
#                               [--egress-gb N] [--location-class C]
#                               [--baseline-wall-seconds N]
#                               [--local-value-per-hour N]
#
# RANGE BASIS (never a fabricated number in any branch):
#   ledger-spread                      -- <target> is a MEMBER of one or more closed, cost-
#                                          annotated runs' `.targets` list (or, for a
#                                          pre-migration record with no `.targets`, its scalar
#                                          `.target` equals <target> exactly) in the ledger;
#                                          range = min..max of their own recorded cost_usd. Only
#                                          a billed figure is a sample: a record whose
#                                          cost_basis is "no-resource" (explicit 0) or "unknown"
#                                          (null) is never counted. A matched run with more than
#                                          one target reports its FULL cost together with the
#                                          share count -- the cost is never divided by the
#                                          target count.
#   ledger-spread (same-shape, not     -- no closed run for the exact target, but the same
#     same-target)                        <server_type>/<location> shape does, for OTHER
#                                          targets; range = min..max of THEIR cost_usd. Labelled
#                                          so the caller knows which basis was used.
#   stated-spread                      -- neither of the above has any ledger history, but the
#                                          caller gave --baseline-wall-seconds: applies this
#                                          task's own measured 20-60%-slower-under-load figure
#                                          (STATED_SPREAD_LOW_MULT..STATED_SPREAD_HIGH_MULT) to
#                                          that single baseline.
#   cannot estimate                    -- none of the above applies. Printed explicitly; this
#                                          is a correct, honest answer, not an error -- exit 0.
#
# COLD START: when --snapshot-absent or --snapshot-stale is given, adds a cold-start leg
# (COLD_START_SECONDS_LOW..COLD_START_SECONDS_HIGH, the measured cold dependency build window)
# to the billed cost. Omitted when neither flag is given (a warm snapshot is assumed present).
#
# SNAPSHOT / EGRESS: always printed as line items (zero when the corresponding --snapshot-gb/
# --egress-gb is not given, rather than silently omitted) -- small charges that are still real.
#
# STALE: any figure derived from a price-table entry whose own read_at is past the staleness
# threshold is flagged `STALE (read_at YYYY-MM-DD, threshold N days)` rather than used silently.
#
# BREAK-EVEN: prints the rental-side total against the ledger's own locally-measured wall time
# for <target> (when the ledger has one). With --local-value-per-hour, prints a verdict; without
# it, prints both sides and states plainly that the comparison is not being decided -- never
# defaults to zero, which would always resolve in the rental's favor.
#
# Exit codes: 0 success (including the honest "cannot estimate" case); 1 a price-table lookup
# failed (the shape itself is unpriced -- different from "cannot estimate a range", which is
# about lacking a baseline, not lacking a price); 2 usage/environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-runstate-lib.sh"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-cost-lib.sh"
# Sourced only for solver_offload_provider_config_path() below -- NEVER calls
# solver_offload_provider_load (which would force-source a provider adapter this script has no
# need of: it only ever needs the provider's NAME as a price-table lookup key, never its
# contract functions). Keeps this script provider-agnostic, matching the cost library and the
# ledger (see cloud-offload.md's Adapter Seam section on why only one file is ever permitted to
# name a provider particular).
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-provider.sh"

# STATED_SPREAD_LOW_MULT / STATED_SPREAD_HIGH_MULT -- the GROUND fact this task records: the
# same batches ran 20 to 60 percent slower purely because memory was already under pressure when
# the run started. Applied to a single baseline wall time as [baseline * LOW, baseline * HIGH]:
# LOW=1.00 (the baseline itself, taken as the no-load case), HIGH=1.60 (worst observed
# slowdown). Named constants, never inline literals at a call site.
STATED_SPREAD_LOW_MULT=1.00
STATED_SPREAD_HIGH_MULT=1.60

# COLD_START_SECONDS_LOW / COLD_START_SECONDS_HIGH -- the measured cold dependency build window
# on a ccx43 (~1329 Lake jobs, reproduced exactly across two independent real cold builds).
COLD_START_SECONDS_LOW=1000
COLD_START_SECONDS_HIGH=1100

usage() {
  cat <<'EOF'
Usage: solver-offload-estimate.sh --target NAME [--provider P] [--server-type S] [--location L]
                                   [--snapshot-absent|--snapshot-stale]
                                   [--snapshot-gb N] [--snapshot-days-held N]
                                   [--egress-gb N] [--location-class C]
                                   [--baseline-wall-seconds N]
                                   [--local-value-per-hour N]

Derive the break-even from the ledger rather than asserting it: a target is worth renting a
machine for when its local cost exceeds the rental plus the transfer. Without
--local-value-per-hour, both sides are printed and the comparison is left undecided.
EOF
}

TARGET=""
PROVIDER=""
SERVER_TYPE="ccx43"
LOCATION="hel1"
LOCATION_CLASS="eu"
SNAPSHOT_STATE="warm"   # warm | absent | stale
SNAPSHOT_GB="0"
SNAPSHOT_DAYS_HELD="30"
EGRESS_GB="0"
BASELINE_WALL_SECONDS=""
LOCAL_VALUE_PER_HOUR=""

while [ $# -gt 0 ]; do
  case "$1" in
    --target) TARGET="$2"; shift 2 ;;
    --provider) PROVIDER="$2"; shift 2 ;;
    --server-type) SERVER_TYPE="$2"; shift 2 ;;
    --location) LOCATION="$2"; shift 2 ;;
    --location-class) LOCATION_CLASS="$2"; shift 2 ;;
    --snapshot-absent) SNAPSHOT_STATE="absent"; shift ;;
    --snapshot-stale) SNAPSHOT_STATE="stale"; shift ;;
    --snapshot-gb) SNAPSHOT_GB="$2"; shift 2 ;;
    --snapshot-days-held) SNAPSHOT_DAYS_HELD="$2"; shift 2 ;;
    --egress-gb) EGRESS_GB="$2"; shift 2 ;;
    --baseline-wall-seconds) BASELINE_WALL_SECONDS="$2"; shift 2 ;;
    --local-value-per-hour) LOCAL_VALUE_PER_HOUR="$2"; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *) echo "Error: unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

if [ -z "$TARGET" ]; then
  echo "Error: --target is required" >&2
  usage >&2
  exit 2
fi

# Resolve the default provider the SAME way every other offload script does (env var, then the
# one shared config file) -- WITHOUT sourcing an adapter: this script only ever needs the
# provider's name as a price-table lookup key.
if [ -z "$PROVIDER" ]; then
  PROVIDER="${SOLVER_OFFLOAD_PROVIDER:-}"
  if [ -z "$PROVIDER" ]; then
    _cfg="$(solver_offload_provider_config_path)"
    if [ -f "$_cfg" ]; then
      PROVIDER="$(grep -v '^[[:space:]]*#' "$_cfg" | grep -v '^[[:space:]]*$' | head -1 | tr -d '[:space:]')"
    fi
  fi
fi
if [ -z "$PROVIDER" ]; then
  echo "Error: no provider resolved -- pass --provider, set SOLVER_OFFLOAD_PROVIDER, or write a provider name to $(solver_offload_provider_config_path)" >&2
  exit 2
fi

ENTRY="$(cost_lookup_shape "$PROVIDER" "$SERVER_TYPE" "$LOCATION")"
if [ -z "$ENTRY" ]; then
  echo "ERROR: no price-table entry for (${PROVIDER}, ${SERVER_TYPE}, ${LOCATION}) -- cannot price this shape at all" >&2
  exit 1
fi
HOURLY="$(echo "$ENTRY" | jq -r '.hourly_usd')"
PRICE_READ_AT="$(echo "$ENTRY" | jq -r '.read_at')"
ENTRY_STALE=0
if cost_entry_is_stale "$ENTRY"; then
  ENTRY_STALE=1
fi
stale_note() {
  [ "$ENTRY_STALE" -eq 1 ] && echo " STALE (read_at ${PRICE_READ_AT}, threshold ${COST_STALENESS_THRESHOLD_DAYS} days)"
}

# _estimate_target_matches <file> <target> -- true if <target> is a member of the record's
# `.targets` array, or (absent-field fallback, for a pre-migration record) exactly equal to its
# scalar `.target`. Mirrors solver-offload-ledger.sh's `_ledger_target_matches`, per Decision 3.
_estimate_target_matches() {
  local file="$1" t="$2"
  jq -e --arg t "$t" '
    if (type == "object") and has("targets") and (.targets | type) == "array" then
      (.targets | index($t)) != null
    else
      (.target // "?") == $t
    end
  ' "$file" >/dev/null 2>&1
}

# =====================================================================
# Gather ledger costs for the exact target, then the same shape, across every run directory.
# =====================================================================
ROOT="$(_runstate_root)"
EXACT_COSTS=""
SHAPE_COSTS=""
TARGET_WALL_SECONDS=""   # the ledger's own locally-measured wall time for THIS target (for break-even)
EXACT_SHARE_NOTES=""     # per Decision 4: a matched multi-target run's whole cost + its share count, never divided
if [ -d "$ROOT" ]; then
  for dir in "$ROOT"/*/; do
    [ -d "$dir" ] || continue
    f="${dir}run.json"
    [ -f "$f" ] || continue
    r_provider="$(jq -r '.provider // empty' "$f" 2>/dev/null)"
    r_st="$(jq -r '.server_type // empty' "$f" 2>/dev/null)"
    r_loc="$(jq -r '.location // empty' "$f" 2>/dev/null)"
    r_target_count="$(jq -r 'if has("targets") and (.targets | type) == "array" then (.targets | length) else 1 end' "$f" 2>/dev/null)"
    # A cost SAMPLE is a figure a machine was actually billed: a "billed-hours" record, or a
    # record with a numeric cost and no cost_basis at all (written before the basis existed).
    # A "no-resource" record's explicit 0 and an "unknown" record's null are cost STATES, not
    # samples -- counting the 0 would drag the low end of every range to nothing.
    r_cost="$(jq -r 'if ((.cost_usd | type) == "number") and ((.cost_basis // "billed-hours") == "billed-hours") then .cost_usd else empty end' "$f" 2>/dev/null)"
    r_opened="$(jq -r '.opened_at // empty' "$f" 2>/dev/null)"
    r_closed="$(jq -r '.closed_at // empty' "$f" 2>/dev/null)"
    [ -n "$r_closed" ] && [ "$r_closed" != "null" ] || continue
    if _estimate_target_matches "$f" "$TARGET"; then
      [ -n "$r_cost" ] && EXACT_COSTS="${EXACT_COSTS}${r_cost}
"
      if [ -n "$r_cost" ] && [ -n "$r_target_count" ] && [ "$r_target_count" -gt 1 ] 2>/dev/null; then
        EXACT_SHARE_NOTES="${EXACT_SHARE_NOTES}\$${r_cost} shared with ${r_target_count} targets total (whole-run cost, never divided)
"
      fi
      if [ -z "$TARGET_WALL_SECONDS" ] && [ -n "$r_opened" ]; then
        TARGET_WALL_SECONDS=$(( $(date -u -d "$r_closed" +%s) - $(date -u -d "$r_opened" +%s) ))
      fi
    elif [ "$r_provider" = "$PROVIDER" ] && [ "$r_st" = "$SERVER_TYPE" ] && [ "$r_loc" = "$LOCATION" ]; then
      [ -n "$r_cost" ] && SHAPE_COSTS="${SHAPE_COSTS}${r_cost}
"
    fi
  done
fi
EXACT_COSTS="$(echo "$EXACT_COSTS" | grep -v '^$' || true)"
SHAPE_COSTS="$(echo "$SHAPE_COSTS" | grep -v '^$' || true)"

spread_minmax() {
  # Echoes "min max" over newline-separated numbers on stdin.
  awk 'BEGIN { min=""; max="" } { if (min=="" || $1<min) min=$1; if (max=="" || $1>max) max=$1 } END { print min, max }'
}

BASIS=""
COST_LOW=""
COST_HIGH=""
if [ -n "$EXACT_COSTS" ]; then
  BASIS="ledger-spread"
  read -r COST_LOW COST_HIGH <<<"$(echo "$EXACT_COSTS" | spread_minmax)"
elif [ -n "$SHAPE_COSTS" ]; then
  BASIS="ledger-spread (same-shape, not same-target)"
  read -r COST_LOW COST_HIGH <<<"$(echo "$SHAPE_COSTS" | spread_minmax)"
elif [ -n "$BASELINE_WALL_SECONDS" ]; then
  BASIS="stated-spread"
  wall_low="$(awk -v b="$BASELINE_WALL_SECONDS" -v m="$STATED_SPREAD_LOW_MULT" 'BEGIN { printf "%.0f", b * m }')"
  wall_high="$(awk -v b="$BASELINE_WALL_SECONDS" -v m="$STATED_SPREAD_HIGH_MULT" 'BEGIN { printf "%.0f", b * m }')"
  bh_low="$(cost_billed_hours "$wall_low")"
  bh_high="$(cost_billed_hours "$wall_high")"
  COST_LOW="$(awk -v h="$HOURLY" -v bh="$bh_low" 'BEGIN { printf "%.6f", h * bh }')"
  COST_HIGH="$(awk -v h="$HOURLY" -v bh="$bh_high" 'BEGIN { printf "%.6f", h * bh }')"
fi

echo "=== Estimate for target '${TARGET}' (${PROVIDER} ${SERVER_TYPE}/${LOCATION}, ${HOURLY}/h) ==="
if [ -z "$BASIS" ]; then
  echo "cannot estimate: no ledger history and no applicable measured spread for this target"
  echo "(pass --baseline-wall-seconds N to apply the stated 20-60%-slower-under-load spread, or run the target once so the ledger has history)"
else
  echo "Range basis: ${BASIS}$(stale_note)"
  echo "Compute cost: \$${COST_LOW} - \$${COST_HIGH}"
  if [ -n "$EXACT_SHARE_NOTES" ]; then
    echo "$EXACT_SHARE_NOTES" | grep -v '^$' | while IFS= read -r note; do
      echo "  Note: ${note}"
    done
  fi
fi

# =====================================================================
# Cold start leg
# =====================================================================
if [ "$SNAPSHOT_STATE" != "warm" ]; then
  cs_bh_low="$(cost_billed_hours "$COLD_START_SECONDS_LOW")"
  cs_bh_high="$(cost_billed_hours "$COLD_START_SECONDS_HIGH")"
  cs_low="$(awk -v h="$HOURLY" -v bh="$cs_bh_low" 'BEGIN { printf "%.6f", h * bh }')"
  cs_high="$(awk -v h="$HOURLY" -v bh="$cs_bh_high" 'BEGIN { printf "%.6f", h * bh }')"
  echo "Cold start leg (warm snapshot ${SNAPSHOT_STATE}, ${COLD_START_SECONDS_LOW}-${COLD_START_SECONDS_HIGH}s cold dependency build): \$${cs_low} - \$${cs_high}$(stale_note)"
else
  echo "Cold start leg: \$0.00 (warm snapshot assumed present -- pass --snapshot-absent or --snapshot-stale otherwise)"
fi

# =====================================================================
# Snapshot storage leg (always printed; zero when --snapshot-gb not given)
# =====================================================================
SNAP_RESULT="$(cost_snapshot_amortized_usd "$SNAPSHOT_GB" "$SNAPSHOT_DAYS_HELD")"
SNAP_AMOUNT="$(echo "$SNAP_RESULT" | jq -r '.amount_usd')"
echo "Snapshot storage leg (${SNAPSHOT_GB} GB over ${SNAPSHOT_DAYS_HELD} days): \$${SNAP_AMOUNT}"

# =====================================================================
# Egress leg (always printed; zero when --egress-gb not given or below the included allowance)
# =====================================================================
EGRESS_RESULT="$(cost_egress_usd "$EGRESS_GB" "$LOCATION_CLASS" 2>/dev/null)"
if [ -z "$EGRESS_RESULT" ]; then
  echo "Egress leg: unknown location class '${LOCATION_CLASS}' -- not computed (pass --location-class matching the price table)"
  EGRESS_AMOUNT="0"
else
  EGRESS_AMOUNT="$(echo "$EGRESS_RESULT" | jq -r '.amount_usd')"
  echo "Egress leg (${EGRESS_GB} GB, location class ${LOCATION_CLASS}): \$${EGRESS_AMOUNT}"
fi

# =====================================================================
# Break-even: the rental-side total for THIS target's own ledger wall time (if any) vs. the
# ledger's own locally-measured wall time -- never asserting a dollar value for local time.
# =====================================================================
echo ""
echo "--- Break-even ---"
if [ -z "$TARGET_WALL_SECONDS" ]; then
  echo "No closed ledger run for target '${TARGET}' -- no local wall-time baseline available for break-even."
else
  bh="$(cost_billed_hours "$TARGET_WALL_SECONDS")"
  rental_result="$(cost_rental_total_usd "$HOURLY" "$bh" "$SNAP_AMOUNT" "$EGRESS_AMOUNT")"
  rental_total="$(echo "$rental_result" | jq -r '.amount_usd')"
  local_hours="$(awk -v s="$TARGET_WALL_SECONDS" 'BEGIN { printf "%.4f", s / 3600.0 }')"
  echo "Rental-side total (billed ${bh}h at \$${HOURLY}/h, + snapshot \$${SNAP_AMOUNT} + egress \$${EGRESS_AMOUNT}): \$${rental_total}$(stale_note)"
  echo "Local wall time for '${TARGET}' per the ledger: ${TARGET_WALL_SECONDS}s (${local_hours}h)"
  if [ -n "$LOCAL_VALUE_PER_HOUR" ]; then
    local_cost="$(awk -v h="$local_hours" -v v="$LOCAL_VALUE_PER_HOUR" 'BEGIN { printf "%.6f", h * v }')"
    echo "Local cost at \$${LOCAL_VALUE_PER_HOUR}/h: \$${local_cost}"
    verdict="$(awk -v r="$rental_total" -v l="$local_cost" 'BEGIN { if (r < l) print "worth renting (rental is cheaper)"; else if (r > l) print "not worth renting (local is cheaper)"; else print "break-even (equal)" }')"
    echo "Verdict: ${verdict}"
  else
    echo "No --local-value-per-hour given: both sides are printed above; this comparison is NOT being decided."
  fi
fi

exit 0
