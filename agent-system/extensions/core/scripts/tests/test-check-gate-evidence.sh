#!/usr/bin/env bash
# test-check-gate-evidence.sh - Regression suite for scripts/check-gate-evidence.sh: the advisory
# CLI's exit posture and its output contracts.
#
# The two contracts this suite exists to pin, both of which a future edit could silently break:
#   (1) UNCONDITIONAL exit 0 on any successful run, regardless of findings. The non-blocking
#       guarantee of the whole surface rests on it, and a caller at a cycle boundary reads the
#       exit code as "did the check run", never as a verdict.
#   (2) stdout carries JSON and NOTHING else under --json, with every human diagnostic on stderr,
#       so a consumer parses stdout without stripping prose out of it first.
#
# Follows this directory's house convention: common_test_pass/_fail/_info from lib/common.sh,
# PASSED/FAILED counters, a mktemp -d workdir with a trap EXIT cleanup.
#
# Fixture entities are referred to as "member N" throughout (never "task N"): these are synthetic
# primary_goals/roadmap_milestones rows, unrelated to this repository's own task-management
# numbering.
#
# Each case runs the CLI against a SCRATCH git repository holding only a specs/state.json fixture,
# so the CLI's own `git rev-parse --show-toplevel` root resolution lands on the fixture rather
# than on this repository -- the suite never depends on the live corpus's current contents.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED (or a required file is missing,
# reported loudly rather than silently skipped).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
SRC_SCRIPTS_DIR="$SCRIPT_DIR/.."

PASSED=0
FAILED=0

CLI_PATH="$SRC_SCRIPTS_DIR/check-gate-evidence.sh"
LIB_PATH="$SRC_SCRIPTS_DIR/lib/gate-evidence-lib.sh"
for required in "$CLI_PATH" "$LIB_PATH"; do
  if [ ! -f "$required" ]; then
    echo "ERROR: test-check-gate-evidence.sh cannot run -- missing required file: $required" >&2
    exit 1
  fi
done
for tool in jq git timeout; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "ERROR: test-check-gate-evidence.sh cannot run -- missing required tool: $tool" >&2
    exit 1
  fi
done

TOP_WORKDIR="$(mktemp -d)"
cleanup() { [ -n "${TOP_WORKDIR:-}" ] && [ -d "$TOP_WORKDIR" ] && rm -rf "$TOP_WORKDIR"; }
trap cleanup EXIT

# common_test_pass/_fail already increment PASSED/FAILED themselves (see lib/common.sh), so these
# wrappers deliberately do NOT increment again -- a second increment would report double the
# assertions actually run.
pass() { common_test_pass "$1"; }
fail() { common_test_fail "$1"; }
info() { common_test_info "$1"; }

# make_repo <state_json> -- builds a scratch git work tree holding specs/state.json plus a copy of
# the CLI and its library at the same relative layout the real source store uses, and echoes the
# path to the copied CLI. The CLI resolves its own repo root with `git rev-parse
# --show-toplevel`, so the copy must live inside the scratch repo for the fixture to be the
# corpus it reads.
make_repo() {
  local state_json="$1" dir
  dir="$(mktemp -d -p "$TOP_WORKDIR")"
  mkdir -p "$dir/specs" "$dir/scripts/lib"
  printf '%s' "$state_json" > "$dir/specs/state.json"
  cp "$CLI_PATH" "$dir/scripts/check-gate-evidence.sh"
  cp "$LIB_PATH" "$dir/scripts/lib/gate-evidence-lib.sh"
  git -C "$dir" init -q 2>/dev/null
  git -C "$dir" config user.email "suite@example.invalid" 2>/dev/null
  git -C "$dir" config user.name "suite" 2>/dev/null
  printf '%s\n' "$dir/scripts/check-gate-evidence.sh"
}

STATE_WITH_FINDINGS='{
  "primary_goals": [
    {"id": "G1", "title": "Met goal", "aim": "a",
     "gate": "The first condition holds.",
     "gate_evidence": [{"clause": "the first condition holds", "check_command": "true"}]},
    {"id": "G2", "title": "Unevidenced goal", "aim": "a",
     "gate": "Something no command settles."},
    {"id": "G3", "title": "Gateless goal", "aim": "a"}
  ],
  "roadmap_milestones": [
    {"id": "M1", "title": "Unmet milestone", "aim": "a",
     "gate": "The second condition holds.",
     "progress": {"status": "active"},
     "batches": [{"task_ids": [1], "description": "member 1"}],
     "gate_evidence": [{"clause": "the second condition holds", "check_command": "exit 7"}]}
  ]
}'

