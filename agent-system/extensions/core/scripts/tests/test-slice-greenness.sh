#!/usr/bin/env bash
# test-slice-greenness.sh - Fixture-driven regression suite for slice-greenness.sh, the
# repo-agnostic per-slice greenness facility. Phase 2 covers the CLI/refusal/skip surface: every
# usage refusal, the document-validation refusals, the `--only` undeclared-id refusal, and the
# no-declared-closing_gate skipped report (both the absent-key and the malformed-value shapes).
# Later phases extend this file with memoization, teardown, cache-key, timeout, and
# classification cases.
#
# Follows the deployed-shape sandbox convention established by test-slice-series.sh / test-
# milestone-review-handoff.sh / test-review-stack-prepare.sh (deploy-root-guard.sh's default
# structural check requires the script's own directory to end in /.claude or /.opencode). Roots
# are resolved via common_test_repo_root / common_test_ext_root rather than a fixed-depth parent
# walk, so this suite runs correctly from both the source store and the deployed tree.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"

REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"
EXT_ROOT="$(common_test_ext_root "$REPO_ROOT")" || EXT_ROOT="$REPO_ROOT/agent-system/extensions"
SG="$(common_test_resolve_subject "slice-greenness.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/slice-greenness.sh" \
  "$EXT_ROOT/core/scripts/slice-greenness.sh")" || exit 2
GUARD="$(common_test_resolve_subject "deploy-root-guard.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/deploy-root-guard.sh" \
  "$EXT_ROOT/core/scripts/deploy-root-guard.sh")" || exit 2
LIBDIR="$(dirname "$GUARD")/lib"
common_test_declare_subject "$SG"
common_test_declare_subject "$GUARD"

PASSED=0
FAILED=0

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required and is not on PATH" >&2
  exit 1
fi

common_test_workdir_init

