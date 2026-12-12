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
  common_test_pass "derived native set contains exactly the statically-precompileModules-declaring dependency, not the Lean-only one"
else
  common_test_fail "derived native set contains exactly the statically-declaring dependency" "got: [$NATIVE_SET]"
fi

# =====================================================================
# REGRESSION (determinism): a dependency with a .so file PRESENT on disk but no static
# precompileModules/extern_lib declaration of its own (the real "Qq" case this fix addresses)
# must NOT be in the native set -- the only signal used now is the static declaration, so the
# SAME lake-manifest.json always derives the SAME native-set regardless of this machine's own
# incidental local build history.
# =====================================================================
REPO_DETERMINISM="$(mktemp -d -p "$WORKDIR")"
echo "leanprover/lean4:v4.35.0" > "${REPO_DETERMINISM}/lean-toolchain"
jq -n '{packages: [{name: "quietdep", rev: "rev-quiet-aaa", inputRev: "rev-quiet-aaa"}]}' > "${REPO_DETERMINISM}/lake-manifest.json"
mkdir -p "${REPO_DETERMINISM}/.lake/packages/quietdep/.lake/build/lib"
echo "fake .so content, but no static declaration" > "${REPO_DETERMINISM}/.lake/packages/quietdep/.lake/build/lib/libQuiet.so"
cat > "${REPO_DETERMINISM}/.lake/packages/quietdep/lakefile.toml" <<'EOF'
name = "quietdep"
EOF
NATIVE_SET_DETERMINISM="$(_fingerprint_native_set "$REPO_DETERMINISM")"
if [ -z "$NATIVE_SET_DETERMINISM" ]; then
  common_test_pass "determinism: a dependency with an empirical .so but NO static declaration is excluded from the native set"
else
  common_test_fail "determinism: a dependency with an empirical .so but NO static declaration is excluded from the native set" "got: [$NATIVE_SET_DETERMINISM]"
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
# REGRESSION / WIDENED COVERAGE (Phase 8): changing a LEAN-ONLY dependency's pin now DOES change
# the digest -- the inverse of this suite's own earlier assertion, flipped deliberately because
# the earlier assertion pinned the exact gap this phase closes. Measured against the real target
# repository's own git history: one of its two `lake-manifest.json`-changing commits bumped a
# Lean-only dependency's pin (Veil, plus two of its own transitive Lean-only dependencies)
# WITHOUT touching any native-building dependency's pin -- precisely this case, not a synthetic
# worry.
# =====================================================================
REPO4="$(make_fixture_repo "rev-native-aaa" "rev-lean-DIFFERENT")"
FP_LEAN_PIN_CHANGED="$(fingerprint_compute "$REPO4")"
if [ "$FP_LEAN_PIN_CHANGED" != "$FP_A" ]; then
  common_test_pass "changing a Lean-only dependency's pin NOW changes the digest (widened coverage)"
else
  common_test_fail "changing a Lean-only dependency's pin changes the digest" "unchanged: $FP_A"
fi

# =====================================================================
# WIDENED COVERAGE: fingerprint_compute no longer needs .lake/packages at all -- it reads only
# lake-manifest.json's own top-level pins, which are present on a genuinely clean, just-cloned,
# dependency-UNRESOLVED checkout. This is the positive counterpart of the precondition this
# function used to have (see the library's own PRECONDITION note).
# =====================================================================
CLEAN_REPO="$(mktemp -d -p "$WORKDIR")"
echo "leanprover/lean4:v4.35.0" > "${CLEAN_REPO}/lean-toolchain"
jq -n '{packages: [{name: "nativedep", rev: "x", inputRev: "x"}]}' > "${CLEAN_REPO}/lake-manifest.json"
if fingerprint_compute "$CLEAN_REPO" >/dev/null 2>&1; then
  common_test_pass "a genuinely clean checkout (no .lake/packages at all) now computes a digest successfully -- no dependency resolution needed"
else
  common_test_fail "a genuinely clean checkout computes a digest successfully" "$(fingerprint_compute "$CLEAN_REPO" 2>&1)"
fi

# =====================================================================
# FAIL CLOSED, NARROWED: an EMPTY dependency list (not merely an unresolved one) still refuses
# rather than fingerprinting over nothing.
# =====================================================================
EMPTY_REPO="$(mktemp -d -p "$WORKDIR")"
echo "leanprover/lean4:v4.35.0" > "${EMPTY_REPO}/lean-toolchain"
jq -n '{packages: []}' > "${EMPTY_REPO}/lake-manifest.json"
if ! fingerprint_compute "$EMPTY_REPO" >/dev/null 2>&1; then
  common_test_pass "an empty dependency list (lake-manifest.json with zero packages) refuses rather than fingerprinting over nothing"
