#!/usr/bin/env bash
# issue-record.sh - The single sanctioned writer for a task's per-task
# specs/{NNN}_{slug}/issues.jsonl capture log.
#
# Usage:
#   issue-record.sh (--task-dir PATH | --task N) --kind issue|win --class CLASS \
#     --severity blocking|costly|minor|none --what-happened "..." \
#     [--phase research|plan|implement|conclusion|other] [--dispatch-seq N] \
#     [--evidence-path PATH] [--cost-value NUM --cost-unit minutes|dispatches|gate_runs] \
#     [--resolution fixed_inline|worked_around|open] \
#     [--suggested-channel fix_now|follow_up_task|agent_system] [--tags-json '{...}'] \
#     [--session SID]
#
# Single responsibility: append exactly one validated JSON line to
# ${TASK_DIR}/issues.jsonl, lazily creating the file on first use, guarded by `flock` on
# ${TASK_DIR}/.issues.lock. See context/formats/issue-log.md for the full field contract,
# the severity scale's admission tests, the 18-class seed enum, and the CAPTURE ONLY
# boundary this script's callers must respect (nothing here surfaces, acts on, or proposes
# anything -- it only appends a line).
#
# After the local append, this script also attempts a second, non-fatal promotion of the same
# line to the cross-repo central log via scripts/lib/central-log-lib.sh's central_log_promote
# (only a kind == "issue" line is promoted; a kind == "win" is not). This CLI's own documented
# exit codes and its stdout contract (exactly the entry_id) are unchanged by that promotion --
# it is best-effort and can never fail or alter this script's own behavior. See
# context/formats/issue-log.md's "Central Cross-Repo Log" section for the full contract.
#
# Calling this script is now MANDATORY per context/contracts/phase-closure.md's "Record issues
# and wins during the phase" section (every dispatch kind -- research, plan, implement, aux --
# MUST attempt it, with an explicit attestation when there is genuinely nothing to record). The
# conclusion-stage consumer this log exists for, named only as "a separate, dedicated backlog
# item" when this script was first written, now exists at context/contracts/conclusion-stage.md.
# Neither change alters this script's own behavior -- header note only.
#
# `class` IS DELIBERATELY AN OPEN ENUM -- this is the one deliberate divergence from
# system-defect-record.sh's closed-enum-refuses-loudly posture. An unrecognized --class value
# is accepted with a stderr warning and the entry is still appended, so a genuinely new failure
# mode is recordable the first time it is hit rather than only after a schema revision. Do NOT
# "fix" this into a closed enum by analogy to system-defect-record.sh; context/formats/issue-log.md
# documents why explicitly.
#
# Required: --kind, --class, --severity, --what-happened, and exactly one task-resolution form
# (--task-dir or --task). All five are hard requirements: missing or empty refuses with nothing
# written. --class's value is validated leniently (warn, not refuse) against the seed enum below;
# every other closed-set field (--kind, --severity, --phase, --resolution,
# --suggested-channel) refuses loudly on an unrecognized value.
#
# Task-directory resolution mirrors orchestrate-record-decision.sh's discipline exactly:
# --task-dir is used verbatim when absolute, resolved against PROJECT_ROOT when relative; when
# only --task N is given, scripts/lib/task-lookup-lib.sh (task_lookup_entry / task_lookup_dir)
# resolves the task number to its directory (active, then archive, then the active path as a
# last resort). This is NOT done via task-lock.sh -- that is a different, unrelated mutex.
#
# NOT RUNNABLE FROM THE SOURCE STORE: deploy-root-guard.sh (sourced below) fails loudly when
# invoked from agent-system/extensions/core/scripts/. Deploy first (bash
# .claude/scripts/deploy-headless.sh, or the picker's [Reload All]/[Regenerate]), then exercise
# the deployed .claude/scripts/issue-record.sh copy.
#
# Every call site MUST invoke this script non-fatally -- a recording failure must never fail the
# dispatch that attempted it:
#   bash .claude/scripts/issue-record.sh ... >/dev/null 2>&1 || \
#     echo "Note: issue recording failed (non-fatal)" >&2
#
# An argument-shaped refusal (an unrecognized flag) does NOT simply vanish under that
# redirection: it self-records an entry into the same task's issues.jsonl, then exits 2. This
# recording is NON-DESTRUCTIVE: every field the caller already supplied before the unrecognized
# flag was hit (kind/class/severity/phase/what-happened/evidence-path/cost/resolution/
# suggested-channel/tags/session/dispatch-seq) is preserved into the written entry exactly as
# the caller intended, rather than being discarded in favor of a fixed "issue" / "knowledge-
# capture gap" / "minor" shape. Only the hard-required fields still empty at that point (because
# the unknown flag was hit before they were ever parsed) fall back to stated-residual defaults.
# The unrecognized flag itself is recorded (never silently dropped) into
# tags.issue_record_dropped_flag, merged with any --tags-json the caller already supplied. A
# caller whose fallback note fires should check the task's issues.jsonl for such an entry rather
# than assume nothing was attempted. See context/formats/issue-log.md's refusal-entry
# subsection for the full shape.
#
# Exit codes:
#   0 - Appended. stdout: the entry_id of the appended line.
#   1 - Content-shaped argument/validation error (missing/empty required argument, malformed
#       --tags-json, unresolvable --task number, unresolvable task directory, an unrecognized
#       value for a TRUE closed-set field). Nothing written.
#   2 - Argument-shaped refusal: the invocation named a flag this script does not recognize.
#       A non-destructive entry (see above) is self-recorded into the resolved task's
#       issues.jsonl when a task directory could resolve; stated residual: when the unrecognized
#       flag precedes (or otherwise prevents resolving) --task-dir/--task, no task directory
#       resolves and no entry can be appended -- this still exits 2, with stderr only.
#
# stdout: the entry_id on success (exit 0 only). stderr: diagnostics, including the --class
# leniency warning and, on an argument-shaped refusal, the offending flag and (when appended)
# the refusal entry's entry_id.

