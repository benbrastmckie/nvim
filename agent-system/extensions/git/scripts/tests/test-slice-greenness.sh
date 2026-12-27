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
# Bootstrap note: this suite lives under a DIFFERENT extension (git) than the shared
# lib/common.sh it needs (core). Post-deploy, every extension's scripts/tests/ and scripts/lib/
# are flattened into one shared .claude/scripts/ tree; pre-deploy, in a source-store-only
# checkout, it falls back to core's own copy directly.
if [ -f "$SCRIPT_DIR/../lib/common.sh" ]; then
  COMMON_SH="$SCRIPT_DIR/../lib/common.sh"
elif [ -f "$SCRIPT_DIR/../../../core/scripts/lib/common.sh" ]; then
  COMMON_SH="$SCRIPT_DIR/../../../core/scripts/lib/common.sh"
else
  echo "ERROR: test-slice-greenness.sh cannot locate lib/common.sh at any candidate path" >&2
  exit 2
fi
# shellcheck source=/dev/null
source "$COMMON_SH"

REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"
EXT_ROOT="$(common_test_ext_root "$REPO_ROOT")" || EXT_ROOT="$REPO_ROOT/agent-system/extensions"
SG="$(common_test_resolve_subject "slice-greenness.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/slice-greenness.sh" \
  "$EXT_ROOT/git/scripts/slice-greenness.sh")" || exit 2
# GUARD and LIBDIR are resolved independently via their own deploy-tree-first preference
# against CORE's candidates (deploy-root-guard.sh and lib/ are core-owned source-store files,
# never git-extension-owned ones), rather than derived as siblings of wherever SG itself
# resolved to. A prior sibling-derivation design broke whenever CORE_TEST_SUBJECT_MODE=
# source-store forced SG to resolve to git's OWN source-store scripts/ dir: deploy-root-
# guard.sh and lib/ do not exist there pre-deploy (they live only under
# agent-system/extensions/core/scripts/, flattened alongside everything else only at deploy
# time) -- the sibling derivation silently assumed they did. Resolving independently means
# GUARD/LIBDIR always find the correct copy in either mode: deployed when present (both the
# default deploy-tree-first case and the forced-deployed case), core's own source-store copy
# when CORE_TEST_SUBJECT_MODE=source-store forces that preference. The two never land on
# DIFFERENT trees in practice, since deploy-root-guard.sh/lib/ are byte-identical between the
# deployed flattened tree and core's own source-store tree except across an in-flight core
# edit, which is outside this suite's own declared scope.
GUARD="$(common_test_resolve_subject "deploy-root-guard.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/deploy-root-guard.sh" \
  "$EXT_ROOT/core/scripts/deploy-root-guard.sh")" || exit 2
LIBDIR="$(dirname "$GUARD")/lib"
common_test_declare_subject "$SG"
common_test_declare_subject "$GUARD"

# CMD -- commands/slice.md, resolved the same deploy-tree-first way as SG/GUARD above, for the
# static assertions below over the --local-greenness opt-in gating (frontmatter, argument
# parsing, STEP 5/STEP 6 call sites, and the exit-20 honesty text).
CMD="$(common_test_resolve_subject "commands/slice.md" "deploy-tree-first" \
  "$REPO_ROOT/.claude/commands/slice.md" \
  "$EXT_ROOT/git/commands/slice.md")" || exit 2
