#!/usr/bin/env bash
# UNREGISTERED as of the commit-time citation enforcement change (see below) -- this hook is no
# longer wired into any PreToolUse matcher in either settings surface. Kept on disk, with its own
# regression suite (scripts/tests/test-validate-no-task-references.sh) still exercised directly,
# as a dormant capability and a record of the Write-path scanning logic the shared library
# (scripts/lib/task-reference-patterns.sh) still backs -- not dead weight to be deleted outright,
# since nothing else in the repo currently depends on its absence.
#
# WHY THIS WAS DROPPED, NOT JUST NARROWED: the plan originally expected to narrow this hook's
# registration from `Write|Edit` to `Write` only (keeping a per-WRITE check, dropping only the
# per-EDIT reconstruction cost). A measurement gate at implementation time re-tested the Write
# path itself on a multi-megabyte payload (5.5 MB, matching the report's own Edit-path fixture
# size) and found it is ALSO not negligible: ~1.1-1.3 s wall-clock, measured directly against
# this file at HEAD before any edit. This is NOT the Edit path's O(file-size) disk-reconstruction
# cost (this hook's Write path never read the on-disk file) -- it is the cost of several separate
# `jq` passes each re-parsing the same multi-megabyte JSON payload (TOOL_JSON extraction, then a
# further `.content` extraction). Per the plan's Decision ("the Write matcher is retained...
# subject to a measurement gate... if it is not [negligible], drop the Write matcher too"), both
# registrations (this hook and validate-no-record-versioning.sh) were removed from
# PreToolUse:Write|Edit in both settings surfaces instead of narrowed. Citation and
# record-versioning enforcement for BOTH the Write and Edit cases now lives entirely at commit
# time: scripts/check-staged-citations.sh, called from git-commit-scoped.sh's own V15 gate and
# from hooks/guard-commit-citations.sh's bypass-coverage backstop, both of which scan the staged
# diff (proportional to the DIFF, not the file) rather than a whole-payload scan proportional to
# the file's full size.
#
# ORIGINAL RATIONALE (retained for the dormant Write-path logic below):
# .claude/rules/no-task-references-in-deliverables.md -- deliverable files (code,
# docs, .claude/ context/standards/etc.) must not cite ephemeral task-management metadata like
# "task N" or "tasks N-M", since task numbers are renumbered during vault operations and are
# meaningless to a future reader with no access to (or interest in) the task tracker. Durable
# anchors (filenames, section headings, decision-record names) should be used instead. The
# Exemption Taxonomy (now in context/standards/task-reference-exemptions.md, the rule's lazy
# companion) documents every marker-exempted category (command-usage
# examples, quoted historical anti-patterns, test fixtures, memory frontmatter provenance, etc.)
# -- this hook consumes that taxonomy mechanically via the shared library, never re-implementing
# exemption logic of its own.
#
# Scanning basis (Write-path-only, since this file's Edit-path reconstruction code was removed
# alongside the registration drop above): the payload's `content` (or `new_string`, for a
# synthetic/legacy payload shape) is scanned directly, stripped of marker-exempted regions, via
# the shared library -- no on-disk read, no reconstruction. This is unchanged from the hook's
# original Write-path behavior; only the now-dead Edit-path reconstruction and the registration
# itself were removed.

set -euo pipefail

# ─── Shared pattern/exemption library ────────────────────────────────────────────────────────
# Sourced from the hook's own directory (siblings under .claude/: hooks/ and scripts/), so
# resolution is independent of the tool's cwd. Neither TASK_SEP, TASK_PATTERN, PHASE_PATTERN,
# nor exemption logic is defined here after this rewrite -- see
# context/standards/task-reference-exemptions.md's Exemption Taxonomy (companion to
# rules/no-task-references-in-deliverables.md) for the single source of
# truth both this hook and check-task-references.sh consume.
HOOK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB="$HOOK_DIR/../scripts/lib/task-reference-patterns.sh"
if [ ! -f "$LIB" ]; then
  echo "WARNING: validate-no-task-references.sh: shared library not found at $LIB -- failing open (not blocking)" >&2
  exit 0
fi
# shellcheck disable=SC1090
# Explicit fail-open on a sourcing failure (e.g. a syntax error in the library), not just a
# missing file -- honors this hook's own documented "fails OPEN if its own shared pattern
# library cannot be sourced" contract (see header) even under set -e, where an unguarded `.`
# failure would otherwise abort the whole hook rather than falling through to exit 0.
if ! . "$LIB"; then
  echo "WARNING: validate-no-task-references.sh: shared library at $LIB failed to source -- failing open (not blocking)" >&2
  exit 0
fi

# ─── Parse tool input from stdin (PreToolUse hook input), env-var fallback ───────────────────
# Mirrors guard-destructive-git.sh's stdin parsing pattern; the CLAUDE_TOOL_INPUT env fallback
# preserves the prior PostToolUse-era parsing shape for callers that still set it. TOOL_JSON ends
# up holding whichever source resolved a non-empty file_path -- the stdin envelope's own
# `.tool_input` object (nested shape) or CLAUDE_TOOL_INPUT itself (flat shape) -- and every field
# below (file_path, content, old_string, new_string, replace_all) is read from that one object,
# so the two parsing paths cannot drift on which source backs which field.

HOOK_SYSTEM_DEFECT_RECORD="$HOOK_DIR/../scripts/system-defect-record.sh"
CC_SESSION_ID=""
CWD=""
if [ -t 0 ]; then
  TOOL_JSON="${CLAUDE_TOOL_INPUT:-}"
