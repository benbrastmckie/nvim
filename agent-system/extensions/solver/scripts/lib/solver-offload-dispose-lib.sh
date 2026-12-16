#!/usr/bin/env bash
# solver-offload-dispose-lib.sh - The single disposal-authority implementation for the solver
# extension's cloud offload transport. Every exit path that must tear down a rented resource
# (the run script's EXIT trap, the snapshot script's EXIT trap, and the standalone reaper) calls
# the one public function below, `dispose_owned_by_label`, instead of each maintaining its own
# copy of "query by label, destroy everything found".
#
# WHY THIS EXISTS: a real incident during this transport's own development. A `provider_create`
# call (see lib/solver-offload-provider.sh's contract) can exit 0 -- the resource genuinely
# created -- while still failing to return a parseable id, because the underlying provider CLI
# printed an advisory line ahead of its JSON body, breaking a naive parse. Two callers each read
# that resulting empty id as "nothing was ever created" and skipped
# teardown entirely, even though each already called the label-scoped `provider_list_owned` query
# as a FALLBACK -- but only inside the branch gated on the identifier being empty, never on the
# much more common known-identifier path. Two real servers were left running and had to be found
# and destroyed by hand.
#
# THE GUARD: `provider_list_owned` is queried UNCONDITIONALLY here, on every call, never gated on
# whether the caller's own cached identifier is empty. An empty or unparsed identifier may never
# be read as "nothing to destroy" -- the label-scoped listing is the teardown AUTHORITY, not a
# fallback consulted only on identifier failure.
#
# UNION, NOT SOLE AUTHORITY: the destroy target set is the de-duplicated UNION of the caller's
# own known identifier (when non-empty) and everything the label query returns. A provider whose
# listing lags its own create call (the normal case immediately after a fresh create) would
# otherwise cause a pure "listing is the only input" design to destroy nothing on the path that
# today correctly destroys the one resource the caller just created. The known identifier
# INFORMS the destroy; it never alone DECIDES there is nothing to do, and it never alone decides
# there IS something -- the listing's own findings are never discarded either.
#
# CLASSIFICATION (see the run record's own resources[] entries, read via
# lib/solver-offload-runstate-lib.sh's `runstate_get_resources`, never by reaching into run.json's
# layout directly): each resource the destroy set targets is matched one-to-one against that
# run's own recorded resources[] entries --
#   - an id matching an `id_known: true` entry        -> ANTICIPATED (ordinary teardown)
#   - no id match, but an unconsumed `id_known: false` -> ANTICIPATED, RECOVERED (the
#     intent entry of the same type remains           empty-identifier recovery case this
#                                                       transport already understood)
#   - no id match and no unconsumed intent entry       -> GENUINE LEAK: reported loudly
#     of that type remains                             (`[LEAK DETECTED]`, stderr) and
#                                                       recorded durably via
#                                                       runstate_record_resource BEFORE the
#                                                       destroy attempt (so a crash between
#                                                       report and destroy still leaves a
#                                                       trace for the out-of-process reaper)
# Every kind is destroyed regardless of classification EXCEPT one: a target whose resolved type
# is "snapshot" is NEVER passed to `provider_destroy` by this function, under any classification
# and under dry-run alike -- a warm dependency snapshot is a deliverable the run produced, not a
# leak to reclaim, and this exclusion is what makes that true mechanically rather than by the
# caller's own bookkeeping discipline (`id_known` alone only reclassifies the image from leak to
# anticipated; it does not stop the destroy call). The single-id deletion path a caller or
# operator uses when a snapshot genuinely should go is `provider_snapshot_delete <id>`
# (lib/solver-offload-provider.sh) -- a deliberate, explicit act this function deliberately does
# not perform on a caller's behalf. Every OTHER kind is destroyed regardless of classification --
# silently reaping a genuine leak would reproduce the original incident's outcome one step
# removed. Only the reporting differs there.
#
# MESSAGE VOCABULARY (preserved verbatim from the pre-existing call sites; callers must not
# re-derive their own wording for a per-resource outcome -- this is now the only place it lives):
#   [DESTROYED] <type> <id> (run <run_id>)
#   [DESTROYED] <type> <id> (recovered via label query, run <run_id>)
#   [RETRY] destroy <type> <id> (run <run_id>) failed, attempt <n>/<bound> -- retrying
#   [ERROR] failed to destroy <type> <id> (run <run_id>) -- finish with: bash <reap_hint>
#   [LEAK DETECTED] <type> <id> (run <run_id>) -- not recorded by this run's resources   (stderr)
#   [DRY-RUN] would destroy: <type> <id> (run <run_id>) [-- LEAK, not recorded by this run]
#   [RETAINED] snapshot <id> (run <run_id>)                        -- type-excluded, never destroyed
#   [RETAINED] snapshot <id> (recovered via label query, run <run_id>)
#
# DESTROY RETRY: a single `provider_destroy` call is retried a bounded number of consecutive
# times on failure (a DNS blip or a transient provider-API error, not a sustained outage) before
# the unchanged [ERROR] line above is emitted. Both the attempt count and the inter-attempt sleep
# are library-level constants, each overridable by an environment variable for the test suite --
# never a magic number inline at the call site:
#   SOLVER_OFFLOAD_DESTROY_RETRY_ATTEMPTS (default 3) -- total attempts, including the first.
#   SOLVER_OFFLOAD_DESTROY_RETRY_SLEEP_SECONDS (default 2) -- sleep between attempts.
# Each retried attempt emits the [RETRY] line above (stderr) so a retried destroy is visible
# rather than silent; the [ERROR] line is emitted at most once per resource, only after the bound
# is exhausted, with its wording and the reap hint unchanged from before this retry existed.
#
# DRY-RUN: when the caller's own disposal is itself only a report (the reaper's `--dry-run`),
# nothing is destroyed and nothing is written to the run record -- every resource that WOULD be
# targeted is reported via the `[DRY-RUN]` line above (and a leak still gets its loud
# `[LEAK DETECTED]` line, since a dry-run exists precisely to surface what a real run would do).
# A snapshot target prints the same `[RETAINED]` line under dry-run as under a real call --
# never "would destroy": the exclusion is unconditional, not a dry-run-only report.
#
# EXIT STATUS: returns 0 when everything targeted was actually destroyed (or, under dry-run,
# simply reports 0 regardless -- a dry-run never fails on account of what it found); returns 1
# when any targeted resource was left undestroyed by a real (non-dry-run) call.
#
# This file follows the sibling-library discipline: sourced only, never executed directly; sets
# no shell options of its own; never calls `exit` (a destroy failure is communicated via return
# status only, leaving every exit-status decision to the caller); every internal name is local to
# its function or prefixed with a leading underscore.
#
# Usage:
#   source "${SCRIPT_DIR}/lib/solver-offload-provider.sh"     # provider_list_owned/provider_destroy
#   source "${SCRIPT_DIR}/lib/solver-offload-runstate-lib.sh" # runstate_get_resources/runstate_record_resource
#   source "${SCRIPT_DIR}/lib/solver-offload-dispose-lib.sh"
#   dispose_owned_by_label "$RUN_ID" "$RUN_LABEL" "$KNOWN_ID" "$KNOWN_TYPE" "$REAP_HINT" [<dry_run:0|1>]

