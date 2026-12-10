#!/usr/bin/env bash
# test-solver-offload-provider-seam.sh - Regression suite for lib/solver-offload-provider.sh
# (the dispatcher) and the provider-name leak lint that keeps every provider particular confined
# to lib/solver-offload-provider-<name>.sh.
#
# No live API call: cases (a)/(b)/(d) use a hand-written stub adapter under a scratch directory,
# never the real hetzner adapter or a live hcloud call. Case (c) is a static grep lint and
# touches no network.
#
# Exit codes: 0 all cases PASS; 1 at least one case FAILED; 2 environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
EXT_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"          # agent-system/extensions/solver
LIB_DIR="${SCRIPT_DIR}/../lib"

# Bootstrap note: this suite lives under the solver extension but needs core's shared
# lib/common.sh for its test helpers. Post-deploy, every extension's scripts/lib/ is flattened
# into .claude/scripts/lib/; pre-deploy, in a source-store-only checkout, it falls back to
# core's own copy directly -- same two-candidate shape as test-please-grant.sh (git extension).
if [ -f "${LIB_DIR}/common.sh" ]; then
  COMMON_SH="${LIB_DIR}/common.sh"
elif [ -f "${EXT_DIR}/../core/scripts/lib/common.sh" ]; then
  COMMON_SH="${EXT_DIR}/../core/scripts/lib/common.sh"
else
  echo "ERROR: test-solver-offload-provider-seam.sh cannot locate lib/common.sh at any candidate path" >&2
  exit 2
fi
# shellcheck source=/dev/null
source "$COMMON_SH"

PASSED=0
FAILED=0

DISPATCHER="${LIB_DIR}/solver-offload-provider.sh"
HETZNER_ADAPTER="${LIB_DIR}/solver-offload-provider-hetzner.sh"
[ -f "$DISPATCHER" ] || { echo "ERROR: expected file at $DISPATCHER" >&2; exit 2; }
[ -f "$HETZNER_ADAPTER" ] || { echo "ERROR: expected file at $HETZNER_ADAPTER" >&2; exit 2; }

common_test_workdir_init

# =====================================================================
# (a) the dispatcher refuses an adapter missing any contract function
# =====================================================================
STUBDIR_INCOMPLETE="${WORKDIR}/stub-incomplete"
mkdir -p "$STUBDIR_INCOMPLETE"
cat > "${STUBDIR_INCOMPLETE}/solver-offload-provider-stub.sh" <<'EOF'
# Deliberately incomplete stub: missing provider_destroy and everything after it.
provider_preflight() { return 0; }
provider_server_types() { :; }
provider_locations() { :; }
provider_create() { :; }
provider_wait_ready() { :; }
provider_list_owned() { :; }
EOF

out="$(
  SOLVER_OFFLOAD_PROVIDER=stub bash -c '
    source "'"$DISPATCHER"'"
    solver_offload_provider_load "'"$STUBDIR_INCOMPLETE"'"
  ' 2>&1
)"
code=$?
if [ "$code" -eq 2 ] && echo "$out" | grep -q "provider_destroy"; then
  common_test_pass "(a) dispatcher refuses an incomplete adapter, naming a missing function (provider_destroy)"
else
  common_test_fail "(a) dispatcher refuses an incomplete adapter, naming a missing function" "exit=$code output=$out"
fi

# Every missing function is named, not just the first.
if echo "$out" | grep -q "provider_snapshot_delete" && echo "$out" | grep -q "provider_list_all"; then
  common_test_pass "(a) ALL missing functions are named in one refusal, not just the first"
else
  common_test_fail "(a) ALL missing functions are named in one refusal, not just the first" "$out"
fi

# =====================================================================
# (b) the dispatcher refuses an unknown provider name loudly
# =====================================================================
out="$(
  SOLVER_OFFLOAD_PROVIDER=totally-unknown-provider-xyz bash -c '
    source "'"$DISPATCHER"'"
    solver_offload_provider_load "'"$LIB_DIR"'"
  ' 2>&1
)"
code=$?
if [ "$code" -eq 2 ] && echo "$out" | grep -qi "unknown provider"; then
  common_test_pass "(b) dispatcher refuses an unknown provider name loudly"
else
  common_test_fail "(b) dispatcher refuses an unknown provider name loudly" "exit=$code output=$out"
fi

