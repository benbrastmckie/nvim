#!/usr/bin/env bash
# orchestrate-suggest-next-batch.sh — Next-admissible-batch suggestion (Mode A) and
# alternatives-on-conflict (Mode B) for /orchestrate, both established EXCLUSIVELY by invoking
# the real `orchestrate-batch-admit.sh` predicate and reading its verdicts.
#
# Purpose: at the end of an orchestration (Mode A), suggest the next most natural batch of tasks
# to run after clearing context — a batch that `orchestrate-batch-admit.sh` would ACTUALLY ADMIT
# together, so the user can open a fresh session and run it directly. When an orchestration is
# instead REFUSED for conflicting with an in-flight one (Mode B), suggest nearby task sets drawn
# from the orchestration queue that could run in parallel instead. Both modes share one
# admission-probe function; neither mode ever re-derives, approximates, or forks the collision
# predicate itself.
#
# ── (a) Binding constraint ──────────────────────────────────────────────────────────────────────
# Admissibility is established ONLY by invoking `orchestrate-batch-admit.sh` and reading its
# NDJSON verdicts. A second, locally-reimplemented copy of that predicate would inevitably drift
# from the real one, and a suggestion the real script then refuses at actual dispatch time is
# worse than offering no suggestion at all. This script therefore contains NO directory-prefix
# overlap comparison, no hand-rolled copy of the shared overlap predicate's jq helper functions,
# and does not source the shared overlap-predicate library the real admission script and its
# siblings source (see `context/patterns/file-footprint-overlap.md` for that canonical
# predicate) — every overlap fact this script consumes arrives as a structured field on a
# verdict object (`defer_reason`, `collision_scope`, `colliding_task_number`, `overlapping_path`,
# `absent_scope_advisory`, `designated_absent_candidate`), never computed here.
#
# ── (b) Self-modification-hazard disposition ────────────────────────────────────────────────────
# This script is NOT added to `context/reference/orchestrator-critical-paths.json`. It fails the
# reachability half of that list's two-conjunctive admission test (reachable on the MT dispatch
# path AND decision-relevant): this script runs strictly AFTER, or entirely independently of, the
# admission/wave/lock decisions of the invocation it reports on — it never feeds back into one.
# This is the same disposition already recorded for its Move 5 sibling,
# `orchestrate-conclusion-aggregate.sh`; see `context/patterns/batch-orchestration-guardrails.md`'s
# Exclusion Table for the shared row.
#
# ── (c) Edge-direction convention (Decision 1) ──────────────────────────────────────────────────
# When the edge-proposing step (Mode A and Mode B both delegate to it) proposes a serializing
# `dependencies[]` edge for a colliding pair, the LOWER `project_number` is always rendered as the
# predecessor: `--depends-on-add` is called on the HIGHER-numbered task, which is the task that
# *gains* the dependency. This is a deterministic RENDERING choice only, chosen for consistency
# with `orchestrate-predispatch-review.sh`'s existing Class D display convention and the
# self-modification tie-breaker's ascending-first convention. It is explicitly NOT a claim that
# task numbering reveals a pre-existing truth about which task logically precedes the other —
# `context/patterns/multi-task-operations.md` warns against exactly that inference.
#
# ── (d) Propose-by-default / --write-edges split (Decision 2) ──────────────────────────────────
# In its default form, the edge-proposing step only PRINTS the exact
# `update-task-status.sh ... --depends-on-add=[...]` command alongside the ordered-sequence
# suggestion — it never mutates `specs/state.json` unasked. The explicit `--write-edges` flag
# performs that write, then RE-INVOKES the real admission probe over the same candidate set and
# shows both members flip to `admit`. Neither form may ever silently drop a colliding pair from
# the suggestion.
#
# ── (e) Suggestions are time-stamped claims, not guarantees (Decision 6) ────────────────────────
# Every rendered suggestion states plainly that the set was admissible WHEN SUGGESTED and should
# be re-verified at actual dispatch time — the real admission check at dispatch remains the sole
# source of truth. Mode A and Mode B both leave `specs/state.json` unchanged in their default
# (non-`--write-edges`) form.
#
# ── (f) Aim-led, milestone-wide candidate source (Mode A primary) ──────────────────────────────
# Mode A (`--next-batch`) opens with the chosen milestone's own `aim`/`title` prose (read through
# `lib/roadmap-entries-lib.sh` for the batch list and this script's own `milestone_meta()` for
# `aim`/`title`), never with mechanism. The chosen milestone is the `milestone_maturity_candidate()`
# pick, or the `--goal`-matched milestone (section (g) below) when one is given. The primary
# candidate source is the UNION of that milestone's own ready members ACROSS ALL of its batches
# (authored order, deduplicated, capped at `MAX_TASKS`) — authored batches are the ORDERING INPUT
# and the render label now, never the probe unit: there is no longer a batch-at-a-time walk, and
# no per-batch target-band short-circuit. The union is readiness-filtered locally (the same shared
# predicate the mechanical fallback uses — `build_ready_set()` / `task_is_ready()` below), then
# handed, unmodified, to the SAME `suggest_from_candidates()` -> `probe_candidate_set()` ->
# `orchestrate-batch-admit.sh` chain every other candidate source uses — readiness is local and
# pre-probe, but admissibility is established exclusively by that chain, per binding constraint
# (a) above; a `file_scope` collision inside the union is sequenced by that chain's own
# edge-proposing pass, never excluded and never a reason to fall through to the mechanical
# fallback. When no milestone is admissible at all (no milestone layer at all, every milestone
# closed, the chosen milestone has no ready member, or its whole union probes to a stable defer),
# ONE explicit sentence states why before falling through to Decision 5's single mechanical
# fallback option. A terminal or absent (stale) member omitted from the union keeps its own loud
# `FINDING` line above the footer regardless of `--diagnostics` — an authoring defect, never
# routine diagnostics. Every other mechanical detail (batches checked/skipped/deferred, the ready
# tally, width vs. the advisory target band, per-task admit/defer verdicts, which fallback
# criterion rendered) collapses into one compact footer line (`render_diagnostics_footer()`);
# `--diagnostics` (default off) restores the full per-member/per-task detail above that line.
#
# ── (g) Goal scoping (`--goal`, Mode A only) ────────────────────────────────────────────────────
# `--goal <value>` sits on the SAME seam section (f) above already draws for the milestone-wide
# candidate source: it changes WHICH sets get probed, never WHAT establishes admissibility (that
# is still exclusively `orchestrate-batch-admit.sh`, per binding constraint (a)). The value is
# resolved ONCE, before any probe, against exactly two rosters in order: `active_topics` (exact,
# case-insensitive), then `roadmap_milestones[].id` (exact, case-insensitive) -- no substring,
# fuzzy, or free-text matching, and no third matching mode. A topic match intersects the ready
# pool with every task whose own `topic` field equals the matched value, before either candidate
# source runs, so BOTH the milestone-wide union and the mechanical fallback criteria see the
# scoped pool. A milestone match PINS the chosen milestone to the matched id (overriding
# `milestone_maturity_candidate()`) and scopes the mechanical fallback's own ready pool to the
# union of that milestone's own batches' `task_ids` -- so a milestone goal stays effective even
# when that milestone's whole ready union defers, never reverting to the unscoped pool. A member
# excluded by the goal (ready, but out of scope) is named with its own `goal:<value>` reason under
# `--diagnostics`, distinct from a readiness exclusion. Exactly one of three outcomes renders,
# never collapsed into one generic line: (a) the goal matched a roster but zero ready members fall
# in scope; (b) the goal matched and every scoped candidate deferred this round; (c) the goal
# matched neither roster -- one explicit line naming both rosters checked, exit 0, zero probes
# attempted. `--goal` is accepted for `--next-batch` only; supplying it with `--alternatives` is a
# usage error (exit 2). `--diagnostics` is likewise accepted for `--next-batch` only.
#
# Usage:
#   orchestrate-suggest-next-batch.sh --next-batch --session-id <id> [--max-tasks <N>] [--goal <value>] [--write-edges] [--diagnostics]
#       Mode A: open with the chosen milestone's aim (or the one-sentence reason none is
#       admissible), build the ready-candidate pool from specs/state.json, select a candidate set
#       by the documented selection doctrine, and render the first set the real admission script
#       admits (or an ordered sequence, for a colliding pair, per the edge-proposing step).
#   orchestrate-suggest-next-batch.sh --alternatives --session-id <id> [--max-tasks <N>] [--write-edges]
#       Mode B: read the live orchestration queue (`task-lock.sh queue-list`) and search, bounded,
#       for a candidate set disjoint from every live queue entry — for use when an orchestration
#       was just refused by the blocking `queue-check` gate.
#   orchestrate-suggest-next-batch.sh --help
#       Show this usage and exit 0.
#
# Exactly one of --next-batch, --alternatives, --help is required; supplying zero, more than one,
# or an unrecognized flag is a usage error (exit 2) with a loud stderr line naming the problem —
# never a silent default to either mode.
#
# --session-id <id>: forwarded verbatim to `orchestrate-batch-admit.sh --session-id` on every
# probe this script makes, so the session-registry contention input stays active. Required for
# both --next-batch and --alternatives (omitting it degrades the real admission script's own
# session-registry input — see that script's own header); NOT required for --help.
#
# --max-tasks <N>: truncation cap for the selected candidate set, default 8 (MAX_TASKS, per
# `context/patterns/batch-orchestration-guardrails.md`'s batch-size cap). Territory-mandatory
# members are always ordered first, so a trim never splits a mandatory group off the end; priority
# ordering (see task-readiness-lib.sh's READY_PRIORITY_RANK) is strictly WITHIN a group, so it
# cannot itself split a territory-mandatory group off the end either.
#
# --goal <value>: see (g) above. `--next-batch` only; a usage error (exit 2) with --alternatives.
#
# --diagnostics: restores the full per-member/per-task detail the default render collapses into
# one footer line (section (f)/(g)). Default off. `--next-batch` only; a usage error (exit 2)
# with --alternatives.
#
# --write-edges: see (d) above. Default off.
#
# Exit codes:
#   0 - a suggestion (or ordered sequence) was rendered, OR the ready/candidate pool was
#       genuinely empty and an explicit "no suggestible batch" line was printed. A candidate pool
#       reaching empty is NEVER a nonzero exit. An unmatched --goal also exits 0 (g).
#   2 - usage error (missing/duplicate mode, unrecognized flag, non-integer --max-tasks,
#       --session-id missing for a mode that requires it, or --goal supplied with --alternatives).
#   3 - specs/state.json unavailable (missing or unparseable), or `orchestrate-batch-admit.sh`
#       could not be located/invoked — a documented, non-usage failure. Fails loud; never
#       silently suggests nothing.

set -euo pipefail

usage() {
  sed -n '2,139p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

# --- Paths (sourced BEFORE argument parsing, including --help — same universal-refusal
#     convention as every sibling Move 5 script: this script is not runnable from the source
#     store under any flag, not even --help. See deploy-root-guard.sh for the dual deployed-tree
#     (.claude/scripts/ vs .opencode/scripts/) tolerance this resolution relies on.) ---
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/common.sh"
PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"
. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 1

if [ $# -eq 0 ]; then
  usage
  exit 2
fi

MODE=""
session_id_arg=""
max_tasks_arg=""
goal_arg=""
# shellcheck disable=SC2034 # consumed by the edge-proposing step's --write-edges branch
write_edges_flag=false
# DIAGNOSTICS_MODE (Decision 3/Part 2): default off. Restores the full per-member/per-task
# detail the default render collapses into render_diagnostics_footer()'s one compact line.
DIAGNOSTICS_MODE=false

while [ $# -gt 0 ]; do
  case "$1" in
    --next-batch)
      if [ -n "$MODE" ]; then
        echo "ERROR: orchestrate-suggest-next-batch.sh: exactly one of --next-batch, --alternatives, --help is required (got a second mode flag: --next-batch)." >&2
        exit 2
      fi
      MODE="next-batch"
      shift
      ;;
    --alternatives)
      if [ -n "$MODE" ]; then
        echo "ERROR: orchestrate-suggest-next-batch.sh: exactly one of --next-batch, --alternatives, --help is required (got a second mode flag: --alternatives)." >&2
        exit 2
      fi
      MODE="alternatives"
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    --session-id)
      session_id_arg="${2:-}"
      shift 2
      ;;
    --session-id=*)
      session_id_arg="${1#--session-id=}"
      shift
      ;;
    --max-tasks)
      max_tasks_arg="${2:-}"
      shift 2
      ;;
    --max-tasks=*)
      max_tasks_arg="${1#--max-tasks=}"
      shift
      ;;
    --write-edges)
      # shellcheck disable=SC2034 # consumed by the edge-proposing step's --write-edges branch
      write_edges_flag=true
      shift
      ;;
    --goal)
      goal_arg="${2:-}"
      shift 2
      ;;
    --goal=*)
      goal_arg="${1#--goal=}"
      shift
      ;;
    --diagnostics)
      DIAGNOSTICS_MODE=true
      shift
      ;;
    *)
      echo "ERROR: orchestrate-suggest-next-batch.sh: unrecognized argument: $1" >&2
      usage
      exit 2
      ;;
  esac
