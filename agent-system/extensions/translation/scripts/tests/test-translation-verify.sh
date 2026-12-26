#!/usr/bin/env bash
# test-translation-verify.sh -- regression suite for translation-verify.sh: the explicit
# delegation to the base typescript-verify.sh hook (both resolution forms), the two
# port-* lint sub-checks it runs afterward, and the nothing-configured skip path.
#
# Follows the core shell-test convention: pass()/fail()/info() helpers, PASSED/FAILED integer
# counters, SCRIPT_DIR via $(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd), source-store-then-
# deployed subject resolution, mktemp -d workdir with a trap EXIT cleanup, exit 0 on all-pass
# and exit 1 on any-fail.
#
# HERMETIC: the base hook delegate is always a local stub written into the fixture by this
# suite (never the real typescript-verify.sh, and never a real npm/pnpm/yarn/bun) -- every case
# controls exactly what the delegate does by writing its own stub body.
#
# Mutation check (Case 4): if the delegation invocation in translation-verify.sh were deleted
# (the exact mutation this case performs against a scratch copy), the stub's own distinctive
# marker line would never appear in the tool's output. Case 4 asserts the marker is ABSENT from
# the mutated copy's output under a fixture where Case 1 asserts it IS present from the
# unmodified tool -- this is the suite's own direct evidence that the delegation assertion
# discriminates a hook that stopped delegating, rather than passing vacuously.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TOOL_SRC="$SCRIPT_DIR/../translation-verify.sh"
if [ ! -f "$TOOL_SRC" ]; then
  # Deployed-tree fallback: .claude/ flattens every extension's scripts/ (and scripts/tests/)
  # into one directory, so the sibling relationship between this test and the tool it covers is
  # preserved there too -- this fallback is reached only if the primary, source-store-relative
  # resolution above did not find the file on disk.
  REPO_ROOT="$(cd "$SCRIPT_DIR" 2>/dev/null && git rev-parse --show-toplevel 2>/dev/null)"
  TOOL_SRC="${REPO_ROOT:+$REPO_ROOT/.claude/scripts/translation-verify.sh}"
fi

if [ ! -f "$TOOL_SRC" ]; then
  echo "ERROR: expected translation-verify.sh at $SCRIPT_DIR/../translation-verify.sh (source store) or a deployed .claude/scripts/translation-verify.sh fallback" >&2
  exit 1
fi

VALIDATOR_SRC="$SCRIPT_DIR/../port-case-list-validate.sh"
LINT_SRC="$SCRIPT_DIR/../port-layering-lint.sh"
if [ ! -f "$VALIDATOR_SRC" ] || [ ! -f "$LINT_SRC" ]; then
  echo "ERROR: expected port-case-list-validate.sh and port-layering-lint.sh alongside translation-verify.sh at $SCRIPT_DIR/.." >&2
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

STUB_MARKER="STUB-TYPESCRIPT-VERIFY-RAN"

write_stub_delegate() {
  # write_stub_delegate <path> [exit_code] -- writes a stub typescript-verify.sh that tolerates
  # the 5 positional args, prints the distinctive marker, and exits with the given code
  # (default 0).
  local path="$1"
  local rc="${2:-0}"
  cat > "$path" <<STUBEOF
#!/usr/bin/env bash
echo "${STUB_MARKER}"
exit ${rc}
STUBEOF
  chmod +x "$path"
}

# A case-list.json conforming to context/contracts/port-equivalence-case-list.md's shape.
VALID_CASE_LIST='{"suites":[{"suite":"test-example.sh","case_count":2,"carried_count":1,"dropped_count":1,"carried":[{"case":"case1","test":"test1","module":"mod1"}],"dropped":[{"case":"case2","reason":"exit-codes"}]}]}'
# Same list with one subtotal altered (case_count 2 -> 3): fails the arithmetic self-check.
INVALID_CASE_LIST='{"suites":[{"suite":"test-example.sh","case_count":3,"carried_count":1,"dropped_count":1,"carried":[{"case":"case1","test":"test1","module":"mod1"}],"dropped":[{"case":"case2","reason":"exit-codes"}]}]}'

# A module-map.json conforming to standards/module-map-schema.md's shape: "a" (pure) imports
# nothing, "b" (io) imports "a" (lower layer) -- conforming.
VALID_MODULE_MAP='{"layers":["pure","io"],"modules":{"a":{"layer":"pure","imports":[],"import_layers":[]},"b":{"layer":"io","imports":["a"],"import_layers":["pure"]}}}'
# "a" (pure, rank 0) imports "b" (io, rank 1): an upward import -- rejected.
INVALID_MODULE_MAP='{"layers":["pure","io"],"modules":{"a":{"layer":"pure","imports":["b"],"import_layers":["io"]},"b":{"layer":"io","imports":[],"import_layers":[]}}}'

