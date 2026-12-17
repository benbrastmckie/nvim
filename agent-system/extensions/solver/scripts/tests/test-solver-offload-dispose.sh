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
STUB_DESTROY_FAIL_COUNT=""

provider_list_owned() {
  if [ -n "$STUB_OWNED_FILE" ] && [ -f "$STUB_OWNED_FILE" ]; then
    cat "$STUB_OWNED_FILE"
  fi
}
provider_destroy() {
  echo "destroy $1 $2" >> "${STUB_DESTROY_LOG:-/dev/null}"
  # STUB_DESTROY_FAIL_COUNT, when set, fails exactly that many remaining calls then succeeds --
  # used by the retry-succeeds/retry-exhausts/retry-is-bounded cases below. Checked before the
  # unconditional STUB_DESTROY_FAIL (always-fail) flag so a case can use either independently.
  if [ -n "$STUB_DESTROY_FAIL_COUNT" ] && [ -f "$STUB_DESTROY_FAIL_COUNT" ]; then
    remaining="$(cat "$STUB_DESTROY_FAIL_COUNT")"
    if [ "$remaining" -gt 0 ]; then
      echo "$(( remaining - 1 ))" > "$STUB_DESTROY_FAIL_COUNT"
      return 1
    fi
    return 0
  fi
  if [ -n "$STUB_DESTROY_FAIL" ] && [ -f "$STUB_DESTROY_FAIL" ]; then
    return 1
  fi
  return 0
}

# Fast, deterministic retries for every case in this suite -- no real sleep.
export SOLVER_OFFLOAD_DESTROY_RETRY_ATTEMPTS=3
export SOLVER_OFFLOAD_DESTROY_RETRY_SLEEP_SECONDS=0

export XDG_STATE_HOME="${WORKDIR}/state"
mkdir -p "$XDG_STATE_HOME"

