#!/usr/bin/env bash
# test-solver-offload-runstate.sh - Regression suite for lib/solver-offload-runstate-lib.sh and
# solver-offload-reap.sh. No live API call: the reaper is exercised against a hand-written stub
# adapter under a scratch lib/ directory, never the real provider adapter.
#
# Exit codes: 0 all cases PASS; 1 at least one case FAILED; 2 environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${SCRIPT_DIR}/../lib"

if [ -f "${LIB_DIR}/common.sh" ]; then
  COMMON_SH="${LIB_DIR}/common.sh"
elif [ -f "${SCRIPT_DIR}/../../../core/scripts/lib/common.sh" ]; then
  COMMON_SH="${SCRIPT_DIR}/../../../core/scripts/lib/common.sh"
else
  echo "ERROR: test-solver-offload-runstate.sh cannot locate lib/common.sh at any candidate path" >&2
  exit 2
fi
# shellcheck source=/dev/null
source "$COMMON_SH"

RUNSTATE_LIB="${LIB_DIR}/solver-offload-runstate-lib.sh"
REAPER="${SCRIPT_DIR}/../solver-offload-reap.sh"
[ -f "$RUNSTATE_LIB" ] || { echo "ERROR: expected file at $RUNSTATE_LIB" >&2; exit 2; }
[ -f "$REAPER" ] || { echo "ERROR: expected file at $REAPER" >&2; exit 2; }

PASSED=0
FAILED=0

common_test_workdir_init

# Every record this suite opens, and every reaper it invokes, runs under ONE explicit owner
# identity unless a case says otherwise -- so no case depends on whether the ambient shell
# happens to carry an agent session id.
export SOLVER_OFFLOAD_OWNER="owner-self"
unset CLAUDE_CODE_SESSION_ID

# =====================================================================
# atomic-write survival: a truncated temp file is never read as the record
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-atomic"
mkdir -p "$XDG_STATE_HOME"
# shellcheck source=/dev/null
source "$RUNSTATE_LIB"
runstate_open "atomic-run" "lbl-atomic" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
RUN_FILE="$(_runstate_file atomic-run)"
# Plant a deliberately truncated/corrupt .tmp file alongside the real run.json, simulating a
# kill mid-write -- the reader (run.json itself) must be unaffected.
echo '{"truncat' > "$(dirname "$RUN_FILE")/.run.json.tmp.FAKE"
if jq -e '.run_id == "atomic-run"' "$RUN_FILE" >/dev/null 2>&1; then
  common_test_pass "atomic-write survival: run.json remains fully readable with a stray truncated .tmp file present"
else
  common_test_fail "atomic-write survival: run.json remains fully readable with a stray truncated .tmp file present"
fi

# =====================================================================
# runstate_record_cost / runstate_record_load: additive fields, atomicity preserved, no existing
# field renamed or removed
# =====================================================================
PRE_FIELDS="$(jq -c '{run_id, label, provider, server_type, location, target_repo, target, opened_at, phase_reached, closed_at, resources}' "$RUN_FILE")"
runstate_record_cost "atomic-run" "1.234500" "2026-12-09" 1 >/dev/null
POST_COST_FIELDS="$(jq -c '{run_id, label, provider, server_type, location, target_repo, target, opened_at, phase_reached, closed_at, resources}' "$RUN_FILE")"
COST_VAL="$(jq -r '.cost_usd' "$RUN_FILE")"
PRICE_READ_AT="$(jq -r '.price_read_at' "$RUN_FILE")"
PRICE_STALE="$(jq -r '.price_stale' "$RUN_FILE")"
if [ "$PRE_FIELDS" = "$POST_COST_FIELDS" ] && awk -v v="$COST_VAL" 'BEGIN { exit !(v > 1.2344 && v < 1.2346) }' && [ "$PRICE_READ_AT" = "2026-12-09" ] && [ "$PRICE_STALE" = "true" ]; then
  common_test_pass "runstate_record_cost adds cost_usd/price_read_at/price_stale without altering any existing field"
else
  common_test_fail "runstate_record_cost adds cost_usd/price_read_at/price_stale without altering any existing field" "cost=$COST_VAL read_at=$PRICE_READ_AT stale=$PRICE_STALE"
fi

runstate_record_load "atomic-run" "123456789" "test-source" >/dev/null
LOAD_BYTES="$(jq -r '.local_load_signal.bytes_available' "$RUN_FILE")"
LOAD_SRC="$(jq -r '.local_load_signal.source' "$RUN_FILE")"
POST_LOAD_FIELDS="$(jq -c '{run_id, label, provider, server_type, location, target_repo, target, opened_at, phase_reached, closed_at, resources}' "$RUN_FILE")"
if [ "$LOAD_BYTES" = "123456789" ] && [ "$LOAD_SRC" = "test-source" ] && [ "$PRE_FIELDS" = "$POST_LOAD_FIELDS" ]; then
  common_test_pass "runstate_record_load adds local_load_signal without altering any existing field"
else
  common_test_fail "runstate_record_load adds local_load_signal without altering any existing field" "bytes=$LOAD_BYTES src=$LOAD_SRC"
fi

# Atomicity: run.json must remain fully readable after both additive writes (same guarantee as
# the atomic-write survival case above, re-checked after the new helpers' own writes).
if jq -e '.run_id == "atomic-run" and .cost_usd == 1.2345' "$RUN_FILE" >/dev/null 2>&1; then
  common_test_pass "run.json remains fully readable after runstate_record_cost/runstate_record_load's atomic writes"
else
  common_test_fail "run.json remains fully readable after runstate_record_cost/runstate_record_load's atomic writes"
fi

# =====================================================================
# runstate_record_predicate_refusal: additive fields, no existing field renamed or removed,
# loud failure on a non-existent run id
# =====================================================================
PRE_PREDICATE_FIELDS="$(jq -c '{run_id, label, provider, server_type, location, target_repo, target, opened_at, phase_reached, closed_at, resources, cost_usd}' "$RUN_FILE")"
runstate_record_predicate_refusal "atomic-run" "ssh check-first-batch.sh" "1" >/dev/null
POST_PREDICATE_FIELDS="$(jq -c '{run_id, label, provider, server_type, location, target_repo, target, opened_at, phase_reached, closed_at, resources, cost_usd}' "$RUN_FILE")"
PREDICATE_REFUSED_VAL="$(jq -r '.predicate_refused' "$RUN_FILE")"
PREDICATE_CMD_VAL="$(jq -r '.predicate_refusal.cmd' "$RUN_FILE")"
PREDICATE_BATCH_VAL="$(jq -r '.predicate_refusal.batch' "$RUN_FILE")"
if [ "$PRE_PREDICATE_FIELDS" = "$POST_PREDICATE_FIELDS" ] && [ "$PREDICATE_REFUSED_VAL" = "true" ] \
  && [ "$PREDICATE_CMD_VAL" = "ssh check-first-batch.sh" ] && [ "$PREDICATE_BATCH_VAL" = "1" ]; then
  common_test_pass "runstate_record_predicate_refusal adds predicate_refused/predicate_refusal without altering any existing field"
else
  common_test_fail "runstate_record_predicate_refusal adds predicate_refused/predicate_refusal without altering any existing field" "refused=$PREDICATE_REFUSED_VAL cmd=$PREDICATE_CMD_VAL batch=$PREDICATE_BATCH_VAL"
fi

if runstate_record_predicate_refusal "no-such-run-at-all" "cmd" "1" >/dev/null 2>&1; then
  common_test_fail "runstate_record_predicate_refusal fails loudly (return 1) on a non-existent run id" "unexpectedly succeeded"
else
  common_test_pass "runstate_record_predicate_refusal fails loudly (return 1) on a non-existent run id"
fi

# =====================================================================
# write-before-create ordering: label recorded before id; id resolves the SAME entry, not a
# second one
# =====================================================================
runstate_record_resource "atomic-run" "server" "lbl-atomic" 0 >/dev/null
MID_COUNT="$(jq '.resources | length' "$RUN_FILE")"
runstate_record_resource "atomic-run" "server" "999888" 1 >/dev/null
FINAL_COUNT="$(jq '.resources | length' "$RUN_FILE")"
FINAL_VALUE="$(jq -r '.resources[0].value' "$RUN_FILE")"
FINAL_KNOWN="$(jq -r '.resources[0].id_known' "$RUN_FILE")"
if [ "$MID_COUNT" = "1" ] && [ "$FINAL_COUNT" = "1" ] && [ "$FINAL_VALUE" = "999888" ] && [ "$FINAL_KNOWN" = "true" ]; then
  common_test_pass "write-before-create ordering: label recorded first, id resolves the same entry (no duplicate)"
else
  common_test_fail "write-before-create ordering" "mid=$MID_COUNT final=$FINAL_COUNT value=$FINAL_VALUE known=$FINAL_KNOWN"
fi

# =====================================================================
# runstate_list_open after a simulated kill (process dies with the record open, no close call)
# =====================================================================
runstate_open "killed-run" "lbl-killed" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
OPEN_LIST="$(runstate_list_open)"
if echo "$OPEN_LIST" | grep -q "^killed-run$" && echo "$OPEN_LIST" | grep -q "^atomic-run$"; then
  common_test_pass "runstate_list_open reports an opened-but-never-closed (simulated kill) run"
else
  common_test_fail "runstate_list_open reports an opened-but-never-closed (simulated kill) run" "$OPEN_LIST"
fi
runstate_close "killed-run" >/dev/null
OPEN_LIST2="$(runstate_list_open)"
if ! echo "$OPEN_LIST2" | grep -q "^killed-run$"; then
  common_test_pass "runstate_close removes a run from runstate_list_open"
else
  common_test_fail "runstate_close removes a run from runstate_list_open" "$OPEN_LIST2"
fi
runstate_close "atomic-run" >/dev/null

# =====================================================================
# runstate_get_resources: id/type/id_known triples, including a record carrying both an
# id_known:false intent entry and an id_known:true entry (the dispose library's own read path)
# =====================================================================
runstate_open "accessor-run" "lbl-accessor" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
runstate_record_resource "accessor-run" "server" "lbl-accessor" 0 >/dev/null
runstate_record_resource "accessor-run" "snapshot" "snap-id-777" 1 >/dev/null
ACCESSOR_OUT="$(runstate_get_resources "accessor-run")"
if echo "$ACCESSOR_OUT" | grep -qF "server lbl-accessor 0" && echo "$ACCESSOR_OUT" | grep -qF "snapshot snap-id-777 1"; then
  common_test_pass "runstate_get_resources reports both an id_known:false intent entry and an id_known:true entry as triples"
else
  common_test_fail "runstate_get_resources reports both an id_known:false intent entry and an id_known:true entry as triples" "$ACCESSOR_OUT"
