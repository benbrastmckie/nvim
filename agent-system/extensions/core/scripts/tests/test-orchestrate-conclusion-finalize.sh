#!/usr/bin/env bash
# test-orchestrate-conclusion-finalize.sh - Fixture suite for
# orchestrate-conclusion-finalize.sh: the Move 4 finalization sequence (items 2, 3, 6, 7, 8, 9 of
# orchestrate-state-machine.md's "Consolidated Output and Exit-Status Resolution" numbered
# sequence, plus task-lock.sh queue-finish), folded in from skill-orchestrate/SKILL.md's former
# Move 4 inline bash and finalization prose.
#
# Written BEFORE the script existed (test-first, per this task's own plan), covering each
# exit_status branch independently -- each branch has a paired negative control (a fixture
# flipped on exactly one input) so a vacuous pass is structurally impossible.
#
# Isolated mktemp -d root satisfying deploy-root-guard.sh's ".claude/scripts/, two levels under
# root" shape (mirrors test-orchestrate-dispatch-watchdog.sh's own fixture layout). The REAL
# task-lock.sh is copied in (not stubbed) so session-release/queue-finish are exercised against
# their own real implementation.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
SRC_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

PASSED=0
FAILED=0

for req in orchestrate-conclusion-finalize.sh task-lock.sh deploy-root-guard.sh \
           lib/common.sh lib/task-lookup-lib.sh lib/task-classification-lib.sh; do
  if [ ! -f "$SRC_DIR/$req" ]; then
    echo "ERROR: expected $req alongside this suite's sibling scripts dir ($SRC_DIR)" >&2
    exit 2
  fi
done

TMPROOT="$(mktemp -d "${TMPDIR:-/tmp}/orchestrate-conclusion-finalize-test.XXXXXX")"
cleanup() { [ -n "${TMPROOT:-}" ] && [ -d "$TMPROOT" ] && rm -rf "$TMPROOT"; }
trap cleanup EXIT

mkdir -p "$TMPROOT/.claude/scripts/lib" "$TMPROOT/specs/.orchestration" "$TMPROOT/specs/.sessions"
for f in orchestrate-conclusion-finalize.sh task-lock.sh deploy-root-guard.sh \
         lib/common.sh lib/task-lookup-lib.sh lib/task-classification-lib.sh; do
  mkdir -p "$TMPROOT/.claude/scripts/$(dirname "$f")"
  cp "$SRC_DIR/$f" "$TMPROOT/.claude/scripts/$f"
done
chmod +x "$TMPROOT/.claude/scripts/orchestrate-conclusion-finalize.sh" "$TMPROOT/.claude/scripts/task-lock.sh"

( cd "$TMPROOT" && git init -q && git config user.email t@t.com && git config user.name T )

SUT="$TMPROOT/.claude/scripts/orchestrate-conclusion-finalize.sh"
STATE_FILE="$TMPROOT/specs/state.json"

write_state() {
  cat > "$STATE_FILE"
}

mkmt() {
  local sid="$1" body="$2"
  echo "$body" > "$TMPROOT/specs/.orchestration/.orchestrator-multi-state-${sid}.json"
}
mt_path() { echo "$TMPROOT/specs/.orchestration/.orchestrator-multi-state-${1}.json"; }

run_sut() {
  local sid="$1"; shift
  local stdout_file stderr_file
  stdout_file="$(mktemp)"; stderr_file="$(mktemp)"
  ( cd "$TMPROOT" && bash "$SUT" --session "$sid" --state-file "$(mt_path "$sid")" "$@" \
      >"$stdout_file" 2>"$stderr_file" )
  LAST_EXIT=$?
  LAST_STDOUT="$(cat "$stdout_file")"
  LAST_STDERR="$(cat "$stderr_file")"
  rm -f "$stdout_file" "$stderr_file"
}

echo "## Tasks" > "$TMPROOT/specs/TODO.md" 2>/dev/null || true

write_state <<'EOF'
{"active_projects": []}
EOF
mkmt "sess_b1" '{"task_numbers": [900], "dispatch_start_ts": {}, "failed_tasks": [], "deferred_self_modifying": [], "deferred_deploy_checkpoint": [], "completed_tasks": [], "cycles_used": 0}'
run_sut "sess_b1"
if [ "$LAST_STDOUT" = "partial" ]; then
  common_test_pass "Branch 1: forward_progress_violated=true yields exit_status=partial"
else
  common_test_fail "Branch 1: expected 'partial', got '$LAST_STDOUT' ($LAST_STDERR)"
fi

