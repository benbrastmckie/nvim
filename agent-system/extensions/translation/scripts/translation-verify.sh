#!/usr/bin/env bash
# translation-verify.sh -- translation extension's "verification" lifecycle hook.
#
# Called by skill_run_extension_hook "verification" (skill-base.sh), from command-gate-out.sh,
# immediately after skill_validate_task_artifacts -- i.e. AFTER the agent has returned and its
# artifacts have been validated. Fires only for a declaring manifest's task_type, which for this
# extension is "typescript:port".
#
# Positional args (5, the fixed contract every lifecycle hook receives, tolerated rather than
# rejected):
#   $1 = task_number   $2 = task_type   $3 = task_dir   $4 = session_id   $5 = operation
#
# ── Why this hook explicitly delegates, rather than relying on the declared dependency ───────
# "translation" depends on "typescript" (manifest.json's "dependencies": ["core", "typescript"]),
# but a manifest dependency declaration is read for context and rule reuse only -- it does
# nothing to lifecycle-hook resolution. skill_get_extension_dir() resolves exactly one extension
# by exact task_type string equality, and skill_run_extension_hook() runs exactly that one
# manifest's own hook script. Hooks do not chain across a dependency edge: a "typescript:port"
# dispatch resolves the "translation" manifest only, so the base extension's own
# "typescript-verify.sh" is unreachable unless THIS hook invokes it explicitly. That explicit
# invocation is therefore this script's FIRST action, below -- never an afterthought.
#
# ── Two resolution forms for the delegate ─────────────────────────────────────────────────────
# translation/scripts/ and typescript/scripts/ are siblings only in the DEPLOYED, flattened tree
# (every extension's scripts/ merges into one .claude/scripts/ directory); in the source store
# they are siblings one level up, under agent-system/extensions/. Both forms are tried, in order,
# before giving up:
#   1. "$here/typescript-verify.sh"                              (deployed, flat)
#   2. "$here/../../typescript/scripts/typescript-verify.sh"     (source store)
# Neither resolving is a loud, named failure (exit 1) -- never a silent skip -- because it means
# this hook cannot do the one thing it exists to do: delegate to the base extension's own
# verification.
#
# ── Three-state outcome vocabulary, matching typescript-verify.sh's own ──────────────────────
# ran_pass, ran_fail, skipped_no_command -- never collapsed, and a nothing-configured sub-check
# always prints an explicit "SKIP: ..." line, never a word a reader could mistake for a success
# finding. This hook's own exit code is unconditionally 0 once delegation and both lints have
# been attempted, regardless of their individual outcomes -- matching the non-blocking
# lifecycle-hook contract documented in typescript-verify.sh's own header. A non-zero exit here
# is reserved for a bug in THIS hook (the delegate cannot be resolved, or a required interpreter
# is missing), never for a finding about the target project.
#
# ── Where the two lints look for their input ──────────────────────────────────────────────────
# port-case-list-validate.sh and port-layering-lint.sh each take one positional JSON path. This
# hook looks for them under the FIXED, canonical names "case-list.json" and "module-map.json" at
# cwd (the target repository's own root, per the lifecycle-hook calling convention). A target
# repository that names these files differently is a real possibility
# (port-pipeline-stages.md's own "module-map.json or the target repository's equivalent"), but
# this hook does not search for alternates -- reporting an honest "SKIP: not found under the
# canonical name" beats guessing at a repository-specific alternate name and risking a false
# skip that looks like "nothing to check" when something unconventionally-named actually exists.
#
# Exit codes:
#   0 -- the hook ran to completion (delegation plus both lint sub-checks attempted).
#   1 -- a bug in this hook: the delegate could not be resolved, or jq is missing.

set -euo pipefail

PROG="[translation-verify]"

# shellcheck disable=SC2034  # Positional args kept for interface parity with sibling hooks
# (skill_run_extension_hook's documented, stable 5-argument calling contract); this hook's own
# detection logic needs none of them directly.
TASK_NUMBER="${1:-}"
# shellcheck disable=SC2034
TASK_TYPE="${2:-}"
# shellcheck disable=SC2034
TASK_DIR="${3:-}"
# shellcheck disable=SC2034
SESSION_ID="${4:-}"
# shellcheck disable=SC2034
OPERATION="${5:-}"

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