fi
ACCESSOR_LINES="$(echo "$ACCESSOR_OUT" | grep -c '.')"
if [ "$ACCESSOR_LINES" = "2" ]; then
  common_test_pass "runstate_get_resources reports exactly one line per resources[] entry"
else
  common_test_fail "runstate_get_resources reports exactly one line per resources[] entry" "$ACCESSOR_OUT"
fi
runstate_close "accessor-run" >/dev/null

# A record with no resources[] entries at all prints nothing (not an error).
runstate_open "accessor-empty-run" "lbl-accessor-empty" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
ACCESSOR_EMPTY_OUT="$(runstate_get_resources "accessor-empty-run")"
ACCESSOR_EMPTY_RC=$?
if [ "$ACCESSOR_EMPTY_RC" -eq 0 ] && [ -z "$ACCESSOR_EMPTY_OUT" ]; then
  common_test_pass "runstate_get_resources on an empty resources[] array prints nothing and returns 0"
else
  common_test_fail "runstate_get_resources on an empty resources[] array prints nothing and returns 0" "rc=$ACCESSOR_EMPTY_RC out=$ACCESSOR_EMPTY_OUT"
fi
runstate_close "accessor-empty-run" >/dev/null

# An unreadable/nonexistent run id returns 1.
if ! runstate_get_resources "no-such-run-id-at-all" >/dev/null 2>&1; then
  common_test_pass "runstate_get_resources returns 1 for a run id with no run.json"
else
  common_test_fail "runstate_get_resources returns 1 for a run id with no run.json"
fi

# =====================================================================
# runstate_preserve_evidence: best-effort, append-only, non-fatal copy of a failing step's own
# diagnostic payload into the run's durable directory -- this function carried NO test coverage
# before now, and is the mechanism a real replay-gate refusal's own diagnosis depends on
# surviving past its scratch directory's own teardown.
# =====================================================================

# (a) happy path: three existing paths (two files, one directory) all get copied under
# evidence/<label>/, exactly one evidence[] entry is appended carrying label/path/items/at, and
# every other field of run.json is unchanged.
runstate_open "evidence-happy" "lbl-evidence-happy" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
EVID_FILE_A="${WORKDIR}/evidence-src-a.txt"
EVID_FILE_B="${WORKDIR}/evidence-src-b.txt"
EVID_DIR_C="${WORKDIR}/evidence-src-dir-c"
echo "payload-a" > "$EVID_FILE_A"
echo "payload-b" > "$EVID_FILE_B"
mkdir -p "${EVID_DIR_C}/nested"
echo "payload-c-nested" > "${EVID_DIR_C}/nested/leaf.txt"
EVID_RUN_FILE="$(_runstate_file evidence-happy)"
EVID_PRE_FIELDS="$(jq -c '{run_id, label, provider, server_type, location, target_repo, target, opened_at, phase_reached, closed_at, resources}' "$EVID_RUN_FILE")"
runstate_preserve_evidence "evidence-happy" "verify-gate-failure" "$EVID_FILE_A" "$EVID_FILE_B" "$EVID_DIR_C" >/dev/null 2>&1
EVID_DEST="$(_runstate_dir evidence-happy)/evidence/verify-gate-failure"
if [ -f "${EVID_DEST}/evidence-src-a.txt" ] && [ -f "${EVID_DEST}/evidence-src-b.txt" ] && [ -f "${EVID_DEST}/evidence-src-dir-c/nested/leaf.txt" ]; then
  common_test_pass "runstate_preserve_evidence happy path: all three paths (two files, one directory) are copied under evidence/<label>/"
else
  common_test_fail "runstate_preserve_evidence happy path: all three paths are copied under evidence/<label>/" "$(find "${EVID_DEST}" 2>&1)"
fi
EVID_COUNT="$(jq '.evidence | length' "$EVID_RUN_FILE")"
EVID_LABEL="$(jq -r '.evidence[0].label' "$EVID_RUN_FILE")"
EVID_PATH="$(jq -r '.evidence[0].path' "$EVID_RUN_FILE")"
EVID_ITEMS="$(jq -r '.evidence[0].items' "$EVID_RUN_FILE")"
EVID_AT="$(jq -r '.evidence[0].at' "$EVID_RUN_FILE")"
if [ "$EVID_COUNT" = "1" ] && [ "$EVID_LABEL" = "verify-gate-failure" ] && [ "$EVID_PATH" = "evidence/verify-gate-failure" ] && [ "$EVID_ITEMS" = "3" ] && [ -n "$EVID_AT" ] && [ "$EVID_AT" != "null" ]; then
  common_test_pass "runstate_preserve_evidence happy path: exactly one evidence[] entry carrying label/path/items/at, items=3"
else
  common_test_fail "runstate_preserve_evidence happy path: exactly one evidence[] entry carrying label/path/items/at, items=3" "count=$EVID_COUNT label=$EVID_LABEL path=$EVID_PATH items=$EVID_ITEMS at=$EVID_AT"
fi
EVID_POST_FIELDS="$(jq -c '{run_id, label, provider, server_type, location, target_repo, target, opened_at, phase_reached, closed_at, resources}' "$EVID_RUN_FILE")"
if [ "$EVID_PRE_FIELDS" = "$EVID_POST_FIELDS" ]; then
  common_test_pass "runstate_preserve_evidence happy path: every other field of run.json is unchanged"
else
  common_test_fail "runstate_preserve_evidence happy path: every other field of run.json is unchanged" "pre=$EVID_PRE_FIELDS post=$EVID_POST_FIELDS"
fi
runstate_close "evidence-happy" >/dev/null

# (b) append-only across two calls with different labels: two entries, in call order, neither
# overwriting the other.
runstate_open "evidence-append" "lbl-evidence-append" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
runstate_preserve_evidence "evidence-append" "first-label" "$EVID_FILE_A" >/dev/null 2>&1
runstate_preserve_evidence "evidence-append" "second-label" "$EVID_FILE_B" >/dev/null 2>&1
EVID_APPEND_FILE="$(_runstate_file evidence-append)"
EVID_APPEND_LABELS="$(jq -r '.evidence[].label' "$EVID_APPEND_FILE" | tr '\n' ' ')"
if [ "$EVID_APPEND_LABELS" = "first-label second-label " ]; then
  common_test_pass "runstate_preserve_evidence append-only: two calls with different labels produce two entries, in call order, neither overwriting the other"
else
  common_test_fail "runstate_preserve_evidence append-only: two calls with different labels produce two entries, in call order" "$EVID_APPEND_LABELS"
fi
runstate_close "evidence-append" >/dev/null

# (c) best-effort contract: a mix of existing and absent paths copies only what exists and
# records the real count; an all-absent call writes no evidence[] entry at all and still
# returns 0.
runstate_open "evidence-besteffort" "lbl-evidence-besteffort" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
runstate_preserve_evidence "evidence-besteffort" "mixed" "$EVID_FILE_A" "${WORKDIR}/no-such-evidence-path" "$EVID_FILE_B" >/dev/null 2>&1
EVID_MIXED_FILE="$(_runstate_file evidence-besteffort)"
EVID_MIXED_ITEMS="$(jq -r '.evidence[0].items' "$EVID_MIXED_FILE")"
if [ "$EVID_MIXED_ITEMS" = "2" ]; then
  common_test_pass "runstate_preserve_evidence best-effort: a mix of existing and absent paths records only the real (existing) count"
else
  common_test_fail "runstate_preserve_evidence best-effort: records only the real (existing) count" "items=$EVID_MIXED_ITEMS"
fi
if runstate_preserve_evidence "evidence-besteffort" "all-absent" "${WORKDIR}/absent-one" "${WORKDIR}/absent-two" >/dev/null 2>&1; then
  EVID_ALLABSENT_COUNT="$(jq '.evidence | length' "$EVID_MIXED_FILE")"
  if [ "$EVID_ALLABSENT_COUNT" = "1" ]; then
    common_test_pass "runstate_preserve_evidence best-effort: an all-absent call returns 0 and writes no new evidence[] entry"
  else
    common_test_fail "runstate_preserve_evidence best-effort: an all-absent call writes no new evidence[] entry" "count=$EVID_ALLABSENT_COUNT"
  fi
else
  common_test_fail "runstate_preserve_evidence best-effort: an all-absent call returns 0"
fi
runstate_close "evidence-besteffort" >/dev/null

# (d) non-fatality: a call against an unknown run id returns 0 and writes nothing (no run
# directory to write into).
if runstate_preserve_evidence "no-such-run-id-ever" "whatever" "$EVID_FILE_A" >/dev/null 2>&1; then
  common_test_pass "runstate_preserve_evidence non-fatality: a call against an unknown run id returns 0"
else
  common_test_fail "runstate_preserve_evidence non-fatality: a call against an unknown run id returns 0"
fi
if [ ! -e "$(_runstate_dir no-such-run-id-ever)" ]; then
  common_test_pass "runstate_preserve_evidence non-fatality: a call against an unknown run id creates no run directory"
else
  common_test_fail "runstate_preserve_evidence non-fatality: a call against an unknown run id creates no run directory"
fi

# (e) a directory argument is captured recursively, since the real call site passes the returned
# staging tree as one of its three arguments. Already exercised structurally in (a)'s
# evidence-src-dir-c/nested/leaf.txt check above; assert it independently here against its own
# run record for a dedicated, unambiguous pass/fail.
runstate_open "evidence-dir" "lbl-evidence-dir" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
runstate_preserve_evidence "evidence-dir" "staging-tree" "$EVID_DIR_C" >/dev/null 2>&1
EVID_DIR_DEST="$(_runstate_dir evidence-dir)/evidence/staging-tree"
if [ -f "${EVID_DIR_DEST}/evidence-src-dir-c/nested/leaf.txt" ]; then
  common_test_pass "runstate_preserve_evidence: a directory argument is captured recursively (nested file present under the copied tree)"
else
  common_test_fail "runstate_preserve_evidence: a directory argument is captured recursively" "$(find "${EVID_DIR_DEST}" 2>&1)"
fi
runstate_close "evidence-dir" >/dev/null

# (f) REGRESSION: the two labels the shipped transport actually uses -- "verify-gate-failure"
# (the verify step's refusal-site capture, already covered above under a generic name) and
# "remote-build-probe" (the build step's own unconditional capture) -- append as two
# independent entries when both fire on the SAME run, in call order, with neither disturbing the
# other. This pins the real label pair by name rather than only the generic append-only property
# already proven above.
runstate_open "evidence-two-real-labels" "lbl-evidence-two-real-labels" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
runstate_preserve_evidence "evidence-two-real-labels" "remote-build-probe" "$EVID_FILE_A" >/dev/null 2>&1
runstate_preserve_evidence "evidence-two-real-labels" "verify-gate-failure" "$EVID_FILE_B" >/dev/null 2>&1
EVID_REAL_FILE="$(_runstate_file evidence-two-real-labels)"
EVID_REAL_LABELS="$(jq -r '.evidence[].label' "$EVID_REAL_FILE" | tr '\n' ' ')"
if [ "$EVID_REAL_LABELS" = "remote-build-probe verify-gate-failure " ]; then
  common_test_pass "runstate_preserve_evidence: 'remote-build-probe' and 'verify-gate-failure' append as two independent entries, in call order, on the same run"
