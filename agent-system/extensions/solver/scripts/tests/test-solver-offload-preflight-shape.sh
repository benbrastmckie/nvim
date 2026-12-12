#!/usr/bin/env bash
# test-solver-offload-preflight-shape.sh - Regression suite for solver-offload-preflight.sh's
# DEFAULT SHAPE resolution: the server type and location it probes must come from the authorized
# `default_shape` in offload-policy.json, never from a hardcoded literal, and an unreadable policy
# must REFUSE rather than fall back.
#
# WHY THIS SUITE EXISTS: preflight previously hardcoded a server type that the standing policy did
# not name, so a passing preflight established that SOME shape was available -- not the shape an
# automatic run would actually rent. A literal fallback on a policy miss reintroduces exactly that,
# which is why case (c) asserts a refusal and not a default.
#
# No live API call: the preflight script and its three libraries are copied into a scratch
# scripts/ tree alongside a hand-written stub adapter, and SOLVER_OFFLOAD_PROVIDER selects it --
# the same isolation shape test-solver-offload-run-dryrun.sh uses. The real tracked
# offload-policy.json is never read or written: every case points
# SOLVER_OFFLOAD_POLICY_FILE at its own scratch fixture, the pattern
# test-solver-offload-policy.sh already uses.
#
# Exit codes: 0 all cases PASS; 1 at least one case FAILED; 2 environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${SCRIPT_DIR}/../lib"
PREFLIGHT="${SCRIPT_DIR}/../solver-offload-preflight.sh"

if [ -f "${LIB_DIR}/common.sh" ]; then
  COMMON_SH="${LIB_DIR}/common.sh"
elif [ -f "${SCRIPT_DIR}/../../../core/scripts/lib/common.sh" ]; then
  COMMON_SH="${SCRIPT_DIR}/../../../core/scripts/lib/common.sh"
else
  echo "ERROR: test-solver-offload-preflight-shape.sh cannot locate lib/common.sh at any candidate path" >&2
  exit 2
fi
# shellcheck source=/dev/null
source "$COMMON_SH"

[ -f "$PREFLIGHT" ] || { echo "ERROR: expected file at $PREFLIGHT" >&2; exit 2; }
for _l in solver-offload-provider.sh solver-offload-toolchain-lib.sh solver-offload-policy-lib.sh; do
  [ -f "${LIB_DIR}/${_l}" ] || { echo "ERROR: expected library at ${LIB_DIR}/${_l}" >&2; exit 2; }
done

PASSED=0
FAILED=0

common_test_workdir_init

# ---------------------------------------------------------------------
# A scratch scripts/ tree: the real preflight, its real libraries, and a stub adapter. Preflight
# resolves its adapter from its OWN sibling lib/, so copying it here is what keeps every provider
# call away from a real account.
# ---------------------------------------------------------------------
STUB_SCRIPTS="${WORKDIR}/stub-scripts"
mkdir -p "${STUB_SCRIPTS}/lib"
cp "$PREFLIGHT" "${STUB_SCRIPTS}/solver-offload-preflight.sh"
cp "${LIB_DIR}/solver-offload-provider.sh" "${STUB_SCRIPTS}/lib/"
cp "${LIB_DIR}/solver-offload-toolchain-lib.sh" "${STUB_SCRIPTS}/lib/"
cp "${LIB_DIR}/solver-offload-policy-lib.sh" "${STUB_SCRIPTS}/lib/"