common_test_declare_subject "$CMD"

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
  # Fail closed before any git mutation. A WORKDIR that resolved empty makes
  # `mktemp -d -p ""` yield an empty or cwd-relative path, and every `git -C "$d"`
  # below would then mutate whatever repository the suite was invoked from --
  # including the real one. Assert an absolute scratch path that is not this
  # repository before the first git call, never after it.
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
# exit 30 (new_regression_found), not 0: this fixture's own closing_gate genuinely reports
# sliceA.txt/sliceB.txt presence, so sliceA and sliceB each carry one real new-regression
# finding relative to their own declared base (Phase 4's own classification, exercised below in
# more detail -- this capture-phase case only asserts the per-commit capture counts).
if [ "$LAST_CODE" -eq 30 ] \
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
# cache HIT -- the command must not run again (counter stays at 3). Exit is still 30: the same
# genuine new-regression findings are still present, cache hit or not.
run_sg_stdin "$REPO3" "$DOC3" check
if [ "$LAST_CODE" -eq 30 ] \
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
# The synthesized finding lands in the durable cache and in SG_CAPTURE_FINDINGS; the capture
# phase's own stdout contract is the summary line asserted below. Exit is 30 (new_regression
# found): sliceA's base_commit is "" here (empty, untracked by SG_CAPTURE_FINDINGS), so the
# synthesized [SLICE-GREENNESS-TIMEOUT] line is a genuine new finding relative to that empty
# base -- Phase 4's own classification firing correctly, not a bug in this fixture.
CACHE3D="${REPO3D}/specs/.orchestration/slices/chain3/greenness/${SHA_A}.findings"
if [ "$LAST_CODE" -eq 30 ] && printf '%s' "$LAST_OUT" | grep -q "capture sha=${SHA_A} cached=no findings=1"; then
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

# =====================================================================
# Phase 4: three-way classification and the undeclared-dependency finding class.
# =====================================================================

# make_declared_dep_repo -- a git sandbox with: BASE (no marker files); sliceX (adds fileX.sh,
# built on BASE); sliceY (adds fileY.sh, built on sliceX); and sliceZ (adds dir/modz.sh, built
# on BASE independently via a throwaway branch, so sliceX/sliceY's own branch pointer is
# undisturbed). Prints "repo<TAB>sha_base<TAB>sha_x<TAB>sha_y<TAB>sha_z".
make_declared_dep_repo() {
  local d
  d="$(mktemp -d -p "$WORKDIR")"
  git init -q -b main "$d"
  git -C "$d" config user.email "test@example.com"
  git -C "$d" config user.name "Test Suite"
  install_scripts "$d"

  echo base >"$d/README.md"
  git -C "$d" add README.md >/dev/null 2>&1
  git -C "$d" commit -q -m base >/dev/null 2>&1
  local sha_base
  sha_base="$(git -C "$d" rev-parse HEAD)"

  : >"$d/fileX.sh"
  git -C "$d" add fileX.sh >/dev/null 2>&1
  git -C "$d" commit -q -m sliceX >/dev/null 2>&1
  local sha_x
  sha_x="$(git -C "$d" rev-parse HEAD)"

  : >"$d/fileY.sh"
  git -C "$d" add fileY.sh >/dev/null 2>&1
  git -C "$d" commit -q -m sliceY >/dev/null 2>&1
  local sha_y
  sha_y="$(git -C "$d" rev-parse HEAD)"

  git -C "$d" checkout -q -b tmp-z "$sha_base" >/dev/null 2>&1
  mkdir -p "$d/dir"
  : >"$d/dir/modz.sh"
  git -C "$d" add dir/modz.sh >/dev/null 2>&1
  git -C "$d" commit -q -m sliceZ >/dev/null 2>&1
  local sha_z
  sha_z="$(git -C "$d" rev-parse HEAD)"
  git -C "$d" checkout -q main >/dev/null 2>&1

  printf '%s\t%s\t%s\t%s\t%s\n' "$d" "$sha_base" "$sha_x" "$sha_y" "$sha_z"
}

