#!/usr/bin/env bash
# delivery-cause-report.sh - Read-only per-cause reader over the issue ledger.
#
# The issue ledger records every clash an agent or a script hit; nothing in it says what caused
# a clash. This script is the reader that does: it assigns every ledger entry to exactly one of
# six falsifiably defined delivery causes, to one named residue, or to the counted
# not-delivery-shaped total, and aggregates per cause. The taxonomy, the rule table and the
# provenance rule are data in scripts/lib/delivery-cause.jq; this script only reads, classifies,
# aggregates and renders.
#
# READ-ONLY, WITHOUT EXCEPTION: this script writes no file, appends to no log, calls no writer
# script, and creates no task. Its only output is stdout (the report) and stderr (diagnostics).
# A count never changes its exit status: friction is a signal to explain, not a thing to block
# on, so no gate may be built on this script's exit code.
#
# Usage:
#   delivery-cause-report.sh [--format json|text]
#       --format json (default)  One JSON object on stdout.
#       --format text            A fixed-order plain-text rendering of the same object.
#   delivery-cause-report.sh --help
#       Show usage and exit 1.
#
# Sources, each read in one tolerant pass under REPO_ROOT and labelled in the output:
#   central             specs/central-errors.jsonl          The cross-repo envelope log.
#   central-rotated     specs/central-errors.jsonl.1        Its single prior generation.
#   task-local          specs/*/issues.jsonl                This repository's own task logs.
#   task-local-archive  specs/archive/*/issues.jsonl        The same, for archived tasks.
# The central log skips the repository that owns it by construction, and a repository that does
# not own it holds none, so the central and task-local sets never overlap. An absent source is
# reported as absent, never as an error. A line that does not parse is counted per source and
# skipped, never fatal. From a task-local log only `kind == "issue"` lines are kept; from the
# central log, issue-origin lines and event-origin blocker lines (which carry no class and land
# in the `no-class` residue).
#
# Dispositions: a cause is `answered` (a task is named for it), `grounded` (a stated ground for
# accepting it as it stands), or `gap` (neither). The disposition is read ONLY from the
# hand-maintained record specs/telemetry/cause-dispositions.json under REPO_ROOT:
#   {"schema": 1, "operator_reviewed": false,
#    "causes": {"<cause-id>": {"tasks": [{"number": N, "basis": "..."}],
#                              "ground": "...", "note": "..."}}}
# Each task number is resolved against specs/state.json (active_projects) and
# specs/archive/state.json (completed_projects, archived_projects) and rendered with its title
# and live status. A number that does not resolve, or resolves to an abandoned task, is listed
# as such and does not answer. A disposition is NEVER derived from an entry's `resolution`: that
# field is one writer's report about one row, rendered as evidence with its provenance. When the
# record is absent or does not parse, every cause is the gap, and `dispositions_file` says why.
# This script never creates or edits the record.
#
# Output object (JSON form):
#   schema, repo_root, statement_reading, thin_evidence_floor, units, provenance_labels
#   dispositions_file    path, present, parse_ok, operator_reviewed (false until the operator
#                        sets it: the links are then a proposal, not a confirmed disposition)
#   sources[]            label, path, present, files, lines, unparseable, excluded, entries
#   total_entries        Entries classified. Always equals the sum of `rows` over causes[],
#                        residues[] and not_delivery_shaped.
#   causes[]             All six, always, in fixed order, zero-row causes included. Per cause:
#     id, name, statement
#     incidents          Distinct (origin_repo, task_dir) pairs. The lead figure: one task that
#                        wrote a thousand rows is one incident.
#     events             Rows weighted by tags.occurrence.count (1 when absent).
#     rows               Ledger lines.
#     window             {first, last} entry timestamps, or null.
#     repositories[]     {origin_repo, rows, incidents}; origin_repo verbatim, never a basename.
#     by_source          Rows per source label.
#     class_variants[]   Every raw class spelling that reached this cause.
#     resolution_basis   Rows by what their `resolution` rests on: "recorded" (set by an agent),
#                        "emitter-constant" (the row was written by a script; the value is a
#                        constant or a never-set null), "silent" (an agent wrote the row and set
#                        none), plus the value breakdown of the first two.
#     ledger_record      "some-recorded", "all-silent" (agent rows exist and none carries a
#                        resolution: undisposed in the ledger's own record, never fixed), or
#                        "no-agent-rows".
#     thin_evidence      true when rows < thin_evidence_floor; thin_evidence_note says why a
#                        small count is an absence of recording, not of the cause.
#     evidence[]         {id, source, origin_repo, task_dir, rule}, newest first. `rule` is the
#                        delivery-cause.jq rules row that assigned the entry.
#     disposition        "answered", "grounded" or "gap".
#     disposition_detail tasks[] (number, basis, resolved, title, status, where, answers, and
#                        for a completed answering task completed_at, rows_after_completion and
#                        its provenance split, with the caveat that another repository receives
#                        a fix only on its next redeploy), ground, note, gap_reason.
#   residues[]           The four named residues, same aggregate fields.
#   not_delivery_shaped  Counts only.
#   class_cross_tab[]    One row per normalised class that reached at least one cause:
#                        {canonical_class, rows, by_bucket, causes[], straddling}. `straddling`
#                        is true when the class reached more than one cause -- the per-class view
#                        of a classification that is made per entry.
#
# REPO_ROOT: honoured when pre-set (which is also how this script is run from the source store);
# otherwise resolved as two levels above the deployed scripts directory, behind
# deploy-root-guard.sh.
#
# Exit codes: 0 - the report was rendered, whatever its counts; 1 - usage error, or the
# delivery-cause jq module could not be loaded (reported loudly instead of risking a wrongly
# classified result).