# The stub records the (location, server_type) pair preflight actually probed, which is what
# cases (a) and (b) read back -- a stronger assertion than the header line alone, because it
# observes the value that reached check (c) rather than the value that was printed.
cat > "${STUB_SCRIPTS}/lib/solver-offload-provider-stubshape.sh" <<'ADAPTER'
provider_preflight() { return 0; }
provider_server_types() {
  echo "probed_location=$1" >> "${STUB_PROBE_LOG:-/dev/null}"
  # Echo a type list that contains whatever preflight asks about, so check (c) passing or failing
  # is never what these cases turn on.
  printf '%s\n' ccx13 ccx43 cpx12
}
provider_locations() { printf '%s\n' hel1 fsn1; }
provider_create() { :; }
provider_create_from_snapshot() { :; }
provider_wait_ready() { :; }
provider_list_owned() { :; }
provider_destroy() { :; }
provider_snapshot_create() { :; }
provider_snapshot_find() { :; }
provider_snapshot_delete() { :; }
# provider_quota_report <server_type> <location> -- a fixture mirroring the real hetzner
# adapter's contract shape (refuse on either empty arg, shared bypass, dedicated sum-and-compare
# against a fixed conservative limit of 16), with a small hardcoded cores/cpu_type table for the
# three types this suite's provider_server_types already names. STUB_QUOTA_FAKE_USED_CORES seeds
# the "already in use" figure (default 0) and is ALWAYS announced loudly in the output when set,
# so a faked verdict can never be mistaken for a live one -- mirroring the reference gate's
# CHECK_OFFLOAD_HEADROOM_FAKE_USED_CORES seam. No live call of any kind is made.
provider_quota_report() {
  local server_type="${1:-}" location="${2:-}"
  if [ -z "$server_type" ] || [ -z "$location" ]; then
    echo "[FAIL] stub quota: both server_type and location are required (got server_type='${server_type}' location='${location}')"
    return 1
  fi
  local cores cpu_type
  case "$server_type" in
    ccx43) cores=16; cpu_type=dedicated ;;
    ccx13) cores=2; cpu_type=dedicated ;;
    cpx12) cores=2; cpu_type=shared ;;
    *) echo "[FAIL] stub quota: unknown server type '${server_type}'"; return 1 ;;
  esac
  if [ "$cpu_type" != "dedicated" ]; then
    echo "[PASS] stub quota: ${server_type} is a ${cpu_type}-CPU shape; the dedicated-vCPU allowance was NOT consulted"
    return 0
  fi
  local used="${STUB_QUOTA_FAKE_USED_CORES:-0}"
  echo "*** TEST SEAM ACTIVE: STUB_QUOTA_FAKE_USED_CORES=${used} (this verdict is NOT a live reading) ***"
  local total=$((used + cores))
  if [ "$total" -gt 16 ]; then
    echo "[FAIL] stub quota: ${server_type} wants ${cores} dedicated core(s); ${used} already in use; ${total} exceeds the conservative end of the measured limit interval [16, 31]"
    return 1
  fi
  echo "[PASS] stub quota: ${server_type} wants ${cores} dedicated core(s); ${used} already in use; ${total} is within the conservative end of [16, 31]"
  return 0
}
provider_ssh_key_pubkey() { :; }
provider_list_all() { :; }
ADAPTER

PROBE_LOG="${WORKDIR}/probe.log"

run_preflight() {
  # Deliberately NOT asserting preflight's overall exit status in cases (a)/(b): the SSH-key and
  # quota checks are about a real account, not about shape resolution, and a stub cannot satisfy
  # them honestly. These cases read the shape that reached the provider instead.
  env SOLVER_OFFLOAD_PROVIDER=stubshape \
      SOLVER_OFFLOAD_POLICY_FILE="$1" \
      STUB_PROBE_LOG="$PROBE_LOG" \
      bash "${STUB_SCRIPTS}/solver-offload-preflight.sh" "${@:2}" 2>&1
}

# run_preflight_quota <policy> <fake_used_cores> <extra preflight args...> -- as run_preflight,
# but additionally seeds STUB_QUOTA_FAKE_USED_CORES for check (f)'s new cases below. A separate
# helper rather than widening run_preflight's own signature, so the existing (a)-(d) calls above
# are untouched.
run_preflight_quota() {
  local policy="$1" used="$2"
  shift 2
  env SOLVER_OFFLOAD_PROVIDER=stubshape \
      SOLVER_OFFLOAD_POLICY_FILE="$policy" \
      STUB_PROBE_LOG="$PROBE_LOG" \
      STUB_QUOTA_FAKE_USED_CORES="$used" \
      bash "${STUB_SCRIPTS}/solver-offload-preflight.sh" "$@" 2>&1
}