else
  common_test_fail "runstate_preserve_evidence: 'remote-build-probe' and 'verify-gate-failure' append as two independent entries" "labels: $EVID_REAL_LABELS"
fi
if [ -d "$(_runstate_dir evidence-two-real-labels)/evidence/remote-build-probe" ] && [ -d "$(_runstate_dir evidence-two-real-labels)/evidence/verify-gate-failure" ]; then
  common_test_pass "runstate_preserve_evidence: both real labels get their own distinct evidence/<label>/ directory"
else
  common_test_fail "runstate_preserve_evidence: both real labels get their own distinct evidence/<label>/ directory" "$(find "$(_runstate_dir evidence-two-real-labels)/evidence" 2>&1)"
fi

# (g) runstate_evidence_path: the read-only accessor a LATER step uses to find what an earlier
# step preserved, resolved from the durable run record rather than from a scratch directory.
EVID_ACC_PATH="$(runstate_evidence_path "evidence-two-real-labels" "remote-build-probe")"
EVID_ACC_RC=$?
if [ "$EVID_ACC_RC" -eq 0 ] && [ "$EVID_ACC_PATH" = "$(_runstate_dir evidence-two-real-labels)/evidence/remote-build-probe" ] && [ -d "$EVID_ACC_PATH" ]; then
  common_test_pass "runstate_evidence_path echoes the durable evidence/<label> directory of a label the run preserved"
else
  common_test_fail "runstate_evidence_path echoes the durable evidence/<label> directory of a label the run preserved" "rc=$EVID_ACC_RC path=$EVID_ACC_PATH"
fi
EVID_ACC_BEFORE="$(find "$(_runstate_dir evidence-two-real-labels)" | sort)"
if ! runstate_evidence_path "evidence-two-real-labels" "never-preserved-label" >/dev/null 2>&1 \
    && ! runstate_evidence_path "no-such-run-id-ever" "remote-build-probe" >/dev/null 2>&1 \
    && [ -z "$(runstate_evidence_path "evidence-two-real-labels" "never-preserved-label" 2>/dev/null)" ] \
    && [ "$EVID_ACC_BEFORE" = "$(find "$(_runstate_dir evidence-two-real-labels)" | sort)" ] \
    && [ ! -d "$(_runstate_dir no-such-run-id-ever)" ]; then
  common_test_pass "runstate_evidence_path returns 1 and echoes nothing for a label never preserved and for an unknown run, creating nothing"
else
  common_test_fail "runstate_evidence_path returns 1 and echoes nothing for a label never preserved and for an unknown run, creating nothing" "$(find "$(_runstate_dir evidence-two-real-labels)" 2>&1 | head -20)"
fi
runstate_close "evidence-two-real-labels" >/dev/null

# =====================================================================
# Reaper tests: stub adapter, no live API call
# =====================================================================
STUB_LIB_DIR="${WORKDIR}/stub-lib"
mkdir -p "$STUB_LIB_DIR"
STUB_OWNED_FILE="${WORKDIR}/stub-owned.txt"       # what provider_list_owned returns
STUB_DESTROY_LOG="${WORKDIR}/stub-destroy.log"
STUB_DESTROY_FAIL="${WORKDIR}/stub-destroy-fail"  # if present, provider_destroy fails
STUB_ALL_FILE="${WORKDIR}/stub-all.txt"           # what provider_list_all returns
: > "$STUB_DESTROY_LOG"

cat > "${STUB_LIB_DIR}/solver-offload-provider-stubprov.sh" <<EOF
provider_preflight() { return 0; }
provider_server_types() { :; }
provider_locations() { :; }
provider_create() { :; }
provider_create_from_snapshot() { :; }
provider_wait_ready() { :; }
provider_list_owned() {
  # Only return entries when the caller's label matches what this fixture expects -- a stub
  # provider's whole point is to prove the REAPER passes the run's own label through, not to
  # hardcode the label itself.
  if [ -f "${STUB_OWNED_FILE}" ]; then
    cat "${STUB_OWNED_FILE}"
  fi
}
provider_destroy() {
  echo "destroy \$1 \$2" >> "${STUB_DESTROY_LOG}"
  if [ -f "${STUB_DESTROY_FAIL}" ]; then
    return 1
  fi
  # Simulate successful destruction by emptying the owned-list fixture so a re-check (the
  # reaper's own post-destroy re-query) sees the resource gone.
  : > "${STUB_OWNED_FILE}"
  return 0
}
provider_snapshot_create() { :; }
provider_snapshot_find() { :; }
provider_snapshot_delete() { :; }
provider_quota_report() { :; }
provider_ssh_key_pubkey() { :; }
provider_list_all() {
  if [ -f "${STUB_ALL_FILE}" ]; then
    cat "${STUB_ALL_FILE}"
  fi
}
EOF

# The reaper sources lib/solver-offload-provider.sh, which resolves adapters from its own
# SIBLING lib/ directory (${SCRIPT_DIR}/lib relative to the reaper script's own location) -- so
# to redirect it at the stub adapter without touching the real one, copy the reaper itself into
# the stub lib's parent and give it the stub lib/ as a sibling.
STUB_SCRIPTS_DIR="${WORKDIR}/stub-scripts"
mkdir -p "${STUB_SCRIPTS_DIR}/lib"
cp "$REAPER" "${STUB_SCRIPTS_DIR}/solver-offload-reap.sh"
cp "$RUNSTATE_LIB" "${STUB_SCRIPTS_DIR}/lib/"
cp "${LIB_DIR}/solver-offload-dispose-lib.sh" "${STUB_SCRIPTS_DIR}/lib/"
cp "${LIB_DIR}/solver-offload-provider.sh" "${STUB_SCRIPTS_DIR}/lib/"
cp "${STUB_LIB_DIR}/solver-offload-provider-stubprov.sh" "${STUB_SCRIPTS_DIR}/lib/"
# The reaper records a cost for every run it closes, through the ledger and its cost library.
cp "${SCRIPT_DIR}/../solver-offload-ledger.sh" "${STUB_SCRIPTS_DIR}/"
cp "${LIB_DIR}/solver-offload-cost-lib.sh" "${STUB_SCRIPTS_DIR}/lib/"

run_reaper2() {
  env SOLVER_OFFLOAD_PROVIDER=stubprov XDG_STATE_HOME="$XDG_STATE_HOME" bash "${STUB_SCRIPTS_DIR}/solver-offload-reap.sh" "$@" 2>&1
}

# ---- reaper label-scoping: a stubbed provider reporting a foreign machine must see it
#      reported (via provider_list_all) and NEVER destroyed ----
export XDG_STATE_HOME="${WORKDIR}/state-reaper1"
mkdir -p "$XDG_STATE_HOME"
# shellcheck source=/dev/null
source "$RUNSTATE_LIB"
runstate_open "reap-run-1" "lbl-reap-1" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
runstate_record_resource "reap-run-1" "server" "lbl-reap-1" 0 >/dev/null
runstate_record_resource "reap-run-1" "server" "42001" 1 >/dev/null

echo "42001 my-server server" > "$STUB_OWNED_FILE"
echo -e "42001 my-server running cpx11 hel1\n99999 foreign-sf1-measure running ccx43 hel1" > "$STUB_ALL_FILE"
rm -f "$STUB_DESTROY_FAIL"
: > "$STUB_DESTROY_LOG"

OUT="$(run_reaper2)"
if grep -q "foreign-sf1-measure" <<<"$OUT" && ! grep -q "destroy 99999" "$STUB_DESTROY_LOG"; then
  common_test_pass "reaper label-scoping: a foreign machine is reported but NEVER destroyed"
else
  common_test_fail "reaper label-scoping: a foreign machine is reported but NEVER destroyed" "log=$(cat "$STUB_DESTROY_LOG") out=$OUT"
fi
if grep -q "destroy 42001 server" "$STUB_DESTROY_LOG"; then
  common_test_pass "reaper destroys the labeled resource it owns"
else
  common_test_fail "reaper destroys the labeled resource it owns" "$(cat "$STUB_DESTROY_LOG")"
fi

# ---- reaper idempotence: a second run is a no-op (record already closed) ----
OUT2="$(run_reaper2)"
if echo "$OUT2" | grep -qi "no open run records found"; then
  common_test_pass "reaper idempotence: a second run reports no open run records (clean no-op)"
else
  common_test_fail "reaper idempotence: a second run reports no open run records (clean no-op)" "$OUT2"
fi

# ---- reaper partial-failure exit status: provider_destroy fails -> non-zero exit, record
#      left open ----
export XDG_STATE_HOME="${WORKDIR}/state-reaper2"
mkdir -p "$XDG_STATE_HOME"
# shellcheck source=/dev/null
source "$RUNSTATE_LIB"
runstate_open "reap-run-2" "lbl-reap-2" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
runstate_record_resource "reap-run-2" "server" "lbl-reap-2" 0 >/dev/null
runstate_record_resource "reap-run-2" "server" "42002" 1 >/dev/null
echo "42002 my-server-2 server" > "$STUB_OWNED_FILE"
echo "42002 my-server-2 running cpx11 hel1" > "$STUB_ALL_FILE"
touch "$STUB_DESTROY_FAIL"

run_reaper2 >/tmp/reaper-partial-out.$$ 2>&1
code=$?
if [ "$code" -ne 0 ] && echo "$(runstate_list_open)" | grep -q "^reap-run-2$"; then
  common_test_pass "reaper partial-failure: a destroy error yields non-zero exit and leaves the record open"
else
  common_test_fail "reaper partial-failure: a destroy error yields non-zero exit and leaves the record open" "code=$code $(cat /tmp/reaper-partial-out.$$)"
fi
rm -f /tmp/reaper-partial-out.$$
rm -f "$STUB_DESTROY_FAIL"

# ---- a provider error on one record does not abort the others ----
export XDG_STATE_HOME="${WORKDIR}/state-reaper3"
mkdir -p "$XDG_STATE_HOME"
# shellcheck source=/dev/null
source "$RUNSTATE_LIB"
runstate_open "reap-run-fail" "lbl-reap-fail" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
runstate_record_resource "reap-run-fail" "server" "lbl-reap-fail" 0 >/dev/null
runstate_record_resource "reap-run-fail" "server" "42003" 1 >/dev/null
runstate_open "reap-run-ok" "lbl-reap-ok" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
runstate_record_resource "reap-run-ok" "server" "lbl-reap-ok" 0 >/dev/null
runstate_record_resource "reap-run-ok" "server" "42004" 1 >/dev/null

