#!/usr/bin/env bash
# test-solver-offload-cost.sh - Regression suite for lib/solver-offload-cost-lib.sh. Runs
# directly (the solver extension is not loaded in this repository, so run-all.sh never reaches
# this suite -- see the task record's own WORK note on this).
#
# The fixture table (fixtures/offload/pricing-fixture.json) carries date PLACEHOLDERS
# (__TODAY__, __STALE__) rather than literal dates, because a staleness test pinned to a literal
# date would silently start failing once enough real time passed. This script patches them to
# real dates (via `date`, computed at run time) into a scratch copy before use, via
# SOLVER_OFFLOAD_PRICING_TABLE.
#
# Exit codes: 0 all cases PASS; 1 at least one case FAILED; 2 environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${SCRIPT_DIR}/../lib"

if [ -f "${LIB_DIR}/common.sh" ]; then
  COMMON_SH="${LIB_DIR}/common.sh"
elif [ -f "${SCRIPT_DIR}/../../../core/scripts/lib/common.sh" ]; then
  COMMON_SH="${SCRIPT_DIR}/../../../core/scripts/lib/common.sh"
else
  echo "ERROR: test-solver-offload-cost.sh cannot locate lib/common.sh at any candidate path" >&2
  exit 2
fi
# shellcheck source=/dev/null
source "$COMMON_SH"

COST_LIB="${LIB_DIR}/solver-offload-cost-lib.sh"
FIXTURE_SRC="${SCRIPT_DIR}/fixtures/offload/pricing-fixture.json"
[ -f "$COST_LIB" ] || { echo "ERROR: expected file at $COST_LIB" >&2; exit 2; }
[ -f "$FIXTURE_SRC" ] || { echo "ERROR: expected file at $FIXTURE_SRC" >&2; exit 2; }

PASSED=0
FAILED=0

common_test_workdir_init

TODAY="$(date -u +%Y-%m-%d)"
STALE_DATE="$(date -u -d "35 days ago" +%Y-%m-%d)"
FIXTURE="${WORKDIR}/pricing-fixture.json"
sed -e "s/__TODAY__/${TODAY}/g" -e "s/__STALE__/${STALE_DATE}/g" "$FIXTURE_SRC" > "$FIXTURE"

export SOLVER_OFFLOAD_PRICING_TABLE="$FIXTURE"
# shellcheck source=/dev/null
source "$COST_LIB"

# =====================================================================
# cost_table_path honors the env override
# =====================================================================
if [ "$(cost_table_path)" = "$FIXTURE" ]; then
  common_test_pass "cost_table_path honors SOLVER_OFFLOAD_PRICING_TABLE"
else
  common_test_fail "cost_table_path honors SOLVER_OFFLOAD_PRICING_TABLE" "$(cost_table_path)"
fi

# =====================================================================
# cost_lookup_shape: hit
# =====================================================================
HIT="$(cost_lookup_shape stubprov testx testloc1)"
HIT_RC=$?
if [ "$HIT_RC" -eq 0 ] && [ "$(echo "$HIT" | jq -r '.hourly_usd')" = "1.5" ]; then
  common_test_pass "cost_lookup_shape returns the matching entry on a hit"
else
  common_test_fail "cost_lookup_shape returns the matching entry on a hit" "rc=$HIT_RC out=$HIT"
fi

# =====================================================================
# cost_lookup_shape: miss -- nonzero, empty
# =====================================================================
MISS="$(cost_lookup_shape stubprov testx nowhere 2>/dev/null)"
MISS_RC=$?
if [ "$MISS_RC" -ne 0 ] && [ -z "$MISS" ]; then
  common_test_pass "cost_lookup_shape reports a miss as nonzero exit with no output"
else
  common_test_fail "cost_lookup_shape reports a miss as nonzero exit with no output" "rc=$MISS_RC out=$MISS"
fi

# =====================================================================
# cost_entry_is_stale: a fresh (today) entry is NOT stale
# =====================================================================
if ! cost_entry_is_stale "$HIT"; then
  common_test_pass "cost_entry_is_stale reports a fresh (today) entry as NOT stale"
else
  common_test_fail "cost_entry_is_stale reports a fresh (today) entry as NOT stale"
fi

