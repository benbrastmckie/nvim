#!/usr/bin/env bash
# test-transient-blocker-lib.sh - Fixture-driven regression suite for
# scripts/lib/transient-blocker-lib.sh's one public function,
# transient_blocker_discharged_count.
#
# Structural model: scripts/tests/test-task-lookup-lib.sh's direct-source-and-call model
# (common_test_pass/common_test_fail/common_test_info, a mktemp -d workdir with a trap EXIT
# cleanup, source-store-first subject resolution).
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error
# (library not found, or REPO_ROOT unresolvable).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

LIB="$(common_test_resolve_subject "transient-blocker-lib.sh" "source-store" \
  "$REPO_ROOT/.claude/scripts/lib/transient-blocker-lib.sh" \
  "$REPO_ROOT/agent-system/extensions/core/scripts/lib/transient-blocker-lib.sh")" || exit 2
common_test_declare_subject "$LIB"
# shellcheck disable=SC1090
source "$LIB"

# task_status_is needs task_lookup_entry -- source the same library both live call sites source.
TASK_LOOKUP_LIB="$(common_test_resolve_subject "task-lookup-lib.sh" "source-store" \
  "$REPO_ROOT/.claude/scripts/lib/task-lookup-lib.sh" \
  "$REPO_ROOT/agent-system/extensions/core/scripts/lib/task-lookup-lib.sh")" || exit 2
common_test_declare_subject "$TASK_LOOKUP_LIB"
# shellcheck disable=SC1090
source "$TASK_LOOKUP_LIB"

PASSED=0
FAILED=0

WORKDIR="$(mktemp -d)"
trap 'rm -rf "$WORKDIR"' EXIT

STATE_FILE="$WORKDIR/specs/state.json"
mkdir -p "$WORKDIR/specs"

write_state() {
  cat > "$STATE_FILE"
}

write_handoff() {
  local path="$1"
  cat > "$path"
}

# =====================================================================
# Fixture: no clears_when at all -> 0 (the backward-compatible / permanent case).
# =====================================================================
write_state <<'EOF'
{"active_projects": [{"project_number": 700, "project_name": "t700", "status": "implementing"}]}
EOF
write_handoff "$WORKDIR/h-no-field.json" <<'EOF'
{"blockers": [{"phase": 1, "target": "x"}]}
EOF
out="$(transient_blocker_discharged_count "$WORKDIR/h-no-field.json" "$STATE_FILE" "$WORKDIR")"
if [ "$out" = "0" ]; then
  common_test_pass "no clears_when field -> 0"
else
  common_test_fail "no clears_when field: expected 0, got '$out'"
fi

# =====================================================================
# Fixture: empty clears_when array -> 0.
# =====================================================================
write_handoff "$WORKDIR/h-empty.json" <<'EOF'
{"blockers": [{"phase": 1, "target": "x", "clears_when": []}]}
EOF
out="$(transient_blocker_discharged_count "$WORKDIR/h-empty.json" "$STATE_FILE" "$WORKDIR")"
if [ "$out" = "0" ]; then
  common_test_pass "empty clears_when array -> 0"
else
  common_test_fail "empty clears_when array: expected 0, got '$out'"
fi

# =====================================================================
# Fixture: satisfied task_status_is -> 1.
# =====================================================================
write_state <<'EOF'
{"active_projects": [{"project_number": 700, "project_name": "t700", "status": "completed"}]}
EOF
write_handoff "$WORKDIR/h-ts-sat.json" <<'EOF'
{"blockers": [{"phase": 1, "target": "x", "clears_when": [{"kind": "task_status_is", "task": 700, "status": "completed"}]}]}
EOF
out="$(transient_blocker_discharged_count "$WORKDIR/h-ts-sat.json" "$STATE_FILE" "$WORKDIR")"
if [ "$out" = "1" ]; then
  common_test_pass "satisfied task_status_is -> 1"
else
  common_test_fail "satisfied task_status_is: expected 1, got '$out'"
fi

# =====================================================================
# Fixture: unsatisfied task_status_is -> 0.
# =====================================================================
write_state <<'EOF'
{"active_projects": [{"project_number": 700, "project_name": "t700", "status": "implementing"}]}
EOF
out="$(transient_blocker_discharged_count "$WORKDIR/h-ts-sat.json" "$STATE_FILE" "$WORKDIR")"
if [ "$out" = "0" ]; then
  common_test_pass "unsatisfied task_status_is -> 0"
else
  common_test_fail "unsatisfied task_status_is: expected 0, got '$out'"
fi

