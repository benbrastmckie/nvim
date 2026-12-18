#!/usr/bin/env bash
# test-conclusion-promotion-candidates.sh - Regression suite for
# conclusion-promotion-candidates.sh, proving the load-bearing claims mechanically: a class
# recurring across two invocations ranks ahead of a singleton; an absent event store yields []
# and exit 0; citations merge across the grouped events without loss; a count-1 group is
# present in the output rather than suppressed (no suppression); and the gate
# (context/standards/cause-first-response.md) is emitted per group as `actionable` from the
# script's own two named values, across channels and, with --causes-json, across classes.
#
# Structural model: scripts/tests/test-orchestrate-conclusion-aggregate.sh (set -uo pipefail,
# pass()/fail() helpers via lib/common.sh, PASSED/FAILED integer counters, deploy-tree-first /
# source-store-fallback script resolution, mktemp -d scratch <scratch>/.claude/scripts/{...} +
# <scratch>/specs/ tree per case).
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error
# (conclusion-promotion-candidates.sh or a sibling dependency not found at any candidate path).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

SCRIPT_UNDER_TEST="$(common_test_resolve_subject "conclusion-promotion-candidates.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/conclusion-promotion-candidates.sh" \
  "$SCRIPT_DIR/../conclusion-promotion-candidates.sh")" || exit 2
common_test_declare_subject "$SCRIPT_UNDER_TEST"
EVENTS_QUERY_SCRIPT="$(common_test_resolve_subject "events-query.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/events-query.sh" \
  "$SCRIPT_DIR/../events-query.sh")" || exit 2
common_test_declare_subject "$EVENTS_QUERY_SCRIPT"
GUARD_SCRIPT="$(common_test_resolve_subject "deploy-root-guard.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/deploy-root-guard.sh" \
  "$SCRIPT_DIR/../deploy-root-guard.sh")" || exit 2
common_test_declare_subject "$GUARD_SCRIPT"
COMMON_SCRIPT="$(common_test_resolve_subject "lib/common.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/common.sh" \
  "$SCRIPT_DIR/../lib/common.sh")" || exit 2
common_test_declare_subject "$COMMON_SCRIPT"
CLASS_FOLD_SCRIPT="$(common_test_resolve_subject "lib/class-fold.jq" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/class-fold.jq" \
  "$SCRIPT_DIR/../lib/class-fold.jq")" || exit 2
common_test_declare_subject "$CLASS_FOLD_SCRIPT"

PASSED=0
FAILED=0

TOP_WORKDIR="$(mktemp -d)"
cleanup() { [ -n "${TOP_WORKDIR:-}" ] && [ -d "$TOP_WORKDIR" ] && rm -rf "$TOP_WORKDIR"; }
trap cleanup EXIT

# --- build_scratch [--no-specs-dir] -- builds an isolated <scratch>/.claude/scripts/{...} tree
#     with every dependency the subject needs, echoes the scratch root on stdout. By default
#     also creates an empty <scratch>/specs/ directory (but NOT events.jsonl itself -- callers
#     write that, or omit it entirely for the absent-store case). ---
build_scratch() {
  local scratch
  scratch="$(mktemp -d -p "$TOP_WORKDIR")"
  mkdir -p "$scratch/.claude/scripts/lib" "$scratch/specs"
  cp "$SCRIPT_UNDER_TEST" "$scratch/.claude/scripts/conclusion-promotion-candidates.sh"
  cp "$EVENTS_QUERY_SCRIPT" "$scratch/.claude/scripts/events-query.sh"
  cp "$GUARD_SCRIPT" "$scratch/.claude/scripts/deploy-root-guard.sh"
  cp "$COMMON_SCRIPT" "$scratch/.claude/scripts/lib/common.sh"
  cp "$CLASS_FOLD_SCRIPT" "$scratch/.claude/scripts/lib/class-fold.jq"
  chmod +x "$scratch/.claude/scripts/conclusion-promotion-candidates.sh" "$scratch/.claude/scripts/events-query.sh"
  echo "$scratch"
}

