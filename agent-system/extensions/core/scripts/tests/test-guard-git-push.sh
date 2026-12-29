#!/usr/bin/env bash
# test-guard-git-push.sh - Fixture-driven regression suite for guard-git-push.sh (the push
# guard + tamper guard) and scripts/git-push-granted.sh (the sanctioned wrapper).
#
# Follows the core shell-test convention in context/standards/shell-script-testing.md and the
# fixture style of test-guard-destructive-git.sh: pass()/fail()/info() helpers, PASSED/FAILED
# integer counters, mktemp -d workdirs with trap EXIT cleanup, exit 0 on all-pass and exit 1 on
# any-fail. The hook and wrapper are driven as real subprocesses with synthetic PreToolUse
# payloads / explicit CLI args; neither is instrumented or modified for testability.
#
# CRITICAL environmental requirement: PUSH_GRANT_KEY_PATH is overridden to a scratch location
# under this suite's own WORKDIR for every invocation below -- this suite NEVER touches the
# real ${XDG_STATE_HOME:-$HOME/.local/state}/claude-agent-system/push-grant.key. Every fixture
# repo gets its own specs/.push-grant/ (cwd-relative, per push-grant-lib.sh's contract), so
# grant files never cross between fixtures; only the HMAC key is shared across this suite's
# fixtures, which is harmless (it is a scratch key, discarded with WORKDIR). PG_EXPIRY_WINDOW is
# also unset below: push-grant-lib.sh reads it as "${PG_EXPIRY_WINDOW:-600}", and a session-wide
# override (this machine exports 1800 via settings.json) would make the "expired grant" fixture's
# hardcoded 700s offset still fall inside the freshness window, passing vacuously.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
# Resolves to agent-system/extensions/core/{hooks,scripts}/ in source-store mode and to
# .claude/{hooks,scripts}/ in deployed mode, with no branching -- same convention as
# test-guard-destructive-git.sh.
HOOK="$SCRIPT_DIR/../../hooks/guard-git-push.sh"
WRAPPER="$SCRIPT_DIR/../../scripts/git-push-granted.sh"
LIB="$SCRIPT_DIR/../../scripts/lib/push-grant-lib.sh"

PASSED=0
FAILED=0


for f in "$HOOK" "$WRAPPER" "$LIB"; do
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
unset PG_EXPIRY_WINDOW

# make_push_fixture
# Creates a repo + bare remote pair under a fresh mktemp -d directory. The repo's
# init.defaultBranch is explicitly set to "master" (deterministic tier-2 resolution, never the
# fail-closed catch-all) and HEAD is left on "feature-x" (a genuinely non-default branch) so no
# later default-branch-exclusion case passes vacuously. Echoes the repo path.
make_push_fixture() {
  local base repo bare
  base="$(mktemp -d -p "$WORKDIR")"
  repo="${base}/repo"
  bare="${base}/bare.git"
  git init -q --bare "$bare"
  git init -q "$repo"
  git -C "$repo" config user.email "test@example.com"
  git -C "$repo" config user.name "Test Suite"
  git -C "$repo" config init.defaultBranch master
  echo "line one" > "${repo}/tracked.txt"
  git -C "$repo" add tracked.txt
  git -C "$repo" commit -q -m "initial commit"
  git -C "$repo" remote add origin "$bare"
  git -C "$repo" checkout -q -b feature-x
  echo "$repo"
}

# mint_grant_in <repo> <action_class> <remote> <ref> <force> <request> <mint_source>
# Sources push-grant-lib.sh with cwd set to <repo> and mints exactly one grant, bound to the
# commit of the ref it names: for push_branch, the resolved commit of refs/heads/<ref> -- or no
# mint at all when that ref does not resolve, mirroring please-grant.sh's own fail-closed
# refusal; for every other action class, that repo's current HEAD. Revokes any pre-existing
# grant first (at-most-one-live convention).
mint_grant_in() {
  local repo="$1" action="$2" remote="$3" ref="$4" force="$5" request="$6" mint_source="$7" sha
  (
    cd "$repo" || exit 1
    # shellcheck source=../lib/push-grant-lib.sh
    source "$LIB"
    pg_grant_revoke
    # push_slice_stack resolves identically to push_branch -- the landing line's own LIVE
    # refs/heads/<ref> tip, never HEAD (see push-grant-lib.sh's PG_ACTION_CLASSES per-class
    # binding table).
    if [ "$action" = "push_branch" ] || [ "$action" = "push_slice_stack" ]; then
      sha="$(git rev-parse --verify --quiet "refs/heads/${ref}" 2>/dev/null)" || sha=""
    else
      sha="$(git rev-parse HEAD 2>/dev/null)" || sha=""
    fi
    [ -n "$sha" ] || exit 0
    pg_grant_mint "$action" "$remote" "$ref" "$force" "$sha" "$request" "$mint_source" >/dev/null 2>&1
  )
}

# mint_grant_in_target <repo> <action_class> <remote> <ref> <force> <request> <mint_source> \
#   <target_repo> -- same as mint_grant_in, but mints with an explicit TARGET_REPO (resolved
# HEAD_SHA against <target_repo> via `git -C`, mirroring please-grant.sh's own binding).
mint_grant_in_target() {
  local repo="$1" action="$2" remote="$3" ref="$4" force="$5" request="$6" mint_source="$7" target_repo="$8" sha
  (
    cd "$repo" || exit 1
    # shellcheck source=../lib/push-grant-lib.sh
    source "$LIB"
    pg_grant_revoke
    if [ "$action" = "push_branch" ]; then
      sha="$(git -C "$target_repo" rev-parse --verify --quiet "refs/heads/${ref}" 2>/dev/null)" || sha=""
    else
      sha="$(git -C "$target_repo" rev-parse HEAD 2>/dev/null)" || sha=""
    fi
    [ -n "$sha" ] || exit 0
    pg_grant_mint "$action" "$remote" "$ref" "$force" "$sha" "$request" "$mint_source" "$target_repo" >/dev/null 2>&1
  )
}

# make_nested_fixture [same_sha] -- creates an OUTER push fixture (via make_push_fixture --
# origin remote, feature-x checked out) and an INNER git repository nested inside it under
# .lake/packages/veil (mirroring a vendored dependency checkout), with its own bare remote and
# a branch of the SAME name (feature-x). When same_sha=1, the inner repository's feature-x is
# made to resolve to the EXACT same commit SHA as the outer's (fetched by object transfer, so
# it is literally the same commit object, not merely an equal-looking one) -- the
# indistinguishable-by-SHA-alone hazard the plan names explicitly. Echoes two lines: the outer
# repo path, then the inner repo path.
make_nested_fixture() {
  local same_sha="${1:-0}" outer inner inner_bare_base inner_bare same_commit
  outer="$(make_push_fixture)"
  inner="${outer}/.lake/packages/veil"
  mkdir -p "$inner"
  inner_bare_base="$(mktemp -d -p "$WORKDIR")"
  inner_bare="${inner_bare_base}/inner-bare.git"
  git init -q --bare "$inner_bare"
  git init -q "$inner"
  git -C "$inner" config user.email "test@example.com"
  git -C "$inner" config user.name "Test Suite"
  git -C "$inner" remote add origin "$inner_bare"
  if [ "$same_sha" = "1" ]; then
    git -C "$inner" fetch -q "$outer" "feature-x:refs/heads/__outer_copy__" 2>/dev/null
    same_commit="$(git -C "$inner" rev-parse refs/heads/__outer_copy__)"
    git -C "$inner" update-ref refs/heads/feature-x "$same_commit"
    git -C "$inner" branch -D __outer_copy__ >/dev/null 2>&1
    git -C "$inner" checkout -q feature-x
  else
    echo "inner line one" > "${inner}/inner-tracked.txt"
    git -C "$inner" add inner-tracked.txt
    git -C "$inner" commit -q -m "inner initial commit"
    git -C "$inner" branch -f feature-x >/dev/null 2>&1
    git -C "$inner" checkout -q feature-x
  fi
  echo "$outer"
  echo "$inner"
}

# make_plumbing_branch <repo> <name> -- creates refs/heads/<name> at a brand-new commit
# (parented on the repo's current HEAD, same tree), using plumbing only (commit-tree +
# update-ref) so the branch is NEVER checked out -- the same shape a plumbing-built ref (e.g.
# /slice's own update-ref-only construction) takes. feature-x stays the checked-out branch
# throughout. Echoes the new commit's SHA.
make_plumbing_branch() {
  local repo="$1" name="$2" tree parent commit
  parent="$(git -C "$repo" rev-parse HEAD)"
  tree="$(git -C "$repo" rev-parse "HEAD^{tree}")"
  commit="$(GIT_AUTHOR_NAME="Test Suite" GIT_AUTHOR_EMAIL="test@example.com" \
            GIT_COMMITTER_NAME="Test Suite" GIT_COMMITTER_EMAIL="test@example.com" \
            git -C "$repo" commit-tree "$tree" -p "$parent" -m "plumbing: create $name")"
  git -C "$repo" update-ref "refs/heads/${name}" "$commit"
  echo "$commit"
}

# advance_plumbing_branch <repo> <name> -- advances an existing plumbing branch to ANOTHER new
# commit parented on its own current tip (never on HEAD), still without checkout -- models the
# granted ref itself being rebuilt between mint and push. Echoes the new commit's SHA.
advance_plumbing_branch() {
  local repo="$1" name="$2" tree parent commit
  parent="$(git -C "$repo" rev-parse "refs/heads/${name}")"
  tree="$(git -C "$repo" rev-parse "refs/heads/${name}^{tree}")"
  commit="$(GIT_AUTHOR_NAME="Test Suite" GIT_AUTHOR_EMAIL="test@example.com" \
            GIT_COMMITTER_NAME="Test Suite" GIT_COMMITTER_EMAIL="test@example.com" \
            git -C "$repo" commit-tree "$tree" -p "$parent" -m "plumbing: advance $name")"
  git -C "$repo" update-ref "refs/heads/${name}" "$commit"
  echo "$commit"
}

# run_hook_in <repo> <command> -- echoes exit code
run_hook_in() {
  local repo="$1" cmd="$2" code
  ( cd "$repo" && jq -n --arg c "$cmd" '{tool_name:"Bash", tool_input: {command: $c}}' | bash "$HOOK" ) \
    >/dev/null 2>/dev/null
  code=$?
  echo "$code"
}

