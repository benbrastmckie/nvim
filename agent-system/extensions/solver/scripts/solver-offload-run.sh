#!/usr/bin/env bash
# solver-offload-run.sh - The resumable, nine-step cloud offload transport: provision, sync,
# remote build, stage, return, unstage, verify, destroy -- guaranteed disposal on every exit
# path.
#
# Usage:
#   solver-offload-run.sh --repo DIR --package ROOTPKG --target TARGET [--target TARGET ...]
#                          [--server-type TYPE] [--location LOC] [--ssh-key NAME]
#                          [--run-id ID] [--dry-run]
#
# --target is repeatable: several targets build on ONE rented machine (one provision, one
# teardown, one hourly minimum for the whole list) via a single `lake build --package P A B ...`
# remote invocation, not one invocation per target.
#
# STEPS (each recorded via runstate_mark, each individually idempotent, re-invocation with the
# SAME --run-id resumes at the first incomplete step):
#   preflight -> provision -> sync -> build -> stage -> return -> unstage -> verify -> destroy
#
# The "verify" step is the REPLAY GATE: after unstage, `lake build --no-build` must report the
# offloaded target already up-to-date. Exit 0 there is the replay proof; a non-zero exit means the
# returned artifacts did NOT replay and the local side is about to solve again, which this
# transport reports as a run FAILURE rather than exiting 0 and paying for the same solve twice.
#
# DRY-RUN (--dry-run, or SOLVER_OFFLOAD_DRY_RUN=1): every remote operation (SSH exec, file
# transfer) is routed through _remote_exec/_remote_copy_to/_remote_copy_from, which under
# dry-run execute the SAME command locally (a local `bash -c` standing in for `ssh`, and `cp -a`
# standing in for `rsync`) rather than touching a network or creating a real server --
# the provider adapter itself is also swapped for a caller-supplied stub via
# SOLVER_OFFLOAD_PROVIDER, exactly as the test suite does. This is how
# tests/test-solver-offload-run-dryrun.sh exercises every step, the guard on both sides, the
# flock around unstage, and disposal-on-failure with NO live API call and NO real machine.
#
# DESTROY GUARANTEE: a `trap ... EXIT` handles the ordinary-completion and in-process-error
# cases; the Phase 3 durable run record (written BEFORE any create call) is what
# solver-offload-reap.sh uses to recover from an outright kill (SIGKILL), where no trap fires at
# all. On any failure, this script prints exactly what is still running and the exact reaper
# command needed to finish disposal.
#
# Exit codes: 0 success; 1 a step failed (destroy was still attempted); 2 usage/environment error.

set -uo pipefail

# IMMUTABLE-COPY RE-EXEC GUARD: bash reads this script incrementally, by byte offset, as it
# executes -- a concurrent deploy-headless.sh regenerating .claude/scripts/** over this very
# file while this process is still mid-script (a realistic window: this driver runs for the
# full lifetime of a rented, billing machine, commonly hours) byte-shifts everything the
# interpreter has not yet consumed, corrupting execution at an arbitrary later line with no
# relation to the edit itself (a confirmed live incident: the driver died at its destroy stage
# reading a byte-shifted fragment of the replacement file). A redeploy landing a few lines
# earlier in the read stream than the one that actually happened could abandon a billing machine
# with no destroy ever reached.
#
# Guard: on first invocation, copy the WHOLE directory this script lives in (itself, its lib/
# dependencies, and every sibling script reachable via ${SCRIPT_DIR} such as
# solver-offload-ledger.sh -- SCRIPT_DIR is computed fresh below from BASH_SOURCE[0], so it
# resolves inside whichever tree this process actually started in, deployed or a test's own
# stub tree alike) to a private, run-scoped, immutable temp directory exactly once, then
# re-exec this same script from that private copy. From that point on, every later `source`,
# every later `${SCRIPT_DIR}/*.sh` invocation, and the interpreter's own ongoing incremental
# read of this file all target an inode a concurrent deploy can never touch.
# SOLVER_OFFLOAD_IMMUTABLE_COPY=1 marks a process already running from its own private copy, so
# this fires exactly once per invocation, never recursively.
if [ -z "${SOLVER_OFFLOAD_IMMUTABLE_COPY:-}" ]; then
  _solver_offload_self_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  _solver_offload_immutable_root="$(mktemp -d "${TMPDIR:-/tmp}/solver-offload-run-immutable.XXXXXX" 2>/dev/null)"
  if [ -z "$_solver_offload_immutable_root" ] || ! cp -a "${_solver_offload_self_dir}/." "${_solver_offload_immutable_root}/" 2>/dev/null; then
    echo "ERROR: solver-offload-run.sh: could not create a private immutable copy of ${_solver_offload_self_dir} -- refusing to run exposed to a concurrent deploy replacing this script mid-execution" >&2
    [ -n "$_solver_offload_immutable_root" ] && rm -rf "$_solver_offload_immutable_root" 2>/dev/null
    exit 2
  fi
  export SOLVER_OFFLOAD_IMMUTABLE_COPY=1
  export SOLVER_OFFLOAD_IMMUTABLE_COPY_ROOT="$_solver_offload_immutable_root"
  exec bash "${_solver_offload_immutable_root}/$(basename "${BASH_SOURCE[0]}")" "$@"
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-provider.sh"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-runstate-lib.sh"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-dispose-lib.sh"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-guard-lib.sh"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-toolchain-lib.sh"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-fingerprint-lib.sh"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-policy-lib.sh"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-census-lib.sh"
# cost_billed_hours and cost_lookup_shape, for inrun_ceiling_exceeded()'s own arithmetic below --
# this script otherwise never needed the cost library itself (cost RECORDING at run-close runs
# through solver-offload-ledger.sh as a separate process, which sources its own copy).
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-cost-lib.sh"
# memwatch_sampler_snippet, called LOCALLY (this driver, not the remote) to GENERATE the
# per-batch sampler's shell text -- the snippet itself is self-contained and needs no library
# function to exist remotely. memwatch_measure_batch, by contrast, IS called on the remote (it
# needs systemctl and /proc/meminfo there), which is why REMOTE_MEMWATCH_LIB below copies this
# same file to the remote too, mirroring REMOTE_GUARD_LIB's own established pattern exactly.
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-memwatch-lib.sh"

usage() {
  cat <<'EOF'
Usage: solver-offload-run.sh --repo DIR --package ROOTPKG --target TARGET [--target TARGET ...]
                              [--server-type TYPE] [--location LOC] [--ssh-key NAME]
                              [--run-id ID] [--dry-run] [--force-cold]
                              [--build-deadline-seconds N] [--batch-list FILE]
                              [--lean-num-threads N]
                              [--first-batch-predicate CMD] [--predicate-after-batch N]
                              [--offload-ceiling N]
                              [--attach RUN_ID]

--target is repeatable: pass it once per target to build several Lake targets on one rented
machine (one provision, one teardown, one hourly minimum for the whole list).

--attach RUN_ID takes over an EXISTING run whose own driving process died before finishing it --
a second entrance into the same stage machine, never a fresh run. Resolves the run's reachable
host (its own recorded host_ip, else a known server id, else the label-scoped listing), waits
on whichever remote sentinel this run's own build will last produce, becomes the run's real
disposal owner, then falls into stage -> return -> unstage -> verify -> destroy unchanged.
Refuses loudly (exit 2) combined with --force-cold, --batch-list, --first-batch-predicate or
--predicate-after-batch -- an attach consumes the existing run's own shape, never a fresh one
from the CLI. --repo/--package/--target are still required: the attaching process still needs
them for the local-side steps it falls into. KNOWN LIMITATION: for a --first-batch-predicate
run, --attach assumes the dying driver already dispatched everything it will ever dispatch
(the realistic abandonment window, since each dispatch is a detached setsid nohup surviving
the driver's own death) and resolves the correct final sentinel from offload-predicate.log's
own presence on the remote. It does not re-drive a predicate evaluation or a second dispatch
that the driver died before ever issuing.

--force-cold skips the snapshot-preference check entirely and always boots a cold base image --
needed whenever <SERVER_TYPE>'s disk is smaller than the snapshot's origin server's disk
(confirmed live: the provider refuses "image disk is bigger than server type disk" outright, so a
small cheap type can never boot a snapshot taken from a larger type).

--lean-num-threads N (also SOLVER_OFFLOAD_LEAN_NUM_THREADS) sets LEAN_NUM_THREADS on the remote
build, an intra-process elaboration thread-pool-size lever on one `lean` process's peak memory.
Absent (the default) emits no export at all, so the assembled remote build command is identical
to today's. A non-digit or zero value is a hard refusal (exit 2) before any resource is created.

--build-deadline-seconds N bounds the "build" step's local poll for the remote sentinel (default
7200, overridable also via SOLVER_OFFLOAD_BUILD_DEADLINE_SECONDS). A build still running when the
deadline expires now FAILS the run rather than being recorded as passed.

--batch-list FILE bounds the remote build to a caller-supplied, memory-calibrated partition of
the given target(s)' modules instead of one whole-target `lake build` (absent means today's
single-invocation behavior, unchanged). FILE is JSON Lines, one object per batch, in build
order -- the exact shape `check-controls.sh --emit-batches FILE` writes in the consuming
repository (see that script's own header, and docs/offload.md's "A bounded module list"
section, in whichever repository is being built): `{"batch":1,"total_weight":4,"modules":
["Fully.Qualified.Name", ...]}`. This transport computes and stores none of the batching
itself -- no per-module weight, no capacity constant, no memory knowledge of any particular
consuming repository -- it only consumes an already-computed partition and refuses to use a
malformed one. A non-zero exit from the producer (`--emit-batches`) means the generated module
tree was stale when the file was written; that producer-side contract is the CALLER's
responsibility to honor before passing --batch-list here, since this transport is never told
the producer's own exit status, only given the file.

--first-batch-predicate CMD declares the confirm-before-paying gate: after the batch named by
--predicate-after-batch (default 1) has been built, CMD is evaluated on the remote host (via the
same _remote_exec seam every other remote check uses, under a bounded poll/deadline rather than
a bare synchronous call) and a non-zero exit or a deadline expiry refuses to dispatch the
remaining batches -- the machine is destroyed immediately through the existing EXIT-trap-routed
disposal and nothing is staged. CMD is declared by the CALLER and never inferred: this transport
structurally cannot know what a given target's success looks like, so absent (the default) is
today's unchanged single-dispatch behavior, with no new refusal and no silent new default.
Requires --batch-list -- a "first batch" has no meaning for the single-invocation whole-target
build -- and is a hard refusal (exit 2, before any resource is created) otherwise.

--predicate-after-batch N (default 1) names which batch --first-batch-predicate is evaluated
after. A non-positive-integer value, or a value given without --first-batch-predicate, is a hard
refusal (exit 2) before any resource is created.

--offload-ceiling N (USD) REPLACES the standing solver_offload_ceiling_usd() value for this run
only -- never merges with it, the posture solver-offload-policy-lib.sh's own header already
states. Spelled exactly as the --offload-ceiling flag /orchestrate itself accepts
(agent-system/extensions/core/commands/orchestrate.md), so one name means one thing. Resolved
once, at the preflight step, and stamped onto the run record (ceiling_usd_in_force) so a later
reader -- this run's own in-run check, and the standing sweep -- knows which value was actually
in force. The in-run check acts on it from inside every poll loop that waits on a remote
sentinel, aborting the build before the NEXT billed hour would cross it.
EOF
}

REPO=""
ROOT_PKG=""
declare -a TARGETS=()
SERVER_TYPE="ccx43"
LOCATION="hel1"
SSH_KEY_NAME="hamsa"
RUN_ID=""
DRY_RUN="${SOLVER_OFFLOAD_DRY_RUN:-0}"
FORCE_COLD=0
BUILD_DEADLINE_SECONDS="${SOLVER_OFFLOAD_BUILD_DEADLINE_SECONDS:-7200}"
BATCH_LIST_FILE=""
LEAN_NUM_THREADS_ARG="${SOLVER_OFFLOAD_LEAN_NUM_THREADS:-}"
FIRST_BATCH_PREDICATE=""
PREDICATE_AFTER_BATCH=""
OFFLOAD_CEILING_ARG=""
ATTACH_MODE=0

while [ $# -gt 0 ]; do
  case "$1" in
    --repo) REPO="$2"; shift 2 ;;
    --package) ROOT_PKG="$2"; shift 2 ;;
    --target) TARGETS+=("$2"); shift 2 ;;
    --server-type) SERVER_TYPE="$2"; shift 2 ;;
    --location) LOCATION="$2"; shift 2 ;;
    --ssh-key) SSH_KEY_NAME="$2"; shift 2 ;;
    --run-id) RUN_ID="$2"; shift 2 ;;
    --dry-run) DRY_RUN=1; shift ;;
    --force-cold) FORCE_COLD=1; shift ;;
    --build-deadline-seconds) BUILD_DEADLINE_SECONDS="$2"; shift 2 ;;
    --batch-list) BATCH_LIST_FILE="$2"; shift 2 ;;
    --lean-num-threads) LEAN_NUM_THREADS_ARG="$2"; shift 2 ;;
    --first-batch-predicate) FIRST_BATCH_PREDICATE="$2"; shift 2 ;;
    --predicate-after-batch) PREDICATE_AFTER_BATCH="$2"; shift 2 ;;
    --offload-ceiling) OFFLOAD_CEILING_ARG="$2"; shift 2 ;;
    --attach) ATTACH_MODE=1; RUN_ID="$2"; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *) echo "Error: unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

# --attach REFUSAL CONTRACT: an attach consumes an existing run's shape from its own record,
# never a new one from the CLI -- so any flag that only a FRESH run can honour is a hard
# refusal (exit 2, before any resource is touched), never a silently ignored argument.
# --repo/--package/--target are NOT in this list: the attaching process still needs them for
# the local-side steps (unstage/verify) it falls into, exactly as a fresh run does.
if [ "$ATTACH_MODE" -eq 1 ]; then
  if [ "$FORCE_COLD" -eq 1 ]; then
    echo "Error: --attach cannot combine with --force-cold -- an attach never provisions a fresh machine" >&2
    usage >&2
    exit 2
  fi
  if [ -n "$BATCH_LIST_FILE" ]; then
    echo "Error: --attach cannot combine with --batch-list -- the batch shape is the existing run's own, never re-declared on attach" >&2
    usage >&2
    exit 2
  fi
  if [ -n "$FIRST_BATCH_PREDICATE" ]; then
    echo "Error: --attach cannot combine with --first-batch-predicate -- the predicate gate only applies to batches this process is not the one dispatching" >&2
    usage >&2
    exit 2
  fi
  if [ -n "$PREDICATE_AFTER_BATCH" ]; then
    echo "Error: --attach cannot combine with --predicate-after-batch" >&2
    usage >&2
    exit 2
  fi
fi

if [ -z "$REPO" ] || [ -z "$ROOT_PKG" ] || [ "${#TARGETS[@]}" -eq 0 ]; then
  echo "Error: --repo, --package, and at least one --target are all required" >&2
  usage >&2
  exit 2
fi
# TARGET_ARGS -- the space-joined display form of TARGETS, used everywhere a single string
# (usage/diagnostic text, the runstate-record's joined `.target` field via runstate_open) is
# wanted instead of the array itself. Built once, here, right after TARGETS is known complete.
TARGET_ARGS="$(printf '%s ' "${TARGETS[@]}")"
TARGET_ARGS="${TARGET_ARGS% }"
case "$BUILD_DEADLINE_SECONDS" in
  ''|*[!0-9]*|0)
    echo "Error: --build-deadline-seconds (or SOLVER_OFFLOAD_BUILD_DEADLINE_SECONDS) must be a positive integer, not '${BUILD_DEADLINE_SECONDS}'" >&2
    usage >&2
    exit 2
    ;;
esac
# --offload-ceiling REFUSAL CONTRACT: absent (the default, empty string) is today's unchanged
# behavior -- no override, the standing policy ceiling governs unchanged. Present means a
# positive number (integer or decimal) or a hard refusal (exit 2) before any resource is
# created, mirroring --build-deadline-seconds's own case idiom above.
if [ -n "$OFFLOAD_CEILING_ARG" ]; then
  case "$OFFLOAD_CEILING_ARG" in
    ''|*[!0-9.]*|.*|*.|*.*.*)
      echo "Error: --offload-ceiling must be a positive number, not '${OFFLOAD_CEILING_ARG}'" >&2
      usage >&2
      exit 2
      ;;
  esac
  if ! awk -v v="$OFFLOAD_CEILING_ARG" 'BEGIN { exit !(v > 0) }'; then
    echo "Error: --offload-ceiling must be a positive number, not '${OFFLOAD_CEILING_ARG}'" >&2
    usage >&2
    exit 2
  fi
fi
# --lean-num-threads REFUSAL CONTRACT: absent (the default, empty string) is today's unchanged
# behavior -- no export, validated nowhere. Present means a positive integer or a hard refusal
# (exit 2) before any resource is created, mirroring --build-deadline-seconds's own case idiom
# immediately above -- never a warning, never a silent fallback.
case "$LEAN_NUM_THREADS_ARG" in
  '') ;;
  *[!0-9]*|0)
    echo "Error: --lean-num-threads (or SOLVER_OFFLOAD_LEAN_NUM_THREADS) must be a positive integer, not '${LEAN_NUM_THREADS_ARG}'" >&2
    usage >&2
    exit 2
    ;;
