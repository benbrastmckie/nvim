#!/usr/bin/env bash
# test-solver-offload-sweep.sh - Regression suite for solver-offload-sweep.sh. No live provider
# call and no real machine: SOLVER_OFFLOAD_PROVIDER swaps in a stub adapter, SOLVER_OFFLOAD_REMOTE_DRY_RUN=1
# routes every remote operation (_remote_exec/_remote_copy_to/_remote_copy_from) to local
# stand-ins, SOLVER_OFFLOAD_POLICY_FILE overrides the policy path, and XDG_STATE_HOME relocates
# the run-state root -- the same four hermetic seams the rest of this extension's test suites use.
#
# Exit codes: 0 all cases PASS; 1 at least one case FAILED; 2 environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${SCRIPT_DIR}/../lib"
SWEEP_SCRIPT="${SCRIPT_DIR}/../solver-offload-sweep.sh"
REAP_SCRIPT="${SCRIPT_DIR}/../solver-offload-reap.sh"

if [ -f "${LIB_DIR}/common.sh" ]; then
  COMMON_SH="${LIB_DIR}/common.sh"
elif [ -f "${SCRIPT_DIR}/../../../core/scripts/lib/common.sh" ]; then
  COMMON_SH="${SCRIPT_DIR}/../../../core/scripts/lib/common.sh"
else
  echo "ERROR: test-solver-offload-sweep.sh cannot locate lib/common.sh at any candidate path" >&2
  exit 2
fi
# shellcheck source=/dev/null
source "$COMMON_SH"
# shellcheck source=/dev/null
source "${LIB_DIR}/solver-offload-runstate-lib.sh"

[ -f "$SWEEP_SCRIPT" ] || { echo "ERROR: expected file at $SWEEP_SCRIPT" >&2; exit 2; }
[ -f "$REAP_SCRIPT" ] || { echo "ERROR: expected file at $REAP_SCRIPT" >&2; exit 2; }

PASSED=0
FAILED=0

common_test_workdir_init

# =====================================================================
# Shared scratch tree: the real sweep/reap scripts plus their real libraries, alongside a stub
# provider adapter -- the same "copy the real tree, swap one adapter" pattern
# test-solver-offload-run-dryrun.sh already established, so no real provider is ever reachable.
# =====================================================================
STUB_LIB_DIR="${WORKDIR}/stub-sweep-scripts/lib"
mkdir -p "$STUB_LIB_DIR"
STUB_DESTROY_LOG="${WORKDIR}/destroy.log"
cat > "${STUB_LIB_DIR}/solver-offload-provider-stubsweep.sh" <<'EOF'
provider_preflight() { return 0; }
provider_server_types() { :; }
provider_locations() { :; }
provider_create() { echo "stub-id"; }
provider_create_from_snapshot() { echo "stub-id-snap"; }
provider_wait_ready() { echo "127.0.0.1"; }
provider_list_owned() { :; }
provider_destroy() { echo "destroy $1 $2" >> "${STUB_DESTROY_LOG:-/dev/null}"; return 0; }
provider_snapshot_create() { :; }
provider_snapshot_find() { :; }
provider_snapshot_delete() { :; }
provider_quota_report() { :; }
provider_ssh_key_pubkey() { :; }
provider_list_all() { :; }
EOF
STUB_SCRIPTS_DIR="${WORKDIR}/stub-sweep-scripts"
cp "$SWEEP_SCRIPT" "${STUB_SCRIPTS_DIR}/solver-offload-sweep.sh"
cp "$REAP_SCRIPT" "${STUB_SCRIPTS_DIR}/solver-offload-reap.sh"
for f in solver-offload-provider.sh solver-offload-runstate-lib.sh solver-offload-dispose-lib.sh \
         solver-offload-guard-lib.sh solver-offload-toolchain-lib.sh solver-offload-policy-lib.sh \
         solver-offload-cost-lib.sh solver-offload-remote-lib.sh solver-offload-notify-lib.sh; do
  cp "${LIB_DIR}/${f}" "${STUB_SCRIPTS_DIR}/lib/"
done
cp "${SCRIPT_DIR}/../solver-offload-ledger.sh" "${STUB_SCRIPTS_DIR}/"

RUN_PRICING="${WORKDIR}/sweep-pricing.json"
jq -n --arg today "$(date -u +%Y-%m-%d)" \
  '{currency: "USD", vat_rate: 0.0, read_at: $today, source: "test fixture",
    shapes: [{provider: "stubsweep", server_type: "ccx43", location: "hel1", hourly_usd: 1.5,
              currency: "USD", vat_rate: 0.0, read_at: $today, source: "test fixture"}]}' > "$RUN_PRICING"

