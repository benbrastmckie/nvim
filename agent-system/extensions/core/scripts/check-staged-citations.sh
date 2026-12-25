#!/usr/bin/env bash
# check-staged-citations.sh
#
# Commit-time gate for rules/no-task-references-in-deliverables.md and
# rules/no-record-versioning-in-deliverables.md: scans ONLY the added (`+`) lines of the
# currently staged diff (`git diff --cached --unified=0`, optionally restricted to a pathspec
# list) for an unexempted task-number citation or a BLOCKING record-versioning violation, at a
# cost proportional to the SIZE OF THE DIFF rather than the size of the files being committed.
#
# This exists because the write-time Edit-path guard (hooks/validate-no-task-references.sh)
# reconstructs the post-edit file from disk before scanning it, which is O(file size) per edit --
# fine on an ordinary file, but it outlived the harness's 600s hook timeout on a multi-megabyte
# file, and a timed-out PreToolUse hook lets the edit through unscanned (fail-open by harness
# design). Moving enforcement here, to commit time, over added lines only, makes the cost
# independent of file size: `git diff --cached` is proportional to the DIFF, not the file.
#
# Neither this script nor its two consumers (git-commit-scoped.sh, hooks/guard-commit-
# citations.sh) define a detection pattern or exemption rule locally -- both shared libraries
# below are the single source of truth, exactly as for the repo-wide batch lints
# (check-task-references.sh, check-record-versioning.sh) and the write-time Write-path guards.
#
# TWO LIBRARIES, ONE PROCESS, NO NAME COLLISION: task-reference-patterns.sh and
# record-version-patterns.sh each define a same-named `is_exempt_path` and `strip_exempt_regions`
# function with DIFFERENT semantics. Sourcing both into this script's top-level shell would let
# the second `source` silently clobber the first pair. This script sources
# task-reference-patterns.sh at top level (its functions are used directly: `is_exempt_path`,
# `exempt_line_mask`, `$TASK_PATTERN`, `$PHASE_PATTERN`) and never sources
# record-version-patterns.sh at top level at all -- every record-version call goes through a
# `( . "$RV_LIB"; ... )` SUBSHELL wrapper (`rv_is_exempt_path`, `rv_blocking_grep`), so that
# library's functions are defined and used inside a forked subshell and never leak back to
# overwrite this script's own `is_exempt_path`/`strip_exempt_regions`. Neither library's logic is
# reimplemented -- both are called exactly as shipped, from whichever shell scope keeps them from
# colliding.
#
# LINE-NUMBER CORRECTNESS: task-reference-patterns.sh's `exempt_line_mask` is used instead of its
# `strip_exempt_regions` for the task-citation half specifically because `strip_exempt_regions`
# DELETES exempt lines (shifting every later line's position), whereas `exempt_line_mask` emits
# exactly one "0"/"1" per input line IN PLACE -- the function the library's own header
# documents as designed for exactly this "region-aware caller... resolving a specific inserted
# span" use. The record-version half uses `strip_durable_axis_lines | strip_exempt_regions`
# instead, because that library's two strip functions BLANK (never delete) a matched line,
# which is already position-preserving by construction -- no separate mask needed there.
#
# For the task-citation half, `exempt_line_mask` is run over the WHOLE staged (or, under
# --worktree, whole working-tree) FILE content, never over just the diff's added-line text --
# see scan_one_file()'s own comment for why a diff-only mask misses a begin/end span whose
# delimiters predate the diff entirely. The resulting per-real-line mask is then indexed by the
# real post-commit file line number taken from each hunk's `@@ ... +N,M @@` header (exactly as
# `linenos[]` already is), never by position within the added-lines-only stream, which is a
# DIFFERENT numbering (position within just the added lines of one file's diff) with no public
# meaning outside this script. The record-version half is unaffected by this and still
# correlates back to the STAGED DIFF's own per-file added-line array the same way it always has.
#
# ADDED-LINES-ONLY BLIND SPOT (accepted, not new -- and now narrower): a begin/end marker pair
# (either the task-reference or the record-version marker convention) whose begin and end lines
# fall in DIFFERENT commits used to be invisible to a scan that only ever saw one commit's added
# lines at a time -- the begin half firing a "began but never closed" imbalance, or the end half
# appearing with no begin at all, inside THIS diff. Resolving the task-citation mask against the
# whole current file (above) closes this gap for that half specifically, since an unclosed begin
# marker from an earlier commit is now visible too; the blind spot still applies unchanged to the
# record-version half, which continues to see only this diff's added lines. This is the exact
# same blind spot already accepted and shipped on the Write-path hook for an Edit payload (which
# only ever sees the edited span, not the whole file) and on validate-no-record-versioning.sh's
# Edit path -- it is not a new regression introduced here, and the same escape hatch applies for
# the record-version half: land the begin marker, its content, and the end marker in ONE commit
# (exactly as a single Edit already requires today), or use the inline single-line marker form
# instead of the block form.
#
# POLARITY: this is a commit GATE, not a write-time hook -- it fails LOUD (exit 2) on its own
# environment errors (missing library, git unavailable), never fails open. A write-time hook
# wrapping this script (hooks/guard-commit-citations.sh) makes its own, opposite fail-open
# decision at ITS call site; that decision does not belong here.
#
# Exit codes:
#   0 - clean: no unexempted task citation and no BLOCKING record-versioning finding in any
#       added line of the scanned staged diff.
#   1 - one or more violations found (task citation and/or BLOCKING record-versioning).
#   2 - environment/usage error (shared library missing or stale, git unavailable, unknown flag).
#       Distinct from 1 so a broken invocation is never mistaken for a clean diff.
#
# Usage:
#   bash .claude/scripts/check-staged-citations.sh                (scan the whole staged diff)
#   bash .claude/scripts/check-staged-citations.sh --quiet         (summary only)
#   bash .claude/scripts/check-staged-citations.sh [--quiet] PATHSPEC [PATHSPEC...]
#       (restrict the diff to one or more pathspecs -- the shape git-commit-scoped.sh uses,
#       scoping to the same `pathspecs` array it is about to commit)
#   bash .claude/scripts/check-staged-citations.sh --worktree [--quiet] [PATHSPEC...]
#       (scan the WORKING-TREE diff against HEAD instead of the staged diff -- the not-yet-staged
#       case hooks/guard-commit-citations.sh covers: a compound `git add X && git commit -m
#       "..."` at PreToolUse:Bash time, before `git add` has actually run)
#   REPO_ROOT=$(pwd) bash agent-system/extensions/core/scripts/check-staged-citations.sh
#       (source-store invocation override, same convention as check-task-references.sh)

