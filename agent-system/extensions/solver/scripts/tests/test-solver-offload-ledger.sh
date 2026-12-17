#!/usr/bin/env bash
# test-solver-offload-ledger.sh - Regression suite for solver-offload-ledger.sh. Builds its own
# scratch XDG_STATE_HOME with synthetic run.json records (via runstate_open/runstate_mark/
# runstate_close) and its own scratch price table (via SOLVER_OFFLOAD_PRICING_TABLE), so no real
# run record on this machine is touched by this suite. Self-contained: it spawns no heavyweight
# build or verification tool, so it runs the same way standalone or under the shared runner.
#
# Exit codes: 0 all cases PASS; 1 at least one case FAILED; 2 environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${SCRIPT_DIR}/../lib"

if [ -f "${LIB_DIR}/common.sh" ]; then
  COMMON_SH="${LIB_DIR}/common.sh"
elif [ -f "${SCRIPT_DIR}/../../../core/scripts/lib/common.sh" ]; then
  COMMON_SH="${SCRIPT_DIR}/../../../core/scripts/lib/common.sh"
else
  echo "ERROR: test-solver-offload-ledger.sh cannot locate lib/common.sh at any candidate path" >&2
  exit 2
fi
# shellcheck source=/dev/null
source "$COMMON_SH"

RUNSTATE_LIB="${LIB_DIR}/solver-offload-runstate-lib.sh"
LEDGER="${SCRIPT_DIR}/../solver-offload-ledger.sh"
FIXTURE_SRC="${SCRIPT_DIR}/fixtures/offload/pricing-fixture.json"
[ -f "$RUNSTATE_LIB" ] || { echo "ERROR: expected file at $RUNSTATE_LIB" >&2; exit 2; }
[ -f "$LEDGER" ] || { echo "ERROR: expected file at $LEDGER" >&2; exit 2; }
[ -f "$FIXTURE_SRC" ] || { echo "ERROR: expected file at $FIXTURE_SRC" >&2; exit 2; }

PASSED=0
FAILED=0

common_test_workdir_init

TODAY="$(date -u +%Y-%m-%d)"
STALE_DATE="$(date -u -d "35 days ago" +%Y-%m-%d)"
FIXTURE="${WORKDIR}/pricing-fixture.json"
sed -e "s/__TODAY__/${TODAY}/g" -e "s/__STALE__/${STALE_DATE}/g" "$FIXTURE_SRC" > "$FIXTURE"
export SOLVER_OFFLOAD_PRICING_TABLE="$FIXTURE"

export XDG_STATE_HOME="${WORKDIR}/state"
mkdir -p "$XDG_STATE_HOME"
# shellcheck source=/dev/null
source "$RUNSTATE_LIB"

run_ledger() {
  env SOLVER_OFFLOAD_PRICING_TABLE="$SOLVER_OFFLOAD_PRICING_TABLE" XDG_STATE_HOME="$XDG_STATE_HOME" \
    bash "$LEDGER" "$@"
}

# =====================================================================
# Fixture runs: one hour-long closed run on the fresh shape, one on the stale shape, one open
# (never closed) run excluded from any cost computation.
# =====================================================================
# Each of the two closed runs names the machine it rented (a server entry with a known id): a
# record naming none is a run that rented nothing, which record-cost reports as exactly that.
runstate_open "fresh-run-1" "lbl-fresh-1" "stubprov" "testx" "testloc1" "/tmp/x" "TargetA" >/dev/null
runstate_record_resource "fresh-run-1" "server" "51001" 1 >/dev/null
RUN1_FILE="$(_runstate_file fresh-run-1)"
jq '.opened_at = "2026-01-01T00:00:00Z" | .closed_at = "2026-01-01T01:30:00Z" | .last_updated = .closed_at' "$RUN1_FILE" > "${RUN1_FILE}.new" && mv "${RUN1_FILE}.new" "$RUN1_FILE"

runstate_open "stale-run-1" "lbl-stale-1" "stubprov" "testx" "staleloc" "/tmp/x" "TargetB" >/dev/null
runstate_record_resource "stale-run-1" "server" "51002" 1 >/dev/null
RUN2_FILE="$(_runstate_file stale-run-1)"
jq '.opened_at = "2026-01-01T00:00:00Z" | .closed_at = "2026-01-01T00:59:00Z" | .last_updated = .closed_at' "$RUN2_FILE" > "${RUN2_FILE}.new" && mv "${RUN2_FILE}.new" "$RUN2_FILE"

runstate_open "open-run-1" "lbl-open-1" "stubprov" "testx" "testloc1" "/tmp/x" "TargetA" >/dev/null

# =====================================================================
# record-cost on a closed run against a FRESH price entry: 1h30m -> 2 billed hours * 1.5 = 3.0
# =====================================================================
OUT1="$(run_ledger record-cost fresh-run-1)"
RC1=$?
COST1="$(jq -r '.cost_usd' "$RUN1_FILE")"
STALE1="$(jq -r '.price_stale' "$RUN1_FILE")"
if [ "$RC1" -eq 0 ] && awk -v v="$COST1" 'BEGIN { exit !(v > 2.999 && v < 3.001) }' && [ "$STALE1" = "false" ]; then
  common_test_pass "record-cost computes billed-hour cost against a fresh entry and marks it not-stale"
