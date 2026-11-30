#!/usr/bin/env bash
# test-stall-reprompt-wiring.sh - Producer/consumer wiring regression suite for the
# stall_suspected signal and its re-prompt relay.
#
# The defect this suite guards against is a distinct class from every other suite in this
# directory: a signal that is computed, emitted in both output arms, unit-tested at the
# producer, and documented as a loop obligation -- yet has NO CONSUMER. Every existing test
# (test-orchestrate-cycle-postflight.sh's S1-S4 assertions among them) exercises the PRODUCER
# (orchestrate-cycle-postflight.sh) in isolation; none of them can catch the consumer silently
# disappearing from skill-orchestrate/SKILL.md, because none of them read SKILL.md at all. This
# suite is purely static (grep-based) over the real prose/shell-block files -- it does not drive
# either script end-to-end (that is test-orchestrate-cycle-postflight.sh's and
# test-handoff-dispatch-identity.sh's job), it only asserts that the wiring between producer and
# consumer still exists in both directions.
#
# Overridable target (for the negative-control verification this suite's own authoring required,
# and for any future re-verification): set SKILL_MD_PATH / STATE_MACHINE_DOC_PATH /
# POSTFLIGHT_SCRIPT_PATH to point at a scratch copy instead of the real file. Defaults to the
# real source-store paths. See the bottom of this file for the authoring-time negative-control
# note (not re-run automatically every invocation, per the precedent in
# test-handoff-dispatch-identity.sh's own "Negative-control note (not automated)").
#
# Exit codes: 0 -- all assertions PASS; 1 -- at least one assertion FAILED; 2 -- environment
# error (a required file does not exist).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
CORE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

SKILL_MD_PATH="${SKILL_MD_PATH:-$CORE_DIR/../skills/skill-orchestrate/SKILL.md}"
STATE_MACHINE_DOC_PATH="${STATE_MACHINE_DOC_PATH:-$CORE_DIR/../docs/architecture/orchestrate-state-machine.md}"
POSTFLIGHT_SCRIPT_PATH="${POSTFLIGHT_SCRIPT_PATH:-$CORE_DIR/orchestrate-cycle-postflight.sh}"

PASSED=0
FAILED=0

require_file() {
  if [ ! -f "$1" ]; then
    echo "ERROR: expected $1" >&2
    exit 2
  fi
}

require_file "$SKILL_MD_PATH"
require_file "$STATE_MACHINE_DOC_PATH"
require_file "$POSTFLIGHT_SCRIPT_PATH"

# Extract the region between "### Move 3: Postflight" and "### Move 4: Branch" so the
# relay-siting assertions below can be scoped to the right half of the file without re-deriving
# the heading pair in every assertion.
move3_region() { awk '/^### Move 3: Postflight/{flag=1; next} /^### Move 4: Branch/{flag=0} flag' "$SKILL_MD_PATH"; }
move4_region() { awk '/^### Move 4: Branch/{flag=1} flag' "$SKILL_MD_PATH"; }

# ── Assertion 1: producer/consumer pairing, both directions ────────────────────────────────────
# At minimum, stall_suspected (the field that was dead) must be both emitted by the producer and
# read by the consumer. A full bidirectional scan of every postflight output-contract field
# against SKILL.md is deliberately NOT attempted here -- several fields (status, persisted_status,
# verdict, halt, infra_exempt_cycle, report_missing) are already known-wired and asserted
# elsewhere; this suite's job is the ONE field class that escaped every existing test, not a
# general-purpose schema linter.
if grep -q "stall_suspected" "$POSTFLIGHT_SCRIPT_PATH"; then
  common_test_pass "producer: orchestrate-cycle-postflight.sh still emits stall_suspected"
else
  common_test_fail "producer: orchestrate-cycle-postflight.sh no longer emits stall_suspected"
fi

if grep -q "stall_suspected" "$SKILL_MD_PATH"; then
  common_test_pass "consumer: skill-orchestrate/SKILL.md reads stall_suspected (this is the assertion that was previously impossible to write, because it was previously false)"
else
  common_test_fail "consumer: skill-orchestrate/SKILL.md does not read stall_suspected -- the signal is dead again"
fi

# Same producer/consumer pairing for stranded_suspected, the heartbeat-based strand signal that
# feeds the SAME relay -- see "The Strand Variant: stranded_suspected" in
# orchestrate-state-machine.md for the full contract.
if grep -q "stranded_suspected" "$POSTFLIGHT_SCRIPT_PATH"; then
  common_test_pass "producer: orchestrate-cycle-postflight.sh emits stranded_suspected"
else
  common_test_fail "producer: orchestrate-cycle-postflight.sh does not emit stranded_suspected"
fi

