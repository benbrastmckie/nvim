#!/usr/bin/env bash
# slice-ci-tracker.sh - repo-agnostic CI tracker for an opened slice request, a sibling to
# scripts/slice-series.sh and scripts/slice-greenness.sh (never a subcommand of either: both
# siblings' own headers reserve their own closed subcommand sets, and their own test suites
# assert the no-subcommand and unknown-subcommand refusals). Answers the question nothing else
# in this family answers once a slice has been opened: did the request actually pass CI on the
# forge, as opposed to the local greenness check's own classification against a declared
# closing_gate command.
#
# THIS SCRIPT NEVER CALLS: git push, git checkout, git switch, git merge, git rebase, git
# replay, gh pr create/close/edit/merge/review/comment, gh api, or glab mr
# create/close/edit/update/merge/approve. Every forge call below is a plain read: `gh pr checks`,
# `gh run view`, `gh auth status`, `glab mr view`, `glab auth status`.
#
# RECORD NOW, RECONCILE LATER -- THERE IS NO BLOCKING WAIT ANYWHERE IN THIS SCRIPT
# -----------------------------------------------------------------------------------
# `record` runs once, immediately after a slice's open action succeeds, and persists exactly
# enough to ask the forge a question later: the slice id, the opened request's URL, and the
# EXACT head sha that was opened. `check` runs on a LATER invocation and reads each tracked
# slice's current CI conclusion read-only from the forge. Neither subcommand polls, waits,
# retries, listens for an event, or starts a background process -- the operator's next `/slice`
# invocation is the only reconciliation trigger there is. `gh event listen`, `gh pr checks
# --watch`, `gh run watch`, and `glab ci status --live` are all blocking waiters and are
# deliberately never used here.
#
# SUBCOMMANDS (exactly two; any other argument, including none, is a named refusal)
# -------------------------------------------------------------------------------------
#   record <document-path> <slice-id> <request-url> <head-sha>
#       Called once, only after a slice's open action has already succeeded. Validates the
#       given head sha against the slice's own recorded `commit` in the document (the sha is
#       the one field the whole staleness mechanism below rests on, so it is verified, not
#       trusted, at its own write site), then writes
#       specs/.orchestration/slices/<series_id>/ci-tracker/<slice-id>.json holding
#       {"slice_id", "request_url", "head_sha", "recorded_at"}. Refuses `-` for the document
#       path: a tracker needs a durable document to resolve its series_id and to verify its
#       head sha against, mirroring slice-series.sh abandon's own refusal of a non-durable
#       candidate for the same reason.
#   check <document-path|->
#       For every slice in the given document that has a tracker file, prints exactly one
#       disposition line. `stale` is computed FIRST, locally, with no forge call at all: when
#       the tracker's own recorded head sha no longer equals the slice's current built `commit`
#       in the document, the tracker is answering a question about a commit that is no longer
#       current, so reporting a CI verdict for it would be reporting the wrong commit's
#       answer -- and the forge round-trip would be wasted besides. Only a non-stale tracker
#       ever reaches a forge call.
#
# PLATFORM DETECTION
# -------------------------------------------------------------------------------------
# The primary branch is the tracker's own `request_url`'s host, the exact `*gitlab*` versus
# default switch `slice-series.sh`'s own `ss_forge_request_reconciled` already uses (also STEP
# 2's own first leg in commands/slice.md). The default branch does not assume GitHub outright:
# it falls back to whichever of `gh auth status` / `glab auth status` succeeds, reporting
# `unread` when neither does -- retaining the full STEP 2 rule rather than narrowing it, even
# though a real recorded request URL makes that fallback branch rare in practice.
#
# THE GITHUB AND GITLAB ARMS ARE DELIBERATELY ASYMMETRIC
# -------------------------------------------------------------------------------------
# GitHub's `gh pr checks --json name,state,bucket,link,workflow` already classifies every check
# into one of a closed `bucket` vocabulary (`pass`, `fail`, `pending`, `skipping`, `cancel`) and
# names the failing ones individually, so the GitHub arm reports `red` with each failing check's
# name and digs out a failing run's own per-job detail via `gh run view <run_id> --log-failed`
# (the run id is the path segment after `/runs/` in that check's own `link` field). GitLab's
# `glab mr view <url> -F json` instead exposes one pipeline-level status string for the whole
# merge request, so the GitLab arm names the failing pipeline and its URL only -- a named
# asymmetry between the two arms, not an oversight, and not a feature gap this script tries to
# paper over with a shared abstraction that would have to lie about one side or the other.
#
# FAIL OPEN, ABSOLUTELY
# -------------------------------------------------------------------------------------
# An absent forge CLI, a non-zero exit with no recognized meaning, empty output, unparseable
# JSON, or an unrecognized bucket/status value all collapse to the SAME single `unread` line,
# structurally mirroring `ss_forge_request_reconciled`'s own collapse. `check` never blocks the
# caller and never emits `green` for a conclusion it did not actually read -- an unread
# conclusion is reported as unread, never guessed at and never defaulted to green.
#
# `check` HAS NO VERDICT-BEARING EXIT CODE
# -------------------------------------------------------------------------------------
# Every disposition, `red` included, is reported in the printed line; `check` exits 0 whenever
# it successfully loads and processes the given document. This is a deliberate divergence from
# `slice-greenness.sh`, which reserves non-zero exit codes for its own gate verdicts: this
# script is a read-only REPORTER whose entire contract is that it never blocks the caller, and a
# non-zero exit from a reporter invites exactly the caller behavior (treating its own exit code
# as a gate) that contract forbids. Only a usage error or an unreadable/invalid document
# produces a refusal.
#
# USAGE
# -----
#   slice-ci-tracker.sh record <document-path> <slice-id> <request-url> <head-sha>
#   slice-ci-tracker.sh check <document-path|->
#
# EXIT CODES
# ----------
#   0   success                   a clean run of either subcommand (check's per-slice
#                                  dispositions, red included, are reported in the printed
#                                  lines, never in the exit code -- see above)
#   2   usage_error                no subcommand, an unknown subcommand, a missing/extra
#                                   argument, or an unrecognized flag
#  10   document_invalid           the candidate document is not a JSON object, has no `slices`
#                                   array, or has no `series_id` string
#  11   document_unreadable        the candidate document path does not exist (or stdin could
#                                   not be read)
#  12   slice_id_unknown           `record`'s given slice id is not declared in the document
#  13   record_requires_path       `record` refuses `-` for its document-path argument
#  14   head_sha_mismatch          `record`'s given head sha does not equal that slice's own
#                                   recorded `commit` in the document
#  15   tracker_unwritable         the tracker directory could not be created, or the tracker
#                                   file could not be written
#
# REFUSAL CONVENTION (mirrors slice-series.sh's own and slice-greenness.sh's own)
# -----------------------------------------------------------------------------------
#   REFUSED: slice-ci-tracker.sh: <reason>: <message>
# printed to stderr, followed by `exit <code>`. sct_refuse is called as a plain statement,
# never inside "$(...)" -- exit inside a command-substitution subshell would only terminate that
# subshell, silently losing the refusal's exit code.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh disable=SC1091
source "${SCRIPT_DIR}/lib/common.sh"

PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"
# shellcheck source=deploy-root-guard.sh disable=SC1091
. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 1
[ -n "${REPO_ROOT:-}" ] && PROJECT_ROOT="$REPO_ROOT"
cd "$PROJECT_ROOT" || exit 1

sct_usage() {
  echo "Usage: $0 record <document-path> <slice-id> <request-url> <head-sha>" >&2
  echo "       $0 check <document-path|->" >&2
  exit 2
}

# sct_refuse <exit_code> <reason> <message> -- the one refusal path every check below uses.
# Never call this inside "$(...)"; see the header note above.
sct_refuse() {
  local code="$1" reason="$2" message="$3"
  echo "REFUSED: slice-ci-tracker.sh: ${reason}: ${message}" >&2
  exit "$code"
}

SCT_DOC=""

# sct_load_document <path|-> -- sets SCT_DOC to the document's raw JSON text, or refuses.
# Mirrors slice-greenness.sh's own sg_load_document, extended with the series_id check this
# script additionally needs to site a tracker file.
sct_load_document() {
  local path="$1"
  if [ "$path" = "-" ]; then
    SCT_DOC="$(cat)"
  else
    if [ ! -f "$path" ]; then
      sct_refuse 11 document_unreadable "no such file: ${path}"
    fi
    SCT_DOC="$(cat "$path")"
  fi
  if ! printf '%s' "$SCT_DOC" | jq -e 'type == "object"' >/dev/null 2>&1; then
    sct_refuse 10 document_invalid "candidate document is not a JSON object"
  fi
  if ! printf '%s' "$SCT_DOC" | jq -e '(.slices // null) | type == "array"' >/dev/null 2>&1; then
    sct_refuse 10 document_invalid "candidate document has no 'slices' array"
  fi
  if ! printf '%s' "$SCT_DOC" | jq -e '(.series_id // null) | type == "string"' >/dev/null 2>&1; then
    sct_refuse 10 document_invalid "candidate document has no 'series_id' string"
  fi
}