# =====================================================================
# cost_entry_is_stale: an entry 35 days old (past the default 30-day threshold) IS stale
# =====================================================================
STALE_ENTRY="$(cost_lookup_shape stubprov testx staleloc)"
if cost_entry_is_stale "$STALE_ENTRY"; then
  common_test_pass "cost_entry_is_stale reports a 35-day-old entry as stale (default 30-day threshold)"
else
  common_test_fail "cost_entry_is_stale reports a 35-day-old entry as stale (default 30-day threshold)"
fi

# =====================================================================
# cost_billed_hours: ceiling boundary -- 3599 -> 1h, 3600 -> 1h, 3601 -> 2h
# =====================================================================
B1="$(cost_billed_hours 3599)"
B2="$(cost_billed_hours 3600)"
B3="$(cost_billed_hours 3601)"
if [ "$B1" = "1" ] && [ "$B2" = "1" ] && [ "$B3" = "2" ]; then
  common_test_pass "cost_billed_hours rounds up at the hour boundary (3599->1, 3600->1, 3601->2)"
else
  common_test_fail "cost_billed_hours rounds up at the hour boundary" "3599->$B1 3600->$B2 3601->$B3"
fi

# =====================================================================
# cost_snapshot_amortized_usd: gb=10, days_held=30 -> 10 * 0.02 * (30/30) = 0.2
# =====================================================================
AMORT="$(cost_snapshot_amortized_usd 10 30)"
AMORT_VAL="$(echo "$AMORT" | jq -r '.amount_usd')"
AMORT_CUR="$(echo "$AMORT" | jq -r '.currency')"
if awk -v v="$AMORT_VAL" 'BEGIN { exit !(v > 0.199 && v < 0.201) }' && [ "$AMORT_CUR" = "USD" ]; then
  common_test_pass "cost_snapshot_amortized_usd amortizes the monthly rate over days_held, carrying currency"
else
  common_test_fail "cost_snapshot_amortized_usd amortizes the monthly rate over days_held" "$AMORT"
fi

# =====================================================================
# cost_egress_usd: below the included allowance -> 0
# =====================================================================
EGRESS_BELOW="$(cost_egress_usd 500 testclass)"
EGRESS_BELOW_VAL="$(echo "$EGRESS_BELOW" | jq -r '.amount_usd')"
if awk -v v="$EGRESS_BELOW_VAL" 'BEGIN { exit !(v > -0.001 && v < 0.001) }'; then
  common_test_pass "cost_egress_usd is zero below the included-traffic allowance"
else
  common_test_fail "cost_egress_usd is zero below the included-traffic allowance" "$EGRESS_BELOW"
fi

# =====================================================================
# cost_egress_usd: above the included allowance (1 TB) -- 1500 GB -> 500 GB billed * 2.0/TB = 1.0
# =====================================================================
EGRESS_ABOVE="$(cost_egress_usd 1500 testclass)"
EGRESS_ABOVE_VAL="$(echo "$EGRESS_ABOVE" | jq -r '.amount_usd')"
if awk -v v="$EGRESS_ABOVE_VAL" 'BEGIN { exit !(v > 0.999 && v < 1.001) }'; then
  common_test_pass "cost_egress_usd charges only the GB above the included allowance"
else
  common_test_fail "cost_egress_usd charges only the GB above the included allowance" "$EGRESS_ABOVE"
fi

# =====================================================================
# cost_rental_total_usd: hourly=1.5, billed_hours=2, snapshot_share=0.2, egress=1.0 -> 4.2,
# currency/vat_rate defaulted from the table's own top-level fields
# =====================================================================
TOTAL="$(cost_rental_total_usd 1.5 2 0.2 1.0)"
TOTAL_VAL="$(echo "$TOTAL" | jq -r '.amount_usd')"
TOTAL_CUR="$(echo "$TOTAL" | jq -r '.currency')"
TOTAL_VAT="$(echo "$TOTAL" | jq -r '.vat_rate')"
if awk -v v="$TOTAL_VAL" 'BEGIN { exit !(v > 4.199 && v < 4.201) }' && [ "$TOTAL_CUR" = "USD" ] && awk -v v="$TOTAL_VAT" 'BEGIN { exit !(v > -0.001 && v < 0.001) }'; then
  common_test_pass "cost_rental_total_usd sums hourly+snapshot+egress and defaults currency/vat_rate from the table"
else
  common_test_fail "cost_rental_total_usd sums hourly+snapshot+egress and defaults currency/vat_rate" "$TOTAL"
fi

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
