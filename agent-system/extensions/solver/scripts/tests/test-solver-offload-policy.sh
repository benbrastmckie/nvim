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

# =====================================================================
# Case 5: default_solve_site -- present `cloud`, present `local`, absent, and an
# unrecognized value.
#
# The two "and both other readers still read" assertions below are the ones that pin the
# INDEPENDENT FAILURE decision: default_solve_site is deliberately NOT part of
# solver_offload_policy_read's whole-policy gate, so a typo in it must degrade to "site
# unresolved, behaviour unchanged" rather than to "nothing is offloaded". Without these two
# assertions, folding the field into that gate would pass the suite while silently turning a
# one-character typo into a total offload stop.
# =====================================================================
SITE_CLOUD_FILE="${WORKDIR}/site-cloud-policy.json"
cat > "$SITE_CLOUD_FILE" <<'EOF'
{
  "ceiling_usd": 7.5,
  "default_solve_site": "cloud",
  "default_shape": {"provider": "stubprov", "server_type": "ccx43", "location": "hel1"}
}
EOF
export SOLVER_OFFLOAD_POLICY_FILE="$SITE_CLOUD_FILE"

SITE_CLOUD="$(solver_offload_default_solve_site)"
RC_SITE_CLOUD=$?
if [ "$RC_SITE_CLOUD" -eq 0 ] && [ "$SITE_CLOUD" = "cloud" ]; then
  common_test_pass "default_solve_site=cloud: reader echoes 'cloud' and returns 0"
else
  common_test_fail "default_solve_site=cloud: reader echoes 'cloud' and returns 0" "rc=$RC_SITE_CLOUD site=$SITE_CLOUD"
fi

SITE_LOCAL_FILE="${WORKDIR}/site-local-policy.json"
cat > "$SITE_LOCAL_FILE" <<'EOF'
{
  "ceiling_usd": 7.5,
  "default_solve_site": "local",
  "default_shape": {"provider": "stubprov", "server_type": "ccx43", "location": "hel1"}
}
EOF
export SOLVER_OFFLOAD_POLICY_FILE="$SITE_LOCAL_FILE"

SITE_LOCAL="$(solver_offload_default_solve_site)"
RC_SITE_LOCAL=$?
if [ "$RC_SITE_LOCAL" -eq 0 ] && [ "$SITE_LOCAL" = "local" ]; then
  common_test_pass "default_solve_site=local: reader echoes 'local' and returns 0"
else
  common_test_fail "default_solve_site=local: reader echoes 'local' and returns 0" "rc=$RC_SITE_LOCAL site=$SITE_LOCAL"
fi

# Absent field: non-zero, no stdout, and NO stderr note -- an absent field is the documented
# normal state for a policy written before this field existed, not a defect to flag.
SITE_ABSENT_FILE="${WORKDIR}/site-absent-policy.json"
cat > "$SITE_ABSENT_FILE" <<'EOF'
{
  "ceiling_usd": 7.5,
  "default_shape": {"provider": "stubprov", "server_type": "ccx43", "location": "hel1"}
}
EOF
export SOLVER_OFFLOAD_POLICY_FILE="$SITE_ABSENT_FILE"

OUT_SITE_ABSENT="$(solver_offload_default_solve_site 2>"${WORKDIR}/site-absent.stderr")"
RC_SITE_ABSENT=$?
STDERR_SITE_ABSENT="$(cat "${WORKDIR}/site-absent.stderr")"
if [ "$RC_SITE_ABSENT" -ne 0 ] && [ -z "$OUT_SITE_ABSENT" ] && [ -z "$STDERR_SITE_ABSENT" ]; then
  common_test_pass "default_solve_site absent: non-zero, no stdout, and silent on stderr"
else
  common_test_fail "default_solve_site absent: non-zero, no stdout, and silent on stderr" "rc=$RC_SITE_ABSENT out=$OUT_SITE_ABSENT stderr=$STDERR_SITE_ABSENT"