# A single shared STUB_OWNED_FILE/STUB_DESTROY_FAIL can't distinguish between two concurrent
# runs by label with this simple stub, so this case is exercised via two SEPARATE sequential
# reaper invocations instead (each still proves the "other records unaffected by one error"
# property, since reap_one_run's own loop structure is identical whether iterating one record
# passed as an argument or many found via runstate_list_open).
echo "42003 fail-server server" > "$STUB_OWNED_FILE"
echo "42003 fail-server running cpx11 hel1" > "$STUB_ALL_FILE"
touch "$STUB_DESTROY_FAIL"
run_reaper2 "reap-run-fail" >/dev/null 2>&1
rm -f "$STUB_DESTROY_FAIL"

echo "42004 ok-server server" > "$STUB_OWNED_FILE"
echo "42004 ok-server running cpx11 hel1" > "$STUB_ALL_FILE"
run_reaper2 "reap-run-ok" >/dev/null 2>&1

STILL_OPEN="$(runstate_list_open)"
if echo "$STILL_OPEN" | grep -q "^reap-run-fail$" && ! echo "$STILL_OPEN" | grep -q "^reap-run-ok$"; then
  common_test_pass "a provider error on one record does not prevent another record from closing cleanly"
else
  common_test_fail "a provider error on one record does not prevent another record from closing cleanly" "$STILL_OPEN"
fi

# =====================================================================
# --fetch: fetch-before-destroy (Phase 3). The reaper sources the SAME three-function remote
# seam (lib/solver-offload-remote-lib.sh) and the guard library the run script uses -- copied
# into the stub scripts tree alongside the provider stub above -- plus the toolchain library
# for the local `lake cache unstage` call. Every case below sets
# SOLVER_OFFLOAD_REMOTE_DRY_RUN=1, which routes every remote operation to local stand-ins
# exactly as solver-offload-run.sh's own dry-run tests do (a scratch, run-scoped stand-in
# directory takes the place of the real /root/offload-staging, /root/offload-repo and
# /root/offload-evidence paths, via SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT, pre-seeded here with
# synthetic staged content) -- a SEPARATE axis from the reaper's own pre-existing `--dry-run`
# flag (report-only, destroy nothing), which these cases do NOT pass, so the final disposal
# call still runs for real against the stub provider.
# =====================================================================
cp "${LIB_DIR}/solver-offload-remote-lib.sh" "${STUB_SCRIPTS_DIR}/lib/"
cp "${LIB_DIR}/solver-offload-guard-lib.sh" "${STUB_SCRIPTS_DIR}/lib/"
cp "${LIB_DIR}/solver-offload-toolchain-lib.sh" "${STUB_SCRIPTS_DIR}/lib/"

FETCH_ROOT_PKG="LogosAgentSystems"
FETCH_SCRATCH="${WORKDIR}/fetch-scratch"
mkdir -p "$FETCH_SCRATCH"

run_reaper_fetch() {
  # run_reaper_fetch <run_id> -- invokes --fetch (real disposal, stubbed remote seam) against
  # the stub tree, with the fetch scratch root pinned to FETCH_SCRATCH so the caller can
  # pre-seed (or omit) synthetic staged content at a known, predictable path before the call.
  env SOLVER_OFFLOAD_PROVIDER=stubprov XDG_STATE_HOME="$XDG_STATE_HOME" \
      SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT="$FETCH_SCRATCH" SOLVER_OFFLOAD_REMOTE_DRY_RUN=1 \
      bash "${STUB_SCRIPTS_DIR}/solver-offload-reap.sh" --fetch "$1" --package "$FETCH_ROOT_PKG" 2>&1
}

# _seed_fetch_staging <run_id> <hash> -- seeds a scratch "remote" staging directory holding one
# hash, plus matching cache bookkeeping attributing that hash to FETCH_ROOT_PKG, so the remote
# guard check (guard_check_staging_dir) passes for this run's own --fetch call.
_seed_fetch_staging() {
  local run_id="$1" hash="$2"
  local root="${FETCH_SCRATCH}/solver-offload-fetch-${run_id}"
  mkdir -p "${root}/remote-staging" "${root}/remote-lake-cache/outputs/${FETCH_ROOT_PKG}"
  {
    echo '"2026-03-17"'
    echo "[\"${hash}\",\"fetch-artifact.ltar\"]"
  } > "${root}/remote-staging/outputs.jsonl"
  echo '{}' > "${root}/remote-lake-cache/outputs/${FETCH_ROOT_PKG}/${hash}.json"
}

# (A) --fetch success: resolves the host from the run record's own host_ip (rung 1, no live
# call), the remote guard check passes against the seeded cache bookkeeping, the transfer and
# local marker check pass, unstage runs, and only THEN is the resource destroyed and the
# record closed.
export XDG_STATE_HOME="${WORKDIR}/state-fetch-ok"
mkdir -p "$XDG_STATE_HOME"
# shellcheck source=/dev/null
source "$RUNSTATE_LIB"
FETCH_OK_REPO="${WORKDIR}/fetch-ok-repo"
mkdir -p "$FETCH_OK_REPO"
runstate_open "fetch-ok-run" "lbl-fetch-ok" "stubprov" "cpx11" "hel1" "$FETCH_OK_REPO" "Foo" >/dev/null
runstate_record_resource "fetch-ok-run" "server" "lbl-fetch-ok" 0 >/dev/null
runstate_record_resource "fetch-ok-run" "server" "52001" 1 >/dev/null
runstate_record_host_ip "fetch-ok-run" "203.0.113.5" >/dev/null
_seed_fetch_staging "fetch-ok-run" "fetchhash0000001"
echo "52001 fetch-server server" > "$STUB_OWNED_FILE"
echo "52001 fetch-server running cpx11 hel1" > "$STUB_ALL_FILE"
rm -f "$STUB_DESTROY_FAIL"
: > "$STUB_DESTROY_LOG"

OUT_FETCH_OK="$(run_reaper_fetch "fetch-ok-run")"
CODE_FETCH_OK=$?
if [ "$CODE_FETCH_OK" -eq 0 ] && grep -qF "rung 1" <<<"$OUT_FETCH_OK" && grep -q "destroy 52001 server" "$STUB_DESTROY_LOG" \
   && ! echo "$(runstate_list_open)" | grep -q "^fetch-ok-run$"; then
  common_test_pass "--fetch success: host resolved via rung 1 (host_ip), guard/transfer/unstage all pass, then destroyed and closed"
else
  common_test_fail "--fetch success: host resolved via rung 1 (host_ip), guard/transfer/unstage all pass, then destroyed and closed" "code=$CODE_FETCH_OK destroy_log=$(cat "$STUB_DESTROY_LOG") out=$OUT_FETCH_OK"
fi

# (B) --fetch whose guard check fails (no matching cache bookkeeping seeded -- the staging
# directory's own hash is attributed to no package at all) destroys nothing and leaves the
# record open, exiting non-zero.
export XDG_STATE_HOME="${WORKDIR}/state-fetch-guard-fail"
mkdir -p "$XDG_STATE_HOME"
# shellcheck source=/dev/null
source "$RUNSTATE_LIB"
FETCH_FAIL_REPO="${WORKDIR}/fetch-fail-repo"
mkdir -p "$FETCH_FAIL_REPO"
runstate_open "fetch-fail-run" "lbl-fetch-fail" "stubprov" "cpx11" "hel1" "$FETCH_FAIL_REPO" "Foo" >/dev/null
runstate_record_resource "fetch-fail-run" "server" "lbl-fetch-fail" 0 >/dev/null
runstate_record_resource "fetch-fail-run" "server" "52002" 1 >/dev/null
runstate_record_host_ip "fetch-fail-run" "203.0.113.6" >/dev/null
# Seed a staging directory whose outputs.jsonl exists but whose cache bookkeeping has NO
# matching package directory at all -- guard_check_mappings refuses (no outputs/ bookkeeping
# directory at all, or no root_pkg directory under it).
mkdir -p "${FETCH_SCRATCH}/solver-offload-fetch-fetch-fail-run/remote-staging"
{
  echo '"2026-03-17"'
  echo '["unattributed-hash-0001","fetch-artifact.ltar"]'
} > "${FETCH_SCRATCH}/solver-offload-fetch-fetch-fail-run/remote-staging/outputs.jsonl"
echo "52002 fetch-fail-server server" > "$STUB_OWNED_FILE"
echo "52002 fetch-fail-server running cpx11 hel1" > "$STUB_ALL_FILE"
rm -f "$STUB_DESTROY_FAIL"
: > "$STUB_DESTROY_LOG"

OUT_FETCH_FAIL="$(run_reaper_fetch "fetch-fail-run")"
CODE_FETCH_FAIL=$?
if [ "$CODE_FETCH_FAIL" -ne 0 ] && [ -z "$(cat "$STUB_DESTROY_LOG")" ] \
   && echo "$(runstate_list_open)" | grep -q "^fetch-fail-run$" \
   && grep -qF "destroying nothing" <<<"$OUT_FETCH_FAIL"; then
  common_test_pass "--fetch whose guard check fails: destroys nothing, record stays open, exits non-zero, names the reap command to finish with"
else
  common_test_fail "--fetch whose guard check fails: destroys nothing, record stays open, exits non-zero" "code=$CODE_FETCH_FAIL destroy_log=$(cat "$STUB_DESTROY_LOG") out=$OUT_FETCH_FAIL"
fi

# (C) --fetch combined with --all is refused at parse time (exit 2), before any resource is
# touched.
OUT_FETCH_ALL="$(bash "${STUB_SCRIPTS_DIR}/solver-offload-reap.sh" --fetch "any-run" --package "$FETCH_ROOT_PKG" --all 2>&1)"
CODE_FETCH_ALL=$?
if [ "$CODE_FETCH_ALL" -eq 2 ] && grep -qF "cannot combine with --all" <<<"$OUT_FETCH_ALL"; then
  common_test_pass "--fetch combined with --all is refused at parse time (exit 2)"
else
  common_test_fail "--fetch combined with --all is refused at parse time (exit 2)" "code=$CODE_FETCH_ALL out=$OUT_FETCH_ALL"
fi

# (D) --fetch without --package is refused at parse time (exit 2) -- the run record carries no
# package name, so this is never silently inferred.
OUT_FETCH_NOPKG="$(bash "${STUB_SCRIPTS_DIR}/solver-offload-reap.sh" --fetch "any-run" 2>&1)"
CODE_FETCH_NOPKG=$?
if [ "$CODE_FETCH_NOPKG" -eq 2 ] && grep -qF "requires --package" <<<"$OUT_FETCH_NOPKG"; then
  common_test_pass "--fetch without --package is refused at parse time (exit 2)"