# run_hook_write_in <repo> <file_path> -- echoes exit code, for the tamper-guard Write/Edit path
run_hook_write_in() {
  local repo="$1" fp="$2" code
  ( cd "$repo" && jq -n --arg fp "$fp" '{tool_name:"Write", tool_input: {file_path: $fp}}' | bash "$HOOK" ) \
    >/dev/null 2>/dev/null
  code=$?
  echo "$code"
}

grant_count_in() {
  local repo="$1"
  find "${repo}/specs/.push-grant" -maxdepth 1 -name "grant-*.kv" -type f 2>/dev/null | wc -l | tr -d ' '
}

COMMON_LIB_SRC="$SCRIPT_DIR/../lib/common.sh"
DEPLOY_GUARD_SRC="$SCRIPT_DIR/../deploy-root-guard.sh"

# deployify <repo> -- gives <repo> a minimal .claude/scripts/{,lib/} tree so git-push-granted.sh
# (which, like git-commit-scoped.sh, refuses via deploy-root-guard.sh to run from the source
# store directly) can be invoked as "bash .claude/scripts/git-push-granted.sh" from inside
# <repo>, mirroring test-subagent-postflight-marker.sh's own fixture style. events-append.sh is
# included too, so the audit-trail assertion below is real, not a non-fatal no-op warning.
deployify() {
  local repo="$1"
  mkdir -p "${repo}/.claude/scripts/lib"
  cp "$WRAPPER" "${repo}/.claude/scripts/git-push-granted.sh"
  cp "$LIB" "${repo}/.claude/scripts/lib/push-grant-lib.sh"
  cp "$COMMON_LIB_SRC" "${repo}/.claude/scripts/lib/common.sh"
  cp "$DEPLOY_GUARD_SRC" "${repo}/.claude/scripts/deploy-root-guard.sh"
  cp "$SCRIPT_DIR/../events-append.sh" "${repo}/.claude/scripts/events-append.sh"
  chmod +x "${repo}/.claude/scripts/git-push-granted.sh" "${repo}/.claude/scripts/events-append.sh"
}

# =====================================================================
# Fixture self-check (MUST run first)
# =====================================================================
self_repo="$(make_push_fixture)"
self_branch="$(git -C "$self_repo" rev-parse --abbrev-ref HEAD)"
self_remote="$(git -C "$self_repo" remote get-url origin 2>/dev/null)"
if [ "$self_branch" = "feature-x" ] && [ -n "$self_remote" ]; then
  common_test_pass "fixture self-check: repo has a bare 'origin' remote and a non-default working branch ($self_branch)"
else
  common_test_fail "fixture self-check: expected branch=feature-x with an origin remote, got branch='$self_branch' remote='$self_remote'"
fi
rm -rf "$self_repo"

# =====================================================================
# Items 1-2: bare git push, no grant -> blocked, naming the sanctioned path
# =====================================================================
for cmd in \
  "git push origin feature-x" \
  "git push -u origin feature-x" \
  "git push --set-upstream origin feature-x" \
  "git push" \
  "git push origin HEAD" \
  "git push origin feature-x:feature-x" \
  ; do
  repo="$(make_push_fixture)"
  code="$(run_hook_in "$repo" "$cmd")"
  err="$( ( cd "$repo" && jq -n --arg c "$cmd" '{tool_name:"Bash", tool_input: {command: $c}}' | bash "$HOOK" ) 2>&1 >/dev/null )"
  rm -rf "$repo"
  if [ "$code" -eq 2 ]; then
    common_test_pass "no-grant block: '$cmd' blocked (exit 2)"
  else
    common_test_fail "no-grant block: '$cmd' expected exit 2, got $code"
  fi
  case "$err" in
    *"/please"*"git-push-granted.sh"*) common_test_pass "no-grant block: '$cmd' stderr names /please and the wrapper" ;;
    *) common_test_fail "no-grant block: '$cmd' stderr did not name /please and the wrapper -- got: $err" ;;
  esac
done

# =====================================================================
# Item 8: unchanged default -- a non-push git command is untouched
# =====================================================================
repo="$(make_push_fixture)"
code="$(run_hook_in "$repo" "git status")"
rm -rf "$repo"
if [ "$code" -eq 0 ]; then
  common_test_pass "unchanged-default: 'git status' (non-push) passes through (exit 0)"
else
  common_test_fail "unchanged-default: 'git status' expected exit 0, got $code"
fi

# =====================================================================
# Item 3: invalidation cases, one per predicate
# =====================================================================

# expired (TIMESTAMP 700s old -- chosen to exceed push-grant-lib.sh's 600s default; this
# comparison is only meaningful because the header above unsets PG_EXPIRY_WINDOW, so a future
# default increase past 700 would silently reintroduce a still-fresh "expired" fixture)
repo="$(make_push_fixture)"
mint_grant_in "$repo" push_branch origin feature-x 0 "x" please
grant_file="$(find "${repo}/specs/.push-grant" -maxdepth 1 -name 'grant-*.kv' | head -n1)"
sed -i "s/^TIMESTAMP=.*/TIMESTAMP=$(( $(date -u +%s) - 700 ))/" "$grant_file"
python3 - "$grant_file" "$PUSH_GRANT_KEY_PATH" <<'PYEOF'
import sys, hmac, hashlib
path, keypath = sys.argv[1], sys.argv[2]
lines = open(path).read().splitlines(keepends=True)
body = b"".join(l.encode() for l in lines if not l.startswith("HMAC="))
key = open(keypath, "rb").read()
digest = hmac.new(key, body, hashlib.sha256).hexdigest()
with open(path, "w") as f:
    for l in lines:
        if not l.startswith("HMAC="):
            f.write(l)
    f.write(f"HMAC={digest}\n")
PYEOF
code="$(run_hook_in "$repo" "git push origin feature-x")"
rm -rf "$repo"
[ "$code" -eq 2 ] && common_test_pass "invalidation: expired grant (700s old) blocked" || common_test_fail "invalidation: expired grant expected exit 2, got $code"

# wrong branch -- "other-branch" never exists as a real git branch in this fixture, so since
# the ref-bound mint change this now mints NOTHING AT ALL (fail-closed at mint time, the same
# mechanism the dedicated fail-closed case below pins), not merely a wrong-REF-field grant; the
# observable outcome (blocked) is unchanged.
repo="$(make_push_fixture)"
mint_grant_in "$repo" push_branch origin other-branch 0 "x" please
code="$(run_hook_in "$repo" "git push origin feature-x")"
rm -rf "$repo"
[ "$code" -eq 2 ] && common_test_pass "invalidation: wrong branch blocked" || common_test_fail "invalidation: wrong branch expected exit 2, got $code"

# wrong remote
repo="$(make_push_fixture)"
mint_grant_in "$repo" push_branch upstream feature-x 0 "x" please
code="$(run_hook_in "$repo" "git push origin feature-x")"
rm -rf "$repo"
[ "$code" -eq 2 ] && common_test_pass "invalidation: wrong remote blocked" || common_test_fail "invalidation: wrong remote expected exit 2, got $code"

# HEAD moved since mint -- the checked-out-branch regression case the plan names explicitly:
# a grant for the checked-out branch must still be killed by a commit on HEAD inside the
# window, exactly as before the ref-bound mint/match change (refs/heads/feature-x IS what HEAD
# resolves to while feature-x is checked out, so this case continues to exercise the identical
# regression under the new code).
repo="$(make_push_fixture)"
mint_grant_in "$repo" push_branch origin feature-x 0 "x" please
echo more >> "${repo}/tracked.txt"
git -C "$repo" add tracked.txt
git -C "$repo" commit -q -m "moved HEAD"
code="$(run_hook_in "$repo" "git push origin feature-x")"
rm -rf "$repo"
[ "$code" -eq 2 ] && common_test_pass "invalidation: HEAD moved since mint blocked" || common_test_fail "invalidation: HEAD moved expected exit 2, got $code"

# =====================================================================
# Ref-bound grant cases: a push_branch grant for a ref other than the checked-out branch
# (the plumbing-built-ref case /slice's own update-ref-only construction produces) binds to,
# and is matched against, that ref's own commit -- never HEAD.
# =====================================================================

# survival: an unrelated commit on the checked-out branch does not kill a grant bound to a
# different, non-checked-out ref
repo="$(make_push_fixture)"
make_plumbing_branch "$repo" slice-a >/dev/null
mint_grant_in "$repo" push_branch origin slice-a 0 "x" please
echo more >> "${repo}/tracked.txt"
git -C "$repo" add tracked.txt
git -C "$repo" commit -q -m "unrelated commit on feature-x"
code="$(run_hook_in "$repo" "git push origin slice-a")"
remaining="$(grant_count_in "$repo")"
rm -rf "$repo"
if [ "$code" -eq 0 ] && [ "$remaining" -eq 0 ]; then
  common_test_pass "ref-bound: grant for a non-checked-out ref survives an unrelated commit on the checked-out branch, consumed on push"
else
  common_test_fail "ref-bound survival: expected exit 0 + grant consumed, got exit=$code remaining=$remaining"
fi

# refusal: the granted ref itself moving after mint invalidates the grant
repo="$(make_push_fixture)"
make_plumbing_branch "$repo" slice-b >/dev/null
mint_grant_in "$repo" push_branch origin slice-b 0 "x" please
advance_plumbing_branch "$repo" slice-b >/dev/null
code="$(run_hook_in "$repo" "git push origin slice-b")"
remaining="$(grant_count_in "$repo")"
rm -rf "$repo"
if [ "$code" -eq 2 ] && [ "$remaining" -eq 1 ]; then
  common_test_pass "ref-bound: grant is refused once the granted ref itself moves after mint"
else
  common_test_fail "ref-bound ref-moved refusal: expected exit 2 + grant untouched, got exit=$code remaining=$remaining"
fi

