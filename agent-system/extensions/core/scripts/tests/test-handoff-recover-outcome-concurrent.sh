#!/usr/bin/env bash
# test-handoff-recover-outcome-concurrent.sh - Regression guard against the shared-fixture
# collision that used to make a verify-touched.sh sweep report test-handoff-dispatch-identity.sh
# and test-orchestrate-recover-outcome.sh as NEW failures only when run beside their own
# siblings, never alone: a capture-after-fixture-write ordering race (a whole-second tick
# landing between the fixture write and the `window_start` capture could stale a brand-new
# fixture) in both suites, plus a `/tmp/caseN.stderr` fixed path in the recover-outcome suite
# that a sibling sweep could also write.
#
# This suite runs two concurrent instances of EACH named suite (four processes total) under a
# `date` shim that deterministically forces the ordering race by delaying every
# `date -u +%s` call by 1.1s, and demands every instance still exits 0. A second pass runs the
# same four instances again with no shim, as an ordinary concurrency sanity check. A third,
# static check guards the second defect (the fixed `/tmp/` path), since no amount of forced
# delay can force a path collision between two processes that no longer share a path. The
# shimmed pass additionally asserts each instance actually exercised the shim at least once, so
# this guard cannot pass vacuously were a suite to stop calling `date -u +%s` entirely.
#
# Structural model: test-gate-lock.sh (background-job pairs captured via `&`/`$!`, `wait
# "$pid"; rc=$?` per instance, PASSED/FAILED counters via lib/common.sh). Unlike that suite, the
# two suites under test here are run as their own top-level test processes (not a fixture
# runner), so "the pair" means two bash subprocesses per named suite, not two invocations of a
# shared harness.
#
# Exit codes: 0 -- all checks PASS; 1 -- at least one check FAILED; 2 -- environment error (a
# suite under test was not found, or no `date` binary is resolvable on PATH).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"

IDENTITY_SUITE="$SCRIPT_DIR/test-handoff-dispatch-identity.sh"
RECOVER_SUITE="$SCRIPT_DIR/test-orchestrate-recover-outcome.sh"
for f in "$IDENTITY_SUITE" "$RECOVER_SUITE"; do
  if [ ! -f "$f" ]; then
    echo "ERROR: expected $f" >&2
    exit 2
  fi
done

REAL_DATE="$(command -v date)" || { echo "ERROR: no 'date' binary resolvable on PATH" >&2; exit 2; }

PASSED=0
FAILED=0

common_test_workdir_init

# build_date_shim <shim_dir> -- writes an executable `date` into <shim_dir> that delays an
# exact `-u +%s` invocation (the literal two-arg form both suites' own `now_ts()` helpers use)
# by 1.1s, logging the delay to $DATE_SHIM_LOG (set by the caller per instance) before exec'ing
# the REAL date resolved above -- resolved before this function is ever called, i.e. before PATH
# is altered to prepend <shim_dir>, so the shim never execs itself.
build_date_shim() {
  local shim_dir="$1"
  mkdir -p "$shim_dir"
  cat > "$shim_dir/date" <<SHIMEOF
#!/usr/bin/env bash
if [ "\$#" -eq 2 ] && [ "\$1" = "-u" ] && [ "\$2" = "+%s" ]; then
  printf 'delayed call at %s\n' "\${EPOCHREALTIME:-unknown}" >> "\${DATE_SHIM_LOG:-/dev/null}"
  sleep 1.1
fi
exec "$REAL_DATE" "\$@"
SHIMEOF
  chmod +x "$shim_dir/date"
}

# launch_shimmed <label> <suite_path> -- builds a per-instance shim dir and delay log under
# $WORKDIR, prepends the shim dir to PATH for one subprocess running <suite_path>, and backgrounds
# it. Caller captures $! immediately after calling this.
launch_shimmed() {
  local label="$1" suite="$2"
  local shim_dir="$WORKDIR/shim-$label" delay_log="$WORKDIR/delay-$label.log" \
        out_file="$WORKDIR/shimmed-out-$label.log"
  : > "$delay_log"
  build_date_shim "$shim_dir"
  ( DATE_SHIM_LOG="$delay_log" PATH="$shim_dir:$PATH" bash "$suite" >"$out_file" 2>&1 ) &
}

# launch_plain <label> <suite_path> -- same shape with no shim, for the second (unshimmed) pass.
launch_plain() {
  local label="$1" suite="$2"
  local out_file="$WORKDIR/plain-out-$label.log"
  ( bash "$suite" >"$out_file" 2>&1 ) &
}