mkmt "sess_b1n" '{"task_numbers": [900], "dispatch_start_ts": {"900": 123}, "failed_tasks": [], "deferred_self_modifying": [], "deferred_deploy_checkpoint": [], "completed_tasks": [], "cycles_used": 1}'
run_sut "sess_b1n"
if [ "$LAST_STDOUT" = "implemented" ]; then
  common_test_pass "Branch 1 (negative control): a non-empty dispatch_start_ts yields implemented, proving the precedence check actually discriminates"
else
  common_test_fail "Branch 1 (negative control): expected 'implemented', got '$LAST_STDOUT' ($LAST_STDERR)"
fi

write_state <<'EOF'
{"active_projects": [
  {"project_number": 901, "project_name": "fixture901", "status": "completed"}
]}
EOF
mkdir -p "$TMPROOT/specs/901_fixture901"
mkmt "sess_b2" '{"task_numbers": [901], "dispatch_start_ts": {"901": 1}, "failed_tasks": [], "deferred_self_modifying": [901], "deferred_deploy_checkpoint": [], "completed_tasks": [901], "cycles_used": 2}'
run_sut "sess_b2"
if [ "$LAST_STDOUT" = "implemented" ]; then
  common_test_pass "Branch 2: failed_count=0, all deferred_self_modifying terminal, deferred_deploy_checkpoint empty yields implemented"
else
  common_test_fail "Branch 2: expected 'implemented', got '$LAST_STDOUT' ($LAST_STDERR)"
fi

write_state <<'EOF'
{"active_projects": [
  {"project_number": 901, "project_name": "fixture901", "status": "implementing"}
]}
EOF
run_sut "sess_b2"
if [ "$LAST_STDOUT" = "partial" ]; then
  common_test_pass "Branch 2 (negative control 2a): a non-terminal deferred_self_modifying member yields partial"
else
  common_test_fail "Branch 2 (negative control 2a): expected 'partial', got '$LAST_STDOUT' ($LAST_STDERR)"
fi

write_state <<'EOF'
{"active_projects": []}
EOF
mkmt "sess_b2b" '{"task_numbers": [902], "dispatch_start_ts": {"902": 1}, "failed_tasks": [902], "deferred_self_modifying": [], "deferred_deploy_checkpoint": [], "completed_tasks": [], "cycles_used": 1}'
run_sut "sess_b2b"
if [ "$LAST_STDOUT" = "partial" ]; then
  common_test_pass "Branch 2 (negative control 2b): failed_count>0 alone yields partial"
else
  common_test_fail "Branch 2 (negative control 2b): expected 'partial', got '$LAST_STDOUT' ($LAST_STDERR)"
fi

write_state <<'EOF'
{"active_projects": []}
EOF
mkmt "sess_b3" '{"task_numbers": [903], "dispatch_start_ts": {"903": 1}, "failed_tasks": [], "deferred_self_modifying": [], "deferred_deploy_checkpoint": [903], "completed_tasks": [], "cycles_used": 1}'
run_sut "sess_b3"
if [ "$LAST_STDOUT" = "partial" ]; then
  common_test_pass "Branch 3: a non-empty deferred_deploy_checkpoint alone yields partial"
else
  common_test_fail "Branch 3: expected 'partial', got '$LAST_STDOUT' ($LAST_STDERR)"
fi

write_state <<'EOF'
{"active_projects": []}
EOF
mkmt "sess_b4" '{"task_numbers": [904], "dispatch_start_ts": {"904": 1}, "failed_tasks": [], "deferred_self_modifying": [], "deferred_deploy_checkpoint": [], "completed_tasks": [904], "cycles_used": 1, "verify_deploy_baseline_notices": [{"cycle":1,"gate":"verify-deploy.sh","pre_findings":1,"post_findings":1,"new_findings":0,"post_exit":1,"filtered":false}], "detected_defects": [{"task":904,"defect_class":"X","attributed_source_path":"p","detecting_site":"s","cycle":1,"detail":"d","record_result":null}]}'
run_sut "sess_b4"
if [ "$LAST_STDOUT" = "implemented" ]; then
  common_test_pass "Branch 4: non-empty verify_deploy_baseline_notices/detected_defects never flip an otherwise-clean batch to partial"
else
  common_test_fail "Branch 4: expected 'implemented', got '$LAST_STDOUT' ($LAST_STDERR)"
fi

RM_PATH="$TMPROOT/specs/.orchestration/.return-meta-multi-sess_b4.json"
if [ -f "$RM_PATH" ]; then
  common_test_pass "finalization: .return-meta-multi-<session>.json was written"
else
  common_test_fail "finalization: .return-meta-multi-<session>.json was NOT written at $RM_PATH"
fi
if jq -e '.status == "implemented" and .session_id == "sess_b4"' "$RM_PATH" >/dev/null 2>&1; then
  common_test_pass "finalization: top-level status and session_id are correct"
