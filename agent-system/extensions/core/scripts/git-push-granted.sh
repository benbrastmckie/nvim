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
#       [--session <sid>] [--repo-dir <path>] [--revoke] [--help]
#
# --revoke deletes every live grant and exits 0 (used by /tag cancel paths so a
# cancelled flow does not leave a live grant for the rest of the 600s window).
#
# --repo-dir <path>: the push itself (and every other repository-scoped git call below) runs
# inside <path> via `git -C`, while the grant lookup always stays in THIS repository's own
# store -- PROJECT_ROOT stays the unconditional `cd` target below, never <path>, because
# pg_grant_dir() is CWD-relative and the store-siting decision keeps it sited in the invocation
# (parent) repository. <path> must resolve to a git repository nested inside this repository's
# working tree; re-checked here via pg_repo_contained rather than trusted from the grant.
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
    [--session <sid>] [--repo-dir <path>] [--revoke] [--help]

Pushes exactly the (remote, ref) pair a live, matching, unconsumed grant authorizes, consuming
that grant. Refuses (exit 2) on any categorical exclusion or missing/invalid/mismatched grant --
never infers or widens the request. --tag selects ACTION_CLASS=push_tag matching (the grant's
own REF field is the literal pattern "refs/tags/*" for a tag grant; this flag tells the wrapper
which ACTION_CLASS to match against, it is not itself part of the pushed refspec). --repo-dir
<path> names the git repository the push itself runs inside -- a git repository nested inside
this repository's working tree (e.g. a vendored dependency checkout) -- while the grant lookup
itself always stays in this repository's own store; see the PROJECT_ROOT comment below for why.
USAGE
  exit 1
}

remote=""
ref=""
force="0"
is_tag=0
session_id=""
do_revoke=0
target_repo_raw=""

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
    --repo-dir) [ "$#" -ge 2 ] || usage; target_repo_raw="$2"; shift 2 ;;
    --revoke) do_revoke=1; shift ;;
    -h|--help) usage ;;
    *) echo "ERROR: unknown argument: $1" >&2; usage ;;
  esac
done

# Keep this unconditional. pg_grant_dir()'s DEFAULT now self-anchors on a single root
# (push-grant-lib.sh's pg_project_root, resolved from the library's own file location, never
# CWD) rather than the bare CWD-relative default this comment used to describe -- store siting
# no longer strictly NEEDS this `cd` to land in the right repository. It stays unconditional
# anyway, for two reasons that are independent of store siting: (1) PUSH_GRANT_DIR, when an
# operator sets it, is still consumed CWD-relative exactly as before, so a caller invoked with a
# different CWD under that override would otherwise silently diverge; (2) every bare
# (non-GIT_T-prefixed) git call below (pg_categorical_excluded's ref lookups, the
# invocation_toplevel resolution) is meant to read THIS invocation repository's state, not
# wherever an unrelated CWD happens to be. A target repository named by --repo-dir is reached via
# `git -C "$target_repo"` on every repository-scoped call below instead; do not "simplify" this
# into a conditional `cd "$target_repo"`, which would relocate the grant store into the target.
cd "$PROJECT_ROOT" || exit 2

if [ "$do_revoke" -eq 1 ]; then
  # PG_REVOKE_ALL reproduces pg_grant_revoke's own delete-everything-of-every-class behaviour
  # (DONE WHEN #2: explicit --revoke still deletes every grant of every class), via the scoped
  # function instead of the bare primitive so an explicit --revoke also names each deleted grant
  # on stdout and records it as a push_grant_revoked audit event, same as a mint-time revoke.
  pg_grant_revoke_scoped "$PG_REVOKE_ALL"
  echo "git-push-granted.sh: all live grants revoked."
  exit 0
fi

[ -n "$remote" ] && [ -n "$ref" ] || usage