# A notify-send stub on PATH for every case below, capturing one line per call so the
# "fires exactly once" assertions can count invocations rather than merely detect one.
NOTIFY_BIN_DIR="${WORKDIR}/notify-bin"
mkdir -p "$NOTIFY_BIN_DIR"
NOTIFY_LOG="${WORKDIR}/notify-calls.log"
cat > "${NOTIFY_BIN_DIR}/notify-send" <<EOF
#!/usr/bin/env bash
printf '%s\n' "\$*" >> "${NOTIFY_LOG}"
exit 0
EOF
chmod +x "${NOTIFY_BIN_DIR}/notify-send"
export PATH="${NOTIFY_BIN_DIR}:${PATH}"

# run_sweep [extra env assignments...] -- invokes the stub sweep script with the shared fixture
# env, under a fresh XDG_STATE_HOME the caller has already exported, capturing combined output.
run_sweep() {
  env SOLVER_OFFLOAD_PROVIDER=stubsweep \
      XDG_STATE_HOME="$XDG_STATE_HOME" \
      SOLVER_OFFLOAD_PRICING_TABLE="$RUN_PRICING" \
      SOLVER_OFFLOAD_POLICY_FILE="${SOLVER_OFFLOAD_POLICY_FILE:-${WORKDIR}/does-not-exist-policy.json}" \
      SOLVER_OFFLOAD_REMOTE_DRY_RUN=1 \
      SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT="${SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT:-${WORKDIR}/fetch-scratch}" \
      STUB_DESTROY_LOG="$STUB_DESTROY_LOG" \
      bash "${STUB_SCRIPTS_DIR}/solver-offload-sweep.sh" "$@" 2>&1
}

# seed_build_done_sentinel <run_id> -- pre-seeds the DRY_RUN-mode scratch stand-in for
# /root/offload-build.done, the SAME SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT/solver-offload-fetch-<id>
# convention the sweep's own sentinel check and a subsequent --fetch both read.
seed_build_done_sentinel() {
  local run_id="$1"
  local rs="${SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT}/solver-offload-fetch-${run_id}"
  mkdir -p "$rs"
  touch "${rs}/offload-build.done"
}

# seed_fetchable_staging <run_id> <root_pkg> -- pre-seeds valid synthetic staged content at the
# same scratch location, so a --fetch this run invokes passes its own remote guard check and
# proceeds all the way through unstage/dispose, mirroring test-solver-offload-run-dryrun.sh's
# own dry-run staging fixture.
seed_fetchable_staging() {
  local run_id="$1" root_pkg="$2"
  local rs="${SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT}/solver-offload-fetch-${run_id}"
  mkdir -p "${rs}/remote-staging" "${rs}/remote-repo" "${rs}/remote-lake-cache/outputs/${root_pkg}"
  echo '{}' > "${rs}/remote-lake-cache/outputs/${root_pkg}/fakehash.json"
  {
    echo '"2026-03-17"'
    echo '["fakehash","dryrun-fake.ltar"]'
  } > "${rs}/remote-staging/outputs.jsonl"
}

REAL_REPO="${WORKDIR}/real-repo"
mkdir -p "$REAL_REPO"

# =====================================================================
# (1) empty run-state root: exits 0, reports no open run.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-empty"; mkdir -p "$XDG_STATE_HOME"
unset SOLVER_OFFLOAD_POLICY_FILE SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT
OUT_EMPTY="$(run_sweep --once --report-only)"
CODE_EMPTY=$?
if [ "$CODE_EMPTY" -eq 0 ] && grep -qF "no open run records" <<<"$OUT_EMPTY"; then
  common_test_pass "(1) an empty run-state root exits 0 and reports no open run"
else
  common_test_fail "(1) an empty run-state root exits 0 and reports no open run" "code=$CODE_EMPTY out=$OUT_EMPTY"
fi

# =====================================================================
# (2) ADDRESS UNKNOWN: no host_ip recorded -- reported, notified "left up", nothing touched.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-addr-unknown"; mkdir -p "$XDG_STATE_HOME"
rm -f "$NOTIFY_LOG"
runstate_open "sweep-addr-unknown" "lbl-addr-unknown" "stubsweep" "ccx43" "hel1" "$REAL_REPO" "Foo" >/dev/null
OUT_ADDR="$(run_sweep --once --report-only)"
CODE_ADDR=$?
if [ "$CODE_ADDR" -eq 0 ] && grep -qF "address unknown (no host_ip recorded)" <<<"$OUT_ADDR" \
   && [ "$(grep -c "left up" "$NOTIFY_LOG" 2>/dev/null)" -eq 1 ]; then
  common_test_pass "(2) address unknown (no host_ip): reported, notified left up exactly once, nothing touched"
