#!/usr/bin/env bash
# check-working-tree-residue.sh - Advisory classifier for the repository's own working tree:
# attributes every `git status --porcelain` entry to a class in
# context/standards/working-tree-residue-disposition.md's disposition table, and reports by
# name whatever it cannot attribute. Exists so a genuine piece of uncommitted work, or a new
# residue class nobody has named yet, surfaces by subtraction rather than by a human scanning
# dozens of mixed entries at a glance.
#
# ADVISORY, NOT BLOCKING: this script's own internal failure (a missing dependency, an
# unreadable state.json) exits nonzero; a FINDING -- any attributed class member, or any
# unattributed entry -- never does. A caller invoking this at a cycle boundary (see
# orchestrate-conclusion-roadmap.sh) treats its exit code as "did the check itself run", never
# as a verdict to act on.
#
# CLASSES ATTRIBUTED (see the disposition record for the full per-class writer/disposition):
#   durable-tracked-store  - specs/state.json, specs/archive/state.json, specs/TODO.md,
#                             specs/central-errors.jsonl, specs/events.jsonl (Class 3b), the
#                             root .claude-extensions.json (Class 3d) and .memory/memory-index.json
#                             (Class 3c), and any per-task issues.jsonl/metrics.jsonl/
#                             records/*.jsonl/.decisions.json -- expected to churn as a side
#                             effect of normal operation; NOT a finding (not printed in the
#                             per-class tally's finding count).
#   class-1                - a terminal-status task directory's own .return-meta.json, plan
#                             file, or issues.jsonl showing modified. Should never reach an
#                             unstaged git status after the Class 1 commit-pathspec widening;
#                             appearing at all is a finding (expected only for a task that
#                             completed before that widening was deployed).
#   class-2                - an untracked task directory holding ONLY a bare .return-meta.json
#                             (no plans/reports/summaries yet) -- the task-creation
#                             commit-pathspec gap. A finding for the same reason as Class 1.
#   class-b                - an untracked specs/milestones/<id>-review-handoff.md. A finding
#                             for the same reason.
#   in-flight               - any entry under a task directory whose own state.json status is
#                             NOT terminal (completed/abandoned/expanded) -- a dispatch actively
#                             working this cycle, never residue. NOT a finding.
#   unattributed            - anything this classifier cannot place in a class above. ALWAYS a
#                             finding, printed by name.
#
# Usage: bash agent-system/extensions/core/scripts/check-working-tree-residue.sh [--quiet]
#   --quiet   Print only the summary verdict line and the unattributed entries (the shape a
#             cycle-boundary call site wants).
#
# Exit codes: 0 on a successful run (regardless of findings); nonzero ONLY on the script's own
# internal failure (state.json unreadable, not run from a git work tree, etc).
#
# SUITE-SELECTION NOTE: this script has no entry yet in suite-selection-map.data, so
# verify-touched.sh's selector result for it is __FULL_SWEEP__. Registering the mapping belongs
# to the task that owns suite-selection-map.data this cycle (see
# context/standards/working-tree-residue-disposition.md); not done here.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# Git-aware repo-root resolution (NOT scripts/lib/common.sh's common_repo_root, which assumes a
# fixed deploy depth and resolves wrongly when this script runs from the deeper source-store
# path, agent-system/extensions/core/scripts/, rather than the deployed .claude/scripts/). This
# script's whole job is to read `git status --porcelain`, which is itself repo-root-relative, so
# `git rev-parse --show-toplevel` is both correct and depth-independent at either invocation site.
PROJECT_ROOT="$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel 2>/dev/null)"
if [[ -z "$PROJECT_ROOT" ]]; then
  echo "ERROR: check-working-tree-residue.sh: not inside a git work tree (resolved from $SCRIPT_DIR)" >&2
  exit 2
fi
cd "$PROJECT_ROOT" || exit 2

QUIET="false"
for arg in "$@"; do
  case "$arg" in
    --quiet) QUIET="true" ;;
    *) echo "ERROR: check-working-tree-residue.sh: unrecognized argument: $arg" >&2; exit 2 ;;
  esac
done

STATE_FILE="${PROJECT_ROOT}/specs/state.json"
if [[ ! -f "$STATE_FILE" ]]; then
  echo "ERROR: check-working-tree-residue.sh: specs/state.json not found at $STATE_FILE" >&2
  exit 2
fi

# ─── task_status_for <project_number>: prints the status (active or archived), empty if none ──
task_status_for() {
  local num="$1"
  local s
  s="$(jq -r --argjson n "$num" '.active_projects[]? | select(.project_number == $n) | .status' \
    "$STATE_FILE" 2>/dev/null | head -1)"
  if [[ -z "$s" ]]; then
    local archive_file="${PROJECT_ROOT}/specs/archive/state.json"
    if [[ -f "$archive_file" ]]; then
      s="$(jq -r --argjson n "$num" \
        '[(.archived_projects // [])[], (.completed_projects // [])[]] | .[] | select(.project_number == $n) | .status' \
        "$archive_file" 2>/dev/null | head -1)"
    fi
  fi
  printf '%s' "$s"
}

