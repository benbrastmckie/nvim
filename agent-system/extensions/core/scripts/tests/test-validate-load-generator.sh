#!/usr/bin/env bash
# test-validate-load-generator.sh - Fixture-driven regression suite for
# validate-load-generator.sh's two blocking rules (spinner + run_in_background, and spinner
# without a trap).
#
# Drives the hook as a real subprocess: pipes a synthetic PreToolUse JSON payload
# ({"tool_input":{"command": "...", "run_in_background": <bool>}}) on stdin, built with
# `jq -n --arg`/`--argjson` so quotes and newlines in the tested command never corrupt the
# payload. Asserts on the hook's EXIT CODE (2 = blocked, 0 = allowed) as the primary signal --
# this hook's only output channel is stderr, so the test-guard-destructive-git.sh exit-code
# convention applies. Every blocked case additionally asserts that stderr carries the canonical
# `trap cleanup EXIT INT TERM` remedy. The hook itself is never instrumented or modified for
# testability; it never learns it is under test.
#
# The two incident fixtures below are the verbatim command shapes from the leak this hook exists
# to stop -- one with run_in_background: true that orphaned 22 spinners to pid 1, and one that
# tracked PIDs and killed them inline but carried no trap. Both must block.
#
# IMPORTANT: once validate-load-generator.sh is registered and deployed, a Bash heredoc carrying
# any of these fixture command strings is itself a blockable Bash command (the fixture strings
# ARE the banned shapes). This file MUST be authored and edited with the Write/Edit tools, never
# a Bash heredoc.
#
# Follows the core shell-test convention in context/standards/shell-script-testing.md:
# pass()/fail()/info() helpers, PASSED/FAILED integer counters, mktemp -d workdir with trap EXIT
# cleanup, exit 0 on all-pass and exit 1 on any-fail.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
# This single relative path resolves to agent-system/extensions/core/hooks/ in source-store mode
# and to .claude/hooks/ in deployed mode, with no branching.
HOOK="$SCRIPT_DIR/../../hooks/validate-load-generator.sh"

PASSED=0
FAILED=0

if [ ! -f "$HOOK" ]; then
  echo "ERROR: expected validate-load-generator.sh at $HOOK" >&2
  exit 1
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required to build synthetic PreToolUse payloads and is not on PATH" >&2
  exit 1
fi

common_test_workdir_init

# --- Helpers -------------------------------------------------------------------------------

# run_hook <command> [run_in_background] -- pipes a synthetic PreToolUse payload into the hook.
# Writes stdout to $WORKDIR/out, stderr to $WORKDIR/err, and echoes the exit code.
run_hook() {
  local cmd="$1" bg="${2:-false}" code
  jq -n --arg c "$cmd" --argjson b "$bg" \
    '{tool_input: {command: $c, run_in_background: $b}}' \
    | bash "$HOOK" >"$WORKDIR/out" 2>"$WORKDIR/err"
  code=$?
  echo "$code"
}

# assert_blocked <label> <command> [run_in_background] -- expects exit 2 AND the trap remedy.
assert_blocked() {
  local label="$1" cmd="$2" bg="${3:-false}" code
  code="$(run_hook "$cmd" "$bg")"
  if [ "$code" -eq 2 ]; then
    if grep -q 'trap cleanup EXIT INT TERM' "$WORKDIR/err"; then
      common_test_pass "$label: blocked (exit 2) with trap remedy in stderr"
    else
      common_test_fail "$label: exit 2 but stderr did not carry the trap remedy"
    fi
  else
    common_test_fail "$label: expected exit 2, got exit=$code"
  fi
}

# assert_allowed <label> <command> [run_in_background] -- expects exit 0.
assert_allowed() {
  local label="$1" cmd="$2" bg="${3:-false}" code
  code="$(run_hook "$cmd" "$bg")"
  if [ "$code" -eq 0 ]; then
    common_test_pass "$label: allowed (exit 0)"
  else
    common_test_fail "$label: expected exit 0, got exit=$code"
  fi
}

# =====================================================================
# Must-block: Rule 1 -- spinner + run_in_background: true
# =====================================================================

assert_blocked "incident: 22 node spinners, run_in_background" \
  'cd /srv/kernel && for i in $(seq 1 22); do node -e "while(true){}" & done; echo "started $(jobs -p | wc -l) busy loops"; sleep 2; cat /proc/loadavg' \
  true

