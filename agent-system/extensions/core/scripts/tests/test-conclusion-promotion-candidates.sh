#!/usr/bin/env bash
# test-conclusion-promotion-candidates.sh - Regression suite for
# conclusion-promotion-candidates.sh, proving the load-bearing claims mechanically: a class
# recurring across two invocations ranks ahead of a singleton; an absent event store yields []
# and exit 0; citations merge across the grouped events without loss; and a count-1 group is
# present in the output rather than suppressed (no suppression).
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

# run_cpc <scratch> -- invokes conclusion-promotion-candidates.sh from the scratch's .claude tree.
run_cpc() {
  local scratch="$1"
  bash "$scratch/.claude/scripts/conclusion-promotion-candidates.sh"
}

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

echo ""
echo "=== Results: $PASSED passed, $FAILED failed ==="
if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
