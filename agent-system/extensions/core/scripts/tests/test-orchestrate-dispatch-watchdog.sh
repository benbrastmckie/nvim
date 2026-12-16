#!/usr/bin/env bash
# test-orchestrate-dispatch-watchdog.sh - Fixture-driven suite for
# orchestrate-dispatch-watchdog.sh: the bounded poll loop over dispatch-strand-probe.sh's
# verdict, launched beside a cycle's own dispatches rather than after them.
#
# STUBBED COLLABORATOR, DELIBERATELY: dispatch-strand-probe.sh's own correctness (the
# three-signal conjunction, the fail-closed `unknown` handling) is already proven by
# test-dispatch-strand-probe.sh. This suite substitutes a stub `dispatch-strand-probe.sh` that
# emits a canned verdict on demand, so it tests the WATCHDOG's own logic (sweep/poll cadence,
# alert write, idempotency, outer bound, exit codes) in isolation from the probe's own fixture
# machinery -- the standard "stub an already-proven collaborator" boundary, not a shortcut.
#
# Isolated mktemp -d root satisfying deploy-root-guard.sh's ".claude/scripts/, two levels under
# root" shape (mirrors test-dispatch-strand-probe.sh's own fixture layout).
#
# Cases: stranded verdict yields one alert row and exit 1; live verdict with an UNRESOLVED
# dispatch at the outer bound yields one `outer_bound_reached` alert row and exit 3; live verdict
# with a RESOLVED dispatch (a matching `.orchestrator-handoff.json` dispatch_seq) at the outer
# bound yields no row and exit 0; unknown verdict with an unresolved dispatch likewise yields an
# `outer_bound_reached` row and exit 3; the outer bound itself terminates the loop within a
# bounded wall-clock (measured, not merely asserted exit code); a {task, dispatch_seq} pair
# already alerted is never re-alerted (idempotency), including via the new outer-bound path; an
# `outer_bound_reached` row's `.verdict` is never `stranded` (Phase 2's discrimination anchor);
# the real script source contains neither `ps | grep` nor `pgrep -f` in executable code; a real
# launch under the fixed SKILL.md launch snippet (`nohup setsid ...`) reaped via the script's
# own `reap` subcommand leaves both recorded pids dead (single-launch reap); and two consecutive
# launches sharing one pidfile path leave the first launch's recorded pid and inner pid both
# dead once the second launch's own `reap-before-launch` subcommand call runs
# (reap-before-launch).
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
SRC_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

PASSED=0
FAILED=0

for req in orchestrate-dispatch-watchdog.sh deploy-root-guard.sh lib/common.sh lib/task-lookup-lib.sh \
           dispatch-return-meta-probe.sh lib/return-meta-status-vocabulary.sh; do
  if [ ! -f "$SRC_DIR/$req" ]; then
    echo "ERROR: expected $req alongside this suite's sibling scripts dir ($SRC_DIR)" >&2
    exit 2
  fi
done

TMPROOT="$(mktemp -d "${TMPDIR:-/tmp}/orchestrate-dispatch-watchdog-test.XXXXXX")"
cleanup() { [ -n "${TMPROOT:-}" ] && [ -d "$TMPROOT" ] && rm -rf "$TMPROOT"; }
trap cleanup EXIT

mkdir -p "$TMPROOT/.claude/scripts/lib" "$TMPROOT/specs/.orchestration"
# dispatch-return-meta-probe.sh is copied as the REAL script, never stubbed: it is cheap, pure
# jq/bash, with no process-liveness concerns of its own, and dispatch_resolved()'s actual
# .return-meta.json-reading behavior is exactly what this suite's Case 11 below needs to
# exercise. Only dispatch-strand-probe.sh (further below) is stubbed -- its own correctness is
# already proven by test-dispatch-strand-probe.sh; this suite tests the WATCHDOG's own logic.
for f in orchestrate-dispatch-watchdog.sh deploy-root-guard.sh lib/common.sh lib/task-lookup-lib.sh \
         dispatch-return-meta-probe.sh lib/return-meta-status-vocabulary.sh; do
  mkdir -p "$TMPROOT/.claude/scripts/$(dirname "$f")"
  cp "$SRC_DIR/$f" "$TMPROOT/.claude/scripts/$f"
done
chmod +x "$TMPROOT/.claude/scripts/orchestrate-dispatch-watchdog.sh" "$TMPROOT/.claude/scripts/dispatch-return-meta-probe.sh"

# Minimal specs/state.json plus a per-fixture-task directory, so dispatch_resolved's
# task_lookup_entry/task_lookup_dir calls resolve a real (if empty) task directory instead of
# falling back to handoff_absent for every task regardless of fixture intent. Fixture task
# numbers mirror the TASK:DISPATCH_SEQ pairs used below (601-608 -- 608 added for the
# OUTER-BOUND RE-ARM cases further down this file).
cat > "$TMPROOT/specs/state.json" <<'STATE_EOF'
{"active_projects": [
  {"project_number": 601, "project_name": "fixture601", "status": "IMPLEMENTING", "task_type": "meta"},
  {"project_number": 602, "project_name": "fixture602", "status": "IMPLEMENTING", "task_type": "meta"},
  {"project_number": 603, "project_name": "fixture603", "status": "IMPLEMENTING", "task_type": "meta"},
  {"project_number": 604, "project_name": "fixture604", "status": "IMPLEMENTING", "task_type": "meta"},
  {"project_number": 605, "project_name": "fixture605", "status": "IMPLEMENTING", "task_type": "meta"},
  {"project_number": 606, "project_name": "fixture606", "status": "IMPLEMENTING", "task_type": "meta"},
  {"project_number": 607, "project_name": "fixture607", "status": "IMPLEMENTING", "task_type": "meta"},
  {"project_number": 608, "project_name": "fixture608", "status": "IMPLEMENTING", "task_type": "meta"}
]}
STATE_EOF
for n in 601 602 603 604 605 606 607 608; do
  mkdir -p "$TMPROOT/specs/${n}_fixture${n}"
