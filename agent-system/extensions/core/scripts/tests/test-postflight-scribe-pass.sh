#!/usr/bin/env bash
# test-postflight-scribe-pass.sh - Regression suite for postflight-scribe-pass.sh: the
# mechanical pre-check that matches a completing task's own modified_files against
# scripts/lib/doc-layers-lib.sh's registry and queues (never dispatches) a scribe-pass
# obligation.
#
# Structural model: scripts/tests/test-run-task-observers.sh (set -uo pipefail,
# common_test_pass/fail/info, PASSED/FAILED counters, isolated scratch sandbox under
# <scratch>/.claude/scripts/, never touching the live repo's own specs/ or .claude/).
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.

# task-ref-ok:begin inline, category 3: command-usage examples -- the script under test's own
# --task flag takes a concrete integer project/task number, used literally throughout this
# suite's invocations and scratch fixtures (specs/001_demo_task/, --task 1, etc.).
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

SCRIPT_UNDER_TEST="$(common_test_resolve_subject "postflight-scribe-pass.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/postflight-scribe-pass.sh" \
  "$SCRIPT_DIR/../postflight-scribe-pass.sh")" || exit 2
common_test_declare_subject "$SCRIPT_UNDER_TEST"
COMMON_SCRIPT="$(common_test_resolve_subject "lib/common.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/common.sh" \
  "$SCRIPT_DIR/../lib/common.sh")" || exit 2
common_test_declare_subject "$COMMON_SCRIPT"
DOC_LAYERS_SCRIPT="$(common_test_resolve_subject "lib/doc-layers-lib.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/doc-layers-lib.sh" \
  "$SCRIPT_DIR/../lib/doc-layers-lib.sh")" || exit 2
common_test_declare_subject "$DOC_LAYERS_SCRIPT"
GUARD_SCRIPT="$(common_test_resolve_subject "deploy-root-guard.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/deploy-root-guard.sh" \
  "$SCRIPT_DIR/../deploy-root-guard.sh")" || exit 2
common_test_declare_subject "$GUARD_SCRIPT"
ISSUE_RECORD_SCRIPT="$(common_test_resolve_subject "issue-record.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/issue-record.sh" \
  "$SCRIPT_DIR/../issue-record.sh")" || exit 2
common_test_declare_subject "$ISSUE_RECORD_SCRIPT"
TASK_LOOKUP_SCRIPT="$(common_test_resolve_subject "lib/task-lookup-lib.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/task-lookup-lib.sh" \
  "$SCRIPT_DIR/../lib/task-lookup-lib.sh")" || exit 2
common_test_declare_subject "$TASK_LOOKUP_SCRIPT"

PASSED=0
FAILED=0

TOP_WORKDIR="$(mktemp -d)"
cleanup() { [ -n "${TOP_WORKDIR:-}" ] && [ -d "$TOP_WORKDIR" ] && rm -rf "$TOP_WORKDIR"; }
trap cleanup EXIT

# build_scratch -- isolated <scratch>/.claude/scripts/{...} + <scratch>/specs/001_demo_task/ +
# one declared documentation layer in <scratch>/.claude/extensions/core/manifest.json (triggers
# on README.md). Echoes the scratch root on stdout.
build_scratch() {
  local scratch
  scratch="$(mktemp -d -p "$TOP_WORKDIR")"
  mkdir -p "$scratch/.claude/scripts/lib" "$scratch/.claude/extensions/core" "$scratch/specs/001_demo_task"
  cp "$SCRIPT_UNDER_TEST" "$scratch/.claude/scripts/postflight-scribe-pass.sh"
  cp "$COMMON_SCRIPT" "$scratch/.claude/scripts/lib/common.sh"
  cp "$DOC_LAYERS_SCRIPT" "$scratch/.claude/scripts/lib/doc-layers-lib.sh"
  cp "$GUARD_SCRIPT" "$scratch/.claude/scripts/deploy-root-guard.sh"
  cp "$ISSUE_RECORD_SCRIPT" "$scratch/.claude/scripts/issue-record.sh"
  cp "$TASK_LOOKUP_SCRIPT" "$scratch/.claude/scripts/lib/task-lookup-lib.sh"
  chmod +x "$scratch/.claude/scripts/postflight-scribe-pass.sh" "$scratch/.claude/scripts/issue-record.sh"
  cat > "$scratch/.claude/extensions/core/manifest.json" <<'EOF'
{
  "name": "core",
  "documentation": {
    "readme-extension-md": {
      "paths": ["README.md", "EXTENSION.md"],
      "relative_to": "source_store",
      "standard": "docs/reference/standards/extension-slim-standard.md"
    }
  }
}
EOF
  : > "$scratch/specs/001_demo_task/issues.jsonl"
  echo "$scratch"
}