STATE_EMPTY='{"active_projects": []}'

# ─── Contract 1: unconditional exit 0 ──────────────────────────────────────────────────────────
info "=== Contract 1: exit 0 regardless of findings ==="

CLI_FINDINGS="$(make_repo "$STATE_WITH_FINDINGS")"
timeout 120 bash "$CLI_FINDINGS" >/dev/null 2>&1
RC=$?
if [ "$RC" -eq 0 ]; then
  pass "exit posture: a corpus with an unmet AND two undecided entries still exits 0"
else
  fail "exit posture: expected 0 on a corpus with findings -- got $RC"
fi

timeout 120 bash "$CLI_FINDINGS" --json >/dev/null 2>&1
RC=$?
if [ "$RC" -eq 0 ]; then
  pass "exit posture: --json on a corpus with findings exits 0"
else
  fail "exit posture: --json expected 0 -- got $RC"
fi

timeout 120 bash "$CLI_FINDINGS" --quiet >/dev/null 2>&1
RC=$?
if [ "$RC" -eq 0 ]; then
  pass "exit posture: --quiet on a corpus with findings exits 0"
else
  fail "exit posture: --quiet expected 0 -- got $RC"
fi

CLI_EMPTY="$(make_repo "$STATE_EMPTY")"
timeout 120 bash "$CLI_EMPTY" >/dev/null 2>&1
RC=$?
if [ "$RC" -eq 0 ]; then
  pass "exit posture: an empty corpus (no roadmap layers at all) exits 0"
else
  fail "exit posture: expected 0 on an empty corpus -- got $RC"
fi

# An internal failure IS a nonzero exit -- the one case that must not be swallowed, or the
# advisory posture would make a broken checker indistinguishable from a clean one.
timeout 120 bash "$CLI_FINDINGS" --bogus-flag >/dev/null 2>&1
RC=$?
if [ "$RC" -ne 0 ]; then
  pass "exit posture: an unrecognized argument is this script's own failure and exits nonzero ($RC)"
else
  fail "exit posture: an unrecognized argument exited 0 -- an internal failure must not be swallowed"
fi

# ─── Contract 2: stdout carries JSON and nothing else ──────────────────────────────────────────
info "=== Contract 2: the stdout/stderr split ==="

DEFAULT_STDOUT="$(timeout 120 bash "$CLI_FINDINGS" 2>/dev/null)"
if [ -z "$DEFAULT_STDOUT" ]; then
  pass "stdout split: default mode writes nothing to stdout (every diagnostic is on stderr)"
else
  fail "stdout split: default mode polluted stdout with: $DEFAULT_STDOUT"
fi

DEFAULT_STDERR="$(timeout 120 bash "$CLI_FINDINGS" 2>&1 >/dev/null)"
if echo "$DEFAULT_STDERR" | grep -q "met=.*unmet=.*cannot_determine="; then
  pass "stdout split: the summary line is present on stderr"
else
  fail "stdout split: no summary line found on stderr"
fi

JSON_STDOUT="$(timeout 120 bash "$CLI_FINDINGS" --json 2>/dev/null)"
if echo "$JSON_STDOUT" | jq -e . >/dev/null 2>&1; then
  pass "stdout split: --json stdout parses as JSON with nothing else mixed in"
else
  fail "stdout split: --json stdout did not parse as JSON"
fi

JSON_COUNT="$(echo "$JSON_STDOUT" | jq -s 'length' 2>/dev/null)"
if [ "$JSON_COUNT" = "4" ]; then
  pass "stdout split: --json emits one object per entry (4 for 4 entries)"
else
  fail "stdout split: expected 4 JSON objects, got $JSON_COUNT"
fi

REQUIRED_KEYS_OK="$(echo "$JSON_STDOUT" | jq -s -e 'all(.[]; has("id") and has("kind") and has("verdict") and has("reason") and has("probes_run") and has("probes_failed") and has("failing_clauses"))' 2>/dev/null)"
if [ "$REQUIRED_KEYS_OK" = "true" ]; then
  pass "stdout split: every JSON object carries the documented key set"
