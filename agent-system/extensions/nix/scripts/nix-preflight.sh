#!/usr/bin/env bash
# nix-preflight.sh — Nix extension preflight validation hook
#
# Called by skill_preflight_update() in skill-base.sh after status update.
# Validates that nix tooling is available before research/implementation begins.
#
# Positional args (5 required):
#   $1 = task_number   $2 = task_type   $3 = task_dir   $4 = session_id   $5 = operation

set -euo pipefail

# shellcheck disable=SC2034  # These 5 positional args are part of skill_run_extension_hook's
# documented, stable calling contract (skill-base.sh) shared by every extension's context
# hook -- this particular hook reports static environment info and does not need any of them,
# but the parameter slots are kept for interface parity with sibling hooks that do.
TASK_NUMBER="${1:-}"
# shellcheck disable=SC2034
TASK_TYPE="${2:-}"
# shellcheck disable=SC2034
TASK_DIR="${3:-}"
# shellcheck disable=SC2034
SESSION_ID="${4:-}"
# shellcheck disable=SC2034
OPERATION="${5:-}"

warnings=0

# Check that nix is available (warn but do not fail)
if ! command -v nix &>/dev/null; then
  echo "[nix-preflight] WARNING: 'nix' command not found — nix tasks may be limited" >&2
  warnings=$((warnings + 1))
fi

# Check for flake.nix if this looks like a flake project (non-fatal)
if [ -d ".git" ] && [ ! -f "flake.nix" ]; then
  echo "[nix-preflight] NOTE: No flake.nix found in repository root"
fi

# Recommend a clean tree before a rebuild (non-fatal; never fails, never counts as a warning).
# A .nix module or flake.lock that was never `git add`ed is invisible to `nixos-rebuild --flake`
# / `home-manager switch --flake` evaluation -- see nixos-rebuild-guide.md's "Before You
# Rebuild: Commit or Stage First". Scoped to *.nix/flake.lock so a routinely-regenerated
# .claude-extensions.json alone never triggers this.
if [ -d ".git" ] && [ -f "flake.nix" ]; then
  dirty_nix_files=$(git status --porcelain -- '*.nix' 'flake.lock' 2>/dev/null || true)
  if [ -n "$dirty_nix_files" ]; then
    echo "[nix-preflight] NOTE: untracked or modified .nix/flake.lock files detected -- a never-tracked file is invisible to a flake rebuild. Recommend committing or staging before the next rebuild (never done automatically; the agent offers, the user decides):"
    while IFS= read -r line; do
      echo "[nix-preflight]   ${line}"
    done <<< "$dirty_nix_files"
  fi
fi

if [ "$warnings" -eq 0 ]; then
  echo "[nix-preflight] Preflight OK: nix tooling available"
fi

exit 0