else
  common_test_fail "finalization: top-level shape wrong: $(cat "$RM_PATH" 2>/dev/null)"
fi
if jq -e '.metadata.tasks_completed == [904] and .metadata.cycles_used == 1 and .metadata.multi_task_mode == true' "$RM_PATH" >/dev/null 2>&1; then
  common_test_pass "finalization: metadata.tasks_completed/cycles_used/multi_task_mode are correct"
else
  common_test_fail "finalization: metadata shape wrong: $(jq -c '.metadata' "$RM_PATH" 2>/dev/null)"
fi
if jq -e '.metadata.detected_defects | length == 1' "$RM_PATH" >/dev/null 2>&1; then
  common_test_pass "finalization: metadata.detected_defects carried through even though it is implemented"
else
  common_test_fail "finalization: metadata.detected_defects missing or wrong"
fi
if jq -e '.metadata.batch_gate == null' "$RM_PATH" >/dev/null 2>&1; then
  common_test_pass "finalization: metadata.batch_gate is null when the mt_state_file never set it (trigger never fired)"
else
  common_test_fail "finalization: expected metadata.batch_gate null, got: $(jq -c '.metadata.batch_gate' "$RM_PATH")"
fi

echo "dirty" > "$TMPROOT/specs/904_fixture_dirty_residue.txt"
mkmt "sess_residue" '{"task_numbers": [905], "dispatch_start_ts": {"905": 1}, "failed_tasks": [], "deferred_self_modifying": [], "deferred_deploy_checkpoint": [], "completed_tasks": [], "cycles_used": 1}'
pre_commit_count="$(cd "$TMPROOT" && git log --oneline 2>/dev/null | wc -l)"
run_sut "sess_residue"
post_commit_count="$(cd "$TMPROOT" && git log --oneline 2>/dev/null | wc -l)"
if echo "$LAST_STDERR" | grep -q "specs/ residue detected"; then
  common_test_pass "residue check: a dirty specs/ tree is reported on stderr"
else
  common_test_fail "residue check: expected a residue NOTE on stderr, got: $LAST_STDERR"
fi
if [ "$pre_commit_count" = "$post_commit_count" ]; then
  common_test_pass "residue check: never commits (commit count unchanged)"
else
  common_test_fail "residue check: commit count changed ($pre_commit_count -> $post_commit_count) -- it must never commit"
fi
rm -f "$TMPROOT/specs/904_fixture_dirty_residue.txt"

write_state <<'EOF'
{"active_projects": []}
EOF
echo '{"pid": 1, "pid_source": "test", "command": "/test", "task_numbers": [906], "file_scope": [], "started_at": "2026-01-01T00:00:00Z", "heartbeat_at": "2026-01-01T00:00:00Z"}' \
  > "$TMPROOT/specs/.sessions/sess_b5.json"
mkdir -p "$TMPROOT/specs/.orchestration/queue"
echo '{"session_id": "sess_b5", "orchestration_id": "orch-1", "pid": 1, "pid_source": "test", "command": "/test", "task_numbers": [906], "file_scope": [], "started_at": "2026-01-01T00:00:00Z"}' \
  > "$TMPROOT/specs/.orchestration/queue/orch-1.json"
mkmt "sess_b5" '{"task_numbers": [906], "dispatch_start_ts": {"906": 1}, "failed_tasks": [], "deferred_self_modifying": [], "deferred_deploy_checkpoint": [], "completed_tasks": [], "cycles_used": 1}'
run_sut "sess_b5"
if [ ! -f "$TMPROOT/specs/.sessions/sess_b5.json" ]; then
  common_test_pass "session-release: the session registry entry was removed"
else
  common_test_fail "session-release: the session registry entry still exists"
fi
if [ ! -f "$TMPROOT/specs/.orchestration/queue/orch-1.json" ] && [ -f "$TMPROOT/specs/.orchestration/archive/orch-1.json" ]; then
  common_test_pass "queue-finish: the queue entry was ARCHIVED (moved, never rm -f'd into nothing)"
else
  common_test_fail "queue-finish: queue entry not archived as expected (queue: $(ls "$TMPROOT/specs/.orchestration/queue/" 2>/dev/null), archive: $(ls "$TMPROOT/specs/.orchestration/archive/" 2>/dev/null))"
fi