else
  common_test_fail "record-cost computes billed-hour cost against a fresh entry" "rc=$RC1 cost=$COST1 stale=$STALE1 out=$OUT1"
fi

# =====================================================================
# record-cost against a STALE price entry: still computes a cost (no other source exists) but
# flags price_stale true
# =====================================================================
run_ledger record-cost stale-run-1 >/dev/null
STALE2="$(jq -r '.price_stale' "$RUN2_FILE")"
COST2="$(jq -r '.cost_usd' "$RUN2_FILE")"
if [ "$STALE2" = "true" ] && [ "$COST2" != "null" ]; then
  common_test_pass "record-cost still computes a cost against a stale entry, but flags price_stale true"
else
  common_test_fail "record-cost still computes a cost against a stale entry, but flags price_stale true" "stale=$STALE2 cost=$COST2"
fi

# =====================================================================
# record-cost refuses an OPEN run (no closed_at) -- never fabricates a wall-time cost
# =====================================================================
run_ledger record-cost open-run-1 >/tmp/ledger-open-out.$$ 2>&1
RC3=$?
OPEN_COST="$(jq -r '.cost_usd // "absent"' "$(_runstate_file open-run-1)")"
if [ "$RC3" -ne 0 ] && [ "$OPEN_COST" = "absent" ]; then
  common_test_pass "record-cost refuses an open (never-closed) run rather than fabricating a cost"
else
  common_test_fail "record-cost refuses an open run" "rc=$RC3 cost=$OPEN_COST $(cat /tmp/ledger-open-out.$$)"
fi
rm -f /tmp/ledger-open-out.$$

# =====================================================================
# record-load with an explicit bytes value
# =====================================================================
run_ledger record-load fresh-run-1 777777 >/dev/null
LOAD_BYTES="$(jq -r '.local_load_signal.bytes_available' "$RUN1_FILE")"
if [ "$LOAD_BYTES" = "777777" ]; then
  common_test_pass "record-load records an explicitly given bytes_available value"
else
  common_test_fail "record-load records an explicitly given bytes_available value" "$LOAD_BYTES"
fi

# =====================================================================
# record-candidate: writes a candidate record for a run that did NOT happen -- no provider, no
# network call, no resource. Never requires (or touches) an existing run.json.
# =====================================================================
CANDIDATE_OUT="$(run_ledger record-candidate TargetCandidate 1.50 3.25 "actual local cost exceeded expected high")"
RC_CANDIDATE=$?
CANDIDATE_RUN_ID="$(echo "$CANDIDATE_OUT" | sed -nE 's/^\[RECORDED CANDIDATE\] ([^:]+):.*/\1/p')"
if [ "$RC_CANDIDATE" -eq 0 ] && [ -n "$CANDIDATE_RUN_ID" ]; then
  common_test_pass "record-candidate exits 0 and names the new candidate run_id"
else
  common_test_fail "record-candidate exits 0 and names the new candidate run_id" "rc=$RC_CANDIDATE out=$CANDIDATE_OUT"
fi

CANDIDATE_FILE="$(_runstate_file "$CANDIDATE_RUN_ID")"
CANDIDATE_MARKER="$(jq -r '.candidate // "absent"' "$CANDIDATE_FILE" 2>/dev/null)"
CANDIDATE_TARGET="$(jq -r '.target // empty' "$CANDIDATE_FILE" 2>/dev/null)"
CANDIDATE_LOW="$(jq -r '.estimate_low_usd // empty' "$CANDIDATE_FILE" 2>/dev/null)"
CANDIDATE_HIGH="$(jq -r '.estimate_high_usd // empty' "$CANDIDATE_FILE" 2>/dev/null)"
CANDIDATE_CLOSED="$(jq -r '.closed_at // "absent"' "$CANDIDATE_FILE" 2>/dev/null)"
if [ "$CANDIDATE_MARKER" = "true" ] && [ "$CANDIDATE_TARGET" = "TargetCandidate" ] \
  && [ "$CANDIDATE_LOW" = "1.50" ] && [ "$CANDIDATE_HIGH" = "3.25" ] && [ "$CANDIDATE_CLOSED" = "absent" ]; then
  common_test_pass "record-candidate writes candidate=true, target, estimate range, and no closed_at"
else
  common_test_fail "record-candidate writes expected fields" "marker=$CANDIDATE_MARKER target=$CANDIDATE_TARGET low=$CANDIDATE_LOW high=$CANDIDATE_HIGH closed=$CANDIDATE_CLOSED"
fi

# A candidate never provisions: no provider, server_type, or location is recorded for it.
CANDIDATE_PROVIDER="$(jq -r '.provider' "$CANDIDATE_FILE" 2>/dev/null)"
if [ "$CANDIDATE_PROVIDER" = "null" ]; then
  common_test_pass "record-candidate records no provider -- recording is not provisioning"
else
  common_test_fail "record-candidate records no provider" "$CANDIDATE_PROVIDER"
