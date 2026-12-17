#!/usr/bin/env bash
# test-solver-offload-memwatch.sh - Regression suite for lib/solver-offload-memwatch-lib.sh:
# the sampler snippet emitter and the thrashing verdict, replayed against the two copied
# historical memory logs (tests/fixtures/offload/mem-ph8-clean.log,
# tests/fixtures/offload/mem-ph9-thrash.log) rather than any live sampling or rental.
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
  echo "ERROR: test-solver-offload-memwatch.sh cannot locate lib/common.sh at any candidate path" >&2
  exit 2
fi
# shellcheck source=/dev/null
source "$COMMON_SH"

MEMWATCH_LIB="${LIB_DIR}/solver-offload-memwatch-lib.sh"
[ -f "$MEMWATCH_LIB" ] || { echo "ERROR: expected file at $MEMWATCH_LIB" >&2; exit 2; }
# shellcheck source=/dev/null
source "$MEMWATCH_LIB"

FIXTURE_CLEAN="${SCRIPT_DIR}/fixtures/offload/mem-ph8-clean.log"
FIXTURE_THRASH="${SCRIPT_DIR}/fixtures/offload/mem-ph9-thrash.log"
[ -f "$FIXTURE_CLEAN" ] || { echo "ERROR: expected fixture at $FIXTURE_CLEAN" >&2; exit 2; }
[ -f "$FIXTURE_THRASH" ] || { echo "ERROR: expected fixture at $FIXTURE_THRASH" >&2; exit 2; }

PASSED=0
FAILED=0

common_test_workdir_init

# These two figures are recomputed here, in the suite itself, from the two fixtures via the
# library's own function -- never read by eye off this header -- and are also the exact numbers
# recorded in solver-offload-memwatch-lib.sh's own header (50 and 7704). A future fixture change
# that moves these numbers fails THIS assertion, which is the point: the header and the suite
# must never drift apart.
EXPECTED_CLEAN_LONGEST_RUN=50
EXPECTED_THRASH_LONGEST_RUN=7704

# =====================================================================
# memwatch_thrash_verdict: fires on the thrashing fixture
# =====================================================================
THRASH_OUT="$(memwatch_thrash_verdict "$FIXTURE_THRASH")"
THRASH_RC=$?
if [ "$THRASH_RC" -eq 0 ] && grep -q '^THRASHING' <<<"$THRASH_OUT"; then
  common_test_pass "memwatch_thrash_verdict fires (THRASHING, rc=0) on the ph9 thrashing fixture"
else
  common_test_fail "memwatch_thrash_verdict should fire on the ph9 thrashing fixture" "rc=${THRASH_RC} out=${THRASH_OUT}"
fi
if grep -q "longest_run_s=${EXPECTED_THRASH_LONGEST_RUN}" <<<"$THRASH_OUT"; then
  common_test_pass "ph9 fixture's longest sustained AND-run matches the header's recorded figure (${EXPECTED_THRASH_LONGEST_RUN}s)"
else
  common_test_fail "ph9 fixture's longest sustained AND-run did not match the header's recorded figure" "$THRASH_OUT"
fi
THRASH_DURATION="$(grep -oE 'longest_run_s=[0-9]+' <<<"$THRASH_OUT" | cut -d= -f2)"
if [ -n "$THRASH_DURATION" ] && [ "$THRASH_DURATION" -gt 900 ]; then
  common_test_pass "ph9 fixture's sustained duration (${THRASH_DURATION}s) exceeds the 900s default threshold"
else
  common_test_fail "ph9 fixture's sustained duration did not exceed the 900s default threshold" "$THRASH_OUT"
fi

# =====================================================================
# memwatch_thrash_verdict: does NOT fire on the clean fixture
# =====================================================================
CLEAN_OUT="$(memwatch_thrash_verdict "$FIXTURE_CLEAN")"
CLEAN_RC=$?
if [ "$CLEAN_RC" -eq 1 ] && grep -q '^NOT-THRASHING' <<<"$CLEAN_OUT"; then
  common_test_pass "memwatch_thrash_verdict does not fire (NOT-THRASHING, rc=1) on the ph8 clean fixture"
