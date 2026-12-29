#!/usr/bin/env bash
# test-gate-evidence-lib.sh - Regression suite for scripts/lib/gate-evidence-lib.sh: the entry
# reader, the element validator, the bounded probe runner, and the three-state verdict producer.
#
# Follows this directory's house convention: common_test_pass/_fail/_info from lib/common.sh,
# PASSED/FAILED counters, a mktemp -d workdir with a trap EXIT cleanup. No git repository is
# needed -- every case is a scratch state.json fixture read directly by the library's functions.
#
# Fixture entities are referred to as "member N" throughout (never "task N"): these are synthetic
# primary_goals/roadmap_milestones rows, unrelated to this repository's own task-management
# numbering.
#
# The load-bearing assertion of the whole suite: a cannot-determine never renders as met. Every
# undecided fixture below asserts the verdict string directly, and the timeout fixture asserts
# that a probe which did not demonstrably succeed reports unmet naming exit 124 rather than
# passing silently.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED (or a required file is missing,
# reported loudly rather than silently skipped).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
SRC_SCRIPTS_DIR="$SCRIPT_DIR/.."

PASSED=0
FAILED=0

LIB_PATH="$SRC_SCRIPTS_DIR/lib/gate-evidence-lib.sh"
if [ ! -f "$LIB_PATH" ]; then
  echo "ERROR: test-gate-evidence-lib.sh cannot run -- missing required file: $LIB_PATH" >&2
  exit 1
fi
if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: test-gate-evidence-lib.sh cannot run -- missing required tool: jq" >&2
  exit 1
fi
if ! command -v timeout >/dev/null 2>&1; then
  echo "ERROR: test-gate-evidence-lib.sh cannot run -- missing required tool: timeout" >&2
  exit 1
fi

# shellcheck disable=SC1090
source "$LIB_PATH"

TOP_WORKDIR="$(mktemp -d)"
cleanup() { [ -n "${TOP_WORKDIR:-}" ] && [ -d "$TOP_WORKDIR" ] && rm -rf "$TOP_WORKDIR"; }
trap cleanup EXIT

# common_test_pass/_fail already increment PASSED/FAILED themselves (see lib/common.sh), so these
# wrappers deliberately do NOT increment again -- a second increment here would report double the
# assertions actually run. A suite whose subject is honest reporting does not inflate its own count.
pass() { common_test_pass "$1"; }
fail() { common_test_fail "$1"; }
info() { common_test_info "$1"; }

# write_state <state_json> -- writes one scratch state.json under a fresh case directory and
# echoes its path.
write_state() {
  local state_json="$1" dir
  dir="$(mktemp -d -p "$TOP_WORKDIR")"
  printf '%s' "$state_json" > "$dir/state.json"
  printf '%s\n' "$dir/state.json"
}

# eval_entry <state_file> <id> -- resolves the entry with <id> from <state_file> and evaluates it,
# leaving the GATE_EVIDENCE_* result variables set. Returns 1 if no such entry exists, so a
# fixture typo fails loudly rather than asserting against a stale verdict.
eval_entry() {
  local state_file="$1" want_id="$2" entries entry
  entries="$(gate_evidence_entries "$state_file")"
  entry="$(echo "$entries" | jq -c --arg i "$want_id" '.[] | select(.id == $i)' 2>/dev/null | head -1)"
  if [ -z "$entry" ]; then
    return 1
  fi
  gate_evidence_evaluate "$TOP_WORKDIR" "$state_file" "$entry" 2>/dev/null
  return 0
}

# ─── Fixture 1: a met gate ─────────────────────────────────────────────────────────────────────
info "=== Fixture 1: a met gate ==="

STATE_MET="$(write_state '{
  "primary_goals": [
    {"id": "G1", "title": "Met goal", "aim": "a",
     "gate": "The first condition holds and the second condition holds.",
     "gate_evidence": [
       {"clause": "the first condition holds", "check_command": "true"},
       {"clause": "the second condition holds", "check_command": "exit 0"}
     ]}
  ]
}')"

