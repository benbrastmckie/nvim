#!/usr/bin/env bash
# transient-blocker-lib.sh — Shared predicate evaluator for a blockers[] entry's clears_when
# field.
#
# Purpose: a blockers[] entry may carry clears_when, a non-empty array of bounded, enumerated,
# read-only predicate objects stating the condition whose satisfaction means that entry no
# longer holds (see docs/architecture/handoff-schema.md's clears_when subsection for the full
# field definition). orchestrate-triage-classify.sh's partial branch and
# orchestrate-cycle-plan.sh's blocker-research aux-emission arm both need the SAME discharge
# count against the SAME handoff; this is the one canonical implementation both source, modelled
# on scripts/lib/continuation-pointer-lib.sh's header and contract style so the logic is never
# hand-copied a second time.
#
# Class C (sourced only; sets no shell options of its own -- per shell-strict-mode.md, a sourced
# library must never change the calling shell's error-handling behavior; never invoked directly
# as `bash transient-blocker-lib.sh`).
#
# Dependency: task_status_is predicate evaluation calls task_lookup_entry, defined in
# scripts/lib/task-lookup-lib.sh. Both existing call sites (orchestrate-triage-classify.sh's
# lib-sourcing block, orchestrate-cycle-plan.sh's guarded-source block) already source that
# library. A caller that has NOT sourced task-lookup-lib.sh gets a task_status_is predicate that
# evaluates false (fails closed) rather than an error -- see _tbl_predicate_satisfied below.
#
# Usage (after sourcing):
#   count=$(transient_blocker_discharged_count "<handoff_path>" "<state_file>" "<project_root>")
#
# Echoes, on stdout, a single non-negative integer: the number of blockers[] entries whose
# clears_when predicate set is fully satisfied. Echoes "0" for a missing or unparseable handoff,
# an absent clears_when, an empty clears_when, an unrecognized kind, a missing required field, or
# any internal error -- fail closed on every doubt, exactly as orchestrate-triage-classify.sh's
# own revision_supersedes already does. Always returns 0.
#
# Predicate vocabulary (exactly three kinds; none executes anything):
#   {"kind": "task_status_is", "task": <int>, "status": "<taskStatus>"}
#     True iff task_lookup_entry finds that project number with that status (archive-aware).
#   {"kind": "path_absent", "path": "<repo-root-relative>"}
#     True iff the path does not exist. Guarded: the path must be relative, must contain no ".."
#     segment, and must resolve inside <project_root>; otherwise the predicate is unrecognized
#     and fails closed (see _tbl_path_absent_satisfied below).
#   {"kind": "path_exists", "path": "<repo-root-relative>"}
#     True iff the path DOES exist -- the positive mirror of path_absent, same containment guard.
#     States a human-verified external-world fact via a sentinel file a human (or
#     scripts/discharge-blocker.sh) creates; never a command-executing predicate (see
#     _tbl_path_exists_satisfied below).
#
# Satisfaction is all-or-nothing: a blockers[] entry is discharged iff its clears_when is a
# non-empty array AND every element is a recognized kind with its required fields AND every
# element evaluates true.

# No idempotent source guard: this file defines only functions (no top-level side effects), so
# re-sourcing it is already a harmless no-op -- matching continuation-pointer-lib.sh and
# task-lookup-lib.sh, neither of which carries a guard either.