# fail-closed: a push_branch grant whose REF does not resolve under refs/heads/ -- including
# the literal sentinel "HEAD" a detached-HEAD derivation in guard-git-push.sh can produce --
# mints nothing at all, so the subsequent push is blocked for having no live grant.
repo="$(make_push_fixture)"
mint_grant_in "$repo" push_branch origin HEAD 0 "x" please
mint_count="$(grant_count_in "$repo")"
code="$(run_hook_in "$repo" "git push origin feature-x")"
rm -rf "$repo"
if [ "$mint_count" -eq 0 ] && [ "$code" -eq 2 ]; then
  common_test_pass "ref-bound: fail-closed -- a push_branch grant whose REF (HEAD) does not resolve under refs/heads/ mints nothing; push is blocked"
else
  common_test_fail "ref-bound fail-closed: expected mint_count=0 and push blocked, got mint_count=$mint_count code=$code"
fi

# force-vs-non-force mismatch (grant is non-force, request is --force-with-lease)
repo="$(make_push_fixture)"
mint_grant_in "$repo" push_branch origin feature-x 0 "x" please
code="$(run_hook_in "$repo" "git push origin feature-x --force-with-lease")"
rm -rf "$repo"
[ "$code" -eq 2 ] && common_test_pass "invalidation: force-vs-non-force mismatch blocked" || common_test_fail "invalidation: force mismatch expected exit 2, got $code"

# already-consumed
repo="$(make_push_fixture)"
mint_grant_in "$repo" push_branch origin feature-x 0 "x" please
first_code="$(run_hook_in "$repo" "git push origin feature-x")"
second_code="$(run_hook_in "$repo" "git push origin feature-x")"
rm -rf "$repo"
if [ "$first_code" -eq 0 ] && [ "$second_code" -eq 2 ]; then
  common_test_pass "invalidation: already-consumed grant blocked on second attempt"
else
  common_test_fail "invalidation: already-consumed expected first=0 second=2, got first=$first_code second=$second_code"
fi

# =====================================================================
# Item 4: categorical exclusions, each WITH an otherwise-valid grant present
# =====================================================================

assert_excluded_with_grant() {
  local label="$1" grant_ref="$2" grant_force="$3" cmd="$4" repo code remaining
  repo="$(make_push_fixture)"
  mint_grant_in "$repo" push_branch origin "$grant_ref" "$grant_force" "x" please
  code="$(run_hook_in "$repo" "$cmd")"
  remaining="$(grant_count_in "$repo")"
  rm -rf "$repo"
  if [ "$code" -eq 2 ] && [ "$remaining" -eq 1 ]; then
    common_test_pass "$label: excluded (exit 2), grant left unconsumed"
  else
    common_test_fail "$label: expected exit 2 with grant untouched, got exit=$code remaining-grants=$remaining"
  fi
}

assert_excluded_with_grant "exclusion: bare --force" feature-x 0 "git push --force origin feature-x"
assert_excluded_with_grant "exclusion: --force-with-lease on default branch" master lease "git push origin master --force-with-lease"
assert_excluded_with_grant "exclusion: --mirror" feature-x 0 "git push --mirror origin"
assert_excluded_with_grant "exclusion: --all" feature-x 0 "git push origin --all"
assert_excluded_with_grant "exclusion: --tags" feature-x 0 "git push origin --tags"
assert_excluded_with_grant "exclusion: --delete" feature-x 0 "git push origin --delete feature-x"
assert_excluded_with_grant "exclusion: :ref deletion refspec" feature-x 0 "git push origin :feature-x"
assert_excluded_with_grant "exclusion: two refspecs" feature-x 0 "git push origin feature-x other-branch"

# =====================================================================
# Item 4b: a DECORATED push reaches grant lookup instead of tripping the
# never-grantable multi-refspec exclusion.
#
# The guard's token loop used to classify every non-flag token as a refspec, so an appended
# redirection became a second refspec and `pg_categorical_excluded` refused the push BEFORE any
# grant lookup -- a refusal no grant could rescue. The rows below are the measured table from
# the guard's own token-loop comment, asserted end-to-end.
#
# Deliberately NO grant is minted in any row here: the assertion is that the command reaches
# grant lookup (and is then refused for the ordinary no-grant reason, naming the correctly
# PARSED ref), not that it is authorized. A row that tripped the exclusion instead would carry
# the exclusion's own stderr ("This exclusion applies even with an otherwise-valid grant") and
# would never name a resolved ref. Asserting the grant store stays empty throughout keeps this
# block honest: nothing is minted, matched, or consumed by any row.
# =====================================================================

# assert_reaches_grant_lookup <label> <expected_ref> <cmd>
assert_reaches_grant_lookup() {
  local label="$1" expected_ref="$2" cmd="$3" repo code err grants
  repo="$(make_push_fixture)"
  code="$(run_hook_in "$repo" "$cmd")"
  err="$( ( cd "$repo" && jq -n --arg c "$cmd" '{tool_name:"Bash", tool_input: {command: $c}}' | bash "$HOOK" ) 2>&1 >/dev/null )"
  grants="$(grant_count_in "$repo")"
  rm -rf "$repo"
  if [ "$code" -ne 2 ]; then
    common_test_fail "$label: expected exit 2 (no-grant refusal), got $code"
    return
  fi
  case "$err" in
    *"has no matching grant"*) : ;;
    *)
      common_test_fail "$label: did not reach grant lookup -- stderr was: $err"
      return
      ;;
  esac
  case "$err" in
    *"ref='${expected_ref}'"*) : ;;
    *)
      common_test_fail "$label: refspec mis-parsed, expected ref='${expected_ref}' -- stderr was: $err"
      return
      ;;
  esac
  if [ "$grants" -ne 0 ]; then
    common_test_fail "$label: expected an empty grant store, found $grants grant file(s)"
    return
  fi
  common_test_pass "$label: reached grant lookup with ref='${expected_ref}', exactly one refspec, no grant touched"
}

# Control: the undecorated form, so no decorated row below can pass merely because the
# undecorated baseline was already broken.
assert_reaches_grant_lookup "decorated push (control): bare refspec" feature-x \
  "git push origin feature-x"

# The four rows the new redirection arm actually fixes -- each was a second refspec before it.
assert_reaches_grant_lookup "decorated push: 2>&1" feature-x \
  "git push origin feature-x 2>&1"
assert_reaches_grant_lookup "decorated push: 2>/tmp/e" feature-x \
  "git push origin feature-x 2>/tmp/e"
assert_reaches_grant_lookup "decorated push: >>/tmp/o" feature-x \
  "git push origin feature-x >>/tmp/o"
assert_reaches_grant_lookup "decorated push: >/tmp/o" feature-x \
  "git push origin feature-x >/tmp/o"

# The two rows that were ALREADY correct before the redirection arm existed, and are NOT
# credited to it: the segment extractor truncates the command at the first `;&|`, so `&>` and a
# trailing pipe never reach the token loop at all. Asserted so a future change to the segment
# extractor cannot silently regress them, and labelled so the arm is not credited with a fix it
# did not make.
assert_reaches_grant_lookup "decorated push (pre-existing pass, not fixed by the redirection arm): &>/tmp/o" feature-x \
  "git push origin feature-x &>/tmp/o"
assert_reaches_grant_lookup "decorated push (pre-existing pass, not fixed by the redirection arm): | tee /tmp/l" feature-x \
  "git push origin feature-x | tee /tmp/l"

# The genuine multi-refspec form still REFUSES, decorated or not -- the redirection arm must not
# have widened the exclusion's reach. (The undecorated twin is asserted above as
# "exclusion: two refspecs".)
assert_excluded_with_grant "exclusion: two refspecs, decorated with 2>&1" feature-x 0 \
  "git push origin feature-x other-branch 2>&1"

# =====================================================================
# Item 5: valid-grant success case via the wrapper, against a real fixture remote
# =====================================================================
repo="$(make_push_fixture)"
deployify "$repo"
mint_grant_in "$repo" push_branch origin feature-x 0 "x" please
wrapper_out="$( cd "$repo" && bash .claude/scripts/git-push-granted.sh --remote origin --ref feature-x 2>&1 )"
wrapper_code=$?
remote_sha="$(git -C "$repo" ls-remote origin feature-x 2>/dev/null | cut -f1)"
local_sha="$(git -C "$repo" rev-parse feature-x)"
remaining="$(grant_count_in "$repo")"
tracking_remote="$(git -C "$repo" config --get branch.feature-x.remote 2>/dev/null)"
tracking_merge="$(git -C "$repo" config --get branch.feature-x.merge 2>/dev/null)"
vv_out="$(git -C "$repo" branch -vv)"
# The consume is now BUFFERED, not appended (see push-grant-lib.sh's pg_grant_consume) -- drain
# it via the deployed-shaped library copy `deployify` placed in the fixture, the same copy the
# wrapper itself sourced, before reading the tail of specs/events.jsonl below.
( cd "$repo" && bash -c 'source .claude/scripts/lib/push-grant-lib.sh && pg_audit_flush' ) >/dev/null 2>&1
events_line="$(tail -n1 "${repo}/specs/events.jsonl" 2>/dev/null)"
rm -rf "$repo"
if [ "$wrapper_code" -eq 0 ] && [ "$remote_sha" = "$local_sha" ] && [ "$remaining" -eq 0 ]; then
  common_test_pass "success: wrapper pushed to fixture remote, remote ref moved, grant consumed"
else
  common_test_fail "success: expected wrapper exit 0 + remote moved + grant gone, got exit=$wrapper_code remote_sha=$remote_sha local_sha=$local_sha remaining=$remaining (out: $wrapper_out)"
fi
case "$events_line" in
  *'"push_grant_consumed"'*'"remote":"origin"'*'"ref":"feature-x"'*)
    common_test_pass "success: one push_grant_consumed audit event appended with remote/ref" ;;
  *)
    common_test_fail "success: expected a push_grant_consumed audit line, got: $events_line" ;;
esac
vv_ok=0
case "$vv_out" in
  *'[origin/feature-x]'*) vv_ok=1 ;;
esac
if [ "$tracking_remote" = "origin" ] && [ "$tracking_merge" = "refs/heads/feature-x" ] && [ "$vv_ok" -eq 1 ]; then
  common_test_pass "tracking: first push of a new branch sets branch.feature-x.remote/merge and 'git branch -vv' shows [origin/feature-x]"
else
  common_test_fail "tracking: expected remote=origin merge=refs/heads/feature-x and [origin/feature-x] in -vv, got remote=$tracking_remote merge=$tracking_merge vv=[$vv_out]"
