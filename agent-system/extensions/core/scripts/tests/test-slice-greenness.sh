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
# GUARD and LIBDIR are deliberately derived as SIBLINGS of wherever SG itself resolved to,
# rather than independently re-resolved via their own deploy-tree-first preference (the shape
# test-slice-series.sh uses for an already-deployed subject). slice-greenness.sh is brand new
# and not yet deployed, so it falls back to the source-store copy while deploy-root-guard.sh
# and lib/ already exist in BOTH trees and would independently resolve to the DEPLOYED copies
# -- a mixed-mode fixture whose installed lib/ (deploy-baseline-lib.sh in particular) would be
# STALE relative to the source-store SG under test. Deriving from dirname("$SG") keeps every
# installed file on the SAME tree as the subject itself, whichever tree that is.
SG_SCRIPTS_DIR="$(dirname "$SG")"
GUARD="${SG_SCRIPTS_DIR}/deploy-root-guard.sh"
LIBDIR="${SG_SCRIPTS_DIR}/lib"
if [ ! -f "$GUARD" ]; then
  echo "ERROR: deploy-root-guard.sh not found alongside resolved slice-greenness.sh: $GUARD" >&2
  exit 2
fi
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

# --- --refresh flag is accepted without error when no closing_gate is declared (the actual
# force-recapture behavior is exercised below, once a closing_gate IS declared) -----------------
run_sg_stdin "$REPO" "$(minimal_doc)" check --refresh
if [ "$LAST_CODE" -eq 20 ]; then
  common_test_pass "--refresh is accepted as a flag (still reaches the skip path with no closing_gate declared)"
else
  common_test_fail "--refresh flag handling" "got exit ${LAST_CODE}: ${LAST_OUT}"
fi

# =====================================================================
# Phase 3: distinct-commit enumeration, ephemeral worktree capture, durable cache.
# =====================================================================

# make_chain_repo -- a git sandbox (deployed-shape scripts installed) with three real commits:
# a base, then sliceA.txt added, then sliceB.txt added on top. Prints one TAB-separated line
# "repo<TAB>sha_base<TAB>sha_a<TAB>sha_b" -- a plain `$(...)` capture runs in a SUBSHELL, so
# per-call SHA_* globals set INSIDE this function would never reach the caller; the caller
# parses this single line with `IFS=$'\t' read -r ... <<<"$(make_chain_repo)"` instead.
make_chain_repo() {
  local d sha_base sha_a sha_b
  d="$(mktemp -d -p "$WORKDIR")"
  git init -q -b main "$d"
  git -C "$d" config user.email "test@example.com"
  git -C "$d" config user.name "Test Suite"
  install_scripts "$d"
  echo base >"$d/README.md"
  git -C "$d" add README.md >/dev/null 2>&1
  git -C "$d" commit -q -m base >/dev/null 2>&1
  sha_base="$(git -C "$d" rev-parse HEAD)"
  echo one >"$d/sliceA.txt"
  git -C "$d" add sliceA.txt >/dev/null 2>&1
  git -C "$d" commit -q -m sliceA >/dev/null 2>&1
  sha_a="$(git -C "$d" rev-parse HEAD)"
  echo two >"$d/sliceB.txt"
  git -C "$d" add sliceB.txt >/dev/null 2>&1
  git -C "$d" commit -q -m sliceB >/dev/null 2>&1
  sha_b="$(git -C "$d" rev-parse HEAD)"
  printf '%s\t%s\t%s\t%s\n' "$d" "$sha_base" "$sha_a" "$sha_b"
}

# chain_doc <sha_a> <sha_base> <sha_b> -- a two-slice document: sliceA built at <sha_a> on base
# <sha_base>; sliceB built at <sha_b> on base <sha_a> (sliceB's base IS sliceA's own commit, so
# the two slices share exactly one distinct commit: sha_a, once as sliceA's own commit and once
# as sliceB's base_commit).
chain_doc() {
  local sha_a="$1" sha_base="$2" sha_b="$3"
  jq -n --arg a "$sha_a" --arg base "$sha_base" --arg b "$sha_b" '
    {series_id: "chain1", slices: [
      {id: "sliceA", commit: $a, base_commit: $base},
      {id: "sliceB", commit: $b, base_commit: $a}
    ]}'
}

# write_counting_closing_gate <repo> <counter_file> -- a declared closing_gate that appends one
# line to <counter_file> every time it actually runs (never on a cache hit), and reports a
# per-tree FINDING naming which of sliceA.txt/sliceB.txt are present -- lets a test assert BOTH
# how many times the command actually ran (via the counter) AND that each distinct commit's own
# tree content reached the command (via the per-file findings).
write_counting_closing_gate() {
  local d="$1" counter="$2"
  local cmd="echo x >> ${counter}; [ -f sliceA.txt ] && echo 'FINDING gate1 has-sliceA'; [ -f sliceB.txt ] && echo 'FINDING gate1 has-sliceB'; exit 0"
  local value_json
  value_json="$(jq -n --arg c "$cmd" '$c')"
  write_closing_gate "$d" "$value_json"
}

