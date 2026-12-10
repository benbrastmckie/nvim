#!/usr/bin/env bash
# test-solver-offload-fingerprint.sh - Regression suite for
# lib/solver-offload-fingerprint-lib.sh. Builds a synthetic fixture repository (a fake
# lean-toolchain, lake-manifest.json, and per-dependency lakefiles under .lake/packages/) rather
# than depending on any real Lean checkout, so this suite is self-contained.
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
  echo "ERROR: test-solver-offload-fingerprint.sh cannot locate lib/common.sh at any candidate path" >&2
  exit 2
fi
# shellcheck source=/dev/null
source "$COMMON_SH"

FP_LIB="${LIB_DIR}/solver-offload-fingerprint-lib.sh"
[ -f "$FP_LIB" ] || { echo "ERROR: expected file at $FP_LIB" >&2; exit 2; }
# shellcheck source=/dev/null
source "$FP_LIB"

PASSED=0
FAILED=0

common_test_workdir_init

# make_fixture_repo <native_dep_rev> <lean_only_dep_rev> -- builds a synthetic repo under a
# fresh scratch directory with ONE native-building dependency (precompileModules := true,
# empirically-built .so present) and ONE Lean-only dependency (no native evidence at all), and
# echoes the repo path.
make_fixture_repo() {
  local native_rev="$1" lean_rev="$2"
  local repo
  repo="$(mktemp -d -p "$WORKDIR")"
  echo "leanprover/lean4:v4.35.0" > "${repo}/lean-toolchain"

  jq -n --arg nr "$native_rev" --arg lr "$lean_rev" '
    {packages: [
      {name: "nativedep", rev: $nr, inputRev: $nr},
      {name: "leandep", rev: $lr, inputRev: $lr}
    ]}
  ' > "${repo}/lake-manifest.json"

  mkdir -p "${repo}/.lake/packages/nativedep/.lake/build/lib"
  echo "fake .so content" > "${repo}/.lake/packages/nativedep/.lake/build/lib/libFake.so"
  cat > "${repo}/.lake/packages/nativedep/lakefile.toml" <<'EOF'
name = "nativedep"
precompileModules = true
EOF

  mkdir -p "${repo}/.lake/packages/leandep/.lake/build/lib"
  cat > "${repo}/.lake/packages/leandep/lakefile.toml" <<'EOF'
name = "leandep"
EOF

  echo "$repo"
}

REPO1="$(make_fixture_repo "rev-native-aaa" "rev-lean-bbb")"

# =====================================================================
# the derived native set contains exactly the native-building dependency
# =====================================================================
NATIVE_SET="$(_fingerprint_native_set "$REPO1")"
if [ "$NATIVE_SET" = "nativedep" ]; then
  common_test_pass "derived native set contains exactly the empirically-.so-building dependency, not the Lean-only one"
else
  common_test_fail "derived native set contains exactly the empirically-.so-building dependency" "got: [$NATIVE_SET]"
fi

# =====================================================================
# digest stability across repeated calls
# =====================================================================
FP_A="$(fingerprint_compute "$REPO1")"
FP_B="$(fingerprint_compute "$REPO1")"
if [ -n "$FP_A" ] && [ "$FP_A" = "$FP_B" ]; then
  common_test_pass "digest is stable across repeated calls"
else
  common_test_fail "digest is stable across repeated calls" "A=$FP_A B=$FP_B"
fi

# =====================================================================
# changing lean-toolchain changes the digest
# =====================================================================
REPO2="$(make_fixture_repo "rev-native-aaa" "rev-lean-bbb")"
echo "leanprover/lean4:v4.36.0" > "${REPO2}/lean-toolchain"
FP_TOOLCHAIN_CHANGED="$(fingerprint_compute "$REPO2")"
if [ "$FP_TOOLCHAIN_CHANGED" != "$FP_A" ]; then
  common_test_pass "changing lean-toolchain changes the digest"
else
  common_test_fail "changing lean-toolchain changes the digest" "unchanged: $FP_A"
fi

