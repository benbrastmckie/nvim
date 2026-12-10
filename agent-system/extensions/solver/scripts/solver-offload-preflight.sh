#!/usr/bin/env bash
# solver-offload-preflight.sh - Checks, never assumes, every precondition the solver extension's
# cloud offload transport's provisioning path needs. Exits non-zero naming the failing check if
# any precondition fails; exits 0 only when every check passes.
#
# Run this from EITHER the source store (`agent-system/extensions/solver/scripts/
# solver-offload-preflight.sh`, pre-deploy) or the deployed mirror
# (`.claude/scripts/solver-offload-preflight.sh`, post-Phase-10) -- both resolve this script's own
# sibling lib/ directory relative to itself, so neither location needs special-casing.
#
# Checks, each printed as a named [PASS]/[FAIL] line:
#   (a) the adapter resolves and satisfies the eleven-function provider contract
#   (b) the provider answers (delegated to provider_preflight)
#   (c) the chosen server type is available in the chosen location
#   (d) an SSH key is registered on the project and its private half is present locally
#   (e) ssh, rsync, and git are on PATH
#   (f) dedicated-vCPU usage reported (NOT a headroom-against-limit check -- see the resolved
#       adapter's own provider_quota_report header: a provider may expose no GET endpoint for
#       the account's own resource limit, in which case usage-only reporting is the honest
#       alternative to a headroom figure it cannot compute)
#   (g) the live inventory of machines/snapshots NOT carrying this task's label, printed as a
#       warning so a shared account is visible before anything is created
#   (h) [only when --repo is given] the target repository's own pinned toolchain resolves and
#       exposes the staging subcommands, AND its dependencies resolve at their pinned revisions
#       -- the check most likely to behave differently on a genuinely clean checkout. Resolving
#       dependencies here (via `lake env printenv`, confirmed live to clone every pinned
#       dependency at its EXACT manifest revision, never an upgrade) is also what makes
#       `fingerprint_compute` able to run at all afterward: its native-building-set derivation
#       reads each dependency's own `.lake/packages/<dep>/lakefile.*`, which does not exist on a
#       repository no command has ever resolved dependencies for.
#
# Usage:
#   solver-offload-preflight.sh [--server-type TYPE] [--location LOC] [--ssh-key NAME]
#                                [--run-label LABEL] [--repo DIR]
#   Environment: SOLVER_OFFLOAD_PROVIDER (default: read from the adapter config file -- see
#   lib/solver-offload-provider.sh's solver_offload_provider_config_path)
#
# Exit codes: 0 all checks PASS; 1 at least one check FAILED; 2 usage/environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-provider.sh"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-toolchain-lib.sh"

usage() {
  cat <<'EOF'
Usage: solver-offload-preflight.sh [--server-type TYPE] [--location LOC] [--ssh-key NAME] [--run-label LABEL] [--repo DIR]
EOF
}

SERVER_TYPE="ccx13"
LOCATION="hel1"
SSH_KEY_NAME="hamsa"
RUN_LABEL="preflight-probe"
REPO=""

while [ $# -gt 0 ]; do
  case "$1" in
    --server-type) SERVER_TYPE="$2"; shift 2 ;;
    --location) LOCATION="$2"; shift 2 ;;
    --ssh-key) SSH_KEY_NAME="$2"; shift 2 ;;
    --run-label) RUN_LABEL="$2"; shift 2 ;;
    --repo) REPO="$2"; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *) echo "Error: unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

FAILURES=0

echo "=== solver-offload-preflight: provider=${SOLVER_OFFLOAD_PROVIDER:-<default>} server-type=${SERVER_TYPE} location=${LOCATION} ssh-key=${SSH_KEY_NAME} ==="

# (a) adapter resolves and satisfies the contract
if solver_offload_provider_load "${SCRIPT_DIR}/lib" 2>/tmp/solver-offload-preflight-adapter-err.$$; then
  echo "[PASS] (a) adapter resolves and satisfies the provider contract (provider=${SOLVER_OFFLOAD_RESOLVED_PROVIDER})"
else
  echo "[FAIL] (a) adapter resolves and satisfies the provider contract"
  cat /tmp/solver-offload-preflight-adapter-err.$$ >&2 2>/dev/null
  rm -f /tmp/solver-offload-preflight-adapter-err.$$
  echo "=== preflight cannot continue without a resolved adapter ==="
  exit 1
fi
rm -f /tmp/solver-offload-preflight-adapter-err.$$

# (b) the provider answers
if provider_preflight; then
  echo "[PASS] (b) provider answers"
else
  echo "[FAIL] (b) provider answers"
  FAILURES=$((FAILURES + 1))
