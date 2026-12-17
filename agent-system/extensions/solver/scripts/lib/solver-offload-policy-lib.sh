#!/usr/bin/env bash
# solver-offload-policy-lib.sh - Absent-safe reader for the solver extension's cloud offload
# standing authorization (offload-policy.json: ceiling_usd, campaign_ceiling_usd, default_shape,
# provider, default_solve_site, sweep_destroy_enabled).
#
# ABSENCE IS THE NORMAL PATH, NOT AN ERROR: every function below returns 1 with NO stdout when
# the policy file is absent, malformed, or carries no numeric ceiling_usd. A caller (the Stage
# 3.5 solver_cloud_context injection in orchestrate-build-dispatch.sh) MUST treat a non-zero
# return from solver_offload_ceiling_usd the same way it treats an absent file: nothing is
# offloaded. This mirrors cost_table_path()/cost_lookup_shape()'s own miss-is-empty-and-1
# contract in solver-offload-cost-lib.sh -- never fabricate a ceiling or a shape.
#
# INDEPENDENT FAILURE FOR default_solve_site: solver_offload_default_solve_site validates ONLY
# its own field and is deliberately NOT part of solver_offload_policy_read's whole-policy gate.
# A one-character typo in default_solve_site must therefore degrade to "the site is unresolved,
# render exactly what was rendered before this field existed" -- it must NOT mean "nothing is
# offloaded", and it must NOT stop solver_offload_ceiling_usd or solver_offload_default_shape
# from reading. Those two readers consequently never consult the site field. The reverse
# direction is intentional and not a coupling defect: the site reader does go through
# solver_offload_policy_read, so a policy with no numeric ceiling_usd yields an unresolved site
# too -- a cloud mandate under a policy that authorizes no spend at all would be incoherent.
#
# INDEPENDENT FAILURE FOR campaign_ceiling_usd, in BOTH directions: solver_offload_campaign_ceiling_usd
# reads the policy file directly and validates ONLY its own field. A missing or mistyped
# campaign_ceiling_usd therefore never stops the three readers above from reading, and a policy
# with no numeric ceiling_usd does not hide a readable campaign ceiling from the rental entry
# points that check it.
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

# solver_offload_default_solve_site -- echoes the policy's declared default solving site, which is
# one of exactly two accepted values: `cloud` or `local`. Returns 1 with NO stdout when the
# policy cannot be read, when the field is absent, or when it carries any other value. An ABSENT
# field is the documented normal state for a policy written before this field existed and is NOT
# noted on stderr; an UNRECOGNIZED value IS noted on stderr naming the file and the offending
# value, matching the malformed-JSON and missing-ceiling precedents above, so a typo is not
# silently invisible.
#
# A non-zero return means "the site is unresolved" and the caller must render exactly what it
# rendered before this field existed -- never a mandate to rent. See the INDEPENDENT FAILURE
# note in this file's header for why this reader is not folded into the whole-policy gate.
solver_offload_default_solve_site() {
  local policy site file
  policy="$(solver_offload_policy_read)" || return 1
  site="$(echo "$policy" | jq -r '.default_solve_site // empty')"
  if [ -z "$site" ]; then
    return 1
  fi
  case "$site" in
    cloud|local)
      echo "$site"
      return 0
      ;;
    *)
      file="$(solver_offload_policy_path)"
      echo "ERROR: solver_offload_default_solve_site: ${file} declares default_solve_site='${site}', which is neither 'cloud' nor 'local' -- treating the site as unresolved (behaviour unchanged from before this field existed)" >&2
      return 1
      ;;
  esac
}

# solver_offload_campaign_ceiling_usd -- echoes the policy's cumulative ceiling (a bare number):
# the most the runs opened by ONE caller identity may spend in total, checked before each
# additional rental by solver-offload-ledger.sh's `check-campaign`. Returns 1 with NO stdout
# when the file is absent, unparseable, or carries no campaign_ceiling_usd -- all silent on
# stderr, since a policy without the field is the documented "no cumulative check" state (and
# an unparseable file is already reported by solver_offload_policy_read). A campaign_ceiling_usd
# that is present but NOT a number IS noted on stderr naming the file and the offending value,
# so a typo is not silently invisible.
#
# A non-zero return means "there is no cumulative ceiling to check against": the caller skips
# the check and says so. See the INDEPENDENT FAILURE note in this file's header.
solver_offload_campaign_ceiling_usd() {
  local file value
  file="$(solver_offload_policy_path)"
  [ -f "$file" ] || return 1
  value="$(jq -c '.campaign_ceiling_usd // empty' "$file" 2>/dev/null)" || return 1
  [ -n "$value" ] || return 1
  if ! echo "$value" | jq -e 'numbers' >/dev/null 2>&1; then
    echo "ERROR: solver_offload_campaign_ceiling_usd: ${file} declares campaign_ceiling_usd=${value}, which is not a number -- treating the cumulative ceiling as absent (no cumulative check)" >&2
    return 1
  fi
  echo "$value" | jq -r '.'
  return 0
}

# solver_offload_sweep_destroy_enabled -- echoes "true" only when the policy file reads and its
# sweep_destroy_enabled field is JSON true; echoes "false" for an absent field, a non-true value,
# an unparseable file, or a missing file. FAIL-CLOSED IN BOTH DIRECTIONS: unlike every other
# reader in this file, this one never returns 1 with no output -- it always echoes exactly
# "true" or "false", because its caller (the standing sweep) needs an unconditional answer to
# "may I destroy", and an unreadable policy must never be mistaken for either "destroying is
# enabled" (dangerous) or "I don't know, so skip the check" (equally dangerous, since skipping
# the check is indistinguishable from enabling it at the one place that matters). The owner's
# own policy-file edit is the only way this ever echoes "true" -- no CLI flag, override
# environment variable, or per-invocation argument reaches this field.
solver_offload_sweep_destroy_enabled() {
  local file value
  file="$(solver_offload_policy_path)"
  if [ ! -f "$file" ]; then
    echo "false"
    return 0
  fi
  value="$(jq -r 'if (.sweep_destroy_enabled // false) == true then "true" else "false" end' "$file" 2>/dev/null)" || {
    echo "false"
    return 0
  }
  [ "$value" = "true" ] && echo "true" || echo "false"
  return 0
}