new_case() {
  # new_case <name> -- resets the stub fixtures for a fresh case under its own run id/dir.
  STUB_OWNED_FILE="${WORKDIR}/owned-$1.txt"
  STUB_DESTROY_LOG="${WORKDIR}/destroy-$1.log"
  STUB_DESTROY_FAIL="${WORKDIR}/destroy-fail-$1"
  STUB_DESTROY_FAIL_COUNT="${WORKDIR}/destroy-fail-count-$1"
  : > "$STUB_OWNED_FILE"
  : > "$STUB_DESTROY_LOG"
  rm -f "$STUB_DESTROY_FAIL" "$STUB_DESTROY_FAIL_COUNT"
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
# (7) labeled snapshot, ANTICIPATED (id_known=1 recorded) -> never reaches provider_destroy
#     under this classification, [RETAINED] printed (not [DESTROYED])
# =====================================================================
new_case "case7"
runstate_open "case7-run" "case7-run" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
runstate_record_resource "case7-run" "snapshot" "case7-run" 0 >/dev/null
runstate_record_resource "case7-run" "snapshot" "snap-id-7" 1 >/dev/null
echo "snap-id-7 snap-name snapshot" > "$STUB_OWNED_FILE"

OUT7="$(dispose_owned_by_label "case7-run" "case7-run" "snap-id-7" "snapshot" "$REAP_HINT" 2>&1)"
CODE7=$?
SNAP7_DESTROY_COUNT="$(grep -c "destroy snap-id-7 snapshot" "$STUB_DESTROY_LOG" || true)"
if [ "$CODE7" -eq 0 ] && [ "$SNAP7_DESTROY_COUNT" = "0" ] \
   && echo "$OUT7" | grep -qF "[RETAINED] snapshot snap-id-7 (run case7-run)" \
   && ! echo "$OUT7" | grep -q "DESTROYED"; then
  common_test_pass "(7) anticipated snapshot: never destroyed, [RETAINED] printed"
else
  common_test_fail "(7) anticipated snapshot: never destroyed, [RETAINED] printed" "code=$CODE7 count=$SNAP7_DESTROY_COUNT out=$OUT7"
fi

# =====================================================================
# (8) labeled snapshot, LEAK (no record entry at all) -> [LEAK DETECTED] still printed,
#     [RETAINED] with the recovered/leak wording, never destroyed, durable trace recorded
# =====================================================================
new_case "case8"
runstate_open "case8-run" "case8-run" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
# Deliberately NO resources[] entries -- wholly unanticipated snapshot.
echo "snap-id-8 snap-name snapshot" > "$STUB_OWNED_FILE"

OUT8="$(dispose_owned_by_label "case8-run" "case8-run" "" "" "$REAP_HINT" 2>&1)"
CODE8=$?
SNAP8_DESTROY_COUNT="$(grep -c "destroy snap-id-8 snapshot" "$STUB_DESTROY_LOG" || true)"
if [ "$CODE8" -eq 0 ] && [ "$SNAP8_DESTROY_COUNT" = "0" ] \
   && echo "$OUT8" | grep -qF "[LEAK DETECTED] snapshot snap-id-8 (run case8-run) -- not recorded by this run's resources" \
   && echo "$OUT8" | grep -qF "[RETAINED] snapshot snap-id-8 (recovered via label query, run case8-run)"; then
  common_test_pass "(8) leaked snapshot: LEAK DETECTED still reported, never destroyed, [RETAINED] recovered wording"
else
  common_test_fail "(8) leaked snapshot: LEAK DETECTED still reported, never destroyed, [RETAINED] recovered wording" "code=$CODE8 count=$SNAP8_DESTROY_COUNT out=$OUT8"
fi
SNAP8_RECORDED="$(runstate_get_resources "case8-run" | grep -c "snapshot snap-id-8 1")"
if [ "$SNAP8_RECORDED" = "1" ]; then
  common_test_pass "(8) the leaked snapshot is still recorded durably via runstate_record_resource"
else
  common_test_fail "(8) the leaked snapshot is still recorded durably via runstate_record_resource" "$(runstate_get_resources "case8-run")"
fi

# =====================================================================
# (9) labeled snapshot, RECOVERED (unconsumed id_known=0 intent, no id match) -> [RETAINED]
#     recovered wording, never destroyed
# =====================================================================
new_case "case9"
runstate_open "case9-run" "case9-run" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
runstate_record_resource "case9-run" "snapshot" "case9-run" 0 >/dev/null
echo "snap-id-9 snap-name snapshot" > "$STUB_OWNED_FILE"

OUT9="$(dispose_owned_by_label "case9-run" "case9-run" "" "" "$REAP_HINT" 2>&1)"
CODE9=$?
SNAP9_DESTROY_COUNT="$(grep -c "destroy snap-id-9 snapshot" "$STUB_DESTROY_LOG" || true)"
if [ "$CODE9" -eq 0 ] && [ "$SNAP9_DESTROY_COUNT" = "0" ] \
   && echo "$OUT9" | grep -qF "[RETAINED] snapshot snap-id-9 (recovered via label query, run case9-run)" \
   && ! echo "$OUT9" | grep -q "LEAK DETECTED"; then
  common_test_pass "(9) recovered snapshot: never destroyed, [RETAINED] recovered wording, no leak line"
else
  common_test_fail "(9) recovered snapshot: never destroyed, [RETAINED] recovered wording, no leak line" "code=$CODE9 count=$SNAP9_DESTROY_COUNT out=$OUT9"
fi

# =====================================================================
# (10) dry-run with a labeled snapshot -> [RETAINED] printed, never "would destroy", nothing
#      written to the destroy log, mirroring the exclusion in the dry-run branch
# =====================================================================
new_case "case10"
runstate_open "case10-run" "case10-run" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
runstate_record_resource "case10-run" "snapshot" "case10-run" 0 >/dev/null
runstate_record_resource "case10-run" "snapshot" "snap-id-10" 1 >/dev/null
echo "snap-id-10 snap-name snapshot" > "$STUB_OWNED_FILE"

OUT10="$(dispose_owned_by_label "case10-run" "case10-run" "snap-id-10" "snapshot" "$REAP_HINT" 1 2>&1)"
CODE10=$?
SNAP10_DESTROY_LINES="$(wc -l < "$STUB_DESTROY_LOG" | tr -d ' ')"
if [ "$CODE10" -eq 0 ] && [ "$SNAP10_DESTROY_LINES" = "0" ] \
   && echo "$OUT10" | grep -qF "[RETAINED] snapshot snap-id-10 (run case10-run)" \
   && ! echo "$OUT10" | grep -q "would destroy"; then
  common_test_pass "(10) dry-run with a labeled snapshot: [RETAINED] printed, never 'would destroy'"
else
  common_test_fail "(10) dry-run with a labeled snapshot: [RETAINED] printed, never 'would destroy'" "code=$CODE10 lines=$SNAP10_DESTROY_LINES out=$OUT10"
fi

# =====================================================================
# (11) destroy retry succeeds: fails once, then succeeds on the second attempt -> destroyed,
#      no [ERROR] line, exactly one [RETRY] line
# =====================================================================
new_case "case11"
runstate_open "case11-run" "case11-run" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
runstate_record_resource "case11-run" "server" "retry-id-11" 1 >/dev/null
echo "1" > "$STUB_DESTROY_FAIL_COUNT"

OUT11="$(dispose_owned_by_label "case11-run" "case11-run" "retry-id-11" "server" "$REAP_HINT" 2>&1)"
CODE11=$?
RETRY11_LINES="$(echo "$OUT11" | grep -c '^\[RETRY\]' || true)"
DESTROY11_COUNT="$(grep -c "destroy retry-id-11 server" "$STUB_DESTROY_LOG")"
if [ "$CODE11" -eq 0 ] && [ "$RETRY11_LINES" = "1" ] && [ "$DESTROY11_COUNT" = "2" ] \
   && echo "$OUT11" | grep -qF "[DESTROYED] server retry-id-11 (run case11-run)" \
   && ! echo "$OUT11" | grep -q '\[ERROR\]'; then
  common_test_pass "(11) destroy retry succeeds: fails once then succeeds, destroyed, one retry notice, no [ERROR]"
else
  common_test_fail "(11) destroy retry succeeds: fails once then succeeds, destroyed, one retry notice, no [ERROR]" "code=$CODE11 retry_lines=$RETRY11_LINES destroy_count=$DESTROY11_COUNT out=$OUT11"
fi

# =====================================================================
# (12) destroy retry exhausts: fails on every attempt -> [ERROR] emitted exactly once with the
#      unchanged reap hint, non-zero return
# =====================================================================
new_case "case12"
runstate_open "case12-run" "case12-run" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
runstate_record_resource "case12-run" "server" "retry-id-12" 1 >/dev/null
touch "$STUB_DESTROY_FAIL"

OUT12="$(dispose_owned_by_label "case12-run" "case12-run" "retry-id-12" "server" "$REAP_HINT" 2>&1)"
CODE12=$?
ERROR12_LINES="$(echo "$OUT12" | grep -c '^\[ERROR\]' || true)"
if [ "$CODE12" -ne 0 ] && [ "$ERROR12_LINES" = "1" ] \
   && echo "$OUT12" | grep -qF "[ERROR] failed to destroy server retry-id-12 (run case12-run) -- finish with: bash ${REAP_HINT}"; then
  common_test_pass "(12) destroy retry exhausts: [ERROR] emitted exactly once, unchanged reap hint, non-zero return"
else
  common_test_fail "(12) destroy retry exhausts: [ERROR] emitted exactly once, unchanged reap hint, non-zero return" "code=$CODE12 error_lines=$ERROR12_LINES out=$OUT12"
fi

# =====================================================================
# (13) destroy retry is bounded: the retry-notice count equals exactly
#      SOLVER_OFFLOAD_DESTROY_RETRY_ATTEMPTS - 1 (the attempt count minus the final, unretried
#      failure), never more
# =====================================================================
new_case "case13"
runstate_open "case13-run" "case13-run" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
runstate_record_resource "case13-run" "server" "retry-id-13" 1 >/dev/null
touch "$STUB_DESTROY_FAIL"

OUT13="$(dispose_owned_by_label "case13-run" "case13-run" "retry-id-13" "server" "$REAP_HINT" 2>&1)"
RETRY13_LINES="$(echo "$OUT13" | grep -c '^\[RETRY\]' || true)"
DESTROY13_ATTEMPTS="$(grep -c "destroy retry-id-13 server" "$STUB_DESTROY_LOG")"
EXPECTED_RETRY_LINES=$(( SOLVER_OFFLOAD_DESTROY_RETRY_ATTEMPTS - 1 ))
if [ "$RETRY13_LINES" = "$EXPECTED_RETRY_LINES" ] && [ "$DESTROY13_ATTEMPTS" = "$SOLVER_OFFLOAD_DESTROY_RETRY_ATTEMPTS" ]; then
  common_test_pass "(13) destroy retry is bounded: exactly ${SOLVER_OFFLOAD_DESTROY_RETRY_ATTEMPTS} attempts, ${EXPECTED_RETRY_LINES} retry notices"
else
  common_test_fail "(13) destroy retry is bounded" "retry_lines=$RETRY13_LINES (expected $EXPECTED_RETRY_LINES) destroy_attempts=$DESTROY13_ATTEMPTS (expected $SOLVER_OFFLOAD_DESTROY_RETRY_ATTEMPTS)"
fi

# =====================================================================
# STRUCTURAL ANTI-REGRESSION LINT (Phase 4): fails if a future edit reintroduces the
# identifier-only decision at ANY of the three disposal call sites. Each assertion names the
# file and function it checks and states what failure it exists to catch, following the shape
# the provider-name leak lint in test-solver-offload-provider-seam.sh already uses for a
# structural assertion in this extension -- so a future reader does not weaken an assertion to
# make an unrelated refactor pass without noticing what property it was protecting.
# =====================================================================
RUN_SCRIPT="${SCRIPT_DIR}/../solver-offload-run.sh"
SNAPSHOT_SCRIPT="${SCRIPT_DIR}/../solver-offload-snapshot.sh"
REAP_SCRIPT="${SCRIPT_DIR}/../solver-offload-reap.sh"
SWEEP_SCRIPT="${SCRIPT_DIR}/../solver-offload-sweep.sh"
[ -f "$RUN_SCRIPT" ] || { echo "ERROR: expected file at $RUN_SCRIPT" >&2; exit 2; }
[ -f "$SNAPSHOT_SCRIPT" ] || { echo "ERROR: expected file at $SNAPSHOT_SCRIPT" >&2; exit 2; }
[ -f "$REAP_SCRIPT" ] || { echo "ERROR: expected file at $REAP_SCRIPT" >&2; exit 2; }
[ -f "$SWEEP_SCRIPT" ] || { echo "ERROR: expected file at $SWEEP_SCRIPT" >&2; exit 2; }

# (S1) each call site (do_destroy, cleanup_on_exit, reap_one_run) calls the shared
# disposal-authority function at least once. Catches: a call site rewritten to bypass the
# shared function entirely (re-inventing its own destroy loop).
for pair in "do_destroy:${RUN_SCRIPT}" "cleanup_on_exit:${SNAPSHOT_SCRIPT}" "reap_one_run:${REAP_SCRIPT}"; do
  fn="${pair%%:*}"
  file="${pair#*:}"
  if grep -q "dispose_owned_by_label" "$file"; then
    common_test_pass "(S1) ${file##*/}'s ${fn} calls dispose_owned_by_label"
  else
    common_test_fail "(S1) ${file##*/}'s ${fn} calls dispose_owned_by_label" "no dispose_owned_by_label call found in $file"
  fi
done

# extract_fn_body <file> <function_name> -- prints the lines strictly between
# "<function_name>() {" and the next line that is only a closing brace (optionally indented).
# do_destroy and cleanup_on_exit have no nested braces in their own bodies, so the FIRST such
# closing line is the function's own end. Defined here (ahead of its first use, S2 below) so
# both S2 and S3 share one extraction rather than each re-deriving it.
extract_fn_body() {
  awk -v fn="$2" '
    $0 ~ fn"\\(\\) \\{" { capture=1; next }
    capture && $0 ~ /^[[:space:]]*\}[[:space:]]*$/ { capture=0; next }
    capture { print }
  ' "$1"
}
RUN_DO_DESTROY_BODY="$(extract_fn_body "$RUN_SCRIPT" "do_destroy")"
SNAPSHOT_CLEANUP_BODY="$(extract_fn_body "$SNAPSHOT_SCRIPT" "cleanup_on_exit")"

