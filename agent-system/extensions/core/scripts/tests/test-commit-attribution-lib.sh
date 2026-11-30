#!/usr/bin/env bash
# test-commit-attribution-lib.sh - Regression suite for lib/commit-attribution-lib.sh, the single
# canonical predicate answering whether a counted commit plausibly belongs to the dispatch under
# judgement (message-keyed, deny-list-over-a-broad-positive-key), consumed by both
# orchestrate-cycle-postflight.sh stall probes.
#
# Structural model: test-specs-ignore-lib.sh's library-direct testing style (source the real
# library in a scratch subshell, exercise its exported functions against a scratch git repo
# built with mktemp -d + per-fixture `git init`).
#
# Follows context/standards/shell-script-testing.md: set -uo pipefail, PASSED/FAILED counters
# with pass()/fail()/info(), mktemp -d workdir with a trap EXIT cleanup, loud-skip discipline.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error
# (library not found).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

LIB="$(common_test_resolve_subject "commit-attribution-lib.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/commit-attribution-lib.sh" \
  "$SCRIPT_DIR/../lib/commit-attribution-lib.sh")" || exit 2
common_test_declare_subject "$LIB"

PASSED=0
FAILED=0

common_test_info "Using library: $LIB"

TOP_WORKDIR="$(mktemp -d)"
# shellcheck disable=SC2329
cleanup() { [ -n "${TOP_WORKDIR:-}" ] && [ -d "$TOP_WORKDIR" ] && rm -rf "$TOP_WORKDIR"; }
trap cleanup EXIT

# task-ref-ok:begin category 6: every literal "task N" / "task N phase P" string from here
# through Case 9b below is a fixture commit-message SUBJECT, asserting commit-attribution-lib.sh's
# own message-key regex (and its deny-list) triggers -- or does not trigger -- on that specific
# literal string. A placeholder would not match the library's `[0-9]+`-anchored grep and would
# silently disable the assertion, exactly the rationale test-census-count.sh's own fixture block
# already uses for the sibling reference-pattern detector.

# commit_at <repo> <epoch_seconds> <message> [<path>]
# Commits one file (creating it if needed) at a fixed, controlled timestamp -- deterministic
# ordering relative to a chosen since_ts, no sleep-based flakiness.
commit_at() {
  local repo="$1" ts="$2" msg="$3" path="${4:-file_$3.txt}"
  path="$(echo "$path" | tr -c 'A-Za-z0-9_./' '_')"
  mkdir -p "$(dirname "$repo/$path")"
  echo "content at $ts" > "$repo/$path"
  git -C "$repo" add -- "$path" >/dev/null
  GIT_AUTHOR_DATE="@${ts}" GIT_COMMITTER_DATE="@${ts}" \
    git -C "$repo" commit -q -m "$msg"
}

# =====================================================================
# Build the primary scratch repo: specs/ tracked (ordinary case), a fixed epoch base, and a
# controlled sequence of commits before and after a chosen since_ts.
# =====================================================================
REPO="$(mktemp -d -p "$TOP_WORKDIR")"
git -C "$REPO" init -q
git -C "$REPO" config user.email "test@example.com"
git -C "$REPO" config user.name "Test Suite"
mkdir -p "$REPO/specs/570_probe"
BASE_TS=1700000000
SINCE_TS=$((BASE_TS + 1000))

commit_at "$REPO" "$BASE_TS" "initial" "specs/570_probe/seed.txt"
# Before since_ts -- must never be counted (git's own --since already excludes it).
commit_at "$REPO" "$((BASE_TS + 500))" "task 570 phase 1: before-window work" "specs/570_probe/early.txt"
# After since_ts -- a conventional agent sub-step subject.
commit_at "$REPO" "$((SINCE_TS + 100))" "task 570 phase 2: implement the thing" "specs/570_probe/a.txt"
# After since_ts -- a different task number entirely (must never be counted for task 570).
commit_at "$REPO" "$((SINCE_TS + 150))" "task 999 phase 1: unrelated task" "specs/570_probe/x.txt"
# After since_ts -- an earlier-phase closing subject (Provenance 1's measured shape).
commit_at "$REPO" "$((SINCE_TS + 200))" "task 570: create implementation plan" "specs/570_probe/b.txt"
# After since_ts -- postflight's own bookkeeping subject (Provenance 2's measured shape).
commit_at "$REPO" "$((SINCE_TS + 300))" "task 570: orchestration dispatch (implement)" "specs/570_probe/c.txt"
# After since_ts -- an unrecognized subject shape, still carrying the task marker.
commit_at "$REPO" "$((SINCE_TS + 400))" "task 570 did something nonstandard" "specs/570_probe/d.txt"

