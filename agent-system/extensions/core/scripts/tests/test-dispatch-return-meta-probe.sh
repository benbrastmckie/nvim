#!/usr/bin/env bash
# test-dispatch-return-meta-probe.sh - Fixture-driven suite proving dispatch-return-meta-probe.sh
# classifies every one of its five resolution values correctly and fails closed on every
# ambiguity, with no contact with the real specs/ tree.
#
# Structural model: test-dispatch-strand-probe.sh's isolated mktemp -d sandbox (deploy-root-
# guard.sh's ".claude/scripts/, two levels under root" shape, real sibling scripts copied in),
# combined with the explicit, mode-selectable subject-resolution pair
# (common_test_resolve_subject / common_test_declare_subject, lib/common.sh) for the ONE
# subject-under-test this suite exercises, in deploy-tree-first mode -- gate 27
# (lint-subject-resolution-declaration.sh) refuses an undeclared or silently-ordered resolution.
#
# Covers all five `resolution` values (resolved, not_terminal, seq_stale, absent, unknown) plus
# the two exit-2 usage-error paths (missing --dispatch-seq, invalid <task_number>).
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
SRC_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

PROBE_SUBJECT="$(common_test_resolve_subject "dispatch-return-meta-probe.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/dispatch-return-meta-probe.sh" \
  "$SRC_DIR/dispatch-return-meta-probe.sh")" || exit 2
common_test_declare_subject "$PROBE_SUBJECT"

PASSED=0
FAILED=0

REQUIRED_LIBS=(dispatch-return-meta-probe.sh deploy-root-guard.sh lib/common.sh \
  lib/task-lookup-lib.sh lib/return-meta-status-vocabulary.sh lib/file-scope-overlap.sh)
for req in "${REQUIRED_LIBS[@]}"; do
  if [ ! -f "$SRC_DIR/$req" ]; then
    echo "ERROR: expected $req alongside this suite's sibling scripts dir ($SRC_DIR)" >&2
    exit 2
  fi
done

TMPROOT="$(mktemp -d "${TMPDIR:-/tmp}/dispatch-return-meta-probe-test.XXXXXX")"
cleanup() { [ -n "${TMPROOT:-}" ] && [ -d "$TMPROOT" ] && rm -rf "$TMPROOT"; }
trap cleanup EXIT

mkdir -p "$TMPROOT/.claude/scripts/lib"
mkdir -p "$TMPROOT/specs"
for f in "${REQUIRED_LIBS[@]}"; do
  mkdir -p "$TMPROOT/.claude/scripts/$(dirname "$f")"
  cp "$SRC_DIR/$f" "$TMPROOT/.claude/scripts/$f"
done
chmod +x "$TMPROOT/.claude/scripts/dispatch-return-meta-probe.sh"

PROBE="$TMPROOT/.claude/scripts/dispatch-return-meta-probe.sh"

common_test_info "Fixture built at $TMPROOT"

TASK_DIR="$TMPROOT/specs/950_return_meta_probe_case"
mkdir -p "$TASK_DIR"

write_return_meta() {
  # write_return_meta <status_json_value_or_empty> <dispatch_seq_json_value_or_empty>
  local status_val="$1" seq_val="$2"
  jq -n --arg status "$status_val" --arg seq "$seq_val" \
    '{}
     + (if $status == "" then {} else {status: $status} end)
     + (if $seq == "" then {} else {dispatch_seq: ($seq | tonumber)} end)' \
    > "$TASK_DIR/.return-meta.json"
}

# ═══════════════════════════════════════════════════════════════════════
# Case 1: resolved -- terminal status ("implemented") at the expected dispatch_seq.
# ═══════════════════════════════════════════════════════════════════════
common_test_info "=== Case 1: terminal status at expected seq -> resolution=resolved ==="
write_return_meta "implemented" "7"
out1=$("$PROBE" 950 --dispatch-seq 7 --task-dir "$TASK_DIR" --repo-root "$TMPROOT" 2>&1); rc1=$?
if [ "$rc1" -eq 0 ] && echo "$out1" | jq -e '.resolution == "resolved"' >/dev/null 2>&1; then
  common_test_pass "(1a) terminal status at expected seq resolves"
else
  common_test_fail "(1a) expected exit 0 and resolution=resolved, got rc=$rc1: $out1"
