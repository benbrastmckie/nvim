#!/usr/bin/env bash
# postflight-scribe-pass.sh - The mechanical pre-check for the per-task postflight documentation
# pass: matches a completing task's own changed paths against scripts/lib/doc-layers-lib.sh's
# registry and, when at least one declared layer is due, queues exactly one scribe-agent pass.
#
# ANCHORING: called unguarded from BOTH of this task's completion paths (the live `/orchestrate`
# batch postflight, `orchestrate-cycle-postflight.sh`, and the deferred single-task reconcile
# path, `reconcile-task-status.sh`), the same two-call-site shape
# `scripts/postflight-sapience-notes.sh` already uses for the identical reason: this script
# performs its own read of the task directory rather than depending on a value threaded through
# propagation machinery, so both paths reach the same one decision site.
#
# WHAT THIS SCRIPT DOES NOT DO: dispatch scribe-agent itself. A scribe-pass obligation is queued,
# never dispatched synchronously from inside a postflight transition -- no existing postflight
# script dispatches an agent from inside a status-write transition, and this one does not become
# the first. Queuing has TWO independent channels, written together:
#
#   1. A durable, task-directory-local carrier (`<task-dir>/.scribe-pending.json`), which
#      survives an /orchestrate invocation boundary and is the ONLY channel `/scribe N` can read
#      on demand, and the only channel available at all when this script is called from
#      `reconcile-task-status.sh` (which runs entirely outside any multi-task batch invocation
#      and has no `$defect_store` to write into).
#   2. An OPTIONAL same-invocation signal (`aux_pending[task]` inside the caller's own
#      `$defect_store`, passed in via `--defect-store`), written only when the caller has one to
#      offer (the live orchestrate-cycle-postflight.sh path). `orchestrate-cycle-plan.sh`'s next
#      cycle turns this into a real `scribe-pass` aux_dispatch[] row and consumes (deletes) the
#      carrier at that point -- see that script's own scribe-pass case arm.
#
# No escalation-cap machinery: this is a cap on the DUE-LAYER LIST a single queuing writes
# (MAX_DUE_LAYERS below), never a retry/escalation counter across multiple queuings -- a
# scribe-pass obligation is queued at most once per carrier write and is never re-queued on
# failure (see the implementation plan's own Decisions section).
#
# Usage:
#   postflight-scribe-pass.sh --task-dir PATH --task N [--session-id S] [--phase P]
#                              [--dispatch-seq N] [--defect-store PATH] [--dry-run]
#
# Changed-path source: <task-dir>/.return-meta.json's top-level `modified_files` array (the same
# agent-self-reported field the commit-staging pipeline already uses -- see
# context/standards/git-staging-scope.md). Absent, empty, or unreadable `modified_files` is
# read as "nothing to match" and this script exits 0 having written nothing -- never a hard
# failure, and never a fall back to a git-log derivation (a self-reported list is the one
# changed-path source every other `modified_files` consumer in this codebase already trusts).
#
# Exit codes: ALWAYS 0. Every failure mode (missing task dir, unreadable .return-meta.json, a
# `doc_layers_resolve`/`doc_layers_match` error, a `$defect_store` write failure) is logged via
# `issue-record.sh`, non-fatally, and this script still exits 0 -- a documentation pre-check must
# never fail the postflight transition it is called from. A caller invokes this unconditionally,
# with no `|| ...` guard needed, though one is harmless.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/common.sh"
PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"
# shellcheck disable=SC1091
. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 0

# Cwd-independent manifest root resolution (same D6 discipline run-task-observers.sh states for
# itself): never inherit doc-layers-lib.sh's own bare relative default, so a caller whose CWD is
# not the repo root (or a sandbox fixture exercising this script from any cwd) still resolves
# the same tree.
: "${ROUTE_MANIFEST_ROOT:="${PROJECT_ROOT}/.claude"}"
export ROUTE_MANIFEST_ROOT
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/doc-layers-lib.sh"

# The due-layer-count cap (Decisions: "a due-layer-count cap in the pre-check, not maxTurns").
# Overridable only for test fixtures -- there is no operator-facing flag, deliberately: this is
# an internal cost ceiling, not a user-tunable knob.
MAX_DUE_LAYERS="${SCRIBE_PASS_MAX_DUE_LAYERS:-5}"

usage() {
  cat >&2 <<'USAGE'
Usage: postflight-scribe-pass.sh --task-dir PATH --task N [--session-id S] [--phase P]
                                  [--dispatch-seq N] [--defect-store PATH] [--dry-run]

Required:
  --task-dir PATH     The task directory holding .return-meta.json (used verbatim).
  --task N            Task number (unpadded), used in issue-record.sh --what-happened text and
                       in the aux_pending[task] key when --defect-store is given.

Optional:
  --session-id S      Forwarded to issue-record.sh --session.
  --phase P           Forwarded to issue-record.sh --phase.
  --dispatch-seq N    Forwarded to issue-record.sh --dispatch-seq.
  --defect-store PATH The caller's own resolved per-invocation runtime file (loop-guard file or
                       multi-state file). When given and the file exists, also writes
                       aux_pending[task] = {kind: "scribe-pass", due_layers: [...]} into it, so
                       the SAME /orchestrate invocation's next cycle can emit the aux_dispatch[]
                       row immediately rather than waiting for a later /scribe N.
  --dry-run            Print what would be written; write nothing.

Exit codes: always 0 (see this script's own header for the non-fatal-everywhere contract).
USAGE
}

TASK_DIR=""
TASK_NUMBER=""
SESSION_ID=""
PHASE=""
DISPATCH_SEQ=""
DEFECT_STORE=""
DRY_RUN="false"

