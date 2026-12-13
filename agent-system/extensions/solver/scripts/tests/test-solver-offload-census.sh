#!/usr/bin/env bash
# test-solver-offload-census.sh - Regression suite for lib/solver-offload-census-lib.sh. Sources
# ONLY the new library -- never solver-offload-run.sh. No live API call and no rental.
#
# Fixture technique (measured live during this task's research round): `exec -a NAME` does NOT
# rewrite /proc/<pid>/comm (it rewrites argv[0] only), and this machine's coreutils-full multicall
# binary refuses an unrecognized argv[0] outright. A tiny script file literally NAMED `lean`
# (`#!/bin/sh` + a bounded `sleep`), executed directly, DOES produce `comm == lean` and IS matched
# by `pgrep -x lean` -- this is the technique both cases below use.
#
# Exit codes: 0 both cases PASS; 1 at least one case FAILED; 2 environment error.
#
# MUTATION-CHECKED: both cases below were falsified, not merely written. Mutant A (in
# solver-offload-census-lib.sh, bypassing the `_census_is_descendant_of` filter so every
# `pgrep -x` name match counts as a hit -- the pre-fix bare-pgrep behavior) turned test (a) RED
# (3 foreign/unrelated "lean" hits reported, including this machine's own real `lean --worker`
# and `lean --server` processes) while leaving test (b) green. Mutant B (truncating the ancestry
# walk's hop limit to 1, i.e. inspecting only the candidate's direct parent) turned test (b) RED
# while leaving test (a) green. Both mutants were reverted; neither remains in the tree.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${SCRIPT_DIR}/../lib"

if [ -f "${LIB_DIR}/common.sh" ]; then
  COMMON_SH="${LIB_DIR}/common.sh"
elif [ -f "${SCRIPT_DIR}/../../../core/scripts/lib/common.sh" ]; then
  COMMON_SH="${SCRIPT_DIR}/../../../core/scripts/lib/common.sh"
else
  echo "ERROR: test-solver-offload-census.sh cannot locate lib/common.sh at any candidate path" >&2
  exit 2
fi
# shellcheck source=/dev/null
source "$COMMON_SH"

CENSUS_LIB="${LIB_DIR}/solver-offload-census-lib.sh"
[ -f "$CENSUS_LIB" ] || { echo "ERROR: expected file at $CENSUS_LIB" >&2; exit 2; }
# shellcheck source=/dev/null
source "$CENSUS_LIB"

PASSED=0
FAILED=0

common_test_workdir_init

# Every pid this suite spawns is captured here and explicitly killed/waited in an EXIT trap, so
# no `lean`-named orphan survives the suite on a machine that already runs a real `lean` tree.
# common_test_workdir_init already installed its own `trap ... EXIT` to remove $WORKDIR; bash
# keeps only the LAST trap registered for a given signal, so this replacement trap does both:
# kill/wait every spawned pid, then remove $WORKDIR itself.
SPAWNED_PIDS=()
_census_test_cleanup() {
  local p
  for p in "${SPAWNED_PIDS[@]:-}"; do
    [ -n "$p" ] || continue
    kill "$p" 2>/dev/null || true
  done
  for p in "${SPAWNED_PIDS[@]:-}"; do
    [ -n "$p" ] || continue
    wait "$p" 2>/dev/null || true
  done
  rm -rf "$WORKDIR"
}
trap _census_test_cleanup EXIT

LEAN_SCRIPT="${WORKDIR}/lean"
cat > "$LEAN_SCRIPT" <<'EOF'
#!/bin/sh
sleep 60
EOF
chmod +x "$LEAN_SCRIPT"

# =====================================================================
# Test (a): a foreign `lean`-named process that is NOT a descendant of the declared root pid
# must register NO hit.
#
# The foreign fixture is rooted away via a double-fork detach, not merely `setsid` (which
# changes session id, not ppid, and so would NOT actually break the ppid chain this walk
# follows). An immediate child forks the real `lean` fixture as its own child, then exits
# instantly; the fixture is orphaned and reparented away from this whole process tree (to the
# nearest subreaper, typically pid 1) BEFORE the walk ever runs -- guaranteeing it is not a
# descendant of any pid in this test script's own ancestry, including whatever root pid is
# declared below, regardless of which root is chosen.
# =====================================================================

# ROOT (a): a real, alive sentinel process standing in for the corroborating build's own pid.
# Must be real and alive -- a root pid that has already vanished would make every candidate
# "not a descendant" trivially (vanished ancestor -> not-a-hit), passing this case vacuously
# without exercising the walk at all.
sleep 300 &
ROOT_PID_A=$!
SPAWNED_PIDS+=("$ROOT_PID_A")

FOREIGN_PID_FILE="${WORKDIR}/foreign.pid"
(
  "$LEAN_SCRIPT" &
  echo "$!" > "$FOREIGN_PID_FILE"
  exit 0
) &
_foreign_detach_pid=$!
wait "$_foreign_detach_pid" 2>/dev/null || true

