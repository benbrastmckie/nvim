#!/usr/bin/env bash
# test-solver-offload-ledger.sh - Regression suite for solver-offload-ledger.sh. Builds its own
# scratch XDG_STATE_HOME with synthetic run.json records (via runstate_open/runstate_mark/
# runstate_close) and its own scratch price table (via SOLVER_OFFLOAD_PRICING_TABLE), so no real
# run record on this machine is touched by this suite. Runs DIRECTLY: the solver extension is
# not loaded in this repository, so run-all.sh never reaches this suite.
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
  echo "ERROR: test-solver-offload-ledger.sh cannot locate lib/common.sh at any candidate path" >&2
  exit 2
fi
# shellcheck source=/dev/null
source "$COMMON_SH"

RUNSTATE_LIB="${LIB_DIR}/solver-offload-runstate-lib.sh"
LEDGER="${SCRIPT_DIR}/../solver-offload-ledger.sh"
FIXTURE_SRC="${SCRIPT_DIR}/fixtures/offload/pricing-fixture.json"
[ -f "$RUNSTATE_LIB" ] || { echo "ERROR: expected file at $RUNSTATE_LIB" >&2; exit 2; }
[ -f "$LEDGER" ] || { echo "ERROR: expected file at $LEDGER" >&2; exit 2; }
[ -f "$FIXTURE_SRC" ] || { echo "ERROR: expected file at $FIXTURE_SRC" >&2; exit 2; }

PASSED=0
FAILED=0

common_test_workdir_init

TODAY="$(date -u +%Y-%m-%d)"
STALE_DATE="$(date -u -d "35 days ago" +%Y-%m-%d)"
FIXTURE="${WORKDIR}/pricing-fixture.json"
sed -e "s/__TODAY__/${TODAY}/g" -e "s/__STALE__/${STALE_DATE}/g" "$FIXTURE_SRC" > "$FIXTURE"
export SOLVER_OFFLOAD_PRICING_TABLE="$FIXTURE"

export XDG_STATE_HOME="${WORKDIR}/state"
mkdir -p "$XDG_STATE_HOME"
# shellcheck source=/dev/null
source "$RUNSTATE_LIB"

run_ledger() {
  env SOLVER_OFFLOAD_PRICING_TABLE="$SOLVER_OFFLOAD_PRICING_TABLE" XDG_STATE_HOME="$XDG_STATE_HOME" \
    bash "$LEDGER" "$@"
}

# =====================================================================
# Fixture runs: one hour-long closed run on the fresh shape, one on the stale shape, one open
# (never closed) run excluded from any cost computation.
# =====================================================================
runstate_open "fresh-run-1" "lbl-fresh-1" "stubprov" "testx" "testloc1" "/tmp/x" "TargetA" >/dev/null
RUN1_FILE="$(_runstate_file fresh-run-1)"
jq '.opened_at = "2026-01-01T00:00:00Z" | .closed_at = "2026-01-01T01:30:00Z" | .last_updated = .closed_at' "$RUN1_FILE" > "${RUN1_FILE}.new" && mv "${RUN1_FILE}.new" "$RUN1_FILE"

runstate_open "stale-run-1" "lbl-stale-1" "stubprov" "testx" "staleloc" "/tmp/x" "TargetB" >/dev/null
RUN2_FILE="$(_runstate_file stale-run-1)"
jq '.opened_at = "2026-01-01T00:00:00Z" | .closed_at = "2026-01-01T00:59:00Z" | .last_updated = .closed_at' "$RUN2_FILE" > "${RUN2_FILE}.new" && mv "${RUN2_FILE}.new" "$RUN2_FILE"

runstate_open "open-run-1" "lbl-open-1" "stubprov" "testx" "testloc1" "/tmp/x" "TargetA" >/dev/null

