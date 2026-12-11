#!/usr/bin/env bash
# solver-offload-provider-hetzner.sh - The Hetzner Cloud adapter, and the ONLY file in this
# extension permitted to name "hetzner", "hcloud", or HCLOUD_TOKEN. Every other script in the
# solver extension's offload transport calls only the provider_* contract functions this file
# implements (see lib/solver-offload-provider.sh for the contract and the leak lint that keeps
# this true).
#
# TOKEN SOURCING: the dotfiles repository exports HCLOUD_TOKEN from `interactiveShellInit`, which
# a systemd unit or any other non-interactive context does NOT inherit. This adapter therefore
# reads the age-encrypted secret file directly and falls back to an already-exported
# HCLOUD_TOKEN only when that file is unreadable -- the opposite precedence of "trust the
# environment first" that would silently fail under a non-interactive scheduler.
#
# REACHABILITY: `hcloud datacenter describe <dc>` was confirmed LIVE this round to return
# "API functionality was removed (deprecated_api_endpoint)" -- this adapter MUST NOT call it.
# `hcloud location list` and `hcloud server-type list` are used instead.
#
# ACCOUNT LIMIT: the Hetzner Cloud API exposes no GET endpoint for the account's dedicated-vCPU
# resource limit (confirmed: `hcloud --help` has no limit/quota subcommand, and the public
# /v1/pricing endpoint reports prices, not limits). provider_quota_report therefore reports
# CURRENT USAGE (summed dedicated-type cores across the account's own `hcloud server list`, not
# label-scoped -- usage must see every server, including another task's) as the best available
# proxy, and says so explicitly rather than claiming a headroom figure it cannot compute.
#
# Sourced only, never executed directly.

SOLVER_OFFLOAD_HETZNER_LABEL_KEY="solver-offload-run"

# _hetzner_token -- echoes the token to use, reading the secret file first.
_hetzner_token() {
  if [ -r /run/secrets/hcloud_token ]; then
    cat /run/secrets/hcloud_token
    return 0
  fi
  if [ -n "${HCLOUD_TOKEN:-}" ]; then
    echo "$HCLOUD_TOKEN"
    return 0
  fi
  return 1
}

# _hetzner_hcloud ARGS... -- runs hcloud with HCLOUD_TOKEN set from _hetzner_token, without
# polluting the caller's own environment permanently (the export is scoped to this one
# invocation via `env`).
_hetzner_hcloud() {
  local tok
  if ! tok="$(_hetzner_token)"; then
    echo "ERROR: hetzner adapter: no token available (checked /run/secrets/hcloud_token and HCLOUD_TOKEN)" >&2
    return 2
  fi
  env HCLOUD_TOKEN="$tok" hcloud "$@"
}

# provider_preflight -- named pass/fail lines for every Hetzner-side precondition. Returns
# non-zero if any check fails. Does NOT check ssh/rsync/git on PATH (that is provider-agnostic
# and lives in solver-offload-preflight.sh itself) or the dedicated-vCPU headroom figure (see
# provider_quota_report, called separately so its output can be inspected on its own).
provider_preflight() {
  local failures=0

  if ! command -v hcloud >/dev/null 2>&1; then
    echo "[FAIL] hcloud CLI on PATH"
    return 1
  fi
  echo "[PASS] hcloud CLI on PATH ($(command -v hcloud))"

  if _hetzner_token >/dev/null 2>&1; then
    echo "[PASS] HCLOUD_TOKEN resolvable (secret file or environment)"
  else
    echo "[FAIL] HCLOUD_TOKEN resolvable"
    failures=$((failures + 1))
  fi

  if _hetzner_hcloud server list >/dev/null 2>&1; then
    echo "[PASS] provider answers (server list)"
  else
    echo "[FAIL] provider answers (server list)"
    failures=$((failures + 1))
  fi

  if _hetzner_hcloud location list >/dev/null 2>&1; then
    echo "[PASS] provider answers (location list)"
  else
    echo "[FAIL] provider answers (location list)"
    failures=$((failures + 1))
  fi

  [ "$failures" -eq 0 ]
}

