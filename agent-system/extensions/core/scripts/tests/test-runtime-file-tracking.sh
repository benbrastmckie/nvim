#!/usr/bin/env bash
# test-runtime-file-tracking.sh - Regression suite for check-runtime-file-tracking.sh and its
# canonical class definition, scripts/lib/runtime-file-patterns.sh.
#
# This suite is the executable demonstration of the class-defect this task closes: a live
# `specs/.deploy-lock/owner` was force-tracked into commit 96fb00a40 because three independent
# enumerations of the "ephemeral orchestrator runtime state" class had drifted out of sync, and
# the one lint that exists to catch exactly this (check-runtime-file-tracking.sh) was itself one
# of the drifted enumerations. Case 1/2 below reproduce that exact incident end-to-end (tracked
# -> FAIL with the correct `git rm -r --cached` remediation -> untracked -> PASS) in a disposable
# scratch repo, never against this repo's own history or tree. Case 3 is the doc-sync pin that
# makes the markdown "Consumer Repo Setup" block (which cannot `source` a bash lib) provably
# agree with the lib. Case 4 protects the MUST NOT (durable provenance must never be gitignored).
# Case 5 asserts the lib's own arrays stay 1:1 by construction.
#
# Structural model: context/standards/shell-script-testing.md (PASSED/FAILED counters,
# pass()/fail()/info() helpers, mktemp -d scratch repo, never resolves against the live tree --
# every git operation below runs with cwd pinned to a disposable scratch repo, never this
# repository's own specs/ tree).
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error (git,
# the script under test, or the lib not found).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

# Deploy-tree-first / source-store-fallback resolution, matching every other consumer of this
# script/lib pair (see check-runtime-file-tracking.sh's own header). All three paths
# (check script, lib, standards doc) are resolved from the SAME tree root together, never mixed
# -- a deployed tree that has not yet been regenerated (e.g. mid-implementation, before this
# task's own Phase 7 redeploy) would otherwise pair a stale deployed standards doc against a
# freshly-edited source-store lib and fail Case 3 for a reason unrelated to doc-sync.
TREE_ROOTS=(
  "$REPO_ROOT/.claude"
  "$REPO_ROOT/agent-system/extensions/core"
)
CHECK_SCRIPT=""
RUNTIME_LIB=""
STANDARDS_FILE=""
for root in "${TREE_ROOTS[@]}"; do
  candidate_script="$root/scripts/check-runtime-file-tracking.sh"
  candidate_lib="$root/scripts/lib/runtime-file-patterns.sh"
  candidate_standards="$root/context/standards/orchestrator-runtime-files.md"
  if [[ -f "$candidate_script" && -f "$candidate_lib" && -f "$candidate_standards" ]]; then
    CHECK_SCRIPT="$candidate_script"
    RUNTIME_LIB="$candidate_lib"
    STANDARDS_FILE="$candidate_standards"
    break
  fi
done
if [[ -z "$CHECK_SCRIPT" ]]; then
  echo "ERROR: no tree root has check-runtime-file-tracking.sh, lib/runtime-file-patterns.sh, AND orchestrator-runtime-files.md all present together:" >&2
  for root in "${TREE_ROOTS[@]}"; do
    echo "  $root" >&2
  done
  exit 2
fi

PASSED=0
FAILED=0


common_test_workdir_init

git_commit() {
  local repo="$1" msg="$2"
  git -C "$repo" -c user.email="test@test.local" -c user.name="runtime-file-tracking-test" \
    commit -q -m "$msg"
}

# =====================================================================
# Case 1 + 2 (the ACCEPTANCE demonstration): tracked specs/.deploy-lock/owner -> FAIL with the
# generalized `git rm -r --cached` remediation -> untracked -> PASS, file left on disk throughout.
# =====================================================================
REPRO="$WORKDIR/repro-repo"
mkdir -p "$REPRO"
git -C "$REPRO" init -q
# shellcheck disable=SC1090,SC1091
. "$RUNTIME_LIB"
runtime_ignore_block > "$REPRO/.gitignore"
git -C "$REPRO" add .gitignore
git_commit "$REPRO" "scratch init: onboarded consumer .gitignore"

mkdir -p "$REPRO/specs/.deploy-lock"
{ echo "pid=1"; echo "claimed_at=$(date +%s)"; echo "session=test"; } > "$REPRO/specs/.deploy-lock/owner"
git -C "$REPRO" add -f specs/.deploy-lock/owner
git_commit "$REPRO" "force-track a live deploy mutex (reproduces commit 96fb00a40)"

common_test_info "Case 1: running check-runtime-file-tracking.sh against a repo with a tracked specs/.deploy-lock/owner"
case1_output="$(cd "$REPRO" && bash "$CHECK_SCRIPT" 2>&1)"
case1_exit=$?
if [[ "$case1_exit" -eq 1 ]]; then
  common_test_pass "Case 1: exit 1 on a tracked ephemeral-class file"
else
  common_test_fail "Case 1: expected exit 1, got $case1_exit"
fi
if echo "$case1_output" | grep -qF 'git rm -r --cached "specs/.deploy-lock"'; then
  common_test_pass "Case 1: output names the -r (directory) remediation form for specs/.deploy-lock"
else
  common_test_fail "Case 1: output did NOT contain the expected 'git rm -r --cached \"specs/.deploy-lock\"' line:"
  echo "$case1_output" | sed 's/^/    /'
fi
# The narrower, un-generalized form the pre-existing branch would have printed for anything
# other than `.lock/` -- must NOT appear, or the remediation branch was not actually generalized.
if echo "$case1_output" | grep -qF 'git rm --cached "specs/.deploy-lock/owner"'; then
  common_test_fail "Case 1: output contains the un-generalized plain-file remediation form (missing -r)"
else
  common_test_pass "Case 1: un-generalized plain-file remediation form is absent"
fi

common_test_info "Case 2: untracking specs/.deploy-lock (git rm -r --cached, file stays on disk)"
(cd "$REPRO" && git rm -r --cached specs/.deploy-lock >/dev/null)
git_commit "$REPRO" "untrack specs/.deploy-lock/"
if [[ -f "$REPRO/specs/.deploy-lock/owner" ]]; then
  common_test_pass "Case 2: specs/.deploy-lock/owner is still present on disk after untracking"
else
  common_test_fail "Case 2: specs/.deploy-lock/owner was removed from disk by the untrack -- must never happen"
fi
case2_output="$(cd "$REPRO" && bash "$CHECK_SCRIPT" 2>&1)"
case2_exit=$?
if [[ "$case2_exit" -eq 0 ]] && echo "$case2_output" | grep -q 'PASS'; then
  common_test_pass "Case 2: exit 0 / PASS after untracking"
else
  common_test_fail "Case 2: expected exit 0 and a PASS line after untracking, got exit $case2_exit:"
  echo "$case2_output" | sed 's/^/    /'
fi

# =====================================================================
# Case 3 (doc-sync pin for scope decision (d)): the markdown "Consumer Repo Setup" fenced block
# is byte-identical to runtime_ignore_block()'s output. This is the mechanism that makes the
# markdown site -- which cannot `source` a bash lib -- provably agree with it.
# =====================================================================
common_test_info "Case 3: extracting the fenced gitignore block from $STANDARDS_FILE"
extracted_block="$(awk '/^```gitignore$/{flag=1; next} /^```$/{if(flag){flag=0}} flag' "$STANDARDS_FILE")"
lib_block="$(runtime_ignore_block)"
if [[ "$extracted_block" == "$lib_block" ]]; then
  common_test_pass "Case 3: the standards file's Consumer Repo Setup block is byte-identical to runtime_ignore_block()"
else
  common_test_fail "Case 3: the standards file's block DIFFERS from runtime_ignore_block() -- doc-sync pin broken"
  diff <(echo "$extracted_block") <(echo "$lib_block") | sed 's/^/    /' || true
fi

# =====================================================================
# Case 4 (Check C guard): a repo whose .gitignore over-ignores .orchestrator-handoff.json must
# fail Check C -- protects the MUST NOT from a future over-broad pattern added to the lib.
# =====================================================================
OVERBROAD="$WORKDIR/overbroad-repo"
mkdir -p "$OVERBROAD"
git -C "$OVERBROAD" init -q
{
  runtime_ignore_block
  echo "**/.orchestrator-handoff.json"
} > "$OVERBROAD/.gitignore"
git -C "$OVERBROAD" add .gitignore
git_commit "$OVERBROAD" "scratch init: over-broad .gitignore ignoring durable provenance"

common_test_info "Case 4: running check-runtime-file-tracking.sh against a repo that over-ignores .orchestrator-handoff.json"
case4_output="$(cd "$OVERBROAD" && bash "$CHECK_SCRIPT" 2>&1)"
case4_exit=$?
if [[ "$case4_exit" -eq 1 ]] && echo "$case4_output" | grep -q 'Check C FAILED'; then
  common_test_pass "Case 4: Check C fails when .orchestrator-handoff.json is ignored"
else
  common_test_fail "Case 4: expected exit 1 with 'Check C FAILED', got exit $case4_exit:"
  echo "$case4_output" | sed 's/^/    /'
fi

# =====================================================================
# Case 5 (lib construction invariant): every member has exactly one probe and one regex --
# the two derived lists (EPHEMERAL_PROBES / b_patterns in check-runtime-file-tracking.sh) are 1:1
# with the lib's membership by construction, not by discipline.
# =====================================================================
common_test_info "Case 5: checking RUNTIME_FILE_IDS / RUNTIME_FILE_PATTERNS / RUNTIME_FILE_PROBES / RUNTIME_FILE_B_REGEX / RUNTIME_FILE_IS_DIR / RUNTIME_FILE_DIR_BASENAME are all the same length"
id_count="${#RUNTIME_FILE_IDS[@]}"
all_equal=true
for arr_name in RUNTIME_FILE_PATTERNS RUNTIME_FILE_PROBES RUNTIME_FILE_B_REGEX RUNTIME_FILE_IS_DIR RUNTIME_FILE_DIR_BASENAME; do
  declare -n arr_ref="$arr_name"
  if [[ "${#arr_ref[@]}" -ne "$id_count" ]]; then
    all_equal=false
    common_test_fail "Case 5: $arr_name has ${#arr_ref[@]} entries, expected $id_count (matching RUNTIME_FILE_IDS)"
  fi
  unset -n arr_ref
done
if [[ "$all_equal" == "true" ]]; then
  common_test_pass "Case 5: all six parallel arrays have $id_count entries (1:1 by construction)"
fi
if [[ "$id_count" -eq 32 ]]; then
  common_test_pass "Case 5: lib carries exactly 32 class members (11 pre-existing + .dispatch/ + 4 gaps + tmp + deploy-ledger + orchestration + decisions-lock + issues-lock + metrics-lock + runs-lock + observations-lock + central-errors-lock + gate-cache + gate-lock + untracked-backup + plan-revised + progress + blocker-research + spawn-return)"
else
  common_test_fail "Case 5: expected 32 class members, found $id_count"
fi

# =====================================================================
# Case 8 (probe-vs-regex invariant): every member's RUNTIME_FILE_PROBES entry must match its own
# RUNTIME_FILE_B_REGEX entry under `grep -E` -- an enumerated member whose probe does not match
# its own regex is unpoliced by Check B even though it is "in" the class. This is the guard that
# would have caught the gate-cache/gate-lock defect (both carried a doubled-backslash regex that
# could never match a real path) before this task repaired it; it must report zero failures now.
# =====================================================================
common_test_info "Case 8: every RUNTIME_FILE_PROBES entry matches its own RUNTIME_FILE_B_REGEX entry"
probe_regex_fail=0
for idx in "${!RUNTIME_FILE_IDS[@]}"; do
  if ! grep -Eq "${RUNTIME_FILE_B_REGEX[$idx]}" <<< "${RUNTIME_FILE_PROBES[$idx]}"; then
    probe_regex_fail=$((probe_regex_fail + 1))
    common_test_fail "Case 8: member '${RUNTIME_FILE_IDS[$idx]}' (idx $idx) probe '${RUNTIME_FILE_PROBES[$idx]}' does NOT match its own regex '${RUNTIME_FILE_B_REGEX[$idx]}'"
  fi
done
if [[ "$probe_regex_fail" -eq 0 ]]; then
  common_test_pass "Case 8: all $id_count members' probes match their own Check B regex"
fi

# =====================================================================
# Case 6 (posture-aware Check C skip): a repo whose whole specs/ tree is gitignored by design
# (the fresh-repo default) makes Check C's "provenance is not ignored" assertion inapplicable --
# the check is SKIPPED (named, not silent), and the run still exits 0 via Checks A and B.
# =====================================================================
IGNOREDTREE="$WORKDIR/ignored-tree-repo"
mkdir -p "$IGNOREDTREE"
git -C "$IGNOREDTREE" init -q
echo "/specs/" > "$IGNOREDTREE/.gitignore"
git -C "$IGNOREDTREE" add .gitignore
git_commit "$IGNOREDTREE" "scratch init: whole specs/ tree ignored by design"
# `git check-ignore -q -- specs` (the bare-path form specs_tree_is_gitignored() consults) only
# reports "ignored" for a path that exists on disk -- a nonexistent `specs` answers "not
# ignored" regardless of any matching pattern. The directory must exist for this fixture to
# exercise the posture predicate at all.
mkdir -p "$IGNOREDTREE/specs"

common_test_info "Case 6: posture-aware Check C SKIP on a whole-tree-ignored repo"
case6_output="$(cd "$IGNOREDTREE" && bash "$CHECK_SCRIPT" 2>&1)"
case6_exit=$?
if [[ "$case6_exit" -eq 0 ]]; then
  common_test_pass "Case 6: exit 0 on the whole-tree-ignored posture"
else
  common_test_fail "Case 6: expected exit 0, got $case6_exit:"
  echo "$case6_output" | sed 's/^/    /'
fi
if echo "$case6_output" | grep -q 'Check C SKIPPED'; then
  common_test_pass "Case 6: a named Check C SKIPPED line is present"
else
  common_test_fail "Case 6: expected a named Check C SKIPPED line, got:"
  echo "$case6_output" | sed 's/^/    /'
fi
if echo "$case6_output" | grep -q 'Check A passed' && echo "$case6_output" | grep -q 'Check B passed'; then
  common_test_pass "Case 6: Checks A and B are both reported as passed"
else
  common_test_fail "Case 6: Checks A/B not both reported as passed:"
  echo "$case6_output" | sed 's/^/    /'
fi
if echo "$case6_output" | grep -q 'all three checks passed'; then
  common_test_fail "Case 6: summary wrongly reported 'all three checks passed' for a SKIPped Check C"
else
  common_test_pass "Case 6: summary does not claim 'all three checks passed' when Check C was skipped"
fi

# =====================================================================
# Case 7 (Check B scope): a runtime-shaped file tracked OUTSIDE specs/ is source (a test fixture
# reproducing a task directory), not live runtime state, so Check B passes; the same shape
# tracked under specs/ still fails.
# =====================================================================
FIXTUREREPO="$WORKDIR/fixture-outside-specs-repo"
mkdir -p "$FIXTUREREPO/test/fixtures/tree/817_example/.lock"
git -C "$FIXTUREREPO" init -q
runtime_ignore_block > "$FIXTUREREPO/.gitignore"
echo '{}' > "$FIXTUREREPO/test/fixtures/tree/817_example/.lock/holder.json"
echo '{}' > "$FIXTUREREPO/test/fixtures/tree/817_example/.orchestrator-loop-guard"
git -C "$FIXTUREREPO" add .gitignore
git -C "$FIXTUREREPO" add -f test/fixtures/tree/817_example/.lock/holder.json \
  test/fixtures/tree/817_example/.orchestrator-loop-guard
git_commit "$FIXTUREREPO" "track runtime-shaped test fixtures outside specs/"

common_test_info "Case 7: Check B is scoped to specs/"
case7_output="$(cd "$FIXTUREREPO" && bash "$CHECK_SCRIPT" 2>&1)"
case7_exit=$?
if [[ "$case7_exit" -eq 0 ]] && echo "$case7_output" | grep -q 'Check B passed'; then
  common_test_pass "Case 7: runtime-shaped fixtures tracked outside specs/ do not fail Check B"
else
  common_test_fail "Case 7: expected exit 0 and 'Check B passed', got exit $case7_exit:"
  echo "$case7_output" | grep -a "FAIL" | sed 's/^/    /'
fi
mkdir -p "$FIXTUREREPO/specs/817_example"
echo '{}' > "$FIXTUREREPO/specs/817_example/.orchestrator-loop-guard"
git -C "$FIXTUREREPO" add -f specs/817_example/.orchestrator-loop-guard
case7b_output="$(cd "$FIXTUREREPO" && bash "$CHECK_SCRIPT" 2>&1)"
case7b_exit=$?
if [[ "$case7b_exit" -eq 1 ]] \
    && echo "$case7b_output" | grep -qF 'git rm --cached "specs/817_example/.orchestrator-loop-guard"'; then
  common_test_pass "Case 7: the same shape tracked under specs/ still fails Check B"
else
  common_test_fail "Case 7: expected exit 1 naming the specs/ path, got exit $case7b_exit"
fi

# =====================================================================
# Case 9 (mixed posture): a repo whose whole specs/ tree is gitignored by design, like Case 6,
# but which ALSO force-tracks one specific file beneath that ignored tree (a consumer that
# force-adds a specific state file into an otherwise-ignored specs/). Before the
# specs_tree_is_gitignored() --no-index fix, the one tracked file made the plain index-aware
# `git check-ignore -q -- specs` report "not ignored" for the WHOLE TREE, which routed this
# posture into Check C's ordinary probe loop instead of the SKIP branch -- and since the
# synthetic DURABLE_PROBES path is itself untracked, the loop then correctly matched the
# whole-tree .gitignore pattern against it and reported a FALSE Check C FAILED, even though the
# posture is the same "whole-tree-ignored by design" posture Case 6 already covers. Check C must
# still report SKIPPED (not FAILED) here, and the run must still exit 0.
# =====================================================================
MIXEDTREE="$WORKDIR/mixed-posture-repo"
mkdir -p "$MIXEDTREE"
git -C "$MIXEDTREE" init -q
echo "/specs/" > "$MIXEDTREE/.gitignore"
git -C "$MIXEDTREE" add .gitignore
mkdir -p "$MIXEDTREE/specs/000_mixed_posture_probe"
echo '{"active_projects":[]}' > "$MIXEDTREE/specs/state.json"
git -C "$MIXEDTREE" add -f specs/state.json
git_commit "$MIXEDTREE" "scratch init: whole specs/ tree ignored by design, one file force-tracked"

common_test_info "Case 9: posture-aware Check C SKIP on a mixed-posture repo (tree ignored, one file force-tracked)"
case9_output="$(cd "$MIXEDTREE" && bash "$CHECK_SCRIPT" 2>&1)"
case9_exit=$?
if [[ "$case9_exit" -eq 0 ]]; then
  common_test_pass "Case 9: exit 0 on the mixed posture"
else
  common_test_fail "Case 9: expected exit 0, got $case9_exit:"
  echo "$case9_output" | sed 's/^/    /'
fi
if echo "$case9_output" | grep -q 'Check C SKIPPED'; then
  common_test_pass "Case 9: a named Check C SKIPPED line is present despite the force-tracked file beneath the ignored tree"
else
  common_test_fail "Case 9: expected a named Check C SKIPPED line, got:"
  echo "$case9_output" | sed 's/^/    /'
fi
if echo "$case9_output" | grep -q 'Check C FAILED'; then
  common_test_fail "Case 9: Check C FAILED appeared -- the mixed-posture regression this phase fixes"
else
  common_test_pass "Case 9: Check C FAILED does not appear"
fi

# =====================================================================
echo ""
echo "Results: $PASSED passed, $FAILED failed"
if [[ "$FAILED" -eq 0 ]]; then
  exit 0
else
  exit 1
fi
