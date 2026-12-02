#!/usr/bin/env bash
# test-generate-context-line-counts.sh - First dedicated fixture-driven regression suite for
# generate-context-line-counts.sh (--check/--write/--write --only), which previously had no
# coverage of its own (its only indirect exercise was test-gate-cache-equivalence.sh, a
# deploy-level cache-behavior suite that does not pin this script's own --check/--write/--only
# semantics).
#
# Structural model: test-manifest-scripts-sync.sh's fixture-driven style (pass()/fail() counters
# via common.sh, common_test_workdir_init's mktemp -d + trap EXIT cleanup, a synthetic EXT_DIR
# holding only fixture extensions, REPO_ROOT/EXT_DIR always passed explicitly). Resolved
# SOURCE-STORE-first (never deploy-tree-first) for the same reason that suite documents: this
# suite validates --only narrowing logic as it is developed in the source store, and preferring
# a deployed copy would silently validate stale deployed code.
#
# Exit codes: 0 -- all assertions PASS; 1 -- at least one assertion FAILED; 2 -- environment
# error (the script under test was not found, or jq is missing).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

SUBJECT="$(common_test_resolve_subject "generate-context-line-counts.sh" "source-store" \
  "$REPO_ROOT/.claude/scripts/generate-context-line-counts.sh" \
  "$SCRIPT_DIR/../generate-context-line-counts.sh")" || exit 2
common_test_declare_subject "$SUBJECT"

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required to build fixture JSON and is not on PATH" >&2
  exit 2
fi

PASSED=0
FAILED=0

common_test_workdir_init

FIXTURE_EXT_DIR="$WORKDIR/extensions"
mkdir -p "$FIXTURE_EXT_DIR/extA/context" "$FIXTURE_EXT_DIR/extB/context"

# ── Fixture layout ──────────────────────────────────────────────────────────────────────────────
# extA: three entries --
#   fileA1.md  -- wrong line_count (the narrowed-write target)
#   fileA2.md  -- wrong line_count (same-extension sibling that must survive narrowing untouched)
#   fileA3.md  -- line_count key entirely ABSENT (the insert-after-"path"-line case)
# extB: one entry --
#   fileB1.md  -- wrong line_count (different-extension sibling that must survive narrowing
#                 untouched, and whose file must stay byte- and mtime-identical)
printf 'one\ntwo\nthree\n' > "$FIXTURE_EXT_DIR/extA/context/fileA1.md"   # 3 lines
printf 'one\ntwo\n' > "$FIXTURE_EXT_DIR/extA/context/fileA2.md"          # 2 lines
printf 'one\ntwo\nthree\nfour\n' > "$FIXTURE_EXT_DIR/extA/context/fileA3.md"  # 4 lines
printf 'one\ntwo\nthree\nfour\nfive\n' > "$FIXTURE_EXT_DIR/extB/context/fileB1.md"  # 5 lines

write_extA_index() {
  cat > "$FIXTURE_EXT_DIR/extA/index-entries.json" <<'EOF'
{
  "entries": [
    {
      "path": "fileA1.md",
      "line_count": 999,
      "domain": "project"
    },
    {
      "path": "fileA2.md",
      "line_count": 999,
      "domain": "project"
    },
    {
      "path": "fileA3.md",
      "domain": "project"
    }
  ]
}
EOF
}
write_extB_index() {
  cat > "$FIXTURE_EXT_DIR/extB/index-entries.json" <<'EOF'
{
  "entries": [
    {
      "path": "fileB1.md",
      "line_count": 999,
      "domain": "project"
    }
  ]
}
EOF
}
write_extA_index
write_extB_index

run_gclc() {
  # Usage: run_gclc <args...>
  GCLC_OUTPUT="$(REPO_ROOT="$FIXTURE_EXT_DIR" EXT_DIR="$FIXTURE_EXT_DIR" bash "$SUBJECT" "$@" 2>&1)"
  GCLC_EXIT=$?
}

ONLY_A1="extA/context/fileA1.md"
ONLY_A3="extA/context/fileA3.md"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 1: narrowed --write corrects ONLY the named entry, leaving a same-extension sibling (A2)
# and a different-extension sibling (B1) both untouched (byte-identical).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
write_extA_index
write_extB_index
BEFORE_B="$(cat "$FIXTURE_EXT_DIR/extB/index-entries.json")"
run_gclc --write --only "$ONLY_A1"
if [[ "$GCLC_EXIT" -eq 0 ]]; then
  common_test_pass "narrowed --write (fileA1 only) exits 0"
else
  common_test_fail "narrowed --write (fileA1 only) exited $GCLC_EXIT (output: $GCLC_OUTPUT)"
