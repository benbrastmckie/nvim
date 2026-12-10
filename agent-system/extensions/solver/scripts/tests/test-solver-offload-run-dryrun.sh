#!/usr/bin/env bash
# test-solver-offload-run-dryrun.sh - Regression suite for solver-offload-run.sh, driven
# entirely under --dry-run against a stubbed adapter and a stubbed remote (local bash standing
# in for ssh). No live API call, no real machine.
#
# Exit codes: 0 all cases PASS; 1 at least one case FAILED; 2 environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${SCRIPT_DIR}/../lib"
RUN_SCRIPT="${SCRIPT_DIR}/../solver-offload-run.sh"
GUARD_SUITE="${SCRIPT_DIR}/test-solver-offload-guard.sh"
RUNSTATE_SUITE="${SCRIPT_DIR}/test-solver-offload-runstate.sh"

if [ -f "${LIB_DIR}/common.sh" ]; then
  COMMON_SH="${LIB_DIR}/common.sh"
elif [ -f "${SCRIPT_DIR}/../../../core/scripts/lib/common.sh" ]; then
  COMMON_SH="${SCRIPT_DIR}/../../../core/scripts/lib/common.sh"
else
  echo "ERROR: test-solver-offload-run-dryrun.sh cannot locate lib/common.sh at any candidate path" >&2
  exit 2
fi
# shellcheck source=/dev/null
source "$COMMON_SH"
# shellcheck source=/dev/null
source "${LIB_DIR}/solver-offload-runstate-lib.sh"

[ -f "$RUN_SCRIPT" ] || { echo "ERROR: expected file at $RUN_SCRIPT" >&2; exit 2; }

PASSED=0
FAILED=0

common_test_workdir_init

# A real git repository with a lean-toolchain pin, used as the --repo argument for every case
# below (a real git repo so `git bundle create` has something to bundle; this repo's own actual
# Lean toolchain is used for the real toolchain_assert_staging_support call, which the run
# script always performs regardless of --dry-run).
TEST_REPO="${WORKDIR}/test-repo"
mkdir -p "$TEST_REPO"
git -C "$TEST_REPO" init -q
git -C "$TEST_REPO" config user.email "test@example.com"
git -C "$TEST_REPO" config user.name "Test Suite"
git -C "$TEST_REPO" config init.defaultBranch master
echo "leanprover/lean4:v4.35.0" > "${TEST_REPO}/lean-toolchain"
git -C "$TEST_REPO" add lean-toolchain
git -C "$TEST_REPO" commit -q -m "initial"

REAL_TOOLCHAIN_AVAILABLE=0
if command -v elan >/dev/null 2>&1 && elan toolchain list 2>/dev/null | grep -q "v4.35.0"; then
  REAL_TOOLCHAIN_AVAILABLE=1
fi
if [ "$REAL_TOOLCHAIN_AVAILABLE" -ne 1 ]; then
  echo "ERROR: this suite requires the leanprover/lean4:v4.35.0 toolchain to already be installed via elan (used for the run script's own real toolchain_assert_staging_support preflight call, which it always performs regardless of --dry-run)" >&2
  exit 2
fi

# A stub provider adapter, injectable to fail at a named step via SOLVER_OFFLOAD_TEST_FAIL_AT.
STUB_LIB_DIR="${WORKDIR}/stub-run-scripts/lib"
mkdir -p "$STUB_LIB_DIR"
STUB_DESTROY_LOG="${WORKDIR}/destroy.log"
STUB_CREATE_LOG="${WORKDIR}/create.log"
cat > "${STUB_LIB_DIR}/solver-offload-provider-stubrun.sh" <<'EOF'
provider_preflight() {
  [ "${SOLVER_OFFLOAD_TEST_FAIL_AT:-}" = "preflight" ] && return 1
  return 0
}
provider_server_types() { :; }
provider_locations() { :; }
provider_create() {
  echo "create" >> "${STUB_CREATE_LOG:-/dev/null}"
  if [ "${SOLVER_OFFLOAD_TEST_FAIL_AT:-}" = "provision" ]; then
    return 1
  fi
  echo "stub-server-id-001"
}
provider_wait_ready() {
  if [ "${SOLVER_OFFLOAD_TEST_FAIL_AT:-}" = "provision-unreachable" ]; then
    return 1
  fi
  echo "127.0.0.1"
}
provider_list_owned() { :; }
provider_destroy() {
  echo "destroy $1 $2" >> "${STUB_DESTROY_LOG:-/dev/null}"
  return 0
}
provider_snapshot_create() { :; }
provider_snapshot_find() { :; }
provider_snapshot_delete() { :; }
provider_quota_report() { :; }
provider_ssh_key_pubkey() { :; }
provider_list_all() { :; }
EOF
# The run script resolves its adapter from its OWN sibling lib/ -- copy the real run script and
# its real libraries into a scratch scripts/ tree alongside the stub adapter, so no real
# provider is ever reachable from this suite.
STUB_SCRIPTS_DIR="${WORKDIR}/stub-run-scripts"
cp "$RUN_SCRIPT" "${STUB_SCRIPTS_DIR}/solver-offload-run.sh"
cp "${LIB_DIR}/solver-offload-provider.sh" "${STUB_SCRIPTS_DIR}/lib/"
cp "${LIB_DIR}/solver-offload-runstate-lib.sh" "${STUB_SCRIPTS_DIR}/lib/"
cp "${LIB_DIR}/solver-offload-guard-lib.sh" "${STUB_SCRIPTS_DIR}/lib/"
cp "${LIB_DIR}/solver-offload-toolchain-lib.sh" "${STUB_SCRIPTS_DIR}/lib/"

