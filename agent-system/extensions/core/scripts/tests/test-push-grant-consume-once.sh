#!/usr/bin/env bash
# test-push-grant-consume-once.sh - Direct regression suite for pg_grant_consume_argv_once in
# lib/push-grant-lib.sh: the process-scoped consume-once/check-many wrapper over
# pg_grant_consume_argv that lets one minted grant clear SEVERAL gates inside one invocation
# (update-task-status.sh's PHASE 0.4 and PHASE 0.6) while being spent exactly once.
#
# Follows the fixture style of test-guard-git-push.sh: pass()/fail()/info() helpers via
# common.sh, mktemp -d workdirs with trap EXIT cleanup, a real git repo per fixture (task_status
# grants bind HEAD_SHA to `git rev-parse HEAD`), PUSH_GRANT_KEY_PATH overridden to a scratch
# location so this suite never touches the real push-grant key, and PUSH_GRANT_DIR set
# CWD-relative so each fixture's grant store stays inside that fixture once the mint/consume
# subshell has `cd`-ed into it.
#
# Each case that tests memoization runs its whole sequence of pg_grant_consume_argv_once calls
# inside ONE subshell/ONE sourcing of the library, because PG_ARGV_CONSUME_MEMO is a
# process-scoped associative array -- memoization across calls can only be observed within a
# single process, never across two separate `source ...; call` subshells.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh disable=SC1091
source "$SCRIPT_DIR/../lib/common.sh"
LIB="$SCRIPT_DIR/../lib/push-grant-lib.sh"

if [ ! -f "$LIB" ]; then
  echo "ERROR: expected file at $LIB" >&2
  exit 2
fi
for tool in git jq; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "ERROR: $tool is required and is not on PATH" >&2
    exit 2
  fi
done

PASSED=0
FAILED=0

common_test_workdir_init

export PUSH_GRANT_KEY_PATH="${WORKDIR}/push-grant.key"
export PUSH_GRANT_DIR="specs/.push-grant"
unset PG_EXPIRY_WINDOW

# make_fixture -- a scratch git repo under this suite's own WORKDIR, one commit, deterministic
# default branch (never the fail-closed catch-all). Echoes the repo path.
make_fixture() {
  local repo
  repo="$(mktemp -d -p "$WORKDIR")"
  git init -q "$repo"
  git -C "$repo" config user.email "test@example.com"
  git -C "$repo" config user.name "Test Suite"
  git -C "$repo" config init.defaultBranch master
  echo "line one" > "${repo}/tracked.txt"
  git -C "$repo" add tracked.txt
  git -C "$repo" commit -q -m "initial commit"
  echo "$repo"
}

# mint_grant <repo> <action_class> <argv_text> -- mints exactly one grant into <repo>'s own
# grant store (PUSH_GRANT_DIR="specs/.push-grant", CWD-relative, resolved once this subshell has
# cd'ed into <repo>), bound to <repo>'s current HEAD and to <argv_text> verbatim (mint-time
# canonicalization is the open class's own job, done identically at mint and consume time by
# pg_argv_canonicalize -- this suite passes already-canonical text throughout so no case here
# depends on that step). Revokes any pre-existing grant first (at-most-one-live convention).
mint_grant() {
  local repo="$1" action="$2" argv_text="$3" sha
  (
    cd "$repo" || exit 1
    # shellcheck source=../lib/push-grant-lib.sh
    source "$LIB"
    pg_grant_revoke
    sha="$(git rev-parse HEAD 2>/dev/null)" || sha=""
    [ -n "$sha" ] || exit 1
    pg_grant_mint "$action" "local" "HEAD" "0" "$sha" "/please task-status $argv_text" "please" "" "$argv_text" >/dev/null 2>&1
  )
}

grant_count() { find "$1/specs/.push-grant" -maxdepth 1 -name 'grant-*.kv' -type f 2>/dev/null | wc -l | tr -d ' '; }

# consumed_audit_count <repo> -- number of push_grant_consumed records buffered in <repo>'s own
# pending-audit.jsonl (never flushed by this suite -- pg_audit_flush is not called, so a
# wrongly-DOUBLED consumption would show up here as 2, not be silently absorbed by a flush).
consumed_audit_count() {
  local buf="$1/specs/.push-grant/.pending-audit.jsonl"
  [ -f "$buf" ] || { echo 0; return 0; }
  jq -s '[.[] | select(.event_type == "push_grant_consumed")] | length' "$buf" 2>/dev/null
}

