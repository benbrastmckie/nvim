#!/usr/bin/env bash
# test-solver-offload-guard.sh - Regression suite for lib/solver-offload-guard-lib.sh, the
# mechanical root-package guard.
#
# Builds a FAKE Lake cache `outputs/<pkg>/<hash>.json` bookkeeping tree under a scratch
# directory for every case -- no real `lake` invocation, no network, no dependency on this
# machine's actual toolchain cache contents. The two fixtures under fixtures/offload/ supply the
# mappings-file side; this suite supplies the matching fake cache-bookkeeping side.
#
# Exit codes: 0 all cases PASS; 1 at least one case FAILED; 2 environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${SCRIPT_DIR}/../lib"
FIXTURES_DIR="${SCRIPT_DIR}/fixtures/offload"

if [ -f "${LIB_DIR}/common.sh" ]; then
  COMMON_SH="${LIB_DIR}/common.sh"
elif [ -f "${SCRIPT_DIR}/../../../core/scripts/lib/common.sh" ]; then
  COMMON_SH="${SCRIPT_DIR}/../../../core/scripts/lib/common.sh"
else
  echo "ERROR: test-solver-offload-guard.sh cannot locate lib/common.sh at any candidate path" >&2
  exit 2
fi
# shellcheck source=/dev/null
source "$COMMON_SH"

GUARD_LIB="${LIB_DIR}/solver-offload-guard-lib.sh"
[ -f "$GUARD_LIB" ] || { echo "ERROR: expected file at $GUARD_LIB" >&2; exit 2; }
# shellcheck source=/dev/null
source "$GUARD_LIB"

MAP_ROOT_ONLY="${FIXTURES_DIR}/map-root-only.jsonl"
MAP_DEP_ARTIFACT="${FIXTURES_DIR}/map-dependency-artifact.jsonl"
[ -f "$MAP_ROOT_ONLY" ] || { echo "ERROR: expected fixture at $MAP_ROOT_ONLY" >&2; exit 2; }
[ -f "$MAP_DEP_ARTIFACT" ] || { echo "ERROR: expected fixture at $MAP_DEP_ARTIFACT" >&2; exit 2; }

PASSED=0
FAILED=0

common_test_workdir_init

ROOT_PKG="LogosAgentSystems"
CACHE_DIR="${WORKDIR}/fake-lake-cache"
mkdir -p "${CACHE_DIR}/outputs/${ROOT_PKG}" "${CACHE_DIR}/outputs/cvc5"
echo '{}' > "${CACHE_DIR}/outputs/${ROOT_PKG}/aaaa1111aaaa1111.json"
echo '{}' > "${CACHE_DIR}/outputs/${ROOT_PKG}/bbbb2222bbbb2222.json"
echo '{}' > "${CACHE_DIR}/outputs/cvc5/cccc3333cccc3333.json"

# =====================================================================
# the root-only fixture passes
# =====================================================================
if guard_check_mappings "$MAP_ROOT_ONLY" "$ROOT_PKG" "$CACHE_DIR" 2>/tmp/guard-test-root-only.$$; then
  common_test_pass "root-only mappings fixture is accepted"
else
  common_test_fail "root-only mappings fixture is accepted" "$(cat /tmp/guard-test-root-only.$$ 2>/dev/null)"
fi
rm -f /tmp/guard-test-root-only.$$

# =====================================================================
# the dependency-artifact fixture is REFUSED, naming the offending hash and owning package
# =====================================================================
out="$(guard_check_mappings "$MAP_DEP_ARTIFACT" "$ROOT_PKG" "$CACHE_DIR" 2>&1)"
code=$?
if [ "$code" -ne 0 ] && echo "$out" | grep -q "cccc3333cccc3333" && echo "$out" | grep -q "cvc5"; then
  common_test_pass "dependency-artifact fixture is REFUSED, naming the offending hash and owning package"
else
  common_test_fail "dependency-artifact fixture is REFUSED, naming the offending hash and owning package" "exit=$code output=$out"
fi

# Same check via guard_check_staging_dir, with the fixture copied to the fixed outputs.jsonl name.
STAGE_DIR_GOOD="${WORKDIR}/staging-good"
mkdir -p "$STAGE_DIR_GOOD"
cp "$MAP_ROOT_ONLY" "${STAGE_DIR_GOOD}/outputs.jsonl"
if guard_check_staging_dir "$STAGE_DIR_GOOD" "$ROOT_PKG" "$CACHE_DIR" 2>/tmp/guard-test-stage-good.$$; then
  common_test_pass "guard_check_staging_dir accepts a root-only staging directory"
