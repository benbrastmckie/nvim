#!/usr/bin/env bash
# test-guard-gh-write.sh - Fixture-driven regression suite for guard-gh-write.sh (the outward
# GitHub write guard): Responsibility A (gh_review submission), Responsibility B (published
# review/comment mutation, unconditional), and Responsibility C (merge, base_retarget,
# delete_merged_branch, close_without_merging -- the open-grammar task's gh-side remote-write
# classes).
#
# guard-gh-write.sh had NO mapped suite before this file -- this is a NEW suite, not an
# extension of an existing one. Drives the hook as a real subprocess via synthetic PreToolUse
# JSON payloads on stdin, asserting on exit code (2 = blocked, 0 = allowed) and stderr text.
# Never calls the real `gh`/GitHub API: every case either does not reach a live-state check at
# all, or exercises the --admin eligibility check's OWN fail-closed path when `gh` itself is
# absent or unauthenticated on the test host -- which is the correct, intended behavior for an
# unresolvable live check, not a test-environment workaround.
#
# Follows the core shell-test convention in context/standards/shell-script-testing.md:
# common_test_pass/_fail/_info, PASSED/FAILED counters, mktemp -d workdirs with trap EXIT
# cleanup, exit 0 on all-pass and exit 1 on any-fail.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
# guard-gh-write.sh and push-grant-lib.sh are both core-owned, so this single relative path
# resolves to agent-system/extensions/core/{hooks,scripts/lib}/ in source-store mode and to
# .claude/{hooks,scripts/lib}/ in deployed mode, with no branching -- same convention as
# test-guard-git-push.sh and test-guard-destructive-git.sh.
HOOK="$SCRIPT_DIR/../../hooks/guard-gh-write.sh"
LIB="$SCRIPT_DIR/../lib/push-grant-lib.sh"

PASSED=0
FAILED=0

for f in "$HOOK" "$LIB"; do
  if [ ! -f "$f" ]; then
    echo "ERROR: expected file at $f" >&2
    exit 1
  fi
done

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required and is not on PATH" >&2
  exit 1
fi

common_test_workdir_init

export PUSH_GRANT_KEY_PATH="${WORKDIR}/push-grant.key"
export PUSH_GRANT_DIR="specs/.push-grant"

# make_repo -- a throwaway git repo with an origin remote resolving to acme/widgets, so the
# hook's own origin-URL repo-slug fallback (used whenever a case omits --repo) is exercised
# identically to production. Echoes the repo path.
make_repo() {
  local d
  d="$(mktemp -d -p "$WORKDIR")"
  git init -q "$d"
  git -C "$d" config user.email "test@example.com"
  git -C "$d" config user.name "Test Suite"
  git -C "$d" remote add origin "git@github.com:acme/widgets.git"
  echo "line one" > "${d}/tracked.txt"
  git -C "$d" add tracked.txt
  git -C "$d" commit -q -m "initial commit"
  echo "$d"
}

# mint_gh_grant_in <repo> <action_class> <remote> <ref> <force>
# Mints a grant bound to <repo>'s current HEAD, using push-grant-lib.sh's uniform non-push_branch
# binding (local HEAD at mint time) -- the SAME binding guard-gh-write.sh's own consume path
# relies on for every one of these classes.
mint_gh_grant_in() {
  local repo="$1" action="$2" remote="$3" ref="$4" force="$5" sha
  (
    cd "$repo" || exit 1
    # shellcheck source=../lib/push-grant-lib.sh
    source "$LIB"
    pg_grant_revoke
    sha="$(git rev-parse HEAD)"
    pg_grant_mint "$action" "$remote" "$ref" "$force" "$sha" "test grant" "please" >/dev/null 2>&1
  )
}

grant_count_in() {
  find "${1}/specs/.push-grant" -maxdepth 1 -name "grant-*.kv" -type f 2>/dev/null | wc -l | tr -d ' '
}

