#!/usr/bin/env bash
# roadmap-integration.sh - Render specs/ROADMAP.md, the whole file, from specs/state.json
#
# Format spec: context/formats/roadmap-format.md (the generation contract this script
# implements). Caller contract: context/patterns/roadmap-update.md.
#
# This script's goal_render derives rendered goal maturity ($mature) fresh on every render; see
# context/standards/repo-level-declarations.md's "## The Milestone Maturity Predicate Family"
# section for how that predicate compares to the other two maturity-shaped predicates over the
# same roadmap_milestones ids, plus the forbidden substitutions between them.
#
# Usage:
#   roadmap-integration.sh [--print]                 Emit the whole rendered file to stdout
#                                                      (default)
#   roadmap-integration.sh --regenerate [--dry-run]   Write the rendered file in place
#   roadmap-integration.sh --prune [--dry-run]        DEPRECATED alias for --regenerate: a file
#                                                      rendered from live state accumulates no
#                                                      terminal cruft, so there is nothing left
#                                                      for a separate prune pass to remove
#
# Options:
#   --roadmap PATH     Path to ROADMAP.md (default: the store's roadmap_context.output_path
#                       under the repo root, else specs/ROADMAP.md)
#   --state PATH       Path to state.json (default: specs/state.json under the repo root)
#   --dry-run          With --regenerate/--prune: print a diff, write nothing
#   --help             Show this usage and exit 0
#
# The file is generated in full and holds four sections and nothing else: the goals with one
# line per milestone under each; the batches that can run right now; one section per OPEN
# milestone with its aim and its batches; and one line of open task ids that sit in no batch.
# Nothing is read back out of the file being written, and this script exercises no judgment:
# which milestones exist, what belongs in which batch and in what order are all decided upstream
# and stored in state. Whether a batch can actually run is not judgment either -- it composes
# lib/task-readiness-lib.sh's shared predicate with a batch-scoped out-of-batch-predecessor
# test, and is derived fresh on every render.
#
# Every invocation that reaches mode dispatch -- i.e. passes argument validation -- prints one
# always-present machine-readable stderr marker, on success AND on failure:
#   <!-- roadmap-generation mode=M tasks=N topics=T runs=R pruned=P retained=A -->
# runs= is the number of batches under milestones that are not closed; pruned= and retained= are
# always 0. The marker's field set is unchanged by the render redesign, so every existing caller
# that parses it keeps working. This never affects the exit code -- it is a diagnostic, not a failure signal. --help
# and a usage/argument-validation error happen before mode dispatch and print only their own
# message instead. A failure after that point additionally emits one named stderr line
# ("ERROR: roadmap-integration.sh failed (mode=M) at line L: exit status N") before the marker.
#
# Destructive-overwrite refusal (PERMANENT property): --regenerate and --prune overwrite a file
# only when its first line is the generated sentinel (lib/roadmap-preflight-lib.sh), and create
# one only when the target is absent and the store holds at least one milestone. Any other file
# is hand-authored content this script cannot reproduce: the write is refused loudly -- a named
# reason on stderr, non-zero exit, no write -- and the refusal names
# migrate-roadmap-to-milestones.sh, which moves that content into state and a retained-prose
# file first.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/common.sh"
PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"
. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 1
source "${SCRIPT_DIR}/lib/status-vocabulary.sh"
# roadmap-preflight-lib.sh is the sole owner of the layout-classification vocabulary
# (CLASSIC_HEADERS, the fence helpers, detect_layout) -- see that file's header for why it was
# extracted rather than left inline. Never re-inline a copy here.
source "${SCRIPT_DIR}/lib/roadmap-preflight-lib.sh"
# roadmap-entries-lib.sh answers "which batches are open" and "where does the roadmap render to"
# for both store shapes; this script keeps no jq of its own for either question.
source "${SCRIPT_DIR}/lib/roadmap-entries-lib.sh"
# milestone-maturity-lib.sh is the single home of the member done-ness rule (terminal in
# active_projects, or absent from active_projects and present in the archive); this script no
# longer derives it inline. See that file's header for the shared def's contract.
source "${SCRIPT_DIR}/lib/milestone-maturity-lib.sh"
# batch-admission-lib.sh's batch_admission_landing_lines resolves this repository's declared
# landing_lines (specs/931) -- the per-line render-drop widening in MS_RENDER_JQ below needs the
# declared id set once, in the shell pre-pass, the same way build_readiness_json/
# build_decisions_json already resolve their own one-shot inputs before the one jq pass runs.
source "${SCRIPT_DIR}/lib/batch-admission-lib.sh"
# task-readiness-lib.sh is the SOLE computation of "can this task run" in the system; this
# script consumes it rather than re-expressing the predicate in jq. Its own caller contract
# requires task-classification-lib.sh (is_terminal_status) sourced first and STATE_FILE set
# before build_ready_set() is called -- both are honoured in build_readiness_json() below.
source "${SCRIPT_DIR}/lib/task-classification-lib.sh"
source "${SCRIPT_DIR}/lib/task-readiness-lib.sh"
# pending-decision-lib.sh answers "does this task owe the operator a blocking decision", read
# from the task directory's own .return-meta.json and .decisions.json. Consumed by
# build_decisions_json() below, so a partial task waiting on a decision suppresses its batch's
# command instead of printing one that cannot be dispatched.
source "${SCRIPT_DIR}/lib/pending-decision-lib.sh"

