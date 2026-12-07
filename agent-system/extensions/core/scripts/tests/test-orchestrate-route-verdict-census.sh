#!/usr/bin/env bash
# test-orchestrate-route-verdict-census.sh - Fixture-driven regression suite for
# orchestrate-route-verdict-census.sh: the removal-condition census over route_verdict_history.
#
# Structural model: test-manifest-scripts-sync.sh (common_test_pass/_fail counters, mktemp -d
# workdir with a trap EXIT cleanup via common_test_workdir_init, the script under test resolved
# SOURCE-STORE-first via common_test_resolve_subject so this suite validates logic as it is
# developed, never a possibly-stale deployed copy). Fixture state/archive files are hand-written
# JSON rather than the real specs/state.json -- this suite never touches the real specs/ tree.
#
# Exit codes: 0 -- all assertions PASS; 1 -- at least one assertion FAILED; 2 -- environment
# error (the script under test was not found at any candidate path, or jq is missing).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

CENSUS_SCRIPT="$(common_test_resolve_subject "orchestrate-route-verdict-census.sh" "source-store" \
  "$REPO_ROOT/.claude/scripts/orchestrate-route-verdict-census.sh" \
  "$SCRIPT_DIR/../orchestrate-route-verdict-census.sh")" || exit 2
common_test_declare_subject "$CENSUS_SCRIPT"

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required to build fixture JSON and is not on PATH" >&2
  exit 2
fi

PASSED=0
FAILED=0

common_test_workdir_init

# write_state <path> <active_projects_json_array_literal>
write_state() {
  local path="$1" active="$2"
  cat > "$path" <<EOF
{
  "active_projects": $active
}
EOF
}

entry() {
  # entry <verdict> <phase> -- emits one route_verdict_history object literal
  printf '{"verdict": "%s", "phase": "%s", "dispatch_seq": 1, "timestamp": "2026-01-01T00:00:00Z", "disposition": "accepted"}' "$1" "$2"
}

run_census() {
  # run_census <state_file> [<archive_file>] -- captures stdout+exit into globals
  local state_file="$1" archive_file="${2:-$WORKDIR/no-such-archive.json}"
  CENSUS_OUT="$(bash "$CENSUS_SCRIPT" "$state_file" "$archive_file" 2>&1)"
  CENSUS_RC=$?
}

# ─── Fixture 1: zero history entries ───────────────────────────────────────────────────────────
F1="$WORKDIR/f1-state.json"
write_state "$F1" '[{"project_number": 1, "route_verdict_history": []}, {"project_number": 2}]'
run_census "$F1"
if [ "$CENSUS_RC" -eq 0 ]; then
  common_test_pass "fixture1: zero entries exits 0"
else
  common_test_fail "fixture1: zero entries exits 0" "rc=$CENSUS_RC output=$CENSUS_OUT"
fi
if printf '%s\n' "$CENSUS_OUT" | grep -q "Removal condition (>=1 research-round implement_direct emission): NOT MET (observed count: 0)"; then
  common_test_pass "fixture1: NOT MET with observed count 0"
else
  common_test_fail "fixture1: NOT MET with observed count 0" "$CENSUS_OUT"
fi

# ─── Fixture 2: history containing only phased_plan ────────────────────────────────────────────
F2="$WORKDIR/f2-state.json"
write_state "$F2" "[{\"project_number\": 1, \"route_verdict_history\": [$(entry phased_plan research), $(entry phased_plan research)]}]"
run_census "$F2"
if [ "$CENSUS_RC" -eq 0 ]; then
  common_test_pass "fixture2: phased_plan-only exits 0"
else
  common_test_fail "fixture2: phased_plan-only exits 0" "rc=$CENSUS_RC output=$CENSUS_OUT"
fi
if printf '%s\n' "$CENSUS_OUT" | grep -q "^  phased_plan: 2$"; then
  common_test_pass "fixture2: by_verdict reports phased_plan: 2"
else
  common_test_fail "fixture2: by_verdict reports phased_plan: 2" "$CENSUS_OUT"
fi
if printf '%s\n' "$CENSUS_OUT" | grep -q "^  research: 2$"; then
  common_test_pass "fixture2: by_round reports research: 2"
else
  common_test_fail "fixture2: by_round reports research: 2" "$CENSUS_OUT"