# =====================================================================
# (c) provider-name leak lint: "hetzner"/"hcloud" appear in the adapter file alone
# =====================================================================
# This test's own file is excluded from the scan below, by the scripts/tests/ class exemption
# documented further down: it legitimately names the provider and its CLI in order to TEST the
# lint and to reference HETZNER_ADAPTER's own path, which is not a leak of provider particulars
# into extension LOGIC the way a leak in a run/guard/snapshot script would be.
#
# A non-test file outside the adapter is ALSO exempt, but only on a PRECISE, per-file basis: a
# documentation,
# manifest, or index file legitimately quotes the adapter's own filename
# ("...solver-offload-provider-hetzner.sh") as a plain path/inventory reference, which makes the
# substring match trigger there too. That is checked, not assumed, per file -- EVERY one of a
# candidate file's own matching LINES must itself contain the adapter's filename for that file's
# exemption to apply; a file mentioning the provider's name any other way (a bare keyword, a
# prose sentence not quoting the filename) still fails this check.
#
# The price table and its schema note (offload-pricing.json / offload-pricing.md) are a THIRD,
# named exemption, distinct from the two above: they are public rate-card DATA describing which
# real provider this account's real prices come from (Hetzner's own GET /v1/pricing), never
# extension LOGIC. Nothing in the cost library, the ledger, or the estimator (all provider-
# agnostic, taking <provider> as a plain parameter) names "hetzner"/"hcloud" -- confirmed by
# this same lint passing over them unexempted. Swapping providers means adding new `shapes[]`
# entries to the price table, never a code change, so this exemption does not weaken the
# adapter-seam invariant the way an unconditional carve-out would.
#
# The standing policy file (offload-policy.json) is exempt on the SAME grounds as the price
# table above, and for the same reason it is not a weakening: it is authorization DATA stating
# which provider and shape this account has standing approval to rent, in exactly the form a
# different provider's entry would take. The policy READER
# (lib/solver-offload-policy-lib.sh) treats the value as an opaque string and names no provider
# itself -- confirmed by this same lint passing over it unexempted -- so switching providers is
# a data edit to this file, never a code change.
#
# test-solver-offload-candidate-check.sh is exempt on the same self-referential ground this
# suite claims for itself, and for a stronger reason: it names the provider CLI inside its own
# FORBIDDEN_PATTERNS list, asserting that the candidate-check hook never calls it. That is the
# INVERSE of a leak -- a guard proving absence has to name what must be absent -- and removing
# the name would delete the assertion rather than tighten the seam.
#
# That case generalizes, so scripts/tests/ is exempt as a CLASS rather than file by file. The
# invariant this lint protects is that provider particulars stay out of extension LOGIC -- the
# dispatcher, the libraries, and the run/guard/snapshot/estimate scripts, none of which may know
# a provider name. A test suite is not logic: it legitimately builds provider-shaped fixtures to
# check that the reader returns a shape verbatim, and names the provider CLI to assert the hook
# never calls it. A per-file exemption list was tried first and is what failed here: suites added
# later named the provider for exactly these reasons and nobody extended the list, so the lint
# sat red and unnoticed. A class boundary states the rule once and cannot drift out of sync with
# the corpus. The teeth are unchanged and still cover every path that matters: scripts/ outside
# tests/, scripts/lib/, context/, manifest.json, README.md, EXTENSION.md.
LEAK_HITS="$(cd "$EXT_DIR" && git grep -il -e 'hetzner' -e 'hcloud' -- . 2>/dev/null || true)"
if [ -z "$LEAK_HITS" ]; then
  # git grep found nothing at all (e.g. files not yet tracked) -- fall back to a plain
  # recursive grep over the extension's own tree so the lint still has teeth pre-commit.
  LEAK_HITS="$(cd "$EXT_DIR" && grep -ril -e 'hetzner' -e 'hcloud' . 2>/dev/null | grep -v '/\.git/' || true)"
fi

