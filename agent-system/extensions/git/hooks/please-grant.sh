#!/usr/bin/env bash
# please-grant.sh — UserPromptSubmit hook: the ONE tamper-resistant mint path for a push grant.
#
# Recognises exactly four literal prompt prefixes -- /please, /tag, /pr, /slice --pr -- and mints
# nothing at all for any other prompt (including one that merely mentions "push" or "/please"
# without being one). This is the mint path's whole security property: a UserPromptSubmit hook
# fires only on this Claude Code session's own prompt-submission pipeline. Two facts verified
# empirically during Phase 1 before this file was written (recorded in the Phase 1 progress
# file and the implementation summary):
#   - A dispatched subagent (launched via the Agent/Task tool) NEVER triggers this hook at all --
#     confirmed by dispatching a throwaway subagent whose instructions literally began with
#     "/please push ..." and observing zero log entries from a temporary diagnostic hook.
#   - An inter-agent SendMessage delivery INTO this session (e.g. from a teammate agent) DOES
#     fire this hook, but the payload's .prompt field arrives wrapped in
#     `<agent-message from="...">...</agent-message>` tags -- confirmed the same way, including
#     with a relayed message whose body literally started with "/please push ...". Because the
#     prefix check below is a strict, anchored startswith (never a substring search), a
#     wrapped payload can never match -- the wrapper tag itself is the first four bytes, not a
#     slash. This is why the match below MUST stay startswith-anchored and must never be
#     loosened to a "contains" check.
#
# Never exits non-zero: a UserPromptSubmit hook that fails must not block the user's own prompt.
# Every failure path (ambiguous grammar, categorical exclusion, write failure) is reported via a
# stdout line (which Claude Code injects as prompt context) and results in NO grant, never a
# non-zero exit. Accordingly this file intentionally does NOT use `set -e` -- every risky
# command is individually guarded instead, so a single failure degrades to "no grant minted"
# rather than aborting the hook before it can print anything or echo its JSON response.
set -uo pipefail

HOOK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# Cross-extension bootstrap, same shape test-please-grant.sh's own COMMON_SH fallback already
# uses: push-grant-lib.sh is owned by core, not git, so post-deploy's flattened .claude/ tree
# resolves the first candidate (hooks/ and scripts/lib/ sit side by side there), while a direct
# pre-deploy source-store invocation (this file lives under extensions/git/hooks/, the library
# under extensions/core/scripts/lib/) needs the second, cross-extension candidate instead -- a
# bare HOOK_DIR-relative ../scripts/lib/push-grant-lib.sh silently resolved to nothing there
# (a non-existent extensions/git/scripts/lib/push-grant-lib.sh), degrading every source-store
# invocation to "no grant minted" with no error, indistinguishable from an ordinary refusal.
if [ -r "${HOOK_DIR}/../scripts/lib/push-grant-lib.sh" ]; then
  LIB="${HOOK_DIR}/../scripts/lib/push-grant-lib.sh"
elif [ -r "${HOOK_DIR}/../../core/scripts/lib/push-grant-lib.sh" ]; then
  LIB="${HOOK_DIR}/../../core/scripts/lib/push-grant-lib.sh"
else
  LIB=""
fi

exit_ok() {
  echo '{}'
  exit 0
}

[ -n "$LIB" ] && [ -r "$LIB" ] || exit_ok
# shellcheck source=../scripts/lib/push-grant-lib.sh
source "$LIB" || exit_ok