# sct_tracker_path <series_id> <slice_id> -- echoes the durable tracker file path for one
# slice, built exactly the way slice-greenness.sh's own sg_cache_path builds its own cache
# path. specs/.orchestration/ is already gitignored, directory-class, by
# scripts/lib/runtime-file-patterns.sh -- no new runtime-file-pattern class member is needed.
sct_tracker_path() {
  local series_id="$1" slice_id="$2"
  printf '%s/specs/.orchestration/slices/%s/ci-tracker/%s.json\n' "$PROJECT_ROOT" "$series_id" "$slice_id"
}

# sct_cmd_record <document-path> <slice-id> <request-url> <head-sha>
sct_cmd_record() {
  local path="$1" slice_id="$2" request_url="$3" head_sha="$4"
  if [ "$path" = "-" ]; then
    sct_refuse 13 record_requires_path "record refuses '-': a tracker write needs a durable document path to resolve its series_id and verify its head sha against, mirroring abandon's own rationale for refusing a non-durable candidate"
  fi
  sct_load_document "$path"
  if ! printf '%s' "$SCT_DOC" | jq -e --arg id "$slice_id" '.slices[] | select(.id == $id)' >/dev/null 2>&1; then
    sct_refuse 12 slice_id_unknown "slice id '${slice_id}' is not declared in ${path}"
  fi
  local recorded_commit
  recorded_commit="$(printf '%s' "$SCT_DOC" | jq -r --arg id "$slice_id" '.slices[] | select(.id == $id) | .commit // empty')"
  if [ "$recorded_commit" != "$head_sha" ]; then
    sct_refuse 14 head_sha_mismatch "given head sha '${head_sha}' does not match slice '${slice_id}' recorded commit '${recorded_commit}' in ${path}"
  fi
  local series_id tracker_path tracker_dir recorded_at tracker_json
  series_id="$(printf '%s' "$SCT_DOC" | jq -r '.series_id')"
  tracker_path="$(sct_tracker_path "$series_id" "$slice_id")"
  tracker_dir="$(dirname "$tracker_path")"
  recorded_at="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  if ! mkdir -p "$tracker_dir" 2>/dev/null; then
    sct_refuse 15 tracker_unwritable "could not create tracker directory: ${tracker_dir}"
  fi
  tracker_json="$(jq -n \
    --arg slice_id "$slice_id" \
    --arg request_url "$request_url" \
    --arg head_sha "$head_sha" \
    --arg recorded_at "$recorded_at" \
    '{slice_id: $slice_id, request_url: $request_url, head_sha: $head_sha, recorded_at: $recorded_at}')"
  if [ -z "$tracker_json" ] || ! printf '%s\n' "$tracker_json" >"$tracker_path" 2>/dev/null; then
    sct_refuse 15 tracker_unwritable "could not write tracker file: ${tracker_path}"
  fi
  echo "RECORDED ${slice_id} request_url=${request_url} head_sha=${head_sha} tracker=${tracker_path}"
}

# sct_print_unread <id> -- the single fail-open degrade line. Never conflated with any of the
# four named dispositions below.
sct_print_unread() {
  local id="$1"
  echo "CI ${id} unread -- no CI conclusion could be read from the forge (CLI absent, unauthenticated, rate-limited, or unparseable output)"
}

# sct_check_github <id> <request_url> -- the GitHub arm. See the header's "THE GITHUB AND
# GITLAB ARMS ARE DELIBERATELY ASYMMETRIC" section.
sct_check_github() {
  local id="$1" url="$2"
  if ! command -v gh >/dev/null 2>&1; then
    sct_print_unread "$id"
    return 0
  fi
  local out="" rc=0
  out="$(gh pr checks "$url" --json name,state,bucket,link,workflow 2>/dev/null)" || rc=$?
  if [ "$rc" -eq 8 ]; then
    echo "CI ${id} running -- checks pending"
    return 0
  fi
  if [ -z "$out" ] || ! printf '%s' "$out" | jq -e 'type == "array"' >/dev/null 2>&1; then
    sct_print_unread "$id"
    return 0
  fi
  local fail_count pending_count
  fail_count="$(printf '%s' "$out" | jq '[.[] | select(.bucket == "fail")] | length' 2>/dev/null)"
  fail_count="${fail_count:-0}"
  pending_count="$(printf '%s' "$out" | jq '[.[] | select(.bucket == "pending")] | length' 2>/dev/null)"
  pending_count="${pending_count:-0}"
  if [ "$fail_count" -gt 0 ] 2>/dev/null; then
    local failing_names run_id link
    failing_names="$(printf '%s' "$out" | jq -r '[.[] | select(.bucket == "fail") | .name] | join(", ")' 2>/dev/null)"
    echo "CI ${id} red -- failing: ${failing_names}"
    while IFS= read -r link; do
      [ -n "$link" ] || continue
      run_id="$(printf '%s' "$link" | sed -n 's#.*/runs/\([0-9][0-9]*\).*#\1#p')"
      [ -n "$run_id" ] || continue
      echo "  detail (gh run view ${run_id} --log-failed):"
      gh run view "$run_id" --log-failed 2>/dev/null | sed 's/^/    /'
    done < <(printf '%s' "$out" | jq -r '.[] | select(.bucket == "fail") | (.link // empty)' 2>/dev/null)
    return 0
  fi
  if [ "$pending_count" -gt 0 ] 2>/dev/null; then
    echo "CI ${id} running -- checks pending"
    return 0
  fi
  if printf '%s' "$out" | jq -e 'all(.[]; .bucket == "pass" or .bucket == "skipping")' >/dev/null 2>&1; then
    echo "CI ${id} green"
    return 0
  fi
  sct_print_unread "$id"
}