fi

# =====================================================================
# view: one row per run; --target restricts to a matching target; STALE flag visible for the
# stale-priced run; a candidate is flagged CANDIDATE, never OPEN
# =====================================================================
VIEW_ALL="$(run_ledger view)"
if echo "$VIEW_ALL" | grep -q "fresh-run-1" && echo "$VIEW_ALL" | grep -q "stale-run-1" && echo "$VIEW_ALL" | grep -q "open-run-1"; then
  common_test_pass "view lists every run, open and closed alike"
else
  common_test_fail "view lists every run" "$VIEW_ALL"
fi

VIEW_TARGET_A="$(run_ledger view --target TargetA)"
if echo "$VIEW_TARGET_A" | grep -q "fresh-run-1" && echo "$VIEW_TARGET_A" | grep -q "open-run-1" && ! echo "$VIEW_TARGET_A" | grep -q "stale-run-1"; then
  common_test_pass "view --target restricts to runs whose target matches"
else
  common_test_fail "view --target restricts to runs whose target matches" "$VIEW_TARGET_A"
fi

if echo "$VIEW_ALL" | grep "stale-run-1" | grep -q "STALE"; then
  common_test_pass "view flags STALE on the run whose cost was computed from a stale price entry"
else
  common_test_fail "view flags STALE on the run whose cost was computed from a stale price entry" "$VIEW_ALL"
fi

CANDIDATE_ROW="$(echo "$VIEW_ALL" | grep "$CANDIDATE_RUN_ID")"
if echo "$CANDIDATE_ROW" | grep -q "CANDIDATE" && ! echo "$CANDIDATE_ROW" | grep -q "OPEN"; then
  common_test_pass "view flags a candidate record CANDIDATE, never OPEN, despite a null closed_at"
else
  common_test_fail "view flags a candidate record CANDIDATE, never OPEN" "$CANDIDATE_ROW"
fi

VIEW_TARGET_CANDIDATE="$(run_ledger view --target TargetCandidate)"
if echo "$VIEW_TARGET_CANDIDATE" | grep -q "$CANDIDATE_RUN_ID"; then
  common_test_pass "view --target restricts to the candidate's own target"
else
  common_test_fail "view --target restricts to the candidate's own target" "$VIEW_TARGET_CANDIDATE"
fi

# =====================================================================
# .targets membership: a multi-target run's `--target NAME` match is by membership, and the
# view table's target column prints the joined display string, never a raw JSON array literal.
# =====================================================================
runstate_open "multi-run-1" "lbl-multi-1" "stubprov" "testx" "testloc1" "/tmp/x" "A" "B" >/dev/null
runstate_record_resource "multi-run-1" "server" "51099" 1 >/dev/null
MULTI_RUN_FILE="$(_runstate_file multi-run-1)"
jq '.opened_at = "2026-01-01T00:00:00Z" | .closed_at = "2026-01-01T01:00:00Z" | .last_updated = .closed_at' "$MULTI_RUN_FILE" > "${MULTI_RUN_FILE}.new" && mv "${MULTI_RUN_FILE}.new" "$MULTI_RUN_FILE"

VIEW_TARGET_B="$(run_ledger view --target B)"
if echo "$VIEW_TARGET_B" | grep -q "multi-run-1" && echo "$VIEW_TARGET_B" | grep -q "A B" && ! echo "$VIEW_TARGET_B" | grep -qE '\["A","B"\]|\[A,B\]'; then
  common_test_pass "view --target B matches a record whose .targets is [\"A\",\"B\"] by membership, and prints the joined display string, not a raw array"
else
  common_test_fail "view --target B matches a record whose .targets is [\"A\",\"B\"] by membership, and prints the joined display string, not a raw array" "$VIEW_TARGET_B"
fi

VIEW_TARGET_A_WITH_MULTI="$(run_ledger view --target A)"
if echo "$VIEW_TARGET_A_WITH_MULTI" | grep -q "multi-run-1" && ! echo "$VIEW_TARGET_A_WITH_MULTI" | grep -q "fresh-run-1"; then
  common_test_pass "view --target A matches the multi-target record by exact membership, not fresh-run-1's unrelated 'TargetA' by substring"
else
  common_test_fail "view --target A matches the multi-target record by exact membership, not fresh-run-1's unrelated 'TargetA' by substring" "$VIEW_TARGET_A_WITH_MULTI"
fi

# =====================================================================
# record-cost's three outcomes: billed-hours, no-resource, unknown
# =====================================================================
BASIS1="$(jq -r '.cost_basis' "$RUN1_FILE")"
if [ "$BASIS1" = "billed-hours" ]; then
  common_test_pass "record-cost outcome billed-hours: a run whose record names its machine carries cost_basis billed-hours"
else
  common_test_fail "record-cost outcome billed-hours: a run whose record names its machine carries cost_basis billed-hours" "basis=$BASIS1"
fi

