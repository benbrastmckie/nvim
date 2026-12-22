#!/usr/bin/env bash
# replay-implemented.sh - replay the last recorded conclusion stages through the DEPLOYED
# promotion reader (task 902, Phase 3; plan decision D7).
#
# Read-only apart from its own scratch directory and its one output file.
#
# Usage:
#   replay-implemented.sh [OUTPUT_JSON]        (default: replay-implemented.json beside this file)
#   REPLAY_LAST=N replay-implemented.sh ...    (default: 10)
#
# Method:
#   1. Read every conclusion_proposal_recorded event through events-query.sh, and produce the
#      delivery-cause JSON once.
#   2. Order the recorded runs (distinct session_id) by first event.
#   3. For the run before the last N and for each of the last N, build a scratch root whose
#      specs/events.jsonl holds every such event up to and including that run, and call the
#      deployed reader on it with --channel all --causes-json. events-query.sh resolves its
#      store from its own location and ignores REPO_ROOT, so each scratch root carries a
#      byte-for-byte copy of the deployed reader and its four dependencies under .claude/scripts/
#      and the reader is run from there.
#   4. For each of the last N runs, take the causes that run recorded and sort each one:
#        new            actionable in this snapshot, not actionable in the snapshot before it,
#                       and no non-terminal answering task in the delivery-cause JSON
#        attached       actionable in this snapshot, and either already actionable in the
#                       snapshot before it or already answered by a non-terminal task
#        recorded_only  not actionable in this snapshot
#   5. Check each run's "before" total against a direct count of that run's events.
#
# Assumptions the reader of the output must carry (also written into the output):
#   - A standing record never closes: once a cause is actionable it stays a record to attach to.
#   - Class-level cause keys under-merge, so "new" is an upper bound.
#   - Answering-task status is read as it stands now, not as it stood when each run ended.

set -euo pipefail

REPO="$(git rev-parse --show-toplevel)"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT="${1:-$HERE/replay-implemented.json}"
LAST="${REPLAY_LAST:-10}"
DEPLOYED="$REPO/.claude/scripts"
READER="$DEPLOYED/conclusion-promotion-candidates.sh"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

( cd "$REPO" && bash .claude/scripts/events-query.sh \
    --event-type conclusion_proposal_recorded --format jsonl ) > "$work/cpr.jsonl"
( cd "$REPO" && bash .claude/scripts/delivery-cause-report.sh --format json ) > "$work/causes.json"

jq -s -c 'group_by(.session_id)
          | map({session: .[0].session_id, first: (map(.timestamp) | min)})
          | sort_by(.first)' "$work/cpr.jsonl" > "$work/runs.json"
n="$(jq length "$work/runs.json")"
if [ "$n" -le "$LAST" ]; then
  echo "replay-implemented.sh: only $n recorded runs; need more than $LAST" >&2
  exit 1
fi

# Delivery causes that a non-terminal task already answers, as the dispositions record stands now.
jq -c '[.causes[]
        | select(any((.disposition_detail.tasks // [])[];
                     (.answers == true)
                     and ((.status == "completed" or .status == "abandoned" or .status == "expanded") | not)))
        | .id]' "$work/causes.json" > "$work/answered.json"

snapshot() {   # snapshot <run index> -> writes $work/snap-<i>.json
  local i="$1" root="$work/root-$1"
  mkdir -p "$root/specs" "$root/.claude/scripts/lib"
  cp "$READER" "$DEPLOYED/events-query.sh" "$DEPLOYED/deploy-root-guard.sh" "$root/.claude/scripts/"
  cp "$DEPLOYED/lib/common.sh" "$DEPLOYED/lib/class-fold.jq" "$root/.claude/scripts/lib/"
  jq -c --slurpfile runs "$work/runs.json" --argjson i "$i" '
      ($runs[0][0:($i + 1)] | map(.session)) as $keep
      | select(.session_id as $s | $keep | index($s))' "$work/cpr.jsonl" > "$root/specs/events.jsonl"
  bash "$root/.claude/scripts/conclusion-promotion-candidates.sh" \
    --channel all --causes-json "$work/causes.json" > "$work/snap-$i.json"
}

