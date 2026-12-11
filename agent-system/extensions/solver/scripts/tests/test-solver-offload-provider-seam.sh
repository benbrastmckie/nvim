#!/usr/bin/env bash
# test-solver-offload-provider-seam.sh - Regression suite for lib/solver-offload-provider.sh
# (the dispatcher) and the provider-name leak lint that keeps every provider particular confined
# to lib/solver-offload-provider-<name>.sh.
#
# No live API call: cases (a)/(b)/(d) use a hand-written stub adapter under a scratch directory,
# never the real hetzner adapter or a live hcloud call. Case (c) is a static grep lint and
# touches no network. Case (e) runs the real preflight script with XDG_CONFIG_HOME pointed at an
# empty scratch directory, so no provider name resolves and no adapter is ever sourced; the real
# ~/.config/solver-offload/provider.conf is neither read nor moved.
#
# EXIT-STATUS CONTRACT UNDER TEST (cases (a) and (b)): solver_offload_provider_load RETURNS 1; it
# does not terminate the calling script. Each case therefore asserts BOTH halves -- the direct
# function call returns 1 (the library's own contract) AND a real entry point's
# `|| exit 2` turns that into the 2 its own callers expect (the caller contract). Asserting only
# one half would let a regression in the other pass unnoticed.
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
if [ "$code" -eq 1 ] && echo "$out" | grep -q "provider_destroy"; then
  common_test_pass "(a) dispatcher refuses an incomplete adapter, naming a missing function (provider_destroy), by RETURNING 1 rather than exiting"
else
  common_test_fail "(a) dispatcher refuses an incomplete adapter, naming a missing function, by returning 1" "exit=$code output=$out"
fi

# Every missing function is named, not just the first.
if echo "$out" | grep -q "provider_snapshot_delete" && echo "$out" | grep -q "provider_list_all"; then
  common_test_pass "(a) ALL missing functions are named in one refusal, not just the first"
else
  common_test_fail "(a) ALL missing functions are named in one refusal, not just the first" "$out"
fi

# The caller half of the same contract: the `|| exit 2` arm every real entry point writes turns
# the function's return 1 into the exit 2 those entry points document. Asserted against the
# literal arm those scripts use, so a regression in either half is caught.
out="$(
  SOLVER_OFFLOAD_PROVIDER=stub bash -c '
    source "'"$DISPATCHER"'"
    solver_offload_provider_load "'"$STUBDIR_INCOMPLETE"'" || exit 2
  ' 2>&1
)"
code=$?
if [ "$code" -eq 2 ]; then
  common_test_pass "(a) an entry point's || exit 2 arm turns the function's return 1 into the exit 2 it documents"
else
  common_test_fail "(a) an entry point's || exit 2 arm turns the functions return 1 into exit 2" "exit=$code output=$out"
fi

# The three real entry points still carry that arm -- the arm is what makes the return contract
# safe, so its removal must fail a case rather than silently change an exit status.
ENTRY_ARM_MISSING=""
for _entry in solver-offload-run.sh solver-offload-reap.sh solver-offload-snapshot.sh; do
  _f="${SCRIPT_DIR}/../${_entry}"
  if [ ! -f "$_f" ]; then
    ENTRY_ARM_MISSING="${ENTRY_ARM_MISSING} ${_entry}(absent)"
  elif ! grep -qE 'solver_offload_provider_load[^|]*\|\| exit 2' "$_f"; then
    ENTRY_ARM_MISSING="${ENTRY_ARM_MISSING} ${_entry}"
  fi
done
if [ -z "$ENTRY_ARM_MISSING" ]; then
  common_test_pass "(a) all three real entry points (run/reap/snapshot) carry the || exit 2 arm the return contract depends on"
else
  common_test_fail "(a) all three real entry points carry the || exit 2 arm" "missing in:${ENTRY_ARM_MISSING}"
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
if [ "$code" -eq 1 ] && echo "$out" | grep -qi "unknown provider"; then
  common_test_pass "(b) dispatcher refuses an unknown provider name loudly, by RETURNING 1 rather than exiting"
else
  common_test_fail "(b) dispatcher refuses an unknown provider name loudly, by returning 1" "exit=$code output=$out"
fi

# Caller half, as in (a).
out="$(
  SOLVER_OFFLOAD_PROVIDER=totally-unknown-provider-xyz bash -c '
    source "'"$DISPATCHER"'"
    solver_offload_provider_load "'"$LIB_DIR"'" || exit 2
  ' 2>&1
)"
code=$?
if [ "$code" -eq 2 ] && echo "$out" | grep -qi "unknown provider"; then
  common_test_pass "(b) an entry point's || exit 2 arm preserves BOTH the exit 2 and the unknown provider diagnostic"