IFS=$'\t' read -r REPO3 SHA_BASE SHA_A SHA_B <<<"$(make_chain_repo)"
COUNTER3="$WORKDIR/chain-counter"
: >"$COUNTER3"
write_counting_closing_gate "$REPO3" "$COUNTER3"
DOC3="$(chain_doc "$SHA_A" "$SHA_BASE" "$SHA_B")"

WT_BEFORE_3="$(cd "$REPO3" && git worktree list)"
run_sg_stdin "$REPO3" "$DOC3" check
if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -q "capture sha=${SHA_BASE} cached=no findings=0" \
  && printf '%s' "$LAST_OUT" | grep -q "capture sha=${SHA_A} cached=no findings=1" \
  && printf '%s' "$LAST_OUT" | grep -q "capture sha=${SHA_B} cached=no findings=2"; then
  common_test_pass "chain: three distinct commits (base, sliceA's own, sliceB's own) each captured once, with correct per-tree finding counts"
else
  common_test_fail "chain: first capture pass" "exit=${LAST_CODE} out: ${LAST_OUT}"
fi
if [ "$(wc -l <"$COUNTER3" | tr -d ' ')" = "3" ]; then
  common_test_pass "chain: the declared command actually ran exactly 3 times (once per distinct commit, never once per slice)"
else
  common_test_fail "chain: expected exactly 3 real captures" "counter has $(wc -l <"$COUNTER3") line(s)"
fi

WT_AFTER_3="$(cd "$REPO3" && git worktree list)"
if [ "$WT_BEFORE_3" = "$WT_AFTER_3" ]; then
  common_test_pass "chain: git worktree list is byte-identical before and after a successful run"
else
  common_test_fail "chain: worktree list changed" "before: ${WT_BEFORE_3} / after: ${WT_AFTER_3}"
fi
if (cd "$REPO3" && git worktree prune --dry-run) | grep -q .; then
  common_test_fail "chain: git worktree prune --dry-run reports something to prune after a successful run" "$(cd "$REPO3" && git worktree prune --dry-run)"
else
  common_test_pass "chain: git worktree prune --dry-run reports nothing to prune after a successful run"
fi

# Second invocation, unchanged cache and unchanged declared command: every distinct commit is a
# cache HIT -- the command must not run again (counter stays at 3).
run_sg_stdin "$REPO3" "$DOC3" check
if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -q "cached=yes" \
  && ! printf '%s' "$LAST_OUT" | grep -q "cached=no"; then
  common_test_pass "chain: a second invocation with an unchanged cache hits for every distinct commit"
else
  common_test_fail "chain: expected an all-cache-hit second pass" "$LAST_OUT"
fi
if [ "$(wc -l <"$COUNTER3" | tr -d ' ')" = "3" ]; then
  common_test_pass "chain: a cache hit never re-runs the declared command (counter still 3)"
else
  common_test_fail "chain: cache hit unexpectedly re-ran the command" "counter has $(wc -l <"$COUNTER3") line(s)"
fi

# --refresh forces a re-capture of every distinct commit (counter grows by exactly 3 more).
run_sg_stdin "$REPO3" "$DOC3" check --refresh
if printf '%s' "$LAST_OUT" | grep -q "cached=no" && ! printf '%s' "$LAST_OUT" | grep -q "cached=yes"; then
  common_test_pass "chain: --refresh forces a fresh capture for every distinct commit, bypassing the cache"
else
  common_test_fail "chain: --refresh did not force a fresh capture" "$LAST_OUT"
fi
if [ "$(wc -l <"$COUNTER3" | tr -d ' ')" = "6" ]; then
  common_test_pass "chain: --refresh grew the real-capture counter by exactly 3 (one per distinct commit)"
else
  common_test_fail "chain: --refresh counter growth mismatch" "counter has $(wc -l <"$COUNTER3") line(s), expected 6"
fi

# A cache file recording a DIFFERENT command string than the one currently declared is treated
# as a miss, not a hit -- even with no --refresh.
write_counting_closing_gate "$REPO3" "$COUNTER3"
cmd_different="echo x >> ${COUNTER3}; echo DIFFERENT; exit 0"
value_json_different="$(jq -n --arg c "$cmd_different" '$c')"
write_closing_gate "$REPO3" "$value_json_different"
run_sg_stdin "$REPO3" "$DOC3" check
if printf '%s' "$LAST_OUT" | grep -q "cached=no" && ! printf '%s' "$LAST_OUT" | grep -q "cached=yes"; then
  common_test_pass "chain: a cache entry recording a different command string is treated as a miss, not a hit"