first=$((n - LAST - 1))
snapshot "$first"
: > "$work/rows.jsonl"
i=$((first + 1))
while [ "$i" -lt "$n" ]; do
  snapshot "$i"
  session="$(jq -r --argjson i "$i" '.[$i].session' "$work/runs.json")"
  direct="$( ( cd "$REPO" && bash .claude/scripts/events-query.sh \
      --event-type conclusion_proposal_recorded --format jsonl ) \
      | jq -c --arg s "$session" 'select(.session_id == $s)' | wc -l)"
  jq -c -n --arg session "$session" --argjson i "$i" --argjson direct "$direct" \
     --slurpfile runs "$work/runs.json" --slurpfile answered "$work/answered.json" \
     --slurpfile cur "$work/snap-$i.json" --slurpfile prev "$work/snap-$((i - 1)).json" \
     --slurpfile events "$work/root-$i/specs/events.jsonl" '
    ($events | map(select(.session_id == $session))) as $mine
    | ($mine | map(.event_id)) as $ids
    | ($prev[0] | map(select(.actionable) | (.cause_source + ":" + .cause_key))) as $prev_actionable
    | ($cur[0]
       | map(select(any(.event_ids[]; . as $e | $ids | index($e))))
       | map(. as $g
             | ($g.cause_source + ":" + $g.cause_key) as $key
             | {cause_key: $g.cause_key, cause_source: $g.cause_source,
                run_count: $g.run_count, severity_max: $g.severity_max,
                proposals_this_run: ([$g.event_ids[] | select(. as $e | $ids | index($e))] | length),
                disposition:
                  (if ($g.actionable | not) then "recorded_only"
                   elif ($prev_actionable | index($key)) then "attached"
                   elif ($g.cause_source == "delivery_cause" and ($answered[0] | index($g.cause_key))) then "attached"
                   else "new" end)})) as $causes
    | def causes_of($d): $causes | map(select(.disposition == $d));
      def props_of($d): causes_of($d) | map(.proposals_this_run) | add // 0;
      {
        session: $session,
        first_event: $runs[0][$i].first,
        before: {channel_b: ($mine | map(select(.detail.channel == "b")) | length),
                 channel_c: ($mine | map(select(.detail.channel == "c")) | length),
                 total: ($mine | length)},
        before_matches_direct_count: (($mine | length) == $direct),
        causes_recorded: ($causes | length),
        after: {
          new_actionable_causes: (causes_of("new") | length),
          attached_causes: (causes_of("attached") | length),
          attached_proposals: props_of("attached"),
          recorded_only_causes: (causes_of("recorded_only") | length),
          recorded_only_proposals: props_of("recorded_only")
        },
        new: (causes_of("new") | map({cause_key, cause_source, run_count, severity_max, proposals_this_run})),
        attached: (causes_of("attached") | map(.cause_key) | sort),
        recorded_only: (causes_of("recorded_only") | map(.cause_key) | sort)
      }' >> "$work/rows.jsonl"
  i=$((i + 1))
done

threshold="$(sed -n 's/^RECURRENCE_THRESHOLD=\([0-9][0-9]*\)$/\1/p' "$READER")"
major="$(sed -n 's/^MAJOR_SEVERITIES="\(.*\)"$/\1/p' "$READER")"

jq -s --argjson n "$n" --arg threshold "$threshold" --arg major "$major" \
   --arg reader "${READER#"$REPO"/}" --arg head "$(git -C "$REPO" rev-parse --short HEAD)" \
   --slurpfile live "$work/snap-$((n - 1)).json" \
   --argjson snapshot_sizes "$(jq -c -n --argjson a "$(jq '[.[].count] | add' "$work/snap-$first.json")" \
       --argjson b "$(jq '[.[].count] | add' "$work/snap-$((n - 1)).json")" \
       '{before_the_window: $a, after_the_last_run: $b}')" '
  {
    reader: $reader,
    repository_head: $head,
    gate: {recurrence_threshold: ($threshold | tonumber), major_severities: ($major | split(" "))},
    runs_recorded: $n,
    window: {first_event_of_first_run: .[0].first_event, first_event_of_last_run: .[-1].first_event},
    assumptions: [
      "A standing record never closes: a cause actionable in an earlier snapshot is a record to attach to.",
      "Class-level cause keys under-merge, so the new counts are an upper bound.",
      "Answering-task status is read as it stands now, not as it stood when each run ended.",
      "Each snapshot store holds the conclusion_proposal_recorded events only; the reader reads no other event type."
    ],
    snapshot_proposals: $snapshot_sizes,
    runs: .,
    totals: {
      before: {channel_b: (map(.before.channel_b) | add), channel_c: (map(.before.channel_c) | add),
               total: (map(.before.total) | add)},
      causes_recorded: (map(.causes_recorded) | add),
      new_actionable_causes: (map(.after.new_actionable_causes) | add),
      attached_causes: (map(.after.attached_causes) | add),
      attached_proposals: (map(.after.attached_proposals) | add),
      recorded_only_causes: (map(.after.recorded_only_causes) | add),
      recorded_only_proposals: (map(.after.recorded_only_proposals) | add),
      every_before_matches_direct_count: (map(.before_matches_direct_count) | all)
    },
    live_store: {
      groups: ($live[0] | length),
      actionable: ($live[0] | map(select(.actionable)) | length),
      below_gate: ($live[0] | map(select(.actionable | not)) | length),
      delivery_cause_groups: ($live[0] | map(select(.cause_source == "delivery_cause")
                                             | {cause_key, count, run_count, actionable}))
    }
  }' "$work/rows.jsonl" > "$OUT"

echo "wrote $OUT"