done

if [ -z "$MODE" ]; then
  echo "ERROR: orchestrate-suggest-next-batch.sh: exactly one of --next-batch, --alternatives, --help is required." >&2
  usage
  exit 2
fi

if [ -z "$session_id_arg" ]; then
  echo "ERROR: orchestrate-suggest-next-batch.sh: --session-id is required for --${MODE}." >&2
  exit 2
fi

if [ -n "$goal_arg" ] && [ "$MODE" = "alternatives" ]; then
  echo "ERROR: orchestrate-suggest-next-batch.sh: --goal is accepted for --next-batch only (got --goal with --alternatives)." >&2
  exit 2
fi

if [ "$DIAGNOSTICS_MODE" = true ] && [ "$MODE" = "alternatives" ]; then
  echo "ERROR: orchestrate-suggest-next-batch.sh: --diagnostics is accepted for --next-batch only (got --diagnostics with --alternatives)." >&2
  exit 2
fi

MAX_TASKS=8
if [ -n "$max_tasks_arg" ]; then
  if ! [[ "$max_tasks_arg" =~ ^[0-9]+$ ]]; then
    echo "ERROR: orchestrate-suggest-next-batch.sh: '--max-tasks $max_tasks_arg' is not a non-negative integer." >&2
    exit 2
  fi
  MAX_TASKS="$max_tasks_arg"
fi

# TARGET_WIDTH_FLOOR / TARGET_WIDTH_CEILING: the advisory target band rendered in
# render_diagnostics_footer()'s "width vs. advisory target band" info, informational only --
# never a selection or admission gate. Decision 2's milestone-wide widening always selects the
# WIDEST admissible union (capped at MAX_TASKS); this band is no longer a short-circuit
# threshold (the pre-widening per-candidate size-adjusted target machinery it used to gate is
# retired along with the batch-at-a-time walk it belonged to).
TARGET_WIDTH_FLOOR=3
TARGET_WIDTH_CEILING=7

STATE_FILE="$PROJECT_ROOT/specs/state.json"
if [ ! -f "$STATE_FILE" ] || ! jq -e . "$STATE_FILE" > /dev/null 2>&1; then
  echo "ERROR: orchestrate-suggest-next-batch.sh: $STATE_FILE is missing or unparseable; cannot compute a suggestion." >&2
  exit 3
fi

