#!/usr/bin/env bash
# test-gate-contention-tagging.sh - Regression suite for load-aware gate verdicts: a
# load-correlated timeout kill on ANY gate (never only gate 8) reports `[INDETERMINATE]` as a
# non-blocking WARN-FINDING rather than charging `FAILURES`, while an un-correlated kill still
# FAILs with the pre-existing blocking accounting.
#
# Fixture: `gate_store_fixture_build` (already proven by test-gate-registry-resolution.sh's
# case35-39) builds a path-mirrored, throwaway copy of verify-deploy.sh + lib/ + lint/ +
# gate-registry.data with one extra synthetic gate appended -- this suite post-edits that one
# appended row/function (timeout_s 30 -> 1, body replaced with a deliberate stall) rather than
# rebuilding the scaffold from scratch. Load is injected deterministically via
# GREG_LOADAVG_OVERRIDE (lib/gate-registry-lib.sh's own test-only hook), never this host's real
# ambient load -- the whole point is a result independent of host contention.
#
# Cases: a killed gate under seeded HIGH load reports [INDETERMINATE] (CHECKS increments,
# FAILURES does not, overall exit is 0/PASS, the summary names the indeterminate count, and the
# gate is still dirty-listed so --skip-unchanged never caches a warm pass over it); the SAME
# killed gate under seeded LOW load still FAILs with the pre-existing accounting (CHECKS and
# FAILURES both increment, exit 1/FAIL, the blocking FINDING TIMEOUT line is present); the two
# runs' exit status and summary text distinguish the shapes; the same INDETERMINATE behavior
# holds under the concurrent pool path (--jobs > 1); and gate 8's own pre-existing, independent
# annotation path (GATE8_CONTENTION_DETECTED, unrelated to this generalized rc=124 mechanism) is
# untouched by this generalization (confirmed by code-presence, not re-run -- test-gate-lock.sh
# already owns gate 8's own live-contention behavior).
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
CORE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
GSF_LIB="$CORE_DIR/lib/gate-store-fixture-lib.sh"

if [ ! -f "$GSF_LIB" ]; then
  echo "ERROR: expected $GSF_LIB" >&2
  exit 2
fi
# shellcheck source=../lib/gate-store-fixture-lib.sh
source "$GSF_LIB"

PASSED=0
FAILED=0

common_test_workdir_init
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

build_stalling_fixture() {
  # Usage: build_stalling_fixture <dest_root_suffix> -> prints the copied verify-deploy.sh path
  local dest_root="$WORKDIR/$1"
  local extra_id=901
  local vd_copy data_copy lib_copy
  vd_copy="$(gate_store_fixture_build "$dest_root" "$extra_id" "Stalling contention probe")" || return 1
  data_copy="$(dirname "$vd_copy")/gate-registry.data"
  lib_copy="$(dirname "$vd_copy")/lib/gate-registry-lib.sh"

  # Shorten the appended row's timeout_s from 30 to 1 (TAB-separated field 6) -- this suite's
  # whole point is a cheap, fast kill, not a real 30s wait.
  awk -F'\t' -v OFS='\t' -v id="$extra_id" '{ if ($1 == id) { $6 = "1" }; print }' "$data_copy" > "$data_copy.tmp"
  mv "$data_copy.tmp" "$data_copy"

  # Replace the generated always-passing body (`pass "... (fixture)"`) with a deliberate stall,
  # in BOTH copies (gate-store-fixture-lib.sh's own header explains why the function is
  # duplicated into verify-deploy.sh's own text: lint-gate-registry.sh's Check A greps
  # verify-deploy.sh's text only).
  sed -i 's/^pass "Stalling contention probe (fixture)"$/sleep 30/' "$lib_copy" "$vd_copy"

  echo "$vd_copy"
}