# write_declared_dep_closing_gate <repo> -- a closing_gate keyed on the marker files above:
#   fileX.sh alone             -> gate1 (baseline once it is sliceX's own capture)
#   fileX.sh + fileY.sh        -> gate1, gate2 (names dir/modz.sh -- sliceZ's own glob),
#                                  gate3 (identifier-free prose), gate5 (names fileX.sh --
#                                  sliceX's own glob, and sliceX IS in sliceY's base chain)
#   dir/modz.sh                -> gate4
write_declared_dep_closing_gate() {
  local d="$1"
  local cmd='[ -f fileX.sh ] && echo "FINDING gate1 touches fileX.sh"
[ -f fileX.sh ] && [ -f fileY.sh ] && echo "FINDING gate2 fileY.sh present, see dir/modz.sh for context"
[ -f fileX.sh ] && [ -f fileY.sh ] && echo "FINDING gate3 a plain prose finding naming nothing file-shaped"
[ -f fileX.sh ] && [ -f fileY.sh ] && echo "FINDING gate5 fileX.sh re-touched in this context"
[ -f dir/modz.sh ] && echo "FINDING gate4 touches dir/modz.sh"
exit 0'
  local value_json
  value_json="$(jq -n --arg c "$cmd" '$c')"
  write_closing_gate "$d" "$value_json"
}

# declared_dep_doc <sha_x> <sha_base> <sha_y> <sha_z> -- sliceX (base=target), sliceY (built on
# sliceX, depends_on+base_slice=sliceX), sliceZ declared but UNBUILT (commit="") so it is never
# captured, only available for glob matching with its own declared `paths`.
declared_dep_doc() {
  local sha_x="$1" sha_base="$2" sha_y="$3" sha_z="$4"
  jq -n --arg x "$sha_x" --arg base "$sha_base" --arg y "$sha_y" --arg z "$sha_z" '
    {series_id: "dep1", slices: [
      {id: "sliceX", commit: $x, base_commit: $base, base_slice: "", depends_on: [], paths: ["fileX.sh"]},
      {id: "sliceY", commit: $y, base_commit: $x, base_slice: "sliceX", depends_on: ["sliceX"], paths: ["fileY.sh"]},
      {id: "sliceZ", commit: "", base_commit: $z, base_slice: "", depends_on: [], paths: ["dir/*.sh"]},
      {id: "sliceSame", commit: $base, base_commit: $base, base_slice: "", depends_on: [], paths: []}
    ]}'
}

IFS=$'\t' read -r REPO4 SHA4_BASE SHA4_X SHA4_Y SHA4_Z <<<"$(make_declared_dep_repo)"
write_declared_dep_closing_gate "$REPO4"
DOC4="$(declared_dep_doc "$SHA4_X" "$SHA4_BASE" "$SHA4_Y" "$SHA4_Z")"
DOC4_SHA256_BEFORE="$(printf '%s' "$DOC4" | sha256sum | awk '{print $1}')"

run_sg_stdin "$REPO4" "$DOC4" check
REPORT4="$LAST_OUT"

if printf '%s' "$REPORT4" | grep -q "SLICE-GREENNESS: sliceX base=target baseline=0 new=1 undeclared=0"; then
  common_test_pass "classify: sliceX's gate1 finding counts correctly (new, since target's own capture has none)"
else
  common_test_fail "classify: sliceX report line mismatch" "$REPORT4"
fi

if printf '%s' "$REPORT4" | grep -q "SLICE-GREENNESS: sliceY base=sliceX baseline=1 new=2 undeclared=1"; then
  common_test_pass "classify: sliceY's three-way split is correct (1 baseline [gate1, shared with its base sliceX], 2 new, 1 undeclared)"
else
  common_test_fail "classify: sliceY report line mismatch (expected baseline=1 new=2 undeclared=1)" "$REPORT4"
fi

if printf '%s' "$REPORT4" | grep -qF "FINDING gate2 fileY.sh present, see dir/modz.sh for context  [UNDECLARED-DEPENDENCY: matches declared paths of sibling slice 'sliceZ']"; then
  common_test_pass "classify: a new finding whose token matches an OUT-of-chain sibling's (sliceZ) declared path glob is reclassified and names that sibling"
else
  common_test_fail "classify: out-of-chain reclassification missing or mis-worded" "$REPORT4"
fi

if printf '%s' "$REPORT4" | grep -qF "FINDING gate5 fileX.sh re-touched in this context" \
  && ! printf '%s' "$REPORT4" | grep -qF "FINDING gate5 fileX.sh re-touched in this context  [UNDECLARED-DEPENDENCY"; then
  common_test_pass "classify: a new finding whose token matches an IN-chain sibling's (sliceX) glob stays a plain new regression, never reclassified"
