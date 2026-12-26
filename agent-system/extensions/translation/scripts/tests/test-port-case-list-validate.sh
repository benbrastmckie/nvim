#!/usr/bin/env bash
# test-port-case-list-validate.sh -- regression suite for port-case-list-validate.sh against
# context/contracts/port-equivalence-case-list.md.
#
# Follows the core shell-test convention (see
# agent-system/extensions/typescript/scripts/tests/test-typescript-verify.sh and
# agent-system/extensions/core/scripts/tests/test-census-count.sh): pass()/fail()/info()
# helpers, PASSED/FAILED integer counters, SCRIPT_DIR via
# $(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd), source-store-then-deployed subject resolution,
# mktemp -d workdir with a trap EXIT cleanup, exit 0 on all-pass and exit 1 on any-fail.
#
# Negative controls (Case N1, Case N2 below) plus the conforming-list / altered-subtotal pair
# the plan's own verification step names: Case N1 asserts a dropped reason outside the
# eight-kind enum is rejected; Case N2 asserts a carried row missing "module" is rejected. Both
# discriminate: reverting either check in port-case-list-validate.sh (removing the enum
# membership test, or removing the carried-row completeness test) makes its own negative-control
# case pass vacuously -- that is the mutation this suite is designed to catch.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TOOL_SRC="$SCRIPT_DIR/../port-case-list-validate.sh"
if [ ! -f "$TOOL_SRC" ]; then
  REPO_ROOT="$(cd "$SCRIPT_DIR" 2>/dev/null && git rev-parse --show-toplevel 2>/dev/null)"
  TOOL_SRC="${REPO_ROOT:+$REPO_ROOT/.claude/scripts/port-case-list-validate.sh}"
fi

if [ ! -f "$TOOL_SRC" ]; then
  echo "ERROR: expected port-case-list-validate.sh at $SCRIPT_DIR/../port-case-list-validate.sh (source store) or a deployed .claude/scripts/port-case-list-validate.sh fallback" >&2
  exit 1
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required by port-case-list-validate.sh and is not on PATH" >&2
  exit 1
fi

PASSED=0
FAILED=0

pass() { echo "[PASS] $1"; PASSED=$((PASSED + 1)); }
fail() { echo "[FAIL] $1"; FAILED=$((FAILED + 1)); }
info() { echo "[INFO] $1"; }

WORKDIR="$(mktemp -d)"
cleanup() { [ -n "${WORKDIR:-}" ] && [ -d "$WORKDIR" ] && rm -rf "$WORKDIR"; }
trap cleanup EXIT

LAST_OUTPUT=""
LAST_RC=0

run_tool() {
  LAST_OUTPUT="$(bash "$TOOL_SRC" "$1" 2>&1)"
  LAST_RC=$?
}

# =====================================================================
# Case 1: a conforming case list passes, exit 0, summary line present
# =====================================================================
CONFORMING="$WORKDIR/conforming.json"
cat > "$CONFORMING" <<'EOF'
{
  "suites": [
    {
      "suite": "test-foo.sh",
      "case_count": 3,
      "carried_count": 2,
      "dropped_count": 1,
      "carried": [
        {"case": "case-a", "test": "testFooA", "module": "src/foo.ts"},
        {"case": "case-b", "test": "testFooB", "module": "src/foo.ts"}
      ],
      "dropped": [
        {"case": "case-c", "reason": "argument-grammar"}
      ]
    },
    {
      "suite": "test-bar.sh",
      "case_count": 2,
      "carried_count": 1,
      "dropped_count": 1,
      "carried": [
        {"case": "case-x", "test": "testBarX", "module": "src/bar.ts"}
      ],
      "dropped": [
        {"case": "case-y", "reason": "dependency-removed"}
      ]
    }
  ]
}
EOF
run_tool "$CONFORMING"
if [ "$LAST_RC" -eq 0 ] \
  && [[ "$LAST_OUTPUT" == *"summary: suites=2 carried=3 dropped=2 -- all checks passed"* ]]; then
  pass "Case 1: a conforming case list passes with the expected summary"
else
  fail "Case 1: a conforming case list passes with the expected summary -- rc=$LAST_RC output=$LAST_OUTPUT"
fi