else
  common_test_fail "guard_check_staging_dir accepts a root-only staging directory" "$(cat /tmp/guard-test-stage-good.$$ 2>/dev/null)"
fi
rm -f /tmp/guard-test-stage-good.$$

# PARTIAL (SUBSET) STAGING DIRECTORY (Phase 3): a staging directory holding only a SUBSET of a
# target's eventual hashes -- exactly what per-batch staging produces after one of several
# batches has run -- is accepted on the same terms as a complete one. guard_check_staging_dir's
# ownership derivation reads whatever hashes the given outputs.jsonl currently holds against
# whatever cache_dir/outputs/ bookkeeping currently exists; it has no dependency on how many
# stage calls preceded this one or how many batches the manifest will eventually represent, so a
# one-hash-of-two manifest is attributed exactly like the two-hash fixture above.
STAGE_DIR_PARTIAL="${WORKDIR}/staging-partial"
mkdir -p "$STAGE_DIR_PARTIAL"
{
  echo '"2026-03-17"'
  echo '["aaaa1111aaaa1111","root-artifact-one.ltar"]'
} > "${STAGE_DIR_PARTIAL}/outputs.jsonl"
if guard_check_staging_dir "$STAGE_DIR_PARTIAL" "$ROOT_PKG" "$CACHE_DIR" 2>/tmp/guard-test-stage-partial.$$; then
  common_test_pass "guard_check_staging_dir accepts a staging directory holding only a subset (one of two) of a target's hashes"
else
  common_test_fail "guard_check_staging_dir accepts a staging directory holding only a subset of a target's hashes" "$(cat /tmp/guard-test-stage-partial.$$ 2>/dev/null)"
fi
rm -f /tmp/guard-test-stage-partial.$$

STAGE_DIR_BAD="${WORKDIR}/staging-bad"
mkdir -p "$STAGE_DIR_BAD"
cp "$MAP_DEP_ARTIFACT" "${STAGE_DIR_BAD}/outputs.jsonl"
if ! guard_check_staging_dir "$STAGE_DIR_BAD" "$ROOT_PKG" "$CACHE_DIR" >/dev/null 2>&1; then
  common_test_pass "guard_check_staging_dir REFUSES a staging directory containing a dependency artifact"
else
  common_test_fail "guard_check_staging_dir REFUSES a staging directory containing a dependency artifact"
fi

# =====================================================================
# fail-closed cases
# =====================================================================

# (1) unreadable/missing outputs.jsonl inside a staging directory
STAGE_DIR_EMPTY="${WORKDIR}/staging-empty"
mkdir -p "$STAGE_DIR_EMPTY"
if ! guard_check_staging_dir "$STAGE_DIR_EMPTY" "$ROOT_PKG" "$CACHE_DIR" >/dev/null 2>&1; then
  common_test_pass "fail-closed: a staging directory with no outputs.jsonl refuses"
else
  common_test_fail "fail-closed: a staging directory with no outputs.jsonl refuses"
fi

# (2) a line that does not parse as a 2-element [string,string] array
BAD_MAP="${WORKDIR}/map-unparseable.jsonl"
cat > "$BAD_MAP" <<'EOF'
"2026-03-17"
not valid json at all
EOF
if ! guard_check_mappings "$BAD_MAP" "$ROOT_PKG" "$CACHE_DIR" >/dev/null 2>&1; then
  common_test_pass "fail-closed: an unparseable record line refuses"
else
  common_test_fail "fail-closed: an unparseable record line refuses"
fi

# (3) a record whose second element is missing (malformed shape)
BAD_MAP2="${WORKDIR}/map-malformed-shape.jsonl"
cat > "$BAD_MAP2" <<'EOF'
"2026-03-17"
["aaaa1111aaaa1111"]
EOF
if ! guard_check_mappings "$BAD_MAP2" "$ROOT_PKG" "$CACHE_DIR" >/dev/null 2>&1; then
  common_test_pass "fail-closed: a malformed-shape record (missing second element) refuses"
else
  common_test_fail "fail-closed: a malformed-shape record (missing second element) refuses"
fi

