#!/usr/bin/env bash
# test-solver-offload-dispose.sh - Regression suite for lib/solver-offload-dispose-lib.sh, the
# single disposal-authority implementation shared by solver-offload-run.sh's do_destroy,
# solver-offload-snapshot.sh's cleanup_on_exit, and solver-offload-reap.sh's reap_one_run.
#
# No live API call: provider_list_owned/provider_destroy are hand-written bash functions
# controlled entirely by this suite's own fixture files -- never the real provider adapter.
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
  echo "ERROR: test-solver-offload-dispose.sh cannot locate lib/common.sh at any candidate path" >&2
  exit 2
fi
# shellcheck source=/dev/null
source "$COMMON_SH"

DISPOSE_LIB="${LIB_DIR}/solver-offload-dispose-lib.sh"
RUNSTATE_LIB="${LIB_DIR}/solver-offload-runstate-lib.sh"
[ -f "$DISPOSE_LIB" ] || { echo "ERROR: expected file at $DISPOSE_LIB" >&2; exit 2; }
[ -f "$RUNSTATE_LIB" ] || { echo "ERROR: expected file at $RUNSTATE_LIB" >&2; exit 2; }

PASSED=0
FAILED=0

common_test_workdir_init

# shellcheck source=/dev/null
source "$RUNSTATE_LIB"
# shellcheck source=/dev/null
source "$DISPOSE_LIB"

# Stub provider seam, entirely fixture-driven -- no real adapter, no provider name anywhere in
# this file (this suite lives under scripts/tests/, the class exemption the provider-name leak
# lint in test-solver-offload-provider-seam.sh already documents).
STUB_OWNED_FILE=""
STUB_DESTROY_LOG=""
STUB_DESTROY_FAIL=""

provider_list_owned() {
  if [ -n "$STUB_OWNED_FILE" ] && [ -f "$STUB_OWNED_FILE" ]; then
    cat "$STUB_OWNED_FILE"
  fi
}
provider_destroy() {
  echo "destroy $1 $2" >> "${STUB_DESTROY_LOG:-/dev/null}"
  if [ -n "$STUB_DESTROY_FAIL" ] && [ -f "$STUB_DESTROY_FAIL" ]; then
    return 1
  fi
  return 0
}

export XDG_STATE_HOME="${WORKDIR}/state"
mkdir -p "$XDG_STATE_HOME"

new_case() {
  # new_case <name> -- resets the stub fixtures for a fresh case under its own run id/dir.
  STUB_OWNED_FILE="${WORKDIR}/owned-$1.txt"
  STUB_DESTROY_LOG="${WORKDIR}/destroy-$1.log"
  STUB_DESTROY_FAIL="${WORKDIR}/destroy-fail-$1"
  : > "$STUB_OWNED_FILE"
  : > "$STUB_DESTROY_LOG"
  rm -f "$STUB_DESTROY_FAIL"
}

REAP_HINT="scripts/solver-offload-reap.sh"

# =====================================================================
# (1) empty identifier + one labeled resource -> destroyed, RECOVERY wording
# =====================================================================
new_case "case1"
runstate_open "case1-run" "case1-run" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
runstate_record_resource "case1-run" "server" "case1-run" 0 >/dev/null
echo "recovered-1 recovered-name server" > "$STUB_OWNED_FILE"

OUT1="$(dispose_owned_by_label "case1-run" "case1-run" "" "" "$REAP_HINT" 2>&1)"
CODE1=$?
if [ "$CODE1" -eq 0 ] && echo "$OUT1" | grep -qF "[DESTROYED] server recovered-1 (recovered via label query, run case1-run)" \
   && grep -q "destroy recovered-1 server" "$STUB_DESTROY_LOG"; then
  common_test_pass "(1) empty identifier + one labeled resource: destroyed with recovery wording"
else
  common_test_fail "(1) empty identifier + one labeled resource: destroyed with recovery wording" "code=$CODE1 out=$OUT1 log=$(cat "$STUB_DESTROY_LOG")"
fi

# =====================================================================
# (2) non-empty identifier + one ADDITIONAL labeled resource -> both destroyed, each once
# =====================================================================
new_case "case2"
runstate_open "case2-run" "case2-run" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
runstate_record_resource "case2-run" "server" "case2-run" 0 >/dev/null
runstate_record_resource "case2-run" "server" "known-id-2" 1 >/dev/null
echo "extra-id-2 extra-name server" > "$STUB_OWNED_FILE"

OUT2="$(dispose_owned_by_label "case2-run" "case2-run" "known-id-2" "server" "$REAP_HINT" 2>&1)"
CODE2=$?
KNOWN_DESTROY_COUNT="$(grep -c "destroy known-id-2 server" "$STUB_DESTROY_LOG")"
EXTRA_DESTROY_COUNT="$(grep -c "destroy extra-id-2 server" "$STUB_DESTROY_LOG")"
if [ "$CODE2" -eq 0 ] && [ "$KNOWN_DESTROY_COUNT" = "1" ] && [ "$EXTRA_DESTROY_COUNT" = "1" ] \
   && echo "$OUT2" | grep -qF "[LEAK DETECTED] server extra-id-2 (run case2-run)"; then
  common_test_pass "(2) known identifier + additional labeled resource: both destroyed exactly once, extra is a leak"
else
  common_test_fail "(2) known identifier + additional labeled resource" "code=$CODE2 out=$OUT2 log=$(cat "$STUB_DESTROY_LOG")"