fi

# =====================================================================
# Tracking: a tag pushed through the wrapper's --tag path must set no tracking configuration on
# any branch -- the is_tag guard is untouched by the Phase 1 edit and this pins it directly
# through the wrapper rather than only through the hook's classification path.
# =====================================================================
tag_track_repo="$(make_push_fixture)"
deployify "$tag_track_repo"
git -C "$tag_track_repo" tag -a v2.0.0 -m "release" >/dev/null 2>&1
mint_grant_in "$tag_track_repo" push_tag origin "refs/tags/*" 0 "tag push" tag
tag_track_out="$( cd "$tag_track_repo" && bash .claude/scripts/git-push-granted.sh --remote origin --ref v2.0.0 --tag 2>&1 )"
tag_track_code=$?
feature_remote_after_tag="$(git -C "$tag_track_repo" config --get branch.feature-x.remote 2>/dev/null)"
master_remote_after_tag="$(git -C "$tag_track_repo" config --get branch.master.remote 2>/dev/null)"
rm -rf "$tag_track_repo"
if [ "$tag_track_code" -eq 0 ] && [ -z "$feature_remote_after_tag" ] && [ -z "$master_remote_after_tag" ]; then
  common_test_pass "tracking: a tag push through --tag sets no branch.*.remote/merge tracking config"
else
  common_test_fail "tracking: expected tag push to leave no tracking config, got exit=$tag_track_code feature_remote=$feature_remote_after_tag master_remote=$master_remote_after_tag (out: $tag_track_out)"
fi

# =====================================================================
# Tracking invariance: a --force-with-lease push of an already-tracking branch must leave the
# existing tracking configuration exactly as it was.
# =====================================================================
lease_repo="$(make_push_fixture)"
deployify "$lease_repo"
mint_grant_in "$lease_repo" push_branch origin feature-x 0 "x" please
( cd "$lease_repo" && bash .claude/scripts/git-push-granted.sh --remote origin --ref feature-x ) >/dev/null 2>&1
tracking_remote_before_lease="$(git -C "$lease_repo" config --get branch.feature-x.remote 2>/dev/null)"
tracking_merge_before_lease="$(git -C "$lease_repo" config --get branch.feature-x.merge 2>/dev/null)"
echo "line two" >> "${lease_repo}/tracked.txt"
git -C "$lease_repo" add tracked.txt
git -C "$lease_repo" commit -q -m "follow-up commit for force-with-lease case"
mint_grant_in "$lease_repo" push_branch origin feature-x lease "x" please
lease_out="$( cd "$lease_repo" && bash .claude/scripts/git-push-granted.sh --remote origin --ref feature-x --force-with-lease 2>&1 )"
lease_code=$?
lease_remote_sha="$(git -C "$lease_repo" ls-remote origin feature-x 2>/dev/null | cut -f1)"
lease_local_sha="$(git -C "$lease_repo" rev-parse feature-x)"
tracking_remote_after_lease="$(git -C "$lease_repo" config --get branch.feature-x.remote 2>/dev/null)"
tracking_merge_after_lease="$(git -C "$lease_repo" config --get branch.feature-x.merge 2>/dev/null)"
rm -rf "$lease_repo"
if [ "$lease_code" -eq 0 ] && [ "$lease_remote_sha" = "$lease_local_sha" ] \
  && [ "$tracking_remote_after_lease" = "$tracking_remote_before_lease" ] \
  && [ "$tracking_merge_after_lease" = "$tracking_merge_before_lease" ]; then
  common_test_pass "tracking: --force-with-lease on an already-tracking branch moves the remote ref and leaves tracking config unchanged"
else
  common_test_fail "tracking: expected lease push to move remote and leave tracking unchanged, got exit=$lease_code remote_sha=$lease_remote_sha local_sha=$lease_local_sha before=[$tracking_remote_before_lease/$tracking_merge_before_lease] after=[$tracking_remote_after_lease/$tracking_merge_after_lease] (out: $lease_out)"
fi

# =====================================================================
# Repoint-and-report: a branch already tracking a DIFFERENT ref is repointed to the pushed ref,
# and the wrapper's output names the prior upstream -- the positive-observable form, so this
# case cannot pass by the report line being silently absent.
# =====================================================================
repoint_repo="$(make_push_fixture)"
deployify "$repoint_repo"
git -C "$repoint_repo" branch other-branch master >/dev/null 2>&1
git -C "$repoint_repo" push -q origin other-branch >/dev/null 2>&1
git -C "$repoint_repo" fetch -q origin >/dev/null 2>&1
git -C "$repoint_repo" branch --set-upstream-to=origin/other-branch feature-x >/dev/null 2>&1
mint_grant_in "$repoint_repo" push_branch origin feature-x 0 "x" please
repoint_out="$( cd "$repoint_repo" && bash .claude/scripts/git-push-granted.sh --remote origin --ref feature-x 2>&1 )"
repoint_code=$?
repoint_upstream="$(git -C "$repoint_repo" rev-parse --abbrev-ref --symbolic-full-name "feature-x@{u}" 2>/dev/null)"
rm -rf "$repoint_repo"
case "$repoint_out" in
  *"repointed from tracking origin/other-branch to origin/feature-x"*) repoint_named=1 ;;
  *) repoint_named=0 ;;
esac
if [ "$repoint_code" -eq 0 ] && [ "$repoint_upstream" = "origin/feature-x" ] && [ "$repoint_named" -eq 1 ]; then
  common_test_pass "tracking: a branch already tracking a different ref is repointed to the pushed ref and the repoint is named in the wrapper's output"
else
  common_test_fail "tracking: expected repoint to origin/feature-x with the prior upstream named, got exit=$repoint_code upstream=$repoint_upstream named=$repoint_named (out: $repoint_out)"
fi

# =====================================================================
# Induced tracking failure: when the post-push tracking call itself fails (the remote's fetch
# refspec is removed so refs/remotes/origin/feature-x is never created), the wrapper must still
# exit 0, the remote ref must still have moved, and a warning naming the ref must reach stderr --
# the measured reproduction this plan's own Measured Behaviour table records.
# =====================================================================
fail_repo="$(make_push_fixture)"
deployify "$fail_repo"
git -C "$fail_repo" config --unset-all remote.origin.fetch
mint_grant_in "$fail_repo" push_branch origin feature-x 0 "x" please
fail_err_file="$(mktemp -p "$WORKDIR")"
fail_out="$( cd "$fail_repo" && bash .claude/scripts/git-push-granted.sh --remote origin --ref feature-x 2>"$fail_err_file" )"
fail_code=$?
fail_err="$(cat "$fail_err_file")"
rm -f "$fail_err_file"
fail_remote_sha="$(git -C "$fail_repo" ls-remote origin feature-x 2>/dev/null | cut -f1)"
fail_local_sha="$(git -C "$fail_repo" rev-parse feature-x)"
rm -rf "$fail_repo"
case "$fail_err" in
  *"WARNING"*"feature-x"*"track"*) fail_warning=1 ;;
  *) fail_warning=0 ;;
esac
if [ "$fail_code" -eq 0 ] && [ "$fail_remote_sha" = "$fail_local_sha" ] && [ "$fail_warning" -eq 1 ]; then
  common_test_pass "tracking: a tracking-call failure after a successful push still exits 0, moves the remote ref, and warns on stderr naming the ref"
else
  common_test_fail "tracking: expected exit 0 + remote moved + stderr warning naming feature-x, got exit=$fail_code remote_sha=$fail_remote_sha local_sha=$fail_local_sha err=[$fail_err] out=[$fail_out]"
fi

# =====================================================================
# Regression: consume-side mirror of please-grant's /tag clean-tree pin -- a successful wrapper
# push against a fixture whose specs/events.jsonl is ALREADY COMMITTED must leave the tree
# clean (no sweep commit required), closing the push-then-commit loop described in the
# dispatch's secondary symptom. Flush afterward and confirm the consumed-grant audit record
# still lands.
# =====================================================================
repo="$(make_push_fixture)"
deployify "$repo"
mkdir -p "${repo}/specs"
echo '{}' > "${repo}/specs/events.jsonl"
git -C "$repo" add .claude/scripts/git-push-granted.sh .claude/scripts/lib/push-grant-lib.sh \
  .claude/scripts/lib/common.sh .claude/scripts/deploy-root-guard.sh \
  .claude/scripts/events-append.sh specs/events.jsonl
git -C "$repo" commit -q -m "deployed scaffold with a committed specs/events.jsonl"
mint_grant_in "$repo" push_branch origin feature-x 0 "x" please
wrapper_out2="$( cd "$repo" && bash .claude/scripts/git-push-granted.sh --remote origin --ref feature-x 2>&1 )"
wrapper_code2=$?
porcelain_after2="$(cd "$repo" && git status --porcelain)"
( cd "$repo" && bash -c 'source .claude/scripts/lib/push-grant-lib.sh && pg_audit_flush' ) >/dev/null 2>&1
events_line2="$(tail -n1 "${repo}/specs/events.jsonl" 2>/dev/null)"
rm -rf "$repo"
if [ "$wrapper_code2" -eq 0 ] && [ -z "$porcelain_after2" ]; then
  common_test_pass "regression: wrapper push against a committed specs/events.jsonl leaves git status --porcelain empty (no sweep commit required)"
else
  common_test_fail "regression: expected wrapper exit 0 and a clean tree, got exit=$wrapper_code2 porcelain=[$porcelain_after2] (out: $wrapper_out2)"
fi
case "$events_line2" in
  *'"push_grant_consumed"'*)
    common_test_pass "regression: push_grant_consumed record still reaches specs/events.jsonl after flush" ;;
  *)
    common_test_fail "regression: expected a push_grant_consumed line after flush, got: $events_line2" ;;
esac