# run_cpc <scratch> [args...] -- invokes conclusion-promotion-candidates.sh from the scratch's
# .claude tree, forwarding any further arguments.
run_cpc() {
  local scratch="$1"
  shift
  bash "$scratch/.claude/scripts/conclusion-promotion-candidates.sh" "$@"
}

# The gate's two named values, read from the script under test so no case restates either.
THRESHOLD="$(sed -n 's/^RECURRENCE_THRESHOLD=\([0-9][0-9]*\)$/\1/p' "$SCRIPT_UNDER_TEST")"
MAJOR_SEVERITIES="$(sed -n 's/^MAJOR_SEVERITIES="\(.*\)"$/\1/p' "$SCRIPT_UNDER_TEST")"

# write_event <events_file> <class> <severity_max> <session_id> <citations_json_array>
# <citations_remainder> -- appends one well-formed channel (b) conclusion_proposal_recorded
# event line directly (bypassing orchestrate-conclusion-aggregate.sh, which this suite does not
# depend on).
write_event() {
  local file="$1" class="$2" severity_max="$3" session_id="$4" citations="$5" remainder="$6"
  jq -c -n \
    --arg event_id "evt_$(date -u +%s%N)_$RANDOM" \
    --arg class "$class" --arg severity_max "$severity_max" --arg session_id "$session_id" \
    --argjson citations "$citations" --argjson remainder "$remainder" \
    '{
      event_id: $event_id, event_type: "conclusion_proposal_recorded", category: "milestone",
      timestamp: "2026-01-01T00:00:00Z", duration_seconds: null, session_id: $session_id,
      task: null, checkpoint: null, message: "fixture event",
      detail: {
        channel: "b", class: $class, citations: $citations, citations_remainder: $remainder,
        severity_max: $severity_max, suggested_channel_hints: [], orchestrator_channel: "b",
        override_rationale: null
      },
      error_ref: null, cwd: null, cc_session_id: null
    }' >> "$file"
}

# write_event_ch <events_file> <channel> <class> <severity_max> <session_id>
# <citations_json_array> -- write_event for either channel.
write_event_ch() {
  local file="$1" channel="$2" class="$3" severity_max="$4" session_id="$5" citations="$6"
  jq -c -n \
    --arg event_id "evt_$(date -u +%s%N)_$RANDOM" --arg channel "$channel" \
    --arg class "$class" --arg severity_max "$severity_max" --arg session_id "$session_id" \
    --argjson citations "$citations" \
    '{
      event_id: $event_id, event_type: "conclusion_proposal_recorded", category: "milestone",
      timestamp: "2026-01-01T00:00:00Z", duration_seconds: null, session_id: $session_id,
      task: null, checkpoint: null, message: "fixture event",
      detail: {
        channel: $channel, class: $class, citations: $citations, citations_remainder: 0,
        severity_max: $severity_max, suggested_channel_hints: [], orchestrator_channel: $channel,
        override_rationale: null
      },
      error_ref: null, cwd: null, cc_session_id: null
    }' >> "$file"
}

# group_field <reader_output> <canonical_class> <jq field expr> -- one field of one group.
group_field() {
  echo "$1" | jq -r --arg c "$2" "[.[] | select(.canonical_class == \$c)][0] | $3"
}

