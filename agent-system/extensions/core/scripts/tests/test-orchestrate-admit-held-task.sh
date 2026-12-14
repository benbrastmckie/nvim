#!/usr/bin/env bash
# test-orchestrate-admit-held-task.sh - Fixture suite for orchestrate-admit-held-task.sh: the
# one-acceptance hold-admission writer that seeds ONLY force_phases_remaining[<task>] on the
# current invocation's multi-task state file.
#
# Structural model: identical sandbox convention to test-orchestrate-retract-blocked-phase.sh --
# a minimal $WORKDIR/.claude/scripts/ (plus lib/) tree so deploy-root-guard.sh's `*/.claude`
# parent-directory check passes and every sibling script's own repo-root resolution lands inside
# the fixture, never the real repo.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.

# task-ref-ok:begin category 6-adjacent: every "--task 900N"/"900N_c*" literal in this file is
# synthetic fixture data exercising orchestrate-admit-held-task.sh's OWN --task input -- never a
# citation of this repo's own ephemeral task tracker. Mirrors the identical task-ref-ok precedent
# in test-orchestrate-retract-blocked-phase.sh.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
CORE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

PASSED=0
FAILED=0

require_file() {
  if [ ! -f "$1" ]; then
    echo "ERROR: expected $1" >&2
    exit 2
  fi
}

SUT_SRC="$CORE_DIR/orchestrate-admit-held-task.sh"
require_file "$SUT_SRC"
for f in deploy-root-guard.sh \
         lib/common.sh lib/task-lookup-lib.sh lib/runtime-file-patterns.sh; do
  require_file "$CORE_DIR/$f"
done

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required and is not on PATH" >&2
  exit 2
fi

common_test_workdir_init

mkdir -p "$WORKDIR/.claude/scripts/lib" "$WORKDIR/specs"
for f in orchestrate-admit-held-task.sh deploy-root-guard.sh; do
  cp "$CORE_DIR/$f" "$WORKDIR/.claude/scripts/$f"
done
for f in common.sh task-lookup-lib.sh runtime-file-patterns.sh; do
  cp "$CORE_DIR/lib/$f" "$WORKDIR/.claude/scripts/lib/$f"