# run_scribe_pass <scratch> [args...]
run_scribe_pass() {
  local scratch="$1"; shift
  (cd "$scratch/.claude/scripts" && bash postflight-scribe-pass.sh "$@")
}

write_return_meta() {
  local scratch="$1" modified_files_json="$2"
  jq -n --argjson mf "$modified_files_json" '{status: "implemented", modified_files: $mf}' \
    > "$scratch/specs/001_demo_task/.return-meta.json"
}

# =====================================================================================
# Case (a): a due match (README.md) writes the durable .scribe-pending.json carrier.
# =====================================================================================
{
  scratch="$(build_scratch)"
  write_return_meta "$scratch" '["README.md"]'
  run_scribe_pass "$scratch" --task-dir "$scratch/specs/001_demo_task" --task 1 >/dev/null 2>&1
  rc=$?
  pending_file="$scratch/specs/001_demo_task/.scribe-pending.json"
  if [ "$rc" -eq 0 ] && [ -f "$pending_file" ] && \
     jq -e '.due_layers[0].ext_name == "core" and .due_layers[0].layer_id == "readme-extension-md"' \
       "$pending_file" >/dev/null 2>&1; then
    common_test_pass "(a) due match: .scribe-pending.json written with the matched layer, exit 0"
  else
    common_test_fail "(a) due match: carrier missing or malformed (rc=$rc)" "$(cat "$pending_file" 2>/dev/null)"
  fi
}

# =====================================================================================
# Case (b): a due match with --defect-store ALSO writes aux_pending[task] into that file.
# =====================================================================================
{
  scratch="$(build_scratch)"
  write_return_meta "$scratch" '["README.md"]'
  defect_store="$scratch/defect-store.json"
  echo '{}' > "$defect_store"
  run_scribe_pass "$scratch" --task-dir "$scratch/specs/001_demo_task" --task 1 \
    --defect-store "$defect_store" >/dev/null 2>&1
  if jq -e '.aux_pending["1"].kind == "scribe-pass" and (.aux_pending["1"].due_layers | length) == 1' \
    "$defect_store" >/dev/null 2>&1; then
    common_test_pass "(b) --defect-store: aux_pending[task] written alongside the carrier"
  else
    common_test_fail "(b) --defect-store: aux_pending not written as expected" "$(cat "$defect_store")"
  fi
}

# =====================================================================================
# Case (c): no match (a path no declared layer covers) writes neither carrier nor
# aux_pending, and exits 0.
# =====================================================================================
{
  scratch="$(build_scratch)"
  write_return_meta "$scratch" '["lua/neotex/core/init.lua"]'
  defect_store="$scratch/defect-store.json"
  echo '{}' > "$defect_store"
  run_scribe_pass "$scratch" --task-dir "$scratch/specs/001_demo_task" --task 1 \
    --defect-store "$defect_store" >/dev/null 2>&1
  rc=$?
  if [ "$rc" -eq 0 ] && [ ! -f "$scratch/specs/001_demo_task/.scribe-pending.json" ] && \
     [ "$(jq '.aux_pending // {} | length' "$defect_store")" = "0" ]; then
    common_test_pass "(c) no match: writes neither carrier nor aux_pending, exits 0"
  else
    common_test_fail "(c) no match: unexpected write or non-zero exit (rc=$rc)"
  fi
}

# =====================================================================================
# Case (d): missing .return-meta.json exits 0 and writes nothing.
# =====================================================================================
{
  scratch="$(build_scratch)"
  run_scribe_pass "$scratch" --task-dir "$scratch/specs/001_demo_task" --task 1 >/dev/null 2>&1
  rc=$?
  if [ "$rc" -eq 0 ] && [ ! -f "$scratch/specs/001_demo_task/.scribe-pending.json" ]; then
    common_test_pass "(d) missing .return-meta.json: exits 0, writes nothing"
  else
    common_test_fail "(d) missing .return-meta.json: rc=$rc or unexpected write"
  fi
}

