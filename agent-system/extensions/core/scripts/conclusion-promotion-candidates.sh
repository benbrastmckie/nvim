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
#   conclusion-promotion-candidates.sh [--channel b|c|all] [--causes-json FILE]
#       Reads every conclusion_proposal_recorded event via the mandated access path
#       (events-query.sh --event-type conclusion_proposal_recorded --format json-array -- never
#       a hand-rolled jq against the raw specs/events.jsonl store), keeps the events of the
#       selected channel, groups them by cause key, and emits a JSON array on stdout, one object
#       per group, ranked by recurrence count descending (ties broken by severity_max
#       descending, then cause key ascending for determinism). NO SUPPRESSION: no group is
#       dropped under any flag -- a count-1 group is ranked lowest but always present, and a
#       group below the gate is marked by its `actionable` field, never removed.
#     --channel b|c|all   Which channel's events form the groups (default: b).
#     --causes-json FILE  The output of `delivery-cause-report.sh --format json`. An event more
#                         than half of whose cited entry ids are evidence of one delivery cause
#                         (a row of that file's `causes`; a residue never re-keys) takes that
#                         cause's id as its cause key; every other event, and every event when
#                         this flag is absent, is keyed by its canonical class
#                         (scripts/lib/class-fold.jq's canon_class). The file is taken as an
#                         argument because producing it reads the whole issue ledger and takes
#                         seconds. An unreadable or unparseable FILE is an error exit, never a
#                         silent fall back to class keys.
#   conclusion-promotion-candidates.sh --help
#       Show this usage and exit 1 (matching events-query.sh's own --help exit status).
#
# Per-group output fields:
#   canonical_class          The folded, alias-resolved class of the group's representative
#                            spelling (the group's own key whenever cause_source is "class").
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
#   cause_key                The key the group is grouped by: a delivery cause id or a
#                            canonical class.
#   cause_source             "delivery_cause" or "class" -- which of the two cause_key is.
#   run_count                Count of distinct session_id values in which this cause key was
#                            recorded in ANY channel, whatever --channel selects.
#   actionable               The gate of context/standards/cause-first-response.md: true when
#                            severity_max is one of MAJOR_SEVERITIES or run_count reaches
#                            RECURRENCE_THRESHOLD (both named below).
#
# Absent or empty specs/events.jsonl: emits [] and exits 0, matching events-query.sh's own
# never-error-on-absence contract -- this script never errors because the store does not exist
# yet or holds no matching events.
#
# Exit codes: 0 - success (including the empty-result case); 1 - usage error, an unusable
# --causes-json file, or the class-fold.jq module could not be loaded (reported loudly rather
# than risking an unrendered or inconsistently-normalized result).

set -euo pipefail

# The gate's two named values. context/standards/cause-first-response.md names them and states
# neither; a surface that needs the gate reads each group's `actionable` field.
#
# RECURRENCE_THRESHOLD is chosen by one rule: the lowest run count k at which the causes
# recorded in k runs went on to be recorded in a further run clearly more often than not, read
# as a share of at least 0.55 -- a share nearer one half than that is a coin flip and does not
# qualify. Re-derive it before changing it; this prints, per k, how many cause keys reached k
# runs and the share of those that reached a further one:
#   conclusion-promotion-candidates.sh --channel all \
#       --causes-json <(delivery-cause-report.sh --format json) \
#     | jq '[.[].run_count] as $r | [range(1; 9)] | map(. as $k
#         | ($r | map(select(. >= $k)) | length) as $at | select($at > 0)
#         | {k: $k, causes: $at, recurred: (($r | map(select(. > $k)) | length) / $at)})'
RECURRENCE_THRESHOLD=3
# MAJOR_SEVERITIES: the rungs of context/formats/issue-log.md's severity scale that make a
# single-run cause actionable. Space-separated.
MAJOR_SEVERITIES="costly blocking"

usage() {
  cat >&2 <<'USAGE'
Usage: conclusion-promotion-candidates.sh [--channel b|c|all] [--causes-json FILE]
  Reads the conclusion_proposal_recorded events of the selected channel (default: b) across the
  full specs/events.jsonl history, groups by cause key (a delivery cause where --causes-json
  assigns one, otherwise the canonical class), ranks by recurrence (descending; ties broken by
  severity_max descending, then cause key ascending), and emits a JSON array on stdout.
  No suppression: every group is present; `actionable` marks the ones that pass the gate.
USAGE
  exit 1
}

CHANNEL="b"
CAUSES_JSON=""
while [ $# -gt 0 ]; do
  case "$1" in
    -h|--help) usage ;;
    --channel)
      [ $# -ge 2 ] || { echo "error: --channel needs a value" >&2; usage; }
      CHANNEL="$2"; shift 2 ;;
    --causes-json)
      [ $# -ge 2 ] || { echo "error: --causes-json needs a file" >&2; usage; }
      CAUSES_JSON="$2"; shift 2 ;;
    *) echo "error: unknown argument: $1" >&2; usage ;;
  esac