# dispose_owned_by_label <run_id> <run_label> <known_id> <known_type> <reap_hint> [<dry_run:0|1>]
#   run_id      -- the run this disposal belongs to (for record lookups and message text).
#   run_label   -- the label `provider_list_owned` queries by.
#   known_id    -- the caller's own cached resource identifier; may be empty.
#   known_type  -- the resource type for known_id ("server"/"snapshot"); ignored if known_id is
#                  empty.
#   reap_hint   -- the script-plus-args string to name after "bash" in an [ERROR] line (never
#                  including the leading "bash " itself -- this function adds it).
#   dry_run     -- 0 (default) performs real destroys; 1 reports only, destroys/records nothing.
dispose_owned_by_label() {
  local run_id="$1" run_label="$2" known_id="$3" known_type="$4" reap_hint="$5" dry_run="${6:-0}"
  local destroy_retry_attempts="${SOLVER_OFFLOAD_DESTROY_RETRY_ATTEMPTS:-3}"
  local destroy_retry_sleep="${SOLVER_OFFLOAD_DESTROY_RETRY_SLEEP_SECONDS:-2}"

  # Build the de-duplicated union of the known identifier and everything the label query
  # returns. provider_list_owned is consulted UNCONDITIONALLY -- never gated on known_id being
  # empty -- this is the guard itself.
  local -A seen_ids=()
  local -a target_ids=() target_types=()

  if [ -n "$known_id" ]; then
    seen_ids["$known_id"]=1
    target_ids+=("$known_id")
    target_types+=("$known_type")
  fi

  local owned line id rtype
  owned="$(provider_list_owned "$run_label" 2>/dev/null || true)"
  if [ -n "$owned" ]; then
    while IFS= read -r line; do
      [ -n "$line" ] || continue
      id="$(echo "$line" | awk '{print $1}')"
      rtype="$(echo "$line" | awk '{print $NF}')"
      [ -n "$id" ] || continue
      if [ -n "${seen_ids[$id]:-}" ]; then
        continue
      fi
      seen_ids["$id"]=1
      target_ids+=("$id")
      target_types+=("$rtype")
    done <<< "$owned"
  fi

  if [ "${#target_ids[@]}" -eq 0 ]; then
    return 0
  fi

  # Classify each target against the run's own recorded resources[] entries -- never against
  # known_id/known_type alone, so the known-identifier resource and every label-query find are
  # classified by the SAME rule (see this file's header).
  local -A known_true=()        # id -> type, from id_known:true record entries
  local -A intent_remaining=()  # type -> count of still-unconsumed id_known:false entries
  local rec rec_type rec_value rec_known records
  records="$(runstate_get_resources "$run_id" 2>/dev/null || true)"
  if [ -n "$records" ]; then
    while IFS= read -r rec; do
      [ -n "$rec" ] || continue
      rec_type="$(echo "$rec" | awk '{print $1}')"
      rec_value="$(echo "$rec" | awk '{print $2}')"
      rec_known="$(echo "$rec" | awk '{print $3}')"
      if [ "$rec_known" = "1" ]; then
        known_true["$rec_value"]="$rec_type"
      else
        intent_remaining["$rec_type"]=$(( ${intent_remaining["$rec_type"]:-0} + 1 ))
      fi
    done <<< "$records"
  fi

  local any_undestroyed=0
  local i classification
  for (( i=0; i<${#target_ids[@]}; i++ )); do
    id="${target_ids[$i]}"
    rtype="${target_types[$i]}"

    if [ -n "${known_true[$id]:-}" ]; then
      classification="anticipated"
    elif [ "${intent_remaining[$rtype]:-0}" -gt 0 ]; then
      classification="recovered"
      intent_remaining["$rtype"]=$(( intent_remaining["$rtype"] - 1 ))
    else
      classification="leak"
    fi

    if [ "$classification" = "leak" ]; then
      echo "[LEAK DETECTED] ${rtype} ${id} (run ${run_id}) -- not recorded by this run's resources" >&2
    fi

    # Type-scoped dispose-exclusion (see this file's header): a resolved type of "snapshot" is
    # NEVER passed to provider_destroy, under any classification, under dry-run or a real call
    # alike. Checked here, BEFORE the dry-run branch below, so the exclusion is mirrored in the
    # dry-run report too -- a retained snapshot never prints as "would destroy". Classification
    # is still fully computed above and still shown in the [RETAINED] line's own wording (the
    # same recovered/leak suffix the [DESTROYED] line below uses), so an operator can still tell
    # whether the image was anticipated. A leaked snapshot still gets the durable pre-destroy
    # trace write below the dry-run check would otherwise skip -- see the write's own comment.
    if [ "$rtype" = "snapshot" ]; then
      if [ "$dry_run" -ne 1 ] && [ "$classification" = "leak" ]; then
        runstate_record_resource "$run_id" "$rtype" "$id" 1 2>/dev/null || true
      fi
      case "$classification" in
        recovered|leak)
          echo "[RETAINED] ${rtype} ${id} (recovered via label query, run ${run_id})"
          ;;
        *)
          echo "[RETAINED] ${rtype} ${id} (run ${run_id})"
          ;;
      esac
      continue
    fi

    if [ "$dry_run" -eq 1 ]; then
      if [ "$classification" = "leak" ]; then
        echo "[DRY-RUN] would destroy: ${rtype} ${id} (run ${run_id}) -- LEAK, not recorded by this run"
      else
        echo "[DRY-RUN] would destroy: ${rtype} ${id} (run ${run_id})"
      fi
      any_undestroyed=1
      continue
    fi

    if [ "$classification" = "leak" ]; then
      # Durable trace BEFORE the destroy attempt: a crash between this report and the destroy
      # call must still leave something for the out-of-process reaper to find -- see this file's
      # header. The anticipated/recovered cases need no equivalent write: an "anticipated" id is
      # already fully recorded, and a "recovered" resource corresponds to an intent entry that
      # is already durable (it is simply never resolved to the real id here, matching this
      # transport's existing recovery behavior).
      runstate_record_resource "$run_id" "$rtype" "$id" 1 2>/dev/null || true
    fi

    local destroy_attempt=1 destroy_ok=0
    while [ "$destroy_attempt" -le "$destroy_retry_attempts" ]; do
      if provider_destroy "$id" "$rtype"; then
        destroy_ok=1
        break
      fi
      if [ "$destroy_attempt" -lt "$destroy_retry_attempts" ]; then
        echo "[RETRY] destroy ${rtype} ${id} (run ${run_id}) failed, attempt ${destroy_attempt}/${destroy_retry_attempts} -- retrying" >&2
        sleep "$destroy_retry_sleep"
      fi
      destroy_attempt=$(( destroy_attempt + 1 ))
    done

    if [ "$destroy_ok" -eq 1 ]; then
      case "$classification" in
        recovered|leak)
          echo "[DESTROYED] ${rtype} ${id} (recovered via label query, run ${run_id})"
          ;;
        *)
          echo "[DESTROYED] ${rtype} ${id} (run ${run_id})"
          ;;
      esac
    else
      echo "[ERROR] failed to destroy ${rtype} ${id} (run ${run_id}) -- finish with: bash ${reap_hint}" >&2
      any_undestroyed=1
    fi
  done

  if [ "$dry_run" -eq 1 ]; then
    return 0
  fi
  if [ "$any_undestroyed" -eq 1 ]; then
    return 1
  fi
  return 0
}
