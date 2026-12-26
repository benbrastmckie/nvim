#!/usr/bin/env bash
# test-uncommittable-path-lib.sh - Fixture-driven regression suite for
# lib/uncommittable-path-lib.sh, the repo-declared "touched, in this repository, and still never
# to be staged" predicate scripts/git-commit-phase.sh's Uncommittable-Path Classification
# consumes.
#
# Structural model: test-derived-artifact-probe-lib.sh's library-direct testing style (source the
# real library in a scratch subshell, exercise its exported functions against throwaway fixture
# consumer directories holding a fabricated .claude-extensions.json), combined with the same
# pass()/fail()/info() counter helpers.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error
# (library or jq not found).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
# REPO_ROOT resolution: same dual-depth support as test-derived-artifact-probe-lib.sh
# (source-store vs. deployed invocation sites sit at different depths below the repo root) --
# resolve via the git worktree root first and only fall back to the fixed-depth guess when not
# inside a work tree.
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

LIB="$(common_test_resolve_subject "uncommittable-path-lib.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/uncommittable-path-lib.sh" \
  "$SCRIPT_DIR/../lib/uncommittable-path-lib.sh")" || exit 2
common_test_declare_subject "$LIB"

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq not found on PATH" >&2
  exit 2
fi

PASSED=0
FAILED=0

WORKDIR="$(mktemp -d)"
cleanup() { [[ -n "${WORKDIR:-}" && -d "$WORKDIR" ]] && rm -rf "$WORKDIR"; }
trap cleanup EXIT

common_test_info "Using library: $LIB"

# write_fixture <dir> <extensions_json_fragment_or_absent>
# $2 omitted entirely (empty string) -> no .claude-extensions.json file at all.
write_fixture() {
  local dir="$1" body="${2-__OMIT__}"
  mkdir -p "$dir"
  if [[ "$body" == "__OMIT__" ]]; then
    return 0
  fi
  printf '%s' "$body" > "$dir/.claude-extensions.json"
}

# =====================================================================
# Case: absent .claude-extensions.json entirely
# =====================================================================
C_ABSENT="$WORKDIR/absent"
mkdir -p "$C_ABSENT"
(
  # shellcheck disable=SC1090
  . "$LIB"
  entries="$(uncommittable_entries "$C_ABSENT")"
  rc=0; uncommittable_match "$C_ABSENT" "anything/at/all.txt" >/dev/null 2>&1 || rc=$?
  echo "RESULT entries=<<<${entries}>>> rc=${rc}"
) > "$WORKDIR/case-absent.out" 2>&1
if grep -q 'RESULT entries=<<<\[\]>>> rc=1' "$WORKDIR/case-absent.out"; then
  common_test_pass "absent file: entries=[] and uncommittable_match rc=1 (no match)"
else
  common_test_fail "absent file: expected entries=[] rc=1, got <<<$(cat "$WORKDIR/case-absent.out")>>>"
fi

# =====================================================================
# Case: file present but absent key
# =====================================================================
C_NOKEY="$WORKDIR/nokey"
write_fixture "$C_NOKEY" '{"version":"1.0.0","extensions":{}}'
(
  # shellcheck disable=SC1090
  . "$LIB"
  entries="$(uncommittable_entries "$C_NOKEY")"
  echo "RESULT entries=<<<${entries}>>>"
) > "$WORKDIR/case-nokey.out" 2>&1
if grep -q 'RESULT entries=<<<\[\]>>>' "$WORKDIR/case-nokey.out"; then
  common_test_pass "absent key: entries=[]"
else
  common_test_fail "absent key: expected entries=[], got <<<$(cat "$WORKDIR/case-nokey.out")>>>"
fi

# =====================================================================
# Case: key present but empty array
# =====================================================================
C_EMPTY="$WORKDIR/empty"
write_fixture "$C_EMPTY" '{"version":"1.0.0","extensions":{},"uncommittable_paths":[]}'
(
  # shellcheck disable=SC1090
  . "$LIB"
  entries="$(uncommittable_entries "$C_EMPTY")"
  rc=0; uncommittable_match "$C_EMPTY" "x.txt" >/dev/null 2>&1 || rc=$?
  echo "RESULT entries=<<<${entries}>>> rc=${rc}"
) > "$WORKDIR/case-empty.out" 2>&1
if grep -q 'RESULT entries=<<<\[\]>>> rc=1' "$WORKDIR/case-empty.out"; then
  common_test_pass "empty array: entries=[] rc=1"
else
  common_test_fail "empty array: expected entries=[] rc=1, got <<<$(cat "$WORKDIR/case-empty.out")>>>"
fi

