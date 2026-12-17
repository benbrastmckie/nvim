#!/usr/bin/env bash
# test-solver-offload-notify.sh - Regression suite for lib/solver-offload-notify-lib.sh. No live
# desktop notification is ever sent: a PATH-stubbed notify-send captures its argv, and an empty
# PATH exercises the degrade-to-log path. Self-contained.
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
  echo "ERROR: test-solver-offload-notify.sh cannot locate lib/common.sh at any candidate path" >&2
  exit 2
fi
# shellcheck source=/dev/null
source "$COMMON_SH"

NOTIFY_LIB="${LIB_DIR}/solver-offload-notify-lib.sh"
[ -f "$NOTIFY_LIB" ] || { echo "ERROR: expected file at $NOTIFY_LIB" >&2; exit 2; }

PASSED=0
FAILED=0

common_test_workdir_init

# =====================================================================
# Case 1: notify-send present (PATH-stubbed) -- captures the exact argv.
# =====================================================================
STUB_BIN="${WORKDIR}/bin"
mkdir -p "$STUB_BIN"
STUB_LOG="${WORKDIR}/notify-send-calls.log"
cat > "${STUB_BIN}/notify-send" <<EOF
#!/usr/bin/env bash
printf '%s\n' "\$@" > "${STUB_LOG}"
exit 0
EOF
chmod +x "${STUB_BIN}/notify-send"

OUT_PRESENT="$(
  env PATH="${STUB_BIN}:${PATH}" bash -c '
    source "'"$NOTIFY_LIB"'"
    offload_notify "critical" "Machine destroyed" "run abc123 fetched and destroyed"
  ' 2>&1
)"
RC_PRESENT=$?
if [ "$RC_PRESENT" -eq 0 ] && [ -f "$STUB_LOG" ]; then
  mapfile -t ARGV < "$STUB_LOG"
  if [ "${ARGV[0]}" = "-a" ] && [ "${ARGV[1]}" = "solver-offload" ] \
     && [ "${ARGV[2]}" = "-u" ] && [ "${ARGV[3]}" = "critical" ] \
     && [ "${ARGV[4]}" = "-t" ] && [ "${ARGV[5]}" = "10000" ] \
     && [ "${ARGV[6]}" = "Machine destroyed" ] && [ "${ARGV[7]}" = "run abc123 fetched and destroyed" ]; then
    common_test_pass "offload_notify present: notify-send captured with the exact app name, urgency, timeout, title, and body"
  else
    common_test_fail "offload_notify present: exact argv" "argv=${ARGV[*]}"
  fi
else
  common_test_fail "offload_notify present: returns 0 and notify-send was invoked" "rc=$RC_PRESENT log_exists=$([ -f "$STUB_LOG" ] && echo yes || echo no) out=$OUT_PRESENT"
fi

# =====================================================================
# Case 2: empty PATH -- notify-send unavailable, degrades to a log-only stderr line, returns 0.
# =====================================================================
BASH_ABS="$(command -v bash)"
OUT_ABSENT="$(
  env PATH="" "$BASH_ABS" -c '
    source "'"$NOTIFY_LIB"'"
    offload_notify "normal" "Machine left up" "run def456 is still building, under its ceiling"
  ' 2>&1
)"
RC_ABSENT=$?
if [ "$RC_ABSENT" -eq 0 ] && [ -n "$OUT_ABSENT" ] && grep -q "notify-send unavailable" <<<"$OUT_ABSENT" \
   && grep -q "Machine left up" <<<"$OUT_ABSENT" && grep -q "run def456 is still building" <<<"$OUT_ABSENT"; then
  common_test_pass "offload_notify with no notify-send on PATH: degrades to a non-empty stderr log line and returns 0"
else
  common_test_fail "offload_notify with no notify-send on PATH: degrades to a non-empty stderr log line and returns 0" "rc=$RC_ABSENT out=$OUT_ABSENT"
fi

# =====================================================================
# Case 3: a notify-send stub that exits non-zero still yields return 0 (fire-and-forget: the
# caller's own announcement must never fail because the desktop declined to show it).
# =====================================================================
STUB_BIN_FAIL="${WORKDIR}/bin-fail"
mkdir -p "$STUB_BIN_FAIL"
cat > "${STUB_BIN_FAIL}/notify-send" <<'EOF'
#!/usr/bin/env bash
exit 1
EOF
chmod +x "${STUB_BIN_FAIL}/notify-send"

OUT_FAILING="$(
  env PATH="${STUB_BIN_FAIL}:${PATH}" bash -c '
    source "'"$NOTIFY_LIB"'"
    offload_notify "critical" "Fetch failed" "run ghi789 could not be fetched"
  ' 2>&1
)"
RC_FAILING=$?
if [ "$RC_FAILING" -eq 0 ]; then
  common_test_pass "offload_notify: a notify-send stub that exits non-zero still yields return 0"
else
  common_test_fail "offload_notify: a notify-send stub that exits non-zero still yields return 0" "rc=$RC_FAILING out=$OUT_FAILING"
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