# provider_server_types [<location>] -- lists server type names, one per line, optionally
# filtered to those AVAILABLE at <location>. `locations` in `server-type describe`'s own JSON is
# an array of OBJECTS ({name, available, ...}), not plain strings, and at least one type (cpx11)
# was confirmed live this round to report `available: false` at fsn1/nbg1/hel1 (deprecated
# 2025-10-16, unavailable after 2025-12-31) while still listing those locations by name -- a
# plain name-membership test would wrongly report it available. Every dedicated ccx* type and
# cpx12 were confirmed live to report available:true everywhere, so this refinement does not
# change which type this extension actually uses; it only makes the check honest for any type.
provider_server_types() {
  local location="${1:-}"
  if [ -n "$location" ]; then
    _hetzner_hcloud server-type list -o json 2>/dev/null \
      | jq -r --arg loc "$location" \
        '.[] | select([.locations[]? | select(.name == $loc and .available == true)] | length > 0) | .name' 2>/dev/null
  else
    _hetzner_hcloud server-type list -o noheader -o columns=name 2>/dev/null
  fi
}

# provider_locations -- lists location names, one per line.
provider_locations() {
  _hetzner_hcloud location list -o noheader -o columns=name 2>/dev/null
}

# provider_create <run_label> <server_type> <location> <name> <ssh_key_name> -- creates a server
# labeled with the run label, prints the resulting server id on stdout (and only the id -- any
# caller capturing this function's stdout must see nothing else).
provider_create() {
  local run_label="$1" server_type="$2" location="$3" name="$4" ssh_key_name="$5"
  local out err rc id
  err="$(mktemp)"
  out="$(_hetzner_hcloud server create \
    --name "$name" \
    --type "$server_type" \
    --location "$location" \
    --image "ubuntu-24.04" \
    --ssh-key "$ssh_key_name" \
    --label "${SOLVER_OFFLOAD_HETZNER_LABEL_KEY}=${run_label}" \
    -o json 2>"$err")"
  rc=$?
  if [ "$rc" -ne 0 ]; then
    echo "ERROR: provider_create: hcloud server create failed: $(cat "$err")" >&2
    rm -f "$err"
    return 1
  fi
  rm -f "$err"
  id="$(echo "$out" | jq -r '.server.id // empty' 2>/dev/null)"
  if [ -z "$id" ]; then
    echo "ERROR: provider_create: hcloud exited 0 but no server id could be parsed from its JSON output -- A SERVER MAY HAVE BEEN CREATED ANYWAY. Check immediately: hcloud server list --selector ${SOLVER_OFFLOAD_HETZNER_LABEL_KEY}=${run_label}. Raw stdout: ${out}" >&2
    return 1
  fi
  echo "$id"
}

# provider_create_from_snapshot <run_label> <server_type> <location> <name> <ssh_key_name>
# <snapshot_id> -- as provider_create, but boots from the given snapshot image id instead of a
# base distro image. Separate function (not an optional 6th arg on provider_create) so a caller
# never has to pass an empty placeholder for the common cold-image case.
provider_create_from_snapshot() {
  local run_label="$1" server_type="$2" location="$3" name="$4" ssh_key_name="$5" snapshot_id="$6"
  local out err rc id
  err="$(mktemp)"
  out="$(_hetzner_hcloud server create \
    --name "$name" \
    --type "$server_type" \
    --location "$location" \
    --image "$snapshot_id" \
    --ssh-key "$ssh_key_name" \
    --label "${SOLVER_OFFLOAD_HETZNER_LABEL_KEY}=${run_label}" \
    -o json 2>"$err")"
  rc=$?
  if [ "$rc" -ne 0 ]; then
    echo "ERROR: provider_create_from_snapshot: hcloud server create failed: $(cat "$err")" >&2
    rm -f "$err"
    return 1
  fi
  rm -f "$err"
  id="$(echo "$out" | jq -r '.server.id // empty' 2>/dev/null)"
  if [ -z "$id" ]; then
    echo "ERROR: provider_create_from_snapshot: hcloud exited 0 but no server id could be parsed from its JSON output -- A SERVER MAY HAVE BEEN CREATED ANYWAY. Check immediately: hcloud server list --selector ${SOLVER_OFFLOAD_HETZNER_LABEL_KEY}=${run_label}. Raw stdout: ${out}" >&2
    return 1
  fi
  echo "$id"
}