# run_hook_in <repo> <command> -- echoes exit code.
run_hook_in() {
  local repo="$1" cmd="$2"
  ( cd "$repo" && jq -n --arg c "$cmd" '{tool_name:"Bash", tool_input: {command: $c}}' | bash "$HOOK" ) \
    >/dev/null 2>/dev/null
  echo $?
}

run_hook_in_err() {
  local repo="$1" cmd="$2"
  # shellcheck disable=SC2069  # deliberate stdout/stderr swap idiom: 2>&1 duplicates stderr
  # onto the ORIGINAL stdout (this function's own command-substitution capture) before the
  # following >/dev/null redirects stdout itself away -- the intentional order, not a mistake.
  ( cd "$repo" && jq -n --arg c "$cmd" '{tool_name:"Bash", tool_input: {command: $c}}' | bash "$HOOK" ) \
    2>&1 >/dev/null
}

# =====================================================================
# Fixture self-check
# =====================================================================
self_repo="$(make_repo)"
self_origin="$(git -C "$self_repo" remote get-url origin)"
rm -rf "$self_repo"
[ "$self_origin" = "git@github.com:acme/widgets.git" ] \
  && common_test_pass "fixture self-check: origin remote resolves to acme/widgets" \
  || common_test_fail "fixture self-check: expected acme/widgets origin, got $self_origin"

# =====================================================================
# Read-only gh commands pass through untouched, regardless of any live grant.
# =====================================================================
repo="$(make_repo)"
code="$(run_hook_in "$repo" "gh pr view 42 --repo acme/widgets")"
rm -rf "$repo"
[ "$code" -eq 0 ] && common_test_pass "read-only: gh pr view passes through (exit 0)" \
  || common_test_fail "read-only: expected exit 0, got $code"

repo="$(make_repo)"
code="$(run_hook_in "$repo" "gh pr list --repo acme/widgets")"
rm -rf "$repo"
[ "$code" -eq 0 ] && common_test_pass "read-only: gh pr list passes through (exit 0)" \
  || common_test_fail "read-only: expected exit 0, got $code"

# =====================================================================
# Responsibility A regression: gh_review already reaches 'approve' (no new class needed) --
# recorded as a measured fact during this phase's own scoping.
# =====================================================================
repo="$(make_repo)"
mint_gh_grant_in "$repo" gh_review acme/widgets 42 0
code="$(run_hook_in "$repo" "gh pr review 42 --repo acme/widgets --approve")"
remaining="$(grant_count_in "$repo")"
rm -rf "$repo"
if [ "$code" -eq 0 ] && [ "$remaining" -eq 0 ]; then
  common_test_pass "gh_review reaches approve: 'gh pr review --approve' is consumed by the existing gh_review class"
else
  common_test_fail "gh_review reaches approve: expected exit=0 remaining=0, got exit=$code remaining=$remaining"
fi

# =====================================================================
# Responsibility B is unaffected by any live grant of the new classes -- checked first, no
# grant lookup at all.
# =====================================================================
repo="$(make_repo)"
mint_gh_grant_in "$repo" merge acme/widgets 42 merge
code="$(run_hook_in "$repo" "gh api -X PATCH repos/acme/widgets/pulls/comments/55")"
remaining="$(grant_count_in "$repo")"
rm -rf "$repo"
if [ "$code" -eq 2 ] && [ "$remaining" -eq 1 ]; then
  common_test_pass "Responsibility B: mutation of a published comment stays blocked with a live merge grant present, grant left unconsumed"
else
  common_test_fail "Responsibility B: expected exit=2 and grant left live, got exit=$code remaining=$remaining"
fi

# =====================================================================
# merge class
# =====================================================================