ROADMAP_PATH="${PROJECT_ROOT}/specs/ROADMAP.md"
ROADMAP_PATH_EXPLICIT=0
STATE_PATH="${PROJECT_ROOT}/specs/state.json"
MODE="print"
MODE_FLAG_COUNT=0
DRY_RUN=0

usage() {
  sed -n '2,21p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --print)
      MODE="print"; MODE_FLAG_COUNT=$((MODE_FLAG_COUNT + 1)); shift ;;
    --regenerate)
      MODE="regenerate"; MODE_FLAG_COUNT=$((MODE_FLAG_COUNT + 1)); shift ;;
    --prune)
      MODE="prune"; MODE_FLAG_COUNT=$((MODE_FLAG_COUNT + 1)); shift ;;
    --roadmap)
      ROADMAP_PATH="$2"; ROADMAP_PATH_EXPLICIT=1; shift 2 ;;
    --state)
      STATE_PATH="$2"; shift 2 ;;
    --dry-run)
      DRY_RUN=1; shift ;;
    --help|-h)
      usage; exit 0 ;;
    *)
      echo "ERROR: unknown argument: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

if [[ "$MODE_FLAG_COUNT" -gt 1 ]]; then
  echo "ERROR: only one of --print, --regenerate, --prune may be given (got $MODE_FLAG_COUNT)" >&2
  exit 1
fi

if [[ ! -f "$STATE_PATH" ]]; then
  echo "ERROR: --state path does not exist: $STATE_PATH" >&2
  exit 1
fi
# ─── Always-present marker + named failure diagnostics, installed immediately after argument
# validation so every invocation that reaches this point -- success or failure -- is covered.
# --help and the argument-validation errors above already print their own message and exit
# before this point, so they are deliberately out of scope. ──────────────────────────────────
MARKER_EMITTED=0
# RUNS_COUNT -- the number of batches under milestones that are not closed, read through
# lib/roadmap-entries-lib.sh.
RUNS_COUNT=0
PRUNED_COUNT=0
RETAINED_COUNT=0
# ROADMAP_LAYOUT -- set by mode_regenerate before any write, so write_or_diff can name the
# layout in its OUTCOME: line.
ROADMAP_LAYOUT=""

# emit_marker -- prints the six-field stderr marker exactly once, reading every counter with a
# 0 default so it is safe to fire before task_count/topic_count/RUNS_COUNT/PRUNED_COUNT/
# RETAINED_COUNT have been computed (i.e. a failure early in mode dispatch).
emit_marker() {
  [[ "$MARKER_EMITTED" -eq 1 ]] && return 0
  MARKER_EMITTED=1
  echo "<!-- roadmap-generation mode=${MODE} tasks=${task_count:-0} topics=${topic_count:-0} runs=${RUNS_COUNT:-0} pruned=${PRUNED_COUNT:-0} retained=${RETAINED_COUNT:-0} -->" >&2
}
trap emit_marker EXIT

# ERR fires before the shell exits under set -e, so this line always precedes the EXIT trap's
# marker on a failure, so an abort is never silent.
trap 'echo "ERROR: roadmap-integration.sh failed (mode=$MODE) at line $LINENO: exit status $?" >&2' ERR

# ─── Output path and batch count, both through the accessor ─────────────────────────────────
# The output path comes from the store (roadmap_context.output_path, default specs/ROADMAP.md)
# unless --roadmap named one.
if [[ "$ROADMAP_PATH_EXPLICIT" -eq 0 ]]; then
  __rel_out="$(roadmap_entries_output_path "$STATE_PATH")"
  if [[ "$__rel_out" == /* || "$__rel_out" == ".." || "$__rel_out" == ../* \
        || "$__rel_out" == */../* || "$__rel_out" == */.. ]]; then
    echo "ERROR: roadmap_context.output_path must be a repository-relative path, got '${__rel_out}'" >&2
    exit 1
  fi
  ROADMAP_PATH="${PROJECT_ROOT}/${__rel_out}"
fi
if jq -e 'has("roadmap_milestones")' "$STATE_PATH" >/dev/null 2>&1; then
  RUNS_COUNT="$(roadmap_entries_batches "$STATE_PATH" | wc -l | tr -d ' ')"
fi

# ─── Terminal-set filter (status-vocabulary.sh anchors the enum; the terminal subset below is
# the same three values generate-task-order.sh's get_active_tasks() excludes) ──────────────────
TERMINAL_JQ='["completed","abandoned","expanded"]'

# ─── Active (non-terminal) task list, sorted ascending by project_number ───────────────────────
active_tasks_json="$(jq -c --argjson terminal "$TERMINAL_JQ" \
  '[.active_projects[] | select(([.status] | inside($terminal)) | not)] | sort_by(.project_number)' \
  "$STATE_PATH")"

# task_count/topic_count are computed here, before mode dispatch, so a failure anywhere in mode
# dispatch still has real values for the EXIT trap's marker.
task_count="$(jq -r 'length' <<<"$active_tasks_json")"
topic_count="$(jq -r '.[] | .topic' <<<"$active_tasks_json" 2>/dev/null | sort -u | sed '/^null$/d' | wc -l | tr -d ' ')"

