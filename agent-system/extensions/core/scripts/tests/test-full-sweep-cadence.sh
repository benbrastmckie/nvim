#!/usr/bin/env bash
# test-full-sweep-cadence.sh - Unit coverage for scripts/lib/full-sweep-cadence-lib.sh, the
# compensating mechanism context/contracts/batch-gate-stage.md named as not yet built when it
# rejected --gate8-touched. See that library's own header for the full ledger shape and
# function contracts. test-orchestrate-batch-gate.sh's own Cases 40-43 cover the INTEGRATION
# (wiring into orchestrate-batch-gate.sh's Capture/Confirm close); this suite covers the
# library's own functions directly, in isolation, with more exhaustive edge cases.
#
# Coverage:
#   full_sweep_cadence_bound_sec   -- default value; env-overridable.
#   full_sweep_cadence_is_owed     -- missing ledger -> owed; fresh open row -> not owed; aged
#                                      open row -> owed; malformed line -> owed; a DISCHARGED row
#                                      (even if old) -> not owed via that row alone; empty file
#                                      (valid JSON array of zero lines) -> not owed.
#   full_sweep_cadence_record_narrowed -- appends an open row; idempotent within one session;
#                                      a DIFFERENT session's own call still appends its own row
#                                      (not deduplicated across sessions); fail-open on an
#                                      unwritable directory.
#   full_sweep_cadence_discharge   -- stamps every open row; returns the discharged count; a
#                                      second call (nothing open) returns 0; a missing ledger
#                                      returns 0 without creating one; never touches an
#                                      already-discharged row's own timestamp.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
CORE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
LIB="$CORE_DIR/lib/full-sweep-cadence-lib.sh"

if [[ ! -f "$LIB" ]]; then
  echo "ERROR: expected $LIB" >&2
  exit 2
fi

# shellcheck source=/dev/null
source "$LIB"

PASSED=0
FAILED=0

common_test_workdir_init

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# full_sweep_cadence_bound_sec
# ═══════════════════════════════════════════════════════════════════════════════════════════════

default_bound="$(full_sweep_cadence_bound_sec)"
if [ "$default_bound" = "86400" ]; then
  common_test_pass "full_sweep_cadence_bound_sec: defaults to 86400 (24h)"
else
  common_test_fail "full_sweep_cadence_bound_sec: expected default 86400, got '$default_bound'"
fi

override_bound="$(FULL_SWEEP_CADENCE_MAX_AGE_SEC=3600 full_sweep_cadence_bound_sec)"
if [ "$override_bound" = "3600" ]; then
  common_test_pass "full_sweep_cadence_bound_sec: env-overridable"
else
  common_test_fail "full_sweep_cadence_bound_sec: expected override 3600, got '$override_bound'"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# full_sweep_cadence_is_owed
# ═══════════════════════════════════════════════════════════════════════════════════════════════

ROOT1="$WORKDIR/root1"
mkdir -p "$ROOT1"
owed1="$(full_sweep_cadence_is_owed "$ROOT1")"
if [ "$owed1" = "true" ]; then
  common_test_pass "full_sweep_cadence_is_owed: a missing ledger fail-safes to owed=true"
else
  common_test_fail "full_sweep_cadence_is_owed: expected true for a missing ledger, got '$owed1'"
fi

full_sweep_cadence_record_narrowed "$ROOT1" "sessA"
owed2="$(full_sweep_cadence_is_owed "$ROOT1")"
if [ "$owed2" = "false" ]; then
  common_test_pass "full_sweep_cadence_is_owed: a freshly-recorded open row is not yet owed"
else
  common_test_fail "full_sweep_cadence_is_owed: expected false for a fresh open row, got '$owed2'"
fi

LEDGER1="${ROOT1}/specs/.orchestration/full-sweep-cadence.jsonl"
printf '%s\n' '{"recorded_ts": "2020-01-01T00:00:00Z", "discharged_ts": null, "scope": "narrowed", "session_id": "sess_old"}' \
  > "$LEDGER1"
owed3="$(full_sweep_cadence_is_owed "$ROOT1")"
if [ "$owed3" = "true" ]; then
  common_test_pass "full_sweep_cadence_is_owed: an open row older than the bound is owed"
else
  common_test_fail "full_sweep_cadence_is_owed: expected true for an aged open row, got '$owed3'"
fi

printf 'this is not json at all {{{\n' > "$LEDGER1"
owed4="$(full_sweep_cadence_is_owed "$ROOT1")"
if [ "$owed4" = "true" ]; then
  common_test_pass "full_sweep_cadence_is_owed: a malformed line fail-safes to owed=true"
else
  common_test_fail "full_sweep_cadence_is_owed: expected true for a malformed ledger, got '$owed4'"
fi

NOW_TS="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
printf '%s\n' "{\"recorded_ts\": \"2020-01-01T00:00:00Z\", \"discharged_ts\": \"${NOW_TS}\", \"scope\": \"narrowed\", \"session_id\": \"sess_old2\"}" \
  > "$LEDGER1"
owed5="$(full_sweep_cadence_is_owed "$ROOT1")"
if [ "$owed5" = "false" ]; then
  common_test_pass "full_sweep_cadence_is_owed: an old but DISCHARGED row alone is not owed"
else
  common_test_fail "full_sweep_cadence_is_owed: expected false for an old-but-discharged-only ledger, got '$owed5'"
fi

: > "$LEDGER1"
owed6="$(full_sweep_cadence_is_owed "$ROOT1")"
if [ "$owed6" = "false" ]; then
  common_test_pass "full_sweep_cadence_is_owed: an empty (zero-line) ledger file is not owed"