else
  common_test_fail "classify: in-chain finding was incorrectly reclassified" "$REPORT4"
fi

if printf '%s' "$REPORT4" | grep -qF "FINDING gate3 a plain prose finding naming nothing file-shaped" \
  && ! printf '%s' "$REPORT4" | grep -qF "FINDING gate3 a plain prose finding naming nothing file-shaped  [UNDECLARED-DEPENDENCY"; then
  common_test_pass "classify: an identifier-free new finding stays a plain new regression -- never reclassified on absence of evidence"
else
  common_test_fail "classify: identifier-free finding was incorrectly reclassified" "$REPORT4"
fi

if printf '%s' "$REPORT4" | grep -q "SLICE-GREENNESS: sliceSame base=target baseline=0 new=0 undeclared=0"; then
  common_test_pass "classify: a slice identical to its own base prints zeros as zeros (baseline=0 new=0 undeclared=0), never omitted"
else
  common_test_fail "classify: zeros-as-zeros report line missing or malformed" "$REPORT4"
fi

if [ "$LAST_CODE" -eq 30 ]; then
  common_test_pass "classify: exit 30 (new_regression_found) fires when at least one slice has a genuine new-regression finding"
else
  common_test_fail "classify: expected exit 30" "got exit ${LAST_CODE}"
fi

# exit 0 (success): a slice whose capture is identical to its own base (sliceSame, already
# shown to print zeros as zeros above) is, on its own via --only, a fully clean run.
run_sg_stdin "$REPO4" "$DOC4" check --only sliceSame
if [ "$LAST_CODE" -eq 0 ]; then
  common_test_pass "classify: exit 0 (success) fires for a slice carrying only known-baseline findings"
else
  common_test_fail "classify: expected exit 0 for a fully clean slice" "got exit ${LAST_CODE}: ${LAST_OUT}"
fi

DOC4_SHA256_AFTER="$(printf '%s' "$DOC4" | sha256sum | awk '{print $1}')"
if [ "$DOC4_SHA256_BEFORE" = "$DOC4_SHA256_AFTER" ]; then
  common_test_pass "classify: the series document's own sha256 is unchanged across a full classification run (reported only, never edits the division)"
else
  common_test_fail "classify: document sha256 changed across a classification run" "before=${DOC4_SHA256_BEFORE} after=${DOC4_SHA256_AFTER}"
fi

# --- exit 31 (undeclared_dependency_only): a slice whose ONLY non-baseline findings are all
# reclassified as undeclared-dependency, with no plain new-regression anywhere in the run. ------
make_undeclared_only_repo() {
  local d
  d="$(mktemp -d -p "$WORKDIR")"
  git init -q -b main "$d"
  git -C "$d" config user.email "test@example.com"
  git -C "$d" config user.name "Test Suite"
  install_scripts "$d"
  echo base >"$d/README.md"
  git -C "$d" add README.md >/dev/null 2>&1
  git -C "$d" commit -q -m base >/dev/null 2>&1
  local sha_base
  sha_base="$(git -C "$d" rev-parse HEAD)"
  : >"$d/fileP.sh"
  git -C "$d" add fileP.sh >/dev/null 2>&1
  git -C "$d" commit -q -m sliceP >/dev/null 2>&1
  local sha_p
  sha_p="$(git -C "$d" rev-parse HEAD)"
  : >"$d/fileQmarker"
  git -C "$d" add fileQmarker >/dev/null 2>&1
  git -C "$d" commit -q -m sliceQ >/dev/null 2>&1
  local sha_q
  sha_q="$(git -C "$d" rev-parse HEAD)"
  printf '%s\t%s\t%s\t%s\n' "$d" "$sha_base" "$sha_p" "$sha_q"
}

