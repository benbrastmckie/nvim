#!/usr/bin/env bash
# test-check-staged-citations.sh - Fixture-driven regression suite for
# check-staged-citations.sh: the commit-time, added-lines-only scan that replaces the per-edit
# Edit-path write-time guard for both rules/no-task-references-in-deliverables.md and
# rules/no-record-versioning-in-deliverables.md.
#
# Structural model: a mktemp -d WORKDIR holding a real throwaway git repo (git init -q), the
# script and both shared libraries copied in, and each case staging a change via `git add` and
# scanning via the real `check-staged-citations.sh` -- mirroring test-git-commit-scoped.sh's
# scratch-repo harness rather than mocking git. Every assertion reads the script's real exit
# code and stdout, never inferred.
#
# NOTE on this file's own task-ref-ok markers: several fixture blocks below deliberately embed
# literal task-number citations and record-versioning language as TEST DATA written into
# throwaway fixture files under a mktemp WORKDIR (never committed to this repo). Per this repo's
# own rules, the *source lines of this test file itself* that contain those literal citations are
# marked exempt (Exemption Taxonomy category 6: test fixture for the reference-pattern detector
# itself), matching test-check-task-references.sh's existing precedent.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error
# (check-staged-citations.sh or either shared library not found, git/jq not found).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
source "$SCRIPT_DIR/../lib/common.sh"

SUBJECT_SRC="$SCRIPT_DIR/../check-staged-citations.sh"
GUARD_SRC="$SCRIPT_DIR/../deploy-root-guard.sh"
TRP_LIB_SRC="$SCRIPT_DIR/../lib/task-reference-patterns.sh"
RV_LIB_SRC="$SCRIPT_DIR/../lib/record-version-patterns.sh"

PASSED=0
FAILED=0

REQUIRED=("$SUBJECT_SRC" "$GUARD_SRC" "$TRP_LIB_SRC" "$RV_LIB_SRC")
for f in "${REQUIRED[@]}"; do
  if [[ ! -f "$f" ]]; then
    echo "ERROR: required file not found: $f" >&2
    exit 2
  fi
done
if ! command -v git >/dev/null 2>&1; then
  echo "ERROR: git not found on PATH" >&2
  exit 2
fi

common_test_workdir_init

# --- build_repo: one throwaway git repo per case, with check-staged-citations.sh and its two
# shared libraries laid out under .claude/scripts/ so deploy-root-guard.sh's `*/.claude` default
# resolves REPO_ROOT without an override, exactly as a real deployed invocation would. ---
build_repo() {
  local repo
  repo="$(mktemp -d -p "$WORKDIR")"
  mkdir -p "$repo/.claude/scripts/lib"
  cp "$SUBJECT_SRC" "$repo/.claude/scripts/check-staged-citations.sh"
  cp "$GUARD_SRC" "$repo/.claude/scripts/deploy-root-guard.sh"
  cp "$TRP_LIB_SRC" "$repo/.claude/scripts/lib/task-reference-patterns.sh"
  cp "$RV_LIB_SRC" "$repo/.claude/scripts/lib/record-version-patterns.sh"
  chmod +x "$repo/.claude/scripts/check-staged-citations.sh" "$repo/.claude/scripts/deploy-root-guard.sh"
  git -C "$repo" init -q
  git -C "$repo" config user.email "test@example.com"
  git -C "$repo" config user.name "Test Suite"
  mkdir -p "$repo/docs"
  printf 'seed\n' > "$repo/docs/seed.md"
  git -C "$repo" add -- .claude docs/seed.md >/dev/null 2>&1
  git -C "$repo" commit -qm init
  echo "$repo"
}

run_scan() {
  local repo="$1"
  shift
  ( cd "$repo" && bash .claude/scripts/check-staged-citations.sh "$@" )
}

run_scan_quiet() {
  local repo="$1"
  shift
  ( cd "$repo" && bash .claude/scripts/check-staged-citations.sh --quiet "$@" )
}

# =====================================================================================
# Case 1: a clean staged diff -- exit 0, no findings.
# =====================================================================================
REPO1="$(build_repo)"
printf 'seed\nclean addition, nothing to see here\n' > "$REPO1/docs/seed.md"
git -C "$REPO1" add -- docs/seed.md
out1="$(run_scan "$REPO1")"; rc1=$?
if [[ "$rc1" -eq 0 ]]; then
  common_test_pass "clean staged diff exits 0"
else
  common_test_fail "clean staged diff did not exit 0 (rc=$rc1)" "$out1"
fi

