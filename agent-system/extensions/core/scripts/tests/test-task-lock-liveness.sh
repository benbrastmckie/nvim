#!/usr/bin/env bash
# test-task-lock-liveness.sh - Isolated-temp-root suite proving task-lock.sh's additive
# `held-live` third check-state (Piece 2a: stale-heartbeat-but-pid-alive, consuming the shared
# session_liveness() verdict, keyed on session_id never pid) and cmd_acquire's cross-task
# overlap-pass liveness escalation (Piece 2b: ABORT on a demonstrably-live foreign holder
# instead of WARN-and-proceed).
#
# Never touches the real specs/ tree. Builds a throwaway root satisfying
# deploy-root-guard.sh's ".claude/scripts/ or .opencode/scripts/, two levels under root" check
# by copying the real task-lock.sh and its sibling deps into $TMPROOT/.claude/scripts/,
# alongside fixture state.json, .lock/holder.json, and specs/.sessions/ entries at controlled
# ages (no sleeping). Modeled directly on test-task-lock-reap.sh / test-session-registry.sh's
# precedent (temp-root construction, pass/fail/info helpers, cleanup trap, controlled-epoch
# timestamp helpers, write_holder_fixture/write_session_fixture shapes).
#
# PID-ALIVE FIXTURES use THIS TEST PROCESS'S OWN pid ($$), guaranteed alive for the suite's own
# duration -- no other live pid is available in an isolated fixture. DEAD-PID fixtures use the
# same "probe downward from a large candidate until kill -0 fails" technique
# test-session-registry.sh already established.
#
# ACCEPTANCE EVIDENCE (captured manually at implementation time, not re-derived by this suite on
# every run): running the identical stale-but-pid-alive fixture against the PRISTINE (pre-Phase-4)
# task-lock.sh via `git show HEAD:...task-lock.sh` reports `held-stale ... exit 2` (no held-live
# state exists yet); the same fixture against the modified script reports
# `held-live ... liveness_reason=pid-alive ... exit 1`. See
# specs/272_honest_session_liveness_concurrent_batches/summaries/ for the captured transcript.
#
# See context/patterns/task-lock.md's "`held-live`: stale-heartbeat-but-pid-alive" and
# "Cross-Task `file_scope` Overlap Check" sections for the full contract this suite verifies.
#
# Exit 0 when all cases PASS, exit 1 when any case FAILS.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
SRC_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"


PASSED=0
FAILED=0


if [ ! -f "$SRC_DIR/task-lock.sh" ] || [ ! -f "$SRC_DIR/deploy-root-guard.sh" ] \
    || [ ! -f "$SRC_DIR/lib/common.sh" ] || [ ! -f "$SRC_DIR/lib/task-lookup-lib.sh" ] \
    || [ ! -f "$SRC_DIR/lib/file-scope-overlap.sh" ]; then
  echo "ERROR: expected task-lock.sh, deploy-root-guard.sh, lib/common.sh, lib/task-lookup-lib.sh, and lib/file-scope-overlap.sh alongside this suite's sibling scripts dir ($SRC_DIR)" >&2
  exit 1
fi

TMPROOT="$(mktemp -d "${TMPDIR:-/tmp}/task-lock-liveness-test.XXXXXX")"
cleanup() { [ -n "${TMPROOT:-}" ] && [ -d "$TMPROOT" ] && rm -rf "$TMPROOT"; }
trap cleanup EXIT

mkdir -p "$TMPROOT/.claude/scripts/lib"
mkdir -p "$TMPROOT/specs/.sessions"
cp "$SRC_DIR/task-lock.sh" "$TMPROOT/.claude/scripts/task-lock.sh"
cp "$SRC_DIR/deploy-root-guard.sh" "$TMPROOT/.claude/scripts/deploy-root-guard.sh"
cp "$SRC_DIR/lib/common.sh" "$TMPROOT/.claude/scripts/lib/common.sh"
cp "$SRC_DIR/lib/task-lookup-lib.sh" "$TMPROOT/.claude/scripts/lib/task-lookup-lib.sh"
cp "$SRC_DIR/lib/file-scope-overlap.sh" "$TMPROOT/.claude/scripts/lib/file-scope-overlap.sh"
chmod +x "$TMPROOT/.claude/scripts/task-lock.sh"

TL="$TMPROOT/.claude/scripts/task-lock.sh"

# --- Timestamp helpers (no sleeping -- controlled epoch arithmetic) ---
now_epoch() { date -u +%s; }
iso_at() { date -u -d "@$1" +%Y-%m-%dT%H:%M:%SZ; }
minutes_ago_iso() { iso_at "$(( $(now_epoch) - ($1 * 60) ))"; }