# --repo-dir: resolve both toplevels and enforce containment, re-checked here rather than
# trusted from the grant -- the same boundary the mint path (please-grant.sh) enforces. Never
# trusts target_repo_raw itself as a path to store; only pg_target_repo_resolve's own resolved,
# absolute toplevel output is ever passed to pg_grant_consume or used in a `git -C` call.
target_repo=""
if [ -n "$target_repo_raw" ]; then
  invocation_toplevel="$(git rev-parse --show-toplevel 2>/dev/null)" || invocation_toplevel=""
  target_repo="$(pg_target_repo_resolve "$target_repo_raw")" || target_repo=""
  if [ -z "$invocation_toplevel" ] || [ -z "$target_repo" ]; then
    echo "ERROR: --repo-dir '${target_repo_raw}' could not be resolved to a git repository." >&2
    exit 2
  fi
  if ! pg_repo_contained "$target_repo" "$invocation_toplevel"; then
    echo "ERROR: --repo-dir must name a git repository nested inside this repository's working" \
      "tree." >&2
    exit 2
  fi
fi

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

# GIT_T: the `git -C` prefix for every repository-scoped call below -- empty (bare git) when no
# --repo-dir was given, so the default path stays byte-identical to before this field existed.
GIT_T=()
[ -n "$target_repo" ] && GIT_T=(-C "$target_repo")

if [ -n "$target_repo" ]; then
  pg_grant_consume "$ACTION_CLASS" "$remote" "$MATCH_REF" "$force" "git-push-granted.sh" "$target_repo" && CONSUME_OK=1 || CONSUME_OK=0
else
  pg_grant_consume "$ACTION_CLASS" "$remote" "$MATCH_REF" "$force" "git-push-granted.sh" && CONSUME_OK=1 || CONSUME_OK=0
fi

# Series-scoped slice-branch grant (push_slice_series): a slice/<series>/<id> ref may also be
# authorized by a grant minted for the whole series from one typed `/slice --pr`. Mirrors
# guard-git-push.sh's own arm (hooks/guard-git-push.sh) -- tried only AFTER the class-specific
# push_branch lookup above has failed, so no existing push_branch grant's own matching behaviour
# changes. Gated explicitly (not just left to pg_grant_find_match's own internal matching) on a
# non-force push to a ref that is actually slice-shaped, so no other push can reach this class;
# pg_categorical_excluded above has already refused every force form for push_slice_series
# unconditionally, so this is belt-and-suspenders, not the only gate.
if [ "$CONSUME_OK" -ne 1 ] && [ "$ACTION_CLASS" = "push_branch" ] && [ "$force" = "0" ] \
  && pg_series_id_from_ref "$ref" >/dev/null 2>&1; then
  if [ -n "$target_repo" ]; then
    pg_grant_consume push_slice_series "$remote" "$MATCH_REF" "$force" "git-push-granted.sh" "$target_repo" && CONSUME_OK=1
  else
    pg_grant_consume push_slice_series "$remote" "$MATCH_REF" "$force" "git-push-granted.sh" && CONSUME_OK=1
  fi
fi

# Landing-line grant (push_slice_stack): a push of the series' own TARGET branch -- an ordinary,
# non-slice-shaped ref -- may be authorized by a grant minted for that one landing push alone by
# a typed `/slice --stack`. Tried only AFTER the class-specific push_branch lookup and the
# push_slice_series lookup above have both failed, so neither's own matching behaviour changes.
# pg_categorical_excluded above has already run unconditionally before any lookup, and this
# class's own bound FORCE is always "0" at mint time (push-grant-lib.sh never writes it any
# other value for this class), so a force push can never match here whatever is live. No
# pg_series_id_from_ref pre-filter is needed here (unlike the push_slice_series arm above):
# pg_grant_consume's own exact-ref match against the bound landing-line ref already excludes
# every other ref, mirroring the guard's own arm in hooks/guard-git-push.sh.
if [ "$CONSUME_OK" -ne 1 ] && [ "$ACTION_CLASS" = "push_branch" ] && [ "$force" = "0" ]; then
  if [ -n "$target_repo" ]; then
    pg_grant_consume push_slice_stack "$remote" "$MATCH_REF" "$force" "git-push-granted.sh" "$target_repo" && CONSUME_OK=1
  else
    pg_grant_consume push_slice_stack "$remote" "$MATCH_REF" "$force" "git-push-granted.sh" && CONSUME_OK=1
  fi