# =====================================================================
# Case 1: a conventional agent sub-step subject counts.
# =====================================================================
(
  # shellcheck disable=SC1090
  . "$LIB"
  commit_subject_is_attributed 570 implement "task 570 phase 2: implement the thing"
)
rc1=$?
if [ "$rc1" -eq 0 ]; then
  common_test_pass "conventional agent sub-step subject counts (commit_subject_is_attributed rc 0)"
else
  common_test_fail "conventional agent sub-step subject: expected rc 0, got rc ${rc1}"
fi

# =====================================================================
# Case 2: an earlier phase's closing subject does not count -- one case per phase value.
# =====================================================================
(
  # shellcheck disable=SC1090
  . "$LIB"
  commit_subject_is_attributed 570 implement "task 570: create implementation plan"
)
rc2a=$?
if [ "$rc2a" -eq 1 ]; then
  common_test_pass "phase=implement: an earlier plan-closing subject does not count"
else
  common_test_fail "phase=implement: expected rc 1 for 'create implementation plan', got rc ${rc2a}"
fi

(
  # shellcheck disable=SC1090
  . "$LIB"
  commit_subject_is_attributed 570 plan "task 570: complete research"
)
rc2b=$?
if [ "$rc2b" -eq 1 ]; then
  common_test_pass "phase=plan: an earlier research-closing subject does not count"
else
  common_test_fail "phase=plan: expected rc 1 for 'complete research', got rc ${rc2b}"
fi

(
  # shellcheck disable=SC1090
  . "$LIB"
  commit_subject_is_attributed 570 research "task 570: complete implementation"
)
rc2c=$?
if [ "$rc2c" -eq 1 ]; then
  common_test_pass "phase=research: a later implement-closing subject does not count"
else
  common_test_fail "phase=research: expected rc 1 for 'complete implementation', got rc ${rc2c}"
fi

# =====================================================================
# Case 3: each of postflight's own bookkeeping subjects does not count, regardless of phase.
# =====================================================================
for bookkeeping_subject in \
  "task 570: orchestration paused (needs_human)" \
  "task 570: orchestration dispatch (implement)" \
  "task 570: request research"; do
  (
    # shellcheck disable=SC1090
    . "$LIB"
    commit_subject_is_attributed 570 implement "$bookkeeping_subject"
  )
  rc3=$?
  if [ "$rc3" -eq 1 ]; then
    common_test_pass "postflight bookkeeping subject does not count: ${bookkeeping_subject}"
  else
    common_test_fail "postflight bookkeeping subject should not count, got rc ${rc3}: ${bookkeeping_subject}"
  fi
done

# =====================================================================
# Case 4: an unrecognized subject DOES count -- the fail-open-direction pin. Under-counting is
# the forbidden failure direction (a hard constraint: a genuine abandoned wrap-up must keep
# firing), so an unrecognized shape must count, not be silently dropped.
# =====================================================================
(
  # shellcheck disable=SC1090
  . "$LIB"
  commit_subject_is_attributed 570 implement "task 570 did something nonstandard"
)
rc4=$?
if [ "$rc4" -eq 0 ]; then
  common_test_pass "fail-open direction: an unrecognized subject counts"
else
  common_test_fail "fail-open direction: expected rc 0 (count it) for an unrecognized subject, got rc ${rc4}"
fi

# =====================================================================
# Case 5: commit_attribution_count end-to-end over the built repo, phase=implement.
# Expected attributed commits in-window: "implement the thing" (conventional) and "did something
# nonstandard" (unrecognized) = 2. Excluded: before-window, task 999 (different task), the
# plan-closing subject (Provenance 1), the bookkeeping subject (Provenance 2).
# =====================================================================
count5="$(
  # shellcheck disable=SC1090
  . "$LIB"
  commit_attribution_count "$REPO" 570 implement "$SINCE_TS"
)"
if [ "$count5" = "2" ]; then
  common_test_pass "commit_attribution_count end-to-end: attributes exactly 2 commits for phase=implement"
else
  common_test_fail "commit_attribution_count end-to-end: expected 2, got '${count5}'"
fi

# =====================================================================
# Case 6: a commit for a different task number does not count (task 999 is in-window but must
# never contribute to task 570's count -- already exercised implicitly by Case 5's exact count,
# asserted directly here too).
# =====================================================================
count6="$(
  # shellcheck disable=SC1090
  . "$LIB"
  commit_attribution_count "$REPO" 999 implement "$SINCE_TS"
)"
if [ "$count6" = "1" ]; then
  common_test_pass "a different task number's own commit count is independent (task 999 sees exactly its own 1 commit)"