write_holder_fixture() {
  # write_holder_fixture <lock_dir> <task_number> <session_id> <heartbeat_minutes_ago> [pid] [pid_source]
  # pid/pid_source are optional (default empty -> jq null, same as a pre-pid-field legacy
  # holder.json) -- added for Phase 3's holder_is_live() own-task stale-override cases, which
  # need a holder-recorded pid_source to exercise the no-registry-entry fallback branch; every
  # pre-existing call site passing only 4 args is unaffected (null pid/pid_source, exactly as
  # before this parameter existed).
  local lock_dir="$1" task_number="$2" session_id="$3" mins_ago="$4" pid="${5:-}" pid_source="${6:-}"
  local ts pid_json
  ts=$(minutes_ago_iso "$mins_ago")
  mkdir -p "$lock_dir"
  if [[ "$pid" =~ ^[0-9]+$ ]]; then
    pid_json="$pid"
  else
    pid_json="null"
  fi
  jq -n \
    --arg session_id "$session_id" \
    --argjson task_number "$task_number" \
    --arg operation "implement" \
    --arg ts "$ts" \
    --arg command "/revise $task_number" \
    --argjson pid "$pid_json" \
    --arg pid_source "$pid_source" \
    '{session_id: $session_id, task_number: $task_number, operation: $operation, acquired_at: $ts, heartbeat_at: $ts, command: $command, pid: $pid, pid_source: $pid_source}' \
    > "$lock_dir/holder.json"
}

write_session_fixture() {
  # write_session_fixture <sessions_dir> <session_id> <pid> <task_numbers_json> <file_scope_json> <heartbeat_minutes_ago>
  local sessions_dir="$1" session_id="$2" pid="$3" task_numbers_json="$4" file_scope_json="$5" mins_ago="$6"
  local ts
  ts=$(minutes_ago_iso "$mins_ago")
  mkdir -p "$sessions_dir"
  jq -n \
    --arg session_id "$session_id" \
    --argjson pid "$pid" \
    --arg pid_source "test-fixture" \
    --arg command "/test $session_id" \
    --argjson task_numbers "$task_numbers_json" \
    --argjson file_scope "$file_scope_json" \
    --arg ts "$ts" \
    '{session_id: $session_id, pid: $pid, pid_source: $pid_source, command: $command, task_numbers: $task_numbers, file_scope: $file_scope, started_at: $ts, heartbeat_at: $ts}' \
    > "$sessions_dir/${session_id}.json"
}

SESSIONS_DIR="$TMPROOT/specs/.sessions"
OWN_PID="$$"

# Find a definitely-dead pid for dead-pid fixtures (same technique as test-session-registry.sh).
DEAD_PID=999999
while kill -0 "$DEAD_PID" 2>/dev/null; do
  DEAD_PID=$(( DEAD_PID - 1 ))
done

# --- Fixture state.json: four tasks, one per cmd_check case below ---
cat > "$TMPROOT/specs/state.json" << EOF
{
  "next_project_number": 900,
  "active_projects": [
    {"project_number": 701, "project_name": "pid_alive_case", "status": "implementing", "task_type": "general"},
    {"project_number": 702, "project_name": "no_entry_case", "status": "implementing", "task_type": "general"},
    {"project_number": 703, "project_name": "corrupt_entry_case", "status": "implementing", "task_type": "general"},
    {"project_number": 704, "project_name": "dead_pid_case", "status": "implementing", "task_type": "general"}
  ]
}
EOF

common_test_info "Fixture built at $TMPROOT (own pid=$OWN_PID, dead pid probe resolved to $DEAD_PID)"

# ═══════════════════════════════════════════════════════════════════════
# Case 1: stale heartbeat (33 min, > TASK_LOCK_STALE_MIN=30) + registered session with a LIVE
# pid + fresh-enough registry heartbeat (33 min, < SESSION_REGISTRY_REAP_MIN=240) --
# session_liveness() must report pid-alive, and cmd_check must report held-live, exit 1.
# ═══════════════════════════════════════════════════════════════════════
common_test_info "=== Case 1: stale-but-pid-alive -> held-live, exit 1 ==="
LOCK_DIR_1="$TMPROOT/specs/701_pid_alive_case/.lock"
write_holder_fixture "$LOCK_DIR_1" 701 "sess_case1" 33
write_session_fixture "$SESSIONS_DIR" "sess_case1" "$OWN_PID" "[701]" "[]" 33

out1=$("$TL" check 701 2>&1); rc1=$?

if [ "$rc1" -eq 1 ]; then
  common_test_pass "(1a) exit code 1 (same code held-fresh already uses: 'a live session may be working')"
else
  common_test_fail "(1a) exit code was $rc1, expected 1"
fi
if [[ "$out1" == held-live* ]]; then
  common_test_pass "(1b) output line uses the held-live prefix"
else
  common_test_fail "(1b) output did not start with held-live: $out1"
fi
if [[ "$out1" == *"liveness_reason=pid-alive"* ]]; then
  common_test_pass "(1c) output carries liveness_reason=pid-alive"
else
  common_test_fail "(1c) output missing liveness_reason=pid-alive: $out1"
fi
if [[ "$out1" == *"heartbeat_age_min=33"* && "$out1" == *"threshold_min=30"* ]]; then
  common_test_pass "(1d) output preserves heartbeat_age_min/threshold_min fields, matching the pre-existing shape"
else
  common_test_fail "(1d) output missing expected age/threshold fields: $out1"
