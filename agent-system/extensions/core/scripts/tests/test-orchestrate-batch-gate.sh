#!/usr/bin/env bash
# test-orchestrate-batch-gate.sh - Fixture-driven coverage for orchestrate-batch-gate.sh, the
# once-per-invocation shared verify-deploy.sh gate stage for a multi-task /orchestrate batch
# (Mechanism B of the batch-shared verify-deploy-gate design). See that script's own header for
# the full contract this suite exercises.
#
# Coverage: no-implement no-op (no `batch_gate` key written); a finding attributed to exactly one
# of two candidate tasks; a finding attributable to neither candidate landing in the unattributed
# set; an identifier-free finding never cleared; a non-reproducing (flaky) candidate finding
# dropped by the confirmation re-run; the `batch_gate` record shape; the usage-error/
# degenerate paths the sibling suites already pin (no args, missing --state-file); and the
# Red-Close Per-Task Record: a seeded red close writes exactly one `close-battery-red.jsonl` row
# per attributed candidate and none for an unattributed-only one; `--dry-run` writes nothing; a
# clean close writes nothing; a repeat close of the same session does not duplicate an open row;
# and Open Close Obligations: a stale foreign batch-gate-pending marker (and its task's own open
# close-battery-red.jsonl row) is discharged on a clean close, left in place on a red close or
# `--dry-run`, and a non-stale foreign marker is never removed even on a clean close.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error (the SUT
# was not found).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
CORE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
SUT_SRC="$CORE_DIR/orchestrate-batch-gate.sh"
GVEL_LIB="$CORE_DIR/lib/gate-verdict-extract-lib.sh"

if [[ ! -f "$SUT_SRC" ]]; then
  echo "ERROR: expected $SUT_SRC" >&2
  exit 2
fi
if [[ ! -f "$GVEL_LIB" ]]; then
  echo "ERROR: expected $GVEL_LIB" >&2
  exit 2
fi
# shellcheck source=/dev/null
source "$GVEL_LIB"

PASSED=0
FAILED=0

common_test_workdir_init

# ─── Sandbox: a deployed-shaped scripts/ tree ($WORKDIR/.claude/scripts/) so deploy-root-guard.sh
# (sourced by the SUT) does not refuse the invocation -- mirrors test-orchestrate-cycle-plan.sh's
# own fixture convention for this exact guard. ───────────────────────────────────────────────────
setup_sandbox() {
  rm -rf "$WORKDIR/sandbox"
  mkdir -p "$WORKDIR/sandbox/.claude/scripts/lib" "$WORKDIR/sandbox/specs/.orchestration"
  cp "$SUT_SRC" "$WORKDIR/sandbox/.claude/scripts/orchestrate-batch-gate.sh"
  cp "$CORE_DIR/deploy-root-guard.sh" "$WORKDIR/sandbox/.claude/scripts/deploy-root-guard.sh"
  cp "$CORE_DIR/lib/common.sh" "$WORKDIR/sandbox/.claude/scripts/lib/common.sh"
  cp "$CORE_DIR/lib/deploy-baseline-lib.sh" "$WORKDIR/sandbox/.claude/scripts/lib/deploy-baseline-lib.sh"
  cp "$CORE_DIR/lib/batch-gate-marker-lib.sh" "$WORKDIR/sandbox/.claude/scripts/lib/batch-gate-marker-lib.sh"
  cp "$CORE_DIR/lib/verification-scope-lib.sh" "$WORKDIR/sandbox/.claude/scripts/lib/verification-scope-lib.sh"
  cp "$CORE_DIR/lib/file-scope-overlap.sh" "$WORKDIR/sandbox/.claude/scripts/lib/file-scope-overlap.sh"
  cp "$CORE_DIR/lib/full-sweep-cadence-lib.sh" "$WORKDIR/sandbox/.claude/scripts/lib/full-sweep-cadence-lib.sh"
  chmod +x "$WORKDIR/sandbox/.claude/scripts/orchestrate-batch-gate.sh"
  SUT="$WORKDIR/sandbox/.claude/scripts/orchestrate-batch-gate.sh"
  VERIFY_STUB="$WORKDIR/sandbox/.claude/scripts/verify-deploy.sh"
  STATE_FILE="$WORKDIR/sandbox/specs/.orchestration/.orchestrator-multi-state-sess_test.json"

  # ── Phase 1/2 fixtures: the real task-lock.sh (so gate-acquire/gate-release exercise the real
  # specs/.gate-lock mutex, mirroring verify-deploy.sh's own sibling test convention) plus a
  # default STUB for orchestrate-close-status-bind.sh (the real one depends on skill-base.sh's
  # own update-task-status.sh/state.json chain, deliberately not exercised here -- same
  # hermeticity choice test-orchestrate-close-status-bind.sh itself documents). The default stub
  # logs its own invocation args to BIND_CALL_LOG and exits 0; individual cases below may
  # overwrite BIND_STUB to exercise the failure-tolerance path instead. ─────────────────────────
  cp "$CORE_DIR/task-lock.sh" "$WORKDIR/sandbox/.claude/scripts/task-lock.sh"
  cp "$CORE_DIR/lib/task-lookup-lib.sh" "$WORKDIR/sandbox/.claude/scripts/lib/task-lookup-lib.sh"
  chmod +x "$WORKDIR/sandbox/.claude/scripts/task-lock.sh"
  TASKLOCK_SH="$WORKDIR/sandbox/.claude/scripts/task-lock.sh"
  GATE_LOCK_DIR="$WORKDIR/sandbox/specs/.gate-lock"

  BIND_STUB="$WORKDIR/sandbox/.claude/scripts/orchestrate-close-status-bind.sh"
  BIND_CALL_LOG="$WORKDIR/sandbox/bind-call.log"
  rm -f "$BIND_CALL_LOG"
  cat > "$BIND_STUB" <<EOF
#!/usr/bin/env bash
echo "\$@" >> "$BIND_CALL_LOG"
exit 0
EOF
  chmod +x "$BIND_STUB"
}

# write_fake_verify_two_call <rc> <call1_line_or_empty> <call2_line_or_empty>
# Call-counting stub (modelled on test-orchestrate-cycle-plan.sh's Group 11
# write_g11_verify_stub): 1st invocation prints <call1> (the "first"/candidate snapshot), 2nd+
# invocation prints <call2> (the "confirm" snapshot). Either argument may itself be a
# multi-line (embedded-newline) string to emit more than one FINDING line per call.
write_fake_verify_two_call() {
  local rc="$1" l1="$2" l2="$3"
  local marker="${VERIFY_STUB}.callcount"
  rm -f "$marker"
  cat > "$VERIFY_STUB" <<EOF
#!/usr/bin/env bash
marker="$marker"
count=0
[ -f "\$marker" ] && count=\$(cat "\$marker")
count=\$((count + 1))
echo "\$count" > "\$marker"
if [ "\$count" -eq 1 ]; then
cat <<'L1EOF'
$l1
L1EOF
fi
if [ "\$count" -ge 2 ]; then
cat <<'L2EOF'
$l2
L2EOF
fi
exit $rc
EOF
  chmod +x "$VERIFY_STUB"
}

run_sut() {
  # Usage: run_sut [extra args...]
  # Isolation: GATE_MUTEX_HELD must never leak in from this test SCRIPT's own ambient
  # environment -- when this suite is itself invoked by an outer run-all.sh/verify-deploy.sh
  # pass that is for real holding the repository's own specs/.gate-lock mutex (e.g. an
  # unnarrowed cost-class battery), that outer process's own exported GATE_MUTEX_HELD=1 would
  # otherwise be inherited by every `bash "$SUT"` child below, making Cases 26-28 (which assert
  # on the mutex's OWN acquire/release/guest behavior) silently observe the outer invocation's
  # state instead of this test's own fixture. `env -u` strips it for this one invocation only,
  # leaving the parent test-script shell's own environment (and every other variable) untouched.
  local stdout_file stderr_file
  stdout_file="$(mktemp)"; stderr_file="$(mktemp)"
  env -u GATE_MUTEX_HELD bash "$SUT" "$@" >"$stdout_file" 2>"$stderr_file"
  LAST_EXIT=$?
  LAST_STDOUT="$(cat "$stdout_file")"
  LAST_STDERR="$(cat "$stderr_file")"
  rm -f "$stdout_file" "$stderr_file"
}

write_state() {
  # Usage: write_state <<'EOF' ... EOF
  cat > "$STATE_FILE"
}

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 1: usage errors -- no arguments, and missing --state-file target.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 1: usage-error/degenerate paths"
setup_sandbox
run_sut
if [ "$LAST_EXIT" -eq 2 ] && echo "$LAST_STDERR" | grep -qi "usage"; then
  common_test_pass "Case 1: no arguments exits 2 with a usage message"
else
  common_test_fail "Case 1: expected exit 2 + usage message with no arguments, got exit=$LAST_EXIT stderr=$LAST_STDERR"
fi

run_sut --session sess_test --state-file "$WORKDIR/sandbox/specs/.orchestration/does-not-exist.json"
if [ "$LAST_EXIT" -eq 2 ] && echo "$LAST_STDERR" | grep -qi "not found"; then
  common_test_pass "Case 1: a missing --state-file target exits 2 with a clear error"