# ─── Whole-file render ──────────────────────────────────────────────────────────────────────
#
# The file holds four sections and nothing else:
#   1. Goals -- one bullet per goal with its one-line statement, and under it one line per
#      milestone naming title, state, and tasks done of total. A milestone named by no goal
#      renders under a plain "No goal" bullet rather than being dropped. A milestone that is
#      completed appears ONLY here, marked completed and ready to slice, and leaves the file
#      entirely once its review state is merged.
#   2. Available now -- the batches that can really run, in milestone order and then by the
#      number of runnable tasks, each with its own command; an explicit line when nothing is
#      runnable; and, in either case, the blockers worth clearing, each ranked by how many open
#      tasks clearing it would really free.
#   3. One section per open milestone: its aim in one line, then its batches. A batch shows its
#      description and its open members, and prints a command only when the batch can really
#      run; otherwise one line gives the reason.
#   4. One line of open task ids that sit in no batch, so none is lost from view.
#
# Nothing is read back from the file being written, the batch `rationale` field is never
# rendered, and every rendered value derives from stored state alone -- the renderer reads no
# clock and shells out to nothing, so two consecutive renders of unchanged state are
# byte-identical.
#
# READINESS IS NOT COMPUTED HERE. "Can this batch really run" composes
# scripts/lib/task-readiness-lib.sh's shared predicate (hold, blocked, in flight, partial,
# roadmap_ext_blocked, unsatisfied predecessors) with a batch-scoped out-of-batch-predecessor
# test. The predicate runs once in the shell pre-pass below, which serializes READY_REASON into
# $readiness and passes it in with --argjson; this program reads that map and never re-expresses
# the predicate in jq. The member-line token is derived from the SAME map, so a member's
# rendered state and the batch's runnability verdict can never disagree.
#
# MILESTONE COMPLETION IS DERIVED. A milestone with at least one member is completed when every
# member is in lib/milestone-maturity-lib.sh's `done` set (terminal in active_projects, or absent
# and present in the archive) -- the authored progress.status does not decide it. A milestone
# with NO members at all is a separate case: the roadmap-closing convention drops a closed
# milestone's member ids, so a zero-member entry carries no derivable evidence either way and
# falls back to its authored progress.status == "closed". Without that fallback every
# historically-closed milestone would re-enter the body as an empty open section.
#
# MS_RENDER_JQ computes the whole structure in one jq pass and emits a line protocol, fields
# separated by the unit separator (U+001F):
#   L<US>text                    a literal output line
#   R<US>num<US>token<US>title   one member row, already in render order
# Rows arrive pre-sorted (token rank, then number): ordering is part of the structure this one
# pass computes, so the shell below only formats.
# shellcheck disable=SC2016  # $-prefixed names below are jq variables, not shell expansions
MS_RENDER_JQ="${MILESTONE_MATURITY_JQ_DEFS}"'
def clean: tostring | gsub("[\t\n\r\u001f]+"; " ");
def anchor: "milestone-" + (ascii_downcase | gsub("[^a-z0-9_-]"; "-"));
def L(s): "L\u001f" + s;
def frac(a; b): (a | tostring) + "/" + (b | tostring);

# reason_token: the shared readiness reason -> the rendered member token. One mapping, so a
# members rendered state and its batchs runnability verdict read from the same source.
def reason_token($reason; $preds; $owes):
  if $reason == "ready" then "ready"
  elif $reason == "status:hold" then "HOLD"
  elif $reason == "status:implementing" then "IN FLIGHT"
  elif $reason == "status:blocked" then "BLOCKED"
  elif $reason == "status:partial" then (if $owes then "PARTIAL (decision owed)" else "PARTIAL" end)
  elif $reason == "status:ext_blocked" then "EXT-BLOCKED"
  elif ($reason | startswith("waiting:")) then
    (if ($preds | length) > 0 then "blocked:" + ($preds | map(tostring) | join(",")) else "blocked" end)
  elif ($reason | startswith("terminal:")) then "done"
  else "missing" end;

def token_rank($tok):
  if $tok == "HOLD" then 0
  elif $tok == "IN FLIGHT" then 1
  elif $tok == "BLOCKED" then 2
  elif ($tok | startswith("PARTIAL")) then 3
  elif $tok == "EXT-BLOCKED" then 4
  elif ($tok | startswith("blocked")) then 5
  elif $tok == "ready" then 6
  else 7 end;

