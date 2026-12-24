#!/usr/bin/env bash
# test-orchestrate-check-dispatch-fresh.sh - Fixture suite for
# orchestrate-check-dispatch-fresh.sh's two-axis consumption-time freshness verdict (counter axis
# via the live .orchestrator-loop-guard dispatch_seq_counter, status axis via specs/state.json's
# persisted task status). Covers: stale (own < counter), fresh-equal (the stall/strand relay
# case, asserted explicitly as NOT superseded), each terminal status, hold, own > counter
# (anomaly), missing guard file, unparseable guard file, and an absent task in state.json. Also
# asserts the read-only contract: the guard file is byte-identical before and after a run.
#
# Each fixture task directory is created under a scratch REPO_ROOT (never a real checkout's
# specs/), with REPO_ROOT exported so the script's own REPO_ROOT env override picks it up instead
# of resolving the real repo via git rev-parse.
#
# Fixture numbers below are synthetic, referred to as "case N" -- never "task N" -- per
# rules/no-task-references-in-deliverables.md.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
CORE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
SUT="$CORE_DIR/orchestrate-check-dispatch-fresh.sh"

if [ ! -f "$SUT" ]; then
  echo "ERROR: expected $SUT" >&2
  exit 2
fi
if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required for this suite" >&2
  exit 2
fi

PASSED=0
FAILED=0

common_test_workdir_init

# Fresh scratch REPO_ROOT per case, with its own specs/ tree -- never the real repo.
new_repo_root() {
  local d
  d=$(mktemp -d "$WORKDIR/repo.XXXXXX")
  mkdir -p "$d/specs"
  echo "$d"
}

write_state() {
  # $1=repo_root $2=task_number $3=status (empty string = omit the task entirely)
  local repo_root="$1" num="$2" status="$3"
  if [ -z "$status" ]; then
    echo '{"active_projects":[]}' > "$repo_root/specs/state.json"
  else
    jq -n --argjson n "$num" --arg s "$status" \
      '{active_projects: [{project_number: $n, status: $s}]}' \
      > "$repo_root/specs/state.json"
  fi
}

write_guard_counter() {
  # $1=task_dir $2=counter
  jq -n --argjson c "$2" '{dispatch_seq_counter: $c, last_updated: "2026-01-01T00:00:00Z"}' \
    > "$1/.orchestrator-loop-guard"
}

write_guard_counter_with_pending() {
  # $1=task_dir $2=counter $3=pending_seq $4=pending_forced (true/false)
  jq -n --argjson c "$2" --argjson ps "$3" --argjson pf "$4" \
    '{dispatch_seq_counter: $c, pending_dispatch: {seq: $ps, forced: $pf}, last_updated: "2026-01-01T00:00:00Z"}' \
    > "$1/.orchestrator-loop-guard"
}

run_sut() {
  # $1=repo_root $2=task_dir $3=own_seq $4=task_number
  REPO_ROOT="$1" bash "$SUT" "$2" "$3" "$4"
}

# ── Case 1: stale (own < counter) -> SUPERSEDED ─────────────────────────────────────────────────
repo=$(new_repo_root)
task_dir="$repo/specs/task1"
mkdir -p "$task_dir"
write_guard_counter "$task_dir" 5
write_state "$repo" 1 "implementing"
out=$(run_sut "$repo" "$task_dir" 3 1 2>"$WORKDIR/case1.stderr")
if [ "$?" -eq 0 ] && [[ "$out" == SUPERSEDED:* ]]; then
  common_test_pass "case 1: own < counter yields SUPERSEDED"
else
  common_test_fail "case 1: expected SUPERSEDED:*, got '$out'"
fi

# ── Case 2: fresh-equal (the stall/strand relay case) -> FRESH, explicitly NOT superseded ──────
repo=$(new_repo_root)
task_dir="$repo/specs/task2"
mkdir -p "$task_dir"
write_guard_counter "$task_dir" 7
write_state "$repo" 2 "implementing"
out=$(run_sut "$repo" "$task_dir" 7 2 2>"$WORKDIR/case2.stderr")
if [ "$?" -eq 0 ] && [ "$out" = "FRESH" ]; then
  common_test_pass "case 2: own == counter (same-seq relay retry) yields FRESH, not superseded"
