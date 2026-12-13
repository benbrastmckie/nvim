#!/usr/bin/env bash
# test-solver-offload-estimate.sh - Regression suite for solver-offload-estimate.sh. Builds its
# own scratch XDG_STATE_HOME ledger and its own scratch price table (patched from the shared
# pricing-fixture.json, same __TODAY__/__STALE__ placeholder convention as
# test-solver-offload-cost.sh/-ledger.sh), so no real run record or real price table on this
# machine is touched. Self-contained: it spawns no heavyweight build or verification tool, so
# it runs the same way standalone or under the shared suite runner.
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
  echo "ERROR: test-solver-offload-estimate.sh cannot locate lib/common.sh at any candidate path" >&2
  exit 2
fi
# shellcheck source=/dev/null
source "$COMMON_SH"

RUNSTATE_LIB="${LIB_DIR}/solver-offload-runstate-lib.sh"
ESTIMATOR="${SCRIPT_DIR}/../solver-offload-estimate.sh"
FIXTURE_SRC="${SCRIPT_DIR}/fixtures/offload/pricing-fixture.json"
[ -f "$RUNSTATE_LIB" ] || { echo "ERROR: expected file at $RUNSTATE_LIB" >&2; exit 2; }
[ -f "$ESTIMATOR" ] || { echo "ERROR: expected file at $ESTIMATOR" >&2; exit 2; }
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

run_estimate() {
  env SOLVER_OFFLOAD_PRICING_TABLE="$SOLVER_OFFLOAD_PRICING_TABLE" XDG_STATE_HOME="$XDG_STATE_HOME" \
    bash "$ESTIMATOR" "$@" 2>&1
}

# =====================================================================
# Fixture ledger: two closed, cost-annotated runs for "TargetA" (exact-target basis), one
# closed, cost-annotated run for a DIFFERENT target on the SAME shape but priced via the STALE
# shape entry (same-shape basis + STALE flag), and no runs at all for "TargetC"/"TargetD".
# =====================================================================
runstate_open "run-a1" "lbl-a1" "stubprov" "testx" "testloc1" "/tmp/x" "TargetA" >/dev/null
F_A1="$(_runstate_file run-a1)"
jq '.opened_at = "2026-01-01T00:00:00Z" | .closed_at = "2026-01-01T01:00:00Z" | .cost_usd = 1.50 | .price_read_at = "'"$TODAY"'" | .price_stale = false' "$F_A1" > "${F_A1}.new" && mv "${F_A1}.new" "$F_A1"

runstate_open "run-a2" "lbl-a2" "stubprov" "testx" "testloc1" "/tmp/x" "TargetA" >/dev/null
F_A2="$(_runstate_file run-a2)"
jq '.opened_at = "2026-01-02T00:00:00Z" | .closed_at = "2026-01-02T02:00:00Z" | .cost_usd = 3.00 | .price_read_at = "'"$TODAY"'" | .price_stale = false' "$F_A2" > "${F_A2}.new" && mv "${F_A2}.new" "$F_A2"

runstate_open "run-b1" "lbl-b1" "stubprov" "testx" "staleloc" "/tmp/x" "TargetB" >/dev/null
F_B1="$(_runstate_file run-b1)"
jq '.opened_at = "2026-01-03T00:00:00Z" | .closed_at = "2026-01-03T00:30:00Z" | .cost_usd = 2.00 | .price_read_at = "'"$STALE_DATE"'" | .price_stale = true' "$F_B1" > "${F_B1}.new" && mv "${F_B1}.new" "$F_B1"

# =====================================================================
# Basis 1: ledger-spread (exact target) -- TargetA has two closed, cost-annotated runs on
# testloc1, which prices via the FRESH fixture entry
# =====================================================================
OUT1="$(run_estimate --target TargetA --provider stubprov --server-type testx --location testloc1)"
if echo "$OUT1" | grep -q "Range basis: ledger-spread$" && echo "$OUT1" | grep -qE '\$1\.5.*\$3\.0|\$1\.50.*\$3\.00'; then
  common_test_pass "ledger-spread basis: exact-target history yields a min..max range from the ledger's own costs"