IFS=$'\t' read -r REPO5 SHA5_BASE SHA5_P SHA5_Q <<<"$(make_undeclared_only_repo)"
write_closing_gate "$REPO5" "$(jq -n '"[ -f fileP.sh ] && echo \"FINDING gate1 touches fileP.sh\"; [ -f fileQmarker ] && echo \"FINDING gate2 see dir2/modr.sh here\"; exit 0"')"
DOC5="$(jq -n --arg p "$SHA5_P" --arg base "$SHA5_BASE" --arg q "$SHA5_Q" '
  {series_id: "dep2", slices: [
    {id: "sliceP", commit: $p, base_commit: $base, base_slice: "", depends_on: [], paths: ["fileP.sh"]},
    {id: "sliceQ", commit: $q, base_commit: $p, base_slice: "sliceP", depends_on: ["sliceP"], paths: []},
    {id: "sliceR", commit: "", base_commit: "", base_slice: "", depends_on: [], paths: ["dir2/*.sh"]}
  ]}')"
run_sg_stdin "$REPO5" "$DOC5" check --only sliceQ
if [ "$LAST_CODE" -eq 31 ] && printf '%s' "$LAST_OUT" | grep -q "SLICE-GREENNESS: sliceQ base=sliceP baseline=1 new=0 undeclared=1"; then
  common_test_pass "classify: exit 31 (undeclared_dependency_only) fires when no slice has a plain new-regression but at least one has an undeclared-dependency finding"
else
  common_test_fail "classify: expected exit 31 with sliceQ baseline=1 new=0 undeclared=1" "exit=${LAST_CODE} out: ${LAST_OUT}"
fi

# --- commands/slice.md: --local-greenness opt-in gating (static, mechanical proxy for "the
# default path takes no capture" -- commands/slice.md is markdown prose with no drivable control
# flow, so these assertions check that the capture call sites are textually reachable only
# through text naming the flag, and that each default path prints an explicit not-measured
# sentence) --------------------------------------------------------------------------------------

# 1. --local-greenness appears in both the argument-hint frontmatter line and the
#    argument-parsing paragraph -- the two-part shape test-slice-series.sh's --skip-review
#    assertion uses.
cmd_argument_hint_line="$(grep -n '^argument-hint:' "$CMD" || true)"
cmd_arg_parsing_paragraph="$(grep -n -- '`--review`, `--local-greenness`, `--pr`, and' "$CMD" || true)"
if printf '%s' "$cmd_argument_hint_line" | grep -q -- '--local-greenness' \
  && [ -n "$cmd_arg_parsing_paragraph" ]; then
  common_test_pass "static check: --local-greenness is named in the argument-hint line and parsed in the argument-parsing paragraph"
else
  common_test_fail "static check: --local-greenness missing from the argument-hint line or the argument-parsing paragraph" "argument_hint=[${cmd_argument_hint_line}] arg_parsing=[${cmd_arg_parsing_paragraph}]"
fi

# 2. allowed-tools grants Bash(.claude/scripts/slice-greenness.sh:*) -- without this grant the
#    opt-in "on" path cannot run slice-greenness.sh without an interactive prompt.
cmd_allowed_tools_line="$(grep -n '^allowed-tools:' "$CMD" || true)"
if printf '%s' "$cmd_allowed_tools_line" | grep -qF '.claude/scripts/slice-greenness.sh:*'; then
  common_test_pass "static check: allowed-tools grants Bash(.claude/scripts/slice-greenness.sh:*)"
else
  common_test_fail "static check: allowed-tools missing the slice-greenness.sh grant" "$cmd_allowed_tools_line"
fi

# 3. STEP 4's greenness statement, STEP 5 item 4's, and STEP 6's capture call sites are each
#    reachable only through text naming --local-greenness present, and each carries its own
#    explicit default-path not-measured sentence. Three "present" forks and three "absent"
#    forks total across STEP 4, STEP 5 and STEP 6 -- one pair per site -- is the mechanical
#    proxy that every site was actually forked, not left unconditional. (The command's rewrite
#    around the two landing workflows merged the old separate STEP 3 bar/greenness statement and
#    STEP 4's own restatement of it into one STEP 4 greenness statement, dropping the count from
#    four sites to three -- a consolidation, not a dropped fork.)
cmd_present_count="$(grep -c -- '--local-greenness` present' "$CMD" || true)"
cmd_absent_count="$(grep -c -- '--local-greenness` absent' "$CMD" || true)"
if [ "${cmd_present_count:-0}" -ge 3 ] && [ "${cmd_absent_count:-0}" -ge 3 ]; then
  common_test_pass "static check: all three sites (STEP 4, STEP 5, STEP 6) fork on --local-greenness present/absent (present=${cmd_present_count}, absent=${cmd_absent_count})"