fi

# ═══════════════════════════════════════════════════════════════════════
# Case 2: stale heartbeat, but NO session-registry entry at all for the holder's session --
# must fall back to the pre-existing held-stale line, byte-for-byte, exit 2.
# ═══════════════════════════════════════════════════════════════════════
common_test_info "=== Case 2: missing registry entry -> held-stale (unchanged), exit 2 ==="
LOCK_DIR_2="$TMPROOT/specs/702_no_entry_case/.lock"
write_holder_fixture "$LOCK_DIR_2" 702 "sess_case2_no_entry" 33
# Deliberately: no specs/.sessions/sess_case2_no_entry.json written.

out2=$("$TL" check 702 2>&1); rc2=$?
if [ "$rc2" -eq 2 ] && [[ "$out2" == held-stale* ]] && [[ "$out2" != *"liveness_reason"* ]]; then
  common_test_pass "(2) missing registry entry falls back to held-stale/exit 2, no liveness_reason field"
else
  common_test_fail "(2) expected held-stale/exit 2 with no liveness_reason, got exit=$rc2 out=[$out2]"
fi

# ═══════════════════════════════════════════════════════════════════════
# Case 3: stale heartbeat + a CORRUPT registry entry (unparseable JSON) -- session_liveness()
# reports "corrupt" first, short-circuiting every other check -- must fall back to held-stale.
# ═══════════════════════════════════════════════════════════════════════
common_test_info "=== Case 3: corrupt registry entry -> held-stale (unchanged), exit 2 ==="
LOCK_DIR_3="$TMPROOT/specs/703_corrupt_entry_case/.lock"
write_holder_fixture "$LOCK_DIR_3" 703 "sess_case3_corrupt" 33
echo "not valid json" > "$SESSIONS_DIR/sess_case3_corrupt.json"

out3=$("$TL" check 703 2>&1); rc3=$?
if [ "$rc3" -eq 2 ] && [[ "$out3" == held-stale* ]] && [[ "$out3" != *"liveness_reason"* ]]; then
  common_test_pass "(3) corrupt registry entry falls back to held-stale/exit 2, no liveness_reason field"
else
  common_test_fail "(3) expected held-stale/exit 2 with no liveness_reason, got exit=$rc3 out=[$out3]"
fi

# ═══════════════════════════════════════════════════════════════════════
# Case 4: stale heartbeat + registered session with a DEAD pid, old enough to exceed
# SESSION_REGISTRY_DEAD_PID_MIN (10 min default) -- session_liveness() reports dead-pid, which
# is NOT pid-alive -- must fall back to held-stale.
# ═══════════════════════════════════════════════════════════════════════
common_test_info "=== Case 4: dead-pid registry entry -> held-stale (unchanged), exit 2 ==="
LOCK_DIR_4="$TMPROOT/specs/704_dead_pid_case/.lock"
write_holder_fixture "$LOCK_DIR_4" 704 "sess_case4_deadpid" 33
write_session_fixture "$SESSIONS_DIR" "sess_case4_deadpid" "$DEAD_PID" "[704]" "[]" 33

out4=$("$TL" check 704 2>&1); rc4=$?
if [ "$rc4" -eq 2 ] && [[ "$out4" == held-stale* ]] && [[ "$out4" != *"liveness_reason"* ]]; then
  common_test_pass "(4) dead-pid registry entry falls back to held-stale/exit 2, no liveness_reason field"
else
  common_test_fail "(4) expected held-stale/exit 2 with no liveness_reason, got exit=$rc4 out=[$out4]"
fi

# ═══════════════════════════════════════════════════════════════════════
# Case 5: never_heartbeated fingerprint still works unchanged on a fresh (non-stale) lock --
# proves the additive held-live branch did not disturb the pre-existing held-fresh path at all.
# ═══════════════════════════════════════════════════════════════════════
common_test_info "=== Case 5: held-fresh path completely unaffected by the held-live addition ==="
LOCK_DIR_5="$TMPROOT/specs/705_fresh_unaffected/.lock"
mkdir -p "$TMPROOT/specs/705_fresh_unaffected"
write_holder_fixture "$LOCK_DIR_5" 705 "sess_case5_fresh" 0
out5=$("$TL" check 705 2>&1); rc5=$?
if [ "$rc5" -eq 1 ] && [[ "$out5" == held-fresh* ]]; then
  common_test_pass "(5) a fresh lock still reports held-fresh/exit 1, unchanged"
else
  common_test_fail "(5) expected held-fresh/exit 1, got exit=$rc5 out=[$out5]"
fi

# ═══════════════════════════════════════════════════════════════════════
# Case 6: cmd_acquire cross-task overlap pass -- two-live-sessions overlap ABORT (Piece 2b).
# A foreign task's lock is stale, but its REGISTERED session resolves to pid-alive -- acquiring
# an overlapping task must ABORT (exit 1), never WARN-and-proceed.
# ═══════════════════════════════════════════════════════════════════════
common_test_info "=== Case 6: two-live-sessions overlap -> ABORT, exit 1 ==="
jq '.active_projects += [
  {"project_number": 810, "project_name": "foreign_live_task", "status": "implementing", "task_type": "general", "file_scope": ["specs/shared/a.md"]},
  {"project_number": 811, "project_name": "acquiring_task_live", "status": "implementing", "task_type": "general", "file_scope": ["specs/shared/a.md"]}
]' "$TMPROOT/specs/state.json" > "$TMPROOT/specs/state.json.tmp" && mv "$TMPROOT/specs/state.json.tmp" "$TMPROOT/specs/state.json"