LAST_OUTPUT=""
LAST_RC=0

run_tool() {
  # run_tool <dir> -- runs the hook with cwd set to <dir>, capturing combined stdout+stderr.
  local dir="$1"
  LAST_OUTPUT="$(cd "$dir" && bash "$TOOL_SRC" 1 typescript:port "$dir" sess_test preflight 2>&1)"
  LAST_RC=$?
}

# =====================================================================
# Case 1: deployed-flat delegate resolution -- typescript-verify.sh sibling present next to
# translation-verify.sh; nothing configured for either lint -- both report explicit SKIP.
# =====================================================================
CASE1="$WORKDIR/case1"
mkdir -p "$CASE1/tool"
cp "$TOOL_SRC" "$CASE1/tool/translation-verify.sh"
cp "$VALIDATOR_SRC" "$CASE1/tool/port-case-list-validate.sh"
cp "$LINT_SRC" "$CASE1/tool/port-layering-lint.sh"
write_stub_delegate "$CASE1/tool/typescript-verify.sh"
mkdir -p "$CASE1/cwd"
TOOL_SRC_SAVE="$TOOL_SRC"
TOOL_SRC="$CASE1/tool/translation-verify.sh"
run_tool "$CASE1/cwd"
TOOL_SRC="$TOOL_SRC_SAVE"
if [ "$LAST_RC" -eq 0 ] \
  && [[ "$LAST_OUTPUT" == *"$STUB_MARKER"* ]] \
  && [[ "$LAST_OUTPUT" == *"delegating to base hook: $CASE1/tool/typescript-verify.sh"* ]] \
  && [[ "$LAST_OUTPUT" == *"SKIP: no case-list.json found"* ]] \
  && [[ "$LAST_OUTPUT" == *"SKIP: no module-map.json found"* ]] \
  && [[ "$LAST_OUTPUT" == *"summary: ran_pass=1 ran_fail=0 skipped_no_command=2"* ]]; then
  pass "Case 1: deployed-flat delegate resolution runs the stub; nothing-configured lints both SKIP"
else
  fail "Case 1: deployed-flat delegate resolution -- rc=$LAST_RC output=$LAST_OUTPUT"
fi

# =====================================================================
# Case 2: source-store delegate resolution -- no flat sibling; typescript-verify.sh reachable
# only via ../../typescript/scripts/typescript-verify.sh relative to translation/scripts/.
# =====================================================================
CASE2="$WORKDIR/case2"
mkdir -p "$CASE2/extensions/translation/scripts" "$CASE2/extensions/typescript/scripts"
cp "$TOOL_SRC_SAVE" "$CASE2/extensions/translation/scripts/translation-verify.sh"
cp "$VALIDATOR_SRC" "$CASE2/extensions/translation/scripts/port-case-list-validate.sh"
cp "$LINT_SRC" "$CASE2/extensions/translation/scripts/port-layering-lint.sh"
write_stub_delegate "$CASE2/extensions/typescript/scripts/typescript-verify.sh"
mkdir -p "$CASE2/cwd"
TOOL_SRC="$CASE2/extensions/translation/scripts/translation-verify.sh"
run_tool "$CASE2/cwd"
TOOL_SRC="$TOOL_SRC_SAVE"
EXPECTED_PATH="$CASE2/extensions/translation/scripts/../../typescript/scripts/typescript-verify.sh"
if [ "$LAST_RC" -eq 0 ] \
  && [[ "$LAST_OUTPUT" == *"$STUB_MARKER"* ]] \
  && [[ "$LAST_OUTPUT" == *"delegating to base hook: $EXPECTED_PATH"* ]]; then
  pass "Case 2: source-store delegate resolution (../../typescript/scripts/) runs the stub"
else
  fail "Case 2: source-store delegate resolution -- rc=$LAST_RC output=$LAST_OUTPUT"
fi