# milestone_meta(<milestone_id>): Decision 1's milestone-metadata accessor -- an ordinary jq read
# against STATE_FILE, like candidate_size_units() above, NOT a change to
# lib/roadmap-entries-lib.sh (shared with other consumers, out of scope for this task). Prints
# "title<TAB>aim" for the named milestone id, or nothing at all when no milestone has that id
# (the caller's own `IFS=$'\t' read` then leaves both fields empty, never erroring).
milestone_meta() {
  local mid="$1"
  jq -r --arg mid "$mid" '
    ( (.roadmap_milestones // [])[] | select(.id == $mid) ) as $m
    | [($m.title // ""), ($m.aim // "")] | @tsv
  ' "$STATE_FILE" 2>/dev/null
}

# ── Footer accumulator globals (Part 2's diagnostics collapse) -- populated by
#    suggest_from_roadmap_batches() and mode_next_batch()'s own fallback loop, read exactly once
#    by render_diagnostics_footer() at the end of one mode_next_batch() invocation. Plain script
#    globals, the same convention PROBE_CAP_HIT/AUTHORED_BATCH_FLAGS above already use. ─────────
FOOTER_READY_TOTAL=0
FOOTER_MILESTONE_ID=""
FOOTER_BATCHES_TOTAL=0
FOOTER_BATCHES_SKIPPED=0
FOOTER_BATCHES_DEFERRED=0
FOOTER_CRITERION_LABEL=""
FOOTER_WIDTH=0
# Dependency-closure counts (Phase 2 of the task that added these): closure width vs. ready
# width, read by render_diagnostics_footer() ONLY when FOOTER_CLOSURE_WIDTH is strictly larger
# than FOOTER_READY_WIDTH -- Decision 2's own trigger, so the footer line is additive and never
# appears on the overwhelmingly common byte-identical-to-before render.
FOOTER_CLOSURE_WIDTH=0
FOOTER_READY_WIDTH=0
# The ready-now subset's own rendered line (Decision 2/the task's own labelled-secondary
# requirement) -- a pre-formatted comma-joined string, empty when the closure is not the
# primary render (nothing additional to show).
FOOTER_READY_NOW_CSV=""

# render_aim_header(): Decision 1's single aim-led opening -- milestone id/title/aim prose, then
# the batch label, then the caller's own "/orchestrate ..." line (rendered separately,
# immediately afterward, by suggest_from_candidates() itself -- this function never prints that
# line). ONE shared definition, called from both the milestone path and the fallback path (Part
# 1: "One render shape, defined once and shared, not two copies that can drift") -- the fallback
# path substitutes its own one-sentence no-milestone statement for the aim/title.
#   render_aim_header milestone <mid> <title> <aim> <batch_label>
#   render_aim_header fallback <one_sentence_reason>
render_aim_header() {
  local mode="$1"; shift
  echo ""
  if [ "$mode" = "milestone" ]; then
    local mid="$1" title="$2" aim="$3" batch_label="$4"
    echo "${mid}: ${title}"
    [ -n "$aim" ] && echo "${aim}"
    if [ -n "$batch_label" ]; then
      echo ""
      echo "${batch_label}"
    fi
  else
    local reason="$1"
    echo "No milestone admissible: ${reason}"
  fi
}

# render_diagnostics_footer(): Part 2's single compact footer line -- every mechanical detail
# (the ready tally, batches checked/skipped/deferred, width vs. the advisory target band, which
# fallback criterion rendered) collapses into here, plus Decision 4's condensed
# admissible-when-suggested caveat. Always printed, diagnostics or not -- this is the one place
# this information still lives by default; --diagnostics additionally restores the full
# per-member/per-task detail ABOVE this line via the gated echo sites elsewhere in this script,
# and is called out here as the remedy for a reader who wants it.
# _join_sep(<sep> <item...>): joins every remaining argument with the (possibly multi-character)
# separator $1. `local IFS='; '; ... "${arr[*]}"` joins with only IFS's FIRST character under
# bash's own `$*` semantics, which would silently drop the space half of a "; " separator -- this
# helper exists so render_diagnostics_footer() and suggest_from_roadmap_batches()'s batch-label
# builder both get the real multi-character separator.
_join_sep() {
  local sep="$1"; shift
  local out="" first=true a
  for a in "$@"; do
    if [ "$first" = true ]; then out="$a"; first=false; else out="${out}${sep}${a}"; fi
  done
  printf '%s' "$out"
}

render_diagnostics_footer() {
  local -a parts=()
  [ "$FOOTER_READY_TOTAL" -gt 0 ] && parts+=("${FOOTER_READY_TOTAL} ready candidate(s) this invocation")
  if [ -n "$FOOTER_MILESTONE_ID" ]; then
    parts+=("milestone ${FOOTER_MILESTONE_ID}: ${FOOTER_BATCHES_TOTAL} batch(es) checked, ${FOOTER_BATCHES_SKIPPED} skipped, ${FOOTER_BATCHES_DEFERRED} deferred")
  fi
  if [ -n "$FOOTER_CRITERION_LABEL" ]; then
    parts+=("fallback criterion: ${FOOTER_CRITERION_LABEL}")
  fi
  if [ "$FOOTER_WIDTH" -gt 0 ]; then
    parts+=("width ${FOOTER_WIDTH} vs. advisory target band ${TARGET_WIDTH_FLOOR}-${TARGET_WIDTH_CEILING}")
  fi
  if [ "$FOOTER_CLOSURE_WIDTH" -gt "$FOOTER_READY_WIDTH" ]; then
    parts+=("dependency-closed sequence: ${FOOTER_CLOSURE_WIDTH} task(s) vs. ${FOOTER_READY_WIDTH} ready-now")
  fi
  parts+=("verified admissible when suggested, against the current queue/registry -- re-verify at dispatch time")
  [ "$DIAGNOSTICS_MODE" = false ] && parts+=("run with --diagnostics for full per-task/per-batch detail")
  echo ""
  echo "($(_join_sep '; ' "${parts[@]}"))"
}

ADMIT_SCRIPT="${SCRIPT_DIR}/orchestrate-batch-admit.sh"
if [ ! -f "$ADMIT_SCRIPT" ]; then
  echo "ERROR: orchestrate-suggest-next-batch.sh: orchestrate-batch-admit.sh not found at $ADMIT_SCRIPT; cannot establish admissibility." >&2
  exit 3
fi

TRIAGE_SCRIPT="${SCRIPT_DIR}/orchestrate-triage-classify.sh"

# Reuse, never fork: is_terminal_status() (Decision 4's readiness predicate; the terminal-status
# check this script needs, sourced rather than re-transcribed).
if ! . "${SCRIPT_DIR}/lib/task-classification-lib.sh" 2>/dev/null; then
  echo "ERROR: orchestrate-suggest-next-batch.sh: could not source ${SCRIPT_DIR}/lib/task-classification-lib.sh." >&2
  exit 3
fi
# The one accessor for the ordered authored-batch list (milestone shape, flat fallback).
if ! . "${SCRIPT_DIR}/lib/roadmap-entries-lib.sh" 2>/dev/null; then
  echo "ERROR: orchestrate-suggest-next-batch.sh: could not source ${SCRIPT_DIR}/lib/roadmap-entries-lib.sh." >&2
  exit 3
fi

# ── Goal scoping (header section (g)) ───────────────────────────────────────────────────────────
# GOAL_KIND: "" (no --goal given), "topic", or "milestone" -- set exactly once, by resolve_goal(),
# before any probe. GOAL_VALUE: the matched roster entry's own casing (never the raw --goal
# argument's casing). GOAL_TASK_SET: the scoped member set -- for a topic goal, every task whose
# own `topic` field matches (case-insensitively) regardless of readiness; for a milestone goal,
# the union of that milestone's own authored batches' task_ids, regardless of readiness. Readiness
# itself is a SEPARATE filter (task_is_ready()); this set only answers "is this task in the
# goal's scope at all".
GOAL_KIND=""
GOAL_VALUE=""
declare -A GOAL_TASK_SET=()

# ── _goal_in_scope(): true when no goal is active, OR the goal is a milestone (already
#    pre-filtered at the batch level by suggest_from_roadmap_batches()'s own read_roadmap_batches()
#    consumption loop, so every task_id reaching this test is already in scope by construction),
#    OR the goal is a topic and this task_num is a GOAL_TASK_SET member. ──────────────────────────
_goal_in_scope() {
  local __tid="$1"
  case "$GOAL_KIND" in
    "") return 0 ;;
    milestone) return 0 ;;
    topic) [ -n "${GOAL_TASK_SET[$__tid]:-}" ] ;;
  esac
}

# ── resolve_goal(): resolves $goal_arg EXACTLY ONCE, before any probe, against exactly two
#    rosters in order -- active_topics, then roadmap_milestones[].id, both exact and
#    case-insensitive, no substring/fuzzy matching. A no-op (returns 0 immediately) when
#    $goal_arg is empty. On a match, populates GOAL_KIND/GOAL_VALUE/GOAL_TASK_SET. On no match
#    against either roster, prints the mandatory single explicit line naming both rosters checked
#    and exits 0 directly -- zero probes attempted, never a silent fall-through to the unscoped
#    pool (outcome (c) of header section (g)). ─────────────────────────────────────────────────
resolve_goal() {
  [ -z "$goal_arg" ] && return 0
  local goal_lc entry entry_lc matched=""
  goal_lc="$(printf '%s' "$goal_arg" | tr '[:upper:]' '[:lower:]')"

  while IFS= read -r entry; do
    [ -z "$entry" ] && continue
    entry_lc="$(printf '%s' "$entry" | tr '[:upper:]' '[:lower:]')"
    if [ "$entry_lc" = "$goal_lc" ]; then
      matched="$entry"
      break
    fi
  done < <(jq -r '(.active_topics // [])[]' "$STATE_FILE" 2>/dev/null)

  if [ -n "$matched" ]; then
    GOAL_KIND="topic"
    GOAL_VALUE="$matched"
    local t t_topic
    while IFS=$'\x1f' read -r t t_topic; do
      [ -z "$t" ] && continue
      [ -z "$t_topic" ] && continue
      if [ "$(printf '%s' "$t_topic" | tr '[:upper:]' '[:lower:]')" = "$goal_lc" ]; then
        GOAL_TASK_SET["$t"]=1
      fi
    done < <(jq -r '
      .active_projects[]
      | [(.project_number|tostring), (.topic // "")]
      | join("\u001f")
    ' "$STATE_FILE" 2>/dev/null)
    return 0
  fi

  matched=""
  while IFS= read -r entry; do
    [ -z "$entry" ] && continue
    entry_lc="$(printf '%s' "$entry" | tr '[:upper:]' '[:lower:]')"
    if [ "$entry_lc" = "$goal_lc" ]; then
      matched="$entry"
      break
    fi
  done < <(jq -r '(.roadmap_milestones // [])[].id' "$STATE_FILE" 2>/dev/null)

  if [ -n "$matched" ]; then
    GOAL_KIND="milestone"
    GOAL_VALUE="$matched"
    local t
    while IFS= read -r t; do
      [ -n "$t" ] && GOAL_TASK_SET["$t"]=1
    done < <(roadmap_entries_batches "$STATE_FILE" | jq -r --arg mid "$matched" '
      select((.milestone // "") == $mid) | (.task_ids // [])[] | tostring
    ')
    return 0
  fi

  echo "No suggestible batch: --goal '${goal_arg}' matched neither a live active_topics entry"
  echo "nor a roadmap_milestones[].id entry -- zero candidates, no probe attempted."
  exit 0
}

# ── Stream-discipline helper (identical convention to orchestrate-cycle-plan.sh's own
#    run_capture_stdout: keeps a collaborator's stdout payload and stderr diagnostics apart, and
#    preserves its exit status) ──────────────────────────────────────────────────────────────────
CAPTURE_DIAG=""
# ROUND_LAST_VERDICTS: set by run_candidate_round() (below) on a stable all-admit round --
# the raw NDJSON verdicts for that round, for the caller to render via render_verdict_evidence().
# A plain script-level global, same convention as CAPTURE_DIAG above.
ROUND_LAST_VERDICTS=""
run_capture_stdout() {
  local __outvar="$1"; shift
  local __diag_file __out __rc=0
  __diag_file=$(mktemp "${TMPDIR:-/tmp}/orchestrate-suggest-capture.XXXXXX")
  __out=$("$@" 2>"$__diag_file") || __rc=$?
  CAPTURE_DIAG=$(cat "$__diag_file" 2>/dev/null || true)
  rm -f "$__diag_file"
  [ -n "$CAPTURE_DIAG" ] && printf '%s\n' "$CAPTURE_DIAG" >&2
  printf -v "$__outvar" '%s' "$__out"
  return "$__rc"
}

# MAX_PROBE_INVOCATIONS (named constant, per Mode B's bounded-search requirement): the hard cap
# on how many times THIS invocation of orchestrate-suggest-next-batch.sh will shell out to the
# real orchestrate-batch-admit.sh. Mode A's own shrink loop is already self-bounding (each round
# strictly removes at least one member from a set no larger than MAX_TASKS, so at most MAX_TASKS
# rounds), but shares this same counter and cap as one uniform safety net rather than a second,
# mode-specific limit. Reaching the cap is rendered EXPLICITLY (via this function's reserved
# return code 9, checked by every caller) — never a silent truncation of the search.
MAX_PROBE_INVOCATIONS=20
PROBE_INVOCATION_COUNT=0

# MAX_BATCH_OPTIONS (Decision 5): the hard cap on how many mechanical fallback options
# mode_next_batch() (Mode A only -- Mode B's mode_alternatives() keeps its existing single-pool
# behavior, per the plan's Non-Goals) renders in one invocation, when the milestone-wide primary
# source (header section (f)) renders nothing at all. Set to 1: the first selection-doctrine
# criterion (shared territory, topic cohesion, graph width, tried in that order) to yield a
# probe-verified set, never all three -- "one mechanical option, not three."
MAX_BATCH_OPTIONS=1

# PROBE_CAP_HIT: set true by run_candidate_round() the moment MAX_PROBE_INVOCATIONS is reached
# (it already prints the explicit cap-reached line at that point). mode_next_batch()'s
# multi-option loop below checks this after every option to stop issuing further options once
# the shared probe budget is exhausted, rather than silently truncating the option list.
PROBE_CAP_HIT=false

# AUTHORED_BATCH_FLAGS (Decision 6a, Phase 4 sub-step 4.1): the CURRENT authored roadmap batch's
# `flags` field, threaded to suggest_from_candidates()'s own joint-`/orchestrate`-line render
# sites. A plain script global, same mechanism and for the same reason PROBE_CAP_HIT above
# already uses one: suggest_from_candidates() has no way to receive a per-call extra argument
# without changing every one of its call sites (both the roadmap walk's authored-batch calls and
# mode_next_batch()'s Phase 2 mechanical-criterion calls), and a `local` declared inside it would
# not be visible to the nested functions (run_candidate_round() et al.) that actually render the
# line. suggest_from_roadmap_batches() sets this to the current authored batch's own flags value
# (or "" when the batch declares none) immediately before EACH suggest_from_candidates() call it
# makes, so a later authored batch in the same walk never inherits an earlier one's flags.
# mode_next_batch()'s mechanical-criterion loop clears this to "" before each of its own calls,
# so a mechanically selected batch never inherits an authored batch's flags either. Empty means
# "append nothing" at the render site, matching roadmap-integration.sh's own cleaning
# convention.
AUTHORED_BATCH_FLAGS=""

# REPORTED_PAIRS (D5): a script-level, INVOCATION-scoped associative set of every file_scope-
# colliding pair ("${lower}:${higher}" keys) already reported via propose_edge_for_pair() --
# "invocation" meaning this one run of orchestrate-suggest-next-batch.sh, never just one
# suggest_from_candidates() call. This is deliberately a plain script global rather than a
# `local` declared inside suggest_from_candidates(): mode_next_batch()'s Phase 2 multi-option
# loop (below) calls suggest_from_candidates() once per criterion within the SAME script
# invocation, and a pair spanning two different criteria' candidate sets (e.g. a
# territory-colliding pair that also appears inside the "width" option's wider pool) must still
# be reported only once across every option -- never once per option. Reset is never needed:
# each script invocation starts with this empty and exits before any second invocation could
# reuse the process.
declare -A REPORTED_PAIRS=()

# ── probe_candidate_set(): the ONE shared admission-probe function. Both Mode A and Mode B call
#    this and only this to establish admissibility — never a local re-derivation. Populates the
#    caller-visible variable named by $1 with the raw NDJSON verdicts (one line per candidate,
#    orchestrate-batch-admit-v7 schema) and returns the real script's own exit status, EXCEPT
#    when the MAX_PROBE_INVOCATIONS cap above is reached: the real admission script is then not
#    invoked at all, and this function returns 9 (a reserved, non-admission-script exit code
#    no caller mistakes for a real verdict stream). ─────────────────────────────────────────────
probe_candidate_set() {
  local __outvar="$1"; shift
  local __phase_map="$1"; shift
  local -a __candidates=("$@")
  PROBE_INVOCATION_COUNT=$((PROBE_INVOCATION_COUNT + 1))
  if [ "$PROBE_INVOCATION_COUNT" -gt "$MAX_PROBE_INVOCATIONS" ]; then
    printf -v "$__outvar" '%s' ""
    return 9
  fi
  local -a __admit_args=(--invocation-count "${#__candidates[@]}" --session-id "$session_id_arg")
  [ -n "$__phase_map" ] && __admit_args+=(--phase-map "$__phase_map")
  run_capture_stdout "$__outvar" bash "$ADMIT_SCRIPT" "${__admit_args[@]}" "${__candidates[@]}"
}

# ── build_ready_set()/task_is_ready()/build_ready_pool() (Decision 4's readiness predicate):
#    moved verbatim to scripts/lib/task-readiness-lib.sh (Phase 1 of the authored-batch width
#    work) so the lint's zero-ready-member and non-dependency-closed findings can share this one
#    predicate rather than forking a second copy. READY_SET is declared inside that library and
#    populated in THIS caller's own shell scope when build_ready_set()/build_ready_pool() is
#    called directly (never via a process substitution) -- see mode_next_batch()'s own comment on
#    why that matters, which stays true after this extraction. ────────────────────────────────────
if ! . "${SCRIPT_DIR}/lib/task-readiness-lib.sh" 2>/dev/null; then
  echo "ERROR: orchestrate-suggest-next-batch.sh: could not source ${SCRIPT_DIR}/lib/task-readiness-lib.sh." >&2
  exit 3
fi
if ! . "${SCRIPT_DIR}/lib/batch-admission-lib.sh" 2>/dev/null; then
  echo "ERROR: orchestrate-suggest-next-batch.sh: could not source ${SCRIPT_DIR}/lib/batch-admission-lib.sh." >&2
  exit 3
fi
# milestone_maturity_candidate() (the roadmap's own "first non-closed milestone in array order"
# predicate): sourced here, never re-derived inline, so read_roadmap_batches()'s stable
# partition below prefers the exact same candidate milestone the conclusion stage names.
if ! . "${SCRIPT_DIR}/lib/milestone-maturity-lib.sh" 2>/dev/null; then
  echo "ERROR: orchestrate-suggest-next-batch.sh: could not source ${SCRIPT_DIR}/lib/milestone-maturity-lib.sh." >&2
  exit 3
fi

# ── read_roadmap_batches(): reads specs/state.json's authored batches through
#    lib/roadmap-entries-lib.sh -- the batches of every non-closed milestone in
#    milestone-then-batch order, or the flat `roadmap_batches` array of a store that carries no
#    `roadmap_milestones` key -- emitting one TSV line per batch
#    ("task_ids_csv<TAB>milestone_id<TAB>ordinal<TAB>flags<TAB>description"; milestone_id is
#    "-" for the flat shape, description is LAST because it is the one field `read`'s
#    IFS-whitespace tab splitting can tolerate being empty (nothing follows it to collapse
#    into), and `flags` (Decision 6a) sits immediately before it rather than after, using the
#    SAME "-" empty-sentinel convention milestone_id already uses -- `flags` is also frequently
#    empty, and an empty MIDDLE field would otherwise collapse into its neighbor under `read`'s
#    IFS-whitespace tab splitting (see the 0x1F note elsewhere in this file for the general
#    hazard this sentinel convention sidesteps without a second delimiter scheme). No authored
#    batch in either shape yields zero lines, so an absent key and an empty array are tolerated
#    IDENTICALLY: both are a zero-probe skip straight to the mechanical render, never a usage
#    error. ───────────────────────────────────────────────────────────────────────────────────
#    Milestone-completing preference: resolves milestone_maturity_candidate() once per call and
#    applies a STABLE PARTITION over the batches above -- the candidate milestone's own batches
#    first, in their own authored order, then every other batch, in its own authored order.
#    Never a sort or a score: a no-op whenever the candidate milestone has no batch (empty
#    candidate id, or no batch carries it), which includes the flat `roadmap_batches` shape
#    (milestone field is always "-", so it never equals a real candidate id) and the
#    every-milestone-closed case (milestone_maturity_candidate() itself returns empty). This
#    changes which authored batch carries which displayed "Authored roadmap batch N" ordinal
#    (batches_total in suggest_from_roadmap_batches() counts batches WALKED, in this
#    post-partition order, never an authored array index) -- intended, and the one thing this
#    seam is meant to change.
read_roadmap_batches() {
  local candidate_mid
  candidate_mid="$(milestone_maturity_candidate "$STATE_FILE")"
  roadmap_entries_batches "$STATE_FILE" | jq -r '
    [((.task_ids // []) | map(tostring) | join(",")), (.milestone // "-"),
     (.ordinal | tostring), (if (.flags // "") == "" then "-" else .flags end),
     (.description // "")]
    | @tsv
  ' | awk -F'\t' -v cand="$candidate_mid" '
    {
      lines[NR] = $0
      mid[NR] = $2
      n = NR
    }
    END {
      if (cand != "") {
        for (i = 1; i <= n; i++) if (mid[i] == cand) print lines[i]
        for (i = 1; i <= n; i++) if (mid[i] != cand) print lines[i]
      } else {
        for (i = 1; i <= n; i++) print lines[i]
      }
    }
  '
}

# ── _render_omission_reasons(): per-omitted-member readiness detail via task_readiness_reason()
#    (Phase 2's additive READY_REASON classifier -- never a second jq pass). Full per-member
#    detail prints ONLY under --diagnostics (Decision 3: routine readiness exclusions are
#    mechanical diagnostics, collapsed into the footer's counts by default). A terminal OR
#    absent (stale) member is DIFFERENT -- an authoring defect, not routine diagnostics -- so
#    EACH keeps its own loud FINDING line above the footer regardless of --diagnostics. $1 is a
#    label for the FINDING line (e.g. "milestone M12"); the remaining args are the omitted
#    task_ids.
#
#    Dependency-closure honesty (Phase 2 of the task that added RENDERED_SET_LOOKUP): the caller
#    populates the global RENDERED_SET_LOOKUP associative array with every member of the FINAL
#    rendered set (reset to empty by callers that have no closure widening, e.g. nothing in this
#    omitted list is ever itself a RENDERED_SET_LOOKUP member -- a member pulled INTO the
#    rendered closure is filtered out of the omitted list entirely by the caller before this
#    function is ever invoked). This function reads it ONLY to decide whether a `waiting:<pred>`
#    member's own PREDECESSOR is now part of the rendered set -- if so, the stock "stays
#    includable once that predecessor completes" line would be actively false (the predecessor
#    is not merely upcoming, it is in THIS batch), so the wording is adjusted instead of reused
#    verbatim. ───────────────────────────────────────────────────────────────────────────────
declare -A RENDERED_SET_LOOKUP=()
_render_omission_reasons() {
  local label="$1"; shift
  local tid reason pred_full pred_num pred_status
  local -a terminal_names=() absent_names=()
  for tid in "$@"; do
    reason="$(task_readiness_reason "$tid")"
    case "$reason" in
      terminal:*)
        terminal_names+=("$tid")
        [ "$DIAGNOSTICS_MODE" = true ] && echo "    - task ${tid}: terminal (${reason#terminal:}) -- never includable"
        ;;
      status:*)
        [ "$DIAGNOSTICS_MODE" = true ] && echo "    - task ${tid}: ${reason#status:} -- not ready for a fresh dispatch"
        ;;
      waiting:*)
        pred_full="${reason#waiting:}"
        pred_num="${pred_full%%(*}"
        pred_status="${pred_full#*(}"
        pred_status="${pred_status%)}"
        if [ -n "${RENDERED_SET_LOOKUP[$pred_num]:-}" ]; then
          [ "$DIAGNOSTICS_MODE" = true ] && echo "    - task ${tid}: waiting on task ${pred_num} (status: ${pred_status}) -- that predecessor is already in this rendered batch"
        else
          [ "$DIAGNOSTICS_MODE" = true ] && echo "    - task ${tid}: waiting on task ${pred_num} (status: ${pred_status}) -- stays includable once that predecessor completes"
        fi
        ;;
      absent)
        absent_names+=("$tid")
        [ "$DIAGNOSTICS_MODE" = true ] && echo "    - task ${tid}: absent from active_projects (stale roadmap member)"
        ;;
      ready)
        if [ "$GOAL_KIND" = "topic" ] && ! _goal_in_scope "$tid"; then
          [ "$DIAGNOSTICS_MODE" = true ] && echo "    - task ${tid}: goal:${GOAL_VALUE} -- ready, but outside this run's goal scope"
        else
          [ "$DIAGNOSTICS_MODE" = true ] && echo "    - task ${tid}: ${reason}"
        fi
        ;;
      *)
        [ "$DIAGNOSTICS_MODE" = true ] && echo "    - task ${tid}: ${reason}"
        ;;
    esac
  done
  if [ "${#terminal_names[@]}" -gt 0 ]; then
    local IFS=', '
    echo "  FINDING: ${label} lists terminal member(s) ${terminal_names[*]} -- roadmap authoring should drop them."
    unset IFS
  fi
  if [ "${#absent_names[@]}" -gt 0 ]; then
    local IFS=', '
    echo "  FINDING: ${label} lists member(s) ${absent_names[*]} absent from active_projects (stale roadmap member(s)) -- roadmap authoring should drop them."
    unset IFS
  fi
  return 0
}

# ── suggest_from_roadmap_batches(): Decision 2's milestone-wide widening. The primary candidate
#    source is the UNION of the chosen milestone's own ready members ACROSS ALL of its own
#    batches (authored order, deduplicated, capped at MAX_TASKS) -- authored batches are now the
#    ORDERING INPUT and the render label only, never the probe unit; there is no batch-at-a-time
#    walk and no per-batch target-band short-circuit (Decision 1 "old" is retired -- the target
#    band is informational, in the footer, never a selection gate). The chosen milestone is the
#    --goal-matched one (GOAL_KIND=milestone) when given, else milestone_maturity_candidate().
#    The union is handed, unmodified, to suggest_from_candidates() -- the SAME probe/edge-
#    proposing chain every other candidate source uses, per binding constraint (a); a
#    file_scope collision inside the union is sequenced by that chain's own edge-proposing pass,
#    never excluded and never a reason to fall through to the mechanical fallback (Part 3).
#    Sets FOOTER_* globals for render_diagnostics_footer() and renders render_aim_header() on
#    the milestone path only -- the caller renders the fallback-path aim header itself, once,
#    after this function returns 1, so the one-sentence reason is composed in exactly one place.
#
#    Return codes:
#      0 - the milestone's ready union rendered (wholesale admit, or an ordered sequence/
#          additive joint batch via the shared probe/edge-proposing chain). The caller must NOT
#          also render the mechanical fallback.
#      1 - nothing rendered: no milestone layer at all, every milestone closed, the chosen
#          milestone has no (goal-filtered) batches, its ready union is empty, or its whole
#          union probed to a stable defer. NO_MILESTONE_REASON is set to a one-sentence
#          explanation for the caller's own render_aim_header("fallback", ...) call. ───────────
NO_MILESTONE_REASON=""
suggest_from_roadmap_batches() {
  local batches_total=0 batches_skipped_empty=0
  local task_ids_csv description milestone_id ordinal flags_field tid
  local -a task_ids=() union_filtered=() union_omitted=() batch_descriptions=() batch_ordinals=()
  local -a union_all=()
  declare -A union_seen=() union_all_seen=()
  local target_mid="" target_title="" target_aim="" first_batch_flags=""

  if [ "$GOAL_KIND" = "milestone" ]; then
    target_mid="$GOAL_VALUE"
  else
    target_mid="$(milestone_maturity_candidate "$STATE_FILE")"
  fi

  if [ -z "$target_mid" ]; then
    NO_MILESTONE_REASON="no open (non-closed) milestone is declared in specs/state.json's roadmap_milestones (absent, every milestone closed, or a flat roadmap_batches store with no milestone layer at all)."
    return 1
  fi

  IFS=$'\t' read -r target_title target_aim <<< "$(milestone_meta "$target_mid")"
  local target_mid_lc
  target_mid_lc="$(printf '%s' "$target_mid" | tr '[:upper:]' '[:lower:]')"

  while IFS=$'\t' read -r task_ids_csv milestone_id ordinal flags_field description; do
    [ -z "$task_ids_csv" ] && continue
    [ "$(printf '%s' "${milestone_id:-}" | tr '[:upper:]' '[:lower:]')" != "$target_mid_lc" ] && continue
    batches_total=$((batches_total + 1))
    batch_ordinals+=("$ordinal")
    batch_descriptions+=("$description")
    if [ "$flags_field" != "-" ] && [ -z "$first_batch_flags" ]; then
      first_batch_flags="$flags_field"
    fi

    task_ids=()
    IFS=',' read -ra task_ids <<< "$task_ids_csv"
    local batch_had_ready=false
    for tid in "${task_ids[@]}"; do
      [ -z "$tid" ] && continue
      if [ -z "${union_all_seen[$tid]:-}" ]; then
        union_all+=("$tid")
        union_all_seen["$tid"]=1
      fi
      [ -n "${union_seen[$tid]:-}" ] && continue
      if task_is_ready "$tid" && _goal_in_scope "$tid"; then
        union_filtered+=("$tid")
        union_seen["$tid"]=1
        batch_had_ready=true
      else
        union_omitted+=("$tid")
      fi
    done
    [ "$batch_had_ready" = false ] && batches_skipped_empty=$((batches_skipped_empty + 1))
  done < <(read_roadmap_batches)

  FOOTER_MILESTONE_ID="$target_mid"
  FOOTER_BATCHES_TOTAL="$batches_total"
  FOOTER_BATCHES_SKIPPED="$batches_skipped_empty"

  if [ "$batches_total" -eq 0 ]; then
    NO_MILESTONE_REASON="milestone ${target_mid} has no authored batch at all."
    return 1
  fi

  # Decision 1/2 (Phase 2 of the task that added this): compute the maximal dependency-closed
  # subset of the milestone's WHOLE goal-scoped authored union (union_all -- every member of
  # every one of this milestone's own batches, readiness-blind), capped at MAX_TASKS and already
  # predecessor-first, via Phase 1's shared derivation. This is a SEED over the authored union,
  # not the ready-filtered one: a predecessor the closure needs to pull in may not even be an
  # authored member of this milestone's own batches, which is exactly why the upward pull reads
  # DISPATCHABLE_SET/DEP_EDGES rather than being confined to union_all's own members.
  local ready_union_count="${#union_filtered[@]}"
  local -a closure_candidates=()
  if [ "${#union_all[@]}" -gt 0 ]; then
    local __cl_t
    while IFS= read -r __cl_t; do
      [ -n "$__cl_t" ] && closure_candidates+=("$__cl_t")
    done < <(dependency_closure_capped "$MAX_TASKS" "${union_all[@]}")
  fi

  # Decision 2: the closure is the primary rendering ONLY when it is strictly larger than the
  # ready-only union -- the overwhelmingly common case (no dependency edges at all, or a closure
  # that coincides with the ready set) renders byte-identical to before this change.
  local closure_is_primary=false
  if [ "${#closure_candidates[@]}" -gt "$ready_union_count" ]; then
    closure_is_primary=true
  fi

  local -a ready_now_list=("${union_filtered[@]}")

  RENDERED_SET_LOOKUP=()
  if [ "$closure_is_primary" = true ]; then
    local __rs_t
    for __rs_t in "${closure_candidates[@]}"; do
      RENDERED_SET_LOOKUP["$__rs_t"]=1
    done
    # A member now PULLED INTO the rendered closure must no longer be reported as omitted
    # (honesty requirement) -- filter union_omitted down to members still genuinely excluded.
    local -a __filtered_omitted=()
    local __om_t
    for __om_t in "${union_omitted[@]}"; do
      [ -n "${RENDERED_SET_LOOKUP[$__om_t]:-}" ] && continue
      __filtered_omitted+=("$__om_t")
    done
    union_omitted=("${__filtered_omitted[@]:-}")
    [ "${#union_omitted[@]}" -eq 1 ] && [ -z "${union_omitted[0]}" ] && union_omitted=()
  fi

  if [ "${#union_omitted[@]}" -gt 0 ]; then
    _render_omission_reasons "milestone ${target_mid}" "${union_omitted[@]}"
  fi

  if [ "$closure_is_primary" = true ]; then
    union_filtered=("${closure_candidates[@]}")
  else
    if [ "${#union_filtered[@]}" -eq 0 ]; then
      NO_MILESTONE_REASON="milestone ${target_mid} has zero ready member across its ${batches_total} authored batch(es) this round."
      return 1
    fi

    if [ "${#union_filtered[@]}" -gt "$MAX_TASKS" ]; then
      union_filtered=("${union_filtered[@]:0:$MAX_TASKS}")
    fi
  fi

  if [ "${#union_filtered[@]}" -eq 0 ]; then
    NO_MILESTONE_REASON="milestone ${target_mid} has zero ready member across its ${batches_total} authored batch(es) this round, and its dependency-closed closure is also empty."
    return 1
  fi

  FOOTER_WIDTH="${#union_filtered[@]}"
  FOOTER_CLOSURE_WIDTH="${#closure_candidates[@]}"
  FOOTER_READY_WIDTH="$ready_union_count"

  local batch_label i
  local -a label_parts=()
  for i in "${!batch_ordinals[@]}"; do
    label_parts+=("batch ${batch_ordinals[$i]}: ${batch_descriptions[$i]}")
  done
  batch_label="Next batch for ${target_mid} ($(_join_sep '; ' "${label_parts[@]}"))"

  render_aim_header milestone "$target_mid" "$target_title" "$target_aim" "$batch_label"

  AUTHORED_BATCH_FLAGS="$first_batch_flags"
  if suggest_from_candidates "${union_filtered[@]}"; then
    # The ready-now pool survives as its own distinct, labelled rendering (the task's own
    # requirement) -- printed ONLY when the closure is the primary render, i.e. only when it
    # differs from the ready-now pool at all; otherwise the two are the same list and a second
    # line would be pure noise.
    if [ "$closure_is_primary" = true ]; then
      echo ""
      if [ "${#ready_now_list[@]}" -gt 0 ]; then
        local __ready_csv
        __ready_csv="$(printf '%s\n' "${ready_now_list[@]}" | sort -n -u | paste -sd, -)"
        echo "  (ready-now pool, zero unmet dependencies today: ${__ready_csv})"
      else
        echo "  (ready-now pool, zero unmet dependencies today: none)"
      fi
    fi
    return 0
  fi

  FOOTER_BATCHES_DEFERRED=1
  NO_MILESTONE_REASON="milestone ${target_mid}'s ready union (${#union_filtered[@]} task(s)) was probed but every candidate deferred this round."
  echo "  (probed but not rendered: milestone ${target_mid}'s whole ready union deferred against"
  echo "   the real admission check this round -- falling back to the mechanical option below.)"
  return 1
}

# ── derive_phase_map(): shell out to orchestrate-triage-classify.sh mt (never re-derive the
#    status->group mapping inline), mirroring orchestrate-cycle-plan.sh's own composition.
#    Emits "task:group[,task:group...]" on stdout, filtered to research|plan|implement (the
#    same filter orchestrate-cycle-plan.sh applies before building --phase-map). ────────────────
derive_phase_map() {
  local -a __tasks=("$@")
  [ "${#__tasks[@]}" -eq 0 ] && return 0
  local __ndjson __rc=0
  if ! run_capture_stdout __ndjson bash "$TRIAGE_SCRIPT" mt "${__tasks[@]}"; then
    __rc=$?
    echo "WARNING: orchestrate-suggest-next-batch.sh: orchestrate-triage-classify.sh degraded (exit $__rc); proceeding with no --phase-map for this probe." >&2
    return 0
  fi
  local __line __t __g __pairs=()
  while IFS= read -r __line; do
    [ -z "$__line" ] && continue
    __t=$(echo "$__line" | jq -r '.task_number')
    __g=$(echo "$__line" | jq -r '.group')
    case "$__g" in
      research|plan|implement) __pairs+=("${__t}:${__g}") ;;
    esac
  done <<< "$__ndjson"
  [ "${#__pairs[@]}" -eq 0 ] && return 0
  local IFS=','
  echo "${__pairs[*]}"
}

# ── select_candidates_for_criterion(): the ONE parameterized implementation of each of the
#    three selection-doctrine passes from
#    context/patterns/batch-orchestration-guardrails.md's "Batching Is the Default" — shared
#    file territory, topic cohesion, graph width — applied to an already-READY pool (see
#    build_ready_pool() above). select_candidates() below composes all three (chaining each
#    pass's own assigned members forward as the next pass's $exclude_csv, exactly reproducing
#    its pre-refactor behavior) to build ONE combined candidate list; Phase 2's multi-option
#    Mode A render (mode_next_batch()) calls this directly, once per criterion, with
#    exclude_csv="" each time -- so each criterion stands on its own as a complete, independent
#    selection over the WHOLE ready pool, never a remainder-after-other-passes slice. No pass's
#    algorithm is implemented twice.
#
#    $1 criterion: territory|topic|width. $2 exclude_csv: comma-separated task numbers to omit
#    from this pass's own output (used only by select_candidates()'s internal chaining; the
#    standalone per-option caller always passes ""). Remaining args: the ready pool.
#
#    territory: territory-mandatory groups (exact file_scope string-set intersection, grouped
#    by transitive closure -- a SELECTION pre-filter only, never the directory-prefix overlap
#    predicate that actually establishes admissibility; that always comes from
#    probe_candidate_set() / orchestrate-batch-admit.sh), size > 1, roots visited ascending
#    (group visit order is untouched by priority -- see _priority_order_stdin() below), members
#    ordered by (task_priority_rank, task_number) WITHIN each group.
#    topic: topic-cohesion groups (by the `topic` field), size > 1, same ordering convention.
#    width: the ready pool ordered by (task_priority_rank, task_number), no grouping at all --
#    "graph width" taken at face value, since (per the ORIGINAL Pass 3 comment this preserves)
#    two ready tasks can never be connected by a dependencies[] edge to each other within a
#    ready-only pool (a predecessor would have to be "completed" -- terminal, hence excluded
#    from readiness), so the width-vs-chain nuance of the doctrine's third criterion never
#    actually applies here.
#
#    Priority ordering (Decision 3) is WITHIN-GROUP member emission order ONLY: which groups
#    exist, each group's own members, which doctrine runs, doctrine order, and (for territory
#    and topic) group VISIT order are every one of them untouched by a declared `priority`. This
#    is what provably preserves the territory-mandatory guarantee below (a `--max-tasks` trim
#    can still never split a mandatory group off the end, since the group is emitted as one
#    contiguous run regardless of which member leads it).
#
#    Every branch truncates its OWN output to MAX_TASKS before returning. This is exactly what
#    a standalone per-option caller wants; it is also safe for select_candidates()'s composed
#    use, because the composed list only ever draws its own first MAX_TASKS entries overall, a
#    span that can never run past the first MAX_TASKS entries of any one pass's own (already
#    MAX_TASKS-truncated) output. ─────────────────────────────────────────────────────────────
# ── _priority_order_stdin(): the sole within-group member-ordering primitive the three
#    doctrines below share. Reads a newline-delimited list of task numbers from stdin and
#    stable-sorts them by (task_priority_rank(), task_number) ascending -- a declared `critical`
#    sorts before `high`, `high` before `medium`, `medium` before unset/unrecognized, and
#    unset/unrecognized before a declared `low` (task-readiness-lib.sh's own rank order); ties
#    within one rank keep ascending numeric order, the exact pre-existing tie-break. Requires
#    build_ready_set() to have already populated READY_PRIORITY_RANK in the CALLING shell (not
#    a subshell -- the same footgun mode_next_batch()'s own build_ready_set() comment documents
#    for READY_SET; mode_alternatives() calls build_ready_set() directly for this reason too). ──
_priority_order_stdin() {
  local __pos_t
  while IFS= read -r __pos_t; do
    [ -z "$__pos_t" ] && continue
    printf '%s %s\n' "$(task_priority_rank "$__pos_t")" "$__pos_t"
  done | sort -n -k1,1 -k2,2 | awk '{print $2}'
}

select_candidates_for_criterion() {
  local criterion="$1"; shift
  local exclude_csv="$1"; shift
  local -a ready=("$@")
  [ "${#ready[@]}" -eq 0 ] && return 0

  declare -A excluded=()
  if [ -n "$exclude_csv" ]; then
    local -a __excl_arr=()
    IFS=',' read -ra __excl_arr <<< "$exclude_csv"
    local __e
    for __e in "${__excl_arr[@]}"; do
      [ -n "$__e" ] && excluded[$__e]=1
    done
  fi

  if [ "$criterion" = "width" ]; then
    local t count=0
    local -a width_unfiltered=()
    for t in "${ready[@]}"; do
      [ -n "${excluded[$t]:-}" ] && continue
      width_unfiltered+=("$t")
    done
    [ "${#width_unfiltered[@]}" -eq 0 ] && return 0
    local -a width_ordered=()
    while IFS= read -r t; do
      [ -n "$t" ] && width_ordered+=("$t")
    done < <(printf '%s\n' "${width_unfiltered[@]}" | _priority_order_stdin)
    for t in "${width_ordered[@]}"; do
      [ "$count" -ge "$MAX_TASKS" ] && break
      echo "$t"
      count=$((count + 1))
    done
    return 0
  fi

  if [ "$criterion" != "territory" ] && [ "$criterion" != "topic" ]; then
    echo "ERROR: orchestrate-suggest-next-batch.sh: select_candidates_for_criterion: unknown criterion '$criterion' (expected territory|topic|width)." >&2
    return 1
  fi

  local ready_csv
  ready_csv=$(printf '%s\n' "${ready[@]}" | jq -R -s -c 'split("\n") | map(select(length>0) | tonumber)')

  # NOTE: the record separator here is 0x1F (ASCII unit separator), NOT @tsv's tab -- `read`
  # treats tab (like space and newline) as an IFS-WHITESPACE character, which COLLAPSES
  # consecutive delimiters and silently swallows an empty middle field (bash's documented
  # behavior for an IFS whitespace character, confirmed: `IFS=$'\t' read -r a b c <<< $'x\t\tz'`
  # yields a="x" b="z" c="" -- b absorbs z, the empty middle field vanishes). A task with an
  # empty topic (common: `topic` is frequently null) would otherwise misalign topic_of/fs_of
  # whenever it sits between two populated fields. 0x1F is never whitespace to `read`, so an
  # empty field is preserved exactly like any non-whitespace IFS character (e.g. comma) would.
  declare -A fs_of=() topic_of=()
  local t topic fs
  while IFS=$'\x1f' read -r t topic fs; do
    [ -z "$t" ] && continue
    topic_of[$t]="$topic"
    fs_of[$t]="$fs"
  done < <(jq -r --argjson ready "$ready_csv" '
    .active_projects[]
    | select(([.project_number] - $ready | length) == 0)
    | [.project_number, (.topic // ""), ((.file_scope // []) | join(","))]
    | map(tostring)
    | join("\u001f")
  ' "$STATE_FILE")

  if [ "$criterion" = "territory" ]; then
    declare -A parent=()
    local i
    for i in "${ready[@]}"; do parent[$i]="$i"; done
    uf_find() {
      local x="$1"
      while [ "${parent[$x]}" != "$x" ]; do
        x="${parent[$x]}"
      done
      echo "$x"
    }
    uf_union() {
      local a b
      a="$(uf_find "$1")"
      b="$(uf_find "$2")"
      [ "$a" = "$b" ] && return 0
      parent[$a]="$b"
    }

    local j found a_entry
    for i in "${ready[@]}"; do
      [ -z "${fs_of[$i]:-}" ] && continue
      for j in "${ready[@]}"; do
        [ "$i" = "$j" ] && continue
        [ -z "${fs_of[$j]:-}" ] && continue
        found=false
        local -a arr_i=()
        IFS=',' read -ra arr_i <<< "${fs_of[$i]}"
        for a_entry in "${arr_i[@]}"; do
          [ -z "$a_entry" ] && continue
          case ",${fs_of[$j]}," in
            *",${a_entry},"*) found=true; break ;;
          esac
        done
        [ "$found" = true ] && uf_union "$i" "$j"
      done
    done

    declare -A group_members=()
    local r
    for t in "${ready[@]}"; do
      r="$(uf_find "$t")"
      group_members[$r]="${group_members[$r]:-}${group_members[$r]:+ }$t"
    done

    local -a ordered=()
    for r in $(printf '%s\n' "${!group_members[@]}" | sort -n); do
      local -a members=()
      read -ra members <<< "${group_members[$r]}"
      [ "${#members[@]}" -le 1 ] && continue
      local -a sorted_members=()
      while IFS= read -r m; do sorted_members+=("$m"); done < <(printf '%s\n' "${members[@]}" | _priority_order_stdin)
      for t in "${sorted_members[@]}"; do
        [ -n "${excluded[$t]:-}" ] && continue
        ordered+=("$t")
      done
    done

    local count=0
    for t in "${ordered[@]}"; do
      [ "$count" -ge "$MAX_TASKS" ] && break
      echo "$t"
      count=$((count + 1))
    done
    return 0
  fi

  # criterion == topic
  declare -A topic_members=()
  for t in "${ready[@]}"; do
    [ -n "${excluded[$t]:-}" ] && continue
    topic="${topic_of[$t]:-}"
    [ -z "$topic" ] && continue
    topic_members[$topic]="${topic_members[$topic]:-}${topic_members[$topic]:+ }$t"
  done
  local -a ordered=()
  for topic in "${!topic_members[@]}"; do
    local -a tmembers=()
    read -ra tmembers <<< "${topic_members[$topic]}"
    [ "${#tmembers[@]}" -le 1 ] && continue
    local -a sorted_tmembers=()
    while IFS= read -r m; do sorted_tmembers+=("$m"); done < <(printf '%s\n' "${tmembers[@]}" | _priority_order_stdin)
    for t in "${sorted_tmembers[@]}"; do
      ordered+=("$t")
    done
  done

  local count=0
  for t in "${ordered[@]}"; do
    [ "$count" -ge "$MAX_TASKS" ] && break
    echo "$t"
    count=$((count + 1))
  done
}

# ── select_candidates(): composes select_candidates_for_criterion()'s three passes -- shared
#    file territory > topic cohesion > graph width -- into ONE combined, ordered candidate
#    list, territory-mandatory members ordered first so a trim never splits a mandatory group
#    off the end. Byte-for-byte the same selection this function produced before the Phase 2
#    refactor: each pass's own newly-assigned members are chained forward as the next pass's
#    exclude_csv, exactly reproducing the original "remaining, unassigned ready tasks only"
#    behavior pass 2 and pass 3 depended on. Used by suggest_from_pool() (both Mode A's
#    single-selection callers and Mode B, which keeps this single-pool behavior
#    unchanged -- see the plan's Non-Goals). ─────────────────────────────────────────────────────
select_candidates() {
  local -a ready=("$@")
  [ "${#ready[@]}" -eq 0 ] && return 0

  local -a ordered=()
  declare -A seen=()
  local t exclude_csv

  while IFS= read -r t; do
    [ -z "$t" ] && continue
    if [ -z "${seen[$t]:-}" ]; then
      ordered+=("$t")
      seen[$t]=1
    fi
  done < <(select_candidates_for_criterion territory "" "${ready[@]}")

  exclude_csv="$(printf '%s\n' "${!seen[@]}" | paste -sd, -)"
  while IFS= read -r t; do
    [ -z "$t" ] && continue
    if [ -z "${seen[$t]:-}" ]; then
      ordered+=("$t")
      seen[$t]=1
    fi
  done < <(select_candidates_for_criterion topic "$exclude_csv" "${ready[@]}")

  for t in "${ready[@]}"; do
    if [ -z "${seen[$t]:-}" ]; then
      ordered+=("$t")
      seen[$t]=1
    fi
  done

  local count=0
  for t in "${ordered[@]}"; do
    [ "$count" -ge "$MAX_TASKS" ] && break
    echo "$t"
    count=$((count + 1))
  done
}

# ── render_external_prerequisites(): one indented line per entry in task $1's own
#    external_prerequisites (context/schemas/state-schema.json) -- the shared, never-gating label
#    (Decision 6) followed by repo, anchor, and note, whitespace collapsed. Reads ONLY this
#    repository's own $STATE_FILE: no consumer here ever opens, reads, or claims the state of the
#    named external repository -- the `repo` value is rendered as an opaque label, never resolved
#    as a path. Always returns 0 under `set -euo pipefail` (every internal failure is swallowed by
#    `|| true` / `2>/dev/null`, never propagated as a non-zero exit from this function), and
#    prints nothing when the field is absent on this task. A malformed value (caught by
#    validate-state.sh's own WARN-only Check 17) prints one line pointing there instead of
#    crashing or silently rendering garbage. ─────────────────────────────────────────────────────
EXTERNAL_PREREQ_LABEL="external prerequisite (declared, not gated; status not checked)"
render_external_prerequisites() {
  local tn="$1"
  local raw
  raw=$(jq -c --argjson n "$tn" \
    '.active_projects[] | select(.project_number == $n) | (.external_prerequisites // empty)' \
    "$STATE_FILE" 2>/dev/null) || true
  [ -z "${raw:-}" ] && return 0
  if ! echo "$raw" | jq -e '
      type == "array" and length > 0 and
      all(.[]; type == "object"
        and (.repo | type == "string" and length > 0)
        and (.anchor | type == "string" and length > 0)
        and (.note | type == "string" and length > 0))
    ' >/dev/null 2>&1; then
    echo "    ${EXTERNAL_PREREQ_LABEL}: task ${tn} carries a malformed external_prerequisites value -- see validate-state.sh Check 17"
    return 0
  fi
  echo "$raw" | jq -r --arg label "$EXTERNAL_PREREQ_LABEL" '
      .[] | "    " + $label + ": " + (.repo | gsub("\\s+"; " ")) + " / " + (.anchor | gsub("\\s+"; " ")) + " -- " + (.note | gsub("\\s+"; " "))
    ' 2>/dev/null || true
  return 0
}

# ── render_verdict_evidence(): one line per verdict, "admit" or "defer" with its reason —
#    shared rendering helper used by both Mode A's admitted-set evidence and Mode B's
#    alternative-evidence. Per-task admit/defer lines print ONLY under --diagnostics (Part 2:
#    the admitted set is already named, completely, by the rendered "/orchestrate ..." line
#    itself, so the per-task bullet is mechanical diagnostics by default, not new information).
#    render_external_prerequisites() is called after EACH task UNCONDITIONALLY, admit or defer
#    alike and diagnostics or not -- an external prerequisite is substantive, advisory content,
#    never mechanical diagnostics, so it is never gated behind --diagnostics. ──────────────────
render_verdict_evidence() {
  local verdicts_ndjson="$1"
  local line tn decision reason
  while IFS= read -r line; do
    [ -z "$line" ] && continue
    tn=$(echo "$line" | jq -r '.task_number')
    decision=$(echo "$line" | jq -r '.decision')
    if [ "$DIAGNOSTICS_MODE" = true ]; then
      if [ "$decision" = "admit" ]; then
        echo "  - task ${tn}: admit"
      else
        reason=$(echo "$line" | jq -r '.reason // .defer_reason // "deferred"')
        echo "  - task ${tn}: defer (${reason})"
      fi
    fi
    render_external_prerequisites "$tn"
  done <<< "$verdicts_ndjson"
}

TASK_LOCK_SCRIPT="${SCRIPT_DIR}/task-lock.sh"

# ── resolve_noop_token(): Decision 3's status-no-op restriction, read directly off
#    update-task-status.sh's own closed map_status() vocabulary (never re-derived
#    independently) -- which (operation, target_status) pair, if any, resolves to the task's
#    CURRENT state.json status as a no-op replay. Prints "operation target_status" and returns
#    0 when resolvable; returns 1 (nothing printed) when the current status has no resolving
#    token at all. "not_started" is NO LONGER that case: update-task-status.sh now carries a
#    dedicated no-op-only `preflight:edge_only` pair for exactly this status (added to close the
#    admission gap this function's header used to describe as genuine -- see that script's own
#    `--depends-on-add` header-comment section for the full rationale). The fallback branch
#    below still exists and still fires for the TERMINAL statuses (which never reach here because
#    they are excluded from readiness) and for any future status this vocabulary has not yet
#    mapped -- it is a general safety net, not a "not_started" placeholder any more. ─────────────
resolve_noop_token() {
  local status_lc
  status_lc="$(echo "${1:-}" | tr '[:upper:]' '[:lower:]')"
  case "$status_lc" in
    researching)  echo "preflight research" ;;
    researched)   echo "postflight research" ;;
    planning)     echo "preflight plan" ;;
    planned)      echo "postflight plan" ;;
    implementing) echo "preflight implement" ;;
    partial)      echo "postflight partial" ;;
    blocked)      echo "postflight blocked" ;;
    pr_ready)     echo "preflight pr_ready" ;;
    hold)         echo "preflight hold" ;;
    # edge_only is the no-op-only, edge-only vehicle update-task-status.sh added specifically
    # because no real transition ever resolves to "not_started" -- it is never a settable
    # lifecycle target, only the --depends-on-add carrier for a pre-lifecycle task.
    not_started)  echo "preflight edge_only" ;;
    *) return 1 ;;
  esac
}