# =====================================================================
# Case: malformed entry dropped (missing `reason`) while a valid sibling survives
# =====================================================================
C_MALFORMED="$WORKDIR/malformed"
write_fixture "$C_MALFORMED" '{"uncommittable_paths":[{"component":"badOne","paths":["diagnostics/bad.json"]},{"component":"goodOne","paths":["diagnostics/good.json"],"reason":"generator run-output"}]}'
(
  # shellcheck disable=SC1090
  . "$LIB"
  entries="$(uncommittable_entries "$C_MALFORMED" 2>"$WORKDIR/malformed-stderr.txt")"
  count="$(echo "$entries" | jq 'length')"
  comp="$(echo "$entries" | jq -r '.[0].component')"
  echo "RESULT count=${count} comp=${comp}"
) > "$WORKDIR/case-malformed.out" 2>&1
if grep -q 'RESULT count=1 comp=goodOne' "$WORKDIR/case-malformed.out"; then
  common_test_pass "malformed entry (missing reason) dropped: only the valid entry survives"
else
  common_test_fail "malformed entry dropped: expected count=1 comp=goodOne, got <<<$(cat "$WORKDIR/case-malformed.out")>>>"
fi
if grep -q 'WARNING.*badOne' "$WORKDIR/malformed-stderr.txt" 2>/dev/null; then
  common_test_pass "malformed entry dropped: named WARNING naming the dropped entry emitted on stderr"
else
  common_test_fail "malformed entry dropped: expected a named WARNING, got <<<$(cat "$WORKDIR/malformed-stderr.txt" 2>/dev/null)>>>"
fi

# =====================================================================
# Case: malformed `paths` (non-array, empty array, and array with a non-string/empty member)
# =====================================================================
C_BADPATHS="$WORKDIR/badpaths"
write_fixture "$C_BADPATHS" '{"uncommittable_paths":[{"component":"badPathsStr","paths":"not-an-array","reason":"r"},{"component":"badPathsEmpty","paths":[],"reason":"r"},{"component":"badPathsMember","paths":["ok/path",42],"reason":"r"},{"component":"badPathsEmptyMember","paths":[""],"reason":"r"},{"component":"goodOne","paths":["diagnostics/good.json"],"reason":"r"}]}'
(
  # shellcheck disable=SC1090
  . "$LIB"
  entries="$(uncommittable_entries "$C_BADPATHS" 2>/dev/null)"
  count="$(echo "$entries" | jq 'length')"
  comp="$(echo "$entries" | jq -r '.[0].component')"
  echo "RESULT count=${count} comp=${comp}"
) > "$WORKDIR/case-badpaths.out" 2>&1
if grep -q 'RESULT count=1 comp=goodOne' "$WORKDIR/case-badpaths.out"; then
  common_test_pass "malformed paths (non-array, empty, non-string member, empty-string member) all dropped"
else
  common_test_fail "malformed paths: expected count=1 comp=goodOne, got <<<$(cat "$WORKDIR/case-badpaths.out")>>>"
fi

# =====================================================================
# Case: exact-match hit
# =====================================================================
C_EXACT="$WORKDIR/exact"
write_fixture "$C_EXACT" '{"uncommittable_paths":[{"component":"diag-gate","paths":["diagnostics/result.json"],"reason":"generator-owned run output"}]}'
(
  # shellcheck disable=SC1090
  . "$LIB"
  rc=0; out="$(uncommittable_match "$C_EXACT" "diagnostics/result.json")" || rc=$?
  echo "RESULT rc=${rc} out=<<<${out}>>>"
) > "$WORKDIR/case-exact.out" 2>&1
if grep -q 'RESULT rc=0' "$WORKDIR/case-exact.out" \
  && grep -qF "diag-gate	generator-owned run output" "$WORKDIR/case-exact.out"; then
  common_test_pass "exact-match hit: rc=0, component and reason both printed tab-joined"
else
  common_test_fail "exact-match hit: expected rc=0 and 'diag-gate<TAB>generator-owned run output', got <<<$(cat "$WORKDIR/case-exact.out")>>>"
fi

# =====================================================================
# Case: directory-prefix hit (declared without trailing slash; path is a deeper descendant)
# =====================================================================
C_PREFIX="$WORKDIR/prefix"
write_fixture "$C_PREFIX" '{"uncommittable_paths":[{"component":"diag-gate","paths":["diagnostics"],"reason":"generator-owned run output"}]}'
(
  # shellcheck disable=SC1090
  . "$LIB"
  rc=0; out="$(uncommittable_match "$C_PREFIX" "diagnostics/nested/history.jsonl")" || rc=$?
  echo "RESULT rc=${rc} out=<<<${out}>>>"
) > "$WORKDIR/case-prefix.out" 2>&1
if grep -q 'RESULT rc=0' "$WORKDIR/case-prefix.out" \
  && grep -qF "diag-gate	generator-owned run output" "$WORKDIR/case-prefix.out"; then
  common_test_pass "directory-prefix hit: a deeper descendant of a declared bare-directory entry matches"
