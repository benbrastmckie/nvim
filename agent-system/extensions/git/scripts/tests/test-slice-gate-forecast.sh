#!/usr/bin/env bash
# test-slice-gate-forecast.sh - Fixture-driven regression suite for slice-gate-forecast.sh, the
# per-slice predicted gate-status forecast. Covers the usage/document-validation refusal
# surface, the undeclared-repository no-op path, the declared-with-predicted-red path, the
# GREEN (covered-by-the-same-slice) path, and the fail-open negatives (absent key, empty array,
# malformed entry, no jq).
#
# Follows the deployed-shape sandbox convention established by test-slice-series.sh /
# test-slice-greenness.sh (deploy-root-guard.sh's default structural check requires the
# script's own directory to end in /.claude or /.opencode). Roots are resolved via
# common_test_repo_root / common_test_ext_root rather than a fixed-depth parent walk, so this
# suite runs correctly from both the source store and the deployed tree.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# Bootstrap note: this suite lives under a DIFFERENT extension (git) than the shared
# lib/common.sh it needs (core). Post-deploy, every extension's scripts/tests/ and scripts/lib/
# are flattened into one shared .claude/scripts/ tree; pre-deploy, in a source-store-only
# checkout, it falls back to core's own copy directly.
if [ -f "$SCRIPT_DIR/../lib/common.sh" ]; then
  COMMON_SH="$SCRIPT_DIR/../lib/common.sh"
elif [ -f "$SCRIPT_DIR/../../../core/scripts/lib/common.sh" ]; then
  COMMON_SH="$SCRIPT_DIR/../../../core/scripts/lib/common.sh"
else
  echo "ERROR: test-slice-gate-forecast.sh cannot locate lib/common.sh at any candidate path" >&2
  exit 2
fi
# shellcheck source=/dev/null
source "$COMMON_SH"

REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"
EXT_ROOT="$(common_test_ext_root "$REPO_ROOT")" || EXT_ROOT="$REPO_ROOT/agent-system/extensions"
SGF="$(common_test_resolve_subject "slice-gate-forecast.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/slice-gate-forecast.sh" \
  "$EXT_ROOT/git/scripts/slice-gate-forecast.sh")" || exit 2
GUARD="$(common_test_resolve_subject "deploy-root-guard.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/deploy-root-guard.sh" \
  "$EXT_ROOT/core/scripts/deploy-root-guard.sh")" || exit 2