# ── propose_edge_for_pair(): the edge-proposing step (Decisions 1-3). Given an in_batch
#    file_scope_collision pair, already ordered (lower, higher) per Decision 1, renders the
#    ordered-sequence suggestion and the exact --depends-on-add command. Under --write-edges,
#    performs the write and RE-PROBES the pair through the one shared probe_candidate_set()
#    function, showing both flip to admit -- never re-checking for cycles itself
#    (update-task-status.sh already refuses a cycle-introducing edge). A refused write, or a
#    higher task whose current status has no resolving no-op token (see resolve_noop_token()
#    above), falls back to propose-only for this pair LOUDLY -- never silently dropping it from
#    the suggestion. "not_started" is no longer the case that forces this fallback: it now has
#    its own resolving token (`preflight edge_only`) via resolve_noop_token() above, so only a
#    genuinely unmapped status (or a write refused for some other reason, e.g. a cycle) falls
#    back here. Returns 0 only when the write happened AND the re-probe confirmed both admit; 1
#    otherwise (propose-only). ─────────────────────────────────────────────────────────────────
propose_edge_for_pair() {
  local lower="$1" higher="$2"
  local higher_status token op target display_cmd

  higher_status=$(jq -r --argjson n "$higher" '.active_projects[] | select(.project_number==$n) | .status' "$STATE_FILE")

  echo "/orchestrate ${lower}, then ${higher}  (ordered sequence -- file_scope collision)"
  echo "  task ${higher} would gain a dependency on task ${lower}; orchestrate-batch-admit.sh's"
  echo "  dependency-edge exemption is what makes this sequence admissible once that edge"
  echo "  exists (see this script's own header, disposition (a))."

  if ! token=$(resolve_noop_token "$higher_status"); then
    echo "  NOTE: task ${higher}'s current status '${higher_status}' has no resolving" >&2
    echo "  operation:target_status no-op token in update-task-status.sh, so the" >&2
    echo "  --depends-on-add call cannot be issued until it leaves that status. Add the" >&2
    echo "  edge by hand, or re-run this suggester after a status transition." >&2
    # Decision 4: this propose-only path never reaches render_verdict_evidence() below, so it
    # needs its own render call for both members -- never twice, since this is a `return 1` exit.
    render_external_prerequisites "$lower"
    render_external_prerequisites "$higher"
    return 1
  fi
  read -r op target <<< "$token"
  display_cmd="bash .claude/scripts/update-task-status.sh ${op} ${higher} ${target} ${session_id_arg} --depends-on-add=[${lower}]"
  echo "  proposed edge: ${display_cmd}"

  if [ "$write_edges_flag" = true ]; then
    if bash "${SCRIPT_DIR}/update-task-status.sh" "$op" "$higher" "$target" "$session_id_arg" "--depends-on-add=[${lower}]" >/dev/null 2>&1; then
      echo "  edge written; re-probing [${lower}, ${higher}]..."
      local reprobe_verdicts reprobe_phase_map reprobe_rc
      reprobe_phase_map="$(derive_phase_map "$lower" "$higher")"
      probe_candidate_set reprobe_verdicts "$reprobe_phase_map" "$lower" "$higher"
      reprobe_rc=$?
      if [ "$reprobe_rc" -eq 0 ]; then
        # render_verdict_evidence() already calls render_external_prerequisites() for both
        # members below -- never add a second call on this path (Decision 4's "never rendered
        # twice" requirement).
        render_verdict_evidence "$reprobe_verdicts"
        return 0
      else
        echo "  WARNING: re-probe after writing the edge failed (exit $reprobe_rc); verify manually." >&2
        # Decision 4: propose-only path (re-probe failed) -- own render call, never reaches
        # render_verdict_evidence() above.
        render_external_prerequisites "$lower"
        render_external_prerequisites "$higher"
        return 1
      fi
    else
      echo "  WARNING: edge write refused by update-task-status.sh; falling back to propose-only" >&2
      echo "  for this pair." >&2
      # Decision 4: propose-only path (write refused) -- own render call.
      render_external_prerequisites "$lower"
      render_external_prerequisites "$higher"
      return 1
    fi
  fi
  # Decision 4: the DEFAULT propose-only path (write_edges_flag=false) -- own render call.
  render_external_prerequisites "$lower"
  render_external_prerequisites "$higher"
  return 1
}