# =====================================================================
# Case 2 (mutation of Case 1): the same list with one subtotal altered fails, naming the suite
# =====================================================================
ALTERED="$WORKDIR/altered-subtotal.json"
sed 's/"case_count": 3,/"case_count": 5,/' "$CONFORMING" > "$ALTERED"
run_tool "$ALTERED"
if [ "$LAST_RC" -eq 1 ] \
  && [[ "$LAST_OUTPUT" == *"FAIL: suite 'test-foo.sh'"* ]] \
  && [[ "$LAST_OUTPUT" == *"does not sum to case_count (5)"* ]]; then
  pass "Case 2: altering one suite's subtotal fails and names that exact suite"
else
  fail "Case 2: altering one suite's subtotal fails and names that exact suite -- rc=$LAST_RC output=$LAST_OUTPUT"
fi

# =====================================================================
# Case N1 (negative control): a dropped reason outside the eight-kind enum is rejected
# =====================================================================
BAD_REASON="$WORKDIR/bad-reason.json"
cat > "$BAD_REASON" <<'EOF'
{
  "suites": [
    {
      "suite": "test-baz.sh",
      "case_count": 1,
      "carried_count": 0,
      "dropped_count": 1,
      "carried": [],
      "dropped": [
        {"case": "case-z", "reason": "not-a-real-reason"}
      ]
    }
  ]
}
EOF
run_tool "$BAD_REASON"
if [ "$LAST_RC" -eq 1 ] \
  && [[ "$LAST_OUTPUT" == *"FAIL: suite 'test-baz.sh'"* ]] \
  && [[ "$LAST_OUTPUT" == *"'not-a-real-reason' is not one of the eight-kind enum"* ]]; then
  pass "Case N1 (negative control): a dropped reason outside the enum is rejected"
else
  fail "Case N1 (negative control): a dropped reason outside the enum is rejected -- rc=$LAST_RC output=$LAST_OUTPUT"
fi

# =====================================================================
# Case N2 (negative control): a carried row missing "module" is rejected
# =====================================================================
MISSING_MODULE="$WORKDIR/missing-module.json"
cat > "$MISSING_MODULE" <<'EOF'
{
  "suites": [
    {
      "suite": "test-qux.sh",
      "case_count": 1,
      "carried_count": 1,
      "dropped_count": 0,
      "carried": [
        {"case": "case-q", "test": "testQuxQ"}
      ],
      "dropped": []
    }
  ]
}
EOF
run_tool "$MISSING_MODULE"
if [ "$LAST_RC" -eq 1 ] \
  && [[ "$LAST_OUTPUT" == *"FAIL: suite 'test-qux.sh'"* ]] \
  && [[ "$LAST_OUTPUT" == *"missing test or module: case-q"* ]]; then
  pass "Case N2 (negative control): a carried row missing module is rejected"
else
  fail "Case N2 (negative control): a carried row missing module is rejected -- rc=$LAST_RC output=$LAST_OUTPUT"
fi

# =====================================================================
# Case 3: validator-input errors exit 2, distinct from content-level findings (exit 1)
# =====================================================================
run_tool "$WORKDIR/does-not-exist.json"
if [ "$LAST_RC" -eq 2 ] && [[ "$LAST_OUTPUT" == *"ERROR: no such file"* ]]; then
  pass "Case 3a: a missing case-list path exits 2 (validator-input error)"
else
  fail "Case 3a: a missing case-list path exits 2 -- rc=$LAST_RC output=$LAST_OUTPUT"
fi

MALFORMED="$WORKDIR/malformed.json"
echo '{not valid json' > "$MALFORMED"
run_tool "$MALFORMED"
if [ "$LAST_RC" -eq 2 ] && [[ "$LAST_OUTPUT" == *"is not valid JSON"* ]]; then
  pass "Case 3b: malformed JSON exits 2 (validator-input error)"
else
  fail "Case 3b: malformed JSON exits 2 -- rc=$LAST_RC output=$LAST_OUTPUT"
fi

NO_SUITES="$WORKDIR/no-suites.json"
echo '{"something_else": true}' > "$NO_SUITES"
run_tool "$NO_SUITES"
if [ "$LAST_RC" -eq 2 ] && [[ "$LAST_OUTPUT" == *"has no top-level \"suites\" array"* ]]; then
  pass "Case 3c: a JSON file with no top-level suites array exits 2"
else
  fail "Case 3c: a JSON file with no top-level suites array exits 2 -- rc=$LAST_RC output=$LAST_OUTPUT"
fi

echo ""
info "Passed: $PASSED, Failed: $FAILED"
if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