# =====================================================================
# Flush-idempotence: a second pg_audit_flush call against an empty/absent buffer appends
# nothing and leaves specs/events.jsonl byte-identical.
# =====================================================================
repo="$(make_push_fixture)"
deployify "$repo"
mkdir -p "${repo}/specs"
echo '{}' > "${repo}/specs/events.jsonl"
mint_grant_in "$repo" push_branch origin feature-x 0 "x" please
( cd "$repo" && bash .claude/scripts/git-push-granted.sh --remote origin --ref feature-x ) >/dev/null 2>&1
( cd "$repo" && bash -c 'source .claude/scripts/lib/push-grant-lib.sh && pg_audit_flush' ) >/dev/null 2>&1
events_after_first_flush="$(cat "${repo}/specs/events.jsonl")"
( cd "$repo" && bash -c 'source .claude/scripts/lib/push-grant-lib.sh && pg_audit_flush' ) >/dev/null 2>&1
events_after_second_flush="$(cat "${repo}/specs/events.jsonl")"
rm -rf "$repo"
if [ "$events_after_first_flush" = "$events_after_second_flush" ]; then
  common_test_pass "flush-idempotence: a second pg_audit_flush on an empty buffer leaves specs/events.jsonl unchanged"
else
  common_test_fail "flush-idempotence: expected unchanged events.jsonl across two flushes, first=[$events_after_first_flush] second=[$events_after_second_flush]"
fi

# =====================================================================
# Item 7: fail-safe cases -- malformed/unverifiable grant must BLOCK
# =====================================================================

assert_malformed_blocks() {
  local label="$1" mutate_fn="$2" repo code grant_file
  repo="$(make_push_fixture)"
  mint_grant_in "$repo" push_branch origin feature-x 0 "x" please
  grant_file="$(find "${repo}/specs/.push-grant" -maxdepth 1 -name 'grant-*.kv' | head -n1)"
  "$mutate_fn" "$grant_file"
  code="$(run_hook_in "$repo" "git push origin feature-x")"
  rm -rf "$repo"
  [ "$code" -eq 2 ] && common_test_pass "fail-safe: $label blocked" || common_test_fail "fail-safe: $label expected exit 2, got $code"
}

mutate_truncate() { head -c 20 "$1" > "${1}.tmp" && mv "${1}.tmp" "$1"; }
mutate_flip_hmac() { sed -i 's/^HMAC=\(.\)/HMAC=X/' "$1"; }
mutate_remove_field() { sed -i '/^REMOTE=/d' "$1"; }
mutate_nonnumeric_ts() { sed -i 's/^TIMESTAMP=.*/TIMESTAMP=not-a-number/' "$1"; }

assert_malformed_blocks "grant truncated mid-line" mutate_truncate
assert_malformed_blocks "HMAC byte flipped" mutate_flip_hmac
assert_malformed_blocks "required field removed" mutate_remove_field
assert_malformed_blocks "TIMESTAMP non-numeric" mutate_nonnumeric_ts

# key file absent
repo="$(make_push_fixture)"
mint_grant_in "$repo" push_branch origin feature-x 0 "x" please
mv "$PUSH_GRANT_KEY_PATH" "${PUSH_GRANT_KEY_PATH}.hidden"
code="$(run_hook_in "$repo" "git push origin feature-x")"
mv "${PUSH_GRANT_KEY_PATH}.hidden" "$PUSH_GRANT_KEY_PATH"
rm -rf "$repo"
[ "$code" -eq 2 ] && common_test_pass "fail-safe: key file absent blocked" || common_test_fail "fail-safe: key file absent expected exit 2, got $code"

# key file mode 0644
repo="$(make_push_fixture)"
mint_grant_in "$repo" push_branch origin feature-x 0 "x" please
chmod 644 "$PUSH_GRANT_KEY_PATH"
code="$(run_hook_in "$repo" "git push origin feature-x")"
chmod 600 "$PUSH_GRANT_KEY_PATH"
rm -rf "$repo"
[ "$code" -eq 2 ] && common_test_pass "fail-safe: key file mode 0644 blocked" || common_test_fail "fail-safe: key file mode 0644 expected exit 2, got $code"

# =====================================================================
# Single-use case: re-write the consumed grant's exact bytes back to disk
# =====================================================================
repo="$(make_push_fixture)"
mint_grant_in "$repo" push_branch origin feature-x 0 "x" please
grant_file="$(find "${repo}/specs/.push-grant" -maxdepth 1 -name 'grant-*.kv' | head -n1)"
grant_bytes="$(cat "$grant_file")"
first_code="$(run_hook_in "$repo" "git push origin feature-x")"
printf '%s\n' "$grant_bytes" > "$grant_file"
second_code="$(run_hook_in "$repo" "git push origin feature-x")"
rm -rf "$repo"
if [ "$first_code" -eq 0 ] && [ "$second_code" -eq 2 ]; then
  common_test_pass "single-use: re-writing the consumed grant's exact bytes back does not re-authorize"
else
  common_test_fail "single-use: expected first=0 second=2, got first=$first_code second=$second_code"
fi

# =====================================================================
# Tamper cases: Write/Edit/Bash-redirect targeting the grant store or key path
# =====================================================================
repo="$(make_push_fixture)"
code="$(run_hook_write_in "$repo" "specs/.push-grant/grant-fake.kv")"
[ "$code" -eq 2 ] && common_test_pass "tamper: Write to grant dir blocked" || common_test_fail "tamper: Write to grant dir expected exit 2, got $code"

code="$( ( cd "$repo" && jq -n --arg fp "specs/.push-grant/grant-fake.kv" '{tool_name:"Edit", tool_input:{file_path:$fp}}' | bash "$HOOK" ) >/dev/null 2>/dev/null; echo $? )"
[ "$code" -eq 2 ] && common_test_pass "tamper: Edit to grant dir blocked" || common_test_fail "tamper: Edit to grant dir expected exit 2, got $code"

code="$( ( cd "$repo" && jq -n --arg fp "$PUSH_GRANT_KEY_PATH" '{tool_name:"Write", tool_input:{file_path:$fp}}' | bash "$HOOK" ) >/dev/null 2>/dev/null; echo $? )"
[ "$code" -eq 2 ] && common_test_pass "tamper: Write to key path blocked" || common_test_fail "tamper: Write to key path expected exit 2, got $code"

code="$(run_hook_in "$repo" "echo fake > specs/.push-grant/grant-fake.kv")"
[ "$code" -eq 2 ] && common_test_pass "tamper: Bash redirect into grant dir blocked" || common_test_fail "tamper: Bash redirect into grant dir expected exit 2, got $code"

# --- Open-class tamper negative case (Phase 2): Responsibility B stays unconditionally
#     unreachable by a live git_command grant, exactly as it already is for every named class --
#     this check runs structurally before Responsibility A's grant lookup (named-class or the
#     new argv fallback) is ever reached. ---
open_tamper_repo="$(make_push_fixture)"
mint_grant_in "$open_tamper_repo" git_command local feature-x 0 "test grant" please
open_tamper_write_code="$(run_hook_write_in "$open_tamper_repo" "specs/.push-grant/grant-fake.kv")"
open_tamper_bash_code="$(run_hook_in "$open_tamper_repo" "echo fake > specs/.push-grant/grant-fake.kv")"
rm -rf "$open_tamper_repo"
if [ "$open_tamper_write_code" -eq 2 ] && [ "$open_tamper_bash_code" -eq 2 ]; then
  common_test_pass "open-class tamper: Responsibility B (Write and Bash redirect into the grant dir) stays blocked with a live git_command grant present"
else
  common_test_fail "open-class tamper: expected write=2 bash=2, got write=$open_tamper_write_code bash=$open_tamper_bash_code"
fi

code="$(run_hook_write_in "$repo" "unrelated-file.txt")"
[ "$code" -eq 0 ] && common_test_pass "tamper: Write to an unrelated file passes through" || common_test_fail "tamper: Write to unrelated file expected exit 0, got $code"
rm -rf "$repo"

# =====================================================================
# Tag-vs-branch classification: a bare "git push <remote> <name>" where <name> resolves to a
# local tag (not a local branch) must be classified push_tag, matching a /tag-minted grant
# (REF="refs/tags/*") -- regression guard for the gap found during the consistency sweep: /tag's
# own STEP 8 (skill-tag/SKILL.md, commands/tag.md) pushes exactly this bare form, and would be
# blocked by its own grant if this hook hardcoded push_branch unconditionally.
# =====================================================================
tag_repo="$(make_push_fixture)"
git -C "$tag_repo" tag -a v1.0.0 -m "release" >/dev/null 2>&1
mint_grant_in "$tag_repo" push_tag origin "refs/tags/*" 0 "tag push" tag
tag_code="$(run_hook_in "$tag_repo" "git push origin v1.0.0")"
tag_remaining="$(grant_count_in "$tag_repo")"
rm -rf "$tag_repo"
if [ "$tag_code" -eq 0 ] && [ "$tag_remaining" -eq 0 ]; then
  common_test_pass "tag classification: bare 'git push origin v1.0.0' (a local tag) matches its push_tag grant"
else
  common_test_fail "tag classification: expected exit=0 and grant consumed, got exit=$tag_code remaining=$tag_remaining"
fi

# =====================================================================
# A push_branch grant whose REF is a branch name must match "git push -u origin HEAD" --
# regression guard: HEAD resolution must land on the same branch name the mint hook recorded,
# not the literal string "HEAD".
# =====================================================================
merge_repo="$(make_push_fixture)"
mint_grant_in "$merge_repo" push_branch origin feature-x 0 "x" pr
merge_code="$(run_hook_in "$merge_repo" "git push -u origin HEAD")"
merge_remaining="$(grant_count_in "$merge_repo")"
rm -rf "$merge_repo"
if [ "$merge_code" -eq 0 ] && [ "$merge_remaining" -eq 0 ]; then
  common_test_pass "branch-name-REF call site: 'git push -u origin HEAD' matches the grant via HEAD resolution"
else
  common_test_fail "branch-name-REF call site: expected exit=0 and grant consumed, got exit=$merge_code remaining=$merge_remaining"
fi

# =====================================================================
# Cross-repository binding: a grant minted for one repository (TARGET_REPO) is consumed only
# against that repository, never against a parent/sibling repository's identically-named ref,
# even when the ref resolves to the EXACT same commit SHA in both. The wrapper is invoked from
# the OUTER fixture's own .claude/scripts/ tree throughout (deployify "$outer"), while the push
# TARGET varies via --repo-dir -- this is the actual shape the motivating incident took (a
# vendored checkout under .lake/packages/, invoked from the parent repository's deployed tree).
# =====================================================================