# ── run_candidate_round(): one probe + edge-proposing-pass + admit/defer bucketing round --
#    the single shared body suggest_from_candidates()'s main shrink-and-retry loop AND its
#    Defect-1 conflict-free-subset second pass (below) both call, so the edge-proposing logic
#    (and D5's reported-pairs dedup) exists in exactly one place rather than twice. Reads/writes
#    the script-global associative set REPORTED_PAIRS (declared once near
#    MAX_PROBE_INVOCATIONS above -- D5 needs this shared across every suggest_from_candidates()
#    call within one script invocation, including mode_next_batch()'s Phase 2 multi-option
#    loop, so a pair is never reported twice even when it surfaces inside two different
#    options' candidate sets), plus the CALLER's own `local` variables `ever_admitted`
#    (associative, task_number keys), `pairs_this_call` (associative, "${lower}:${higher}"
#    keys -- a PER-CALL subset of REPORTED_PAIRS, so one option's conflict-free-subset second
#    pass never pulls in a lower member reported by some OTHER option earlier in the same
#    script invocation) and `any_sequence_rendered`, by bash's ordinary dynamic variable
#    visibility across a call stack -- this function is only ever called from inside
#    suggest_from_candidates(), where all three of the latter are declared `local` before any
#    call site, and this function never redeclares any of them locally itself.
#
#    On a stable all-admit round (nothing deferred, no pair handled this round), leaves the
#    round's raw verdicts in the script-global ROUND_LAST_VERDICTS for the caller to render via
#    render_verdict_evidence() and returns 2 -- the caller renders the joint `/orchestrate` line
#    itself, since the exact wording differs between the main loop's primary suggestion and the
#    second pass's additive one. On a probe-invocation-cap hit, prints the existing explicit
#    cap-reached line itself (so both call sites render it identically) and returns 9 with the
#    outvar empty. On a hard admit-script failure, prints the existing ERROR line and exits 3
#    directly (as the pre-refactor inline body did). Otherwise (some non-pair defer happened,
#    or a pair was handled but candidates remain) writes this round's admitted-but-not-yet-
#    stable set to the caller-named outvar $1 (newline-separated, possibly empty) and returns
#    0 -- the caller shrinks to this set and probes again, exactly as the pre-refactor inline
#    loop body did. ───────────────────────────────────────────────────────────────────────────
run_candidate_round() {
  local __next_outvar="$1"; shift
  local -a __round_candidates=("$@")
  local verdicts phase_map probe_rc
  phase_map="$(derive_phase_map "${__round_candidates[@]}")"
  probe_candidate_set verdicts "$phase_map" "${__round_candidates[@]}"
  probe_rc=$?
  if [ "$probe_rc" -eq 9 ]; then
    echo "Alternatives/batch search stopped: the probe-invocation cap (MAX_PROBE_INVOCATIONS=${MAX_PROBE_INVOCATIONS}) was reached before this candidate set stabilized. Re-run the suggester to continue from a fresh cap budget."
    PROBE_CAP_HIT=true
    printf -v "$__next_outvar" '%s' ""
    return 9
  elif [ "$probe_rc" -ne 0 ]; then
    echo "ERROR: orchestrate-suggest-next-batch.sh: orchestrate-batch-admit.sh failed while probing candidate set [${__round_candidates[*]}]." >&2
    exit 3
  fi

  # Edge-proposing pass: handle every in_batch file_scope_collision pair in this round's
  # verdicts BEFORE the plain admit/defer bucketing below. The reported_pairs check makes this
  # loop safe to run again from the second pass over a subset that may re-surface the same
  # pair's lower member (D5: a pair is never reported twice in one invocation).
  local -a handled_pair_members=()
  local line tn decision defer_reason collision_scope colliding already h lower higher
  while IFS= read -r line; do
    [ -z "$line" ] && continue
    decision=$(echo "$line" | jq -r '.decision')
    [ "$decision" != "defer" ] && continue
    tn=$(echo "$line" | jq -r '.task_number')
    defer_reason=$(echo "$line" | jq -r '.defer_reason // ""')
    [ "$defer_reason" != "file_scope_collision" ] && continue
    collision_scope=$(echo "$line" | jq -r '.collision_scope // ""')
    [ "$collision_scope" != "in_batch" ] && continue
    colliding=$(echo "$line" | jq -r '.colliding_task_number // ""')
    [ -z "$colliding" ] && continue
    already=false
    for h in "${handled_pair_members[@]:-}"; do
      [ "$h" = "$tn" ] && already=true
    done
    [ "$already" = true ] && continue
    if [ "$tn" -lt "$colliding" ]; then lower="$tn"; higher="$colliding"; else lower="$colliding"; higher="$tn"; fi
    if [ -n "${REPORTED_PAIRS["${lower}:${higher}"]:-}" ]; then
      continue
    fi
    propose_edge_for_pair "$lower" "$higher"
    any_sequence_rendered=true
    REPORTED_PAIRS["${lower}:${higher}"]=1
    # pairs_this_call (CALLER's own `local`, distinct from the script-global REPORTED_PAIRS
    # above): tracks only the pairs reported during THIS suggest_from_candidates() call, so its
    # own conflict-free-subset second pass below never pulls in a lower member from some OTHER
    # option's candidate set merely because that unrelated pair happened to be reported earlier
    # in this same script invocation.
    pairs_this_call["${lower}:${higher}"]=1
    handled_pair_members+=("$tn" "$colliding")
  done <<< "$verdicts"

  local -a next_remaining=() dropped_other=()
  local in_handled
  while IFS= read -r line; do
    [ -z "$line" ] && continue
    tn=$(echo "$line" | jq -r '.task_number')
    decision=$(echo "$line" | jq -r '.decision')
    in_handled=false
    for h in "${handled_pair_members[@]:-}"; do
      [ "$h" = "$tn" ] && in_handled=true
    done
    [ "$in_handled" = true ] && continue
    if [ "$decision" = "admit" ]; then
      next_remaining+=("$tn")
    else
      dropped_other+=("$tn")
    fi
  done <<< "$verdicts"

  # Closure-preserving shrink (Decision 1's own concrete mechanism): a member of
  # next_remaining whose own dependencies[] names a task THIS ROUND just dropped (deferred, for
  # any reason -- session_active on an in-flight predecessor is the motivating case, but this is
  # reason-agnostic) -- and that predecessor is neither terminal/absent nor already admitted in
  # an earlier round (ever_admitted, the CALLER's own associative array, read here by bash's
  # ordinary dynamic scoping, the same mechanism this function already relies on a few lines
  # below to WRITE into it) -- must leave the remaining set too, cascading to a fixed point
  # (dropping one member can orphan another that depended on IT). This is what keeps a
  # `session_active` defer on an in-flight predecessor from silently stranding its dependents in
  # the rendered set, exactly as a hold/blocked predecessor already cascades inside
  # task-readiness-lib.sh's own compute_dependency_closure() (Phase 1) -- the probe-time
  # analogue of that same rule, since a defer reason here is never visible to the closure walk
  # itself (which only reads status/dependencies[], never live lock state, per Decision 3).
  if [ "${#dropped_other[@]}" -gt 0 ] && [ "${#next_remaining[@]}" -gt 0 ]; then
    local -A _rcr_dropped_lookup=()
    local _rcr_t
    for _rcr_t in "${dropped_other[@]}"; do
      _rcr_dropped_lookup["$_rcr_t"]=1
    done
    local _rcr_changed=true
    while [ "$_rcr_changed" = true ]; do
      _rcr_changed=false
      local -a _rcr_kept=()
      local _rcr_cand _rcr_dep _rcr_dreason _rcr_cascade
      local -a _rcr_deps=()
      for _rcr_cand in "${next_remaining[@]}"; do
        _rcr_cascade=false
        _rcr_deps=()
        IFS=',' read -ra _rcr_deps <<< "${DEP_EDGES[$_rcr_cand]:-}"
        for _rcr_dep in "${_rcr_deps[@]}"; do
          [ -z "$_rcr_dep" ] && continue
          [ -n "${ever_admitted[$_rcr_dep]:-}" ] && continue
          _rcr_dreason="$(task_readiness_reason "$_rcr_dep")"
          [[ "$_rcr_dreason" == terminal:* || "$_rcr_dreason" == "absent" ]] && continue
          if [ -n "${_rcr_dropped_lookup[$_rcr_dep]:-}" ]; then
            _rcr_cascade=true
            break
          fi
        done
        if [ "$_rcr_cascade" = true ]; then
          _rcr_dropped_lookup["$_rcr_cand"]=1
          dropped_other+=("$_rcr_cand")
          _rcr_changed=true
        else
          _rcr_kept+=("$_rcr_cand")
        fi
      done
      next_remaining=("${_rcr_kept[@]:-}")
      [ "${#next_remaining[@]}" -eq 1 ] && [ -z "${next_remaining[0]}" ] && next_remaining=()
    done
  fi

  if [ "${#dropped_other[@]}" -eq 0 ] && [ "${#handled_pair_members[@]}" -eq 0 ]; then
    ROUND_LAST_VERDICTS="$verdicts"
    printf -v "$__next_outvar" '%s' ""
    return 2
  fi

  for tn in "${next_remaining[@]:-}"; do
    [ -n "$tn" ] && ever_admitted["$tn"]=1
  done
  printf -v "$__next_outvar" '%s' "$(printf '%s\n' "${next_remaining[@]:-}")"
  return 0
}