set -uo pipefail

QUIET=0
WORKTREE=0
PATHSPECS=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --quiet)
      QUIET=1
      shift
      ;;
    --worktree)
      # Scan the WORKING-TREE diff against HEAD (`git diff HEAD`) instead of the staged diff
      # (`git diff --cached`) -- the not-yet-staged case a compound `git add X && git commit -m
      # "..."` presents at PreToolUse:Bash time, before `git add` has run: nothing is staged yet,
      # so a staged-diff-only scan would see nothing. hooks/guard-commit-citations.sh is the one
      # consumer of this flag; check-staged-citations.sh's own default (no flag) behavior,
      # scanning `git diff --cached`, is completely unchanged.
      WORKTREE=1
      shift
      ;;
    --*)
      echo "ERROR: unknown flag: $1" >&2
      exit 2
      ;;
    *)
      PATHSPECS+=("$1")
      shift
      ;;
  esac
done

# ── REPO_ROOT resolution ─────────────────────────────────────────────────────────────────────
[[ -n "${REPO_ROOT:-}" ]] || . "$(dirname "${BASH_SOURCE[0]}")/deploy-root-guard.sh" || exit 2
REPO_ROOT="${REPO_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"

if ! command -v git >/dev/null 2>&1; then
  echo "ERROR: git is required and is not on PATH" >&2
  exit 2
fi

info() { [[ $QUIET -eq 0 ]] && echo "$@"; }