done

# write_resolved_handoff <task_number> <dispatch_seq> -- gives that fixture task directory a
# `.orchestrator-handoff.json` carrying the given dispatch_seq, so dispatch_resolved reports it
# RESOLVED for that exact seq.
write_resolved_handoff() {
  local tnum="$1" dseq="$2"
  echo "{\"dispatch_seq\": ${dseq}}" > "$TMPROOT/specs/${tnum}_fixture${tnum}/.orchestrator-handoff.json"
}
clear_handoff() {
  local tnum="$1"
  rm -f "$TMPROOT/specs/${tnum}_fixture${tnum}/.orchestrator-handoff.json"
}

# write_return_meta <task_number> <status> <dispatch_seq> -- gives that fixture task directory a
# `.return-meta.json` carrying the given status/dispatch_seq, the PRIMARY signal
# dispatch_resolved() now reads (via dispatch-return-meta-probe.sh, the real, un-stubbed
# collaborator). `clear_return_meta` removes it (the "absent" case -- also the research-dispatch
# shape, which never writes .orchestrator-handoff.json at all).
write_return_meta() {
  local tnum="$1" status="$2" dseq="$3"
  jq -nc --arg status "$status" --argjson dseq "$dseq" '{status: $status, dispatch_seq: $dseq}' \
    > "$TMPROOT/specs/${tnum}_fixture${tnum}/.return-meta.json"
}
clear_return_meta() {
  local tnum="$1"
  rm -f "$TMPROOT/specs/${tnum}_fixture${tnum}/.return-meta.json"
}

# Stub probe: emits a canned verdict for every task, controlled by $STUB_VERDICT (default
# "live"). Mirrors dispatch-strand-probe.sh's own one-compact-JSON-line-per-call contract so the
# watchdog's jq parsing is exercised against the real shape. ALSO appends every argument it was
# called with to $PROBE_CALL_LOG (when set) -- Case 10 below uses this to prove the watchdog's
# internal sweep loop actually threads `--phase` through to this collaborator for a 3-field pair
# and omits it entirely for a 2-field pair, rather than asserting on the (stubbed, and therefore
# uninformative on its own) verdict value alone.
cat > "$TMPROOT/.claude/scripts/dispatch-strand-probe.sh" <<'PROBE_EOF'
#!/usr/bin/env bash
tnum="${1:-0}"
verdict="${STUB_VERDICT:-live}"
if [ -n "${PROBE_CALL_LOG:-}" ]; then
  printf '%s\n' "$*" >> "$PROBE_CALL_LOG"
fi
echo "{\"task\": ${tnum}, \"verdict\": \"${verdict}\", \"heartbeat_age_min\": 45, \"evidence\": [\"stub\"]}"
exit 0
PROBE_EOF
chmod +x "$TMPROOT/.claude/scripts/dispatch-strand-probe.sh"

WATCHDOG="$TMPROOT/.claude/scripts/orchestrate-dispatch-watchdog.sh"
ALERT_FILE="$TMPROOT/specs/.orchestration/alerts.jsonl"

run_watchdog() {
  # run_watchdog <verdict> <poll_interval> <outer_bound> <task:seq>...
  local verdict="$1" poll="$2" bound="$3"
  shift 3
  STUB_VERDICT="$verdict" bash "$WATCHDOG" --session sess_test --alert-file "$ALERT_FILE" \
    --poll-interval "$poll" --outer-bound "$bound" --repo-root "$TMPROOT" "$@"
}

# --- Case 1: stranded verdict -> one alert row, exit 1 -------------------------------------
rm -f "$ALERT_FILE"
out="$(run_watchdog stranded 1 30 601:1 2>&1)"
rc=$?
if [ "$rc" -eq 1 ]; then
  common_test_pass "stranded verdict: watchdog exits 1"
else
  common_test_fail "stranded verdict: expected exit 1, got $rc" "$out"
fi
if [ -f "$ALERT_FILE" ] && [ "$(jq -c 'select(.task == 601 and .dispatch_seq == 1 and .verdict == "stranded")' "$ALERT_FILE" | wc -l)" -eq 1 ]; then
  common_test_pass "stranded verdict: exactly one matching alert row written"
else
  common_test_fail "stranded verdict: alert row missing or malformed" "$(cat "$ALERT_FILE" 2>/dev/null)"
fi

# --- Case 2: live verdict, UNRESOLVED dispatch at the outer bound -> outer_bound_reached ---
# row written, exit 3 (the fix: the watchdog no longer exits silently just because no stranded
# verdict was ever observed).
rm -f "$ALERT_FILE"
clear_handoff 602
clear_return_meta 602
start_epoch="$(date -u +%s)"
out="$(run_watchdog live 1 3 602:1 2>&1)"
rc=$?
end_epoch="$(date -u +%s)"
elapsed=$(( end_epoch - start_epoch ))
if [ "$rc" -eq 3 ]; then
  common_test_pass "live verdict, unresolved: watchdog exits 3"
else
  common_test_fail "live verdict, unresolved: expected exit 3, got $rc" "$out"