LOCK_DIR_6="$TMPROOT/specs/810_foreign_live_task/.lock"
write_holder_fixture "$LOCK_DIR_6" 810 "sess_case6_foreign" 33
# Deliberately DECOUPLED task_numbers/file_scope ([999]/[]) from the held task's own overlap
# (810/"specs/shared/a.md"): this isolates cmd_acquire's HELD-LOCK pass (which resolves
# liveness purely by session_id, via the entry this fixture creates) from the PRE-EXISTING,
# independent session-registry CONTENTION pass (which matches on the entry's own
# task_numbers/file_scope union and would otherwise also fire here, making the two passes
# indistinguishable in this fixture).
write_session_fixture "$SESSIONS_DIR" "sess_case6_foreign" "$OWN_PID" "[999]" "[]" 33

acquire_out6=$("$TL" acquire 811 implement "sess_case6_acquirer" "/revise 811" 2>&1); rc6=$?

if [ "$rc6" -eq 1 ]; then
  common_test_pass "(6a) cmd_acquire ABORTs (exit 1) on an overlapping stale-but-pid-alive foreign session"
else
  common_test_fail "(6a) expected exit 1 (ABORT), got $rc6: $acquire_out6"
fi
if [[ "$acquire_out6" == *"ABORT:"* && "$acquire_out6" == *"liveness_reason=pid-alive"* ]]; then
  common_test_pass "(6b) ABORT message names liveness_reason=pid-alive"
else
  common_test_fail "(6b) expected ABORT message with liveness_reason=pid-alive, got: $acquire_out6"
fi
if [ ! -d "$TMPROOT/specs/811_acquiring_task_live/.lock" ]; then
  common_test_pass "(6c) no lock was created for the acquiring task (ABORT, not a silent proceed)"
else
  common_test_fail "(6c) a lock was created for project 811 despite the ABORT"
fi
if [ -d "$LOCK_DIR_6" ]; then
  common_test_pass "(6d) the foreign lock itself was never mutated or removed"
else
  common_test_fail "(6d) the foreign lock at $LOCK_DIR_6 was unexpectedly removed"
fi

# ═══════════════════════════════════════════════════════════════════════
# Case 7: mirror of Case 6 with a DEAD-pid foreign session -- must still WARN-and-proceed
# (exit 0), proving the escalation is scoped exactly to the pid-alive verdict.
# ═══════════════════════════════════════════════════════════════════════
common_test_info "=== Case 7: dead-pid foreign session mirror -> WARN-and-proceed, exit 0 ==="
jq '.active_projects += [
  {"project_number": 812, "project_name": "foreign_dead_task", "status": "implementing", "task_type": "general", "file_scope": ["specs/shared/b.md"]},
  {"project_number": 813, "project_name": "acquiring_task_dead", "status": "implementing", "task_type": "general", "file_scope": ["specs/shared/b.md"]}
]' "$TMPROOT/specs/state.json" > "$TMPROOT/specs/state.json.tmp" && mv "$TMPROOT/specs/state.json.tmp" "$TMPROOT/specs/state.json"

LOCK_DIR_7="$TMPROOT/specs/812_foreign_dead_task/.lock"
write_holder_fixture "$LOCK_DIR_7" 812 "sess_case7_foreign" 33
write_session_fixture "$SESSIONS_DIR" "sess_case7_foreign" "$DEAD_PID" "[999]" "[]" 33

acquire_out7=$("$TL" acquire 813 implement "sess_case7_acquirer" "/revise 813" 2>&1); rc7=$?

if [ "$rc7" -eq 0 ]; then
  common_test_pass "(7a) cmd_acquire still WARNs-and-proceeds (exit 0) against a dead-pid foreign session"
else
  common_test_fail "(7a) expected exit 0 (warn-and-proceed), got $rc7: $acquire_out7"
fi
if [[ "$acquire_out7" == *"WARN:"* ]] && [[ "$acquire_out7" != *"liveness_reason=pid-alive"* ]]; then
  common_test_pass "(7b) proceed message is the pre-existing WARN text, no liveness_reason=pid-alive"
else
  common_test_fail "(7b) expected plain WARN text without liveness_reason=pid-alive, got: $acquire_out7"
fi
if [ -d "$TMPROOT/specs/813_acquiring_task_dead/.lock" ]; then
  common_test_pass "(7c) the acquiring task's own lock WAS created (proceed, not aborted)"
else
  common_test_fail "(7c) expected project 813's lock to be created on proceed, but it was not"
fi

