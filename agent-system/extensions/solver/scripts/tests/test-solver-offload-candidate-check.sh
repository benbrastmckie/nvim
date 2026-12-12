#!/usr/bin/env bash
# test-solver-offload-candidate-check.sh - Regression suite for
# solver-offload-candidate-check.sh, the verification-stage lifecycle hook that RECORDS an
# offload candidate for an over-cost build and NEVER provisions anything. Builds its own
# scratch XDG_STATE_HOME (ledger), SOLVER_OFFLOAD_PRICING_TABLE (price table), and
# SOLVER_OFFLOAD_POLICY_FILE (policy), plus scratch task directories carrying a synthetic
# .return-meta.json -- no real ledger run, price table, policy file, or task directory on this
# machine is touched. Self-contained: it spawns no heavyweight build or verification tool, so
# it runs the same way standalone or under the shared suite runner.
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
  echo "ERROR: test-solver-offload-candidate-check.sh cannot locate lib/common.sh at any candidate path" >&2
  exit 2
fi
# shellcheck source=/dev/null
source "$COMMON_SH"

HOOK="${SCRIPT_DIR}/../solver-offload-candidate-check.sh"
RUNSTATE_LIB="${LIB_DIR}/solver-offload-runstate-lib.sh"
LEDGER="${SCRIPT_DIR}/../solver-offload-ledger.sh"
FIXTURE_SRC="${SCRIPT_DIR}/fixtures/offload/pricing-fixture.json"
[ -f "$HOOK" ] || { echo "ERROR: expected file at $HOOK" >&2; exit 2; }
[ -f "$RUNSTATE_LIB" ] || { echo "ERROR: expected file at $RUNSTATE_LIB" >&2; exit 2; }
[ -f "$LEDGER" ] || { echo "ERROR: expected file at $LEDGER" >&2; exit 2; }
[ -f "$FIXTURE_SRC" ] || { echo "ERROR: expected file at $FIXTURE_SRC" >&2; exit 2; }

PASSED=0
FAILED=0

common_test_workdir_init

TODAY="$(date -u +%Y-%m-%d)"
STALE_DATE="$(date -u -d "35 days ago" +%Y-%m-%d)"
PRICING="${WORKDIR}/pricing-fixture.json"
sed -e "s/__TODAY__/${TODAY}/g" -e "s/__STALE__/${STALE_DATE}/g" "$FIXTURE_SRC" > "$PRICING"
export SOLVER_OFFLOAD_PRICING_TABLE="$PRICING"

export XDG_STATE_HOME="${WORKDIR}/state"
mkdir -p "$XDG_STATE_HOME"
# shellcheck source=/dev/null
source "$RUNSTATE_LIB"

POLICY="${WORKDIR}/policy.json"
cat > "$POLICY" <<'EOF'
{
  "ceiling_usd": 5.00,
  "currency": "USD",
  "default_shape": {"provider": "stubprov", "server_type": "testx", "location": "testloc1"},
  "read_at": "test fixture",
  "source": "test fixture"
}
EOF
export SOLVER_OFFLOAD_POLICY_FILE="$POLICY"

run_hook() {
  env SOLVER_OFFLOAD_PRICING_TABLE="$SOLVER_OFFLOAD_PRICING_TABLE" \
      XDG_STATE_HOME="$XDG_STATE_HOME" \
      SOLVER_OFFLOAD_POLICY_FILE="$SOLVER_OFFLOAD_POLICY_FILE" \
    bash "$HOOK" "$@"
}

run_ledger() {
  env SOLVER_OFFLOAD_PRICING_TABLE="$SOLVER_OFFLOAD_PRICING_TABLE" XDG_STATE_HOME="$XDG_STATE_HOME" \
    bash "$LEDGER" "$@"
}

make_task_dir() {
  local slug="$1"
  local dir="${WORKDIR}/tasks/999_${slug}"
  mkdir -p "$dir"
  echo "$dir"
}

write_return_meta() {
  local dir="$1" duration="$2"
  jq -n --argjson d "$duration" '{status: "implemented", metadata: {duration_seconds: $d}}' \
    > "${dir}/.return-meta.json"
}

# =====================================================================
# Fixture ledger history for target "T1": one closed run, 1 billed hour at $1.50/h -> exact-cost
# range for T1 is $1.50-$1.50 (a single historical point).
# =====================================================================
# The record names the machine it rented (a server entry with a known id): a record naming none
# is a run that rented nothing, which record-cost prices at an explicit zero, not a billed hour.
runstate_open "t1-hist-1" "lbl-t1-1" "stubprov" "testx" "testloc1" "/tmp/x" "T1" >/dev/null
runstate_record_resource "t1-hist-1" "server" "52001" 1 >/dev/null
T1_FILE="$(_runstate_file t1-hist-1)"
jq '.opened_at = "2026-01-01T00:00:00Z" | .closed_at = "2026-01-01T01:00:00Z" | .last_updated = .closed_at' "$T1_FILE" > "${T1_FILE}.new" && mv "${T1_FILE}.new" "$T1_FILE"
run_ledger record-cost t1-hist-1 >/dev/null

