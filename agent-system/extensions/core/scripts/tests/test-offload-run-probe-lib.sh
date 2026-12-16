#!/usr/bin/env bash
# test-offload-run-probe-lib.sh - Regression suite for lib/offload-run-probe-lib.sh, the core-
# side guarded reader answering "does this caller's session own an open, progressing offload
# run?" for orchestrate-dispatch-watchdog.sh and orchestrate-cycle-postflight.sh.
#
# Each case below runs in a SUBSHELL (`( ... )`) so that sourcing both this library and the
# solver runstate/cost libraries once per case never leaks function/variable state (or an
# XDG_STATE_HOME override) into a later case.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"
# common_test_ext_root resolves agent-system/extensions regardless of source-store/deployed
# context (reading .claude-extensions.json's core.source_dir when the agent-system directory
# itself does not exist at REPO_ROOT) -- the sanctioned alternative to a literal multi-level
# `$SCRIPT_DIR/../../../solver/...` walk, which lint-test-root-resolution.sh forbids past this
# file's own SAFE_LEVELS boundary (2, for a scripts/tests/*.sh file).
SOLVER_EXT_ROOT="$(common_test_ext_root "$REPO_ROOT")"

LIB="$(common_test_resolve_subject "offload-run-probe-lib.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/offload-run-probe-lib.sh" \
  "$SCRIPT_DIR/../lib/offload-run-probe-lib.sh")" || exit 2
common_test_declare_subject "$LIB"

# The real runstate/cost libraries, resolved the same deploy-tree-first way, for fixture setup
# ONLY (opening/closing records directly) -- never for the probe's own internal resolution,
# which this suite instead redirects via SOLVER_RUNSTATE_LIB_OVERRIDE/SOLVER_COST_LIB_OVERRIDE
# below so a case can exercise "library absent" without touching the real solver extension.
RUNSTATE_LIB="$(common_test_resolve_subject "solver-offload-runstate-lib.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/solver-offload-runstate-lib.sh" \
  "$SOLVER_EXT_ROOT/solver/scripts/lib/solver-offload-runstate-lib.sh")" || exit 2
common_test_declare_subject "$RUNSTATE_LIB"
COST_LIB="$(common_test_resolve_subject "solver-offload-cost-lib.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/solver-offload-cost-lib.sh" \
  "$SOLVER_EXT_ROOT/solver/scripts/lib/solver-offload-cost-lib.sh")" || exit 2
common_test_declare_subject "$COST_LIB"

PASSED=0
FAILED=0

common_test_info "Using library: $LIB"
common_test_info "Using runstate fixture library: $RUNSTATE_LIB"
common_test_info "Using cost fixture library: $COST_LIB"

common_test_workdir_init

# =====================================================================
# Case (a): the runstate library is genuinely absent from every candidate path -- every
# function must be silent (no output) and return 0; offload_probe_available must report
# non-zero (unavailable). This is the "core must not depend on the solver extension" guard.
# =====================================================================
(
  TMP_LIB_DIR="$(mktemp -d)"
  trap 'rm -rf "$TMP_LIB_DIR"' EXIT
  cp "$LIB" "$TMP_LIB_DIR/offload-run-probe-lib.sh"
  # shellcheck disable=SC1090
  source "$TMP_LIB_DIR/offload-run-probe-lib.sh"
  export XDG_STATE_HOME="${WORKDIR}/state-absent"
  export SOLVER_OFFLOAD_OWNER="owner-self"
  OUT="$(offload_probe_open_runs_owned 2>&1)"
  RC_OPEN=$?
  if offload_probe_available; then
    echo "FAIL: case (a): offload_probe_available reported available with no runstate library on any candidate path" >&2
    exit 1
  fi
  if [ -z "$OUT" ] && [ "$RC_OPEN" -eq 0 ]; then
    exit 0
  fi
  echo "FAIL: case (a): expected silent output and rc=0, got rc=$RC_OPEN output='$OUT'" >&2
  exit 1
)
if [ $? -eq 0 ]; then
  common_test_pass "case (a): runstate library absent -- offload_probe_available is unavailable, offload_probe_open_runs_owned is silent and returns 0"
else
  common_test_fail "case (a): runstate library absent -- expected silent/0, see stderr above"
fi

# =====================================================================
# Case (b): a record owned by this caller's identity, recently touched -- emitted with
# progressing=true.
# =====================================================================
(
  export XDG_STATE_HOME="${WORKDIR}/state-b"
  mkdir -p "$XDG_STATE_HOME"
  export SOLVER_OFFLOAD_OWNER="owner-self"
  unset CLAUDE_CODE_SESSION_ID
  # shellcheck disable=SC1090
  source "$RUNSTATE_LIB"
  runstate_open "run-b" "lbl-b" "hetzner" "cpx11" "hel1" "/tmp/x" "TargetB" >/dev/null
  # shellcheck disable=SC1090
  source "$LIB"
  OUT="$(offload_probe_open_runs_owned 300)"
  echo "$OUT" | jq -e '.run_id == "run-b" and .progressing == true' >/dev/null 2>&1
)
if [ $? -eq 0 ]; then
  common_test_pass "case (b): a record owned by this identity and recently touched is emitted with progressing=true"
else
  common_test_fail "case (b): expected run-b emitted with progressing=true"
fi