# no-resource: a closed run whose record names no machine, with no disposal evidence given.
runstate_open "no-machine-run" "lbl-no-machine" "stubprov" "testx" "testloc1" "/tmp/x" "TargetN" >/dev/null
runstate_record_resource "no-machine-run" "server" "lbl-no-machine" 0 >/dev/null
NM_FILE="$(_runstate_file no-machine-run)"
jq '.opened_at = "2026-01-01T00:00:00Z" | .closed_at = "2026-01-01T00:00:06Z"' "$NM_FILE" > "${NM_FILE}.new" && mv "${NM_FILE}.new" "$NM_FILE"
run_ledger record-cost no-machine-run >/dev/null 2>&1
RC_NM=$?
if [ "$RC_NM" -eq 0 ] && jq -e '.cost_basis == "no-resource" and .cost_usd == 0 and (has("cost_unknown_reason") | not)' "$NM_FILE" >/dev/null 2>&1; then
  common_test_pass "record-cost outcome no-resource: a run that rented nothing records an explicit cost_usd of 0, exit 0"
else
  common_test_fail "record-cost outcome no-resource: a run that rented nothing records an explicit cost_usd of 0, exit 0" "rc=$RC_NM $(jq -c '{cost_basis, cost_usd, cost_unknown_reason}' "$NM_FILE")"
fi

# The same intent-only record WITH the closing site's disposal evidence is billed, not zero.
run_ledger record-cost no-machine-run --resource-destroyed >/dev/null 2>&1
RC_EV=$?
if [ "$RC_EV" -eq 0 ] && jq -e '.cost_basis == "billed-hours" and .cost_usd == 1.5' "$NM_FILE" >/dev/null 2>&1; then
  common_test_pass "record-cost --resource-destroyed: disposal evidence makes an intent-only record billed-hours (one billed hour), never no-resource"
else
  common_test_fail "record-cost --resource-destroyed: disposal evidence makes an intent-only record billed-hours (one billed hour), never no-resource" "rc=$RC_EV $(jq -c '{cost_basis, cost_usd}' "$NM_FILE")"
fi

# unknown: a machine existed but its shape has no price-table entry. The miss is written to
# the record before the non-zero return, not left on stderr alone.
runstate_open "unpriced-run" "lbl-unpriced" "stubprov" "testx" "nowhere" "/tmp/x" "TargetU" >/dev/null
runstate_record_resource "unpriced-run" "server" "51003" 1 >/dev/null
UP_FILE="$(_runstate_file unpriced-run)"
jq '.opened_at = "2026-01-01T00:00:00Z" | .closed_at = "2026-01-01T00:44:11Z"' "$UP_FILE" > "${UP_FILE}.new" && mv "${UP_FILE}.new" "$UP_FILE"
run_ledger record-cost unpriced-run >/dev/null 2>&1
RC_UP=$?
if [ "$RC_UP" -ne 0 ] && jq -e '.cost_basis == "unknown" and .cost_usd == null and .cost_unknown_reason == "price-table-miss"' "$UP_FILE" >/dev/null 2>&1; then
  common_test_pass "record-cost outcome unknown: a price-table miss returns non-zero AND records cost_basis unknown with reason price-table-miss"
else
  common_test_fail "record-cost outcome unknown: a price-table miss returns non-zero AND records cost_basis unknown with reason price-table-miss" "rc=$RC_UP $(jq -c '{cost_basis, cost_usd, cost_unknown_reason}' "$UP_FILE")"
fi

# view: the unknown row says so in the cost column and in its flags; the no-machine row is
# flagged too. Neither reads as an absent cost.
run_ledger record-cost no-machine-run >/dev/null 2>&1
VIEW_COST="$(run_ledger view)"
UNPRICED_ROW="$(grep "unpriced-run" <<<"$VIEW_COST")"
NOMACHINE_ROW="$(grep "no-machine-run" <<<"$VIEW_COST")"
if grep -q "COST-UNKNOWN(price-table-miss)" <<<"$UNPRICED_ROW" && grep -qw "unknown" <<<"$UNPRICED_ROW" && grep -q "NO-RESOURCE" <<<"$NOMACHINE_ROW"; then
  common_test_pass "view flags an unknown-cost row COST-UNKNOWN(<reason>) with 'unknown' in the cost column, and a no-machine row NO-RESOURCE"
else
  common_test_fail "view flags an unknown-cost row COST-UNKNOWN(<reason>) with 'unknown' in the cost column, and a no-machine row NO-RESOURCE" "unpriced=[$UNPRICED_ROW] nomachine=[$NOMACHINE_ROW]"
fi