# (S2) provider_list_owned is NEVER called directly from WITHIN do_destroy or cleanup_on_exit
# -- the dispose library owns the query entirely for both; this is the exact shape of the
# original incident (the pre-Phase-2 empty-identifier branch queried provider_list_owned
# itself) and remains a hard zero for both functions' own bodies. Phase 5's --attach adds the
# ONLY sanctioned exception to the whole-file count: a single HOST-RESOLUTION query (rung 3,
# resolving an address to wait on, never a disposal decision) outside do_destroy entirely, so
# solver-offload-run.sh's own expected whole-file count is 1, not 0 -- but it is a REAL
# regression if that occurrence ever moves inside do_destroy's own body, which is what the
# body-scoped check (reusing extract_fn_body above) still catches. solver-offload-snapshot.sh
# has no attach feature and keeps the original zero expectation.
RUN_OWNED_COUNT="$(grep -c 'provider_list_owned' "$RUN_SCRIPT" || true)"
if [ "$RUN_OWNED_COUNT" = "1" ] && ! echo "$RUN_DO_DESTROY_BODY" | grep -q 'provider_list_owned'; then
  common_test_pass "(S2) solver-offload-run.sh calls provider_list_owned directly exactly once (the --attach host-resolution rung, outside do_destroy's own body), never a disposal decision"