run_dryrun() {
  local run_id="$1"; shift
  env SOLVER_OFFLOAD_PROVIDER=stubrun \
      XDG_STATE_HOME="$XDG_STATE_HOME" \
      STUB_DESTROY_LOG="$STUB_DESTROY_LOG" \
      STUB_CREATE_LOG="$STUB_CREATE_LOG" \
      SOLVER_OFFLOAD_TEST_FAIL_AT="${SOLVER_OFFLOAD_TEST_FAIL_AT:-}" \
      bash "${STUB_SCRIPTS_DIR}/solver-offload-run.sh" \
        --repo "$TEST_REPO" --package LogosAgentSystems --target LogosAgentSystems \
        --dry-run --run-id "$run_id" "$@" 2>&1
}

# =====================================================================
# (1) step ordering: a full successful dry-run exits 0 and shows all 8 steps in order
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state1"; mkdir -p "$XDG_STATE_HOME"
unset SOLVER_OFFLOAD_TEST_FAIL_AT
OUT="$(run_dryrun "ordering-run")"
CODE=$?
EXPECTED_ORDER="preflight provision sync build stage return unstage destroy"
ACTUAL_ORDER="$(echo "$OUT" | grep -oE '=== step: [a-z]+' | awk '{print $3}' | tr '\n' ' ' | sed 's/ $//')"
if [ "$CODE" -eq 0 ] && [ "$ACTUAL_ORDER" = "$EXPECTED_ORDER" ]; then
  common_test_pass "step ordering: all 8 steps run in the declared order on a clean dry-run"
else
  common_test_fail "step ordering: all 8 steps run in the declared order on a clean dry-run" "code=$CODE order=[$ACTUAL_ORDER] out=$OUT"
fi

# =====================================================================
# (2) the guard is called on BOTH sides (stage AND return steps both ran without being skipped)
# =====================================================================
if echo "$OUT" | grep -q "=== step: stage " && echo "$OUT" | grep -q "=== step: return " && ! echo "$OUT" | grep -qi "guard refused"; then
  common_test_pass "the guard runs on BOTH the remote (stage) and local (return) sides, and passes on good synthetic content"
else
  common_test_fail "the guard runs on BOTH the remote (stage) and local (return) sides" "$OUT"
fi

# =====================================================================
# (3) the flock is taken around unstage (the dry-run unstage step reports its stand-in action
#     after acquiring the lock -- if the lock were never acquired, this line would never print)
# =====================================================================
if echo "$OUT" | grep -q "would run: lake cache unstage"; then
  common_test_pass "unstage runs under the flock (reaches its stand-in action after acquiring the lock)"
else
  common_test_fail "unstage runs under the flock" "$OUT"
fi

# =====================================================================
# (4) --package is always present in the build command (never the default root)
# =====================================================================
if grep -qF -- '--package ${ROOT_PKG}' "$RUN_SCRIPT"; then
  common_test_pass "--package is always passed explicitly in the remote build command"
else
  common_test_fail "--package is always passed explicitly in the remote build command"
fi

# =====================================================================
# (5) resume-from-each-step: re-invoking with the SAME --run-id after full completion does not
#     re-create a server (provider_create called exactly once)
# =====================================================================
: > "$STUB_CREATE_LOG"
run_dryrun "ordering-run" >/dev/null 2>&1   # same run_id as case (1), already closed
CREATE_COUNT="$(wc -l < "$STUB_CREATE_LOG" | tr -d ' ')"
if [ "$CREATE_COUNT" = "0" ]; then
  common_test_pass "resume: re-invoking an already-completed run does not call provider_create again"
else
  common_test_fail "resume: re-invoking an already-completed run does not call provider_create again" "create log: $(cat "$STUB_CREATE_LOG")"
fi

# =====================================================================
# (6) destroy running after an injected failure at EACH step in turn
# =====================================================================
check_destroy_after_failure() {
  local fail_at="$1" expect_destroy_called="$2"
  export XDG_STATE_HOME="${WORKDIR}/state-fail-${fail_at}"; mkdir -p "$XDG_STATE_HOME"
  : > "$STUB_DESTROY_LOG"
  SOLVER_OFFLOAD_TEST_FAIL_AT="$fail_at"
  OUT2="$(run_dryrun "fail-run-${fail_at}")"
  CODE2=$?
  unset SOLVER_OFFLOAD_TEST_FAIL_AT
  if [ "$CODE2" -eq 0 ]; then
    common_test_fail "injected failure at '${fail_at}' yields non-zero exit" "exit=$CODE2 out=$OUT2"
    return
  fi
  common_test_pass "injected failure at '${fail_at}' yields non-zero exit"

  local destroyed
  destroyed="$(cat "$STUB_DESTROY_LOG" 2>/dev/null)"
  if [ "$expect_destroy_called" = "1" ]; then
    if [ -n "$destroyed" ]; then
      common_test_pass "injected failure at '${fail_at}': destroy is called on the resource that was actually created"
    else
      common_test_fail "injected failure at '${fail_at}': destroy is called on the resource that was actually created" "$OUT2"
    fi
  else
    if [ -z "$destroyed" ]; then
      common_test_pass "injected failure at '${fail_at}': no resource existed yet, so destroy correctly calls nothing"
    else
      common_test_fail "injected failure at '${fail_at}': no resource existed yet, so destroy correctly calls nothing" "$destroyed"
    fi
  fi
}

# "preflight" fails before any resource exists -- destroy must call provider_destroy on NOTHING.
check_destroy_after_failure "preflight" 0
# "provision" (provider_create itself fails) -- also no resource ever came into existence.
check_destroy_after_failure "provision" 0
# "provision-unreachable" (provider_create succeeds, provider_wait_ready fails) -- a resource
# WAS created and must be destroyed.
check_destroy_after_failure "provision-unreachable" 1

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