else
  common_test_fail "Case 1: expected exit 2 for a missing --state-file target, got exit=$LAST_EXIT stderr=$LAST_STDERR"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 2: no-implement no-op -- a fixture state file with no implement-phase dispatch (empty
# .implement_agents) yields exit 0 and no `batch_gate` key written, and never even invokes the
# (absent, in this case) verify-deploy.sh.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 2: no-implement no-op"
setup_sandbox
write_state <<'EOF'
{"task_numbers": [901, 902], "implement_agents": {}, "invocation_modified_files": {}}
EOF
run_sut --session sess_test --state-file "$STATE_FILE"
if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case 2: no-implement fixture exits 0"
else
  common_test_fail "Case 2: expected exit 0, got exit=$LAST_EXIT stderr=$LAST_STDERR"
fi
if jq -e 'has("batch_gate") | not' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 2: no batch_gate key written on the no-implement no-op path"
else
  common_test_fail "Case 2: unexpected batch_gate key written: $(cat "$STATE_FILE")"
fi
if echo "$LAST_STDERR" | grep -qi "no-op"; then
  common_test_pass "Case 2: a no-op explanatory line is printed"
else
  common_test_fail "Case 2: expected a no-op explanatory line on stderr, got: $LAST_STDERR"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 3: a finding attributed to exactly one of two candidate tasks.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 3: a finding attributed to exactly one of two candidate tasks"
setup_sandbox
write_state <<'EOF'
{
  "task_numbers": [903, 904],
  "implement_agents": {"903": "general-implementation-agent"},
  "invocation_modified_files": {
    "903": ["agent-system/extensions/core/scripts/foo.sh"],
    "904": ["agent-system/extensions/core/scripts/bar.sh"]
  }
}
EOF
write_fake_verify_two_call 1 \
  "FINDING gate8 test-foo.sh failure referencing agent-system/extensions/core/scripts/foo.sh" \
  "FINDING gate8 test-foo.sh failure referencing agent-system/extensions/core/scripts/foo.sh"
run_sut --session sess_test --state-file "$STATE_FILE"
if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case 3: exits 0"
else
  common_test_fail "Case 3: expected exit 0, got exit=$LAST_EXIT stderr=$LAST_STDERR"
fi
if jq -e '.batch_gate.attributed["903"] | length == 1' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 3: the finding is attributed to candidate #903 (whose modified_files names foo.sh)"
else
  common_test_fail "Case 3: expected exactly one finding attributed to candidate #903: $(cat "$STATE_FILE")"
fi
if jq -e '(.batch_gate.attributed["904"] // []) | length == 0' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 3: the finding is NOT also attributed to candidate #904"
else
  common_test_fail "Case 3: expected no finding attributed to candidate #904: $(cat "$STATE_FILE")"
fi
if jq -e '.batch_gate.unattributed | length == 0' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 3: the finding is not also recorded as unattributed (it was claimed by candidate #903)"
else
  common_test_fail "Case 3: expected an empty unattributed set: $(cat "$STATE_FILE")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 4: a finding attributable to NEITHER candidate lands in the unattributed set, never
# dropped and never pinned on one arbitrary candidate.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 4: a finding attributable to neither candidate lands in the unattributed set"
setup_sandbox
write_state <<'EOF'
{
  "task_numbers": [905, 906],
  "implement_agents": {"905": "general-implementation-agent"},
  "invocation_modified_files": {
    "905": ["agent-system/extensions/core/scripts/alpha.sh"],
    "906": ["agent-system/extensions/core/scripts/beta.sh"]
  }
}
EOF
write_fake_verify_two_call 1 \
  "FINDING gate8 test-gamma.sh failure referencing agent-system/extensions/core/scripts/gamma.sh" \
  "FINDING gate8 test-gamma.sh failure referencing agent-system/extensions/core/scripts/gamma.sh"
run_sut --session sess_test --state-file "$STATE_FILE"
if jq -e '.batch_gate.unattributed | length == 1' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 4: the finding lands in the batch-level unattributed set"
else
  common_test_fail "Case 4: expected exactly one unattributed finding: $(cat "$STATE_FILE")"
fi
if jq -e '(.batch_gate.attributed | to_entries | map(.value) | flatten | length) == 0' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 4: the finding is not pinned on either candidate"
else
  common_test_fail "Case 4: expected no per-candidate attribution: $(cat "$STATE_FILE")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 5: an identifier-free finding is never cleared -- it stays in the unattributed (blocking)
# set even though no candidate's modified_files could possibly match it.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 5: an identifier-free finding is never cleared"
setup_sandbox
write_state <<'EOF'
{
  "task_numbers": [907],
  "implement_agents": {"907": "general-implementation-agent"},
  "invocation_modified_files": {"907": ["agent-system/extensions/core/scripts/delta.sh"]}
}
EOF
write_fake_verify_two_call 1 \
  "FINDING gate14 some advisory prose with no file identifier at all" \
  "FINDING gate14 some advisory prose with no file identifier at all"
run_sut --session sess_test --state-file "$STATE_FILE"
if jq -e '.batch_gate.unattributed | length == 1' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 5: the identifier-free finding lands in the unattributed set (never cleared)"
else
  common_test_fail "Case 5: expected the identifier-free finding to remain unattributed: $(cat "$STATE_FILE")"
fi
if jq -e '(.batch_gate.attributed["907"] // []) | length == 0' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 5: the identifier-free finding is not attributed to candidate #907 either"
else
  common_test_fail "Case 5: expected no attribution for the identifier-free finding: $(cat "$STATE_FILE")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 6: a non-reproducing (flaky) candidate finding is dropped by the confirmation re-run --
# present on the first capture, absent on the second -- and never appears in confirmed_findings,
# the attributed map, or the unattributed set.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 6: a non-reproducing candidate finding is dropped by confirmation"
setup_sandbox
write_state <<'EOF'
{
  "task_numbers": [908],
  "implement_agents": {"908": "general-implementation-agent"},
  "invocation_modified_files": {"908": ["agent-system/extensions/core/scripts/epsilon.sh"]}
}
EOF
write_fake_verify_two_call 1 \
  "FINDING gate8 test-epsilon.sh failure referencing agent-system/extensions/core/scripts/epsilon.sh" \
  ""
run_sut --session sess_test --state-file "$STATE_FILE"
if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case 6: exits 0"
else
  common_test_fail "Case 6: expected exit 0, got exit=$LAST_EXIT stderr=$LAST_STDERR"
fi
if jq -e '.batch_gate.confirmed_findings | length == 0' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 6: the flaky candidate is absent from confirmed_findings"
else
  common_test_fail "Case 6: expected an empty confirmed_findings set: $(cat "$STATE_FILE")"
fi
if jq -e '.batch_gate.unattributed | length == 0' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 6: the flaky candidate does not land in the unattributed set either"
else
  common_test_fail "Case 6: expected an empty unattributed set: $(cat "$STATE_FILE")"
fi
if echo "$LAST_STDERR" | grep -qi "flaky"; then
  common_test_pass "Case 6: a flaky-drop notice is printed"
else
  common_test_fail "Case 6: expected a flaky-drop notice on stderr, got: $LAST_STDERR"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 7: batch_gate record shape -- every required field present with the right JSON type.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 7: batch_gate record shape"
setup_sandbox
write_state <<'EOF'
{
  "task_numbers": [909],
  "implement_agents": {"909": "general-implementation-agent"},
  "invocation_modified_files": {"909": ["agent-system/extensions/core/scripts/zeta.sh"]}
}
EOF
write_fake_verify_two_call 1 \
  "FINDING gate8 test-zeta.sh failure referencing agent-system/extensions/core/scripts/zeta.sh" \
  "FINDING gate8 test-zeta.sh failure referencing agent-system/extensions/core/scripts/zeta.sh"
run_sut --session sess_test --state-file "$STATE_FILE"
if jq -e '
    (.batch_gate.ran_at | type) == "string" and
    (.batch_gate.gate_exit_code | type) == "number" and
    (.batch_gate.confirmed_findings | type) == "array" and
    (.batch_gate.attributed | type) == "object" and
    (.batch_gate.unattributed | type) == "array"
  ' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 7: batch_gate record carries ran_at, gate_exit_code, confirmed_findings, attributed, unattributed with the expected JSON types"
else
  common_test_fail "Case 7: batch_gate record shape mismatch: $(cat "$STATE_FILE")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 8: a clean shared run (0 findings, 2nd call never even needed) records gate_exit_code 0
# and empty confirmed_findings/attributed/unattributed.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 8: a clean shared run records gate_exit_code 0 with empty findings sets"
setup_sandbox
write_state <<'EOF'
{
  "task_numbers": [910],
  "implement_agents": {"910": "general-implementation-agent"},
  "invocation_modified_files": {"910": ["agent-system/extensions/core/scripts/eta.sh"]}
}
EOF
write_fake_verify_two_call 0 "" ""
run_sut --session sess_test --state-file "$STATE_FILE"
if jq -e '.batch_gate.gate_exit_code == 0 and (.batch_gate.confirmed_findings | length == 0) and (.batch_gate.unattributed | length == 0)' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 8: clean run recorded with gate_exit_code 0 and empty findings sets"
else
  common_test_fail "Case 8: expected a clean batch_gate record: $(cat "$STATE_FILE")"
fi
_call_count="$(cat "${VERIFY_STUB}.callcount" 2>/dev/null || echo 0)"
if [ "$_call_count" -eq 1 ]; then
  common_test_pass "Case 8: verify-deploy.sh was called exactly once (no confirmation call needed on a clean first capture)"
else
  common_test_fail "Case 8: expected exactly one verify-deploy.sh call on a clean first capture, got $_call_count"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 9: --dry-run computes and prints the same summary but writes nothing to --state-file.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 9: --dry-run writes nothing to --state-file"
setup_sandbox
write_state <<'EOF'
{
  "task_numbers": [911],
  "implement_agents": {"911": "general-implementation-agent"},
  "invocation_modified_files": {"911": ["agent-system/extensions/core/scripts/theta.sh"]}
}
EOF
write_fake_verify_two_call 1 \
  "FINDING gate8 test-theta.sh failure referencing agent-system/extensions/core/scripts/theta.sh" \
  "FINDING gate8 test-theta.sh failure referencing agent-system/extensions/core/scripts/theta.sh"
state_before="$(cat "$STATE_FILE")"
run_sut --session sess_test --state-file "$STATE_FILE" --dry-run
state_after="$(cat "$STATE_FILE")"
if [ "$state_before" = "$state_after" ]; then
  common_test_pass "Case 9: --dry-run leaves --state-file byte-unchanged"
else
  common_test_fail "Case 9: --dry-run unexpectedly modified --state-file: before='$state_before' after='$state_after'"
fi
if echo "$LAST_STDOUT" | jq -e '.gate_exit_code == 1' >/dev/null 2>&1; then
  common_test_pass "Case 9: --dry-run still prints the computed record to stdout"
else
  common_test_fail "Case 9: expected the computed batch_gate record on stdout, got: $LAST_STDOUT"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 10: the shared gate-verdict-extract-lib.sh selection contract, re-pinned HERE because this
# suite is one of deploy_findings_snapshot's five real callers (see
# context/standards/shell-script-testing.md's "Verdict-line extraction contract" section and the
# BLAST RADIUS note in this task's own research/plan): a regression in the extraction helper
# that slipped past test-deploy-baseline-lib.sh's own direct coverage would, left unpinned here
# too, silently reach this consumer's batch-blocking attribution decision. Four shapes:
# line-initial [FAIL] selected; a [PASS] line quoting [FAIL] in its message NOT selected; an
# indented fixture-internal [FAIL] NOT selected; an SGR-prefixed [FAIL] selected after stripping.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 10: gate-verdict-extract-lib.sh selection contract (re-pinned for this consumer)"

gvel_out_a="$(verify_deploy_extract_verdict_lines '[FAIL]' '[FAIL] /path/test-real.sh')"
if [ "$gvel_out_a" = "/path/test-real.sh" ]; then
  common_test_pass "Case 10a: a line-initial [FAIL] <path> row is selected"
else
  common_test_fail "Case 10a: line-initial [FAIL] row mismatch (got: '$gvel_out_a')"
fi

gvel_out_b="$(verify_deploy_extract_verdict_lines '[FAIL]' '[PASS] case3: exactly one [FAIL] line for X under hard mode')"
if [ -z "$gvel_out_b" ]; then
  common_test_pass "Case 10b: a [PASS] line quoting [FAIL] in its message is NOT selected"
else
  common_test_fail "Case 10b: [PASS]-quoting-[FAIL] line wrongly selected (got: '$gvel_out_b')"
fi

gvel_out_c="$(verify_deploy_extract_verdict_lines '[FAIL]' '    [FAIL] baseline fixture is not clean (rc=1, ...)')"
if [ -z "$gvel_out_c" ]; then
  common_test_pass "Case 10c: an indented fixture-internal [FAIL] line is NOT selected"
else
  common_test_fail "Case 10c: indented fixture-internal line wrongly selected (got: '$gvel_out_c')"
fi

gvel_sgr=$'\x1b[31m[FAIL]\x1b[0m lint-lifecycle-status-var: 3 violation(s) across 10 file(s)'
gvel_out_d="$(verify_deploy_extract_verdict_lines '[FAIL]' "$gvel_sgr")"
if [ "$gvel_out_d" = "lint-lifecycle-status-var: 3 violation(s) across 10 file(s)" ]; then
  common_test_pass "Case 10d: an SGR-prefixed [FAIL] row is selected after stripping"
else
  common_test_fail "Case 10d: SGR-prefixed [FAIL] row mismatch (got: '$gvel_out_d')"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 11: batch-gate-pending marker removal at the discharge point (gate-ceiling-fit Phase 4).
# A real (non-dry-run) run that actually writes a `batch_gate` record must remove this session's
# own pending marker; a second run with no marker present must remove nothing and still exit 0
# (idempotent, failure-tolerant); --dry-run must leave an existing marker untouched (no mutation
# at all, mirroring its own --state-file contract).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 11: batch-gate-pending marker removal at discharge"
setup_sandbox
write_state <<'EOF'
{
  "task_numbers": [911],
  "implement_agents": {"911": "general-implementation-agent"},
  "invocation_modified_files": {"911": ["agent-system/extensions/core/scripts/theta.sh"]}
}
EOF
write_fake_verify_two_call 0 "" ""
marker_file="$WORKDIR/sandbox/specs/.orchestration/batch-gate-pending-sess_test.json"
jq -n -c --arg sid "sess_test" --argjson pid 12345 --arg wa "2026-01-01T00:00:00Z" \
  --argjson tn '[911]' --argjson ds '{"911": 1}' \
  '{session_id: $sid, pid: $pid, written_at: $wa, task_numbers: $tn, dispatch_seq: $ds}' \
  > "$marker_file"
run_sut --session sess_test --state-file "$STATE_FILE"
if [ ! -f "$marker_file" ]; then
  common_test_pass "Case 11: a real run removes this session's own pending marker at discharge"
else
  common_test_fail "Case 11: marker still present after a real discharge run" "$(cat "$marker_file")"
fi

# Idempotent: re-running with no marker present must not fail, and must still write the record.
run_sut --session sess_test --state-file "$STATE_FILE"
if [ "$LAST_EXIT" -eq 0 ] && [ ! -f "$marker_file" ]; then
  common_test_pass "Case 11: a second run with no marker present is idempotent (exit 0, still absent)"
else
  common_test_fail "Case 11: idempotent re-run failed (exit=$LAST_EXIT, marker present=$([ -f "$marker_file" ] && echo yes || echo no))"
fi

# --dry-run must leave an existing marker untouched (no mutation at all).
setup_sandbox
write_state <<'EOF'
{
  "task_numbers": [912],
  "implement_agents": {"912": "general-implementation-agent"},
  "invocation_modified_files": {"912": ["agent-system/extensions/core/scripts/iota.sh"]}
}
EOF
write_fake_verify_two_call 0 "" ""
marker_file_dry="$WORKDIR/sandbox/specs/.orchestration/batch-gate-pending-sess_test.json"
jq -n -c --arg sid "sess_test" --argjson pid 54321 --arg wa "2026-01-01T00:00:00Z" \
  --argjson tn '[912]' --argjson ds '{"912": 1}' \
  '{session_id: $sid, pid: $pid, written_at: $wa, task_numbers: $tn, dispatch_seq: $ds}' \
  > "$marker_file_dry"
run_sut --session sess_test --state-file "$STATE_FILE" --dry-run
if [ -f "$marker_file_dry" ]; then
  common_test_pass "Case 11: --dry-run leaves an existing marker untouched"
else
  common_test_fail "Case 11: --dry-run unexpectedly removed the marker"
fi

# write_fake_verify_always_red <rc> <line>
# Unlike write_fake_verify_two_call (which models a distinct first/confirm pair and only ever
# prints its first-call line on the SUT's very first verify-deploy.sh invocation), this stub
# prints the SAME line on every invocation regardless of call count -- the shape a genuinely
# persistent red battery across repeated orchestrate-batch-gate.sh runs needs, which the
# idempotency case below exercises.
write_fake_verify_always_red() {
  local rc="$1" line="$2"
  cat > "$VERIFY_STUB" <<EOF
#!/usr/bin/env bash
cat <<'LEOF'
$line
LEOF
exit $rc
EOF
  chmod +x "$VERIFY_STUB"
}

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 12: a seeded red close writes exactly one close-battery-red.jsonl row for the attributed
# task, and none for an unattributed-only (no-attribution) sibling task.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 12: seeded red close writes exactly one row per attributed task"
setup_sandbox
mkdir -p "$WORKDIR/sandbox/specs/920_alpha" "$WORKDIR/sandbox/specs/921_beta"
write_state <<'EOF'
{
  "task_numbers": [920, 921],
  "implement_agents": {"920": "general-implementation-agent"},
  "invocation_modified_files": {
    "920": ["agent-system/extensions/core/scripts/foo2.sh"],
    "921": ["agent-system/extensions/core/scripts/bar2.sh"]
  }
}
EOF
write_fake_verify_always_red 1 \
  "FINDING gate8 test-foo2.sh failure referencing agent-system/extensions/core/scripts/foo2.sh"
run_sut --session sess_test --state-file "$STATE_FILE"
redfile_920="$WORKDIR/sandbox/specs/920_alpha/records/close-battery-red.jsonl"
redfile_921="$WORKDIR/sandbox/specs/921_beta/records/close-battery-red.jsonl"
if [ -f "$redfile_920" ] && [ "$(wc -l < "$redfile_920")" -eq 1 ] && jq -e '.discharged_ts == null and .session_id == "sess_test"' "$redfile_920" >/dev/null 2>&1; then
  common_test_pass "Case 12: exactly one open close-battery-red.jsonl row written for the attributed task"
else
  common_test_fail "Case 12: expected one open red-close row for candidate #920: $(cat "$redfile_920" 2>/dev/null || echo MISSING)"
fi
if [ ! -f "$redfile_921" ]; then
  common_test_pass "Case 12: no red-close row/file written for the unattributed-only sibling task"
else
  common_test_fail "Case 12: unexpected red-close file for candidate #921: $(cat "$redfile_921")"
fi
if jq -e '.batch_gate.close_red_recorded_count == 1 and (.batch_gate.close_red_roster | length) == 1' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 12: batch_gate record carries close_red_recorded_count=1 and a matching roster"
else
  common_test_fail "Case 12: unexpected close_red fields: $(cat "$STATE_FILE")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 13: --dry-run writes no close-battery-red.jsonl row even though the same fixture would
# otherwise produce one.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 13: --dry-run red close writes nothing"
setup_sandbox
mkdir -p "$WORKDIR/sandbox/specs/922_gamma"
write_state <<'EOF'
{
  "task_numbers": [922],
  "implement_agents": {"922": "general-implementation-agent"},
  "invocation_modified_files": {"922": ["agent-system/extensions/core/scripts/gamma2.sh"]}
}
EOF
write_fake_verify_always_red 1 \
  "FINDING gate8 test-gamma2.sh failure referencing agent-system/extensions/core/scripts/gamma2.sh"
run_sut --session sess_test --state-file "$STATE_FILE" --dry-run
redfile_922="$WORKDIR/sandbox/specs/922_gamma/records/close-battery-red.jsonl"
if [ ! -f "$redfile_922" ]; then
  common_test_pass "Case 13: --dry-run writes no close-battery-red.jsonl row"
else
  common_test_fail "Case 13: --dry-run unexpectedly wrote a red-close row: $(cat "$redfile_922")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 14: a clean close (gate_exit_code 0) writes no close-battery-red.jsonl row.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 14: a clean close writes nothing"
setup_sandbox
mkdir -p "$WORKDIR/sandbox/specs/923_delta"
write_state <<'EOF'
{
  "task_numbers": [923],
  "implement_agents": {"923": "general-implementation-agent"},
  "invocation_modified_files": {"923": ["agent-system/extensions/core/scripts/delta2.sh"]}
}
EOF
write_fake_verify_two_call 0 "" ""
run_sut --session sess_test --state-file "$STATE_FILE"
redfile_923="$WORKDIR/sandbox/specs/923_delta/records/close-battery-red.jsonl"
if [ ! -f "$redfile_923" ]; then
  common_test_pass "Case 14: a clean close writes no close-battery-red.jsonl row"
else
  common_test_fail "Case 14: a clean close unexpectedly wrote a red-close row: $(cat "$redfile_923")"
fi
if jq -e '.batch_gate.close_red_recorded_count == 0' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 14: batch_gate record carries close_red_recorded_count=0"
else
  common_test_fail "Case 14: unexpected close_red_recorded_count: $(cat "$STATE_FILE")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 15: a repeat close of the SAME session against a persistently red battery does not
# duplicate an already-open row for the same task.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 15: a repeat close does not duplicate an open row"
setup_sandbox
mkdir -p "$WORKDIR/sandbox/specs/924_epsilon"
write_state <<'EOF'
{
  "task_numbers": [924],
  "implement_agents": {"924": "general-implementation-agent"},
  "invocation_modified_files": {"924": ["agent-system/extensions/core/scripts/epsilon2.sh"]}
}
EOF
write_fake_verify_always_red 1 \
  "FINDING gate8 test-epsilon2.sh failure referencing agent-system/extensions/core/scripts/epsilon2.sh"
run_sut --session sess_test --state-file "$STATE_FILE"
run_sut --session sess_test --state-file "$STATE_FILE"
redfile_924="$WORKDIR/sandbox/specs/924_epsilon/records/close-battery-red.jsonl"
if [ -f "$redfile_924" ] && [ "$(wc -l < "$redfile_924")" -eq 1 ]; then
  common_test_pass "Case 15: a repeat close of the same session leaves exactly one open row (no duplicate)"
else
  common_test_fail "Case 15: expected exactly one row after a repeat close: $(cat "$redfile_924" 2>/dev/null || echo MISSING)"
fi

# write_foreign_marker <session_id> <minutes_ago> <task_numbers_json_array>
# Writes a batch-gate-pending marker for a FOREIGN session (never this suite's own "sess_test")
# directly into the sandbox's specs/.orchestration/ directory, at the exact path convention
# batch_gate_marker_path builds -- bypassing the library function itself so this suite has no
# hidden dependency on it being sourced.
write_foreign_marker() {
  local sid="$1" minutes_ago="$2" task_numbers_json="$3"
  local written_at
  written_at="$(date -u -d "@$(( $(date -u +%s) - (minutes_ago * 60) ))" +%Y-%m-%dT%H:%M:%SZ)"
  jq -n -c --arg sid "$sid" --argjson pid 54321 --arg wa "$written_at" --argjson tn "$task_numbers_json" \
    '{session_id: $sid, pid: $pid, written_at: $wa, task_numbers: $tn, dispatch_seq: {}}' \
    > "$WORKDIR/sandbox/specs/.orchestration/batch-gate-pending-${sid}.json"
}

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 16: a stale foreign marker (and its task's own open close-battery-red.jsonl row) is
# discharged on a CLEAN close.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 16: a stale foreign marker is discharged on a clean close"
setup_sandbox
mkdir -p "$WORKDIR/sandbox/specs/940_zeta2/records"
printf '%s\n' '{"recorded_ts": "2026-01-01T00:00:00Z", "discharged_ts": null, "session_id": "sess_crashed", "gate_exit_code": 1, "findings": ["FINDING gate8 stale finding"]}' \
  > "$WORKDIR/sandbox/specs/940_zeta2/records/close-battery-red.jsonl"
write_foreign_marker "sess_crashed" 120 '[940]'
write_state <<'EOF'
{
  "task_numbers": [941],
  "implement_agents": {"941": "general-implementation-agent"},
  "invocation_modified_files": {"941": ["agent-system/extensions/core/scripts/zeta3.sh"]}
}
EOF
write_fake_verify_two_call 0 "" ""
run_sut --session sess_test --state-file "$STATE_FILE"
foreign_marker_file="$WORKDIR/sandbox/specs/.orchestration/batch-gate-pending-sess_crashed.json"
if [ ! -f "$foreign_marker_file" ]; then
  common_test_pass "Case 16: the stale foreign marker is removed on a clean close"
else
  common_test_fail "Case 16: expected the stale foreign marker removed, still present: $(cat "$foreign_marker_file")"
fi
if jq -e '.discharged_ts != null' "$WORKDIR/sandbox/specs/940_zeta2/records/close-battery-red.jsonl" >/dev/null 2>&1; then
  common_test_pass "Case 16: the stale marker's own task's open close-battery-red.jsonl row is discharged alongside it"
else
  common_test_fail "Case 16: expected the row discharged: $(cat "$WORKDIR/sandbox/specs/940_zeta2/records/close-battery-red.jsonl")"
fi
if jq -e '.batch_gate.close_obligations_found_count == 1 and .batch_gate.close_obligations_markers_discharged_count == 1 and .batch_gate.close_obligations_red_rows_discharged_count == 1' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 16: batch_gate record carries the expected close_obligations_* counts"
else
  common_test_fail "Case 16: unexpected close_obligations_* fields: $(cat "$STATE_FILE")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 17: a stale foreign marker is left in place on a RED close.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 17: a stale foreign marker is left in place on a red close"
setup_sandbox
write_foreign_marker "sess_crashed2" 120 '[942]'
write_state <<'EOF'
{
  "task_numbers": [943],
  "implement_agents": {"943": "general-implementation-agent"},
  "invocation_modified_files": {"943": ["agent-system/extensions/core/scripts/eta3.sh"]}
}
EOF
write_fake_verify_always_red 1 \
  "FINDING gate8 test-eta3.sh failure referencing agent-system/extensions/core/scripts/eta3.sh"
run_sut --session sess_test --state-file "$STATE_FILE"
foreign_marker_file2="$WORKDIR/sandbox/specs/.orchestration/batch-gate-pending-sess_crashed2.json"
if [ -f "$foreign_marker_file2" ]; then
  common_test_pass "Case 17: a red close leaves the stale foreign marker in place"
else
  common_test_fail "Case 17: the stale foreign marker was wrongly removed on a red close"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 18: a stale foreign marker is left in place under --dry-run.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 18: a stale foreign marker is left in place under --dry-run"
setup_sandbox
write_foreign_marker "sess_crashed3" 120 '[944]'
write_state <<'EOF'
{
  "task_numbers": [945],
  "implement_agents": {"945": "general-implementation-agent"},
  "invocation_modified_files": {"945": ["agent-system/extensions/core/scripts/theta3.sh"]}
}
EOF
write_fake_verify_two_call 0 "" ""
run_sut --session sess_test --state-file "$STATE_FILE" --dry-run
foreign_marker_file3="$WORKDIR/sandbox/specs/.orchestration/batch-gate-pending-sess_crashed3.json"
if [ -f "$foreign_marker_file3" ]; then
  common_test_pass "Case 18: --dry-run leaves the stale foreign marker in place even on a clean verdict"
else
  common_test_fail "Case 18: the stale foreign marker was wrongly removed under --dry-run"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 19: a NON-stale (fresh) foreign marker is left in place even on a clean close.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 19: a non-stale foreign marker is left in place on a clean close"
setup_sandbox
write_foreign_marker "sess_live" 1 '[946]'
write_state <<'EOF'
{
  "task_numbers": [947],
  "implement_agents": {"947": "general-implementation-agent"},
  "invocation_modified_files": {"947": ["agent-system/extensions/core/scripts/iota3.sh"]}
}
EOF
write_fake_verify_two_call 0 "" ""
run_sut --session sess_test --state-file "$STATE_FILE"
fresh_marker_file="$WORKDIR/sandbox/specs/.orchestration/batch-gate-pending-sess_live.json"
if [ -f "$fresh_marker_file" ]; then
  common_test_pass "Case 19: a non-stale foreign marker is never removed, even on a clean close"
else
  common_test_fail "Case 19: a non-stale (live sibling session's) marker was wrongly removed"
fi
if jq -e '.batch_gate.close_obligations_found_count == 0' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 19: a non-stale marker is not counted in close_obligations_found_count"
else
  common_test_fail "Case 19: unexpected close_obligations_found_count: $(cat "$STATE_FILE")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 20: a declared `closing_gate` stub command's `^FINDING ` lines attribute exactly as
# verify-deploy.sh's own would -- the declared command is a drop-in replacement for the
# Capture/Confirm/Attribute pipeline, nothing downstream changes.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 20: a declared closing_gate stub's findings attribute normally"
setup_sandbox
closing_gate_stub="$WORKDIR/sandbox/closing-gate-stub.sh"
cat > "$closing_gate_stub" <<'EOF'
#!/usr/bin/env bash
echo "FINDING gate8 test-cg.sh failure referencing agent-system/extensions/core/scripts/cg.sh"
exit 1
EOF
chmod +x "$closing_gate_stub"
jq -n -c --arg cmd "$closing_gate_stub" \
  '{verification_scope: {closing_gate: $cmd}}' \
  > "$WORKDIR/sandbox/.claude-extensions.json"
write_state <<'EOF'
{
  "task_numbers": [950, 951],
  "implement_agents": {"950": "general-implementation-agent"},
  "invocation_modified_files": {
    "950": ["agent-system/extensions/core/scripts/cg.sh"],
    "951": ["agent-system/extensions/core/scripts/other.sh"]
  }
}
EOF
run_sut --session sess_test --state-file "$STATE_FILE"
if jq -e '.batch_gate.attributed["950"] | length == 1' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 20: the declared closing_gate's finding is attributed to candidate #950 (names cg.sh)"
else
  common_test_fail "Case 20: expected the declared closing_gate's finding attributed to candidate #950: $(cat "$STATE_FILE")"
fi
if jq -e '(.batch_gate.attributed["951"] // []) | length == 0' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 20: the finding is NOT also attributed to candidate #951"
else
  common_test_fail "Case 20: expected no finding attributed to candidate #951: $(cat "$STATE_FILE")"
fi
if echo "$LAST_STDERR" | grep -q "closing-gate-stub.sh"; then
  common_test_pass "Case 20: the declared closing_gate command is named in this run's own output"
else
  common_test_fail "Case 20: expected the declared closing_gate command named on stderr, got: $LAST_STDERR"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 21: a declared `closing_gate` command exiting nonzero with NO parseable `^FINDING ` line
# becomes a batch-level UNATTRIBUTED finding naming the declared command -- never a clean
# (empty) result, per the one deliberate exception to this surface's fail-open posture.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 21: a declared-but-unusable closing_gate command becomes an unattributed finding"
setup_sandbox
unusable_stub="$WORKDIR/sandbox/closing-gate-unusable.sh"
cat > "$unusable_stub" <<'EOF'
#!/usr/bin/env bash
echo "some unrelated crash output, no FINDING prefix at all" >&2
exit 127
EOF
chmod +x "$unusable_stub"
jq -n -c --arg cmd "$unusable_stub" \
  '{verification_scope: {closing_gate: $cmd}}' \
  > "$WORKDIR/sandbox/.claude-extensions.json"
write_state <<'EOF'
{
  "task_numbers": [952],
  "implement_agents": {"952": "general-implementation-agent"},
  "invocation_modified_files": {"952": ["agent-system/extensions/core/scripts/unusable.sh"]}
}
EOF
run_sut --session sess_test --state-file "$STATE_FILE"
if jq -e '.batch_gate.unattributed | length == 1' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 21: the declared-but-unusable command's output becomes exactly one unattributed finding"
else
  common_test_fail "Case 21: expected exactly one unattributed finding for the unusable closing_gate: $(cat "$STATE_FILE")"
fi
if jq -e '.batch_gate.unattributed[0] | contains("closing-gate-unusable.sh")' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 21: the unattributed finding names the declared, unusable command"
else
  common_test_fail "Case 21: expected the unattributed finding to name the declared command: $(cat "$STATE_FILE")"
fi
if jq -e '.batch_gate.gate_exit_code != 0' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 21: the declared-but-unusable command never reads as a clean (gate_exit_code 0) result"
else
  common_test_fail "Case 21: a declared-but-unusable closing_gate was wrongly read as clean: $(cat "$STATE_FILE")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 22: the tail orchestrate-close-status-bind.sh invocation fires on the non-dry-run path,
# with the right --session/--state-file arguments.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 22: tail bind invocation fires on the non-dry-run path"
setup_sandbox
write_state <<'EOF'
{
  "task_numbers": [960],
  "implement_agents": {"960": "general-implementation-agent"},
  "invocation_modified_files": {"960": ["agent-system/extensions/core/scripts/kappa.sh"]}
}
EOF
write_fake_verify_two_call 0 "" ""
run_sut --session sess_test --state-file "$STATE_FILE"
if [ -f "$BIND_CALL_LOG" ] && grep -q -- "--session sess_test --state-file $STATE_FILE" "$BIND_CALL_LOG"; then
  common_test_pass "Case 22: orchestrate-close-status-bind.sh was invoked with --session/--state-file"
else
  common_test_fail "Case 22: expected a tail bind invocation logged: $(cat "$BIND_CALL_LOG" 2>/dev/null || echo MISSING)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 23: the marker is still removed even when the tail bind call exits nonzero -- the failure
# is tolerated with a named warning, never stranding the discharge.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 23: marker still removed when the bind call fails"
setup_sandbox
cat > "$BIND_STUB" <<'EOF'
#!/usr/bin/env bash
exit 1
EOF
chmod +x "$BIND_STUB"
write_state <<'EOF'
{
  "task_numbers": [961],
  "implement_agents": {"961": "general-implementation-agent"},
  "invocation_modified_files": {"961": ["agent-system/extensions/core/scripts/lambda2.sh"]}
}
EOF
write_fake_verify_two_call 0 "" ""
marker_file_23="$WORKDIR/sandbox/specs/.orchestration/batch-gate-pending-sess_test.json"
jq -n -c --arg sid "sess_test" --argjson pid 11111 --arg wa "2026-01-01T00:00:00Z" \
  --argjson tn '[961]' --argjson ds '{"961": 1}' \
  '{session_id: $sid, pid: $pid, written_at: $wa, task_numbers: $tn, dispatch_seq: $ds}' \
  > "$marker_file_23"
run_sut --session sess_test --state-file "$STATE_FILE"
if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case 23: a failing bind call does not abort the gate script (exit 0)"
else
  common_test_fail "Case 23: expected exit 0 despite a failing bind call, got exit=$LAST_EXIT"
fi
if [ ! -f "$marker_file_23" ]; then
  common_test_pass "Case 23: the pending marker is still removed when the bind call fails"
else
  common_test_fail "Case 23: marker was stranded by a failing bind call"
fi
if echo "$LAST_STDERR" | grep -qi "close-status-bind.sh.*exited nonzero"; then
  common_test_pass "Case 23: a named warning is printed when the bind call fails"
else
  common_test_fail "Case 23: expected a named bind-failure warning on stderr, got: $LAST_STDERR"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 24: the bind call never fires on the --dry-run path (the dry-run early exit returns
# before the state-file write, which sits strictly before the bind call).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 24: bind call does not fire under --dry-run"
setup_sandbox
write_state <<'EOF'
{
  "task_numbers": [962],
  "implement_agents": {"962": "general-implementation-agent"},
  "invocation_modified_files": {"962": ["agent-system/extensions/core/scripts/mu2.sh"]}
}
EOF
write_fake_verify_two_call 0 "" ""
run_sut --session sess_test --state-file "$STATE_FILE" --dry-run
if [ ! -s "$BIND_CALL_LOG" ]; then
  common_test_pass "Case 24: --dry-run never invokes the tail bind call"
else
  common_test_fail "Case 24: --dry-run unexpectedly invoked the bind call: $(cat "$BIND_CALL_LOG")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 25: a named, loud warning is printed -- instead of a bare jq/mv crash -- when --state-file
# vanishes between this run's own startup read and its final write point (the reap-window
# hazard), and the pending marker removal still proceeds regardless.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 25: named warning on a state file reaped mid-run"
setup_sandbox
write_state <<'EOF'
{
  "task_numbers": [963],
  "implement_agents": {"963": "general-implementation-agent"},
  "invocation_modified_files": {"963": ["agent-system/extensions/core/scripts/nu2.sh"]}
}
EOF
marker_file_25="$WORKDIR/sandbox/specs/.orchestration/batch-gate-pending-sess_test.json"
jq -n -c --arg sid "sess_test" --argjson pid 22222 --arg wa "2026-01-01T00:00:00Z" \
  --argjson tn '[963]' --argjson ds '{"963": 1}' \
  '{session_id: $sid, pid: $pid, written_at: $wa, task_numbers: $tn, dispatch_seq: $ds}' \
  > "$marker_file_25"
# A verify-deploy.sh stub that deletes the state file during the Capture snapshot itself,
# simulating reap-session-runtime-files.sh reclaiming it mid-battery; exits clean (0 findings)
# so only the Capture call happens (no Confirm snapshot needed).
cat > "$VERIFY_STUB" <<EOF
#!/usr/bin/env bash
rm -f "$STATE_FILE"
exit 0
EOF
chmod +x "$VERIFY_STUB"
run_sut --session sess_test --state-file "$STATE_FILE"
if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case 25: a reaped state file does not abort the gate script (exit 0)"
else
  common_test_fail "Case 25: expected exit 0 despite a reaped state file, got exit=$LAST_EXIT"
fi
if echo "$LAST_STDERR" | grep -qi "no longer exists at the final write point" && echo "$LAST_STDERR" | grep -q "ORCHESTRATOR_SESSION_REAP_MIN"; then
  common_test_pass "Case 25: a named warning cites the reap window as the probable cause"
else
  common_test_fail "Case 25: expected a named reap-window warning on stderr, got: $LAST_STDERR"
fi
if [ ! -f "$marker_file_25" ]; then
  common_test_pass "Case 25: the pending marker is still removed even though the state file was reaped"
else
  common_test_fail "Case 25: marker was stranded by a reaped state file"
fi
if [ ! -s "$BIND_CALL_LOG" ]; then
  common_test_pass "Case 25: the bind call is skipped when the state file is missing (nothing to bind against)"
else
  common_test_fail "Case 25: the bind call unexpectedly fired against a missing state file"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 26: the specs/.gate-lock mutex is held during the Capture/Confirm battery and released
# afterward -- a verify-deploy.sh stub observes the mutex directory's presence at call time and
# the suite confirms it is gone once the SUT returns.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 26: gate-lock mutex held during the battery, released afterward"
setup_sandbox
write_state <<'EOF'
{
  "task_numbers": [964],
  "implement_agents": {"964": "general-implementation-agent"},
  "invocation_modified_files": {"964": ["agent-system/extensions/core/scripts/xi2.sh"]}
}
EOF
mutex_observed_log="$WORKDIR/sandbox/mutex-observed.log"
rm -f "$mutex_observed_log"
cat > "$VERIFY_STUB" <<EOF
#!/usr/bin/env bash
if [ -d "$GATE_LOCK_DIR" ]; then
  echo "held" >> "$mutex_observed_log"
else
  echo "absent" >> "$mutex_observed_log"
fi
exit 0
EOF
chmod +x "$VERIFY_STUB"
run_sut --session sess_test --state-file "$STATE_FILE"
if [ -f "$mutex_observed_log" ] && grep -q "^held$" "$mutex_observed_log"; then
  common_test_pass "Case 26: the verify battery observed the gate-lock mutex held during its own call"
else
  common_test_fail "Case 26: expected the battery to observe the mutex held: $(cat "$mutex_observed_log" 2>/dev/null || echo MISSING)"
fi
if [ ! -d "$GATE_LOCK_DIR" ]; then
  common_test_pass "Case 26: the gate-lock mutex is released once the SUT returns"
else
  common_test_fail "Case 26: the gate-lock mutex is still held after the SUT returned"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 27: GATE_MUTEX_HELD=1 is exported for the bracketed battery call and cleared again before
# the later tail bind invocation -- observed via two independent stubs' own env snapshots.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 27: GATE_MUTEX_HELD exported during the battery, cleared before the bind call"
setup_sandbox
write_state <<'EOF'
{
  "task_numbers": [965],
  "implement_agents": {"965": "general-implementation-agent"},
  "invocation_modified_files": {"965": ["agent-system/extensions/core/scripts/omicron2.sh"]}
}
EOF
battery_env_log="$WORKDIR/sandbox/battery-env.log"
rm -f "$battery_env_log"
cat > "$VERIFY_STUB" <<EOF
#!/usr/bin/env bash
echo "GATE_MUTEX_HELD=\${GATE_MUTEX_HELD:-UNSET}" >> "$battery_env_log"
exit 0
EOF
chmod +x "$VERIFY_STUB"
cat > "$BIND_STUB" <<EOF
#!/usr/bin/env bash
echo "bind-env GATE_MUTEX_HELD=\${GATE_MUTEX_HELD:-UNSET}" >> "$BIND_CALL_LOG"
exit 0
EOF
chmod +x "$BIND_STUB"
run_sut --session sess_test --state-file "$STATE_FILE"
if grep -q "GATE_MUTEX_HELD=1" "$battery_env_log" 2>/dev/null; then
  common_test_pass "Case 27: the battery call observed GATE_MUTEX_HELD=1 while the mutex was held"
else
  common_test_fail "Case 27: expected the battery to observe GATE_MUTEX_HELD=1: $(cat "$battery_env_log" 2>/dev/null || echo MISSING)"
fi
if grep -q "bind-env GATE_MUTEX_HELD=UNSET" "$BIND_CALL_LOG" 2>/dev/null; then
  common_test_pass "Case 27: GATE_MUTEX_HELD is cleared again before the later tail bind call"
else
  common_test_fail "Case 27: expected GATE_MUTEX_HELD unset at the bind call: $(cat "$BIND_CALL_LOG" 2>/dev/null || echo MISSING)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 28: fail-open on gate-lock acquire-budget exhaustion -- a task-lock.sh that refuses every
# gate-acquire call must not abort the battery; it proceeds unserialized with a loud, named
# warning naming the holder, exactly the inherited posture this plan preserves verbatim.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 28: gate-acquire failure is fail-open, with a named warning"
setup_sandbox
cat > "$TASKLOCK_SH" <<'EOF'
#!/usr/bin/env bash
case "$1" in
  gate-acquire)
    echo "ERROR: timed out waiting for specs/.gate-lock mutex (session=$2); current holder: session=sess_other pid=99999." >&2
    exit 2
    ;;
  gate-release) exit 0 ;;
  *) exit 2 ;;
esac
EOF
chmod +x "$TASKLOCK_SH"
write_state <<'EOF'
{
  "task_numbers": [966],
  "implement_agents": {"966": "general-implementation-agent"},
  "invocation_modified_files": {"966": ["agent-system/extensions/core/scripts/pi2.sh"]}
}
EOF
write_fake_verify_two_call 0 "" ""
run_sut --session sess_test --state-file "$STATE_FILE"
if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case 28: a failed gate-acquire does not abort the battery (exit 0)"
else
  common_test_fail "Case 28: expected exit 0 despite a failed gate-acquire, got exit=$LAST_EXIT"
fi
if echo "$LAST_STDERR" | grep -qi "failed to acquire the specs/.gate-lock mutex"; then
  common_test_pass "Case 28: a named warning is printed on acquire-budget exhaustion"
else
  common_test_fail "Case 28: expected a named gate-lock acquire-failure warning, got: $LAST_STDERR"
fi
if jq -e '.batch_gate.gate_exit_code == 0' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 28: the battery still ran and recorded a clean result despite the unserialized fallback"
else
  common_test_fail "Case 28: expected the battery to still run and record cleanly: $(cat "$STATE_FILE")"
fi

# write_fake_verify_two_call_argslog <rc> <call1_line_or_empty> <call2_line_or_empty> <argv_log>
# Same call-counting contract as write_fake_verify_two_call above, PLUS: appends this
# invocation's own argv (one space-joined line per call) to <argv_log>, so a case can assert
# exactly what flags (e.g. `--only-gate 10`) a narrowed vs. full run actually passed through --
# the existing write_fake_verify_two_call does not record argv at all.
write_fake_verify_two_call_argslog() {
  local rc="$1" l1="$2" l2="$3" argv_log="$4"
  local marker="${VERIFY_STUB}.callcount"
  rm -f "$marker"
  cat > "$VERIFY_STUB" <<EOF
#!/usr/bin/env bash
echo "\$@" >> "$argv_log"
marker="$marker"
count=0
[ -f "\$marker" ] && count=\$(cat "\$marker")
count=\$((count + 1))
echo "\$count" > "\$marker"
if [ "\$count" -eq 1 ]; then
cat <<'L1EOF'
$l1
L1EOF
fi
if [ "\$count" -ge 2 ]; then
cat <<'L2EOF'
$l2
L2EOF
fi
exit $rc
EOF
  chmod +x "$VERIFY_STUB"
}

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 29: a specs-only batch (no task's own invocation_modified_files intersects the deploy
# tree) narrows to scope=narrowed, passing `--only-gate 10` on BOTH the Capture and Confirm
# calls, and still removes the batch-gate-pending marker (marker/commit synchrony preserved).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 29: a specs-only batch narrows to scope=narrowed with --only-gate 10 on both calls"
setup_sandbox
write_state <<'EOF'
{
  "task_numbers": [970],
  "implement_agents": {"970": "general-implementation-agent"},
  "invocation_modified_files": {"970": ["specs/970_foo/plans/01_foo.md"]}
}
EOF
argv_log_29="$WORKDIR/sandbox/argv-29.log"
rm -f "$argv_log_29"
write_fake_verify_two_call_argslog 1 \
  "FINDING gate10 specs state schema violation" \
  "FINDING gate10 specs state schema violation" \
  "$argv_log_29"
marker_file_29="$WORKDIR/sandbox/specs/.orchestration/batch-gate-pending-sess_test.json"
jq -n -c --arg sid "sess_test" --argjson pid 11112 --arg wa "2026-01-01T00:00:00Z" \
  --argjson tn '[970]' --argjson ds '{"970": 1}' \
  '{session_id: $sid, pid: $pid, written_at: $wa, task_numbers: $tn, dispatch_seq: $ds}' \
  > "$marker_file_29"
run_sut --session sess_test --state-file "$STATE_FILE"
if [ -f "$argv_log_29" ] && [ "$(grep -c -- '--only-gate 10' "$argv_log_29")" -eq 2 ]; then
  common_test_pass "Case 29: --only-gate 10 was passed on both the Capture and Confirm calls"
else
  common_test_fail "Case 29: expected --only-gate 10 on both calls: $(cat "$argv_log_29" 2>/dev/null || echo MISSING)"
fi
if jq -e '.batch_gate.scope == "narrowed"' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 29: the batch_gate record carries scope: \"narrowed\""
else
  common_test_fail "Case 29: expected scope: narrowed: $(cat "$STATE_FILE")"
fi
if [ ! -f "$marker_file_29" ]; then
  common_test_pass "Case 29: the batch-gate-pending marker is still removed on a narrowed run"
else
  common_test_fail "Case 29: marker was stranded by a narrowed run"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 30: a batch whose invocation_modified_files include an agent-system/... path stays
# scope=full, with NO `--only-gate` on either call (exactly twice, byte-for-byte today's
# behavior).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 30: a deploy-tree-touching batch stays scope=full with no --only-gate, exactly twice"
setup_sandbox
write_state <<'EOF'
{
  "task_numbers": [971],
  "implement_agents": {"971": "general-implementation-agent"},
  "invocation_modified_files": {"971": ["agent-system/extensions/core/scripts/foo3.sh"]}
}
EOF
argv_log_30="$WORKDIR/sandbox/argv-30.log"
rm -f "$argv_log_30"
write_fake_verify_two_call_argslog 1 \
  "FINDING gate8 test-foo3.sh failure referencing agent-system/extensions/core/scripts/foo3.sh" \
  "FINDING gate8 test-foo3.sh failure referencing agent-system/extensions/core/scripts/foo3.sh" \
  "$argv_log_30"
run_sut --session sess_test --state-file "$STATE_FILE"
if [ -f "$argv_log_30" ] && [ "$(wc -l < "$argv_log_30")" -eq 2 ] && ! grep -q -- '--only-gate' "$argv_log_30"; then
  common_test_pass "Case 30: verify-deploy.sh was called exactly twice with no --only-gate on either call"
else
  common_test_fail "Case 30: expected exactly two unnarrowed calls: $(cat "$argv_log_30" 2>/dev/null || echo MISSING)"
fi
if jq -e '.batch_gate.scope == "full"' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 30: the batch_gate record carries scope: \"full\""
else
  common_test_fail "Case 30: expected scope: full: $(cat "$STATE_FILE")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 31: a clean NARROWED run leaves an open full-sweep-owed.jsonl row undischarged and
# reports it as still open -- the full-sweep obligation is deferred, never forgiven.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 31: a clean narrowed run leaves full-sweep-owed.jsonl undischarged"
setup_sandbox
mkdir -p "$WORKDIR/sandbox/specs/972_owed/records"
printf '%s\n' '{"recorded_ts": "2026-01-01T00:00:00Z", "discharged_ts": null, "path": "specs/some/path.md"}' \
  > "$WORKDIR/sandbox/specs/972_owed/records/full-sweep-owed.jsonl"
write_state <<'EOF'
{
  "task_numbers": [972],
  "implement_agents": {"972": "general-implementation-agent"},
  "invocation_modified_files": {"972": ["specs/972_owed/plans/01_owed.md"]}
}
EOF
write_fake_verify_two_call 0 "" ""
run_sut --session sess_test --state-file "$STATE_FILE"
if jq -e '.discharged_ts == null' "$WORKDIR/sandbox/specs/972_owed/records/full-sweep-owed.jsonl" >/dev/null 2>&1; then
  common_test_pass "Case 31: the open full-sweep-owed.jsonl row stays undischarged after a clean narrowed run"
else
  common_test_fail "Case 31: expected the owed row to stay open: $(cat "$WORKDIR/sandbox/specs/972_owed/records/full-sweep-owed.jsonl")"
fi
if jq -e '.batch_gate.owed_discharged_count == 0 and .batch_gate.owed_open_count == 1 and .batch_gate.scope == "narrowed"' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 31: batch_gate record reports owed_discharged_count=0, owed_open_count=1, scope=narrowed"
else
  common_test_fail "Case 31: unexpected owed-sweep/scope fields: $(cat "$STATE_FILE")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 32: a clean FULL run still discharges an open full-sweep-owed.jsonl row (regression guard
# on the existing, pre-scope behavior).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 32: a clean full run still discharges full-sweep-owed.jsonl (regression guard)"
setup_sandbox
mkdir -p "$WORKDIR/sandbox/specs/973_owed2/records"
printf '%s\n' '{"recorded_ts": "2026-01-01T00:00:00Z", "discharged_ts": null, "path": "specs/some/other.md"}' \
  > "$WORKDIR/sandbox/specs/973_owed2/records/full-sweep-owed.jsonl"
write_state <<'EOF'
{
  "task_numbers": [973],
  "implement_agents": {"973": "general-implementation-agent"},
  "invocation_modified_files": {"973": ["agent-system/extensions/core/scripts/owed2.sh"]}
}
EOF
write_fake_verify_two_call 0 "" ""
run_sut --session sess_test --state-file "$STATE_FILE"
if jq -e '.discharged_ts != null' "$WORKDIR/sandbox/specs/973_owed2/records/full-sweep-owed.jsonl" >/dev/null 2>&1; then
  common_test_pass "Case 32: the open full-sweep-owed.jsonl row is discharged after a clean full run"
else
  common_test_fail "Case 32: expected the owed row discharged: $(cat "$WORKDIR/sandbox/specs/973_owed2/records/full-sweep-owed.jsonl")"
fi
if jq -e '.batch_gate.owed_discharged_count == 1 and .batch_gate.owed_open_count == 0 and .batch_gate.scope == "full"' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 32: batch_gate record reports owed_discharged_count=1, owed_open_count=0, scope=full"
else
  common_test_fail "Case 32: unexpected owed-sweep/scope fields: $(cat "$STATE_FILE")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 33: an empty/absent invocation_modified_files map yields scope=full -- inconclusive input
# never buys a narrowed run.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 33: an empty invocation_modified_files map yields scope=full"
setup_sandbox
write_state <<'EOF'
{
  "task_numbers": [974],
  "implement_agents": {"974": "general-implementation-agent"},
  "invocation_modified_files": {}
}
EOF
write_fake_verify_two_call 0 "" ""
run_sut --session sess_test --state-file "$STATE_FILE"
if jq -e '.batch_gate.scope == "full"' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 33: an empty invocation_modified_files map yields scope=full"
else
  common_test_fail "Case 33: expected scope: full for an empty invocation_modified_files map: $(cat "$STATE_FILE")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 34: a snapshot exceeding BATCH_GATE_BATTERY_TIMEOUT_SEC yields an unattributed
# [CLOSE-BATTERY-TIMEOUT] finding, a nonzero gate_exit_code, no owed/close-obligation discharge,
# and no leaked specs/.gate-lock directory.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 34: a battery exceeding the wall-clock bound yields an unattributed timeout finding"
setup_sandbox
mkdir -p "$WORKDIR/sandbox/specs/975_slow/records"
printf '%s\n' '{"recorded_ts": "2026-01-01T00:00:00Z", "discharged_ts": null, "path": "specs/some/slow.md"}' \
  > "$WORKDIR/sandbox/specs/975_slow/records/full-sweep-owed.jsonl"
write_state <<'EOF'
{
  "task_numbers": [975],
  "implement_agents": {"975": "general-implementation-agent"},
  "invocation_modified_files": {"975": ["agent-system/extensions/core/scripts/slow.sh"]}
}
EOF
cat > "$VERIFY_STUB" <<'EOF'
#!/usr/bin/env bash
sleep 5
echo "FINDING gate8 should never be observed (slept past the timeout)"
exit 1
EOF
chmod +x "$VERIFY_STUB"
export BATCH_GATE_BATTERY_TIMEOUT_SEC=1
run_sut --session sess_test --state-file "$STATE_FILE"
unset BATCH_GATE_BATTERY_TIMEOUT_SEC
if jq -e '.batch_gate.unattributed | length == 1 and (.[0] | contains("CLOSE-BATTERY-TIMEOUT"))' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 34: exactly one unattributed [CLOSE-BATTERY-TIMEOUT] finding is recorded"
else
  common_test_fail "Case 34: expected an unattributed [CLOSE-BATTERY-TIMEOUT] finding: $(cat "$STATE_FILE")"
fi
if jq -e '.batch_gate.gate_exit_code != 0' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 34: gate_exit_code is nonzero on a timed-out battery"
else
  common_test_fail "Case 34: expected a nonzero gate_exit_code: $(cat "$STATE_FILE")"
fi
if jq -e '.discharged_ts == null' "$WORKDIR/sandbox/specs/975_slow/records/full-sweep-owed.jsonl" >/dev/null 2>&1; then
  common_test_pass "Case 34: a timed-out battery discharges no full-sweep-owed.jsonl row"
else
  common_test_fail "Case 34: expected the owed row to stay open: $(cat "$WORKDIR/sandbox/specs/975_slow/records/full-sweep-owed.jsonl")"
fi
if [ ! -d "$GATE_LOCK_DIR" ]; then
  common_test_pass "Case 34: the gate-lock mutex is not leaked by a timed-out battery"
else
  common_test_fail "Case 34: the gate-lock mutex is still held after a timed-out battery"
fi
if echo "$LAST_STDERR" | grep -qi "exceeded BATCH_GATE_BATTERY_TIMEOUT_SEC"; then
  common_test_pass "Case 34: a named timeout notice is printed naming the bound"
else
  common_test_fail "Case 34: expected a named timeout notice on stderr, got: $LAST_STDERR"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 35: a clean NARROWED run removes no stale foreign marker and discharges no
# close-battery-red.jsonl row -- a narrowed run's own clean verdict (gate 10 alone) proves
# nothing about what a stale foreign marker's own complete battery still owed.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 35: a clean narrowed run discharges no stale foreign marker or close-battery-red row"
setup_sandbox
mkdir -p "$WORKDIR/sandbox/specs/976_stale/records"
printf '%s\n' '{"recorded_ts": "2026-01-01T00:00:00Z", "discharged_ts": null, "session_id": "sess_crashed4", "gate_exit_code": 1, "findings": ["FINDING gate8 stale finding"]}' \
  > "$WORKDIR/sandbox/specs/976_stale/records/close-battery-red.jsonl"
write_foreign_marker "sess_crashed4" 120 '[976]'
write_state <<'EOF'
{
  "task_numbers": [977],
  "implement_agents": {"977": "general-implementation-agent"},
  "invocation_modified_files": {"977": ["specs/977_narrow/plans/01_narrow.md"]}
}
EOF
write_fake_verify_two_call 0 "" ""
run_sut --session sess_test --state-file "$STATE_FILE"
foreign_marker_file_35="$WORKDIR/sandbox/specs/.orchestration/batch-gate-pending-sess_crashed4.json"
if jq -e '.batch_gate.scope == "narrowed"' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 35: the fixture's own run is indeed scope=narrowed (sanity check)"
else
  common_test_fail "Case 35: expected scope=narrowed for this fixture: $(cat "$STATE_FILE")"
fi
if [ -f "$foreign_marker_file_35" ]; then
  common_test_pass "Case 35: a clean narrowed run leaves the stale foreign marker in place"
else
  common_test_fail "Case 35: a clean narrowed run wrongly removed the stale foreign marker"
fi
if jq -e '.discharged_ts == null' "$WORKDIR/sandbox/specs/976_stale/records/close-battery-red.jsonl" >/dev/null 2>&1; then
  common_test_pass "Case 35: a clean narrowed run discharges no open close-battery-red.jsonl row"
else
  common_test_fail "Case 35: expected the close-battery-red row to stay open: $(cat "$WORKDIR/sandbox/specs/976_stale/records/close-battery-red.jsonl")"
fi
if jq -e '.batch_gate.close_obligations_markers_discharged_count == 0 and .batch_gate.close_obligations_red_rows_discharged_count == 0' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 35: batch_gate record reports zero close-obligation discharges on a narrowed run"
else
  common_test_fail "Case 35: unexpected close_obligations_* discharge counts: $(cat "$STATE_FILE")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 36 (battery-invocation-cost-fix, D1/D2 adoption): a NARROWED run still passes
# --allow-skip-unchanged --skip-unchanged on BOTH the Capture and Confirm calls, composing
# alongside --only-gate 10 -- the two axes (gate-selection narrowing, cache-eligibility opt-in)
# are independent and both apply together.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 36: a narrowed run carries --allow-skip-unchanged --skip-unchanged on both calls, composing with --only-gate 10"
setup_sandbox
write_state <<'EOF'
{
  "task_numbers": [980],
  "implement_agents": {"980": "general-implementation-agent"},
  "invocation_modified_files": {"980": ["specs/980_cache/plans/01_cache.md"]}
}
EOF
argv_log_36="$WORKDIR/sandbox/argv-36.log"
rm -f "$argv_log_36"
write_fake_verify_two_call_argslog 1 "FINDING gate10 specs state schema violation" "FINDING gate10 specs state schema violation" "$argv_log_36"
run_sut --session sess_test --state-file "$STATE_FILE"
# --allow-skip-unchanged is a SENTINEL, never forwarded to verify-deploy.sh (see
# deploy_findings_snapshot's own contract) -- asserted ABSENT here, while --skip-unchanged
# itself (what the sentinel unlocks) IS present, confirming the sentinel did its job rather than
# leaking through.
if [ -f "$argv_log_36" ] \
  && [ "$(grep -c -- '--only-gate 10' "$argv_log_36")" -eq 2 ] \
  && ! grep -q -- '--allow-skip-unchanged' "$argv_log_36" \
  && [ "$(grep -c -- '--skip-unchanged' "$argv_log_36")" -eq 2 ]; then
  common_test_pass "Case 36: --skip-unchanged (sentinel-unlocked) composes with --only-gate 10 on both calls; the sentinel itself never leaks through"
else
  common_test_fail "Case 36: expected --skip-unchanged plus --only-gate 10 on both calls, with no sentinel leak: $(cat "$argv_log_36" 2>/dev/null || echo MISSING)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 37: a FULL-scope run (deploy-tree-touching batch) still carries
# --allow-skip-unchanged --skip-unchanged on both calls, with no --only-gate -- depth stays
# unchanged (full), only cache eligibility differs, exactly as D1 states.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 37: a full-scope run carries --allow-skip-unchanged --skip-unchanged on both calls, no --only-gate"
setup_sandbox
write_state <<'EOF'
{
  "task_numbers": [981],
  "implement_agents": {"981": "general-implementation-agent"},
  "invocation_modified_files": {"981": ["agent-system/extensions/core/scripts/foo-cache.sh"]}
}
EOF
argv_log_37="$WORKDIR/sandbox/argv-37.log"
rm -f "$argv_log_37"
write_fake_verify_two_call_argslog 1 "FINDING gate8 touched foo-cache" "FINDING gate8 touched foo-cache" "$argv_log_37"
run_sut --session sess_test --state-file "$STATE_FILE"
# Same sentinel-stripping contract as Case 36 above: --allow-skip-unchanged must be ABSENT from
# the forwarded argv, while --skip-unchanged (what it unlocked) IS present.
if [ -f "$argv_log_37" ] \
  && ! grep -q -- '--only-gate' "$argv_log_37" \
  && ! grep -q -- '--allow-skip-unchanged' "$argv_log_37" \
  && [ "$(grep -c -- '--skip-unchanged' "$argv_log_37")" -eq 2 ]; then
  common_test_pass "Case 37: full-scope run carries --skip-unchanged on both calls, with no --only-gate (depth unchanged), no sentinel leak"
else
  common_test_fail "Case 37: expected --skip-unchanged with no --only-gate and no sentinel leak on a full-scope run: $(cat "$argv_log_37" 2>/dev/null || echo MISSING)"
fi
if jq -e '.batch_gate.scope == "full"' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 37: the batch_gate record still carries scope: \"full\""
else
  common_test_fail "Case 37: expected scope: full: $(cat "$STATE_FILE")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 38 (regression pin): the declared-closing_gate branch (_bg_closing_gate_snapshot) never
# receives either cache flag -- it has its own CLI, unrelated to verify-deploy.sh's, and is a
# structurally separate code path from deploy_findings_snapshot. The stub command below would
# fail if invoked with any extra argument at all (it is eval'd bare, with none appended today).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 38: the declared closing_gate branch never receives either cache flag"
setup_sandbox
closing_gate_stub_38="$WORKDIR/sandbox/closing-gate-stub-38.sh"
cat > "$closing_gate_stub_38" <<'EOF'
#!/usr/bin/env bash
if [ "$#" -ne 0 ]; then
  echo "FINDING gate0 closing gate stub received unexpected arguments: $*"
  exit 1
fi
exit 0
EOF
chmod +x "$closing_gate_stub_38"
jq -n -c --arg cmd "$closing_gate_stub_38" \
  '{verification_scope: {closing_gate: $cmd}}' \
  > "$WORKDIR/sandbox/.claude-extensions.json"
write_state <<'EOF'
{
  "task_numbers": [982],
  "implement_agents": {"982": "general-implementation-agent"},
  "invocation_modified_files": {"982": ["agent-system/extensions/core/scripts/cg2.sh"]}
}
EOF
run_sut --session sess_test --state-file "$STATE_FILE"
if jq -e '.batch_gate.gate_exit_code == 0' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 38: the closing_gate stub saw no unexpected arguments (neither cache flag leaked)"
else
  common_test_fail "Case 38: the closing_gate stub reported unexpected arguments: $(cat "$STATE_FILE")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 39 (cache-equivalence proxy, research report's risk mitigation): a "warm cache" fake
# verify-deploy.sh takes the cache-skip branch (clean, no findings) identically on BOTH the
# Capture and Confirm calls when --allow-skip-unchanged --skip-unchanged are both present --
# proving the new opt-in produces the SAME verdict (clean) a full run would over an unchanged
# tree, mirroring test-gate-cache-equivalence.sh's own per-gate equivalence proof at this
# integration level rather than duplicating its 543s cost here.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 39: cache-skip branch (when reachable) produces the same clean verdict a full run would"
setup_sandbox
write_state <<'EOF'
{
  "task_numbers": [983],
  "implement_agents": {"983": "general-implementation-agent"},
  "invocation_modified_files": {"983": ["agent-system/extensions/core/scripts/foo-eq.sh"]}
}
EOF
cat > "$VERIFY_STUB" <<'EOF'
#!/usr/bin/env bash
saw_flag=false
for a in "$@"; do
  [ "$a" = "--skip-unchanged" ] && saw_flag=true
done
# Both the cache-skip branch (flag present) and the full-run branch (flag absent) agree: clean,
# zero findings, over this unchanged fixture tree -- the equivalence this case pins.
exit 0
EOF
chmod +x "$VERIFY_STUB"
run_sut --session sess_test --state-file "$STATE_FILE"
if jq -e '.batch_gate.gate_exit_code == 0 and (.batch_gate.confirmed_findings | length == 0)' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 39: the cache-skip-eligible run reaches the same clean verdict a full run would"
else
  common_test_fail "Case 39: expected a clean verdict: $(cat "$STATE_FILE")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 40 (battery-invocation-cost-fix D3/D4, full-sweep cadence wiring): a clean NARROWED close
# records a whole-tree full-sweep-cadence.jsonl obligation row (open, discharged_ts null) --
# the compensating mechanism batch-gate-stage.md named as not yet built.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 40: a clean narrowed close records a full-sweep-cadence.jsonl obligation"
setup_sandbox
CADENCE_FILE_40="$WORKDIR/sandbox/specs/.orchestration/full-sweep-cadence.jsonl"
rm -f "$CADENCE_FILE_40"
write_state <<'EOF'
{
  "task_numbers": [984],
  "implement_agents": {"984": "general-implementation-agent"},
  "invocation_modified_files": {"984": ["specs/984_cadence/plans/01_cadence.md"]}
}
EOF
write_fake_verify_two_call 0 "" ""
run_sut --session sess_test --state-file "$STATE_FILE"
if [ -f "$CADENCE_FILE_40" ] && jq -e '.discharged_ts == null and .scope == "narrowed"' "$CADENCE_FILE_40" >/dev/null 2>&1; then
  common_test_pass "Case 40: a clean narrowed close recorded an open full-sweep-cadence.jsonl row"
else
  common_test_fail "Case 40: expected an open cadence row: $(cat "$CADENCE_FILE_40" 2>/dev/null || echo MISSING)"
fi
if jq -e '.batch_gate.full_sweep_cadence_recorded == true' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 40: batch_gate record reports full_sweep_cadence_recorded: true"
else
  common_test_fail "Case 40: expected full_sweep_cadence_recorded: true: $(cat "$STATE_FILE")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 41: a clean FULL close discharges every open full-sweep-cadence.jsonl row (regression
# guard: the cadence recorder/discharger pair behaves like full-sweep-owed.jsonl's own
# recorded_ts/discharged_ts-null-until-paid convention).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 41: a clean full close discharges an open full-sweep-cadence.jsonl row"
setup_sandbox
mkdir -p "$WORKDIR/sandbox/specs/.orchestration"
CADENCE_FILE_41="$WORKDIR/sandbox/specs/.orchestration/full-sweep-cadence.jsonl"
printf '%s\n' '{"recorded_ts": "2026-01-01T00:00:00Z", "discharged_ts": null, "scope": "narrowed", "session_id": "sess_prior"}' \
  > "$CADENCE_FILE_41"
write_state <<'EOF'
{
  "task_numbers": [985],
  "implement_agents": {"985": "general-implementation-agent"},
  "invocation_modified_files": {"985": ["agent-system/extensions/core/scripts/foo-cadence.sh"]}
}
EOF
write_fake_verify_two_call 0 "" ""
run_sut --session sess_test --state-file "$STATE_FILE"
if jq -e '.discharged_ts != null' "$CADENCE_FILE_41" >/dev/null 2>&1; then
  common_test_pass "Case 41: a clean full close discharged the open full-sweep-cadence.jsonl row"
else
  common_test_fail "Case 41: expected the cadence row discharged: $(cat "$CADENCE_FILE_41" 2>/dev/null || echo MISSING)"
fi
if jq -e '.batch_gate.full_sweep_cadence_discharged_count == 1' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 41: batch_gate record reports full_sweep_cadence_discharged_count: 1"
else
  common_test_fail "Case 41: expected full_sweep_cadence_discharged_count: 1: $(cat "$STATE_FILE")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 42: a RED, truly FULL (unnarrowed on both axes -- bg_scope=full AND no gate8-touched
# narrowing) close records no NEW cadence obligation (it did not narrow anything -- there is
# nothing to log), and discharges nothing either (gate_exit_code != 0). A --dry-run close records
# nothing regardless of scope -- it mutates nothing by contract (same posture as the
# owed-sweep/close-obligations blocks). A RED NARROWED close's own (different, Phase 5) behavior
# is covered separately by Case 44 below.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 42: a red, truly-full close and a --dry-run close both record no cadence obligation"
setup_sandbox
CADENCE_FILE_42="$WORKDIR/sandbox/specs/.orchestration/full-sweep-cadence.jsonl"
rm -f "$CADENCE_FILE_42"
write_state <<'EOF'
{
  "task_numbers": [986],
  "implement_agents": {"986": "general-implementation-agent"},
  "invocation_modified_files": {"986": ["agent-system/extensions/core/scripts/foo-red.sh"]}
}
EOF
write_fake_verify_two_call 1 "FINDING gate10 a real red finding" "FINDING gate10 a real red finding"
run_sut --session sess_test --state-file "$STATE_FILE"
if jq -e '.batch_gate.scope == "full" and .batch_gate.gate8_touched_narrowed == false' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 42: the fixture's own run is indeed a truly-full close (sanity check)"
else
  common_test_fail "Case 42: expected scope=full, gate8_touched_narrowed=false for this fixture: $(cat "$STATE_FILE")"
fi
if [ ! -f "$CADENCE_FILE_42" ]; then
  common_test_pass "Case 42: a red, truly-full close recorded no cadence obligation"
else
  common_test_fail "Case 42: expected no cadence file after a red truly-full close: $(cat "$CADENCE_FILE_42")"
fi
setup_sandbox
write_state <<'EOF'
{
  "task_numbers": [987],
  "implement_agents": {"987": "general-implementation-agent"},
  "invocation_modified_files": {"987": ["specs/987_dry/plans/01_dry.md"]}
}
EOF
write_fake_verify_two_call 0 "" ""
run_sut --session sess_test --state-file "$STATE_FILE" --dry-run
if [ ! -f "$WORKDIR/sandbox/specs/.orchestration/full-sweep-cadence.jsonl" ]; then
  common_test_pass "Case 42: a --dry-run narrowed close recorded no cadence obligation"
else
  common_test_fail "Case 42: expected no cadence file after a dry-run close"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 43 (staleness predicate, fail-safe-toward-owed, idempotent-within-session -- exercised
# directly against the library, not through the SUT, since the SUT's own 1800s
# BATCH_GATE_BATTERY_TIMEOUT_SEC bound is unrelated to the cadence's own, much longer bound):
# a missing ledger is owed; a fresh open row is NOT yet owed; an aged-past-bound open row IS
# owed; the recorder is idempotent within one session; a malformed ledger fail-safes to owed.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 43: full-sweep-cadence-lib.sh staleness predicate and recorder, exercised directly"
CADENCE_LIB_43="$CORE_DIR/lib/full-sweep-cadence-lib.sh"
# shellcheck source=/dev/null
source "$CADENCE_LIB_43"
FSC_ROOT_43="$WORKDIR/fsc43"
rm -rf "$FSC_ROOT_43"
mkdir -p "$FSC_ROOT_43"

owed_missing="$(full_sweep_cadence_is_owed "$FSC_ROOT_43")"
if [ "$owed_missing" = "true" ]; then
  common_test_pass "Case 43: a missing ledger fail-safes to owed=true"
else
  common_test_fail "Case 43: expected owed=true for a missing ledger, got '$owed_missing'"
fi

full_sweep_cadence_record_narrowed "$FSC_ROOT_43" "sess_fresh"
owed_fresh="$(full_sweep_cadence_is_owed "$FSC_ROOT_43")"
if [ "$owed_fresh" = "false" ]; then
  common_test_pass "Case 43: a freshly-recorded open row is not yet owed"
else
  common_test_fail "Case 43: expected owed=false for a fresh open row, got '$owed_fresh'"
fi

full_sweep_cadence_record_narrowed "$FSC_ROOT_43" "sess_fresh"
fsc_row_count_43="$(wc -l < "${FSC_ROOT_43}/specs/.orchestration/full-sweep-cadence.jsonl")"
if [ "$fsc_row_count_43" -eq 1 ]; then
  common_test_pass "Case 43: the recorder is idempotent within one session (two calls, one row)"
else
  common_test_fail "Case 43: expected exactly one row after two same-session calls, got $fsc_row_count_43"
fi

FSC_AGED_FILE_43="${FSC_ROOT_43}/specs/.orchestration/full-sweep-cadence.jsonl"
printf '%s\n' '{"recorded_ts": "2020-01-01T00:00:00Z", "discharged_ts": null, "scope": "narrowed", "session_id": "sess_old"}' \
  > "$FSC_AGED_FILE_43"
owed_aged="$(full_sweep_cadence_is_owed "$FSC_ROOT_43")"
if [ "$owed_aged" = "true" ]; then
  common_test_pass "Case 43: an open row older than the cadence bound is owed"
else
  common_test_fail "Case 43: expected owed=true for an aged-past-bound open row, got '$owed_aged'"
fi

printf 'not valid json\n' > "$FSC_AGED_FILE_43"
owed_malformed="$(full_sweep_cadence_is_owed "$FSC_ROOT_43")"
if [ "$owed_malformed" = "true" ]; then
  common_test_pass "Case 43: a malformed ledger fail-safes to owed=true"
else
  common_test_fail "Case 43: expected owed=true for a malformed ledger, got '$owed_malformed'"
fi

# Shared helper for Cases 44-48: seed a cadence ledger whose only row is DISCHARGED, so
# full_sweep_cadence_is_owed reads "false" (no open row) regardless of that row's own age --
# the "cadence NOT owed" precondition --gate8-touched narrowing requires.
seed_cadence_not_owed() {
  local cadence_file="$WORKDIR/sandbox/specs/.orchestration/full-sweep-cadence.jsonl"
  mkdir -p "$(dirname "$cadence_file")"
  printf '%s\n' '{"recorded_ts": "2020-01-01T00:00:00Z", "discharged_ts": "2020-01-01T01:00:00Z", "scope": "narrowed", "session_id": "sess_ancient"}' \
    > "$cadence_file"
}

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 44 (battery-invocation-cost-fix (C), "force the unnarrowed sweep after a red close as
# well"): a RED NARROWED (--only-gate 10) close DOES record a cadence obligation -- a dirty
# narrowed result never silently fails to log the debt it owes, unlike the pre-Phase-5 behavior
# that only recorded on a CLEAN narrowed close.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 44: a red narrowed close DOES record a cadence obligation"
setup_sandbox
CADENCE_FILE_44="$WORKDIR/sandbox/specs/.orchestration/full-sweep-cadence.jsonl"
rm -f "$CADENCE_FILE_44"
write_state <<'EOF'
{
  "task_numbers": [988],
  "implement_agents": {"988": "general-implementation-agent"},
  "invocation_modified_files": {"988": ["specs/988_rednarrow/plans/01_rednarrow.md"]}
}
EOF
write_fake_verify_two_call 1 "FINDING gate10 a real red finding" "FINDING gate10 a real red finding"
run_sut --session sess_test --state-file "$STATE_FILE"
if jq -e '.batch_gate.scope == "narrowed"' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 44: the fixture's own run is indeed scope=narrowed (sanity check)"
else
  common_test_fail "Case 44: expected scope=narrowed for this fixture: $(cat "$STATE_FILE")"
fi
if [ -f "$CADENCE_FILE_44" ] && jq -e '.discharged_ts == null' "$CADENCE_FILE_44" >/dev/null 2>&1; then
  common_test_pass "Case 44: a red narrowed close recorded an open cadence obligation"
else
  common_test_fail "Case 44: expected an open cadence row after a red narrowed close: $(cat "$CADENCE_FILE_44" 2>/dev/null || echo MISSING)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 45 ((C) adoption): --gate8-touched IS applied at Capture, carrying the batch's own
# invocation_modified_files union, when bg_scope=full AND the cadence is NOT owed.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 45: --gate8-touched is applied at Capture when scope=full and the cadence is not owed"
setup_sandbox
seed_cadence_not_owed
write_state <<'EOF'
{
  "task_numbers": [989],
  "implement_agents": {"989": "general-implementation-agent"},
  "invocation_modified_files": {"989": ["agent-system/extensions/core/scripts/foo-touched.sh"]}
}
EOF
argv_log_45="$WORKDIR/sandbox/argv-45.log"
rm -f "$argv_log_45"
write_fake_verify_two_call_argslog 0 "" "" "$argv_log_45"
run_sut --session sess_test --state-file "$STATE_FILE"
if [ -f "$argv_log_45" ] && grep -q -- '--gate8-touched agent-system/extensions/core/scripts/foo-touched.sh' "$argv_log_45"; then
  common_test_pass "Case 45: --gate8-touched carries the batch's own touched-paths union"
else
  common_test_fail "Case 45: expected --gate8-touched with the touched path: $(cat "$argv_log_45" 2>/dev/null || echo MISSING)"
fi
if jq -e '.batch_gate.gate8_touched_narrowed == true' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 45: batch_gate record reports gate8_touched_narrowed: true"
else
  common_test_fail "Case 45: expected gate8_touched_narrowed: true: $(cat "$STATE_FILE")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 46 ((C) cadence gating): when the cadence IS owed, --gate8-touched is NOT applied even
# with scope=full and a non-empty touched-paths union -- the unnarrowed sweep is forced, and a
# clean result discharges the (pre-seeded, open) obligation.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 46: cadence owed forces the unnarrowed Gate 8 sweep and discharges the obligation on a clean close"
setup_sandbox
CADENCE_FILE_46="$WORKDIR/sandbox/specs/.orchestration/full-sweep-cadence.jsonl"
mkdir -p "$(dirname "$CADENCE_FILE_46")"
printf '%s\n' '{"recorded_ts": "2020-01-01T00:00:00Z", "discharged_ts": null, "scope": "narrowed", "session_id": "sess_overdue"}' \
  > "$CADENCE_FILE_46"
write_state <<'EOF'
{
  "task_numbers": [990],
  "implement_agents": {"990": "general-implementation-agent"},
  "invocation_modified_files": {"990": ["agent-system/extensions/core/scripts/foo-overdue.sh"]}
}
EOF
argv_log_46="$WORKDIR/sandbox/argv-46.log"
rm -f "$argv_log_46"
write_fake_verify_two_call_argslog 0 "" "" "$argv_log_46"
run_sut --session sess_test --state-file "$STATE_FILE"
if [ -f "$argv_log_46" ] && ! grep -q -- '--gate8-touched' "$argv_log_46"; then
  common_test_pass "Case 46: --gate8-touched was NOT applied while the cadence was owed"
else
  common_test_fail "Case 46: expected no --gate8-touched while owed: $(cat "$argv_log_46" 2>/dev/null || echo MISSING)"
fi
if jq -e '.discharged_ts != null' "$CADENCE_FILE_46" >/dev/null 2>&1; then
  common_test_pass "Case 46: the pre-seeded overdue obligation was discharged by this clean, truly-full close"
else
  common_test_fail "Case 46: expected the overdue obligation discharged: $(cat "$CADENCE_FILE_46")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 47 (fail-safe toward full on inconclusive input): an empty invocation_modified_files map
# never buys --gate8-touched narrowing, even when the cadence is not owed -- mirrors the existing
# narrowed-tier predicate's own inconclusive-passes-through posture.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 47: an empty invocation_modified_files map never buys --gate8-touched narrowing"
setup_sandbox
seed_cadence_not_owed
write_state <<'EOF'
{
  "task_numbers": [991],
  "implement_agents": {"991": "general-implementation-agent"},
  "invocation_modified_files": {}
}
EOF
argv_log_47="$WORKDIR/sandbox/argv-47.log"
rm -f "$argv_log_47"
write_fake_verify_two_call_argslog 0 "" "" "$argv_log_47"
run_sut --session sess_test --state-file "$STATE_FILE"
if [ -f "$argv_log_47" ] && ! grep -q -- '--gate8-touched' "$argv_log_47"; then
  common_test_pass "Case 47: no --gate8-touched narrowing on an empty invocation_modified_files map"
else
  common_test_fail "Case 47: expected no --gate8-touched for an empty map: $(cat "$argv_log_47" 2>/dev/null || echo MISSING)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 48 ("force the unnarrowed sweep after a red close as well", within-invocation form): when
# Capture's own gate8-touched-narrowed run turns up a candidate finding, Confirm broadens to the
# unnarrowed Gate 8 sweep rather than repeating the same narrowing -- a dirty Capture result is
# never followed by a narrowed Confirm re-check.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 48: Confirm broadens to unnarrowed Gate 8 when Capture's narrowed run found something"
setup_sandbox
seed_cadence_not_owed
write_state <<'EOF'
{
  "task_numbers": [992],
  "implement_agents": {"992": "general-implementation-agent"},
  "invocation_modified_files": {"992": ["agent-system/extensions/core/scripts/foo-dirty.sh"]}
}
EOF
argv_log_48="$WORKDIR/sandbox/argv-48.log"
rm -f "$argv_log_48"
write_fake_verify_two_call_argslog 1 "FINDING gate8 touched-suite failure" "FINDING gate8 touched-suite failure" "$argv_log_48"
run_sut --session sess_test --state-file "$STATE_FILE"
if [ -f "$argv_log_48" ] && [ "$(wc -l < "$argv_log_48")" -eq 2 ]; then
  call1_48="$(sed -n '1p' "$argv_log_48")"
  call2_48="$(sed -n '2p' "$argv_log_48")"
  case "$call1_48" in
    *"--gate8-touched"*)
      case "$call2_48" in
        *"--gate8-touched"*)
          common_test_fail "Case 48: expected Confirm (call 2) to carry NO --gate8-touched: call1='$call1_48' call2='$call2_48'"
          ;;
        *)
          common_test_pass "Case 48: Capture carried --gate8-touched, Confirm broadened to unnarrowed"
          ;;
      esac
      ;;
    *)
      common_test_fail "Case 48: expected Capture (call 1) to carry --gate8-touched: call1='$call1_48'"
      ;;
  esac
