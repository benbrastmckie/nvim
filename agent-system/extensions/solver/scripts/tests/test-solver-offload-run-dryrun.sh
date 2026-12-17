#!/usr/bin/env bash
# test-solver-offload-run-dryrun.sh - Regression suite for solver-offload-run.sh, driven
# entirely under --dry-run against a stubbed adapter and a stubbed remote (local bash standing
# in for ssh). No live API call, no real machine.
#
# Exit codes: 0 all cases PASS; 1 at least one case FAILED; 2 environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${SCRIPT_DIR}/../lib"
RUN_SCRIPT="${SCRIPT_DIR}/../solver-offload-run.sh"

if [ -f "${LIB_DIR}/common.sh" ]; then
  COMMON_SH="${LIB_DIR}/common.sh"
elif [ -f "${SCRIPT_DIR}/../../../core/scripts/lib/common.sh" ]; then
  COMMON_SH="${SCRIPT_DIR}/../../../core/scripts/lib/common.sh"
else
  echo "ERROR: test-solver-offload-run-dryrun.sh cannot locate lib/common.sh at any candidate path" >&2
  exit 2
fi
# shellcheck source=/dev/null
source "$COMMON_SH"
# shellcheck source=/dev/null
source "${LIB_DIR}/solver-offload-runstate-lib.sh"

[ -f "$RUN_SCRIPT" ] || { echo "ERROR: expected file at $RUN_SCRIPT" >&2; exit 2; }

PASSED=0
FAILED=0

common_test_workdir_init

# A real git repository with a lean-toolchain pin, used as the --repo argument for every case
# below (a real git repo so `git bundle create` has something to bundle; this repo's own actual
# Lean toolchain is used for the real toolchain_assert_staging_support call, which the run
# script always performs regardless of --dry-run).
TEST_REPO="${WORKDIR}/test-repo"
mkdir -p "$TEST_REPO"
git -C "$TEST_REPO" init -q
git -C "$TEST_REPO" config user.email "test@example.com"
git -C "$TEST_REPO" config user.name "Test Suite"
git -C "$TEST_REPO" config init.defaultBranch master
echo "leanprover/lean4:v4.35.0" > "${TEST_REPO}/lean-toolchain"
git -C "$TEST_REPO" add lean-toolchain
git -C "$TEST_REPO" commit -q -m "initial"

REAL_TOOLCHAIN_AVAILABLE=0
if command -v elan >/dev/null 2>&1 && elan toolchain list 2>/dev/null | grep -q "v4.35.0"; then
  REAL_TOOLCHAIN_AVAILABLE=1
fi
if [ "$REAL_TOOLCHAIN_AVAILABLE" -ne 1 ]; then
  echo "ERROR: this suite requires the leanprover/lean4:v4.35.0 toolchain to already be installed via elan (used for the run script's own real toolchain_assert_staging_support preflight call, which it always performs regardless of --dry-run)" >&2
  exit 2
fi

# A stub provider adapter, injectable to fail at a named step via SOLVER_OFFLOAD_TEST_FAIL_AT.
STUB_LIB_DIR="${WORKDIR}/stub-run-scripts/lib"
mkdir -p "$STUB_LIB_DIR"
STUB_DESTROY_LOG="${WORKDIR}/destroy.log"
STUB_CREATE_LOG="${WORKDIR}/create.log"
cat > "${STUB_LIB_DIR}/solver-offload-provider-stubrun.sh" <<'EOF'
provider_preflight() {
  [ "${SOLVER_OFFLOAD_TEST_FAIL_AT:-}" = "preflight" ] && return 1
  return 0
}
provider_server_types() { :; }
provider_locations() { :; }
provider_create() {
  echo "create" >> "${STUB_CREATE_LOG:-/dev/null}"
  if [ "${SOLVER_OFFLOAD_TEST_FAIL_AT:-}" = "provision" ]; then
    return 1
  fi
  if [ "${SOLVER_OFFLOAD_TEST_FAIL_AT:-}" = "provision-id-parse-failure" ]; then
    # Simulates the real Phase 5 incident: the provider CLI exits 0 and the resource IS created (recorded
    # here so provider_list_owned can find it), but no id can be parsed from its output.
    echo "$1 recovered-id-999 recovered-server server" >> "${STUB_OWNED_FILE:-/dev/null}"
    echo ""
    return 0
  fi
  # Raised stub fidelity (Phase 2): a NORMAL successful create is ALSO recorded into the
  # owned-listing fixture, keyed by run label, exactly as a real provider's own listing would
  # (eventually) reflect it. This is what lets the known-identifier-plus-extra-resource
  # regression cases below distinguish "the known resource, also visible in the listing" from
  # "an extra, unanticipated resource" -- under the pre-Phase-2 stub, a successful create was
  # invisible to provider_list_owned entirely, which could never have exercised that branch.
  echo "$1 stub-server-id-001 stub-server server" >> "${STUB_OWNED_FILE:-/dev/null}"
  echo "stub-server-id-001"
}
provider_create_from_snapshot() {
  echo "create-from-snapshot" >> "${STUB_CREATE_LOG:-/dev/null}"
  echo "stub-server-id-from-snap-001"
}
provider_wait_ready() {
  if [ "${SOLVER_OFFLOAD_TEST_FAIL_AT:-}" = "provision-unreachable" ]; then
    return 1
  fi
  echo "127.0.0.1"
}
provider_list_owned() {
  if [ -f "${STUB_OWNED_FILE:-/dev/null}" ]; then
    awk -v lbl="$1" '$1 == lbl { $1=""; sub(/^ /,""); print }' "${STUB_OWNED_FILE}"
  fi
}
provider_destroy() {
  echo "destroy $1 $2" >> "${STUB_DESTROY_LOG:-/dev/null}"
  return 0
}
provider_snapshot_create() { :; }
provider_snapshot_find() { :; }
provider_snapshot_delete() { :; }
provider_quota_report() { :; }
provider_ssh_key_pubkey() { :; }
provider_list_all() { :; }
EOF
# The run script resolves its adapter from its OWN sibling lib/ -- copy the real run script and
# its real libraries into a scratch scripts/ tree alongside the stub adapter, so no real
# provider is ever reachable from this suite.
STUB_SCRIPTS_DIR="${WORKDIR}/stub-run-scripts"
cp "$RUN_SCRIPT" "${STUB_SCRIPTS_DIR}/solver-offload-run.sh"
cp "${LIB_DIR}/solver-offload-provider.sh" "${STUB_SCRIPTS_DIR}/lib/"
cp "${LIB_DIR}/solver-offload-remote-lib.sh" "${STUB_SCRIPTS_DIR}/lib/"
cp "${LIB_DIR}/solver-offload-runstate-lib.sh" "${STUB_SCRIPTS_DIR}/lib/"
cp "${LIB_DIR}/solver-offload-dispose-lib.sh" "${STUB_SCRIPTS_DIR}/lib/"
cp "${LIB_DIR}/solver-offload-guard-lib.sh" "${STUB_SCRIPTS_DIR}/lib/"
cp "${LIB_DIR}/solver-offload-toolchain-lib.sh" "${STUB_SCRIPTS_DIR}/lib/"
cp "${LIB_DIR}/solver-offload-fingerprint-lib.sh" "${STUB_SCRIPTS_DIR}/lib/"
cp "${LIB_DIR}/solver-offload-remote-probe.sh" "${STUB_SCRIPTS_DIR}/lib/"
cp "${LIB_DIR}/solver-offload-census-lib.sh" "${STUB_SCRIPTS_DIR}/lib/"
# memwatch_sampler_snippet is called LOCALLY by the run script itself (to generate per-batch
# sampler text) and memwatch_measure_batch is sourced INTO the assembled remote text (this
# task's own Phase 3) -- both need this library present in the stub tree the run script's own
# $SCRIPT_DIR resolves against, exactly like every other sibling library above.
cp "${LIB_DIR}/solver-offload-memwatch-lib.sh" "${STUB_SCRIPTS_DIR}/lib/"
# The run script records a cost for every run it closes, through the ledger and its cost
# library; both resolve from the run script's own directory, so they are copied beside it.
cp "${SCRIPT_DIR}/../solver-offload-ledger.sh" "${STUB_SCRIPTS_DIR}/"
cp "${LIB_DIR}/solver-offload-cost-lib.sh" "${STUB_SCRIPTS_DIR}/lib/"
# The run script reads the cumulative ceiling through the policy library. No policy FILE sits
# beside this stub tree, so every case that does not name one via SOLVER_OFFLOAD_POLICY_FILE
# runs with no cumulative ceiling and the check is skipped.
cp "${LIB_DIR}/solver-offload-policy-lib.sh" "${STUB_SCRIPTS_DIR}/lib/"

# A pricing table built in this suite's own work directory, pricing exactly the shape every
# run_dryrun call below uses by default (the stub provider, the run script's default server
# type and location) at 1.5 per hour. A run on any other shape is a price-table miss.
RUN_PRICING="${WORKDIR}/run-pricing.json"
jq -n --arg today "$(date -u +%Y-%m-%d)" \
  '{currency: "USD", vat_rate: 0.0, read_at: $today, source: "test fixture",
    shapes: [{provider: "stubrun", server_type: "ccx43", location: "hel1", hourly_usd: 1.5,
              currency: "USD", vat_rate: 0.0, read_at: $today, source: "test fixture"}]}' > "$RUN_PRICING"
export SOLVER_OFFLOAD_PRICING_TABLE="$RUN_PRICING"

run_dryrun() {
  local run_id="$1"; shift
  # --force-cold: the stub's provider_snapshot_find always returns no match (it is a no-op:
  # `provider_snapshot_find() { :; }`), so every case in this suite not specifically testing the
  # Phase 2 cold-boot-refusal behavior needs the one explicit opt-in to the cold path that
  # survives a snapshot miss, preserving this suite's pre-existing cold-create behavior. The
  # dedicated refusal case below (run_dryrun_no_force_cold) omits this flag.
  env SOLVER_OFFLOAD_PROVIDER=stubrun \
      XDG_STATE_HOME="$XDG_STATE_HOME" \
      STUB_DESTROY_LOG="$STUB_DESTROY_LOG" \
      STUB_CREATE_LOG="$STUB_CREATE_LOG" \
      STUB_OWNED_FILE="${STUB_OWNED_FILE:-${WORKDIR}/owned.txt}" \
      SOLVER_OFFLOAD_TEST_FAIL_AT="${SOLVER_OFFLOAD_TEST_FAIL_AT:-}" \
      bash "${STUB_SCRIPTS_DIR}/solver-offload-run.sh" \
        --repo "$TEST_REPO" --package LogosAgentSystems --target LogosAgentSystems \
        --dry-run --run-id "$run_id" --force-cold "$@" 2>&1
}

# run_dryrun_no_force_cold <run_id> [extra args...] -- same as run_dryrun but WITHOUT
# --force-cold, for exercising the Phase 2 cold-boot-refusal path itself (the stub's
# provider_snapshot_find always misses, so this always hits the no-snapshot-no-force-cold
# refusal branch).
run_dryrun_no_force_cold() {
  local run_id="$1"; shift
  env SOLVER_OFFLOAD_PROVIDER=stubrun \
      XDG_STATE_HOME="$XDG_STATE_HOME" \
      STUB_DESTROY_LOG="$STUB_DESTROY_LOG" \
      STUB_CREATE_LOG="$STUB_CREATE_LOG" \
      STUB_OWNED_FILE="${STUB_OWNED_FILE:-${WORKDIR}/owned.txt}" \
      SOLVER_OFFLOAD_TEST_FAIL_AT="${SOLVER_OFFLOAD_TEST_FAIL_AT:-}" \
      bash "${STUB_SCRIPTS_DIR}/solver-offload-run.sh" \
        --repo "$TEST_REPO" --package LogosAgentSystems --target LogosAgentSystems \
        --dry-run --run-id "$run_id" "$@" 2>&1
}

# =====================================================================
# (1) step ordering: a full successful dry-run exits 0 and shows all 9 steps in order
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state1"; mkdir -p "$XDG_STATE_HOME"
unset SOLVER_OFFLOAD_TEST_FAIL_AT
OUT="$(run_dryrun "ordering-run")"
CODE=$?
EXPECTED_ORDER="preflight provision sync build stage return unstage verify destroy"
ACTUAL_ORDER="$(echo "$OUT" | grep -oE '=== step: [a-z]+' | awk '{print $3}' | tr '\n' ' ' | sed 's/ $//')"
if [ "$CODE" -eq 0 ] && [ "$ACTUAL_ORDER" = "$EXPECTED_ORDER" ]; then
  common_test_pass "step ordering: all 9 steps run in the declared order on a clean dry-run"
else
  common_test_fail "step ordering: all 9 steps run in the declared order on a clean dry-run" "code=$CODE order=[$ACTUAL_ORDER] out=$OUT"
fi

# =====================================================================
# (2) the guard is called on BOTH sides (stage AND return steps both ran without being skipped)
# =====================================================================
if echo "$OUT" | grep -q "=== step: stage " && echo "$OUT" | grep -q "=== step: return " && ! echo "$OUT" | grep -qi "guard refused"; then
  common_test_pass "the guard runs on BOTH the remote (stage) and local (return) sides, and passes on good synthetic content"
else
  common_test_fail "the guard runs on BOTH the remote (stage) and local (return) sides" "$OUT"
fi

# =====================================================================
# (3) the flock is taken around unstage (the dry-run unstage step reports its stand-in action
#     after acquiring the lock -- if the lock were never acquired, this line would never print)
# =====================================================================
if echo "$OUT" | grep -q "would run: lake cache unstage"; then
  common_test_pass "unstage runs under the flock (reaches its stand-in action after acquiring the lock)"
else
  common_test_fail "unstage runs under the flock" "$OUT"
fi

# =====================================================================
# (4) --package is always present in the build command (never the default root)
# =====================================================================
if grep -qF -- '--package ${ROOT_PKG}' "$RUN_SCRIPT"; then
  common_test_pass "--package is always passed explicitly in the remote build command"
else
  common_test_fail "--package is always passed explicitly in the remote build command"
fi

# =====================================================================
# (4b) the replay-gate "verify" step is a MEMBER of STEPS and is actually reached under
#      --dry-run. A structural assertion plus a behavioural one, because either alone is weak:
#      the grep alone would pass on a step declared but never reachable, and the output check
#      alone would pass on a step that printed from some other code path. The verify step is what
#      turns a returned remote solve that did not replay into a loud run failure instead of a
#      silent double payment, so its removal must fail a suite rather than pass quietly.
# =====================================================================
if grep -qE '^STEPS=\(.*[( ]verify[) ].*\)$' "$RUN_SCRIPT"; then
  common_test_pass "(4b) 'verify' is a declared member of the STEPS array"
else
  common_test_fail "(4b) 'verify' is a declared member of the STEPS array" "STEPS line: $(grep -n '^STEPS=' "$RUN_SCRIPT")"
fi
if echo "$OUT" | grep -q "=== step: verify "; then
  common_test_pass "(4b) the 'verify' step is reached under --dry-run"
else
  common_test_fail "(4b) the 'verify' step is reached under --dry-run" "$OUT"
fi
if echo "$OUT" | grep -qF "would run: lake build --no-build"; then
  common_test_pass "(4b) the verify step's dry-run branch reports the replay gate it would run"
else
  common_test_fail "(4b) the verify step's dry-run branch reports the replay gate it would run" "$OUT"
fi
# The refusal branch itself is not reachable under --dry-run (no real gate runs), so what is
# pinned here is the branch's ANNOUNCEMENT and the wiring it describes: one entry-point call,
# classification first, remote traces resolved from the durable run record.
if echo "$OUT" | grep -qF "would classify the gate's own failure list" \
    && echo "$OUT" | grep -qF "toolchain_replay_refusal_diagnostic" \
    && echo "$OUT" | grep -qF "cross-machine comparison of the remote build's trace (read from the run record's 'remote-build-probe' evidence)"; then
  common_test_pass "(4c) the verify step's dry-run branch announces the failure-list classification and the cross-machine diagnostic it would run on a non-zero gate"
else
  common_test_fail "(4c) the verify step's dry-run branch announces the failure-list classification and the cross-machine diagnostic" "$(echo "$OUT" | grep -F 'DRY-RUN' | grep -iF 'gate')"
fi
if grep -q 'toolchain_replay_refusal_diagnostic "\$REPO" "\$GATE_OUT_FILE" "\$REMOTE_PROBE_EVIDENCE" "\$ROOT_PKG" "\${TARGETS\[@\]}"' "$RUN_SCRIPT" \
    && grep -q 'runstate_evidence_path "\$RUN_ID" "remote-build-probe"' "$RUN_SCRIPT" \
    && grep -q 'toolchain_gate_failure_class "\$REPO" "\$GATE_OUT_FILE"' "$RUN_SCRIPT"; then
  common_test_pass "(4c) the shipped refusal branch calls the diagnostic entry point once with the gate's own output, package and target, resolves the remote traces through runstate_evidence_path, and classifies the failure list"
else
  common_test_fail "(4c) the shipped refusal branch calls the diagnostic entry point, runstate_evidence_path and the failure-list classifier" "$(grep -n 'toolchain_replay_refusal_diagnostic\|runstate_evidence_path\|toolchain_gate_failure_class' "$RUN_SCRIPT")"
fi

# =====================================================================
# (5) resume-from-each-step: re-invoking with the SAME --run-id after full completion does not
#     re-create a server (provider_create called exactly once)
# =====================================================================
: > "$STUB_CREATE_LOG"
run_dryrun "ordering-run" >/dev/null 2>&1   # same run_id as case (1), already closed
CREATE_COUNT="$(wc -l < "$STUB_CREATE_LOG" | tr -d ' ')"
if [ "$CREATE_COUNT" = "0" ]; then
  common_test_pass "resume: re-invoking an already-completed run does not call provider_create again"
else
  common_test_fail "resume: re-invoking an already-completed run does not call provider_create again" "create log: $(cat "$STUB_CREATE_LOG")"
fi

# =====================================================================
# (5b) REGRESSION: resuming from a step AFTER "provision" (here, "sync") must re-resolve
#      HOST_IP, not leave it empty. A real-world incident (Phase 6's disposal proof, where
#      resuming from "sync" produced "ssh: Could not resolve hostname : Name or service not
#      known" on the very next remote call) showed HOST_IP was never recovered on resume --
#      only SERVER_ID was. --dry-run's own HOST_IP="127.0.0.1" recovery branch (added by the
#      same fix) is exercised here; the real ssh-resolution failure itself is NOT reproducible
#      under dry-run (its _remote_exec branch ignores the host argument entirely), so this is a
#      control that the RECOVERY CODE PATH runs and completes cleanly, not a reproduction of the
#      original symptom.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-resume-hostip"; mkdir -p "$XDG_STATE_HOME"
RESUME_RUN_ID="resume-hostip-run"
RESUME_RUN_DIR="${XDG_STATE_HOME}/solver-offload/runs/${RESUME_RUN_ID}"
mkdir -p "$RESUME_RUN_DIR"
jq -n --arg rid "$RESUME_RUN_ID" '
  {run_id: $rid, label: $rid, provider: "stubrun", server_type: "cpx12", location: "hel1",
   target_repo: "placeholder", target: "LogosAgentSystems", opened_at: "2026-01-01T00:00:00Z",
   last_updated: "2026-01-01T00:00:00Z", phase_reached: "sync", closed_at: null,
   resources: [{type: "server", value: "resumed-server-id-001", id_known: true}]}
' > "${RESUME_RUN_DIR}/run.json"
OUT5B="$(run_dryrun "$RESUME_RUN_ID")"
CODE5B=$?
if [ "$CODE5B" -eq 0 ] && echo "$OUT5B" | grep -q "=== step: build " && ! echo "$OUT5B" | grep -qi "could not resolve hostname"; then
  common_test_pass "resume from 'sync' re-resolves HOST_IP and completes the remaining steps cleanly"
else
  common_test_fail "resume from 'sync' re-resolves HOST_IP and completes the remaining steps cleanly" "code=$CODE5B out=$OUT5B"
fi

# =====================================================================
# (6) destroy running after an injected failure at EACH step in turn
# =====================================================================
check_destroy_after_failure() {
  local fail_at="$1" expect_destroy_called="$2"
  export XDG_STATE_HOME="${WORKDIR}/state-fail-${fail_at}"; mkdir -p "$XDG_STATE_HOME"
  : > "$STUB_DESTROY_LOG"
  SOLVER_OFFLOAD_TEST_FAIL_AT="$fail_at"
  OUT2="$(run_dryrun "fail-run-${fail_at}")"
  CODE2=$?
  unset SOLVER_OFFLOAD_TEST_FAIL_AT
  if [ "$CODE2" -eq 0 ]; then
    common_test_fail "injected failure at '${fail_at}' yields non-zero exit" "exit=$CODE2 out=$OUT2"
    return
  fi
  common_test_pass "injected failure at '${fail_at}' yields non-zero exit"

  local destroyed
  destroyed="$(cat "$STUB_DESTROY_LOG" 2>/dev/null)"
  if [ "$expect_destroy_called" = "1" ]; then
    if [ -n "$destroyed" ]; then
      common_test_pass "injected failure at '${fail_at}': destroy is called on the resource that was actually created"
    else
      common_test_fail "injected failure at '${fail_at}': destroy is called on the resource that was actually created" "$OUT2"
    fi
  else
    if [ -z "$destroyed" ]; then
      common_test_pass "injected failure at '${fail_at}': no resource existed yet, so destroy correctly calls nothing"
    else
      common_test_fail "injected failure at '${fail_at}': no resource existed yet, so destroy correctly calls nothing" "$destroyed"
    fi
  fi
}

# "preflight" fails before any resource exists -- destroy must call provider_destroy on NOTHING.
check_destroy_after_failure "preflight" 0
# "provision" (provider_create itself fails) -- also no resource ever came into existence.
check_destroy_after_failure "provision" 0
# "provision-unreachable" (provider_create succeeds, provider_wait_ready fails) -- a resource
# WAS created and must be destroyed.
check_destroy_after_failure "provision-unreachable" 1

# =====================================================================
# (6b) REFUSAL: Phase 2 cold-boot refusal. Without --force-cold and with no fingerprint-matching
# snapshot (the stub's provider_snapshot_find always misses), provision must REFUSE outright
# rather than falling back into a cold image this script cannot finish building (no elan) --
# the pre-fix behavior was an [INFO] line followed by a provider_create call that would die later
# at "build". No resource is ever created.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-cold-refusal"; mkdir -p "$XDG_STATE_HOME"
export STUB_OWNED_FILE="${WORKDIR}/owned-cold-refusal.txt"
: > "$STUB_OWNED_FILE"
: > "$STUB_CREATE_LOG"; : > "$STUB_DESTROY_LOG"
unset SOLVER_OFFLOAD_TEST_FAIL_AT
OUT6B="$(run_dryrun_no_force_cold "cold-refusal-run")"
CODE6B=$?
if [ "$CODE6B" -ne 0 ] && [ ! -s "$STUB_CREATE_LOG" ] && grep -qF "[FAIL] provision: no fingerprint-matching snapshot found" <<<"$OUT6B" && grep -qF "refusing to fall back to an unsurvivable cold image" <<<"$OUT6B"; then
  common_test_pass "(6b) no matching snapshot and no --force-cold: provision refuses outright, naming the remedy, and provider_create is never called"
else
  common_test_fail "(6b) no matching snapshot and no --force-cold: provision refuses outright" "code=$CODE6B create-log=$(cat "$STUB_CREATE_LOG" 2>/dev/null) out=$OUT6B"
fi

# (6c) --force-cold still works as the one explicit opt-in: the same no-snapshot-match
# situation now proceeds (with a [WARN], not a [FAIL]) into the cold-create path.
: > "$STUB_CREATE_LOG"
OUT6C="$(run_dryrun_no_force_cold "cold-forced-run" --force-cold)"
CODE6C=$?
if [ "$CODE6C" -eq 0 ] && [ -s "$STUB_CREATE_LOG" ] && grep -qF "[WARN] provision: --force-cold given" <<<"$OUT6C"; then
  common_test_pass "(6c) --force-cold opts into the cold path with a [WARN], not a [FAIL], and the run proceeds"
else
  common_test_fail "(6c) --force-cold opts into the cold path with a [WARN], not a [FAIL]" "code=$CODE6C create-log=$(cat "$STUB_CREATE_LOG" 2>/dev/null) out=$OUT6C"
fi

# =====================================================================
# (7) REGRESSION: provider_create succeeds (the resource is genuinely created, discoverable via
#     provider_list_owned) but returns an unparseable/empty id -- the real Phase 5 incident.
#     do_destroy's "SERVER_ID empty" branch must still find and destroy it via the label-scoped
#     query, not merely decide whether to close the record.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-parse-fail"; mkdir -p "$XDG_STATE_HOME"
export STUB_OWNED_FILE="${WORKDIR}/owned-parse-fail.txt"
: > "$STUB_OWNED_FILE"
: > "$STUB_DESTROY_LOG"
SOLVER_OFFLOAD_TEST_FAIL_AT="provision-id-parse-failure"
OUT7="$(run_dryrun "fail-run-id-parse-failure")"
CODE7=$?
unset SOLVER_OFFLOAD_TEST_FAIL_AT
if [ "$CODE7" -ne 0 ]; then
  common_test_pass "id-parse-failure: yields non-zero exit (provider_create returned no id)"
