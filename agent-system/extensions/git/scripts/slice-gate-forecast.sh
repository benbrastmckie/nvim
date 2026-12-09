#!/usr/bin/env bash
# slice-gate-forecast.sh - per-slice predicted gate-status forecast, a sibling to
# scripts/slice-series.sh and scripts/slice-greenness.sh (never a seventh subcommand of
# slice-series.sh: that script's own subcommand surface stays fixed at six and is not edited by
# this script's introduction). Answers, BEFORE any ref is built, the question STEP 5's
# post-build `slice-greenness.sh check` can only answer AFTER: "which of this proposal's slices
# would leave a declared project gate red?" -- derived from this repository's own declared
# `coupled_generated_surfaces` entries intersected with `verification_scope.project_gates[].
# input_corpus`, never from a hardcoded project-specific check.
#
# THIS SCRIPT NEVER CALLS: git push, git checkout, git switch, git merge, git rebase, git
# replay, gh, or glab. It reads the working tree's committed history only (`git diff
# --name-only` between two already-resolved refs) and never mutates anything.
#
# SUBCOMMANDS (exactly one today; any other argument, including none, is a named refusal)
# -------------------------------------------------------------------------------------
#   forecast <target> <work_ref> <document-path|->
#       For each slice declared in the given candidate document, derives its concrete assigned
#       diff paths by re-running the same glob-match idiom `slice-series.sh`'s own
#       `ss_check_assignment_and_globs` uses (`[[ "$p" == ${pattern} ]]`, unquoted RHS, `*`
#       crosses `/`) against `git diff --name-only <target> <work_ref>` and that slice's own
#       declared `paths`. For each declared `coupled_generated_surfaces` entry whose
#       `trigger_glob` matches at least one of a slice's assigned paths, and whose
#       `generated_paths` are not fully covered (exact-path membership) by that same
#       assigned-path set, each MISSING generated path is tested against every declared
#       `project_gates[].input_corpus` by repo-root-relative path-prefix match. A missing
#       generated path falling inside at least one gate's `input_corpus` names that gate
#       predicted RED for that slice. Takes the same candidate-document input shape
#       `slice-series.sh check` accepts: a positional path, or `-` for stdin.
#
# FAIL-OPEN POSTURE, ABSOLUTE
# ----------------------------
# No `.claude-extensions.json`, no `jq`, an absent/empty `coupled_generated_surfaces`, an
# absent/empty `project_gates`, or a malformed entry of either each produce a reported no-op --
# never a refusal, and never a nonzero exit that could stop `/slice`. In particular: when this
# repository declares NO `project_gates` at all, this script prints nothing and exits 0 --
# there is nothing to predict against, so silence is the correct report, not a degraded one.
# `closing_gate` is NEVER a subject of this script's prediction: it carries no `input_corpus` to
# narrow by, so it is out of scope here entirely (see commands/slice.md STEP 3's coarser
# declared-or-not statement for that field instead).
#
# USAGE
# -----
#   slice-gate-forecast.sh forecast <target> <work_ref> <document-path|->
#
# EXIT CODES
# ----------
#   0   success                     the forecast ran (including the fail-open no-op case above);
#                                    a RED prediction is still exit 0 -- this is a report, never
#                                    a gate, and must never stop /slice on its own
#   2   usage_error                 no subcommand, an unknown subcommand, a missing argument, or
#                                    an unrecognized flag
#  10   document_invalid            the candidate document is not a JSON object, or has no
#                                    `slices` array
#  11   document_unreadable         the candidate document path does not exist (or stdin could
#                                    not be read)
#
# OUTPUT (one line per declared slice, in document order; printed to stdout)
# ----------------------------------------------------------------------------
#   FORECAST <id>: RED <gate1>[,<gate2>...] -- trigger '<trigger_glob>' matched; missing
#                  generated path(s): <gp1>[, <gp2>...]
#   FORECAST <id>: GREEN (no predicted gate conflict against the declared project_gates)
# Nothing at all is printed when this repository declares no `project_gates` (the fail-open
# no-op case) -- there is no per-slice row to print when there is nothing to predict against.
#
# REFUSAL CONVENTION (mirrors slice-series.sh's own)
# -----------------------------------------------------------------------------------
#   REFUSED: slice-gate-forecast.sh: <reason>: <message>
# printed to stderr, followed by `exit <code>`.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh disable=SC1091
source "${SCRIPT_DIR}/lib/common.sh"
# shellcheck source=lib/verification-scope-lib.sh disable=SC1091
source "${SCRIPT_DIR}/lib/verification-scope-lib.sh"
# shellcheck source=lib/coupled-surface-lib.sh disable=SC1091
source "${SCRIPT_DIR}/lib/coupled-surface-lib.sh"

PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"
# shellcheck source=deploy-root-guard.sh disable=SC1091
. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 1
[ -n "${REPO_ROOT:-}" ] && PROJECT_ROOT="$REPO_ROOT"
cd "$PROJECT_ROOT" || exit 1

sgf_usage() {
  echo "Usage: $0 forecast <target> <work_ref> <document-path|->" >&2
  exit 2
}

sgf_refuse() {
  local code="$1" reason="$2" message="$3"
  echo "REFUSED: slice-gate-forecast.sh: ${reason}: ${message}" >&2
  exit "$code"
}

[ "${1:-}" = "forecast" ] || sgf_usage
shift
TARGET="${1:-}"
WORK_REF="${2:-}"
DOC_ARG="${3:-}"
[ -n "$TARGET" ] && [ -n "$WORK_REF" ] && [ -n "$DOC_ARG" ] || sgf_usage

# --- Declared project_gates, resolved BEFORE the candidate document is even read. This is what
# makes "no jq on PATH" fail open end-to-end (not merely for the declaration-reading functions
# in isolation): verification_scope_project_gates already degrades to empty output when jq is
# unavailable (its own underlying _vsl_load_scope_json checks `command -v jq`), so resolving it
# first means a jq-less environment exits 0 here, before ever reaching a document-parsing step
# that would otherwise hard-depend on jq the same way slice-series.sh/slice-greenness.sh already
# do for their own document validation. No declared project_gates means nothing to predict
# against either way: fail-open, absolute, silence, never a degraded report.
mapfile -t SGF_GATE_LINES < <(verification_scope_project_gates "$PROJECT_ROOT")
if [ "${#SGF_GATE_LINES[@]}" -eq 0 ]; then
  exit 0
fi

if [ "$DOC_ARG" = "-" ]; then
  SGF_DOC="$(cat)"
else
  if [ ! -f "$DOC_ARG" ]; then
    sgf_refuse 11 document_unreadable "candidate document path does not exist: ${DOC_ARG}"
  fi
  SGF_DOC="$(cat "$DOC_ARG")"
fi

if ! printf '%s' "$SGF_DOC" | jq -e 'type == "object"' >/dev/null 2>&1; then
  sgf_refuse 10 document_invalid "candidate document is not a JSON object"
fi
if ! printf '%s' "$SGF_DOC" | jq -e '(.slices // null) | type == "array"' >/dev/null 2>&1; then
  sgf_refuse 10 document_invalid "candidate document has no 'slices' array"
fi

# --- Declared coupled_generated_surfaces, read once for the whole run -------------------------
SGF_CGS_ENTRIES="$(_cgs_entries "$PROJECT_ROOT")"
SGF_CGS_COUNT="$(echo "$SGF_CGS_ENTRIES" | jq 'length' 2>/dev/null)"
case "$SGF_CGS_COUNT" in ''|*[!0-9]*) SGF_CGS_COUNT=0 ;; esac

# --- Diff paths, computed once for the whole run -----------------------------------------------
mapfile -d '' -t SGF_DIFF_PATHS < <(git diff --name-only -z "$TARGET" "$WORK_REF" 2>/dev/null)