else
  common_test_fail "case 2: expected FRESH, got '$out'"
fi

# ── Case 3-6: each terminal status -> SUPERSEDED, counter otherwise fresh-equal ─────────────────
case_n=3
for term_status in completed abandoned expanded hold; do
  repo=$(new_repo_root)
  task_dir="$repo/specs/task${case_n}"
  mkdir -p "$task_dir"
  write_guard_counter "$task_dir" 4
  write_state "$repo" "$case_n" "$term_status"
  out=$(run_sut "$repo" "$task_dir" 4 "$case_n" 2>"$WORKDIR/case${case_n}.stderr")
  if [ "$?" -eq 0 ] && [[ "$out" == SUPERSEDED:* ]]; then
    common_test_pass "case $case_n: persisted status '$term_status' yields SUPERSEDED"
  else
    common_test_fail "case $case_n: status '$term_status' expected SUPERSEDED:*, got '$out'"
  fi
  case_n=$((case_n + 1))
done

# ── Case 3a: force-admitted hold (own_dispatch_seq matches pending_dispatch.seq, forced=true) ──
# -> FRESH, with a loud NOTE naming the admission.
repo=$(new_repo_root)
task_dir="$repo/specs/task3a"
mkdir -p "$task_dir"
write_guard_counter_with_pending "$task_dir" 9 9 true
write_state "$repo" 103 "hold"
out=$(run_sut "$repo" "$task_dir" 9 103 2>"$WORKDIR/case3a.stderr")
note_seen=$(grep -c "NOTE: orchestrate-check-dispatch-fresh.sh" "$WORKDIR/case3a.stderr" || true)
if [ "$?" -eq 0 ] && [ "$out" = "FRESH" ] && [ "$note_seen" -ge 1 ]; then
  common_test_pass "case 3a: force-admitted hold (matching seq, forced=true) yields FRESH with a NOTE"
else
  common_test_fail "case 3a: expected FRESH with NOTE, got '$out' note_seen=$note_seen"
fi

# ── Case 3b: hold with pending_dispatch present but forced=false -> SUPERSEDED (unforced hold) ──
repo=$(new_repo_root)
task_dir="$repo/specs/task3b"
mkdir -p "$task_dir"
write_guard_counter_with_pending "$task_dir" 9 9 false
write_state "$repo" 104 "hold"
out=$(run_sut "$repo" "$task_dir" 9 104 2>"$WORKDIR/case3b.stderr")
if [ "$?" -eq 0 ] && [[ "$out" == SUPERSEDED:* ]]; then
  common_test_pass "case 3b: unforced hold (pending_dispatch.forced=false) yields SUPERSEDED"
else
  common_test_fail "case 3b: expected SUPERSEDED:*, got '$out'"
fi

# ── Case 3c: hold with a seq-mismatched pending_dispatch -> SUPERSEDED, fail closed ─────────────
repo=$(new_repo_root)
task_dir="$repo/specs/task3c"
mkdir -p "$task_dir"
write_guard_counter_with_pending "$task_dir" 9 9 true
write_state "$repo" 105 "hold"
out=$(run_sut "$repo" "$task_dir" 11 105 2>"$WORKDIR/case3c.stderr")
if [ "$?" -eq 0 ] && [[ "$out" == SUPERSEDED:* ]]; then
  common_test_pass "case 3c: hold with a seq-mismatched pending_dispatch yields SUPERSEDED (fail closed)"
else
  common_test_fail "case 3c: expected SUPERSEDED:*, got '$out'"
fi