# =====================================================================
# Case (a)+(b): a fresh consume deletes the grant and returns 0 with
# PG_CONSUME_ONCE_REUSED=0; a second call with the SAME argv and class returns 0 with
# PG_CONSUME_ONCE_REUSED=1, the grant store unchanged (already empty) and exactly ONE
# push_grant_consumed audit record total.
# =====================================================================
common_test_info "=== Case (a)+(b): fresh consume, then memo hit ==="
REPO_AB="$(make_fixture)"
mint_grant "$REPO_AB" "task_status_write" "update-task-status.sh postflight 1 implement sess_ab"
RESULT_AB="$(
  cd "$REPO_AB" || exit 1
  # shellcheck source=../lib/push-grant-lib.sh
  source "$LIB"
  pg_grant_consume_argv_once "update-task-status.sh postflight 1 implement sess_ab" "test-consumer" "task_status_write"
  rc1=$?
  echo "RC1=$rc1 REUSED1=${PG_CONSUME_ONCE_REUSED:-unset}"
  pg_grant_consume_argv_once "update-task-status.sh postflight 1 implement sess_ab" "test-consumer" "task_status_write"
  rc2=$?
  echo "RC2=$rc2 REUSED2=${PG_CONSUME_ONCE_REUSED:-unset}"
)"
echo "$RESULT_AB" | grep -q '^RC1=0 REUSED1=0$' \
  && common_test_pass "(a) fresh consume: rc=0, PG_CONSUME_ONCE_REUSED=0" \
  || common_test_fail "(a) fresh consume: rc=0, PG_CONSUME_ONCE_REUSED=0" "  got: $RESULT_AB"
[ "$(grant_count "$REPO_AB")" = "0" ] \
  && common_test_pass "(a) grant store empty after fresh consume" \
  || common_test_fail "(a) grant store empty after fresh consume" "  got $(grant_count "$REPO_AB") files"
echo "$RESULT_AB" | grep -q '^RC2=0 REUSED2=1$' \
  && common_test_pass "(b) memo hit: rc=0, PG_CONSUME_ONCE_REUSED=1" \
  || common_test_fail "(b) memo hit: rc=0, PG_CONSUME_ONCE_REUSED=1" "  got: $RESULT_AB"
[ "$(grant_count "$REPO_AB")" = "0" ] \
  && common_test_pass "(b) grant store unchanged (still empty) after memo hit" \
  || common_test_fail "(b) grant store unchanged (still empty) after memo hit" "  got $(grant_count "$REPO_AB") files"
[ "$(consumed_audit_count "$REPO_AB")" = "1" ] \
  && common_test_pass "(b) exactly one push_grant_consumed audit record total" \
  || common_test_fail "(b) exactly one push_grant_consumed audit record total" "  got $(consumed_audit_count "$REPO_AB")"

# =====================================================================
# Case (c): a call with a different argv in the same process returns non-zero -- the memo is
# not a blanket pass for the action class.
# =====================================================================
common_test_info "=== Case (c): different argv in same process is not a memo hit ==="
REPO_C="$(make_fixture)"
mint_grant "$REPO_C" "task_status_write" "update-task-status.sh postflight 1 implement sess_c"
RESULT_C="$(
  cd "$REPO_C" || exit 1
  # shellcheck source=../lib/push-grant-lib.sh
  source "$LIB"
  pg_grant_consume_argv_once "update-task-status.sh postflight 1 implement sess_c" "test-consumer" "task_status_write"
  echo "RC1=$?"
  pg_grant_consume_argv_once "update-task-status.sh postflight 2 implement sess_c" "test-consumer" "task_status_write"
  echo "RC2=$?"
)"
echo "$RESULT_C" | grep -q '^RC1=0$' \
  && common_test_pass "(c) first call (minted argv) consumes" \
  || common_test_fail "(c) first call (minted argv) consumes" "  got: $RESULT_C"
echo "$RESULT_C" | grep -q '^RC2=[1-9]' \
  && common_test_pass "(c) second call (different argv, no grant) returns non-zero" \
  || common_test_fail "(c) second call (different argv, no grant) returns non-zero" "  got: $RESULT_C"

