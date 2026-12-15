#!/usr/bin/env bash
# backlog-prompt-filter.sh - The single shared implementation of the Corroboration Bar
# (context/patterns/backlog-reconciliation.md's "## The Corroboration Bar" section).
#
# Reads the NDJSON verdict document scripts/audit-task-proposals.sh emits on stdin (one JSON
# object per proposal, as a stream of top-level values -- the same shape that script's own
# `jq -c -n` invocation produces) and classifies every non-`genuinely-new` verdict into one of
# three strengths: Corroborated (prompts), Weakly corroborated (counted, never prompts), or
# Uncorroborated/Pass-2-only (counted; prompts only above PROMPT_SEMANTIC_THRESHOLD). See the
# pattern doc for the full rationale; this script implements that document's bar, it does not
# restate the rationale here.
#
# THIS SCRIPT NEVER MODIFIES WHAT THE MATCHER DETECTS. It is purely a downstream classifier over
# the matcher's own output, re-deriving `shared_paths` and the matched record's own declared
# scope size itself (via the SAME shared overlap predicate the matcher sources) because the
# matcher deliberately omits `shared_paths` on the closed side (see its own header: "open-side
# mechanical verdicts only"). This is NOT a rework of Pass 1's predicate -- it is a second,
# independent consumer of the identical library, exactly as the pattern doc's Non-Goals already
# sanction for every caller of `scripts/lib/file-scope-overlap.sh`.
#
# INPUT CONTRACT: each input object's `.proposal` MAY carry a `file_scope` array (the SAME array
# the caller already built to pass as `--file-scope`/into `--proposals-file`). When present, the
# full specificity-and-dilution test runs. When ABSENT, this script FAILS CLOSED: every
# mechanically-matched verdict (`mechanical_class` not `none`/`scope-blind`) is treated as
# Corroborated unconditionally, since the dilution/specificity test cannot safely run without
# knowing which of the record's declared paths the proposal actually shares. A caller that wants
# the narrower, less noisy prompt set must add `.proposal.file_scope` before piping into this
# script -- a one-line `jq` augmentation of a value the caller already has in hand.
#
# Usage:
#   audit-task-proposals.sh ... | backlog-prompt-filter.sh
#   cat verdicts.ndjson | backlog-prompt-filter.sh
#
#   REPO_ROOT=$(pwd) bash agent-system/extensions/core/scripts/backlog-prompt-filter.sh
#       (source-store invocation override -- same convention as audit-task-proposals.sh;
#       required because .claude/scripts/backlog-prompt-filter.sh does not exist until a
#       deploy runs)
#
# Output: one compact JSON object per input proposal, to stdout:
#   {
#     "proposal": { ...passthrough of the input object's own "proposal" field... },
#     "prompt_worthy_verdicts": [ ...verdicts classified Corroborated or promoted-Uncorroborated,
#                                  each the ORIGINAL verdict object unmodified (so a
#                                  "covered-by-closed" verdict's discharging_artifact survives) ],
#     "counts": {"corroborated": N, "weakly_corroborated": N, "uncorroborated": N},
#     "prompt": true|false   -- convenience: prompt_worthy_verdicts is non-empty
#   }
#
# FAIL-CLOSED CONTRACT (Outcome 3's own task list): a malformed/empty verdict document, or an
# unreadable required state file, must never silently produce an empty prompt set. On any such
# failure this script exits 2 and emits NOTHING to stdout; a caller MUST treat a non-zero exit
# as "do not trust this filter's narrowing -- fall back to the pre-existing behavior of treating
# every non-`genuinely-new`, non-`scope-blind` verdict as prompt-worthy" rather than silently
# skipping the confirmation prompt.
#
# The three named constants below are overridable by environment variable, mirroring
# scripts/audit-task-proposals.sh's own SEMANTIC_THRESHOLD convention -- see
# records/bar-calibration.md (specs/492_corroboration_gated_backlog_prompt/) for how each
# default was measured against the live corpus.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
[[ -n "${REPO_ROOT:-}" ]] || . "$SCRIPT_DIR/deploy-root-guard.sh" || exit 1
PROJECT_ROOT="${REPO_ROOT:-$(cd "$SCRIPT_DIR/../.." && pwd)}"

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: backlog-prompt-filter.sh: jq is required and is not on PATH" >&2
  exit 1
fi

