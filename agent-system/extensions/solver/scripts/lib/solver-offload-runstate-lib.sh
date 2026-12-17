#!/usr/bin/env bash
# solver-offload-runstate-lib.sh - Durable, atomically-written run records for the solver
# extension's cloud offload transport. Every resource this transport creates is recorded on
# disk BEFORE it exists remotely, so a kill at any point -- including the window between
# "intent to create" and "the provider returned an id" -- leaves a record the reaper can act on.
#
# Run directory: ${XDG_STATE_HOME:-$HOME/.local/state}/solver-offload/runs/<run_id>/run.json
#
# WRITE-BEFORE-CREATE: callers MUST call runstate_record_resource with the resource's
# label/type BEFORE issuing the adapter's create call, then call it again (or
# runstate_set_resource_id) with the resulting id immediately after the provider returns one.
# A kill between those two calls leaves a record naming the LABEL (not yet an id) -- this is
# exactly why disposal cannot depend on the id alone: the reaper resolves by querying the
# provider for resources carrying the run's label (provider_list_owned), never by reading an id
# out of a record that may never have received one.
#
# ATOMIC WRITES: every write goes to a temp file in the SAME directory as run.json, then `mv`
# (same-filesystem rename is atomic on every POSIX filesystem) -- a kill mid-write never leaves
# a truncated run.json; readers either see the old complete content or the new complete content,
# never a partial one.
#
# Sourced only, never executed directly.

# _runstate_root -- echoes the root directory holding every run's subdirectory.
_runstate_root() {
  echo "${XDG_STATE_HOME:-$HOME/.local/state}/solver-offload/runs"
}

# _runstate_dir <run_id> -- echoes the directory for one run.
_runstate_dir() {
  echo "$(_runstate_root)/$1"
}

# runstate_driver_pid_path <run_id> -- echoes the path to this run's own LOCAL driver-pid file:
# the real PID of the solver-offload-run.sh process actually driving this run (this process's
# own $$, written by runstate_record_driver_pid below). This exists because a caller that
# launches the driver detached (e.g. `setsid nohup bash solver-offload-run.sh ... & echo $!`)
# captures the backgrounded job's PID, which is NOT reliably the driver's own PID: `setsid`
# forks and its parent exits immediately right after handing off to the real (grandchild)
# driver process whenever setsid is not already a process-group leader when invoked this way --
# a confirmed live incident where a bounded `kill -0` waiter on that captured value read "writer
# gone" while the driver was still mid-run (still at its "sync" step on a two-hour rented
# machine). A caller that needs to know whether the DRIVER ITSELF is still alive should read
# this file instead of trusting `$!` from its own launch line. Public (no leading underscore,
# unlike the private `_runstate_*` path helpers above) since callers outside this library
# (solver-offload-run.sh itself, and any external launcher/waiter) need it directly.
runstate_driver_pid_path() {
  echo "$(_runstate_dir "$1")/driver.pid"
}

# runstate_record_driver_pid <run_id> [<pid>] -- writes <pid> (default: this process's own $$)
# to runstate_driver_pid_path's path, atomically (same-directory temp file + mv, matching
# _runstate_write_atomic's own convention). Callers invoke this only after the run directory is
# already guaranteed to exist (a fresh runstate_open call, an existing resumed run, or an
# --attach'd one) -- it does not create the directory itself. Best effort: a failure is reported
# but non-fatal, matching this library's other non-critical recorder functions (e.g.
# runstate_record_host_ip).
runstate_record_driver_pid() {
  local run_id="$1" pid="${2:-$$}"
  local dir path tmp
  dir="$(_runstate_dir "$run_id")"
  path="$(runstate_driver_pid_path "$run_id")"
  if [ ! -d "$dir" ]; then
    echo "ERROR: runstate_record_driver_pid: run directory does not exist for run '${run_id}': ${dir}" >&2
    return 1
  fi
  tmp="$(mktemp "${dir}/.driver.pid.tmp.XXXXXX")" || return 1
  printf '%s\n' "$pid" > "$tmp" 2>/dev/null || { rm -f "$tmp"; return 1; }
  mv -f "$tmp" "$path" 2>/dev/null || { rm -f "$tmp"; return 1; }
  return 0
}

# _runstate_file <run_id> -- echoes the run.json path for one run.
_runstate_file() {
  echo "$(_runstate_dir "$1")/run.json"
}