fi

# INDEPENDENCE ASSERTION 1 (absent site): ceiling and shape both still read.
CEILING_SITE_ABSENT="$(solver_offload_ceiling_usd)"
RC_CSA=$?
SHAPE_SITE_ABSENT="$(solver_offload_default_shape)"
RC_SSA=$?
if [ "$RC_CSA" -eq 0 ] && [ "$CEILING_SITE_ABSENT" = "7.5" ] && [ "$RC_SSA" -eq 0 ] && [ -n "$SHAPE_SITE_ABSENT" ]; then
  common_test_pass "default_solve_site absent: solver_offload_ceiling_usd and solver_offload_default_shape both still read (independent failure)"
else
  common_test_fail "default_solve_site absent: ceiling and shape must both still read" "rc_ceiling=$RC_CSA ceiling=$CEILING_SITE_ABSENT rc_shape=$RC_SSA shape=$SHAPE_SITE_ABSENT"
fi

# Unrecognized value: non-zero, no stdout, and a stderr note naming the offending value.
SITE_BAD_FILE="${WORKDIR}/site-bad-policy.json"
cat > "$SITE_BAD_FILE" <<'EOF'
{
  "ceiling_usd": 7.5,
  "default_solve_site": "clod",
  "default_shape": {"provider": "stubprov", "server_type": "ccx43", "location": "hel1"}
}
EOF
export SOLVER_OFFLOAD_POLICY_FILE="$SITE_BAD_FILE"

OUT_SITE_BAD="$(solver_offload_default_solve_site 2>"${WORKDIR}/site-bad.stderr")"
RC_SITE_BAD=$?
STDERR_SITE_BAD="$(cat "${WORKDIR}/site-bad.stderr")"
if [ "$RC_SITE_BAD" -ne 0 ] && [ -z "$OUT_SITE_BAD" ] \
   && echo "$STDERR_SITE_BAD" | grep -q "clod" \
   && echo "$STDERR_SITE_BAD" | grep -q "site-bad-policy.json"; then
  common_test_pass "default_solve_site unrecognized: non-zero, no stdout, stderr names both the file and the offending value"
else
  common_test_fail "default_solve_site unrecognized: non-zero, no stdout, stderr names file and value" "rc=$RC_SITE_BAD out=$OUT_SITE_BAD stderr=$STDERR_SITE_BAD"
fi

# INDEPENDENCE ASSERTION 2 (invalid site): ceiling and shape both still read. This is the
# assertion that would fail if the site field were folded into the whole-policy gate.
CEILING_SITE_BAD="$(solver_offload_ceiling_usd)"
RC_CSB=$?
SHAPE_SITE_BAD="$(solver_offload_default_shape)"
RC_SSB=$?
if [ "$RC_CSB" -eq 0 ] && [ "$CEILING_SITE_BAD" = "7.5" ] && [ "$RC_SSB" -eq 0 ] && [ -n "$SHAPE_SITE_BAD" ]; then
  common_test_pass "default_solve_site unrecognized: solver_offload_ceiling_usd and solver_offload_default_shape both still read (independent failure)"
else
  common_test_fail "default_solve_site unrecognized: ceiling and shape must both still read" "rc_ceiling=$RC_CSB ceiling=$CEILING_SITE_BAD rc_shape=$RC_SSB shape=$SHAPE_SITE_BAD"
fi

