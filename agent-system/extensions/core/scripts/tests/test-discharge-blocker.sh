#!/usr/bin/env bash
# test-discharge-blocker.sh - Regression suite for discharge-blocker.sh, the sanctioned
# human-invoked writer of a path_exists clears_when sentinel.
#
# Structural model: scripts/tests/test-orchestrate-record-decision.sh (set -uo pipefail,
# common_test_pass/fail/info helpers, PASSED/FAILED counters, deploy-tree-first/source-store
# subject resolution, a <scratch>/.claude/scripts/{under-test,deploy-root-guard,lib/common,
# lib/task-lookup-lib} tree so deploy-root-guard.sh's `*/.claude` case matches). This suite
# additionally copies issue-record.sh in (discharge-blocker.sh's own best-effort `kind: win`
# log call), which degrades to a silent no-op central_log_promote when
# lib/central-log-lib.sh is absent -- see issue-record.sh's own header for that guarantee, so
# this suite does not need to supply it.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error
# (discharge-blocker.sh or a dependency not found at any candidate path).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

SCRIPT_UNDER_TEST="$(common_test_resolve_subject "discharge-blocker.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/discharge-blocker.sh" \
  "$SCRIPT_DIR/../discharge-blocker.sh")" || exit 2
common_test_declare_subject "$SCRIPT_UNDER_TEST"
GUARD_SCRIPT="$(common_test_resolve_subject "deploy-root-guard.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/deploy-root-guard.sh" \
  "$SCRIPT_DIR/../deploy-root-guard.sh")" || exit 2
common_test_declare_subject "$GUARD_SCRIPT"
COMMON_SCRIPT="$(common_test_resolve_subject "lib/common.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/common.sh" \
  "$SCRIPT_DIR/../lib/common.sh")" || exit 2
common_test_declare_subject "$COMMON_SCRIPT"
TASK_LOOKUP_SCRIPT="$(common_test_resolve_subject "lib/task-lookup-lib.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/task-lookup-lib.sh" \
  "$SCRIPT_DIR/../lib/task-lookup-lib.sh")" || exit 2
common_test_declare_subject "$TASK_LOOKUP_SCRIPT"
ISSUE_RECORD_SCRIPT="$(common_test_resolve_subject "issue-record.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/issue-record.sh" \
  "$SCRIPT_DIR/../issue-record.sh")" || exit 2
common_test_declare_subject "$ISSUE_RECORD_SCRIPT"

PASSED=0
FAILED=0

TOP_WORKDIR="$(mktemp -d)"
cleanup() { [ -n "${TOP_WORKDIR:-}" ] && [ -d "$TOP_WORKDIR" ] && rm -rf "$TOP_WORKDIR"; }
trap cleanup EXIT

# build_scratch -- builds an isolated <scratch>/.claude/scripts/{...} + <scratch>/specs/ tree
# with one active project (number 1, dir specs/001_demo_task/) carrying <handoff_json> as its
# live .orchestrator-handoff.json. Echoes the scratch root on stdout. Never touches the live
# repo's own specs/.
build_scratch() {
  local handoff_json="$1"
  local scratch
  scratch="$(mktemp -d -p "$TOP_WORKDIR")"
  mkdir -p "$scratch/.claude/scripts/lib" "$scratch/specs/001_demo_task"
  cp "$SCRIPT_UNDER_TEST" "$scratch/.claude/scripts/discharge-blocker.sh"
  cp "$GUARD_SCRIPT" "$scratch/.claude/scripts/deploy-root-guard.sh"
  cp "$COMMON_SCRIPT" "$scratch/.claude/scripts/lib/common.sh"
  cp "$TASK_LOOKUP_SCRIPT" "$scratch/.claude/scripts/lib/task-lookup-lib.sh"
  cp "$ISSUE_RECORD_SCRIPT" "$scratch/.claude/scripts/issue-record.sh"
  chmod +x "$scratch/.claude/scripts/discharge-blocker.sh" "$scratch/.claude/scripts/issue-record.sh"
  cat > "$scratch/specs/state.json" <<EOF
{
  "active_projects": [
    {"project_number": 1, "project_name": "demo_task", "status": "implementing"}
  ]
}
EOF
  if [ -n "$handoff_json" ]; then
    printf '%s' "$handoff_json" > "$scratch/specs/001_demo_task/.orchestrator-handoff.json"
  fi
  echo "$scratch"
}

# run_db <scratch> [args...] -- invokes discharge-blocker.sh from the scratch's .claude tree.
run_db() {
  local scratch="$1"; shift
  bash "$scratch/.claude/scripts/discharge-blocker.sh" "$@"
}

