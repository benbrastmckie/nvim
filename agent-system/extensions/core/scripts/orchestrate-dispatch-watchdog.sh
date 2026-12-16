#!/usr/bin/env bash
# orchestrate-dispatch-watchdog.sh - Bounded watchdog launched BESIDE a cycle's dispatches (same
# Move 2 message, never awaited), so a silent dispatch is detected in minutes rather than only
# once postflight runs after every Move 2 Agent call returns.
#
# WHY THIS SCRIPT EXISTS: skill-orchestrate's Move 3 computes stall_suspected/stranded_suspected
# only after ALL of a cycle's dispatched Agent calls have already returned -- it is wired
# downstream of the exact event (a silent, stranded dispatch) it exists to detect the absence
# of. The detector this script needs already exists (dispatch-strand-probe.sh, a read-only,
# fail-closed classifier of one task's dispatch as live/stranded/unknown); the missing piece was
# an invocation site UPSTREAM of the blocking wait, not a new detector. This script is that
# invocation site: it polls the existing probe, per task, on its own clock, independent of
# whether any dispatch has returned yet.
#
# THE ORCHESTRATOR NEVER AWAITS THIS SCRIPT. It is launched backgrounded (nohup setsid ... &, pid
# captured by the launcher only for a later, non-blocking `kill -0` reap -- never a wait) in the
# SAME Move 2 message as that cycle's Agent calls. Move 3's first act is to read this script's
# durable alert file -- never to wait on this process's own exit. Awaiting a background
# process's completion notification is exactly the detach-then-await-a-notification antipattern
# bounded-build-waiter.md's Canonical Agent-Contract Bullet forbids (lint-agent-contracts.sh
# Check K); this script introduces no such shape because nothing downstream ever blocks on ITS
# exit, only reads the file it may have written.
#
# PROCESS-GROUP / INNER-PID GUARANTEE (reap mechanism): the launcher's `setsid` makes the
# launched pid also a process-group id, so the launcher's reap can group-signal it
# (`kill -- "-$pid"`) to reach this script's own `timeout`-wrapped re-exec child too, rather than
# orphaning it. BECAUSE `setsid` behavior is not guaranteed uniformly across environments (some
# implementations decline to re-parent when the caller is already a process-group leader), this
# script independently records that re-exec child's own pid to a sibling file beside the
# launcher's pidfile (`<alert-file's sibling>.watchdog-inner-pid-${SESSION_ID}` under
# `specs/.orchestration/`, derived from `--session`) before waiting on it, so a plain `kill` on
# that recorded inner pid reaps the `timeout` child even where the process-group signal does not.
# Both mechanisms are maintained; neither depends on the other succeeding.
#
# OBSERVED GUARANTEE (Decision 5): the plan's own open question -- whether a background
# process's exit notification reaches the orchestrator during its blocked turn or only at turn
# end -- is MOOT BY CONSTRUCTION for this script, not merely unobserved. Nothing downstream ever
# consumes this process's own exit or its notification at all (see the paragraph above): Move 3
# reads the alert FILE this process may have written, on its own schedule, independent of
# whether this process has exited yet. There is therefore no notification-timing question left
# to observe for THIS mechanism; the detection-latency guarantee it actually provides is bounded
# instead by --poll-interval (how often the file can be written) and by how soon Move 3 itself
# next runs (same as today, unchanged) -- both measured quantities, neither a notification-
# timing assumption in either direction.
#
# CANONICAL BOUNDED-WAITER IDIOM, CONSUMED NOT RESTATED: this script's own poll loop is bounded
# by exactly the shape bounded-build-waiter.md's "## The Canonical Idiom" names -- an outer
# `timeout N` wrapping a loop, never an unbounded watch. It does not edit that file's own copied
# Canonical Agent-Contract Bullet or Forbidden-Shape Lint Anchor text.
#
# FORBIDDEN SHAPES, NEVER USED: `ps | grep`, `pgrep -f`, or any other process-name lookup.
# dispatch-strand-probe.sh already owns process-identification concerns (and explicitly rejects a
# descendant walk and system load as signals -- see its own header); this script adds nothing on
# top of its verdict.
#
# USAGE:
#   orchestrate-dispatch-watchdog.sh --session SID --alert-file PATH \
#       [--poll-interval SEC] [--outer-bound SEC] [--repo-root DIR] \
#       TASK:DISPATCH_SEQ[:PHASE] [TASK:DISPATCH_SEQ[:PHASE] ...]
#
#   --session SID       Required. This cycle's orchestrator session id, recorded on every alert
#                        row for traceability.
#   --alert-file PATH    Required. Durable alert sink (JSON Lines, append-only). Relative paths
#                        resolve against the resolved repo root.
#   --poll-interval SEC  Optional. Seconds between probe sweeps. Default 60.
#   --outer-bound SEC    Optional. Hard wall-clock bound for the whole watchdog run. Default
#                        3000 (50 minutes -- comfortably inside a typical cycle's own dispatch
#                        wall-clock, well above the probe's own quiescence thresholds).
#   --max-extensions N   Optional. Default 3. A hard ceiling on how many times reaching
#                        --outer-bound may be RE-ARMED (relaunching the same bounded window)
#                        rather than alerted, when this session owns at least one open,
#                        PROGRESSING offload run (see "OUTER-BOUND RE-ARM" below). 0 disables
#                        re-arming entirely, falling through to today's unconditional alert on
#                        the first --outer-bound expiry.
#   --repo-root DIR      Optional. Overrides repo-root resolution (mirrors every other
#                        scripts/*.sh caller's convention).
#   TASK:DISPATCH_SEQ[:PHASE]  One or more bare task numbers, each paired with the dispatch_seq
#                        this cycle minted for it (colon-separated, no spaces). At least one
#                        required. The optional third field is one of research|plan|implement|aux
#                        (dispatch-strand-probe.sh's own phase vocabulary) -- when present, it is
#                        passed to that probe as `--phase`, enabling the phase-aware suppression
#                        of the `stranded` verdict for research/plan (both quiescence terms are
#                        structurally vacuous for those two phases). A two-field pair (no phase)
#                        remains valid and polls exactly as before this field was added -- no
#                        flag day.
#
# BEHAVIOR: polls dispatch-strand-probe.sh for every task once per --poll-interval, until EITHER
# a `stranded` verdict is observed for some task (acts on the FIRST one found: writes one alert
# row, prints one loud operator-visible line, and exits 1 naming that task -- it does not keep
# polling the rest of this cycle's tasks once one alert has fired, since a fresh watchdog is
# launched for each cycle's own dispatch set) OR --outer-bound elapses. A `live` or `unknown`
# verdict for a task is silently not-alerted and that task is polled again next sweep. An alert
# already present in --alert-file for a given {task, dispatch_seq} pair is never re-written
# (idempotent per that key) -- re-checked at each sweep in case a sibling process (or a retried
# watchdog launch) already recorded it.
#
# THE OUTER BOUND NEVER ENDS THE WATCH SILENTLY: reaching --outer-bound with no stranded verdict
# observed does NOT by itself mean every dispatch resolved safely -- it means this watchdog
# stopped looking. For every task still UNRESOLVED at the bound (`dispatch_resolved` below
# resolves via dispatch-return-meta-probe.sh's own 5-value resolution against THIS cycle's own
# minted dispatch_seq, not via `.orchestrator-handoff.json` alone -- see "RESOLUTION CARRIER"
# below) and not already alerted, one `outer_bound_reached` alert row is written
# (verdict-discriminated from `stranded`: it means "we stopped watching with the dispatch still
# open", not "we observed stranding") and a loud operator-visible line is printed. A task whose
# dispatch IS resolved by the bound (or already alerted) contributes no row and no line -- a long
# but healthy batch never produces a false alert.
#
# RESOLUTION CARRIER (why not .orchestrator-handoff.json alone): a research dispatch never
# writes that file at all (agents/general-research-agent.md forbids it outright), so a
# handoff-only reader of `dispatch_resolved` can only ever report "absent" for a research
# dispatch, indistinguishable from "never happened" -- this was a measured false-alarm path
# (`outer_bound_reached` fired for every long-but-healthy research dispatch). `.return-meta.json`
# is written by every agent at Stage 0 (`in_progress`) and rewritten at the terminal stage
# immediately after the artifact, across research/plan/implement alike, so
# `dispatch-return-meta-probe.sh`'s read of it is the universal resolution carrier.
# `.orchestrator-handoff.json` is retained only as a SECONDARY, informational signal inside
# `dispatch_resolved` (never the resolved/not-resolved decision itself) -- see that function.
#
# OUTER-BOUND RE-ARM (a rented build is not a stall): --outer-bound's default (3000s/50min) is
# comfortably inside a typical cycle's dispatch wall-clock, but a dispatch driving a rented
# offload build can legitimately run for hours -- a healthy 2h21min build was observed tripping
# `outer_bound_reached`, which postflight then read as a suspected stall. Before writing any
# `outer_bound_reached` row, this script asks lib/offload-run-probe-lib.sh (OPTIONAL -- see
# below) whether THIS session owns at least one open, PROGRESSING run. If so, and the
# `--max-extensions` ceiling has not been reached, this script re-arms: it relaunches the exact
# same bounded `timeout "$OUTER_BOUND"` window over the UNCHANGED internal sweep loop (never
# touching that loop's own stranded-detection path or its existing fixtures) and loops, rather
# than writing an alert. A run that stops progressing, closes, or is foreign-owned gets no
# extension -- the ordinary `outer_bound_reached` alerting fires exactly as it does today. CORE
# MUST NOT DEPEND ON THE SOLVER EXTENSION BEING LOADED: the probe library is sourced only if
# present (`[ -f ]`-guarded, co-located under this script's own `lib/`, so the same path works
# whether this tree is deployed or the source store); its absence degrades this script to
# BYTE-IDENTICAL pre-re-arm behavior, never a failure.
#
# Exit codes:
#   0 - outer bound reached with every task resolved or already alerted (no row written), or all
#       tasks reached a terminal non-stranded state before the bound.
#   1 - a stranded verdict was observed and one alert row was written.
#   2 - usage error (missing --session/--alert-file, malformed TASK:DISPATCH_SEQ, no tasks given,
#       or a missing collaborator script).
#   3 - outer bound reached with at least one task still unresolved; one `outer_bound_reached`
#       alert row was written per such task.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"
# shellcheck source=deploy-root-guard.sh
. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 2
# shellcheck source=lib/task-lookup-lib.sh
source "${SCRIPT_DIR}/lib/task-lookup-lib.sh"
# OPTIONAL: lib/offload-run-probe-lib.sh is always co-located with THIS script (both are core's
# own files, under the same `lib/` directory whether this tree is deployed or the source store --
# unlike the solver extension's own libraries, which live in a sibling extension and need the
# probe lib's own internal candidate array to find), so a single `[ -f ]` guard is the correct,
# simplest form here -- never a multi-candidate array for THIS particular source. Its absence
# (an older deploy that predates this file) leaves every re-arm check below silently inert; see
# the "OUTER-BOUND RE-ARM" header paragraph.
OFFLOAD_PROBE_LIB="${SCRIPT_DIR}/lib/offload-run-probe-lib.sh"
if [ -f "$OFFLOAD_PROBE_LIB" ]; then
  # shellcheck source=lib/offload-run-probe-lib.sh
  source "$OFFLOAD_PROBE_LIB"