# =====================================================================
# Fixture: archived-task task_status_is -> 1 (archive-aware lookup).
# =====================================================================
write_state <<'EOF'
{"active_projects": []}
EOF
mkdir -p "$WORKDIR/specs/archive"
cat > "$WORKDIR/specs/archive/state.json" <<'EOF'
{"completed_projects": [{"project_number": 701, "project_name": "t701", "status": "completed"}], "archived_projects": []}
EOF
write_handoff "$WORKDIR/h-archived.json" <<'EOF'
{"blockers": [{"phase": 1, "target": "x", "clears_when": [{"kind": "task_status_is", "task": 701, "status": "completed"}]}]}
EOF
out="$(transient_blocker_discharged_count "$WORKDIR/h-archived.json" "$STATE_FILE" "$WORKDIR")"
if [ "$out" = "1" ]; then
  common_test_pass "archived-task task_status_is -> 1"
else
  common_test_fail "archived-task task_status_is: expected 1, got '$out'"
fi
rm -f "$WORKDIR/specs/archive/state.json"
write_state <<'EOF'
{"active_projects": [{"project_number": 700, "project_name": "t700", "status": "implementing"}]}
EOF

# =====================================================================
# Fixture: satisfied path_absent -> 1.
# =====================================================================
write_handoff "$WORKDIR/h-pa-sat.json" <<'EOF'
{"blockers": [{"phase": 1, "target": "x", "clears_when": [{"kind": "path_absent", "path": "does/not/exist"}]}]}
EOF
out="$(transient_blocker_discharged_count "$WORKDIR/h-pa-sat.json" "$STATE_FILE" "$WORKDIR")"
if [ "$out" = "1" ]; then
  common_test_pass "satisfied path_absent -> 1"
else
  common_test_fail "satisfied path_absent: expected 1, got '$out'"
fi

# =====================================================================
# Fixture: existing path -> 0.
# =====================================================================
mkdir -p "$WORKDIR/really-exists"
write_handoff "$WORKDIR/h-pa-exists.json" <<'EOF'
{"blockers": [{"phase": 1, "target": "x", "clears_when": [{"kind": "path_absent", "path": "really-exists"}]}]}
EOF
out="$(transient_blocker_discharged_count "$WORKDIR/h-pa-exists.json" "$STATE_FILE" "$WORKDIR")"
if [ "$out" = "0" ]; then
  common_test_pass "existing path -> 0"
else
  common_test_fail "existing path: expected 0, got '$out'"
fi

# =====================================================================
# Fixture: absolute path -> 0 (containment guard).
# =====================================================================
write_handoff "$WORKDIR/h-pa-abs.json" <<'EOF'
{"blockers": [{"phase": 1, "target": "x", "clears_when": [{"kind": "path_absent", "path": "/etc/definitely-not-a-real-path-xyz"}]}]}
EOF
out="$(transient_blocker_discharged_count "$WORKDIR/h-pa-abs.json" "$STATE_FILE" "$WORKDIR")"
if [ "$out" = "0" ]; then
  common_test_pass "absolute path -> 0 (containment guard)"
else
  common_test_fail "absolute path: expected 0, got '$out'"
fi

# =====================================================================
# Fixture: ".." traversal -> 0 (containment guard).
# =====================================================================
write_handoff "$WORKDIR/h-pa-traverse.json" <<'EOF'
{"blockers": [{"phase": 1, "target": "x", "clears_when": [{"kind": "path_absent", "path": "../outside-the-root"}]}]}
EOF
out="$(transient_blocker_discharged_count "$WORKDIR/h-pa-traverse.json" "$STATE_FILE" "$WORKDIR")"
if [ "$out" = "0" ]; then
  common_test_pass "\"..\" traversal -> 0 (containment guard)"
else
  common_test_fail "\"..\" traversal: expected 0, got '$out'"
fi

# =====================================================================
# Fixture: satisfied path_exists -> 1 (the path DOES exist).
# =====================================================================
write_handoff "$WORKDIR/h-pe-sat.json" <<'EOF'
{"blockers": [{"phase": 1, "target": "x", "clears_when": [{"kind": "path_exists", "path": "really-exists"}]}]}
EOF
out="$(transient_blocker_discharged_count "$WORKDIR/h-pe-sat.json" "$STATE_FILE" "$WORKDIR")"
if [ "$out" = "1" ]; then
  common_test_pass "satisfied path_exists -> 1"
else
  common_test_fail "satisfied path_exists: expected 1, got '$out'"
fi

# =====================================================================
# Fixture: unsatisfied path_exists (path does not exist) -> 0.
# =====================================================================
write_handoff "$WORKDIR/h-pe-unsat.json" <<'EOF'
{"blockers": [{"phase": 1, "target": "x", "clears_when": [{"kind": "path_exists", "path": "does/not/exist"}]}]}
EOF
out="$(transient_blocker_discharged_count "$WORKDIR/h-pe-unsat.json" "$STATE_FILE" "$WORKDIR")"
if [ "$out" = "0" ]; then
  common_test_pass "unsatisfied path_exists -> 0"
else
  common_test_fail "unsatisfied path_exists: expected 0, got '$out'"