# ─── _tbl_path_absent_satisfied <path> <project_root> ──────────────────────────────────────────
# Echoes "true" or "false". Containment guard: an absolute path, a path containing a ".."
# segment, or a path that does not resolve inside <project_root> is treated as unrecognized and
# echoes "false" (fails closed) rather than being evaluated. A relative path with no ".."
# segment that resolves inside <project_root> is evaluated by existence: "true" (satisfied) iff
# it does NOT exist on disk.
_tbl_path_absent_satisfied() {
  local path="$1"
  local project_root="$2"
  local resolved segment

  if [ -z "$path" ] || [ -z "$project_root" ]; then
    echo "false"
    return 0
  fi

  case "$path" in
    /*)
      echo "false"
      return 0
      ;;
  esac

  # Reject any ".." path segment, checked component-by-component (never a substring match, so a
  # legitimate file or directory name that merely contains ".." as a substring, e.g. "foo..bar",
  # is never wrongly rejected).
  local IFS=/
  for segment in $path; do
    if [ "$segment" = ".." ]; then
      echo "false"
      return 0
    fi
  done
  unset IFS

  resolved="$project_root/$path"
  # Confirm the (already ".."-free, already relative) resolved path is still textually inside
  # project_root -- never trust string containment alone (e.g. a sibling directory whose name
  # merely starts with the same prefix, like "/home/x-evil" against project_root "/home/x",
  # string-contains "/home/x" but is not inside it); the trailing-slash/exact-match form on the
  # right rules that case out.
  case "$resolved" in
    "$project_root"/*|"$project_root")
      :
      ;;
    *)
      echo "false"
      return 0
      ;;
  esac

  if [ -e "$resolved" ]; then
    echo "false"
  else
    echo "true"
  fi
  return 0
}

# ─── _tbl_path_exists_satisfied <path> <project_root> ──────────────────────────────────────────
# Echoes "true" or "false". Positive mirror of _tbl_path_absent_satisfied above: same
# containment guard (relative, no ".." segment, resolves inside <project_root>; an absolute
# path, a ".." segment, or a path that does not resolve inside <project_root> is unrecognized and
# echoes "false", failing closed). A relative path with no ".." segment that resolves inside
# <project_root> is evaluated by existence: "true" (satisfied) iff it DOES exist on disk.
_tbl_path_exists_satisfied() {
  local path="$1"
  local project_root="$2"
  local resolved segment

  if [ -z "$path" ] || [ -z "$project_root" ]; then
    echo "false"
    return 0
  fi

  case "$path" in
    /*)
      echo "false"
      return 0
      ;;
  esac

  local IFS=/
  for segment in $path; do
    if [ "$segment" = ".." ]; then
      echo "false"
      return 0
    fi
  done
  unset IFS

  resolved="$project_root/$path"
  case "$resolved" in
    "$project_root"/*|"$project_root")
      :
      ;;
    *)
      echo "false"
      return 0
      ;;
  esac

  if [ -e "$resolved" ]; then
    echo "true"
  else
    echo "false"
  fi
  return 0
}

# ─── _tbl_task_status_is_satisfied <task> <status> <state_file> ───────────────────────────────
# Echoes "true" or "false". Fails closed (echoes "false") when task_lookup_entry is not defined
# (task-lookup-lib.sh not sourced by the caller), <state_file> is missing/unreadable, or no
# matching project is found.
_tbl_task_status_is_satisfied() {
  local task="$1"
  local status="$2"
  local state_file="$3"
  local entry entry_status

  if [ -z "$task" ] || [ -z "$status" ] || [ -z "$state_file" ] || [ ! -f "$state_file" ]; then
    echo "false"
    return 0
  fi

  if ! command -v task_lookup_entry >/dev/null 2>&1; then
    echo "false"
    return 0
  fi

  entry=$(task_lookup_entry "$task" "$state_file" 2>/dev/null) || entry=""
  if [ -z "$entry" ]; then
    echo "false"
    return 0
  fi

  entry_status=$(printf '%s' "$entry" | jq -r '.status // ""' 2>/dev/null) || entry_status=""
  if [ "$entry_status" = "$status" ]; then
    echo "true"
  else
    echo "false"
  fi
  return 0
}

# ─── _tbl_predicate_satisfied <predicate_json> <state_file> <project_root> ─────────────────────
# Echoes "true" or "false" for ONE predicate object. Dispatches on .kind; an unrecognized kind,
# or a recognized kind missing a required field, echoes "false" (fails closed) rather than
# erroring.
_tbl_predicate_satisfied() {
  local predicate_json="$1"
  local state_file="$2"
  local project_root="$3"
  local kind task status path

  kind=$(printf '%s' "$predicate_json" | jq -r '.kind // ""' 2>/dev/null) || kind=""

  case "$kind" in
    task_status_is)
      task=$(printf '%s' "$predicate_json" | jq -r 'if (.task|type) == "number" then (.task|tostring) else "" end' 2>/dev/null) || task=""
      status=$(printf '%s' "$predicate_json" | jq -r 'if (.status|type) == "string" then .status else "" end' 2>/dev/null) || status=""
      if [ -z "$task" ] || [ -z "$status" ]; then
        echo "false"
        return 0
      fi
      _tbl_task_status_is_satisfied "$task" "$status" "$state_file"
      return 0
      ;;
    path_absent)
      path=$(printf '%s' "$predicate_json" | jq -r 'if (.path|type) == "string" then .path else "" end' 2>/dev/null) || path=""
      if [ -z "$path" ]; then
        echo "false"
        return 0
      fi
      _tbl_path_absent_satisfied "$path" "$project_root"
      return 0
      ;;
    path_exists)
      path=$(printf '%s' "$predicate_json" | jq -r 'if (.path|type) == "string" then .path else "" end' 2>/dev/null) || path=""
      if [ -z "$path" ]; then
        echo "false"
        return 0
      fi
      _tbl_path_exists_satisfied "$path" "$project_root"
      return 0
      ;;
    *)
      echo "false"
      return 0
      ;;
  esac
}

# ─── _tbl_entry_discharged <blocker_entry_json> <state_file> <project_root> ────────────────────
# Echoes "true" or "false" for ONE blockers[] entry. "true" iff .clears_when is a non-empty array
# and every element's predicate evaluates "true".
_tbl_entry_discharged() {
  local blocker_entry_json="$1"
  local state_file="$2"
  local project_root="$3"
  local clears_when_count idx predicate result

  clears_when_count=$(printf '%s' "$blocker_entry_json" | jq -r '
    if (.clears_when | type) == "array" then (.clears_when | length) else 0 end
  ' 2>/dev/null) || clears_when_count=0
  case "$clears_when_count" in ''|*[!0-9]*) clears_when_count=0 ;; esac

  if [ "$clears_when_count" -eq 0 ]; then
    echo "false"
    return 0
  fi

  idx=0
  while [ "$idx" -lt "$clears_when_count" ]; do
    predicate=$(printf '%s' "$blocker_entry_json" | jq -c --argjson i "$idx" '.clears_when[$i]' 2>/dev/null) || predicate=""
    if [ -z "$predicate" ] || [ "$predicate" = "null" ]; then
      echo "false"
      return 0
    fi
    result=$(_tbl_predicate_satisfied "$predicate" "$state_file" "$project_root")
    if [ "$result" != "true" ]; then
      echo "false"
      return 0
    fi
    idx=$((idx + 1))
  done

  echo "true"
  return 0
}

# ─── transient_blocker_discharged_count <handoff_path> <state_file> <project_root> ─────────────
# PUBLIC API. See the file header for the full contract. Always returns 0.
transient_blocker_discharged_count() {
  local handoff_path="$1"
  local state_file="$2"
  local project_root="$3"
  local blockers_count idx entry discharged count

  count=0

  if [ -z "$handoff_path" ] || [ ! -f "$handoff_path" ] || ! jq empty "$handoff_path" >/dev/null 2>&1; then
    echo "0"
    return 0
  fi

  blockers_count=$(jq -r '(.blockers // []) | length' "$handoff_path" 2>/dev/null) || blockers_count=0
  case "$blockers_count" in ''|*[!0-9]*) blockers_count=0 ;; esac

  if [ "$blockers_count" -eq 0 ]; then
    echo "0"
    return 0
  fi

  idx=0
  while [ "$idx" -lt "$blockers_count" ]; do
    entry=$(jq -c --argjson i "$idx" '.blockers[$i]' "$handoff_path" 2>/dev/null) || entry=""
    if [ -n "$entry" ] && [ "$entry" != "null" ]; then
      discharged=$(_tbl_entry_discharged "$entry" "$state_file" "$project_root")
      if [ "$discharged" = "true" ]; then
        count=$((count + 1))
      fi
    fi
    idx=$((idx + 1))
  done

  echo "$count"
  return 0
}