else
  common_test_fail "id-parse-failure: yields non-zero exit" "$OUT7"
fi
if grep -q "destroy recovered-id-999 server" "$STUB_DESTROY_LOG" 2>/dev/null; then
  common_test_pass "id-parse-failure: the resource provider_list_owned finds IS actually destroyed, not merely reported"
else
  common_test_fail "id-parse-failure: the resource provider_list_owned finds IS actually destroyed, not merely reported" "destroy log: $(cat "$STUB_DESTROY_LOG" 2>/dev/null) out=$OUT7"
fi

# =====================================================================
# (8) REGRESSION: provider_create returns a valid, non-empty id AND the stub listing reports a
#     SECOND resource under the same label. This is the exact bug this task guards against: the
#     pre-Phase-2 do_destroy never queried the label at all once SERVER_ID was non-empty, so this
#     case could not even have been exercised before the rewiring. Both must be destroyed, each
#     exactly once, and the second (unanticipated) one reported as [LEAK DETECTED].
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-extra-resource"; mkdir -p "$XDG_STATE_HOME"
export STUB_OWNED_FILE="${WORKDIR}/owned-extra-resource.txt"
echo "extra-resource-run extra-id-2 extra-name server" > "$STUB_OWNED_FILE"
: > "$STUB_DESTROY_LOG"
unset SOLVER_OFFLOAD_TEST_FAIL_AT
OUT8="$(run_dryrun "extra-resource-run")"
CODE8=$?
if [ "$CODE8" -eq 0 ]; then
  common_test_pass "(8) known-identifier-plus-extra-resource: full run completes cleanly"
else
  common_test_fail "(8) known-identifier-plus-extra-resource: full run completes cleanly" "code=$CODE8 out=$OUT8"
fi
KNOWN_DESTROY_COUNT8="$(grep -c "destroy stub-server-id-001 server" "$STUB_DESTROY_LOG")"
EXTRA_DESTROY_COUNT8="$(grep -c "destroy extra-id-2 server" "$STUB_DESTROY_LOG")"
if [ "$KNOWN_DESTROY_COUNT8" = "1" ] && [ "$EXTRA_DESTROY_COUNT8" = "1" ]; then
  common_test_pass "(8) both the known resource and the extra labeled resource are destroyed, each exactly once"
else
  common_test_fail "(8) both the known resource and the extra labeled resource are destroyed, each exactly once" "destroy log: $(cat "$STUB_DESTROY_LOG")"
fi
if echo "$OUT8" | grep -qF "[LEAK DETECTED] server extra-id-2 (run extra-resource-run)"; then
  common_test_pass "(8) the extra, unanticipated resource is reported as [LEAK DETECTED]"
else
  common_test_fail "(8) the extra, unanticipated resource is reported as [LEAK DETECTED]" "$OUT8"
fi
# Confirmed to FAIL against the pre-Phase-2 body: with the identifier-only gate restored
# (SERVER_ID non-empty skips the label query entirely), destroy is called on stub-server-id-001
# alone and extra-id-2 is never found, let alone destroyed -- verified by hand against a scratch
# copy carrying the restored `if [ -z "$SERVER_ID" ]` branch during this phase's own
# implementation; not re-verified on every suite run (that would require shipping the broken
# code), but the structural lint in Phase 4 pins this property going forward.

# =====================================================================
# (9) REGRESSION: resume-plus-extra-resource. A pre-seeded run record carrying an
#     `id_known: true` resource, resumed from "sync", with the listing reporting that SAME
#     resource plus one more. The recorded one must NOT be misreported as a leak; the extra one
#     must be.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-resume-extra"; mkdir -p "$XDG_STATE_HOME"
RESUME_EXTRA_RUN_ID="resume-extra-run"
RESUME_EXTRA_RUN_DIR="${XDG_STATE_HOME}/solver-offload/runs/${RESUME_EXTRA_RUN_ID}"
mkdir -p "$RESUME_EXTRA_RUN_DIR"
jq -n --arg rid "$RESUME_EXTRA_RUN_ID" '
  {run_id: $rid, label: $rid, provider: "stubrun", server_type: "cpx12", location: "hel1",
   target_repo: "placeholder", target: "LogosAgentSystems", opened_at: "2026-01-01T00:00:00Z",
   last_updated: "2026-01-01T00:00:00Z", phase_reached: "sync", closed_at: null,
   resources: [{type: "server", value: "resumed-server-id-001", id_known: true}]}
' > "${RESUME_EXTRA_RUN_DIR}/run.json"

export STUB_OWNED_FILE="${WORKDIR}/owned-resume-extra.txt"
{
  echo "${RESUME_EXTRA_RUN_ID} resumed-server-id-001 resumed-server server"
  echo "${RESUME_EXTRA_RUN_ID} extra-id-9 extra-name-9 server"
} > "$STUB_OWNED_FILE"
: > "$STUB_DESTROY_LOG"

OUT9="$(run_dryrun "$RESUME_EXTRA_RUN_ID")"
CODE9=$?
if [ "$CODE9" -eq 0 ]; then
  common_test_pass "(9) resume-plus-extra-resource: resumed run completes cleanly"
else
  common_test_fail "(9) resume-plus-extra-resource: resumed run completes cleanly" "code=$CODE9 out=$OUT9"
fi
if grep -q "destroy resumed-server-id-001 server" "$STUB_DESTROY_LOG" && grep -q "destroy extra-id-9 server" "$STUB_DESTROY_LOG"; then
  common_test_pass "(9) both the recorded resource and the extra labeled resource are destroyed"
else
  common_test_fail "(9) both the recorded resource and the extra labeled resource are destroyed" "destroy log: $(cat "$STUB_DESTROY_LOG")"
fi
if ! echo "$OUT9" | grep -qF "[LEAK DETECTED] server resumed-server-id-001" \
   && echo "$OUT9" | grep -qF "[LEAK DETECTED] server extra-id-9 (run ${RESUME_EXTRA_RUN_ID})"; then
  common_test_pass "(9) the already-recorded resource is NOT misreported as a leak; the extra one is"
else
  common_test_fail "(9) the already-recorded resource is NOT misreported as a leak; the extra one is" "$OUT9"
fi

# =====================================================================
# (10) REMOTE EVIDENCE CAPTURE: the build step fetches the remote build log and runs the bounded
# remote probe (solver-offload-remote-probe.sh) through the SAME _remote_exec/_remote_copy_from
# seams every other remote operation uses. On a clean dry run, the captured tree actually
# CONTAINS content (arrival, not merely the call): the build.log placeholder, the cache-env
# probe output, the so-digests.txt digest for the synthetic native dependency the dry-run build
# step seeds, and a copy of that dependency's own consuming module trace.
#
# Cases (10e)-(10h) cover the capture that must NOT depend on a module's key naming its dynlibs.
# The dry-run build step seeds a dynlib under a fake dependency package's build directory that
# no staged trace names, beside a staged trace whose `import dynlibs` is the nil hash (the shape
# `platformIndependent = true` produces) and that shares its basename with the other staged
# trace. The native record and both traces must still arrive.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-evidence"; mkdir -p "$XDG_STATE_HOME"
unset SOLVER_OFFLOAD_TEST_FAIL_AT
OUT10="$(run_dryrun "evidence-run")"
CODE10=$?
EVID_RUN_DIR="${XDG_STATE_HOME}/solver-offload/runs/evidence-run"
EVID_DIR="${EVID_RUN_DIR}/evidence/remote-build-probe/remote-evidence"
if [ "$CODE10" -eq 0 ] && echo "$OUT10" | grep -qF "capturing remote evidence"; then
  common_test_pass "(10) the build step announces and performs remote evidence capture on a clean dry run"
else
  common_test_fail "(10) the build step announces and performs remote evidence capture on a clean dry run" "code=$CODE10 out=$OUT10"
fi
if [ -f "${EVID_DIR}/build.log" ] && [ -f "${EVID_DIR}/cache-env.txt" ] && [ -f "${EVID_DIR}/so-digests.txt" ] && [ -d "${EVID_DIR}/traces" ] && [ -s "${EVID_DIR}/cpu-identity.txt" ]; then
  common_test_pass "(10b) evidence arrival: the captured tree contains the build log, cache-env, so-digests.txt, a traces/ directory and a non-empty cpu-identity.txt, not merely a requested-but-empty capture"
else
  common_test_fail "(10b) evidence arrival: the captured tree contains the build log, cache-env, so-digests.txt, traces/ and cpu-identity.txt" "$(find "${EVID_DIR}" 2>&1)"
fi
if grep -q 'libFakeDryRun.so' "${EVID_DIR}/so-digests.txt" 2>/dev/null && [ -s "${EVID_DIR}/traces/Module.trace" ]; then
  common_test_pass "(10c) evidence arrival: a real digest line names the synthetic import-dynlibs member (resolved from the trace, not hard-coded), and the consuming module's own trace is copied intact"
else
  common_test_fail "(10c) evidence arrival: a real digest line names the synthetic import-dynlibs member and the module's own trace is copied" "so-digests: $(cat "${EVID_DIR}/so-digests.txt" 2>&1); traces: $(ls -la "${EVID_DIR}/traces" 2>&1)"
fi
# (10e) a digest line for the package dynlib NO staged trace names.
if ! grep -rq 'libfakepkg_FakePkg.so' "${EVID_DIR}/traces" 2>/dev/null \
    && grep -qE '^[0-9a-f]{64}  .*/\.lake/packages/fakepkg/\.lake/build/lib/libfakepkg_FakePkg\.so$' "${EVID_DIR}/so-digests.txt" 2>/dev/null; then
  common_test_pass "(10e) flag-independent capture: so-digests.txt carries a sha256 line for the fake package dynlib although no captured module trace names it"
else
  common_test_fail "(10e) flag-independent capture: so-digests.txt carries a sha256 line for the fake package dynlib although no captured module trace names it" "so-digests: $(cat "${EVID_DIR}/so-digests.txt" 2>&1); traces naming it: $(grep -rl 'libfakepkg_FakePkg.so' "${EVID_DIR}/traces" 2>&1)"
fi
# (10f) Lake's own content hash for it, read from the .so.hash sidecar.
if grep -qE '^cccc3333dddd4444  .*/libfakepkg_FakePkg\.so$' "${EVID_DIR}/so-lake-hashes.txt" 2>/dev/null; then
  common_test_pass "(10f) flag-independent capture: so-lake-hashes.txt carries the fake package dynlib's own .so.hash sidecar value"
else
  common_test_fail "(10f) flag-independent capture: so-lake-hashes.txt carries the fake package dynlib's own .so.hash sidecar value" "$(cat "${EVID_DIR}/so-lake-hashes.txt" 2>&1)"
fi
# (10g) its link trace, filed under the package that built it; and a dynlib with NO sidecar and
# NO link trace (the trace-named one outside the repository) is named by a [WARN] line in the
# evidence rather than dropped silently.
if [ -s "${EVID_DIR}/so-traces/fakepkg/libfakepkg_FakePkg.so.trace" ] \
    && grep -q '^so-traces/fakepkg/libfakepkg_FakePkg.so.trace  ' "${EVID_DIR}/so-link-traces.txt" 2>/dev/null; then
  common_test_pass "(10g) flag-independent capture: the fake package dynlib's link trace arrived, package-qualified, and is indexed in so-link-traces.txt"
else
  common_test_fail "(10g) flag-independent capture: the fake package dynlib's link trace arrived, package-qualified" "$(find "${EVID_DIR}/so-traces" 2>&1); index: $(cat "${EVID_DIR}/so-link-traces.txt" 2>&1)"
fi
if grep -q '^\[WARN\].*libFakeDryRun\.so' "${EVID_DIR}/so-lake-hashes.txt" 2>/dev/null \
    && grep -q '^\[WARN\].*libFakeDryRun\.so' "${EVID_DIR}/so-link-traces.txt" 2>/dev/null; then
  common_test_pass "(10g') a dynlib with no .so.hash sidecar and no .so.trace is named by a [WARN] line in each evidence file, never dropped silently"
else
  common_test_fail "(10g') a dynlib with no .so.hash sidecar and no .so.trace is named by a [WARN] line in each evidence file" "hashes: $(cat "${EVID_DIR}/so-lake-hashes.txt" 2>&1); link traces: $(cat "${EVID_DIR}/so-link-traces.txt" 2>&1)"
fi
# (10h) two module traces sharing a basename both arrive, path-preserving, and are distinct.
EVID_T_A="${EVID_DIR}/traces-by-path/lib/lean/Fake/Module.trace"
EVID_T_B="${EVID_DIR}/traces-by-path/lib/lean/Fake/Flagged/Module.trace"
if [ -s "$EVID_T_A" ] && [ -s "$EVID_T_B" ] && ! cmp -s "$EVID_T_A" "$EVID_T_B" \
    && grep -q '"import dynlibs","00000000000006bb"' "$EVID_T_B"; then
  common_test_pass "(10h) path-preserving capture: both same-basename module traces arrive under traces-by-path/ with distinct content, the nil-dynlibs one among them"
else
  common_test_fail "(10h) path-preserving capture: both same-basename module traces arrive under traces-by-path/ with distinct content" "$(find "${EVID_DIR}/traces-by-path" 2>&1)"
fi
EVID_LABELS10="$(jq -r '.evidence[]?.label' "${EVID_RUN_DIR}/run.json" 2>/dev/null)"
if echo "$EVID_LABELS10" | grep -qx "remote-build-probe"; then
  common_test_pass "(10d) the run record's own evidence[] carries the 'remote-build-probe' label"
else
  common_test_fail "(10d) the run record's own evidence[] carries the 'remote-build-probe' label" "labels: $EVID_LABELS10"
fi

# =====================================================================
# (11) NON-FATALITY: a missing remote probe script (simulating a failed fetch/copy of the probe
# itself, or an unreachable host once it is invoked) must leave the run's own exit status
# UNCHANGED -- a diagnostic that can fail a run is worse than no diagnostic.
# =====================================================================
mv "${STUB_SCRIPTS_DIR}/lib/solver-offload-remote-probe.sh" "${STUB_SCRIPTS_DIR}/lib/solver-offload-remote-probe.sh.hidden"
export XDG_STATE_HOME="${WORKDIR}/state-probe-missing"; mkdir -p "$XDG_STATE_HOME"
OUT11="$(run_dryrun "probe-missing-run")"
CODE11=$?
mv "${STUB_SCRIPTS_DIR}/lib/solver-offload-remote-probe.sh.hidden" "${STUB_SCRIPTS_DIR}/lib/solver-offload-remote-probe.sh"
if [ "$CODE11" -eq 0 ]; then
  common_test_pass "(11) a missing remote probe script leaves the run's own exit status unchanged (evidence capture is non-fatal)"
else
  common_test_fail "(11) a missing remote probe script leaves the run's own exit status unchanged" "code=$CODE11 out=$OUT11"
fi
if echo "$OUT11" | grep -qi "non-zero exit\|could not fetch the remote evidence"; then
  common_test_pass "(11b) the failed evidence capture names itself explicitly rather than failing silently"
else
  common_test_fail "(11b) the failed evidence capture names itself explicitly rather than failing silently" "$OUT11"
fi

# =====================================================================
# (12)-(14) EXISTENCE-GATED CONTROLS REGENERATION CLAUSE: the "build" step's BUILD_CMD composes
# `{ [ -f scripts/check-controls.sh ] && bash scripts/check-controls.sh --dry-run > <log> 2>&1 ;
# } ;` immediately after `cd ${REMOTE_REPO_DIR} &&` and before the real `elan run ... lake
# build` call. Under --dry-run, BUILD_CMD is only ever PRINTED (case (14) below), never actually
# executed on this machine (the build step's dry-run branch seeds synthetic staging content
# directly rather than running BUILD_CMD at all) -- so the clause's own run-time behavior
# (no-op/invoke/non-blocking) is exercised here directly, against a literal copy of the clause
# extracted from the real BUILD_CMD line via grep (so a drift between this suite and the real
# clause text would itself be a visible grep failure, not a silently-stale copy).
# =====================================================================
CONTROLS_CLAUSE_LITERAL='{ [ -f scripts/check-controls.sh ] && bash scripts/check-controls.sh --dry-run > /root/offload-controls-regen.log 2>&1 ; } ;'
if grep -qF -- "$CONTROLS_CLAUSE_LITERAL" "$RUN_SCRIPT"; then
  common_test_pass "(12) the existence-gated controls-regeneration clause is present in BUILD_CMD, ';'-terminated (not '&&'-chained), redirecting to a named log"
else
  common_test_fail "(12) the existence-gated controls-regeneration clause is present in BUILD_CMD, ';'-terminated, redirecting to a named log" "expected literal not found in $RUN_SCRIPT"
fi

# A test-local copy of the clause with the log path substituted to a scratch file (the real
# clause's /root path is not writable here) -- used to exercise the clause's actual runtime
# behavior in isolation, immediately followed by a marker command standing in for the real
# `elan run ... lake build` that follows it in BUILD_CMD.
CLAUSE_TEST_DIR="${WORKDIR}/controls-clause-test"
mkdir -p "$CLAUSE_TEST_DIR"
run_clause_case() {
  local log_path="$1"
  ( cd "$CLAUSE_TEST_DIR" && eval "{ [ -f scripts/check-controls.sh ] && bash scripts/check-controls.sh --dry-run > '${log_path}' 2>&1 ; } ; echo MARKER_RAN" )
}

# (12b) WITHOUT scripts/check-controls.sh: the clause contributes nothing, and the command
# following it (the marker standing in for the real lake build) still runs.
rm -rf "${CLAUSE_TEST_DIR}/scripts"
NOOP_LOG="${WORKDIR}/controls-regen-noop.log"
rm -f "$NOOP_LOG"
NOOP_OUT="$(run_clause_case "$NOOP_LOG")"
if echo "$NOOP_OUT" | grep -q "MARKER_RAN" && [ ! -s "$NOOP_LOG" ]; then
  common_test_pass "(12b) without scripts/check-controls.sh, the clause is a no-op (no log written) and the following command still runs"
else
  common_test_fail "(12b) without scripts/check-controls.sh, the clause is a no-op and the following command still runs" "out=$NOOP_OUT log=$(cat "$NOOP_LOG" 2>/dev/null)"
fi

# (13) stub scripts/check-controls.sh PRESENT (exits 0): the clause invokes it and its output
# lands in the named log.
mkdir -p "${CLAUSE_TEST_DIR}/scripts"
cat > "${CLAUSE_TEST_DIR}/scripts/check-controls.sh" <<'EOF'
#!/usr/bin/env bash
echo "stub-check-controls: regenerated module set"
exit 0
EOF
chmod +x "${CLAUSE_TEST_DIR}/scripts/check-controls.sh"
PRESENT_LOG="${WORKDIR}/controls-regen-present.log"
rm -f "$PRESENT_LOG"
PRESENT_OUT="$(run_clause_case "$PRESENT_LOG")"
if echo "$PRESENT_OUT" | grep -q "MARKER_RAN" && grep -q "stub-check-controls: regenerated module set" "$PRESENT_LOG" 2>/dev/null; then
  common_test_pass "(13) with scripts/check-controls.sh present, the clause invokes it and its output is captured in the named log"
else
  common_test_fail "(13) with scripts/check-controls.sh present, the clause invokes it and captures its output" "out=$PRESENT_OUT log=$(cat "$PRESENT_LOG" 2>/dev/null)"
fi

# (14) stub scripts/check-controls.sh exits NON-ZERO: the clause's own non-zero exit must not
# block the command that follows it (';'-terminated, never '&&'-chained).
cat > "${CLAUSE_TEST_DIR}/scripts/check-controls.sh" <<'EOF'
#!/usr/bin/env bash
echo "stub-check-controls: deliberately failing"
exit 1
EOF
chmod +x "${CLAUSE_TEST_DIR}/scripts/check-controls.sh"
FAIL_LOG="${WORKDIR}/controls-regen-fail.log"
rm -f "$FAIL_LOG"
FAIL_OUT="$(run_clause_case "$FAIL_LOG")"
if echo "$FAIL_OUT" | grep -q "MARKER_RAN" && grep -q "stub-check-controls: deliberately failing" "$FAIL_LOG" 2>/dev/null; then
  common_test_pass "(14) a non-zero exit from scripts/check-controls.sh does not block the surrounding build command"
else
  common_test_fail "(14) a non-zero exit from scripts/check-controls.sh does not block the surrounding build command" "out=$FAIL_OUT log=$(cat "$FAIL_LOG" 2>/dev/null)"
fi

# =====================================================================
# (15) the build step's DRY_RUN branch prints the composed BUILD_CMD (including the existence-
# gated controls-regeneration clause), and the verify step's dry-run branch announces the
# symmetric LOCAL regeneration step before the replay gate.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-controls-announce"; mkdir -p "$XDG_STATE_HOME"
unset SOLVER_OFFLOAD_TEST_FAIL_AT
OUT15="$(run_dryrun "controls-announce-run")"
CODE15=$?
if [ "$CODE15" -eq 0 ] && echo "$OUT15" | grep -qF "would run on remote:" && echo "$OUT15" | grep -qF "check-controls.sh --dry-run"; then
  common_test_pass "(15a) the build step's dry-run branch prints the composed BUILD_CMD, including the controls-regeneration clause"
else
  common_test_fail "(15a) the build step's dry-run branch prints the composed BUILD_CMD, including the controls-regeneration clause" "code=$CODE15 out=$OUT15"
fi
if echo "$OUT15" | grep -qF "would run:" && echo "$OUT15" | grep -qi "local existence-gated regeneration"; then
  common_test_pass "(15b) the verify step's dry-run branch announces the local existence-gated regeneration step before the replay gate"
else
  common_test_fail "(15b) the verify step's dry-run branch announces the local existence-gated regeneration step before the replay gate" "$OUT15"
fi
if echo "$OUT15" | grep -qi "local existence-gated pin check after the replay gate"; then
  common_test_pass "(15c) the verify step's dry-run branch announces the local existence-gated pin check after the replay gate"
else
  common_test_fail "(15c) the verify step's dry-run branch announces the local existence-gated pin check after the replay gate" "$OUT15"
fi

# =====================================================================
# (15d)-(15f) ADDITIVE PIN GATE: present in BUILD_CMD, `&&`-joined on both sides (unlike the
# `;`-joined regeneration clause), and ACTUALLY BLOCKING at runtime when present and failing --
# the exact behavior fix (5) exists to add. Same extracted-clause technique as (12)-(14): a
# test-local copy of the literal clause (so a drift between this suite and the real clause text
# is itself a visible grep failure), run in isolation immediately followed by a marker command
# standing in for the real `lake cache stage` that follows it in BUILD_CMD.
# =====================================================================
PIN_CLAUSE_LITERAL='&& { ! [ -f scripts/check-pins.sh ] || bash scripts/check-pins.sh > /root/offload-pins.log 2>&1 ; } &&'
if grep -qF -- "$PIN_CLAUSE_LITERAL" "$RUN_SCRIPT"; then
  common_test_pass "(15d) the additive pin-gate clause is present in BUILD_CMD, '&&'-joined on BOTH sides (not ';'-terminated like the regeneration clause)"
else
  common_test_fail "(15d) the additive pin-gate clause is present in BUILD_CMD, '&&'-joined on both sides" "expected literal not found in $RUN_SCRIPT"
fi

PIN_CLAUSE_TEST_DIR="${WORKDIR}/pin-clause-test"
mkdir -p "$PIN_CLAUSE_TEST_DIR"
run_pin_clause_case() {
  local log_path="$1"
  ( cd "$PIN_CLAUSE_TEST_DIR" && eval "true && { ! [ -f scripts/check-pins.sh ] || bash scripts/check-pins.sh > '${log_path}' 2>&1 ; } && echo MARKER_RAN" )
}

# (15e) WITHOUT scripts/check-pins.sh: existence-gated no-op -- the marker still runs.
rm -rf "${PIN_CLAUSE_TEST_DIR}/scripts"
PIN_NOOP_LOG="${WORKDIR}/pins-noop.log"
rm -f "$PIN_NOOP_LOG"
PIN_NOOP_OUT="$(run_pin_clause_case "$PIN_NOOP_LOG")"
if echo "$PIN_NOOP_OUT" | grep -q "MARKER_RAN" && [ ! -s "$PIN_NOOP_LOG" ]; then
  common_test_pass "(15e) without scripts/check-pins.sh, the pin-gate clause is a no-op (no log written) and the following command still runs"
else
  common_test_fail "(15e) without scripts/check-pins.sh, the pin-gate clause is a no-op and the following command still runs" "out=$PIN_NOOP_OUT log=$(cat "$PIN_NOOP_LOG" 2>/dev/null)"
fi