fi

# (c) the chosen server type is available in the chosen location
if provider_server_types "$LOCATION" | grep -qx "$SERVER_TYPE"; then
  echo "[PASS] (c) server type '${SERVER_TYPE}' is available in location '${LOCATION}'"
else
  echo "[FAIL] (c) server type '${SERVER_TYPE}' is available in location '${LOCATION}'"
  FAILURES=$((FAILURES + 1))
fi

# (d) an SSH key is registered on the project and its private half is present locally
LOCAL_PUBKEY=""
for cand in "$HOME/.ssh/id_ed25519.pub" "$HOME/.ssh/id_rsa.pub"; do
  if [ -f "$cand" ]; then
    # Compare only the algorithm+base64-blob fields (first two whitespace-separated tokens):
    # a local .pub file commonly carries a trailing "user@host" comment the registered key
    # does not, so a byte-for-byte full-line comparison would false-negative on a real match.
    LOCAL_PUBKEY="$(awk '{print $1, $2}' "$cand")"
    LOCAL_PRIVKEY="${cand%.pub}"
    break
  fi
done
REMOTE_PUBKEY_RAW="$(provider_ssh_key_pubkey "$SSH_KEY_NAME")"
REMOTE_PUBKEY="$(awk '{print $1, $2}' <<<"$REMOTE_PUBKEY_RAW")"
if [ -n "$REMOTE_PUBKEY" ] && [ -n "$LOCAL_PUBKEY" ] && [ "$REMOTE_PUBKEY" = "$LOCAL_PUBKEY" ] && [ -r "${LOCAL_PRIVKEY:-/nonexistent}" ]; then
  echo "[PASS] (d) SSH key '${SSH_KEY_NAME}' is registered on the project and its private half (${LOCAL_PRIVKEY}) is present locally"
else
  echo "[FAIL] (d) SSH key '${SSH_KEY_NAME}' registered on the project with a locally-present private half"
  FAILURES=$((FAILURES + 1))
fi

# (e) ssh, rsync, and git are on PATH
TOOLS_OK=1
for tool in ssh rsync git; do
  if command -v "$tool" >/dev/null 2>&1; then
    echo "[PASS] (e) ${tool} on PATH ($(command -v "$tool"))"
  else
    echo "[FAIL] (e) ${tool} on PATH"
    TOOLS_OK=0
  fi
done
[ "$TOOLS_OK" -eq 1 ] || FAILURES=$((FAILURES + 1))

# (f) dedicated-vCPU usage (NOT a headroom check -- see provider_quota_report's own header)
provider_quota_report

# (g) live inventory of resources NOT carrying this task's label, printed as a warning
echo "[INFO] (g) resources carrying run-label '${RUN_LABEL}': $(provider_list_owned "$RUN_LABEL" | wc -l)"
echo "[WARNING] (g) this account is SHARED. Unfiltered server inventory (for visibility only; destroy/reap code paths never use this list):"
provider_list_all | while IFS= read -r line; do
  echo "  - $line"
done

# (h) [only when --repo is given] toolchain resolution and dependency resolution for the target
# repository. This is the check most likely to behave differently on a genuinely clean
# checkout -- confirmed live this round against an actual fresh `git clone` of the target
# repository (no .lake directory at all): `lake env printenv` clones every pinned dependency at
# its EXACT manifest revision (never an upgrade), which is also the precondition
# `fingerprint_compute` needs to determine the native-building set at all.
if [ -n "$REPO" ]; then
  if toolchain_assert_staging_support "$REPO"; then
    echo "[PASS] (h) toolchain resolution and staging-subcommand assertion for ${REPO}"
  else
    echo "[FAIL] (h) toolchain resolution and staging-subcommand assertion for ${REPO}"
    FAILURES=$((FAILURES + 1))
  fi
  if toolchain_lake "$REPO" env printenv LAKE_CACHE_DIR >/dev/null 2>/tmp/solver-offload-preflight-deps-err.$$; then
    echo "[PASS] (h) dependencies resolve at their pinned revisions for ${REPO}"
  else
    echo "[FAIL] (h) dependencies resolve at their pinned revisions for ${REPO}"
    cat /tmp/solver-offload-preflight-deps-err.$$ >&2 2>/dev/null
    FAILURES=$((FAILURES + 1))
  fi
  rm -f /tmp/solver-offload-preflight-deps-err.$$
fi

echo ""
if [ "$FAILURES" -eq 0 ]; then
  echo "=== preflight PASS: all checks succeeded ==="
  exit 0
else
  echo "=== preflight FAIL: ${FAILURES} check(s) failed ==="
  exit 1
fi