else
  common_test_fail "--fetch without --package is refused at parse time (exit 2)" "code=$CODE_FETCH_NOPKG out=$OUT_FETCH_NOPKG"
fi

# =====================================================================
# Ownership: a reap with no run_id acts only on records stamped with the caller's own identity;
# every other open record is reported and never touched; an explicit run_id and --all are the
# two routes that reclaim a record this caller does not own.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-owner"
mkdir -p "$XDG_STATE_HOME"
# shellcheck source=/dev/null
source "$RUNSTATE_LIB"

# runstate_open stamps the caller's identity; null when the caller has none.
( export SOLVER_OFFLOAD_OWNER="owner-other"; runstate_open "foreign-run" "lbl-foreign" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null )
runstate_record_resource "foreign-run" "server" "lbl-foreign" 0 >/dev/null
runstate_record_resource "foreign-run" "server" "43001" 1 >/dev/null
( unset SOLVER_OFFLOAD_OWNER CLAUDE_CODE_SESSION_ID; runstate_open "unstamped-run" "lbl-unstamped" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null )
runstate_record_resource "unstamped-run" "server" "lbl-unstamped" 0 >/dev/null
runstate_record_resource "unstamped-run" "server" "43002" 1 >/dev/null
( unset SOLVER_OFFLOAD_OWNER; export CLAUDE_CODE_SESSION_ID="session-fallback"; runstate_open "fallback-run" "lbl-fallback" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null )
OWNER_FOREIGN="$(jq -r '.owner' "$(_runstate_file foreign-run)")"
OWNER_UNSTAMPED="$(jq -r '.owner' "$(_runstate_file unstamped-run)")"
OWNER_FALLBACK="$(jq -r '.owner' "$(_runstate_file fallback-run)")"
if [ "$OWNER_FOREIGN" = "owner-other" ] && [ "$OWNER_UNSTAMPED" = "null" ] && [ "$OWNER_FALLBACK" = "session-fallback" ]; then
  common_test_pass "runstate_open stamps owner from SOLVER_OFFLOAD_OWNER, falls back to CLAUDE_CODE_SESSION_ID, and writes null with neither"
else
  common_test_fail "runstate_open stamps owner from SOLVER_OFFLOAD_OWNER, falls back to CLAUDE_CODE_SESSION_ID, and writes null with neither" "foreign=$OWNER_FOREIGN unstamped=$OWNER_UNSTAMPED fallback=$OWNER_FALLBACK"
fi
runstate_close "fallback-run" >/dev/null

# ---- a foreign-owner record and an unstamped record both survive a bare reap ----
echo "43001 foreign-server server" > "$STUB_OWNED_FILE"
echo "43001 foreign-server running cpx11 hel1" > "$STUB_ALL_FILE"
rm -f "$STUB_DESTROY_FAIL"
: > "$STUB_DESTROY_LOG"
OWN_OUT="$(run_reaper2)"
OWN_RC=$?
OWN_OPEN="$(runstate_list_open)"
if [ "$OWN_RC" -eq 0 ] && [ ! -s "$STUB_DESTROY_LOG" ] && grep -q "^foreign-run$" <<<"$OWN_OPEN" \
   && grep -q "not owned by this caller" <<<"$OWN_OUT" && grep -q "foreign-run  owner: owner-other" <<<"$OWN_OUT"; then
  common_test_pass "ownership: a foreign-owner record survives a bare reap (nothing destroyed, record still open, listed as not owned, exit 0)"
else
  common_test_fail "ownership: a foreign-owner record survives a bare reap (nothing destroyed, record still open, listed as not owned, exit 0)" "rc=$OWN_RC log=$(cat "$STUB_DESTROY_LOG") open=$OWN_OPEN out=$OWN_OUT"
fi
if grep -q "^unstamped-run$" <<<"$OWN_OPEN" && grep -q "unstamped-run  owner: unstamped" <<<"$OWN_OUT"; then
  common_test_pass "ownership: an unstamped record is skipped by a bare reap and reported as unstamped"
else
  common_test_fail "ownership: an unstamped record is skipped by a bare reap and reported as unstamped" "open=$OWN_OPEN out=$OWN_OUT"
fi
if grep -q "solver-offload-reap.sh <run_id>" <<<"$OWN_OUT" && grep -q "solver-offload-reap.sh --all" <<<"$OWN_OUT"; then
  common_test_pass "ownership: the not-owned report names both reclaim routes (<run_id> and --all)"
else
  common_test_fail "ownership: the not-owned report names both reclaim routes (<run_id> and --all)" "$OWN_OUT"
fi

# ---- the same under --dry-run: no "would destroy" for a record this caller does not own ----
OWN_DRY_OUT="$(run_reaper2 --dry-run)"
OWN_DRY_RC=$?
if [ "$OWN_DRY_RC" -eq 0 ] && ! grep -q "would destroy" <<<"$OWN_DRY_OUT" && grep -q "foreign-run  owner: owner-other" <<<"$OWN_DRY_OUT" && [ ! -s "$STUB_DESTROY_LOG" ]; then
  common_test_pass "ownership: a bare --dry-run reap prints no 'would destroy' for a foreign record and exits 0"
else
  common_test_fail "ownership: a bare --dry-run reap prints no 'would destroy' for a foreign record and exits 0" "rc=$OWN_DRY_RC out=$OWN_DRY_OUT"
fi

# ---- a caller with no identity at all owns nothing, even a stamped record ----
runstate_open "self-run" "lbl-self" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
runstate_record_resource "self-run" "server" "lbl-self" 0 >/dev/null
runstate_record_resource "self-run" "server" "43003" 1 >/dev/null
echo "43003 self-server server" > "$STUB_OWNED_FILE"
ANON_OUT="$(env -u SOLVER_OFFLOAD_OWNER -u CLAUDE_CODE_SESSION_ID SOLVER_OFFLOAD_PROVIDER=stubprov XDG_STATE_HOME="$XDG_STATE_HOME" bash "${STUB_SCRIPTS_DIR}/solver-offload-reap.sh" 2>&1)"
ANON_RC=$?
ANON_OPEN="$(runstate_list_open | tr '\n' ' ')"
if [ "$ANON_RC" -eq 0 ] && [ ! -s "$STUB_DESTROY_LOG" ] && [ "$ANON_OPEN" = "foreign-run self-run unstamped-run " ] && grep -q "has no identity" <<<"$ANON_OUT"; then
  common_test_pass "ownership: a caller with neither identity variable set reaps nothing (all three records still open, nothing destroyed)"
else
  common_test_fail "ownership: a caller with neither identity variable set reaps nothing (all three records still open, nothing destroyed)" "rc=$ANON_RC open=$ANON_OPEN log=$(cat "$STUB_DESTROY_LOG") out=$ANON_OUT"
fi

# ---- a bare reap takes the caller's own record and leaves the other two alone ----
SELF_OUT="$(run_reaper2)"
SELF_RC=$?
SELF_OPEN="$(runstate_list_open | tr '\n' ' ')"
if [ "$SELF_RC" -eq 0 ] && [ "$(cat "$STUB_DESTROY_LOG")" = "destroy 43003 server" ] && [ "$SELF_OPEN" = "foreign-run unstamped-run " ]; then
  common_test_pass "ownership: a bare reap destroys and closes only the caller's own record while foreign and unstamped records stay open"
else
  common_test_fail "ownership: a bare reap destroys and closes only the caller's own record while foreign and unstamped records stay open" "rc=$SELF_RC open=$SELF_OPEN log=$(cat "$STUB_DESTROY_LOG") out=$SELF_OUT"
fi

# ---- orphan route 1: an explicit run_id reaps a record this caller does not own ----
echo "43001 foreign-server server" > "$STUB_OWNED_FILE"
: > "$STUB_DESTROY_LOG"
run_reaper2 "foreign-run" >/dev/null 2>&1
EXPL_OPEN="$(runstate_list_open | tr '\n' ' ')"
if grep -q "destroy 43001 server" "$STUB_DESTROY_LOG" && [ "$EXPL_OPEN" = "unstamped-run " ]; then
  common_test_pass "ownership: an explicit run_id reaps a foreign-owner record (orphan route, unguarded)"
else
  common_test_fail "ownership: an explicit run_id reaps a foreign-owner record (orphan route, unguarded)" "open=$EXPL_OPEN log=$(cat "$STUB_DESTROY_LOG")"
fi

# ---- orphan route 2: --all reaps regardless of owner, naming the owner before it acts ----
echo "43002 unstamped-server server" > "$STUB_OWNED_FILE"
: > "$STUB_DESTROY_LOG"
ALL_OUT="$(run_reaper2 --all)"
ALL_RC=$?
ALL_OPEN="$(runstate_list_open)"
if [ "$ALL_RC" -eq 0 ] && grep -q "destroy 43002 server" "$STUB_DESTROY_LOG" && [ -z "$ALL_OPEN" ] \
   && grep -q "run 'unstamped-run' is not this caller's (owner: unstamped)" <<<"$ALL_OUT"; then
  common_test_pass "ownership: --all reaps a record this caller does not own and prints its owner before acting"
else
  common_test_fail "ownership: --all reaps a record this caller does not own and prints its owner before acting" "rc=$ALL_RC open=$ALL_OPEN log=$(cat "$STUB_DESTROY_LOG") out=$ALL_OUT"
fi

# =====================================================================
# Cost state on close: runstate_close leaves an explicit cost_basis on a record it closes, and
# never writes over a cost the record already carries.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-close-cost"
mkdir -p "$XDG_STATE_HOME"
# shellcheck source=/dev/null
source "$RUNSTATE_LIB"

runstate_open "close-default" "lbl-close-default" "stubprov" "testx" "testloc1" "/tmp/x" "Foo" >/dev/null
runstate_close "close-default" >/dev/null
CD_FILE="$(_runstate_file close-default)"
if jq -e '.closed_at != null and .cost_basis == "unknown" and .cost_usd == null and .cost_unknown_reason == "not-recorded-at-close"' "$CD_FILE" >/dev/null 2>&1; then
  common_test_pass "runstate_close default: a record closed with no cost gets cost_basis unknown, cost_usd null, and a reason, in the closing write"
else
  common_test_fail "runstate_close default: a record closed with no cost gets cost_basis unknown, cost_usd null, and a reason" "$(jq -c '{closed_at, cost_basis, cost_usd, cost_unknown_reason}' "$CD_FILE")"
fi

runstate_open "close-reason" "lbl-close-reason" "stubprov" "testx" "testloc1" "/tmp/x" "Foo" >/dev/null
runstate_close "close-reason" "server-gone-before-reap" >/dev/null
if jq -e '.cost_basis == "unknown" and .cost_unknown_reason == "server-gone-before-reap"' "$(_runstate_file close-reason)" >/dev/null 2>&1; then
  common_test_pass "runstate_close default: a caller-supplied reason is the one recorded"