fi

usage() {
  cat <<'EOF'
Usage: orchestrate-dispatch-watchdog.sh --session SID --alert-file PATH \
    [--poll-interval SEC] [--outer-bound SEC] [--repo-root DIR] \
    TASK:DISPATCH_SEQ [TASK:DISPATCH_SEQ ...]

   or: orchestrate-dispatch-watchdog.sh reap-before-launch --session SID [--repo-root DIR]
   or: orchestrate-dispatch-watchdog.sh reap --session SID [--repo-root DIR]

Bounded watchdog over dispatch-strand-probe.sh, launched beside a cycle's own dispatches (never
awaited). Polls each given task until a stranded verdict is observed (writes one alert row,
exits 1) or --outer-bound elapses (exits 0). Never ps|grep, never pgrep -f.

The two subcommands (modelled on task-lock.sh's own `reap` subcommand) reap the pidfile(s) this
script's launcher records at `specs/.orchestration/.watchdog-pid-${session_id}` and
`.watchdog-inner-pid-${session_id}` -- see "SUBCOMMANDS" below for the full per-subcommand
contract. Both exit 0 unconditionally (best-effort cleanup, never a hard failure) except on a
usage error (missing --session), which exits 2.
EOF
}

# ─── SUBCOMMANDS: reap-before-launch, reap ─────────────────────────────────────────────────────
# Both model task-lock.sh's own `reap` subcommand (the in-repo precedent) and preserve the
# script's existing positional-grammar default path untouched -- a bare `orchestrate-
# dispatch-watchdog.sh --session SID --alert-file PATH TASK:DISPATCH_SEQ...` invocation (no
# subcommand token) falls through to that unchanged path below. Folded in from
# skill-orchestrate/SKILL.md's former Move 2 reap-before-launch block and Move 4 reap prose; see
# docs/architecture/orchestrate-state-machine.md for the full launch/reap mechanism accounting.
_watchdog_subcommand_repo_root() {
  # Usage: _watchdog_subcommand_repo_root <repo_root_arg>; prints the resolved root.
  if [ -n "${1:-}" ]; then
    echo "$1"
  else
    common_repo_root "$SCRIPT_DIR" 2
  fi
}