# =====================================================================
# Case (c): the SAME record, aged past the staleness window -- progressing=false, but still
# emitted (ownership alone decides emission; staleness only decides `progressing`).
# =====================================================================
(
  export XDG_STATE_HOME="${WORKDIR}/state-c"
  mkdir -p "$XDG_STATE_HOME"
  export SOLVER_OFFLOAD_OWNER="owner-self"
  unset CLAUDE_CODE_SESSION_ID
  # shellcheck disable=SC1090
  source "$RUNSTATE_LIB"
  runstate_open "run-c" "lbl-c" "hetzner" "cpx11" "hel1" "/tmp/x" "TargetC" >/dev/null
  RUN_FILE="$(_runstate_file run-c)"
  OLD_TS="$(date -u -d '-1 hour' +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date -u -v-1H +%Y-%m-%dT%H:%M:%SZ 2>/dev/null)"
  jq --arg t "$OLD_TS" '.last_updated = $t' "$RUN_FILE" > "${RUN_FILE}.tmp" && mv "${RUN_FILE}.tmp" "$RUN_FILE"
  # shellcheck disable=SC1090
  source "$LIB"
  OUT="$(offload_probe_open_runs_owned 300)"
  echo "$OUT" | jq -e '.run_id == "run-c" and .progressing == false' >/dev/null 2>&1
)
if [ $? -eq 0 ]; then
  common_test_pass "case (c): the same record aged past the window is emitted with progressing=false"
else
  common_test_fail "case (c): expected run-c emitted with progressing=false"
fi

# =====================================================================
# Case (d): a record owned by a FOREIGN identity -- never emitted.
# =====================================================================
(
  export XDG_STATE_HOME="${WORKDIR}/state-d"
  mkdir -p "$XDG_STATE_HOME"
  export SOLVER_OFFLOAD_OWNER="owner-foreign"
  unset CLAUDE_CODE_SESSION_ID
  # shellcheck disable=SC1090
  source "$RUNSTATE_LIB"
  runstate_open "run-d" "lbl-d" "hetzner" "cpx11" "hel1" "/tmp/x" "TargetD" >/dev/null
  export SOLVER_OFFLOAD_OWNER="owner-self"
  # shellcheck disable=SC1090
  source "$LIB"
  OUT="$(offload_probe_open_runs_owned 300)"
  [ -z "$OUT" ]
)
if [ $? -eq 0 ]; then
  common_test_pass "case (d): a record owned by a foreign identity is never emitted"
else
  common_test_fail "case (d): expected no output for a foreign-owned record"
fi

# =====================================================================
# Case (e): an unstamped record (no owner recorded) with an empty CALLER identity -- never
# emitted. An empty identity owns nothing, matching the runstate library's own rule.
# =====================================================================
(
  export XDG_STATE_HOME="${WORKDIR}/state-e"
  mkdir -p "$XDG_STATE_HOME"
  unset SOLVER_OFFLOAD_OWNER
  unset CLAUDE_CODE_SESSION_ID
  # shellcheck disable=SC1090
  source "$RUNSTATE_LIB"
  runstate_open "run-e" "lbl-e" "hetzner" "cpx11" "hel1" "/tmp/x" "TargetE" >/dev/null
  # shellcheck disable=SC1090
  source "$LIB"
  OUT="$(offload_probe_open_runs_owned 300)"
  [ -z "$OUT" ]
)
if [ $? -eq 0 ]; then
  common_test_pass "case (e): an unstamped record with an empty caller identity is never emitted"
else
  common_test_fail "case (e): expected no output when the caller identity is empty"
fi

# =====================================================================
# Case (f): a CLOSED record -- never emitted, even if owned by this identity.
# =====================================================================
(
  export XDG_STATE_HOME="${WORKDIR}/state-f"
  mkdir -p "$XDG_STATE_HOME"
  export SOLVER_OFFLOAD_OWNER="owner-self"
  unset CLAUDE_CODE_SESSION_ID
  # shellcheck disable=SC1090
  source "$RUNSTATE_LIB"
  runstate_open "run-f" "lbl-f" "hetzner" "cpx11" "hel1" "/tmp/x" "TargetF" >/dev/null
  runstate_close "run-f" "destroyed" >/dev/null 2>&1 || true
  # shellcheck disable=SC1090
  source "$LIB"
  OUT="$(offload_probe_open_runs_owned 300)"
  [ -z "$OUT" ]
)
if [ $? -eq 0 ]; then
  common_test_pass "case (f): a closed record is never emitted even when owned by this identity"
else
  common_test_fail "case (f): expected no output for a closed record"
fi

# =====================================================================
# Case (g): the cost library is absent -- hourly_usd is null, but the run is still emitted
# (an absent cost library degrades the rate, never suppresses the run).
# =====================================================================
(
  export XDG_STATE_HOME="${WORKDIR}/state-g"
  mkdir -p "$XDG_STATE_HOME"
  export SOLVER_OFFLOAD_OWNER="owner-self"
  unset CLAUDE_CODE_SESSION_ID
  # shellcheck disable=SC1090
  source "$RUNSTATE_LIB"
  runstate_open "run-g" "lbl-g" "hetzner" "cpx11" "hel1" "/tmp/x" "TargetG" >/dev/null
  TMP_LIB_DIR="$(mktemp -d)"
  trap 'rm -rf "$TMP_LIB_DIR"' EXIT
  cp "$LIB" "$TMP_LIB_DIR/offload-run-probe-lib.sh"
  cp "$RUNSTATE_LIB" "$TMP_LIB_DIR/solver-offload-runstate-lib.sh"
  # Deliberately NOT copying the cost library into this scratch directory, so neither
  # candidate path for it resolves.
  # shellcheck disable=SC1090
  source "$TMP_LIB_DIR/offload-run-probe-lib.sh"
  OUT="$(offload_probe_open_runs_owned 300)"
  echo "$OUT" | jq -e '.run_id == "run-g" and .hourly_usd == null' >/dev/null 2>&1
)
if [ $? -eq 0 ]; then
  common_test_pass "case (g): cost library absent -- hourly_usd is null, run is still emitted"
else
  common_test_fail "case (g): expected run-g emitted with hourly_usd=null when the cost library is absent"
fi

echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