# (4) a hash that exists under no package directory at all (unknown provenance)
UNKNOWN_MAP="${WORKDIR}/map-unknown-hash.jsonl"
cat > "$UNKNOWN_MAP" <<'EOF'
"2026-03-17"
["ffffffffffffffff","nowhere.ltar"]
EOF
out="$(guard_check_mappings "$UNKNOWN_MAP" "$ROOT_PKG" "$CACHE_DIR" 2>&1)"
code=$?
if [ "$code" -ne 0 ] && echo "$out" | grep -qi "unknown provenance"; then
  common_test_pass "fail-closed: a hash found under no package directory refuses (unknown provenance)"
else
  common_test_fail "fail-closed: a hash found under no package directory refuses (unknown provenance)" "exit=$code output=$out"
fi

# (5) missing outputs/ bookkeeping directory entirely under the cache dir
NO_OUTPUTS_CACHE="${WORKDIR}/cache-no-outputs-dir"
mkdir -p "$NO_OUTPUTS_CACHE"
if ! guard_check_mappings "$MAP_ROOT_ONLY" "$ROOT_PKG" "$NO_OUTPUTS_CACHE" >/dev/null 2>&1; then
  common_test_pass "fail-closed: a cache dir with no outputs/ bookkeeping tree refuses"
else
  common_test_fail "fail-closed: a cache dir with no outputs/ bookkeeping tree refuses"
fi

# (6) root package has never been built under this cache (no outputs/<root_pkg>/ directory)
NO_ROOT_DIR_CACHE="${WORKDIR}/cache-no-root-dir"
mkdir -p "${NO_ROOT_DIR_CACHE}/outputs/cvc5"
if ! guard_check_mappings "$MAP_ROOT_ONLY" "$ROOT_PKG" "$NO_ROOT_DIR_CACHE" >/dev/null 2>&1; then
  common_test_pass "fail-closed: a cache with no root-package outputs directory refuses"
else
  common_test_fail "fail-closed: a cache with no root-package outputs directory refuses"
fi

# =====================================================================
# guard_write_verified_marker / guard_check_verified_marker (the LOCAL-side mechanism, a
# content-identity check against the REMOTE's already-passed verdict -- added after a live
# Phase 7 incident proved guard_check_mappings/guard_check_staging_dir cannot work on the local
# side for genuinely new content; see this library's own header)
# =====================================================================
MARKER_DIR="${WORKDIR}/marker-staging"
mkdir -p "$MARKER_DIR"
cp "$MAP_ROOT_ONLY" "${MARKER_DIR}/outputs.jsonl"

if ! guard_check_verified_marker "$MARKER_DIR" >/dev/null 2>&1; then
  common_test_pass "guard_check_verified_marker refuses when no marker file exists yet"
else
  common_test_fail "guard_check_verified_marker refuses when no marker file exists yet"
fi

if guard_write_verified_marker "$MARKER_DIR" >/dev/null 2>&1 && guard_check_verified_marker "$MARKER_DIR" >/dev/null 2>&1; then
  common_test_pass "guard_check_verified_marker accepts a freshly-written marker matching the current outputs.jsonl"
else
  common_test_fail "guard_check_verified_marker accepts a freshly-written marker matching the current outputs.jsonl"
fi

# Tamper with outputs.jsonl AFTER the marker was stamped (simulating transfer corruption or a
# staging directory reassembled after validation) -- must refuse.
echo '["tampered9999999","tampered.ltar"]' >> "${MARKER_DIR}/outputs.jsonl"
if ! guard_check_verified_marker "$MARKER_DIR" >/dev/null 2>&1; then
  common_test_pass "guard_check_verified_marker refuses when outputs.jsonl changed after the marker was stamped"
else
  common_test_fail "guard_check_verified_marker refuses when outputs.jsonl changed after the marker was stamped"
fi

# A marker file present but corrupted/empty must also refuse, not pass by default.
MARKER_DIR2="${WORKDIR}/marker-staging-corrupt"
mkdir -p "$MARKER_DIR2"
cp "$MAP_ROOT_ONLY" "${MARKER_DIR2}/outputs.jsonl"
: > "${MARKER_DIR2}/outputs.jsonl.guard-verified"
if ! guard_check_verified_marker "$MARKER_DIR2" >/dev/null 2>&1; then
  common_test_pass "guard_check_verified_marker refuses an empty/corrupted marker file"
else
  common_test_fail "guard_check_verified_marker refuses an empty/corrupted marker file"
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