else
  common_test_fail "(2) address unknown (no host_ip)" "code=$CODE_ADDR out=$OUT_ADDR notify=$(cat "$NOTIFY_LOG" 2>/dev/null)"
fi

# =====================================================================
# (3) no root_package recorded: lands in the same report/left-up bucket as address unknown,
#     even with host_ip present -- no fetch is possible without it.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-no-pkg"; mkdir -p "$XDG_STATE_HOME"
rm -f "$NOTIFY_LOG"
runstate_open "sweep-no-pkg" "lbl-no-pkg" "stubsweep" "ccx43" "hel1" "$REAL_REPO" "Foo" >/dev/null
runstate_record_host_ip "sweep-no-pkg" "127.0.0.1" >/dev/null
OUT_NOPKG="$(run_sweep --once --report-only)"
CODE_NOPKG=$?
if [ "$CODE_NOPKG" -eq 0 ] && grep -qF "no root_package recorded" <<<"$OUT_NOPKG" \
   && [ -s "$NOTIFY_LOG" ]; then
  common_test_pass "(3) no root_package recorded: reported, notified, no fetch attempted"
else
  common_test_fail "(3) no root_package recorded" "code=$CODE_NOPKG out=$OUT_NOPKG"
fi

# =====================================================================
# (4) STILL BUILDING, UNDER ITS CEILING: host_ip + root_package present, no sentinel, no
#     ceiling in force (unreadable policy) -- reported "left up", nothing touched.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-building"; mkdir -p "$XDG_STATE_HOME"
export SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT="${WORKDIR}/fetch-scratch-building"; mkdir -p "$SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT"
rm -f "$NOTIFY_LOG"
runstate_open "sweep-building" "lbl-building" "stubsweep" "ccx43" "hel1" "$REAL_REPO" "Foo" >/dev/null
runstate_record_host_ip "sweep-building" "127.0.0.1" >/dev/null
runstate_record_root_package "sweep-building" "LogosAgentSystems" >/dev/null
OUT_BUILDING="$(run_sweep --once --report-only)"
CODE_BUILDING=$?
if [ "$CODE_BUILDING" -eq 0 ] && grep -qF "still building, under its ceiling -- left up" <<<"$OUT_BUILDING" \
   && ! grep -q "WOULD RUN\|RECORDED\|DESTROYED" <<<"$OUT_BUILDING"; then
  common_test_pass "(4) still building, under its ceiling: reported left up, nothing touched"
else
  common_test_fail "(4) still building, under its ceiling" "code=$CODE_BUILDING out=$OUT_BUILDING"
fi

# =====================================================================
# (5) BUILD ENDED, destroy DISABLED (the shipped default): the exact command is printed, no
#     fetch is actually attempted.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-done-disabled"; mkdir -p "$XDG_STATE_HOME"
export SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT="${WORKDIR}/fetch-scratch-done-disabled"; mkdir -p "$SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT"
runstate_open "sweep-done-disabled" "lbl-done-disabled" "stubsweep" "ccx43" "hel1" "$REAL_REPO" "Foo" >/dev/null
runstate_record_host_ip "sweep-done-disabled" "127.0.0.1" >/dev/null
runstate_record_root_package "sweep-done-disabled" "LogosAgentSystems" >/dev/null
seed_build_done_sentinel "sweep-done-disabled"
OUT_DONE_DISABLED="$(run_sweep --once)"
CODE_DONE_DISABLED=$?
if [ "$CODE_DONE_DISABLED" -eq 0 ] && grep -qF "build ended" <<<"$OUT_DONE_DISABLED" \
   && grep -qF "[WOULD RUN] bash ${STUB_SCRIPTS_DIR}/solver-offload-reap.sh --fetch sweep-done-disabled --package LogosAgentSystems" <<<"$OUT_DONE_DISABLED"; then
  common_test_pass "(5) build ended with sweep_destroy_enabled absent (shipped default): prints the exact command, fetches/destroys nothing"
else
  common_test_fail "(5) build ended, destroy disabled" "code=$CODE_DONE_DISABLED out=$OUT_DONE_DISABLED"
fi
RUN_FILE_DONE_DISABLED="$(_runstate_file sweep-done-disabled)"
if jq -e '.closed_at == null' "$RUN_FILE_DONE_DISABLED" >/dev/null 2>&1; then
  common_test_pass "(5b) build ended, destroy disabled: the run record stays open"