else
  common_test_fail "(S2) solver-offload-run.sh calls provider_list_owned directly exactly once, outside do_destroy" "found ${RUN_OWNED_COUNT} occurrence(s); do_destroy body: $RUN_DO_DESTROY_BODY"
fi
file="$SNAPSHOT_SCRIPT"
count="$(grep -c 'provider_list_owned' "$file" || true)"
if [ "$count" = "0" ]; then
  common_test_pass "(S2) ${file##*/} never calls provider_list_owned directly -- the dispose library owns the query"
else
  common_test_fail "(S2) ${file##*/} never calls provider_list_owned directly" "found ${count} occurrence(s) in $file"
fi

# solver-offload-reap.sh keeps exactly THREE direct, LIVE (non-comment) provider_list_owned
# calls, none of them a disposal DECISION (which dispose_owned_by_label owns entirely, both
# here and in every other call site):
#   1. reap_one_run's post-destroy re-query before closing a record (unconditional, never
#      gated on an identifier-emptiness test).
#   2. do_fetch's own post-destroy re-query, the identical pattern as (1) for its own fetch-
#      then-destroy path (Phase 3's fetch-before-destroy mode).
#   3. _fetch_resolve_host's rung-3 fallback: a host-resolution query (reading the address off
#      a found server), reached only when the run record carries neither a host_ip nor a known
#      server id -- read-only, and never itself the destroy decision.
# Catches: a FOURTH live occurrence creeping back in, e.g. a reintroduced upfront "is anything
# owned" pre-check that would re-decide disposal outside the shared function. Comment-only
# mentions (this file's own header prose names the function) are excluded -- this counts CALLS,
# not mentions.
REAP_OWNED_COUNT="$(grep -n 'provider_list_owned' "$REAP_SCRIPT" | grep -vE '^[0-9]+:[[:space:]]*#' | wc -l | tr -d ' ')"
if [ "$REAP_OWNED_COUNT" = "3" ]; then
  common_test_pass "(S2) solver-offload-reap.sh calls provider_list_owned directly exactly 3 times (two post-destroy re-queries, one fetch host-resolution fallback), never a disposal decision"
