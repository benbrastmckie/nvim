#!/usr/bin/env bash
# slice-greenness.sh - repo-agnostic per-slice greenness facility, a sibling to
# scripts/slice-series.sh (never a sixth subcommand of that script: its own header states its
# subcommand set is "exactly five; any other argument, including none, is a named refusal", and
# its own test suite asserts both the no-subcommand and unknown-subcommand refusals). Answers the
# question a slice gate must answer when its baseline is not green and will not be: "does this
# slice break anything that was not already broken?" -- for ANY consuming repository, driven by
# the series JSON scripts/slice-series.sh already produces and by that repository's own declared
# `verification_scope.closing_gate` command, never by a hardcoded project-specific test/diagnose
# pair.
#
# THIS SCRIPT NEVER CALLS: git push, git checkout, git switch, git merge, git rebase, git
# replay, gh, or glab. It never touches HEAD, the shared index, or the primary working tree --
# every capture happens inside its own ephemeral `git worktree add --detach` scratch tree, torn
# down on every exit path.
#
# SUBCOMMANDS (exactly one today; any other argument, including none, is a named refusal)
# -------------------------------------------------------------------------------------
#   check [--only <id>] [--refresh] <document-path|->
#       Classifies every slice in the given series document (or, with `--only <id>`, just that
#       one slice) as known-baseline, new-regression, or undeclared cross-slice dependency,
#       relative to a reference capture of the repository's own declared `closing_gate` command
#       taken once per distinct commit the series needs (never once globally, and never
#       per-slice -- see "MEMOIZATION MODEL" below). `--refresh` forces a fresh capture for every
#       distinct commit, bypassing the durable cache. Takes the same candidate-document input
#       shape `slice-series.sh` accepts: a positional path, or `-` for stdin -- so a
#       not-yet-persisted proposal can be checked without a durable write.
#
# MEMOIZATION MODEL
# ------------------
# A dependent slice's base is a sibling slice's own built commit, not always the series' target
# -- so a single global target-only baseline would misattribute the sibling's own accepted
# changes to its dependent. The reference command is instead captured once per DISTINCT COMMIT
# appearing anywhere in the series (as a slice's own built `commit` or as a `base_commit`),
# memoized in a durable, commit-sha-keyed cache so a rebuild-due re-check never re-pays a still-
# valid sibling base's capture. This is the minimum correct cost for a topology where each
# slice's effective tree genuinely differs -- the one-global-baseline alternative is not
# cheaper, it is wrong.
#
# THE SKIPPED-NO-COMMAND REPORT -- A DELIBERATE DIVERGENCE
# ----------------------------------------------------------
# A repository that declares no `verification_scope.closing_gate` gets an explicit, named
# skipped report and a RESERVED, NON-ZERO, NON-REFUSAL exit code -- never a default to
# `verify-deploy.sh`, never a guessed project command, and never a silent empty-findings pass
# that would read as green. This is the deliberate divergence from this field's one other
# consumer (`scripts/orchestrate-batch-gate.sh`'s shared gate battery), which DOES default to
# `verify-deploy.sh` on absence -- correct there because that default verifies this agent
# system's OWN deploy tree, which is always present; it would be a false green here, where
# absence means "this consuming repository's own code was never checked at all."
#
# USAGE
# -----
#   slice-greenness.sh check [--only <id>] [--refresh] <document-path|->
#
# EXIT CODES
# ----------
#   0   success                     clean run: every slice (or the one named by --only) carries
#                                    only known-baseline findings
#   2   usage_error                 no subcommand, an unknown subcommand, a missing document
#                                    argument, or an unrecognized flag
#  10   document_invalid            the candidate document is not a JSON object, or has no
#                                    `slices` array
#  11   document_unreadable         the candidate document path does not exist (or stdin could
#                                    not be read)
#  12   only_id_unknown              `--only <id>` named an id not declared in the given document
#  20   no_closing_gate              this repository declares no `verification_scope.closing_gate`
#                                    (or it is malformed/non-string) -- a SKIPPED report, never a
#                                    green result. Reserved and distinct from 0.
#
# REFUSAL CONVENTION (mirrors slice-series.sh's own)
# -----------------------------------------------------------------------------------
#   REFUSED: slice-greenness.sh: <reason>: <message>
# printed to stderr, followed by `exit <code>`. Every resolver below is called as a plain
# statement, never wrapped in "$(...)" -- exit inside a command-substitution subshell would
# only terminate that subshell, silently losing the refusal's exit code.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh disable=SC1091
source "${SCRIPT_DIR}/lib/common.sh"
# shellcheck source=lib/verification-scope-lib.sh disable=SC1091
source "${SCRIPT_DIR}/lib/verification-scope-lib.sh"
# shellcheck source=lib/deploy-baseline-lib.sh disable=SC1091
source "${SCRIPT_DIR}/lib/deploy-baseline-lib.sh"

PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"
# shellcheck source=deploy-root-guard.sh disable=SC1091
. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 1
[ -n "${REPO_ROOT:-}" ] && PROJECT_ROOT="$REPO_ROOT"
cd "$PROJECT_ROOT" || exit 1

sg_usage() {
  echo "Usage: $0 check [--only <id>] [--refresh] <document-path|->" >&2
  exit 2
}

# sg_refuse <exit_code> <reason> <message> -- the one refusal path every check below uses. Never
# call this inside "$(...)"; see the header note above.
sg_refuse() {
  local code="$1" reason="$2" message="$3"
  echo "REFUSED: slice-greenness.sh: ${reason}: ${message}" >&2
  exit "$code"
}

SG_DOC=""
# SG_CAPTURE_FINDINGS -- sha -> captured findings text, populated by sg_capture_commit and
# consumed by the classification step. Declared once, globally, associative (bash 4+; this
# codebase already requires bash 4+ elsewhere for the same reason).
declare -A SG_CAPTURE_FINDINGS=()

# sg_load_document <path|-> -- sets SG_DOC to the document's raw JSON text, or refuses. Accepts
# the same series-document shape slice-series.sh produces; the only hard requirement here is a
# `slices` array (this script needs no target/work_ref/bar/not_landing to classify findings).
sg_load_document() {
  local path="$1"
  if [ "$path" = "-" ]; then
    SG_DOC="$(cat)"
  else
    if [ ! -f "$path" ]; then
      sg_refuse 11 document_unreadable "no such file: ${path}"
    fi
    SG_DOC="$(cat "$path")"
  fi
  if ! printf '%s' "$SG_DOC" | jq -e 'type == "object"' >/dev/null 2>&1; then
    sg_refuse 10 document_invalid "candidate document is not a JSON object"
  fi
  if ! printf '%s' "$SG_DOC" | jq -e '(.slices // null) | type == "array"' >/dev/null 2>&1; then
    sg_refuse 10 document_invalid "candidate document has no 'slices' array"
  fi
}

# sg_print_skipped_report <declared_point> -- the explicit, named, NEVER-A-GREEN skipped report.
# See the header's "THE SKIPPED-NO-COMMAND REPORT" section for the full rationale.
sg_print_skipped_report() {
  cat <<EOF
SLICE-GREENNESS: skipped -- no verification_scope.closing_gate declared
  declaration point: ${PROJECT_ROOT}/.claude-extensions.json ('.verification_scope.closing_gate')
  No per-slice greenness verdict was produced for this series. THIS IS NOT A GREEN RESULT: it
  means this repository has not declared a command this facility can run to check a slice, not
  that every slice is clean. Declare 'verification_scope.closing_gate' to enable this check.
EOF
}