# =====================================================================
# changing the NATIVE-building dependency's pin changes the digest
# =====================================================================
REPO3="$(make_fixture_repo "rev-native-DIFFERENT" "rev-lean-bbb")"
FP_NATIVE_PIN_CHANGED="$(fingerprint_compute "$REPO3")"
if [ "$FP_NATIVE_PIN_CHANGED" != "$FP_A" ]; then
  common_test_pass "changing the native-building dependency's pin changes the digest"
else
  common_test_fail "changing the native-building dependency's pin changes the digest" "unchanged: $FP_A"
fi

# =====================================================================
# changing a LEAN-ONLY dependency's pin does NOT change the digest
# =====================================================================
REPO4="$(make_fixture_repo "rev-native-aaa" "rev-lean-DIFFERENT")"
FP_LEAN_PIN_CHANGED="$(fingerprint_compute "$REPO4")"
if [ "$FP_LEAN_PIN_CHANGED" = "$FP_A" ]; then
  common_test_pass "changing a Lean-only dependency's pin does NOT change the digest"
else
  common_test_fail "changing a Lean-only dependency's pin does NOT change the digest" "A=$FP_A changed=$FP_LEAN_PIN_CHANGED"
fi

# =====================================================================
# an undeterminable native set refuses (no .lake/packages at all -- a genuinely clean checkout)
# =====================================================================
CLEAN_REPO="$(mktemp -d -p "$WORKDIR")"
echo "leanprover/lean4:v4.35.0" > "${CLEAN_REPO}/lean-toolchain"
jq -n '{packages: [{name: "nativedep", rev: "x", inputRev: "x"}]}' > "${CLEAN_REPO}/lake-manifest.json"
if ! fingerprint_compute "$CLEAN_REPO" >/dev/null 2>&1; then
  common_test_pass "an undeterminable native set (no .lake/packages at all) refuses rather than guessing"
else
  common_test_fail "an undeterminable native set refuses rather than guessing"
fi

# =====================================================================
# the commented-out precompileModules regression (veil's real-world case): a line starting
# with Lean's `--` comment marker must NOT count as a declaration
# =====================================================================
COMMENT_REPO="$(mktemp -d -p "$WORKDIR")"
echo "leanprover/lean4:v4.35.0" > "${COMMENT_REPO}/lean-toolchain"
jq -n '{packages: [{name: "commenteddep", rev: "x", inputRev: "x"}]}' > "${COMMENT_REPO}/lake-manifest.json"
mkdir -p "${COMMENT_REPO}/.lake/packages/commenteddep"
cat > "${COMMENT_REPO}/.lake/packages/commenteddep/lakefile.lean" <<'EOF'
package commenteddep where
  -- precompileModules := true
EOF
NATIVE_SET_COMMENT="$(_fingerprint_native_set "$COMMENT_REPO")"
if [ -z "$NATIVE_SET_COMMENT" ]; then
  common_test_pass "a commented-out precompileModules line is NOT treated as a native declaration"
else
  common_test_fail "a commented-out precompileModules line is NOT treated as a native declaration" "got: [$NATIVE_SET_COMMENT]"
fi

# =====================================================================
# fingerprint_matches rejects a snapshot description with a different digest, and one with no
# fp: token at all
# =====================================================================
if fingerprint_matches "$REPO1" "some snapshot fp:${FP_A}"; then
  common_test_pass "fingerprint_matches accepts a description carrying the correct fp: token"
else
  common_test_fail "fingerprint_matches accepts a description carrying the correct fp: token"
fi
if ! fingerprint_matches "$REPO1" "some snapshot fp:0000000000000000"; then
  common_test_pass "fingerprint_matches rejects a description carrying the WRONG fp: token"
else
  common_test_fail "fingerprint_matches rejects a description carrying the WRONG fp: token"
fi
if ! fingerprint_matches "$REPO1" "some snapshot with no fingerprint token at all"; then
  common_test_pass "fingerprint_matches rejects a description with no fp: token at all"
else
  common_test_fail "fingerprint_matches rejects a description with no fp: token at all"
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