# ═══════════════════════════════════════════════════════════════════════
# Case 8: incident reproduction -- a registry entry whose pid is the test process's own $$ and
# whose heartbeat_at is 90 minutes old (inside the 240min registry default, OUTSIDE the new
# 60min TASK_LOCK_LIVENESS_BAND_MIN) must now yield held-stale from `check`, exit 2.
# ═══════════════════════════════════════════════════════════════════════
common_test_info "=== Case 8: tight-band same-pid, 90min (outside 60, inside 240) -> held-stale, exit 2 ==="
jq '.active_projects += [{"project_number": 820, "project_name": "tight_band_check_case", "status": "implementing", "task_type": "general"}]' \
  "$TMPROOT/specs/state.json" > "$TMPROOT/specs/state.json.tmp" && mv "$TMPROOT/specs/state.json.tmp" "$TMPROOT/specs/state.json"
LOCK_DIR_8="$TMPROOT/specs/820_tight_band_check_case/.lock"
write_holder_fixture "$LOCK_DIR_8" 820 "sess_case8" 90
write_session_fixture "$SESSIONS_DIR" "sess_case8" "$OWN_PID" "[820]" "[]" 90

out8=$("$TL" check 820 2>&1); rc8=$?
if [ "$rc8" -eq 2 ] && [[ "$out8" == held-stale* ]] && [[ "$out8" != *"liveness_reason"* ]]; then
  common_test_pass "(8) a 90min-stale same-pid session falls to held-stale/exit 2 under the tight liveness band"
else
  common_test_fail "(8) expected held-stale/exit 2, got exit=$rc8 out=[$out8]"
fi

# ═══════════════════════════════════════════════════════════════════════
# Case 9: the SAME 90min same-pid fixture against cmd_acquire's cross-task overlap escalation
# (held-lock pass, decoupled task_numbers/file_scope per the Case 6/7 isolation technique) --
# must now WARN-and-proceed (exit 0), never ABORT.
# ═══════════════════════════════════════════════════════════════════════
common_test_info "=== Case 9: tight-band same-pid overlap escalation -> WARN-and-proceed, exit 0 ==="
jq '.active_projects += [
  {"project_number": 821, "project_name": "tight_band_foreign_task", "status": "implementing", "task_type": "general", "file_scope": ["specs/shared/c.md"]},
  {"project_number": 822, "project_name": "tight_band_acquirer", "status": "implementing", "task_type": "general", "file_scope": ["specs/shared/c.md"]}
]' "$TMPROOT/specs/state.json" > "$TMPROOT/specs/state.json.tmp" && mv "$TMPROOT/specs/state.json.tmp" "$TMPROOT/specs/state.json"

LOCK_DIR_9="$TMPROOT/specs/821_tight_band_foreign_task/.lock"
write_holder_fixture "$LOCK_DIR_9" 821 "sess_case9_foreign" 90
write_session_fixture "$SESSIONS_DIR" "sess_case9_foreign" "$OWN_PID" "[999]" "[]" 90

acquire_out9=$("$TL" acquire 822 implement "sess_case9_acquirer" "/revise 822" 2>&1); rc9=$?
if [ "$rc9" -eq 0 ]; then
  common_test_pass "(9a) cmd_acquire WARNs-and-proceeds (exit 0) against a 90min-stale same-pid foreign session"
else
  common_test_fail "(9a) expected exit 0 (warn-and-proceed), got $rc9: $acquire_out9"
fi
if [[ "$acquire_out9" == *"WARN:"* ]] && [[ "$acquire_out9" != *"liveness_reason=pid-alive"* ]]; then
  common_test_pass "(9b) proceed message is the plain WARN text, no liveness_reason=pid-alive"
else
  common_test_fail "(9b) expected plain WARN text without liveness_reason=pid-alive, got: $acquire_out9"
fi
if [ -d "$TMPROOT/specs/822_tight_band_acquirer/.lock" ]; then
  common_test_pass "(9c) the acquiring holder's own lock WAS created (proceed, not aborted)"
else
  common_test_fail "(9c) expected project 822's lock to be created on proceed, but it was not"
fi

# ═══════════════════════════════════════════════════════════════════════
# Case 10: the session-registry CONTENTION pass specifically (no held .lock dir at all -- just a
# registered session whose own file_scope overlaps the acquiring task's) -- the SAME 90min
# same-pid fixture must now NOT produce a session_contention() hit.
# ═══════════════════════════════════════════════════════════════════════
common_test_info "=== Case 10: tight-band same-pid session-registry contention pass -> no hit, exit 0 ==="
jq '.active_projects += [
  {"project_number": 823, "project_name": "tight_band_contention_covered", "status": "implementing", "task_type": "general", "file_scope": ["specs/shared/d.md"]},
  {"project_number": 824, "project_name": "tight_band_contention_acquirer", "status": "implementing", "task_type": "general", "file_scope": ["specs/shared/d.md"]}
]' "$TMPROOT/specs/state.json" > "$TMPROOT/specs/state.json.tmp" && mv "$TMPROOT/specs/state.json.tmp" "$TMPROOT/specs/state.json"
write_session_fixture "$SESSIONS_DIR" "sess_case10_covering" "$OWN_PID" "[823]" '["specs/shared/d.md"]' 90