fi
if echo "$out1" | jq -e '.evidence | index("terminal_status_at_expected_seq") != null' >/dev/null 2>&1; then
  common_test_pass "(1b) evidence names terminal_status_at_expected_seq"
else
  common_test_fail "(1b) expected terminal_status_at_expected_seq in evidence, got: $out1"
fi

# ═══════════════════════════════════════════════════════════════════════
# Case 2: not_terminal -- "in_progress" at the expected seq. "in_progress" IS a canonical
# vocabulary member but must never be treated as terminal here.
# ═══════════════════════════════════════════════════════════════════════
common_test_info "=== Case 2: in_progress at expected seq -> resolution=not_terminal ==="
write_return_meta "in_progress" "7"
out2=$("$PROBE" 950 --dispatch-seq 7 --task-dir "$TASK_DIR" --repo-root "$TMPROOT" 2>&1); rc2=$?
if [ "$rc2" -eq 0 ] && echo "$out2" | jq -e '.resolution == "not_terminal"' >/dev/null 2>&1; then
  common_test_pass "(2) in_progress at expected seq classifies not_terminal, never resolved"
else
  common_test_fail "(2) expected exit 0 and resolution=not_terminal, got rc=$rc2: $out2"
fi

# ═══════════════════════════════════════════════════════════════════════
# Case 3: seq_stale -- file present, dispatch_seq does not match the expected value.
# ═══════════════════════════════════════════════════════════════════════
common_test_info "=== Case 3: dispatch_seq mismatch -> resolution=seq_stale ==="
write_return_meta "implemented" "6"
out3=$("$PROBE" 950 --dispatch-seq 7 --task-dir "$TASK_DIR" --repo-root "$TMPROOT" 2>&1); rc3=$?
if [ "$rc3" -eq 0 ] && echo "$out3" | jq -e '.resolution == "seq_stale"' >/dev/null 2>&1; then
  common_test_pass "(3) dispatch_seq mismatch classifies seq_stale"
else
  common_test_fail "(3) expected exit 0 and resolution=seq_stale, got rc=$rc3: $out3"
fi

# ═══════════════════════════════════════════════════════════════════════
# Case 4: absent -- no .return-meta.json file exists at all.
# ═══════════════════════════════════════════════════════════════════════
common_test_info "=== Case 4: no .return-meta.json -> resolution=absent ==="
rm -f "$TASK_DIR/.return-meta.json"
out4=$("$PROBE" 950 --dispatch-seq 7 --task-dir "$TASK_DIR" --repo-root "$TMPROOT" 2>&1); rc4=$?
if [ "$rc4" -eq 0 ] && echo "$out4" | jq -e '.resolution == "absent"' >/dev/null 2>&1; then
  common_test_pass "(4) missing .return-meta.json classifies absent"
else
  common_test_fail "(4) expected exit 0 and resolution=absent, got rc=$rc4: $out4"
fi

# ═══════════════════════════════════════════════════════════════════════
# Case 5: unknown (several sub-paths, all fail-closed, never resolved) --
#   (a) unresolvable task directory entirely
#   (b) unparseable JSON
#   (c) dispatch_seq field missing
#   (d) status field missing
#   (e) a status value the shared vocabulary does not recognize (the forbidden "completed")
# ═══════════════════════════════════════════════════════════════════════
common_test_info "=== Case 5: fail-closed unknown paths -- never resolved ==="
echo '{"next_project_number":1000,"active_projects":[]}' > "$TMPROOT/specs/state.json"
out5a=$("$PROBE" 951 --dispatch-seq 1 --repo-root "$TMPROOT" 2>&1); rc5a=$?
if [ "$rc5a" -eq 0 ] && echo "$out5a" | jq -e '.resolution == "unknown"' >/dev/null 2>&1; then
  common_test_pass "(5a) unresolvable task directory classifies unknown"
else
  common_test_fail "(5a) expected exit 0 and resolution=unknown, got rc=$rc5a: $out5a"
fi

echo 'not valid json{{{' > "$TASK_DIR/.return-meta.json"
out5b=$("$PROBE" 950 --dispatch-seq 7 --task-dir "$TASK_DIR" --repo-root "$TMPROOT" 2>&1); rc5b=$?
if [ "$rc5b" -eq 0 ] && echo "$out5b" | jq -e '.resolution == "unknown"' >/dev/null 2>&1; then
  common_test_pass "(5b) unparseable .return-meta.json classifies unknown"