if eval_entry "$STATE_MET" "G1"; then
  if [ "$GATE_EVIDENCE_VERDICT" = "met" ] && [ -z "$GATE_EVIDENCE_REASON" ] \
     && [ "$GATE_EVIDENCE_PROBES_RUN" -eq 2 ] && [ "$GATE_EVIDENCE_PROBES_FAILED" -eq 0 ]; then
    pass "fixture 1: all probes exit 0 -> met, no reason, 2 probes run, 0 failed"
  else
    fail "fixture 1: expected met/''/2/0 -- got $GATE_EVIDENCE_VERDICT/'$GATE_EVIDENCE_REASON'/$GATE_EVIDENCE_PROBES_RUN/$GATE_EVIDENCE_PROBES_FAILED"
  fi
  if [ -z "$GATE_EVIDENCE_FAILING_CLAUSES" ]; then
    pass "fixture 1: met carries no failing clause"
  else
    fail "fixture 1: met carried a failing clause: $GATE_EVIDENCE_FAILING_CLAUSES"
  fi
else
  fail "fixture 1: entry G1 not found in fixture"
fi

# ─── Fixture 2: an unmet gate on an all-batches-done milestone ─────────────────────────────────
# The case the whole task exists for: every declared member is terminal, so derived done-ness
# reads this milestone as complete, yet the gate names a condition no member established. The
# verdict must be unmet, and it must be unmet BECAUSE of the probe, not because of member state --
# the library never reads active_projects at all.
info "=== Fixture 2: unmet gate on an all-batches-done milestone ==="

STATE_UNMET="$(write_state '{
  "active_projects": [
    {"number": 1, "status": "completed"},
    {"number": 2, "status": "completed"}
  ],
  "roadmap_milestones": [
    {"id": "M1", "title": "All members done", "aim": "a",
     "gate": "The advisory surface is wired and reports a verdict per entry.",
     "progress": {"status": "active"},
     "batches": [{"task_ids": [1, 2], "description": "member 1 and member 2"}],
     "gate_evidence": [
       {"clause": "the advisory surface is wired", "check_command": "true"},
       {"clause": "reports a verdict per entry", "check_command": "exit 3"}
     ]}
  ]
}')"

if eval_entry "$STATE_UNMET" "M1"; then
  if [ "$GATE_EVIDENCE_VERDICT" = "unmet" ] && [ "$GATE_EVIDENCE_PROBES_RUN" -eq 2 ] \
     && [ "$GATE_EVIDENCE_PROBES_FAILED" -eq 1 ]; then
    pass "fixture 2: all members done but one probe fails -> unmet, 2 run, 1 failed"
  else
    fail "fixture 2: expected unmet/2/1 -- got $GATE_EVIDENCE_VERDICT/$GATE_EVIDENCE_PROBES_RUN/$GATE_EVIDENCE_PROBES_FAILED"
  fi
  if echo "$GATE_EVIDENCE_FAILING_CLAUSES" | grep -q 'reports a verdict per entry (exit 3)'; then
    pass "fixture 2: the failing clause is named with its observed exit code"
  else
    fail "fixture 2: failing clause not named with exit code -- got '$GATE_EVIDENCE_FAILING_CLAUSES'"
  fi
  if [ "$GATE_EVIDENCE_VERDICT" != "met" ]; then
    pass "fixture 2: a milestone whose batches are all done does not render met on count alone"
  else
    fail "fixture 2: derived done-ness leaked into the verdict"
  fi
else
  fail "fixture 2: entry M1 not found in fixture"
fi

# ─── Fixture 3: a gate naming no checkable condition ───────────────────────────────────────────
# The honest-inability case. A gate whose prose names nothing a command can settle is left
# unevidenced by its author, and must report cannot-determine with a named reason -- never a pass.
info "=== Fixture 3: a gate naming no checkable condition ==="

STATE_NOEV="$(write_state '{
  "roadmap_milestones": [
    {"id": "M2", "title": "Unevidenceable", "aim": "a",
     "gate": "The system feels coherent to a reader approaching it for the first time.",
     "progress": {"status": "active"},
     "batches": [{"task_ids": [5], "description": "member 5"}]}
  ]
}')"