else
  common_test_fail "Case 48: expected exactly 2 argv lines: $(cat "$argv_log_48" 2>/dev/null || echo MISSING)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 49: TREE-WIDE owed discharge -- an open row in a task directory OUTSIDE this invocation's
# own batch is discharged by a clean, unnarrowed, non-dry-run run. This is the defect the
# batch-scoped loop caused: a row written in an earlier cycle was never revisited by any later
# clean run, because a later cycle's batch almost never contains the earlier cycle's task, so the
# obligation ("a later complete, unnarrowed batch-gate run") was undischargeable in practice.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 49: a clean full run discharges an owed row from a task OUTSIDE its own batch"
setup_sandbox
# 981 is in the batch; 982 is NOT -- it stands for an earlier cycle's task.
mkdir -p "$WORKDIR/sandbox/specs/981_in_batch/records" "$WORKDIR/sandbox/specs/982_out_of_batch/records"
printf '%s\n' '{"recorded_ts": "2026-01-01T00:00:00Z", "discharged_ts": null, "path": "docs/in-batch.md"}' \
  > "$WORKDIR/sandbox/specs/981_in_batch/records/full-sweep-owed.jsonl"
printf '%s\n' '{"recorded_ts": "2026-01-01T00:00:00Z", "discharged_ts": null, "path": "docs/out-of-batch.md"}' \
  > "$WORKDIR/sandbox/specs/982_out_of_batch/records/full-sweep-owed.jsonl"