# =====================================================================================
# Case 2: a citation in an ADDED line -- exit 1, blocked.
# =====================================================================================
REPO2="$(build_repo)"
# task-ref-ok:begin test fixture for check-staged-citations.sh detection, category 6
printf 'seed\nSee task 42 for the original discussion.\n' > "$REPO2/docs/seed.md"
# task-ref-ok:end
git -C "$REPO2" add -- docs/seed.md
out2="$(run_scan "$REPO2")"; rc2=$?
if [[ "$rc2" -eq 1 ]] && printf '%s' "$out2" | grep -q "FAIL:"; then
  common_test_pass "citation in an added line is blocked (exit 1)"
else
  common_test_fail "citation in an added line was not blocked as expected (rc=$rc2)" "$out2"
fi

# =====================================================================================
# Case 3: a citation only in a REMOVED line -- must NOT block.
# =====================================================================================
REPO3="$(build_repo)"
# task-ref-ok:begin test fixture for check-staged-citations.sh detection, category 6
printf 'seed\nFixed in task 99 after investigation.\n' > "$REPO3/docs/seed.md"
# task-ref-ok:end
git -C "$REPO3" add -- docs/seed.md
git -C "$REPO3" commit -qm "land citation (fixture setup, not under test)"
printf 'seed\n' > "$REPO3/docs/seed.md"
git -C "$REPO3" add -- docs/seed.md
out3="$(run_scan "$REPO3")"; rc3=$?
if [[ "$rc3" -eq 0 ]]; then
  common_test_pass "citation only in a removed line is not blocked"
else
  common_test_fail "citation only in a removed line was blocked (rc=$rc3)" "$out3"
fi

# =====================================================================================
# Case 4: a specs/** path -- exempt by path, even with a citation.
# =====================================================================================
REPO4="$(build_repo)"
mkdir -p "$REPO4/specs/042_example"
# task-ref-ok:begin test fixture for check-staged-citations.sh detection, category 6
printf 'task 42 notes, exempt by path\n' > "$REPO4/specs/042_example/notes.md"
# task-ref-ok:end
git -C "$REPO4" add -- specs/042_example/notes.md
out4="$(run_scan "$REPO4")"; rc4=$?
if [[ "$rc4" -eq 0 ]]; then
  common_test_pass "specs/** path is exempt from the task-reference scan"
else
  common_test_fail "specs/** path was not exempt (rc=$rc4)" "$out4"
fi

# =====================================================================================
# Case 5: an inline marker-exempted added line -- must NOT block.
# =====================================================================================
REPO5="$(build_repo)"
cat > "$REPO5/docs/seed.md" << 'EOF'
seed
task-ref-ok inline marker mentioning task 7 as test data
EOF
git -C "$REPO5" add -- docs/seed.md
out5="$(run_scan "$REPO5")"; rc5=$?
if [[ "$rc5" -eq 0 ]]; then
  common_test_pass "inline task-ref-ok marker exempts the added line"
else
  common_test_fail "inline marker-exempted added line was blocked (rc=$rc5)" "$out5"
fi

# =====================================================================================
# Case 6: a multi-megabyte staged file with a one-line change -- must complete well under 1s,
# and the citation added at that one line must still be found.
# =====================================================================================
REPO6="$(build_repo)"
python3 -c "
with open('$REPO6/docs/big.md', 'w') as f:
    for i in range(80000):
        f.write('line %d filler text filler text filler text filler text\n' % i)
"
git -C "$REPO6" add -- docs/big.md
git -C "$REPO6" commit -qm "land big fixture file"
# task-ref-ok:begin test fixture for check-staged-citations.sh detection, category 6
python3 -c "
lines = open('$REPO6/docs/big.md').readlines()
lines[40000] = 'See task 123 for details\n'
open('$REPO6/docs/big.md', 'w').writelines(lines)
"
# task-ref-ok:end
git -C "$REPO6" add -- docs/big.md
start_ns="$(date +%s%N)"
out6="$(run_scan "$REPO6")"; rc6=$?
end_ns="$(date +%s%N)"
elapsed_ms=$(( (end_ns - start_ns) / 1000000 ))
if [[ "$rc6" -eq 1 ]] && [[ "$elapsed_ms" -lt 1000 ]] && printf '%s' "$out6" | grep -q "40001"; then
  common_test_pass "multi-megabyte fixture: one-line citation found in ${elapsed_ms}ms (well under 1s)"
else
  common_test_fail "multi-megabyte fixture case failed (rc=$rc6, elapsed=${elapsed_ms}ms)" "$out6"
fi