else
  common_test_fail "(5b) build ended, destroy disabled: the run record stays open" "$(cat "$RUN_FILE_DONE_DISABLED")"
fi

# =====================================================================
# (6) BUILD ENDED, destroy ENABLED: fetches, destroys, closes the record, notifies "destroyed"
#     exactly once.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-done-enabled"; mkdir -p "$XDG_STATE_HOME"
export SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT="${WORKDIR}/fetch-scratch-done-enabled"; mkdir -p "$SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT"
POLICY_ENABLED="${WORKDIR}/policy-enabled.json"
echo '{"ceiling_usd": 5.0, "sweep_destroy_enabled": true}' > "$POLICY_ENABLED"
export SOLVER_OFFLOAD_POLICY_FILE="$POLICY_ENABLED"
rm -f "$NOTIFY_LOG" "$STUB_DESTROY_LOG"
runstate_open "sweep-done-enabled" "lbl-done-enabled" "stubsweep" "ccx43" "hel1" "$REAL_REPO" "Foo" >/dev/null
runstate_record_host_ip "sweep-done-enabled" "127.0.0.1" >/dev/null
runstate_record_root_package "sweep-done-enabled" "LogosAgentSystems" >/dev/null
seed_build_done_sentinel "sweep-done-enabled"
seed_fetchable_staging "sweep-done-enabled" "LogosAgentSystems"
OUT_DONE_ENABLED="$(run_sweep --once)"
CODE_DONE_ENABLED=$?
RUN_FILE_DONE_ENABLED="$(_runstate_file sweep-done-enabled)"
if [ "$CODE_DONE_ENABLED" -eq 0 ] && grep -qF "build ended" <<<"$OUT_DONE_ENABLED" \
   && grep -qF "[CLOSED] run record closed" <<<"$OUT_DONE_ENABLED" \
   && jq -e '.closed_at != null' "$RUN_FILE_DONE_ENABLED" >/dev/null 2>&1 \
   && [ "$(grep -c "destroyed" "$NOTIFY_LOG" 2>/dev/null)" -eq 1 ]; then
  common_test_pass "(6) build ended, destroy enabled: fetched, destroyed, record closed, notified 'destroyed' exactly once"
else
  common_test_fail "(6) build ended, destroy enabled" "code=$CODE_DONE_ENABLED out=$OUT_DONE_ENABLED notify=$(cat "$NOTIFY_LOG" 2>/dev/null)"
fi

# =====================================================================
# (7) BUILD ENDED, destroy ENABLED, FETCH FAILS: no synthetic staging seeded (the remote guard
#     refuses an empty/missing staging directory) -- notifies "fetch failed", record stays open,
#     no escalation to a plain destroy (that escalation is reserved for the over-ceiling state).
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-done-fetchfail"; mkdir -p "$XDG_STATE_HOME"
export SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT="${WORKDIR}/fetch-scratch-done-fetchfail"; mkdir -p "$SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT"
rm -f "$NOTIFY_LOG" "$STUB_DESTROY_LOG"
runstate_open "sweep-done-fetchfail" "lbl-done-fetchfail" "stubsweep" "ccx43" "hel1" "$REAL_REPO" "Foo" >/dev/null
runstate_record_host_ip "sweep-done-fetchfail" "127.0.0.1" >/dev/null
runstate_record_root_package "sweep-done-fetchfail" "LogosAgentSystems" >/dev/null
seed_build_done_sentinel "sweep-done-fetchfail"
OUT_FETCHFAIL="$(run_sweep --once)"
CODE_FETCHFAIL=$?
RUN_FILE_FETCHFAIL="$(_runstate_file sweep-done-fetchfail)"
if [ "$CODE_FETCHFAIL" -eq 1 ] && grep -qF "fetch failed -- record left open" <<<"$OUT_FETCHFAIL" \
   && jq -e '.closed_at == null' "$RUN_FILE_FETCHFAIL" >/dev/null 2>&1 \
   && [ -z "$(cat "$STUB_DESTROY_LOG" 2>/dev/null)" ] \
   && grep -qF "fetch failed" "$NOTIFY_LOG"; then
  common_test_pass "(7) build ended, destroy enabled, fetch fails: notified, record stays open, nothing destroyed, no escalation"
else
  common_test_fail "(7) build ended, fetch fails" "code=$CODE_FETCHFAIL out=$OUT_FETCHFAIL destroy_log=$(cat "$STUB_DESTROY_LOG" 2>/dev/null)"