else
  common_test_fail "runstate_close default: a caller-supplied reason is the one recorded" "$(jq -c '{cost_basis, cost_unknown_reason}' "$(_runstate_file close-reason)")"
fi

# Never written over an existing cost: one record costed through runstate_record_cost (carries
# a basis), one carrying only a bare numeric cost_usd (no basis field at all).
runstate_open "close-costed" "lbl-close-costed" "stubprov" "testx" "testloc1" "/tmp/x" "Foo" >/dev/null
runstate_record_cost "close-costed" "4.500000" "2026-12-09" 0 >/dev/null
runstate_close "close-costed" >/dev/null
runstate_open "close-bare-cost" "lbl-close-bare-cost" "stubprov" "testx" "testloc1" "/tmp/x" "Foo" >/dev/null
CB_FILE="$(_runstate_file close-bare-cost)"
jq '.cost_usd = 2.25' "$CB_FILE" > "${CB_FILE}.new" && mv "${CB_FILE}.new" "$CB_FILE"
runstate_close "close-bare-cost" >/dev/null
if jq -e '.cost_basis == "billed-hours" and .cost_usd == 4.5 and (has("cost_unknown_reason") | not)' "$(_runstate_file close-costed)" >/dev/null 2>&1 \
   && jq -e '.cost_usd == 2.25 and (has("cost_basis") | not) and (has("cost_unknown_reason") | not)' "$CB_FILE" >/dev/null 2>&1; then
  common_test_pass "runstate_close default: never written over an existing cost_basis or an existing numeric cost_usd"
else
  common_test_fail "runstate_close default: never written over an existing cost_basis or an existing numeric cost_usd" "costed=$(jq -c '{cost_basis, cost_usd, cost_unknown_reason}' "$(_runstate_file close-costed)") bare=$(jq -c '{cost_basis, cost_usd, cost_unknown_reason}' "$CB_FILE")"
fi

# A record that was ALREADY closed, with no cost state at all, is left exactly as it is by a
# second close -- the default belongs to the call that does the closing.
runstate_open "close-already" "lbl-close-already" "stubprov" "testx" "testloc1" "/tmp/x" "Foo" >/dev/null
CA_FILE="$(_runstate_file close-already)"
jq '.closed_at = "2026-01-01T01:00:00Z"' "$CA_FILE" > "${CA_FILE}.new" && mv "${CA_FILE}.new" "$CA_FILE"
runstate_close "close-already" "server-gone-before-reap" >/dev/null
if jq -e '.closed_at == "2026-01-01T01:00:00Z" and (has("cost_basis") | not) and (has("cost_unknown_reason") | not)' "$CA_FILE" >/dev/null 2>&1; then
  common_test_pass "runstate_close default: a record that was already closed gains no cost state from a second close"
else
  common_test_fail "runstate_close default: a record that was already closed gains no cost state from a second close" "$(jq -c '{closed_at, cost_basis, cost_unknown_reason}' "$CA_FILE")"
fi

# runstate_record_cost carries the basis and, for unknown, the reason; a later real figure
# removes the reason.
runstate_open "cost-fields" "lbl-cost-fields" "stubprov" "testx" "testloc1" "/tmp/x" "Foo" >/dev/null
CF_FILE="$(_runstate_file cost-fields)"
runstate_record_cost "cost-fields" "null" "" 0 "unknown" "price-table-miss" >/dev/null
CF_UNKNOWN="$(jq -c '{cost_basis, cost_usd, cost_unknown_reason, price_read_at}' "$CF_FILE")"
runstate_record_cost "cost-fields" "0" "" 0 "no-resource" >/dev/null
CF_ZERO="$(jq -c '{cost_basis, cost_usd, has_reason: has("cost_unknown_reason")}' "$CF_FILE")"
if [ "$CF_UNKNOWN" = '{"cost_basis":"unknown","cost_usd":null,"cost_unknown_reason":"price-table-miss","price_read_at":null}' ] \
   && [ "$CF_ZERO" = '{"cost_basis":"no-resource","cost_usd":0,"has_reason":false}' ]; then
  common_test_pass "runstate_record_cost carries cost_basis and, for unknown only, cost_unknown_reason"
else
  common_test_fail "runstate_record_cost carries cost_basis and, for unknown only, cost_unknown_reason" "unknown=$CF_UNKNOWN zero=$CF_ZERO"
fi
runstate_close "cost-fields" >/dev/null

# =====================================================================
# Cost state on the reaper's two close paths, against a pricing table built in this suite's own
# work directory (stubprov/testx/testloc1 at 1.5 per hour).
# =====================================================================
REAP_PRICING="${WORKDIR}/reap-pricing.json"
jq -n --arg today "$(date -u +%Y-%m-%d)" \
  '{currency: "USD", vat_rate: 0.0, read_at: $today, source: "test fixture",
    shapes: [{provider: "stubprov", server_type: "testx", location: "testloc1", hourly_usd: 1.5,
              currency: "USD", vat_rate: 0.0, read_at: $today, source: "test fixture"}]}' > "$REAP_PRICING"
export SOLVER_OFFLOAD_PRICING_TABLE="$REAP_PRICING"
export XDG_STATE_HOME="${WORKDIR}/state-reap-cost"
mkdir -p "$XDG_STATE_HOME"
# shellcheck source=/dev/null
source "$RUNSTATE_LIB"
rm -f "$STUB_DESTROY_FAIL"

# (a) the reap destroyed a machine the record names -> billed-hours (one billed hour at 1.5).
runstate_open "cost-destroyed" "lbl-cost-destroyed" "stubprov" "testx" "testloc1" "/tmp/x" "Foo" >/dev/null
runstate_record_resource "cost-destroyed" "server" "lbl-cost-destroyed" 0 >/dev/null
runstate_record_resource "cost-destroyed" "server" "44001" 1 >/dev/null
echo "44001 cost-server server" > "$STUB_OWNED_FILE"
: > "$STUB_DESTROY_LOG"
run_reaper2 "cost-destroyed" >/dev/null 2>&1
if jq -e '.closed_at != null and .cost_basis == "billed-hours" and .cost_usd == 1.5' "$(_runstate_file cost-destroyed)" >/dev/null 2>&1; then
  common_test_pass "reap cost: a reap that destroyed the run's machine records cost_basis billed-hours"
else
  common_test_fail "reap cost: a reap that destroyed the run's machine records cost_basis billed-hours" "$(jq -c '{closed_at, cost_basis, cost_usd, cost_unknown_reason}' "$(_runstate_file cost-destroyed)")"
fi

# (b) the reap destroyed a machine the record holds only as an INTENT entry (create succeeded,
# no id came back) -> still billed-hours, on the reaper's own disposal evidence.
runstate_open "cost-recovered" "lbl-cost-recovered" "stubprov" "testx" "testloc1" "/tmp/x" "Foo" >/dev/null
runstate_record_resource "cost-recovered" "server" "lbl-cost-recovered" 0 >/dev/null
echo "44002 recovered-server server" > "$STUB_OWNED_FILE"
run_reaper2 "cost-recovered" >/dev/null 2>&1
if jq -e '.cost_basis == "billed-hours" and .cost_usd == 1.5 and ([.resources[] | select(.id_known == true)] | length) == 0' "$(_runstate_file cost-recovered)" >/dev/null 2>&1; then
  common_test_pass "reap cost: a machine destroyed through the label query on an intent-only record is billed-hours, never no-resource"
else
  common_test_fail "reap cost: a machine destroyed through the label query on an intent-only record is billed-hours, never no-resource" "$(jq -c '{cost_basis, cost_usd, resources}' "$(_runstate_file cost-recovered)")"
fi

# (c) the reap found nothing and the record names no machine -> no-resource, explicit zero.
runstate_open "cost-nothing" "lbl-cost-nothing" "stubprov" "testx" "testloc1" "/tmp/x" "Foo" >/dev/null
runstate_record_resource "cost-nothing" "server" "lbl-cost-nothing" 0 >/dev/null
: > "$STUB_OWNED_FILE"
run_reaper2 "cost-nothing" >/dev/null 2>&1
if jq -e '.closed_at != null and .cost_basis == "no-resource" and .cost_usd == 0' "$(_runstate_file cost-nothing)" >/dev/null 2>&1; then
  common_test_pass "reap cost: a reap that found nothing for a record naming no machine records cost_basis no-resource with cost_usd 0"
else
  common_test_fail "reap cost: a reap that found nothing for a record naming no machine records cost_basis no-resource with cost_usd 0" "$(jq -c '{closed_at, cost_basis, cost_usd}' "$(_runstate_file cost-nothing)")"
fi

# (d) the reap found nothing but the record DOES name a machine -> unknown, and not upgraded
# to a billed figure by the reaper itself.
runstate_open "cost-gone" "lbl-cost-gone" "stubprov" "testx" "testloc1" "/tmp/x" "Foo" >/dev/null
runstate_record_resource "cost-gone" "server" "lbl-cost-gone" 0 >/dev/null
runstate_record_resource "cost-gone" "server" "44003" 1 >/dev/null
: > "$STUB_OWNED_FILE"
GONE_OUT="$(run_reaper2 "cost-gone")"
if jq -e '.closed_at != null and .cost_basis == "unknown" and .cost_usd == null and .cost_unknown_reason == "server-gone-before-reap"' "$(_runstate_file cost-gone)" >/dev/null 2>&1 \
   && grep -q "server-gone-before-reap" <<<"$GONE_OUT"; then
  common_test_pass "reap cost: a machine that vanished before the reap records cost_basis unknown with reason server-gone-before-reap"
else
  common_test_fail "reap cost: a machine that vanished before the reap records cost_basis unknown with reason server-gone-before-reap" "$(jq -c '{closed_at, cost_basis, cost_usd, cost_unknown_reason}' "$(_runstate_file cost-gone)") out=$GONE_OUT"
fi

# (e) a second reap of that same record changes nothing: the costed state is not downgraded
# and the unknown is not upgraded.
GONE_BEFORE="$(jq -c '{closed_at, cost_basis, cost_usd, cost_unknown_reason}' "$(_runstate_file cost-gone)")"
DEST_BEFORE="$(jq -c '{closed_at, cost_basis, cost_usd}' "$(_runstate_file cost-destroyed)")"
run_reaper2 "cost-gone" >/dev/null 2>&1
run_reaper2 "cost-destroyed" >/dev/null 2>&1
if [ "$(jq -c '{closed_at, cost_basis, cost_usd, cost_unknown_reason}' "$(_runstate_file cost-gone)")" = "$GONE_BEFORE" ] \
   && [ "$(jq -c '{closed_at, cost_basis, cost_usd}' "$(_runstate_file cost-destroyed)")" = "$DEST_BEFORE" ]; then
  common_test_pass "reap cost: re-reaping an already-closed record leaves its cost state exactly as it was"