# =====================================================================
# view: a run record carrying .predicate_refused renders PREDICATE-REFUSED, composing with
# another flag rather than replacing it; a record without the field renders exactly as today.
# =====================================================================
runstate_open "predicate-refused-run" "lbl-predicate" "stubprov" "testx" "nowhere" "/tmp/x" "TargetP" >/dev/null
runstate_record_resource "predicate-refused-run" "server" "51099" 1 >/dev/null
PR_FILE="$(_runstate_file predicate-refused-run)"
jq '.opened_at = "2026-01-01T00:00:00Z" | .closed_at = "2026-01-01T00:44:11Z"' "$PR_FILE" > "${PR_FILE}.new" && mv "${PR_FILE}.new" "$PR_FILE"
# record-cost first so this row ALSO carries COST-UNKNOWN (same price-table miss as
# unpriced-run above) -- proving PREDICATE-REFUSED composes with another flag rather than
# replacing it.
run_ledger record-cost predicate-refused-run >/dev/null 2>&1
runstate_record_predicate_refusal "predicate-refused-run" "ssh check-first-batch.sh" "1" >/dev/null
VIEW_PREDICATE="$(run_ledger view)"
PREDICATE_ROW="$(grep "predicate-refused-run" <<<"$VIEW_PREDICATE")"
if grep -q "PREDICATE-REFUSED" <<<"$PREDICATE_ROW" && grep -q "COST-UNKNOWN" <<<"$PREDICATE_ROW"; then
  common_test_pass "view flags a predicate-refused row PREDICATE-REFUSED, composing with COST-UNKNOWN rather than replacing it"
else
  common_test_fail "view flags a predicate-refused row PREDICATE-REFUSED, composing with COST-UNKNOWN rather than replacing it" "$PREDICATE_ROW"
fi

# A record with no .predicate_refused field at all (fresh-run-1, already in the fixture set,
# never touched by runstate_record_predicate_refusal) renders exactly as it does today: never
# PREDICATE-REFUSED.
NO_PREDICATE_ROW="$(grep "fresh-run-1" <<<"$VIEW_PREDICATE")"
if ! grep -q "PREDICATE-REFUSED" <<<"$NO_PREDICATE_ROW"; then
  common_test_pass "view renders a row with no .predicate_refused field exactly as today -- never PREDICATE-REFUSED"
else
  common_test_fail "view renders a row with no .predicate_refused field exactly as today -- never PREDICATE-REFUSED" "$NO_PREDICATE_ROW"
fi

# =====================================================================
# check-campaign: the cumulative ceiling's sum rules. A separate state directory, so the sums
# below are over exactly the records this section writes. Fixture rate: testx/testloc1 at 1.5/h.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-campaign"
mkdir -p "$XDG_STATE_HOME"
# shellcheck source=/dev/null
source "$RUNSTATE_LIB"

# camp_record <run_id> <owner|-> <jq-filter> -- opens a record on the fixture shape under
# <owner> ("-" opens it with no owner at all), then applies <jq-filter> to it.
camp_record() {
  local rid="$1" rowner="$2" filter="$3" cfile
  if [ "$rowner" = "-" ]; then
    ( unset SOLVER_OFFLOAD_OWNER CLAUDE_CODE_SESSION_ID; runstate_open "$rid" "lbl-$rid" "stubprov" "testx" "testloc1" "/tmp/x" "TargetCamp" >/dev/null )
  else
    ( export SOLVER_OFFLOAD_OWNER="$rowner"; runstate_open "$rid" "lbl-$rid" "stubprov" "testx" "testloc1" "/tmp/x" "TargetCamp" >/dev/null )
  fi
  cfile="$(_runstate_file "$rid")"
  jq "$filter" "$cfile" > "${cfile}.new" && mv "${cfile}.new" "$cfile"
}
CLOSED='.opened_at = "2026-01-01T00:00:00Z" | .closed_at = "2026-01-01T01:00:00Z"'

camp_record "camp-self" "owner-a" '.'                                                   # the run being checked (open)
camp_record "camp-a1"   "owner-a" "$CLOSED | .cost_usd = 3.0 | .cost_basis = \"billed-hours\""
camp_record "camp-a2"   "owner-a" "$CLOSED | .cost_usd = 0 | .cost_basis = \"no-resource\""
camp_record "camp-a3"   "owner-a" "$CLOSED | .cost_usd = 0.25"                          # numeric cost, no basis
camp_record "camp-b1"   "owner-b" "$CLOSED | .cost_usd = 100 | .cost_basis = \"billed-hours\""
camp_record "camp-n1"   "-"       "$CLOSED | .cost_usd = 100 | .cost_basis = \"billed-hours\""
run_ledger record-candidate TargetCamp 50 60 "a candidate is not a rental" >/dev/null

# Same owner counted (3.0 + 0 + 0.25 = 3.25), other owner / ownerless / candidate not; plus one
# billed hour of the run's own shape (1.5) = 4.75. Admitted at 4.75 exactly, refused just below.
CAMP_OK="$(run_ledger check-campaign camp-self 4.75 2>&1)"
RC_CAMP_OK=$?
if [ "$RC_CAMP_OK" -eq 0 ] && grep -q "spent 3.250000 across 3 other record(s) owned by 'owner-a'" <<<"$CAMP_OK" && grep -q "next 1.5" <<<"$CAMP_OK" && grep -q "= 4.750000 against campaign_ceiling_usd 4.75" <<<"$CAMP_OK"; then
  common_test_pass "check-campaign: sums only the caller's own records (billed, no-resource as 0, bare numeric), ignores another owner, an ownerless record, and a candidate, and admits at exactly the ceiling"
else
  common_test_fail "check-campaign: sums only the caller's own records and admits at exactly the ceiling" "rc=$RC_CAMP_OK out=$CAMP_OK"