_watchdog_subcommand_parse() {
  # Usage: _watchdog_subcommand_parse <subcommand_name> "$@"; sets SUB_SESSION_ID/SUB_REPO_ROOT
  # as globals (no `local` -- deliberately readable by the calling subcommand function) or exits
  # 2 on a usage error. Shared by both subcommands so neither re-implements flag parsing.
  local subcommand_name="$1"; shift
  SUB_SESSION_ID=""
  local repo_root_arg=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --session) SUB_SESSION_ID="${2:-}"; shift 2 ;;
      --repo-root) repo_root_arg="${2:-}"; shift 2 ;;
      *) echo "error: ${subcommand_name}: unknown argument: $1" >&2; exit 2 ;;
    esac
  done
  if [ -z "$SUB_SESSION_ID" ]; then
    echo "error: ${subcommand_name}: --session is required" >&2
    exit 2
  fi
  SUB_REPO_ROOT="$(_watchdog_subcommand_repo_root "$repo_root_arg")"
  if [ -z "$SUB_REPO_ROOT" ] || [ ! -d "$SUB_REPO_ROOT" ]; then
    echo "error: ${subcommand_name}: could not resolve repo root" >&2
    exit 2
  fi
}

# reap-before-launch: reap the PRIOR cycle's watchdog/inner pid before a fresh launch overwrites
# the shared pidfile, or it orphans rather than merely going unawaited. One `kill -0` liveness
# check per pid, never a wait.
do_reap_before_launch() {
  _watchdog_subcommand_parse "reap-before-launch" "$@"
  local pidfile="${SUB_REPO_ROOT}/specs/.orchestration/.watchdog-pid-${SUB_SESSION_ID}"
  local innerpidfile="${SUB_REPO_ROOT}/specs/.orchestration/.watchdog-inner-pid-${SUB_SESSION_ID}"
  if [ -f "$pidfile" ]; then
    local old_pid
    old_pid=$(cat "$pidfile" 2>/dev/null)
    [ -n "$old_pid" ] && kill -0 "$old_pid" 2>/dev/null && kill -- "-$old_pid" 2>/dev/null
    rm -f "$pidfile"
  fi
  if [ -f "$innerpidfile" ]; then
    kill "$(cat "$innerpidfile" 2>/dev/null)" 2>/dev/null
    rm -f "$innerpidfile"
  fi
  exit 0
}