# SLICE_GREENNESS_CAPTURE_TIMEOUT_SEC: default 900 (15 minutes), env-overridable. Derivation:
# the record motivating this facility clocked a representative project test-suite reference
# capture at 2m08s under a 900s timeout; 15 minutes leaves roughly 7x headroom for a heavier
# declared command while still keeping a single capture's worst case bounded and known. A
# runaway declared command surfaces as a loud, named [SLICE-GREENNESS-TIMEOUT] finding instead
# of unbounded wall clock or a false green -- modelled on orchestrate-batch-gate.sh's own
# BATCH_GATE_BATTERY_TIMEOUT_SEC / [CLOSE-BATTERY-TIMEOUT] pair.
SLICE_GREENNESS_CAPTURE_TIMEOUT_SEC="${SLICE_GREENNESS_CAPTURE_TIMEOUT_SEC:-900}"

# SG_SCRATCH_REGISTRY -- a plain FILE (never an in-memory array) listing every scratch parent
# directory (each holding exactly one ephemeral worktree) created during this invocation, one
# per line, torn down by sg_cleanup_worktrees on every exit path via a single EXIT trap
# registered once below. A file, not a bash array, because sg_run_capture_in_worktree is always
# invoked through a `$(...)` command substitution (sg_capture_commit's own `findings=$(...)`),
# which bash always runs in a SUBSHELL -- an array append there would never be visible back in
# this (the main) shell, silently defeating the trap's own bookkeeping. Appending a line to a
# file, by contrast, is a real filesystem write visible everywhere. Each entry is also cleaned
# inline as soon as its own capture finishes (belt-and-suspenders); this registry exists for the
# refusal/interrupt paths that never reach that point.
SG_SCRATCH_REGISTRY="$(mktemp)"

sg_cleanup_worktrees() {
  local parent
  if [ -f "$SG_SCRATCH_REGISTRY" ]; then
    while IFS= read -r parent; do
      [ -n "$parent" ] || continue
      if [ -d "${parent}/wt" ]; then
        git worktree remove --force "${parent}/wt" >/dev/null 2>&1
      fi
      rm -rf "$parent" 2>/dev/null
    done < "$SG_SCRATCH_REGISTRY"
    rm -f "$SG_SCRATCH_REGISTRY" 2>/dev/null
  fi
  git worktree prune >/dev/null 2>&1
}
trap sg_cleanup_worktrees EXIT

# sg_cache_path <series_id> <sha> -- echoes the durable cache file path for one distinct commit.
# specs/.orchestration/ is already gitignored (directory-class coverage via
# scripts/lib/runtime-file-patterns.sh, confirmed at this facility's own plan-authoring time via
# `git check-ignore`) -- no new runtime-file-pattern class member is needed here.
sg_cache_path() {
  local series_id="$1" sha="$2"
  printf '%s/specs/.orchestration/slices/%s/greenness/%s.findings\n' "$PROJECT_ROOT" "$series_id" "$sha"
}

