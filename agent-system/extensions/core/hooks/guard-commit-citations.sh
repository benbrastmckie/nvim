#!/usr/bin/env bash
# guard-commit-citations.sh
#
# PreToolUse:Bash bypass-coverage guard: refuses a `git commit` that was NOT routed through
# scripts/git-commit-scoped.sh (which already carries its own V15 citation/record-versioning
# gate -- see that script's header) and would land an unexempted task-number citation or a
# BLOCKING record-versioning violation in an added line.
#
# WHY THIS EXISTS: `git-commit-scoped.sh`'s own V15 gate (scripts/check-staged-citations.sh,
# called immediately before its `git commit`) only protects commits made THROUGH that script.
# An agent or user issuing `git add <files>` followed by a bare `git commit -m "..."` is not
# intercepted by that gate at all -- this is the confirmed bypass path this task's research
# identified. This hook closes it independently, at the Bash-command level, the same way
# guard-destructive-git.sh already intercepts other git-subcommand hazards from raw command text.
#
# THREE SCAN TARGETS, because a commit's content (diff AND message) can come from any of three
# places by the time this hook fires:
#   1. Whatever is ALREADY STAGED before this Bash call runs (`check-staged-citations.sh`,
#      ordinary staged-diff mode) -- covers a bare `git commit -m "..."` relying on content
#      staged by an earlier, separate command.
#   2. Whatever a `git add <pathspec...>` IN THE SAME COMMAND STRING is about to stage, which is
#      NOT YET in the index at PreToolUse time (`check-staged-citations.sh --worktree`, scanning
#      `git diff HEAD` instead of `git diff --cached`) -- covers the compound
#      `git add X && git commit -m "..."` shape, where a staged-diff-only scan would see nothing.
#      If the `git add` arguments cannot be resolved into a specific, finite pathspec list (any
#      flag, a bare `.`, `-A`/`--all`), this falls back to scanning the WHOLE working-tree diff
#      unrestricted -- more inclusive than under-covering, never narrower.
#   3. The commit MESSAGE text itself (context/contracts/scribe-prose.md section 1, via
#      scripts/lib/scribe-prose-patterns.sh) -- targets 1 and 2 both scan the staged DIFF's
#      content; this bare `git commit`'s own `-m`/`--message` argument value is never itself
#      staged content, so it needs its own extraction from the raw (unstripped) command text,
#      covering both the plain-quoted form (`-m "..."`/`-m '...'`) and the
#      `-m "$(cat <<'EOF' ... EOF)"` heredoc form this harness's own commit convention uses.
#      Extraction failure (neither shape recognized) FAILS OPEN for this target specifically --
#      scan targets 1 and 2 still run unaffected.
#
# NEVER MATCHES A `git-commit-scoped.sh` INVOCATION: the detection regex below requires "git"
# and "commit" separated by WHITESPACE (a real two-token argv shape), never a hyphen -- so a
# command like `bash .../git-commit-scoped.sh --message ... -- file` never matches at all, since
# "git-commit-scoped.sh" is one single filename token, not "git" + "commit". This is a property
# of the regex's anchoring, not a separate exclusion check.
#
# QUOTE-STRIPPING (borrowed verbatim technique from guard-destructive-git.sh, see that hook's
# own header for the full `sed -z` rationale): the raw command text has every quoted span and
# every bash comment blanked BEFORE either detection regex runs, so a commit MESSAGE string that
# happens to mention "git commit" as plain text (e.g. `git commit -m "remember to git commit
# later"`) is never mistaken for a second real invocation, and the genuine leading `git commit`
# token (before `-m`) is still correctly detected.
#
# Blocks via exit code 2 + a stderr message (NOT `permissionDecision: deny`, which is
# documented-buggy for allow-listed Bash commands -- same rationale as guard-destructive-git.sh
# and hooks/validate-no-task-references.sh). MUST be registered bare (no `2>/dev/null ||
# echo '{}'` wrapper) -- that wrapper converts exit 2 into exit 0 and silently disables the
# block.
#
# FAILS OPEN (exit 0) when:
#   - the command text does not contain a Bash command at all, or does not contain a real
#     `git commit` token;
#   - scripts/check-staged-citations.sh (or either shared pattern library it depends on) cannot
#     be resolved -- this is the write-time-hook polarity, the deliberate OPPOSITE of
#     check-staged-citations.sh's own commit-gate polarity (which fails LOUD on the same class of
#     environment error). A write-time hook that blocked every Bash call in the repo whenever one
#     dependency went missing would be a worse failure mode than letting the one bypass path
#     through until the dependency is restored.
#   - scripts/lib/scribe-prose-patterns.sh cannot be resolved, OR the `-m`/`--message` argument's
#     text cannot be confidently extracted from the raw command (scan target 3 only -- targets 1
#     and 2 are unaffected by either condition).
#
# Exit codes: 0 - allow (not a commit, dependency missing, extraction failure, or no violation
#             found); 2 - BLOCK (a staged/about-to-be-staged added line, or the commit message
#             itself, carries a violation).