# _runstate_write_atomic <run_id> <json_content> -- writes <json_content> to run.json for
# <run_id> via a same-directory temp file plus `mv`. Returns 1 if the run directory does not
# exist (callers create it in runstate_open; this never silently creates it).
_runstate_write_atomic() {
  local run_id="$1" content="$2"
  local dir file tmp
  dir="$(_runstate_dir "$run_id")"
  file="$(_runstate_file "$run_id")"
  if [ ! -d "$dir" ]; then
    echo "ERROR: _runstate_write_atomic: run directory does not exist for run '${run_id}': ${dir}" >&2
    return 1
  fi
  tmp="$(mktemp "${dir}/.run.json.tmp.XXXXXX")" || return 1
  printf '%s' "$content" > "$tmp" || { rm -f "$tmp"; return 1; }
  mv -f "$tmp" "$file" || { rm -f "$tmp"; return 1; }
  return 0
}

# runstate_owner_identity -- echoes the identity of the caller for run-record OWNERSHIP purposes:
# SOLVER_OFFLOAD_OWNER when set and non-empty, else CLAUDE_CODE_SESSION_ID, else nothing. This
# is the one place the identity is derived; runstate_open stamps it on the record it creates and
# the reaper compares it against the stamp. An empty identity owns nothing -- a caller with no
# identity and a record with no stamp never match each other.
runstate_owner_identity() {
  echo "${SOLVER_OFFLOAD_OWNER:-${CLAUDE_CODE_SESSION_ID:-}}"
}

# runstate_set_owner <run_id> [<owner>] -- OVERWRITES the record's owner stamp (the field
# runstate_open sets once, at creation). <owner> defaults to the CALLER's own identity
# (runstate_owner_identity) when omitted; an empty resolved identity writes JSON null, matching
# runstate_open's own "no identity, no stamp" convention. For `--attach <run_id>` (Phase 5): a
# second process taking over an abandoned run becomes its real disposal owner, so a concurrent
# reap compares against the ATTACHING process's identity, not the original, now-dead one.
# Idempotent and non-fatal on a missing record, matching runstate_record_host_ip's own posture.
runstate_set_owner() {
  local run_id="$1" owner="${2:-$(runstate_owner_identity)}"
  local file content now
  file="$(_runstate_file "$run_id")"
  if [ ! -f "$file" ]; then
    echo "ERROR: runstate_set_owner: no run.json for run '${run_id}'" >&2
    return 1
  fi
  now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  content="$(jq --arg owner "$owner" --arg now "$now" \
    '.owner = (if $owner == "" then null else $owner end) | .last_updated = $now' "$file")" \
    || { echo "ERROR: runstate_set_owner: jq transform failed" >&2; return 1; }
  _runstate_write_atomic "$run_id" "$content"
}

# runstate_open <run_id> <label> <provider> <server_type> <location> <target_repo> <target>... --
# creates the run directory and the initial run.json. Called BEFORE any provider create call.
# phase_reached starts at "opened"; resources starts as an empty array; owner is the caller's
# own identity (runstate_owner_identity), or JSON null when the caller has none. The target
# positional is VARIADIC (one or more names): `.targets` is the array-valued PRIMARY field, and
# `.target` is a derived, space-joined display string kept for every reader that expects a
# scalar -- a single-target call (the common case) still writes a 1-element `.targets` and an
# identical `.target`, so no existing reader observes a behavior change. Refuses loudly (returns
# 1, no partial write) when no target is given.
#
# host_ip and build_dispatched_at both start null (see runstate_record_host_ip and
# runstate_mark_build_dispatched below for the two setters) -- they let a later process
# (--attach, --fetch, or a future sweep) tell an idle machine from a working one without an
# SSH-authenticated provider_wait_ready round-trip: a null host_ip means no address is known yet;
# a null build_dispatched_at means no build was ever dispatched (not worth an SSH check at all);
# a non-null build_dispatched_at with no closed_at means a build was dispatched and its outcome
# is not yet known (worth an SSH check).
#
# root_package and ceiling_usd_in_force also start null. root_package exists because
# `reap --fetch` requires `--package <root_pkg>` and the run record otherwise persists no package
# name at all -- an unattended sweep has no one to ask, so the value must be stamped onto the
# record itself (see runstate_record_root_package below). ceiling_usd_in_force exists so a reader
# (the driver's own in-run check, and the sweep) can tell WHICH ceiling value was actually in
# force for this run -- the policy file's own value can change between when the run opened and
# when it is later reconciled, and a `--offload-ceiling` override leaves no other trace. A null
# value means no ceiling was ever recorded and a reader must fall back to the policy file's own
# value and say so (see runstate_record_ceiling_in_force below).
runstate_open() {
  local run_id="$1" label="$2" provider="$3" server_type="$4" location="$5" target_repo="$6"
  shift 6
  local -a targets=("$@")
  if [ "${#targets[@]}" -eq 0 ]; then
    echo "ERROR: runstate_open: at least one target is required" >&2
    return 1
  fi
  local dir
  dir="$(_runstate_dir "$run_id")"
  mkdir -p "$dir" || { echo "ERROR: runstate_open: could not create run directory: ${dir}" >&2; return 1; }

  local now owner target_joined
  now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  owner="$(runstate_owner_identity)"
  target_joined="$(printf '%s ' "${targets[@]}")"
  target_joined="${target_joined% }"
  local content
  content="$(jq -n \
    --arg run_id "$run_id" --arg label "$label" --arg provider "$provider" \
    --arg server_type "$server_type" --arg location "$location" \
    --arg target_repo "$target_repo" --arg target "$target_joined" --arg now "$now" \
    --arg owner "$owner" --args \
    '{run_id: $run_id, label: $label, provider: $provider, server_type: $server_type,
      location: $location, target_repo: $target_repo, target: $target, targets: $ARGS.positional,
      owner: (if $owner == "" then null else $owner end),
      opened_at: $now, last_updated: $now, phase_reached: "opened",
      closed_at: null, resources: [], steps: [{phase: "opened", at: $now}],
      host_ip: null, build_dispatched_at: null,
      root_package: null, ceiling_usd_in_force: null}' \
    "${targets[@]}")"

  _runstate_write_atomic "$run_id" "$content"
}