set -euo pipefail

usage() {
  cat >&2 <<'USAGE'
Usage: delivery-cause-report.sh [--format json|text]
  Reads the issue ledger under REPO_ROOT (the central cross-repo log, its rotated generation,
  and this repository's own task logs), assigns every entry to one of six delivery causes, a
  named residue, or the not-delivery-shaped total, and renders the per-cause aggregate.
  Read-only: writes nothing, files nothing, and exits 0 whatever the counts are.
    --format json   One JSON object on stdout (default).
    --format text   A plain-text rendering of the same object.
USAGE
  exit 1
}

FORMAT="json"
while [ $# -gt 0 ]; do
  case "$1" in
    -h|--help) usage ;;
    --format)
      [ $# -ge 2 ] || { echo "error: --format requires a value (json or text)" >&2; usage; }
      case "$2" in
        json|text) FORMAT="$2" ;;
        *) echo "error: unknown --format value: $2" >&2; usage ;;
      esac
      shift 2
      ;;
    --format=json) FORMAT="json"; shift ;;
    --format=text) FORMAT="text"; shift ;;
    *) echo "error: unknown argument: $1" >&2; usage ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [[ -z "${REPO_ROOT:-}" ]]; then
  . "$SCRIPT_DIR/deploy-root-guard.sh" || exit 1
  REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
fi

CAUSE_LIB_DIR="$SCRIPT_DIR/lib"
if ! jq -n -L "$CAUSE_LIB_DIR" 'import "delivery-cause" as dc; dc::causes | length' >/dev/null 2>&1; then
  echo "ERROR: delivery-cause-report.sh: could not load the delivery-cause jq module from -L \"$CAUSE_LIB_DIR\" (expected \"$CAUSE_LIB_DIR/delivery-cause.jq\" and \"$CAUSE_LIB_DIR/class-fold.jq\"). Refusing to emit a report rather than risk a wrongly classified one." >&2
  exit 1
fi

SPECS_DIR="$REPO_ROOT/specs"
CENTRAL_FILE="$SPECS_DIR/central-errors.jsonl"
ROTATED_FILE="$SPECS_DIR/central-errors.jsonl.1"