# =====================================================================================
# Case (a): recurrence ranking -- a class recorded across two invocations (sessions) ranks
# ahead of a singleton class, and the recurring group's count is exactly 2.
# =====================================================================================
{
  scratch="$(build_scratch)"
  ef="$scratch/specs/events.jsonl"
  write_event "$ef" "recurring class" "minor" "sess_1" '[{"task":1,"entry_id":"iss_1"}]' 0
  write_event "$ef" "recurring class" "minor" "sess_2" '[{"task":2,"entry_id":"iss_2"}]' 0
  write_event "$ef" "singleton class" "minor" "sess_3" '[{"task":3,"entry_id":"iss_3"}]' 0
  out="$(run_cpc "$scratch")"
  first_class="$(echo "$out" | jq -r '.[0].canonical_class')"
  first_count="$(echo "$out" | jq -r '.[0].count')"
  if [ "$first_class" = "recurring class" ] && [ "$first_count" = "2" ]; then
    common_test_pass "(a) recurrence-ranking: 'recurring class' (count=2) ranks ahead of the singleton"
  else
    common_test_fail "(a) recurrence-ranking: first_class=$first_class first_count=$first_count -- $out"
  fi
}

# =====================================================================================
# Case (b): absent event store -- no specs/events.jsonl at all -- yields [] on stdout and
# exit 0 (never an error), matching events-query.sh's own never-error-on-absence contract.
# =====================================================================================
{
  scratch="$(build_scratch)"
  rm -f "$scratch/specs/events.jsonl"
  out="$(run_cpc "$scratch")"
  rc=$?
  if [ "$rc" -eq 0 ] && [ "$out" = "[]" ]; then
    common_test_pass "(b) absent-store: emits [] and exits 0"
  else
    common_test_fail "(b) absent-store: rc=$rc out=[$out]"
  fi
}

# =====================================================================================
# Case (c): citations merge without loss -- two events of the same class, each carrying one
# citation and a nonzero citations_remainder, merge into one group whose citations[] holds
# BOTH entries and whose citations_remainder is their SUM.
# =====================================================================================
{
  scratch="$(build_scratch)"
  ef="$scratch/specs/events.jsonl"
  write_event "$ef" "merge class" "costly" "sess_1" '[{"task":10,"entry_id":"iss_10"}]' 3
  write_event "$ef" "merge class" "minor" "sess_2" '[{"task":20,"entry_id":"iss_20"}]' 2
  out="$(run_cpc "$scratch")"
  cite_count="$(echo "$out" | jq '[.[] | select(.canonical_class=="merge class")][0].citations | length')"
  has_both="$(echo "$out" | jq '[.[] | select(.canonical_class=="merge class")][0].citations | map(.task) | sort == [10,20]')"
  remainder_sum="$(echo "$out" | jq '[.[] | select(.canonical_class=="merge class")][0].citations_remainder')"
  sev_max="$(echo "$out" | jq -r '[.[] | select(.canonical_class=="merge class")][0].severity_max')"
  if [ "$cite_count" = "2" ] && [ "$has_both" = "true" ] && [ "$remainder_sum" = "5" ] && [ "$sev_max" = "costly" ]; then
    common_test_pass "(c) citations-merge-without-loss: both citations present, citations_remainder summed to 5, severity_max=costly"
  else
    common_test_fail "(c) citations-merge: cite_count=$cite_count has_both=$has_both remainder_sum=$remainder_sum sev_max=$sev_max -- $out"
  fi
}

# =====================================================================================
# Case (d) [no suppression]: a class recorded exactly once still appears in the output as a
# count-1 group, never dropped.
# =====================================================================================
{
  scratch="$(build_scratch)"
  ef="$scratch/specs/events.jsonl"
  write_event "$ef" "lone class" "minor" "sess_1" '[{"task":1,"entry_id":"iss_1"}]' 0
  out="$(run_cpc "$scratch")"
  lone_count="$(echo "$out" | jq '[.[] | select(.canonical_class=="lone class")][0].count')"
  total_groups="$(echo "$out" | jq 'length')"
  if [ "$lone_count" = "1" ] && [ "$total_groups" = "1" ]; then
    common_test_pass "(d) no-suppression: a count-1 group is present in the output"
  else
    common_test_fail "(d) no-suppression: lone_count=$lone_count total_groups=$total_groups -- $out"
  fi
}