# reap: the group-signal below is best-effort only and MUST NOT gate the inner-pid signal --
# that ordering guarantee is the whole point of this subcommand existing. Unconditionally
# signal the recorded inner pid if present (the pid this script itself recorded for its real,
# live poll-loop child, independent of whatever happened to the outer pid); separately, and
# without being gated on that, group-signal the pidfile's pid if it names a still-live process
# (a redundant best-effort reach for the outer `timeout` child). Then remove both files -- one
# `kill -0` liveness check per pid, never a wait.
do_reap() {
  _watchdog_subcommand_parse "reap" "$@"
  local pidfile="${SUB_REPO_ROOT}/specs/.orchestration/.watchdog-pid-${SUB_SESSION_ID}"
  local innerpidfile="${SUB_REPO_ROOT}/specs/.orchestration/.watchdog-inner-pid-${SUB_SESSION_ID}"
  if [ -f "$innerpidfile" ]; then
    kill "$(cat "$innerpidfile" 2>/dev/null)" 2>/dev/null
  fi
  if [ -f "$pidfile" ]; then
    local pid
    pid=$(cat "$pidfile" 2>/dev/null)
    [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null && kill -- "-$pid" 2>/dev/null
  fi
  rm -f "$innerpidfile" "$pidfile"
  exit 0
}

case "${1:-}" in
  reap-before-launch) shift; do_reap_before_launch "$@" ;;
  reap) shift; do_reap "$@" ;;