else
  common_test_fail "ledger-spread basis: exact-target history yields a min..max range" "$OUT1"
fi

# =====================================================================
# Basis 2: ledger-spread (same-shape, not same-target) -- TargetC has no runs, but testloc1
# (TargetA's shape) does
# =====================================================================
OUT2="$(run_estimate --target TargetC --provider stubprov --server-type testx --location testloc1)"
if echo "$OUT2" | grep -q "ledger-spread (same-shape, not same-target)"; then
  common_test_pass "ledger-spread (same-shape, not same-target) basis: no exact-target history, same shape does"
else
  common_test_fail "ledger-spread (same-shape, not same-target) basis" "$OUT2"
fi

# =====================================================================
# Basis 3: stated-spread -- TargetD has no history anywhere, but --baseline-wall-seconds given
# =====================================================================
OUT3="$(run_estimate --target TargetD --provider stubprov --server-type testx --location emptyloc --baseline-wall-seconds 3000)"
if echo "$OUT3" | grep -q "Range basis: stated-spread$"; then
  common_test_pass "stated-spread basis: no ledger history anywhere, --baseline-wall-seconds applies the stated spread"
else
  common_test_fail "stated-spread basis: no ledger history, --baseline-wall-seconds given" "$OUT3"
fi

# =====================================================================
# cannot-estimate: no ledger history and no --baseline-wall-seconds
# =====================================================================
OUT4="$(run_estimate --target TargetD --provider stubprov --server-type testx --location emptyloc)"
if echo "$OUT4" | grep -q "cannot estimate: no ledger history and no applicable measured spread"; then
  common_test_pass "cannot-estimate path: no basis applies, reported explicitly rather than fabricated"
else
  common_test_fail "cannot-estimate path" "$OUT4"
fi

# =====================================================================
# STALE path: TargetB prices via the staleloc shape entry, which is 35 days old
# =====================================================================
OUT5="$(run_estimate --target TargetB --provider stubprov --server-type testx --location staleloc)"
if echo "$OUT5" | grep -q "STALE (read_at ${STALE_DATE}, threshold 30 days)"; then
  common_test_pass "STALE path: a figure derived from a stale price entry is flagged, not used silently"
else
  common_test_fail "STALE path" "$OUT5"
fi

# =====================================================================
# Cold start: included only when --snapshot-absent/--snapshot-stale is given
# =====================================================================
OUT6_EXCLUDED="$(run_estimate --target TargetA --provider stubprov --server-type testx --location testloc1)"
OUT6_INCLUDED="$(run_estimate --target TargetA --provider stubprov --server-type testx --location testloc1 --snapshot-absent)"
if echo "$OUT6_EXCLUDED" | grep -q "Cold start leg: \$0.00" && echo "$OUT6_INCLUDED" | grep -q "Cold start leg (warm snapshot absent"; then
  common_test_pass "cold-start leg appears only when --snapshot-absent/--snapshot-stale is given"
else
  common_test_fail "cold-start leg appears only when --snapshot-absent/--snapshot-stale is given" "excluded=$OUT6_EXCLUDED included=$OUT6_INCLUDED"
fi

# =====================================================================
# Break-even WITHOUT --local-value-per-hour: both sides printed, comparison not decided
# =====================================================================
OUT7="$(run_estimate --target TargetA --provider stubprov --server-type testx --location testloc1)"
if echo "$OUT7" | grep -q "Rental-side total" && echo "$OUT7" | grep -q "Local wall time for" && echo "$OUT7" | grep -q "this comparison is NOT being decided"; then
  common_test_pass "break-even without --local-value-per-hour prints both sides and does not decide"
else
  common_test_fail "break-even without --local-value-per-hour" "$OUT7"
fi

