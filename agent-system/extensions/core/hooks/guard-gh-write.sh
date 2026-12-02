#!/usr/bin/env bash
# guard-gh-write.sh
# PreToolUse hook, registered on matcher "Bash". Governs the OUTWARD GitHub write channel that
# is not a push: submitting a pull-request review, a pull-request comment or an issue comment,
# and mutating one that is already published.
#
# Two responsibilities, mirroring guard-git-push.sh's A/B split and deriving their grant
# constants from the same push-grant-lib.sh, so there is exactly one grant store and exactly one
# tamper-resistant mint path (hooks/please-grant.sh):
#
#   A. SUBMIT (gh pr review / gh pr comment / gh issue comment, and the gh api POST forms):
#      blocked unless a live, verifying, fresh grant of class gh_review names this repo and this
#      number -- consuming that grant. One grant authorizes exactly one submission.
#
#   B. MUTATE an already-published review or comment (gh api -X PUT|PATCH|DELETE against
#      .../reviews/<id>, .../comments/<id>, and the --edit-last forms): blocked
#      UNCONDITIONALLY. No grant exempts it. Published review text is a record other people have
#      already read and may have replied to; an agent that can rewrite it can silently replace a
#      human reviewer's stated position, and the overwrite is invisible to everyone but the
#      edit-history reader. Mutating one is a human action taken knowingly, never an agent's.
#
# Blocks via exit code 2 + stderr (NOT permissionDecision: deny, which is documented-buggy for
# allow-listed Bash commands -- see guard-destructive-git.sh's header for the issue list).
#
# Argv-anchoring reuses guard-git-push.sh's COMMAND_SCAN technique (quote-strip via `sed -z`,
# then comment-strip) VERBATIM and inherits its documented blind spot symmetrically: a QUOTED
# token is invisible to this scan exactly as it is there.
#
# FAIL-CLOSED DIRECTION: a command that matches a write-shaped form but whose repo or number
# this hook cannot resolve is REFUSED, never allowed. Read-shaped gh calls (view, list, checks,
# diff, status, api with no method flag or an explicit -X GET) are not matched at all and never
# reach the grant lookup.

set -uo pipefail

HOOK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB="${HOOK_DIR}/../scripts/lib/push-grant-lib.sh"

INPUT="$(cat 2>/dev/null)" || INPUT=""
TOOL_NAME="$(printf '%s' "$INPUT" | jq -r '.tool_name // ""' 2>/dev/null)" || TOOL_NAME=""
COMMAND="$(printf '%s' "$INPUT" | jq -r '.tool_input.command // empty' 2>/dev/null)" || COMMAND=""

[ "$TOOL_NAME" = "Bash" ] || exit 0
[ -n "$COMMAND" ] || exit 0
[ -r "$LIB" ] || exit 0
# shellcheck source=../scripts/lib/push-grant-lib.sh
source "$LIB" || exit 0

# Same quote-strip (sed -z, slurp mode) then comment-strip (line mode) as guard-git-push.sh.
COMMAND_SCAN=$(printf '%s' "$COMMAND" \
  | sed -z -e 's/"[^"]*"/""/g' -e "s/'[^']*'/''/g" \
  | sed -e 's/\(^\|[[:space:]]\)#.*$//')

# Nothing gh-shaped: not ours.
printf '%s' "$COMMAND_SCAN" | grep -qE '(^|[;&|[:space:]])gh[[:space:]]' || exit 0

# --- Responsibility B: mutation of a published review or comment ------------------------------
# Checked FIRST and with no grant lookup at all, so a live gh_review grant can never be spent on
# an edit. Matches the REST shapes that address an existing object by id, and the gh porcelain
# --edit-last forms.
MUTATION_REASON=""

if printf '%s' "$COMMAND_SCAN" | grep -qE '(-X|--method)[[:space:]]+(PUT|PATCH|DELETE)' \
  && printf '%s' "$COMMAND_SCAN" | grep -qE '(pulls/[0-9]+/reviews/[0-9]+|/reviews/[0-9]+|issues/comments/[0-9]+|pulls/comments/[0-9]+|/comments/[0-9]+)'; then
  MUTATION_REASON="a gh api PUT/PATCH/DELETE against an existing review or comment id"
elif printf '%s' "$COMMAND_SCAN" | grep -qE 'gh[[:space:]]+(pr|issue)[[:space:]]+comment\b' \
  && printf '%s' "$COMMAND_SCAN" | grep -qE '(^|[[:space:]])--edit-last([[:space:]]|$)'; then
  MUTATION_REASON="gh pr/issue comment --edit-last"