esac

SESSION_ID=""
ALERT_FILE=""
POLL_INTERVAL=60
OUTER_BOUND=3000
MAX_EXTENSIONS=3
REPO_ROOT_ARG=""
declare -a TASK_PAIRS=()

while [ $# -gt 0 ]; do
  case "$1" in
    --help|-h)
      usage
      exit 0
      ;;
    --session)
      SESSION_ID="${2:-}"
      shift 2
      ;;
    --alert-file)
      ALERT_FILE="${2:-}"
      shift 2
      ;;
    --poll-interval)
      POLL_INTERVAL="${2:-}"
      shift 2
      ;;
    --outer-bound)
      OUTER_BOUND="${2:-}"
      shift 2
      ;;
    --max-extensions)
      MAX_EXTENSIONS="${2:-}"
      shift 2
      ;;
    --repo-root)
      REPO_ROOT_ARG="${2:-}"
      shift 2
      ;;
    -*)
      echo "error: unknown argument: $1" >&2
      usage >&2
      exit 2
      ;;
    *)
      TASK_PAIRS+=("$1")
      shift
      ;;
  esac
done

if [ -z "$SESSION_ID" ]; then
  echo "error: --session is required" >&2
  usage >&2
  exit 2
fi
if [ -z "$ALERT_FILE" ]; then
  echo "error: --alert-file is required" >&2
  usage >&2
  exit 2
fi
if [ "${#TASK_PAIRS[@]}" -eq 0 ]; then
  echo "error: at least one TASK:DISPATCH_SEQ pair is required" >&2
  usage >&2
  exit 2
fi
if ! [[ "$POLL_INTERVAL" =~ ^[0-9]+$ ]] || [ "$POLL_INTERVAL" -le 0 ]; then
  echo "error: --poll-interval must be a positive integer, got: $POLL_INTERVAL" >&2
  exit 2
fi
if ! [[ "$OUTER_BOUND" =~ ^[0-9]+$ ]] || [ "$OUTER_BOUND" -le 0 ]; then
  echo "error: --outer-bound must be a positive integer, got: $OUTER_BOUND" >&2
  exit 2
fi
if ! [[ "$MAX_EXTENSIONS" =~ ^[0-9]+$ ]]; then
  echo "error: --max-extensions must be a non-negative integer, got: $MAX_EXTENSIONS" >&2
  exit 2
fi

if [ -n "$REPO_ROOT_ARG" ]; then
  PROJECT_ROOT="$REPO_ROOT_ARG"
else
  PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"
fi
if [ -z "$PROJECT_ROOT" ] || [ ! -d "$PROJECT_ROOT" ]; then
  echo "error: could not resolve repo root" >&2
  exit 2
fi

PROBE="${SCRIPT_DIR}/dispatch-strand-probe.sh"
if [ ! -f "$PROBE" ]; then
  echo "error: required collaborator dispatch-strand-probe.sh not found alongside $0" >&2
  exit 2
fi
RETURN_META_PROBE="${SCRIPT_DIR}/dispatch-return-meta-probe.sh"
if [ ! -f "$RETURN_META_PROBE" ]; then
  echo "error: required collaborator dispatch-return-meta-probe.sh not found alongside $0" >&2
  exit 2
fi