else
  common_test_fail "(5b) expected exit 0 and resolution=unknown, got rc=$rc5b: $out5b"
fi

write_return_meta "implemented" ""
out5c=$("$PROBE" 950 --dispatch-seq 7 --task-dir "$TASK_DIR" --repo-root "$TMPROOT" 2>&1); rc5c=$?
if [ "$rc5c" -eq 0 ] && echo "$out5c" | jq -e '.resolution == "unknown"' >/dev/null 2>&1; then
  common_test_pass "(5c) missing dispatch_seq field classifies unknown"
else
  common_test_fail "(5c) expected exit 0 and resolution=unknown, got rc=$rc5c: $out5c"
fi

write_return_meta "" "7"
out5d=$("$PROBE" 950 --dispatch-seq 7 --task-dir "$TASK_DIR" --repo-root "$TMPROOT" 2>&1); rc5d=$?
if [ "$rc5d" -eq 0 ] && echo "$out5d" | jq -e '.resolution == "unknown"' >/dev/null 2>&1; then
  common_test_pass "(5d) missing status field classifies unknown"
else
  common_test_fail "(5d) expected exit 0 and resolution=unknown, got rc=$rc5d: $out5d"
fi

write_return_meta "completed" "7"
out5e=$("$PROBE" 950 --dispatch-seq 7 --task-dir "$TASK_DIR" --repo-root "$TMPROOT" 2>&1); rc5e=$?
if [ "$rc5e" -eq 0 ] && echo "$out5e" | jq -e '.resolution == "unknown"' >/dev/null 2>&1; then
  common_test_pass "(5e) the forbidden 'completed' status value classifies unknown, never resolved"
else
  common_test_fail "(5e) expected exit 0 and resolution=unknown, got rc=$rc5e: $out5e"
fi

# ═══════════════════════════════════════════════════════════════════════
# Case 6: usage errors -- exit 2, never a silent fallback.
# ═══════════════════════════════════════════════════════════════════════
common_test_info "=== Case 6: usage errors -> exit 2 ==="
write_return_meta "implemented" "7"
out6a=$("$PROBE" 950 --task-dir "$TASK_DIR" --repo-root "$TMPROOT" 2>&1); rc6a=$?
if [ "$rc6a" -eq 2 ]; then
  common_test_pass "(6a) missing --dispatch-seq exits 2"
else
  common_test_fail "(6a) expected exit 2 for missing --dispatch-seq, got rc=$rc6a: $out6a"
fi

out6b=$("$PROBE" abc --dispatch-seq 7 --task-dir "$TASK_DIR" --repo-root "$TMPROOT" 2>&1); rc6b=$?
if [ "$rc6b" -eq 2 ]; then
  common_test_pass "(6b) invalid <task_number> exits 2"
else
  common_test_fail "(6b) expected exit 2 for an invalid <task_number>, got rc=$rc6b: $out6b"
fi

# ═══════════════════════════════════════════════════════════════════════
# Case 7: no side effects -- a before/after find-based manifest of the whole fixture root is
# byte-identical across a full run (the probe is read-only).
# ═══════════════════════════════════════════════════════════════════════
common_test_info "=== Case 7: no side effects -- probe writes nothing ==="
write_return_meta "implemented" "7"
manifest_before="$(find "$TMPROOT" -type f -printf '%p %s\n' 2>/dev/null | sort)"
"$PROBE" 950 --dispatch-seq 7 --task-dir "$TASK_DIR" --repo-root "$TMPROOT" >/dev/null 2>&1
"$PROBE" 950 --dispatch-seq 99 --task-dir "$TASK_DIR" --repo-root "$TMPROOT" >/dev/null 2>&1
"$PROBE" 951 --dispatch-seq 1 --repo-root "$TMPROOT" >/dev/null 2>&1
manifest_after="$(find "$TMPROOT" -type f -printf '%p %s\n' 2>/dev/null | sort)"
if [ "$manifest_before" = "$manifest_after" ]; then
  common_test_pass "(7) fixture-root file manifest byte-identical before/after three probe runs"
else
  common_test_fail "(7) fixture root changed across probe runs -- the probe is documented read-only"
  diff <(echo "$manifest_before") <(echo "$manifest_after") || true
fi

# ═══════════════════════════════════════════════════════════════════════
echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"
[ "$FAILED" -eq 0 ] && exit 0 || exit 1