fi
if printf '%s\n' "$CENSUS_OUT" | grep -q "NOT MET (observed count: 0)"; then
  common_test_pass "fixture2: NOT MET (no implement_direct present)"
else
  common_test_fail "fixture2: NOT MET (no implement_direct present)" "$CENSUS_OUT"
fi

# ─── Fixture 3: one research-round implement_direct (condition MET) ───────────────────────────
F3="$WORKDIR/f3-state.json"
write_state "$F3" "[{\"project_number\": 1, \"route_verdict_history\": [$(entry phased_plan research), $(entry implement_direct research)]}]"
run_census "$F3"
if [ "$CENSUS_RC" -eq 0 ]; then
  common_test_pass "fixture3: exits 0"
else
  common_test_fail "fixture3: exits 0" "rc=$CENSUS_RC output=$CENSUS_OUT"
fi
if printf '%s\n' "$CENSUS_OUT" | grep -q "Removal condition (>=1 research-round implement_direct emission): MET (observed count: 1)"; then
  common_test_pass "fixture3: MET with observed count 1"
else
  common_test_fail "fixture3: MET with observed count 1" "$CENSUS_OUT"
fi

# ─── Fixture 4: absent or malformed state file (exit 2) ───────────────────────────────────────
run_census "$WORKDIR/does-not-exist.json"
if [ "$CENSUS_RC" -eq 2 ]; then
  common_test_pass "fixture4a: absent state file exits 2"
else
  common_test_fail "fixture4a: absent state file exits 2" "rc=$CENSUS_RC output=$CENSUS_OUT"
fi

F4B="$WORKDIR/f4b-malformed.json"
printf 'not json at all' > "$F4B"
run_census "$F4B"
if [ "$CENSUS_RC" -eq 2 ]; then
  common_test_pass "fixture4b: malformed state file exits 2"
else
  common_test_fail "fixture4b: malformed state file exits 2" "rc=$CENSUS_RC output=$CENSUS_OUT"
fi

# ─── Fixture 5: active-plus-archive union ──────────────────────────────────────────────────────
F5_STATE="$WORKDIR/f5-state.json"
write_state "$F5_STATE" "[{\"project_number\": 1, \"route_verdict_history\": [$(entry phased_plan research)]}]"
F5_ARCHIVE="$WORKDIR/f5-archive.json"
cat > "$F5_ARCHIVE" <<EOF
{
  "archived_projects": [
    {"project_number": 2, "route_verdict_history": [$(entry implement plan)]}
  ],
  "completed_projects": [
    {"project_number": 3, "route_verdict_history": [$(entry implement_direct research)]}
  ]
}
EOF
run_census "$F5_STATE" "$F5_ARCHIVE"
if [ "$CENSUS_RC" -eq 0 ]; then
  common_test_pass "fixture5: union exits 0"
else
  common_test_fail "fixture5: union exits 0" "rc=$CENSUS_RC output=$CENSUS_OUT"
fi
if printf '%s\n' "$CENSUS_OUT" | grep -q "sources: specs/state.json, specs/archive/state.json\|sources: .*archive"; then
  common_test_pass "fixture5: sources label names both files"
else
  common_test_fail "fixture5: sources label names both files" "$CENSUS_OUT"
fi
if printf '%s\n' "$CENSUS_OUT" | grep -q "^  implement: 1$" \
  && printf '%s\n' "$CENSUS_OUT" | grep -q "^  implement_direct: 1$" \
  && printf '%s\n' "$CENSUS_OUT" | grep -q "^  phased_plan: 1$"; then
  common_test_pass "fixture5: by_verdict tallies all three sources (active + archived_projects + completed_projects)"
else
  common_test_fail "fixture5: by_verdict tallies all three sources (active + archived_projects + completed_projects)" "$CENSUS_OUT"
fi
if printf '%s\n' "$CENSUS_OUT" | grep -q "Removal condition (>=1 research-round implement_direct emission): MET (observed count: 1)"; then
  common_test_pass "fixture5: MET, counting the completed_projects-side implement_direct"
else
  common_test_fail "fixture5: MET, counting the completed_projects-side implement_direct" "$CENSUS_OUT"
fi

echo
echo "$PASSED passed, $FAILED failed"
if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