LOCAL_FILES=()
ARCHIVE_FILES=()
if [ -d "$SPECS_DIR" ]; then
  for f in "$SPECS_DIR"/*/issues.jsonl; do
    [ -f "$f" ] && LOCAL_FILES+=("$f")
  done
  for f in "$SPECS_DIR"/archive/*/issues.jsonl; do
    [ -f "$f" ] && ARCHIVE_FILES+=("$f")
  done
fi

CENTRAL_PRESENT=false; [ -f "$CENTRAL_FILE" ] && CENTRAL_PRESENT=true
ROTATED_PRESENT=false; [ -f "$ROTATED_FILE" ] && ROTATED_PRESENT=true

# emit_tagged_lines: every non-blank line of every source, prefixed "<label>\t<file>\t". awk is
# used because it keeps lines of adjacent files apart even when a file lacks a final newline.
emit_tagged_lines() {
  if [ "$CENTRAL_PRESENT" = true ]; then
    awk -v src="central" 'NF { print src "\t" FILENAME "\t" $0 }' "$CENTRAL_FILE"
  fi
  if [ "$ROTATED_PRESENT" = true ]; then
    awk -v src="central-rotated" 'NF { print src "\t" FILENAME "\t" $0 }' "$ROTATED_FILE"
  fi
  if [ "${#LOCAL_FILES[@]}" -gt 0 ]; then
    awk -v src="task-local" 'NF { print src "\t" FILENAME "\t" $0 }' "${LOCAL_FILES[@]}"
  fi
  if [ "${#ARCHIVE_FILES[@]}" -gt 0 ]; then
    awk -v src="task-local-archive" 'NF { print src "\t" FILENAME "\t" $0 }' "${ARCHIVE_FILES[@]}"
  fi
  return 0
}