# ── Shared library: task-reference-patterns.sh (sourced at top level) ───────────────────────────
TRP_CANDIDATES=(
  "$REPO_ROOT/.claude/scripts/lib/task-reference-patterns.sh"
  "$REPO_ROOT/agent-system/extensions/core/scripts/lib/task-reference-patterns.sh"
)
TRP_LIB=""
for candidate in "${TRP_CANDIDATES[@]}"; do
  if [[ -f "$candidate" ]]; then
    TRP_LIB="$candidate"
    break
  fi
done
if [[ -z "$TRP_LIB" ]]; then
  echo "ERROR: shared library task-reference-patterns.sh not found at any of:" >&2
  for candidate in "${TRP_CANDIDATES[@]}"; do
    echo "  $candidate" >&2
  done
  exit 2
fi
# shellcheck disable=SC1090
. "$TRP_LIB"
for required_fn in is_exempt_path exempt_line_mask; do
  if ! declare -F "$required_fn" >/dev/null 2>&1; then
    echo "ERROR: library at $TRP_LIB is missing required function '$required_fn' -- stale or incompatible" >&2
    exit 2
  fi
done

# ── Shared library: record-version-patterns.sh (NEVER sourced at top level -- see header) ───────
RV_CANDIDATES=(
  "$REPO_ROOT/.claude/scripts/lib/record-version-patterns.sh"
  "$REPO_ROOT/agent-system/extensions/core/scripts/lib/record-version-patterns.sh"
)
RV_LIB=""
for candidate in "${RV_CANDIDATES[@]}"; do
  if [[ -f "$candidate" ]]; then
    RV_LIB="$candidate"
    break
  fi
done
if [[ -z "$RV_LIB" ]]; then
  echo "ERROR: shared library record-version-patterns.sh not found at any of:" >&2
  for candidate in "${RV_CANDIDATES[@]}"; do
    echo "  $candidate" >&2
  done
  exit 2
fi
if ! (
  # shellcheck disable=SC1090
  . "$RV_LIB"; declare -F is_exempt_path >/dev/null 2>&1 && declare -F strip_durable_axis_lines >/dev/null 2>&1 && declare -F strip_exempt_regions >/dev/null 2>&1 && declare -F rv_grep_blocking >/dev/null 2>&1 ); then
  echo "ERROR: library at $RV_LIB is missing a required function -- stale or incompatible" >&2
  exit 2
fi

# rv_is_exempt_path <path> -- subshell wrapper, see header "TWO LIBRARIES" note.
rv_is_exempt_path() {
  (
    # shellcheck disable=SC1090
    . "$RV_LIB" >/dev/null 2>&1; is_exempt_path "$1"
  )
}

# rv_blocking_findings <path> -- reads added-line content on stdin (one line per staged added
# line, in file order), writes `POSITION:content` for every surviving BLOCKING match, where
# POSITION is 1-based within THIS file's added-line stream (never the real file line number --
# the caller maps POSITION back to the real line via its own per-file array). Subshell wrapper.
rv_blocking_findings() {
  local path="$1"
  (
    # shellcheck disable=SC1090
    . "$RV_LIB" >/dev/null 2>&1; strip_durable_axis_lines | strip_exempt_regions | rv_grep_blocking "$path"
  )
}

# ── Build the diff: staged (default) or working-tree-vs-HEAD (--worktree) ──────────────────────
cd "$REPO_ROOT" || exit 2
if [[ "$WORKTREE" -eq 1 ]]; then
  DIFF_SOURCE_DESC="working-tree (vs HEAD)"
  if [[ "${#PATHSPECS[@]}" -gt 0 ]]; then
    diff_output="$(git diff HEAD --unified=0 -- "${PATHSPECS[@]}" 2>/dev/null)" || {
      echo "ERROR: git diff HEAD failed" >&2
      exit 2
    }
  else
    diff_output="$(git diff HEAD --unified=0 2>/dev/null)" || {
      echo "ERROR: git diff HEAD failed" >&2
      exit 2
    }
  fi