set -euo pipefail

usage() {
  cat >&2 <<'USAGE'
Usage: issue-record.sh (--task-dir PATH | --task N) --kind issue|win --class CLASS \
  --severity blocking|costly|minor|none --what-happened "..." \
  [--phase research|plan|implement|conclusion|other] [--dispatch-seq N] \
  [--evidence-path PATH] [--cost-value NUM --cost-unit minutes|dispatches|gate_runs] \
  [--resolution fixed_inline|worked_around|open] \
  [--suggested-channel fix_now|follow_up_task|agent_system] [--tags-json '{...}'] \
  [--session SID]

Required:
  --task-dir PATH / --task N   Exactly one of these resolves the target task directory.
  --kind issue|win             Closed enum.
  --class CLASS                Open/extensible -- see context/formats/issue-log.md's seed enum.
  --severity blocking|costly|minor|none
                                Closed enum -- see the format doc's severity scale.
  --what-happened "..."        Free prose, one paragraph. Required and non-empty.

Optional:
  --phase research|plan|implement|conclusion|other
  --dispatch-seq N              Bare integer.
  --evidence-path PATH
  --cost-value NUM --cost-unit minutes|dispatches|gate_runs
                                 Both or neither -- a lone value or unit refuses.
  --resolution fixed_inline|worked_around|open
  --suggested-channel fix_now|follow_up_task|agent_system
  --tags-json '{...}'           Must parse as a JSON object when present.
  --session SID                 sess_{timestamp}_{random} value.

Exit codes: 0 appended, 1 content-shaped argument/validation error (nothing written),
2 argument-shaped refusal (unrecognized flag; self-records a refusal entry when a task
directory resolves, otherwise nothing written). See this script's header for the full contract.
USAGE
  exit_refusal_aware
}

# exit_refusal_aware - the shared exit point for every refusal site this script treats as
# argument-shaped (usage()'s own exit above, plus the three task-directory-resolution sites
# below). $unknown_arg is set only when the parse loop hit an unrecognized flag; every other
# refusal (a missing/empty required field, an unresolvable --task, etc.) leaves it empty and
# this still exits 1, byte for byte as before. See the header's Exit codes block.
exit_refusal_aware() {
  if [ -n "${unknown_arg:-}" ]; then
    exit 2
  else
    exit 1
  fi
}

# --- Argument parsing (manual while-loop; unknown argument is a loud failure) ---
task_dir_arg=""
task_arg=""
kind_arg=""
class_arg=""
severity_arg=""
what_happened_arg=""
phase_arg=""
dispatch_seq_arg=""
evidence_path_arg=""
cost_value_arg=""
cost_unit_arg=""
resolution_arg=""
suggested_channel_arg=""
tags_json_arg=""
session_arg=""
unknown_arg=""