else
  fail "stdout split: a JSON object is missing a documented key"
fi

# ─── The per-entry lines and the summary line must agree ───────────────────────────────────────
info "=== Summary counts match the per-entry verdicts ==="

SUMMARY_LINE="$(echo "$DEFAULT_STDERR" | grep -o 'met=[0-9]* unmet=[0-9]* cannot_determine=[0-9]*' | head -1)"
S_MET="$(echo "$SUMMARY_LINE" | sed -n 's/.*met=\([0-9]*\).*/\1/p')"
S_UNMET="$(echo "$SUMMARY_LINE" | sed -n 's/.*unmet=\([0-9]*\).*/\1/p')"
S_CANNOT="$(echo "$SUMMARY_LINE" | sed -n 's/.*cannot_determine=\([0-9]*\).*/\1/p')"

J_MET="$(echo "$JSON_STDOUT" | jq -s '[.[] | select(.verdict == "met")] | length' 2>/dev/null)"
J_UNMET="$(echo "$JSON_STDOUT" | jq -s '[.[] | select(.verdict == "unmet")] | length' 2>/dev/null)"
J_CANNOT="$(echo "$JSON_STDOUT" | jq -s '[.[] | select(.verdict == "cannot-determine")] | length' 2>/dev/null)"

if [ "$S_MET" = "$J_MET" ] && [ "$S_UNMET" = "$J_UNMET" ] && [ "$S_CANNOT" = "$J_CANNOT" ]; then
  pass "summary: the human summary counts match the --json verdicts ($S_MET/$S_UNMET/$S_CANNOT)"
else
  fail "summary: human $S_MET/$S_UNMET/$S_CANNOT disagrees with json $J_MET/$J_UNMET/$J_CANNOT"
fi

if [ "$S_MET" = "1" ] && [ "$S_UNMET" = "1" ] && [ "$S_CANNOT" = "2" ]; then
  pass "summary: the fixture's expected census (1 met, 1 unmet, 2 cannot-determine) is reported"
else
  fail "summary: expected 1/1/2 -- got $S_MET/$S_UNMET/$S_CANNOT"
fi

# ─── A cannot-determine never renders as met, in EITHER output mode ────────────────────────────
info "=== A cannot-determine never renders as met ==="

CD_AS_MET="$(echo "$JSON_STDOUT" | jq -s '[.[] | select(.reason != "" and .verdict == "met")] | length' 2>/dev/null)"
if [ "$CD_AS_MET" = "0" ]; then
  pass "no-false-met: no --json object carries both a named reason and a met verdict"
else
  fail "no-false-met: $CD_AS_MET --json object(s) carried a reason alongside met"
fi

VERDICT_VOCAB_OK="$(echo "$JSON_STDOUT" | jq -s -e 'all(.[]; .verdict == "met" or .verdict == "unmet" or .verdict == "cannot-determine")' 2>/dev/null)"
if [ "$VERDICT_VOCAB_OK" = "true" ]; then
  pass "no-false-met: every verdict is inside the closed three-value set"
else
  fail "no-false-met: a verdict outside the closed three-value set was emitted"
fi

CD_REASONED="$(echo "$JSON_STDOUT" | jq -s -e 'all(.[] | select(.verdict == "cannot-determine"); .reason == "no_gate" or .reason == "no_authored_evidence" or .reason == "malformed_evidence")' 2>/dev/null)"
if [ "$CD_REASONED" = "true" ]; then
  pass "no-false-met: every cannot-determine carries one of the three named reasons"
else
  fail "no-false-met: a cannot-determine carried an unnamed or unrecognized reason"
fi

# The human report must not print the word met for an undecided entry either -- the JSON stream
# being correct is not on its own evidence about the prose a reader actually sees.
G2_LINE="$(echo "$DEFAULT_STDERR" | grep '^G2:' || true)"
if echo "$G2_LINE" | grep -q 'cannot-determine (no_authored_evidence)'; then
  pass "no-false-met: the human line for an unevidenced entry reads cannot-determine with its reason"
else
  fail "no-false-met: the human line for G2 was '$G2_LINE'"
fi

G3_LINE="$(echo "$DEFAULT_STDERR" | grep '^G3:' || true)"
if echo "$G3_LINE" | grep -q 'cannot-determine (no_gate)'; then
  pass "no-false-met: the human line for a gateless entry reads cannot-determine (no_gate)"