else
  common_test_fail "memwatch_thrash_verdict should not fire on the ph8 clean fixture" "rc=${CLEAN_RC} out=${CLEAN_OUT}"
fi
if grep -q "longest_run_s=${EXPECTED_CLEAN_LONGEST_RUN}" <<<"$CLEAN_OUT"; then
  common_test_pass "ph8 fixture's longest sustained AND-run matches the header's recorded figure (${EXPECTED_CLEAN_LONGEST_RUN}s)"
else
  common_test_fail "ph8 fixture's longest sustained AND-run did not match the header's recorded figure" "$CLEAN_OUT"
fi

# =====================================================================
# memwatch_sampler_snippet: cgroup path named vs. absent
# =====================================================================
SNIPPET_WITH_CGROUP="$(memwatch_sampler_snippet "${WORKDIR}/mem.log" 10 "/sys/fs/cgroup/some/batch.scope")"
if grep -q '/sys/fs/cgroup/some/batch.scope/memory.current' <<<"$SNIPPET_WITH_CGROUP" \
  && grep -q '/sys/fs/cgroup/some/batch.scope/memory.swap.current' <<<"$SNIPPET_WITH_CGROUP"; then
  common_test_pass "sampler snippet built with a cgroup path names that path in both trailing columns"
else
  common_test_fail "sampler snippet with a cgroup path did not name it in both trailing columns" "$SNIPPET_WITH_CGROUP"
fi

SNIPPET_NO_CGROUP="$(memwatch_sampler_snippet "${WORKDIR}/mem.log" 10)"
if grep -q ' - -"' <<<"$SNIPPET_NO_CGROUP"; then
  common_test_pass "sampler snippet built with no cgroup path emits '-' in both trailing columns"
else
  common_test_fail "sampler snippet with no cgroup path did not emit '-' in both trailing columns" "$SNIPPET_NO_CGROUP"
fi

# The snippet is executable shell, not just string content: actually run it for one tick and
# confirm it appends a well-formed five-column line and records its own background PID.
rm -f "${WORKDIR}/live.log" "${WORKDIR}/live.log.pid"
LIVE_SNIPPET="$(memwatch_sampler_snippet "${WORKDIR}/live.log" 1)"
eval "$LIVE_SNIPPET"
sleep 1.5
if [ -f "${WORKDIR}/live.log.pid" ]; then
  LIVE_PID="$(cat "${WORKDIR}/live.log.pid")"
  kill "$LIVE_PID" 2>/dev/null
  wait "$LIVE_PID" 2>/dev/null
fi
if [ -s "${WORKDIR}/live.log" ] && [ "$(awk '{print NF}' "${WORKDIR}/live.log" | sort -u | tr -d '\n')" = "5" ]; then
  common_test_pass "sampler snippet, actually run, appends well-formed five-column lines"
else
  common_test_fail "sampler snippet did not append well-formed five-column lines when actually run" "$(cat "${WORKDIR}/live.log" 2>/dev/null)"
fi

# =====================================================================
# memwatch_thrash_verdict: malformed / empty input never crashes
# =====================================================================
MISSING_OUT="$(memwatch_thrash_verdict "${WORKDIR}/does-not-exist.log")"
MISSING_RC=$?
if [ "$MISSING_RC" -eq 2 ] && grep -q '^NOT-THRASHING' <<<"$MISSING_OUT" && grep -q 'reason=' <<<"$MISSING_OUT"; then
  common_test_pass "a missing sample file yields NOT-THRASHING with a stated reason (rc=2), not a crash"
else
  common_test_fail "a missing sample file did not yield a well-formed NOT-THRASHING/reason result" "rc=${MISSING_RC} out=${MISSING_OUT}"
fi

: > "${WORKDIR}/empty.log"
EMPTY_OUT="$(memwatch_thrash_verdict "${WORKDIR}/empty.log")"
EMPTY_RC=$?
if [ "$EMPTY_RC" -eq 2 ] && grep -q '^NOT-THRASHING' <<<"$EMPTY_OUT"; then
  common_test_pass "an empty sample file yields NOT-THRASHING (rc=2), not a crash"