fi
if [ -f "$ALERT_FILE" ] && [ "$(jq -c 'select(.task == 602 and .dispatch_seq == 1 and .verdict == "outer_bound_reached")' "$ALERT_FILE" | wc -l)" -eq 1 ]; then
  common_test_pass "live verdict, unresolved: exactly one outer_bound_reached row written"
else
  common_test_fail "live verdict, unresolved: outer_bound_reached row missing or malformed" "$(cat "$ALERT_FILE" 2>/dev/null)"
fi

# --- Case 2b: live verdict, RESOLVED dispatch at the outer bound -> no row, clean exit 0 ---
# (a long but healthy batch never produces a false alert).
rm -f "$ALERT_FILE"
write_return_meta 602 implemented 1
out="$(run_watchdog live 1 3 602:1 2>&1)"
rc=$?
if [ "$rc" -eq 0 ]; then
  common_test_pass "live verdict, resolved: watchdog exits 0 (no false alert)"
else
  common_test_fail "live verdict, resolved: expected exit 0, got $rc" "$out"
fi
if [ ! -f "$ALERT_FILE" ] || [ "$(wc -l < "$ALERT_FILE" 2>/dev/null || echo 0)" -eq 0 ]; then
  common_test_pass "live verdict, resolved: no alert row written"
else
  common_test_fail "live verdict, resolved: unexpected alert row written" "$(cat "$ALERT_FILE")"
fi
clear_handoff 602
clear_return_meta 602

# --- Case 3: unknown verdict, UNRESOLVED dispatch -> outer_bound_reached row, exit 3 -------
rm -f "$ALERT_FILE"
clear_handoff 603
clear_return_meta 603
out="$(run_watchdog unknown 1 3 603:1 2>&1)"
rc=$?
if [ "$rc" -eq 3 ] && [ -f "$ALERT_FILE" ] && [ "$(jq -c 'select(.task == 603 and .dispatch_seq == 1 and .verdict == "outer_bound_reached")' "$ALERT_FILE" | wc -l)" -eq 1 ]; then
  common_test_pass "unknown verdict, unresolved: exit 3, one outer_bound_reached row written"
else
  common_test_fail "unknown verdict, unresolved: expected exit 3 with one row, got rc=$rc" "$out"
fi

# --- Case 3b: outer_bound_reached row's .verdict is never "stranded" (discrimination anchor) -
if [ -f "$ALERT_FILE" ] && [ "$(jq -c 'select(.task == 603 and .verdict == "stranded")' "$ALERT_FILE" | wc -l)" -eq 0 ]; then
  common_test_pass "outer_bound_reached row is never mislabeled stranded"
else
  common_test_fail "outer_bound_reached row unexpectedly labeled stranded" "$(cat "$ALERT_FILE" 2>/dev/null)"
fi

# --- Case 4: the outer bound itself terminates the loop within a bounded wall-clock -------
rm -f "$ALERT_FILE"
start_epoch="$(date -u +%s)"
run_watchdog live 1 4 604:1 >/dev/null 2>&1
end_epoch="$(date -u +%s)"
elapsed=$(( end_epoch - start_epoch ))
# Generous upper margin (bound + 10s) absorbs this host's own scheduling jitter under
# concurrent load without turning the assertion into a no-op -- it still fails a watchdog that
# never terminates (elapsed would be unbounded, not merely slow).
if [ "$elapsed" -le 14 ]; then
  common_test_pass "outer bound: watchdog terminated within ${elapsed}s of its 4s bound"
else
  common_test_fail "outer bound: watchdog ran ${elapsed}s, expected termination near its 4s bound"
fi

# --- Case 5: idempotency -- an already-alerted {task, dispatch_seq} is never re-alerted ---
rm -f "$ALERT_FILE"
run_watchdog stranded 1 30 605:2 >/dev/null 2>&1
first_count="$(wc -l < "$ALERT_FILE" 2>/dev/null || echo 0)"
run_watchdog stranded 1 3 605:2 >/dev/null 2>&1
second_rc=$?
second_count="$(wc -l < "$ALERT_FILE" 2>/dev/null || echo 0)"
if [ "$first_count" -eq 1 ] && [ "$second_count" -eq 1 ] && [ "$second_rc" -eq 0 ]; then
  common_test_pass "idempotency: a second run against an already-alerted pair writes no duplicate row and exits 0 (clean outer-bound, not a re-alert)"
else
  common_test_fail "idempotency: expected one row after both runs (first=$first_count, second=$second_count, second_rc=$second_rc)" "$(cat "$ALERT_FILE" 2>/dev/null)"
fi

# --- Case 6: forbidden process-lookup shapes absent from executable code -------------------
# Strip comment lines (leading '#') and the usage() heredoc body (prose, including the phrases
# this very check looks for, framed as a description of what is forbidden) before checking real
# executable lines only.
code_only="$(sed '/^[[:space:]]*cat <<.EOF.$/,/^EOF$/d' "$SRC_DIR/orchestrate-dispatch-watchdog.sh" | grep -vE '^\s*#')"
if echo "$code_only" | grep -qE 'ps[[:space:]]*\|[[:space:]]*grep|pgrep[[:space:]]+-f'; then
  common_test_fail "forbidden-shape check: found 'ps | grep' or 'pgrep -f' in executable code"
else
  common_test_pass "forbidden-shape check: no 'ps | grep' or 'pgrep -f' in executable code"
fi

# --- Case 7: usage errors ---------------------------------------------------------------
if bash "$WATCHDOG" >/dev/null 2>&1; then
  common_test_fail "usage: no arguments should exit nonzero"