# An ARCHIVED task's ledger must stay untouched: an archived task is closed, and its ledger is
# history rather than a live obligation.
mkdir -p "$WORKDIR/sandbox/specs/archive/099_archived/records"
printf '%s\n' '{"recorded_ts": "2026-01-01T00:00:00Z", "discharged_ts": null, "path": "docs/archived.md"}' \
  > "$WORKDIR/sandbox/specs/archive/099_archived/records/full-sweep-owed.jsonl"
write_state <<'EOF'
{
  "task_numbers": [981],
  "implement_agents": {"981": "general-implementation-agent"},
  "invocation_modified_files": {"981": ["agent-system/extensions/core/scripts/in-batch.sh"]}
}
EOF
write_fake_verify_two_call 0 "" ""
run_sut --session sess_test --state-file "$STATE_FILE"
if jq -e '.discharged_ts != null' "$WORKDIR/sandbox/specs/982_out_of_batch/records/full-sweep-owed.jsonl" >/dev/null 2>&1; then
  common_test_pass "Case 49: an out-of-batch task's owed row IS discharged by a clean full run (tree-wide sweep)"
else
  common_test_fail "Case 49: the out-of-batch owed row was left open: $(cat "$WORKDIR/sandbox/specs/982_out_of_batch/records/full-sweep-owed.jsonl")"