# =====================================================================
# Case (d): a call with a different action class for the SAME argv returns non-zero -- the memo
# key is (action_class, argv), not argv alone.
# =====================================================================
common_test_info "=== Case (d): same argv, different action class is not a memo hit ==="
REPO_D="$(make_fixture)"
mint_grant "$REPO_D" "task_status_write" "update-task-status.sh postflight 1 implement sess_d"
RESULT_D="$(
  cd "$REPO_D" || exit 1
  # shellcheck source=../lib/push-grant-lib.sh
  source "$LIB"
  pg_grant_consume_argv_once "update-task-status.sh postflight 1 implement sess_d" "test-consumer" "task_status_write"
  echo "RC1=$?"
  pg_grant_consume_argv_once "update-task-status.sh postflight 1 implement sess_d" "test-consumer" "git_command"
  echo "RC2=$?"
)"
echo "$RESULT_D" | grep -q '^RC1=0$' \
  && common_test_pass "(d) first call (task_status_write, minted) consumes" \
  || common_test_fail "(d) first call (task_status_write, minted) consumes" "  got: $RESULT_D"
echo "$RESULT_D" | grep -q '^RC2=[1-9]' \
  && common_test_pass "(d) second call (git_command, same argv, no grant of that class) returns non-zero" \
  || common_test_fail "(d) second call (git_command, same argv, no grant of that class) returns non-zero" "  got: $RESULT_D"

# =====================================================================
# Case (e): with no grant ever minted, the first call returns non-zero and no memo entry is
# recorded, so a later call for the SAME argv+class, after a grant IS minted, still consumes it
# as a FRESH consume (PG_CONSUME_ONCE_REUSED=0) -- a miss is never cached as a permanent failure.
# =====================================================================
common_test_info "=== Case (e): a miss is not cached; a later real grant still consumes ==="
REPO_E="$(make_fixture)"
RESULT_E="$(
  cd "$REPO_E" || exit 1
  # shellcheck source=../lib/push-grant-lib.sh
  source "$LIB"
  pg_grant_consume_argv_once "update-task-status.sh postflight 1 implement sess_e" "test-consumer" "task_status_write"
  echo "RC1=$?"
)"
echo "$RESULT_E" | grep -q '^RC1=[1-9]' \
  && common_test_pass "(e) first call with no grant minted returns non-zero" \
  || common_test_fail "(e) first call with no grant minted returns non-zero" "  got: $RESULT_E"
mint_grant "$REPO_E" "task_status_write" "update-task-status.sh postflight 1 implement sess_e"
RESULT_E2="$(
  cd "$REPO_E" || exit 1
  # shellcheck source=../lib/push-grant-lib.sh
  source "$LIB"
  pg_grant_consume_argv_once "update-task-status.sh postflight 1 implement sess_e" "test-consumer" "task_status_write"
  echo "RC1=$? REUSED1=${PG_CONSUME_ONCE_REUSED:-unset}"
)"
echo "$RESULT_E2" | grep -q '^RC1=0 REUSED1=0$' \
  && common_test_pass "(e) a later real grant still consumes fresh (not a phantom memo hit)" \
  || common_test_fail "(e) a later real grant still consumes fresh (not a phantom memo hit)" "  got: $RESULT_E2"

# =====================================================================
# Case (f): an exported shell variable named PG_ARGV_CONSUME_MEMO does not seed the memo -- the
# first call still requires a real grant. This is the empirical check for the header's
# load-bearing safety claim (bash does not import associative arrays from the environment, and
# the unconditional `declare -A ... =()` at library load resets the name regardless).
# =====================================================================
common_test_info "=== Case (f): an exported same-named variable cannot seed the memo ==="
REPO_F="$(make_fixture)"
RESULT_F="$(
  cd "$REPO_F" || exit 1
  PG_ARGV_CONSUME_MEMO="task_status_write$(printf '\x1e')update-task-status.sh postflight 1 implement sess_f"
  export PG_ARGV_CONSUME_MEMO
  # shellcheck source=../lib/push-grant-lib.sh
  source "$LIB"
  pg_grant_consume_argv_once "update-task-status.sh postflight 1 implement sess_f" "test-consumer" "task_status_write"
  echo "RC1=$?"
)"
echo "$RESULT_F" | grep -q '^RC1=[1-9]' \
  && common_test_pass "(f) exported PG_ARGV_CONSUME_MEMO does not launder a pass with no grant" \
  || common_test_fail "(f) exported PG_ARGV_CONSUME_MEMO does not launder a pass with no grant" "  got: $RESULT_F"

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "=== test-push-grant-consume-once.sh: ${PASSED} passed, ${FAILED} failed ==="
[ "$FAILED" -eq 0 ]