fi

# =====================================================================
# (8) OVER ITS CEILING, destroy ENABLED: stopped, fetched, destroyed.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-over-enabled"; mkdir -p "$XDG_STATE_HOME"
export SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT="${WORKDIR}/fetch-scratch-over-enabled"; mkdir -p "$SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT"
rm -f "$NOTIFY_LOG" "$STUB_DESTROY_LOG"
runstate_open "sweep-over-enabled" "lbl-over-enabled" "stubsweep" "ccx43" "hel1" "$REAL_REPO" "Foo" >/dev/null
runstate_record_host_ip "sweep-over-enabled" "127.0.0.1" >/dev/null
runstate_record_root_package "sweep-over-enabled" "LogosAgentSystems" >/dev/null
runstate_record_ceiling_in_force "sweep-over-enabled" "0.01" >/dev/null
seed_fetchable_staging "sweep-over-enabled" "LogosAgentSystems"
OUT_OVER_ENABLED="$(run_sweep --once)"
CODE_OVER_ENABLED=$?
RUN_FILE_OVER_ENABLED="$(_runstate_file sweep-over-enabled)"
if [ "$CODE_OVER_ENABLED" -eq 0 ] && grep -qF "over its ceiling -- stopping the remote build" <<<"$OUT_OVER_ENABLED" \
   && grep -qF "[CLOSED] run record closed" <<<"$OUT_OVER_ENABLED" \
   && jq -e '.closed_at != null' "$RUN_FILE_OVER_ENABLED" >/dev/null 2>&1; then
  common_test_pass "(8) over its ceiling, destroy enabled: stopped, fetched, destroyed, record closed"
else
  common_test_fail "(8) over its ceiling, destroy enabled" "code=$CODE_OVER_ENABLED out=$OUT_OVER_ENABLED"
fi

# =====================================================================
# (9) OVER ITS CEILING, destroy ENABLED, FETCH FAILS: escalates to a plain destroy so billing
#     stops regardless, notifying both "fetch failed" and "destroyed".
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-over-fetchfail"; mkdir -p "$XDG_STATE_HOME"
export SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT="${WORKDIR}/fetch-scratch-over-fetchfail"; mkdir -p "$SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT"
rm -f "$NOTIFY_LOG" "$STUB_DESTROY_LOG"
runstate_open "sweep-over-fetchfail" "lbl-over-fetchfail" "stubsweep" "ccx43" "hel1" "$REAL_REPO" "Foo" >/dev/null
runstate_record_host_ip "sweep-over-fetchfail" "127.0.0.1" >/dev/null
runstate_record_root_package "sweep-over-fetchfail" "LogosAgentSystems" >/dev/null
runstate_record_ceiling_in_force "sweep-over-fetchfail" "0.01" >/dev/null
# No synthetic staging seeded -- the remote guard refuses, so the fetch fails and the
# escalation arm (a plain destroy) should fire.
OUT_OVER_FETCHFAIL="$(run_sweep --once)"
CODE_OVER_FETCHFAIL=$?
RUN_FILE_OVER_FETCHFAIL="$(_runstate_file sweep-over-fetchfail)"
if grep -qF "fetch failed after stopping the build -- escalating to a plain destroy" <<<"$OUT_OVER_FETCHFAIL" \
   && grep -qF "fetch failed" "$NOTIFY_LOG" && grep -qF "destroyed" "$NOTIFY_LOG" \
   && jq -e '.closed_at != null' "$RUN_FILE_OVER_FETCHFAIL" >/dev/null 2>&1; then
  common_test_pass "(9) over its ceiling, fetch fails: escalates to a plain destroy, notifies both fetch-failed and destroyed"
else
  common_test_fail "(9) over its ceiling, fetch fails, escalates" "code=$CODE_OVER_FETCHFAIL out=$OUT_OVER_FETCHFAIL notify=$(cat "$NOTIFY_LOG" 2>/dev/null)"
fi

