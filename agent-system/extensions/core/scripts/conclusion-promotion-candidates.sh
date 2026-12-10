#!/usr/bin/env bash
# conclusion-promotion-candidates.sh - Cross-invocation channel (b) promotion-candidate reader.
#
# The conclusion stage (context/contracts/conclusion-stage.md) records every channel (b)
# "agent-system change" proposal as a conclusion_proposal_recorded event, once per invocation,
# and nothing reads back across invocations today -- a reproducible defect recorded as channel
# (b) evidence in two separate sessions is two separate, un-linked events, and recurrence (the
# whole reason the evidence is worth keeping) is invisible. This script is that missing reader:
# it groups every channel (b) conclusion_proposal_recorded event across the FULL event history
# by canonical class and ranks the groups by recurrence, so a later, operator-gated promotion
# step (never this script, never the conclusion stage itself) can surface the classes most worth
# turning into an open task.
#
# This script NEVER fires anything of its own accord and is NEVER invoked from inside the
# conclusion stage -- it is a later, separate, foreground reader, consumed deliberately by
# whatever promotion surface decides to call it (see context/patterns/telemetry-meta-submode.md).
# Promotion itself (deciding to create a task, de-duplicating against the backlog) is
# deliberately out of scope here; this script only reads, groups, and ranks.
#
# Usage:
#   conclusion-promotion-candidates.sh
#       Reads every conclusion_proposal_recorded event via the mandated access path
#       (events-query.sh --event-type conclusion_proposal_recorded --format json-array -- never
#       a hand-rolled jq against the raw specs/events.jsonl store), filters to
#       detail.channel == "b", groups by canonical class (scripts/lib/class-fold.jq's
#       canon_class, consulting that module's own curated alias table), and emits a JSON array
#       on stdout, one object per group, ranked by recurrence count descending (ties broken by
#       severity_max descending, then canonical class ascending for determinism). NO
#       SUPPRESSION: a count-1 (non-recurring) group is ranked lowest but always present, never
#       dropped -- matching audit-task-proposals.sh's own stated no-suppression posture.
#   conclusion-promotion-candidates.sh --help
#       Show this usage and exit 1 (matching events-query.sh's own --help exit status).
#
# Per-group output fields:
#   canonical_class          The folded, alias-resolved class key groups are grouped by.
#   class                    Representative RAW spelling for the group (most_frequent_raw,
#                            lexicographically-smallest-wins tie-break) -- the same convention
#                            orchestrate-conclusion-aggregate.sh uses for its own "class" field.
#   class_variants           Every distinct raw spelling seen in this group (auditable merge).
#   count                    Recurrence count: how many conclusion_proposal_recorded events
#                            (one per invocation that recorded this class) fell into this group.
#   distinct_session_count   Count of distinct session_id values across the group's events.
#   severity_max             The maximum detail.severity_max across the group.
#   citations                Merged {task, entry_id} citation objects across every event in the
#                            group (concatenation, not deduplicated -- each event's own
#                            citations[] was already independently truncated/deduplicated by
#                            the conclusion stage at record time).
#   citations_remainder      Sum of every event's own detail.citations_remainder.
#   event_ids                The source conclusion_proposal_recorded event_id values this group
#                            was built from (auditable back to specs/events.jsonl).
#
# Absent or empty specs/events.jsonl: emits [] and exits 0, matching events-query.sh's own
# never-error-on-absence contract -- this script never errors because the store does not exist
# yet or holds no matching events.
#
# Exit codes: 0 - success (including the empty-result case); 1 - usage error; non-zero (jq's
# own) - the class-fold.jq module could not be loaded, reported loudly rather than risking an
# unrendered or inconsistently-normalized result.

set -euo pipefail

usage() {
  cat >&2 <<'USAGE'
Usage: conclusion-promotion-candidates.sh
  Reads every channel (b) conclusion_proposal_recorded event across the full specs/events.jsonl
  history, groups by canonical class, ranks by recurrence (descending; ties broken by
  severity_max descending, then canonical class ascending), and emits a JSON array on stdout.
  No suppression: a count-1 group is always present, ranked lowest.
USAGE
  exit 1
}

while [ $# -gt 0 ]; do
  case "$1" in
    -h|--help) usage ;;
    *) echo "error: unknown argument: $1" >&2; usage ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
[[ -n "${REPO_ROOT:-}" ]] || . "$SCRIPT_DIR/deploy-root-guard.sh" || exit 1

CLASS_FOLD_LIB_DIR="$SCRIPT_DIR/lib"
if ! jq -n -L "$CLASS_FOLD_LIB_DIR" 'import "class-fold" as cf; "probe-ok"' >/dev/null 2>&1; then
  echo "ERROR: conclusion-promotion-candidates.sh: could not load the class-fold jq module from -L \"$CLASS_FOLD_LIB_DIR\" (expected \"$CLASS_FOLD_LIB_DIR/class-fold.jq\"). Refusing to emit a result rather than risk an unrendered or inconsistently-normalized one." >&2
  exit 1
fi

events_json="$(bash "$SCRIPT_DIR/events-query.sh" --event-type conclusion_proposal_recorded --format json-array)"

jq -L "$CLASS_FOLD_LIB_DIR" -c \
  '
  import "class-fold" as cf;

  def sev_rank: if . == "blocking" then 3 elif . == "costly" then 2 elif . == "minor" then 1 else 0 end;
  def sev_label: if . == 3 then "blocking" elif . == 2 then "costly" elif . == 1 then "minor" else "none" end;

  . as $events
  | ($events | map(select((.detail.channel // null) == "b"))) as $channel_b
  | (
      $channel_b
      | group_by(.detail.class | cf::canon_class)
      | map(
          . as $group
          | ($group | map(.detail.class)) as $raw_classes
          | ($group | map(.detail.citations // []) | add // []) as $all_citations
          | ($group | map(.detail.citations_remainder // 0) | add) as $cite_remainder
          | {
              canonical_class: ($raw_classes[0] | cf::canon_class),
              class: cf::most_frequent_raw($raw_classes),
              class_variants: ($raw_classes | unique),
              count: ($group | length),
              distinct_session_count: ($group | map(.session_id) | unique | length),
              severity_max: ($group | map(.detail.severity_max | sev_rank) | max | sev_label),
              citations: $all_citations,
              citations_remainder: $cite_remainder,
              event_ids: ($group | map(.event_id))
            }
        )
      | sort_by(.canonical_class)
      | sort_by(-(.severity_max | sev_rank))
      | sort_by(-(.count))
    )
  ' <<< "$events_json"

exit 0