if [ $# -eq 0 ]; then
  usage
fi

while [ $# -gt 0 ]; do
  case "$1" in
    --task-dir) task_dir_arg="${2:-}"; shift 2 ;;
    --task) task_arg="${2:-}"; shift 2 ;;
    --kind) kind_arg="${2:-}"; shift 2 ;;
    --class) class_arg="${2:-}"; shift 2 ;;
    --severity) severity_arg="${2:-}"; shift 2 ;;
    --what-happened) what_happened_arg="${2:-}"; shift 2 ;;
    --phase) phase_arg="${2:-}"; shift 2 ;;
    --dispatch-seq) dispatch_seq_arg="${2:-}"; shift 2 ;;
    --evidence-path) evidence_path_arg="${2:-}"; shift 2 ;;
    --cost-value) cost_value_arg="${2:-}"; shift 2 ;;
    --cost-unit) cost_unit_arg="${2:-}"; shift 2 ;;
    --resolution) resolution_arg="${2:-}"; shift 2 ;;
    --suggested-channel) suggested_channel_arg="${2:-}"; shift 2 ;;
    --tags-json) tags_json_arg="${2:-}"; shift 2 ;;
    --session) session_arg="${2:-}"; shift 2 ;;
    -h|--help) usage ;;
    *)
      # Refusal mode, not an immediate usage()/exit: stop parsing here (any remaining
      # arguments, including anything the caller intended after this point, are not
      # consumed) and fall through to the refusal-mode block below, which non-destructively
      # preserves every field already parsed so the normal append path runs and records the
      # caller's own intended entry (with the dropped flag noted in tags) instead of writing
      # nothing.
      unknown_arg="$1"
      echo "error: unknown argument: $1" >&2
      break
      ;;
  esac
done