else
  common_test_fail "static check: fewer than three present/absent forks found -- a capture call site may be unconditional" "present=${cmd_present_count} absent=${cmd_absent_count}"
fi

# 4. STEP 5's and STEP 6's own not-measured sentences, naming CI as the authority, each appear
#    exactly once (STEP 5 per-slice, STEP 6 per-series).
if grep -qF "not measured for <id> this invocation (no --local-greenness)" "$CMD" \
  && grep -qF "not measured for this series this invocation (no --local-greenness)" "$CMD"; then
  common_test_pass "static check: STEP 5 and STEP 6 each print an explicit not-measured sentence naming CI as the authority on the default path"
else
  common_test_fail "static check: STEP 5 or STEP 6 not-measured sentence missing" "$(grep -n 'not measured for' "$CMD" || true)"
fi

# 5. The STEP 5/STEP 6 exit-20 skipped-no-command text and its "no greenness claim was made"
#    statement still appear -- so a future edit cannot silently let absence read as green. This
#    is the flag-PRESENT path's own honesty obligation, independent of the not-measured
#    sentences in assertion 4 above (the flag-ABSENT path's honesty obligation).
cmd_claim_was_made_count="$(grep -c "claim was made" "$CMD" || true)"
if grep -q "exit \`20\`" "$CMD" && [ "${cmd_claim_was_made_count:-0}" -ge 2 ]; then
  common_test_pass "static check: exit-20 skipped-no-command text and the \"no greenness claim was made\" statement both survive, in both STEP 5 and STEP 6 (count=${cmd_claim_was_made_count})"
else
  common_test_fail "static check: exit-20 text or the 'no greenness claim was made' statement missing or under-counted" "claim_was_made_count=${cmd_claim_was_made_count}"
fi

# 6. STEP 4's forecast block (slice-gate-forecast.sh) is untouched by this opt-in -- the
# non-goal this plan must not violate. The forecast invocation line and its fail-open paragraph
# must both still be present verbatim, unconditioned by --local-greenness.
if grep -qF 'bash .claude/scripts/slice-gate-forecast.sh forecast' "$CMD" \
  && grep -qF 'This script is fail-open, absolute, and never refuses or exits nonzero on an absence' "$CMD"; then
  common_test_pass "static check: STEP 4's slice-gate-forecast.sh block survives untouched by the --local-greenness opt-in"
else
  common_test_fail "static check: STEP 4's slice-gate-forecast.sh block appears to have been altered" "$(grep -n 'slice-gate-forecast.sh forecast' "$CMD" || true)"
fi

# --- Exit-code table / actual `exit` statements agreement -------------------------------------
documented_codes="$(grep -oE '^#[[:space:]]+[0-9]+[[:space:]]+[a-z_]+' "$SG" | awk '{print $2}' | sort -un)"
# Codes this suite has independently driven and asserted above.
asserted_codes="0
2
10
11
12
20
30
31"
missing=""
for c in $documented_codes; do
  if ! printf '%s\n' "$asserted_codes" | grep -qx "$c"; then
    missing="${missing} ${c}"
  fi
done
if [ -z "$missing" ]; then
  common_test_pass "exit-code table: every documented non-zero code (${documented_codes// /,}) was independently driven and asserted somewhere in this suite"
else
  common_test_fail "exit-code table: documented code(s) never driven by this suite" "missing: ${missing}"
fi

echo ""
echo "Results: $PASSED passed, $FAILED failed"
[ "$FAILED" -eq 0 ]