if grep -q "stranded_suspected" "$SKILL_MD_PATH"; then
  common_test_pass "consumer: skill-orchestrate/SKILL.md reads stranded_suspected"
else
  common_test_fail "consumer: skill-orchestrate/SKILL.md does not read stranded_suspected -- the signal has no consumer"
fi

# ── Assertion 2: the suppression guard exists ───────────────────────────────────────────────────
# Move 3's failed_tasks append on a failed verdict must be conditioned on stall_suspected (or on
# stall_reprompted, for the one-re-prompt-already-spent case) -- not an unconditional append.
if move3_region | grep -q "stall_suspected" && move3_region | grep -q "stall_reprompted"; then
  common_test_pass "suppression guard: Move 3 region references both stall_suspected and stall_reprompted"
else
  common_test_fail "suppression guard: Move 3 region is missing a reference to stall_suspected and/or stall_reprompted"
fi

if move3_region | grep -qE '\.stall_reprompted\b'; then
  common_test_pass "suppression guard: Move 3 region keys its guard on a stall_reprompted lookup, not stall_suspected alone"
else
  common_test_fail "suppression guard: Move 3 region does not appear to key its guard on stall_reprompted"
fi

# The re-prompt predicate itself must reference BOTH signals -- not stall_suspected alone -- so
# a stranded (zero-commit) dispatch actually reaches the relay.
if move3_region | grep -q "stranded_suspected"; then
  common_test_pass "suppression guard: Move 3 region references stranded_suspected"
else
  common_test_fail "suppression guard: Move 3 region does not reference stranded_suspected -- the new signal is computed but never consumed"
fi

if move3_region | grep -qE '\$susp\s+or\s+\$strand|susp.*strand|strand.*susp'; then
  common_test_pass "re-prompt predicate: Move 3 region ORs the two signals into one predicate (never a separate, second re-prompt path)"
else
  common_test_fail "re-prompt predicate: Move 3 region does not appear to OR stall_suspected and stranded_suspected together"
fi

# ── Assertion 3: relay siting (writer in Move 3, reader in Move 4, no Agent call in Move 3) ────
if move3_region | grep -q "pending_stall_reprompt"; then
  common_test_pass "relay siting: Move 3 region writes pending_stall_reprompt"
else
  common_test_fail "relay siting: Move 3 region does not write pending_stall_reprompt"
fi

if move4_region | grep -q "pending_stall_reprompt"; then
  common_test_pass "relay siting: Move 4 region reads pending_stall_reprompt"
else
  common_test_fail "relay siting: Move 4 region does not read pending_stall_reprompt"
fi

if move3_region | grep -qiE '^\s*#\s*agent tool|agent\(|AskUserQuestion\('; then
  common_test_fail "relay siting: Move 3 region appears to contain an Agent-tool call -- this crosses the Postflight Boundary"
else
  common_test_pass "relay siting: Move 3 region contains no Agent-tool call"
fi

# ── Assertion 4: the three new mt_state_file fields are documented ─────────────────────────────
for field in pending_stall_reprompt stall_reprompted stall_ledger; do
  if grep -q "$field" "$STATE_MACHINE_DOC_PATH"; then
    common_test_pass "mt_state_file field reference: $field is documented in orchestrate-state-machine.md"
  else
    common_test_fail "mt_state_file field reference: $field is MISSING from orchestrate-state-machine.md"
  fi
done

# ── Assertion 5: stranded_suspected and its ledger-entry signal field are documented ────────────
if grep -q "stranded_suspected" "$STATE_MACHINE_DOC_PATH"; then
  common_test_pass "state-machine doc: stranded_suspected is documented in orchestrate-state-machine.md"
else
  common_test_fail "state-machine doc: stranded_suspected is MISSING from orchestrate-state-machine.md"
fi

if grep -qE '"signal"' "$STATE_MACHINE_DOC_PATH"; then
  common_test_pass "mt_state_file field reference: the ledger entries' own signal field is documented"
else
  common_test_fail "mt_state_file field reference: the ledger entries' signal field is MISSING from orchestrate-state-machine.md"
fi

if grep -q "dispatch-strand-probe.sh" "$STATE_MACHINE_DOC_PATH"; then
  common_test_pass "state-machine doc: dispatch-strand-probe.sh is named as the mechanical form of the liveness-probe guidance"
else
  common_test_fail "state-machine doc: dispatch-strand-probe.sh is not named in orchestrate-state-machine.md"
fi

# ── Assertion 5b: the two new signals (idle_notice_observed, outer_bound_reached) are both
# documented -- the same dead-documentation guard the field assertions above provide.
if grep -q "idle_notice_observed" "$STATE_MACHINE_DOC_PATH" && grep -q "outer_bound_reached" "$STATE_MACHINE_DOC_PATH"; then
  common_test_pass "state-machine doc: idle_notice_observed and outer_bound_reached are both documented in orchestrate-state-machine.md"