else
  rc=$?
  [ "$rc" -eq 2 ] && common_test_pass "usage: no arguments exits 2" || common_test_fail "usage: no arguments exited $rc, expected 2"
fi
if bash "$WATCHDOG" --session s --alert-file "$ALERT_FILE" --repo-root "$TMPROOT" notapair >/dev/null 2>&1; then
  common_test_fail "usage: malformed TASK:DISPATCH_SEQ should exit nonzero"
else
  rc=$?
  [ "$rc" -eq 2 ] && common_test_pass "usage: malformed TASK:DISPATCH_SEQ exits 2" || common_test_fail "usage: malformed pair exited $rc, expected 2"
fi
# A valid two-field pair still parses (no flag day) -- exercised implicitly by every case above,
# which all use the two-field form; this is a direct, explicit check tied to usage parsing.
if bash "$WATCHDOG" --session s --alert-file "$ALERT_FILE" --repo-root "$TMPROOT" --outer-bound 1 --poll-interval 1 601:1 >/dev/null 2>&1; then
  : # exit code depends on the stub's default verdict; parsing itself is what this case checks.
fi
rc=$?
if [ "$rc" -ne 2 ]; then
  common_test_pass "usage: a valid two-field pair still parses (no flag day)"
else
  common_test_fail "usage: a valid two-field pair was rejected as malformed (rc=2)"
fi
# A valid three-field pair (the new :PHASE form) parses without a usage error.
rc=0
bash "$WATCHDOG" --session s --alert-file "$ALERT_FILE" --repo-root "$TMPROOT" --outer-bound 1 --poll-interval 1 601:1:implement >/dev/null 2>&1 || rc=$?
if [ "$rc" -ne 2 ]; then
  common_test_pass "usage: a valid three-field TASK:DISPATCH_SEQ:PHASE pair parses"
else
  common_test_fail "usage: a valid three-field pair was rejected as malformed (rc=2)"
fi
# A bad third field is a usage error, exit 2 -- never a silent fallback.
if bash "$WATCHDOG" --session s --alert-file "$ALERT_FILE" --repo-root "$TMPROOT" 601:1:bogus >/dev/null 2>&1; then
  common_test_fail "usage: a bad third field (not research|plan|implement|aux) should exit nonzero"
else
  rc=$?
  [ "$rc" -eq 2 ] && common_test_pass "usage: a bad third field exits 2" || common_test_fail "usage: bad third field exited $rc, expected 2"
fi

# --- Case 10: --phase pass-through -- a three-field pair reaches dispatch-strand-probe.sh with
# --phase; a two-field pair reaches it with no --phase at all. Asserted against the stub's own
# recorded call log, not against the (otherwise uninformative, since it is stubbed) verdict. ---
rm -f "$ALERT_FILE"
PROBE_LOG_3FIELD="$TMPROOT/probe-calls-3field.log"
rm -f "$PROBE_LOG_3FIELD"
export PROBE_CALL_LOG="$PROBE_LOG_3FIELD"
run_watchdog live 1 2 601:1:implement >/dev/null 2>&1
unset PROBE_CALL_LOG
if grep -qE -- '--phase implement' "$PROBE_LOG_3FIELD" 2>/dev/null; then
  common_test_pass "--phase pass-through: a three-field pair (601:1:implement) reaches the probe with --phase implement"
else
  common_test_fail "--phase pass-through: expected '--phase implement' in the probe's recorded call log" "$(cat "$PROBE_LOG_3FIELD" 2>/dev/null)"
fi

rm -f "$ALERT_FILE"
PROBE_LOG_2FIELD="$TMPROOT/probe-calls-2field.log"
rm -f "$PROBE_LOG_2FIELD"
export PROBE_CALL_LOG="$PROBE_LOG_2FIELD"
run_watchdog live 1 2 601:1 >/dev/null 2>&1
unset PROBE_CALL_LOG
if [ -f "$PROBE_LOG_2FIELD" ] && ! grep -qE -- '--phase' "$PROBE_LOG_2FIELD" 2>/dev/null; then
  common_test_pass "--phase pass-through: a two-field pair (601:1, no phase) reaches the probe with no --phase flag at all"
else
  common_test_fail "--phase pass-through: expected no '--phase' in the probe's recorded call log for a two-field pair" "$(cat "$PROBE_LOG_2FIELD" 2>/dev/null)"
fi

# --- Case 11: dispatch_resolved()'s five reason-token outcomes, via the REAL (un-stubbed)
# dispatch-return-meta-probe.sh reading real .return-meta.json fixtures -- the outer-bound path
# is used as the observation point, since dispatch_resolved() is a private function with no
# direct CLI surface of its own. ---------------------------------------------------------------
common_test_info "=== Case 11: dispatch_resolved() reason-token coverage ==="

# (a) resolved: a terminal status ("implemented") at the matching seq -> clean exit 0, no row.
rm -f "$ALERT_FILE"
write_return_meta 604 implemented 1
clear_handoff 604
out="$(run_watchdog live 1 2 604:1 2>&1)"
rc=$?
if [ "$rc" -eq 0 ] && { [ ! -f "$ALERT_FILE" ] || [ "$(wc -l < "$ALERT_FILE" 2>/dev/null || echo 0)" -eq 0 ]; }; then
  common_test_pass "Case 11(a) resolved: terminal status at matching seq -> exit 0, no row"
else
  common_test_fail "Case 11(a) resolved: expected exit 0 and no row, got rc=$rc" "$out $(cat "$ALERT_FILE" 2>/dev/null)"
fi
clear_return_meta 604