# ── Case 3d: hold with no pending_dispatch field at all -> SUPERSEDED, fail closed ──────────────
# (the case-3-6 loop above already covers "hold" with a bare counter guard and no pending_dispatch
# key; this case makes the absent-pending_dispatch condition an explicit, separately-named
# assertion rather than relying on the loop's generic terminal-status framing.)
repo=$(new_repo_root)
task_dir="$repo/specs/task3d"
mkdir -p "$task_dir"
write_guard_counter "$task_dir" 9
write_state "$repo" 106 "hold"
out=$(run_sut "$repo" "$task_dir" 9 106 2>"$WORKDIR/case3d.stderr")
if [ "$?" -eq 0 ] && [[ "$out" == SUPERSEDED:* ]]; then
  common_test_pass "case 3d: hold with no pending_dispatch recorded at all yields SUPERSEDED (fail closed)"
else
  common_test_fail "case 3d: expected SUPERSEDED:*, got '$out'"
fi

# ── Case 3e: completed/abandoned/expanded still SUPERSEDED even with a matching forced
# pending_dispatch -- the hold-only admission narrowing must never widen the genuinely terminal
# arm.
case_n=107
for term_status in completed abandoned expanded; do
  repo=$(new_repo_root)
  task_dir="$repo/specs/task_e${case_n}"
  mkdir -p "$task_dir"
  write_guard_counter_with_pending "$task_dir" 9 9 true
  write_state "$repo" "$case_n" "$term_status"
  out=$(run_sut "$repo" "$task_dir" 9 "$case_n" 2>"$WORKDIR/case_e${case_n}.stderr")
  if [ "$?" -eq 0 ] && [[ "$out" == SUPERSEDED:* ]]; then
    common_test_pass "case 3e ($term_status): a matching forced pending_dispatch does not admit a genuinely terminal status"
  else
    common_test_fail "case 3e ($term_status): expected SUPERSEDED:*, got '$out'"
  fi
  case_n=$((case_n + 1))
done

# ── Case 3f: crash-recovery replay shape -- a pending_dispatch written by a PRIOR invocation at
# the SAME seq (the replay branch reuses the seq verbatim, never minting a new one) still passes.
# Mechanically identical match to case 3a; recorded as its own case because the replay shape is a
# named risk in the plan, not merely a restatement of the ordinary admission path.
repo=$(new_repo_root)
task_dir="$repo/specs/task3f"
mkdir -p "$task_dir"
write_guard_counter_with_pending "$task_dir" 12 12 true
write_state "$repo" 108 "hold"
out=$(run_sut "$repo" "$task_dir" 12 108 2>"$WORKDIR/case3f.stderr")
if [ "$?" -eq 0 ] && [ "$out" = "FRESH" ]; then
  common_test_pass "case 3f: crash-recovery replay (same-seq pending_dispatch from a prior invocation) yields FRESH"
else
  common_test_fail "case 3f: expected FRESH, got '$out'"
fi

# ── Case 7: own > counter (flush/ordering anomaly) -> INDETERMINATE, with a WARN ────────────────
repo=$(new_repo_root)
task_dir="$repo/specs/task7"
mkdir -p "$task_dir"
write_guard_counter "$task_dir" 2
write_state "$repo" 7 "implementing"
out=$(run_sut "$repo" "$task_dir" 9 7 2>"$WORKDIR/case7.stderr")
warn_seen=$(grep -c "WARN: orchestrate-check-dispatch-fresh.sh" "$WORKDIR/case7.stderr" || true)
if [ "$?" -eq 0 ] && [[ "$out" == INDETERMINATE:* ]] && [ "$warn_seen" -ge 1 ]; then
  common_test_pass "case 7: own > counter yields INDETERMINATE with a named WARN"
else
  common_test_fail "case 7: expected INDETERMINATE:* with WARN, got '$out' warn_seen=$warn_seen"
fi

# ── Case 8: missing guard file -> INDETERMINATE (counter defaults to 0, own > 0) ────────────────
repo=$(new_repo_root)
task_dir="$repo/specs/task8"
mkdir -p "$task_dir"
write_state "$repo" 8 "implementing"
out=$(run_sut "$repo" "$task_dir" 1 8 2>"$WORKDIR/case8.stderr")
if [ "$?" -eq 0 ] && [[ "$out" == INDETERMINATE:* ]]; then
  common_test_pass "case 8: missing guard file degrades to INDETERMINATE"