assert_blocked "rule 1: trap present but still backgrounded wrapper" \
  'trap "kill 0" EXIT; for i in 1 2 3 4; do ( while true; do :; done ) & done; sleep 60' \
  true

# =====================================================================
# Must-block: Rule 2 -- foreground spinner with no trap
# =====================================================================

assert_blocked "incident: PIDs tracked, inline kill, no trap" \
  'cd /srv/kernel && pids=(); for i in $(seq 1 22); do node -e "while(true){}" & pids+=($!); done; sleep 1; node --test a.test.ts; for p in "${pids[@]}"; do kill -9 "$p" 2>/dev/null; done; wait'

assert_blocked "shell subshell hog, no trap" \
  'for i in 1 2 3; do ( while true; do :; done ) & done; sleep 5; cat /proc/loadavg'

assert_blocked "python spinner, no trap" \
  'python3 -c "while True: pass" & sleep 5; cat /proc/loadavg'

assert_blocked "C-style for(;;) spinner, no trap" \
  'perl -e "for(;;){}" & sleep 5'

assert_blocked "yes hog, no trap" \
  'yes > /dev/null & sleep 10; cat /proc/loadavg'

assert_blocked "dd hog, no trap" \
  'dd if=/dev/zero of=/dev/null & sleep 5'

assert_blocked "sha256sum hog, no trap" \
  'sha256sum /dev/zero & sleep 5'

# =====================================================================
# Must-allow: the correct pattern and ordinary work
# =====================================================================

assert_allowed "canonical trap-based hog probe" \
  'PIDS=(); cleanup() { for p in "${PIDS[@]:-}"; do kill "$p" >/dev/null 2>&1 || true; done; }; trap cleanup EXIT INT TERM; for ((i=0;i<4;i++)); do ( while true; do :; done ) & PIDS+=("$!"); done; sleep 45; node --experimental-strip-types probe.ts'

assert_allowed "escape hatch: spinner lives in a script file" \
  'bash /tmp/k4-hog-probe.sh 4 45'

assert_allowed "ordinary backgrounded build with PID wait" \
  'npm run build > /tmp/build.log 2>&1 & pid=$!; timeout 600 bash -c "while kill -0 \"$1\" 2>/dev/null; do sleep 10; done" _ "$pid"'

assert_allowed "foreground spin cannot orphan" \
  'timeout 5 bash -c "while true; do :; done"; echo done'

assert_allowed "stress-ng self-terminates on --timeout" \
  'stress-ng --cpu 4 --timeout 30s & sleep 35'

assert_allowed "grep for the literal banned text" \
  'grep -rn "while(true){}" src/ | head -20'

assert_allowed "backgrounded test run, no spinner" \
  'node --test test/engine/*.test.ts > /tmp/k3.log 2>&1 & echo started'

assert_allowed "&& is not backgrounding" \
  'echo a && echo b && cat /proc/loadavg'

# =====================================================================
# Fail-open surface
# =====================================================================

assert_allowed "heredoc body merely describing a spinner" \
  'cat > doc.md <<EOF
Run: node -e "while(true){}" & sleep 2
EOF'

jq -n '{tool_input: {}}' | bash "$HOOK" >"$WORKDIR/out" 2>"$WORKDIR/err"
nocommand_code=$?
if [ "$nocommand_code" -eq 0 ]; then
  common_test_pass "fail-open: well-formed payload with no tool_input.command -> exit 0"
else
  common_test_fail "fail-open: well-formed payload with no tool_input.command -> expected exit 0, got exit=$nocommand_code"
fi

printf '' | bash "$HOOK" >"$WORKDIR/out" 2>"$WORKDIR/err"
emptystdin_code=$?
if [ "$emptystdin_code" -eq 0 ]; then
  common_test_pass "fail-open: empty stdin -> exit 0"
else
  common_test_fail "fail-open: empty stdin -> expected exit 0, got exit=$emptystdin_code"
fi

printf 'not json at all' | bash "$HOOK" >"$WORKDIR/out" 2>"$WORKDIR/err"
badjson_code=$?
if [ "$badjson_code" -eq 0 ]; then
  common_test_pass "fail-open: unparseable payload -> exit 0"
else
  common_test_fail "fail-open: unparseable payload -> expected exit 0, got exit=$badjson_code"
fi

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "================================"
echo "Results: $PASSED passed, $FAILED failed"
echo "================================"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