# ─────────────────────────────────────────────────────────────────────────────────────────────
# Pass 1: four concurrent instances under the forced-delay shim.
# ─────────────────────────────────────────────────────────────────────────────────────────────
launch_shimmed identity-a "$IDENTITY_SUITE"; pid_identity_a=$!
launch_shimmed identity-b "$IDENTITY_SUITE"; pid_identity_b=$!
launch_shimmed recover-a "$RECOVER_SUITE";   pid_recover_a=$!
launch_shimmed recover-b "$RECOVER_SUITE";   pid_recover_b=$!

wait "$pid_identity_a"; rc_identity_a=$?
wait "$pid_identity_b"; rc_identity_b=$?
wait "$pid_recover_a";  rc_recover_a=$?
wait "$pid_recover_b";  rc_recover_b=$?

check_shimmed_instance() {
  local label="$1" rc="$2"
  local out_file="$WORKDIR/shimmed-out-$label.log" delay_log="$WORKDIR/delay-$label.log"
  if [ "$rc" -eq 0 ]; then
    common_test_pass "shimmed concurrent instance $label exits 0 under the forced ordering race"
  else
    common_test_fail "shimmed concurrent instance $label exits 0 under the forced ordering race (rc=$rc)" \
      "$(grep '^\[FAIL\]' "$out_file" 2>/dev/null)"
  fi
  if [ -s "$delay_log" ]; then
    common_test_pass "shimmed concurrent instance $label exercised the date -u +%s shim at least once (non-vacuous)"
  else
    common_test_fail "shimmed concurrent instance $label exercised the date -u +%s shim at least once (non-vacuous)" \
      "delay log is empty: $delay_log -- this suite no longer calls 'date -u +%s' and the forced race above proves nothing"
  fi
}

check_shimmed_instance identity-a "$rc_identity_a"
check_shimmed_instance identity-b "$rc_identity_b"
check_shimmed_instance recover-a "$rc_recover_a"
check_shimmed_instance recover-b "$rc_recover_b"

# ─────────────────────────────────────────────────────────────────────────────────────────────
# Pass 2: the same four instances again, with no shim -- an ordinary concurrency sanity check.
# ─────────────────────────────────────────────────────────────────────────────────────────────
launch_plain identity-a "$IDENTITY_SUITE"; pid_identity_a=$!
launch_plain identity-b "$IDENTITY_SUITE"; pid_identity_b=$!
launch_plain recover-a "$RECOVER_SUITE";   pid_recover_a=$!
launch_plain recover-b "$RECOVER_SUITE";   pid_recover_b=$!

wait "$pid_identity_a"; rc_identity_a=$?
wait "$pid_identity_b"; rc_identity_b=$?
wait "$pid_recover_a";  rc_recover_a=$?
wait "$pid_recover_b";  rc_recover_b=$?

check_plain_instance() {
  local label="$1" rc="$2"
  local out_file="$WORKDIR/plain-out-$label.log"
  if [ "$rc" -eq 0 ]; then
    common_test_pass "unshimmed concurrent instance $label exits 0"
  else
    common_test_fail "unshimmed concurrent instance $label exits 0 (rc=$rc)" \
      "$(grep '^\[FAIL\]' "$out_file" 2>/dev/null)"
  fi
}

check_plain_instance identity-a "$rc_identity_a"
check_plain_instance identity-b "$rc_identity_b"
check_plain_instance recover-a "$rc_recover_a"
check_plain_instance recover-b "$rc_recover_b"

# ─────────────────────────────────────────────────────────────────────────────────────────────
# Pass 3: static guard for the fixed-path defect. The forced delay above can only force a
# timing race; it cannot force two processes to collide on a path neither of them writes any
# more, so this defect needs its own direct check of the suite sources.
# ─────────────────────────────────────────────────────────────────────────────────────────────
for f in "$IDENTITY_SUITE" "$RECOVER_SUITE"; do
  tmp_hits="$(grep -n '/tmp/' "$f" || true)"
  if [ -z "$tmp_hits" ]; then
    common_test_pass "static: $(basename "$f") redirects nothing to a literal /tmp/ path"
  else
    common_test_fail "static: $(basename "$f") redirects nothing to a literal /tmp/ path" "$tmp_hits"
  fi
done

echo "Results: $PASSED passed, $FAILED failed"
[ "$FAILED" -eq 0 ]