# =====================================================================
# Break-even WITH --local-value-per-hour: a verdict is printed
# =====================================================================
OUT8="$(run_estimate --target TargetA --provider stubprov --server-type testx --location testloc1 --local-value-per-hour 100)"
if echo "$OUT8" | grep -q "^Verdict:"; then
  common_test_pass "break-even with --local-value-per-hour prints a verdict"
else
  common_test_fail "break-even with --local-value-per-hour prints a verdict" "$OUT8"
fi

# =====================================================================
# Cost samples are billed figures only: a no-resource record's explicit 0 and an unknown
# record's null never move the range.
# =====================================================================
runstate_open "run-e1" "lbl-e1" "stubprov" "testx" "testloc1" "/tmp/x" "TargetE" >/dev/null
F_E1="$(_runstate_file run-e1)"
jq '.opened_at = "2026-01-04T00:00:00Z" | .closed_at = "2026-01-04T01:00:00Z" | .cost_usd = 2.25 | .cost_basis = "billed-hours"' "$F_E1" > "${F_E1}.new" && mv "${F_E1}.new" "$F_E1"
OUT9_BEFORE="$(run_estimate --target TargetE --provider stubprov --server-type testx --location testloc1 | grep '^Compute cost:')"

runstate_open "run-e2" "lbl-e2" "stubprov" "testx" "testloc1" "/tmp/x" "TargetE" >/dev/null
F_E2="$(_runstate_file run-e2)"
jq '.opened_at = "2026-01-05T00:00:00Z" | .closed_at = "2026-01-05T00:00:06Z" | .cost_usd = 0 | .cost_basis = "no-resource"' "$F_E2" > "${F_E2}.new" && mv "${F_E2}.new" "$F_E2"
runstate_open "run-e3" "lbl-e3" "stubprov" "testx" "testloc1" "/tmp/x" "TargetE" >/dev/null
F_E3="$(_runstate_file run-e3)"
jq '.opened_at = "2026-01-06T00:00:00Z" | .closed_at = "2026-01-06T00:44:11Z" | .cost_usd = null | .cost_basis = "unknown" | .cost_unknown_reason = "server-gone-before-reap"' "$F_E3" > "${F_E3}.new" && mv "${F_E3}.new" "$F_E3"
OUT9_AFTER="$(run_estimate --target TargetE --provider stubprov --server-type testx --location testloc1 | grep '^Compute cost:')"
if [ -n "$OUT9_BEFORE" ] && [ "$OUT9_BEFORE" = "$OUT9_AFTER" ] && grep -qF '$2.25 - $2.25' <<<"$OUT9_AFTER"; then
  common_test_pass "cost samples: a zero-cost no-resource record and an unknown-cost record do not move the estimate range"
else
  common_test_fail "cost samples: a zero-cost no-resource record and an unknown-cost record do not move the estimate range" "before=[$OUT9_BEFORE] after=[$OUT9_AFTER]"
fi

# =====================================================================
# .targets membership (Decision 3/4): --target NAME matches a multi-target record by
# membership, and the matched run's output names the share count beside the whole-run cost --
# never a divided figure.
# =====================================================================
runstate_open "run-f1" "lbl-f1" "stubprov" "testx" "testloc1" "/tmp/x" "TargetF" "TargetG" >/dev/null
F_F1="$(_runstate_file run-f1)"
jq '.opened_at = "2026-01-07T00:00:00Z" | .closed_at = "2026-01-07T01:00:00Z" | .cost_usd = 0.4431 | .cost_basis = "billed-hours"' "$F_F1" > "${F_F1}.new" && mv "${F_F1}.new" "$F_F1"
OUT10="$(run_estimate --target TargetG --provider stubprov --server-type testx --location testloc1)"
if grep -qF '$0.4431 - $0.4431' <<<"$OUT10" && echo "$OUT10" | grep -qi "shared with 2 targets"; then
  common_test_pass "--target TargetG matches run-f1 by membership in .targets, and the output names the share count beside the whole-run (never divided) cost"
else
  common_test_fail "--target TargetG matches run-f1 by membership in .targets, and the output names the share count beside the whole-run (never divided) cost" "$OUT10"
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
