#!/usr/bin/env bash
# solver-offload-provider.sh - Provider-agnostic dispatcher for the solver extension's cloud
# offload transport. Exactly one adapter file per cloud provider is permitted to name that
# provider's CLI, API, or token (see lib/solver-offload-provider-<name>.sh); every other script
# in this extension calls ONLY the eleven-function contract this dispatcher asserts, never a
# provider's CLI directly. This is what keeps "the provider becomes unusable" a one-file change
# (see the plan's Rollback/Contingency section) and what the provider-name leak lint in
# tests/test-solver-offload-provider-seam.sh exists to keep true over time.
#
# CONTRACT (fourteen functions, asserted present on every resolved adapter):
#   provider_preflight          -- answers reachability/account checks; prints named pass/fail
#                                   lines; returns non-zero on any failure
#   provider_server_types       -- lists available server types (optionally filtered by location)
#   provider_locations          -- lists available locations/regions
#   provider_create              -- creates a server from a cold base image; prints its id
#   provider_create_from_snapshot -- creates a server from a snapshot image id; prints its id
#   provider_wait_ready          -- blocks until a created server is reachable over SSH
#   provider_list_owned          -- lists resources carrying a given run label (NEVER unfiltered)
#   provider_destroy             -- destroys a resource by id
#   provider_snapshot_create     -- snapshots a server, stamping a description
#   provider_snapshot_find       -- finds a snapshot by description substring/fingerprint
#   provider_snapshot_delete     -- deletes a snapshot by id
#   provider_quota_report        -- reports current usage against the account's resource limit
#   provider_ssh_key_pubkey      -- prints the public-key material registered under a given name
#   provider_list_all            -- prints the FULL, unfiltered resource inventory, display only
#
# The last two were added during Phase 1 implementation (widening the contract in place, exactly
# as the plan's Phase 1 Scope Hypothesis sanctioned): the preflight script's SSH-key check and
# "shared account" visibility warning both need provider-specific calls, and the only
# alternative -- calling an adapter's own internal helper function directly from a
# provider-agnostic script -- would plant the provider's own name outside the adapter file,
# which is exactly what the provider-name leak lint in
# tests/test-solver-offload-provider-seam.sh exists to catch. `provider_list_all` is display-only
# and MUST NEVER feed a destroy/reap decision -- provider_list_owned is the only sanctioned
# source of ids for that.
#
# A missing function is a loud refusal naming the function and the adapter -- never a silent
# no-op -- because a silently-missing provisioning step is exactly the failure mode that leaves a
# rented machine running with nothing left to destroy it.
#
# Sourced only, never executed directly.
#
# Usage:
#   SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
#   source "${SCRIPT_DIR}/lib/solver-offload-provider.sh"
#   solver_offload_provider_load || exit 2
#                                   # resolves SOLVER_OFFLOAD_PROVIDER, sources the adapter,
#                                   # asserts the full contract; RETURNS 1 on any resolution
#                                   # failure (see the contract note on the function itself) --
#                                   # every caller is responsible for its own report and its own
#                                   # exit

# solver_offload_provider_config_path -- echoes the config file solver_offload_provider_load
# reads the default provider name from when SOLVER_OFFLOAD_PROVIDER is unset. One file, not
# scattered defaults, so "which provider is active" has one answer.
solver_offload_provider_config_path() {
  echo "${XDG_CONFIG_HOME:-$HOME/.config}/solver-offload/provider.conf"
}

# _solver_offload_provider_contract -- the fourteen required function names, one per line.
_solver_offload_provider_contract() {
  cat <<'EOF'
provider_preflight
provider_server_types
provider_locations
provider_create
provider_create_from_snapshot
provider_wait_ready
provider_list_owned
provider_destroy
provider_snapshot_create
provider_snapshot_find
provider_snapshot_delete
provider_quota_report
provider_ssh_key_pubkey
provider_list_all
EOF
}

# solver_offload_provider_load [<lib_dir>] -- resolves the provider name (argv override is never
# used; this reads only SOLVER_OFFLOAD_PROVIDER or the config file so no caller can silently
# bypass the one-adapter-per-provider seam via a stray positional arg), sources
# lib/solver-offload-provider-<name>.sh from <lib_dir> (default: the directory this file itself
# lives in), and asserts every contract function above is now defined. Writes a named ERROR line
# to stderr and RETURNS 1 on:
#   - no provider name resolved (neither env var nor config file)
#   - the named adapter file does not exist
#   - the adapter fails to source cleanly
#   - the adapter is missing one or more contract functions (ALL missing functions are named,
#     not just the first, so a single re-run surfaces the whole gap)
#
# CONTRACT, STATED AT THE DEFINITION BECAUSE A CALLER DEPENDS ON IT: this function RETURNS
# non-zero on every failure above. It never terminates the calling script. Each caller is
# therefore responsible for its own report and its own exit status; the sanctioned shape is
#
#   solver_offload_provider_load "${SCRIPT_DIR}/lib" || exit 2
#
# A library function that terminates the process instead takes the decision about how loudly to
# report away from the only code that knows how it was called. A caller that wraps the call in an
# `if ... 2>SOMEFILE; then` in order to present the diagnostic itself cannot reach its own
# else-branch if the function has already killed the script -- the diagnostic lands in the
# redirect target and nothing reaches the terminal, which for the commonest failure of all (an
# absent ~/.config/solver-offload/provider.conf) means a run that prints its header and stops.
# Returning is what keeps a missing provider loud wherever it is called from.
solver_offload_provider_load() {
  local lib_dir="${1:-}"
  if [ -z "$lib_dir" ]; then
    lib_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  fi

  local provider_name="${SOLVER_OFFLOAD_PROVIDER:-}"
  if [ -z "$provider_name" ]; then
    local cfg
    cfg="$(solver_offload_provider_config_path)"
    if [ -f "$cfg" ]; then
      provider_name="$(grep -v '^[[:space:]]*#' "$cfg" | grep -v '^[[:space:]]*$' | head -1 | tr -d '[:space:]')"
    fi
  fi

  if [ -z "$provider_name" ]; then
    echo "ERROR: solver_offload_provider_load: no provider resolved. Set SOLVER_OFFLOAD_PROVIDER or write a provider name to $(solver_offload_provider_config_path)." >&2
    return 1
  fi

  local adapter="${lib_dir}/solver-offload-provider-${provider_name}.sh"
  if [ ! -f "$adapter" ]; then
    echo "ERROR: solver_offload_provider_load: unknown provider '${provider_name}' -- no adapter at ${adapter}" >&2
    return 1
  fi

  # shellcheck disable=SC1090
  if ! source "$adapter"; then
    echo "ERROR: solver_offload_provider_load: adapter '${adapter}' failed to source" >&2
    return 1
  fi

  local missing=()
  local fn
  while IFS= read -r fn; do
    [ -n "$fn" ] || continue
    if ! declare -F "$fn" >/dev/null 2>&1; then
      missing+=("$fn")
    fi
  done < <(_solver_offload_provider_contract)

  if [ "${#missing[@]}" -gt 0 ]; then
    echo "ERROR: solver_offload_provider_load: adapter '${adapter}' is missing required function(s):" >&2
    local m
    for m in "${missing[@]}"; do
      echo "  - ${m}" >&2
    done
    return 1
  fi

  SOLVER_OFFLOAD_RESOLVED_PROVIDER="$provider_name"
  export SOLVER_OFFLOAD_RESOLVED_PROVIDER
  return 0
}