fi

# =====================================================================
# (3) non-empty identifier that ALSO appears in the listing -> destroyed exactly once, not twice
# =====================================================================
new_case "case3"
runstate_open "case3-run" "case3-run" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
runstate_record_resource "case3-run" "server" "case3-run" 0 >/dev/null
runstate_record_resource "case3-run" "server" "dup-id-3" 1 >/dev/null
echo "dup-id-3 dup-name server" > "$STUB_OWNED_FILE"

OUT3="$(dispose_owned_by_label "case3-run" "case3-run" "dup-id-3" "server" "$REAP_HINT" 2>&1)"
CODE3=$?
DUP_DESTROY_COUNT="$(grep -c "destroy dup-id-3 server" "$STUB_DESTROY_LOG")"
if [ "$CODE3" -eq 0 ] && [ "$DUP_DESTROY_COUNT" = "1" ]; then
  common_test_pass "(3) known identifier duplicated in the listing: destroyed exactly once, not twice"
else
  common_test_fail "(3) known identifier duplicated in the listing: destroyed exactly once, not twice" "code=$CODE3 count=$DUP_DESTROY_COUNT out=$OUT3"
fi

# =====================================================================
# (4) a returned resource with no matching record entry -> [LEAK DETECTED], still destroyed,
#     exit status UNCHANGED by the classification itself (only an undestroyed resource flips it)
# =====================================================================
new_case "case4"
runstate_open "case4-run" "case4-run" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
# Deliberately NO resources[] entries recorded at all -- this resource is wholly unanticipated.
echo "unanticipated-4 unanticipated-name server" > "$STUB_OWNED_FILE"

OUT4="$(dispose_owned_by_label "case4-run" "case4-run" "" "" "$REAP_HINT" 2>&1)"
CODE4=$?
if [ "$CODE4" -eq 0 ] && echo "$OUT4" | grep -qF "[LEAK DETECTED] server unanticipated-4 (run case4-run) -- not recorded by this run's resources" \
   && grep -q "destroy unanticipated-4 server" "$STUB_DESTROY_LOG"; then
  common_test_pass "(4) unanticipated resource: LEAK DETECTED emitted, still destroyed, exit status unchanged"
else
  common_test_fail "(4) unanticipated resource: LEAK DETECTED emitted, still destroyed, exit status unchanged" "code=$CODE4 out=$OUT4"
fi
# The durable record now carries this resource -- a crash between report and destroy would
# still leave a trace for the out-of-process reaper.
RECORDED_AFTER_LEAK="$(runstate_get_resources "case4-run" | grep -c "server unanticipated-4 1")"
if [ "$RECORDED_AFTER_LEAK" = "1" ]; then
  common_test_pass "(4) the leak is recorded via runstate_record_resource before the destroy attempt"
else
  common_test_fail "(4) the leak is recorded via runstate_record_resource before the destroy attempt" "$(runstate_get_resources "case4-run")"
fi

# =====================================================================
# (5) a destroy failure -> non-zero return, reap hint named in the [ERROR] line
# =====================================================================
new_case "case5"
runstate_open "case5-run" "case5-run" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
runstate_record_resource "case5-run" "server" "case5-run" 0 >/dev/null
runstate_record_resource "case5-run" "server" "fail-id-5" 1 >/dev/null
echo "fail-id-5 fail-name server" > "$STUB_OWNED_FILE"
touch "$STUB_DESTROY_FAIL"

OUT5="$(dispose_owned_by_label "case5-run" "case5-run" "fail-id-5" "server" "$REAP_HINT" 2>&1)"
CODE5=$?
if [ "$CODE5" -ne 0 ] && echo "$OUT5" | grep -qF "[ERROR] failed to destroy server fail-id-5 (run case5-run) -- finish with: bash ${REAP_HINT}"; then
  common_test_pass "(5) destroy failure: non-zero return, reap hint named"
else
  common_test_fail "(5) destroy failure: non-zero return, reap hint named" "code=$CODE5 out=$OUT5"
fi

# =====================================================================
# (6) dry-run mode: nothing destroyed, everything reported
# =====================================================================
new_case "case6"
runstate_open "case6-run" "case6-run" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
runstate_record_resource "case6-run" "server" "case6-run" 0 >/dev/null
runstate_record_resource "case6-run" "server" "known-id-6" 1 >/dev/null
echo "extra-id-6 extra-name server" > "$STUB_OWNED_FILE"

OUT6="$(dispose_owned_by_label "case6-run" "case6-run" "known-id-6" "server" "$REAP_HINT" 1 2>&1)"
CODE6=$?
DESTROY_LINES_6="$(wc -l < "$STUB_DESTROY_LOG" | tr -d ' ')"
if [ "$CODE6" -eq 0 ] && [ "$DESTROY_LINES_6" = "0" ] \
   && echo "$OUT6" | grep -qF "[DRY-RUN] would destroy: server known-id-6 (run case6-run)" \
   && echo "$OUT6" | grep -qF "[DRY-RUN] would destroy: server extra-id-6 (run case6-run) -- LEAK, not recorded by this run"; then
  common_test_pass "(6) dry-run mode: nothing destroyed, both resources reported"
else
  common_test_fail "(6) dry-run mode: nothing destroyed, both resources reported" "code=$CODE6 destroy_lines=$DESTROY_LINES_6 out=$OUT6"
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
