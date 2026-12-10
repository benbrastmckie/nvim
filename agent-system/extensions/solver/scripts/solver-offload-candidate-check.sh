#!/usr/bin/env bash
# solver-offload-candidate-check.sh - Verification-stage lifecycle hook (declared under
# solver/manifest.json's top-level "hooks": {"verification": ...}, Phase 5). Called by
# skill_run_extension_hook "verification" (skill-base.sh / command-gate-out.sh) AFTER the
# completing agent has returned and its artifacts have been validated.
#
# Positional args (5, the fixed contract every lifecycle hook receives):
#   $1 = task_number   $2 = task_type   $3 = task_dir   $4 = session_id   $5 = operation
#
# WHAT THIS DOES: if the completing task's own local build ran long enough that renting a
# machine for the SAME wall time would have cost more than the high end of what offloading it
# would itself have cost (per solver-offload-estimate.sh's own ledger-derived range), this is an
# "it should have been offloaded" signal -- a candidate worth recording for later review, via
# Phase 1's `solver-offload-ledger.sh record-candidate`.
#
# RECORDING IS NOT ACTING: this script NEVER calls solver-offload-run.sh, NEVER calls a
# provider/provisioning function, and makes NO network call anywhere -- the only side effect is
# a local `record-candidate` ledger write. This is intended to be checkable by direct text
# inspection, not merely asserted: see test-solver-offload-candidate-check.sh's static
# assertion.
#
# EITHER FIGURE UNAVAILABLE -> RECORD NOTHING, EXIT 0. A hook that cannot compare is not a
# failure: no actual duration in .return-meta.json, no readable policy/shape, no price-table
# entry for the shape, or "cannot estimate" from the estimator (no ledger history for this
# target or its shape) all degrade identically to "nothing recorded, exit 0" -- the same
# lifecycle-hook contract typescript-verify.sh already documents (a non-zero exit is reserved
# for THIS SCRIPT failing, never for a finding about the target).
#
# Exit codes: always 0 when this script itself ran to completion (per the lifecycle-hook
# contract -- a finding, or the absence of one, is never a non-zero exit). The hook's own
# invoker (skill_run_extension_hook) treats non-zero as "non-blocking warning" regardless, but
# this script does not rely on that: every path below ends in an explicit `exit 0`.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-cost-lib.sh"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-policy-lib.sh"

task_number="${1:-}"
task_type="${2:-}"
task_dir="${3:-}"
session_id="${4:-}"
operation="${5:-}"

echo "[solver-offload-candidate-check] task=${task_number} type=${task_type} op=${operation} session=${session_id}"

if [ -z "$task_dir" ] || [ ! -d "$task_dir" ]; then
  echo "[solver-offload-candidate-check] SKIP: no task_dir given or it does not exist -- nothing to compare"
  exit 0
fi

return_meta="${task_dir}/.return-meta.json"
if [ ! -f "$return_meta" ]; then
  echo "[solver-offload-candidate-check] SKIP: no .return-meta.json at ${task_dir} -- cannot read an actual duration"
  exit 0
fi

# ── Actual: this task's own measured wall time, from .return-meta.json's metadata ────────────
actual_seconds="$(jq -r '.metadata.duration_seconds // empty' "$return_meta" 2>/dev/null)"
if [ -z "$actual_seconds" ]; then
  started_at="$(jq -r '.metadata.started_at // empty' "$return_meta" 2>/dev/null)"
  if [ -n "$started_at" ]; then
    started_epoch="$(date -u -d "$started_at" +%s 2>/dev/null || true)"
    if [ -n "$started_epoch" ]; then
      actual_seconds=$(( $(date -u +%s) - started_epoch ))
    fi
  fi
fi
if [ -z "$actual_seconds" ] || [ "$actual_seconds" -le 0 ] 2>/dev/null; then
  echo "[solver-offload-candidate-check] SKIP: no usable actual duration in .return-meta.json -- cannot compare"
  exit 0
fi

# ── Target name: this task directory's own slug, with the numeric prefix stripped ────────────
target="$(basename "$task_dir" | sed -E 's/^[0-9]+_//')"
if [ -z "$target" ]; then
  echo "[solver-offload-candidate-check] SKIP: could not derive a target name from ${task_dir}"
  exit 0
fi