# (1) a matching merge grant allows exactly one 'gh pr merge' and is consumed.
repo="$(make_repo)"
mint_gh_grant_in "$repo" merge acme/widgets 42 merge
code="$(run_hook_in "$repo" "gh pr merge 42 --repo acme/widgets")"
remaining="$(grant_count_in "$repo")"
rm -rf "$repo"
if [ "$code" -eq 0 ] && [ "$remaining" -eq 0 ]; then
  common_test_pass "merge: a matching grant allows 'gh pr merge' once and is consumed"
else
  common_test_fail "merge: expected exit=0 remaining=0, got exit=$code remaining=$remaining"
fi

# (2) --repo omitted resolves via origin's own URL, matching the mint's own fallback.
repo="$(make_repo)"
mint_gh_grant_in "$repo" merge acme/widgets 42 merge
code="$(run_hook_in "$repo" "gh pr merge 42")"
rm -rf "$repo"
[ "$code" -eq 0 ] && common_test_pass "merge: --repo omitted resolves via origin's URL" \
  || common_test_fail "merge: expected exit=0 with --repo omitted, got $code"

# (3) a DIFFERENT merge method does not match -- byte-for-byte on the FORCE/method field.
repo="$(make_repo)"
mint_gh_grant_in "$repo" merge acme/widgets 42 squash
code="$(run_hook_in "$repo" "gh pr merge 42 --repo acme/widgets --rebase")"
remaining="$(grant_count_in "$repo")"
rm -rf "$repo"
if [ "$code" -eq 2 ] && [ "$remaining" -eq 1 ]; then
  common_test_pass "merge: a grant minted for --squash does not authorize --rebase; still blocked, grant left live"
else
  common_test_fail "merge: expected exit=2 and grant left live, got exit=$code remaining=$remaining"
fi

# (4) DONE WHEN: a merge grant refuses once the local HEAD moves between mint and consume.
repo="$(make_repo)"
mint_gh_grant_in "$repo" merge acme/widgets 42 merge
echo "line two" >> "${repo}/tracked.txt"
git -C "$repo" add tracked.txt
git -C "$repo" commit -q -m "advance head"
code="$(run_hook_in "$repo" "gh pr merge 42 --repo acme/widgets")"
rm -rf "$repo"
[ "$code" -eq 2 ] && common_test_pass "DONE WHEN: a merge grant refuses once the local HEAD moved since mint" \
  || common_test_fail "merge: expected exit=2 after HEAD moved, got $code"

# (5) unresolvable number refuses (fail-closed) rather than guessing.
repo="$(make_repo)"
mint_gh_grant_in "$repo" merge acme/widgets 42 merge
code="$(run_hook_in "$repo" "gh pr merge --repo acme/widgets")"
rm -rf "$repo"
[ "$code" -eq 2 ] && common_test_pass "merge: an unresolvable PR number refuses (fail-closed)" \
  || common_test_fail "merge: expected exit=2 for unresolvable number, got $code"

# =====================================================================
# --admin: the live eligibility check is NEVER satisfied by a mint-time request alone, and
# fails closed when it cannot resolve live state (this test host has no authenticated `gh`
# session for acme/widgets -- the correct, intended refusal for an unresolvable check, not a
# workaround). The grant is left UNCONSUMED on this path, so a retry without --admin succeeds.
# =====================================================================
repo="$(make_repo)"
mint_gh_grant_in "$repo" merge acme/widgets 42 merge
admin_err="$(run_hook_in_err "$repo" "gh pr merge 42 --repo acme/widgets --admin")"
admin_code="$(run_hook_in "$repo" "gh pr merge 42 --repo acme/widgets --admin")"
remaining="$(grant_count_in "$repo")"
retry_code="$(run_hook_in "$repo" "gh pr merge 42 --repo acme/widgets")"
rm -rf "$repo"
if [ "$admin_code" -eq 2 ] && [ "$remaining" -eq 1 ] && [ "$retry_code" -eq 0 ] \
  && printf '%s' "$admin_err" | grep -qi "eligibility check"; then
  common_test_pass "--admin: fails closed when the live eligibility check cannot resolve live state; grant left live; retry without --admin succeeds"