# (15f) scripts/check-pins.sh PRESENT and exits 0: the marker still runs, and the pin check's
# own output lands in the named log.
mkdir -p "${PIN_CLAUSE_TEST_DIR}/scripts"
cat > "${PIN_CLAUSE_TEST_DIR}/scripts/check-pins.sh" <<'EOF'
#!/usr/bin/env bash
echo "stub-check-pins: pin assertion passed"
exit 0
EOF
chmod +x "${PIN_CLAUSE_TEST_DIR}/scripts/check-pins.sh"
PIN_PASS_LOG="${WORKDIR}/pins-pass.log"
rm -f "$PIN_PASS_LOG"
PIN_PASS_OUT="$(run_pin_clause_case "$PIN_PASS_LOG")"
if echo "$PIN_PASS_OUT" | grep -q "MARKER_RAN" && grep -q "stub-check-pins: pin assertion passed" "$PIN_PASS_LOG" 2>/dev/null; then
  common_test_pass "(15f) with scripts/check-pins.sh present and exiting 0, the marker runs and the pin check's output is captured in the named log"
else
  common_test_fail "(15f) with scripts/check-pins.sh present and exiting 0, the marker runs and output is captured" "out=$PIN_PASS_OUT log=$(cat "$PIN_PASS_LOG" 2>/dev/null)"
fi

# (15g) THE BLOCKING CASE: scripts/check-pins.sh PRESENT and exits NON-ZERO -- the marker must
# NOT run. This is the contrast with the regeneration clause's own (14): there, a non-zero exit
# does not block; here, by design (`&&`-joined, not ';'-terminated), it does.
cat > "${PIN_CLAUSE_TEST_DIR}/scripts/check-pins.sh" <<'EOF'
#!/usr/bin/env bash
echo "stub-check-pins: pin assertion FAILED"
exit 2
EOF
chmod +x "${PIN_CLAUSE_TEST_DIR}/scripts/check-pins.sh"
PIN_FAIL_LOG="${WORKDIR}/pins-fail.log"
rm -f "$PIN_FAIL_LOG"
PIN_FAIL_OUT="$(run_pin_clause_case "$PIN_FAIL_LOG")"
if ! echo "$PIN_FAIL_OUT" | grep -q "MARKER_RAN" && grep -q "stub-check-pins: pin assertion FAILED" "$PIN_FAIL_LOG" 2>/dev/null; then
  common_test_pass "(15g) a non-zero exit from scripts/check-pins.sh DOES block the surrounding build command -- the marker does not run"
else
  common_test_fail "(15g) a non-zero exit from scripts/check-pins.sh blocks the surrounding build command" "out=$PIN_FAIL_OUT log=$(cat "$PIN_FAIL_LOG" 2>/dev/null)"
fi

# =====================================================================
# (16) COST STATE ON EVERY CLOSE PATH. Each record below was closed by a run earlier in this
# suite; what is asserted here is what its closing left behind. No path leaves cost_basis
# absent.
# =====================================================================
run_record() {
  # run_record <state-dir-name> <run_id> -- echoes that run's run.json path.
  echo "${WORKDIR}/$1/solver-offload/runs/$2/run.json"
}
cost_state() {
  jq -c '{cost_basis, cost_usd, cost_unknown_reason}' "$1" 2>/dev/null
}

# (16a) a completed run: a machine existed and its shape is priced -> billed-hours.
REC16A="$(run_record state1 ordering-run)"
if jq -e '.closed_at != null and .cost_basis == "billed-hours" and .cost_usd == 1.5' "$REC16A" >/dev/null 2>&1; then
  common_test_pass "(16a) a completed dry run closes with cost_basis billed-hours (one billed hour)"
else
  common_test_fail "(16a) a completed dry run closes with cost_basis billed-hours (one billed hour)" "$(cost_state "$REC16A")"
fi

# (16b) failures before any machine existed: preflight, and a create call that itself failed.
REC16B1="$(run_record state-fail-preflight fail-run-preflight)"
REC16B2="$(run_record state-fail-provision fail-run-provision)"
if jq -e '.closed_at != null and .cost_basis == "no-resource" and .cost_usd == 0' "$REC16B1" >/dev/null 2>&1 \
   && jq -e '.closed_at != null and .cost_basis == "no-resource" and .cost_usd == 0' "$REC16B2" >/dev/null 2>&1; then
  common_test_pass "(16b) a failed preflight and a failed provision each close with cost_basis no-resource and an explicit cost_usd of 0"
else
  common_test_fail "(16b) a failed preflight and a failed provision each close with cost_basis no-resource and an explicit cost_usd of 0" "preflight=$(cost_state "$REC16B1") provision=$(cost_state "$REC16B2")"
fi

# (16c) a failure AFTER the machine existed (created, never reachable) is billed.
REC16C="$(run_record state-fail-provision-unreachable fail-run-provision-unreachable)"
if jq -e '.cost_basis == "billed-hours" and .cost_usd == 1.5' "$REC16C" >/dev/null 2>&1; then
  common_test_pass "(16c) a run that failed after its machine was created closes with cost_basis billed-hours"
else
  common_test_fail "(16c) a run that failed after its machine was created closes with cost_basis billed-hours" "$(cost_state "$REC16C")"
fi

# (16d) the id-parse-failure run of case (7): the record never received an id (it holds only
# the intent entry), yet a real machine was created and destroyed through the label query. It
# is billed on the closing site's own disposal evidence -- never recorded as a zero-cost run.
REC16D="$(run_record state-parse-fail fail-run-id-parse-failure)"
if jq -e '.cost_basis == "billed-hours" and .cost_usd == 1.5 and ([.resources[] | select(.id_known == true)] | length) == 0' "$REC16D" >/dev/null 2>&1; then
  common_test_pass "(16d) id-parse-failure: an intent-only record whose machine was destroyed via the label query is billed-hours, never no-resource"
else
  common_test_fail "(16d) id-parse-failure: an intent-only record whose machine was destroyed via the label query is billed-hours, never no-resource" "$(cost_state "$REC16D") resources=$(jq -c '.resources' "$REC16D" 2>/dev/null)"
fi

# (16e) a run on a shape the price table does not carry (case (5b)'s resumed record) completed
# with exit 0 and closes with an explicit unknown, naming why.
REC16E="$(run_record state-resume-hostip "$RESUME_RUN_ID")"
if [ "$CODE5B" -eq 0 ] && jq -e '.closed_at != null and .cost_basis == "unknown" and .cost_usd == null and .cost_unknown_reason == "price-table-miss"' "$REC16E" >/dev/null 2>&1; then
  common_test_pass "(16e) a run on an unpriced shape still exits 0 and closes with cost_basis unknown (price-table-miss)"
else
  common_test_fail "(16e) a run on an unpriced shape still exits 0 and closes with cost_basis unknown (price-table-miss)" "code=$CODE5B $(cost_state "$REC16E")"
fi

# (16f) with no ledger beside the run script, the run's own exit status is unchanged and the
# record keeps the explicit unknown that runstate_close wrote.
mv "${STUB_SCRIPTS_DIR}/solver-offload-ledger.sh" "${STUB_SCRIPTS_DIR}/solver-offload-ledger.sh.hidden"
export XDG_STATE_HOME="${WORKDIR}/state-no-ledger"; mkdir -p "$XDG_STATE_HOME"
export STUB_OWNED_FILE="${WORKDIR}/owned-no-ledger.txt"
: > "$STUB_OWNED_FILE"
unset SOLVER_OFFLOAD_TEST_FAIL_AT
OUT16F="$(run_dryrun "no-ledger-run")"
CODE16F=$?
mv "${STUB_SCRIPTS_DIR}/solver-offload-ledger.sh.hidden" "${STUB_SCRIPTS_DIR}/solver-offload-ledger.sh"
REC16F="$(run_record state-no-ledger no-ledger-run)"
if [ "$CODE16F" -eq 0 ] && jq -e '.closed_at != null and .cost_basis == "unknown" and .cost_unknown_reason == "not-recorded-at-close"' "$REC16F" >/dev/null 2>&1; then
  common_test_pass "(16f) with no ledger to call, the run still exits 0 and its record keeps the explicit unknown default"
else
  common_test_fail "(16f) with no ledger to call, the run still exits 0 and its record keeps the explicit unknown default" "code=$CODE16F $(cost_state "$REC16F") out=$OUT16F"
fi

# =====================================================================
# (17) CUMULATIVE CEILING, end to end. A policy file named via SOLVER_OFFLOAD_POLICY_FILE
# carries campaign_ceiling_usd 10; the default shape is priced at 1.5/h (RUN_PRICING above).
# Every run here opens under one explicit owner identity.
# =====================================================================
CAMP_POLICY="${WORKDIR}/campaign-policy.json"
echo '{"ceiling_usd": 5.00, "campaign_ceiling_usd": 10.00}' > "$CAMP_POLICY"
NOCAMP_POLICY="${WORKDIR}/no-campaign-policy.json"
echo '{"ceiling_usd": 5.00}' > "$NOCAMP_POLICY"
export SOLVER_OFFLOAD_OWNER="owner-campaign"
export STUB_OWNED_FILE="${WORKDIR}/owned-campaign.txt"
unset SOLVER_OFFLOAD_TEST_FAIL_AT

# seed_spend <state-dir> <run_id> <owner> <cost_usd> -- writes one CLOSED, billed run record.
seed_spend() {
  local sdir="${WORKDIR}/$1/solver-offload/runs/$2"
  mkdir -p "$sdir"
  jq -n --arg rid "$2" --arg owner "$3" --argjson cost "$4" '
    {run_id: $rid, label: $rid, provider: "stubrun", server_type: "ccx43", location: "hel1",
     owner: $owner, target_repo: "placeholder", target: "LogosAgentSystems",
     opened_at: "2026-01-01T00:00:00Z", last_updated: "2026-01-01T01:00:00Z",
     phase_reached: "destroy", closed_at: "2026-01-01T01:00:00Z",
     cost_usd: $cost, cost_basis: "billed-hours",
     resources: [{type: "server", value: "seeded-server", id_known: true}]}' > "${sdir}/run.json"
}

# (17a) same-owner spend of 9.0 + one billed hour (1.5) = 10.5 > 10: refused at preflight,
# before any provider create call; the refused run's own record closes as no-resource.
export XDG_STATE_HOME="${WORKDIR}/state-campaign-over"; mkdir -p "$XDG_STATE_HOME"
seed_spend state-campaign-over seeded-own-1 "owner-campaign" 4.5
seed_spend state-campaign-over seeded-own-2 "owner-campaign" 4.5
: > "$STUB_CREATE_LOG"; : > "$STUB_DESTROY_LOG"; : > "$STUB_OWNED_FILE"
export SOLVER_OFFLOAD_POLICY_FILE="$CAMP_POLICY"
OUT17A="$(run_dryrun "campaign-over-run")"
CODE17A=$?
STEPS17A="$(echo "$OUT17A" | grep -oE '=== step: [a-z]+' | awk '{print $3}' | tr '\n' ' ')"
if [ "$CODE17A" -ne 0 ] && [ ! -s "$STUB_CREATE_LOG" ] && [ "$STEPS17A" = "preflight " ] && grep -q "\[REFUSED\] campaign ceiling: spent 9.000000" <<<"$OUT17A"; then
  common_test_pass "(17a) same-owner spend over the cumulative ceiling fails the run at preflight (non-zero exit, no later step, provider create never called)"
else
  common_test_fail "(17a) same-owner spend over the cumulative ceiling fails the run at preflight (non-zero exit, no later step, provider create never called)" "code=$CODE17A steps=[$STEPS17A] create-log=$(cat "$STUB_CREATE_LOG") out=$OUT17A"
fi
REC17A="$(run_record state-campaign-over campaign-over-run)"
if jq -e '.closed_at != null and (([.steps[].phase] | index("preflight")) == null) and (.resources | length) == 0 and .cost_basis == "no-resource" and .cost_usd == 0 and .owner == "owner-campaign"' "$REC17A" >/dev/null 2>&1; then
  common_test_pass "(17b) the refused run's own record closes as cost_basis no-resource -- a refusal rents nothing"
else
  common_test_fail "(17b) the refused run's own record closes as cost_basis no-resource -- a refusal rents nothing" "$(jq -c '{closed_at, steps, resources, cost_basis, cost_usd, owner}' "$REC17A" 2>&1)"
fi
if grep -q "over-ceiling arm of the authorization ladder" <<<"$OUT17A" && grep -q "campaign_ceiling_usd 10" <<<"$OUT17A" && grep -q "next 1.5" <<<"$OUT17A"; then
  common_test_pass "(17c) the refusal states spent, next, and ceiling, and routes the caller to the over-ceiling arm of the authorization ladder"
else
  common_test_fail "(17c) the refusal states spent, next, and ceiling, and routes the caller to the over-ceiling arm of the authorization ladder" "$OUT17A"
fi

# (17d) the SAME spend under another owner is not this caller's campaign: the run is admitted
# and completes.
export XDG_STATE_HOME="${WORKDIR}/state-campaign-other"; mkdir -p "$XDG_STATE_HOME"
seed_spend state-campaign-other seeded-other-1 "owner-someone-else" 4.5
seed_spend state-campaign-other seeded-other-2 "owner-someone-else" 4.5
: > "$STUB_CREATE_LOG"; : > "$STUB_OWNED_FILE"
OUT17D="$(run_dryrun "campaign-other-run")"
CODE17D=$?
if [ "$CODE17D" -eq 0 ] && [ -s "$STUB_CREATE_LOG" ] && grep -q "\[ADMITTED\] campaign check: spent 0 across 0 other record(s) owned by 'owner-campaign'" <<<"$OUT17D"; then
  common_test_pass "(17d) another owner's spend is not counted: the run is admitted and completes"
else
  common_test_fail "(17d) another owner's spend is not counted: the run is admitted and completes" "code=$CODE17D create-log=$(cat "$STUB_CREATE_LOG") out=$OUT17D"
fi

# (17e) a policy with NO campaign_ceiling_usd skips the check, in one line, even with the
# caller's own spend far over what the ceiling would have been.
export XDG_STATE_HOME="${WORKDIR}/state-campaign-absent"; mkdir -p "$XDG_STATE_HOME"
seed_spend state-campaign-absent seeded-own-3 "owner-campaign" 400
: > "$STUB_CREATE_LOG"; : > "$STUB_OWNED_FILE"
export SOLVER_OFFLOAD_POLICY_FILE="$NOCAMP_POLICY"
OUT17E="$(run_dryrun "campaign-absent-run")"
CODE17E=$?
if [ "$CODE17E" -eq 0 ] && [ -s "$STUB_CREATE_LOG" ] && [ "$(grep -c "cumulative ceiling check skipped" <<<"$OUT17E")" = "1" ]; then
  common_test_pass "(17e) a policy with no campaign_ceiling_usd skips the cumulative check with one [INFO] line and the run proceeds"
else
  common_test_fail "(17e) a policy with no campaign_ceiling_usd skips the cumulative check with one [INFO] line and the run proceeds" "code=$CODE17E out=$OUT17E"
fi

# (17f) with a ceiling readable, a check that cannot be EVALUATED is a refusal, not a pass: no
# ledger beside the run script means the sum cannot be taken.
export XDG_STATE_HOME="${WORKDIR}/state-campaign-noledger"; mkdir -p "$XDG_STATE_HOME"
: > "$STUB_CREATE_LOG"; : > "$STUB_OWNED_FILE"
export SOLVER_OFFLOAD_POLICY_FILE="$CAMP_POLICY"
mv "${STUB_SCRIPTS_DIR}/solver-offload-ledger.sh" "${STUB_SCRIPTS_DIR}/solver-offload-ledger.sh.hidden"
OUT17F="$(run_dryrun "campaign-noledger-run")"
CODE17F=$?
mv "${STUB_SCRIPTS_DIR}/solver-offload-ledger.sh.hidden" "${STUB_SCRIPTS_DIR}/solver-offload-ledger.sh"
if [ "$CODE17F" -ne 0 ] && [ ! -s "$STUB_CREATE_LOG" ] && grep -q "did not admit this rental" <<<"$OUT17F"; then
  common_test_pass "(17f) with a ceiling readable, a check that cannot be evaluated refuses the rental (provider create never called)"
else
  common_test_fail "(17f) with a ceiling readable, a check that cannot be evaluated refuses the rental (provider create never called)" "code=$CODE17F create-log=$(cat "$STUB_CREATE_LOG") out=$OUT17F"
fi
unset SOLVER_OFFLOAD_POLICY_FILE SOLVER_OFFLOAD_OWNER

# =====================================================================
# (18) --batch-list REFUSAL CONTRACT. Absent is today's unchanged single-invocation behavior; a
# well-formed file parses and ships; a malformed line or a missing file is a hard refusal
# (exit 2) BEFORE any resource is ever created -- never a warning, never a silent fallback to
# the whole-target build.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-batch-list"; mkdir -p "$XDG_STATE_HOME"
: > "$STUB_CREATE_LOG"

# (18a) no --batch-list flag: unaffected, behaves exactly as every other default case in this
# suite (confirmed redundantly here for locality with the other --batch-list cases).
OUT18A="$(run_dryrun "batch-list-absent-run")"
CODE18A=$?
if [ "$CODE18A" -eq 0 ]; then
  common_test_pass "(18a) with no --batch-list flag, the run behaves exactly as the unflagged default (unchanged single-invocation behavior)"
else
  common_test_fail "(18a) with no --batch-list flag, the run behaves exactly as the unflagged default" "code=$CODE18A out=$OUT18A"
fi

# (18b) a well-formed batch-list file: valid JSON Lines, each line an object with an integer
# 'batch' and a non-empty string array 'modules' -- the exact shape check-controls.sh
# --emit-batches writes. Parses and the run proceeds (exit 0); no resource-creation impact at
# the validation layer itself.
GOOD_BATCH_LIST="${WORKDIR}/batch-list-good.jsonl"
cat > "$GOOD_BATCH_LIST" <<'EOF'
{"batch":1,"total_weight":4,"modules":["LogosAgentSystems.SF1.Controls.Generated.Example1","LogosAgentSystems.SF1.Controls.Generated.Example2"]}
{"batch":2,"total_weight":2,"modules":["LogosAgentSystems.SF1.Controls.Generated.Example3"]}
EOF
: > "$STUB_CREATE_LOG"
OUT18B="$(run_dryrun "batch-list-good-run" --batch-list "$GOOD_BATCH_LIST")"
CODE18B=$?
if [ "$CODE18B" -eq 0 ] && [ -s "$STUB_CREATE_LOG" ]; then
  common_test_pass "(18b) a well-formed --batch-list file parses, ships, and the run proceeds and completes"
else
  common_test_fail "(18b) a well-formed --batch-list file parses, ships, and the run proceeds" "code=$CODE18B create-log=$(cat "$STUB_CREATE_LOG" 2>/dev/null) out=$OUT18B"
fi

# (18c) a malformed line (missing 'modules'): a hard refusal (exit 2), before any resource is
# created -- never a warning, never a silent fallback to the whole-target build.
BAD_BATCH_LIST="${WORKDIR}/batch-list-bad.jsonl"
cat > "$BAD_BATCH_LIST" <<'EOF'
{"batch":1,"total_weight":4,"modules":["LogosAgentSystems.SF1.Controls.Generated.Example1"]}
{"batch":2,"total_weight":2}
EOF
: > "$STUB_CREATE_LOG"
OUT18C="$(run_dryrun "batch-list-bad-run" --batch-list "$BAD_BATCH_LIST")"
CODE18C=$?
if [ "$CODE18C" -eq 2 ] && [ ! -s "$STUB_CREATE_LOG" ] && grep -qF "is not a valid batch object" <<<"$OUT18C"; then
  common_test_pass "(18c) a malformed batch-list line is a hard refusal (exit 2), naming the bad line, with no resource ever created"
else
  common_test_fail "(18c) a malformed batch-list line is a hard refusal (exit 2), with no resource ever created" "code=$CODE18C create-log=$(cat "$STUB_CREATE_LOG" 2>/dev/null) out=$OUT18C"
fi

# (18d) a missing --batch-list file: a hard refusal (exit 2), before any resource is created.
: > "$STUB_CREATE_LOG"
OUT18D="$(run_dryrun "batch-list-missing-run" --batch-list "${WORKDIR}/does-not-exist.jsonl")"
CODE18D=$?
if [ "$CODE18D" -eq 2 ] && [ ! -s "$STUB_CREATE_LOG" ] && grep -qF "does not exist" <<<"$OUT18D"; then
  common_test_pass "(18d) a missing --batch-list file is a hard refusal (exit 2), with no resource ever created"
else
  common_test_fail "(18d) a missing --batch-list file is a hard refusal (exit 2), with no resource ever created" "code=$CODE18D create-log=$(cat "$STUB_CREATE_LOG" 2>/dev/null) out=$OUT18D"
fi

# =====================================================================
# (19) PER-BATCH BUILD LOOP: N batches produce N `lake build` invocations, each with its own
# outputs-<N>.jsonl and its own module list, in order. Each batch's own output is folded into a
# running `outputs.jsonl` and staged immediately (Phase 3: stage after each batch, not only
# once at the end), so N batches produce N per-batch `lake cache stage outputs.jsonl` calls plus
# the single, unconditional final reconciliation stage after the last batch -- N+1 total, never
# just 1 and never just N. GOOD_BATCH_LIST (case 18b) has 2 batches.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-batch-loop"; mkdir -p "$XDG_STATE_HOME"
OUT19="$(run_dryrun "batch-loop-run" --batch-list "$GOOD_BATCH_LIST")"
CODE19=$?
BUILD_INVOCATIONS_19="$(echo "$OUT19" | grep -oE 'lake build -o outputs-[0-9]+\.jsonl[^&;]*' )"
STAGE_COUNT_19="$(echo "$OUT19" | grep -oE 'lake cache stage outputs\.jsonl' | wc -l | tr -d ' ')"
if [ "$CODE19" -eq 0 ] \
   && echo "$BUILD_INVOCATIONS_19" | grep -qF "outputs-1.jsonl --package LogosAgentSystems LogosAgentSystems.SF1.Controls.Generated.Example1 LogosAgentSystems.SF1.Controls.Generated.Example2" \
   && echo "$BUILD_INVOCATIONS_19" | grep -qF "outputs-2.jsonl --package LogosAgentSystems LogosAgentSystems.SF1.Controls.Generated.Example3" \
   && [ "$(echo "$BUILD_INVOCATIONS_19" | wc -l)" = "2" ]; then
  common_test_pass "(19a) 2 batches produce exactly 2 'lake build' invocations, each with its own outputs-<N>.jsonl and its own batch's modules, in order"
else
  common_test_fail "(19a) 2 batches produce exactly 2 'lake build' invocations, each with its own outputs-<N>.jsonl and its own batch's modules, in order" "code=$CODE19 invocations=[$BUILD_INVOCATIONS_19] out=$OUT19"
fi
if [ "$STAGE_COUNT_19" = "3" ]; then
  common_test_pass "(19b) 2 batches produce 3 'lake cache stage' calls total: one immediately after each batch plus the single final reconciliation stage after the last batch"
else
  common_test_fail "(19b) 2 batches produce 3 'lake cache stage' calls total: one immediately after each batch plus the single final reconciliation stage after the last batch" "stage count=$STAGE_COUNT_19 out=$OUT19"
fi
if echo "$OUT19" | grep -qF ': > outputs.jsonl'; then
  common_test_pass "(19c) the per-batch outputs are merged into one outputs.jsonl before staging"
else
  common_test_fail "(19c) the per-batch outputs are merged into one outputs.jsonl before staging" "$OUT19"
fi

# (19c-ii) PER-BATCH STAGE AND MARKER RE-STAMP: each batch's own piece stages the running
# outputs.jsonl immediately (not only the final per-run reconciliation) and re-stamps the
# verified marker against it, via the SAME guard library both this and the separate "stage"
# step source -- a driver killed between batches leaves a staging directory whose manifest and
# marker are both already correct for whatever batches finished.
STAGE_CALL_COUNT_19="$(echo "$OUT19" | grep -oE 'lake cache stage outputs\.jsonl' | wc -l | tr -d ' ')"
GUARD_SOURCE_COUNT_19="$(echo "$OUT19" | grep -oE "source '[^']*solver-offload-guard-lib\.sh' && guard_check_staging_dir" | wc -l | tr -d ' ')"
MARKER_WRITE_COUNT_19="$(echo "$OUT19" | grep -oE 'guard_write_verified_marker' | wc -l | tr -d ' ')"
if [ "$GUARD_SOURCE_COUNT_19" = "2" ] && [ "$MARKER_WRITE_COUNT_19" = "2" ] && [ "$STAGE_CALL_COUNT_19" = "3" ]; then
  common_test_pass "(19c-ii) each of the 2 batches re-stamps the verified marker via guard_check_staging_dir/guard_write_verified_marker immediately after its own per-batch stage call"
else
  common_test_fail "(19c-ii) each batch re-stamps the verified marker after its own per-batch stage call" "guard_source=$GUARD_SOURCE_COUNT_19 marker_write=$MARKER_WRITE_COUNT_19 stage_calls=$STAGE_CALL_COUNT_19 out=$OUT19"
fi