# =====================================================================
# Case 3: neither resolution form resolves -- loud named ERROR, exit 1, never a silent skip.
# =====================================================================
CASE3="$WORKDIR/case3"
mkdir -p "$CASE3/tool"
cp "$TOOL_SRC_SAVE" "$CASE3/tool/translation-verify.sh"
cp "$VALIDATOR_SRC" "$CASE3/tool/port-case-list-validate.sh"
cp "$LINT_SRC" "$CASE3/tool/port-layering-lint.sh"
mkdir -p "$CASE3/cwd"
TOOL_SRC="$CASE3/tool/translation-verify.sh"
run_tool "$CASE3/cwd"
TOOL_SRC="$TOOL_SRC_SAVE"
if [ "$LAST_RC" -eq 1 ] \
  && [[ "$LAST_OUTPUT" == *"ERROR: cannot resolve the base extension's typescript-verify.sh"* ]]; then
  pass "Case 3: neither delegate resolution form present -- loud named ERROR, exit 1"
else
  fail "Case 3: neither delegate resolution form present -- rc=$LAST_RC output=$LAST_OUTPUT"
fi

# =====================================================================
# Case 4 (mutation check): delegation invocation removed from a scratch copy -- the stub's
# distinctive marker must then be ABSENT, proving Case 1's presence assertion discriminates.
# =====================================================================
CASE4="$WORKDIR/case4"
mkdir -p "$CASE4/tool"
cp "$TOOL_SRC_SAVE" "$CASE4/tool/translation-verify.sh"
cp "$VALIDATOR_SRC" "$CASE4/tool/port-case-list-validate.sh"
cp "$LINT_SRC" "$CASE4/tool/port-layering-lint.sh"
write_stub_delegate "$CASE4/tool/typescript-verify.sh"
# Strip the block from "echo "$PROG delegating" through the delegation if/else/fi -- replace
# the entire delegation section with a no-op so the stub is never invoked.
python3 - "$CASE4/tool/translation-verify.sh" <<'PYEOF'
import sys
path = sys.argv[1]
with open(path) as f:
    text = f.read()
start = text.index('echo "$PROG delegating')
end = text.index('# ── Port equivalence case-list check')
assert start != -1 and end != -1 and end > start
text = text[:start] + text[end:]
with open(path, 'w') as f:
    f.write(text)
PYEOF
mkdir -p "$CASE4/cwd"
TOOL_SRC="$CASE4/tool/translation-verify.sh"
run_tool "$CASE4/cwd"
TOOL_SRC="$TOOL_SRC_SAVE"
if [[ "$LAST_OUTPUT" != *"$STUB_MARKER"* ]]; then
  pass "Case 4 (mutation): removing the delegation invocation makes the stub marker disappear"
else
  fail "Case 4 (mutation): expected the stub marker to be absent after removing delegation -- output=$LAST_OUTPUT"
fi

# =====================================================================
# Case 5: both lints configured and conforming -- each sub-check reported separately, all
# three (delegation, case-list, layering) ran_pass.
# =====================================================================
CASE5="$WORKDIR/case5"
mkdir -p "$CASE5/tool"
cp "$TOOL_SRC_SAVE" "$CASE5/tool/translation-verify.sh"
cp "$VALIDATOR_SRC" "$CASE5/tool/port-case-list-validate.sh"
cp "$LINT_SRC" "$CASE5/tool/port-layering-lint.sh"
write_stub_delegate "$CASE5/tool/typescript-verify.sh"
mkdir -p "$CASE5/cwd"
echo "$VALID_CASE_LIST" > "$CASE5/cwd/case-list.json"
echo "$VALID_MODULE_MAP" > "$CASE5/cwd/module-map.json"
TOOL_SRC="$CASE5/tool/translation-verify.sh"
run_tool "$CASE5/cwd"
TOOL_SRC="$TOOL_SRC_SAVE"
if [ "$LAST_RC" -eq 0 ] \
  && [[ "$LAST_OUTPUT" == *"delegation finding: ran_pass"* ]] \
  && [[ "$LAST_OUTPUT" == *"case-list finding: ran_pass"* ]] \
  && [[ "$LAST_OUTPUT" == *"layering finding: ran_pass"* ]] \
  && [[ "$LAST_OUTPUT" == *"summary: ran_pass=3 ran_fail=0 skipped_no_command=0"* ]]; then
  pass "Case 5: both lints configured and conforming -- three separately-reported ran_pass sub-checks"
else
  fail "Case 5: both lints configured and conforming -- rc=$LAST_RC output=$LAST_OUTPUT"
fi

