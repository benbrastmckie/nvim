#!/usr/bin/env bash
# test-port-layering-lint.sh -- regression suite for port-layering-lint.sh against
# context/project/translation/standards/module-map-schema.md's import-direction invariant.
#
# Follows the core shell-test convention (SCRIPT_DIR, source-store-then-deployed resolution,
# mktemp -d + trap EXIT, pass/fail counters, exit 0 all-pass / exit 1 any-fail) -- see
# agent-system/extensions/typescript/scripts/tests/test-typescript-verify.sh.
#
# The schema's own invariant text states exactly three decidable cases for an edge M -> T:
#   1. rank(T) < rank(M) (lower layer)  -- ALLOW
#   2. rank(T) == rank(M) (same layer)  -- ALLOW
#   3. rank(T) > rank(M) (higher layer) -- REJECT, naming M, T, and both ranks
# Case 1-3 below are the three negative controls the plan names: each asserts ONE of these three
# cases holds exactly as stated, so a lint collapsed to "always allow" would fail Case 3, and a
# lint collapsed to "always reject" would fail Case 1 and Case 2. Case 4 is the secondary
# import_layers consistency check, reported separately from the per-edge rejection.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TOOL_SRC="$SCRIPT_DIR/../port-layering-lint.sh"
if [ ! -f "$TOOL_SRC" ]; then
  REPO_ROOT="$(cd "$SCRIPT_DIR" 2>/dev/null && git rev-parse --show-toplevel 2>/dev/null)"
  TOOL_SRC="${REPO_ROOT:+$REPO_ROOT/.claude/scripts/port-layering-lint.sh}"
fi

if [ ! -f "$TOOL_SRC" ]; then
  echo "ERROR: expected port-layering-lint.sh at $SCRIPT_DIR/../port-layering-lint.sh (source store) or a deployed .claude/scripts/port-layering-lint.sh fallback" >&2
  exit 1
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required by port-layering-lint.sh and is not on PATH" >&2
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
# Case 1 (negative control): a lower-layer import is ALLOWED unconditionally
# =====================================================================
LOWER="$WORKDIR/lower.json"
cat > "$LOWER" <<'EOF'
{
  "layers": ["pure", "io", "domain"],
  "modules": {
    "a": {"layer": "pure", "imports": [], "import_layers": []},
    "b": {"layer": "domain", "imports": ["a"], "import_layers": ["pure"]}
  }
}
EOF
run_tool "$LOWER"
if [ "$LAST_RC" -eq 0 ] && [[ "$LAST_OUTPUT" == *"upward_violations=0"* ]]; then
  pass "Case 1 (negative control): a lower-layer import is allowed"
else
  fail "Case 1 (negative control): a lower-layer import is allowed -- rc=$LAST_RC output=$LAST_OUTPUT"
fi

# =====================================================================
# Case 2 (negative control): a same-layer import (declared in imports) is ALLOWED
# =====================================================================
SAME="$WORKDIR/same.json"
cat > "$SAME" <<'EOF'
{
  "layers": ["pure", "io", "domain"],
  "modules": {
    "a": {"layer": "io", "imports": [], "import_layers": []},
    "b": {"layer": "io", "imports": ["a"], "import_layers": ["io"]}
  }
}
EOF
run_tool "$SAME"
if [ "$LAST_RC" -eq 0 ] && [[ "$LAST_OUTPUT" == *"upward_violations=0"* ]]; then
  pass "Case 2 (negative control): a declared same-layer import is allowed"
else
  fail "Case 2 (negative control): a declared same-layer import is allowed -- rc=$LAST_RC output=$LAST_OUTPUT"
fi

# =====================================================================
# Case 3 (negative control + the plan's named mutation): a single upward import is REJECTED,
# naming M, T, and both ranks
# =====================================================================
UPWARD="$WORKDIR/upward.json"
cat > "$UPWARD" <<'EOF'
{
  "layers": ["pure", "io", "domain", "cycle", "drivers"],
  "modules": {
    "pure_mod": {"layer": "pure", "imports": ["driver_mod"], "import_layers": ["drivers"]},
    "driver_mod": {"layer": "drivers", "imports": [], "import_layers": []}
  }
}
EOF
run_tool "$UPWARD"
if [ "$LAST_RC" -eq 1 ] \
  && [[ "$LAST_OUTPUT" == *"upward import -- module 'pure_mod' (layer 'pure', rank 0) imports 'driver_mod' (layer 'drivers', rank 4)"* ]] \
  && [[ "$LAST_OUTPUT" == *"upward_violations=1"* ]]; then
  pass "Case 3 (negative control): a single upward import is rejected, naming that exact edge"
else
  fail "Case 3 (negative control): a single upward import is rejected, naming that exact edge -- rc=$LAST_RC output=$LAST_OUTPUT"
fi

# =====================================================================
# Case 4: import_layers mismatch is reported separately from the per-edge rejection
# =====================================================================
MISMATCH="$WORKDIR/mismatch.json"
cat > "$MISMATCH" <<'EOF'
{
  "layers": ["pure", "io", "domain"],
  "modules": {
    "a": {"layer": "pure", "imports": [], "import_layers": []},
    "b": {"layer": "io", "imports": ["a"], "import_layers": ["domain"]}
  }
}
EOF
run_tool "$MISMATCH"
if [ "$LAST_RC" -eq 1 ] \
  && [[ "$LAST_OUTPUT" == *"import_layers mismatch -- module 'b' declares [domain] but actual imports reach [pure]"* ]] \
  && [[ "$LAST_OUTPUT" == *"upward_violations=0"* ]] \
  && [[ "$LAST_OUTPUT" == *"import_layers_mismatches=1"* ]]; then
  pass "Case 4: an import_layers mismatch is reported separately from the per-edge check"
else
  fail "Case 4: an import_layers mismatch is reported separately -- rc=$LAST_RC output=$LAST_OUTPUT"
fi

# =====================================================================
# Case 5: a fully conforming multi-module map passes cleanly
# =====================================================================
CLEAN="$WORKDIR/clean.json"
cat > "$CLEAN" <<'EOF'
{
  "layers": ["pure", "io", "domain", "cycle", "drivers"],
  "modules": {
    "a": {"layer": "pure", "imports": [], "import_layers": []},
    "b": {"layer": "io", "imports": ["a"], "import_layers": ["pure"]},
    "c": {"layer": "domain", "imports": ["a", "b"], "import_layers": ["pure", "io"]},
    "d": {"layer": "domain", "imports": ["c"], "import_layers": ["domain"]}
  }
}
EOF
run_tool "$CLEAN"
if [ "$LAST_RC" -eq 0 ] && [[ "$LAST_OUTPUT" == *"modules=4 edges=4 upward_violations=0 import_layers_mismatches=0 -- all checks passed"* ]]; then
  pass "Case 5: a fully conforming multi-module map passes cleanly"
else
  fail "Case 5: a fully conforming multi-module map passes cleanly -- rc=$LAST_RC output=$LAST_OUTPUT"
fi

# =====================================================================
# Case 6: validator-input errors exit 2
# =====================================================================
run_tool "$WORKDIR/does-not-exist.json"
if [ "$LAST_RC" -eq 2 ] && [[ "$LAST_OUTPUT" == *"ERROR: no such file"* ]]; then
  pass "Case 6: a missing map path exits 2 (validator-input error)"
else
  fail "Case 6: a missing map path exits 2 -- rc=$LAST_RC output=$LAST_OUTPUT"
fi

echo ""
info "Passed: $PASSED, Failed: $FAILED"
if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