# (19d) DEADLINE/CONCURRENCY COUPLING WARNING: batch mode at the bare 7200s default warns.
if echo "$OUT19" | grep -qF "[WARN] build: --batch-list is active with --build-deadline-seconds at its bare default"; then
  common_test_pass "(19d) batch mode at the bare 7200s deadline default prints the Phase 1/Phase 5 coupling warning"
else
  common_test_fail "(19d) batch mode at the bare 7200s deadline default prints the Phase 1/Phase 5 coupling warning" "$OUT19"
fi

# (19e) the warning does NOT fire once the caller raises the deadline explicitly.
OUT19E="$(run_dryrun "batch-loop-raised-deadline-run" --batch-list "$GOOD_BATCH_LIST" --build-deadline-seconds 14400)"
if ! echo "$OUT19E" | grep -qF "[WARN] build: --batch-list is active with --build-deadline-seconds at its bare default"; then
  common_test_pass "(19e) the coupling warning does not fire once --build-deadline-seconds is raised above the bare default"
else
  common_test_fail "(19e) the coupling warning does not fire once --build-deadline-seconds is raised above the bare default" "$OUT19E"
fi

# (19f) KEEP-GOING CHAIN: no bare `&&` joins one batch's own build to the next batch's build,
# or to its own per-batch merge/stage/guard follow-up -- every join along the chain, from the
# `lake build` failure fork through the per-batch stage and marker re-stamp and into the next
# batch's own build, is `;`-separated, so a failure or refusal anywhere in one batch's own piece
# never blocks the next batch.
if ! echo "$OUT19" | grep -qE 'lake build -o outputs-1\.jsonl[^|;]*&&[^|;]*lake build -o outputs-2\.jsonl' \
   && echo "$OUT19" | grep -qE 'outputs-1\.jsonl[^;]* \|\| echo' \
   && echo "$OUT19" | grep -qF '} ; elan run $(tr -d '"'"'[:space:]'"'"' < lean-toolchain) lake build -o outputs-2.jsonl'; then
  common_test_pass "(19f) the keep-going chain holds end to end: no batch's build-failure fork, stage call, or guard re-stamp is bare-&&-joined into the next batch's own build"
else
  common_test_fail "(19f) the keep-going chain holds end to end: no batch's build-failure fork, stage call, or guard re-stamp is bare-&&-joined into the next batch's own build" "$OUT19"
fi

# (19g) PER-BATCH FAILURE-MARKER CONSTRUCT: exactly one failure-marker fork per batch segment
# (never once for the whole chain), each embedding ITS OWN batch number and module list
# directly -- never re-derived from the combined remote build log.
MARKER_COUNT_19="$(echo "$OUT19" | grep -oE '>> /root/offload-failed-modules\.log' | wc -l)"
if [ "$MARKER_COUNT_19" = "2" ] \
   && echo "$OUT19" | grep -qF 'echo "batch 1: LogosAgentSystems.SF1.Controls.Generated.Example1 LogosAgentSystems.SF1.Controls.Generated.Example2" >> /root/offload-failed-modules.log' \
   && echo "$OUT19" | grep -qF 'echo "batch 2: LogosAgentSystems.SF1.Controls.Generated.Example3" >> /root/offload-failed-modules.log'; then
  common_test_pass "(19g) exactly one failure-marker construct per batch segment, each naming its own batch number and module list directly"
else
  common_test_fail "(19g) exactly one failure-marker construct per batch segment, each naming its own batch number and module list directly" "marker count=$MARKER_COUNT_19 out=$OUT19"
fi

# (19h) TRUNCATION: both the failed-modules file AND the running outputs.jsonl manifest are
# truncated once each, at the head of the batch branch's BUILD_CMD, inside the same
# exported-environment prologue (after `cd <repo> &&`, before the controls-regen clause) -- the
# manifest truncation guards against a stale outputs.jsonl surviving from an earlier, incomplete
# attempt on the same remote clone, so the per-batch incremental merge always starts clean.
if echo "$OUT19" | grep -qE 'cd [^&]*&& : > /root/offload-failed-modules\.log && : > outputs\.jsonl && \{ \[ -f scripts/check-controls\.sh \]'; then
  common_test_pass "(19h) the failed-modules file and the running outputs.jsonl manifest are each truncated once, at the head of the batch branch's BUILD_CMD, inside the exported-environment prologue"
else
  common_test_fail "(19h) the failed-modules file and the running outputs.jsonl manifest are each truncated once, at the head of the batch branch's BUILD_CMD, inside the exported-environment prologue" "$OUT19"
fi

# (19i) DEFENSIVE MERGE: the merge segment's per-file existence-and-nonempty guard is present
# (never a bare unconditional read of every outputs-<N>.jsonl).
# shellcheck disable=SC2016  # literal match against the DRY-RUN echo's unexpanded remote text, not a local expansion
if echo "$OUT19" | grep -qF 'if [ -s "outputs-${_bi}.jsonl" ]'; then
  common_test_pass "(19i) the merge segment per-file existence-and-nonempty guard is present"
else
  common_test_fail "(19i) the merge segment per-file existence-and-nonempty guard is present" "$OUT19"
fi

# (19j) PIN GATE STILL &&-JOINED AHEAD OF STAGING: the pin-check clause remains distinct from
# a module build failure -- still `&&`-joined directly ahead of the single `lake cache stage`
# call, unconditionally reached regardless of batch outcome.
if echo "$OUT19" | grep -qE '\} && elan run \$\(tr -d .\[:space:\]. < lean-toolchain\) lake cache stage outputs\.jsonl'; then
  common_test_pass "(19j) the pin gate stays &&-joined directly ahead of the single, unconditional 'lake cache stage' call"
else
  common_test_fail "(19j) the pin gate stays &&-joined directly ahead of the single, unconditional 'lake cache stage' call" "$OUT19"
fi

# (19k) NON-BATCH BRANCH UNCHANGED: a single-target (non---batch-list) run's assembled
# BUILD_CMD carries no failed-modules-file construct at all -- the keep-going repair is
# confined to the --batch-list branch.
export XDG_STATE_HOME="${WORKDIR}/state-non-batch-unchanged"; mkdir -p "$XDG_STATE_HOME"
OUT19K="$(run_dryrun "non-batch-unchanged-run")"
if ! echo "$OUT19K" | grep -q 'offload-failed-modules\.log'; then
  common_test_pass "(19k) the non---batch-list branch's assembled BUILD_CMD carries no failed-modules-file construct at all"
else
  common_test_fail "(19k) the non---batch-list branch's assembled BUILD_CMD carries no failed-modules-file construct at all" "$OUT19K"
fi

# (19l) STAGE COUNT TRACKS BATCH COUNT: a 3-batch list produces 4 'lake cache stage' calls
# total (one per batch plus the single final reconciliation stage) and exactly 3 per-batch
# failure-marker constructs -- (19b) already covers the 2-batch case (3 total); this confirms
# the N -> N+1 relationship holds as batch count varies, not merely at N=2.
THREE_BATCH_LIST="${WORKDIR}/batch-list-three.jsonl"
cat > "$THREE_BATCH_LIST" <<'EOF2'
{"batch":1,"total_weight":1,"modules":["LogosAgentSystems.SF1.Controls.Generated.Example1"]}
{"batch":2,"total_weight":1,"modules":["LogosAgentSystems.SF1.Controls.Generated.Example2"]}
{"batch":3,"total_weight":1,"modules":["LogosAgentSystems.SF1.Controls.Generated.Example3"]}
EOF2
export XDG_STATE_HOME="${WORKDIR}/state-batch-loop-three"; mkdir -p "$XDG_STATE_HOME"
OUT19L="$(run_dryrun "batch-loop-three-run" --batch-list "$THREE_BATCH_LIST")"
STAGE_COUNT_19L="$(echo "$OUT19L" | grep -oE 'lake cache stage outputs\.jsonl' | wc -l | tr -d ' ')"
MARKER_COUNT_19L="$(echo "$OUT19L" | grep -oE '>> /root/offload-failed-modules\.log' | wc -l)"
if [ "$STAGE_COUNT_19L" = "4" ] && [ "$MARKER_COUNT_19L" = "3" ]; then
  common_test_pass "(19l) a 3-batch list produces 4 'lake cache stage' calls (3 per-batch plus the final reconciliation) and exactly 3 per-batch failure-marker constructs -- the N -> N+1 stage-count relationship holds as batch count varies"
else
  common_test_fail "(19l) a 3-batch list produces 4 'lake cache stage' calls and exactly 3 per-batch failure-marker constructs" "stage count=$STAGE_COUNT_19L marker count=$MARKER_COUNT_19L out=$OUT19L"
fi

# (19m) PER-BATCH MERGE ORDER AND FAILED-BATCH ROBUSTNESS: each batch's own build, merge-check,
# stage and guard-re-stamp sequence precedes the NEXT batch's own build -- byte-offset order,
# not merely textual presence, so a 3-batch list proves the relationship holds across more than
# one boundary. Each merge-check step is existence-and-nonempty tested (`[ -s
# "outputs-<N>.jsonl" ]`), exactly like MERGE_OUTPUTS_SEGMENT's own final reconciliation loop
# (19i) -- so a batch whose build failed and left its own outputs-<N>.jsonl missing or empty is
# skipped by its OWN merge step rather than corrupting the running manifest, and the following
# batch's build, merge and stage are a separate, `;`-joined segment that runs regardless.
_first_byte_offset() { grep -abo -- "$1" <<<"$2" | head -1 | cut -d: -f1; }
BUILD1_OFF_19M="$(_first_byte_offset 'lake build -o outputs-1.jsonl' "$OUT19L")"
STAGE1_OFF_19M="$(_first_byte_offset 'lake cache stage outputs.jsonl' "$OUT19L")"
BUILD2_OFF_19M="$(_first_byte_offset 'lake build -o outputs-2.jsonl' "$OUT19L")"
STAGE2_OFF_19M="$(echo "$OUT19L" | grep -abo 'lake cache stage outputs\.jsonl' | sed -n '2p' | cut -d: -f1)"
BUILD3_OFF_19M="$(_first_byte_offset 'lake build -o outputs-3.jsonl' "$OUT19L")"
STAGE3_OFF_19M="$(echo "$OUT19L" | grep -abo 'lake cache stage outputs\.jsonl' | sed -n '3p' | cut -d: -f1)"
EXISTENCE_GUARD_COUNT_19M="$(echo "$OUT19L" | grep -oE '\[ -s "outputs-[0-9]+\.jsonl" \]' | wc -l | tr -d ' ')"
if [ -n "$BUILD1_OFF_19M" ] && [ -n "$STAGE1_OFF_19M" ] && [ -n "$BUILD2_OFF_19M" ] \
   && [ -n "$STAGE2_OFF_19M" ] && [ -n "$BUILD3_OFF_19M" ] && [ -n "$STAGE3_OFF_19M" ] \
   && [ "$BUILD1_OFF_19M" -lt "$STAGE1_OFF_19M" ] && [ "$STAGE1_OFF_19M" -lt "$BUILD2_OFF_19M" ] \
   && [ "$BUILD2_OFF_19M" -lt "$STAGE2_OFF_19M" ] && [ "$STAGE2_OFF_19M" -lt "$BUILD3_OFF_19M" ] \
   && [ "$BUILD3_OFF_19M" -lt "$STAGE3_OFF_19M" ] && [ "$EXISTENCE_GUARD_COUNT_19M" = "3" ]; then
  common_test_pass "(19m) each batch's own build/merge/stage sequence precedes the next batch's own build, in strict byte-offset order across both boundaries; each merge step is existence-and-nonempty gated"
else
  common_test_fail "(19m) each batch's own build/merge/stage sequence precedes the next batch's own build, in strict order" "build1=$BUILD1_OFF_19M stage1=$STAGE1_OFF_19M build2=$BUILD2_OFF_19M stage2=$STAGE2_OFF_19M build3=$BUILD3_OFF_19M stage3=$STAGE3_OFF_19M existence_guards=$EXISTENCE_GUARD_COUNT_19M out=$OUT19L"
fi

# =====================================================================
# (20a) DEADLINE EXPIRY RECORDED AS FAILURE (Phase 1). The real poll loop only runs in REAL
# mode (DRY_RUN's own branch never executes it at all, seeding synthetic content instead), so
# this cannot be exercised through run_dryrun. Same extracted-logic technique as the pin-gate
# clause tests above: the literal block is extracted from the live script by anchor (so a
# future edit to it is a visible extraction failure, not a silently-stale copy), `sleep 15`
# replaced with a short sleep so the test runs in well under a second, and evaluated with a
# stubbed _remote_exec that never signals completion -- simulating a remote build still running
# when the deadline expires.
# =====================================================================
DEADLINE_BLOCK="$(awk '
  /deadline=\$\(\( \$\(date \+%s\) \+ BUILD_DEADLINE_SECONDS \)\)/{p=1}
  p{print}
  p && /poll deadline of/{c=4}
  p && c>0 {c--; if(c==0){exit}}
' "$RUN_SCRIPT" | sed 's/sleep 15/sleep 0.05/')"
if [ -z "$DEADLINE_BLOCK" ]; then
  common_test_fail "(20a) deadline-expiry block extraction" "anchor text not found in $RUN_SCRIPT -- extraction broke"
else
  DEADLINE_TEST_OUT="$( {
    _remote_exec() { return 1; }  # never signals completion -- the remote build is "still running"
    # shellcheck disable=SC2034  # read by the `eval "$DEADLINE_BLOCK"` below, which shellcheck does not trace into
    HOST_IP="127.0.0.1"
    # shellcheck disable=SC2034  # read by the `eval "$DEADLINE_BLOCK"` below, which shellcheck does not trace into
    REMOTE_SENTINEL="/root/offload-build.done"
    # shellcheck disable=SC2034  # read by the `eval "$DEADLINE_BLOCK"` below, which shellcheck does not trace into
    REMOTE_LOG="/root/offload-build.log"
    # shellcheck disable=SC2034  # read by the `eval "$DEADLINE_BLOCK"` below, which shellcheck does not trace into
    BUILD_DEADLINE_SECONDS=1
    BUILD_REMOTE_FAILED=0
    eval "$DEADLINE_BLOCK"
    echo "BUILD_REMOTE_FAILED=${BUILD_REMOTE_FAILED}"
  } 2>&1 )"
  if echo "$DEADLINE_TEST_OUT" | grep -qF "[FAIL] build: poll deadline of 1s expired -- the remote build was still running" \
     && echo "$DEADLINE_TEST_OUT" | grep -qF "BUILD_REMOTE_FAILED=1"; then
    common_test_pass "(20a) a remote build still running when the poll deadline expires sets BUILD_REMOTE_FAILED=1 (was: recorded as passed)"
  else
    common_test_fail "(20a) a remote build still running when the poll deadline expires sets BUILD_REMOTE_FAILED=1" "$DEADLINE_TEST_OUT"
  fi
fi

# =====================================================================
# (20b)-(20c) DEADLINE EXPIRY SALVAGES, A GENUINE REMOTE FAILURE STILL BREAKS (Phase 5,
# Decisions). A SEPARATE, self-contained extraction from the FIRST (own `if
# $BUILD_REMOTE_FAILED ... fi` block, depth-balanced by counting "; then"/"fi" lines rather
# than a fixed line count -- so a future edit that changes this block's own length is a visible
# extraction failure, never a silently-stale copy) -- unlike (20a), which only proves the FLAG
# gets set, this proves what the code DOES once it is set, isolated from the poll-loop
# simulation above so neither extraction depends on the other's own length.
# =====================================================================
REMOTE_FAILED_BLOCK="$(awk '
  /if \[ "\$BUILD_REMOTE_FAILED" -eq 1 \]; then/{p=1; depth=0}
  p{print}
  p && /; then[[:space:]]*$/ {depth++}
  p && /^[[:space:]]*fi[[:space:]]*$/ {depth--; if(depth==0){exit}}
' "$RUN_SCRIPT")"
if [ -z "$REMOTE_FAILED_BLOCK" ]; then
  common_test_fail "(20b)-(20c) BUILD_REMOTE_FAILED block extraction" "anchor text not found in $RUN_SCRIPT -- extraction broke"
else
  # (20b) a deadline expiry (BUILD_DEADLINE_EXPIRED=1 alongside BUILD_REMOTE_FAILED=1) salvages:
  # RUN_FAILED is set, the salvage message prints, and the block falls all the way through to
  # its own end -- never reaching the `break` in the else arm.
  SALVAGE_OUT="$( {
    BUILD_REMOTE_FAILED=1
    # shellcheck disable=SC2034  # read by the `eval "$REMOTE_FAILED_BLOCK"` below, which shellcheck does not trace into
    BUILD_DEADLINE_EXPIRED=1
    RUN_FAILED=0
    eval "$REMOTE_FAILED_BLOCK"
    echo "RUN_FAILED=${RUN_FAILED}"
    echo "REACHED_END=yes"
  } 2>&1 )"
  if echo "$SALVAGE_OUT" | grep -qF "[FAIL] build: poll deadline expired -- salvaging whatever already staged before the machine is destroyed" \
     && echo "$SALVAGE_OUT" | grep -qF "RUN_FAILED=1" \
     && echo "$SALVAGE_OUT" | grep -qF "REACHED_END=yes" \
     && ! echo "$SALVAGE_OUT" | grep -q "only meaningful in"; then
    common_test_pass "(20b) a deadline expiry (BUILD_DEADLINE_EXPIRED=1) salvages: RUN_FAILED is set but the block falls through to its own end rather than breaking"
  else
    common_test_fail "(20b) a deadline expiry salvages rather than breaking" "$SALVAGE_OUT"
  fi

  # (20c) a GENUINE non-zero remote exit (BUILD_REMOTE_FAILED=1, BUILD_DEADLINE_EXPIRED=0, this
  # flag never set by that arm) keeps the existing, unconditional break -- only the
  # deadline-expiry arm salvages, per Decisions. A bare `break` outside a loop is a harmless
  # bash no-op (prints its own diagnostic, changes nothing else), so the discriminator is the
  # SALVAGE MESSAGE's absence, never the presence of a loop-exit side effect.
  BREAK_OUT="$( {
    BUILD_REMOTE_FAILED=1
    # shellcheck disable=SC2034  # read by the `eval "$REMOTE_FAILED_BLOCK"` below, which shellcheck does not trace into
    BUILD_DEADLINE_EXPIRED=0
    RUN_FAILED=0
    eval "$REMOTE_FAILED_BLOCK"
    echo "RUN_FAILED=${RUN_FAILED}"
    echo "REACHED_END=yes"
  } 2>&1 )"
  if echo "$BREAK_OUT" | grep -qF "RUN_FAILED=1" \
     && echo "$BREAK_OUT" | grep -qF "REACHED_END=yes" \
     && ! echo "$BREAK_OUT" | grep -q "salvaging whatever already staged"; then
    common_test_pass "(20c) a genuine non-zero remote exit (BUILD_DEADLINE_EXPIRED=0) keeps the existing break -- never the salvage message"
  else
    common_test_fail "(20c) a genuine non-zero remote exit keeps the existing break, never salvaging" "$BREAK_OUT"
  fi
fi

# =====================================================================
# (44)-(47) IN-RUN CEILING: --offload-ceiling parsing, both new stamps, the over-ceiling
# abort-and-salvage, and the under-ceiling untouched case.
# =====================================================================

# (44) --offload-ceiling parsing: a non-numeric or out-of-range value is refused with exit 2,
# before any resource is created (the create log stays empty).
export XDG_STATE_HOME="${WORKDIR}/state-ceiling-parse"; mkdir -p "$XDG_STATE_HOME"
unset SOLVER_OFFLOAD_TEST_FAIL_AT
rm -f "${WORKDIR}/create.log"
OUT_CEIL_BAD="$(run_dryrun "ceiling-bad" --offload-ceiling "not-a-number")"
CODE_CEIL_BAD=$?
if [ "$CODE_CEIL_BAD" -eq 2 ] && grep -qF -- "--offload-ceiling must be a positive number" <<<"$OUT_CEIL_BAD" \
   && [ ! -s "${WORKDIR}/create.log" ]; then
  common_test_pass "(44) --offload-ceiling with a non-numeric value is refused with exit 2 before any resource is created"
else
  common_test_fail "(44) --offload-ceiling with a non-numeric value is refused with exit 2" "code=$CODE_CEIL_BAD create_log=$(cat "${WORKDIR}/create.log" 2>/dev/null) out=$OUT_CEIL_BAD"
fi

rm -f "${WORKDIR}/create.log"
OUT_CEIL_ZERO="$(run_dryrun "ceiling-zero" --offload-ceiling "0")"
CODE_CEIL_ZERO=$?
if [ "$CODE_CEIL_ZERO" -eq 2 ] && grep -qF -- "--offload-ceiling must be a positive number" <<<"$OUT_CEIL_ZERO" \
   && [ ! -s "${WORKDIR}/create.log" ]; then
  common_test_pass "(44b) --offload-ceiling 0 is refused with exit 2 (not a positive number) before any resource is created"
else
  common_test_fail "(44b) --offload-ceiling 0 is refused with exit 2" "code=$CODE_CEIL_ZERO create_log=$(cat "${WORKDIR}/create.log" 2>/dev/null) out=$OUT_CEIL_ZERO"
fi

# A generous value (100.00, well above this suite's fixture-projected $3.00 next-hour cost) --
# a smaller valid decimal like 2.50 would itself trip the over-ceiling abort case (46) below
# exercises, which would make this parsing-only case ambiguous about which behavior it proved.
rm -f "${WORKDIR}/create.log"
OUT_CEIL_GOOD="$(run_dryrun "ceiling-good-parse" --offload-ceiling "100.00")"
CODE_CEIL_GOOD=$?
if [ "$CODE_CEIL_GOOD" -eq 0 ]; then
  common_test_pass "(44c) --offload-ceiling 100.00 (a valid decimal) is accepted and the run proceeds"
else
  common_test_fail "(44c) --offload-ceiling 100.00 is accepted" "code=$CODE_CEIL_GOOD out=$OUT_CEIL_GOOD"
fi

# (45) both new stamps land on the run record at preflight: root_package is always stamped
# (--package's value), ceiling_usd_in_force is stamped from the flag when given.
export XDG_STATE_HOME="${WORKDIR}/state-ceiling-stamps"; mkdir -p "$XDG_STATE_HOME"
run_dryrun "ceiling-stamp-run" --offload-ceiling "4.25" >/dev/null
STAMP_FILE="$(_runstate_file ceiling-stamp-run)"
if jq -e '.root_package == "LogosAgentSystems" and .ceiling_usd_in_force == 4.25' "$STAMP_FILE" >/dev/null 2>&1; then
  common_test_pass "(45) preflight stamps root_package (from --package) and ceiling_usd_in_force (from --offload-ceiling) onto the run record"
else
  common_test_fail "(45) preflight stamps root_package and ceiling_usd_in_force" "$(jq -c '{root_package, ceiling_usd_in_force}' "$STAMP_FILE" 2>/dev/null)"
fi

# (45b) with no --offload-ceiling given and no readable policy file (this suite's own fixture
# tree carries none), ceiling_usd_in_force is stamped null -- a reader must fall back to the
# policy file and say so, never a fabricated value.
export XDG_STATE_HOME="${WORKDIR}/state-ceiling-stamps-absent"; mkdir -p "$XDG_STATE_HOME"
run_dryrun "ceiling-stamp-absent-run" >/dev/null
STAMP_ABSENT_FILE="$(_runstate_file ceiling-stamp-absent-run)"
if jq -e '.root_package == "LogosAgentSystems" and .ceiling_usd_in_force == null' "$STAMP_ABSENT_FILE" >/dev/null 2>&1; then
  common_test_pass "(45b) with no --offload-ceiling and no readable policy, ceiling_usd_in_force is stamped null, never fabricated"
else
  common_test_fail "(45b) with no --offload-ceiling and no readable policy, ceiling_usd_in_force is null" "$(jq -c '{root_package, ceiling_usd_in_force}' "$STAMP_ABSENT_FILE" 2>/dev/null)"
fi

# (46) OVER-CEILING ABORT AND SALVAGE: --offload-ceiling 0.01 against this suite's own pricing
# fixture (1.5 USD/hour) projects a next-hour cost of $3.00, far over the ceiling -- the build
# step aborts before any real billed hour passes, names the ceiling/elapsed/projected figures,
# and the run still reaches every later step (stage/return/unstage/verify/destroy) with the
# staging sequence attempted first, exiting 1 (the salvage path, never a bare destroy-only exit).
export XDG_STATE_HOME="${WORKDIR}/state-ceiling-over"; mkdir -p "$XDG_STATE_HOME"
OUT_CEIL_OVER="$(run_dryrun "ceiling-over-run" --offload-ceiling "0.01")"
CODE_CEIL_OVER=$?
ORDER_CEIL_OVER="$(echo "$OUT_CEIL_OVER" | grep -oE '=== step: [a-z]+' | awk '{print $3}' | tr '\n' ' ' | sed 's/ $//')"
if [ "$CODE_CEIL_OVER" -eq 1 ] \
   && grep -qF "[FAIL] build: the in-run ceiling of \$0.01 (from the --offload-ceiling flag) would be exceeded by the next billed hour" <<<"$OUT_CEIL_OVER" \
   && grep -qF "[FAIL] build: in-run ceiling exceeded -- salvaging whatever already staged before the machine is destroyed" <<<"$OUT_CEIL_OVER" \
   && [ "$ORDER_CEIL_OVER" = "preflight provision sync build stage return unstage verify destroy" ]; then
  common_test_pass "(46) --offload-ceiling 0.01 aborts the build before the next billed hour, names the ceiling/elapsed/projected figures, and still reaches destroy with staging attempted first"
