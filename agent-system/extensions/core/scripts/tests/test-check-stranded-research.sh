#!/usr/bin/env bash
# test-check-stranded-research.sh - Fixture-driven regression suite for
# check-stranded-research.sh, proving the always-exit-0 advisory contract holds in BOTH the
# fires and does-not-fire directions -- an explicit `$?`-is-0 assertion accompanies every case,
# since this check's entire design point is that a finding must never change its own exit code.
#
# Cases:
#   No-state-json fixture (prerequisite degrade path) -- a mktemp -d root with no specs/state.json
#     at all (the same shape assess-repo-health.sh's own fixtures use). Asserts
#     stranded_research_count == 0, stranded_research_tasks == [], and exit 0.
#   Clean control -- a researched project with a report artifact and a .return-meta.json naming
#     a resolved landing target. Asserts NOT flagged (acceptance: "A task at [RESEARCHED] that
#     names a landing target is NOT flagged").
#   Fires-direction fixture -- a researched project with a report artifact and no landing_target
#     at all in its .return-meta.json. Asserts flagged, by project_number/project_name, with
#     the concrete report path listed in vehicle_artifact_paths.
#   Located-obstruction fixture (R1) -- resolved: false with a complete four-part obstruction
#     object. Asserts NOT flagged -- task-creation-standard.md's own "not a stranding" language.
#   Malformed-obstruction fixture -- resolved: false with an obstruction object missing parts
#     (only two of four populated). Asserts flagged -- malformed, not located.
#   Declared-abandonment fixture (R2) -- declared_abandon_on_completion: true, no landing_target
#     at all. Asserts NOT flagged regardless of the missing landing_target.
#   Non-researched-status fixture -- same vehicle-only shape, status "planned" instead of
#     "researched". Asserts NOT flagged.
#   Non-vehicle-only fixture -- a researched project carrying a report artifact AND a plan
#     artifact. Asserts NOT flagged (it already landed more than a vehicle).
#   Combined-backlog fixture -- all of the above planted in one specs/state.json, asserting the
#     count and the exact flagged set in one pass (the shape assess-repo-health.sh's own merge
#     will see in practice).
#   Human-mode smoke case -- the same combined backlog in default (non --json) mode, asserting
#     the count line, both flagged projects' numbers/names, the concrete report path, and the
#     repository-conditional archival-loss phrasing all appear in stdout, and exit 0.
#
# Structural model: scripts/tests/test-assess-repo-health.sh (pass()/fail()/info() helpers via
# common.sh, PASSED/FAILED integer counters, deploy-tree-first/source-store-fallback resolution,
# mktemp -d fixture roots, exit 0 on all-pass / exit 1 on any-fail).
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error
# (check-stranded-research.sh not found at any candidate path, or jq unavailable).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

TOOL="$(common_test_resolve_subject "check-stranded-research.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/check-stranded-research.sh" \
  "$SCRIPT_DIR/../check-stranded-research.sh")" || exit 2
common_test_declare_subject "$TOOL"

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq not available; cannot exercise check-stranded-research.sh" >&2
  exit 2
fi

PASSED=0
FAILED=0

common_test_workdir_init

# plant_project_dir <root> <padded_num> <project_name> -- creates specs/<padded>_<name>/ under
# <root>, with a reports/ subdirectory and a placeholder report file, so the planted artifact
# path actually resolves (this script never asserts existence of the artifact file itself, but a
# real fixture should still look like a real task directory).
plant_project_dir() {
  local root="$1" padded="$2" name="$3"
  mkdir -p "$root/specs/${padded}_${name}/reports"
  echo "placeholder report" > "$root/specs/${padded}_${name}/reports/01_${name}.md"
}

assert_exit_zero() {
  local actual="$1" label="$2"
  if [ "$actual" -eq 0 ]; then
    common_test_pass "$label: exit code is 0"
  else
    common_test_fail "$label: exit code is $actual, expected 0 (the advisory contract requires ALWAYS 0)"
  fi
}