acquire_out10=$("$TL" acquire 824 implement "sess_case10_acquirer" "/revise 824" 2>&1); rc10=$?
if [ "$rc10" -eq 0 ]; then
  common_test_pass "(10a) cmd_acquire succeeds (exit 0) against a 90min-stale same-pid covering session (no held lock at all)"
else
  common_test_fail "(10a) expected exit 0, got $rc10: $acquire_out10"
fi
if [[ "$acquire_out10" != *"registered session"* ]]; then
  common_test_pass "(10b) no session-registry contention ABORT text was emitted"
else
  common_test_fail "(10b) unexpected session-registry contention ABORT: $acquire_out10"
fi

# ═══════════════════════════════════════════════════════════════════════
# Case 11 (mirror of 8/9/10): the SAME fixture shape at 45 minutes (inside BOTH the 60min tight
# band and the 240min registry default) must still yield held-live and still ABORT -- the fix
# must not strip protection from a recently-heartbeating session.
# ═══════════════════════════════════════════════════════════════════════
common_test_info "=== Case 11: mirror at 45min (inside both bands) -> held-live/ABORT unchanged ==="
jq '.active_projects += [{"project_number": 825, "project_name": "mirror_check_case", "status": "implementing", "task_type": "general"}]' \
  "$TMPROOT/specs/state.json" > "$TMPROOT/specs/state.json.tmp" && mv "$TMPROOT/specs/state.json.tmp" "$TMPROOT/specs/state.json"
LOCK_DIR_11="$TMPROOT/specs/825_mirror_check_case/.lock"
write_holder_fixture "$LOCK_DIR_11" 825 "sess_case11" 45
write_session_fixture "$SESSIONS_DIR" "sess_case11" "$OWN_PID" "[825]" "[]" 45

out11=$("$TL" check 825 2>&1); rc11=$?
if [ "$rc11" -eq 1 ] && [[ "$out11" == held-live* ]] && [[ "$out11" == *"liveness_reason=pid-alive"* ]]; then
  common_test_pass "(11a) a 45min-stale same-pid session still reports held-live/exit 1 (inside the tight band)"
else
  common_test_fail "(11a) expected held-live/exit 1, got exit=$rc11 out=[$out11]"
fi

jq '.active_projects += [
  {"project_number": 826, "project_name": "mirror_foreign_task", "status": "implementing", "task_type": "general", "file_scope": ["specs/shared/e.md"]},
  {"project_number": 827, "project_name": "mirror_acquirer", "status": "implementing", "task_type": "general", "file_scope": ["specs/shared/e.md"]}
]' "$TMPROOT/specs/state.json" > "$TMPROOT/specs/state.json.tmp" && mv "$TMPROOT/specs/state.json.tmp" "$TMPROOT/specs/state.json"
LOCK_DIR_11B="$TMPROOT/specs/826_mirror_foreign_task/.lock"
write_holder_fixture "$LOCK_DIR_11B" 826 "sess_case11b_foreign" 45
write_session_fixture "$SESSIONS_DIR" "sess_case11b_foreign" "$OWN_PID" "[999]" "[]" 45

acquire_out11b=$("$TL" acquire 827 implement "sess_case11b_acquirer" "/revise 827" 2>&1); rc11b=$?
if [ "$rc11b" -eq 1 ] && [[ "$acquire_out11b" == *"ABORT:"* ]] && [[ "$acquire_out11b" == *"liveness_reason=pid-alive"* ]]; then
  common_test_pass "(11b) a 45min-stale same-pid foreign session still ABORTs the overlap escalation (inside the tight band)"
else
  common_test_fail "(11b) expected ABORT/exit 1 with liveness_reason=pid-alive, got exit=$rc11b out=[$acquire_out11b]"
fi

# ═══════════════════════════════════════════════════════════════════════
# Case 12: cmd_acquire's OWN-TASK stale-override branch (re-acquiring the SAME task number,
# distinct from Cases 6-11's cross-task overlap pass) via holder_is_live(): an ancestor-claude
# holder with a 90min-stale registry entry (outside the 60min band) is now overridable --
# WARN-and-proceed, exit 0 -- where a raw kill -0 on the shared ancestor pid would have ABORTed
# forever.
# ═══════════════════════════════════════════════════════════════════════
common_test_info "=== Case 12: own-task stale-override, ancestor-claude, 90min registry -> override, exit 0 ==="
jq '.active_projects += [{"project_number": 830, "project_name": "own_task_override_case", "status": "implementing", "task_type": "general"}]' \
  "$TMPROOT/specs/state.json" > "$TMPROOT/specs/state.json.tmp" && mv "$TMPROOT/specs/state.json.tmp" "$TMPROOT/specs/state.json"
LOCK_DIR_12="$TMPROOT/specs/830_own_task_override_case/.lock"
write_holder_fixture "$LOCK_DIR_12" 830 "sess_case12_holder" 90 "$OWN_PID" "ancestor-claude"
write_session_fixture "$SESSIONS_DIR" "sess_case12_holder" "$OWN_PID" "[830]" "[]" 90