fi

if [ "$CONSUME_OK" -ne 1 ]; then
  if pg_series_id_from_ref "$ref" >/dev/null 2>&1; then
    echo "ERROR: no matching, fresh, verifying grant for ${ACTION_CLASS} ${remote} ${MATCH_REF}" \
      "(force=${force})$( [ -n "$target_repo" ] && echo " in target repository ${target_repo}" )." \
      "Run /slice --pr first to mint a push_slice_series grant for this series." >&2
  else
    echo "ERROR: no matching, fresh, verifying grant for ${ACTION_CLASS} ${remote} ${MATCH_REF}" \
      "(force=${force})$( [ -n "$target_repo" ] && echo " in target repository ${target_repo}" )." \
      "Run /please push ${remote} ${ref}$( [ "$force" = lease ] && echo ' --force-with-lease' )" \
      "$( [ -n "$target_repo" ] && echo "--repo-dir ${target_repo} " )first." >&2
    echo "Alternatively, if this is a stack's landing-line push, run /slice --stack first to" \
      "mint a push_slice_stack grant for it." >&2
  fi
  exit 2
fi

PUSH_ARGS=(push "$remote" "$ref")
[ "$force" = "lease" ] && PUSH_ARGS+=(--force-with-lease)

if ! git "${GIT_T[@]}" "${PUSH_ARGS[@]}"; then
  echo "ERROR: git push failed after the grant was already consumed. The grant is gone; a new" >&2
  echo "/please request is required to retry." >&2
  exit 2
fi

# Track the pushed branch, as `git push -u` would, so branch-aware tools (lazygit's pull-request
# markers among them) can resolve its remote. Set after the push, not as a push flag, so the push
# command the grant was minted for is unchanged. Repoint-and-report: a different prior upstream
# is named rather than hidden; a tracking failure is reported on stderr rather than swallowed.
# Never fatal either way -- the push already succeeded and the grant is already consumed. Every
# repository-scoped call here is prefixed with GIT_T (empty, i.e. bare, when no --repo-dir was
# given) so this tracking logic runs against the TARGET repository, not the invocation one.
if [ "${is_tag:-0}" != 1 ] && git "${GIT_T[@]}" show-ref --verify --quiet "refs/heads/${ref}"; then
  prior_upstream="$(git "${GIT_T[@]}" rev-parse --abbrev-ref --symbolic-full-name "${ref}@{u}" 2>/dev/null || true)"
  if git "${GIT_T[@]}" branch --set-upstream-to="${remote}/${ref}" "$ref" >/dev/null 2>&1; then
    if [ -n "$prior_upstream" ] && [ "$prior_upstream" != "${remote}/${ref}" ]; then
      echo "git-push-granted.sh: ${ref} repointed from tracking ${prior_upstream} to ${remote}/${ref}."
    fi
  else
    echo "git-push-granted.sh: WARNING -- push succeeded but setting ${ref} to track" \
      "${remote}/${ref} failed; the grant is already consumed, so set it manually with" \
      "'git branch --set-upstream-to=${remote}/${ref} ${ref}' if needed." >&2
  fi
fi

if [ -n "$target_repo" ]; then
  echo "git-push-granted.sh: pushed ${remote} ${ref} (force=${force}) in target repository" \
    "${target_repo}."
else
  echo "git-push-granted.sh: pushed ${remote} ${ref} (force=${force})."
fi
exit 0