# =====================================================================
# No-state-json fixture: a mktemp -d root with no specs/ tree at all.
# =====================================================================
NOSTATE_DIR="$WORKDIR/nostate"
mkdir -p "$NOSTATE_DIR"

NOSTATE_OUT="$(bash "$TOOL" --root "$NOSTATE_DIR" --json 2>"$WORKDIR/nostate_stderr")"
NOSTATE_RC=$?
assert_exit_zero "$NOSTATE_RC" "no-state-json fixture"
if echo "$NOSTATE_OUT" | jq -e '.stranded_research_count == 0 and .stranded_research_tasks == []' >/dev/null 2>&1; then
  common_test_pass "no-state-json fixture: count 0, tasks [] (degrade path assess-repo-health.sh's own fixtures depend on)"
else
  common_test_fail "no-state-json fixture: did not degrade to count 0 / tasks [] (got: $NOSTATE_OUT)"
fi

# =====================================================================
# Combined-backlog fixture: every case planted in one specs/state.json, exercised together so
# the suite also proves cross-project independence (one project's disposition never leaks into
# another's). project_number 1 through 7 below map 1:1 onto the case list in this file's header.
# =====================================================================
BACKLOG_DIR="$WORKDIR/backlog"
mkdir -p "$BACKLOG_DIR/specs"

plant_project_dir "$BACKLOG_DIR" "001" "fires_task"
plant_project_dir "$BACKLOG_DIR" "002" "obstruction_task"
plant_project_dir "$BACKLOG_DIR" "003" "malformed_obstruction_task"
plant_project_dir "$BACKLOG_DIR" "004" "abandon_task"
plant_project_dir "$BACKLOG_DIR" "005" "other_status_task"
plant_project_dir "$BACKLOG_DIR" "006" "non_vehicle_task"
plant_project_dir "$BACKLOG_DIR" "007" "named_target_task"

cat > "$BACKLOG_DIR/specs/state.json" <<EOF
{
  "next_project_number": 8,
  "active_projects": [
    {
      "project_number": 1,
      "project_name": "fires_task",
      "status": "researched",
      "artifacts": [{"type": "report", "path": "specs/001_fires_task/reports/01_fires_task.md", "summary": "x"}]
    },
    {
      "project_number": 2,
      "project_name": "obstruction_task",
      "status": "researched",
      "artifacts": [{"type": "report", "path": "specs/002_obstruction_task/reports/01_obstruction_task.md", "summary": "x"}]
    },
    {
      "project_number": 3,
      "project_name": "malformed_obstruction_task",
      "status": "researched",
      "artifacts": [{"type": "report", "path": "specs/003_malformed_obstruction_task/reports/01_malformed_obstruction_task.md", "summary": "x"}]
    },
    {
      "project_number": 4,
      "project_name": "abandon_task",
      "status": "researched",
      "declared_abandon_on_completion": true,
      "declared_abandon_reason": "report-only by design",
      "artifacts": [{"type": "report", "path": "specs/004_abandon_task/reports/01_abandon_task.md", "summary": "x"}]
    },
    {
      "project_number": 5,
      "project_name": "other_status_task",
      "status": "planned",
      "artifacts": [{"type": "report", "path": "specs/005_other_status_task/reports/01_other_status_task.md", "summary": "x"}]
    },
    {
      "project_number": 6,
      "project_name": "non_vehicle_task",
      "status": "researched",
      "artifacts": [
        {"type": "report", "path": "specs/006_non_vehicle_task/reports/01_non_vehicle_task.md", "summary": "x"},
        {"type": "plan", "path": "specs/006_non_vehicle_task/plans/01_non_vehicle_task.md", "summary": "x"}
      ]
    },
    {
      "project_number": 7,
      "project_name": "named_target_task",
      "status": "researched",
      "artifacts": [{"type": "report", "path": "specs/007_named_target_task/reports/01_named_target_task.md", "summary": "x"}]
    }
  ]
}
EOF

# project_number 1: fires -- no .return-meta.json at all (an absent file is accumulated as a
# finding).