# =====================================================================
# Case 6: campaign_ceiling_usd -- present, absent, non-numeric, and no file at all. The reader
# validates only its own field, in both directions: a bad campaign ceiling never stops the
# other readers, and a policy with no numeric ceiling_usd does not hide a readable campaign
# ceiling.
# =====================================================================
CAMP_FILE="${WORKDIR}/campaign-present-policy.json"
cat > "$CAMP_FILE" <<'EOF'
{
  "ceiling_usd": 5.0,
  "campaign_ceiling_usd": 10.00,
  "default_shape": {"provider": "stubprov", "server_type": "testx", "location": "testloc1"}
}
EOF
export SOLVER_OFFLOAD_POLICY_FILE="$CAMP_FILE"
CAMP="$(solver_offload_campaign_ceiling_usd 2>"${WORKDIR}/camp-present.err")"
RC_CAMP=$?
if [ "$RC_CAMP" -eq 0 ] && [ -n "$CAMP" ] && awk -v v="$CAMP" 'BEGIN { exit !(v == 10) }' && [ ! -s "${WORKDIR}/camp-present.err" ]; then
  common_test_pass "campaign_ceiling_usd present: reader echoes the number and returns 0"
else
  common_test_fail "campaign_ceiling_usd present: reader echoes the number and returns 0" "rc=$RC_CAMP out=$CAMP err=$(cat "${WORKDIR}/camp-present.err")"
fi

# Absent field: non-zero, no stdout, silent on stderr -- the documented "no cumulative check"
# state. PRESENT_FILE (Case 1) is a valid policy that simply predates the field.
export SOLVER_OFFLOAD_POLICY_FILE="$PRESENT_FILE"
CAMP_ABSENT="$(solver_offload_campaign_ceiling_usd 2>"${WORKDIR}/camp-absent.err")"
RC_CAMP_ABSENT=$?
if [ "$RC_CAMP_ABSENT" -ne 0 ] && [ -z "$CAMP_ABSENT" ] && [ ! -s "${WORKDIR}/camp-absent.err" ]; then
  common_test_pass "campaign_ceiling_usd absent: non-zero, no stdout, and silent on stderr"
else
  common_test_fail "campaign_ceiling_usd absent: non-zero, no stdout, and silent on stderr" "rc=$RC_CAMP_ABSENT out=$CAMP_ABSENT err=$(cat "${WORKDIR}/camp-absent.err")"
fi

# No file at all: same answer, same silence.
export SOLVER_OFFLOAD_POLICY_FILE="${WORKDIR}/does-not-exist-policy.json"
CAMP_NOFILE="$(solver_offload_campaign_ceiling_usd 2>"${WORKDIR}/camp-nofile.err")"
RC_CAMP_NOFILE=$?
if [ "$RC_CAMP_NOFILE" -ne 0 ] && [ -z "$CAMP_NOFILE" ] && [ ! -s "${WORKDIR}/camp-nofile.err" ]; then
  common_test_pass "campaign_ceiling_usd with no policy file: non-zero, no stdout, and silent on stderr"
else
  common_test_fail "campaign_ceiling_usd with no policy file: non-zero, no stdout, and silent on stderr" "rc=$RC_CAMP_NOFILE out=$CAMP_NOFILE err=$(cat "${WORKDIR}/camp-nofile.err")"
fi

# Non-numeric: non-zero, no stdout, stderr names the file and the offending value.
CAMP_BAD_FILE="${WORKDIR}/campaign-bad-policy.json"
cat > "$CAMP_BAD_FILE" <<'EOF'
{
  "ceiling_usd": 5.0,
  "campaign_ceiling_usd": "ten",
  "default_shape": {"provider": "stubprov", "server_type": "testx", "location": "testloc1"}
}
EOF
export SOLVER_OFFLOAD_POLICY_FILE="$CAMP_BAD_FILE"
CAMP_BAD="$(solver_offload_campaign_ceiling_usd 2>"${WORKDIR}/camp-bad.err")"
RC_CAMP_BAD=$?
if [ "$RC_CAMP_BAD" -ne 0 ] && [ -z "$CAMP_BAD" ] && grep -qF "$CAMP_BAD_FILE" "${WORKDIR}/camp-bad.err" && grep -qF '"ten"' "${WORKDIR}/camp-bad.err"; then
  common_test_pass "campaign_ceiling_usd non-numeric: non-zero, no stdout, stderr names both the file and the offending value"