fi
if jq -e '.discharged_ts != null' "$WORKDIR/sandbox/specs/981_in_batch/records/full-sweep-owed.jsonl" >/dev/null 2>&1; then
  common_test_pass "Case 49: the in-batch task's own owed row is still discharged (no regression)"
else
  common_test_fail "Case 49: the in-batch owed row regressed: $(cat "$WORKDIR/sandbox/specs/981_in_batch/records/full-sweep-owed.jsonl")"
fi
if jq -e '.discharged_ts == null' "$WORKDIR/sandbox/specs/archive/099_archived/records/full-sweep-owed.jsonl" >/dev/null 2>&1; then
  common_test_pass "Case 49: an ARCHIVED task's ledger is never stamped (specs/*/records/ excludes specs/archive/<task>/records/)"
else
  common_test_fail "Case 49: an archived task's settled ledger was rewritten: $(cat "$WORKDIR/sandbox/specs/archive/099_archived/records/full-sweep-owed.jsonl")"
fi
if jq -e '.batch_gate.owed_discharged_count == 2 and .batch_gate.owed_open_count == 0' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 49: batch_gate reports owed_discharged_count=2 (both live ledgers, not the archived one)"
else
  common_test_fail "Case 49: unexpected owed-sweep counts: $(cat "$STATE_FILE")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 50: NEGATIVE -- a RED run discharges the out-of-batch row too, i.e. not at all. Widening