else
  common_test_fail "an empty sample file did not yield a well-formed NOT-THRASHING result" "rc=${EMPTY_RC} out=${EMPTY_OUT}"
fi

printf 'not a valid line at all\ngarbage\n' > "${WORKDIR}/garbage.log"
GARBAGE_OUT="$(memwatch_thrash_verdict "${WORKDIR}/garbage.log")"
GARBAGE_RC=$?
if [ "$GARBAGE_RC" -eq 2 ] && grep -q '^NOT-THRASHING' <<<"$GARBAGE_OUT"; then
  common_test_pass "a malformed (non-numeric, <3-column) sample file yields NOT-THRASHING (rc=2), not a crash"
else
  common_test_fail "a malformed sample file did not yield a well-formed NOT-THRASHING result" "rc=${GARBAGE_RC} out=${GARBAGE_OUT}"
fi

# =====================================================================
# memwatch_measure_batch (this task's own Phase 3): sampler-min fallback (no unit given, or a
# unit whose cgroup properties cannot be read) vs. cgroup-peak (a unit whose MemoryPeak/
# MemorySwapPeak read back non-empty) -- never exits, always returns 0.
# =====================================================================
cat > "${WORKDIR}/synthetic-mem.log" <<'EOF'
1700000000 2000000 10000000 - -
1700000010 1000000 5000000 - -
1700000020 1500000 8000000 - -
EOF

memwatch_measure_batch "" "${WORKDIR}/synthetic-mem.log" "${WORKDIR}/measure-no-unit.txt"
MEASURE_RC=$?
if [ "$MEASURE_RC" -eq 0 ] \
   && grep -qF "source=sampler-min" "${WORKDIR}/measure-no-unit.txt" \
   && grep -qE "^peak_mem_bytes=[0-9]+$" "${WORKDIR}/measure-no-unit.txt" \
   && grep -qE "^peak_swap_bytes=[0-9]+$" "${WORKDIR}/measure-no-unit.txt"; then
  common_test_pass "memwatch_measure_batch with no unit writes a sampler-min measurement with numeric peak_mem_bytes/peak_swap_bytes, rc=0"
else
  common_test_fail "memwatch_measure_batch with no unit should write a well-formed sampler-min measurement" "rc=${MEASURE_RC} $(cat "${WORKDIR}/measure-no-unit.txt" 2>/dev/null)"
fi

# A unit name that was never loaded reads back empty MemoryPeak/MemorySwapPeak (or "[not set]")
# on any real systemd -- memwatch_measure_batch must fall back to sampler-min rather than
# writing an empty/garbage peak.
memwatch_measure_batch "solver-offload-test-nonexistent-unit-$$" "${WORKDIR}/synthetic-mem.log" "${WORKDIR}/measure-bad-unit.txt"
MEASURE_RC2=$?
if [ "$MEASURE_RC2" -eq 0 ] && grep -qF "source=sampler-min" "${WORKDIR}/measure-bad-unit.txt"; then
  common_test_pass "memwatch_measure_batch falls back to sampler-min when the named unit's cgroup properties cannot be read"
else
  common_test_fail "memwatch_measure_batch should fall back to sampler-min for an unreadable unit" "rc=${MEASURE_RC2} $(cat "${WORKDIR}/measure-bad-unit.txt" 2>/dev/null)"
fi

# memwatch_measure_batch never exits even against a missing sample file (sampler-min derivation
# degrades to 0 peaks rather than crashing).
memwatch_measure_batch "" "${WORKDIR}/does-not-exist-either.log" "${WORKDIR}/measure-missing.txt"
MEASURE_RC3=$?
if [ "$MEASURE_RC3" -eq 0 ] && [ -f "${WORKDIR}/measure-missing.txt" ] && grep -qF "source=sampler-min" "${WORKDIR}/measure-missing.txt"; then
  common_test_pass "memwatch_measure_batch against a missing sample file still writes a well-formed (zeroed) sampler-min measurement, never a crash"
else
  common_test_fail "memwatch_measure_batch against a missing sample file must not crash" "rc=${MEASURE_RC3}"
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