esac
# --batch-list REFUSAL CONTRACT: absent is today's unchanged single-invocation behavior. Present
# means every line must be a well-formed batch object; ANY failure here is a hard refusal
# (exit 2, before any resource is ever created) -- never a warning, and never a silent fallback
# to building the whole target in one unbounded `lake build`, which is exactly the failure mode
# this task exists to close.
if [ -n "$BATCH_LIST_FILE" ]; then
  if [ ! -f "$BATCH_LIST_FILE" ]; then
    echo "Error: --batch-list file does not exist: ${BATCH_LIST_FILE}" >&2
    exit 2
  fi
  if [ ! -s "$BATCH_LIST_FILE" ]; then
    echo "Error: --batch-list file is empty: ${BATCH_LIST_FILE}" >&2
    exit 2
  fi
  _batch_list_line_num=0
  _batch_list_error=""
  while IFS= read -r _batch_list_line || [ -n "$_batch_list_line" ]; do
    _batch_list_line_num=$((_batch_list_line_num + 1))
    [ -n "$_batch_list_line" ] || continue
    # The module-name shape check (alphanumeric-and-dot only) is enforced HERE, not only as a
    # defense-in-depth re-check at the point modules are later embedded into a remote command
    # line (the "build" step) -- catching it here refuses before any resource is ever created,
    # mirroring the exact shape `scripts/check-controls.sh --emit-batches` itself enforces on
    # write.
    #
    # wall_limit_s / memory_limit_bytes (Phase 2): both OPTIONAL per-batch keys. Absent (null)
    # is valid and changes nothing -- today's unchanged behavior. When present, each must be a
    # positive integer; memory_limit_bytes additionally must be at least 1 GiB
    # (1073741824 bytes), matching the capability-probe-gated containment this limit actually
    # drives (a sub-1GiB cgroup memory cap is not a meaningful containment boundary for a Lean
    # build). Anything else -- a string, a float, zero, negative, or a too-small memory figure
    # -- is the same hard refusal (exit 2) as a malformed 'batch'/'modules' field, before any
    # resource is ever created.
    if ! jq -e '
          type == "object"
          and (.batch | type == "number")
          and (.modules | type == "array")
          and (.modules | length > 0)
          and (.modules | all(type == "string" and length > 0 and test("^[A-Za-z0-9.]+$")))
          and ((.wall_limit_s == null) or ((.wall_limit_s | type) == "number" and (.wall_limit_s == (.wall_limit_s | floor)) and .wall_limit_s > 0))
          and ((.memory_limit_bytes == null) or ((.memory_limit_bytes | type) == "number" and (.memory_limit_bytes == (.memory_limit_bytes | floor)) and .memory_limit_bytes >= 1073741824))
        ' >/dev/null 2>&1 <<<"$_batch_list_line"; then
      _batch_list_error="line ${_batch_list_line_num} is not a valid batch object (needs an integer 'batch' field, a non-empty string array 'modules' each an alphanumeric-and-dot module name, an optional positive-integer 'wall_limit_s', and an optional 'memory_limit_bytes' that is a positive integer of at least 1073741824 (1 GiB)): ${_batch_list_line}"
      break
    fi
  done < "$BATCH_LIST_FILE"
  if [ -n "$_batch_list_error" ]; then
    echo "Error: --batch-list ${BATCH_LIST_FILE}: ${_batch_list_error}" >&2
    exit 2
  fi
fi
# --first-batch-predicate / --predicate-after-batch REFUSAL CONTRACT: the predicate is declared
# by the CALLER, never inferred -- this transport structurally cannot know what a given target's
# success looks like. --first-batch-predicate without --batch-list is a hard refusal (exit 2,
# before any resource is created): a "first batch" has no meaning for the single-invocation
# whole-target path. --predicate-after-batch given without --first-batch-predicate is a hard
# refusal too, rather than a silently ignored argument -- mirroring --lean-num-threads's own
# "present means validated, absent means untouched" idiom. With --first-batch-predicate absent,
# PREDICATE_AFTER_BATCH stays empty and every downstream check of it (build step included) is
# unreachable, so this block alone decides whether the gate exists for this invocation at all.
if [ -n "$FIRST_BATCH_PREDICATE" ] && [ -z "$BATCH_LIST_FILE" ]; then
  echo "Error: --first-batch-predicate requires --batch-list -- a \"first batch\" has no meaning for the single-invocation whole-target build" >&2
  usage >&2
  exit 2
fi
if [ -n "$PREDICATE_AFTER_BATCH" ] && [ -z "$FIRST_BATCH_PREDICATE" ]; then
  echo "Error: --predicate-after-batch requires --first-batch-predicate" >&2
  usage >&2
  exit 2
fi
if [ -n "$FIRST_BATCH_PREDICATE" ]; then
  PREDICATE_AFTER_BATCH="${PREDICATE_AFTER_BATCH:-1}"
  case "$PREDICATE_AFTER_BATCH" in
    ''|*[!0-9]*|0)
      echo "Error: --predicate-after-batch must be a positive integer, not '${PREDICATE_AFTER_BATCH}'" >&2
      usage >&2
      exit 2
      ;;
  esac
fi
REPO="$(cd "$REPO" 2>/dev/null && pwd)" || { echo "Error: --repo does not exist: ${REPO}" >&2; exit 2; }

if [ -z "$RUN_ID" ]; then
  RUN_ID="run-$(date -u +%Y%m%dT%H%M%SZ)-$$"
fi
RUN_LABEL="$RUN_ID"

solver_offload_provider_load "${SCRIPT_DIR}/lib" || exit 2

# =====================================================================
# Remote-operation seam: the ONLY three functions that touch SSH/network/transfer. Dry-run
# redirects all three to local stand-ins; real mode uses ssh/rsync against the real server IP.
# Sourced from the shared library rather than defined here, so `solver-offload-reap.sh`'s
# `--fetch` mode uses the IDENTICAL seam -- exactly one definition exists, never a drifting
# second copy.
# =====================================================================
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-remote-lib.sh"

# =====================================================================
# Disposal: the one step that MUST run on every exit path.
# =====================================================================
SERVER_ID=""
STILL_RUNNING_MSG=""
DESTROY_ALREADY_RAN=0

do_destroy() {
  if [ "$DESTROY_ALREADY_RAN" -eq 1 ]; then
    return 0
  fi
  DESTROY_ALREADY_RAN=1
  # A resumed invocation of an already-closed run must not re-attempt a destroy against a
  # resource the provider may no longer recognize -- check the durable record first.
  local already_closed
  already_closed="$(runstate_get_field "$RUN_ID" "closed_at" 2>/dev/null || true)"
  if [ -n "$already_closed" ] && [ "$already_closed" != "null" ]; then
    return 0
  fi
  # The label-scoped query is the teardown AUTHORITY on every exit path, unconditionally --
  # never a fallback reached only when SERVER_ID is empty. SERVER_ID being empty does NOT mean
  # nothing was created: a provider_create call can exit 0 (the resource genuinely created)
  # while still failing to return a parseable id (a real incident during this transport's own
  # development: a provider CLI advisory line ahead of its JSON output broke the id parse while
  # the server was created anyway). See lib/solver-offload-dispose-lib.sh's header for the full
  # guard and classification contract.
  # stdout is captured (and re-printed unchanged) only so this site can tell whether disposal
  # actually destroyed something -- the evidence the cost record needs, since a run whose create
  # call returned no id is destroyed through the label query while its record stays intent-only.
  # stderr ([ERROR]/[LEAK DETECTED]) still passes straight through.
  local dispose_out dispose_rc
  dispose_out="$(dispose_owned_by_label "$RUN_ID" "$RUN_LABEL" "$SERVER_ID" "server" "${SCRIPT_DIR}/solver-offload-reap.sh ${RUN_ID}")"
  dispose_rc=$?
  [ -n "$dispose_out" ] && echo "$dispose_out"
  if [ "$dispose_rc" -eq 0 ]; then
    runstate_mark "$RUN_ID" "destroy" 2>/dev/null || true
    runstate_close "$RUN_ID" 2>/dev/null || true
    # Best effort, never fatal: runstate_close has already left an explicit
    # cost_basis "unknown" on the record, so a missing or failing ledger call costs the figure
    # and nothing else -- it never changes this function's status.
    if [ -f "${SCRIPT_DIR}/solver-offload-ledger.sh" ]; then
      if grep -q '^\[DESTROYED\]' <<<"$dispose_out"; then
        bash "${SCRIPT_DIR}/solver-offload-ledger.sh" record-cost "$RUN_ID" --resource-destroyed || true
      else
        bash "${SCRIPT_DIR}/solver-offload-ledger.sh" record-cost "$RUN_ID" || true
      fi
    fi
    return 0
  fi
  STILL_RUNNING_MSG="one or more resources under run label ${RUN_LABEL} (run ${RUN_ID}) may still be running -- finish disposal with: bash ${SCRIPT_DIR}/solver-offload-reap.sh ${RUN_ID}"
  echo "${STILL_RUNNING_MSG}" >&2
  return 1
}

# cleanup_immutable_copy -- removes this process's own private immutable-copy directory (see
# the IMMUTABLE-COPY RE-EXEC GUARD at the top of this file), if one was made. Safe to run while
# this very process is still executing out of that directory: the already-open file descriptor
# for this script stays valid on a POSIX filesystem after its directory entry is removed, so
# `rm -rf` here does not disturb the interpreter's own ongoing read of it. Best effort, never
# fatal, and a no-op for a process that never made a copy (e.g. a test that pre-sets
# SOLVER_OFFLOAD_IMMUTABLE_COPY=1 to skip the copy/re-exec for speed).
cleanup_immutable_copy() {
  [ -n "${SOLVER_OFFLOAD_IMMUTABLE_COPY_ROOT:-}" ] && rm -rf "${SOLVER_OFFLOAD_IMMUTABLE_COPY_ROOT}" 2>/dev/null
  return 0
}

trap 'do_destroy; cleanup_immutable_copy' EXIT

# campaign_ceiling_check <context> -- the cumulative ceiling, checked before this script rents
# anything. With no readable campaign_ceiling_usd in the offload policy there is nothing to
# check against, and that is said in one line. With one readable, the ledger's check-campaign
# decides, and ANY failure to evaluate -- a refusal, a hole in the sum, a missing ledger -- is a
# refusal here: a ceiling that cannot be checked has not been met.
campaign_ceiling_check() {
  local context="$1" campaign_ceiling
  if ! campaign_ceiling="$(solver_offload_campaign_ceiling_usd)"; then
    echo "[INFO] ${context}: no readable campaign_ceiling_usd in the offload policy -- cumulative ceiling check skipped"
    return 0
  fi
  if bash "${SCRIPT_DIR}/solver-offload-ledger.sh" check-campaign "$RUN_ID" "$campaign_ceiling"; then
    return 0
  fi
  echo "[FAIL] ${context}: the cumulative ceiling check (campaign_ceiling_usd ${campaign_ceiling}) did not admit this rental -- nothing was created" >&2
  return 1
}

# inrun_ceiling_exceeded -- answers "would the NEXT whole billed hour put this run over its
# in-force ceiling" (CEILING_IN_FORCE/CEILING_SOURCE, resolved once at preflight below). Elapsed
# wall time is measured from build_dispatched_at (falling back to opened_at when null, matching
# runstate_mark_build_dispatched's own documented fallback), converted to billed hours via
# cost_billed_hours, plus one more whole hour (the projection), times the shape's hourly_usd
# from cost_lookup_shape. Called from the body of every poll loop that waits on a remote
# sentinel -- never three copies of this arithmetic. On a price-table miss, reports loudly on
# stderr and returns 1 (not exceeded), matching campaign_ceiling_check's own documented stance
# that a ceiling which cannot be checked has not been met -- never abort a build on a missing
# price row, and never pass silently. Returns 0 (exceeded, printing the [FAIL] line itself) or 1
# (not exceeded, silent).
inrun_ceiling_exceeded() {
  local reference elapsed_epoch now_epoch elapsed_s billed_hours next_hours shape hourly_usd projected
  if [ -z "${CEILING_IN_FORCE:-}" ]; then
    return 1
  fi
  reference="$(runstate_get_field "$RUN_ID" "build_dispatched_at" 2>/dev/null || true)"
  [ -n "$reference" ] || reference="$(runstate_get_field "$RUN_ID" "opened_at" 2>/dev/null || true)"
  [ -n "$reference" ] || return 1
  elapsed_epoch="$(date -u -d "$reference" +%s 2>/dev/null)" || return 1
  now_epoch="$(date -u +%s)"
  elapsed_s=$(( now_epoch - elapsed_epoch ))
  [ "$elapsed_s" -lt 0 ] && elapsed_s=0
  billed_hours="$(cost_billed_hours "$elapsed_s")"
  next_hours=$(( billed_hours + 1 ))
  if ! shape="$(cost_lookup_shape "${SOLVER_OFFLOAD_RESOLVED_PROVIDER}" "$SERVER_TYPE" "$LOCATION")"; then
    echo "[WARN] inrun_ceiling_exceeded: no price-table entry for ${SOLVER_OFFLOAD_RESOLVED_PROVIDER}/${SERVER_TYPE}/${LOCATION} -- the in-run ceiling cannot be checked; treating as not exceeded (never abort on a missing price row)" >&2
    return 1
  fi
  hourly_usd="$(echo "$shape" | jq -r '.hourly_usd')"
  projected="$(awk -v h="$next_hours" -v r="$hourly_usd" 'BEGIN { printf "%.6f", h * r }')"
  if awk -v p="$projected" -v c="$CEILING_IN_FORCE" 'BEGIN { exit !(p > c) }'; then
    echo "[FAIL] build: the in-run ceiling of \$${CEILING_IN_FORCE} (from the ${CEILING_SOURCE}) would be exceeded by the next billed hour -- ${billed_hours} billed hour(s) elapsed, projected next-hour total \$${projected}" >&2
    return 0
  fi
  return 1
}

# inrun_batch_limit_exceeded -- answers "is the CURRENTLY ACTIVE limited batch over its own
# declared wall_limit_s, or thrashing" -- called from the body of every poll loop that waits on
# a remote sentinel (the same five sites inrun_ceiling_exceeded already is, this task's own
# Phase 5), and from the --attach resume loop, which has none of inrun_ceiling_exceeded's own
# local run-record recovery available to it either, since it never re-runs the batch-assembly
# loop a dead process already ran.
#
# SELF-SUFFICIENT BY DESIGN: this function reads NOTHING from this process's own local
# variables (e.g. LIMITED_BATCH_NUMS) -- it discovers the currently active batch(es) and their
# own declared wall_limit_s PURELY from the remote's own measurement files
# (a batch is "active" when its own measure file carries `start_epoch=` but not yet
# `end_epoch=`; `wall_limit_s=` is written there too, at batch start, for exactly this reason --
# see Phase 3/Phase 5's own code comments at that write site). This is what makes the SAME
# function correct whether called from a fresh dispatch's own poll loop or from a LATER,
# --attach'd process that has no local memory of what Phase 2's assembly loop ever decided.
#
# On a fire, prints its own [FAIL] line (mirroring inrun_ceiling_exceeded's own posture) and
# sets BATCH_LIMIT_FIRED_NUM/BATCH_LIMIT_FIRED_REASON for the caller to act on (stop that one
# batch via batch_stop, then record its outcome) -- returns 0. Returns 1 (not exceeded, no
# active batch, or the active batch has neither a readable wall_limit_s nor a thrashing sample
# log) silently, matching inrun_ceiling_exceeded's own quiet-on-not-exceeded contract.
BATCH_LIMIT_FIRED_NUM=""
BATCH_LIMIT_FIRED_REASON=""
inrun_batch_limit_exceeded() {
  BATCH_LIMIT_FIRED_NUM=""
  BATCH_LIMIT_FIRED_REASON=""
  local active_nums n
  active_nums="$(offload_active_batch_nums "$HOST_IP")"
  [ -n "$active_nums" ] || return 1
  for n in $active_nums; do
    local measure start wall_limit
    measure="$(_remote_exec "$HOST_IP" "cat /root/offload-batch-${n}-measure.txt 2>/dev/null" 2>/dev/null)"
    [ -n "$measure" ] || continue
    start="$(awk -F= '/^start_epoch=/{print $2}' <<<"$measure" | tail -1)"
    wall_limit="$(awk -F= '/^wall_limit_s=/{print $2}' <<<"$measure" | tail -1)"
    if [ -n "$start" ] && [ -n "$wall_limit" ] && [ "$start" -eq "$start" ] 2>/dev/null && [ "$wall_limit" -eq "$wall_limit" ] 2>/dev/null; then
      local now elapsed
      now="$(date -u +%s)"
      elapsed=$(( now - start ))
      if [ "$elapsed" -gt "$wall_limit" ]; then
        echo "[FAIL] build: batch ${n} exceeded its declared wall_limit_s of ${wall_limit}s (elapsed ${elapsed}s) -- stopping only this batch, the chain continues" >&2
        BATCH_LIMIT_FIRED_NUM="$n"
        BATCH_LIMIT_FIRED_REASON="wall_limit_s"
        return 0
      fi
    fi
    local memlog tmp_memlog
    memlog="$(_remote_exec "$HOST_IP" "cat /root/offload-batch-${n}-mem.log 2>/dev/null" 2>/dev/null)"
    [ -n "$memlog" ] || continue
    tmp_memlog="$(mktemp)"
    printf '%s\n' "$memlog" > "$tmp_memlog"
    if memwatch_thrash_verdict "$tmp_memlog" >/dev/null 2>&1; then
      echo "[FAIL] build: batch ${n} is thrashing (sustained memory and swap exhaustion past the default threshold) -- stopping only this batch, the chain continues" >&2
      BATCH_LIMIT_FIRED_NUM="$n"
      BATCH_LIMIT_FIRED_REASON="thrashing"
      rm -f "$tmp_memlog"
      return 0
    fi
    rm -f "$tmp_memlog"
  done
  return 1
}

# batch_stop <batch_num> -- thin forwarding wrapper around lib/solver-offload-remote-lib.sh's
# offload_batch_stop, which now owns the real logic (stops ONLY this one batch's own remote
# processes, through its own containment boundary -- systemctl unit, else captured process-group
# id -- NEVER by command line). Kept here, with this exact name and signature, so all five
# existing call sites in this file stay unchanged; it forwards this file's own $HOST_IP/$RUN_ID
# globals to the library function's explicit arguments.
batch_stop() {
  offload_batch_stop "$HOST_IP" "$RUN_ID" "$1"
}

# =====================================================================
# Step dispatch: resume at the first incomplete step.
# =====================================================================
RESUME_FROM="opened"
EXISTING_RUN_FILE="$(_runstate_file "$RUN_ID")"
if [ "$ATTACH_MODE" -eq 1 ]; then
  # --attach consumes an EXISTING run's shape from its own record -- never opens a new one, and
  # never falls into the ordinary phase_reached-driven resume logic below (Decisions: a driver
  # killed mid-build leaves phase_reached at "provision", and an ordinary resume would unsafely
  # re-run "sync", which rm -rf's the remote clone, over a possibly still-running build).
  if [ ! -f "$EXISTING_RUN_FILE" ]; then
    echo "Error: --attach ${RUN_ID}: no run record found for this run id" >&2
    exit 2
  fi
elif [ -f "$EXISTING_RUN_FILE" ]; then
  existing_phase="$(runstate_get_field "$RUN_ID" "phase_reached" 2>/dev/null || true)"
  [ -n "$existing_phase" ] && RESUME_FROM="$existing_phase"
else
  runstate_open "$RUN_ID" "$RUN_LABEL" "${SOLVER_OFFLOAD_RESOLVED_PROVIDER}" "$SERVER_TYPE" "$LOCATION" "$REPO" "${TARGETS[@]}" || exit 2