# =====================================================================================
# Case (e): only channel (b) events are considered -- a channel (c) event recording the same
# class does NOT merge into or inflate the channel (b) group's count.
# =====================================================================================
{
  scratch="$(build_scratch)"
  ef="$scratch/specs/events.jsonl"
  write_event "$ef" "mixed channel class" "minor" "sess_1" '[{"task":1,"entry_id":"iss_1"}]' 0
  # A channel (c) event sharing the same class -- write_event is channel-(b)-only, so append a
  # channel (c) line directly.
  jq -c -n --arg event_id "evt_c_$(date -u +%s%N)_$RANDOM" '
    {
      event_id: $event_id, event_type: "conclusion_proposal_recorded", category: "milestone",
      timestamp: "2026-01-01T00:00:00Z", duration_seconds: null, session_id: "sess_c",
      task: null, checkpoint: null, message: "fixture channel c event",
      detail: {channel: "c", class: "mixed channel class", citations: [], citations_remainder: 0,
                severity_max: "minor", suggested_channel_hints: [], orchestrator_channel: "c",
                override_rationale: null},
      error_ref: null, cwd: null, cc_session_id: null
    }' >> "$ef"
  out="$(run_cpc "$scratch")"
  count="$(echo "$out" | jq '[.[] | select(.canonical_class=="mixed channel class")][0].count')"
  if [ "$count" = "1" ]; then
    common_test_pass "(e) channel-(b)-only: a same-class channel (c) event does not inflate the channel (b) group"
  else
    common_test_fail "(e) channel-(b)-only: count=$count -- $out"
  fi
}

# =====================================================================================
# Case (f): the two named values are readable from the script (every case below depends on it).
# =====================================================================================
{
  if [ -n "$THRESHOLD" ] && [ "$THRESHOLD" -ge 2 ] && [ -n "$MAJOR_SEVERITIES" ]; then
    common_test_pass "(f) named-values: RECURRENCE_THRESHOLD=$THRESHOLD and MAJOR_SEVERITIES=\"$MAJOR_SEVERITIES\" read from the script"
  else
    common_test_fail "(f) named-values: THRESHOLD=[$THRESHOLD] MAJOR_SEVERITIES=[$MAJOR_SEVERITIES] -- expected an integer of at least 2 and a non-empty list"
  fi
}

# =====================================================================================
# Case (g): threshold boundary -- a minor cause recorded in one run fewer than the threshold is
# present and not actionable; one recorded in exactly the threshold's number of runs is.
# =====================================================================================
{
  scratch="$(build_scratch)"
  ef="$scratch/specs/events.jsonl"
  i=1
  while [ "$i" -le "$THRESHOLD" ]; do
    write_event "$ef" "at threshold" "minor" "sess_$i" '[]' 0
    [ "$i" -lt "$THRESHOLD" ] && write_event "$ef" "below threshold" "minor" "sess_$i" '[]' 0
    i=$((i + 1))
  done
  out="$(run_cpc "$scratch")"
  at="$(group_field "$out" "at threshold" '"\(.run_count) \(.actionable)"')"
  below="$(group_field "$out" "below threshold" '"\(.run_count) \(.actionable)"')"
  if [ "$at" = "$THRESHOLD true" ] && [ "$below" = "$((THRESHOLD - 1)) false" ]; then
    common_test_pass "(g) threshold-boundary: run_count=$THRESHOLD is actionable, run_count=$((THRESHOLD - 1)) is present and not"
  else
    common_test_fail "(g) threshold-boundary: at=[$at] below=[$below] -- $out"
  fi
}

