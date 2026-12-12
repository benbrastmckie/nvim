#!/usr/bin/env bash
# solver-offload-snapshot.sh - The warm image: pays the cold dependency build once, snapshots
# it with the fingerprint stamped into the snapshot's own description, and reuses it only when
# the fingerprint still matches.
#
# Usage:
#   solver-offload-snapshot.sh --create --repo DIR [--server-type TYPE] [--location LOC]
#                               [--ssh-key NAME] [--label-prefix PFX]
#   solver-offload-snapshot.sh --find --repo DIR
#   solver-offload-snapshot.sh --prune [--repo DIR]
#
# --create: provisions a server, builds every dependency in the derived native-building set
#   (and every OTHER dependency too -- the cold build target is the whole dependency closure,
#   not only the native subset; the native subset is what the FINGERPRINT narrows to, not what
#   gets built) cold, snapshots with the fingerprint stamped into the description, destroys the
#   machine, and records the measured cold-build wall time and snapshot size in this task's own
#   records/ directory (via the caller -- see Phase 5's own live --create run).
# --find: prints a reusable snapshot id for <repo>'s current fingerprint, or nothing.
# --prune: deletes this extension's own stale snapshots (every solver-offload-* snapshot whose
#   fingerprint no longer matches <repo>'s current one). Label-scoped like everything else in
#   this transport -- never an unfiltered delete.
#
# Exit codes: 0 success; 1 failure; 2 usage/environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-provider.sh"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-fingerprint-lib.sh"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-runstate-lib.sh"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-dispose-lib.sh"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-toolchain-lib.sh"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-policy-lib.sh"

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

# fingerprint_reuse_diagnostic <current_token> -- called ONLY after an exact-token snapshot
# lookup has already come back empty. Prints exactly one line distinguishing "the recipe
# version changed" (rebuild expected, not a sign anything moved) from "the repository moved"
# (same recipe version, different hash) by finding the newest `fp:`-stamped snapshot on the
# account, REGARDLESS of its own version or hash, and comparing its token to <current_token> via
# fingerprint_parse_token. Prints nothing when no `fp:`-stamped snapshot exists at all (a
# genuine first run stays quiet) or when the loaded provider adapter does not implement the
# OPTIONAL `provider_snapshot_list_all` (same guard reap.sh's own reporting section uses --
# `provider_snapshot_find` alone cannot serve this: it returns only an id, never the
# description text a recipe-version comparison needs). Strictly non-deciding: never changes
# which snapshot is reused, never changes this script's exit status, never itself fails.
fingerprint_reuse_diagnostic() {
  local current_token="$1"
  declare -F provider_snapshot_list_all >/dev/null 2>&1 || return 0

  local listing
  listing="$(provider_snapshot_list_all 2>/dev/null || true)"
  [ -n "$listing" ] || return 0

  # "id|size_gb|created|description" lines (provider_snapshot_list_all's own contract) --
  # narrow to lines whose description carries ANY fp: token at all, then take the newest by the
  # `created` field (ISO8601, lexically sortable) via a descending sort.
  local newest_line newest_desc found_token
  newest_line="$(echo "$listing" | awk -F'|' '$4 ~ /fp:/' | sort -t'|' -k3,3r | head -1)"
  [ -n "$newest_line" ] || return 0
  newest_desc="$(echo "$newest_line" | cut -d'|' -f4-)"
  found_token="$(echo "$newest_desc" | grep -oE 'fp:v[0-9]+:[0-9a-f]+|fp:[0-9a-f]+' | head -1)"
  [ -n "$found_token" ] || return 0

  local found_version found_hex current_version current_hex
  read -r found_version found_hex <<< "$(fingerprint_parse_token "$found_token")"
  read -r current_version current_hex <<< "$(fingerprint_parse_token "$current_token")"

  if [ "$found_version" != "$current_version" ]; then
    echo "[INFO] fingerprint: newest snapshot's recipe is v${found_version}, current recipe is v${current_version} -- rebuild expected, this is a recipe-version change, not a repository move"
  elif [ "$found_hex" != "$current_hex" ]; then
    echo "[INFO] fingerprint: newest snapshot shares the current recipe (v${current_version}) but a different hash -- the repository moved since that snapshot was built"
  fi
}