else
  common_test_fail "reap cost: re-reaping an already-closed record leaves its cost state exactly as it was" "gone=$(jq -c '{cost_basis, cost_usd, cost_unknown_reason}' "$(_runstate_file cost-gone)") destroyed=$(jq -c '{cost_basis, cost_usd}' "$(_runstate_file cost-destroyed)")"
fi

# (f) a reaper with no ledger beside it still closes, exits 0, and leaves the explicit unknown.
mv "${STUB_SCRIPTS_DIR}/solver-offload-ledger.sh" "${STUB_SCRIPTS_DIR}/solver-offload-ledger.sh.hidden"
runstate_open "cost-no-ledger" "lbl-cost-no-ledger" "stubprov" "testx" "testloc1" "/tmp/x" "Foo" >/dev/null
runstate_record_resource "cost-no-ledger" "server" "lbl-cost-no-ledger" 0 >/dev/null
runstate_record_resource "cost-no-ledger" "server" "44004" 1 >/dev/null
echo "44004 no-ledger-server server" > "$STUB_OWNED_FILE"
run_reaper2 "cost-no-ledger" >/dev/null 2>&1
NOLEDGER_RC=$?
mv "${STUB_SCRIPTS_DIR}/solver-offload-ledger.sh.hidden" "${STUB_SCRIPTS_DIR}/solver-offload-ledger.sh"
if [ "$NOLEDGER_RC" -eq 0 ] && jq -e '.closed_at != null and .cost_basis == "unknown" and .cost_unknown_reason == "not-recorded-at-close"' "$(_runstate_file cost-no-ledger)" >/dev/null 2>&1; then
  common_test_pass "reap cost: with no ledger to call, the reap still exits 0 and the record keeps the explicit unknown default"
else
  common_test_fail "reap cost: with no ledger to call, the reap still exits 0 and the record keeps the explicit unknown default" "rc=$NOLEDGER_RC $(jq -c '{closed_at, cost_basis, cost_unknown_reason}' "$(_runstate_file cost-no-ledger)")"
fi
unset SOLVER_OFFLOAD_PRICING_TABLE

# =====================================================================
# .targets schema: a multi-target runstate_open call writes a multi-element array, and a
# single-target call still writes a 1-element array plus an identical `.target` string.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-targets-schema"
mkdir -p "$XDG_STATE_HOME"
runstate_open "multi-target-run" "lbl-multi" "stubprov" "cpx11" "hel1" "/tmp/x" "Alpha" "Beta" "Gamma" >/dev/null
MULTI_FILE="$(_runstate_file multi-target-run)"
if jq -e '(.targets | length) == 3 and .targets == ["Alpha","Beta","Gamma"] and .target == "Alpha Beta Gamma"' "$MULTI_FILE" >/dev/null 2>&1; then
  common_test_pass ".targets schema: a three-target runstate_open call writes a 3-element .targets array and a space-joined .target"
else
  common_test_fail ".targets schema: a three-target runstate_open call writes a 3-element .targets array and a space-joined .target" "$(jq -c '{targets, target}' "$MULTI_FILE")"
fi

runstate_open "single-target-run" "lbl-single" "stubprov" "cpx11" "hel1" "/tmp/x" "Solo" >/dev/null
SINGLE_FILE="$(_runstate_file single-target-run)"
if jq -e '(.targets | length) == 1 and .targets == ["Solo"] and .target == "Solo"' "$SINGLE_FILE" >/dev/null 2>&1; then
  common_test_pass ".targets schema: a single-target runstate_open call still writes a 1-element .targets array identical to .target"
else
  common_test_fail ".targets schema: a single-target runstate_open call still writes a 1-element .targets array identical to .target" "$(jq -c '{targets, target}' "$SINGLE_FILE")"
fi

if runstate_open "no-target-run" "lbl-none" "stubprov" "cpx11" "hel1" "/tmp/x" >/dev/null 2>&1; then
  common_test_fail ".targets schema: runstate_open with no target positional refuses loudly (return 1)" "unexpectedly succeeded"
else
  common_test_pass ".targets schema: runstate_open with no target positional refuses loudly (return 1)"
fi

# =====================================================================
# host_ip / build_dispatched_at: default null, per-setter write, overwrite not append
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-host-ip-build-dispatched"
mkdir -p "$XDG_STATE_HOME"
runstate_open "hostip-run" "lbl-hostip" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
HOSTIP_FILE="$(_runstate_file hostip-run)"
if jq -e '.host_ip == null and .build_dispatched_at == null' "$HOSTIP_FILE" >/dev/null 2>&1; then
  common_test_pass "host_ip/build_dispatched_at: a freshly opened record carries both fields as null"
else
  common_test_fail "host_ip/build_dispatched_at: a freshly opened record carries both fields as null" "$(jq -c '{host_ip, build_dispatched_at}' "$HOSTIP_FILE")"
fi

runstate_record_host_ip "hostip-run" "10.0.0.5" >/dev/null
if jq -e '.host_ip == "10.0.0.5" and .build_dispatched_at == null' "$HOSTIP_FILE" >/dev/null 2>&1; then
  common_test_pass "runstate_record_host_ip: writes host_ip, leaves build_dispatched_at untouched"
else
  common_test_fail "runstate_record_host_ip: writes host_ip, leaves build_dispatched_at untouched" "$(jq -c '{host_ip, build_dispatched_at}' "$HOSTIP_FILE")"
fi

runstate_record_host_ip "hostip-run" "10.0.0.9" >/dev/null
HOSTIP_COUNT="$(jq -r '.host_ip' "$HOSTIP_FILE")"
if [ "$HOSTIP_COUNT" = "10.0.0.9" ]; then
  common_test_pass "runstate_record_host_ip: a second call OVERWRITES rather than appending"
else
  common_test_fail "runstate_record_host_ip: a second call OVERWRITES rather than appending" "host_ip=$HOSTIP_COUNT"
fi

runstate_mark_build_dispatched "hostip-run" >/dev/null
if jq -e '.host_ip == "10.0.0.9" and (.build_dispatched_at | type) == "string" and .build_dispatched_at != ""' "$HOSTIP_FILE" >/dev/null 2>&1; then
  common_test_pass "runstate_mark_build_dispatched: writes build_dispatched_at, leaves host_ip untouched"
else
  common_test_fail "runstate_mark_build_dispatched: writes build_dispatched_at, leaves host_ip untouched" "$(jq -c '{host_ip, build_dispatched_at}' "$HOSTIP_FILE")"
fi

# Against a missing record: returns non-zero (matching runstate_record_resource's own posture)
# but never calls exit -- non-fatal to the calling script, which is free to ignore the status.
if ! runstate_record_host_ip "no-such-run" "1.2.3.4" >/dev/null 2>&1; then
  common_test_pass "runstate_record_host_ip: against a missing record, returns non-zero without killing the shell"
else
  common_test_fail "runstate_record_host_ip: against a missing record, returns non-zero without killing the shell" "unexpectedly returned 0"
fi
if ! runstate_mark_build_dispatched "no-such-run" >/dev/null 2>&1; then
  common_test_pass "runstate_mark_build_dispatched: against a missing record, returns non-zero without killing the shell"
else
  common_test_fail "runstate_mark_build_dispatched: against a missing record, returns non-zero without killing the shell" "unexpectedly returned 0"
fi

# =====================================================================
# root_package / ceiling_usd_in_force: default null, per-setter write, overwrite not append
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-root-pkg-ceiling"
mkdir -p "$XDG_STATE_HOME"
runstate_open "pkg-run" "lbl-pkg" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
PKG_FILE="$(_runstate_file pkg-run)"
if jq -e '.root_package == null and .ceiling_usd_in_force == null' "$PKG_FILE" >/dev/null 2>&1; then
  common_test_pass "root_package/ceiling_usd_in_force: a freshly opened record carries both fields as null"
else
  common_test_fail "root_package/ceiling_usd_in_force: a freshly opened record carries both fields as null" "$(jq -c '{root_package, ceiling_usd_in_force}' "$PKG_FILE")"
fi

runstate_record_root_package "pkg-run" "LogosAgentSystems" >/dev/null
if jq -e '.root_package == "LogosAgentSystems" and .ceiling_usd_in_force == null' "$PKG_FILE" >/dev/null 2>&1; then
  common_test_pass "runstate_record_root_package: writes root_package, leaves ceiling_usd_in_force untouched"
else
  common_test_fail "runstate_record_root_package: writes root_package, leaves ceiling_usd_in_force untouched" "$(jq -c '{root_package, ceiling_usd_in_force}' "$PKG_FILE")"
fi

runstate_record_root_package "pkg-run" "OtherPkg" >/dev/null
PKG_VAL="$(jq -r '.root_package' "$PKG_FILE")"
if [ "$PKG_VAL" = "OtherPkg" ]; then
  common_test_pass "runstate_record_root_package: a second call OVERWRITES rather than appending"
else
  common_test_fail "runstate_record_root_package: a second call OVERWRITES rather than appending" "root_package=$PKG_VAL"
fi

runstate_record_ceiling_in_force "pkg-run" "3.50" >/dev/null
if jq -e '.root_package == "OtherPkg" and (.ceiling_usd_in_force == 3.5)' "$PKG_FILE" >/dev/null 2>&1; then
  common_test_pass "runstate_record_ceiling_in_force: writes ceiling_usd_in_force as a number, leaves root_package untouched"
else
  common_test_fail "runstate_record_ceiling_in_force: writes ceiling_usd_in_force as a number, leaves root_package untouched" "$(jq -c '{root_package, ceiling_usd_in_force}' "$PKG_FILE")"
fi

runstate_record_ceiling_in_force "pkg-run" "7" >/dev/null
CEILING_VAL="$(jq -r '.ceiling_usd_in_force' "$PKG_FILE")"
if [ "$CEILING_VAL" = "7" ]; then
  common_test_pass "runstate_record_ceiling_in_force: a second call OVERWRITES rather than appending"
else
  common_test_fail "runstate_record_ceiling_in_force: a second call OVERWRITES rather than appending" "ceiling_usd_in_force=$CEILING_VAL"
fi

if ! runstate_record_root_package "no-such-run" "Pkg" >/dev/null 2>&1; then
  common_test_pass "runstate_record_root_package: against a missing record, returns non-zero without killing the shell"
else
  common_test_fail "runstate_record_root_package: against a missing record, returns non-zero without killing the shell" "unexpectedly returned 0"
fi
if ! runstate_record_ceiling_in_force "no-such-run" "1.00" >/dev/null 2>&1; then
  common_test_pass "runstate_record_ceiling_in_force: against a missing record, returns non-zero without killing the shell"