# ── Policy: the shape this would have been priced/offloaded against. No policy (or no
#    default_shape) means there is nothing to compare the actual cost TO, so no comparison is
#    attempted -- same absent-is-normal posture as the Stage 3.5 injection. ──────────────────
shape_json="$(solver_offload_default_shape 2>/dev/null)"
if [ -z "$shape_json" ]; then
  echo "[solver-offload-candidate-check] SKIP: no policy file (or no default_shape) -- nothing to compare against"
  exit 0
fi
provider="$(echo "$shape_json" | jq -r '.provider // empty')"
server_type="$(echo "$shape_json" | jq -r '.server_type // empty')"
location="$(echo "$shape_json" | jq -r '.location // empty')"
if [ -z "$provider" ] || [ -z "$server_type" ] || [ -z "$location" ]; then
  echo "[solver-offload-candidate-check] SKIP: default_shape is missing provider/server_type/location"
  exit 0
fi

entry="$(cost_lookup_shape "$provider" "$server_type" "$location" 2>/dev/null)"
if [ -z "$entry" ]; then
  echo "[solver-offload-candidate-check] SKIP: no price-table entry for (${provider}, ${server_type}, ${location})"
  exit 0
fi
hourly="$(echo "$entry" | jq -r '.hourly_usd // empty')"
if [ -z "$hourly" ]; then
  echo "[solver-offload-candidate-check] SKIP: price-table entry carries no hourly_usd"
  exit 0
fi

billed_hours="$(cost_billed_hours "$actual_seconds")"
actual_cost_usd="$(awk -v h="$hourly" -v bh="$billed_hours" 'BEGIN { printf "%.6f", h * bh }')"

# ── Expected: the estimator's own ledger-derived range for this target (or its shape), via
#    solver-offload-estimate.sh. "cannot estimate" (no ledger history at all) degrades to
#    record-nothing, exactly like every other unavailable-figure case above. ──────────────────
estimate_out="$(bash "${SCRIPT_DIR}/solver-offload-estimate.sh" --target "$target" \
  --provider "$provider" --server-type "$server_type" --location "$location" 2>/dev/null)" || {
  echo "[solver-offload-candidate-check] SKIP: solver-offload-estimate.sh failed to run"
  exit 0
}
cost_line="$(echo "$estimate_out" | grep -E '^Compute cost: ' || true)"
if [ -z "$cost_line" ]; then
  echo "[solver-offload-candidate-check] SKIP: estimator reports 'cannot estimate' for this target/shape -- no comparison basis"
  exit 0
fi
expected_low="$(echo "$cost_line" | sed -E 's/^Compute cost: \$([0-9.]+) - \$([0-9.]+).*/\1/')"
expected_high="$(echo "$cost_line" | sed -E 's/^Compute cost: \$([0-9.]+) - \$([0-9.]+).*/\2/')"
if [ -z "$expected_low" ] || [ -z "$expected_high" ]; then
  echo "[solver-offload-candidate-check] SKIP: could not parse the estimator's Compute cost range"
  exit 0
fi

# ── Over-cost comparison: the actual (local, rental-equivalent) cost exceeds the HIGH end of
#    what offloading this target would itself have cost. Staying within -- or even above the
#    LOW end of -- the offload range is ordinary variance, not an over-cost signal; exceeding
#    even the generous high end is. ─────────────────────────────────────────────────────────────
over="$(awk -v a="$actual_cost_usd" -v e="$expected_high" 'BEGIN { print (a > e) ? "1" : "0" }')"
if [ "$over" != "1" ]; then
  echo "[solver-offload-candidate-check] actual \$${actual_cost_usd} (billed ${billed_hours}h at \$${hourly}/h) did not exceed expected high \$${expected_high} for '${target}' -- no candidate recorded"
  exit 0
fi

reason="task ${task_number} ('${target}'): local build cost (billed ${billed_hours}h at \$${hourly}/h = \$${actual_cost_usd}) exceeded the high end of this target's own offload estimate (\$${expected_low}-\$${expected_high}) -- consider offloading next time"
record_out="$(bash "${SCRIPT_DIR}/solver-offload-ledger.sh" record-candidate "$target" "$expected_low" "$expected_high" "$reason" 2>&1)" || true
echo "[solver-offload-candidate-check] OVER-COST: ${reason}"
echo "[solver-offload-candidate-check] ${record_out}"

exit 0