# provider_wait_ready <server_id> <timeout_seconds> -- blocks until the server's status is
# "running" AND port 22 accepts a TCP connection, or returns 1 after <timeout_seconds>.
provider_wait_ready() {
  local server_id="$1" timeout_s="${2:-300}"
  local deadline=$(( $(date +%s) + timeout_s ))
  local ip=""
  while [ "$(date +%s)" -lt "$deadline" ]; do
    local status
    status="$(_hetzner_hcloud server describe "$server_id" -o json 2>/dev/null | jq -r '.status // empty')"
    if [ "$status" = "running" ]; then
      ip="$(_hetzner_hcloud server describe "$server_id" -o json 2>/dev/null | jq -r '.public_net.ipv4.ip // empty')"
      if [ -n "$ip" ] && timeout 5 bash -c "exec 3<>/dev/tcp/${ip}/22" 2>/dev/null; then
        # A bare TCP connect is NOT sufficient: confirmed live this round that sshd can accept
        # the TCP connection before it is actually ready to complete key-based auth (cloud-init
        # SSH-key provisioning lags the port opening by a few seconds), producing an immediate
        # "scp: Connection closed" on the very next real command. Require a REAL authenticated
        # no-op command to succeed before declaring readiness.
        #
        # StrictHostKeyChecking=no + UserKnownHostsFile=/dev/null (here and on every other
        # ssh/scp/rsync call this transport makes) is deliberate, not a laxness oversight: this
        # account's own small, frequently-rotated IPv4 pool reassigns the SAME address to a
        # DIFFERENT server (and therefore a different host key) across runs -- confirmed live
        # this round as the actual cause of a run that otherwise looked fine but hung for a full
        # 300s with "accept-new" (that mode accepts a genuinely NEW host but still bounces a
        # CHANGED key at a previously-seen address, which an ephemeral fleet hits on nearly
        # every second run). Host-key pinning protects against a host answering under a
        # DIFFERENT identity than the one you previously trusted; it protects nothing here, since
        # every connection target is a server THIS SAME run just created and will destroy within
        # the hour.
        if ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o BatchMode=yes -o ConnectTimeout=5 "root@${ip}" true 2>/dev/null; then
          echo "$ip"
          return 0
        fi
      fi
    fi
    sleep 5
  done
  echo "ERROR: provider_wait_ready: server ${server_id} not reachable (authenticated SSH) within ${timeout_s}s" >&2
  return 1
}

# provider_list_owned <run_label> -- lists "id name type" (space-separated, one per line) for
# every server AND snapshot carrying the given run label. NEVER enumerates unfiltered -- the
# hcloud `--selector` flag performs server-side label filtering, so an unlabeled or
# differently-labeled resource (such as another task's machine) is never returned here.
provider_list_owned() {
  local run_label="$1"
  local selector="${SOLVER_OFFLOAD_HETZNER_LABEL_KEY}=${run_label}"
  _hetzner_hcloud server list --selector "$selector" -o json 2>/dev/null \
    | jq -r '.[] | "\(.id) \(.name) server"' 2>/dev/null
  _hetzner_hcloud image list --type snapshot --selector "$selector" -o json 2>/dev/null \
    | jq -r '.[] | "\(.id) \(.description) snapshot"' 2>/dev/null
}