# ── suggest_from_candidates(): the ONE shared probe+render engine, over an ALREADY-SELECTED
#    candidate list (the caller has already applied whatever selection doctrine it wants --
#    select_candidates()'s composed three-pass doctrine for suggest_from_pool() below, or
#    select_candidates_for_criterion()'s single-criterion selection for mode_next_batch()'s
#    Phase 2 multi-option loop). Probes the result through run_candidate_round() -- handling
#    any in_batch file_scope_collision pair via propose_edge_for_pair() before falling back to
#    the plain shrink-and-retry for every other defer reason -- until either a stable all-admit
#    set is found, the pool is exhausted, or MAX_PROBE_INVOCATIONS is reached (reserved return
#    code 9, rendered explicitly, never a silent truncation).
#
#    Defect 1 fix: a colliding pair handled by the main loop is now ADDITIVE information
#    alongside a probe-verified joint batch, never a replacement for one. When the main loop's
#    shrink-and-retry exhausts the pool (every remaining candidate consumed into a reported
#    pair, nothing left to probe as a stable set) WITHOUT ever reaching a stable all-admit
#    round, a conflict-free-subset second pass probes the union of (a) every member admitted in
#    ANY main-loop round and (b) the LOWER member of each reported pair (per Decision 1's
#    rendering convention) through the same run_candidate_round() -- never a local overlap
#    comparison -- so the ordered-sequence suggestion(s) already rendered are joined by a real,
#    probe-verified joint batch whenever one is admissible. Returns 0 when at least one sequence
#    line and/or a joint batch line was rendered; 1 only when nothing at all could be suggested
#    from this candidate list. ─────────────────────────────────────────────────────────────────
suggest_from_candidates() {
  local -a candidates=("$@")
  [ "${#candidates[@]}" -eq 0 ] && return 1

  local any_sequence_rendered=false
  declare -A ever_admitted=()
  declare -A pairs_this_call=()
  local round_rc next_list
  local -a remaining=("${candidates[@]}") next_arr=()

  while [ "${#remaining[@]}" -gt 0 ]; do
    run_candidate_round next_list "${remaining[@]}"
    round_rc=$?
    if [ "$round_rc" -eq 2 ]; then
      local IFS=', '
      local __orch_cmd="/orchestrate ${remaining[*]}"
      unset IFS
      # Decision 6a: append the authored batch's own `flags` (empty appends nothing, matching
      # roadmap-integration.sh's own cleaning convention) -- AUTHORED_BATCH_FLAGS is "" for
      # every mechanically selected candidate set, so this is a no-op outside the roadmap walk.
      [ -n "$AUTHORED_BATCH_FLAGS" ] && __orch_cmd="${__orch_cmd} ${AUTHORED_BATCH_FLAGS}"
      echo "$__orch_cmd"
      render_verdict_evidence "$ROUND_LAST_VERDICTS"
      return 0
    elif [ "$round_rc" -eq 9 ]; then
      return 1
    fi
    next_arr=()
    while IFS= read -r t; do
      [ -n "$t" ] && next_arr+=("$t")
    done <<< "$next_list"
    remaining=("${next_arr[@]}")
  done

  # Defect-1 conflict-free-subset second pass (see function header above): only reached when
  # the main loop above exhausted the pool without rendering a stable joint batch.
  if [ "$any_sequence_rendered" = true ]; then
    local -a lowers=()
    local key
    if [ "${#pairs_this_call[@]}" -gt 0 ]; then
      for key in "${!pairs_this_call[@]}"; do
        lowers+=("${key%%:*}")
      done
    fi
    local -a admitted_members=()
    if [ "${#ever_admitted[@]}" -gt 0 ]; then
      for key in "${!ever_admitted[@]}"; do
        admitted_members+=("$key")
      done
    fi
    local -a subset=()
    if [ "${#admitted_members[@]}" -gt 0 ] || [ "${#lowers[@]}" -gt 0 ]; then
      # Predecessor-first order, not a plain numeric sort (Phase 2 of the task that added this):
      # task numbering does not reveal logical precedence (header comment (c) above), so a bare
      # `sort -n -u` can invert a closure's own predecessor-first relative order. Reuses
      # task-readiness-lib.sh's own ordering primitive over the SAME DEP_EDGES adjacency rather
      # than a second copy; its cycle-exclusion sentinel is defensively stripped here too, even
      # though a dependency cycle should never reach this far (write-time cycle refusal).
      local -a __dedup_members=()
      while IFS= read -r t; do
        [ -n "$t" ] && __dedup_members+=("$t")
      done < <(printf '%s\n' "${admitted_members[@]:-}" "${lowers[@]:-}" | sort -n -u)
      while IFS= read -r t; do
        case "$t" in
          __CYCLE_EXCLUDE__:*) : ;;
          *) [ -n "$t" ] && subset+=("$t") ;;
        esac
      done < <(_closure_order_predecessor_first "${__dedup_members[@]}")
    fi

    while [ "${#subset[@]}" -gt 0 ]; do
      run_candidate_round next_list "${subset[@]}"
      round_rc=$?
      if [ "$round_rc" -eq 2 ]; then
        local IFS=', '
        local __orch_cmd="/orchestrate ${subset[*]}"
        unset IFS
        [ -n "$AUTHORED_BATCH_FLAGS" ] && __orch_cmd="${__orch_cmd} ${AUTHORED_BATCH_FLAGS}"
        echo "$__orch_cmd"
        render_verdict_evidence "$ROUND_LAST_VERDICTS"
        echo "  (additive to the ordered sequence(s) above -- a colliding pair is never a"
        echo "   replacement for a joint batch.)"
        return 0
      elif [ "$round_rc" -eq 9 ]; then
        break
      fi
      next_arr=()
      while IFS= read -r t; do
        [ -n "$t" ] && next_arr+=("$t")
      done <<< "$next_list"
      subset=("${next_arr[@]}")
    done
  fi

  [ "$any_sequence_rendered" = true ] && return 0
  return 1
}