# install_scripts <repo> -- the deployed-shape copies the script under test needs.
install_scripts() {
  local d="$1"
  mkdir -p "$d/.claude/scripts/lib"
  cp -r "$LIBDIR/." "$d/.claude/scripts/lib/"
  cp "$GUARD" "$d/.claude/scripts/deploy-root-guard.sh"
  cp "$SG" "$d/.claude/scripts/slice-greenness.sh"
  chmod +x "$d"/.claude/scripts/*.sh
}

# make_repo -- a minimal git sandbox with the deployed-shape scripts installed and no
# .claude-extensions.json (the undeclared-verification_scope default).
make_repo() {
  local d
  d="$(mktemp -d -p "$WORKDIR")"
  git init -q -b main "$d"
  git -C "$d" config user.email "test@example.com"
  git -C "$d" config user.name "Test Suite"
  install_scripts "$d"
  echo base >"$d/README.md"
  git -C "$d" add README.md >/dev/null 2>&1
  git -C "$d" commit -q -m base >/dev/null 2>&1
  printf '%s' "$d"
}

# write_closing_gate <repo> <value_json> -- writes <repo>/.claude-extensions.json with
# verification_scope.closing_gate set to the given raw JSON value (a quoted string for a
# well-formed declaration, a bare number for the malformed case).
write_closing_gate() {
  local d="$1" value_json="$2"
  printf '{"verification_scope": {"closing_gate": %s}}\n' "$value_json" >"$d/.claude-extensions.json"
}

# minimal_doc -- the smallest document slice-greenness.sh's own hard requirement (a `slices`
# array) needs. Phase 2 does not exercise base_commit/depends_on/paths at all.
minimal_doc() {
  cat <<'EOF'
{"series_id": "s1", "slices": [{"id": "sliceA"}, {"id": "sliceB"}]}
EOF
}

run_sg() {
  local repo="$1"
  shift
  LAST_OUT="$(cd "$repo" && bash .claude/scripts/slice-greenness.sh "$@" 2>&1)"
  LAST_CODE=$?
}

run_sg_stdin() {
  local repo="$1" doc="$2"
  shift 2
  LAST_OUT="$(cd "$repo" && printf '%s' "$doc" | bash .claude/scripts/slice-greenness.sh "$@" - 2>&1)"
  LAST_CODE=$?
}

assert_refusal() {
  local label="$1" expected_code="$2" expected_reason="$3"
  if [ "$LAST_CODE" -eq "$expected_code" ] && printf '%s' "$LAST_OUT" | grep -q "REFUSED: slice-greenness.sh: ${expected_reason}:"; then
    common_test_pass "$label"
  else
    common_test_fail "$label" "expected exit ${expected_code} with reason ${expected_reason}, got exit ${LAST_CODE}: ${LAST_OUT}"
  fi
}

# =====================================================================
# Static assertion FIRST: no push/checkout/switch/merge/rebase/replay/gh/glab invocation,
# mirroring test-slice-series.sh's own static check over its subject's non-comment lines.
# =====================================================================
forbidden_hits="$(grep -nE '\bgit[[:space:]]+(push|checkout|switch|rebase)\b|\bgit[[:space:]]+merge([[:space:]]|$)|git-replay|\bgh[[:space:]]+(pr|api)\b|\bglab[[:space:]]+mr\b' "$SG" | grep -v '^[0-9]*:#' | grep -v "NEVER CALLS" || true)"
if [ -z "$forbidden_hits" ]; then
  common_test_pass "static check: slice-greenness.sh contains no push/checkout/switch/merge/rebase/replay/gh/glab invocation"
else
  common_test_fail "static check: forbidden git/forge invocation found" "$forbidden_hits"
fi

REPO="$(make_repo)"

# --- Usage refusals ---------------------------------------------------------------------------
run_sg "$REPO"
assert_refusal "no subcommand given -> usage_error (2)" 2 "usage_error"

run_sg "$REPO" bogus
assert_refusal "unknown subcommand -> usage_error (2)" 2 "usage_error"

run_sg "$REPO" check
if [ "$LAST_CODE" -eq 2 ]; then
  common_test_pass "check with no document argument exits 2 (usage_error)"
else
  common_test_fail "check with no document argument exits 2 (usage_error)" "got exit ${LAST_CODE}: ${LAST_OUT}"
fi

run_sg "$REPO" check --bogus-flag -
if [ "$LAST_CODE" -eq 2 ]; then
  common_test_pass "check with an unrecognized flag exits 2 (usage_error)"
else
  common_test_fail "check with an unrecognized flag exits 2 (usage_error)" "got exit ${LAST_CODE}: ${LAST_OUT}"
fi

# --- Document refusals ------------------------------------------------------------------------
run_sg "$REPO" check /no/such/document.json
assert_refusal "unreadable document path -> document_unreadable (11)" 11 "document_unreadable"

run_sg_stdin "$REPO" "not json at all" check
assert_refusal "document not a JSON object -> document_invalid (10)" 10 "document_invalid"

run_sg_stdin "$REPO" '{"series_id": "s1"}' check
assert_refusal "document with no 'slices' array -> document_invalid (10)" 10 "document_invalid"

run_sg_stdin "$REPO" '{"slices": "not-an-array"}' check
assert_refusal "document with non-array 'slices' -> document_invalid (10)" 10 "document_invalid"

# --- --only refusal ----------------------------------------------------------------------------
run_sg_stdin "$REPO" "$(minimal_doc)" check --only not-a-real-id
assert_refusal "--only naming an undeclared id -> only_id_unknown (12)" 12 "only_id_unknown"

# --- Skipped-no-command report: absent verification_scope (this fixture's default) -------------
run_sg_stdin "$REPO" "$(minimal_doc)" check
if [ "$LAST_CODE" -ne 0 ] && printf '%s' "$LAST_OUT" | grep -q 'SLICE-GREENNESS: skipped -- no verification_scope.closing_gate declared'; then
  common_test_pass "no verification_scope declared -> explicit skipped report, exit != 0"
else
  common_test_fail "no verification_scope declared: expected a skipped report with a nonzero exit, got exit ${LAST_CODE}: ${LAST_OUT}"
fi
if [ "$LAST_CODE" -eq 20 ]; then
  common_test_pass "no verification_scope declared -> reserved skip exit code 20"
else
  common_test_fail "no verification_scope declared -> reserved skip exit code 20" "got exit ${LAST_CODE}"
fi
if printf '%s' "$LAST_OUT" | grep -qi 'NOT A GREEN RESULT'; then
  common_test_pass "skipped report states explicitly that it is NOT a green result"
else
  common_test_fail "skipped report missing explicit non-green statement" "$LAST_OUT"
fi

# --- Skipped-no-command report: a --only id that IS declared still hits the skip path ----------
run_sg_stdin "$REPO" "$(minimal_doc)" check --only sliceA
if [ "$LAST_CODE" -eq 20 ]; then
  common_test_pass "--only naming a DECLARED id still reaches the skip path when no closing_gate is declared"
else
  common_test_fail "--only with a declared id: expected skip exit 20" "got exit ${LAST_CODE}: ${LAST_OUT}"
fi

# --- Skipped-no-command report: a malformed declaration (non-string closing_gate) --------------
write_closing_gate "$REPO" "123"
run_sg_stdin "$REPO" "$(minimal_doc)" check
if [ "$LAST_CODE" -eq 20 ] && printf '%s' "$LAST_OUT" | grep -q 'SLICE-GREENNESS: skipped'; then
  common_test_pass "malformed (non-string) closing_gate declaration degrades to the same skipped path"
else
  common_test_fail "malformed closing_gate declaration: expected skip exit 20" "got exit ${LAST_CODE}: ${LAST_OUT}"
fi
rm -f "$REPO/.claude-extensions.json"

# --- --refresh flag is accepted without error (behavior lands in a later phase) -----------------
run_sg_stdin "$REPO" "$(minimal_doc)" check --refresh
if [ "$LAST_CODE" -eq 20 ]; then
  common_test_pass "--refresh is accepted as a flag (still reaches the skip path with no closing_gate declared)"
else
  common_test_fail "--refresh flag handling" "got exit ${LAST_CODE}: ${LAST_OUT}"
fi

echo ""
echo "Results: $PASSED passed, $FAILED failed"
[ "$FAILED" -eq 0 ]