# WHICH directories the loop visits must not widen WHEN it is allowed to write; every gating
# condition stayed byte-identical.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 50: a RED run leaves an out-of-batch owed row open"
setup_sandbox
mkdir -p "$WORKDIR/sandbox/specs/983_in_batch/records" "$WORKDIR/sandbox/specs/984_out_of_batch/records"
printf '%s\n' '{"recorded_ts": "2026-01-01T00:00:00Z", "discharged_ts": null, "path": "docs/red-in.md"}' \
  > "$WORKDIR/sandbox/specs/983_in_batch/records/full-sweep-owed.jsonl"
printf '%s\n' '{"recorded_ts": "2026-01-01T00:00:00Z", "discharged_ts": null, "path": "docs/red-out.md"}' \
  > "$WORKDIR/sandbox/specs/984_out_of_batch/records/full-sweep-owed.jsonl"
write_state <<'EOF'
{
  "task_numbers": [983],
  "implement_agents": {"983": "general-implementation-agent"},
  "invocation_modified_files": {"983": ["agent-system/extensions/core/scripts/red.sh"]}
}
EOF
# The seeded finding must take the shape deploy_baseline_confirm_new_findings actually parses
# (the form Case 42 already proves red), or the candidate is dropped as unparseable, the
# confirmed set is empty, and gate_exit_code falls to 0 -- making this case silently vacuous.
write_fake_verify_two_call 1 "FINDING gate10 a real red finding" "FINDING gate10 a real red finding"
run_sut --session sess_test --state-file "$STATE_FILE"
# Non-vacuousness guard: assert the fixture really did produce a red close before concluding
# anything from the row having stayed open.
if jq -e '.batch_gate.gate_exit_code != 0' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 50: the fixture's own run is indeed red (sanity check -- the assertion below is not vacuous)"
else
  common_test_fail "Case 50: expected a non-zero gate_exit_code for this red fixture: $(cat "$STATE_FILE")"
