#!/usr/bin/env bash
# solver-offload-policy-lib.sh - Absent-safe reader for the solver extension's cloud offload
# standing authorization (offload-policy.json: ceiling_usd, default_shape, provider).
#
# ABSENCE IS THE NORMAL PATH, NOT AN ERROR: every function below returns 1 with NO stdout when
# the policy file is absent, malformed, or carries no numeric ceiling_usd. A caller (the Stage
# 3.5 solver_cloud_context injection in orchestrate-build-dispatch.sh) MUST treat a non-zero
# return from solver_offload_ceiling_usd the same way it treats an absent file: nothing is
# offloaded. This mirrors cost_table_path()/cost_lookup_shape()'s own miss-is-empty-and-1
# contract in solver-offload-cost-lib.sh -- never fabricate a ceiling or a shape.
#
# Reads agent-system/extensions/solver/context/project/solver/domain/offload-policy.json by
# default (git-tracked). SOLVER_OFFLOAD_POLICY_FILE overrides the path, for test fixtures.
#
# Sourced only, never executed directly.

# solver_offload_policy_path -- echoes the resolved policy-file path: SOLVER_OFFLOAD_POLICY_FILE
# if set (the test suite's own fixture), otherwise this extension's own tracked
# offload-policy.json, resolved from THIS library file's own location (never the caller's
# SCRIPT_DIR), so a caller anywhere gets the right path.
solver_offload_policy_path() {
  if [ -n "${SOLVER_OFFLOAD_POLICY_FILE:-}" ]; then
    echo "$SOLVER_OFFLOAD_POLICY_FILE"
    return 0
  fi
  local _policy_lib_dir
  _policy_lib_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  echo "${_policy_lib_dir}/../../context/project/solver/domain/offload-policy.json"
}

# solver_offload_policy_read -- echoes the full policy object as compact JSON, or returns 1 with
# no output when the file is absent, unparseable, or carries no numeric ceiling_usd. A malformed
# file is noted on stderr (so a typo is not silently invisible); an absent file is not -- an
# absent file is the documented normal "nothing is offloaded" state, not a defect to flag.
solver_offload_policy_read() {
  local file parsed
  file="$(solver_offload_policy_path)"
  if [ ! -f "$file" ]; then
    return 1
  fi
  parsed="$(jq -c '.' "$file" 2>/dev/null)" || {
    echo "ERROR: solver_offload_policy_read: malformed JSON at ${file} -- treating as absent (nothing offloaded)" >&2
    return 1
  }
  if ! echo "$parsed" | jq -e '.ceiling_usd | numbers' >/dev/null 2>&1; then
    echo "ERROR: solver_offload_policy_read: ${file} carries no numeric ceiling_usd -- treating as absent (nothing offloaded)" >&2
    return 1
  fi
  echo "$parsed"
  return 0
}

# solver_offload_ceiling_usd -- echoes the standing ceiling (a bare number), or returns 1 with no
# output when the policy cannot be read. Callers that accept a per-invocation
# --offload-ceiling override must apply it AFTER calling this (the override replaces, never
# merges with, the standing value).
solver_offload_ceiling_usd() {
  local policy
  policy="$(solver_offload_policy_read)" || return 1
  echo "$policy" | jq -r '.ceiling_usd'
}

# solver_offload_default_shape -- echoes the policy's default_shape object (provider,
# server_type, location) as compact JSON, or returns 1 with no output when the policy cannot be
# read or declares no default_shape.
solver_offload_default_shape() {
  local policy shape
  policy="$(solver_offload_policy_read)" || return 1
  shape="$(echo "$policy" | jq -c '.default_shape // empty')"
  [ -n "$shape" ] || return 1
  echo "$shape"
  return 0
}
