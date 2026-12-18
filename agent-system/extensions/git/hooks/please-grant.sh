#!/usr/bin/env bash
# please-grant.sh — UserPromptSubmit hook: the ONE tamper-resistant mint path for a push grant.
#
# Recognises exactly three literal prompt prefixes -- /please, /tag, /pr -- and mints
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
  *)
    # Covers both "doesn't start with any of the three prefixes" and an agent-relayed message
    # wrapped in <agent-message ...> tags -- neither is one of our three prefixes, so this
    # branch is reached and the hook exits silently with no output and no grant, exactly as the
    # design requires.
    exit_ok
    ;;
esac

# --- /tag, /pr: mint from repo state at prompt time, no free-text parsing -------------------
if [ "$MINT_SOURCE" = "pr" ]; then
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

  if [ "$MATCHED" -ne 1 ]; then
    echo "please-grant: could not parse exactly one request from \"$TEXT\". Accepted push forms:" \
      "'push <remote> <branch>', 'push <branch> to <remote>', 'push tag <name> to <remote>'" \
      "(each with an optional trailing --force-with-lease, and 'push <remote> <branch>'/" \
      "'push <branch> to <remote>' also accept an optional --repo-dir <path> naming a git" \
      "repository nested inside this repository's working tree). Accepted destructive forms:" \
      "'git reset --hard', 'git clean -fd', 'git checkout -- <path>', 'git restore <path>'," \
      "'git stash drop', 'git stash clear', 'git stash'/'git stash push' (stash_revert)," \
      "'git stash pop'/'git stash apply' (stash_pop_foreign)," \
      "'git checkout -f'/'git switch -f'. Accepted GitHub form:" \
      "'review <owner/repo> <number>' (one review or comment submission; editing an" \
      "already-published one is never grant-authorizable). No grant minted."
    exit_ok
  fi

  if [ "$TARGET_REPO_GIVEN" -eq 1 ] && [ "$ACTION_CLASS" != "push_branch" ]; then
    echo "please-grant: refused -- --repo-dir is only meaningful for a push_branch request" \
      "('push <remote> <branch>' or 'push <branch> to <remote>'); push tag, review, and every" \
      "destructive form have no target-repository meaning. No grant minted."
    exit_ok
  fi

  if [ "$DESTRUCTIVE_MATCHED" -eq 1 ] || [ "${GH_MATCHED:-0}" -eq 1 ]; then
    : # FORCE/REMOTE/REF already set above (destructive sentinels, or the gh_review repo/number);
      # skip the push FORCE logic, which has no meaning for either family.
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

# At most one grant is ever live.
pg_grant_revoke || true

if [ -n "$TARGET_REPO_RESOLVED" ]; then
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
  gh_review)
    echo "please-grant: granted one submission to ${REMOTE}#${REF} (${SHORT_SHA})," \
      "expires in ${PG_EXPIRY_WINDOW}s. Read the thread's CURRENT state in the same breath as" \
      "the post (gh pr view ${REF} --repo ${REMOTE} --json reviews,reviewDecision) -- a list" \
      "read minutes ago can already be stale. Editing an already-published review or comment" \
      "is refused whatever grant is live."
    ;;
  *)
    echo "please-grant: granted ${ACTION_CLASS} on branch ${REF} (${SHORT_SHA})," \
      "expires in ${PG_EXPIRY_WINDOW}s. Run the matching git command directly --" \
      "hooks/guard-destructive-git.sh consumes this grant the one time that command runs."
    ;;
esac

exit_ok