acquire_out12=$("$TL" acquire 830 implement "sess_case12_acquirer" "/revise 830" 2>&1); rc12=$?
if [ "$rc12" -eq 0 ]; then
  common_test_pass "(12a) own-task re-acquire overrides (exit 0) a 90min-stale ancestor-claude holder"
else
  common_test_fail "(12a) expected exit 0 (override), got $rc12: $acquire_out12"
fi
if [[ "$acquire_out12" == *"WARN:"* ]] && [[ "$acquire_out12" != *"demonstrably live"* ]]; then
  common_test_pass "(12b) override message is the plain WARN text, no demonstrably-live refusal"
else
  common_test_fail "(12b) expected plain WARN text, got: $acquire_out12"
fi
new_holder_session12=$(jq -r '.session_id' "$LOCK_DIR_12/holder.json" 2>/dev/null)
if [ "$new_holder_session12" = "sess_case12_acquirer" ]; then
  common_test_pass "(12c) the lock was actually transferred to the new acquiring session"
else
  common_test_fail "(12c) expected holder.json session_id=sess_case12_acquirer, got $new_holder_session12"
fi

# ═══════════════════════════════════════════════════════════════════════
# Case 13 (mirror of 12): the SAME ancestor-claude fixture at 45 minutes (inside the 60min band)
# still ABORTs -- the fix does not strip protection from a recently-heartbeating session.
# ═══════════════════════════════════════════════════════════════════════
common_test_info "=== Case 13: own-task stale-override mirror, ancestor-claude, 45min registry -> ABORT, exit 1 ==="
jq '.active_projects += [{"project_number": 831, "project_name": "own_task_override_mirror", "status": "implementing", "task_type": "general"}]' \
  "$TMPROOT/specs/state.json" > "$TMPROOT/specs/state.json.tmp" && mv "$TMPROOT/specs/state.json.tmp" "$TMPROOT/specs/state.json"
LOCK_DIR_13="$TMPROOT/specs/831_own_task_override_mirror/.lock"
write_holder_fixture "$LOCK_DIR_13" 831 "sess_case13_holder" 45 "$OWN_PID" "ancestor-claude"
write_session_fixture "$SESSIONS_DIR" "sess_case13_holder" "$OWN_PID" "[831]" "[]" 45

acquire_out13=$("$TL" acquire 831 implement "sess_case13_acquirer" "/revise 831" 2>&1); rc13=$?
if [ "$rc13" -eq 1 ] && [[ "$acquire_out13" == *"ABORT:"* ]] && [[ "$acquire_out13" == *"demonstrably live"* ]]; then
  common_test_pass "(13) a 45min-stale ancestor-claude holder still ABORTs the own-task override (inside the tight band)"
else
  common_test_fail "(13) expected ABORT/exit 1 naming demonstrably live, got exit=$rc13 out=[$acquire_out13]"
fi

# ═══════════════════════════════════════════════════════════════════════
# Case 14: pid_source=self (a GENUINELY 1:1 pid, not a shared ancestor), NO registry entry at
# all, live pid -- must still ABORT. Proves holder_is_live()'s no-registry-entry fallback
# retains today's protection for a holder whose pid actually discriminates.
# ═══════════════════════════════════════════════════════════════════════
common_test_info "=== Case 14: own-task stale-override, pid_source=self, no registry entry -> ABORT, exit 1 ==="
jq '.active_projects += [{"project_number": 832, "project_name": "own_task_self_pid_case", "status": "implementing", "task_type": "general"}]' \
  "$TMPROOT/specs/state.json" > "$TMPROOT/specs/state.json.tmp" && mv "$TMPROOT/specs/state.json.tmp" "$TMPROOT/specs/state.json"
LOCK_DIR_14="$TMPROOT/specs/832_own_task_self_pid_case/.lock"
write_holder_fixture "$LOCK_DIR_14" 832 "sess_case14_holder" 90 "$OWN_PID" "self"
# Deliberately no specs/.sessions/sess_case14_holder.json -- exercises the no-registry-entry
# fallback branch.

acquire_out14=$("$TL" acquire 832 implement "sess_case14_acquirer" "/revise 832" 2>&1); rc14=$?
if [ "$rc14" -eq 1 ] && [[ "$acquire_out14" == *"ABORT:"* ]] && [[ "$acquire_out14" == *"demonstrably live"* ]]; then
  common_test_pass "(14) a pid_source=self holder with no registry entry and a live pid still ABORTs"
else
  common_test_fail "(14) expected ABORT/exit 1 naming demonstrably live, got exit=$rc14 out=[$acquire_out14]"
fi