if eval_entry "$STATE_NOEV" "M2"; then
  if [ "$GATE_EVIDENCE_VERDICT" = "cannot-determine" ] \
     && [ "$GATE_EVIDENCE_REASON" = "no_authored_evidence" ]; then
    pass "fixture 3: gate with no authored evidence -> cannot-determine/no_authored_evidence"
  else
    fail "fixture 3: expected cannot-determine/no_authored_evidence -- got $GATE_EVIDENCE_VERDICT/$GATE_EVIDENCE_REASON"
  fi
  if [ "$GATE_EVIDENCE_PROBES_RUN" -eq 0 ] && [ "$GATE_EVIDENCE_VERDICT" != "met" ]; then
    pass "fixture 3: a verdict resting on zero probes is not met"
  else
    fail "fixture 3: zero-probe entry reported $GATE_EVIDENCE_VERDICT with $GATE_EVIDENCE_PROBES_RUN probes"
  fi
else
  fail "fixture 3: entry M2 not found in fixture"
fi

# ─── Fixture 4: a goal with no milestones ──────────────────────────────────────────────────────
# Two sub-cases, because "no milestones" alone does not decide the verdict: a goal with no
# milestones but a gate AND evidence is still decidable, while a goal with neither gate nor
# members cannot be checked at all.
info "=== Fixture 4: a goal with no milestones ==="

STATE_NOMS="$(write_state '{
  "primary_goals": [
    {"id": "G2", "title": "Gateless memberless", "aim": "a"},
    {"id": "G3", "title": "Memberless but evidenced", "aim": "a",
     "gate": "The library is syntactically valid.",
     "gate_evidence": [{"clause": "the library is syntactically valid", "check_command": "true"}]},
    "a bare string goal entry, which declares no id and no gate"
  ]
}')"

if eval_entry "$STATE_NOMS" "G2"; then
  if [ "$GATE_EVIDENCE_VERDICT" = "cannot-determine" ] && [ "$GATE_EVIDENCE_REASON" = "no_gate" ]; then
    pass "fixture 4a: goal with no gate and no milestones -> cannot-determine/no_gate"
  else
    fail "fixture 4a: expected cannot-determine/no_gate -- got $GATE_EVIDENCE_VERDICT/$GATE_EVIDENCE_REASON"
  fi
else
  fail "fixture 4a: entry G2 not found in fixture"
fi

if eval_entry "$STATE_NOMS" "G3"; then
  if [ "$GATE_EVIDENCE_VERDICT" = "met" ]; then
    pass "fixture 4b: membership is irrelevant to the verdict -- an evidenced memberless goal decides"
  else
    fail "fixture 4b: expected met -- got $GATE_EVIDENCE_VERDICT/$GATE_EVIDENCE_REASON"
  fi
else
  fail "fixture 4b: entry G3 not found in fixture"
fi

ENTRY_COUNT="$(gate_evidence_entries "$STATE_NOMS" | jq 'length' 2>/dev/null)"
if [ "$ENTRY_COUNT" = "2" ]; then
  pass "fixture 4c: a bare-string primary_goals item is skipped, not read as an entry"
else
  fail "fixture 4c: expected 2 addressable entries, got $ENTRY_COUNT"
fi

# ─── Fixture 5: a closed milestone with zero batches but authored evidence ─────────────────────
# The case every member-derived alternative could not serve. The roadmap closing convention drops
# a closed milestone's completed member ids, so this entry declares no members at all -- yet
# because its evidence lives on the same object as its gate, it still returns a real verdict.
info "=== Fixture 5: closed milestone, zero batches, authored evidence ==="

STATE_CLOSED="$(write_state '{
  "roadmap_milestones": [
    {"id": "M3", "title": "Closed and emptied", "aim": "a",
     "gate": "The generator is green from the deployed tree.",
     "progress": {"status": "closed", "closed": "2026-01-15"},
     "batches": [],
     "gate_evidence": [{"clause": "the generator is green", "check_command": "true"}]}
  ]
}')"

if eval_entry "$STATE_CLOSED" "M3"; then
  if [ "$GATE_EVIDENCE_VERDICT" = "met" ] && [ "$GATE_EVIDENCE_PROBES_RUN" -eq 1 ]; then
    pass "fixture 5: evidence survives closing -- zero declared members still yields a real verdict"
  else
    fail "fixture 5: expected met with 1 probe -- got $GATE_EVIDENCE_VERDICT/$GATE_EVIDENCE_REASON/$GATE_EVIDENCE_PROBES_RUN"
  fi
  if [ "$GATE_EVIDENCE_VERDICT" != "cannot-determine" ]; then
    pass "fixture 5: a closed-and-emptied entry does not degrade to undecidable"
  else
    fail "fixture 5: closed-and-emptied entry degraded to cannot-determine"
  fi