# --- Refusal mode: an unrecognized flag was encountered above. NON-DESTRUCTIVE by design: every
# field the caller already supplied before the unrecognized flag was hit is PRESERVED, so the
# entry written below is the entry the caller actually meant to write (same kind/class/severity/
# phase/what-happened/etc.), not a fixed-shape refusal record that swallows it. Only the hard-
# required fields that are still EMPTY (because the unknown flag was hit before they were ever
# parsed) fall back to the stated-residual defaults, so the append below always has a
# schema-valid kind/class/severity/what_happened. The unrecognized flag itself is never silently
# dropped without a trace: it is recorded into tags.issue_record_dropped_flag (merged with, not
# replacing, any --tags-json the caller already supplied), using the open "tags seam" --
# see context/formats/issue-log.md's "The tags Seam" section and its refusal-entry subsection
# (both updated to match this behavior; keep them in sync with any further change here). ---
refusal_tags_json=""
if [ -n "$unknown_arg" ]; then
  if [ -z "$kind_arg" ]; then kind_arg="issue"; fi
  if [ -z "$class_arg" ]; then class_arg="knowledge-capture gap"; fi
  if [ -z "$severity_arg" ]; then severity_arg="minor"; fi
  if [ -z "$what_happened_arg" ]; then
    what_happened_arg="issue-record.sh refused this invocation: unrecognized argument '$unknown_arg'. No --what-happened was parsed before the unrecognized argument was encountered."
  fi

  # Forgive (clear with a warning) any OPTIONAL field that is malformed or orphaned solely
  # because argument parsing stopped early at the unrecognized flag (e.g. --cost-value parsed
  # but its paired --cost-unit never reached) -- clearing here is strictly safer than letting
  # the shared validation blocks below abort the entire write (exit 1, nothing written at all),
  # which would be MORE destructive than the old fixed-shape refusal entry, not less.
  if [ -n "$kind_arg" ]; then
    case "$kind_arg" in
      issue|win) ;;
      *) echo "warning: dropping malformed --kind '$kind_arg' from non-destructive refusal entry; defaulting to 'issue'" >&2; kind_arg="issue" ;;
    esac
  fi
  if [ -n "$severity_arg" ]; then
    case "$severity_arg" in
      blocking|costly|minor|none) ;;
      *) echo "warning: dropping malformed --severity '$severity_arg' from non-destructive refusal entry; defaulting to 'minor'" >&2; severity_arg="minor" ;;
    esac
  fi
  if [ -n "$phase_arg" ]; then
    case "$phase_arg" in
      research|plan|implement|conclusion|other) ;;
      *) echo "warning: dropping malformed --phase '$phase_arg' from non-destructive refusal entry" >&2; phase_arg="" ;;
    esac
  fi
  if [ -n "$resolution_arg" ]; then
    case "$resolution_arg" in
      fixed_inline|worked_around|open) ;;
      *) echo "warning: dropping malformed --resolution '$resolution_arg' from non-destructive refusal entry" >&2; resolution_arg="" ;;
    esac
  fi
  if [ -n "$suggested_channel_arg" ]; then
    case "$suggested_channel_arg" in
      fix_now|follow_up_task|agent_system) ;;
      *) echo "warning: dropping malformed --suggested-channel '$suggested_channel_arg' from non-destructive refusal entry" >&2; suggested_channel_arg="" ;;
    esac
  fi
  if [ -n "$dispatch_seq_arg" ] && ! [[ "$dispatch_seq_arg" =~ ^[0-9]+$ ]]; then
    echo "warning: dropping malformed --dispatch-seq '$dispatch_seq_arg' from non-destructive refusal entry" >&2
    dispatch_seq_arg=""
  fi
  if { [ -n "$cost_value_arg" ] && [ -z "$cost_unit_arg" ]; } || { [ -z "$cost_value_arg" ] && [ -n "$cost_unit_arg" ]; }; then
    echo "warning: dropping orphaned --cost-value/--cost-unit (only one was parsed before the unrecognized flag) from non-destructive refusal entry" >&2
    cost_value_arg=""
    cost_unit_arg=""
  elif [ -n "$cost_value_arg" ] && ! [[ "$cost_value_arg" =~ ^[0-9]+(\.[0-9]+)?$ ]]; then
    echo "warning: dropping malformed --cost-value '$cost_value_arg' from non-destructive refusal entry" >&2
    cost_value_arg=""
    cost_unit_arg=""
  fi

  # Merge (never replace) any already-parsed --tags-json, adding issue_record_dropped_flag.
  caller_tags_valid="false"
  if [ -n "$tags_json_arg" ] && echo "$tags_json_arg" | jq -e 'type == "object"' >/dev/null 2>&1; then
    caller_tags_valid="true"
  fi
  if [ "$caller_tags_valid" = "true" ]; then
    refusal_tags_json="$(jq -c -n --arg flag "$unknown_arg" --argjson caller_tags "$tags_json_arg" \
      '$caller_tags + {issue_record_dropped_flag: {flag: $flag}}')"
  else
    if [ -n "$tags_json_arg" ]; then
      echo "warning: dropping malformed --tags-json from non-destructive refusal entry (not valid JSON object)" >&2
    fi
    refusal_tags_json="$(jq -c -n --arg flag "$unknown_arg" '{issue_record_dropped_flag: {flag: $flag}}')"
  fi
  tags_json_arg="$refusal_tags_json"
fi

# --- Validate required arguments (refuse, nothing written) ---
if [ -z "$task_dir_arg" ] && [ -z "$task_arg" ]; then
  echo "error: exactly one of --task-dir or --task is required" >&2
  usage
fi
if [ -n "$task_dir_arg" ] && [ -n "$task_arg" ]; then
  echo "error: --task-dir and --task are mutually exclusive; pass exactly one" >&2
  usage
fi

if [ -z "$kind_arg" ] || [ -z "$class_arg" ] || [ -z "$severity_arg" ] || [ -z "$what_happened_arg" ]; then
  echo "error: --kind, --class, --severity, and --what-happened are all required" >&2
  usage
fi

# --- Validate --kind against the closed set (fail loudly, write nothing) ---
case "$kind_arg" in
  issue|win) ;;
  *)
    echo "error: invalid --kind '$kind_arg' (must be one of: issue|win)" >&2
    exit 1
    ;;
esac

# --- Validate --severity against the closed set (fail loudly, write nothing) ---
case "$severity_arg" in
  blocking|costly|minor|none) ;;
  *)
    echo "error: invalid --severity '$severity_arg' (must be one of: blocking|costly|minor|none)" >&2
    exit 1
    ;;
esac

# --- Validate --phase against the closed set when present ---
if [ -n "$phase_arg" ]; then
  case "$phase_arg" in
    research|plan|implement|conclusion|other) ;;
    *)
      echo "error: invalid --phase '$phase_arg' (must be one of: research|plan|implement|conclusion|other)" >&2
      exit 1
      ;;
  esac
fi