fi
# DRIVER PID RECORD (cites t28/iss_1797479541374_zeBqMp): write THIS process's own real PID
# (never a backgrounded launcher's $!, which can be setsid's own transient parent -- see
# runstate_driver_pid_path's own header for the full failure mode) to the run's durable
# driver.pid file, now that the run directory is guaranteed to exist on every one of the three
# branches above (attach, resume, or fresh open). Best effort, non-fatal: a write failure here
# must never abort a run that is otherwise fine.
runstate_record_driver_pid "$RUN_ID" "$$" || true
HOST_IP=""
# Recover the in-force ceiling from the run record for a resumed (non-fresh) invocation whose
# own preflight step already ran in an EARLIER process and therefore will not run again in THIS
# one -- CEILING_IN_FORCE/CEILING_SOURCE are otherwise only ever set inside the preflight case
# body below, so a resumed process that skips straight past preflight into provision/sync/build
# would reach inrun_ceiling_exceeded() with both unset without this. Mirrors the HOST_IP
# recovery immediately below: read-only, non-fatal, and overwritten by the ordinary resolution
# path whenever preflight DOES run in this process (a fresh run, or a resume that starts at or
# before preflight).
#
# ATTACH_MODE=1 is UNCONDITIONALLY included here (this task's own Phase 5) -- an attaching
# process ALWAYS skips preflight entirely (Decisions, above), so without this recovery
# inrun_ceiling_exceeded() would silently never fire on an attached run at all (its own
# `[ -z "${CEILING_IN_FORCE:-}" ] && return 1` guard would be permanently true), the exact gap
# the plan's own "so an attached run is bounded the same way a fresh one has been since 871"
# goal names. --attach still resolves HOST_IP through its own separate three-rung sequence
# below, unaffected by this change.
CEILING_IN_FORCE=""
CEILING_SOURCE=""
if [ "$ATTACH_MODE" -eq 1 ] || { [ "$RESUME_FROM" != "opened" ] && [ "$RESUME_FROM" != "preflight" ]; }; then
  _recovered_ceiling="$(runstate_get_field "$RUN_ID" "ceiling_usd_in_force" 2>/dev/null || true)"
  if [ -n "$_recovered_ceiling" ] && [ "$_recovered_ceiling" != "null" ]; then
    CEILING_IN_FORCE="$_recovered_ceiling"
    CEILING_SOURCE="run record (stamped at this run's own earlier preflight)"
  fi
  unset _recovered_ceiling
fi
# If resuming past "provision", recover both the already-known server id AND its current IP --
# HOST_IP is normally set only inside the "provision" step's own body, which a resumed
# invocation SKIPS entirely (confirmed live: an earlier version of this script resumed straight
# into "build" with HOST_IP still empty, producing "ssh: Could not resolve hostname : Name or
# service not known" on the very first remote call). provider_wait_ready is reused here rather
# than adding a new contract function -- it both re-confirms the server is still reachable AND
# returns its IP, which is exactly what a resumed run needs. --attach resolves HOST_IP itself,
# through its own three-rung sequence below, and skips this ordinary-resume recovery entirely.
if [ "$ATTACH_MODE" -eq 0 ] && [ "$RESUME_FROM" != "opened" ] && [ "$RESUME_FROM" != "preflight" ] && [ "$RESUME_FROM" != "provision" ]; then
  _rf="$(_runstate_file "$RUN_ID")"
  SERVER_ID="$(jq -r '.resources[] | select(.type=="server" and (.id_known // false)==true) | .value' "$_rf" 2>/dev/null | head -1)"
  if [ -n "$SERVER_ID" ]; then
    if [ "$DRY_RUN" -eq 1 ]; then
      HOST_IP="127.0.0.1"
    else
      HOST_IP="$(provider_wait_ready "$SERVER_ID" 60)"
      if [ -z "$HOST_IP" ]; then
        echo "ERROR: resume: could not re-resolve a reachable IP for recovered server id ${SERVER_ID} -- it may no longer exist. Run 'bash ${SCRIPT_DIR}/solver-offload-reap.sh ${RUN_ID}' to clear the stale record, then start a fresh run." >&2
        exit 1
      fi
      # Refresh the record's host_ip: a resumed run may have been provisioned by an earlier,
      # now-dead process whose own address recovery never ran, or the address may simply have
      # changed -- this recovery branch's own re-resolution above is the source of truth here,
      # never the first one the record happened to carry.
      runstate_record_host_ip "$RUN_ID" "$HOST_IP"
    fi
  fi
fi

SCRATCH_ROOT="${WORKDIR:-$(mktemp -d)}/solver-offload-${RUN_ID}"
STAGING_LOCAL="${SCRATCH_ROOT}/staging"
REMOTE_CACHE_DIR=""
if [ "$DRY_RUN" -eq 1 ]; then
  # Dry-run has no real remote root login -- its "remote" IS this machine, so remote paths must
  # be an ordinary writable scratch directory, never /root.
  REMOTE_REPO_DIR="${SCRATCH_ROOT}/remote-repo"
  REMOTE_STAGING_DIR="${SCRATCH_ROOT}/remote-staging"
  REMOTE_CACHE_DIR="${SCRATCH_ROOT}/remote-lake-cache"
  REMOTE_EVIDENCE_DIR="${SCRATCH_ROOT}/remote-evidence-src"
  REMOTE_BATCH_LIST_FILE="${SCRATCH_ROOT}/remote-batch-list.jsonl"
else
  REMOTE_REPO_DIR="/root/offload-repo"
  REMOTE_STAGING_DIR="/root/offload-staging"
  REMOTE_EVIDENCE_DIR="/root/offload-evidence"
  REMOTE_BATCH_LIST_FILE="/root/offload-batch-list.jsonl"
fi
mkdir -p "$SCRATCH_ROOT"

STEPS=(preflight provision sync build stage return unstage verify destroy)
step_index() {
  local s i=0
  for s in "${STEPS[@]}"; do
    [ "$s" = "$1" ] && { echo "$i"; return 0; }
    i=$((i + 1))
  done
  echo "-1"
}

RUN_FAILED=0

if [ "$ATTACH_MODE" -eq 1 ]; then
  # --attach: a short-circuit BEFORE the main step loop (Decisions), not a tenth step and not a
  # phase_reached resume. Resolves HOST_IP, waits on the remote sentinel, stamps itself as the
  # new disposal owner, then sets RESUME_FROM to "build" so START_INDEX below lands on "stage"
  # -- STEPS itself, its EXIT-trap disposal and its runstate_mark bookkeeping are all unchanged.
  #
  # HOST_IP: record host_ip first (Phase 2, no live call), then provider_wait_ready off a known
  # server id from resources[], then the label-scoped listing itself -- the SAME three rungs
  # solver-offload-reap.sh's --fetch mode uses, applied here because run.json carries no
  # distinct "attach" identity of its own to special-case.
  ATTACH_RECORD_HOST_IP="$(runstate_get_field "$RUN_ID" host_ip)"
  if [ -n "$ATTACH_RECORD_HOST_IP" ] && [ "$ATTACH_RECORD_HOST_IP" != "null" ]; then
    HOST_IP="$ATTACH_RECORD_HOST_IP"
    echo "[INFO] attach: host resolved from the run record's own host_ip (rung 1, no live call)"
  fi
  ATTACH_SID="$(runstate_get_resources "$RUN_ID" 2>/dev/null | awk '$1 == "server" && $3 == "1" { print $2; exit }')"
  if [ -z "$HOST_IP" ] && [ -n "$ATTACH_SID" ]; then
    echo "[INFO] attach: host resolved via provider_wait_ready against the record's own known server id (rung 2)"
    if [ "$DRY_RUN" -eq 1 ]; then
      HOST_IP="127.0.0.1"
    else
      HOST_IP="$(provider_wait_ready "$ATTACH_SID" 60)"
    fi
  fi
  if [ -z "$HOST_IP" ]; then
    ATTACH_OWNED="$(provider_list_owned "$RUN_LABEL" 2>/dev/null || true)"
    ATTACH_FOUND_ID=""
    if [ -n "$ATTACH_OWNED" ]; then
      while IFS= read -r _attach_line; do
        [ -n "$_attach_line" ] || continue
        _attach_id="$(echo "$_attach_line" | awk '{print $1}')"
        _attach_rtype="$(echo "$_attach_line" | awk '{print $NF}')"
        if [ "$_attach_rtype" = "server" ] && [ -n "$_attach_id" ]; then
          ATTACH_FOUND_ID="$_attach_id"
          break
        fi
      done <<< "$ATTACH_OWNED"
    fi
    if [ -n "$ATTACH_FOUND_ID" ]; then
      echo "[INFO] attach: host resolved via the label-scoped listing's own server id (rung 3, slowest rung)"
      if [ "$DRY_RUN" -eq 1 ]; then
        HOST_IP="127.0.0.1"
      else
        HOST_IP="$(provider_wait_ready "$ATTACH_FOUND_ID" 60)"
      fi
    fi
  fi
  if [ -z "$HOST_IP" ]; then
    echo "Error: --attach ${RUN_ID}: could not resolve a reachable host through any of the three rungs -- the run record carries no host_ip, no known server id, and the label query found nothing" >&2
    exit 1
  fi
  runstate_record_host_ip "$RUN_ID" "$HOST_IP"

  # WHICH SENTINEL TO WAIT ON, resolved from the remote files actually present, never
  # hardcoded: a split-dispatch run (--first-batch-predicate) leaves a distinct
  # offload-predicate.log once its predicate check is dispatched -- its presence means the
  # FINAL sentinel is the second build's, never the first dispatch's own. Under --dry-run these
  # are scratch-relative stand-ins (mirroring every other _remote_* path's own dry-run split);
  # in real mode they are the fixed /root paths the build step itself writes.
  if [ "$DRY_RUN" -eq 1 ]; then
    ATTACH_PREDICATE_LOG="${SCRATCH_ROOT}/offload-predicate.log"
    ATTACH_SENTINEL="${SCRATCH_ROOT}/offload-build.done"
    ATTACH_SENTINEL_2="${SCRATCH_ROOT}/offload-build-2.done"
  else
    ATTACH_PREDICATE_LOG="/root/offload-predicate.log"
    ATTACH_SENTINEL="/root/offload-build.done"
    ATTACH_SENTINEL_2="/root/offload-build-2.done"
  fi
  if _remote_exec "$HOST_IP" "test -f ${ATTACH_PREDICATE_LOG}"; then
    ATTACH_SENTINEL="$ATTACH_SENTINEL_2"
  fi

  echo "[INFO] attach: waiting on ${ATTACH_SENTINEL}"
  ATTACH_DEADLINE=$(( $(date +%s) + BUILD_DEADLINE_SECONDS ))
  ATTACH_POLL_COMPLETED=0
  while [ "$(date +%s)" -lt "$ATTACH_DEADLINE" ]; do
    if _remote_exec "$HOST_IP" "test -f ${ATTACH_SENTINEL} && cat ${ATTACH_SENTINEL}" 2>/dev/null | grep -q '^0$'; then
      ATTACH_POLL_COMPLETED=1
      break
    fi
    if _remote_exec "$HOST_IP" "test -f ${ATTACH_SENTINEL} && cat ${ATTACH_SENTINEL}" 2>/dev/null | grep -qE '^[1-9]'; then
      echo "[FAIL] attach: remote build exited non-zero -- see the remote build log" >&2
      RUN_FAILED=1
      ATTACH_POLL_COMPLETED=1
      break
    fi
    # CEILING CHECK (this task's own Phase 5) -- the --attach loop never had this call before;
    # CEILING_IN_FORCE is now recovered for attach mode too (see this file's own recovery block
    # above), so an attached run is bounded by its in-run cost ceiling the same way a fresh
    # run's three poll loops already are.
    if inrun_ceiling_exceeded; then
      RUN_FAILED=1
      ATTACH_POLL_COMPLETED=1
      break
    fi
    # BATCH-LIMIT CHECK (Phase 5), site 5 of 5 -- unlike the four sites inside the "build" case,
    # this attaching process never ran the batch-assembly loop (a dead process already did), so
    # it has no local STOPPED_BATCH_NUMS/LIMITED_BATCH_NUMS bookkeeping and its own post-build
    # classification loop (also "build"-case-local) never runs for an attach either -- a KNOWN
    # LIMITATION matching this script's own existing --attach caveats (Decisions, above). This
    # call still stops a runaway batch so it does not keep burning money/memory unattended; it
    # just cannot also land that batch's own outcome on the run record from here.
    if inrun_batch_limit_exceeded; then
      echo "[INFO] attach: stopping batch ${BATCH_LIMIT_FIRED_NUM} (${BATCH_LIMIT_FIRED_REASON}) -- its own outcome is not recorded on the run record from an attached process (known limitation)" >&2
      batch_stop "$BATCH_LIMIT_FIRED_NUM"
    fi
    sleep 15
  done
  if [ "$ATTACH_POLL_COMPLETED" -ne 1 ]; then
    echo "[FAIL] attach: poll deadline of ${BUILD_DEADLINE_SECONDS}s expired -- the remote build was still running" >&2
    RUN_FAILED=1
  fi

  # The attaching process becomes the disposal owner for real: its own EXIT trap (unchanged,
  # below) routes through do_destroy and thus dispose_owned_by_label exactly as a fresh run's
  # does, and stamping its own identity here means a concurrent reap compares against THIS
  # process, not the original, now-dead one.
  runstate_set_owner "$RUN_ID"
  runstate_mark "$RUN_ID" "build"
  RESUME_FROM="build"
fi

START_INDEX=$(( $(step_index "$RESUME_FROM") + 1 ))
[ "$START_INDEX" -lt 0 ] && START_INDEX=0