# failures_count <preflight_output> -- extracts the "N" from preflight's own
# "=== preflight FAIL: N check(s) failed ===" summary line, or 0 if the run PASSed outright.
failures_count() {
  local out="$1" n
  n="$(echo "$out" | grep -oE 'preflight FAIL: [0-9]+ check' | grep -oE '[0-9]+')"
  echo "${n:-0}"
}

# ---------------------------------------------------------------------
# (a) a present policy yields its own default_shape as the default
# ---------------------------------------------------------------------
PRESENT_POLICY="${WORKDIR}/present-policy.json"
cat > "$PRESENT_POLICY" <<'EOF'
{
  "ceiling_usd": 5.00,
  "currency": "USD",
  "default_shape": {"provider": "stubprov", "server_type": "ccx43", "location": "hel1"},
  "read_at": "2026-12-10",
  "source": "test fixture"
}
EOF
: > "$PROBE_LOG"
OUT_A="$(run_preflight "$PRESENT_POLICY")"
if echo "$OUT_A" | grep -q 'server-type=ccx43 location=hel1'; then
  common_test_pass "(a) a present policy's default_shape becomes the probed shape (server-type=ccx43 location=hel1)"
else
  common_test_fail "(a) a present policy's default_shape becomes the probed shape" "$OUT_A"
fi
if grep -q 'probed_location=hel1' "$PROBE_LOG"; then
  common_test_pass "(a) the policy's location is the one that actually reached the provider's server-type query, not merely the one printed"
else
  common_test_fail "(a) the policy's location reached the provider's server-type query" "probe log: $(cat "$PROBE_LOG" 2>/dev/null) out=$OUT_A"
fi
if echo "$OUT_A" | grep -q 'ccx13'; then
  common_test_fail "(a) no hardcoded literal survives in the probed shape" "output still mentions ccx13: $OUT_A"
else
  common_test_pass "(a) no hardcoded literal survives in the probed shape (no 'ccx13' anywhere in the output)"
fi

# ---------------------------------------------------------------------
# (b) an explicit --server-type / --location overrides the policy value
# ---------------------------------------------------------------------
: > "$PROBE_LOG"
OUT_B="$(run_preflight "$PRESENT_POLICY" --server-type cpx12 --location fsn1)"
if echo "$OUT_B" | grep -q 'server-type=cpx12 location=fsn1'; then
  common_test_pass "(b) an explicit --server-type/--location wins over the policy's default_shape"
else
  common_test_fail "(b) an explicit --server-type/--location wins over the policy's default_shape" "$OUT_B"
fi
if grep -q 'probed_location=fsn1' "$PROBE_LOG"; then
  common_test_pass "(b) the overriding location is the one that reached the provider"
else
  common_test_fail "(b) the overriding location reached the provider" "probe log: $(cat "$PROBE_LOG" 2>/dev/null) out=$OUT_B"
fi

# One flag alone still takes its partner from the policy -- a half-override must not blank the
# other field and silently probe an empty location.
: > "$PROBE_LOG"
OUT_B2="$(run_preflight "$PRESENT_POLICY" --server-type cpx12)"
if echo "$OUT_B2" | grep -q 'server-type=cpx12 location=hel1'; then
  common_test_pass "(b) --server-type alone keeps the policy's location rather than blanking it"
else
  common_test_fail "(b) --server-type alone keeps the policy's location" "$OUT_B2"
fi

# ---------------------------------------------------------------------
# (c) a policy miss REFUSES with a named diagnostic and a non-zero exit -- never a literal
#     fallback. Three miss shapes, because the policy reader treats all three as absent.
# ---------------------------------------------------------------------
MALFORMED_POLICY="${WORKDIR}/malformed-policy.json"
printf '{ this is not json' > "$MALFORMED_POLICY"
NOSHAPE_POLICY="${WORKDIR}/noshape-policy.json"
printf '{ "ceiling_usd": 5.00, "currency": "USD" }\n' > "$NOSHAPE_POLICY"