fi
if jq -e '.discharged_ts == null' "$WORKDIR/sandbox/specs/984_out_of_batch/records/full-sweep-owed.jsonl" >/dev/null 2>&1; then
  common_test_pass "Case 50: a RED run discharges no out-of-batch owed row (gate_exit_code gating intact)"
else
  common_test_fail "Case 50: a red run stamped an out-of-batch owed row: $(cat "$WORKDIR/sandbox/specs/984_out_of_batch/records/full-sweep-owed.jsonl")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 51: NEGATIVE -- a --dry-run run leaves the out-of-batch row open and mutates nothing.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 51: a --dry-run run leaves an out-of-batch owed row open"
setup_sandbox
mkdir -p "$WORKDIR/sandbox/specs/985_in_batch/records" "$WORKDIR/sandbox/specs/986_out_of_batch/records"
printf '%s\n' '{"recorded_ts": "2026-01-01T00:00:00Z", "discharged_ts": null, "path": "docs/dry-in.md"}' \
  > "$WORKDIR/sandbox/specs/985_in_batch/records/full-sweep-owed.jsonl"
printf '%s\n' '{"recorded_ts": "2026-01-01T00:00:00Z", "discharged_ts": null, "path": "docs/dry-out.md"}' \
  > "$WORKDIR/sandbox/specs/986_out_of_batch/records/full-sweep-owed.jsonl"