else
  fail "fixture 5: entry M3 not found in fixture"
fi

# ─── Fixture 6: a probe that times out ─────────────────────────────────────────────────────────
# The bound is lowered for this one case so the suite stays fast; the code path exercised is the
# library's own, unmodified. A timeout is a LOUD unmet naming exit 124, never a silent pass: the
# probe did not demonstrably succeed, so it must not be reported as success.
info "=== Fixture 6: a probe that times out ==="

STATE_TIMEOUT="$(write_state '{
  "roadmap_milestones": [
    {"id": "M4", "title": "Slow probe", "aim": "a",
     "gate": "The slow condition holds.",
     "progress": {"status": "active"},
     "batches": [],
     "gate_evidence": [{"clause": "the slow condition holds", "check_command": "sleep 10"}]}
  ]
}')"

SAVED_BOUND="$GATE_EVIDENCE_TIMEOUT_SECONDS"
GATE_EVIDENCE_TIMEOUT_SECONDS=1
if eval_entry "$STATE_TIMEOUT" "M4"; then
  # A timeout is a WARNING, not a gate failure: it says the probe did not finish, which is never
  # evidence the clause is false. So the verdict is cannot-determine/probe_timed_out, the failure
  # count stays 0, and the clause is rostered apart from genuine failures.
  if [ "$GATE_EVIDENCE_VERDICT" = "cannot-determine" ] \
     && [ "$GATE_EVIDENCE_REASON" = "probe_timed_out" ] \
     && [ "$GATE_EVIDENCE_PROBES_FAILED" -eq 0 ] \
     && [ "$GATE_EVIDENCE_PROBES_TIMED_OUT" -eq 1 ]; then
    pass "fixture 6: a timed-out probe -> cannot-determine/probe_timed_out, 0 failed, 1 timed out"
  else
    fail "fixture 6: expected cannot-determine/probe_timed_out with 0 failed and 1 timed out -- got $GATE_EVIDENCE_VERDICT/$GATE_EVIDENCE_REASON, failed=$GATE_EVIDENCE_PROBES_FAILED, timed_out=$GATE_EVIDENCE_PROBES_TIMED_OUT"
  fi
  if [ -z "$GATE_EVIDENCE_FAILING_CLAUSES" ]; then
    pass "fixture 6: a timeout never joins the failing-clause roster"
  else
    fail "fixture 6: timeout leaked into failing clauses -- got '$GATE_EVIDENCE_FAILING_CLAUSES'"
  fi
  if echo "$GATE_EVIDENCE_TIMED_OUT_CLAUSES" | grep -q 'exit 124'; then
    pass "fixture 6: the timeout names exit 124"
  else
    fail "fixture 6: timeout did not name exit 124 -- got '$GATE_EVIDENCE_TIMED_OUT_CLAUSES'"
  fi
  if echo "$GATE_EVIDENCE_TIMED_OUT_CLAUSES" | grep -q "timed out after ${GATE_EVIDENCE_TIMEOUT_SECONDS}s"; then
    pass "fixture 6: the timeout names the bound it exceeded"
  else
    fail "fixture 6: timeout did not name the bound -- got '$GATE_EVIDENCE_TIMED_OUT_CLAUSES'"
  fi
  if [ "$GATE_EVIDENCE_VERDICT" != "met" ]; then
    pass "fixture 6: a probe that did not demonstrably succeed is never met"
  else
    fail "fixture 6: a timed-out probe rendered met"
  fi
else
  fail "fixture 6: entry M4 not found in fixture"
fi
GATE_EVIDENCE_TIMEOUT_SECONDS="$SAVED_BOUND"

# ─── Fixture 7: malformed evidence, the third named reason ─────────────────────────────────────
# Distinguishable from fixture 3 by design: something WAS declared and all of it was dropped,
# which is an authoring error worth naming separately from "nothing was authored".
info "=== Fixture 7: malformed evidence ==="