# recompute_identity <handoff_json> -- echoes the expected 16-hex digest for a one-blocker
# handoff, using the identical shape orchestrate-cycle-postflight.sh's blocker-bearing-partial
# arm uses (and discharge-blocker.sh's header documents): sorted "phase|target" list, joined
# with ",", sha256sum, first 16 hex characters.
recompute_identity() {
  local handoff_json="$1"
  local raw
  raw="$(echo "$handoff_json" | jq -r '[.blockers[]? | if type == "object" then "\(.phase // "")|\(if (.target // "") != "" then .target else (.description // "") end)" else "|" + tostring end] | sort | join(",")')"
  printf '%s' "$raw" | sha256sum | awk '{print substr($1,1,16)}'
}

ONE_BLOCKER_HANDOFF='{"task": 1, "status": "partial", "blockers": [{"phase": 2, "target": "fork dependency fix lands"}]}'
EXPECTED_IDENTITY="$(recompute_identity "$ONE_BLOCKER_HANDOFF")"
SENTINEL_REL="specs/001_demo_task/.blocker-discharged-$EXPECTED_IDENTITY"

# =====================================================================================
# Case (a): identity match -- sentinel created at the expected path with the correct content;
# exit 0.
# =====================================================================================
{
  scratch="$(build_scratch "$ONE_BLOCKER_HANDOFF")"
  sentinel="$scratch/$SENTINEL_REL"
  if run_db "$scratch" 1 "$EXPECTED_IDENTITY" >/dev/null 2>&1; then
    if [ -f "$sentinel" ] \
      && jq -e --argjson t 1 --arg id "$EXPECTED_IDENTITY" \
        '.task == $t and .blocker_identity == $id and (.discharged_at | type) == "string"' \
        "$sentinel" >/dev/null 2>&1; then
      common_test_pass "(a) identity-match: sentinel created at the expected path with task/blocker_identity/discharged_at"
    else
      common_test_fail "(a) identity-match: sentinel missing or malformed: $(cat "$sentinel" 2>/dev/null || echo '<absent>')"
    fi
  else
    common_test_fail "(a) identity-match: expected exit 0, got nonzero"
  fi
}

# =====================================================================================
# Case (b): identity mismatch -- refused with exit 2, no sentinel written.
# =====================================================================================
{
  scratch="$(build_scratch "$ONE_BLOCKER_HANDOFF")"
  sentinel="$scratch/$SENTINEL_REL"
  rc=0
  run_db "$scratch" 1 "0000000000000000" >/dev/null 2>&1 || rc=$?
  if [ "$rc" -eq 2 ] && [ ! -f "$sentinel" ]; then
    common_test_pass "(b) identity-mismatch: refused with exit 2, no sentinel written"
  else
    common_test_fail "(b) identity-mismatch: rc=$rc sentinel_exists=$([ -f "$sentinel" ] && echo yes || echo no)"
  fi
}

# =====================================================================================
# Case (c): missing live handoff -- refused with exit 1, no sentinel written.
# =====================================================================================
{
  scratch="$(build_scratch "")"
  sentinel="$scratch/$SENTINEL_REL"
  rc=0
  run_db "$scratch" 1 "$EXPECTED_IDENTITY" >/dev/null 2>&1 || rc=$?
  if [ "$rc" -eq 1 ] && [ ! -f "$sentinel" ]; then
    common_test_pass "(c) missing-handoff: refused with exit 1, no sentinel written"
  else
    common_test_fail "(c) missing-handoff: rc=$rc sentinel_exists=$([ -f "$sentinel" ] && echo yes || echo no)"
  fi
}

# =====================================================================================
# Case (d): a handoff with no blockers[] at all -- refused with exit 1, no sentinel written.
# =====================================================================================
{
  no_blockers_handoff='{"task": 1, "status": "implemented", "blockers": []}'
  scratch="$(build_scratch "$no_blockers_handoff")"
  sentinel="$scratch/$SENTINEL_REL"
  rc=0
  run_db "$scratch" 1 "$EXPECTED_IDENTITY" >/dev/null 2>&1 || rc=$?
  if [ "$rc" -eq 1 ] && [ ! -f "$sentinel" ]; then
    common_test_pass "(d) no-blockers: refused with exit 1, no sentinel written"
  else
    common_test_fail "(d) no-blockers: rc=$rc sentinel_exists=$([ -f "$sentinel" ] && echo yes || echo no)"
  fi
}

# =====================================================================================
# Case (e): idempotent re-run -- a second call with the same matching identity exits 0 and
# leaves the sentinel's content byte-identical (no second write clobbers the first).
# =====================================================================================
{
  scratch="$(build_scratch "$ONE_BLOCKER_HANDOFF")"
  sentinel="$scratch/$SENTINEL_REL"
  run_db "$scratch" 1 "$EXPECTED_IDENTITY" >/dev/null 2>&1
  before="$(cat "$sentinel")"
  rc=0
  run_db "$scratch" 1 "$EXPECTED_IDENTITY" >/dev/null 2>&1 || rc=$?
  after="$(cat "$sentinel")"
  if [ "$rc" -eq 0 ] && [ "$before" = "$after" ]; then
    common_test_pass "(e) idempotent-rerun: second call exits 0 and leaves sentinel content byte-identical"
  else
    common_test_fail "(e) idempotent-rerun: rc=$rc before=$before after=$after"
  fi
}

# =====================================================================================
# Case (f): unresolvable task number -- exits nonzero, no sentinel written.
# =====================================================================================
{
  scratch="$(build_scratch "$ONE_BLOCKER_HANDOFF")"
  rc=0
  run_db "$scratch" 999 "$EXPECTED_IDENTITY" >/dev/null 2>&1 || rc=$?
  if [ "$rc" -ne 0 ]; then
    common_test_pass "(f) unresolvable-task: exited nonzero when the task number resolves to no entry"
  else
    common_test_fail "(f) unresolvable-task: expected nonzero exit, got exit 0"
  fi
}

echo ""
echo "=== Results: $PASSED passed, $FAILED failed ==="
if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