else
  INPUT=$(cat) || true
  TOOL_JSON="$(echo "$INPUT" 2>/dev/null | jq -c '.tool_input // {}' 2>/dev/null)" || TOOL_JSON="{}"
  FILE_CHECK=$(echo "$TOOL_JSON" 2>/dev/null | jq -r '.file_path // empty' 2>/dev/null) || true
  if [ -z "$FILE_CHECK" ]; then
    TOOL_JSON="${CLAUDE_TOOL_INPUT:-}"
  fi
  CC_SESSION_ID=$(echo "$INPUT" | jq -r '.session_id // empty' 2>/dev/null) || CC_SESSION_ID=""
  CWD=$(echo "$INPUT" | jq -r '.cwd // empty' 2>/dev/null) || CWD=""
fi

FILE=$(echo "$TOOL_JSON" 2>/dev/null | jq -r '.file_path // empty' 2>/dev/null) || true

# Non-file tools (no file_path resolved) -- exit silently, never block.
if [ -z "$FILE" ]; then
  exit 0
fi

# Exempt specs/** (task-management artifacts, Exemption Taxonomy category 1) and .memory/**
# (the memory vault's provenance fields, category 7): the rule's own path-level scope
# exclusions, via the shared library so both consumers agree byte-for-byte.
if is_exempt_path "$FILE"; then
  exit 0
fi

# ─── Shared pattern-match + block helper (used by both the Write and Edit paths below) ─────────
# scan_and_block <scannable-content>
#
# Runs the two pattern checks (PHASE_PATTERN, then TASK_PATTERN, preserving that order) against
# the given already-exemption-resolved content, and exits 2 with the existing stderr guidance and
# system-defect-record call on a match. Returns normally (never exits) when neither pattern
# matches, so the caller proceeds to its own exit 0.
scan_and_block() {
  local scannable="$1"

  if printf '%s' "$scannable" | grep -qiE "$PHASE_PATTERN"; then
    echo "BLOCKED: $FILE appears to cite a task-qualified phase reference (e.g. 'task N phase P' or 'phase P of task N')." >&2
    echo "Per .claude/rules/no-task-references-in-deliverables.md, deliverable files outside specs/** must not cite" >&2
    echo "ephemeral task-management metadata -- task numbers (and phase references scoped to them) are renumbered" >&2
    echo "during vault operations and are meaningless to a future reader. Reference a durable anchor instead (a" >&2
    echo "sibling document's filename, a section heading, a decision-record name, or a verified fact) rather than" >&2
    echo "the task/phase number. If this citation is intentional (command-usage example, quoted historical" >&2
    echo "anti-pattern, test fixture, etc.), wrap it in a task-ref-ok marker per the Exemption Taxonomy." >&2
    bash "$HOOK_SYSTEM_DEFECT_RECORD" \
      --defect-class TASK_REFERENCE_IN_DELIVERABLE \
      --detecting-site "hooks/validate-no-task-references.sh:phase-pattern" \
      --message "task-qualified phase reference detected in $FILE" \
      --attributed-path "$FILE" \
      ${CC_SESSION_ID:+--cc-session-id "$CC_SESSION_ID"} \
      ${CWD:+--cwd "$CWD"} \
      >/dev/null 2>&1 || echo "Note: system-defect recording failed (non-fatal)" >&2
    exit 2
  fi

  if printf '%s' "$scannable" | grep -qiE "$TASK_PATTERN"; then
    echo "BLOCKED: $FILE appears to cite a task number (e.g. 'task N', 'tasks N-M', 'task-N', 'task_N', or 'Task #N')." >&2
    echo "Per .claude/rules/no-task-references-in-deliverables.md, deliverable files outside specs/** must not cite" >&2
    echo "ephemeral task-management metadata -- task numbers are renumbered during vault operations and are" >&2
    echo "meaningless to a future reader. Reference a durable anchor instead (a sibling document's filename, a" >&2
    echo "section heading, a decision-record name, or a verified fact) rather than the task number. If this" >&2
    echo "citation is intentional (command-usage example, quoted historical anti-pattern, test fixture, etc.)," >&2
    echo "wrap it in a task-ref-ok marker per the Exemption Taxonomy." >&2
    bash "$HOOK_SYSTEM_DEFECT_RECORD" \
      --defect-class TASK_REFERENCE_IN_DELIVERABLE \
      --detecting-site "hooks/validate-no-task-references.sh:task-pattern" \
      --message "task number citation detected in $FILE" \
      --attributed-path "$FILE" \
      ${CC_SESSION_ID:+--cc-session-id "$CC_SESSION_ID"} \
      ${CWD:+--cwd "$CWD"} \
      >/dev/null 2>&1 || echo "Note: system-defect recording failed (non-fatal)" >&2
    exit 2
  fi
}

# ─── Write-path scan (the only remaining path; the Edit-path reconstruction that used to live
# here was removed along with this hook's PreToolUse registration -- see header) ───────────────
# CONTENT comes only from this call's own complete new content; the on-disk file is never read.
# `.new_string` is kept as a fallback purely so any pre-existing synthetic test payload shaped
# like a legacy Edit call (no `content` key) still resolves to something scannable -- this hook
# is unregistered, so no real Edit payload reaches it in practice.
CONTENT=$(echo "$TOOL_JSON" 2>/dev/null | jq -r '.content // .new_string // empty' 2>/dev/null) || true

# No content captured -- nothing to scan, never block.
if [ -z "$CONTENT" ]; then
  exit 0
fi

# Strip marker-exempted regions (Exemption Taxonomy categories 2-4, 6-7) before matching, exactly
# as check-task-references.sh does -- neither consumer implements exemption filtering itself.
SCANNABLE="$(printf '%s' "$CONTENT" | strip_exempt_regions)" || true
scan_and_block "$SCANNABLE"
exit 0