set -uo pipefail

INPUT=$(cat) || true
COMMAND=$(echo "$INPUT" | jq -r '.tool_input.command // empty' 2>/dev/null) || true

# Allow through if command is empty (non-Bash tool or parse failure).
if [ -z "$COMMAND" ]; then
  exit 0
fi

# --- Quote/comment stripping (same technique as guard-destructive-git.sh) -------------------
COMMAND_SCAN=$(printf '%s' "$COMMAND" \
  | sed -z -e 's/"[^"]*"/""/g' -e "s/'[^']*'/''/g" \
  | sed -e 's/\(^\|[[:space:]]\)#.*$//')

# A real `git commit` subcommand token: whitespace between "git" and "commit", never a hyphen --
# this is exactly what keeps "git-commit-scoped.sh" (a filename) from matching at all.
if ! printf '%s' "$COMMAND_SCAN" | grep -qE '(^|[;&|[:space:]])git[[:space:]]+commit([[:space:]]|$)'; then
  exit 0
fi

# --- Resolve the sibling scanner script (scripts/check-staged-citations.sh) ------------------
HOOK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCAN_SCRIPT="$HOOK_DIR/../scripts/check-staged-citations.sh"
if [ ! -f "$SCAN_SCRIPT" ]; then
  # Fail OPEN: a missing dependency must never block every git-commit Bash call in the repo.
  exit 0
fi

REPO_DIR="$(cd "$HOOK_DIR/../.." && pwd 2>/dev/null)" || REPO_DIR=""
if [ -n "$REPO_DIR" ]; then
  cd "$REPO_DIR" 2>/dev/null || true
fi

VIOLATION=0
DETAIL=""

# --- Scan target 1: whatever is already staged -----------------------------------------------
if staged_out=$(bash "$SCAN_SCRIPT" 2>&1); then
  :
else
  rc=$?
  if [ "$rc" -eq 1 ]; then
    VIOLATION=1
    DETAIL="$DETAIL
$staged_out"
  fi
  # rc=2 (the scanner's own environment error): fail OPEN at THIS hook's polarity, deliberately
  # not propagated as a block.
fi

# --- Scan target 2: any `git add <pathspec...>` in the SAME command text, not yet staged -------
# Extract every `git add ...` segment's argument text (everything after the literal "add" token
# up to the next command separator), across however many `git add` invocations appear.
add_segments="$(printf '%s' "$COMMAND_SCAN" | grep -oE 'git[[:space:]]+add[[:space:]]+[^;&|]*' || true)"

if [ -n "$add_segments" ]; then
  worktree_pathspecs=()
  worktree_scan_all=0
  while IFS= read -r seg; do
    [ -z "$seg" ] && continue
    args="${seg#*add}"
    for tok in $args; do
      case "$tok" in
        -A|--all|.|-*)
          # Any flag, a bare dot, or -A/--all: cannot resolve to a finite pathspec list safely --
          # fall back to scanning the whole working tree unrestricted (more inclusive, never
          # narrower than the real scope).
          worktree_scan_all=1
          ;;
        *)
          worktree_pathspecs+=("$tok")
          ;;
      esac
    done
  done <<< "$add_segments"

  if [ "$worktree_scan_all" -eq 1 ] || [ "${#worktree_pathspecs[@]}" -eq 0 ]; then
    wt_args=()
  else
    wt_args=("${worktree_pathspecs[@]}")
  fi

  if wt_out=$(bash "$SCAN_SCRIPT" --worktree "${wt_args[@]}" 2>&1); then
    :
  else
    rc=$?
    if [ "$rc" -eq 1 ]; then
      VIOLATION=1
      DETAIL="$DETAIL