fi
A_AFTER="$(cat "$FIXTURE_EXT_DIR/extA/index-entries.json")"
if jq -e '.entries[0].line_count == 3' <<< "$A_AFTER" > /dev/null 2>&1; then
  common_test_pass "narrowed --write corrected fileA1.md's line_count to 3"
else
  common_test_fail "narrowed --write did not correct fileA1.md (content: $A_AFTER)"
fi
if jq -e '.entries[1].line_count == 999' <<< "$A_AFTER" > /dev/null 2>&1; then
  common_test_pass "narrowed --write left same-extension sibling fileA2.md untouched (still 999)"
else
  common_test_fail "narrowed --write incorrectly touched same-extension sibling fileA2.md (content: $A_AFTER)"
fi
B_AFTER="$(cat "$FIXTURE_EXT_DIR/extB/index-entries.json")"
if [[ "$B_AFTER" == "$BEFORE_B" ]]; then
  common_test_pass "narrowed --write left different-extension sibling extB/index-entries.json byte-identical"
else
  common_test_fail "narrowed --write modified different-extension sibling extB/index-entries.json:
--- before ---
$BEFORE_B
--- after ---
$B_AFTER"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 2: absent-line_count-key insertion fires correctly under narrowing (fileA3.md).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
write_extA_index
write_extB_index
run_gclc --write --only "$ONLY_A3"
A_AFTER="$(cat "$FIXTURE_EXT_DIR/extA/index-entries.json")"
if jq -e '.entries[2].line_count == 4' <<< "$A_AFTER" > /dev/null 2>&1; then
  common_test_pass "narrowed --write inserts line_count: 4 for fileA3.md (absent-key case)"
else
  common_test_fail "narrowed --write did not insert line_count for fileA3.md (content: $A_AFTER)"
fi
if jq -e '.entries[0].line_count == 999 and .entries[1].line_count == 999' <<< "$A_AFTER" > /dev/null 2>&1; then
  common_test_pass "narrowed --write (fileA3 only) left fileA1.md and fileA2.md untouched"
else
  common_test_fail "narrowed --write (fileA3 only) touched an unnamed sibling (content: $A_AFTER)"
fi
if jq -e . <<< "$A_AFTER" > /dev/null 2>&1; then
  common_test_pass "narrowed --write (absent-key insertion) leaves valid JSON"
else
  common_test_fail "narrowed --write (absent-key insertion) produced invalid JSON: $A_AFTER"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 3: non-rewrite assertion -- an extension with NO narrowed-set member is never rewritten:
# byte-identical AND mtime-identical.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
write_extA_index
write_extB_index
B_BEFORE_CONTENT="$(cat "$FIXTURE_EXT_DIR/extB/index-entries.json")"
B_BEFORE_MTIME="$(stat -c '%Y' "$FIXTURE_EXT_DIR/extB/index-entries.json")"
sleep 1
run_gclc --write --only "$ONLY_A1,$ONLY_A3"
B_AFTER_CONTENT="$(cat "$FIXTURE_EXT_DIR/extB/index-entries.json")"
B_AFTER_MTIME="$(stat -c '%Y' "$FIXTURE_EXT_DIR/extB/index-entries.json")"
if [[ "$B_BEFORE_CONTENT" == "$B_AFTER_CONTENT" ]]; then
  common_test_pass "non-rewrite assertion: extB/index-entries.json byte-identical after a narrowed --write naming only extA paths"
else
  common_test_fail "non-rewrite assertion: extB/index-entries.json content changed despite no narrowed-set member"
fi
if [[ "$B_BEFORE_MTIME" == "$B_AFTER_MTIME" ]]; then
  common_test_pass "non-rewrite assertion: extB/index-entries.json mtime-identical after a narrowed --write naming only extA paths"
else
  common_test_fail "non-rewrite assertion: extB/index-entries.json mtime changed (before=$B_BEFORE_MTIME after=$B_AFTER_MTIME) despite no narrowed-set member"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 4: unnarrowed --write still corrects the whole corpus.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
write_extA_index
write_extB_index
run_gclc --write
if [[ "$GCLC_EXIT" -eq 0 ]]; then
  common_test_pass "unnarrowed --write exits 0"
else
  common_test_fail "unnarrowed --write exited $GCLC_EXIT (output: $GCLC_OUTPUT)"
fi
if grep -qE '^Changed: [0-9]+' <<< "$GCLC_OUTPUT"; then
  common_test_pass "unnarrowed --write emits the 'Changed: N' summary line deploy-headless.sh greps"
else
  common_test_fail "unnarrowed --write did not emit the 'Changed: N' summary line (output: $GCLC_OUTPUT)"