else
  common_test_fail "--admin: expected admin_code=2 remaining=1 retry_code=0, got admin_code=$admin_code remaining=$remaining retry_code=$retry_code"
fi

# =====================================================================
# base_retarget class
# =====================================================================

# (1) a matching retarget grant allows exactly one 'gh pr edit --base' and is consumed.
repo="$(make_repo)"
mint_gh_grant_in "$repo" base_retarget acme/widgets "42:develop" 0
code="$(run_hook_in "$repo" "gh pr edit 42 --base develop --repo acme/widgets")"
remaining="$(grant_count_in "$repo")"
rm -rf "$repo"
if [ "$code" -eq 0 ] && [ "$remaining" -eq 0 ]; then
  common_test_pass "base_retarget: a matching grant allows 'gh pr edit --base' once and is consumed"
else
  common_test_fail "base_retarget: expected exit=0 remaining=0, got exit=$code remaining=$remaining"
fi

# (2) a DIFFERENT target base branch does not match.
repo="$(make_repo)"
mint_gh_grant_in "$repo" base_retarget acme/widgets "42:develop" 0
code="$(run_hook_in "$repo" "gh pr edit 42 --base main --repo acme/widgets")"
remaining="$(grant_count_in "$repo")"
rm -rf "$repo"
if [ "$code" -eq 2 ] && [ "$remaining" -eq 1 ]; then
  common_test_pass "base_retarget: a grant minted for 'develop' does not authorize retargeting to 'main'"
else
  common_test_fail "base_retarget: expected exit=2 and grant left live, got exit=$code remaining=$remaining"
fi

# =====================================================================
# delete_merged_branch class
# =====================================================================

repo="$(make_repo)"
mint_gh_grant_in "$repo" delete_merged_branch acme/widgets feature-old 0
code="$(run_hook_in "$repo" "gh api -X DELETE repos/acme/widgets/git/refs/heads/feature-old")"
remaining="$(grant_count_in "$repo")"
rm -rf "$repo"
if [ "$code" -eq 0 ] && [ "$remaining" -eq 0 ]; then
  common_test_pass "delete_merged_branch: a matching grant allows the DELETE and is consumed"
else
  common_test_fail "delete_merged_branch: expected exit=0 remaining=0, got exit=$code remaining=$remaining"
fi

repo="$(make_repo)"
mint_gh_grant_in "$repo" delete_merged_branch acme/widgets feature-old 0
code="$(run_hook_in "$repo" "gh api -X DELETE repos/acme/widgets/git/refs/heads/feature-new")"
remaining="$(grant_count_in "$repo")"
rm -rf "$repo"
if [ "$code" -eq 2 ] && [ "$remaining" -eq 1 ]; then
  common_test_pass "delete_merged_branch: a grant minted for a different branch name does not authorize this one"
else
  common_test_fail "delete_merged_branch: expected exit=2 and grant left live, got exit=$code remaining=$remaining"
fi

# =====================================================================
# close_without_merging class
# =====================================================================

repo="$(make_repo)"
mint_gh_grant_in "$repo" close_without_merging acme/widgets 99 0
code="$(run_hook_in "$repo" "gh pr close 99 --repo acme/widgets")"
remaining="$(grant_count_in "$repo")"
rm -rf "$repo"
if [ "$code" -eq 0 ] && [ "$remaining" -eq 0 ]; then
  common_test_pass "close_without_merging: a matching grant allows 'gh pr close' once and is consumed"
else
  common_test_fail "close_without_merging: expected exit=0 remaining=0, got exit=$code remaining=$remaining"
fi

repo="$(make_repo)"
code="$(run_hook_in "$repo" "gh pr close 100 --repo acme/widgets")"
rm -rf "$repo"
[ "$code" -eq 2 ] && common_test_pass "close_without_merging: no grant at all refuses" \
  || common_test_fail "close_without_merging: expected exit=2 with no grant, got $code"

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