STATE_MALFORMED="$(write_state '{
  "roadmap_milestones": [
    {"id": "M5", "title": "Malformed", "aim": "a",
     "gate": "Something checkable.",
     "progress": {"status": "active"},
     "batches": [],
     "gate_evidence": [
       {"clause": "", "check_command": "true"},
       {"clause": "missing its command"},
       {"check_command": "true"},
       "not an object at all"
     ]},
    {"id": "M6", "title": "Partly malformed", "aim": "a",
     "gate": "Something checkable.",
     "progress": {"status": "active"},
     "batches": [],
     "gate_evidence": [
       {"clause": "", "check_command": "true"},
       {"clause": "the good one", "check_command": "true"}
     ]}
  ]
}')"

if eval_entry "$STATE_MALFORMED" "M5"; then
  if [ "$GATE_EVIDENCE_VERDICT" = "cannot-determine" ] \
     && [ "$GATE_EVIDENCE_REASON" = "malformed_evidence" ]; then
    pass "fixture 7a: every element dropped -> cannot-determine/malformed_evidence"
  else
    fail "fixture 7a: expected cannot-determine/malformed_evidence -- got $GATE_EVIDENCE_VERDICT/$GATE_EVIDENCE_REASON"
  fi
  if [ "$GATE_EVIDENCE_PROBES_RUN" -eq 0 ]; then
    pass "fixture 7a: no probe runs when every element is malformed"
  else
    fail "fixture 7a: ran $GATE_EVIDENCE_PROBES_RUN probes over malformed elements"
  fi
else
  fail "fixture 7a: entry M5 not found in fixture"
fi

if eval_entry "$STATE_MALFORMED" "M6"; then
  if [ "$GATE_EVIDENCE_VERDICT" = "met" ] && [ "$GATE_EVIDENCE_PROBES_RUN" -eq 1 ]; then
    pass "fixture 7b: one malformed element is dropped without aborting the surviving probe"
  else
    fail "fixture 7b: expected met with 1 probe -- got $GATE_EVIDENCE_VERDICT/$GATE_EVIDENCE_PROBES_RUN"
  fi
else
  fail "fixture 7b: entry M6 not found in fixture"
fi

MALFORMED_WARN="$(gate_evidence_validate "$(gate_evidence_entries "$STATE_MALFORMED" | jq -c '.[0]')" "M5" 2>&1 >/dev/null)"
if echo "$MALFORMED_WARN" | grep -q "WARNING: gate-evidence-lib.sh: dropping malformed gate_evidence element"; then
  pass "fixture 7c: each dropped element emits one named WARNING on stderr"
else
  fail "fixture 7c: no named warning on stderr for a dropped element"
fi

# ─── Structural guarantee: no undecided state can render met ───────────────────────────────────
info "=== Structural guarantee: cannot-determine never renders met ==="

NO_MET_FOR_UNDECIDED=1
for FX in "$STATE_NOEV:M2" "$STATE_NOMS:G2" "$STATE_MALFORMED:M5"; do
  F_STATE="${FX%%:*}"
  F_ID="${FX##*:}"
  if eval_entry "$F_STATE" "$F_ID"; then
    if [ "$GATE_EVIDENCE_VERDICT" = "met" ]; then
      NO_MET_FOR_UNDECIDED=0
      fail "structural: undecided entry $F_ID rendered met"
    fi
    case "$GATE_EVIDENCE_VERDICT" in
      met|unmet|cannot-determine) ;;
      *)
        NO_MET_FOR_UNDECIDED=0
        fail "structural: entry $F_ID produced a verdict outside the closed three-value set: '$GATE_EVIDENCE_VERDICT'"
        ;;
    esac
    if [ "$GATE_EVIDENCE_VERDICT" = "cannot-determine" ] && [ -z "$GATE_EVIDENCE_REASON" ]; then
      NO_MET_FOR_UNDECIDED=0
      fail "structural: entry $F_ID reported cannot-determine with no named reason"
    fi
  fi
done
if [ "$NO_MET_FOR_UNDECIDED" -eq 1 ]; then
  pass "structural: every undecided entry reports cannot-determine with a named reason, never met"
fi

# ─── Absence handling: a missing or unparseable state file degrades, never terminates ──────────
info "=== Absence handling ==="

MISSING_OUT="$(gate_evidence_entries "$TOP_WORKDIR/does-not-exist.json" 2>/dev/null)"
if [ "$MISSING_OUT" = "[]" ]; then
  pass "absence: a missing state file yields [] rather than a terminated caller"
else
  fail "absence: missing state file yielded '$MISSING_OUT'"
fi