else
  common_test_fail "case 8: expected INDETERMINATE:*, got '$out'"
fi

# ── Case 9: unparseable guard file -> INDETERMINATE ─────────────────────────────────────────────
repo=$(new_repo_root)
task_dir="$repo/specs/task9"
mkdir -p "$task_dir"
echo "not json at all {{{" > "$task_dir/.orchestrator-loop-guard"
write_state "$repo" 9 "implementing"
out=$(run_sut "$repo" "$task_dir" 1 9 2>"$WORKDIR/case9.stderr")
if [ "$?" -eq 0 ] && [[ "$out" == INDETERMINATE:* ]]; then
  common_test_pass "case 9: unparseable guard file degrades to INDETERMINATE"
else
  common_test_fail "case 9: expected INDETERMINATE:*, got '$out'"
fi

# ── Case 10: absent task in state.json -> FRESH (counter axis fresh-equal, status axis default) ─
repo=$(new_repo_root)
task_dir="$repo/specs/task10"
mkdir -p "$task_dir"
write_guard_counter "$task_dir" 6
write_state "$repo" 999 "implementing"
out=$(run_sut "$repo" "$task_dir" 6 10 2>"$WORKDIR/case10.stderr")
if [ "$?" -eq 0 ] && [ "$out" = "FRESH" ]; then
  common_test_pass "case 10: absent task in state.json degrades the status axis to fresh, not superseded"
else
  common_test_fail "case 10: expected FRESH, got '$out'"
fi

# ── Case 11: read-only contract -- the guard file is byte-identical before and after a run ──────
repo=$(new_repo_root)
task_dir="$repo/specs/task11"
mkdir -p "$task_dir"
write_guard_counter "$task_dir" 6
write_state "$repo" 11 "implementing"
before_hash=$(sha256sum "$task_dir/.orchestrator-loop-guard" | cut -d' ' -f1)
run_sut "$repo" "$task_dir" 6 11 >/dev/null 2>/dev/null
after_hash=$(sha256sum "$task_dir/.orchestrator-loop-guard" | cut -d' ' -f1)
if [ "$before_hash" = "$after_hash" ]; then
  common_test_pass "case 11: guard file is byte-identical before and after a run (read-only)"
else
  common_test_fail "case 11: guard file changed across a run -- not read-only"
fi

# ── Invariant: usage error exits 2 on argument-count violations ────────────────────────────────
if bash "$SUT" "$WORKDIR" >/dev/null 2>/dev/null; then
  common_test_fail "invariant: missing args should exit non-zero"
else
  rc=$?
  if [ "$rc" -eq 2 ]; then
    common_test_pass "invariant: usage error (missing args) exits 2"
  else
    common_test_fail "invariant: expected exit 2 for missing args, got $rc"
  fi
fi

if bash "$SUT" "$WORKDIR" 1 2 3 >/dev/null 2>/dev/null; then
  common_test_fail "invariant: four positional args should be rejected"
else
  rc=$?
  if [ "$rc" -eq 2 ]; then
    common_test_pass "invariant: usage error (too many args) exits 2"
  else
    common_test_fail "invariant: expected exit 2 for too many args, got $rc"
  fi
fi

if bash "$SUT" "$WORKDIR" notanumber 1 >/dev/null 2>/dev/null; then
  common_test_fail "invariant: non-numeric own_dispatch_seq should be rejected"
else
  rc=$?
  if [ "$rc" -eq 2 ]; then
    common_test_pass "invariant: usage error (non-numeric own_dispatch_seq) exits 2"
  else
    common_test_fail "invariant: expected exit 2 for non-numeric own_dispatch_seq, got $rc"
  fi
fi

echo ""
echo "==================================================================="
echo "Results: $PASSED passed, $FAILED failed"
echo "==================================================================="

[ "$FAILED" -eq 0 ]