$wt_out"
    fi
  fi
fi

if [ "$VIOLATION" -eq 1 ]; then
  echo "BLOCKED: this git commit would land an unexempted task-number citation or a BLOCKING record-versioning violation in an added line (guard-commit-citations.sh, the bypass-coverage backstop for commits not routed through git-commit-scoped.sh)." >&2
  echo "$DETAIL" >&2
  echo "Remove or properly mark-exempt the offending line(s) before committing. See .claude/rules/no-task-references-in-deliverables.md and .claude/rules/no-record-versioning-in-deliverables.md." >&2
  exit 2
fi

# --- Scan target 3: the commit MESSAGE text itself (context/contracts/scribe-prose.md §1) ------
# Extracts the `-m`/`--message` argument's VALUE from the RAW (unstripped) $COMMAND -- never
# $COMMAND_SCAN, whose quote-blanking would erase the very text this target needs to read.
# Supports the plain-quoted form and the `-m "$(cat <<'EOF' ... EOF)"` heredoc form this
# harness's own commit convention uses. Neither shape recognized -> extraction fails -> this
# target fails OPEN (prints nothing, blocks nothing) without affecting targets 1/2 above, which
# have already run to completion by this point.
scribe_extract_dash_m_text() {
  local cmd="$1"
  local marker
  marker="$(printf '%s' "$cmd" \
    | grep -oE "(-m|--message)[[:space:]]+\"\\\$\\(cat[[:space:]]+<<-?[\"']?[A-Za-z_][A-Za-z0-9_]*" \
    | grep -oE "<<-?[\"']?[A-Za-z_][A-Za-z0-9_]*" | head -1 | sed -E "s/^<<-?[\"']?//")"
  if [ -n "$marker" ]; then
    printf '%s\n' "$cmd" | awk -v marker="$marker" '
      BEGIN { capture=0 }
      !capture && $0 ~ ("<<-?[\"'"'"']?" marker "[\"'"'"']?[[:space:]]*$") { capture=1; next }
      capture && $0 ~ ("^" marker "[[:space:]]*\\)*[[:space:]]*\"?\\)?[[:space:]]*$") { exit }
      capture { print }
    '
    return 0
  fi

  local dq
  dq="$(printf '%s' "$cmd" | grep -ozE "(-m|--message)[[:space:]]+\"[^\"]*\"" | tr -d '\0' | head -1)"
  if [ -n "$dq" ]; then
    printf '%s' "$dq" | sed -E 's/^(-m|--message)[[:space:]]+"//; s/"$//'
    return 0
  fi

  local sq
  sq="$(printf '%s' "$cmd" | grep -ozE "(-m|--message)[[:space:]]+'[^']*'" | tr -d '\0' | head -1)"
  if [ -n "$sq" ]; then
    printf '%s' "$sq" | sed -E "s/^(-m|--message)[[:space:]]+'//; s/'\$//"
    return 0
  fi

  return 1
}

PROSE_LIB="$HOOK_DIR/../scripts/lib/scribe-prose-patterns.sh"
if [ -f "$PROSE_LIB" ]; then
  # shellcheck source=/dev/null
  if source "$PROSE_LIB" 2>/dev/null; then
    if dash_m_text="$(scribe_extract_dash_m_text "$COMMAND")"; then
      prose_out=""
      prose_rc=0
      prose_out="$(scribe_validate_message "$dash_m_text" 2>&1)" || prose_rc=$?
      if [ "$prose_rc" -ne 0 ]; then
        echo "BLOCKED: this git commit's message violates a BLOCKING rule of context/contracts/scribe-prose.md section 1 (guard-commit-citations.sh, the bypass-coverage backstop for commits not routed through git-commit-scoped.sh)." >&2
        echo "$prose_out" >&2
        exit 2
      fi
    fi
    # Extraction failure (non-zero rc, neither recognized shape matched): fail OPEN for this
    # target only -- targets 1/2 above already ran and their own VIOLATION check already fired.
  fi
  # Library present but failed to source: fail OPEN, same polarity as a missing dependency.
fi
# PROSE_LIB missing entirely: fail OPEN, same polarity as check-staged-citations.sh missing.

exit 0