# --- Validate --resolution against the closed set when present ---
if [ -n "$resolution_arg" ]; then
  case "$resolution_arg" in
    fixed_inline|worked_around|open) ;;
    *)
      echo "error: invalid --resolution '$resolution_arg' (must be one of: fixed_inline|worked_around|open)" >&2
      exit 1
      ;;
  esac
fi

# --- Validate --suggested-channel against the closed set when present ---
if [ -n "$suggested_channel_arg" ]; then
  case "$suggested_channel_arg" in
    fix_now|follow_up_task|agent_system) ;;
    *)
      echo "error: invalid --suggested-channel '$suggested_channel_arg' (must be one of: fix_now|follow_up_task|agent_system)" >&2
      exit 1
      ;;
  esac
fi

# --- Validate --dispatch-seq is a bare integer if given ---
if [ -n "$dispatch_seq_arg" ]; then
  if ! [[ "$dispatch_seq_arg" =~ ^[0-9]+$ ]]; then
    echo "error: --dispatch-seq must be a bare non-negative integer, got: $dispatch_seq_arg" >&2
    exit 1
  fi
fi

# --- Validate --task is a bare integer if given ---
if [ -n "$task_arg" ]; then
  if ! [[ "$task_arg" =~ ^[0-9]+$ ]]; then
    echo "error: --task must be a bare non-negative integer, got: $task_arg" >&2
    exit 1
  fi
fi

# --- Validate --cost-value / --cost-unit: both or neither ---
if [ -n "$cost_value_arg" ] && [ -z "$cost_unit_arg" ]; then
  echo "error: --cost-value was given without --cost-unit; both or neither are required" >&2
  exit 1
fi
if [ -z "$cost_value_arg" ] && [ -n "$cost_unit_arg" ]; then
  echo "error: --cost-unit was given without --cost-value; both or neither are required" >&2
  exit 1
fi
if [ -n "$cost_value_arg" ]; then
  if ! [[ "$cost_value_arg" =~ ^[0-9]+(\.[0-9]+)?$ ]]; then
    echo "error: --cost-value must be a non-negative number, got: $cost_value_arg" >&2
    exit 1
  fi
  case "$cost_unit_arg" in
    minutes|dispatches|gate_runs) ;;
    *)
      echo "error: invalid --cost-unit '$cost_unit_arg' (must be one of: minutes|dispatches|gate_runs)" >&2
      exit 1
      ;;
  esac
fi

# --- Validate --tags-json parses as a JSON object when present (fail loudly, write nothing) ---
if [ -n "$tags_json_arg" ]; then
  if ! echo "$tags_json_arg" | jq -e 'type == "object"' > /dev/null 2>&1; then
    echo "error: --tags-json is not valid JSON (or not a JSON object): $tags_json_arg" >&2
    exit 1
  fi
fi

# --- Validate --class leniently: warn to stderr and proceed when outside the seed enum. The
#     seed list below is a comment-only convenience copy -- context/formats/issue-log.md is the
#     authoritative source; keep the two in sync by hand. ---
# Seed enum (18 classes; context/formats/issue-log.md is authoritative):
#   design-record defect or ambiguity | gate collision | missing cheap verification tier |
#   vacuous or silent pass | tooling bug or gap | resource/OOM including misdiagnosis |
#   plan scope-hypothesis wrong | planned feature absent |
#   language or module-system gotcha | environment | cross-task ownership/territory |
#   stale deploy or source-store boundary | orchestration defect | stale workaround |
#   cost-forced exclusion or substituted verification | infrastructure/transport unavailable |
#   knowledge-capture gap | scope excursion
ISSUE_SEED_CLASSES=(
  "design-record defect or ambiguity"
  "gate collision"
  "missing cheap verification tier"
  "vacuous or silent pass"
  "tooling bug or gap"
  "resource/OOM including misdiagnosis"
  "plan scope-hypothesis wrong"
  "planned feature absent"
  "language or module-system gotcha"
  "environment"
  "cross-task ownership/territory"
  "stale deploy or source-store boundary"
  "orchestration defect"
  "stale workaround"
  "cost-forced exclusion or substituted verification"
  "infrastructure/transport unavailable"
  "knowledge-capture gap"
  "scope excursion"
)
# issue_fold_class() is the bash twin of orchestrate-conclusion-aggregate.sh's jq fold_class()
# def (SHARED FRAGILITY: a change to either requires a matching change to the other).
# Grouping/comparison-time normalization only -- lowercase, collapse hyphen/underscore/
# whitespace runs to a single space, trim leading/trailing space. This NEVER mutates what gets
# appended: the line this script writes below always carries the raw --class value the caller
# passed, verbatim. Folding is consulted only to decide which warning, if any, to print.
issue_fold_class() {
  local s="$1"
  s="${s,,}"
  s="$(printf '%s' "$s" | sed -E 's/[-_[:space:]]+/ /g')"
  s="${s# }"
  s="${s% }"
  printf '%s' "$s"
}

