#!/usr/bin/env bash
# git-push-granted.sh — the sanctioned, explicit-argument wrapper for a consent-gated git push.
#
# Shaped on git-commit-scoped.sh: SCRIPT_DIR resolution, lib/common.sh, common_repo_root,
# deploy-root-guard.sh -- this script, like git-commit-scoped.sh, MUST run from a deployed tree
# (.claude/scripts/ or .opencode/scripts/), never the source store directly.
#
# IMPORTANT DIVERGENCE from git-commit-scoped.sh's mutex: that script fails OPEN on a lock
# acquire failure (proceeds unserialized), reasoning the worst residual case is a safe
# index.lock race. This wrapper has no such safe residual -- every verification step here
# (grant lookup, HMAC check, categorical exclusion) FAILS CLOSED: any read/verify/lock problem
# refuses the push rather than proceeding. Do not inherit git-commit-scoped.sh's fail-open
# direction into this file.
#
# Usage:
#   git-push-granted.sh --remote <name> --ref <branch-or-tag> [--force-with-lease] [--tag] \
#       [--session <sid>] [--revoke] [--help]
#
# --revoke deletes every live grant and exits 0 (used by /merge and /tag cancel paths so a
# cancelled flow does not leave a live grant for the rest of the 600s window).
#
# Exit codes:
#   0 - push performed (grant consumed) or --revoke completed
#   1 - usage error
#   2 - refused: no matching grant, categorically excluded, or the push itself failed
#
# Tracking: a branch push (never a tag push) is left tracking the ref it was pushed to, as
# `git push -u` would -- set via a post-push `git branch --set-upstream-to`, not a push flag, so
# the push command the grant was minted for stays exactly what the grant verified. Policy is
# repoint-and-report: an existing, different upstream is repointed to the new one and the
# repoint is named on stdout; the ordinary already-tracking-the-same-ref and first-ever-push
# cases stay quiet. A tracking failure after the push has already landed is reported on stderr
# and is never fatal -- the push already succeeded and the grant is already consumed, so there
# is no way to retry the whole operation as a unit.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/common.sh"
PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"
. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 1
source "${SCRIPT_DIR}/lib/push-grant-lib.sh" || { echo "ERROR: push-grant-lib.sh unavailable" >&2; exit 1; }

usage() {
  cat >&2 <<'USAGE'
Usage: git-push-granted.sh --remote <name> --ref <branch-or-tag> [--force-with-lease] [--tag] \
    [--session <sid>] [--revoke] [--help]

Pushes exactly the (remote, ref) pair a live, matching, unconsumed grant authorizes, consuming
that grant. Refuses (exit 2) on any categorical exclusion or missing/invalid/mismatched grant --
never infers or widens the request. --tag selects ACTION_CLASS=push_tag matching (the grant's
own REF field is the literal pattern "refs/tags/*" for a tag grant; this flag tells the wrapper
which ACTION_CLASS to match against, it is not itself part of the pushed refspec).
USAGE
  exit 1
}

remote=""
ref=""
force="0"
is_tag=0
session_id=""
do_revoke=0

# shellcheck disable=SC2034  # --session's session_id is accepted and documented in usage()
# for CLI interface consistency with other commands' --session flag; not currently read by this
# script's own grant-check logic (push-grant-lib.sh resolves the active grant independently of
# this value).
while [ "$#" -gt 0 ]; do
  case "$1" in
    --remote) [ "$#" -ge 2 ] || usage; remote="$2"; shift 2 ;;
    --ref) [ "$#" -ge 2 ] || usage; ref="$2"; shift 2 ;;
    --force-with-lease) force="lease"; shift ;;
    --tag) is_tag=1; shift ;;
    --session) [ "$#" -ge 2 ] || usage; session_id="$2"; shift 2 ;;
    --revoke) do_revoke=1; shift ;;
    -h|--help) usage ;;
    *) echo "ERROR: unknown argument: $1" >&2; usage ;;
  esac
done

cd "$PROJECT_ROOT" || exit 2

if [ "$do_revoke" -eq 1 ]; then
  pg_grant_revoke
  echo "git-push-granted.sh: all live grants revoked."
  exit 0
fi

[ -n "$remote" ] && [ -n "$ref" ] || usage

ACTION_CLASS="push_branch"
MATCH_REF="$ref"
if [ "$is_tag" -eq 1 ]; then
  ACTION_CLASS="push_tag"
  MATCH_REF="refs/tags/${ref}"
fi

# Categorical exclusions, checked before any grant lookup -- refuse ambiguous/excluded requests
# rather than inferring around them (the V2/V3/V4 "refuse ambiguous input" precedent).
EXCLUDE_REASON="$(pg_categorical_excluded "$ACTION_CLASS" "$remote" "$MATCH_REF" "$force" 0 0 0 0 0 1)"
if [ -n "$EXCLUDE_REASON" ]; then
  echo "ERROR: refused -- $EXCLUDE_REASON" >&2
  exit 2
fi

if ! pg_grant_consume "$ACTION_CLASS" "$remote" "$MATCH_REF" "$force" "git-push-granted.sh"; then
  echo "ERROR: no matching, fresh, verifying grant for ${ACTION_CLASS} ${remote} ${MATCH_REF}" \
    "(force=${force}). Run /please push ${remote} ${ref}$( [ "$force" = lease ] && echo ' --force-with-lease' ) first." >&2
  exit 2
fi

PUSH_ARGS=(push "$remote" "$ref")
[ "$force" = "lease" ] && PUSH_ARGS+=(--force-with-lease)

if ! git "${PUSH_ARGS[@]}"; then
  echo "ERROR: git push failed after the grant was already consumed. The grant is gone; a new" >&2
  echo "/please request is required to retry." >&2
  exit 2
fi

# Track the pushed branch, as `git push -u` would, so branch-aware tools (lazygit's pull-request
# markers among them) can resolve its remote. Set after the push, not as a push flag, so the push
# command the grant was minted for is unchanged. Repoint-and-report: a different prior upstream
# is named rather than hidden; a tracking failure is reported on stderr rather than swallowed.
# Never fatal either way -- the push already succeeded and the grant is already consumed.
if [ "${is_tag:-0}" != 1 ] && git show-ref --verify --quiet "refs/heads/${ref}"; then
  prior_upstream="$(git rev-parse --abbrev-ref --symbolic-full-name "${ref}@{u}" 2>/dev/null || true)"
  if git branch --set-upstream-to="${remote}/${ref}" "$ref" >/dev/null 2>&1; then
    if [ -n "$prior_upstream" ] && [ "$prior_upstream" != "${remote}/${ref}" ]; then
      echo "git-push-granted.sh: ${ref} repointed from tracking ${prior_upstream} to ${remote}/${ref}."
    fi
  else
    echo "git-push-granted.sh: WARNING -- push succeeded but setting ${ref} to track" \
      "${remote}/${ref} failed; the grant is already consumed, so set it manually with" \
      "'git branch --set-upstream-to=${remote}/${ref} ${ref}' if needed." >&2
  fi
fi

echo "git-push-granted.sh: pushed ${remote} ${ref} (force=${force})."
exit 0