# =====================================================================================
# Case (h): severity -- a single-run group of each major severity is actionable; a single-run
# minor group is present (no suppression) and not actionable.
# =====================================================================================
{
  scratch="$(build_scratch)"
  ef="$scratch/specs/events.jsonl"
  n=0
  for sev in $MAJOR_SEVERITIES; do
    n=$((n + 1))
    write_event "$ef" "major $sev" "$sev" "sess_major_$n" '[]' 0
  done
  write_event "$ef" "lone minor" "minor" "sess_minor" '[]' 0
  out="$(run_cpc "$scratch")"
  ok=1
  for sev in $MAJOR_SEVERITIES; do
    [ "$(group_field "$out" "major $sev" '"\(.run_count) \(.actionable)"')" = "1 true" ] || ok=0
  done
  minor="$(group_field "$out" "lone minor" '"\(.count) \(.run_count) \(.actionable)"')"
  if [ "$ok" = "1" ] && [ "$n" -ge 1 ] && [ "$minor" = "1 1 false" ]; then
    common_test_pass "(h) severity: each single-run major group is actionable; the single-run minor group is present and not"
  else
    common_test_fail "(h) severity: ok=$ok n=$n minor=[$minor] -- $out"
  fi
}

# =====================================================================================
# Case (i): run_count counts across channels -- a class recorded once in channel (b) and in
# further runs only in channel (c) reaches the threshold in the default channel-(b) output,
# while that group's own count and distinct_session_count stay channel-(b)-only.
# =====================================================================================
{
  scratch="$(build_scratch)"
  ef="$scratch/specs/events.jsonl"
  write_event_ch "$ef" b "cross channel" "minor" "sess_1" '[]'
  i=2
  while [ "$i" -le "$THRESHOLD" ]; do
    write_event_ch "$ef" c "cross channel" "minor" "sess_$i" '[]'
    i=$((i + 1))
  done
  out="$(run_cpc "$scratch")"
  got="$(group_field "$out" "cross channel" '"\(.count) \(.distinct_session_count) \(.run_count) \(.actionable)"')"
  if [ "$got" = "1 1 $THRESHOLD true" ]; then
    common_test_pass "(i) cross-channel run_count: count=1 in channel (b), run_count=$THRESHOLD across channels, actionable"
  else
    common_test_fail "(i) cross-channel run_count: got=[$got] -- $out"
  fi
}

# =====================================================================================
# Case (j): --channel selects what it says -- c returns only channel (c) events, all returns
# both, and a value outside b|c|all is a usage error.
# =====================================================================================
{
  scratch="$(build_scratch)"
  ef="$scratch/specs/events.jsonl"
  write_event_ch "$ef" b "select class" "minor" "sess_1" '[]'
  write_event_ch "$ef" c "select class" "minor" "sess_2" '[]'
  write_event_ch "$ef" c "select class" "minor" "sess_3" '[]'
  write_event_ch "$ef" c "only in c" "minor" "sess_3" '[]'
  out_b="$(run_cpc "$scratch" --channel b)"
  out_c="$(run_cpc "$scratch" --channel c)"
  out_all="$(run_cpc "$scratch" --channel all)"
  run_cpc "$scratch" --channel x >/dev/null 2>&1
  bad_rc=$?
  got="$(group_field "$out_b" "select class" .count) $(echo "$out_b" | jq length) $(group_field "$out_c" "select class" .count) $(echo "$out_c" | jq length) $(group_field "$out_all" "select class" .count) $(echo "$out_all" | jq length)"
  if [ "$got" = "1 1 2 2 3 2" ] && [ "$bad_rc" -eq 1 ]; then
    common_test_pass "(j) --channel: b, c and all each select their own events; an unknown value exits 1"
  else
    common_test_fail "(j) --channel: got=[$got] (want 1 1 2 2 3 2) bad_rc=$bad_rc"
  fi
}

# write_causes <file> -- a delivery-cause-report.sh --format json excerpt in that report's own
# shape: one cause evidenced by two ledger entries, one residue evidenced by a third.
write_causes() {
  jq -n '{
    schema: "fixture",
    causes: [
      {id: "territory-contention", name: "territory contention",
       evidence: [{id: "iss_1_aaaaaa", source: "task-local", rule: "fixture"},
                  {id: "iss_2_bbbbbb", source: "task-local", rule: "fixture"}]},
      {id: "gate-ordering", name: "gate ordering", evidence: []}
    ],
    residues: [
      {id: "delivery-unassigned", evidence: [{id: "iss_3_cccccc", source: "task-local", rule: "fixture"}]}
    ]
  }' > "$1"
}