folded_class_arg="$(issue_fold_class "$class_arg")"
class_known="false"
canonical_match=""
for seed_class in "${ISSUE_SEED_CLASSES[@]}"; do
  if [ "$folded_class_arg" = "$(issue_fold_class "$seed_class")" ]; then
    class_known="true"
    canonical_match="$seed_class"
    break
  fi
done

if [ "$class_known" = "true" ]; then
  if [ "$class_arg" != "$canonical_match" ]; then
    echo "warning: --class '$class_arg' folds to the canonical seed spelling '$canonical_match'; recording the value you passed verbatim -- consider using '$canonical_match' going forward" >&2
  fi
else
  echo "warning: --class '$class_arg' is outside the 18-class seed enum (see context/formats/issue-log.md); recording it anyway -- class is deliberately open/extensible. See issue-log.md's \"Class Value Shape\" convention: class is a short noun phrase (roughly 2-5 words) naming a category of failure or success, never a narrated finding or a full sentence -- a finding or conclusion belongs in --what-happened, not in --class" >&2
fi

# Token-count style warning: a folded class above 6 whitespace-separated tokens is usually
# sentence-shaped rather than a short noun phrase (the longest legitimate seed gloss, "cost-
# forced exclusion or substituted verification", folds to 6 tokens). This is an ADDITIONAL,
# sharper signal layered on top of the outside-the-seed-enum warning above -- it never replaces
# it, it never refuses the call, and it fires even when the class is already known to be outside
# the seed enum (both warnings can print for the same entry).
class_token_count="$(printf '%s' "$folded_class_arg" | wc -w | tr -d '[:space:]')"
if [ "${class_token_count:-0}" -gt 6 ]; then
  echo "warning: --class '$class_arg' is $class_token_count tokens long, above the ~2-5-word style guideline (see issue-log.md's \"Class Value Shape\" convention); a long class value is often a narrated finding that belongs in --what-happened instead -- recording it anyway" >&2
fi

# --- Paths ---
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/common.sh"
# central-log-lib.sh is sourced defensively: a fixture or scratch tree that copies this script
# without its (newer) library dependency must degrade to a true no-op promotion, never crash --
# the same silent-no-op posture the library's own central_log_promote already guarantees for
# every OTHER failure mode (missing binary, unresolvable owning repo, ...). Never `set -e`-fatal
# on a missing file.
if [ -f "${SCRIPT_DIR}/lib/central-log-lib.sh" ]; then
  source "${SCRIPT_DIR}/lib/central-log-lib.sh"
else
  central_log_promote() { return 0; }
fi
PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"
. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 1
source "${SCRIPT_DIR}/lib/task-lookup-lib.sh"