while [ "$#" -gt 0 ]; do
  case "$1" in
    --task-dir) TASK_DIR="${2:-}"; shift 2 ;;
    --task) TASK_NUMBER="${2:-}"; shift 2 ;;
    --session-id) SESSION_ID="${2:-}"; shift 2 ;;
    --phase) PHASE="${2:-}"; shift 2 ;;
    --dispatch-seq) DISPATCH_SEQ="${2:-}"; shift 2 ;;
    --defect-store) DEFECT_STORE="${2:-}"; shift 2 ;;
    --dry-run) DRY_RUN="true"; shift ;;
    --help|-h) usage; exit 0 ;;
    *) echo "postflight-scribe-pass.sh: unrecognized argument: $1" >&2; usage; exit 0 ;;
  esac
done

if [ -z "$TASK_DIR" ] || [ -z "$TASK_NUMBER" ]; then
  echo "postflight-scribe-pass.sh: --task-dir and --task are required" >&2
  usage
  exit 0
fi

_record_issue() {
  local class="$1" severity="$2" what="$3"
  [ "$DRY_RUN" = "true" ] && { echo "[scribe-pass] [dry-run] would record issue (${class}): ${what}" >&2; return 0; }
  local args=(--task-dir "$TASK_DIR" --kind issue --class "$class" --severity "$severity" \
    --what-happened "$what")
  [ -n "$SESSION_ID" ] && args+=(--session "$SESSION_ID")
  [ -n "$PHASE" ] && args+=(--phase "$PHASE")
  [ -n "$DISPATCH_SEQ" ] && args+=(--dispatch-seq "$DISPATCH_SEQ")
  bash "${SCRIPT_DIR}/issue-record.sh" "${args[@]}" >/dev/null 2>&1 \
    || echo "Note: issue recording failed (non-fatal)" >&2
}

return_meta="${TASK_DIR}/.return-meta.json"
if [ ! -f "$return_meta" ]; then
  exit 0
fi

mapfile -t changed_paths < <(jq -r '.modified_files // [] | .[]' "$return_meta" 2>/dev/null)
if [ "${#changed_paths[@]}" -eq 0 ]; then
  exit 0
fi

due_lines="$(doc_layers_resolve 2>/dev/null | doc_layers_match "${changed_paths[@]}" 2>/dev/null)" || due_lines=""
if [ -z "$due_lines" ]; then
  exit 0
fi

# Build the due_layers JSON array ({ext_name, layer_id} pairs) and apply the cap.
due_layers_full_json="$(printf '%s\n' "$due_lines" | awk -F'\t' '{print $2"\t"$3}' | \
  jq -R -s -c '[split("\n")[] | select(length > 0) | split("\t") | {ext_name: .[0], layer_id: .[1]}]' 2>/dev/null)" \
  || due_layers_full_json="[]"

total_due="$(echo "$due_layers_full_json" | jq 'length' 2>/dev/null)" || total_due=0
if [ "$total_due" -gt "$MAX_DUE_LAYERS" ]; then
  due_layers_json="$(echo "$due_layers_full_json" | jq -c --argjson n "$MAX_DUE_LAYERS" '.[0:$n]')"
  overflow_json="$(echo "$due_layers_full_json" | jq -c --argjson n "$MAX_DUE_LAYERS" '.[$n:]')"
  overflow_ids="$(echo "$overflow_json" | jq -r '[.[] | (.ext_name + ":" + .layer_id)] | join(", ")')"
  _record_issue "due-layer cap exceeded" "minor" \
    "postflight-scribe-pass.sh: task ${TASK_NUMBER} matched ${total_due} due documentation layer(s), exceeding MAX_DUE_LAYERS=${MAX_DUE_LAYERS}; forwarding only the first ${MAX_DUE_LAYERS} and logging the remainder: ${overflow_ids}"
else
  due_layers_json="$due_layers_full_json"
fi

if [ "$DRY_RUN" = "true" ]; then
  echo "[scribe-pass] [dry-run] would write ${TASK_DIR}/.scribe-pending.json with due_layers=${due_layers_json}" >&2
  [ -n "$DEFECT_STORE" ] && echo "[scribe-pass] [dry-run] would write aux_pending[${TASK_NUMBER}] into ${DEFECT_STORE}" >&2
  exit 0
fi

written_at="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
pending_file="${TASK_DIR}/.scribe-pending.json"
if ! jq -n -c --argjson task "$TASK_NUMBER" --argjson due "$due_layers_json" --arg ts "$written_at" \
  '{task: $task, due_layers: $due, written_at: $ts}' > "${pending_file}.tmp" 2>/dev/null; then
  _record_issue "orchestration defect" "costly" \
    "postflight-scribe-pass.sh: failed to build .scribe-pending.json for task ${TASK_NUMBER} (jq error)"
  rm -f "${pending_file}.tmp"
  exit 0
fi
mv "${pending_file}.tmp" "$pending_file"

if [ -n "$DEFECT_STORE" ] && [ -f "$DEFECT_STORE" ]; then
  if jq --arg t "$TASK_NUMBER" --argjson due "$due_layers_json" \
    '.aux_pending[$t] = {kind: "scribe-pass", due_layers: $due}' \
    "$DEFECT_STORE" > "${DEFECT_STORE}.tmp" 2>/dev/null; then
    mv "${DEFECT_STORE}.tmp" "$DEFECT_STORE"
  else
    rm -f "${DEFECT_STORE}.tmp"
    _record_issue "orchestration defect" "minor" \
      "postflight-scribe-pass.sh: failed to write aux_pending[${TASK_NUMBER}] into ${DEFECT_STORE} (jq error) -- the durable .scribe-pending.json carrier was still written, so /scribe ${TASK_NUMBER} can still pick this up on demand"
  fi
fi

exit 0