# ── suggest_from_pool(): thin wrapper preserving the pre-Phase-2 entry point -- applies
#    select_candidates()'s composed three-pass doctrine to the given pool, then hands the
#    result to suggest_from_candidates(). Used by mode_alternatives() (Mode B keeps its
#    existing single-pool behavior unchanged, per the plan's Non-Goals) and by this script's
#    own test suite's expectations for the single-selection entry point. ───────────────────────
suggest_from_pool() {
  local -a pool=("$@")
  [ "${#pool[@]}" -eq 0 ] && return 1

  local -a candidates=()
  local t
  while IFS= read -r t; do
    [ -n "$t" ] && candidates+=("$t")
  done < <(select_candidates "${pool[@]}")
  [ "${#candidates[@]}" -eq 0 ] && return 1

  suggest_from_candidates "${candidates[@]}"
}

# ── mode_next_batch(): Mode A. Pool = the full ready pool. Read-only: specs/state.json is
#    never written in this default (non-`--write-edges`) form. Opens with the chosen
#    milestone's aim (header section (f)); when nothing renders from that primary source, opens
#    with the one-sentence no-milestone reason instead, then tries exactly ONE mechanical
#    fallback option (Decision 5): the first selection-doctrine criterion (shared territory,
#    topic cohesion, graph width, tried in that order via select_candidates_for_criterion() --
#    criterion-only, no cross-criterion exclusion, see that function's header) to yield a
#    probe-verified set via suggest_from_candidates(), never all three. A criterion whose own
#    candidate pool is empty is skipped. PROBE_INVOCATION_COUNT/MAX_PROBE_INVOCATIONS stay the
#    one shared counter and cap; reaching it mid-render prints the existing explicit
#    cap-reached line (from inside run_candidate_round) plus one additional line, and stops.
#    Always closes with render_diagnostics_footer()'s single compact line. ────────────────────
# ── snb_present_verdict_or_exit(): the shared whole-invocation verdict (same predicate the live
#    cycle uses, via the presentation-only wrapper -- never a second copy), called up front by
#    BOTH mode_next_batch() and mode_alternatives() before either renders any batch. A refusing
#    verdict is stated with its reason and remedy, and this function `exit`s 0 WITHOUT returning
#    -- neither caller prints any "/orchestrate ..." command line or "verified admissible when
#    suggested" parenthetical after a refusal, since neither would actually be runnable. An
#    admitting verdict carrying a dirty-tree warning renders it here and returns, so the
#    caller's own ordinary suggested command still renders afterward (suppressing neither). A
#    clean admit prints nothing and returns. ─────────────────────────────────────────────────
snb_present_verdict_or_exit() {
  local snb_tasks_json snb_tmp snb_verdict_out
  snb_tasks_json="$(jq -c '[.active_projects[]?.project_number]' "$STATE_FILE" 2>/dev/null)" || snb_tasks_json="[]"
  # Deliberately NOT `snb_verdict_out="$(batch_admission_present_verdict ...)"`: a command
  # substitution forks a subshell, so the BATCH_ADMISSION_VERDICT the wrapper sets would never
  # propagate back here. Redirecting a direct call's stdout to a temp file keeps this a plain
  # simple command -- no subshell -- so the result variable persists for the check below.
  snb_tmp="$(mktemp)"
  batch_admission_present_verdict "$PROJECT_ROOT" "$(dirname "$STATE_FILE")" "$session_id_arg" "$snb_tasks_json" > "$snb_tmp"
  snb_verdict_out="$(cat "$snb_tmp")"
  rm -f "$snb_tmp"
  if [ "$BATCH_ADMISSION_VERDICT" = "refuse" ]; then
    echo "$snb_verdict_out"
    echo "No batch can be suggested: this invocation would be refused at admission (see above)."
    exit 0
  fi
  if [ -n "$snb_verdict_out" ]; then
    echo "$snb_verdict_out"
    echo ""
  fi
  return 0
}

