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
#   class-b                - an untracked specs/milestones/<id>-review-handoff.md or
#                             specs/goals/<gid>-review-handoff.md. A finding for the same
#                             reason.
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

# ─── Tracked-shape scan: deploy-tree-first lib resolution ──────────────────────────────────────
# Mirrors every other consumer of scripts/lib/runtime-file-patterns.sh (check-runtime-file-
# tracking.sh, test-runtime-file-tracking.sh): try the deployed tree first, fall back to the
# source store. This is DELIBERATE, not a shortcut: the tracked-shape scan below must see
# whichever lib version is ACTUALLY DEPLOYED right now, so a shape the deployed lib does not yet
# recognize as ephemeral (e.g. `progress/` before its own redeploy lands) is correctly reported as
# unattributed, and the same shape goes quiet the moment the deploy that adds it actually lands --
# never a hardcoded assumption about which tree root this script itself happens to run from.
_TWR_SELF_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
_TWR_PROJECT_ROOT="$(git -C "$_TWR_SELF_DIR" rev-parse --show-toplevel 2>/dev/null)"
RUNTIME_LIB=""
if [[ -n "$_TWR_PROJECT_ROOT" ]]; then
  for _twr_root in "$_TWR_PROJECT_ROOT/.claude" "$_TWR_PROJECT_ROOT/agent-system/extensions/core"; do
    _twr_candidate="$_twr_root/scripts/lib/runtime-file-patterns.sh"
    if [[ -f "$_twr_candidate" ]]; then
      RUNTIME_LIB="$_twr_candidate"
      break
    fi
  done
fi
if [[ -n "$RUNTIME_LIB" ]]; then
  # shellcheck disable=SC1090,SC1091
  source "$RUNTIME_LIB"
fi
unset _TWR_SELF_DIR _TWR_PROJECT_ROOT _twr_root _twr_candidate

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

  if [[ "$path" =~ ^specs/(milestones|goals)/[^/]+-review-handoff\.md$ ]]; then
    bump "class-b (finding)"
    return
  fi
  # git reports a WHOLLY untracked directory as one line ending in "/" rather than listing its
  # files individually -- `specs/milestones/` itself when every file in it is new.
  if [[ "$raw_status" == "??" && "$path" == "specs/milestones/" ]]; then
    bump "class-b (finding)"
    return
  fi
  if [[ "$raw_status" == "??" && "$path" == "specs/goals/" ]]; then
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

# ═════════════════════════════════════════════════════════════════════════════════════════════
# Tracked-shape scan (the `git ls-files` axis, distinct from the `git status --porcelain` axis
# above). Closes the committed-artifact blind spot: `progress/` reached ~3,981 tracked files
# unnoticed because Check B (scripts/check-runtime-file-tracking.sh) scans only for names ALREADY
# enumerated in the lib, and the git-status scan above only sees UNCOMMITTED entries -- the
# moment a new, unclassified artifact gets committed, it vanishes from the git-status axis
# entirely and was invisible to both. See context/standards/working-tree-residue-disposition.md
# for the two-axis blind-spot explanation in full. STRICTLY ADVISORY: this scan never changes
# this script's own exit status, matching the ADVISORY-NOT-BLOCKING contract documented above.
# ═════════════════════════════════════════════════════════════════════════════════════════════

# Durable-provenance allowlist: path shapes under specs/ that are deliberately tracked and
# correctly so. Sourced from orchestrator-runtime-files.md's Class Table (durable-provenance
# rows) and working-tree-residue-disposition.md's Class D / Class 3b-3d rows. Add a new shape
# here, with a comment pointing at the row/class that sanctions it, rather than widening this
# inline without a citation.
declare -a DURABLE_TRACKED_SHAPES=(
  "state.json"                 # orchestrator-runtime-files.md durable-tracked-store
  "TODO.md"                    # orchestrator-runtime-files.md durable-tracked-store
  "README.md"                  # specs/-root durable orientation file (this repo's own specs/README.md)
  "central-errors.jsonl"       # working-tree-residue-disposition.md Class 3b
  "events.jsonl"                # working-tree-residue-disposition.md Class 3b
  ".claude-extensions.json"    # working-tree-residue-disposition.md Class 3d
  ".gitignore"                 # tracked posture's own managed block (this repo)
  "memory-index.json"          # working-tree-residue-disposition.md Class 3c (.memory/)
  "ROADMAP.md"                 # skill-roadmap's generated output
  "literature-index.json"      # literature extension's per-repo sub-index
  ".orchestrator-handoff.json" # orchestrator-runtime-files.md Class Table, durable provenance
  ".return-meta.json"          # orchestrator-runtime-files.md Class Table, durable provenance
  "issues.jsonl"                # orchestrator-runtime-files.md Class Table note, durable
  "metrics.jsonl"               # orchestrator-runtime-files.md Class Table note, durable
  ".decisions.json"            # working-tree-residue-disposition.md Class D
  "working-progress"           # git-snapshot.sh's durable --no-revert patch (working-progress-{ts}.patch prefix)
  "reports"                    # context/formats/progress-file.md Directory Structure
  "plans"                      # context/formats/progress-file.md Directory Structure
  "summaries"                  # context/formats/progress-file.md Directory Structure
  "handoffs"                   # context/formats/progress-file.md Directory Structure
  "records"                    # context/formats/progress-file.md Directory Structure; working-tree-residue-disposition.md Class D
  "milestones"                 # orchestrator-runtime-files.md Class Table (review-handoff row)
  "goals"                      # orchestrator-runtime-files.md Class Table (goal review-handoff row)
  "books-evidence"             # orchestrator-runtime-files.md Class Table (runs.jsonl/observations.jsonl)
  "certificates"               # approvals extension's approval-artifact-convention.md
  "CHANGE_LOG.md"              # scripts/state-write.sh's durable specs-root changelog
  "reviews"                    # /review command's durable specs-root output directory
  "telemetry"                  # /telemetry command's durable specs-root output directory
  "decisions"                  # scripts/orchestrate-record-decision.sh's durable specs-root directory
  "vault"                      # vault-operation.sh's durable specs-root archive directory
)