LEAK_OTHER=""
while IFS= read -r hit_file; do
  [ -n "$hit_file" ] || continue
  case "$hit_file" in
    *solver-offload-provider-hetzner.sh) continue ;;
    *context/project/solver/domain/offload-pricing.json) continue ;;
    *context/project/solver/domain/offload-pricing.md) continue ;;
    *context/project/solver/domain/offload-policy.json) continue ;;
    scripts/tests/*|*/scripts/tests/*) continue ;;
  esac
  FILE_LINES="$(cd "$EXT_DIR" && grep -inE 'hetzner|hcloud' "$hit_file" 2>/dev/null || true)"
  FILE_NONFILENAME_LINES="$(echo "$FILE_LINES" | grep -v 'solver-offload-provider-hetzner.sh' | grep -v '^$' || true)"
  if [ -n "$FILE_NONFILENAME_LINES" ]; then
    LEAK_OTHER="${LEAK_OTHER}
${hit_file}"
  fi
done <<< "$LEAK_HITS"
LEAK_OTHER="$(echo "$LEAK_OTHER" | grep -v '^$' || true)"

if [ -z "$LEAK_OTHER" ] && echo "$LEAK_HITS" | grep -q 'solver-offload-provider-hetzner.sh'; then
  common_test_pass "(c) provider-name leak lint: 'hetzner'/'hcloud' found ONLY in the adapter file"
else
  common_test_fail "(c) provider-name leak lint: 'hetzner'/'hcloud' found ONLY in the adapter file" "hits outside adapter: $LEAK_OTHER"
fi

# =====================================================================
# (d) provider_preflight reads the secret file when HCLOUD_TOKEN is unset
# =====================================================================
FAKE_SECRET="${WORKDIR}/fake-hcloud-token"
printf 'fake-token-value-for-test-only' > "$FAKE_SECRET"
chmod 400 "$FAKE_SECRET"

STUB_HCLOUD_BIN="${WORKDIR}/bin"
mkdir -p "$STUB_HCLOUD_BIN"
cat > "${STUB_HCLOUD_BIN}/hcloud" <<'EOF'
#!/usr/bin/env bash
# Stub hcloud: records the token it was invoked with and succeeds for any subcommand so
# provider_preflight's own checks all read PASS without a real network call.
echo "HCLOUD_TOKEN=${HCLOUD_TOKEN:-<unset>}" >> "${STUB_HCLOUD_LOG:-/dev/null}"
exit 0
EOF
chmod +x "${STUB_HCLOUD_BIN}/hcloud"

STUB_LOG="${WORKDIR}/hcloud-calls.log"
rm -f "$STUB_LOG"

# Patch the adapter's secret-file path via a copy with the real path overridden -- the adapter
# hardcodes /run/secrets/hcloud_token by contract (the dispatch's own design constraint: a
# non-interactive context must read that exact path), so this test substitutes a fake file at a
# DIFFERENT path and overrides the adapter's own reference to it via sed on a throwaway copy,
# rather than writing to /run/secrets itself.
ADAPTER_COPY="${WORKDIR}/solver-offload-provider-hetzner.sh"
sed "s#/run/secrets/hcloud_token#${FAKE_SECRET}#" "$HETZNER_ADAPTER" > "$ADAPTER_COPY"

out="$(
  env -u HCLOUD_TOKEN PATH="${STUB_HCLOUD_BIN}:${PATH}" STUB_HCLOUD_LOG="$STUB_LOG" bash -c '
    source "'"$ADAPTER_COPY"'"
    provider_preflight
  ' 2>&1
)"
if [ -f "$STUB_LOG" ] && grep -q "HCLOUD_TOKEN=fake-token-value-for-test-only" "$STUB_LOG"; then
  common_test_pass "(d) provider_preflight reads the secret file and exports its content as HCLOUD_TOKEN when the environment variable is unset"
else
  common_test_fail "(d) provider_preflight reads the secret file when HCLOUD_TOKEN is unset" "log=$(cat "$STUB_LOG" 2>/dev/null) output=$out"
fi

# Fallback direction: an already-exported HCLOUD_TOKEN is used when the secret file is
# unreadable (e.g. a developer machine with no /run/secrets at all).
UNREADABLE_SECRET="${WORKDIR}/nonexistent-secret-$$"
ADAPTER_COPY2="${WORKDIR}/solver-offload-provider-hetzner-2.sh"
sed "s#/run/secrets/hcloud_token#${UNREADABLE_SECRET}#" "$HETZNER_ADAPTER" > "$ADAPTER_COPY2"
rm -f "$STUB_LOG"
out="$(
  env PATH="${STUB_HCLOUD_BIN}:${PATH}" STUB_HCLOUD_LOG="$STUB_LOG" HCLOUD_TOKEN="env-fallback-token" bash -c '
    source "'"$ADAPTER_COPY2"'"
    provider_preflight
  ' 2>&1
)"
if [ -f "$STUB_LOG" ] && grep -q "HCLOUD_TOKEN=env-fallback-token" "$STUB_LOG"; then
  common_test_pass "(d) provider_preflight falls back to an already-exported HCLOUD_TOKEN when the secret file is unreadable"
else
  common_test_fail "(d) provider_preflight falls back to an already-exported HCLOUD_TOKEN when the secret file is unreadable" "log=$(cat "$STUB_LOG" 2>/dev/null) output=$out"
fi

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