fi
if grep -qE ', [1-9][0-9]* changed$' <<< "$GCLC_OUTPUT"; then
  common_test_pass "unnarrowed --write emits a per-extension ', N changed' line deploy-headless.sh greps"
else
  common_test_fail "unnarrowed --write did not emit a per-extension ', N changed' line (output: $GCLC_OUTPUT)"
fi
A_AFTER="$(cat "$FIXTURE_EXT_DIR/extA/index-entries.json")"
B_AFTER="$(cat "$FIXTURE_EXT_DIR/extB/index-entries.json")"
if jq -e '.entries[0].line_count == 3 and .entries[1].line_count == 2 and .entries[2].line_count == 4' <<< "$A_AFTER" > /dev/null 2>&1 \
  && jq -e '.entries[0].line_count == 5' <<< "$B_AFTER" > /dev/null 2>&1; then
  common_test_pass "unnarrowed --write corrects every entry in every extension"
else
  common_test_fail "unnarrowed --write left an entry uncorrected (extA: $A_AFTER; extB: $B_AFTER)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 5: --check stays whole-corpus and unnarrowed; --check --only is refused.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
write_extA_index
write_extB_index
run_gclc --check
if [[ "$GCLC_EXIT" -ne 0 ]]; then
  common_test_pass "--check exits nonzero on a fixture with uncorrected entries"
else
  common_test_fail "--check exited 0 despite uncorrected entries (output: $GCLC_OUTPUT)"
fi
if grep -q "extA: 'fileA1.md' mismatch" <<< "$GCLC_OUTPUT" && grep -q "extB: 'fileB1.md' mismatch" <<< "$GCLC_OUTPUT"; then
  common_test_pass "--check reports the whole corpus across both extensions"
else
  common_test_fail "--check did not report both extensions' mismatches (output: $GCLC_OUTPUT)"
fi
run_gclc --check --only "$ONLY_A1"
if [[ "$GCLC_EXIT" -eq 2 ]]; then
  common_test_pass "--check --only is refused with exit 2"
else
  common_test_fail "--check --only exited $GCLC_EXIT, expected 2 (output: $GCLC_OUTPUT)"
fi
# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 6: malformed --only is refused with exit 2 and NO write, on all five conditions.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
write_extA_index
write_extB_index
A_BEFORE="$(cat "$FIXTURE_EXT_DIR/extA/index-entries.json")"

run_gclc --write --only ""
if [[ "$GCLC_EXIT" -eq 2 ]]; then
  common_test_pass "--write --only '' (empty value) refused with exit 2"
else
  common_test_fail "--write --only '' exited $GCLC_EXIT, expected 2 (output: $GCLC_OUTPUT)"
fi

run_gclc --write --only
if [[ "$GCLC_EXIT" -eq 2 ]]; then
  common_test_pass "--write --only (missing value) refused with exit 2"
else
  common_test_fail "--write --only (no value) exited $GCLC_EXIT, expected 2 (output: $GCLC_OUTPUT)"
fi

run_gclc --write --only "$ONLY_A1,,$ONLY_A3"
if [[ "$GCLC_EXIT" -eq 2 ]]; then
  common_test_pass "--write --only with an embedded empty token refused with exit 2"
else
  common_test_fail "--write --only with an embedded empty token exited $GCLC_EXIT, expected 2 (output: $GCLC_OUTPUT)"
fi

run_gclc --write --only "extA/context/does-not-exist.md"
if [[ "$GCLC_EXIT" -eq 2 ]]; then
  common_test_pass "--write --only with an unresolvable path refused with exit 2"
else
  common_test_fail "--write --only with an unresolvable path exited $GCLC_EXIT, expected 2 (output: $GCLC_OUTPUT)"
fi

run_gclc --only "$ONLY_A1"
if [[ "$GCLC_EXIT" -eq 2 ]]; then
  common_test_pass "--only without --write refused with exit 2"
else
  common_test_fail "--only without --write exited $GCLC_EXIT, expected 2 (output: $GCLC_OUTPUT)"
fi

A_AFTER="$(cat "$FIXTURE_EXT_DIR/extA/index-entries.json")"
if [[ "$A_BEFORE" == "$A_AFTER" ]]; then
  common_test_pass "no malformed --only condition performed a write (extA/index-entries.json unchanged across all five)"
else
  common_test_fail "a malformed --only condition performed a write despite being refused:
--- before ---
$A_BEFORE
--- after ---
$A_AFTER"
fi

echo ""
echo "====================================="
echo "Results: $PASSED passed, $FAILED failed"
echo "====================================="

if [[ "$FAILED" -gt 0 ]]; then
  exit 1
fi
exit 0