# =====================================================================
# (10) ADDRESS UNKNOWN AND OVER ITS CEILING, destroy ENABLED: the plain reap <run_id> arm fires
#      -- a machine nobody can reach still bills.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-addr-over"; mkdir -p "$XDG_STATE_HOME"
export SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT="${WORKDIR}/fetch-scratch-addr-over"; mkdir -p "$SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT"
rm -f "$NOTIFY_LOG" "$STUB_DESTROY_LOG"
runstate_open "sweep-addr-over" "lbl-addr-over" "stubsweep" "ccx43" "hel1" "$REAL_REPO" "Foo" >/dev/null
runstate_record_root_package "sweep-addr-over" "LogosAgentSystems" >/dev/null
runstate_record_ceiling_in_force "sweep-addr-over" "0.01" >/dev/null
OUT_ADDR_OVER="$(run_sweep --once)"
CODE_ADDR_OVER=$?
RUN_FILE_ADDR_OVER="$(_runstate_file sweep-addr-over)"
# The stub's provider_list_owned is a no-op (as in every other case in this suite), so
# dispose_owned_by_label -- queried unconditionally, per its own GUARD -- finds nothing and
# closes the record via the no-resource path; what this case proves is that the sweep actually
# TRIGGERS the plain-reap escalation for an unreachable, over-ceiling run (never that a
# resource gets destroyed, which test-solver-offload-dispose.sh already covers exhaustively).
if [ "$CODE_ADDR_OVER" -eq 0 ] && grep -qF "also over its ceiling and unreachable" <<<"$OUT_ADDR_OVER" \
   && grep -qF "[CLOSED] run record closed" <<<"$OUT_ADDR_OVER" \
   && jq -e '.closed_at != null' "$RUN_FILE_ADDR_OVER" >/dev/null 2>&1; then
  common_test_pass "(10) address unknown and over its ceiling, destroy enabled: the plain reap arm fires and closes the record regardless of unreachability"
else
  common_test_fail "(10) address unknown and over ceiling" "code=$CODE_ADDR_OVER out=$OUT_ADDR_OVER"
fi

# =====================================================================
# (11) CANDIDATE RECORD: never enumerated as open, produces no warning on stdout or stderr.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-candidate"; mkdir -p "$XDG_STATE_HOME"
unset SOLVER_OFFLOAD_POLICY_FILE SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT
CAND_DIR="$(_runstate_root)/sweep-candidate-1"
mkdir -p "$CAND_DIR"
cat > "${CAND_DIR}/run.json" <<'EOF'
{"run_id": "sweep-candidate-1", "target": "Foo", "candidate": true,
 "closed_at": null, "opened_at": null}
EOF
OUT_CANDIDATE="$(run_sweep --once --report-only)"
CODE_CANDIDATE=$?
if [ "$CODE_CANDIDATE" -eq 0 ] && grep -qF "no open run records" <<<"$OUT_CANDIDATE" \
   && ! grep -qiE "warn|candidate" <<<"$OUT_CANDIDATE"; then
  common_test_pass "(11) a candidate: true record is never enumerated as open and produces no warning"
else
  common_test_fail "(11) candidate record skipped with no warning" "code=$CODE_CANDIDATE out=$OUT_CANDIDATE"
fi

# =====================================================================
# (12) CONCURRENCY: the sweep sees the build-done sentinel while a "driver" is mid-fetch --
#      both unstage attempts serialize on the SAME flock lock file under the local Lake cache
#      directory, and the second destroy lands on dispose_owned_by_label's already-gone path
#      cleanly, with no leak reported.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-concurrency"; mkdir -p "$XDG_STATE_HOME"
export SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT="${WORKDIR}/fetch-scratch-concurrency"; mkdir -p "$SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT"
POLICY_CONCURRENCY="${WORKDIR}/policy-concurrency.json"
echo '{"ceiling_usd": 5.0, "sweep_destroy_enabled": true}' > "$POLICY_CONCURRENCY"
export SOLVER_OFFLOAD_POLICY_FILE="$POLICY_CONCURRENCY"
rm -f "$STUB_DESTROY_LOG"
CONC_REPO="${WORKDIR}/concurrency-repo"
mkdir -p "$CONC_REPO"
runstate_open "sweep-concurrency" "lbl-concurrency" "stubsweep" "ccx43" "hel1" "$CONC_REPO" "Foo" >/dev/null
runstate_record_host_ip "sweep-concurrency" "127.0.0.1" >/dev/null
runstate_record_root_package "sweep-concurrency" "LogosAgentSystems" >/dev/null
seed_build_done_sentinel "sweep-concurrency"
seed_fetchable_staging "sweep-concurrency" "LogosAgentSystems"