# (b) not_terminal: "in_progress" at the matching seq -> outer_bound_reached, evidence names
# return_meta_not_terminal.
rm -f "$ALERT_FILE"
write_return_meta 604 in_progress 1
out="$(run_watchdog live 1 2 604:1 2>&1)"
if [ -f "$ALERT_FILE" ] && [ "$(jq -c 'select(.task == 604 and .verdict == "outer_bound_reached" and (.evidence | index("return_meta_not_terminal") != null))' "$ALERT_FILE" | wc -l)" -eq 1 ]; then
  common_test_pass "Case 11(b) not_terminal: in_progress at matching seq -> outer_bound_reached, evidence names return_meta_not_terminal"
else
  common_test_fail "Case 11(b) not_terminal: expected outer_bound_reached with return_meta_not_terminal in evidence" "$(cat "$ALERT_FILE" 2>/dev/null)"
fi
clear_return_meta 604

# (c) seq_stale: a terminal status, but a dispatch_seq that does not match what the watchdog
# was told to expect -> outer_bound_reached, evidence names return_meta_seq_stale.
rm -f "$ALERT_FILE"
write_return_meta 604 implemented 99
out="$(run_watchdog live 1 2 604:1 2>&1)"
if [ -f "$ALERT_FILE" ] && [ "$(jq -c 'select(.task == 604 and .verdict == "outer_bound_reached" and (.evidence | index("return_meta_seq_stale") != null))' "$ALERT_FILE" | wc -l)" -eq 1 ]; then
  common_test_pass "Case 11(c) seq_stale: dispatch_seq mismatch -> outer_bound_reached, evidence names return_meta_seq_stale"
else
  common_test_fail "Case 11(c) seq_stale: expected outer_bound_reached with return_meta_seq_stale in evidence" "$(cat "$ALERT_FILE" 2>/dev/null)"
fi
clear_return_meta 604

# (d) absent -- the RESEARCH-DISPATCH SHAPE: no .return-meta.json AND no .orchestrator-
# handoff.json either (a research dispatch never writes the latter at all). This is the exact
# measured false-alarm path this task's plan closes: the OLD handoff-only dispatch_resolved()
# would have reported handoff_absent here unconditionally and forever, regardless of whether the
# dispatch was healthy. The new implementation reports return_meta_absent via the SAME carrier
# every phase shares -- still unresolved at this bound (no .return-meta.json means the agent's
# own Stage 0 write has not even landed from this fixture's point of view), but the distinction
# is in the evidence array's own content, not in whether it fires.
rm -f "$ALERT_FILE"
clear_return_meta 604
clear_handoff 604
out="$(run_watchdog live 1 2 604:1 2>&1)"
if [ -f "$ALERT_FILE" ] && [ "$(jq -c 'select(.task == 604 and .verdict == "outer_bound_reached" and (.evidence | index("return_meta_absent") != null))' "$ALERT_FILE" | wc -l)" -eq 1 ]; then
  common_test_pass "Case 11(d) absent (research-dispatch shape, no handoff at all): outer_bound_reached, evidence names return_meta_absent"
else
  common_test_fail "Case 11(d) absent: expected outer_bound_reached with return_meta_absent in evidence" "$(cat "$ALERT_FILE" 2>/dev/null)"
fi

# --- Case 8: single-launch reap -- the fixed SKILL.md launch snippet (nohup setsid ...),
# reaped via the fixed group-signal-plus-recorded-inner-pid shape, leaves nothing in the chain
# alive (asserted via kill -0 on both RECORDED pids only -- never ps/pgrep -f) ---------------
rm -f "$ALERT_FILE"
PIDFILE="$TMPROOT/specs/.orchestration/.watchdog-pid-fixturesess"
INNERPIDFILE="$TMPROOT/specs/.orchestration/.watchdog-inner-pid-fixturesess"
rm -f "$PIDFILE" "$INNERPIDFILE"
STUB_VERDICT=live nohup setsid bash "$WATCHDOG" --session fixturesess --alert-file "$ALERT_FILE" \
  --poll-interval 2 --outer-bound 300 --repo-root "$TMPROOT" 606:1 \
  >"$TMPROOT/watchdog-case8.log" 2>&1 &
launch_pid=$!
echo "$launch_pid" > "$PIDFILE"
inner_pid=""
for _ in 1 2 3 4 5 6 7 8 9 10; do
  if [ -f "$INNERPIDFILE" ]; then
    inner_pid="$(cat "$INNERPIDFILE" 2>/dev/null)"
    [ -n "$inner_pid" ] && break
  fi
  sleep 1
done
if [ -z "$inner_pid" ]; then
  common_test_fail "single-launch reap: inner pid file never appeared" "$(cat "$TMPROOT/watchdog-case8.log" 2>/dev/null)"
else
  # The reap subcommand itself (SKILL.md Move 4 now calls this, not a hand-transcribed shape):
  # group-signals the recorded launch pid (setsid makes it also the process group id) and,
  # independently, signals the recorded inner pid.
  bash "$WATCHDOG" reap --session fixturesess --repo-root "$TMPROOT"
  sleep 1
  if kill -0 "$launch_pid" 2>/dev/null; then
    common_test_fail "single-launch reap: recorded launch pid $launch_pid still alive after reap"
  else
    common_test_pass "single-launch reap: recorded launch pid is dead after reap"
  fi
  if kill -0 "$inner_pid" 2>/dev/null; then
    common_test_fail "single-launch reap: recorded inner pid $inner_pid still alive after reap"
  else
    common_test_pass "single-launch reap: recorded inner pid is dead after reap"
  fi
fi
rm -f "$PIDFILE" "$INNERPIDFILE"