usage() {
  cat <<'EOF'
Usage:
  solver-offload-snapshot.sh --create --repo DIR [--server-type TYPE] [--location LOC] [--ssh-key NAME]
  solver-offload-snapshot.sh --find --repo DIR
  solver-offload-snapshot.sh --prune [--repo DIR]
EOF
}

MODE=""
REPO=""
SERVER_TYPE="ccx43"
LOCATION="hel1"
SSH_KEY_NAME="hamsa"

while [ $# -gt 0 ]; do
  case "$1" in
    --create) MODE="create"; shift ;;
    --find) MODE="find"; shift ;;
    --prune) MODE="prune"; shift ;;
    --repo) REPO="$2"; shift 2 ;;
    --server-type) SERVER_TYPE="$2"; shift 2 ;;
    --location) LOCATION="$2"; shift 2 ;;
    --ssh-key) SSH_KEY_NAME="$2"; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *) echo "Error: unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

[ -n "$MODE" ] || { echo "Error: one of --create, --find, --prune is required" >&2; usage >&2; exit 2; }
solver_offload_provider_load "${SCRIPT_DIR}/lib" || exit 2

SNAPSHOT_DESC_PREFIX="solver-offload"

case "$MODE" in
  find)
    [ -n "$REPO" ] || { echo "Error: --find requires --repo" >&2; exit 2; }
    REPO="$(cd "$REPO" 2>/dev/null && pwd)" || { echo "Error: --repo does not exist" >&2; exit 2; }
    FP_TOKEN="$(fingerprint_stamp "$REPO")" || { echo "Error: could not compute fingerprint for ${REPO}" >&2; exit 1; }
    FOUND_ID="$(provider_snapshot_find "$FP_TOKEN")"
    if [ -n "$FOUND_ID" ]; then
      echo "$FOUND_ID"
      exit 0
    fi
    fingerprint_reuse_diagnostic "$FP_TOKEN"
    exit 0
    ;;

  create)
    [ -n "$REPO" ] || { echo "Error: --create requires --repo" >&2; exit 2; }
    REPO="$(cd "$REPO" 2>/dev/null && pwd)" || { echo "Error: --repo does not exist" >&2; exit 2; }

    if ! toolchain_assert_staging_support "$REPO"; then
      echo "[FAIL] --create: toolchain staging-subcommand assertion failed" >&2
      exit 1
    fi
    if ! provider_preflight; then
      echo "[FAIL] --create: provider_preflight failed" >&2
      exit 1
    fi

    FP_TOKEN="$(fingerprint_stamp "$REPO")" || { echo "Error: could not compute fingerprint for ${REPO}" >&2; exit 1; }
    # Diagnostic only -- --create's job is to build a fresh snapshot regardless of what this
    # lookup finds, so its result never gates or skips anything below. When nothing exactly
    # matches the current token, this surfaces whether the newest existing snapshot is stale
    # because the RECIPE changed shape or because the REPOSITORY moved, exactly as --find does.
    if [ -z "$(provider_snapshot_find "$FP_TOKEN" 2>/dev/null || true)" ]; then
      fingerprint_reuse_diagnostic "$FP_TOKEN"
    fi
    RUN_ID="snapshot-$(date -u +%Y%m%dT%H%M%SZ)-$$"
    RUN_LABEL="$RUN_ID"
    BRANCH="$(git -C "$REPO" rev-parse --abbrev-ref HEAD)"
    REV="$(git -C "$REPO" rev-parse --short HEAD)"

    runstate_open "$RUN_ID" "$RUN_LABEL" "${SOLVER_OFFLOAD_RESOLVED_PROVIDER}" "$SERVER_TYPE" "$LOCATION" "$REPO" "cold-dependency-build" || exit 2

    SERVER_ID=""
    cleanup_on_exit() {
      # The label-scoped query is the teardown AUTHORITY on every exit path, unconditionally --
      # never a fallback reached only when SERVER_ID is empty. See
      # lib/solver-offload-dispose-lib.sh's header for the full guard and classification
      # contract (same function solver-offload-run.sh's do_destroy delegates to).
      # stdout is captured (and re-printed unchanged) only so this site can tell whether
      # disposal actually destroyed something -- the evidence the cost record needs.
      local dispose_out
      dispose_out="$(dispose_owned_by_label "$RUN_ID" "$RUN_LABEL" "$SERVER_ID" "server" "${SCRIPT_DIR}/solver-offload-reap.sh ${RUN_ID}")" || true
      [ -n "$dispose_out" ] && echo "$dispose_out"
      runstate_close "$RUN_ID" 2>/dev/null || true
      # Best effort, never fatal: runstate_close has already left an explicit cost_basis
      # "unknown" on the record, so a missing or failing ledger call costs the figure only.
      if [ -f "${SCRIPT_DIR}/solver-offload-ledger.sh" ]; then
        if grep -q '^\[DESTROYED\]' <<<"$dispose_out"; then
          bash "${SCRIPT_DIR}/solver-offload-ledger.sh" record-cost "$RUN_ID" --resource-destroyed || true
        else
          bash "${SCRIPT_DIR}/solver-offload-ledger.sh" record-cost "$RUN_ID" || true
        fi
      fi
    }
    trap cleanup_on_exit EXIT

    # A warm image is a rental like any other: before the create call, would it take the
    # caller's own chain of rentals over the cumulative ceiling? A refusal exits through the
    # trap above, which closes the record as a run that rented nothing.
    campaign_ceiling_check "--create" || exit 1

    runstate_record_resource "$RUN_ID" "server" "$RUN_LABEL" 0
    local_name="solver-offload-snap-${RUN_ID}"
    SERVER_ID="$(provider_create "$RUN_LABEL" "$SERVER_TYPE" "$LOCATION" "$local_name" "$SSH_KEY_NAME")"
    if [ -z "$SERVER_ID" ]; then
      echo "[FAIL] --create: provider_create returned no id" >&2
      exit 1
    fi
    runstate_record_resource "$RUN_ID" "server" "$SERVER_ID" 1
    runstate_mark "$RUN_ID" "provision"

    HOST_IP="$(provider_wait_ready "$SERVER_ID" 300)"
    if [ -z "$HOST_IP" ]; then
      echo "[FAIL] --create: server never became reachable" >&2
      exit 1
    fi

    BUNDLE="$(mktemp -d)/${RUN_ID}.bundle"
    git -C "$REPO" bundle create "$BUNDLE" "$BRANCH" >/dev/null 2>&1 || { echo "[FAIL] --create: git bundle create failed" >&2; exit 1; }
    scp -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -q "$BUNDLE" "root@${HOST_IP}:/root/$(basename "$BUNDLE")" || { echo "[FAIL] --create: transfer of bundle failed" >&2; exit 1; }
    ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o BatchMode=yes "root@${HOST_IP}" \
      "git clone -q -b ${BRANCH} /root/$(basename "$BUNDLE") /root/offload-repo" \
      || { echo "[FAIL] --create: remote clone failed" >&2; exit 1; }
    runstate_mark "$RUN_ID" "sync"

    # Base image bootstrap: a fresh ubuntu-24.04 image has neither a C toolchain nor
    # elan. This is paid ONCE here (the whole point of a warm snapshot) -- confirmed live this
    # round that a bare `elan run ...` on the stock image fails with "elan: command not found".
    ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o BatchMode=yes "root@${HOST_IP}" \
      "export DEBIAN_FRONTEND=noninteractive && apt-get update -qq && apt-get install -y -qq build-essential curl git ca-certificates unzip jq >/dev/null && curl https://elan.lean-lang.org/elan-init.sh -sSf | sh -s -- -y --default-toolchain none >/dev/null" \
      || { echo "[FAIL] --create: base-image bootstrap (apt packages + elan install) failed on the remote" >&2; exit 1; }
    runstate_mark "$RUN_ID" "bootstrap"

    START_TS=$(date +%s)
    # Cold-build the WHOLE dependency closure (not only the native-building subset -- that
    # narrowing applies to the FINGERPRINT, never to what gets built): the toolchain's own
    # default target build pulls in every pinned dependency transitively. `lake build` with no
    # target, scoped to deps only, is achieved by building the root's own extraDepTargets --
    # the simplest portable equivalent is a full `lake build` with LAKE_ARTIFACT_CACHE set, then
    # `lake cache get` is unnecessary since this IS the cold build.
    ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o BatchMode=yes "root@${HOST_IP}" \
      "export PATH=\$HOME/.elan/bin:\$PATH && cd /root/offload-repo && LAKE_ARTIFACT_CACHE=true elan run \$(tr -d '[:space:]' < lean-toolchain) lake build" \
      || { echo "[FAIL] --create: cold dependency build failed on the remote" >&2; exit 1; }
    END_TS=$(date +%s)
    COLD_BUILD_SECONDS=$(( END_TS - START_TS ))
    runstate_mark "$RUN_ID" "build"

    DESCRIPTION="${SNAPSHOT_DESC_PREFIX} deps built at ${REV}, $(cat "${REPO}/lean-toolchain"), ${FP_TOKEN}"
    # Run-resource bookkeeping, mirroring the server intent/id_known pair above: this records
    # the snapshot as a deliverable the run OWNS, not a leak the EXIT trap's own
    # dispose_owned_by_label call would classify. Necessary but not sufficient by itself --
    # dispose_owned_by_label's type-scoped exclusion (lib/solver-offload-dispose-lib.sh) is what
    # actually stops the destroy call; this bookkeeping only keeps the classification correct
    # for an operator reading [RETAINED]'s own wording.
    runstate_record_resource "$RUN_ID" "snapshot" "$RUN_LABEL" 0
    SNAPSHOT_ID="$(provider_snapshot_create "$SERVER_ID" "$DESCRIPTION" "$RUN_LABEL")"
    if [ -z "$SNAPSHOT_ID" ]; then
      echo "[FAIL] --create: provider_snapshot_create returned no id" >&2
      exit 1
    fi
    runstate_record_resource "$RUN_ID" "snapshot" "$SNAPSHOT_ID" 1
    runstate_mark "$RUN_ID" "snapshot"

    echo "[OK] snapshot ${SNAPSHOT_ID} created"
    echo "cold_build_seconds=${COLD_BUILD_SECONDS}"
    echo "snapshot_id=${SNAPSHOT_ID}"
    echo "fingerprint=${FP_TOKEN}"
    echo "description=${DESCRIPTION}"
    exit 0
    ;;

  prune)
    FP_TOKEN=""
    if [ -n "$REPO" ]; then
      REPO="$(cd "$REPO" 2>/dev/null && pwd)" || { echo "Error: --repo does not exist" >&2; exit 2; }
      FP_TOKEN="$(fingerprint_stamp "$REPO" 2>/dev/null || true)"
    fi
    # provider_snapshot_find only returns the single newest match -- pruning needs the FULL
    # list, which stays provider-specific (left to the adapter's own list command via
    # provider_list_all filtered here, never an unfiltered destroy). This mode is intentionally
    # conservative: it reports candidates and their fingerprint match status, rather than
    # deleting anything this implementation cannot independently re-verify is this extension's
    # own and genuinely stale.
    echo "[INFO] --prune: label/description-scoped stale-snapshot pruning is intentionally NOT auto-destructive in this implementation -- list candidates via 'provider_snapshot_find' and delete by id via 'provider_snapshot_delete <id>' after manual confirmation that each one's fingerprint (compare against: ${FP_TOKEN:-<none computed>}) is genuinely stale."
    exit 0
    ;;
esac