# runstate_record_resource <run_id> <resource_type> <resource_label_or_id> [<id_known:0|1>] --
# appends (or updates, if a resource of the same type with no id yet exists) a resource entry.
# Called with id_known=0 (or omitted) BEFORE the provider create call (recording intent), and
# again with id_known=1 once the provider returns the real id -- this is the write-before-create
# ordering the whole reaper design depends on.
runstate_record_resource() {
  local run_id="$1" resource_type="$2" value="$3" id_known="${4:-0}"
  local file content
  file="$(_runstate_file "$run_id")"
  if [ ! -f "$file" ]; then
    echo "ERROR: runstate_record_resource: no run.json for run '${run_id}'" >&2
    return 1
  fi

  local now
  now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  content="$(jq \
    --arg type "$resource_type" --arg value "$value" --argjson id_known "$id_known" --arg now "$now" \
    '
    .last_updated = $now
    | .resources = (
        if ((.resources // []) | map(select(.type == $type and (.id_known // false) == false)) | length) > 0
          and $id_known == 1
        then
          # Resolve the matching pending (label-only) entry to the real id.
          [ .resources[] | if (.type == $type and (.id_known // false) == false)
                           then . + {value: $value, id_known: true}
                           else . end ]
        else
          (.resources // []) + [{type: $type, value: $value, id_known: ($id_known == 1)}]
        end
      )
    ' "$file")" || { echo "ERROR: runstate_record_resource: jq transform failed" >&2; return 1; }

  _runstate_write_atomic "$run_id" "$content"
}

# runstate_record_host_ip <run_id> <ip> -- sets the run record's host_ip field to <ip>. Called at
# every site HOST_IP first becomes known (the provision step's body, and the resume preamble's
# provider_wait_ready recovery branch, so a resumed run refreshes a stale address rather than
# leaving the first one standing). A second call OVERWRITES rather than appending -- there is one
# current address, not a history of them. Idempotent and non-fatal on a missing record, matching
# runstate_record_resource's own posture: a missing run.json is reported but never treated as
# fatal to the caller, since this is best-effort bookkeeping, not a step the run depends on to
# proceed.
runstate_record_host_ip() {
  local run_id="$1" ip="$2"
  local file content now
  file="$(_runstate_file "$run_id")"
  if [ ! -f "$file" ]; then
    echo "ERROR: runstate_record_host_ip: no run.json for run '${run_id}'" >&2
    return 1
  fi
  now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  content="$(jq --arg ip "$ip" --arg now "$now" \
    '.host_ip = $ip | .last_updated = $now' "$file")" \
    || { echo "ERROR: runstate_record_host_ip: jq transform failed" >&2; return 1; }
  _runstate_write_atomic "$run_id" "$content"
}

# runstate_mark_build_dispatched <run_id> -- stamps the run record's build_dispatched_at with the
# current instant, immediately before the real-mode `setsid nohup` remote-build dispatch (never
# called on the dry-run branch, which never dispatches a remote build at all). A timestamp
# written the instant the dispatch command is issued is the achievable version of "tell an idle
# machine from a working one": a null value means no build was ever dispatched (not worth
# checking); a non-null value with no closed_at means a build was dispatched and its outcome is
# not yet known (worth an SSH check). Idempotent and non-fatal on a missing record, matching
# runstate_record_host_ip's own posture above.
runstate_mark_build_dispatched() {
  local run_id="$1"
  local file content now
  file="$(_runstate_file "$run_id")"
  if [ ! -f "$file" ]; then
    echo "ERROR: runstate_mark_build_dispatched: no run.json for run '${run_id}'" >&2
    return 1
  fi
  now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  content="$(jq --arg now "$now" \
    '.build_dispatched_at = $now | .last_updated = $now' "$file")" \
    || { echo "ERROR: runstate_mark_build_dispatched: jq transform failed" >&2; return 1; }
  _runstate_write_atomic "$run_id" "$content"
}

# runstate_record_root_package <run_id> <pkg> -- sets the run record's root_package field to
# <pkg>. Exists because `reap --fetch` requires `--package <root_pkg>` and the run record
# otherwise persists no package name at all; an unattended sweep has no one to ask, so the
# value is stamped here, at preflight, while a human (or the driver's own `--package` argument)
# is still in the loop. A second call OVERWRITES rather than appending -- there is one current
# root package, not a history of them. Idempotent and non-fatal on a missing record, matching
# runstate_record_host_ip's own posture.
runstate_record_root_package() {
  local run_id="$1" pkg="$2"
  local file content now
  file="$(_runstate_file "$run_id")"
  if [ ! -f "$file" ]; then
    echo "ERROR: runstate_record_root_package: no run.json for run '${run_id}'" >&2
    return 1
  fi
  now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  content="$(jq --arg pkg "$pkg" --arg now "$now" \
    '.root_package = $pkg | .last_updated = $now' "$file")" \
    || { echo "ERROR: runstate_record_root_package: jq transform failed" >&2; return 1; }
  _runstate_write_atomic "$run_id" "$content"
}

# runstate_record_ceiling_in_force <run_id> <usd> -- sets the run record's ceiling_usd_in_force
# field to <usd>, the per-run ceiling that was actually resolved and acted on for this run (the
# `--offload-ceiling` override when given, otherwise the policy file's own ceiling_usd at the
# time preflight ran). A null value (never written by this setter, only by runstate_open's own
# initialization) means no ceiling was ever recorded, and a reader (the driver's in-run check,
# the sweep) must fall back to the policy file's current value and say so. A second call
# OVERWRITES rather than appending -- there is one current in-force ceiling, not a history of
# them. Idempotent and non-fatal on a missing record, matching runstate_record_host_ip's own
# posture.
runstate_record_ceiling_in_force() {
  local run_id="$1" usd="$2"
  local file content now
  file="$(_runstate_file "$run_id")"
  if [ ! -f "$file" ]; then
    echo "ERROR: runstate_record_ceiling_in_force: no run.json for run '${run_id}'" >&2
    return 1
  fi
  now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  content="$(jq --arg usd "$usd" --arg now "$now" \
    '.ceiling_usd_in_force = ($usd | tonumber) | .last_updated = $now' "$file")" \
    || { echo "ERROR: runstate_record_ceiling_in_force: jq transform failed" >&2; return 1; }
  _runstate_write_atomic "$run_id" "$content"
}

# runstate_mark <run_id> <phase> -- records the step reached (preflight, provision, sync, build,
# stage, return, unstage, destroy, ...). Updates last_updated.
#
# Keeps BOTH a last-write-wins `phase_reached` (what the reaper and every existing reader
# consume) and an APPEND-ONLY `steps[]` history of `{phase, at}` entries. The two are not
# redundant: `phase_reached` answers "where did this run get to", which is all disposal needs,
# while `steps[]` answers "how long did each step take", which `phase_reached` structurally
# cannot -- it is overwritten on every mark, so a finished run retains exactly one timestamp and
# every per-step duration is unrecoverable from the record. That gap is not hypothetical: a real
# run's remote build time once had to be BOUNDED by a live SSH process census rather than read
# off its own run.json, because the record kept only the last phase and its time. A repeated
# phase appends a further entry rather than replacing the earlier one, so a resumed or retried
# step is visible as the retry it was instead of silently overwriting its own first attempt.
runstate_mark() {
  local run_id="$1" phase="$2"
  local file content now
  file="$(_runstate_file "$run_id")"
  if [ ! -f "$file" ]; then
    echo "ERROR: runstate_mark: no run.json for run '${run_id}'" >&2
    return 1
  fi
  now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  content="$(jq --arg phase "$phase" --arg now "$now" \
    '.phase_reached = $phase
     | .last_updated = $now
     | .steps = ((.steps // []) + [{phase: $phase, at: $now}])' "$file")" \
    || { echo "ERROR: runstate_mark: jq transform failed" >&2; return 1; }
  _runstate_write_atomic "$run_id" "$content"
}

# runstate_classify_batch_result <declared_limit_in_force:0|1> <systemd_result_or_empty> --
# echoes exactly one of the four outcome values below. The distinction rests ONLY on whether a
# limit was declared IN FORCE on that batch and on the unit's own systemd Result, NEVER on
# timing -- all five kernel OOM kills in this task's own motivating evidence shared one
# session-scope task_memcg, which is exactly why timing-based attribution must not be used; the
# per-batch unit (Phase 2) is what makes this classification possible at all.
#   built            Result=success
#   failed           Result=exit-code, signal, core-dump, watchdog, start-limit-hit, resources,
#                     or anything else not named below (never crashes on an unrecognized value)
#   stopped_at_limit Result=timeout (RuntimeMaxSec fired), OR Result=oom-kill WITH a declared
#                     limit in force on that batch (MemoryMax fired)
#   killed_by_kernel Result=oom-kill with NO declared limit in force -- structurally unreachable
#                     through this extension's own driver today (a batch with no declared limit
#                     is never wrapped in a unit at all, per Phase 2's byte-identical-when-
#                     unlimited guarantee, so there is no unit whose Result could read oom-kill
#                     for it), kept as a distinct, directly testable branch for a caller that
#                     does have a result to classify this way (Phase 6's own DONE-WHEN
#                     criterion tests this branch directly, not through a live kernel OOM).
# Never exits; always echoes a value and returns 0.
runstate_classify_batch_result() {
  local declared_limit="$1" result="${2:-}"
  case "$result" in
    success) echo "built" ;;
    timeout) echo "stopped_at_limit" ;;
    oom-kill)
      if [ "$declared_limit" = "1" ]; then echo "stopped_at_limit"; else echo "killed_by_kernel"; fi
      ;;
    *) echo "failed" ;;
  esac
  return 0
}

# runstate_record_batch_outcome <run_id> <batch> <modules> <wall_s> <peak_mem_bytes>
# <peak_swap_bytes> <outcome> <measurement_source> -- appends one entry to the run record's
# `batches[]` array (never overwrites: a batch re-run on a resume appends a second entry,
# visible as the retry it was, matching runstate_mark's own steps[] reasoning). <modules> is a
# space-separated string (this extension's own module-list join convention elsewhere in the
# driver), split into a JSON array here. <outcome> MUST be one of the four values
# runstate_classify_batch_result produces (built|failed|stopped_at_limit|killed_by_kernel) --
# anything else is refused rather than silently recorded wrong. <measurement_source> is
# cgroup-peak or sampler-min (memwatch_measure_batch's own vocabulary), carried through
# verbatim so a reader can tell a kernel high-water mark from a sampled maximum without
# re-reading this task's own plan. Idempotent and non-fatal on a missing record, matching
# runstate_record_root_package's own posture.
runstate_record_batch_outcome() {
  local run_id="$1" batch="$2" modules="$3" wall_s="$4" peak_mem_bytes="$5" peak_swap_bytes="$6" outcome="$7" measurement_source="$8"
  local file content now
  file="$(_runstate_file "$run_id")"
  if [ ! -f "$file" ]; then
    echo "ERROR: runstate_record_batch_outcome: no run.json for run '${run_id}'" >&2
    return 1
  fi
  case "$outcome" in
    built|failed|stopped_at_limit|killed_by_kernel) ;;
    *)
      echo "ERROR: runstate_record_batch_outcome: outcome must be one of built|failed|stopped_at_limit|killed_by_kernel, got '${outcome}'" >&2
      return 1
      ;;
  esac
  now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  content="$(jq \
    --argjson batch "$batch" \
    --arg modules "$modules" \
    --argjson wall_s "$wall_s" \
    --argjson peak_mem_bytes "$peak_mem_bytes" \
    --argjson peak_swap_bytes "$peak_swap_bytes" \
    --arg outcome "$outcome" \
    --arg measurement_source "$measurement_source" \
    --arg now "$now" \
    '.batches = ((.batches // []) + [{
       batch: $batch,
       modules: ($modules | split(" ") | map(select(length > 0))),
       wall_s: $wall_s,
       peak_mem_bytes: $peak_mem_bytes,
       peak_swap_bytes: $peak_swap_bytes,
       outcome: $outcome,
       measurement_source: $measurement_source,
       recorded_at: $now
     }])
     | .last_updated = $now' "$file")" \
    || { echo "ERROR: runstate_record_batch_outcome: jq transform failed" >&2; return 1; }
  _runstate_write_atomic "$run_id" "$content"
}