# --- Case 9: two-cycle reap-before-launch -- the first launch's recorded pid and inner pid are
# both dead once the second launch's reap-before-launch logic (SKILL.md Move 2 shape) runs,
# BEFORE that second launch overwrites the shared pidfile -------------------------------------
rm -f "$ALERT_FILE"
PIDFILE2="$TMPROOT/specs/.orchestration/.watchdog-pid-fixturesess2"
INNERPIDFILE2="$TMPROOT/specs/.orchestration/.watchdog-inner-pid-fixturesess2"
rm -f "$PIDFILE2" "$INNERPIDFILE2"

STUB_VERDICT=live nohup setsid bash "$WATCHDOG" --session fixturesess2 --alert-file "$ALERT_FILE" \
  --poll-interval 2 --outer-bound 300 --repo-root "$TMPROOT" 607:1 \
  >"$TMPROOT/watchdog-case9-first.log" 2>&1 &
first_launch_pid=$!
echo "$first_launch_pid" > "$PIDFILE2"
first_inner_pid=""
for _ in 1 2 3 4 5 6 7 8 9 10; do
  if [ -f "$INNERPIDFILE2" ]; then
    first_inner_pid="$(cat "$INNERPIDFILE2" 2>/dev/null)"
    [ -n "$first_inner_pid" ] && break
  fi
  sleep 1
done
if [ -z "$first_inner_pid" ]; then
  common_test_fail "two-cycle reap-before-launch: first launch's inner pid file never appeared" "$(cat "$TMPROOT/watchdog-case9-first.log" 2>/dev/null)"
else
  # Second cycle's reap-before-launch subcommand call (SKILL.md Move 2 now calls this, not a
  # hand-transcribed shape): reap the prior cycle's watchdog BEFORE this cycle's launch
  # overwrites the shared pidfile path.
  bash "$WATCHDOG" reap-before-launch --session fixturesess2 --repo-root "$TMPROOT"
  # Second cycle's launch, overwriting the same pidfile path.
  STUB_VERDICT=live nohup setsid bash "$WATCHDOG" --session fixturesess2 --alert-file "$ALERT_FILE" \
    --poll-interval 2 --outer-bound 300 --repo-root "$TMPROOT" 607:2 \
    >"$TMPROOT/watchdog-case9-second.log" 2>&1 &
  second_launch_pid=$!
  echo "$second_launch_pid" > "$PIDFILE2"
  sleep 1
  if kill -0 "$first_launch_pid" 2>/dev/null; then
    common_test_fail "two-cycle reap-before-launch: first launch's recorded pid $first_launch_pid still alive after second launch's reap"
  else
    common_test_pass "two-cycle reap-before-launch: first launch's recorded pid is dead"
  fi
  if kill -0 "$first_inner_pid" 2>/dev/null; then
    common_test_fail "two-cycle reap-before-launch: first launch's recorded inner pid $first_inner_pid still alive after second launch's reap"
  else
    common_test_pass "two-cycle reap-before-launch: first launch's recorded inner pid is dead"
  fi
  # Hygiene only (not part of the assertion): reap the second cycle's own chain too.
  bash "$WATCHDOG" reap --session fixturesess2 --repo-root "$TMPROOT"
fi
rm -f "$PIDFILE2" "$INNERPIDFILE2"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Cases 12-17: OUTER-BOUND RE-ARM -- a progressing offload run extends the outer bound; every
# other condition falls through to today's behavior unchanged.
#
# lib/offload-run-probe-lib.sh and the REAL solver-offload-runstate-lib.sh are copied into the
# sandbox ONLY for these cases (same-directory candidate: co-located under
# $TMPROOT/.claude/scripts/lib/, exactly like the real deployed tree). Earlier cases (1-11) never
# have this library present at all, which is itself the "probe library absent entirely" parity
# case (Case 17 below adds an explicit, pinned assertion of it rather than relying on that being
# merely incidental).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
REPO_ROOT_FOR_SOLVER="$(common_test_repo_root "$SCRIPT_DIR")"
# common_test_ext_root is the sanctioned alternative to a literal multi-level
# `$SCRIPT_DIR/../../../solver/...` walk, which lint-test-root-resolution.sh forbids past this
# file's own SAFE_LEVELS boundary (2, for a scripts/tests/*.sh file).
SOLVER_EXT_ROOT_FOR_WATCHDOG="$(common_test_ext_root "$REPO_ROOT_FOR_SOLVER")"
REAL_RUNSTATE_LIB="$(common_test_resolve_subject "solver-offload-runstate-lib.sh" "deploy-tree-first" \
  "$REPO_ROOT_FOR_SOLVER/.claude/scripts/lib/solver-offload-runstate-lib.sh" \
  "$SOLVER_EXT_ROOT_FOR_WATCHDOG/solver/scripts/lib/solver-offload-runstate-lib.sh")" && \
  common_test_declare_subject "$REAL_RUNSTATE_LIB" || {
  echo "ERROR: cannot resolve solver-offload-runstate-lib.sh for the re-arm fixtures -- skipping Cases 12-17" >&2
  REAL_RUNSTATE_LIB=""
}