else
  common_test_fail "directory-prefix hit: expected rc=0 and a match, got <<<$(cat "$WORKDIR/case-prefix.out")>>>"
fi

# =====================================================================
# Case: declared WITH a trailing slash still matches identically (normalization)
# =====================================================================
C_PREFIXSLASH="$WORKDIR/prefixslash"
write_fixture "$C_PREFIXSLASH" '{"uncommittable_paths":[{"component":"diag-gate","paths":["diagnostics/"],"reason":"r"}]}'
(
  # shellcheck disable=SC1090
  . "$LIB"
  rc=0; uncommittable_match "$C_PREFIXSLASH" "diagnostics/history.jsonl" >/dev/null 2>&1 || rc=$?
  echo "RESULT rc=${rc}"
) > "$WORKDIR/case-prefixslash.out" 2>&1
if grep -q 'RESULT rc=0' "$WORKDIR/case-prefixslash.out"; then
  common_test_pass "trailing-slash normalization: declared 'diagnostics/' still matches 'diagnostics/history.jsonl'"
else
  common_test_fail "trailing-slash normalization: expected rc=0, got <<<$(cat "$WORKDIR/case-prefixslash.out")>>>"
fi

# =====================================================================
# Case: a sibling path under a same-named prefix must NOT match (no accidental substring/glob
# widening -- "diagnostics-archive/x.txt" must never match a declared "diagnostics" entry).
# =====================================================================
C_SIBLING="$WORKDIR/sibling"
write_fixture "$C_SIBLING" '{"uncommittable_paths":[{"component":"diag-gate","paths":["diagnostics"],"reason":"r"}]}'
(
  # shellcheck disable=SC1090
  . "$LIB"
  rc=0; uncommittable_match "$C_SIBLING" "diagnostics-archive/x.txt" >/dev/null 2>&1 || rc=$?
  echo "RESULT rc=${rc}"
) > "$WORKDIR/case-sibling.out" 2>&1
if grep -q 'RESULT rc=1' "$WORKDIR/case-sibling.out"; then
  common_test_pass "sibling path under a same-named prefix does NOT match"
else
  common_test_fail "sibling path under a same-named prefix: expected rc=1 (no match), got <<<$(cat "$WORKDIR/case-sibling.out")>>>"
fi

# =====================================================================
# Case: no hit for an unrelated path (well-formed declaration, genuinely different path)
# =====================================================================
C_NOHIT="$WORKDIR/nohit"
write_fixture "$C_NOHIT" '{"uncommittable_paths":[{"component":"diag-gate","paths":["diagnostics"],"reason":"r"}]}'
(
  # shellcheck disable=SC1090
  . "$LIB"
  rc=0; out="$(uncommittable_match "$C_NOHIT" "src/a.txt")" || rc=$?
  echo "RESULT rc=${rc} out=<<<${out}>>>"
) > "$WORKDIR/case-nohit.out" 2>&1
if grep -q 'RESULT rc=1 out=<<<>>>' "$WORKDIR/case-nohit.out"; then
  common_test_pass "no hit: rc=1 and nothing printed for an unrelated path"
else
  common_test_fail "no hit: expected rc=1 and empty output, got <<<$(cat "$WORKDIR/case-nohit.out")>>>"
fi

# =====================================================================
# Case: a path declared under BOTH this key and derived_artifact_probes.derived_output_dirs
# still returns a hit from uncommittable_match -- this library answers its own key only and is
# indifferent to the other key's presence; the precedence-over-widening rule is a
# git-commit-phase.sh consumer-site rule, not something this library enforces or needs to know
# about.
# =====================================================================
C_BOTH="$WORKDIR/both"
write_fixture "$C_BOTH" '{"derived_artifact_probes":[{"component":"probe-inventory","check_command":"true","derived_output_dirs":["diagnostics/"]}],"uncommittable_paths":[{"component":"diag-gate","paths":["diagnostics"],"reason":"r"}]}'
(
  # shellcheck disable=SC1090
  . "$LIB"
  rc=0; uncommittable_match "$C_BOTH" "diagnostics/result.json" >/dev/null 2>&1 || rc=$?
  echo "RESULT rc=${rc}"
) > "$WORKDIR/case-both.out" 2>&1
if grep -q 'RESULT rc=0' "$WORKDIR/case-both.out"; then
  common_test_pass "path declared under both keys: uncommittable_match still reports a hit"
else
  common_test_fail "path declared under both keys: expected rc=0, got <<<$(cat "$WORKDIR/case-both.out")>>>"
fi

echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