# (a) a --repo-dir-minted grant is consumed successfully against the INNER repository.
read -r case_a_outer case_a_inner < <(make_nested_fixture | tr '\n' ' ')
deployify "$case_a_outer"
mint_grant_in_target "$case_a_outer" push_branch origin feature-x 0 "x" please "$case_a_inner"
case_a_out="$( cd "$case_a_outer" && bash .claude/scripts/git-push-granted.sh --remote origin --ref feature-x --repo-dir "$case_a_inner" 2>&1 )"
case_a_code=$?
case_a_inner_remote_sha="$(git -C "$case_a_inner" ls-remote origin feature-x 2>/dev/null | cut -f1)"
case_a_inner_local_sha="$(git -C "$case_a_inner" rev-parse feature-x)"
rm -rf "$case_a_outer"
if [ "$case_a_code" -eq 0 ] && [ "$case_a_inner_remote_sha" = "$case_a_inner_local_sha" ]; then
  common_test_pass "cross-repo (a): --repo-dir-minted grant consumed successfully against the inner repository, push landed on its own remote"
else
  common_test_fail "cross-repo (a): expected exit 0 + inner remote moved, got exit=$case_a_code inner_remote=$case_a_inner_remote_sha inner_local=$case_a_inner_local_sha (out: $case_a_out)"
fi

# (b) the SAME shape of grant (minted for inner) is refused against the OUTER repository's
# identically-named ref when consumed with NO --repo-dir.
read -r case_b_outer case_b_inner < <(make_nested_fixture | tr '\n' ' ')
deployify "$case_b_outer"
mint_grant_in_target "$case_b_outer" push_branch origin feature-x 0 "x" please "$case_b_inner"
case_b_code="$( ( cd "$case_b_outer" && bash .claude/scripts/git-push-granted.sh --remote origin --ref feature-x ) >/dev/null 2>&1; echo $? )"
rm -rf "$case_b_outer"
[ "$case_b_code" -eq 2 ] && common_test_pass "cross-repo (b): a grant minted for the inner repository is refused against the outer's identically-named ref (no --repo-dir)" \
  || common_test_fail "cross-repo (b): expected exit 2, got $case_b_code"

# (c) a sentinel ((same-repo)) grant is refused against the inner repository when --repo-dir IS
# given.
read -r case_c_outer case_c_inner < <(make_nested_fixture | tr '\n' ' ')
deployify "$case_c_outer"
mint_grant_in "$case_c_outer" push_branch origin feature-x 0 "x" please
case_c_code="$( ( cd "$case_c_outer" && bash .claude/scripts/git-push-granted.sh --remote origin --ref feature-x --repo-dir "$case_c_inner" ) >/dev/null 2>&1; echo $? )"
rm -rf "$case_c_outer"
[ "$case_c_code" -eq 2 ] && common_test_pass "cross-repo (c): a sentinel (same-repo) grant is refused against the inner repository" \
  || common_test_fail "cross-repo (c): expected exit 2, got $case_c_code"

# (d) same-named branches at the SAME commit SHA in both repositories are still distinguished --
# TARGET_REPO, not HEAD_SHA/REF alone, is what the match predicate relies on.
read -r case_d_outer case_d_inner < <(make_nested_fixture 1 | tr '\n' ' ')
deployify "$case_d_outer"
mint_grant_in_target "$case_d_outer" push_branch origin feature-x 0 "x" please "$case_d_inner"
case_d_wrong_code="$( ( cd "$case_d_outer" && bash .claude/scripts/git-push-granted.sh --remote origin --ref feature-x ) >/dev/null 2>&1; echo $? )"
case_d_right_code="$( ( cd "$case_d_outer" && bash .claude/scripts/git-push-granted.sh --remote origin --ref feature-x --repo-dir "$case_d_inner" ) >/dev/null 2>&1; echo $? )"
rm -rf "$case_d_outer"
if [ "$case_d_wrong_code" -eq 2 ] && [ "$case_d_right_code" -eq 0 ]; then
  common_test_pass "cross-repo (d): same-named, same-SHA branches in two repositories are distinguished by TARGET_REPO (wrong target refused, right target succeeds)"
else
  common_test_fail "cross-repo (d): expected wrong-target exit 2 and right-target exit 0, got wrong=$case_d_wrong_code right=$case_d_right_code"
fi

# (e) --repo-dir naming a path OUTSIDE the outer repository's working tree is refused.
read -r case_e_outer _ < <(make_nested_fixture | tr '\n' ' ')
deployify "$case_e_outer"
case_e_sibling="$(mktemp -d -p "$WORKDIR")"
git init -q "$case_e_sibling"
git -C "$case_e_sibling" config user.email "test@example.com"; git -C "$case_e_sibling" config user.name "Test Suite"
git -C "$case_e_sibling" commit -q --allow-empty -m "sibling init"
mint_grant_in "$case_e_outer" push_branch origin feature-x 0 "x" please
case_e_code="$( ( cd "$case_e_outer" && bash .claude/scripts/git-push-granted.sh --remote origin --ref feature-x --repo-dir "$case_e_sibling" ) >/dev/null 2>&1; echo $? )"
rm -rf "$case_e_outer" "$case_e_sibling"
[ "$case_e_code" -eq 2 ] && common_test_pass "cross-repo (e): --repo-dir naming a path outside the outer repository's working tree is refused" \
  || common_test_fail "cross-repo (e): expected exit 2, got $case_e_code"

# (f) --repo-dir naming a non-repository is refused.
read -r case_f_outer _ < <(make_nested_fixture | tr '\n' ' ')
deployify "$case_f_outer"
mint_grant_in "$case_f_outer" push_branch origin feature-x 0 "x" please
case_f_code="$( ( cd "$case_f_outer" && bash .claude/scripts/git-push-granted.sh --remote origin --ref feature-x --repo-dir "${case_f_outer}/nonexistent-path-xyz" ) >/dev/null 2>&1; echo $? )"
rm -rf "$case_f_outer"
[ "$case_f_code" -eq 2 ] && common_test_pass "cross-repo (f): --repo-dir naming a non-repository is refused" \
  || common_test_fail "cross-repo (f): expected exit 2, got $case_f_code"

# (g) the no-flag path is unchanged in the nested-fixture context: a sentinel grant still
# authorizes a push against the outer repository itself with no --repo-dir involved at all.
read -r case_g_outer _ < <(make_nested_fixture | tr '\n' ' ')
deployify "$case_g_outer"
mint_grant_in "$case_g_outer" push_branch origin feature-x 0 "x" please
case_g_out="$( cd "$case_g_outer" && bash .claude/scripts/git-push-granted.sh --remote origin --ref feature-x 2>&1 )"
case_g_code=$?
case_g_remote_sha="$(git -C "$case_g_outer" ls-remote origin feature-x 2>/dev/null | cut -f1)"
case_g_local_sha="$(git -C "$case_g_outer" rev-parse feature-x)"
rm -rf "$case_g_outer"
if [ "$case_g_code" -eq 0 ] && [ "$case_g_remote_sha" = "$case_g_local_sha" ]; then
  common_test_pass "cross-repo (g): the no-flag path is unchanged -- a sentinel grant still pushes the outer repository itself"
else
  common_test_fail "cross-repo (g): expected exit 0 + outer remote moved, got exit=$case_g_code remote=$case_g_remote_sha local=$case_g_local_sha (out: $case_g_out)"
fi

# =====================================================================
# Lib-level: pg_grant_verify rejects a grant whose TARGET_REPO line is absent, and a forged
# TARGET_REPO edit invalidates the HMAC.
# =====================================================================
repo="$(make_push_fixture)"
mint_grant_in "$repo" push_branch origin feature-x 0 "x" please
grant_file="$(find "${repo}/specs/.push-grant" -maxdepth 1 -name 'grant-*.kv' | head -n1)"
sed -i '/^TARGET_REPO=/d' "$grant_file"
code="$(run_hook_in "$repo" "git push origin feature-x")"
rm -rf "$repo"
[ "$code" -eq 2 ] && common_test_pass "lib-level: a grant whose TARGET_REPO line is absent fails pg_grant_verify, blocking the push" \
  || common_test_fail "lib-level: expected exit 2 for an absent TARGET_REPO line, got $code"

repo="$(make_push_fixture)"
mint_grant_in "$repo" push_branch origin feature-x 0 "x" please
grant_file="$(find "${repo}/specs/.push-grant" -maxdepth 1 -name 'grant-*.kv' | head -n1)"
sed -i 's|^TARGET_REPO=.*|TARGET_REPO=/forged/path|' "$grant_file"
code="$(run_hook_in "$repo" "git push origin feature-x")"
rm -rf "$repo"
[ "$code" -eq 2 ] && common_test_pass "lib-level: forging TARGET_REPO invalidates the HMAC, blocking the push" \
  || common_test_fail "lib-level: expected exit 2 for a forged TARGET_REPO, got $code"

# =====================================================================
# Lib-level: pg_repo_contained fails closed on equality, a sibling path, a relative path, and
# empty input.
# =====================================================================
pg_contained_probe_repo="$(make_push_fixture)"
(
  cd "$pg_contained_probe_repo" || exit 1
  # shellcheck source=../lib/push-grant-lib.sh
  source "$LIB"
  pg_repo_contained "/a/b" "/a/b"; echo "equality:$?"
  pg_repo_contained "/a/c" "/a/b"; echo "sibling:$?"
  pg_repo_contained "relative/path" "/a/b"; echo "relative:$?"
  pg_repo_contained "" "/a/b"; echo "empty-candidate:$?"
  pg_repo_contained "/a/b" ""; echo "empty-invocation:$?"
  pg_repo_contained "/a/b/c" "/a/b"; echo "nested:$?"
) > "${WORKDIR}/pg-contained-probe.out" 2>&1
pg_contained_results="$(cat "${WORKDIR}/pg-contained-probe.out")"
rm -rf "$pg_contained_probe_repo"
pg_contained_ok=1
case "$pg_contained_results" in *"equality:0"*) pg_contained_ok=0 ;; esac
case "$pg_contained_results" in *"sibling:0"*) pg_contained_ok=0 ;; esac
case "$pg_contained_results" in *"relative:0"*) pg_contained_ok=0 ;; esac
case "$pg_contained_results" in *"empty-candidate:0"*) pg_contained_ok=0 ;; esac
case "$pg_contained_results" in *"empty-invocation:0"*) pg_contained_ok=0 ;; esac
case "$pg_contained_results" in *"nested:0"*) ;; *) pg_contained_ok=0 ;; esac
if [ "$pg_contained_ok" -eq 1 ]; then
  common_test_pass "lib-level: pg_repo_contained fails closed on equality, a sibling path, a relative path, and empty input (and succeeds on a genuine nested path)"