else
  common_test_fail "(S2) solver-offload-reap.sh calls provider_list_owned directly exactly 3 times" "found ${REAP_OWNED_COUNT} live occurrence(s)"
fi

# (S3) no identifier-emptiness test gates a label query INSIDE do_destroy or cleanup_on_exit --
# the exact shape of the original incident (SERVER_ID empty used to decide whether to even
# query the label, rather than the label query running unconditionally). Scoped to each
# function's OWN body (extracted above, ahead of S2), not the whole file: solver-offload-run.sh's
# provision step and solver-offload-snapshot.sh's --create path BOTH legitimately test
# `[ -z "$SERVER_ID" ]` for an unrelated reason (did provider_create return an id at all?), and
# a whole-file grep would false-positive on those. Catches: literally reintroducing the gate
# inside the disposal function itself.
if [ -n "$RUN_DO_DESTROY_BODY" ] && ! echo "$RUN_DO_DESTROY_BODY" | grep -qF -- '-z "$SERVER_ID"'; then
  common_test_pass "(S3) solver-offload-run.sh's do_destroy contains no identifier-emptiness gate on the label query"
else
  common_test_fail "(S3) solver-offload-run.sh's do_destroy contains no identifier-emptiness gate on the label query" "extracted body: $RUN_DO_DESTROY_BODY"
fi
if [ -n "$SNAPSHOT_CLEANUP_BODY" ] && ! echo "$SNAPSHOT_CLEANUP_BODY" | grep -qF -- '-z "$SERVER_ID"'; then
  common_test_pass "(S3) solver-offload-snapshot.sh's cleanup_on_exit contains no identifier-emptiness gate on the label query"
else
  common_test_fail "(S3) solver-offload-snapshot.sh's cleanup_on_exit contains no identifier-emptiness gate on the label query" "extracted body: $SNAPSHOT_CLEANUP_BODY"
fi