fi

CAMP_OVER="$(run_ledger check-campaign camp-self 4.74 2>&1)"
RC_CAMP_OVER=$?
if [ "$RC_CAMP_OVER" -eq 1 ] && grep -q "^\[REFUSED\] campaign ceiling: spent 3.250000" <<<"$CAMP_OVER" && grep -q "next 1.5" <<<"$CAMP_OVER" && grep -q "campaign_ceiling_usd 4.74" <<<"$CAMP_OVER" && grep -q "over-ceiling arm of the authorization ladder" <<<"$CAMP_OVER"; then
  common_test_pass "check-campaign: a total over the ceiling is refused (exit 1), stating spent, next, and ceiling, and routing to the over-ceiling arm"
else
  common_test_fail "check-campaign: a total over the ceiling is refused, stating spent, next, and ceiling, and routing to the over-ceiling arm" "rc=$RC_CAMP_OVER out=$CAMP_OVER"
fi

# The refusal message itself names both of the ladder's actual outcomes (a blocking
# user_decision, or leaving the solve owed) and contains no "local fallback" phrasing --
# the ladder has no local-fallback arm (offload-authorization.md's "## The Guard").
if grep -q "blocking user_decision or leave the solve owed" <<<"$CAMP_OVER" && ! grep -q "local fallback" <<<"$CAMP_OVER"; then
  common_test_pass "check-campaign refusal message names both ladder outcomes and contains no local-fallback phrasing"
else
  common_test_fail "check-campaign refusal message names both ladder outcomes and contains no local-fallback phrasing" "$CAMP_OVER"
fi

# An OPEN sibling of the same owner is charged its elapsed billed hours (opened 90 minutes ago
# -> 2 billed hours -> 3.0), never refused on: 3.25 + 3.0 + 1.5 = 7.75.
camp_record "camp-a4" "owner-a" ".opened_at = \"$(date -u -d '90 minutes ago' +%Y-%m-%dT%H:%M:%SZ)\""
CAMP_SIB_OK="$(run_ledger check-campaign camp-self 7.75 2>&1)"
RC_SIB_OK=$?
CAMP_SIB_OVER="$(run_ledger check-campaign camp-self 7.74 2>&1)"
RC_SIB_OVER=$?
if [ "$RC_SIB_OK" -eq 0 ] && grep -q "spent 6.250000 across 4 other record(s)" <<<"$CAMP_SIB_OK" && [ "$RC_SIB_OVER" -eq 1 ] && grep -q "camp-a4: 3.000000 (open, 2 billed hour(s) so far)" <<<"$CAMP_SIB_OVER"; then
  common_test_pass "check-campaign: an open same-owner sibling is charged its elapsed billed hours at its own rate, not refused on"
else
  common_test_fail "check-campaign: an open same-owner sibling is charged its elapsed billed hours at its own rate, not refused on" "ok rc=$RC_SIB_OK out=$CAMP_SIB_OK / over rc=$RC_SIB_OVER out=$CAMP_SIB_OVER"
fi

# An unknown cost on any counted record is a refusal that names the record, whatever the
# ceiling -- a sum with a hole in it is not a sum.
camp_record "camp-a5" "owner-a" "$CLOSED | .cost_usd = null | .cost_basis = \"unknown\" | .cost_unknown_reason = \"server-gone-before-reap\""
CAMP_UNK="$(run_ledger check-campaign camp-self 1000000 2>&1)"
RC_CAMP_UNK=$?
if [ "$RC_CAMP_UNK" -eq 1 ] && grep -q "run 'camp-a5' has an unknown cost (server-gone-before-reap)" <<<"$CAMP_UNK"; then
  common_test_pass "check-campaign: an unknown cost on a counted record refuses, naming the record and its reason, even under a huge ceiling"
else
  common_test_fail "check-campaign: an unknown cost on a counted record refuses, naming the record and its reason" "rc=$RC_CAMP_UNK out=$CAMP_UNK"
fi
rm -rf "$(_runstate_dir camp-a5)"

# A price-table miss on a counted OPEN record is the same kind of hole.
camp_record "camp-a6" "owner-a" '.location = "nowhere"'
CAMP_MISS="$(run_ledger check-campaign camp-self 1000000 2>&1)"
RC_CAMP_MISS=$?
if [ "$RC_CAMP_MISS" -eq 1 ] && grep -q "open run 'camp-a6' has no price-table entry" <<<"$CAMP_MISS"; then
  common_test_pass "check-campaign: a price-table miss on a counted open record refuses, naming the record"
else
  common_test_fail "check-campaign: a price-table miss on a counted open record refuses, naming the record" "rc=$RC_CAMP_MISS out=$CAMP_MISS"
fi
rm -rf "$(_runstate_dir camp-a6)"

# A run with no owner has no campaign: it says so and is admitted, even under a ceiling of 0.
camp_record "camp-ownerless" "-" '.'
CAMP_NOOWN="$(run_ledger check-campaign camp-ownerless 0 2>&1)"
RC_CAMP_NOOWN=$?
if [ "$RC_CAMP_NOOWN" -eq 0 ] && grep -q "carries no owner, so it belongs to no campaign" <<<"$CAMP_NOOWN"; then
  common_test_pass "check-campaign: a run with no owner has no campaign -- it says so and is admitted"