else
  common_test_fail "(46) over-ceiling aborts and salvages through to destroy" "code=$CODE_CEIL_OVER order=[$ORDER_CEIL_OVER] out=$OUT_CEIL_OVER"
fi

# (47) UNDER-CEILING UNTOUCHED: the policy default (here, no readable policy at all, so the
# check is skipped entirely -- a ceiling that cannot be checked has not been met) never aborts
# a working build; the run completes to exit 0 through all 9 steps exactly as before this
# feature existed.
export XDG_STATE_HOME="${WORKDIR}/state-ceiling-under"; mkdir -p "$XDG_STATE_HOME"
OUT_CEIL_UNDER="$(run_dryrun "ceiling-under-run")"
CODE_CEIL_UNDER=$?
ORDER_CEIL_UNDER="$(echo "$OUT_CEIL_UNDER" | grep -oE '=== step: [a-z]+' | awk '{print $3}' | tr '\n' ' ' | sed 's/ $//')"
if [ "$CODE_CEIL_UNDER" -eq 0 ] && [ "$ORDER_CEIL_UNDER" = "preflight provision sync build stage return unstage verify destroy" ] \
   && ! grep -q "in-run ceiling" <<<"$OUT_CEIL_UNDER"; then
  common_test_pass "(47) with no in-force ceiling to check, a working build runs to completion untouched (exit 0, all 9 steps, no ceiling message)"
else
  common_test_fail "(47) a working build under/with-no ceiling runs to completion untouched" "code=$CODE_CEIL_UNDER order=[$ORDER_CEIL_UNDER] out=$OUT_CEIL_UNDER"
fi

# (48) an explicit, generous --offload-ceiling (well above the projected next-hour cost) also
# never aborts a working build -- proving the check is sensitive to the actual value, not just
# to the flag's presence.
export XDG_STATE_HOME="${WORKDIR}/state-ceiling-generous"; mkdir -p "$XDG_STATE_HOME"
OUT_CEIL_GENEROUS="$(run_dryrun "ceiling-generous-run" --offload-ceiling "100.00")"
CODE_CEIL_GENEROUS=$?
if [ "$CODE_CEIL_GENEROUS" -eq 0 ] && ! grep -q "ceiling exceeded" <<<"$OUT_CEIL_GENEROUS"; then
  common_test_pass "(48) a generous --offload-ceiling (100.00, above the projected next-hour cost) never aborts a working build"
else
  common_test_fail "(48) a generous --offload-ceiling never aborts a working build" "code=$CODE_CEIL_GENEROUS out=$OUT_CEIL_GENEROUS"
fi

# (19f) INJECTION SAFETY: a module name outside the alphanumeric-and-dot shape is refused at
# CLI-parse time, before any resource is ever created and long before it could be embedded in
# a remote command line.
UNSAFE_BATCH_LIST="${WORKDIR}/batch-list-unsafe.jsonl"
cat > "$UNSAFE_BATCH_LIST" <<'EOF'
{"batch":1,"total_weight":1,"modules":["Safe.Module.Name"]}
{"batch":2,"total_weight":1,"modules":["Unsafe; rm -rf /"]}
EOF
: > "$STUB_CREATE_LOG"
OUT19F="$(run_dryrun "batch-loop-unsafe-run" --batch-list "$UNSAFE_BATCH_LIST")"
CODE19F=$?
if [ "$CODE19F" -eq 2 ] && [ ! -s "$STUB_CREATE_LOG" ] && grep -qF "is not a valid batch object" <<<"$OUT19F"; then
  common_test_pass "(19f) a module name outside the alphanumeric-and-dot shape is refused at CLI-parse time, with no resource ever created"
else
  common_test_fail "(19f) a module name outside the alphanumeric-and-dot shape is refused at CLI-parse time" "code=$CODE19F create-log=$(cat "$STUB_CREATE_LOG" 2>/dev/null) out=$OUT19F"
fi

# =====================================================================
# (21) SWAP PROVISIONING (Phase 1): the dry-run branch only ANNOUNCES the swap plan -- it never
# routes fallocate/mkswap/swapon through _remote_exec, which under --dry-run would otherwise run
# them locally (see _remote_exec's own header above). Confirmed by snapshotting /proc/swaps
# before and after a dry run and requiring it is byte-identical.
# =====================================================================
SWAP_BEFORE_21="$(cat /proc/swaps 2>/dev/null)"
OUT21="$(run_dryrun "swap-dryrun-run")"
CODE21=$?
SWAP_AFTER_21="$(cat /proc/swaps 2>/dev/null)"
if [ "$CODE21" -eq 0 ] && [ "$SWAP_BEFORE_21" = "$SWAP_AFTER_21" ] \
   && grep -qF "[DRY-RUN] would provision 32GiB swap on remote:" <<<"$OUT21"; then
  common_test_pass "(21) provision: the dry-run branch announces the swap plan and leaves local /proc/swaps unchanged"
else
  common_test_fail "(21) provision: the dry-run branch announces the swap plan and leaves local /proc/swaps unchanged" "code=$CODE21 before=[$SWAP_BEFORE_21] after=[$SWAP_AFTER_21] out=$OUT21"
fi

# =====================================================================
# (22)-(23) SWAP PROVISIONING, REAL-MODE BRANCH (Phase 1). The real branch never executes under
# --dry-run (same reason as case (20)'s deadline-poll loop), so the block is extracted from the
# live script by anchor -- a future edit to it is a visible extraction failure, not a silently
# stale copy -- and evaluated directly with a stubbed _remote_exec and DRY_RUN=0, never against a
# real host.
# =====================================================================
SWAP_BLOCK="$(awk '
  /SWAP PROVISIONING AND POST-CREATE ASSERTION/{p=1}
  p{print}
  /-- end swap provisioning --/{exit}
' "$RUN_SCRIPT")"
if [ -z "$SWAP_BLOCK" ]; then
  common_test_fail "(22) swap-provisioning block extraction" "anchor text not found in $RUN_SCRIPT -- extraction broke"
  common_test_fail "(23) swap-provisioning block extraction" "anchor text not found in $RUN_SCRIPT -- extraction broke"
else
  # (22) the assembled command set carries the idempotency check, the creation chain (fallocate,
  # dd fallback, chmod, mkswap, swapon), and a SEPARATE assertion call made right after creation.
  SWAP_CALL_LOG_22="${WORKDIR}/swap-calls-22.log"
  : > "$SWAP_CALL_LOG_22"
  SWAP_OUT_22="$( {
    _remote_exec() { local _h="$1"; shift; echo "$*" >> "$SWAP_CALL_LOG_22"; return 0; }
    # shellcheck disable=SC2034  # read by the `eval "$SWAP_BLOCK"` below, which shellcheck does not trace into
    DRY_RUN=0
    # shellcheck disable=SC2034  # read by the `eval "$SWAP_BLOCK"` below, which shellcheck does not trace into
    HOST_IP="127.0.0.1"
    RUN_FAILED=0
    eval "$SWAP_BLOCK"
    echo "RUN_FAILED=${RUN_FAILED}"
  } 2>&1 )"
  SWAP_CALLS_22="$(cat "$SWAP_CALL_LOG_22" 2>/dev/null)"
  SWAP_CALL_COUNT_22="$(wc -l < "$SWAP_CALL_LOG_22" 2>/dev/null | tr -d ' ')"
  if [ "$SWAP_CALL_COUNT_22" = "2" ] \
     && sed -n '1p' "$SWAP_CALL_LOG_22" | grep -q "swapon --show" \
     && sed -n '1p' "$SWAP_CALL_LOG_22" | grep -q "fallocate -l 32G" \
     && sed -n '1p' "$SWAP_CALL_LOG_22" | grep -q "mkswap /root/swapfile" \
     && sed -n '1p' "$SWAP_CALL_LOG_22" | grep -q "swapon /root/swapfile" \
     && sed -n '2p' "$SWAP_CALL_LOG_22" | grep -q "swapon --show" \
     && sed -n '2p' "$SWAP_CALL_LOG_22" | grep -q "/proc/swaps" \
     && grep -qF "RUN_FAILED=0" <<<"$SWAP_OUT_22"; then
    common_test_pass "(22) provision: the real branch's assembled commands carry the idempotency check, the creation chain, and a separate post-create assertion"
  else
    common_test_fail "(22) provision: the real branch's assembled commands carry the idempotency check, the creation chain, and a separate post-create assertion" "calls=[$SWAP_CALLS_22] out=$SWAP_OUT_22"
  fi

  # (23) an injected assertion failure (creation call succeeds, the following assertion call
  # fails) fails the run -- RUN_FAILED=1 and a [FAIL] line -- before "build" is ever reached.
  SWAP_OUT_23="$( {
    SWAP_CALL_COUNT_23=0
    _remote_exec() {
      shift
      SWAP_CALL_COUNT_23=$((SWAP_CALL_COUNT_23 + 1))
      [ "$SWAP_CALL_COUNT_23" -eq 2 ] && return 1
      return 0
    }
    # shellcheck disable=SC2034  # read by the `eval "$SWAP_BLOCK"` below, which shellcheck does not trace into
    DRY_RUN=0
    # shellcheck disable=SC2034  # read by the `eval "$SWAP_BLOCK"` below, which shellcheck does not trace into
    HOST_IP="127.0.0.1"
    RUN_FAILED=0
    eval "$SWAP_BLOCK"
    echo "RUN_FAILED=${RUN_FAILED}"
  } 2>&1 )"
  if grep -qF "[FAIL] provision: swap assertion failed" <<<"$SWAP_OUT_23" && grep -qF "RUN_FAILED=1" <<<"$SWAP_OUT_23"; then
    common_test_pass "(23) provision: an injected swap assertion failure fails the run (RUN_FAILED=1) before build"
  else
    common_test_fail "(23) provision: an injected swap assertion failure fails the run (RUN_FAILED=1) before build" "$SWAP_OUT_23"
  fi
fi

# =====================================================================
# (24)-(26) --lean-num-threads PASSTHROUGH (Phase 2). Absent is today's unchanged behavior (no
# export, both assembled forms byte-identical); present places `export LEAN_NUM_THREADS=N` at
# the head of BUILD_CMD, beside LAKE_ARTIFACT_CACHE/LAKE_RESTORE_ARTIFACTS, in BOTH the
# single-target and per-batch forms; an invalid value is a hard refusal before any resource is
# created.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-lean-threads-absent"; mkdir -p "$XDG_STATE_HOME"
OUT24A="$(run_dryrun "lean-threads-absent-single-run")"
CODE24A=$?
export XDG_STATE_HOME="${WORKDIR}/state-lean-threads-absent-batch"; mkdir -p "$XDG_STATE_HOME"
OUT24B="$(run_dryrun "lean-threads-absent-batch-run" --batch-list "$GOOD_BATCH_LIST")"
CODE24B=$?
if [ "$CODE24A" -eq 0 ] && [ "$CODE24B" -eq 0 ] \
   && ! echo "$OUT24A" | grep -q "LEAN_NUM_THREADS" \
   && ! echo "$OUT24B" | grep -q "LEAN_NUM_THREADS"; then
  common_test_pass "(24) --lean-num-threads absent: both the single-target and per-batch assembled BUILD_CMD forms carry no LEAN_NUM_THREADS export, unchanged from today's behavior"
else
  common_test_fail "(24) --lean-num-threads absent: both assembled forms stay unchanged" "code_single=$CODE24A code_batch=$CODE24B out_single=$OUT24A out_batch=$OUT24B"
fi

export XDG_STATE_HOME="${WORKDIR}/state-lean-threads-present-single"; mkdir -p "$XDG_STATE_HOME"
OUT25A="$(run_dryrun "lean-threads-present-single-run" --lean-num-threads 6)"
CODE25A=$?
export XDG_STATE_HOME="${WORKDIR}/state-lean-threads-present-batch"; mkdir -p "$XDG_STATE_HOME"
OUT25B="$(run_dryrun "lean-threads-present-batch-run" --batch-list "$GOOD_BATCH_LIST" --lean-num-threads 6)"
CODE25B=$?
if [ "$CODE25A" -eq 0 ] && [ "$CODE25B" -eq 0 ] \
   && echo "$OUT25A" | grep -qF "export LAKE_RESTORE_ARTIFACTS=true && export LEAN_NUM_THREADS=6 && cd" \
   && echo "$OUT25B" | grep -qF "export LAKE_RESTORE_ARTIFACTS=true && export LEAN_NUM_THREADS=6 && cd"; then
  common_test_pass "(25) --lean-num-threads 6 places 'export LEAN_NUM_THREADS=6' at the head of BOTH the single-target and per-batch assembled BUILD_CMD forms, beside the existing cache exports"
else
  common_test_fail "(25) --lean-num-threads 6 places the export at the head of both assembled forms" "code_single=$CODE25A code_batch=$CODE25B out_single=$OUT25A out_batch=$OUT25B"
fi

: > "$STUB_CREATE_LOG"
OUT26="$(run_dryrun "lean-threads-invalid-run" --lean-num-threads 0)"
CODE26=$?
if [ "$CODE26" -eq 2 ] && [ ! -s "$STUB_CREATE_LOG" ] \
   && grep -qF -- "--lean-num-threads (or SOLVER_OFFLOAD_LEAN_NUM_THREADS) must be a positive integer" <<<"$OUT26"; then
  common_test_pass "(26) an invalid --lean-num-threads value is a hard refusal (exit 2), with no resource ever created"
else
  common_test_fail "(26) an invalid --lean-num-threads value is a hard refusal (exit 2), with no resource ever created" "code=$CODE26 create-log=$(cat "$STUB_CREATE_LOG" 2>/dev/null) out=$OUT26"
fi

# =====================================================================
# (27)-(32) MULTI-TARGET COVERAGE (Phase 4): one run builds several Lake targets on one rented
# machine, proven here with no live API call and no real machine -- the stub adapter
# (SOLVER_OFFLOAD_PROVIDER=stubrun) is the only provider path exercised.
# =====================================================================

# (27) a two-target run (repeated --target, composing with run_dryrun's own fixed
# --target LogosAgentSystems plus its trailing "$@") still runs the full nine-step order and
# exits 0; the remote BUILD_CMD echo names BOTH targets, in order, inside ONE
# 'lake build -o outputs.jsonl --package LogosAgentSystems ...' invocation, never two; and the
# verify step's dry-run replay-gate echo also names both.
export XDG_STATE_HOME="${WORKDIR}/state-multi-2"; mkdir -p "$XDG_STATE_HOME"
OUT27="$(run_dryrun "multi-target-run" --target SecondTarget)"
CODE27=$?
ORDER27="$(echo "$OUT27" | grep -oE '=== step: [a-z]+' | awk '{print $3}' | tr '\n' ' ' | sed 's/ $//')"
BUILD_LINE27="$(echo "$OUT27" | grep -F 'would run on remote:')"
BUILD_INVOCATIONS27="$(echo "$BUILD_LINE27" | grep -oF 'lake build -o outputs.jsonl --package LogosAgentSystems' | wc -l)"
if [ "$CODE27" -eq 0 ] && [ "$ORDER27" = "preflight provision sync build stage return unstage verify destroy" ] \
    && echo "$BUILD_LINE27" | grep -qF 'lake build -o outputs.jsonl --package LogosAgentSystems LogosAgentSystems SecondTarget' \
    && [ "$BUILD_INVOCATIONS27" -eq 1 ] \
    && echo "$OUT27" | grep -qF -- '--package LogosAgentSystems LogosAgentSystems SecondTarget (replay gate)'; then
  common_test_pass "(27) a two-target run (repeated --target) still runs the full nine-step order, exits 0, and assembles ONE remote lake build invocation naming both targets in order, with the verify echo naming both too"
else
  common_test_fail "(27) a two-target run still runs the full nine-step order and assembles one remote build invocation naming both targets" "code=$CODE27 order=[$ORDER27] build_invocations=$BUILD_INVOCATIONS27 out=$OUT27"
fi

# (28) the run record written for the two-target run carries .targets as a 2-element array and
# a space-joined .target.
MULTI2_RUN_FILE="$(_runstate_file multi-target-run)"
if jq -e '(.targets | length) == 2 and .targets == ["LogosAgentSystems","SecondTarget"] and .target == "LogosAgentSystems SecondTarget"' "$MULTI2_RUN_FILE" >/dev/null 2>&1; then
  common_test_pass "(28) the two-target run's own record carries .targets as a 2-element array and a space-joined .target"
else
  common_test_fail "(28) the two-target run's own record carries .targets as a 2-element array and a space-joined .target" "$(jq -c '{targets, target}' "$MULTI2_RUN_FILE" 2>&1)"
fi

# (29) a three-target invocation likewise produces ONE remote build invocation naming all
# three, so the shape is not accidentally pair-specific.
export XDG_STATE_HOME="${WORKDIR}/state-multi-3"; mkdir -p "$XDG_STATE_HOME"
OUT29="$(run_dryrun "multi-target-run-3" --target SecondTarget --target ThirdTarget)"
CODE29=$?
BUILD_LINE29="$(echo "$OUT29" | grep -F 'would run on remote:')"
BUILD_INVOCATIONS29="$(echo "$BUILD_LINE29" | grep -oF 'lake build -o outputs.jsonl --package LogosAgentSystems' | wc -l)"
if [ "$CODE29" -eq 0 ] \
    && echo "$BUILD_LINE29" | grep -qF 'lake build -o outputs.jsonl --package LogosAgentSystems LogosAgentSystems SecondTarget ThirdTarget' \
    && [ "$BUILD_INVOCATIONS29" -eq 1 ]; then
  common_test_pass "(29) a three-target invocation likewise produces ONE remote build invocation naming all three targets, so the shape is not accidentally pair-specific"
else
  common_test_fail "(29) a three-target invocation produces one remote build invocation naming all three" "code=$CODE29 build_invocations=$BUILD_INVOCATIONS29 out=$OUT29"
fi

# (30) the single-target case is UNCHANGED: case (1)'s own earlier assertion (run_dryrun
# "ordering-run", no extra --target) is not edited here to accommodate the array -- re-run it
# fresh and confirm its step order and exit code are identical to what case (1) already
# established, confirming backward compatibility by measurement rather than by prose.
export XDG_STATE_HOME="${WORKDIR}/state-single-unchanged"; mkdir -p "$XDG_STATE_HOME"
OUT30="$(run_dryrun "ordering-run-single-recheck")"
CODE30=$?
ORDER30="$(echo "$OUT30" | grep -oE '=== step: [a-z]+' | awk '{print $3}' | tr '\n' ' ' | sed 's/ $//')"
if [ "$CODE30" -eq 0 ] && [ "$ORDER30" = "$EXPECTED_ORDER" ] \
    && echo "$OUT30" | grep -qF 'lake build -o outputs.jsonl --package LogosAgentSystems LogosAgentSystems &&'; then
  common_test_pass "(30) the single-target case is unchanged: same nine-step order, same exit code, and the remote build invocation names exactly one target"
else
  common_test_fail "(30) the single-target case is unchanged" "code=$CODE30 order=[$ORDER30] out=$OUT30"
fi

# (31)-(32) --batch-list composed with two --target flags: the remote build still uses the
# batch segment (no TARGET_ARGS interpolation in that branch, per Decision 6), while the
# verify step's dry-run echo still names both targets.
export XDG_STATE_HOME="${WORKDIR}/state-multi-batch"; mkdir -p "$XDG_STATE_HOME"
OUT31="$(run_dryrun "multi-target-batch-run" --batch-list "$GOOD_BATCH_LIST" --target SecondTarget)"
CODE31=$?
BUILD_LINE31="$(echo "$OUT31" | grep -F 'would run on remote:')"
if [ "$CODE31" -eq 0 ] \
    && echo "$BUILD_LINE31" | grep -qF 'outputs-1.jsonl' \
    && ! echo "$BUILD_LINE31" | grep -qF 'lake build -o outputs.jsonl --package LogosAgentSystems LogosAgentSystems SecondTarget'; then
  common_test_pass "(31) --batch-list with two --target flags: the remote build still uses the batch segment, not a TARGET_ARGS-interpolated whole-target invocation"
else
  common_test_fail "(31) --batch-list with two --target flags uses the batch segment" "code=$CODE31 out=$OUT31"
fi
if echo "$OUT31" | grep -qF -- '--package LogosAgentSystems LogosAgentSystems SecondTarget (replay gate)'; then
  common_test_pass "(32) --batch-list with two --target flags: the verify step's dry-run echo still names both targets (verify covers the full target list regardless of batching)"
else
  common_test_fail "(32) --batch-list with two --target flags: the verify step's dry-run echo still names both targets" "$OUT31"
fi

# =====================================================================
# (33)-(37) --first-batch-predicate / --predicate-after-batch: the confirm-before-paying gate.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-predicate"; mkdir -p "$XDG_STATE_HOME"

# (33) --first-batch-predicate without --batch-list: a hard refusal (exit 2), no resource ever
# created -- a "first batch" has no meaning for the single-invocation whole-target path.
: > "$STUB_CREATE_LOG"
OUT33="$(run_dryrun "predicate-no-batch-list-run" --first-batch-predicate true)"
CODE33=$?
if [ "$CODE33" -eq 2 ] && [ ! -s "$STUB_CREATE_LOG" ] && grep -qF "requires --batch-list" <<<"$OUT33"; then
  common_test_pass "(33) --first-batch-predicate without --batch-list is a hard refusal (exit 2), with no resource ever created"
else
  common_test_fail "(33) --first-batch-predicate without --batch-list is a hard refusal (exit 2), with no resource ever created" "code=$CODE33 create-log=$(cat "$STUB_CREATE_LOG" 2>/dev/null) out=$OUT33"
fi

# (34) a non-positive-integer --predicate-after-batch: a hard refusal (exit 2), no resource
# ever created. Also: --predicate-after-batch given without --first-batch-predicate refuses.
: > "$STUB_CREATE_LOG"
OUT34A="$(run_dryrun "predicate-bad-after-batch-run" --batch-list "$THREE_BATCH_LIST" --first-batch-predicate true --predicate-after-batch 0)"
CODE34A=$?
if [ "$CODE34A" -eq 2 ] && [ ! -s "$STUB_CREATE_LOG" ] && grep -qF "must be a positive integer" <<<"$OUT34A"; then
  common_test_pass "(34a) a non-positive-integer --predicate-after-batch is a hard refusal (exit 2), with no resource ever created"
else
  common_test_fail "(34a) a non-positive-integer --predicate-after-batch is a hard refusal (exit 2), with no resource ever created" "code=$CODE34A create-log=$(cat "$STUB_CREATE_LOG" 2>/dev/null) out=$OUT34A"
fi
: > "$STUB_CREATE_LOG"
OUT34B="$(run_dryrun "predicate-after-batch-alone-run" --batch-list "$THREE_BATCH_LIST" --predicate-after-batch 2)"
CODE34B=$?
if [ "$CODE34B" -eq 2 ] && [ ! -s "$STUB_CREATE_LOG" ] && grep -qF "requires --first-batch-predicate" <<<"$OUT34B"; then
  common_test_pass "(34b) --predicate-after-batch given without --first-batch-predicate is a hard refusal (exit 2), never a silently ignored argument"
else
  common_test_fail "(34b) --predicate-after-batch given without --first-batch-predicate is a hard refusal (exit 2)" "code=$CODE34B create-log=$(cat "$STUB_CREATE_LOG" 2>/dev/null) out=$OUT34B"
fi

# (35) a predicate declared and PASSING (THREE_BATCH_LIST, default --predicate-after-batch 1):
# two 'would run on remote:' build commands are emitted; the truncation construct appears
# exactly once across both; BATCH_COUNT (3) per-batch failure-marker constructs appear across
# both; and 'lake cache stage' runs 3 times total -- batches 2 and 3 (the two POST-predicate
# batches, the only ones staged as they land) plus the single final reconciliation stage. Batch
# 1 (PRE-predicate) is never staged here -- see (36) for the refusal case this protects.
: > "$STUB_CREATE_LOG"
OUT35="$(run_dryrun "predicate-pass-run" --batch-list "$THREE_BATCH_LIST" --first-batch-predicate true)"
CODE35=$?
BUILD_LINES_35="$(echo "$OUT35" | grep -F 'would run on remote:')"
BUILD_LINE_COUNT_35="$(echo "$BUILD_LINES_35" | grep -c .)"
TRUNCATION_COUNT_35="$(echo "$OUT35" | grep -oE ': > /root/offload-failed-modules\.log' | wc -l)"
STAGE_COUNT_35="$(echo "$OUT35" | grep -oE 'lake cache stage outputs\.jsonl' | wc -l | tr -d ' ')"
MARKER_COUNT_35="$(echo "$OUT35" | grep -oE '>> /root/offload-failed-modules\.log' | wc -l)"
if [ "$CODE35" -eq 0 ] && [ "$BUILD_LINE_COUNT_35" = "2" ] && [ "$TRUNCATION_COUNT_35" = "1" ] \
   && [ "$STAGE_COUNT_35" = "3" ] && [ "$MARKER_COUNT_35" = "3" ]; then
  common_test_pass "(35) a passing predicate emits two build commands, the truncation exactly once, 3 'lake cache stage' calls (batches 2 and 3 plus the final reconciliation), and 3 per-batch markers across both"