# please_never_list_reason <text> -- the MECHANICAL copy of commands/please.md's own Never-List
# (that copy is agent-followed instructions, not hook-enforced; this one runs unconditionally
# for every mint, not only the open class's, because the open class is what removed the closed
# grammar's "unauthorizable by construction" property for the categories below). Heuristic
# substring/pattern matching, not a parser -- this is belt-and-suspenders; the real backstop is
# the verbatim-argv echo plus mandatory AskUserQuestion confirmation in please.md's own command
# body, stated honestly rather than oversold. Echoes the matched refusal reason and returns 0 on
# a match; echoes nothing and returns 1 otherwise.
please_never_list_reason() {
  local t="$1" tok invocation_toplevel
  case "$t" in
    *.env*|*credential*|*secret*|*password*|*id_rsa*|*.netrc*|*.ssh/*)
      echo "credential or secret access is never grant-authorizable"
      return 0
      ;;
  esac
  case "$t" in
    *.git/*)
      echo ".git internals are never grant-authorizable -- use an ordinary git command instead"
      return 0
      ;;
  esac
  case "$t" in
    *.claude/hooks*|*.claude/settings.json*|*push-grant*)
      echo "a write to hooks, hook settings, or the push-grant store/key path is never grant-authorizable"
      return 0
      ;;
  esac
  # Deletion outside this repository: any absolute-path token not contained in (or equal to)
  # the invocation repository's own working tree. Read against the SAME settled reading
  # commands/please.md's own never-list note uses: a git repository nested inside this tree is
  # INSIDE it, but the open class has no --repo-dir clause of its own (refused unconditionally
  # for ACTION_CLASS != push_branch further below), so this check never needs pg_repo_contained's
  # nested-repository exception in practice -- it is reused here only for the equality/strict-
  # descendant test itself, not for a --repo-dir allowance.
  invocation_toplevel="$(git rev-parse --show-toplevel 2>/dev/null)" || invocation_toplevel=""
  if [ -n "$invocation_toplevel" ]; then
    for tok in $t; do
      case "$tok" in
        /*)
          if [ "$tok" != "$invocation_toplevel" ] && ! pg_repo_contained "$tok" "$invocation_toplevel"; then
            echo "an absolute path outside this repository's working tree is never grant-authorizable"
            return 0
          fi
          ;;
      esac
    done
  fi
  echo ""
  return 1
}

# please_resolve_repo_slug <explicit_repo_or_empty> -- echoes <explicit_repo_or_empty> verbatim
# if non-empty, else resolves origin's remote URL to an owner/name slug (mirroring
# guard-gh-write.sh's own REPO-resolution fallback exactly, so mint and consume agree when no
# --repo clause is given). Echoes empty string on total failure.
please_resolve_repo_slug() {
  local explicit="$1" origin
  if [ -n "$explicit" ]; then
    printf '%s' "$explicit"
    return 0
  fi
  origin="$(git remote get-url origin 2>/dev/null)" || origin=""
  if [[ "$origin" =~ ([A-Za-z0-9._-]+/[A-Za-z0-9._-]+?)(\.git)?$ ]]; then
    printf '%s' "${BASH_REMATCH[1]%.git}"
    return 0
  fi
  printf ''
  return 1
}

INPUT="$(cat 2>/dev/null)" || INPUT=""
PROMPT="$(printf '%s' "$INPUT" | jq -r '.prompt // ""' 2>/dev/null)" || PROMPT=""
[ -n "$PROMPT" ] || exit_ok

# Strip at most one leading space/tab run so "  /please ..." still recognises -- the prompt box
# itself does not usually produce leading whitespace, but this costs nothing and matches the
# tolerance convention in hooks/wezterm-task-number.sh.
STRIPPED="${PROMPT#"${PROMPT%%[![:space:]]*}"}"

REQUEST_TEXT="$STRIPPED"
MINT_SOURCE=""
REMOTE=""
REF=""
FORCE="0"
ACTION_CLASS=""
REST=""
TARGET_REPO_GIVEN=0
TARGET_REPO_RAW=""
TARGET_REPO_RESOLVED=""

case "$STRIPPED" in
  /please[[:space:]]*|/please)
    MINT_SOURCE="please"
    REST="${STRIPPED#/please}"
    ;;
  /tag|/tag[[:space:]]*)
    MINT_SOURCE="tag"
    ;;
  /pr|/pr[[:space:]]*)
    MINT_SOURCE="pr"
    ;;
  /slice[[:space:]]*)
    # The FOURTH mint prefix, and the only one whose recognition is conditional on the prompt's
    # own flags: a typed `/slice --pr` mints the series-scoped slice-branch grant, a typed
    # `/slice --stack` mints the landing-line grant (the FIFTH mint source, added alongside
    # this one), and every other `/slice` invocation -- a bare `/slice`, `--plan` -- mints
    # nothing at all and leaves this hook a silent no-op, because those paths push nothing.
    # Mints from repo state at prompt time with no free-text parsing, the same posture /tag and
    # /pr already take; `--pr`/`--stack` are each matched as their OWN WORD, never as a
    # substring. The word is wrapped in spaces on BOTH sides, so one space-delimited pattern
    # suffices and a trailing-token alternative would be unreachable.
    case " ${STRIPPED} " in
      *" --pr "*) MINT_SOURCE="slice_pr" ;;
      *" --stack "*) MINT_SOURCE="slice_stack" ;;
      *) exit_ok ;;
    esac
    ;;
  *)
    # Covers both "doesn't start with any of the three prefixes" and an agent-relayed message
    # wrapped in <agent-message ...> tags -- neither is one of our three prefixes, so this
    # branch is reached and the hook exits silently with no output and no grant, exactly as the
    # design requires.
    exit_ok
    ;;
esac

# --- /tag, /pr, /slice --pr: mint from repo state at prompt time, no free-text parsing -------
if [ "$MINT_SOURCE" = "slice_pr" ]; then
  # Resolve the ONE in-flight series for the current work ref, exactly as commands/slice.md's own
  # STEP 1/STEP 2 detection does: glob the durable documents, keep the one whose `.work_ref.name`
  # resolves live to the current branch. Zero or more than one match mints nothing -- a
  # series-scoped grant must name exactly one series, and guessing which is never correct.
  #
  # A PROMOTED series (a document declaring `source`, whose slices are another declared line's
  # own commits) is found by this same lookup and needs no arm of its own: its `work_ref.name`
  # is the branch `/slice` was typed on, exactly as for a cut series, and its `landing_mode` is
  # always "pr". The source line is never checked out and is never consulted here. Only the
  # bound commit differs, and that lives in pg_series_pinned_commit.
  SLICE_BRANCH="$(git rev-parse --abbrev-ref HEAD 2>/dev/null)" || SLICE_BRANCH=""
  [ -n "$SLICE_BRANCH" ] && [ "$SLICE_BRANCH" != "HEAD" ] || exit_ok
  SLICE_ROOT="$(pg_project_root)" || SLICE_ROOT=""
  [ -n "$SLICE_ROOT" ] || exit_ok
  SLICE_SERIES_ID=""
  SLICE_MATCHES=0
  for _slice_doc in "${SLICE_ROOT}"/specs/.orchestration/slices/*.json; do
    [ -e "$_slice_doc" ] || continue
    _slice_wr="$(jq -r '.work_ref.name // empty' "$_slice_doc" 2>/dev/null)" || _slice_wr=""
    [ -n "$_slice_wr" ] || continue
    _slice_wr_abbrev="$(git -C "$SLICE_ROOT" rev-parse --abbrev-ref "$_slice_wr" 2>/dev/null)" || _slice_wr_abbrev="${_slice_wr#refs/heads/}"
    [ "$_slice_wr_abbrev" = "$SLICE_BRANCH" ] || continue
    # landing_mode filter: a --pr mint names exactly one PR-mode series on this work ref -- a
    # stack-mode series sharing the same work ref (now reachable since push_slice_stack's own
    # mint arm added below) must never count here, or the two arms could both see >1 match on
    # one branch running both modes at once. Absent means "pr"; the raw stored value is read
    # directly (never SS_LANDING_MODE's own post-read normalization, which this standalone hook
    # does not have -- it does not source slice-series.sh at all).
    _slice_lm="$(jq -r '.landing_mode // "pr"' "$_slice_doc" 2>/dev/null)" || _slice_lm=""
    [ "$_slice_lm" = "pr" ] || continue
    _slice_sid="$(jq -r '.series_id // empty' "$_slice_doc" 2>/dev/null)" || _slice_sid=""
    [ -n "$_slice_sid" ] || continue
    SLICE_SERIES_ID="$_slice_sid"
    SLICE_MATCHES=$(( SLICE_MATCHES + 1 ))
  done
  if [ "$SLICE_MATCHES" -ne 1 ]; then
    echo "please-grant: /slice --pr minted nothing -- expected exactly one in-flight series" \
      "document whose work_ref.name resolves to '${SLICE_BRANCH}', found ${SLICE_MATCHES}." \
      "Approve the series first (/slice writes the document at STEP 5), then type /slice --pr."
    exit_ok
  fi
  # How MANY grants: one per slice this series declares that is not already `merged`, which is
  # the number of pushes a --pr run performs. N grants from ONE typed prompt, each with its own
  # file and its own HMAC -- see push-grant-lib.sh's PG_ACTION_CLASSES comment for why this is
  # preferred over a counted-uses field on a schema whose every field is required exactly once.
  SLICE_GRANT_COUNT="$(jq -r '[(.slices // [])[] | select((.state // "") != "merged")] | length' \
    "${SLICE_ROOT}/specs/.orchestration/slices/${SLICE_SERIES_ID}.json" 2>/dev/null)" || SLICE_GRANT_COUNT=""
  case "$SLICE_GRANT_COUNT" in
    ''|*[!0-9]*) SLICE_GRANT_COUNT=0 ;;
  esac
  if [ "$SLICE_GRANT_COUNT" -lt 1 ]; then
    echo "please-grant: /slice --pr minted nothing -- series '${SLICE_SERIES_ID}' declares no" \
      "unmerged slice to push."
    exit_ok
  fi
  ACTION_CLASS="push_slice_series"
  REMOTE="origin"
  REF="slice/${SLICE_SERIES_ID}/*"
  FORCE="0"
elif [ "$MINT_SOURCE" = "slice_stack" ]; then
  # Resolve the ONE in-flight STACK-MODE series for the current work ref: the same per-branch
  # discovery the --pr arm above uses, restricted to a stack-mode landing_mode (the raw stored
  # field, "squash" or "stack" -- both accepted on read, see slice-series.sh's
  # ss_check_landing_mode header for why the stored spelling is not uniform) rather than
  # absent/"pr". A non-stack series sharing this same branch never counts here, exactly as a
  # stack-mode series is now excluded from the --pr arm's own count above -- one branch running
  # one of each mode is unambiguous to both arms. REMOTE/REF are read FROM the matching
  # document's own `.target.remote`/`.target.branch` (unlike /please push, this grammar form
  # names no remote or branch of its own at all): the landing push authorizes exactly the branch
  # the series was approved to land on, never a name the operator could mistype.
  STACK_BRANCH="$(git rev-parse --abbrev-ref HEAD 2>/dev/null)" || STACK_BRANCH=""
  [ -n "$STACK_BRANCH" ] && [ "$STACK_BRANCH" != "HEAD" ] || exit_ok
  STACK_ROOT="$(pg_project_root)" || STACK_ROOT=""
  [ -n "$STACK_ROOT" ] || exit_ok
  STACK_SERIES_ID=""
  STACK_TARGET_REMOTE=""
  STACK_TARGET_BRANCH=""
  STACK_MATCHES=0
  for _stack_doc in "${STACK_ROOT}"/specs/.orchestration/slices/*.json; do
    [ -e "$_stack_doc" ] || continue
    _stack_wr="$(jq -r '.work_ref.name // empty' "$_stack_doc" 2>/dev/null)" || _stack_wr=""
    [ -n "$_stack_wr" ] || continue
    _stack_wr_abbrev="$(git -C "$STACK_ROOT" rev-parse --abbrev-ref "$_stack_wr" 2>/dev/null)" || _stack_wr_abbrev="${_stack_wr#refs/heads/}"
    [ "$_stack_wr_abbrev" = "$STACK_BRANCH" ] || continue
    _stack_lm="$(jq -r '.landing_mode // "pr"' "$_stack_doc" 2>/dev/null)" || _stack_lm=""
    case "$_stack_lm" in
      squash | stack) ;;
      *) continue ;;
    esac
    _stack_sid="$(jq -r '.series_id // empty' "$_stack_doc" 2>/dev/null)" || _stack_sid=""
    [ -n "$_stack_sid" ] || continue
    STACK_SERIES_ID="$_stack_sid"
    STACK_TARGET_REMOTE="$(jq -r '.target.remote // empty' "$_stack_doc" 2>/dev/null)" || STACK_TARGET_REMOTE=""
    STACK_TARGET_BRANCH="$(jq -r '.target.branch // empty' "$_stack_doc" 2>/dev/null)" || STACK_TARGET_BRANCH=""
    STACK_MATCHES=$(( STACK_MATCHES + 1 ))
  done
  if [ "$STACK_MATCHES" -ne 1 ]; then
    echo "please-grant: /slice --stack minted nothing for the landing push -- expected exactly" \
      "one in-flight stack-mode series document whose work_ref.name resolves to" \
      "'${STACK_BRANCH}', found ${STACK_MATCHES}. Approve the series first (/slice writes the" \
      "document at STEP 5), then run /slice --stack again to land it."
    exit_ok
  fi
  if [ -z "$STACK_TARGET_REMOTE" ] || [ -z "$STACK_TARGET_BRANCH" ]; then
    echo "please-grant: /slice --stack minted nothing -- series '${STACK_SERIES_ID}' declares no" \
      "target.remote/target.branch to land on."
    exit_ok
  fi
  ACTION_CLASS="push_slice_stack"
  REMOTE="$STACK_TARGET_REMOTE"
  REF="$STACK_TARGET_BRANCH"
  FORCE="0"
elif [ "$MINT_SOURCE" = "pr" ]; then
  ACTION_CLASS="push_branch"
  REMOTE="origin"
  REF="$(git rev-parse --abbrev-ref HEAD 2>/dev/null)" || REF=""
  FORCE="0"
  [ -n "$REF" ] && [ "$REF" != "HEAD" ] || exit_ok
elif [ "$MINT_SOURCE" = "tag" ]; then
  ACTION_CLASS="push_tag"
  REMOTE="origin"
  REF="refs/tags/*"
  FORCE="0"
fi

# --- /please: parse the free-text grammar -----------------------------------------------------
if [ "$MINT_SOURCE" = "please" ]; then
  TEXT="${REST#"${REST%%[![:space:]]*}"}"   # strip leading whitespace after "/please"
  [ -n "$TEXT" ] || TEXT=""

  IS_BARE_FORCE=0
  case "$TEXT" in
    force\ *)
      IS_BARE_FORCE=1
      TEXT="${TEXT#force }"
      TEXT="${TEXT#"${TEXT%%[![:space:]]*}"}"
      ;;
  esac

  # --- --repo-dir <path>: strip it out of TEXT before any grammar regex below runs, mirroring
  # the bare "force " prefix strip above. None of the push/review/destructive grammars below
  # changes because of this -- they all see TEXT with the clause already removed. Accepted in
  # either order relative to --force-with-lease (both sit after the push/branch/remote tokens).
  TARGET_REPO_AMBIGUOUS=0
  REPO_DIR_OCCURRENCES="$(printf '%s' "$TEXT" | grep -o -- '--repo-dir' | wc -l | tr -d '[:space:]')"
  case "$REPO_DIR_OCCURRENCES" in
    0) ;;
    1)
      if [[ "$TEXT" =~ (^|[[:space:]])--repo-dir[[:space:]]+([^[:space:]]+) ]]; then
        TARGET_REPO_GIVEN=1
        TARGET_REPO_RAW="${BASH_REMATCH[2]}"
        TEXT="${TEXT/${BASH_REMATCH[0]}/ }"
        TEXT="${TEXT#"${TEXT%%[![:space:]]*}"}"
        TEXT="${TEXT%"${TEXT##*[![:space:]]}"}"
      else
        # "--repo-dir" present with no following path token -- refuse rather than guess one.
        TARGET_REPO_AMBIGUOUS=1
      fi
      ;;
    *)
      TARGET_REPO_AMBIGUOUS=1
      ;;
  esac
  if [ "$TARGET_REPO_AMBIGUOUS" -eq 1 ]; then
    echo "please-grant: refused -- --repo-dir must appear at most once and must be followed by" \
      "a path. No grant minted."
    exit_ok
  fi

  IS_LEASE=0
  MATCHED=0

  # Tag form: push tag <name> to <remote> [--force-with-lease]
  if [[ "$TEXT" =~ ^push[[:space:]]+tag[[:space:]]+([^[:space:]]+)[[:space:]]+to[[:space:]]+([^[:space:]]+)([[:space:]]+--force-with-lease)?[[:space:]]*$ ]]; then
    MATCHED=1
    ACTION_CLASS="push_tag"
    REF="refs/tags/*"
    REMOTE="${BASH_REMATCH[2]}"
    [ -n "${BASH_REMATCH[3]:-}" ] && IS_LEASE=1
  # Branch "to" form: push <branch> to <remote> [--force-with-lease]
  elif [[ "$TEXT" =~ ^push[[:space:]]+([^[:space:]]+)[[:space:]]+to[[:space:]]+([^[:space:]]+)([[:space:]]+--force-with-lease)?[[:space:]]*$ ]]; then
    MATCHED=1
    ACTION_CLASS="push_branch"
    REF="${BASH_REMATCH[1]}"
    REMOTE="${BASH_REMATCH[2]}"
    [ -n "${BASH_REMATCH[3]:-}" ] && IS_LEASE=1
  # Remote-branch form: push <remote> <branch> [--force-with-lease]
  elif [[ "$TEXT" =~ ^push[[:space:]]+([^[:space:]]+)[[:space:]]+([^[:space:]]+)([[:space:]]+--force-with-lease)?[[:space:]]*$ ]]; then
    MATCHED=1
    ACTION_CLASS="push_branch"
    REMOTE="${BASH_REMATCH[1]}"
    REF="${BASH_REMATCH[2]}"
    [ -n "${BASH_REMATCH[3]:-}" ] && IS_LEASE=1
  fi

  # Outward GitHub submission form: review <owner/repo> <number>. Authorizes exactly one
  # submission (a pull-request review, a pull-request comment or an issue comment) to that one
  # thread, consumed by hooks/guard-gh-write.sh. REMOTE carries the repo slug and REF the
  # number -- the field reuse documented beside gh_review in push-grant-lib.sh. It is NOT a
  # push, so the bare-"force" prefix and --force-with-lease have no meaning here and FORCE stays
  # "0"; a grant of this class can never authorize an edit to an ALREADY-PUBLISHED review or
  # comment, which guard-gh-write.sh refuses categorically before any grant is looked up.
  GH_MATCHED=0
  if [ "$MATCHED" -ne 1 ] && [ "$IS_BARE_FORCE" -eq 0 ]; then
    if [[ "$TEXT" =~ ^review[[:space:]]+([A-Za-z0-9._-]+/[A-Za-z0-9._-]+)[[:space:]]+\#?([0-9]+)[[:space:]]*$ ]]; then
      MATCHED=1
      GH_MATCHED=1
      ACTION_CLASS="gh_review"
      REMOTE="${BASH_REMATCH[1]}"
      REF="${BASH_REMATCH[2]}"
      FORCE="0"
    fi
  fi

  # Merge and further remote-write forms (Phase 3): consumed by hooks/guard-gh-write.sh exactly
  # like gh_review above -- see push-grant-lib.sh's PG_ACTION_CLASSES comment for the full field-
  # reuse account. `--admin` is deliberately NOT part of this grammar: whether the eventual
  # execution may add --admin is an EXECUTION-TIME live-state decision guard-gh-write.sh itself
  # makes when it observes the command, never a mint-time request -- a mint-time flag here would
  # be exactly the "mint-time check is not sufficient" substitution the plan's Goals forbid.
  if [ "$MATCHED" -ne 1 ] && [ "$IS_BARE_FORCE" -eq 0 ]; then
    if [[ "$TEXT" =~ ^merge[[:space:]]+\#?([0-9]+)[[:space:]]*(.*)$ ]]; then
      MERGE_NUM="${BASH_REMATCH[1]}"
      MERGE_REST="${BASH_REMATCH[2]}"
      MERGE_REPO=""
      MERGE_METHOD="merge"
      if [[ "$MERGE_REST" =~ (^|[[:space:]])--repo[[:space:]]+([A-Za-z0-9._-]+/[A-Za-z0-9._-]+) ]]; then
        MERGE_REPO="${BASH_REMATCH[2]}"
        MERGE_REST="${MERGE_REST/${BASH_REMATCH[0]}/ }"
      fi
      if [[ "$MERGE_REST" =~ (^|[[:space:]])--method[[:space:]]+(squash|merge|rebase)([[:space:]]|$) ]]; then
        MERGE_METHOD="${BASH_REMATCH[2]}"
        MERGE_REST="${MERGE_REST/${BASH_REMATCH[0]}/ }"
      fi
      MERGE_REST_TRIMMED="$(echo $MERGE_REST)"
      if [ -z "$MERGE_REST_TRIMMED" ]; then
        MERGE_REPO_RESOLVED="$(please_resolve_repo_slug "$MERGE_REPO")"
        if [ -n "$MERGE_REPO_RESOLVED" ]; then
          MATCHED=1
          GH_MATCHED=1
          ACTION_CLASS="merge"
          REMOTE="$MERGE_REPO_RESOLVED"
          REF="$MERGE_NUM"
          FORCE="$MERGE_METHOD"
        fi
      fi
    elif [[ "$TEXT" =~ ^retarget[[:space:]]+\#?([0-9]+)[[:space:]]+to[[:space:]]+([^[:space:]]+)[[:space:]]*(.*)$ ]]; then
      RETARGET_NUM="${BASH_REMATCH[1]}"
      RETARGET_BASE="${BASH_REMATCH[2]}"
      RETARGET_REST="${BASH_REMATCH[3]}"
      RETARGET_REPO=""
      if [[ "$RETARGET_REST" =~ (^|[[:space:]])--repo[[:space:]]+([A-Za-z0-9._-]+/[A-Za-z0-9._-]+) ]]; then
        RETARGET_REPO="${BASH_REMATCH[2]}"
        RETARGET_REST="${RETARGET_REST/${BASH_REMATCH[0]}/ }"
      fi
      RETARGET_REST_TRIMMED="$(echo $RETARGET_REST)"
      if [ -z "$RETARGET_REST_TRIMMED" ]; then
        RETARGET_REPO_RESOLVED="$(please_resolve_repo_slug "$RETARGET_REPO")"
        if [ -n "$RETARGET_REPO_RESOLVED" ]; then
          MATCHED=1
          GH_MATCHED=1
          ACTION_CLASS="base_retarget"
          REMOTE="$RETARGET_REPO_RESOLVED"
          REF="${RETARGET_NUM}:${RETARGET_BASE}"
          FORCE="0"
        fi
      fi
    elif [[ "$TEXT" =~ ^delete[[:space:]]+remote[[:space:]]+branch[[:space:]]+([^[:space:]]+)[[:space:]]*(.*)$ ]]; then
      DELBR_NAME="${BASH_REMATCH[1]}"
      DELBR_REST="${BASH_REMATCH[2]}"
      DELBR_REPO=""
      if [[ "$DELBR_REST" =~ (^|[[:space:]])--repo[[:space:]]+([A-Za-z0-9._-]+/[A-Za-z0-9._-]+) ]]; then
        DELBR_REPO="${BASH_REMATCH[2]}"
        DELBR_REST="${DELBR_REST/${BASH_REMATCH[0]}/ }"
      fi
      DELBR_REST_TRIMMED="$(echo $DELBR_REST)"
      if [ -z "$DELBR_REST_TRIMMED" ]; then
        DELBR_REPO_RESOLVED="$(please_resolve_repo_slug "$DELBR_REPO")"
        if [ -n "$DELBR_REPO_RESOLVED" ]; then
          MATCHED=1
          GH_MATCHED=1
          ACTION_CLASS="delete_merged_branch"
          REMOTE="$DELBR_REPO_RESOLVED"
          REF="$DELBR_NAME"
          FORCE="0"
        fi
      fi
    elif [[ "$TEXT" =~ ^close[[:space:]]+\#?([0-9]+)[[:space:]]*(.*)$ ]]; then
      CLOSE_NUM="${BASH_REMATCH[1]}"
      CLOSE_REST="${BASH_REMATCH[2]}"
      CLOSE_REPO=""
      if [[ "$CLOSE_REST" =~ (^|[[:space:]])--repo[[:space:]]+([A-Za-z0-9._-]+/[A-Za-z0-9._-]+) ]]; then
        CLOSE_REPO="${BASH_REMATCH[2]}"
        CLOSE_REST="${CLOSE_REST/${BASH_REMATCH[0]}/ }"
      fi
      CLOSE_REST_TRIMMED="$(echo $CLOSE_REST)"
      if [ -z "$CLOSE_REST_TRIMMED" ]; then
        CLOSE_REPO_RESOLVED="$(please_resolve_repo_slug "$CLOSE_REPO")"
        if [ -n "$CLOSE_REPO_RESOLVED" ]; then
          MATCHED=1
          GH_MATCHED=1
          ACTION_CLASS="close_without_merging"
          REMOTE="$CLOSE_REPO_RESOLVED"
          REF="$CLOSE_NUM"
          FORCE="0"
        fi
      fi
    fi
  fi

  # Destructive-action forms (the six classes guard-destructive-git.sh's grant check
  # recognises; see push-grant-lib.sh's PG_ACTION_CLASSES). These have no remote/force concept
  # -- REMOTE/REF/FORCE are the fixed sentinels guard-destructive-git.sh's own grant check uses
  # (REMOTE="local", REF=current branch or "HEAD" if detached, FORCE="0"), so minting here
  # produces a grant that check can actually match. The bare "force" prefix strip above does not
  # apply to this family (there is no --force-with-lease analogue for a local destructive
  # action), so IS_BARE_FORCE/IS_LEASE are simply left at 0 for this branch.
  #
  # THIS case block is the second of the two places a new destructive class must be registered
  # -- PG_ACTION_CLASSES in push-grant-lib.sh is the first (VALIDATION: pg_grant_mint/verify fail
  # closed on an unregistered name); this block (plus the accepted-forms error text just below)
  # is what makes a class actually MINTABLE via /please. See push-grant-lib.sh's own
  # cross-reference comment near PG_ACTION_CLASSES for the reverse pointer.
  DESTRUCTIVE_MATCHED=0
  if [ "$MATCHED" -ne 1 ]; then
    case "$TEXT" in
      "git reset --hard"|"reset --hard"|"reset hard")
        DESTRUCTIVE_MATCHED=1; ACTION_CLASS="reset_hard" ;;
      "git clean -fd"|"git clean -df"|"clean -fd"|"clean -df")
        DESTRUCTIVE_MATCHED=1; ACTION_CLASS="clean_fd" ;;
      "git stash drop"|"stash drop"|"git stash clear"|"stash clear")
        DESTRUCTIVE_MATCHED=1; ACTION_CLASS="stash_drop" ;;
      "git stash"|"stash"|"git stash push"|"stash push")
        # stash_revert: see guard-destructive-git.sh's own stash_revert detector and
        # PG_ACTION_CLASSES above -- a new class must be registered at BOTH wiring points,
        # not just here. Mirrors stash_drop's mint shape exactly (no remote/force concept).
        DESTRUCTIVE_MATCHED=1; ACTION_CLASS="stash_revert" ;;
      "git stash pop"|"stash pop"|"git stash apply"|"stash apply")
        # stash_pop_foreign: see guard-destructive-git.sh's tree-state-blind foreign-pop
        # ownership predicate and PG_ACTION_CLASSES above. Mirrors stash_drop/stash_revert's
        # mint shape exactly (no remote/force concept) -- the sentinel block below already
        # applies uniformly to this class too.
        DESTRUCTIVE_MATCHED=1; ACTION_CLASS="stash_pop_foreign" ;;
      *)
        if [[ "$TEXT" =~ ^(git[[:space:]]+)?checkout[[:space:]]+--[[:space:]]+(.+)$ ]] \
          || [[ "$TEXT" =~ ^(git[[:space:]]+)?(checkout|switch)[[:space:]]+-f(orce)?$ ]]; then
          DESTRUCTIVE_MATCHED=1; ACTION_CLASS="checkout_discard"
        elif [[ "$TEXT" =~ ^(git[[:space:]]+)?restore[[:space:]]+(.+)$ ]]; then
          DESTRUCTIVE_MATCHED=1; ACTION_CLASS="restore_discard"
        fi
        ;;
    esac
    if [ "$DESTRUCTIVE_MATCHED" -eq 1 ]; then
      MATCHED=1
      REMOTE="local"
      REF="$(git rev-parse --abbrev-ref HEAD 2>/dev/null)" || REF=""
      [ -n "$REF" ] && [ "$REF" != "HEAD" ] || REF="HEAD"
      FORCE="0"
    fi
  fi

  # --- Open class: any other git subcommand (git_command) --------------------------------------
  # Reached ONLY after every specific form above has failed to match -- no existing form's own
  # assertions change behaviour because of this arm's presence. Deliberately NARROWER than every
  # other form's bare-form tolerance: TEXT must literally start with "git " (at least one more
  # token after it), never a bare subcommand -- the open class is scoped to git subcommands only
  # (see the task's Non-Goals: "Opening a non-git channel"), and requiring the literal prefix is
  # what keeps arbitrary free text ("/please do the dishes") from ever being mistaken for one.
  # pg_argv_canonicalize (push-grant-lib.sh) is the ONE normalization applied, identically here
  # (mint) and in guard-destructive-git.sh/guard-git-push.sh's consume paths -- see that
  # function's own header for why this keeps the eventual argv comparison byte-for-byte rather
  # than a re-parse. The never-list is enforced HERE, before mint, mechanically -- see
  # please_never_list_reason's own header for why this is additional to (not a replacement for)
  # commands/please.md's own agent-followed copy.
  OPEN_MATCHED=0
  OPEN_ARGV=""
  if [ "$MATCHED" -ne 1 ] && [ "$IS_BARE_FORCE" -eq 0 ] && [[ "$TEXT" =~ ^git[[:space:]]+.+$ ]]; then
    OPEN_ARGV="$(pg_argv_canonicalize "$TEXT")"
    if [ -n "$OPEN_ARGV" ]; then
      NEVER_REASON="$(please_never_list_reason "$TEXT")"
      if [ -n "$NEVER_REASON" ]; then
        echo "please-grant: refused -- $NEVER_REASON. No grant minted."
        exit_ok
      fi
      OPEN_MATCHED=1
      MATCHED=1
      ACTION_CLASS="git_command"
      REMOTE="local"
      REF="$(git rev-parse --abbrev-ref HEAD 2>/dev/null)" || REF=""
      [ -n "$REF" ] && [ "$REF" != "HEAD" ] || REF="HEAD"
      FORCE="0"
    fi
  fi

  # --- Non-git open class: task-status (task_status_write) -------------------------------------
  # Reached ONLY after every specific push/GitHub/destructive form AND the open git_command arm
  # above have already failed to match -- none of those forms can ever be mistaken for this one:
  # the literal "task-status " prefix required here is disjoint from every other grammar's own
  # prefix (including git_command's own "git " requirement). This is the FIRST non-git class: it
  # binds to the exact `update-task-status.sh` invocation argv that will execute (operation, task
  # number, target status, session id, and any flags), using the SAME pg_argv_canonicalize +
  # base64 ARGV mechanism the open git_command class already uses and tests against -- no second,
  # looser binding shape. The never-list is enforced HERE, before mint, mechanically, exactly as
  # for the open git_command arm (see please_never_list_reason's own header for why this is
  # additional to, not a replacement for, commands/please.md's own agent-followed copy).
  TASK_STATUS_MATCHED=0
  TASK_STATUS_ARGV=""
  if [ "$MATCHED" -ne 1 ] && [ "$IS_BARE_FORCE" -eq 0 ] && [[ "$TEXT" =~ ^task-status[[:space:]]+(.+)$ ]]; then
    TASK_STATUS_TEXT="${BASH_REMATCH[1]}"
    TASK_STATUS_ARGV="$(pg_argv_canonicalize "$TASK_STATUS_TEXT")"
    if [ -n "$TASK_STATUS_ARGV" ]; then
      NEVER_REASON="$(please_never_list_reason "$TASK_STATUS_TEXT")"
      if [ -n "$NEVER_REASON" ]; then
        echo "please-grant: refused -- $NEVER_REASON. No grant minted."
        exit_ok
      fi
      TASK_STATUS_MATCHED=1
      MATCHED=1
      ACTION_CLASS="task_status_write"
      REMOTE="local"
      REF="$(git rev-parse --abbrev-ref HEAD 2>/dev/null)" || REF=""
      [ -n "$REF" ] && [ "$REF" != "HEAD" ] || REF="HEAD"
      FORCE="0"
    fi
  fi

  if [ "$MATCHED" -ne 1 ]; then
    echo "please-grant: could not parse exactly one request from \"$TEXT\". Accepted push forms:" \
      "'push <remote> <branch>', 'push <branch> to <remote>', 'push tag <name> to <remote>'" \
      "(each with an optional trailing --force-with-lease, and 'push <remote> <branch>'/" \
      "'push <branch> to <remote>' also accept an optional --repo-dir <path> naming a git" \
      "repository nested inside this repository's working tree). Accepted destructive forms:" \
      "'git reset --hard', 'git clean -fd', 'git checkout -- <path>', 'git restore <path>'," \
      "'git stash drop', 'git stash clear', 'git stash'/'git stash push' (stash_revert)," \
      "'git stash pop'/'git stash apply' (stash_pop_foreign)," \
      "'git checkout -f'/'git switch -f'. Accepted GitHub forms:" \
      "'review <owner/repo> <number>' (one review or comment submission; editing an" \
      "already-published one is never grant-authorizable), 'merge <number> [--repo <slug>]" \
      "[--method squash|merge|rebase]', 'retarget <number> to <base-branch> [--repo <slug>]'," \
      "'delete remote branch <name> [--repo <slug>]', 'close <number> [--repo <slug>]'" \
      "(--repo defaults to origin's own slug when omitted). Open form: 'git <any subcommand and" \
      "args>' (the literal 'git ' prefix is required; bound to the exact argv, refused if it" \
      "matches the never-list). Non-git open form: 'task-status <exact update-task-status.sh" \
      "invocation>' (the literal 'task-status ' prefix is required; bound to the exact argv," \
      "refused if it matches the never-list). No grant minted."
    exit_ok
  fi

  if [ "$TARGET_REPO_GIVEN" -eq 1 ] && [ "$ACTION_CLASS" != "push_branch" ]; then
    echo "please-grant: refused -- --repo-dir is only meaningful for a push_branch request" \
      "('push <remote> <branch>' or 'push <branch> to <remote>'); push tag, review, and every" \
      "destructive form have no target-repository meaning. No grant minted."
    exit_ok
  fi

  if [ "$DESTRUCTIVE_MATCHED" -eq 1 ] || [ "${GH_MATCHED:-0}" -eq 1 ] || [ "${OPEN_MATCHED:-0}" -eq 1 ] \
    || [ "${TASK_STATUS_MATCHED:-0}" -eq 1 ]; then
    : # FORCE/REMOTE/REF already set above (destructive sentinels, the gh_review repo/number, or
      # the open git_command/task-status classes' own local-action sentinel); skip the push
      # FORCE logic, which has no meaning for any of these families.
  elif [ "$IS_BARE_FORCE" -eq 1 ]; then
    FORCE="bare"
  elif [ "$IS_LEASE" -eq 1 ]; then
    FORCE="lease"
  else
    FORCE="0"
  fi
fi

[ -n "$MINT_SOURCE" ] && [ -n "$ACTION_CLASS" ] && [ -n "$REMOTE" ] && [ -n "$REF" ] || exit_ok

# --- --repo-dir: resolve both toplevels and enforce containment BEFORE any mint ----------------
# By this point TARGET_REPO_GIVEN=1 implies ACTION_CLASS="push_branch" -- every other form was
# already refused above. Never trusts TARGET_REPO_RAW itself as a path to store; only
# pg_target_repo_resolve's own resolved, absolute toplevel output is ever passed to pg_grant_mint.
if [ "$TARGET_REPO_GIVEN" -eq 1 ]; then
  INVOCATION_TOPLEVEL="$(git rev-parse --show-toplevel 2>/dev/null)" || INVOCATION_TOPLEVEL=""
  TARGET_REPO_RESOLVED="$(pg_target_repo_resolve "$TARGET_REPO_RAW")" || TARGET_REPO_RESOLVED=""
  if [ -z "$INVOCATION_TOPLEVEL" ] || [ -z "$TARGET_REPO_RESOLVED" ]; then
    echo "please-grant: refused -- --repo-dir '${TARGET_REPO_RAW}' could not be resolved to a" \
      "git repository. No grant minted."
    exit_ok
  fi
  if ! pg_repo_contained "$TARGET_REPO_RESOLVED" "$INVOCATION_TOPLEVEL"; then
    echo "please-grant: refused -- --repo-dir must name a git repository nested inside this" \
      "repository's working tree. No grant minted."
    exit_ok
  fi
fi

# HEAD_SHA holds the named ref's own commit for push_branch (REF is always a bare branch name
# here, never a full ref path, for every grammar form above that can reach this branch), and
# HEAD's commit for every other action class. When --repo-dir named a target repository,
# resolve the named ref's commit IN that repository (git -C), mirroring pg_grant_find_match's
# own binding; otherwise resolve against the bare, unqualified repository exactly as before
# this field existed.
if [ "$ACTION_CLASS" = "push_branch" ]; then
  if [ -n "$TARGET_REPO_RESOLVED" ]; then
    HEAD_SHA="$(git -C "$TARGET_REPO_RESOLVED" rev-parse --verify --quiet "refs/heads/${REF}" 2>/dev/null)" || HEAD_SHA=""
  else
    HEAD_SHA="$(git rev-parse --verify --quiet "refs/heads/${REF}" 2>/dev/null)" || HEAD_SHA=""
  fi
elif [ "$ACTION_CLASS" = "push_slice_stack" ]; then
  # "the commit the invocation fast-forwarded it to" is the landing line's own LIVE
  # `refs/heads/<REF>` tip -- the SAME resolution push_branch uses above, never
  # pg_series_pinned_commit (which binds the series' frozen WORK-ref pin, a different ref from
  # the target branch this grant actually authorizes pushing). --stack has no --repo-dir clause
  # of its own, so TARGET_REPO_RESOLVED is never set on this path.
  HEAD_SHA="$(git rev-parse --verify --quiet "refs/heads/${REF}" 2>/dev/null)" || HEAD_SHA=""
elif [ "$ACTION_CLASS" = "push_slice_series" ]; then
  # Neither refs/heads/<ref> (the REF here is a wildcard pattern that resolves to nothing) nor
  # HEAD (which a concurrent commit moves, killing the grant on exactly the case the pin exists
  # to tolerate): the series' own PIN -- the pinned work commit of a cut series, the pinned
  # source commit of a promoted one -- resolved by the SAME library function the matcher calls,
  # from the same document.
  HEAD_SHA="$(pg_series_pinned_commit "$REF" "${TARGET_REPO_RESOLVED:-}" 2>/dev/null)" || HEAD_SHA=""
else
  HEAD_SHA="$(git rev-parse HEAD 2>/dev/null)" || HEAD_SHA=""
fi
[ -n "$HEAD_SHA" ] || exit_ok

# --- Categorical exclusions, checked BEFORE any mint ------------------------------------------
EXCLUDE_REASON="$(pg_categorical_excluded "$ACTION_CLASS" "$REMOTE" "$REF" "$FORCE" 0 0 0 0 0 1)"
if [ -n "$EXCLUDE_REASON" ]; then
  echo "please-grant: refused -- $EXCLUDE_REASON. No grant minted."
  exit_ok
fi

# A bare "force" request is syntactically valid but NEVER mintable (the exclusion check above
# already refuses it for push_branch/push_tag's default-branch and bare-force rules, but a
# non-default-branch bare force is excluded unconditionally too -- belt-and-suspenders in case
# pg_categorical_excluded's bare-force branch is ever narrowed).
if [ "$FORCE" = "bare" ]; then
  echo "please-grant: refused -- bare --force is never grant-authorizable. No grant minted."
  exit_ok
fi

# At most one grant is ever live PER BUCKET: a mint removes only the bucket the class being
# minted belongs to (the series bucket for push_slice_series, the singleton bucket for every
# other class), so this mint never destroys a live grant of an unrelated class minted by another
# session/command. See pg_grant_revoke_scoped's own header for the bucket rule.
pg_grant_revoke_scoped "$ACTION_CLASS" || true

if [ "$ACTION_CLASS" = "push_slice_series" ]; then
  # N grants from ONE typed prompt -- the at-most-one-live convention above is deliberately
  # relaxed for this class alone, and only in the multiplicity it was minted with: every grant
  # in the set is identical in class, remote, ref pattern, force and bound pin, so there is
  # exactly one authorization here, exercised N times. pg_grant_consume deletes each file and
  # records its HMAC, so N grants authorize at most N pushes and never N+1.
  SLICE_MINTED=0
  _slice_i=0
  while [ "$_slice_i" -lt "$SLICE_GRANT_COUNT" ]; do
    _slice_i=$(( _slice_i + 1 ))
    # The per-grant ordinal goes into REQUEST_TEXT, and it is LOAD-BEARING, not decorative.
    # pg_grant_write's HMAC covers the grant body's own field content, and pg_grant_consume
    # records each consumed HMAC in the `.consumed` ledger precisely so re-materialising the
    # bytes cannot re-authorize. N grants with byte-identical fields therefore share one HMAC,
    # and consuming the first would mark the whole set consumed -- measured: the second push of
    # a two-slice series was blocked with one grant still on disk. Varying REQUEST_TEXT, a field
    # that is base64-encoded into the body, covered by the HMAC, and matched on by nothing,
    # makes each grant's HMAC distinct with NO schema change and no change to pg_grant_verify's
    # own exactly-once field list -- which is the whole reason N-grants-from-one-prompt was
    # preferred over a counted-uses field in the first place.
    if GRANT_PATH="$(pg_grant_mint "$ACTION_CLASS" "$REMOTE" "$REF" "$FORCE" "$HEAD_SHA" \
      "${REQUEST_TEXT} [series ${SLICE_SERIES_ID} grant ${_slice_i} of ${SLICE_GRANT_COUNT}]" "$MINT_SOURCE")" \
      && [ -n "$GRANT_PATH" ]; then
      SLICE_MINTED=$(( SLICE_MINTED + 1 ))
    fi
  done
  if [ "$SLICE_MINTED" -lt 1 ]; then
    echo "please-grant: failed to mint a grant (internal error). No grant minted."
    exit_ok
  fi
  SHORT_SHA="${HEAD_SHA:0:7}"
  echo "please-grant: granted ${SLICE_MINTED} series-scoped push(es) of ${REMOTE} ${REF}" \
    "(pinned work commit ${SHORT_SHA}, force=0), expiring in $(pg_grant_expiry_window "$ACTION_CLASS")s." \
    "Each push is consumed one at a time by hooks/guard-git-push.sh; a force form, a ref outside" \
    "${REF}, and any ref in another series are all refused whatever is live. Run each push" \
    "UNDECORATED -- a trailing redirection is counted as a second refspec and a multi-refspec" \
    "push is never grant-authorizable."
  exit_ok
fi

if [ "${OPEN_MATCHED:-0}" -eq 1 ]; then
  GRANT_PATH="$(pg_grant_mint "$ACTION_CLASS" "$REMOTE" "$REF" "$FORCE" "$HEAD_SHA" "$REQUEST_TEXT" "$MINT_SOURCE" "" "$OPEN_ARGV")"
elif [ "${TASK_STATUS_MATCHED:-0}" -eq 1 ]; then
  GRANT_PATH="$(pg_grant_mint "$ACTION_CLASS" "$REMOTE" "$REF" "$FORCE" "$HEAD_SHA" "$REQUEST_TEXT" "$MINT_SOURCE" "" "$TASK_STATUS_ARGV")"
elif [ -n "$TARGET_REPO_RESOLVED" ]; then
  GRANT_PATH="$(pg_grant_mint "$ACTION_CLASS" "$REMOTE" "$REF" "$FORCE" "$HEAD_SHA" "$REQUEST_TEXT" "$MINT_SOURCE" "$TARGET_REPO_RESOLVED")"
else
  GRANT_PATH="$(pg_grant_mint "$ACTION_CLASS" "$REMOTE" "$REF" "$FORCE" "$HEAD_SHA" "$REQUEST_TEXT" "$MINT_SOURCE")"
fi
if [ -z "$GRANT_PATH" ]; then
  echo "please-grant: failed to mint a grant (internal error). No grant minted."
  exit_ok
fi

SHORT_SHA="${HEAD_SHA:0:7}"
case "$ACTION_CLASS" in
  push_branch|push_tag)
    if [ -n "$TARGET_REPO_RESOLVED" ]; then
      echo "please-grant: granted ${ACTION_CLASS} to ${REMOTE} ${REF} (${SHORT_SHA}, force=${FORCE})," \
        "target repository ${TARGET_REPO_RESOLVED}, expires in ${PG_EXPIRY_WINDOW}s. Push via:" \
        "bash .claude/scripts/git-push-granted.sh --remote ${REMOTE} --ref ${REF}" \
        "--repo-dir ${TARGET_REPO_RESOLVED}$( [ "$FORCE" = lease ] && echo ' --force-with-lease' )"
    else
      echo "please-grant: granted ${ACTION_CLASS} to ${REMOTE} ${REF} (${SHORT_SHA}, force=${FORCE})," \
        "expires in ${PG_EXPIRY_WINDOW}s. Push via: bash .claude/scripts/git-push-granted.sh" \
        "--remote ${REMOTE} --ref ${REF}$( [ "$FORCE" = lease ] && echo ' --force-with-lease' )"
    fi
    ;;
  push_slice_stack)
    echo "please-grant: granted one non-force push of the landing line ${REMOTE} ${REF}" \
      "(${SHORT_SHA}, force=0), expires in ${PG_EXPIRY_WINDOW}s. Consumed by" \
      "hooks/guard-git-push.sh the one time this same invocation performs that push; a force" \
      "form or a push of any other branch is refused whatever is live. Push via:" \
      "bash .claude/scripts/git-push-granted.sh --remote ${REMOTE} --ref ${REF}"
    ;;
  gh_review)
    echo "please-grant: granted one submission to ${REMOTE}#${REF} (${SHORT_SHA})," \
      "expires in ${PG_EXPIRY_WINDOW}s. Read the thread's CURRENT state in the same breath as" \
      "the post (gh pr view ${REF} --repo ${REMOTE} --json reviews,reviewDecision) -- a list" \
      "read minutes ago can already be stale. Editing an already-published review or comment" \
      "is refused whatever grant is live."
    ;;
  git_command)
    echo "please-grant: granted git_command (${SHORT_SHA}), expires in ${PG_EXPIRY_WINDOW}s." \
      "Run EXACTLY: git ${OPEN_ARGV}" \
      "-- the echo above is the whole remaining check: guard-destructive-git.sh or" \
      "guard-git-push.sh consume this grant the one time a command that canonicalizes to the" \
      "exact same argv runs (never-list categories and both tamper guards stay unconditionally" \
      "unreachable by this or any grant); any other command text leaves it live, unconsumed," \
      "and expiring in ${PG_EXPIRY_WINDOW}s."
    ;;
  task_status_write)
    echo "please-grant: granted task_status_write (${SHORT_SHA}), expires in ${PG_EXPIRY_WINDOW}s." \
      "/please will run exactly: bash .claude/scripts/${TASK_STATUS_ARGV} after one confirmation" \
      "-- no terminal command of your own. One grant now covers THIS WHOLE INVOCATION's gate" \
      "sequence inside update-task-status.sh: PHASE 0.4 (the lead-call gate) and PHASE 0.6 (the" \
      "landing gate) both check it via the consume-once/check-many primitive" \
      "(pg_grant_consume_argv_once), spent exactly once total, never twice; PHASE 0.5 and both" \
      "tamper guards stay unconditionally unreachable by this or any grant. Any other invocation" \
      "text leaves this grant live, unconsumed, and expiring in ${PG_EXPIRY_WINDOW}s."
    ;;
  merge)
    echo "please-grant: granted merge of ${REMOTE}#${REF} via --${FORCE} (local HEAD ${SHORT_SHA})," \
      "expires in ${PG_EXPIRY_WINDOW}s. Re-read the pull request's CURRENT state in the same" \
      "breath as the merge (gh pr view ${REF} --repo ${REMOTE} --json mergeable,reviewDecision)" \
      "-- a check read minutes ago can already be stale. --admin is never requested at mint" \
      "time: guard-gh-write.sh itself decides, live, whether the execution may add it."
    ;;
  base_retarget)
    echo "please-grant: granted base retarget of ${REMOTE}#${REF%%:*} to ${REF#*:}" \
      "(local HEAD ${SHORT_SHA}), expires in ${PG_EXPIRY_WINDOW}s."
    ;;
  delete_merged_branch)
    echo "please-grant: granted deletion of remote branch ${REMOTE}:${REF} (local HEAD" \
      "${SHORT_SHA}), expires in ${PG_EXPIRY_WINDOW}s. Confirm it is already merged before" \
      "running the delete -- this grant does not check that for you."
    ;;
  close_without_merging)
    echo "please-grant: granted close-without-merging of ${REMOTE}#${REF} (local HEAD" \
      "${SHORT_SHA}), expires in ${PG_EXPIRY_WINDOW}s."
    ;;
  *)
    echo "please-grant: granted ${ACTION_CLASS} on branch ${REF} (${SHORT_SHA})," \
      "expires in ${PG_EXPIRY_WINDOW}s. Run the matching git command directly --" \
      "hooks/guard-destructive-git.sh consumes this grant the one time that command runs."
    ;;
esac

exit_ok