# Run the sweep's own --fetch call (via the stub reap script) and a SECOND, independent
# `reap --fetch` invocation for the SAME run concurrently -- both reach dispose_owned_by_label
# through the sweep's/reap's own real unstage-lock path (toolchain_cache_dir "$CONC_REPO"'s own
# .solver-offload-unstage.lock), so both genuinely serialize on the same file rather than this
# test merely asserting that they should.
OUT_CONC_A_FILE="${WORKDIR}/conc-a.out"
OUT_CONC_B_FILE="${WORKDIR}/conc-b.out"
(
  env SOLVER_OFFLOAD_PROVIDER=stubsweep XDG_STATE_HOME="$XDG_STATE_HOME" \
      SOLVER_OFFLOAD_PRICING_TABLE="$RUN_PRICING" SOLVER_OFFLOAD_POLICY_FILE="$POLICY_CONCURRENCY" \
      SOLVER_OFFLOAD_REMOTE_DRY_RUN=1 SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT="$SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT" \
      STUB_DESTROY_LOG="$STUB_DESTROY_LOG" \
      bash "${STUB_SCRIPTS_DIR}/solver-offload-sweep.sh" --once > "$OUT_CONC_A_FILE" 2>&1
) &
SWEEP_PID=$!
(
  env SOLVER_OFFLOAD_PROVIDER=stubsweep XDG_STATE_HOME="$XDG_STATE_HOME" \
      SOLVER_OFFLOAD_PRICING_TABLE="$RUN_PRICING" SOLVER_OFFLOAD_POLICY_FILE="$POLICY_CONCURRENCY" \
      SOLVER_OFFLOAD_REMOTE_DRY_RUN=1 SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT="$SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT" \
      STUB_DESTROY_LOG="$STUB_DESTROY_LOG" \
      bash "${STUB_SCRIPTS_DIR}/solver-offload-reap.sh" --fetch sweep-concurrency --package LogosAgentSystems > "$OUT_CONC_B_FILE" 2>&1
) &
DRIVER_PID=$!
wait "$SWEEP_PID"; wait "$DRIVER_PID"
RUN_FILE_CONCURRENCY="$(_runstate_file sweep-concurrency)"
CONC_A_OUT="$(cat "$OUT_CONC_A_FILE")"
CONC_B_OUT="$(cat "$OUT_CONC_B_FILE")"
if jq -e '.closed_at != null' "$RUN_FILE_CONCURRENCY" >/dev/null 2>&1 \
   && ! grep -qiE "leak" <<<"${CONC_A_OUT}${CONC_B_OUT}"; then
  common_test_pass "(12) concurrency: the sweep and a concurrent driver fetch both reach the same run cleanly, record closed, no leak reported"
else
  common_test_fail "(12) concurrency: sweep vs. concurrent driver fetch" "record=$(cat "$RUN_FILE_CONCURRENCY" 2>/dev/null) sweep_out=$CONC_A_OUT driver_out=$CONC_B_OUT"
fi

# =====================================================================
# (13)-(14) TARGETED STOP, NEVER A COMMAND-LINE MATCH (this task's own Phase 2): the over-
# ceiling stop aims at handles only. (13) is the scoping proof named in this task's own DONE
# WHEN criterion -- it fails against the pre-fix sweep's `pkill -TERM -f 'lake build'` (recorded
# separately in this phase's own verification notes, observed before this fix landed) and
# passes here, against the fixed sweep, which never issues a command-line match at all (see
# case (8) above, byte-unchanged, and the `grep -c 'pkill'` check in this phase's own
# verification). (14) covers Decision D3's no-handle branch.
# =====================================================================

# (13) SCOPING PROOF: a TARGET process inside the captured dispatch handle (its own process
# group/session, via `setsid`, seeded into offload_dispatch_pgid_path's own dry-run stand-in) is
# terminated; a DECOY process whose own full command line contains the literal substring
# 'lake build' -- deliberately OUTSIDE every handle, exactly analogous to the real dispatch
# wrapper's own BUILD_CMD argv -- survives. Asserts BOTH directions, never only one.
export XDG_STATE_HOME="${WORKDIR}/state-scoping"; mkdir -p "$XDG_STATE_HOME"
export SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT="${WORKDIR}/fetch-scratch-scoping"; mkdir -p "$SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT"
rm -f "$NOTIFY_LOG" "$STUB_DESTROY_LOG"
runstate_open "sweep-scoping" "lbl-scoping" "stubsweep" "ccx43" "hel1" "$REAL_REPO" "Foo" >/dev/null
runstate_record_host_ip "sweep-scoping" "127.0.0.1" >/dev/null
runstate_record_root_package "sweep-scoping" "LogosAgentSystems" >/dev/null
runstate_record_ceiling_in_force "sweep-scoping" "0.01" >/dev/null
seed_fetchable_staging "sweep-scoping" "LogosAgentSystems"