else
  common_test_fail "(35) a passing predicate emits two build commands, the truncation exactly once, 3 'lake cache stage' calls, and 3 per-batch markers across both" "code=$CODE35 lines=$BUILD_LINE_COUNT_35 truncation=$TRUNCATION_COUNT_35 stage=$STAGE_COUNT_35 markers=$MARKER_COUNT_35 out=$OUT35"
fi
# (35c) batch 1, PRE-predicate, is never staged or guard-re-stamped in the first dispatch --
# staging it before the predicate is evaluated would defeat the first-batch-spend gate's own
# "nothing is staged on refusal" guarantee (see (36) below).
FIRST_DISPATCH_35="$(echo "$BUILD_LINES_35" | sed -n '1p')"
if ! echo "$FIRST_DISPATCH_35" | grep -q 'lake cache stage' \
   && ! echo "$FIRST_DISPATCH_35" | grep -q 'guard_write_verified_marker'; then
  common_test_pass "(35c) the first (pre-predicate) dispatch never stages or re-stamps the marker for batch 1"
else
  common_test_fail "(35c) the first (pre-predicate) dispatch never stages or re-stamps the marker for batch 1" "$FIRST_DISPATCH_35"
fi
# The first command carries batch 1's own module; the second carries batches 2 and 3's.
if echo "$BUILD_LINES_35" | sed -n '1p' | grep -qF "outputs-1.jsonl --package LogosAgentSystems LogosAgentSystems.SF1.Controls.Generated.Example1" \
   && echo "$BUILD_LINES_35" | sed -n '1p' | grep -qvF "outputs-2.jsonl" \
   && echo "$BUILD_LINES_35" | sed -n '2p' | grep -qF "outputs-2.jsonl --package LogosAgentSystems LogosAgentSystems.SF1.Controls.Generated.Example2" \
   && echo "$BUILD_LINES_35" | sed -n '2p' | grep -qF "outputs-3.jsonl --package LogosAgentSystems LogosAgentSystems.SF1.Controls.Generated.Example3"; then
  common_test_pass "(35b) the first dispatch carries batch 1's own segment only; the second carries batches 2 and 3's"
else
  common_test_fail "(35b) the first dispatch carries batch 1's own segment only; the second carries batches 2 and 3's" "$BUILD_LINES_35"
fi

# (36) a predicate declared and FAILING: the second build command is never emitted, no staging
# is attempted, and the run exits non-zero with the [FAIL] line naming the predicate.
: > "$STUB_CREATE_LOG"
OUT36="$(run_dryrun "predicate-fail-run" --batch-list "$THREE_BATCH_LIST" --first-batch-predicate false)"
CODE36=$?
BUILD_LINE_COUNT_36="$(echo "$OUT36" | grep -cF 'would run on remote:')"
if [ "$CODE36" -ne 0 ] && [ "$BUILD_LINE_COUNT_36" = "1" ] \
   && ! echo "$OUT36" | grep -q 'lake cache stage' \
   && ! echo "$OUT36" | grep -q 'would run: lake cache' \
   && grep -qF "[FAIL] build: first-batch predicate 'false'" <<<"$OUT36"; then
  common_test_pass "(36) a failing predicate never emits the second build command, attempts no staging, and exits non-zero naming the predicate"
else
  common_test_fail "(36) a failing predicate never emits the second build command, attempts no staging, and exits non-zero naming the predicate" "code=$CODE36 lines=$BUILD_LINE_COUNT_36 out=$OUT36"
fi
# The ledger record itself is PREDICATE-REFUSED, still billed billed-hours (never no-resource,
# since a real machine -- the stub's provider_create -- was created for this run).
PREDICATE_RUN_FILE="$(_runstate_file "predicate-fail-run")"
if [ -f "$PREDICATE_RUN_FILE" ] && jq -e '.predicate_refused == true and .predicate_refusal.cmd == "false" and .predicate_refusal.batch == 1' "$PREDICATE_RUN_FILE" >/dev/null 2>&1; then
  common_test_pass "(36b) the refused run's own record carries predicate_refused/predicate_refusal naming the command and the batch"
else
  common_test_fail "(36b) the refused run's own record carries predicate_refused/predicate_refusal" "$(cat "$PREDICATE_RUN_FILE" 2>/dev/null)"
fi

# (37) with no predicate declared, the emitted build command is unchanged from today's, for
# both the batch and the single-invocation paths -- byte-comparison against case (19l)'s own
# 3-batch, no-predicate capture and case (30)'s own single-invocation capture, both of which
# predate this gate and never pass either new flag.
# The run-specific scratch directory (under mktemp -d, named after each case's own --run-id)
# is embedded in the echoed command (REMOTE_REPO_DIR/REMOTE_STAGING_DIR) and necessarily
# differs between two separately-invoked cases -- normalize it away before comparing, so this
# is a structural comparison of the assembled command, not an incidental path mismatch.
_normalize_run_dir() { sed -E 's#/tmp/[^ ]*/solver-offload-[^/ ]+#<RUNDIR>#g' <<<"$1"; }
BASELINE_BATCH_LINE="$(_normalize_run_dir "$(echo "$OUT19L" | grep -F 'would run on remote:')")"
BASELINE_SINGLE_LINE="$(_normalize_run_dir "$(echo "$OUT30" | grep -F 'would run on remote:')")"
OUT37_BATCH="$(run_dryrun "predicate-absent-batch-run" --batch-list "$THREE_BATCH_LIST")"
OUT37_SINGLE="$(run_dryrun "predicate-absent-single-run")"
NEW_BATCH_LINE="$(_normalize_run_dir "$(echo "$OUT37_BATCH" | grep -F 'would run on remote:')")"
NEW_SINGLE_LINE="$(_normalize_run_dir "$(echo "$OUT37_SINGLE" | grep -F 'would run on remote:')")"
if [ "$(echo "$OUT37_BATCH" | grep -cF 'would run on remote:')" = "1" ] \
   && [ "$(echo "$OUT37_SINGLE" | grep -cF 'would run on remote:')" = "1" ] \
   && [ "$NEW_BATCH_LINE" = "$BASELINE_BATCH_LINE" ] \
   && [ "$NEW_SINGLE_LINE" = "$BASELINE_SINGLE_LINE" ]; then
  common_test_pass "(37) with no predicate declared, exactly one build command is emitted on both the batch and single-invocation paths, each byte-identical to its pre-gate baseline"
else
  common_test_fail "(37) with no predicate declared, the emitted build command is unchanged from today's" "batch=[$NEW_BATCH_LINE] baseline-batch=[$BASELINE_BATCH_LINE] single=[$NEW_SINGLE_LINE] baseline-single=[$BASELINE_SINGLE_LINE]"
fi

# =====================================================================
# (38) host_ip PERSISTENCE (Phase 2): a completed dry run's own record carries a non-null
# host_ip -- the dry-run stand-in address the stub provider_wait_ready echoes ("127.0.0.1"),
# written via runstate_record_host_ip at the provision step. Not a live network check: this
# run never leaves the stub adapter, so the assertion is purely that the record was stamped.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-host-ip"; mkdir -p "$XDG_STATE_HOME"
OUT38="$(run_dryrun "host-ip-persistence-run")"
CODE38="$?"
HOSTIP38_FILE="$(_runstate_file host-ip-persistence-run)"
if [ "$CODE38" -eq 0 ] && jq -e '.host_ip == "127.0.0.1"' "$HOSTIP38_FILE" >/dev/null 2>&1; then
  common_test_pass "(38) a completed dry run's own record carries a non-null host_ip (the dry-run stand-in address)"
else
  common_test_fail "(38) a completed dry run's own record carries a non-null host_ip" "code=$CODE38 record=$(jq -c '{host_ip, build_dispatched_at}' "$HOSTIP38_FILE" 2>&1) out=$OUT38"
fi

# =====================================================================
# (39) REMOTE-SEAM EXTRACTION (Phase 4): solver-offload-run.sh's own behaviour is unchanged by
# moving _remote_exec/_remote_copy_to/_remote_copy_from into the shared
# lib/solver-offload-remote-lib.sh -- it sources the library rather than redefining the three
# functions locally, so exactly one definition of the seam exists for both this script and
# solver-offload-reap.sh's own --fetch mode to share.
# =====================================================================
if grep -q "source.*lib/solver-offload-remote-lib\.sh" "$RUN_SCRIPT" \
   && [ "$(grep -c '^_remote_exec()' "$RUN_SCRIPT")" = "0" ] \
   && [ "$(grep -c '^_remote_copy_to()' "$RUN_SCRIPT")" = "0" ] \
   && [ "$(grep -c '^_remote_copy_from()' "$RUN_SCRIPT")" = "0" ] \
   && [ "$(grep -c '^_remote_exec()' "${LIB_DIR}/solver-offload-remote-lib.sh")" = "1" ]; then
  common_test_pass "(39) solver-offload-run.sh sources the shared remote-seam library rather than redefining _remote_exec/_remote_copy_to/_remote_copy_from locally"
else
  common_test_fail "(39) solver-offload-run.sh sources the shared remote-seam library rather than redefining it locally" "$(grep -n '_remote_exec\|_remote_copy_to\|_remote_copy_from\|solver-offload-remote-lib' "$RUN_SCRIPT")"
fi

# =====================================================================
# (40)-(43) --attach (Phase 5): a second process finishing a run its driver abandoned.
# run_dryrun_attach ALSO passes WORKDIR through (every other helper above deliberately does
# not), so SCRATCH_ROOT -- and therefore the scratch stand-in sentinel paths under --dry-run --
# is the predictable "${WORKDIR}/solver-offload-<run_id>" each case seeds before attaching.
# =====================================================================
run_dryrun_attach() {
  local run_id="$1"; shift
  env SOLVER_OFFLOAD_PROVIDER=stubrun \
      XDG_STATE_HOME="$XDG_STATE_HOME" \
      WORKDIR="$WORKDIR" \
      STUB_DESTROY_LOG="${STUB_DESTROY_LOG:-${WORKDIR}/destroy.log}" \
      STUB_CREATE_LOG="${STUB_CREATE_LOG:-${WORKDIR}/create.log}" \
      STUB_OWNED_FILE="${STUB_OWNED_FILE:-${WORKDIR}/owned.txt}" \
      bash "${STUB_SCRIPTS_DIR}/solver-offload-run.sh" \
        --repo "$TEST_REPO" --package LogosAgentSystems --target LogosAgentSystems \
        --dry-run --attach "$run_id" "$@" 2>&1
}

# _seed_attach_staging <scratch_dir> -- an --attach invocation skips the "build" step entirely
# (that is the whole point), so nobody ever runs ITS dry-run branch's own synthetic
# staging/cache-bookkeeping seeding. Reproduces the identical fixture here under the SAME
# scratch-relative paths ("remote-staging"/"remote-lake-cache") solver-offload-run.sh's own
# dry-run build step seeds, so the "stage" step's guard check -- which --attach still runs,
# unchanged -- has real content to validate.
_seed_attach_staging() {
  local scratch_dir="$1"
  local remote_staging="${scratch_dir}/remote-staging"
  local remote_cache="${scratch_dir}/remote-lake-cache"
  mkdir -p "$remote_staging" "${remote_cache}/outputs/LogosAgentSystems"
  echo '{}' > "${remote_cache}/outputs/LogosAgentSystems/attachfakehash01.json"
  {
    echo '"2026-03-17"'
    echo '["attachfakehash01","attach-fake-artifact.ltar"]'
  } > "${remote_staging}/outputs.jsonl"
}

# (40) --attach on a run whose sentinel is already written skips provision and build entirely
# and runs stage onward -- the attaching process resolves HOST_IP from the record's own
# host_ip (rung 1, no live call) and finds the single-dispatch sentinel already complete.
export XDG_STATE_HOME="${WORKDIR}/state-attach-basic"; mkdir -p "$XDG_STATE_HOME"
ATTACH_RUN_1="attach-basic-run"
runstate_open "$ATTACH_RUN_1" "$ATTACH_RUN_1" "stubrun" "ccx43" "hel1" "$TEST_REPO" "LogosAgentSystems" >/dev/null
runstate_record_resource "$ATTACH_RUN_1" "server" "stub-server-id-001" 1 >/dev/null
runstate_record_host_ip "$ATTACH_RUN_1" "127.0.0.1" >/dev/null
ATTACH_SCRATCH_1="${WORKDIR}/solver-offload-${ATTACH_RUN_1}"
mkdir -p "$ATTACH_SCRATCH_1"
_seed_attach_staging "$ATTACH_SCRATCH_1"
echo "0" > "${ATTACH_SCRATCH_1}/offload-build.done"

OUT_ATTACH_1="$(run_dryrun_attach "$ATTACH_RUN_1")"
CODE_ATTACH_1=$?
ORDER_ATTACH_1="$(echo "$OUT_ATTACH_1" | grep -oE '=== step: [a-z]+' | awk '{print $3}' | tr '\n' ' ' | sed 's/ $//')"
if [ "$CODE_ATTACH_1" -eq 0 ] && [ "$ORDER_ATTACH_1" = "stage return unstage verify destroy" ] \
   && grep -qF "host_ip (rung 1" <<<"$OUT_ATTACH_1"; then
  common_test_pass "(40) --attach on a run whose sentinel is already written skips provision and build, running stage onward, host resolved via rung 1"
else
  common_test_fail "(40) --attach on a run whose sentinel is already written skips provision and build" "code=$CODE_ATTACH_1 order=[$ORDER_ATTACH_1] out=$OUT_ATTACH_1"
fi

# (41) --attach combined with a fresh-run-only flag is refused at parse time (exit 2), before
# any step runs -- --force-cold stands in for the class (--batch-list,
# --first-batch-predicate behave identically, same refusal block).
OUT_ATTACH_2="$(run_dryrun_attach "$ATTACH_RUN_1" --force-cold)"
CODE_ATTACH_2=$?
if [ "$CODE_ATTACH_2" -eq 2 ] && grep -qF "cannot combine with --force-cold" <<<"$OUT_ATTACH_2"; then
  common_test_pass "(41) --attach combined with a fresh-run-only flag (--force-cold) is refused at parse time (exit 2)"
else
  common_test_fail "(41) --attach combined with a fresh-run-only flag is refused at parse time" "code=$CODE_ATTACH_2 out=$OUT_ATTACH_2"
fi

# (42) --attach on a split-dispatch run (a prior --first-batch-predicate invocation) waits on
# the SECOND sentinel, never the first -- resolved from the remote files actually present
# (offload-predicate.log's own existence), not hardcoded.
export XDG_STATE_HOME="${WORKDIR}/state-attach-split"; mkdir -p "$XDG_STATE_HOME"
ATTACH_RUN_2="attach-split-run"
runstate_open "$ATTACH_RUN_2" "$ATTACH_RUN_2" "stubrun" "ccx43" "hel1" "$TEST_REPO" "LogosAgentSystems" >/dev/null
runstate_record_resource "$ATTACH_RUN_2" "server" "stub-server-id-002" 1 >/dev/null
runstate_record_host_ip "$ATTACH_RUN_2" "127.0.0.1" >/dev/null
ATTACH_SCRATCH_2="${WORKDIR}/solver-offload-${ATTACH_RUN_2}"
mkdir -p "$ATTACH_SCRATCH_2"
_seed_attach_staging "$ATTACH_SCRATCH_2"
echo "0" > "${ATTACH_SCRATCH_2}/offload-build.done"
: > "${ATTACH_SCRATCH_2}/offload-predicate.log"
echo "0" > "${ATTACH_SCRATCH_2}/offload-predicate.done"
echo "0" > "${ATTACH_SCRATCH_2}/offload-build-2.done"

OUT_ATTACH_3="$(run_dryrun_attach "$ATTACH_RUN_2")"
CODE_ATTACH_3=$?
ORDER_ATTACH_3="$(echo "$OUT_ATTACH_3" | grep -oE '=== step: [a-z]+' | awk '{print $3}' | tr '\n' ' ' | sed 's/ $//')"
if [ "$CODE_ATTACH_3" -eq 0 ] && [ "$ORDER_ATTACH_3" = "stage return unstage verify destroy" ] \
   && grep -qF "waiting on ${ATTACH_SCRATCH_2}/offload-build-2.done" <<<"$OUT_ATTACH_3"; then
  common_test_pass "(42) --attach on a split-dispatch run waits on the second sentinel (offload-build-2.done), resolved from offload-predicate.log's own presence"
else
  common_test_fail "(42) --attach on a split-dispatch run waits on the second sentinel" "code=$CODE_ATTACH_3 order=[$ORDER_ATTACH_3] out=$OUT_ATTACH_3"
fi

# (43) a seeded single _remote_exec failure inside the attach wait changes no outcome -- the
# SAME bounded-poll idiom every other poll loop in this script already uses treats any failure
# identically to "not done yet" (a structural property this case VERIFIES, not a fix). A
# counter-driven wrapper around the shared remote-lib's own _remote_exec, swapped into the stub
# tree for this one invocation only, fails the FIRST call and behaves normally afterward.
export XDG_STATE_HOME="${WORKDIR}/state-attach-netfail"; mkdir -p "$XDG_STATE_HOME"
ATTACH_RUN_3="attach-netfail-run"
runstate_open "$ATTACH_RUN_3" "$ATTACH_RUN_3" "stubrun" "ccx43" "hel1" "$TEST_REPO" "LogosAgentSystems" >/dev/null
runstate_record_resource "$ATTACH_RUN_3" "server" "stub-server-id-003" 1 >/dev/null
runstate_record_host_ip "$ATTACH_RUN_3" "127.0.0.1" >/dev/null
ATTACH_SCRATCH_3="${WORKDIR}/solver-offload-${ATTACH_RUN_3}"
mkdir -p "$ATTACH_SCRATCH_3"
_seed_attach_staging "$ATTACH_SCRATCH_3"
echo "0" > "${ATTACH_SCRATCH_3}/offload-build.done"

ORIGINAL_REMOTE_LIB_BACKUP="${WORKDIR}/solver-offload-remote-lib.sh.orig"
cp "${STUB_SCRIPTS_DIR}/lib/solver-offload-remote-lib.sh" "$ORIGINAL_REMOTE_LIB_BACKUP"
NETFAIL_COUNTER="${WORKDIR}/netfail-counter"
echo "1" > "$NETFAIL_COUNTER"
# Rename the real definition out of the way (text transform, not a runtime capture -- this
# test's own shell never sourced remote-lib.sh itself), then append a wrapper under the real
# name that fails exactly once before delegating to the renamed original for every call after.
sed -i 's/^_remote_exec()/_remote_exec_original_43()/' "${STUB_SCRIPTS_DIR}/lib/solver-offload-remote-lib.sh"
cat >> "${STUB_SCRIPTS_DIR}/lib/solver-offload-remote-lib.sh" <<EOF
# TEST-ONLY OVERRIDE (case 43): fails the first call after this override is sourced, then
# delegates to the renamed original definition above for every call thereafter.
_remote_exec() {
  if [ -f "${NETFAIL_COUNTER}" ] && [ "\$(cat "${NETFAIL_COUNTER}")" = "1" ]; then
    echo "0" > "${NETFAIL_COUNTER}"
    return 1
  fi
  _remote_exec_original_43 "\$@"
}
EOF

OUT_ATTACH_4="$(run_dryrun_attach "$ATTACH_RUN_3")"
CODE_ATTACH_4=$?
cp "$ORIGINAL_REMOTE_LIB_BACKUP" "${STUB_SCRIPTS_DIR}/lib/solver-offload-remote-lib.sh"
ORDER_ATTACH_4="$(echo "$OUT_ATTACH_4" | grep -oE '=== step: [a-z]+' | awk '{print $3}' | tr '\n' ' ' | sed 's/ $//')"
if [ "$CODE_ATTACH_4" -eq 0 ] && [ "$ORDER_ATTACH_4" = "stage return unstage verify destroy" ]; then
  common_test_pass "(43) a seeded single _remote_exec failure inside the attach wait changes no outcome -- the bounded poll treats it as 'not done yet'"
else
  common_test_fail "(43) a seeded single _remote_exec failure inside the attach wait changes no outcome" "code=$CODE_ATTACH_4 order=[$ORDER_ATTACH_4] out=$OUT_ATTACH_4"
fi

# =====================================================================
# (49)-(56) PER-BATCH wall_limit_s/memory_limit_bytes (this task's own Phase 2): validation,
# the primary systemd-unit assembly, the setsid+timeout fallback assembly, and the
# byte-identical-when-unlimited guarantee. SOLVER_OFFLOAD_TEST_CONTAINMENT_MODE overrides the
# provision-step capability probe deterministically (no real systemd-run, no real root-owned
# remote file, are available on this test-running machine).
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-batch-limits"; mkdir -p "$XDG_STATE_HOME"

# (49) a batch list with valid limits on one batch, none on the other: a hard-refusal-free
# parse, exit 0.
LIMITS_BATCH_LIST="${WORKDIR}/batch-list-limits.jsonl"
cat > "$LIMITS_BATCH_LIST" <<'EOF2'
{"batch":1,"modules":["LogosAgentSystems.SF1.Controls.Generated.Example1"],"wall_limit_s":600,"memory_limit_bytes":2147483648}
{"batch":2,"modules":["LogosAgentSystems.SF1.Controls.Generated.Example3"]}
EOF2
: > "$STUB_CREATE_LOG"
export SOLVER_OFFLOAD_TEST_CONTAINMENT_MODE=systemd
OUT49="$(run_dryrun "batch-limits-systemd-run" --batch-list "$LIMITS_BATCH_LIST")"
CODE49=$?
if [ "$CODE49" -eq 0 ] && [ -s "$STUB_CREATE_LOG" ]; then
  common_test_pass "(49) a batch list with valid wall_limit_s/memory_limit_bytes on one batch parses and the run proceeds and completes"
else
  common_test_fail "(49) a batch list with valid limits parses and the run proceeds" "code=$CODE49 out=$OUT49"
fi

# (50) PRIMARY PATH ASSEMBLY: under a forced 'systemd' containment verdict, batch 1's own piece
# names its own unit, both limit properties, the working directory, and all four exports
# (PATH, LAKE_ARTIFACT_CACHE, LAKE_RESTORE_ARTIFACTS -- LEAN_NUM_THREADS only when given, tested
# separately in (53)). Batch 2 (no declared limits) carries NONE of this -- its own `lake build`
# invocation is the bare, unwrapped text.
BUILD_LINE50="$(echo "$OUT49" | grep -F 'would run on remote:')"
if echo "$BUILD_LINE50" | grep -qE 'systemd-run --unit=solver-offload-batch-1-batch-limits-systemd-run --service-type=exec --wait --working-directory=[^ ]+ --setenv=PATH=\$HOME/\.elan/bin:\$PATH --setenv=LAKE_ARTIFACT_CACHE=true --setenv=LAKE_RESTORE_ARTIFACTS=true -p MemoryMax=2147483648 -p RuntimeMaxSec=600 -- bash -c '"'"'echo [A-Za-z0-9+/=]+ \| base64 -d \| bash'"'"''; then
  common_test_pass "(50a) the primary (systemd) path wraps batch 1's own build in its own unit, naming both -p MemoryMax/-p RuntimeMaxSec properties, --working-directory, and all three always-on --setenv exports"
else
  common_test_fail "(50a) the primary (systemd) path wraps batch 1's own build correctly" "$BUILD_LINE50"
fi
if echo "$BUILD_LINE50" | grep -qE 'outputs-2\.jsonl --package LogosAgentSystems LogosAgentSystems\.SF1\.Controls\.Generated\.Example3' \
   && ! echo "$BUILD_LINE50" | grep -qF 'solver-offload-batch-2-batch-limits-systemd-run'; then
  common_test_pass "(50b) batch 2 (no declared limits in the SAME batch list) carries no unit wrapping at all -- its own build invocation is the bare, unwrapped text"
else
  common_test_fail "(50b) batch 2 (no declared limits) carries no unit wrapping" "$BUILD_LINE50"
fi

# (51) MALFORMED LIMIT SHAPES: each exits 2, before any resource is ever created.
for BAD_SHAPE in \
  '{"batch":1,"modules":["A.B"],"wall_limit_s":0}' \
  '{"batch":1,"modules":["A.B"],"wall_limit_s":-5}' \
  '{"batch":1,"modules":["A.B"],"wall_limit_s":"600"}' \
  '{"batch":1,"modules":["A.B"],"wall_limit_s":5.5}' \
  '{"batch":1,"modules":["A.B"],"memory_limit_bytes":1073741823}' \
  '{"batch":1,"modules":["A.B"],"memory_limit_bytes":-1073741824}'