# LIBDIR is tied to whichever TREE SGF itself resolved from (deployed vs. source-store), never
# independently re-resolved -- the same "same tree as the subject" precedent
# test-slice-greenness.sh documents, but SGF is brand new and has no scripts/lib/ sibling of its
# own even in the source store (the core libraries it sources are cross-extension by design, see
# scripts/slice-gate-forecast.sh's own header), so deriving LIBDIR from dirname("$SGF") directly
# would never find one. Resolving it instead from core's OWN lib/ in the SAME tree SGF resolved
# from keeps the fixture internally consistent: a source-store SGF (this script predates any
# redeploy cycle that would carry it, and the Phase 1 library it depends on, into the deployed
# tree) gets the freshly-edited source-store core libraries, never a stale deployed copy.
case "$SGF" in
  "$REPO_ROOT"/.claude/*) LIBDIR="$(dirname "$GUARD")/lib" ;;
  *) LIBDIR="$EXT_ROOT/core/scripts/lib" ;;
esac
common_test_declare_subject "$SGF"
common_test_declare_subject "$GUARD"

PASSED=0
FAILED=0

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required and is not on PATH" >&2
  exit 1
fi

common_test_workdir_init

# install_scripts <repo> -- the deployed-shape copies the script under test needs: its own
# sourced libraries (common.sh, verification-scope-lib.sh, coupled-surface-lib.sh, all already
# present in LIBDIR), deploy-root-guard.sh, and the subject itself.
install_scripts() {
  local d="$1"
  mkdir -p "$d/.claude/scripts/lib"
  cp -r "$LIBDIR/." "$d/.claude/scripts/lib/"
  cp "$GUARD" "$d/.claude/scripts/deploy-root-guard.sh"
  cp "$SGF" "$d/.claude/scripts/slice-gate-forecast.sh"
  chmod +x "$d"/.claude/scripts/*.sh
}

# make_repo -- a sandbox with a "target" branch at the base commit and HEAD (the work ref)
# carrying one further commit that adds src/a.lean. Branch names are neither "main" nor
# "master" is not required here (unlike test-slice-series.sh's own convention) since this
# script takes target/work_ref as explicit arguments rather than discovering them.
make_repo() {
  local d
  if [ -z "${WORKDIR:-}" ] || [ ! -d "${WORKDIR:-}" ]; then
    echo "FATAL: make_repo: WORKDIR unset or not a directory -- refusing to run git" >&2
    exit 1
  fi
  d="$(mktemp -d -p "$WORKDIR")"
  case "$d" in
    /*) : ;;
    *) echo "FATAL: make_repo: scratch dir '$d' is not absolute -- refusing to run git" >&2; exit 1 ;;
  esac
  if [ ! -d "$d" ] || [ -e "$d/.git" ]; then
    echo "FATAL: make_repo: scratch dir '$d' missing or already a repository -- refusing to run git" >&2
    exit 1
  fi
  git init -q -b main "$d"
  git -C "$d" config user.email "test@example.com"
  git -C "$d" config user.name "Test Suite"
  install_scripts "$d"
  echo base >"$d/README.md"
  git -C "$d" add README.md >/dev/null 2>&1
  git -C "$d" commit -q -m base >/dev/null 2>&1
  git -C "$d" branch target >/dev/null 2>&1
  mkdir -p "$d/src"
  echo a >"$d/src/a.lean"
  git -C "$d" add src/a.lean >/dev/null 2>&1
  git -C "$d" commit -q -m addlean >/dev/null 2>&1
  printf '%s' "$d"
}

# write_declarations <repo> <cgs_json> <project_gates_json> -- writes <repo>/.claude-extensions.json
# with the given coupled_generated_surfaces array and verification_scope.project_gates array
# (each a raw JSON array literal). Omit either argument (pass "null") to leave that key absent.
write_declarations() {
  local d="$1" cgs="$2" gates="$3"
  if [ "$cgs" = "null" ] && [ "$gates" = "null" ]; then
    rm -f "$d/.claude-extensions.json"
    return 0
  fi
  local obj="{"
  local have_prev=0
  if [ "$cgs" != "null" ]; then
    obj="${obj}\"coupled_generated_surfaces\": ${cgs}"
    have_prev=1
  fi
  if [ "$gates" != "null" ]; then
    [ "$have_prev" -eq 1 ] && obj="${obj}, "
    obj="${obj}\"verification_scope\": {\"project_gates\": ${gates}}"
  fi
  obj="${obj}}"
  printf '%s' "$obj" >"$d/.claude-extensions.json"
}

run_sgf() {
  local repo="$1"
  shift
  LAST_OUT="$(cd "$repo" && bash .claude/scripts/slice-gate-forecast.sh "$@" 2>&1)"
  LAST_CODE=$?
}

run_sgf_doc() {
  local repo="$1" doc="$2" target="$3" work_ref="$4"
  LAST_OUT="$(cd "$repo" && printf '%s' "$doc" | bash .claude/scripts/slice-gate-forecast.sh forecast "$target" "$work_ref" - 2>&1)"
  LAST_CODE=$?
}

assert_refusal() {
  local label="$1" expected_code="$2" expected_reason="$3"
  if [ "$LAST_CODE" -eq "$expected_code" ] && printf '%s' "$LAST_OUT" | grep -q "REFUSED: slice-gate-forecast.sh: ${expected_reason}:"; then
    common_test_pass "$label"
  else
    common_test_fail "$label" "expected exit ${expected_code} with reason ${expected_reason}, got exit ${LAST_CODE}: ${LAST_OUT}"
  fi
}

# =====================================================================
# Static assertion FIRST: no push/checkout/switch/merge/rebase/replay/gh/glab invocation,
# mirroring test-slice-series.sh's and test-slice-greenness.sh's own static checks over their
# subjects' non-comment lines.
# =====================================================================
forbidden_hits="$(grep -nE '\bgit[[:space:]]+(push|checkout|switch|rebase)\b|\bgit[[:space:]]+merge([[:space:]]|$)|git-replay|\bgh[[:space:]]+(pr|api)\b|\bglab[[:space:]]+mr\b' "$SGF" | grep -v '^[0-9]*:#' | grep -v "NEVER CALLS" || true)"
if [ -z "$forbidden_hits" ]; then
  common_test_pass "static check: slice-gate-forecast.sh contains no push/checkout/switch/merge/rebase/replay/gh/glab invocation"
else
  common_test_fail "static check: forbidden git/forge invocation found" "$forbidden_hits"
fi

# =====================================================================
# Usage refusals
# =====================================================================
REPO="$(make_repo)"

run_sgf "$REPO"
if [ "$LAST_CODE" -eq 2 ]; then
  common_test_pass "no subcommand refuses with exit 2"
else
  common_test_fail "no subcommand should refuse with exit 2" "got exit ${LAST_CODE}: ${LAST_OUT}"
fi

run_sgf "$REPO" bogus target HEAD -
if [ "$LAST_CODE" -eq 2 ]; then
  common_test_pass "unknown subcommand refuses with exit 2"
else
  common_test_fail "unknown subcommand should refuse with exit 2" "got exit ${LAST_CODE}: ${LAST_OUT}"
fi

run_sgf "$REPO" forecast target
if [ "$LAST_CODE" -eq 2 ]; then
  common_test_pass "missing document argument refuses with exit 2"
else
  common_test_fail "missing document argument should refuse with exit 2" "got exit ${LAST_CODE}: ${LAST_OUT}"
fi

# --- Document validation refusals (need project_gates declared, or the fail-open no-op below
# would short-circuit BEFORE the document is ever read) ---------------------------------------
write_declarations "$REPO" "null" '[{"name": "g", "command": "x", "input_corpus": ["generated/"]}]'

run_sgf "$REPO" forecast target HEAD /no/such/path.json
assert_refusal "document_unreadable: a nonexistent document path refuses (11)" 11 "document_unreadable"

run_sgf_doc "$REPO" 'not json' target HEAD
assert_refusal "document_invalid: non-JSON input refuses (10)" 10 "document_invalid"

run_sgf_doc "$REPO" '{"no_slices_key": true}' target HEAD
assert_refusal "document_invalid: a document with no 'slices' array refuses (10)" 10 "document_invalid"

write_declarations "$REPO" "null" "null"

# =====================================================================
# Undeclared-repository path: no .claude-extensions.json at all -- the reported no-op, exit 0,
# no output.
# =====================================================================
doc_one_slice='{"slices":[{"id":"a","paths":["src/*.lean"]}]}'
run_sgf_doc "$REPO" "$doc_one_slice" target HEAD
if [ "$LAST_CODE" -eq 0 ] && [ -z "$LAST_OUT" ]; then
  common_test_pass "undeclared-repository path: no-op, exit 0, no output"
else
  common_test_fail "undeclared-repository path should be a silent no-op" "exit ${LAST_CODE}: ${LAST_OUT}"
fi

# =====================================================================
# Declared-with-predicted-red path: project_gates with an input_corpus, plus a
# coupled_generated_surfaces entry whose trigger_glob matches the slice's assigned path and
# whose generated_paths member falls OUTSIDE that slice's own path set and INSIDE the declared
# gate's input_corpus.
# =====================================================================
write_declarations "$REPO" \
  '[{"trigger_glob": "src/*.lean", "generated_paths": ["generated/status.typ"], "commit_blocking": true}]' \
  '[{"name": "typst-sync", "command": "bash scripts/typst-sync-check.sh", "input_corpus": ["generated/"], "accepts_paths": false}]'

run_sgf_doc "$REPO" "$doc_one_slice" target HEAD
if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -qF "FORECAST a: RED typst-sync" \
  && printf '%s' "$LAST_OUT" | grep -qF "generated/status.typ"; then
  common_test_pass "declared-with-predicted-red path: the named gate is reported predicted RED for the matching slice"
else
  common_test_fail "declared-with-predicted-red path should report typst-sync predicted RED" "exit ${LAST_CODE}: ${LAST_OUT}"
fi

# =====================================================================
# GREEN path: same declarations, but the slice's own declared paths already cover the
# generated path too -- no false positive. Needs the generated path to actually be PART OF THE
# DIFF (not merely declared in the slice's own glob array): the forecast only ever considers a
# slice's CONCRETE assigned diff paths, so generated/status.typ must be a real committed file on
# HEAD, same as src/a.lean already is.
# =====================================================================
mkdir -p "$REPO/generated"
echo stub >"$REPO/generated/status.typ"
git -C "$REPO" add generated/status.typ >/dev/null 2>&1
git -C "$REPO" commit -q -m "add generated status.typ too" >/dev/null 2>&1
doc_covering_slice='{"slices":[{"id":"a","paths":["src/*.lean","generated/*.typ"]}]}'
run_sgf_doc "$REPO" "$doc_covering_slice" target HEAD
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -qF "FORECAST a: GREEN"; then
  common_test_pass "GREEN path: a slice covering its own generated path reports no predicted conflict"
else
  common_test_fail "GREEN path should report FORECAST a: GREEN" "exit ${LAST_CODE}: ${LAST_OUT}"
fi

# =====================================================================
# Fail-open negatives
# =====================================================================

# Absent key: project_gates declared, coupled_generated_surfaces absent -- every slice GREEN,
# never a false RED.
write_declarations "$REPO" "null" \
  '[{"name": "typst-sync", "command": "bash scripts/typst-sync-check.sh", "input_corpus": ["generated/"], "accepts_paths": false}]'
run_sgf_doc "$REPO" "$doc_one_slice" target HEAD
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -qF "FORECAST a: GREEN"; then
  common_test_pass "fail-open: absent coupled_generated_surfaces key reports GREEN, never a false RED"
else
  common_test_fail "fail-open: absent coupled_generated_surfaces key should report GREEN" "exit ${LAST_CODE}: ${LAST_OUT}"
fi

# Empty array: both keys present but empty -- the undeclared-repository no-op (project_gates
# empty means nothing to predict against).
write_declarations "$REPO" '[]' '[]'
run_sgf_doc "$REPO" "$doc_one_slice" target HEAD
if [ "$LAST_CODE" -eq 0 ] && [ -z "$LAST_OUT" ]; then
  common_test_pass "fail-open: an empty project_gates array is the same no-op as an absent one"
else
  common_test_fail "fail-open: an empty project_gates array should be a silent no-op" "exit ${LAST_CODE}: ${LAST_OUT}"
fi

# Malformed entry: a malformed coupled_generated_surfaces entry (empty trigger_glob) is dropped
# with its own named warning; a sibling valid entry still applies.
write_declarations "$REPO" \
  '[{"trigger_glob": "", "generated_paths": ["x"]}, {"trigger_glob": "src/*.lean", "generated_paths": ["generated/status.typ"]}]' \
  '[{"name": "typst-sync", "command": "bash scripts/typst-sync-check.sh", "input_corpus": ["generated/"], "accepts_paths": false}]'
run_sgf_doc "$REPO" "$doc_one_slice" target HEAD
if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -qF "dropping malformed coupled_generated_surfaces entry at index 0" \
  && printf '%s' "$LAST_OUT" | grep -qF "FORECAST a: RED typst-sync"; then
  common_test_pass "fail-open: a malformed coupled_generated_surfaces entry is dropped with its own named warning, sibling valid entry still applies"
else
  common_test_fail "fail-open: malformed-entry handling did not behave as expected" "exit ${LAST_CODE}: ${LAST_OUT}"
fi

# No jq on PATH at all: resolved end-to-end via the no-document-read-needed short-circuit
# (project_gates resolves empty without jq, so the script exits 0 before ever needing jq for
# document parsing).
write_declarations "$REPO" "null" "null"
NOJQ_DIR="$(mktemp -d -p "$WORKDIR")"
for b in bash git sed sort cat printf dirname mktemp cp mkdir chmod rm mv ln pwd; do
  p="$(command -v "$b" 2>/dev/null)"
  [ -n "$p" ] && ln -sf "$p" "$NOJQ_DIR/$b"
done
LAST_OUT="$(cd "$REPO" && env -i PATH="$NOJQ_DIR" HOME="${HOME:-/tmp}" bash .claude/scripts/slice-gate-forecast.sh forecast target HEAD /no/such/path.json 2>&1)"
LAST_CODE=$?
if [ "$LAST_CODE" -eq 0 ] && [ -z "$LAST_OUT" ]; then
  common_test_pass "fail-open: no jq on PATH at all is a silent no-op (exit 0), resolved end-to-end before the document is ever read"
else
  common_test_fail "fail-open: no jq on PATH should still be a silent no-op" "exit ${LAST_CODE}: ${LAST_OUT}"
fi
rm -rf "$NOJQ_DIR"

rm -rf "$REPO"

echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