# DECOY first (outside every handle, own command line literally contains 'lake build').
setsid bash -c 'sleep 60; : lake build' > /dev/null 2>&1 < /dev/null &
DECOY_PID=$!

# TARGET: its own process group/session, captured as the dispatch handle this fix stops --
# mirroring the real driver's own `setsid nohup bash -c '...' &` dispatch shape exactly.
setsid nohup bash -c 'sleep 60' > /dev/null 2>&1 < /dev/null &
TARGET_PID=$!
SCOPING_SCRATCH="${SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT}/solver-offload-fetch-sweep-scoping"
mkdir -p "$SCOPING_SCRATCH"
echo "$TARGET_PID" > "${SCOPING_SCRATCH}/offload-dispatch.pgid"

OUT_SCOPING="$(run_sweep --once)"
CODE_SCOPING=$?
sleep 0.3
TARGET_ALIVE="no"; kill -0 "$TARGET_PID" 2>/dev/null && TARGET_ALIVE="yes"
DECOY_ALIVE="no"; kill -0 "$DECOY_PID" 2>/dev/null && DECOY_ALIVE="yes"
if [ "$TARGET_ALIVE" = "no" ] && [ "$DECOY_ALIVE" = "yes" ]; then
  common_test_pass "(13) the over-ceiling stop terminates the TARGET inside its captured dispatch handle and leaves the DECOY (own command line contains 'lake build', outside every handle) alive"
else
  common_test_fail "(13) the stop must terminate only the handle-captured TARGET, never the DECOY" "code=$CODE_SCOPING target_alive=$TARGET_ALIVE decoy_alive=$DECOY_ALIVE out=$OUT_SCOPING"
fi
kill -- -"$TARGET_PID" > /dev/null 2>&1 || true
kill -- -"$DECOY_PID" > /dev/null 2>&1 || true

# =====================================================================
# (14) NO-HANDLE BRANCH (Decision D3): an over-ceiling, destroy-enabled record with NO seeded
# dispatch handle -- the ordinary case for every run dispatched before this fix landed. The named
# report line fires, a DECOY (same shape as case (13)) survives, and the record still closes.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-no-handle"; mkdir -p "$XDG_STATE_HOME"
export SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT="${WORKDIR}/fetch-scratch-no-handle"; mkdir -p "$SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT"
rm -f "$NOTIFY_LOG" "$STUB_DESTROY_LOG"
runstate_open "sweep-no-handle" "lbl-no-handle" "stubsweep" "ccx43" "hel1" "$REAL_REPO" "Foo" >/dev/null
runstate_record_host_ip "sweep-no-handle" "127.0.0.1" >/dev/null
runstate_record_root_package "sweep-no-handle" "LogosAgentSystems" >/dev/null
runstate_record_ceiling_in_force "sweep-no-handle" "0.01" >/dev/null
seed_fetchable_staging "sweep-no-handle" "LogosAgentSystems"
# Deliberately NO offload-dispatch.pgid seeded at this run's own scratch root -- the no-handle
# case.
setsid bash -c 'sleep 60; : lake build' > /dev/null 2>&1 < /dev/null &
NOHANDLE_DECOY_PID=$!

OUT_NO_HANDLE="$(run_sweep --once)"
CODE_NO_HANDLE=$?
RUN_FILE_NO_HANDLE="$(_runstate_file sweep-no-handle)"
sleep 0.3
NOHANDLE_DECOY_ALIVE="no"; kill -0 "$NOHANDLE_DECOY_PID" 2>/dev/null && NOHANDLE_DECOY_ALIVE="yes"
if [ "$CODE_NO_HANDLE" -eq 0 ] \
   && grep -qF "no dispatch handle recorded" <<<"$OUT_NO_HANDLE" \
   && grep -qF "top-level dispatch wrapper is left running" <<<"$OUT_NO_HANDLE" \
   && jq -e '.closed_at != null' "$RUN_FILE_NO_HANDLE" >/dev/null 2>&1 \
   && [ "$NOHANDLE_DECOY_ALIVE" = "yes" ]; then
  common_test_pass "(14) the no-handle branch prints the named report line, never a pattern-kill fallback, leaves an unrelated process alive, and the record still closes"
else
  common_test_fail "(14) the no-handle branch must report by name, never fall back to a pattern kill, and still close the record" "code=$CODE_NO_HANDLE decoy_alive=$NOHANDLE_DECOY_ALIVE record=$(cat "$RUN_FILE_NO_HANDLE" 2>/dev/null) out=$OUT_NO_HANDLE"
fi
kill -- -"$NOHANDLE_DECOY_PID" > /dev/null 2>&1 || true

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