# =====================================================================
# Case 1 (over-cost): actual local build (2h at $1.50/h = $3.00) exceeds T1's own expected high
# ($1.50) -- a candidate must be recorded, and the hook must still exit 0.
# =====================================================================
DIR1="$(make_task_dir T1)"
write_return_meta "$DIR1" 7200
BEFORE_COUNT="$(run_ledger view 2>/dev/null | grep -c CANDIDATE || true)"
run_hook 999 solver "$DIR1" sess_test implement >"${WORKDIR}/case1.out" 2>&1
RC1=$?
AFTER_COUNT="$(run_ledger view 2>/dev/null | grep -c CANDIDATE || true)"
if [ "$RC1" -eq 0 ] && [ "$AFTER_COUNT" -eq "$((BEFORE_COUNT + 1))" ]; then
  common_test_pass "Case 1 (over-cost): hook exits 0 and records exactly one new candidate"
else
  common_test_fail "Case 1 (over-cost): hook exits 0 and records exactly one new candidate" "rc=$RC1 before=$BEFORE_COUNT after=$AFTER_COUNT out=$(cat "${WORKDIR}/case1.out")"
fi

CANDIDATE_VIEW="$(run_ledger view --target T1 2>/dev/null)"
if echo "$CANDIDATE_VIEW" | grep -q "CANDIDATE"; then
  common_test_pass "Case 1 (over-cost): the recorded candidate is filed under target T1"
else
  common_test_fail "Case 1 (over-cost): candidate filed under T1" "$CANDIDATE_VIEW"
fi

# =====================================================================
# Case 2 (at-or-under): actual local build (1h at $1.50/h = $1.50) equals, never exceeds, T1's
# own expected high ($1.50) -- no new candidate.
# =====================================================================
DIR2="$(make_task_dir T1)"
write_return_meta "$DIR2" 3600
BEFORE_COUNT2="$(run_ledger view 2>/dev/null | grep -c CANDIDATE || true)"
run_hook 999 solver "$DIR2" sess_test implement >"${WORKDIR}/case2.out" 2>&1
RC2=$?
AFTER_COUNT2="$(run_ledger view 2>/dev/null | grep -c CANDIDATE || true)"
if [ "$RC2" -eq 0 ] && [ "$AFTER_COUNT2" -eq "$BEFORE_COUNT2" ]; then
  common_test_pass "Case 2 (at-or-under): hook exits 0 and records no new candidate"
else
  common_test_fail "Case 2 (at-or-under): hook exits 0 and records no new candidate" "rc=$RC2 before=$BEFORE_COUNT2 after=$AFTER_COUNT2 out=$(cat "${WORKDIR}/case2.out")"
fi

# =====================================================================
# Case 3a (missing figure: no .return-meta.json at all) -- records nothing, exit 0.
# =====================================================================
DIR3A="${WORKDIR}/tasks/999_T1_nometa"
mkdir -p "$DIR3A"
BEFORE_3A="$(run_ledger view 2>/dev/null | grep -c CANDIDATE || true)"
run_hook 999 solver "$DIR3A" sess_test implement >"${WORKDIR}/case3a.out" 2>&1
RC3A=$?
AFTER_3A="$(run_ledger view 2>/dev/null | grep -c CANDIDATE || true)"
if [ "$RC3A" -eq 0 ] && [ "$AFTER_3A" -eq "$BEFORE_3A" ]; then
  common_test_pass "Case 3a (no .return-meta.json): hook exits 0, records nothing"
else
  common_test_fail "Case 3a (no .return-meta.json): hook exits 0, records nothing" "rc=$RC3A before=$BEFORE_3A after=$AFTER_3A"
fi

# =====================================================================
# Case 3b (missing figure: .return-meta.json present but no duration_seconds/started_at) --
# records nothing, exit 0.
# =====================================================================
DIR3B="${WORKDIR}/tasks/999_T1_noduration"
mkdir -p "$DIR3B"
jq -n '{status: "implemented", metadata: {}}' > "${DIR3B}/.return-meta.json"
BEFORE_3B="$(run_ledger view 2>/dev/null | grep -c CANDIDATE || true)"
run_hook 999 solver "$DIR3B" sess_test implement >"${WORKDIR}/case3b.out" 2>&1
RC3B=$?
AFTER_3B="$(run_ledger view 2>/dev/null | grep -c CANDIDATE || true)"
if [ "$RC3B" -eq 0 ] && [ "$AFTER_3B" -eq "$BEFORE_3B" ]; then
  common_test_pass "Case 3b (no duration figure): hook exits 0, records nothing"