write_state <<'EOF'
{"active_projects": [
  {"project_number": 910, "project_name": "fixture910", "status": "completed"},
  {"project_number": 911, "project_name": "fixture911", "status": "implementing"},
  {"project_number": 912, "project_name": "fixture912", "status": "implementing"}
]}
EOF
mkdir -p "$TMPROOT/specs/910_fixture910/.dispatch" "$TMPROOT/specs/911_fixture911/.dispatch" "$TMPROOT/specs/912_fixture912/.dispatch"
touch "$TMPROOT/specs/910_fixture910/.dispatch/1.md" "$TMPROOT/specs/911_fixture911/.dispatch/1.md" "$TMPROOT/specs/912_fixture912/.dispatch/1.md"
mkmt "sess_b6" '{"task_numbers": [910, 911, 912], "dispatch_start_ts": {"910": 1, "911": 1, "912": 1}, "failed_tasks": [911], "deferred_self_modifying": [], "deferred_deploy_checkpoint": [], "completed_tasks": [910], "cycles_used": 1}'
run_sut "sess_b6"
if [ ! -d "$TMPROOT/specs/910_fixture910/.dispatch" ]; then
  common_test_pass ".dispatch/ removal: a completed_tasks member's .dispatch/ was removed"
else
  common_test_fail ".dispatch/ removal: completed candidate #910's .dispatch/ still exists"
fi
if [ -d "$TMPROOT/specs/911_fixture911/.dispatch" ]; then
  common_test_pass ".dispatch/ removal: a failed_tasks member's .dispatch/ was NOT removed"
else
  common_test_fail ".dispatch/ removal: failed candidate #911's .dispatch/ was wrongly removed"
fi
if [ -d "$TMPROOT/specs/912_fixture912/.dispatch" ]; then
  common_test_pass ".dispatch/ removal: a still-non-terminal task's .dispatch/ was NOT removed"
else
  common_test_fail ".dispatch/ removal: still-non-terminal candidate #912's .dispatch/ was wrongly removed"
fi

write_state <<'EOF'
{"active_projects": [
  {"project_number": 920, "project_name": "fixture920", "status": "completed"}
]}
EOF
mkdir -p "$TMPROOT/specs/920_fixture920/.dispatch"
touch "$TMPROOT/specs/920_fixture920/.dispatch/1.md"
echo '{"pid": 1, "pid_source": "test", "command": "/test", "task_numbers": [920], "file_scope": [], "started_at": "2026-01-01T00:00:00Z", "heartbeat_at": "2026-01-01T00:00:00Z"}' \
  > "$TMPROOT/specs/.sessions/sess_dryrun.json"
mkmt "sess_dryrun" '{"task_numbers": [920], "dispatch_start_ts": {"920": 1}, "failed_tasks": [], "deferred_self_modifying": [], "deferred_deploy_checkpoint": [], "completed_tasks": [920], "cycles_used": 1}'
run_sut "sess_dryrun" --dry-run
if [ "$LAST_STDOUT" = "implemented" ]; then
  common_test_pass "--dry-run: exit_status is still printed correctly"
else
  common_test_fail "--dry-run: expected 'implemented', got '$LAST_STDOUT' ($LAST_STDERR)"
fi
if [ ! -f "$TMPROOT/specs/.orchestration/.return-meta-multi-sess_dryrun.json" ]; then
  common_test_pass "--dry-run: no .return-meta-multi file was written"
else
  common_test_fail "--dry-run: a .return-meta-multi file was written despite --dry-run"
fi
if [ -d "$TMPROOT/specs/920_fixture920/.dispatch" ]; then
  common_test_pass "--dry-run: .dispatch/ was NOT removed"
else
  common_test_fail "--dry-run: .dispatch/ was removed despite --dry-run"
fi
if [ -f "$TMPROOT/specs/.sessions/sess_dryrun.json" ]; then
  common_test_pass "--dry-run: the session registry entry was NOT released"
else
  common_test_fail "--dry-run: the session registry entry was released despite --dry-run"
fi

stdout_lines="$(printf '%s\n' "$LAST_STDOUT" | grep -c . || true)"
if [ "$stdout_lines" -eq 1 ]; then
  common_test_pass "stdout purity: exactly one stdout line"
else
  common_test_fail "stdout purity: expected exactly 1 stdout line, got $stdout_lines: '$LAST_STDOUT'"
fi

if bash "$SUT" --state-file "$(mt_path sess_b1)" >/dev/null 2>&1; then
  common_test_fail "usage: missing --session should exit nonzero"
else
  rc=$?
  [ "$rc" -eq 2 ] && common_test_pass "usage: missing --session exits 2" || common_test_fail "usage: missing --session exited $rc, expected 2"
fi
if ( cd "$TMPROOT" && bash "$SUT" --session sess_x --state-file /does/not/exist >/dev/null 2>&1 ); then
  common_test_fail "usage: missing --state-file should exit nonzero"
else
  rc=$?
  [ "$rc" -eq 2 ] && common_test_pass "usage: missing --state-file file exits 2" || common_test_fail "usage: missing --state-file file exited $rc, expected 2"
fi

echo ""
echo "$PASSED passed, $FAILED failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