else
  common_test_fail "(b) an entry point's || exit 2 arm preserves both the exit 2 and the diagnostic" "exit=$code output=$out"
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
# (e) an UNRESOLVABLE provider says so ON THE TERMINAL, from a real entry point, and leaves no
#     orphaned temp file behind. This is the user-visible half of the return-instead-of-exit
#     contract: a diagnostic captured into a temp file for later re-presentation never reaches the
#     terminal if the script does not survive to print it, and leaves the file behind when it does
#     not.
#
#     XDG_CONFIG_HOME is pointed at an EMPTY scratch directory, so solver_offload_provider_config_path
#     resolves to a path that does not exist and no provider name resolves. The real
#     ~/.config/solver-offload/provider.conf is never read, moved, or written by this case.
# =====================================================================
PREFLIGHT_SCRIPT="${SCRIPT_DIR}/../solver-offload-preflight.sh"
if [ ! -f "$PREFLIGHT_SCRIPT" ]; then
  common_test_fail "(e) solver-offload-preflight.sh is present to exercise the terminal-diagnostic path" "no file at ${PREFLIGHT_SCRIPT}"
else
  EMPTY_XDG="${WORKDIR}/empty-xdg-config"
  mkdir -p "$EMPTY_XDG"
  # A valid scratch policy so the shape resolution ahead of check (a) is not what refuses.
  SEAM_POLICY="${WORKDIR}/seam-policy.json"
  cat > "$SEAM_POLICY" <<'POLICY'
{
  "ceiling_usd": 1.00,
  "currency": "USD",
  "default_shape": {"provider": "stubprov", "server_type": "ccx43", "location": "hel1"},
  "read_at": "2026-12-10",
  "source": "test fixture"
}
POLICY
  PF_STDERR="${WORKDIR}/preflight-noprovider.stderr"
  PF_STDOUT="${WORKDIR}/preflight-noprovider.stdout"
  ORPHAN_GLOB_BEFORE="$(ls /tmp/solver-offload-preflight-adapter-err.* 2>/dev/null | wc -l | tr -d ' ')"
  env -u SOLVER_OFFLOAD_PROVIDER \
      XDG_CONFIG_HOME="$EMPTY_XDG" \
      SOLVER_OFFLOAD_POLICY_FILE="$SEAM_POLICY" \
      bash "$PREFLIGHT_SCRIPT" > "$PF_STDOUT" 2> "$PF_STDERR"
  PF_CODE=$?
  ORPHAN_GLOB_AFTER="$(ls /tmp/solver-offload-preflight-adapter-err.* 2>/dev/null | wc -l | tr -d ' ')"

  if [ "$PF_CODE" -ne 0 ]; then
    common_test_pass "(e) an unresolvable provider makes a real entry point exit non-zero (${PF_CODE})"
  else
    common_test_fail "(e) an unresolvable provider makes a real entry point exit non-zero" "exit=$PF_CODE stdout=$(cat "$PF_STDOUT") stderr=$(cat "$PF_STDERR")"
  fi

  if [ -s "$PF_STDERR" ] && grep -q 'no provider resolved' "$PF_STDERR"; then
    common_test_pass "(e) the diagnostic reaches the TERMINAL (non-empty stderr naming the unresolved provider), not a temp file"
  else
    common_test_fail "(e) the diagnostic reaches the terminal, naming the unresolved provider" "stderr=$(cat "$PF_STDERR") stdout=$(cat "$PF_STDOUT")"
  fi

  if grep -q "${EMPTY_XDG}/solver-offload/provider.conf" "$PF_STDERR"; then
    common_test_pass "(e) the diagnostic names the exact config path it looked for, so the fix is actionable without reading source"
  else
    common_test_fail "(e) the diagnostic names the exact config path it looked for" "stderr=$(cat "$PF_STDERR")"
  fi

  if [ "$ORPHAN_GLOB_AFTER" = "$ORPHAN_GLOB_BEFORE" ]; then
    common_test_pass "(e) no /tmp/solver-offload-preflight-adapter-err.* file is left behind (count unchanged at ${ORPHAN_GLOB_AFTER})"
  else
    common_test_fail "(e) no /tmp/solver-offload-preflight-adapter-err.* file is left behind" "count went from ${ORPHAN_GLOB_BEFORE} to ${ORPHAN_GLOB_AFTER}: $(ls /tmp/solver-offload-preflight-adapter-err.* 2>/dev/null)"
  fi

  # Structural: the capture-and-re-present shape is gone from the script, not merely inert.
  if grep -q 'solver-offload-preflight-adapter-err' "$PREFLIGHT_SCRIPT"; then
    common_test_fail "(e) solver-offload-preflight.sh captures the adapter diagnostic to no temp file" "$(grep -n 'solver-offload-preflight-adapter-err' "$PREFLIGHT_SCRIPT")"
  else
    common_test_pass "(e) solver-offload-preflight.sh captures the adapter diagnostic to no temp file at all"
  fi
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