else
  common_test_fail "Case 3b (no duration figure): hook exits 0, records nothing" "rc=$RC3B before=$BEFORE_3B after=$AFTER_3B"
fi

# =====================================================================
# Case 3c (missing figure: no policy file -- nothing to compare the actual cost against) --
# records nothing, exit 0, even though the actual duration IS present and over-cost-shaped.
# =====================================================================
DIR3C="$(make_task_dir T1)"
write_return_meta "$DIR3C" 7200
BEFORE_3C="$(run_ledger view 2>/dev/null | grep -c CANDIDATE || true)"
env SOLVER_OFFLOAD_PRICING_TABLE="$SOLVER_OFFLOAD_PRICING_TABLE" \
    XDG_STATE_HOME="$XDG_STATE_HOME" \
    SOLVER_OFFLOAD_POLICY_FILE="${WORKDIR}/does-not-exist-policy.json" \
  bash "$HOOK" 999 solver "$DIR3C" sess_test implement >"${WORKDIR}/case3c.out" 2>&1
RC3C=$?
AFTER_3C="$(run_ledger view 2>/dev/null | grep -c CANDIDATE || true)"
if [ "$RC3C" -eq 0 ] && [ "$AFTER_3C" -eq "$BEFORE_3C" ]; then
  common_test_pass "Case 3c (no policy file): hook exits 0, records nothing (absent-safe even under over-cost-shaped duration)"
else
  common_test_fail "Case 3c (no policy file): hook exits 0, records nothing" "rc=$RC3C before=$BEFORE_3C after=$AFTER_3C out=$(cat "${WORKDIR}/case3c.out")"
fi

# =====================================================================
# Case 3d (missing figure: a target AND SHAPE with NO ledger history at all -- the estimator's
# own "cannot estimate" case) -- records nothing, exit 0. Uses a dedicated policy pointing at
# the fixture's "emptyloc" shape, which the fixture pricing table documents as deliberately
# carrying no ledger history, so neither an exact-target nor a same-shape spread is available.
# =====================================================================
POLICY_EMPTY="${WORKDIR}/policy-empty.json"
cat > "$POLICY_EMPTY" <<'EOF'
{
  "ceiling_usd": 5.00,
  "currency": "USD",
  "default_shape": {"provider": "stubprov", "server_type": "testx", "location": "emptyloc"},
  "read_at": "test fixture",
  "source": "test fixture"
}
EOF
DIR3D="$(make_task_dir T_never_seen)"
write_return_meta "$DIR3D" 7200
BEFORE_3D="$(run_ledger view 2>/dev/null | grep -c CANDIDATE || true)"
env SOLVER_OFFLOAD_PRICING_TABLE="$SOLVER_OFFLOAD_PRICING_TABLE" \
    XDG_STATE_HOME="$XDG_STATE_HOME" \
    SOLVER_OFFLOAD_POLICY_FILE="$POLICY_EMPTY" \
  bash "$HOOK" 999 solver "$DIR3D" sess_test implement >"${WORKDIR}/case3d.out" 2>&1
RC3D=$?
AFTER_3D="$(run_ledger view 2>/dev/null | grep -c CANDIDATE || true)"
if [ "$RC3D" -eq 0 ] && [ "$AFTER_3D" -eq "$BEFORE_3D" ]; then
  common_test_pass "Case 3d (no ledger history for target/shape): hook exits 0, records nothing"
else
  common_test_fail "Case 3d (no ledger history): hook exits 0, records nothing" "rc=$RC3D before=$BEFORE_3D after=$AFTER_3D out=$(cat "${WORKDIR}/case3d.out")"
fi

# =====================================================================
# Case 4 (static assertion): the hook's own script text contains no provisioning entry point --
# no call to solver-offload-run.sh, no provider_create/provider_* function call, no curl, no
# hcloud. "Recording is not acting" must be checkable by direct text inspection. Comment lines
# (the hook's own header prose, which legitimately NAMES these as what it never calls) are
# excluded first, so this checks executable code only, not documentation about the guarantee.
# =====================================================================
FORBIDDEN_PATTERNS=("solver-offload-run.sh" "provider_create" "provider_destroy" "provider_wait_ready" "hcloud" "curl ")
CODE_ONLY="$(grep -vE '^\s*#' "$HOOK")"
STATIC_OK=1
STATIC_HIT=""
for pat in "${FORBIDDEN_PATTERNS[@]}"; do
  if echo "$CODE_ONLY" | grep -qF -- "$pat"; then
    STATIC_OK=0
    STATIC_HIT="$pat"
    break
  fi
done
if [ "$STATIC_OK" -eq 1 ]; then
  common_test_pass "Case 4 (static assertion): hook script text holds no provisioning entry point"
else
  common_test_fail "Case 4 (static assertion): hook script text holds no provisioning entry point" "found forbidden pattern: $STATIC_HIT"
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