# =====================================================================================
# Case 7: record-versioning BLOCKING finding in an added line (page-level version label) --
# exit 1, blocked.
# =====================================================================================
REPO7="$(build_repo)"
# version-ok:begin test fixture for check-staged-citations.sh detection
printf 'intro\n## The X convention (v2)\nbody\n' > "$REPO7/docs/seed.md"
# version-ok:end
git -C "$REPO7" add -- docs/seed.md
out7="$(run_scan "$REPO7")"; rc7=$?
if [[ "$rc7" -eq 1 ]] && printf '%s' "$out7" | grep -q "RECORD-VERSION"; then
  common_test_pass "BLOCKING record-versioning finding in an added line is blocked (exit 1)"
else
  common_test_fail "BLOCKING record-versioning finding was not blocked as expected (rc=$rc7)" "$out7"
fi

# =====================================================================================
# Case 8: record-versioning durable-axis line (a toolchain pin) -- must NOT block, even though
# it carries a bare vN token.
# =====================================================================================
REPO8="$(build_repo)"
printf 'intro\nPinned toolchain: Lean v4.31.0\n' > "$REPO8/docs/seed.md"
git -C "$REPO8" add -- docs/seed.md
out8="$(run_scan "$REPO8")"; rc8=$?
if [[ "$rc8" -eq 0 ]]; then
  common_test_pass "durable toolchain-pin line is not treated as a record-versioning violation"
else
  common_test_fail "durable-axis line was wrongly blocked (rc=$rc8)" "$out8"
fi

# =====================================================================================
# Case 9: pathspec restriction -- a citation outside the given pathspec must not be seen.
# =====================================================================================
REPO9="$(build_repo)"
mkdir -p "$REPO9/other"
printf 'seed\n' > "$REPO9/other/f.md"
git -C "$REPO9" add -- other/f.md
git -C "$REPO9" commit -qm "land other/f.md"
# task-ref-ok:begin test fixture for check-staged-citations.sh detection, category 6
printf 'seed\ntask 42 citation outside the scanned pathspec\n' > "$REPO9/other/f.md"
# task-ref-ok:end
printf 'seed\nclean change inside the scanned pathspec\n' > "$REPO9/docs/seed.md"
git -C "$REPO9" add -- other/f.md docs/seed.md
out9="$(run_scan "$REPO9" docs/seed.md)"; rc9=$?
if [[ "$rc9" -eq 0 ]]; then
  common_test_pass "pathspec restriction scopes the scan away from an out-of-scope citation"
else
  common_test_fail "pathspec restriction did not scope the scan as expected (rc=$rc9)" "$out9"
fi

# =====================================================================================
# Case 10: --quiet suppresses the per-finding detail line but keeps the exit code and the
# summary FAIL:/PASS: line (same convention as check-task-references.sh --quiet).
# =====================================================================================
REPO10="$(build_repo)"
# task-ref-ok:begin test fixture for check-staged-citations.sh detection, category 6
printf 'seed\nSee task 42 for the original discussion.\n' > "$REPO10/docs/seed.md"
# task-ref-ok:end
git -C "$REPO10" add -- docs/seed.md
out10="$(run_scan_quiet "$REPO10")"; rc10=$?
if [[ "$rc10" -eq 1 ]] && printf '%s' "$out10" | grep -q "FAIL:" && ! printf '%s' "$out10" | grep -q "TASK-REF"; then
  common_test_pass "--quiet suppresses per-finding detail while keeping exit code and summary"
else
  common_test_fail "--quiet did not behave as expected (rc=$rc10)" "$out10"
fi

# =====================================================================================
# Case 11: a bare citation ADDED INSIDE a pre-existing task-ref-ok span whose begin/end
# markers BOTH landed in an EARLIER commit, untouched by this diff -- must NOT be blocked.
# Reproduces the reported defect: a diff-only exemption mask never sees the span's own
# delimiter lines (they are not part of this diff), so an added line sitting inside a
# legitimate, already-closed span was wrongly flagged.
# =====================================================================================
REPO11="$(build_repo)"
cat > "$REPO11/docs/seed.md" << 'EOF'
seed
<!-- task-ref-ok:begin pre-existing span, landed before this diff -->
placeholder
<!-- task-ref-ok:end -->
EOF
git -C "$REPO11" add -- docs/seed.md
git -C "$REPO11" commit -qm "land pre-existing span (fixture setup, not under test)"
# task-ref-ok:begin test fixture for check-staged-citations.sh detection, category 6
cat > "$REPO11/docs/seed.md" << 'EOF'
seed
<!-- task-ref-ok:begin pre-existing span, landed before this diff -->
placeholder
See task 7 for background, added inside the pre-existing span.
<!-- task-ref-ok:end -->
EOF
# task-ref-ok:end
git -C "$REPO11" add -- docs/seed.md
out11="$(run_scan "$REPO11")"; rc11=$?
if [[ "$rc11" -eq 0 ]]; then
  common_test_pass "citation added inside a pre-existing (undiffed) task-ref-ok span is not blocked"