# ─── task_status_is_terminal <status>: completed/abandoned/expanded, case-insensitive ─────────
task_status_is_terminal() {
  local s
  s="$(printf '%s' "${1:-}" | tr '[:upper:]' '[:lower:]')"
  [[ "$s" == "completed" || "$s" == "abandoned" || "$s" == "expanded" ]]
}

# ─── Durable-tracked-store regex: expected churn, never a finding ─────────────────────────────
DURABLE_STORE_RE='^specs/(state\.json|archive/state\.json|TODO\.md|central-errors\.jsonl|events\.jsonl)$|/(issues|metrics)\.jsonl$|/records/.*\.jsonl$|/\.decisions\.json$|^\.claude-extensions\.json$|^\.memory/memory-index\.json$'

declare -A TALLY=()
declare -a UNATTRIBUTED=()

bump() { TALLY["$1"]=$(( ${TALLY["$1"]:-0} + 1 )); }

classify_one() {
  local raw_status="$1" path="$2"

  if [[ "$path" =~ $DURABLE_STORE_RE ]]; then
    bump "durable-tracked-store"
    return
  fi

  if [[ "$path" =~ ^specs/milestones/[^/]+-review-handoff\.md$ ]]; then
    bump "class-b (finding)"
    return
  fi
  # git reports a WHOLLY untracked directory as one line ending in "/" rather than listing its
  # files individually -- `specs/milestones/` itself when every file in it is new.
  if [[ "$raw_status" == "??" && "$path" == "specs/milestones/" ]]; then
    bump "class-b (finding)"
    return
  fi

  if [[ "$path" =~ ^specs/(archive/)?([0-9]{3})_([^/]+)/ ]]; then
    # Strip leading zeros for jq --argjson (numeric) comparison.
    local num="$((10#${BASH_REMATCH[2]}))"
    local task_dir="specs/${BASH_REMATCH[1]}${BASH_REMATCH[2]}_${BASH_REMATCH[3]}"
    local status
    status="$(task_status_for "$num")"

    if [[ "$raw_status" == "??" ]]; then
      # Class 2 shape: an untracked directory holding ONLY a bare .return-meta.json.
      local entry_count non_meta_count
      entry_count="$(find "$task_dir" -mindepth 1 2>/dev/null | wc -l)"
      non_meta_count="$(find "$task_dir" -mindepth 1 ! -name '.return-meta.json' 2>/dev/null | wc -l)"
      if [[ -f "$task_dir/.return-meta.json" && "$non_meta_count" -eq 0 && "$entry_count" -ge 1 ]]; then
        bump "class-2 (finding)"
        return
      fi
    fi

    if task_status_is_terminal "$status"; then
      bump "class-1 (finding)"
      return
    fi

    bump "in-flight"
    return
  fi

  bump "unattributed (finding)"
  UNATTRIBUTED+=("$path")
}

while IFS= read -r line; do
  [[ -z "$line" ]] && continue
  raw_status="${line:0:2}"
  raw_status="$(printf '%s' "$raw_status" | tr -d ' ')"
  path="${line:3}"
  # A rename line ("R  old -> new") carries the new path after " -> "; classify the new path.
  if [[ "$path" == *" -> "* ]]; then
    path="${path#*-> }"
  fi
  classify_one "$raw_status" "$path"
done < <(git -C "$PROJECT_ROOT" status --porcelain 2>/dev/null)

total_findings=0
for key in "${!TALLY[@]}"; do
  if [[ "$key" == *"(finding)"* ]]; then
    total_findings=$(( total_findings + ${TALLY[$key]} ))
  fi
done

if [[ "$QUIET" != "true" ]]; then
  echo "check-working-tree-residue: per-class tally"
  echo "============================================"
  for key in "${!TALLY[@]}"; do
    printf '  %-28s %d\n' "$key" "${TALLY[$key]}"
  done
  echo ""
fi

if [[ "${#UNATTRIBUTED[@]}" -gt 0 ]]; then
  echo "check-working-tree-residue: ${#UNATTRIBUTED[@]} unattributed entry(ies):"
  for p in "${UNATTRIBUTED[@]}"; do
    echo "    UNATTRIBUTED: $p"
  done
else
  echo "check-working-tree-residue: no unattributed entries."
fi

if [[ "$total_findings" -eq 0 && "${#UNATTRIBUTED[@]}" -eq 0 ]]; then
  echo "check-working-tree-residue: PASS -- clean tree, nothing to attribute."
else
  echo "check-working-tree-residue: ${total_findings} finding(s) across attributed classes, ${#UNATTRIBUTED[@]} unattributed."
fi

exit 0
