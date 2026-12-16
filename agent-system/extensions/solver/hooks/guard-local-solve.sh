#!/usr/bin/env bash
# guard-local-solve.sh - PreToolUse hook (matchers "Bash" and "mcp__lean-lsp__.*"): refuses a
# tool call that would start a solve on this machine while the standing policy puts solving on a
# rented one.
#
# WHY. `default_solve_site: cloud` reaches an agent as text. Text is weighed against a plan's own
# annotation and against each check's own cost, and dozens of five-minute checks can each look too
# small to move while together they hold the operator's machine for a day. This hook is the part of
# the ruling that does not depend on being read.
#
# WHAT IT REFUSES is decided by scripts/lib/local-solve-detect.py; see its header, and the
# repository's own `solve-targets.json` for the targets only that repository can name.
#
# WHO LIFTS IT. Only the operator, by typing `/orchestrate ... --solve-local`, which
# hooks/solve-local-grant.sh records for the session. A command that itself carries
# `--solve-local`, or that names the grant directory, is refused without a grant: an agent may not
# ask on the operator's behalf.
#
# Blocks by exit code 2 with a message on stderr, the same as hooks/validate-load-generator.sh,
# and must be registered BARE (no `2>/dev/null || echo '{}'`), which would turn the refusal into a
# pass. Fails OPEN on every internal error, and is inert where the policy does not resolve to
# `cloud`.
set -uo pipefail

HOOK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${HOOK_DIR}/../scripts/lib"
DETECT="${LIB_DIR}/local-solve-detect.py"
command -v jq >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1 || exit 0
[ -r "$DETECT" ] && [ -r "${LIB_DIR}/solver-offload-policy-lib.sh" ] || exit 0

INPUT="$(cat 2>/dev/null)" || exit 0
[ -n "$INPUT" ] || exit 0

# shellcheck source=../scripts/lib/solver-offload-policy-lib.sh
source "${LIB_DIR}/solver-offload-policy-lib.sh" 2>/dev/null || exit 0
[ "$(solver_offload_default_solve_site 2>/dev/null)" = "cloud" ] || exit 0

SESSION="$(printf '%s' "$INPUT" | jq -r '.session_id // empty' 2>/dev/null)" || SESSION=""
GRANT_DIR="${SOLVE_LOCAL_GRANT_DIR:-${XDG_STATE_HOME:-$HOME/.local/state}/solver-offload/solve-local}"
case "$SESSION" in
  ''|*[!A-Za-z0-9_-]*) ;;
  *) [ -f "${GRANT_DIR}/${SESSION}" ] && exit 0 ;;
esac

COMMAND="$(printf '%s' "$INPUT" | jq -r 'select(.tool_name == "Bash") | .tool_input.command // empty' 2>/dev/null)" || COMMAND=""
WHAT=""
if printf '%s' "$COMMAND" | grep -qE 'solver-offload/solve-local(/|[[:space:]]|$)'; then
  WHAT="a command that touches the local-solve grant"
elif printf '%s' "$COMMAND" | grep -qE '(^|[;&|[:space:]/])check-[a-z-]+\.sh[^;&|]*[[:space:]]--solve-local([[:space:]]|$)'; then
  WHAT="a script asked to solve here with --solve-local"
else
  WHAT="$(printf '%s' "$INPUT" | timeout 5 python3 -I "$DETECT" 2>/dev/null)" || WHAT=""
fi
[ -n "$WHAT" ] || exit 0

cat >&2 <<MSG
BLOCKED: this would solve on the operator's machine (${WHAT}).
Solving belongs on a rented machine: the standing policy says default_solve_site: cloud.

Do this instead:
  1. Commit what is to be solved, as a module of a Lake target. The transport sends the committed tip.
  2. Group the work. Many small checks go in ONE run with --batch-list; "each is cheap" is no reason to stay here.
  3. bash .claude/scripts/solver-offload-run.sh --repo . --package <root package> --target <target> [--batch-list FILE]
  4. Replay the returned artifacts here. 'lake build --no-build <target>' is never blocked.

If it cannot travel, or the provider or the ceiling refuses it, return a blocking user_decision.
Do not look for another way to run it here. Only the operator lifts this, with /orchestrate N --solve-local.
See .claude/context/project/solver/domain/offload-authorization.md, "The Guard".
MSG
exit 2