# project_number 2: a COMPLETE located obstruction (R1) -- must NOT fire.
cat > "$BACKLOG_DIR/specs/002_obstruction_task/.return-meta.json" <<'EOF'
{
  "status": "researched",
  "landing_target": {
    "resolved": false,
    "kind": null,
    "target": null,
    "obstruction": {
      "sought": "a library module to extend",
      "candidates_examined": "two modules were checked and rejected as the wrong layer",
      "resolution_condition": "a replacement module lands",
      "resolver": "a follow-up task, not yet created"
    }
  }
}
EOF

# project_number 3: a MALFORMED obstruction (only two of four parts populated) -- must fire.
cat > "$BACKLOG_DIR/specs/003_malformed_obstruction_task/.return-meta.json" <<'EOF'
{
  "status": "researched",
  "landing_target": {
    "resolved": false,
    "kind": null,
    "target": null,
    "obstruction": {
      "sought": "a library module to extend",
      "candidates_examined": ""
    }
  }
}
EOF

# project_number 4: declared abandonment (R2), no landing_target at all -- must NOT fire
# regardless.

# project_number 5: non-researched status, no landing_target at all -- must NOT fire (wrong
# status).

# project_number 6: not vehicle-only (carries a plan artifact too) -- must NOT fire regardless
# of landing_target (none provided here).

# project_number 7: a named landing target -- must NOT fire.
cat > "$BACKLOG_DIR/specs/007_named_target_task/.return-meta.json" <<'EOF'
{
  "status": "researched",
  "landing_target": {
    "resolved": true,
    "kind": "document-or-manual-section",
    "target": "context/formats/report-format.md#Metadata",
    "obstruction": null
  }
}
EOF

BACKLOG_OUT="$(bash "$TOOL" --root "$BACKLOG_DIR" --json 2>"$WORKDIR/backlog_stderr")"
BACKLOG_RC=$?
assert_exit_zero "$BACKLOG_RC" "combined-backlog fixture"

if echo "$BACKLOG_OUT" | jq -e '.stranded_research_count == 2' >/dev/null 2>&1; then
  common_test_pass "combined-backlog fixture: stranded_research_count == 2 (only project_number 1 and 3)"
else
  common_test_fail "combined-backlog fixture: stranded_research_count != 2 (got: $(echo "$BACKLOG_OUT" | jq -c '.stranded_research_count'))" "$BACKLOG_OUT"
fi

if echo "$BACKLOG_OUT" | jq -e '[.stranded_research_tasks[].project_number] | sort == [1, 3]' >/dev/null 2>&1; then
  common_test_pass "combined-backlog fixture: flagged project_numbers are exactly [1, 3]"
else
  common_test_fail "combined-backlog fixture: flagged project_numbers are not exactly [1, 3] (got: $(echo "$BACKLOG_OUT" | jq -c '[.stranded_research_tasks[].project_number]'))"
fi

if echo "$BACKLOG_OUT" | jq -e '.stranded_research_tasks[] | select(.project_number == 1) | .project_name == "fires_task"' >/dev/null 2>&1; then
  common_test_pass "combined-backlog fixture: project_number 1 flagged with its project_name (fires_task)"
else
  common_test_fail "combined-backlog fixture: project_number 1 not flagged by its project_name"
fi

if echo "$BACKLOG_OUT" | jq -e '.stranded_research_tasks[] | select(.project_number == 1) | .vehicle_artifact_paths == ["specs/001_fires_task/reports/01_fires_task.md"]' >/dev/null 2>&1; then
  common_test_pass "combined-backlog fixture: project_number 1's concrete report path is listed in vehicle_artifact_paths"
else
  common_test_fail "combined-backlog fixture: project_number 1's vehicle_artifact_paths does not list the expected report path"
fi

if echo "$BACKLOG_OUT" | jq -e '[.stranded_research_tasks[].project_number] | index(2) == null' >/dev/null 2>&1; then
  common_test_pass "combined-backlog fixture (R1): project_number 2 (complete located obstruction) is NOT flagged"
else
  common_test_fail "combined-backlog fixture (R1): project_number 2 (complete located obstruction) was incorrectly flagged"
fi