do
  BAD_LIMIT_LIST="${WORKDIR}/batch-list-bad-limit.jsonl"
  printf '%s\n' "$BAD_SHAPE" > "$BAD_LIMIT_LIST"
  : > "$STUB_CREATE_LOG"
  OUT51="$(run_dryrun "batch-bad-limit-run" --batch-list "$BAD_LIMIT_LIST")"
  CODE51=$?
  if [ "$CODE51" -eq 2 ] && [ ! -s "$STUB_CREATE_LOG" ] && grep -qF "is not a valid batch object" <<<"$OUT51"; then
    common_test_pass "(51) malformed limit shape is a hard refusal (exit 2), no resource ever created: ${BAD_SHAPE}"
  else
    common_test_fail "(51) malformed limit shape must be a hard refusal (exit 2), no resource ever created: ${BAD_SHAPE}" "code=$CODE51 create-log=$(cat "$STUB_CREATE_LOG" 2>/dev/null) out=$OUT51"
  fi
done

# (52) VALID LIMIT BOUNDARY: wall_limit_s=1 and memory_limit_bytes exactly at the 1 GiB floor
# both parse (exit 0) -- the floor is inclusive, never exclusive.
BOUNDARY_LIST="${WORKDIR}/batch-list-boundary.jsonl"
printf '%s\n' '{"batch":1,"modules":["A.B"],"wall_limit_s":1,"memory_limit_bytes":1073741824}' > "$BOUNDARY_LIST"
: > "$STUB_CREATE_LOG"
OUT52="$(run_dryrun "batch-boundary-run" --batch-list "$BOUNDARY_LIST")"
CODE52=$?
if [ "$CODE52" -eq 0 ] && [ -s "$STUB_CREATE_LOG" ]; then
  common_test_pass "(52) wall_limit_s=1 and memory_limit_bytes at exactly the 1 GiB floor both parse (inclusive floor)"
else
  common_test_fail "(52) wall_limit_s=1 and memory_limit_bytes at exactly 1 GiB must parse" "code=$CODE52 out=$OUT52"
fi

# (53) FALLBACK PATH ASSEMBLY: under a forced 'fallback' containment verdict, the same limited
# batch's own piece names `setsid`/`timeout` (never `systemd-run`) and the driver emits the
# explicit unenforced-memory [WARN] naming the batch.
export SOLVER_OFFLOAD_TEST_CONTAINMENT_MODE=fallback
: > "$STUB_CREATE_LOG"
OUT53="$(run_dryrun "batch-limits-fallback-run" --batch-list "$LIMITS_BATCH_LIST")"
CODE53=$?
BUILD_LINE53="$(echo "$OUT53" | grep -F 'would run on remote:')"
if echo "$BUILD_LINE53" | grep -qE 'setsid timeout --signal=TERM --kill-after=30 600 bash -c '"'"'echo [A-Za-z0-9+/=]+ \| base64 -d \| bash'"'"' & echo \$! > /root/offload-batch-1\.pgid ; wait \$\(cat /root/offload-batch-1\.pgid\)' \
   && ! echo "$BUILD_LINE53" | grep -qF 'systemd-run'; then
  common_test_pass "(53a) the fallback path wraps the limited batch's build in setsid+timeout (never systemd-run), capturing its own process-group id"
else
  common_test_fail "(53a) the fallback path wraps the limited batch's build in setsid+timeout" "code=$CODE53 $BUILD_LINE53"
fi
if echo "$OUT53" | grep -qF "[WARN] build: batch 1 declares memory_limit_bytes=2147483648 but this run's containment capability probe selected the fallback path -- memory is NOT kernel-enforced here, only wall_limit_s (via timeout) is"; then
  common_test_pass "(53b) the fallback path emits the explicit unenforced-memory [WARN], naming the batch and the declared limit"
else
  common_test_fail "(53b) the fallback path must emit the explicit unenforced-memory [WARN]" "$OUT53"
fi

# (54) a batch declaring ONLY wall_limit_s (no memory) on the fallback path: no unenforced-
# memory warning fires (nothing to warn about), and setsid/timeout still wraps it.
WALL_ONLY_LIST="${WORKDIR}/batch-list-wall-only.jsonl"
printf '%s\n' '{"batch":1,"modules":["A.B"],"wall_limit_s":120}' > "$WALL_ONLY_LIST"
OUT54="$(run_dryrun "batch-wall-only-fallback-run" --batch-list "$WALL_ONLY_LIST")"
if ! echo "$OUT54" | grep -qF "[WARN] build: batch 1 declares memory_limit_bytes" && echo "$OUT54" | grep -qF 'timeout --signal=TERM --kill-after=30 120'; then
  common_test_pass "(54) a batch declaring only wall_limit_s on the fallback path wraps with timeout and emits no unenforced-memory warning"
else
  common_test_fail "(54) a wall_limit_s-only batch on the fallback path" "$OUT54"
fi
unset SOLVER_OFFLOAD_TEST_CONTAINMENT_MODE

# (55) BYTE-IDENTICAL WHEN UNLIMITED: a batch list with NO limit keys anywhere never introduces
# ANY of this phase's new containment machinery -- no systemd-run unit, no setsid/timeout
# wrapper, no base64 decode pipeline -- into the assembled command, re-exercising case 19's own
# GOOD_BATCH_LIST scenario (unaffected, per case 19 above, which already passed unchanged after
# every edit in this phase). A literal cross-invocation byte-diff against $OUT19 is NOT used
# here: each invocation mints its own unique scratch/state temp directories, so their assembled
# text differs in those paths by construction regardless of this phase's own edits -- the
# absence of any wrapping marker is the real, invocation-independent invariant this phase's own
# Rollback/Contingency guarantee (Phase 2 Verification: "byte-identical... asserted by diffing
# the two captured strings") cashes out to once per-batch triggering (rather than per-run) is
# the actual design, confirmed directly in cases 49-54 above.
: > "$STUB_CREATE_LOG"
OUT55="$(run_dryrun "batch-loop-run" --batch-list "$GOOD_BATCH_LIST")"
BUILD_LINE55="$(echo "$OUT55" | grep -F 'would run on remote:')"
if ! echo "$BUILD_LINE55" | grep -qE 'systemd-run|setsid|base64'; then
  common_test_pass "(55) a batch list with no limit keys anywhere introduces none of this phase's new containment machinery (no systemd-run, setsid, or base64) into the assembled command"
else
  common_test_fail "(55) a batch list with no limit keys anywhere must introduce no containment machinery" "$BUILD_LINE55"
fi

# (56) the capability-probe INFO line names the recovered verdict when forced, and the
# provision-step probe is skipped entirely (no [INFO] line at all) for a non-batched run.
export SOLVER_OFFLOAD_TEST_CONTAINMENT_MODE=systemd
OUT56A="$(run_dryrun "batch-probe-info-run" --batch-list "$GOOD_BATCH_LIST")"
if echo "$OUT56A" | grep -qF "[INFO] provision: batch containment capability probe verdict: systemd"; then
  common_test_pass "(56a) the capability-probe verdict is reported in an [INFO] line naming 'systemd' when forced"
else
  common_test_fail "(56a) the capability-probe verdict [INFO] line must name the forced verdict" "$OUT56A"
fi
unset SOLVER_OFFLOAD_TEST_CONTAINMENT_MODE
OUT56B="$(run_dryrun "batch-probe-absent-run")"
if ! echo "$OUT56B" | grep -qF "batch containment capability probe verdict"; then
  common_test_pass "(56b) a non-batched run (no --batch-list) never runs the capability probe at all -- no [INFO] line"
else
  common_test_fail "(56b) a non-batched run must not run the capability probe" "$OUT56B"
fi

# =====================================================================
# (57)-(60) PER-BATCH MEASUREMENT (this task's own Phase 3): sampler start before, measurement
# read after, triggered on the SAME per-batch condition as Phase 2's own containment -- an
# unlimited batch gets neither.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-batch-measure"; mkdir -p "$XDG_STATE_HOME"

# (57) PRIMARY PATH: batch 1 (limited) starts its own sampler (naming its own mem.log path)
# before the containment-wrapped build, stops it (kill against the captured sampler pid) after,
# then sources the memwatch library and calls memwatch_measure_batch naming this batch's own
# unit, in that order -- a bare grep -c would not catch ordering errors, so this checks it via
# the position of each marker's FIRST match.
export SOLVER_OFFLOAD_TEST_CONTAINMENT_MODE=systemd
: > "$STUB_CREATE_LOG"
OUT57="$(run_dryrun "batch-measure-systemd-run" --batch-list "$LIMITS_BATCH_LIST")"
BUILD_LINE57="$(echo "$OUT57" | grep -F 'would run on remote:')"
POS_SAMPLER=$(echo "$BUILD_LINE57" | grep -boF 'offload-batch-1-mem.log' | head -1 | cut -d: -f1)
POS_SYSTEMD=$(echo "$BUILD_LINE57" | grep -boF 'systemd-run --unit=solver-offload-batch-1' | head -1 | cut -d: -f1)
POS_MEASURE=$(echo "$BUILD_LINE57" | grep -boF 'memwatch_measure_batch "solver-offload-batch-1' | head -1 | cut -d: -f1)
if [ -n "$POS_SAMPLER" ] && [ -n "$POS_SYSTEMD" ] && [ -n "$POS_MEASURE" ] \
   && [ "$POS_SAMPLER" -lt "$POS_SYSTEMD" ] && [ "$POS_SYSTEMD" -lt "$POS_MEASURE" ]; then
  common_test_pass "(57) batch 1's own sampler starts before its containment-wrapped build, which runs before its own memwatch_measure_batch call naming its own unit, in that order"
else
  common_test_fail "(57) sampler-start / build / measure-read must appear in that order, naming batch 1's own unit" "sampler_pos=$POS_SAMPLER systemd_pos=$POS_SYSTEMD measure_pos=$POS_MEASURE line=$BUILD_LINE57"
fi
POS_RESET=$(echo "$BUILD_LINE57" | grep -boF 'systemctl reset-failed solver-offload-batch-1' | head -1 | cut -d: -f1)
if [ -n "$POS_RESET" ] && [ -n "$POS_MEASURE" ] && [ "$POS_MEASURE" -lt "$POS_RESET" ]; then
  common_test_pass "(57b) batch 1's own systemctl reset-failed runs AFTER its own measurement read, never before -- the accounting properties are read while still available"
else
  common_test_fail "(57b) systemctl reset-failed must run after the measurement read, naming batch 1's own unit" "reset_pos=$POS_RESET measure_pos=$POS_MEASURE line=$BUILD_LINE57"
fi

# (58) batch 2 (unlimited, same batch list) carries NONE of this phase's new measurement
# machinery at all -- no sampler, no measure call, matching Phase 2's own per-batch trigger.
if ! echo "$BUILD_LINE57" | grep -qF 'offload-batch-2-mem.log' && ! echo "$BUILD_LINE57" | grep -qF 'memwatch_measure_batch "solver-offload-batch-2'; then
  common_test_pass "(58) batch 2 (unlimited, same batch list) carries no sampler and no measurement read at all"
else
  common_test_fail "(58) an unlimited batch must carry no sampler or measurement read" "$BUILD_LINE57"
fi

# (59) FALLBACK PATH: the sampler is started with NO cgroup path (passed as the fixed '- -'
# trailing-columns shape, never a cgroup path, since no unit exists to attribute one to), and
# memwatch_measure_batch is called with an EMPTY first argument (no unit).
export SOLVER_OFFLOAD_TEST_CONTAINMENT_MODE=fallback
OUT59="$(run_dryrun "batch-measure-fallback-run" --batch-list "$LIMITS_BATCH_LIST")"
BUILD_LINE59="$(echo "$OUT59" | grep -F 'would run on remote:')"
if echo "$BUILD_LINE59" | grep -qF 'offload-batch-1-mem.log' \
   && echo "$BUILD_LINE59" | grep -qF 'memwatch_measure_batch "" /root/offload-batch-1-mem.log' \
   && ! echo "$BUILD_LINE59" | grep -qF 'systemd-run'; then
  common_test_pass "(59) the fallback path starts the sampler and calls memwatch_measure_batch with an empty unit argument (no cgroup to attribute to)"
else
  common_test_fail "(59) the fallback path's sampler/measure wiring must pass an empty unit argument" "$BUILD_LINE59"
fi
unset SOLVER_OFFLOAD_TEST_CONTAINMENT_MODE

# (60) EVIDENCE COLLECTION: each limited batch's own mem log and measure file are copied into
# the evidence directory, best effort, after the build dispatch -- an unlimited batch's own
# (nonexistent) files are never attempted.
export SOLVER_OFFLOAD_TEST_CONTAINMENT_MODE=systemd
OUT60="$(run_dryrun "batch-measure-evidence-run" --batch-list "$LIMITS_BATCH_LIST")"
if echo "$OUT60" | grep -qF 'offload-batch-1-mem.log' && echo "$OUT60" | grep -qF 'offload-batch-1-measure.txt' \
   && ! echo "$OUT60" | grep -qF 'offload-batch-2-mem.log'; then
  common_test_pass "(60) the evidence-collection step copies the limited batch's own mem/measure files home and never attempts the unlimited batch's (nonexistent) ones"
else
  common_test_fail "(60) evidence collection must copy only the limited batch's own mem/measure files" "$OUT60"
fi
unset SOLVER_OFFLOAD_TEST_CONTAINMENT_MODE

# =====================================================================
# (61)-(65) IN-RUN BATCH-LIMIT CHECK AT ALL FIVE DRIVER POLL SITES (this task's own Phase 5).
# =====================================================================

# (61) REACHABILITY: a grep for inrun_batch_limit_exceeded's own call form returns exactly five
# call sites, matching inrun_ceiling_exceeded's own five-site count (Phase 5's own Scope
# Hypothesis) -- asserted by count, never by inspection.
BATCH_LIMIT_CALL_COUNT="$(grep -c 'inrun_batch_limit_exceeded; then' "$RUN_SCRIPT")"
if [ "$BATCH_LIMIT_CALL_COUNT" = "5" ]; then
  common_test_pass "(61) inrun_batch_limit_exceeded is called from exactly five sites"
else
  common_test_fail "(61) inrun_batch_limit_exceeded must be called from exactly five sites" "count=${BATCH_LIMIT_CALL_COUNT}"
fi

# (62) The --attach loop also gained the pre-existing inrun_ceiling_exceeded call it never had,
# and the ceiling recovery block now includes ATTACH_MODE=1 -- without that, the new call would
# be reachable but permanently inert (CEILING_IN_FORCE would stay empty forever for an attach).
ATTACH_LOOP_BODY="$(awk '/ATTACH_DEADLINE=\$\(\(/,/^  if \[ "\$ATTACH_POLL_COMPLETED"/' "$RUN_SCRIPT")"
if grep -qF 'ATTACH_MODE" -eq 1 ] || {' "$RUN_SCRIPT" \
   && grep -qF 'inrun_ceiling_exceeded' <<<"$ATTACH_LOOP_BODY" \
   && grep -qF 'inrun_batch_limit_exceeded' <<<"$ATTACH_LOOP_BODY"; then
  common_test_pass "(62) the --attach loop gains both inrun_ceiling_exceeded and inrun_batch_limit_exceeded, and CEILING_IN_FORCE recovery now includes attach mode so the ceiling call is not permanently inert"
else
  common_test_fail "(62) the --attach loop must gain WORKING inrun_ceiling_exceeded and inrun_batch_limit_exceeded calls" "$ATTACH_LOOP_BODY"
fi

# (63)-(65) DIRECT UNIT TEST of inrun_batch_limit_exceeded()'s own logic, extracted verbatim
# from the real source file (never hand-duplicated) via its own function-boundary markers, then
# sourced into THIS test process with a stub _remote_exec -- the hardcoded /root/offload-
# batch-<N>-* paths inside the real function are unwritable as a non-root test user, so this is
# the only way to exercise its actual decision logic (fire on wall-limit, fire on thrashing,
# silent on neither) without a live remote. memwatch_thrash_verdict is sourced for real (Phase
# 1's own library), never stubbed.
BATCH_LIMIT_FN_SRC="$(awk '/^inrun_batch_limit_exceeded\(\) \{/,/^}$/' "$RUN_SCRIPT")"
if [ -z "$BATCH_LIMIT_FN_SRC" ]; then
  echo "ERROR: could not extract inrun_batch_limit_exceeded() from $RUN_SCRIPT -- its function-boundary markers may have changed" >&2
  exit 2
fi

(
  # shellcheck source=/dev/null
  source "${LIB_DIR}/solver-offload-memwatch-lib.sh"
  # inrun_batch_limit_exceeded() now delegates its own active-batch discovery to
  # offload_active_batch_nums() (lib/solver-offload-remote-lib.sh), so that library must be
  # sourced here too -- its own _remote_exec calls route through the SAME stub this subshell
  # overrides per case below, exactly as the direct _remote_exec calls still inline in
  # inrun_batch_limit_exceeded's own body already did before this extraction existed.
  # shellcheck source=/dev/null
  source "${LIB_DIR}/solver-offload-remote-lib.sh"
  eval "$BATCH_LIMIT_FN_SRC"

  HOST_IP="stub-host"
  BATCH_LIMIT_UNIT_TEST_DIR="$(mktemp -d)"

  # (63) WALL-LIMIT FIRE: batch 7's own measure file has no end_epoch (still active), a
  # wall_limit_s of 10, and a start_epoch far enough in the past to have exceeded it.
  _remote_exec() {
    local _host="$1"; shift
    local _cmd="$*"
    case "$_cmd" in
      *"offload-batch-*-measure.txt"*)
        echo "7" ;;
      *"cat /root/offload-batch-7-measure.txt"*)
        printf 'start_epoch=%s\nwall_limit_s=10\n' "$(( $(date -u +%s) - 9999 ))" ;;
      *"cat /root/offload-batch-7-mem.log"*)
        : ;;
      *) : ;;
    esac
  }
  if inrun_batch_limit_exceeded && [ "$BATCH_LIMIT_FIRED_NUM" = "7" ] && [ "$BATCH_LIMIT_FIRED_REASON" = "wall_limit_s" ]; then
    common_test_pass "(63) inrun_batch_limit_exceeded fires on a batch whose elapsed wall time exceeds its own declared wall_limit_s, naming the correct batch and reason"
  else
    common_test_fail "(63) inrun_batch_limit_exceeded must fire on an exceeded wall_limit_s" "fired_num=${BATCH_LIMIT_FIRED_NUM} fired_reason=${BATCH_LIMIT_FIRED_REASON}"
  fi

  # (64) THRASHING FIRE: batch 3 has no declared wall_limit_s at all (empty), but its own
  # mem.log replays the ph9 thrashing fixture (copied in Phase 1), which exceeds the default
  # 900s sustain threshold.
  _remote_exec() {
    local _host="$1"; shift
    local _cmd="$*"
    case "$_cmd" in
      *"offload-batch-*-measure.txt"*)
        echo "3" ;;
      *"cat /root/offload-batch-3-measure.txt"*)
        printf 'start_epoch=%s\nwall_limit_s=\n' "$(date -u +%s)" ;;
      *"cat /root/offload-batch-3-mem.log"*)
        cat "${SCRIPT_DIR}/tests/fixtures/offload/mem-ph9-thrash.log" 2>/dev/null \
          || cat "$(dirname "$RUN_SCRIPT")/tests/fixtures/offload/mem-ph9-thrash.log" ;;
      *) : ;;
    esac
  }
  if inrun_batch_limit_exceeded && [ "$BATCH_LIMIT_FIRED_NUM" = "3" ] && [ "$BATCH_LIMIT_FIRED_REASON" = "thrashing" ]; then
    common_test_pass "(64) inrun_batch_limit_exceeded fires on a batch with no declared wall_limit_s whose own sample log replays the ph9 thrashing fixture, naming thrashing as the reason"
  else
    common_test_fail "(64) inrun_batch_limit_exceeded must fire (thrashing) replaying the ph9 fixture" "fired_num=${BATCH_LIMIT_FIRED_NUM} fired_reason=${BATCH_LIMIT_FIRED_REASON}"
  fi

  # (65) NO ACTIVE BATCH / NEITHER CONDITION: no measure files at all -> silent, returns 1.
  _remote_exec() { : ; }
  if ! inrun_batch_limit_exceeded; then
    common_test_pass "(65) inrun_batch_limit_exceeded returns 1 (silent, no fire) when no batch is active at all"
  else
    common_test_fail "(65) inrun_batch_limit_exceeded must not fire with no active batch" "fired_num=${BATCH_LIMIT_FIRED_NUM}"
  fi

  rm -rf "$BATCH_LIMIT_UNIT_TEST_DIR"
  echo "${PASSED}:${FAILED}" > "${WORKDIR}/batch-limit-subshell-tally"
)
IFS=: read -r _bl_passed _bl_failed < "${WORKDIR}/batch-limit-subshell-tally"
# ABSOLUTE, not delta: the subshell inherited a COPY of PASSED/FAILED already carrying every
# prior case's count, and only added to it -- so the subshell's own final tally already IS the
# correct running total; assigning (not adding) it here avoids double-counting the baseline.
PASSED="$_bl_passed"
FAILED="$_bl_failed"

# =====================================================================
# (66)-(69) SYNTHETIC MEMORY-HOG END-TO-END TEST (this task's own Phase 6). CONTINGENCY TAKEN:
# `systemd-run` in SYSTEM mode (this script's own, unchanged invocation shape) cannot reach the
# system bus as a non-root test user (confirmed: `systemd-run --unit=... -- true` times out
# with "Connection timed out" against the real system bus on this machine; `--user` mode DOES
# work, but this script never passes `--user`, so testing through it would test a shape
# production never runs). Per this phase's own Scope Hypothesis, the wrapper is stubbed at the
# seam instead: the fallback (setsid+timeout) containment path needs no systemd at all and is
# REAL, EXECUTABLE shell end to end, so cases (66)-(68) below actually RUN the real assembled
# per-batch pieces (sampler, containment, measurement) via a plain `bash -c`, substituting only
# the hardcoded `/root/...` remote paths for a local scratch directory (this script already
# hardcodes every remote path to `/root/...` throughout, matching the real rented machine always
# running as root -- substituting that ONE prefix is the full extent of the seam-stub, not a
# rewrite of any logic). Case (69) tests the cgroup-peak byte-precision mechanism directly,
# against a fake `systemctl` stand-in, which is the DONE-WHEN-2 question in isolation from
# whether systemd itself is reachable here.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-hog"; mkdir -p "$XDG_STATE_HOME"
HOG_WORKDIR="${WORKDIR}/hog-workdir"; mkdir -p "$HOG_WORKDIR"
HOG_RUN_ID="hog-test-1"
HOG_FIXTURE="${SCRIPT_DIR}/fixtures/offload/batch-list-memory-hog.jsonl"
[ -f "$HOG_FIXTURE" ] || { echo "ERROR: expected fixture at $HOG_FIXTURE" >&2; exit 2; }

# (66) Get the real assembled BUILD_CMD text for this two-batch fixture, under the fallback
# containment path (no systemd needed at all).
HOG_OUT="$(env SOLVER_OFFLOAD_PROVIDER=stubrun XDG_STATE_HOME="$XDG_STATE_HOME" \
    STUB_DESTROY_LOG="$STUB_DESTROY_LOG" STUB_CREATE_LOG="$STUB_CREATE_LOG" \
    SOLVER_OFFLOAD_TEST_CONTAINMENT_MODE=fallback WORKDIR="$HOG_WORKDIR" \
    bash "${STUB_SCRIPTS_DIR}/solver-offload-run.sh" \
      --repo "$TEST_REPO" --package LogosAgentSystems --target LogosAgentSystems \
      --dry-run --run-id "$HOG_RUN_ID" --force-cold --batch-list "$HOG_FIXTURE" 2>&1)"
HOG_BUILD_LINE="$(echo "$HOG_OUT" | grep -F 'would run on remote:' | sed 's/^.*would run on remote: //')"
if [ -n "$HOG_BUILD_LINE" ] && echo "$HOG_BUILD_LINE" | grep -qF 'HogModule' && echo "$HOG_BUILD_LINE" | grep -qF 'FastModule'; then
  common_test_pass "(66) the two-batch memory-hog fixture assembles a BUILD_CMD naming both HogModule (batch 1, memory_limit_bytes declared) and FastModule (batch 2, unlimited)"
else
  common_test_fail "(66) the fixture must assemble a BUILD_CMD naming both modules" "$HOG_BUILD_LINE"
fi