else
  common_test_fail "state-machine doc: idle_notice_observed and/or outer_bound_reached is MISSING from orchestrate-state-machine.md"
fi

# ── Assertion 6: end-to-end routing proof -- the lead's OWN jq program, re-extracted from
# SKILL.md at run time (never hand-transcribed, so this suite cannot drift from the real
# predicate), evaluated directly against a fixture mt_state_file. Proves the no-failure-charge
# property mechanically rather than by inspection: a first-occurrence strand lands in
# pending_stall_reprompt[] and is ABSENT from failed_tasks; a second occurrence at the same
# dispatch_seq, with stall_reprompted[] already carrying that key, DOES charge failed_tasks.
# A test that only passes once a failure is recorded would have reproduced the current
# behaviour, not the fix -- this is why both passes are asserted, not just the first.
common_test_info "=== End-to-end routing proof (re-extracted jq program) ==="

jq_program="$(sed -n "/^      'def reprompted:/,/^       else \.failed_tasks/p" "$SKILL_MD_PATH" \
  | sed "1s/^      '//" | sed "\$s/ end' \\\\\$/ end/")"

# ── Assertion 6a: the alert fold-in discriminates on .verdict (never a verdict-blind match) ────
if move3_region | grep -qE '\.verdict'; then
  common_test_pass "discrimination anchor: Move 3 region discriminates the alert row on .verdict"
else
  common_test_fail "discrimination anchor: Move 3 region does not appear to read .verdict -- the alert fold-in may have regressed to a verdict-blind match"
fi

if [ -z "$jq_program" ]; then
  common_test_fail "end-to-end routing proof: could not extract the Move 3 jq program from SKILL.md -- skipping the mechanical proof"