run_fixture() {
  # Usage: run_fixture <verify_deploy_path> <loadavg_override> [extra flags...]
  # TARGET is the REAL repo root (a real .claude/ deploy tree + agent-system/extensions),
  # mirroring test-gate-registry-resolution.sh's own case36/37 convention: the fixture's job is
  # only to supply an ALTERNATE verify-deploy.sh + gate-registry.data (with the one extra gate
  # appended), not an alternate TARGET.
  local vd="$1" load="$2"; shift 2
  GREG_LOADAVG_OVERRIDE="$load" bash "$vd" --findings --jobs 1 --only-gate 901 --quiet "$@" "$REPO_ROOT" 2>&1
}

# --- Case 1: a killed gate under seeded HIGH load (>= the 2.0 default) reports [INDETERMINATE],
# not [FAIL] -----------------------------------------------------------------------------------
VD1="$(build_stalling_fixture fixture1)"
out1="$(run_fixture "$VD1" "5.0")"; rc1=$?
if echo "$out1" | grep -q "\[INDETERMINATE\] gate901 (.*) exceeded its 1s timeout and was killed -- entry load 5.0"; then
  common_test_pass "case1: a killed gate reports [INDETERMINATE] under seeded high load (5.0 >= 2.0), naming the gate, function, timeout_s, and tripped load sample"
else
  common_test_fail "case1: expected an [INDETERMINATE] gate901 line under high load" "$out1"
fi
if echo "$out1" | grep -q "^WARN-FINDING gate901 \[INDETERMINATE\]"; then
  common_test_pass "case1: the INDETERMINATE verdict reaches FINDINGS_LIST on the non-blocking WARN-FINDING channel"
else
  common_test_fail "case1: expected a WARN-FINDING gate901 [INDETERMINATE] line" "$out1"
fi
if ! echo "$out1" | grep -q "^FINDING gate901 TIMEOUT:"; then
  common_test_pass "case1: the blocking FINDING TIMEOUT line is NOT present for an indeterminate verdict"
else
  common_test_fail "case1: did not expect a blocking FINDING gate901 TIMEOUT line under an indeterminate verdict" "$out1"
fi
if [ "$rc1" -eq 0 ]; then
  common_test_pass "case1: overall exit status is 0 (PASS) -- an indeterminate-only run never fails on FAILURES alone"
else
  common_test_fail "case1: expected exit 0 (PASS) for an indeterminate-only run, got rc=$rc1" "$out1"
fi
if echo "$out1" | grep -qE '\[verify-deploy\] PASS -- 1 check\(s\), 0 failure\(s\) \(1 gate\(s\) indeterminate'; then
  common_test_pass "case1: the summary line names the indeterminate count so an all-indeterminate run is never mistaken for a clean pass on sight"
else
  common_test_fail "case1: expected the summary line to name '1 gate(s) indeterminate'" "$out1"
fi

# --- Case 2: the SAME gate under seeded LOW load (well under 2.0) still FAILs with the
# pre-existing accounting ------------------------------------------------------------------------
VD2="$(build_stalling_fixture fixture2)"
out2="$(run_fixture "$VD2" "0.1")"; rc2=$?
if ! echo "$out2" | grep -q "\[INDETERMINATE\]"; then
  common_test_pass "case2: a killed gate does NOT report [INDETERMINATE] under seeded low load (0.1 < 2.0)"
else
  common_test_fail "case2: unexpected [INDETERMINATE] tag under low load" "$out2"
fi
if echo "$out2" | grep -q "^FINDING gate901 TIMEOUT:"; then
  common_test_pass "case2: the real blocking TIMEOUT FINDING is still present under low load (pre-existing accounting unchanged)"
else
  common_test_fail "case2: expected the real TIMEOUT FINDING to still be present" "$out2"
fi
if [ "$rc2" -eq 1 ]; then
  common_test_pass "case2: overall exit status is 1 (FAIL), exactly the pre-existing behavior for an un-correlated kill"