else
  common_test_fail "task 999 count: expected 1, got '${count6}'"
fi

# =====================================================================
# Case 7: a commit before since_ts (dispatch_start_ts) does not count -- git's own --since
# already excludes it; asserted here as an end-to-end guarantee, not assumed.
# =====================================================================
count7="$(
  # shellcheck disable=SC1090
  . "$LIB"
  commit_attribution_count "$REPO" 570 implement "$((SINCE_TS + 10000))"
)"
if [ "$count7" = "0" ]; then
  common_test_pass "a since_ts after every in-window commit yields 0 (before-window exclusion holds)"
else
  common_test_fail "since_ts-after-everything: expected 0, got '${count7}'"
fi

# =====================================================================
# Case 8: the blind-spot pin -- a commit under a wholly gitignored specs/ tree still counts,
# because attribution is keyed on the message, never the touched path.
# =====================================================================
REPO_IGNORED="$(mktemp -d -p "$TOP_WORKDIR")"
git -C "$REPO_IGNORED" init -q
git -C "$REPO_IGNORED" config user.email "test@example.com"
git -C "$REPO_IGNORED" config user.name "Test Suite"
echo "specs/" > "$REPO_IGNORED/.gitignore"
git -C "$REPO_IGNORED" add .gitignore
GIT_AUTHOR_DATE="@${BASE_TS}" GIT_COMMITTER_DATE="@${BASE_TS}" \
  git -C "$REPO_IGNORED" commit -q -m "initial (.gitignore only)"
mkdir -p "$REPO_IGNORED/specs/570_probe"
echo "untracked, gitignored" > "$REPO_IGNORED/specs/570_probe/plan.md"
echo "tracked outside specs" > "$REPO_IGNORED/tracked.txt"
git -C "$REPO_IGNORED" add tracked.txt
GIT_AUTHOR_DATE="@$((SINCE_TS + 100))" GIT_COMMITTER_DATE="@$((SINCE_TS + 100))" \
  git -C "$REPO_IGNORED" commit -q -m "task 570 phase 1: touched a tracked path outside specs"
count8="$(
  # shellcheck disable=SC1090
  . "$LIB"
  commit_attribution_count "$REPO_IGNORED" 570 implement "$SINCE_TS"
)"
if [ "$count8" = "1" ]; then
  common_test_pass "blind-spot pin: a gitignored-specs/ repo's conventional-subject commit still counts"
else
  common_test_fail "blind-spot pin: expected 1 under a gitignored specs/ tree, got '${count8}'"
fi

# =====================================================================
# Case 9: a git failure (nonexistent repo_root) yields 0 on stdout and a zero exit, never a
# nonzero exit propagated to the caller.
# =====================================================================
NONEXISTENT_ROOT="$TOP_WORKDIR/does-not-exist-$$"
count9="$(
  # shellcheck disable=SC1090
  . "$LIB"
  commit_attribution_count "$NONEXISTENT_ROOT" 570 implement "$SINCE_TS"
)"
rc9=$?
if [ "$count9" = "0" ] && [ "$rc9" -eq 0 ]; then
  common_test_pass "git failure (nonexistent repo_root): yields 0 on stdout and a zero exit"
else
  common_test_fail "git failure: expected '0' and rc 0, got '${count9}' and rc ${rc9}"
fi

# Missing-argument fail-open: any blank required argument also yields 0, rc 0, no exit-propagation.
count9b="$(
  # shellcheck disable=SC1090
  . "$LIB"
  commit_attribution_count "" 570 implement "$SINCE_TS"
)"
rc9b=$?
if [ "$count9b" = "0" ] && [ "$rc9b" -eq 0 ]; then
  common_test_pass "fail-open: a blank repo_root argument yields 0 on stdout and a zero exit"
else
  common_test_fail "fail-open blank repo_root: expected '0' and rc 0, got '${count9b}' and rc ${rc9b}"
fi
# task-ref-ok:end

# =====================================================================
# Case 10: sourcing the library emits nothing on stdout or stderr at source time.
# =====================================================================
SOURCE_SILENT="$(
  # shellcheck disable=SC1090
  { . "$LIB"; } 2>&1
  echo "SOURCE_SILENT_MARKER"
)"
if [ "$(echo "$SOURCE_SILENT" | head -1)" = "SOURCE_SILENT_MARKER" ]; then
  common_test_pass "sourcing emits nothing on stdout or stderr at source time"
else
  common_test_fail "sourcing produced unexpected output before the marker: <<<${SOURCE_SILENT}>>>"
fi

echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
