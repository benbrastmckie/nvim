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
provider_quota_report() { :; }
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
# Summary
# ---------------------------------------------------------------------
echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
