#!/usr/bin/env bash
# solve-local-grant.sh - UserPromptSubmit hook: records that the operator asked for local solving.
#
# Two prompts matter, and the match is anchored at the start of the prompt for the reason stated in
# the git extension's hooks/please-grant.sh: a message relayed from another agent arrives wrapped
# in a tag, so it can never begin with a slash command.
#   /orchestrate ... --solve-local   writes the grant for this session
#   /orchestrate ... (no such flag)  removes it, which is what makes the flag per-invocation
# Every other prompt leaves the grant as it is, so a question typed in the middle of a run does not
# end it. Grants older than a day are removed on the way.
#
# Never exits non-zero: a failure here must not stop the operator's own prompt. It degrades to no
# grant, and hooks/guard-local-solve.sh then refuses.
set -uo pipefail
done_ok() { echo '{}'; exit 0; }
command -v jq >/dev/null 2>&1 || done_ok
INPUT="$(cat 2>/dev/null)" || done_ok
PROMPT="$(printf '%s' "$INPUT" | jq -r '.prompt // ""' 2>/dev/null)" || done_ok
SESSION="$(printf '%s' "$INPUT" | jq -r '.session_id // ""' 2>/dev/null)" || done_ok
case "$SESSION" in ''|*[!A-Za-z0-9_-]*) done_ok ;; esac
DIR="${SOLVE_LOCAL_GRANT_DIR:-${XDG_STATE_HOME:-$HOME/.local/state}/solver-offload/solve-local}"
find "$DIR" -maxdepth 1 -type f -mmin +1440 -delete 2>/dev/null
PROMPT="${PROMPT#"${PROMPT%%[![:space:]]*}"}"
case "$PROMPT" in /orchestrate|/orchestrate[[:space:]]*) ;; *) done_ok ;; esac
if printf '%s' "${PROMPT%%$'\n'*}" | grep -qE '[[:space:]]--solve-local([[:space:]]|$)'; then
  mkdir -p "$DIR" 2>/dev/null && date +%s > "${DIR}/${SESSION}" 2>/dev/null
else
  rm -f "${DIR}/${SESSION}" 2>/dev/null
fi
done_ok