mode_next_batch() {
  snb_present_verdict_or_exit

  # Goal resolution (header section (g)) happens ONCE, before any probe, and before the ready
  # pool itself is even built -- an unmatched --goal exits 0 directly from inside resolve_goal(),
  # with zero probes attempted.
  resolve_goal

  # build_ready_set() (not build_ready_pool() via a process substitution) is called directly
  # here, in THIS shell, not a subshell: READY_SET/READY_PRIORITY_RANK are script-global
  # associative arrays, and a process substitution (`< <(...)`) runs its command in a forked
  # subshell whose variable assignments never propagate back to the caller. Both
  # suggest_from_roadmap_batches() (task_is_ready()) and select_candidates_for_criterion()'s
  # within-group priority ordering (task_priority_rank(), via _priority_order_stdin()) read
  # these arrays in THIS shell's scope, so both must be populated here, directly, rather than
  # inside build_ready_pool()'s own internal call. mode_alternatives() below calls
  # build_ready_set() directly for the identical reason -- now true for BOTH modes, since
  # select_candidates_for_criterion() is shared and task_priority_rank() needs the same
  # non-subshell population Mode A already required for task_is_ready().
  build_ready_set
  local -a ready=()
  if [ "${#READY_SET[@]}" -gt 0 ]; then
    local t
    while IFS= read -r t; do
      [ -n "$t" ] && ready+=("$t")
    done < <(printf '%s\n' "${!READY_SET[@]}" | sort -n)
  fi

  # Goal scoping (header section (g)): intersect the ready pool with GOAL_TASK_SET BEFORE either
  # candidate source runs, so BOTH the milestone-wide union (which reads this same $ready array
  # via build_ready_set()/task_is_ready()) and the single mechanical fallback criterion (via
  # this same $ready array) see the scoped pool. A topic goal's GOAL_TASK_SET is every task
  # whose own `topic` matches; a milestone goal's GOAL_TASK_SET is the union of that milestone's
  # own authored batches' task_ids -- either way, this intersection is what keeps the mechanical
  # fallback scoped even when that milestone's whole ready union defers (never reverting to the
  # unscoped pool).
  if [ -n "$GOAL_KIND" ]; then
    local -a __goal_scoped_ready=()
    local __t
    for __t in "${ready[@]}"; do
      [ -n "${GOAL_TASK_SET[$__t]:-}" ] && __goal_scoped_ready+=("$__t")
    done
    ready=("${__goal_scoped_ready[@]:-}")
    [ "${#ready[@]}" -eq 1 ] && [ -z "${ready[0]}" ] && ready=()
  fi

  FOOTER_READY_TOTAL="${#ready[@]}"

  # Primary candidate source (header section (f), Decision 2): the chosen milestone's own
  # ready-member union, widened across all its batches. rc 0 means it rendered -- stop, the
  # mechanical fallback (Decision 5) is NOT also rendered. rc 1 means nothing rendered at all;
  # NO_MILESTONE_REASON names why, and execution falls through to the single mechanical option.
  #
  # Tried BEFORE the empty-ready-pool bail-out below (Phase 2 reordering, Decision 1/2): a
  # chain-shaped graph can have a GLOBALLY empty ready pool (every member is itself unready --
  # e.g. an implementing predecessor whose only dependent also isn't ready) and still render a
  # genuine dependency-closed sequence, because suggest_from_roadmap_batches() computes its
  # closure over the milestone's WHOLE authored union, readiness-blind, never over this
  # function's own `ready` array. Calling it unconditionally costs nothing extra when there is
  # truly no milestone at all (the overwhelmingly common no-milestone fixture shape): it returns
  # 1 immediately, and the bail-out below still fires with the identical message.
  local roadmap_rc=0
  suggest_from_roadmap_batches || roadmap_rc=$?
  if [ "$roadmap_rc" -eq 0 ]; then
    render_diagnostics_footer
    exit 0
  fi

  if [ "${#ready[@]}" -eq 0 ]; then
    if [ -n "$GOAL_KIND" ]; then
      echo "No suggestible batch: --goal '${GOAL_VALUE}' (${GOAL_KIND}) matched, but zero ready"
      echo "member falls inside its scope this round."
    else
      echo "No suggestible batch: the ready-candidate pool is empty (no non-terminal,"
      echo "non-hold/implementing/blocked/partial task with every dependency completed)."
    fi
    exit 0
  fi

  render_aim_header fallback "$NO_MILESTONE_REASON"

  declare -A criterion_label=(
    [territory]="shared territory -- a file_scope territory-mandatory group"
    [topic]="topic cohesion -- a shared-topic group"
    [width]="graph width -- the widest independent set in the ready pool"
  )
  # Decision 5: ONE mechanical option, not three -- the first criterion (territory -> topic ->
  # width, MAX_BATCH_OPTIONS=1) yielding a probe-verified set. The criterion label is recorded
  # in the footer only, never as an "Option N -- ..." header above it.
  local -a criteria=(territory topic width)
  local -a rendered_set_csvs=()
  local criterion options_rendered=0 any_option_rendered=false
  local -a crit_candidates=()

  for criterion in "${criteria[@]}"; do
    [ "$options_rendered" -ge "$MAX_BATCH_OPTIONS" ] && break

    crit_candidates=()
    while IFS= read -r t; do
      [ -n "$t" ] && crit_candidates+=("$t")
    done < <(select_candidates_for_criterion "$criterion" "" "${ready[@]}")
    [ "${#crit_candidates[@]}" -eq 0 ] && continue

    # Decision 1/2 widening for the mechanical fallback too (the task's own "both candidate
    # sources" requirement): the same shared closure, seeded by this criterion's own selected
    # group, capped at MAX_TASKS and already predecessor-first. Primary only when strictly
    # larger than the criterion's own ready-only selection -- identical trigger to
    # suggest_from_roadmap_batches() above.
    local __crit_ready_count="${#crit_candidates[@]}"
    local -a __crit_ready_now=("${crit_candidates[@]}")
    local -a __crit_closure=()
    local __cc_t
    while IFS= read -r __cc_t; do
      [ -n "$__cc_t" ] && __crit_closure+=("$__cc_t")
    done < <(dependency_closure_capped "$MAX_TASKS" "${crit_candidates[@]}")
    local __crit_closure_is_primary=false
    if [ "${#__crit_closure[@]}" -gt "$__crit_ready_count" ]; then
      __crit_closure_is_primary=true
      crit_candidates=("${__crit_closure[@]}")
    fi

    local csv dup=false seen_csv
    csv="$(printf '%s\n' "${crit_candidates[@]}" | sort -n -u | paste -sd, -)"
    for seen_csv in "${rendered_set_csvs[@]:-}"; do
      [ "$seen_csv" = "$csv" ] && dup=true
    done
    if [ "$dup" = true ]; then
      continue
    fi

    # A mechanically selected criterion never inherits an authored batch's flags (Decision 6a).
    AUTHORED_BATCH_FLAGS=""
    if suggest_from_candidates "${crit_candidates[@]}"; then
      any_option_rendered=true
      rendered_set_csvs+=("$csv")
      options_rendered=$((options_rendered + 1))
      FOOTER_CRITERION_LABEL="${criterion_label[$criterion]}"
      FOOTER_WIDTH="${#crit_candidates[@]}"
      FOOTER_CLOSURE_WIDTH="${#__crit_closure[@]}"
      FOOTER_READY_WIDTH="$__crit_ready_count"
      if [ "$__crit_closure_is_primary" = true ]; then
        echo ""
        local __crit_ready_csv
        __crit_ready_csv="$(printf '%s\n' "${__crit_ready_now[@]}" | sort -n -u | paste -sd, -)"
        echo "  (ready-now pool, zero unmet dependencies today: ${__crit_ready_csv})"
      fi
    fi

    if [ "$PROBE_CAP_HIT" = true ]; then
      echo ""
      echo "Batch-option search stopped: the shared probe-invocation cap was reached while"
      echo "rendering the mechanical option; it is cut short by the cap rather than silently"
      echo "truncated. Re-run the suggester to continue from a fresh cap budget."
      break
    fi
  done

  if [ "$any_option_rendered" = false ]; then
    if [ -n "$GOAL_KIND" ]; then
      echo "No suggestible batch: --goal '${GOAL_VALUE}' (${GOAL_KIND}) matched, and every"
      echo "candidate drawn from its scoped ready pool of ${#ready[@]} task(s) deferred this"
      echo "round, for every selection-doctrine criterion tried; re-run after the deferring"
      echo "condition(s) clear."
    else
      echo "No suggestible batch: every candidate drawn from a ready pool of ${#ready[@]} task(s)"
      echo "deferred this round, for every selection-doctrine criterion tried; re-run after the"
      echo "deferring condition(s) clear."
    fi
  fi
  render_diagnostics_footer
  exit 0
}

# ── mode_alternatives(): Mode B. Reads the live orchestration queue
#    (task-lock.sh queue-list) and excludes every task already covered by a LIVE entry from
#    the ready pool before handing the remainder to the same suggest_from_pool() engine Mode A
#    uses. An empty queue is a normal case, not an error. Read-only in its default form. ────────
mode_alternatives() {
  snb_present_verdict_or_exit

  local queue_ndjson
  if ! run_capture_stdout queue_ndjson bash "$TASK_LOCK_SCRIPT" queue-list; then
    echo "ERROR: orchestrate-suggest-next-batch.sh: task-lock.sh queue-list failed; cannot search for alternatives." >&2
    exit 3
  fi

  declare -A covered=()
  local line live tn
  while IFS= read -r line; do
    [ -z "$line" ] && continue
    live=$(echo "$line" | jq -r '.live // false')
    [ "$live" != "true" ] && continue
    while IFS= read -r tn; do
      [ -z "$tn" ] && continue
      covered[$tn]=1
    done < <(echo "$line" | jq -r '(.task_numbers // [])[] | tostring')
  done <<< "$queue_ndjson"

  # build_ready_set() (not build_ready_pool() via a process substitution) is called directly
  # here, in THIS shell -- see mode_next_batch()'s own comment on this exact footgun.
  # select_candidates_for_criterion() (reached below via suggest_from_pool() -> select_candidates())
  # reads READY_PRIORITY_RANK through task_priority_rank() in THIS shell's scope, so it must be
  # populated here directly rather than inside build_ready_pool()'s own internal call.
  build_ready_set
  local -a ready=()
  if [ "${#READY_SET[@]}" -gt 0 ]; then
    while IFS= read -r tn; do
      [ -n "$tn" ] && ready+=("$tn")
    done < <(printf '%s\n' "${!READY_SET[@]}" | sort -n)
  fi

  local -a pool=()
  for tn in "${ready[@]}"; do
    [ -z "${covered[$tn]:-}" ] && pool+=("$tn")
  done

  if [ "${#pool[@]}" -eq 0 ]; then
    echo "No suggestible alternative: every ready-candidate task is already covered by a live"
    echo "orchestration queue entry (or the ready pool itself is empty)."
    exit 0
  fi

  if ! suggest_from_pool "${pool[@]}"; then
    echo "No suggestible alternative: every candidate drawn from the queue-excluded ready pool"
    echo "of ${#pool[@]} task(s) deferred this round; re-run after the deferring condition(s)"
    echo "clear, or once the live queue entry(ies) finish."
  fi
  exit 0
}

case "$MODE" in
  next-batch)
    mode_next_batch
    ;;
  alternatives)
    mode_alternatives
    ;;
esac