else
  common_test_fail "check-campaign: a run with no owner has no campaign -- it says so and is admitted" "rc=$RC_CAMP_NOOWN out=$CAMP_NOOWN"
fi

# A ceiling that is not a number is a usage error (exit 2), never an admission.
run_ledger check-campaign camp-self "ten" >/dev/null 2>&1
RC_CAMP_USAGE=$?
if [ "$RC_CAMP_USAGE" -eq 2 ]; then
  common_test_pass "check-campaign: a non-numeric ceiling is a usage error (exit 2), never an admission"
else
  common_test_fail "check-campaign: a non-numeric ceiling is a usage error (exit 2), never an admission" "rc=$RC_CAMP_USAGE"
fi

# =====================================================================
# Overlap report (`view`'s observability section gating the deferred live attach/detach warm
# lease -- see context/project/solver/domain/cloud-offload.md's Lifetime and Disposal-Owner
# Specification). A separate state directory, so these cases see exactly the records this
# section writes, never the overlapping fresh-run-1/stale-run-1 pair from the very first fixture
# block above.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-overlap"
mkdir -p "$XDG_STATE_HOME"
# shellcheck source=/dev/null
source "$RUNSTATE_LIB"

# ov_record <run_id> <owner|-> <jq-filter> -- opens a record on the fixture shape under <owner>
# ("-" opens it with no owner at all), then applies <jq-filter> to it. Mirrors camp_record above.
ov_record() {
  local rid="$1" rowner="$2" filter="$3" ofile
  if [ "$rowner" = "-" ]; then
    ( unset SOLVER_OFFLOAD_OWNER CLAUDE_CODE_SESSION_ID; runstate_open "$rid" "lbl-$rid" "stubprov" "testx" "testloc1" "/tmp/x" "TargetOverlap" >/dev/null )
  else
    ( export SOLVER_OFFLOAD_OWNER="$rowner"; runstate_open "$rid" "lbl-$rid" "stubprov" "testx" "testloc1" "/tmp/x" "TargetOverlap" >/dev/null )
  fi
  ofile="$(_runstate_file "$rid")"
  jq "$filter" "$ofile" > "${ofile}.new" && mv "${ofile}.new" "$ofile"
}

# Case 1 (no overlap): two closed records on disjoint windows -- no [OVERLAP] section printed.
ov_record "ov-a1" "owner-a" '.opened_at = "2026-02-01T00:00:00Z" | .closed_at = "2026-02-01T01:00:00Z"'
ov_record "ov-a2" "owner-a" '.opened_at = "2026-02-01T02:00:00Z" | .closed_at = "2026-02-01T03:00:00Z"'
OV_VIEW_NONE="$(run_ledger view)"
if ! grep -q '\[OVERLAP\]' <<<"$OV_VIEW_NONE"; then
  common_test_pass "overlap report: two disjoint closed windows print no [OVERLAP] section"
else
  common_test_fail "overlap report: two disjoint closed windows unexpectedly printed an [OVERLAP] section" "$OV_VIEW_NONE"
fi
rm -rf "$(_runstate_dir ov-a1)" "$(_runstate_dir ov-a2)"

# Case 2 (two overlapping OPEN records): both are still open (closed_at null), so both windows
# extend to "now" and necessarily overlap -- section printed, both run ids named.
ov_record "ov-b1" "owner-a" '.opened_at = "2020-01-01T00:00:00Z"'
ov_record "ov-b2" "owner-b" '.opened_at = "2020-01-01T00:30:00Z"'
OV_VIEW_OPEN="$(run_ledger view)"
if grep -q '\[OVERLAP\]' <<<"$OV_VIEW_OPEN" && grep -q "ov-b1" <<<"$OV_VIEW_OPEN" && grep -q "ov-b2" <<<"$OV_VIEW_OPEN"; then
  common_test_pass "overlap report: two overlapping OPEN records print an [OVERLAP] section naming both run ids"
else
  common_test_fail "overlap report: two overlapping OPEN records did not print the expected [OVERLAP] section" "$OV_VIEW_OPEN"
fi
rm -rf "$(_runstate_dir ov-b1)" "$(_runstate_dir ov-b2)"

# Case 3 (a closed record whose window overlaps an open one): the overlap is real -- reported,
# with each record's own state (closed window vs. open) stated.
ov_record "ov-c1" "owner-a" '.opened_at = "2026-03-01T00:00:00Z" | .closed_at = "2026-03-01T02:00:00Z"'
ov_record "ov-c2" "owner-b" '.opened_at = "2026-03-01T01:00:00Z"'
OV_VIEW_MIXED="$(run_ledger view)"
if grep -q '\[OVERLAP\]' <<<"$OV_VIEW_MIXED" && grep -q "ov-c1" <<<"$OV_VIEW_MIXED" && grep -q "ov-c2" <<<"$OV_VIEW_MIXED" && \
   grep -q "2026-03-01T00:00:00Z -> 2026-03-01T02:00:00Z" <<<"$OV_VIEW_MIXED" && grep -q "(open)" <<<"$OV_VIEW_MIXED"; then
  common_test_pass "overlap report: a closed record overlapping an open record is reported, naming each record's own window state"