else
  common_test_fail "case2: expected exit 1 (FAIL) under low load, got rc=$rc2" "$out2"
fi

# --- Case 3: exit status and summary distinguish the two shapes --------------------------------
if [ "$rc1" -ne "$rc2" ] && [ "$rc1" -eq 0 ] && [ "$rc2" -eq 1 ]; then
  common_test_pass "case3: exit status distinguishes the indeterminate run (0) from the failed run (1)"
else
  common_test_fail "case3: expected a divergent exit status (rc1=$rc1 should be 0, rc2=$rc2 should be 1)"
fi
if echo "$out1" | grep -q "indeterminate" && ! echo "$out2" | grep -q "indeterminate"; then
  common_test_pass "case3: only the high-load run's summary mentions 'indeterminate'"
else
  common_test_fail "case3: expected 'indeterminate' to appear in the high-load summary only"
fi

# --- Case 4: the indeterminate gate is still dirty-listed -- --skip-unchanged must never write
# (or trust) a cache entry on the strength of a load-correlated kill it never actually measured --
CACHE_FILE="$REPO_ROOT/specs/.gate-cache/gate901.json"
rm -f "$CACHE_FILE"
VD4="$(build_stalling_fixture fixture4)"
run_fixture "$VD4" "5.0" --skip-unchanged >/dev/null
if [ ! -f "$CACHE_FILE" ]; then
  common_test_pass "case4: an INDETERMINATE verdict under --skip-unchanged never writes a cache entry (still dirty-listed)"
else
  common_test_fail "case4: expected no cache entry written after an INDETERMINATE verdict" "$(cat "$CACHE_FILE" 2>/dev/null)"
fi
rm -f "$CACHE_FILE"

# --- Case 5: the SAME indeterminate behavior holds under the concurrent pool path (--jobs > 1),
# exercising _greg_pool_job's own entryload.$id/killload.$id file writes -- cases 1-4 above only
# exercised the sequential path's direct _greg_load_1min calls, a structurally different code
# path. -------------------------------------------------------------------------------------------
VD5="$(build_stalling_fixture fixture5)"
out5="$(GREG_LOADAVG_OVERRIDE=5.0 bash "$VD5" --findings --jobs 2 --only-gate 901 --quiet "$REPO_ROOT" 2>&1)"; rc5=$?
if echo "$out5" | grep -q "\[INDETERMINATE\] gate901" && echo "$out5" | grep -q "^WARN-FINDING gate901 \[INDETERMINATE\]" \
   && ! echo "$out5" | grep -q "^FINDING gate901 TIMEOUT:" && [ "$rc5" -eq 0 ]; then
  common_test_pass "case5: the concurrent-pool path (--jobs 2) reports [INDETERMINATE] identically to the sequential path"
else
  common_test_fail "case5: expected an [INDETERMINATE] gate901 line, a WARN-FINDING, no blocking FINDING, and exit 0 under --jobs 2 (rc=$rc5)" "$out5"
fi

# --- Case 6: gate 8's own pre-existing, independent annotation path is untouched ----------------
# Code-presence check only (live re-exercise is test-gate-lock.sh's own job, already covering
# gate 8's real contention behavior) -- confirms this generalization did not remove or rename
# gate 8's own bespoke GATE8_CONTENTION_DETECTED/_gate8_load_1min mechanism while adding the
# generic one.
if grep -q "GATE8_CONTENTION_DETECTED" "$CORE_DIR/verify-deploy.sh" && grep -q "_gate8_load_1min" "$CORE_DIR/verify-deploy.sh"; then
  common_test_pass "case6: gate 8's own pre-existing contention-detection code is still present, unremoved by this generalization"
else
  common_test_fail "case6: gate 8's own pre-existing contention-detection code appears to have been removed"
fi

echo ""
echo "$PASSED passed, $FAILED failed"
[ "$FAILED" -eq 0 ] && exit 0 || exit 1