# Fail CLOSED if the shared overlap-predicate lib is unsourceable -- never fall back to an
# inline copy. Same posture as audit-task-proposals.sh's identical guard.
if ! . "${SCRIPT_DIR}/lib/file-scope-overlap.sh" 2>/dev/null; then
  echo "ERROR: backlog-prompt-filter.sh: could not source ${SCRIPT_DIR}/lib/file-scope-overlap.sh" >&2
  echo "  Source-store copy: agent-system/extensions/core/scripts/lib/file-scope-overlap.sh" >&2
  exit 1
fi

STATE_FILE="$PROJECT_ROOT/specs/state.json"
ARCHIVE_FILE="$PROJECT_ROOT/specs/archive/state.json"
STATE_FILE_OVERRIDE=""
ARCHIVE_FILE_OVERRIDE=""

usage() {
  cat >&2 <<'USAGE'
Usage:
  audit-task-proposals.sh ... | backlog-prompt-filter.sh [--state-file FILE] [--archive-file FILE]
  cat verdicts.ndjson | backlog-prompt-filter.sh
USAGE
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --state-file)
      [[ $# -ge 2 ]] || { echo "ERROR: --state-file requires a value" >&2; exit 1; }
      STATE_FILE_OVERRIDE="$2"; shift 2 ;;
    --archive-file)
      [[ $# -ge 2 ]] || { echo "ERROR: --archive-file requires a value" >&2; exit 1; }
      ARCHIVE_FILE_OVERRIDE="$2"; shift 2 ;;
    -h|--help)
      usage; exit 0 ;;
    *)
      echo "ERROR: unrecognized argument: $1" >&2
      usage
      exit 1 ;;
  esac
done

[[ -n "$STATE_FILE_OVERRIDE" ]] && STATE_FILE="$STATE_FILE_OVERRIDE"
[[ -n "$ARCHIVE_FILE_OVERRIDE" ]] && ARCHIVE_FILE="$ARCHIVE_FILE_OVERRIDE"

# --- Measured constants (records/bar-calibration.md), overridable by environment variable. ---
DILUTION_MIN_RATIO="${DILUTION_MIN_RATIO:-0.13}"
CATCHALL_PATH_FREQ_THRESHOLD="${CATCHALL_PATH_FREQ_THRESHOLD:-0.10}"
PROMPT_SEMANTIC_THRESHOLD="${PROMPT_SEMANTIC_THRESHOLD:-0.6}"

for _v in "$DILUTION_MIN_RATIO" "$CATCHALL_PATH_FREQ_THRESHOLD" "$PROMPT_SEMANTIC_THRESHOLD"; do
  if ! [[ "$_v" =~ ^[0-9]*\.?[0-9]+$ ]]; then
    echo "ERROR: backlog-prompt-filter.sh: constant override must be a decimal number, got: $_v" >&2
    exit 1
  fi
done

# --- Read stdin: a stream of top-level JSON values (NDJSON-shaped), slurped into an array. ---
RAW_INPUT="$(cat)"
if [[ -z "${RAW_INPUT// /}" ]]; then
  echo "ERROR: backlog-prompt-filter.sh: empty input -- fail CLOSED (treat all callers' verdicts as prompt-worthy)" >&2
  exit 2
fi
if ! PROPOSALS_DOC="$(printf '%s' "$RAW_INPUT" | jq -cs '.' 2>&1)"; then
  echo "ERROR: backlog-prompt-filter.sh: input is not valid JSON -- fail CLOSED: $PROPOSALS_DOC" >&2
  exit 2
fi

# --- Read the corpus sources (for matched-record scope-size lookup and the corpus-wide
# exact-path frequency table). Fail LOUDLY (exit 2) on an unreadable required state file; an
# absent archive file is tolerated (not every repo has accrued archived history yet). ---
if [[ ! -r "$STATE_FILE" ]]; then
  echo "ERROR: backlog-prompt-filter.sh: cannot read required state file: $STATE_FILE -- fail CLOSED" >&2
  exit 2
fi
if ! LIVE_DOC="$(jq -c '.' "$STATE_FILE" 2>&1)"; then
  echo "ERROR: backlog-prompt-filter.sh: $STATE_FILE is not valid JSON -- fail CLOSED: $LIVE_DOC" >&2
  exit 2
fi
if [[ -r "$ARCHIVE_FILE" ]]; then
  if ! ARCHIVE_DOC="$(jq -c '.' "$ARCHIVE_FILE" 2>&1)"; then
    echo "ERROR: backlog-prompt-filter.sh: $ARCHIVE_FILE is not valid JSON -- fail CLOSED: $ARCHIVE_DOC" >&2
    exit 2
  fi
else
  ARCHIVE_DOC='{}'
fi

read -r -d '' JQ_PROGRAM_BODY <<'JQPROG'
# --- covered/all_covered/mech_class/shared_paths: IDENTICAL formulas to
# scripts/audit-task-proposals.sh's own defs of the same name, built atop the spliced `norm`
# from FILE_SCOPE_OVERLAP_JQ_DEFS -- this is a second, independent consumer of the same shared
# predicate, not a rework of it (backlog-reconciliation.md's Non-Goals). Re-derived here (rather
# than sourced from the matcher) because the matcher is a standalone executable, not a sourceable
# library, and this task's territory excludes editing it to export these defs.
def covered($p; $scope):
  ($scope // []) as $s | ($p | norm) as $np |
  ([$s[] | (. | norm) as $ns | select($np == $ns or ($np | startswith($ns + "/")))] | length) > 0;

def all_covered($pscope; $rscope):
  ($pscope // []) as $ps |
  ([$ps[] | select(covered(.; $rscope) | not)] | length) == 0;

def mech_class($pscope; $rscope):
  if (($rscope // []) | length) == 0 then "scope-blind"
  elif (($pscope // []) | length) == 0 then "none"
  else
    (all_covered($pscope; $rscope)) as $p_sub |
    (all_covered($rscope; $pscope)) as $r_sub |
    if ($p_sub and $r_sub) then "exact"
    elif $p_sub then "subset"
    elif $r_sub then "superset"
    else
      ((([scopes_overlap_first($pscope; $rscope)] | first) // null) != null) as $ov |
      if $ov then "overlap" else "none" end
    end
  end;

def shared_paths($pscope; $rscope):
  ($pscope // []) as $ps | ($rscope // []) as $rs |
  ([$ps[] | select(covered(.; $rs))] + [$rs[] | select(covered(.; $ps))]) | unique;

# --- specific_pairs($pscope; $rscope; $catchall_set): the EXACT-match pairs between the two
# scopes, excluding any measured catch-all path. A directory-prefix/ancestor pair (one side's
# declared entry is a strict ancestor of the other's, never an exact match) is deliberately
# EXCLUDED here regardless of whether either side literally ends in "/" -- a bare trailing slash
# is not what makes a match weak; being used as an ANCESTOR BOUND rather than an exact file
# identity is. This is why specificity is computed over pairs directly rather than by inspecting
# shared_paths()'s own output: that function returns each side's CONCRETE covered path (never the
# ancestor entry that covered it), so a directory-prefix match and an exact match are
# indistinguishable from its output alone. ---
def specific_pairs($pscope; $rscope; $catchall_set):
  ($pscope // []) as $ps | ($rscope // []) as $rs |
  [ $ps[] as $pa | $rs[] as $rb |
    ($pa | norm) as $na | ($rb | norm) as $nb |
    select($na == $nb) |
    select($catchall_set | index($na) == null) |
    $na
  ] | unique;

def record_scope_of($pn; $index):
  $index[$pn | tostring] // null;

def classify_one($v; $pscope; $index; $catchall_set; $dilution_min; $prompt_sem_threshold):
  ($v.verdict) as $verdict |
  if $verdict == "genuinely-new" then
    {strength: null, verdict: $v}
  else
    ($v.mechanical_class // "none") as $mc |
    ($v.semantic_score // 0) as $sem |
    (record_scope_of($v.project_number; $index)) as $rscope |
    if ($mc == "none" or $mc == "scope-blind") then
      if $sem >= $prompt_sem_threshold then
        {strength: "corroborated", verdict: $v}
      else
        {strength: "uncorroborated", verdict: $v}
      end
    elif $pscope == null then
      # FAIL-CLOSED: caller did not supply the proposal's own file_scope, so the
      # specificity/dilution test cannot run. Treat any real mechanical match as Corroborated
      # unconditionally rather than risk silently losing a real duplicate.
      {strength: "corroborated", verdict: $v}
    else
      (shared_paths($pscope; $rscope)) as $shared |
      ($shared | length) as $shared_count |
      (($rscope // []) | length) as $rscope_size |
      ( specific_pairs($pscope; $rscope; $catchall_set) | length ) as $specific_count |
      ( if $rscope_size > 0 then ($shared_count / $rscope_size) else 0 end ) as $ratio |
      if ($specific_count > 0 and $ratio >= $dilution_min) then
        {strength: "corroborated", verdict: ($v + {shared_paths: $shared})}
      else
        {strength: "weakly_corroborated", verdict: ($v + {shared_paths: $shared})}
      end
    end
  end;

def classify_proposal($entry; $index; $catchall_set; $dilution_min; $prompt_sem_threshold):
  ($entry.proposal.file_scope // null) as $pscope |
  ([ ($entry.verdicts // [])[] | classify_one(.; $pscope; $index; $catchall_set; $dilution_min; $prompt_sem_threshold) ]) as $classified |
  ( [$classified[] | select(.strength == "corroborated") | .verdict] ) as $prompt_worthy |
  ( [$classified[] | select(.strength == "weakly_corroborated")] | length ) as $weak_n |
  ( [$classified[] | select(.strength == "uncorroborated")] | length ) as $unc_n |
  {
    proposal: $entry.proposal,
    prompt_worthy_verdicts: $prompt_worthy,
    counts: {corroborated: ($prompt_worthy | length), weakly_corroborated: $weak_n, uncorroborated: $unc_n},
    prompt: (($prompt_worthy | length) > 0)
  };

# --- Build the exact-path corpus-wide frequency table and the matched-record scope-size index
# from the SAME corpus union audit-task-proposals.sh reads: EVERY `active_projects` entry
# (open AND completed-but-not-yet-archived -- a completed task sits in the live file for a
# window before an archival pass moves it, per backlog-reconciliation.md's Inputs section) plus
# every archive array. Unlike the matcher's own `full_corpus`, this index does not need to
# distinguish open vs. closed (it is used only for scope-size lookup and frequency counting,
# never for verdict-side labeling), so the live file's entries are taken in full rather than
# split into open_corpus/closed_live_corpus. ---
def all_corpus_records($live; $archive):
  (($live.active_projects // []))
  + (($archive.completed_projects // []) + ($archive.archived_projects // []) + ($archive.abandoned_projects // []));

def scope_index($records):
  reduce $records[] as $r ({}; . + {($r.project_number | tostring): ($r.file_scope // [])});

def catchall_set($records; $freq_threshold):
  ([$records[] | select((.file_scope // []) | length > 0)]) as $scoped |
  ($scoped | length) as $total |
  if $total == 0 then []
  else
    ( [$scoped[] | (.file_scope // [])[] | select(endswith("/") | not) | norm] ) as $all_paths |
    ( $all_paths | unique ) as $distinct |
    [ $distinct[] as $path |
      ( [$scoped[] | select((.file_scope // [])[] as $f | ($f | norm) == $path)] | length ) as $cnt |
      select(($cnt / $total) >= $freq_threshold) | $path
    ]
  end;

($live_arr[0]) as $live_doc |
($archive_arr[0]) as $archive_doc |
all_corpus_records($live_doc; $archive_doc) as $records |
scope_index($records) as $index |
catchall_set($records; $catchall_freq) as $catchall_set |
$proposals_arr[0][] as $entry |
classify_proposal($entry; $index; $catchall_set; $dilution_min; $prompt_sem_threshold)
JQPROG

RESULT="$(jq -c -n \
  --slurpfile proposals_arr <(printf '%s' "$PROPOSALS_DOC") \
  --slurpfile live_arr <(printf '%s' "$LIVE_DOC") \
  --slurpfile archive_arr <(printf '%s' "$ARCHIVE_DOC") \
  --argjson dilution_min "$DILUTION_MIN_RATIO" \
  --argjson catchall_freq "$CATCHALL_PATH_FREQ_THRESHOLD" \
  --argjson prompt_sem_threshold "$PROMPT_SEMANTIC_THRESHOLD" \
  "$FILE_SCOPE_OVERLAP_JQ_DEFS"'
'"$JQ_PROGRAM_BODY" 2>&1)"
JQ_RC=$?

if [[ $JQ_RC -ne 0 ]]; then
  echo "ERROR: backlog-prompt-filter.sh: internal jq error -- fail CLOSED: $RESULT" >&2
  exit 2
fi

printf '%s\n' "$RESULT"
exit 0