# --- Resolve the task directory ---
if [ -n "$task_dir_arg" ]; then
  case "$task_dir_arg" in
    /*) TASK_DIR="$task_dir_arg" ;;
    *) TASK_DIR="$PROJECT_ROOT/$task_dir_arg" ;;
  esac
else
  STATE_FILE="$PROJECT_ROOT/specs/state.json"
  task_entry="$(task_lookup_entry "$task_arg" "$STATE_FILE")"
  if [ -z "$task_entry" ]; then
    echo "error: task $task_arg does not resolve to any entry in $STATE_FILE (active or archived)" >&2
    exit_refusal_aware
  fi
  project_name="$(echo "$task_entry" | jq -r '.project_name // empty')"
  if [ -z "$project_name" ]; then
    echo "error: task $task_arg's state.json entry has no project_name" >&2
    exit_refusal_aware
  fi
  task_dir_rel="$(task_lookup_dir "$task_arg" "$project_name" "$PROJECT_ROOT")"
  TASK_DIR="$PROJECT_ROOT/$task_dir_rel"
fi

if [ ! -d "$TASK_DIR" ]; then
  echo "error: resolved task directory does not exist: $TASK_DIR" >&2
  exit_refusal_aware
fi

ISSUES_FILE="$TASK_DIR/issues.jsonl"
LOCK_FILE="$TASK_DIR/.issues.lock"

# --- Generate entry_id and timestamp (mirrors events-append.sh's event_id construction) ---
timestamp_ms=$(date -u +%s%3N)
random6=$(tr -dc 'a-zA-Z0-9' < /dev/urandom 2>/dev/null | head -c 6 || true)
if [ -z "$random6" ] || [ "${#random6}" -lt 6 ]; then
  # Fallback if /dev/urandom is unavailable or too slow to yield 6 chars
  random6=$(printf '%06x' "$RANDOM$RANDOM" | tail -c 6)
fi
entry_id="iss_${timestamp_ms}_${random6}"
timestamp="$(common_timestamp_iso)"

# --- task_dir written to the entry is always repo-relative ---
case "$TASK_DIR" in
  "$PROJECT_ROOT"/*) task_dir_rel_out="${TASK_DIR#"$PROJECT_ROOT"/}" ;;
  *) task_dir_rel_out="$TASK_DIR" ;;
esac

cost_json='null'
if [ -n "$cost_value_arg" ]; then
  cost_json="$(jq -c -n --argjson value "$cost_value_arg" --arg unit "$cost_unit_arg" '{value: $value, unit: $unit}')"
fi

tags_arg="$tags_json_arg"
if [ -z "$tags_arg" ]; then
  tags_arg='{}'
fi

# --- Build exactly one line via jq -c -n (never string concatenation) ---
line=$(jq -c -n \
  --arg entry_id "$entry_id" \
  --arg timestamp "$timestamp" \
  --arg kind "$kind_arg" \
  --arg class "$class_arg" \
  --arg severity "$severity_arg" \
  --arg phase "$phase_arg" \
  --arg dispatch_seq "$dispatch_seq_arg" \
  --arg what_happened "$what_happened_arg" \
  --arg evidence_path "$evidence_path_arg" \
  --argjson estimated_cost "$cost_json" \
  --arg resolution "$resolution_arg" \
  --arg suggested_channel "$suggested_channel_arg" \
  --argjson tags "$tags_arg" \
  --arg task_dir "$task_dir_rel_out" \
  --arg session_id "$session_arg" \
  '{
    entry_id: $entry_id,
    timestamp: $timestamp,
    kind: $kind,
    class: $class,
    severity: $severity,
    phase: (if $phase == "" then null else $phase end),
    dispatch_seq: (if $dispatch_seq == "" then null else ($dispatch_seq | tonumber) end),
    what_happened: $what_happened,
    evidence_path: (if $evidence_path == "" then null else $evidence_path end),
    estimated_cost: $estimated_cost,
    resolution: (if $resolution == "" then null else $resolution end),
    suggested_channel: (if $suggested_channel == "" then null else $suggested_channel end),
    tags: $tags,
    task_dir: $task_dir,
    session_id: (if $session_id == "" then null else $session_id end)
  }')

# --- Append under flock, lazily creating issues.jsonl on first use ---
(
  flock -x 200
  printf '%s\n' "$line" >> "$ISSUES_FILE"
) 200> "$LOCK_FILE"

# --- Non-fatal promotion to the cross-repo central log (scripts/lib/central-log-lib.sh). This
#     is a second, best-effort append that can never change this script's own exit code or
#     stdout contract (stdout stays exactly the entry_id below). See
#     context/formats/issue-log.md's "Central Cross-Repo Log" section for the envelope and the
#     promotion filter (only kind == "issue" is promoted; a kind == "win" is not). ---
central_log_promote "issues.jsonl" "$line" || true

if [ -n "$unknown_arg" ]; then
  # Refusal mode: the stdout-is-the-entry_id contract is for success only. The documented
  # invocation form redirects both stdout and stderr, so this line is a direct-invocation
  # convenience only -- the entry appended above (the caller's own intended entry, non-
  # destructively preserved; see the refusal-mode block above) is what the caller actually
  # recovers.
  echo "error: issue-record.sh refused this invocation (unrecognized argument: $unknown_arg); recorded entry $entry_id (caller's own kind/class/severity/what-happened preserved where already parsed; see tags.issue_record_dropped_flag)" >&2
  exit 2
fi

echo "$entry_id"
exit 0
