#!/usr/bin/env bash
# discharge-blocker.sh - The sanctioned, human-invoked writer for a path_exists clears_when
# sentinel, closing the gap context/contracts/route-verdict.md's clears_when vocabulary leaves
# for an external-world condition (e.g. "a remote ref now points at sha X") that neither
# task_status_is nor path_absent can state.
#
# HUMAN-INVOKED ONLY -- mirroring /please's posture (context/standards -- see
# .claude/rules/pr-prohibition.md's "Required Behavior" section for the parallel shape). This
# script is never called by an agent inside an ordinary dispatch: the blocker it discharges is,
# by construction, a fact only a human can have verified (a dependency fix landing in a fork
# the agent cannot poll, a manual sign-off, a third party's own action). An agent that could
# call this unprompted would be asserting the external fact on the human's behalf, which is
# exactly the discharge this script's own identity check exists to prevent happening by
# accident -- it recomputes the blocker's identity from the LIVE handoff rather than trusting
# the caller's say-so, and refuses loudly on any mismatch.
#
# Usage:
#   discharge-blocker.sh <task_number> <blocker_identity>
#
# <task_number>      Bare (unpadded) task/project number.
# <blocker_identity> The 16-hex-character digest to match against the live handoff's
#                     recomputed identity -- the SAME digest
#                     scripts/orchestrate-cycle-postflight.sh's blocker-bearing-partial arm
#                     already attaches to an issues.jsonl entry as tags.blocker_identity, so a
#                     human reads it from that entry (or from the handoff's own blockers[]
#                     content) rather than computing it by hand.
#
# Identity recomputation (reused verbatim, not reinvented, from
# orchestrate-cycle-postflight.sh's existing blocker-bearing-partial arm): for every
# blockers[] element in the task's live .orchestrator-handoff.json, build
# "<phase>|<target-or-description>" for an object element (falling back to .description when
# .target is empty, exactly as that arm does for the same retired-shape reason) or "|<element>"
# for a non-object (string) element; sort the resulting list; join with ","; sha256sum the
# joined string; take the first 16 hex characters. A task with no blockers, or whose recomputed
# digest does not equal <blocker_identity> verbatim, is refused -- no sentinel is written.
#
# On a match, creates (idempotently) specs/{NNN}_{SLUG}/.blocker-discharged-<blocker_identity>,
# a small JSON record (task, blocker_identity, discharged_at) -- not a bare empty file, so a
# later reader can see who/when without cross-referencing anything else -- and logs a
# `kind: win` via issue-record.sh (best-effort, non-fatal: a recording failure never changes
# this script's own exit status). The sentinel's PATH is what
# scripts/lib/transient-blocker-lib.sh's path_exists predicate reads; its CONTENT is
# informational only and is never parsed by the evaluator.
#
# NOT RUNNABLE FROM THE SOURCE STORE: deploy-root-guard.sh (sourced below) fails loudly when
# invoked from agent-system/extensions/core/scripts/. Deploy first (bash
# .claude/scripts/deploy-headless.sh, or the picker's [Reload All]/[Regenerate]), then exercise
# the deployed .claude/scripts/discharge-blocker.sh copy.
#
# Exit codes:
#   0 - Sentinel created (or already existed -- idempotent re-run is not an error).
#   1 - Usage/argument/environment error: missing argument, unresolvable task number, no live
#       handoff to recompute an identity from, or a handoff with no blockers[] at all. Nothing
#       written.
#   2 - Identity mismatch: the recomputed digest does not equal <blocker_identity>. Refused
#       loudly (the whole point of this script); nothing written.

set -euo pipefail