else
  DIFF_SOURCE_DESC="staged"
  if [[ "${#PATHSPECS[@]}" -gt 0 ]]; then
    diff_output="$(git diff --cached --unified=0 -- "${PATHSPECS[@]}" 2>/dev/null)" || {
      echo "ERROR: git diff --cached failed" >&2
      exit 2
    }
  else
    diff_output="$(git diff --cached --unified=0 2>/dev/null)" || {
      echo "ERROR: git diff --cached failed" >&2
      exit 2
    }
  fi
fi

if [[ -z "$diff_output" ]]; then
  info "No $DIFF_SOURCE_DESC diff to scan."
  echo "PASS: 0 unexempted citation(s), 0 BLOCKING record-versioning finding(s)"
  exit 0
fi

# ── Parse the diff into one TAB-separated "file<TAB>lineno<TAB>text" record per added line ─────
# Deletions never change the new-file line counter; the new-file line number for the first added
# line in a hunk comes from that hunk's own `@@ -a,b +c,d @@` header, and increments by one per
# subsequent added line in the same hunk. A `+++ /dev/null` (pure deletion) target records no
# file at all, so a deleted file's own removed content is never scanned (removed lines are never
# citations to begin with -- see header's "ADDED-LINES-ONLY" note; a deletion's target is simply
# absent here).
parsed="$(printf '%s\n' "$diff_output" | awk '
  BEGIN { file = "" }
  /^\+\+\+ / {
    f = $0
    sub(/^\+\+\+ /, "", f)
    if (f == "/dev/null") { file = ""; next }
    sub(/^[ab]\//, "", f)
    file = f
    next
  }
  /^@@/ {
    if (match($0, /\+[0-9]+/)) {
      newline = substr($0, RSTART + 1, RLENGTH - 1) + 0
    } else {
      newline = 1
    }
    next
  }
  /^\+\+\+/ { next }
  /^\+/ {
    if (file != "") {
      txt = substr($0, 2)
      gsub(/\t/, "    ", txt)
      print file "\t" newline "\t" txt
      newline++
    }
    next
  }
')"

if [[ -z "$parsed" ]]; then
  info "No added lines in the $DIFF_SOURCE_DESC diff."
  echo "PASS: 0 unexempted citation(s), 0 BLOCKING record-versioning finding(s)"
  exit 0
fi

# ── Scan file by file ─────────────────────────────────────────────────────────────────────────
TASK_FINDINGS=0
RV_FINDINGS=0

current_file=""
linenos=()
texts=()

scan_one_file() {
  local file="$1"
  [[ -z "$file" ]] && return 0
  [[ "${#texts[@]}" -eq 0 ]] && return 0

  local task_exempt=1
  is_exempt_path "$file" || task_exempt=0
  local rv_exempt=1
  rv_is_exempt_path "$file" || rv_exempt=0

  if [[ "$task_exempt" -eq 0 ]]; then
    local pattern_stream
    pattern_stream="$(printf '%s\n' "${texts[@]}" | grep -nEi "$PHASE_PATTERN|$TASK_PATTERN" 2>/dev/null)"
    if [[ -n "$pattern_stream" ]]; then
      # Resolve the task-ref-ok exempt-span mask against the WHOLE staged (or, under
      # --worktree, whole working-tree) file content -- never against just this diff's
      # added-line text. A begin/end marker pair whose delimiters predate this diff entirely
      # (both landed in an earlier commit, unmodified here) is invisible to a mask built only
      # from `texts[]`, because the delimiter lines are never part of the diff; an added line
      # that textually falls inside that pre-existing span was therefore flagged even though it
      # sits inside a legitimate exemption. Keying the mask off the real file line number
      # (`linenos[$idx]`) rather than position-within-added-lines fixes this, and -- as a side
      # effect -- also closes the header's "ADDED-LINES-ONLY BLIND SPOT" note for this
      # task-reference half specifically (an unclosed begin marker from an earlier commit is
      # now visible too, since the whole current file state is scanned); that note still applies
      # unchanged to the record-version half below, which is out of scope for this fix.
      #
      # Fast path: skip the whole-file read+scan entirely when the file carries no
      # "task-ref-ok" marker token at all anywhere in its current staged/working content (the
      # overwhelmingly common case), which keeps this at O(diff) rather than O(file size) for
      # every file with no markers -- see test-check-staged-citations.sh Case 6's
      # multi-megabyte fixture, which has none and must still complete well under 1s.
      local -A file_mask_by_line=()
      local whole_file_content
      if [[ "$WORKTREE" -eq 1 ]]; then
        whole_file_content="$(cat "$REPO_ROOT/$file" 2>/dev/null)"
      else
        whole_file_content="$(git show ":$file" 2>/dev/null)"
      fi
      # Herestring, not `printf ... | grep -q`: under this script's own `set -o pipefail`, a
      # `grep -q` match found early in a multi-megabyte `$whole_file_content` closes its read
      # end before `printf` finishes writing the rest, SIGPIPE-killing `printf` (exit 141).
      # pipefail reports the RIGHTMOST non-zero exit among the pipe's components -- here that's
      # `printf`'s 141, not `grep`'s 0 -- so the `if` took the false branch even though the
      # marker was present, silently skipping the whole-file mask build below and leaving a
      # legitimately-exempted citation inside a real `task-ref-ok` span wrongly flagged. A
      # herestring hands grep the content directly (bash materializes it without a second
      # writer process to SIGPIPE), so the match/no-match verdict is the only thing that can
      # decide the branch. Confirmed by reproduction: a `task-ref-ok` marker at line 10001 of an
      # 80000-line (~4.7 MB) file was undetected by the old form and detected by this one.
      if grep -q 'task-ref-ok' <<< "$whole_file_content" 2>/dev/null; then
        local whole_mask_stream ln=0 m
        whole_mask_stream="$(printf '%s\n' "$whole_file_content" | exempt_line_mask)"
        while IFS= read -r m; do
          ln=$((ln + 1))
          file_mask_by_line[$ln]="$m"
        done <<< "$whole_mask_stream"
      fi
      while IFS=: read -r pos rest; do
        [[ -z "$pos" ]] && continue
        local idx=$((pos - 1))
        local real_line="${linenos[$idx]}"
        if [[ "${file_mask_by_line[$real_line]:-0}" == "0" ]]; then
          TASK_FINDINGS=$((TASK_FINDINGS + 1))
          info "  TASK-REF $file:${linenos[$idx]}: ${texts[$idx]}"
        fi
      done <<< "$pattern_stream"
    fi
  fi

  if [[ "$rv_exempt" -eq 0 ]]; then
    local rv_stream
    rv_stream="$(printf '%s\n' "${texts[@]}" | rv_blocking_findings "$file")"
    if [[ -n "$rv_stream" ]]; then
      while IFS=: read -r pos rest; do
        [[ -z "$pos" ]] && continue
        local idx=$((pos - 1))
        RV_FINDINGS=$((RV_FINDINGS + 1))
        info "  RECORD-VERSION $file:${linenos[$idx]}: ${texts[$idx]}"
      done <<< "$rv_stream"
    fi
  fi
}

while IFS=$'\t' read -r f ln txt; do
  [[ -z "$f" ]] && continue
  if [[ "$f" != "$current_file" ]]; then
    scan_one_file "$current_file"
    current_file="$f"
    linenos=()
    texts=()
  fi
  linenos+=("$ln")
  texts+=("$txt")
done <<< "$parsed"
scan_one_file "$current_file"

TOTAL=$((TASK_FINDINGS + RV_FINDINGS))
info ""
info "  $DIFF_SOURCE_DESC diff: $TASK_FINDINGS task-reference occurrence(s), $RV_FINDINGS BLOCKING record-versioning occurrence(s)"

if [[ "$TOTAL" -gt 0 ]]; then
  echo "FAIL: $TASK_FINDINGS unexempted task-reference occurrence(s), $RV_FINDINGS BLOCKING record-versioning occurrence(s) in staged added lines"
  exit 1
else
  echo "PASS: 0 unexempted citation(s), 0 BLOCKING record-versioning finding(s)"
  exit 0
fi