# provider_destroy <id> <type> -- destroys a server (type "server") or deletes a snapshot image
# (type "snapshot") by id. Never called with an unfiltered/unlabeled id by any caller in this
# extension -- provider_list_owned is the only sanctioned source of ids passed here.
provider_destroy() {
  local id="$1" type="$2"
  case "$type" in
    server)
      _hetzner_hcloud server delete "$id"
      ;;
    snapshot)
      _hetzner_hcloud image delete "$id"
      ;;
    *)
      echo "ERROR: provider_destroy: unknown resource type '${type}' (expected server or snapshot)" >&2
      return 1
      ;;
  esac
}

# provider_snapshot_create <server_id> <description> [<run_label>] -- snapshots a (shut down or
# running) server, stamping <description> (expected to carry the fingerprint -- see
# lib/solver-offload-fingerprint-lib.sh) into the image's description field. Prints the
# resulting image id. ALWAYS carries the extension-wide managed-resource label key
# (solver-offload-run), with its value set to <run_label> when given, or "unlabeled-snapshot"
# when omitted -- never label-less, so a snapshot is always findable via the same label-scoped
# query path every other resource in this transport uses, and never silently exempt from
# provider_list_owned's/the reaper's label-scoped visibility.
provider_snapshot_create() {
  local server_id="$1" description="$2" run_label="${3:-unlabeled-snapshot}"
  local out err rc id tries
  # Unlike every other hcloud create subcommand, `server create-image` has NO -o/--output flag
  # at all (confirmed live this round via its own --help: Flags lists only --description,
  # --label, --type -- no -o). Passing -o anyway is rejected outright ("unknown shorthand flag:
  # 'o' in -o"), which is exactly the failure this task hit on its first real snapshot attempt,
  # discarding a completed 1329-job cold build along with the now-destroyed server that held it.
  # The fix does not attempt to parse this command's plain-text success message: it relies on
  # the label this call ALWAYS stamps (see this function's own header) and looks the resulting
  # image up afterward via the SAME label-scoped, -o-json-capable query provider_list_owned
  # already uses -- the general, provider-agnostic "find by label" path, not a
  # provider-specific text-output parse.
  err="$(mktemp)"
  _hetzner_hcloud server create-image --type snapshot --description "$description" \
    --label "${SOLVER_OFFLOAD_HETZNER_LABEL_KEY}=${run_label}" "$server_id" >/dev/null 2>"$err"
  rc=$?
  if [ "$rc" -ne 0 ]; then
    echo "ERROR: provider_snapshot_create: hcloud server create-image failed: $(cat "$err")" >&2
    rm -f "$err"
    return 1
  fi
  rm -f "$err"

  # shellcheck disable=SC2034  # loop counter only; the loop body never reads $tries
  for tries in 1 2 3 4 5; do
    out="$(_hetzner_hcloud image list --type snapshot --selector "${SOLVER_OFFLOAD_HETZNER_LABEL_KEY}=${run_label}" -o json 2>/dev/null)"
    id="$(echo "$out" | jq -r --arg d "$description" '[.[] | select(.description == $d)] | sort_by(.created) | reverse | .[0].id // empty' 2>/dev/null)"
    [ -n "$id" ] && break
    sleep 2
  done
  if [ -z "$id" ]; then
    echo "ERROR: provider_snapshot_create: hcloud create-image exited 0 but no matching labeled snapshot was found within 5 retries -- A SNAPSHOT MAY STILL BE PENDING. Check: hcloud image list --type snapshot --selector ${SOLVER_OFFLOAD_HETZNER_LABEL_KEY}=${run_label}" >&2
    return 1
  fi
  echo "$id"
}

# provider_snapshot_delete <snapshot_id> -- deletes a snapshot image by id. A thin, separately-
# named wrapper around the same hcloud call provider_destroy's "snapshot" branch makes, kept as
# its own function because the eleven-function contract names it separately (a caller that only
# ever deletes snapshots, such as solver-offload-snapshot.sh --prune, should not have to pass a
# "snapshot" type-tag through a more general destroy function just to satisfy the contract).
provider_snapshot_delete() {
  local snapshot_id="$1"
  _hetzner_hcloud image delete "$snapshot_id"
}