else
  common_test_fail "chain: command-string-mismatch cache invalidation failed" "$LAST_OUT"
fi

# --only <id> scopes enumeration to just that slice's own commit and base_commit -- sliceA's
# base (SHA_BASE) and own commit (SHA_A) are captured; sliceB's own commit (SHA_B) is NOT.
IFS=$'\t' read -r REPO3B SHA_BASE SHA_A SHA_B <<<"$(make_chain_repo)"
COUNTER3B="$WORKDIR/chain-counter-only"
: >"$COUNTER3B"
write_counting_closing_gate "$REPO3B" "$COUNTER3B"
DOC3B="$(chain_doc "$SHA_A" "$SHA_BASE" "$SHA_B")"
run_sg_stdin "$REPO3B" "$DOC3B" check --only sliceA
if printf '%s' "$LAST_OUT" | grep -q "sha=${SHA_A}" && ! printf '%s' "$LAST_OUT" | grep -q "sha=${SHA_B}"; then
  common_test_pass "chain: --only sliceA scopes capture to sliceA's own commit and base, never sliceB's own commit"
else
  common_test_fail "chain: --only scoping failed" "$LAST_OUT"
fi

# An `unbuilt` slice (empty commit) is reported as such and contributes no capture of its own --
# never a silent skip.
DOC3C="$(jq -n --arg base "$SHA_BASE" '{series_id: "chain2", slices: [
  {id: "sliceUnbuilt", commit: "", base_commit: $base}
]}')"
run_sg_stdin "$REPO3B" "$DOC3C" check
if printf '%s' "$LAST_OUT" | grep -q "slice sliceUnbuilt unbuilt"; then
  common_test_pass "chain: an unbuilt slice (empty commit) is reported by name, never silently skipped"
else
  common_test_fail "chain: unbuilt-slice report missing" "$LAST_OUT"
fi

# Timeout synthesis: a deliberately slow declared command under a tiny ceiling produces the
# exact expected [SLICE-GREENNESS-TIMEOUT] line shape, and the worktree it used is still torn
# down cleanly afterward (git worktree list unchanged).
IFS=$'\t' read -r REPO3D SHA_BASE SHA_A SHA_B <<<"$(make_chain_repo)"
write_closing_gate "$REPO3D" "$(jq -n '"sleep 5; exit 0"')"
DOC3D="$(jq -n --arg a "$SHA_A" '{series_id: "chain3", slices: [{id: "sliceA", commit: $a, base_commit: ""}]}')"
WT_BEFORE_3D="$(cd "$REPO3D" && git worktree list)"
LAST_OUT="$(cd "$REPO3D" && SLICE_GREENNESS_CAPTURE_TIMEOUT_SEC=1 bash .claude/scripts/slice-greenness.sh check - <<<"$DOC3D" 2>&1)"
LAST_CODE=$?
# The synthesized finding lands in the durable cache (Phase 3's own stdout contract is just the
# summary line asserted below -- see sg_capture_commit's header) and in SG_CAPTURE_FINDINGS,
# never printed verbatim to stdout at this phase (Phase 4's classification step is what surfaces
# raw finding text to an operator). Read it from the cache file it was written to.
CACHE3D="${REPO3D}/specs/.orchestration/slices/chain3/greenness/${SHA_A}.findings"
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -q "capture sha=${SHA_A} cached=no findings=1"; then
  common_test_pass "chain: a runaway declared command under a tiny ceiling reports exactly one synthesized finding in its summary line"
else
  common_test_fail "chain: timeout summary line mismatch" "$LAST_OUT"
fi
if [ -f "$CACHE3D" ] && jq -r '(.findings // [])[]?' "$CACHE3D" | grep -qF "FINDING gate0 [SLICE-GREENNESS-TIMEOUT] capture for commit ${SHA_A} exceeded SLICE_GREENNESS_CAPTURE_TIMEOUT_SEC=1s and was terminated"; then
  common_test_pass "chain: the durable cache carries the exact expected [SLICE-GREENNESS-TIMEOUT] finding line"
else
  common_test_fail "chain: timeout synthesis mismatch in cache file" "$(cat "$CACHE3D" 2>/dev/null)"
fi
WT_AFTER_3D="$(cd "$REPO3D" && git worktree list)"
if [ "$WT_BEFORE_3D" = "$WT_AFTER_3D" ]; then
  common_test_pass "chain: the worktree used by a timed-out capture is still torn down cleanly (worktree list unchanged)"
else
  common_test_fail "chain: worktree leaked after a timed-out capture" "before: ${WT_BEFORE_3D} / after: ${WT_AFTER_3D}"
fi

echo ""
echo "Results: $PASSED passed, $FAILED failed"
[ "$FAILED" -eq 0 ]
