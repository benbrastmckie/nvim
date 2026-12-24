#!/usr/bin/env bash
# test-guard-commit-citations.sh - Fixture-driven regression suite for
# hooks/guard-commit-citations.sh: the PreToolUse:Bash bypass-coverage backstop that refuses a
# `git commit` NOT routed through git-commit-scoped.sh when it would land an unexempted
# task-number citation or a BLOCKING record-versioning violation.
#
# Structural model: a mktemp -d WORKDIR holding a real throwaway git repo (git init -q), the hook
# plus its check-staged-citations.sh dependency and both shared libraries copied in, and each
# case invoking the real hook via a synthetic PreToolUse JSON payload (jq -n ... | bash hook.sh),
# asserting on the hook's real exit code and stdout/stderr -- mirroring
# test-check-task-references.sh's `hook_blocks()` pattern.
#
# NOTE on this file's own task-ref-ok markers: several fixture blocks below deliberately embed
# literal task-number citations as TEST DATA written into throwaway fixture files under a mktemp
# WORKDIR (never committed to this repo). Per this repo's own rules, the *source lines of this
# test file itself* that contain those literal citations are marked exempt (Exemption Taxonomy
# category 6: test fixture for the reference-pattern detector itself).
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error (the
# hook, check-staged-citations.sh, either shared library, jq, or git not found).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
source "$SCRIPT_DIR/../lib/common.sh"

HOOK_SRC="$SCRIPT_DIR/../../hooks/guard-commit-citations.sh"
SCANNER_SRC="$SCRIPT_DIR/../check-staged-citations.sh"
GUARD_SRC="$SCRIPT_DIR/../deploy-root-guard.sh"
TRP_LIB_SRC="$SCRIPT_DIR/../lib/task-reference-patterns.sh"
RV_LIB_SRC="$SCRIPT_DIR/../lib/record-version-patterns.sh"

PASSED=0
FAILED=0

REQUIRED=("$HOOK_SRC" "$SCANNER_SRC" "$GUARD_SRC" "$TRP_LIB_SRC" "$RV_LIB_SRC")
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
if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required to build synthetic PreToolUse payloads and is not on PATH" >&2
  exit 2
fi

common_test_workdir_init

# --- build_repo [--no-scanner]: one throwaway git repo per case, with the hook and its
# dependencies laid out so deploy-root-guard.sh's `*/.claude` default resolves REPO_ROOT without
# an override, exactly as a real deployed invocation would. `--no-scanner` omits
# check-staged-citations.sh entirely, for the missing-dependency fail-open case. ---
build_repo() {
  local omit_scanner="${1:-}"
  local repo
  repo="$(mktemp -d -p "$WORKDIR")"
  mkdir -p "$repo/.claude/scripts/lib" "$repo/.claude/hooks"
  if [[ "$omit_scanner" != "--no-scanner" ]]; then
    cp "$SCANNER_SRC" "$repo/.claude/scripts/check-staged-citations.sh"
    chmod +x "$repo/.claude/scripts/check-staged-citations.sh"
  fi
  cp "$GUARD_SRC" "$repo/.claude/scripts/deploy-root-guard.sh"
  cp "$TRP_LIB_SRC" "$repo/.claude/scripts/lib/task-reference-patterns.sh"
  cp "$RV_LIB_SRC" "$repo/.claude/scripts/lib/record-version-patterns.sh"
  cp "$HOOK_SRC" "$repo/.claude/hooks/guard-commit-citations.sh"
  chmod +x "$repo/.claude/scripts/deploy-root-guard.sh" "$repo/.claude/hooks/guard-commit-citations.sh"
  git -C "$repo" init -q
  git -C "$repo" config user.email "test@example.com"
  git -C "$repo" config user.name "Test Suite"
  mkdir -p "$repo/docs"
  printf 'seed\n' > "$repo/docs/a.md"
  git -C "$repo" add -- .claude docs/a.md >/dev/null 2>&1
  git -C "$repo" commit -qm init
  echo "$repo"
}

run_hook() {
  local repo="$1" cmd="$2"
  ( cd "$repo" && jq -n --arg cmd "$cmd" '{tool_input: {command: $cmd}}' | bash .claude/hooks/guard-commit-citations.sh 2>&1 )
}

# =====================================================================================
# Case 1: bare `git commit -m` with a clean index -- allow (exit 0).
# =====================================================================================
REPO1="$(build_repo)"
printf 'seed\nclean addition\n' > "$REPO1/docs/a.md"
git -C "$REPO1" add -- docs/a.md
out1="$(run_hook "$REPO1" 'git commit -m "clean commit"')"; rc1=$?
if [[ "$rc1" -eq 0 ]]; then
  common_test_pass "bare git commit -m with a clean index is allowed (exit 0)"
else
  common_test_fail "bare git commit -m with a clean index was blocked (rc=$rc1)" "$out1"
fi

# =====================================================================================
# Case 2: the same shape, with a citation already staged -- block (exit 2).
# =====================================================================================
REPO2="$(build_repo)"
# task-ref-ok:begin test fixture for test-guard-commit-citations.sh detection, category 6
printf 'seed\nSee task 42 for the original discussion.\n' > "$REPO2/docs/a.md"
# task-ref-ok:end
git -C "$REPO2" add -- docs/a.md
out2="$(run_hook "$REPO2" 'git commit -m "bad commit"')"; rc2=$?
if [[ "$rc2" -eq 2 ]] && printf '%s' "$out2" | grep -q "BLOCKED:"; then
  common_test_pass "a staged citation blocks a bare git commit -m (exit 2)"
else
  common_test_fail "a staged citation did not block as expected (rc=$rc2)" "$out2"
fi

# =====================================================================================
# Case 3: compound `git add X && git commit -m "..."` with the citation unstaged at hook
# time -- block (exit 2), via the --worktree scan.
# =====================================================================================
REPO3="$(build_repo)"
# task-ref-ok:begin test fixture for test-guard-commit-citations.sh detection, category 6
printf 'seed\nSee task 99 after investigation.\n' > "$REPO3/docs/a.md"
# task-ref-ok:end
out3="$(run_hook "$REPO3" 'git add docs/a.md && git commit -m "bad compound"')"; rc3=$?
if [[ "$rc3" -eq 2 ]] && printf '%s' "$out3" | grep -q "BLOCKED:"; then
  common_test_pass "unstaged citation named by a compound git add+commit blocks (exit 2)"
else
  common_test_fail "compound git add+commit did not block as expected (rc=$rc3)" "$out3"
fi

# =====================================================================================
# Case 4: a `git-commit-scoped.sh` invocation -- never matched (exit 0), regardless of
# whether a citation is staged (this hook's job is only the BYPASS path).
# =====================================================================================
REPO4="$(build_repo)"
# task-ref-ok:begin test fixture for test-guard-commit-citations.sh detection, category 6
printf 'seed\nSee task 7 for details.\n' > "$REPO4/docs/a.md"
# task-ref-ok:end
git -C "$REPO4" add -- docs/a.md
out4="$(run_hook "$REPO4" 'bash .claude/scripts/git-commit-scoped.sh --message "msg" --session s -- docs/a.md')"; rc4=$?
if [[ "$rc4" -eq 0 ]]; then
  common_test_pass "a git-commit-scoped.sh invocation is never matched by this bypass guard"
else
  common_test_fail "a git-commit-scoped.sh invocation was wrongly matched (rc=$rc4)" "$out4"
fi

# =====================================================================================
# Case 5: a `git commit` string appearing only inside a commit MESSAGE (no real second
# invocation) -- not matched (exit 0).
# =====================================================================================
REPO5="$(build_repo)"
out5="$(run_hook "$REPO5" 'echo "remember to git commit later"')"; rc5=$?
if [[ "$rc5" -eq 0 ]]; then
  common_test_pass "a 'git commit' substring appearing only as plain text is not matched"
else
  common_test_fail "a plain-text 'git commit' mention was wrongly matched (rc=$rc5)" "$out5"
fi

# =====================================================================================
# Case 6: missing-dependency fail-open -- check-staged-citations.sh absent, hook still
# allows (exit 0), never blocking every git-commit Bash call in the repo.
# =====================================================================================
REPO6="$(build_repo --no-scanner)"
out6="$(run_hook "$REPO6" 'git commit -m "whatever, scanner is missing"')"; rc6=$?
if [[ "$rc6" -eq 0 ]]; then
  common_test_pass "missing check-staged-citations.sh fails OPEN (exit 0), never blocks"
else
  common_test_fail "missing-dependency case did not fail open as expected (rc=$rc6)" "$out6"
fi

# =====================================================================================
# Case 7 (negative control / genuine real commit with a real message mentioning "git commit"
# as text): the leading, real `git commit` token is still detected and still scanned, even
# though the message ALSO contains the substring as plain text -- confirms Case 5's quote-strip
# does not accidentally blind the detector to a genuine commit happening in the same command.
# =====================================================================================
REPO7="$(build_repo)"
# task-ref-ok:begin test fixture for test-guard-commit-citations.sh detection, category 6
printf 'seed\nSee task 55 for details.\n' > "$REPO7/docs/a.md"
# task-ref-ok:end
git -C "$REPO7" add -- docs/a.md
out7="$(run_hook "$REPO7" 'git commit -m "remember to git commit later"')"; rc7=$?
if [[ "$rc7" -eq 2 ]] && printf '%s' "$out7" | grep -q "BLOCKED:"; then
  common_test_pass "a real git commit is still scanned even when its own message mentions 'git commit' as text"
else
  common_test_fail "the real commit was not scanned/blocked as expected (rc=$rc7)" "$out7"
fi

echo ""
echo "Results: $PASSED passed, $FAILED failed"
if [[ "$FAILED" -gt 0 ]]; then
  exit 1
fi
exit 0