BAD_STATE="$(write_state '{ this is not json')"
BAD_OUT="$(gate_evidence_entries "$BAD_STATE" 2>/dev/null)"
if [ "$BAD_OUT" = "[]" ]; then
  pass "absence: an unparseable state file yields [] rather than a terminated caller"
else
  fail "absence: unparseable state file yielded '$BAD_OUT'"
fi

EMPTY_STATE="$(write_state '{"active_projects": []}')"
EMPTY_OUT="$(gate_evidence_entries "$EMPTY_STATE" 2>/dev/null)"
if [ "$EMPTY_OUT" = "[]" ]; then
  pass "absence: a state file with no roadmap layers yields [] with no probe executed"
else
  fail "absence: layerless state file yielded '$EMPTY_OUT'"
fi

# ─── Disclosure helper: counts, never decides ──────────────────────────────────────────────────
info "=== Disclosure helper ==="

SEG_MULTI="$(gate_evidence_clause_segments "A second regenerate is byte-identical and the roadmap suites pass from the deployed tree.")"
SEG_ONE="$(gate_evidence_clause_segments "The generator is green.")"
SEG_NONE="$(gate_evidence_clause_segments "")"

if [ "$SEG_MULTI" -gt "$SEG_ONE" ]; then
  pass "disclosure: a multi-clause gate counts more segments than a single-clause one ($SEG_MULTI > $SEG_ONE)"
else
  fail "disclosure: multi-clause gate counted $SEG_MULTI, single-clause counted $SEG_ONE"
fi
if [ "$SEG_NONE" -eq 0 ]; then
  pass "disclosure: an empty gate counts 0 segments"
else
  fail "disclosure: empty gate counted $SEG_NONE"
fi

# The disclosure count must not influence the verdict. Same evidence, two gates of very different
# segment counts: both must report met.
STATE_SEG="$(write_state '{
  "roadmap_milestones": [
    {"id": "M7", "title": "Terse gate", "aim": "a",
     "gate": "Green.", "progress": {"status": "active"}, "batches": [],
     "gate_evidence": [{"clause": "green", "check_command": "true"}]},
    {"id": "M8", "title": "Elaborate gate", "aim": "a",
     "gate": "The first thing holds, the second thing holds, and the third thing holds; the fourth thing holds too.",
     "progress": {"status": "active"}, "batches": [],
     "gate_evidence": [{"clause": "everything holds", "check_command": "true"}]}
  ]
}')"

SEG_VERDICTS_OK=1
for F_ID in M7 M8; do
  if eval_entry "$STATE_SEG" "$F_ID"; then
    if [ "$GATE_EVIDENCE_VERDICT" != "met" ]; then
      SEG_VERDICTS_OK=0
      fail "disclosure: entry $F_ID reported $GATE_EVIDENCE_VERDICT -- segment count changed a verdict"
    fi
  else
    SEG_VERDICTS_OK=0
    fail "disclosure: entry $F_ID not found in fixture"
  fi
done
if [ "$SEG_VERDICTS_OK" -eq 1 ]; then
  pass "disclosure: one probe over a 1-segment gate and over a 4-segment gate both report met -- the count decides nothing"
fi

# ─── Declared bounds are named constants, not magic numbers ────────────────────────────────────
info "=== Declared bounds ==="

if [ -n "${GATE_EVIDENCE_TIMEOUT_SECONDS:-}" ] && [ "$GATE_EVIDENCE_TIMEOUT_SECONDS" -gt 0 ]; then
  pass "bounds: GATE_EVIDENCE_TIMEOUT_SECONDS is declared and positive ($GATE_EVIDENCE_TIMEOUT_SECONDS)"
else
  fail "bounds: GATE_EVIDENCE_TIMEOUT_SECONDS is unset or non-positive"
fi
if [ "${GATE_EVIDENCE_MAX_ITEMS:-0}" -eq 12 ]; then
  pass "bounds: GATE_EVIDENCE_MAX_ITEMS matches the schema's declared maxItems (12)"
else
  fail "bounds: GATE_EVIDENCE_MAX_ITEMS is ${GATE_EVIDENCE_MAX_ITEMS:-<unset>}, schema declares 12"
fi

echo
echo "========================================"
echo "test-gate-evidence-lib.sh Summary"
echo "========================================"
echo "Passed: $PASSED"
echo "Failed: $FAILED"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