# provider_snapshot_find <description_substring> -- prints the id of the newest snapshot whose
# description contains <description_substring>, or nothing if none match. Callers combine this
# with their own fingerprint comparison (this function does only substring matching, not
# fingerprint semantics -- that stays provider-agnostic in lib/solver-offload-fingerprint-lib.sh).
provider_snapshot_find() {
  local needle="$1"
  _hetzner_hcloud image list --type snapshot -o json 2>/dev/null \
    | jq -r --arg needle "$needle" \
      '[.[] | select(.description // "" | contains($needle))] | sort_by(.created) | reverse | .[0].id // empty' 2>/dev/null
}

# provider_snapshot_list_all -- OPTIONAL, display only. Prints every snapshot on the account as
# "id|size_gb|created|description" lines. Deliberately NOT part of the fourteen-function adapter
# contract in lib/solver-offload-provider.sh: a caller must guard on `declare -F` before using
# it, so an adapter that cannot enumerate snapshots stays loadable and conformant rather than
# being broken by this addition.
#
# WHY A SNAPSHOT NEEDS REPORTING AT ALL. The reaper destroys servers, and a snapshot is
# deliberately outside its remit -- a warm dependency snapshot is the thing that makes the next
# run cheap, so deleting one is a policy decision with a real cost, never a cleanup default.
# But a snapshot still accrues storage charges for as long as it exists, and reporting nothing
# about it let `reap --dry-run` print "nothing to do" while gigabytes sat on the account. Saying
# what is there, and saying plainly that reap will not remove it, is the honest middle: it
# neither hides the cost nor arrogates the decision.
provider_snapshot_list_all() {
  _hetzner_hcloud image list --type snapshot -o json 2>/dev/null \
    | jq -r '.[] | "\(.id)|\((.image_size // 0) * 100 | round / 100)|\(.created)|\(.description // "")"' 2>/dev/null
}

# provider_quota_report -- prints current dedicated-vCPU usage across the WHOLE account
# (unfiltered -- usage accounting must see every server, including another task's) and states
# explicitly that no account-limit GET endpoint exists to compare it against. This is an
# honesty constraint, not a missing feature: confirmed live that neither `hcloud` nor the public
# /v1/pricing endpoint exposes the account's resource limit.
provider_ssh_key_pubkey() {
  local name="$1"
  _hetzner_hcloud ssh-key describe "$name" -o json 2>/dev/null | jq -r '.public_key // empty'
}

# provider_list_all -- the FULL, unfiltered server inventory as "id name status type location"
# lines, for display only (the shared-account visibility warning in solver-offload-preflight.sh
# and the reaper's "still running, not mine" report). MUST NEVER be used to decide what to
# destroy -- provider_list_owned's label-scoped query is the only sanctioned source for that.
provider_list_all() {
  _hetzner_hcloud server list -o noheader -o columns=id,name,status,type,location 2>/dev/null
}

provider_quota_report() {
  local json
  json="$(_hetzner_hcloud server list -o json 2>/dev/null)" || { echo "ERROR: provider_quota_report: server list failed" >&2; return 1; }
  local cores
  cores="$(echo "$json" | jq '[.[] | select(.server_type.cpu_type == "dedicated") | .server_type.cores] | add // 0' 2>/dev/null)"
  local count
  count="$(echo "$json" | jq 'length' 2>/dev/null)"
  echo "[INFO] account-wide: ${count:-0} server(s), ${cores:-0} dedicated vCPU core(s) in use"
  echo "[INFO] no account resource-limit GET endpoint exists on hcloud 1.64.1-dev or the public API; this is usage only, not headroom against a limit -- a create request that exceeds the limit still fails with a named error from hcloud itself"
  return 0
}