# tracked_shape_for <repo-relative-path>: prints the normalized "shape" this path contributes to
# the tracked-file inventory, on stdout. A per-task directory's nested file (e.g.
# specs/042_foo/reports/01_x.md) normalizes to its first path segment after the task directory
# (`reports`); a per-task-root file (e.g. specs/042_foo/.return-meta.json) normalizes to its own
# basename; a specs/-root path follows the same two rules one level up (specs/milestones/x.md ->
# `milestones`; specs/state.json -> `state.json`).
tracked_shape_for() {
  local path="$1"
  local rel="$path"
  # Strip a leading "specs/archive/" or "specs/" prefix EXPLICITLY, as two deterministic,
  # non-overlapping string tests -- never as a single regex with an optional "(archive/)?"
  # group, which bash's ERE engine can resolve ambiguously for a path exactly two segments deep
  # (e.g. "specs/archive/state.json" wrongly matching group2="archive" instead of stripping the
  # archive/ prefix and yielding the real basename "state.json"). Verified live before this fix
  # landed: `tracked_shape_for specs/archive/state.json` returned "archive", not "state.json".
  if [[ "$rel" == specs/archive/* ]]; then
    rel="${rel#specs/archive/}"
  elif [[ "$rel" == specs/* ]]; then
    rel="${rel#specs/}"
  else
    printf '%s' "$path"
    return
  fi
  # $rel is now relative to specs/ or specs/archive/ (whichever matched). A per-task directory's
  # nested file normalizes to its first path segment after the task directory; a per-task-root
  # file normalizes to its own basename.
  if [[ "$rel" =~ ^[0-9]{3}_[^/]+/(.+)$ ]]; then
    local task_rel="${BASH_REMATCH[1]}"
    if [[ "$task_rel" == */* ]]; then
      printf '%s' "${task_rel%%/*}"
    else
      printf '%s' "$task_rel"
    fi
    return
  fi
  # A specs/-root (or specs/archive/-root) path follows the same two rules one level up.
  if [[ "$rel" == */* ]]; then
    printf '%s' "${rel%%/*}"
  else
    printf '%s' "$rel"
  fi
}

scan_tracked_shapes() {
  local -A seen_shape=()
  local -A shape_example=()
  local path shape

  while IFS= read -r path; do
    [[ -z "$path" ]] && continue
    [[ "$path" == specs/* ]] || continue
    shape="$(tracked_shape_for "$path")"
    [[ -n "${seen_shape[$shape]+x}" ]] && continue
    seen_shape["$shape"]=1
    shape_example["$shape"]="$path"
  done < <(git -C "$PROJECT_ROOT" ls-files -- specs/ 2>/dev/null)

  local unattributed_shapes=()
  for shape in "${!shape_example[@]}"; do
    local example="${shape_example[$shape]}"

    # Allowlist hit: deliberately tracked, not a finding.
    local allow
    local is_allowed="false"
    for allow in "${DURABLE_TRACKED_SHAPES[@]}"; do
      if [[ "$shape" == "$allow" || "$shape" == "$allow"* ]]; then
        is_allowed="true"
        break
      fi
    done
    [[ "$is_allowed" == "true" ]] && continue

    # Ephemeral-class hit: Check B already watches this shape (via the real tracked path's own
    # regex match), whether or not it is currently (wrongly) tracked -- that is Check B's own
    # commit-blocking job, not this advisory scan's. Only fires if the lib was sourced above.
    local is_ephemeral="false"
    if [[ -n "${RUNTIME_FILE_B_REGEX+x}" ]] && [[ "${#RUNTIME_FILE_B_REGEX[@]}" -gt 0 ]]; then
      local regex
      for regex in "${RUNTIME_FILE_B_REGEX[@]}"; do
        if [[ "$example" =~ $regex ]]; then
          is_ephemeral="true"
          break
        fi
      done
    fi
    [[ "$is_ephemeral" == "true" ]] && continue

    unattributed_shapes+=("$shape ($example)")
  done

  if [[ "${#unattributed_shapes[@]}" -gt 0 ]]; then
    echo ""
    echo "check-working-tree-residue: tracked-shape scan (git ls-files axis) found ${#unattributed_shapes[@]} unattributed shape(s):"
    local entry
    for entry in "${unattributed_shapes[@]}"; do
      echo "    UNATTRIBUTED (tracked-shape): $entry"
    done
  elif [[ "$QUIET" != "true" ]]; then
    echo ""
    echo "check-working-tree-residue: tracked-shape scan found no unattributed shapes."
  fi
}

scan_tracked_shapes

exit 0