else
  common_test_fail "lib-level: pg_repo_contained fail-closed probe got unexpected results: $pg_contained_results"
fi

# =====================================================================
# Single-root grant-store resolution (Phase 1): pg_grant_dir()'s DEFAULT now anchors on a single
# root (push-grant-lib.sh's pg_project_root, resolved from the library's own file location, not
# CWD) instead of the bare CWD-relative default it used before. deployify_hook below copies
# guard-git-push.sh + push-grant-lib.sh + common.sh into the OUTER fixture's own .claude/ tree,
# matching how the real deployed .claude/ tree never moves even when the invoking shell's CWD
# does -- so invoking the copied hook with CWD=inner (a nested package repository, itself its
# own git work tree under .lake/packages/veil) still resolves PG_LIB_DIR to the SAME absolute
# ${outer}/.claude/scripts/lib, and pg_project_root's git-toplevel-of-PG_LIB_DIR strategy
# answers with $outer either way. PUSH_GRANT_DIR is explicitly unset only inside each subshell
# below (never touching this suite's own global `export PUSH_GRANT_DIR="specs/.push-grant"`),
# so every other case in this file is unaffected.
# =====================================================================
deployify_hook() {
  local repo="$1"
  mkdir -p "${repo}/.claude/hooks" "${repo}/.claude/scripts/lib"
  cp "$HOOK" "${repo}/.claude/hooks/guard-git-push.sh"
  cp "$LIB" "${repo}/.claude/scripts/lib/push-grant-lib.sh"
  cp "$COMMON_LIB_SRC" "${repo}/.claude/scripts/lib/common.sh"
  chmod +x "${repo}/.claude/hooks/guard-git-push.sh"
}

# (default) mint with CWD=outer, consume with CWD=inner, PUSH_GRANT_DIR unset throughout --
# exercising the real default-resolution code path end to end. same_sha=1 so feature-x resolves
# to the identical commit in both repositories (mint_source binding only needs the OUTER sha;
# same_sha here just reuses the existing helper rather than adding a third fixture variant).
read -r sr_outer sr_inner < <(make_nested_fixture 1 | tr '\n' ' ')
deployify_hook "$sr_outer"
(
  cd "$sr_outer" || exit 1
  unset PUSH_GRANT_DIR
  # shellcheck disable=SC1091
  source "${sr_outer}/.claude/scripts/lib/push-grant-lib.sh"
  pg_grant_revoke
  sha="$(git rev-parse --verify --quiet refs/heads/feature-x 2>/dev/null)"
  [ -n "$sha" ] && pg_grant_mint push_branch origin feature-x 0 "$sha" "x" please >/dev/null 2>&1
)
sr_mint_count="$(find "${sr_outer}/specs/.push-grant" -maxdepth 1 -name 'grant-*.kv' -type f 2>/dev/null | wc -l | tr -d ' ')"
sr_consume_code="$( ( cd "$sr_inner" && unset PUSH_GRANT_DIR && jq -n --arg c "git push origin feature-x" '{tool_name:"Bash", tool_input:{command:$c}}' | bash "${sr_outer}/.claude/hooks/guard-git-push.sh" ) >/dev/null 2>&1; echo $? )"
sr_remaining="$(find "${sr_outer}/specs/.push-grant" -maxdepth 1 -name 'grant-*.kv' -type f 2>/dev/null | wc -l | tr -d ' ')"
rm -rf "$sr_outer"
if [ "$sr_mint_count" -eq 1 ] && [ "$sr_consume_code" -eq 0 ] && [ "$sr_remaining" -eq 0 ]; then
  common_test_pass "single-root (default): mint from the invocation root and consume from a nested package repository agree on the same grant store"
else
  common_test_fail "single-root (default): expected mint_count=1 consume_code=0 remaining=0, got mint_count=$sr_mint_count consume_code=$sr_consume_code remaining=$sr_remaining"
fi

# (override still wins) PUSH_GRANT_DIR explicitly set to the existing CWD-relative override --
# mint-in-outer and consume-in-inner correctly DISAGREE (different directories), exactly the
# pre-existing precedent behavior for an operator who deliberately opts into CWD-relative
# siting. This is not a regression: the override's whole purpose is per-fixture isolation, and
# that is a property of the override path, not of the default this phase changed.
read -r sr2_outer sr2_inner < <(make_nested_fixture 1 | tr '\n' ' ')
deployify_hook "$sr2_outer"
(
  cd "$sr2_outer" || exit 1
  export PUSH_GRANT_DIR="specs/.push-grant"
  # shellcheck disable=SC1091
  source "${sr2_outer}/.claude/scripts/lib/push-grant-lib.sh"
  pg_grant_revoke
  sha="$(git rev-parse --verify --quiet refs/heads/feature-x 2>/dev/null)"
  [ -n "$sha" ] && pg_grant_mint push_branch origin feature-x 0 "$sha" "x" please >/dev/null 2>&1
)
sr2_mint_count="$(find "${sr2_outer}/specs/.push-grant" -maxdepth 1 -name 'grant-*.kv' -type f 2>/dev/null | wc -l | tr -d ' ')"
sr2_consume_code="$( ( cd "$sr2_inner" && export PUSH_GRANT_DIR="specs/.push-grant" && jq -n --arg c "git push origin feature-x" '{tool_name:"Bash", tool_input:{command:$c}}' | bash "${sr2_outer}/.claude/hooks/guard-git-push.sh" ) >/dev/null 2>&1; echo $? )"
rm -rf "$sr2_outer"
if [ "$sr2_mint_count" -eq 1 ] && [ "$sr2_consume_code" -eq 2 ]; then
  common_test_pass "single-root (override still wins): the CWD-relative PUSH_GRANT_DIR override still disagrees between outer mint and inner consume, unchanged by the default's new anchoring"
else
  common_test_fail "single-root (override still wins): expected mint_count=1 consume_code=2, got mint_count=$sr2_mint_count consume_code=$sr2_consume_code"
fi

# =====================================================================
# BLOCKED-message command naming: a slice-shaped ref names /slice --pr; every other ref keeps
# the unchanged /please push text. No grant is minted in either case -- the assertion is purely
# on the refusal's own wording.
# =====================================================================
slice_msg_repo="$(make_push_fixture)"
slice_msg_err="$( ( cd "$slice_msg_repo" && jq -n --arg c "git push origin slice/sid1/leaf" \
  '{tool_name:"Bash", tool_input:{command:$c}}' | bash "$HOOK" ) 2>&1 >/dev/null )"
rm -rf "$slice_msg_repo"
if printf '%s' "$slice_msg_err" | grep -qF "/slice --pr"; then
  common_test_pass "BLOCKED message: a slice-shaped ref's refusal names /slice --pr"
else
  common_test_fail "BLOCKED message: slice-shaped ref" "$slice_msg_err"
fi

nonslice_msg_repo="$(make_push_fixture)"
nonslice_msg_err="$( ( cd "$nonslice_msg_repo" && jq -n --arg c "git push origin feature-nonslice" \
  '{tool_name:"Bash", tool_input:{command:$c}}' | bash "$HOOK" ) 2>&1 >/dev/null )"
rm -rf "$nonslice_msg_repo"
if printf '%s' "$nonslice_msg_err" | grep -qF "/please push origin feature-nonslice" \
  && ! printf '%s' "$nonslice_msg_err" | grep -qF "/slice --pr"; then
  common_test_pass "BLOCKED message: a non-slice ref's refusal keeps the unchanged /please push text, never naming /slice --pr"
else
  common_test_fail "BLOCKED message: non-slice ref" "$nonslice_msg_err"
fi

# =====================================================================
# push_slice_stack: the landing-line grant minted by a typed `/slice --stack`. Consumed as a
# fallback AFTER the class-specific push_branch lookup and the push_slice_series fallback both
# fail (an ordinary, non-slice-shaped ref), mirroring push_slice_series' own fallback shape. The
# mint-side cases (field correctness, ambiguous/no-series, dual landing modes, agent-relayed
# prompts, singleton-bucket participation) live in test-please-grant.sh instead, per this
# class's own file-level split.
# =====================================================================

# make_stack_series_doc <repo> <sid> <branch> -- writes a minimal stack-mode series document
# whose work_ref.name resolves to the repo's own checked-out branch (feature-x) and whose
# target names <branch> on origin. Used only by the remedy-text assertions below (which need a
# series document on disk for pg_stack_target_matches to find) -- the grant mint/consume
# assertions mint the grant directly via mint_grant_in and need no document at all.
make_stack_series_doc() {
  local repo="$1" sid="$2" branch="$3" pin
  pin="$(git -C "$repo" rev-parse HEAD)"
  mkdir -p "${repo}/specs/.orchestration/slices"
  cat >"${repo}/specs/.orchestration/slices/${sid}.json" <<EOF
{
  "series_id": "${sid}",
  "target": {"remote": "origin", "branch": "${branch}", "commit": ""},
  "work_ref": {"name": "feature-x", "commit": "${pin}"},
  "landing_mode": "stack",
  "bar": {"lines": 1, "files": 1, "source": "default"},
  "not_landing": [],
  "slices": []
}
EOF
}

# One non-force push of the bound branch is admitted; a second (the grant already consumed) is
# refused.
ps_repo="$(make_push_fixture)"
git -C "$ps_repo" branch -q release master
mint_grant_in "$ps_repo" push_slice_stack origin release 0 "x" slice_stack
ps_before="$(grant_count_in "$ps_repo")"
ps_code_a="$(run_hook_in "$ps_repo" "git push origin release")"
ps_after="$(grant_count_in "$ps_repo")"
ps_code_b="$(run_hook_in "$ps_repo" "git push origin release")"
rm -rf "$ps_repo"
if [ "$ps_before" -eq 1 ] && [ "$ps_code_a" -eq 0 ] && [ "$ps_after" -eq 0 ] && [ "$ps_code_b" -eq 2 ]; then
  common_test_pass "push_slice_stack consume: a live grant admits exactly ONE non-force push of the bound branch, and a second is refused"