# runstate_close <run_id> [<cost_unknown_reason>] -- marks a run closed (its resources are
# destroyed / never created). Idempotent: closing an already-closed run is a no-op success.
#
# COST STATE ON CLOSE. Every closer goes through this function, so this is where "a closed
# record always says what it cost, or says that it does not know" is guaranteed. In the SAME
# atomic write that sets closed_at, a record that is being closed by this call and carries
# neither a cost_basis nor a numeric cost_usd gets
#   cost_basis: "unknown", cost_usd: null, cost_unknown_reason: <reason>
# (reason defaults to "not-recorded-at-close"). A closer that can do better calls
# solver-offload-ledger.sh's record-cost afterwards, which replaces this default with
# "billed-hours" or "no-resource"; a closer whose cost call fails, or that has no ledger to
# call, leaves the explicit unknown standing instead of an absent field that reads as zero.
# NEVER overwrites: a record that already carries a cost_basis or a numeric cost_usd is left
# exactly as it is, and so is a record that was already closed before this call.
runstate_close() {
  local run_id="$1" reason="${2:-not-recorded-at-close}"
  local file content now
  file="$(_runstate_file "$run_id")"
  if [ ! -f "$file" ]; then
    echo "ERROR: runstate_close: no run.json for run '${run_id}'" >&2
    return 1
  fi
  now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  content="$(jq --arg now "$now" --arg reason "$reason" \
    '(.closed_at == null) as $closing_now
     | .closed_at = (.closed_at // $now)
     | .last_updated = $now
     | if $closing_now and (.cost_basis == null) and ((.cost_usd | type) != "number")
       then .cost_basis = "unknown" | .cost_usd = null | .cost_unknown_reason = $reason
       else . end' "$file")" \
    || { echo "ERROR: runstate_close: jq transform failed" >&2; return 1; }
  _runstate_write_atomic "$run_id" "$content"
}

# runstate_record_cost <run_id> <cost_usd> <price_read_at> [<stale:0|1>] [<basis>] [<reason>] --
# writes the run's cost state into its run.json: the cost itself (cost_usd, a number, or the
# literal `null` when the basis is "unknown"), the price-table entry's own read_at used to
# compute it (price_read_at; empty writes null), whether that entry was stale at computation
# time (price_stale, default 0), and what the figure IS (cost_basis, default "billed-hours"):
#   billed-hours  a machine existed; cost_usd is whole billed hours at the shape's hourly rate
#   no-resource   no machine ever existed for this run; cost_usd is an explicit 0
#   unknown       the cost could not be determined; cost_usd is null and cost_unknown_reason
#                 (<reason>) says why
# cost_unknown_reason is written only for "unknown" and removed for the other two, so a record
# never carries a stale reason beside a real figure. ADDITIVE ONLY: no existing field is
# renamed or removed, so every existing reader of run.json is unaffected. Called by
# solver-offload-ledger.sh's `record-cost` subcommand.
runstate_record_cost() {
  local run_id="$1" cost_usd="$2" price_read_at="$3" stale="${4:-0}"
  local basis="${5:-billed-hours}" reason="${6:-}"
  local file content now
  file="$(_runstate_file "$run_id")"
  if [ ! -f "$file" ]; then
    echo "ERROR: runstate_record_cost: no run.json for run '${run_id}'" >&2
    return 1
  fi
  now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  content="$(jq \
    --argjson cost "$cost_usd" --arg price_read_at "$price_read_at" --argjson stale "$([ "$stale" = "1" ] && echo true || echo false)" \
    --arg basis "$basis" --arg reason "$reason" --arg now "$now" \
    '.cost_usd = $cost
     | .cost_basis = $basis
     | .price_read_at = (if $price_read_at == "" then null else $price_read_at end)
     | .price_stale = $stale
     | (if $basis == "unknown" then .cost_unknown_reason = $reason else del(.cost_unknown_reason) end)
     | .last_updated = $now' \
    "$file")" || { echo "ERROR: runstate_record_cost: jq transform failed" >&2; return 1; }
  _runstate_write_atomic "$run_id" "$content"
}

# runstate_record_predicate_refusal <run_id> <predicate_cmd> <batch_n> -- writes a durable
# PREDICATE-REFUSAL outcome into the run's run.json: the declared predicate command, the batch
# it was evaluated after, and when (predicate_refused: true, predicate_refusal: {cmd, batch,
# at}). ADDITIVE ONLY, the same guarantee runstate_record_cost and runstate_record_load above
# carry: no existing field is renamed or removed.
#
# WHY THIS FIELD, DISTINCT FROM phase_reached: phase_reached answers "where did this run get
# to" -- a last-write-wins pointer, overwritten on every runstate_mark call. It cannot also
# answer "why did it stop": a run that reached "build" normally and a run that reached "build"
# only because its first-batch predicate refused look identical under phase_reached alone. This
# field is the outcome record a future reader (the ledger's view, or a human reading run.json
# directly) reaches for instead of trying to infer a refusal from the phase a run happened to
# stop at.
runstate_record_predicate_refusal() {
  local run_id="$1" predicate_cmd="$2" batch_n="$3"
  local file content now
  file="$(_runstate_file "$run_id")"
  if [ ! -f "$file" ]; then
    echo "ERROR: runstate_record_predicate_refusal: no run.json for run '${run_id}'" >&2
    return 1
  fi
  now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  content="$(jq \
    --arg cmd "$predicate_cmd" --argjson batch "$batch_n" --arg now "$now" \
    '.predicate_refused = true
     | .predicate_refusal = {cmd: $cmd, batch: $batch, at: $now}
     | .last_updated = $now' \
    "$file")" || { echo "ERROR: runstate_record_predicate_refusal: jq transform failed" >&2; return 1; }
  _runstate_write_atomic "$run_id" "$content"
}

# runstate_record_load <run_id> <bytes_available> [<source>] -- writes a ONE-SHOT machine-load
# signal (local_load_signal: {bytes_available, source, captured_at}) into the run's run.json.
# Deliberately a single snapshot at the moment of capture (normally provision time), NOT a
# continuous trace -- the fact it exists to explain is memory pressure at run start, not an
# ongoing monitor this extension does not otherwise build. ADDITIVE ONLY, same guarantee as
# runstate_record_cost above.
runstate_record_load() {
  local run_id="$1" bytes_available="$2" source="${3:-/proc/meminfo MemAvailable}"
  local file content now
  file="$(_runstate_file "$run_id")"
  if [ ! -f "$file" ]; then
    echo "ERROR: runstate_record_load: no run.json for run '${run_id}'" >&2
    return 1
  fi
  now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  content="$(jq \
    --argjson bytes "$bytes_available" --arg src "$source" --arg now "$now" \
    '.local_load_signal = {bytes_available: $bytes, source: $src, captured_at: $now} | .last_updated = $now' \
    "$file")" || { echo "ERROR: runstate_record_load: jq transform failed" >&2; return 1; }
  _runstate_write_atomic "$run_id" "$content"
}

# runstate_list_open -- prints one run_id per line for every run whose run.json has
# closed_at == null AND candidate != true. A run directory whose run.json is missing or
# unreadable is reported to stderr and skipped (fail-closed in the sense of never silently
# treating unreadable as closed, but non-fatal to the listing as a whole). The candidate
# exclusion matches cmd_check_campaign's own existing skip (solver-offload-ledger.sh) rather than
# inventing a second predicate: a record-candidate row (`candidate: true`) never opened a real
# run and is not an open run to reconcile, reap, or warn about.
# runstate_preserve_evidence <run_id> <label> <path>... -- copies each existing <path> into the
# run's own durable directory, under evidence/<label>/, and records the destination on run.json's
# append-only `evidence[]` array. Best effort by contract: a missing path is skipped, and NO
# failure here is ever fatal to the caller -- preserving evidence must never be able to fail a
# step that has already reached its verdict.
#
# WHY THIS EXISTS. A failing step's diagnostic payload (a staged artifact mapping, a gate's
# captured output) is written into the run's SCRATCH directory, which lives under `mktemp -d`.
# That directory is volatile: it survives the process but not a reboot or a /tmp sweep, and it is
# not where any reader looks. The run record, by contrast, is durable and is exactly what a later
# diagnosis opens. A real replay-gate failure was diagnosable only because its scratch payload
# happened to still be on disk and was copied out BY HAND before it was lost -- the evidence for
# the one question the run existed to answer came within a reboot of vanishing. A failure that
# destroys its own evidence is a failure that has to be paid for twice.
runstate_preserve_evidence() {
  local run_id="$1" label="$2"; shift 2
  local dir dest file content now rel copied=0
  dir="$(_runstate_dir "$run_id")"
  [ -d "$dir" ] || return 0
  dest="${dir}/evidence/${label}"
  mkdir -p "$dest" 2>/dev/null || return 0
  for file in "$@"; do
    [ -n "$file" ] || continue
    [ -e "$file" ] || continue
    cp -r "$file" "$dest/" 2>/dev/null && copied=$((copied + 1))
  done
  [ "$copied" -gt 0 ] || return 0
  now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  rel="evidence/${label}"
  content="$(jq --arg label "$label" --arg path "$rel" --arg now "$now" --argjson n "$copied" \
    '.last_updated = $now
     | .evidence = ((.evidence // []) + [{label: $label, path: $path, items: $n, at: $now}])' \
    "${dir}/run.json" 2>/dev/null)" || return 0
  _runstate_write_atomic "$run_id" "$content" || return 0
  echo "[INFO] runstate: preserved ${copied} evidence item(s) for '${label}' at ${dest}" >&2
  return 0
}

# runstate_evidence_path <run_id> <label> -- echoes the DURABLE directory a run's evidence for
# <label> was preserved under (`<run directory>/evidence/<label>`), or returns 1 when the run
# holds none. Read-only: it creates nothing and writes nothing.
#
# WHY A STEP READS EVIDENCE THROUGH THIS and not through its own scratch path: a step that
# consumes what an EARLIER step preserved (the verify step reading the build step's remote
# traces) may run in a RESUMED invocation, whose scratch directory is new and empty. The run
# record is the one location both invocations share, so reading from it makes a resumed run
# behave exactly as an uninterrupted one does.
runstate_evidence_path() {
  local run_id="$1" label="$2" dir
  [ -n "$run_id" ] && [ -n "$label" ] || return 1
  dir="$(_runstate_dir "$run_id")/evidence/${label}"
  [ -d "$dir" ] || return 1
  echo "$dir"
}

runstate_list_open() {
  local root dir run_id file closed candidate
  root="$(_runstate_root)"
  [ -d "$root" ] || return 0
  for dir in "$root"/*/; do
    [ -d "$dir" ] || continue
    run_id="$(basename "$dir")"
    file="${dir}run.json"
    if [ ! -f "$file" ]; then
      echo "WARNING: runstate_list_open: run directory '${run_id}' has no run.json -- skipping" >&2
      continue
    fi
    closed="$(jq -r '.closed_at // "null"' "$file" 2>/dev/null)"
    [ "$closed" = "null" ] || continue
    candidate="$(jq -r '.candidate // false' "$file" 2>/dev/null)"
    [ "$candidate" = "true" ] && continue
    echo "$run_id"
  done
}

# runstate_get_label <run_id> -- echoes the run's label (used by the reaper to query the
# provider), or nothing if unreadable.
runstate_get_label() {
  local file
  file="$(_runstate_file "$1")"
  [ -f "$file" ] || return 1
  jq -r '.label // empty' "$file" 2>/dev/null
}

# runstate_get_field <run_id> <field> -- generic single-field read helper (e.g. "phase_reached",
# "provider"), for callers (the run script's own resume logic) that need more than the label.
runstate_get_field() {
  local file
  file="$(_runstate_file "$1")"
  [ -f "$file" ] || return 1
  jq -r --arg f "$2" '.[$f] // empty' "$file" 2>/dev/null
}

# runstate_get_resources <run_id> -- echoes the run record's resources[] entries, one per line,
# as "<type> <value> <id_known:0|1>" triples -- so a caller (the disposal-authority library)
# never reaches into run.json's own layout itself. An entry's "value" is either a known
# provider-assigned id (id_known=1) or the pre-create intent label (id_known=0) -- see the
# WRITE-BEFORE-CREATE note at the top of this file. Prints nothing (not an error) for a record
# whose resources[] array is empty; returns 1 only if the record itself is unreadable.
runstate_get_resources() {
  local file
  file="$(_runstate_file "$1")"
  [ -f "$file" ] || return 1
  jq -r '.resources[]? | "\(.type) \(.value) \(if (.id_known // false) then 1 else 0 end)"' "$file" 2>/dev/null
}
