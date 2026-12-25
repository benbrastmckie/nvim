#!/usr/bin/env bash
# scribe-prose-patterns.sh - Single source of truth for commit-MESSAGE-content validation.
#
# Exports the subject-shape/length/trailer detection patterns and the BLOCKING/ADVISORY tiering
# consumed by BOTH commit-message call sites: the step inside `git-commit-scoped.sh`
# (validating the fully-constructed `$full_message` immediately before its `git commit` call)
# and `hooks/guard-commit-citations.sh` (validating the `-m "..."` text it already extracts for
# its own bare-`git commit` bypass detection). Neither consumer defines a pattern, a length
# bound, or a tier locally -- this is the ONLY place any of that is defined. See
# `context/contracts/scribe-prose.md`'s §1 (the policy this code implements) and its "Mechanical
# Enforcement" section (the two call sites named above).
#
# This mirrors the existing two-library/one-scanner shape `task-reference-patterns.sh` and
# `record-version-patterns.sh` already establish for commit-time DIFF-content validation, but
# this library validates the commit MESSAGE's own text instead -- a different input shape (one
# short multi-line string, not a multi-file diff stream), so its functions take the message
# text directly rather than operating on a `grep -n`-style line stream. There is nothing to pipe
# a file through here: a consumer calls `scribe_validate_message "$full_message"` once per commit
# attempt.
#
# Usage:
#   source scripts/lib/scribe-prose-patterns.sh
#   if ! scribe_validate_message "$full_message" > findings.txt; then
#     # at least one BLOCKING finding; findings.txt carries every "BLOCKING: ..."/"ADVISORY: ..."
#     # line produced, each already prefixed with a named rule tag identifying which rule fired.
#   fi
#
# Exit code of `scribe_validate_message`: 0 if zero BLOCKING findings (ADVISORY findings may
# still have printed to stdout); 1 if one or more BLOCKING findings. ADVISORY findings NEVER
# affect this exit code, by construction -- see the per-rule functions below, none of which
# ever returns non-zero for an ADVISORY-tier observation.

set -uo pipefail

# ─── BLOCKING: subject shape (contracts/scribe-prose.md §1 "Required Shape") ────────────────────
# Task-scoped: "task", a space, a run of non-colon characters containing at least one digit
# (covers a single task number, a comma/range list, an OpenCode `OC_{N}` id, an optional
# `phase {P}`/`phase {P}.{O}` suffix, or any combination -- deliberately not pinned down further;
# see the contract for why), then ":", one-or-more spaces, then non-whitespace text.
# shellcheck disable=SC2034
SCRIBE_TASK_SUBJECT_ERE='^task [^:]*[0-9][^:]*:[[:space:]]+[^[:space:]].*$'

# System-operation: one of the seven live prefixes, ":", one-or-more spaces, non-whitespace text.
# shellcheck disable=SC2034
SCRIBE_SYSOP_SUBJECT_ERE='^(todo|errors|review|sync|slice|meta|orchestrate conclusion):[[:space:]]+[^[:space:]].*$'

# Combined: a subject conforms if it matches EITHER alternative. Each half is independently
# anchored (^...$), so top-level alternation is safe.
# shellcheck disable=SC2034
SCRIBE_SUBJECT_SHAPE_ERE="${SCRIBE_TASK_SUBJECT_ERE}|${SCRIBE_SYSOP_SUBJECT_ERE}"

# ─── BLOCKING: subject length (contracts/scribe-prose.md §1 "Subject Length") ──────────────────
# Derived from this repository's measured history (16,612 commits: p50=54, p90=82, p99=112,
# max=412 characters) -- comfortably above the measured maximum, with margin, never a
# conventional 50/72-char rule. See the contract for the full derivation.
# shellcheck disable=SC2034
SCRIBE_SUBJECT_MAX_LEN=500

# ─── BLOCKING-where-present: the mandatory Session trailer's VALUE shape (contracts/
#     scribe-prose.md §1 "The Session Trailer") -- presence is NOT required (ADVISORY only; see
#     scribe_check_session_trailer below), only non-emptiness/non-whitespace when present.
# shellcheck disable=SC2034
SCRIBE_SESSION_TRAILER_ERE='^Session:[[:space:]]+[^[:space:]]+$'

# ADVISORY-only: the canonical generated shape (context/standards/git-workflow-narrative.md's
# Session ID Lifecycle), including the sanctioned sub-dispatch-suffixed variant.
# shellcheck disable=SC2034
SCRIBE_SESSION_CANONICAL_ERE='^Session:[[:space:]]+sess_[0-9]+_[A-Za-z0-9]+(_[A-Za-z0-9]+)*$'

# ─── BLOCKING-where-present: attribution trailers (contracts/scribe-prose.md §1 "Attribution
#     Trailers") -- neither line is ever required; each, if present, must match the standard git
#     trailer shape (a name, then an email in angle brackets) or a well-formed https URL.
# shellcheck disable=SC2034
SCRIBE_COAUTHORED_BY_ERE='^Co-Authored-By:[[:space:]]+[^<>]+[[:space:]]<[^<>@[:space:]]+@[^<>@[:space:]]+>$'
# shellcheck disable=SC2034
SCRIBE_CLAUDE_SESSION_ERE='^Claude-Session:[[:space:]]+https://[^[:space:]]+$'