check_refusal() {
  local label="$1" policy="$2"
  local out code
  out="$(run_preflight "$policy")"
  code=$?
  if [ "$code" -ne 0 ] \
     && echo "$out" | grep -q 'no authorized default shape could be read' \
     && echo "$out" | grep -qF "$policy"; then
    common_test_pass "(c) ${label}: refuses with a non-zero exit (${code}) and a diagnostic naming the policy file"
  else
    common_test_fail "(c) ${label}: refuses with a non-zero exit and a diagnostic naming the policy file" "code=$code out=$out"
  fi
  if echo "$out" | grep -qE 'ccx13|ccx43'; then
    common_test_fail "(c) ${label}: the refusal names NO fallback shape" "a server type leaked into the refusal path, which is the literal-fallback defect this case exists to prevent: $out"
  else
    common_test_pass "(c) ${label}: the refusal names no fallback shape at all"
  fi
}

check_refusal "absent policy file" "${WORKDIR}/does-not-exist-policy.json"
check_refusal "malformed policy JSON" "$MALFORMED_POLICY"
check_refusal "policy with no default_shape" "$NOSHAPE_POLICY"

# The refusal is a REFUSAL, not a blanket inability to run: the same miss plus explicit values
# for BOTH fields proceeds, which is the documented escape hatch.
: > "$PROBE_LOG"
OUT_C4="$(run_preflight "${WORKDIR}/does-not-exist-policy.json" --server-type ccx43 --location hel1)"
if echo "$OUT_C4" | grep -q 'server-type=ccx43 location=hel1' && ! echo "$OUT_C4" | grep -q 'no authorized default shape'; then
  common_test_pass "(c) a policy miss plus explicit --server-type AND --location proceeds -- the refusal is scoped to an unresolved shape, not a hard stop"
else
  common_test_fail "(c) a policy miss plus explicit --server-type AND --location proceeds" "$OUT_C4"
fi

# ---------------------------------------------------------------------
# (d) the shipped script carries no hardcoded shape literal at all.
# ---------------------------------------------------------------------
if grep -qE '^(SERVER_TYPE|LOCATION)="[a-z]' "$PREFLIGHT"; then
  common_test_fail "(d) solver-offload-preflight.sh declares no hardcoded SERVER_TYPE/LOCATION literal" "$(grep -nE '^(SERVER_TYPE|LOCATION)="' "$PREFLIGHT")"
else
  common_test_pass "(d) solver-offload-preflight.sh declares no hardcoded SERVER_TYPE/LOCATION literal"
fi

# ---------------------------------------------------------------------
# (e) check (f)'s new headroom PASS/FAIL behavior, folded into FAILURES. No new live provider
# call is made by any case below: the stubbed adapter above never calls hcloud, and the one
# direct-sourcing case further down never reaches _hetzner_hcloud at all (it refuses first).
# ---------------------------------------------------------------------

# (e1) dedicated-within-limit: 0 used + ccx43's 16 cores = 16, not > 16 -- PASS. Also the
# baseline FAILURES count the next case (e2) is compared against.
OUT_E1="$(run_preflight_quota "$PRESENT_POLICY" 0)"
if echo "$OUT_E1" | grep -q '\[PASS\] (f) dedicated-vCPU headroom'; then
  common_test_pass "(e1) dedicated-within-limit (0 used + 16 requested = 16): check (f) PASSes"
else
  common_test_fail "(e1) dedicated-within-limit: check (f) PASSes" "$OUT_E1"
fi
FAILURES_BASELINE="$(failures_count "$OUT_E1")"

# (e2) dedicated-over-limit: 16 used + ccx43's 16 cores = 32, > 16 -- FAIL, naming the interval.
# The overall FAILURES count must be exactly one more than (e1)'s baseline, confirming check (f)
# is actually folded into the aggregate the way checks (a)-(e) are, not merely printed.
OUT_E2="$(run_preflight_quota "$PRESENT_POLICY" 16)"
if echo "$OUT_E2" | grep -q '\[FAIL\] (f) dedicated-vCPU headroom' && echo "$OUT_E2" | grep -qF '[16, 31]'; then
  common_test_pass "(e2) dedicated-over-limit (16 used + 16 requested = 32): check (f) FAILs naming the measured interval [16, 31]"
else
  common_test_fail "(e2) dedicated-over-limit: check (f) FAILs naming the interval" "$OUT_E2"