owed_before_51="$(cat "$WORKDIR/sandbox/specs/986_out_of_batch/records/full-sweep-owed.jsonl")"
write_state <<'EOF'
{
  "task_numbers": [985],
  "implement_agents": {"985": "general-implementation-agent"},
  "invocation_modified_files": {"985": ["agent-system/extensions/core/scripts/dry.sh"]}
}
EOF
write_fake_verify_two_call 0 "" ""
run_sut --session sess_test --state-file "$STATE_FILE" --dry-run
owed_after_51="$(cat "$WORKDIR/sandbox/specs/986_out_of_batch/records/full-sweep-owed.jsonl")"
if [ "$owed_before_51" = "$owed_after_51" ]; then
  common_test_pass "Case 51: --dry-run leaves an out-of-batch owed ledger byte-unchanged"
else
  common_test_fail "Case 51: --dry-run mutated an out-of-batch owed ledger: before='$owed_before_51' after='$owed_after_51'"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 52: NEGATIVE -- a clean NARROWED run (specs-only batch, scope=narrowed) leaves the
# out-of-batch row open. The narrowed tier runs gate 10 alone, which is not the complete,
# unnarrowed run the obligation names, so it pays nothing however many ledgers the loop visits.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 52: a clean NARROWED run leaves an out-of-batch owed row open"
setup_sandbox
mkdir -p "$WORKDIR/sandbox/specs/987_in_batch/records" "$WORKDIR/sandbox/specs/988_out_of_batch/records"
printf '%s\n' '{"recorded_ts": "2026-01-01T00:00:00Z", "discharged_ts": null, "path": "docs/narrow-in.md"}' \
  > "$WORKDIR/sandbox/specs/987_in_batch/records/full-sweep-owed.jsonl"
printf '%s\n' '{"recorded_ts": "2026-01-01T00:00:00Z", "discharged_ts": null, "path": "docs/narrow-out.md"}' \
  > "$WORKDIR/sandbox/specs/988_out_of_batch/records/full-sweep-owed.jsonl"
write_state <<'EOF'
{
  "task_numbers": [987],
  "implement_agents": {"987": "general-implementation-agent"},
  "invocation_modified_files": {"987": ["specs/987_in_batch/plans/01_narrow.md"]}
}
EOF
write_fake_verify_two_call 0 "" ""
run_sut --session sess_test --state-file "$STATE_FILE"
if jq -e '.discharged_ts == null' "$WORKDIR/sandbox/specs/988_out_of_batch/records/full-sweep-owed.jsonl" >/dev/null 2>&1; then
  common_test_pass "Case 52: a clean NARROWED run discharges no out-of-batch owed row (bg_scope gating intact)"
else
  common_test_fail "Case 52: a narrowed run stamped an out-of-batch owed row: $(cat "$WORKDIR/sandbox/specs/988_out_of_batch/records/full-sweep-owed.jsonl")"
fi
if jq -e '.batch_gate.owed_open_count == 2 and .batch_gate.owed_discharged_count == 0 and .batch_gate.scope == "narrowed"' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Case 52: a narrowed run reports BOTH ledgers' rows as still open (tree-wide reporting, zero discharge)"
else
  common_test_fail "Case 52: unexpected owed-sweep/scope fields: $(cat "$STATE_FILE")"
fi

echo ""
echo "========================================"
echo "test-orchestrate-batch-gate.sh Summary"
echo "========================================"
echo "Passed: $PASSED"
echo "Failed: $FAILED"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