else
  common_test_fail "full_sweep_cadence_is_owed: expected false for an empty ledger file, got '$owed6'"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# full_sweep_cadence_record_narrowed
# ═══════════════════════════════════════════════════════════════════════════════════════════════

ROOT2="$WORKDIR/root2"
mkdir -p "$ROOT2"
LEDGER2="${ROOT2}/specs/.orchestration/full-sweep-cadence.jsonl"
rm -f "$LEDGER2"
full_sweep_cadence_record_narrowed "$ROOT2" "sessB"
full_sweep_cadence_record_narrowed "$ROOT2" "sessB"
count_same_session="$(wc -l < "$LEDGER2" 2>/dev/null || echo 0)"
if [ "$count_same_session" -eq 1 ]; then
  common_test_pass "full_sweep_cadence_record_narrowed: idempotent within one session (two calls, one row)"
else
  common_test_fail "full_sweep_cadence_record_narrowed: expected 1 row after two same-session calls, got $count_same_session"
fi

full_sweep_cadence_record_narrowed "$ROOT2" "sessC"
count_two_sessions="$(wc -l < "$LEDGER2" 2>/dev/null || echo 0)"
if [ "$count_two_sessions" -eq 2 ]; then
  common_test_pass "full_sweep_cadence_record_narrowed: a different session's own call appends its own row (no cross-session dedup)"
else
  common_test_fail "full_sweep_cadence_record_narrowed: expected 2 rows after a second session's call, got $count_two_sessions"
fi

ROOT3="$WORKDIR/root3-unwritable"
mkdir -p "$ROOT3/specs/.orchestration"
chmod 000 "$ROOT3/specs/.orchestration"
full_sweep_cadence_record_narrowed "$ROOT3" "sessD"
record_rc=$?
chmod 755 "$ROOT3/specs/.orchestration"
if [ "$record_rc" -eq 0 ] && [ ! -f "${ROOT3}/specs/.orchestration/full-sweep-cadence.jsonl" ]; then
  common_test_pass "full_sweep_cadence_record_narrowed: fail-open on an unwritable directory (rc=0, no row written)"
else
  common_test_fail "full_sweep_cadence_record_narrowed: expected fail-open rc=0 and no row on an unwritable directory (rc=$record_rc)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# full_sweep_cadence_discharge
# ═══════════════════════════════════════════════════════════════════════════════════════════════

ROOT4="$WORKDIR/root4"
LEDGER4="${ROOT4}/specs/.orchestration/full-sweep-cadence.jsonl"
mkdir -p "$(dirname "$LEDGER4")"
rm -f "$LEDGER4"
printf '%s\n' \
  '{"recorded_ts": "2026-01-01T00:00:00Z", "discharged_ts": null, "scope": "narrowed", "session_id": "s1"}' \
  '{"recorded_ts": "2026-01-02T00:00:00Z", "discharged_ts": null, "scope": "narrowed", "session_id": "s2"}' \
  > "$LEDGER4"
discharge_ts="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
discharged_count="$(full_sweep_cadence_discharge "$ROOT4" "$discharge_ts")"
if [ "$discharged_count" = "2" ]; then
  common_test_pass "full_sweep_cadence_discharge: stamps every open row, returns the discharged count (2)"
else
  common_test_fail "full_sweep_cadence_discharge: expected discharged count 2, got '$discharged_count'"
fi
if jq -s 'all(.[]; .discharged_ts != null)' "$LEDGER4" | grep -q true; then
  common_test_pass "full_sweep_cadence_discharge: every row now carries a non-null discharged_ts"
else
  common_test_fail "full_sweep_cadence_discharge: expected every row discharged: $(cat "$LEDGER4")"
fi

discharged_count2="$(full_sweep_cadence_discharge "$ROOT4" "$discharge_ts")"
if [ "$discharged_count2" = "0" ]; then
  common_test_pass "full_sweep_cadence_discharge: a second call with nothing open returns 0"
else
  common_test_fail "full_sweep_cadence_discharge: expected 0 on a second call, got '$discharged_count2'"
fi

ROOT5="$WORKDIR/root5-missing"
mkdir -p "$ROOT5"
discharged_count3="$(full_sweep_cadence_discharge "$ROOT5" "$discharge_ts")"
if [ "$discharged_count3" = "0" ] && [ ! -f "${ROOT5}/specs/.orchestration/full-sweep-cadence.jsonl" ]; then
  common_test_pass "full_sweep_cadence_discharge: a missing ledger returns 0 and creates no file"
else
  common_test_fail "full_sweep_cadence_discharge: expected 0 and no file for a missing ledger, got '$discharged_count3'"
fi

# A row discharged at T1 keeps its own T1 timestamp even after a LATER discharge call that finds
# nothing new open (the `if .discharged_ts == null then ... else . end` guard in the library).
first_stamp="$(jq -r '.discharged_ts' "$LEDGER4" | head -1)"
sleep 1
full_sweep_cadence_discharge "$ROOT4" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" >/dev/null
second_stamp="$(jq -r '.discharged_ts' "$LEDGER4" | head -1)"
if [ "$first_stamp" = "$second_stamp" ]; then
  common_test_pass "full_sweep_cadence_discharge: never overwrites an already-discharged row's own timestamp"
else
  common_test_fail "full_sweep_cadence_discharge: expected the discharged timestamp to stay stable (first='$first_stamp' second='$second_stamp')"
fi

echo ""
echo "Results: $PASSED passed, $FAILED failed"
[ "$FAILED" -eq 0 ]
