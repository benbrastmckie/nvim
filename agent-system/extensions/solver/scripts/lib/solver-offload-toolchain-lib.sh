#!/usr/bin/env bash
# solver-offload-toolchain-lib.sh - Resolves `lake` through the TARGET repository's own
# `lean-toolchain` pin (via `elan run <pin> lake`), never the first `lake` on PATH, and asserts
# the resolved Lake exposes the staging subcommands (`stage`/`unstage`) this transport depends
# on. Confirmed live this round: this machine's DEFAULT elan toolchain resolves Lake
# 5.0.0-src+2fcce72 (Lean 4.27.0-rc1), exposing only `get`/`put` -- a bare `lake` on PATH would
# fail this transport confusingly, not loudly, which is exactly what this precondition exists to
# prevent. The pinned toolchain (confirmed via the target repository's own `lean-toolchain`
# file) gives Lake 5.0.0-src+eb6cafb (Lean 4.35.0) with the full eight-subcommand cache surface.
#
# Sourced only, never executed directly.

# toolchain_read_pin <repo_dir> -- echoes the content of <repo_dir>/lean-toolchain (trimmed), or
# returns 1 if the file is absent/unreadable.
toolchain_read_pin() {
  local repo_dir="$1"
  local f="${repo_dir}/lean-toolchain"
  if [ ! -f "$f" ] || [ ! -r "$f" ]; then
    echo "ERROR: toolchain_read_pin: no readable lean-toolchain at ${f}" >&2
    return 1
  fi
  tr -d '[:space:]' < "$f"
}

# toolchain_lake <repo_dir> ARGS... -- runs `lake ARGS...` resolved through <repo_dir>'s own
# lean-toolchain pin via `elan run <pin> lake ARGS...`, executed WITH CWD set to <repo_dir> (a
# target repo path, not a module path, must be the cwd for lake to find its own lakefile).
# Never resolves a bare `lake` from PATH.
toolchain_lake() {
  local repo_dir="$1"; shift
  local pin
  pin="$(toolchain_read_pin "$repo_dir")" || return 1
  if ! command -v elan >/dev/null 2>&1; then
    echo "ERROR: toolchain_lake: 'elan' not found on PATH -- cannot resolve a pinned toolchain" >&2
    return 1
  fi
  ( cd "$repo_dir" && elan run "$pin" lake "$@" )
}

# toolchain_assert_staging_support <repo_dir> -- asserts the resolved lake's `cache --help`
# output lists BOTH `stage` and `unstage`. Refuses loudly, naming the resolved Lake version,
# when either is absent -- this is the exact failure mode a bare PATH `lake` hits on this
# machine's default toolchain (Lake 5.0.0-src+2fcce72, Lean 4.27.0-rc1, get/put only).
toolchain_assert_staging_support() {
  local repo_dir="$1"
  local help_out version_out
  help_out="$(toolchain_lake "$repo_dir" cache --help 2>&1)" || {
    echo "ERROR: toolchain_assert_staging_support: 'lake cache --help' failed: ${help_out}" >&2
    return 1
  }
  version_out="$(toolchain_lake "$repo_dir" --version 2>&1)"

  local missing=()
  echo "$help_out" | grep -q 'stage' || missing+=("stage")
  echo "$help_out" | grep -q 'unstage' || missing+=("unstage")

  if [ "${#missing[@]}" -gt 0 ]; then
    echo "ERROR: toolchain_assert_staging_support: resolved Lake (${version_out}) is missing required cache subcommand(s): ${missing[*]} -- this is a RESOLUTION bug (the wrong lake was resolved), not a missing feature in the target toolchain. Confirm the repository's own lean-toolchain pin is being used, not a bare PATH lake." >&2
    return 1
  fi

  echo "[PASS] toolchain_assert_staging_support: resolved Lake (${version_out}) exposes stage and unstage"
  return 0
}

# toolchain_cache_dir <repo_dir> -- echoes the resolved LAKE_CACHE_DIR for <repo_dir>'s own
# pinned toolchain (the per-toolchain, cross-project cache directory the guard library and
# unstage both operate on).
toolchain_cache_dir() {
  local repo_dir="$1"
  toolchain_lake "$repo_dir" env printenv LAKE_CACHE_DIR 2>/dev/null
}

# toolchain_lake_cached <repo_dir> ARGS... -- the OPT-IN cached form of toolchain_lake: sets
# LAKE_ARTIFACT_CACHE=true and LAKE_RESTORE_ARTIFACTS=true for the duration of ONE delegated
# toolchain_lake call, then delegates unchanged.
#
# WHY THIS IS A SEPARATE FUNCTION, not a change to toolchain_lake itself: toolchain_lake is also
# what toolchain_assert_staging_support uses for its read-only `lake cache --help` and
# `lake --version` probes, and what toolchain_cache_dir uses for `lake env printenv`. Setting the
# artifact-cache variables inside toolchain_lake would apply them to every one of those too -- a
# wider blast radius than the fix needs. A named wrapper keeps the variable names in exactly one
# place while making the opt-in visible at each call site that genuinely needs it.
#
# WHICH SITES NEED IT: the three staging-path sites of this transport --
#   1. the REMOTE `lake build` + `lake cache stage` pair (set by `export` inside
#      solver-offload-run.sh's own BUILD_CMD remote shell, not through this wrapper, because that
#      shell runs on the rented machine and never sources this library);
#   2. the LOCAL `lake cache unstage` (solver-offload-run.sh's `unstage` step);
#   3. the LOCAL `lake build --no-build` replay gate and the real build that follows it
#      (solver-offload-run.sh's `verify` step).
# Measured: on a tree built to the cross-machine failure shape, `lake build --no-build` returns
# exit 3 with no environment set and exit 0 under LAKE_ARTIFACT_CACHE=true alone. Omitting it on
# the local side is what made a returned remote solve re-solve on arrival.
#
# LAKE_RESTORE_ARTIFACTS is set alongside it because a caller that reads the BUILD DIRECTORY
# afterward (rather than only the cache) needs the artifacts materialised there -- the verify
# step's own real build does exactly that.
toolchain_lake_cached() {
  local repo_dir="$1"; shift
  # A subshell with explicit `export`, deliberately NOT a `VAR=value toolchain_lake ...` prefix:
  # the prefix form's persistence across a SHELL FUNCTION call is posix-mode-dependent in bash,
  # and the variables must reach the `elan run ... lake` CHILD PROCESS's environment, not merely
  # the calling shell's variable namespace. A subshell export is unambiguous on both counts and
  # leaves the caller's own environment untouched.
  (
    export LAKE_ARTIFACT_CACHE=true
    export LAKE_RESTORE_ARTIFACTS=true
    toolchain_lake "$repo_dir" "$@"
  )
}