else
  common_test_fail "campaign_ceiling_usd non-numeric: non-zero, no stdout, stderr names both the file and the offending value" "rc=$RC_CAMP_BAD out=$CAMP_BAD err=$(cat "${WORKDIR}/camp-bad.err")"
fi

# Independent failure, direction 1: the bad campaign ceiling stops none of the other readers.
CEILING_CAMP_BAD="$(solver_offload_ceiling_usd 2>/dev/null)"
RC_CCB=$?
SHAPE_CAMP_BAD="$(solver_offload_default_shape 2>/dev/null)"
RC_SCB=$?
if [ "$RC_CCB" -eq 0 ] && [ "$CEILING_CAMP_BAD" = "5.0" ] && [ "$RC_SCB" -eq 0 ] && [ -n "$SHAPE_CAMP_BAD" ]; then
  common_test_pass "campaign_ceiling_usd non-numeric: solver_offload_ceiling_usd and solver_offload_default_shape both still read (independent failure)"
else
  common_test_fail "campaign_ceiling_usd non-numeric: ceiling and shape must both still read" "rc_ceiling=$RC_CCB ceiling=$CEILING_CAMP_BAD rc_shape=$RC_SCB shape=$SHAPE_CAMP_BAD"
fi

# Independent failure, direction 2: a policy with NO numeric ceiling_usd still yields its
# campaign ceiling -- the cumulative bound does not vanish because the per-run one is missing.
CAMP_ONLY_FILE="${WORKDIR}/campaign-only-policy.json"
echo '{"campaign_ceiling_usd": 12.5}' > "$CAMP_ONLY_FILE"
export SOLVER_OFFLOAD_POLICY_FILE="$CAMP_ONLY_FILE"
CAMP_ONLY="$(solver_offload_campaign_ceiling_usd 2>/dev/null)"
RC_CAMP_ONLY=$?
if [ "$RC_CAMP_ONLY" -eq 0 ] && [ "$CAMP_ONLY" = "12.5" ] && ! solver_offload_ceiling_usd >/dev/null 2>&1; then
  common_test_pass "campaign_ceiling_usd reads from a policy with no numeric ceiling_usd (validates only its own field)"
else
  common_test_fail "campaign_ceiling_usd reads from a policy with no numeric ceiling_usd (validates only its own field)" "rc=$RC_CAMP_ONLY out=$CAMP_ONLY"
fi

unset SOLVER_OFFLOAD_POLICY_FILE

# =====================================================================
# solver_offload_sweep_destroy_enabled: always echoes "true" or "false", never returns non-zero
# or empty -- fail-closed in both directions.
# =====================================================================

# Absent field: a valid policy with no sweep_destroy_enabled key at all.
SWEEP_ABSENT_FILE="${WORKDIR}/sweep-absent-policy.json"
cat > "$SWEEP_ABSENT_FILE" <<'EOF'
{"ceiling_usd": 5.0, "default_shape": {"provider": "stubprov", "server_type": "testx", "location": "testloc1"}}
EOF
export SOLVER_OFFLOAD_POLICY_FILE="$SWEEP_ABSENT_FILE"
SWEEP_ABSENT="$(solver_offload_sweep_destroy_enabled)"
RC_SWEEP_ABSENT=$?
if [ "$RC_SWEEP_ABSENT" -eq 0 ] && [ "$SWEEP_ABSENT" = "false" ]; then
  common_test_pass "sweep_destroy_enabled absent field: echoes false"
else
  common_test_fail "sweep_destroy_enabled absent field: echoes false" "rc=$RC_SWEEP_ABSENT out=$SWEEP_ABSENT"
fi