else
  MT_TMP="$(mktemp)"
  trap 'rm -f "$MT_TMP"' EXIT

  # Pass 1: first-occurrence strand (stranded_suspected=true, stall_suspected=false), no prior
  # stall_reprompted entry for this dispatch_seq.
  echo '{"pending_stall_reprompt":[],"stall_ledger":[],"failed_tasks":[],"stall_reprompted":[]}' > "$MT_TMP"
  jq --argjson tn 999 --argjson ds 7 --arg ph "implement" --arg ag "general-implementation-agent" \
    --argjson c 1 --argjson susp false --argjson strand true --arg extra_signals "" \
    "$jq_program" "$MT_TMP" > "${MT_TMP}.out" 2>"${MT_TMP}.err"
  jq_rc=$?
  if [ "$jq_rc" -eq 0 ] && [ -s "${MT_TMP}.out" ]; then
    mv "${MT_TMP}.out" "$MT_TMP"
    in_pending=$(jq -r '.pending_stall_reprompt | any(.task == 999 and .dispatch_seq == 7)' "$MT_TMP")
    in_failed=$(jq -r '.failed_tasks | any(. == 999)' "$MT_TMP")
    signal_val=$(jq -r '.pending_stall_reprompt[] | select(.task == 999) | .signal' "$MT_TMP")
    if [ "$in_pending" = "true" ] && [ "$in_failed" = "false" ]; then
      common_test_pass "end-to-end routing (pass 1): first-occurrence strand lands in pending_stall_reprompt[] and is ABSENT from failed_tasks"
    else
      common_test_fail "end-to-end routing (pass 1): expected pending=true/failed=false, got pending=$in_pending failed=$in_failed"
    fi
    if [ "$signal_val" = "strand" ]; then
      common_test_pass "end-to-end routing (pass 1): ledger entry's signal field correctly reads 'strand' (not 'stall', not collapsed)"
    else
      common_test_fail "end-to-end routing (pass 1): expected signal='strand', got '$signal_val'"
    fi
  else
    common_test_fail "end-to-end routing (pass 1): jq evaluation failed (rc=$jq_rc) -- see ${MT_TMP}.err"
  fi

  # Pass 2: a SECOND occurrence at the SAME dispatch_seq, with stall_reprompted[] already
  # carrying that key (the re-prompt has been spent) -- must now charge failed_tasks.
  echo '{"pending_stall_reprompt":[],"stall_ledger":[],"failed_tasks":[],"stall_reprompted":[{"task":999,"dispatch_seq":7}]}' > "$MT_TMP"
  jq --argjson tn 999 --argjson ds 7 --arg ph "implement" --arg ag "general-implementation-agent" \
    --argjson c 2 --argjson susp false --argjson strand true --arg extra_signals "" \
    "$jq_program" "$MT_TMP" > "${MT_TMP}.out" 2>"${MT_TMP}.err"
  jq_rc=$?
  if [ "$jq_rc" -eq 0 ] && [ -s "${MT_TMP}.out" ]; then
    mv "${MT_TMP}.out" "$MT_TMP"
    in_failed2=$(jq -r '.failed_tasks | any(. == 999)' "$MT_TMP")
    if [ "$in_failed2" = "true" ]; then
      common_test_pass "end-to-end routing (pass 2): a second occurrence at the same dispatch_seq (re-prompt already spent) DOES charge failed_tasks"
    else
      common_test_fail "end-to-end routing (pass 2): expected failed_tasks to contain 999, got: $(jq -c . "$MT_TMP")"
    fi
  else
    common_test_fail "end-to-end routing (pass 2): jq evaluation failed (rc=$jq_rc) -- see ${MT_TMP}.err"
  fi

  # Pass 3: outer_bound alone (susp=false, strand=false, extra_signals="outer_bound") -- the
  # watchdog's new verdict, routed through the SAME relay with its own signal label, never
  # mistaken for a stall or a strand.
  echo '{"pending_stall_reprompt":[],"stall_ledger":[],"failed_tasks":[],"stall_reprompted":[]}' > "$MT_TMP"
  jq --argjson tn 998 --argjson ds 3 --arg ph "implement" --arg ag "general-implementation-agent" \
    --argjson c 1 --argjson susp false --argjson strand false --arg extra_signals "outer_bound" \
    "$jq_program" "$MT_TMP" > "${MT_TMP}.out" 2>"${MT_TMP}.err"
  jq_rc=$?
  if [ "$jq_rc" -eq 0 ] && [ -s "${MT_TMP}.out" ]; then
    mv "${MT_TMP}.out" "$MT_TMP"
    in_pending=$(jq -r '.pending_stall_reprompt | any(.task == 998 and .dispatch_seq == 3)' "$MT_TMP")
    signal_val=$(jq -r '.pending_stall_reprompt[] | select(.task == 998) | .signal' "$MT_TMP")
    if [ "$in_pending" = "true" ] && [ "$signal_val" = "outer_bound" ]; then
      common_test_pass "end-to-end routing (pass 3): outer_bound alone queues a re-prompt and labels 'outer_bound'"
    else
      common_test_fail "end-to-end routing (pass 3): expected pending=true/signal=outer_bound, got pending=$in_pending signal=$signal_val"
    fi
  else
    common_test_fail "end-to-end routing (pass 3): jq evaluation failed (rc=$jq_rc) -- see ${MT_TMP}.err"
  fi

  # Pass 4: a strand plus an idle_notice on the SAME dispatch -- the "+"-joined combination
  # naming BOTH detectors, never collapsing to either one alone.
  echo '{"pending_stall_reprompt":[],"stall_ledger":[],"failed_tasks":[],"stall_reprompted":[]}' > "$MT_TMP"
  jq --argjson tn 997 --argjson ds 4 --arg ph "implement" --arg ag "general-implementation-agent" \
    --argjson c 1 --argjson susp false --argjson strand true --arg extra_signals "idle_notice" \
    "$jq_program" "$MT_TMP" > "${MT_TMP}.out" 2>"${MT_TMP}.err"
  jq_rc=$?
  if [ "$jq_rc" -eq 0 ] && [ -s "${MT_TMP}.out" ]; then
    mv "${MT_TMP}.out" "$MT_TMP"
    signal_val=$(jq -r '.pending_stall_reprompt[] | select(.task == 997) | .signal' "$MT_TMP")
    if [ "$signal_val" = "strand+idle_notice" ]; then
      common_test_pass "end-to-end routing (pass 4): strand+idle_notice combination joins with '+' (signal='$signal_val')"
    else
      common_test_fail "end-to-end routing (pass 4): expected signal='strand+idle_notice', got '$signal_val'"
    fi
  else
    common_test_fail "end-to-end routing (pass 4): jq evaluation failed (rc=$jq_rc) -- see ${MT_TMP}.err"
  fi

  rm -f "$MT_TMP" "${MT_TMP}.out" "${MT_TMP}.err"
fi

echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0

# =====================================================================
# Negative-control note (not automated every run, per test-handoff-dispatch-identity.sh's own
# precedent): verified at authoring time that this suite FAILS (exit 1, Assertion 1's consumer
# check) when pointed at a scratch copy of SKILL.md with every stall_suspected line removed:
#
#   cp "$CORE_DIR/skills/skill-orchestrate/SKILL.md" /tmp/SKILL-scratch.md
#   sed -i '/stall_suspected/d' /tmp/SKILL-scratch.md
#   SKILL_MD_PATH=/tmp/SKILL-scratch.md bash test-stall-reprompt-wiring.sh
#   # => Assertion 1's consumer check FAILs; exit 1. Confirms the assertion is live, not
#   # vacuously true. The real SKILL.md is never touched by this verification.
# =====================================================================