# sg_run_capture_in_worktree <sha> <command> -- materializes <sha> into a fresh, detached
# ephemeral worktree (never the primary working tree, never HEAD, never the shared index) under
# a `mktemp -d` scratch parent outside the repository tree, runs <command> there via Phase 1's
# deploy_baseline_command_snapshot (sourced fresh inside a `timeout`-bounded child shell, since
# the bound must wrap the declared command's own execution, not just this function's bash-level
# bookkeeping), and tears the worktree down immediately on return. On a bound timeout (rc 124),
# synthesizes one identifier-free `[SLICE-GREENNESS-TIMEOUT]` finding naming the bound, modelled
# on orchestrate-batch-gate.sh's own `[CLOSE-BATTERY-TIMEOUT]` pattern -- never unbounded wall
# clock, never a false green.
sg_run_capture_in_worktree() {
  local sha="$1" cmd="$2"
  local parent wt
  parent="$(mktemp -d)"
  wt="${parent}/wt"
  printf '%s\n' "$parent" >> "$SG_SCRATCH_REGISTRY"

  if ! git worktree add --detach "$wt" "$sha" >/dev/null 2>&1; then
    echo "FINDING gate0 [CLOSING-GATE-UNUSABLE] could not materialize an ephemeral worktree for commit ${sha}"
    rm -rf "$parent" 2>/dev/null
    return 0
  fi

  local rc=0
  local out
  # shellcheck disable=SC2016  # the single-quoted bash -c body is deliberate: it must NOT
  # expand $1/$2/$3 in THIS (outer) shell's quoting context -- they are the CHILD shell's own
  # positional parameters, substituted only after bash -c starts the child. Mirrors
  # orchestrate-batch-gate.sh's own _bgbs_out disable for the identical shape.
  out="$(timeout "$SLICE_GREENNESS_CAPTURE_TIMEOUT_SEC" bash -c '
    source "$1"
    deploy_baseline_command_snapshot "$2" "$3"
  ' _ "${SCRIPT_DIR}/lib/deploy-baseline-lib.sh" "$cmd" "$wt" 2>/dev/null)" || rc=$?

  git worktree remove --force "$wt" >/dev/null 2>&1
  rm -rf "$parent" 2>/dev/null

  if [ "$rc" -eq 124 ]; then
    echo "FINDING gate0 [SLICE-GREENNESS-TIMEOUT] capture for commit ${sha} exceeded SLICE_GREENNESS_CAPTURE_TIMEOUT_SEC=${SLICE_GREENNESS_CAPTURE_TIMEOUT_SEC}s and was terminated"
  else
    printf '%s\n' "$out"
  fi
  return 0
}

# sg_capture_commit <sha> <command> <series_id> <refresh> -- the memoized capture: consults the
# durable, commit-sha-keyed cache first (unless <refresh> is "true"), treating a cache entry
# recording a DIFFERENT command string as a miss rather than a hit (a sha pins the tree exactly,
# but not the declared command itself -- see sg_cache_path's header note and this file's own
# "MEMOIZATION MODEL" section). On a miss, captures via sg_run_capture_in_worktree and writes the
# cache. Always prints one "SLICE-GREENNESS: capture ..." summary line to stdout (so the
# memoization is visible to an operator, never implicit), then the findings themselves,
# `sort -u`'d, one per line.
sg_capture_commit() {
  local sha="$1" cmd="$2" series_id="$3" refresh="$4"
  local cache_file cached="no" findings=""
  cache_file="$(sg_cache_path "$series_id" "$sha")"

  if [ "$refresh" != "true" ] && [ -f "$cache_file" ]; then
    local cached_cmd
    cached_cmd="$(jq -r '.command // ""' "$cache_file" 2>/dev/null)"
    if [ "$cached_cmd" = "$cmd" ]; then
      findings="$(jq -r '(.findings // [])[]?' "$cache_file" 2>/dev/null)"
      cached="yes"
    fi
  fi

  if [ "$cached" = "no" ]; then
    findings="$(sg_run_capture_in_worktree "$sha" "$cmd")"
    findings="$(printf '%s\n' "$findings" | sort -u)"
    mkdir -p "$(dirname "$cache_file")" 2>/dev/null
    local findings_json
    findings_json="$(printf '%s\n' "$findings" | jq -R -s 'split("\n") | map(select(length > 0))' 2>/dev/null)"
    [ -n "$findings_json" ] || findings_json='[]'
    jq -n --arg command "$cmd" --argjson findings "$findings_json" \
      '{command: $command, findings: $findings}' > "$cache_file" 2>/dev/null
  fi

  local count=0
  [ -n "$findings" ] && count="$(printf '%s\n' "$findings" | grep -c '^FINDING ' || true)"
  echo "SLICE-GREENNESS: capture sha=${sha} cached=${cached} findings=${count}"
  # shellcheck disable=SC2034  # consumed by the three-way classification step added in the
  # next phase of this facility's own build-out (deploy_baseline_new_findings reads this map by
  # sha); this phase's own contract ends at capture and memoization.
  SG_CAPTURE_FINDINGS["$sha"]="$findings"
  return 0
}

