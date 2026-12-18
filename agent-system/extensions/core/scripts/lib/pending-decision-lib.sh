#!/usr/bin/env bash
# pending-decision-lib.sh - the single shared answer to "does this task owe the operator a
# decision right now?", read from the two files that durably record one.
#
# Sourced (never executed) -- modelled structurally on scripts/lib/suite-selection-lib.sh:
#   - Sets no shell options (no `set -e`, no `set -u`, no `set -o pipefail`) -- sourcing this
#     file must never change the calling shell's error-handling behavior.
#   - Never calls `exit` -- every function below always returns 0 or 1 as its own predicate
#     verdict, never as a process exit.
#   - Every internal variable is prefixed `_pdl_` and is explicitly unset before each function
#     returns (on top of already being `local`), so sourcing this file never leaks state into
#     the calling shell's environment. The externally-facing names
#     (`task_owes_pending_decision`, `pending_decision_question`) are this library's public
#     contract and are deliberately not unset.
#
# ─── WHERE A PENDING DECISION IS DURABLY RECORDED ────────────────────────────────────────────
# Two files, read together:
#
#   specs/{NNN}_{SLUG}/.return-meta.json   `user_decision.blocking == true` -- the producing
#     agent's declaration that it hit a choice only the operator can make, and that work cannot
#     proceed until the answer lands. See context/formats/return-metadata-file.md's
#     `### user_decision (optional)` section and context/standards/user-decision-contract.md.
#
#   specs/{NNN}_{SLUG}/.decisions.json     an array of answered questions. An entry whose
#     `question` matches the pending one discharges it.
#
# `.orchestrator-handoff.json` carries a mirror of the same field and is DELIBERATELY NOT READ:
# the mirror is written by a different writer on a different schedule and was measured to
# disagree with the return-meta on live task directories. Reading both would make the predicate
# depend on which of two writers ran last.
#
# `specs/state.json` carries nothing for this -- there is no task field to read, which is why
# this library exists rather than a schema addition.
#
# ─── FAIL-QUIET CONTRACT ─────────────────────────────────────────────────────────────────────
# Every error path resolves to "no decision owed" (false), never to a non-zero process exit or
# a message on stderr: an absent task directory, an absent `.return-meta.json`, malformed JSON
# in either file, and an unavailable `jq` all read as false. A renderer or a suggester consuming
# this predicate must never fail because a task directory is mid-write.

# ── task_owes_pending_decision(): true when the task at $2 (its task directory's parent, the
#    `specs/` root) carries an unanswered blocking user decision. Arguments:
#      $1  task directory path (e.g. specs/884_some_slug), absolute or relative to the caller's
#          own working directory
#    Returns 0 (true) when a blocking decision is recorded and no `.decisions.json` entry
#    answers it; 1 (false) in every other case, errors included. ──────────────────────────────
task_owes_pending_decision() {
  local _pdl_task_dir="$1"
  local _pdl_meta _pdl_decisions _pdl_question _pdl_blocking _pdl_answered

  if [ -z "$_pdl_task_dir" ] || [ ! -d "$_pdl_task_dir" ]; then
    unset _pdl_task_dir _pdl_meta _pdl_decisions _pdl_question _pdl_blocking _pdl_answered
    return 1
  fi
  if ! command -v jq >/dev/null 2>&1; then
    unset _pdl_task_dir _pdl_meta _pdl_decisions _pdl_question _pdl_blocking _pdl_answered
    return 1
  fi

  _pdl_meta="${_pdl_task_dir%/}/.return-meta.json"
  _pdl_decisions="${_pdl_task_dir%/}/.decisions.json"

  if [ ! -f "$_pdl_meta" ]; then
    unset _pdl_task_dir _pdl_meta _pdl_decisions _pdl_question _pdl_blocking _pdl_answered
    return 1
  fi

  # A malformed .return-meta.json yields an empty read, which falls through to false below.
  _pdl_blocking="$(jq -r '
    (.user_decision // empty) | (.blocking // false) | tostring
  ' "$_pdl_meta" 2>/dev/null)"
  if [ "$_pdl_blocking" != "true" ]; then
    unset _pdl_task_dir _pdl_meta _pdl_decisions _pdl_question _pdl_blocking _pdl_answered
    return 1
  fi

  _pdl_question="$(jq -r '(.user_decision.question // "")' "$_pdl_meta" 2>/dev/null)"

  # No .decisions.json at all, or one that cannot be parsed, means nothing has answered it.
  if [ -f "$_pdl_decisions" ] && [ -n "$_pdl_question" ]; then
    _pdl_answered="$(jq -r --arg q "$_pdl_question" '
      [ (. // []) | (if type == "array" then . else [] end)[]
        | select((.question // "") == $q)
        | select(((.answer // "") | length) > 0) ]
      | length
    ' "$_pdl_decisions" 2>/dev/null)"
    if [ -n "$_pdl_answered" ] && [ "$_pdl_answered" != "0" ]; then
      unset _pdl_task_dir _pdl_meta _pdl_decisions _pdl_question _pdl_blocking _pdl_answered
      return 1
    fi
  fi

  unset _pdl_task_dir _pdl_meta _pdl_decisions _pdl_question _pdl_blocking _pdl_answered
  return 0
}

# ── pending_decision_question(): prints the pending question's text for a task directory that
#    owes one, or nothing at all otherwise. Always returns 0 -- a caller that needs the verdict
#    calls task_owes_pending_decision(); this is for rendering a reason line. ─────────────────
pending_decision_question() {
  local _pdl_task_dir="$1"
  if task_owes_pending_decision "$_pdl_task_dir"; then
    jq -r '(.user_decision.question // "")' "${_pdl_task_dir%/}/.return-meta.json" 2>/dev/null
  fi
  unset _pdl_task_dir
  return 0
}

# ── pending_decision_dir_for_task(): resolves a task NUMBER to its task directory under a
#    `specs/` root, or prints nothing when no directory matches. The directory name carries a
#    zero-padded number and a slug, so the number alone does not name the path. ──────────────
pending_decision_dir_for_task() {
  local _pdl_task_num="$1"
  local _pdl_specs_root="$2"
  local _pdl_padded _pdl_match

  if [ -z "$_pdl_task_num" ] || [ -z "$_pdl_specs_root" ] || [ ! -d "$_pdl_specs_root" ]; then
    unset _pdl_task_num _pdl_specs_root _pdl_padded _pdl_match
    return 0
  fi

  _pdl_padded="$(printf '%03d' "$_pdl_task_num" 2>/dev/null)"
  [ -z "$_pdl_padded" ] && _pdl_padded="$_pdl_task_num"

  for _pdl_match in "${_pdl_specs_root%/}/${_pdl_padded}_"* "${_pdl_specs_root%/}/OC_${_pdl_padded}_"*; do
    if [ -d "$_pdl_match" ]; then
      printf '%s\n' "$_pdl_match"
      break
    fi
  done

  unset _pdl_task_num _pdl_specs_root _pdl_padded _pdl_match
  return 0
}