fi
FAILURES_OVER="$(failures_count "$OUT_E2")"
if [ "$FAILURES_OVER" -eq "$((FAILURES_BASELINE + 1))" ]; then
  common_test_pass "(e2) check (f)'s FAIL is folded into the overall FAILURES count (baseline ${FAILURES_BASELINE} -> ${FAILURES_OVER}), inverting the seeded usage alone flips the outcome"
else
  common_test_fail "(e2) check (f)'s FAIL is folded into the overall FAILURES count" "baseline=${FAILURES_BASELINE} over=${FAILURES_OVER} out=$OUT_E2"
fi

# (e3) exact-boundary: 14 used + ccx13's 2 cores = 16, not > 16 -- PASS (the comparison is `-gt`,
# never `-ge`). A different shape/usage pair than (e1) so this is not merely (e1) repeated.
OUT_E3="$(run_preflight_quota "$PRESENT_POLICY" 14 --server-type ccx13 --location hel1)"
if echo "$OUT_E3" | grep -q '\[PASS\] (f) dedicated-vCPU headroom'; then
  common_test_pass "(e3) exact-boundary (14 used + 2 requested = 16): check (f) PASSes, not FAILs, at the boundary itself"
else
  common_test_fail "(e3) exact-boundary: check (f) PASSes at the boundary" "$OUT_E3"
fi

# (e4) shared: the allowance is stated as NOT consulted, and the seeded usage (999, deliberately
# implausible) never reaches the output at all -- proof the dedicated-core sum is never read for
# a non-dedicated shape, not merely that the printed verdict happens to be PASS.
OUT_E4="$(run_preflight_quota "$PRESENT_POLICY" 999 --server-type cpx12 --location hel1)"
if echo "$OUT_E4" | grep -q '\[PASS\] (f) dedicated-vCPU headroom' && echo "$OUT_E4" | grep -qi 'not consulted'; then
  common_test_pass "(e4) shared request: check (f) PASSes, stating the allowance was not consulted"
else
  common_test_fail "(e4) shared request: check (f) PASSes with 'not consulted' wording" "$OUT_E4"
fi
if echo "$OUT_E4" | grep -q '999'; then
  common_test_fail "(e4) shared request: the seeded dedicated-core usage is never read" "the seeded value 999 leaked into output, meaning the allowance WAS read: $OUT_E4"
else
  common_test_pass "(e4) shared request: the seeded dedicated-core usage (999) never appears -- the allowance was genuinely never read"
fi

# (e5) empty server_type/location refuses rather than probing an empty string -- exercised
# directly against the REAL hetzner adapter's provider_quota_report (not the stub above), since
# solver-offload-preflight.sh's own upstream shape-resolution refusal (case (c) above) never lets
# an empty value reach check (f) through the normal CLI path. _hetzner_hcloud is overridden to
# prove this function returns before any live call, never merely redirected to a stub that
# happens to succeed.
HETZNER_ADAPTER_REAL="${LIB_DIR}/solver-offload-provider-hetzner.sh"
LIVE_CALL_LOG="${WORKDIR}/live-call.log"
rm -f "$LIVE_CALL_LOG"
OUT_E5="$(
  bash -c '
    source "'"$HETZNER_ADAPTER_REAL"'"
    _hetzner_hcloud() { echo "LIVE CALL: $*" >> "'"$LIVE_CALL_LOG"'"; return 1; }
    provider_quota_report "" "hel1"; echo "exit1=$?"
    provider_quota_report "ccx43" ""; echo "exit2=$?"
  ' 2>&1
)"
if echo "$OUT_E5" | grep -q 'exit1=1' && echo "$OUT_E5" | grep -q 'exit2=1'; then
  common_test_pass "(e5) the real adapter's provider_quota_report refuses (returns 1) on an empty server_type and on an empty location"
else
  common_test_fail "(e5) the real adapter's provider_quota_report refuses on either empty argument" "$OUT_E5"
fi
if [ ! -s "$LIVE_CALL_LOG" ]; then
  common_test_pass "(e5) no live provider call is made for either empty-argument case"
else
  common_test_fail "(e5) no live provider call is made for either empty-argument case" "$(cat "$LIVE_CALL_LOG")"
fi

# ---------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------
echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