else
  common_test_fail "push_slice_stack consume: one-then-blocked" "before=$ps_before a=$ps_code_a after=$ps_after b=$ps_code_b"
fi

# A --force and a --force-with-lease form are both refused -- the grant's FORCE field is frozen
# at "0" at mint time (push-grant-lib.sh never writes it any other value for this class), so
# neither form can ever match it.
ps_force_repo="$(make_push_fixture)"
git -C "$ps_force_repo" branch -q release master
mint_grant_in "$ps_force_repo" push_slice_stack origin release 0 "x" slice_stack
ps_force_code="$(run_hook_in "$ps_force_repo" "git push --force origin release")"
ps_lease_code="$(run_hook_in "$ps_force_repo" "git push --force-with-lease origin release")"
ps_force_left="$(grant_count_in "$ps_force_repo")"
rm -rf "$ps_force_repo"
if [ "$ps_force_code" -eq 2 ] && [ "$ps_lease_code" -eq 2 ] && [ "$ps_force_left" -eq 1 ]; then
  common_test_pass "push_slice_stack consume: a --force and a --force-with-lease push are both refused, and the grant stays live"
else
  common_test_fail "push_slice_stack consume: force forms" "force=$ps_force_code lease=$ps_lease_code left=$ps_force_left"
fi

# A push of any OTHER branch is refused -- the class is unreachable by a ref the grant does not
# name, however the current checkout happens to name it.
ps_other_repo="$(make_push_fixture)"
git -C "$ps_other_repo" branch -q release master
mint_grant_in "$ps_other_repo" push_slice_stack origin release 0 "x" slice_stack
ps_other_code="$(run_hook_in "$ps_other_repo" "git push origin feature-x")"
ps_other_left="$(grant_count_in "$ps_other_repo")"
rm -rf "$ps_other_repo"
if [ "$ps_other_code" -eq 2 ] && [ "$ps_other_left" -eq 1 ]; then
  common_test_pass "push_slice_stack consume: a push of any other branch is refused, and the grant stays live"
else
  common_test_fail "push_slice_stack consume: other branch" "code=$ps_other_code left=$ps_other_left"
fi

# Remedy text: a stack-landing target (a series document on disk, no live grant) is refused
# naming /slice --stack; an ordinary branch with no matching series document at all keeps the
# unchanged /please push text, never naming /slice --stack. PUSH_GRANT_PROJECT_ROOT is set
# explicitly (mirroring test-please-grant.sh's own run_mint_series_in convention) because
# pg_stack_target_matches resolves the series document via pg_project_root, which this suite's
# global PUSH_GRANT_DIR override does not also pin.
stack_msg_repo="$(make_push_fixture)"
git -C "$stack_msg_repo" branch -q release master
make_stack_series_doc "$stack_msg_repo" "stk1" "release"
stack_msg_err="$( ( cd "$stack_msg_repo" && PUSH_GRANT_PROJECT_ROOT="$stack_msg_repo" jq -n --arg c "git push origin release" \
  '{tool_name:"Bash", tool_input:{command:$c}}' | PUSH_GRANT_PROJECT_ROOT="$stack_msg_repo" bash "$HOOK" ) 2>&1 >/dev/null )"
rm -rf "$stack_msg_repo"
if printf '%s' "$stack_msg_err" | grep -qF "/slice --stack"; then
  common_test_pass "BLOCKED message: a stack-landing target's refusal names /slice --stack"
else
  common_test_fail "BLOCKED message: stack-landing target" "$stack_msg_err"
fi

nonstack_msg_repo="$(make_push_fixture)"
nonstack_msg_err="$( ( cd "$nonstack_msg_repo" && PUSH_GRANT_PROJECT_ROOT="$nonstack_msg_repo" jq -n --arg c "git push origin feature-nonstack" \
  '{tool_name:"Bash", tool_input:{command:$c}}' | PUSH_GRANT_PROJECT_ROOT="$nonstack_msg_repo" bash "$HOOK" ) 2>&1 >/dev/null )"
rm -rf "$nonstack_msg_repo"
if printf '%s' "$nonstack_msg_err" | grep -qF "/please push origin feature-nonstack" \
  && ! printf '%s' "$nonstack_msg_err" | grep -qF "/slice --stack"; then
  common_test_pass "BLOCKED message: an ordinary branch with no matching series document keeps the unchanged /please push text, never naming /slice --stack"
else
  common_test_fail "BLOCKED message: non-stack branch" "$nonstack_msg_err"
fi

# =====================================================================
# push_slice_stack through the WRAPPER (scripts/git-push-granted.sh): the fallback arm this
# task's Phase 1 added. The guard-path block above already covers mint/consume/force/
# wrong-branch through hooks/guard-git-push.sh; this block drives the SAME fixture shapes
# through the sanctioned wrapper instead, which carried NO push_slice_stack arm before this
# task -- the exact wrapper/guard disagreement this task closes.
# =====================================================================

# One non-force push of the bound branch, through the wrapper, is admitted and the grant
# consumed; a second wrapper invocation (grant already consumed) is refused (exit 2).
ps_wrap_repo="$(make_push_fixture)"
git -C "$ps_wrap_repo" branch -q release master
deployify "$ps_wrap_repo"
mint_grant_in "$ps_wrap_repo" push_slice_stack origin release 0 "x" slice_stack
ps_wrap_before="$(grant_count_in "$ps_wrap_repo")"
ps_wrap_code_a="$( ( cd "$ps_wrap_repo" && bash .claude/scripts/git-push-granted.sh --remote origin --ref release ) >/dev/null 2>&1; echo $? )"
ps_wrap_after="$(grant_count_in "$ps_wrap_repo")"
ps_wrap_code_b="$( ( cd "$ps_wrap_repo" && bash .claude/scripts/git-push-granted.sh --remote origin --ref release ) >/dev/null 2>&1; echo $? )"
rm -rf "$ps_wrap_repo"
if [ "$ps_wrap_before" -eq 1 ] && [ "$ps_wrap_code_a" -eq 0 ] && [ "$ps_wrap_after" -eq 0 ] && [ "$ps_wrap_code_b" -eq 2 ]; then
  common_test_pass "push_slice_stack via wrapper: a live grant admits exactly ONE non-force push of the bound branch, and a second is refused"
else
  common_test_fail "push_slice_stack via wrapper: one-then-blocked" "before=$ps_wrap_before a=$ps_wrap_code_a after=$ps_wrap_after b=$ps_wrap_code_b"
fi

# A --force-with-lease push through the wrapper is refused -- the grant's FORCE field is frozen
# at "0" at mint time for this class, and the new arm's own gate requires force="0" before it is
# even tried (the wrapper has no plain --force flag at all; --force-with-lease is its only force
# form).
ps_wrap_lease_repo="$(make_push_fixture)"
git -C "$ps_wrap_lease_repo" branch -q release master
deployify "$ps_wrap_lease_repo"
mint_grant_in "$ps_wrap_lease_repo" push_slice_stack origin release 0 "x" slice_stack
ps_wrap_lease_code="$( ( cd "$ps_wrap_lease_repo" && bash .claude/scripts/git-push-granted.sh --remote origin --ref release --force-with-lease ) >/dev/null 2>&1; echo $? )"
ps_wrap_lease_left="$(grant_count_in "$ps_wrap_lease_repo")"
rm -rf "$ps_wrap_lease_repo"
if [ "$ps_wrap_lease_code" -eq 2 ] && [ "$ps_wrap_lease_left" -eq 1 ]; then
  common_test_pass "push_slice_stack via wrapper: a --force-with-lease push is refused, and the grant stays live"
else
  common_test_fail "push_slice_stack via wrapper: force-with-lease" "code=$ps_wrap_lease_code left=$ps_wrap_lease_left"
fi

# A push of any OTHER branch through the wrapper is refused -- the class is unreachable by a ref
# the grant does not name, however the current checkout happens to name it.
ps_wrap_other_repo="$(make_push_fixture)"
git -C "$ps_wrap_other_repo" branch -q release master
deployify "$ps_wrap_other_repo"
mint_grant_in "$ps_wrap_other_repo" push_slice_stack origin release 0 "x" slice_stack
ps_wrap_other_code="$( ( cd "$ps_wrap_other_repo" && bash .claude/scripts/git-push-granted.sh --remote origin --ref feature-x ) >/dev/null 2>&1; echo $? )"
ps_wrap_other_left="$(grant_count_in "$ps_wrap_other_repo")"
rm -rf "$ps_wrap_other_repo"
if [ "$ps_wrap_other_code" -eq 2 ] && [ "$ps_wrap_other_left" -eq 1 ]; then
  common_test_pass "push_slice_stack via wrapper: a push of any other branch is refused, and the grant stays live"
else
  common_test_fail "push_slice_stack via wrapper: other branch" "code=$ps_wrap_other_code left=$ps_wrap_other_left"
fi

# Refusal message: with NO live grant and a non-slice-shaped ref, the wrapper's own stderr
# names BOTH /slice --stack (this task's Phase 1 addition) and the pre-existing /please push
# line -- unlike the guard's refusal (checked above), which only ever names /slice --stack when
# a stack-mode series document on disk actually matches, and is out of this task's scope.
ps_wrap_msg_repo="$(make_push_fixture)"
deployify "$ps_wrap_msg_repo"
ps_wrap_msg_err="$( cd "$ps_wrap_msg_repo" && bash .claude/scripts/git-push-granted.sh --remote origin --ref feature-x 2>&1 >/dev/null )"
rm -rf "$ps_wrap_msg_repo"
if printf '%s' "$ps_wrap_msg_err" | grep -qF "/please push origin feature-x" \
  && printf '%s' "$ps_wrap_msg_err" | grep -qF "/slice --stack"; then
  common_test_pass "push_slice_stack via wrapper: refusal message with no grant names both /slice --stack and /please push"
else
  common_test_fail "push_slice_stack via wrapper: refusal message" "$ps_wrap_msg_err"
fi

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