# =====================================================================================
# Case (k): --causes-json re-keys by delivery cause -- two differently-classed events whose
# citations are evidence of one cause group under that cause's id; an event citing only a
# residue's evidence, one citing nothing the report knows, and one whose citations are not
# more than half in the cause all stay class-keyed. Without the flag nothing is re-keyed.
# =====================================================================================
{
  scratch="$(build_scratch)"
  ef="$scratch/specs/events.jsonl"
  cj="$scratch/causes.json"
  write_causes "$cj"
  write_event_ch "$ef" b "alpha" "minor" "sess_1" '[{"task":1,"entry_id":"iss_1_aaaaaa"}]'
  write_event_ch "$ef" b "beta" "minor" "sess_2" '[{"task":2,"entry_id":"iss_2_bbbbbb"}]'
  write_event_ch "$ef" b "gamma" "minor" "sess_3" '[{"task":3,"entry_id":"iss_3_cccccc"}]'
  write_event_ch "$ef" b "delta" "minor" "sess_4" '[{"task":4,"entry_id":"iss_4_dddddd"}]'
  write_event_ch "$ef" b "epsilon" "minor" "sess_5" '[{"task":5,"entry_id":"iss_1_aaaaaa"},{"task":5,"entry_id":"iss_4_dddddd"}]'
  out="$(run_cpc "$scratch" --causes-json "$cj")"
  plain="$(run_cpc "$scratch")"
  cause="$(echo "$out" | jq -c '[.[] | select(.cause_source == "delivery_cause")] | map([.cause_key, .count, .run_count, .class_variants])')"
  class_keyed="$(echo "$out" | jq -c '[.[] | select(.cause_source == "class") | .cause_key] | sort')"
  plain_sources="$(echo "$plain" | jq -c '[.[].cause_source] | unique')"
  plain_groups="$(echo "$plain" | jq length)"
  if [ "$cause" = '[["territory-contention",2,2,["alpha","beta"]]]' ] \
     && [ "$class_keyed" = '["delta","epsilon","gamma"]' ] \
     && [ "$plain_sources" = '["class"]' ] && [ "$plain_groups" = "5" ]; then
    common_test_pass "(k) --causes-json: two classes citing one cause's evidence group under its id; residue, unknown and non-majority citations stay class-keyed"
  else
    common_test_fail "(k) --causes-json: cause=$cause class_keyed=$class_keyed plain_sources=$plain_sources plain_groups=$plain_groups"
  fi
}

# =====================================================================================
# Case (l): an unusable --causes-json file is an error exit with nothing on stdout -- never a
# silent fall back to class keys. Three shapes: absent, not JSON, JSON with no causes array.
# =====================================================================================
{
  scratch="$(build_scratch)"
  ef="$scratch/specs/events.jsonl"
  write_event "$ef" "any class" "minor" "sess_1" '[]' 0
  echo "not json {" > "$scratch/garbage.json"
  echo '{"residues": []}' > "$scratch/no-causes.json"
  ok=1
  for f in "$scratch/absent.json" "$scratch/garbage.json" "$scratch/no-causes.json"; do
    out="$(run_cpc "$scratch" --causes-json "$f" 2>/dev/null)"
    rc=$?
    { [ "$rc" -ge 1 ] && [ -z "$out" ]; } || ok=0
  done
  if [ "$ok" = "1" ]; then
    common_test_pass "(l) unusable --causes-json: absent, unparseable and causes-less files each exit non-zero with empty stdout"
  else
    common_test_fail "(l) unusable --causes-json: at least one shape exited 0 or wrote a result (last rc=$rc out=[$out])"
  fi
}

echo ""
echo "=== Results: $PASSED passed, $FAILED failed ==="
if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