# =====================================================================
# Case 6: case-list.json present but with one subtotal altered, module-map.json absent --
# case-list sub-check is ran_fail, layering sub-check is a separate SKIP, not conflated.
# =====================================================================
CASE6="$WORKDIR/case6"
mkdir -p "$CASE6/tool"
cp "$TOOL_SRC_SAVE" "$CASE6/tool/translation-verify.sh"
cp "$VALIDATOR_SRC" "$CASE6/tool/port-case-list-validate.sh"
cp "$LINT_SRC" "$CASE6/tool/port-layering-lint.sh"
write_stub_delegate "$CASE6/tool/typescript-verify.sh"
mkdir -p "$CASE6/cwd"
echo "$INVALID_CASE_LIST" > "$CASE6/cwd/case-list.json"
TOOL_SRC="$CASE6/tool/translation-verify.sh"
run_tool "$CASE6/cwd"
TOOL_SRC="$TOOL_SRC_SAVE"
if [ "$LAST_RC" -eq 0 ] \
  && [[ "$LAST_OUTPUT" == *"case-list finding: ran_fail"* ]] \
  && [[ "$LAST_OUTPUT" == *"SKIP: no module-map.json found"* ]] \
  && [[ "$LAST_OUTPUT" == *"summary: ran_pass=1 ran_fail=1 skipped_no_command=1"* ]]; then
  pass "Case 6: an altered-subtotal case-list.json is ran_fail, reported separately from the skipped layering check"
else
  fail "Case 6: altered-subtotal case-list.json -- rc=$LAST_RC output=$LAST_OUTPUT"
fi

# =====================================================================
# Case 7: module-map.json present with one upward import, case-list.json absent -- layering
# sub-check is ran_fail, case-list sub-check is a separate SKIP, not conflated.
# =====================================================================
CASE7="$WORKDIR/case7"
mkdir -p "$CASE7/tool"
cp "$TOOL_SRC_SAVE" "$CASE7/tool/translation-verify.sh"
cp "$VALIDATOR_SRC" "$CASE7/tool/port-case-list-validate.sh"
cp "$LINT_SRC" "$CASE7/tool/port-layering-lint.sh"
write_stub_delegate "$CASE7/tool/typescript-verify.sh"
mkdir -p "$CASE7/cwd"
echo "$INVALID_MODULE_MAP" > "$CASE7/cwd/module-map.json"
TOOL_SRC="$CASE7/tool/translation-verify.sh"
run_tool "$CASE7/cwd"
TOOL_SRC="$TOOL_SRC_SAVE"
if [ "$LAST_RC" -eq 0 ] \
  && [[ "$LAST_OUTPUT" == *"layering finding: ran_fail"* ]] \
  && [[ "$LAST_OUTPUT" == *"SKIP: no case-list.json found"* ]] \
  && [[ "$LAST_OUTPUT" == *"summary: ran_pass=1 ran_fail=1 skipped_no_command=1"* ]]; then
  pass "Case 7: an upward-import module-map.json is ran_fail, reported separately from the skipped case-list check"
else
  fail "Case 7: upward-import module-map.json -- rc=$LAST_RC output=$LAST_OUTPUT"
fi

# =====================================================================
# Case 8: the delegate itself reports a failure (non-zero exit) -- this hook still exits 0
# (non-blocking lifecycle-hook contract) and reports the delegation sub-check as ran_fail.
# =====================================================================
CASE8="$WORKDIR/case8"
mkdir -p "$CASE8/tool"
cp "$TOOL_SRC_SAVE" "$CASE8/tool/translation-verify.sh"
cp "$VALIDATOR_SRC" "$CASE8/tool/port-case-list-validate.sh"
cp "$LINT_SRC" "$CASE8/tool/port-layering-lint.sh"
write_stub_delegate "$CASE8/tool/typescript-verify.sh" 1
mkdir -p "$CASE8/cwd"
TOOL_SRC="$CASE8/tool/translation-verify.sh"
run_tool "$CASE8/cwd"
TOOL_SRC="$TOOL_SRC_SAVE"
if [ "$LAST_RC" -eq 0 ] \
  && [[ "$LAST_OUTPUT" == *"delegation finding: ran_fail"* ]] \
  && [[ "$LAST_OUTPUT" == *"summary: ran_pass=0 ran_fail=1 skipped_no_command=2"* ]]; then
  pass "Case 8: a failing delegate is reported ran_fail, but the hook itself still exits 0 (non-blocking)"
else
  fail "Case 8: a failing delegate -- rc=$LAST_RC output=$LAST_OUTPUT"
fi

echo ""
info "Passed: $PASSED, Failed: $FAILED"
if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