ran_pass=0
ran_fail=0
skipped_no_command=0

# ── Resolve and invoke the base extension's verification hook (FIRST action) ────────────────
TS_VERIFY=""
if [ -f "$HERE/typescript-verify.sh" ]; then
  TS_VERIFY="$HERE/typescript-verify.sh"
elif [ -f "$HERE/../../typescript/scripts/typescript-verify.sh" ]; then
  TS_VERIFY="$HERE/../../typescript/scripts/typescript-verify.sh"
fi

if [ -z "$TS_VERIFY" ]; then
  echo "$PROG ERROR: cannot resolve the base extension's typescript-verify.sh -- tried '$HERE/typescript-verify.sh' (deployed) and '$HERE/../../typescript/scripts/typescript-verify.sh' (source store); this hook cannot delegate" >&2
  exit 1
fi

echo "$PROG delegating to base hook: $TS_VERIFY"
if bash "$TS_VERIFY" "$TASK_NUMBER" "$TASK_TYPE" "$TASK_DIR" "$SESSION_ID" "$OPERATION"; then
  echo "$PROG delegation finding: ran_pass ($TS_VERIFY)"
  ran_pass=$((ran_pass + 1))
else
  echo "$PROG delegation finding: ran_fail ($TS_VERIFY, exit $?)"
  ran_fail=$((ran_fail + 1))
fi

# ── Port equivalence case-list check ─────────────────────────────────────────────────────────
CASE_LIST_VALIDATOR="$HERE/port-case-list-validate.sh"
CASE_LIST_FILE="case-list.json"
if [ ! -f "$CASE_LIST_VALIDATOR" ]; then
  echo "$PROG ERROR: cannot resolve port-case-list-validate.sh at '$CASE_LIST_VALIDATOR'" >&2
  exit 1
fi
if [ ! -f "$CASE_LIST_FILE" ]; then
  echo "$PROG SKIP: no $CASE_LIST_FILE found at cwd -- case-list verification not attempted"
  skipped_no_command=$((skipped_no_command + 1))
else
  echo "$PROG running case-list check: $CASE_LIST_VALIDATOR $CASE_LIST_FILE"
  if bash "$CASE_LIST_VALIDATOR" "$CASE_LIST_FILE"; then
    echo "$PROG case-list finding: ran_pass ($CASE_LIST_FILE)"
    ran_pass=$((ran_pass + 1))
  else
    echo "$PROG case-list finding: ran_fail ($CASE_LIST_FILE)"
    ran_fail=$((ran_fail + 1))
  fi
fi

# ── Module-layering check ────────────────────────────────────────────────────────────────────
LAYERING_LINT="$HERE/port-layering-lint.sh"
MODULE_MAP_FILE="module-map.json"
if [ ! -f "$LAYERING_LINT" ]; then
  echo "$PROG ERROR: cannot resolve port-layering-lint.sh at '$LAYERING_LINT'" >&2
  exit 1
fi
if [ ! -f "$MODULE_MAP_FILE" ]; then
  echo "$PROG SKIP: no $MODULE_MAP_FILE found at cwd -- layering verification not attempted"
  skipped_no_command=$((skipped_no_command + 1))
else
  echo "$PROG running layering check: $LAYERING_LINT $MODULE_MAP_FILE"
  if bash "$LAYERING_LINT" "$MODULE_MAP_FILE"; then
    echo "$PROG layering finding: ran_pass ($MODULE_MAP_FILE)"
    ran_pass=$((ran_pass + 1))
  else
    echo "$PROG layering finding: ran_fail ($MODULE_MAP_FILE)"
    ran_fail=$((ran_fail + 1))
  fi
fi

echo "$PROG summary: ran_pass=${ran_pass} ran_fail=${ran_fail} skipped_no_command=${skipped_no_command}"
exit 0