# =====================================================================
# No-rent lifetime/disposal-owner invariant (S4) -- a pure source-text assertion over the three
# run scripts plus this library itself, requiring no provider call: no run-script option grants
# a no-destroy or keep-warm escape, and dispose_owned_by_label remains the single disposal
# authority behind every teardown site. Guards
# context/project/solver/domain/cloud-offload.md's Lifetime and Disposal-Owner Specification --
# this case is meant to FAIL the moment a future escape hatch is added without a named disposal
# owner alongside it.
# =====================================================================
NO_DESTROY_FLAG_RE='keep-warm|keep_warm|no-destroy|no_destroy|skip-destroy|skip_destroy'
for f in "$RUN_SCRIPT" "$SNAPSHOT_SCRIPT" "$REAP_SCRIPT" "$SWEEP_SCRIPT"; do
  if ! grep -qiE -- "$NO_DESTROY_FLAG_RE" "$f"; then
    common_test_pass "(S4) $(basename "$f") grants no keep-warm/no-destroy/skip-destroy escape of any kind"
  else
    common_test_fail "(S4) $(basename "$f") appears to grant a keep-warm/no-destroy/skip-destroy escape -- a disposal owner must be named before this is added" \
      "$(grep -inE -- "$NO_DESTROY_FLAG_RE" "$f")"
  fi
done

# Every one of the three teardown sites routes through dispose_owned_by_label, never a second,
# independent destroy path of its own.
if grep -qF 'dispose_owned_by_label' "$RUN_SCRIPT"; then
  common_test_pass "(S4) solver-offload-run.sh's EXIT trap routes through dispose_owned_by_label"
else
  common_test_fail "(S4) solver-offload-run.sh does not call dispose_owned_by_label"
fi
if grep -qF 'dispose_owned_by_label' "$SNAPSHOT_SCRIPT"; then
  common_test_pass "(S4) solver-offload-snapshot.sh's EXIT trap routes through dispose_owned_by_label"
else
  common_test_fail "(S4) solver-offload-snapshot.sh does not call dispose_owned_by_label"
fi
if grep -qF 'dispose_owned_by_label' "$REAP_SCRIPT"; then
  common_test_pass "(S4) solver-offload-reap.sh's per-run loop routes through dispose_owned_by_label"
else
  common_test_fail "(S4) solver-offload-reap.sh does not call dispose_owned_by_label"
fi

# The sweep is a FOURTH teardown site, but unlike the three above it never calls
# dispose_owned_by_label directly -- it routes every destroy through solver-offload-reap.sh,
# invoked as a separate process (which itself routes through dispose_owned_by_label, already
# asserted above). This is a STRONGER form of "one disposal authority": the sweep does not even
# hold its own copy of the dispatch logic that decides WHEN to call it.
if grep -qF 'dispose_owned_by_label' "$SWEEP_SCRIPT"; then
  common_test_fail "(S4) solver-offload-sweep.sh calls dispose_owned_by_label directly -- it must route through solver-offload-reap.sh instead, never hold its own copy of the dispatch logic"
else
  common_test_pass "(S4) solver-offload-sweep.sh never calls dispose_owned_by_label directly"
fi
if grep -qF 'solver-offload-reap.sh' "$SWEEP_SCRIPT"; then
  common_test_pass "(S4) solver-offload-sweep.sh routes its destroys through solver-offload-reap.sh"
else
  common_test_fail "(S4) solver-offload-sweep.sh does not invoke solver-offload-reap.sh"
fi
if ! grep -qF 'provider_destroy' "$SWEEP_SCRIPT"; then
  common_test_pass "(S4) solver-offload-sweep.sh never calls provider_destroy directly"
else
  common_test_fail "(S4) solver-offload-sweep.sh appears to call provider_destroy directly" "$(grep -nF 'provider_destroy' "$SWEEP_SCRIPT")"
fi

# dispose_owned_by_label itself is defined exactly once, in the shared library -- never
# redefined or shadowed in any of the four teardown-site scripts (which would silently create a
# second, divergent disposal authority).
DISPOSE_DEF_COUNT_IN_SCRIPTS="$(grep -lE '^dispose_owned_by_label\(\)' "$RUN_SCRIPT" "$SNAPSHOT_SCRIPT" "$REAP_SCRIPT" "$SWEEP_SCRIPT" 2>/dev/null | wc -l)"
if [ "$DISPOSE_DEF_COUNT_IN_SCRIPTS" -eq 0 ]; then
  common_test_pass "(S4) dispose_owned_by_label is not redefined in any of the four teardown-site scripts -- the library definition is the sole authority"
else
  common_test_fail "(S4) dispose_owned_by_label is redefined in $DISPOSE_DEF_COUNT_IN_SCRIPTS script(s) -- a second disposal authority would exist"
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