# sct_check_gitlab <id> <request_url> -- the GitLab arm. Names the failing pipeline and its
# URL only; see the header's asymmetry note for why there is no per-job detail here.
sct_check_gitlab() {
  local id="$1" url="$2"
  if ! command -v glab >/dev/null 2>&1; then
    sct_print_unread "$id"
    return 0
  fi
  local out=""
  out="$(glab mr view "$url" -F json 2>/dev/null)" || true
  if [ -z "$out" ] || ! printf '%s' "$out" | jq -e 'type == "object"' >/dev/null 2>&1; then
    sct_print_unread "$id"
    return 0
  fi
  local status
  status="$(printf '%s' "$out" | jq -r '(.head_pipeline.status // .pipeline.status // empty)' 2>/dev/null)"
  case "$status" in
    success)
      echo "CI ${id} green"
      ;;
    failed)
      echo "CI ${id} red -- pipeline failed: ${url}"
      ;;
    running | pending | created | waiting_for_resource | preparing | scheduled)
      echo "CI ${id} running -- pipeline ${status}"
      ;;
    *)
      sct_print_unread "$id"
      ;;
  esac
}

# sct_check_one <id> <tracker_path> -- the stale check (local, forge-call-free, computed
# first) followed by platform detection and dispatch for a non-stale tracker.
sct_check_one() {
  local id="$1" tracker_path="$2"
  local tracker_head_sha tracker_request_url current_commit
  tracker_head_sha="$(jq -r '.head_sha // empty' "$tracker_path" 2>/dev/null)"
  tracker_request_url="$(jq -r '.request_url // empty' "$tracker_path" 2>/dev/null)"
  if [ -z "$tracker_head_sha" ] || [ -z "$tracker_request_url" ]; then
    sct_print_unread "$id"
    return 0
  fi
  current_commit="$(printf '%s' "$SCT_DOC" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | .commit // empty')"
  if [ -z "$current_commit" ] || [ "$current_commit" != "$tracker_head_sha" ]; then
    echo "CI ${id} stale -- tracker recorded ${tracker_head_sha}, slice's current built commit is ${current_commit:-<none>}; re-record on the next open/retarget"
    return 0
  fi
  local platform=""
  case "$tracker_request_url" in
    *gitlab*)
      platform="gitlab"
      ;;
    *)
      if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
        platform="github"
      elif command -v glab >/dev/null 2>&1 && glab auth status >/dev/null 2>&1; then
        platform="gitlab"
      fi
      ;;
  esac
  case "$platform" in
    github)
      sct_check_github "$id" "$tracker_request_url"
      ;;
    gitlab)
      sct_check_gitlab "$id" "$tracker_request_url"
      ;;
    *)
      sct_print_unread "$id"
      ;;
  esac
}

# sct_cmd_check <document-path|->
sct_cmd_check() {
  local path="$1"
  sct_load_document "$path"
  local series_id ids id tracker_path
  series_id="$(printf '%s' "$SCT_DOC" | jq -r '.series_id')"
  ids="$(printf '%s' "$SCT_DOC" | jq -r '.slices[].id')"
  while IFS= read -r id; do
    [ -n "$id" ] || continue
    tracker_path="$(sct_tracker_path "$series_id" "$id")"
    [ -f "$tracker_path" ] || continue
    sct_check_one "$id" "$tracker_path"
  done <<<"$ids"
}

sct_main() {
  local sub="${1:-}"
  case "$sub" in
    record)
      shift
      [ "$#" -eq 4 ] || sct_usage
      sct_cmd_record "$1" "$2" "$3" "$4"
      ;;
    check)
      shift
      [ "$#" -eq 1 ] || sct_usage
      sct_cmd_check "$1"
      ;;
    "")
      sct_refuse 2 usage_error "no subcommand given; expected one of: record, check"
      ;;
    *)
      sct_refuse 2 usage_error "unknown subcommand '${sub}'; expected one of: record, check"
      ;;
  esac
}

sct_main "$@"