# ═══════════════════════════════════════════════════════════════════════
# Case 15: a project with NO lock of its own, but a cross-project file_scope overlap against a
# held FRESH foreign lock -- check still prints exactly `free` on stdout and exits 0 (unchanged),
# but now emits a NOTE: line on stderr naming the overlap this project's own `acquire` would
# ABORT on. This is the plan's named defect: check reporting free while acquire refuses.
# ═══════════════════════════════════════════════════════════════════════
common_test_info "=== Case 15: free + cross-project overlap -> free/exit 0 on stdout, NOTE on stderr ==="
jq '.active_projects += [
  {"project_number": 840, "project_name": "note_overlap_holder", "status": "implementing", "task_type": "general", "file_scope": ["specs/shared/f.md"]},
  {"project_number": 841, "project_name": "note_overlap_checked", "status": "implementing", "task_type": "general", "file_scope": ["specs/shared/f.md"]}
]' "$TMPROOT/specs/state.json" > "$TMPROOT/specs/state.json.tmp" && mv "$TMPROOT/specs/state.json.tmp" "$TMPROOT/specs/state.json"
LOCK_DIR_15="$TMPROOT/specs/840_note_overlap_holder/.lock"
write_holder_fixture "$LOCK_DIR_15" 840 "sess_case15_holder" 2
# Deliberately NO .lock directory created for project 841 -- check must report free for it. The
# project directory itself must still exist: resolve_task_dir's non-create mode requires it.
mkdir -p "$TMPROOT/specs/841_note_overlap_checked"

out15=$("$TL" check 841 2>"$TMPROOT/case15.stderr"); rc15=$?
if [ "$rc15" -eq 0 ] && [ "$out15" = "free" ]; then
  common_test_pass "(15a) stdout is exactly 'free' and exit code is 0, unchanged by the new diagnostic"
else
  common_test_fail "(15a) expected stdout 'free'/exit 0, got exit=$rc15 out=[$out15]"
fi
if grep -qF "NOTE:" "$TMPROOT/case15.stderr" && grep -qF "840" "$TMPROOT/case15.stderr"; then
  common_test_pass "(15b) a NOTE: line on stderr names the overlapping project 840"
else
  common_test_fail "(15b) expected a NOTE: line naming project 840 on stderr, got: $(cat "$TMPROOT/case15.stderr")"
fi

# ═══════════════════════════════════════════════════════════════════════
# Case 16: the same free-lock project, but with no cross-project overlap at all -- the
# diagnostic emits nothing on stderr.
# ═══════════════════════════════════════════════════════════════════════
common_test_info "=== Case 16: free + no overlap -> free/exit 0, nothing on stderr ==="
jq '.active_projects += [{"project_number": 842, "project_name": "note_no_overlap_checked", "status": "implementing", "task_type": "general", "file_scope": ["specs/shared/g-unique.md"]}]' \
  "$TMPROOT/specs/state.json" > "$TMPROOT/specs/state.json.tmp" && mv "$TMPROOT/specs/state.json.tmp" "$TMPROOT/specs/state.json"
mkdir -p "$TMPROOT/specs/842_note_no_overlap_checked"

out16=$("$TL" check 842 2>"$TMPROOT/case16.stderr"); rc16=$?
if [ "$rc16" -eq 0 ] && [ "$out16" = "free" ] && [ ! -s "$TMPROOT/case16.stderr" ]; then
  common_test_pass "(16) free/exit 0 unchanged, and stderr is empty (no spurious NOTE: line)"
else
  common_test_fail "(16) expected free/exit 0 with empty stderr, got exit=$rc16 out=[$out16] stderr=[$(cat "$TMPROOT/case16.stderr" 2>/dev/null)]"
fi

# ═══════════════════════════════════════════════════════════════════════
# Case 17: held-fresh/held-stale verdicts' stdout line and exit code stay byte-identical with
# the new diagnostic active (re-asserts earlier cases explicitly in this phase's own terms, now
# additionally capturing stderr to confirm it carries no NOTE: line for a project with no own
# file_scope at all).
# ═══════════════════════════════════════════════════════════════════════
common_test_info "=== Case 17: held-fresh/held-stale stdout+exit unchanged, no stray NOTE on an unscoped project ==="
out17_fresh=$("$TL" check 705 2>"$TMPROOT/case17.stderr"); rc17_fresh=$?
if [ "$rc17_fresh" -eq 1 ] && [[ "$out17_fresh" == held-fresh* ]] && [ ! -s "$TMPROOT/case17.stderr" ]; then
  common_test_pass "(17a) held-fresh (no own file_scope) stdout/exit unchanged, empty stderr"
else
  common_test_fail "(17a) expected held-fresh/exit 1 with empty stderr, got exit=$rc17_fresh out=[$out17_fresh] stderr=[$(cat "$TMPROOT/case17.stderr" 2>/dev/null)]"
fi

out17_live=$("$TL" check 820 2>"$TMPROOT/case17b.stderr"); rc17_live=$?
if [ "$rc17_live" -eq 2 ] && [[ "$out17_live" == held-stale* ]]; then
  common_test_pass "(17b) held-stale (no own file_scope) stdout/exit unchanged"
else
  common_test_fail "(17b) expected held-stale/exit 2, got exit=$rc17_live out=[$out17_live]"
fi

# ═══════════════════════════════════════════════════════════════════════
echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"
[ "$FAILED" -eq 0 ] && exit 0 || exit 1
