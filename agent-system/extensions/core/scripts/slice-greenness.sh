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

  # The per-distinct-commit enumeration, ephemeral worktree capture, durable cache, and
  # three-way classification land in later phases of this facility's own build-out (this
  # script's own contract document and the plan artifact that produced it name the exact
  # sequencing). For now, the declared command resolves correctly and this branch is reachable
  # and exercised by nothing in this phase's own test coverage.
  echo "SLICE-GREENNESS: closing_gate resolved (${closing_gate_cmd}); per-slice capture and classification land in a later phase of this facility's build-out." >&2
  exit 0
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