fi

# =====================================================================
# Fixture: path_exists absolute path -> 0 (containment guard).
# =====================================================================
write_handoff "$WORKDIR/h-pe-abs.json" <<'EOF'
{"blockers": [{"phase": 1, "target": "x", "clears_when": [{"kind": "path_exists", "path": "/etc/definitely-not-a-real-path-xyz"}]}]}
EOF
out="$(transient_blocker_discharged_count "$WORKDIR/h-pe-abs.json" "$STATE_FILE" "$WORKDIR")"
if [ "$out" = "0" ]; then
  common_test_pass "path_exists absolute path -> 0 (containment guard)"
else
  common_test_fail "path_exists absolute path: expected 0, got '$out'"
fi

# =====================================================================
# Fixture: path_exists ".." traversal -> 0 (containment guard, refused even if the resolved
# target would exist).
# =====================================================================
write_handoff "$WORKDIR/h-pe-traverse.json" <<'EOF'
{"blockers": [{"phase": 1, "target": "x", "clears_when": [{"kind": "path_exists", "path": "../outside-the-root"}]}]}
EOF
out="$(transient_blocker_discharged_count "$WORKDIR/h-pe-traverse.json" "$STATE_FILE" "$WORKDIR")"
if [ "$out" = "0" ]; then
  common_test_pass "path_exists \"..\" traversal -> 0 (containment guard)"
else
  common_test_fail "path_exists \"..\" traversal: expected 0, got '$out'"
fi

# =====================================================================
# Fixture: unrecognized kind -> 0 (fail closed).
# =====================================================================
write_handoff "$WORKDIR/h-unknown-kind.json" <<'EOF'
{"blockers": [{"phase": 1, "target": "x", "clears_when": [{"kind": "git_worktree_clean_at_path", "path": "x"}]}]}
EOF
out="$(transient_blocker_discharged_count "$WORKDIR/h-unknown-kind.json" "$STATE_FILE" "$WORKDIR")"
if [ "$out" = "0" ]; then
  common_test_pass "unrecognized kind -> 0 (fail closed)"
else
  common_test_fail "unrecognized kind: expected 0, got '$out'"
fi

# =====================================================================
# Fixture: mixed set, one satisfied + one unsatisfied predicate on the SAME entry -> 0 for that
# entry (all-or-nothing satisfaction).
# =====================================================================
write_handoff "$WORKDIR/h-mixed-one-entry.json" <<'EOF'
{"blockers": [{"phase": 1, "target": "x", "clears_when": [
  {"kind": "path_absent", "path": "does/not/exist"},
  {"kind": "task_status_is", "task": 700, "status": "completed"}
]}]}
EOF
out="$(transient_blocker_discharged_count "$WORKDIR/h-mixed-one-entry.json" "$STATE_FILE" "$WORKDIR")"
if [ "$out" = "0" ]; then
  common_test_pass "mixed satisfied+unsatisfied predicates on one entry -> 0 (all-or-nothing)"
else
  common_test_fail "mixed predicates on one entry: expected 0, got '$out'"
fi

# =====================================================================
# Fixture: two independently discharged entries -> 2.
# =====================================================================
write_state <<'EOF'
{"active_projects": [{"project_number": 700, "project_name": "t700", "status": "completed"}]}
EOF
write_handoff "$WORKDIR/h-two-discharged.json" <<'EOF'
{"blockers": [
  {"phase": 1, "target": "x", "clears_when": [{"kind": "path_absent", "path": "does/not/exist"}]},
  {"phase": 2, "target": "y", "clears_when": [{"kind": "task_status_is", "task": 700, "status": "completed"}]}
]}
EOF
out="$(transient_blocker_discharged_count "$WORKDIR/h-two-discharged.json" "$STATE_FILE" "$WORKDIR")"
if [ "$out" = "2" ]; then
  common_test_pass "two independently discharged entries -> 2"
else
  common_test_fail "two independently discharged entries: expected 2, got '$out'"
fi

# =====================================================================
# Fixture: unparseable handoff -> 0.
# =====================================================================
printf 'not valid json at all' > "$WORKDIR/h-bad.json"
out="$(transient_blocker_discharged_count "$WORKDIR/h-bad.json" "$STATE_FILE" "$WORKDIR")"
if [ "$out" = "0" ]; then
  common_test_pass "unparseable handoff -> 0"
else
  common_test_fail "unparseable handoff: expected 0, got '$out'"
fi

# =====================================================================
# Fixture: missing handoff file -> 0.
# =====================================================================
out="$(transient_blocker_discharged_count "$WORKDIR/does-not-exist.json" "$STATE_FILE" "$WORKDIR")"
if [ "$out" = "0" ]; then
  common_test_pass "missing handoff file -> 0"
else
  common_test_fail "missing handoff file: expected 0, got '$out'"
fi

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