done
chmod +x "$WORKDIR"/.claude/scripts/*.sh

SUT="$WORKDIR/.claude/scripts/orchestrate-admit-held-task.sh"
STATE_FILE="$WORKDIR/specs/state.json"

write_state() {
  # Usage: write_state <<'EOF' ... EOF   (writes stdin to STATE_FILE)
  cat > "$STATE_FILE"
}

run_sut() {
  local stdout_file stderr_file
  stdout_file="$(mktemp)"
  stderr_file="$(mktemp)"
  bash "$SUT" "$@" >"$stdout_file" 2>"$stderr_file"
  LAST_EXIT=$?
  LAST_STDOUT="$(cat "$stdout_file")"
  LAST_STDERR="$(cat "$stderr_file")"
  rm -f "$stdout_file" "$stderr_file"
}

mt_state_path() {
  # Mirrors runtime_mt_state_path's own formula exactly, for test-side assertions.
  echo "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-$1.json"
}

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 1: a held fixture with prior_status=implementing is admitted to phase "implement" --
# writes ONLY force_phases_remaining[<fixture>], never status, forced_round_seeded, or
# hold_until_condition.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 1: a held fixture (prior_status=implementing) is admitted to phase 'implement'"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 9101, "project_name": "c1_held_implementing", "task_type": "general",
     "status": "hold", "hold_reason": "waiting on an external review", "held_at": "2026-01-01T00:00:00Z",
     "prior_status": "implementing", "description": "held, was implementing",
     "dependencies": [], "file_scope": []}
  ]
}
EOF
mt_state="$(mt_state_path sess_case1)"
rm -f "$mt_state"

run_sut --task 9101 --session sess_case1

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case 1: SUT exits 0"
else
  common_test_fail "Case 1: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if [ -f "$mt_state" ]; then
  seeded="$(jq -c '.force_phases_remaining["9101"] // empty' "$mt_state" 2>/dev/null)"
  if [ "$seeded" = '["implement"]' ]; then
    common_test_pass "Case 1: force_phases_remaining[9101] == [\"implement\"]"
  else
    common_test_fail "Case 1: expected force_phases_remaining[9101] == [\"implement\"], got '$seeded'"
  fi
  if jq -e 'has("forced_round_seeded") | not' "$mt_state" >/dev/null 2>&1; then
    common_test_pass "Case 1: forced_round_seeded is NOT written"
  else
    common_test_fail "Case 1: forced_round_seeded was unexpectedly written: $(jq -c '.forced_round_seeded' "$mt_state")"
  fi
  if jq -e 'has("status") | not' "$mt_state" >/dev/null 2>&1 && jq -e 'has("hold_until_condition") | not' "$mt_state" >/dev/null 2>&1; then
    common_test_pass "Case 1: no status or hold_until_condition field is written to the mt state file"
  else
    common_test_fail "Case 1: an unexpected top-level field was written: $(jq -c 'keys' "$mt_state")"
  fi
else
  common_test_fail "Case 1: multi-task state file was not created at $mt_state"
fi
if jq -e '.active_projects[0].status == "hold"' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 1: fixture's status in specs/state.json is UNCHANGED (still 'hold')"
else
  common_test_fail "Case 1: fixture's status in specs/state.json changed unexpectedly: $(jq -c '.active_projects[0].status' "$STATE_FILE")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 2: prior_status=researched -> admitted phase "plan"; prior_status=not_started ->
# admitted phase "research"; prior_status=researching -> "research"; prior_status=planning ->
# "plan". Covers the full closed mapping table in one pass, each on its own fixture.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 2: the full prior_status -> phase mapping table"
declare -A case2_expect=( [9102]=plan [9103]=research [9104]=research [9105]=plan )
declare -A case2_prior=( [9102]=researched [9103]=not_started [9104]=researching [9105]=planning )
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 9102, "project_name": "c2a", "task_type": "general", "status": "hold",
     "hold_reason": "r", "held_at": "x", "prior_status": "researched", "description": "d",
     "dependencies": [], "file_scope": []},
    {"project_number": 9103, "project_name": "c2b", "task_type": "general", "status": "hold",
     "hold_reason": "r", "held_at": "x", "prior_status": "not_started", "description": "d",
     "dependencies": [], "file_scope": []},
    {"project_number": 9104, "project_name": "c2c", "task_type": "general", "status": "hold",
     "hold_reason": "r", "held_at": "x", "prior_status": "researching", "description": "d",
     "dependencies": [], "file_scope": []},
    {"project_number": 9105, "project_name": "c2d", "task_type": "general", "status": "hold",
     "hold_reason": "r", "held_at": "x", "prior_status": "planning", "description": "d",
     "dependencies": [], "file_scope": []}
  ]
}
EOF
mt_state2="$(mt_state_path sess_case2)"
rm -f "$mt_state2"
for num in 9102 9103 9104 9105; do
  run_sut --task "$num" --session sess_case2
  if [ "$LAST_EXIT" -ne 0 ]; then
    common_test_fail "Case 2 (fixture $num, prior_status=${case2_prior[$num]}): SUT exited $LAST_EXIT ($LAST_STDERR)"
    continue
  fi
  got="$(jq -r --arg n "$num" '.force_phases_remaining[$n][0] // empty' "$mt_state2" 2>/dev/null)"
  if [ "$got" = "${case2_expect[$num]}" ]; then
    common_test_pass "Case 2 (fixture $num, prior_status=${case2_prior[$num]}): admitted phase '$got'"
  else
    common_test_fail "Case 2 (fixture $num, prior_status=${case2_prior[$num]}): expected '${case2_expect[$num]}', got '$got'"
  fi
done

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 3: a NON-held fixture is refused (exit 1), naming the refusal reason; nothing is written.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 3: a non-held fixture is refused"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 9106, "project_name": "c3_not_held", "task_type": "general",
     "status": "implementing", "description": "not held at all",
     "dependencies": [], "file_scope": []}
  ]
}
EOF
mt_state3="$(mt_state_path sess_case3)"
rm -f "$mt_state3"
run_sut --task 9106 --session sess_case3
if [ "$LAST_EXIT" -eq 1 ]; then
  common_test_pass "Case 3: SUT refuses a non-held fixture with exit 1"
else
  common_test_fail "Case 3: expected exit 1, got $LAST_EXIT ($LAST_STDERR)"
fi
if echo "$LAST_STDERR" | grep -qi "not currently held"; then
  common_test_pass "Case 3: refusal names 'not currently held'"
else
  common_test_fail "Case 3: refusal does not name the reason (see: $LAST_STDERR)"
fi
if [ ! -f "$mt_state3" ] || [ "$(jq -c '.force_phases_remaining // {}' "$mt_state3" 2>/dev/null)" = "{}" ]; then
  common_test_pass "Case 3: nothing written for a non-held fixture"
else
  common_test_fail "Case 3: unexpected write for a non-held fixture: $(cat "$mt_state3" 2>/dev/null)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 4: a held fixture with an absent or unrecognized prior_status is refused (exit 1), never
# defaulted -- mirrors preflight:unhold's own prior_status refusal behaviour.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 4: a held fixture with absent/unrecognized prior_status is refused, never defaulted"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 9107, "project_name": "c4a_absent_prior", "task_type": "general",
     "status": "hold", "hold_reason": "r", "held_at": "x", "description": "no prior_status at all",
     "dependencies": [], "file_scope": []},
    {"project_number": 9108, "project_name": "c4b_bad_prior", "task_type": "general",
     "status": "hold", "hold_reason": "r", "held_at": "x", "prior_status": "garbage-not-in-vocabulary",
     "description": "unrecognized prior_status", "dependencies": [], "file_scope": []}
  ]
}
EOF
mt_state4="$(mt_state_path sess_case4)"
rm -f "$mt_state4"
run_sut --task 9107 --session sess_case4
if [ "$LAST_EXIT" -eq 1 ]; then
  common_test_pass "Case 4a: absent prior_status is refused with exit 1"
else
  common_test_fail "Case 4a: expected exit 1, got $LAST_EXIT ($LAST_STDERR)"
fi
run_sut --task 9108 --session sess_case4
if [ "$LAST_EXIT" -eq 1 ]; then
  common_test_pass "Case 4b: unrecognized prior_status is refused with exit 1"
else
  common_test_fail "Case 4b: expected exit 1, got $LAST_EXIT ($LAST_STDERR)"
fi
if echo "$LAST_STDERR" | grep -qi "unrecognized"; then
  common_test_pass "Case 4b: refusal names the unrecognized prior_status"
else
  common_test_fail "Case 4b: refusal does not name the reason (see: $LAST_STDERR)"
fi
if [ ! -f "$mt_state4" ] || [ "$(jq -c '.force_phases_remaining // {}' "$mt_state4" 2>/dev/null)" = "{}" ]; then
  common_test_pass "Case 4: nothing written for either malformed-prior_status case"
else
  common_test_fail "Case 4: unexpected write: $(cat "$mt_state4" 2>/dev/null)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 5: --dry-run reports the admission it WOULD perform without touching the mt state file at
# all (no file created).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 5: --dry-run writes nothing"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 9109, "project_name": "c5_dry_run", "task_type": "general",
     "status": "hold", "hold_reason": "r", "held_at": "x", "prior_status": "planned",
     "description": "d", "dependencies": [], "file_scope": []}
  ]
}
EOF
mt_state5="$(mt_state_path sess_case5)"
rm -f "$mt_state5"
run_sut --task 9109 --session sess_case5 --dry-run
if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case 5: --dry-run exits 0"
else
  common_test_fail "Case 5: --dry-run exited $LAST_EXIT ($LAST_STDERR)"
fi
if echo "$LAST_STDERR" | grep -qi "DRY-RUN"; then
  common_test_pass "Case 5: --dry-run reports the admission it would perform"
else
  common_test_fail "Case 5: --dry-run did not report anything (see: $LAST_STDERR)"
fi
if [ ! -f "$mt_state5" ]; then
  common_test_pass "Case 5: --dry-run creates no multi-task state file"
else
  common_test_fail "Case 5: --dry-run unexpectedly created $mt_state5"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 6: usage errors -- missing --task, missing --session, non-numeric --task, an unresolvable
# fixture number.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 6: usage/validation errors"
run_sut --session sess_case6
if [ "$LAST_EXIT" -eq 1 ]; then
  common_test_pass "Case 6a: missing --task exits 1"
else
  common_test_fail "Case 6a: expected exit 1, got $LAST_EXIT"
fi
run_sut --task 9999
if [ "$LAST_EXIT" -eq 1 ]; then
  common_test_pass "Case 6b: missing --session exits 1"
else
  common_test_fail "Case 6b: expected exit 1, got $LAST_EXIT"
fi
run_sut --task notanumber --session sess_case6
if [ "$LAST_EXIT" -eq 1 ]; then
  common_test_pass "Case 6c: non-numeric --task exits 1"
else
  common_test_fail "Case 6c: expected exit 1, got $LAST_EXIT"
fi
run_sut --task 9999999 --session sess_case6
if [ "$LAST_EXIT" -eq 1 ]; then
  common_test_pass "Case 6d: an unresolvable fixture number exits 1"
else
  common_test_fail "Case 6d: expected exit 1, got $LAST_EXIT"
fi

echo ""
echo "==================================================================="
echo "Results: $PASSED passed, $FAILED failed"
echo "==================================================================="

# task-ref-ok:end

[ "$FAILED" -eq 0 ]
