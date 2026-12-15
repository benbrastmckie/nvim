#!/usr/bin/env bash
# test-common-git-guard.sh - Regression suite for common.sh's test-suite git guard.
#
# The guard exists because a fixture's `git -C "$repo" config user.email ...` with an empty
# `$repo` (a deleted or never-created scratch directory) writes the fixture identity into the
# real repository the suite was launched from, where it then authors every later commit.
#
# Isolation: every repository this suite touches lives under its own `mktemp -d` WORKDIR. TMPDIR
# is pointed at a subdirectory of WORKDIR, so "$WORKDIR/real" stands in for a real checkout
# (outside the temp root the guard trusts) without any real repository being in reach -- a
# broken guard can only ever write into this suite's own scratch tree.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB="$SCRIPT_DIR/../lib/common.sh"
[ -f "$LIB" ] || { echo "ERROR: common.sh not found at $LIB" >&2; exit 2; }

PASSED=0
FAILED=0

WORKDIR="$(mktemp -d)"
trap 'rm -rf "$WORKDIR"' EXIT
[ -d "$WORKDIR" ] || { echo "ERROR: could not create WORKDIR" >&2; exit 2; }

# shellcheck source=/dev/null
source "$LIB"

FIXTURE_NAME="Guard Fixture"
FIXTURE_ADDR="guard-fixture@example.invalid"

export TMPDIR="$WORKDIR/tmp"
mkdir -p "$TMPDIR"
REAL="$WORKDIR/real"
command git init -q "$REAL" || { echo "ERROR: could not create stand-in repo" >&2; exit 2; }
TEMP_REPO="$(mktemp -d)"
command git init -q "$TEMP_REPO" || { echo "ERROR: could not create temp-root repo" >&2; exit 2; }

local_identity() { command git -C "$1" config --local --get-regexp '^user\.' 2>/dev/null; }

# Case 1: the guard is installed for a test-*.sh suite.
if [ "$(type -t git)" = "function" ]; then
  common_test_pass "guard installed: git is a shell function inside a test-*.sh suite"
else
  common_test_fail "guard installed: expected git to be a function, got '$(type -t git)'"
fi

# Case 2: the original failure shape -- a scratch path that never got created.
repo="$(mktemp -d -p "$WORKDIR/never-created" 2>/dev/null)"
(cd "$REAL" && git -C "$repo" config user.email "$FIXTURE_ADDR" 2>/dev/null); rc=$?
if [ "$rc" -eq 97 ] && [ -z "$(local_identity "$REAL")" ]; then
  common_test_pass "empty -C from mktemp failure: refused (97), stand-in repo config untouched"
else
  common_test_fail "empty -C from mktemp failure: rc=$rc, identity='$(local_identity "$REAL")'"
fi

# Case 3: a fixture that runs from inside the real checkout (a skipped or failed `cd` into its
# scratch repo) with no -C at all must be judged by the write's target.
(cd "$REAL" && git config user.name "$FIXTURE_NAME" 2>/dev/null); rc=$?
if [ "$rc" -eq 97 ] && [ -z "$(local_identity "$REAL")" ]; then
  common_test_pass "identity write outside the temp root: refused (97), config untouched"
else
  common_test_fail "identity write outside the temp root: rc=$rc, identity='$(local_identity "$REAL")'"
fi

# Case 4: --unset is a write too.
command git -C "$REAL" config user.email "$FIXTURE_ADDR"
git -C "$REAL" config --unset user.email 2>/dev/null; rc=$?
if [ "$rc" -eq 97 ] && [ "$(command git -C "$REAL" config user.email)" = "$FIXTURE_ADDR" ]; then
  common_test_pass "identity --unset outside the temp root: refused (97)"
else
  common_test_fail "identity --unset outside the temp root: rc=$rc"
fi
command git -C "$REAL" config --unset user.email

# Case 5: an identity READ outside the temp root is allowed.
git -C "$REAL" config user.email >/dev/null 2>&1; rc=$?
if [ "$rc" -ne 97 ]; then
  common_test_pass "identity read outside the temp root: passed through (rc=$rc)"
else
  common_test_fail "identity read outside the temp root: wrongly refused"
fi

# Case 6: an identity write into a repo under the temp root is allowed.
git -C "$TEMP_REPO" config user.email "$FIXTURE_ADDR"; rc=$?
if [ "$rc" -eq 0 ] && [ "$(command git -C "$TEMP_REPO" config user.email)" = "$FIXTURE_ADDR" ]; then
  common_test_pass "identity write under the temp root: allowed"
else
  common_test_fail "identity write under the temp root: rc=$rc"
fi

# Case 7: ordinary commands in any repo pass straight through.
git -C "$REAL" status --porcelain >/dev/null; rc=$?
if [ "$rc" -eq 0 ]; then
  common_test_pass "non-identity command outside the temp root: passed through"
else
  common_test_fail "non-identity command outside the temp root: rc=$rc"
fi

# Case 8: a non-test script sourcing common.sh keeps the real git.
cat > "$WORKDIR/prod-script.sh" <<EOF
source "$LIB"
type -t git
EOF
kind="$(bash "$WORKDIR/prod-script.sh")"
if [ "$kind" = "file" ]; then
  common_test_pass "guard not installed for a non-test script"
else
  common_test_fail "guard not installed for a non-test script: got '$kind'"
fi

echo "PASSED: $PASSED  FAILED: $FAILED"
[ "$FAILED" -eq 0 ]