# Explicit false.
SWEEP_FALSE_FILE="${WORKDIR}/sweep-false-policy.json"
cat > "$SWEEP_FALSE_FILE" <<'EOF'
{"ceiling_usd": 5.0, "sweep_destroy_enabled": false}
EOF
export SOLVER_OFFLOAD_POLICY_FILE="$SWEEP_FALSE_FILE"
SWEEP_FALSE="$(solver_offload_sweep_destroy_enabled)"
RC_SWEEP_FALSE=$?
if [ "$RC_SWEEP_FALSE" -eq 0 ] && [ "$SWEEP_FALSE" = "false" ]; then
  common_test_pass "sweep_destroy_enabled explicit false: echoes false"
else
  common_test_fail "sweep_destroy_enabled explicit false: echoes false" "rc=$RC_SWEEP_FALSE out=$SWEEP_FALSE"
fi

# Explicit true.
SWEEP_TRUE_FILE="${WORKDIR}/sweep-true-policy.json"
cat > "$SWEEP_TRUE_FILE" <<'EOF'
{"ceiling_usd": 5.0, "sweep_destroy_enabled": true}
EOF
export SOLVER_OFFLOAD_POLICY_FILE="$SWEEP_TRUE_FILE"
SWEEP_TRUE="$(solver_offload_sweep_destroy_enabled)"
RC_SWEEP_TRUE=$?
if [ "$RC_SWEEP_TRUE" -eq 0 ] && [ "$SWEEP_TRUE" = "true" ]; then
  common_test_pass "sweep_destroy_enabled explicit true: echoes true"
else
  common_test_fail "sweep_destroy_enabled explicit true: echoes true" "rc=$RC_SWEEP_TRUE out=$SWEEP_TRUE"
fi

# Non-boolean value (a truthy-looking string): still false, never mistaken for enabled.
SWEEP_STR_FILE="${WORKDIR}/sweep-str-policy.json"
cat > "$SWEEP_STR_FILE" <<'EOF'
{"ceiling_usd": 5.0, "sweep_destroy_enabled": "true"}
EOF
export SOLVER_OFFLOAD_POLICY_FILE="$SWEEP_STR_FILE"
SWEEP_STR="$(solver_offload_sweep_destroy_enabled)"
RC_SWEEP_STR=$?
if [ "$RC_SWEEP_STR" -eq 0 ] && [ "$SWEEP_STR" = "false" ]; then
  common_test_pass "sweep_destroy_enabled non-boolean string value: echoes false"
else
  common_test_fail "sweep_destroy_enabled non-boolean string value: echoes false" "rc=$RC_SWEEP_STR out=$SWEEP_STR"
fi

# Malformed JSON: unreadable, so false, never mistaken for either answer.
SWEEP_MALFORMED_FILE="${WORKDIR}/sweep-malformed-policy.json"
echo '{not valid json' > "$SWEEP_MALFORMED_FILE"
export SOLVER_OFFLOAD_POLICY_FILE="$SWEEP_MALFORMED_FILE"
SWEEP_MALFORMED="$(solver_offload_sweep_destroy_enabled)"
RC_SWEEP_MALFORMED=$?
if [ "$RC_SWEEP_MALFORMED" -eq 0 ] && [ "$SWEEP_MALFORMED" = "false" ]; then
  common_test_pass "sweep_destroy_enabled malformed policy: echoes false"
else
  common_test_fail "sweep_destroy_enabled malformed policy: echoes false" "rc=$RC_SWEEP_MALFORMED out=$SWEEP_MALFORMED"
fi

# Absent file entirely: false.
export SOLVER_OFFLOAD_POLICY_FILE="${WORKDIR}/does-not-exist-policy.json"
SWEEP_NOFILE="$(solver_offload_sweep_destroy_enabled)"
RC_SWEEP_NOFILE=$?
if [ "$RC_SWEEP_NOFILE" -eq 0 ] && [ "$SWEEP_NOFILE" = "false" ]; then
  common_test_pass "sweep_destroy_enabled with no policy file at all: echoes false"
else
  common_test_fail "sweep_destroy_enabled with no policy file at all: echoes false" "rc=$RC_SWEEP_NOFILE out=$SWEEP_NOFILE"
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