usage() {
  cat >&2 <<'USAGE'
Usage: discharge-blocker.sh <task_number> <blocker_identity>

  <task_number>      Bare (unpadded) task/project number.
  <blocker_identity> The 16-hex-character digest to match against the task's live handoff
                      (see tags.blocker_identity on the matching issues.jsonl entry, or
                      recompute per this script's header).

Exit codes: 0 sentinel created (or already present), 1 usage/argument/environment error
(nothing written), 2 identity mismatch -- refused (nothing written).
See this script's header for the full contract.
USAGE
  exit 1
}

if [ $# -ne 2 ]; then
  usage
fi

task_arg="$1"
identity_arg="$2"

if ! [[ "$task_arg" =~ ^[0-9]+$ ]]; then
  echo "error: <task_number> must be a bare non-negative integer, got: $task_arg" >&2
  exit 1
fi

if ! [[ "$identity_arg" =~ ^[0-9a-f]{16}$ ]]; then
  echo "error: <blocker_identity> must be a 16-hex-character digest, got: $identity_arg" >&2
  exit 1
fi

# --- Paths ---
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/common.sh"
PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"
. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 1
source "${SCRIPT_DIR}/lib/task-lookup-lib.sh"

STATE_FILE="$PROJECT_ROOT/specs/state.json"
task_entry="$(task_lookup_entry "$task_arg" "$STATE_FILE")"
if [ -z "$task_entry" ]; then
  echo "error: task $task_arg does not resolve to any entry in $STATE_FILE (active or archived)" >&2
  exit 1
fi
project_name="$(echo "$task_entry" | jq -r '.project_name // empty')"
if [ -z "$project_name" ]; then
  echo "error: task $task_arg's state.json entry has no project_name" >&2
  exit 1
fi

task_dir_rel="$(task_lookup_dir "$task_arg" "$project_name" "$PROJECT_ROOT")"
TASK_DIR="$PROJECT_ROOT/$task_dir_rel"
if [ ! -d "$TASK_DIR" ]; then
  echo "error: resolved task directory does not exist: $TASK_DIR" >&2
  exit 1
fi

HANDOFF_FILE="$TASK_DIR/.orchestrator-handoff.json"
if [ ! -f "$HANDOFF_FILE" ]; then
  echo "error: no live handoff at $HANDOFF_FILE -- cannot recompute a blocker identity to match against" >&2
  exit 1
fi

handoff="$(cat "$HANDOFF_FILE" 2>/dev/null)" || handoff=""
if [ -z "$handoff" ] || ! echo "$handoff" | jq empty >/dev/null 2>&1; then
  echo "error: $HANDOFF_FILE is missing or not valid JSON" >&2
  exit 1
fi

# Identity recomputation -- byte-for-byte the same jq filter
# orchestrate-cycle-postflight.sh's blocker-bearing-partial arm already uses to attach
# tags.blocker_identity to an issues.jsonl entry; see this script's header for the full
# per-element shape and the retired-shape .description fallback.
recomputed_raw="$(echo "$handoff" | jq -r '[.blockers[]? | if type == "object" then "\(.phase // "")|\(if (.target // "") != "" then .target else (.description // "") end)" else "|" + tostring end] | sort | join(",")')"

if [ -z "$recomputed_raw" ]; then
  echo "error: task $task_arg's live handoff carries no blockers[] entries -- nothing to discharge" >&2
  exit 1
fi

recomputed_identity="$(printf '%s' "$recomputed_raw" | sha256sum | awk '{print substr($1,1,16)}')"

if [ "$recomputed_identity" != "$identity_arg" ]; then
  echo "error: blocker identity mismatch for task $task_arg -- recomputed '$recomputed_identity' from the live handoff, but '$identity_arg' was given. Refusing to create a sentinel: re-derive the identity from the CURRENT handoff (it may have changed since the identity you were given was recorded) rather than retrying with the same value." >&2
  exit 2
fi

SENTINEL="$TASK_DIR/.blocker-discharged-$recomputed_identity"

if [ -f "$SENTINEL" ]; then
  echo "note: sentinel already exists at $SENTINEL -- already discharged, nothing to do" >&2
  exit 0
fi

timestamp="$(common_timestamp_iso)"
jq -c -n --argjson task "$task_arg" --arg identity "$recomputed_identity" --arg ts "$timestamp" \
  '{task: $task, blocker_identity: $identity, discharged_at: $ts}' > "$SENTINEL"

echo "Sentinel created: $SENTINEL"

# Best-effort win log -- never fatal; a recording failure must never change this script's exit
# status (same non-fatal posture every other issue-record.sh call site uses).
bash "${SCRIPT_DIR}/issue-record.sh" --task-dir "$TASK_DIR" --kind win --class "blocker discharged" \
  --severity none --phase other \
  --what-happened "Human-invoked discharge-blocker.sh confirmed an external-world condition and discharged blocker identity $recomputed_identity, creating $SENTINEL." \
  >/dev/null 2>&1 || echo "Note: issue recording failed (non-fatal)" >&2

exit 0