for (( idx=START_INDEX; idx<${#STEPS[@]}; idx++ )); do
  step="${STEPS[$idx]}"
  echo "=== step: ${step} (run ${RUN_ID}) ==="
  case "$step" in
    preflight)
      if ! toolchain_assert_staging_support "$REPO"; then
        echo "[FAIL] preflight: toolchain staging-subcommand assertion failed" >&2
        RUN_FAILED=1; break
      fi
      if ! provider_preflight; then
        echo "[FAIL] preflight: provider_preflight failed" >&2
        RUN_FAILED=1; break
      fi
      # Last, and before any create call: would this rental take the caller's own chain of
      # rentals over the cumulative ceiling?
      if ! campaign_ceiling_check "preflight"; then
        RUN_FAILED=1; break
      fi
      # Resolve the in-force ceiling ONCE, here: the --offload-ceiling flag when given
      # (REPLACES the standing value, never merges with it), otherwise the standing policy
      # ceiling. Stamp both the resolved ceiling and the root package onto the run record now,
      # so a later reader (this run's own in-run check below, and the standing sweep) knows
      # exactly which value was in force and which package `reap --fetch` needs -- an
      # unattended sweep has no one to ask.
      if [ -n "$OFFLOAD_CEILING_ARG" ]; then
        CEILING_IN_FORCE="$OFFLOAD_CEILING_ARG"
        CEILING_SOURCE="--offload-ceiling flag"
      elif CEILING_IN_FORCE="$(solver_offload_ceiling_usd)"; then
        CEILING_SOURCE="policy file"
      else
        CEILING_IN_FORCE=""
        CEILING_SOURCE="none (no readable ceiling_usd in the offload policy)"
      fi
      if [ -n "$CEILING_IN_FORCE" ]; then
        runstate_record_ceiling_in_force "$RUN_ID" "$CEILING_IN_FORCE" >/dev/null
      fi
      runstate_record_root_package "$RUN_ID" "$ROOT_PKG" >/dev/null
      runstate_mark "$RUN_ID" "preflight"
      ;;

    provision)
      # DRY-RUN STILL CALLS provider_create/provider_wait_ready (against whatever adapter is
      # loaded -- a stub under test) so an injected provision-step failure is actually
      # observable. DRY_RUN only ever changes the REMOTE-operation seam
      # (_remote_exec/_remote_copy_to/_remote_copy_from), never which provider_* functions get
      # called.
      runstate_record_resource "$RUN_ID" "server" "$RUN_LABEL" 0
      # Capture the machine-load signal ONCE, here, at the moment work starts -- deliberately a
      # single snapshot, NOT a continuous trace (this extension builds no monitoring
      # subsystem). This exists to explain memory pressure at run start: the measured fact
      # motivating it is that the same batches ran 20-60% slower purely because memory was
      # already under pressure when the run began, so a later wall-time outlier can be
      # attributed to load rather than silently blamed on the target itself.
      _load_bytes_available="$(awk '/^MemAvailable:/ { print $2 * 1024; found=1 } END { if (!found) print "" }' /proc/meminfo 2>/dev/null)"
      if [ -n "$_load_bytes_available" ]; then
        runstate_record_load "$RUN_ID" "$_load_bytes_available" "/proc/meminfo MemAvailable" || true
      else
        echo "[WARN] provision: could not read /proc/meminfo MemAvailable -- load signal not captured for this run" >&2
      fi
      local_name="solver-offload-${RUN_ID}"
      # Prefer a fingerprint-matching snapshot; fall back to a cold image. A fingerprint
      # mismatch is a refusal to reuse (print why, fall back), never a warning that still reuses.
      SNAPSHOT_ID=""
      if [ "$FORCE_COLD" -eq 1 ]; then
        echo "[INFO] provision: --force-cold given -- skipping the snapshot-preference check entirely"
      else
        FP_TOKEN_FOR_PROVISION="$(fingerprint_stamp "$REPO" 2>/dev/null || true)"
        if [ -n "$FP_TOKEN_FOR_PROVISION" ]; then
          SNAPSHOT_ID="$(provider_snapshot_find "$FP_TOKEN_FOR_PROVISION" 2>/dev/null || true)"
        fi
      fi
      if [ -n "$SNAPSHOT_ID" ]; then
        echo "[INFO] provision: using fingerprint-matching snapshot ${SNAPSHOT_ID} (${FP_TOKEN_FOR_PROVISION})"
        SERVER_ID="$(provider_create_from_snapshot "$RUN_LABEL" "$SERVER_TYPE" "$LOCATION" "$local_name" "$SSH_KEY_NAME" "$SNAPSHOT_ID")"
      elif [ "$FORCE_COLD" -eq 1 ]; then
        # --force-cold is the one explicit opt-in to a cold base image. A cold image has no
        # elan (see Decision 2: this script deliberately does not duplicate
        # solver-offload-snapshot.sh's own cold-boot bootstrap), so the "build" step's
        # BUILD_CMD -- which unconditionally assumes elan is already installed -- will fail.
        echo "[WARN] provision: --force-cold given -- booting a cold base image with no elan installed; the build step's BUILD_CMD assumes elan is already present and will fail unless this repository's own tooling installs it first" >&2
        SERVER_ID="$(provider_create "$RUN_LABEL" "$SERVER_TYPE" "$LOCATION" "$local_name" "$SSH_KEY_NAME")"
      else
        # REFUSE rather than report: no fingerprint-matching snapshot exists, and without
        # --force-cold this script will not fall into a cold image it cannot finish building
        # (the cold path has no elan -- see solver-offload-snapshot.sh:183-185 for the
        # bootstrap this script deliberately does not duplicate). Remedy: create a matching
        # snapshot first via solver-offload-snapshot.sh --create, or pass --force-cold to
        # accept a cold image anyway (it will fail at "build" unless bootstrapped out of band).
        echo "[FAIL] provision: no fingerprint-matching snapshot found (fingerprint: ${FP_TOKEN_FOR_PROVISION:-<undeterminable>}) -- refusing to fall back to an unsurvivable cold image. Run 'bash ${SCRIPT_DIR}/solver-offload-snapshot.sh --create' to create a matching snapshot, or pass --force-cold to boot a cold image anyway (it has no elan and the build step will fail unless bootstrapped out of band)." >&2
        RUN_FAILED=1; break
      fi
      if [ -z "$SERVER_ID" ]; then
        echo "[FAIL] provision: provider_create returned no id" >&2
        RUN_FAILED=1; break
      fi
      runstate_record_resource "$RUN_ID" "server" "$SERVER_ID" 1
      HOST_IP="$(provider_wait_ready "$SERVER_ID" 300)"
      if [ -z "$HOST_IP" ]; then
        echo "[FAIL] provision: server never became reachable" >&2
        RUN_FAILED=1; break
      fi
      runstate_record_host_ip "$RUN_ID" "$HOST_IP"
      # SWAP PROVISIONING AND POST-CREATE ASSERTION: a provisioned machine ships with no swap by
      # default, while a local development machine commonly has swap (and may be substantially
      # overcommitted) to page into -- so a module whose elaboration demand exceeds the shape's
      # physical RAM can complete locally while dying `exit code 137` here, at the identical
      # nominal RAM figure. Provision unconditionally and idempotently, then assert in the same
      # step: solver-offload-preflight.sh runs before any machine exists and cannot assert THIS
      # run's own swap state, and this is the first and only point where a real instance exists to
      # assert against.
      #
      # SIZE DERIVATION: 32 GiB. A measured module's true demand exceeds 43.7 GiB against a 61
      # GiB-usable shape with 0 oom-kill events and 42-51 GB available through the prior batch --
      # the shortfall a RAM-only machine showed against an otherwise-healthy run. 32 GiB covers
      # that demonstrated gap without asserting more precision than the measurement supports.
      # Confirmed live via a read-only provider server-type describe (no machine created, nothing
      # billed): the default shape (ccx43) carries 360 GB of local disk, comfortably clear of a
      # 32 GiB file.
      SWAP_GIB=32
      SWAP_PATH="/root/swapfile"
      SWAP_MB=$(( SWAP_GIB * 1024 ))
      # Idempotency check first, mirroring the "sync" step's own jq/python3 existence-gated
      # pattern: a resumed run, or a snapshot that already carries swap, is a no-op here, never a
      # second allocation.
      SWAP_CHECK_CMD="swapon --show --noheadings 2>/dev/null | grep -q . || grep -q '^/' /proc/swaps 2>/dev/null"
      SWAP_CREATE_CMD="${SWAP_CHECK_CMD} || { fallocate -l ${SWAP_GIB}G ${SWAP_PATH} 2>/dev/null || dd if=/dev/zero of=${SWAP_PATH} bs=1M count=${SWAP_MB} 2>/dev/null; chmod 600 ${SWAP_PATH} && mkswap ${SWAP_PATH} >/dev/null && swapon ${SWAP_PATH}; }"
      # Never route fallocate/mkswap/swapon through _remote_exec unconditionally: under
      # --dry-run, _remote_exec's "remote" IS this local machine (see its own header above), and
      # these commands are destructive enough to matter on a developer's own box. The explicit
      # if/else below -- mirroring the "sync" step's own dry-run/real split for the SAME reason
      # (its jq/python3 install calls also sit only in its real-mode branch) -- is the guard.
      if [ "$DRY_RUN" -eq 1 ]; then
        echo "[DRY-RUN] would provision ${SWAP_GIB}GiB swap on remote: ${SWAP_CREATE_CMD}"
      else
        _remote_exec "$HOST_IP" "$SWAP_CREATE_CMD"
        if ! _remote_exec "$HOST_IP" "$SWAP_CHECK_CMD"; then
          echo "[FAIL] provision: swap assertion failed after a provisioning attempt (wanted active swap, target ${SWAP_GIB} GiB at ${SWAP_PATH}) -- refusing to proceed into build without swap" >&2
          RUN_FAILED=1; break
        fi
      fi
      # -- end swap provisioning --
      # BATCH CONTAINMENT CAPABILITY PROBE (Phase 2): read-only, and only when --batch-list is
      # active -- nothing to contain on a non-batched run. A per-batch stop needs its OWN
      # process boundary (never the whole-chain `pkill -f 'lake build'` idiom
      # solver-offload-sweep.sh:269 already uses for a whole-run ceiling stop), so this decides,
      # once per run, whether the primary systemd-unit path is usable on THIS provisioned image:
      # a plain `cgroup.controllers` read, a `systemctl --version` call, and one short-lived,
      # `--collect`-ed (self-cleaning) `systemd-run` of `/bin/true` under a trivial MemoryMax. It
      # runs on a machine this run already needed, so it adds no rental cost of its own.
      #
      # The verdict is written to a plain REMOTE marker file (/root/offload-containment-mode),
      # not the run record: a "build" step reached by a LATER, resumed driver process (which
      # never ran THIS process's "provision" case body) recovers it with one cheap remote read,
      # keyed to the same host the probe ran against, rather than new runstate plumbing. Defaults
      # to "fallback" (the conservative, always-correct-if-slower path) on any probe failure, any
      # read failure, or when batching is inactive.
      #
      # SOLVER_OFFLOAD_TEST_CONTAINMENT_MODE overrides the probe entirely when set (to "systemd"
      # or "fallback") -- the dry-run suite's only way to exercise the primary systemd-unit
      # assembly path deterministically, since a real `systemd-run` unit and a real write to
      # /root are neither available nor desirable on a developer's own test-running machine.
      # Unset in every real invocation; this is a test-only seam, matching this script's own
      # SOLVER_OFFLOAD_DRY_RUN/SOLVER_OFFLOAD_LEAN_NUM_THREADS env-var-override convention.
      if [ -n "$BATCH_LIST_FILE" ]; then
        if [ -n "${SOLVER_OFFLOAD_TEST_CONTAINMENT_MODE:-}" ]; then
          CONTAINMENT_MODE="$SOLVER_OFFLOAD_TEST_CONTAINMENT_MODE"
        else
          PROBE_CMD="cat /sys/fs/cgroup/cgroup.controllers >/dev/null 2>&1 && systemctl --version >/dev/null 2>&1 && systemd-run --unit=solver-offload-probe-$$ --service-type=exec --wait -p MemoryMax=64M --collect -- /bin/true >/dev/null 2>&1"
          if _remote_exec "$HOST_IP" "$PROBE_CMD"; then
            CONTAINMENT_MODE="systemd"
          else
            CONTAINMENT_MODE="fallback"
          fi
        fi
        _remote_exec "$HOST_IP" "echo ${CONTAINMENT_MODE} > /root/offload-containment-mode" >/dev/null 2>&1 || true
        echo "[INFO] provision: batch containment capability probe verdict: ${CONTAINMENT_MODE} (systemd-run per-batch unit containment if 'systemd'; setsid+timeout fallback if 'fallback' -- on fallback, memory_limit_bytes is NOT kernel-enforced, only wall_limit_s is)"
      fi
      runstate_mark "$RUN_ID" "provision"
      ;;

    sync)
      BUNDLE="${WORKDIR:-/tmp}/solver-offload-${RUN_ID}.bundle"
      BRANCH="$(git -C "$REPO" rev-parse --abbrev-ref HEAD)"
      if ! git -C "$REPO" bundle create "$BUNDLE" "$BRANCH" >/dev/null 2>&1; then
        echo "[FAIL] sync: git bundle create failed" >&2
        RUN_FAILED=1; break
      fi
      # --batch-list (when given) rides home alongside the repository bundle, through the same
      # seam every other remote transfer uses -- a validated, caller-supplied file, never
      # recomputed or reinterpreted here.
      if [ -n "$BATCH_LIST_FILE" ]; then
        _remote_copy_to "$HOST_IP" "$BATCH_LIST_FILE" "$REMOTE_BATCH_LIST_FILE"
      fi
      if [ "$DRY_RUN" -eq 1 ]; then
        rm -rf "$REMOTE_REPO_DIR"
        mkdir -p "$(dirname "$REMOTE_REPO_DIR")"
        git clone -q -b "$BRANCH" "$BUNDLE" "$REMOTE_REPO_DIR" >/dev/null 2>&1
      else
        # A warm-snapshot boot already has a stale /root/offload-repo baked in from the
        # snapshot's OWN sync step (Phase 5's cold build) -- confirmed live this round: a bare
        # `git clone` into it fails with "destination path ... already exists and is not an
        # empty directory". Remove it first so every run lands THIS run's current work ref,
        # never a stale snapshot-time clone.
        _remote_exec "$HOST_IP" "rm -rf ${REMOTE_REPO_DIR} && mkdir -p $(dirname "$REMOTE_REPO_DIR")"
        # jq is required by the guard library, which runs ON THE REMOTE in the "stage" step
        # below -- confirmed live this round that its absence on the base image produces a
        # SILENT false-refusal (every guard_check_mappings jq call fails command-not-found with
        # stderr suppressed, read back as an empty match, logged as "not a recognized record"
        # for every single line, never as a missing-jq error). Idempotent and near-instant when
        # already present (true on a snapshot boot once Phase 5's own bootstrap installs it).
        _remote_exec "$HOST_IP" "command -v jq >/dev/null 2>&1 || (export DEBIAN_FRONTEND=noninteractive && apt-get update -qq && apt-get install -y -qq jq >/dev/null)"
        # python3 is required by `scripts/check-controls.sh` (via its own write-step helper),
        # which the "build" step below runs, existence-gated, before the real build -- same
        # idempotent existence+install precedent as the jq check immediately above. Idempotent
        # and near-instant when already present (true on a snapshot boot once this bootstrap has
        # run once).
        _remote_exec "$HOST_IP" "command -v python3 >/dev/null 2>&1 || (export DEBIAN_FRONTEND=noninteractive && apt-get update -qq && apt-get install -y -qq python3 >/dev/null)"
        _remote_copy_to "$HOST_IP" "$BUNDLE" "/root/$(basename "$BUNDLE")"
        _remote_exec "$HOST_IP" "git clone -q -b ${BRANCH} /root/$(basename "$BUNDLE") ${REMOTE_REPO_DIR}"
      fi
      runstate_mark "$RUN_ID" "sync"
      ;;

    build)
      # --package is ALWAYS passed explicitly (never the default root) -- see Phase 4's own
      # plan task list.
      # LAKE_ARTIFACT_CACHE is EXPORTED once at the head of the remote shell, deliberately NOT
      # written as a `VAR=value elan run ...` prefix: the prefix form scopes the assignment to the
      # `lake build` command alone, so the `lake cache stage` after the `&&` -- which is what
      # actually populates the staging set this transport carries home -- would never see it.
      # LAKE_RESTORE_ARTIFACTS is exported alongside it for the same reason the local
      # toolchain_lake_cached wrapper sets it: a step that reads the build directory rather than
      # only the cache needs the artifacts materialised there.
      #
      # EXISTENCE-GATED REGENERATION CLAUSE: `ControlsGenerated` (and any other Lake glob target
      # resolved from the filesystem rather than from a tracked file list) resolves whatever is
      # on disk under its glob directory -- which the committed `git bundle` transport above
      # does NOT ship when that directory is itself gitignored. Without this clause the remote
      # clone would build a near-empty module set under ${TARGET_ARGS} while the local side (whose
      # generated directory is populated by its own prior run of the generator) builds a full
      # one, under the identical target name. Regenerating from the committed seeds via
      # `scripts/check-controls.sh --dry-run` before the build makes both sides resolve the same
      # set. `;`-terminated, deliberately NOT `&&`-chained: a non-zero generator exit must never
      # block the build that follows it -- the clause's own output is preserved in a named log
      # instead, so a later run can surface a generator failure without gating this one. Gated
      # on `[ -f scripts/check-controls.sh ]` so this is a proven no-op for any repository this
      # repo-agnostic transport serves that lacks the generator at all. This clause's own
      # `;`-join is a DELIBERATE, tested decision (the "controls generated glob set
      # disagreement" record) and is never inverted by the additive pin gate below --
      # reordering or re-joining it would starve the real build of the regenerated modules it
      # needs.
      #
      # ADDITIVE PIN GATE, `&&`-JOINED, AFTER THE REAL BUILD: `scripts/check-pins.sh` (when
      # present) asserts the solver stack on this machine is the one the repository pins
      # (toolchain, Veil revision, cvc5 binary). Positioned AFTER `lake build` rather than
      # before it (unlike the regeneration clause above) because the dependency closure
      # (`.lake/packages`) does not exist yet on a freshly cloned remote until that build
      # materializes it -- asked any earlier, the gate reads no cvc5 lakefile and asserts
      # nothing at all. Existence-gated via `! [ -f ... ] ||` (true, i.e. a no-op pass, when
      # the file is absent) rather than the regeneration clause's `[ -f ... ] &&` shape,
      # because this clause IS `&&`-joined into the surrounding chain on both sides: a bare
      # `[ -f ... ] &&` would make the brace group itself exit non-zero on absence and abort
      # the whole BUILD_CMD for any repo-agnostic consumer that simply lacks this check.
      #
      # PER-BATCH BUILD LOOP (--batch-list only): the module lists are resolved LOCALLY (this
      # machine already validated the file at parse time) and embedded directly into BUILD_CMD
      # as literal text, exactly like ${TARGET_ARGS} already is for the single-invocation path --
      # never re-parsed with jq on the remote. This sidesteps the remote shell's own quoting
      # (BUILD_CMD as a whole is later wrapped in a single-quoted `bash -c '...'`, and the
      # existing `$(tr -d '[:space:]' < lean-toolchain)` idiom above already depends on a
      # careful no-embedded-whitespace-outside-quotes balance that a jq pipe like
      # `.modules | join(" ")` would break). Each module name is re-validated against the exact
      # alphanumeric-and-dot shape `scripts/check-controls.sh --emit-batches` itself enforces on
      # write, so a malformed name is refused here rather than ever reaching a remote command
      # line verbatim. One `lake build -o outputs-<N>.jsonl ... <modules>` per batch, KEEP-GOING
      # (`;`-joined, never `&&`): a non-zero batch records a marker line (batch number plus its
      # module list, taken directly from the already-resolved module list, never re-derived from
      # the combined build log) to REMOTE_FAILED_MODULES_FILE and the loop proceeds to the next
      # batch regardless, so one failing module no longer discards every other batch's built
      # output. The regeneration clause stays before the loop and the pin gate stays after it
      # (Decisions); the per-batch outputs are merged into one outputs.jsonl by the DEFENSIVE
      # MERGE_OUTPUTS_SEGMENT below (one header line, kept from the first batch that produced a
      # non-empty outputs-<N>.jsonl, plus every non-empty batch's own data lines; a missing or
      # empty batch file is skipped, never aborting the merge) before the single staging call
      # that runs unconditionally, after the last batch, never per batch and never gated on any
      # batch having failed.
      # LEAN_NUM_THREADS, when given, is exported at the head of BUILD_CMD beside
      # LAKE_ARTIFACT_CACHE/LAKE_RESTORE_ARTIFACTS, `export`-at-head for the same reason those two
      # already are (a `VAR=value cmd` prefix would scope it to the single command it prefixes,
      # never reaching the `lake cache stage` after the `&&`). Absent emits no export segment at
      # all, so the assembled command stays byte-identical to today's. This is an intra-process
      # elaboration thread-pool-size lever on one `lean` process's peak memory; the separate claim
      # that it also sets Lake's own build-job concurrency is carried from an external
      # repository's documentation and not re-measured here (cloud-offload.md's memory-profile
      # section states this plainly).
      LEAN_NUM_THREADS_EXPORT_SEGMENT=""
      if [ -n "$LEAN_NUM_THREADS_ARG" ]; then
        LEAN_NUM_THREADS_EXPORT_SEGMENT="export LEAN_NUM_THREADS=${LEAN_NUM_THREADS_ARG} && "
      fi
      REMOTE_FAILED_MODULES_FILE="/root/offload-failed-modules.log"
      BATCH_BUILD_SEGMENT=""
      BATCH_BUILD_SEGMENT_1=""
      BATCH_BUILD_SEGMENT_2=""
      BATCH_COUNT=0
      # CONTAINMENT MODE RECOVERY (this task's own Phase 2): read back the provision-step
      # capability probe's verdict from its plain remote marker file, regardless of whether
      # THIS process's own "provision" case body ran it (a resumed driver reaching "build"
      # directly never did) -- one cheap remote read, defaulting to the conservative "fallback"
      # on any read failure or when batching is inactive.
      CONTAINMENT_MODE="fallback"
      if [ -n "$BATCH_LIST_FILE" ]; then
        if [ -n "${SOLVER_OFFLOAD_TEST_CONTAINMENT_MODE:-}" ]; then
          CONTAINMENT_MODE="$SOLVER_OFFLOAD_TEST_CONTAINMENT_MODE"
        else
          CONTAINMENT_MODE="$(_remote_exec "$HOST_IP" "cat /root/offload-containment-mode 2>/dev/null" 2>/dev/null)"
        fi
        [ "$CONTAINMENT_MODE" = "systemd" ] || CONTAINMENT_MODE="fallback"
      fi
      # STAGE AFTER EACH BATCH (Phase 3): the guard library and the remote cache directory are
      # resolved HERE, before the per-batch pieces are assembled below, so each batch's own
      # `lake cache stage` call can re-stamp the verified marker against the staging directory's
      # CURRENT content as soon as that batch lands -- not only once, at the separate "stage"
      # step, after the whole build completes. A driver killed mid-batch never reaches "stage"
      # at all, so a resumed/fetched process must find a verified marker already correct for
      # whatever staged before the kill. This mirrors the "stage" step's own (unchanged)
      # resolution exactly; re-running it there afterward is a harmless, idempotent repeat.
      # Resolved only when batching is active -- the non-batch path's single, unconditional,
      # end-of-build "lake cache stage outputs.jsonl" is untouched and needs none of this.
      if [ -n "$BATCH_LIST_FILE" ]; then
        if [ "$DRY_RUN" -eq 1 ]; then
          REMOTE_GUARD_LIB="${SCRIPT_DIR}/lib/solver-offload-guard-lib.sh"
          REMOTE_MEMWATCH_LIB="${SCRIPT_DIR}/lib/solver-offload-memwatch-lib.sh"
        else
          _remote_copy_to "$HOST_IP" "${SCRIPT_DIR}/lib/solver-offload-guard-lib.sh" "/root/solver-offload-guard-lib.sh"
          REMOTE_GUARD_LIB="/root/solver-offload-guard-lib.sh"
          _remote_copy_to "$HOST_IP" "${SCRIPT_DIR}/lib/solver-offload-memwatch-lib.sh" "/root/solver-offload-memwatch-lib.sh"
          REMOTE_MEMWATCH_LIB="/root/solver-offload-memwatch-lib.sh"
          REMOTE_CACHE_DIR="$(_remote_exec "$HOST_IP" "export PATH=\$HOME/.elan/bin:\$PATH && cd ${REMOTE_REPO_DIR} && elan run \$(tr -d '[:space:]' < lean-toolchain) lake env printenv LAKE_CACHE_DIR")"
        fi
      fi
      # LIMITED_BATCH_NUMS (this task's own Phase 3): space-joined list of batch numbers that
      # declared wall_limit_s and/or memory_limit_bytes -- the SAME per-batch trigger Phase 2
      # already uses for containment, reused here so sampling/measurement is added only where
      # containment itself was added. Populated inside the loop below; consumed by the
      # evidence-collection block after the build dispatch, to know which batches' own
      # mem/measure files to fetch home, and again by Phase 4's own post-build classification
      # loop below to know which batches have a run-record outcome to classify and record at
      # all -- an unlimited batch has neither a measurement nor a recorded outcome, which is
      # this same per-batch trigger's consequence carried one phase further.
      # LIMITED_BATCH_MODULES (Phase 4): batch number -> its own space-joined module list,
      # keyed the same way, so the post-build classification loop can call
      # runstate_record_batch_outcome with the right modules without re-reading the batch list
      # file a second time.
      LIMITED_BATCH_NUMS=""
      declare -A LIMITED_BATCH_MODULES=()
      # STOPPED_BATCH_NUMS (this task's own Phase 5): space-joined list of batch numbers the
      # driver itself stopped mid-poll -- consumed by Phase 4's own post-build classification
      # loop to force outcome=stopped_at_limit directly rather than classifying from the unit's
      # own (ambiguous, for a driver-initiated stop) systemd Result. (inrun_batch_limit_exceeded
      # itself reads each batch's own declared wall_limit_s back from the remote's own
      # measurement file, not from a local array here -- see that function's own header for why:
      # the --attach resume loop needs the identical check to work with no local bookkeeping of
      # its own at all.)
      STOPPED_BATCH_NUMS=""
      if [ -n "$BATCH_LIST_FILE" ]; then
        while IFS= read -r _batch_line || [ -n "$_batch_line" ]; do
          [ -n "$_batch_line" ] || continue
          BATCH_COUNT=$((BATCH_COUNT + 1))
          _batch_modules_joined=""
          while IFS= read -r _batch_mod; do
            [ -n "$_batch_mod" ] || continue
            case "$_batch_mod" in
              *[!A-Za-z0-9.]*)
                echo "[FAIL] build: --batch-list module name '${_batch_mod}' (batch ${BATCH_COUNT}) is outside the alphanumeric-and-dot shape -- refusing to embed it in a remote command" >&2
                RUN_FAILED=1
                ;;
            esac
            _batch_modules_joined="${_batch_modules_joined}${_batch_modules_joined:+ }${_batch_mod}"
          done <<<"$(jq -r '.modules[]' <<<"$_batch_line")"
          [ "$RUN_FAILED" -eq 1 ] && break
          # PER-BATCH STAGE (Phase 3): staged and marker-stamped immediately as this batch's own
          # output lands, KEEP-GOING (`;`-joined, never `&&`) exactly like the failure-marker
          # fork just before it -- a batch whose stage or guard call fails must never abort the
          # remaining batches. `lake cache stage` is always invoked against the SAME, growing
          # `outputs.jsonl` manifest the final reconciliation stage already uses (never a
          # per-batch-numbered manifest name) -- this batch's own `outputs-${BATCH_COUNT}.jsonl`
          # is folded into that running manifest first (the SAME header-once-then-append
          # technique MERGE_OUTPUTS_SEGMENT uses below, run incrementally here instead of once at
          # the end), so every per-batch stage call is staging the cumulative set banked so far,
          # not just this one batch in isolation -- a driver killed between batches leaves a
          # staging directory whose manifest already names every batch that finished, not only
          # the last one. Each piece is wrapped in its own `{ ... ; }` group so an internal `&&`
          # failure (the merge test, guard_check_staging_dir, or guard_write_verified_marker)
          # stays contained rather than propagating past the group. guard_check_staging_dir needs
          # no logic change for a partly-filled directory (confirmed by this phase's own
          # guard-suite case); only the marker's own stamp needs re-running on every stage call,
          # which is what this does.
          #
          # TWO VARIANTS, not one: a BARE piece (build + failure-marker only, today's unchanged
          # shape) and a STAGED piece (bare plus the incremental merge/stage/guard above). The
          # split below picks between them per batch, never unconditionally staged, because the
          # first-batch-spend gate's own "nothing is staged on refusal" guarantee
          # (cloud-offload.md's "The first-batch spend gate": an unmet predicate signals that
          # what built may be present but wrong, so importing it into the local Lake cache before
          # the predicate passes is the exact correctness hazard that gate exists to prevent)
          # would otherwise be silently defeated by staging pre-predicate batches as they land.
          # PER-BATCH CONTAINMENT (Phase 2): triggered PER BATCH by that batch's OWN declared
          # wall_limit_s/memory_limit_bytes, never by batch-list-wide presence -- a batch
          # declaring neither key gets the EXACT unwrapped bare-build text below, byte-for-byte,
          # which is what keeps a batch list with no limit keys anywhere byte-identical to
          # e3ff083dd's assembled command (Phase 2's own Rollback/Contingency guarantee and its
          # own dry-run test assertion).
          #
          # BASE64 PAYLOAD, NOT A SECOND QUOTE LEVEL: the wrapped build command (`cd DIR &&
          # elan run ...`) is never embedded as literal text inside a nested `bash -c '...'`
          # argument -- BUILD_CMD as a whole is later wrapped in a single-quoted `bash -c '...'`
          # at dispatch time, and the existing `$(tr -d '[:space:]' ...)` idiom already depends
          # on a careful, hand-verified single-quote balance across the WHOLE assembled script; a
          # second, independently-quoted layer holding its OWN single quotes (`source
          # '${REMOTE_GUARD_LIB}'` already appears per batch too) nested inside that is not
          # something to hand-verify by inspection, and a remote file write during LOCAL
          # assembly (before BUILD_CMD is ever dispatched) would be a real, eager side effect
          # even under --dry-run's own local stand-in. Instead, the inner command is base64-
          # encoded once, locally, into a plain `[A-Za-z0-9+/=]`-only payload -- safe to embed
          # inside ANY quoting context with zero escaping -- and decoded and run remotely via a
          # fixed, quote-free `echo <payload> | base64 -d | bash` shape. The ONLY single quotes
          # this adds are one balanced pair wrapping that fixed shape's own `bash -c '...'`,
          # exactly the same already-relied-upon category as the existing `tr -d '[:space:]'`
          # pair.
          _batch_wall_limit_s="$(jq -r '.wall_limit_s // empty' <<<"$_batch_line")"
          _batch_memory_limit_bytes="$(jq -r '.memory_limit_bytes // empty' <<<"$_batch_line")"
          _BATCH_INNER_BUILD="elan run \$(tr -d '[:space:]' < lean-toolchain) lake build -o outputs-${BATCH_COUNT}.jsonl --package ${ROOT_PKG} ${_batch_modules_joined}"
          if [ -n "$_batch_wall_limit_s" ] || [ -n "$_batch_memory_limit_bytes" ]; then
            _BATCH_UNIT_NAME="solver-offload-batch-${BATCH_COUNT}-${RUN_ID}"
            _BATCH_CMD_B64="$(printf 'cd %s && %s' "$REMOTE_REPO_DIR" "$_BATCH_INNER_BUILD" | base64 | tr -d '\n')"
            _BATCH_DECODE_RUN="bash -c 'echo ${_BATCH_CMD_B64} | base64 -d | bash'"
            if [ "$CONTAINMENT_MODE" = "systemd" ]; then
              _BATCH_MEM_PROP=""
              [ -n "$_batch_memory_limit_bytes" ] && _BATCH_MEM_PROP=" -p MemoryMax=${_batch_memory_limit_bytes}"
              _BATCH_WALL_PROP=""
              [ -n "$_batch_wall_limit_s" ] && _BATCH_WALL_PROP=" -p RuntimeMaxSec=${_batch_wall_limit_s}"
              _BATCH_LNT_SETENV=""
              [ -n "$LEAN_NUM_THREADS_ARG" ] && _BATCH_LNT_SETENV=" --setenv=LEAN_NUM_THREADS=${LEAN_NUM_THREADS_ARG}"
              # memory_limit_bytes IS kernel-enforced on this path (-p MemoryMax= below) -- no
              # unenforced-limit warning needed, unlike the fallback branch.
              _BATCH_INNER_BUILD="systemd-run --unit=${_BATCH_UNIT_NAME} --service-type=exec --wait --working-directory=${REMOTE_REPO_DIR} --setenv=PATH=\$HOME/.elan/bin:\$PATH --setenv=LAKE_ARTIFACT_CACHE=true --setenv=LAKE_RESTORE_ARTIFACTS=true${_BATCH_LNT_SETENV}${_BATCH_MEM_PROP}${_BATCH_WALL_PROP} -- ${_BATCH_DECODE_RUN}"
            else
              if [ -n "$_batch_memory_limit_bytes" ]; then
                echo "[WARN] build: batch ${BATCH_COUNT} declares memory_limit_bytes=${_batch_memory_limit_bytes} but this run's containment capability probe selected the fallback path -- memory is NOT kernel-enforced here, only wall_limit_s (via timeout) is" >&2
              fi
              if [ -n "$_batch_wall_limit_s" ]; then
                _BATCH_INNER_BUILD="setsid timeout --signal=TERM --kill-after=30 ${_batch_wall_limit_s} ${_BATCH_DECODE_RUN} & echo \$! > /root/offload-batch-${BATCH_COUNT}.pgid ; wait \$(cat /root/offload-batch-${BATCH_COUNT}.pgid)"
              else
                _BATCH_INNER_BUILD="setsid ${_BATCH_DECODE_RUN} & echo \$! > /root/offload-batch-${BATCH_COUNT}.pgid ; wait \$(cat /root/offload-batch-${BATCH_COUNT}.pgid)"
              fi
            fi
            # PER-BATCH MEASUREMENT (this task's own Phase 3): a sampler starts BEFORE the
            # containment-wrapped build above and stops AFTER it, writing
            # /root/offload-batch-<N>-mem.log at a 10s cadence -- the SAME cadence as both
            # historical fixture logs, so a live stream and a fixture are interchangeable
            # memwatch_thrash_verdict input (Phase 1/Phase 5). The sampler is given this
            # batch's own cgroup path ONLY on the primary (systemd) containment path, where one
            # actually exists; the fallback path passes none, so memwatch_sampler_snippet's own
            # trailing two columns read "-" there, exactly as its own contract documents. Both
            # memwatch_measure_batch's OWN preferred source (cgroup-peak, read from the unit
            # straight after the build via systemctl show) and its sampler-min fallback are
            # consumed verbatim from Phase 1's library -- this phase never re-derives the
            # attribution-limits language itself (see that library's own memwatch_measure_batch
            # header for the full statement of what each source can and cannot attribute).
            # Neither the sampler's kill nor the measurement read is `&&`-chained into the build
            # it follows -- a build that failed, was stopped, or was killed by the kernel must
            # still have its sampler stopped and its measurement read, matching this script's
            # own KEEP-GOING (`;`-joined) discipline everywhere else.
            _BATCH_MEM_LOG="/root/offload-batch-${BATCH_COUNT}-mem.log"
            _BATCH_MEASURE_FILE="/root/offload-batch-${BATCH_COUNT}-measure.txt"
            _BATCH_UNIT_ARG=""
            _BATCH_CGROUP_PATH=""
            if [ "$CONTAINMENT_MODE" = "systemd" ]; then
              _BATCH_UNIT_ARG="${_BATCH_UNIT_NAME}"
              _BATCH_CGROUP_PATH="/sys/fs/cgroup/system.slice/${_BATCH_UNIT_NAME}.service"
            fi
            _BATCH_SAMPLER_START="$(memwatch_sampler_snippet "$_BATCH_MEM_LOG" 10 "$_BATCH_CGROUP_PATH")"
            # RESET-FAILED AFTER THE MEASUREMENT READ, NEVER BEFORE: systemctl show's own
            # accounting properties for a unit are still readable immediately after it exits,
            # but `systemctl reset-failed` clears that cached state -- reading first and
            # resetting after (primary path only; the fallback path created no unit to reset)
            # is what keeps a long multi-batch run from accumulating failed-unit entries
            # without losing the very data this phase exists to capture.
            _BATCH_RESET_FAILED=""
            [ "$CONTAINMENT_MODE" = "systemd" ] && _BATCH_RESET_FAILED=" ; systemctl reset-failed ${_BATCH_UNIT_NAME} >/dev/null 2>&1"
            # wall_limit_s (possibly empty) is written to the measure file at start too --
            # durably, on the remote -- so Phase 5's in-run poll-site check can read a batch's
            # own declared wall limit even from a LATER, --attach'd process that never ran this
            # assembly loop at all.
            _BATCH_INNER_BUILD="${_BATCH_SAMPLER_START} ; { echo \"start_epoch=\$(date +%s)\" ; echo \"wall_limit_s=${_batch_wall_limit_s}\" ; } > ${_BATCH_MEASURE_FILE} ; ${_BATCH_INNER_BUILD} ; kill \$(cat ${_BATCH_MEM_LOG}.pid 2>/dev/null) >/dev/null 2>&1 ; sleep 1 ; source ${REMOTE_MEMWATCH_LIB} ; memwatch_measure_batch \"${_BATCH_UNIT_ARG}\" ${_BATCH_MEM_LOG} ${_BATCH_MEASURE_FILE}.tmp ; cat ${_BATCH_MEASURE_FILE}.tmp >> ${_BATCH_MEASURE_FILE} 2>/dev/null ; echo \"end_epoch=\$(date +%s)\" >> ${_BATCH_MEASURE_FILE}${_BATCH_RESET_FAILED}"
            LIMITED_BATCH_NUMS="${LIMITED_BATCH_NUMS:+${LIMITED_BATCH_NUMS} }${BATCH_COUNT}"
            LIMITED_BATCH_MODULES[$BATCH_COUNT]="$_batch_modules_joined"
          fi
          _BATCH_SEGMENT_PIECE_BARE="${_BATCH_INNER_BUILD} || echo \"batch ${BATCH_COUNT}: ${_batch_modules_joined}\" >> ${REMOTE_FAILED_MODULES_FILE} ; "
          _BATCH_SEGMENT_PIECE_STAGED="${_BATCH_SEGMENT_PIECE_BARE}{ if [ -s \"outputs-${BATCH_COUNT}.jsonl\" ]; then if [ -s outputs.jsonl ]; then tail -n +2 \"outputs-${BATCH_COUNT}.jsonl\" >> outputs.jsonl; else head -n1 \"outputs-${BATCH_COUNT}.jsonl\" > outputs.jsonl && tail -n +2 \"outputs-${BATCH_COUNT}.jsonl\" >> outputs.jsonl; fi; fi ; } ; elan run \$(tr -d '[:space:]' < lean-toolchain) lake cache stage outputs.jsonl ${REMOTE_STAGING_DIR} ; { source '${REMOTE_GUARD_LIB}' && guard_check_staging_dir '${REMOTE_STAGING_DIR}' '${ROOT_PKG}' '${REMOTE_CACHE_DIR}' && guard_write_verified_marker '${REMOTE_STAGING_DIR}' ; } ; "
          BATCH_BUILD_SEGMENT="${BATCH_BUILD_SEGMENT}${_BATCH_SEGMENT_PIECE_STAGED}"
          # PREDICATE SPLIT POINT: with --first-batch-predicate declared, every batch up to and
          # including --predicate-after-batch goes into the FIRST dispatch's own segment, BARE
          # (never staged -- see above); every later batch goes into the SECOND, STAGED -- the
          # only place this split is decided, so both assemblies below read the correct half
          # regardless of how many batches the caller gave. Absent, both halves are never read
          # (BUILD_CMD_2 stays empty below) so this accumulation is harmless bookkeeping on the
          # unchanged path, and BATCH_BUILD_SEGMENT (always staged, above) is what actually runs.
          if [ -n "$FIRST_BATCH_PREDICATE" ] && [ "$BATCH_COUNT" -le "$PREDICATE_AFTER_BATCH" ]; then
            BATCH_BUILD_SEGMENT_1="${BATCH_BUILD_SEGMENT_1}${_BATCH_SEGMENT_PIECE_BARE}"
          else
            BATCH_BUILD_SEGMENT_2="${BATCH_BUILD_SEGMENT_2}${_BATCH_SEGMENT_PIECE_STAGED}"
          fi
        done < "$BATCH_LIST_FILE"
      fi
      if [ "$RUN_FAILED" -eq 1 ]; then
        break
      fi
      # BUILD_CMD_2 is set only when --first-batch-predicate splits the batch dispatch in two;
      # absent, it stays empty and every single-dispatch path below (batch or whole-target) is
      # byte-identical to today's.
      BUILD_CMD_2=""
      if [ -n "$BATCH_LIST_FILE" ]; then
        # DEFENSIVE MERGE: every batch's own outputs-<N>.jsonl into one outputs.jsonl. Each
        # per-batch file is existence-AND-nonempty tested (`[ -s ... ]`, combining both in one
        # test) before being read at all, so a batch that failed outright and left its own
        # outputs-<N>.jsonl missing or empty is skipped rather than aborting the merge. Lake's
        # single manifest header line is kept once, taken from the first batch that produced a
        # non-empty file -- never hardcoded to batch 1, which may itself be the failing batch --
        # and every non-empty batch's remaining data lines are appended after it, in batch
        # order. If every batch failed, outputs.jsonl ends up empty and the unconditional `lake
        # cache stage` below fails on it, exactly as today when the whole build fails. Unaffected
        # by the predicate split: this loop already iterates `seq 1 ${BATCH_COUNT}` independently
        # of how many remote invocations produced those files, so it lives in BUILD_CMD_2 (the
        # dispatch that always runs last) whether or not a predicate split the batches in two.
        MERGE_OUTPUTS_SEGMENT=": > outputs.jsonl && _merge_hdr=0 && for _bi in \$(seq 1 ${BATCH_COUNT}); do if [ -s \"outputs-\${_bi}.jsonl\" ]; then if [ \"\$_merge_hdr\" -eq 0 ]; then head -n1 \"outputs-\${_bi}.jsonl\" >> outputs.jsonl; _merge_hdr=1; fi; tail -n +2 \"outputs-\${_bi}.jsonl\" >> outputs.jsonl; fi; done && "
        if [ -n "$FIRST_BATCH_PREDICATE" ]; then
          # SPLIT DISPATCH: the first command carries the exports, the cd, the ONE truncation of
          # REMOTE_FAILED_MODULES_FILE, the controls-regeneration clause, and batches
          # 1..PREDICATE_AFTER_BATCH's own segment, polled on its own sentinel (below) before the
          # declared predicate is ever evaluated. The second carries the exports, the cd, the
          # remaining batches' segment, the merge segment, the pin gate and the single `lake
          # cache stage` -- the truncation, the controls-regeneration clause and the
          # merge/pin/stage tail each appear in exactly one of the two, never both.
          #
          # TRAILING-SEPARATOR STRIP (cites t28/iss_1797489666801_NJCaIK): every accumulated
          # piece of BATCH_BUILD_SEGMENT_1 (_BATCH_SEGMENT_PIECE_BARE) ends in its own " ; "
          # separator, correct when another batch's piece follows it inside the same segment but
          # redundant at the segment's very end here, where the dispatch template below (the
          # literal "; echo \$? > ${REMOTE_SENTINEL}" every BUILD_CMD is wrapped in at dispatch
          # time) already supplies the separator before its own sentinel-write. Left unstripped,
          # the two combine into a literal double semicolon ("... ; ; echo ..."), which bash
          # refuses outright with a syntax error -- the whole remote command never ran, exactly
          # the Phase 19 incident this strips. The non-split BUILD_CMD/BUILD_CMD_2 assemblies
          # below are unaffected: BATCH_BUILD_SEGMENT's own identical trailing " ; " is followed
          # by MERGE_OUTPUTS_SEGMENT's leading ": > outputs.jsonl ..." text, never a second bare
          # semicolon, so nothing there needs stripping.
          BUILD_CMD="export PATH=\$HOME/.elan/bin:\$PATH && export LAKE_ARTIFACT_CACHE=true && export LAKE_RESTORE_ARTIFACTS=true && ${LEAN_NUM_THREADS_EXPORT_SEGMENT}cd ${REMOTE_REPO_DIR} && : > ${REMOTE_FAILED_MODULES_FILE} && : > outputs.jsonl && { [ -f scripts/check-controls.sh ] && bash scripts/check-controls.sh --dry-run > /root/offload-controls-regen.log 2>&1 ; } ; ${BATCH_BUILD_SEGMENT_1% ; }"
          BUILD_CMD_2="export PATH=\$HOME/.elan/bin:\$PATH && export LAKE_ARTIFACT_CACHE=true && export LAKE_RESTORE_ARTIFACTS=true && ${LEAN_NUM_THREADS_EXPORT_SEGMENT}cd ${REMOTE_REPO_DIR} && ${BATCH_BUILD_SEGMENT_2}${MERGE_OUTPUTS_SEGMENT}{ ! [ -f scripts/check-pins.sh ] || bash scripts/check-pins.sh > /root/offload-pins.log 2>&1 ; } && elan run \$(tr -d '[:space:]' < lean-toolchain) lake cache stage outputs.jsonl ${REMOTE_STAGING_DIR}"
        else
          BUILD_CMD="export PATH=\$HOME/.elan/bin:\$PATH && export LAKE_ARTIFACT_CACHE=true && export LAKE_RESTORE_ARTIFACTS=true && ${LEAN_NUM_THREADS_EXPORT_SEGMENT}cd ${REMOTE_REPO_DIR} && : > ${REMOTE_FAILED_MODULES_FILE} && : > outputs.jsonl && { [ -f scripts/check-controls.sh ] && bash scripts/check-controls.sh --dry-run > /root/offload-controls-regen.log 2>&1 ; } ; ${BATCH_BUILD_SEGMENT}${MERGE_OUTPUTS_SEGMENT}{ ! [ -f scripts/check-pins.sh ] || bash scripts/check-pins.sh > /root/offload-pins.log 2>&1 ; } && elan run \$(tr -d '[:space:]' < lean-toolchain) lake cache stage outputs.jsonl ${REMOTE_STAGING_DIR}"
        fi
      else
        BUILD_CMD="export PATH=\$HOME/.elan/bin:\$PATH && export LAKE_ARTIFACT_CACHE=true && export LAKE_RESTORE_ARTIFACTS=true && ${LEAN_NUM_THREADS_EXPORT_SEGMENT}cd ${REMOTE_REPO_DIR} && { [ -f scripts/check-controls.sh ] && bash scripts/check-controls.sh --dry-run > /root/offload-controls-regen.log 2>&1 ; } ; elan run \$(tr -d '[:space:]' < lean-toolchain) lake build -o outputs.jsonl --package ${ROOT_PKG} ${TARGET_ARGS} && { ! [ -f scripts/check-pins.sh ] || bash scripts/check-pins.sh > /root/offload-pins.log 2>&1 ; } && elan run \$(tr -d '[:space:]' < lean-toolchain) lake cache stage outputs.jsonl ${REMOTE_STAGING_DIR}"
      fi
      # DEADLINE/CONCURRENCY COUPLING (Phase 1 x Phase 5): batch mode trades Lake's own default
      # concurrency for memory safety by never offering it more than one batch's worth of
      # modules at a time, which lengthens wall time relative to the unbounded (and OOM-prone)
      # whole-target build the bare 7200s default was sized against. A caller running batch mode
      # at that bare default should raise --build-deadline-seconds explicitly rather than assume
      # it already accounts for the slower, memory-safe shape.
      if [ -n "$BATCH_LIST_FILE" ] && [ "$BUILD_DEADLINE_SECONDS" -eq 7200 ]; then
        echo "[WARN] build: --batch-list is active with --build-deadline-seconds at its bare default (7200s), which was sized for the faster, unbounded whole-target build -- consider raising it for a memory-safe batched run" >&2
      fi
      REMOTE_LOG="/root/offload-build.log"
      REMOTE_SENTINEL="/root/offload-build.done"
      REMOTE_LOG_2="/root/offload-build-2.log"
      REMOTE_SENTINEL_2="/root/offload-build-2.done"
      PREDICATE_LOG="/root/offload-predicate.log"
      PREDICATE_SENTINEL="/root/offload-predicate.done"
      # DISPATCH_PGID_PATH: the deterministic handle the sweep (and this file's own --attach
      # poll, via offload_dispatch_stop) reads to stop the dispatch's own process group, never by
      # command-line match. Written from INSIDE each dispatched session below (`echo \$\$`,
      # escaped exactly like the adjacent `\$?` is), never from this outer shell's `$!` -- `$$`
      # inside the `setsid`-created shell is the session/process-group leader in both the fork
      # and the exec-in-place cases, which the outer shell's `$!` is not.
      DISPATCH_PGID_PATH="$(offload_dispatch_pgid_path "$RUN_ID")"
      BUILD_REMOTE_FAILED=0
      BUILD_PARTIAL_FAILED=0
      PREDICATE_REFUSED=0
      FAILED_MODULES_TEXT=""
      # BUILD_DEADLINE_EXPIRED is a NARROWER flag than BUILD_REMOTE_FAILED: both poll-deadline
      # arms below set it (alongside BUILD_REMOTE_FAILED), but a genuinely non-zero remote exit
      # never does. This is what lets the final check distinguish "the remote told us it failed"
      # (keeps the existing break -- nothing to salvage) from "the poll deadline expired while
      # the build was still running" (falls through instead -- whatever is already staged from
      # completed batches should come home before the machine is destroyed, per Decisions).
      BUILD_DEADLINE_EXPIRED=0
      # CEILING_EXCEEDED: set by inrun_ceiling_exceeded() firing in any of the three poll loops
      # below. ALWAYS salvages (falls through to stage/return/unstage, never the unconditional
      # break BUILD_REMOTE_FAILED alone takes) -- the in-run ceiling exists to stop the clock,
      # not to throw away whatever the run already paid for.
      CEILING_EXCEEDED=0
      if [ "$DRY_RUN" -eq 1 ]; then
        echo "[DRY-RUN] would run on remote: ${BUILD_CMD}"
        # Dry-run has no real remote delay to poll, so the in-run ceiling is checked here once,
        # synchronously, rather than inside a wait loop -- same helper, same CEILING_EXCEEDED
        # flag, same salvage handling below as the three real poll loops use. Deliberately NOT
        # gated behind `break`: like the real branch's salvage path, the synthetic staging
        # content below is still created so stage/return/unstage still have something to carry
        # home before the EXIT trap destroys.
        if inrun_ceiling_exceeded; then
          CEILING_EXCEEDED=1
        fi
        # BATCH-LIMIT CHECK (this task's own Phase 5), site 1 of 5 -- the dry-run synthetic
        # stand-in for the first real poll loop below. Unlike CEILING_EXCEEDED, a fired batch
        # limit does NOT abort this run: only THAT batch is stopped, the chain continues, and
        # its outcome is recorded later by the post-build classification loop (Phase 4) via
        # STOPPED_BATCH_NUMS -- never set CEILING_EXCEEDED/BUILD_REMOTE_FAILED here. The
        # membership check makes repeated firing on an already-stopped batch (e.g. a second
        # poll before the stop takes effect) an idempotent no-op rather than a repeated stop
        # attempt and a repeated log line.
        if inrun_batch_limit_exceeded; then
          case " $STOPPED_BATCH_NUMS " in
            *" $BATCH_LIMIT_FIRED_NUM "*) : ;;
            *)
              batch_stop "$BATCH_LIMIT_FIRED_NUM"
              STOPPED_BATCH_NUMS="${STOPPED_BATCH_NUMS:+${STOPPED_BATCH_NUMS} }${BATCH_LIMIT_FIRED_NUM}"
              ;;
          esac
        fi
        if [ "$CEILING_EXCEEDED" -ne 1 ] && [ -n "$FIRST_BATCH_PREDICATE" ]; then
          # Dry-run's _remote_exec is already a local bash -c stand-in (see this script's own
          # header), so a bare synchronous call here still "exercises it for free" without
          # needing the bounded-poll dance real mode uses below -- there is no real remote delay
          # to bound. A caller-supplied predicate command (e.g. `true`/`false` in a test) decides
          # pass/fail exactly as it would on the real remote seam.
          if _remote_exec "$HOST_IP" "$FIRST_BATCH_PREDICATE"; then
            echo "[DRY-RUN] would run on remote: ${BUILD_CMD_2}"
          else
            echo "[FAIL] build: first-batch predicate '${FIRST_BATCH_PREDICATE}' (evaluated after batch ${PREDICATE_AFTER_BATCH}) returned non-zero -- refusing to provision the remaining batches" >&2
            runstate_record_predicate_refusal "$RUN_ID" "$FIRST_BATCH_PREDICATE" "$PREDICATE_AFTER_BATCH"
            RUN_FAILED=1; break
          fi
        fi
        # No real remote and no real lake build under dry-run: seed a SYNTHETIC remote staging
        # directory and a matching SYNTHETIC remote lake-cache bookkeeping tree, so the "stage"
        # step's guard check (run through the SAME _remote_exec seam real mode uses) has real
        # content to evaluate rather than an empty directory. This proves the guard is actually
        # INVOKED and can PASS on good content, not merely that it is unreachable.
        mkdir -p "$REMOTE_STAGING_DIR" "${REMOTE_CACHE_DIR}/outputs/${ROOT_PKG}"
        FAKE_HASH="dryrunfakehash01"
        echo '{}' > "${REMOTE_CACHE_DIR}/outputs/${ROOT_PKG}/${FAKE_HASH}.json"
        {
          echo '"2026-03-17"'
          echo "[\"${FAKE_HASH}\",\"dryrun-fake-artifact.ltar\"]"
        } > "${REMOTE_STAGING_DIR}/outputs.jsonl"
        # Synthetic staged modules and synthetic native dependencies, so the evidence-capture
        # probe below (run for real against this local stand-in, not merely announced) has
        # genuine content to find and BOTH halves of its dynlib resolution are exercised rather
        # than only reaching an empty-directory best-effort branch every time:
        #   Fake/Module.trace          names a real ".so" path OUTSIDE the repository -- reached
        #                              only by the probe's resolve-from-the-trace half.
        #   Fake/Flagged/Module.trace  carries `import dynlibs` at the nil hash and names NO
        #                              member, the shape `platformIndependent = true` produces.
        #                              It shares its basename with the trace above, so a flat
        #                              copy keeps only one of the two.
        #   libfakepkg_FakePkg.so      a dynlib under a fake dependency package's own build
        #                              directory, with its `.so.hash` sidecar and `.so.trace`,
        #                              that NO staged trace names -- reached only by the
        #                              probe's build-directory glob half.
        mkdir -p "${REMOTE_REPO_DIR}/.lake/build/lib/lean/Fake/Flagged"
        FAKE_SO_DIR="${SCRATCH_ROOT}/fake-native-lib"
        mkdir -p "$FAKE_SO_DIR"
        FAKE_SO_PATH="${FAKE_SO_DIR}/libFakeDryRun.so"
        echo "fake native payload" > "$FAKE_SO_PATH"
        printf '{"depHash":"deadbeef00000000","inputs":[["libs",[["import dynlibs",[["%s","aaaa1111bbbb2222"]]]]]]}' "$FAKE_SO_PATH" \
          > "${REMOTE_REPO_DIR}/.lake/build/lib/lean/Fake/Module.trace"
        printf '{"depHash":"deadbeef00000001","inputs":[["libs",[["import dynlibs","00000000000006bb"]]]]}' \
          > "${REMOTE_REPO_DIR}/.lake/build/lib/lean/Fake/Flagged/Module.trace"
        FAKE_PKG_LIB_DIR="${REMOTE_REPO_DIR}/.lake/packages/fakepkg/.lake/build/lib"
        mkdir -p "$FAKE_PKG_LIB_DIR"
        echo "fake package native payload" > "${FAKE_PKG_LIB_DIR}/libfakepkg_FakePkg.so"
        printf 'cccc3333dddd4444' > "${FAKE_PKG_LIB_DIR}/libfakepkg_FakePkg.so.hash"
        printf '{"depHash":"deadbeef00000002","inputs":[["FakePkg.Basic:o","eeee5555ffff6666"]],"outputs":"cccc3333dddd4444.so"}' \
          > "${FAKE_PKG_LIB_DIR}/libfakepkg_FakePkg.so.trace"
      else
        runstate_mark_build_dispatched "$RUN_ID"
        _remote_exec "$HOST_IP" "setsid nohup bash -c 'echo \$\$ > ${DISPATCH_PGID_PATH}; ${BUILD_CMD}; echo \$? > ${REMOTE_SENTINEL}' > ${REMOTE_LOG} 2>&1 < /dev/null &"
        # Bounded local poll for the remote sentinel -- survives a dropped SSH connection
        # because each poll is its own fresh connection, never a long-held one. The deadline is
        # caller-configurable (--build-deadline-seconds / SOLVER_OFFLOAD_BUILD_DEADLINE_SECONDS)
        # because fix (1)'s batch mode trades concurrency for memory safety at the cost of wall
        # time, and the bare default was sized for the faster, unbounded (and OOM-prone) build.
        deadline=$(( $(date +%s) + BUILD_DEADLINE_SECONDS ))
        BUILD_POLL_COMPLETED=0
        while [ "$(date +%s)" -lt "$deadline" ]; do
          if _remote_exec "$HOST_IP" "test -f ${REMOTE_SENTINEL} && cat ${REMOTE_SENTINEL}" 2>/dev/null | grep -q '^0$'; then
            BUILD_POLL_COMPLETED=1
            break
          fi
          if _remote_exec "$HOST_IP" "test -f ${REMOTE_SENTINEL} && cat ${REMOTE_SENTINEL}" 2>/dev/null | grep -qE '^[1-9]'; then
            echo "[FAIL] build: remote build exited non-zero -- see ${REMOTE_LOG} on the remote" >&2
            BUILD_REMOTE_FAILED=1
            BUILD_POLL_COMPLETED=1
            break
          fi
          if inrun_ceiling_exceeded; then
            CEILING_EXCEEDED=1
            BUILD_POLL_COMPLETED=1
            break
          fi
          # BATCH-LIMIT CHECK (Phase 5), site 2 of 5 -- never breaks this poll: only THAT batch
          # is stopped, the chain continues to the next batch, and the whole run keeps waiting
          # on the SAME overall sentinel. See site 1's own comment above for the full rationale.
          if inrun_batch_limit_exceeded; then
            case " $STOPPED_BATCH_NUMS " in
              *" $BATCH_LIMIT_FIRED_NUM "*) : ;;
              *)
                batch_stop "$BATCH_LIMIT_FIRED_NUM"
                STOPPED_BATCH_NUMS="${STOPPED_BATCH_NUMS:+${STOPPED_BATCH_NUMS} }${BATCH_LIMIT_FIRED_NUM}"
                ;;
            esac
          fi
          sleep 15
        done
        # Neither break fired above: the remote build was still running when the poll deadline
        # expired. Recording this as PASSED (the pre-fix behavior) would let the run stage
        # whatever partial/empty directory exists and then destroy a machine that was still
        # working -- record it as a failure instead.
        if [ "$BUILD_POLL_COMPLETED" -ne 1 ]; then
          echo "[FAIL] build: poll deadline of ${BUILD_DEADLINE_SECONDS}s expired -- the remote build was still running" >&2
          BUILD_REMOTE_FAILED=1
          BUILD_DEADLINE_EXPIRED=1
        fi

        # PREDICATE EVALUATION -- only reached when the first dispatch above actually completed
        # (never after a BUILD_REMOTE_FAILED, which already fails the run below regardless of
        # any predicate). Dispatched and polled exactly like the build sentinel above -- never a
        # bare synchronous _remote_exec call -- so a predicate command that is malformed, hangs,
        # or never returns is bounded by the SAME deadline rather than hanging this script's own
        # ssh call forever; a non-zero exit and a deadline expiry are treated identically as a
        # refusal.
        if [ "$BUILD_REMOTE_FAILED" -ne 1 ] && [ "$CEILING_EXCEEDED" -ne 1 ] && [ -n "$FIRST_BATCH_PREDICATE" ]; then
          _remote_exec "$HOST_IP" "setsid nohup bash -c 'echo \$\$ > ${DISPATCH_PGID_PATH}; ${FIRST_BATCH_PREDICATE}; echo \$? > ${PREDICATE_SENTINEL}' > ${PREDICATE_LOG} 2>&1 < /dev/null &"
          deadline=$(( $(date +%s) + BUILD_DEADLINE_SECONDS ))
          PREDICATE_POLL_COMPLETED=0
          while [ "$(date +%s)" -lt "$deadline" ]; do
            if _remote_exec "$HOST_IP" "test -f ${PREDICATE_SENTINEL} && cat ${PREDICATE_SENTINEL}" 2>/dev/null | grep -q '^0$'; then
              PREDICATE_POLL_COMPLETED=1
              break
            fi
            if _remote_exec "$HOST_IP" "test -f ${PREDICATE_SENTINEL} && cat ${PREDICATE_SENTINEL}" 2>/dev/null | grep -qE '^[1-9]'; then
              PREDICATE_REFUSED=1
              PREDICATE_POLL_COMPLETED=1
              break
            fi
            if inrun_ceiling_exceeded; then
              CEILING_EXCEEDED=1
              PREDICATE_POLL_COMPLETED=1
              break
            fi
            # BATCH-LIMIT CHECK (Phase 5), site 3 of 5 -- see site 1's own comment for the full
            # rationale (never breaks this poll; only the fired batch is stopped).
            if inrun_batch_limit_exceeded; then
              case " $STOPPED_BATCH_NUMS " in
                *" $BATCH_LIMIT_FIRED_NUM "*) : ;;
                *)
                  batch_stop "$BATCH_LIMIT_FIRED_NUM"
                  STOPPED_BATCH_NUMS="${STOPPED_BATCH_NUMS:+${STOPPED_BATCH_NUMS} }${BATCH_LIMIT_FIRED_NUM}"
                  ;;
              esac
            fi
            sleep 15
          done
          if [ "$PREDICATE_POLL_COMPLETED" -ne 1 ] && [ "$CEILING_EXCEEDED" -ne 1 ]; then
            PREDICATE_REFUSED=1
          fi
          if [ "$PREDICATE_REFUSED" -eq 1 ]; then
            echo "[FAIL] build: first-batch predicate '${FIRST_BATCH_PREDICATE}' (evaluated after batch ${PREDICATE_AFTER_BATCH}) did not pass -- see ${PREDICATE_LOG} on the remote -- refusing to provision the remaining batches" >&2
            runstate_record_predicate_refusal "$RUN_ID" "$FIRST_BATCH_PREDICATE" "$PREDICATE_AFTER_BATCH"
            RUN_FAILED=1; break
          fi
        fi

        # SECOND DISPATCH -- only reached when a predicate was declared and passed (BUILD_CMD_2
        # is empty on every other path: no predicate declared, or the single-invocation/no-split
        # batch path, so this block is a byte-identical no-op there). Polled on its own sentinel,
        # exactly like the first dispatch.
        if [ "$BUILD_REMOTE_FAILED" -ne 1 ] && [ "$CEILING_EXCEEDED" -ne 1 ] && [ -n "$BUILD_CMD_2" ]; then
          _remote_exec "$HOST_IP" "setsid nohup bash -c 'echo \$\$ > ${DISPATCH_PGID_PATH}; ${BUILD_CMD_2}; echo \$? > ${REMOTE_SENTINEL_2}' > ${REMOTE_LOG_2} 2>&1 < /dev/null &"
          deadline=$(( $(date +%s) + BUILD_DEADLINE_SECONDS ))
          BUILD_POLL_COMPLETED=0
          while [ "$(date +%s)" -lt "$deadline" ]; do
            if _remote_exec "$HOST_IP" "test -f ${REMOTE_SENTINEL_2} && cat ${REMOTE_SENTINEL_2}" 2>/dev/null | grep -q '^0$'; then
              BUILD_POLL_COMPLETED=1
              break
            fi
            if _remote_exec "$HOST_IP" "test -f ${REMOTE_SENTINEL_2} && cat ${REMOTE_SENTINEL_2}" 2>/dev/null | grep -qE '^[1-9]'; then
              echo "[FAIL] build: remote build (second dispatch, after the first-batch predicate) exited non-zero -- see ${REMOTE_LOG_2} on the remote" >&2
              BUILD_REMOTE_FAILED=1
              BUILD_POLL_COMPLETED=1
              break
            fi
            if inrun_ceiling_exceeded; then
              CEILING_EXCEEDED=1
              BUILD_POLL_COMPLETED=1
              break
            fi
            # BATCH-LIMIT CHECK (Phase 5), site 4 of 5 -- see site 1's own comment for the full
            # rationale (never breaks this poll; only the fired batch is stopped).
            if inrun_batch_limit_exceeded; then
              case " $STOPPED_BATCH_NUMS " in
                *" $BATCH_LIMIT_FIRED_NUM "*) : ;;
                *)
                  batch_stop "$BATCH_LIMIT_FIRED_NUM"
                  STOPPED_BATCH_NUMS="${STOPPED_BATCH_NUMS:+${STOPPED_BATCH_NUMS} }${BATCH_LIMIT_FIRED_NUM}"
                  ;;
              esac
            fi
            sleep 15
          done
          if [ "$BUILD_POLL_COMPLETED" -ne 1 ]; then
            echo "[FAIL] build: second-dispatch poll deadline of ${BUILD_DEADLINE_SECONDS}s expired -- the remote build was still running" >&2
            BUILD_REMOTE_FAILED=1
            BUILD_DEADLINE_EXPIRED=1
          fi
        fi
      fi

      # EVIDENCE CAPTURE -- unconditional, after the build step, on success as well as on
      # failure (never only at the verify-refusal site; see this plan's own Decisions record for
      # why the narrower site has no cost argument in its favour). NON-FATAL IN EVERY BRANCH: a
      # failed fetch, an unreachable host, or a missing remote file never changes RUN_FAILED or
      # the step's own outcome below -- a diagnostic that can fail a run is worse than no
      # diagnostic. Captures, via solver-offload-remote-probe.sh run through the SAME
      # _remote_exec seam real mode uses: the remote build log, the cache-env values, every
      # module's own *.trace (flat and path-preserving), and for every native dynlib its sha256
      # digest, Lake's own content hash and its link trace. The dynlib set is the union of the
      # members those traces name and the libraries present in the package build directories,
      # so it is captured whether or not a module's key names any dynlib (never hard-coded).
      echo "[INFO] build: capturing remote evidence (build log, cache env, module traces, native dynlib digests, Lake hashes and link traces) -- best effort, never fatal"
      if [ "$DRY_RUN" -eq 1 ]; then
        REMOTE_PROBE_SCRIPT="${SCRIPT_DIR}/lib/solver-offload-remote-probe.sh"
      else
        if _remote_copy_to "$HOST_IP" "${SCRIPT_DIR}/lib/solver-offload-remote-probe.sh" "/root/solver-offload-remote-probe.sh"; then
          REMOTE_PROBE_SCRIPT="/root/solver-offload-remote-probe.sh"
        else
          REMOTE_PROBE_SCRIPT=""
          echo "[WARN] build: could not copy the remote probe script to the remote host -- evidence capture skipped for this run (non-fatal)" >&2
        fi
      fi
      if [ -n "$REMOTE_PROBE_SCRIPT" ]; then
        if ! _remote_exec "$HOST_IP" "bash '${REMOTE_PROBE_SCRIPT}' '${REMOTE_REPO_DIR}' '${REMOTE_EVIDENCE_DIR}' '${REMOTE_LOG}'" >&2; then
          echo "[WARN] build: the remote evidence probe reported a non-zero exit (non-fatal -- the probe's own contract is best-effort and its exit status does not change this run's outcome)" >&2
        fi
        # The probe above (lib/solver-offload-remote-probe.sh) does not know about the
        # controls-regeneration and pin-gate logs BUILD_CMD writes beside it -- copy both into
        # the probe's own evidence directory, best effort, AFTER the probe has created it, so
        # they ride home in the same fetch below rather than being lost when this machine is
        # destroyed.
        _remote_exec "$HOST_IP" "cp /root/offload-controls-regen.log '${REMOTE_EVIDENCE_DIR}/controls-regen.log' 2>/dev/null; cp /root/offload-pins.log '${REMOTE_EVIDENCE_DIR}/pins.log' 2>/dev/null; cp ${REMOTE_FAILED_MODULES_FILE} '${REMOTE_EVIDENCE_DIR}/failed-modules.log' 2>/dev/null; true" >/dev/null 2>&1 || true
        # PER-BATCH MEASUREMENT EVIDENCE (this task's own Phase 3): copy each LIMITED batch's
        # own sample stream and measurement file home beside the probe's own evidence, best
        # effort, same as the controls-regen/pins/failed-modules copy just above. A batch that
        # declared neither limit key was never sampled at all (Phase 2/Phase 3's shared
        # per-batch trigger), so LIMITED_BATCH_NUMS names exactly the batches with files to
        # fetch -- empty on a batch list with no limit keys anywhere, making this loop a no-op.
        for _lb in $LIMITED_BATCH_NUMS; do
          _remote_exec "$HOST_IP" "cp /root/offload-batch-${_lb}-mem.log '${REMOTE_EVIDENCE_DIR}/batch-${_lb}-mem.log' 2>/dev/null; cp /root/offload-batch-${_lb}-measure.txt '${REMOTE_EVIDENCE_DIR}/batch-${_lb}-measure.txt' 2>/dev/null; true" >/dev/null 2>&1 || true
        done
        LOCAL_EVIDENCE_DIR="${SCRATCH_ROOT}/remote-evidence"
        if _remote_copy_from "$HOST_IP" "$REMOTE_EVIDENCE_DIR" "$LOCAL_EVIDENCE_DIR" >/dev/null 2>&1; then
          runstate_preserve_evidence "$RUN_ID" "remote-build-probe" "$LOCAL_EVIDENCE_DIR" || true
        else
          echo "[WARN] build: could not fetch the remote evidence directory home -- the remote build log, cache env, module traces and native dynlib digests, Lake hashes and link traces were not preserved for this run (non-fatal)" >&2
        fi
      fi
      # PER-BATCH RUN-RECORD OUTCOME (this task's own Phase 4): for each LIMITED batch, read its
      # own measurement file straight from the remote (not from the evidence fetch above, which
      # is itself best-effort and may have failed) and classify+record its outcome on the run
      # record's own batches[] array via runstate_record_batch_outcome. declared_limit_in_force
      # is always "1" here -- LIMITED_BATCH_NUMS names exactly the batches Phase 2 gave a
      # declared limit, which is the only thing runstate_classify_batch_result's own
      # stopped_at_limit/killed_by_kernel distinction depends on. An unlimited batch is never
      # classified or recorded at all: it was never sampled (Phase 2/3's shared trigger), so
      # there is no peak to report and no measurement to read. Best effort throughout -- a
      # batch whose measurement file could not be read (an early RUN_FAILED break before this
      # batch's own piece ever ran) is skipped with a [WARN], never a crash.
      for _lb in $LIMITED_BATCH_NUMS; do
        _lb_measure="$(_remote_exec "$HOST_IP" "cat /root/offload-batch-${_lb}-measure.txt 2>/dev/null" 2>/dev/null)"
        if [ -z "$_lb_measure" ]; then
          echo "[WARN] build: no measurement file readable for batch ${_lb} -- its outcome is not recorded on the run record (non-fatal)" >&2
          continue
        fi
        _lb_start="$(awk -F= '/^start_epoch=/{print $2}' <<<"$_lb_measure" | tail -1)"
        _lb_end="$(awk -F= '/^end_epoch=/{print $2}' <<<"$_lb_measure" | tail -1)"
        _lb_source="$(awk -F= '/^source=/{print $2}' <<<"$_lb_measure" | tail -1)"
        _lb_peak_mem="$(awk -F= '/^peak_mem_bytes=/{print $2}' <<<"$_lb_measure" | tail -1)"
        _lb_peak_swap="$(awk -F= '/^peak_swap_bytes=/{print $2}' <<<"$_lb_measure" | tail -1)"
        _lb_result="$(awk -F= '/^result=/{print $2}' <<<"$_lb_measure" | tail -1)"
        _lb_wall_s=0
        if [ -n "$_lb_start" ] && [ -n "$_lb_end" ] && [ "$_lb_start" -eq "$_lb_start" ] 2>/dev/null && [ "$_lb_end" -eq "$_lb_end" ] 2>/dev/null; then
          _lb_wall_s=$(( _lb_end - _lb_start ))
          [ "$_lb_wall_s" -lt 0 ] && _lb_wall_s=0
        fi
        # STOPPED_BATCH_NUMS (Phase 5) OVERRIDES the Result-based classifier for a batch the
        # DRIVER ITSELF stopped mid-poll: `systemctl stop`'s (or the fallback's SIGTERM's) own
        # effect on the unit's Result property is ambiguous -- it can read "success" on a clean
        # SIGTERM exit or "signal" on a less clean one -- and either reading would conflate this
        # batch with the "built"/"failed" outcomes rather than the deliberate stop it actually
        # was. The driver already KNOWS why this batch ended; it never needs to guess from
        # Result.
        case " $STOPPED_BATCH_NUMS " in
          *" $_lb "*) _lb_outcome="stopped_at_limit" ;;
          *) _lb_outcome="$(runstate_classify_batch_result 1 "$_lb_result")" ;;
        esac
        runstate_record_batch_outcome "$RUN_ID" "$_lb" "${LIMITED_BATCH_MODULES[$_lb]}" "$_lb_wall_s" "${_lb_peak_mem:-0}" "${_lb_peak_swap:-0}" "$_lb_outcome" "${_lb_source:-sampler-min}" || true
      done

      # BUILD_PARTIAL_FAILED -- distinct from BUILD_REMOTE_FAILED above: this is "one or more
      # --batch-list batches failed, but the keep-going chain reached `lake cache stage`
      # anyway", not "the whole remote invocation itself failed/timed out". Batch mode only,
      # best effort, never fatal on its own read, and deliberately skipped under DRY_RUN --
      # BUILD_CMD never actually executes there, so REMOTE_FAILED_MODULES_FILE is never
      # populated for a real reason and reading it would only ever report false-empty.
      if [ "$DRY_RUN" -eq 0 ] && [ -n "$BATCH_LIST_FILE" ]; then
        FAILED_MODULES_TEXT="$(_remote_exec "$HOST_IP" "cat ${REMOTE_FAILED_MODULES_FILE} 2>/dev/null" 2>/dev/null)"
        if [ -n "$FAILED_MODULES_TEXT" ]; then
          BUILD_PARTIAL_FAILED=1
        fi
      fi

      if [ "$CEILING_EXCEEDED" -eq 1 ]; then
        # CEILING SALVAGE: the in-run ceiling fired in one of the three poll loops above
        # (inrun_ceiling_exceeded already printed its own [FAIL] line naming the ceiling, the
        # elapsed billed hours, and the projected next-hour cost). ALWAYS salvages, like the
        # deadline-expiry arm below and never like a genuinely non-zero remote exit's
        # unconditional break -- the ceiling exists to stop the clock before the next billed
        # hour, not to throw away whatever this run already paid for.
        RUN_FAILED=1
        echo "[FAIL] build: in-run ceiling exceeded -- salvaging whatever already staged before the machine is destroyed" >&2
      fi
      if [ "$BUILD_REMOTE_FAILED" -eq 1 ]; then
        if [ "$BUILD_DEADLINE_EXPIRED" -eq 1 ]; then
          # DEADLINE SALVAGE (Phase 5, Decisions): no `break` here -- a poll-deadline expiry
          # never means the build is wrong, only that it is still running. Following the
          # BUILD_PARTIAL_FAILED precedent immediately below: the run still ends failed, but
          # falls through to runstate_mark and on into stage/return/unstage/verify so whatever
          # per-batch staging already banked (Phase 3) comes home before the EXIT trap destroys
          # the machine with everything it built. A genuinely non-zero remote exit (this flag
          # unset) keeps the unconditional break in the else arm below -- only the deadline-
          # expiry arm salvages.
          RUN_FAILED=1
          echo "[FAIL] build: poll deadline expired -- salvaging whatever already staged before the machine is destroyed" >&2
        else
          RUN_FAILED=1; break
        fi
      fi
      if [ "$BUILD_PARTIAL_FAILED" -eq 1 ]; then
        # No `break` here, unlike the BUILD_REMOTE_FAILED branch above: the run still ends
        # failed, but falls through to runstate_mark and on into stage/return/unstage/verify
        # so whatever built comes home instead of being discarded with the machine.
        RUN_FAILED=1
        echo "[FAIL] build: one or more --batch-list batches failed -- ${FAILED_MODULES_TEXT}" >&2
      fi
      runstate_mark "$RUN_ID" "build"
      ;;

    stage)
      # The guard MUST run on the REMOTE side itself (not a local inspection of a path that, in
      # real mode, does not exist on this machine) -- routed through the SAME _remote_exec seam
      # as every other remote operation, so dry-run (bash -c locally) and real mode (ssh) share
      # one code path. The guard library is copied to the remote once, alongside the repo.
      if [ "$DRY_RUN" -eq 1 ]; then
        REMOTE_GUARD_LIB="${SCRIPT_DIR}/lib/solver-offload-guard-lib.sh"
      else
        _remote_copy_to "$HOST_IP" "${SCRIPT_DIR}/lib/solver-offload-guard-lib.sh" "/root/solver-offload-guard-lib.sh"
        REMOTE_GUARD_LIB="/root/solver-offload-guard-lib.sh"
        REMOTE_CACHE_DIR="$(_remote_exec "$HOST_IP" "export PATH=\$HOME/.elan/bin:\$PATH && cd ${REMOTE_REPO_DIR} && elan run \$(tr -d '[:space:]' < lean-toolchain) lake env printenv LAKE_CACHE_DIR")"
      fi
      # guard_check_staging_dir derives package ownership from the REMOTE's own
      # just-populated cache bookkeeping -- this is the ONLY side of the transport where that
      # derivation is valid (see lib/solver-offload-guard-lib.sh's header for the live incident
      # that proved the local side cannot do the same for brand-new content). On success,
      # guard_write_verified_marker stamps a sha256 of the validated outputs.jsonl into the
      # staging directory so the "return" step's local check can verify CONTENT IDENTITY
      # (never re-derive ownership) after transfer.
      STAGE_CHECK_CMD="source '${REMOTE_GUARD_LIB}' && guard_check_staging_dir '${REMOTE_STAGING_DIR}' '${ROOT_PKG}' '${REMOTE_CACHE_DIR}' && guard_write_verified_marker '${REMOTE_STAGING_DIR}'"
      if ! _remote_exec "$HOST_IP" "$STAGE_CHECK_CMD"; then
        echo "[FAIL] stage: guard refused the REMOTE staging directory -- aborting before transfer" >&2
        RUN_FAILED=1; break
      fi
      runstate_mark "$RUN_ID" "stage"
      ;;

    return)
      _remote_copy_from "$HOST_IP" "$REMOTE_STAGING_DIR" "$STAGING_LOCAL"
      # The LOCAL side verifies CONTENT IDENTITY against the remote's already-passed check
      # (guard_check_verified_marker), never re-derives package ownership -- see
      # lib/solver-offload-guard-lib.sh's header for why that check cannot work here for
      # genuinely new content (confirmed live: it previously false-refused every single record
      # of a real, fully-legitimate root-package build).
      if ! guard_check_verified_marker "$STAGING_LOCAL"; then
        echo "[FAIL] return: guard refused the LOCAL copy after transfer -- aborting before unstage" >&2
        RUN_FAILED=1; break
      fi
      runstate_mark "$RUN_ID" "return"
      ;;

    unstage)
      if [ "$DRY_RUN" -eq 1 ]; then
        # Never run a real `lake cache unstage` against this machine's REAL toolchain cache
        # under dry-run -- the staged content is synthetic (no real .ltar archives exist), and
        # writing it into the real cache would pollute it with a fake entry for nothing. The
        # flock is still exercised, against a scratch lock file, so the locking behavior itself
        # is still under test.
        CACHE_DIR="${SCRATCH_ROOT}/fake-unstage-lock-dir"
        mkdir -p "$CACHE_DIR"
        LOCK_FILE="${CACHE_DIR}/.solver-offload-unstage.lock"
        (
          flock -w 300 9 || { echo "[FAIL] unstage: could not acquire lock within 300s" >&2; exit 1; }
          echo "[DRY-RUN] would run: lake cache unstage ${STAGING_LOCAL}"
        ) 9>"$LOCK_FILE"
        unstage_rc=$?
      else
        CACHE_DIR="$(toolchain_cache_dir "$REPO")"
        LOCK_FILE="${CACHE_DIR}/.solver-offload-unstage.lock"
        mkdir -p "$(dirname "$LOCK_FILE")" 2>/dev/null || true
        (
          flock -w 300 9 || { echo "[FAIL] unstage: could not acquire lock within 300s" >&2; exit 1; }
          toolchain_lake_cached "$REPO" cache unstage "$STAGING_LOCAL"
        ) 9>"$LOCK_FILE"
        unstage_rc=$?
      fi
      if [ "$unstage_rc" -ne 0 ]; then
        echo "[FAIL] unstage: lake cache unstage failed" >&2
        RUN_FAILED=1; break
      fi
      runstate_mark "$RUN_ID" "unstage"
      ;;

    verify)
      # THE REPLAY GATE. This is the step that makes "the cloud solved it" mean "the local side
      # does not solve it again". `lake build --no-build` runs NO jobs: it answers, before
      # anything starts, whether the target is already up-to-date. Exit 0 with "All targets
      # up-to-date (N jobs)." is the replay proof; a non-zero exit (measured: 3, with
      # "error: target is out-of-date and needs to be rebuilt" naming the module) means the
      # returned artifacts did not replay and this run is about to pay for the same solve twice.
      #
      # WHY PROSPECTIVE, NOT OBSERVED: a `ps` sample can only report that it did not happen to
      # see a solver, and cannot exclude a short one. `--no-build` answers the question before any
      # job is dispatched. The process census below is CORROBORATION on the real build that
      # follows, not the gate itself.
      #
      # WHY INSIDE THE UNSTAGE LOCK: LAKE_ARTIFACT_CACHE restores are non-atomic with no hash
      # check on read (lean4 #16924), so the gate reads the cache under the SAME exclusive lock
      # file the unstage step writes it under, never after that lock is released.
      #
      # SECOND, TRANSPORT-INDEPENDENT DISAGREEMENT SOURCE: a stale LOCAL generated directory
      # (left over from an earlier local run, never regenerated against the committed seeds
      # this run's `unstage` just restored artifacts for) can disagree with the just-unstaged
      # cache under the SAME filesystem-resolved-glob mechanism the "build" step's own comment
      # above explains for the remote side -- this is why the symmetric regeneration clause
      # below runs here too, not only on the remote.
      if [ "$DRY_RUN" -eq 1 ]; then
        # Dry-run exercises this step's control flow and its lock without invoking the real
        # toolchain -- the staged content under dry-run is synthetic (no real .ltar archives), so
        # a real `lake build --no-build` against it would report a genuine, meaningless failure.
        # Same shape as the unstage step's own dry-run branch: a scratch lock file, so the
        # locking behaviour itself stays under test.
        CACHE_DIR="${SCRATCH_ROOT}/fake-unstage-lock-dir"
        mkdir -p "$CACHE_DIR"
        LOCK_FILE="${CACHE_DIR}/.solver-offload-unstage.lock"
        (
          flock -w 300 9 || { echo "[FAIL] verify: could not acquire lock within 300s" >&2; exit 1; }
          echo "[DRY-RUN] would run: { [ -f \"\${REPO}/scripts/check-controls.sh\" ] && ( cd \"\$REPO\" && bash scripts/check-controls.sh --dry-run ) ; } (local existence-gated regeneration before the replay gate, mirroring the remote build step's own clause)"
          echo "[DRY-RUN] would run: lake build --no-build -o <scratch>/verify-gate-mappings.jsonl --package ${ROOT_PKG} ${TARGET_ARGS} (replay gate)"
          echo "[DRY-RUN] on a non-zero gate, would classify the gate's own failure list (refused replay / consumer dependency closure not built) and run toolchain_replay_refusal_diagnostic: per failing root-package module, the local-staleness comparison and the cross-machine comparison of the remote build's trace (read from the run record's 'remote-build-probe' evidence) against the local recompute"
          echo "[DRY-RUN] would run: { ! [ -f \"\${REPO}/scripts/check-pins.sh\" ] || ( cd \"\$REPO\" && bash scripts/check-pins.sh ) ; } (local existence-gated pin check after the replay gate, blocking on a non-zero exit)"
          echo "[DRY-RUN] would then sample for 'lean' and 'cvc5' processes descended from the real build's own pid, for the whole of it (census scoped to the build's own process tree via a /proc ppid-chain walk -- never machine-wide)"
        ) 9>"$LOCK_FILE"
        verify_rc=$?
        if [ "$verify_rc" -ne 0 ]; then
          echo "[FAIL] verify: dry-run gate branch failed" >&2
          RUN_FAILED=1; break
        fi
      else
        CACHE_DIR="$(toolchain_cache_dir "$REPO")"
        LOCK_FILE="${CACHE_DIR}/.solver-offload-unstage.lock"
        mkdir -p "$(dirname "$LOCK_FILE")" 2>/dev/null || true
        GATE_OUT_FILE="${SCRATCH_ROOT}/verify-gate.out"
        # `-o` is REQUIRED, not optional decoration: Lake refuses `--package` without it
        # ("error: `--package` requires `-o`", measured on Lake 5.0.0-src+eb6cafb / Lean 4.35.0).
        # Without it this gate would exit 1 on every real run and be misread as a refused replay
        # rather than an invalid invocation. The mappings file is written into THIS RUN's scratch
        # directory, never into the target repository -- the gate must leave the repo untouched.
        GATE_MAPPINGS="${SCRATCH_ROOT}/verify-gate-mappings.jsonl"
        # LOCAL REGENERATION, symmetric with the remote "build" step's own existence-gated
        # clause (see that step's comment for the full rationale): regenerate from the committed
        # seeds before this gate reads the just-unstaged cache, so a stale local generated
        # directory can never be the reason the gate disagrees with what the remote actually
        # built. `;`-terminated, never `&&`-chained, so a non-zero generator exit never blocks
        # the gate that follows it; its own output goes to a named log under this run's own
        # scratch root, never into the target repository.
        LOCAL_CONTROLS_REGEN_LOG="${SCRATCH_ROOT}/verify-controls-regen.log"
        (
          flock -w 300 9 || { echo "[FAIL] verify: could not acquire lock within 300s" >&2; exit 1; }
          { [ -f "${REPO}/scripts/check-controls.sh" ] && ( cd "$REPO" && bash scripts/check-controls.sh --dry-run ) > "$LOCAL_CONTROLS_REGEN_LOG" 2>&1 ; } ;
          toolchain_lake_cached "$REPO" build --no-build -o "$GATE_MAPPINGS" \
            --package "$ROOT_PKG" "${TARGETS[@]}" > "$GATE_OUT_FILE" 2>&1
        ) 9>"$LOCK_FILE"
        gate_rc=$?
        cat "$GATE_OUT_FILE" 2>/dev/null || true
        if [ "$gate_rc" -ne 0 ]; then
          # WHAT KIND OF NON-ZERO GATE THIS IS, read from the gate's own failure list before
          # anything is said about it. A list naming no module of this repository means the
          # gate stopped in the repository's own DEPENDENCY CLOSURE (a dependency package that
          # was never built here) and never evaluated a transported module -- that is a failed
          # step, but it is not a refused replay and must not be reported as one.
          GATE_FAILURE_CLASS="$(toolchain_gate_failure_class "$REPO" "$GATE_OUT_FILE" 2>/dev/null)"
          if [ "$GATE_FAILURE_CLASS" = "dependency-closure-not-built" ]; then
            echo "[FAIL] verify: the replay gate could NOT BE EVALUATED -- 'lake build --no-build -o <scratch>/verify-gate-mappings.jsonl --package ${ROOT_PKG} ${TARGET_ARGS}' exited ${gate_rc} inside this repository's own dependency closure, before reaching any module the remote returned. The consumer's dependency closure is not built here; this is NOT a refused replay and says nothing about the returned artifacts. The gate named:" >&2
            grep -E 'out-of-date|needs to be rebuilt|error' "$GATE_OUT_FILE" >&2 2>/dev/null || echo "  (no error line in the gate's output -- see ${GATE_OUT_FILE})" >&2
            echo "[FAIL] verify: build this repository's dependency closure locally, then re-run -- the returned artifacts are preserved in the run record. Do NOT weaken this gate to a warning: an unevaluated gate witnesses nothing." >&2
          else
            echo "[FAIL] verify: the replay gate REFUSED -- 'lake build --no-build -o <scratch>/verify-gate-mappings.jsonl --package ${ROOT_PKG} ${TARGET_ARGS}' exited ${gate_rc}, so the artifacts returned from the remote did NOT replay and this run would solve the same target again locally. The gate named:" >&2
            grep -E 'out-of-date|needs to be rebuilt|error' "$GATE_OUT_FILE" >&2 2>/dev/null || echo "  (no out-of-date line in the gate's output -- see ${GATE_OUT_FILE})" >&2
            echo "[FAIL] verify: this is a transport failure, not a warning -- a run that re-solves locally pays for the remote solve and then solves again. Do NOT weaken this gate to a warning; record the tree's state and the module named above." >&2
          fi
          # THE DIAGNOSTIC: Lake's own "target is out-of-date" message does not say which input
          # of a module's key disagrees, nor which two things disagree. One library entry point
          # prints the failure-list classification first, then, for each module of this
          # repository the gate's OWN failure list names (never assumed to be this invocation's
          # TARGET -- a refusal can name any module in the import closure): the LOCAL STALENESS
          # comparison (this machine's stored trace against its own recompute) and the
          # CROSS-MACHINE comparison (the remote build's captured trace against the local
          # recompute), each line labelled by which comparison it is.
          #
          # The remote traces are read from the DURABLE run record (the build step's
          # 'remote-build-probe' evidence), not from this invocation's scratch directory: the
          # verify step can run in a RESUMED invocation whose scratch directory is new. The
          # library prefers the probe's path-preserving traces and falls back to a flat copy
          # only when that copy itself names the module.
          #
          # Run under the SAME exclusive lock the gate holds, because obtaining a local
          # recompute for a module never built here re-runs the gate form and reads the cache.
          # BEST EFFORT: nothing below can change the verdict above, which already stands --
          # the diagnostic's own exit status is discarded, and the evidence preservation and
          # RUN_FAILED assignment that follow are reached on every path through it.
          REMOTE_PROBE_EVIDENCE=""
          if _probe_evidence_root="$(runstate_evidence_path "$RUN_ID" "remote-build-probe" 2>/dev/null)"; then
            REMOTE_PROBE_EVIDENCE="${_probe_evidence_root}/remote-evidence"
          else
            echo "[DIAGNOSTIC] verify: the run record holds no 'remote-build-probe' evidence -- the cross-machine comparison has no remote trace to read" >&2
          fi
          # The diagnostic's own output is also written beside the gate's, so it is preserved
          # into the run record with the rest of the refusal evidence below rather than living
          # only in this invocation's terminal output.
          GATE_DIAGNOSTIC_FILE="${SCRATCH_ROOT}/verify-gate-diagnostic.out"
          (
            flock -w 300 9 || { echo "[DIAGNOSTIC] verify: could not acquire the cache lock within 300s -- the per-module diagnostic was skipped (the gate's verdict above stands)" >&2; exit 0; }
            toolchain_replay_refusal_diagnostic "$REPO" "$GATE_OUT_FILE" "$REMOTE_PROBE_EVIDENCE" "$ROOT_PKG" "${TARGETS[@]}" 2>&1 \
              | tee "$GATE_DIAGNOSTIC_FILE" >&2
          ) 9>"$LOCK_FILE" || true
          # Preserve the gate's own diagnostic payload into the DURABLE run record before this
          # step's scratch directory (under `mktemp -d`) becomes unreachable. The returned
          # staging tree carries outputs.jsonl -- the artifact mapping whose `inputs` hash set
          # is what names the mismatching input -- and that mapping is the whole basis of any
          # later diagnosis. Best effort, never fatal: the gate's verdict above stands either
          # way, and a copy failure must not turn a diagnosed failure into an undiagnosed one.
          runstate_preserve_evidence "$RUN_ID" "verify-gate-failure" \
            "$GATE_OUT_FILE" "$GATE_MAPPINGS" "$STAGING_LOCAL" "$GATE_DIAGNOSTIC_FILE" || true
          RUN_FAILED=1; break
        fi
        echo "[PASS] verify: replay gate clean -- '${TARGET_ARGS}' is already up-to-date locally after unstage (no jobs to run)"

        # ADDITIVE PIN GATE, after the replay gate: the local developer's own dependency
        # closure (`.lake/packages`) is already real here (unlike the remote hop immediately
        # after a fresh clone), so this check is meaningful at this point. Existence-gated
        # (mirrors the remote "build" step's own pin-gate clause) and blocking on failure --
        # never only recorded and ignored, which is exactly what the pre-fix `;`-joined
        # regeneration clause did for this assertion on this hop.
        # Declared empty (not just existence-gated) so the three evidence-preservation call
        # sites further below -- reached whether or not check-pins.sh exists -- can reference it
        # safely under this script's `set -u`; `runstate_preserve_evidence`'s own contract skips
        # an empty argument, never erroring on it.
        LOCAL_PINS_LOG=""
        if [ -f "${REPO}/scripts/check-pins.sh" ]; then
          LOCAL_PINS_LOG="${SCRATCH_ROOT}/verify-pins.log"
          if ! ( cd "$REPO" && bash scripts/check-pins.sh ) > "$LOCAL_PINS_LOG" 2>&1; then
            echo "[FAIL] verify: check-pins.sh refused after the local replay gate -- see ${LOCAL_PINS_LOG}" >&2
            cat "$LOCAL_PINS_LOG" >&2 2>/dev/null || true
            runstate_preserve_evidence "$RUN_ID" "verify-pin-gate-failure" "$LOCAL_PINS_LOG" || true
            RUN_FAILED=1; break
          fi
          echo "[PASS] verify: check-pins.sh clean after the local replay gate"
        fi

        # CORROBORATION: run the real build and sample for solver processes for the whole of it.
        # After a clean gate this build has no jobs to run, so ANY `lean` or `cvc5` process
        # observed here is a solve the gate did not predict -- which fails the run with the
        # sampled name.
        #
        # pgrep -x (EXACT process-name match), deliberately NOT pgrep -f: a full-command-line
        # match would hit this sampler's own command line and the `elan run ... lake build`
        # invocation itself, reporting a false positive on every single run. Writer liveness is
        # `kill -0` on the captured PID, per context/patterns/bounded-build-waiter.md -- never
        # `ps | grep` and never `pgrep -f`.
        #
        # SCOPED TO THE BUILD'S OWN PROCESS TREE: a bare `pgrep -x` match is name-only and hits
        # ANY process of that name anywhere on the machine, even though `$_build_pid` is already
        # in scope here -- a Lean language server alive in another session (e.g. under
        # lean-lsp-mcp) would otherwise be reported as a local re-solve and fail a run whose
        # replay gate already passed. `census_descendant_hits` (lib/solver-offload-census-lib.sh)
        # walks each candidate's `/proc/<pid>/stat` ppid chain and counts a hit only when it
        # chains up to `$_build_pid` -- see that library's own header for the ppid-chain walk's
        # one known blind spot (a descendant that re-parents to init escapes it) and why it was
        # taken over a cgroup v2 scope anyway.
        BUILD_LOG="${SCRATCH_ROOT}/verify-realbuild.log"
        CENSUS_FILE="${SCRATCH_ROOT}/verify-census-hits"
        rm -f "$CENSUS_FILE"
        (
          flock -w 300 9 || { echo "[FAIL] verify: could not acquire lock for the corroborating build within 300s" >&2; exit 1; }
          toolchain_lake_cached "$REPO" build -o "${SCRATCH_ROOT}/verify-build-mappings.jsonl" \
            --package "$ROOT_PKG" "${TARGETS[@]}" > "$BUILD_LOG" 2>&1 &
          _build_pid=$!
          while kill -0 "$_build_pid" 2>/dev/null; do
            census_descendant_hits "$_build_pid" lean cvc5 >> "$CENSUS_FILE"
            sleep 1
          done
          wait "$_build_pid"
        ) 9>"$LOCK_FILE"
        build_rc=$?
        CENSUS_HITS=""
        if [ -f "$CENSUS_FILE" ]; then
          # Each line is "<name> pid=<pid> ppid=<parent> cmdline=<cmdline>" -- the short name list
          # for the [FAIL] message below is field 1, deduplicated; the full per-hit detail
          # (pid/parent/cmdline) survives in $CENSUS_FILE itself for the run record.
          CENSUS_HITS="$(awk '{print $1}' "$CENSUS_FILE" | sort -u | tr '\n' ' ')"
        fi
        if [ "$build_rc" -ne 0 ]; then
          echo "[FAIL] verify: the corroborating real build exited ${build_rc} even though the gate was clean -- see ${BUILD_LOG}" >&2
          # Preserve this failure's evidence into the durable run record before this step's
          # scratch directory (under `mktemp -d`) becomes unreachable -- best effort, never
          # fatal: the verdict above stands either way.
          runstate_preserve_evidence "$RUN_ID" "verify-corroborating-build-failure" \
            "$GATE_OUT_FILE" "$GATE_MAPPINGS" "$LOCAL_PINS_LOG" "$BUILD_LOG" "$CENSUS_FILE" || true
          RUN_FAILED=1; break
        fi
        if [ -n "$CENSUS_HITS" ]; then
          echo "[FAIL] verify: process census observed a LOCAL SOLVER (descendant of this build's own process tree) running during a build the gate said had no jobs: ${CENSUS_HITS}-- the cloud already solved this target and the local side solved it again. This is the exact double payment the transport exists to prevent. Per-hit pid/parent/cmdline detail: see ${CENSUS_FILE}" >&2
          # Preserve this failure's evidence into the durable run record -- best effort, never
          # fatal.
          runstate_preserve_evidence "$RUN_ID" "verify-census-hit" \
            "$GATE_OUT_FILE" "$GATE_MAPPINGS" "$LOCAL_PINS_LOG" "$BUILD_LOG" "$CENSUS_FILE" || true
          RUN_FAILED=1; break
        fi
        echo "[PASS] verify: process census clean -- no 'lean' and no 'cvc5' process descended from this build's own process tree was observed for the whole of the local build"
        # A PASSING verify step previously preserved nothing into the run record but the
        # `verify` mark itself -- this gate output, the gate mappings, the pin log, the
        # corroborating build log, and the census result all lived only in this invocation's
        # `mktemp -d` scratch directory and were lost once it was torn down, so a successful
        # witness left no gate output behind it. Preserve them under a label distinct from both
        # failure labels above and from the gate-refusal/pin-refusal labels, so a reader of
        # run.json's evidence[] array can tell a pass from each failure. Best effort, never
        # fatal: this runs before runstate_mark below, but nothing here can change the verdict
        # already reached.
        runstate_preserve_evidence "$RUN_ID" "verify-pass" \
          "$GATE_OUT_FILE" "$GATE_MAPPINGS" "$LOCAL_PINS_LOG" "$BUILD_LOG" "$CENSUS_FILE" || true
      fi
      runstate_mark "$RUN_ID" "verify"
      ;;

    destroy)
      # Handled by the EXIT trap (do_destroy) so it ALSO fires on any earlier break/failure --
      # calling it explicitly here too makes the ordinary-success path's destroy visible in the
      # step loop's own output rather than only in the trap's.
      do_destroy
      ;;
  esac
done

if [ "$RUN_FAILED" -eq 1 ]; then
  exit 1
fi
exit 0