# Pass 1 (per line, tolerant): one flat record per line -- a classifiable entry, a line that
# did not parse (`bad`), or a line that parsed and is not an issue row (`excluded`).
NORMALISE_FILTER="$(cat <<'JQ'
split("\t") as $p
| $p[0] as $src
| $p[1] as $file
| ($p[2:] | join("\t")) as $line
| (try ($line | fromjson) catch null) as $j
| if ($j | type) == "object" | not then {src: $src, bad: true}
  elif ($src | startswith("central")) then
    if ($j.entry | type) == "object" | not then {src: $src, bad: true}
    elif $j.origin_store == "issues.jsonl" then
      if $j.entry.kind == "issue" then
        {
          src: $src,
          id: ($j.central_id // $j.entry.entry_id // null),
          origin_repo: ($j.origin_repo // null),
          task_dir: ($j.entry.task_dir // null),
          ts: ($j.entry.timestamp // $j.recorded_at // null),
          e: {
            class: ($j.entry.class // null),
            what_happened: ($j.entry.what_happened // null),
            resolution: ($j.entry.resolution // null),
            tags: ($j.entry.tags // null)
          }
        }
      else {src: $src, excluded: true}
      end
    elif $j.origin_store == "events.jsonl" then
      {
        src: $src,
        id: ($j.central_id // $j.entry.event_id // null),
        origin_repo: ($j.origin_repo // null),
        task_dir: (if $j.entry.task == null then null else "task:\($j.entry.task)" end),
        ts: ($j.entry.timestamp // $j.recorded_at // null),
        e: {class: null, what_happened: ($j.entry.message // null), resolution: null, tags: null}
      }
    else {src: $src, excluded: true}
    end
  elif $j.kind == "issue" then
    {
      src: $src,
      id: ($j.entry_id // null),
      origin_repo: $repo_root,
      task_dir: ($j.task_dir // ($file | ltrimstr($repo_root + "/") | sub("/issues\\.jsonl$"; ""))),
      ts: ($j.timestamp // null),
      e: {
        class: ($j.class // null),
        what_happened: ($j.what_happened // null),
        resolution: ($j.resolution // null),
        tags: ($j.tags // null)
      }
    }
  else {src: $src, excluded: true}
  end
JQ
)"

# Pass 2 (slurped): classify, aggregate, assemble the report object.
REPORT_FILTER="$(cat <<'JQ'
import "delivery-cause" as dc;

def occurrence_count:
  (.e.tags | if type == "object" then .occurrence else null end
           | if type == "object" then .count else null end) as $c
  | if ($c | type) == "number" and $c >= 1 then $c else 1 end;

def value_counts(f): map(f) | group_by(.) | map({key: (.[0] // "null" | tostring), value: length}) | from_entries;

def aggregate:
  . as $rows
  | ($rows | map(select(.prov == "recorded")) | length) as $recorded
  | ($rows | map(select(.prov == "emitter-constant")) | length) as $constant
  | ($rows | map(select(.prov == "silent")) | length) as $silent
  | {
      incidents: ($rows | map([.origin_repo, .task_dir]) | unique | length),
      events: ($rows | map(.count) | add // 0),
      rows: ($rows | length),
      window: (
        ($rows | map(.ts | select(. != null))) as $ts
        | if ($ts | length) == 0 then null else {first: ($ts | min), last: ($ts | max)} end
      ),
      repositories: (
        $rows | group_by(.origin_repo)
        | map({origin_repo: .[0].origin_repo, rows: length, incidents: (map(.task_dir) | unique | length)})
        | sort_by(.origin_repo) | sort_by(-.rows)
      ),
      by_source: ($rows | value_counts(.src)),
      class_variants: ($rows | map(.e.class | select(type == "string")) | unique),
      resolution_basis: {
        "recorded": $recorded,
        "emitter-constant": $constant,
        "silent": $silent,
        recorded_values: ($rows | map(select(.prov == "recorded")) | value_counts(.e.resolution)),
        emitter_constant_values: ($rows | map(select(.prov == "emitter-constant")) | value_counts(.e.resolution))
      },
      ledger_record: (
        if ($recorded + $silent) == 0 then "no-agent-rows"
        elif $recorded == 0 then "all-silent"
        else "some-recorded"
        end
      )
    };

def evidence:
  sort_by(.id) | sort_by(.ts) | reverse
  | map({id, source: .src, origin_repo, task_dir, rule: .cls.rule});

def basis_counts:
  {
    "recorded": (map(select(.prov == "recorded")) | length),
    "emitter-constant": (map(select(.prov == "emitter-constant")) | length),
    "silent": (map(select(.prov == "silent")) | length)
  };

# resolve_task($n): the live record for a task number -- an active record first, otherwise the
# most recently updated archived one (a number can recur across archive generations).
def resolve_task($n):
  ($task_index | map(select(.number == $n))) as $matches
  | ($matches | map(select(.where == "active"))) as $active
  | if ($active | length) > 0 then $active[0]
    elif ($matches | length) > 0 then ($matches | sort_by(.last_updated // .archived_at // "") | last)
    else null
    end;

# disposition_for($cause_id; $rows): read from the dispositions record alone, never from any
# entry's `resolution`.
def disposition_for($cause_id; $rows):
  (if $dispositions == null then null else ($dispositions.causes[$cause_id] // null) end
   | if type == "object" then . else null end) as $d
  | (
      (if $d == null then [] else ($d.tasks // []) end)
      | if type == "array" then . else [] end
      | map(select(type == "object"))
      | map(
          . as $t
          | (if ($t.number | type) == "number" then resolve_task($t.number) else null end) as $r
          | {number: ($t.number // null), basis: ($t.basis // null)}
            + (
                if $r == null then
                  {resolved: false, answers: false, title: null, status: null, where: null,
                   why_not: "unresolved: not found in specs/state.json or specs/archive/state.json"}
                else
                  {resolved: true, answers: ($r.status == "abandoned" | not), title: $r.title,
                   status: $r.status, where: $r.where}
                  + (if $r.status == "abandoned" then {why_not: "abandoned"} else {} end)
                  + (
                      if $r.status == "completed" then
                        ($r.last_updated // $r.archived_at) as $at
                        | if $at == null then
                            {completed_at: null, rows_after_completion: null,
                             rows_after_completion_reason: "the task record carries neither last_updated nor archived_at"}
                          else
                            ($rows | map(select(.ts != null and .ts > $at))) as $after
                            | {completed_at: $at, rows_after_completion: ($after | length),
                               rows_after_completion_basis: ($after | basis_counts),
                               rows_after_completion_caveat: "Another repository receives a fix only on its next redeploy, so a row recorded there after this time does not by itself show the fix failed."}
                          end
                      else {}
                      end
                    )
                end
              )
        )
    ) as $tasks
  | (if $d == null then null else ($d.ground // null) end
     | if type == "string" and (gsub("\\s"; "") | length) > 0 then . else null end) as $ground
  | (if $d == null then null else ($d.note // null) end
     | if type == "string" and (gsub("\\s"; "") | length) > 0 then . else null end) as $note
  | ($tasks | map(select(.answers))) as $answering
  | (if ($answering | length) > 0 then "answered" elif $ground != null then "grounded" else "gap" end) as $disposition
  | {
      disposition: $disposition,
      disposition_detail: (
        {tasks: $tasks, ground: $ground, note: $note}
        + (if $disposition == "answered" then
             {answering_statuses: ($answering | map(.status) | unique)}
           else {} end)
        + (if $disposition == "gap" then
             {gap_reason: (
               if ($disp_meta.present | not) then "no dispositions record exists at \($disp_meta.path)"
               elif ($disp_meta.parse_ok | not) then "the dispositions record at \($disp_meta.path) could not be parsed"
               elif $d == null then "the dispositions record has no entry for this cause"
               else "no listed task answers this cause and no ground is stated"
               end)}
           else {} end)
      )
    };

($sources_meta) as $meta
| . as $all
| ($all | map(select((.bad // false) or (.excluded // false) | not))
        | map(. + {cls: (.e | dc::classify), prov: (.e | dc::provenance), count: occurrence_count,
                   canon: (.e.class | if type == "string" and length > 0 then dc::canon else null end)})
  ) as $entries
| {
    schema: 1,
    repo_root: $repo_root,
    statement_reading: dc::statement_reading,
    thin_evidence_floor: dc::thin_evidence_floor,
    units: {
      incidents: "distinct (origin_repo, task_dir) pairs",
      events: "rows weighted by tags.occurrence.count (1 when absent)",
      rows: "ledger lines"
    },
    provenance_labels: dc::provenance_labels,
    dispositions_file: $disp_meta,
    sources: (
      $meta | map(
        . as $m
        | ($all | map(select(.src == $m.label))) as $mine
        | $m + {
            lines: ($mine | length),
            unparseable: ($mine | map(select(.bad // false)) | length),
            excluded: ($mine | map(select(.excluded // false)) | length),
            entries: ($mine | map(select((.bad // false) or (.excluded // false) | not)) | length)
          }
      )
    ),
    total_entries: ($entries | length),
    causes: (
      dc::causes | map(
        . as $cause
        | ($entries | map(select(.cls.kind == "cause" and .cls.id == $cause.id))) as $rows
        | $cause + ($rows | aggregate)
          + {thin_evidence: (($rows | length) < dc::thin_evidence_floor)}
          + (if ($rows | length) < dc::thin_evidence_floor then {thin_evidence_note: dc::thin_evidence_note} else {} end)
          + disposition_for($cause.id; $rows)
          + {evidence: ($rows | evidence)}
      )
    ),
    residues: (
      dc::residues | map(
        . as $residue
        | ($entries | map(select(.cls.kind == "residue" and .cls.id == $residue.id))) as $rows
        | $residue + ($rows | aggregate) + {evidence: ($rows | evidence)}
      )
    ),
    not_delivery_shaped: (
      ($entries | map(select(.cls.kind == "none")) | aggregate)
      | {id: dc::not_delivery_shaped_id, incidents, events, rows, window, by_source, resolution_basis, ledger_record}
    ),
    class_cross_tab: (
      $entries | map(select(.canon != null)) | group_by(.canon)
      | map(
          . as $group
          | ($group | map(select(.cls.kind == "cause") | .cls.id) | unique) as $reached
          | select(($reached | length) > 0)
          | {
              canonical_class: $group[0].canon,
              rows: ($group | length),
              by_bucket: ($group | value_counts(.cls.id)),
              causes: $reached,
              straddling: (($reached | length) > 1)
            }
        )
      | sort_by(.canonical_class) | sort_by(-.rows) | sort_by(.straddling | not)
    )
  }
JQ
)"

rel() { printf '%s' "${1#"$REPO_ROOT"/}"; }

# Dispositions record and the task records its numbers resolve against. Read, never written.
DISPOSITIONS_FILE="$SPECS_DIR/telemetry/cause-dispositions.json"
STATE_FILE="$SPECS_DIR/state.json"
ARCHIVE_STATE_FILE="$SPECS_DIR/archive/state.json"
DISP_PRESENT=false
DISP_PARSE_OK=false
DISP_JSON='null'
if [ -f "$DISPOSITIONS_FILE" ]; then
  DISP_PRESENT=true
  if DISP_JSON="$(jq -c 'if type == "object" and ((.causes | type) == "object") then . else error("unexpected shape") end' "$DISPOSITIONS_FILE" 2>/dev/null)"; then
    DISP_PARSE_OK=true
  else
    DISP_JSON='null'
  fi
fi
DISP_NUMBERS="$(jq -c '[.causes[]? | objects | (.tasks // []) | arrays | .[] | objects | .number | numbers] | unique' <<< "$DISP_JSON" 2>/dev/null || echo '[]')"
[ -n "$DISP_NUMBERS" ] || DISP_NUMBERS='[]'

# task_rows <file> <jq path to the project objects> <where> -- the records of the referenced
# task numbers only (a whole state file is far too large to pass on as one argument).
task_rows() {
  [ -f "$1" ] || return 0
  jq -c --argjson nums "$DISP_NUMBERS" --arg where "$3" \
    "$2"' | objects | select(.project_number as $n | $nums | index($n))
      | {number: .project_number, title: (.title // .project_name // null), status: (.status // null),
         last_updated: (.last_updated // null), archived_at: (.archived_at // null), where: $where}' \
    "$1" 2>/dev/null || true
}
TASK_INDEX='[]'
if [ "$DISP_NUMBERS" != '[]' ]; then
  TASK_INDEX="$(
    {
      task_rows "$STATE_FILE" '.active_projects[]?' "active"
      task_rows "$ARCHIVE_STATE_FILE" '(.completed_projects[]?, .archived_projects[]?)' "archive"
    } | jq -c -s '.'
  )"
fi
DISP_META="$(jq -c -n --arg path "$(rel "$DISPOSITIONS_FILE")" --argjson present "$DISP_PRESENT" \
  --argjson parse_ok "$DISP_PARSE_OK" --argjson record "$DISP_JSON" \
  '{path: $path, present: $present, parse_ok: $parse_ok,
    operator_reviewed: (if $record == null then false else ($record.operator_reviewed == true) end)}')"

SOURCES_META="$(jq -c -n \
  --arg central_path "$(rel "$CENTRAL_FILE")" --argjson central_present "$CENTRAL_PRESENT" \
  --arg rotated_path "$(rel "$ROTATED_FILE")" --argjson rotated_present "$ROTATED_PRESENT" \
  --argjson local_files "${#LOCAL_FILES[@]}" --argjson archive_files "${#ARCHIVE_FILES[@]}" \
  '[
    {label: "central", path: $central_path, present: $central_present,
     files: (if $central_present then 1 else 0 end)},
    {label: "central-rotated", path: $rotated_path, present: $rotated_present,
     files: (if $rotated_present then 1 else 0 end)},
    {label: "task-local", path: "specs/*/issues.jsonl", present: ($local_files > 0), files: $local_files},
    {label: "task-local-archive", path: "specs/archive/*/issues.jsonl", present: ($archive_files > 0),
     files: $archive_files}
  ]')"

REPORT_JSON="$(
  emit_tagged_lines \
    | jq -c -R --arg repo_root "$REPO_ROOT" "$NORMALISE_FILTER" \
    | jq -c -s -L "$CAUSE_LIB_DIR" --arg repo_root "$REPO_ROOT" --argjson sources_meta "$SOURCES_META" \
        --argjson dispositions "$DISP_JSON" --argjson disp_meta "$DISP_META" \
        --argjson task_index "$TASK_INDEX" \
        "$REPORT_FILTER"
)"

if [ "$FORMAT" = "json" ]; then
  printf '%s\n' "$REPORT_JSON"
  exit 0
fi

# Text rendering: fixed order, one block per cause, every count line carrying the three
# provenance labels so no figure is read without what it rests on.
TEXT_FILTER="$(cat <<'JQ'
def basis_line($labels):
  "\(.incidents) incidents, \(.events) events, \(.rows) rows -- of the rows: "
  + "\(.resolution_basis.recorded) \($labels.recorded), "
  + "\(.resolution_basis["emitter-constant"]) \($labels["emitter-constant"]), "
  + "\(.resolution_basis.silent) \($labels.silent)";

def window_line:
  if .window == null then "none (no rows)"
  else "\(.window.first[0:10]) .. \(.window.last[0:10])"
  end;

def ledger_record_line:
  if .ledger_record == "all-silent" then
    "undisposed in the ledger's own record: every agent-written row is silent, and silence means unknown, never resolved"
  elif .ledger_record == "no-agent-rows" then
    (if .rows == 0 then "no rows, so the ledger records nothing either way"
     else "no agent-written row: every row is a constant written by the emitter, which records nothing about what was done"
     end)
  else
    "\(.resolution_basis.recorded) of \(.resolution_basis.recorded + .resolution_basis.silent) agent-written rows carry a resolution ("
    + (.resolution_basis.recorded_values | to_entries | map("\(.key) \(.value)") | join(", "))
    + "); a recorded resolution is the writing agent's own report about one row, not a disposition of the cause"
  end;

def repositories_line:
  if (.repositories | length) == 0 then "none"
  else (.repositories | map("\(.origin_repo) (\(.rows) rows, \(.incidents) incidents)") | join("; "))
  end;

def task_line($labels):
  "task \(.number)"
  + (if .resolved then " [\(.status)] \(.title // "(untitled)")" else "" end)
  + (if .answers then "" else " -- does not answer (\(.why_not))" end)
  + (if .basis == null then "" else " -- basis: \(.basis)" end)
  + (if has("completed_at") then
       (if .rows_after_completion == null then
          " -- rows after completion: unknown (\(.rows_after_completion_reason))"
        else
          " -- \(.rows_after_completion) rows recorded after its completion at \(.completed_at)"
          + " (\(.rows_after_completion_basis.recorded) \($labels.recorded),"
          + " \(.rows_after_completion_basis["emitter-constant"]) \($labels["emitter-constant"]),"
          + " \(.rows_after_completion_basis.silent) \($labels.silent)); \(.rows_after_completion_caveat)"
        end)
     else "" end);

def disposition_lines($labels):
  .disposition_detail as $d
  | (if .disposition == "answered" then
       "   Disposition: answered -- \($d.tasks | map(select(.answers)) | length) of \($d.tasks | length) listed task(s) answer; live status of the answering task(s): \($d.answering_statuses | join(", "))"
     elif .disposition == "grounded" then
       "   Disposition: grounded -- accepted as it stands on this ground: \($d.ground)"
     else
       "   Disposition: gap -- neither a task nor a stated ground answers this cause (\($d.gap_reason))"
     end),
    ($d.tasks[] | "     - \(task_line($labels))"),
    (if .disposition == "answered" and $d.ground != null then "     Ground also stated: \($d.ground)" else empty end),
    (if $d.note == null then empty else "     Note: \($d.note)" end);

def evidence_line:
  if (.evidence | length) == 0 then "none"
  else
    (.evidence[0:10] | map(.id) | join(", "))
    + (if (.evidence | length) > 10 then " (+\((.evidence | length) - 10) more in the JSON form)" else "" end)
  end;

. as $r
| ($r.provenance_labels) as $labels
| [
    "DELIVERY CAUSE REPORT",
    "Read-only: this report writes nothing and files nothing.",
    "",
    "Sources (every figure below is computed from these lines, read once):",
    ($r.sources[] |
      "  \(.label): \(.path) -- "
      + (if .present then
           "\(.files) file(s), \(.lines) lines, \(.unparseable) unparseable, \(.excluded) not issue rows, \(.entries) entries classified"
         else "absent"
         end)),
    "  Total entries classified: \($r.total_entries)",
    "",
    ("Dispositions record: \($r.dispositions_file.path) -- "
     + (if ($r.dispositions_file.present | not) then
          "absent, so every cause below is rendered as the gap"
        elif ($r.dispositions_file.parse_ok | not) then
          "present but unparseable, so every cause below is rendered as the gap"
        elif $r.dispositions_file.operator_reviewed then
          "present, operator_reviewed: true"
        else
          "present, operator_reviewed: false (its links are a proposal not yet confirmed by the operator)"
        end)),
    "A disposition comes only from that record. It is never derived from a row's resolution.",
    "",
    "How to read a count: incidents are \($r.units.incidents) and lead every line; events are \($r.units.events); rows are \($r.units.rows).",
    "Every count line splits its rows by what their resolution rests on: \($labels.recorded) (an agent set it), \($labels["emitter-constant"]) (a script wrote the row; the value says nothing about what was done), \($labels.silent) (an agent wrote the row and set none; unknown, never resolved).",
    $r.statement_reading,
    "",
    ($r.causes | to_entries[] | .key as $i | .value |
      "== Cause \($i + 1) of \($r.causes | length): \(.name) [\(.id)]",
      "   Statement: \(.statement)",
      "   Counts: \(basis_line($labels))",
      "   Ledger's own record: \(ledger_record_line)",
      (if .thin_evidence then "   \(.thin_evidence_note)" else empty end),
      "   Window: \(window_line)",
      "   Repositories: \(repositories_line)",
      disposition_lines($labels),
      "   Evidence (newest first): \(evidence_line)",
      ""),
    "RESIDUES (named, counted, never disposed -- a residue is not a cause):",
    ($r.residues[] |
      "-- \(.name) [\(.id)]",
      "   \(.description)",
      "   Counts: \(basis_line($labels))",
      "   Window: \(window_line)",
      ""),
    "NOT DELIVERY-SHAPED (a total only):",
    ($r.not_delivery_shaped | "   Counts: \(basis_line($labels))"),
    "",
    "CLASSES STRADDLING MORE THAN ONE CAUSE (classification is per entry; these normalised classes reached several causes):",
    (($r.class_cross_tab | map(select(.straddling))) as $s
     | if ($s | length) == 0 then "   none"
       else ($s[] | "   \(.canonical_class) (\(.rows) rows): " + (.by_bucket | to_entries | map("\(.key) \(.value)") | join(", ")))
       end),
    "",
    "This report files nothing. A cause shown as the gap is filed by a person, through /task or /telemetry --meta."
  ]
| .[]
JQ
)"

printf '%s\n' "$REPORT_JSON" | jq -r "$TEXT_FILTER"
exit 0