# Wait for the pid file and for the fixture to actually be reparented (ppid != the now-exited
# detach-helper's pid) before asserting anything.
_waited=0
while [ ! -s "$FOREIGN_PID_FILE" ] && [ "$_waited" -lt 50 ]; do
  sleep 0.1
  _waited=$((_waited + 1))
done
FOREIGN_PID="$(cat "$FOREIGN_PID_FILE" 2>/dev/null || true)"
if [ -z "$FOREIGN_PID" ]; then
  common_test_fail "test (a) setup: foreign lean-named fixture never reported its pid" "waited=${_waited}"
else
  SPAWNED_PIDS+=("$FOREIGN_PID")
  _waited=0
  while [ "$(awk '{print $4}' "/proc/${FOREIGN_PID}/stat" 2>/dev/null || echo "$_foreign_detach_pid")" = "$_foreign_detach_pid" ] && [ "$_waited" -lt 50 ]; do
    sleep 0.1
    _waited=$((_waited + 1))
  done

  if [ ! -d "/proc/${FOREIGN_PID}" ]; then
    common_test_fail "test (a) setup: foreign lean-named fixture (pid ${FOREIGN_PID}) is not alive to sample" "$(ls /proc/${FOREIGN_PID} 2>&1)"
  else
    HITS_A="$(census_descendant_hits "$ROOT_PID_A" lean cvc5)"
    if [ -z "$HITS_A" ]; then
      common_test_pass "test (a): a foreign lean-named process that is NOT a descendant of the root pid registers no hit"
    else
      common_test_fail "test (a): a foreign lean-named process that is NOT a descendant of the root pid registers no hit" "$HITS_A"
    fi
  fi
fi

# =====================================================================
# Test (b): a genuine `lean`-named descendant of the root pid at GRANDCHILD depth (not merely a
# direct child) MUST register a hit, carrying its pid, its immediate parent, and its command
# line.
#
# Process tree built: ROOT_PID_B (stands in for $_build_pid) -> MID (direct child of root) ->
# the lean-named fixture (child of MID, i.e. grandchild of root).
# =====================================================================

MID_PID_FILE="${WORKDIR}/mid.pid"
GRANDCHILD_PID_FILE="${WORKDIR}/grandchild.pid"

(
  # ROOT_PID_B: this whole subshell's own pid is the declared root for test (b).
  (
    # MID: one hop below root.
    "$LEAN_SCRIPT" &
    echo "$!" > "$GRANDCHILD_PID_FILE"
    wait
  ) &
  echo "$!" > "$MID_PID_FILE"
  wait
) &
ROOT_PID_B=$!
SPAWNED_PIDS+=("$ROOT_PID_B")

_waited=0
while { [ ! -s "$MID_PID_FILE" ] || [ ! -s "$GRANDCHILD_PID_FILE" ]; } && [ "$_waited" -lt 50 ]; do
  sleep 0.1
  _waited=$((_waited + 1))
done
MID_PID="$(cat "$MID_PID_FILE" 2>/dev/null || true)"
GRANDCHILD_PID="$(cat "$GRANDCHILD_PID_FILE" 2>/dev/null || true)"

if [ -z "$MID_PID" ] || [ -z "$GRANDCHILD_PID" ]; then
  common_test_fail "test (b) setup: root/mid/grandchild fixture tree never reported both pids" "mid=${MID_PID} grandchild=${GRANDCHILD_PID}"
else
  SPAWNED_PIDS+=("$MID_PID" "$GRANDCHILD_PID")

  if [ ! -d "/proc/${GRANDCHILD_PID}" ]; then
    common_test_fail "test (b) setup: grandchild lean-named fixture (pid ${GRANDCHILD_PID}) is not alive to sample" "$(ls /proc/${GRANDCHILD_PID} 2>&1)"
  else
    # Sanity: the fixture must actually BE at grandchild depth (its immediate parent is MID_PID,
    # not ROOT_PID_B), so this case cannot vacuously pass via a direct-child shortcut.
    GRANDCHILD_IMMEDIATE_PPID="$(awk '{print $4}' "/proc/${GRANDCHILD_PID}/stat" 2>/dev/null || true)"
    if [ "$GRANDCHILD_IMMEDIATE_PPID" != "$MID_PID" ]; then
      common_test_fail "test (b) setup: fixture's immediate parent (${GRANDCHILD_IMMEDIATE_PPID}) is not MID (${MID_PID}) -- not actually at grandchild depth" ""
    else
      HITS_B="$(census_descendant_hits "$ROOT_PID_B" lean cvc5)"
      if echo "$HITS_B" | grep -qE "^lean pid=${GRANDCHILD_PID} ppid=${MID_PID} cmdline=.*lean"; then
        common_test_pass "test (b): a genuine grandchild-depth lean-named descendant registers a hit carrying its pid, parent, and command line"
      else
        common_test_fail "test (b): a genuine grandchild-depth lean-named descendant registers a hit carrying its pid, parent, and command line" "$HITS_B"
      fi
    fi
  fi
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