done
case "$CHANNEL" in
  b|c|all) ;;
  *) echo "error: --channel must be b, c or all (got: $CHANNEL)" >&2; usage ;;
esac

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
[[ -n "${REPO_ROOT:-}" ]] || . "$SCRIPT_DIR/deploy-root-guard.sh" || exit 1

CLASS_FOLD_LIB_DIR="$SCRIPT_DIR/lib"
if ! jq -n -L "$CLASS_FOLD_LIB_DIR" 'import "class-fold" as cf; "probe-ok"' >/dev/null 2>&1; then
  echo "ERROR: conclusion-promotion-candidates.sh: could not load the class-fold jq module from -L \"$CLASS_FOLD_LIB_DIR\" (expected \"$CLASS_FOLD_LIB_DIR/class-fold.jq\"). Refusing to emit a result rather than risk an unrendered or inconsistently-normalized one." >&2
  exit 1
fi

# entry_cause: {"<ledger entry id>": "<delivery cause id>"} from --causes-json, {} without it.
entry_cause='{}'
if [ -n "$CAUSES_JSON" ]; then
  if ! entry_cause="$(jq -c '
        if (.causes | type) == "array" then . else error("no causes array") end
        | reduce (.causes[] | .id as $c | (.evidence // [])[] | {id: .id, c: $c}) as $e ({}; .[$e.id] = $e.c)
      ' "$CAUSES_JSON" 2>/dev/null)"; then
    echo "ERROR: conclusion-promotion-candidates.sh: --causes-json \"$CAUSES_JSON\" is unreadable or is not delivery-cause-report.sh --format json output. Refusing to fall back to class keys." >&2
    exit 1
  fi
fi

events_json="$(bash "$SCRIPT_DIR/events-query.sh" --event-type conclusion_proposal_recorded --format json-array)"

jq -L "$CLASS_FOLD_LIB_DIR" -c \
  --arg channel "$CHANNEL" --arg major "$MAJOR_SEVERITIES" \
  --argjson threshold "$RECURRENCE_THRESHOLD" --slurpfile entry_cause <(printf '%s\n' "$entry_cause") \
  '
  import "class-fold" as cf;

  def sev_rank: if . == "blocking" then 3 elif . == "costly" then 2 elif . == "minor" then 1 else 0 end;
  def sev_label: if . == 3 then "blocking" elif . == 2 then "costly" elif . == 1 then "minor" else "none" end;

  $entry_cause[0] as $ec
  | ($major | split(" ")) as $major_severities
  # Key every event of every channel: run_count is counted across channels.
  | map(
      . as $e
      | [($e.detail.citations // [])[] | .entry_id] as $ids
      | ([$ids[] | $ec[. // ""] // empty] | group_by(.) | map({c: .[0], n: length}) | sort_by(-.n) | .[0]) as $top
      | if $top and ($top.n * 2) > ($ids | length)
        then $e + {cause: ["delivery_cause", $top.c]}
        else $e + {cause: ["class", ($e.detail.class | cf::canon_class)]}
        end
    ) as $keyed
  | ($keyed | group_by(.cause)
     | map({key: (.[0].cause | join(":")), value: (map(.session_id) | unique | length)})
     | from_entries) as $runs
  | $keyed
  | map(select($channel == "all" or (.detail.channel // null) == $channel))
  | group_by(.cause)
  | map(
      . as $group
      | ($group | map(.detail.class)) as $raw_classes
      | ($group | map(.detail.citations // []) | add // []) as $all_citations
      | ($group | map(.detail.citations_remainder // 0) | add) as $cite_remainder
      | ($group | map(.detail.severity_max | sev_rank) | max | sev_label) as $sev
      | $runs[$group[0].cause | join(":")] as $run_count
      | {
          canonical_class: (cf::most_frequent_raw($raw_classes) | cf::canon_class),
          class: cf::most_frequent_raw($raw_classes),
          class_variants: ($raw_classes | unique),
          count: ($group | length),
          distinct_session_count: ($group | map(.session_id) | unique | length),
          severity_max: $sev,
          citations: $all_citations,
          citations_remainder: $cite_remainder,
          event_ids: ($group | map(.event_id)),
          cause_key: $group[0].cause[1],
          cause_source: $group[0].cause[0],
          run_count: $run_count,
          actionable: (any($major_severities[]; . == $sev) or $run_count >= $threshold)
        }
    )
  | sort_by([.cause_key, .cause_source])
  | sort_by(-(.severity_max | sev_rank))
  | sort_by(-(.count))
  ' <<< "$events_json"

exit 0