else
  common_test_fail "citation inside pre-existing span was wrongly blocked (rc=$rc11)" "$out11"
fi

# =====================================================================================
# Case 12: a bare citation ADDED OUTSIDE any task-ref-ok span, in a file that also carries an
# unrelated pre-existing span elsewhere -- must still be blocked. Guards against the Case 11
# fix becoming an overbroad per-file exemption instead of a correctly-scoped per-span one.
# =====================================================================================
REPO12="$(build_repo)"
cat > "$REPO12/docs/seed.md" << 'EOF'
seed
<!-- task-ref-ok:begin pre-existing span, landed before this diff -->
placeholder
<!-- task-ref-ok:end -->
EOF
git -C "$REPO12" add -- docs/seed.md
git -C "$REPO12" commit -qm "land pre-existing span (fixture setup, not under test)"
# task-ref-ok:begin test fixture for check-staged-citations.sh detection, category 6
cat > "$REPO12/docs/seed.md" << 'EOF'
seed
<!-- task-ref-ok:begin pre-existing span, landed before this diff -->
placeholder
<!-- task-ref-ok:end -->
See task 7 for background, added outside the pre-existing span.
EOF
# task-ref-ok:end
git -C "$REPO12" add -- docs/seed.md
out12="$(run_scan "$REPO12")"; rc12=$?
if [[ "$rc12" -eq 1 ]] && printf '%s' "$out12" | grep -q "TASK-REF"; then
  common_test_pass "citation added outside any span is still blocked, even when the file has an unrelated pre-existing span"
else
  common_test_fail "citation outside any span was not blocked as expected (rc=$rc12)" "$out12"
fi

# =====================================================================================
# Case 13: a multi-megabyte file (Case 6's scale) carrying a real task-ref-ok span early in
# the file, with a citation added inside that span and another added outside it. Reproduces a
# SIGPIPE/pipefail false negative: under `set -o pipefail`, `grep -q`'s early exit on a match
# found partway through a large `printf ... | grep -q` pipe SIGPIPE-kills the still-writing
# printf (exit 141), and pipefail reports that 141 (the rightmost non-zero exit in the pipe)
# instead of grep's own 0 -- so the fast-path marker check wrongly reported "absent" and the
# whole-file exemption mask was never built, leaving the inside-span citation wrongly blocked.
# A small fixture (Case 11/12) never triggers this: the whole content fits in one pipe write,
# so printf never blocks and is never SIGPIPE'd regardless of where grep's match falls.
# =====================================================================================
REPO13="$(build_repo)"
python3 -c "
with open('$REPO13/docs/big.md', 'w') as f:
    for i in range(80000):
        f.write('line %d filler text filler text filler text filler text\n' % i)
"
git -C "$REPO13" add -- docs/big.md
git -C "$REPO13" commit -qm "land big fixture file"
# task-ref-ok:begin test fixture for check-staged-citations.sh detection, category 6
python3 -c "
lines = open('$REPO13/docs/big.md').readlines()
lines[10000] = '<!-- task-ref-ok:begin perf fixture, scale regression -->\n'
lines[10001] = 'See task 123 inside the span\n'
lines[10002] = '<!-- task-ref-ok:end -->\n'
lines[50000] = 'See task 456 outside any span\n'
open('$REPO13/docs/big.md', 'w').writelines(lines)
"
# task-ref-ok:end
git -C "$REPO13" add -- docs/big.md
start_ns="$(date +%s%N)"
out13="$(run_scan "$REPO13")"; rc13=$?
end_ns="$(date +%s%N)"
elapsed_ms13=$(( (end_ns - start_ns) / 1000000 ))
if [[ "$rc13" -eq 1 ]] && [[ "$elapsed_ms13" -lt 5000 ]] \
   && printf '%s' "$out13" | grep -q "big.md:50001:" \
   && ! printf '%s' "$out13" | grep -q "big.md:10002:"; then
  common_test_pass "multi-megabyte fixture with an early task-ref-ok span: inside-span citation stays exempt, outside-span citation still blocked, in ${elapsed_ms13}ms"
else
  common_test_fail "multi-megabyte fixture with an early task-ref-ok span failed (rc=$rc13, elapsed=${elapsed_ms13}ms)" "$out13"
fi

echo ""
echo "Results: $PASSED passed, $FAILED failed"
if [[ "$FAILED" -gt 0 ]]; then
  exit 1
fi
exit 0