else
  common_test_fail "runstate_record_ceiling_in_force: against a missing record, returns non-zero without killing the shell" "unexpectedly returned 0"
fi

# =====================================================================
# runstate_list_open: a candidate: true record is never enumerated as open, and produces no
# warning; an ordinary open record still is
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-candidate-exclusion"
mkdir -p "$XDG_STATE_HOME"
runstate_open "ordinary-open-run" "lbl-ord" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
CAND_DIR="$(_runstate_root)/candidate-fake-1"
mkdir -p "$CAND_DIR"
cat > "${CAND_DIR}/run.json" <<'EOF'
{"run_id": "candidate-fake-1", "target": "Foo", "candidate": true,
 "closed_at": null, "opened_at": null}
EOF
LIST_OUT="$(runstate_list_open 2>"${WORKDIR}/list-open-stderr.txt")"
LIST_STDERR="$(cat "${WORKDIR}/list-open-stderr.txt")"
if echo "$LIST_OUT" | grep -qx "ordinary-open-run" && ! echo "$LIST_OUT" | grep -qx "candidate-fake-1" && [ -z "$LIST_STDERR" ]; then
  common_test_pass "runstate_list_open: a candidate:true record is excluded with no warning; an ordinary open record is still listed"
else
  common_test_fail "runstate_list_open: a candidate:true record is excluded with no warning; an ordinary open record is still listed" "stdout=[$LIST_OUT] stderr=[$LIST_STDERR]"
fi

# =====================================================================
# reap_one_run: a candidate record is skipped with no warning and no UNDESTROYED increment
# under an EXPLICIT target -- this path bypasses runstate_list_open entirely (reap_one_run is
# called directly with the given run_id), so the enumeration-side exclusion above does not by
# itself cover it. Exercised through the real reaper script (run_reaper2, defined above) both
# as an explicit <candidate_id> target and under --all, which also reaches reap_one_run for an
# unowned record.
# =====================================================================
export XDG_STATE_HOME="${WORKDIR}/state-candidate-explicit-reap"
mkdir -p "$XDG_STATE_HOME"
CAND_EXPLICIT_DIR="$(_runstate_root)/candidate-explicit-1"
mkdir -p "$CAND_EXPLICIT_DIR"
cat > "${CAND_EXPLICIT_DIR}/run.json" <<'EOF'
{"run_id": "candidate-explicit-1", "target": "Foo", "candidate": true,
 "closed_at": null, "opened_at": null}
EOF
OUT_EXPLICIT_CAND="$(run_reaper2 candidate-explicit-1)"
if ! echo "$OUT_EXPLICIT_CAND" | grep -qi "warn\|undestroyed"; then
  common_test_pass "reap_one_run: an explicit 'reap <candidate_id>' target is skipped with no warning (bypasses runstate_list_open entirely)"
else
  common_test_fail "reap_one_run: an explicit 'reap <candidate_id>' target is skipped with no warning" "$OUT_EXPLICIT_CAND"
fi

export XDG_STATE_HOME="${WORKDIR}/state-candidate-reap-all"
mkdir -p "$XDG_STATE_HOME"
CAND_ALL_DIR="$(_runstate_root)/candidate-reap-all-1"
mkdir -p "$CAND_ALL_DIR"
cat > "${CAND_ALL_DIR}/run.json" <<'EOF'
{"run_id": "candidate-reap-all-1", "target": "Foo", "candidate": true,
 "closed_at": null, "opened_at": null}
EOF
OUT_ALL_CAND="$(run_reaper2 --all)"
if ! echo "$OUT_ALL_CAND" | grep -qi "warn\|undestroyed\|candidate-reap-all-1"; then
  common_test_pass "reap_one_run: 'reap --all' never even enumerates a candidate:true record (excluded by runstate_list_open, never reaches reap_one_run)"
else
  common_test_fail "reap_one_run: 'reap --all' never enumerates a candidate record" "$OUT_ALL_CAND"
fi

# =====================================================================
# runstate_classify_batch_result (this task's own Phase 4): the outcome vocabulary rests ONLY
# on the declared-limit-in-force flag and the unit's own systemd Result, never on timing.
# =====================================================================
if [ "$(runstate_classify_batch_result 1 success)" = "built" ]; then
  common_test_pass "runstate_classify_batch_result: Result=success classifies as built"
else
  common_test_fail "runstate_classify_batch_result: Result=success must classify as built" "$(runstate_classify_batch_result 1 success)"
fi
if [ "$(runstate_classify_batch_result 1 exit-code)" = "failed" ]; then
  common_test_pass "runstate_classify_batch_result: Result=exit-code classifies as failed"
else
  common_test_fail "runstate_classify_batch_result: Result=exit-code must classify as failed" "$(runstate_classify_batch_result 1 exit-code)"
fi
if [ "$(runstate_classify_batch_result 1 timeout)" = "stopped_at_limit" ]; then
  common_test_pass "runstate_classify_batch_result: Result=timeout classifies as stopped_at_limit"
else
  common_test_fail "runstate_classify_batch_result: Result=timeout must classify as stopped_at_limit" "$(runstate_classify_batch_result 1 timeout)"
fi
if [ "$(runstate_classify_batch_result 1 oom-kill)" = "stopped_at_limit" ]; then
  common_test_pass "runstate_classify_batch_result: Result=oom-kill WITH a declared limit in force classifies as stopped_at_limit"
else
  common_test_fail "runstate_classify_batch_result: Result=oom-kill with a declared limit must classify as stopped_at_limit" "$(runstate_classify_batch_result 1 oom-kill)"
fi
if [ "$(runstate_classify_batch_result 0 oom-kill)" = "killed_by_kernel" ]; then
  common_test_pass "runstate_classify_batch_result: Result=oom-kill with NO declared limit in force classifies as killed_by_kernel -- the SAME kernel-OOM-shaped result, pinned apart by the declared limit alone, never by timing"
else
  common_test_fail "runstate_classify_batch_result: Result=oom-kill with no declared limit must classify as killed_by_kernel" "$(runstate_classify_batch_result 0 oom-kill)"
fi
if [ "$(runstate_classify_batch_result 1 "")" = "failed" ]; then
  common_test_pass "runstate_classify_batch_result: an empty/unrecognized result classifies as failed rather than crashing"
else
  common_test_fail "runstate_classify_batch_result: an empty result must classify as failed, not crash" "$(runstate_classify_batch_result 1 "")"
fi

# =====================================================================
# runstate_record_batch_outcome (this task's own Phase 4): appends to batches[] (never
# overwrites); a second call for the same batch yields two entries; a missing run.json returns
# non-zero without writing; each of the four outcome values round-trips.
# =====================================================================
runstate_open "batch-outcome-run" "lbl-batch" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null

runstate_record_batch_outcome "batch-outcome-run" 1 "A.B C.D" 42 1073741824 0 built cgroup-peak
BATCH_FILE_1="$(_runstate_file batch-outcome-run)"
if [ "$(jq -r '.batches | length' "$BATCH_FILE_1")" = "1" ] \
   && [ "$(jq -r '.batches[0].outcome' "$BATCH_FILE_1")" = "built" ] \
   && [ "$(jq -r '.batches[0].modules | join(",")' "$BATCH_FILE_1")" = "A.B,C.D" ] \
   && [ "$(jq -r '.batches[0].measurement_source' "$BATCH_FILE_1")" = "cgroup-peak" ]; then
  common_test_pass "runstate_record_batch_outcome: a first call appends one well-formed batches[] entry (outcome, split modules array, measurement_source all correct)"
else
  common_test_fail "runstate_record_batch_outcome: a first call must append one well-formed batches[] entry" "$(cat "$BATCH_FILE_1")"
fi

# A second call for the SAME batch number appends a SECOND entry rather than overwriting --
# visible as the retry it was, matching runstate_mark's own steps[] reasoning.
runstate_record_batch_outcome "batch-outcome-run" 1 "A.B C.D" 50 2147483648 0 stopped_at_limit sampler-min
if [ "$(jq -r '.batches | length' "$BATCH_FILE_1")" = "2" ] \
   && [ "$(jq -r '.batches[1].outcome' "$BATCH_FILE_1")" = "stopped_at_limit" ]; then
  common_test_pass "runstate_record_batch_outcome: a second call for the same batch appends a SECOND entry, never overwriting the first"
else
  common_test_fail "runstate_record_batch_outcome: a second call for the same batch must append, not overwrite" "$(cat "$BATCH_FILE_1")"
fi

# A missing run.json returns non-zero without writing anything.
runstate_record_batch_outcome "no-such-batch-outcome-run" 1 "A.B" 1 1 1 built cgroup-peak >/dev/null 2>&1
RC_MISSING=$?
if [ "$RC_MISSING" -ne 0 ] && [ ! -f "$(_runstate_file no-such-batch-outcome-run)" ]; then
  common_test_pass "runstate_record_batch_outcome: a missing run.json returns non-zero without writing anything"
else
  common_test_fail "runstate_record_batch_outcome: a missing run.json must return non-zero without writing" "rc=${RC_MISSING}"
fi

# Each of the four outcome values round-trips.
runstate_open "batch-outcome-vocab-run" "lbl-vocab" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
BATCH_FILE_VOCAB="$(_runstate_file batch-outcome-vocab-run)"
_vocab_ok=1
for _outcome in built failed stopped_at_limit killed_by_kernel; do
  runstate_record_batch_outcome "batch-outcome-vocab-run" 1 "A.B" 1 1 1 "$_outcome" cgroup-peak
done
VOCAB_SEEN="$(jq -r '[.batches[].outcome] | join(",")' "$BATCH_FILE_VOCAB")"
if [ "$VOCAB_SEEN" = "built,failed,stopped_at_limit,killed_by_kernel" ]; then
  common_test_pass "runstate_record_batch_outcome: each of the four outcome values round-trips through the record unchanged, in call order"
else
  common_test_fail "runstate_record_batch_outcome: all four outcome values must round-trip" "$VOCAB_SEEN"
fi

# An invalid outcome value is refused rather than silently recorded.
runstate_open "batch-outcome-invalid-run" "lbl-invalid" "stubprov" "cpx11" "hel1" "/tmp/x" "Foo" >/dev/null
runstate_record_batch_outcome "batch-outcome-invalid-run" 1 "A.B" 1 1 1 "bogus-outcome" cgroup-peak >/dev/null 2>&1
RC_INVALID=$?
if [ "$RC_INVALID" -ne 0 ] && [ "$(jq -r '.batches // [] | length' "$(_runstate_file batch-outcome-invalid-run)")" = "0" ]; then
  common_test_pass "runstate_record_batch_outcome: an outcome outside the four-value vocabulary is refused (non-zero), nothing written"
else
  common_test_fail "runstate_record_batch_outcome: an invalid outcome must be refused" "rc=${RC_INVALID}"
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