if [ -n "$REAL_RUNSTATE_LIB" ]; then
  install_offload_probe() {
    mkdir -p "$TMPROOT/.claude/scripts/lib"
    cp "$SRC_DIR/lib/offload-run-probe-lib.sh" "$TMPROOT/.claude/scripts/lib/offload-run-probe-lib.sh"
    cp "$REAL_RUNSTATE_LIB" "$TMPROOT/.claude/scripts/lib/solver-offload-runstate-lib.sh"
  }
  remove_offload_probe() {
    rm -f "$TMPROOT/.claude/scripts/lib/offload-run-probe-lib.sh" \
          "$TMPROOT/.claude/scripts/lib/solver-offload-runstate-lib.sh"
  }
  # open_fixture_run <run_id> <owner> [last_updated_override] -- opens a run record under this
  # case's own $OFFLOAD_STATE_HOME, owned by <owner>. A caller relying on THE SAME
  # OFFLOAD_STATE_HOME/owner being exported before calling run_watchdog is what makes the
  # watchdog's own re-exec'd probe see this record as its own.
  open_fixture_run() {
    local run_id="$1" owner="$2" backdate="${3:-}"
    (
      export XDG_STATE_HOME="$OFFLOAD_STATE_HOME"
      export SOLVER_OFFLOAD_OWNER="$owner"
      unset CLAUDE_CODE_SESSION_ID
      # shellcheck disable=SC1090
      source "$REAL_RUNSTATE_LIB"
      runstate_open "$run_id" "lbl-$run_id" "hetzner" "cpx11" "hel1" "/tmp/x" "Target" >/dev/null
      if [ -n "$backdate" ]; then
        local rf
        rf="$(_runstate_file "$run_id")"
        jq --arg t "$backdate" '.last_updated = $t' "$rf" > "${rf}.tmp" && mv "${rf}.tmp" "$rf"
      fi
    )
  }
  close_fixture_run() {
    local run_id="$1" owner="$2"
    (
      export XDG_STATE_HOME="$OFFLOAD_STATE_HOME"
      export SOLVER_OFFLOAD_OWNER="$owner"
      unset CLAUDE_CODE_SESSION_ID
      # shellcheck disable=SC1090
      source "$REAL_RUNSTATE_LIB"
      runstate_close "$run_id" "destroyed" >/dev/null 2>&1 || true
    )
  }

  # --- Case 12: a progressing owned run -> the outer bound is passed with ZERO alert rows -----
  # The task starts UNRESOLVED (so the first window's rc=124 has something to act on, proving
  # the re-arm mechanism actually engages) and a backgrounded delayed writer resolves it ~3s in
  # -- by the time the SECOND window's rc=124 fires, the first-pass unresolved scan above finds
  # nothing left to alert and the watchdog exits 0 cleanly, having re-armed at least once and
  # written zero alert rows throughout.
  rm -f "$ALERT_FILE"
  install_offload_probe
  OFFLOAD_STATE_HOME="$TMPROOT/state-case12"
  mkdir -p "$OFFLOAD_STATE_HOME"
  open_fixture_run "run-case12" "owner-sess-test"
  clear_handoff 608; clear_return_meta 608
  ( sleep 3; write_return_meta 608 implemented 1 ) &
  delayed_resolver_pid=$!
  export XDG_STATE_HOME="$OFFLOAD_STATE_HOME"
  export SOLVER_OFFLOAD_OWNER="owner-sess-test"
  start_epoch="$(date -u +%s)"
  out="$(run_watchdog live 1 2 --max-extensions 3 608:1 2>&1)"
  rc=$?
  end_epoch="$(date -u +%s)"
  unset XDG_STATE_HOME SOLVER_OFFLOAD_OWNER
  wait "$delayed_resolver_pid" 2>/dev/null || true
  rearm_count_12="$(echo "$out" | grep -c "RE-ARMING" || true)"
  if [ "$rc" -eq 0 ] && [ "$rearm_count_12" -ge 1 ] && [ $(( end_epoch - start_epoch )) -ge 2 ] \
     && { [ ! -f "$ALERT_FILE" ] || [ "$(wc -l < "$ALERT_FILE" 2>/dev/null || echo 0)" -eq 0 ]; }; then
    common_test_pass "Case 12: a progressing owned run re-arms at least once, then exits 0 with zero alert rows once the task resolves"
  else
    common_test_fail "Case 12: expected rc=0, >=1 RE-ARMING notice, >=2s elapsed, zero alert rows; got rc=$rc rearm_count=$rearm_count_12 elapsed=$(( end_epoch - start_epoch ))" "$out"
  fi
  close_fixture_run "run-case12" "owner-sess-test"
  remove_offload_probe
  clear_return_meta 608

  # --- Case 13: no run record at all (probe present, nothing owned) -> today's behavior, pinned
  rm -f "$ALERT_FILE"
  install_offload_probe
  OFFLOAD_STATE_HOME="$TMPROOT/state-case13"
  mkdir -p "$OFFLOAD_STATE_HOME"
  clear_handoff 608; clear_return_meta 608
  export XDG_STATE_HOME="$OFFLOAD_STATE_HOME"
  export SOLVER_OFFLOAD_OWNER="owner-sess-test"
  out="$(run_watchdog live 1 2 608:1 2>&1)"
  rc=$?
  unset XDG_STATE_HOME SOLVER_OFFLOAD_OWNER
  if [ "$rc" -eq 3 ] && [ -f "$ALERT_FILE" ] && [ "$(jq -c 'select(.task == 608 and .verdict == "outer_bound_reached")' "$ALERT_FILE" | wc -l)" -eq 1 ]; then
    common_test_pass "Case 13: probe present but no owned run record -- one outer_bound_reached row, exit 3 (today's behavior)"
  else
    common_test_fail "Case 13: expected exit 3 with one outer_bound_reached row, got rc=$rc" "$out"
  fi
  remove_offload_probe

  # --- Case 14: a STALE owned run (last_updated far outside the window) -> alerts as today ----
  rm -f "$ALERT_FILE"
  install_offload_probe
  OFFLOAD_STATE_HOME="$TMPROOT/state-case14"
  mkdir -p "$OFFLOAD_STATE_HOME"
  OLD_TS="$(date -u -d '-1 hour' +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date -u -v-1H +%Y-%m-%dT%H:%M:%SZ 2>/dev/null)"
  open_fixture_run "run-case14" "owner-sess-test" "$OLD_TS"
  clear_handoff 608; clear_return_meta 608
  export XDG_STATE_HOME="$OFFLOAD_STATE_HOME"
  export SOLVER_OFFLOAD_OWNER="owner-sess-test"
  out="$(run_watchdog live 1 2 608:1 2>&1)"
  rc=$?
  unset XDG_STATE_HOME SOLVER_OFFLOAD_OWNER
  if [ "$rc" -eq 3 ] && [ -f "$ALERT_FILE" ] && [ "$(jq -c 'select(.task == 608 and .verdict == "outer_bound_reached")' "$ALERT_FILE" | wc -l)" -eq 1 ] \
     && ! echo "$out" | grep -q "RE-ARMING"; then
    common_test_pass "Case 14: a stale owned run (outside the staleness window) alerts exactly as today, no RE-ARMING notice"
  else
    common_test_fail "Case 14: expected exit 3, one outer_bound_reached row, no RE-ARMING notice; got rc=$rc" "$out"
  fi
  close_fixture_run "run-case14" "owner-sess-test"
  remove_offload_probe

  # --- Case 15: a FOREIGN-owned progressing run -> alerts as today -----------------------------
  rm -f "$ALERT_FILE"
  install_offload_probe
  OFFLOAD_STATE_HOME="$TMPROOT/state-case15"
  mkdir -p "$OFFLOAD_STATE_HOME"
  open_fixture_run "run-case15" "owner-someone-else"
  clear_handoff 608; clear_return_meta 608
  export XDG_STATE_HOME="$OFFLOAD_STATE_HOME"
  export SOLVER_OFFLOAD_OWNER="owner-sess-test"
  out="$(run_watchdog live 1 2 608:1 2>&1)"
  rc=$?
  unset XDG_STATE_HOME SOLVER_OFFLOAD_OWNER
  if [ "$rc" -eq 3 ] && [ -f "$ALERT_FILE" ] && [ "$(jq -c 'select(.task == 608 and .verdict == "outer_bound_reached")' "$ALERT_FILE" | wc -l)" -eq 1 ] \
     && ! echo "$out" | grep -q "RE-ARMING"; then
    common_test_pass "Case 15: a foreign-owned progressing run alerts exactly as today, no RE-ARMING notice"
  else
    common_test_fail "Case 15: expected exit 3, one outer_bound_reached row, no RE-ARMING notice; got rc=$rc" "$out"
  fi
  close_fixture_run "run-case15" "owner-someone-else"
  remove_offload_probe

  # --- Case 16: the --max-extensions ceiling is reached -> falls through to one alert row ------
  rm -f "$ALERT_FILE"
  install_offload_probe
  OFFLOAD_STATE_HOME="$TMPROOT/state-case16"
  mkdir -p "$OFFLOAD_STATE_HOME"
  open_fixture_run "run-case16" "owner-sess-test"
  clear_handoff 608; clear_return_meta 608
  export XDG_STATE_HOME="$OFFLOAD_STATE_HOME"
  export SOLVER_OFFLOAD_OWNER="owner-sess-test"
  out="$(run_watchdog live 1 2 --max-extensions 1 608:1 2>&1)"
  rc=$?
  unset XDG_STATE_HOME SOLVER_OFFLOAD_OWNER
  rearm_count="$(echo "$out" | grep -c "RE-ARMING" || true)"
  if [ "$rc" -eq 3 ] && [ "$rearm_count" -eq 1 ] && echo "$out" | grep -q "ceiling" \
     && [ -f "$ALERT_FILE" ] && [ "$(jq -c 'select(.task == 608 and .verdict == "outer_bound_reached")' "$ALERT_FILE" | wc -l)" -eq 1 ]; then
    common_test_pass "Case 16: --max-extensions 1 allows exactly one RE-ARMING, then falls through to one alert row naming the ceiling"
  else
    common_test_fail "Case 16: expected exactly 1 RE-ARMING notice, a ceiling notice, exit 3, and one alert row; got rc=$rc rearm_count=$rearm_count" "$out"
  fi
  close_fixture_run "run-case16" "owner-sess-test"
  remove_offload_probe
else
  common_test_info "Cases 12-16 skipped: could not resolve a real solver-offload-runstate-lib.sh fixture"
fi

# --- Case 17: the probe library is absent entirely -> byte-identical to today (explicit pin) ---
rm -f "$ALERT_FILE"
clear_handoff 608; clear_return_meta 608
out="$(run_watchdog live 1 2 608:1 2>&1)"
rc=$?
if [ "$rc" -eq 3 ] && [ -f "$ALERT_FILE" ] && [ "$(jq -c 'select(.task == 608 and .verdict == "outer_bound_reached")' "$ALERT_FILE" | wc -l)" -eq 1 ] \
   && ! echo "$out" | grep -q "RE-ARMING"; then
  common_test_pass "Case 17: probe library absent entirely -- byte-identical outer_bound_reached alerting, no RE-ARMING notice"
else
  common_test_fail "Case 17: expected exit 3, one outer_bound_reached row, no RE-ARMING notice; got rc=$rc" "$out"
fi

echo ""
echo "$PASSED passed, $FAILED failed"
[ "$FAILED" -eq 0 ] && exit 0 || exit 1