# =====================================================================================
# Case (e): empty modified_files exits 0 and writes nothing.
# =====================================================================================
{
  scratch="$(build_scratch)"
  write_return_meta "$scratch" '[]'
  run_scribe_pass "$scratch" --task-dir "$scratch/specs/001_demo_task" --task 1 >/dev/null 2>&1
  rc=$?
  if [ "$rc" -eq 0 ] && [ ! -f "$scratch/specs/001_demo_task/.scribe-pending.json" ]; then
    common_test_pass "(e) empty modified_files: exits 0, writes nothing"
  else
    common_test_fail "(e) empty modified_files: rc=$rc or unexpected write"
  fi
}

# =====================================================================================
# Case (f): the due-layer cap truncates the forwarded list and logs the remainder via
# issue-record.sh (real script, writing into the scratch task dir's own issues.jsonl).
# Fixture: five changed paths, each matching a DIFFERENT one of five declared layers
# (mirrors core's own real registry shape), capped to 2.
# =====================================================================================
{
  scratch="$(build_scratch)"
  cat > "$scratch/.claude/extensions/core/manifest.json" <<'EOF'
{
  "name": "core",
  "documentation": {
    "layer-a": {"paths": ["a.md"], "relative_to": "repo", "standard": "std-a.md"},
    "layer-b": {"paths": ["b.md"], "relative_to": "repo", "standard": "std-b.md"},
    "layer-c": {"paths": ["c.md"], "relative_to": "repo", "standard": "std-c.md"},
    "layer-d": {"paths": ["d.md"], "relative_to": "repo", "standard": "std-d.md"},
    "layer-e": {"paths": ["e.md"], "relative_to": "repo", "standard": "std-e.md"}
  }
}
EOF
  write_return_meta "$scratch" '["a.md","b.md","c.md","d.md","e.md"]'
  rc=0
  SCRIBE_PASS_MAX_DUE_LAYERS=2 run_scribe_pass "$scratch" --task-dir "$scratch/specs/001_demo_task" --task 1 >/dev/null 2>&1 || rc=$?
  pending_file="$scratch/specs/001_demo_task/.scribe-pending.json"
  due_count=$(jq '.due_layers | length' "$pending_file" 2>/dev/null)
  issue_count=$(jq -s '[.[] | select(.class == "due-layer cap exceeded")] | length' \
    "$scratch/specs/001_demo_task/issues.jsonl" 2>/dev/null)
  if [ "$rc" -eq 0 ] && [ "$due_count" = "2" ] && [ "${issue_count:-0}" -ge 1 ]; then
    common_test_pass "(f) due-layer cap: truncates to MAX_DUE_LAYERS and logs the remainder via issue-record.sh"
  else
    common_test_fail "(f) due-layer cap: due_count=$due_count issue_count=$issue_count rc=$rc" \
      "$(cat "$scratch/specs/001_demo_task/issues.jsonl" 2>/dev/null)"
  fi
}

# =====================================================================================
# Case (g): --dry-run never writes the carrier even on a due match.
# =====================================================================================
{
  scratch="$(build_scratch)"
  write_return_meta "$scratch" '["README.md"]'
  run_scribe_pass "$scratch" --task-dir "$scratch/specs/001_demo_task" --task 1 --dry-run >/dev/null 2>&1
  rc=$?
  if [ "$rc" -eq 0 ] && [ ! -f "$scratch/specs/001_demo_task/.scribe-pending.json" ]; then
    common_test_pass "(g) --dry-run: writes nothing even on a due match, exits 0"
  else
    common_test_fail "(g) --dry-run: unexpected write or non-zero exit (rc=$rc)"
  fi
}

# =====================================================================================
# Case (h): usage error (missing --task-dir) exits 0 (never fails the postflight caller).
# =====================================================================================
{
  scratch="$(build_scratch)"
  (cd "$scratch/.claude/scripts" && bash postflight-scribe-pass.sh --task 1) >/dev/null 2>&1
  rc=$?
  if [ "$rc" -eq 0 ]; then
    common_test_pass "(h) missing --task-dir: still exits 0 (never fails the caller)"
  else
    common_test_fail "(h) missing --task-dir: exited $rc, expected 0"
  fi
}

echo ""
echo "====================================="
echo "Results: $PASSED passed, $FAILED failed"
echo "====================================="

[ "$FAILED" -eq 0 ] || exit 1
exit 0
# task-ref-ok:end