# sg_cmd_check <document-path|-> <only_id> <refresh> -- the one implemented subcommand.
sg_cmd_check() {
  local doc_path="$1" only_id="$2" refresh="$3"
  sg_load_document "$doc_path"

  if [ -n "$only_id" ]; then
    if ! printf '%s' "$SG_DOC" | jq -e --arg id "$only_id" 'any(.slices[]?; .id == $id)' >/dev/null 2>&1; then
      sg_refuse 12 only_id_unknown "slice id '${only_id}' is not declared in the given document"
    fi
  fi

  local closing_gate_cmd
  closing_gate_cmd="$(verification_scope_closing_gate "$PROJECT_ROOT")"
  if [ -z "$closing_gate_cmd" ]; then
    sg_print_skipped_report
    exit 20
  fi

  local series_id
  series_id="$(printf '%s' "$SG_DOC" | jq -r '.series_id // "unknown"')"

  # Slices this invocation processes: every declared slice, or just the one --only named.
  local -a slice_ids
  if [ -n "$only_id" ]; then
    slice_ids=("$only_id")
  else
    mapfile -d '' -t slice_ids < <(printf '%s' "$SG_DOC" | jq -j '.slices[].id | . + "\u0000"')
  fi

  # Report `unbuilt` slices up front -- never a silent skip -- and collect each processed
  # slice's own `commit` (when built) and `base_commit` (when declared).
  local -a wanted_commits=()
  local sid scommit sbase
  for sid in "${slice_ids[@]}"; do
    [ -n "$sid" ] || continue
    scommit="$(printf '%s' "$SG_DOC" | jq -r --arg id "$sid" '.slices[] | select(.id == $id) | .commit // ""')"
    sbase="$(printf '%s' "$SG_DOC" | jq -r --arg id "$sid" '.slices[] | select(.id == $id) | .base_commit // ""')"
    if [ -z "$scommit" ]; then
      echo "SLICE-GREENNESS: slice ${sid} unbuilt (no commit recorded) -- no capture, no verdict"
    else
      wanted_commits+=("$scommit")
    fi
    [ -n "$sbase" ] && wanted_commits+=("$sbase")
  done

  # Distinct-commit enumeration: de-duplicated, stable (sha-sorted) order -- the union of every
  # processed slice's own built commit and base_commit. See this file's header's "MEMOIZATION
  # MODEL" section for why this is captured once per distinct commit, never once globally and
  # never once per slice.
  local -a distinct_commits=()
  if [ "${#wanted_commits[@]}" -gt 0 ]; then
    mapfile -t distinct_commits < <(printf '%s\n' "${wanted_commits[@]}" | sort -u)
  fi

  local sha
  for sha in "${distinct_commits[@]}"; do
    [ -n "$sha" ] || continue
    sg_capture_commit "$sha" "$closing_gate_cmd" "$series_id" "$refresh"
  done

  # The three-way classification against each processed slice's own captures lands in the next
  # phase of this facility's own build-out; this phase's own contract is the capture and its
  # memoization, exercised and asserted by this phase's own test coverage.
  return 0
}

sg_main() {
  local sub="${1:-}"
  case "$sub" in
    check)
      shift
      local only_id="" refresh="false"
      while [ "$#" -gt 0 ]; do
        case "$1" in
          --only)
            shift
            [ "$#" -ge 1 ] || sg_usage
            only_id="$1"
            shift
            ;;
          --refresh)
            refresh="true"
            shift
            ;;
          --)
            shift
            break
            ;;
          -)
            # The stdin-document marker, never an option -- must not fall into the -?*
            # unrecognized-flag catch-all below.
            break
            ;;
          -?*)
            sg_usage
            ;;
          *)
            break
            ;;
        esac
      done
      [ "$#" -ge 1 ] || sg_usage
      sg_cmd_check "$1" "$only_id" "$refresh"
      ;;
    "")
      sg_refuse 2 usage_error "no subcommand given; expected: check"
      ;;
    *)
      sg_refuse 2 usage_error "unknown subcommand '${sub}'; expected: check"
      ;;
  esac
}

sg_main "$@"