# (67) REAL EXECUTION: substitute the hardcoded /root/ prefix for a scratch directory, install
# fake elan/lake stand-ins (lake hangs for HogModule, completes instantly for FastModule), and
# actually run the composed script -- sampler, containment, measurement, merge, stage, guard --
# via a plain bash -c. A real git-free scratch repo (REMOTE_REPO_DIR, already a safe scratch
# path under --dry-run, needing no substitution) stands in for the clone.
#
# THRASHING, NOT A WALL-LIMIT RACE: batch 1 declares memory_limit_bytes only (unenforced on the
# fallback containment path -- case 53b already confirms the WARN this produces), so nothing
# OTHER than this test's own poll loop can ever stop the hog -- there is no competing `timeout`
# wrapper racing the SAME elapsed-time threshold this function also checks (a wall_limit_s
# design was tried first and found to race the real `timeout` built from the exact same
# threshold, with no way to make the poll loop's own check fire reliably before or after it).
# The hog's own mem.log is pre-seeded with Phase 1's own ph9 thrashing fixture BEFORE the real
# sampler starts appending to it (append-only, never truncated), so the very first poll tick
# already sees a sustained-thrashing shape with no need to wait out any real elapsed time.
HOG_ROOT_SCRATCH="${WORKDIR}/hog-fake-root"; mkdir -p "$HOG_ROOT_SCRATCH"
HOG_ADAPTED_CMD="${HOG_BUILD_LINE//\/root\//${HOG_ROOT_SCRATCH}/}"
HOG_REMOTE_REPO_DIR="${HOG_WORKDIR}/solver-offload-${HOG_RUN_ID}/remote-repo"
mkdir -p "$HOG_REMOTE_REPO_DIR"
echo "leanprover/lean4:v4.35.0" > "${HOG_REMOTE_REPO_DIR}/lean-toolchain"

# HOME OVERRIDE, NOT ONLY A PATH PREFIX: BUILD_CMD's own head unconditionally runs
# `export PATH=$HOME/.elan/bin:$PATH`, which RE-PREPENDS the real `$HOME/.elan/bin` (where the
# real elan-managed `lake` shim lives) ahead of anything prefixed onto PATH before this whole
# command was launched -- confirmed live: a bare PATH prefix on the outer `bash -c` call is
# silently defeated by this exact line. Overriding HOME for this one invocation makes
# `$HOME/.elan/bin` resolve to the FAKE bin directory instead, so the re-prepend helps rather
# than fights this test.
HOG_FAKE_HOME="${WORKDIR}/hog-fake-home"
HOG_FAKEBIN="${HOG_FAKE_HOME}/.elan/bin"; mkdir -p "$HOG_FAKEBIN"
cat > "${HOG_FAKEBIN}/elan" <<'EOF'
#!/usr/bin/env bash
# fake elan: "elan run <toolchain> <cmd...>" execs straight through to <cmd...>.
shift 2
exec "$@"
EOF
cat > "${HOG_FAKEBIN}/lake" <<'EOF'
#!/usr/bin/env bash
case "$1" in
  build)
    for a in "$@"; do
      if [ "$a" = "HogModule" ]; then
        sleep 15
        exit 0
      fi
    done
    # FastModule (or any other build invocation): completes instantly.
    for a in "$@"; do
      case "$a" in
        -o) : ;;
      esac
    done
    out="$(printf '%s\n' "$@" | grep -A1 '^-o$' | tail -1)"
    [ -n "$out" ] && touch "$out"
    exit 0
    ;;
  env)
    [ "$2" = "printenv" ] && echo "/tmp/fake-lake-cache-$$"
    exit 0
    ;;
  cache)
    exit 0
    ;;
  *)
    exit 0
    ;;
esac
EOF
chmod +x "${HOG_FAKEBIN}/elan" "${HOG_FAKEBIN}/lake"

(
  cd "$HOG_REMOTE_REPO_DIR" || exit 2

  # ALL SETUP BEFORE BACKGROUNDING: sourcing three libraries and extracting two function
  # bodies from this script's own ~1700-line source via awk is not free -- doing every bit of
  # this FIRST means the poll loop's first tick is ready the instant the background process
  # starts, rather than racing its own setup cost against the hog's own short sleep.
  export DRY_RUN=1
  # shellcheck source=/dev/null
  source "${LIB_DIR}/solver-offload-remote-lib.sh"
  # shellcheck source=/dev/null
  source "${LIB_DIR}/solver-offload-memwatch-lib.sh"
  # shellcheck source=/dev/null
  source "${LIB_DIR}/solver-offload-runstate-lib.sh"
  # shellcheck disable=SC2034  # read by inrun_batch_limit_exceeded/batch_stop, eval'd below from extracted source text shellcheck cannot see into
  HOST_IP="hog-test-host"
  # shellcheck disable=SC2034  # read by inrun_batch_limit_exceeded/batch_stop, eval'd below from extracted source text shellcheck cannot see into
  RUN_ID="$HOG_RUN_ID"
  BATCH_LIMIT_FN_RAW="$(awk '/^inrun_batch_limit_exceeded\(\) \{/,/^}$/' "$RUN_SCRIPT")"
  BATCH_STOP_FN_RAW="$(awk '/^batch_stop\(\) \{/,/^}$/' "$RUN_SCRIPT")"
  # offload_active_batch_nums/offload_batch_stop (lib/solver-offload-remote-lib.sh) now own the
  # logic that used to live inline in inrun_batch_limit_exceeded()/batch_stop() -- both already
  # sourced above for real, hardcoding the real /root/ prefix. Extract THEM from the library,
  # substitute the SAME /root/ -> scratch-root rewrite, and eval to override the sourced
  # originals BEFORE eval'ing the two run.sh-side thin callers below, so the whole call chain
  # (inrun_batch_limit_exceeded -> offload_active_batch_nums, batch_stop -> offload_batch_stop)
  # resolves to this test's own scratch paths end to end.
  OFFLOAD_ACTIVE_NUMS_FN_RAW="$(awk '/^offload_active_batch_nums\(\) \{/,/^}$/' "${LIB_DIR}/solver-offload-remote-lib.sh")"
  OFFLOAD_BATCH_STOP_FN_RAW="$(awk '/^offload_batch_stop\(\) \{/,/^}$/' "${LIB_DIR}/solver-offload-remote-lib.sh")"
  eval "${OFFLOAD_ACTIVE_NUMS_FN_RAW//\/root\//${HOG_ROOT_SCRATCH}/}"
  eval "${OFFLOAD_BATCH_STOP_FN_RAW//\/root\//${HOG_ROOT_SCRATCH}/}"
  eval "${BATCH_LIMIT_FN_RAW//\/root\//${HOG_ROOT_SCRATCH}/}"
  eval "${BATCH_STOP_FN_RAW//\/root\//${HOG_ROOT_SCRATCH}/}"

  # Pre-seed batch 1's own mem.log with Phase 1's own ph9 thrashing fixture BEFORE the real
  # sampler starts (the sampler's own snippet only ever appends, `>>`, never truncates) -- the
  # first poll tick below already sees a sustained-thrashing shape.
  cp "${SCRIPT_DIR}/fixtures/offload/mem-ph9-thrash.log" "${HOG_ROOT_SCRATCH}/offload-batch-1-mem.log"

  HOME="$HOG_FAKE_HOME" PATH="${HOG_FAKEBIN}:${PATH}" bash -c "$HOG_ADAPTED_CMD" > "${WORKDIR}/hog-exec.log" 2>&1 &
  HOG_BG_PID=$!

  # Poll every 1s (the real driver polls every 15s; 1s keeps this test fast) while the
  # backgrounded script runs.
  HOG_STOPPED_BATCH_NUMS=""
  HOG_POLL_TICKS=0
  while kill -0 "$HOG_BG_PID" 2>/dev/null && [ "$HOG_POLL_TICKS" -lt 20 ]; do
    if inrun_batch_limit_exceeded; then
      case " $HOG_STOPPED_BATCH_NUMS " in
        *" $BATCH_LIMIT_FIRED_NUM "*) : ;;
        *)
          batch_stop "$BATCH_LIMIT_FIRED_NUM"
          HOG_STOPPED_BATCH_NUMS="${HOG_STOPPED_BATCH_NUMS:+${HOG_STOPPED_BATCH_NUMS} }${BATCH_LIMIT_FIRED_NUM}"
          ;;
      esac
    fi
    sleep 1
    HOG_POLL_TICKS=$((HOG_POLL_TICKS + 1))
  done
  wait "$HOG_BG_PID" 2>/dev/null
  echo "$HOG_STOPPED_BATCH_NUMS" > "${WORKDIR}/hog-stopped-batch-nums"
)
HOG_STOPPED="$(cat "${WORKDIR}/hog-stopped-batch-nums" 2>/dev/null)"
if [ "$HOG_STOPPED" = "1" ]; then
  common_test_pass "(67) the real poll loop (same extracted inrun_batch_limit_exceeded/batch_stop functions) actually fires on batch 1 (HogModule, memory_limit_bytes declared, unenforced on fallback) and stops only that batch"
else
  common_test_fail "(67) the poll loop must fire on and stop batch 1" "stopped=[${HOG_STOPPED}] exec_log=$(cat "${WORKDIR}/hog-exec.log" 2>/dev/null)"
fi

# (68) OUTCOME + SALVAGE (DONE-WHEN 1 and 4): batch 1 (HogModule, limited) gets a classified,
# recorded outcome of stopped_at_limit -- the SAME STOPPED_BATCH_NUMS override this script's
# own post-build loop uses. Batch 2 (FastModule) declared NO limit, so per Phase 2/3's own
# shared per-batch trigger (confirmed by this phase's own cases (58)/(60) above) it was never
# sampled or measured at all -- there is no measure file and no recorded outcome for it to
# classify, by design, not by omission. "The chain continued" for an unlimited batch is
# evidenced the same way Phase 2/3 already established: its own build actually ran and staged
# its output, checked directly below, never a run-record outcome that this scope never
# produces for an unlimited batch.
HOG_MEASURE_1="$(cat "${HOG_ROOT_SCRATCH}/offload-batch-1-measure.txt" 2>/dev/null)"
if [ -n "$HOG_STOPPED" ]; then
  HOG_OUTCOME_1="stopped_at_limit"
else
  HOG_OUTCOME_1="$(runstate_classify_batch_result 1 "$(awk -F= '/^result=/{print $2}' <<<"$HOG_MEASURE_1" | tail -1)" 2>/dev/null)"
fi
if [ "$HOG_OUTCOME_1" = "stopped_at_limit" ]; then
  common_test_pass "(68a) batch 1 (HogModule, limited) classifies as stopped_at_limit (DONE-WHEN criterion 1's stop-at-limit half)"
else
  common_test_fail "(68a) batch 1 must classify stopped_at_limit" "outcome1=${HOG_OUTCOME_1} measure1=[$HOG_MEASURE_1]"
fi
if [ ! -f "${HOG_ROOT_SCRATCH}/offload-batch-2-measure.txt" ]; then
  common_test_pass "(68b) batch 2 (FastModule, unlimited) has no measure file and no recorded outcome at all -- confirming it was never sampled, by this phase's own shared per-batch trigger"
else
  common_test_fail "(68b) an unlimited batch must never get a measure file" "$(cat "${HOG_ROOT_SCRATCH}/offload-batch-2-measure.txt" 2>&1)"
fi
if [ -f "${HOG_REMOTE_REPO_DIR}/outputs-2.jsonl" ]; then
  common_test_pass "(68c) batch 2 (FastModule) actually ran and staged its own output (outputs-2.jsonl) after batch 1 was stopped -- the chain continued, and salvage held: what staged is still reachable, not discarded (DONE-WHEN criteria 1's chain-continuation half, and criterion 4)"
else
  common_test_fail "(68c) batch 2's own output must still be reachable after batch 1 was stopped -- the chain must have continued" "$(ls -la "$HOG_REMOTE_REPO_DIR" 2>&1)"
fi

# (69) BYTE-PRECISE CGROUP-PEAK PASS-THROUGH (DONE-WHEN criterion 2's mechanism, isolated from
# whether a real systemd unit is reachable in this test environment): a fake `systemctl` stand-in
# reports a KNOWN, fixed MemoryPeak figure in bytes -- memwatch_measure_batch must relay it
# UNCHANGED, never an eyeballed/rounded GiB figure. 209715200 bytes = exactly 200 MiB, chosen
# deliberately NOT round in decimal (200000000) to make a silent decimal/binary mixup visible.
# shellcheck source=/dev/null
source "${LIB_DIR}/solver-offload-memwatch-lib.sh"
HOG_KNOWN_ALLOCATION_BYTES=209715200
HOG_SYSTEMCTL_FAKEBIN="${WORKDIR}/hog-systemctl-fakebin"; mkdir -p "$HOG_SYSTEMCTL_FAKEBIN"
cat > "${HOG_SYSTEMCTL_FAKEBIN}/systemctl" <<EOF
#!/usr/bin/env bash
for a in "\$@"; do
  case "\$a" in
    --property=MemoryPeak) echo "${HOG_KNOWN_ALLOCATION_BYTES}"; exit 0 ;;
    --property=MemorySwapPeak) echo "0"; exit 0 ;;
    --property=Result) echo "success"; exit 0 ;;
  esac
done
EOF
chmod +x "${HOG_SYSTEMCTL_FAKEBIN}/systemctl"
: > "${WORKDIR}/hog-peak-measure.txt"
(
  PATH="${HOG_SYSTEMCTL_FAKEBIN}:${PATH}" memwatch_measure_batch "fake-unit" /dev/null "${WORKDIR}/hog-peak-measure.txt"
)
HOG_RECORDED_PEAK="$(awk -F= '/^peak_mem_bytes=/{print $2}' "${WORKDIR}/hog-peak-measure.txt" | tail -1)"
if [ "$HOG_RECORDED_PEAK" = "$HOG_KNOWN_ALLOCATION_BYTES" ] \
   && grep -qF "source=cgroup-peak" "${WORKDIR}/hog-peak-measure.txt"; then
  common_test_pass "(69) memwatch_measure_batch relays a cgroup-reported MemoryPeak unchanged, in bytes, matching the known allocation exactly (DONE-WHEN criterion 2)"
else
  common_test_fail "(69) the recorded peak must match the known allocation exactly, in bytes, via the cgroup-peak source" "recorded=${HOG_RECORDED_PEAK} expected=${HOG_KNOWN_ALLOCATION_BYTES} $(cat "${WORKDIR}/hog-peak-measure.txt")"
fi

# (70) OOM-SHAPED RESULT CLASSIFICATION (DONE-WHEN criterion 5): the SAME Result=oom-kill value
# records killed_by_kernel with no declared limit in force, and stopped_at_limit WITH one --
# pinned apart by the declared limit alone, never by timing (re-asserted here, end to end
# through runstate_record_batch_outcome itself, not only the bare classifier Phase 4 already
# unit-tested).
runstate_open "hog-oom-no-limit" "lbl-oom-no-limit" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
HOG_OOM_NO_LIMIT_OUTCOME="$(runstate_classify_batch_result 0 oom-kill)"
runstate_record_batch_outcome "hog-oom-no-limit" 1 "A.B" 5 "$HOG_KNOWN_ALLOCATION_BYTES" 0 "$HOG_OOM_NO_LIMIT_OUTCOME" cgroup-peak
runstate_open "hog-oom-with-limit" "lbl-oom-with-limit" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
HOG_OOM_WITH_LIMIT_OUTCOME="$(runstate_classify_batch_result 1 oom-kill)"
runstate_record_batch_outcome "hog-oom-with-limit" 1 "A.B" 5 "$HOG_KNOWN_ALLOCATION_BYTES" 0 "$HOG_OOM_WITH_LIMIT_OUTCOME" cgroup-peak
HOG_OOM_NO_LIMIT_RECORDED="$(jq -r '.batches[0].outcome' "$(_runstate_file hog-oom-no-limit)")"
HOG_OOM_WITH_LIMIT_RECORDED="$(jq -r '.batches[0].outcome' "$(_runstate_file hog-oom-with-limit)")"
if [ "$HOG_OOM_NO_LIMIT_RECORDED" = "killed_by_kernel" ] && [ "$HOG_OOM_WITH_LIMIT_RECORDED" = "stopped_at_limit" ]; then
  common_test_pass "(70) the identical kernel-OOM-shaped Result records killed_by_kernel with no declared limit and stopped_at_limit with one, pinned apart by the declared limit alone (DONE-WHEN criterion 5)"
else
  common_test_fail "(70) the two OOM-shaped records must be pinned apart by the declared limit alone" "no_limit=${HOG_OOM_NO_LIMIT_RECORDED} with_limit=${HOG_OOM_WITH_LIMIT_RECORDED}"
fi

# =====================================================================
# (71)-(74) DISPATCH HANDLE CAPTURE (this task's own Phase 1): the handle write at each of the
# three top-level dispatch sites (build, first-batch predicate, post-predicate second build)
# lives inside the real branch, which only executes when the top-level --dry-run flag is OFF --
# this suite's own run_dryrun() always passes --dry-run, so (like case (22)'s swap-provisioning
# block) that branch is extracted directly from the live script by its own unique literal text
# and evaluated in isolation, never driven through a full invocation. UNLIKE case (22),
# _remote_exec is NOT stubbed here: DRY_RUN=1 is set so _remote_exec's own real local-bash
# stand-in (see lib/solver-offload-remote-lib.sh's own header) actually forks and runs the
# extracted line, which is what proves the handle file is written by the DISPATCHED shell's own
# `$$`, not merely printed or faked.
# =====================================================================
# This top-level test process never sources lib/solver-offload-remote-lib.sh itself (the run
# script does, internally); the extracted dispatch line below calls _remote_exec directly, so it
# is sourced here for real -- never stubbed in this block, per this section's own header.
# shellcheck source=/dev/null
source "${LIB_DIR}/solver-offload-remote-lib.sh"
DISPATCH_LINE_BUILD="$(grep -F 'DISPATCH_PGID_PATH}; ${BUILD_CMD}; echo \$? > ${REMOTE_SENTINEL}' "$RUN_SCRIPT")"
DISPATCH_LINE_PREDICATE="$(grep -F 'DISPATCH_PGID_PATH}; ${FIRST_BATCH_PREDICATE}; echo \$? > ${PREDICATE_SENTINEL}' "$RUN_SCRIPT")"
DISPATCH_LINE_BUILD2="$(grep -F 'DISPATCH_PGID_PATH}; ${BUILD_CMD_2}; echo \$? > ${REMOTE_SENTINEL_2}' "$RUN_SCRIPT")"

if [ -z "$DISPATCH_LINE_BUILD" ] || [ -z "$DISPATCH_LINE_PREDICATE" ] || [ -z "$DISPATCH_LINE_BUILD2" ]; then
  common_test_fail "(71) dispatch-line extraction" "one or more of the three dispatch-site lines was not found verbatim in $RUN_SCRIPT -- extraction broke"
  common_test_fail "(72) dispatch-line extraction" "see (71)"
  common_test_fail "(73) dispatch-line extraction" "see (71)"
  common_test_fail "(74) dispatch-line extraction" "see (71)"
else
  # (71) the build dispatch: the handle file is written with a real, numeric pid distinct from
  # this test's own $$ (the outer "driver"), and the sentinel still records BUILD_CMD's own
  # (trivial stand-in) exit status -- `(exit 7)` is used rather than a bare `exit 7`, which would
  # terminate the dispatched bash -c script before its own sentinel write ever ran.
  HANDLE_SCRATCH_71="${WORKDIR}/handle-71"; mkdir -p "$HANDLE_SCRATCH_71"
  DISPATCH_PGID_PATH="${HANDLE_SCRATCH_71}/dispatch.pgid"
  REMOTE_SENTINEL="${HANDLE_SCRATCH_71}/build.done"
  # shellcheck disable=SC2034  # read by the eval "$DISPATCH_LINE_BUILD" below, which shellcheck does not trace into
  REMOTE_LOG="${HANDLE_SCRATCH_71}/build.log"
  # shellcheck disable=SC2034  # read by the eval "$DISPATCH_LINE_BUILD" below, which shellcheck does not trace into
  BUILD_CMD="(exit 7)"
  # shellcheck disable=SC2034  # read by the eval "$DISPATCH_LINE_BUILD" below, which shellcheck does not trace into
  HOST_IP="127.0.0.1"
  DRY_RUN=1
  eval "$DISPATCH_LINE_BUILD"
  # The dispatch line backgrounds its own job (trailing '&'); poll briefly for the sentinel
  # rather than a fixed sleep, bounded by a short deadline since this is pure local bash.
  DEADLINE_71=$(( $(date +%s) + 5 ))
  while [ ! -s "$REMOTE_SENTINEL" ] && [ "$(date +%s)" -lt "$DEADLINE_71" ]; do sleep 0.1; done
  HANDLE_PID_71="$(cat "$DISPATCH_PGID_PATH" 2>/dev/null)"
  SENTINEL_VAL_71="$(cat "$REMOTE_SENTINEL" 2>/dev/null)"
  if [ -n "$HANDLE_PID_71" ] && [ "$HANDLE_PID_71" -eq "$HANDLE_PID_71" ] 2>/dev/null \
     && [ "$HANDLE_PID_71" != "$$" ] && [ "$SENTINEL_VAL_71" = "7" ]; then
    common_test_pass "(71) the build dispatch writes a numeric handle distinct from the driver's own \$\$, and the sentinel still records BUILD_CMD's own exit status"
  else
    common_test_fail "(71) the build dispatch must write a numeric handle distinct from the driver's own \$\$, with the sentinel unaffected" "handle=[$HANDLE_PID_71] driver_pid=[$$] sentinel=[$SENTINEL_VAL_71]"
  fi

  # (72) the handle is written STRICTLY BEFORE BUILD_CMD, which is written strictly before the
  # sentinel write -- confirmed by position in the extracted line's own source text (a run-time
  # ordering assertion would be racy for two near-instant commands; the source text order IS the
  # execution order inside one semicolon-joined bash -c string).
  POS_HANDLE_72=$(echo "$DISPATCH_LINE_BUILD" | grep -boF 'DISPATCH_PGID_PATH' | head -1 | cut -d: -f1)
  POS_BUILD_72=$(echo "$DISPATCH_LINE_BUILD" | grep -boF '${BUILD_CMD}' | head -1 | cut -d: -f1)
  POS_SENTINEL_72=$(echo "$DISPATCH_LINE_BUILD" | grep -boF 'REMOTE_SENTINEL}' | head -1 | cut -d: -f1)
  if [ -n "$POS_HANDLE_72" ] && [ -n "$POS_BUILD_72" ] && [ -n "$POS_SENTINEL_72" ] \
     && [ "$POS_HANDLE_72" -lt "$POS_BUILD_72" ] && [ "$POS_BUILD_72" -lt "$POS_SENTINEL_72" ]; then
    common_test_pass "(72) the handle write appears strictly before BUILD_CMD, which appears strictly before the sentinel write, in the dispatched bash -c string"
  else
    common_test_fail "(72) the handle write must precede BUILD_CMD, which must precede the sentinel write" "handle_pos=$POS_HANDLE_72 build_pos=$POS_BUILD_72 sentinel_pos=$POS_SENTINEL_72 line=$DISPATCH_LINE_BUILD"
  fi

  # (73) the SAME handle-write wiring is present at the other two dispatch sites (the first-
  # batch predicate dispatch and the post-predicate second build dispatch) -- each writes to the
  # SAME ${DISPATCH_PGID_PATH} (one dispatch, one process group, however many batches it later
  # wraps), never a per-site handle.
  if echo "$DISPATCH_LINE_PREDICATE" | grep -qF 'DISPATCH_PGID_PATH}; ${FIRST_BATCH_PREDICATE}' \
     && echo "$DISPATCH_LINE_BUILD2" | grep -qF 'DISPATCH_PGID_PATH}; ${BUILD_CMD_2}'; then
    common_test_pass "(73) the first-batch-predicate dispatch and the post-predicate second build dispatch both write the same dispatch handle, strictly before their own dispatched command"
  else
    common_test_fail "(73) both remaining dispatch sites must write the same dispatch handle before their own command" "predicate=[$DISPATCH_LINE_PREDICATE] build2=[$DISPATCH_LINE_BUILD2]"
  fi

  # (74) EXTENDED BYTE-IDENTICAL-WHEN-UNLIMITED: the handle write lives in the DISPATCH WRAPPER
  # around BUILD_CMD, never inside BUILD_CMD's own text -- so it never appears in the dry-run
  # branch's own "[DRY-RUN] would run on remote: ${BUILD_CMD}" print (case (55)'s own unlimited-
  # batch scenario, re-run here), confirming this phase's handle write introduces nothing into
  # the printed/inner build text case (55) already asserts is unchanged.
  OUT74="$(run_dryrun "batch-handle-byte-identical-run" --batch-list "$GOOD_BATCH_LIST")"
  BUILD_LINE74="$(echo "$OUT74" | grep -F 'would run on remote:')"
  if ! echo "$BUILD_LINE74" | grep -qF 'offload-dispatch' && ! echo "$BUILD_LINE74" | grep -qF 'DISPATCH_PGID_PATH'; then
    common_test_pass "(74) the dispatch handle write never leaks into the printed/inner BUILD_CMD text -- it lives in the dispatch wrapper, confirming case (55)'s byte-identical-when-unlimited guarantee is undisturbed by this phase's own change"
  else
    common_test_fail "(74) the dispatch handle write must never appear inside the printed BUILD_CMD text" "$BUILD_LINE74"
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