# =====================================================================
# record-cost on a closed run against a FRESH price entry: 1h30m -> 2 billed hours * 1.5 = 3.0
# =====================================================================
OUT1="$(run_ledger record-cost fresh-run-1)"
RC1=$?
COST1="$(jq -r '.cost_usd' "$RUN1_FILE")"
STALE1="$(jq -r '.price_stale' "$RUN1_FILE")"
if [ "$RC1" -eq 0 ] && awk -v v="$COST1" 'BEGIN { exit !(v > 2.999 && v < 3.001) }' && [ "$STALE1" = "false" ]; then
  common_test_pass "record-cost computes billed-hour cost against a fresh entry and marks it not-stale"
else
  common_test_fail "record-cost computes billed-hour cost against a fresh entry" "rc=$RC1 cost=$COST1 stale=$STALE1 out=$OUT1"
fi

# =====================================================================
# record-cost against a STALE price entry: still computes a cost (no other source exists) but
# flags price_stale true
# =====================================================================
run_ledger record-cost stale-run-1 >/dev/null
STALE2="$(jq -r '.price_stale' "$RUN2_FILE")"
COST2="$(jq -r '.cost_usd' "$RUN2_FILE")"
if [ "$STALE2" = "true" ] && [ "$COST2" != "null" ]; then
  common_test_pass "record-cost still computes a cost against a stale entry, but flags price_stale true"
else
  common_test_fail "record-cost still computes a cost against a stale entry, but flags price_stale true" "stale=$STALE2 cost=$COST2"
fi

# =====================================================================
# record-cost refuses an OPEN run (no closed_at) -- never fabricates a wall-time cost
# =====================================================================
run_ledger record-cost open-run-1 >/tmp/ledger-open-out.$$ 2>&1
RC3=$?
OPEN_COST="$(jq -r '.cost_usd // "absent"' "$(_runstate_file open-run-1)")"
if [ "$RC3" -ne 0 ] && [ "$OPEN_COST" = "absent" ]; then
  common_test_pass "record-cost refuses an open (never-closed) run rather than fabricating a cost"
else
  common_test_fail "record-cost refuses an open run" "rc=$RC3 cost=$OPEN_COST $(cat /tmp/ledger-open-out.$$)"
fi
rm -f /tmp/ledger-open-out.$$

# =====================================================================
# record-load with an explicit bytes value
# =====================================================================
run_ledger record-load fresh-run-1 777777 >/dev/null
LOAD_BYTES="$(jq -r '.local_load_signal.bytes_available' "$RUN1_FILE")"
if [ "$LOAD_BYTES" = "777777" ]; then
  common_test_pass "record-load records an explicitly given bytes_available value"
else
  common_test_fail "record-load records an explicitly given bytes_available value" "$LOAD_BYTES"
fi

# =====================================================================
# view: one row per run; --target restricts to a matching target; STALE flag visible for the
# stale-priced run
# =====================================================================
VIEW_ALL="$(run_ledger view)"
if echo "$VIEW_ALL" | grep -q "fresh-run-1" && echo "$VIEW_ALL" | grep -q "stale-run-1" && echo "$VIEW_ALL" | grep -q "open-run-1"; then
  common_test_pass "view lists every run, open and closed alike"
else
  common_test_fail "view lists every run" "$VIEW_ALL"
fi

VIEW_TARGET_A="$(run_ledger view --target TargetA)"
if echo "$VIEW_TARGET_A" | grep -q "fresh-run-1" && echo "$VIEW_TARGET_A" | grep -q "open-run-1" && ! echo "$VIEW_TARGET_A" | grep -q "stale-run-1"; then
  common_test_pass "view --target restricts to runs whose target matches"
else
  common_test_fail "view --target restricts to runs whose target matches" "$VIEW_TARGET_A"
fi

if echo "$VIEW_ALL" | grep "stale-run-1" | grep -q "STALE"; then
  common_test_pass "view flags STALE on the run whose cost was computed from a stale price entry"
else
  common_test_fail "view flags STALE on the run whose cost was computed from a stale price entry" "$VIEW_ALL"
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