else
  common_test_fail "overlap report: a closed/open overlapping pair was not reported as expected" "$OV_VIEW_MIXED"
fi
rm -rf "$(_runstate_dir ov-c1)" "$(_runstate_dir ov-c2)"

# Case 4 (a candidate record never participates): a record-candidate row (opened_at null) sits
# alongside a real overlapping pair -- the candidate itself is never named in the [OVERLAP]
# section (it never ran).
ov_record "ov-d1" "owner-a" '.opened_at = "2026-04-01T00:00:00Z"'
ov_record "ov-d2" "owner-b" '.opened_at = "2026-04-01T00:05:00Z"'
run_ledger record-candidate "TargetOverlapCandidate" 1.0 2.0 "not actually run" >/dev/null
OV_VIEW_CANDIDATE="$(run_ledger view)"
if grep -q '\[OVERLAP\]' <<<"$OV_VIEW_CANDIDATE" && grep -q "ov-d1" <<<"$OV_VIEW_CANDIDATE" && grep -q "ov-d2" <<<"$OV_VIEW_CANDIDATE"; then
  common_test_pass "overlap report: a real overlapping pair is still reported alongside an unrelated candidate record"
else
  common_test_fail "overlap report: the real overlapping pair was not reported with a candidate record also present" "$OV_VIEW_CANDIDATE"
fi
rm -rf "$(_runstate_dir ov-d1)" "$(_runstate_dir ov-d2)"

# =====================================================================
# `batches <run_id>` subcommand (this task's own Phase 4): one JSON object per batch, in batch
# order, as JSON Lines -- never the padded columns `view` prints. A run with no batches[] at
# all emits nothing and exits zero; `view` output is unchanged by any of this.
# =====================================================================
runstate_open "batches-sub-run" "lbl-batches-sub" "stubprov" "testx" "testloc1" "/tmp/x" "TargetBatches" >/dev/null
runstate_record_batch_outcome "batches-sub-run" 1 "A.B C.D" 42 1073741824 0 built cgroup-peak
runstate_record_batch_outcome "batches-sub-run" 2 "E.F" 10 536870912 0 stopped_at_limit sampler-min

BATCHES_OUT="$(run_ledger batches batches-sub-run)"
BATCHES_RC=$?
BATCHES_LINE_COUNT="$(echo "$BATCHES_OUT" | grep -c .)"
if [ "$BATCHES_RC" -eq 0 ] && [ "$BATCHES_LINE_COUNT" = "2" ] \
   && echo "$BATCHES_OUT" | sed -n 1p | jq -e '.batch == 1 and .outcome == "built" and .measurement_source == "cgroup-peak"' >/dev/null 2>&1 \
   && echo "$BATCHES_OUT" | sed -n 2p | jq -e '.batch == 2 and .outcome == "stopped_at_limit" and .measurement_source == "sampler-min"' >/dev/null 2>&1; then
  common_test_pass "batches: emits one JSON object per batch, in batch order"
else
  common_test_fail "batches: must emit one JSON object per batch, in batch order" "rc=${BATCHES_RC} out=${BATCHES_OUT}"
fi

if echo "$BATCHES_OUT" | while IFS= read -r _line; do jq -e . >/dev/null 2>&1 <<<"$_line" || exit 1; done; then
  common_test_pass "batches: every emitted line parses as valid JSON under jq -e"
else
  common_test_fail "batches: every emitted line must parse as valid JSON" "$BATCHES_OUT"
fi

# A run with no batches[] at all emits nothing and exits zero -- absence of output is the
# correct, unremarkable answer, not a refusal.
runstate_open "batches-sub-empty-run" "lbl-batches-empty" "stubprov" "testx" "testloc1" "/tmp/x" "TargetEmpty" >/dev/null
BATCHES_EMPTY_OUT="$(run_ledger batches batches-sub-empty-run)"
BATCHES_EMPTY_RC=$?
if [ "$BATCHES_EMPTY_RC" -eq 0 ] && [ -z "$BATCHES_EMPTY_OUT" ]; then
  common_test_pass "batches: a run with no batches[] at all emits nothing and exits zero"
else
  common_test_fail "batches: a run with no batches[] must emit nothing and exit zero" "rc=${BATCHES_EMPTY_RC} out=${BATCHES_EMPTY_OUT}"
fi

# `view`'s own one-row-per-run rendering is unchanged by any of this.
BATCHES_VIEW_OUT="$(run_ledger view)"
if echo "$BATCHES_VIEW_OUT" | grep -q "batches-sub-run" && ! echo "$BATCHES_VIEW_OUT" | grep -q '"batch"'; then
  common_test_pass "batches: view's own one-row-per-run rendering is unchanged -- it lists the run but never renders per-batch JSON"
else
  common_test_fail "batches: view's own rendering must stay unchanged" "$BATCHES_VIEW_OUT"
fi

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