else
  fail "no-false-met: the human line for G3 was '$G3_LINE'"
fi

# ─── Every verdict line names the probe count it acted on ──────────────────────────────────────
info "=== Probe-count and segment disclosure ==="

LINES_WITH_PROBES=0
LINES_TOTAL=0
while IFS= read -r line; do
  case "$line" in
    G1:*|G2:*|G3:*|M1:*)
      LINES_TOTAL=$((LINES_TOTAL + 1))
      echo "$line" | grep -q 'probe(s) over ~[0-9]* clause segment(s)' && LINES_WITH_PROBES=$((LINES_WITH_PROBES + 1))
      ;;
  esac
done <<< "$DEFAULT_STDERR"

if [ "$LINES_TOTAL" -eq 4 ] && [ "$LINES_WITH_PROBES" -eq 4 ]; then
  pass "disclosure: all 4 verdict lines name both the probe count and the clause-segment count"
else
  fail "disclosure: $LINES_WITH_PROBES of $LINES_TOTAL verdict lines named the probe/segment counts"
fi

if echo "$DEFAULT_STDERR" | grep '^G2:' | grep -q '0 probe(s)'; then
  pass "disclosure: an undecided entry's line shows 0 probes -- a verdict resting on nothing shows it"
else
  fail "disclosure: G2's line did not disclose 0 probes"
fi

if echo "$DEFAULT_STDERR" | grep -q 'failing clause: the second condition holds (exit 7)'; then
  pass "disclosure: an unmet entry names its failing clause and that clause's observed exit code"
else
  fail "disclosure: the unmet entry did not name its failing clause with an exit code"
fi

# ─── --quiet prints the unmet entries and the summary, and suppresses the rest ─────────────────
info "=== --quiet shape ==="

QUIET_STDERR="$(timeout 120 bash "$CLI_FINDINGS" --quiet 2>&1 >/dev/null)"
if echo "$QUIET_STDERR" | grep -q '^M1: unmet'; then
  pass "quiet: the unmet entry is still printed"
else
  fail "quiet: the unmet entry was suppressed"
fi
if ! echo "$QUIET_STDERR" | grep -q '^G2:'; then
  pass "quiet: an undecided entry's own line is suppressed"
else
  fail "quiet: an undecided entry's line leaked into --quiet output"
fi
if echo "$QUIET_STDERR" | grep -q 'met=1 unmet=1 cannot_determine=2'; then
  pass "quiet: the summary line still reports every entry, including the suppressed ones"
else
  fail "quiet: the summary line is missing or miscounted under --quiet"
fi

# ─── --help states the advisory posture and the expected first-landing census ──────────────────
info "=== --help content ==="

HELP_OUT="$(timeout 120 bash "$CLI_FINDINGS" --help 2>/dev/null)"
HELP_RC=$?
if [ "$HELP_RC" -eq 0 ]; then
  pass "help: --help exits 0"
else
  fail "help: --help exited $HELP_RC"
fi
for needle in "ADVISORY, NOT BLOCKING" "cannot-determine" "no_authored_evidence" "EXPECTED CENSUS"; do
  if echo "$HELP_OUT" | grep -q "$needle"; then
    pass "help: --help states '$needle'"
  else
    fail "help: --help does not state '$needle'"
  fi
done

# ─── An empty corpus reports zero entries without inventing a verdict ──────────────────────────
info "=== Empty corpus ==="

EMPTY_STDERR="$(timeout 120 bash "$CLI_EMPTY" 2>&1 >/dev/null)"
if echo "$EMPTY_STDERR" | grep -q 'met=0 unmet=0 cannot_determine=0'; then
  pass "empty: a corpus with no roadmap layers reports 0/0/0 rather than inventing a verdict"
else
  fail "empty: unexpected summary on an empty corpus: $(echo "$EMPTY_STDERR" | tail -2)"
fi

EMPTY_JSON="$(timeout 120 bash "$CLI_EMPTY" --json 2>/dev/null)"
if [ -z "$EMPTY_JSON" ]; then
  pass "empty: --json emits no objects for an empty corpus, and no stray prose"
else
  fail "empty: --json emitted '$EMPTY_JSON' for an empty corpus"
fi

echo
echo "========================================"
echo "test-check-gate-evidence.sh Summary"
echo "========================================"
echo "Passed: $PASSED"
echo "Failed: $FAILED"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