else
  common_test_fail "an empty dependency list refuses rather than fingerprinting over nothing"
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
# fingerprint_matches: CURRENT-VERSION MATCH -- a properly versioned token carrying the current
# recipe version and the correct hash is accepted.
# =====================================================================
if fingerprint_matches "$REPO1" "some snapshot fp:v${FINGERPRINT_RECIPE_VERSION}:${FP_A}"; then
  common_test_pass "fingerprint_matches accepts a description carrying the correct versioned fp: token (current-version match)"
else
  common_test_fail "fingerprint_matches accepts a description carrying the correct versioned fp: token (current-version match)"
fi

# =====================================================================
# fingerprint_matches: SAME-VERSION HASH MISMATCH -- current recipe version, wrong hash. Must
# still reject (non-zero), and this is a HASH mismatch, not a version mismatch.
# =====================================================================
if ! fingerprint_matches "$REPO1" "some snapshot fp:v${FINGERPRINT_RECIPE_VERSION}:0000000000000000"; then
  common_test_pass "fingerprint_matches rejects a description carrying the current recipe version but the WRONG hash (same-version hash mismatch)"
else
  common_test_fail "fingerprint_matches rejects a description carrying the current recipe version but the WRONG hash (same-version hash mismatch)"
fi

# =====================================================================
# fingerprint_matches: VERSION MISMATCH -- a DIFFERENT recipe version, same hex, must still
# reject (a version mismatch is distinguishable from a hash mismatch internally, but the return
# value is non-zero in both cases, per this function's contract).
# =====================================================================
WRONG_VERSION=$((FINGERPRINT_RECIPE_VERSION + 1))
if ! fingerprint_matches "$REPO1" "some snapshot fp:v${WRONG_VERSION}:${FP_A}"; then
  common_test_pass "fingerprint_matches rejects a description carrying a different recipe version, even with the correct hash (version mismatch)"
else
  common_test_fail "fingerprint_matches rejects a description carrying a different recipe version, even with the correct hash (version mismatch)"
fi

# =====================================================================
# fingerprint_matches: LEGACY BARE TOKEN -- a pre-versioning `fp:<hex>` stamp parses as recipe
# version "unversioned" (never a parse error) and is rejected because "unversioned" never equals
# the current numeric recipe version, even when the hex itself is correct.
# =====================================================================
if ! fingerprint_matches "$REPO1" "some snapshot fp:${FP_A}"; then
  common_test_pass "fingerprint_matches rejects a legacy bare fp:<hex> token (parses as unversioned, no parse error, correctly non-matching)"
else
  common_test_fail "fingerprint_matches rejects a legacy bare fp:<hex> token (parses as unversioned, no parse error, correctly non-matching)"
fi

# =====================================================================
# fingerprint_matches rejects a description with no fp: token at all
# =====================================================================
if ! fingerprint_matches "$REPO1" "some snapshot with no fingerprint token at all"; then
  common_test_pass "fingerprint_matches rejects a description with no fp: token at all"
else
  common_test_fail "fingerprint_matches rejects a description with no fp: token at all"
fi

# =====================================================================
# fingerprint_parse_token: direct unit coverage of both shapes, independent of fingerprint_matches
# =====================================================================
PARSED_VERSIONED="$(fingerprint_parse_token "fp:v3:abcd1234")"
if [ "$PARSED_VERSIONED" = "3 abcd1234" ]; then
  common_test_pass "fingerprint_parse_token splits a versioned token into its version and hex fields"
else
  common_test_fail "fingerprint_parse_token splits a versioned token into its version and hex fields" "got: [$PARSED_VERSIONED]"
fi
PARSED_LEGACY="$(fingerprint_parse_token "fp:deadbeef")"
if [ "$PARSED_LEGACY" = "unversioned deadbeef" ]; then
  common_test_pass "fingerprint_parse_token reads a legacy bare token's version as 'unversioned', hex intact"
else
  common_test_fail "fingerprint_parse_token reads a legacy bare token's version as 'unversioned', hex intact" "got: [$PARSED_LEGACY]"
fi

# =====================================================================
# fingerprint_stamp emits the new fp:v<VERSION>:<hex> shape, not the legacy bare shape
# =====================================================================
STAMP_A="$(fingerprint_stamp "$REPO1")"
if [[ "$STAMP_A" =~ ^fp:v[0-9]+:[0-9a-f]+$ ]]; then
  common_test_pass "fingerprint_stamp emits the versioned fp:v<VERSION>:<hex> shape"
else
  common_test_fail "fingerprint_stamp emits the versioned fp:v<VERSION>:<hex> shape" "got: [$STAMP_A]"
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