if echo "$BACKLOG_OUT" | jq -e '[.stranded_research_tasks[].project_number] | index(3) != null' >/dev/null 2>&1; then
  common_test_pass "combined-backlog fixture: project_number 3 (malformed obstruction, missing parts) IS flagged"
else
  common_test_fail "combined-backlog fixture: project_number 3 (malformed obstruction) was NOT flagged (should be -- malformed, not located)"
fi

if echo "$BACKLOG_OUT" | jq -e '[.stranded_research_tasks[].project_number] | index(4) == null' >/dev/null 2>&1; then
  common_test_pass "combined-backlog fixture (R2): project_number 4 (declared abandonment) is NOT flagged"
else
  common_test_fail "combined-backlog fixture (R2): project_number 4 (declared abandonment) was incorrectly flagged"
fi

if echo "$BACKLOG_OUT" | jq -e '[.stranded_research_tasks[].project_number] | index(5) == null' >/dev/null 2>&1; then
  common_test_pass "combined-backlog fixture: project_number 5 (non-researched status) is NOT flagged"
else
  common_test_fail "combined-backlog fixture: project_number 5 (non-researched status) was incorrectly flagged"
fi

if echo "$BACKLOG_OUT" | jq -e '[.stranded_research_tasks[].project_number] | index(6) == null' >/dev/null 2>&1; then
  common_test_pass "combined-backlog fixture: project_number 6 (not vehicle-only -- also carries a plan) is NOT flagged"
else
  common_test_fail "combined-backlog fixture: project_number 6 (not vehicle-only) was incorrectly flagged"
fi

if echo "$BACKLOG_OUT" | jq -e '[.stranded_research_tasks[].project_number] | index(7) == null' >/dev/null 2>&1; then
  common_test_pass "combined-backlog fixture: project_number 7 (names a landing target) is NOT flagged"
else
  common_test_fail "combined-backlog fixture: project_number 7 (names a landing target) was incorrectly flagged"
fi

# =====================================================================
# Human-mode smoke case: the same combined backlog, default (non --json) output.
# =====================================================================
HUMAN_OUT="$(bash "$TOOL" --root "$BACKLOG_DIR" 2>"$WORKDIR/human_stderr")"
HUMAN_RC=$?
assert_exit_zero "$HUMAN_RC" "human-mode smoke case"

if echo "$HUMAN_OUT" | grep -q "2 stranded research task(s) found"; then
  common_test_pass "human-mode smoke case: count line names 2 stranded tasks"
else
  common_test_fail "human-mode smoke case: count line missing or wrong (output: $HUMAN_OUT)"
fi

if echo "$HUMAN_OUT" | grep -q "Project 1 (fires_task)"; then
  common_test_pass "human-mode smoke case: project_number 1 named by number and name"
else
  common_test_fail "human-mode smoke case: project_number 1 not named by number and name"
fi

if echo "$HUMAN_OUT" | grep -q "specs/001_fires_task/reports/01_fires_task.md"; then
  common_test_pass "human-mode smoke case: concrete report path printed"
else
  common_test_fail "human-mode smoke case: concrete report path not printed"
fi

if echo "$HUMAN_OUT" | grep -qi "is NOT gitignored"; then
  common_test_pass "human-mode smoke case: archival-loss phrasing is repository-conditional (not-gitignored phrasing, this fixture root is a non-git mktemp dir)"
elif echo "$HUMAN_OUT" | grep -qi "could not be determined"; then
  common_test_pass "human-mode smoke case: archival-loss phrasing correctly reports 'could not be determined' for a non-git-work-tree fixture root"
else
  common_test_fail "human-mode smoke case: archival-loss phrasing missing or asserted unconditionally (output: $HUMAN_OUT)"
fi

if echo "$HUMAN_OUT" | grep -qi "Promotion to a blocking check is explicitly out of scope"; then
  common_test_pass "human-mode smoke case: R4 (never-blocking, no promotion) stated in output"
else
  common_test_fail "human-mode smoke case: R4 statement missing from output"
fi

echo ""
echo "$PASSED passed, $FAILED failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