# member_rows: one R row per OPEN member of a batch, pre-sorted by token rank then number.
# Completed members do not appear at all -- a finished task is not shown in the body.
def member_rows($titles):
  [ .open[] as $m
    | { num: $m, tok: .tokens[$m | tostring], title: ($titles[$m | tostring] // "") } ]
  | sort_by(token_rank(.tok), .num)
  | .[]
  | "R\u001f" + (.num | tostring) + "\u001f" + .tok + "\u001f" + (.title | clean);

# bsection: one batch in a milestone body section. The command prints only when the batch can
# really run; otherwise one line names the single most substantive reason.
def bsection($titles):
  L("**Batch " + (.n | tostring) + "** -- " + (.description | clean)
    + (if (.done | length) > 0 then " (" + frac(.done | length; .ids | length) + " done)" else "" end)),
  L(""),
  ( if .runnable then
      L("```"),
      L("/orchestrate " + (.open | map(tostring) | join(", "))
        + (if .flags == "" then "" else " " + (.flags | clean) end)),
      member_rows($titles),
      L("```")
    else
      L("No command: " + .reason),
      L(""), L("```"), member_rows($titles), L("```")
    end ),
  L("");

# msection: one OPEN milestone body section -- its aim in one line, then its batches. A batch
# with no open member is finished and does not appear.
def msection($titles):
  L("<a id=\"" + (.id | anchor) + "\"></a>"),
  L("## " + .id + ": " + (.title | clean)), L(""),
  (if .aim == "" then empty else L(.aim | clean), L("") end),
  ( [ .batches[] | select((.open | length) > 0) ] as $live
    | if ($live | length) == 0
      then L("No open batch."), L("")
      else ($live[] | bsection($titles)) end );

# ─── "Available now" -----------------------------------------------------------------------
# blocker_score: how many OPEN tasks clearing ONE blocker would really free. A dependent counts
# only when BOTH correctness clauses hold:
#   (1) the dependent is not itself held, blocked, partial, in flight or externally blocked --
#       clearing this blocker would not make a task runnable that its own state already stops;
#   (2) the dependent names NO second unsatisfied predecessor -- a task behind a second hold is
#       not freed by clearing the first one.
# The full open-predecessor set is computed here rather than read from the readiness reason:
# `waiting:<n>(<status>)` names only the FIRST unsatisfied predecessor, so clause (2) cannot be
# decided from it.
def blocker_score($b; $ap; $open; $readiness):
  [ $ap[]
    | select((.project_number | IN($open[])) and .project_number != $b)
    | . as $t
    | select(( $readiness[$t.project_number | tostring] // "" )
             | IN("status:hold", "status:blocked", "status:partial",
                  "status:implementing", "status:ext_blocked") | not)
    | ( [ ($t.dependencies // [])[] | select(IN($open[])) ] | unique ) as $unsat
    | select($unsat == [$b]) ]
  | length;

# trunc: cut a rendered string to $n characters, ending in an ellipsis -- the same 100-column
# discipline the member rows keep, applied to the one other place a stored title reaches a line.
def trunc($n):
  clean as $t | if ($t | length) > $n then ($t[0:($n - 3)] + "...") else $t end;

def blocker_kind_label($kind):
  if $kind == "hold" then "On hold"
  elif $kind == "ext" then "Externally blocked"
  else "Decision owed" end;

# milestone_line: one line under a goal -- title, state, tasks done of total.
def milestone_line($indent):
  L($indent + "- " + .id + ": " + (.title | clean)
     + " -- " + .state_label
     + (if .t > 0 then " -- " + frac(.t_done; .t) + " tasks done"
        elif .complete then ""
        else " -- no tasks yet" end)
     + (if .gate_unmet then " -- gate not met" else "" end));

($arch[0] // {}) as $a
| (.active_projects // []) as $ap
| milestone_maturity_done_open($a; $ap; $terminal) as $mm
| $mm.archived as $archived
| $mm.done as $done
| $mm.open as $open
| ( reduce ($ap[], $archived[]) as $t ({};
      ($t.project_number | tostring) as $k
      | if has($k) then . else .[$k] = ($t.title // $t.project_name // "") end) ) as $titles
| [ (.roadmap_milestones // [])[]
    | . as $m
    # $members is a batch FULL authored membership (task_ids union done_ids), not its
    # runnable set, so t/t_done/derived_complete/milestone_line keep their present meanings
    # once state-write.sh starts pruning a terminal member out of task_ids into done_ids.
    | ( [ ($m.batches // [])[] | ((.task_ids // []) + (.done_ids // []))[] ] | unique ) as $members
    | [ ($m.batches // []) | to_entries[]
        | (.value.task_ids // []) as $ids
        | [$ids[] | select(IN($open[]))] as $open_ids
        # out_blockers: OPEN task numbers OUTSIDE this batchs own $ids that one of its own OPEN
        # members names as a predecessor. An intra-batch edge is NOT disqualifying --
        # /orchestrate dispatches dependency-aware waves inside one batch.
        | ( [ $open_ids[] as $member
              | ($ap[] | select(.project_number == $member) | (.dependencies // [])[])
              | select(IN($open[]))
              | select(IN($ids[]) | not) ] | unique | sort ) as $out_blockers
        # tokens: the rendered token per open member, from the shared readiness map.
        | ( reduce $open_ids[] as $member ({};
              .[$member | tostring] =
                reason_token(
                  ($readiness[$member | tostring] // "absent");
                  ( [ ($ap[] | select(.project_number == $member) | (.dependencies // [])[])
                      | select(IN($open[])) ] | unique | sort );
                  (($decisions[$member | tostring] // false) == true)) ) ) as $tokens
        | ( [ $open_ids[] | select(($readiness[. | tostring] // "") == "ready") ] ) as $ready_open
        | ( ($ready_open | length) > 0 and ($out_blockers | length) == 0 ) as $runnable
        # The reason ladder, fixed order: hold > externally blocked > in flight > blocked >
        # partial with a decision owed > out-of-batch predecessor > nothing ready. Exactly one
        # line renders, naming the single most substantive reason.
        | ( [ $open_ids[] | select(($readiness[. | tostring] // "") == "status:hold") ] ) as $held
        | ( [ $open_ids[] | select(($readiness[. | tostring] // "") == "status:ext_blocked") ] ) as $extb
        | ( [ $open_ids[] | select(($readiness[. | tostring] // "") == "status:implementing") ] ) as $inflight
        | ( [ $open_ids[] | select(($readiness[. | tostring] // "") == "status:blocked") ] ) as $blkd
        | ( [ $open_ids[] | select((($readiness[. | tostring] // "") == "status:partial")
                                   and (($decisions[. | tostring] // false) == true)) ] ) as $owed
        | { n: (.key + 1),
            description: (.value.description // ""),
            flags: (.value.flags // ""),
            ids: $ids,
            open: $open_ids,
            done: [$ids[] | select(IN($done[]))],
            out_blockers: $out_blockers,
            tokens: $tokens,
            ready_open: $ready_open,
            runnable: $runnable,
            reason:
              ( if $runnable then ""
                elif ($held | length) > 0 then
                  "on hold -- " + ($held | map(tostring) | join(", "))
                  + (if ($held | length) == 1 then " is held" else " are held" end)
                elif ($extb | length) > 0 then
                  "externally blocked -- " + ($extb | map(tostring) | join(", "))
                elif ($inflight | length) > 0 then
                  "in flight -- " + ($inflight | map(tostring) | join(", "))
                elif ($blkd | length) > 0 then
                  "blocked -- " + ($blkd | map(tostring) | join(", "))
                elif ($owed | length) > 0 then
                  "a decision is owed -- " + ($owed | map(tostring) | join(", "))
                  + (if ($owed | length) == 1 then " is partial and waiting on it"
                     else " are partial and waiting on it" end)
                elif ($out_blockers | length) > 0 then
                  "waiting on " + ($out_blockers | map(tostring) | join(", "))
                  + (if ($out_blockers | length) == 1 then " outside this batch"
                     else " outside this batch" end)
                else "no open member is ready" end ) } ] as $bs
    | ( [ $members[] | select(IN($done[])) ] | length ) as $t_done
    | ( ($members | length) > 0 and $t_done == ($members | length) ) as $derived_complete
    | ( ($members | length) == 0 and (($m.progress.status // "") == "closed") ) as $closed_empty
    | { id: ($m.id | tostring),
        title: ($m.title // ""),
        aim: ($m.aim // ""),
        gate: ($m.gate // ""),
        status: ($m.progress.status // "planned"),
        review_state: ($m.review.state // "none"),
        landed_covered: milestone_landed_on_every_line_jq($m; $declared_lines),
        landed_any: ((($m.landed // []) | length) > 0),
        batches: $bs,
        t: ($members | length),
        t_done: $t_done,
        complete: ($derived_complete or $closed_empty) }
    | . + { state_label: (if .complete then "completed, ready to slice" else .status end),
            # gate_unmet: a completed milestone that declares a gate but attaches no executable
            # gate_evidence has nothing evidencing that gate, and is never shown as met. The
            # renderer does not run a check_command -- doing so would read the environment and
            # break byte-identity -- so a declared-but-unverified gate reports cannot-determine
            # the same way check-gate-evidence.sh does, never a pass.
            gate_unmet: (.complete
                         and ((($m.gate // "") | length) > 0)
                         and ((($m.gate_evidence // []) | length) == 0)) } ] as $ms_all
# A completed milestone leaves the file entirely once it has LANDED ON EVERY DECLARED LINE
# (specs/931), not merely once its review state is merged. Two sub-cases, both folded into
# $landed_signal below:
#   - declared landing_lines exist (landed_covered is true/false, never null): landed_covered
#     IS the signal -- milestone_landed_on_every_line_jq already resolves the legacy
#     review.state=="merged"-with-no-landed[]-at-all compatibility case internally, so no
#     separate OR-branch is needed here.
#   - no landing_lines declared (landed_covered is null -- the per-line conjunct is OMITTED
#     entirely, never evaluated as vacuously true or false): fall back to "has reconcile
#     recorded ANYTHING for this milestone" -- landed_any (ss_cmd_reconcile writes a landed[]
#     entry, keyed on the literal <remote>/<branch>, for EVERY close after this mechanism
#     landed, declared lines or not -- D4) OR the legacy review_state=="merged" (a store closed
#     before this mechanism existed, which never wrote landed[] at all). Either signal alone is
#     sufficient; this is what keeps an undeclaring repository render-drop behaviour byte
#     identical both for a store closed before this mechanism existed and for one closed after.
| [ $ms_all[]
    | . + { landed_signal:
              (if .landed_covered == null
               then (.landed_any or .review_state == "merged")
               else .landed_covered end) } ] as $ms_all
| [ $ms_all[] | select((.complete and .landed_signal) | not) ] as $ms
| [ $ms[] | select(.complete | not) ] as $ms_open
| ( (.primary_goals // [])
    | if type == "array" then
        map(select(
          (type == "string" and length > 0)
          or (type == "object" and ((.title // "") != "") and ((.aim // "") != ""))))
      else [] end ) as $pg
| ( if ($pg | length) > 0 then $pg
    else [(.active_goal // "") | select(type == "string" and length > 0)] end ) as $goals
| ( [ $goals[] | select(type == "object") | (.milestone_ids // [])[] ] | unique ) as $claimed
| ( [ $ms[] | select((.id | IN($claimed[])) | not) ] ) as $orphans
| ( $open - [$ms_open[].batches[].ids[]] | sort ) as $unscheduled
# runnable: every batch that can really run, in milestone order first and then by the number of
# its runnable members, descending -- so the biggest available batch leads within its milestone.
| ( [ $ms_open | to_entries[]
      | .key as $mi | .value as $m
      | $m.batches[]
      | select(.runnable)
      | . + { m_index: $mi, m_id: $m.id, m_title: $m.title } ]
    | sort_by(.m_index, - (.ready_open | length), .n) ) as $runnable_batches
# blockers: every hold, external block and owed decision among the OPEN tasks, each scored by
# what clearing it would really free, ranked by that score and then by task number. Rendered
# whether or not anything is runnable.
| ( [ $open[]
      | . as $b
      | ( $readiness[$b | tostring] // "" ) as $r
      | ( if $r == "status:hold" then "hold"
          elif $r == "status:ext_blocked" then "ext"
          elif $r == "status:partial" and (($decisions[$b | tostring] // false) == true) then "decision"
          else null end ) as $kind
      | select($kind != null)
      | { num: $b,
          kind: $kind,
          title: ($titles[$b | tostring] // ""),
          score: blocker_score($b; $ap; $open; $readiness) } ]
    | sort_by(- .score, .num) ) as $blockers
| ( L($sentinel), L("# Roadmap"), L(""),
    L("## Goals"), L(""),
    ( if ($goals | length) == 0 then L("_No goal recorded._"), L("")
      else
        ( $goals[]
          | if type == "string" then L("- " + clean), L("")
            else
              . as $g
              | L("- **" + ($g.title | clean) + "**: " + ($g.aim | clean)),
                ( ($g.milestone_ids // [])[]
                  | . as $id
                  | ( [ $ms[] | select(.id == $id) ] ) as $hit
                  | if ($hit | length) > 0 then ($hit[0] | milestone_line("  "))
                    # An id that resolves in the full milestone array but not in the rendered
                    # one left the file on its own terms (completed and merged) -- it is
                    # omitted silently, never reported as dangling. Only an id no milestone
                    # carries at all is reported, so a typo is visible and never dropped.
                    elif ([ $ms_all[] | select(.id == $id) ] | length) > 0 then empty
                    else L("  - " + $id + ": no milestone carries this id") end ),
                L("")
            end )
      end ),
    ( if ($orphans | length) > 0 then
        L("- No goal"),
        ( $orphans[] | milestone_line("  ") ),
        L("")
      else empty end ),
    L("## Available now"), L(""),
    ( if ($runnable_batches | length) == 0 then
        L("Nothing is runnable right now."), L("")
      else
        ( $runnable_batches[]
          | L("**" + .m_id + " batch " + (.n | tostring) + "** -- " + (.description | clean)),
            L(""), L("```"),
            L("/orchestrate " + (.open | map(tostring) | join(", "))
              + (if .flags == "" then "" else " " + (.flags | clean) end)),
            L("```"), L("") )
      end ),
    ( if ($blockers | length) == 0 then empty
      else
        L("### Worth clearing"), L(""),
        ( [ $blockers[] | select(.score > 0) ] ) as $freeing
        | ( [ $blockers[] | select(.score == 0) ] ) as $freeing_nothing
        | ( if ($freeing | length) == 0
            then L("Clearing any one of these frees nothing on its own.")
            else
              ( $freeing[]
                | L("- " + blocker_kind_label(.kind) + ": " + (.num | tostring)
                    + (if .title == "" then "" else " (" + (.title | trunc(60)) + ")" end)
                    + " -- clearing it frees " + (.score | tostring)
                    + (if .score == 1 then " open task" else " open tasks" end)) )
            end ),
          # A blocker that frees nothing on its own is not worth clearing by the title of this
          # section, but it is still blocking its own task -- so it is reduced to one line of
          # numbers rather than dropped, the same treatment an open task in no batch gets. This
          # is what keeps the section from growing one line per held task as holds accumulate.
          ( if ($freeing_nothing | length) == 0 then empty
            else
              L(""),
              L("Blocking only themselves ("
                + ($freeing_nothing | length | tostring) + "): "
                + ($freeing_nothing | map(.num | tostring) | join(", ")))
            end ),
          L("")
      end ),
    ( $ms_open[] | msection($titles) ),
    ( if ($unscheduled | length) > 0 then
        L("## Open tasks in no batch"), L(""),
        L(($unscheduled | map(tostring) | join(", "))), L("")
      else empty end ) )
'

# format_task_row NUM TOKEN DESC -> one member line: "{num} {token}" padded to 20 columns, the
# description truncated so the line stays within 100 characters.
format_task_row() {
  local num="$1" tok="$2" desc="$3" prefix width avail trimmed
  prefix="$(printf '%s %s' "$num" "$tok")"
  width=${#prefix}
  if [[ "$width" -lt 20 ]]; then
    printf -v prefix '%-20s' "$prefix"
  else
    prefix="${prefix}  "
  fi
  avail=$((100 - ${#prefix}))
  trimmed="$desc"
  if [[ "${#trimmed}" -gt "$avail" && "$avail" -gt 3 ]]; then
    trimmed="${trimmed:0:$((avail - 3))}..."
  fi
  printf '%s\n' "${prefix}${trimmed}" | sed 's/[[:space:]]*$//'
}

# build_readiness_json -> the shared readiness predicate's READY_REASON map as one JSON object,
# {"<task number>": "<reason>"}. This is the ONE computation of readiness in this script: it
# calls scripts/lib/task-readiness-lib.sh's build_ready_set() and serializes its result for
# MS_RENDER_JQ, which reads the map and never re-derives the predicate.
build_readiness_json() {
  local key
  # STATE_FILE is task-readiness-lib.sh's documented caller contract -- build_ready_set() reads
  # it, so it is consumed by the sourced library rather than by this function's own body.
  # shellcheck disable=SC2034  # read by the sourced lib/task-readiness-lib.sh, not here
  STATE_FILE="$STATE_PATH"
  build_ready_set
  if [[ "${#READY_REASON[@]}" -eq 0 ]]; then
    echo '{}'
    return 0
  fi
  for key in "${!READY_REASON[@]}"; do
    printf '%s\t%s\n' "$key" "${READY_REASON[$key]}"
  done | jq -R -s -c 'split("\n") | map(select(length > 0) | split("\t"))
                      | map({(.[0]): .[1]}) | add // {}'
}

# build_decisions_json -> {"<task number>": true} for every OPEN task that owes the operator an
# unanswered blocking decision, read through lib/pending-decision-lib.sh. Evaluated once here in
# the shell pre-pass and passed into MS_RENDER_JQ, so the render stays one jq pass. A task
# directory that cannot be resolved, or that carries no blocking decision, simply does not
# appear in the map.
build_decisions_json() {
  local specs_root num task_dir out=""
  specs_root="$(dirname "$STATE_PATH")"
  while read -r num; do
    [[ -n "$num" ]] || continue
    task_dir="$(pending_decision_dir_for_task "$num" "$specs_root")"
    [[ -n "$task_dir" ]] || continue
    if task_owes_pending_decision "$task_dir"; then
      out+="${num}"$'\n'
    fi
  done < <(jq -r '.[] | select(.status == "partial") | .project_number' <<<"$active_tasks_json")
  if [[ -z "$out" ]]; then
    echo '{}'
    return 0
  fi
  printf '%s' "$out" | jq -R -s -c 'split("\n") | map(select(length > 0))
                                   | map({(.): true}) | add // {}'
}

# render_milestone_file -> the whole generated file on stdout.
render_milestone_file() {
  local us=$'\x1f' archive_path arch_file plan readiness_json decisions_json
  archive_path="$(dirname "$STATE_PATH")/archive/state.json"
  arch_file="/dev/null"
  if [[ -f "$archive_path" ]] && jq -e 'type == "object"' "$archive_path" >/dev/null 2>&1; then
    arch_file="$archive_path"
  fi

  readiness_json="$(build_readiness_json)" || readiness_json='{}'
  [[ -z "$readiness_json" ]] && readiness_json='{}'
  decisions_json="$(build_decisions_json)" || decisions_json='{}'
  [[ -z "$decisions_json" ]] && decisions_json='{}'

  # declared_lines_json -- this repository's own declared landing_lines ids, resolved once here
  # (the same one-shot-input-before-the-one-jq-pass pattern readiness_json/decisions_json above
  # already follow), for MS_RENDER_JQ's per-line render-drop widening (specs/931).
  # batch_admission_landing_lines itself already fails open to nothing declared (empty stdout);
  # the explicit emptiness check below avoids feeding that empty string to jq, which would
  # otherwise error on empty input rather than degrading to "[]".
  local declared_lines_raw="" declared_lines_json=""
  declared_lines_raw="$(batch_admission_landing_lines "$PROJECT_ROOT")"
  if [[ -n "$declared_lines_raw" ]]; then
    declared_lines_json="$(printf '%s' "$declared_lines_raw" | jq -c '[.[].id]' 2>/dev/null)"
  fi
  [[ -n "$declared_lines_json" ]] || declared_lines_json='[]'

  plan="$(jq -r --slurpfile arch "$arch_file" --argjson terminal "$TERMINAL_JQ" \
    --argjson readiness "$readiness_json" \
    --argjson decisions "$decisions_json" \
    --argjson declared_lines "$declared_lines_json" \
    --arg sentinel "$ROADMAP_GENERATED_SENTINEL" "$MS_RENDER_JQ" "$STATE_PATH")"

  local kind a b c
  while IFS="$us" read -r kind a b c; do
    case "$kind" in
      L) printf '%s\n' "$a" ;;
      R) format_task_row "$a" "$b" "$c" ;;
    esac
  done <<<"$plan" | cat -s
}

mode_print() {
  render_milestone_file
}

# refuse_non_generated VERDICT -> prints a named, loud refusal to stderr (the reason, the
# file's actual ## headers, and the migration that resolves it) and returns 1. PERMANENT
# property -- see roadmap-format.md's destructive-overwrite-refusal subsection.
refuse_non_generated() {
  local verdict="$1" reason=""
  case "$verdict" in
    classic) reason="it is a hand-authored file in the classic eight-header layout" ;;
    stage) reason="it is a hand-authored file in the stage layout" ;;
    *) reason="its first line is not the generated sentinel and its layout is not recognised" ;;
  esac
  {
    echo "ERROR: --${MODE} refuses to write ${ROADMAP_PATH}: ${reason} (verdict: ${verdict})."
    echo "       This script overwrites only a file it generated, whose first line is:"
    echo "         ${ROADMAP_GENERATED_SENTINEL}"
    echo "       Run migrate-roadmap-to-milestones.sh (--dry-run first) to move this file's content"
    echo "       into state and a retained-prose file; it then writes the generated file itself."
    echo "       Actual headers in this file:"
    # A file with no "## " header at all makes grep's own no-match the normal case here, not a
    # failure.
    grep -n '^## ' "$ROADMAP_PATH" | sed 's/^/         /' || true
  } >&2
  return 1
}

# write_or_diff NEW_CONTENT -> --dry-run prints a unified diff and writes nothing; otherwise
# writes NEW_CONTENT to a staging file and mv's it into place atomically.
#
# Also emits one named OUTCOME: line to stderr, alongside (not instead of) the EXIT trap's
# frozen marker -- this line precedes that marker since it is printed here, before this
# function returns and the script proceeds to exit. The marker's six count fields are
# byte-identical between a changed write and a no-op write, so this line is the only
# discriminator a caller has between "rewrote" and "left unchanged" without diffing the file
# itself. Content comparison uses `cmp -s` against the staging file already materialized here,
# not a fresh read -- see roadmap-format.md's Stderr Marker and Failure Diagnostics subsection.
write_or_diff() {
  local new_content="$1" tmp changed_desc
  if [[ "$DRY_RUN" -eq 1 ]]; then
    local base="$ROADMAP_PATH"
    [[ -f "$base" ]] || base="/dev/null"
    tmp="$(mktemp)"
    printf '%s\n' "$new_content" >"$tmp"
    if cmp -s "$base" "$tmp"; then
      changed_desc="no content change"
    else
      changed_desc="content would change"
    fi
    echo "OUTCOME: --${MODE} --dry-run diffed ${ROADMAP_PATH}; wrote nothing (layout=${ROADMAP_LAYOUT}, ${changed_desc})" >&2
    diff -u "$base" "$tmp" || true
    rm -f "$tmp"
  else
    tmp="$(mktemp "$(dirname "$ROADMAP_PATH")/.roadmap-integration.XXXXXX")"
    printf '%s\n' "$new_content" >"$tmp"
    if [[ -f "$ROADMAP_PATH" ]] && cmp -s "$ROADMAP_PATH" "$tmp"; then
      changed_desc=""
    else
      changed_desc="content changed"
    fi
    mv "$tmp" "$ROADMAP_PATH"
    if [[ -n "$changed_desc" ]]; then
      echo "OUTCOME: --${MODE} rewrote ${ROADMAP_PATH} (layout=${ROADMAP_LAYOUT}, ${changed_desc})" >&2
    else
      echo "OUTCOME: --${MODE} left ${ROADMAP_PATH} unchanged (layout=${ROADMAP_LAYOUT}, no content change)" >&2
    fi
  fi
}

mode_regenerate() {
  local verdict new_content
  verdict="$(roadmap_preflight_classify "$ROADMAP_PATH")"
  ROADMAP_LAYOUT="$verdict"
  PRUNED_COUNT=0
  RETAINED_COUNT=0

  case "$verdict" in
    generated) ;;
    absent)
      if ! jq -e '(.roadmap_milestones // []) | length > 0' "$STATE_PATH" >/dev/null 2>&1; then
        echo "NOTE: no roadmap at ${ROADMAP_PATH} and no milestone in state; --regenerate is a supported no-op." >&2
        return 0
      fi
      ROADMAP_LAYOUT="generated"
      ;;
    *)
      refuse_non_generated "$verdict"
      return 1
      ;;
  esac

  new_content="$(render_milestone_file)"
  [[ -n "$new_content" ]] || { echo "ERROR: render produced no output" >&2; return 1; }
  mkdir -p "$(dirname "$ROADMAP_PATH")"
  write_or_diff "$new_content"
}

# mode_prune -- DEPRECATED ALIAS for --regenerate. A file rendered wholly from live state
# cannot accumulate terminal cruft, so there is nothing left for a separate prune pass to
# remove. Prints one named stderr deprecation note, then reassigns $MODE to "regenerate" and
# dispatches to mode_regenerate -- every downstream message (the stderr marker's mode= field,
# the OUTCOME: line, a refusal's named reason) is therefore indistinguishable from a direct
# --regenerate invocation. The flag itself stays accepted and the stderr marker's pruned= field
# stays present (always 0), so every existing caller keeps working unchanged.
mode_prune() {
  echo "NOTE: --prune is deprecated: a file rendered from live state accumulates no terminal cruft; running --regenerate instead." >&2
  MODE="regenerate"
  mode_regenerate
}

case "$MODE" in
  print)
    output="$(mode_print)"
    printf '%s\n' "$output"
    ;;
  regenerate) mode_regenerate ;;
  prune) mode_prune ;;
esac