case "$ALERT_FILE" in
  /*) ;;
  *) ALERT_FILE="$PROJECT_ROOT/$ALERT_FILE" ;;
esac
mkdir -p "$(dirname "$ALERT_FILE")" 2>/dev/null || true

declare -a TASKS=()
declare -A DISPATCH_SEQ_OF=()
declare -A PHASE_OF=()
for pair in "${TASK_PAIRS[@]}"; do
  if [[ ! "$pair" =~ ^[0-9]+:[0-9]+(:(research|plan|implement|aux))?$ ]]; then
    echo "error: malformed TASK:DISPATCH_SEQ[:PHASE] pair: $pair (expected e.g. 610:20 or 610:20:implement; the optional third field must be one of research|plan|implement|aux)" >&2
    exit 2
  fi
  tnum="${pair%%:*}"
  rest="${pair#*:}"
  if [[ "$rest" == *:* ]]; then
    dseq="${rest%%:*}"
    pfield="${rest#*:}"
  else
    dseq="$rest"
    pfield=""
  fi
  TASKS+=("$tnum")
  DISPATCH_SEQ_OF["$tnum"]="$dseq"
  [ -n "$pfield" ] && PHASE_OF["$tnum"]="$pfield"
done

# Idempotency: a {task, dispatch_seq} pair already present in the alert file is never
# re-alerted. Checked once at startup (not re-checked mid-run) -- this process is the only
# writer of its own alert rows during its own lifetime, so a race is only possible against a
# PRIOR watchdog's already-completed write, which this startup check already sees.
alert_already_present() {
  local tnum="$1" dseq="$2"
  [ -f "$ALERT_FILE" ] || return 1
  jq -e --argjson t "$tnum" --argjson d "$dseq" \
    'select(.task == $t and .dispatch_seq == $d)' \
    "$ALERT_FILE" >/dev/null 2>&1
}

write_alert() {
  local tnum="$1" dseq="$2" verdict="$3" heartbeat_age="$4" evidence_json="$5"
  local now_iso
  now_iso="$(common_timestamp_iso 2>/dev/null || date -u +%Y-%m-%dT%H:%M:%SZ)"
  # heartbeat_age may legitimately be the empty string (the outer_bound_reached path has no
  # heartbeat reading at all) -- an empty-string-aware branch rather than
  # `select(. != "") | tonumber // null`, which produces NO output at all (a silently dropped
  # alert row) for an empty `$hb`, since object construction over an empty-stream field value
  # is itself an empty stream, not a `null`.
  jq -nc --argjson t "$tnum" --argjson d "$dseq" --arg v "$verdict" \
    --arg hb "$heartbeat_age" --argjson ev "$evidence_json" --arg s "$SESSION_ID" --arg ts "$now_iso" \
    '{task: $t, dispatch_seq: $d, verdict: $v, heartbeat_age_min: (if $hb == "" then null else ($hb | tonumber) end), evidence: $ev, session_id: $s, detected_at: $ts}' \
    >> "$ALERT_FILE"
}

# ─── dispatch_resolved <task_number> <dispatch_seq> ────────────────────────────────────────────
# Prints nothing and returns 0 when this task's dispatch is RESOLVED: dispatch-return-meta-probe.sh
# (the universal `.return-meta.json`-based resolution carrier -- see this script's header
# "RESOLUTION CARRIER" paragraph) reports `resolution == "resolved"` for this task at the
# dispatch_seq THIS cycle minted for it. Otherwise prints one reason token on stdout --
# `return_meta_<resolution>` (one of `return_meta_not_terminal`, `return_meta_seq_stale`,
# `return_meta_absent`, `return_meta_unknown`), optionally suffixed with
# `;handoff_dispatch_seq_stale=<seq>` when `.orchestrator-handoff.json` is ALSO present and names
# a DIFFERENT dispatch_seq than expected -- a SECONDARY, purely informational enrichment (never
# the resolved/not-resolved decision itself, and never consulted at all for a research dispatch,
# which structurally never writes that file) -- and returns 1. Fail-closed throughout: an
# unresolvable task directory, a missing/unparseable `.return-meta.json`, or any other ambiguity
# all fold into a `return_meta_unknown`/`return_meta_absent` reason token -- never silently
# treated as resolved.
dispatch_resolved() {
  local tnum="$1" dseq="$2"
  local rm_json rm_resolution reason
  local state_file task_entry project_name task_dir_rel task_dir handoff_file actual_seq
  rm_json="$(bash "$RETURN_META_PROBE" "$tnum" --dispatch-seq "$dseq" --repo-root "$PROJECT_ROOT" 2>/dev/null)" || rm_json=""
  rm_resolution="unknown"
  if [ -n "$rm_json" ]; then
    rm_resolution="$(jq -r '.resolution // "unknown"' <<<"$rm_json" 2>/dev/null)" || rm_resolution="unknown"
  fi
  if [ "$rm_resolution" = "resolved" ]; then
    return 0
  fi
  reason="return_meta_${rm_resolution}"

  # SECONDARY SIGNAL (enrichment only -- see this function's own header paragraph): a present
  # handoff naming a dispatch_seq other than the one expected adds a detail the return-meta
  # resolution token does not carry on its own. Never promotes a non-resolved verdict to
  # resolved, and simply contributes nothing when no handoff exists (the research case).
  state_file="$PROJECT_ROOT/specs/state.json"
  task_entry="$(task_lookup_entry "$tnum" "$state_file" 2>/dev/null)"
  project_name="$(echo "${task_entry:-}" | jq -r '.project_name // empty' 2>/dev/null)"
  if [ -n "$project_name" ]; then
    task_dir_rel="$(task_lookup_dir "$tnum" "$project_name" "$PROJECT_ROOT" 2>/dev/null)"
    task_dir="$PROJECT_ROOT/$task_dir_rel"
    handoff_file="$task_dir/.orchestrator-handoff.json"
    if [ -f "$handoff_file" ]; then
      actual_seq="$(jq -r '.dispatch_seq // empty' "$handoff_file" 2>/dev/null)"
      if [ -n "$actual_seq" ] && [ "$actual_seq" != "$dseq" ]; then
        reason="${reason};handoff_dispatch_seq_stale=${actual_seq}"
      fi
    fi
  fi
  echo "$reason"
  return 1
}

# The bounded poll loop itself: an outer `timeout` wrapping a sleep-and-sweep loop, exactly the
# shape bounded-build-waiter.md's Canonical Idiom names (an outer bound on an otherwise-open
# wait), consumed here rather than restated. Run as a single foreground `timeout N ...`
# invocation of THIS SAME SCRIPT re-exec'd in an internal sweep-loop mode, rather than
# reconstructing functions/arrays as a string for a nested `bash -c` -- simpler to read, lint,
# and test than string-interpolating bash source, with identical bounding semantics.
if [ "${_WATCHDOG_INTERNAL_SWEEP_LOOP:-0}" = "1" ]; then
  while true; do
    for tnum in "${TASKS[@]}"; do
      dseq="${DISPATCH_SEQ_OF[$tnum]}"
      if alert_already_present "$tnum" "$dseq"; then
        continue
      fi
      phase_flag=()
      [ -n "${PHASE_OF[$tnum]:-}" ] && phase_flag=(--phase "${PHASE_OF[$tnum]}")
      probe_out="$(bash "$PROBE" "$tnum" "${phase_flag[@]}" --repo-root "$PROJECT_ROOT" 2>/dev/null)"
      verdict="$(jq -r '.verdict // "unknown"' <<<"$probe_out" 2>/dev/null)"
      if [ "$verdict" = "stranded" ]; then
        heartbeat_age="$(jq -r '.heartbeat_age_min // ""' <<<"$probe_out" 2>/dev/null)"
        evidence_json="$(jq -c '.evidence // []' <<<"$probe_out" 2>/dev/null)"
        [ -z "$evidence_json" ] && evidence_json="[]"
        write_alert "$tnum" "$dseq" "$verdict" "$heartbeat_age" "$evidence_json"
        echo "WATCHDOG ALERT: task $tnum (dispatch_seq=$dseq) classified STRANDED by dispatch-strand-probe.sh (heartbeat_age_min=${heartbeat_age:-unknown}) -- see $ALERT_FILE" >&2
        exit 1
      fi
    done
    sleep "$POLL_INTERVAL"
  done
fi

export _WATCHDOG_INTERNAL_SWEEP_LOOP=1
# extensions_used: how many times this invocation has already re-armed the outer bound (see
# "OUTER-BOUND RE-ARM" in the header). Scoped to THIS process only -- a fresh watchdog launch
# (a new cycle) starts back at 0, never persisted across launches.
extensions_used=0
while true; do
  # Inner-pid recording (setsid-independent fallback -- see header's "PROCESS-GROUP / INNER-PID
  # GUARANTEE" paragraph): backgrounded rather than foreground-`timeout`'d so `$!` captures this
  # re-exec's own pid, recorded to a sibling file next to the caller's pidfile convention before
  # `wait`ing on it. A caller killing this recorded pid reaps the `timeout` child directly, with
  # no dependency on `setsid` having re-parented correctly.
  INNER_PID_FILE="$PROJECT_ROOT/specs/.orchestration/.watchdog-inner-pid-${SESSION_ID}"
  mkdir -p "$(dirname "$INNER_PID_FILE")" 2>/dev/null || true
  timeout "$OUTER_BOUND" bash "${BASH_SOURCE[0]}" --session "$SESSION_ID" --alert-file "$ALERT_FILE" \
    --poll-interval "$POLL_INTERVAL" --outer-bound "$OUTER_BOUND" --repo-root "$PROJECT_ROOT" \
    "${TASK_PAIRS[@]}" &
  inner_pid=$!
  echo "$inner_pid" > "$INNER_PID_FILE"
  wait "$inner_pid"
  rc=$?
  rm -f "$INNER_PID_FILE"

  if [ "$rc" -ne 124 ]; then
    exit "$rc"
  fi

  # rc == 124: this window's outer bound elapsed with the internal sweep loop's own
  # stranded-detection path never firing (that path's own `exit 1` would have produced a
  # DIFFERENT $rc here, never 124 -- this block and that path are mutually exclusive by
  # construction, so re-arming below never second-guesses a stranded verdict that already
  # fired).
  #
  # FIRST PASS (read-only, no write_alert yet): determine whether any task genuinely needs
  # attention (unresolved and not already alerted). Deliberately done BEFORE consulting the
  # offload probe -- re-arming when every task is already resolved or already alerted would be
  # pure waste (an extra bounded window for nothing to report), and would also make a
  # progressing-but-irrelevant run extend a watchdog that has nothing left to watch for.
  declare -a _unresolved_tnum=() _unresolved_dseq=() _unresolved_reason=()
  for tnum in "${TASKS[@]}"; do
    dseq="${DISPATCH_SEQ_OF[$tnum]}"
    if alert_already_present "$tnum" "$dseq"; then
      continue
    fi
    reason="$(dispatch_resolved "$tnum" "$dseq")"
    resolved_rc=$?
    if [ "$resolved_rc" -eq 0 ]; then
      continue
    fi
    _unresolved_tnum+=("$tnum")
    _unresolved_dseq+=("$dseq")
    _unresolved_reason+=("$reason")
  done

  if [ "${#_unresolved_tnum[@]}" -eq 0 ]; then
    echo "orchestrate-dispatch-watchdog.sh: outer bound (${OUTER_BOUND}s) reached with every task resolved or already alerted; exiting clean." >&2
    exit 0
  fi

  # SECOND PASS: at least one task genuinely needs attention -- ask the (optional) offload probe
  # whether THIS session owns a run that is still PROGRESSING before treating this as a stall.
  # `offload_probe_available`/`offload_probe_open_runs_owned` are no-ops (silent, return 0,
  # empty output) when the probe library never resolved -- `command -v` guards the case where
  # the library file itself is entirely absent (an older deploy), so this whole block degrades
  # to BYTE-IDENTICAL pre-re-arm behavior either way, never a failure.
  rearm_run_id=""
  if command -v offload_probe_available >/dev/null 2>&1 && offload_probe_available; then
    rearm_run_id="$(offload_probe_open_runs_owned 2>/dev/null | jq -r 'select(.progressing == true) | .run_id' 2>/dev/null | head -n1)"
  fi

  if [ -n "$rearm_run_id" ]; then
    if [ "$extensions_used" -lt "$MAX_EXTENSIONS" ]; then
      extensions_used=$((extensions_used + 1))
      echo "orchestrate-dispatch-watchdog.sh: outer bound (${OUTER_BOUND}s) reached, but offload run '${rearm_run_id}' owned by this session is still progressing -- RE-ARMING outer bound (extension ${extensions_used}/${MAX_EXTENSIONS})." >&2
      continue
    fi
    echo "orchestrate-dispatch-watchdog.sh: outer bound (${OUTER_BOUND}s) reached and offload run '${rearm_run_id}' owned by this session is STILL progressing, but the --max-extensions ceiling (${MAX_EXTENSIONS}) has already been reached -- falling through to outer_bound_reached alerting unchanged." >&2
  fi
  # Every other condition (probe unavailable, no owned run, every owned run closed, every owned
  # run's last_updated stale, or a foreign-owned run) falls through here with NO notice at all --
  # offload_probe_open_runs_owned already returned empty for exactly those cases.

  for _i in "${!_unresolved_tnum[@]}"; do
    tnum="${_unresolved_tnum[$_i]}"
    dseq="${_unresolved_dseq[$_i]}"
    reason="${_unresolved_reason[$_i]}"
    evidence_json="$(jq -nc --arg r "$reason" --arg b "$OUTER_BOUND" \
      '[$r, "outer_bound_reached", ("outer_bound_sec=" + $b)]')"
    write_alert "$tnum" "$dseq" "outer_bound_reached" "" "$evidence_json"
    echo "WATCHDOG ALERT: task $tnum (dispatch_seq=$dseq) outer bound (${OUTER_BOUND}s) reached with dispatch still unresolved (${reason}) -- see $ALERT_FILE" >&2
  done
  exit 3
done