# sgf_gate_names_for_path <generated_path> -- prints every declared gate's `name` whose
# `input_corpus` covers <generated_path> by repo-root-relative path-prefix match (exact match,
# or <generated_path> nested under a declared prefix directory). One name per line; prints
# nothing when no gate covers it. Always returns 0.
sgf_gate_names_for_path() {
  local gp="$1" gate_line gate_name corpus_json corpus_entry corpus_prefix
  for gate_line in "${SGF_GATE_LINES[@]}"; do
    gate_name="$(printf '%s' "$gate_line" | jq -r '.name // ""' 2>/dev/null)"
    [ -n "$gate_name" ] || continue
    corpus_json="$(printf '%s' "$gate_line" | jq -c '.input_corpus // []' 2>/dev/null)"
    while IFS= read -r corpus_entry; do
      [ -n "$corpus_entry" ] || continue
      # Normalize a trailing slash before building the prefix pattern, so a declared
      # "generated/" and a declared "generated" both cover "generated/status.typ" --
      # input_corpus's own doc comment ("repo-root-relative path prefix") does not pin one form.
      corpus_prefix="${corpus_entry%/}"
      case "$gp" in
        "$corpus_prefix" | "$corpus_prefix"/*)
          printf '%s\n' "$gate_name"
          break
          ;;
      esac
    done < <(printf '%s' "$corpus_json" | jq -r '.[]' 2>/dev/null)
  done
  return 0
}

SGF_SLICE_COUNT="$(printf '%s' "$SGF_DOC" | jq '.slices | length' 2>/dev/null)"
case "$SGF_SLICE_COUNT" in ''|*[!0-9]*) SGF_SLICE_COUNT=0 ;; esac

for ((si = 0; si < SGF_SLICE_COUNT; si++)); do
  slice_json="$(printf '%s' "$SGF_DOC" | jq -c ".slices[$si]" 2>/dev/null)"
  slice_id="$(printf '%s' "$slice_json" | jq -r '.id // ""' 2>/dev/null)"
  mapfile -t slice_patterns < <(printf '%s' "$slice_json" | jq -r '(.paths // [])[]' 2>/dev/null)

  # This slice's own concrete assigned diff paths -- re-running the same unquoted-glob idiom
  # ss_check_assignment_and_globs uses (slice-series.sh:384), never a copy of its refusal logic:
  # this script forecasts, it never refuses on path_in_two_slices/path_unassigned (that is
  # `check`'s own job, already run before this script is ever invoked).
  assigned_paths=()
  for p in "${SGF_DIFF_PATHS[@]}"; do
    [ -n "$p" ] || continue
    for pattern in "${slice_patterns[@]}"; do
      [ -n "$pattern" ] || continue
      # shellcheck disable=SC2053 # intentional unquoted RHS: shell glob match, not literal
      if [[ "$p" == $pattern ]]; then
        assigned_paths+=("$p")
        break
      fi
    done
  done

  predicted_gates=()
  notes=()
  if [ "$SGF_CGS_COUNT" -gt 0 ] && [ "${#assigned_paths[@]}" -gt 0 ]; then
    for ((ci = 0; ci < SGF_CGS_COUNT; ci++)); do
      cgs_entry="$(echo "$SGF_CGS_ENTRIES" | jq -c ".[$ci]" 2>/dev/null)"
      trigger_glob="$(echo "$cgs_entry" | jq -r '.trigger_glob' 2>/dev/null)"
      mapfile -t generated_paths < <(echo "$cgs_entry" | jq -r '.generated_paths[]' 2>/dev/null)

      trigger_matched=0
      for p in "${assigned_paths[@]}"; do
        # shellcheck disable=SC2053 # intentional unquoted RHS: shell glob match, not literal
        if [[ "$p" == $trigger_glob ]]; then
          trigger_matched=1
          break
        fi
      done
      [ "$trigger_matched" -eq 1 ] || continue

      missing=()
      for gp in "${generated_paths[@]}"; do
        gp_present=0
        for p in "${assigned_paths[@]}"; do
          if [ "$p" = "$gp" ]; then
            gp_present=1
            break
          fi
        done
        [ "$gp_present" -eq 0 ] && missing+=("$gp")
      done
      [ "${#missing[@]}" -gt 0 ] || continue

      mapped_missing=()
      entry_gates=()
      for gp in "${missing[@]}"; do
        mapfile -t gp_gates < <(sgf_gate_names_for_path "$gp")
        if [ "${#gp_gates[@]}" -gt 0 ]; then
          mapped_missing+=("$gp")
          entry_gates+=("${gp_gates[@]}")
        fi
      done
      [ "${#entry_gates[@]}" -gt 0 ] || continue

      # Dedup gate names for this entry before folding into the slice-wide set.
      mapfile -t entry_gates < <(printf '%s\n' "${entry_gates[@]}" | sort -u)
      predicted_gates+=("${entry_gates[@]}")
      missing_joined=""
      for gp in "${mapped_missing[@]}"; do
        if [ -z "$missing_joined" ]; then
          missing_joined="$gp"
        else
          missing_joined="${missing_joined}, ${gp}"
        fi
      done
      notes+=("trigger '${trigger_glob}' matched; missing generated path(s): ${missing_joined}")
    done
  fi

  if [ "${#predicted_gates[@]}" -gt 0 ]; then
    mapfile -t predicted_gates < <(printf '%s\n' "${predicted_gates[@]}" | sort -u)
    gate_list="$(IFS=,; echo "${predicted_gates[*]}")"
    note_text="${notes[0]}"
    for ((ni = 1; ni < ${#notes[@]}; ni++)); do
      note_text="${note_text}; ${notes[$ni]}"
    done
    echo "FORECAST ${slice_id}: RED ${gate_list} -- ${note_text}"
  else
    echo "FORECAST ${slice_id}: GREEN (no predicted gate conflict against the declared project_gates)"
  fi
done

exit 0