fi

if [ -n "$MUTATION_REASON" ]; then
  echo "BLOCKED: ${MUTATION_REASON}." >&2
  echo "Rewriting a PUBLISHED review or comment is never grant-authorizable from an agent." >&2
  echo "The text is a record other people have already read; replacing it can silently" >&2
  echo "overwrite a human reviewer's stated position, visible only in the edit history." >&2
  echo "If the edit is genuinely wanted, a human makes it themselves." >&2
  exit 2
fi

# --- Responsibility A: submitting a new review or comment -------------------------------------
SUBMIT=0
printf '%s' "$COMMAND_SCAN" | grep -qE 'gh[[:space:]]+pr[[:space:]]+review\b' && SUBMIT=1
printf '%s' "$COMMAND_SCAN" | grep -qE 'gh[[:space:]]+(pr|issue)[[:space:]]+comment\b' && SUBMIT=1
if printf '%s' "$COMMAND_SCAN" | grep -qE '(-X|--method)[[:space:]]+POST' \
  && printf '%s' "$COMMAND_SCAN" | grep -qE '(pulls/[0-9]+/(reviews|comments)|issues/[0-9]+/comments)'; then
  SUBMIT=1
fi
[ "$SUBMIT" = "1" ] || exit 0

# Resolve the repo slug: an explicit --repo wins; else the gh api path's own owner/name; else
# origin's URL. Unresolvable => refused (fail-closed), never allowed.
REPO=""
if [[ "$COMMAND_SCAN" =~ --repo[[:space:]]+([A-Za-z0-9._-]+/[A-Za-z0-9._-]+) ]]; then
  REPO="${BASH_REMATCH[1]}"
elif [[ "$COMMAND_SCAN" =~ repos/([A-Za-z0-9._-]+/[A-Za-z0-9._-]+)/ ]]; then
  REPO="${BASH_REMATCH[1]}"
else
  ORIGIN="$(git remote get-url origin 2>/dev/null)" || ORIGIN=""
  if [[ "$ORIGIN" =~ ([A-Za-z0-9._-]+/[A-Za-z0-9._-]+?)(\.git)?$ ]]; then
    REPO="${BASH_REMATCH[1]%.git}"
  fi
fi

# Resolve the pull-request / issue number: the first bare integer after the subcommand, or the
# number inside a gh api path.
NUMBER=""
if [[ "$COMMAND_SCAN" =~ (pulls|issues)/([0-9]+) ]]; then
  NUMBER="${BASH_REMATCH[2]}"
elif [[ "$COMMAND_SCAN" =~ gh[[:space:]]+(pr|issue)[[:space:]]+(review|comment)[[:space:]]+([0-9]+) ]]; then
  NUMBER="${BASH_REMATCH[3]}"
fi

if [ -z "$REPO" ] || [ -z "$NUMBER" ]; then
  echo "BLOCKED: this looks like a GitHub review or comment submission, but the hook could not" >&2
  echo "resolve both the repository ('${REPO:-unresolved}') and the number ('${NUMBER:-unresolved}')." >&2
  echo "An unresolved target is refused rather than allowed (fail-closed): a grant is matched on" >&2
  echo "the exact repo and number, so an unidentifiable target could never match one anyway." >&2
  echo "Re-issue the command with an explicit --repo <owner/name> and the number." >&2
  exit 2
fi

if pg_grant_consume "gh_review" "$REPO" "$NUMBER" "0" "guard-gh-write.sh"; then
  exit 0
fi

echo "BLOCKED: posting to ${REPO}#${NUMBER} has no matching grant." >&2
echo "No grant, an expired grant (${PG_EXPIRY_WINDOW}s window), a different repo or number, or a" >&2
echo "HEAD moved since the mint all produce this same refusal (fail-closed)." >&2
echo "" >&2
echo "Before asking for one, re-read the CURRENT state of the thread in the same breath as the" >&2
echo "post -- a review list read minutes ago can already be stale, and a second reviewer may" >&2
echo "have said something your text would contradict or duplicate:" >&2
echo "    gh pr view ${NUMBER} --repo ${REPO} --json reviews,reviewDecision" >&2
echo "" >&2
echo "To authorize this one submission, a human must type: /please review ${REPO} ${NUMBER}" >&2
exit 2
