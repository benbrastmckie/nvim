#!/usr/bin/env bash
# test-solver-offload-policy.sh - Regression suite for solver-offload-policy-lib.sh. Builds its
# own scratch policy files under WORKDIR (via SOLVER_OFFLOAD_POLICY_FILE), so the real tracked
# offload-policy.json is never touched. Self-contained: it spawns no heavyweight build or
# verification tool, so it runs the same way standalone or under the shared suite runner.
#
# Covers: present (valid ceiling + shape), absent (no file), malformed (unparseable JSON), and
# ceiling-missing (valid JSON, no numeric ceiling_usd) -- every case must behave identically
# from the caller's point of view: a non-zero return with NO stdout means "nothing is
# offloaded".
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
  echo "ERROR: test-solver-offload-policy.sh cannot locate lib/common.sh at any candidate path" >&2
  exit 2
fi
# shellcheck source=/dev/null
source "$COMMON_SH"

POLICY_LIB="${LIB_DIR}/solver-offload-policy-lib.sh"
[ -f "$POLICY_LIB" ] || { echo "ERROR: expected file at $POLICY_LIB" >&2; exit 2; }
# shellcheck source=/dev/null
source "$POLICY_LIB"

PASSED=0
FAILED=0

common_test_workdir_init

# =====================================================================
# Case 1: present, valid -- ceiling and default_shape both read back correctly.
# =====================================================================
PRESENT_FILE="${WORKDIR}/present-policy.json"
cat > "$PRESENT_FILE" <<'EOF'
{
  "ceiling_usd": 7.5,
  "currency": "USD",
  "default_shape": {"provider": "hetzner", "server_type": "ccx43", "location": "hel1"},
  "read_at": "2026-12-10",
  "source": "test fixture"
}
EOF
export SOLVER_OFFLOAD_POLICY_FILE="$PRESENT_FILE"

CEILING="$(solver_offload_ceiling_usd)"
RC_CEILING=$?
if [ "$RC_CEILING" -eq 0 ] && [ "$CEILING" = "7.5" ]; then
  common_test_pass "present policy: solver_offload_ceiling_usd reads the ceiling"
else
  common_test_fail "present policy: solver_offload_ceiling_usd reads the ceiling" "rc=$RC_CEILING ceiling=$CEILING"
fi

SHAPE="$(solver_offload_default_shape)"
RC_SHAPE=$?
if [ "$RC_SHAPE" -eq 0 ] && echo "$SHAPE" | jq -e '.provider == "hetzner" and .server_type == "ccx43" and .location == "hel1"' >/dev/null 2>&1; then
  common_test_pass "present policy: solver_offload_default_shape reads the shape"
else
  common_test_fail "present policy: solver_offload_default_shape reads the shape" "rc=$RC_SHAPE shape=$SHAPE"
fi

# =====================================================================
# Case 2: absent -- no file at the resolved path. Both readers return 1 with no stdout.
# =====================================================================
export SOLVER_OFFLOAD_POLICY_FILE="${WORKDIR}/does-not-exist-policy.json"

OUT_ABSENT_CEILING="$(solver_offload_ceiling_usd 2>/dev/null)"
RC_ABSENT_CEILING=$?
if [ "$RC_ABSENT_CEILING" -ne 0 ] && [ -z "$OUT_ABSENT_CEILING" ]; then
  common_test_pass "absent policy: solver_offload_ceiling_usd returns non-zero with no output"
else
  common_test_fail "absent policy: solver_offload_ceiling_usd returns non-zero with no output" "rc=$RC_ABSENT_CEILING out=$OUT_ABSENT_CEILING"
fi

OUT_ABSENT_SHAPE="$(solver_offload_default_shape 2>/dev/null)"
RC_ABSENT_SHAPE=$?
if [ "$RC_ABSENT_SHAPE" -ne 0 ] && [ -z "$OUT_ABSENT_SHAPE" ]; then
  common_test_pass "absent policy: solver_offload_default_shape returns non-zero with no output"
else
  common_test_fail "absent policy: solver_offload_default_shape returns non-zero with no output" "rc=$RC_ABSENT_SHAPE out=$OUT_ABSENT_SHAPE"
fi

# =====================================================================
# Case 3: malformed -- unparseable JSON. Non-zero, no output, stderr names the file.
# =====================================================================
MALFORMED_FILE="${WORKDIR}/malformed-policy.json"
printf '{ this is not valid json' > "$MALFORMED_FILE"
export SOLVER_OFFLOAD_POLICY_FILE="$MALFORMED_FILE"

OUT_MALFORMED="$(solver_offload_ceiling_usd 2>"${WORKDIR}/malformed.stderr")"
RC_MALFORMED=$?
STDERR_MALFORMED="$(cat "${WORKDIR}/malformed.stderr")"
if [ "$RC_MALFORMED" -ne 0 ] && [ -z "$OUT_MALFORMED" ] && echo "$STDERR_MALFORMED" | grep -q "malformed JSON"; then
  common_test_pass "malformed policy: non-zero, no output, stderr names the malformed file"
else
  common_test_fail "malformed policy: non-zero, no output, stderr names the malformed file" "rc=$RC_MALFORMED out=$OUT_MALFORMED stderr=$STDERR_MALFORMED"
fi

# =====================================================================
# Case 4: ceiling-missing -- valid JSON, but no numeric ceiling_usd field at all.
# =====================================================================
NOCEILING_FILE="${WORKDIR}/noceiling-policy.json"
cat > "$NOCEILING_FILE" <<'EOF'
{
  "default_shape": {"provider": "hetzner", "server_type": "ccx43", "location": "hel1"}
}
EOF
export SOLVER_OFFLOAD_POLICY_FILE="$NOCEILING_FILE"

OUT_NOCEILING="$(solver_offload_ceiling_usd 2>"${WORKDIR}/noceiling.stderr")"
RC_NOCEILING=$?
STDERR_NOCEILING="$(cat "${WORKDIR}/noceiling.stderr")"
if [ "$RC_NOCEILING" -ne 0 ] && [ -z "$OUT_NOCEILING" ] && echo "$STDERR_NOCEILING" | grep -q "no numeric ceiling_usd"; then
  common_test_pass "ceiling-missing policy: non-zero, no output, stderr names the missing ceiling"
else
  common_test_fail "ceiling-missing policy: non-zero, no output, stderr names the missing ceiling" "rc=$RC_NOCEILING out=$OUT_NOCEILING stderr=$STDERR_NOCEILING"
fi

# A ceiling-missing file also fails solver_offload_default_shape -- the whole policy is treated
# as absent once ceiling_usd fails validation, never partially trusted.
OUT_NOCEILING_SHAPE="$(solver_offload_default_shape 2>/dev/null)"
RC_NOCEILING_SHAPE=$?
if [ "$RC_NOCEILING_SHAPE" -ne 0 ] && [ -z "$OUT_NOCEILING_SHAPE" ]; then
  common_test_pass "ceiling-missing policy: solver_offload_default_shape also refuses (whole-policy, not partial, validation)"
else
  common_test_fail "ceiling-missing policy: solver_offload_default_shape also refuses" "rc=$RC_NOCEILING_SHAPE out=$OUT_NOCEILING_SHAPE"
fi

unset SOLVER_OFFLOAD_POLICY_FILE

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