# scribe_subject_line <message> -- echoes the message's first line (the subject).
scribe_subject_line() {
  local message="$1"
  printf '%s\n' "$message" | head -n1
}

# scribe_check_subject_shape <subject> -- BLOCKING. Prints a named-reason finding and returns 1
# if the subject matches neither recognized family; prints nothing and returns 0 otherwise.
scribe_check_subject_shape() {
  local subject="$1"
  if [[ "$subject" =~ $SCRIBE_SUBJECT_SHAPE_ERE ]]; then
    return 0
  fi
  echo "BLOCKING: subject-shape: subject matches neither the task-scoped shape (task {N}[ phase {P}[.{O}]]: {text}) nor a recognized system-operation prefix (todo:, errors:, review:, sync:, slice:, meta:, orchestrate conclusion:) -- see context/contracts/scribe-prose.md section 1. Subject: ${subject}"
  return 1
}

# scribe_check_subject_length <subject> -- BLOCKING. Prints a named-reason finding and returns 1
# if the subject exceeds the measured-distribution-derived bound; returns 0 otherwise.
scribe_check_subject_length() {
  local subject="$1"
  local len=${#subject}
  if [[ "$len" -le "$SCRIBE_SUBJECT_MAX_LEN" ]]; then
    return 0
  fi
  echo "BLOCKING: subject-length: subject is ${len} characters, exceeding the ${SCRIBE_SUBJECT_MAX_LEN}-character bound derived from this repository's measured history -- see context/contracts/scribe-prose.md section 1."
  return 1
}

# scribe_check_session_trailer <message> -- BLOCKING where a Session: line is present and
# malformed; ADVISORY (never affects return code) when absent or present-but-non-canonical.
# Returns 1 only on a present, malformed (empty-value) Session: line.
scribe_check_session_trailer() {
  local message="$1"
  local session_line
  session_line="$(printf '%s\n' "$message" | grep -E '^Session:' | head -n1)"
  if [[ -z "$session_line" ]]; then
    echo "ADVISORY: session-trailer: message carries no Session: trailer -- recommended (not required) per context/contracts/scribe-prose.md section 1."
    return 0
  fi
  if ! [[ "$session_line" =~ $SCRIBE_SESSION_TRAILER_ERE ]]; then
    echo "BLOCKING: session-trailer: Session: trailer is present but its value is empty or contains whitespace -- see context/contracts/scribe-prose.md section 1. Line: ${session_line}"
    return 1
  fi
  if ! [[ "$session_line" =~ $SCRIBE_SESSION_CANONICAL_ERE ]]; then
    echo "ADVISORY: session-trailer: Session: trailer value does not match the canonical sess_{timestamp}_{random} shape (context/standards/git-workflow-narrative.md's Session ID Lifecycle) -- not refused, since real historical values legitimately diverge."
  fi
  return 0
}

# scribe_check_attribution_trailers <message> -- BLOCKING where a Co-Authored-By: or
# Claude-Session: line is present and malformed; ADVISORY for the (common, legitimate)
# unpaired case. Returns 1 only on a malformed present line.
scribe_check_attribution_trailers() {
  local message="$1"
  local rc=0
  local co_lines cs_lines
  co_lines="$(printf '%s\n' "$message" | grep -E '^Co-Authored-By:' || true)"
  cs_lines="$(printf '%s\n' "$message" | grep -E '^Claude-Session:' || true)"

  if [[ -n "$co_lines" ]]; then
    while IFS= read -r line; do
      [[ -z "$line" ]] && continue
      if ! [[ "$line" =~ $SCRIBE_COAUTHORED_BY_ERE ]]; then
        echo "BLOCKING: attribution-trailer: malformed Co-Authored-By: line (expected 'Co-Authored-By: {name} <{email}>') -- see context/contracts/scribe-prose.md section 1. Line: ${line}"
        rc=1
      fi
    done <<< "$co_lines"
  fi

  if [[ -n "$cs_lines" ]]; then
    while IFS= read -r line; do
      [[ -z "$line" ]] && continue
      if ! [[ "$line" =~ $SCRIBE_CLAUDE_SESSION_ERE ]]; then
        echo "BLOCKING: attribution-trailer: malformed Claude-Session: line (expected a well-formed https:// URL) -- see context/contracts/scribe-prose.md section 1. Line: ${line}"
        rc=1
      fi
    done <<< "$cs_lines"
  fi

  if [[ -n "$co_lines" && -z "$cs_lines" ]] || [[ -z "$co_lines" && -n "$cs_lines" ]]; then
    echo "ADVISORY: attribution-trailer: only one of Co-Authored-By:/Claude-Session: is present -- not refused, since this is a common, legitimate shape (e.g. OpenCode's own Co-Authored-By: carries no Claude-Session: at all)."
  fi

  return "$rc"
}

# scribe_validate_message <message> -- orchestrates every rule above against one full commit
# message (subject line plus trailers). Prints every BLOCKING/ADVISORY finding, one per line,
# each already carrying a named rule tag. Returns 0 iff zero BLOCKING findings fired.
scribe_validate_message() {
  local message="$1"
  local subject
  subject="$(scribe_subject_line "$message")"
  local rc=0

  scribe_check_subject_shape "$subject" || rc=1
  scribe_check_subject_length "$subject" || rc=1
  scribe_check_session_trailer "$message" || rc=1
  scribe_check_attribution_trailers "$message" || rc=1

  return "$rc"
}
